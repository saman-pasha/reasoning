%% coding/workflow/prompt_workflow.pl -- PROMPT-DRIVEN general reasoning
%% workflow. Any prompt describing a function task (the task text the
%% coding/plan rules already read, e.g.
%% `triangle_kind(a: int, b: int, c: int) -> int: ...') goes through the
%% six stages without a hand-written task domain:
%%
%%   1 knowledge acquisition   model supplies sheets/definitions/facts
%%                             (program_plan method A or program_derive B);
%%                             the model writes no code
%%   2 formal representation   sheets and the IR program built from them
%%   3 transformation          IR program written by coding/compiler rules
%%      construction           in Cocolog, Python and C
%%   4 proof obligations       program_check, sheet examples, planner edges
%%   5 execution vs reference  written programs run on the sheet examples
%%                             and outcomes compared with the IR reference
%%   6 counterexample analysis preserved faults/mismatches and repair log
%%
%%     workflow_prompt_run(+Text, +Options, -Report)
%% Options: out(Dir), method(plan|derive), name(Name), repairs(N),
%%          targets([cocolog,python,c]), write_dir(Dir),
%%          charter(auto|off|Json), charter_file(File), replace(Bool),
%%          history_file(File|off), cache(auto|off), cache_dir(Dir),
%%          refresh_cache(Bool), test_cmd(Cmd), test_timeout(Ms),
%%          sheets(Json|Text), sheet_file(File), embed(Bool),
%%          rollback_on_failure(Bool), paths(Json), target_path(Target, Relative),
%%          commit_message(Text), questions(N), probes(N), infer(Bool),
%%          infer_seconds(S), check_edges(Bool), edge_limit(N),
%%          test_repairs(N), random_cases(N), random_seed(S)
%%
%%     workflow_derive_one(+F-Task, +Options, -Fn, -Made)
%% One function's derivation for the endpoint (the same facts-only method
%% B path): bridges OpenCode -> endpoint -> generic workflow.
%%
%%     workflow_bundle_run(+BundleJson, +Options, -Report)
%% Run several prompt tasks in order with shared workspace/test options,
%% one artifact directory per task, a bundle-level test command and
%% rollback of the earliest workspace snapshots on failure.
%%
%% Artifacts (when out(Dir) is given): knowledge.json,
%% formal_representation.json, transformations.json, proof.json,
%% execution.json, counterexamples/, counterexample_analysis.json,
%% report.json, and the written program sources.

:- use_module('coding/plan/ask.pl').
:- use_module('coding/plan/derive.pl').
:- use_module('coding/plan/sheet.pl').
:- use_module('coding/compiler/run.pl').
:- use_module('coding/ir/program.pl').
:- use_module(library(json)).
:- use_module(library(os)).
:- use_module(library(process)).
:- use_module(library(sha)).
:- use_module(library(reasoning/live)).

:- dynamic wp_last/6.

wp_opt(Options, Key, Default, Value) :-
    (   memberchk(Key-Value, Options) -> true
    ;   member(Term, Options), Term =.. [Key, Value] -> true
    ;   Value = Default
    ).

wp_json_get(json(Pairs), Key, Default, Value) :-
    (   memberchk(Key-Value0, Pairs) -> Value = Value0 ; Value = Default ).

wp_json_replace(json(Pairs), Key, Value, json(Out)) :-
    (   select(Key-_, Pairs, Rest)
    ->  Out = [Key-Value|Rest]
    ;   Out = [Key-Value|Pairs]
    ).

wp_ensure_dir(Dir) :-
    wp_mkdir_p(Dir).

wp_file(Out, Name, File) :-
    atom_concat(Out, '/', O1),
    atom_concat(O1, Name, File).

wp_write_atom(File, Atom) :-
    atom_codes(Atom, Codes),
    write_file_from_codes(File, Codes).

wp_write_json_file(Out, Name, Json) :-
    wp_file(Out, Name, File),
    json_codes(Json, Codes),
    append(Codes, [10], Cs),
    write_file_from_codes(File, Cs).

wp_atom_of(Term, Atom) :-
    format(atom(Atom), '~q', [Term]).

wp_text_of(Term, Atom) :-
    format(atom(Atom), '~w', [Term]).

%% ---- reasoning and verification controls ------------------------------

wp_budget(Options, budget(Questions, Probes, Infer, InferSeconds,
                          EdgesCheck, EdgeLimit)) :-
    wp_opt(Options, questions, 40, Q0),
    ( integer(Q0), Q0 >= 0 -> Questions = Q0 ; Questions = 40 ),
    wp_opt(Options, probes, 4, P0),
    ( integer(P0), P0 >= 0 -> Probes = P0 ; Probes = 4 ),
    wp_opt(Options, infer, true, I0),
    wp_bool_norm(I0, Infer),
    wp_opt(Options, infer_seconds, 10, IS0),
    ( number(IS0), IS0 > 0 -> InferSeconds = IS0 ; InferSeconds = 10 ),
    wp_opt(Options, check_edges, true, E0),
    wp_bool_norm(E0, EdgesCheck),
    wp_opt(Options, edge_limit, 256, EL0),
    ( integer(EL0), EL0 >= 0 -> EdgeLimit = EL0 ; EdgeLimit = 256 ).

wp_budget_json(budget(Q, P, I, IS, EC, EL),
               json([questions-Q, probes-P, infer-IJ,
                     infer_seconds-IS, check_edges-ECJ,
                     edge_limit-EL])) :-
    wp_bool_json(I, IJ),
    wp_bool_json(EC, ECJ).

wp_limits_json(budget(Q, P, I, IS, EC, EL), RandomCases, RandomSeed,
               json([questions-Q, probes-P, infer-IJ,
                     infer_seconds-IS, check_edges-ECJ,
                     edge_limit-EL, random_cases-RandomCases,
                     random_seed-RandomSeed])) :-
    wp_bool_json(I, IJ),
    wp_bool_json(EC, ECJ).

%% ---- stage 1 runner ----------------------------------------------------

workflow_prompt_run(Text, Options, Report) :-
    wp_opt(Options, test_repairs, 0, N0),
    ( integer(N0), N0 > 0 -> TotalRepairs = N0 ; TotalRepairs = 0 ),
    (   TotalRepairs =:= 0
    ->  wp_run_prompt(Text, Options, Report)
    ;   wp_stats(SBase),
        get_time(TBase),
        OptionsA = [wp_stats_origin(SBase, TBase)|Options],
        wp_repair_attempts(Text, OptionsA, SBase, TBase, TotalRepairs,
                           1, [], 0, Acc, Used, Dirty, Report0),
        wp_opt(Options, out, '', Out),
        (   Dirty == true
        ->  wp_stats(SEnd),
            get_time(TEnd),
            wp_recalc_report_usage(Report0, SBase, SEnd, TBase, TEnd,
                                   Report)
        ;   Report = Report0
        ),
        ( Out == '' -> true
        ; wp_write_repairs_log(Out, TotalRepairs, Used, Acc)
        )
    ),
    wp_history_append(Text, Options, Report).

wp_repair_attempts(Text, Options, SBase, TBase, Left, AttemptNo, Acc,
                   Used, AccOut, UsedOut, Dirty, Report) :-
    wp_run_prompt(Text, Options, R),
    (   wp_repair_should_try(R, Left, Out) ->
        R = wp_report(_, Q, _, _, _, _),
        wp_json_get(Q, test, json([]), TestJson),
        wp_repair_ask(Text, Options, Out, TestJson, Outcome),
        (   Outcome = repaired(ReplyJ, Faults) ->
            wp_bundle_collect_snapshots([Out], Snaps),
            wp_rollback_workspace(Snaps, Out, _RollRows, _Rolled),
            wp_repair_next_options(Options, ReplyJ, SBase, TBase,
                                   NextOptions),
            Used1 is Used + 1,
            Acc1 = [json([attempt-AttemptNo, accepted- @(true),
                          faults-Faults, reply-ReplyJ,
                          test-TestJson])|Acc],
            Left1 is Left - 1,
            AttemptNo1 is AttemptNo + 1,
            wp_repair_attempts(Text, NextOptions, SBase, TBase, Left1,
                               AttemptNo1, Acc1, Used1,
                               AccOut, UsedOut, Dirty, Report)
        ;   Outcome = rejected(Faults, ReplyVal) ->
            Used1 is Used + 1,
            AccOut = [json([attempt-AttemptNo, accepted- @(false),
                            faults-Faults, reply-ReplyVal,
                            test-TestJson])|Acc],
            UsedOut = Used1,
            Dirty = true,
            Report = R
        )
    ;   AccOut = Acc,
        UsedOut = Used,
        Dirty = false,
        Report = R
    ).

wp_repair_should_try(R, Left, Out) :-
    Left > 0,
    R = wp_report(false, Q, _, _, _, Out),
    Out \== '',
    wp_json_get(Q, proof_pass, @(false), @(true)),
    wp_json_get(Q, execution_pass, @(false), @(true)),
    wp_json_get(Q, workspace_pass, @(false), @(true)),
    wp_json_get(Q, test_pass, @(false), @(false)),
    wp_json_get(Q, conflicts, [], []),
    wp_json_get(Q, test, json([]), Test),
    wp_json_get(Test, configured, @(false), @(true)).

wp_repair_ask(Text, Options, Out, TestJson, Outcome) :-
    wp_opt(Options, name, task, Name),
    wp_budget(Options, budget(_, _, _, _, EdgesCheck, _)),
    wp_file(Out, 'formal_representation.json', FormFile),
    wp_read_json_file(FormFile, FormJ),
    wp_json_get(FormJ, program, '', ProgramText),
    wp_json_get(TestJson, command, '', Cmd),
    wp_json_get(TestJson, exit, '', Exit),
    wp_json_get(TestJson, log_tail, '', LogTail),
    format(atom(System),
           'You repair the FACT SHEETS of a task from an external test failure. You never write implementation code: reasoning rules build the program from your sheets. Reply with one JSON object only.',
           []),
    format(atom(User),
           'TEST REPAIR REQUEST~n~nTASK:~n~w~n~nCURRENT REASONING IR (not code):~n~w~n~nTHE EXTERNAL TEST FAILED:~nCOMMAND: ~w~nEXIT: ~w~nOUTPUT TAIL:~n~w~n~nReply with ONE JSON object of method-A plan sheets that makes the task and test pass. Each SHEET has "name", "params", "result", "requires" (a list, usually []), "computation" (ALWAYS an object with "kind", NEVER a bare string), and "examples" (4 to 8 with edge cases). One valid sheet, as an example of the exact JSON shape (not the task): {"functions":[{"name":"double_it","params":[{"name":"n","type":"int","min":-1000000000,"max":1000000000}],"result":"int","requires":[],"computation":{"kind":"formula","value":"n * 2"},"examples":[{"args":[2],"value":4},{"args":[-3],"value":-6}]}]}. For a formula use {"kind":"formula","value":"FORMULA"}, where FORMULA is a plain string such as "n > 0" or "(n > 0) and ((n rem 2) == 0)". Never write a Prolog term like binary(...); never use % or // (use rem and quot). Do not invent integer bounds smaller than the task states (such as 32-bit bounds). If the task states bounds, use them in min/max; if the task allows any int, use the full 64-bit signed range and add the int_overflow examples its formula causes at the range ends (or the named error where the task names it). Facts/formulas/examples only, no code, no markdown.',
           [Text, ProgramText, Cmd, Exit, LogTail]),
    (   catch(lv_ask(workflow_test_repair, System, User, Reply0), _, fail),
        atom(Reply0)
    ->  (   catch(lv_json(Reply0, J), _, fail)
        ->  (   catch(program_plan_given(J, [name(Name),
                                             edges(EdgesCheck)],
                                         planned(_, _, _)), _, fail)
            ->  Outcome = repaired(J, [])
            ;   catch(program_plan_given(J, [name(Name),
                                             edges(EdgesCheck)],
                                         failed(Faults, _)), _, fail)
            ->  Outcome = rejected(Faults, J)
            ;   Outcome = rejected(['repaired sheets did not pass the plan rules'], J)
            )
        ;   Outcome = rejected(['the repair reply did not read as JSON'], Reply0)
        )
    ;   Outcome = rejected(['the model gave no repair reply'], '')
    ).

wp_repair_next_options(Options, ReplyJ, SBase, TBase, Next) :-
    wp_strip_options(Options, [sheets, charter, charter_file, method,
                               wp_stats_origin], Rest),
    Next = [sheets(ReplyJ), method(plan),
            wp_stats_origin(SBase, TBase)|Rest].

wp_strip_options([], _, []).
wp_strip_options([Opt|Opts], Keys, Rest) :-
    (   compound(Opt), functor(Opt, Key, 1), memberchk(Key, Keys)
    ->  Rest = Rest1
    ;   Rest = [Opt|Rest1]
    ),
    wp_strip_options(Opts, Keys, Rest1).

wp_recalc_report_usage(Report0, SBase, SEnd, TBase, TEnd, Report) :-
    wp_usage(SBase, SEnd, TBase, TEnd, UsageNew, SecNew),
    Report0 = wp_report(Pass, Q0, _U0, Source, _Tot0, Out),
    wp_json_replace(Q0, model_seconds, SecNew, QNew),
    Report = wp_report(Pass, QNew, UsageNew, Source, SecNew, Out),
    (   Out == ''
    ->  true
    ;   wp_file(Out, 'report.json', RF),
        wp_read_json_file(RF, RJ),
        wp_json_replace(RJ, tokens, UsageNew, RJ1),
        wp_json_replace(RJ1, total_seconds, SecNew, RJ2),
        wp_json_replace(RJ2, quality, QNew, RJ3),
        wp_write_json_file(Out, 'report.json', RJ3),
        wp_file(Out, 'knowledge.json', KF),
        wp_read_json_file(KF, KJ),
        wp_json_replace(KJ, usage, UsageNew, KJ1),
        wp_write_json_file(Out, 'knowledge.json', KJ1)
    ).

wp_write_repairs_log(Out, Requested, Used, Acc) :-
    reverse(Acc, Attempts),
    Json = json([requested-Requested, used-Used, attempts-Attempts]),
    wp_write_json_file(Out, 'repairs.json', Json).

wp_run_prompt(Text, Options, Report) :-
    wp_opt(Options, out, '', Out),
    wp_opt(Options, method, derive, Method),
    wp_opt(Options, name, task, Name),
    wp_opt(Options, repairs, 2, Repairs),
    wp_opt(Options, targets, [cocolog, python, c], Targets),
    wp_opt(Options, write_dir, '', WriteDir),
    wp_opt(Options, replace, false, Replace0),
    wp_bool_norm(Replace0, Replace),
    wp_opt(Options, embed, false, Embed0),
    wp_bool_norm(Embed0, Embed),
    wp_opt(Options, rollback_on_failure, false, Rollback0),
    wp_bool_norm(Rollback0, Rollback),
    wp_opt(Options, commit_message, '', CommitMsg0),
    wp_atom_norm(CommitMsg0, CommitMsg),
    wp_opt(Options, test_cmd, '', TestCmd0),
    wp_atom_norm(TestCmd0, TestCmd),
    wp_opt(Options, test_timeout, 120000, TestTimeout0),
    (   integer(TestTimeout0), TestTimeout0 > 0
    ->  TestTimeout = TestTimeout0
    ;   TestTimeout = 120000
    ),
    wp_target_paths(Options, Paths),
    wp_budget(Options, Budget),
    Budget = budget(_Q, _P, _I, _IS, EdgesCheck, _EL),
    wp_opt(Options, random_cases, 0, RC0),
    ( integer(RC0), RC0 >= 0 -> RandomCases = RC0 ; RandomCases = 0 ),
    wp_opt(Options, random_seed, 20261228, RS0),
    ( integer(RS0) -> RandomSeed = RS0 ; RandomSeed = 20261228 ),
    wp_supplied_sheets(Options, Supplied),
    ( Out == '' -> true ; wp_ensure_dir(Out) ),
    ( WriteDir == '' -> true ; wp_ensure_dir(WriteDir) ),
    (   memberchk(wp_stats_origin(S0, T0), Options)
    ->  true
    ;   wp_stats(S0),
        get_time(T0)
    ),
    (   Supplied = supplied(SheetJson)
    ->  Source = supplied,
        EffectiveMethod = plan,
        wp_supplied_charter(Text, Options, _TaskText, CharterJson,
                            CharterFailure),
        wp_write_charter_out(Out, CharterJson),
        wp_cache_disabled_json(plan, 'caller-supplied sheets', CacheJson),
        (   CharterFailure = charter_failed(CFaults)
        ->  Result = failed(CFaults, [])
        ;   catch(( program_plan_given(SheetJson,
                                       [name(Name), edges(EdgesCheck)],
                                       Result) -> true
                ; Result = failed(['workflow plan failed without a result'], [])
                ),
                  E, (wp_raised_fault(E, F), Result = failed([F], [])))
        )
    ;   Supplied = supplied_error(Why)
    ->  Source = supplied,
        EffectiveMethod = plan,
        wp_cache_disabled_json(plan, 'caller-supplied sheets', CacheJson),
        Result = failed([Why], [])
    ;   EffectiveMethod = Method,
        wp_cache_lookup(Text, Options, Method, Name, Budget, Lookup),
        (   Lookup = cache_hit(_TaskText, CharterJson, Result,
                               _Settings, CacheJson0)
        ->  Source = cache,
            wp_write_charter_out(Out, CharterJson),
            CacheJson = CacheJson0
        ;   Lookup = cache_miss(Settings, PrevStatus, CacheJson0),
            Source = model,
            wp_prompt_charter(Text, Options, TaskText, CharterJson,
                              CharterFailure),
            wp_write_charter_out(Out, CharterJson),
            (   CharterFailure = charter_failed(CFaults)
            ->  Result = failed(CFaults, []),
                CacheJson = CacheJson0
            ;   wp_plan_or_derive(Method, TaskText, Name, Repairs,
                                 Budget, Result, Data),
                wp_cache_store(Settings, Method, Text, TaskText,
                               CharterJson, Result, Data, PrevStatus,
                               CacheJson)
            )
        )
    ),
    get_time(T1),
    wp_stats(S1),
    wp_usage(S0, S1, T0, T1, UsageJson, ModelSec),
    (   EffectiveMethod == plan -> MethodAtom = plan ; MethodAtom = derive ),
    (   Result = planned(Program, Sheets, Log)
    ->  Planned = true
    ;   Result = failed(Faults, Log),
        Planned = false,
        Program = none,
        Sheets = [],
        Faults = Faults
    ),
    wp_log_json(Log, LogJson),
    (   Planned == true
    ->  wp_stage_planned(MethodAtom, Name, Text, Program, Sheets, Log,
                         LogJson, Targets, Out, WriteDir, Paths, Replace,
                         Embed, Rollback, TestCmd, TestTimeout, CommitMsg,
                         Budget, RandomCases, RandomSeed, CacheJson,
                         Source, UsageJson, ModelSec, T0, Report)
    ;   wp_stage_failed(MethodAtom, Text, Faults, LogJson, Out,
                       CacheJson, Source, UsageJson, ModelSec, T0, Report)
    ).

%% ---- caller-supplied plan sheets --------------------------------------

wp_supplied_sheets(Options, Status) :-
    wp_opt(Options, sheets, none, S0),
    (   S0 \== none
    ->  wp_sheet_value(S0, Status)
    ;   wp_opt(Options, sheet_file, '', File),
        File \== ''
    ->  wp_sheet_file_input(File, Status)
    ;   Status = none
    ).

wp_sheet_value(J, supplied(J)) :- J = json(_), !.
wp_sheet_value(A0, Status) :-
    (   atom(A0) -> A = A0
    ;   string(A0) -> atom_string(A, A0)
    ;   atom_string(A, A0)
    ),
    (   catch(json_parse(A, J), _, fail)
    ->  Status = supplied(J)
    ;   Status = supplied_error('supplied sheets are not valid JSON')
    ).

wp_sheet_file_input(File, Status) :-
    (   catch(( read_file_to_codes(File, Codes), atom_codes(A, Codes),
                json_parse(A, J) ), _, fail)
    ->  Status = supplied(J)
    ;   format(atom(M), 'sheet file ~w did not read as JSON', [File]),
        Status = supplied_error(M)
    ).

wp_supplied_charter(Text, Options, TaskText, CharterJson, Failure) :-
    wp_opt(Options, charter, auto, CM),
    wp_opt(Options, charter_file, '', CF),
    (   CF \== ''
    ->  wp_prompt_charter(Text, Options, TaskText, CharterJson, Failure)
    ;   CM == off
    ->  TaskText = Text,
        CharterJson = json([mode-off, source-prompt]),
        Failure = none
    ;   CM \== auto, CM \== none
    ->  wp_prompt_charter(Text, Options, TaskText, CharterJson, Failure)
    ;   catch(dv_task_signature(Text, _), _, fail)
    ->  TaskText = Text,
        CharterJson = json([mode-existing_signature, source-prompt,
                            status-existing]),
        Failure = none
    ;   TaskText = Text,
        CharterJson = json([mode-supplied_sheets, source-supplied,
                            status-supported]),
        Failure = none
    ).

wp_cache_disabled_json(Method, Note,
    json([enabled- @(false), status-off, method-Method, key-'',
          file-'', dir-'', refresh- @(false), note-Note])).

wp_write_charter_out(_, none) :- !.
wp_write_charter_out('', _) :- !.
wp_write_charter_out(Out, CharterJson) :-
    wp_write_json_file(Out, 'charter.json', CharterJson).

wp_atom_norm(X, X) :- atom(X), !.
wp_atom_norm(X, A) :- string(X), !, atom_string(A, X).
wp_atom_norm(X, A) :- atom_string(A, X).

wp_plan_or_derive(plan, TaskText, Name, Repairs,
                  budget(_, _, _, _, EdgesCheck, _), Result, none) :- !,
    catch(( program_plan(TaskText,
                         [name(Name), repairs(Repairs), edges(EdgesCheck)],
                         Result) -> true
          ; Result = failed(['workflow plan failed without a result'], [])
          ),
          E, (wp_raised_fault(E, F), Result = failed([F], []))).
wp_plan_or_derive(_Method, TaskText, Name, Repairs,
                  budget(Questions, Probes, Infer, InferSeconds,
                         EdgesCheck, _), Result, Data) :-
    catch(( program_derive(TaskText,
                           [name(Name), repairs(Repairs),
                            questions(Questions), probes(Probes),
                            infer(Infer), infer_seconds(InferSeconds),
                            edges(EdgesCheck)], Result) -> true
          ; Result = failed(['workflow derive failed without a result'], [])
          ),
          E, (wp_raised_fault(E, F), Result = failed([F], []))),
    (   Result = planned(_, _, _)
    ->  catch(program_derive_concepts(Cs), _, Cs = []),
        Data = concepts(Cs)
    ;   Data = concepts([])
    ).

wp_raised_fault(E, F) :-
    format(atom(F), 'workflow raised ~w', [E]).

%% ---- verified knowledge cache -----------------------------------------

wp_cache_settings(Text, Method, Options, Name, Budget,
                  cs(On, Dir, Key, File, Refresh)) :-
    wp_opt(Options, cache, auto, CacheMode),
    (   memberchk(CacheMode, [off, false, no, @(false)])
    ->  Want = false
    ;   Want = true
    ),
    wp_cache_dir(Options, Dir0),
    (   Want == true, Dir0 \== off
    ->  On = true, Dir = Dir0
    ;   On = false, Dir = ''
    ),
    wp_opt(Options, charter, auto, Charter0),
    wp_opt(Options, charter_file, '', CharterFile),
    wp_opt(Options, repairs, 2, RepairsKey),
    wp_charter_fingerprint(CharterFile, CharterHash),
    Budget = budget(QK, PK, InfK, ISK, ECK, ELK),
    format(atom(KeyText),
           'bugyguard-cache-v2|~w|~w|~w|~q|~w|~w|~w|~w|~w|~w|~w|~w',
           [Method, Text, Name, Charter0, CharterHash, RepairsKey,
            QK, PK, InfK, ISK, ECK, ELK]),
    catch(sha_hash(sha256, KeyText, Key), _, Key = none),
    (   On == true, atom(Key)
    ->  atom_concat(Dir, '/', D1),
        atom_concat(D1, Key, F0),
        atom_concat(F0, '.pl', File)
    ;   File = ''
    ),
    wp_opt(Options, refresh_cache, false, Refresh0),
    wp_bool_norm(Refresh0, Refresh).

wp_charter_fingerprint('', '') :- !.
wp_charter_fingerprint(File, H) :-
    catch(( read_file_to_codes(File, Codes), atom_codes(A, Codes),
            sha_hash(sha256, A, H0), atom_string(H, H0) ), _, H = missing).

wp_cache_dir(Options, Dir) :-
    wp_opt(Options, cache_dir, '', D0),
    (   D0 \== ''
    ->  Dir = D0
    ;   wp_env_opt('BUGYGUARD_CACHE_DIR', '', D1), D1 \== ''
    ->  Dir = D1
    ;   wp_env_opt('XDG_STATE_HOME', '', X), X \== ''
    ->  atom_concat(X, '/bugyguard/cache', Dir)
    ;   wp_env_opt('HOME', '', H), H \== ''
    ->  atom_concat(H, '/.local/state/bugyguard/cache', Dir)
    ;   Dir = off
    ).

wp_cache_base_json(cs(On, Dir, Key, File, Refresh), Method, Status, Note, Json) :-
    wp_bool_json(On, OnJ),
    wp_bool_json(Refresh, RefreshJ),
    Json = json([enabled-OnJ, status-Status, method-Method,
                 key-Key, file-File, dir-Dir, refresh-RefreshJ, note-Note]).

wp_cache_lookup(Text, Options, Method, Name, Budget, Lookup) :-
    wp_cache_settings(Text, Method, Options, Name, Budget, Settings),
    Settings = cs(On, _Dir, _Key, File, Refresh),
    (   On == false
    ->  wp_cache_base_json(Settings, Method, off, 'cache disabled', CacheJ),
        Lookup = cache_miss(Settings, off, CacheJ)
    ;   Refresh == true
    ->  wp_cache_base_json(Settings, Method, miss, 'refresh requested', CacheJ),
        Lookup = cache_miss(Settings, refresh, CacheJ)
    ;   exists_file(File)
    ->  (   wp_cache_load(File, Method, Text, Name, Budget, Loaded)
        ->  Loaded = cache_loaded(TaskText, CharterJson, Result),
            wp_cache_base_json(Settings, Method, hit,
                               'verified knowledge reused', CacheJ),
            Lookup = cache_hit(TaskText, CharterJson, Result,
                               Settings, CacheJ)
        ;   wp_cache_base_json(Settings, Method, stale,
                               'cache entry did not rebuild', CacheJ),
            Lookup = cache_miss(Settings, stale, CacheJ)
        )
    ;   wp_cache_base_json(Settings, Method, miss, 'no cache entry', CacheJ),
        Lookup = cache_miss(Settings, miss, CacheJ)
    ).

wp_cache_load(File, Method, Text, Name, Budget,
              cache_loaded(TaskText, CharterJson, Result)) :-
    wp_cache_read(File, Entry),
    Entry = bugyguard_cache(v1, Method, Text, TaskText, CharterJson, Data),
    wp_cache_rebuild(Method, Name, TaskText, Data, Budget, Result),
    Result = planned(_, _, _).

wp_cache_read(File, Entry) :-
    catch(setup_call_cleanup(open(File, read, S),
                             read_term(S, T, []),
                             close(S)),
          _, fail),
    nonvar(T),
    T \== end_of_file,
    Entry = T.

wp_cache_rebuild(derive, _Name, TaskText, concepts(Cs), Budget, Result) :- !,
    Budget = budget(_, _, _, _, EdgesCheck, _),
    (   Cs \== [],
        catch(dv_task_signature(TaskText, sig(F, _, _)), _, fail),
        catch(program_rebuild(F, Cs, [edges(EdgesCheck)], R0), _, fail)
    ->  (   R0 = planned(P, Sheets, _Reached)
        ->  wp_plan_check(P, Sheets, EdgesCheck, Result)
        ;   Result = failed(['cache concepts did not rebuild'])
        )
    ;   Result = failed(['cache concepts did not rebuild'])
    ).
wp_cache_rebuild(plan, Name, _TaskText, sheets(Sheets), Budget, Result) :- !,
    Budget = budget(_, _, _, _, EdgesCheck, _),
    (   Sheets \== [],
        catch(plan_program(Name, Sheets, P, Err0), _, fail)
    ->  (   Err0 \== []
        ->  Result = failed(Err0)
        ;   wp_plan_check(P, Sheets, EdgesCheck, Result)
        )
    ;   Result = failed(['cache sheets did not build'])
    ).
wp_cache_rebuild(_, _, _, _, _, failed(['cache entry has an unknown method'])).

wp_plan_check(Program, Sheets, EdgesCheck, Result) :-
    catch(plan_examples(Program, Sheets, Ms), _, Ms = [error(cache_examples)]),
    (   Ms \== []
    ->  wp_mismatch_atoms(Ms, Ts),
        Result = failed(Ts)
    ;   (   EdgesCheck == false
        ->  Result = planned(Program, Sheets, [round(cache, [])])
        ;   catch(plan_edges(Program, Sheets, [], Es), _, Es = [error(cache_edges)]),
            (   Es \== []
            ->  Result = failed(Es)
            ;   Result = planned(Program, Sheets, [round(cache, [])])
            )
        )
    ).

wp_cache_store(Settings, Method, Text, TaskText, CharterJson,
               Result, Data, PrevStatus, CacheJ) :-
    Settings = cs(On, Dir, _Key, File, Refresh),
    (   On == false
    ->  wp_cache_base_json(Settings, Method, off, 'cache disabled', CacheJ)
    ;   Result = planned(_, Sheets, _),
        wp_cache_data(Method, Sheets, Data, DataOk)
    ->  wp_ensure_dir(Dir),
        Entry = bugyguard_cache(v1, Method, Text, TaskText,
                                CharterJson, DataOk),
        (   catch(wp_cache_write(File, Entry), _, fail)
        ->  wp_cache_note(Refresh, PrevStatus, Note),
            wp_cache_base_json(Settings, Method, written, Note, CacheJ)
        ;   wp_cache_base_json(Settings, Method, write_failed,
                               'cache file could not be written', CacheJ)
        )
    ;   wp_cache_base_json(Settings, Method, miss,
                           'nothing verified to cache', CacheJ)
    ).

wp_cache_data(plan, Sheets, _Data, sheets(Sheets)) :- Sheets \== [].
wp_cache_data(derive, _Sheets, concepts(Cs), concepts(Cs)) :- Cs \== [].

wp_cache_note(true, _, 'refreshed') :- !.
wp_cache_note(_, stale, 'stale cache replaced') :- !.
wp_cache_note(_, _, 'stored').

wp_cache_write(File, Entry) :-
    atom_concat(File, '.tmp', Tmp),
    setup_call_cleanup(open(Tmp, write, S),
        ( writeq(S, Entry), write(S, '.'), nl(S) ),
        close(S)),
    (   catch(rename_file(Tmp, File), _, fail)
    ->  true
    ;   read_file_to_codes(Tmp, Codes),
        write_file_from_codes(File, Codes),
        catch(delete_file(Tmp), _, true)
    ).

%% ---- task charter extraction ------------------------------------------
%%
%% A free-form prompt without a signature line is turned into one machine-
%% readable task charter by the model (facts only). The charter is stored
%% as proposed until the executable checks below verify its examples.

wp_prompt_charter(Text, Options, TaskText, CharterJson, Failure) :-
    wp_opt(Options, charter, auto, CharterMode),
    (   CharterMode == off
    ->  TaskText = Text,
        CharterJson = json([mode-off, source-prompt]),
        Failure = none
    ;   (   CharterMode == auto
        ;   CharterMode == none
        )
    ->  wp_prompt_charter_auto(Text, Options, TaskText, CharterJson, Failure)
    ;   wp_charter_provided(CharterMode, provided, caller, TaskText,
                            CharterJson, Failure)
    ).

wp_prompt_charter_auto(Text, Options, TaskText, CharterJson, Failure) :-
    (   wp_opt(Options, charter_file, '', CharterFile),
        CharterFile \== ''
    ->  wp_charter_from_file(CharterFile, TaskText, CharterJson, Failure)
    ;   catch(dv_task_signature(Text, _), _, fail)
    ->  TaskText = Text,
        CharterJson = json([mode-existing_signature, source-prompt,
                            status-existing]),
        Failure = none
    ;   wp_charter_acquire(Text, 2, 1, none, [], TaskText0, CharterJson0,
                           Outcome),
        (   Outcome == ok
        ->  TaskText = TaskText0,
            CharterJson = CharterJson0,
            Failure = none
        ;   TaskText = none,
            CharterJson = json([mode-extracted, source-model,
                                status-rejected]),
            Failure = charter_failed(['the task charter could not be read'])
        )
    ).

wp_charter_from_file(File, TaskText, CharterJson, Failure) :-
    (   catch(( read_file_to_codes(File, Codes), atom_codes(A, Codes),
                json_parse(A, J) ), _, fail)
    ->  wp_charter_provided(J, charter_file, file, TaskText,
                            CharterJson, Failure)
    ;   format(atom(M), 'charter file ~w did not read as JSON', [File]),
        TaskText = none,
        CharterJson = json([mode-charter_file, source-file, status-rejected,
                            faults-[M]]),
        Failure = charter_failed([M])
    ).

wp_charter_provided(J, Mode, Source, TaskText, CharterJson, Failure) :-
    wp_charter_validate(J, TaskText0, _CharterJson0, Faults),
    (   Faults == []
    ->  TaskText = TaskText0,
        wp_charter_info_json(J, Mode, Source, supported, TaskText,
                             CharterJson),
        Failure = none
    ;   TaskText = none,
        CharterJson = json([mode-Mode, source-Source,
                            status-rejected, faults-Faults]),
        Failure = charter_failed(Faults)
    ).

wp_charter_info_json(json(Pairs), Mode, Source, Status, TaskText,
                     json([mode-Mode, source-Source, status-Status,
                           name-Name, params-Params, result-Result,
                           description-Desc, task-TaskText])) :-
    wp_json_get(json(Pairs), name, '', Name),
    wp_json_get(json(Pairs), params, [], Params),
    wp_json_get(json(Pairs), result, '', Result),
    wp_json_get(json(Pairs), description, '', Desc).

wp_charter_acquire(Text, Attempts, R, _Prev, Acc, TaskText, CharterJson,
                   Outcome) :-
    (   R =< Attempts
    ->  wp_charter_ask(Text, R, Acc, Reply, Faults, TaskText0, CharterJson0),
        (   Faults == []
        ->  TaskText = TaskText0,
            CharterJson = CharterJson0,
            Outcome = ok
        ;   R1 is R + 1,
            wp_charter_acquire(Text, Attempts, R1, Reply,
                               [json([round-R, faults-Faults, reply-Reply])|Acc],
                               TaskText, CharterJson, Outcome)
        )
    ;   TaskText = none,
        CharterJson = none,
        Outcome = failed
    ).

wp_charter_ask(Text, _Round, Acc, Reply, Faults, TaskText, CharterJson) :-
    wp_charter_system(System),
    (   Acc == []
    ->  Prev = ''
    ;   last(Acc, PrevJ),
        wp_json_get(PrevJ, faults, [], Fs),
        wp_json_get(PrevJ, reply, '', PrevReply),
        wp_fault_lines(Fs, FT),
        format(atom(Prev),
               '\nYOUR LAST REPLY:\n~w\nFAULTS:\n~w\nCorrect them and reply with the JSON charter only.',
               [PrevReply, FT])
    ),
    format(atom(User),
           'Request:\n~w~n~w~n~nReply with ONE JSON object: {"name":"function_name","params":[{"name":"p","type":"int"}],"result":"int","description":"the full meaning including behavior and errors"}. Types: int, float, bool, string, list(T). No code, no markdown.',
           [Text, Prev]),
    (   catch(lv_ask(workflow_charter, System, User, Reply0), _, fail),
        atom(Reply0)
    ->  Reply = Reply0,
        (   catch(lv_json(Reply, J), _, fail)
        ->  wp_charter_validate(J, TaskText0, CharterJson0, Faults0),
            (   Faults0 == []
            ->  Faults = [],
                TaskText = TaskText0,
                CharterJson = CharterJson0
            ;   Faults = Faults0, TaskText = none, CharterJson = none
            )
        ;   Faults = ['the reply did not read as JSON'],
            TaskText = none, CharterJson = none
        )
    ;   Reply = '',
        Faults = ['the model gave no charter reply'],
        TaskText = none, CharterJson = none
    ).

wp_charter_system('You extract a structured task charter from a programming request. The model only supplies facts: never write implementation code. Reply with one JSON object only.').

wp_charter_validate(json(Pairs), TaskText, CharterJson, Faults) :- !,
    wp_json_get(json(Pairs), name, '', Name),
    wp_json_get(json(Pairs), params, [], Params),
    wp_json_get(json(Pairs), result, '', Result),
    wp_json_get(json(Pairs), description, '', Desc),
    findall(F, ( wp_charter_fault(json(Pairs), Name, Params, Result, Desc, F) ), Faults0),
    (   Faults0 == []
    ->  wp_charter_task_text(Name, Params, Result, Desc, TaskText),
        CharterJson = json([mode-extracted, source-model, status-proposed,
                            name-Name, params-Params, result-Result,
                            description-Desc, task-TaskText]),
        Faults = []
    ;   TaskText = none, CharterJson = none, Faults = Faults0
    ).
wp_charter_validate(_, none, none, ['the charter must be a JSON object']).

wp_fault_lines([], '-') :- !.
wp_fault_lines(Faults, Text) :-
    findall(L, ( member(F, Faults), format(atom(L), '- ~w', [F]) ), Ls),
    atomic_list_concat(Ls, '\n', Text).

wp_charter_fault(_, Name, _, _, _, F) :-
    \+ wp_charter_name_ok(Name),
    F = 'name must be a lower-case function name'.
wp_charter_fault(_, _, Params, _, _, F) :-
    \+ wp_charter_params_ok(Params),
    F = 'params must be a list of {"name", "type"} objects with valid types'.
wp_charter_fault(_, _, _, Result, _, F) :-
    \+ wp_charter_type_ok(Result),
    F = 'result must be a valid type (int, float, bool, string, list(T))'.
wp_charter_fault(_, _, _, _, Desc, F) :-
    \+ ( atom(Desc), Desc \== '' ),
    F = 'description must be a non-empty sentence'.

wp_charter_name_ok(Name) :-
    atom(Name), atom_codes(Name, [C|Cs]),
    C >= 0'a, C =< 0'z,
    forall(member(D, Cs),
           ( D >= 0'a, D =< 0'z ; D >= 0'0, D =< 0'9 ; D =:= 0'_ )).

wp_charter_params_ok(Params) :-
    is_list(Params),
    forall(member(P, Params), wp_charter_param_ok(P)).

wp_charter_param_ok(json(Ps)) :-
    memberchk(name-N, Ps), wp_charter_name_ok(N),
    memberchk(type-T, Ps), wp_charter_type_ok(T).

wp_charter_type_ok(T) :-
    atom(T),
    ( memberchk(T, [int, float, bool, string])
    ; atom_concat('list(', Rest, T),
      atom_concat(Inner, ')', Rest),
      Inner \== '',
      wp_charter_type_ok(Inner)
    ).

wp_charter_task_text(Name, Params, Result, Desc, Text) :-
    findall(Part,
            ( member(json(Ps), Params),
              memberchk(name-N, Ps), memberchk(type-T, Ps),
              format(atom(Part), '~w: ~w', [N, T])
            ),
            Parts),
    atomic_list_concat(Parts, ', ', ArgText),
    format(atom(Text), '~w(~w) -> ~w: ~w', [Name, ArgText, Result, Desc]).

wp_stage_planned(Method, Name, Text, Program, Sheets, _Log, LogJson,
                 Targets, Out, WriteDir, Paths, Replace, Embed, Rollback,
                 TestCmd, TestTimeout, CommitMsg, Budget, RandomCases,
                 RandomSeed, CacheJson, Source, UsageJson, ModelSec,
                 TStart, Report) :-
    wp_program_text(Program, ProgramText),
    wp_program_functions(Program, Fns),
    (   catch(program_check(Program, CheckErrs), _, CheckErrs = ['program_check raised']) ),
    (   catch(plan_examples(Program, Sheets, Mismatches), _, Mismatches = [error(plan_examples)]) ),
    Budget = budget(_Questions, _Probes, _Infer, _InferSeconds,
                    EdgesCheck, EdgeLimit),
    wp_limits_json(Budget, RandomCases, RandomSeed, LimitsJson),
    wp_example_calls(Sheets, Program, ExCalls, ExRefs),
    length(ExCalls, NExamples),
    (   EdgesCheck == true
    ->  StartEdgeId is NExamples + 1,
        MaxEdgeId is NExamples + EdgeLimit,
        wp_edge_calls(Sheets, Program, StartEdgeId, MaxEdgeId,
                      EdgeCalls, EdgeRefs, NEdges, NEdgeSkipped)
    ;   EdgeCalls = [], EdgeRefs = [], NEdges = 0, NEdgeSkipped = 0
    ),
    append(ExCalls, EdgeCalls, Calls0),
    append(ExRefs, EdgeRefs, Refs0),
    StartRandomId is NExamples + NEdges + 1,
    MaxRandomId is NExamples + NEdges + RandomCases,
    wp_random_calls(Sheets, Program, StartRandomId, MaxRandomId, RandomSeed,
                    RandomCalls, RandomRefs, NRandom, NRandomSkipped),
    append(Calls0, RandomCalls, Calls),
    append(Refs0, RandomRefs, Refs),
    length(Calls, NCases),
    wp_mismatch_atoms(Mismatches, MismatchAtoms),
    (   CheckErrs == [], MismatchAtoms == []
    ->  ProofPass = true
    ;   ProofPass = false
    ),
    wp_bool_json(ProofPass, ProofPassJ),
    ProofJson = json([stage-proof, pass-ProofPassJ, planned- @(true),
                      program_check_errors-CheckErrs,
                      examples_total-NExamples,
                      edges_total-NEdges,
                      edges_skipped-NEdgeSkipped,
                      random_cases-NRandom,
                      random_cases_skipped-NRandomSkipped,
                      limits-LimitsJson,
                      mismatches-MismatchAtoms,
                      edge_check-done_in_knowledge_stage]),
    wp_git_before(WriteDir, GitBefore),
    wp_snapshot_workspace(Targets, Name, WriteDir, Out, Paths,
                          Snapshots, BackupJson),
    wp_targets_sources(Targets, Name, Program, Out, WriteDir, Paths,
                       Replace, Embed, SourceRows, AppliedRows, ConflictRows),
    wp_build_changes_patch(Out, WriteDir, SourceRows, Snapshots, PatchJson),
    wp_written_rows(SourceRows, WrittenRows),
    wp_verify_workspace(WriteDir, Targets, Program, Calls, Refs,
                        SourceRows, Out, WorkspaceRows, WorkspacePass,
                        WorkspaceWrongs),
    wp_execute_targets(Targets, Program, Calls, Refs, Out,
                       ExecRows, ExecPass, ExecWrongs),
    wp_run_test_cmd(TestCmd, TestTimeout, WriteDir, Out,
                    TestJson, TestPass, TestWrongs),
    wp_test_status(TestJson, TestStatus, TestOk),
    wp_bool_json(ExecPass, ExecPassJ),
    ExecutionJson = json([stage-execution, pass-ExecPassJ,
                          calls-NCases, examples-NExamples,
                          edge_cases-NEdges,
                          edge_cases_skipped-NEdgeSkipped,
                          random_cases-NRandom,
                          random_cases_skipped-NRandomSkipped,
                          targets-ExecRows,
                          wrong_cases-ExecWrongs]),
    (   ProofPass == true, ExecPass == true, WorkspacePass == true,
        TestOk == true, ConflictRows == []
    ->  BasePass = true
    ;   BasePass = false
    ),
    wp_git_finish(WriteDir, GitBefore, CommitMsg, BasePass,
                  AppliedRows, GitJson, GitCommitted, GitPass),
    ( BasePass == true, GitPass == true -> AllPass = true ; AllPass = false ),
    (   Rollback == true, AllPass == false
    ->  wp_rollback_workspace(Snapshots, Out, RollbackRows, RolledBack)
    ;   RollbackRows = [], RolledBack = false
    ),
    append(ExecWrongs, WorkspaceWrongs, AllWrongs0),
    append(AllWrongs0, TestWrongs, AllWrongs),
    wp_save_wrongs(Out, AllWrongs, SavedWrongs),
    wp_save_exec_regressions(Out, Calls, Refs, SourceRows,
                             WorkspaceWrongs, ExecWrongs, TestCmd,
                             WriteDir, TestWrongs, SavedRegs),
    append(SavedWrongs, SavedRegs, PreservedAll),
    length(PreservedAll, NCes),
    AnalysisJson = json([preserved-PreservedAll,
                         executable_regressions-SavedRegs,
                         execution_wrongs-ExecWrongs,
                         workspace_wrongs-WorkspaceWrongs,
                         repairs_in_knowledge_rounds-LogJson,
                         unresolved_faults-[],
                         count-NCes]),
    wp_evidence_planned(Program, Sheets, CheckErrs, MismatchAtoms,
                        WorkspaceRows, TestJson, TestStatus, EvidenceJson),
    wp_bool_json(WorkspacePass, WorkspacePassJ),
    wp_bool_json(Replace, ReplaceJ),
    wp_bool_json(Embed, EmbedJ),
    wp_bool_json(Rollback, RollbackJ),
    wp_bool_json(RolledBack, RolledBackJ),
    wp_bool_json(GitCommitted, GitCommittedJ),
    wp_bool_json(TestPass, TestPassJ),
    wp_quality_pass_json(AllPass, PassJ),
    ( ProofPass == true -> GenerationPass = true ; GenerationPass = false ),
    (   ProofPass == true, ExecPass == true, WorkspacePass == true,
        ConflictRows == []
    ->  InternalPass = true
    ;   InternalPass = false
    ),
    wp_bool_json(GenerationPass, GenerationPassJ),
    wp_bool_json(InternalPass, InternalPassJ),
    ( TestStatus == passed -> ExternalVerified = true ; ExternalVerified = false ),
    wp_bool_json(ExternalVerified, ExternalVerifiedJ),
    VerificationJson = json([generation_pass-GenerationPassJ,
                            internal_consistency_pass-InternalPassJ,
                            external_test_status-TestStatus,
                            external_test_pass-TestPassJ,
                            independently_verified-ExternalVerifiedJ,
                            semantic_review_status-not_run,
                            accepted-PassJ,
                            closure_review_only- @(true)]),
    QualityJson = json([
        pass-PassJ, planned- @(true), proof_pass-ProofPassJ,
        execution_pass-ExecPassJ, knowledge_source-Source,
        generation_pass-GenerationPassJ,
        internal_consistency_pass-InternalPassJ,
        acceptance_pass-PassJ,
        external_test_status-TestStatus,
        verification-VerificationJson,
        examples-NExamples, edge_cases-NEdges,
        edge_cases_skipped-NEdgeSkipped, random_cases-NRandom,
        random_cases_skipped-NRandomSkipped, calls-NCases,
        limits-LimitsJson,
        transformations-SourceRows, execution-ExecRows,
        written-WrittenRows, write_dir-WriteDir,
        applied-AppliedRows, conflicts-ConflictRows,
        replace-ReplaceJ, embed-EmbedJ,
        rollback_on_failure-RollbackJ, rolled_back-RolledBackJ,
        rollback-RollbackRows,
        git-GitJson, git_committed-GitCommittedJ,
        patch-PatchJson,
        workspace_verification-WorkspaceRows,
        workspace_pass-WorkspacePassJ,
        test-TestJson, test_pass-TestPassJ,
        cache-CacheJson,
        evidence-EvidenceJson, model_seconds-ModelSec
    ]),
    get_time(TEnd),
    Total0 is TEnd - TStart,
    TotalSec is round(Total0 * 1000) / 1000,
    KnowledgeJson = json([task-Text, method-Method, source-Source,
                          cache-CacheJson, limits-LimitsJson,
                          rounds-LogJson, usage-UsageJson]),
    length(Sheets, NSheets),
    atom_length(ProgramText, NChars),
    FormalJson = json([task-Text, method-Method, program-ProgramText,
                       program_chars-NChars, functions-Fns,
                       sheets-NSheets]),
    TransformJson = json([stage-transformations, targets-SourceRows]),
    (   Out == ''
    ->  true
    ;   wp_write_json_file(Out, 'knowledge.json', KnowledgeJson),
        wp_write_json_file(Out, 'formal_representation.json', FormalJson),
        wp_write_json_file(Out, 'transformations.json', TransformJson),
        wp_write_json_file(Out, 'proof.json', ProofJson),
        wp_write_json_file(Out, 'execution.json', ExecutionJson),
        wp_write_json_file(Out, 'workspace_verification.json',
            json([stage-workspace_verification,
                  pass-WorkspacePassJ, targets-WorkspaceRows,
                  wrong_cases-WorkspaceWrongs])),
        wp_write_json_file(Out, 'counterexample_analysis.json', AnalysisJson),
        wp_write_json_file(Out, 'tests.json', TestJson),
        wp_write_json_file(Out, 'cache.json', CacheJson),
        wp_write_json_file(Out, 'backup.json', BackupJson),
        wp_write_json_file(Out, 'rollback.json',
            json([requested-RollbackJ, rolled_back-RolledBackJ,
                  rows-RollbackRows])),
        wp_write_json_file(Out, 'git.json', GitJson),
        wp_write_json_file(Out, 'evidence.json', EvidenceJson),
        wp_write_json_file(Out, 'report.json',
            json([task-Text, method-Method, source-Source,
                  quality-QualityJson,
                  tokens-UsageJson, total_seconds-TotalSec,
                  artifacts-json([knowledge-'knowledge.json',
                      formal_representation-'formal_representation.json',
                      transformations-'transformations.json',
                      proof-'proof.json', execution-'execution.json',
                      workspace_verification-'workspace_verification.json',
                      tests-'tests.json', tests_log-'tests.log',
                      cache-'cache.json',
                      backup-'backup.json', rollback-'rollback.json',
                      git-'git.json',
                      patch-'changes.patch',
                      patch_metadata-'patch.json',
                      evidence-'evidence.json',
                      counterexamples-'counterexamples/',
                      patches-'patches/',
                      counterexample_analysis-'counterexample_analysis.json'])]))
    ),
    ( Out == '' -> OutS = '' ; OutS = Out ),
    Report = wp_report(AllPass, QualityJson, UsageJson, Source, TotalSec, OutS).

wp_quality_pass_json(true, @(true)) :- !.
wp_quality_pass_json(false, @(false)).

wp_bool_json(true, @(true)) :- !.
wp_bool_json(false, @(false)).

wp_stage_failed(Method, Text, Faults, LogJson, Out, CacheJson, Source,
                UsageJson, _ModelSec, TStart, Report) :-
    length(LogJson, NRounds),
    ProofJson = json([stage-proof, pass- @(false), planned- @(false),
                      faults-Faults, rounds-LogJson]),
    ExecutionJson = json([stage-execution, pass- @(false), planned- @(false),
                          targets-[], wrong_cases-[]]),
    (   Out == ''
    ->  Saved = []
    ;   wp_ensure_dir_out(Out, 'counterexamples', _),
        wp_write_json_file(Out, 'counterexamples/plan-failure.json',
            json([stage-knowledge, faults-Faults, rounds-LogJson])),
        Saved = ['counterexamples/plan-failure.json']
    ),
    length(Saved, NSaved),
    AnalysisJson = json([planning_rounds-NRounds,
                         preserved-Saved,
                         unresolved_faults-Faults,
                         count-NSaved,
                         repairs_in_knowledge_rounds-LogJson]),
    wp_evidence_failed(Faults, EvidenceJson),
    wp_patch_artifact_disabled(Out, PatchJson),
    TestJson = json([configured- @(false), status-not_configured,
                     independent- @(false), pass- @(false), command-'',
                     dir-'', exit-not_run, log-'', timeout_ms-0,
                     log_chars-0, log_tail-'']),
    VerificationJson = json([generation_pass- @(false),
                            internal_consistency_pass- @(false),
                            external_test_status-not_configured,
                            external_test_pass- @(false),
                            independently_verified- @(false),
                            semantic_review_status-not_run,
                            accepted- @(false),
                            closure_review_only- @(true)]),
    QualityJson = json([pass- @(false), planned- @(false),
                        proof_pass- @(false), execution_pass- @(false),
                        generation_pass- @(false),
                        internal_consistency_pass- @(false),
                        acceptance_pass- @(false),
                        external_test_status-not_configured,
                        verification-VerificationJson,
                        knowledge_source-Source,
                        test-TestJson, test_pass- @(false),
                        cache-CacheJson, patch-PatchJson,
                        faults-Faults, evidence-EvidenceJson]),
    get_time(TEnd),
    Total0 is TEnd - TStart,
    TotalSec is round(Total0 * 1000) / 1000,
    KnowledgeJson = json([task-Text, method-Method, source-Source,
                          cache-CacheJson, planned- @(false),
                          rounds-LogJson, faults-Faults,
                          usage-UsageJson]),
    FormalJson = json([task-Text, method-Method, planned- @(false),
                       faults-Faults]),
    TransformJson = json([stage-transformations, targets-[], faults-Faults]),
    (   Out == ''
    ->  true
    ;   wp_write_json_file(Out, 'knowledge.json', KnowledgeJson),
        wp_write_json_file(Out, 'formal_representation.json', FormalJson),
        wp_write_json_file(Out, 'transformations.json', TransformJson),
        wp_write_json_file(Out, 'proof.json', ProofJson),
        wp_write_json_file(Out, 'execution.json', ExecutionJson),
        wp_write_json_file(Out, 'counterexample_analysis.json', AnalysisJson),
        wp_write_json_file(Out, 'tests.json', TestJson),
        wp_write_json_file(Out, 'cache.json', CacheJson),
        wp_write_json_file(Out, 'evidence.json', EvidenceJson),
        wp_write_json_file(Out, 'report.json',
            json([task-Text, method-Method, source-Source,
                  quality-QualityJson,
                  tokens-UsageJson, total_seconds-TotalSec,
                  artifacts-json([knowledge-'knowledge.json',
                      formal_representation-'formal_representation.json',
                      transformations-'transformations.json',
                      proof-'proof.json', execution-'execution.json',
                      tests-'tests.json', tests_log-'tests.log',
                      cache-'cache.json',
                      patch-'changes.patch',
                      patch_metadata-'patch.json',
                      evidence-'evidence.json',
                      counterexamples-'counterexamples/',
                      counterexample_analysis-'counterexample_analysis.json'])]))
    ),
    ( Out == '' -> OutS = '' ; OutS = Out ),
    Report = wp_report(false, QualityJson, UsageJson, Source, TotalSec, OutS).

%% ---- helpers for stages ------------------------------------------------

wp_ensure_dir_out(Out, Name, Path) :-
    atom_concat(Out, '/', O1),
    atom_concat(O1, Name, Path),
    wp_ensure_dir(Path).

wp_program_text(Program, Atom) :-
    format(atom(Atom), '~q', [Program]).

wp_program_functions(program(_, Defs), Fns) :-
    findall(F, member(function(F, _, _, _), Defs), Fns).

wp_log_json([], []).
wp_log_json([round(R, Faults)|Rest], [json([round-RAtom, faults-FAtoms])|Js]) :-
    format(atom(RAtom), '~q', [R]),
    wp_fault_atoms(Faults, FAtoms),
    wp_log_json(Rest, Js).

wp_fault_atoms([], []).
wp_fault_atoms([F|Fs], [A|As]) :-
    ( atom(F) -> A = F ; wp_atom_of(F, A) ),
    wp_fault_atoms(Fs, As).

wp_mismatch_atoms([], []).
wp_mismatch_atoms([M|Ms], [A|As]) :-
    catch(( plan_mismatch_said(M, A) ), _, wp_atom_of(M, A)),
    wp_mismatch_atoms(Ms, As).

wp_example_calls(Sheets, Program, Calls, Refs) :-
    findall(F-Args,
            ( member(sheet(F, _, _, _, _, Exs, _), Sheets),
              member(example(Args, _), Exs)
            ),
            FAs),
    wp_number_calls(FAs, 1, Program, Calls, Refs).

wp_number_calls([], _, _, [], []).
wp_number_calls([F-Args|Rest], I, Program, [I-call(F, Args)|Calls], [I-Out|Refs]) :-
    (   catch(program_call(Program, F, Args, [steps(1000000)], Out0), E,
              Out0 = error(E))
    ->  Out = Out0
    ;   Out = failed
    ),
    I1 is I + 1,
    wp_number_calls(Rest, I1, Program, Calls, Refs).

wp_outcome_same(A, B) :-
    (   pls_same(A, B) -> true ; A == B ).

%% ---- edge calls for compiled-target verification -----------------------

wp_edge_calls(Sheets, Program, Offset, MaxId, Calls, Refs, N, Skipped) :-
    (   catch(plan_edge_calls(Sheets, Raw), _, fail)
    ->  true
    ;   Raw = []
    ),
    wp_collect_edge_calls(Raw, Program, Offset, MaxId,
                          Calls, Refs, N, Skipped).

wp_collect_edge_calls([], _, _, _, [], [], 0, 0).
wp_collect_edge_calls([F-Args|Rest], Program, I, MaxId,
                      Calls, Refs, N, Skipped) :-
    (   I =< MaxId,
        wp_edge_call_ok(F-Args, Program, Call, Out)
    ->  Calls = [I-Call|Calls1],
        Refs = [I-Out|Refs1],
        I1 is I + 1,
        wp_collect_edge_calls(Rest, Program, I1, MaxId,
                              Calls1, Refs1, N1, Skipped0),
        N is N1 + 1,
        Skipped = Skipped0
    ;   wp_collect_edge_calls(Rest, Program, I, MaxId,
                              Calls, Refs, N, Skipped0),
        Skipped is Skipped0 + 1
    ).

wp_edge_call_ok(F-Args, Program, call(F, Args), Out) :-
    format(atom(Rep), '~q', [Args]),
    atom_length(Rep, Len),
    Len =< 4096,
    catch(program_call(Program, F, Args, [steps(1000000)], Out0), _, fail),
    (   Out0 = value(_) -> Out = Out0
    ;   Out0 = raised(_) -> Out = Out0
    ;   fail
    ).

%% ---- random differential calls ----------------------------------------

wp_random_calls(Sheets, Program, Offset, MaxId, Seed, Calls, Refs, N, Skipped) :-
    Count is MaxId - Offset + 1,
    (   Count > 0
    ->  (   catch(plan_random_calls(Sheets, [count(Count), seed(Seed)], Raw),
                  _, fail)
        ->  true
        ;   Raw = []
        ),
        wp_collect_edge_calls(Raw, Program, Offset, MaxId,
                              Calls, Refs, N, Skipped)
    ;   Calls = [], Refs = [], N = 0, Skipped = 0
    ).

wp_target_ext(cocolog, 'pl').
wp_target_ext(python, 'py').
wp_target_ext(c, 'c').
wp_target_ext(cicilang, 'c').

wp_target_file(Target, Name, File) :-
    wp_target_ext(Target, Ext),
    format(atom(File), '~w.~w', [Name, Ext]),
    wp_check_target_path(File).

%% ---- unified change patch ---------------------------------------------
%%
%% Every run with a workspace records a unified diff of the applied files:
%% changes.patch (applicable from the workspace root with `git apply` or
%% `patch -p1`) and patch.json (enabled, path, bytes, files, skipped).
%% New files diff from /dev/null; modified/embedded files diff from the
%% snapshot taken before writing.

wp_patch_artifact_disabled(Out, PatchJson) :-
    wp_bool_json(false, FJ),
    (   Out == ''
    ->  PatchJson = json([enabled-FJ, path-'', bytes-0,
                          files-[], skipped-[]])
    ;   wp_file(Out, 'changes.patch', PatchPath),
        write_file_from_codes(PatchPath, []),
        PatchJson = json([enabled-FJ, path-PatchPath, bytes-0,
                          files-[], skipped-[]]),
        wp_write_json_file(Out, 'patch.json', PatchJson)
    ).

wp_build_changes_patch(Out, WriteDir, SourceRows, Snapshots, PatchJson) :-
    ( WriteDir == '' -> Enabled = false ; Enabled = true ),
    findall(Result,
            ( member(Row, SourceRows),
              wp_patch_collect_row(Row, Snapshots, Result)
            ),
            Results),
    findall(Entry, ( member(R, Results), R = entry(Entry, _) ), Files),
    findall(Codes, ( member(R, Results), R = entry(_, Codes) ), CodeLists),
    append(CodeLists, PatchCodes),
    findall(Skip, ( member(R, Results), R = skipped(Skip) ), Skipped),
    length(PatchCodes, Bytes),
    wp_bool_json(Enabled, EnabledJ),
    (   Out == ''
    ->  PatchPath = ''
    ;   wp_file(Out, 'changes.patch', PatchPath),
        write_file_from_codes(PatchPath, PatchCodes)
    ),
    PatchJson = json([enabled-EnabledJ, path-PatchPath, bytes-Bytes,
                      files-Files, skipped-Skipped]),
    ( Out == '' -> true ; wp_write_json_file(Out, 'patch.json', PatchJson) ).

wp_patch_collect_row(Row, Snapshots, Result) :-
    wp_json_get(Row, status, '', Status),
    wp_json_get(Row, written, '', Written),
    (   memberchk(Status, [written, replaced, embedded, embedded_updated]),
        Written \== ''
    ->  (   catch(wp_patch_entry_result(Row, Snapshots, Written, Status,
                                        Result0), _, fail)
        ->  Result = Result0
        ;   wp_patch_skip_result(Row, 'patch entry could not be built',
                                Skip),
            Result = skipped(Skip)
        )
    ;   memberchk(Status, [conflict, writer_failed])
    ->  wp_patch_skip_result(Row, 'change was not applied', Skip),
        Result = skipped(Skip)
    ;   Result = none
    ).

wp_patch_entry_result(Row, Snapshots, Written, Status, Result) :-
    wp_json_get(Row, file, '', File),
    wp_json_get(Row, target, '', Target),
    (   member(Snap, Snapshots),
        Snap = snap(Written, OldState, _, _)
    ->  true
    ;   OldState = none
    ),
    (   catch(read_file_to_codes(Written, NewCodes), _, fail)
    ->  NewOk = true
    ;   NewCodes = [], NewOk = false
    ),
    NewOk == true,
    (   OldState = existed(OldCodes)
    ->  OldKind = modified,
        format(atom(OldLabel), 'a/~w', [File]),
        format(atom(NewLabel), 'b/~w', [File])
    ;   OldState == missing
    ->  OldKind = added,
        OldCodes = [],
        OldLabel = '/dev/null',
        format(atom(NewLabel), 'b/~w', [File])
    ;   OldState == unreadable
    ->  fail
    ;   fail
    ),
    wp_unified_diff(OldCodes, NewCodes, OldLabel, NewLabel, DiffCodes),
    length(DiffCodes, Chars),
    Entry = json([file-File, target-Target, old-OldKind, status-Status,
                  path-Written, diff_chars-Chars]),
    Result = entry(Entry, DiffCodes).

wp_patch_skip_result(Row, DefaultDetail, Skip) :-
    wp_json_get(Row, file, '', File0),
    wp_json_get(Row, target, '', Target0),
    wp_json_get(Row, status, '', Status),
    wp_json_get(Row, detail, '', Detail0),
    ( Detail0 == '' -> Detail = DefaultDetail ; Detail = Detail0 ),
    Skip = json([file-File0, target-Target0, status-Status,
                 detail-Detail]).

wp_unified_diff(OldCodes, NewCodes, OldLabel, NewLabel, Codes) :-
    c_temp_dir(bugyguard_patch, Dir),
    wp_file(Dir, 'old', OldFile),
    wp_file(Dir, 'new', NewFile),
    write_file_from_codes(OldFile, OldCodes),
    write_file_from_codes(NewFile, NewCodes),
    codegen_shell_quote(OldFile, QOld),
    codegen_shell_quote(NewFile, QNew),
    codegen_shell_quote(OldLabel, QOldLabel),
    codegen_shell_quote(NewLabel, QNewLabel),
    format(atom(Cmd),
           'diff -u --label ~w --label ~w ~w ~w',
           [QOldLabel, QNewLabel, QOld, QNew]),
    catch(proc_run(Cmd, 30000, Codes0, _), _, Codes0 = []),
    catch(delete_file(OldFile), _, true),
    catch(delete_file(NewFile), _, true),
    codegen_shell_quote(Dir, QDir),
    format(atom(RmCmd), 'rm -rf ~w', [QDir]),
    catch(proc_run(RmCmd, 10000, _, _), _, true),
    Codes = Codes0.

wp_target_file_for(Target, Name, Paths, File) :-
    (   memberchk(Target-Path, Paths), Path \== ''
    ->  File = Path
    ;   wp_target_file(Target, Name, File)
    ).

wp_target_paths(Options, Paths) :-
    wp_opt(Options, paths, none, PJson),
    (   PJson \== none, PJson \= json(_)
    ->  throw(wp_bad_paths('paths must be a JSON object'))
    ;   true
    ),
    findall(T-P,
            ( member(T, [cocolog, python, c, cicilang]),
              wp_target_path_for(T, Options, PJson, P)
            ),
            Paths).

wp_target_path_for(T, Options, PJson, P) :-
    (   memberchk(target_path(T, P0), Options), P0 \== none
    ->  wp_path_atom(P0, P)
    ;   PJson = json(Pairs), memberchk(T-P1, Pairs)
    ->  wp_path_atom(P1, P)
    ;   P = ''
    ),
    wp_check_target_path(P).

wp_path_atom(X, A) :-
    ( atom(X) -> A = X ; string(X) -> atom_string(A, X) ; atom_string(A, X) ).

wp_check_target_path('') :- !.
wp_check_target_path(P) :-
    atom(P),
    P \== '',
    \+ sub_atom(P, 0, 1, _, '/'),
    atomic_list_concat(Parts, '/', P),
    Parts \== [],
    forall(member(Part, Parts),
           ( Part \== '', Part \== '.', Part \== '..' )),
    \+ sub_atom(P, _, 1, _, '\\'),
    !.
wp_check_target_path(P) :-
    format(atom(M), 'target path must be a safe relative path: ~w', [P]),
    throw(wp_bad_paths(M)).

wp_targets_sources([], _, _, _, _, _, _, _, [], [], []).
wp_targets_sources([T|Ts], Name, Program, Out, WriteDir, Paths, Replace,
                   Embed, [Row|Rows], Applied, Conflicts) :-
    (   catch(program_source(T, Program, Src), _, fail)
    ->  true
    ;   Src = none
    ),
    (   Src \== none, atom(Src)
    ->  SrcOk = true,
        wp_target_file_for(T, Name, Paths, FileName),
        atom_codes(Src, SrcCodes),
        (   Out == '' -> ArtPath = ''
        ;   wp_file(Out, FileName, ArtPath),
            wp_ensure_parent_dir(ArtPath),
            write_file_from_codes(ArtPath, SrcCodes)
        ),
        (   WriteDir == ''
        ->  Written = '', ApplyStatus = not_written, DiffPath = '',
            Detail = ''
        ;   wp_file(WriteDir, FileName, Written),
            wp_apply_workspace(WriteDir, Written, T, Name, Src, SrcCodes,
                               Out, FileName, Replace, Embed,
                               ApplyStatus, DiffPath, Detail)
        ),
        (   ArtPath \== '' -> Path = ArtPath ; Path = Written )
    ;   SrcOk = false,
        FileName = '', Written = '', Path = '', ApplyStatus = writer_failed,
        DiffPath = '', Detail = 'writer refused the program',
        SrcCodes = []
    ),
    wp_bool_json(SrcOk, OkJ),
    (   is_list(SrcCodes) -> length(SrcCodes, NChars) ; NChars = 0 ),
    Row = json([target-T, ok-OkJ, file-FileName, path-Path,
                written-Written, status-ApplyStatus, diff-DiffPath,
                chars-NChars, detail-Detail]),
    (   ApplyStatus == written
    ->  A = [json([file-FileName, target-T, path-Written,
                   status-written])], C = []
    ;   ApplyStatus == replaced
    ->  A = [json([file-FileName, target-T, path-Written,
                   status-replaced, diff-DiffPath])], C = []
    ;   ApplyStatus == embedded
    ->  A = [json([file-FileName, target-T, path-Written,
                   status-embedded, diff-DiffPath])], C = []
    ;   ApplyStatus == embedded_updated
    ->  A = [json([file-FileName, target-T, path-Written,
                   status-embedded_updated, diff-DiffPath])], C = []
    ;   ApplyStatus == conflict
    ->  A = [], C = [json([file-FileName, target-T, path-Written,
                           status-conflict, detail-Detail])]
    ;   A = [], C = []
    ),
    wp_targets_sources(Ts, Name, Program, Out, WriteDir, Paths, Replace,
                       Embed, Rows, Applied1, Conflicts1),
    append(A, Applied1, Applied),
    append(C, Conflicts1, Conflicts).

wp_apply_workspace(_WriteDir, Written, T, Name, Src, SrcCodes, Out,
                   FileName, Replace, Embed, ApplyStatus, DiffPath, Detail) :-
    wp_ensure_parent_dir(Written),
    (   exists_file(Written)
    ->  (   catch(read_file_to_codes(Written, OldCodes), _, fail)
        ->  (   nonvar(OldCodes)
            ->  atom_codes(OldAtom, OldCodes),
                (   OldAtom == Src
                ->  ApplyStatus = same, DiffPath = '', Detail = ''
                ;   Replace == true
                ->  wp_write_diff(Out, FileName, OldCodes, SrcCodes,
                                  DiffPath),
                    write_file_from_codes(Written, SrcCodes),
                    ApplyStatus = replaced, Detail = ''
                ;   Embed == true
                ->  wp_embed_source(T, Name, Src, OldCodes, Out, FileName,
                                    EmbedCodes, ApplyStatus, DiffPath,
                                    Detail),
                    (   ApplyStatus == conflict
                    ->  true
                    ;   write_file_from_codes(Written, EmbedCodes)
                    )
                ;   ApplyStatus = conflict, DiffPath = '',
                    Detail = 'workspace file differs'
                )
            ;   Replace == true
            ->  write_file_from_codes(Written, SrcCodes),
                ApplyStatus = replaced, DiffPath = '', Detail = ''
            ;   Embed == true
            ->  ApplyStatus = conflict, DiffPath = '',
                Detail = 'workspace file could not be read'
            ;   ApplyStatus = conflict, DiffPath = '',
                Detail = 'workspace file could not be read'
            )
        ;   ApplyStatus = conflict, DiffPath = '',
            Detail = 'workspace file could not be read'
        )
    ;   Embed == true
    ->  wp_embed_block(T, Name, Src, BlockAtom),
        atom_codes(BlockAtom, Block0),
        append(Block0, [10], BlockCodes),
        write_file_from_codes(Written, BlockCodes),
        ApplyStatus = written, DiffPath = '', Detail = ''
    ;   write_file_from_codes(Written, SrcCodes),
        ApplyStatus = written, DiffPath = '', Detail = ''
    ).

wp_embed_marker(cocolog, begin, Name, Marker) :- !,
    format(atom(Marker), '% bugyguard:begin ~w', [Name]).
wp_embed_marker(cocolog, end, Name, Marker) :- !,
    format(atom(Marker), '% bugyguard:end ~w', [Name]).
wp_embed_marker(python, begin, Name, Marker) :- !,
    format(atom(Marker), '# bugyguard:begin ~w', [Name]).
wp_embed_marker(python, end, Name, Marker) :- !,
    format(atom(Marker), '# bugyguard:end ~w', [Name]).
wp_embed_marker(c, begin, Name, Marker) :- !,
    format(atom(Marker), '/* bugyguard:begin ~w */', [Name]).
wp_embed_marker(c, end, Name, Marker) :- !,
    format(atom(Marker), '/* bugyguard:end ~w */', [Name]).

wp_embed_block(T, Name, Src, BlockAtom) :-
    wp_embed_marker(T, begin, Name, Begin),
    wp_embed_marker(T, end, Name, End),
    wp_ensure_newline_atom(Src, SrcN),
    atom_concat(Begin, '\n', B1),
    atom_concat(B1, SrcN, B2),
    atom_concat(B2, End, BlockAtom).

wp_ensure_newline_atom(Atom, AtomN) :-
    atom_length(Atom, N),
    (   N > 0,
        N1 is N - 1,
        sub_atom(Atom, N1, 1, 0, '\n')
    ->  AtomN = Atom
    ;   atom_concat(Atom, '\n', AtomN)
    ).

wp_embed_source(T, Name, Src, OldCodes, Out, FileName, NewCodes,
                ApplyStatus, DiffPath, Detail) :-
    atom_codes(OldAtom, OldCodes),
    wp_embed_marker(T, begin, Name, Begin),
    wp_embed_marker(T, end, Name, End),
    wp_embed_block(T, Name, Src, BlockAtom),
    (   sub_atom(OldAtom, BPos, BLen, _, Begin)
    ->  atom_length(OldAtom, Total),
        BEnd is BPos + BLen,
        RestLen is Total - BEnd,
        sub_atom(OldAtom, BEnd, RestLen, 0, Rest),
        (   sub_atom(Rest, EPos, ELen, _, End)
        ->  sub_atom(OldAtom, 0, BPos, _, Prefix),
            TStart is BEnd + EPos + ELen,
            TLen is Total - TStart,
            sub_atom(OldAtom, TStart, TLen, 0, Tail),
            atom_concat(Prefix, BlockAtom, Tmp),
            atom_concat(Tmp, Tail, NewAtom),
            atom_codes(NewAtom, NewCodes),
            ApplyStatus = embedded_updated,
            wp_write_diff(Out, FileName, OldCodes, NewCodes, DiffPath),
            Detail = ''
        ;   NewCodes = OldCodes,
            ApplyStatus = conflict,
            DiffPath = '',
            Detail = 'unterminated bugyguard block'
        )
    ;   (   OldCodes == []
        ->  atom_concat(BlockAtom, '\n', NewAtom)
        ;   wp_ensure_newline_atom(OldAtom, OldN),
            atom_concat(OldN, '\n', Sep),
            atom_concat(Sep, BlockAtom, Tmp),
            atom_concat(Tmp, '\n', NewAtom)
        ),
        atom_codes(NewAtom, NewCodes),
        ApplyStatus = embedded,
        wp_write_diff(Out, FileName, OldCodes, NewCodes, DiffPath),
        Detail = ''
    ).

wp_write_diff(Out, FileName, OldCodes, NewCodes, DiffPath) :-
    (   Out == ''
    ->  DiffPath = ''
    ;   wp_ensure_dir_out(Out, patches, PatchesDir),
        wp_file(PatchesDir, FileName, OldFile0),
        atom_concat(OldFile0, '.old', OldFile),
        atom_concat(OldFile0, '.new', NewFile),
        atom_concat(OldFile0, '.diff', DiffPath),
        wp_ensure_parent_dir(OldFile),
        write_file_from_codes(OldFile, OldCodes),
        write_file_from_codes(NewFile, NewCodes),
        codegen_shell_quote(OldFile, QOld),
        codegen_shell_quote(NewFile, QNew),
        codegen_shell_quote(DiffPath, QDiff),
        atomic_list_concat(['old/', FileName], OldLabel),
        atomic_list_concat(['new/', FileName], NewLabel),
        codegen_shell_quote(OldLabel, QOldLabel),
        codegen_shell_quote(NewLabel, QNewLabel),
        format(atom(Cmd),
               'diff -u --label ~w --label ~w ~w ~w > ~w 2>/dev/null',
               [QOldLabel, QNewLabel, QOld, QNew, QDiff]),
        catch(proc_run(Cmd, 30000, _, _), _, true),
        catch(delete_file(OldFile), _, true),
        catch(delete_file(NewFile), _, true)
    ).

wp_written_rows(Rows, WrittenRows) :-
    findall(json([file-F, language-T, path-P]),
            ( member(Row, Rows),
              wp_json_get(Row, written, '', P), P \== '',
              wp_json_get(Row, file, '', F),
              wp_json_get(Row, target, '', T)
            ),
            WrittenRows).

length_atom_chars(Atom, N) :-
    ( atom(Atom) -> atom_length(Atom, N) ; N = 0 ).

wp_execute_targets([], _, _, _, _, [], true, []).
wp_execute_targets([T|Ts], Program, Calls, Refs, Out,
                   [Row|Rows], Pass, Wrongs) :-
    wp_execute_target(T, Program, Calls, Refs, Right, Total, Detail, WrongT),
    ( Right =:= Total, Total > 0 -> PassT = true
    ; PassT = false
    ),
    wp_bool_json(PassT, PassJ),
    Row = json([target-T, pass-PassJ, cases_right-Right,
                cases_total-Total, detail-Detail]),
    wp_execute_targets(Ts, Program, Calls, Refs, Out,
                       Rows, PassRest, WrongsRest),
    ( PassT == true -> Pass = PassRest ; Pass = false ),
    append(WrongT, WrongsRest, Wrongs).

wp_execute_target(T, Program, Calls, Refs, Right, Total, Detail, Wrongs) :-
    length(Calls, Total),
    (   Calls == []
    ->  Right = 0, Detail = 'no examples', Wrongs = []
    ;   catch(program_run(T, Program, Calls, Result), E,
              Result = failed(run_exception, E)),
        (   Result = outcomes(Pairs)
        ->  findall(W,
                ( member(Id-Exp, Refs),
                  memberchk(Id-Got, Pairs),
                  \+ wp_outcome_same(Exp, Got),
                  format(atom(W), '~w call ~w want ~q got ~q',
                         [T, Id, Exp, Got])
                ),
                Wrongs0),
            length(Wrongs0, NW),
            Right is Total - NW,
            Wrongs = Wrongs0,
            Detail = ''
        ;   Result = failed(Stage, Text)
        ->  Right = 0,
            format(atom(Detail), '~w failed ~q ~q', [T, Stage, Text]),
            Wrongs = []
        ;   Right = 0, Detail = 'no outcomes', Wrongs = []
        )
    ).

%% Executable reproductions of failing calls/test commands (in addition to
%% the JSON counterexample rows). Python targets get a runnable regression
%% script backed by regressions.json; a failing external test command gets a
%% rerunnable shell script.
wp_save_exec_regressions('', _, _, _, _, _, _, _, _, []) :- !.
wp_save_exec_regressions(Out, Calls, Refs, SourceRows,
                         WorkspaceWrongs, ExecWrongs, TestCmd,
                         WriteDir, TestWrongs, Saved) :-
    AllWrongs0 = WorkspaceWrongs,
    append(AllWrongs0, ExecWrongs, AllWrongs),
    findall(Row,
            ( member(W, AllWrongs),
              wp_wrong_call_id(W, Id),
              memberchk(Id-call(F, Args), Calls),
              memberchk(Id-Outcome, Refs),
              ( memberchk('python'-T, [Target-T]) ; true ),
              wp_call_wrong_target(W, Target),
              Target == python,
              wp_python_target_path(SourceRows, Path),
              wp_outcome_json(Outcome, OutcomeJ),
              Row = json([target-python, id-Id, function-F, args-Args,
                          target_path-Path, expected-OutcomeJ])
            ),
            PyRows0),
    sort(PyRows0, PyRows),
    wp_save_exec_files(Out, PyRows, TestCmd, WriteDir, TestWrongs, Saved),
    length(Saved, _).

wp_save_exec_files(Out, PyRows, TestCmd, WriteDir, TestWrongs, Saved) :-
    findall(Rel,
            ( PyRows \== [],
              Rel = 'counterexamples/regressions.json',
              wp_ensure_dir_out(Out, 'counterexamples', _),
              wp_file(Out, Rel, F1),
              json_codes(json([tool-bugyguard, kind-regressions,
                               calls-PyRows]), Codes1),
              append(Codes1, [10], Cs1),
              write_file_from_codes(F1, Cs1)
            ),
            S1),
    findall(Rel,
            ( PyRows \== [],
              Rel = 'counterexamples/python-regressions.py',
              wp_ensure_dir_out(Out, 'counterexamples', _),
              wp_file(Out, Rel, F2),
              wp_python_regression_script(Script),
              atom_codes(Script, C2),
              write_file_from_codes(F2, C2),
              wp_make_executable(F2)
            ),
            S2),
    findall(Rel,
            ( TestWrongs \== [],
              TestCmd \== '',
              Rel = 'counterexamples/reproduce-test.sh',
              wp_ensure_dir_out(Out, 'counterexamples', _),
              wp_file(Out, Rel, F3),
              ( WriteDir == '' -> Dir = '.' ; Dir = WriteDir ),
              codegen_shell_quote(Dir, QDir),
              format(atom(Script3),
                     '#!/bin/sh\nset -e\ncd ~w\n~w\n', [QDir, TestCmd]),
              atom_codes(Script3, C3),
              write_file_from_codes(F3, C3),
              wp_make_executable(F3)
            ),
            S3),
    append(S1, S2, A), append(A, S3, Saved).

wp_make_executable(File) :-
    codegen_shell_quote(File, Q),
    format(atom(Cmd), 'chmod +x ~w 2>/dev/null', [Q]),
    catch(proc_run(Cmd, 5000, _, _), _, true).

wp_wrong_call_id(W, Id) :-
    atom_codes(W, Cs),
    atom_codes(A, Cs),
    split_string(A, " ", "", Parts),
    append(_, ["call", IdS|_], Parts),
    atom_string(IdA, IdS),
    atom_number(IdA, Id), integer(Id).

wp_call_wrong_target(W, Target) :-
    downcase_atom(W, L),
    ( sub_atom(L, _, _, _, 'workspace python call') -> Target = python
    ; sub_atom(L, 0, _, _, 'python call') -> Target = python
    ; sub_atom(L, _, _, _, 'workspace c call') -> Target = c
    ; sub_atom(L, 0, _, _, 'c call') -> Target = c
    ; sub_atom(L, _, _, _, 'workspace cocolog call') -> Target = cocolog
    ; sub_atom(L, 0, _, _, 'cocolog call') -> Target = cocolog
    ; Target = none
    ).

wp_python_target_path(SourceRows, Path) :-
    member(Row, SourceRows),
    wp_json_get(Row, target, none, python),
    wp_json_get(Row, path, '', Path0),
    atom(Path0), Path0 \== '',
    Path = Path0.

wp_outcome_json(value(V), json([kind-value, value-V])) :- !.
wp_outcome_json(raised(K), json([kind-raised, error-K])) :- !.
wp_outcome_json(O, json([kind-other, text-Text])) :-
    format(atom(Text), '~q', [O]).

wp_python_regression_script(Script) :-
    format(atom(Script),
'#!/usr/bin/env python3\nimport importlib.util\nimport json\nimport os\nimport sys\n\nhere = os.path.dirname(os.path.abspath(__file__))\ndata = json.load(open(os.path.join(here, "regressions.json")))\n\ndef load(path):\n    spec = importlib.util.spec_from_file_location("_bugyguard_regression_target", path)\n    mod = importlib.util.module_from_spec(spec)\n    spec.loader.exec_module(mod)\n    return mod\n\nfailed = 0\nfor case in data.get("calls", []):\n    mod = load(case["target_path"])\n    fn = getattr(mod, case["function"])\n    try:\n        got = {"kind": "value", "value": fn(*case["args"])}\n    except Exception as e:\n        got = {"kind": "raised", "error": getattr(e, "kind", type(e).__name__)}\n    expected = case["expected"]\n    if got != expected:\n        failed += 1\n        print("FAIL", case["function"], case["args"], "want", expected, "got", got)\n    else:\n        print("ok  ", case["function"], case["args"])\nsys.exit(1 if failed else 0)\n', []).

wp_save_wrongs(Out, Wrongs, Saved) :-
    (   Out == '', Wrongs == []
    ->  Saved = []
    ;   Wrongs == []
    ->  Saved = []
    ;   wp_ensure_dir_out(Out, 'counterexamples', _),
        wp_save_wrong_list(Out, Wrongs, 1, Saved)
    ).

wp_save_wrong_list(_, [], _, []).
wp_save_wrong_list(Out, [W|Ws], I, [Rel|Rels]) :-
    format(atom(Name), 'counterexamples/exec-~w.json', [I]),
    Rel = Name,
    wp_file(Out, Name, File),
    json_codes(json([stage-execution, wrong-W]), Codes),
    append(Codes, [10], Cs),
    write_file_from_codes(File, Cs),
    I1 is I + 1,
    wp_save_wrong_list(Out, Ws, I1, Rels).

%% ---- fact evidence and statuses ---------------------------------------
%%
%% PROGRAM.md's rule: a model's fact starts proposed; facts verified by
%% executable reference checks are verified; a definition with every
%% example verified is supported; contradicted facts/faults are rejected.

%% ---- fact evidence and statuses ---------------------------------------
%%
%% Evidence levels are explicit: model claims start proposed; checks against
%% supplied examples make them consistent; compiled targets that match the IR
%% are target_equivalent; only configured external tests can be
%% externally_verified, and only a separate semantic review can be
%% adversarially_reviewed. Closure review checks these claims, not semantics.

wp_evidence_planned(Program, Sheets, CheckErrs, MismatchAtoms,
                    WorkspaceRows, TestJson, TestStatus, EvidenceJson) :-
    findall(json([function-F, status-St, provenance-model,
                  evidence-supplied_examples, check-ir_example_agreement,
                  independent- @(false)]),
            ( member(sheet(F, _, _, _, _, Exs, _), Sheets),
              wp_definition_status(Program, F, Exs, St)
            ),
            DefRows),
    findall(json([claim-Claim, status-St, provenance-model,
                  evidence-supplied_example, check-ir_example_agreement,
                  independent- @(false)]),
            ( member(sheet(F, _, _, _, _, Exs, _), Sheets),
              member(example(Args, Outcome), Exs),
              (   wp_example_matches(Program, F, Args, Outcome)
              ->  St = consistent
              ;   St = rejected
              ),
              format(atom(Claim), '~w~q = ~q', [F, Args, Outcome])
            ),
            FactRows),
    findall(json([target-T, status-St, provenance-model,
                  evidence-compiled_workspace, check-target_vs_ir,
                  independent- @(false)]),
            ( member(Row, WorkspaceRows),
              wp_json_get(Row, target, '', T),
              wp_json_get(Row, pass, @(false), PassJ),
              ( PassJ == @(true) -> St = target_equivalent ; St = rejected )
            ),
            TargetRows),
    wp_external_test_evidence(TestJson, TestStatus, ExternalJson),
    SemanticJson = json([status-not_run, independent- @(false),
                         note-'closure review checks consistency only; semantic adversarial review has not run']),
    wp_rows_with_status(DefRows, proposed, NPropDefs),
    wp_rows_with_status(DefRows, consistent, NConsDefs),
    wp_rows_with_status(FactRows, consistent, NConsFacts),
    wp_rows_with_status(FactRows, rejected, NRejectedFacts),
    wp_rows_with_status(TargetRows, target_equivalent, NTargetEq),
    wp_rows_with_status(TargetRows, rejected, NRejectedTargets),
    append(CheckErrs, MismatchAtoms, RejectedErrors),
    length(RejectedErrors, NErr),
    wp_json_get(ExternalJson, status, not_configured, ExtStatus),
    ( ExtStatus == externally_verified -> NExtVerified = 1 ; NExtVerified = 0 ),
    ( ExtStatus == rejected -> NExtRejected = 1 ; NExtRejected = 0 ),
    NProposed is NPropDefs,
    NConsistent is NConsDefs + NConsFacts,
    NRejected is NRejectedFacts + NRejectedTargets + NErr + NExtRejected,
    Counts = json([proposed-NProposed, consistent-NConsistent,
                   target_equivalent-NTargetEq,
                   externally_verified-NExtVerified,
                   adversarially_reviewed-0, rejected-NRejected]),
    EvidenceJson = json([provenance-model, independent- @(false),
                         status_note-'model claims are checked for consistency with supplied examples; independent verification requires externally_verified external tests and adversarially_reviewed semantic review',
                         definitions-DefRows, facts-FactRows,
                         target_equivalence-TargetRows,
                         external_tests-ExternalJson,
                         semantic_review-SemanticJson,
                         rejected_errors-RejectedErrors,
                         counts-Counts]).
wp_example_matches(Program, F, Args, Outcome) :-
    catch(( program_call(Program, F, Args, [steps(1000000)], Got),
            pls_same(Outcome, Got) ), _, fail).

wp_external_test_evidence(TestJson, TestStatus, json(
        [configured-ConfJ, status-Status, independent-IndJ,
         pass-PassJ, command-Cmd, log-Log, exit-Exit,
         evidence-external_test_configuration])) :-
    wp_json_get(TestJson, configured, @(false), ConfJ),
    wp_json_get(TestJson, pass, @(false), PassJ),
    wp_json_get(TestJson, command, '', Cmd),
    wp_json_get(TestJson, log, '', Log),
    wp_json_get(TestJson, exit, '', Exit),
    (   TestStatus == not_configured
    ->  Status = not_configured, IndJ = @(false)
    ;   TestStatus == passed
    ->  Status = externally_verified, IndJ = @(true)
    ;   Status = rejected, IndJ = @(true)
    ).

wp_rows_with_status(Rows, Status, N) :-
    findall(1, ( member(Row, Rows), wp_json_get(Row, status, none, Status) ), Ps),
    length(Ps, N).

wp_definition_status(Program, F, Exs, consistent) :-
    Exs \== [],
    forall(member(example(Args, Outcome), Exs),
           catch(( program_call(Program, F, Args, [steps(1000000)], Got),
                   pls_same(Outcome, Got) ), _, fail)),
    !.
wp_definition_status(_, _, _, proposed).

wp_evidence_failed(Faults, json([provenance-model, independent- @(false),
                                 definitions-[], facts-[],
                                 target_equivalence-[],
                                 external_tests-json([configured- @(false),
                                     status-not_configured,
                                     independent- @(false),
                                     pass- @(false)]),
                                 semantic_review-json([status-not_run,
                                     independent- @(false)]),
                                 rejected_errors-Faults,
                                 counts-Counts])) :-
    length(Faults, N),
    Counts = json([proposed-0, consistent-0, target_equivalent-0,
                   externally_verified-0, adversarially_reviewed-0,
                   rejected-N]).

%% ---- workspace verification -------------------------------------------
%%
%% When write_dir is given, the actual files in the workspace are run on
%% the example calls via the compiler drivers (not the IR's temporary
%% re-writing), and compared with the reference outcomes.

wp_verify_workspace('', _, _, _, _, _, _, [], true, []) :- !.
wp_verify_workspace(_WriteDir, Targets, Program, Calls, Refs, SourceRows,
                    Out, Rows, Pass, Wrongs) :-
    findall(Row-WrongT,
            ( member(T, Targets),
              wp_verify_workspace_target(T, Program, Calls, Refs,
                                         SourceRows, Row, WrongT)
            ),
            RW),
    findall(R, ( member(R-_, RW), R = R ), Rows0),
    findall(W, ( member(_-Ws, RW), member(W, Ws) ), Wrongs),
    (   Rows0 == []
    ->  Rows = [], Pass = true
    ;   findall(1, ( member(R, Rows0), wp_json_get(R, pass, @(false), @(true)) ), Ps),
        length(Ps, NP), length(Rows0, NR),
        ( NP =:= NR -> Pass = true ; Pass = false ),
        Rows = Rows0
    ),
    (   Out == '' -> true
    ;   wp_bool_json(Pass, PassJ),
        wp_write_json_file(Out, 'workspace_verification.json',
            json([stage-workspace_verification,
                  pass-PassJ, targets-Rows,
                  wrong_cases-Wrongs]))
    ).

wp_verify_workspace_target(T, Program, Calls, Refs, SourceRows,
                           json([target-T, pass-PassJ, cases_right-Right,
                                 cases_total-Total, file-File, detail-Detail]),
                           Wrongs) :-
    (   member(Row, SourceRows),
        wp_json_get(Row, target, none, T),
        wp_json_get(Row, written, '', Written), Written \== '',
        wp_json_get(Row, ok, no, Ok0), Ok0 == @(true)
    ->  wp_verify_written_file(T, Written, Program, Calls, Refs,
                               File, Right, Total, Detail, Wrongs, Pass)
    ;   Right = 0, Total = 0, File = '', Detail = 'no written file',
        Wrongs = [], Pass = false
    ),
    (   Pass == true -> PassJ = @(true) ; PassJ = @(false) ).

wp_verify_written_file(T, Written, Program, Calls, Refs, File, Right, Total,
                       Detail, Wrongs, Pass) :-
    length(Calls, Total),
    catch(read_file_to_codes(Written, Codes), _, fail),
    wp_file_base(Written, File),
    c_temp_dir(bugyguard_verify, Dir),
    wp_file(Dir, File, Copy),
    write_file_from_codes(Copy, Codes),
    (   T == python
    ->  program_python_driver(Program, File, Calls, Driver),
        wp_file(Dir, 'driver.py', DriverFile),
        wp_write_atom(DriverFile, Driver),
        format(atom(Cmd), 'cd ~w && python3 -I -B driver.py',
               [Dir])
    ;   T == c
    ->  program_c_driver(Program, File, Calls, Driver),
        wp_file(Dir, 'driver.c', DriverFile),
        wp_write_atom(DriverFile, Driver),
        format(atom(Cmd),
               'cd ~w && clang -std=c17 -O2 -o driver driver.c -lm && ./driver',
               [Dir])
    ;   T == cocolog
    ->  program_cocolog_driver(Program, File, Calls, Driver),
        wp_file(Dir, 'driver.pl', DriverFile),
        wp_write_atom(DriverFile, Driver),
        current_prolog_flag(executable, Exe),
        format(atom(Cmd), 'cd ~w && ~w -s driver.pl', [Dir, Exe])
    ),
    catch(proc_run(Cmd, 120000, OutCodes, Exit), E,
          ( OutCodes = [], Exit = error(E) )),
    atom_codes(OutText, OutCodes),
    (   Exit == 0
    ->  catch(pgr_outcomes(OutCodes, Calls, Pairs), _, fail),
        (   nonvar(Pairs)
        ->  wp_compare_outcomes(Refs, Pairs, T, Right, Total, Wrongs),
            Detail = ''
        ;   Right = 0, Wrongs = [], Detail = 'driver output not readable'
        )
    ;   Right = 0, Wrongs = [],
        format(atom(Detail), 'workspace run exit ~w: ~w', [Exit, OutText])
    ),
    ( Right =:= Total, Total > 0 -> Pass = true
    ; Pass = false
    ),
    c_clean_dir(Dir).

wp_compare_outcomes(Refs, Pairs, T, Right, Total, Wrongs) :-
    length(Refs, Total),
    findall(W,
            ( member(Id-Exp, Refs),
              ( memberchk(Id-Got, Pairs) -> true ; Got = missing ),
              \+ wp_outcome_same(Exp, Got),
              format(atom(W), 'workspace ~w call ~w want ~q got ~q',
                     [T, Id, Exp, Got])
            ),
            Wrongs),
    length(Wrongs, NW),
    Right is Total - NW.

wp_file_base(Path, Base) :-
    atom_codes(Path, Cs),
    reverse(Cs, R), take_until_slash(R, RB), reverse(RB, B), atom_codes(Base, B).
take_until_slash([47|_], []) :- !.
take_until_slash([C|Cs], [C|Out]) :- take_until_slash(Cs, Out).
take_until_slash([], []).

wp_pass_json(true, @(true)) :- !.
wp_pass_json(false, @(false)).

%% ---- task bundle runner -------------------------------------------------

workflow_bundle_run(BundleJson, Options, Report) :-
    get_time(T0),
    wp_opt(Options, out, '', Out0),
    (   Out0 == ''
    ->  get_time(TO), Ti is round(TO),
        format(atom(Out), '/tmp/bugyguard-bundle-~d', [Ti])
    ;   Out = Out0
    ),
    wp_ensure_dir(Out),
    wp_opt(Options, write_dir, '', WriteDir),
    ( WriteDir == '' -> true ; wp_ensure_dir(WriteDir) ),
    wp_opt(Options, test_cmd, '', TestCmd0),
    wp_atom_norm(TestCmd0, TestCmd),
    wp_opt(Options, test_timeout, 120000, TestTimeout0),
    (   integer(TestTimeout0), TestTimeout0 > 0
    ->  TestTimeout = TestTimeout0
    ;   TestTimeout = 120000
    ),
    wp_opt(Options, rollback_on_failure, false, Rollback0),
    wp_bool_norm(Rollback0, Rollback),
    wp_opt(Options, commit_message, '', CommitMsg0),
    wp_atom_norm(CommitMsg0, CommitMsg),
    wp_opt(Options, name, bundle, BundleName),
    wp_git_before(WriteDir, GitBefore),
    wp_bundle_input_tasks(BundleJson, Tasks, InputError),
    (   InputError \== ''
    ->  TasksRun = false,
        TaskRows = [],
        OutDirs = [],
        Requested = 0,
        Error = InputError
    ;   length(Tasks, Requested),
        wp_bundle_run_tasks(Tasks, 1, Options, Out,
                            TasksRun, TaskRows, OutDirs, Error)
    ),
    length(TaskRows, Completed),
    wp_bundle_collect_snapshots(OutDirs, Snapshots),
    wp_bundle_sum_usage(TaskRows, Tokens),
    (   TasksRun == true
    ->  wp_run_test_cmd(TestCmd, TestTimeout, WriteDir, Out,
                        TestJson, TestPass, TestWrongs),
        wp_test_status(TestJson, _BundleTestStatus, TestsOk),
        wp_save_wrongs(Out, TestWrongs, _SavedTestWrongs)
    ;   TestPass = false,
        TestsOk = false,
        wp_bundle_test_skipped(TestCmd, TestTimeout, WriteDir, TestJson)
    ),
    ( TasksRun == true, TestsOk == true -> BasePass = true ; BasePass = false ),
    wp_bundle_applied_rows(TaskRows, AppliedRows),
    wp_git_finish(WriteDir, GitBefore, CommitMsg, BasePass,
                  AppliedRows, GitJson, GitCommitted, GitPass),
    ( BasePass == true, GitPass == true -> AllPass = true ; AllPass = false ),
    (   Rollback == true, AllPass == false
    ->  wp_rollback_workspace(Snapshots, Out, RollbackRows, RolledBack)
    ;   RollbackRows = [], RolledBack = false
    ),
    wp_bundle_patch(Out, WriteDir, OutDirs, BundlePatchJson),
    ( AllPass == true -> PassJ = @(true) ; PassJ = @(false) ),
    wp_bool_json(Rollback, RollbackJ),
    wp_bool_json(RolledBack, RolledBackJ),
    wp_bool_json(GitCommitted, GitCommittedJ),
    wp_bool_json(TestPass, TestPassJ),
    wp_bool_json(TasksRun, TasksRunJ),
    get_time(T1),
    Total0 is T1 - T0,
    TotalSec is round(Total0 * 1000) / 1000,
    wp_budget(Options, BundleBudget),
    wp_opt(Options, random_cases, 0, BundleRC),
    wp_opt(Options, random_seed, 20261228, BundleRS),
    wp_limits_json(BundleBudget, BundleRC, BundleRS, BundleLimitsJson),
    QualityJson = json([pass-PassJ, task_count-Requested,
                        tasks_completed-Completed, tasks_run-TasksRunJ,
                        tasks-TaskRows, test_pass-TestPassJ, test-TestJson,
                        limits-BundleLimitsJson,
                        rollback_on_failure-RollbackJ,
                        rolled_back-RolledBackJ, rollback-RollbackRows,
                        git-GitJson, git_committed-GitCommittedJ,
                        patch-BundlePatchJson,
                        error-Error]),
    ReportJson = json([tool-bugyguard, kind-bundle, name-BundleName,
                       pass-PassJ, tasks_requested-Requested,
                       tasks_completed-Completed, tasks-TaskRows,
                       test_pass-TestPassJ, test-TestJson,
                       git-GitJson, git_committed-GitCommittedJ,
                       patch-BundlePatchJson,
                       tokens-Tokens, total_seconds-TotalSec,
                       rollback_on_failure-RollbackJ,
                       rolled_back-RolledBackJ, rollback-RollbackRows,
                       error-Error,
                       artifacts-json([tasks-'tasks/',
                                       tests-'tests.json',
                                       tests_log-'tests.log',
                                       counterexamples-'counterexamples/',
                                       rollback-'rollback.json',
                                       git-'git.json',
                                       patch-'changes.patch',
                                       patch_metadata-'patch.json'])]),
    wp_write_json_file(Out, 'report.json', ReportJson),
    wp_write_json_file(Out, 'tests.json', TestJson),
    wp_write_json_file(Out, 'git.json', GitJson),
    wp_write_json_file(Out, 'rollback.json',
        json([requested-RollbackJ, rolled_back-RolledBackJ,
              rows-RollbackRows])),
    ( Out == '' -> OutS = '' ; OutS = Out ),
    wp_bundle_history_append(Options, BundleName, QualityJson, Tokens,
                             TotalSec, Out),
    Report = wp_report(AllPass, QualityJson, Tokens, bundle, TotalSec, OutS).

wp_bundle_applied_rows(TaskRows, Applied) :-
    findall(A,
            ( member(Row, TaskRows),
              wp_json_get(Row, quality, json([]), Q),
              wp_json_get(Q, applied, [], As),
              member(A, As)
            ),
            Applied).

wp_bundle_history_append(Options, BundleName, Quality, Tokens,
                         TotalSec, Out) :-
    wp_history_file(Options, File),
    (   memberchk(File, [off, no, false])
    ->  true
    ;   get_time(Now),
        wp_tool_version(Version),
        wp_json_get(Quality, pass, @(false), PassJ),
        wp_json_get(Quality, task_count, 0, TaskCount),
        wp_json_get(Quality, tasks_completed, 0, Completed),
        wp_json_get(Quality, test_pass, @(false), TestPass),
        wp_json_get(Quality, rolled_back, @(false), RolledBack),
        wp_json_get(Quality, git_committed, @(false), GitCommitted),
        wp_json_get(Quality, git, json([]), GitJ),
        wp_json_get(GitJ, head_after, '', CommitHash),
        Entry = json([ts-Now, tool-bugyguard, kind-bundle,
                      version-Version, pass-PassJ, source-bundle,
                      cache_status-none, task-BundleName,
                      git_committed-GitCommitted,
                      commit_hash-CommitHash,
                      task_count-TaskCount, tasks_completed-Completed,
                      test_pass-TestPass, rolled_back-RolledBack,
                      tokens-Tokens, seconds-TotalSec, artifacts-Out]),
        wp_ensure_parent_dir(File),
        json_codes(Entry, Codes),
        append(Codes, [10], Cs),
        catch(append_file_from_codes(File, Cs), _, true)
    ).

wp_bundle_input_tasks(json(Pairs), Tasks, Error) :- !,
    (   memberchk(tasks-Tasks0, Pairs),
        is_list(Tasks0), Tasks0 \== [],
        forall(member(T, Tasks0), T = json(_))
    ->  Tasks = Tasks0, Error = ''
    ;   Tasks = [],
        Error = 'bundle needs a non-empty "tasks" list of JSON objects'
    ).
wp_bundle_input_tasks(_, [], 'bundle must be a JSON object with "tasks"') :- !.

wp_bundle_run_tasks([], _, _, _, true, [], [], '').
wp_bundle_run_tasks([Task|Rest], I, Options, Out,
                    TasksRun, [Row|Rows], OutDirs, Error) :-
    wp_bundle_task_run(Task, I, Options, Out,
                       TaskPass, Row, TaskOut, TaskError),
    (   TaskPass == true
    ->  I1 is I + 1,
        OutDirs = [TaskOut|OutDirs1],
        wp_bundle_run_tasks(Rest, I1, Options, Out,
                            TasksRun, Rows, OutDirs1, Error)
    ;   TasksRun = false,
        Rows = [],
        OutDirs = [TaskOut],
        Error = TaskError
    ).

wp_bundle_task_run(Task, I, Options, BundleOut,
                   Pass, Row, TaskOut, Error) :-
    wp_file(BundleOut, 'tasks', TasksDir),
    wp_ensure_dir(TasksDir),
    format(atom(Sub), 'task-~d', [I]),
    wp_file(TasksDir, Sub, TaskOut),
    wp_ensure_dir(TaskOut),
    wp_bundle_task_options(Task, I, Options, TaskOut,
                           Prompt, Name, TaskOpts, OptError),
    (   OptError \== ''
    ->  Pass = false,
        Error = OptError,
        Row = json([index-I, prompt-'', name-'', pass- @(false),
                    error-OptError, artifacts-TaskOut,
                    tokens-json([calls-0, prompt_tokens-0,
                                 completion_tokens-0, seconds-0])])
    ;   catch(workflow_prompt_run(Prompt, TaskOpts, R), E,
              ( format(atom(Msg), 'task raised ~q', [E]),
                R = wp_report(false,
                              json([pass- @(false), faults-[Msg]]),
                              json([calls-0, prompt_tokens-0,
                                    completion_tokens-0, seconds-0]),
                              model, 0, TaskOut) )),
        R = wp_report(Pass0, TQ, TU, TSrc, TSec, _),
        Pass = Pass0,
        Error = '',
        wp_bool_json(Pass, PassJ),
        wp_json_get(TQ, proof_pass, @(false), ProofP),
        wp_json_get(TQ, execution_pass, @(false), ExecP),
        wp_json_get(TQ, workspace_pass, @(false), WsP),
        wp_json_get(TQ, test_pass, @(false), TestP),
        wp_json_get(TQ, edge_cases, 0, Edges),
        wp_json_get(TQ, random_cases, 0, RandCases),
        wp_json_get(TQ, applied, [], Applied),
        wp_json_get(TQ, conflicts, [], Conflicts),
        wp_json_get(TQ, rolled_back, @(false), RolledBack),
        Row = json([index-I, prompt-Prompt, name-Name, pass-PassJ,
                    source-TSrc, artifacts-TaskOut, tokens-TU,
                    seconds-TSec,
                    quality-json([proof_pass-ProofP,
                                  execution_pass-ExecP,
                                  workspace_pass-WsP,
                                  test_pass-TestP,
                                  edge_cases-Edges,
                                  random_cases-RandCases,
                                  applied-Applied, conflicts-Conflicts,
                                  rolled_back-RolledBack])])
    ).

wp_bundle_task_options(Task, _I, Options, TaskOut,
                       Prompt, Name, TaskOpts, Error) :-
    (   Task = json(Pairs),
        memberchk(prompt-P0, Pairs),
        ( atom(P0) -> P1 = P0 ; string(P0) -> atom_string(P1, P0) ; fail ),
        P1 \== ''
    ->  Prompt = P1,
        Error = '',
        wp_bundle_options(Options, Task, TaskOut, Prompt, Name, TaskOpts)
    ;   Prompt = '', Name = '',
        TaskOpts = [],
        Error = 'each task needs a non-empty prompt'
    ).

wp_bundle_options(Options, TaskJson, TaskOut, Prompt, Name, TaskOpts) :-
    wp_opt(Options, method, derive, SMethod),
    wp_bundle_task_value(TaskJson, method, SMethod, Method0),
    ( memberchk(Method0, [plan, derive]) -> Method = Method0 ; Method = SMethod ),
    wp_opt(Options, repairs, 2, SRepairs),
    wp_bundle_task_value(TaskJson, repairs, SRepairs, Repairs0),
    ( integer(Repairs0), Repairs0 >= 0 -> Repairs = Repairs0 ; Repairs = SRepairs ),
    wp_opt(Options, test_repairs, 0, STestRepairs),
    wp_bundle_task_value(TaskJson, test_repairs, STestRepairs, TestRepairs0),
    ( integer(TestRepairs0), TestRepairs0 >= 0 -> TestRepairs = TestRepairs0
    ; TestRepairs = STestRepairs
    ),
    wp_opt(Options, targets, [cocolog, python, c], STargets),
    (   wp_json_get(TaskJson, targets, [], TL0),
        is_list(TL0), TL0 \== []
    ->  findall(T, ( member(X, TL0), wp_bundle_target(X, T) ), TargetList),
        ( TargetList == [] -> Targets = STargets ; Targets = TargetList )
    ;   Targets = STargets
    ),
    (   wp_json_get(TaskJson, name, '', N0),
        ( atom(N0) -> N1 = N0 ; string(N0) -> atom_string(N1, N0) ; N1 = '' ),
        N1 \== ''
    ->  Name = N1
    ;   catch(dv_task_signature(Prompt, sig(F, _, _)), _, fail)
    ->  Name = F
    ;   Name = task
    ),
    wp_opt(Options, write_dir, '', WriteDir),
    wp_opt(Options, replace, false, SReplace0),
    wp_json_get(TaskJson, replace, SReplace0, Replace0),
    wp_bool_norm(Replace0, Replace),
    wp_opt(Options, embed, false, SEmbed0),
    wp_json_get(TaskJson, embed, SEmbed0, Embed0),
    wp_bool_norm(Embed0, Embed),
    wp_opt(Options, cache, auto, CacheMode),
    wp_opt(Options, cache_dir, '', CacheDir),
    wp_opt(Options, refresh_cache, false, Refresh0),
    wp_bool_norm(Refresh0, Refresh),
    wp_opt(Options, history_file, '', HistFile),
    wp_opt(Options, questions, 40, SQ),
    wp_bundle_task_value(TaskJson, questions, SQ, Q0),
    ( integer(Q0), Q0 >= 0 -> Questions = Q0 ; Questions = SQ ),
    wp_opt(Options, probes, 4, SP),
    wp_bundle_task_value(TaskJson, probes, SP, P0),
    ( integer(P0), P0 >= 0 -> Probes = P0 ; Probes = SP ),
    wp_opt(Options, infer, true, SI0),
    wp_bundle_task_value(TaskJson, infer, SI0, I0),
    wp_bool_norm(I0, Infer),
    wp_opt(Options, infer_seconds, 10, SIS),
    wp_bundle_task_value(TaskJson, infer_seconds, SIS, IS0),
    ( number(IS0), IS0 > 0 -> InferSeconds = IS0 ; InferSeconds = SIS ),
    wp_opt(Options, check_edges, true, SEC0),
    wp_bundle_task_value(TaskJson, check_edges, SEC0, EC0),
    wp_bool_norm(EC0, EdgesCheck),
    wp_opt(Options, edge_limit, 256, SEL),
    wp_bundle_task_value(TaskJson, edge_limit, SEL, EL0),
    ( integer(EL0), EL0 >= 0 -> EdgeLimit = EL0 ; EdgeLimit = SEL ),
    wp_opt(Options, random_cases, 0, SRC),
    wp_bundle_task_value(TaskJson, random_cases, SRC, RC0),
    ( integer(RC0), RC0 >= 0 -> RandomCases = RC0 ; RandomCases = SRC ),
    wp_opt(Options, random_seed, 20261228, SRS),
    wp_bundle_task_value(TaskJson, random_seed, SRS, RS0),
    ( integer(RS0) -> RandomSeed = RS0 ; RandomSeed = SRS ),
    Base = [out(TaskOut), method(Method), repairs(Repairs),
            test_repairs(TestRepairs),
            targets(Targets), name(Name), write_dir(WriteDir),
            replace(Replace), embed(Embed), cache(CacheMode),
            cache_dir(CacheDir), refresh_cache(Refresh),
            history_file(HistFile), test_cmd(''),
            test_timeout(120000), rollback_on_failure(false),
            commit_message(''), questions(Questions), probes(Probes),
            infer(Infer), infer_seconds(InferSeconds),
            check_edges(EdgesCheck), edge_limit(EdgeLimit),
            random_cases(RandomCases), random_seed(RandomSeed)],
    wp_opt(Options, paths, none, SharedPaths),
    (   wp_json_get(TaskJson, paths, none, TaskPaths),
        TaskPaths \== none
    ->  PathsOpt = [paths(TaskPaths)]
    ;   SharedPaths \== none
    ->  PathsOpt = [paths(SharedPaths)]
    ;   PathsOpt = []
    ),
    (   wp_json_get(TaskJson, charter, none, Charter),
        Charter \== none
    ->  ChOpt = [charter(Charter)]
    ;   ChOpt = []
    ),
    (   wp_json_get(TaskJson, sheets, none, Sheets),
        Sheets \== none
    ->  ShOpt = [sheets(Sheets)]
    ;   ShOpt = []
    ),
    append([Base, PathsOpt, ChOpt, ShOpt], TaskOpts).

wp_bundle_task_value(TaskJson, Key, Default, Value) :-
    ( TaskJson = json(_), wp_json_get(TaskJson, Key, none, V), V \== none
    ->  Value = V
    ;   Value = Default
    ).

wp_bundle_target(X, T) :-
    ( atom(X) -> A = X ; string(X) -> atom_string(A, X) ; fail ),
    downcase_atom(A, T),
    memberchk(T, [cocolog, python, c, cicilang]).

%% ---- bundle unified patch aggregation ---------------------------------

wp_bundle_patch(Out, WriteDir, OutDirs, PatchJson) :-
    ( WriteDir == '' -> Enabled = false ; Enabled = true ),
    wp_bundle_patch_scan(OutDirs, 1, Files, Skipped, PatchCodes),
    length(PatchCodes, Bytes),
    wp_bool_json(Enabled, EnabledJ),
    (   Out == ''
    ->  PatchPath = ''
    ;   wp_file(Out, 'changes.patch', PatchPath),
        write_file_from_codes(PatchPath, PatchCodes)
    ),
    PatchJson = json([enabled-EnabledJ, path-PatchPath, bytes-Bytes,
                      files-Files, skipped-Skipped]),
    ( Out == '' -> true ; wp_write_json_file(Out, 'patch.json', PatchJson) ).

wp_bundle_patch_scan([], _, [], [], []).
wp_bundle_patch_scan([TaskOut|TaskOuts], I, Files, Skipped, Codes) :-
    wp_bundle_patch_read(TaskOut, I, TaskFiles, TaskSkipped, TaskCodes),
    I1 is I + 1,
    wp_bundle_patch_scan(TaskOuts, I1, RestFiles, RestSkipped, RestCodes),
    append(TaskFiles, RestFiles, Files),
    append(TaskSkipped, RestSkipped, Skipped),
    append(TaskCodes, RestCodes, Codes).

wp_bundle_patch_read(TaskOut, I, Files, Skipped, Codes) :-
    wp_file(TaskOut, 'patch.json', PF),
    wp_read_json_file(PF, TJ),
    wp_json_get(TJ, files, [], Files0),
    wp_json_get(TJ, skipped, [], Skipped0),
    findall(F2, ( member(F, Files0),
                  wp_json_replace(F, task, I, F2) ), Files),
    findall(S2, ( member(S, Skipped0),
                  wp_json_replace(S, task, I, S2) ), Skipped),
    wp_file(TaskOut, 'changes.patch', CF),
    (   catch(read_file_to_codes(CF, Codes0), _, fail)
    ->  Codes = Codes0
    ;   Codes = []
    ).

wp_bundle_test_skipped(Cmd, Timeout, WriteDir,
    json([configured- @(true), skipped- @(true), status-skipped,
          independent- @(true), pass- @(false),
          command-Cmd, dir-Dir, exit-not_run, log-'', timeout_ms-Timeout])) :-
    ( WriteDir == '' -> Dir = '.' ; Dir = WriteDir ).

wp_bundle_collect_snapshots(OutDirs, Snapshots) :-
    wp_bundle_merge_dirs(OutDirs, [], Snapshots).

wp_bundle_merge_dirs([], Acc, Acc).
wp_bundle_merge_dirs([Out|Outs], Acc, Snapshots) :-
    wp_file(Out, 'backup.json', BF),
    wp_read_json_file(BF, BJ),
    wp_json_get(BJ, snapshots, [], Rows),
    wp_merge_snapshot_rows(Rows, Acc, Acc1),
    wp_bundle_merge_dirs(Outs, Acc1, Snapshots).

wp_read_json_file(File, Json) :-
    (   catch(( read_file_to_codes(File, Codes), atom_codes(A, Codes),
                json_parse(A, J) ), _, fail)
    ->  Json = J
    ;   Json = json([])
    ).

wp_merge_snapshot_rows([], Snaps, Snaps).
wp_merge_snapshot_rows([Row|Rows], Snaps0, Snaps) :-
    (   wp_snapshot_from_row(Row, Snap)
    ->  Snap = snap(Path, _, _, _),
        (   wp_snap_has_path(Snaps0, Path)
        ->  Snaps1 = Snaps0
        ;   append(Snaps0, [Snap], Snaps1)
        )
    ;   Snaps1 = Snaps0
    ),
    wp_merge_snapshot_rows(Rows, Snaps1, Snaps).

wp_snap_has_path(Snaps, Path) :-
    member(snap(P, _, _, _), Snaps),
    P == Path,
    !.

wp_snapshot_from_row(Row, Snap) :-
    wp_json_get(Row, path, '', Path),
    Path \== '',
    wp_json_get(Row, target, '', Target),
    wp_json_get(Row, file, '', File),
    wp_json_get(Row, status, none, Status),
    (   Status == snapshotted
    ->  wp_json_get(Row, backup, '', Backup),
        Backup \== '',
        catch(read_file_to_codes(Backup, Codes), _, fail),
        Snap = snap(Path, existed(Codes), Target, File)
    ;   Status == missing
    ->  Snap = snap(Path, missing, Target, File)
    ;   Status == unreadable
    ->  Snap = snap(Path, unreadable, Target, File)
    ).

wp_bundle_sum_usage(Rows, json([calls-C, prompt_tokens-P,
                                completion_tokens-Q, seconds-S])) :-
    wp_bundle_sum_field(Rows, calls, 0, C),
    wp_bundle_sum_field(Rows, prompt_tokens, 0, P),
    wp_bundle_sum_field(Rows, completion_tokens, 0, Q),
    wp_bundle_sum_field(Rows, seconds, 0, S).

wp_bundle_sum_field(Rows, Key, Default, Total) :-
    findall(V,
            ( member(Row, Rows),
              wp_json_get(Row, tokens, json([]), U),
              wp_json_get(U, Key, Default, V)
            ),
            Vs),
    wp_sum_numbers(Vs, 0, Total).

wp_sum_numbers([], Acc, Acc).
wp_sum_numbers([V|Vs], Acc, Total) :-
    ( number(V) -> Acc1 is Acc + V ; Acc1 = Acc ),
    wp_sum_numbers(Vs, Acc1, Total).

%% ---- git repository evidence and optional commit ------------------------

wp_git_before('', git_before(disabled)) :- !.
wp_git_before(WriteDir, GitBefore) :-
    (   wp_git_run(WriteDir, 'rev-parse --show-toplevel', 0, Root)
    ->  Root \== '',
        (   wp_git_run(WriteDir, 'rev-parse HEAD', 0, Head)
        ->  HeadBefore = Head
        ;   HeadBefore = ''
        ),
        GitBefore = git_before(inside(Root, HeadBefore))
    ;   GitBefore = git_before(outside)
    ).

wp_git_finish(WriteDir, GitBefore, CommitMsg, BasePass,
              AppliedRows, GitJson, Committed, Pass) :-
    ( CommitMsg \== '' -> Requested = true ; Requested = false ),
    wp_bool_json(Requested, RequestedJ),
    findall(F,
            ( member(Row, AppliedRows),
              wp_json_get(Row, file, '', F), F \== '',
              wp_json_get(Row, status, '', St),
              memberchk(St, [written, replaced, embedded, embedded_updated])
            ),
            Files0),
    sort(Files0, Files),
    (   GitBefore = git_before(disabled)
    ->  ( Requested == true
        ->  Committed = false, Pass = false, Status = commit_failed,
            Error = 'commit requires write_dir'
        ;   Committed = false, Pass = true, Status = disabled, Error = ''
        ),
        wp_bool_json(Committed, CommittedJ),
        GitJson = json([inside- @(false), requested-RequestedJ,
                        committed-CommittedJ, status-Status,
                        repo_root-'', head_before-'', head_after-'',
                        message-CommitMsg, files-Files, error-Error])
    ;   GitBefore = git_before(outside)
    ->  ( Requested == true
        ->  Committed = false, Pass = false, Status = commit_failed,
            Error = 'write_dir is not inside a git repository'
        ;   Committed = false, Pass = true, Status = outside, Error = ''
        ),
        wp_bool_json(Committed, CommittedJ),
        GitJson = json([inside- @(false), requested-RequestedJ,
                        committed-CommittedJ, status-Status,
                        repo_root-'', head_before-'', head_after-'',
                        message-CommitMsg, files-Files, error-Error])
    ;   GitBefore = git_before(inside(Root, HeadBefore))
    ->  ( Requested == false
        ->  Committed = false, Pass = true, Status = observed,
            Error = '', HeadAfter = HeadBefore,
            wp_bool_json(Committed, CommittedJ),
            GitJson = json([inside- @(true), requested-RequestedJ,
                            committed-CommittedJ, status-Status,
                            repo_root-Root, head_before-HeadBefore,
                            head_after-HeadAfter, message-CommitMsg,
                            files-Files, error-Error])
        ;   BasePass == false
        ->  Committed = false, Pass = true, Status = not_attempted,
            Error = 'run did not pass; commit skipped',
            HeadAfter = HeadBefore,
            wp_bool_json(Committed, CommittedJ),
            GitJson = json([inside- @(true), requested-RequestedJ,
                            committed-CommittedJ, status-Status,
                            repo_root-Root, head_before-HeadBefore,
                            head_after-HeadAfter, message-CommitMsg,
                            files-Files, error-Error])
        ;   Files == []
        ->  Committed = false, Pass = true, Status = no_changes,
            Error = '',
            HeadAfter = HeadBefore,
            wp_bool_json(Committed, CommittedJ),
            GitJson = json([inside- @(true), requested-RequestedJ,
                            committed-CommittedJ, status-Status,
                            repo_root-Root, head_before-HeadBefore,
                            head_after-HeadAfter, message-CommitMsg,
                            files-Files, error-Error])
        ;   wp_git_commit(WriteDir, CommitMsg, Files, Result)
        ->  Result = git_commit(Committed0, Status, Error0, HeadAfter),
            ( Committed0 == true -> Pass = true, Committed = true
            ;   Pass = false, Committed = false
            ),
            wp_bool_json(Committed, CommittedJ),
            GitJson = json([inside- @(true), requested-RequestedJ,
                            committed-CommittedJ, status-Status,
                            repo_root-Root, head_before-HeadBefore,
                            head_after-HeadAfter, message-CommitMsg,
                            files-Files, error-Error0])
        ;   Committed = false, Pass = false, Status = commit_failed,
            Error = 'git commit could not run', HeadAfter = HeadBefore,
            wp_bool_json(Committed, CommittedJ),
            GitJson = json([inside- @(true), requested-RequestedJ,
                            committed-CommittedJ, status-Status,
                            repo_root-Root, head_before-HeadBefore,
                            head_after-HeadAfter, message-CommitMsg,
                            files-Files, error-Error])
        )
    ;   Committed = false, Pass = false, Status = commit_failed,
        Error = 'git state could not be read',
        wp_bool_json(Committed, CommittedJ),
        GitJson = json([inside- @(false), requested-RequestedJ,
                        committed-CommittedJ, status-Status,
                        repo_root-'', head_before-'', head_after-'',
                        message-CommitMsg, files-Files, error-Error])
    ).

wp_git_commit(WriteDir, CommitMsg, Files, Result) :-
    (   wp_git_files_args(Files, QFiles),
        format(atom(AddArgs), 'add -- ~w', [QFiles]),
        wp_git_run(WriteDir, AddArgs, AddExit, AddLog),
        (   AddExit =:= 0
        ->  codegen_shell_quote(CommitMsg, QMsg),
            format(atom(CommitArgs), 'commit -m ~w -- ~w', [QMsg, QFiles]),
            wp_git_run(WriteDir, CommitArgs, CommitExit, CommitLog),
            (   CommitExit =:= 0
            ->  wp_git_run(WriteDir, 'rev-parse HEAD', 0, HeadAfter),
                trim_atom_text(HeadAfter, HeadT),
                HeadAfterT = HeadT,
                Result = git_commit(true, committed, '', HeadAfterT)
            ;   Result = git_commit(false, commit_failed, CommitLog, '')
            )
        ;   Result = git_commit(false, commit_failed, AddLog, '')
        )
    ;   Result = git_commit(false, commit_failed, 'no files to commit', '')
    ).

wp_git_files_args(Files, QFiles) :-
    findall(Q, ( member(F, Files), codegen_shell_quote(F, Q) ), Qs),
    Qs \== [],
    atomic_list_concat(Qs, ' ', QFiles).

wp_git_run(Dir, Args, Exit, OutAtom) :-
    codegen_shell_quote(Dir, QDir),
    format(atom(Cmd), 'git -C ~w ~w 2>&1', [QDir, Args]),
    catch(proc_run(Cmd, 30000, Codes, Exit0), E,
          ( Codes = [], Exit0 = error(E) )),
    (   integer(Exit0) -> Exit = Exit0 ; Exit = 127 ),
    atom_codes(Out0, Codes),
    trim_atom_text(Out0, OutAtom).

trim_atom_text(A, T) :-
    (   catch(( atom_string(A, S),
                split_string(S, "", " \t\r\n", [T0]),
                atom_string(T, T0) ), _, fail)
    ->  true
    ;   T = A
    ).

%% ---- workspace snapshot and rollback -----------------------------------

wp_snapshot_workspace(Targets, Name, WriteDir, Out, Paths,
                      Snapshots, BackupJson) :-
    (   WriteDir == ''
    ->  Snapshots = [],
        BackupJson = json([enabled- @(false), snapshots-[]])
    ;   findall(Snap-Row,
                ( member(T, Targets),
                  wp_snapshot_target(T, Name, WriteDir, Out, Paths,
                                     Snap, Row)
                ),
                Pairs),
        findall(S, member(S-_, Pairs), Snapshots),
        findall(R, member(_-R, Pairs), Rows),
        BackupJson = json([enabled- @(true), snapshots-Rows])
    ).

wp_snapshot_target(T, Name, WriteDir, Out, Paths, Snap, Row) :-
    wp_target_file_for(T, Name, Paths, FileName),
    wp_file(WriteDir, FileName, Path),
    (   exists_file(Path)
    ->  (   catch(read_file_to_codes(Path, OldCodes), _, fail)
        ->  Snap = snap(Path, existed(OldCodes), T, FileName),
            (   Out == ''
            ->  BackupPath = ''
            ;   wp_ensure_dir_out(Out, backup, BackupDir),
                wp_file(BackupDir, FileName, BackupPath),
                wp_ensure_parent_dir(BackupPath),
                write_file_from_codes(BackupPath, OldCodes)
            ),
            Row = json([target-T, file-FileName, path-Path,
                        status-snapshotted, backup-BackupPath])
        ;   Snap = snap(Path, unreadable, T, FileName),
            Row = json([target-T, file-FileName, path-Path,
                        status-unreadable, backup-''])
        )
    ;   Snap = snap(Path, missing, T, FileName),
        Row = json([target-T, file-FileName, path-Path,
                    status-missing, backup-''])
    ).

wp_rollback_workspace(Snapshots, Out, Rows, RolledBack) :-
    findall(Row-Status,
            ( member(Snap, Snapshots),
              wp_restore_snapshot(Snap, Out, Row, Status)
            ),
            Pairs),
    findall(R, member(R-_, Pairs), Rows),
    findall(1, ( member(_-S, Pairs), memberchk(S, [restored, removed]) ), Changed),
    ( Changed == [] -> RolledBack = false ; RolledBack = true ).

wp_restore_snapshot(snap(Path, existed(Codes), T, FileName), _Out, Row, Status) :-
    catch(write_file_from_codes(Path, Codes), E,
          ( format(atom(Msg), '~q', [E]), Err = Msg )),
    (   var(Err), exists_file(Path)
    ->  Status = restored,
        Detail = ''
    ;   nonvar(Err) -> Status = error, Detail = Err
    ;   Status = error, Detail = 'could not restore'
    ),
    ( Status == restored -> Restored = true ; Restored = false ),
    wp_bool_json(Restored, RestoredJ),
    Row = json([target-T, file-FileName, path-Path, status-Status,
                restored-RestoredJ, detail-Detail]).
wp_restore_snapshot(snap(Path, missing, T, FileName), _Out, Row, Status) :-
    (   exists_file(Path)
    ->  (   catch(delete_file(Path), _, fail)
        ->  Status = removed, Detail = ''
        ;   Status = error, Detail = 'could not remove new file'
        )
    ;   Status = absent, Detail = ''
    ),
    ( Status == removed -> Removed = true ; Removed = false ),
    wp_bool_json(Removed, RemovedJ),
    Row = json([target-T, file-FileName, path-Path, status-Status,
                removed-RemovedJ, detail-Detail]).
wp_restore_snapshot(snap(Path, unreadable, T, FileName), _Out,
                    json([target-T, file-FileName, path-Path,
                          status-skipped, detail-'snapshot was unreadable']),
                    skipped).

%% ---- external test command ---------------------------------------------

wp_tail_codes(Codes, Max, Tail) :-
    length(Codes, N),
    (   N =< Max
    ->  Tail = Codes
    ;   Skip is N - Max,
        length(Pre, Skip),
        append(Pre, Tail, Codes)
    ).

wp_test_status(TestJson, Status, Ok) :-
    wp_json_get(TestJson, configured, @(false), ConfJ),
    (   ConfJ == @(false)
    ->  Status = not_configured, Ok = true
    ;   wp_json_get(TestJson, pass, @(false), PassJ),
        (   PassJ == @(true)
        ->  Status = passed, Ok = true
        ;   Status = failed, Ok = false
        )
    ).

wp_run_test_cmd('', _Timeout, _WriteDir, _Out,
                json([configured- @(false), status-not_configured,
                      independent- @(false), pass- @(false), command-'',
                      dir-'', exit-not_run, log-'', timeout_ms-0,
                      log_chars-0, log_tail-'']),
                false, []) :- !.
wp_run_test_cmd(Cmd0, Timeout, WriteDir, Out, TestJson, Pass, Wrongs) :-
    wp_atom_norm(Cmd0, Cmd),
    Cmd \== '',
    (   WriteDir \== '' -> Dir = WriteDir
    ;   Out \== '' -> Dir = Out
    ;   Dir = '.'
    ),
    (   Out \== '' -> wp_file(Out, 'tests.log', LogPath)
    ;   LogPath = ''
    ),
    codegen_shell_quote(Dir, QDir),
    (   LogPath \== ''
    ->  codegen_shell_quote(LogPath, QLog),
        format(atom(FullCmd), '( cd ~w && ~w ) > ~w 2>&1',
               [QDir, Cmd, QLog])
    ;   format(atom(FullCmd), '( cd ~w && ~w ) 2>&1', [QDir, Cmd])
    ),
    catch(proc_run(FullCmd, Timeout, OutCodes, Exit0), E,
          ( OutCodes = [], Exit0 = error(E) )),
    (   integer(Exit0) -> Exit = Exit0 ; format(atom(Exit), '~w', [Exit0]) ),
    (   Exit == 0 -> Pass = true ; Pass = false ),
    (   LogPath \== ''
    ->  catch(read_file_to_codes(LogPath, LogCodes), _, LogCodes = [])
    ;   LogCodes = OutCodes
    ),
    length(LogCodes, LogChars),
    wp_tail_codes(LogCodes, 600, TailCodes),
    atom_codes(LogTail, TailCodes),
    wp_bool_json(Pass, PassJ),
    ( Pass == true -> TestStatus = passed ; TestStatus = failed ),
    TestJson = json([configured- @(true), status-TestStatus,
                     independent- @(true), pass-PassJ, command-Cmd,
                     dir-Dir, exit-Exit, log-LogPath,
                     timeout_ms-Timeout, log_chars-LogChars,
                     log_tail-LogTail]),
    (   Pass == true
    ->  Wrongs = []
    ;   (   LogTail == ''
        ->  format(atom(W), 'test command failed with exit ~w', [Exit])
        ;   format(atom(W), 'test command failed with exit ~w: ~w',
                   [Exit, LogTail])
        ),
        Wrongs = [W]
    ).

%% ---- safe replace / history -------------------------------------------

wp_bool_norm(@(true), true) :- !.
wp_bool_norm(true, true) :- !.
wp_bool_norm(_, false).

wp_tool_version('0.62.0').

wp_history_append(Text, Options, Report) :-
    wp_history_file(Options, File),
    (   memberchk(File, [off, no, false])
    ->  true
    ;   Report = wp_report(Pass, Quality, Usage, Source, TotalSec, Out),
        get_time(Now),
        wp_tool_version(Version),
        wp_json_get(Quality, planned, @(false), Planned),
        wp_json_get(Quality, proof_pass, @(false), ProofPass),
        wp_json_get(Quality, execution_pass, @(false), ExecPass),
        wp_json_get(Quality, workspace_pass, @(false), WsPass),
        wp_json_get(Quality, evidence, json([]), Evidence),
        wp_json_get(Evidence, counts, json([]), EvCounts),
        wp_json_get(Quality, applied, [], Applied),
        wp_json_get(Quality, conflicts, [], Conflicts),
        wp_json_get(Quality, cache, json([]), CacheJ),
        wp_json_get(CacheJ, status, none, CacheStatus),
        wp_json_get(Quality, test_pass, @(false), TestPass),
        wp_json_get(Quality, rolled_back, @(false), RolledBack),
        wp_json_get(Quality, git_committed, @(false), GitCommitted),
        wp_json_get(Quality, git, json([]), GitJ),
        wp_json_get(GitJ, head_after, '', CommitHash),
        length(Applied, NApplied),
        length(Conflicts, NConflicts),
        wp_bool_json(Pass, PassJ),
        Entry = json([ts-Now, tool-bugyguard, kind-prompt,
                      version-Version, pass-PassJ,
                      source-Source, cache_status-CacheStatus,
                      test_pass-TestPass, rolled_back-RolledBack,
                      git_committed-GitCommitted,
                      commit_hash-CommitHash,
                      task-Text, planned-Planned,
                      proof_pass-ProofPass, execution_pass-ExecPass,
                      workspace_pass-WsPass, evidence_counts-EvCounts,
                      applied_count-NApplied, conflict_count-NConflicts,
                      tokens-Usage, seconds-TotalSec, artifacts-Out]),
        wp_ensure_parent_dir(File),
        json_codes(Entry, Codes),
        append(Codes, [10], Cs),
        catch(append_file_from_codes(File, Cs), _, true)
    ).

wp_history_file(Options, File) :-
    wp_opt(Options, history_file, '', HF),
    (   HF \== ''
    ->  File = HF
    ;   wp_env_opt('BUGYGUARD_HISTORY', '', EnvF), EnvF \== ''
    ->  File = EnvF
    ;   wp_env_opt('XDG_STATE_HOME', '', X), X \== ''
    ->  atom_concat(X, '/bugyguard/history.jsonl', File)
    ;   wp_env_opt('HOME', '', H), H \== ''
    ->  atom_concat(H, '/.local/state/bugyguard/history.jsonl', File)
    ;   File = off
    ).

wp_env_opt(Name, Default, Value) :-
    (   getenv(Name, V0), V0 \== ''
    ->  catch(atom_string(Value, V0), _, ( atom(V0) -> Value = V0 ; Value = Default ))
    ;   Value = Default
    ).

wp_ensure_parent_dir(File) :-
    (   catch(file_directory_name(File, Dir), _, fail),
        Dir \== '', Dir \== '.', Dir \== '/'
    ->  wp_mkdir_p(Dir)
    ;   true
    ).

wp_mkdir_p(Dir) :-
    (   exists_directory(Dir)
    ->  true
    ;   (   catch(file_directory_name(Dir, Parent), _, fail),
            Parent \== Dir,
            wp_mkdir_p(Parent),
            catch(make_directory(Dir), _, true)
        ->  true
        ;   catch(make_directory(Dir), _, true)
        )
    ), !.

%% ---- live stats delta --------------------------------------------------

wp_stats(Stats) :-
    (   catch(reason_live_stats(St), _, fail)
    ->  wp_pick(St, calls, 0, C),
        wp_pick(St, prompt_tokens, 0, P),
        wp_pick(St, completion_tokens, 0, Q),
        Stats = [calls-C, prompt_tokens-P, completion_tokens-Q]
    ;   Stats = [calls-0, prompt_tokens-0, completion_tokens-0]
    ).

wp_pick(Stats, Key, Default, Value) :-
    ( memberchk(Key-V, Stats), integer(V) -> Value = V ; Value = Default ).

wp_usage(S0, S1, T0, T1, Utf8Ignored, ModelSec) :-
    wp_delta(S0, S1, calls, Calls),
    wp_delta(S0, S1, prompt_tokens, Prompt),
    wp_delta(S0, S1, completion_tokens, Completion),
    Sec is round((T1 - T0) * 1000) / 1000,
    ModelSec = Sec,
    Utf8Ignored = json([calls-Calls, prompt_tokens-Prompt,
                        completion_tokens-Completion, seconds-Sec]).

wp_delta(S0, S1, Key, D) :-
    wp_pick(S0, Key, 0, A),
    wp_pick(S1, Key, 0, B),
    D is max(0, B - A).

%% ---- endpoint bridge ---------------------------------------------------

workflow_derive_one(F-Task, Options, fn(Task, Lines, Program), Made) :-
    catch(program_derive(Task, [name(F)|Options], Result), _, fail),
    Result = planned(Program, _, _),
    catch(nb_getval('$dv_final', Root-Known), _, fail),
    Root \== none,
    dv_reached(Root, Known, Cs),
    findall(Line,
            ( member(c(_, _, _, def(_, _, _, _, _, Line)), Cs),
              atom(Line), Line \== ''
            ),
            Lines),
    program_derive_concepts(Made).

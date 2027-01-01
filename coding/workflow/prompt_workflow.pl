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
%%          test_repairs(N) (with out(Dir) only), random_cases(N),
%%          random_seed(S)
%% A run that asks for what there is not (no target, a path out of the
%% workspace, an out(Dir) with files of the user's) raises wp_bad_paths(Why)
%% before it writes a file.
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
:- use_module(library(stream)).
:- use_module(library(reasoning/live)).

:- dynamic wp_last/6.

%% closed.sh by its whole path (wp_closed_cmd/2): the files of the tool are
%% found from the working directory as they are loaded, and a program that uses
%% them may change it afterwards.
:- dynamic wp_closed_sh/1.
:- absolute_file_name('coding/endpoint/closed.sh', Sh), retractall(wp_closed_sh(_)), assertz(wp_closed_sh(Sh)).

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

%% wp_write_summary(+Out, +Name, +Json): what a program that manages a store
%% did is done when it writes its summary: one that cannot be written is said,
%% and loses no report.
wp_write_summary('', _, _) :- !.
wp_write_summary(Out, Name, Json) :-
    wp_ensure_dir(Out),
    (   catch(wp_write_json_file(Out, Name, Json), _, fail)
    ->  true
    ;   format(user_error, "warning: ~w could not be written to ~w~n", [Name, Out])
    ).

%% wp_artifact(+Out, +Name, +Json): a file of a run. One that cannot be
%% written (a full disk) ends the run, and the report says which it was.
wp_artifact(Out, Name, Json) :-
    (   catch(wp_write_json_file(Out, Name, Json), _, fail)
    ->  true
    ;   format(atom(M), 'the file ~w/~w cannot be written', [Out, Name]),
        throw(wp_stopped(M))
    ).

%% The same where nothing can be taken back any more: the run has failed, or
%% has made its commit. It is said, and loses no report.
wp_artifact_tried(Out, Name, Json) :- wp_kept(wp_write_json_file(Out, Name, Json)).

%% wp_artifact_codes(+Artifact, +File, +Codes): a file that is no JSON, by the
%% rule of the one of the two that is named.
wp_artifact_codes(wp_artifact, File, Codes) :- !,
    (   catch(write_file_from_codes(File, Codes), _, fail)
    ->  true
    ;   format(atom(M), 'the file ~w cannot be written', [File]),
        throw(wp_stopped(M))
    ).
wp_artifact_codes(wp_artifact_tried, File, Codes) :- wp_kept(write_file_from_codes(File, Codes)).

wp_atom_of(Term, Atom) :-
    format(atom(Atom), '~q', [Term]).

wp_text_of(Term, Atom) :-
    format(atom(Atom), '~w', [Term]).

%% ---- digests -----------------------------------------------------------
%%
%% Every SHA-256 of a file or of codes is made here. sha_hash/3 takes an
%% atom, which ends at a NUL, and refuses a text of 64 KB or more;
%% sha_file/3 takes every byte of a file of any size.

%% wp_file_sha256(+File, -Hex): fails where there is no such file to read.
wp_file_sha256(File, Hex) :-
    exists_file(File),
    catch(sha_file(sha256, File, Hex), _, fail).

%% wp_codes_sha256(+Codes, -Hex): of the bytes that write_file_from_codes/2
%% writes for Codes.
wp_codes_sha256(Codes, Hex) :-
    (   \+ memberchk(0, Codes), length(Codes, N), N < 16000   % 4 bytes a code at most
    ->  atom_codes(A, Codes), sha_hash(sha256, A, Hex)
    ;   c_temp_dir(bugyguard_sha, Dir),
        wp_file(Dir, codes, File),
        call_cleanup(( write_file_from_codes(File, Codes),
                       sha_file(sha256, File, Hex) ),
                     c_clean_dir(Dir))
    ).

%% wp_codes_bytes(+Codes, -N): how many bytes write_file_from_codes/2 writes
%% for Codes.
wp_codes_bytes(Codes, N) :-
    string_codes(Text, Codes), string_bytes(Text, Bytes, utf8), length(Bytes, N).

%% wp_patch_bytes_ok(+PatchJson, +Codes): the bytes of a patch.json are those
%% of its patch. An earlier version wrote down how many characters it had.
wp_patch_bytes_ok(PatchJson, Codes) :-
    wp_json_get(PatchJson, bytes, -1, Bytes), integer(Bytes),
    ( wp_codes_bytes(Codes, Bytes) -> true ; length(Codes, Bytes) ).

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

workflow_prompt_run(Text0, Options, Report) :-
    % the artifacts are UTF-8, whatever the bytes of the prompt's file are
    atom_codes(Text0, TextCodes0),
    wp_text_codes(TextCodes0, TextCodes),
    atom_codes(Text, TextCodes),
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
        wp_json_get(Q, rolled_back, @(false), Rolled0),
        (   Rolled0 == @(true) -> Snaps = []
        ;   wp_bundle_collect_snapshots([Out], Snaps)
        ),
        wp_file_states(Snaps, Before),        % as the test command left them
        wp_repair_ask(Text, Options, Out, TestJson, Outcome0),
        wp_file_states(Snaps, After),
        (   Outcome0 = repaired(J0, _), member(State, After),
            State \= _-gone, \+ memberchk(State, Before)
        ->  Outcome = rejected(['a workspace file was changed while the repair was asked: it is left as it is'], J0)
        ;   Outcome = Outcome0
        ),
        (   Outcome = repaired(ReplyJ, Faults) ->
            wp_rollback_workspace(Snaps, Out, _RollRows, _Rolled),
            R = wp_report(_, _, _, Source, _, _),
            wp_json_get(Q, cache, json([]), CacheJson),
            wp_repair_next_options([sheets_source(Source), refuted_entry(CacheJson)|Options],
                                   ReplyJ, SBase, TBase, NextOptions),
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

%% The digest of each file that the snapshots are of, as it is now.
wp_file_states(Snaps, States) :-
    findall(Path-Sha, ( member(Snap, Snaps), wp_snap_path(Snap, Path),
                        ( wp_file_sha256(Path, Sha0) -> Sha = Sha0 ; Sha = gone ) ),
            States).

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
    wp_json_get(TestJson, expect_exit, 0, Expect),
    wp_json_get(TestJson, exit, '', Exit),
    wp_json_get(TestJson, log_tail, '', LogTail),
    format(atom(System),
           'You repair the FACT SHEETS of a task from an external test failure. You never write implementation code: reasoning rules build the program from your sheets. Reply with one JSON object only.',
           []),
    format(atom(User),
           'TEST REPAIR REQUEST~n~nTASK:~n~w~n~nCURRENT REASONING IR (not code):~n~w~n~nTHE EXTERNAL TEST FAILED:~nCOMMAND: ~w~nEXPECTED EXIT: ~w~nEXIT: ~w~nOUTPUT TAIL:~n~w~n~nReply with ONE JSON object of method-A plan sheets that makes the task and test pass. Each SHEET has "name", "params", "result", "requires" (a list, usually []), "computation" (ALWAYS an object with "kind", NEVER a bare string), and "examples" (4 to 8 with edge cases). One valid sheet, as an example of the exact JSON shape (not the task): {"functions":[{"name":"score","params":[{"name":"n","type":"int","min":-1000000000,"max":1000000000}],"result":"int","requires":[],"computation":{"kind":"formula","value":"n * 7 - 3"},"examples":[{"args":[2],"value":11},{"args":[-3],"value":-24}]}]}. For a formula use {"kind":"formula","value":"FORMULA"}, where FORMULA is a plain string such as "n > 7" or "(n > 7) and ((n rem 3) == 1)". Never write a Prolog term like binary(...); never use % or // (use rem and quot). Do not invent integer bounds smaller than the task states (such as 32-bit bounds). If the task states bounds, use them in min/max; if the task allows any int, use the full 64-bit signed range and add the int_overflow examples its formula causes at the range ends (or the named error where the task names it). Facts/formulas/examples only, no code, no markdown.',
           [Text, ProgramText, Cmd, Expect, Exit, LogTail]),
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

%% an option is Key(Value) or Key-Value, as wp_opt/4 reads it
wp_strip_options([], _, []).
wp_strip_options([Opt|Opts], Keys, Rest) :-
    (   compound(Opt), ( Opt = Key-_ -> true ; functor(Opt, Key, 1) ), memberchk(Key, Keys)
    ->  Rest = Rest1
    ;   Rest = [Opt|Rest1]
    ),
    wp_strip_options(Opts, Keys, Rest1).

wp_recalc_report_usage(Report0, SBase, SEnd, TBase, TEnd, Report) :-
    wp_usage(SBase, SEnd, TBase, TEnd, UsageNew, SecNew),
    TotNew is round((TEnd - TBase) * 1000) / 1000,
    Report0 = wp_report(Pass, Q0, _U0, Source, _Tot0, Out),
    wp_json_replace(Q0, model_seconds, SecNew, QNew),
    Report = wp_report(Pass, QNew, UsageNew, Source, TotNew, Out),
    (   Out == ''
    ->  true
    ;   wp_file(Out, 'report.json', RF),
        wp_read_json_file(RF, RJ),
        wp_json_replace(RJ, tokens, UsageNew, RJ1),
        wp_json_replace(RJ1, total_seconds, TotNew, RJ2),
        wp_json_replace(RJ2, quality, QNew, RJ3),
        wp_artifact_tried(Out, 'report.json', RJ3),
        wp_file(Out, 'knowledge.json', KF),
        wp_read_json_file(KF, KJ),
        wp_json_replace(KJ, usage, UsageNew, KJ1),
        wp_artifact_tried(Out, 'knowledge.json', KJ1)
    ).

wp_write_repairs_log(Out, Requested, Used, Acc) :-
    reverse(Acc, Attempts),
    Json = json([requested-Requested, used-Used, attempts-Attempts]),
    wp_artifact_tried(Out, 'repairs.json', Json).

wp_run_prompt(Text, Options, Report) :-
    wp_opt(Options, out, '', Out),
    wp_opt(Options, method, derive, Method),
    wp_opt(Options, name, task, Name),
    wp_opt(Options, repairs, 2, Repairs),
    wp_opt(Options, targets, [cocolog, python, c], Targets0),
    wp_known_targets(Targets0, Targets),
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
    wp_test_cmd(TestCmd0, TestCmd),
    wp_opt(Options, test_timeout, 120000, TestTimeout0),
    (   integer(TestTimeout0), TestTimeout0 > 0
    ->  TestTimeout = TestTimeout0
    ;   TestTimeout = 120000
    ),
    wp_target_paths(Options, Paths),
    wp_budget(Options, Budget),
    Budget = budget(_Q, _P, _I, _IS, EdgesCheck, _EL),
    wp_opt(Options, random_cases, 0, RandomCases),
    (   integer(RandomCases), RandomCases >= 0 -> true
    ;   format(atom(RCM), 'random_cases must be a whole number from 0 up, and not ~q', [RandomCases]),
        throw(wp_bad_paths(RCM))
    ),
    wp_opt(Options, random_seed, 20261228, RS0),
    ( integer(RS0) -> RandomSeed = RS0 ; RandomSeed = 20261228 ),
    wp_supplied_sheets(Options, Supplied),
    wp_distinct_files(Targets, Name, Paths),
    wp_run_dirs(Out, WriteDir),
    wp_out_is_free(Out, Targets, Name, Paths),
    % a repair goes on with the run whose failures are saved there
    ( ( Out == '' ; memberchk(sheets_source(_), Options) ) -> true ; wp_forget_wrongs(Out) ),
    wp_forget_last_run(Out),
    (   memberchk(wp_stats_origin(S0, T0), Options)
    ->  true
    ;   wp_stats(S0),
        get_time(T0)
    ),
    (   Supplied = supplied(SheetJson)
    ->  wp_opt(Options, sheets_source, supplied, Source),
        EffectiveMethod = plan,
        (   memberchk(sheets_source(_), Options)
        ->  %% a repair: the charter of the first attempt stands
            wp_file(Out, 'charter.json', CharterFile),
            wp_read_json_file(CharterFile, CharterJson),
            CharterFailure = none,
            wp_opt(Options, refuted_entry, json([]), RefutedJson),
            wp_cache_repair_json(RefutedJson, CacheJson)
        ;   wp_supplied_charter(Text, Options, _TaskText, CharterJson,
                                CharterFailure),
            wp_write_charter_out(Out, CharterJson),
            wp_cache_disabled_json(plan, 'caller-supplied sheets', CacheJson)
        ),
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
                                 Budget, Result0, Data),
                wp_signature_checked(Text, CharterJson, Result0, Result),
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
    wp_signature_checked(Text, CharterJson, Result, Result1),
    (   Result1 = planned(Program, Sheets, Log)
    ->  Planned = true
    ;   Result1 = failed(Faults, Log),
        Planned = false,
        Program = none,
        Sheets = [],
        Faults = Faults
    ),
    wp_log_json(Log, LogJson),
    % the sheets of a test repair are the model's, whoever gave the first ones
    (   Source == supplied, \+ memberchk(sheets_source(_), Options)
    ->  FactsBy = caller
    ;   FactsBy = model
    ),
    nb_setval('$bugyguard_patch', none),
    (   Planned == true
    ->  nb_setval('$bugyguard_snapshots', []),
        nb_setval('$bugyguard_git', json([])),
        nb_setval('$bugyguard_test', none),
        catch((   wp_stage_planned(MethodAtom, Name, Text, Program, Sheets, Log,
                         LogJson, Targets, Out, WriteDir, Paths, Replace,
                         Embed, Rollback, TestCmd, TestTimeout, CommitMsg,
                         Budget, RandomCases, RandomSeed, CacheJson,
                         Source, FactsBy, UsageJson, ModelSec, T0, Report0)
              ->  Stage = done(Report0)
              ;   Stage = stopped('the run stopped part way: a file or a command of it failed')
              ), StageE,
              ( wp_raised_fault(StageE, StageF0), Stage = stopped(StageF0) )),
        (   Stage = done(Report)
        ->  true
        ;   Stage = stopped(StageF),
            nb_getval('$bugyguard_test', Ran),          % it can stop after its test
            (   Ran = json(_) -> TestJson = Ran
            ;   wp_test_skipped(TestCmd, TestTimeout, WriteDir, Out, TestJson)
            ),
            wp_stage_failed(MethodAtom, Text, [StageF], LogJson, Out, TestJson,
                            CacheJson, Source, FactsBy, UsageJson, ModelSec, T0, Report1),
            wp_stage_stopped(Rollback, Out, Report1, Report)
        ),
        nb_setval('$bugyguard_snapshots', [])
    ;   wp_test_skipped(TestCmd, TestTimeout, WriteDir, Out, TestJson),
        wp_stage_failed(MethodAtom, Text, Faults, LogJson, Out, TestJson,
                       CacheJson, Source, FactsBy, UsageJson, ModelSec, T0, Report)
    ).

%% The artifact directory and the workspace are two directories: an artifact
%% has the name of the file it is written for. Asked before anything is
%% written.
wp_run_dirs(Out, WriteDir) :-
    ( Out == '' -> true ; wp_ensure_dir(Out) ),
    ( WriteDir == '' -> true ; wp_ensure_dir(WriteDir) ),
    (   Out \== '', WriteDir \== '', same_file(Out, WriteDir)
    ->  throw(wp_bad_paths('out and write_dir must be two directories: the artifacts would overwrite the workspace files'))
    ;   true
    ).

%% wp_forget_closures(+Out): with the closure of a repository task, an apply or
%% a batch that ran in this directory before, or with a file that only these
%% write, the reviews would take this run for that one. A campaign's report goes
%% to another name: its rows were paid for.
wp_forget_closures(Out) :-
    wp_forget_task_closure(Out),
    wp_forget_campaign(Out).

wp_forget_task_closure(Out) :-
    (   ( member(Closure, ['task.json', 'apply.json']), wp_tool_closure(Out, Closure, _) ; wp_killed_apply(Out) )
    ->  forall(( member(N, ['task.json', 'apply.json', 'selection.json', 'discovery.json',
                            'acceptance.json', 'context.json', 'regressions.json',
                            'gate_review.json', 'semantic_review.json', 'sources.json',
                            'source-review.json']),
                 wp_file(Out, N, File), exists_file(File) ),
               catch(delete_file(File), _, true))
    ;   true
    ).

%% An apply or a batch that was killed left the review of its source and no apply.json.
wp_killed_apply(Out) :-
    wp_file(Out, 'source-review.json', File), wp_read_json_file(File, J), J = json(_),
    ( wp_json_get(J, tool, none, bugyguard) -> true ; wp_json_get(J, required, none, V), V \== none ).

wp_forget_campaign(Out) :-
    (   wp_tool_closure(Out, 'campaign.json', Campaign)
    ->  wp_store_free_name(Campaign, Kept), catch(rename_file(Campaign, Kept), _, true),
        format(user_error, "bugyguard: a campaign ran in this directory; its report is now ~w~n", [Kept])
    ;   true
    ).

wp_tool_closure(Out, Name, File) :-
    wp_file(Out, Name, File), exists_file(File),
    wp_read_json_file(File, J), J = json(_),
    wp_json_get(J, tool, none, bugyguard).

%% An artifact never takes the place of a file that this tool did not write:
%% the directory may hold the user's own sources (each writer names itself at
%% the head of its text), or a report.json of another program. An empty file is
%% what a full disk leaves, and is nobody's work. A bundle asks it with no
%% target, for its own directory and for that of each task.
wp_out_is_free('', _, _, _) :- !.
wp_out_is_free(Out, Targets, Name, Paths) :-
    (   (   member(T, Targets),
            catch(wp_target_file_for(T, Name, Paths, F), _, fail),
            wp_file(Out, F, Path), exists_file(Path),
            catch(read_file_to_codes(Path, Codes), _, fail),
            Codes \== [], \+ wp_writers_text(Codes)
        ;   \+ wp_run_dir(Out),
            (   member(F, ['report.json', 'tests.json', 'tests.log', 'git.json',
                           'cache.json', 'backup.json', 'patch.json',
                           'changes.patch', 'charter.json', 'evidence.json',
                           'execution.json', 'knowledge.json', 'proof.json',
                           'repairs.json', 'rollback.json',
                           'transformations.json', 'workspace_verification.json',
                           'formal_representation.json',
                           'counterexample_analysis.json']),
                wp_file(Out, F, Path), exists_file(Path), \+ size_file(Path, 0)
            ;   member(F, [backup, patches, counterexamples]),
                wp_file(Out, F, Path), exists_directory(Path)
            ),
            \+ wp_closure_file(Out, F)
        )
    ->  format(atom(M), 'out holds ~w, which this tool did not write: name another directory', [F]),
        throw(wp_bad_paths(M))
    ;   true
    ).

%% What stands beside a closure where no report.json is: a repository task that
%% was refused has written its files beside its task.json, and an apply that was
%% killed as it made its copies, beside the review of its source.
wp_closure_file(Out, F) :-
    (   memberchk(F, ['charter.json', 'repairs.json', 'patch.json', 'changes.patch']),
        wp_tool_closure(Out, 'task.json', _)
    ;   memberchk(F, ['patch.json', 'changes.patch', backup]), wp_killed_apply(Out)
    ), !.

%% A run has written in the directory: each one begins with its backup.json,
%% and ends with its report.json. A bundle that was stopped has the directory
%% of its first task.
wp_run_dir(Out) :-
    wp_file(Out, 'backup.json', BF), wp_read_json_file(BF, Backup),
    Backup = json(_), \+ wp_json_get(Backup, snapshots, none, none), !.
wp_run_dir(Out) :- wp_run_report(Out), !.
wp_run_dir(Out) :-
    wp_file(Out, 'tasks/task-1', Task), exists_directory(Task), wp_run_dir(Task).

%% The report.json of a run is there. One that was cut is none.
wp_run_report(Out) :-
    wp_file(Out, 'report.json', RF), wp_read_json_file(RF, Report),
    Report = json(_),
    (   wp_json_get(Report, tool, none, bugyguard) -> true
    ;   \+ wp_json_get(Report, quality, none, none)
    ).

wp_writers_text(Codes) :-
    atom_codes(Text0, Codes),
    ( atom_concat('#ifndef PG_BASE\n#define PG_BASE\n', Text, Text0) -> true ; Text = Text0 ),
    once(sub_atom(Text, P, _, _, 'written by the reasoning library')),
    sub_atom(Text, 0, P, _, Head),
    \+ sub_atom(Head, _, _, _, '\n').

%% A directory used again holds the files of the run before: what this run
%% does not write must not read as its own (a rollback reads backup.json, a
%% bundle the patch of each task, a review the manifest). Only files by
%% name, and only the tool's.
wp_forget_last_run('') :- !.
wp_forget_last_run(Out) :-
    wp_keep_backups(Out),              % asks a closure
    wp_forget_closures(Out),
    wp_forget_run_files(Out),
    wp_forget_reviews(Out),
    (   catch(wp_renew_json_file(Out, 'backup.json',
                                 json([enabled- @(false), snapshots-[]])), _, fail)
    ->  true
    ;   format(atom(M), 'the artifact directory cannot be written: ~w', [Out]),
        throw(wp_bad_paths(M))
    ).

%% What a run or a bundle of before wrote there, and the next one may not.
wp_forget_run_files(Out) :-
    (   wp_run_dir(Out)
    ->  forall(( member(N, ['report.json', 'workspace_verification.json',
                            'rollback.json', 'git.json', 'patch.json',
                            'changes.patch', 'tests.json', 'tests.log',
                            'repairs.json']),
                 wp_file(Out, N, F), exists_file(F) ),
               catch(delete_file(F), _, true))
    ;   true
    ).

%% The reviews of the run before and its manifest: each says whose it is.
wp_forget_reviews(Out) :-
    catch(wp_forget_manifest(Out), _, true),
    forall(( member(N, ['review.json', 'semantic_review.json']), wp_tool_closure(Out, N, F) ),
           catch(delete_file(F), _, true)).

%% A planned run that failed or raised part way: the files that it had
%% changed go back to their snapshots where that was asked for, and the
%% report says which they are and whether they are back. What it had committed
%% stays.
wp_stage_stopped(Rollback, Out, Report0, Report) :-
    Report0 = wp_report(Pass, Q0, Usage, Source, Sec, OutS),
    nb_getval('$bugyguard_snapshots', Snaps0),
    nb_getval('$bugyguard_git', GitJson),
    wp_json_get(GitJson, committed, @(false), CommittedJ),
    findall(S-json([file-F, target-T, path-P, status-changed]),
            ( member(S, Snaps0), ( S = own(Snap, _) -> true ; Snap = S ),
              Snap = snap(P, Before, T, F), \+ wp_file_is(P, Before) ),
            Changed),
    findall(S, member(S-_, Changed), Snaps),
    findall(Row, member(_-Row, Changed), Applied),
    (   Rollback == true, CommittedJ == @(false)
    ->  wp_rollback_workspace(Snaps, Out, Rows, RB)
    ;   Rows = [], RB = false
    ),
    wp_bool_json(Rollback, RollbackJ), wp_bool_json(RB, RBJ),
    ( GitJson == json([]) -> Git = [git_committed-CommittedJ] ; Git = [git-GitJson, git_committed-CommittedJ] ),
    foldl(wp_put_field, [planned- @(true),
                         applied-Applied, rollback_on_failure-RollbackJ,
                         rolled_back-RBJ, rollback-Rows|Git], Q0, Q),
    Report = wp_report(Pass, Q, Usage, Source, Sec, OutS),
    (   Out == '' -> true
    ;   ( GitJson == json([]) -> true ; wp_artifact_tried(Out, 'git.json', GitJson) ),
        wp_artifact_tried(Out, 'rollback.json',
                          json([requested-RollbackJ, rolled_back-RBJ, rows-Rows])),
        wp_file(Out, 'report.json', RF),
        wp_read_json_file(RF, RJ0),
        wp_json_replace(RJ0, quality, Q, RJ),
        wp_artifact_tried(Out, 'report.json', RJ)
    ).

wp_put_field(Key-Value, Json0, Json) :- wp_json_replace(Json0, Key, Value, Json).

%% the file is as a snapshot found it
wp_file_is(Path, missing) :- !, \+ exists_file(Path).
wp_file_is(Path, existed(Codes)) :- !,
    exists_file(Path), catch(read_file_to_codes(Path, Now), _, fail), Now == Codes.
wp_file_is(_, _).

%% A task that names its function (`name(p: T, ...) -> T', its own text or
%% the charter's) gets a program with that function, of those types
%% (plan_not_asked/3): also from supplied, cached and repaired sheets, which
%% no round of the plan has asked.
wp_signature_checked(Text, CharterJson, planned(P, Sheets, Log), Result) :-
    (   nonvar(CharterJson), wp_json_get(CharterJson, task, '', Task0),
        atom(Task0), Task0 \== ''
    ->  Task = Task0
    ;   Task = Text
    ),
    plan_not_asked(Task, P, Fault),
    !,
    append(Log, [round(signature, [Fault])], Log1),
    Result = failed([Fault], Log1),
    Sheets = Sheets.
wp_signature_checked(_, _, Result, Result).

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
    catch(wp_artifact(Out, 'charter.json', CharterJson), wp_stopped(M),
          throw(wp_bad_paths(M))).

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

wp_raised_fault(wp_stopped(M), M) :- !.
wp_raised_fault(wp_bad_paths(M), M) :- !.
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
    ( catch(lv_model(Model), _, fail) -> true ; Model = '' ),
    format(atom(KeyText),
           'bugyguard-cache-v3|~w|~w|~w|~w|~q|~w|~w|~w|~w|~w|~w|~w|~w',
           [Method, Model, Text, Name, Charter0, CharterHash, RepairsKey,
            QK, PK, InfK, ISK, ECK, ELK]),
    atom_codes(KeyText, KeyCodes),
    wp_codes_sha256(KeyCodes, Key),
    (   On == true
    ->  atom_concat(Dir, '/', D1),
        atom_concat(D1, Key, F0),
        atom_concat(F0, '.pl', File)
    ;   File = ''
    ),
    wp_opt(Options, refresh_cache, false, Refresh0),
    wp_bool_norm(Refresh0, Refresh).

wp_charter_fingerprint('', '') :- !.
wp_charter_fingerprint(File, H) :-
    ( wp_file_sha256(File, H0) -> H = H0 ; H = missing ).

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
                             read_term(S, T, [double_quotes(string)]),
                             close(S)),
          _, fail),
    nonvar(T),
    T \== end_of_file,
    Entry = T.

wp_cache_rebuild(derive, Name, _TaskText, concepts(Cs), Budget, Result) :- !,
    Budget = budget(_, _, _, _, EdgesCheck, _),
    (   Cs = [concept(F, _, _, _, _, _)|_],
        catch(program_rebuild(F, Cs, [edges(EdgesCheck)], R0), _, fail)
    ->  (   R0 = planned(program(_, Defs), Sheets, _Reached)
        ->  wp_plan_check(program(Name, Defs), Sheets, EdgesCheck, Result)
        ;   Result = failed(['cache concepts did not rebuild'])
        )
    ;   Result = failed(['cache concepts did not rebuild'])
    ).
wp_cache_rebuild(_Method, Name, _TaskText, sheets(Sheets), Budget, Result) :- !,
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

%% wp_test_refutes(+TestJson): the test command ran and said no. One that was
%% stopped at its time (124), or that is not there (126, 127), says nothing of
%% the program.
wp_test_refutes(TestJson) :-
    wp_json_get(TestJson, exit, '', Exit),
    integer(Exit), \+ memberchk(Exit, [0, 124, 126, 127]).

%% Knowledge that an external test refuted is no verified knowledge: its
%% entry goes, and the record says so. The test has met the run's program only
%% where that stands in the workspace, and not a file the run left alone.
wp_cache_forget(CacheJson0, CacheJson) :-
    wp_json_get(CacheJson0, status, off, Status),
    wp_json_get(CacheJson0, file, '', File),
    (   memberchk(Status, [written, hit]), File \== ''
    ->  catch(delete_file(File), _, true),
        wp_json_get(CacheJson0, note, '', Note0),
        atom_concat(Note0, '; the external test refuted it: the entry is removed', Note),
        wp_json_replace(CacheJson0, note, Note, CacheJson)
    ;   CacheJson = CacheJson0
    ).

%% The facts of a test repair take the place of the refuted entry once the
%% external test has passed them: until then the status is `repair'. A run
%% whose facts were supplied, or that uses no cache, has no such entry.
wp_cache_repair_json(Refuted, CacheJson) :-
    wp_json_get(Refuted, file, '', File),
    (   File \== ''
    ->  wp_json_replace(Refuted, status, repair, J1),
        wp_json_replace(J1, note, 'sheets of a test repair', CacheJson)
    ;   wp_cache_disabled_json(plan, 'sheets of a test repair', CacheJson)
    ).

wp_cache_keep_repair(CacheJson0, Text, Sheets, Out, CacheJson) :-
    (   wp_json_get(CacheJson0, status, off, repair),
        wp_json_get(CacheJson0, file, '', File),
        wp_json_get(CacheJson0, method, plan, Method),
        wp_file(Out, 'charter.json', CharterFile),
        wp_read_json_file(CharterFile, CharterJson),
        wp_json_get(CharterJson, task, Text, TaskText),
        catch(wp_cache_write(File, bugyguard_cache(v1, Method, Text, TaskText,
                                                   CharterJson, sheets(Sheets))),
              _, fail)
    ->  wp_json_replace(CacheJson0, status, written, J1),
        wp_json_replace(J1, note, 'the facts of a test repair stored', CacheJson)
    ;   CacheJson = CacheJson0
    ).

%% A bundle's test does not say whose facts are wrong: no task's are
%% verified knowledge then.
wp_bundle_cache_forget(OutDirs) :-
    forall(member(Dir, OutDirs),
           ( wp_file(Dir, 'cache.json', File),
             wp_read_json_file(File, CacheJson),
             wp_cache_forget(CacheJson, _) )).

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
        ;   Outcome = failed(Why),
            TaskText = none,
            CharterJson = json([mode-extracted, source-model,
                                status-rejected, faults-Why]),
            atomic_list_concat(Why, '; ', WhyText),
            format(atom(F), 'the task charter could not be read: ~w', [WhyText]),
            Failure = charter_failed([F])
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
        Acc = [LastJ|_],
        wp_json_get(LastJ, faults, [], LastFaults),
        Outcome = failed(LastFaults)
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
                 RandomSeed, CacheJson0, Source, FactsBy, UsageJson, ModelSec,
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
    ( EdgesCheck == true -> EdgeCheckStatus = done_in_knowledge_stage ; EdgeCheckStatus = not_run ),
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
                      edge_check-EdgeCheckStatus]),
    wp_git_before(WriteDir, GitBefore),
    wp_snapshot_workspace(Targets, Name, WriteDir, Out, Paths,
                          Snapshots, BackupJson),
    nb_setval('$bugyguard_snapshots', Snapshots),    % for wp_stage_stopped/4
    % in one step: where it cannot be written, the one that the run began with still says whose the directory is
    (   ( Out == '' ; catch(wp_renew_json_file(Out, 'backup.json', BackupJson), _, fail) )
    ->  true
    ;   format(atom(NoBackup), 'the file ~w/backup.json cannot be written', [Out]), throw(wp_stopped(NoBackup))
    ),
    wp_targets_sources(Targets, Name, Program, Out, WriteDir, Paths,
                       Replace, Embed, SourceRows, AppliedRows, ConflictRows),
    % only what this run wrote is its own to take back
    wp_written_snapshots(Snapshots, AppliedRows, WrittenSnapshots),
    nb_setval('$bugyguard_snapshots', WrittenSnapshots),
    wp_written_backup(BackupJson, AppliedRows, WrittenBackupJson),
    ( Out == '' -> true ; wp_kept(wp_renew_json_file(Out, 'backup.json', WrittenBackupJson)) ),
    wp_build_changes_patch(Out, WriteDir, SourceRows, Snapshots, PatchJson),
    nb_setval('$bugyguard_patch', PatchJson),        % for wp_stage_failed/13
    wp_written_rows(SourceRows, WrittenRows),
    wp_execute_targets(Targets, Program, Calls, Refs, Out,
                       ExecRows, ExecPass0, ExecWrongs0),
    (   RandomCases > 0, NRandom =:= 0
    ->  % a check that was asked for and did not run is no pass
        ExecPass = false,
        format(atom(NoRandom), 'none of the ~d random cases asked for could be made', [RandomCases]),
        append(ExecWrongs0, [NoRandom], ExecWrongs)
    ;   ExecPass = ExecPass0, ExecWrongs = ExecWrongs0
    ),
    wp_same_rows(SourceRows, SameRows0),
    wp_same_standing(WriteDir, SameRows0, SameRows),     % the test may change them
    wp_run_test_cmd(TestCmd, TestTimeout, WriteDir, Out,
                    TestJson, TestPass, TestWrongs),
    nb_setval('$bugyguard_test', TestJson),
    wp_json_get(TestJson, error, '', NoLog),
    ( NoLog == '' -> true ; throw(wp_stopped(NoLog)) ),
    wp_test_status(TestJson, TestStatus, TestOk),
    % after the test command, which may change a file or take it away: what
    % is verified is what stays in the workspace
    wp_verify_workspace(WriteDir, Targets, Program, Calls, Refs,
                        SourceRows, Out, WorkspaceRows, WorkspacePass,
                        WorkspaceWrongs),
    (   ProofPass == true, ExecPass == true, WorkspacePass == true,
        ConflictRows == [], wp_test_refutes(TestJson)
    ->  wp_cache_forget(CacheJson0, CacheJson)
    ;   TestStatus == passed
    ->  wp_cache_keep_repair(CacheJson0, Text, Sheets, Out, CacheJson)
    ;   CacheJson = CacheJson0
    ),
    wp_bool_json(ExecPass, ExecPassJ),
    findall(InputText, ( member(_-Call, Calls), format(atom(InputText), '~q', [Call]) ), InputTexts),
    ExecutionJson = json([stage-execution, pass-ExecPassJ,
                          calls-NCases, examples-NExamples,
                          edge_cases-NEdges,
                          edge_cases_skipped-NEdgeSkipped,
                          random_cases-NRandom,
                          random_cases_skipped-NRandomSkipped,
                          targets-ExecRows,
                          inputs-InputTexts,
                          wrong_cases-ExecWrongs]),
    (   ProofPass == true, ExecPass == true, WorkspacePass == true,
        TestOk == true, ConflictRows == []
    ->  BasePass = true
    ;   BasePass = false
    ),
    wp_deliver(WriteDir, GitBefore, CommitMsg, BasePass, AppliedRows, SameRows,
               WrittenSnapshots, Rollback, Out, GitJson, GitCommitted, AllPass,
               RollbackRows, RolledBack),
    append(ExecWrongs, WorkspaceWrongs, AllWrongs0),
    append(AllWrongs0, TestWrongs, AllWrongs),
    wp_save_wrongs(Out, AllWrongs, SavedWrongs),
    wp_save_exec_regressions(Out, Program, Calls, Refs, SourceRows,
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
                        WorkspaceRows, TestJson, TestStatus, FactsBy, EvidenceJson),
    wp_bool_json(WorkspacePass, WorkspacePassJ),
    % with no workspace nothing was verified there, and nothing failed
    (   WriteDir == '' -> WorkspaceStatus = not_configured
    ;   WorkspacePass == true -> WorkspaceStatus = passed
    ;   WorkspaceStatus = failed
    ),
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
    % external_test_pass says that the caller's command passed. Whether that
    % command tests the change is not asked here, only by the semantic review.
    VerificationJson = json([generation_pass-GenerationPassJ,
                            internal_consistency_pass-InternalPassJ,
                            external_test_status-TestStatus,
                            external_test_pass-TestPassJ,
                            independently_verified- @(false),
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
        workspace_status-WorkspaceStatus, workspace_pass-WorkspacePassJ,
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
    atom_codes(ProgramText, ProgramCodes),
    wp_codes_sha256(ProgramCodes, ProgramSha),
    TransformJson = json([stage-transformations, program_sha256-ProgramSha,
                          targets-SourceRows]),
    % while nothing is committed a run without its evidence is no pass, and is
    % taken back; a commit stays, and so does the verdict of a run that failed
    ( AllPass == true, GitCommitted == false -> Artifact = wp_artifact ; Artifact = wp_artifact_tried ),
    (   Out == ''
    ->  true
    ;   call(Artifact, Out, 'git.json', GitJson),
        call(Artifact, Out, 'knowledge.json', KnowledgeJson),
        call(Artifact, Out, 'formal_representation.json', FormalJson),
        call(Artifact, Out, 'transformations.json', TransformJson),
        call(Artifact, Out, 'proof.json', ProofJson),
        call(Artifact, Out, 'execution.json', ExecutionJson),
        call(Artifact, Out, 'workspace_verification.json',
            json([stage-workspace_verification, status-WorkspaceStatus,
                  pass-WorkspacePassJ, targets-WorkspaceRows,
                  wrong_cases-WorkspaceWrongs])),
        call(Artifact, Out, 'counterexample_analysis.json', AnalysisJson),
        call(Artifact, Out, 'tests.json', TestJson),
        call(Artifact, Out, 'cache.json', CacheJson),
        call(Artifact, Out, 'rollback.json',
            json([requested-RollbackJ, rolled_back-RolledBackJ,
                  rows-RollbackRows])),
        call(Artifact, Out, 'evidence.json', EvidenceJson),
        wp_artifacts_there(Out,
                     [knowledge-'knowledge.json',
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
                      counterexample_analysis-'counterexample_analysis.json'],
                           ArtifactsJson),
        call(Artifact, Out, 'report.json',
            json([task-Text, method-Method, source-Source,
                  quality-QualityJson,
                  tokens-UsageJson, total_seconds-TotalSec,
                  artifacts-ArtifactsJson]))
    ),
    ( Out == '' -> OutS = '' ; OutS = Out ),
    Report = wp_report(AllPass, QualityJson, UsageJson, Source, TotalSec, OutS).

wp_quality_pass_json(true, @(true)) :- !.
wp_quality_pass_json(false, @(false)).

wp_bool_json(true, @(true)) :- !.
wp_bool_json(false, @(false)).

wp_stage_failed(Method, Text, Faults, LogJson, Out, TestJson, CacheJson, Source,
                FactsBy, UsageJson, _ModelSec, TStart, Report) :-
    length(LogJson, NRounds),
    ProofJson = json([stage-proof, pass- @(false), planned- @(false),
                      faults-Faults, rounds-LogJson]),
    ExecutionJson = json([stage-execution, pass- @(false), planned- @(false),
                          targets-[], wrong_cases-[]]),
    (   Out \== '',
        catch(( wp_ensure_dir_out(Out, 'counterexamples', _),
                wp_write_json_file(Out, 'counterexamples/plan-failure.json',
                    json([stage-knowledge, faults-Faults, rounds-LogJson])) ),
              _, fail)
    ->  Saved = ['counterexamples/plan-failure.json']
    ;   Saved = []
    ),
    length(Saved, NSaved),
    AnalysisJson = json([planning_rounds-NRounds,
                         preserved-Saved,
                         unresolved_faults-Faults,
                         count-NSaved,
                         repairs_in_knowledge_rounds-LogJson]),
    wp_json_get(TestJson, status, not_configured, TestStatus),
    wp_json_get(TestJson, pass, @(false), TestPassJ),
    wp_evidence_failed(Faults, TestJson, TestStatus, FactsBy, EvidenceJson),
    nb_getval('$bugyguard_patch', Patch0),           % of a run that stopped part way
    (   Patch0 = json(_) -> PatchJson = Patch0
    ;   wp_patch_artifact_disabled(Out, PatchJson)
    ),
    VerificationJson = json([generation_pass- @(false),
                            internal_consistency_pass- @(false),
                            external_test_status-TestStatus,
                            external_test_pass-TestPassJ,
                            independently_verified- @(false),
                            semantic_review_status-not_run,
                            accepted- @(false),
                            closure_review_only- @(true)]),
    QualityJson = json([pass- @(false), planned- @(false),
                        proof_pass- @(false), execution_pass- @(false),
                        generation_pass- @(false),
                        internal_consistency_pass- @(false),
                        acceptance_pass- @(false),
                        external_test_status-TestStatus,
                        verification-VerificationJson,
                        knowledge_source-Source,
                        test-TestJson, test_pass-TestPassJ,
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
    ;   wp_artifact_tried(Out, 'knowledge.json', KnowledgeJson),
        wp_artifact_tried(Out, 'formal_representation.json', FormalJson),
        wp_artifact_tried(Out, 'transformations.json', TransformJson),
        wp_artifact_tried(Out, 'proof.json', ProofJson),
        wp_artifact_tried(Out, 'execution.json', ExecutionJson),
        wp_artifact_tried(Out, 'counterexample_analysis.json', AnalysisJson),
        wp_artifact_tried(Out, 'tests.json', TestJson),
        wp_artifact_tried(Out, 'cache.json', CacheJson),
        wp_artifact_tried(Out, 'evidence.json', EvidenceJson),
        wp_artifacts_there(Out,
                     [knowledge-'knowledge.json',
                      formal_representation-'formal_representation.json',
                      transformations-'transformations.json',
                      proof-'proof.json', execution-'execution.json',
                      tests-'tests.json', tests_log-'tests.log',
                      cache-'cache.json',
                      patch-'changes.patch',
                      patch_metadata-'patch.json',
                      evidence-'evidence.json',
                      counterexamples-'counterexamples/',
                      counterexample_analysis-'counterexample_analysis.json'],
                           ArtifactsJson),
        wp_artifact_tried(Out, 'report.json',
            json([task-Text, method-Method, source-Source,
                  quality-QualityJson,
                  tokens-UsageJson, total_seconds-TotalSec,
                  artifacts-ArtifactsJson]))
    ),
    ( Out == '' -> OutS = '' ; OutS = Out ),
    Report = wp_report(false, QualityJson, UsageJson, Source, TotalSec, OutS).

%% ---- helpers for stages ------------------------------------------------

%% The artifacts that a report names are there.
wp_artifacts_there(Out, Pairs, json(There)) :-
    findall(K-F, ( member(K-F, Pairs), wp_file(Out, F, Path),
                   access_file(Path, exist) ), There).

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

%% A target's outcome is the reference's: the same term, a double the same
%% up to the last digits that a driver prints. (The tolerance of a model's
%% example, a millionth, is not for a program that was run.)
wp_outcome_same(value(A), value(B)) :- !, wp_value_same(A, B).
wp_outcome_same(A, B) :- A == B.

wp_value_same(A, B) :- A == B, !.
wp_value_same(A, B) :-
    float(A), float(B), !,
    catch(abs(A - B) =< 1.0e-12 * max(abs(A), abs(B)), error(evaluation_error(_), _), fail).
wp_value_same(A, B) :-
    is_list(A), is_list(B),
    maplist(wp_value_same, A, B).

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
        wp_calls_in_turn(Raw, InTurn),
        wp_collect_edge_calls(InTurn, Program, Offset, MaxId,
                              Calls, Refs, N, _),
        % what was asked for and did not run, whatever the reason
        Skipped is Count - N
    ;   Calls = [], Refs = [], N = 0, Skipped = 0
    ).

%% One call of each function in turn: a helper whose sheet stands first
%% does not take the cases of the function that the task asks for.
wp_calls_in_turn(Calls, InTurn) :-
    findall(F, member(F-_, Calls), Fs0),
    list_to_set(Fs0, Fs),
    findall(I-Call,
            ( member(F, Fs),
              findall(F-Args, member(F-Args, Calls), FCalls),
              nth1(I, FCalls, Call)
            ),
            Keyed0),
    keysort(Keyed0, Keyed),
    findall(Call, member(_-Call, Keyed), InTurn).

wp_target_ext(cocolog, 'pl').
wp_target_ext(python, 'py').
wp_target_ext(c, 'c').
wp_target_ext(cicilang, 'cicilang.c').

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
        wp_kept(write_file_from_codes(PatchPath, [])),
        wp_codes_sha256([], EmptySha),
        PatchJson = json([enabled-FJ, path-PatchPath, bytes-0,
                          sha256-EmptySha, files-[], skipped-[]]),
        wp_artifact_tried(Out, 'patch.json', PatchJson)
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
    wp_codes_bytes(PatchCodes, Bytes),
    wp_bool_json(Enabled, EnabledJ),
    (   Out == ''
    ->  PatchPath = ''
    ;   wp_file(Out, 'changes.patch', PatchPath),
        (   write_file_from_codes(PatchPath, PatchCodes) -> true
        ;   format(atom(M), 'the file ~w cannot be written', [PatchPath]),
            throw(wp_stopped(M))
        )
    ),
    wp_codes_sha256(PatchCodes, PatchSha),
    PatchJson = json([enabled-EnabledJ, path-PatchPath, bytes-Bytes,
                      sha256-PatchSha, files-Files, skipped-Skipped]),
    ( Out == '' -> true ; wp_artifact(Out, 'patch.json', PatchJson) ).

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
    wp_diff_label(OldLabel, OldLabel1), wp_diff_label(NewLabel, NewLabel1),
    codegen_shell_quote(OldLabel1, QOldLabel),
    codegen_shell_quote(NewLabel1, QNewLabel),
    % -a: an old file with a NUL byte has a patch too, and not the line
    % `Binary files differ'
    format(atom(Cmd),
           'diff -a -u --label ~w --label ~w ~w ~w 2>/dev/null',
           [QOldLabel, QNewLabel, QOld, QNew]),
    catch(proc_run(Cmd, 30000, Codes0, Exit), _, ( Codes0 = [], Exit = none )),
    catch(delete_file(OldFile), _, true),
    catch(delete_file(NewFile), _, true),
    codegen_shell_quote(Dir, QDir),
    format(atom(RmCmd), 'rm -rf ~w', [QDir]),
    catch(proc_run(RmCmd, 10000, _, _), _, true),
    % what a diff that is not there or fails prints is no patch
    (   Exit == 0 -> Codes = []
    ;   Exit == 1, Codes0 = [0'-, 0'-, 0'-|_] -> Codes = Codes0
    ;   throw(error(codegen_error(diff, 'diff made no patch'), wp_unified_diff/5))
    ).

%% patch(1) reads a name with a space only where a tab ends it.
wp_diff_label(Label, Label1) :-
    (   sub_atom(Label, _, 1, _, ' ') -> atom_concat(Label, '\t', Label1)
    ;   Label1 = Label ).

wp_target_file_for(Target, Name, Paths, File) :-
    (   memberchk(Target-Path, Paths), Path \== ''
    ->  File = Path
    ;   wp_target_file(Target, Name, File)
    ).

wp_target_paths(Options, Paths) :-
    wp_opt(Options, paths, none, PJson),
    (   PJson \== none, PJson \= json(_)
    ->  throw(wp_bad_paths('paths must be a JSON object'))
    ;   PJson = json(Ps), member(K-_, Ps), \+ memberchk(K, [cocolog, python, c, cicilang])
    ->  format(atom(M), 'paths names ~w, which is none of the targets cocolog, python, c and cicilang', [K]),
        throw(wp_bad_paths(M))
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
    ;   PJson = json(Pairs), memberchk(T-P1, Pairs), P1 \== @(null)     % null is not given
    ->  (   ( atom(P1) ; string(P1) ) -> wp_path_atom(P1, P)
        ;   format(atom(M), 'the path for ~w must be a text, and not ~w', [T, P1]),
            throw(wp_bad_paths(M))
        )
    ;   P = ''
    ),
    wp_check_target_path(P).

wp_path_atom(X, A) :-
    ( atom(X) -> A = X ; atom_string(A, X) ).

wp_check_target_path('') :- !.
wp_check_target_path(P) :-
    atom(P),
    P \== '',
    % the path is written into the text of the drivers: a line break would end
    % their comment and begin a line of code, a `"' the name of an #include
    atom_codes(P, PCs),
    \+ ( member(C, PCs), ( C < 32 ; C =:= 127 ; C =:= 0'" ) ),
    \+ sub_atom(P, 0, 1, _, '/'),
    atomic_list_concat(Parts, '/', P),
    Parts \== [],
    forall(member(Part, Parts),
           ( \+ wp_blank(Part), Part \== '.', Part \== '..' )),
    \+ sub_atom(P, _, 1, _, '\\'),
    !,
    (   member(Part1, Parts), downcase_atom(Part1, '.git')     % git runs what stands there
    ->  format(atom(M), 'the target ~w is in the directory of git itself', [P]),
        throw(wp_bad_paths(M))
    ;   true
    ).
wp_check_target_path(P) :-
    format(atom(M), 'target path must be a safe relative path: ~w', [P]),
    throw(wp_bad_paths(M)).

%% A run with no target, or with one that is none, would pass and run nothing:
%% it is refused.
wp_known_targets(Ts0, Ts) :-
    (   is_list(Ts0), Ts0 \== [],
        forall(member(T, Ts0), ( atom(T), wp_target_ext(T, _) ))
    ->  list_to_set(Ts0, Ts)
    ;   format(atom(M), 'targets must be a list of cocolog, python, c and cicilang, and not ~q', [Ts0]),
        throw(wp_bad_paths(M))
    ).

%% Two targets never share a file: c and cicilang have one extension.
wp_distinct_files(Targets, Name, Paths) :-
    findall(F-T, ( member(T, Targets),
                   catch(wp_target_file_for(T, Name, Paths, F), _, fail) ), Ps),
    (   append(_, [F-T1|Rest], Ps), member(F-T2, Rest), T1 \== T2
    ->  format(atom(M), 'the targets ~w and ~w would both be written to ~w: give one of them a path', [T1, T2, F]),
        throw(wp_bad_paths(M))
    ;   true
    ).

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
            (   write_file_from_codes(ArtPath, SrcCodes) -> true
            ;   format(atom(ArtWhy), 'the file ~w cannot be written', [ArtPath]),
                throw(wp_stopped(ArtWhy))
            )
        ),
        (   WriteDir == ''
        ->  Written = '', ApplyStatus = not_written, DiffPath = '',
            Dirty = @(false), Detail = ''
        ;   wp_file(WriteDir, FileName, Written),
            wp_git_dirty(WriteDir, FileName, Dirty),
            wp_own_block(Name, Program, T, Written, Src, Block),
            wp_apply_workspace(WriteDir, Written, T, Block, Src, SrcCodes,
                               Out, FileName, Replace, Embed,
                               ApplyStatus, DiffPath, Detail)
        ),
        (   ArtPath \== '' -> Path = ArtPath ; Path = Written )
    ;   SrcOk = false,
        FileName = '', Written = '', Path = '', ApplyStatus = writer_failed,
        DiffPath = '', Dirty = @(false), Detail = 'writer refused the program',
        SrcCodes = []
    ),
    wp_bool_json(SrcOk, OkJ),
    (   is_list(SrcCodes) -> length(SrcCodes, NChars) ; NChars = 0 ),
    wp_codes_sha256(SrcCodes, SrcSha),
    Row = json([target-T, ok-OkJ, file-FileName, path-Path,
                written-Written, status-ApplyStatus, diff-DiffPath,
                chars-NChars, sha256-SrcSha, detail-Detail]),
    (   memberchk(ApplyStatus, [written, replaced, embedded, embedded_updated]),
        wp_file_sha256(Written, Sha)
    ->  true
    ;   Sha = ''
    ),
    (   ApplyStatus == written
    ->  A = [json([file-FileName, target-T, path-Written,
                   status-written, dirty_before-Dirty, sha256-Sha])], C = []
    ;   ApplyStatus == replaced
    ->  A = [json([file-FileName, target-T, path-Written,
                   status-replaced, dirty_before-Dirty, diff-DiffPath, sha256-Sha])], C = []
    ;   ApplyStatus == embedded
    ->  A = [json([file-FileName, target-T, path-Written,
                   status-embedded, dirty_before-Dirty, diff-DiffPath, sha256-Sha])], C = []
    ;   ApplyStatus == embedded_updated
    ->  A = [json([file-FileName, target-T, path-Written,
                   status-embedded_updated, dirty_before-Dirty, diff-DiffPath, sha256-Sha])], C = []
    ;   ApplyStatus == conflict
    ->  A = [], C = [json([file-FileName, target-T, path-Written,
                           status-conflict, detail-Detail])]
    ;   A = [], C = []
    ),
    wp_targets_sources(Ts, Name, Program, Out, WriteDir, Paths, Replace,
                       Embed, Rows, Applied1, Conflicts1),
    append(A, Applied1, Applied),
    append(C, Conflicts1, Conflicts).

%% `task' names no program: the block is then its first function's, so a
%% second task's block does not take the first one's place.
wp_block_name(task, program(_, [function(F, _, _, _)|_]), F) :- !.
wp_block_name(Name, _, Name).

%% wp_own_block(+Name, +Program, +Target, +File, +Src, -Block): earlier
%% versions named such a block `task'. It stays the block of its program, or
%% the function would stand twice in the file.
wp_own_block(task, Program, T, File, Src, task) :-
    exists_file(File),
    catch(read_file_to_codes(File, Codes), _, fail),
    atom_codes(Text, Codes),
    wp_block_name(task, Program, F),
    wp_embed_marker(T, begin, F, Begin),
    \+ wp_marker_line(Text, Begin, _, _),
    wp_block_at(T, Text, task, _, Body, _),
    wp_public_names(T, Body, Old), Old \== [],
    wp_public_names(T, Src, New),
    forall(member(N, Old), memberchk(N, New)), !.
wp_own_block(Name, Program, _, _, _, Block) :-
    wp_block_name(Name, Program, Block).

wp_public_names(python, Text, Names) :- !,
    atomic_list_concat(Lines, '\n', Text),
    findall(N, ( member(L, Lines), member(Pre, ['def ', 'class ']),
                 atom_concat(Pre, R, L), atom_codes(R, Cs),
                 wp_ident_codes(Cs, Ns), atom_codes(N, Ns),
                 N \== 'ProgramError', \+ sub_atom(N, 0, 1, _, '_') ), Names).
wp_public_names(T, Text, Names) :- wp_code_names(T, Text, '', Names).

wp_apply_workspace(WriteDir, Written, T, Name, Src, SrcCodes, Out,
                   FileName, Replace, Embed, ApplyStatus, DiffPath, Detail) :-
    (   \+ wp_inside_workspace(WriteDir, Written)
    ->  ApplyStatus = conflict, DiffPath = '',
        Detail = 'the path leaves the workspace through a link'
    ;   wp_link_to_none(Written)
    ->  % the rollback of a new file would take the user's link, and leave the file
        ApplyStatus = conflict, DiffPath = '',
        Detail = 'what stands in the place of the file is a link to no file'
    ;   access_file(Written, exist), \+ exists_file(Written),
        \+ exists_directory(Written)
    ->  % a FIFO: a write into it waits for a reader
        ApplyStatus = conflict, DiffPath = '',
        Detail = 'what stands in the place of the file is no file'
    ;   catch(wp_apply_workspace_(Written, T, Name, Src, SrcCodes, Out,
                                  FileName, Replace, Embed, S, DP, De), _, fail)
    ->  ApplyStatus = S, DiffPath = DP, Detail = De
    ;   ApplyStatus = conflict, DiffPath = '',
        Detail = 'workspace file could not be written'
    ).

%% read_link/3 does not answer for a relative link to a file that is not there.
wp_link_to_none(File) :-
    \+ exists_file(File), \+ exists_directory(File),
    codegen_shell_quote(File, Q),
    format(atom(Cmd), 'test -L ~w && ! test -e ~w', [Q, Q]),
    catch(proc_run(Cmd, 5000, _, 0), _, fail).

wp_apply_workspace_(Written, T, Name, Src, SrcCodes, Out,
                   FileName, Replace, Embed, ApplyStatus, DiffPath, Detail) :-
    wp_ensure_parent_dir(Written),
    (   exists_file(Written)
    ->  (   catch(read_file_to_codes(Written, OldCodes), _, fail)
        ->  (   nonvar(OldCodes)
            ->  (   OldCodes == SrcCodes
                ->  ApplyStatus = same, DiffPath = '', Detail = ''
                ;   Embed == true, memberchk(0, OldCodes)
                ->  % an atom ends at a NUL: the text after it would be lost
                    ApplyStatus = conflict, DiffPath = '',
                    Detail = 'the workspace file holds a NUL byte (UTF-16?)'
                ;   Embed == true
                ->  % --embed keeps the file whatever --replace says
                    wp_embed_source(T, Name, Src, OldCodes, Out, FileName,
                                    EmbedCodes, ApplyStatus, DiffPath,
                                    Detail),
                    (   memberchk(ApplyStatus, [conflict, same])
                    ->  true
                    ;   wp_write_whole(Written, EmbedCodes, existed(OldCodes))
                    )
                ;   Replace == true
                ->  wp_write_diff(Out, FileName, OldCodes, SrcCodes,
                                  DiffPath),
                    wp_write_whole(Written, SrcCodes, existed(OldCodes)),
                    ApplyStatus = replaced, Detail = ''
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
        wp_write_whole(Written, BlockCodes, missing),
        ApplyStatus = written, DiffPath = '', Detail = ''
    ;   wp_write_whole(Written, SrcCodes, missing),
        ApplyStatus = written, DiffPath = '', Detail = ''
    ).

%% A write that fails part way (a full disk) leaves the file as it was.
wp_write_whole(File, Codes, Before) :-
    (   catch(write_file_from_codes(File, Codes), _, fail)
    ->  wp_forget_compiled(File)
    ;   (   Before = existed(OldCodes)
        ->  catch(write_file_from_codes(File, OldCodes), _, fail)
        ;   exists_file(File), catch(delete_file(File), _, fail)
        ),
        fail
    ).

%% Python takes a compiled file for the source's own where the two texts have
%% one length and were written in one second: a test command would run the
%% text before. What it compiled of that goes, and it compiles anew.
wp_forget_compiled(File) :-
    wp_file_base(File, Base), file_directory_name(File, Dir),
    wp_file(Dir, '__pycache__', Cache),
    (   atom_concat(Stem, '.py', Base), exists_directory(Cache),
        catch(directory_files(Cache, Files), _, fail)
    ->  atom_concat(Stem, '.', Begin),
        forall(( member(F, Files), sub_atom(F, 0, _, _, Begin),
                 atom_concat(_, '.pyc', F), wp_file(Cache, F, Path) ),
               catch(delete_file(Path), _, true))
    ;   true
    ).

%% A file is written only where it lies inside the workspace once every
%% link on its way is followed; no answer is no.
wp_inside_workspace(Dir, File) :-
    wp_real_path(Dir, D),
    wp_real_path(File, F),
    ( D == '/' -> Prefix = '/' ; atom_concat(D, '/', Prefix) ),
    sub_atom(F, 0, _, _, Prefix),
    !.

%% wp_real_path(+Path, -Real): absolute, each link followed, the last parts
%% of it need not be there: a `..' takes the part before it away whether that
%% is there or not (u counts them). In POSIX sh: `realpath -m' is GNU's alone.
wp_real_path(Path, Real) :-
    codegen_shell_quote(Path, Q),
    format(atom(Cmd), 'p=~w; case $p in /*) ;; *) p=$PWD/$p ;; esac; r=; u=0; n=0; while :; do if [ -L "$p" ]; then n=$((n + 1)); [ $n -gt 40 ] && exit 1; t=$(readlink "$p") || exit 1; case $t in /*) p=$t ;; *) p=${p%/*}/$t ;; esac; elif [ -d "$p" ]; then d=$(cd -P "$p" && pwd -P) || exit 1; while [ $u -gt 0 ]; do d=${d%/*}; u=$((u - 1)); done; [ "$d" = / ] && d=; printf "%s" "$d$r"; exit 0; else b=${p##*/}; p=${p%/*}; [ -n "$p" ] || p=/; case $b in ""|.) ;; ..) u=$((u + 1)) ;; *) if [ $u -gt 0 ]; then u=$((u - 1)); else r=/$b$r; fi ;; esac; fi; done', [Q]),
    catch(proc_run(Cmd, 5000, Codes, 0), _, fail),
    atom_codes(Real0, Codes),
    ( Real0 == '' -> Real = '/' ; Real = Real0 ).

wp_embed_marker(cocolog, begin, Name, Marker) :- !,
    format(atom(Marker), '% bugyguard:begin ~w', [Name]).
wp_embed_marker(cocolog, end, Name, Marker) :- !,
    format(atom(Marker), '% bugyguard:end ~w', [Name]).
wp_embed_marker(python, begin, Name, Marker) :- !,
    format(atom(Marker), '# bugyguard:begin ~w', [Name]).
wp_embed_marker(python, end, Name, Marker) :- !,
    format(atom(Marker), '# bugyguard:end ~w', [Name]).
wp_embed_marker(cicilang, Which, Name, Marker) :- !,
    wp_embed_marker(c, Which, Name, Marker).
wp_embed_marker(c, begin, Name, Marker) :- !,
    format(atom(Marker), '/* bugyguard:begin ~w */', [Name]).
wp_embed_marker(c, end, Name, Marker) :- !,
    format(atom(Marker), '/* bugyguard:end ~w */', [Name]).

wp_embed_block(T, Name, Src, BlockAtom) :-
    wp_embed_marker(T, begin, Name, Begin),
    wp_embed_marker(T, end, Name, End),
    wp_ensure_newline_atom(Src, SrcN),
    wp_quotes_kept(T, SrcN, SrcK),
    atom_concat(Begin, '\n', B1),
    atom_concat(B1, SrcK, B2),
    atom_concat(B2, End, BlockAtom).

%% A Cocolog source with strings sets the flag double_quotes for all that
%% follows it. A block gives the flag back, or each "..." in the user's own
%% clauses below it would read as a string.
wp_quotes_kept(cocolog, Src, Kept) :-
    sub_atom(Src, _, _, _, ':- set_prolog_flag(double_quotes, string).'), !,
    atomic_list_concat([
':- current_prolog_flag(double_quotes, F), nb_setval(\'$bugyguard_quotes\', F).\n',
Src,
':- nb_getval(\'$bugyguard_quotes\', F), set_prolog_flag(double_quotes, F).\n'], Kept).
wp_quotes_kept(_, Src, Src).

wp_ensure_newline_atom(Atom, AtomN) :-
    atom_length(Atom, N),
    (   N > 0,
        N1 is N - 1,
        sub_atom(Atom, N1, 1, 0, '\n')
    ->  AtomN = Atom
    ;   atom_concat(Atom, '\n', AtomN)
    ).

%% wp_embed_read(+Target, +Old, +Block, +Src, -Why, -Line): what speaks
%% against the source Src as the block Block of the text Old, '' for nothing,
%% and the line before which a new block goes, 0 for the end. A name that both
%% define outside the block is a clash: clauses written twice answer twice, a
%% C function written twice does not compile, and Python takes the last
%% definition, for the user's own calls too.
wp_embed_read(python, Old, Block, Src, Why, Line) :- !,
    wp_py_read(Old, Block, Src, Result),
    (   Result = read(Names, Line0)
    ->  Line = Line0,
        ( Names == '' -> Why = '' ; wp_clash_said(Names, Why) )
    ;   Result = unread(Said), Line = 0,
        format(atom(Why), 'python3 does not read the file: ~w', [Said])
    ).
wp_embed_read(T, Old, Block, Src, Why, 0) :-
    wp_code_names(T, Old, Block, OldNames),
    wp_code_names(T, Src, Block, NewNames),
    findall(A, ( member(N, NewNames), memberchk(N, OldNames),
                 format(atom(A), '~w', [N]) ), Ns0),
    sort(Ns0, Ns),
    (   Ns == [] -> Why = ''
    ;   atomic_list_concat(Ns, ', ', Names), wp_clash_said(Names, Why)
    ).

wp_clash_said(Names, Why) :-
    atom_concat('the file defines names of the block itself: ', Names, Why).

%% wp_py_read(+Old, +Block, +Src, -Result): read(Names, Line), or unread(Why)
%% for a text that is no Python. Python reads it, as it alone knows each name
%% of the top level (an import in a `try', a loop's variable, and no line of a
%% docstring). The same definition twice is no clash, nor is a helper of the
%% writer in another block, which can be an older version's. Line is the first
%% one after the user's last definition with a call (a main guard, a `try'
%% about main()) or a use of the block's own name: what stands below it does
%% not exist yet when it runs.
wp_py_read(Old, Block, Src, Result) :-
    c_temp_dir(bugyguard_names, Dir),
    wp_py_script(Script),
    findall(Q, ( member(N-Text, ['names.py'-Script, old-Old, new-Src]),
                 wp_file(Dir, N, File), wp_write_atom(File, Text),
                 codegen_shell_quote(File, Q) ), Qs),
    atomic_list_concat(Qs, ' ', Files),
    codegen_shell_quote(Block, QBlock),
    format(atom(Cmd), 'python3 -I -B ~w ~w 2>/dev/null', [Files, QBlock]),
    catch(proc_run(Cmd, 30000, Codes, Exit), _, ( Codes = [], Exit = 127 )),
    c_clean_dir(Dir),
    atom_codes(Out, Codes),
    atomic_list_concat([L1|Ls], '\n', Out),
    (   Exit == 0, Ls = [L2|_], atom_number(L2, Line)
    ->  Result = read(L1, Line)
    ;   L1 == '' -> Result = unread('it did not run')
    ;   Result = unread(L1)
    ).

wp_py_script(Script) :-
    atomic_list_concat([
'import ast, os, sys',
'DEF = (ast.FunctionDef, ast.AsyncFunctionDef, ast.ClassDef)',
'OWN_SCOPE = (ast.Lambda, ast.ListComp, ast.SetComp, ast.DictComp, ast.GeneratorExp)',
'def bound(top):',
'    pairs, todo = set(), [(top, "")]',
'    while todo:',
'        n, module = todo.pop()',
'        if isinstance(n, DEF):',
'            pairs.add((n.name, ast.dump(n)))',
'        elif isinstance(n, ast.alias):',
'            pairs.add(((n.asname or n.name).split(".")[0], module + ast.dump(n)))',
'        elif not isinstance(n, OWN_SCOPE):',
'            if isinstance(n, ast.Name) and isinstance(n.ctx, ast.Store):',
'                pairs.add((n.id, ast.dump(top)))',
'            if isinstance(n, ast.ImportFrom):',
'                module = "%d %s " % (n.level, n.module)',
'            todo.extend((m, module) for m in ast.iter_child_nodes(n))',
'    return pairs',
'def runs(n):',
'    return not isinstance(n, DEF) and any(',
'        isinstance(m, ast.Call) or isinstance(m, ast.Name) and m.id in src for m in ast.walk(n))',
'text = open(sys.argv[1], "rb").read()',
'try:',
'    old = ast.parse(text).body',
'except (SyntaxError, ValueError, RecursionError) as e:',
'    print(getattr(e, "msg", e), "at line", getattr(e, "lineno", "?"))',
'    sys.exit(1)',
'begin, block, now = b"# bugyguard:begin ", {}, b""',
'for i, line in enumerate(text.splitlines(), 1):',
'    if line.startswith(begin):',
'        now = line.rstrip()',
'    block[i] = now',
'    if line.startswith(b"# bugyguard:end "):',
'        now = b""',
'src = {}',
'for n in ast.parse(open(sys.argv[2], "rb").read()).body:',
'    for name, made in bound(n):',
'        src.setdefault(name, set()).add(made)',
'clash, line = set(), 0',
'for n in old:',
'    at = block.get(n.lineno, b"")',
'    if at == begin + os.fsencode(sys.argv[3]):',
'        continue',
'    for name, made in bound(n):',
'        helper = name.startswith("_") or name in ("ProgramError", "math")',
'        if name in src and made not in src[name] and not (at and helper):',
'            clash.add(name)',
'    if isinstance(n, DEF) and not at:',
'        line = 0',
'    elif not line and runs(n):',
'        line = n.lineno',
'# the comment right above that line stays with it, but not the head of a script',
'lines = text.splitlines()',
'while line > 1 and lines[line - 2].startswith(b"#") and not lines[line - 2].startswith((b"#!", b"# bugyguard:")) and not (line < 4 and b"coding" in lines[line - 2]):',
'    line -= 1',
'print(", ".join(sorted(clash)))',
'print(line)',
''], '\n', Script).

%% The names a text defines at its top level (a predicate as Name/Arity). The
%% lines of the block Block are passed by, as they are replaced, and so are
%% the helpers of the writer, which stand once in a C or Cocolog file, and a
%% comment that begins at a line's first place (an old version, kept there).
wp_code_names(T, Text, Block, Names) :-
    atomic_list_concat(Lines, '\n', Text),
    wp_embed_marker(T, begin, Block, Begin),
    wp_code_names(Lines, T, Begin, out, Names).

wp_code_names([], _, _, _, []).
wp_code_names([L0|Ls], T, Begin, S, Ns) :-
    wp_code_line(L0, L),
    (   wp_marker_kind(T, L, begin)
    ->  ( L == Begin -> S1 = own ; S1 = out ),
        wp_code_names(Ls, T, Begin, S1, Ns)
    ;   wp_marker_kind(T, L, end)
    ->  wp_code_names(Ls, T, Begin, out, Ns)
    ;   S == own
    ->  wp_code_names(Ls, T, Begin, S, Ns)
    ;   ( S == comment -> true ; sub_atom(L, 0, _, _, '/*') ),
        ( sub_atom(L, _, _, _, '*/') -> S == comment, S1 = out ; S1 = comment )
    ->  wp_code_names(Ls, T, Begin, S1, Ns)
    ;   wp_code_rest(Ls, Rest, Ls1),
        findall(N, ( wp_defines(T, L, Rest, N), \+ wp_writer_helper(T, N) ), Ns0),
        append(Ns0, Ns1, Ns),
        wp_code_names(Ls1, T, Begin, S, Ns1)
    ).

wp_marker_kind(T, L, Which) :-
    wp_embed_marker(T, Which, '', M0),
    ( atom_concat(M, ' */', M0) -> true ; M = M0 ),
    sub_atom(L, 0, _, _, M).

wp_writer_helper(cocolog, N/_) :- sub_atom(N, _, 2, 0, '__').
wp_writer_helper(c, N) :- sub_atom(N, 0, 3, _, 'PG_').
wp_writer_helper(cicilang, N) :- wp_writer_helper(c, N).

wp_code_line(L0, L) :- ( atom_concat(L1, '\r', L0) -> L = L1 ; L = L0 ).

%% The lines that go on with the statement above them, without the empty ones.
wp_code_rest([L0|Ls], Rest, Ls1) :-
    wp_code_line(L0, L),
    (   L == '' -> wp_code_rest(Ls, Rest, Ls1)
    ;   sub_atom(L, 0, 1, _, C), memberchk(C, [' ', '\t', ')', ']', '}'])
    ->  Rest = [L|Rest1], wp_code_rest(Ls, Rest1, Ls1)
    ), !.
wp_code_rest(Ls, [], Ls).

%% wp_defines(+Target, +Line, +Rest, -Name): the name that the statement of
%% the line defines.
wp_defines(cocolog, L, Rest, N/A) :-
    atom_codes(L, [C|_]), ( C >= 0'a, C =< 0'z ; C =:= 0'' ), !,
    atomic_list_concat([L|Rest], '\n', Text),
    (   catch(term_to_atom(Term, Text), _, fail) -> true
    ;   %% a body with an operator of the file's own: the head alone
        member(Neck, [(:-), (-->)]), sub_atom(Text, B, _, _, Neck),
        sub_atom(Text, 0, B, _, Head),
        catch(term_to_atom(Term0, Head), _, fail), Term =.. [Neck, Term0, true]
    ), !,
    ( Term = (H0 :- _) -> Extra = 0 ; Term = (H0 --> _) -> Extra = 2 ; H0 = Term, Extra = 0 ),
    strip_module(H0, _, H), callable(H), functor(H, N, A0), A is A0 + Extra.
wp_defines(c, L, Rest, N) :-
    %% `TYPE NAME(...)'; with a `;' and no body it is a prototype
    atomic_list_concat([L|Rest], ' ', Text),
    atom_codes(Text, Cs), Cs = [C|_], wp_ident_codes([C], [C]),
    ( memberchk(0';, Cs) -> memberchk(0'{, Cs) ; true ),
    append(Before, [0'(|_], Cs), !,
    reverse(Before, Back0), wp_skip_spaces(Back0, Back),
    wp_ident_codes(Back, Ns0), Ns0 \== [], append(Ns0, [_|_], Back),
    reverse(Ns0, Ns), atom_codes(N, Ns).
wp_defines(cicilang, L, Rest, N) :- wp_defines(c, L, Rest, N).

wp_skip_spaces([0' |Cs], Cs1) :- !, wp_skip_spaces(Cs, Cs1).
wp_skip_spaces(Cs, Cs).

wp_ident_codes([C|Cs], [C|Ns]) :-
    ( C >= 0'a, C =< 0'z ; C >= 0'A, C =< 0'Z ; C >= 0'0, C =< 0'9 ; C =:= 0'_ ), !,
    wp_ident_codes(Cs, Ns).
wp_ident_codes(_, []).

%% A marker counts only where it is a whole line: '# bugyguard:begin gcd'
%% is no marker in '# bugyguard:begin gcd_list'.
wp_marker_line(Text, Marker, Pos, Len) :-
    sub_atom(Text, Pos, Len, After, Marker),
    (   Pos =:= 0 -> true
    ;   P1 is Pos - 1, sub_atom(Text, P1, 1, _, '\n')
    ),
    (   After =:= 0 -> true
    ;   E is Pos + Len, sub_atom(Text, E, 1, _, C), memberchk(C, ['\n', '\r'])
    ), !.

%% wp_block_at(+Target, +Text, +Name, -Prefix, -Body, -Tail): the block Name
%% of a text, and what stands around its two marker lines.
wp_block_at(T, Text, Name, Prefix, Body, Tail) :-
    wp_embed_marker(T, begin, Name, Begin),
    wp_marker_line(Text, Begin, BPos, BLen),
    BEnd is BPos + BLen,
    sub_atom(Text, BEnd, _, 0, Rest),
    wp_embed_marker(T, end, Name, End),
    wp_marker_line(Rest, End, EPos, ELen),
    sub_atom(Text, 0, BPos, _, Prefix),
    sub_atom(Rest, 0, EPos, _, Body),
    TStart is EPos + ELen,
    sub_atom(Rest, TStart, _, 0, Tail).

wp_embed_source(T, Name, Src, OldCodes, Out, FileName, NewCodes,
                ApplyStatus, DiffPath, Detail) :-
    atom_codes(OldAtom, OldCodes),
    wp_embed_marker(T, begin, Name, Begin),
    wp_embed_block(T, Name, Src, BlockAtom),
    wp_embed_read(T, OldAtom, Name, Src, Why, Line),
    (   Why \== ''
    ->  NewCodes = OldCodes, ApplyStatus = conflict, DiffPath = '',
        Detail = Why
    ;   wp_marker_line(OldAtom, Begin, _, _)
    ->  (   wp_block_at(T, OldAtom, Name, Prefix, _, Tail)
        ->  (   wp_block_before(Line, Prefix, BlockAtom, New0)
            ->  % earlier versions put each block at the end
                ( atom_concat('\n', Tail1, Tail) -> true ; Tail1 = Tail ),
                atom_concat(New0, Tail1, NewAtom)
            ;   atomic_list_concat([Prefix, BlockAtom, Tail], NewAtom)
            ),
            atom_codes(NewAtom, NewCodes),
            (   NewCodes == OldCodes
            ->  ApplyStatus = same, DiffPath = ''
            ;   ApplyStatus = embedded_updated,
                wp_write_diff(Out, FileName, OldCodes, NewCodes, DiffPath)
            ),
            Detail = ''
        ;   NewCodes = OldCodes,
            ApplyStatus = conflict,
            DiffPath = '',
            Detail = 'unterminated bugyguard block'
        )
    ;   (   OldCodes == []
        ->  atom_concat(BlockAtom, '\n', NewAtom)
        ;   wp_block_before(Line, OldAtom, BlockAtom, NewAtom)
        ->  true
        ;   wp_ensure_newline_atom(OldAtom, OldN),
            atomic_list_concat([OldN, '\n', BlockAtom, '\n'], NewAtom)
        ),
        atom_codes(NewAtom, NewCodes),
        ApplyStatus = embedded,
        wp_write_diff(Out, FileName, OldCodes, NewCodes, DiffPath),
        Detail = ''
    ).

%% wp_block_before(+Line, +Text, +Block, -New): the block before a line of the
%% text. It fails for no line (0), and where the text ends above that line.
wp_block_before(Line, Text, Block, New) :-
    Line > 0, Before is Line - 1,
    atom_codes(Text, Codes),
    wp_first_lines(Before, Codes, PreCodes, PostCodes), PostCodes \== [],
    atom_codes(Pre, PreCodes), atom_codes(Post, PostCodes),
    atomic_list_concat([Pre, Block, '\n\n\n', Post], New).

%% The first N lines of a text, and the rest.
wp_first_lines(0, Codes, [], Codes) :- !.
wp_first_lines(N, Codes, Lines, Rest) :-
    append(Line, [0'\n|Codes1], Codes), !,
    N1 is N - 1,
    wp_first_lines(N1, Codes1, Lines1, Rest),
    append(Line, [0'\n|Lines1], Lines).

wp_write_diff('', _, _, _, '') :- !.
wp_write_diff(Out, FileName, OldCodes, NewCodes, DiffPath) :-
    wp_ensure_dir_out(Out, patches, PatchesDir),
    wp_file(PatchesDir, FileName, File),
    atom_concat(File, '.diff', DiffFile),
    wp_ensure_parent_dir(DiffFile),
    atom_concat('old/', FileName, OldLabel),
    atom_concat('new/', FileName, NewLabel),
    (   catch(wp_unified_diff(OldCodes, NewCodes, OldLabel, NewLabel, Codes), _, fail)
    ->  write_file_from_codes(DiffFile, Codes), DiffPath = DiffFile
    ;   DiffPath = ''
    ).

wp_written_rows(Rows, WrittenRows) :-
    findall(json([file-F, language-T, path-P]),
            ( member(Row, Rows),
              wp_json_get(Row, written, '', P), P \== '',
              wp_json_get(Row, status, '', St),
              memberchk(St, [written, same, replaced, embedded, embedded_updated]),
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
wp_save_exec_regressions('', _, _, _, _, _, _, _, _, _, []) :- !.
wp_save_exec_regressions(Out, Program, Calls, Refs, SourceRows,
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
              wp_python_target(SourceRows, W, Path, Module, Dirs),
              program_python_name(Program, F, PyF),
              maplist(wp_value_json, Args, ArgJs),
              wp_outcome_json(Outcome, OutcomeJ),
              Row = json([target-python, id-Id, function-PyF, args-ArgJs,
                          target_path-Path, module-Module,
                          import_from-Dirs, expected-OutcomeJ])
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
              % where wp_run_test_cmd ran it, by its whole path
              ( WriteDir == '' -> Dir0 = Out ; Dir0 = WriteDir ),
              absolute_file_name(Dir0, Dir),
              codegen_shell_quote(Dir, QDir),
              % no `set -e': the run's shell had none, and the command's own
              % exit status is the script's
              format(atom(Script3),
                     '#!/bin/sh\ncd ~w || exit\n~w\n', [QDir, TestCmd]),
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
    atomic_list_concat(Parts, ' ', W),
    append(_, [call, IdA|_], Parts), !,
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

%% The file that gave the wrong outcome, and how its project imports it.
wp_python_target(SourceRows, W, Path, Module, Dirs) :-
    member(Row, SourceRows),
    wp_json_get(Row, target, none, python),
    ( sub_atom(W, 0, _, _, 'workspace ') -> Key = written ; Key = path ),
    wp_row_place(Row, Key, Path, Root), !,
    wp_python_place(Path, Root, Module, Dirs).

%% An IR value as JSON: true and false are atoms, a string is no atom.
wp_value_json(V, @(V)) :- ( V == true ; V == false ), !.
wp_value_json(none, @(null)) :- !.
wp_value_json(L, Js) :- is_list(L), !, maplist(wp_value_json, L, Js).
wp_value_json(V, V).

wp_outcome_json(value(V), json([kind-value, value-J])) :- !, wp_value_json(V, J).
wp_outcome_json(raised(K), json([kind-raised, error-K])) :- !.
wp_outcome_json(O, json([kind-other, text-Text])) :-
    format(atom(Text), '~q', [O]).

%% It reads the failing file as its project does (wp_python_place/4), and
%% leaves no compiled copy of a file that the user is about to change.
wp_python_regression_script(Script) :-
    format(atom(Script),
'#!/usr/bin/env python3\nimport importlib.machinery\nimport importlib.util\nimport json\nimport os\nimport sys\n\nsys.dont_write_bytecode = True\nhere = os.path.dirname(os.path.abspath(__file__))\ndata = json.load(open(os.path.join(here, "regressions.json"), encoding="utf-8"))\nloaded = {}\n\ndef load(case):\n    path = case["target_path"]\n    if path not in loaded:\n        sys.path[:0] = case["import_from"]\n        loader = importlib.machinery.SourceFileLoader(case["module"], path)\n        spec = importlib.util.spec_from_file_location(case["module"], path, loader=loader)\n        mod = importlib.util.module_from_spec(spec)\n        sys.modules.setdefault(spec.name, mod)\n        spec.loader.exec_module(mod)\n        loaded[path] = mod\n    return loaded[path]\n\nfailed = 0\nfor case in data.get("calls", []):\n    fn = getattr(load(case), case["function"])\n    try:\n        got = {"kind": "value", "value": fn(*case["args"])}\n    except Exception as e:\n        got = {"kind": "raised", "error": getattr(e, "kind", type(e).__name__)}\n    expected = case["expected"]\n    if got != expected:\n        failed += 1\n        print("FAIL", case["function"], case["args"], "want", expected, "got", got)\n    else:\n        print("ok  ", case["function"], case["args"])\nsys.exit(1 if failed else 0)\n', []).

wp_save_wrongs(Out, Wrongs, Saved) :-
    (   Out == ''
    ->  Saved = []
    ;   Wrongs == []
    ->  Saved = []
    ;   wp_ensure_dir_out(Out, 'counterexamples', _),
        wp_save_wrong_list(Out, Wrongs, 1, Saved)
    ).

wp_save_wrong_list(_, [], _, []).
wp_save_wrong_list(Out, [W|Ws], I, Saved) :-
    format(atom(Name), 'counterexamples/exec-~w.json', [I]),
    (   catch(wp_write_json_file(Out, Name, json([stage-execution, wrong-W])), _, fail)
    ->  Saved = [Name|Rels]
    ;   Saved = Rels
    ),
    I1 is I + 1,
    wp_save_wrong_list(Out, Ws, I1, Rels).

%% ---- fact evidence and statuses ---------------------------------------
%%
%% Evidence levels are explicit: model claims start proposed; checks against
%% supplied examples make them consistent; compiled targets that match the IR
%% are target_equivalent; only configured external tests can be
%% externally_verified, and only a separate semantic review can be
%% adversarially_reviewed. Closure review checks these claims, not semantics.

wp_evidence_planned(Program, Sheets, CheckErrs, MismatchAtoms,
                    WorkspaceRows, TestJson, TestStatus, Prov, EvidenceJson) :-
    findall(json([function-F, status-St, provenance-Prov,
                  evidence-supplied_examples, check-ir_example_agreement,
                  independent- @(false)]),
            ( member(sheet(F, _, _, _, _, Exs, _), Sheets),
              wp_definition_status(Program, F, Exs, St)
            ),
            DefRows),
    findall(json([claim-Claim, status-St, provenance-Prov,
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
    findall(json([target-T, status-St, provenance-Prov,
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
    EvidenceJson = json([provenance-Prov, independent- @(false),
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
    ;   TestStatus == skipped
    ->  Status = skipped, IndJ = @(true)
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

wp_evidence_failed(Faults, TestJson, TestStatus, Prov,
                           json([provenance-Prov, independent- @(false),
                                 definitions-[], facts-[],
                                 target_equivalence-[],
                                 external_tests-ExternalJson,
                                 semantic_review-json([status-not_run,
                                     independent- @(false)]),
                                 rejected_errors-Faults,
                                 counts-Counts])) :-
    wp_external_test_evidence(TestJson, TestStatus, ExternalJson),
    wp_json_get(ExternalJson, status, not_configured, ExtStatus),
    ( ExtStatus == externally_verified -> NVerified = 1 ; NVerified = 0 ),
    length(Faults, NF),
    ( ExtStatus == rejected -> N is NF + 1 ; N = NF ),
    Counts = json([proposed-0, consistent-0, target_equivalent-0,
                   externally_verified-NVerified, adversarially_reviewed-0,
                   rejected-N]).

%% ---- workspace verification -------------------------------------------
%%
%% When write_dir is given, the actual files in the workspace, as the test
%% command left them, are run on every case via the compiler drivers (not
%% the IR's temporary re-writing), and compared with the reference outcomes.

wp_verify_workspace('', _, _, _, _, _, _, [], true, []) :- !.
wp_verify_workspace(_, Targets, Program, Calls, Refs, SourceRows,
                    Out, Rows, Pass, Wrongs) :-
    findall(Row-WrongT,
            ( member(T, Targets),
              (   wp_verify_workspace_target(T, Program, Calls, Refs,
                                             SourceRows, Row0, WrongT0)
              ->  Row = Row0, WrongT = WrongT0
              ;   Row = json([target-T, pass- @(false), cases_right-0,
                              cases_total-0, file-'',
                              detail-'the workspace file was not verified']),
                  WrongT = []
              )
            ),
            RW),
    findall(R, ( member(R-_, RW), R = R ), Rows0),
    findall(W, ( member(_-Ws, RW), member(W, Ws) ), Wrongs),
    Rows = Rows0,
    findall(1, ( member(R, Rows0), wp_json_get(R, pass, @(false), @(true)) ), Ps),
    length(Ps, NP), length(Targets, NT),
    % every target asked for, not only the ones that gave a row
    ( NP =:= NT -> Pass = true ; Pass = false ),
    (   Out == '' -> true
    ;   wp_bool_json(Pass, PassJ),
        wp_artifact(Out, 'workspace_verification.json',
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
        wp_row_place(Row, written, Path, Root),
        wp_json_get(Row, ok, no, Ok0), Ok0 == @(true),
        wp_json_get(Row, status, '', Status0),
        memberchk(Status0, [written, same, replaced, embedded, embedded_updated])
    ->  wp_verify_written_file(T, Path, Root, Program, Calls, Refs,
                               File, Right, Total, Detail, Wrongs, Pass)
    ;   Right = 0, Total = 0, File = '', Detail = 'no written file',
        Wrongs = [], Pass = false
    ),
    (   Pass == true -> PassJ = @(true) ; PassJ = @(false) ).

%% The place of a target's file, in the workspace (Key `written') or among
%% the artifacts (`path'): its absolute path, and the directory that its
%% relative name starts from.
wp_row_place(Row, Key, Path, Root) :-
    wp_json_get(Row, Key, '', Path0),
    atom(Path0), Path0 \== '',
    wp_json_get(Row, file, '', File),
    absolute_file_name(Path0, Path),
    atom_concat(Root0, File, Path),
    ( Root0 == '/' -> Root = '/' ; atom_concat(Root, '/', Root0) ).

%% wp_verify_written_file/11: a file that stands for itself, no workspace
%% around it (an artifact of a run).
wp_verify_written_file(T, Written, Program, Calls, Refs, File, Right, Total,
                       Detail, Wrongs, Pass) :-
    absolute_file_name(Written, Path),
    file_directory_name(Path, Root),
    wp_verify_written_file(T, Path, Root, Program, Calls, Refs, File, Right,
                           Total, Detail, Wrongs, Pass).

%% wp_verify_written_file/12: Path is run WHERE IT STANDS, its imports and
%% includes found beside it and from Root, the workspace; only the driver
%% has a directory of its own. A C file is a project's: clang's own default
%% dialect, as its POSIX names are hidden from -std=c17.
wp_verify_written_file(T, Path, Root, Program, Calls, Refs, File, Right,
                       Total, Detail, Wrongs, Pass) :-
    length(Calls, Total),
    wp_file_base(Path, File),
    file_directory_name(Path, PathDir),
    codegen_shell_quote(PathDir, QPathDir),
    codegen_shell_quote(Root, QRoot),
    c_temp_dir(bugyguard_verify, Dir),
    codegen_shell_quote(Dir, QDir),                     % TMPDIR may hold a blank
    (   T == python
    ->  wp_python_driver(Program, Path, Root, Calls, Driver),
        wp_file(Dir, 'driver.py', DriverFile),
        wp_write_atom(DriverFile, Driver),
        % not -I: what PYTHONPATH and the user's own packages give is there
        % for the test command, so it is for this run
        format(atom(Cmd), 'cd ~w && python3 -B driver.py', [QDir])
    ;   T == c
    ->  program_c_driver(Program, File, Calls, Driver),
        wp_file(Dir, 'bugyguard_cases_.c', DriverFile),
        wp_write_atom(DriverFile, Driver),
        % the file may use what other files of its project define: only what
        % the cases reach is linked
        (   os_is(darwin)
        ->  Link = '-Wl,-dead_strip -Wl,-undefined,dynamic_lookup'
        ;   Link = '-ffunction-sections -fdata-sections -Wl,--gc-sections'
        ),
        format(atom(Cmd),
               'cd ~w && clang -std=gnu17 -O2 -ffp-contract=off ~w -iquote ~w -iquote ~w -o driver bugyguard_cases_.c -lm && ./driver',
               [QDir, Link, QPathDir, QRoot])
    ;   T == cicilang
    ->  program_cicilang_driver(Program, File, Calls, Driver),
        wp_file(Dir, 'bugyguard_cases_.c', DriverFile),
        wp_write_atom(DriverFile, Driver),
        cicilang_binary([], Bin),
        codegen_shell_quote(Bin, QBin),
        cicilang_ccllib_flags([], CcllibFlags),
        once(cicilang_cocolog_prefix(CocologPrefix)),
        format(atom(Cmd),
               'cd ~w && ~w~w -std=c17 -O2 ~w-iquote ~w -iquote ~w -o driver bugyguard_cases_.c -lm && ./driver',
               [QDir, CocologPrefix, QBin, CcllibFlags, QPathDir, QRoot])
    ;   T == cocolog
    ->  program_cocolog_driver(Program, Path, Calls, Driver),
        wp_file(Dir, 'driver.pl', DriverFile),
        wp_write_atom(DriverFile, Driver),
        current_prolog_flag(executable, Exe),
        codegen_shell_quote(Exe, QExe),
        format(atom(Cmd), 'cd ~w && ~w -s driver.pl', [QDir, QExe])
    ;   Cmd = 'echo no check is written for this target; exit 1'
    ),
    ( T == cicilang -> RunMs = 600000 ; RunMs = 120000 ),
    % what the file does as it is loaded sees no key of the tool, and no input:
    % one that asks for it would wait for the user
    codegen_env_prefix('', Env), codegen_shell_quote(Cmd, QCmd),
    format(atom(Full), '{ ~wsh -c ~w ; } 2>~w/stderr.txt </dev/null', [Env, QCmd, QDir]),
    catch(proc_run(Full, RunMs, OutCodes, Exit), E,
          ( OutCodes = [], Exit = error(E) )),
    % what the compiler and the file said goes to the terminal, and its end
    % into the row of a file that did not run
    wp_file(Dir, 'stderr.txt', ErrFile),
    ( catch(read_file_to_codes(ErrFile, ErrCodes), _, fail) -> true ; ErrCodes = [] ),
    format(user_error, "~s", [ErrCodes]),
    (   Exit == 0
    ->  catch(pgr_outcomes(OutCodes, Calls, Pairs), _, fail),
        (   nonvar(Pairs)
        ->  wp_compare_outcomes(Refs, Pairs, T, Right, Total, Wrongs),
            (   Pairs \== [], \+ ( member(_-O, Pairs), O \== missing )
            ->  Detail = 'the file ended the process before the cases ran'
            ;   Detail = ''
            )
        ;   Right = 0, Wrongs = [], Detail = 'driver output not readable'
        )
    ;   Right = 0, Wrongs = [],
        append(OutCodes, ErrCodes, SaidCodes),
        wp_tail_codes(SaidCodes, 600, Said),
        format(atom(Detail), 'workspace run exit ~w: ~s', [Exit, Said])
    ),
    ( Right =:= Total, Total > 0 -> Pass = true
    ; Pass = false
    ),
    c_clean_dir(Dir).

%% The Python driver for a file of a project: what the driver itself needs
%% is imported first, then the project's places are searched before the
%% standard library's, as Python does for a program that stands there. (A
%% types.py beside the file is the project's, and not the driver's.) No
%% compiled file of the project is read: Python takes one for the file's own
%% where the two texts have one length and were written in one second.
wp_python_driver(Program, Path, Root, Calls, Driver) :-
    Program = program(_, Defs),
    wp_python_place(Path, Root, Module, Dirs),
    program_python_driver(program(Module, Defs), Path, Calls, Driver0),
    maplist(pgp_pystr, Dirs, QDirs),
    atomic_list_concat(QDirs, ', ', Places),
    format(atom(Driver),
           'import importlib.machinery~nimport importlib.util~nimport os~nimport sys~nsys.path[:0] = [~w]~nsys.pycache_prefix = os.getcwd()~n~w',
           [Places, Driver0]).

%% wp_python_place(+Path, +Root, -Module, -Dirs): how the file's own project
%% imports it. A directory that holds __init__.py is a package, and a
%% package's parent is the place to import it from: Dirs are the directories
%% that are none, from the file's own up to the first at Root or above it,
%% and Module is the dotted name from that last one, so `import beside',
%% `from pkg.beside import x' and `from .beside import x' all read.
wp_python_place(Path, Root, Module, Dirs) :-
    file_directory_name(Path, Dir),
    wp_python_dirs(Dir, Root, Dirs),
    last(Dirs, Top),
    ( Top == '/' -> Prefix = '/' ; atom_concat(Top, '/', Prefix) ),
    atom_concat(Prefix, Rel, Path),
    ( atom_concat(Stem, '.py', Rel) -> true ; Stem = Rel ),
    atomic_list_concat(Parts, '/', Stem),
    atomic_list_concat(Parts, '.', Module).

wp_python_dirs(Dir, Root, Dirs) :-
    wp_file(Dir, '__init__.py', Init),
    file_directory_name(Dir, Up),
    (   Up == Dir
    ->  Dirs = [Dir]
    ;   exists_file(Init)
    ->  wp_python_dirs(Up, Root, Dirs)
    ;   atom_concat(Root, '/', Below), sub_atom(Dir, 0, _, _, Below)
    ->  Dirs = [Dir|Dirs1],
        wp_python_dirs(Up, Root, Dirs1)
    ;   Dirs = [Dir]
    ).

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
        format(atom(OutBase), '/tmp/bugyguard-bundle-~d', [Ti]),
        wp_fresh_dir(OutBase, 0, Out)
    ;   Out = Out0
    ),
    wp_opt(Options, write_dir, '', WriteDir),
    wp_run_dirs(Out, WriteDir),
    % the bundle of a repository task runs in the directory of its task, which
    % has done this before it took the directory
    (   memberchk(in_task(true), Options) -> true
    ;   wp_out_is_free(Out, [], '', []), wp_keep_backups(Out), wp_forget_closures(Out)
    ),
    wp_forget_last_bundle(Out),
    wp_opt(Options, test_cmd, '', TestCmd0),
    wp_test_cmd(TestCmd0, TestCmd),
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
    wp_bundle_input_tasks(BundleJson, Tasks, InputError0),
    (   InputError0 == '', WriteDir \== ''
    ->  wp_bundle_file_taken(Tasks, Options, InputError)
    ;   InputError = InputError0
    ),
    length(Tasks, Requested),
    (   InputError \== ''
    ->  TasksRun = false,
        TaskRows = [],
        OutDirs = [],
        TasksError = InputError
    ;   wp_bundle_run_tasks(Tasks, 1, Options, Out,
                            TasksRun, TaskRows, OutDirs, TasksError)
    ),
    findall(x, ( member(TaskRow, TaskRows),
                 wp_json_get(TaskRow, pass, @(false), @(true)) ), PassedRows),
    length(PassedRows, Completed),
    wp_bundle_collect_snapshots(OutDirs, Snapshots),
    wp_bundle_sum_usage(TaskRows, Tokens),
    wp_bundle_applied_rows(TaskRows, AppliedRows),
    wp_bundle_same_rows(OutDirs, SameRows0),
    wp_same_standing(WriteDir, SameRows0, SameRows),     % the test may change them
    (   TasksRun == true
    ->  wp_run_test_cmd(TestCmd, TestTimeout, WriteDir, Out,
                        TestJson, TestPass, TestWrongs),
        wp_test_status(TestJson, _, TestsOk),
        ( wp_test_refutes(TestJson) -> wp_bundle_cache_forget(OutDirs) ; true ),
        wp_save_wrongs(Out, TestWrongs, _SavedTestWrongs)
    ;   TestPass = false,
        TestsOk = false,
        wp_test_skipped(TestCmd, TestTimeout, WriteDir, Out, TestJson)
    ),
    % each task verified its files before this command ran, those that were
    % there already too: one that it changed or took away is not what was
    % verified
    (   TasksRun == true, TestsOk == true, TestCmd \== ''
    ->  append(SameRows, AppliedRows, VerifiedRows),
        findall(F, ( member(VR, VerifiedRows), wp_json_get(VR, file, '', F) ), Fs0), sort(Fs0, Fs),
        wp_git_changed_files(Fs, VerifiedRows, Since)
    ;   Since = []
    ),
    (   Since \== []
    ->  BasePass = false, atomic_list_concat(Since, ', ', SinceText),
        format(atom(SinceError), 'a file was changed while the tests ran, after it was verified: ~w', [SinceText])
    ;   SinceError = '',
        ( TasksRun == true, TestsOk == true -> BasePass = true ; BasePass = false )
    ),
    wp_deliver(WriteDir, GitBefore, CommitMsg, BasePass, AppliedRows, SameRows,
               Snapshots, Rollback, Out, GitJson, GitCommitted, AllPass,
               RollbackRows, RolledBack),
    (   BasePass == true, AllPass == false
    ->  wp_json_get(GitJson, error, '', Error)
    ;   SinceError \== '' -> Error = SinceError
    ;   TasksRun == true -> wp_json_get(TestJson, error, '', Error)     % its log
    ;   Error = TasksError
    ),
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
    Facts = bundle_facts(BundleName, Requested, Completed, TasksRunJ, TaskRows,
                         TestPassJ, TestJson, BundleLimitsJson, Rollback,
                         GitJson, GitCommittedJ, WriteDir, OutDirs, Tokens, TotalSec),
    Verdict = verdict(AllPass, Error, RollbackRows, RolledBack),
    % as in a single run: while nothing is committed a bundle without its
    % evidence is no pass, and is taken back. The task of a repository asks for
    % it after a commit too, and says what became of the files.
    (   AllPass == true, ( GitCommitted == false ; memberchk(in_task(true), Options) )
    ->  Artifact = wp_artifact
    ;   Artifact = wp_artifact_tried
    ),
    (   memberchk(in_task(true), Options)
    ->  wp_bundle_close(Artifact, Out, Facts, Verdict, QualityJson), EndPass = AllPass
    ;   catch(wp_bundle_close(Artifact, Out, Facts, Verdict, QualityJson), wp_stopped(Lost), true),
        (   var(Lost)
        ->  EndPass = AllPass
        ;   EndPass = false,
            (   Rollback == true
            ->  wp_settled_snapshots(Snapshots, Settled),
                wp_rollback_workspace(Settled, Out, LostRows, LostBack)
            ;   LostRows = [], LostBack = false
            ),
            wp_bundle_close(wp_artifact_tried, Out, Facts,
                            verdict(false, Lost, LostRows, LostBack), QualityJson)
        )
    ),
    ( Out == '' -> OutS = '' ; OutS = Out ),
    wp_bundle_history_append(Options, BundleName, QualityJson, Tokens,
                             TotalSec, Out),
    Report = wp_report(EndPass, QualityJson, Tokens, bundle, TotalSec, OutS).

%% wp_bundle_close(:Artifact, +Out, +Facts, +Verdict, -QualityJson): the patch
%% and the reports of a bundle that ends with this verdict.
wp_bundle_close(Artifact, Out,
                bundle_facts(BundleName, Requested, Completed, TasksRunJ, TaskRows,
                             TestPassJ, TestJson, BundleLimitsJson, Rollback,
                             GitJson, GitCommittedJ, WriteDir, OutDirs, Tokens, TotalSec),
                verdict(Pass, Error, RollbackRows, RolledBack), QualityJson) :-
    wp_bundle_patch(Artifact, Out, WriteDir, OutDirs, BundlePatchJson),
    wp_bool_json(Pass, PassJ),
    wp_bool_json(Rollback, RollbackJ),
    wp_bool_json(RolledBack, RolledBackJ),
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
                       error-Error, artifacts-ArtifactsJson]),
    call(Artifact, Out, 'git.json', GitJson),
    call(Artifact, Out, 'tests.json', TestJson),
    call(Artifact, Out, 'rollback.json',
         json([requested-RollbackJ, rolled_back-RolledBackJ,
               rows-RollbackRows])),
    wp_artifacts_there(Out, [tasks-'tasks/', tests-'tests.json', tests_log-'tests.log',
                             counterexamples-'counterexamples/', rollback-'rollback.json',
                             git-'git.json', patch-'changes.patch', patch_metadata-'patch.json'],
                       ArtifactsJson),
    call(Artifact, Out, 'report.json', ReportJson).

wp_bundle_applied_rows(TaskRows, Applied) :-
    findall(A,
            ( member(Row, TaskRows),
              wp_json_get(Row, quality, json([]), Q),
              wp_json_get(Q, applied, [], As),
              member(A, As)
            ),
            Applied).

wp_bundle_same_rows(OutDirs, Same) :-
    findall(R, ( member(Dir, OutDirs),
                 wp_file(Dir, 'transformations.json', File),
                 wp_read_json_file(File, J), wp_json_get(J, targets, [], Rows),
                 wp_same_rows(Rows, Rs), member(R, Rs) ), Same).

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
        wp_commit_hash(GitCommitted, GitJ, CommitHash),
        Entry = json([ts-Now, tool-bugyguard, kind-bundle,
                      version-Version, pass-PassJ, source-bundle,
                      cache_status-none, task-BundleName,
                      git_committed-GitCommitted,
                      commit_hash-CommitHash,
                      task_count-TaskCount, tasks_completed-Completed,
                      test_pass-TestPass, rolled_back-RolledBack,
                      % the tasks' own records carry their calls
                      tokens-json([calls-0, prompt_tokens-0,
                                   completion_tokens-0, seconds-0]),
                      tokens_of_tasks-Tokens,
                      seconds-TotalSec, artifacts-Out]),
        wp_history_inside(Options, Entry, Entry1),
        wp_history_put(File, Entry1)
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

%% A task that replaces a file which an earlier task of the bundle writes
%% takes that one's function out: refused before anything runs. Two tasks of
%% one name are one function; `task' is the name of those that have none.
wp_bundle_file_taken(Tasks, Options, Error) :-
    findall(I-writes(Name, Mode, Files),
            ( nth1(I, Tasks, Task),
              wp_bundle_task_files(Task, I, Options, Name, Mode, Files) ),
            Ws),
    (   append(_, [I1-writes(N1, _, Fs1)|Later], Ws),
        member(I2-writes(N2, replaces, Fs2), Later),
        ( N2 \== N1 -> true ; N2 == task ),
        member(F, Fs2), memberchk(F, Fs1)
    ->  format(atom(Error), 'task ~d (~w) would replace ~w, which task ~d (~w) writes: embed it, or give one of them a path', [I2, N2, F, I1, N1])
    ;   Error = ''
    ).

wp_bundle_task_files(Task, I, Options, Name, Mode, Files) :-
    wp_bundle_task_options(Task, I, Options, '', _, Name, TaskOpts, ''),
    (   memberchk(replace(true), TaskOpts), memberchk(embed(false), TaskOpts)
    ->  Mode = replaces
    ;   Mode = keeps
    ),
    memberchk(targets(Targets), TaskOpts),
    catch(wp_target_paths(TaskOpts, Paths), _, fail),
    findall(F, ( member(T, Targets),
                 catch(wp_target_file_for(T, Name, Paths, F), _, fail) ), Files).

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
        ( TaskOut == '' -> OutDirs = [] ; OutDirs = [TaskOut] ),
        Error = TaskError
    ).

wp_bundle_task_run(Task, I, Options, BundleOut,
                   Pass, Row, TaskOut, Error) :-
    wp_file(BundleOut, 'tasks', TasksDir),
    wp_ensure_dir(TasksDir),
    format(atom(Sub), 'task-~d', [I]),
    wp_file(TasksDir, Sub, TaskDir),
    wp_ensure_dir(TaskDir),
    (   catch(( ( memberchk(in_task(true), Options) -> true ; wp_out_is_free(TaskDir, [], '', []) ),
                wp_forget_last_run(TaskDir) ), wp_bad_paths(DirError), true),
        nonvar(DirError)
    ->  % no artifacts of this task: what stands there is an earlier run's, or
        % somebody else's
        TaskOut = '', OptError = DirError
    ;   TaskOut = TaskDir,
        wp_bundle_task_options(Task, I, Options, TaskOut,
                               Prompt, Name, TaskOpts, OptError)
    ),
    (   OptError \== ''
    ->  Pass = false,
        format(atom(Error), 'task ~d: ~w', [I, OptError]),
        Row = json([index-I, prompt-'', name-'', pass- @(false),
                    error-OptError, artifacts-TaskOut,
                    tokens-json([calls-0, prompt_tokens-0,
                                 completion_tokens-0, seconds-0])])
    ;   Parent = json([kind-bundle, artifacts-BundleOut]),
        (   catch(workflow_prompt_run(Prompt, [history_parent(Parent)|TaskOpts], R0), E,
                  ( ( E = wp_bad_paths(Msg) -> true ; format(atom(Msg), 'task raised ~q', [E]) ),
                    R0 = failed(Msg) ))
        ->  true
        ;   R0 = failed('task failed without a result')
        ),
        (   R0 = failed(Msg1)
        ->  R = wp_report(false,
                          json([pass- @(false), faults-[Msg1]]),
                          json([calls-0, prompt_tokens-0,
                                completion_tokens-0, seconds-0]),
                          model, 0, TaskOut)
        ;   R = R0
        ),
        R = wp_report(Pass0, TQ, TU, TSrc, TSec, _),
        Pass = Pass0,
        (   Pass == true -> Error = ''
        ;   wp_task_why(TQ, TaskWhys),
            ( TaskWhys == [] -> TaskWhy = ''
            ; format(atom(TaskWhy), ': ~q', [TaskWhys]) ),
            format(atom(Error), 'task ~d (~w) did not pass~w', [I, Name, TaskWhy])
        ),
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

%% Why a run did not pass: its faults, its test command, what git said of the
%% commit, the files that it has not written, or a target that gave other
%% outcomes or did not run.
wp_task_why(TQ, Whys) :-
    wp_json_get(TQ, faults, [], Faults),
    wp_json_get(TQ, test, json([]), Test),
    wp_json_get(Test, status, '', TestStatus),
    wp_json_get(TQ, git, json([]), Git),
    wp_json_get(Git, status, '', GitStatus),
    wp_json_get(Git, error, '', GitError),
    wp_json_get(TQ, conflicts, [], Conflicts),
    findall(W, ( member(C, Conflicts), wp_json_get(C, file, '', F),
                 wp_json_get(C, detail, '', D),
                 format(atom(W), '~w: ~w', [F, D]) ), Whys0),
    (   Faults \== []
    ->  Whys = Faults
    ;   TestStatus == failed                  % without the file that was in the way, perhaps
    ->  wp_json_get(Test, exit, '', TestExit),
        format(atom(TestWhy), 'the test command ended with exit ~w', [TestExit]),
        append(Whys0, [TestWhy], Whys)
    ;   GitError \== '', memberchk(GitStatus, [commit_failed, committed])
    ->  Whys = [GitError]
    ;   (   Whys0 \== [] -> Whys = Whys0
        ;   findall(W, wp_target_why(TQ, execution, target, '', W), Whys1), Whys1 \== [] -> Whys = Whys1
        ;   wp_json_get(TQ, random_cases, 0, 0), wp_json_get(TQ, random_cases_skipped, 0, NR), NR > 0
        ->  format(atom(NoRandom), 'none of the ~d random cases asked for could be made', [NR]),
            Whys = [NoRandom]
        ;   findall(W, wp_target_why(TQ, workspace_verification, file, ' in the workspace', W), Whys)
        )
    ).

%% The last line of what a target said that did not run, or how many of its
%% cases were right.
wp_target_why(TQ, Key, Name, Where, Why) :-
    wp_json_get(TQ, Key, [], Rows), member(Row, Rows),
    wp_json_get(Row, pass, @(true), @(false)),
    wp_json_get(Row, Name, '', N), wp_json_get(Row, detail, '', Detail),
    atomic_list_concat(Lines0, '\n', Detail),
    findall(L, ( member(L, Lines0), \+ wp_blank(L) ), Lines),
    (   Lines \== [] -> last(Lines, Said)
    ;   wp_json_get(Row, cases_right, 0, Right), wp_json_get(Row, cases_total, 0, Total),
        format(atom(Said), '~w of ~w cases right', [Right, Total])
    ),
    format(atom(Why), '~w~w: ~w', [N, Where, Said]).

wp_bundle_task_options(Task, I, Options, TaskOut,
                       Prompt, Name, TaskOpts, Error) :-
    (   wp_bundle_bad_targets(Task, Bad)
    ->  Prompt = '', Name = '',
        TaskOpts = [],
        format(atom(Error), '"targets" must be a list of cocolog, python, c and cicilang, and not ~w', [Bad])
    ;   ( wp_bundle_bad_setting(Task, Error0) -> true ; wp_bundle_field(Task, Error0) )
    ->  Prompt = '', Name = '', TaskOpts = [], Error = Error0
    ;   Task = json(Pairs),
        memberchk(prompt-P0, Pairs),
        ( atom(P0) -> P1 = P0 ; string(P0) -> atom_string(P1, P0) ; fail ),
        \+ wp_blank(P1)
    ->  Prompt = P1,
        Error = '',
        wp_bundle_options(Options, Task, TaskOut, Prompt, Name, TaskOpts0),
        % repaired([I-Source, ...]): the sheets of task I are a test repair's,
        % which the model gave, and not the caller's (a repository task)
        (   wp_opt(Options, repaired, [], Repaired), memberchk(I-Source, Repaired)
        ->  TaskOpts = [sheets_source(Source)|TaskOpts0]
        ;   TaskOpts = TaskOpts0
        )
    ;   Prompt = '', Name = '',
        TaskOpts = [],
        Error = 'each task needs a non-empty prompt'
    ).

wp_bundle_options(Options, TaskJson0, TaskOut, Prompt, Name, TaskOpts) :-
    wp_bundle_given(TaskJson0, TaskJson),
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
    wp_switch_norm(Replace0, Replace),
    wp_opt(Options, embed, false, SEmbed0),
    wp_json_get(TaskJson, embed, SEmbed0, Embed0),
    wp_switch_norm(Embed0, Embed),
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
    wp_switch_norm(I0, Infer),
    wp_opt(Options, infer_seconds, 10, SIS),
    wp_bundle_task_value(TaskJson, infer_seconds, SIS, IS0),
    ( number(IS0), IS0 > 0 -> InferSeconds = IS0 ; InferSeconds = SIS ),
    wp_opt(Options, check_edges, true, SEC0),
    wp_bundle_task_value(TaskJson, check_edges, SEC0, EC0),
    wp_switch_norm(EC0, EdgesCheck),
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

%% What a task names as its targets and is none: the names that are unknown,
%% or the whole value where it is no list of names. The shared targets are
%% for the task that names none.
wp_bundle_bad_targets(Task0, Bad) :-
    wp_bundle_given(Task0, Task),
    wp_json_get(Task, targets, none, Ts), Ts \== none,
    (   is_list(Ts), Ts \== []
    ->  findall(X, ( member(X, Ts), \+ wp_bundle_target(X, _) ), Bad),
        Bad \== []
    ;   Bad = Ts
    ).

%% A member that is null is not given: the shared value holds.
wp_bundle_given(json(Ps0), json(Ps)) :- !,
    findall(K-V, ( member(K-V, Ps0), V \== @(null) ), Ps).
wp_bundle_given(Task, Task).

%% A switch, a method or a number that does not read is an error of the task.
%% Taken for `false' or for the shared one, it would be a check that nobody
%% ran, or a question to a model that nobody asked for.
wp_bundle_bad_setting(Task0, Error) :-
    wp_bundle_given(Task0, json(Ps)),
    (   member(K, [replace, embed, infer, check_edges]),
        memberchk(K-V, Ps), \+ wp_switch(V, _)
    ->  format(atom(Error), '"~w" must be true or false, and not ~w', [K, V])
    ;   memberchk(name-N, Ps), \+ ( atom(N) ; string(N) )
    ->  format(atom(Error), '"name" must be a text, and not ~w', [N])
    ;   memberchk(method-M, Ps), \+ memberchk(M, [plan, derive])
    ->  format(atom(Error), '"method" must be plan or derive, and not ~w', [M])
    ;   member(K1, [repairs, test_repairs, questions, probes, edge_limit, random_cases]),
        memberchk(K1-V1, Ps), \+ ( integer(V1), V1 >= 0 )
    ->  format(atom(Error), '"~w" must be a whole number of 0 or more, and not ~w', [K1, V1])
    ;   memberchk(random_seed-V2, Ps), \+ integer(V2)
    ->  format(atom(Error), '"random_seed" must be a whole number, and not ~w', [V2])
    ;   memberchk(infer_seconds-V3, Ps), \+ ( number(V3), V3 > 0 )
    ->  format(atom(Error), '"infer_seconds" must be a number above 0, and not ~w', [V3])
    ).

%% So is a field of the bundle in one of its tasks: its test would be one that
%% nobody ran.
wp_bundle_field(Task0, Error) :-
    wp_bundle_given(Task0, json(Ps)),
    member(K, [test_cmd, test_timeout, commit_message, rollback_on_failure, write_dir]),
    memberchk(K-_, Ps), !,
    format(atom(Error), '"~w" is a field of the bundle, and not of one task', [K]).

%% The words that the other specifications of the tool take too.
wp_switch(V, true) :- memberchk(V, [@(true), true, on, yes]), !.
wp_switch(V, false) :- memberchk(V, [@(false), false, off, no]).

wp_switch_norm(V, B) :- ( wp_switch(V, true) -> B = true ; B = false ).

wp_bundle_target(X, T) :-
    ( atom(X) -> A = X ; string(X) -> atom_string(A, X) ; fail ),
    downcase_atom(A, T),
    memberchk(T, [cocolog, python, c, cicilang]).

%% ---- bundle unified patch aggregation ---------------------------------

wp_bundle_patch(Artifact, Out, WriteDir, OutDirs, PatchJson) :-
    ( WriteDir == '' -> Enabled = false ; Enabled = true ),
    wp_bundle_patch_scan(OutDirs, 1, Files, Skipped, PatchCodes),
    wp_codes_bytes(PatchCodes, Bytes),
    wp_bool_json(Enabled, EnabledJ),
    (   Out == ''
    ->  PatchPath = ''
    ;   wp_file(Out, 'changes.patch', PatchPath),
        wp_artifact_codes(Artifact, PatchPath, PatchCodes)
    ),
    wp_codes_sha256(PatchCodes, PatchSha),
    PatchJson = json([enabled-EnabledJ, path-PatchPath, bytes-Bytes,
                      sha256-PatchSha, files-Files, skipped-Skipped]),
    ( Out == '' -> true ; call(Artifact, Out, 'patch.json', PatchJson) ).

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

%% What an earlier run or bundle left in the directory says nothing of the
%% bundle that begins there.
wp_forget_last_bundle('') :- !.
wp_forget_last_bundle(Out) :-
    wp_forget_reviews(Out),
    ( wp_run_dir(Out) -> wp_forget_wrongs(Out) ; true ),
    wp_forget_run_files(Out).

%% A run that was stopped (a signal, a power cut) gave nothing back: its backup
%% is the only copy of the files that it replaced, and that of a bundle or of a
%% repository task stands in the directories of its tasks. The next run there
%% makes one of its own, so this one gets another name.
wp_keep_backups(Out) :-
    findall(Dir, wp_only_copy(Out, Dir), Dirs),
    forall(( member(Dir, Dirs), wp_file(Dir, backup, Old), wp_store_free_name(Old, Kept),
             catch(rename_file(Old, Kept), _, fail) ),
           format(user_error, "warning: the last run in ~w left no report: the files of before it are kept in ~w~n", [Dir, Kept])).

%% wp_only_copy(+Out, -Dir): a run was stopped in OUT, and Dir, OUT itself or the
%% directory of a task in it, has the backup of what it replaced.
wp_only_copy(Out, Dir) :-
    \+ wp_run_over(Out),
    (   Dir = Out
    ;   wp_file(Out, tasks, Tasks), catch(directory_files(Tasks, Names), _, fail),
        member(N, Names), sub_atom(N, 0, _, _, 'task-'), wp_file(Tasks, N, Dir)
    ),
    wp_file(Dir, 'backup.json', BF), wp_read_json_file(BF, Backup),
    wp_json_get(Backup, snapshots, [], [_|_]),
    wp_file(Dir, backup, Kept), exists_directory(Kept).

%% A run that has ended has left its report. The bundle of a repository task
%% leaves one before the task has ended, and there task.json says it. While the
%% review gate is at work the closure of a run that passed has no `review' yet.
wp_run_over(Out) :-
    wp_run_report(Out),
    wp_file(Out, 'task.json', TF),
    (   exists_file(TF)
    ->  wp_read_json_file(TF, Task), Task = json([_|_]),
        \+ wp_json_get(Task, error, '', 'the run has not ended'),
        \+ ( wp_json_get(Task, review_gate, @(false), @(true)), wp_json_get(Task, pass, @(false), @(true)),
             wp_json_get(Task, review, none, none) )
    ;   true
    ).

%% The counterexamples of an earlier run are no failures of this one.
wp_forget_wrongs(Out) :-
    wp_file(Out, counterexamples, Dir),
    ( catch(directory_files(Dir, Names), _, fail) -> true ; Names = [] ),
    forall(( member(N, Names), wp_wrong_name(N) ),
           ( wp_file(Dir, N, F), catch(delete_file(F), _, true) )).

wp_wrong_name(N) :-
    (   memberchk(N, ['plan-failure.json', 'regressions.json',
                      'python-regressions.py', 'reproduce-test.sh'])
    ->  true
    ;   atom_concat('exec-', R, N), atom_concat(I0, '.json', R),
        atom_number(I0, I), integer(I)
    ).

%% The manifest of an earlier run in the same directory says nothing of the
%% run that begins there.
wp_forget_manifest(Out) :-
    wp_file(Out, 'manifest.json', File),
    ( wp_own_manifest(File) -> delete_file(File) ; true ).

%% A manifest of this tool, one that was cut as it was written, or an empty
%% file.
wp_own_manifest(File) :-
    exists_file(File), read_file_to_codes(File, Codes), atom_codes(Text, Codes),
    (   ( Text == '' ; sub_atom(Text, 0, _, _, '{"tool":"bugyguard","kind":"manifest"') )
    ->  true
    ;   catch(json_parse(Text, J), _, fail), J = json(_),
        wp_json_get(J, tool, '', bugyguard), wp_json_get(J, kind, '', manifest)
    ).

%% The manifest.json of another program is none of the run's files: nothing
%% writes it over or removes it, and no review holds the run to it.
wp_other_manifest(File) :-
    exists_file(File), \+ wp_own_manifest(File).

%% Of a file that several tasks wrote, the first one's snapshot and the last
%% one's digest.
wp_merge_snapshot_rows([], Snaps, Snaps).
wp_merge_snapshot_rows([Row|Rows], Snaps0, Snaps) :-
    (   wp_snapshot_from_row(Row, Snap)
    ->  wp_snap_path(Snap, Path),
        (   append(Before, [First|After], Snaps0), wp_snap_path(First, Path)
        ->  wp_snap_joined(First, Snap, Joined),
            append(Before, [Joined|After], Snaps1)
        ;   append(Snaps0, [Snap], Snaps1)
        )
    ;   Snaps1 = Snaps0
    ),
    wp_merge_snapshot_rows(Rows, Snaps1, Snaps).

wp_snap_path(own(snap(Path, _, _, _), _), Path) :- !.
wp_snap_path(snap(Path, _, _, _), Path).

%% Where the later task did not find what the earlier one wrote, somebody
%% changed the file between the two: no digest is the file's then.
wp_snap_joined(own(First, Sha1), own(snap(_, Found, _, _), Sha2), own(First, Sha)) :- !,
    (   Found = existed(Codes), \+ memberchk(0, Codes), wp_codes_sha256(Codes, Sha1)
    ->  Sha = Sha2
    ;   Found == missing
    ->  Sha = Sha2
    ;   Sha = changed
    ).
wp_snap_joined(own(First, _), _, First) :- !.
wp_snap_joined(First, _, First).

wp_snapshot_from_row(Row, Snap) :-
    wp_snapshot_before(Row, Before),
    wp_json_get(Row, sha256, '', Sha),
    wp_own_snapshot(Before, Sha, Snap).

wp_snapshot_before(Row, Snap) :-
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
    (   wp_git_rev(WriteDir, '--show-toplevel', Root)
    ->  Root \== '',
        (   wp_git_rev(WriteDir, 'HEAD', Head)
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
            wp_git_run(WriteDir, 'rev-parse --show-toplevel', _, Why),
            format(atom(Error), 'git finds no repository at write_dir: ~w', [Why])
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
        ;   ( Files == [] -> true ; wp_git_unchanged(WriteDir, Files) )
        ->  Committed = false, Pass = true, Status = no_changes,
            Error = '',
            HeadAfter = HeadBefore,
            wp_bool_json(Committed, CommittedJ),
            GitJson = json([inside- @(true), requested-RequestedJ,
                            committed-CommittedJ, status-Status,
                            repo_root-Root, head_before-HeadBefore,
                            head_after-HeadAfter, message-CommitMsg,
                            files-Files, error-Error])
        ;   (   wp_git_own_changes(Files, AppliedRows, Own), Own \== []
            ->  atomic_list_concat(Own, ', ', OwnText),
                format(atom(OwnError), 'not committed: ~w had changes of your own before the run; commit or stash them first', [OwnText]),
                Result = git_commit(false, commit_failed, OwnError, HeadBefore)
            ;   wp_git_changed_files(Files, AppliedRows, Since), Since \== []
            ->  atomic_list_concat(Since, ', ', SinceText),
                format(atom(SinceError), 'not committed: ~w was changed after the run wrote it, and the commit would hold that change', [SinceText]),
                Result = git_commit(false, commit_failed, SinceError, HeadBefore)
            ;   %% the repository's own hooks run in the commit: ten minutes
                wp_git_commit(WriteDir, CommitMsg, Files, 600000, Result)
            )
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

%% wp_git_commit(+Dir, +Message, +Files, +Ms, -Result): Result is
%% git_commit(Committed, Status, Error, Head). A commit that is not made leaves
%% the index as it was, and no lock. Of a commit that is made, Error names the
%% files that have another text in it than they had when it began: a hook
%% changed them, and nobody verified or tested that text.
wp_git_commit(WriteDir, CommitMsg, Files, Ms, Result) :-
    (   wp_git_files_args(Files, QFiles),
        findall(F, ( member(F, Files), \+ wp_git_tracked(WriteDir, F) ), New),
        % -N: the index learns the new names and no content, so a commit
        % that is refused leaves nothing staged
        wp_git_locks(WriteDir, Locks),
        format(atom(AddArgs), 'add -N -- ~w', [QFiles]),
        wp_git_run(WriteDir, AddArgs, AddExit, AddLog),
        (   AddExit =:= 0
        ->  wp_git_head(WriteDir, Head0),
            findall(F-B, ( member(F, Files), wp_git_blob(WriteDir, F, B) ), Blobs),
            codegen_shell_quote(CommitMsg, QMsg),
            format(atom(CommitArgs), 'commit -m ~w -- ~w', [QMsg, QFiles]),
            wp_git_run(WriteDir, CommitArgs, Ms, CommitExit, Stopped, Said),
            wp_git_head(WriteDir, Head),
            findall(F, ( member(F-B, Blobs), \+ wp_git_head_blob(WriteDir, F, B) ), Other),
            (   % git can fail after it has made the commit: a post-commit
                % hook does not end, the disk has no room for the index
                ( CommitExit =:= 0 -> true ; Head \== Head0, Blobs \== [], Other == [] )
            ->  wp_git_index_of_head(WriteDir, Head0, QFiles),
                (   Other == [] -> Note = ''
                ;   atomic_list_concat(Other, ', ', OtherText),
                    format(atom(Note), 'a hook of the repository changed ~w: the commit holds a text that was not verified', [OtherText])
                ),
                Result = git_commit(true, committed, Note, Head)
            ;   wp_git_unlock(CommitExit, WriteDir, Locks),
                wp_git_forget(WriteDir, New),
                (   Stopped == true -> wp_git_lock_left(WriteDir, Lock), wp_git_stopped_text(Ms, Lock, Said, Why)
                ;   Said \== '' -> Why = Said
                ;   format(atom(Why), 'git commit ended with status ~d and gave no reason', [CommitExit])
                ),
                Result = git_commit(false, commit_failed, Why, '')
            )
        ;   wp_git_unlock(AddExit, WriteDir, Locks),
            wp_git_forget(WriteDir, New),
            Result = git_commit(false, commit_failed, AddLog, '')
        )
    ;   Result = git_commit(false, commit_failed, 'no files to commit', '')
    ).

%% '' where the repository has no commit
wp_git_head(WriteDir, Head) :-
    (   wp_git_answer(WriteDir, 'rev-parse --verify -q HEAD', Head0)
    ->  trim_atom_text(Head0, Head)
    ;   Head = ''
    ).

%% What git makes of a file, its filters applied, and what HEAD holds of it.
wp_git_blob(WriteDir, F, Id) :-
    codegen_shell_quote(F, Q),
    atom_concat('hash-object -- ', Q, Args),
    wp_git_answer(WriteDir, Args, Id).

wp_git_head_blob(WriteDir, F, Id) :-
    atom_concat('HEAD:./', F, Spec),
    codegen_shell_quote(Spec, Q),
    atom_concat('rev-parse --verify -q ', Q, Args),
    wp_git_answer(WriteDir, Args, Id).

%% A hook that adds its own version of a file, or a file of its own, changes
%% the commit and not the index: the next commit would take that back. The
%% index gets what the commit changed. Git leaves the index as it is where the
%% user has staged another text of a file that the hook added.
wp_git_index_of_head(WriteDir, Head0, QFiles) :-
    atom_concat('reset -q -- ', QFiles, Args),
    wp_git_run(WriteDir, Args, _, _),
    ( Head0 == '' -> Old = '"$(git hash-object -t tree /dev/null)"' ; Old = Head0 ),
    format(atom(Args1), 'read-tree -i -m ~w HEAD', [Old]),
    wp_git_run(WriteDir, Args1, _, _).

%% A git that is killed cannot remove its locks: index.lock, which stops every
%% git after it, and the next-index-N.lock of a commit of some files. Those
%% that were there before the commit are somebody else's.
wp_git_locks(WriteDir, Locks) :-
    (   wp_git_answer(WriteDir, 'rev-parse --absolute-git-dir', Dir0),
        trim_atom_text(Dir0, Dir),
        catch(directory_files(Dir, Names), _, fail)
    ->  findall(L, ( member(N, Names), sub_atom(N, _, 5, 0, '.lock'), wp_file(Dir, N, L) ), Locks)
    ;   Locks = []
    ).

%% after a git that was stopped at its time (124) or ended by a signal
wp_git_unlock(Exit, WriteDir, Before) :-
    (   ( Exit =:= 124 ; Exit > 128 )
    ->  wp_git_locks(WriteDir, Locks),
        forall(( member(L, Locks), \+ memberchk(L, Before) ), catch(delete_file(L), _, true))
    ;   true
    ).

wp_git_tracked(WriteDir, F) :-
    codegen_shell_quote(F, Q),
    format(atom(Args), 'ls-files --error-unmatch -- ~w', [Q]),
    wp_git_run(WriteDir, Args, 0, _).

wp_git_forget(WriteDir, New) :-
    (   wp_git_files_args(New, QNew)
    ->  format(atom(Args), 'reset -q -- ~w', [QNew]),
        wp_git_run(WriteDir, Args, _, _)
    ;   true
    ).

%% Nothing to commit. A file that git ignores is one that no commit holds, and
%% so is one in a submodule: git says nothing of it, and does not track it.
wp_git_unchanged(WriteDir, Files) :-
    wp_git_status(WriteDir, Files, '--ignored', ''),
    wp_git_files_args(Files, QFiles),
    atom_concat('ls-files --error-unmatch -- ', QFiles, Args),
    wp_git_run(WriteDir, Args, 0, _).

%% Changes of the user that no commit holds yet, asked before the run writes.
wp_git_dirty(WriteDir, File, Dirty) :-
    (   wp_git_status(WriteDir, [File], '', S), S \== ''
    ->  Dirty = @(true)
    ;   Dirty = @(false)
    ).

%% wp_git_status(+Dir, +Files, -Status): git's lines on Files, on the whole
%% tree for [], letter for letter; '' for none.
wp_git_status(Dir, [], Status) :- !, wp_git_status_(Dir, '', '', Status).
wp_git_status(Dir, Files, Status) :- wp_git_status(Dir, Files, '', Status).

%% Of files that are named, git tells the untracked ones whatever the user's
%% configuration hides.
wp_git_status(Dir, Files, Flags, Status) :-
    wp_git_files_args(Files, QFiles),
    atom_concat('--untracked-files=all ', Flags, AllFlags),
    wp_git_status_(Dir, AllFlags, QFiles, Status).

%% It warns on stderr of a directory below Dir that is not there yet, where no
%% file can have a change.
wp_git_status_(Dir, Flags, QFiles, Text) :-
    format(atom(Args), 'status --porcelain ~w -- ~w', [Flags, QFiles]),
    wp_git_answer(Dir, Args, Text).

%% Git's answer alone, letter for letter: a warning is none. Fails where git
%% has no answer. The filters of the repository run in some of these commands.
wp_git_answer(Dir, Args, Text) :-
    codegen_shell_quote(Dir, QDir), codegen_env_prefix('', Env),
    format(atom(Cmd), '~wgit --literal-pathspecs -C ~w ~w 2>/dev/null', [Env, QDir, Args]),
    catch(proc_run(Cmd, 30000, Codes, 0), _, fail),
    atom_codes(Text, Codes).

wp_git_own_changes(Files, AppliedRows, Own) :-
    findall(F, ( member(F, Files),
                 once(( member(R, AppliedRows), wp_json_get(R, file, '', F) )),
                 wp_json_get(R, dirty_before, @(false), @(true)) ), Own).

%% The files that are not any more as the run left them: each one's last row
%% has the digest.
wp_git_changed_files(Files, AppliedRows, Changed) :-
    findall(F, ( member(F, Files),
                 findall(P-Sha, ( member(R, AppliedRows), wp_json_get(R, file, '', F),
                                  wp_json_get(R, path, '', P),
                                  wp_json_get(R, sha256, '', Sha), Sha \== '' ), Ws),
                 last(Ws, Path-Last), \+ wp_file_sha256(Path, Last) ), Changed).

wp_git_files_args(Files, QFiles) :-
    findall(Q, ( member(F, Files), codegen_shell_quote(F, Q) ), Qs),
    Qs \== [],
    atomic_list_concat(Qs, ' ', QFiles).

%% What `git rev-parse' answers, and no warning that git prints beside it.
wp_git_rev(Dir, What, Value) :-
    codegen_shell_quote(Dir, QDir),
    format(atom(Cmd), 'git -C ~w rev-parse ~w 2>/dev/null', [QDir, What]),
    catch(proc_run(Cmd, 30000, Codes, 0), _, fail),
    atom_codes(Value0, Codes), trim_atom_text(Value0, Value).

wp_git_run(Dir, Args, Exit, OutAtom) :-
    wp_git_run(Dir, Args, 30000, Exit, OutAtom).

wp_git_run(Dir, Args, Ms, Exit, OutAtom) :-
    wp_git_run(Dir, Args, Ms, Exit, Stopped, Said),
    (   Stopped == true
    ->  wp_git_lock_left(Dir, Lock), wp_git_stopped_text(Ms, Lock, Said, OutAtom)
    ;   OutAtom = Said
    ).

%% What a git that was stopped had printed says nothing of the reason.
wp_git_stopped_text(Ms, Lock, Said0, Text) :-
    ( Said0 == '' -> Said = '' ; atom_concat('; ', Said0, Said) ),
    format(atom(Text), 'git was stopped after ~d ms~w~w', [Ms, Lock, Said]).

%% With a timeout(1) git is ended by a SIGTERM, at which it takes its lock
%% away. proc_run/4 kills it, and the lock stays: it comes later then, and at
%% the limit where there is no timeout(1).
wp_git_run(Dir, Args, Ms, Exit, Stopped, OutAtom) :-
    codegen_shell_quote(Dir, QDir),
    (   wp_has_timeout
    ->  Secs is (Ms + 999) // 1000, Ms1 is Secs * 1000 + 15000,
        format(atom(Limit), 'timeout -k 10 ~d ', [Secs])
    ;   Limit = '', Ms1 = Ms
    ),
    codegen_env_prefix('', Env),                      % a commit runs the repository's hooks
    format(atom(Cmd), '~w~wgit --literal-pathspecs -C ~w ~w 2>&1', [Limit, Env, QDir, Args]),
    catch(proc_run(Cmd, Ms1, Codes, Exit0), _,        % it takes 16 KB at most
          ( atom_length(Cmd, N), Exit0 = 127,
            format(codes(Codes), 'git could not be started with a command line of ~d characters', [N]) )),
    (   integer(Exit0) -> Exit = Exit0 ; Exit = 127 ),
    ( Exit =:= 0 -> Codes1 = Codes ; wp_text_codes(Codes, Codes1) ),     % what a hook said
    atom_codes(Out0, Codes1),
    trim_atom_text(Out0, OutAtom),
    ( memberchk(Exit, [124, 137]) -> Stopped = true ; Stopped = false ).

%% Asked once in a process. macOS has none, and that of an old busybox takes
%% other arguments.
wp_has_timeout :-
    (   nb_current('$wp_timeout', Has)
    ->  true
    ;   (   catch(proc_run('timeout -k 10 10 true 2>/dev/null', 30000, _, 0), _, fail)
        ->  Has = true ; Has = false
        ),
        nb_setval('$wp_timeout', Has)
    ),
    Has == true.

%% The lock that a killed git leaves, at which every later commit stops.
wp_git_lock_left(Dir, Text) :-
    wp_cd_dir(Dir, QDir),
    format(atom(Cmd), 'cd ~w && L=$(git rev-parse --git-path index.lock) && test -e "$L" && printf %s "$L"', [QDir]),
    (   catch(proc_run(Cmd, 30000, Codes, 0), _, fail)
    ->  atom_codes(Lock, Codes), format(atom(Text), ' and left its lock, ~w', [Lock])
    ;   Text = ''
    ).

trim_atom_text(A, T) :-
    (   catch(( atom_string(A, S),
                split_string(S, "", " \t\r\n", [T0]),
                atom_string(T, T0) ), _, fail)
    ->  true
    ;   T = A
    ).

%% ---- workspace snapshot and rollback -----------------------------------

%% wp_deliver: the end of a run in the workspace. One that passed is committed
%% where that is asked for, one that did not is rolled back, and never both: a
%% file that a commit holds stays. Same has the targets that stood there text
%% for text before the run, which the commit takes along. Pass is true where
%% the run passed and each commit that was asked for holds what was verified.
%% GitJson is for git.json, which the caller writes with its other evidence.
wp_deliver(WriteDir, GitBefore, CommitMsg, BasePass, Applied, Same, Own,
           Rollback, Out, GitJson, Committed, Pass, Rows, RolledBack) :-
    ( CommitMsg == '' -> CommitRows = Applied ; append(Applied, Same, CommitRows) ),
    wp_settled_snapshots(Own, Snapshots),
    wp_git_finish(WriteDir, GitBefore, CommitMsg, BasePass,
                  CommitRows, GitJson, Committed, GitPass),
    nb_setval('$bugyguard_git', GitJson),             % for wp_stage_stopped/4
    (   BasePass == true, GitPass == true,
        ( Committed == false -> true ; wp_json_get(GitJson, error, '', '') )
    ->  Pass = true
    ;   Pass = false
    ),
    (   Rollback == true, Pass == false, Committed == false
    ->  wp_rollback_workspace(Snapshots, Out, Rows, RolledBack)
    ;   Rows = [], RolledBack = false
    ).

%% wp_same_standing(+WriteDir, +Rows0, -Rows): the targets that were there
%% already, each with the digest of its file as it stands. Asked before the
%% test command, which may change them as it may change what the run wrote.
wp_same_standing(WriteDir, Rows0, Rows) :-
    findall(R, ( member(R0, Rows0), wp_same_for_commit(WriteDir, R0, R) ), Rows).

%% The rows of a commit: of the files that the run wrote, and of those that
%% held its text already.
wp_commit_rows(_, '', Applied, _, Applied) :- !.
wp_commit_rows(WriteDir, _, Applied, Same, Rows) :-
    wp_same_standing(WriteDir, Same, SameRows), append(Applied, SameRows, Rows).

%% A file that held the run's text before the run goes into the commit. One
%% that held its block holds other text too, which may be the user's own
%% change: where git knows of a change, the file counts as one with changes of
%% the user's, and the commit is refused.
wp_same_for_commit(WriteDir, Row0, Row) :-
    wp_json_get(Row0, path, '', P), wp_json_get(Row0, sha256, '', Sha),
    (   wp_file_sha256(P, Sha) -> Row = Row0
    ;   wp_file_sha256(P, Now)
    ->  wp_json_get(Row0, file, '', F),
        wp_git_dirty(WriteDir, F, Dirty),
        Row = json([file-F, path-P, status-written, dirty_before-Dirty, sha256-Now])
    ;   Row = Row0
    ).

%% The rows of the targets that were there already, as rows for a commit.
wp_same_rows(SourceRows, Same) :-
    findall(json([file-F, path-P, status-written, sha256-Sha]),
            ( member(Row, SourceRows), wp_json_get(Row, status, '', same),
              wp_json_get(Row, file, '', F), wp_json_get(Row, written, '', P),
              wp_json_get(Row, sha256, '', Sha) ), Same).

%% wp_kept(+Write): an artifact of a run that has changed the workspace, by the
%% goal that writes it. A file that cannot be written (a full disk) is said, and
%% takes neither the rollback nor the report away.
wp_kept(Write) :-
    (   catch(Write, _, fail)
    ->  true
    ;   ( Write =.. [_, Out, Name, _] -> wp_file(Out, Name, File) ; arg(1, Write, File) ),
        catch(format(user_error, "warning: the artifact could not be written: ~w~n", [File]), _, true)
    ).

%% A new text takes the place of the old one in one step: where it cannot be
%% written, the old one stays.
wp_renew_json_file(Out, Name, Json) :-
    atom_concat(Name, '.new', New0),
    wp_file(Out, New0, New), wp_file(Out, Name, File),
    (   catch(wp_write_json_file(Out, New0, Json), _, fail)
    ->  rename_file(New, File)
    ;   wp_store_delete([New]), fail
    ).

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
                (   write_file_from_codes(BackupPath, OldCodes) -> true
                ;   format(atom(M), 'the snapshot of ~w cannot be written: nothing is changed', [Path]),
                    throw(wp_bad_paths(M))
                )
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

%% A rollback gives back the files this run wrote, and no other:
%% own(Snapshot, Sha) is the state before the run of a file that it wrote,
%% Sha the digest of what it wrote there. backup.json holds both.
wp_written_snapshots(Snapshots, Applied, Mine) :-
    findall(Own, ( member(S, Snapshots), S = snap(Path, _, _, _),
                   wp_written_sha(Applied, Path, Sha),
                   wp_own_snapshot(S, Sha, Own) ), Mine).

%% a snapshot with no digest is of a run that was stopped while it wrote
wp_own_snapshot(Snap, '', Snap) :- !.
wp_own_snapshot(Snap, Sha, own(Snap, Sha)).

wp_written_backup(json(Pairs), Applied, Json) :-
    wp_json_get(json(Pairs), snapshots, [], Rows0),
    findall(R, ( member(R0, Rows0), wp_json_get(R0, path, '', Path),
                 wp_written_sha(Applied, Path, Sha),
                 wp_json_replace(R0, sha256, Sha, R) ), Rows),
    wp_json_replace(json(Pairs), snapshots, Rows, Json).

wp_written_sha(Applied, Path, Sha) :-
    once(( member(Row, Applied), wp_json_get(Row, path, '', Path) )),
    wp_json_get(Row, sha256, '', Sha).

%% Somebody changed the file after the run wrote it: it is his now. A file
%% that is gone holds nobody's work, and so does one that has its old text
%% again, as after an earlier rollback of the run.
wp_changed_since(own(snap(Path, Before, _, _), Sha)) :-
    exists_file(Path), \+ wp_file_sha256(Path, Sha), \+ wp_file_is(Path, Before).

%% wp_keep_changed(+Snap, +Out, -Kept): a copy of the file as it is, under a
%% name of its own, and a word on stderr where it is.
wp_keep_changed(snap(Path, _, _, FileName), Out, Kept) :-
    Out \== '',
    wp_ensure_dir_out(Out, backup, Dir),
    wp_file(Dir, FileName, Base),
    between(1, 10000, I),
    format(atom(Kept), '~w.changed-~d', [Base, I]),
    \+ access_file(Kept, exist), !,
    wp_ensure_parent_dir(Kept),
    catch(read_file_to_codes(Path, Codes), _, fail),
    catch(write_file_from_codes(Kept, Codes), _, fail),
    format(user_error, "warning: ~w was changed after this run wrote it: that text is in ~w~n", [Path, Kept]).

%% Asked before the commit: a hook may change a file that the run wrote and
%% then refuse the commit. A file that still holds the run's text when the
%% commit begins is the run's, whatever a hook makes of it.
wp_settled_snapshots(Snaps0, Snaps) :-
    findall(S, ( member(S0, Snaps0),
                 ( S0 = own(Snap, _), \+ wp_changed_since(S0) -> S = Snap ; S = S0 ) ),
            Snaps).

%% RolledBack is true where every file is as it was before the run; each
%% other one has a row that says why.
wp_rollback_workspace(Snapshots, Out, Rows, RolledBack) :-
    findall(Row-Status,
            ( member(Snap, Snapshots),
              wp_restore_snapshot(Snap, Out, Row, Status)
            ),
            Pairs),
    findall(R, member(R-_, Pairs), Rows),
    findall(1, ( member(_-S, Pairs), memberchk(S, [restored, removed, absent]) ), Changed),
    (   Changed \== [],
        \+ ( member(_-S1, Pairs), memberchk(S1, [error, changed_since]) )
    ->  RolledBack = true
    ;   RolledBack = false
    ).

wp_left_as_is(snap(Path, _, T, FileName), Row, changed_since) :-
    Row = json([target-T, file-FileName, path-Path, status-changed_since,
                restored- @(false),
                detail-'the file was changed after this run wrote it: it is left as it is']).

%% A file that was changed after the run wrote it, by the test command (a
%% formatter) or by a person: its text is kept beside the snapshots, and the
%% file goes back as any other. Only where no copy can be kept it stays. (An
%% apply leaves such a file: pa_give_back/4 in patch_apply.pl.)
wp_restore_snapshot(own(Snap, Sha), Out, Row, Status) :- !,
    (   wp_changed_since(own(Snap, Sha)), wp_keep_changed(Snap, Out, Kept)
    ->  wp_restore_snapshot(Snap, Out, Row0, Status),
        wp_json_replace(Row0, changed_since_kept_in, Kept, Row)
    ;   wp_changed_since(own(Snap, Sha))
    ->  wp_left_as_is(Snap, Row, Status)
    ;   wp_restore_snapshot(Snap, Out, Row, Status)
    ).
wp_restore_snapshot(snap(Path, existed(Codes), T, FileName), _Out, Row, Status) :-
    wp_ensure_parent_dir(Path),
    catch((   write_file_from_codes(Path, Codes)
          ->  wp_forget_compiled(Path), Status = restored, Detail = ''
          ;   Status = error, Detail = 'could not restore'
          ), E,
          ( Status = error, format(atom(Detail), '~q', [E]) )),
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

%% The end of a log, as text for a JSON file. A byte that is no UTF-8 is read
%% as a code of 0xDC80..0xDCFF and would be written as that byte: U+FFFD
%% stands for it.
wp_tail_codes(Codes, Max, Tail) :-
    length(Codes, N),
    (   N =< Max
    ->  Tail0 = Codes
    ;   Skip is N - Max,
        length(Pre, Skip),
        append(Pre, Tail0, Codes)
    ),
    wp_text_codes(Tail0, Tail).

%% What a program prints is any bytes, and a JSON file is UTF-8: a byte that
%% is none (read as 0xDC00 and the byte) is the replacement character, and so
%% are a surrogate and a NUL, where the text of an atom would end.
wp_text_codes([], []).
wp_text_codes([C0|Cs0], [C|Cs]) :-
    ( ( C0 =:= 0 ; C0 >= 0xD800, C0 =< 0xDFFF ) -> C = 0xFFFD ; C = C0 ),
    wp_text_codes(Cs0, Cs).

%% wp_file_end(+File, +Max, -Chars, -End): how many characters a file has, and
%% its last Max as wp_tail_codes/3 gives them. It is read a piece at a time:
%% the codes of a whole log of 20 MB are more than the stacks may hold.
wp_file_end(File, Max, Chars, End) :-
    exists_file(File),
    setup_call_cleanup(open(File, read, S, [encoding(utf8), bom(false)]),
                       wp_stream_end(S, Max, 0, [], Chars, End0),
                       close(S)),
    wp_text_codes(End0, End).

wp_stream_end(S, Max, N0, End0, N, End) :-
    read_string(S, 65536, Piece),
    string_codes(Piece, Cs),
    (   Cs == []
    ->  N = N0, End = End0
    ;   length(Cs, L), N1 is N0 + L,
        append(End0, Cs, Both),
        length(Both, LB), Skip is max(0, LB - Max),
        length(Pre, Skip), append(Pre, End1, Both),
        wp_stream_end(S, Max, N1, End1, N, End)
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

%% wp_is_program(+Names): the file that the command line runs (`-s FILE') is
%% one of them. A program that loads that file has a main/0 of its own, which
%% is tried when this one fails: only the command says what is missing.
wp_is_program(Names) :-
    current_prolog_flag(os_argv, Argv),
    append(_, ['-s', File|_], Argv), !,
    file_base_name(File, Name), memberchk(Name, Names).

%% A command of blanks alone is none: the shell runs it and has nothing
%% against it, so it would be a test that passed.
wp_test_cmd(Cmd0, Cmd) :-
    wp_atom_norm(Cmd0, Cmd1),
    ( wp_blank(Cmd1) -> Cmd = '' ; Cmd = Cmd1 ).

wp_blank(Atom) :-
    atom_codes(Atom, Cs),
    forall(member(C, Cs), memberchk(C, [0' , 9, 10, 11, 12, 13])).

%% where a test command runs
wp_test_dir(WriteDir, Out, Dir) :-
    (   WriteDir \== '' -> Dir = WriteDir
    ;   Out \== '' -> Dir = Out
    ;   Dir = '.'
    ).

%% A directory as the shell's `cd' takes it: of a relative one, with CDPATH in
%% the user's environment, it could find another that has the same name.
wp_cd_dir(Dir, QDir) :-
    ( sub_atom(Dir, 0, 1, _, '/') -> Dir1 = Dir ; atom_concat('./', Dir, Dir1) ),
    codegen_shell_quote(Dir1, QDir).

%% wp_test_skipped(+Cmd, +Timeout, +WriteDir, +Out, -TestJson): the test of a
%% run that ended before it, given or not.
wp_test_skipped('', _, _, _, Json) :- !,
    wp_run_test_cmd('', 0, '', '', Json, _, _).
wp_test_skipped(Cmd, Timeout, WriteDir, Out,
    json([configured- @(true), skipped- @(true), status-skipped,
          independent- @(true), pass- @(false),
          command-Cmd, dir-Dir, exit-not_run, log-'', timeout_ms-Timeout,
          log_chars-0, log_tail-''])) :-
    wp_test_dir(WriteDir, Out, Dir).

wp_run_test_cmd(Cmd0, _Timeout, _WriteDir, _Out,
                json([configured- @(false), status-not_configured,
                      independent- @(false), pass- @(false), command-'',
                      dir-'', exit-not_run, log-'', timeout_ms-0,
                      log_chars-0, log_tail-'']),
                false, []) :-
    wp_test_cmd(Cmd0, ''), !.
%% A log that cannot be written: the shell could not open it either, and its
%% status would read as the command's own. The command is not run.
wp_run_test_cmd(Cmd0, Timeout, WriteDir, Out, TestJson, false, []) :-
    Out \== '', wp_file(Out, 'tests.log', LogPath),
    \+ catch(write_file_from_codes(LogPath, []), _, fail), !,
    wp_atom_norm(Cmd0, Cmd),
    wp_test_skipped(Cmd, Timeout, WriteDir, Out, TestJson0),
    format(atom(NoLog), 'the file ~w cannot be written', [LogPath]),
    format(user_error, "warning: the test command was not run: ~w~n", [NoLog]),
    wp_json_replace(TestJson0, error, NoLog, TestJson).
wp_run_test_cmd(Cmd0, Timeout, WriteDir, Out, TestJson, Pass, Wrongs) :-
    wp_atom_norm(Cmd0, Cmd),
    wp_test_dir(WriteDir, Out, Dir),
    (   Out \== '' -> wp_file(Out, 'tests.log', LogPath)
    ;   LogPath = ''
    ),
    wp_cd_dir(Dir, QDir),
    wp_closed_cmd(Cmd, Closed),
    (   LogPath \== ''
    ->  codegen_shell_quote(LogPath, QLog),
        format(atom(FullCmd), '( cd ~w && ~w ) > ~w 2>&1',
               [QDir, Closed, QLog])
    ;   format(atom(FullCmd), '( cd ~w && ~w ) 2>&1', [QDir, Closed])
    ),
    catch(proc_run(FullCmd, Timeout, OutCodes, Exit0), E,
          ( OutCodes = [], Exit0 = error(E) )),
    (   integer(Exit0) -> Exit = Exit0 ; format(atom(Exit), '~w', [Exit0]) ),
    (   Exit == 0 -> Pass = true ; Pass = false ),
    (   LogPath \== '', catch(wp_file_end(LogPath, 600, LogChars0, TailCodes0), _, fail)
    ->  LogChars = LogChars0, TailCodes = TailCodes0
    ;   length(OutCodes, LogChars),
        wp_tail_codes(OutCodes, 600, TailCodes)
    ),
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

%% wp_closed_cmd(+Cmd, -Closed): Cmd in a shell of its own that has neither
%% the sockets of the endpoint that runs it (closed.sh, 2.106.0) nor its keys
%% and tokens (codegen_env_prefix/2), and no input: a command that reads it
%% would wait for the user of the tool until its time is over
wp_closed_cmd(Cmd, Closed) :-
    wp_closed_sh(Sh),
    codegen_shell_quote(Sh, QSh),
    codegen_env_prefix('', Env),
    codegen_shell_quote(Cmd, QCmd),
    format(atom(Closed), 'sh ~w ~wsh -c ~w < /dev/null', [QSh, Env, QCmd]).

%% wp_python_test(+File, +Entry, +Assertions): a test script of the task bank
%% for the solution.py of the working directory. Its exit status is 0 only
%% where it came to its own last line: a program that ends the process (the
%% usual `sys.exit(main())', as it is imported or inside a tested function)
%% would else leave status 0 with no assertion run. An exception that nobody
%% catches has its own message and its own status, 1, and a child process that
%% the program forks ends as it likes.
wp_python_test(File, Entry, Assertions) :-
    atomic_list_concat([
'import atexit, os, sys',
'_bg_end, _bg_exit, _bg_pid = [], os._exit, os.getpid()',
'def _bg_check():',
'    if not _bg_end and os.getpid() == _bg_pid and not hasattr(sys, "last_type"):',
'        sys.stdout.flush()',
'        print("the process ended before the tests did", file=sys.stderr, flush=True)',
'        _bg_exit(1)',
'def _bg_hard_exit(status=0):',
'    _bg_check()',
'    _bg_exit(status)',
'atexit.register(_bg_check)',
'os._exit = _bg_hard_exit',
'sys.path.insert(0, os.getcwd())'
        ], '\n', Head),
    atomic_list_concat(Assertions, '\n', Tests),
    format(atom(Script), '~w~nfrom solution import ~w~n~w~n_bg_end.append(1)~n',
           [Head, Entry, Tests]),
    wp_write_atom(File, Script).

%% ---- safe replace / history -------------------------------------------

wp_bool_norm(@(true), true) :- !.
wp_bool_norm(true, true) :- !.
wp_bool_norm(_, false).

wp_tool_version('0.63.1').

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
        wp_commit_hash(GitCommitted, GitJ, CommitHash),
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
        wp_history_inside(Options, Entry, Entry1),
        wp_history_put(File, Entry1)
    ).

%% The commit that a run made. With none the head is somebody else's commit,
%% and no entry of the history names it.
wp_commit_hash(Committed, GitJ, Hash) :-
    (   Committed == @(true)
    ->  wp_json_get(GitJ, head_after, '', Hash)
    ;   Hash = ''
    ).

%% The entry of a run inside another one names the outer run, by its kind and
%% its artifact directory: the ledger's totals count the outer entry alone.
wp_history_inside(Options, json(Pairs), Entry) :-
    wp_opt(Options, history_parent, none, Parent),
    (   Parent == none -> Entry = json(Pairs)
    ;   append(Pairs, [parent-Parent], Pairs1), Entry = json(Pairs1)
    ).

%% wp_history_put(+File, +Entry): a record that cannot be written is said, and
%% ends no run.
wp_history_put(File, Entry) :-
    json_codes(Entry, Codes),
    append(Codes, [10], Cs),
    (   wp_store_append(File, Cs)
    ->  true
    ;   format(user_error, "warning: the run record could not be written to ~w~n", [File])
    ).

wp_history_file(Options, File) :-
    wp_opt(Options, history_file, '', HF),
    (   \+ memberchk(HF, ['', auto])      % auto: the command lines' word for the default
    ->  File = HF
    ;   wp_env_opt('BUGYGUARD_HISTORY', '', EnvF), EnvF \== ''
    ->  File = EnvF
    ;   wp_env_opt('XDG_STATE_HOME', '', X), X \== ''
    ->  atom_concat(X, '/bugyguard/history.jsonl', File)
    ;   wp_env_opt('HOME', '', H), H \== ''
    ->  atom_concat(H, '/.local/state/bugyguard/history.jsonl', File)
    ;   File = off
    ).

%% ---- the JSONL stores: the history, the regressions --------------------
%%
%% One record a line. An append is one write at the end of the file, so
%% several processes append with no lock. A clear writes the lines that it
%% keeps to a new file, which takes the store's name in one step: a reader
%% finds the store of before or the new one, and a clear that is killed
%% leaves nothing that another run waits for.

%% wp_store_append(+File, +Codes): whole lines. A last line with no newline
%% (an append that was cut, the file of an editor) gets it first: joined to
%% the new record, both would be lost. Fails where the file cannot be written.
wp_store_append(File, Codes) :-
    wp_ensure_parent_dir(File),
    ( wp_store_open_line(File) -> Cs = [10|Codes] ; Cs = Codes ),
    catch(append_file_from_codes(File, Cs), _, fail).

wp_store_open_line(File) :-
    exists_file(File), size_file(File, N), N > 0,
    catch(setup_call_cleanup(open(File, read, S, [type(binary)]),
                             ( stream_seek(S, -1, eof), get_byte(S, B) ),
                             close(S)), _, fail),
    B =\= 10.

%% wp_store_read(+File, -Records, -Invalid): the JSON objects in the order of
%% the lines, and how many lines are none. Fails where the file cannot be
%% read.
wp_store_read(File, Records, Invalid) :-
    wp_store_text(File, Text),
    wp_store_lines(Text, Lines),
    findall(R, ( member(L, Lines), wp_store_record(L, R) ), Records),
    length(Lines, NL), length(Records, NR),
    Invalid is NL - NR.

%% A string keeps a NUL, where an atom ends.
wp_store_text(File, Text) :-
    catch(read_file_to_codes(File, Codes), _, fail),
    string_codes(Text, Codes).

wp_store_lines(Text, Lines) :-
    split_string(Text, "\n", "", Ls),
    findall(L, ( member(L, Ls), \+ string_length(L, 0) ), Lines).

wp_store_record(Line, R) :-
    catch(once(json_parse(Line, R)), _, fail),
    R = json(_).

%% wp_store_clear(+File, :Drop, -Removed, -Remaining, -NLines, -Backup)
%%
%% Takes out each record R with call(Drop, R); Drop is asked with `none' for
%% a line that is no record. The other lines stay byte for byte. Removed and
%% Remaining count records, NLines every line that stays. Backup is the store
%% of before under a name of its own, '' where no line goes. Fails where the
%% store cannot be read or a new one cannot be made: it is then as it was.
%%
%% The backup is a second name (a hard link) of the old file. What another
%% process appends while the clear works goes into that file, and comes over
%% from there: before the new file takes the name, and again after it for an
%% append that was under way.
wp_store_clear(File0, Drop, Removed, Remaining, NLines, Backup) :-
    ( catch(read_link(File0, _, Real), _, fail) -> File = Real ; File = File0 ),
    wp_store_hold(File, Old, Bak, New),
    (   catch(wp_store_sift(File, Old, New, Drop, Removed, Remaining,
                            NLines, Moved), _, fail)
    ->  true
    ;   wp_store_delete([New, Bak]), fail
    ),
    (   Moved == no
    ->  wp_store_delete([New, Bak]), Backup = ''
    ;   Backup = Bak, Moved = at(Size, N),
        (   Old == File -> true
        ;   sleep(0.1), catch(wp_store_rest(Old, Size, N, File, _, _), _, fail) -> true
        ;   format(user_error, "warning: records that other runs added in this moment are in ~w alone~n", [Bak])
        )
    ).

wp_store_sift(File, Old, New, Drop, Removed, Remaining, NLines, Moved) :-
    size_file(Old, Size0),
    wp_store_whole(Old, Text),
    wp_store_lines(Text, Lines),
    findall(Fate-L, ( member(L, Lines), wp_store_fate(L, Drop, Fate) ), Fates),
    findall(1, member(removed-_, Fates), Rs), length(Rs, Removed),
    findall(1, member(remaining-_, Fates), Ms), length(Ms, Remaining),
    findall(L, ( member(F-L, Fates), memberchk(F, [remaining, kept]) ), Kept),
    length(Kept, NLines),
    (   length(Lines, NLines)
    ->  Moved = no
    ;   write_file_from_codes(New, []),
        forall(member(L, Kept),
               ( string_codes(L, LC), append(LC, [10], Cs),
                 append_file_from_codes(New, Cs) )),
        string_length(Text, N0),
        wp_store_rest(Old, Size0, N0, New, Size1, N1),
        ( Old == File -> true ; same_file(Old, File) ),   % no other clear was here
        rename_file(New, File),
        Moved = at(Size1, N1)
    ).

wp_store_fate(Line, Drop, Fate) :-
    (   wp_store_record(Line, R)
    ->  ( call(Drop, R) -> Fate = removed ; Fate = remaining )
    ;   call(Drop, none) -> Fate = dropped
    ;   Fate = kept
    ).

%% wp_store_hold(+File, -Old, -Backup, -New): Backup is a hard link of File,
%% and Old is Backup; where the file system has none it is a copy, and Old is
%% File: a line that is appended between the last look at it and the change of
%% the names is then lost. New is a file of the same owner and mode. Another
%% clear can take the name of Backup first: then the next free one is tried.
wp_store_hold(File, Old, Backup, New) :-
    wp_store_free_name(File, Bak),
    codegen_shell_quote(File, F), codegen_shell_quote(Bak, B),
    format(atom(Cmd), 'f=~w; b=~w; if ln -- "$f" "$b" 2>/dev/null; then k=link; elif test -e "$b"; then echo taken; exit 0; else cp -p -- "$f" "$b" && k=copy; fi && cp -p -- "$f" "$b.new" && echo $k || { rm -f -- "$b" "$b.new"; exit 1; }', [F, B]),
    catch(proc_run(Cmd, 60000, Codes, 0), _, fail),
    (   append("taken", _, Codes)
    ->  wp_store_hold(File, Old, Backup, New)
    ;   Backup = Bak, atom_concat(Bak, '.new', New),
        ( append("link", _, Codes) -> Old = Bak ; Old = File )
    ).

%% wp_store_copy(+File, -Backup): a copy, for an import, which appends to the
%% file itself.
wp_store_copy(File, Backup) :-
    wp_store_free_name(File, Backup),
    codegen_shell_quote(File, F), codegen_shell_quote(Backup, B),
    format(atom(Cmd), 'cp -p -- ~w ~w', [F, B]),
    catch(proc_run(Cmd, 60000, _, 0), _, fail).

%% FILE.bak, or the first of FILE.bak.1, FILE.bak.2, ... that is not there:
%% no clear writes over what an earlier one took out.
wp_store_free_name(File, Name) :-
    atom_concat(File, '.bak', Bak),
    (   \+ access_file(Bak, exist) -> Name = Bak
    ;   between(1, inf, I), format(atom(Name), '~w.~d', [Bak, I]),
        \+ access_file(Name, exist)
    ->  true
    ).

%% wp_store_rest(+Old, +Size0, +N0, +To, -Size, -N): To gets what Old holds
%% after its first N0 characters. Size0 is a size of Old not later than N0.
wp_store_rest(Old, Size0, N0, To, Size, N) :-
    size_file(Old, Size),
    (   Size =:= Size0
    ->  N = N0
    ;   wp_store_whole(Old, Text),
        string_length(Text, N),
        sub_string(Text, N0, _, 0, Rest),
        string_codes(Rest, Codes),
        ( Codes == [] -> true ; append_file_from_codes(To, Codes) )
    ).

%% The text up to a whole line: the last one can be a part of an append that
%% is under way, so it is read again until it ends or stands still.
wp_store_whole(File, Text) :-
    wp_store_text(File, Text0),
    (   sub_string(Text0, _, 1, 0, Last), \+ string_codes(Last, [10])
    ->  sleep(0.05),
        wp_store_text(File, Text1),
        ( Text1 == Text0 -> Text = Text1 ; wp_store_whole(File, Text) )
    ;   Text = Text0
    ).

wp_store_delete(Files) :-
    forall(( member(F, Files), exists_file(F) ), catch(delete_file(F), _, true)).

%% wp_same_dir(+A, +B): one directory, however it is written: relative, with
%% `..' or a slash at the end, through a link.
wp_same_dir(A, B) :-
    (   A == B -> true
    ;   A \== '', B \== '',
        (   wp_dir_name(A, D), wp_dir_name(B, D) -> true
        ;   catch(same_file(A, B), _, fail)
        )
    ).

%% absolute, `.', `..' and `//' folded, no slash at the end
wp_dir_name(Dir0, Dir) :-
    absolute_file_name(Dir0, A),
    ( A \== '/', atom_concat(B, '/', A) -> Dir = B ; Dir = A ).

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

%% A directory no other run has: make_directory/1 is the test and the claim.
wp_fresh_dir(Base, I, Dir) :-
    ( I =:= 0 -> Try = Base ; format(atom(Try), '~w-~d', [Base, I]) ),
    (   catch(make_directory(Try), _, fail)
    ->  Dir = Try
    ;   I < 10000
    ->  I1 is I + 1,
        wp_fresh_dir(Base, I1, Dir)
    ;   format(atom(M), 'no directory can be made at ~w: name one for the artifacts', [Base]),
        throw(wp_bad_paths(M))
    ).

%% wp_runs_dir(+Kind, -Dir): the directory of a run that is given none, below
%% coding/workflow/runs, absolute. Where none can be made Dir is not there, and
%% the run says so in its report.
wp_runs_dir(Kind, Dir) :-
    get_time(T), Ti is round(T),
    format(atom(Raw), 'coding/workflow/runs/~w-~d', [Kind, Ti]),
    absolute_file_name(Raw, Base), wp_ensure_parent_dir(Base),
    ( catch(wp_fresh_dir(Base, 0, Dir0), wp_bad_paths(_), fail) -> Dir = Dir0 ; Dir = Base ).

%% wp_own_out(+Out, +Repo, +Names): an engine over a repository, a run of the
%% classes, or a bench of the model alone may write the files NAMES in OUT, the first of them its report. OUT
%% is not the repository of the run (REPO, '' for none), and where the files
%% stand there already, the report says that one of these ran there: one of
%% somebody else is not written over. An empty file is what a full disk leaves.
wp_own_out(Out, Repo, Names) :-
    Names = [Report|_],
    (   wp_same_dir(Out, Repo)
    ->  throw(wp_bad_paths('the output directory is the repository: name another one'))
    ;   wp_file(Out, Report, RF), wp_own_report(RF)
    ->  true
    ;   member(N, Names), wp_file(Out, N, F), exists_file(F), \+ size_file(F, 0)
    ->  format(atom(M), 'the output directory has a ~w that no run of this kind wrote: name another one', [N]),
        throw(wp_bad_paths(M))
    ;   true
    ).

%% A report of one of these runs, one that a full disk cut, or an empty file.
wp_own_report(File) :-
    exists_file(File), read_file_to_codes(File, Codes), atom_codes(Text, Codes),
    Kinds = ['repo-transform', 'counterexample-diagnosis', 'knowledge-acquisition',
             'autonomous-run', 'autonomous-repo-loop', 'class-kernel', 'class-synth', 'master-contracts',
             'bench-m', 'bench-plan-m'],
    (   Text == '' -> true
    ;   catch(json_parse(Text, J), _, fail) -> J = json(_), wp_json_get(J, kind, '', Kind), memberchk(Kind, Kinds)
    ;   member(Kind, Kinds), format(atom(Mark), '"kind":"~w"', [Kind]), sub_atom(Text, _, _, _, Mark) -> true
    ).

%% wp_out_for(+Error, +Out, -Place): where the report of a run goes that ended
%% by ERROR, '' for nowhere: a directory that was refused is not written in.
wp_out_for(E, Out, Place) :- ( E = wp_bad_paths(_) -> Place = '' ; Place = Out ).

%% wp_switch(+Spec, +Key, +Default, -Value): a switch of a JSON object, true or
%% false. null is `not given'. A value that is neither is refused by the name
%% of the switch: read as one of them it would do what nobody asked for.
wp_switch(Spec, Key, Default, Value) :-
    (   Spec = json(Ps), memberchk(Key-V0, Ps), V0 \== @(null)
    ->  ( string(V0) -> atom_string(V, V0) ; V = V0 ),
        (   memberchk(V, [@(true), true, on, yes]) -> Value = true
        ;   memberchk(V, [@(false), false, off, no]) -> Value = false
        ;   format(atom(M), '"~w" must be true or false, not ~w', [Key, V]),
            throw(wp_bad_switch(M))
        )
    ;   Value = Default
    ).

%% ---- live stats delta --------------------------------------------------

%% The prompt's tokens are all of them: Anthropic's input_tokens leaves out
%% the part that its prompt cache wrote or read (live.pl counts it apart).
wp_stats(Stats) :-
    (   catch(reason_live_stats(St), _, fail)
    ->  wp_pick(St, calls, 0, C),
        wp_pick(St, prompt_tokens, 0, P0),
        wp_pick(St, cache_write_tokens, 0, PW),
        wp_pick(St, cache_read_tokens, 0, PR),
        P is P0 + PW + PR,
        wp_pick(St, completion_tokens, 0, Q),
        findall(K-V, ( member(K, [model_ms, requests, unanswered, cache_hits]),
                       wp_pick(St, K, 0, V) ), Others),
        Stats = [calls-C, prompt_tokens-P, completion_tokens-Q|Others]
    ;   Stats = []
    ).

wp_pick(Stats, Key, Default, Value) :-
    ( memberchk(Key-V, Stats), integer(V) -> Value = V ; Value = Default ).

%% The seconds are the questions' alone, in E's arm as in M's: what the
%% reasoning took between them is in the run's total_seconds.
wp_usage(S0, S1, _T0, _T1, Utf8Ignored, ModelSec) :-
    wp_delta(S0, S1, calls, Calls),
    wp_delta(S0, S1, prompt_tokens, Prompt),
    wp_delta(S0, S1, completion_tokens, Completion),
    wp_delta(S0, S1, model_ms, Ms),
    Sec is Ms / 1000,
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

%% coding/workflow/autonomous_repo_loop.pl -- Bugyguard wrapper for the
%% reasoning-owned repository loop (coding/repo/loop.pl).
%%
%% Integrates a real repository open-work task into the Bugyguard autonomous
%% runner contract: explicit base revision, work/keep artifacts, fact-only or
%% none model role, loop steps, reasoning/model line share, closure state,
%% final commit and explicit failure reports. The loop owns all code changes;
%% this wrapper never writes implementation source.
%%
%% workflow_autonomous_repo_loop_run(+Spec, +Options, -Report)
%%
%% Spec JSON:
%%   {"task":"tcpristine3","action":"start|run|report",
%%    "checkout":"/path/to/cocolog","base":"<commit>","spec_commit":"<commit>",
%%    "item":"thread_create/3",
%%    "proposals":[{"path":"/abs/thread_create.md","kind":"batch"}],
%%    "work":"/abs/worktree","keep":"/abs/keep","out":"/abs/out",
%%    "rounds":2,"calls":4,"build_modules":["process","text","thread"],
%%    "binary":"/path/to/cocolog","cases":["thread"],"commit":"none",
%%    "cicili":"/path/to/cicili","ziguratip":"/path/to/ZiguratIP",
%%    "risks":"/abs/risks.pl","knowledge":"facts",
%%    "kind_term":"option_list(thread_create/3, thread, th_create3, [...])",
%%    "facts_stub":{"key":"pl_thread_create","round":"loop_facts",
%%                  "file":"/abs/facts-reply.txt"},
%%    "extra_options_term":"[seconds(20)]"}
%%
%% run and report are about the loop that the store has: a spec that names
%% another item, checkout or commit is refused, and the summary takes these
%% from the loop's own configuration. A loop that is not closed has its
%% summary too, with pass false, its steps and what it has used.
%%
%% null is as if a field were not there. "costs" is true or false (false), and
%% "commit" may say so too (local or none). The loop writes the task, the two
%% commits, the modules, the cases and the paths into shell commands: one that
%% has more than a name or a path in it is refused.

:- use_module('coding/repo/loop.pl').
:- use_module('coding/workflow/prompt_workflow.pl').
:- use_module(library(json)).
:- use_module(library(os)).
:- use_module(library(process)).
:- dynamic(reason_live_stub/3).

workflow_autonomous_repo_loop_run(Spec0, Options, Report) :-
    get_time(T0),
    nb_setval('$arl_loop', none),
    (   Spec0 = json(Ps0)
    ->  findall(K-V, ( member(K-V, Ps0), V \== @(null) ), Ps), Spec = json(Ps)
    ;   Spec = Spec0
    ),
    arl_out_dir(Spec, Options, Out),
    (   catch(( arl_own_out(Spec, Out), arl_run(Spec, Out, T0, Report0) ), E,
              ( arl_error_text(E, Msg), wp_out_for(E, Out, Place),
                arl_fail_report(Spec, Place, T0, Msg, Report0) ))
    ->  Report = Report0
    ;   arl_fail_report(Spec, Out, T0,
                       'repository loop wrapper failed without a result', Report)
    ).

arl_need(Goal, _) :- call(Goal), !.
arl_need(_, Msg) :- throw(arl_error(Msg)).

arl_run(Spec, Out, T0, Report) :-
    arl_need(Spec = json(_), 'the spec must be a JSON object'),
    wp_ensure_dir(Out),
    arl_need(exists_directory(Out), 'the output directory cannot be made'),
    wp_json_get(Spec, task, '', Task0), arl_text(Task0, Task),
    arl_need(Task \== '', 'no task is given'), arl_plain(task, "_.-", Task), arl_loop_task(Task),
    wp_json_get(Spec, action, start, Act0), arl_text(Act0, Action),
    arl_need(memberchk(Action, [start, run, report]), 'action must be start, run or report'),
    arl_build_options(Spec, LoopOptions),
    arl_setup_facts(Spec, FactsInfo),
    arl_same_loop(Action, Task, LoopOptions),
    nb_setval('$arl_loop', Task),           % from here on its rows are what this run is about
    memberchk(checkout(Target), LoopOptions),
    arl_target(Target, Before), Before = BeforeHead-_,
    ( arl_execute(Action, Task, LoopOptions) -> true ; arl_loop_failed(Task) ),
    loop_rows(Task, Rows),
    ( Rows == [] -> throw(arl_error('loop task produced no rows')) ; true ),
    arl_target(Target, After), After = AfterHead-_,
    arl_own_options(Task, LoopOptions, Item, Checkout, Base, SpecCommit, Work, Keep),
    arl_work_head(Work, WorkHead),
    findall(StepText, ( member(_-Step-_, Rows), arl_term_text(StepText, Step) ), StepTexts),
    length(Rows, RowCount), length(StepTexts, StepCount),
    (   arl_has_step(StepTexts, accepted), arl_has_step(StepTexts, documented),
        arl_has_step(StepTexts, finalized), arl_has_step(StepTexts, lessons),
        \+ arl_has_step(StepTexts, given_up)
    ->  Closed = true, LoopError = ''
    ;   Closed = false, last(StepTexts, LastStep),
        format(atom(LoopError), 'the loop is not closed: its last step is ~w', [LastStep])
    ),
    arl_measure_json(Task, MeasureJ, Calls, Tokens,
                     ModelLines, ReasoningLines, SharePct),
    (   BeforeHead \== '', Before == After
    ->  TargetUnchanged = true
    ;   TargetUnchanged = false
    ),
    (   ModelLines == 0 -> Origin = 'reasoning_rules'
    ;   ModelLines == none -> Origin = 'unknown_no_documented_share'
    ;   Origin = 'mixed_with_model_lines'
    ),
    arl_bool_json(Closed, PassJ),
    arl_bool_json(TargetUnchanged, UnchangedJ),
    wp_file(Out, 'rows.pl', RowsFile),
    Unwritten = 'the report cannot be written in the output directory',
    arl_need(arl_write_rows(RowsFile, Rows), Unwritten),
    arl_num_json(ModelLines, ModelLinesJ),
    arl_num_json(ReasoningLines, ReasoningLinesJ),
    arl_num_json(SharePct, SharePctJ),
    wp_file(Out, 'charter.json', CharterFile),
    arl_build_charter(Spec, Task, Item, Checkout, Base, SpecCommit, Work, Keep,
                      Action, Rows, PassJ, FactsInfo, ModelLinesJ,
                      ReasoningLinesJ, SharePctJ, Origin, Calls, Tokens,
                      CharterFile, Charter),
    arl_need(wp_write_json_file(Out, 'charter.json', Charter), Unwritten),
    Summary = json([
        tool-'bugyguard-repo-loop', pass-PassJ, kind-'autonomous-repo-loop',
        backend-'coding/repo/loop.pl', task-Task, item-Item,
        repository-Checkout, base_revision-Base, spec_commit-SpecCommit,
        action-Action, workspace-Work, keep-Keep,
        checkout_head_before-BeforeHead, checkout_head_after-AfterHead,
        worktree_head-WorkHead, target_unchanged-UnchangedJ,
        rows_file-RowsFile, row_count-RowCount,
        steps-StepTexts, step_count-StepCount,
        measure-MeasureJ, model_calls-Calls, model_tokens-Tokens,
        reasoning_lines-ReasoningLinesJ, model_written_lines-ModelLinesJ,
        reasoning_share_pct-SharePctJ, implementation_origin-Origin,
        facts_setup-FactsInfo, charter_file-CharterFile, error-LoopError
    ]),
    arl_need(( wp_write_json_file(Out, 'summary.json', Summary),
               arl_write_report(Out, Summary, Task, PassJ, StepTexts, MeasureJ) ), Unwritten),
    get_time(T1), Sec0 is T1 - T0, Sec is round(Sec0 * 1000) / 1000,
    arl_usage(Task, Usage),
    Report = wp_report(Closed, Summary, Usage, autonomous_repo_loop, Sec, Out).

arl_out_dir(Spec, Options, Out) :-
    ( Spec = json(_) -> wp_json_get(Spec, out, '', Out0) ; Out0 = '' ), arl_text(Out0, OutS),
    wp_opt(Options, out, '', OutOpt0), arl_text(OutOpt0, OutOptS),
    ( member(Raw, [OutOptS, OutS]), Raw \== '' -> arl_abs(Raw, Out) ; wp_runs_dir('repo-loop', Out) ).

arl_own_out(Spec, Out) :-
    ( Spec = json(_) -> wp_json_get(Spec, checkout, '', C0) ; C0 = '' ), arl_text(C0, Checkout),
    wp_own_out(Out, Checkout, ['summary.json', 'rows.pl', 'report.md', 'charter.json']).

arl_build_options(Spec, Options) :-
    wp_json_get(Spec, checkout, '', C0),
    ( arl_path(C0, Checkout), exists_directory(Checkout) -> true
    ; throw(arl_error('checkout directory does not exist'))
    ),
    wp_json_get(Spec, base, '', Base0), arl_atom(Base0, Base), arl_need(Base \== '', 'no base is given'),
    arl_plain(base, "_./-^~@{}+", Base),
    wp_json_get(Spec, spec_commit, '', SC0), arl_atom(SC0, SpecCommit), arl_need(SpecCommit \== '', 'no spec_commit is given'),
    arl_plain(spec_commit, "_./-^~@{}+", SpecCommit),
    wp_json_get(Spec, item, '', Item0), arl_atom(Item0, Item), arl_need(Item \== '', 'no item is given'),
    wp_json_get(Spec, proposals, [], Props0), arl_need(is_list(Props0), 'proposals must be a list'),
    arl_need(arl_proposals(Props0, Props), 'a proposal has no path'),
    wp_json_get(Spec, work, '', W0), arl_need(arl_path(W0, Work), 'no work directory is given'),
    wp_json_get(Spec, keep, '', K0), arl_need(arl_path(K0, Keep), 'no keep directory is given'),
    arl_count(Spec, rounds, 2, Rounds),
    arl_count(Spec, calls, 4, Calls),
    wp_json_get(Spec, build_modules, [], Mods0), arl_need(is_list(Mods0), 'build_modules must be a list'), arl_atoms(Mods0, Mods),
    forall(member(Mod, Mods), arl_plain(build_modules, "_.-", Mod)),
    wp_json_get(Spec, binary, '', Bin0),
    ( arl_text(Bin0, BinS), BinS \== '' -> arl_abs(BinS, Bin)
    ; current_prolog_flag(executable, Exe), arl_text(Exe, Bin)
    ),
    wp_json_get(Spec, cases, [], Cases0), arl_need(is_list(Cases0), 'cases must be a list'), arl_atoms(Cases0, Cases),
    forall(member(Case, Cases), arl_plain(cases, "_.:/-", Case)),
    wp_json_get(Spec, commit, 'none', Commit0), arl_commit_option(Commit0, Commit),
    wp_switch(Spec, costs, false, Cost0), ( Cost0 == true -> Costs = yes ; Costs = no ),
    wp_json_get(Spec, kind_term, '', Kind0),
    arl_parse_term_required(Kind0, 'kind_term', Kind),
    wp_json_get(Spec, knowledge, 'facts', Know0), arl_text(Know0, Knowledge),
    BaseOptions = [checkout(Checkout), base(Base), spec_commit(SpecCommit),
                   item(Item), proposals(Props), work(Work), keep(Keep),
                   rounds(Rounds), calls(Calls), base_build(modules(Mods)),
                   binary(Bin), cases(Cases), costs(Costs), commit(Commit),
                   kind(Kind)],
    arl_optional_option(knowledge, Knowledge, KnowledgeOpts),
    arl_path_field(Spec, cicili, CicOpts),
    arl_path_field(Spec, ziguratip, ZigOpts),
    arl_path_field(Spec, risks, RiskOpts),
    wp_json_get(Spec, extra_options_term, '', Extra0),
    arl_extra_options(Extra0, ExtraOpts),
    append(BaseOptions, KnowledgeOpts, O1),
    append(O1, CicOpts, O2), append(O2, ZigOpts, O3),
    append(O3, RiskOpts, O4),
    forall(( member(O, O4), O =.. [Key, P0], ( Key == proposals -> member(P1, P0), ( P1 = P-_ -> true ; P = P1 )
             ; memberchk(Key, [checkout, work, keep, binary, cicili, ziguratip, risks]), P = P0 ), sub_atom(P, _, 1, _, '\'') ),
           ( format(atom(QM), 'the path of ~w has a quote', [Key]), throw(arl_error(QM)) )),
    append(O4, ExtraOpts, Options).

%% What the loop writes into a shell command has letters, digits and these
%% others, and does not begin as an option does.
arl_plain(Field, Others, Text) :-
    atom_codes(Text, Cs),
    (   Cs = [C0|_], C0 =\= 0'-,
        forall(member(C, Cs), ( code_type(C, alnum) ; memberchk(C, Others) ))
    ->  true
    ;   format(atom(M), '"~w" has characters that no name has: ~w', [Field, Text]), throw(arl_error(M))
    ).

%% Read as the default, calls 0 would allow four paid calls.
arl_count(Spec, Key, Default, N) :-
    wp_json_get(Spec, Key, Default, N0),
    (   integer(N0), N0 > 0 -> N = N0
    ;   format(atom(M), '"~w" must be a whole number, 1 or more, not ~q', [Key, N0]), throw(arl_error(M))
    ).

arl_optional_option(Key, Value, [Opt]) :-
    Value \== '', Value \== none, !,
    Opt =.. [Key, Value].
arl_optional_option(_, _, []).

arl_path_field(Spec, Key, Opts) :-
    wp_json_get(Spec, Key, '', V0), arl_text(V0, VS),
    ( VS == '' -> Opts = []
    ; arl_abs(VS, P), Opt =.. [Key, P], Opts = [Opt]
    ).

arl_extra_options('', []) :- !.
arl_extra_options(Raw, Opts) :-
    arl_parse_term_required(Raw, extra_options_term, T),
    ( is_list(T) -> Opts = T
    ; throw(arl_error('extra_options_term must parse to a list'))
    ).

arl_commit_option(X, A) :- memberchk(X, [@(true), true, on, yes]), !, A = local.
arl_commit_option(X, A) :- memberchk(X, [@(false), false, off, no]), !, A = none.
arl_commit_option(X, A) :- arl_text(X, A1),
    ( memberchk(A1, [none, local, push]) -> A = A1
    ; throw(arl_error('commit must be none, local or push'))
    ).

arl_proposals([], []).
arl_proposals([P0|Ps], [T|Ts]) :-
    (   P0 = json(_)
    ->  wp_json_get(P0, path, '', PPath0), arl_path(PPath0, PPath),
        wp_json_get(P0, kind, '', PK0), arl_text(PK0, PKind),
        ( PKind == '' -> T = PPath ; T = PPath-PKind )
    ;   arl_path(P0, PPath),
        T = PPath
    ),
    arl_proposals(Ps, Ts).

arl_atoms([], []).
arl_atoms([X|Xs], [A|As]) :- arl_atom(X, A), arl_atoms(Xs, As).

arl_atom(X, A) :- arl_text(X, A).

arl_path(X, P) :-
    arl_atom(X, A), A \== '', arl_abs(A, P).

arl_parse_term_required(Raw, Field, T) :-
    arl_text(Raw, S),
    ( S == '' -> format(atom(M), 'missing required Prolog term field ~w', [Field]), throw(arl_error(M))
    ; true
    ),
    catch(atom_to_term(S, T0, _), E,
          ( format(atom(M), 'cannot parse ~w Prolog term: ~q', [Field, E]), throw(arl_error(M)) )),
    ( var(T0) -> format(atom(M), '~w Prolog term is unbound', [Field]), throw(arl_error(M))
    ; T = T0
    ).

arl_loop_task(Task) :-
    atom(Task), Task \== '',
    (   catch(loop_rows(Task, _), _, fail)
    ->  true
    ;   throw(arl_error('invalid loop task atom'))
    ).

arl_setup_facts(Spec, Info) :-
    retractall(reason_live_stub(_, _, _)),
    wp_json_get(Spec, facts_stub, none, FS),
    (   FS == none
    ->  Info = json([mode-none, note-'no fact stub installed'])
    ;   FS = json(_)
    ->  wp_json_get(FS, key, '', Key0), arl_atom(Key0, Key),
        wp_json_get(FS, round, '', Rnd0), arl_atom(Rnd0, Round),
        arl_need(( Key \== '', Round \== '' ), 'facts_stub needs a key and a round'),
        wp_json_get(FS, file, '', File0),
        arl_need(( arl_path(File0, File), exists_file(File), read_file_to_codes(File, Codes) ),
                 'the file of facts_stub cannot be read'),
        atom_codes(Reply, Codes),
        length(Codes, Chars),
        assertz(reason_live_stub(Key, Round, Reply)),
        Info = json([mode-stub, key-Key, round-Round, file-File,
                    reply_chars-Chars])
    ;   throw(arl_error('facts_stub must be absent or an object'))
    ).

%% start makes a loop; run and report go on with the one that is there, and
%% the spec must be about it. A base that is no commit's digest is a name,
%% which may have moved on since.
arl_same_loop(start, Task, _) :- !,
    arl_need(loop_rows(Task, []), 'a loop of this task is there already: run it or report it').
arl_same_loop(_, Task, Options) :-
    arl_need(( loop_rows(Task, [_|_]), arl_config(Task, Own) ), 'there is no loop of this task: start it'),
    forall(( member(K, [item, checkout, base, spec_commit]),
             Given =.. [K, V], memberchk(Given, Options), Has =.. [K, V1], memberchk(Has, Own) ),
           (   arl_same_value(K, V, V1) -> true
           ;   format(atom(M), 'the loop of this task has another ~w: ~w', [K, V1]), throw(arl_error(M))
           )).

arl_same_value(_, V, V) :- !.
arl_same_value(checkout, A, B) :- !, wp_real_path(A, R), wp_real_path(B, R).
arl_same_value(base, A, _) :- \+ arl_digest(A), !.
arl_same_value(K, A, B) :- memberchk(K, [base, spec_commit]), arl_digest(A), arl_digest(B),
    ( atom_concat(A, _, B) -> true ; atom_concat(B, _, A) ).

arl_digest(A) :-
    atom(A), atom_length(A, N), N >= 7, atom_codes(A, Cs),
    forall(member(C, Cs), ( C >= 0'0, C =< 0'9 ; C >= 0'a, C =< 0'f )).

%% What the loop itself is configured with. The base is a commit there, and
%% the specification is read at the base where no other commit is named.
arl_config(Task, Own) :-
    catch(loop_config(Task, Own0), _, fail),
    (   \+ memberchk(spec_commit(_), Own0), memberchk(base(Base), Own0) -> Own = [spec_commit(Base)|Own0]
    ;   Own = Own0
    ).

arl_own_options(Task, Options, Item, Checkout, Base, SpecCommit, Work, Keep) :-
    ( arl_config(Task, Own) -> true ; Own = [] ),
    append(Own, Options, All),
    memberchk(item(Item), All), memberchk(checkout(Checkout), All), memberchk(base(Base), All),
    memberchk(spec_commit(SpecCommit), All), memberchk(work(Work), All), memberchk(keep(Keep), All).

arl_execute(start, Task, Options) :-
    catch(loop_start(Task, Options), E,
          ( arl_error_text(E, Msg), throw(arl_error(Msg)) )).
arl_execute(run, Task, _Options) :-
    catch(loop_run(Task), E,
          ( arl_error_text(E, Msg), throw(arl_error(Msg)) )).
arl_execute(report, _Task, _Options).

%% A loop that fails gives no reason: how far it came is what there is to say.
arl_loop_failed(Task) :-
    ( loop_rows(Task, Rows), last(Rows, _-Step0-_) -> arl_term_text(Step, Step0) ; Step = none ),
    format(atom(M), 'the loop failed and gave no reason: its last step is ~w', [Step]),
    throw(arl_error(M)).

%% The checkout's commit and what git sees beside it: a file that the loop
%% changes there and does not commit is a change too.
arl_target(Checkout, Head-Status) :-
    arl_git_head(Checkout, Head),
    codegen_shell_quote(Checkout, Q),
    format(atom(Cmd), 'git -C ~w status --porcelain --untracked-files=normal 2>/dev/null', [Q]),
    ( catch(proc_run(Cmd, 60000, Codes, 0), _, fail) -> atom_codes(Status, Codes) ; Status = unknown ).

arl_git_head(Dir, Head) :-
    codegen_shell_quote(Dir, Q),
    format(atom(Cmd), 'git -C ~w rev-parse HEAD 2>/dev/null', [Q]),
    catch(proc_run(Cmd, 30000, Codes, Exit), _, (Codes = [], Exit = 127)),
    ( Exit =:= 0 -> atom_codes(H0, Codes), arl_trim(H0, Head) ; Head = '' ).

arl_trim(A, T) :-
    (   catch(( atom_string(A, S), split_string(S, "", " \t\r\n", [T0]),
                atom_string(T, T0) ), _, fail)
    ->  true
    ;   T = A
    ).

arl_work_head(Work, Head) :-
    ( exists_directory(Work), arl_git_head(Work, Head) -> true ; Head = '' ).

%% What a loop has asked the model, whatever step it stands at.
arl_used(Task, Calls, Tokens) :-
    arl_usage(Task, json([calls-Calls, prompt_tokens-_, completion_tokens-_, tokens_total-Tokens, seconds-0])).

arl_usage(Task, json([calls-Calls, prompt_tokens-Prompt, completion_tokens-Completion,
                      tokens_total-Tokens, seconds-0])) :-
    findall(model(K, P, C), loop_row(Task, _, patched(_), patch(_, _, _, _, model(K, P, C))), Ms),
    findall(K1, member(model(K1, _, _), Ms), Ks), sum_list(Ks, Calls),
    findall(P1, member(model(_, P1, _), Ms), Ps), sum_list(Ps, Prompt),
    findall(C1, member(model(_, _, C1), Ms), Cs), sum_list(Cs, Completion),
    Tokens is Prompt + Completion.

arl_measure_json(Task, J, Calls, Tokens, ModelLines, ReasoningLines, Pct) :-
    catch(loop_measure(Task, M), _, fail), M = measure(State, Attempts, Calls,
                                                      Tokens, Share, AccTerm, Broken),
    arl_term_text(StateText, State),
    arl_term_text(AccText, AccTerm),
    arl_term_text(MeasureText, M),
    arl_share(Share, Writer, Model, SharePct),
    ( Writer == none -> ReasoningLines = none ; ReasoningLines is Writer + 0 ),
    ( Model == none -> ModelLines = none ; ModelLines is Model + 0 ),
    ( SharePct == none -> Pct = none ; Pct is SharePct + 0 ),
    arl_num_json(ReasoningLines, ReasonJ),
    arl_num_json(ModelLines, ModelJ),
    arl_num_json(Pct, PctJ),
    J = json([state-StateText, attempts-Attempts, model_calls-Calls,
              model_tokens-Tokens, reasoning_lines-ReasonJ,
              model_written_lines-ModelJ, reasoning_share_pct-PctJ,
              acceptance_term-AccText, broken-Broken, raw-MeasureText]).
arl_measure_json(Task, json([error-'loop_measure unavailable', model_calls-Calls, model_tokens-Tokens]),
                 Calls, Tokens, none, none, none) :-
    arl_used(Task, Calls, Tokens).

arl_share(share(W, M, P), W, M, P) :- !.
arl_share(none, none, none, none).
arl_share(_, none, none, none).

arl_has_step(StepTexts, Name) :-
    format(atom(Prefix), '~w', [Name]),
    member(Text, StepTexts),
    arl_step_name(Text, Prefix).

arl_step_name(Text, Name) :-
    ( Text == Name -> true
    ; atom_concat(Name, '(', Prefix),
      sub_atom(Text, 0, _, _, Prefix)
    ).

arl_write_rows(File, Rows) :-
    open(File, write, S),
    forall(member(N-Step-Data, Rows),
           ( write_term(S, row(N, Step, Data), [quoted(true)]),
             write(S, '.'), nl(S) )),
    close(S).

%% Machine-readable task charter for the autonomous run: base/spec revision,
%% workspace, preconditions, postconditions, invariants, test matrix and
%% provenance, written beside summary.json.
arl_build_charter(Spec, Task, Item, Checkout, Base, SpecCommit, Work, Keep,
                  Action, Rows, PassJ, FactsInfo, ModelLinesJ,
                  ReasoningLinesJ, SharePctJ, Origin, Calls, Tokens,
                  CharterFile, Charter) :-
    wp_json_get(Spec, rounds, 2, R0), ( integer(R0), R0 > 0 -> Rounds = R0 ; Rounds = 2 ),
    wp_json_get(Spec, calls, 4, N0), ( integer(N0), N0 > 0 -> CallsLimit = N0 ; CallsLimit = 4 ),
    wp_json_get(Spec, cases, [], Cases0),
    ( is_list(Cases0) -> arl_atoms(Cases0, Cases) ; Cases = [] ),
    wp_json_get(Spec, commit, 'none', Co0), arl_commit_option(Co0, CommitOpt),
    arl_text(CommitOpt, CommitText),
    findall(json([step-StepText, data-DataText]),
            ( member(_-S-D, Rows),
              arl_matrix_step(S),
              arl_term_text(StepText, S),
              arl_term_text(DataText, D)
            ), MatrixRows),
    wp_json_get(FactsInfo, mode, none, FactsMode),
    ( FactsMode == stub -> ModelRole = 'facts_only_stub'
    ; FactsMode == none -> ModelRole = 'live_or_none'
    ; ModelRole = unknown
    ),
    Charter = json([
        charter_version-1, kind-'autonomous-repo-loop-charter',
        task-Task, goal-Item, repository-Checkout,
        base_revision-Base, spec_commit-SpecCommit,
        workspace-Work, keep-Keep, action-Action,
        preconditions-['checkout directory exists and base revision resolves',
                        'task item is selected from the repository open-work list',
                        'isolated worktree under workspace; target checkout remains unchanged'],
        postconditions-['closure steps accepted, documented, finalized, lessons',
                         'independent repository tests and differential tests green on worktree',
                         'worktree commit recorded and target checkout unchanged'],
        invariants-['model supplies facts only when facts_stub is configured',
                    'implementation lines owned by reasoning rules, not model source',
                    'target checkout HEAD unchanged by the run'],
        acceptance-json([case_source-'loop cases from the task specification',
                         cases-Cases, closed-PassJ]),
        limits-json([rounds-Rounds, calls-CallsLimit, tokens-Tokens,
                     commit-CommitText]),
        test_matrix-MatrixRows,
        provenance-json([model_role-ModelRole, facts_setup-FactsInfo,
                         reasoning_lines-ReasoningLinesJ,
                         model_written_lines-ModelLinesJ,
                         reasoning_share_pct-SharePctJ,
                         implementation_origin-Origin,
                         model_calls-Calls, model_tokens-Tokens]),
        artifacts-json([summary-'summary.json', charter-'charter.json',
                        rows-'rows.pl', report-'report.md']),
        charter_file-CharterFile
    ]).

arl_matrix_step(S) :-
    (   atom(S) -> N = S
    ;   functor(S, N, _)
    ),
    memberchk(N, [built, tested, checked, controlled, accepted]).

arl_write_report(Out, Summary, Task, PassJ, StepTexts, MeasureJ) :-
    wp_json_get(Summary, worktree_head, '', Head),
    wp_json_get(Summary, row_count, 0, Rows),
    wp_json_get(MeasureJ, reasoning_lines, none, RL),
    wp_json_get(MeasureJ, model_written_lines, none, ML),
    arl_num_show(RL, RLS), arl_num_show(ML, MLS),
    arl_bool_show(PassJ, PassS),
    format(atom(Text),
           '# Bugyguard autonomous repository loop~n~nTask: `~w`~nPass: ~w~nWorktree commit: `~w`~nRows: ~w~nSteps: `~q`~nReasoning lines: ~w; model-written lines: ~w~n',
           [Task, PassS, Head, Rows, StepTexts, RLS, MLS]),
    wp_file(Out, 'report.md', ReportFile),
    atom_codes(Text, Codes),
    write_file_from_codes(ReportFile, Codes).

arl_num_show(none, '-') :- !.
arl_num_show(N, N).

arl_bool_show(@(true), 'true') :- !.
arl_bool_show(@(false), 'false') :- !.
arl_bool_show(X, X).

arl_fail_report(Spec, Out, T0, Msg, Report) :-
    ( Spec = json(_) -> wp_json_get(Spec, task, '', Task0), arl_text(Task0, Task) ; Task = '' ),
    %% a loop that ended by an error has used what its rows say
    nb_getval('$arl_loop', Loop),
    (   Loop \== none, catch(loop_rows(Loop, Rows), _, fail)
    ->  arl_usage(Loop, Usage),
        findall(S, ( member(_-Step-_, Rows), arl_term_text(S, Step) ), Steps), length(Rows, NRows)
    ;   arl_usage('', Usage), Steps = [], NRows = 0
    ),
    wp_json_get(Usage, calls, 0, Calls), wp_json_get(Usage, tokens_total, 0, Tokens),
    Summary = json([tool-'bugyguard-repo-loop', pass- @(false),
                    kind-'autonomous-repo-loop',
                    backend-'coding/repo/loop.pl', task-Task,
                    error-Msg, model_calls-Calls, model_tokens-Tokens,
                    steps-Steps, step_count-NRows, row_count-NRows, charter_file-'' ]),
    ( Out \== '',
      catch(( wp_ensure_dir(Out), wp_write_json_file(Out, 'summary.json', Summary),
              wp_file(Out, 'report.md', RF),
              format(atom(Text), '# Bugyguard autonomous repository loop~n~nPass: false~nError: ~w~n', [Msg]),
              atom_codes(Text, Codes), write_file_from_codes(RF, Codes)
            ), _, true) -> true ; true ),
    get_time(T1), Sec0 is T1 - T0, Sec is round(Sec0 * 1000) / 1000,
    Report = wp_report(false, Summary, Usage, autonomous_repo_loop, Sec, Out).

arl_error_text(arl_error(M), M) :- !.
arl_error_text(wp_bad_switch(M), M) :- !.
arl_error_text(wp_bad_paths(M), M) :- !.
arl_error_text(E, M) :- format(atom(M), '~q', [E]).

arl_bool_json(true, @(true)) :- !.
arl_bool_json(false, @(false)) :- !.
arl_bool_json(X, X).

arl_num_json(none, @(null)) :- !.
arl_num_json(N, N).

arl_term_text(A, T) :- atom(T), !, A = T.
arl_term_text(A, T) :- format(atom(A), '~q', [T]).

arl_text(X, A) :-
    ( atom(X) -> A = X
    ; string(X) -> atom_string(A, X)
    ; format(atom(A), '~w', [X])
    ).

arl_abs(A, P) :-
    ( sub_atom(A, 0, 1, _, '/') -> P = A
    ; working_directory(Cwd, Cwd),
      ( Cwd == '/' -> atom_concat('/', A, P)
      ; atom_concat(Cwd, '/', C1), atom_concat(C1, A, P)
      )
    ).

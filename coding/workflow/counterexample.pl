%% coding/workflow/counterexample.pl -- counterexample reduction, fault to
%% invariant mapping and reasoning-owned repair candidate execution.
%%
%%     workflow_counterexample_run(+Spec, +Options, -Report)
%%
%% The runner sees candidate input in BUGYGUARD_INPUT_FILE and exits non-zero
%% while the failure reproduces. Reduction greedily removes elements while
%% the same failure stays: the same exit status, and the symptoms of the same
%% invariants in the log. Nothing else tells two failures apart: a symptom is a
%% text that only its own fault prints ("Traceback" is none), else the
%% reduction can go over to another fault. The failure log maps to declared
%% invariants; repair candidates run through repo_transform.pl with no
%% model-written patch.
%%
%% A repair passes only where a test says so: its test_cmd or its
%% regression_cmds, a list. Each is tried in a copy of its repository. One
%% with "dry_run": false that passes there is then applied to the repository
%% itself, once, after the ones before it. It stays only if its commands pass
%% there, and those of the repairs that this repository has already; and it is
%% refused where one of them changed a file that it changes too.

:- use_module('coding/workflow/prompt_workflow.pl').
:- use_module('coding/workflow/repo_transform.pl').
:- use_module(library(json)).
:- use_module(library(os)).
:- use_module(library(process)).

%% Every run has a report: where it cannot begin or go on, the reason is its
%% error. In a directory that is refused nothing is written, and its name is ''.
workflow_counterexample_run(Spec, Options, Report) :-
    get_time(T0),
    ce_out(Spec, Options, Out),
    (   catch(( ce_own_out(Spec, Out), ce_run(Spec, Out, T0, Report0) ), E,
              ( ce_error_text(E, Msg), wp_out_for(E, Out, Place),
                ce_fail_report(Spec, Place, T0, Msg, Report0) ))
    ->  Report = Report0
    ;   ce_fail_report(Spec, Out, T0, 'the counterexample run failed without a result', Report)
    ).

ce_need(Goal, _) :- call(Goal), !.
ce_need(_, Msg) :- throw(ce_error(Msg)).

ce_refuse(Format, Args) :- format(atom(Msg), Format, Args), throw(ce_error(Msg)).

%% The caller's directory, the spec's, or a new one; absolute, as the runner
%% and the repairs work in other directories.
ce_out(Spec, Options, Out) :-
    wp_opt(Options, out, '', Opt0), ce_atom(Opt0, Opt),
    ce_field(Spec, out, '', Own),
    ( member(Raw, [Opt, Own]), Raw \== '' -> ce_abs(Raw, Out) ; wp_runs_dir(counterexample, Out) ).

%% Not the repository of a repair either.
ce_own_out(Spec, Out) :-
    ( Spec = json(_), wp_json_get(Spec, repairs, [], Rs), is_list(Rs) -> true ; Rs = [] ),
    findall(Repo, ( member(R, Rs), ce_field(R, repo, '', Repo) ), Repos),
    forall(member(Repo1, [''|Repos]),
           wp_own_out(Out, Repo1, ['report.json', 'counterexample.json', 'diagnosis.json', 'repairs.json'])).

ce_run(Spec, Out, T0, Report) :-
    ce_need(Spec = json(_), 'the spec must be a JSON object'),
    ce_field(Spec, id, 'CE-1', Id),
    ce_field(Spec, runner, '', Runner), ce_need(Runner \== '', 'no runner is given'),
    ce_field(Spec, cwd, '', CwdA),
    ( CwdA == '' -> Cwd = '.' ; ce_abs(CwdA, Cwd) ),
    ce_need(exists_directory(Cwd), 'the directory cwd does not exist'),
    wp_json_get(Spec, input, [], Input0),
    ce_need(( is_list(Input0), Input0 \== [] ), 'the input must be a list of one element or more'),
    ce_need(forall(member(X, Input0), ( atom(X) ; string(X) ; number(X) )), 'an element of the input must be a text or a number'),
    ce_atom_list(Input0, Input),
    wp_json_get(Spec, invariants, [], Inv0), ce_atom_invariants(Inv0, Invariants),
    wp_json_get(Spec, repairs, [], Repairs),
    ce_need(is_list(Repairs), 'repairs must be a list'),
    wp_ensure_dir(Out),
    ce_need(exists_directory(Out), 'the output directory cannot be made'),
    wp_file(Out, 'candidate-input.txt', InputFile),
    Case = case(Runner, Cwd, InputFile, Invariants),
    ce_run_case(Case, Input, Failure, InitialLog),
    Failure = failure(InitialExit, InitialIds),
    ce_need(InitialExit =\= 0, 'initial input does not reproduce failure'),
    (   memberchk(InitialExit, [124, 126, 127])
    ->  ce_refuse('the runner does not run, or not to its end: exit ~w ~w', [InitialExit, InitialLog])
    ;   Invariants \== [], InitialIds == []
    ->  ce_refuse('the log of the initial failure shows the symptom of no declared invariant: exit ~w ~w',
                  [InitialExit, InitialLog])
    ;   true
    ),
    ce_reduce_loop(Input, Case, Failure, Minimal, 0, Trials, Steps),
    last(Steps, final(_, FinalTries)),
    ce_run_case(Case, Minimal, MinFailure, MinLog, Faults),
    ce_need(MinFailure == Failure, 'reduced input no longer reproduces failure'),
    MinFailure = failure(MinExit, FaultIds),
    length(Minimal, NMinimal),
    MinimalOk = true,
    length(Faults, NFaults),
    findall(Try, ( nth1(I, Repairs, R), ce_try_repair(R, I, FaultIds, Out, Try) ), Tries),
    ce_apply_repairs(Tries, [], RepairRows),
    length(RepairRows, NRepairs),
    findall(1, ( member(RepairRow, RepairRows),
                 wp_json_get(RepairRow, pass, @(false), @(true)) ), Sel),
    length(Sel, NPass),
    ( Repairs == [] -> RepairReq = false ; RepairReq = true ),
    ( MinimalOk == true, NFaults > 0, ( RepairReq == false ; NPass > 0 ) -> Pass = true
    ; Pass = false ),
    ce_why(Pass, NFaults, RepairRows, Error),
    ce_bool(Pass, PassJ),
    ce_bool(MinimalOk, MinimalOkJ),
    ce_bool(RepairReq, RepairReqJ),
    Zero = json([calls-0, prompt_tokens-0, completion_tokens-0, seconds-0]),
    ce_steps_json(Steps, StepRows),
    CeJson = json([id-Id, input-Input, minimal_input-Minimal,
                   initial_exit-InitialExit, initial_log-InitialLog,
                   minimal_exit-MinExit, minimal_log-MinLog,
                   trials-Trials, steps-StepRows,
                   final_minimality_trials-FinalTries,
                   minimality_verified-MinimalOkJ]),
    DiagJson = json([id-Id, mapping-Faults, mapped_count-NFaults,
                     fault_to_invariant-'symptom-matching plus executable reduction']),
    RepairsJson = json([count-NRepairs, passed_count-NPass,
                        repair_required-RepairReqJ, candidates-RepairRows]),
    Quality = json([pass-PassJ, kind-'counterexample-diagnosis', id-Id,
                    initial_reproduced- @(true), minimal_length-NMinimal,
                    trials-Trials, minimality_verified-MinimalOkJ,
                    mapped_invariants-NFaults, repairs_required-RepairReqJ,
                    repairs_passed-NPass, counterexample-CeJson,
                    diagnosis-DiagJson, repairs-RepairsJson, error-Error]),
    ce_need(( wp_write_json_file(Out, 'counterexample.json', CeJson),
              wp_write_json_file(Out, 'diagnosis.json', DiagJson),
              wp_write_json_file(Out, 'repairs.json', RepairsJson),
              wp_write_json_file(Out, 'report.json', Quality) ), 'the report cannot be written in the output directory'),
    get_time(T1), Sec0 is T1 - T0, Sec is round(Sec0 * 1000) / 1000,
    Report = wp_report(Pass, Quality, Zero, counterexample, Sec, Out).

ce_fail_report(Spec, Out, T0, Msg, Report) :-
    ce_field(Spec, id, 'CE-1', Id),
    Quality = json([pass- @(false), kind-'counterexample-diagnosis', id-Id, error-Msg]),
    ( Out \== '', catch(( wp_ensure_dir(Out), wp_write_json_file(Out, 'report.json', Quality) ), _, true) -> true ; true ),
    get_time(T1), Sec0 is T1 - T0, Sec is round(Sec0 * 1000) / 1000,
    Zero = json([calls-0, prompt_tokens-0, completion_tokens-0, seconds-0]),
    Report = wp_report(false, Quality, Zero, counterexample, Sec, Out).

%% Why a run that came to its end does not pass.
ce_why(true, _, _, '') :- !.
ce_why(_, 0, _, 'no invariant is declared that the failure maps to') :- !.
ce_why(_, _, [Row|_], Error) :-
    wp_json_get(Row, error, '', E),
    format(atom(Error), 'no repair passes: ~w', [E]).

ce_steps_json([], []).
ce_steps_json([shrink(From, To, N)|Ss],
              [json([kind-shrink, from-From, to-To, trials-N])|Rows]) :-
    ce_steps_json(Ss, Rows).
ce_steps_json([final(Min, N)|Ss],
              [json([kind-final, input-Min, trials-N])|Rows]) :-
    ce_steps_json(Ss, Rows).

ce_write_input(File, Input) :-
    findall(Codes, ( member(X, Input), atom_concat(X, '\n', T), atom_codes(T, Codes) ), Chunks),
    append(Chunks, All),
    ce_need(write_file_from_codes(File, All), 'the output directory cannot be written').

%% ce_run_case(+Case, +Input, -Failure, -Log): the runner over an input.
%% Failure is failure(Exit, Ids), Ids the invariants whose symptoms the whole
%% log has; Log is the end of it, for the report.
ce_run_case(Case, Input, Failure, Log) :- ce_run_case(Case, Input, Failure, Log, _).
ce_run_case(case(Runner, Cwd, InputFile, Invariants), Input, failure(Exit, Ids), Log, Faults) :-
    ce_write_input(InputFile, Input),
    ce_code_quote(InputFile, QFile),
    format(atom(Env), 'export BUGYGUARD_INPUT_FILE=~w && ', [QFile]),
    ce_command(Cwd, Env, Runner, Exit, Codes),
    ce_text(Codes, Whole),
    ce_map_invariants(Invariants, Whole, Faults),
    findall(Id, member(json([invariant-Id|_]), Faults), Ids),
    ce_tail_atom(Codes, 700, Log).

%% A command of the spec in DIR, its exit status and its output. It runs in a
%% shell of its own, so a comment or an open quote in it ends with it.
ce_command(Dir, Env, Cmd, Exit, Codes) :-
    ce_code_quote(Dir, QDir),
    wp_closed_cmd(Cmd, Closed),
    format(atom(Full), '( cd ~w && ~w~w ) 2>&1', [QDir, Env, Closed]),
    catch(proc_run(Full, 120000, Codes, Exit0), _, ( Codes = [], Exit0 = 127 )),
    ( integer(Exit0) -> Exit = Exit0 ; Exit = 127 ).

%% An atom ends at a NUL byte: a log goes on after it.
ce_text(Codes, Text) :-
    ( memberchk(0, Codes) -> findall(C, ( member(C, Codes), C =\= 0 ), Cs) ; Cs = Codes ),
    atom_codes(Text, Cs).

ce_reduce_loop(List, Case, Failure, Minimal, A0, A, Steps) :-
    ce_shrink_pass(List, Case, Failure, Choice, N),
    A1 is A0 + N,
    (   Choice == none
    ->  Minimal = List, A = A1, Steps = [final(List, N)]
    ;   Steps = [shrink(List, Choice, N)|Steps1],
        ce_reduce_loop(Choice, Case, Failure, Minimal, A1, A, Steps1)
    ).

%% A smaller input counts only where the failure is the same one. The first
%% one is taken: to run the others too would be a run for each pair of lines.
ce_shrink_pass(List, Case, Failure, Choice, N) :-
    findall(Cand, ce_remove_one(List, Cand), Cands),
    ce_first_alike(Cands, Case, Failure, Choice, 0, N).

ce_first_alike([], _, _, none, N, N).
ce_first_alike([Cand|Cands], Case, Failure, Choice, N0, N) :-
    ce_run_case(Case, Cand, CandFailure, _), N1 is N0 + 1,
    (   CandFailure == Failure -> Choice = Cand, N = N1
    ;   ce_first_alike(Cands, Case, Failure, Choice, N1, N)
    ).

ce_remove_one(List, Candidate) :-
    length(List, N), N > 0,
    between(1, N, I),
    ce_remove_at(I, List, Candidate).
ce_remove_at(1, [_|T], T) :- !.
ce_remove_at(I, [H|T], [H|R]) :- I > 1, I1 is I - 1, ce_remove_at(I1, T, R).

ce_atom_invariants(Is, Rows) :-
    ce_need(( is_list(Is), forall(member(I, Is), I = json(_)) ), 'invariants must be a list of objects'),
    findall(json([id-Id, statement-St, symptom-Sy]),
            ( member(I, Is), ce_field(I, id, '', Id),
              ce_field(I, statement, '', St), ce_field(I, symptom, '', Sy) ),
            Rows).

ce_map_invariants([], _, []).
ce_map_invariants([json([id-Id, statement-St, symptom-Sy])|Is], Log,
                  [json([invariant-Id, statement-St, symptom-Sy])|Rows]) :-
    Sy \== '',
    sub_atom(Log, _, _, _, Sy), !,
    ce_map_invariants(Is, Log, Rows).
ce_map_invariants([_|Is], Log, Rows) :- ce_map_invariants(Is, Log, Rows).

%% ce_try_repair(+Repair, +I, +FaultIds, +Out, -Try): the repair in a copy of
%% its repository. Try is try(Row, Next): Next is apply(Repo, Ops, Cmds, Dir)
%% where a repair that passed is to change the repository itself, else none.
%% The run names the directory, not the repair's id.
ce_try_repair(R, I, FaultIds, Out, try(Row, Next)) :-
    ce_field(R, id, '', Id), ce_field(R, invariant, '', Inv),
    ce_field(R, description, '', Desc), ce_field(R, repo, '', Repo),
    ( catch(wp_switch(R, dry_run, true, Dry0), _, fail) -> DryRun = Dry0 ; DryRun = true ), ce_bool(DryRun, DryJ),
    ce_field(R, test_cmd, '', TestCmd0), ce_commands([TestCmd0], TestCmds),
    ( TestCmds = [TestCmd] -> true ; TestCmd = '' ),
    ce_list(R, regression_cmds, Reg0), ce_commands(Reg0, RegCmds),
    ce_list(R, operations, Ops),
    ce_list(R, replacement_candidates, Cands),
    format(atom(Dir), '~w/repair/~d', [Out, I]),
    (   ce_repair_fault(R, Inv, FaultIds, Repo, Ops, Cands, TestCmd, RegCmds, Why)
    ->  Mode = none, N = 0, More = [], Trial = trial(false, [], Fields), ce_no_trial(Why, Fields)
    ;   Cands \== []
    ->  Mode = 'reasoning-search',
        ce_search_repair(R, Repo, Cands, TestCmd, RegCmds, Dir, N, More, Trial)
    ;   Mode = explicit, N = 1, More = [],
        ce_trial(Repo, Ops, TestCmd, RegCmds, Dir, Trial)
    ),
    Trial = trial(Pass, Tried, RowFields),
    append([[id-Id, invariant-Inv, description-Desc, repo-Repo,
             dry_run-DryJ, mode-Mode, trials-N, applied- @(false)], More, RowFields], Ps),
    Row = json(Ps),
    (   Pass == true, DryRun == false
    ->  append(TestCmds, RegCmds, Cmds), Next = apply(Repo, Tried, Cmds, Dir)
    ;   Next = none
    ).

ce_repair_fault(R, _, _, _, _, _, _, _, 'the repair is no object') :- R \= json(_), !.
ce_repair_fault(R, _, _, _, _, _, _, _, Why) :-
    catch(( wp_switch(R, dry_run, true, _), fail ), wp_bad_switch(Why), true), !.
%% A command that is given and not run would be a test that nobody misses.
ce_repair_fault(json(Ps), _, _, _, _, _, _, _, Why) :-
    member(K, [operations, replacement_candidates, regression_cmds]),
    memberchk(K-V, Ps), V \== @(null), \+ is_list(V), !,
    format(atom(Why), '~w must be a list', [K]).
ce_repair_fault(_, _, _, _, [_|_], [_|_], _, _, 'the repair has operations and replacement_candidates: one of the two') :- !.
ce_repair_fault(_, Inv, FaultIds, _, _, _, _, _, 'the failure does not map to the invariant of the repair') :-
    \+ memberchk(Inv, FaultIds), !.
ce_repair_fault(_, _, _, '', _, _, _, _, 'the repair names no repo') :- !.
ce_repair_fault(_, _, _, _, [], [], _, _, 'the repair has no operations and no replacement_candidates') :- !.
ce_repair_fault(_, _, _, _, _, _, '', [], 'no test_cmd and no regression_cmds: nothing tests the repair').

ce_no_trial(Why, [pass- @(false), transformation_pass- @(false), patch-'',
                  apply_check- @(null), regressions-[], regression_pass- @(null),
                  error-Why]).

%% Each candidate text is tried in a copy of its own; the first that passes
%% is selected.
ce_search_repair(R, Repo, Cands, TestCmd, RegCmds, Dir, N, More, Trial) :-
    ce_field(R, file, '', File),
    wp_json_get(R, start_line, 0, Start), wp_json_get(R, end_line, 0, End),
    R = json(Ps), findall(K-V, ( member(K, [expected_text, expected_sha256]), memberchk(K-V, Ps) ), Given),
    (   File \== '', integer(Start), integer(End), Start > 0, End >= Start
    ->  findall(Cand-T,
                ( nth1(I, Cands, Cand),
                  format(atom(TDir), '~w/trial-~d', [Dir, I]),
                  Op = json([kind-replace_range, file-File, start_line-Start,
                             end_line-End, replacement-Cand|Given]),
                  ce_trial(Repo, [Op], TestCmd, RegCmds, TDir, T)
                ),
                Ts),
        findall(json([trial-I1, candidate-C1|F1]), nth1(I1, Ts, C1-trial(_, _, F1)), Trials),
        length(Trials, N),
        (   member(Selected-Trial0, Ts), Trial0 = trial(true, _, _)
        ->  Trial = Trial0
        ;   Selected = '', Ts = [_-trial(_, _, F2)|_], memberchk(error-E2, F2),
            format(atom(Why), 'no candidate passes; the first: ~w', [E2]),
            ce_no_trial(Why, Fields), Trial = trial(false, [], Fields)
        )
    ;   N = 0, Trials = [], Selected = '',
        ce_no_trial('search repair needs file, start_line/end_line and replacement_candidates', Fields),
        Trial = trial(false, [], Fields)
    ),
    More = [candidates-Cands, trials_rows-Trials, selected_candidate-Selected].

%% ce_trial(...): the operations in a copy of the repository, then the
%% regression commands there. Trial is trial(Pass, Ops, Fields): Ops with the
%% digest that each found, so that they apply to the same text alone.
ce_trial(Repo, Ops, TestCmd, RegCmds, Dir, trial(Pass, Tried, Fields)) :-
    ce_transform(Repo, @(true), Ops, TestCmd, 120000, Dir, TPass, TQ),
    wp_json_get(TQ, patch, json([]), PJ),
    wp_json_get(PJ, path, '', PatchPath),
    wp_json_get(PJ, apply_check, @(null), ApplyJ),
    wp_json_get(TQ, work_repo, '', WorkRepo),
    wp_json_get(TQ, error, '', TError),
    ( TPass == true -> ce_run_regressions(RegCmds, WorkRepo, RegRows, RegPass) ; RegRows = [], RegPass = none ),
    (   TPass == true, RegPass \== false
    ->  Pass = true, Error = '',
        wp_json_get(TQ, transformations, json([]), TJ), wp_json_get(TJ, operations, [], OpRows),
        ce_pinned(Ops, OpRows, Tried)
    ;   Pass = false, Tried = [],
        (   TPass == true
        ->  once(( member(RegRow, RegRows), wp_json_get(RegRow, pass, @(true), @(false)) )),
            wp_json_get(RegRow, command, '', RegCmd), wp_json_get(RegRow, exit, 0, RegExit),
            format(atom(Error), 'the regression command failed with exit ~w: ~w', [RegExit, RegCmd])
        ;   Error = TError
        )
    ),
    ce_bool(Pass, PassJ), ce_bool(TPass, TPassJ), ce_bool(RegPass, RegPassJ),
    Fields = [pass-PassJ, transformation_pass-TPassJ,
              patch-PatchPath, apply_check-ApplyJ,
              regressions-RegRows, regression_pass-RegPassJ, error-Error].

ce_pinned([], [], []).
ce_pinned([json(Ps)|Ops], [Row|Rows], [json(Qs)|Pinned]) :-
    (   memberchk(expected_sha256-_, Ps) -> Qs = Ps
    ;   wp_json_get(Row, expected_sha256, '', Sha), Qs = [expected_sha256-Sha|Ps]
    ),
    ce_pinned(Ops, Rows, Pinned).

%% What stood its trial changes the repository itself, with all its commands
%% as the test and those of the repairs that this repository has already:
%% repo_transform.pl takes the change back where one of them fails. Each
%% command has the time that it had in the trial.
ce_apply_repairs([], _, []).
ce_apply_repairs([try(Row0, Next)|Ts], Done, [Row|Rows]) :-
    (   Next = apply(Repo, Ops, Own, Dir)
    ->  findall(C, ( member(done(Repo0, Cs), Done), wp_same_dir(Repo0, Repo), member(C, Cs) ), Before),
        append(Own, Before, Cmds), length(Cmds, N), Ms is N * 120000,
        findall(S, ( member(C1, Cmds), ce_code_quote(C1, Q), format(atom(S), 'sh -c ~w', [Q]) ), Ss),
        atomic_list_concat(Ss, ' && ', TestCmd),
        wp_file(Dir, applied, ADir),
        ce_transform(Repo, @(false), Ops, TestCmd, Ms, ADir, Pass, TQ),
        wp_json_get(TQ, error, '', Error0), ce_bool(Pass, PassJ),
        ( ( Pass == true ; Before == [] ) -> Error = Error0 ; atom_concat('with the repairs before it: ', Error0, Error) ),
        wp_json_replace(Row0, error, Error, Row1), wp_json_replace(Row1, applied, PassJ, Row2),
        wp_json_replace(Row2, pass, PassJ, Row),
        ( Pass == true -> Done1 = [done(Repo, Own)|Done] ; Done1 = Done )
    ;   Row = Row0, Done1 = Done
    ),
    ce_apply_repairs(Ts, Done1, Rows).

ce_transform(Repo, DryJ, Ops, TestCmd, Ms, Dir, Pass, Quality) :-
    TransSpec = json([repo-Repo, dry_run-DryJ, operations-Ops, test_cmd-TestCmd]),
    workflow_repo_transform_run(TransSpec, [out(Dir), test_timeout(Ms)], wp_report(Pass, Quality, _, _, _, _)).

%% Pass is none where no command is given: nothing was run.
ce_run_regressions([], _, [], none) :- !.
ce_run_regressions(Cmds, WorkRepo, Rows, Pass) :-
    findall(Row, ( member(Cmd, Cmds), ce_regression_one(Cmd, WorkRepo, Row) ), Rows),
    ( member(R, Rows), wp_json_get(R, pass, @(false), @(false)) -> Pass = false ; Pass = true ).

ce_regression_one(Cmd, WorkRepo, Row) :-
    ce_command(WorkRepo, '', Cmd, Exit, Codes),
    ( Exit =:= 0 -> Pass = true ; Pass = false ),
    ce_bool(Pass, PassJ),
    ce_tail_atom(Codes, 400, Tail),
    Row = json([command-Cmd, dir-WorkRepo, exit-Exit, pass-PassJ,
                log_tail-Tail, runner-'regression-command']).

ce_bool(true, @(true)) :- !.
ce_bool(false, @(false)) :- !.
ce_bool(none, @(null)) :- !.
ce_bool(X, X).
%% A field as a text, the default where it is null or not there.
ce_field(Json, Key, Default, Text) :-
    (   Json = json(Ps), memberchk(Key-V, Ps), V \== @(null) -> ce_atom(V, Text)
    ;   Text = Default
    ).
ce_list(Json, Key, List) :-
    ( Json = json(Ps), memberchk(Key-V, Ps), is_list(V) -> List = V ; List = [] ).
%% The commands of a list that are more than blanks: an empty one tests
%% nothing, and the shell says that it passed.
ce_commands(Cs0, Cs) :-
    findall(C, ( member(C0, Cs0), ce_atom(C0, C), atom_codes(C, Codes),
                 once(( member(X, Codes), X > 32 )) ), Cs).
ce_atom_list([], []).
ce_atom_list([X|Xs], [A|As]) :- ce_atom(X, A), ce_atom_list(Xs, As).
ce_atom(X, A) :-
    ( atom(X) -> A = X ; string(X) -> atom_string(A, X) ; format(atom(A), '~w', [X]) ).
ce_abs(P, A) :-
    ( sub_atom(P, 0, 1, _, '/') -> A = P
    ; working_directory(Cwd, Cwd),
      ( Cwd == '/' -> atom_concat('/', P, A) ; atom_concat(Cwd, '/', C1), atom_concat(C1, P, A) )
    ).
ce_code_quote(A, Q) :- codegen_shell_quote(A, Q).
ce_tail_atom(Codes, Max, Atom) :-
    wp_tail_codes(Codes, Max, TailCodes),
    atom_codes(A0, TailCodes),
    ( catch(( atom_string(A0, S), split_string(S, "", " \t\r\n", [T0]), atom_string(Atom, T0) ), _, fail)
    -> true ; Atom = A0 ).
ce_error_text(ce_error(M), M) :- !.
ce_error_text(wp_bad_paths(M), M) :- !.
ce_error_text(E, M) :- format(atom(M), '~q', [E]).

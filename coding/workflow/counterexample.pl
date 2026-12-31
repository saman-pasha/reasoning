%% coding/workflow/counterexample.pl -- counterexample reduction, fault to
%% invariant mapping and reasoning-owned repair candidate execution.
%%
%%     workflow_counterexample_run(+Spec, +Options, -Report)
%%
%% The runner sees candidate input in BUGYGUARD_INPUT_FILE and exits non-zero
%% while the failure reproduces. Reduction greedily removes elements while
%% preserving failure; the failure log maps to declared invariants; repair
%% candidates run through repo_transform.pl with no model-written patch.

:- use_module('coding/workflow/prompt_workflow.pl').
:- use_module('coding/workflow/repo_transform.pl').
:- use_module(library(json)).
:- use_module(library(os)).
:- use_module(library(process)).

workflow_counterexample_run(Spec, Options, Report) :-
    get_time(T0),
    catch(ce_run(Spec, Options, T0, Report), ce_error(Msg),
          ce_fail_report(Spec, Options, T0, Msg, Report)).

ce_run(Spec, Options, T0, Report) :-
    Spec = json(_),
    wp_json_get(Spec, id, 'CE-1', Id0), ce_atom(Id0, Id),
    wp_json_get(Spec, runner, '', Runner0), ce_atom(Runner0, Runner), Runner \== '',
    wp_json_get(Spec, cwd, '', Cwd0), ce_atom(Cwd0, CwdA),
    ( CwdA == '' -> Cwd = '.' ; ce_abs(CwdA, Cwd) ),
    wp_json_get(Spec, input, [], Input0), is_list(Input0),
    ce_atom_list(Input0, Input), Input \== [],
    wp_json_get(Spec, out, '', Out0), wp_opt(Options, out, '', OutOpt0),
    ( Out0 \== '' -> OutRaw = Out0 ; OutOpt0 \== '' -> OutRaw = OutOpt0 ; OutRaw = '' ),
    ( OutRaw == '' -> get_time(Tt), Ti is round(Tt), format(atom(Out), 'coding/workflow/runs/counterexample-~d', [Ti])
    ; ce_abs(OutRaw, Out) ),
    wp_ensure_dir(Out),
    wp_file(Out, 'candidate-input.txt', InputFile),
    ce_write_input(InputFile, Input),
    ce_run_runner(Runner, Cwd, InputFile, InitialExit, InitialLog),
    ( InitialExit =\= 0 -> true
    ; throw(ce_error('initial input does not reproduce failure')) ),
    ce_reduce_loop(Input, Runner, Cwd, InputFile, Minimal, 0, Trials, Steps),
    last(Steps, final(_, FinalTries)),
    ce_write_input(InputFile, Minimal),
    ce_run_runner(Runner, Cwd, InputFile, MinExit, MinLog),
    ( MinExit =\= 0 -> true
    ; throw(ce_error('reduced input no longer reproduces failure')) ),
    length(Minimal, NMinimal),
    MinimalOk = true,
    wp_json_get(Spec, invariants, [], Inv0),
    ce_atom_invariants(Inv0, Invariants),
    ce_map_invariants(Invariants, MinLog, Faults),
    length(Faults, NFaults),
    findall(IId, ( member(json([invariant-IId|_]), Faults) ), FaultIds),
    wp_json_get(Spec, repairs, [], Repairs),
    findall(RepairRow,
            ( member(R, Repairs), R = json(_),
              ce_try_repair(R, FaultIds, Out, RepairRow)
            ),
            RepairRows),
    length(RepairRows, NRepairs),
    findall(1, ( member(RepairRow, RepairRows),
                 wp_json_get(RepairRow, pass, @(false), @(true)) ), Sel),
    length(Sel, NPass),
    ( Repairs == [] -> RepairReq = false ; RepairReq = true ),
    ( MinimalOk == true, NFaults > 0, ( RepairReq == false ; NPass > 0 ) -> Pass = true
    ; Pass = false ),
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
                    diagnosis-DiagJson, repairs-RepairsJson, error-'']),
    wp_write_json_file(Out, 'counterexample.json', CeJson),
    wp_write_json_file(Out, 'diagnosis.json', DiagJson),
    wp_write_json_file(Out, 'repairs.json', RepairsJson),
    wp_write_json_file(Out, 'report.json', Quality),
    get_time(T1), Sec0 is T1 - T0, Sec is round(Sec0 * 1000) / 1000,
    Report = wp_report(Pass, Quality, Zero, counterexample, Sec, Out).

ce_fail_report(Spec, Options, T0, Msg, Report) :-
    wp_json_get(Spec, id, 'CE-1', Id0), catch(ce_atom(Id0, Id), _, Id = 'CE-1'),
    wp_json_get(Spec, out, '', Out0), wp_opt(Options, out, '', OutOpt0),
    ( Out0 \== '' -> OutRaw = Out0 ; OutOpt0 \== '' -> OutRaw = OutOpt0 ; OutRaw = '' ),
    ( OutRaw == '' -> Out = '' ; catch(ce_abs(OutRaw, Out), _, Out = '') ),
    ( Out \== '' -> catch(wp_ensure_dir(Out), _, true) ; true ),
    Quality = json([pass- @(false), kind-'counterexample-diagnosis', id-Id, error-Msg]),
    ( Out \== '' -> catch(wp_write_json_file(Out, 'report.json', Quality), _, true) ; true ),
    get_time(T1), Sec0 is T1 - T0, Sec is round(Sec0 * 1000) / 1000,
    Zero = json([calls-0, prompt_tokens-0, completion_tokens-0, seconds-0]),
    Report = wp_report(false, Quality, Zero, counterexample, Sec, Out).

ce_steps_json([], []).
ce_steps_json([shrink(From, To, N)|Ss],
              [json([kind-shrink, from-From, to-To, trials-N])|Rows]) :-
    ce_steps_json(Ss, Rows).
ce_steps_json([final(Min, N)|Ss],
              [json([kind-final, input-Min, trials-N])|Rows]) :-
    ce_steps_json(Ss, Rows).

ce_write_input(File, Input) :-
    findall(Codes, ( member(X, Input), atom_concat(X, '\n', T), atom_codes(T, Codes) ), Chunks),
    append(Chunks, All), write_file_from_codes(File, All).

ce_run_runner(Runner, Cwd, InputFile, Exit, Log) :-
    ce_code_quote(Cwd, QDir), ce_code_quote(InputFile, QFile),
    format(atom(Full), '( cd ~w && BUGYGUARD_INPUT_FILE=~w ~w ) 2>&1',
           [QDir, QFile, Runner]),
    catch(proc_run(Full, 120000, Codes, Exit0), _, Exit0 = 127),
    ( integer(Exit0) -> Exit = Exit0 ; Exit = 127 ),
    ce_tail_atom(Codes, 700, Log).

ce_reduce_loop(List, Runner, Cwd, File, Minimal, A0, A, Steps) :-
    ce_shrink_pass(List, Runner, Cwd, File, Choice, N),
    A1 is A0 + N,
    (   Choice == none
    ->  Minimal = List, A = A1, Steps = [final(List, N)]
    ;   Steps = [shrink(List, Choice, N)|Steps1],
        ce_reduce_loop(Choice, Runner, Cwd, File, Minimal, A1, A, Steps1)
    ).

ce_shrink_pass(List, Runner, Cwd, File, Choice, N) :-
    findall(cand(Cand, Exit),
            ( ce_remove_one(List, Cand),
              ce_write_input(File, Cand),
              ce_run_runner(Runner, Cwd, File, Exit, _)
            ),
            Rows),
    length(Rows, N),
    ( member(cand(Cand, Exit), Rows), Exit =\= 0 -> Choice = Cand ; Choice = none ).

ce_remove_one(List, Candidate) :-
    length(List, N), N > 0,
    between(1, N, I),
    ce_remove_at(I, List, Candidate).
ce_remove_at(1, [_|T], T) :- !.
ce_remove_at(I, [H|T], [H|R]) :- I > 1, I1 is I - 1, ce_remove_at(I1, T, R).

ce_atom_invariants([], []).
ce_atom_invariants([I|Is], [json([id-Id, statement-St, symptom-Sy])|Rows]) :-
    I = json(_),
    wp_json_get(I, id, '', Id0), ce_atom(Id0, Id),
    wp_json_get(I, statement, '', St0), ce_atom(St0, St),
    wp_json_get(I, symptom, '', Sy0), ce_atom(Sy0, Sy),
    ce_atom_invariants(Is, Rows).

ce_map_invariants([], _, []).
ce_map_invariants([json([id-Id, statement-St, symptom-Sy])|Is], Log,
                  [json([invariant-Id, statement-St, symptom-Sy])|Rows]) :-
    Sy \== '',
    sub_atom(Log, _, _, _, Sy), !,
    ce_map_invariants(Is, Log, Rows).
ce_map_invariants([_|Is], Log, Rows) :- ce_map_invariants(Is, Log, Rows).

ce_try_repair(R, FaultIds, Out, Row) :-
    wp_json_get(R, id, '', Id0), ce_atom(Id0, Id),
    wp_json_get(R, invariant, '', Inv0), ce_atom(Inv0, Inv),
    wp_json_get(R, description, '', Desc0), ce_atom(Desc0, Desc),
    wp_json_get(R, repo, '', Repo0), ce_atom(Repo0, Repo),
    wp_json_get(R, dry_run, @(true), DryJ),
    wp_json_get(R, operations, [], Ops),
    wp_json_get(R, replacement_candidates, [], ReplCands0), ce_atom_list(ReplCands0, ReplCands),
    wp_json_get(R, test_cmd, '', TestCmd0), ce_atom(TestCmd0, TestCmd),
    wp_json_get(R, regression_cmds, [], Reg0), ce_atom_list(Reg0, RegCmds),
    (   memberchk(Inv, FaultIds), Repo \== '',
        ( ( is_list(Ops), Ops \== [] ) ; ( is_list(ReplCands), ReplCands \== [] ) )
    ->  wp_file(Out, 'repair', RBase),
        atom_concat(RBase, '/', RBase1), atom_concat(RBase1, Id, RepairOut),
        (   is_list(ReplCands), ReplCands \== []
        ->  wp_json_get(R, file, '', File0), ce_atom(File0, File),
            wp_json_get(R, start_line, 0, Start0),
            wp_json_get(R, end_line, 0, End0),
            ( integer(Start0), integer(End0) -> Start = Start0, End = End0
            ; Start = 0, End = 0 ),
            ce_search_repair(Id, Inv, Desc, Repo, DryJ, File, Start, End,
                             ReplCands, TestCmd, RegCmds, RepairOut, Row)
        ;   ce_do_transform(Repo, DryJ, Ops, TestCmd, RepairOut,
                             TPass, PatchPath, ApplyJ, TransformPassJ, WorkRepo),
            ( TPass == true -> ce_run_regressions(RegCmds, WorkRepo, RepairOut, RegRows, RegPass)
            ; RegRows = [], RegPass = false ),
            ( TPass == true, RegPass == true -> Pass = true ; Pass = false ),
            ce_bool(Pass, PassJ), ce_bool(RegPass, RegPassJ),
            Row = json([id-Id, invariant-Inv, description-Desc, repo-Repo,
                        dry_run-DryJ, mode-explicit, trials-1, pass-PassJ,
                        transformation_pass-TransformPassJ,
                        patch-PatchPath, apply_check-ApplyJ,
                        regressions-RegRows, regression_pass-RegPassJ,
                        error-''])
        )
    ;   Row = json([id-Id, invariant-Inv, description-Desc, repo-Repo,
                    dry_run-DryJ, mode-none, trials-0, pass- @(false),
                    patch-'', apply_check- @(false), regressions-[],
                    regression_pass- @(false),
                    error-'invariant not mapped or repair spec incomplete'])
    ).

ce_search_repair(Id, Inv, Desc, Repo, DryJ, File, Start, End,
                 ReplCands, TestCmd, RegCmds, RepairOut, Row) :-
    ( File \== '', Start > 0, End >= Start, ReplCands \== [] -> SpecOk = true ; SpecOk = false ),
    (   SpecOk == true
    ->  findall(Trial,
                ( nth1(I, ReplCands, Cand),
                  format(atom(TDir), '~w/trial-~w', [RepairOut, I]),
                  Op = json([kind-replace_range, file-File, start_line-Start,
                             end_line-End, replacement-Cand]),
                  ce_do_transform(Repo, DryJ, [Op], TestCmd, TDir,
                                  TPass, PatchPath, ApplyJ, TransformPassJ, WorkRepo),
                  ( TPass == true -> ce_run_regressions(RegCmds, WorkRepo, TDir, RegRows, RegPass)
                  ; RegRows = [], RegPass = false ),
                  ( TPass == true, RegPass == true -> TrialPass = true ; TrialPass = false ),
                  ce_bool(TrialPass, TrialPassJ),
                  ce_bool(RegPass, RegPassJ),
                  Trial = json([trial-I, candidate-Cand, pass-TrialPassJ,
                                transformation_pass-TransformPassJ,
                                patch-PatchPath, apply_check-ApplyJ,
                                regressions-RegRows, regression_pass-RegPassJ])
                ),
                Trials),
        length(Trials, NTrials),
        ( member(Trial, Trials), wp_json_get(Trial, pass, @(false), @(true)), !,
          Selected = Trial, SelPass = true
        ; Selected = json([pass- @(false), candidate-'', patch-'',
                           apply_check- @(false), regressions-[], regression_pass- @(false)]),
          SelPass = false
        ),
        ce_bool(SelPass, SelPassJ),
        wp_json_get(Selected, candidate, '', SelCand),
        wp_json_get(Selected, patch, '', SelPatch),
        wp_json_get(Selected, apply_check, @(false), SelApply),
        wp_json_get(Selected, regressions, [], SelRegs),
        wp_json_get(Selected, regression_pass, @(false), SelRegPass),
        Row = json([id-Id, invariant-Inv, description-Desc, repo-Repo,
                    dry_run-DryJ, mode-'reasoning-search', trials-NTrials,
                    candidates-ReplCands, trials_rows-Trials,
                    selected_candidate-SelCand, pass-SelPassJ,
                    patch-SelPatch, apply_check-SelApply,
                    regressions-SelRegs, regression_pass-SelRegPass,
                    error-''])
    ;   Row = json([id-Id, invariant-Inv, description-Desc, repo-Repo,
                    dry_run-DryJ, mode-'reasoning-search', trials-0,
                    candidates-ReplCands, trials_rows-[], selected_candidate-'',
                    pass- @(false), patch-'', apply_check- @(false),
                    error-'search repair needs file, start_line/end_line and replacement_candidates'])
    ).

ce_do_transform(Repo, DryJ, Ops, TestCmd, RepairOut,
                Pass, PatchPath, ApplyJ, TransformPassJ, WorkRepo) :-
    TransSpec = json([repo-Repo, dry_run-DryJ, operations-Ops, test_cmd-TestCmd]),
    catch(workflow_repo_transform_run(TransSpec, [out(RepairOut)], TR), _, fail),
    TR = wp_report(TPass, TQ, _, _, _, _),
    wp_json_get(TQ, patch, json([]), PJ),
    wp_json_get(PJ, path, '', PatchPath),
    wp_json_get(PJ, apply_check, @(false), ApplyJ),
    wp_json_get(TQ, transformations, json([]), TJ),
    wp_json_get(TJ, pass, @(false), TransformPassJ),
    wp_json_get(TQ, work_repo, '', WorkRepo),
    Pass = TPass.

ce_run_regressions([], _WorkRepo, _Out, [], true).
ce_run_regressions([Cmd|Cmds], WorkRepo, Out, [Row|Rows], Pass) :-
    ce_regression_one(Cmd, WorkRepo, Out, Row, HerePass),
    ce_run_regressions(Cmds, WorkRepo, Out, Rows, RestPass),
    ( HerePass == true, RestPass == true -> Pass = true ; Pass = false ).

ce_regression_one(Cmd, WorkRepo, _Out, Row, Pass) :-
    ce_code_quote(WorkRepo, Q),
    format(atom(Full), '( cd ~w && ~w ) 2>&1', [Q, Cmd]),
    catch(proc_run(Full, 120000, Codes, Exit0), _, Exit0 = 127),
    ( integer(Exit0) -> Exit = Exit0 ; Exit = 127 ),
    ( Exit =:= 0 -> Pass = true ; Pass = false ),
    ce_bool(Pass, PassJ),
    ce_tail_atom(Codes, 400, Tail),
    Row = json([command-Cmd, dir-WorkRepo, exit-Exit, pass-PassJ,
                log_tail-Tail, runner-'regression-command']).

ce_bool(true, @(true)) :- !.
ce_bool(false, @(false)) :- !.
ce_bool(X, X).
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
    length(Codes, N),
    ( N =< Max -> TailCodes = Codes
    ; Skip is N - Max, length(Pre, Skip), append(Pre, TailCodes, Codes) ),
    atom_codes(A0, TailCodes),
    ( catch(( atom_string(A0, S), split_string(S, "", " \t\r\n", [T0]), atom_string(Atom, T0) ), _, fail)
    -> true ; Atom = A0 ).
ce_error_text(ce_error(M), M) :- !.
ce_error_text(E, M) :- format(atom(M), '~q', [E]).

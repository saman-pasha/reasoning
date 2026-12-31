%% coding/workflow/semantic_review.pl -- separate semantic probe reviewer.
%%
%%     workflow_semantic_review_run(+RunDir, +Options, -Report)
%%
%% Unlike the closure reviewer (coding/workflow/review.pl), which checks that a
%% run's claims agree with its saved artifacts, this reviewer executes new
%% probes or re-runs external tests/acceptance against the actual result. It
%% writes semantic_review.json and reports an honest status:
%% adversarially_reviewed (new probes agree and external tests pass),
%% externally_verified (repository tests/acceptance pass, no generated probes),
%% consistent_only (new probes agree but no independent external oracle),
%% not_verified, or rejected.
%%
%% Trust is reported separately, never conflated:
%%   independent_execution  this reviewer ran a checker in a fresh process
%%   independent_oracle     an external test/specification outside the
%%                          model-derived IR approved the result
%%   external_acceptance    passed | failed | not_configured (fresh gate)
%% The compatibility field `independent` is an alias of independent_oracle;
%% consistent_only has independent_execution=true, independent_oracle=false
%% and independent=false.

:- use_module('coding/workflow/prompt_workflow.pl').
:- use_module('coding/workflow/manifest.pl').
:- use_module('coding/ir/program.pl').
:- use_module(library(json)).
:- use_module(library(os)).
:- use_module(library(process)).

workflow_semantic_review_run(Dir0, Options, Report) :-
    get_time(T0),
    sem_atom(Dir0, Dir),
    wp_opt(Options, out_file, '', OutOpt0),
    sem_atom_or_empty(OutOpt0, OutOpt),
    ( OutOpt == '' -> OutFile = '' ; OutFile = OutOpt ),
    wp_opt(Options, probe_limit, 24, Limit0),
    ( integer(Limit0), Limit0 > 0 -> Limit = Limit0 ; Limit = 24 ),
    sem_review_dir(Dir, Limit, Status, Pass, Checks, Probes, Risks, Kind,
                   Trust, _ArtifactCompat),
    Trust = sem_trust(IndExec, IndOracle, ExtAccept),
    wp_bool_json(Pass, PassJ),
    wp_bool_json(IndExec, IndExecJ),
    wp_bool_json(IndOracle, IndOracleJ),
    sem_checks_json(Checks, CheckJs),
    get_time(T1),
    Sec0 is T1 - T0,
    Sec is round(Sec0 * 1000) / 1000,
    Artifact0 = json([tool-bugyguard, kind-'semantic-review',
                      run_dir-Dir, target_kind-Kind, status-Status,
                      pass-PassJ, independent-IndOracleJ,
                      independent_execution-IndExecJ,
                      independent_oracle-IndOracleJ,
                      external_acceptance-ExtAccept,
                      checks-CheckJs, probes-Probes,
                      unresolved_risks-Risks,
                      reviewer-prompt_workflow_plus_semantic_review,
                      seconds-Sec]),
    (   OutFile \== ''
    ->  FinalFile = OutFile
    ;   exists_directory(Dir)
    ->  sem_file(Dir, 'semantic_review.json', FinalFile)
    ;   FinalFile = ''
    ),
    wp_json_replace(Artifact0, review_file, FinalFile, ArtifactOut),
    ( FinalFile == '' -> true ; write_sem_json(FinalFile, ArtifactOut) ),
    sem_refresh_manifest(Dir),
    QualityJson = json([pass-PassJ, kind-'semantic-review',
                        run_dir-Dir, target_kind-Kind, status-Status,
                        independent-IndOracleJ,
                        independent_execution-IndExecJ,
                        independent_oracle-IndOracleJ,
                        external_acceptance-ExtAccept,
                        checks-CheckJs,
                        probes-Probes, unresolved_risks-Risks,
                        review_file-FinalFile, seconds-Sec]),
    Zero = json([calls-0, prompt_tokens-0, completion_tokens-0, seconds-Sec]),
    Report = wp_report(Pass, QualityJson, Zero, semantic_review, Sec, Dir).

sem_refresh_manifest(Dir) :-
    sem_file(Dir, 'manifest.json', ManFile),
    (   exists_file(ManFile)
    ->  catch(workflow_manifest_run([dir(Dir), action(create)], _), _, true)
    ;   true
    ).

sem_checks_json([], []).
sem_checks_json([sem_check(Name, Pass, Detail)|Rest], Js) :-
    wp_bool_json(Pass, PJ),
    Js = [json([name-Name, pass-PJ, detail-Detail])|RestJs],
    sem_checks_json(Rest, RestJs).

sem_review_dir(Dir, Limit, Status, Pass, Checks, Probes, Risks, Kind,
               Trust, ArtifactJson) :-
    (   exists_directory(Dir)
    ->  ArtChecks0 = [sem_check('run_directory', true,
                               'run directory exists')]
    ;   ArtChecks0 = [sem_check('run_directory', false,
                               'run directory does not exist')]
    ),
    sem_file(Dir, 'report.json', ReportF),
    sem_file(Dir, 'formal_representation.json', FormalF),
    sem_file(Dir, 'transformations.json', TransF),
    sem_file(Dir, 'tests.json', TestsF),
    sem_file(Dir, 'acceptance.json', AccF),
    sem_file(Dir, 'task.json', TaskF),
    sem_file(Dir, 'apply.json', ApplyF),
    sem_read_json(ReportF, ReportJ, RepOk),
    sem_read_json(FormalF, FormalJ, FormalOk),
    sem_read_json(TransF, TransJ, TransOk),
    sem_read_json(TestsF, TestsJ, TestsOk),
    sem_read_json(AccF, AccJ, AccOk),
    sem_read_json(TaskF, TaskJ, TaskOk),
    sem_read_json(ApplyF, ApplyJ, ApplyOk),
    (   FormalOk == true, TransOk == true
    ->  wp_json_get(FormalJ, program, '', ProgText),
        sem_atom_or_empty(ProgText, ProgAtom),
        ProgAtom \== ''
    ->  Kind = prompt,
        sem_prompt_review(Dir, ProgAtom, FormalJ, TransJ, TestsJ, TestsOk,
                          Limit, ArtChecks0, Status, Pass, Checks,
                          Probes, Risks, Trust, ArtifactJson)
    ;   ( TaskOk == true ; ApplyOk == true ; RepOk == true )
    ->  Kind = repo_task,
        sem_repo_review(ReportJ, RepOk, TaskJ, TaskOk, ApplyJ, ApplyOk,
                        TestsJ, TestsOk, AccJ, AccOk, ArtChecks0,
                        Status, Pass, Checks, Probes, Risks, Trust,
                        ArtifactJson)
    ;   Kind = unknown,
        Checks = [sem_check('artifacts', false,
                            'no readable prompt or repository run artifacts')
                  | ArtChecks0],
        Status = not_verified, Pass = false, Probes = [],
        Risks = ['run artifacts missing or unreadable'],
        Trust = sem_trust(false, false, not_configured),
        ArtifactJson = json([])
    ), !.

sem_prompt_review(Dir, ProgAtom, FormalJ, TransJ, TestsJ, TestsOk,
                  Limit, ArtChecks0, Status, Pass, Checks, Probes, Risks,
                  Trust, ArtifactJson) :-
    (   catch(term_to_atom(Program, ProgAtom), _, fail),
        Program = program(_, _)
    ->  ProgCheck = sem_check('program_ir', true, 'formal program IR read'),
        sem_probe_targets(Dir, Program, FormalJ, TransJ, Limit,
                          ProbeChecks, Probes, Wrongs, RiskRows0,
                          TargetsRun)
    ;   ProgCheck = sem_check('program_ir', false,
                              'formal program IR could not be parsed'),
        ProbeChecks = [], Probes = [], Wrongs = [unreadable_ir],
        RiskRows0 = ['program IR could not be parsed'],
        TargetsRun = 0
    ),
    sem_fresh_external(TestsJ, TestsOk, ExtStatus, FreshExec, ExtDetail,
                       ExtCheck),
    sem_prompt_status(ProgCheck, Wrongs, TargetsRun, ExtStatus,
                      Status, Pass),
    ( TargetsRun > 0 -> IndExec = true ; IndExec = FreshExec ),
    ( ExtStatus == passed -> IndOracle = true ; IndOracle = false ),
    Trust = sem_trust(IndExec, IndOracle, ExtStatus),
    append(ArtChecks0, [ProgCheck|ProbeChecks], Checks0),
    append(Checks0, [ExtCheck,
                     sem_check('independent_execution', IndExec,
                               'reviewer executed probes or external gate'),
                     sem_check('independent_oracle', IndOracle,
                               ExtDetail)], Checks),
    sem_prompt_risks(ProgCheck, Wrongs, TargetsRun, ExtStatus, RiskRows0,
                     Risks),
    ArtifactJson = json([kind-'semantic-review', status-Status,
                         probes-Probes, unresolved_risks-Risks]).

sem_probe_targets(Dir, Program, FormalJ, TransJ, Limit,
                  Checks, Probes, Wrongs, Risks, TargetsRun) :-
    wp_json_get(FormalJ, functions, [], Fns),
    (   Fns = [F0|_], sem_atom_or_empty(F0, F), F \== ''
    ->  ( catch(sem_function_params(Program, F, Params), _, fail) -> true
        ; sem_first_function(Program, F, Params) -> true
        ; Params = none )
    ;   ( catch(sem_first_function(Program, F, Params), _, fail) -> true
        ; F = '', Params = none )
    ),
    (   Params == none
    ->  Checks = [sem_check('new_input_probes', false,
                           'no probeable function found')],
        Probes = [], Wrongs = [no_function],
        Risks = ['no probeable function found'], TargetsRun = 0
    ;   sem_arg_lists(Params, Limit, ArgLists),
        sem_build_calls(Program, F, ArgLists, Calls, Refs, ProbeRows),
        length(Calls, NCalls),
        wp_json_get(TransJ, targets, [], TTargets),
        sem_run_targets(Dir, TTargets, Program, Calls, Refs, TargetRows,
                        Wrongs, TargetsRun),
        sem_make_checks(Checks, NCalls, Wrongs, TargetsRun),
        Probes = json([function-F, call_count-NCalls,
                       calls-ProbeRows, targets-TargetRows]),
        ( Wrongs == [] -> Risks = []
        ; Risks = ['new input probes disagreed with one or more targets']
        )
    ).

sem_make_checks(Checks, NCalls, Wrongs, TargetsRun) :-
    (   NCalls > 0, Wrongs == [], TargetsRun > 0
    ->  Checks = [sem_check('new_input_probes', true,
                           'new deterministic inputs agree with IR across targets')]
    ;   Checks = [sem_check('new_input_probes', false,
                           'new input probes failed or no target was run')]
    ).

sem_function_params(Program, F, Params) :-
    program(_, Defs) = Program,
    ( member(function(F, Ps, _, _), Defs) -> true ; member(function(F, Ps, _, _, _), Defs) ),
    findall(T, member(param(_, T), Ps), Params), Params \== [].
sem_first_function(Program, F, Params) :-
    program(_, Defs) = Program,
    member(function(F, Ps, _, _), Defs),
    findall(T, member(param(_, T), Ps), Params), Params \== [].

sem_arg_lists(Params, Limit, Lists) :-
    maplist(sem_type_values, Params, ValueLists),
    sem_cross_cap(ValueLists, Limit, Lists).

sem_type_values(int, [-1000000000, 1000000000, -5, 2, -1, 0, 1, 7, 1000, -7]).
sem_type_values(float, [-1000000.0, 1000000.0, -1.5, 0.5, 0.0, 2.5]).
sem_type_values(bool, [true, false]).
sem_type_values(string, [A, B, C]) :-
    atom_string(A, ''),
    atom_string(B, a),
    atom_string(C, 'abc').
sem_type_values(list(int), [[], [0], [1, 2, 3], [-1, 0, 1]]).
sem_type_values(list(float), [[], [0.0, 1.5], [-1.0, 0.0, 2.0]]).
sem_type_values(list(string), [[], [S]]) :-
    atom_string(S, a).
sem_type_values(list(T), [[], [V1], [V1, V2]]) :-
    sem_type_values(T, Vs), Vs \== [],
    Vs = [V1|Rest], Rest \= [],
    Rest = [V2|_].

sem_cross_cap([], _, [[]]).
sem_cross_cap([VL|VLs], Limit, Lists) :-
    sem_cross_cap(VLs, Limit, Rest),
    findall([V|R], (member(V, VL), member(R, Rest)), All),
    sem_take(Limit, All, Lists).

sem_take(0, _, []) :- !.
sem_take(_, [], []) :- !.
sem_take(N, [X|Xs], [X|Ys]) :-
    N > 0, N1 is N - 1, sem_take(N1, Xs, Ys).

sem_build_calls(Program, F, ArgLists, Calls, Refs, ProbeRows) :-
    sem_build_calls_(ArgLists, Program, F, 1, Calls, Refs, ProbeRows).

sem_build_calls_([], _, _, _, [], [], []).
sem_build_calls_([Args|ArgLists], Program, F, I, Calls, Refs, ProbeRows) :-
    catch(program_call(Program, F, Args, [steps(1000000)], Outcome), E,
          Outcome = raised(error(E))),
    sem_outcome_text(Outcome, ExpectedText),
    Calls = [I-call(F, Args)|Calls1],
    Refs = [I-Outcome|Refs1],
    ProbeRows = [json([id-I, args-Args, expected-ExpectedText])|Rows1],
    I1 is I + 1,
    sem_build_calls_(ArgLists, Program, F, I1, Calls1, Refs1, Rows1).

sem_outcome_text(value(V), T) :- !, format(atom(T), 'value(~q)', [V]).
sem_outcome_text(raised(K), T) :- !, format(atom(T), 'raised(~q)', [K]).
sem_outcome_text(O, T) :- format(atom(T), '~q', [O]).

sem_target_path(Dir, T, Path) :-
    wp_json_get(T, file, '', File0),
    sem_atom_or_empty(File0, File),
    File \== '', sem_safe_rel(File),
    sem_file(Dir, File, Candidate), exists_file(Candidate),
    sem_within_dir(Dir, Candidate), !,
    Path = Candidate.
sem_target_path(Dir, T, Path) :-
    wp_json_get(T, path, '', Path0),
    sem_atom_or_empty(Path0, PathA),
    PathA \== '', exists_file(PathA),
    sem_within_dir(Dir, PathA), !,
    Path = PathA.
sem_target_path(_Dir, _T, '').

sem_safe_rel(P) :-
    atom(P), P \== '',
    \+ sub_atom(P, 0, 1, _, '/'),
    atomic_list_concat(Parts, '/', P),
    Parts \== [],
    forall(member(Part, Parts), ( Part \== '', Part \== '.', Part \== '..' )),
    \+ sub_atom(P, _, 1, _, '\\').

sem_within_dir(Dir, Path) :-
    atom_string(Dir, DirS), atom_string(Path, PathS),
    (   sub_atom(DirS, _, 1, 0, '/')
    ->  Prefix = DirS
    ;   atom_concat(DirS, '/', Prefix)
    ),
    sub_atom(PathS, 0, _, _, Prefix).

sem_run_targets(_Dir, [], _, _, _, [], [], 0) :- !.
sem_run_targets(Dir, TTargets, Program, Calls, Refs, Rows, Wrongs, RunCount) :-
    findall(Row-WrongsT,
            ( member(T, TTargets),
              wp_json_get(T, target, '', Target),
              wp_json_get(T, path, '', Path0),
              sem_atom_or_empty(Path0, Path),
              wp_json_get(T, ok, @(false), OkJ),
              sem_target_path(Dir, T, Path),
              (   OkJ == @(true), Path \== '', exists_file(Path),
                  memberchk(Target, [python, c, cocolog])
              ->  wp_file_base(Path, Base),
                  wp_verify_written_file(Target, Path, Program, Calls, Refs,
                                         Base, Right, Total, Detail,
                                         WrongsT, TP),
                  ( TP == true -> PassJ = @(true) ; PassJ = @(false) ),
                  Row = json([target-Target, path-Path, pass-PassJ,
                              cases_right-Right, cases_total-Total,
                              detail-Detail])
              ;   Row = json([target-Target, path-Path, pass- @(false),
                              cases_right-0, cases_total-0,
                              detail-'target artifact not available']),
                  WrongsT = ['target artifact not available']
              )
            ),
            RW),
    findall(R, ( member(R-_, RW), R = R ), Rows),
    findall(W, ( member(_-Ws, RW), member(W, Ws) ), Wrongs),
    length(Rows, RunCount).

sem_external_test_status(TestsJ, TestsOk, Status, Check) :-
    (   TestsOk == true
    ->  wp_json_get(TestsJ, configured, @(false), ConfJ),
        wp_json_get(TestsJ, pass, @(false), PassJ),
        (   ConfJ == @(false)
        ->  Status = not_configured,
            Detail = 'no external test command configured',
            CheckPass = false
        ;   PassJ == @(true),
            wp_json_get(TestsJ, status, '', TStat), TStat == passed,
            wp_json_get(TestsJ, exit, -1, TExit), TExit == 0
        ->  Status = passed, Detail = 'external tests passed', CheckPass = true
        ;   Status = failed, Detail = 'external tests failed', CheckPass = false
        )
    ;   Status = not_configured,
        Detail = 'tests.json missing', CheckPass = false
    ),
    ( Status == not_configured
    ->  Check = sem_check('external_tests', true, Detail)
    ;   Check = sem_check('external_tests', CheckPass, Detail)
    ).

sem_prompt_status(ProgCheck, Wrongs, TargetsRun, ExtStatus, Status, Pass) :-
    (   ProgCheck \= sem_check(_, false, _),
        Wrongs == [], TargetsRun > 0
    ->  (   ExtStatus == passed -> Status = adversarially_reviewed, Pass = true
        ;   ExtStatus == failed -> Status = rejected, Pass = false
        ;   Status = consistent_only, Pass = true
        )
    ;   Status = rejected, Pass = false
    ).

sem_prompt_risks(ProgCheck, Wrongs, TargetsRun, ExtStatus, RiskRows0, Risks) :-
    ( ProgCheck = sem_check(_, false, _) -> R1 = ['program IR unreadable'] ; R1 = [] ),
    ( Wrongs == [] -> R2 = [] ; R2 = ['target probes failed'] ),
    ( TargetsRun > 0 -> R3 = [] ; R3 = ['no target probe ran'] ),
    ( ExtStatus == passed -> R4 = []
    ; ExtStatus == not_configured ->
      R4 = ['no external test oracle; probes only check targets against model-derived IR']
    ; R4 = ['external tests failed']
    ),
    append(RiskRows0, R1, A1),
    append(A1, R2, A2), append(A2, R3, A3), append(A3, R4, Risks0),
    sort(Risks0, Risks).

sem_repo_review(_ReportJ, _RepOk, TaskJ, _TaskOk, _ApplyJ, _ApplyOk,
                TestsJ, TestsOk, AccJ, AccOk, ArtChecks0,
                Status, Pass, Checks, Probes, Risks, Trust, ArtifactJson) :-
    sem_repo_workdir(TestsJ, TaskJ, WorkDir),
    sem_repo_gate_checks(TestsJ, TestsOk, AccJ, AccOk, GateChecks),
    (   WorkDir \== '', GateChecks \== []
    ->  sem_run_gate_checks(WorkDir, GateChecks, GateRows, GatePass, GateCount),
        FreshExec = true,
        ( GatePass == true -> FreshStatus = passed, GateDetail = 'fresh external gate passed'
        ; FreshStatus = failed, GateDetail = 'fresh external gate failed or changed result' )
    ;   GateRows = [], GateCount = 0, FreshExec = false,
        FreshStatus = not_configured,
        GateDetail = 'no executable workspace or external gate for fresh execution'
    ),
    IndExec = FreshExec,
    ( FreshStatus == passed -> IndOracle = true ; IndOracle = false ),
    Trust = sem_trust(IndExec, IndOracle, FreshStatus),
    (   FreshExec == true, FreshStatus == passed
    ->  Status = externally_verified, Pass = true
    ;   FreshExec == true, FreshStatus == failed
    ->  Status = rejected, Pass = false
    ;   Status = not_verified, Pass = false
    ),
    ( FreshStatus == passed -> GateCheckPass = true ; GateCheckPass = false ),
    GateCheck = sem_check('external_acceptance', GateCheckPass, GateDetail),
    sem_repo_context(TaskJ, CtxConfJ, CtxCount, CtxPassJ, CtxRows),
    (   FreshStatus == passed, CtxConfJ == @(true),
        CtxPassJ == @(true), CtxCount > 0
    ->  RepoProbesPass = true,
        format(atom(ProbeDetail),
               'fresh repository gate includes ~w task-provided context probe(s)', [CtxCount])
    ;   RepoProbesPass = false,
        ProbeDetail = 'repository task has no passing task-provided context probes'
    ),
    append(ArtChecks0, [GateCheck,
                        sem_check('independent_execution', IndExec,
                                  'reviewer re-ran external gate in a fresh process'),
                        sem_check('independent_oracle', IndOracle, GateDetail),
                        sem_check('repository_probes', RepoProbesPass, ProbeDetail)],
           Checks),
    Probes = json([kind-repository, generated-0,
                   context_probes-json([configured-CtxConfJ, count-CtxCount,
                                        pass-CtxPassJ, checks-CtxRows]),
                   independent_gate-FreshStatus,
                   gate_checks_count-GateCount,
                   gate_rows-GateRows]),
    (   Status == externally_verified, RepoProbesPass == true
    ->  Risks = ['semantic review re-runs repository tests plus task-provided context probes; no model-generated new-input probe oracle']
    ;   Status == externally_verified
    ->  Risks = ['semantic review for repository task re-runs external tests/acceptance; no generated new-input probe oracle']
    ;   Risks = ['repository task lacks freshly passing external tests/acceptance']
    ),
    ArtifactJson = json([kind-'semantic-review', status-Status,
                         probes-Probes, unresolved_risks-Risks]).

sem_repo_context(TaskJ, ConfJ, Count, PassJ, Rows) :-
    wp_json_get(TaskJ, context, json([]), CtxJ),
    wp_json_get(CtxJ, configured, @(false), ConfJ),
    wp_json_get(CtxJ, count, 0, Count),
    wp_json_get(CtxJ, pass, @(false), PassJ),
    wp_json_get(CtxJ, checks, [], CtxChecks),
    is_list(CtxChecks),
    findall(json([name-N, pass-PJ]),
            ( member(C, CtxChecks), C = json(_),
              wp_json_get(C, name, '', N0), sem_atom(N0, N),
              wp_json_get(C, pass, @(false), PJ)
            ), Rows).

sem_repo_workdir(TestsJ, TaskJ, WorkDir) :-
    (   wp_json_get(TestsJ, dir, '', D0), sem_atom_or_empty(D0, D),
        D \== '', exists_directory(D)
    ->  WorkDir = D
    ;   wp_json_get(TaskJ, workspace, '', W0), sem_atom_or_empty(W0, W),
        W \== '', exists_directory(W)
    ->  WorkDir = W
    ;   wp_json_get(TaskJ, work_repo, '', R0), sem_atom_or_empty(R0, R),
        R \== '', exists_directory(R)
    ->  WorkDir = R
    ;   WorkDir = ''
    ).

sem_repo_gate_checks(TestsJ, TestsOk, AccJ, AccOk, Checks) :-
    (   AccOk == true,
        wp_json_get(AccJ, checks, [], AccChecks),
        is_list(AccChecks), AccChecks \== []
    ->  findall(gate_check(Name, Cmd, Expect),
                ( member(C, AccChecks), C = json(_),
                  wp_json_get(C, command, '', Cmd0), sem_atom_or_empty(Cmd0, Cmd),
                  Cmd \== '',
                  wp_json_get(C, name, check, N0), sem_atom(N0, Name),
                  wp_json_get(C, expect_exit, 0, Expect0),
                  ( integer(Expect0) -> Expect = Expect0 ; Expect = 0 )
                ),
                Checks)
    ;   TestsOk == true,
        wp_json_get(TestsJ, configured, @(false), @(true)),
        wp_json_get(TestsJ, command, '', Cmd0),
        sem_atom_or_empty(Cmd0, Cmd), Cmd \== ''
    ->  Checks = [gate_check(test_cmd, Cmd, 0)]
    ;   Checks = []
    ).

sem_run_gate_checks(WorkDir, Checks, Rows, AllPass, Count) :-
    findall(gate_check(Name, Cmd, Expect)-Exit,
            ( member(gate_check(Name, Cmd, Expect), Checks),
              sem_run_gate_command(WorkDir, Cmd, Exit)
            ),
            Pairs),
    length(Pairs, Count),
    findall(json([name-Name, command-Cmd, expect_exit-Expect,
                  exit-Exit, pass-PassJ]),
            ( member(gate_check(Name, Cmd, Expect)-Exit, Pairs),
              ( Exit =:= Expect -> PassJ = @(true) ; PassJ = @(false) )
            ),
            Rows),
    findall(1, ( member(gate_check(_, _, Expect)-Exit, Pairs), Exit =:= Expect ), Ok),
    length(Ok, NOk),
    ( Count > 0, NOk =:= Count -> AllPass = true ; AllPass = false ).

sem_run_gate_command(WorkDir, Cmd, Exit) :-
    codegen_shell_quote(WorkDir, QDir),
    format(atom(Full), '( cd ~w && ~w )', [QDir, Cmd]),
    catch(proc_run(Full, 120000, _Codes, Exit0), _, Exit0 = 127),
    ( integer(Exit0) -> Exit = Exit0 ; Exit = 127 ).

sem_fresh_external(TestsJ, TestsOk, Status, Ran, Detail, Check) :-
    (   TestsOk == true,
        wp_json_get(TestsJ, configured, @(false), ConfJ),
        ConfJ == @(true),
        wp_json_get(TestsJ, command, '', Cmd0),
        sem_atom_or_empty(Cmd0, Cmd), Cmd \== ''
    ->  wp_json_get(TestsJ, dir, '', D0), sem_atom_or_empty(D0, D),
        (   D \== '', exists_directory(D)
        ->  sem_run_gate_command(D, Cmd, Exit),
            Ran = true,
            ( Exit =:= 0 -> Status = passed, Detail = 'external tests re-ran and passed'
            ; Status = failed, Detail = 'external tests re-ran and failed' )
        ;   Ran = false, Status = failed,
            Detail = 'external test command configured but its workspace is unavailable'
        )
    ;   Ran = false, Status = not_configured,
        Detail = 'no external test command configured'
    ),
    (   Status == passed -> CheckPass = true
    ;   Status == not_configured -> CheckPass = true
    ;   CheckPass = false
    ),
    Check = sem_check('external_tests', CheckPass, Detail).

sem_atom(X, A) :-
    ( atom(X) -> A = X ; string(X) -> atom_string(A, X) ; format(atom(A), '~w', [X]) ).
sem_atom_or_empty(X, A) :-
    ( atom(X) -> A = X ; string(X) -> atom_string(A, X) ; A = '' ).

sem_read_json(File, Json, Ok) :-
    (   exists_file(File),
        catch(( read_file_to_codes(File, Codes), atom_codes(A, Codes),
                json_parse(A, Json) ), _, fail)
    ->  Ok = true
    ;   Json = json([]), Ok = false
    ).

sem_file(Dir, Name, Path) :-
    atom_concat(Dir, '/', D1),
    atom_concat(D1, Name, Path).

write_sem_json(File, Json) :-
    wp_ensure_parent_dir(File),
    json_codes(Json, Codes),
    append(Codes, [10], Cs),
    write_file_from_codes(File, Cs).

%% coding/workflow/semantic_review.pl -- separate semantic probe reviewer.
%%
%%     workflow_semantic_review_run(+RunDir, +Options, -Report)
%%
%% Unlike the closure reviewer (coding/workflow/review.pl), which checks that a
%% run's claims agree with its saved artifacts, this reviewer executes new
%% probes or re-runs external tests/acceptance against the actual result. It
%% writes semantic_review.json and reports an honest status:
%% adversarially_reviewed (new probes agree and external tests pass),
%% externally_verified (external tests/acceptance pass, with no new probe),
%% consistent_only (the probes agree but no independent external oracle),
%% not_verified, or rejected. External tests count for the first two only
%% where they give another result without the run's own change.
%%
%% Trust is reported separately, never conflated:
%%   independent_execution  this reviewer ran a checker in a fresh process
%%   independent_oracle     an external test/specification outside the
%%                          model-derived IR approved the result, and does not
%%                          approve the workspace without the change too
%%   external_acceptance    passed | failed | not_configured (fresh gate)
%% The compatibility field `independent` is an alias of independent_oracle;
%% consistent_only has independent_execution=true, independent_oracle=false
%% and independent=false.

:- use_module('coding/workflow/prompt_workflow.pl').
:- use_module('coding/workflow/manifest.pl').
:- use_module('coding/workflow/review.pl').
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
    % a client of the endpoint names the number: its draws must end
    ( integer(Limit0), Limit0 > 0 -> Limit is min(Limit0, 1000) ; Limit = 24 ),
    sem_manifest_state(Dir, ManState),
    (   memberchk(ManState, [mismatch, gone])
    ->  sem_no_review('the run is not the one that was sealed: nothing of it was run',
                      Status0, Pass0, Checks0, Probes, Risks0, Kind, Trust0)
    ;   sem_review_safe(Dir, Limit, Status0, Pass0, Checks0, Probes, Risks0,
                        Kind, Trust0)
    ),
    sem_refuse(ManState, Dir, Status0, Pass0, Checks0, Risks0, Trust0,
               Status, Pass, Checks, Risks, Trust),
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
    % sealed before, and sealed after: what changed since is this review's own
    ( ManState == verified, \+ sem_sealed(Dir, ['review.json']) -> sem_refresh_manifest(Dir) ; true ),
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

%% none, gone, verified, or mismatch: the manifest as it stands before this
%% review.
sem_manifest_state(Dir, State) :-
    sem_file(Dir, 'manifest.json', Man),
    (   ( \+ exists_file(Man) ; wp_other_manifest(Man) )
    ->  ( workflow_manifest_gone(Dir) -> State = gone ; State = none )
    ;   sem_sealed(Dir, ['review.json', 'semantic_review.json']) -> State = verified
    ;   State = mismatch
    ).

sem_sealed(Dir, Ignore) :-
    sem_file(Dir, 'manifest.json', Man),
    catch(workflow_manifest_verify(Dir, Man, Ignore, R), _, fail),
    R = wp_report(true, _, _, _, _, _).

%% A run that did not pass, or whose manifest does not match, is refused
%% whatever the probes and the commands say: a failed run was rolled back or
%% never written, so its tests run against other code.
sem_refuse(ManState, Dir, S0, P0, C0, R0, T0, S, P, C, R, T) :-
    findall(Why, sem_refusal(ManState, Dir, Why), Whys),
    (   Whys == []
    ->  S = S0, P = P0, C = C0, R = R0, T = T0
    ;   S = rejected, P = false, Whys = [Why1|_],
        findall(sem_check('run_passed', false, W), member(W, Whys), Cs),
        findall(K, ( member(K0, C0),
                     ( K0 = sem_check('independent_oracle', _, _)
                     -> K = sem_check('independent_oracle', false, Why1)
                     ;  K = K0 ) ), C1),
        append(C1, Cs, C), append(R0, Whys, R),
        T0 = sem_trust(IE, _, EA), T = sem_trust(IE, false, EA)
    ).

sem_refusal(mismatch, _, 'manifest.json does not match the files of the run').
sem_refusal(gone, _, 'the run was sealed and its manifest.json is gone').
sem_refusal(_, Dir, Why) :- wrv_closure_gone(Dir, _, Why).
sem_refusal(_, Dir, 'report.json, which says whether the run passed, is missing or cannot be read') :-
    wrv_has_file(Dir, ['transformations.json', 'task.json', 'apply.json']), \+ sem_campaign(Dir),
    sem_file(Dir, 'report.json', F), \+ sem_read_json(F, _, true).
sem_refusal(_, Dir, Why) :-
    member(Name-Path, ['task.json'-[pass], 'apply.json'-[pass], 'report.json'-[]]),
    sem_file(Dir, Name, F), sem_read_json(F, J, true),
    \+ ( Name == 'task.json', wrv_has_file(Dir, ['apply.json']) ),     % of an earlier run
    \+ sem_campaign(Dir),
    (   Path == [], wp_json_get(J, quality, none, Q), Q = json(_) -> wp_json_get(Q, pass, @(false), P)
    ;   wp_json_get(J, pass, @(false), P) ),
    P \== @(true),
    format(atom(Why), 'the run itself did not pass (~w)', [Name]).

%% The report.json beside a campaign.json is that of its suite or of an earlier run.
%% The closure review asks for the files in this order too.
sem_campaign(Dir) :-
    \+ wrv_has_file(Dir, ['apply.json', 'task.json']), wrv_has_file(Dir, ['campaign.json']).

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

%% The review has a result, whatever a malformed artifact does to it.
sem_review_safe(Dir, Limit, Status, Pass, Checks, Probes, Risks, Kind, Trust) :-
    (   catch(sem_review_dir(Dir, Limit, Status, Pass, Checks, Probes, Risks,
                             Kind, Trust), E, true)
    ->  (   var(E) -> true
        ;   format(atom(Why), 'the evidence could not be checked: ~w', [E]),
            sem_no_review(Why, Status, Pass, Checks, Probes, Risks, Kind, Trust)
        )
    ;   sem_no_review('the evidence has not the shape of a run', Status, Pass,
                      Checks, Probes, Risks, Kind, Trust)
    ).

sem_no_review(Why, rejected, false, [sem_check('review_error', false, Why)],
              json([]), [Why], unknown, sem_trust(false, false, not_configured)).

sem_review_dir(Dir, Limit, Status, Pass, Checks, Probes, Risks, Kind, Trust) :-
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
    % a directory used again can hold the program of an earlier prompt run
    ( sem_campaign(Dir) -> IsCampaign = true ; IsCampaign = false ),
    ( ( TaskOk == true ; ApplyOk == true ; IsCampaign == true ; wp_json_get(ReportJ, kind, '', bundle) ) -> IsPrompt = false
    ; IsPrompt = true ),
    (   IsPrompt == true, FormalOk == true, TransOk == true,
        wp_json_get(FormalJ, program, '', ProgText),
        sem_atom_or_empty(ProgText, ProgAtom),
        ProgAtom \== ''
    ->  Kind = prompt,
        sem_prompt_review(Dir, ProgAtom, TransJ, TestsJ, TestsOk,
                          Limit, ArtChecks0, Status, Pass, Checks,
                          Probes, Risks, Trust)
    ;   IsPrompt == true, wp_json_get(ReportJ, quality, none, Q), Q \== none
    ->  Kind = prompt, Why = 'the run has no program with its targets to probe',
        Checks = [sem_check('program_ir', false, Why)|ArtChecks0],
        Status = rejected, Pass = false, Probes = json([]), Risks = [Why],
        Trust = sem_trust(false, false, not_configured)
    ;   ( TaskOk == true ; ApplyOk == true ; RepOk == true ), IsCampaign == false
    ->  Kind = repo_task,
        sem_repo_review(Dir, ReportJ, TaskJ, TaskOk, ApplyJ, ApplyOk,
                        TestsJ, TestsOk, AccJ, AccOk, ArtChecks0,
                        Status, Pass, Checks, Probes, Risks, Trust)
    ;   Kind = unknown,
        sem_file(Dir, 'campaign.json', CampF),
        (   exists_file(CampF)
        ->  Risk = 'a campaign is reviewed run by run: name one of its runs/run-N/task-M'
        ;   Risk = 'run artifacts missing or unreadable'
        ),
        Checks = [sem_check('artifacts', false,
                            'no readable prompt or repository run artifacts')
                  | ArtChecks0],
        Status = not_verified, Pass = false, Probes = json([]), Risks = [Risk],
        Trust = sem_trust(false, false, not_configured)
    ), !.

%% The program's text holds its strings in double quotes, which are lists of
%% codes unless the flag says strings.
sem_read_program(ProgAtom, Program) :-
    current_prolog_flag(double_quotes, Old),
    setup_call_cleanup(set_prolog_flag(double_quotes, string),
                       catch(term_to_atom(Program, ProgAtom), _, fail),
                       set_prolog_flag(double_quotes, Old)).

sem_prompt_review(Dir, ProgAtom, TransJ, TestsJ, TestsOk,
                  Limit, ArtChecks0, Status, Pass, Checks, Probes, Risks,
                  Trust) :-
    (   sem_read_program(ProgAtom, Program),
        Program = program(_, _)
    ->  ProgCheck = sem_check('program_ir', true, 'formal program IR read'),
        sem_probe_targets(Dir, Program, TransJ, Limit, ProbeChecks, Probes,
                          Wrongs, RiskRows0, TargetsRun)
    ;   ProgCheck = sem_check('program_ir', false,
                              'formal program IR could not be parsed'),
        ProbeChecks = [], Probes = json([]), Wrongs = [unreadable_ir],
        RiskRows0 = ['program IR could not be parsed'],
        TargetsRun = 0
    ),
    sem_file(Dir, 'report.json', RepF), sem_read_json(RepF, RepJ, _),
    wp_json_get(RepJ, quality, json([]), RepQ), wp_json_get(RepQ, test, json([]), RepTest),
    (   RepTest == TestsJ
    ->  sem_fresh_external(TestsJ, TestsOk, ExtStatus, FreshExec, ExtDetail,
                           ExtCheck)
    ;   ExtStatus = failed, FreshExec = false,
        ExtDetail = 'tests.json is not the test the report recorded; its command was not run',
        ExtCheck = sem_check('external_tests', false, ExtDetail)
    ),
    ( member(sem_check('new_input_probes', true, _), ProbeChecks) -> ProbesOk = true ; ProbesOk = false ),
    wp_json_get(TestsJ, dir, '', TestDir0), sem_atom_or_empty(TestDir0, TestDir),
    sem_repo_gate_checks(TestsJ, TestsOk, json([]), false, TestChecks),
    sem_time_limit(TestsJ, TestMs),
    sem_oracle(ExtStatus, Dir, workspace, TestDir, TestChecks, TestMs, ExtDetail,
               IndOracle, OracleDetail),
    (   ExtStatus == passed, IndOracle == false      % no better than no gate
    ->  GateStatus = not_configured, RiskRows1 = [OracleDetail|RiskRows0]
    ;   GateStatus = ExtStatus, RiskRows1 = RiskRows0
    ),
    wp_json_get(Probes, call_count, 0, NCalls),
    sem_prompt_status(ProgCheck, Wrongs, TargetsRun, NCalls, ProbesOk, GateStatus,
                      Status, Pass),
    ( TargetsRun > 0 -> IndExec = true ; IndExec = FreshExec ),
    Trust = sem_trust(IndExec, IndOracle, ExtStatus),
    append(ArtChecks0, [ProgCheck|ProbeChecks], Checks0),
    sem_execution_check(IndExec, 'reviewer executed probes or external gate', ExecCheck),
    append(Checks0, [ExtCheck, ExecCheck,
                     sem_check('independent_oracle', IndOracle,
                               OracleDetail)], Checks),
    sem_prompt_risks(ProgCheck, Wrongs, TargetsRun, ExtStatus, RiskRows1,
                     Risks).

sem_execution_check(true, Detail, sem_check('independent_execution', true, Detail)).
sem_execution_check(false, _, sem_check('independent_execution', false, 'the reviewer executed nothing')).

sem_probe_targets(Dir, Program, TransJ, Limit, Checks, Probes, Wrongs, Risks,
                  TargetsRun) :-
    sem_functions(Program, Fs),
    (   Fs == []
    ->  Checks = [sem_check('new_input_probes', false,
                           'no probeable function found')],
        Probes = json([]), Wrongs = [no_function],
        Risks = ['no probeable function found'], TargetsRun = 0
    ;   sem_main_function(Program, Fs, Main),
        sem_run_inputs(Dir, Fs, Ran),
        sem_probe_calls(Program, Fs, Main, Ran, Limit, Calls, Refs, ProbeRows),
        length(Calls, NCalls),
        findall(F-O, ( member(I-call(F, As), Calls), sem_input_new(F, As, Ran), memberchk(I-O, Refs) ), News),
        length(News, NNew),
        findall(1, member(_-value(_), Refs), Vs), length(Vs, NValues),
        ( member(Main-value(_), News) -> Proof = true ; Proof = false ),
        wp_json_get(TransJ, targets, [], TTargets),
        sem_run_targets(Dir, TTargets, Program, Calls, Refs, TargetRows,
                        Wrongs, TargetsRun),
        sem_make_checks(Checks, NCalls, NNew, NValues, Proof, Ran, Wrongs, TargetsRun),
        findall(F, member(F-_, Fs), Names),
        Probes = json([function-Main, functions-Names, call_count-NCalls,
                       new_inputs-NNew, value_outcomes-NValues,
                       calls-ProbeRows, targets-TargetRows]),
        ( Wrongs == [] -> Risks = []
        ; sem_first(5, Wrongs, Said),
          Risks = ['new input probes disagreed with one or more targets'|Said]
        )
    ).

%% The first N texts, and how many more there are.
sem_first(N, Texts, Said) :-
    sem_take(N, Texts, First), length(Texts, All), More is All - N,
    (   More > 0
    ->  format(atom(T), 'and ~w more wrong answers', [More]), append(First, [T], Said)
    ;   Said = First
    ).

%% Proof is true where the task's own function has a new input with a value.
sem_make_checks(Checks, NCalls, NNew, NValues, Proof, Ran, Wrongs, TargetsRun) :-
    (   Proof == true, Wrongs == [], TargetsRun > 0
    ->  format(atom(D), '~w new inputs agree with IR across targets, ~w of ~w calls with a value', [NNew, NValues, NCalls]),
        Checks = [sem_check('new_input_probes', true, D)]
    ;   ( Ran == unknown -> Note = '; the run recorded no inputs of its own to tell new ones by' ; Note = '' ),
        format(atom(D), 'no proof by new inputs: ~w calls, ~w new, ~w with a value, ~w targets run~w',
               [NCalls, NNew, NValues, TargetsRun, Note]),
        Checks = [sem_check('new_input_probes', false, D)]
    ).

%% Every function of the program is asked, each with the types and the ranges
%% of its parameters: a helper that the inputs of the task's function do not
%% reach can be wrong too.
sem_functions(program(_, Defs), Fs) :-
    findall(F-Params,
            ( member(function(F, Ps, _, Body), Defs),
              findall(T-R, ( member(param(N, T), Ps), sem_param_range(Body, N, R) ), Params) ),
            Fs).

%% The task's own function: the one the program is named after, else the first
%% that no other one calls (a sheet file may put a helper first, method derive
%% puts the helpers last).
sem_main_function(program(Name, Defs), Fs, Main) :-
    (   memberchk(Name-_, Fs) -> Main = Name
    ;   pls_helpers(program(Name, Defs), Helpers),
        member(Main-_, Fs), \+ memberchk(Main, Helpers) -> true
    ;   Fs = [Main-_|_]
    ).

%% A parameter's range, from the out_of_range tests in the program. The range
%% of a string and of a list is that of its length.
sem_param_range(Body, N, range(Lo, Hi)) :-
    sem_bound(Body, lt, N, Lo), sem_bound(Body, gt, N, Hi).
sem_bound(Body, Op, N, B) :-
    (   member(if(binary(Op, X, L), [raise(out_of_range)], _), Body),
        ( X == var(N) ; X == unary(len, var(N)) ),
        L =.. [_, B0], number(B0) -> B = B0 ; B = any ).

%% The calls of all functions, numbered: Limit in all, half of them for the
%% task's own function where there are others, one at least for each.
sem_probe_calls(Program, Fs, Main, Ran, Limit, Calls, Refs, Rows) :-
    nb_setval(sem_draw, 20270101),
    length(Fs, NF), Half is Limit // 2,
    ( NF =:= 1 -> Own = Limit, Share = 0 ; Own is Limit - Half, Share is max(1, Half // (NF - 1)) ),
    findall(call(F, As)-O,
            ( member(F-Params, Fs), ( F == Main -> N = Own ; N = Share ),
              once(sem_arg_lists(Params, F, Ran, N, ArgLists)),
              sem_outcomes(Program, F, ArgLists, Known), member(As-O, Known) ),
            All),
    findall(I-Call, nth1(I, All, Call-_), Calls),
    findall(I-O, nth1(I, All, _-O), Refs),
    findall(json([id-I, function-F, args-As, expected-Text]),
            ( nth1(I, All, call(F, As)-O), sem_outcome_text(O, Text) ), Rows).

%% Limit inputs at most, every parameter moving: each probe takes a value of
%% each parameter's list by a seeded draw, half of them from the small ones.
%% What the run has run already is left out; where nothing else is left
%% (two bools), its inputs are run again.
sem_arg_lists(Params, F, Ran, Limit, Lists) :-
    maplist(sem_param_values, Params, ValueLists),
    (   memberchk([], ValueLists) -> Lists = []          % a length of 20000
    ;   Tries is Limit * 20,
        findall(Args, ( between(1, Tries, I), maplist(sem_pick(I), ValueLists, Args) ), Raw),
        list_to_set(Raw, Distinct),
        findall(A, ( member(A, Distinct), sem_input_new(F, A, Ran) ), New),
        ( New == [] -> sem_take(Limit, Distinct, Lists) ; sem_take(Limit, New, Lists) )
    ).

sem_pick(I, Vs, V) :-
    length(Vs, L), ( I mod 2 =:= 0 -> M is min(L, 5) ; M = L ),
    sem_draw(M, K), nth0(K, Vs, V).

%% sem_draw(+N, -K): K is one of 0 .. N-1. The draws have a state of their
%% own, which each review begins anew: the process's generator, in the
%% endpoint's server too, is left as it is.
sem_draw(N, K) :-
    nb_getval(sem_draw, S0), S is (S0 * 1103515245 + 12345) mod 2147483648,
    nb_setval(sem_draw, S), K is (S >> 16) mod N.

sem_param_values(bool-_, Vs) :- !, sem_type_values(bool, Vs).
sem_param_values(T-range(Lo, Hi), Vs) :-
    sem_type_values(T, Vs0),
    (   memberchk(T, [int, float])
    ->  findall(E, ( member(B, [Lo, Hi]), number(B), ( T == float -> E is float(B) ; E = B ) ), Ends),
        append(Vs0, Ends, Vs1),
        findall(V, ( member(V, Vs1), sem_inside(V, Lo, Hi) ), Vs2),
        findall(V, ( between(1, 24, _), sem_random(T, Lo, Hi, V) ), Rs)
    ;   findall(V, ( member(V, Vs0), ( string(V) -> string_length(V, L) ; length(V, L) ),
                     sem_inside(L, Lo, Hi) ), Vs2),
        findall(V, ( between(1, 24, _), sem_random_length(Lo, Hi, L), sem_of_length(T, L, V) ), Rs)
    ),
    append(Vs2, Rs, Vs3),
    list_to_set(Vs3, Vs).

sem_inside(V, Lo, Hi) :- ( Lo == any -> true ; V >= Lo ), ( Hi == any -> true ; V =< Hi ).

%% A number of the range, near 0 where the range comes near it.
sem_random(T, Lo, Hi, V) :-
    (   number(Lo), Lo > -1000 -> A = Lo
    ;   number(Hi), Hi < 1000 -> sem_plus(Hi, -2000, A0), ( number(Lo) -> A is max(Lo, A0) ; A = A0 )
    ;   A = -1000
    ),
    sem_plus(A, 2000, B0),
    ( number(Hi) -> B is min(Hi, B0) ; B = B0 ),
    (   T == float -> sem_draw(1001, K), V is A + (B - A) * K / 1000.0
    ;   A1 is ceiling(A), W is max(1, floor(B) - A1 + 1), sem_draw(W, K), V is A1 + K
    ).

%% A + D, or the last int on the way there.
sem_plus(A, D, B) :-
    catch(B is A + D, _, ( D > 0 -> B = 9223372036854775807 ; B = -9223372036854775808 )).

%% A length of the range, 8 above its smallest one at most.
sem_random_length(Lo, Hi, L) :-
    ( number(Lo) -> L0 is max(0, ceiling(Lo)) ; L0 = 0 ), L0 =< 10000,
    ( number(Hi) -> L1 is min(floor(Hi), L0 + 8) ; L1 is L0 + 8 ), L1 >= L0,
    W is L1 - L0 + 1, sem_draw(W, K), L is L0 + K.

sem_of_length(string, N, V) :- !,
    findall(C, ( between(1, N, _), sem_draw(12, K), nth0(K, [97, 98, 99, 122, 65, 90, 48, 57, 32, 39, 45, 233], C) ), Cs),
    string_codes(V, Cs).
sem_of_length(list(T), N, V) :-
    findall(E, ( between(1, N, _), sem_element(T, E) ), V).

sem_element(int, E) :- !, sem_draw(81, K), E is K - 20.
sem_element(float, E) :- !, sem_draw(2000, K), E is (K - 1000) / 100.0.
sem_element(bool, E) :- !, sem_draw(2, K), nth0(K, [true, false], E).
sem_element(T, E) :- sem_draw(4, N), sem_of_length(T, N, E).

%% The inputs the run itself has run (execution.json's `inputs'); unknown for
%% a run made before they were recorded, and where they are not the calls of
%% this program: none is known to be new then.
sem_run_inputs(Dir, Fs, Ran) :-
    sem_file(Dir, 'execution.json', File), sem_read_json(File, J, _),
    wp_json_get(J, inputs, none, Ran0),
    (   is_list(Ran0), Ran0 \== [], \+ ( member(T, Ran0), \+ sem_call_of(Fs, T) )
    ->  Ran = Ran0
    ;   Ran = unknown
    ).
sem_call_of(Fs, T) :-
    atom(T), member(F-_, Fs), format(atom(Head), 'call(~q,', [F]), sub_atom(T, 0, _, _, Head), !.
sem_input_new(F, As, Ran) :-
    is_list(Ran), format(atom(T), '~q', [call(F, As)]), \+ memberchk(T, Ran).

sem_type_values(int, [1, 2, 3, 4, 5, 0, -1, -2, -5, 7, -7, 10, 97, 100, 1000, -1000000000, 1000000000]).
sem_type_values(float, [0.5, 2.5, -1.5, 0.0, 1.0, 7.25, -1000000.0, 1000000.0]).
sem_type_values(bool, [true, false]).
sem_type_values(string, Vs) :-
    findall(S, ( member(A, [abc, '', a, 'two words', '2027', ' ', aab, '\u00e9t\u00e9']), atom_string(A, S) ), Vs).
sem_type_values(list(int), [[], [0], [1, 2, 3], [-1, 0, 1]]).
sem_type_values(list(float), [[], [0.0, 1.5], [-1.0, 0.0, 2.0]]).
sem_type_values(list(string), [[], [S], [T, S]]) :-
    atom_string(a, S),
    atom_string(bc, T).
sem_type_values(list(T), [[], [V1], [V1, V2]]) :-
    sem_type_values(T, Vs), Vs \== [],
    Vs = [V1|Rest], Rest \= [],
    Rest = [V2|_].

sem_take(0, _, []) :- !.
sem_take(_, [], []) :- !.
sem_take(N, [X|Xs], [X|Ys]) :-
    N > 0, N1 is N - 1, sem_take(N1, Xs, Ys).

%% Known has each input of F that has an outcome in 100000 steps. Where none
%% has, the program is a slow one: three inputs then get the million steps
%% that the run itself allows.
sem_outcomes(Program, F, ArgLists, Known) :-
    sem_outcomes(ArgLists, 100000, Program, F, Known0),
    (   Known0 == []
    ->  sem_take(3, ArgLists, Few),
        sem_outcomes(Few, 1000000, Program, F, Known)
    ;   Known = Known0
    ).

sem_outcomes(ArgLists, Steps, Program, F, Known) :-
    findall(As-O,
            ( member(As, ArgLists),
              once(catch(program_call(Program, F, As, [steps(Steps)], O), E,
                         O = raised(error(E)))),
              ( O = value(_) ; O = raised(_) ) ),
            Known).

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

%% One row for each target that was asked, and the number of those that gave
%% answers: a target that is gone, does not compile or stops did not run.
sem_run_targets(Dir, TTargets, Program, Calls, Refs, Rows, Wrongs, RunCount) :-
    findall(r(Row, Ws, Ran),
            ( member(T, TTargets), sem_run_target(Dir, T, Program, Calls, Refs, Row, Ws, Ran) ),
            Rs),
    findall(Row, member(r(Row, _, _), Rs), Rows),
    findall(W, ( member(r(_, Ws, _), Rs), member(W, Ws) ), Wrongs),
    findall(1, member(r(_, _, true), Rs), Ones), length(Ones, RunCount).

%% A target's row is the one of its first file that does not pass, else of
%% the last one. With no call to ask (the program has no outcome) a file that
%% is there has no row.
sem_run_target(Dir, T, Program, Calls, Refs, Row, Wrongs, Ran) :-
    wp_json_get(T, target, '', Target),
    sem_target_files(Dir, T, Files),
    findall(R-Ws, ( member(File, Files), sem_run_file(File, T, Target, Program, Calls, Refs, R, Ws) ), RW),
    (   member(Row-_, RW), \+ wp_json_get(Row, pass, none, @(true)) -> true
    ;   last(RW, Row-_)
    ),
    findall(W, ( member(_-Ws, RW), member(W, Ws) ), Wrongs),
    (   member(R1-_, RW), wp_json_get(R1, detail, none, ''), wp_json_get(R1, cases_total, 0, N), N > 0
    ->  Ran = true ; Ran = false ).

%% The files of a target that the probes run on: the file that the run
%% delivered to its workspace, and the run's own copy, where that is another
%% text (a marked block, a file that was changed).
sem_target_files(Dir, T, Files) :-
    once(sem_target_path(Dir, T, Own)),
    wp_json_get(T, written, '', W0), sem_atom_or_empty(W0, Written),
    (   Written == '' -> Files = [own(Own)]
    ;   Own \== '', sem_same_text(Own, Written) -> Files = [delivered(Written)]
    ;   Files = [own(Own), delivered(Written)]
    ).

sem_same_text(A, B) :-
    wp_file_sha256(A, H), wp_file_sha256(B, H).

sem_run_file(File, T, Target, Program, Calls, Refs, Row, Wrongs) :-
    File =.. [_, Path],
    (   wp_json_get(T, ok, @(false), @(true)), Path \== '', exists_file(Path),
        memberchk(Target, [python, c, cocolog, cicilang])
    ->  Calls \== [],
        wp_file_base(Path, Base),
        (   sem_verify(File, T, Target, Program, Calls, Refs, Base, Right,
                       Total, Detail, Wrongs0, TP)
        ->  true
        ;   Right = 0, length(Calls, Total), Wrongs0 = [], TP = false,
            Detail = 'target could not be run'
        ),
        sem_target_wrongs(TP, Wrongs0, Target, Right, Total, Detail, Wrongs1),
        findall(W, ( member(W0, Wrongs1), format(atom(W), '~w: ~w', [Path, W0]) ), Wrongs),
        wp_bool_json(TP, PassJ)
    ;   PassJ = @(false), Right = 0, Total = 0,
        Detail = 'target artifact not available',
        ( Path == '' -> wp_json_get(T, file, '', Name) ; Name = Path ),
        format(atom(W), '~w: target artifact not available', [Name]), Wrongs = [W]
    ),
    Row = json([target-Target, path-Path, pass-PassJ, cases_right-Right,
                cases_total-Total, detail-Detail]).

%% The delivered file is run in its place in the workspace, with what it
%% imports there.
sem_verify(own(Path), _, Target, Program, Calls, Refs, Base, Right, Total, Detail, Wrongs, TP) :-
    wp_verify_written_file(Target, Path, Program, Calls, Refs, Base, Right,
                           Total, Detail, Wrongs, TP).
sem_verify(delivered(_), T, Target, Program, Calls, Refs, Base, Right, Total, Detail, Wrongs, TP) :-
    wp_row_place(T, written, Path, Root),
    wp_verify_written_file(Target, Path, Root, Program, Calls, Refs, Base,
                           Right, Total, Detail, Wrongs, TP).

%% A target that did not pass is a wrong, also where it crashed or did not
%% compile and so gave no outcome to compare (WrongsT0 is [] then).
sem_target_wrongs(true, Ws, _, _, _, _, Ws) :- !.
sem_target_wrongs(_, [], Target, Right, Total, Detail, [W]) :- !,
    format(atom(W), '~w answered ~w of ~w probes: ~w',
           [Target, Right, Total, Detail]).
sem_target_wrongs(_, Ws, _, _, _, _, Ws).

%% With no input that has an outcome (NCalls is 0) no target was run: the
%% external test alone can verify the run.
sem_prompt_status(ProgCheck, Wrongs, TargetsRun, NCalls, ProbesOk, ExtStatus, Status, Pass) :-
    (   ( ProgCheck = sem_check(_, false, _) ; Wrongs \== []
        ; TargetsRun =:= 0, NCalls > 0 ; ExtStatus == failed )
    ->  Status = rejected, Pass = false
    ;   ExtStatus == passed, ProbesOk == true -> Status = adversarially_reviewed, Pass = true
    ;   ExtStatus == passed -> Status = externally_verified, Pass = true
    ;   NCalls =:= 0 -> Status = not_verified, Pass = false
    ;   Status = consistent_only, Pass = true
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

%% The run's own closure. A run that says of itself that it failed is not
%% verified by tests that pass over the workspace it left without its change,
%% and only the checks that the closure recorded as well are run. The closure
%% of a repository task has its acceptance matrix; its test is in the bundle's
%% report.json.
sem_repo_closure(_, _, _, ApplyJ, true, ApplyJ) :- !.
sem_repo_closure(_, TaskJ, true, _, _, TaskJ) :- !.
sem_repo_closure(ReportJ, _, _, _, _, ReportJ).

sem_repo_review(Dir, ReportJ, TaskJ, TaskOk, ApplyJ, ApplyOk,
                TestsJ, TestsOk, AccJ, AccOk, ArtChecks0,
                Status, Pass, Checks, Probes, Risks, Trust) :-
    sem_repo_workdir(TestsJ, TaskJ, WorkDir),
    sem_repo_gate_checks(TestsJ, TestsOk, AccJ, AccOk, GateChecks),
    sem_repo_closure(ReportJ, TaskJ, TaskOk, ApplyJ, ApplyOk, ClosureJ),
    wp_json_get(ClosureJ, pass, @(false), Claimed),
    wp_json_get(ClosureJ, acceptance, json([]), RecordedAcc),
    ( wp_json_get(ClosureJ, test, none, T0), T0 \== none -> RecordedTest = T0
    ; wp_json_get(ReportJ, test, json([]), RecordedTest) ),
    (   Claimed \== @(true)
    ->  GateRows = [], GateCount = 0, FreshExec = false,
        FreshStatus = failed,
        GateDetail = 'the run itself did not pass'
    ;   RecordedAcc \== AccJ
    ->  GateRows = [], GateCount = 0, FreshExec = false, FreshStatus = failed,
        GateDetail = 'acceptance.json is not the matrix the run recorded; its commands were not run'
    ;   RecordedTest \== TestsJ
    ->  GateRows = [], GateCount = 0, FreshExec = false, FreshStatus = failed,
        GateDetail = 'tests.json is not the test the run recorded; its command was not run'
    ;   WorkDir \== '', GateChecks \== []
    ->  sem_time_limit(TestsJ, Ms),
        sem_run_gate_checks(WorkDir, GateChecks, Ms, GateRows, GatePass, GateCount),
        FreshExec = true,
        ( GatePass == true -> FreshStatus = passed, GateDetail = 'fresh external gate passed'
        ; FreshStatus = failed, GateDetail = 'fresh external gate failed or changed result' )
    ;   GateRows = [], GateCount = 0, FreshExec = false,
        FreshStatus = not_configured,
        GateDetail = 'no executable workspace or external gate for fresh execution'
    ),
    IndExec = FreshExec,
    sem_time_limit(TestsJ, GateMs),
    sem_oracle(FreshStatus, Dir, repository, WorkDir, GateChecks, GateMs,
               GateDetail, IndOracle, OracleDetail),
    Trust = sem_trust(IndExec, IndOracle, FreshStatus),
    (   IndOracle == true
    ->  Status = externally_verified, Pass = true
    ;   FreshStatus == failed
    ->  Status = rejected, Pass = false
    ;   Status = not_verified, Pass = false
    ),
    ( FreshStatus == passed -> GateCheckPass = true ; GateCheckPass = false ),
    GateCheck = sem_check('external_acceptance', GateCheckPass, GateDetail),
    sem_repo_context(TaskJ, CtxConfJ, CtxCount, CtxPassJ, CtxRows),
    % those that this gate ran, and not the number that the run recorded
    findall(N, ( member(gate_check(N, _, _), GateChecks), sub_atom(N, 0, _, _, context_) ), Fresh),
    length(Fresh, NFresh),
    (   FreshStatus == passed, NFresh > 0
    ->  RepoProbesPass = true,
        format(atom(ProbeDetail),
               'fresh repository gate includes ~w task-provided context probe(s)', [NFresh])
    ;   RepoProbesPass = false,
        ProbeDetail = 'repository task has no passing task-provided context probes'
    ),
    sem_execution_check(IndExec, 'reviewer re-ran external gate in a fresh process', ExecCheck),
    append(ArtChecks0, [GateCheck, ExecCheck,
                        sem_check('independent_oracle', IndOracle, OracleDetail),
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
    ;   FreshStatus == passed
    ->  Risks = [OracleDetail]
    ;   Risks = ['repository task lacks freshly passing external tests/acceptance', GateDetail]
    ).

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

sem_run_gate_checks(WorkDir, Checks, Ms, Rows, AllPass, Count) :-
    findall(gate_check(Name, Cmd, Expect)-Exit,
            ( member(gate_check(Name, Cmd, Expect), Checks),
              sem_run_gate_command(WorkDir, Cmd, Ms, Exit)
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

%% The time that the run gave its test.
sem_time_limit(TestsJ, Ms) :-
    wp_json_get(TestsJ, timeout_ms, 0, T),
    ( integer(T), T > 0 -> Ms = T ; Ms = 120000 ).

sem_run_gate_command(WorkDir, Cmd, Ms, Exit) :-
    codegen_shell_quote(WorkDir, QDir),
    wp_closed_cmd(Cmd, Closed),
    format(atom(Full), '( cd ~w && ~w )', [QDir, Closed]),
    catch(proc_run(Full, Ms, _Codes, Exit0), _, Exit0 = 127),
    ( integer(Exit0) -> Exit = Exit0 ; Exit = 127 ).

%% ---- does the gate test the change? ------------------------------------
%%
%% A gate that passes is an oracle for the change only where it gives another
%% result without it; where it is none, Detail says why. Ms is the time of
%% each check.
sem_oracle(passed, Dir, Whole, WorkDir, Checks, Ms, D0, Oracle, Detail) :- !,
    sem_gate_tests_change(Dir, Whole, WorkDir, Checks, Ms, Tests),
    sem_oracle_said(Tests, D0, Oracle, Detail).
sem_oracle(_, _, _, _, _, _, Detail, false, Detail).

sem_oracle_said(yes, D0, true, D0).
sem_oracle_said(no, _, false, 'the external gate passes without the change too, so it does not test the change').
sem_oracle_said(no_change, _, false, 'the run changed no file, so the external gate does not test a change of it').
sem_oracle_said(unknown, _, false, 'the external gate could not be run without the change, so it is not known to test it').

%% The checks run again in a copy from which the run's own change is taken
%% out. yes: one of them gives another result there, and its own one in a copy
%% that has the change; no: all of them pass there; no_change: the run
%% delivered what was there before; unknown: the copy gives no answer.
sem_gate_tests_change(Dir, _, _, _, _, no_change) :-
    sem_file(Dir, 'patch.json', PF), sem_read_json(PF, PJ, true),
    wp_json_get(PJ, enabled, @(false), @(true)),
    sem_file(Dir, 'changes.patch', CF), catch(read_file_to_codes(CF, []), _, fail), !.
sem_gate_tests_change(Dir, Whole, WorkDir0, Checks, Ms, Tests) :-
    absolute_file_name(WorkDir0, WorkDir),
    sem_gate_root(Whole, WorkDir, Root, Sub),
    % a check that names the workspace by its whole path reads the original
    \+ ( member(gate_check(_, C, _), Checks), member(P, [Root, WorkDir]),
         sub_atom(C, _, _, _, P) ),
    sem_change(Dir, Whole, Root, WorkDir, Sub, Change),
    catch(c_temp_dir(bugyguard_gate, Tmp), _, fail),
    codegen_shell_quote(Tmp, QTmp), atom_concat('rm -rf ', QTmp, Rm),
    call_cleanup(sem_gate_in_copy(Root, Sub, Tmp, Change, Checks, Ms, Tests0),
                 ignore(sem_in('/', Rm))), !,
    Tests = Tests0.
sem_gate_tests_change(_, _, _, _, _, unknown).

%% What is copied, and the workspace's place in it: the gate of a repository
%% task may use every file of its repository.
sem_gate_root(repository, WorkDir, Root, Sub) :-
    codegen_shell_quote(WorkDir, Q),
    format(atom(Cmd), 'git -C ~w rev-parse --show-toplevel --show-prefix 2>/dev/null', [Q]),
    catch(proc_run(Cmd, 20000, Codes, 0), _, fail),
    atom_codes(A, Codes), atomic_list_concat([Root, Sub|_], '\n', A), !.
sem_gate_root(_, WorkDir, WorkDir, '').

%% The run's change: patch(Sections, PatchSub), the sections of its patch in
%% their order and the place in the copy that their paths start from, or
%% files(Files), where the run had no workspace and its test ran beside the
%% sources. The tests of an apply can run below the place that it patched.
sem_change(Dir, Whole, Root, _, Sub, patch(Sections, PatchSub)) :-
    sem_patch_sections(Dir, Sections), !,
    sem_file(Dir, 'apply.json', AF), sem_read_json(AF, AJ, _),
    wp_json_get(AJ, workspace, '', W0), sem_atom_or_empty(W0, W),
    (   W \== '', exists_directory(W)
    ->  absolute_file_name(W, AbsW), sem_gate_root(Whole, AbsW, Root, PatchSub)
    ;   PatchSub = Sub
    ).
sem_change(Dir, _, _, WorkDir, _, files(Files)) :-
    absolute_file_name(Dir, Abs), Abs == WorkDir,
    findall(F, ( wrv_own_place(Dir, Place), sem_source_of(Dir, Place, F) ), Files),
    Files \== [].

%% A section is the patch of one file. Two functions embedded into one file
%% make two of them, the second one on top of the first.
sem_patch_sections(Dir, Sections) :-
    sem_file(Dir, 'changes.patch', CF),
    catch(read_file_to_codes(CF, Codes), _, fail), Codes \== [],
    sem_file(Dir, 'patch.json', PF), sem_read_json(PF, PJ, _),
    wp_json_get(PJ, files, [], Files), is_list(Files),
    findall(N, ( member(F, Files), wp_json_get(F, diff_chars, 0, N), integer(N), N > 0 ), Ns),
    ( sem_cut(Ns, Codes, Cut) -> Sections = Cut ; Sections = [Codes] ).

sem_cut([], [], []).
sem_cut([N|Ns], Codes, [S|Ss]) :- length(S, N), append(S, Rest, Codes), !, sem_cut(Ns, Rest, Ss).

sem_source_of(Dir, Task, Rel) :-
    atom_concat(Task, 'transformations.json', Name), sem_file(Dir, Name, TF), sem_read_json(TF, TJ, true),
    wp_json_get(TJ, targets, [], Ts), member(T, Ts),
    wp_json_get(T, file, '', F0), sem_atom_or_empty(F0, F), F \== '', sem_safe_rel(F),
    atom_concat(Task, F, Rel).

%% The checks may build on each other (the first makes what the second runs),
%% so the copy that has the change runs them from the first one too.
sem_gate_in_copy(Root, Sub, Tmp, Change, Checks, Ms, Tests) :-
    file_base_name(Root, Base), Base \== '',
    sem_file(Tmp, Base, Copy), sem_file(Copy, Sub, Work),
    sem_copy(Root, Copy), sem_take_out(Change, Tmp, Copy, Work),
    (   append(Before, [Check|_], Checks), \+ sem_check_holds(Work, Ms, Check)
    ->  (   sem_copy(Root, Copy),
            forall(member(C, Before), ignore(sem_check_holds(Work, Ms, C))),
            sem_check_holds(Work, Ms, Check)
        ->  Tests = yes
        ;   Tests = unknown
        )
    ;   Tests = no
    ).

sem_copy(Root, Copy) :-
    codegen_shell_quote(Root, QRoot), codegen_shell_quote(Copy, QCopy),
    format(atom(Cmd), 'rm -rf ~w && cp -R -P -p ~w ~w', [QCopy, QRoot, QCopy]), sem_in('/', Cmd).

sem_take_out(patch(Sections, PatchSub), Tmp, Copy, Work) :-
    findall(Q, ( nth1(I, Sections, Codes), format(atom(Name), 'section-~d.patch', [I]), sem_file(Tmp, Name, F),
                 write_file_from_codes(F, Codes), codegen_shell_quote(F, Q) ), Qs0),
    reverse(Qs0, Qs),                                   % the last one first
    findall(C, ( member(Q, Qs), atom_concat('git apply -p1 -R --whitespace=nowarn ', Q, C) ), Cs),
    atomic_list_concat(Cs, ' && ', Cmd),
    sem_file(Copy, PatchSub, Place), sem_in(Place, Cmd),
    % git before 2.35 removes the directory it is in where it leaves it empty
    codegen_shell_quote(Work, QWork), atom_concat('mkdir -p ', QWork, Mk), sem_in('/', Mk).
sem_take_out(files(Files), _, _, Work) :-
    findall(Q, ( member(F, Files), codegen_shell_quote(F, Q) ), Qs),
    atomic_list_concat(['rm -f'|Qs], ' ', Cmd), sem_in(Work, Cmd).

sem_check_holds(Work, Ms, gate_check(_, Cmd0, Expect)) :-
    format(atom(Cmd), '( ~w~n) >/dev/null 2>&1', [Cmd0]),
    sem_run_gate_command(Work, Cmd, Ms, Exit), Exit =:= Expect.

sem_in(Dir, Cmd) :-
    codegen_shell_quote(Dir, Q),
    format(atom(Full), '( cd ~w && ~w ) >/dev/null 2>&1', [Q, Cmd]),
    catch(proc_run(Full, 120000, _, 0), _, fail).

sem_fresh_external(TestsJ, TestsOk, Status, Ran, Detail, Check) :-
    (   TestsOk == true,
        wp_json_get(TestsJ, configured, @(false), ConfJ),
        ConfJ == @(true),
        wp_json_get(TestsJ, command, '', Cmd0),
        sem_atom_or_empty(Cmd0, Cmd), Cmd \== ''
    ->  wp_json_get(TestsJ, dir, '', D0), sem_atom_or_empty(D0, D),
        (   D \== '', exists_directory(D)
        ->  sem_time_limit(TestsJ, Ms),
            sem_run_gate_command(D, Cmd, Ms, Exit),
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
                json_parse(A, Json0) ), _, fail),
        Json0 = json(_)                                 % each artifact is an object
    ->  Ok = true, wrv_evidence_here(File, Json0, Json)
    ;   Json = json([]), Ok = false
    ).

sem_file(Dir, Name, Path) :-
    atom_concat(Dir, '/', D1),
    atom_concat(D1, Name, Path).

write_sem_json(File, Json) :-
    json_codes(Json, Codes),
    append(Codes, [10], Cs),
    wrv_write_review(File, Cs).

%% coding/workflow/master_contract.pl -- master task contract artifacts.
%%
%%     workflow_master_run(+Options, -Report)
%%
%% Reads the master contract bank (default
%% coding/workflow/suites/master_contracts.json) and the E-vs-M task bank
%% (default coding/workflow/suites/evm_tasks.json). Actions:
%%   list      list contracts and coverage of master tasks
%%   export    write the eight contract artifacts per task and validate the
%%             reference solution against the task's generated test script
%%   validate  same artifact generation and reference validation
%%   run       alias of validate (artifact export + validation)
%% Options: action, id(TaskId), out(Dir), contract_file(File), bank_file(File).
%% Artifact files per task: <id>_spec.json, <id>_invariants.json,
%% <id>_transformations.json, <id>_obligations.json, <id>_facts.json,
%% <id>_ir.json, <id>_tests.json, <id>_report.json plus tests/<id>.py and
%% summary.json. Reference solution is written only to a temporary work
%% directory for validation and removed after the run.

:- use_module('coding/workflow/prompt_workflow.pl').
:- use_module(library(json)).
:- use_module(library(os)).
:- use_module(library(process)).

mc_refuse(Format, Args) :- format(atom(Msg), Format, Args), throw(mc_error(Msg)).

workflow_master_run(Options, Report) :-
    get_time(T0),
    wp_opt(Options, action, validate, A0),
    mc_atom(A0, Action0),
    downcase_atom(Action0, Action),
    (   memberchk(Action, [list, export, validate, run]) -> true
    ;   throw(mc_error('action must be list, export, validate or run'))
    ),
    wp_opt(Options, contract_file,
           'coding/workflow/suites/master_contracts.json', CF0),
    mc_atom(CF0, CFRel),
    mc_abs(CFRel, ContractFile),
    wp_opt(Options, bank_file,
           'coding/workflow/suites/evm_tasks.json', BF0),
    mc_atom(BF0, BFRel),
    mc_abs(BFRel, BankFile),
    wp_opt(Options, id, '', Id0),
    mc_atom(Id0, IdFilter),
    wp_opt(Options, out, '', Out0),
    mc_atom(Out0, OutRel),
    (   OutRel == ''
    ->  wp_runs_dir('master-contracts', OutRaw)
    ;   OutRaw = OutRel
    ),
    mc_abs(OutRaw, Out),
    wp_ensure_dir(Out),
    ( exists_directory(Out) -> true ; mc_refuse('the directory ~w cannot be made', [Out]) ),
    catch(wp_own_out(Out, '', ['summary.json']), wp_bad_paths(NotOwn), throw(mc_error(NotOwn))),
    mc_load_contracts(ContractFile, CName, Version, Contracts),
    mc_load_bank(BankFile, BankTasks),
    mc_check_coverage(BankTasks, Contracts),
    mc_select_contracts(Contracts, IdFilter, Selected0),
    (   Selected0 == []
    ->  throw(mc_error('no master contracts match the requested id'))
    ;   true
    ),
    mc_master_bank_tasks(BankTasks, Selected0, Selected),
    (   Action == list
    ->  mc_list_action(Selected, Rows, Pass),
        Exported = 0, Validated = 0, Failed = 0
    ;   mc_run_artifacts(Action, Selected, Out, Rows, Exported, Validated),
        %% one that has no row has failed too
        length(Selected0, Wanted), Failed is Wanted - Validated,
        ( Failed =:= 0 -> Pass = true ; Pass = false )
    ),
    length(Selected, SelectedN),
    length(Rows, RowN),
    SummaryJson = json([tool-bugyguard, kind-'master-contracts',
                        name-CName, version-Version, action-Action,
                        selected-SelectedN, rows-RowN,
                        exported-Exported, validated-Validated,
                        failed-Failed, tasks-Rows]),
    (   wp_write_json_file(Out, 'summary.json', SummaryJson) -> true
    ;   mc_refuse('summary.json cannot be written in ~w', [Out])
    ),
    wp_bool_json(Pass, PassJ),
    get_time(T1),
    Sec0 is T1 - T0,
    Sec is round(Sec0 * 1000) / 1000,
    QualityJson = json([pass-PassJ, action-Action, name-CName,
                        version-Version, selected-SelectedN,
                        exported-Exported, validated-Validated,
                        failed-Failed, tasks-Rows, out-Out]),
    Zero = json([calls-0, prompt_tokens-0, completion_tokens-0,
                 seconds-Sec]),
    format(atom(SummaryFile), '~w/summary.json', [Out]),
    wp_json_replace(QualityJson, summary_file, SummaryFile, QualityOut),
    Report = wp_report(Pass, QualityOut, Zero, master_contract, Sec, Out).

%% The list action builds limited rows without generating per-task artifacts.
%% It runs no reference, so it has validated none.
mc_list_action(Selected, Rows, Pass) :-
    findall(Row,
            ( member(sel(Contract, Task, _Ref), Selected),
              mc_contract_summary_row(Contract, Task, Row)
            ),
            Rows),
    ( Rows == [] -> Pass = false ; Pass = true ).

%% master task rows and selection
mc_select_contracts(Contracts, '', Contracts) :- !.
mc_select_contracts(Contracts, Id, Selected) :-
    findall(C,
            ( member(C, Contracts),
              wp_json_get(C, id, '', CID),
              mc_atom(CID, CA),
              downcase_atom(CA, CId),
              downcase_atom(Id, IdL),
              CId == IdL
            ),
            Selected).

mc_safe_id(Id) :-
    atom(Id), Id \== '',
    \+ sub_atom(Id, _, 1, _, '/'),
    \+ sub_atom(Id, _, 1, _, '\\'),
    \+ sub_atom(Id, _, 2, _, '..').

mc_master_bank_tasks(BankTasks, Contracts, Selected) :-
    findall(sel(C, T, Ref),
            ( member(C, Contracts),
              wp_json_get(C, id, '', Id0),
              mc_atom(Id0, Id),
              member(T, BankTasks),
              wp_json_get(T, id, '', TId0),
              mc_atom(TId0, TId),
              TId == Id,
              wp_json_get(T, reference, '', Ref0),
              mc_atom(Ref0, Ref),
              wp_json_get(T, tests, [], Tests),
              is_list(Tests), Tests \== []
            ),
            Selected).

mc_check_coverage(BankTasks, Contracts) :-
    findall(TId,
            ( member(T, BankTasks),
              wp_json_get(T, difficulty, '', Master),
              Master == master,
              wp_json_get(T, id, '', TId0),
              mc_atom(TId0, TId)
            ),
            MasterIds),
    findall(CId,
            ( member(C, Contracts),
              wp_json_get(C, id, '', CId0),
              mc_atom(CId0, CId)
            ),
            ContractIds),
    forall(member(MId, MasterIds),
           ( memberchk(MId, ContractIds) -> true
           ; throw(mc_error('master contract missing for task'))
           )),
    forall(member(CId, ContractIds),
           ( memberchk(CId, MasterIds) -> true
           ; throw(mc_error('master contract names a non-master task'))
           )).

mc_load_contracts(File, Name, Version, Contracts) :-
    (   exists_file(File)
    ->  true
    ;   throw(mc_error('master contract file does not exist'))
    ),
    (   catch(( read_file_to_codes(File, Codes), atom_codes(A, Codes),
                json_parse(A, J) ), _, fail),
        J = json(_)
    ->  true
    ;   throw(mc_error('master contract file is not readable JSON'))
    ),
    wp_json_get(J, name, 'bugyguard-master-contracts', N0),
    mc_atom(N0, Name),
    wp_json_get(J, version, 1, Version0),
    ( integer(Version0) -> Version = Version0 ; Version = 1 ),
    wp_json_get(J, tasks, [], Contracts),
    ( is_list(Contracts), Contracts \== [] -> true
    ; throw(mc_error('master contract file has no tasks'))
    ),
    forall(member(C, Contracts),
           ( mc_contract_faults(C, Faults),
             ( Faults == [] -> true ; mc_refuse('invalid master contract: ~q', [Faults]) ),
             wp_json_get(C, id, '', CID0), mc_atom(CID0, CID),
             ( mc_safe_id(CID) -> true ; mc_refuse('the contract id ~q is no name for a file', [CID]) )
           )).

mc_load_bank(File, Tasks) :-
    (   exists_file(File)
    ->  true
    ;   throw(mc_error('task bank file does not exist'))
    ),
    (   catch(( read_file_to_codes(File, Codes), atom_codes(A, Codes),
                json_parse(A, J) ), _, fail),
        J = json(_)
    ->  true
    ;   throw(mc_error('task bank file is not readable JSON'))
    ),
    wp_json_get(J, tasks, [], Tasks),
    ( is_list(Tasks), Tasks \== [] -> true
    ; throw(mc_error('task bank has no tasks'))
    ).

mc_contract_faults(C, Faults) :-
    findall(F, mc_contract_fault(C, F), Faults).

mc_contract_fault(C, 'contract must be a JSON object') :-
    \+ C = json(_), !.
mc_contract_fault(C, F) :-
    wp_json_get(C, id, '', Id0), mc_atom(Id0, Id),
    ( Id == '' -> F = 'contract id must be non-empty' ; fail ), !.
mc_contract_fault(C, F) :-
    wp_json_get(C, kind, '', K0), mc_atom(K0, K),
    ( K == '' -> F = 'contract kind must be non-empty' ; fail ), !.
mc_contract_fault(C, F) :-
    wp_json_get(C, entry, '', E0), mc_atom(E0, E),
    ( E == '' -> F = 'contract entry must be non-empty' ; fail ), !.
mc_contract_fault(C, F) :-
    wp_json_get(C, spec, none, Spec),
    ( Spec = json(_) -> fail ; F = 'contract spec must be a JSON object' ), !.
mc_contract_fault(C, F) :-
    wp_json_get(C, invariants, [], Invs),
    ( is_list(Invs), Invs \== [] -> fail ; F = 'contract invariants must be a non-empty list' ), !.
mc_contract_fault(C, F) :-
    wp_json_get(C, invariants, [], Invs),
    ( forall(member(I, Invs),
             ( wp_json_get(I, id, '', IId), mc_atom(IId, IA), IA \== '',
               wp_json_get(I, statement, '', S), mc_atom(S, SA), SA \== ''
             ))
    -> fail ; F = 'each invariant needs id and statement' ), !.
mc_contract_fault(C, F) :-
    wp_json_get(C, transformations, [], Ts),
    ( is_list(Ts), Ts \== [] -> fail ; F = 'contract transformations must be a non-empty list' ), !.
mc_contract_fault(C, F) :-
    wp_json_get(C, transformations, [], Ts),
    ( forall(member(T, Ts),
             ( wp_json_get(T, name, '', N0), mc_atom(N0, N), N \== '',
               wp_json_get(T, preconditions, [], P), is_list(P), P \== [],
               wp_json_get(T, postconditions, [], Q), is_list(Q), Q \== [],
               wp_json_get(T, invariants, [], Is), is_list(Is), Is \== []
             ))
    -> fail ; F = 'each transformation needs name, preconditions, postconditions, invariants' ), !.
mc_contract_fault(C, F) :-
    wp_json_get(C, obligations, [], Os),
    ( is_list(Os), Os \== [] -> fail ; F = 'contract obligations must be a non-empty list' ), !.
mc_contract_fault(C, F) :-
    wp_json_get(C, facts, [], Fs),
    ( is_list(Fs), Fs \== [] -> fail ; F = 'contract facts must be a non-empty list' ), !.
mc_contract_fault(C, F) :-
    wp_json_get(C, facts, [], Fs),
    ( forall(member(Fact, Fs),
             ( wp_json_get(Fact, id, '', FId), mc_atom(FId, FIA), FIA \== '',
               wp_json_get(Fact, claim, '', Cl), mc_atom(Cl, ClA), ClA \== '',
               wp_json_get(Fact, provenance, '', Pr), mc_atom(Pr, PrA), PrA \== ''
             ))
    -> fail ; F = 'each fact needs id, claim and provenance' ), !.
mc_contract_fault(C, F) :-
    wp_json_get(C, invariants, [], Invs),
    findall(IId, ( member(I, Invs), wp_json_get(I, id, '', IId0), mc_atom(IId0, IId) ), InvIds),
    wp_json_get(C, transformations, [], Ts),
    wp_json_get(C, obligations, [], Os),
    findall(Ref, ( member(T, Ts), wp_json_get(T, invariants, [], Is), member(R0, Is), mc_atom(R0, Ref) ), TRefs),
    findall(Ref, ( member(O, Os), wp_json_get(O, invariant, '', R0), mc_atom(R0, Ref) ), ORefs),
    append(TRefs, ORefs, AllRefs),
    (   forall(member(Ref, AllRefs), memberchk(Ref, InvIds))
    -> fail
    ;   F = 'transformation or obligation references an unknown invariant'
    ), !.
%% ---- artifact generation ----------------------------------------------

%% A contract whose artifacts cannot be written has no row, and the error
%% output says so.
mc_run_artifacts(Action, Selected, Out, Rows, Exported, Validated) :-
    findall(Row,
            ( member(sel(Contract, Task, Reference), Selected),
              (   mc_generate_one(Contract, Task, Reference, Out, Action, Row) -> true
              ;   wp_json_get(Contract, id, '', Id),
                  format(user_error, "master contracts: the files of ~w cannot be written in ~w~n", [Id, Out]), fail
              )
            ),
            Rows),
    length(Rows, Exported),
    findall(1, ( member(R, Rows), wp_json_get(R, reference_validate, @(false), @(true)) ), OkL),
    length(OkL, Validated).

mc_generate_one(Contract, Task, Reference, Out, Action, Row) :-
    wp_json_get(Contract, id, '', Id0), mc_atom(Id0, Id),
    wp_json_get(Contract, kind, '', Kind0), mc_atom(Kind0, Kind),
    wp_json_get(Contract, entry, '', Entry0), mc_atom(Entry0, Entry),
    wp_json_get(Contract, spec, json([]), Spec),
    wp_json_get(Contract, invariants, [], Invs),
    wp_json_get(Contract, transformations, [], Trans),
    wp_json_get(Contract, obligations, [], Obgs),
    wp_json_get(Contract, facts, [], Facts0),
    wp_json_get(Task, tests, [], Tests),
    wp_json_get(Task, difficulty, '', Diff0), mc_atom(Diff0, Diff),
    length(Invs, NInv), length(Trans, NTrans), length(Obgs, NObg),
    length(Facts0, NFacts), length(Tests, NTests),
    wp_file(Out, 'tests', TestsDir), wp_ensure_dir(TestsDir),
    atom_concat(Id, '.py', TestName),
    wp_file(TestsDir, TestName, TestFile),
    wp_python_test(TestFile, Entry, Tests),
    mc_validate_reference(Out, Id, Entry, Reference, TestFile, ValPass,
                          Exit, LogTail, NTests),
    wp_bool_json(ValPass, ValPassJ),
    ( ValPass == true -> FactStatus = consistent ; FactStatus = proposed ),
    mc_fact_rows(Facts0, FactStatus, FactRows),
    findall(1, ( member(FactRow, FactRows),
                 wp_json_get(FactRow, status, '', untested) ), Untested),
    length(Untested, NUntested),
    wp_json_get(Contract, spec, json([]), SpecJ),
    wp_json_get(SpecJ, methods, json([]), Methods),
    SpecArt = json([tool-bugyguard, kind-'master-spec', task_id-Id,
                    contract_name-'bugyguard-master-contracts',
                    contract_version-1, difficulty-Diff, task_kind-Kind,
                    entry-Entry, spec-Spec]),
    InvArt = json([tool-bugyguard, kind-'master-invariants', task_id-Id,
                   count-NInv, invariants-Invs]),
    TransArt = json([tool-bugyguard, kind-'master-transformations',
                     task_id-Id, count-NTrans, transformations-Trans]),
    ObgArt = json([tool-bugyguard, kind-'master-obligations', task_id-Id,
                   count-NObg, obligations-Obgs]),
    FactsArt = json([tool-bugyguard, kind-'master-facts', task_id-Id,
                     independent- @(false), status-FactStatus,
                     count-NFacts, untested-NUntested, facts-FactRows]),
    IrArt = json([tool-bugyguard, kind-'master-ir', task_id-Id,
                  representation-python_class_contract,
                  entry-Entry, methods-Methods,
                  derive_ir-json([supported- @(false),
                      reason-'derive definition language currently covers function/value tasks, not class/object APIs'])]),
    TestsArt = json([tool-bugyguard, kind-'master-tests', task_id-Id,
                     test_count-NTests, test_file-TestFile,
                     tests-Tests]),
    Risks = ['derive IR does not yet represent class/object APIs; E arm is not exercised by this contract',
             'reference validation uses the task bank tests; semantic review is separate'],
    ReportArt = json([tool-bugyguard, kind-'master-report', task_id-Id,
                      contract_valid- @(true),
                      reference_validate-ValPassJ,
                      reference_exit-Exit,
                      reference_log_tail-LogTail,
                      tests-NTests, invariants-NInv,
                      transformations-NTrans, obligations-NObg,
                      facts-NFacts, fact_status-FactStatus,
                      unresolved_risks-Risks]),
    mc_write_art(Out, Id, spec, SpecArt, SpecF),
    mc_write_art(Out, Id, invariants, InvArt, InvF),
    mc_write_art(Out, Id, transformations, TransArt, TransF),
    mc_write_art(Out, Id, obligations, ObgArt, ObgF),
    mc_write_art(Out, Id, facts, FactsArt, FactsF),
    mc_write_art(Out, Id, ir, IrArt, IrF),
    mc_write_art(Out, Id, tests, TestsArt, TestsF),
    mc_write_art(Out, Id, report, ReportArt, RepF),
    Row = json([id-Id, kind-Kind, entry-Entry, difficulty-Diff,
                action-Action, exported- @(true),
                invariants-NInv, transformations-NTrans,
                obligations-NObg, facts-NFacts, tests-NTests,
                fact_status-FactStatus, reference_validate-ValPassJ,
                reference_exit-Exit,
                reference_log_tail-LogTail,
                artifacts-json([spec-SpecF, invariants-InvF,
                                transformations-TransF,
                                obligations-ObgF, facts-FactsF,
                                ir-IrF, tests-TestsF, report-RepF,
                                test_script-TestFile])]).

mc_contract_summary_row(Contract, Task, Row) :-
    wp_json_get(Contract, id, '', Id0), mc_atom(Id0, Id),
    wp_json_get(Contract, kind, '', Kind0), mc_atom(Kind0, Kind),
    wp_json_get(Contract, entry, '', Entry0), mc_atom(Entry0, Entry),
    wp_json_get(Contract, invariants, [], Invs), length(Invs, NI),
    wp_json_get(Contract, transformations, [], Trans), length(Trans, NT),
    wp_json_get(Contract, obligations, [], Obgs), length(Obgs, NO),
    wp_json_get(Contract, facts, [], Facts), length(Facts, NF),
    wp_json_get(Task, tests, [], Tests), length(Tests, NTest),
    wp_json_get(Task, difficulty, '', Diff0), mc_atom(Diff0, Diff),
    Row = json([id-Id, kind-Kind, entry-Entry, difficulty-Diff,
                invariants-NI, transformations-NT, obligations-NO,
                facts-NF, tests-NTest, artifacts-[]]).

mc_write_art(Out, Id, Kind, Json, RelFile) :-
    format(atom(Name), '~w_~w.json', [Id, Kind]),
    RelFile = Name,
    wp_write_json_file(Out, Name, Json).

%% A fact is `consistent' where the reference passes a test that would fail
%% for a program without it. The contract marks the others "tested": false:
%% they are `untested', whatever the reference does.
mc_fact_rows([], _, []).
mc_fact_rows([F|Fs], Status, [Row|Rows]) :-
    wp_json_get(F, id, '', Id0), mc_atom(Id0, Id),
    wp_json_get(F, claim, '', Cl0), mc_atom(Cl0, Claim),
    wp_json_get(F, provenance, '', P0), mc_atom(P0, Provenance),
    (   wp_json_get(F, tested, @(true), @(false))
    ->  Status1 = untested, Evidence = none
    ;   Status1 = Status, Evidence = reference_tests
    ),
    Row = json([id-Id, claim-Claim, provenance-Provenance,
                status-Status1, evidence-Evidence,
                independent- @(false)]),
    mc_fact_rows(Fs, Status, Rows).

mc_validate_reference(Out, Id, _Entry, Reference, TestFile, Pass, Exit,
                      LogTail, _NTests) :-
    format(atom(WorkName), '.work-~w', [Id]),
    wp_file(Out, WorkName, WorkDir),
    wp_ensure_dir(WorkDir),
    wp_file(WorkDir, 'solution.py', SolFile),
    atom_codes(Reference, RefCodes),
    write_file_from_codes(SolFile, RefCodes),
    codegen_shell_quote(WorkDir, QDir),
    codegen_shell_quote(TestFile, QTest),
    atom_concat('python3 -B ', QTest, Test), wp_closed_cmd(Test, Closed),       % the bank file's text
    format(atom(Cmd), 'cd ~w && ~w 2>&1', [QDir, Closed]),
    catch(proc_run(Cmd, 120000, OutCodes, Exit0), E,
          (OutCodes = [], Exit0 = error(E))),
    ( integer(Exit0) -> Exit = Exit0 ; format(atom(Exit), '~w', [Exit0]) ),
    ( Exit == 0 -> Pass = true ; Pass = false ),
    wp_tail_codes(OutCodes, 800, TailCodes),
    atom_codes(LogTail, TailCodes),
    mc_cleanup_dir(WorkDir).

mc_cleanup_dir(Dir) :-
    codegen_shell_quote(Dir, Q),
    format(atom(Cmd), 'rm -rf ~w', [Q]),
    catch(proc_run(Cmd, 5000, _, _), _, true).

mc_atom(X, A) :-
    ( atom(X) -> A = X ; string(X) -> atom_string(A, X) ; A = '' ).

mc_abs(Path, Abs) :-
    (   sub_atom(Path, 0, 1, _, '/')
    ->  Abs = Path
    ;   working_directory(Cwd, Cwd),
        ( Cwd == '/' -> atom_concat('/', Path, Abs)
        ; atom_concat(Cwd, '/', C1), atom_concat(C1, Path, Abs) )
    ).

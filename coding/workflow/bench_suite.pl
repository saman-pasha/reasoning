%% coding/workflow/bench_suite.pl -- built-in E-vs-M programming benchmark bank.
%%
%% workflow_bench_suite_run(+Options, -Report)
%%
%% Reads the curated E-vs-M task bank (default
%% coding/workflow/suites/evm_tasks.json), lists or filters tasks from easy
%% to expert, exports a campaign pair suite plus generated Python test
%% scripts, or validates every task's reference solution against its tests.
%%
%% Options:
%%   action(list|export|validate)   action (default list)
%%   suite_file(File)               task-bank JSON
%%   difficulty(all|easy|medium|hard|expert|master)
%%   category(Cat)                  exact category filter
%%   id(TaskId)                     exact task id filter
%%   limit(N)                       limit selected tasks (0 = no limit)
%%   out(Dir)                       suite/tests or validation output directory
%%   name(Name)                     exported campaign name
%%   repeat(N)                      exported campaign repeat (default 1)
%%   repairs(N)                     E-task fact repairs (default 2)
%%
%% Export writes <out>/suite.json, <out>/tests/<id>.py and <out>/summary.json.
%% Validate writes reference solutions and test scripts under <out>/validate/
%% and runs Python for each selected task; it passes when every test passes.
%% Report source is suite.

:- use_module('coding/workflow/prompt_workflow.pl').
:- use_module(library(json)).
:- use_module(library(os)).
:- use_module(library(process)).

workflow_bench_suite_run(Options, Report) :-
    get_time(T0),
    wp_opt(Options, action, list, A0),
    bs_action(A0, Action),
    wp_opt(Options, suite_file, 'coding/workflow/suites/evm_tasks.json', File0),
    bs_atom(File0, File),
    bs_abs(File, AbsFile),
    wp_opt(Options, difficulty, all, Diff0),
    bs_filter_difficulty(Diff0, Diff),
    wp_opt(Options, category, '', Cat0),
    bs_norm_filter(Cat0, Cat),
    wp_opt(Options, id, '', Id0),
    bs_norm_filter(Id0, Id),
    wp_opt(Options, limit, 0, L0),
    ( integer(L0), L0 >= 0 -> Limit = L0 ; Limit = 0 ),
    wp_opt(Options, out, '', Out0),
    bs_atom(Out0, OutOpt),
    wp_opt(Options, name, 'bugyguard-evm-suite', Name0),
    bs_atom(Name0, SuiteName),
    wp_opt(Options, repeat, 1, Rep0),
    ( integer(Rep0), Rep0 >= 1 -> Repeat = Rep0 ; Repeat = 1 ),
    wp_opt(Options, repairs, 2, Repairs0),
    ( integer(Repairs0), Repairs0 >= 0 -> Repairs = Repairs0 ; Repairs = 2 ),
    bs_load_bank(AbsFile, _BankName, Tasks),
    length(Tasks, TotalTasks),
    findall(T, ( member(T, Tasks), bs_task_matches(T, Diff, Cat, Id) ), Matched),
    length(Matched, MatchedN),
    ( Matched == [] -> throw(bs_error('no benchmark tasks match the filters')) ; true ),
    bs_limit_tasks(Matched, Limit, Selected),
    length(Selected, SelectedN),
    bs_task_rows(Selected, TaskRows),
    (   Action == export
    ->  bs_ensure_out(OutOpt, 'suite', Out0),
        bs_abs(Out0, OutAbs),
        Out = OutAbs,
        wp_ensure_dir(OutAbs),
        wp_file(OutAbs, 'tests', TestsDir),
        wp_ensure_dir(TestsDir),
        bs_export_pairs(Selected, OutAbs, Repairs, ExportTasks, ExportRows),
        wp_file(OutAbs, 'suite.json', SuiteFile),
        SuiteJson = json([name-SuiteName, repeat-Repeat,
                          review- @(true), cache- @(false),
                          manifest- @(true), tasks-ExportTasks]),
        wp_write_json_file(OutAbs, 'suite.json', SuiteJson),
        Exported = SelectedN, Validated = 0, Failed = 0,
        ValidationRows = [], TestDirOut = TestsDir,
        SuiteFileOut = SuiteFile, RowsOut = ExportRows, Pass = true
    ;   Exported = 0, SuiteFileOut = '', TestDirOut = '',
        RowsOut = TaskRows,
        (   Action == validate
        ->  bs_ensure_out(OutOpt, 'suite-validate', Out0),
            bs_abs(Out0, OutAbs),
            Out = OutAbs,
            wp_file(OutAbs, 'validate', ValidateRoot),
            wp_ensure_dir(ValidateRoot),
            findall(Row,
                    ( member(T, Selected),
                      bs_validate_task(T, ValidateRoot, Row)
                    ),
                    ValidationRows),
            findall(1, ( member(R, ValidationRows),
                         wp_json_get(R, pass, @(false), @(true)) ), PassL),
            length(PassL, Validated),
            length(ValidationRows, NRows),
            Failed is NRows - Validated,
            ( Failed =:= 0 -> Pass = true ; Pass = false )
        ;   ValidationRows = [], Validated = 0, Failed = 0,
            bs_ensure_out(OutOpt, 'suite', Out0),
            bs_abs(Out0, OutAbs),
            Out = OutAbs,
            Pass = true
        )
    ),
    get_time(T1),
    Total0 is T1 - T0,
    WallSec is round(Total0 * 1000) / 1000,
    wp_bool_json(Pass, PassJ),
    SummaryJson = json([tool-bugyguard, kind-suite, pass-PassJ,
                        action-Action, bank_file-AbsFile,
                        difficulty-Diff, category-Cat, id-Id,
                        limit-Limit, total-TotalTasks,
                        matched-MatchedN, selected-SelectedN,
                        suite_name-SuiteName, suite_file-SuiteFileOut,
                        tests_dir-TestDirOut, exported-Exported,
                        validated-Validated, failed-Failed,
                        validation-ValidationRows,
                        tasks-RowsOut, total_seconds-WallSec,
                        artifacts-json([summary-'summary.json'])]),
    (   Action == list, OutOpt == ''
    ->  true
    ;   wp_ensure_dir(Out),
        wp_write_json_file(Out, 'summary.json', SummaryJson)
    ),
    Zero = json([calls-0, prompt_tokens-0, completion_tokens-0, seconds-0]),
    Report = wp_report(Pass, SummaryJson, Zero, suite, WallSec, Out).

bs_action(X, A) :-
    bs_atom(X, A0),
    downcase_atom(A0, A),
    ( memberchk(A, [list, export, validate]) -> true
    ; throw(bs_error('action must be list, export or validate'))
    ).

bs_filter_difficulty(X, D) :-
    bs_atom(X, A0),
    downcase_atom(A0, A),
    ( A == '' -> D = all
    ; memberchk(A, [all, easy, medium, hard, expert, master]) -> D = A
    ; throw(bs_error('difficulty must be all, easy, medium, hard, expert or master'))
    ).

bs_norm_filter(X, A) :-
    bs_atom(X, A0),
    downcase_atom(A0, A).

bs_load_bank(File, Name, Tasks) :-
    ( exists_file(File) -> true
    ; throw(bs_error('benchmark task bank file does not exist'))
    ),
    (   catch(( read_file_to_codes(File, Codes),
                atom_codes(Atom, Codes),
                json_parse(Atom, Bank) ), _, fail)
    ->  true
    ;   throw(bs_error('benchmark task bank is not readable JSON'))
    ),
    Bank = json(_),
    wp_json_get(Bank, name, 'bugyguard-evm-programming-tasks', N0),
    bs_atom(N0, Name),
    wp_json_get(Bank, tasks, [], TaskJs),
    ( is_list(TaskJs), TaskJs \== [] -> true
    ; throw(bs_error('benchmark task bank has no tasks'))
    ),
    findall(T,
            ( member(TJ, TaskJs),
              catch(bs_task(TJ, T), _, fail)
            ),
            Tasks),
    length(TaskJs, N0T), length(Tasks, NT),
    ( NT =:= N0T -> true
    ; throw(bs_error('benchmark task bank has an invalid task entry'))
    ),
    findall(Id, ( member(task(Id,_,_,_,_,_,_,_), Tasks) ), Ids),
    sort(Ids, Unique),
    length(Ids, NIds), length(Unique, NUnique),
    ( NIds =:= NUnique -> true
    ; throw(bs_error('benchmark task bank has duplicate task ids'))
    ),
    forall(member(task(Id,D,C,P,MP,E,T,R), Tasks),
           ( D \== '', C \== '', P \== '', MP \== '', E \== '',
             T \== [], R \== '' )).

bs_task(J, task(Id, Diff, Cat, Prompt, MPrompt, Entry, Tests, Reference)) :-
    J = json(_),
    wp_json_get(J, id, '', Id00), bs_atom(Id00, Id), Id \== '',
    wp_json_get(J, difficulty, '', D00), bs_atom(D00, D0),
    downcase_atom(D0, Diff),
    memberchk(Diff, [easy, medium, hard, expert, master]),
    wp_json_get(J, category, '', C00), bs_atom(C00, C0),
    downcase_atom(C0, C1), ( C1 == '' -> Cat = '' ; Cat = C0 ),
    wp_json_get(J, prompt, '', P00), bs_atom(P00, Prompt),
    wp_json_get(J, m_prompt, '', MP00), bs_atom(MP00, MPrompt),
    wp_json_get(J, entry, '', E00), bs_atom(E00, Entry),
    wp_json_get(J, tests, [], Tests0),
    is_list(Tests0), Tests0 \== [],
    findall(T, ( member(X, Tests0), bs_atom(X, T), T \== '' ), Tests),
    length(Tests0, NT0), length(Tests, NT),
    ( NT =:= NT0 -> true ; fail ),
    wp_json_get(J, reference, '', R00), bs_atom(R00, Reference),
    Reference \== ''.

bs_task_matches(task(Id, Diff, Cat, _, _, _, _, _), FD, FC, FI) :-
    ( FD == all -> true ; Diff == FD ),
    downcase_atom(Cat, CatL),
    ( FC == '' -> true ; CatL == FC ),
    ( FI == '' -> true ; downcase_atom(Id, IdL), IdL == FI ).

bs_limit_tasks(Tasks, 0, Tasks) :- !.
bs_limit_tasks(Tasks, N, Out) :-
    length(Prefix, N), append(Prefix, _, Tasks), !,
    Out = Prefix.
bs_limit_tasks(Tasks, _, Tasks).

bs_task_rows([], []).
bs_task_rows([task(Id,D,C,P,MP,E,Ts,R)|Rest],
             [Row|Rows]) :-
    length(Ts, N),
    ( R == '' -> HasRef = @(false) ; HasRef = @(true) ),
    Row = json([id-Id, difficulty-D, category-C, entry-E,
                test_count-N, prompt-P, m_prompt-MP,
                has_reference-HasRef]),
    bs_task_rows(Rest, Rows).

bs_ensure_out('', Prefix, Out) :- !,
    wp_mkdir_p('coding/workflow/runs'),
    get_time(T), Ti is round(T),
    format(atom(Out), 'coding/workflow/runs/~w-~d', [Prefix, Ti]).
bs_ensure_out(Out, _Prefix, Out).

bs_export_pairs([], _, _, [], []).
bs_export_pairs([Task|Rest], OutAbs, Repairs, [Pair|Pairs], [Row|Rows]) :-
    bs_export_task(Task, OutAbs, Repairs, Pair, Row),
    bs_export_pairs(Rest, OutAbs, Repairs, Pairs, Rows).

bs_export_task(task(Id, Diff, Cat, Prompt, MPrompt, Entry, Tests, _Ref),
               OutAbs, Repairs, Pair, Row) :-
    wp_file(OutAbs, 'tests', TestsDir),
    wp_ensure_dir(TestsDir),
    atom_concat(Id, '.py', IdFile),
    wp_file(TestsDir, IdFile, TestFile),
    bs_abs(TestFile, TestAbs),
    bs_write_test_script(TestAbs, Entry, Tests),
    codegen_shell_quote(TestAbs, QTest),
    format(atom(TestCmd), 'python3 -B ~w', [QTest]),
    length(Tests, N),
    Pair = json([kind-pair, name-Id, difficulty-Diff,
                 category-Cat, prompt-Prompt,
                 method-derive, repairs-Repairs,
                 targets-[python], paths-json([python-'solution.py']),
                 m_prompt-MPrompt, test_cmd-TestCmd, language-python]),
    Row = json([id-Id, difficulty-Diff, category-Cat, entry-Entry,
                test_count-N, test_file-TestAbs, test_cmd-TestCmd]).

bs_write_test_script(File, Entry, Tests) :-
    atomic_list_concat(Tests, '\n', TestsText),
    format(atom(Script),
           'import os, sys~nsys.path.insert(0, os.getcwd())~nfrom solution import ~w~n~w~n',
           [Entry, TestsText]),
    atom_codes(Script, Codes),
    write_file_from_codes(File, Codes).

bs_validate_task(task(Id, Diff, Cat, _P, _MP, Entry, Tests, Ref),
                 ValidateRoot, Row) :-
    wp_file(ValidateRoot, Id, Dir),
    wp_ensure_dir(Dir),
    wp_file(Dir, 'solution.py', SolFile),
    atom_codes(Ref, RefCodes0),
    append(RefCodes0, [10], RefCodes),
    write_file_from_codes(SolFile, RefCodes),
    wp_file(Dir, 'test.py', TestFile),
    bs_write_test_script(TestFile, Entry, Tests),
    codegen_shell_quote(Dir, QDir),
    format(atom(Cmd), 'cd ~w && python3 -B test.py', [QDir]),
    catch(proc_run(Cmd, 60000, OutCodes, Exit0), _,
          ( OutCodes = [], Exit0 = 127 )),
    ( integer(Exit0) -> Exit = Exit0 ; Exit = 127 ),
    ( Exit =:= 0 -> PassJ = @(true) ; PassJ = @(false) ),
    wp_tail_codes(OutCodes, 400, TailCodes),
    atom_codes(Tail, TailCodes),
    length(Tests, N),
    Row = json([id-Id, difficulty-Diff, category-Cat,
                test_count-N, pass-PassJ, exit-Exit,
                log_tail-Tail]).

bs_abs(X, Abs) :-
    bs_atom(X, A),
    (   sub_atom(A, 0, 1, _, '/')
    ->  Abs = A
    ;   working_directory(Cwd, Cwd),
        (   Cwd == '/'
        ->  atom_concat('/', A, Abs)
        ;   sub_atom(Cwd, _, 1, 0, '/')
        ->  atom_concat(Cwd, A, Abs)
        ;   atom_concat(Cwd, '/', C1), atom_concat(C1, A, Abs)
        )
    ).

bs_atom(X, A) :-
    (   atom(X) -> A = X
    ;   string(X) -> atom_string(A, X)
    ;   X == @(null) -> A = ''
    ;   format(atom(A), '~w', [X])
    ).

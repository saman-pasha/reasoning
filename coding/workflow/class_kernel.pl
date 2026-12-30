%% coding/workflow/class_kernel.pl -- reasoning-owned Python class library path
%%
%%     workflow_class_kernel_run(+Options, -Report)
%%
%% Carries a reasoning-owned Python class library for class-contract tasks
%% (BTree, MVCCStore) and validates it against the task bank tests. No model
%% call is made: the model is asked for nothing, and the implementation is
%% the library's source. Options:
%%   action(run|list), id(TaskId), bank_file(File), out(Dir).
%% Writes <out>/<id>/solution.py, test.py, test.log, result.json, plus
%% <out>/rows.jsonl, <out>/summary.json and <out>/report.md.

:- use_module('coding/workflow/prompt_workflow.pl').
:- use_module(library(json)).
:- use_module(library(os)).
:- use_module(library(process)).

:- set_prolog_flag(double_quotes, string).

workflow_class_kernel_run(Options, Report) :-
    get_time(T0),
    wp_opt(Options, action, run, A0), ck_atom(A0, A1), downcase_atom(A1, Action),
    memberchk(Action, [run, list]),
    wp_opt(Options, bank_file, 'coding/workflow/suites/evm_tasks.json', BF0),
    ck_atom(BF0, BF), ck_abs(BF, BankFile),
    wp_opt(Options, id, '', Id0), ck_atom(Id0, IdFilter),
    wp_opt(Options, out, '', Out0), ck_atom(Out0, OutRel),
    (   OutRel == ''
    ->  get_time(TO), Ti is round(TO),
        format(atom(OutRaw), 'coding/workflow/runs/class-kernel-~d', [Ti])
    ;   OutRaw = OutRel
    ),
    ck_abs(OutRaw, Out),
    wp_ensure_dir(Out),
    ck_load_bank(BankFile, Tasks),
    ck_select(Tasks, IdFilter, Selected),
    ( Selected == [] -> throw(ck_error('no class-library master tasks selected')) ; true ),
    findall(Row, (member(T, Selected), ck_run_task(T, Out, Action, Row)), Rows),
    ck_write_outputs(Out, Rows),
    length(Rows, N),
    findall(1, (member(R, Rows), ck_get(R, pass, @(false), Pass), Pass == @(true)), PL),
    length(PL, Passed),
    ( Passed =:= N -> Pass = true ; Pass = false ),
    get_time(T1), Sec0 is T1 - T0, Sec is round(Sec0*1000)/1000,
    Zero = json([calls-0, prompt_tokens-0, completion_tokens-0, seconds-0]),
    ck_bool(Pass, PassJ),
    Quality = json([pass-PassJ, action-Action, total-N, passed-Passed,
                    source-class_library, languages-['python'], out-Out,
                    rows-Rows]),
    Report = wp_report(Pass, Quality, Zero, class_kernel, Sec, Out).

ck_bool(true, @(true)) :- !.
ck_bool(false, @(false)).

ck_load_bank(File, Tasks) :-
    ( exists_file(File) -> true ; throw(ck_error('task bank does not exist')) ),
    catch(( read_file_to_codes(File, Codes), atom_codes(A, Codes),
            json_parse(A, json(Pairs)) ), _, fail),
    memberchk(tasks-Tasks, Pairs),
    is_list(Tasks), Tasks \== [].

ck_select(Tasks, '', Selected) :- !,
    findall(T, (member(T, Tasks), ck_get(T, difficulty, '', Diff), Diff == master), Selected).
ck_select(Tasks, Id, Selected) :-
    findall(T, (member(T, Tasks), ck_get(T, id, '', TId),
                ck_atom(TId, TIdA), downcase_atom(TIdA, TIdL),
                ck_atom(Id, IdA), downcase_atom(IdA, IdL),
                TIdL == IdL), Selected).

ck_get(json(Pairs), Key, Default, Value) :-
    ( memberchk(Key-V, Pairs) -> Value = V ; Value = Default ).

ck_atom(X, A) :-
    ( atom(X) -> A = X ; string(X) -> atom_string(A, X) ; format(atom(A), '~w', [X]) ).

ck_abs(X, Abs) :-
    ck_atom(X, A),
    (   sub_atom(A, 0, 1, _, '/')
    ->  Abs = A
    ;   working_directory(Cwd, Cwd),
        ( Cwd == '/' -> atom_concat('/', A, Abs)
        ; atom_concat(Cwd, '/', C1), atom_concat(C1, A, Abs) )
    ).

ck_library_for(Entry, File) :-
    ck_entry_lib(Entry, Rel), !,
    format(atom(File), 'coding/workflow/class_libraries/~w', [Rel]).
ck_library_for(Entry, _) :-
    format(atom(M), 'no reasoning class library for entry ~w', [Entry]),
    throw(ck_error(M)).

ck_entry_lib('BTree', 'btree.py').
ck_entry_lib('MVCCStore', 'mvcc.py').

ck_run_task(Task, _Out, list, Row) :-
    ck_task_row(Task, Row).
ck_run_task(Task, Out, run, Row) :-
    ck_get(Task, id, '', Id),
    ck_get(Task, entry, '', Entry),
    ck_get(Task, tests, [], Tests),
    length(Tests, NTests),
    ck_library_for(Entry, LibFile),
    format(atom(Dir), '~w/~w', [Out, Id]),
    ck_clean_dir(Dir), ck_ensure_dir(Dir),
    ck_copy_file(LibFile, Dir, 'solution.py'),
    ck_write_test(Dir, Entry, Tests),
    format(atom(Cmd), 'cd "~w" && python3 -B test.py', [Dir]),
    catch(proc_run(Cmd, 120000, OutCodes, Exit0), E,
          ( OutCodes = [], Exit0 = error(E) )),
    ( integer(Exit0) -> Exit = Exit0 ; Exit = 127 ),
    format(atom(LogFile), '~w/test.log', [Dir]),
    write_file_from_codes(LogFile, OutCodes),
    ( Exit =:= 0 -> Pass = true ; Pass = false ),
    ck_bool(Pass, PassJ),
    Result = json([id-Id, entry-Entry, source-class_library,
                  library-LibFile, language-python,
                  test_count-NTests, pass-PassJ, exit-Exit,
                  log-LogFile]),
    wp_write_json_file(Dir, 'result.json', Result),
    Row = json([id-Id, entry-Entry, pass-PassJ, exit-Exit,
                tests-NTests, source-class_library, library-LibFile,
                language-python, calls-0, log-LogFile]).

ck_task_row(Task, Row) :-
    ck_get(Task, id, '', Id),
    ck_get(Task, entry, '', Entry),
    ck_get(Task, tests, [], Tests), length(Tests, N),
    Row = json([id-Id, entry-Entry, pass- @(false), exit-not_run,
                tests-N, source-class_library, language-python, calls-0]).

ck_clean_dir(Dir) :-
    format(atom(Cmd), 'rm -rf "~w"', [Dir]),
    catch(proc_run(Cmd, 10000, _, _), _, true).

ck_ensure_dir(Dir) :-
    catch(make_directory(Dir), _, true).

ck_copy_file(Src, Dir, Name) :-
    read_file_to_codes(Src, Codes),
    format(atom(Dst), '~w/~w', [Dir, Name]),
    write_file_from_codes(Dst, Codes).

ck_write_test(Dir, Entry, Tests) :-
    atomic_list_concat(Tests, '\n', TestsText),
    format(atom(Script),
           'import os, sys~nsys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))~nfrom solution import ~w~n~w~nprint("class ok")~n',
           [Entry, TestsText]),
    atom_codes(Script, Codes),
    format(atom(File), '~w/test.py', [Dir]),
    write_file_from_codes(File, Codes).

ck_write_outputs(Out, Rows) :-
    findall(Cs, (member(R, Rows), json_codes(R, Codes), append(Codes, [10], Cs)), Lines),
    append(Lines, All),
    format(atom(RowsFile), '~w/rows.jsonl', [Out]),
    write_file_from_codes(RowsFile, All),
    length(Rows, N),
    findall(1, (member(R, Rows), ck_get(R, pass, @(false), P), P == @(true)), PL),
    length(PL, Passed),
    Summary = json([tool-bugyguard, kind-'class-kernel', source-class_library,
                    total-N, passed-Passed,
                    languages-['python'], rows-Rows]),
    wp_write_json_file(Out, 'summary.json', Summary),
    ck_write_md(Out, Rows, Passed, N).

ck_write_md(Out, Rows, Passed, N) :-
    findall(Line, (member(R, Rows),
                   ck_get(R, id, '', Id), ck_get(R, entry, '', E),
                   ck_get(R, pass, @(false), P),
                   ck_get(R, tests, 0, T),
                   format(atom(Line), '- ~w (~w): ~w, ~w tests~n',
                          [Id, E, P, T])), Lines),
    atomic_list_concat(Lines, '', Body),
    format(atom(Title), '# bugyguard class kernel (reasoning Python class libraries)~n~nPassed ~w/~w; model calls 0.~n~n', [Passed, N]),
    atom_concat(Title, Body, Text),
    atom_codes(Text, Codes),
    format(atom(File), '~w/report.md', [Out]),
    write_file_from_codes(File, Codes).

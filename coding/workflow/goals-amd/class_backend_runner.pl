%% coding/workflow/goals-amd/class_backend_runner.pl -- Cocolog runner for
%% bugyguard's BTree and MVCCStore class backends.
%%
%% Runs the exact master test blocks from coding/workflow/suites/evm_tasks.json
%% against:
%%   python   - coding/workflow/class_libraries/{btree,mvcc}.py
%%   c        - coding/workflow/class_libraries_c/{btree,mvcc}.c
%%              compiled to a shared library and called through the ctypes
%%              adapter copied as solution.py
%%   cocolog  - coding/workflow/class_libraries_cocolog/{btree,mvcc}.pl
%%              exercised through a persistent Cocolog process adapter copied
%%              as solution.py
%%
%% Writes evidence (rows.jsonl, summary.json, report.md, logs/, results/) to
%% DIR, or without --out to a new directory of its own below
%% coding/workflow/runs/: the recorded run stands in
%% coding/workflow/goals-amd/class-backends/.  The generated
%% solution.py/test.py stand in a temporary directory, which goes at the
%% end, or stay under --work DIR.  Each selected task has a row for each
%% backend, and the exit status is 0 only when every row passed: its program
%% ended with 0, and each of its test blocks came to its end.  The C sources
%% are compiled with clang, and the Cocolog adapters run the cocolog that
%% runs this file.
%%
%% Usage (from the repository root):
%%   cocolog -s coding/workflow/goals-amd/class_backend_runner.pl -- \
%%       [--out DIR] [--work DIR] [--bank FILE] [--ids id,id] \
%%       [--backends python,c,cocolog] [--list]

:- use_module('coding/shell.pl').
:- use_module(library(json)).
:- use_module(library(os)).
:- use_module(library(process)).
:- set_prolog_flag(double_quotes, string).

main :-
    current_prolog_flag(argv, [_|Args0]),
    catch(
        ( cb_main(Args0) -> halt(0) ; halt(1) ),
        E,
        ( format(user_error, 'class_backend_runner error: ~q~n', [E]), halt(1) )
    ).

%% ---- argument parsing -------------------------------------------------
cb_collect_flags([], []).
cb_collect_flags(['--out', X|As], [out-X|Rest]) :- !,
    cb_collect_flags(As, Rest).
cb_collect_flags(['--work', X|As], [work-X|Rest]) :- !,
    cb_collect_flags(As, Rest).
cb_collect_flags(['--bank', X|As], [bank-X|Rest]) :- !,
    cb_collect_flags(As, Rest).
cb_collect_flags(['--ids', X|As], [ids-X|Rest]) :- !,
    cb_collect_flags(As, Rest).
cb_collect_flags(['--backends', X|As], [backends-X|Rest]) :- !,
    cb_collect_flags(As, Rest).
cb_collect_flags(['--list'|As], [list-true|Rest]) :- !,
    cb_collect_flags(As, Rest).
cb_collect_flags([X|_], _) :-
    format(atom(M), 'unknown argument ~w', [X]),
    throw(cb_error(M)).

cb_split_csv(X, Atoms) :-
    split_string(X, ",", "", Parts),
    findall(A, (member(S, Parts), atom_string(A, S)), Atoms).

cb_main(Args) :-
    cb_collect_flags(Args, Flags),
    (   memberchk(out-O0, Flags) -> Out = O0
    ;   get_time(Now), Ms is round(Now * 1000), os_pid(Pid),
        format(atom(Out), 'coding/workflow/runs/class-backends-~d-~d', [Ms, Pid])
    ),
    ( memberchk(work-W0, Flags) -> Work = W0 ; Work = '' ),
    ( memberchk(bank-B0, Flags) -> Bank = B0 ; Bank = 'coding/workflow/suites/evm_tasks.json' ),
    ( memberchk(ids-I0, Flags) -> cb_split_csv(I0, Ids) ; Ids = [] ),
    ( memberchk(backends-K0, Flags) -> cb_split_csv(K0, Backends) ; Backends = [python, c, cocolog] ),
    findall(B, (member(B, Backends), memberchk(B, [python, c, cocolog])), GoodBackends),
    length(GoodBackends, NGB), length(Backends, NB),
    ( NGB =:= NB -> true ; throw(cb_error('backends must be python,c,cocolog')) ),
    cb_load_tasks(Bank, Tasks),
    cb_select(Tasks, Ids, Selected),
    forall(( member(Id, Ids), cb_select(Tasks, [Id], []) ),
           ( format(atom(NoTask), 'the bank has no task ~w', [Id]), throw(cb_error(NoTask)) )),
    ( Selected == [] -> throw(cb_error('no master class tasks selected')) ; true ),
    ( memberchk(list-true, Flags) ->
        cb_print_list(Selected, Backends)
    ; forall(member(T, Selected), cb_safe_id(T)),
      cb_run_in(Work, Selected, Backends, Out)
    ).

%% With no --work the directory is the run's own, and it goes at the end.
cb_run_in('', Tasks, Backends, Out) :- !,
    tmp_file(class_backends, Work),
    setup_call_cleanup(true, cb_run_all(Tasks, Backends, Out, Work),
                       cb_remove([Work])).
cb_run_in(Work, Tasks, Backends, Out) :-
    cb_run_all(Tasks, Backends, Out, Work).

%% A task's id names its work directory, which a run clears: it is a name,
%% and no path to another directory.
cb_safe_id(Task) :-
    cb_get(Task, id, '', Id0), cb_atom(Id0, Id),
    (   Id \== '', Id \== '.',
        \+ ( member(S, ['/', '\\', '..']), sub_atom(Id, _, _, _, S) )
    ->  true
    ;   format(atom(M), 'the task id ~q is no name for a directory', [Id]),
        throw(cb_error(M))
    ).

cb_print_list(Tasks, Backends) :-
    format("class-backend runner list (backends: ~w)~n", [Backends]),
    forall(member(T, Tasks),
           ( cb_get(T, id, '', Id),
             cb_get(T, entry, '', Entry),
             cb_get(T, tests, [], Tests),
             length(Tests, NTests),
             format("task: ~w entry=~w tests=~w~n", [Id, Entry, NTests])
           )).

cb_load_tasks(File, Tasks) :-
    ( exists_file(File) -> true ; throw(cb_error('task bank does not exist')) ),
    (   catch(
            ( read_file_to_codes(File, Codes),
              atom_codes(A, Codes),
              json_parse(A, json(Pairs))
            ),
            _, fail
        ),
        memberchk(tasks-Tasks, Pairs),
        is_list(Tasks), Tasks \== []
    ->  true
    ;   throw(cb_error('the task bank is no JSON object with a non-empty list tasks'))
    ).

cb_get(json(Pairs), Key, Default, Value) :-
    ( memberchk(Key-V, Pairs) -> Value = V ; Value = Default ).

cb_atom(X, A) :-
    ( atom(X) -> A = X ; string(X) -> atom_string(A, X) ; format(atom(A), '~w', [X]) ).

cb_select(Tasks, [], Selected) :- !,
    findall(T, (
        member(T, Tasks),
        cb_get(T, difficulty, '', Diff), Diff == master,
        cb_get(T, entry, '', Entry),
        memberchk(Entry, ['BTree', 'MVCCStore'])
    ), Selected).
cb_select(Tasks, Ids, Selected) :-
    findall(T, (
        member(T, Tasks),
        cb_get(T, id, '', TId),
        cb_atom(TId, TIdA), downcase_atom(TIdA, TIdL),
        member(Id, Ids),
        cb_atom(Id, IdA), downcase_atom(IdA, IdL),
        TIdL == IdL
    ), Selected).

%% ---- backend file layout ---------------------------------------------
cb_py_file('BTree', 'btree.py').
cb_py_file('MVCCStore', 'mvcc.py').

cb_c_names('BTree', 'btree.c', 'libbtree.so', 'btree_adapter.py').
cb_c_names('MVCCStore', 'mvcc.c', 'libmvcc.so', 'mvcc_adapter.py').

cb_co_names('BTree', 'btree.pl', 'btree_server.pl', 'btree_adapter.py').
cb_co_names('MVCCStore', 'mvcc.pl', 'mvcc_server.pl', 'mvcc_adapter.py').

cb_source_path('BTree', python, 'coding/workflow/class_libraries/btree.py').
cb_source_path('MVCCStore', python, 'coding/workflow/class_libraries/mvcc.py').
cb_source_path('BTree', c, 'coding/workflow/class_libraries_c/btree.c').
cb_source_path('MVCCStore', c, 'coding/workflow/class_libraries_c/mvcc.c').
cb_source_path('BTree', cocolog, 'coding/workflow/class_libraries_cocolog/btree.pl').
cb_source_path('MVCCStore', cocolog, 'coding/workflow/class_libraries_cocolog/mvcc.pl').

%% ---- orchestration ----------------------------------------------------
cb_run_all(Tasks, Backends, Out, Work) :-
    format(atom(LogDir), '~w/logs', [Out]),
    format(atom(ResDir), '~w/results', [Out]),
    cb_ensure_dir(Out),
    cb_own_out(Out),
    cb_ensure_dir(LogDir),
    cb_ensure_dir(ResDir),
    cb_forget(Out, Tasks),
    findall(Row, (
        member(T, Tasks),
        member(B, Backends),
        cb_task(B, T, Out, Work, Row)
    ), Rows),
    cb_write_jsonl(Out, 'rows.jsonl', Rows),
    cb_write_summary(Out, Rows, Backends),
    cb_write_report(Out, Rows, Backends),
    length(Rows, N),
    findall(1, (member(R, Rows), cb_get(R, pass, @(false), P), P == @(true)), PL),
    length(PL, Passed),
    findall(T, (member(R, Rows), cb_get(R, tests, 0, T)), Ts), cb_sum(Ts, TotalT),
    findall(T, (member(R, Rows), cb_get(R, passed_tests, 0, T)), PTs), cb_sum(PTs, PassedT),
    format("class backends: ~w/~w rows passed; tests ~w/~w blocks; model calls 0; out=~w~n",
           [Passed, N, PassedT, TotalT, Out]),
    ( Passed =:= N -> true ; fail ).

%% A report of somebody else is not written over: the summary of a run of this
%% program says that it ran there. An empty file is what a full disk leaves.
cb_own_out(Out) :-
    format(atom(Summary), '~w/summary.json', [Out]),
    (   catch(( read_file_to_codes(Summary, Codes), atom_codes(A, Codes), json_parse(A, J) ), _, fail),
        J = json(_), cb_get(J, kind, '', 'class-backends')
    ->  true
    ;   member(Name, ['summary.json', 'report.md']),
        format(atom(File), '~w/~w', [Out, Name]), exists_file(File), \+ size_file(File, 0)
    ->  format(atom(M), 'the output directory has a ~w that no run wrote: name another one', [Name]),
        throw(cb_error(M))
    ;   true
    ).

%% What an earlier run wrote goes first, by name, and no other file: OUT can be
%% a directory whose logs/ or results/ are somebody else's.
cb_forget(Out, Tasks) :-
    findall(File, ( cb_written(Out, Tasks, File), exists_file(File) ), Files0),
    sort(Files0, Files),
    forall(member(File, Files), delete_file(File)).

cb_written(Out, _, File) :-
    member(Name, ['report.md', 'summary.json', 'rows.jsonl']),
    format(atom(File), '~w/~w', [Out, Name]).
cb_written(Out, Tasks, File) :-
    member(Task, Tasks), cb_get(Task, id, '', Id),
    member(Backend, [python, c, cocolog]), member(Dir-Ext, [logs-log, results-json]),
    format(atom(File), '~w/~w/~w_~w.~w', [Out, Dir, Backend, Id, Ext]).
cb_written(Out, _, File) :-                   % of tasks that this run does not ask
    format(atom(Rows), '~w/rows.jsonl', [Out]),
    catch(( read_file_to_codes(Rows, Codes), atom_codes(Text, Codes) ), _, fail),
    atomic_list_concat(Lines, '\n', Text),
    member(L, Lines), catch(json_parse(L, Row), _, fail), Row = json(_),
    member(Key-Dir, [log-logs, result-results]),
    cb_get(Row, Key, '', F0), cb_atom(F0, F), F \== '', file_base_name(F, Base),
    format(atom(File), '~w/~w/~w', [Out, Dir, Base]).

%% A task that fails or raises has a row too, which did not pass, and the
%% reason goes to the error output.
cb_task(Backend, Task, Out, Work, Row) :-
    (   catch(cb_run_task(Backend, Task, Out, Work, Row0), E, true)
    ->  ( var(E) -> Row = Row0 ; E = cb_error(Why) -> cb_not_run(Backend, Task, Why, Row) ; cb_not_run(Backend, Task, E, Row) )
    ;   cb_not_run(Backend, Task, 'no class library has its entry, or a file cannot be read', Row)
    ).

cb_run_task(Backend, Task, Out, Work, Row) :-
    cb_get(Task, id, '', Id),
    cb_get(Task, entry, '', Entry),
    cb_get(Task, tests, [], Tests),
    length(Tests, NTests),
    cb_source_path(Entry, Backend, SrcPath),
    format(atom(WorkDir), '~w/~w_~w', [Work, Backend, Id]),
    format(atom(LogDir), '~w/logs', [Out]),
    format(atom(ResDir), '~w/results', [Out]),
    format(atom(LogFile), '~w/~w_~w.log', [LogDir, Backend, Id]),
    format(atom(ResFile), '~w/~w_~w.json', [ResDir, Backend, Id]),
    cb_reset_dir(WorkDir),
    cb_prepare(Backend, Entry, WorkDir),
    cb_write_test(WorkDir, Entry, Tests),
    cb_run_backend(Backend, Entry, WorkDir, Cmd, BuildCodes, BuildExit,
                   TestCodes, Exit),
    cb_passed_blocks(TestCodes, PassedBlocks),
    ( Exit =:= 0, NTests > 0, PassedBlocks =:= NTests ->
        Pass = true, PassJ = @(true)
    ; Pass = false, PassJ = @(false)
    ),
    cb_write_log(LogFile, Backend, Id, Cmd, BuildCodes, BuildExit,
                 TestCodes, Exit, Pass),
    Result = json([id-Id, entry-Entry, backend-Backend, language-Backend,
                  source-SrcPath, tests-NTests, passed_tests-PassedBlocks,
                  pass-PassJ, exit-Exit, log-LogFile]),
    cb_write_json_file(ResFile, Result),
    Row = json([id-Id, entry-Entry, backend-Backend, language-Backend,
                source-SrcPath, tests-NTests, passed_tests-PassedBlocks,
                pass-PassJ, exit-Exit, log-LogFile, result-ResFile]).

cb_not_run(Backend, Task, Why, Row) :-
    cb_get(Task, id, '', Id),
    cb_get(Task, entry, '', Entry),
    format(user_error, 'class backends: ~w on ~w could not run: ~w~n', [Id, Backend, Why]),
    cb_get(Task, tests, [], Tests),
    ( is_list(Tests) -> length(Tests, NTests) ; NTests = 0 ),
    Row = json([id-Id, entry-Entry, backend-Backend, language-Backend,
                source-'', tests-NTests, passed_tests-0,
                pass- @(false), exit-not_run, log-'', result-'']).

cb_reset_dir(Dir) :-
    cb_remove([Dir]),
    cb_ensure_dir(Dir).

cb_remove(Dirs) :-
    findall(Q, (member(D, Dirs), codegen_shell_quote(D, Q)), Qs),
    atomic_list_concat(['rm -rf'|Qs], ' ', Cmd),
    catch(proc_run(Cmd, 10000, _, _), _, true).

cb_ensure_dir(Dir) :-
    codegen_shell_quote(Dir, Q),
    format(atom(Cmd), 'mkdir -p ~w 2>/dev/null', [Q]),
    catch(proc_run(Cmd, 10000, _, Exit), _, Exit = 1),
    (   Exit == 0 -> true
    ;   format(atom(M), 'the directory ~w cannot be made', [Dir]), throw(cb_error(M))
    ).

cb_write_codes(File, Codes) :-
    (   write_file_from_codes(File, Codes) -> true
    ;   format(atom(M), '~w cannot be written', [File]), throw(cb_error(M))
    ).

cb_copy_file(Src, Dst) :-
    read_file_to_codes(Src, Codes),
    cb_write_codes(Dst, Codes).

cb_prepare(python, Entry, Dir) :-
    cb_py_file(Entry, F),
    format(atom(Src), 'coding/workflow/class_libraries/~w', [F]),
    format(atom(Dst), '~w/solution.py', [Dir]),
    cb_copy_file(Src, Dst).

cb_prepare(c, Entry, Dir) :-
    cb_c_names(Entry, CFile, _LibFile, Adapter),
    format(atom(SrcC), 'coding/workflow/class_libraries_c/~w', [CFile]),
    format(atom(DstC), '~w/~w', [Dir, CFile]),
    cb_copy_file(SrcC, DstC),
    format(atom(SrcA), 'coding/workflow/class_libraries_c/~w', [Adapter]),
    format(atom(DstA), '~w/solution.py', [Dir]),
    cb_copy_file(SrcA, DstA).

cb_prepare(cocolog, Entry, Dir) :-
    cb_co_names(Entry, Impl, Server, Adapter),
    format(atom(SrcI), 'coding/workflow/class_libraries_cocolog/~w', [Impl]),
    format(atom(DstI), '~w/~w', [Dir, Impl]),
    cb_copy_file(SrcI, DstI),
    format(atom(SrcS), 'coding/workflow/class_libraries_cocolog/~w', [Server]),
    format(atom(DstS), '~w/~w', [Dir, Server]),
    cb_copy_file(SrcS, DstS),
    format(atom(SrcA), 'coding/workflow/class_libraries_cocolog/~w', [Adapter]),
    format(atom(DstA), '~w/solution.py', [Dir]),
    cb_copy_file(SrcA, DstA).

%% ---- generated master test script ------------------------------------
cb_write_test(Dir, Entry, Tests) :-
    cb_test_pieces(Tests, 0, Pieces),
    atomic_list_concat(Pieces, '', Body),
    format(atom(Header),
           'import os, sys~nsys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))~nfrom solution import ~w~n',
           [Entry]),
    format(atom(Footer), 'print("class ok")~n', []),
    atomic_list_concat([Header, Body, Footer], '', Script),
    atom_codes(Script, Codes),
    format(atom(File), '~w/test.py', [Dir]),
    cb_write_codes(File, Codes).

cb_test_pieces([], _, []).
cb_test_pieces([Test|Tests], I, [Piece|Rest]) :-
    format(atom(Piece),
           'print("BLOCK ~w start")~n~w~nprint("BLOCK ~w ok")~n',
           [I, Test, I]),
    I1 is I + 1,
    cb_test_pieces(Tests, I1, Rest).

cb_passed_blocks(TestCodes, N) :-
    atom_codes(A, TestCodes),
    split_string(A, '\n', "", Lines),
    findall(1, (
        member(Line, Lines),
        sub_string(Line, 0, 6, _, "BLOCK "),
        sub_string(Line, _, 3, 0, " ok")
    ), Ms),
    length(Ms, N).

%% ---- backend execution ------------------------------------------------
cb_proc(Cmd, Timeout, Codes, Exit) :-
    catch(
        proc_run(Cmd, Timeout, Codes, Exit0),
        E,
        ( format(atom(Err), 'proc error: ~q~n', [E]),
          atom_codes(Codes, Err),
          Exit0 = 127
        )
    ),
    ( integer(Exit0) -> Exit = Exit0 ; Exit = 127 ).

%% The tests are the bank file's text: the program that runs them sees no key.
cb_run_backend(python, _Entry, WorkDir, Cmd, [], 0, TestCodes, Exit) :-
    codegen_shell_quote(WorkDir, QDir), codegen_env_prefix('', Env),
    format(atom(Cmd), 'cd ~w && ~wpython3 -B test.py 2>&1', [QDir, Env]),
    cb_proc(Cmd, 120000, TestCodes, Exit).

cb_run_backend(c, Entry, WorkDir, Cmd, BuildCodes, BuildExit, TestCodes, Exit) :-
    cb_c_names(Entry, CFile, LibFile, _Adapter),
    codegen_shell_quote(WorkDir, QDir),
    format(atom(BuildCmd),
           'cd ~w && clang -O2 -std=c11 -fPIC -shared ~w -o ~w 2>&1',
           [QDir, CFile, LibFile]),
    cb_proc(BuildCmd, 120000, BuildCodes, BuildExit),
    ( BuildExit =:= 0 ->
        codegen_env_prefix('', Env),
        format(atom(TestCmd), 'cd ~w && ~wpython3 -B test.py 2>&1', [QDir, Env]),
        cb_proc(TestCmd, 120000, TestCodes, Exit),
        format(atom(Cmd), '~w ; ~w', [BuildCmd, TestCmd])
    ; TestCodes = [],
      Exit = BuildExit,
      format(atom(Cmd), '~w', [BuildCmd])
    ).

cb_run_backend(cocolog, _Entry, WorkDir, Cmd, [], 0, TestCodes, Exit) :-
    current_prolog_flag(executable, Exe),
    codegen_shell_quote(Exe, QExe),
    codegen_shell_quote(WorkDir, QDir), codegen_env_prefix('', Env),
    format(atom(Cmd),
           'cd ~w && COCOLOG_BIN=~w ~wpython3 -B test.py 2>&1',
           [QDir, QExe, Env]),
    cb_proc(Cmd, 120000, TestCodes, Exit).

cb_write_log(File, Backend, Id, Cmd, BuildCodes, BuildExit,
             TestCodes, Exit, Pass) :-
    ( Pass == true -> PW = 'PASS' ; PW = 'FAIL' ),
    format(atom(Header),
           '[backend=~w]~n[task=~w]~n[cmd] ~w~n[build_exit=~w]~n[test_exit=~w]~n[result=~w]~n--- build/test output ---~n',
           [Backend, Id, Cmd, BuildExit, Exit, PW]),
    atom_codes(Header, H),
    append(H, BuildCodes, A1),
    append(A1, TestCodes, All),
    cb_write_codes(File, All).

%% ---- evidence output --------------------------------------------------
cb_sum([], 0).
cb_sum([H|T], S) :-
    cb_sum(T, S0),
    S is H + S0.

cb_write_json_file(File, Json) :-
    json_codes(Json, Codes),
    append(Codes, [10], Cs),
    cb_write_codes(File, Cs).

cb_write_jsonl(Out, Name, Rows) :-
    findall(Cs, (
        member(Row, Rows),
        json_codes(Row, Codes),
        append(Codes, [10], Cs)
    ), Lines),
    append(Lines, All),
    format(atom(File), '~w/~w', [Out, Name]),
    cb_write_codes(File, All).

cb_backend_stats(Backend, Rows,
                 json([backend-Backend, total-N, passed-Passed,
                       tests-TT, passed_tests-PT])) :-
    findall(R, (
        member(R, Rows),
        cb_get(R, backend, '', RB),
        RB == Backend
    ), Rs),
    length(Rs, N),
    findall(1, (
        member(R, Rs),
        cb_get(R, pass, @(false), P),
        P == @(true)
    ), PL),
    length(PL, Passed),
    findall(T, (member(R, Rs), cb_get(R, tests, 0, T)), Ts),
    cb_sum(Ts, TT),
    findall(T, (member(R, Rs), cb_get(R, passed_tests, 0, T)), PTs),
    cb_sum(PTs, PT).

cb_write_summary(Out, Rows, Backends) :-
    length(Rows, N),
    findall(1, (member(R, Rows), cb_get(R, pass, @(false), P), P == @(true)), PL),
    length(PL, Passed),
    findall(T, (member(R, Rows), cb_get(R, tests, 0, T)), Ts),
    cb_sum(Ts, TT),
    findall(T, (member(R, Rows), cb_get(R, passed_tests, 0, T)), PTs),
    cb_sum(PTs, PT),
    findall(BS, (
        member(B, Backends),
        cb_backend_stats(B, Rows, BS)
    ), BackendStats),
    Summary = json([tool-bugyguard, kind-'class-backends',
                    source-'reasoning_class_libraries', model_calls-0,
                    out-Out, total-N, passed-Passed,
                    tests_total-TT, tests_passed-PT,
                    backends-BackendStats, rows-Rows]),
    format(atom(File), '~w/summary.json', [Out]),
    cb_write_json_file(File, Summary).

cb_pass_word(@(true), 'PASS') :- !.
cb_pass_word(@(false), 'FAIL') :- !.
cb_pass_word(X, X).

cb_write_report(Out, Rows, Backends) :-
    length(Rows, N),
    findall(1, (member(R, Rows), cb_get(R, pass, @(false), P), P == @(true)), PL),
    length(PL, Passed),
    findall(T, (member(R, Rows), cb_get(R, tests, 0, T)), Ts),
    cb_sum(Ts, TT),
    findall(T, (member(R, Rows), cb_get(R, passed_tests, 0, T)), PTs),
    cb_sum(PTs, PT),
    findall(BLine, (
        member(B, Backends),
        cb_backend_stats(B, Rows,
                         json([backend-B, total-BN, passed-BP,
                               tests-BT, passed_tests-BPT])),
        format(atom(BLine), '- ~w: ~w/~w rows passed; ~w/~w test blocks passed~n',
               [B, BP, BN, BPT, BT])
    ), BackendLines),
    atomic_list_concat(BackendLines, '', BackendText),
    findall(RLine, (
        member(R, Rows),
        cb_get(R, backend, '', RB),
        cb_get(R, id, '', RId),
        cb_get(R, entry, '', RE),
        cb_get(R, tests, 0, RT),
        cb_get(R, passed_tests, 0, RPT),
        cb_get(R, pass, @(false), RPass),
        cb_pass_word(RPass, RPW),
        cb_get(R, exit, 0, REx),
        format(atom(RLine),
               '| ~w | ~w | ~w | ~w/~w | ~w | ~w |~n',
               [RB, RId, RE, RPT, RT, RPW, REx])
    ), RowLines),
    atomic_list_concat(RowLines, '', RowText),
    format(atom(ReportText),
           '# bugyguard class backends on master class tests~n~nPassed ~w/~w task-backend rows; passed ~w/~w test blocks; model calls 0.~n~nBackends:~n~w~n| backend | task | entry | tests passed | result | exit |~n|---|---|---|---|---|---|~n~w',
           [Passed, N, PT, TT, BackendText, RowText]),
    format(atom(File), '~w/report.md', [Out]),
    atom_codes(ReportText, Codes),
    cb_write_codes(File, Codes).

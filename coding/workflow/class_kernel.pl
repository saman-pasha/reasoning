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
%% <out>/rows.jsonl, <out>/summary.json and <out>/report.md. Each selected
%% task has a row, and pass is true only when every row passed: its program
%% ended with 0 after its last test, and it has tests. Action list runs
%% nothing and passes.

:- use_module('coding/workflow/prompt_workflow.pl').
:- use_module('coding/shell.pl').
:- use_module(library(json)).
:- use_module(library(os)).
:- use_module(library(process)).

:- set_prolog_flag(double_quotes, string).

workflow_class_kernel_run(Options, Report) :-
    get_time(T0),
    wp_opt(Options, action, run, A0), ck_atom(A0, A1), downcase_atom(A1, Action),
    ( memberchk(Action, [run, list]) -> true ; throw(ck_error('action must be run or list')) ),
    wp_opt(Options, bank_file, 'coding/workflow/suites/evm_tasks.json', BF0),
    ck_atom(BF0, BF), ck_abs(BF, BankFile),
    wp_opt(Options, id, '', Id0), ck_atom(Id0, IdFilter),
    wp_opt(Options, out, '', Out0), ck_atom(Out0, OutRel),
    ( OutRel == '' -> wp_runs_dir('class-kernel', OutRaw) ; OutRaw = OutRel ),
    ck_abs(OutRaw, Out),
    wp_ensure_dir(Out),
    ( exists_directory(Out) -> true ; format(atom(NoDir), 'the directory ~w cannot be made', [Out]), throw(ck_error(NoDir)) ),
    catch(wp_own_out(Out, '', ['summary.json', 'report.md', 'rows.jsonl']), wp_bad_paths(NotOwn), throw(ck_error(NotOwn))),
    ck_forget_report(Out),
    ck_load_bank(BankFile, Tasks),
    ck_select(Tasks, IdFilter, Selected),
    ( Selected == [] -> throw(ck_error('no class-library master tasks selected')) ; true ),
    forall(member(T, Selected), ck_safe_id(T)),
    ( Action == run -> forall(member(T1, Selected), ck_free_dir(T1, Out)) ; true ),
    findall(Row, (member(T, Selected), ck_task(T, Out, Action, Row)), Rows),
    ck_write_outputs(Out, Rows),
    length(Rows, N),
    findall(1, (member(R, Rows), ck_get(R, pass, @(false), Pass), Pass == @(true)), PL),
    length(PL, Passed),
    ( ( Action == list ; N > 0, Passed =:= N ) -> Pass = true ; Pass = false ),
    get_time(T1), Sec0 is T1 - T0, Sec is round(Sec0*1000)/1000,
    Zero = json([calls-0, prompt_tokens-0, completion_tokens-0, seconds-0]),
    ck_bool(Pass, PassJ),
    Quality = json([pass-PassJ, action-Action, total-N, passed-Passed,
                    source-class_library, languages-['python'], out-Out,
                    rows-Rows]),
    Report = wp_report(Pass, Quality, Zero, class_kernel, Sec, Out).

%% A task's id names its directory, which a run clears: it is a name, and no
%% path to another directory.
ck_safe_id(Task) :-
    ck_get(Task, id, '', Id0), ck_atom(Id0, Id),
    (   Id \== '', Id \== '.',
        \+ ( member(S, ['/', '\\', '..']), sub_atom(Id, _, _, _, S) )
    ->  true
    ;   format(atom(M), 'the task id ~q is no name for a directory', [Id]),
        throw(ck_error(M))
    ).

%% A run clears the directory of each of its tasks. Where one stands that no run made, it
%% does not begin.
ck_free_dir(Task, Out) :-
    ck_get(Task, id, '', Id), ck_get(Task, entry, '', Entry),
    format(atom(Dir), '~w/~w', [Out, Id]),
    (   exists_directory(Dir), \+ ck_run_dir(Dir, Entry)
    ->  format(atom(M), 'the output directory has a ~w that no run wrote: name another one', [Id]), throw(ck_error(M))
    ;   true
    ).

%% The directory of a task in a run: test.py begins as the kernel writes it. Before that
%% file is whole, no other stands there than the library's text, or as much of it as the
%% disk took.
ck_run_dir(Dir, Entry) :-
    (   ck_text_in(Dir, 'test.py', Test), Test \== [] -> ck_test_head(Head), atom_codes(Head, H), append(H, _, Test)
    ;   directory_files(Dir, Names),
        forall(( member(N, Names), \+ memberchk(N, ['.', '..']) ), ck_first_file(N, Dir, Entry))
    ), !.

ck_first_file('test.py', Dir, _) :- ck_text_in(Dir, 'test.py', []).
ck_first_file('solution.py', Dir, Entry) :-
    ck_text_in(Dir, 'solution.py', Solution), ck_entry_lib(Entry, _), ck_library_for(Entry, Lib),
    read_file_to_codes(Lib, Library), append(Solution, _, Library), !.

ck_text_in(Dir, Name, Codes) :- format(atom(File), '~w/~w', [Dir, Name]), exists_file(File), read_file_to_codes(File, Codes).

%% A run that an error ends leaves no report of an earlier one.
ck_forget_report(Out) :-
    forall(( member(F, ['report.md', 'summary.json', 'rows.jsonl']),
             format(atom(File), '~w/~w', [Out, F]), exists_file(File) ),
           catch(delete_file(File), _, true)).

ck_bool(true, @(true)) :- !.
ck_bool(false, @(false)).

ck_load_bank(File, Tasks) :-
    ( exists_file(File) -> true ; throw(ck_error('task bank does not exist')) ),
    (   catch(( read_file_to_codes(File, Codes), atom_codes(A, Codes),
                json_parse(A, json(Pairs)) ), _, fail),
        memberchk(tasks-Tasks, Pairs),
        is_list(Tasks), Tasks \== []
    ->  true
    ;   throw(ck_error('the task bank is no JSON object with a non-empty list tasks'))
    ).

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

%% A task that fails or raises has a row too, not_run and no pass, and the
%% reason goes to the error output.
ck_task(Task, Out, Action, Row) :-
    (   catch(ck_run_task(Task, Out, Action, Row0), E, true)
    ->  ( var(E) -> Row = Row0 ; E = ck_error(Why) -> ck_not_run(Task, Why, Row) ; ck_not_run(Task, E, Row) )
    ;   ck_not_run(Task, 'a file of it cannot be read or written', Row)
    ).

ck_not_run(Task, Why, Row) :-
    ck_get(Task, id, '', Id),
    format(user_error, "class kernel: the task ~w could not run: ~w~n", [Id, Why]),
    ck_task_row(Task, Row).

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
    codegen_shell_quote(Dir, QDir),
    wp_closed_cmd('python3 -B test.py', Closed),        % the tests are the bank file's text
    format(atom(Cmd), 'cd ~w && ~w 2>&1', [QDir, Closed]),
    catch(proc_run(Cmd, 120000, OutCodes, Exit0), E,
          ( OutCodes = [], Exit0 = error(E) )),
    ( integer(Exit0) -> Exit = Exit0 ; Exit = 127 ),
    format(atom(LogFile), '~w/test.log', [Dir]),
    write_file_from_codes(LogFile, OutCodes),
    ( Exit =:= 0, NTests > 0, ck_ended(OutCodes) -> Pass = true ; Pass = false ),
    ck_bool(Pass, PassJ),
    Result = json([id-Id, entry-Entry, source-class_library,
                  library-LibFile, language-python,
                  test_count-NTests, pass-PassJ, exit-Exit,
                  log-LogFile]),
    wp_write_json_file(Dir, 'result.json', Result),
    Row = json([id-Id, entry-Entry, pass-PassJ, exit-Exit,
                tests-NTests, source-class_library, library-LibFile,
                language-python, calls-0, log-LogFile]).

%% The test's last line is there: a test that ends the program before it
%% ends with 0 too.
ck_ended(OutCodes) :-
    atom_codes(Text, OutCodes), sub_atom(Text, _, _, _, 'class ok\n'), !.

ck_task_row(Task, Row) :-
    ck_get(Task, id, '', Id),
    ck_get(Task, entry, '', Entry),
    ck_get(Task, tests, [], Tests), ( is_list(Tests) -> length(Tests, N) ; N = 0 ),
    Row = json([id-Id, entry-Entry, pass- @(false), exit-not_run,
                tests-N, source-class_library, language-python, calls-0]).

ck_clean_dir(Dir) :-
    codegen_shell_quote(Dir, QDir),
    atom_concat('rm -rf ', QDir, Cmd),
    catch(proc_run(Cmd, 10000, _, _), _, true).

ck_ensure_dir(Dir) :-
    catch(make_directory(Dir), _, true).

ck_copy_file(Src, Dir, Name) :-
    read_file_to_codes(Src, Codes),
    format(atom(Dst), '~w/~w', [Dir, Name]),
    write_file_from_codes(Dst, Codes).

ck_test_head('import os, sys\nsys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))\nfrom solution import ').

ck_write_test(Dir, Entry, Tests) :-
    atomic_list_concat(Tests, '\n', TestsText), ck_test_head(Head),
    format(atom(Script), '~w~w~n~w~nprint("class ok")~n', [Head, Entry, TestsText]),
    atom_codes(Script, Codes),
    format(atom(File), '~w/test.py', [Dir]),
    write_file_from_codes(File, Codes).

ck_write_outputs(Out, Rows) :-
    findall(Cs, (member(R, Rows), json_codes(R, Codes), append(Codes, [10], Cs)), Lines),
    append(Lines, All),
    format(atom(RowsFile), '~w/rows.jsonl', [Out]),
    ck_written(write_file_from_codes(RowsFile, All), Out, 'rows.jsonl'),
    length(Rows, N),
    findall(1, (member(R, Rows), ck_get(R, pass, @(false), P), P == @(true)), PL),
    length(PL, Passed),
    Summary = json([tool-bugyguard, kind-'class-kernel', source-class_library,
                    total-N, passed-Passed,
                    languages-['python'], rows-Rows]),
    ck_written(wp_write_json_file(Out, 'summary.json', Summary), Out, 'summary.json'),
    ck_written(ck_write_md(Out, Rows, Passed, N), Out, 'report.md').

ck_written(Goal, _, _) :- call(Goal), !.
ck_written(_, Out, Name) :- format(atom(M), '~w/~w cannot be written', [Out, Name]), throw(ck_error(M)).

ck_row_word(Row, Word) :-
    (   ck_get(Row, pass, @(false), @(true)) -> Word = passed
    ;   ck_get(Row, exit, 0, not_run) -> Word = 'not run'
    ;   Word = failed
    ).

ck_write_md(Out, Rows, Passed, N) :-
    findall(Line, (member(R, Rows),
                   ck_get(R, id, '', Id), ck_get(R, entry, '', E),
                   ck_row_word(R, Word),
                   ck_get(R, tests, 0, T),
                   format(atom(Line), '- ~w (~w): ~w, ~w tests~n',
                          [Id, E, Word, T])), Lines),
    atomic_list_concat(Lines, '', Body),
    format(atom(Title), '# bugyguard class kernel (reasoning Python class libraries)~n~nPassed ~w/~w; model calls 0.~n~n', [Passed, N]),
    atom_concat(Title, Body, Text),
    atom_codes(Text, Codes),
    format(atom(File), '~w/report.md', [Out]),
    write_file_from_codes(File, Codes).

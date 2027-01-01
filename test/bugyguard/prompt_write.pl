%% test/bugyguard/prompt_write.pl -- what a bugyguard run writes into the user's workspace, and what it takes back
%%
%%     cocolog -s test/bugyguard/prompt_write.pl      from this repository's root
%%
%% --embed, --replace, conflicts, links out of the workspace, two targets in
%% one file, snapshots and the rollback, the test repair, git commits, what a
%% bundle's tasks say, the command lines, and --clear of the cache. After each
%% way in which a run can end, the files, git's index and the report agree.
%% The facts come from supplied sheets or from a stub of the model: no call
%% leaves the machine. The user's edit "while the tests run" is made by the
%% test command, and the one "while the model answers" by the stub. Only one
%% check needs a clock: a commit hook that takes more than 30 seconds. Its run
%% goes on beside the other sections.

:- use_module('test/prelude.pl').
:- use_module('coding/workflow/prompt_workflow.pl').
:- use_module('coding/workflow/manifest.pl').
:- use_module('coding/workflow/review.pl').
:- use_module(library(reasoning/live)).
:- use_module(library(json)).

main :-
    scratch(Root),
    nb_setval(pw_root, Root),
    pw_environment(Root),
    pw_slow_hook_begins(Slow),
    forall(member(S, [pw_two_directories, pw_directory_again,
                      pw_cannot_write, pw_test_commands, pw_blocks,
                      pw_names, pw_main_guard, pw_bytes, pw_rollback, pw_bundle_rollback,
                      pw_artifacts_lost, pw_full_list, pw_killed_run,
                      pw_test_repair, pw_one_file, pw_tasks, pw_links,
                      pw_conflict_is_not_run, pw_commit, pw_commit_refused,
                      pw_hooks, pw_command_lines, pw_bundle_file,
                      pw_own_directory, pw_old_block, pw_place_of_block,
                      pw_names_read, pw_odd_path, pw_not_passed_over, pw_same_again,
                      pw_formatter, pw_commit_later,
                      pw_evidence_files, pw_stopped_says, pw_same_tested,
                      pw_bundle_own_directory, pw_full_disk_again, pw_left_over,
                      pw_cache_clear, pw_slow_hook(Slow)]),
           pw_section(S)),
    pw_remove(Root),
    checks_done.

%% A section that fails or raises is a red check, and not the end.
pw_section(S) :-
    functor(S, Name, _),
    answer(S, ended, Got),
    (   Got == ended -> true ; check(Name, Got, ended) ).

%% ---- the ways of this file -----------------------------------------------

%% Nothing of the caller's: no key, no git configuration, no home directory.
%% The temporary files of every program stand under Root, and go with it.
pw_environment(Root) :-
    forall(member(V, ['REASON_LIVE_KEY', 'ANTHROPIC_API_KEY',
                      'OPENAI_API_KEY', 'GIT_DIR', 'GIT_WORK_TREE',
                      'GIT_INDEX_FILE', 'CDPATH']),
           unsetenv(V)),
    retractall(reason_live_stub(_, _, _)),
    pw_path(Root, home, Home), wp_mkdir_p(Home),
    pw_path(Root, tmp, Tmp), wp_mkdir_p(Tmp),
    forall(member(V-X, ['HOME'-Home, 'XDG_CONFIG_HOME'-Home,
                        'XDG_STATE_HOME'-Home, 'TMPDIR'-Tmp,
                        'GIT_CONFIG_NOSYSTEM'-'1',
                        'GIT_CONFIG_GLOBAL'-'/dev/null']),
           setenv(V, X)).

pw_path(Dir, Name, Path) :- atomic_list_concat([Dir, '/', Name], Path).

%% pw_place(+Name, -Dir, -Ws, -Out): a directory of this check alone with a
%% workspace, and the name of an artifact directory beside it
pw_place(Name, Dir, Ws, Out) :-
    nb_getval(pw_root, Root),
    pw_path(Root, Name, Dir), pw_path(Dir, ws, Ws), pw_path(Dir, out, Out),
    wp_mkdir_p(Ws).

pw_remove(Root) :-
    sub_atom(Root, _, _, _, cocolog_test), !,
    format(atom(Cmd), 'rm -rf -- "~w"', [Root]),
    shell(Cmd, _, _).

pw_put(Dir, Name, Text) :-
    pw_path(Dir, Name, File),
    wp_ensure_parent_dir(File),
    atom_codes(Text, Codes),
    write_file_from_codes(File, Codes).

pw_add(Dir, Name, Text) :-
    pw_path(Dir, Name, File),
    atom_codes(Text, Codes),
    append_file_from_codes(File, Codes).

%% the text of a file, or what stands in its place
pw_text(Dir, Name, Text) :-
    pw_path(Dir, Name, File),
    (   exists_file(File) -> read_file_to_codes(File, Cs), atom_codes(Text, Cs)
    ;   exists_directory(File) -> Text = '(a directory)'
    ;   Text = '(no file)'
    ).

pw_holds(Dir, Name, Part, YesNo) :-
    pw_text(Dir, Name, Text),
    ( sub_atom(Text, _, _, _, Part) -> YesNo = yes ; YesNo = no ).

%% what a command prints in a directory, its errors too
pw_sh(Dir, Cmd, Text) :-
    format(atom(Full), 'cd "~w" && { ~w; } 2>&1', [Dir, Cmd]),
    shell(Full, Text, _).

pw_mine('# mine\ndef keep():\n    return 7\n').

%% the sheets of one function F(n: int) -> int: n times K
pw_times(F, K, json([functions-[json([name-F,
        params-[json([name-n, type-int, min- -1000000, max-1000000])],
        result-int, computation-json([kind-formula, value-Formula]),
        examples-[json([args-[2], value-A]), json([args-[-3], value-B])]])]])) :-
    format(atom(Formula), 'n * ~d', [K]),
    A is 2 * K, B is -3 * K.

%% sheets that do not plan: their example is not the formula's
pw_wrong(F, json([functions-[json([name-F,
        params-[json([name-n, type-int, min- -1000000, max-1000000])],
        result-int, computation-json([kind-formula, value-'n * 2']),
        examples-[json([args-[2], value-5]), json([args-[3], value-7])]])]])).

pw_prompt(F, K, Text) :-
    format(atom(Text), '~w(n: int) -> int: ~d times n.', [F, K]).

%% the sheets of F(s: string) -> string: Word before s
pw_greets(F, Word, Prompt, json([functions-[json([name-F,
        params-[json([name-s, type-string])], result-string,
        computation-json([kind-formula, value-Formula]),
        examples-[json([args-['Bo'], value-A]), json([args-[''], value-Word])]])]])) :-
    format(atom(Prompt), '~w(s: string) -> string: ~w before s.', [F, Word]),
    format(atom(Formula), '"~w" + substring(s, 0, len(s))', [Word]),
    atom_concat(Word, 'Bo', A).

%% one run of F, n times K, with Python for its target unless Opts say more
pw_run(F, K, Opts, Pass, Q) :-
    pw_times(F, K, Sheets),
    pw_prompt(F, K, Text),
    append(Opts, [name(F), sheets(Sheets)], Opts1),
    pw_ask(Text, Opts1, Pass, Q).

pw_ask(Text, Opts, Pass, Q) :-
    append(Opts, [targets([python]), history_file(off), cache(off)], All),
    pw_report(workflow_prompt_run(Text, All, R), R, Pass, Q).

pw_bundle(Tasks, Opts, Pass, Q) :-
    append(Opts, [targets([python]), history_file(off), cache(off)], All),
    pw_report(workflow_bundle_run(json([tasks-Tasks]), All, R), R, Pass, Q).

%% Pass is the report's, `refused' for paths the run does not take, or
%% `no_report' where there is none
pw_report(Goal, R, Pass, Q) :-
    answer(Goal, R, Got),
    (   Got = wp_report(Pass0, Q0, _, _, _, _) -> Pass = Pass0, Q = Q0
    ;   Got = error(wp_bad_paths(_)) -> Pass = refused, Q = json([])
    ;   Pass = no_report, Q = json([])
    ).

pw_task(F, K, More, json([prompt-Text, name-F, method-plan, sheets-Sheets|More])) :-
    pw_times(F, K, Sheets),
    pw_prompt(F, K, Text).

pw_get(Q, Key, Value) :- wp_json_get(Q, Key, none, Value).

%% the named fields of each row of a list in the report
pw_rows(Q, Key, Fields, Rows) :-
    wp_json_get(Q, Key, none, L),
    (   is_list(L)
    ->  findall(Vs, ( member(R, L), findall(V, ( member(F, Fields), wp_json_get(R, F, none, V) ), Vs) ), Rows)
    ;   Rows = L
    ).

pw_json(Dir, Name, Json) :-
    pw_path(Dir, Name, File),
    (   catch(( read_file_to_codes(File, Cs), atom_codes(A, Cs), json_parse(A, J) ), _, fail)
    ->  Json = J ; Json = json([]) ).

%% a command line of the tool, its standard error too
pw_cli(Program, Args, Text, Exit) :-
    atomic_list_concat(['-s ', Program, ' -- ', Args, ' 2>&1'], All),
    cocolog_run(All, Text, Exit).

%% the command line of one run of F with its sheets in a file
pw_cli_run(Dir, F, K, More, Text, Exit) :-
    pw_cli_run('coding/workflow/bugyguard.pl', Dir, F, K, More, Text, Exit).

pw_cli_run(Program, Dir, F, K, More, Text, Exit) :-
    pw_times(F, K, Sheets), json_codes(Sheets, Cs), atom_codes(Json, Cs),
    atom_concat(F, '.json', Name), pw_put(Dir, Name, Json),
    pw_path(Dir, Name, File), pw_prompt(F, K, Prompt),
    atomic_list_concat(['--no-history --no-cache --targets python --sheet-file "', File,
                        '" --prompt "', Prompt, '" ', More], Args),
    pw_cli(Program, Args, Text, Exit).

pw_says(Text, Part, YesNo) :- ( sub_atom(Text, _, _, _, Part) -> YesNo = yes ; YesNo = no ).

%% the line of Text that begins with Word, or `none'
pw_line(Text, Word, Line) :-
    atomic_list_concat(Lines, '\n', Text),
    ( member(Line, Lines), sub_atom(Line, 0, _, _, Word) -> true ; Line = none ).

%% pw_child(+Dir, +Goal, +Args, -File): a program that runs Goal, a format of
%% Args, with the workflow loaded
pw_child(Dir, Goal, Args, File) :-
    format(atom(G), Goal, Args),
    format(atom(Text), ':- use_module(\'coding/workflow/prompt_workflow.pl\').\nmain :-\n    ~w.\n', [G]),
    pw_put(Dir, 'child.pl', Text),
    pw_path(Dir, 'child.pl', File).

%% ---- the artifact directory ----------------------------------------------

%% An artifact has the name of the file that it is written for.
pw_two_directories :-
    section('the artifact directory and the workspace'),
    pw_place(two, D1, Ws1, Out1),
    pw_mine(Mine1),
    pw_put(Ws1, 'double.py', Mine1),
    pw_put(Ws1, 'backup.json', 'my own list of backups\n'),
    pw_sh(D1, 'ln -s ws also; ls ws; cat ws/*', Before1),
    pw_path(Ws1, '.', WsDot1), pw_path(D1, also, Also1),
    findall(P, ( member(O, [[out(Ws1)], [out(WsDot1)], [out(Also1)], [out(Ws1), embed(true)]]),
                 pw_run(double, 2, [write_dir(Ws1)|O], P, _) ), Ps1),
    check('an artifact directory that is the workspace is refused, however it is written',
          Ps1, [refused, refused, refused, refused]),
    atomic_list_concat(['--out "', Ws1, '" --write-dir "', Ws1, '"'], Args1),
    pw_cli_run(D1, double, 2, Args1, Said1, Exit1),
    ( sub_atom(Said1, _, _, _, 'out and write_dir must be two directories') -> Why1 = yes ; Why1 = no ),
    check('the command line says why, and its exit status is 1', Exit1-Why1, 1-yes),
    pw_sh(D1, 'ls ws; cat ws/*', After1),
    check('a refused run writes nothing into the workspace', After1, Before1),
    pw_place(two_bundle, _, Ws2, _),
    pw_put(Ws2, 'report.json', 'my own report\n'),
    pw_task(double, 2, [], T2),
    pw_bundle([T2], [out(Ws2), write_dir(Ws2)], P2, _),
    pw_text(Ws2, 'report.json', Report2),
    check('a bundle is refused in the same way, and the file with a report''s name stays',
          P2-Report2, refused-'my own report\n'),
    pw_path(Ws1, 'build/out', Out3),
    pw_run(triple, 3, [out(Out3), write_dir(Ws1)], P3, Q3),
    pw_rows(Q3, applied, [file, status], A3),
    check('an artifact directory inside the workspace is taken', P3-A3, true-[['triple.py', written]]),
    pw_put(D1, out, 'a file'),
    pw_run(double, 2, [out(Out1), write_dir(Ws1)], P4, _),
    check('an artifact directory that cannot be written is refused', P4, refused).

%% What a run leaves in its artifact directory says nothing about the next one.
pw_directory_again :-
    section('an artifact directory that is used again'),
    pw_place(again, _, Ws1, Out1),
    pw_task(triple, 3, [], Triple1), pw_task(double, 2, [], Double1),
    Opts1 = [out(Out1), write_dir(Ws1), embed(true), rollback_on_failure(true)],
    pw_bundle([Triple1, Double1], Opts1, PassA1, _),
    pw_add(Ws1, 'double.py', '\ndef my_work():\n    return 1\n'),
    pw_text(Ws1, 'double.py', Work1),
    pw_wrong(double, Wrong1), pw_prompt(double, 2, Prompt1), pw_task(triple, 4, [], Other1),
    pw_bundle([Other1, json([prompt-Prompt1, name-double, method-plan, sheets-Wrong1])], Opts1, PassB1, QB1),
    pw_text(Ws1, 'double.py', Now1),
    check('a bundle whose second task does not plan leaves the file of an earlier bundle alone',
          [PassA1, PassB1, Now1], [true, false, Work1]),
    pw_rows(QB1, rollback, [file, status], Rows1),
    check('its rollback gives back the file that it wrote itself', Rows1, [['triple.py', restored]]),
    pw_bundle([json([prompt-''])], Opts1, PassC1, QC1),
    pw_get(QC1, patch, Patch1), pw_rows(Patch1, files, [file], Files1),
    check('a task that did not run has no patch of an earlier bundle', PassC1-Files1, false-[]),
    pw_bundle([Triple1, Double1], [test_cmd('echo an old log; false')|Opts1], _, _),
    pw_sh(Out1, 'ls tests.log counterexamples', Old1),
    pw_bundle([Triple1], Opts1, PassD1, _),
    pw_sh(Out1, 'ls -d tests.log counterexamples/* report.json 2>/dev/null', New1),
    check('a bundle that passes has no log and no counterexample of an earlier one', [Old1, PassD1, New1],
          ['tests.log\n\ncounterexamples:\nexec-1.json', true, 'report.json']),
    pw_place(again_prompt, _, Ws2, Out2),
    pw_run(double, 2, [out(Out2), write_dir(Ws2)], PassA2, _),
    workflow_manifest_run([dir(Out2), action(create)], _),
    pw_ask(Prompt1, [out(Out2), write_dir(Ws2), name(double), sheets(Wrong1)], PassB2, _),
    findall(N, ( member(N, ['workspace_verification.json', 'git.json', 'rollback.json', 'manifest.json', 'report.json']),
                 pw_path(Out2, N, F), exists_file(F) ), Left2),
    check('a run that does not plan leaves no verification and no manifest of an earlier run beside its report',
          [PassA2, PassB2, Left2], [true, false, ['report.json']]),
    %% a directory that held files of the user's before the first run
    pw_place(again_mine, _, Ws3, Out3),
    forall(member(N, ['manifest.json', 'git.json', 'tests.log']), pw_put(Out3, N, '{"name": "my app"}\n')),
    pw_ask(Prompt1, [out(Out3), write_dir(Ws3), name(double), sheets(Wrong1)], _, _),
    pw_sh(Out3, 'grep -l "my app" git.json manifest.json tests.log', Mine3),
    check('a file that no run wrote is not removed', Mine3, 'git.json\nmanifest.json\ntests.log').

%% ---- files that cannot be written ----------------------------------------

pw_cannot_write :-
    section('a file that cannot be written'),
    pw_mine(Mine),
    pw_place(unwritable, _, Ws1, Out1),
    pw_put(Ws1, 'double.py', Mine),
    pw_path(Ws1, 'native/double.c', Dir1), wp_mkdir_p(Dir1),
    pw_put(Ws1, src, 'a file\n'),
    pw_run(double, 2, [out(Out1), write_dir(Ws1), targets([python, c, cocolog]),
                       paths(json([c-'native/double.c', cocolog-'src/double.pl'])),
                       replace(true), rollback_on_failure(true)], Pass1, Q1),
    pw_rows(Q1, conflicts, [file, detail], Conflicts1),
    check('a directory in the file''s place, and a file in a directory''s place, are conflicts in a report',
          Pass1-Conflicts1,
          false-[['native/double.c', 'workspace file could not be written'],
                 ['src/double.pl', 'workspace file could not be written']]),
    pw_get(Q1, rolled_back, Back1), pw_text(Ws1, 'double.py', Now1),
    check('and the target that was written before them is given back', Back1-Now1, (@(true))-Mine),
    pw_path(Ws1, src, File0),
    pw_run(double, 2, [out(Out1), write_dir(File0)], Pass0, Q0),
    pw_rows(Q0, conflicts, [file, detail], Conflicts0),
    check('a file in the place of the workspace is a conflict in a report too', Pass0-Conflicts0,
          false-[['double.py', 'workspace file could not be written']]),
    pw_place(in_the_way, _, Ws9, Out9), pw_put(Ws9, 'double.py', Mine),
    pw_run(double, 2, [out(Out9), write_dir(Ws9), test_cmd('python3 -B -c "import double; double.double"')], Pass9, Q9),
    wp_task_why(Q9, Whys9), maplist(wp_text_of, Whys9, Said9), pw_rows(Q9, conflicts, [detail], [[Detail9]]), atom_concat('double.py: ', Detail9, First9),
    pw_text(Ws9, 'double.py', Now9),
    check('a file of somebody else in the way is said before the test that fails without it', Pass9-Said9-Now9,
          false-[First9, 'the test command ended with exit 1']-Mine),
    %% an artifact that cannot be written stops the run between two targets
    pw_place(stopped, _, Ws2, Out2),
    pw_put(Ws2, 'double.py', Mine),
    pw_path(Out2, 'double.c', Dir2), wp_mkdir_p(Dir2),
    Opts2 = [out(Out2), write_dir(Ws2), targets([python, c]), replace(true)],
    pw_run(double, 2, [rollback_on_failure(true)|Opts2], Pass2, Q2),
    pw_get(Q2, rolled_back, Back2), pw_text(Ws2, 'double.py', Now2),
    pw_json(Out2, 'report.json', Report2), pw_get(Report2, quality, Written2),
    ( Written2 = json(_) -> pw_get(Written2, rolled_back, Told2) ; Told2 = none ),
    check('a run that stops part way gives the file back, and its report says so',
          [Pass2, Back2, Told2, Now2], [false, @(true), @(true), Mine]),
    pw_run(double, 2, Opts2, Pass3, Q3),
    pw_rows(Q3, applied, [file], Changed3),
    check('with no rollback asked for, its report names the file that it changed', Pass3-Changed3, false-[['double.py']]),
    pw_place(no_snapshot, _, Ws4, Out4),
    pw_put(Ws4, 'double.py', Mine),
    pw_run(triple, 3, [out(Out4)], _, _),                  % the directory is a run's
    pw_path(Out4, 'backup/double.py', Dir4), wp_mkdir_p(Dir4),
    pw_run(double, 2, [out(Out4), write_dir(Ws4), replace(true)], Pass4, _),
    pw_text(Ws4, 'double.py', Now4),
    check('a file whose snapshot cannot be kept is not changed', Pass4-Now4, false-Mine),
    pw_full_disk.

%% A limit of the file size stands for a full disk: the write of the source
%% ends part way. (The run has no artifact directory, as its files are
%% longer than the limit.)
pw_full_disk :-
    pw_mine(Mine),
    pw_place(full, D, Ws, _),
    pw_put(Ws, 'double.py', Mine),
    pw_times(double, 2, S1), pw_times(triple, 3, S2),
    format(atom(Child), ':- use_module(\'coding/workflow/prompt_workflow.pl\').\nmain :-\n    forall(member(N-S, [double-~q, triple-~q]),\n           ( workflow_prompt_run(N, [name(N), sheets(S), write_dir(~q), targets([python]), replace(true), history_file(off), cache(off)], _) -> true ; true )).\n',
           [S1, S2, Ws]),
    pw_put(D, 'child.pl', Child),
    cocolog(C),
    format(atom(Cmd), 'trap "" XFSZ; ulimit -f 1; "~w" -s "~w/child.pl" 2>&1', [C, D]),
    shell(Cmd, _, _),
    pw_text(Ws, 'double.py', Now1), pw_text(Ws, 'triple.py', Now2),
    check('a write that ends part way leaves the old file whole, and no part of a new one', Now1-Now2, Mine-'(no file)').

pw_test_commands :-
    section('the test command'),
    pw_place(commands, _, Ws, Out),
    findall(P-S, ( member(Cmd, ['python3 -B -c "import double; assert double.double(3) == 6"  # a quick check', '(', 'exit 3']),
                   pw_run(double, 2, [out(Out), write_dir(Ws), test_cmd(Cmd)], P, Q),
                   pw_get(Q, external_test_status, S) ), Rows),
    check('a test command that ends with a comment passes, one with a syntax error fails, each with a report', Rows,
          [true-passed, false-failed, false-failed]),
    pw_task(double, 2, [], T2), pw_place(commands_blank, _, Ws2, Out2),
    Blank2 = [out(Out2), write_dir(Ws2), test_cmd(' \n ')],
    pw_run(double, 2, Blank2, _, QA2), pw_bundle([T2], Blank2, _, QB2),
    findall([S, I, V], ( member(Q, [QA2, QB2]), pw_get(Q, test, T), pw_get(T, status, S), pw_get(T, independent, I), pw_get(T, pass, V) ), Rows2),
    check('a blank test command is none, and no test that passed', Rows2,
          [[not_configured, @(false), @(false)], [not_configured, @(false), @(false)]]),
    %% a run that fails before its tests
    pw_wrong(double, Wrong3), pw_prompt(double, 2, Prompt3), pw_place(commands_skipped, _, Ws3, Out3),
    Given3 = [out(Out3), write_dir(Ws3), test_cmd('touch ran.txt')],
    pw_ask(Prompt3, [name(double), sheets(Wrong3)|Given3], _, QA3), pw_json(Out3, 'evidence.json', E3),
    pw_bundle([json([prompt-Prompt3, name-double, method-plan, sheets-Wrong3])], Given3, _, QB3),
    findall([C, S, X], ( member(Q, [QA3, QB3]), pw_get(Q, test, T), pw_get(T, configured, C), pw_get(T, status, S), pw_get(T, exit, X) ), Rows3),
    pw_get(E3, external_tests, X3), pw_get(X3, status, Evidence3), pw_sh(Ws3, 'ls', Files3),
    check('a test command that was given and not run is configured and skipped, and not called a test that failed', [Rows3, Evidence3, Files3],
          [[[@(true), skipped, not_run], [@(true), skipped, not_run]], skipped, '']),
    %% a small limit of the stacks stands for a log of many megabytes
    pw_place(commands_long, _, Ws4, Out4),
    current_prolog_flag(stack_limit, Limit), set_prolog_flag(stack_limit, 30000000),
    pw_run(double, 2, [out(Out4), write_dir(Ws4), test_cmd('head -c 1200000 /dev/zero | tr "\\0" x; echo; printf "caf\\351\\000 end\\n"')], Pass4, Q4),
    answer(workflow_review_run(Out4, [], R4), R4, Got4), ( Got4 = wp_report(Review4, _, _, _, _, _) -> true ; Review4 = Got4 ),
    set_prolog_flag(stack_limit, Limit),
    pw_get(Q4, test, Test4), ( Test4 = json(_) -> pw_get(Test4, log_chars, Chars4), pw_get(Test4, log_tail, Tail4) ; Chars4 = none, Tail4 = '' ),
    pw_says(Tail4, 'x\ncaf\xFFFD\\xFFFD\ end\n', End4),
    check('a test that prints more than the tool can hold passes, with the end of its log in the report, as text', [Pass4, Chars4, End4], [true, 1200011, yes]),
    check('and the review accepts that run', Review4, true),
    %% a FIFO that is open for writing too has no end, as a terminal has none
    pw_place(commands_input, D5, _, _), pw_sh(D5, 'mkfifo input', _),
    format(atom(More5), '--out "~w/out" --test-cmd cat --test-timeout 3000 0<>"~w/input"', [D5, D5]),
    pw_cli_run(D5, double, 2, More5, _, Exit5),
    check('a test command that reads its input does not wait for the user', Exit5, 0).

%% ---- a Python file that is a program too ---------------------------------

pw_main_guard :-
    section('a function embedded in a Python file that is run as a program'),
    pw_place(guard, _, Ws1, Out1),
    pw_put(Ws1, 'cal.py', '"""How to use it:\n\nif __name__ == "__main__":\n    say()\n"""\n\ndef mine():\n    return 7\n\n\n# run as a program\nif __name__ == \'__main__\':\n    print(mine(), double(2))\n'),
    pw_path(Ws1, 'cal.py', File1),
    Opts1 = [out(Out1), write_dir(Ws1), paths(json([python-'cal.py'])), embed(true)],
    pw_run(double, 2, Opts1, Pass1, _),
    pw_sh(Ws1, 'python3 -B cal.py', Says1),
    check('the program finds the function that was embedded', Pass1-Says1, true-'7 4'),
    pw_sh(Ws1, 'grep -n "^def double\\|^# run\\|^if\\|bugyguard:" cal.py | cut -d: -f2-', Order1),
    check('the block stands above the line and its comment, and below the docstring that names it', Order1,
          'if __name__ == "__main__":\n# bugyguard:begin double\ndef double(n: int) -> int:\n# bugyguard:end double\n# run as a program\nif __name__ == \'__main__\':'),
    pw_run(triple, 3, Opts1, Pass1b, _),
    pw_sh(Ws1, 'python3 -B -c "import cal; print(cal.mine(), cal.double(2), cal.triple(2))" && python3 -B cal.py', Says1b),
    check('a second function goes in below the first one''s block', Pass1b-Says1b, true-'7 4 6\n7 4'),
    pw_text(Ws1, 'cal.py', Text1),
    pw_run(double, 2, Opts1, Pass1c, _),
    pw_text(Ws1, 'cal.py', Text1c),
    yes_no(Text1c == Text1, Same1),
    check('the same function again changes nothing', Pass1c-Same1, true-yes),
    exists_file(File1).

%% ---- embedding -----------------------------------------------------------

%% A block is found by its whole marker line, and named for its function.
pw_blocks :-
    section('the blocks of several functions in one file'),
    pw_mine(Mine),
    pw_place(blocks, _, Ws1, Out1),
    pw_put(Ws1, 'm.py', Mine),
    pw_put(Ws1, 'm.pl', '% mine\nkeep(7).\n'),
    pw_put(Ws1, 'm.c', '/* mine */\nint keep(void) { return 7; }\n'),
    Paths1 = paths-json([python-'m.py', cocolog-'m.pl', c-'m.c']),
    pw_task(double_it, 2, [Paths1], T1), pw_task(double, 2, [Paths1], T2),
    Opts1 = [write_dir(Ws1), targets([python, cocolog, c]), embed(true)],
    pw_bundle([T1, T2], [out(Out1)|Opts1], PassA1, _),
    pw_path(Out1, second, OutB1),
    Paths1 = _-PathsJ1,
    pw_run(double, 2, [out(OutB1), paths(PathsJ1)|Opts1], PassB1, _),
    pw_sh(Ws1, 'for f in m.py m.pl m.c; do grep -cE "bugyguard:begin double_it( |$)" $f; grep -cE "bugyguard:begin double( |$)" $f; grep -c "bugyguard:end" $f; done | tr "\\n" " "', Counts1),
    check('double_it and double have a block each in Python, Cocolog and C, also when double is written again',
          [PassA1, PassB1, Counts1], [true, true, '1 1 2 1 1 2 1 1 2 ']),
    pw_sh(Ws1, 'python3 -B -c "import m; print(m.keep(), m.double_it(4), m.double(5))"', Py1),
    check('each Python function of the file answers', Py1, '7 8 10'),
    cocolog(C1),
    format(atom(Ask1), '"~w" run m.pl "findall(X, keep(X), A), findall(X, double_it(4, X), B), findall(X, double(5, X), C), print([A, B, C]), nl"', [C1]),
    pw_sh(Ws1, Ask1, Pl1),
    check('each Cocolog predicate of the file answers once', Pl1, '[[7],[8],[10]]'),
    pw_place(unnamed, _, Ws2, Out2),
    pw_put(Ws2, 'lib.py', Mine),
    findall(P, ( member(F-K, [triple-3, double-2]),
                 pw_times(F, K, S2), pw_prompt(F, K, Text2), pw_path(Out2, F, OutF2),
                 pw_ask(Text2, [out(OutF2), write_dir(Ws2), sheets(S2), paths(json([python-'lib.py'])), embed(true)], P, _) ), Ps2),
    pw_sh(Ws2, 'python3 -B -c "import lib; print(lib.keep(), lib.triple(2), lib.double(2))"', Py2),
    check('two functions embedded with no program name are both there', Ps2-Py2, [true, true]-'7 6 4'),
    pw_place(unnamed_cli, D3, Ws3, _),
    pw_put(Ws3, 'lib.py', Mine),
    findall(E, ( member(F-K, [triple-3, double-2]),
                 atomic_list_concat(['--embed --python-path lib.py --write-dir "', Ws3, '" --out "', D3, '/out_', F, '"'], More3),
                 pw_cli_run(D3, F, K, More3, _, E) ), Exits3),
    pw_sh(Ws3, 'python3 -B -c "import lib; print(lib.keep(), lib.triple(2), lib.double(2))"', Py3),
    check('and so are those of two command lines without --name', Exits3-Py3, [0, 0]-'7 6 4'),
    atomic_list_concat(['--name task --out "', D3, '/named"'], More4),
    pw_cli_run(D3, double, 2, More4, _, Exit4),
    pw_sh(D3, 'ls named | grep "py$"', Files4),
    check('a program name that the command line gives is kept', Exit4-Files4, 0-'task.py'),
    pw_place(both, _, Ws5, Out5),
    pw_put(Ws5, 'lib.py', Mine),
    pw_run(double, 2, [out(Out5), write_dir(Ws5), paths(json([python-'lib.py'])), embed(true), replace(true)], Pass5, _),
    pw_sh(Ws5, 'python3 -B -c "import lib; print(lib.keep(), lib.double(2))"', Py5),
    check('with replace given too, an embed keeps the file''s other text', Pass5-Py5, true-'7 4').

%% A generated source has helpers of its own at the file's top level.
pw_names :-
    section('the names of an embedded block'),
    pw_place(names, _, Ws1, Out1),
    pw_put(Ws1, 'shop.py', 'def _f(x):\n    return "%.2f EUR" % x\n\ndef price(net):\n    return _f(net * 1.19)\n'),
    pw_put(Ws1, 'fmt.py', 'def euros(x):\n    return "%.2f EUR" % x\n'),
    pw_put(Ws1, 'till.py', 'from fmt import euros as _f\n\ndef price(net):\n    return _f(net * 1.19)\n'),
    findall(P-C, ( member(File, ['shop.py', 'till.py']),
                   pw_run(double, 2, [out(Out1), write_dir(Ws1), paths(json([python-File])), embed(true)], P, Q),
                   pw_rows(Q, conflicts, [detail], C) ), Rows1),
    check('a name that the file defines or imports is a conflict that says which', Rows1,
          [false-[['the file defines names of the block itself: _f']],
           false-[['the file defines names of the block itself: _f']]]),
    pw_sh(Ws1, 'python3 -B -c "import shop, till; print(shop.price(10), till.price(10))"', Prices1),
    check('the file''s own functions answer as before', Prices1, '11.90 EUR 11.90 EUR'),
    pw_place(whole, _, Ws2, Out2),
    Lib2 = paths(json([python-'lib.py'])),
    pw_run(double, 2, [out(Out2), write_dir(Ws2), Lib2], PassA2, _),
    pw_run(triple, 3, [out(Out2), write_dir(Ws2), Lib2, embed(true)], PassB2, _),
    pw_sh(Ws2, 'python3 -B -c "import lib; print(lib.double(2), lib.triple(2))"', Py2),
    check('the same helpers in a file that the tool wrote are no conflict', [PassA2, PassB2, Py2], [true, true, '4 6']),
    pw_place(helper, _, Ws3, Out3),
    findall(T, ( member(F-K, [one-2, two-5]), pw_with_step(F, K, T) ), Tasks3),
    pw_bundle(Tasks3, [out(Out3), write_dir(Ws3), embed(true)], Pass3, _),
    pw_sh(Ws3, 'python3 -B -c "import lib; print(lib.one(2))"', Py3),
    check('a helper that another block defines with another meaning is not replaced', Pass3-Py3, false-'5'),
    pw_place(strings, _, Ws4, Out4),
    findall(T, ( member(F-W, [hello-'Hello ', bye-'Good bye ']), pw_greets(F, W, Prompt, S),
                 T = json([prompt-Prompt, name-F, method-plan, sheets-S,
                           paths-json([python-'g.py', cocolog-'g.pl', c-'g.c'])]) ), Tasks4),
    pw_bundle(Tasks4, [out(Out4), write_dir(Ws4), embed(true), targets([python, cocolog, c])], Pass4, _),
    check('two functions with strings of their own stand in one file, in C too', Pass4, true),
    cocolog(C4),
    format(atom(Ask4), '"~w" run g.pl "atom_string(\'Bo\', S), findall(X, hello(S, X), A), findall(X, bye(S, X), B), print([A, B]), nl"', [C4]),
    pw_sh(Ws4, Ask4, Pl4),
    check('the two Cocolog predicates answer once each, and their file loads with no warning', Pl4, '[["Hello Bo"],["Good bye Bo"]]'),
    pw_place(predicate, _, Ws5, Out5),
    Own5 = ':- op(700, xfx, is_twice).\nY is_twice X :- Y is 2 * X.\ndouble(X, Y) :-\n    Y is_twice X.\nfour_times(X, Y) :-\n    double(X, Z),\n    double(Z, Y).\n',
    pw_put(Ws5, 'm.pl', Own5),
    pw_run(double, 2, [out(Out5), write_dir(Ws5), targets([cocolog]), paths(json([cocolog-'m.pl'])), embed(true)], Pass5, Q5),
    pw_rows(Q5, conflicts, [detail], C5), pw_text(Ws5, 'm.pl', Now5),
    check('a predicate that the file has gets no second definition', [Pass5, C5, Now5],
          [false, [['the file defines names of the block itself: double/2']], Own5]),
    Own6 = '#include <stdint.h>\nint64_t triple(\n    int64_t n);\nint64_t four_times(int64_t n)\n{\n    return n * 4;\n}\n',
    pw_put(Ws5, 'm.c', Own6),
    findall([P, C], ( member(F-K, [triple-3, four_times-4]),
                      pw_run(F, K, [out(Out5), write_dir(Ws5), targets([c]), paths(json([c-'m.c'])), embed(true)], P, Q),
                      pw_rows(Q, conflicts, [detail], C) ), Rows6),
    check('a C function that the file only declares is added, and one that it has is a conflict', Rows6,
          [[true, []], [false, [['the file defines names of the block itself: four_times']]]]).

%% F(n) is one more than step(n), a helper of this program: n times K
pw_with_step(F, K, json([prompt-Prompt, name-F, method-plan, sheets-Sheets, paths-json([python-'lib.py'])])) :-
    format(atom(Prompt), '~w(n: int) -> int: one more than ~d times n.', [F, K]),
    pw_times(step, K, json([functions-[Step]])),
    A is 2 * K + 1, B is -3 * K + 1,
    Sheets = json([functions-[json([name-F, params-[json([name-n, type-int, min- -1000, max-1000])], result-int,
                                    computation-json([kind-formula, value-'step(n) + 1']),
                                    examples-[json([args-[2], value-A]), json([args-[-3], value-B])]]), Step]]).

%% The bytes of the user's text, whatever they are.
pw_bytes :-
    section('the bytes of a file that a block goes into'),
    pw_place(bytes, D, Ws, Out),
    pw_put(D, 'make.py', 'import sys\nd = sys.argv[1]\nopen(d + "/utf16.pl", "wb").write("% my file\\nfact(1).\\n".encode("utf-16"))\nopen(d + "/nul.py", "wb").write(b"# one\\n# a NUL \\x00 here\\ndef mine():\\n    return 1\\n")\nopen(d + "/latin.py", "wb").write(b"# -*- coding: latin-1 -*-\\r\\n# caf\\xe9 \\xff\\r\\ndef mine():\\r\\n    return 1")\n'),
    pw_sh(D, 'python3 make.py ws; mkdir before; cp ws/* before', _),
    findall(P-C, ( member(T-File, [cocolog-'utf16.pl', python-'nul.py']),
                   pw_run(double, 2, [out(Out), write_dir(Ws), targets([T]), paths(json([T-File])), embed(true)], P, Q),
                   pw_rows(Q, conflicts, [file], C) ), Rows1),
    pw_sh(D, 'cmp ws/utf16.pl before/utf16.pl && cmp ws/nul.py before/nul.py && echo the same bytes', Same1),
    check('a file with a NUL byte (UTF-16 too) is a conflict and keeps its bytes', Rows1-Same1,
          [false-[['utf16.pl']], false-[['nul.py']]]-'the same bytes'),
    Latin = paths(json([python-'latin.py'])),
    pw_run(double, 2, [out(Out), write_dir(Ws), Latin, embed(true)], PassA2, _),
    pw_run(double, 2, [out(Out), write_dir(Ws), Latin, embed(true)], PassB2, _),
    pw_sh(D, 'n=$(wc -c < before/latin.py); head -c $n ws/latin.py | cmp - before/latin.py && grep -c "bugyguard:begin" ws/latin.py', Same2),
    check('a file in another encoding keeps its bytes before the block, which is found again', [PassA2, PassB2, Same2], [true, true, '1']),
    pw_put(D, 'crlf.py', 'import sys\nb = open(sys.argv[1], "rb").read()\nopen(sys.argv[1], "wb").write(b.replace(b"\\r\\n", b"\\n").replace(b"\\n", b"\\r\\n"))\n'),
    pw_sh(D, 'python3 crlf.py ws/latin.py', _),
    pw_run(double, 2, [out(Out), write_dir(Ws), Latin, embed(true)], PassC2, _),
    pw_sh(D, 'grep -c "bugyguard:begin" ws/latin.py', Blocks2),
    check('a block whose lines end with CR LF is found too', PassC2-Blocks2, true-'1'),
    pw_sh(D, 'cp before/* ws/', _),
    findall(B, ( member(File-Opt, ['nul.py'-replace(true), 'latin.py'-embed(true)]),
                 pw_run(double, 2, [out(Out), write_dir(Ws), paths(json([python-File])), Opt, rollback_on_failure(true), test_cmd(false)], _, Q3),
                 pw_get(Q3, rolled_back, B) ), Back3),
    pw_sh(D, 'cmp ws/nul.py before/nul.py && cmp ws/latin.py before/latin.py && echo the same bytes', Same3),
    check('a rollback gives back the same bytes', Back3-Same3, [@(true), @(true)]-'the same bytes').

%% ---- the rollback --------------------------------------------------------

pw_rollback :-
    section('the rollback of a run'),
    pw_mine(Mine),
    pw_place(rollback, _, Ws1, Out1),
    pw_put(Ws1, 'double.py', Mine),
    Opts = [replace(true), rollback_on_failure(true), targets([python, cocolog])],
    pw_run(double, 2, [out(Out1), write_dir(Ws1), test_cmd(false)|Opts], Pass1, Q1),
    pw_get(Q1, rolled_back, Back1), pw_rows(Q1, rollback, [file, status], Rows1),
    pw_text(Ws1, 'double.py', Py1), pw_text(Ws1, 'double.pl', Pl1),
    check('a failed test gives the replaced file back and removes the new one', [Pass1, Back1, Rows1, Py1, Pl1],
          [false, @(true), [['double.py', restored], ['double.pl', removed]], Mine, '(no file)']),
    %% a conflict: the run writes nothing
    pw_place(not_written, _, Ws2, Out2),
    pw_put(Ws2, 'double.py', Mine),
    pw_run(double, 2, [out(Out2), write_dir(Ws2), rollback_on_failure(true), test_cmd('echo "# an edit" >> double.py; false')], _, Q2),
    pw_get(Q2, rolled_back, Back2), pw_rows(Q2, rollback, [file, status], Rows2),
    pw_holds(Ws2, 'double.py', '# an edit', Edit2),
    check('a file that the run did not write keeps an edit made while the tests ran', [Back2, Rows2, Edit2], [@(false), [], yes]),
    pw_place(edited, _, Ws3, Out3),
    pw_put(Ws3, 'double.py', Mine),
    pw_run(double, 2, [out(Out3), write_dir(Ws3), test_cmd('echo "# an edit" >> double.py; false')|Opts], _, Q3),
    pw_get(Q3, rolled_back, Back3), pw_rows(Q3, rollback, [file, status], Rows3),
    pw_text(Ws3, 'double.py', Py3),
    check('a file that was edited after the run wrote it goes back too', [Back3, Rows3, Py3],
          [@(true), [['double.py', restored], ['double.pl', removed]], Mine]),
    pw_rows(Q3, rollback, [changed_since_kept_in], [[Kept3]|_]), pw_path(Out3, 'backup/double.py.changed-1', Name3),
    pw_sh(Out3, 'grep -c "^def double" backup/double.py.changed-1; tail -1 backup/double.py.changed-1', Copy3),
    check('and its row names a file that holds the edit', [Kept3, Copy3], [Name3, '1\n# an edit']),
    pw_place(taken, _, Ws4, Out4),
    pw_put(Ws4, 'double.py', Mine),
    pw_run(double, 2, [out(Out4), write_dir(Ws4), test_cmd('mv double.py x.py && mkdir double.py; false')|Opts], _, Q4),
    pw_get(Q4, rolled_back, Back4), pw_rows(Q4, rollback, [file, status], Rows4),
    check('a file that cannot be given back has a row that says so', Back4-Rows4,
          (@(false))-[['double.py', error], ['double.pl', removed]]),
    pw_place(vanished, _, Ws5, Out5),
    pw_put(Ws5, 'double.py', Mine),
    pw_run(double, 2, [out(Out5), write_dir(Ws5), test_cmd('rm double.py; false')|Opts], _, Q5),
    pw_get(Q5, rolled_back, Back5), pw_text(Ws5, 'double.py', Py5),
    check('a file that the tests removed is given back', Back5-Py5, (@(true))-Mine),
    pw_place(vanished_new, _, Ws7, Out7),
    pw_run(double, 2, [targets([python]), out(Out7), write_dir(Ws7), test_cmd('rm double.py; false')|Opts], _, Q7),
    pw_get(Q7, rolled_back, Back7), pw_rows(Q7, rollback, [file, status], Rows7),
    check('a new file that the tests removed is rolled back: nothing of the run is left', Back7-Rows7, (@(true))-[['double.py', absent]]),
    pw_place(compiled, _, Ws8, Out8),
    pw_put(Ws8, 'double.py', Mine),
    pw_run(double, 2, [out(Out8), write_dir(Ws8), test_cmd('python3 -m compileall -q --invalidation-mode unchecked-hash double.py; false')|Opts], _, _),
    pw_sh(Ws8, 'python3 -B -c "import double; print(double.keep())"', Py8),
    check('a program that reads the file after the rollback gets it, and no compiled text of the run', Py8, '7'),
    pw_place(nul_since, _, Ws6, Out6),
    pw_put(Ws6, 'double.py', Mine),
    pw_run(double, 2, [out(Out6), write_dir(Ws6), test_cmd('printf "\\\\0# an edit" >> double.py; false')|Opts], _, Q6),
    pw_get(Q6, rolled_back, Back6), pw_sh(Out6, 'grep -ac "an edit" backup/double.py.changed-1', Copy6),
    check('an edit that begins with a NUL byte is an edit, and kept', Back6-Copy6, (@(true))-'1').

%% In a bundle the time for an edit is from the first task to the end.
pw_bundle_rollback :-
    section('the rollback of a bundle'),
    pw_mine(Mine),
    pw_place(bundle_edited, _, Ws1, Out1),
    pw_put(Ws1, 'double.py', Mine),
    pw_task(double, 2, [], T1), pw_task(triple, 3, [], T2),
    Opts = [embed(true), rollback_on_failure(true)],
    pw_bundle([T1, T2], [out(Out1), write_dir(Ws1), test_cmd('echo "# an edit" >> double.py; false')|Opts], _, Q1),
    pw_get(Q1, rolled_back, Back1), pw_rows(Q1, rollback, [file, status], Rows1),
    pw_text(Ws1, 'double.py', Now1), pw_holds(Out1, 'backup/double.py.changed-1', '# an edit', Edit1),
    check('a file that was edited while the bundle''s tests ran goes back, and the edit is kept', [Back1, Rows1, Now1, Edit1],
          [@(true), [['double.py', restored], ['triple.py', removed]], Mine, yes]),
    pw_place(bundle_between, _, Ws2, Out2),
    pw_put(Ws2, 'lib.py', Mine),
    Lib2 = paths-json([python-'lib.py']),
    pw_task(double, 2, [Lib2], T3), pw_times(triple, 3, S4), json_codes(S4, Cs4), atom_codes(Reply4, Cs4),
    pw_prompt(triple, 3, Prompt4),
    nb_setval(pw_edited, no),
    assertz((reason_live_stub('triple(n: int)', plan, Reply4) :- pw_edit_once(Ws2, 'lib.py'))),
    pw_bundle([T3, json([prompt-Prompt4, name-triple, method-plan, Lib2])],
              [out(Out2), write_dir(Ws2), repairs(0), test_cmd(false)|Opts], _, Q2),
    retractall(reason_live_stub(_, _, _)),
    pw_rows(Q2, rollback, [file, status], Rows2), pw_text(Ws2, 'lib.py', Now2),
    pw_holds(Out2, 'backup/lib.py.changed-1', '# an edit', Edit2),
    check('so does a file that was edited between two tasks that write it', [Rows2, Now2, Edit2], [[['lib.py', restored]], Mine, yes]),
    pw_place(bundle_plain, _, Ws3, Out3),
    pw_put(Ws3, 'lib.py', Mine),
    pw_task(triple, 3, [Lib2], T5),
    pw_bundle([T3, T5], [out(Out3), write_dir(Ws3), test_cmd(false)|Opts], _, Q3),
    pw_get(Q3, rolled_back, Back3), pw_text(Ws3, 'lib.py', Now3),
    check('two tasks in one file go back to the text before the first', Back3-Now3, (@(true))-Mine),
    pw_place(bundle_unwritable, _, Ws4, Out4),
    pw_path(Ws4, 'triple.py', Dir4), wp_mkdir_p(Dir4),
    pw_bundle([T1, T2], [out(Out4), write_dir(Ws4)|Opts], Pass4, Q4),
    pw_rows(Q4, rollback, [file, status], Rows4), pw_sh(Ws4, 'ls', Files4),
    check('a bundle whose second task cannot write its file has a report and is rolled back', [Pass4, Rows4, Files4],
          [false, [['double.py', removed]], 'triple.py']).

%% what stands after a run: the commits, git's lines, and the blocks in util.py
pw_state(Ws, State) :-
    pw_sh(Ws, 'echo "$(git log --format=%s | tr "\\n" " ")|$(git status --short | tr "\\n" ";")|$(grep -c "bugyguard:begin" util.py)"', State).

%% Once the workspace has changed, an artifact that cannot be written takes
%% neither the rollback nor the report away.
pw_artifacts_lost :-
    section('an artifact that cannot be written after the workspace has changed'),
    Two = [commit_message('add it'), rollback_on_failure(true), embed(true)],
    pw_task(double, 2, [paths-json([python-'util.py'])], T1), pw_task(triple, 3, [paths-json([python-'util.py'])], T2),
    findall([P, B, C, State],
            ( member(c(Name, Kind, File, Test), [c(lost1, one, 'git.json/d', ''), c(lost2, one, 'changes.patch/d', false),
                                                 c(lost3, many, 'report.json/d', ''), c(lost4, many, counterexamples, false)]),
              pw_place(Name, _, Ws, Out), pw_repo(Ws), pw_put(Out, File, 'in the way'),
              Opts = [out(Out), write_dir(Ws), test_cmd(Test)|Two],
              ( Kind == one -> pw_run(double, 2, [paths(json([python-'util.py']))|Opts], P, Q) ; pw_bundle([T1, T2], Opts, P, Q) ),
              pw_get(Q, rolled_back, B), pw_get(Q, git_committed, C), pw_state(Ws, State) ), Ends),
    check('a run and a bundle that pass are committed, those that fail are rolled back, each with its report', Ends,
          [[true, @(false), @(true), 'add it base ||1'], [false, @(true), @(false), 'base ||0'],
           [true, @(false), @(true), 'add it base ||2'], [false, @(true), @(false), 'base ||0']]),
    pw_place(lost_cli, D5, Ws5, Out5),
    json_codes(json([tasks-[T1, T2]]), Cs5), atom_codes(B5, Cs5), pw_put(D5, 'b.json', B5), pw_put(Out5, 'report.json/d', 'in the way'),
    format(atom(Args5), '--file "~w/b.json" --out "~w" --write-dir "~w" --targets python --embed --no-cache --no-history', [D5, Out5, Ws5]),
    pw_cli('coding/workflow/bugyguard_tasks.pl', Args5, Said5, Exit5),
    pw_line(Said5, 'quality:', Passed5), pw_line(Said5, 'warning:', Warned5),
    format(atom(Warning5), 'warning: the artifact could not be written: ~w/report.json', [Out5]),
    pw_line(Said5, 'reason:', Why5), format(atom(Reason5), 'reason: the file ~w/report.json cannot be written', [Out5]),
    check('with nothing committed a bundle that has no report is no pass: the command line names the file', [Exit5, Passed5, Why5, Warned5],
          [1, 'quality: pass=false test=false rolled_back=false git_committed=false', Reason5, Warning5]),
    pw_place(lost_back, _, Ws6, Out6), pw_repo(Ws6), pw_put(Out6, 'report.json/d', 'in the way'),
    pw_bundle([T1, T2], [out(Out6), write_dir(Ws6), test_cmd(true), embed(true), rollback_on_failure(true)], P6, Q6),
    pw_get(Q6, rolled_back, B6), pw_get(Q6, pass, V6), pw_state(Ws6, State6),
    check('and is rolled back where that is asked for', [P6, V6, B6, State6], [false, @(false), @(true), 'base ||0']).

%% The list of the snapshots gets its digests when the files are written. A
%% limit of the file size, as in pw_full_disk, stands for a disk that is full
%% then. The path of the workspace is so long that the first text of the list
%% stays below the limit and the second does not.
pw_full_list :-
    section('a disk that is full when the list of the snapshots is written again'),
    pw_place(list, D, _, _),
    pw_sh(D, 'trap "" XFSZ; (ulimit -f 2; head -c 9000 /dev/zero > f) 2>/dev/null; wc -c < f | tr -d " "', Size), atom_number(Size, Limit),
    pw_path(D, 'ws/double.pl', Path0), pw_path(D, 'out/backup/double.pl', Backup0),
    json_codes(json([enabled- @(true), snapshots-[json([target-cocolog, file-'double.pl', path-Path0, status-snapshotted, backup-Backup0])]]), List0),
    length(List0, N0), N is (Limit - 40 - N0) // 2,
    findall(C, ( between(1, N, I), ( I mod 50 =:= 1 -> C = 0'/ ; C = 0'd ) ), Cs), atom_codes(Long, Cs),
    atomic_list_concat([D, Long, '/ws'], Ws), atomic_list_concat([D, Long, '/out'], Out),
    pw_put(Ws, 'double.pl', ':- my_module.\n'), wp_mkdir_p(Out),
    pw_times(double, 2, S),
    pw_child(D, '( workflow_prompt_run(double, [name(double), sheets(~q), write_dir(~q), out(~q), targets([cocolog]), replace(true), rollback_on_failure(true), test_cmd(false), history_file(off), cache(off)], wp_report(P, Q, _, _, _, _)) -> wp_json_get(Q, rolled_back, none, R), writeq(P-R) ; write(no_report) ), nl',
             [S, Ws, Out], File),
    cocolog(Cocolog),
    format(atom(Cmd), 'trap "" XFSZ; ulimit -f 2; "~w" -s "~w" 2>/dev/null', [Cocolog, File]),
    shell(Cmd, Said, _),
    format(atom(Wanted), '~q', [false-(@(true))]),
    pw_text(Ws, 'double.pl', Now),
    check('the file is given back, and there is a report', Said-Now, Wanted-':- my_module.\n').

%% A run that is killed tells nobody which files it has changed. What it
%% saved is the only copy of the user's text.
pw_killed_run :-
    section('a run that is killed while its tests run'),
    pw_mine(Mine), pw_task(double, 2, [], T1), pw_task(triple, 3, [], T2), pw_times(double, 2, S), pw_prompt(double, 2, Prompt),
    pw_killed(killed, workflow_prompt_run(Prompt, [name(double), sheets(S)|Opts], _), Opts, Ws, Out),
    pw_holds(Ws, 'double.py', 'return 7', Left),
    findall(Kept, ( member(Test, [false, true]),
                    pw_run(double, 2, [out(Out), write_dir(Ws), replace(true), rollback_on_failure(true), test_cmd(Test)], _, _),
                    pw_text(Out, 'backup.bak/double.py', Kept) ), Kepts),
    pw_sh(Out, 'ls -d backup*', Names),
    check('later runs into its directory keep the text that it replaced, once', [Left, Kepts, Names],
          [no, [Mine, Mine], 'backup\nbackup.bak\nbackup.json']),
    pw_killed(killed_then_bundle, workflow_prompt_run(Prompt, [name(double), sheets(S)|Opts2], _), Opts2, Ws2, Out2),
    pw_bundle([T2], [out(Out2), write_dir(Ws2)], P2, _), pw_run(double, 2, [out(Out2), write_dir(Ws2)], P3, _),
    pw_text(Out2, 'backup.bak/double.py', Kept2),
    check('so does a bundle', [P2, P3, Kept2], [true, true, Mine]),
    pw_killed(killed_bundle, workflow_bundle_run(json([tasks-[T1, T2]]), Opts4, _), Opts4, Ws4, Out4),
    pw_run(four, 4, [out(Out4), write_dir(Ws4)], P4, _), pw_text(Out4, 'tests.log', Log4),
    pw_bundle([T1, T2], [out(Out4), write_dir(Ws4), replace(true)], P5, _), pw_text(Out4, 'tasks/task-1/backup.bak/double.py', Kept4),
    check('a run begins in the directory of a bundle that was killed, without its log, and keeps the texts of its tasks', [P4, Log4, P5, Kept4],
          [true, '(no file)', true, Mine]).

%% pw_killed(+Name, +Run, -Opts, -Ws, -Out): a place with the user's double.py
%% in the workspace, and the goal Run, with Opts for its options, in a program
%% that is killed while the run's test command waits
pw_killed(Name, Run, Opts, Ws, Out) :-
    pw_place(Name, D, Ws, Out), pw_mine(Mine), pw_put(Ws, 'double.py', Mine),
    Opts = [out(Out), write_dir(Ws), targets([python]), replace(true), test_cmd('echo $$ > started; exec sleep 60'), history_file(off), cache(off)],
    pw_child(D, '~q', [Run], File),
    cocolog(C), format(atom(Cmd), 'exec "~w" -s "~w" > "~w/child.log" 2>&1', [C, File, D]),
    proc_spawn(Cmd, Pid),
    pw_wait(Ws, started, 300), proc_stop(Pid),
    pw_sh(Ws, 'kill $(cat started); rm started', _).

%% until the file is there, at most N tenths of a second
pw_wait(Dir, Name, N) :-
    pw_path(Dir, Name, File),
    (   exists_file(File) -> true
    ;   N =< 0 -> true
    ;   sleep(0.1), N1 is N - 1, pw_wait(Dir, Name, N1)
    ).

%% the user's edit while the model answers; the stub may be asked twice
pw_edit_once(Ws, File) :-
    (   nb_getval(pw_edited, yes) -> true
    ;   nb_setval(pw_edited, yes), pw_add(Ws, File, '# an edit\n')
    ).

%% The model's answer may take minutes.
pw_test_repair :-
    section('the repair after a failed test'),
    pw_repaired(repair_plain, true, Pass1, Ws1, _),
    pw_sh(Ws1, 'python3 -B -c "import lib; print(lib.keep(), lib.thrice(2))"; grep -c "bugyguard:begin" lib.py', Py1),
    check('a repair puts the right function in the place of the wrong one', Pass1-Py1, true-'7 6\n1'),
    pw_repaired(repair_edited, pw_edit_once(ws, 'lib.py'), Pass2, Ws2, Out2),
    pw_holds(Ws2, 'lib.py', '# an edit', Edit2),
    check('a file that was edited while the model answered keeps the edit, and the run fails', Pass2-Edit2, false-yes),
    pw_json(Out2, 'repairs.json', Log2), pw_rows(Log2, attempts, [accepted, faults], Faults2),
    check('the log of the repairs says why', Faults2,
          [[@(false), ['a workspace file was changed while the repair was asked: it is left as it is']]]),
    pw_repaired(repair_gone, pw_take_away(ws, 'lib.py'), Pass3, Ws3, _),
    pw_sh(Ws3, 'python3 -B -c "import lib; print(lib.keep(), lib.thrice(2))"', Py3),
    check('a file that was removed meanwhile is given back first', Pass3-Py3, true-'7 6'),
    pw_place(repair_pairs, _, Ws4, Out4), pw_prompt(thrice, 3, Prompt4), pw_times(thrice, 2, Wrong4), pw_times(thrice, 3, Right4), json_codes(Right4, Cs4), atom_codes(Reply4, Cs4),
    assertz(reason_live_stub('TEST REPAIR REQUEST', workflow_test_repair, Reply4)),
    pw_report(workflow_prompt_run(Prompt4, [name-thrice, sheets-Wrong4, out-Out4, write_dir-Ws4, targets-[python], test_repairs-1, test_cmd-'python3 -B -c "import thrice; assert thrice.thrice(2) == 6"', history_file-off, cache-off], R4), R4, Pass4, _),
    retractall(reason_live_stub(_, _, _)),
    check('the facts of a repair count where a program gives its options as pairs', Pass4, true).

%% One run with wrong sheets (twice n), a test that wants three times n, and
%% a model that answers with the right ones after While has run.
pw_repaired(Name, While0, Pass, Ws, Out) :-
    pw_mine(Mine),
    pw_place(Name, _, Ws, Out),
    pw_put(Ws, 'lib.py', Mine),
    (   While0 =.. [P, ws|As] -> While =.. [P, Ws|As] ; While = While0 ),
    nb_setval(pw_edited, no),
    pw_times(thrice, 3, Right), json_codes(Right, Cs), atom_codes(Reply, Cs),
    retractall(reason_live_stub(_, _, _)),
    assertz((reason_live_stub('TEST REPAIR REQUEST', workflow_test_repair, Reply) :- While)),
    pw_run(thrice, 2, [out(Out), write_dir(Ws), paths(json([python-'lib.py'])), embed(true), test_repairs(1),
                       test_cmd('python3 -B -c "import lib; assert lib.thrice(2) == 6"')], Pass, _),
    retractall(reason_live_stub(_, _, _)).

pw_take_away(Ws, File) :-
    pw_path(Ws, File, Path),
    ( exists_file(Path) -> delete_file(Path) ; true ).

%% ---- paths ---------------------------------------------------------------

pw_one_file :-
    section('two targets, or two tasks, for one file'),
    pw_place(one_file, _, Ws1, Out1),
    %% the sources are asked for here, and no build: no compiler has this name
    setenv('CICILANG_BIN', '/no-such-cicilang'),
    pw_run(double, 2, [out(Out1), targets([c, cicilang]), check_edges(false)], _, Q1),
    unsetenv('CICILANG_BIN'),
    pw_get(Q1, transformations, Rows1),
    findall(Same, ( member(Row, Rows1), pw_get(Row, path, Path), pw_get(Row, chars, N),
                    read_file_to_codes(Path, Cs), length(Cs, M), ( N =:= M -> Same = yes ; Same = no ) ), Own1),
    check('C and Cicilang C have a file each, as long as its row says', Own1, [yes, yes]),
    pw_run(double, 2, [out(Out1), write_dir(Ws1), targets([python, c]), paths(json([python-'src/x', c-'src/x']))], Pass2, _),
    pw_sh(Ws1, 'ls', Files2),
    check('two targets with the same path are refused, and nothing is written', Pass2-Files2, refused-''),
    pw_mine(Mine), pw_put(Ws1, 'double.py', Mine),
    pw_run(double, 2, [out(Out1), write_dir(Ws1), targets([python, python]), replace(true), rollback_on_failure(true), test_cmd(false)], _, Q5),
    pw_rows(Q5, rollback, [file, status], Rows5), pw_text(Ws1, 'double.py', Now5),
    check('a target that is named twice is written once, and given back', Rows5-Now5, [['double.py', restored]]-Mine),
    pw_place(one_file_bundle, _, Ws3, Out3),
    Paths3 = paths-json([python-'lib.py']),
    pw_task(double, 2, [Paths3], T3), pw_task(triple, 3, [Paths3], T4),
    pw_bundle([T3, T4], [out(Out3), write_dir(Ws3), replace(true)], Pass3, Q3),
    pw_get(Q3, error, Error3), pw_sh(Ws3, 'ls', Files3), pw_get(Q3, task_count, N3),
    check('a task that would replace the file of the task before it is refused, and nothing is written', [Pass3, Error3, Files3, N3],
          [false, 'task 2 (triple) would replace lib.py, which task 1 (double) writes: embed it, or give one of them a path', '', 2]),
    pw_place(two_files, _, Ws4, Out4),
    pw_task(double, 2, [], T5), pw_task(triple, 3, [], T6),
    pw_bundle([T5, T6], [out(Out4), write_dir(Ws4), replace(true)], Pass4, _),
    pw_sh(Ws4, 'ls', Files4),
    check('two tasks that replace a file each are taken', Pass4-Files4, true-'double.py\ntriple.py').

%% What the tasks of a bundle say, and what they leave out.
pw_tasks :-
    section('the tasks of a bundle'),
    pw_times(double, 2, S1), pw_times(triple, 3, S2),
    Plain = [json([prompt-'the double of a number', method-plan, sheets-S1]), json([prompt-'three times a number', method-plan, sheets-S2])],
    pw_place(tasks_plain, _, Ws1, Out1), Run1 = [out(Out1), write_dir(Ws1)],
    pw_bundle(Plain, [replace(true)|Run1], Pass1, Q1), pw_get(Q1, error, Error1), pw_sh(Ws1, 'ls', Files1),
    check('of two tasks with no name, the second does not replace the file of the first', [Pass1, Error1, Files1],
          [false, 'task 2 (task) would replace task.py, which task 1 (task) writes: embed it, or give one of them a path', '']),
    pw_bundle(Plain, [embed(true)|Run1], Pass2, _), pw_sh(Ws1, 'python3 -B -c "import task; print(task.double(2), task.triple(2))"', Py2),
    check('embedded, both are there', Pass2-Py2, true-'4 6'),
    pw_mine(Mine), pw_prompt(double, 2, Prompt), pw_place(tasks_settings, _, Ws3, Out3),
    findall([P, E, Def],
            ( member(Shared-More, [[embed(true)]-[embed- @(null), replace- @(null)], []-[embed-yes],
                                   []-[embed-maybe], []-[method-'Plan'], []-[prompt-' \t']]),
              pw_put(Ws3, 'double.py', Mine),
              append(More, [prompt-Prompt, name-double, sheets-S1], Pairs),
              append(Shared, [out(Out3), write_dir(Ws3), method(plan)], Opts),
              pw_bundle([json(Pairs)], Opts, P, Q), pw_get(Q, error, E),
              pw_sh(Ws3, 'grep -c "^def double" double.py', Def) ), Rows3),
    check('a setting that is null is the shared one, one that is a word is read, and one that is neither is an error', Rows3,
          [[true, '', '1'], [true, '', '1'],
           [false, 'task 1: "embed" must be true or false, and not maybe', '0'],
           [false, 'task 1: "method" must be plan or derive, and not Plan', '0'],
           [false, 'task 1: each task needs a non-empty prompt', '0']]),
    pw_task(double, 2, [], T4), pw_task(triple, 3, [], T5), pw_place(tasks_dir, _, Ws4, Out4),
    pw_put(Out4, 'tasks/task-2', 'in the way'),
    pw_bundle([T4, T5], [out(Out4), write_dir(Ws4), rollback_on_failure(true)], Pass4, Q4),
    pw_get(Q4, rolled_back, Back4), pw_get(Q4, error, Error4), pw_json(Out4, 'report.json', Report4), pw_get(Report4, pass, Told4), pw_sh(Ws4, 'ls', Files4),
    ( sub_atom(Error4, 0, _, _, 'task 2: ') -> Which4 = 2 ; Which4 = Error4 ),
    check('a task whose artifact directory cannot be written ends the bundle with a report, and the first task''s file goes', [Pass4, Back4, Told4, Which4, Files4],
          [false, @(true), @(false), 2, '']).

%% A file is written where it really stands.
pw_links :-
    section('links in the workspace'),
    pw_place(links, D, Ws, Out),
    pw_put(D, 'outside/settings.py', 'SECRET = 1\n'),
    pw_mine(Mine), pw_put(Ws, 'real/lib.py', Mine),
    pw_sh(Ws, 'ln -s ../outside dir && ln -s ../outside/settings.py double.py && ln -s ../outside/none.py new.py && ln -s "$(pwd)/../outside/abs.py" abs.py && ln -s real inside && ln -s real/lib.py lib.py && ln -s loop.py loop.py', _),
    findall(P-C, ( member(File, ['dir/new.py', 'dir/sub/new.py', 'double.py', 'new.py', 'abs.py', 'loop.py']),
                   pw_run(double, 2, [out(Out), write_dir(Ws), paths(json([python-File])), replace(true)], P, Q),
                   pw_rows(Q, conflicts, [detail], C) ), Rows1),
    Left = false-[['the path leaves the workspace through a link']],
    check('a path that leaves the workspace through a link is a conflict', Rows1, [Left, Left, Left, Left, Left, Left]),
    pw_sh(D, 'ls outside; cat outside/settings.py', Outside1),
    check('and nothing outside is made or changed', Outside1, 'settings.py\nSECRET = 1'),
    findall(P, ( member(File, ['inside/double.py', 'lib.py']),
                 pw_run(double, 2, [out(Out), write_dir(Ws), paths(json([python-File])), embed(true)], P, _) ), Ps2),
    pw_sh(Ws, 'ls real; grep -cE "def (keep|double)" real/lib.py', Inside2),
    check('a link that stays inside is followed', Ps2-Inside2, [true, true]-'double.py\nlib.py\n2'),
    pw_sh(Ws, 'ln -s real/later.py later.py', _),
    pw_run(double, 2, [out(Out), write_dir(Ws), paths(json([python-'later.py'])), replace(true), rollback_on_failure(true), test_cmd(false)], _, Q5),
    pw_rows(Q5, conflicts, [detail], C5), pw_sh(Ws, 'readlink later.py; ls real', Left5),
    check('a link to a file that is not there is a conflict: the link stays, and nothing is made behind it', C5-Left5,
          [['what stands in the place of the file is a link to no file']]-'real/later.py\ndouble.py\nlib.py'),
    pw_sh(D, 'ln -s ws also; mkdir -p elsewhere/ws/sub ws/sub', _),
    pw_path(D, also, Also), pw_run(triple, 3, [out(Out), write_dir(Also)], Pass3, _),
    pw_path(D, elsewhere, Elsewhere),
    working_directory(Old, D), setenv('CDPATH', Elsewhere),
    pw_run(four, 4, [out(Out), write_dir(ws), paths(json([python-'sub/four.py'])), test_cmd('test -f sub/four.py')], Pass4, _),
    unsetenv('CDPATH'), working_directory(_, Old),
    pw_sh(D, 'ls ws/triple.py ws/sub/four.py', Files4),
    check('a workspace that is a link itself, and one named from the working directory, are taken, and the test command runs there',
          [Pass3, Pass4, Files4], [true, true, 'ws/sub/four.py\nws/triple.py']),
    % the other modules build such commands too: none of them may have it
    pw_put(D, 'shows.pl', ':- use_module(\'coding/shell.pl\').\nmain :- ( getenv(\'CDPATH\', V) -> true ; V = none ), writeln(V).\n'),
    pw_path(D, 'shows.pl', Shows6), cocolog(Exe6), format(atom(Cmd6), 'CDPATH=/somewhere ''~w'' -s ''~w''', [Exe6, Shows6]), shell(Cmd6, Said6, _),
    check('a process that loads coding/shell.pl has no CDPATH', Said6, none).

%% A file that the run leaves alone is not the run's program.
pw_conflict_is_not_run :-
    section('a conflict'),
    pw_place(conflict, D, Ws, Out),
    pw_path(D, ran, Ran),
    format(atom(Own), 'open("~w", "a").write("the user\'s file ran")\ndef double(n):\n    return n + n\n', [Ran]),
    pw_put(Ws, 'double.py', Own),
    pw_run(double, 2, [out(Out), write_dir(Ws)], Pass, Q),
    pw_text(D, ran, Text), pw_text(Ws, 'double.py', Now),
    check('a file that differs is left as it is, and is not run', [Pass, Now, Text], [false, Own, '(no file)']),
    pw_rows(Q, written, [file], Written), pw_rows(Q, conflicts, [file, detail], Conflicts),
    check('the report has it as a conflict and not as written', Written-Conflicts, []-[['double.py', 'workspace file differs']]).

%% ---- git -----------------------------------------------------------------

%% a repository with util.py and other.txt in one commit, its user its own
pw_repo(Ws) :-
    pw_mine(Mine), pw_put(Ws, 'util.py', Mine), pw_put(Ws, 'other.txt', 'base\n'),
    pw_sh(Ws, 'git init -q . && git config user.email test@example.invalid && git config user.name test && git add . && git commit -q -m base', _).

pw_hook(Ws, Body) :- pw_hook(Ws, 'pre-commit', Body).

pw_hook(Ws, Kind, Body) :-
    format(atom(Text), '#!/bin/sh\n~w\n', [Body]),
    atom_concat('.git/hooks/', Kind, File), atom_concat('chmod +x ', File, Cmd),
    pw_put(Ws, File, Text),
    pw_sh(Ws, Cmd, _).

pw_git_says(Q, Status, Error) :-
    pw_get(Q, git, Git),
    ( Git = json(_) -> pw_get(Git, status, Status), pw_get(Git, error, Error) ; Status = none, Error = none ).

pw_commit :-
    section('a commit'),
    Util = paths(json([python-'util.py'])),
    pw_place(commit, _, Ws1, Out1),
    pw_repo(Ws1),
    pw_sh(Ws1, 'echo mine >> other.txt && git add other.txt && echo loose > loose.txt', _),
    Run1 = [out(Out1), write_dir(Ws1), Util, embed(true), commit_message('add double')],
    pw_run(double, 2, Run1, Pass1, Q1), pw_git_says(Q1, Status1, _),
    pw_sh(Ws1, 'git show --name-only --format=%s HEAD | tr "\\n" " "; git status --short', Log1),
    check('a commit has the file that the run wrote, and no other staged or new one', [Pass1, Status1, Log1],
          [true, committed, 'add double  util.py M  other.txt\n?? loose.txt']),
    pw_sh(Ws1, 'git rev-parse HEAD', Head1),
    pw_run(double, 2, Run1, Pass2, Q2), pw_git_says(Q2, Status2, _),
    pw_sh(Ws1, 'git rev-parse HEAD', Head2),
    check('the same run again has nothing to commit, and passes', [Pass2, Status2, Head2], [true, no_changes, Head1]),
    pw_place(commit_bundle, _, Ws3, Out3),
    pw_repo(Ws3),
    Util = paths(UtilJ), pw_task(double, 2, [paths-UtilJ], T1), pw_task(triple, 3, [paths-UtilJ], T2),
    pw_bundle([T1, T2], [out(Out3), write_dir(Ws3), embed(true), commit_message('two functions')], Pass3, Q3),
    pw_git_says(Q3, Status3, _), pw_sh(Ws3, 'git status --short; git show HEAD | grep -c "^+# bugyguard:begin"', Log3),
    check('two tasks in one file are one commit', [Pass3, Status3, Log3], [true, committed, '2']),
    pw_place(commit_pattern, _, Ws4, Out4),
    pw_repo(Ws4),
    pw_sh(Ws4, 'echo "a = 1" > f1.py && git add f1.py && git commit -q -m f1 && echo "unfinished" >> f1.py', _),
    pw_run(double, 2, [out(Out4), write_dir(Ws4), paths(json([python-'f[1].py'])), commit_message('add f')], Pass4, _),
    pw_sh(Ws4, 'git show --name-only --format=%s HEAD | tr "\\n" " "; git status --short', Log4),
    check('a file name with brackets is a name and no pattern', Pass4-Log4, true-'add f  f[1].py  M f1.py'),
    pw_place(commit_config, _, Ws5, Out5),
    pw_repo(Ws5),
    pw_sh(Ws5, 'git config status.showUntrackedFiles no; echo "gen/" > .gitignore; git add .gitignore; git commit -q -m ignore', _),
    pw_run(double, 2, [out(Out5), write_dir(Ws5), commit_message('add double')], Pass5, Q5), pw_git_says(Q5, Status5, _),
    check('a new file is committed where the user''s git hides new files', Pass5-Status5, true-committed),
    pw_run(triple, 3, [out(Out5), write_dir(Ws5), paths(json([python-'gen/triple.py'])), commit_message('add triple')], Pass6, Q6),
    pw_git_says(Q6, Status6, _),
    check('a new file that git ignores is not committed, and the run does not say that nothing changed', Pass6-Status6, false-commit_failed),
    %% what changes after the run has written is not the run's
    findall([P, S, State, Edits],
            ( member(c(Name, Kind, Test), [c(commit_edited, one, 'echo "# an edit" >> util.py'), c(commit_edited_bundle, many, 'echo "# an edit" >> util.py'),
                                           c(commit_tested, one, 'echo "# an edit" > other.txt')]),
              pw_place(Name, _, Ws, Out), pw_repo(Ws),
              Opts = [out(Out), write_dir(Ws), embed(true), commit_message('add'), rollback_on_failure(true), test_cmd(Test)],
              ( Kind == one -> pw_run(double, 2, [Util|Opts], P, Q) ; pw_bundle([T1, T2], Opts, P, Q) ),
              pw_git_says(Q, S, _), pw_state(Ws, State), pw_sh(Out, 'cat backup/util.py.changed-* 2>/dev/null | grep -c "an edit"', Edits) ), Rows7),
    check('an edit of the file while the tests run is not committed, and that text is kept as the file goes back; an edit of another file is no matter', Rows7,
          [[false, commit_failed, 'base ||0', '1'], [false, not_attempted, 'base ||0', '1'], [true, committed, 'add base | M other.txt;|1', '0']]),
    pw_place(commit_later, _, Ws8, Out8), pw_repo(Ws8),
    pw_task(triple, 3, [], T8), Run8 = [out(Out8), write_dir(Ws8)],
    pw_run(double, 2, Run8, _, _), pw_run(double, 2, [commit_message('add double')|Run8], PassA8, QA8), pw_git_says(QA8, StatusA8, _),
    pw_bundle([T8], Run8, _, _), pw_bundle([T8], [commit_message('add triple')|Run8], PassB8, QB8), pw_git_says(QB8, StatusB8, _),
    pw_sh(Ws8, 'git log --name-only --format=%s | tr "\\n" " "; git status --short', Log8),
    check('a file that an earlier run wrote is committed by a later one that is asked for it', [PassA8-StatusA8, PassB8-StatusB8, Log8],
          [true-committed, true-committed, 'add triple  triple.py add double  double.py base  other.txt util.py ']).

pw_commit_refused :-
    section('a commit that is refused'),
    Util = paths(json([python-'util.py'])),
    pw_place(hook, _, Ws1, Out1),
    pw_repo(Ws1), pw_hook(Ws1, 'echo "the hook says no"; exit 1'),
    findall([P, S, E, B, St],
            ( member(Path, [Util, paths(json([python-'new/file.py']))]),
              pw_run(double, 2, [out(Out1), write_dir(Ws1), Path, embed(true), commit_message('add double'), rollback_on_failure(true)], P, Q),
              pw_git_says(Q, S, E), pw_get(Q, rolled_back, B),
              pw_sh(Ws1, 'git status --short; git diff --cached --name-only', St) ), Rows1),
    Refused1 = [false, commit_failed, 'the hook says no', @(true), ''],
    check('a commit that a hook refuses leaves nothing in the index, of a changed file and of a new one', Rows1, [Refused1, Refused1]),
    pw_place(hook_first, _, Ws2, Out2),
    pw_sh(Ws2, 'git init -q . && git config user.email test@example.invalid && git config user.name test', _),
    pw_hook(Ws2, 'exit 1'),
    findall(St, ( member(W-O, [Ws1-Out1, Ws2-Out2]),
                  pw_run(double, 2, [out(O), write_dir(W), paths(json([python-'new.py'])), commit_message('add double')], _, _),
                  pw_sh(W, 'git status --short', St) ), Sts2),
    check('with no rollback the new file is there and not staged, in a repository with no commit too', Sts2, ['?? new.py', '?? new.py']),
    answer(( wp_git_run(Ws1, '-c alias.slow="!sleep 5" slow', 200, _, Out3) ), Out3, Said3),
    ( sub_atom(Said3, 0, _, _, 'git was stopped after 200 ms') -> Stopped3 = yes ; Stopped3 = Said3 ),
    check('a git that is stopped at its time says so', Stopped3, yes),
    pw_place(dirty, _, Ws4, Out4),
    pw_repo(Ws4), pw_add(Ws4, 'util.py', 'TOKEN = "for this machine only"\n'),
    pw_run(double, 2, [out(Out4), write_dir(Ws4), Util, embed(true), commit_message('add double')], Pass4, Q4),
    pw_git_says(Q4, Status4, Error4), pw_sh(Ws4, 'git log --format=%s', Log4),
    check('the user''s own changes in the file are not committed, and the report names the file', [Pass4, Status4, Error4, Log4],
          [false, commit_failed, 'not committed: util.py had changes of your own before the run; commit or stash them first', base]),
    pw_place(no_repository, _, Ws5, Out5),
    pw_run(double, 2, [out(Out5), write_dir(Ws5), commit_message('add double')], Pass5, Q5), pw_git_says(Q5, Status5, Error5),
    ( sub_atom(Error5, 0, _, Rest5, 'git finds no repository at write_dir: '), Rest5 > 0 -> Why5 = yes ; Why5 = Error5 ),
    check('a workspace that is in no repository is said, with the words of git', [Pass5, Status5, Why5], [false, commit_failed, yes]).

%% The repository's hooks can change what is committed, and can end git.
pw_hooks :-
    section('the hooks of the repository'),
    Run = [paths(json([python-'util.py'])), embed(true), commit_message('add double'), rollback_on_failure(true)],
    findall([Name, P, S, B, State, Locks],
            ( member(h(Name, Kind, Hook),
                     [h(hook_changes, 'pre-commit', 'echo "# of the hook" >> util.py; git add util.py'),
                      h(hook_adds, 'pre-commit', 'echo more >> other.txt; echo new > new.txt; git add other.txt new.txt'),
                      h(hook_silent, 'pre-commit', 'exit 1'),
                      h(hook_kills, 'pre-commit', 'echo checking; kill -9 $PPID; sleep 1'),
                      h(hook_kills_late, 'post-commit', 'kill -9 $PPID; sleep 1')]),
              pw_place(Name, _, Ws, Out), pw_repo(Ws), pw_hook(Ws, Kind, Hook),
              pw_sh(Ws, 'echo mine > staged.txt; git add staged.txt', _),
              pw_run(double, 2, [out(Out), write_dir(Ws)|Run], P, Q),
              pw_git_says(Q, S, _), pw_get(Q, rolled_back, B), pw_state(Ws, State), pw_sh(Ws, 'ls .git | grep lock', Locks) ), Rows),
    Yes = @(true), No = @(false),
    check('each way in which a hook can act leaves the files, the index and the report in agreement, and no lock', Rows,
          [[hook_changes, false, committed, No, 'add double base |A  staged.txt;|1', ''],
           [hook_adds, true, committed, No, 'add double base |A  staged.txt;|1', ''],
           [hook_silent, false, commit_failed, Yes, 'base |A  staged.txt;|0', ''],
           [hook_kills, false, commit_failed, Yes, 'base |A  staged.txt;|0', ''],
           [hook_kills_late, true, committed, No, 'add double base |A  staged.txt;|1', '']]),
    findall(Error, ( member(Name, [hook_changes, hook_adds, hook_silent]), pw_place(Name, _, _, Out), pw_json(Out, 'git.json', Git), pw_get(Git, error, Error) ), Errors),
    check('the report says what a hook changed, and that one gave no reason', Errors,
          ['a hook of the repository changed util.py: the commit holds a text that was not verified', '',
           'git commit ended with status 1 and gave no reason']),
    %% behind the review gate the task commits by itself, and reviews again
    pw_place(hook_gate, D2, Ws2, Out2), pw_repo(Ws2), pw_hook(Ws2, 'echo "# of the hook" >> util.py; git add util.py'),
    pw_times(double, 2, S2), pw_prompt(double, 2, Prompt2),
    json_codes(json([id-gate, objective-'add double', repo-Ws2, prompt-Prompt2, sheets-S2, targets-[python], paths-json([python-'util.py']),
                     embed- @(true), test_cmd-true, commit_message-'add double', dry_run- @(false)]), Cs2),
    atom_codes(Spec2, Cs2), pw_put(D2, 'spec.json', Spec2),
    format(atom(Args2), '--file "~w/spec.json" --out "~w" --no-cache --no-history', [D2, Out2]),
    pw_cli('coding/workflow/bugyguard_task.pl', Args2, Said2, Exit2),
    pw_says(Said2, 'a hook of the repository changed util.py', Why2), pw_state(Ws2, State2),
    check('a repository task that commits behind its review gate does not pass either, and its commit stays', [Exit2, Why2, State2],
          [1, yes, 'add double base ||1']).

%% A hook may be a whole test suite. This one takes more than the 30 seconds
%% that other git commands have; the child runs while the other sections do.
pw_slow_hook_begins(slow(Pid, Ws, Out)) :-
    pw_place(slow_hook, D, Ws, Out),
    pw_repo(Ws), pw_hook(Ws, 'sleep 31'),
    pw_times(double, 2, Sheets),
    format(atom(Child), ':- use_module(\'coding/workflow/prompt_workflow.pl\').\nmain :-\n    workflow_prompt_run(\'double(n: int) -> int: 2 times n.\', [name(double), sheets(~q), out(~q), write_dir(~q), targets([python]), commit_message(\'add double\'), history_file(off), cache(off)], _).\n',
           [Sheets, Out, Ws]),
    pw_put(D, 'child.pl', Child),
    cocolog(C),
    format(atom(Cmd), 'exec "~w" -s "~w/child.pl" > "~w/child.log" 2>&1', [C, D, D]),
    proc_spawn(Cmd, Pid).

pw_slow_hook(slow(Pid, Ws, Out)) :-
    section('a commit hook of 31 seconds'),
    ( proc_wait(Pid, 90000, _) -> true ; proc_stop(Pid) ),
    pw_json(Out, 'git.json', Git), pw_get(Git, status, Status),
    pw_sh(Ws, 'ls .git | grep lock; git log -1 --format=%s', Left),
    check('the commit waits for the hook, and no lock is left in the repository', Status-Left, committed-'add double').

%% ---- the command lines ---------------------------------------------------

%% run_prompt.pl is the first name of bugyguard.pl.
pw_command_lines :-
    section('the command line of one task'),
    pw_place(lines, D, _, Out),
    format(atom(OutArg), '--out "~w" ', [Out]),
    findall(Said, ( member(Program, ['coding/workflow/bugyguard.pl', 'coding/workflow/run_prompt.pl']),
                    findall(Exit-Lines, ( member(More0, ['', '--test-cmd "exit 3"', '--no-such-option']),
                                          atom_concat(OutArg, More0, More), pw_cli_run(Program, D, double, 2, More, Text, Exit),
                                          atomic_list_concat(Ls, '\n', Text), findall(L, ( member(L, Ls), \+ sub_atom(L, 0, _, _, 'time: ') ), Lines) ), Said) ), [One, Other]),
    check('run_prompt.pl answers as bugyguard.pl does: a run that passes, one that does not, a usage error', Other, One),
    findall(Exit-Lines, ( member(Exit-Ls, One), findall(L, ( member(L, Ls), member(W, ['quality:', 'reason:', 'usage error:']), sub_atom(L, 0, _, _, W) ), Lines) ), Ends),
    Quality = 'proof=true execution=true examples=2 test=false rolled_back=false git_committed=false',
    atom_concat('quality: pass=true ', Quality, Passed), atom_concat('quality: pass=false ', Quality, Failed),
    check('each says how it ended, and its exit status agrees', Ends,
          [0-[Passed], 1-[Failed, 'reason: the test command ended with exit 3'], 1-['usage error: unknown argument --no-such-option']]),
    pw_sh(D, 'printf "double(n: int) -> int: caf\\351\\n" > latin.txt; printf "\\357\\273\\277double(n: int) -> int: caf\\303\\251\\n" > mark.txt', _),
    findall([E, Line, Files], ( member(More0, ['--prompt-file "~w/latin.txt"', '--prompt-file "~w/mark.txt"', '--prompt "  "', '--out']),
                                ( sub_atom(More0, _, _, _, '~w') -> format(atom(More1), More0, [D]) ; More1 = More0 ),
                                atom_concat(OutArg, More1, More), pw_sh(D, 'rm -rf out; mkdir out', _),
                                pw_cli_run(D, double, 2, More, Text, E), pw_line(Text, 'usage error:', Line), pw_sh(D, 'ls out | grep "py$"', Files) ), Rows3),
    check('a prompt that is no UTF-8 text, a blank one and an option with no value are usage errors; a byte order mark hides no name', Rows3,
          [[1, 'usage error: the prompt is no UTF-8 text', ''], [0, none, 'double.py'],
           [1, 'usage error: no task: give --prompt TEXT or --prompt-file FILE', ''], [1, 'usage error: --out needs a value', '']]).

%% What a run or a bundle does not know is refused by its name: it would be
%% a file in git's own directory, a path that no target has, or a test that
%% nobody runs.
pw_not_passed_over :-
    section('a path, a field and a number that do not read'),
    pw_place(passed_over, _, Ws, Out), pw_repo(Ws),
    findall(Said, ( member(Ps-Word, [[python-'.git/hooks/post-commit']-'.git/hooks/post-commit', [python-'sub/.GIT/x.py']-'sub/.GIT/x.py',
                                     [pyton-'double.py']-'paths names pyton']),
                    answer(workflow_prompt_run('double(n: int) -> int: twice n.', [name(double), out(Out), write_dir(Ws), targets([python]), paths(json(Ps)), history_file(off), cache(off)], Rp), Rp, Got),
                    ( Got = error(wp_bad_paths(T)), sub_atom(T, _, _, _, Word) -> Said = named ; Said = Got ) ), Saids),
    check('a path in the directory of git, in any case of its letters, and one for no target are refused by name', Saids, [named, named, named]),
    pw_sh(Ws, 'ls .git/hooks | grep -v sample; git status --short', Left), check('and nothing is written', Left, ''),
    pw_times(double, 2, S1),
    findall([P, Err], ( member(F, [test_cmd-false, commit_message-'add it', random_cases-'50', repairs- -1, random_seed-x, infer_seconds-0]),
                        pw_bundle([json([F, prompt-'double(n: int) -> int: twice n.', name-double, sheets-S1])], [out(Out), write_dir(Ws)], P, Q), pw_get(Q, error, Err) ), Rows),
    check('a field of the bundle in one of its tasks, and a number that is none, are errors of that task', Rows,
          [[false, 'task 1: "test_cmd" is a field of the bundle, and not of one task'],
           [false, 'task 1: "commit_message" is a field of the bundle, and not of one task'],
           [false, 'task 1: "random_cases" must be a whole number of 0 or more, and not 50'],
           [false, 'task 1: "repairs" must be a whole number of 0 or more, and not -1'],
           [false, 'task 1: "random_seed" must be a whole number, and not x'],
           [false, 'task 1: "infer_seconds" must be a number above 0, and not 0']]),
    findall([P, Err], ( member(F, [name-5, paths-json([python-5]), paths-json([python-['a.py']]), paths-json([python-' '])]),
                        pw_bundle([json([F, prompt-'double(n: int) -> int: twice n.', name-double, sheets-S1])], [out(Out), write_dir(Ws)], P, Q), pw_get(Q, error, Err) ), Rows3),
    check('so are a name and a path that are no text', Rows3,
          [[false, 'task 1: "name" must be a text, and not 5'],
           [false, 'task 1 (double) did not pass: [\'the path for python must be a text, and not 5\']'],
           [false, 'task 1 (double) did not pass: [\'the path for python must be a text, and not [a.py]\']'],
           [false, 'task 1 (double) did not pass: [\'target path must be a safe relative path:  \']']]),
    pw_place(null_path, _, Ws4, Out4),
    pw_bundle([json([prompt-'double(n: int) -> int: twice n.', name-double, sheets-S1, paths-json([python- @(null)])])], [out(Out4), write_dir(Ws4)], P4, _), pw_sh(Ws4, 'ls', Files4),
    check('a path that is null is not given', P4-Files4, true-'double.py'),
    pw_put(Ws, 'bin/tool', '#!/usr/bin/env python3\ndef old():\n    return 1\n'),
    pw_run(double, 2, [out(Out), write_dir(Ws), paths(json([python-'bin/tool'])), embed(true)], P2, Q2), pw_get(Q2, workspace_pass, W2),
    check('a Python file whose name has no .py is read, and its function is tried', P2-W2, true-(@(true))).

%% An option that stands in the bundle's file where the command does not read
%% it ends the command: the bundle would run without its test.
pw_bundle_file :-
    section('the command line of a bundle'),
    pw_place(bundle_file, D, Ws, Out),
    pw_task(double, 2, [], T), T = json(Pairs),
    findall(Exit-Line, ( member(Bundle, [[tasks-[T], name-mine, test_cmd- @(null)], [tasks-[json([write_dir-'/'|Pairs])], test_cmd-false], [tasks-[]]]),
                         json_codes(json(Bundle), Cs), atom_codes(Text, Cs), pw_put(D, 'b.json', Text),
                         format(atom(Args), '--file "~w/b.json" --out "~w" --write-dir "~w" --targets python --no-cache --no-history', [D, Out, Ws]),
                         pw_cli('coding/workflow/bugyguard_tasks.pl', Args, Said, Exit),
                         ( member(W, ['usage error:', 'reason:']), pw_line(Said, W, Line), Line \== none -> true ; Line = none ) ), Rows),
    check('a test command in the file is refused, and a bundle that fails says why', Rows,
          [0-none,
           1-'usage error: the bundle file gives test_cmd, write_dir where it is not read: the options of this command say what the tasks share',
           1-'reason: bundle needs a non-empty "tasks" list of JSON objects']).

%% ---- the cache -----------------------------------------------------------

pw_cache_clear :-
    section('the cache''s --clear'),
    pw_place(cache, D, _, Out),
    pw_path(D, cache, Cache),
    pw_times(double, 2, Sheets), json_codes(Sheets, Cs), atom_codes(Reply, Cs),
    pw_prompt(double, 2, Prompt),
    assertz(reason_live_stub('double(n: int)', plan, Reply)),
    pw_report(workflow_prompt_run(Prompt, [out(Out), method(plan), name(double), repairs(0), targets([python]), history_file(off), cache_dir(Cache)], R), R, Pass, _),
    retractall(reason_live_stub(_, _, _)),
    pw_sh(Cache, 'mkdir ../again; for e in *.pl; do mkdir -p "../again/$e/mine"; done', _),
    pw_sh(Cache, 'printf "main :- true.\\n" > app.pl; cp app.pl 0123456789abcdef.pl; cp app.pl notes.txt; ls | wc -l | tr -d " "', Before),
    format(atom(List), '--dir "~w" --list', [Cache]), format(atom(Clear), '--dir "~w" --clear', [Cache]),
    pw_cli('coding/workflow/bugyguard_cache.pl', List, Listed, _),
    pw_cli('coding/workflow/bugyguard_cache.pl', Clear, Cleared, Exit),
    ( sub_atom(Listed, _, _, _, 'entries: 1\n') -> One = yes ; One = no ),
    ( sub_atom(Cleared, _, _, _, 'cleared: 1') -> Told = yes ; Told = no ),
    pw_sh(Cache, 'ls | tr "\\n" " "', After),
    check('--clear removes the one entry, and leaves the other files of the directory', [Pass, Before, One, Told, Exit, After],
          [true, '4', yes, yes, 0, '0123456789abcdef.pl app.pl notes.txt ']),
    pw_path(Cache, '0000000000000000000000000000000000000000000000000000000000000000.pl', Entry3), write_file_from_codes(Entry3, []),
    setenv('BUGYGUARD_CACHE_DIR', Cache), pw_cli('coding/workflow/bugyguard_cache.pl', '--dir "" --clear', Said3, Exit3), unsetenv('BUGYGUARD_CACHE_DIR'),
    pw_line(Said3, 'usage error:', Line3), ( exists_file(Entry3) -> Left3 = there ; Left3 = gone ),
    check('an empty value of --dir is no directory, and clears nothing', [Exit3, Line3, Left3], [1, 'usage error: --dir needs a value', there]),
    format(atom(Again), '--dir "~w/again" --clear', [D]),
    pw_cli('coding/workflow/bugyguard_cache.pl', Again, Said2, Exit2), pw_line(Said2, 'cleared:', Line2), pw_sh(D, 'ls again | wc -l | tr -d " "', Left2),
    check('a directory with an entry''s name is none, and is not counted', [Exit2, Line2, Left2], [0, 'cleared: 0', '1']).

%% ---- an artifact directory with files of the user --------------------------

pw_own_directory :-
    section('an artifact directory that holds files of the user'),
    pw_mine(Mine),
    pw_place(own_directory, D1, Ws1, _),
    pw_put(Ws1, 'src/double.py', Mine), pw_path(Ws1, src, Src1),
    pw_put(D1, 'o2/report.json', '{"mine": 1}\n'), pw_path(D1, o2, Out2),
    pw_put(D1, 'o3/backup/double.py', Mine), pw_path(D1, o3, Out3),
    pw_put(Ws1, 'double.py', 'def old():\n    return 1\n'),
    findall(P, ( member(Out, [Src1, Out2, Out3]),
                 pw_run(double, 2, [out(Out), write_dir(Ws1), embed(true)], P, _) ), Ps1),
    pw_text(Ws1, 'src/double.py', T1), pw_text(D1, 'o2/report.json', T2), pw_text(D1, 'o3/backup/double.py', T3),
    check('a source of that name, a report.json, a directory named backup: refused, and each stays',
          [Ps1, T1, T2, T3], [[refused, refused, refused], Mine, '{"mine": 1}\n', Mine]),
    pw_put(D1, 'o4/notes.txt', 'mine\n'), pw_path(D1, o4, Out4),
    findall(P, ( member(K, [2, 3]), pw_run(f, K, [out(Out4), targets([python, cocolog, c])], P, _) ), Ps4),
    pw_text(D1, 'o4/notes.txt', T4),
    check('one with other files is taken, and taken again', Ps4-T4, [true, true]-'mine\n').

%% ---- a block that an earlier version wrote ----------------------------------

%% It was named `task' where the run had no name.
pw_old_block :-
    section('a block that is named task'),
    pw_place(old_block, _, Ws1, Out1),
    pw_put(Ws1, 'm.py', 'def keep():\n    return 7\n\n# bugyguard:begin task\ndef double(n):\n    return n + n + 1\n# bugyguard:end task\n'),
    pw_put(Ws1, 'm.pl', 'keep(7).\n\n% bugyguard:begin task\ndouble(N, R) :-\n    R is N + N + 1.\n% bugyguard:end task\n'),
    pw_put(Ws1, 'm.c', 'int keep(void) { return 7; }\n\n/* bugyguard:begin task */\nlong double_(long n)\n{\n    return n + n + 1;\n}\n/* bugyguard:end task */\n'),
    Opts1 = [out(Out1), write_dir(Ws1), targets([python, cocolog, c]), embed(true),
             paths(json([python-'m.py', cocolog-'m.pl', c-'m.c']))],
    Count = 'grep -c "bugyguard:begin" m.py m.pl m.c | tr "\\n" " "; python3 -B -c "import m; print(m.double(4), m.keep())"',
    pw_times(double, 2, S1), pw_prompt(double, 2, Text1), pw_ask(Text1, [sheets(S1)|Opts1], Pass1, _),
    pw_sh(Ws1, Count, Now1),
    check('it stays the block of its function, in Python, Cocolog and C', Pass1-Now1, true-'m.py:1 m.pl:1 m.c:1 8 7'),
    pw_times(triple, 3, S2), pw_prompt(triple, 3, Text2), pw_ask(Text2, [sheets(S2)|Opts1], Pass2, _),
    pw_sh(Ws1, Count, Now2),
    check('and another function gets a block of its own', Pass2-Now2, true-'m.py:2 m.pl:2 m.c:2 8 7').

%% ---- what stands around a block ----------------------------------------------

pw_place_of_block :-
    section('the user''s code around a block'),
    pw_mine(Mine), pw_place(around, _, Ws1, Out1),
    findall(P-T, ( member(File-Text, ['guard.py'-'if __name__ == "__main__":\n    print(double(21))\n',
                                      'call.py'-'def main():\n    print(double(21))\n\n\nmain()\n',
                                      'use.py'-'answer = double(21)\nprint(answer)\n',
                                      'args.py'-'import sys\n\ndef main():\n    print(double(21))\n\nif len(sys.argv) > 1:\n    main()\n',
                                      'try.py'-'def main():\n    print(double(21))\n\ntry:\n    main()\nexcept OSError:\n    pass\n',
                                      'plain.py'-'print("42")\n']),
                   atom_concat(Mine, Text, Whole), pw_put(Ws1, File, Whole),
                   pw_run(double, 2, [out(Out1), write_dir(Ws1), paths(json([python-File])), embed(true)], P, _),
                   atomic_list_concat(['python3 -B ', File, ' now'], Cmd), pw_sh(Ws1, Cmd, T) ), Rows1),
    check('a script that uses the new function runs: its block stands before the lines that run', Rows1,
          [true-'42', true-'42', true-'42', true-'42', true-'42', true-'42']),
    % a file that an earlier version wrote, with two blocks at its end
    atom_concat(Mine, 'def main():\n    print(double(21) + triple(1))\n\nif __name__ == "__main__":\n    main()\n\n# bugyguard:begin double\ndef double(n):\n    return n + n\n# bugyguard:end double\n\n# bugyguard:begin triple\ndef triple(n):\n    return n + n + n\n# bugyguard:end triple\n', Old3),
    pw_put(Ws1, 'old.py', Old3),
    findall(P-St, ( member(F-K, [double-2, triple-3, triple-3]),
                    pw_run(F, K, [out(Out1), write_dir(Ws1), paths(json([python-'old.py'])), embed(true)], P, Q), pw_rows(Q, transformations, [status], [[St]]) ), Rows3),
    pw_sh(Ws1, 'python3 -B old.py; python3 -B -c "import old; print(old.keep())"; grep -c "bugyguard:begin" old.py', Py3),
    check('blocks that stand below the line that runs go before it, and then they stay', Rows3-Py3,
          [true-embedded_updated, true-embedded_updated, true-same]-'45\n7\n2'),
    pw_place(quotes, _, Ws2, Out2),
    pw_put(Ws2, 'g.pl', 'first(Cs) :- Cs = "ab".\n'),
    pw_greets(hello, 'Hello ', Prompt2, S2),
    pw_ask(Prompt2, [name(hello), sheets(S2), out(Out2), write_dir(Ws2), targets([cocolog]),
                     paths(json([cocolog-'g.pl'])), embed(true)], Pass2, _),
    pw_add(Ws2, 'g.pl', '\nlast(Cs) :- Cs = "ab".\n'),
    cocolog(C2),
    format(atom(Ask2), '"~w" run g.pl "first(A), last(B), atom_string(\'Bo\', S), hello(S, C), print([A, B, C]), nl"', [C2]),
    pw_sh(Ws2, Ask2, Pl2),
    check('a "..." of the user''s reads below a block as it does above it, and the block''s own are strings', Pass2-Pl2,
          true-'[[97,98],[97,98],"Hello Bo"]').

%% ---- the names of the user's file ---------------------------------------------

pw_names_read :-
    section('the names that a file really defines'),
    pw_place(names_read, _, Ws1, Out1),
    pw_put(Ws1, 'price.py', 'try:\n    from no_such_module_of_this_test import _f\nexcept ImportError:\n    def _f(x):\n        return "%.2f EUR" % x\n\ndef price(net):\n    return _f(net * 1.19)\n'),
    pw_run(double, 2, [out(Out1), write_dir(Ws1), paths(json([python-'price.py'])), embed(true)], Pass1, Q1),
    pw_rows(Q1, conflicts, [detail], C1), pw_sh(Ws1, 'python3 -B -c "import price; print(price.price(10))"', Price1),
    check('a name that is bound in a try statement is a conflict, and the file''s function answers as before',
          [Pass1, C1, Price1], [false, [['the file defines names of the block itself: _f']], '11.90 EUR']),
    findall(P-C, ( member([T, File, Text],
                          [[python, 'doc.py', '"""An example:\n\ndef double(n):\n    return n + n\n"""\nimport math, os\n\ndef keep():\n    return math.floor(7.5)\n'],
                           [cocolog, 'doc.pl', '/*\ndouble(X, Y) :- Y is X + X.\n*/\nkeep(7).\n'],
                           [c, 'doc.c', '/* the old one\nlong double_(long n) { return n + n; }\n*/\nint keep(void) { return 7; }\n'],
                           [c, 'own.c', '/* this one */\nlong double_(long n) { return n + n; }\n']]),
                   pw_put(Ws1, File, Text),
                   pw_run(double, 2, [out(Out1), write_dir(Ws1), targets([T]), paths(json([T-File])), embed(true)], P, Q),
                   pw_rows(Q, conflicts, [detail], C) ), Rows2),
    check('a definition in a docstring or in a comment is none, and one below a comment is one', Rows2,
          [true-[], true-[], true-[], false-[['the file defines names of the block itself: double_']]]).

%% ---- paths that are no file's ---------------------------------------------------

pw_odd_path :-
    section('a path with a line break, and a pipe in a file''s place'),
    pw_place(odd_path, D1, Ws1, Out1), pw_path(D1, ran, Ran1), setenv('PW_RAN', Ran1),
    pw_run(double, 2, [out(Out1), write_dir(Ws1), targets([cocolog]),
                       paths(json([cocolog-'x.pl\n:- shell(\'touch "$PW_RAN"\').\n%']))], Pass1, _),
    unsetenv('PW_RAN'), pw_sh(Ws1, 'ls', Files1), pw_text(D1, ran, Text1),
    check('a path that would put a line into a driver is refused, and nothing ran', [Pass1, Files1, Text1],
          [refused, '', '(no file)']),
    pw_place(pipe, D2, Ws2, Out2),
    pw_sh(Ws2, 'mkfifo double.py', _),
    pw_times(double, 2, S2),
    format(atom(Child), ':- use_module(\'coding/workflow/prompt_workflow.pl\').\nmain :-\n    workflow_prompt_run(\'double(n: int) -> int: 2 times n.\', [name(double), sheets(~q), out(~q), write_dir(~q), targets([python]), replace(true), history_file(off), cache(off)], _).\n',
           [S2, Out2, Ws2]),
    pw_put(D2, 'child.pl', Child), cocolog(C2),
    format(atom(Cmd2), 'exec "~w" -s "~w/child.pl" > "~w/child.log" 2>&1', [C2, D2, D2]),
    proc_spawn(Cmd2, Pid2),
    ( proc_wait(Pid2, 20000, _) -> Ended2 = yes ; proc_stop(Pid2), Ended2 = no ),
    pw_json(Out2, 'report.json', R2), pw_get(R2, quality, Q2),
    ( Q2 = json(_) -> pw_rows(Q2, conflicts, [file, detail], Conflicts2) ; Conflicts2 = Q2 ),
    check('a pipe in the file''s place is a conflict, and the run ends', Ended2-Conflicts2,
          yes-[['double.py', 'what stands in the place of the file is no file']]).

%% ---- the same run again ----------------------------------------------------------

pw_same_again :-
    section('a block that is there already'),
    pw_mine(Mine), pw_place(same_again, _, Ws1, Out1), pw_put(Ws1, 'lib.py', Mine),
    findall([P, St, A, F], ( member(K, [2, 2, 3]),
                             pw_run(f, K, [out(Out1), write_dir(Ws1), paths(json([python-'lib.py'])), embed(true)], P, Q),
                             pw_rows(Q, transformations, [status], [[St]]), pw_rows(Q, applied, [status], A),
                             pw_get(Q, patch, Patch), pw_rows(Patch, files, [file], F) ), Rows1),
    check('the same block again changes nothing, and the report says so; another one is an update', Rows1,
          [[true, embedded, [[embedded]], [['lib.py']]], [true, same, [], []],
           [true, embedded_updated, [[embedded_updated]], [['lib.py']]]]).

%% ---- a test command that formats the file ------------------------------------------

pw_formatter :-
    section('a repair where the test command changes the file'),
    pw_mine(Mine), pw_place(formatter, _, Ws1, Out1), pw_put(Ws1, 'lib.py', Mine),
    pw_times(thrice, 3, Right), json_codes(Right, Cs), atom_codes(Reply, Cs),
    retractall(reason_live_stub(_, _, _)),
    assertz(reason_live_stub('TEST REPAIR REQUEST', workflow_test_repair, Reply)),
    pw_run(thrice, 2, [out(Out1), write_dir(Ws1), paths(json([python-'lib.py'])), embed(true), test_repairs(1),
                       test_cmd('sed "s/n \\* /n  *  /" lib.py > x && cat x > lib.py && rm x; python3 -B -c "import lib; assert lib.thrice(2) == 6"')], Pass1, _),
    retractall(reason_live_stub(_, _, _)),
    pw_json(Out1, 'repairs.json', Log1), pw_rows(Log1, attempts, [accepted], Taken1),
    pw_sh(Ws1, 'python3 -B -c "import lib; print(lib.keep(), lib.thrice(2))"; grep -c "bugyguard:begin" lib.py', Py1),
    check('what the test command changes is no edit of the user: the repair is taken', [Pass1, Taken1, Py1],
          [true, [[@(true)]], '7 6\n1']).

%% ---- a commit after the run that wrote the file --------------------------------------

pw_commit_later :-
    section('a commit asked for once the file is there'),
    pw_place(commit_asked_later, _, Ws1, Out1), pw_repo(Ws1),
    Run1 = [out(Out1), write_dir(Ws1)],
    pw_run(double, 2, Run1, PassA1, _), pw_sh(Ws1, 'git status --short', Loose1),
    findall(P-S, ( member(_, [1, 2]),
                   pw_run(double, 2, [commit_message('add double')|Run1], P, Q), pw_git_says(Q, S, _) ), Rows1),
    pw_sh(Ws1, 'git status --short; git show --name-only --format=%s HEAD | tr "\\n" " "', Log1),
    check('a file that an earlier run wrote is committed, and the next run has nothing to commit',
          [PassA1, Loose1, Rows1, Log1],
          [true, '?? double.py', [true-committed, true-no_changes], 'add double  double.py ']),
    Util = paths(json([python-'util.py'])),
    pw_run(triple, 3, [Util, embed(true)|Run1], _, _),
    pw_run(triple, 3, [Util, embed(true), commit_message('add triple')|Run1], Pass2, Q2), pw_git_says(Q2, Status2, _),
    pw_sh(Ws1, 'git status --short', Left2),
    check('a file of the user''s that got a block earlier may hold changes of his own: not committed, and said',
          [Pass2, Status2, Left2], [false, commit_failed, ' M util.py']).

%% ---- the last files of a run ------------------------------------------------------------

%% the reason that the command line would give
pw_reason(Q, Why) :-
    pw_get(Q, error, E),
    (   \+ memberchk(E, [none, '']) -> Why = E
    ;   wp_task_why(Q, [Why0|_]) -> Why = Why0
    ;   Why = none
    ).

%% With nothing committed a run or a bundle that cannot write one of its files
%% is no pass, whichever file that is.
pw_evidence_files :-
    section('each file of the evidence, with nothing committed'),
    pw_task(double, 2, [], T1), pw_task(triple, 3, [], T2),
    findall([Kind, File, P, B, Named, Left],
            ( member(Kind-File, [one-'git.json', many-'git.json', many-'changes.patch', many-'patch.json', one-'tests.log', many-'tests.log']),
              atomic_list_concat([evidence, Kind, File], '_', Name), pw_place(Name, _, Ws, Out),
              atom_concat(File, '/d', InTheWay), pw_put(Out, InTheWay, 'in the way'),
              Opts = [out(Out), write_dir(Ws), test_cmd('touch ran.txt'), rollback_on_failure(true)],
              ( Kind == one -> pw_run(double, 2, Opts, P, Q) ; pw_bundle([T1, T2], Opts, P, Q) ),
              pw_get(Q, rolled_back, B), pw_reason(Q, Why), atom_concat(File, ' cannot be written', End), pw_says(Why, End, Named), pw_sh(Ws, 'ls', Left) ), Rows),
    Yes = @(true),
    check('it is no pass, the reason names the file, and the workspace is given back', Rows,
          [[one, 'git.json', false, Yes, yes, 'ran.txt'], [many, 'git.json', false, Yes, yes, 'ran.txt'],
           [many, 'changes.patch', false, Yes, yes, 'ran.txt'], [many, 'patch.json', false, Yes, yes, 'ran.txt'],
           [one, 'tests.log', false, Yes, yes, ''], [many, 'tests.log', false, Yes, yes, '']]).

%% A run that stops at its last files has run its test and made its patch.
pw_stopped_says :-
    section('what a run says that stops at its last files'),
    pw_mine(Mine), pw_place(stopped_says, _, Ws, Out), pw_put(Ws, 'util.py', Mine), pw_put(Out, 'evidence.json/d', 'in the way'),
    pw_run(double, 2, [out(Out), write_dir(Ws), paths(json([python-'util.py'])), embed(true), test_cmd('echo ran')], P, Q),
    pw_get(Q, test, T), pw_get(Q, test_pass, TP), pw_json(Out, 'tests.json', TJ),
    findall(S-X, ( member(J, [T, TJ]), pw_get(J, status, S), pw_get(J, exit, X) ), Tests),
    check('the test command ran and passed: no pass of the run, and no test that was skipped', [P, TP, Tests], [false, @(true), [passed-0, passed-0]]),
    pw_rows(Q, applied, [file], Stays), pw_get(Q, patch, Patch), pw_rows(Patch, files, [file], Files), pw_sh(Out, 'grep -c "^+# bugyguard:begin" changes.patch', Lines),
    check('the change that stays in the workspace is in the patch', [Stays, Files, Lines], [[['util.py']], [['util.py']], '1']).

%% ---- a file that was there already ---------------------------------------------------------

%% It is verified as the files that the run writes are.
pw_same_tested :-
    section('a test command that changes a file which was there already'),
    pw_mine(Mine), pw_task(double, 2, [], T1), pw_task(triple, 3, [], T2),
    Wrong = 'sed "s/n \\* 2/n * 3/" double.py > x; cat x > double.py; rm x',
    findall([PA, PB, E], ( member(c(Name, More, Test), [c(same_wrong, [], Wrong), c(same_gone, [], 'rm triple.py'), c(same_block, [embed(true)], Wrong)]),
                           pw_place(Name, _, Ws, Out), ( More == [] -> true ; pw_put(Ws, 'double.py', Mine) ),
                           Opts = [out(Out), write_dir(Ws)|More],
                           pw_bundle([T1, T2], Opts, PA, _), pw_bundle([T1, T2], [test_cmd(Test)|Opts], PB, Q), pw_get(Q, error, E) ), Rows1),
    Said = 'a file was changed while the tests ran, after it was verified: ',
    atom_concat(Said, 'double.py', Wrong1), atom_concat(Said, 'triple.py', Gone1),
    check('a bundle whose test makes such a file wrong, or takes it away, does not pass', Rows1,
          [[true, false, Wrong1], [true, false, Gone1], [true, false, Wrong1]]),
    pw_place(same_commit, _, Ws2, Out2), pw_repo(Ws2), Run2 = [out(Out2), write_dir(Ws2)],
    pw_run(double, 2, [commit_message('add double')|Run2], PA2, _),
    pw_run(double, 2, [commit_message(again), test_cmd('echo "# seen" >> double.py')|Run2], PB2, Q2), pw_git_says(Q2, S2, E2),
    check('a commit that is refused for the test''s change does not call it a change of the user', [PA2, PB2, S2, E2],
          [true, false, commit_failed, 'not committed: double.py was changed after the run wrote it, and the commit would hold that change']).

%% ---- the artifact directory of a bundle -------------------------------------------------------

pw_bundle_own_directory :-
    section('a bundle''s artifact directory that holds files of the user'),
    pw_task(double, 2, [], T1), pw_task(triple, 3, [], T2), Mine = '{"mine": 1}\n',
    findall([P, Text, Files], ( nth1(I, ['report.json', 'changes.patch', 'tests.log', 'counterexamples/exec-1.json', 'tasks/task-1/report.json'], File),
                                atom_concat(bundle_own_, I, Name), pw_place(Name, _, Ws, Out), pw_put(Out, File, Mine),
                                pw_bundle([T1, T2], [out(Out), write_dir(Ws), test_cmd(false)], P, _), pw_text(Out, File, Text), pw_sh(Ws, 'ls', Files) ), Rows),
    Refused = [refused, Mine, ''],
    check('it is refused, in the directory of a task too, and each file stays', Rows, [Refused, Refused, Refused, Refused, [false, Mine, '']]).

%% A disk that is full cuts the files: here none may be longer than N units of 512
%% bytes. What stands there is the tool's, and can be the only copy of a file of the user.
%% 0: each file is empty; 1: backup.json cannot be written; 4: report.json is cut.
pw_full_disk_again :-
    section('the same command again after a disk was full'),
    atomic_list_concat([a_directory_that_has_a_long_name, so_that_the_paths_of_the_run, make_its_backup_json_longer_than_one_unit, 'of_the_limit_that_is_set_for_it_here/double.py'], '_', Long),
    pw_mine(Mine), pw_times(double, 2, S), pw_prompt(double, 2, Prompt), pw_task(double, 2, [paths-json([python-Long])], T1), pw_task(triple, 3, [], T2),
    findall([Kind, Before, N, P, Kept], ( member(Kind, [one, many]), member(Before, [new, used]), member(N, [0, 1, 4]), atomic_list_concat([full, Kind, Before, N], '_', Name),
                                          pw_place(Name, D, Ws, Out), pw_put(D, 'mine.txt', Mine), pw_put(Ws, Long, Mine), Opts = [out(Out), write_dir(Ws), replace(true)],
                                          append(Opts, [targets([python]), history_file(off), cache(off)], All),
                                          ( Kind == one -> Goal = workflow_prompt_run(Prompt, [name(double), sheets(S), target_path(python, Long)|All], _) ; Goal = workflow_bundle_run(json([tasks-[T1, T2]]), All, _) ),
                                          ( Before == used -> \+ \+ call(Goal), pw_put(Ws, Long, Mine) ; true ),
                                          pw_child(D, 'catch(~q, _, true)', [Goal], File), cocolog(C),
                                          format(atom(Cmd), 'trap "" XFSZ; ulimit -f ~d; "~w" -s "~w" > /dev/null 2>&1', [N, C, File]), shell(Cmd, _, _),
                                          ( Kind == one -> pw_run(double, 2, [target_path(python, Long)|Opts], P, _) ; pw_bundle([T1, T2], Opts, P, _) ),
                                          pw_sh(Out, 'find . -name double.py -exec cmp -s {} ../mine.txt \\; -print', Copies), ( Copies == '' -> Kept = lost ; Kept = kept ) ), Rows),
    findall([Kind, Before, N, true, kept], ( member(Kind, [one, many]), member(Before, [new, used]), member(N, [0, 1, 4]) ), Right),
    check('a run and a bundle begin again in the directory, and keep the text that the one before replaced', Rows, Right).

%% The reviews of an earlier run, and what a run of the other kind left.
pw_left_over :-
    section('what an earlier run left in the artifact directory'),
    pw_task(double, 2, [], T1), pw_task(triple, 3, [], T2),
    findall(Kind-Left, ( member(Kind, [one, many]), atom_concat(left_, Kind, Name), pw_place(Name, _, Ws, Out),
                         forall(member(Test, [true, false]),
                                ( Opts = [out(Out), write_dir(Ws), test_cmd(Test)],
                                  ( Kind == one -> pw_run(double, 2, Opts, _, _) ; pw_bundle([T1, T2], Opts, _, _) ),
                                  (   Test == true
                                  ->  answer(workflow_review_run(Out, [], R), R, _),
                                      pw_put(Out, 'semantic_review.json', '{"tool":"bugyguard","kind":"semantic-review","status":"adversarially_reviewed"}\n')
                                  ;   true ) )),
                         pw_sh(Out, 'ls | grep review', Left) ), Rows1),
    check('the reviews of a run that passed are not beside the report of the next one, which did not', Rows1, [one-'', many-'']),
    pw_place(left_failures, _, Ws2, Out2),
    pw_run(double, 2, [out(Out2), write_dir(Ws2), test_cmd('echo old; false')], _, _),
    pw_bundle([T2], [out(Out2), write_dir(Ws2)], P2, _), pw_sh(Out2, 'ls -d tests.log counterexamples/* 2>/dev/null', Left2),
    pw_json(Out2, 'report.json', R2), pw_get(R2, artifacts, A2),
    ( A2 = json(Ps2) -> findall(F, ( member(_-F, Ps2), pw_path(Out2, F, File), \+ access_file(File, exist) ), Missing2) ; Missing2 = A2 ),
    check('a bundle has no failure and no log of a prompt run before it, and its report names only what is there', [P2, Left2, Missing2], [true, '', []]),
    pw_place(left_bundle, _, Ws3, Out3), pw_wrong(double, Wrong3), pw_prompt(double, 2, Prompt3),
    pw_bundle([T1], [out(Out3), write_dir(Ws3), test_cmd('echo old')], _, _),
    pw_ask(Prompt3, [out(Out3), write_dir(Ws3), name(double), sheets(Wrong3)], P3, _), pw_sh(Out3, 'ls tests.log git.json rollback.json 2>/dev/null', Left3),
    check('a prompt run that does not plan has no log, no commit and no rollback of a bundle before it', P3-Left3, false-'').

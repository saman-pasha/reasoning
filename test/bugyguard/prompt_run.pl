%% test/bugyguard/prompt_run.pl -- what a bugyguard run says and keeps: its verdict, its evidence, its cache, its records and its saved reproductions
%%
%%     cocolog -s test/bugyguard/prompt_run.pl      from this repository's root
%%
%% The function that a task names; the comparison of outcomes; the cache of
%% verified knowledge; a history file that cannot be written; a run with no
%% artifact directory; random cases; the verification of a workspace file
%% where it stands, by each writer's driver; the saved reproductions; the
%% fields of the evidence; the patch; bundles and their records; the command
%% lines. The facts are supplied sheets or a stub's answers: no call leaves
%% the machine. Everything is written below one scratch directory.

:- use_module('test/prelude.pl').
:- use_module('coding/workflow/prompt_workflow.pl').
:- use_module('coding/workflow/repo_task.pl').
:- use_module('coding/workflow/patch_apply.pl').
:- use_module('coding/workflow/patch_batch.pl').
:- use_module('coding/workflow/campaign.pl').
:- use_module('coding/workflow/review.pl').
:- use_module('coding/workflow/history.pl').
:- use_module(library(reasoning/live)).
:- use_module(library(json)).
:- use_module(library(process)).

main :-
    pr_closed_world,
    forall(member(S, [pr_signature, pr_outcomes, pr_cache_again,
                      pr_cache_refuted, pr_history, pr_no_directory,
                      pr_random, pr_in_place, pr_own_program, pr_cicilang,
                      pr_reproductions, pr_claims, pr_patch,
                      pr_bundle_again, pr_bundle_records, pr_command_line,
                      pr_asked, pr_asked_again, pr_prompts, pr_cache_kept,
                      pr_stops, pr_last_run, pr_project, pr_no_diff,
                      pr_sees_no_key, pr_reasons]),
           pr_section(S)),
    pr_no_stub,
    pr_clean,
    checks_done.

%% A goal that fails or raises ends its section: that is a failure too.
pr_section(S) :-
    (   catch(S, E, true)
    ->  (   var(E) -> true ; check(S, E, 'the whole section') )
    ;   check(S, 'a goal failed', 'the whole section')
    ).

%% ---- the run's surroundings ---------------------------------------------

%% No key of a model, no file of the user's home, and no variable that
%% changes what python3 finds.
pr_closed_world :-
    forall(member(V, ['REASON_LIVE_KEY', 'ANTHROPIC_API_KEY', 'OPENAI_API_KEY',
                      'REASON_LIVE_MODEL', 'CICILANG_BIN', 'PYTHONPATH',
                      'PYTHONSAFEPATH']),
           unsetenv(V)),
    pr_no_stub,
    pr_scratch(Root),
    nb_setval(pr_root, Root),
    forall(member(V-F, ['BUGYGUARD_HISTORY'-'history.jsonl',
                        'BUGYGUARD_REGRESSIONS'-'regressions.jsonl',
                        'BUGYGUARD_CACHE_DIR'-'cache']),
           ( atomic_list_concat([Root, '/', F], P), setenv(V, P) )).

%% The name that scratch/1 takes may be that of a directory which an older
%% run left: the next one is free.
pr_scratch(Dir) :-
    between(1, 1000, _),
    catch(scratch(Dir), _, fail), !.

pr_no_stub :- retractall(reason_live_stub(_, _, _)).

pr_stub(Key, Round, Reply) :- assertz(reason_live_stub(Key, Round, Reply)).

%% The scratch directory was made by scratch/1, whose names say so.
pr_clean :-
    nb_getval(pr_root, Root),
    (   sub_atom(Root, _, _, _, 'cocolog_test')
    ->  pr_sh(['rm -rf -- ''', Root, ''''], _, _)
    ;   true
    ).

%% pr_dir(+Name, -Dir): a new directory of a section.
pr_dir(Name, Dir) :-
    nb_getval(pr_root, Root),
    atomic_list_concat([Root, '/', Name], Dir),
    make_directory(Dir).

pr_in(Dir, Name, Path) :- atomic_list_concat([Dir, '/', Name], Path).

pr_sh(Parts, Text, Exit) :-
    atomic_list_concat(Parts, Cmd),
    shell(Cmd, Text, Exit).

%% pr_put(+Dir, +Name, +Lines): a file below Dir, its directory made.
pr_put(Dir, Name, Lines) :-
    pr_in(Dir, Name, File),
    wp_ensure_parent_dir(File),
    fixture(File, Lines).

pr_text(File, Text) :-
    (   catch(read_file_to_codes(File, Cs), _, fail) -> atom_codes(Text, Cs)
    ;   Text = 'no file'
    ).

pr_yes(Goal, YN) :- ( catch(Goal, _, fail) -> YN = yes ; YN = no ).

pr_there(Dir, Name, YN) :-
    pr_in(Dir, Name, File),
    pr_yes(exists_file(File), YN).

pr_says(Term, Needle, YN) :-
    format(atom(Text), '~w', [Term]),
    pr_yes(sub_atom(Text, _, _, _, Needle), YN).

pr_files(Dir, Files) :-
    (   catch(directory_files(Dir, Fs0), _, fail) -> true ; Fs0 = [] ),
    subtract(Fs0, ['.', '..'], Fs),
    msort(Fs, Files).

%% pr_tmp_in(+Dir, :Goal): a run whose temporary files are below Dir.
pr_tmp_in(Dir, Goal) :-
    ( getenv('TMPDIR', Before) -> true ; Before = '' ),
    setenv('TMPDIR', Dir),
    call(Goal),
    ( Before == '' -> unsetenv('TMPDIR') ; setenv('TMPDIR', Before) ).

%% ---- sheets ---------------------------------------------------------------

%% pr_sheet(+F, +Formula, +Examples, -Sheets): F(n: int) -> int by a formula.
pr_sheet(F, Formula, Examples, S) :-
    pr_function(F, Formula, Examples, J),
    format(atom(S), '{"functions":[~w]}', [J]).

pr_function(F, Formula, Examples, J) :-
    findall(E, ( member(A-V, Examples), format(atom(E), '{"args":[~w],"value":~w}', [A, V]) ), Es),
    atomic_list_concat(Es, ',', ET),
    format(atom(J), '{"name":"~w","params":[{"name":"n","type":"int","min":-1000000000,"max":1000000000}],"result":"int","computation":{"kind":"formula","value":"~w"},"examples":[~w]}', [F, Formula, ET]).

pr_double(S) :- pr_sheet(double, 'n * 2', [2-4, -3-(-6)], S).
pr_triple(S) :- pr_sheet(triple, 'n * 3', [2-6, -3-(-9)], S).

%% positive_even: facts that agree with a wrong formula, and the right ones.
pr_even(wrong, '{"functions":[{"name":"positive_even","params":[{"name":"n","type":"int","min":-1000000000,"max":1000000000}],"result":"bool","computation":{"kind":"formula","value":"n > 0"},"examples":[{"args":[2],"value":true},{"args":[-3],"value":false}]}]}').
pr_even(right, '{"functions":[{"name":"positive_even","params":[{"name":"n","type":"int","min":-1000000000,"max":1000000000}],"result":"bool","computation":{"kind":"formula","value":"(n > 0) and ((n rem 2) == 0)"},"examples":[{"args":[2],"value":true},{"args":[3],"value":false}]}]}').

pr_even_task('positive_even(n: int) -> bool: true when n is positive and even.').
pr_even_test('python3 -B -c "import positive_even as p; assert p.positive_even(2); assert not p.positive_even(3)"').

%% ---- runs and their reports ------------------------------------------------

%% pr_run(+Task, +Options, -R): R the report, `no report' where the call
%% failed, raised(Ball) where it raised. Options come before the defaults
%% of this file: method plan, the target python, no edge cases, no record,
%% no cache.
pr_run(Task, Given, R) :-
    append(Given, [method(plan), targets([python]), check_edges(false),
                   history_file(off), cache(off)], Options),
    pr_report(workflow_prompt_run(Task, Options, R0), R0, R).

pr_bundle(Tasks, Given, R) :-
    append(Given, [method(plan), targets([python]), check_edges(false),
                   history_file(off), cache(off)], Options),
    pr_report(workflow_bundle_run(json([tasks-Tasks]), Options, R0), R0, R).

pr_report(Goal, R0, R) :-
    (   catch(Goal, E, R0 = raised(E)) -> R = R0
    ;   R = 'no report'
    ).

pr_pass(R, P) :- ( R = wp_report(P0, _, _, _, _, _) -> P = P0 ; P = R ).
pr_source(R, S) :- ( R = wp_report(_, _, _, S0, _, _) -> S = S0 ; S = R ).

%% A field of the report's quality, by its path.
pr_q(R, Path, V) :-
    (   R = wp_report(_, Q, _, _, _, _) -> pr_at(Path, Q, V) ; V = R ).

pr_at([], V, V) :- !.
pr_at([K|Ks], J, V) :- !,
    (   J = json(_) -> wp_json_get(J, K, absent, V0), pr_at(Ks, V0, V)
    ;   V = absent
    ).
pr_at(K, J, V) :- pr_at([K], J, V).

pr_calls(R, N) :-
    (   R = wp_report(_, _, U, _, _, _) -> pr_at(calls, U, N) ; N = R ).

pr_json(Dir, Name, Path, V) :-
    pr_in(Dir, Name, File),
    wp_read_json_file(File, J),
    pr_at(Path, J, V).

pr_count(R, Path, N) :-
    pr_q(R, Path, L),
    ( is_list(L) -> length(L, N) ; N = L ).

%% The rows of the workspace's verification: target, pass, all cases right.
pr_verified(R, Rows) :-
    pr_q(R, workspace_verification, L),
    (   is_list(L)
    ->  findall(T-P-All, ( member(J, L), pr_at(target, J, T), pr_at(pass, J, @(P)),
                           pr_at(cases_right, J, N), pr_at(cases_total, J, M),
                           ( N == M, M > 0 -> All = all ; All = N/M ) ), Rows)
    ;   Rows = L
    ).

pr_repository(Dir, Repo) :-
    pr_in(Dir, 'repo', Repo),
    pr_sh(['mkdir -p ''', Repo, ''' && cd ''', Repo,
           ''' && git init -q . && echo a > a.txt && git add a.txt && ',
           'git -c user.name=test -c user.email=test@example.invalid -c commit.gpgsign=false commit -q -m base'],
          _, 0).

%% ---- the function that the task names --------------------------------------

pr_signature :-
    section('the program has the function that its task names'),
    pr_dir(signature, D),
    pr_double(Double), pr_triple(Triple),
    pr_run('double(n: int) -> int: twice n.', [name(double), sheets(Double)], R1),
    pr_pass(R1, P1),
    check('sheets with the named function pass', P1, true),
    pr_in(D, w2, W2), pr_in(D, o2, O2),
    pr_run('triple(n: int) -> int: three times n.',
           [name(triple), sheets(Double), out(O2), write_dir(W2)], R2),
    pr_pass(R2, P2), pr_q(R2, faults, F2), pr_says(F2, 'no function triple', S2),
    pr_there(W2, 'triple.py', T2),
    check('sheets of another function: no pass, a fault that names the asked one, no file written',
          [P2, S2, T2], [false, yes, no]),
    pr_run('double(n: float) -> int: twice n.', [name(double), sheets(Double)], R3),
    pr_pass(R3, P3), pr_q(R3, faults, F3), pr_says(F3, 'double([float])', S3),
    check('a parameter of another type: the same', [P3, S3], [false, yes]),
    % the model's answer, and the cache
    pr_in(D, c4, C4),
    pr_no_stub, pr_stub('triple(n: int)', plan, Double),
    pr_run('triple(n: int) -> int: three times n.',
           [name(triple), cache(auto), cache_dir(C4)], R4),
    pr_pass(R4, P4), pr_files(C4, Fs4),
    check('a model that answers with another function: no pass, and nothing is kept as verified',
          P4-Fs4, false-[]),
    % the answer to a test's failure
    pr_in(D, w5, W5), pr_in(D, o5, O5),
    pr_no_stub, pr_stub('TEST REPAIR REQUEST', workflow_test_repair, Triple),
    pr_run('double(n: int) -> int: twice n.',
           [name(double), sheets(Double), out(O5), write_dir(W5), test_repairs(1),
            test_cmd('python3 -B -c "import double; assert double.double(2) == 5"')], R5),
    pr_pass(R5, P5), pr_q(R5, faults, F5), pr_says(F5, 'no function double', S5),
    check('a repair that answers with another function: the fault names the asked one',
          P5-S5, false-yes),
    pr_no_stub,
    % what goes on working
    pr_run('double(n: integer) -> integer: twice n.', [name(double), sheets(Double)], R6),
    pr_pass(R6, P6), pr_q(R6, faults, F6),
    check('a type in the words of another language is no fault', P6-F6, true-absent),
    Size = '{"functions":[{"name":"size","params":[{"name":"xs","type":"list(int)"}],"result":"int","computation":{"kind":"formula","value":"len(xs)"},"examples":[{"args":[[1,2]],"value":2},{"args":[[]],"value":0}]}]}',
    pr_run('size(xs: list(int)) -> int: how many numbers xs has.', [name(size), sheets(Size)], R7),
    pr_pass(R7, P7),
    check('a list in the signature passes', P7, true),
    pr_run('Write a function that doubles a number.', [name(double), sheets(Double)], R8),
    pr_pass(R8, P8),
    check('a request that names no function passes', P8, true).

%% ---- the comparison of outcomes --------------------------------------------

pr_outcomes :-
    section('an outcome is the same only where it is'),
    pr_dir(outcomes, D),
    pr_sheet(square, 'n * n + 1', ['1000'-'1000000', '2000'-'4000000'], Off),
    pr_run('square(n: int) -> int: the square of n. square(1000) is 1000000.',
           [name(square), sheets(Off)], R1),
    pr_pass(R1, P1), pr_q(R1, faults, F1), pr_says(F1, 'square(1000)', S1),
    check('an int example that the formula misses by one: no pass, a fault that names the call',
          P1-S1, false-yes),
    pr_sheet(square, 'n * n', ['1000'-'1000000', '2000'-'4000000'], Right),
    pr_run('square(n: int) -> int: the square of n.', [name(square), sheets(Right)], R2),
    pr_pass(R2, P2),
    check('the right formula passes', P2, true),
    % a file of the workspace whose function is wrong by one from a million up
    pr_in(D, w3, W3), pr_in(D, o3, O3),
    pr_put(W3, 'big.py', ['# bugyguard:begin double', 'old', '# bugyguard:end double', '',
                          'globals().update(double=lambda n: n * 2 + 1)']),
    pr_sheet(double, 'n * 2', ['1000000'-'2000000', '3000000'-'6000000'], Big),
    pr_run('double(n: int) -> int: twice n.',
           [name(double), sheets(Big), embed(true), out(O3), write_dir(W3),
            paths(json([python-'big.py']))], R3),
    pr_pass(R3, P3), pr_verified(R3, V3),
    check('a workspace file that is wrong by one: both calls are wrong, and no pass',
          P3-V3, false-[python-false-0/2]),
    findall(YN, ( member(A-B, [value(1000001)-value(1000000),
                               value(9223372036854775807)-value(9223372036854775000),
                               value(4.0e-7)-value(0.0), value([1, 2])-value([1, 3]),
                               value(33)-value(33), raised(zero_division)-raised(zero_division),
                               value([0.5, "a"])-value([0.5, "a"]),
                               value(0.30000000000000004)-value(0.3)]),
                  pr_yes(wp_outcome_same(A, B), YN) ), YNs),
    check('a target against the reference: ints to the last one, doubles to the last digits',
          YNs, [no, no, no, no, yes, yes, yes, yes]),
    % what goes on working: a product that is rounded before the difference
    Gap = '{"functions":[{"name":"gap","params":[{"name":"x","type":"float"}],"result":"float","computation":{"kind":"formula","value":"x * x - 2.0"},"examples":[{"args":[1.4142135623730951],"value":0.0},{"args":[3.0],"value":7.0}]}]}',
    pr_run('gap(x: float) -> float: how far the square of x is from 2.',
           [name(gap), sheets(Gap), targets([cocolog, python, c])], R5),
    pr_pass(R5, P5), pr_q(R5, execution, X5),
    ( is_list(X5) -> findall(T, ( member(J5, X5), pr_at(pass, J5, @(true)), pr_at(target, J5, T) ), Ts5) ; Ts5 = X5 ),
    check('doubles whose leading digits cancel: every target has the reference\'s value',
          P5-Ts5, true-[cocolog, python, c]),
    Third = '{"functions":[{"name":"third","params":[{"name":"x","type":"float"}],"result":"float","computation":{"kind":"formula","value":"x / 3.0"},"examples":[{"args":[1.0],"value":0.333333},{"args":[0.1],"value":0.033333},{"args":[6.0],"value":2}]}]}',
    pr_run('third(x: float) -> float: a third of x.', [name(third), sheets(Third)], R6),
    pr_pass(R6, P6),
    check('float examples that are rounded to six decimals still agree', P6, true),
    Share = '{"functions":[{"name":"share","params":[{"name":"x","type":"float"}],"result":"float","computation":{"kind":"formula","value":"x / 50000000.0"},"examples":[{"args":[1.0],"value":2.0e-7},{"args":[2.0],"value":4.0e-7}]}]}',
    pr_run('share(x: float) -> float: x divided by five million.', [name(share), sheets(Share)], R7),
    pr_pass(R7, P7), pr_q(R7, faults, F7), pr_says(F7, 'share(1.0)', S7),
    check('examples below a millionth that the formula misses by a factor of ten: no pass', P7-S7, false-yes).

%% ---- a cache hit gives back what was stored ---------------------------------

pr_cache_again :-
    section('the same command twice: a cache hit gives back what was stored'),
    pr_dir(again, D), pr_in(D, cache, C),
    pr_no_stub,
    pr_stub('THE CONCEPT TO DEFINE:\nquad(n: int)', derive,
            'DEFINITION: quad(n) is twice(twice(n)).\nRANGE: n is from -100 to 100.\nFACT: quad(1) is 4.\nFACT: quad(-3) is -12.\nCONCEPT: twice\nSIGNATURE: twice(n: int) -> int\nDEFINITION: twice(n) is n * 2.\nRANGE: n is from -1000 to 1000.\nFACT: twice(1) is 2.\nFACT: twice(3) is 6.'),
    pr_stub('mark(s: string)', plan,
            '{"functions":[{"name":"mark","params":[{"name":"s","type":"string"}],"result":"string","computation":{"kind":"formula","value":"s + \\"!\\""},"examples":[{"args":["a\\"b\\\\c\\n"],"value":"a\\"b\\\\c\\n!"},{"args":[""],"value":"!"}]}]}'),
    pr_stub('Write a function that doubles', derive,
            'SIGNATURE: double(n: int) -> int\nDEFINITION: double(n) is n * 2.\nRANGE: n is from -100 to 100.\nFACT: double(1) is 2.\nFACT: double(3) is 6.'),
    % no name, no method: the defaults
    pr_in(D, w1, W1),
    pr_twice('quad(n: int) -> int: four times n. Input range: n is between -100 and 100.',
             [method(derive), probes(0), infer(false), write_dir(W1)], D, d1, C, G1),
    check('method derive, no name given: the second run asks no model, writes the same bytes and meets no conflict',
          G1, [model-true-1-0, cache-true-0-0, same]),
    pr_twice('mark(s: string) -> string: s and an exclamation mark.',
             [name(mark)], D, d2, C, G2),
    check('a sheet that holds strings is a hit', G2, [model-true-1-0, cache-true-0-0, same]),
    pr_twice('Write a function that doubles an integer.',
             [name(double), method(derive), charter(off), probes(0), infer(false)], D, d3, C, G3),
    check('a request with no signature is a hit', G3, [model-true-1-0, cache-true-0-0, same]),
    pr_no_stub.

%% Both runs as Source-Pass-Calls-Conflicts, and whether the files are equal.
pr_twice(Task, Options, D, Tag, Cache, [G1, G2, Same]) :-
    atom_concat(Tag, '-1', T1), pr_in(D, T1, O1),
    atom_concat(Tag, '-2', T2), pr_in(D, T2, O2),
    pr_run(Task, [out(O1), cache(auto), cache_dir(Cache)|Options], R1),
    pr_run(Task, [out(O2), cache(auto), cache_dir(Cache)|Options], R2),
    pr_of_run(R1, G1), pr_of_run(R2, G2),
    (   pr_files(O1, Fs), member(F, Fs), sub_atom(F, _, _, 0, '.py')
    ->  pr_in(O1, F, P1), pr_in(O2, F, P2),
        pr_text(P1, X1), pr_text(P2, X2),
        ( X1 == X2, X1 \== 'no file' -> Same = same ; Same = differ )
    ;   Same = 'no python file'
    ).

pr_of_run(R, S-P-N-C) :-
    pr_source(R, S), pr_pass(R, P), pr_calls(R, N), pr_count(R, conflicts, C).

%% ---- what an external test refuted is not verified knowledge -----------------

pr_cache_refuted :-
    section('facts that an external test refuted leave the cache'),
    pr_dir(refuted, D), pr_even_task(Task), pr_even_test(Test),
    pr_even(wrong, Wrong), pr_even(right, Right),
    pr_in(D, w1, W1), pr_in(D, c1, C1),
    Opts = [name(positive_even), write_dir(W1), replace(true), cache(auto),
            cache_dir(C1), test_cmd(Test)],
    pr_no_stub, pr_stub('positive_even(n: int)', plan, Wrong),
    pr_run(Task, Opts, R1), pr_of_run(R1, G1),
    pr_q(R1, [cache, note], N1), pr_says(N1, 'removed', S1), pr_files(C1, Fs1),
    pr_no_stub, pr_stub('positive_even(n: int)', plan, Right),
    pr_run(Task, Opts, R2), pr_of_run(R2, G2),
    pr_run(Task, Opts, R3), pr_of_run(R3, G3),
    check('wrong facts and a failing test, then a model that is right: it is asked, and its facts are kept',
          [G1, G2, G3], [model-false-1-0, model-true-1-0, cache-true-0-0]),
    check('the failing run\'s record says that the entry is gone, and it is', S1-Fs1, yes-[]),
    % a bundle has one test for all of its tasks
    pr_in(D, w4, W4), pr_in(D, c4, C4), pr_in(D, o4, O4),
    BOpts = [out(O4), write_dir(W4), replace(true), cache(auto), cache_dir(C4), test_cmd(Test)],
    Tasks = [json([prompt-Task, name-positive_even])],
    pr_no_stub, pr_stub('positive_even(n: int)', plan, Wrong),
    pr_bundle(Tasks, BOpts, B1), pr_of_bundle(B1, H1),
    pr_no_stub, pr_stub('positive_even(n: int)', plan, Right),
    pr_bundle(Tasks, BOpts, B2), pr_of_bundle(B2, H2),
    pr_bundle(Tasks, BOpts, B3), pr_of_bundle(B3, H3),
    check('the same for the test of a bundle', [H1, H2, H3], [model-false, model-true, cache-true]),
    % facts that a failing test had the model repair, and that passed it then
    pr_in(D, w6, W6), pr_in(D, c6, C6), pr_in(D, o6, O6),
    ROpts = [name(positive_even), out(O6), write_dir(W6), replace(true), cache(auto),
             cache_dir(C6), test_repairs(1), test_cmd(Test)],
    pr_no_stub, pr_stub('positive_even(n: int)', plan, Wrong),
    pr_stub('TEST REPAIR REQUEST', workflow_test_repair, Right),
    pr_run(Task, ROpts, Q1), pr_of_run(Q1, I1),
    pr_run(Task, ROpts, Q2), pr_of_run(Q2, I2),
    check('the facts that a repair made right are kept: the next run asks no model',
          [I1, I2], [model-true-2-0, cache-true-0-0]),
    % another model is another source of facts
    pr_in(D, c5, C5), COpts = [name(positive_even), cache(auto), cache_dir(C5)],
    setenv('REASON_LIVE_MODEL', 'model-one'),
    pr_run(Task, COpts, M1), pr_source(M1, MS1),
    pr_run(Task, COpts, M2), pr_source(M2, MS2),
    setenv('REASON_LIVE_MODEL', 'model-two'),
    pr_run(Task, COpts, M3), pr_source(M3, MS3),
    unsetenv('REASON_LIVE_MODEL'),
    check('another model is asked for its own facts', [MS1, MS2, MS3], [model, cache, model]),
    pr_no_stub.

pr_of_bundle(R, S-P) :-
    pr_pass(R, P), pr_q(R, tasks, Ts),
    ( is_list(Ts), Ts = [T|_] -> pr_at(source, T, S) ; S = Ts ).

%% ---- a record that cannot be written -------------------------------------------

pr_history :-
    section('a history file that cannot be written costs the record, not the run'),
    pr_dir(history, D), pr_in(D, taken, Taken), make_directory(Taken),
    pr_double(Double), wp_sheet_value(Double, supplied(DoubleJ)),
    Task = 'double(n: int) -> int: twice n.',
    pr_run(Task, [name(double), sheets(Double), history_file(Taken)], R1), pr_pass(R1, P1),
    % where no directory for it can be made, as below a home that is none
    pr_in(D, 'double.json', Sheet), fixture(Sheet, [Double]),
    pr_in(Sheet, '.local/state/bugyguard/history.jsonl', Below),
    pr_run(Task, [name(double), sheets(Double), history_file(Below)], R2), pr_pass(R2, P2),
    BTask = json([prompt-Task, name-double, sheets-DoubleJ]),
    pr_in(D, o6, O6),
    pr_bundle([BTask], [out(O6), history_file(Taken)], R6), pr_pass(R6, P6),
    check('a prompt run passes, also where the file\'s directory cannot be made, and a bundle passes',
          [P1, P2, P6], [true, true, true]),
    pr_repository(D, Repo), pr_in(D, o3, O3),
    Spec = json([id-'T-1', objective-'add double', repo-Repo, dry_run- @(false), review_gate- @(false),
                 test_cmd-'python3 -B -c "import double; assert double.double(3) == 6"',
                 targets-[python], check_edges- @(false), prompt-Task, name-double, method-plan, sheets-DoubleJ]),
    pr_report(workflow_repo_task_run(Spec, [out(O3), history_file(Taken), cache(off)], R30), R30, R3),
    pr_pass(R3, P3),
    check('a repository task passes', P3, true),
    findall(P, ( member(G, [workflow_patch_apply, workflow_patch_batch_run, workflow_campaign_run]),
                 pr_in(D, G, OG),
                 Goal =.. [G, json([]), [out(OG), history_file(Taken), cache(off)], R40],
                 pr_report(Goal, R40, R4), pr_pass(R4, P) ), Ps),
    check('a patch, a batch and a campaign with nothing to do still report', Ps, [false, false, false]),
    pr_in(D, o5, O5),
    format(atom(A5), '-s coding/workflow/bugyguard.pl -- --prompt "~w" --sheet-file ''~w'' --targets python --no-edges --no-cache --history-file ''~w'' --out ''~w'' 2>&1',
           [Task, Sheet, Taken, O5]),
    cocolog_run(A5, T5, E5),
    pr_says(T5, 'quality: pass=true', S5), pr_says(T5, Taken, N5),
    check('the command line ends with 0, says the pass and names the file', E5-S5-N5, 0-yes-yes),
    % what goes on working
    pr_in(D, 'runs/h.jsonl', H7),
    pr_run(Task, [name(double), sheets(Double), history_file(H7)], _),
    pr_run(Task, [name(double), sheets(Double), history_file(H7)], _),
    workflow_history_run([history_file(H7)], HR7),
    pr_q(HR7, entries, N7), pr_q(HR7, passed, Pd7),
    check('an ordinary history file gets one record a run', N7-Pd7, 2-2).

%% ---- a run with no artifact directory --------------------------------------------

%% A run that takes '' for a directory writes below `/' where its user may,
%% and has no report where its user may not.
pr_no_directory :-
    section('a failing run with no artifact directory'),
    pr_double(Double),
    pr_written('/counterexamples/exec-1.json', Before),
    pr_run('double(n: int) -> int: twice n.',
           [name(double), sheets(Double), test_cmd('echo no; false')], R1),
    pr_pass(R1, P1), pr_q(R1, [test, status], T1),
    pr_written('/counterexamples/exec-1.json', After),
    ( After == Before -> Root = 'nothing written' ; Root = 'written: /counterexamples/exec-1.json' ),
    check('it reports the failing test, and writes nothing at the root of the file system',
          [P1, T1, Root], [false, failed, 'nothing written']).

pr_written(File, When) :-
    ( exists_file(File) -> time_file(File, When) ; When = never ).

%% ---- random cases --------------------------------------------------------------------

pr_random :-
    section('random cases that were asked for are run or said'),
    pr_dir(random, D),
    Flip = '{"functions":[{"name":"flip","params":[{"name":"n","type":"int","max":-100},{"name":"m","type":"int","min":9223372036854775000}],"result":"int","computation":{"kind":"formula","value":"if n < 0 then m else n"},"examples":[{"args":[-100,9223372036854775000],"value":9223372036854775000},{"args":[-200,9223372036854775807],"value":9223372036854775807}]}]}',
    pr_run('flip(n: int, m: int) -> int: m, for n at most -100.',
           [name(flip), sheets(Flip), random_cases(20)], R1),
    pr_pass(R1, P1), pr_q(R1, random_cases, N1), pr_q(R1, random_cases_skipped, K1),
    check('ranges far from zero, and with one end: every case runs', [P1, N1, K1], [true, 20, 0]),
    % the helper's sheet stands first
    pr_function(half, 'n quot 2', [4-2, 5-2], HJ),
    pr_function(quarter, 'half(half(n))', [8-2, 5-1], QJ),
    format(atom(Two), '{"functions":[~w,~w]}', [HJ, QJ]),
    pr_in(D, o2, O2),
    pr_run('quarter(n: int) -> int: a quarter of n.',
           [name(quarter), sheets(Two), random_cases(10), out(O2)], R2),
    pr_q(R2, random_cases, N2), pr_q(R2, random_cases_skipped, K2),
    pr_json(O2, 'execution.json', inputs, In2),
    ( is_list(In2) -> findall(x, ( member(I2, In2), sub_atom(I2, _, _, _, '(quarter,') ), Q2) ; Q2 = [] ),
    length(Q2, NQ2),
    check('two functions: the one that the task asks for has its share (two examples, five random cases)',
          [N2, K2, NQ2], [10, 0, 7]),
    % no random text is as long as this range wants it
    findall(a, between(1, 20000, _), As), atomic_list_concat(As, LongA), atom_concat(LongA, b, LongB),
    format(atom(Long), '{"functions":[{"name":"size","params":[{"name":"s","type":"string","min":20000}],"result":"int","computation":{"kind":"formula","value":"len(s)"},"examples":[{"args":["~w"],"value":20000},{"args":["~w"],"value":20001}]}]}', [LongA, LongB]),
    pr_in(D, o3, O3),
    pr_run('size(s: string) -> int: how long s is.', [name(size), sheets(Long), random_cases(5), out(O3)], R3),
    pr_pass(R3, P3), pr_q(R3, random_cases, N3), pr_q(R3, random_cases_skipped, K3),
    pr_json(O3, 'execution.json', wrong_cases, X3), pr_says(X3, 'none of the 5 random cases', S3),
    check('five cases, and none that can be made: no pass, and the report says it', [P3, N3, K3, S3], [false, 0, 5, yes]).

%% ---- a workspace file is run where it stands ------------------------------------------

pr_in_place :-
    section('the verification runs a workspace file where it stands'),
    pr_dir(place, D), pr_double(Double),
    Task = 'double(n: int) -> int: twice n.',
    Base = [name(double), sheets(Double), embed(true)],
    % each file uses a file beside it
    pr_in(D, w1, W1),
    pr_put(W1, 'helper_mod.py', ['def seven():', '    return 7']),
    pr_put(W1, 'calc.py', ['import helper_mod', '', 'def keep():', '    return helper_mod.seven()']),
    pr_put(W1, 'config.h', ['#define LIMIT 10']),
    pr_put(W1, 'calc.c', ['#include "config.h"', '', 'int clamp(int n) { return n < LIMIT ? n : LIMIT; }']),
    pr_put(W1, 'near.pl', ['near(3).']),
    pr_put(W1, 'calc.pl', [':- use_module(''near.pl'').', 'next(X) :- near(N), X is N + 1.']),
    pr_run(Task, [targets([python, c, cocolog]), write_dir(W1), rollback_on_failure(true),
                  paths(json([python-'calc.py', c-'calc.c', cocolog-'calc.pl'])),
                  test_cmd('python3 -B -c "import calc; assert calc.double(4) == 8 and calc.keep() == 7"')|Base], R1),
    pr_pass(R1, P1), pr_verified(R1, V1), pr_files(W1, Fs1),
    check('files that use the files beside them: every case is right, and the change stays',
          P1-V1, true-[python-true-all, c-true-all, cocolog-true-all]),
    check('the verification leaves nothing in the workspace', Fs1,
          ['calc.c', 'calc.pl', 'calc.py', 'config.h', 'helper_mod.py', 'near.pl']),
    % a project: files that it names from its root, a package with a module
    % of a standard name, a main() and a feature macro of its own
    pr_in(D, w2, W2),
    pr_put(W2, 'lib/__init__.py', []),
    pr_put(W2, 'lib/types.py', ['class Shape:', '    pass']),
    pr_put(W2, 'lib/config.py', ['LIMIT = 10']),
    pr_put(W2, 'lib/calc.py',
           ['from __future__ import annotations', 'from dataclasses import dataclass',
            'from lib.config import LIMIT', 'from . import config as near', 'from .types import Shape', '',
            '@dataclass', 'class Box:', '    n: int = LIMIT', '    shape: Shape | None = None']),
    pr_put(W2, 'lib/near.h', ['#define LIMIT 10']),
    pr_put(W2, 'shared/far.h', ['#define FAR_LIMIT 20']),
    pr_put(W2, 'lib/calc.c',
           ['#define _GNU_SOURCE', '#include "near.h"', '#include "shared/far.h"',
            '#include <stdio.h>', '#include <stdlib.h>', '#include <string.h>', '',
            'char *twin(const char *s)', '{', '    char *t;',
            '    return asprintf(&t, "%s%s", s, s) < 0 ? NULL : t;', '}', '',
            'int main(void)', '{', '    puts(strdup("the program itself"));',
            '    return LIMIT + FAR_LIMIT;', '}']),
    pr_run(Task, [targets([python, c]), write_dir(W2),
                  paths(json([python-'lib/calc.py', c-'lib/calc.c'])),
                  test_cmd('python3 -B -c "import lib.calc as c; assert c.double(4) == 8 and c.Box().n == 10"')|Base], R2),
    pr_pass(R2, P2), pr_verified(R2, V2),
    check('files of a package and of a C program, with what they name from the workspace\'s root',
          P2-V2, true-[python-true-all, c-true-all]),
    % a file that cannot run
    pr_in(D, w5, W5), pr_put(W5, 'calc.py', ['import no_such_module_of_this_test']),
    pr_run(Task, [targets([python]), write_dir(W5), paths(json([python-'calc.py']))|Base], R5),
    pr_pass(R5, P5), pr_q(R5, workspace_verification, V5), pr_says(V5, 'no_such_module_of_this_test', S5),
    check('a file that cannot run: no pass, and its row says why', P5-S5, false-yes),
    % a module that PYTHONPATH gives, to the test command and to the file
    pr_put(D, 'elsewhere/own_tools.py', ['STEP = 2']), pr_in(D, elsewhere, Elsewhere),
    pr_in(D, w7, W7), pr_put(W7, 'calc.py', ['import own_tools']),
    setenv('PYTHONPATH', Elsewhere),
    pr_run(Task, [targets([python]), write_dir(W7), paths(json([python-'calc.py'])),
                  test_cmd('python3 -B -c "import calc; assert calc.double(4) == 8"')|Base], R7),
    unsetenv('PYTHONPATH'),
    pr_pass(R7, P7), pr_q(R7, test_pass, T7), pr_verified(R7, V7),
    check('a file that needs a module from PYTHONPATH', [P7, T7, V7], [true, @(true), [python-true-all]]),
    % names that a driver has too, and the name of a standard module
    pr_in(D, w3, W3),
    pr_run(Task, [targets([python, c, cocolog]), write_dir(W3),
                  paths(json([python-'src/driver.py', c-'src/driver.c', cocolog-'src/driver.pl']))|Base], R3),
    pr_pass(R3, P3), pr_verified(R3, V3),
    check('files that are named driver', P3-V3, true-[python-true-all, c-true-all, cocolog-true-all]),
    pr_in(D, w4, W4), pr_sheet(types, 'n + 1', [1-2, 5-6], Types),
    pr_run('types(n: int) -> int: one more than n.', [name(types), sheets(Types), write_dir(W4)], R4),
    pr_pass(R4, P4), pr_verified(R4, V4),
    check('a file that is named as a module of the standard library', P4-V4, true-[python-true-all]),
    pr_in(D, 'tmp dir', Tmp6), make_directory(Tmp6), pr_in(D, w6, W6),
    pr_tmp_in(Tmp6, pr_run(Task, [targets([python, c, cocolog]), write_dir(W6)|Base], R6)),
    pr_pass(R6, P6), pr_verified(R6, V6), pr_files(Tmp6, Left6),
    check('a temporary directory whose path holds a space: every file is run, and nothing stays there',
          [P6, V6, Left6], [true, [python-true-all, c-true-all, cocolog-true-all], []]).

%% ---- the user's own program is not run --------------------------------------------------

pr_own_program :-
    section('the verification runs its cases, and no program of the user'),
    pr_dir(own, D), pr_double(Double), pr_in(D, w1, W1), pr_in(D, 'main_ran', Ran1),
    Task = 'double(n: int) -> int: twice n.',
    format(atom(Main), 'main :- write_file_from_codes(''~w'', "x").', [Ran1]),
    pr_put(W1, 'tool.pl', [Main]),
    pr_put(W1, 'script.pl', [':- initialization(main, main).', Main]),
    findall(P-V, ( member(F, ['tool.pl', 'script.pl']),
                   pr_run(Task, [name(double), sheets(Double), targets([cocolog]), embed(true),
                                 write_dir(W1), paths(json([cocolog-F]))], R),
                   pr_pass(R, P), pr_verified(R, V) ), PVs),
    pr_yes(exists_file(Ran1), Main1),
    check('an embed in a Cocolog program that has a main/0', PVs,
          [true-[cocolog-true-all], true-[cocolog-true-all]]),
    check('its main/0 did not run', Main1, no),
    pr_in(D, w2, W2), pr_in(D, 'script_ran', Ran2),
    format(atom(Deploy), 'open("~w", "a").write("x")', [Ran2]),
    pr_put(W2, 'deploy.py', [Deploy]),
    pr_run(Task, [name(deploy), sheets(Double), write_dir(W2)], R2),
    pr_pass(R2, P2), pr_count(R2, conflicts, C2), pr_q(R2, written, Wr2),
    pr_yes(exists_file(Ran2), Script2),
    check('a file that the run reports as a conflict is not run, and not said to be written',
          [P2, C2, Wr2, Script2], [false, 1, [], no]).

%% ---- the target cicilang -----------------------------------------------------------------

pr_cicilang :-
    section('the target cicilang with a workspace'),
    (   pr_sh(['command -v clang'], _, 0)
    ->  pr_cicilang_runs
    ;   format("     (skipped: cicilang -- no clang that stands in for its compiler)~n", [])
    ).

%% clang takes the command line of bin/cicilang, so a script that hands it
%% on stands for a built checkout. It leaves out -I DIR: that names the C
%% library of a checkout that the machine may have.
pr_cicilang_runs :-
    pr_dir(cicilang, D), pr_double(Double),
    Task = 'double(n: int) -> int: twice n.',
    pr_in(D, 'cicilang', Bin),
    fixture(Bin, ['#!/bin/sh', 'n=$#', 'while [ $n -gt 0 ]; do',
                  '  a=$1; shift; n=$((n - 1))',
                  '  if [ "$a" = -I ]; then shift; n=$((n - 1)); else set -- "$@" "$a"; fi',
                  'done', 'exec clang "$@"']),
    pr_sh(['chmod +x ''', Bin, ''''], _, _),
    setenv('CICILANG_BIN', Bin),
    pr_in(D, tmp, Tmp), make_directory(Tmp), pr_in(D, w1, W1),
    pr_tmp_in(Tmp, pr_run(Task, [name(double), sheets(Double), targets([cicilang]), write_dir(W1)], R1)),
    pr_pass(R1, P1), pr_verified(R1, V1), pr_files(Tmp, Left1),
    check('its workspace file is run on every case', P1-V1, true-[cicilang-true-all]),
    check('and no temporary directory stays', Left1, []),
    pr_in(D, w2, W2), pr_put(W2, 'util.c', ['int keep(void) { return 7; }']),
    pr_run(Task, [name(double), sheets(Double), targets([cicilang]), embed(true), write_dir(W2),
                  paths(json([cicilang-'util.c']))], R2),
    pr_pass(R2, P2), pr_verified(R2, V2),
    pr_in(W2, 'util.c', U2), pr_text(U2, X2), pr_says(X2, 'int keep(void)', K2),
    check('an embed has a report, and keeps the file\'s other code',
          [P2, V2, K2], [true, [cicilang-true-all], yes]),
    pr_in(D, w3, W3),
    pr_run(Task, [name(double), sheets(Double), targets([c, cicilang]), write_dir(W3)], R3),
    pr_pass(R3, P3), pr_verified(R3, V3), pr_files(W3, Fs3), length(Fs3, N3),
    check('beside the target c: two files, both right', [P3, V3, N3],
          [true, [c-true-all, cicilang-true-all], 2]),
    % a repository task: one row for each target that was asked for
    pr_repository(D, Repo4), pr_in(D, o4, O4), wp_sheet_value(Double, supplied(DoubleJ)),
    Spec4 = json([id-'T-1', objective-'add double', repo-Repo4, dry_run- @(false), review_gate- @(false),
                  test_cmd-'python3 -B -c "import double; assert double.double(3) == 6"',
                  targets-[python, cicilang], check_edges- @(false), prompt-Task, name-double, method-plan, sheets-DoubleJ]),
    pr_tmp_in(Tmp, pr_report(workflow_repo_task_run(Spec4, [out(O4), history_file(off), cache(off)], R40), R40, R4)),
    pr_pass(R4, P4), pr_json(O4, 'tasks/task-1/workspace_verification.json', targets, Ts4),
    ( is_list(Ts4) -> findall(T-P, ( member(J, Ts4), pr_at(target, J, T), pr_at(pass, J, @(P)) ), V4) ; V4 = Ts4 ),
    pr_files(Tmp, Left4),
    check('a repository task for python and cicilang: both files are run, and no temporary directory stays',
          [P4, V4, Left4], [true, [python-true, cicilang-true], []]),
    unsetenv('CICILANG_BIN').

%% ---- the saved reproductions ---------------------------------------------------------------

pr_reproductions :-
    section('the saved reproductions show the failure, and its end'),
    pr_dir(repro, D), pr_in(D, w1, W1), pr_in(D, o1, O1),
    % a function whose name and values Python writes in another way, in a
    % file that needs its neighbour, in a workspace given by a relative path
    pr_put(W1, 'config.py', ['STEP = 2']),
    pr_put(W1, 'parity.py', ['import config', '', '# bugyguard:begin match', 'old', '# bugyguard:end match', '',
                             'globals().update(match_=lambda n: n % config.STEP == 1)']),
    Match = '{"functions":[{"name":"match","params":[{"name":"n","type":"int","min":0,"max":1000}],"result":"bool","computation":{"kind":"formula","value":"(n rem 2) == 0"},"examples":[{"args":[2],"value":true},{"args":[5],"value":false}]}]}',
    pr_relative(W1, Rel1),
    pr_run('match(n: int) -> bool: true when n is even.',
           [name(match), sheets(Match), embed(true), out(O1), write_dir(Rel1),
            paths(json([python-'parity.py']))], R1),
    pr_pass(R1, P1),
    pr_json(O1, 'counterexample_analysis.json', executable_regressions, X1),
    check('a wrong Python file of the workspace: its calls are saved with a script', P1-X1,
          false-['counterexamples/regressions.json', 'counterexamples/python-regressions.py']),
    pr_in(O1, 'counterexamples/python-regressions.py', S1),
    pr_sh(['cd / && python3 ''', S1, ''' 2>&1'], T1, E1),
    pr_says(T1, 'FAIL match_ [2] want {''kind'': ''value'', ''value'': True} got', F1),
    check('the script, started elsewhere, shows the wrong outcome and ends with 1', E1-F1, 1-yes),
    pr_in(W1, 'parity.py', File1), pr_text(File1, Text1),
    atomic_list_concat(Around1, 'STEP == 1', Text1), atomic_list_concat(Around1, 'STEP == 0', Right1),
    atom_codes(Right1, RightCs1), write_file_from_codes(File1, RightCs1),
    pr_sh(['cd / && python3 ''', S1, ''' 2>&1'], T2, E2),
    pr_says(T2, 'FAIL', F2),
    check('once the file is right it ends with 0', E2-F2, 0-no),
    % the test command
    pr_double(Double), Task = 'double(n: int) -> int: twice n.',
    pr_in(D, o3, O3),
    pr_run(Task, [name(double), sheets(Double), out(O3),
                  test_cmd('python3 -B -c "import double; assert double.double(3) == 7"')], _),
    pr_in(O3, 'counterexamples/reproduce-test.sh', S3),
    pr_sh(['cd / && ''', S3, ''' 2>&1'], T3, E3), pr_says(T3, 'AssertionError', A3),
    check('a failing test with no workspace: the saved script fails for the same reason', E3-A3, 1-yes),
    pr_in(D, w4, W4), pr_in(D, o4, O4),
    pr_run(Task, [name(double), sheets(Double), out(O4), write_dir(W4),
                  test_cmd('test -f never; test -f marker')], R4),
    pr_pass(R4, P4), pr_put(W4, 'marker', []),
    pr_in(O4, 'counterexamples/reproduce-test.sh', S4),
    pr_sh(['cd / && ''', S4, ''' 2>&1'], _, E4),
    check('it ends as the command does: with 0 once the workspace is right', P4-E4, false-0).

%% A path from the working directory to an absolute one.
pr_relative(Path, Rel) :-
    working_directory(Cwd, Cwd),
    atomic_list_concat(Parts0, '/', Cwd),
    findall('..', ( member(P, Parts0), P \== '' ), Ups),
    atomic_list_concat(Ups, '/', Up),
    atom_concat(Up, Path, Rel).

%% ---- the evidence -----------------------------------------------------------------------------

pr_claims :-
    section('the evidence says who gave the facts and what ran'),
    pr_dir(claims, D), pr_double(Double),
    Task = 'double(n: int) -> int: twice n.',
    pr_in(D, o1, O1), pr_in(D, o2, O2), pr_in(D, o3, O3),
    pr_run(Task, [name(double), sheets(Double), out(O1)], _),
    pr_run(Task, [name(double), sheets(Double), check_edges(true), out(O2)], _),
    pr_run(Task, [name(double), sheets('{"functions":[]}'), out(O3)], _),
    pr_json(O1, 'proof.json', edge_check, G1), pr_json(O2, 'proof.json', edge_check, G2),
    check('the edge check: not run where it was switched off', G1-G2, not_run-done_in_knowledge_stage),
    pr_json(O1, 'evidence.json', provenance, V1),
    pr_json(O1, 'evidence.json', facts, Fs1),
    ( is_list(Fs1) -> findall(P, ( member(J, Fs1), pr_at(provenance, J, P) ), Ps0) ; Ps0 = [] ),
    sort(Ps0, Ps1),
    pr_json(O3, 'evidence.json', provenance, V3),
    check('supplied sheets are the caller\'s facts, where they do not plan too', [V1, Ps1, V3],
          [caller, [caller], caller]),
    pr_report(workflow_review_run(O1, [], RV0), RV0, RV), pr_pass(RV, Accepted),
    check('and the review accepts the run', Accepted, true),
    % a repair after a failing test
    pr_even_task(EvenTask), pr_even_test(Test), pr_even(wrong, Wrong), pr_even(right, Right),
    pr_no_stub,
    pr_stub('Write a function that tells', workflow_charter,
            '{"name":"positive_even","params":[{"name":"n","type":"int"}],"result":"bool","description":"true when n is positive and even."}'),
    pr_stub('TEST REPAIR REQUEST', workflow_test_repair, Right),
    pr_stub('positive_even(n: int)', plan, Wrong),
    pr_in(D, w4, W4), pr_in(D, o4, O4),
    pr_run('Write a function that tells whether an integer is positive and even.',
           [name(positive_even), out(O4), write_dir(W4), test_repairs(1), test_cmd(Test)], R4),
    pr_pass(R4, P4), pr_source(R4, S4),
    pr_json(O4, 'charter.json', mode, M4), pr_json(O4, 'evidence.json', provenance, V4),
    check('a model\'s facts that a failing test had repaired: the source and the charter stay',
          [P4, S4, M4, V4], [true, model, extracted, model]),
    pr_in(D, w5, W5), pr_in(D, o5, O5),
    pr_run(EvenTask, [name(positive_even), sheets(Wrong), out(O5), write_dir(W5),
                      test_repairs(1), test_cmd(Test)], R5),
    pr_pass(R5, P5), pr_source(R5, S5), pr_json(O5, 'evidence.json', provenance, V5),
    check('a caller\'s facts that the model repaired are the model\'s', [P5, S5, V5],
          [true, supplied, model]),
    pr_no_stub.

%% ---- the patch ----------------------------------------------------------------------------------

pr_patch :-
    section('the patch of a run applies'),
    pr_dir(patch, D), pr_double(Double),
    Task = 'double(n: int) -> int: twice n.',
    pr_in(D, w1, W1), pr_in(D, o1, O1),
    pr_run(Task, [name(double), sheets(Double), out(O1), write_dir(W1),
                  paths(json([python-'my dir/double.py']))], _),
    pr_applies('git -c core.autocrlf=false apply', D, g1, O1, W1, 'my dir/double.py', A1),
    check('a path that holds a space: by git apply', A1, 0-same),
    (   pr_sh(['command -v patch'], _, 0)
    ->  pr_applies('patch -p1 -t <', D, p1, O1, W1, 'my dir/double.py', B1),
        check('and by patch -p1', B1, 0-same)
    ;   format("     (skipped: patch -p1 -- no patch on the path)~n", [])
    ),
    pr_in(D, w2, W2), pr_in(D, o2, O2), pr_in(D, g2, G2),
    make_directory(W2), make_directory(G2),
    forall(member(Dir, [W2, G2]),
           ( pr_in(Dir, 'double.py', Old), write_file_from_codes(Old, [0'#, 0'a, 0, 0'b, 10, 0'x, 10]) )),
    pr_run(Task, [name(double), sheets(Double), replace(true), out(O2), write_dir(W2)], R2),
    pr_pass(R2, P2),
    pr_applies('git -c core.autocrlf=false apply', D, g2, O2, W2, 'double.py', A2),
    pr_in(O2, 'changes.patch', F2), sha_file(sha256, F2, H2),
    pr_json(O2, 'patch.json', sha256, HJ2), pr_yes(( atom_string(HA2, H2), HA2 == HJ2 ), Sha2),
    check('an old file that holds a NUL byte has a patch too, of the digest that the record says',
          [P2, A2, Sha2], [true, 0-same, yes]),
    pr_report(workflow_review_run(O2, [], RV0), RV0, RV), pr_pass(RV, Accepted),
    check('and the review accepts that run', Accepted, true),
    pr_in(D, w3, W3), pr_in(D, o3, O3),
    pr_run(Task, [name(double), sheets(Double), out(O3), write_dir(W3), rollback_on_failure(true),
                  test_cmd('printf "\\0mine = 1" >> double.py; false')], R3),
    pr_q(R3, rolled_back, B3), pr_there(W3, 'double.py', F3),
    pr_sh(['grep -ac "mine = 1" ''', O3, '/backup/double.py.changed-1'''], K3, _),
    check('a line that somebody adds after a NUL byte while the test runs: the rollback keeps that text beside the snapshots',
          [B3, F3, K3], [@(true), no, '1']).

%% pr_applies(+Command, +D, +Name, +Out, +Ws, +File, -Got): Out's patch put
%% on the directory D/Name: the exit status, and whether File is then Ws's.
pr_applies(Command, D, Name, Out, Ws, File, E-Same) :-
    pr_in(D, Name, Dir),
    ( exists_directory(Dir) -> true ; make_directory(Dir) ),
    pr_sh(['cd ''', Dir, ''' && ', Command, ' ''', Out, '/changes.patch'' >/dev/null 2>&1'], _, E),
    pr_sh(['cmp -s ''', Dir, '/', File, ''' ''', Ws, '/', File, ''''], _, C),
    ( C =:= 0 -> Same = same ; Same = differ ).

%% ---- bundles ---------------------------------------------------------------------------------------

pr_task(triple, json([prompt-'triple(n: int) -> int: three times n.', name-triple, sheets-J])) :-
    pr_triple(S), wp_sheet_value(S, supplied(J)).
pr_task(double, json([prompt-'double(n: int) -> int: twice n.', name-double, sheets-J])) :-
    pr_double(S), wp_sheet_value(S, supplied(J)).
pr_task(wrong, json([prompt-'double(n: int) -> int: twice n.', name-double, sheets-J])) :-
    pr_sheet(double, 'n * 2', [2-4, -3-(-7)], S), wp_sheet_value(S, supplied(J)).

pr_bundle_again :-
    section('a bundle run again with the same artifact directory'),
    pr_dir(bundle, D), pr_in(D, o1, O1), pr_in(D, w1, W1),
    pr_task(triple, Triple), pr_task(double, Double), pr_task(wrong, Wrong),
    Opts = [out(O1), write_dir(W1), embed(true), rollback_on_failure(true)],
    pr_bundle([Triple, Double], Opts, R1), pr_pass(R1, P1),
    pr_in(W1, 'double.py', File), pr_text(File, Text0),
    atom_concat(Text0, '\ndef my_work():\n    return 3\n', Text1), atom_codes(Text1, Cs1),
    write_file_from_codes(File, Cs1),
    pr_sheet(triple, 'n + n * 2', [2-6, -3-(-9)], Other), wp_sheet_value(Other, supplied(OtherJ)),
    Triple = json([TP, TN|_]),
    pr_bundle([json([TP, TN, sheets-OtherJ]), Wrong], Opts, R2), pr_pass(R2, P2),
    pr_text(File, Text2), pr_says(Text2, 'def my_work', Mine2),
    pr_json(O1, 'rollback.json', rows, Rows2),
    ( is_list(Rows2) -> findall(F, ( member(J, Rows2), pr_at(file, J, F) ), Fs2) ; Fs2 = Rows2 ),
    check('its second task does not plan: the rollback is of this run\'s files, the user\'s work stays',
          [P1, P2, Mine2, Fs2], [true, false, yes, ['triple.py']]),
    pr_in(D, o3, O3), pr_in(D, w3, W3),
    pr_bundle([Triple, Wrong], [out(O3), write_dir(W3), rollback_on_failure(true)], R3),
    pr_q(R3, rolled_back, B3), pr_files(W3, Fs3),
    check('in a new workspace the same failure takes the first task\'s file away', B3-Fs3, @(true)-[]).

pr_bundle_records :-
    section('the records of a bundle'),
    pr_dir(records, D), pr_in(D, o1, O1),
    pr_task(triple, Triple), pr_task(double, Double), pr_task(wrong, Wrong),
    pr_bundle([Triple, Wrong], [out(O1)], R1),
    pr_q(R1, tasks_completed, C1), pr_q(R1, task_count, N1),
    pr_q(R1, error, E1), pr_says(E1, 'task 2', T1), pr_says(E1, 'double(-3)', W1),
    check('the second task fails: one task is completed, and the error says which failed and why',
          [C1, N1, T1, W1], [1, 2, yes, yes]),
    findall(V, ( member(K, [configured, independent, status]), pr_json(O1, 'tests.json', K, V) ), Vs1),
    check('with no test command, tests.json says so', Vs1, [@(false), @(false), not_configured]),
    pr_in(D, o2, O2),
    pr_bundle([Triple, Double], [out(O2)], R2),
    pr_pass(R2, P2), pr_q(R2, tasks_completed, C2), pr_q(R2, error, E2),
    check('two good tasks: two are completed, and there is no error', [P2, C2, E2], [true, 2, '']),
    % the targets of a task
    pr_in(D, o3, O3), pr_in(D, w3, W3),
    Double = json(DoublePairs),
    pr_bundle([json([targets-[python, rust]|DoublePairs])], [out(O3), write_dir(W3)], R3),
    pr_pass(R3, P3), pr_q(R3, error, E3), pr_says(E3, 'rust', S3), pr_files(W3, Fs3),
    check('a task that names an unknown target fails with its name, and writes nothing',
          [P3, S3, Fs3], [false, yes, []]),
    findall(P-S, ( member(Ts, [[rust], 'python,rust', [python]]),
                   format(atom(DirC), 'campaign-~w', [Ts]), pr_in(D, DirC, OC),
                   pr_report(workflow_campaign_run(json([tasks-[json([kind-prompt, targets-Ts|DoublePairs])]]),
                                                   [out(OC), history_file(off)], RC0), RC0, RC),
                   pr_pass(RC, P), pr_q(RC, error, ErC), pr_says(ErC, 'rust', S) ), Cs3),
    check('the same in a campaign, whose task with known targets passes', Cs3,
          [false-yes, false-yes, true-no]),
    % the model's calls in the history: a bundle, then a repository task
    pr_double(DoubleS), pr_triple(TripleS),
    pr_no_stub, pr_stub('double(n: int)', plan, DoubleS), pr_stub('triple(n: int)', plan, TripleS),
    pr_in(D, 'h4.jsonl', H4), pr_in(D, o4, O4),
    pr_bundle([json([prompt-'double(n: int) -> int: twice n.', name-double]),
               json([prompt-'triple(n: int) -> int: three times n.', name-triple])],
              [out(O4), history_file(H4)], R4),
    pr_calls(R4, K4),
    workflow_history_run([history_file(H4)], HR4), pr_q(HR4, [metrics, calls], M4),
    check('a bundle\'s two model calls are two in the history', K4-M4, 2-2),
    pr_repository(D, Repo), pr_in(D, 'h5.jsonl', H5), pr_in(D, o5, O5),
    Spec = json([id-'T-1', objective-'add double', repo-Repo, dry_run- @(false), review_gate- @(false),
                 test_cmd-'python3 -B -c "import double; assert double.double(3) == 6"',
                 targets-[python], check_edges- @(false), prompt-'double(n: int) -> int: twice n.',
                 name-double, method-plan]),
    pr_report(workflow_repo_task_run(Spec, [out(O5), history_file(H5), cache(off)], R50), R50, R5),
    pr_calls(R5, K5),
    workflow_history_run([history_file(H5)], HR5), pr_q(HR5, [metrics, calls], M5),
    check('a repository task\'s one call is one in the history', K5-M5, 1-1),
    pr_no_stub,
    % no artifact directory given: each bundle makes its own
    findall(Out, ( member(_, [1, 2]),
                   pr_report(workflow_bundle_run(json([]), [history_file(off)], R60), R60, R6),
                   R6 = wp_report(_, _, _, _, _, Out) ), Outs),
    sort(Outs, Distinct), length(Distinct, N6),
    forall(( member(Dir, Distinct), sub_atom(Dir, 0, _, _, '/tmp/bugyguard-bundle-') ),
           pr_sh(['rm -rf -- ''', Dir, ''''], _, _)),
    check('two bundles with no directory given have two', N6, 2).

%% ---- the command lines -------------------------------------------------------------------------------

pr_command_line :-
    section('the command lines'),
    pr_dir(cli, D), pr_double(Double),
    pr_in(D, 'double.json', Sheet), fixture(Sheet, [Double]),
    pr_task(double, DoubleTask), json_codes(json([tasks-[DoubleTask]]), BCs),
    pr_in(D, 'bundle.json', Bundle), write_file_from_codes(Bundle, BCs),
    format(atom(One), '--prompt "double(n: int) -> int: twice n." --sheet-file ''~w'' --no-edges --no-cache --no-history', [Sheet]),
    format(atom(Many), '--file ''~w'' --method plan --no-edges --no-cache --no-history', [Bundle]),
    % the default directory: each name of the next minute is taken
    pr_shadow(D, Tree),
    findall(Tool-New,
            ( member(Tool-Args, ['bugyguard.pl'-One, 'run_prompt.pl'-One, 'bugyguard_tasks.pl'-Many]),
              pr_default_run(Tree, Tool, Args, New) ), News),
    check('no directory given: a run takes one that no other run has', News,
          ['bugyguard.pl'-new, 'run_prompt.pl'-new, 'bugyguard_tasks.pl'-new]),
    % the targets
    findall(E-S, ( member(Tool-Args, ['bugyguard.pl'-One, 'run_prompt.pl'-One, 'bugyguard_tasks.pl'-Many]),
                   pr_in(D, 'refused', Refused),
                   format(atom(A1), '-s coding/workflow/~w -- ~w --out ''~w'' --targets python,rust 2>&1', [Tool, Args, Refused]),
                   cocolog_run(A1, T1, E), pr_says(T1, 'usage error: --targets', S) ), Refusals),
    check('a target that is none is a usage error', Refusals, [1-yes, 1-yes, 1-yes]),
    pr_in(D, 'spaced', Spaced),
    format(atom(A2), '-s coding/workflow/bugyguard.pl -- ~w --out ''~w'' --targets "python, c" 2>&1', [One, Spaced]),
    cocolog_run(A2, _, E2), pr_there(Spaced, 'double.py', Py2), pr_there(Spaced, 'double.c', C2),
    check('a list with a space in it names both targets', [E2, Py2, C2], [0, yes, yes]),
    pr_in(D, 'seed', Seed),
    format(atom(A3), '-s coding/workflow/bugyguard.pl -- ~w --out ''~w'' --targets python --random-cases 3 --random-seed -5 2>&1', [One, Seed]),
    cocolog_run(A3, _, E3), pr_json(Seed, 'report.json', [quality, random_cases], N3),
    check('a seed is any integer', E3-N3, 0-3),
    % a program that loads the tool has its own main/0 run only when the
    % tool's fails, so an empty prompt fails and is no usage error
    cocolog_run('-s coding/workflow/bugyguard.pl -- --prompt '''' 2>/dev/null', T4, E4),
    check('an empty prompt fails with exit status 1 and no report', E4-T4, 1-'').

%% A tree in which the tools find their files, and whose runs/ is its own:
%% the default directory of a run is below the working directory.
pr_shadow(D, Tree) :-
    pr_in(D, tree, Tree), root(Root),
    pr_sh(['mkdir -p ''', Tree, '/coding/workflow/runs'' && cd ''', Root, '/coding'' && ',
           'for e in *; do [ "$e" = workflow ] || ln -s "$PWD/$e" ''', Tree, '/coding/''; done; ',
           'cd workflow && for e in *; do [ "$e" = runs ] || ln -s "$PWD/$e" ''', Tree, '/coding/workflow/''; done'],
          _, 0).

pr_default_run(Tree, Tool, Args, New) :-
    get_time(Now), T0 is round(Now),
    pr_in(Tree, 'coding/workflow/runs', Runs),
    format(atom(Take), 'cd ''~w'' && i=-1; while [ $i -lt 60 ]; do for k in prompt bundle; do mkdir -p $k-$((~d + i)) && : > $k-$((~d + i))/taken; done; i=$((i + 1)); done', [Runs, T0, T0]),
    shell(Take, _, _),
    cocolog(C),
    format(atom(Cmd), 'cd ''~w'' && ''~w'' -s coding/workflow/~w -- ~w --targets python 2>&1', [Tree, C, Tool, Args]),
    shell(Cmd, Text, Exit),
    atomic_list_concat(Lines, '\n', Text),
    (   Exit =:= 0, member(L, Lines), atom_concat('artifacts: ', Out, L)
    ->  pr_in(Tree, Out, Dir),
        pr_there(Dir, 'taken', Taken), pr_there(Dir, 'report.json', Report),
        ( Taken-Report == no-yes -> New = new ; New = Out )
    ;   New = Exit-Text
    ).

%% ---- what was asked for ran -----------------------------------------------------------------------

%% The report's pass, or `refused' for a run that was not begun.
pr_verdict(R, V) :- ( R = raised(wp_bad_paths(_)) -> V = refused ; pr_pass(R, V) ).

pr_asked :-
    section('a run passes only where all that was asked for ran'),
    pr_dir(asked, D), pr_double(Double),
    Task = 'double(n: int) -> int: twice n.', Base = [name(double), sheets(Double)],
    findall(V, ( member(Ts, [[], [python, rust], python]),
                 pr_run(Task, [targets(Ts)|Base], R), pr_verdict(R, V) ), Vs1),
    check('no target, one that is none, and a name in the place of the list: refused', Vs1, [refused, refused, refused]),
    pr_run(Task, [targets([python, python])|Base], R2), pr_pass(R2, P2), pr_count(R2, execution, N2),
    check('a target that is named twice is run once', P2-N2, true-1),
    findall(V, ( member(C, ['50', -5, 2.5]),
                 pr_run(Task, [random_cases(C)|Base], R), pr_verdict(R, V) ), Vs3),
    check('a number of random cases that is none: refused', Vs3, [refused, refused, refused]),
    findall(S-T, ( member(Cmd, ['  ', true]),
                   pr_run(Task, [test_cmd(Cmd)|Base], R),
                   pr_q(R, external_test_status, S), pr_q(R, test_pass, T) ), Vs4),
    check('a test command of blanks is no test that passed', Vs4, [not_configured- @(false), passed- @(true)]),
    findall([P, T, W], ( member(N-Cmd, [w1-'python3 -m compileall -q --invalidation-mode unchecked-hash double.py; sed "s/n \\* 2/n * 3/" double.py > x && mv x double.py',
                                        w2-'rm double.py', w3-'echo "# seen" >> double.py']),
                         pr_in(D, N, Ws),
                         pr_run(Task, [write_dir(Ws), test_cmd(Cmd)|Base], R),
                         pr_pass(R, P), pr_q(R, test_pass, T), pr_verified(R, W) ), Vs5),
    check('a test command that makes the file wrong or takes it away: no pass; one that adds a comment: a pass',
          Vs5, [[false, @(true), [python-false-0/2]], [false, @(true), [python-false-0/2]],
                [true, @(true), [python-true-all]]]),
    % what a report says of a workspace that there is none of
    pr_in(D, o6, O6), pr_in(D, w6, W6),
    pr_run(Task, [out(O6)|Base], R6), pr_q(R6, workspace_status, S6),
    pr_json(O6, 'workspace_verification.json', status, F6),
    pr_run(Task, [out(O6), write_dir(W6)|Base], R7), pr_q(R7, workspace_status, S7),
    check('the verification of a workspace: not configured where there is none, passed where it ran',
          [S6, F6, S7], [not_configured, not_configured, passed]).

%% The function's name is asked for in each round, and not after the last.
pr_asked_again :-
    section('a model that answers with another function is asked again'),
    pr_double(Double), pr_triple(Triple),
    pr_no_stub, pr_stub('double(n: int)', plan, Triple), pr_stub('no function double', plan_repair, Double),
    pr_run('double(n: int) -> int: twice n.', [name(double), repairs(1)], R1), pr_of_run(R1, G1),
    check('the question says what is missing, and the right answer passes', G1, model-true-2-0),
    pr_no_stub,
    format(atom(Words), '{"functions":[{"name":"size","params":[{"name":"xs","type":"list(~w)"}],"result":"int","computation":{"kind":"formula","value":"len(xs)"},"examples":[{"args":[[~w]],"value":1},{"args":[[]],"value":0}]}]}', [string, '"a"']),
    format(atom(Numbers), '{"functions":[{"name":"size","params":[{"name":"xs","type":"list(~w)"}],"result":"int","computation":{"kind":"formula","value":"len(xs)"},"examples":[{"args":[[~w]],"value":1},{"args":[[]],"value":0}]}]}', [int, 7]),
    findall(P, ( member(S, [Words, Numbers]),
                 pr_run('size(xs: list[int]) -> int: how many numbers xs has.', [name(size), sheets(S)], R),
                 pr_pass(R, P) ), Ps2),
    check('list[int] in a signature is a list of ints: one of strings does not pass', Ps2, [false, true]).

%% ---- prompts ----------------------------------------------------------------------------------------

pr_prompts :-
    section('the text of a prompt'),
    pr_dir(prompts, D), pr_double(Double),
    pr_no_stub, pr_stub('Write a function that doubles', workflow_charter, 'I cannot do that.'),
    pr_run('Write a function that doubles a number.', [name(double)], R1),
    pr_q(R1, faults, F1), pr_says(F1, 'did not read as JSON', S1),
    check('a request whose facts the model does not give: the fault says why', S1, yes),
    % bytes that are no UTF-8, as a file in an older encoding has
    pr_sh(['cd ''', D, ''' && printf ''double(n: int) -> int: twice n, caf\\351.'' > latin'], _, _),
    pr_in(D, latin, Latin), read_file_to_codes(Latin, Cs2), atom_codes(Task2, Cs2), pr_in(D, o2, O2),
    pr_run(Task2, [name(double), sheets(Double), out(O2)], R2), pr_pass(R2, P2),
    pr_sh(['python3 -I -c "import json, sys; print(json.loads(open(sys.argv[1], ''rb'').read().decode(''utf-8''))[''task''][:22])" ''', O2, '/report.json'' 2>&1'], T2, _),
    check('a prompt in another encoding: the report is JSON that other programs read', P2-T2, true-'double(n: int) -> int:'),
    % a prompt of more than 64 KB has an entry of its own in the cache
    findall(a, between(1, 66000, _), As), atomic_list_concat(As, Long), pr_in(D, c3, C3),
    pr_no_stub, pr_stub('double(n: int)', plan, Double),
    findall(S-K, ( member(W, [one, two, one]), format(atom(Task3), 'double(n: int) -> int: twice n. ~w ~w', [W, Long]),
                   pr_run(Task3, [name(double), cache(auto), cache_dir(C3)], R),
                   pr_source(R, S), pr_q(R, [cache, key], K) ), [S3-K3, S4-K4, S5-K5]),
    atom_length(K3, L3), ( K3 == K4 -> Two = one ; Two = two ), ( K3 == K5 -> Same = yes ; Same = no ),
    check('two long prompts have two entries, and the first one again is a hit', [S3, S4, S5, L3, Two, Same],
          [model, model, cache, 64, two, yes]),
    pr_no_stub.

%% ---- the cache: what no test refuted ----------------------------------------------------------------

pr_cache_kept :-
    section('facts stay in the cache where no test met them'),
    pr_dir(kept, D), pr_double(Double), pr_no_stub, pr_stub('double(n: int)', plan, Double),
    pr_put(D, 'w1/double.py', ['# the user\'s own', 'def double(n):', '    return 2 * n']),
    findall(Ss, ( member(N-Cmd-Ms, [w1-'exit 1'-5000, w2-'no-such-command-of-this-test'-5000,
                                    w3-'sleep 5'-300, w4-'exit 1'-5000]),
                  pr_in(D, N, Ws), atom_concat(Ws, '-cache', C),
                  findall(S, ( member(_, [1, 2]),
                               pr_run('double(n: int) -> int: twice n.',
                                      [name(double), write_dir(Ws), cache(auto), cache_dir(C),
                                       test_cmd(Cmd), test_timeout(Ms)], R),
                               pr_source(R, S) ), Ss) ), All),
    check('after a conflict, a command that is not there, and one that was stopped: a hit; after a test that said no: none',
          All, [[model, cache], [model, cache], [model, cache], [model, model]]),
    pr_in(D, w5, W5), pr_in(D, c5, C5), pr_in(D, o5, O5),
    findall(G, ( member(_, [1, 2]),
                 pr_bundle([json([prompt-'double(n: int) -> int: twice n.', name-double])],
                           [out(O5), write_dir(W5), replace(true), cache(auto), cache_dir(C5),
                            test_cmd('no-such-command-of-this-test')], R),
                 pr_of_bundle(R, G) ), Gs5),
    check('a bundle whose test command is not there: the same', Gs5, [model-false, cache-false]),
    pr_no_stub.

%% ---- a run that cannot go on --------------------------------------------------------------------------

pr_stops :-
    section('a run that cannot go on has a report'),
    pr_dir(stops, D), pr_double(Double),
    Task = 'double(n: int) -> int: twice n.', Base = [name(double), sheets(Double)],
    Old = 'def old():\n    return 1\n',
    findall([P, S, B, T], ( member(File, ['execution.json', 'report.json']),
                            atom_concat('o-', File, ON), pr_in(D, ON, O), atom_concat('w-', File, WN), pr_in(D, WN, W),
                            pr_run(Task, [out(O)|Base], _),
                            pr_sh(['cd ''', O, ''' && rm ', File, ' && mkdir ', File], _, _),
                            pr_put(W, 'double.py', ['def old():', '    return 1']),
                            pr_run(Task, [out(O), write_dir(W), embed(true), rollback_on_failure(true)|Base], R),
                            pr_pass(R, P), atom_concat(File, ' cannot be written', Why),
                            pr_q(R, faults, F), pr_says(F, Why, S), pr_q(R, rolled_back, B),
                            pr_in(W, 'double.py', WF), pr_text(WF, T) ), Rows1),
    check('a file of the run that cannot be written: no pass, its name, and the workspace as it was', Rows1,
          [[false, yes, @(true), Old], [false, yes, @(true), Old]]),
    pr_in(D, o4, O4), Opts4 = [out(O4), test_repairs(1), test_cmd(true)|Base],
    pr_run(Task, Opts4, _), pr_sh(['cd ''', O4, ''' && rm repairs.json && mkdir repairs.json'], _, _),
    pr_run(Task, Opts4, R4), pr_pass(R4, P4),
    check('the log of the repairs that cannot be written costs the log, and not the report', P4, true),
    % with no artifact directory the run still knows what it wrote
    pr_in(D, w2, W2), pr_in(D, w3, W3), pr_in(D, none, None),
    pr_tmp_in(None, pr_run(Task, [write_dir(W2), rollback_on_failure(true)|Base], R2)),
    pr_pass(R2, P2), pr_q(R2, rolled_back, B2), pr_files(W2, Fs2),
    check('no place for temporary files, and no artifact directory: the new file is taken back', [P2, B2, Fs2],
          [false, @(true), []]),
    pr_tmp_in(None, pr_run(Task, [write_dir(W3)|Base], R3)),
    pr_q(R3, applied, A3), ( is_list(A3) -> findall(F, ( member(J, A3), pr_at(file, J, F) ), Fs3) ; Fs3 = A3 ),
    pr_files(W3, Left3),
    check('with no rollback asked for, the report names the file that stays', Fs3-Left3, ['double.py']-['double.py']).

%% ---- a directory that is used again -------------------------------------------------------------------

pr_last_run :-
    section('the failures of the run before are not this run''s'),
    pr_dir(last, D), pr_double(Double), pr_in(D, o1, O1),
    Task = 'double(n: int) -> int: twice n.', Base = [name(double), sheets(Double), out(O1)],
    pr_run(Task, [test_cmd('exit 3')|Base], R1), pr_pass(R1, P1),
    pr_in(O1, counterexamples, C1), pr_files(C1, Fs1),
    pr_put(C1, 'notes.txt', ['my own notes']),
    pr_run(Task, Base, R2), pr_pass(R2, P2), pr_files(C1, Fs2),
    check('a run that passes leaves no failure of an earlier run beside its report, and the user''s notes stay',
          [P1, Fs1, P2, Fs2], [false, ['exec-1.json', 'reproduce-test.sh'], true, ['notes.txt']]),
    pr_json(O1, 'report.json', artifacts, As2),
    ( As2 = json(Ps2) -> findall(F, ( member(_-F, Ps2), pr_in(O1, F, File), \+ access_file(File, exist) ), Missing2)
    ; Missing2 = As2 ),
    check('each artifact that the report names is there', Missing2, []).

%% ---- files of a project ---------------------------------------------------------------------------------

pr_project :-
    section('the workspace file of a project'),
    pr_dir(project, D), pr_double(Double), pr_in(D, ws, W),
    Task = 'double(n: int) -> int: twice n.',
    pr_put(W, 'part.c', ['int other(int);', 'int twice_other(int n) { return other(n) * 2; }']),
    pr_put(W, 'more.pl', ['double(X, Y) :- Y is X + X.']),
    pr_put(W, 'm.pl', [':- use_module(''more.pl'').', 'keep(7).']),
    pr_put(W, 'talk.py', ['print("loading ...", end="")']),
    pr_put(W, 'talk.pl', [':- write(''loading ...'').']),
    pr_put(W, 'ends.pl', [':- initialization(main).', 'main :- halt.']),
    findall(F-V-Why, ( member(T-F, [c-'part.c', cocolog-'m.pl', python-'talk.py', cocolog-'talk.pl', cocolog-'ends.pl']),
                       pr_run(Task, [name(double), sheets(Double), targets([T]), embed(true), write_dir(W), paths(json([T-F]))], R),
                       pr_verified(R, [_-V-_]),
                       pr_q(R, workspace_verification, [Row]), pr_at(detail, Row, Why0),
                       pr_says(Why0, 'ended the process before the cases ran', Why) ), Rows),
    ( Rows = [R1, R2, R3, R4, R5] -> true ; R1 = Rows ),
    check('a C file that calls another file, and files that print as they are loaded', [R1, R3, R4],
          ['part.c'-true-no, 'talk.py'-true-no, 'talk.pl'-true-no]),
    check('a Cocolog file whose other file has the predicate too: two answers are no pass', R2, 'm.pl'-false-no),
    check('a file that ends the process as it is loaded: no pass, and its row says so', R5, 'ends.pl'-false-yes),
    % a compiled file that Python takes without a look at the source: so it
    % takes one whose source has the same length and the same second
    pr_triple(Triple), pr_in(D, w2, W2), Base2 = [write_dir(W2), paths(json([python-'lib.py'])), replace(true)],
    pr_run(Task, [name(double), sheets(Double), test_cmd('python3 -m compileall -q --invalidation-mode unchecked-hash lib.py')|Base2], R6),
    pr_run('triple(n: int) -> int: three times n.',
           [name(triple), sheets(Triple), test_cmd('python3 -B -c "import lib; assert lib.triple(2) == 6"')|Base2], R7),
    pr_pass(R6, P6), pr_pass(R7, P7), pr_verified(R7, V7),
    check('the test command and the verification run the file, and not a compiled file of the text before it',
          [P6, P7, V7], [true, true, [python-true-all]]).

%% ---- a diff that makes no patch -------------------------------------------------------------------------

pr_no_diff :-
    section('a machine whose diff fails'),
    pr_dir(no_diff, D), pr_double(Double), pr_in(D, bin, Bin), pr_in(D, o1, O1), pr_in(D, w1, W1),
    pr_put(D, 'bin/diff', ['#!/bin/sh', 'echo "diff: no such option"', 'exit 2']),
    pr_sh(['chmod +x ''', Bin, '/diff'''], _, _),
    pr_put(W1, 'double.py', ['def old():', '    return 1']),
    getenv('PATH', Path), atomic_list_concat([Bin, ':', Path], Path1), setenv('PATH', Path1),
    pr_run('double(n: int) -> int: twice n.', [name(double), sheets(Double), out(O1), write_dir(W1), embed(true)], R1),
    setenv('PATH', Path),
    pr_pass(R1, P1), pr_in(O1, 'changes.patch', F1), pr_text(F1, T1),
    pr_json(O1, 'patch.json', skipped, Sk1), ( is_list(Sk1) -> findall(F, ( member(J, Sk1), pr_at(file, J, F) ), Fs1) ; Fs1 = Sk1 ),
    check('what it prints is no patch: the patch is empty, and names the file that it has not', [P1, T1, Fs1], [true, '', ['double.py']]).

%% ---- what the programs that a run starts may see ----------------------------------------------------------

%% The file of the workspace is run to verify it, and a commit runs the hooks
%% of the repository: neither sees a key of the tool (the values here are none).
%% And a file that asks for input as it is loaded has none to wait for: `select'
%% says so, and nothing here waits.
pr_sees_no_key :-
    section('a file of the workspace and a hook of the repository see no key, and no input'),
    pr_dir(keys, D), pr_double(Double), pr_in(D, 'double.json', Sheet), fixture(Sheet, [Double]),
    pr_repository(D, Repo), pr_in(D, seen, Seen),
    Names = ['CODING_ENDPOINT_TOKEN', 'LOCAL_API_KEY', 'PR_OTHER_KEY'],
    pr_put(Repo, 'calc.py', ['import os, select',
                             'ends = select.select([0], [], [], 0)[0] and not os.read(0, 1)',
                             'open(os.environ["PR_SEEN"], "a").write("file:%s:%s;" % (",".join(k for k in os.environ if k in ("CODING_ENDPOINT_TOKEN", "LOCAL_API_KEY", "PR_OTHER_KEY")), "no input" if ends else "input"))']),
    pr_put(Repo, '.git/hooks/pre-commit', ['#!/bin/sh', 'echo "hook:${CODING_ENDPOINT_TOKEN+a token}${LOCAL_API_KEY+a key}${PR_OTHER_KEY+the other};" | tr -d "\\n" >> "$PR_SEEN"']),
    pr_sh(['cd ''', Repo, ''' && chmod +x .git/hooks/pre-commit && git config user.name test && git config user.email test@example.invalid && git add calc.py && git commit -q --no-verify -m calc && mkfifo ''', D, '/input'''], _, _),
    setenv('PR_SEEN', Seen), forall(member(N, Names), setenv(N, 'no-real-value')),
    format(atom(A), '-s coding/workflow/bugyguard.pl -- --prompt "double(n: int) -> int: twice n." --sheet-file ''~w'' --targets python --python-path calc.py --embed --no-edges --no-cache --no-history --out ''~w/out'' --write-dir ''~w'' --commit-message "add double" 2>&1 0<>''~w/input''', [Sheet, D, Repo, D]),
    cocolog_run(A, _, E),
    forall(member(N, Names), unsetenv(N)), unsetenv('PR_SEEN'),
    pr_text(Seen, Text),
    check('a variable of another name is there, the keys are not, and the input is at its end', E-Text,
          0-'file:PR_OTHER_KEY:no input;hook:the other;').

%% ---- why a run did not pass ---------------------------------------------------------------------------------

%% The report knows it, so the command line says it.
pr_reasons :-
    section('a run that does not pass gives its reason'),
    pr_dir(reasons, D), pr_double(Double), pr_in(D, 'double.json', Sheet), fixture(Sheet, [Double]),
    pr_put(D, 'w2/double.py', ['import no_such_module_of_this_test']),
    setenv('CICILANG_BIN', '/no-such-cicilang'),
    findall(E-L, ( member(W-More, [w1-'--targets python --test-cmd ''sed "s/n \\* 2/n * 3/" double.py > x; cat x > double.py''',
                                   w2-'--targets python --embed', w3-'--targets cicilang', w4-'--targets python --test-cmd "rm double.py"']),
                   format(atom(A), '-s coding/workflow/bugyguard.pl -- --prompt "double(n: int) -> int: twice n." --sheet-file ''~w'' --no-edges --no-cache --no-history --out ''~w/out-~w'' --write-dir ''~w/~w'' ~w 2>/dev/null', [Sheet, D, W, D, W, More]),
                   cocolog_run(A, T, E), atomic_list_concat(Ls, '\n', T),
                   ( member(L0, Ls), sub_atom(L0, 0, _, _, 'reason:') -> true ; L0 = none ),
                   ( sub_atom(L0, B, _, _, ' \'') , W == w3 -> sub_atom(L0, 0, B, _, L) ; L = L0 ) ), Got),     % what sh says is its own
    unsetenv('CICILANG_BIN'),
    atom_concat(D, '/w4/double.py''', Gone0), atom_concat('reason: double.py in the workspace: FileNotFoundError: [Errno 2] No such file or directory: ''', Gone0, Gone),
    check('a file that its test made wrong, one that cannot run, a target with no compiler, a file that is gone', Got,
          [1-'reason: double.py in the workspace: 0 of 2 cases right',
           1-'reason: double.py in the workspace: ModuleNotFoundError: No module named ''no_such_module_of_this_test''',
           1-'reason: cicilang: cicilang failed run(127)', 1-Gone]),
    Flip = '{"functions":[{"name":"size","params":[{"name":"s","type":"string","min":20000}],"result":"int","computation":{"kind":"formula","value":"len(s)"},"examples":[{"args":["~w"],"value":20000},{"args":["~w"],"value":20001}]}]}',
    findall(a, between(1, 20000, _), As), atomic_list_concat(As, LongA), atom_concat(LongA, b, LongB), format(atom(Long), Flip, [LongA, LongB]),
    pr_run('size(s: string) -> int: how long s is.', [name(size), sheets(Long), random_cases(5)], R5),
    ( R5 = wp_report(_, Q5, _, _, _, _) -> wp_task_why(Q5, Why5) ; Why5 = R5 ),
    check('random cases that cannot be made', Why5, ['none of the 5 random cases asked for could be made']).

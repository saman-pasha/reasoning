%% test/bugyguard/campaign.pl -- the campaigns and the benchmark of arm E (this tool) against arm M (the model alone): one rule for both arms, and reports that say what was measured
%%
%%     cocolog -s test/bugyguard/campaign.pl      from this repository's root
%%
%% The model is a stub (reason_live_stub/3), or a host that this file starts on
%% 127.0.0.1. No call leaves the machine, and every file is written under one
%% scratch directory, which the file removes at its end.

:- use_module('test/prelude.pl').
:- use_module('coding/workflow/bench_suite.pl').
:- use_module('coding/workflow/master_contract.pl').
:- use_module('coding/plan/tasks.pl').
:- use_module(library(json)).
:- use_module(library(process)).

main :-
    cp_scratch(Root), nb_setval('$cp_root', Root),
    cp_environment,
    forall(member(S, [same_rules, prompts, bank, early_exit, failed_task, no_answer,
                      resumed, ended_campaign, attempts, model_named, baselines,
                      same_directory, used_directory, what_a_pair_compares, reply_kept,
                      reply_forms, plan_m, hand_written, seconds, master_facts,
                      report_fields, wrong_inputs, wrong_fields, task_names, repository_rows,
                      user_files, left_files, no_key, their_files, new_directories, endpoint_routes]),
           cp_section(S)),
    retractall(reason_live_stub(_, _, _)),
    cp_remove(Root),
    checks_done.

%% scratch/1 raises where a directory of its name is left from a process that
%% had the same id: its next name is another one.
cp_scratch(Root) :- between(1, 20, _), catch(scratch(Root), _, fail), !.

%% A section that fails or raises is a red check, and the others run.
cp_section(S) :-
    atom_concat('cp_', S, G),
    (   catch(once(G), E, ( print_message(error, E), fail )) -> true
    ;   check(S, 'the section did not come to its end', ended)
    ).

%% No setting of the caller's shell reaches a model or the repository.
cp_environment :-
    cp_no_host,
    forall(member(V-F, ['REASON_API_CACHE'-replies, 'BUGYGUARD_HISTORY'-'history.jsonl',
                        'BUGYGUARD_REGRESSIONS'-'regressions.jsonl', 'BUGYGUARD_CACHE_DIR'-plans]),
           ( cp_path(F, P), setenv(V, P) )).

cp_no_host :-
    forall(member(V, ['REASON_LIVE_API', 'REASON_LIVE_URL', 'REASON_LIVE_KEY', 'REASON_LIVE_MODEL', 'REASON_LIVE_EFFORT',
                      'REASON_LIVE_MAX_TOKENS', 'REASON_LIVE_RETRIES', 'REASON_LIVE_RETRY_MAX_TOKENS', 'REASON_LIVE_STREAM',
                      'REASON_LIVE_TIMEOUT', 'REASON_LIVE_LOG', 'REASON_LIVE_TEMPERATURE', 'REASON_LIVE_JSON', 'REASON_LIVE_JSON_SCHEMA',
                      'ANTHROPIC_API_KEY', 'OPENAI_API_KEY']),
           catch(unsetenv(V), _, true)),
    nb_setval('$reason_live_rest', 0).

cp_remove(Dir) :-
    sub_atom(Dir, _, _, _, 'cocolog_test'),
    cp_quoted(Dir, Q), atom_concat('rm -rf ', Q, C), shell(C, _, _).

%% ---- helpers ------------------------------------------------------------------------

cp_path(Name, Path) :- nb_getval('$cp_root', Root), atomic_list_concat([Root, '/', Name], Path).

cp_quoted(A, Q) :-
    atomic_list_concat(Ps, '\'', A), atomic_list_concat(Ps, '\'\\\'\'', B),
    atomic_list_concat(['\'', B, '\''], Q).

cp_lines(Ls, A) :- atomic_list_concat(Ls, '\n', A0), atom_concat(A0, '\n', A).

%% cp_get(Json, Keys, Value): a key of an object, or a number N for a list's
%% N-th element; `none' where it is not there
cp_get(J, [], J) :- !.
cp_get(J, [K|Ks], V) :-
    (   integer(K) -> ( is_list(J), nth1(K, J, J1) -> true ; J1 = none )
    ;   J = json(Ps), memberchk(K-J0, Ps) -> J1 = J0
    ;   J1 = none
    ),
    cp_get(J1, Ks, V).

cp_gets(J, Keys, Vs) :- findall(V, ( member(K, Keys), cp_get(J, [K], V) ), Vs).

%% one list of values for each row
cp_rows(J, Key, Keys, Rows) :-
    cp_get(J, [Key], Rs),
    (   is_list(Rs) -> findall(Vs, ( member(R, Rs), cp_gets(R, Keys, Vs) ), Rows) ; Rows = Rs ).

cp_text(File, A) :-
    ( exists_file(File), read_file_to_codes(File, Cs) -> atom_codes(A, Cs) ; A = 'no such file' ).

cp_read(File, J) :-
    cp_text(File, A), ( catch(json_parse(A, J0), _, fail) -> J = J0 ; J = none ).

cp_read_in(Dir, Name, J) :- cp_path(Dir, D), atomic_list_concat([D, '/', Name], F), cp_read(F, J).
cp_text_in(Dir, Name, A) :- cp_path(Dir, D), atomic_list_concat([D, '/', Name], F), cp_text(F, A).

cp_write(Name, J, File) :- cp_path(Name, File), json_codes(J, Cs), write_file_from_codes(File, Cs).

%% The stubs of a section: Key a part of the question, Round the question's kind
cp_stubs(Stubs) :-
    retractall(reason_live_stub(_, _, _)),
    assertz(reason_live_stub('no question has this text', none, '')),
    forall(member(stub(K, R, T), Stubs), assertz(reason_live_stub(K, R, T))).

%% A run's report; `failed' where the run fails, its ball where it raises
cp_ran(Goal, R, Q) :-
    (   catch(once(Goal), E, true)
    ->  ( nonvar(E) -> Q = raised(E) ; R = wp_report(_, Q, _, _, _, _) )
    ;   Q = failed
    ).

cp_campaign(Dir, Pairs, Opts, Q) :-
    cp_path(Dir, D),
    ( memberchk(history_file(_), Opts) -> Opts1 = [out(D)|Opts] ; Opts1 = [out(D), history_file(off)|Opts] ),
    cp_ran(workflow_campaign_run(json(Pairs), Opts1, R), R, Q).

cp_suite(Dir, Bank, Opts, Q) :-
    cp_path(Dir, D),
    cp_ran(workflow_bench_suite_run([suite_file(Bank), out(D)|Opts], R), R, Q).

%% the goal with a variable of the environment set
cp_with(V, X, Goal) :-
    ( getenv(V, Old) -> Back = setenv(V, Old) ; Back = unsetenv(V) ),
    setup_call_cleanup(setenv(V, X), once(Goal), Back).

cp_used(Q, U) :- cp_get(Q, [resume, reused], A), cp_get(Q, [resume, rerun], B), U = A-B.

cp_put(json(Ps), K, V, json(Qs)) :- findall(K1-V1, ( member(K1-V0, Ps), ( K1 == K -> V1 = V ; V1 = V0 ) ), Qs).

cp_codes(File, A) :- atom_codes(A, Cs), write_file_from_codes(File, Cs).

%% the verdict of the campaign's own review
cp_reviewed(Dir, V) :-
    cp_path(Dir, D), cp_ran(workflow_review_run(D, [], R), R, Q),
    ( Q = json(_) -> cp_get(Q, [verdict], V) ; V = Q ).

%% An M task: the model answers 'task NAME' with one program, TEST judges it
cp_m(Name, Test, json([kind-m, name-Name, prompt-P, language-python, path-'solution.py', test_cmd-Test])) :-
    atom_concat('task ', Name, P).

cp_double_test('python3 -B -c "from solution import double; assert double(2) == 4"').

%% a fact sheet of NAME(n) = VALUE with its examples, which needs no model
cp_sheet(F, Value, Ins,
         json([functions-[json([name-F, params-[json([name-n, type-int, min-Lo, max-1000000000])], result-int,
               computation-json([kind-formula, value-Value]), examples-Es])]])) :-
    Lo is -1000000000,
    findall(json([args-[In], value-Out]), member(In-Out, Ins), Es).

%% a task of a bank: E builds it from its sheet; M's stub has the key `F(n: int)'
cp_bank_task(F, What, Sheet, Tests, Reference,
             json([id-F, difficulty-easy, category-arithmetic, prompt-P, m_prompt-MP, entry-F, method-plan,
                   sheets-Sheet, tests-Tests, reference-Reference])) :-
    format(atom(P), '~w(n: int) -> int: ~w. Input range: n is between -1000000000 and 1000000000.', [F, What]),
    format(atom(MP), 'Write ~w(n: int) in Python: ~w.', [F, What]).

cp_bank(Name, Tasks, File) :- cp_write(Name, json([name-Name, version-t1, tasks-Tasks]), File).

cp_real_bank('coding/workflow/suites/evm_tasks.json').

%% ---- one rule for both arms ---------------------------------------------------------

%% Both arms make the same first mistake, absolute(n) = n, and the hidden test
%% finds it. Only a run that says so lets arm E mend its sheet after that.
cp_same_rules :-
    section('the same first mistake in both arms'),
    cp_sheet(absolute, n, [5-5, 0-0], Wrong), cp_sheet(absolute, 'abs(n)', [5-5, -5-5], Right),
    json_codes(Wrong, WCs), atom_codes(WA, WCs), json_codes(Right, RCs), atom_codes(RA, RCs),
    cp_stubs([stub('absolute(n: int)', plan, WA), stub('TEST REPAIR REQUEST', workflow_test_repair, RA),
              stub('absolute(n: int)', m_codegen, 'def absolute(n):\n    return n\n')]),
    cp_bank('absolute.json',
            [json([id-absolute, difficulty-easy, category-arithmetic, entry-absolute, method-plan,
                   prompt-'absolute(n: int) -> int: n without its sign. Input range: n is between -1000000000 and 1000000000.',
                   m_prompt-'Write absolute(n: int) in Python: n without its sign.',
                   tests-['assert absolute(5) == 5', 'assert absolute(-5) == 5'], reference-'def absolute(n):\n    return abs(n)\n'])], Bank),
    cp_suite(same, Bank, [action(run), repairs(0)], Q1),
    cp_gets(Q1, [e_passed, m_passed, e_pass_rate, m_pass_rate], G1),
    check('no arm is asked again after the hidden test failed', G1, [0, 0, 0, 0]),
    cp_read_in(same, 'suite.json', S2), cp_get(S2, [tasks, 1, test_repairs], G2),
    check('the suite file has test_repairs 0', G2, 0),
    cp_text_in(same, 'report.md', T3), has('the report names the number', 'Test repairs: 0.', T3),
    cp_path('repair.log', Log), setenv('REASON_LIVE_LOG', Log),
    cp_suite(mended, Bank, [action(run), repairs(0), test_repairs(2)], Q4), unsetenv('REASON_LIVE_LOG'),
    cp_gets(Q4, [e_passed, m_passed, test_repairs], G4),
    check('with test_repairs(2) arm E mends its sheet, and arm M has one call', G4, [1, 0, 2]),
    cp_text_in(mended, 'report.md', T5), has('then the report says what arm M had not', 'Arm E had tries that arm M had not', T5),
    cp_text_in(mended, 'campaign.md', T6), has('so does campaign.md', 'Arm E had tries that arm M had not', T6),
    has('the report counts the programs that were mended', 'Accepted after a test repair: E 1.', T5),
    cp_read_in(mended, 'campaign.json', C7), cp_get(C7, [rows, 1, repairs_used], A7), cp_get(C7, [totals, repairs_used], B7),
    cp_get(C7, [pairs, 1, e_pass_at_1], D7), cp_get(C7, [pairs, 1, e_passed_runs], E7),
    check('a program that passed after a repair: one repair used, no pass@1', [A7, B7, D7, E7], [1, 1, @(false), 1]),
    cp_reviewed(mended, V8), check('the campaign\'s review accepts it', V8, accepted),
    cp_path(command, D9), cp_quoted(D9, QD9),
    atomic_list_concat(['-s coding/workflow/bugyguard_suite.pl -- --export --id double --test-repairs 3 --out ', QD9, ' 2>&1'], A9),
    cocolog_run(A9, _, E9), cp_read_in(command, 'suite.json', S9), cp_get(S9, [tasks, 1, test_repairs], G9),
    check('the command has the option', E9-G9, 0-3).

%% ---- no answer of the bank in a prompt ----------------------------------------------

%% A model that copies an example of its prompt, with the task's name put in,
%% must solve no task that the tool is measured on. Each definition and each
%% sheet of the prompts is built under each task's name and types, and run on
%% the task's tests.
cp_prompts :-
    section('no example of arm E\'s prompts solves a task'),
    derive_prompt(P1), derive_focus_prompt(P2), derive_local_definition_system(P3), derive_local_formula_system(P4),
    derive_fact_fix_system(P5), plan_prompt(P6), cp_repair_question(P7),
    Prompts = [first-P1, focus-P2, line-P3, formula-P4, fact-P5, plan-P6, repair-P7],
    has('the question after a failed test was asked', 'THE EXTERNAL TEST FAILED', P7),
    cp_real_bank(BF), cp_read(BF, B), cp_rows(B, tasks, [entry], Es2),
    findall(W-E, ( member([E], Es2), member(W-P, Prompts), W \== repair, member(F, ['~w(', '"name":"~w"']),
                   format(atom(N), F, [E]), cp_names(P, N) ), G2),
    check('no prompt has the name of a bank\'s function', G2, []),
    findall(E, ( member(_-P, Prompts), cp_example(P, E) ), Xs0), sort(Xs0, Xs), cp_tasks(Ts),
    cp_solved(Xs, Ts, G3), check('no example gives every case of a task', G3, []),
    findall(E, ( member(task(E, _, _, _, _), Ts) ), Ids), length(Ids, N4), ( N4 >= 60 -> G4 = many ; G4 = N4 ),
    check('the tasks were read', G4, many),
    findall(Form, ( member(Form, [' otherwise.', ' is the number of v from ', ' is the sum of ', ' is the list of ', ' is the text of ', ' is true when ', 'While ']),
                    \+ ( member(def(_, _, T), Xs), sub_atom(T, _, _, _, Form) ) ), G5),
    check('each form of a definition still has an example', G5, []).

%% the question that the run `mended' of the section above asked after the
%% hidden test had failed, from the log of its questions
cp_repair_question(P) :-
    cp_path('repair.log', Log), cp_text(Log, T),
    (   sub_atom(T, B, _, _, 'TEST REPAIR REQUEST'), sub_atom(T, B, _, 0, T1), sub_atom(T1, E, _, _, '\n-- reply\n') -> sub_atom(T1, 0, E, _, P)
    ;   P = none
    ).

%% the name alone, not the end of a longer one
cp_names(P, N) :- sub_atom(P, B, _, _, N), ( B =:= 0 -> true ; B1 is B - 1, sub_atom(P, B1, 1, _, C), \+ cp_name_char(C) ), !.
cp_name_char('_') :- !.
cp_name_char(C) :- char_type(C, lower).

%% def(Name, Parameters, Text) or sheet(Name, Sheet)
cp_example(P, E) :- atomic_list_concat(Ls, '\n', P), member(L, Ls), cp_line_example(L, E).

cp_line_example(L, E) :-
    sub_atom(L, B, _, _, '{"functions":[{"name":'), !, sub_atom(L, B, _, 0, S0),
    (   catch(json_parse(S0, J), _, fail) -> true
    ;   sub_atom(S0, B1, _, _, ']}]}'), N1 is B1 + 4, sub_atom(S0, 0, N1, _, S1), json_parse(S1, J)
    ), !,
    cp_get(J, [functions, 1], S), cp_get(S, [name], F), E = sheet(F, S).
cp_line_example(L, def(F, Ps, T)) :-
    atom_concat('DEFINITION: ', T, L), !, cp_head(T, _, F, Ps).
cp_line_example(L, def(F, Ps, T)) :-
    member(M, ['- ', 'For example: ', 'own names): ', 'example: ']),
    sub_atom(L, _, _, A, M), sub_atom(L, _, A, 0, T0),
    cp_head(T0, 0, F, Ps),
    (   member(E, [' Count example: ', '\').']), sub_atom(T0, B, _, _, E) -> sub_atom(T0, 0, B, _, T) ; T = T0 ).

%% the first `name(p, q) is ' of a text, and the place where it begins
cp_head(T, At, F, Ps) :-
    sub_atom(T, E, _, _, ') is '), !, sub_atom(T, 0, E, _, H),
    atomic_list_concat(Parts, '(', H), last(Parts, In), append(Front, [_], Parts), atomic_list_concat(Front, '(', H1),
    atomic_list_concat(Ws, ' ', H1), last(Ws, F), F \== '', sub_atom(H1, At, _, 0, F), !,
    atomic_list_concat(Ps, ', ', In),
    forall(member(X, [F|Ps]), ( X \== '', forall(sub_atom(X, _, 1, _, C), cp_name_char(C)) )).

%% task(Id, Function, Parameters, Result, Cases): the bank's functions and
%% those of coding/plan/tasks.pl, a case the arguments and the value
cp_tasks(Ts) :-
    cp_path('cases.py', F),
    fixture(F, ['import ast, json, sys',
                'out = []',
                'for t in json.load(open(sys.argv[1]))["tasks"]:',
                '    try:',
                '        cs = [ast.parse(x).body[0].test for x in t["tests"]]',
                '        out.append([t["id"], t["prompt"], [[[ast.literal_eval(a) for a in c.left.args], ast.literal_eval(c.comparators[0])] for c in cs]])',
                '    except Exception:',
                '        pass',
                'json.dump(out, sys.stdout)']),
    cp_quoted(F, QF), cp_real_bank(Bank), atomic_list_concat(['python3 -I ', QF, ' ', Bank], C),
    shell(C, T, _), json_parse(T, Js),
    findall(task(Id, N, Ps, R, Cs),
            ( member([Id, P, Cs0], Js), dv_task_signature(P, sig(N, Ps, R)),
              findall(As-V, ( member([As0, V0], Cs0), cp_args(Ps, As0, As), cp_value(R, V0, V) ), Cs) ), T1),
    findall(task(Id, N, Ps, R, Cs),
            ( plan_task(Id, N, P, Cs0), dv_task_signature(P, sig(N, Ps, R)), findall(As-V, member(As-value(V), Cs0), Cs) ), T2),
    append(T1, T2, Ts).

cp_args([], [], []).
cp_args([_-T|Ps], [J|Js], [V|Vs]) :- cp_value(T, J, V), cp_args(Ps, Js, Vs).
cp_value(string, J, V) :- !, atom_string(J, V).
cp_value(bool, @(B), B) :- !.
cp_value(float, J, V) :- !, V is float(J).
cp_value(_, V, V).

cp_solved(Es, Ts, Solved) :-
    findall(F-Id, ( member(E, Es), member(task(Id, N, Ps, R, Cs), Ts), cp_program(E, N, Ps, R, F, P),
                    forall(member(As-V, Cs), ( program_call(P, N, As, [steps(200000)], O), O == value(V) )) ), L),
    sort(L, Solved).

cp_program(def(F, Names, Text), N, Ps, R, F, P) :-
    length(Names, K), length(Ps, K),
    findall(Nm-T, ( nth1(I, Names, Nm), nth1(I, Ps, _-T) ), Ps1),
    atom_concat(F, '(', FC), atom_concat(N, '(', NC), atomic_list_concat(Parts, FC, Text), atomic_list_concat(Parts, NC, Text1),
    catch(dv_definition(Text1, sig(N, Ps1, R), Comp, [], []), _, fail),
    findall(json([name-Nm, type-Ty]), member(Nm-Ty, Ps1), PJs),
    cp_built(json([name-N, params-PJs, result-R, requires-[], computation-Comp, examples-[]]), P).
cp_program(sheet(F, json(Ss0)), N, Ps, R, F, P) :-
    memberchk(params-PJs, Ss0), memberchk(result-R, Ss0), length(PJs, K), length(Ps, K),
    forall(nth1(I, PJs, PJ), ( nth1(I, Ps, _-T), cp_get(PJ, [type], T) )),
    findall(Key-V, ( member(Key-V0, Ss0), ( Key == name -> V = N ; Key == examples -> V = [] ; V = V0 ) ), Ss),
    cp_built(json(Ss), P).

cp_built(J, P) :- catch(( plan_sheet(J, Sheet, _), plan_program(cp, [Sheet], P, []) ), _, fail).

%% ---- the bank -----------------------------------------------------------------------

cp_bank :-
    section('the bank: one text for both arms, and tests that tell right from wrong'),
    cp_real_bank(BF), cp_read(BF, B),
    cp_suite(exported, BF, [action(export)], _), cp_read_in(exported, 'suite.json', S1),
    cp_rows(S1, tasks, [name, prompt, m_prompt], R1),
    findall(N, ( member([N, P, MP], R1), \+ sub_atom(MP, _, _, _, P) ), G1), length(R1, N1),
    check('each pair\'s question to arm M holds arm E\'s text', N1-G1, 30-[]),
    findall(N, ( member([N, _, MP], R1), sub_atom(MP, _, _, _, without) ), G2),
    check('no question to arm M has a rule that no test checks', G2, []),
    cp_get(B, [version], V3), cp_get(S1, [bank_version], G3), check('the suite file names the bank\'s version', G3, V3),
    cp_suite(validated, BF, [action(validate)], Q4), cp_gets(Q4, [validated, failed], G4),
    check('every reference passes its tests', G4, [30, 0]),
    cp_get(B, [tasks], Ts),
    findall(json([id-Id, difficulty-hard, category-wrong|Ps]),
            ( cp_program_of(Id, T5, Ls), member(T, Ts), cp_get(T, [id], T5), cp_get(T, [reference], R5), cp_lines(Ls, A5),
              ( sub_atom(A5, 0, _, _, 'class ') -> atomic_list_concat([R5, '\n\n', A5], A6) ; A6 = A5 ),
              findall(K-V, ( member(K, [prompt, m_prompt, entry, tests]), cp_get(T, [K], V0), ( V0 == none -> V = x ; V = V0 ) ), Ps0),
              append(Ps0, [reference-A6], Ps) ),
            Tasks),
    cp_bank('programs.json', Tasks, PF), cp_suite(programs, PF, [action(validate)], Q6),
    cp_rows(Q6, validation, [id, pass], R6), findall(Id, member([Id, @(true)], R6), G6),
    check('the tests refuse each wrong program, and take a B-tree of another shape', G6, [split_after_overflow]),
    cp_rows(Q6, validation, [id, log_tail], R7), ( memberchk([odd_divisors, T7], R7) -> true ; T7 = none ),
    has('the row of a refused one has the test\'s message', 'assert is_prime(4) is False', T7),
    %% with a thousand million steps to do, the program would pass on a fast machine alone
    cp_path(plain_search, D8), make_directory(D8), atom_concat(D8, '/solution.py', F8), cp_path('exported/tests/smallest_divisor.py', F9), cp_quoted(D8, QD8), cp_quoted(F9, QF9),
    fixture(F8, ['def smallest_divisor(n):', '    return next(d for d in range(2, n + 1) if n % d == 0)']),
    atomic_list_concat(['ulimit -t 10; cd ', QD8, ' && python3 -B ', QF9, ' 2>&1'], C8), shell(C8, _, E8),
    check('a right program that tries each number passes, and needs no fast machine', E8, 0).

%% cp_program_of(Name, Task, Lines): programs that break a rule of their
%% task's text, and one that breaks none. A class stands after the reference.
cp_program_of(one_is_not_positive, is_positive, ['def is_positive(n):', '    return n > 1']).
cp_program_of(factorial_of_32_bits, factorial, ['def factorial(n):', '    return 1 if n == 0 else n * factorial(n - 1) % 2 ** 32']).
cp_program_of(fibonacci_in_floats, fibonacci, ['def fibonacci(n):', '    return round(((1 + 5 ** 0.5) / 2) ** n / 5 ** 0.5)']).
cp_program_of(no_power_of_zero, power, ['def power(base, exp):', '    return base ** exp if base else 0']).
cp_program_of(digit_sum_in_floats, digit_sum, ['def digit_sum(n):', '    t = 0', '    while n > 0:', '        t += n % 10', '        n = int(n / 10)', '    return t']).
cp_program_of(two_known_centuries, leap_year, ['def leap_year(y):', '    return y % 4 == 0 and y not in (1700, 1800, 1900)']).
cp_program_of(runs_of_ones, count_bits, ['def count_bits(n):', '    return bin(n).count("1") if n & (n + 1) == 0 or n & (n - 1) == 0 else 0']).
cp_program_of(odd_divisors, is_prime, ['def is_prime(n):', '    return n >= 2 and all(n % d for d in range(3, int(n ** 0.5) + 1, 2))']).
cp_program_of(one_sum_of_sides, triangle_kind, ['def triangle_kind(a, b, c):', '    if min(a, b, c) <= 0 or a + b <= c:', '        return 0', '    return len({a, b, c})']).
cp_program_of(two_pairs_of_sides, triangle_kind, ['def triangle_kind(a, b, c):', '    if min(a, b, c) <= 0 or 2 * max(a, b, c) >= a + b + c:', '        return 0', '    return 1 if a == b == c else 2 if a == b or b == c else 3']).
cp_program_of(ends_of_the_text, is_palindrome, ['def is_palindrome(s):', '    return s[:1] == s[-1:]']).
cp_program_of(tabs_are_spaces, word_count, ['def word_count(s):', '    return len(s.split())']).
cp_program_of(two_sums_of_digits, digital_root, ['def digital_root(n):', '    for _ in range(2):', '        n = sum(int(c) for c in str(n))', '    return n']).
cp_program_of(one_round_of_letters, caesar,
              ['def caesar(s, k):', '    out = ""', '    for c in s:', '        if c.isascii() and c.isalpha():', '            base = 97 if c.islower() else 65',
               '            o = ord(c) - base + k', '            o += -26 if o >= 26 else 26 if o < 0 else 0', '            c = chr(base + o)', '        out += c', '    return out']).
cp_program_of(two_is_no_divisor, smallest_divisor, ['def smallest_divisor(n):', '    d = 3', '    while d * d <= n:', '        if n % d == 0:', '            return d', '        d += 2', '    return n']).
cp_program_of(the_fourth_of_many, second_largest, ['def second_largest(xs):', '    a = sorted(set(xs))', '    return a[-2] if len(a) < 5 else a[3]']).
cp_program_of(degree_one, btree_master, ['class BTree(BTree):', '    def __init__(self, t=2):', '        self.t = t', '        self.root = None']).
cp_program_of(split_after_overflow, btree_master,
              ['class BTree(BTree):', '    def insert(self, key):', '        if self.contains(key):', '            return', '        if self.root is None:', '            self.root = _Node(True)',
               '        up = self._add(self.root, key)', '        if up:', '            old, self.root = self.root, _Node(False)', '            self.root.keys, self.root.children = [up[0]], [old, up[1]]',
               '    def _add(self, node, key):', '        i = sum(k < key for k in node.keys)', '        if node.leaf:', '            node.keys.insert(i, key)', '        else:',
               '            up = self._add(node.children[i], key)', '            if up:', '                node.keys.insert(i, up[0])', '                node.children.insert(i + 1, up[1])',
               '        if len(node.keys) < 2 * self.t:', '            return None', '        m, right = len(node.keys) // 2, _Node(node.leaf)', '        up = node.keys[m]',
               '        node.keys, right.keys = node.keys[:m], node.keys[m + 1:]', '        node.children, right.children = node.children[:m + 1], node.children[m + 1:]', '        return up, right']).
cp_program_of(equal_values_agree, mvcc_acid,
              ['class MVCCStore(MVCCStore):', '    def _commit(self, tx):', '        if any(self._latest(k, self._version) != self._latest(k, tx._snapshot_version) for k in tx._writes):',
               '            tx._closed = True', '            return False', '        tx._snapshot_version = self._version', '        return super()._commit(tx)']).
cp_program_of(closed_commits, mvcc_acid,
              ['class _Transaction(_Transaction):', '    def commit(self):', '        self._closed = False', '        return self._store._commit(self)']).

%% ---- a program that ends before its tests -------------------------------------------

cp_early_exit :-
    section('a program that ends with status 0 before the tests ran'),
    cp_path('exported/tests', D),
    findall(stub(K, m_codegen, P), ( cp_early(N, _, Ls, _), atom_concat('task ', N, K), cp_lines(Ls, P) ), Stubs), cp_stubs(Stubs),
    findall(M, ( cp_early(N, T, _, _), atomic_list_concat([D, '/', T, '.py'], F), cp_quoted(F, Q), atom_concat('python3 -B ', Q, C), cp_m(N, C, M) ), Ms),
    cp_campaign(early, [name-early, review- @(false), tasks-Ms], [], Q1), cp_rows(Q1, rows, [name, pass], G),
    findall([N, @(W)], cp_early(N, _, _, W), Want),
    check('the hidden test passes only where it came to its end', G, Want).

cp_early(ends_at_import, double, ['import sys', 'sys.exit(0)'], false).
cp_early(a_script, double, ['import sys', 'def main():', '    print("hello")', '    return 0', 'sys.exit(main())'], false).
cp_early(ends_in_the_function, double, ['def double(n):', '    exit()'], false).
cp_early(ends_at_once, double, ['import os', 'def double(n):', '    os._exit(0)'], false).
cp_early(no_tree, btree_master, ['import sys', 'class BTree:', '    pass', 'sys.exit(0)'], false).
cp_early(right, double, ['def double(n):', '    return n * 2'], true).
cp_early(right_with_a_main, double, ['import sys', 'def double(n):', '    return n + n', 'if __name__ == "__main__":', '    sys.exit(print(double(int(sys.argv[1]))))'], true).

%% ---- a task that fails --------------------------------------------------------------

cp_failed_task :-
    section('a task that fails is a row, and the others keep theirs'),
    cp_sheet(double, 'n * 2', [2-4, 0-0], S), cp_double_test(Test),
    cp_write('failed.json', json([name-failed, tasks-[
        json([kind-prompt, name-good, prompt-'double(n: int) -> int: twice n.', method-plan, repairs-0, targets-[python], sheets-S]),
        json([kind-m, name-outside, prompt-'task outside', language-python, path-'../x', test_cmd-Test]),
        json([kind-prompt, name-empty, prompt-''])]]), F),
    cp_path(failed, D), cp_quoted(F, QF), cp_quoted(D, QD),
    atomic_list_concat(['-s coding/workflow/bugyguard_bench.pl -- --file ', QF, ' --out ', QD, ' --no-history 2>&1'], Args),
    cocolog_run(Args, T1, E1), check('the command ends with 1', E1, 1),
    has('the command says that there is no model to ask', 'model: none: no model is set, so no question can be asked', T1),
    cp_read_in(failed, 'campaign.json', C2), cp_rows(C2, rows, [arm, kind, name, pass], G2),
    check('three rows, each of its own arm', G2, [[e, prompt, good, @(true)], [m, m, outside, @(false)], [e, prompt, empty, @(false)]]),
    cp_reviewed(failed, V3), check('the campaign\'s review accepts them', V3, accepted).

%% ---- a question with no answer ------------------------------------------------------

cp_no_answer :-
    section('a question with no answer is no wrong program'),
    cp_stubs([stub('task rested', m_codegen, 'x = 1\n')]), cp_after_a_rest(20, rested, W1, G1),
    ( W1 < 20 -> H1 = at_once ; H1 = W1 ), check('where a stub answers, no rest of the model is waited for', H1-G1, at_once-1),
    cp_numbers(Bank), cp_answers(['double'-'n * 2', 'quad'-'n + 4']),
    cp_suite(one, Bank, [action(run), repairs(0), review(false)], Q2),
    cp_gets(Q2, [m_rows, m_answered, m_no_reply, m_accepted, m_pass_rate, e_pass_rate], G2),
    check('three tasks, one right program, one wrong one, one question with no answer', G2, [3, 2, 1, 1, 0.5, 1]),
    cp_read_in(one, 'campaign.json', C3), cp_rows(C3, rows, [arm, name, pass, no_reply], G3),
    check('the rows say which is which', G3,
          [[e, double, @(true), @(false)], [m, double, @(true), @(false)], [e, triple, @(true), @(false)], [m, triple, @(false), @(true)],
           [e, quad, @(true), @(false)], [m, quad, @(false), @(false)]]),
    cp_text_in(one, 'report.md', T4), has('the report says how many', 'Rows with no answer from the model, which the rates leave out: E 0, M 1.', T4),
    cp_text_in(one, 'campaign.md', T5), has('so does campaign.md', 'Rows that got no answer from the model (no program to judge): 1.', T5),
    has('the report has both arms\' numbers on the same tasks', 'In the 2 pair(s) that got an answer in both arms: E 2, M 1 accepted.', T4),
    has('the report says whose facts arm E had', 'Rows of arm E whose facts the task bank supplied: 3.', T4),
    has('the table of the pairs says no answer, and not false', '| triple | true | no answer |', T5), has('a wrong program is false there', '| quad | true | false |', T5),
    cp_m(silent, true, M6), cp_campaign(silent, [name-silent, review- @(false), tasks-[M6]], [], Q6), cp_rows(Q6, rows, [pass, no_reply, test_pass, cases_right, workspace_pass], G6),
    check('no test passes for a program that is not there', G6, [[@(false), @(true), @(false), 0, @(false)]]),
    cp_read_in(silent, 'runs/run-1/task-1/tests.json', T6), cp_gets(T6, [status, exit], S6),
    check('its test is skipped, and has not run', S6, [skipped, not_run]),
    cp_suite(mute, Bank, [action(run), repairs(0), review(false), id(triple)], Q7), cp_gets(Q7, [e_pass_rate, m_pass_rate], G7), cp_rows(Q7, difficulties, [pass_rate_delta], H7),
    check('an arm with no answer at all has no rate, and no difference to it', G7-H7, [1, none]-[[none]]),
    retractall(reason_live_stub(_, _, _)), cp_real_bank(BF9), cp_suite(no_model, BF9, [action(run), repairs(0), review(false), id(double)], Q9), cp_stubs([]), cp_gets(Q9, [e_no_reply, m_no_reply, e_pass_rate, m_pass_rate], G9),
    check('where no model is set, neither arm has an answer or a rate', G9, [1, 1, none, none]),
    cp_path('late/runs/run-2', D8), assertz(( reason_live_stub('task late', m_codegen, 'x = 1\n') :- exists_directory(D8) )),
    cp_m(late, 'grep -q 1 solution.py', M8), cp_campaign(late, [name-late, repeat-2, review- @(false), tasks-[M8]], [], Q8), cp_rows(Q8, tasks, [runs, passed_runs, no_reply, pass_at_1], G8),
    check('pass@1 is the first program\'s, and a run with no answer has none', G8, [[2, 1, 1, @(true)]]),
    cp_reviewed(late, V8), check('the campaign\'s review counts the same', V8, accepted).

%% A campaign of one right M task where Left seconds of the model's rest are left
%% ('$reason_live_rest' is when a call failed: the live library rests for 300 seconds
%% after it): how long it took, and how many tasks passed.
cp_after_a_rest(Left, Name, Waited, Passed) :-
    get_time(T0), Then is T0 - 300 + Left, nb_setval('$reason_live_rest', Then),
    cp_m(Name, 'grep -q "^x = 1$" solution.py', M), cp_campaign(Name, [name-Name, review- @(false), tasks-[M]], [], Q), nb_setval('$reason_live_rest', 0),
    get_time(T1), Waited is T1 - T0, cp_get(Q, [passed], Passed).

%% a bank of three functions that arm E builds from sheets
cp_numbers(File) :- cp_numbers('numbers.json', [], File).
cp_numbers(Name, More, File) :-
    cp_sheet(double, 'n * 2', [2-4, 0-0], S1), cp_sheet(triple, 'n * 3', [2-6, 0-0], S2), cp_sheet(quad, 'n * 4', [2-8, 0-0], S3),
    append(['assert double(3) == 6'], More, Ts1),
    cp_bank_task(double, 'twice n', S1, Ts1, 'def double(n):\n    return n * 2\n', B1),
    cp_bank_task(triple, 'three times n', S2, ['assert triple(3) == 9'], 'def triple(n):\n    return n * 3\n', B2),
    cp_bank_task(quad, 'four times n', S3, ['assert quad(3) == 12'], 'def quad(n):\n    return n * 4\n', B3),
    cp_bank(Name, [B1, B2, B3], File).

%% arm M's answers, a formula of each function
cp_answers(Fs) :-
    findall(stub(K, m_codegen, P), ( member(F-V, Fs), atom_concat(F, '(n: int)', K), format(atom(P), '```python~ndef ~w(n):~n    return ~w~n```~n', [F, V]) ), Stubs),
    cp_stubs(Stubs).

%% ---- a campaign resumed -------------------------------------------------------------

%% The campaign `one' of the section above, in which arm M's triple got no
%% answer and its quad a wrong one, resumed in another directory.
cp_resumed :-
    section('a campaign resumed by what its tasks are'),
    cp_numbers(Bank), cp_path('one/campaign.json', F1),
    cp_answers(['double'-'n * 2', 'triple'-'n * 3', 'quad'-'4 * n']),
    cp_suite(two, Bank, [action(run), repairs(0), review(false), manifest(false), resume(F1)], Q1),
    cp_read_in(two, 'campaign.json', C1), cp_get(C1, [resume, reused], A1), cp_get(C1, [resume, rerun], B1),
    check('in another directory the accepted rows are reused', A1-B1, 4-2),
    cp_rows(C1, rows, [arm, name, attempts], R2), findall(N-K, member([m, N, K], R2), G2),
    check('a refused program was an attempt, a question with no answer was none', G2, [double-1, triple-1, quad-2]),
    cp_rows(C1, tasks, [arm, name, pass_at_1], R3), findall(N-K, member([m, N, K], R3), G3),
    check('so the second try of quad is no pass@1', G3, [double- @(true), triple- @(true), quad- @(false)]),
    cp_gets(Q1, [m_pass_rate, m_first_try], G4), check('the report: three accepted, two of them with the first program', G4, [1, 2]),
    cp_text_in(two, 'report.md', T4), has('the report counts the tasks that an earlier campaign had refused', 'Accepted at a later attempt, where an earlier campaign had refused the task: E 0, M 1.', T4),
    cp_reviewed(two, V4), check('the campaign\'s review accepts the reused rows', V4, accepted),
    cp_path('two/campaign.json', F2), cp_numbers('numbers.json', ['assert double(5) == 11'], Bank5),
    %% the exported suite by itself, as the command bugyguard_bench.pl reads it
    cp_read_in(two, 'suite.json', S6), S6 = json(Ps6), cp_get(S6, [tasks], [T6|Ts6]), cp_get(T6, [test_cmd], C6),
    cp_campaign(two_again, Ps6, [resume(F2)], Q6), cp_used(Q6, U6), check('the exported suite as it is: all rows are reused', U6, 6-0),
    atom_concat(C6, ' && test -e nothing_there', D6), cp_put(T6, test_cmd, D6, T7), cp_put(S6, tasks, [T7|Ts6], json(Ps7)),
    cp_campaign(new_command, Ps7, [resume(F2)], Q7), cp_used(Q7, U7), check('a test command that was changed is run', U7, 4-2),
    cp_path('two/tests/double.py', F8), cp_text(F8, A8), atom_concat(A8, 'assert double(5) == 11\n', B8), cp_codes(F8, B8),
    cp_campaign(new_test, Ps6, [resume(F2)], Q8), cp_codes(F8, A8), cp_used(Q8, U8), cp_get(Q8, [pass], P8),
    check('a test file that was changed by hand is run, and refuses the program', U8-P8, 4-2- @(false)),
    cp_suite(two, Bank5, [action(run), repairs(0), review(false), manifest(false), resume(F2)], _),
    cp_read_in(two, 'campaign.json', C5), cp_get(C5, [resume, reused], A5), cp_get(C5, [resume, rerun], B5), cp_get(C5, [pass], D5),
    check('a test that changed in the same directory is run, and refuses the program', [A5, B5, D5], [4, 2, @(false)]).

%% ---- a campaign that was ended ------------------------------------------------------

%% The third task's test kills the campaign: what the first two tasks gave is
%% in rows.jsonl, and a resume takes it from there.
cp_ended_campaign :-
    section('a campaign that is ended before its last task'),
    cp_path('ended.pl', F), cp_path(ended, D), cp_quoted(F, QF), cp_quoted(D, QD),
    fixture(F, [':- use_module(\'coding/workflow/campaign.pl\').',
                ':- use_module(library(reasoning/live)).', ':- use_module(library(os)).',
                ':- assertz(reason_live_stub(task, m_codegen, \'x = 1\\n\')).',
                't(N, C, json([kind-m, name-N, prompt-P, language-python, path-\'solution.py\', test_cmd-C])) :- atom_concat(\'task \', N, P).',
                'main :- current_prolog_flag(argv, [_, D]), os_pid(Pid), atom_concat(\'kill -9 \', Pid, Kill),',
                '    t(a, true, A), t(b, true, B), t(c, Kill, C),',
                '    workflow_campaign_run(json([name-ended, review- @(false), tasks-[A, B, C]]), [out(D), history_file(off)], _).']),
    atomic_list_concat(['-s ', QF, ' -- ', QD, ' 2>&1'], Args), cocolog_run(Args, _, E1),
    cp_text_in(ended, 'campaign.json', C1),
    check('the campaign was killed', E1-C1, 137-'no such file'),
    cp_path('ended/rows.jsonl', RF), cp_text(RF, T2), atomic_list_concat(Ls2, '\n', T2),
    findall(N, ( member(L, Ls2), L \== '', catch(json_parse(L, J), _, fail), cp_get(J, [name], N) ), G2),
    check('rows.jsonl has the two rows that ended', G2, [a, b]),
    cp_stubs([stub('task c', m_codegen, 'x = 1\n')]), cp_m(a, true, A3), cp_m(b, true, B3), cp_m(c, true, C3),
    cp_campaign(taken_up, [name-ended, review- @(false), tasks-[A3, B3, C3]], [resume(RF)], Q3),
    cp_gets(Q3, [pass, passed], G3), cp_get(Q3, [resume, reused], A4), cp_get(Q3, [resume, rerun], B4),
    check('a resume from it asks only for the third', [G3, A4, B4], [[@(true), 3], 2, 1]),
    cp_reviewed(taken_up, V5), check('the resumed campaign\'s review accepts it', V5, accepted),
    cp_campaign(ended, [name-again, review- @(false), tasks-[C3]], [], _), cp_path('ended/rows.jsonl.bak', F6), cp_campaign(taken_up_later, [name-ended, review- @(false), tasks-[A3, B3, C3]], [resume(F6)], Q6), cp_used(Q6, U6),
    check('another campaign in the directory keeps the rows of the ended one', U6, 1-2),
    %% a finished campaign, and the row of a second run that was ended
    Two = [name-two, review- @(false), tasks-[A3]], cp_stubs([stub('task a', m_codegen, 'x = 1\n')]), cp_campaign(cut_short, Two, [], _), cp_path('cut_short/rows.jsonl', R7), cp_text(R7, T7), atom_concat(T7, T7, D7), cp_codes(R7, D7),
    cp_path('cut_short/campaign.json', F7), cp_campaign(cut_short, Two, [resume(F7)], Q7), cp_used(Q7, U7), cp_text_in(cut_short, 'rows.jsonl.bak', K7), ( K7 == D7 -> H7 = kept ; H7 = lost ),
    check('a resume of the campaign.json beside them keeps them too', U7-H7, 1-0-kept).

%% ---- attempts, and what each campaign spent -----------------------------------------

cp_attempts :-
    section('a row asked again in a resumed campaign'),
    cp_path('ledger.jsonl', H), cp_m(a, 'grep -q right solution.py', A), cp_m(b, 'grep -q right solution.py', B),
    forall(member(run(Dir, Says, Opts), [run(first, 'wrong', []), run(second, 'wrong', [resume(first)]), run(third, 'right', [resume(second)])]),
           ( cp_stubs([stub('task a', m_codegen, 'x = "right"\n'), stub('task b', m_codegen, Says)]),
             findall(resume(P0), ( member(resume(D0), Opts), atom_concat(D0, '/campaign.json', F0), cp_path(F0, P0) ), O0),
             cp_campaign(Dir, [name-again, review- @(false), tasks-[A, B]], [history_file(H)|O0], _) )),
    cp_read_in(third, 'campaign.json', C), cp_get(C, [pass_rate], R1), cp_rows(C, tasks, [name, pass_at_1, attempts], G1),
    check('accepted at the third attempt: no pass@1', R1-G1, 1-[[a, @(true), 1], [b, @(false), 3]]),
    cp_reviewed(third, V2), check('the campaign\'s review counts the same', V2, accepted),
    cp_text(H, T3), atomic_list_concat(Ls3, '\n', T3),
    findall(N, ( member(L, Ls3), L \== '', json_parse(L, J), cp_get(J, [tokens, calls], N) ), G3),
    check('the ledger: each campaign has the calls that it made', G3, [2, 1, 1]),
    findall(M, ( member(L, Ls3), L \== '', json_parse(L, J), cp_get(J, [model, api], M) ), G4), check('and the model that made them', G4, [stub, stub, stub]).

%% ---- the model and its settings -----------------------------------------------------

%% One campaign of model-alpha, and resumes of it with one setting changed.
cp_model_named :-
    section('a run names its model, and takes no other model\'s rows for its own'),
    cp_stubs([stub('task a', m_codegen, 'x = 1\n'), stub('task b', m_codegen, 'x = 2\n')]),
    forall(member(V-X, ['REASON_LIVE_URL'-'http://user:cp-secret@127.0.0.1:9/v1', 'REASON_LIVE_KEY'-'cp-key', 'REASON_LIVE_MODEL'-'model-alpha',
                        'REASON_LIVE_EFFORT'-low, 'REASON_LIVE_TEMPERATURE'-'0.70']), setenv(V, X)),
    cp_m(a, 'grep -q 1 solution.py', A), cp_m(b, 'grep -q 1 solution.py', B), Spec = [name-named, review- @(false), tasks-[A, B]],
    cp_campaign(alpha, Spec, [], Q1), cp_path('alpha/campaign.json', F1),
    cp_get(Q1, [model], M1), cp_gets(M1, [model, effort, max_tokens, temperature], G1), cp_get(Q1, [rows, 2, model], R1), ( R1 == M1 -> H1 = the_same ; H1 = R1 ),
    check('campaign.json names the model and its settings, and so does each row', G1-H1, ['model-alpha', low, 8000, 0.7]-the_same),
    cp_text_in(alpha, 'campaign.md', T2), has('campaign.md names them', 'model: model-alpha (api stub, effort low, max_tokens 8000, temperature 0.7)', T2),
    findall(N-W, ( member(N, ['campaign.json', 'campaign.md', 'rows.jsonl']), cp_text_in(alpha, N, T3), member(W, ['cp-key', 'cp-secret', '127.0.0.1']), sub_atom(T3, _, _, _, W) ), G3),
    check('no file has the key or the host\'s address', G3, []),
    findall(D-U, ( member(D-V4-X4, [the_same-'REASON_LIVE_MODEL'-'model-alpha', another_model-'REASON_LIVE_MODEL'-'model-beta', another_effort-'REASON_LIVE_EFFORT'-high,
                                    another_limit-'REASON_LIVE_MAX_TOKENS'-'4000', another_temperature-'REASON_LIVE_TEMPERATURE'-'0.1']),
                   cp_with(V4, X4, cp_campaign(D, Spec, [resume(F1)], Q4)), cp_used(Q4, U) ), G4),
    check('a resume takes the rows of the same model with the same settings alone', G4, [the_same-(1-1), another_model-(0-2), another_effort-(0-2), another_limit-(0-2), another_temperature-(0-2)]),
    cp_read_in(another_model, 'campaign.json', J5), cp_get(J5, [model, model], M5), cp_rows(J5, rows, [name, pass, attempts], R5),
    check('the other model\'s rows are its own, and its first attempts', M5-R5, 'model-beta'-[[a, @(true), 1], [b, @(false), 1]]),
    cp_rows(Q1, rows, [attempts], A6), cp_read_in(the_same, 'campaign.json', J6), cp_rows(J6, rows, [attempts], B6), check('a second attempt of the same model is a second one', A6-B6, [[1], [1]]-[[1], [2]]),
    cp_text_in(another_model, 'campaign.md', T7), has('campaign.md says which rows were left', '2 row(s) of another model or of other settings were not reused.', T7),
    cp_read_in(alpha, 'campaign.json', json(Ps8)), memberchk(rows-Rs8, Ps8), findall(json(Qs), ( member(json(Rw), Rs8), findall(K-Vl, ( member(K-Vl, Rw), K \== model ), Qs) ), Rs9),
    cp_put(json(Ps8), rows, Rs9, J9), cp_write('unnamed.json', J9, F9), cp_campaign(from_unnamed, Spec, [resume(F9)], Q9), cp_used(Q9, U9),
    check('a row that does not say its model is not reused', U9, 0-2),
    cp_numbers(Bank), cp_answers(['double'-'n * 2']), cp_suite(named, Bank, [action(run), repairs(0), review(false), id(double)], Q10), cp_get(Q10, [model, model], M10),
    cp_text_in(named, 'report.md', T10), check('the suite\'s result names the model', M10, 'model-alpha'),
    has('its report.md names the model and the version of the bank', 'Model: model-alpha (api stub, effort low, max_tokens 8000, temperature 0.7). Task bank version: t1.', T10),
    cp_no_host.

%% ---- the baseline -------------------------------------------------------------------

%% A baseline that is read after the questions costs the whole run where it is none.
cp_baselines :-
    section('a baseline is read before the first question'),
    cp_stubs([stub('task a', m_codegen, 'x = 1\n'), stub('task b', m_codegen, 'x = 1\n')]), cp_m(a, true, A), cp_m(b, true, B),
    Spec = [name-based, review- @(false), tasks-[A, B]], cp_campaign(base, Spec, [], _), cp_write('based.json', json(Spec), F1), cp_path('base/rows.jsonl', F2),
    cp_write('failed_campaign.json', json([tool-bugyguard, kind-campaign, pass- @(false), error-x, tasks-[], rows-[]]), F3),
    findall(D-[E, Ran], ( member(D-F, [a_suite-F1, the_rows-F2, no_row-F3]), cp_campaign(D, Spec, [baseline(F)], Q), cp_get(Q, [error], E0),
                          ( atom(E0), sub_atom(E0, _, _, _, 'campaign baseline is ') -> E = refused ; E = E0 ),
                          atom_concat(D, '/runs', R0), cp_path(R0, R), ( exists_directory(R) -> Ran = asked ; Ran = no_question ) ), G),
    check('a file that is no campaign with rows is refused, and no question is asked', G, [a_suite-[refused, no_question], the_rows-[refused, no_question], no_row-[refused, no_question]]),
    cp_path('base/campaign.json', F4), cp_m(b, 'test 1 = 1', B4), cp_campaign(after, [name-based, review- @(false), tasks-[A, B4]], [baseline(F4)], Q4),
    cp_get(Q4, [pass], P4), cp_get(Q4, [baseline, matched], N4), cp_get(Q4, [baseline, tasks], Ds4), findall(Vs, ( member(X4, Ds4), cp_gets(X4, [name, passed_runs_delta, same_task], Vs) ), G4),
    check('a campaign is compared task by task, and a task whose test was another one is named', [P4, N4, G4], [@(true), 2, [[a, 0, @(true)], [b, 0, @(false)]]]),
    cp_text_in(after, 'campaign.md', T5), has('campaign.md says so', 'Baseline matched 2 task(s), 1 of them with another text, test or option then', T5),
    cp_campaign(base, Spec, [baseline(F4)], Q6), cp_get(Q6, [baseline, path], P6), cp_read(P6, J6), cp_get(J6, [baseline], B6),
    check('a baseline in the directory of the run is named by the name that it has after it', B6, @(null)).

%% ---- a suite resumed where it ran ---------------------------------------------------

cp_same_directory :-
    section('a suite resumed in its own directory'),
    cp_numbers(Bank), cp_answers(['double'-'n * 2']), All = [action(run), repairs(0), review(false), id(double)],
    cp_suite(here, Bank, All, _), cp_path('here/campaign.json', F),
    findall(W-U, ( member(W-Opts, [one_more_repeat-[repeat(2)], another_name-[repeat(2), name('second run')], the_same-[repeat(2), name('second run')]]),
                   append([All, [resume(F)], Opts], O1), cp_suite(here, Bank, O1, _), cp_read_in(here, 'campaign.json', Q), cp_used(Q, U) ), G1),
    check('the accepted rows are reused, whatever the suite\'s name and its repeats are', G1, [one_more_repeat-(2-2), another_name-(4-0), the_same-(4-0)]),
    cp_reviewed(here, V2), check('the review accepts the campaign', V2, accepted),
    cp_suite(here, Bank, [action(report), campaign(F)], _), cp_suite(there, Bank, [resume(F), repeat(2)|All], _), cp_read_in(there, 'campaign.json', Q3), cp_used(Q3, U3),
    cp_reviewed(there, V3), check('a report that is written into the directory afterwards spoils no row, and the review accepts the campaign that took them', U3-V3, 4-0-accepted),
    cp_suite(here, Bank, [resume('no such/campaign.json')|All], Q4), ( Q4 = raised(bs_error(E4)) -> true ; E4 = Q4 ),
    check('a resume file that is not there is the cause that is named', E4, 'campaign resume file does not exist'),
    cp_read_in(here, 'campaign.json', J5), cp_rows(J5, rows, [pass], R5), check('and the campaign that stands there keeps its rows', R5, [[@(true)], [@(true)], [@(true)], [@(true)]]),
    cp_path('here/rows only', D6), make_directory(D6), atom_concat(D6, '/rows.jsonl', F6), cp_codes(F6, '{"name":"double"}\n'), atom_concat(D6, '/campaign.json', F7),
    cp_suite(nowhere, Bank, [resume(F7)|All], Q7), ( Q7 = raised(bs_error(E7)) -> true ; E7 = none ), has('where the rows of an ended campaign stand beside it, they are named', 'rows only/rows.jsonl', E7).

%% ---- a directory that is used again -------------------------------------------------

cp_used_directory :-
    section('a campaign in the directory of another one'),
    cp_m(a, 'grep -q 1 solution.py', A), Spec = [name-used, manifest- @(true), review- @(false), tasks-[A]], cp_path('used/campaign.json', F),
    cp_stubs([stub('task a', m_codegen, 'x = 1\n')]), cp_campaign(used, Spec, [], _), cp_reviewed(used, V1),
    findall(E-N, ( member(O, [baseline(none), resume(none), only([nobody]), min_pass_rate(2)]), cp_campaign(used, Spec, [O], Q), cp_get(Q, [error], E0), ( E0 == none -> E = none ; E = refused ),
                   cp_read_in(used, 'campaign.json', J), cp_rows(J, rows, [pass], N) ), G2),
    check('a start that is refused leaves the finished campaign as it is', V1-G2, accepted-[refused-[[@(true)]], refused-[[@(true)]], refused-[[@(true)]], refused-[[@(true)]]]),
    cp_campaign(taken_from, Spec, [resume(F)], Q3), cp_used(Q3, U3), check('and its rows can still be reused', U3, 1-0),
    cp_stubs([stub('task a', m_codegen, 'x = 2\n')]), cp_campaign(used, Spec, [], Q4), cp_get(Q4, [pass], P4),
    cp_read_in(used, 'campaign.json.bak', J5), cp_get(J5, [pass], P5), check('a campaign that runs there keeps the report of the one before', P4-P5, @(false)- @(true)),
    cp_path('used/review.json', F6), ( exists_file(F6) -> G6 = there ; G6 = gone ), check('and no review of it', G6, gone),
    cp_path('taken_from/campaign.json', F9), cp_campaign(taken_again, Spec, [resume(F9)], Q9), cp_used(Q9, U9),
    check('a row whose artifacts a later run has written over is not reused', U9, 0-1),
    cp_stubs([stub('task left', m_codegen, 'open("left.txt", "w").write("x")\n')]), cp_m(left, 'python3 -B solution.py', B7), Left = [name-left, review- @(false), tasks-[B7]],
    cp_campaign(left, Left, [], Q7), cp_get(Q7, [pass], P7), cp_stubs([stub('task left', m_codegen, 'assert open("left.txt").read() == "x"\n')]),
    cp_campaign(left, Left, [], Q8), cp_get(Q8, [pass], P8), check('no program of arm M finds the files of the run before', P7-P8, @(true)- @(false)).

%% ---- the two arms of a pair ---------------------------------------------------------

%% Both arms have a right program; the test looks for it where the suite says.
cp_what_a_pair_compares :-
    section('what a pair compares'),
    cp_stubs([stub('double it', m_codegen, 'def double(n):\n    return n * 2\n'), stub('spoil it', m_codegen, 'def double(n):\n    return 0\n')]),
    cp_double_test(T1), atom_concat('cd app && ', T1, T2),
    findall(N-R, ( member(N-Ps, [no_path-[test_cmd-T1], paths_of_arm_e-[test_cmd-T2, paths-json([python-'app/solution.py'])], path_of_arm_m-[test_cmd-T2, m_path-'app/solution.py']]),
                   cp_pair(N, 'double it', Ps, P), cp_campaign(N, [name-N, review- @(false), tasks-[P]], [], Q), cp_rows(Q, rows, [arm, pass], R) ), G1),
    Right = [[e, @(true)], [m, @(true)]], check('the test finds the program of either arm', G1, [no_path-Right, paths_of_arm_e-Right, path_of_arm_m-Right]),
    Own = paths-json([python-'solution.py']), cp_pair(twin, 'double it', [test_cmd-T1, Own], P3), cp_pair(twin, 'spoil it', [test_cmd-T1, Own], P4), cp_campaign(twins, [name-twins, review- @(false), tasks-[P3, P4]], [], Q3),
    cp_rows(Q3, pairs, [name, e_passed_runs, m_passed_runs], G3), cp_reviewed(twins, V3),
    check('two pairs of one name are two pairs, and the review accepts them', G3-V3, [[twin, 1, 1], [twin, 1, 0]]-accepted),
    cp_path('twins/campaign.json', F3), cp_real_bank(BF3), cp_suite(twins_report, BF3, [action(report), campaign(F3)], Q4), cp_gets(Q4, [both_answered, e_accepted_of_both, m_accepted_of_both], G4),
    check('the suite\'s report counts them as two', G4, [2, 2, 1]),
    cp_pair(first, 'spoil it', [test_cmd-T1, Own], P5), cp_pair(second, 'double it', [test_cmd-T1, Own], P6), cp_campaign(cut, [name-cut, review- @(false), tasks-[P5, P6]], [fail_fast(true)], Q5),
    cp_rows(Q5, pairs, [name, e_passed_runs, m_passed_runs], G5), check('a pair that did not run is no pair of the report', G5, [[first, 1, 0]]),
    cp_campaign(kinds, [name-kinds, review- @(false), tasks-[json([kind-'M', name-double, prompt-'double it', test_cmd-T1])]], [], Q6), cp_get(Q6, [error], E6),
    check('a kind of task that is none is refused, and is no task of arm E', E6, 'campaign task kind M is none of prompt, repo-task, m and pair'),
    findall(E7, ( member(K7-V7, [check_edges-maybe, embed-1, method-'Plan']), cp_pair(odd, 'double it', [test_cmd-T1, Own], json(Ps7)),
                  ( K7 == method -> cp_without(method, Ps7, Ps8) ; Ps8 = Ps7 ),
                  cp_campaign(settings, [name-settings, review- @(false), tasks-[json([K7-V7|Ps8])]], [], Q7), cp_get(Q7, [error], E7) ), G7),
    check('a setting of a task that does not read is refused, and is not taken for off', G7,
          ['campaign task: "check_edges" must be true or false, and not maybe', 'campaign task: "embed" must be true or false, and not 1', 'campaign task: "method" must be plan or derive, and not Plan']),
    cp_pair(even, 'double it', [test_cmd-T1, Own], P9),
    findall(E9, ( member(K9, [review, fail_fast, cache, manifest]), cp_campaign(switches, [name-switches, K9-1, tasks-[P9]], [], Q9), cp_get(Q9, [error], E9) ), G9),
    check('nor is a switch of the campaign itself: "review": 1 is no campaign without a review', G9,
          ['campaign: "review" must be true or false, not 1', 'campaign: "fail_fast" must be true or false, not 1',
           'campaign: "cache" must be true or false, not 1', 'campaign: "manifest" must be true or false, not 1']),
    cp_campaign(no_switches, [name-no_switches, review- @(null), manifest- @(null), tasks-[P9]], [], Q10), cp_get(Q10, [review], V10), cp_get(Q10, [manifest], M10),
    check('null is a switch that is not given: the campaign is reviewed', V10-M10, @(true)-none).

cp_without(_, [], []).
cp_without(K, [K-_|Ps], Qs) :- !, cp_without(K, Ps, Qs).
cp_without(K, [P|Ps], [P|Qs]) :- cp_without(K, Ps, Qs).

cp_pair(Name, Question, More, json([kind-pair, name-Name, prompt-'double(n: int) -> int: twice n. Input range: n is between -1000 and 1000.',
                                    m_prompt-Question, method-plan, repairs-0, targets-[python], sheets-S|More])) :-
    cp_sheet(double, 'n * 2', [2-4, 0-0], S).

%% ---- each repeat a question of its own ----------------------------------------------

%% The model is a host on 127.0.0.1 that cuts each reply at 100 tokens and
%% gives the program at 200: two requests for a question. Most of its prompt
%% tokens come from the host's own prompt cache. It refuses each request of
%% model-plain that names an effort.
cp_reply_kept :-
    section('the kept replies, and what a question costs'),
    cp_stubs([stub('task', m_codegen, 'x = 1\n')]), getenv('REASON_API_CACHE', Old),
    cp_m(off, 'test "$REASON_API_CACHE" = off', M1), cp_m(on, 'test "$REASON_API_CACHE" != off', M2),
    cp_campaign(no_replies, [name-off, review- @(false), tasks-[M1]], [], Q1), getenv('REASON_API_CACHE', Now1), cp_get(Q1, [passed], G1),
    ( Now1 == Old -> Back1 = as_before ; Back1 = Now1 ), check('no kept reply is used in a campaign, and the setting comes back', G1-Back1, 1-as_before),
    cp_campaign(with_replies, [name-on, review- @(false), cache- @(true), tasks-[M2]], [], Q2), cp_get(Q2, [passed], G2),
    check('with "cache": true the setting stays', G2, 1),
    unsetenv('REASON_API_CACHE'), cp_campaign(no_setting, [name-off, review- @(false), tasks-[M1]], [], Q3),
    ( getenv('REASON_API_CACHE', Now3) -> true ; Now3 = unset ), setenv('REASON_API_CACHE', Old), cp_get(Q3, [passed], G3),
    check('a setting that was not there is not there after it', G3-Now3, 1-unset),
    cp_m(asked, 'grep -q "^x = 1$" solution.py', M4),
    setup_call_cleanup(cp_host(Pid, Up),
                       ( Up == yes, retractall(reason_live_stub(_, _, _)), cp_campaign(asked, [name-asked, repeat-2, review- @(false), tasks-[M4]], [], Q4),
                         cp_campaign(kept, [name-kept, repeat-2, review- @(false), cache- @(true), tasks-[M4]], [], Q10),
                         cp_after_a_rest(1, waited, W5, G5), cp_with('REASON_LIVE_MODEL', 'model-plain', cp_campaign(plain, [name-plain, review- @(false), tasks-[M4]], [], Q6)) ),
                       ( proc_stop(Pid), cp_stubs([]), cp_no_host )),
    cp_rows(Q4, rows, [pass, calls, requests, replayed, prompt_tokens, completion_tokens], G4),
    check('each repeat: one question, two requests, no kept reply, and all tokens', G4,
          [[@(true), 1, 2, 0, 6648, 10], [@(true), 1, 2, 0, 6648, 10]]),
    ( W5 >= 1 -> H5 = waited ; H5 = W5 ), check('the campaign waits until the model\'s rest is over', H5-G5, waited-1),
    cp_get(Q4, [model], M7), cp_gets(M7, [api, model, effort], A7), cp_get(Q4, [effort_refused], B7), check('the model that answered, and the effort that it took', A7-B7, [anthropic, m, low]- @(false)),
    cp_get(Q6, [rows, 1, effort_refused], A8), cp_get(Q6, [effort_refused], B8), check('a model that refused the effort is said to have answered without one', A8-B8, @(true)- @(true)),
    cp_text_in(plain, 'campaign.md', T9), has('campaign.md says so', 'model-plain (api anthropic, effort low, max_tokens 100); it refused the effort, and was asked without one', T9),
    cp_rows(Q10, rows, [pass, requests], G10), check('with "cache": true the second repeat takes the reply of the first', G10, [[@(true), 2], [@(true), 0]]),
    cp_text_in(kept, 'campaign.md', T11), has('campaign.md says that it is no second sample', 'Replies taken from the reply cache, with no question to the model: ', T11).

%% Up is no where the host does not listen: each question to it would then end in a rest
%% of five minutes.
cp_host(Pid, Up) :-
    cp_path('host.pl', F),
    U = '"usage":{"input_tokens":60,"cache_creation_input_tokens":0,"cache_read_input_tokens":3264,"output_tokens":5}',
    atomic_list_concat(['{"content":[{"type":"text","text":"x ="}],"stop_reason":"max_tokens",', U, '}'], Cut),
    atomic_list_concat(['{"content":[{"type":"text","text":"x = 1"}],"stop_reason":"end_turn",', U, '}'], Whole),
    format(atom(C1), '~q.', [cp_answer(Cut, Whole)]),
    fixture(F, [':- use_module(library(httpd)).', C1,
                'httpd_page(\'/v1/messages\', request(_, _, _, _, _, B), reply(S, [], R)) :-',
                '    ( is_list(B) -> atom_codes(A, B) ; A = B ), cp_answer(Cut, Whole),',
                '    (   sub_atom(A, _, _, _, \'model-plain\'), sub_atom(A, _, _, _, output_config) -> S = 400, R = \'{"error":{"message":"output_config: unknown field"}}\'',
                '    ;   S = 200, ( sub_atom(A, _, _, _, \'"max_tokens":100,\') -> R = Cut ; R = Whole ) ).',
                'main :- current_prolog_flag(argv, [_, P]), atom_number(P, Port), httpd_serve(Port, [], 20).']),
    Port is 30000 + random(30000), cocolog(C), cp_quoted(F, QF),
    sh_join([C, ' -s ', QF, ' -- ', Port, ' >/dev/null 2>&1'], Cmd), spawn(Cmd, Pid),
    sh_join(['lsof -iTCP:', Port, ' -sTCP:LISTEN >/dev/null 2>&1'], Listening),
    (   proc_until(sh_exit(Listening, 0), 8000, 100) -> Up = yes
    ;   sh_exit('command -v lsof >/dev/null 2>&1', 0) -> Up = no ; Up = yes ),
    format(atom(Url), 'http://127.0.0.1:~d/v1/messages', [Port]),
    forall(member(V-X, ['REASON_LIVE_API'-anthropic, 'REASON_LIVE_URL'-Url, 'REASON_LIVE_KEY'-none, 'REASON_LIVE_MODEL'-m,
                        'REASON_LIVE_MAX_TOKENS'-100, 'REASON_LIVE_RETRIES'-0]), setenv(V, X)).

%% ---- the program in a reply ---------------------------------------------------------

cp_reply_forms :-
    section('a right program in each form of a reply'),
    cp_double_test(Test),
    findall(stub(K, m_codegen, R), ( cp_reply(N, Ls), atom_concat('task ', N, K), cp_lines(Ls, R) ), Stubs), cp_stubs(Stubs),
    findall(M, ( cp_reply(N, _), cp_m(N, Test, M) ), Ms),
    cp_campaign(forms, [name-forms, review- @(false), tasks-Ms], [], Q), cp_rows(Q, rows, [name, pass], Rs),
    findall(N, member([N, @(true)], Rs), G), findall(N, cp_reply(N, _), Want),
    check('the program is found', G, Want).

cp_reply(no_fence, ['def double(n):', '    return n * 2']).
cp_reply(after_a_sentence, ['Here it is:', '```python', 'def double(n):', '    return n * 2', '```', 'It gives twice n.']).
cp_reply(after_a_command, ['Save it as solution.py and run:', '```bash', 'python3 solution.py', '```', 'The code:', '```python', 'def double(n):', '    return n * 2', '```']).
cp_reply(in_a_list, ['1. The code:', '', '   ```python', '   def double(n):', '       return n * 2', '   ```']).
cp_reply(in_two_blocks, ['First the helper:', '```python', 'def add(a, b):', '    return a + b', '```', 'then:', '```Python', 'def double(n):', '    return add(n, n)', '```']).
cp_reply(between_tildes, ['~~~python', 'def double(n):', '    return n * 2', '~~~']).
cp_reply(between_four_marks, ['````python', '"""', '```', 'double(2)', '```', '"""', 'def double(n):', '    return n * 2', '````']).
cp_reply(with_no_name, ['```', 'def double(n):', '    return n * 2', '```']).
cp_reply(with_a_session, ['```python', 'def double(n):', '    return n * 2', '```', 'In the shell:', '```python', '>>> double(2)', '4', '```']).
cp_reply(with_an_input, ['```python', 'def double(n):', '    return n * 2', '```', 'Use it like this:', '```python', 'n = int(input())', 'print(double(n))', '```']).
cp_reply(with_a_name_of_the_reader, ['```python', 'def double(n):', '    return n * 2', '```', 'In your code:', '```python', 'x = double(your_number)', '```']).
cp_reply(with_a_worse_version, ['```python', 'def double(n):', '    return n * 2', '```', 'A version that is wrong for 2:', '```python', 'def double(n):', '    return 0 if n == 2 else n * 2', '```']).
cp_reply(with_a_script, ['```python', 'def double(n):', '    return n * 2', '```', 'As a script:', '```python', 'def main():', '    print(double(int(input())))', 'main()', '```']).
cp_reply(whole_at_the_end, ['First the head:', '```python', 'def double(n):', '    ...', '```', 'then the whole program:', '```python', 'def add(a, b):', '    return a + b', 'def double(n):', '    return add(n, n)', '```']).

%% ---- the three languages of arm M ---------------------------------------------------

%% bench_plan_m.pl and bench_m.pl are commands that end their process, so each
%% run is a child with the answers as stubs.
cp_plan_m :-
    section('arm M in Python, C and Cocolog'),
    cp_triangle(python, Py), cp_triangle(c, C), cp_triangle(cocolog, Co),
    atomic_list_concat(['Here is the function:\n\n```python\n', Py, '```\n'], Py1), atomic_list_concat(['Here is the function:\n\n```c\n', C, '```\n'], C1),
    cp_lines(['triangle_kind(_, _, _, 0).', 'triangle_kind(_, _, _, 1).', 'triangle_kind(_, _, _, 2).', 'triangle_kind(_, _, _, 3).'], Any),
    cp_path(sentence, D1), cp_plan_m_run(Py1, C1, Any, D1, _, G1),
    check('right programs after a sentence pass, and a predicate with every answer does not', G1, [python-6, c-6, cocolog-2]),
    cp_path('m s/relative', D2), cp_relative(D2, R2), cp_plan_m_run(Py, C, Co, R2, _, G2),
    check('a relative directory that is not there, with a space in its name', G2, [python-6, c-6, cocolog-6]),
    cp_path(no_answer_in_c, D4), cp_with('REASON_LIVE_MODEL', 'model-alpha', cp_plan_m_run(Py, none, none, D4, T4, G4)),
    cp_read_in(no_answer_in_c, 'summary.json', S4), cp_rows(S4, languages, [lang, pass, have_reply, outcome], L4),
    check('a question with no answer is no program that failed', G4-L4, [python-6, c-0, cocolog-0]-[[python, @(true), @(true), json([kind-ok, right-6, total-6])],
          [c, @(false), @(false), json([kind-no_reply])], [cocolog, @(false), @(false), json([kind-no_reply])]]),
    cp_get(S4, [model, model], M4), check('the summary names the model', M4, 'model-alpha'), has('so does the command', 'model: model-alpha (api stub, effort low, max_tokens 8000)', T4),
    cp_path('bench_m.pl', F3), cp_path(c_program, D3), cp_quoted(F3, QF3), cp_quoted(D3, QD3),
    format(atom(S3), ':- assertz(~q).', [reason_live_stub(' ', m_codegen, 'The program:\n\n```c\nint main(void) { return 0; }\n```\nIt does nothing.\n')]),
    fixture(F3, [':- use_module(library(reasoning/live)).', ':- use_module(\'coding/workflow/bench_m.pl\').', S3]),
    atomic_list_concat(['-s ', QF3, ' -- --out ', QD3, ' 2>&1'], Args3), cp_with('REASON_LIVE_MODEL', 'model-alpha', cocolog_run(Args3, _, E3)),
    cp_read_in(c_program, 'result.json', J3), cp_gets(J3, [compile_exit, pass], G3),
    check('a C program after a sentence is compiled, and judged by its cases', E3-G3, 1-[0, @(false)]),
    cp_get(J3, [model, model], M3), check('its result names the model', M3, 'model-alpha').

%% a text that is none: the model gives no answer in that language
cp_plan_m_run(Py, C, Co, Out, Text, Right) :-
    cp_path('plan_m.pl', F),
    findall(S, ( member(stub(K, L, T), [stub('Write only Python 3 code', python, Py), stub('Write only C17 code', c, C), stub('Write only Cocolog clauses', cocolog, Co)]), T \== none,
                 format(atom(S), ':- assertz(~q).', [reason_live_stub(K, bpm_lang(L), T)]) ), Stubs),
    fixture(F, [':- use_module(library(reasoning/live)).', ':- use_module(\'coding/workflow/bench_plan_m.pl\').'|Stubs]),
    cp_quoted(F, QF), cp_quoted(Out, QO), atomic_list_concat(['-s ', QF, ' -- --task triangle_kind --out ', QO, ' 2>&1'], Args),
    cocolog_run(Args, Text, _),
    findall(L-K, ( member(L, [python, c, cocolog]), atomic_list_concat([Out, '/', L, '/result.json'], RF), cp_read(RF, J), cp_get(J, [cases_right], K) ), Right).

%% the path from the working directory up to the root and down again
cp_relative(Abs, Rel) :-
    root(Here), atomic_list_concat([_|Parts], '/', Here), findall('..', member(_, Parts), Ups),
    atomic_list_concat(Ups, '/', Up), atom_concat(Up, Abs, Rel).

cp_triangle(python, P) :-
    cp_lines(['def triangle_kind(a, b, c):', '    if min(a, b, c) <= 0 or 2 * max(a, b, c) >= a + b + c:', '        return 0',
              '    return 1 if a == b == c else 2 if a == b or b == c or a == c else 3'], P).
cp_triangle(c, P) :-
    cp_lines(['long long triangle_kind(long long a, long long b, long long c) {', '    if (a <= 0 || b <= 0 || c <= 0 || a + b <= c || a + c <= b || b + c <= a) return 0;',
              '    return a == b && b == c ? 1 : a == b || b == c || a == c ? 2 : 3;', '}'], P).
cp_triangle(cocolog, P) :-
    cp_lines(['triangle_kind(A, B, C, 0) :- ( A =< 0 ; B =< 0 ; C =< 0 ; A + B =< C ; A + C =< B ; B + C =< A ), !.', 'triangle_kind(A, A, A, 1) :- !.',
              'triangle_kind(A, B, C, 2) :- ( A =:= B ; B =:= C ; A =:= C ), !.', 'triangle_kind(_, _, _, 3).'], P).

%% ---- the hand-written domains -------------------------------------------------------

cp_hand_written :-
    section('the hand-written domains are no arm of the benchmark'),
    cp_path(domains, D), cp_quoted(D, QD),
    atomic_list_concat(['-s coding/workflow/bench.pl -- --tasks stable_sort --steps 8 --proof-seeds 1 --exec-seeds 2 --out ', QD, ' 2>&1'], Args),
    cocolog_run(Args, T1, E1), has('the line says it', 'hand-written domain', T1),
    cp_read_in(domains, 'summary.json', S), cp_rows(S, tasks, [task, pass, implementation, counted_as_e], G),
    check('the row passes, and does not count as arm E', E1-G, 0-[[stable_sort, @(true), hand_written, @(false)]]),
    %% a file stands where the first task's directory would be
    cp_path('deep/er/domains', D2), cp_quoted(D2, QD2), atomic_list_concat(['-s coding/workflow/bench.pl -- --tasks running_max --out ', QD2, ' 2>&1'], A2), cocolog_run(A2, _, E2),
    check('a directory in directories that are not there is made', E2, 0),
    cp_path(blocked, D3), make_directory(D3), atom_concat(D3, '/running_max', B3), cp_codes(B3, ''), cp_quoted(D3, QD3),
    atomic_list_concat(['-s coding/workflow/bench.pl -- --tasks running_max,stable_sort --steps 8 --proof-seeds 1 --exec-seeds 2 --out ', QD3, ' 2>&1'], A3), cocolog_run(A3, _, E3),
    cp_read_in(blocked, 'summary.json', S3), cp_rows(S3, tasks, [task, pass], G3), cp_get(S3, [totals, tasks_passed], N3),
    check('a task that raises is a row that did not pass, and the others keep theirs', [E3, G3, N3], [1, [[running_max, @(false)], [stable_sort, @(true)]], 1]).

%% ---- the model's seconds ------------------------------------------------------------

%% The stub answers at once: what arm E's reasoning takes after it is no time
%% of the model.
cp_seconds :-
    section('the seconds of the model'),
    cp_lines(['SIGNATURE: score(n: int) -> int', 'DEFINITION: score(n) is n * 7 - 3.', 'RANGE: n is from -100 to 100.', 'FACT: score(0) is -3.', 'FACT: score(3) is 18.'], A),
    cp_stubs([stub('score(n: int)', derive, A)]), cp_path('seconds.jsonl', H),
    cp_campaign(seconds, [name-seconds, review- @(false), tasks-[
        json([kind-prompt, name-score, method-derive, targets-[python], repairs-0,
              prompt-'score(n: int) -> int: seven times n, less three. Input range: n is between -100 and 100.'])]], [history_file(H)], Q),
    cp_rows(Q, rows, [pass, calls, model_seconds, total_seconds], Rs), ( Rs = [[P, N, M, T]] -> true ; P-N-M-T = Rs-none-none-none ),
    check('the program passes', P-N, @(true)-1),
    ( number(M), number(T), M < 0.05, T > M -> G = less ; G = M-T ),
    check('the model\'s seconds are the question\'s alone', G, less),
    cp_get(Q, [tokens, seconds], A2), cp_read(H, J2), cp_get(J2, [tokens, seconds], B2),
    check('so are those of the campaign\'s tokens, and of its record, which the history reads as the model\'s', A2-B2, M-M),
    findall(json([total_seconds-X]), member(X, [0.1, 0.2, 0.018]), Rs3), cb_sum_rows_field(Rs3, total_seconds, 0, S3),
    check('a sum of seconds has the three digits that each of them has', S3, 0.318).

%% ---- the facts of the master tasks --------------------------------------------------

%% A B-tree whose validate() is always true passes every test: no test can show
%% it. A store that commits a closed transaction does not.
cp_master_facts :-
    section('what the master contracts say of a fact'),
    cp_real_bank(BF), cp_read(BF, B), cp_get(B, [tasks], Ts), cp_program_of(closed_commits, _, L1), cp_lines(L1, A1),
    findall(json(Ps), ( member(json(Ps0), Ts), cp_get(json(Ps0), [id], Id), select(reference-R0, Ps0, Ps1),
                        ( Id == btree_master -> atom_concat(R0, '\n\nclass BTree(BTree):\n    def validate(self):\n        return True\n', R)
                        ; Id == mvcc_acid -> atomic_list_concat([R0, '\n\n', A1], R) ; R = R0 ),
                        Ps = [reference-R|Ps1] ), Ts1),
    cp_write('master.json', json([name-wrong, version-w, tasks-Ts1]), WF), cp_path(master, D),
    cp_ran(workflow_master_run([action(validate), bank_file(WF), out(D)], R2), R2, _),
    cp_read_in(master, 'btree_master_facts.json', J3), cp_rows(J3, facts, [id, status], F3),
    findall(S, member([_, S], F3), Ss3), sort(Ss3, Us3), ( memberchk(['BF-4', S3], F3) -> true ; S3 = none ),
    check('the fact that no test checks is untested, and the others are consistent', S3-Us3, untested-[consistent, untested]),
    cp_read_in(master, 'mvcc_acid_facts.json', J4), cp_rows(J4, facts, [status], F4), sort(F4, Us4),
    check('a reference that its tests refuse makes no fact consistent', Us4, [[proposed]]),
    cp_path(listed, D5), cp_ran(workflow_master_run([action(list), out(D5)], R5), R5, Q5), cp_gets(Q5, [selected, validated, pass], G5),
    check('the list of the contracts runs no reference, and has validated none', G5, [2, 0, @(true)]),
    cp_quoted(D5, QD5), atomic_list_concat(['-s coding/workflow/bugyguard_master.pl -- --action list --out ', QD5, ' 2>&1'], A6), cocolog_run(A6, T6, E6),
    check('the command ends with 0', E6, 0), has('and says that the references did not run', 'tests=30 reference=not_run', T6).

%% ---- the fields of the reports ------------------------------------------------------

cp_report_fields :-
    section('the fields of the reports'),
    cp_old_row(e, rejected, 3, @(false), E1), cp_old_row(m, not_applicable, 0, @(true), M1),
    cp_write('old.json', json([name-old, pass- @(false), rows-[E1, M1]]), F1), cp_real_bank(BF),
    cp_suite(old, BF, [action(report), campaign(F1)], Q1), cp_gets(Q1, [e_pass_rate, m_pass_rate], G1), cp_rows(Q1, report_tasks, [name, e_review_failed], H1),
    check('a row that the review refused is no pass, and its findings are counted', G1-H1, [0, 1]-[[double, 3]]),
    cp_text_in(old, 'report.md', T2), has('a campaign whose rows do not name their test repairs', 'Test repairs: not recorded.', T2),
    cp_gets(Q1, [test_repairs, bank_version, e_after_test_repair, model], G2), check('what an old campaign did not record is unknown, and is not this bank\'s', G2, [unknown, unknown, unknown, @(null)]),
    has('its report says so', 'Model: not recorded. Task bank version: not recorded.', T2), has('of the repairs too', 'Accepted after a test repair: E unknown.', T2),
    cp_path('no such repository', NoRepo), cp_double_test(Test),
    cp_sheet(double, 'n * 2', [2-4, 0-0], S3), cp_sheet(triple, 'n * 3', [2-6, 0-0], S4),
    cp_stubs([stub('triple it', m_codegen, 'def triple(n):\n    return 0\n'), stub('double it', m_codegen, 'def double(n):\n    return n * 2\n'),
              stub('task same', m_codegen, 'x = 1\n')]),
    cp_campaign(no_repository, [name-no_repository, review- @(false), tasks-[
        json([kind-'repo-task', id-'R-1', repo-NoRepo, tasks-[json([kind-prompt, name-double, prompt-'double(n: int) -> int: twice n.', method-plan, targets-[python], sheets-S3])]])]], [], Q3),
    cp_rows(Q3, rows, [pass, proof_pass, execution_pass, workspace_pass], G3),
    check('a repository task that did not run has passed nothing', G3, [[@(false), @(false), @(false), @(false)]]),
    Path = json([python-'solution.py']),
    P4 = [json([kind-pair, prompt-'double(n: int) -> int: twice n.', m_prompt-'double it', method-plan, repairs-0, targets-[python], paths-Path, sheets-S3, test_cmd-Test]),
          json([kind-pair, prompt-'triple(n: int) -> int: three times n.', m_prompt-'triple it', method-plan, repairs-0, targets-[python], paths-Path, sheets-S4,
                test_cmd-'python3 -B -c "from solution import triple; assert triple(2) == 6"'])],
    cp_campaign(unnamed, [name-unnamed, review- @(false), tasks-P4], [], Q5), cp_rows(Q5, pairs, [name, e_passed_runs, m_passed_runs], G5),
    check('two pairs with no name are two rows', G5, [[pair_1, 1, 1], [pair_2, 1, 0]]),
    cp_campaign(label, [name-label, review- @(false), tasks-[json([kind-prompt, name-'twice-n', prompt-'double(n: int) -> int: twice n.', method-plan, repairs-0, targets-[python], sheets-S3])]], [], Q7),
    cp_rows(Q7, rows, [name, pass], G7), check('a task\'s name that can be no program\'s name is a label', G7, [['twice-n', @(true)]]),
    cp_m(wrong, false, M6), cp_m(same, true, M7),
    cp_campaign(stopped, [name-stopped, review- @(false), tasks-[M6, M7]], [fail_fast(true)], Q6), cp_rows(Q6, tasks, [arm, kind, runs], G6),
    check('an M task that did not run is one of arm M', G6, [[m, m, 1], [m, m, 0]]),
    cp_campaign(twice, [name-twice, repeat-2, review- @(false), tasks-[M7]], [], _), cp_path('twice/campaign.json', F8),
    cp_campaign(once, [name-once, review- @(false), tasks-[M7]], [baseline(F8)], Q8),
    cp_get(Q8, [baseline, tasks, 1, pass_rate_delta], A8), cp_get(Q8, [baseline, totals, pass_rate], B8),
    check('one run of one against two of two: the rate is the same', A8-B8, 0-0),
    cp_text_in(once, 'campaign.md', T9), has('campaign.md says so', 'pass_rate against it: 0.', T9),
    cp_path('once/runs/run-1/task-1/tests.json', F12), cp_read(F12, J12), cp_reviewed(once, V12), cp_put(J12, pass, @(false), K12), json_codes(K12, C12), write_file_from_codes(F12, C12), cp_reviewed(once, W12),
    check('a row of arm M is held to the result of its test, as one of arm E is to its report', V12-W12, accepted-rejected),
    %% a test that passes at its first run alone
    cp_path('mixed.count', F10), cp_quoted(F10, QF10), atomic_list_concat(['echo x >> ', QF10, '; test $(wc -l < ', QF10, ') -eq 1'], C10),
    cp_campaign(mixed, [name-mixed, repeat-2, tasks-[json([kind-prompt, name-double, prompt-'double(n: int) -> int: twice n.', method-plan, repairs-0, targets-[python], sheets-S3, test_cmd-C10])]], [], Q10),
    cp_rows(Q10, rows, [review_verdict], G10), cp_rows(Q10, tasks, [passed_runs, review_verdict], H10), cp_reviewed(mixed, V10),
    check('two runs with two verdicts: the task\'s verdict is not the first one\'s', [G10, H10, V10], [[[accepted], [rejected]], [[1, mixed]], accepted]).

%% a row of a campaign made before rows had attempts and test_repairs
cp_old_row(Arm, Verdict, Failed, Accepted,
           json([index-1, repeat-1, arm-Arm, name-double, kind-prompt, pass- @(true), accepted-Accepted, review_verdict-Verdict,
                 review_failed-Failed, review_findings-[], test_pass- @(true), proof_pass- @(true), execution_pass- @(true),
                 cases_right-1, cases_total-1, calls-1, prompt_tokens-10, completion_tokens-5, model_seconds-1, total_seconds-1, artifacts-x])).

%% ---- inputs that no run can use -----------------------------------------------------

%% None of them may fail in silence, or run with other rules than those asked for.
cp_wrong_inputs :-
    section('what is said of an input that no run can use'),
    cp_numbers(Bank), cp_read(Bank, B), cp_get(B, [tasks], [json(T1)|Ts]), select(category-_, T1, T2), cp_put(B, tasks, [json(T2)|Ts], B2), cp_write('no_category.json', B2, F2),
    cp_write('list.json', [], F3), cp_m(a, true, A4), cp_stubs([stub('task a', m_codegen, 'x = 1\n')]),
    cp_suite(wrong, F2, [action(list)], Q1), cp_suite(wrong, F3, [action(list)], Q2), cp_suite(wrong, Bank, [action(report), campaign(F3)], Q3),
    cp_suite(wrong, Bank, [action(export), repeat('3')], Q4), cp_suite(wrong, Bank, [action(export), test_repairs(-1)], Q5), cp_campaign(wrong, [name-wrong, repeat-'3', review- @(false), tasks-[A4]], [], Q6),
    cp_campaign(wrong, [name-wrong, review- @(false), tasks-[A4]], [only([a, b])], Q7),
    findall(E, ( member(Q, [Q1, Q2, Q3, Q4, Q5, Q6, Q7]), ( Q = raised(bs_error(E)) -> true ; cp_get(Q, [error], E) ) ), G),
    check('the cause is named', G, ['benchmark task double needs a category, a prompt and an entry', 'benchmark task bank is not readable JSON', 'campaign file is not readable JSON',
                                    'repeat must be an integer, at least 1', 'test_repairs must be an integer, at least 0', 'campaign repeat must be an integer, at least 1',
                                    'campaign has no task named b (only/skip)']),
    cocolog_run('-s coding/workflow/bugyguard_bench.pl 2>&1', T10, E10), check('the command with no suite ends with 1', E10, 1), has('and says what it needs', 'usage error: --file FILE is required', T10),
    cp_write('wrong.json', json([name-wrong, review- @(false), tasks-[A4]]), F8), cp_quoted(F8, QF8), cp_quoted(F3, QF3),
    atomic_list_concat(['-s coding/workflow/bugyguard_bench.pl -- --no-history --file ', QF8, ' --out ', QF3, ' 2>&1'], A8), cocolog_run(A8, T8, E8),
    check('a directory that cannot be written: the command ends with 1', E8, 1), has('and says so', 'error: the campaign directory cannot be written', T8),
    cocolog_run('-s coding/workflow/bugyguard_master.pl -- --action all 2>&1', T9, E9), check('an action that is none: the command ends with 1', E9, 1),
    has('and names those that are', 'error: action must be list, export, validate or run', T9).

%% ---- a field that does not read -----------------------------------------------------

%% Read as its default, each of these would change with no word what the campaign does: no
%% review, no hidden test, no campaign to resume, every task where a few were asked for.
cp_wrong_fields :-
    section('a field of a campaign that does not read'),
    cp_stubs([stub('task a', m_codegen, 'x = 1\n')]), cp_m(a, true, A), A = json(As),
    findall(E, ( member(K-V, [review-maybe, review-1, fail_fast-'True', cache-auto, manifest-2, only-3, skip-[7], baseline-5, resume-[x], name-7]),
                 cp_campaign(fields, [K-V, tasks-[A]], [], Q), cp_get(Q, [error], E) ), G1),
    check('each is refused by its name', G1,
          ['campaign: "review" must be true or false, not maybe', 'campaign: "review" must be true or false, not 1', 'campaign: "fail_fast" must be true or false, not True',
           'campaign: "cache" must be true or false, not auto', 'campaign: "manifest" must be true or false, not 2',
           'campaign: "only" must be a list of names, or a text with commas between them', 'campaign: "skip" must be a list of names, or a text with commas between them',
           'campaign: "baseline" must be a text, and not 5', 'campaign: "resume" must be a text, and not [x]', 'campaign: "name" must be a text, and not 7']),
    findall(E, ( member(K-V, [test_cmd-[false], test_cmd-5, test_timeout-'500', test_timeout- -5, kind-5, language-[c]]),
                 cp_without(K, As, Bs), cp_campaign(task_fields, [name-fields, tasks-[json([K-V|Bs])]], [], Q), cp_get(Q, [error], E) ), G2),
    check('and so is each of a task', G2,
          ['campaign task: "test_cmd" must be a text, and not [false]', 'campaign task: "test_cmd" must be a text, and not 5', 'campaign task: "test_timeout" must be a whole number above 0, and not 500',
           'campaign task: "test_timeout" must be a whole number above 0, and not -5', 'campaign task: "kind" must be a text, and not 5', 'campaign task: "language" must be a text, and not [c]']),
    cp_campaign(others, [name-others, review- @(false), path-[a], language-json([a-1]), tasks-[A, json([kind-'repo-task', id-'R-9', repo-'/no/such', path-[a], test_cmd-[x]])]], [], Q0), cp_rows(Q0, rows, [name, pass], G0),
    check('a name that is no field of the object is passed over, and a repository task reads its own', G0, [[a, @(true)], ['R-9', @(false)]]),
    cp_read_in('others/runs/run-1/task-2', 'task.json', J0), cp_get(J0, [error], E0), has('whose report names the field', 'test_cmd', E0),
    cp_numbers(Bank), findall(W, ( member(O, [review(maybe), manifest(1), cache(auto), fail_fast('True')]), cp_suite(switches, Bank, [action(list), O], Q1), ( Q1 = raised(bs_error(W)) -> true ; W = taken ) ), G1b),
    check('so is a switch that a suite is given', G1b, ['review must be true or false', 'manifest must be true or false', 'cache must be true or false', 'fail_fast must be true or false']),
    cp_campaign(bad_path, [name-bad_path, tasks-[json([kind-prompt, prompt-'double(n: int) -> int: twice n.', paths-json([python-'../x.py'])])]], [], _), cp_read_in('bad_path/runs/run-1/task-1', 'report.json', J1), cp_get(J1, [error], E1),
    check('a path that is refused is an error in words', E1, 'target path must be a safe relative path: ../x.py'),
    %% a command of blanks is no test: one arm would pass without it, and the other would not
    cp_pair(blank, 'double it', [test_cmd-'  ', paths-json([python-'solution.py'])], P3), cp_campaign(blank, [name-blank, review- @(false), tasks-[P3]], [], Q3), cp_get(Q3, [error], E3),
    check('a pair whose test command is blank has none', E3, 'pair task requires "test_cmd"'),
    cp_write('filtered.json', json([name-filtered, only-[a], tasks-[A, json([kind-m, name-b, prompt-'task b', test_cmd-true])]]), F5), cp_quoted(F5, QF5), cp_path(filtered, D5), cp_quoted(D5, QD5),
    atomic_list_concat(['-s coding/workflow/bugyguard_bench.pl -- --file ', QF5, ' --out ', QD5, ' --no-history 2>&1'], A5), cocolog_run(A5, T5, _), has('a filter of the campaign\'s own file is said on the screen', 'filters: only=[a] skip=[]', T5),
    Null = @(null), cp_sheet(double, 'n * 2', [2-4, 0-0], S4),
    cp_campaign(nulls, [name-nulls, review-Null, repeat-Null, min_pass_rate-Null, only-Null, baseline-Null, manifest-on, tasks-[
        json([kind-m, name-a, prompt-'task a', path-Null, language-Null, test_timeout-Null, test_cmd-'grep -q "^x = 1$" solution.py']),
        json([kind-prompt, name-double, prompt-'double(n: int) -> int: twice n.', method-plan, repairs-Null, targets-[python], sheets-S4, test_cmd-Null])]], [], Q4),
    cp_rows(Q4, rows, [name, pass, review_verdict], G4), cp_path('nulls/manifest.json', F4), ( exists_file(F4) -> H4 = sealed ; H4 = none ),
    check('a field that is null is not given, and the text on is true', G4-H4, [[a, @(true), not_applicable], [double, @(true), accepted]]-sealed).

%% ---- the name of a task -------------------------------------------------------------

cp_task_names :-
    section('the name of a task is the label of its rows, and no more'),
    cp_sheet(double, 'n * 2', [2-4, 0-0], S), Test = 'python3 -B -c "from double import double; assert double(2) == 4"',
    findall(json(Ps), ( member(N, [[], [name-double], [name-'twice-n'], [name-'Two sum | 2']]),
                        append([kind-prompt|N], [prompt-'double(n: int) -> int: twice n.', method-plan, repairs-0, targets-[python], sheets-S, test_cmd-Test], Ps) ), Ts),
    cp_campaign(labels, [name-labels, review- @(false), tasks-Ts], [], Q1), cp_rows(Q1, rows, [name, pass], G1),
    check('a label that can be no program\'s name leaves the program in the file of its function', G1,
          [[double, @(true)], [double, @(true)], ['twice-n', @(true)], ['Two sum | 2', @(true)]]),
    cp_numbers(Bank), cp_read(Bank, B), cp_get(B, [tasks, 1], T1), cp_put(T1, category, 'a | b', T2), cp_put(B, tasks, [T2], B2), cp_write('bar.json', B2, F2),
    cp_answers(['double'-'n * 2']), cp_suite(bar, F2, [action(run), repairs(0), review(false)], _), cp_text_in(bar, 'report.md', T3),
    findall(x, sub_atom(T3, _, _, _, '| a \\| b |'), Xs3), length(Xs3, N3),
    check('a category with a bar is one cell in the two tables that name it', N3, 2).

%% ---- a task in a repository ---------------------------------------------------------

cp_repository_rows :-
    section('the rows of a repository task'),
    cp_path(repository, R), cp_quoted(R, QR),
    atomic_list_concat(['git init -q ', QR, ' && cd ', QR, ' && echo x > README.md && git add -A && git -c user.name=t -c user.email=t@localhost commit -qm first'], C), shell(C, _, E),
    check('a repository was made', E, 0),
    cp_sheet(double, 'n * 2', [2-4, 0-0], S),
    Own = [kind-'repo-task', repo-R, name-double, prompt-'double(n: int) -> int: twice n. Input range: n is between -1000 and 1000.', method-plan, targets-[python],
           test_cmd-'python3 -B -c "from double import double; assert double(2) == 4"'],
    Spec = [name-no_id, review- @(false), tasks-[json([sheets-S|Own])]],
    cp_campaign(no_id, Spec, [], Q2), cp_rows(Q2, rows, [name, pass], G2), cp_path('no_id/campaign.json', F2), cp_campaign(no_id_again, Spec, [resume(F2), only(['task-1'])], Q3), cp_used(Q3, U3),
    check('a task with no id has one name for its rows, for a filter and for a resume', G2-U3, [['task-1', @(true)]]-(1-0)),
    retractall(reason_live_stub(_, _, _)), cp_campaign(no_facts, [name-no_facts, review- @(false), tasks-[json(Own)]], [], Q4), cp_rows(Q4, rows, [pass, no_reply], G4),
    atom_concat(R, '/edit.txt', F5), cp_codes(F5, 'x'), cp_campaign(dirty, [name-dirty, review- @(false), tasks-[json(Own)]], [], Q5), cp_stubs([]), cp_rows(Q5, rows, [pass, no_reply], G5),
    check('where no model is set, a task that wants its facts got no answer; one that is refused asked nobody', G4-G5, [[@(false), @(true)]]-[[@(false), @(false)]]),
    %% the task is refused, and writes no file into the repository itself
    delete_file(F5), cp_campaign('repository/inside', [name-inside, review- @(false), tasks-[json([sheets-S|Own])]], [], Q6), cp_rows(Q6, rows, [pass, source], G6),
    cp_read_in('repository/inside/runs/run-1/task-1', 'report.json', J6), cp_get(J6, [error], E6),
    check('a task whose campaign writes into its repository is a failed row', G6, [[@(false), none]]), has('and its report says why', 'dry_run requires a clean repository', E6),
    %% a task that writes into the repository, killed after its tests: the directory has the only copy of what it replaced
    Direct = json([id-'T', objective-'replace a file', sheets-S, replace- @(true), dry_run- @(false), review_gate- @(false)|Own]), atom_concat(R, '/double.py', F7), Mine = '# mine\n', At_work = [pass- @(false), error-'the run has not ended'],
    cp_codes(F7, Mine), cp_campaign(killed_task, [review- @(false), tasks-[Direct]], [], _), cp_path('killed_task/runs/run-1/task-1', D7), rt_take_out_dir(D7, At_work), cp_campaign(killed_task, [review- @(false), tasks-[Direct]], [], Q7),
    cp_codes(F7, Mine), cp_path(killed_here, D8), workflow_repo_task_run(Direct, [out(D8), history_file(off), cache(off)], _), rt_take_out_dir(D8, At_work), cp_campaign(killed_here, [review- @(false), tasks-[Direct]], [], Q8), cp_get(Q7, [pass], P7), cp_get(Q8, [pass], P8),
    cp_text_in(killed_task, 'runs/run-1/task-1.bak/tasks/task-1/backup/double.py', T7), cp_text_in(killed_here, 'tasks/task-1/backup.bak/double.py', T8),
    check('a campaign keeps the text that a killed task replaced, in its own directory and in that of the task', [P7, T7, P8, T8], [@(true), Mine, @(true), Mine]).

%% ---- a directory with files of the user ---------------------------------------------

cp_user_files :-
    section('a directory that holds files of somebody else'),
    cp_stubs([stub('task a', m_codegen, 'x = 1\n')]), cp_m(a, true, A), cp_numbers(Bank), cp_answers(['double'-'n * 2']), cp_path('one/campaign.json', Old),
    findall(Said, ( nth1(I, ['campaign.json', 'campaign.md', 'rows.jsonl', 'runs/run-1/task-1/data.txt'], N), cp_user_file(campaign, I, N, D, F),
                    cp_campaign(D, [name-x, review- @(false), tasks-[A]], [], Q), cp_get(Q, [error], E), cp_said(E, D, F, Said) ), G1),
    check('a campaign is refused there, and writes over none of them', G1,
          ['campaign.json'-kept, 'campaign.md'-kept, 'rows.jsonl'-kept, runs-kept]),
    findall(Said, ( nth1(I, [export-'suite.json', list-'summary.json', report-'report.md', run-'report.json', run-'campaign.md', export-'tests/double.py'], W-N), cp_user_file(suite, I, N, D, F),
                    cp_suite(D, Bank, [action(W), id(double), repairs(0), review(false), campaign(Old)], Q), ( Q = raised(bs_error(E)) -> true ; E = Q ), cp_said(E, D, F, Said) ), G2),
    check('so is each action of a suite', G2,
          ['suite.json'-kept, 'summary.json'-kept, 'report.md'-kept, 'report.json'-kept, 'campaign.md'-kept, 'tests/double.py'-kept]),
    cp_suite(own, Bank, [action(export), id(double)], _), cp_suite(own, Bank, [action(run), id(double), repairs(0), review(false)], Q3), cp_suite(own, Bank, [action(run), id(double), repairs(0), review(false)], Q4),
    cp_gets(Q3, [e_accepted, m_accepted], G3), cp_gets(Q4, [e_accepted, m_accepted], G4), check('a directory of its own can be used again', G3-G4, [1, 1]-[1, 1]).

%% a directory with one file of the user
cp_user_file(Kind, I, Name, Dir, File) :-
    format(atom(Dir), 'user/~w ~d', [Kind, I]), cp_path(Dir, D), atomic_list_concat([D, '/', Name], File),
    file_directory_name(File, Up), make_directory_path(Up), cp_codes(File, 'the text of somebody else').

%% what the refusal names, and what became of the file: kept, and alone there as before
cp_said(Error, Dir, File, Named-Left) :-
    (   atom(Error), atom_concat('out holds ', R, Error), sub_atom(R, B, _, 0, ', which this tool did not write: name another directory') -> sub_atom(R, 0, B, _, Named)
    ;   atom(Error) -> Named = Error ; Named = 'no refusal' ),
    cp_path(Dir, D), directory_files(D, Ns), findall(N, ( member(N, Ns), \+ memberchk(N, ['.', '..']) ), There), cp_text(File, T),
    ( T \== 'the text of somebody else' -> Left = lost ; There = [_] -> Left = kept ; Left = There ).

%% ---- what a full disk, a stop or an earlier version left -----------------------------

%% None of these files is somebody else's: the next run goes on there.
cp_left_files :-
    section('a directory as a full disk, a stopped run or an earlier version leaves it'),
    cp_stubs([stub('task a', m_codegen, 'x = 1\n')]), cp_m(a, true, A), cp_numbers(Bank), cp_path('one/campaign.json', Old),
    Spec1 = [name-cut, review- @(false), tasks-[A]], cp_path('cut/rows.jsonl', R1),
    cp_campaign(cut, Spec1, [], _), cp_cut(cut, 'campaign.json', ['campaign.md']), cp_campaign(cut, Spec1, [resume(R1)], Q1), cp_used(Q1, U1),
    check('a campaign whose report a full disk cut is resumed in its directory', U1, 1-0),
    findall(N-S, ( member(W-N-Later, [list-'summary.json'-[], export-'suite.json'-['summary.json'], report-'report.json'-['report.md', 'summary.json']]), atom_concat('cut ', W, D),
                   cp_suite(D, Bank, [action(W), id(double), campaign(Old)], _), cp_cut(D, N, Later),
                   cp_suite(D, Bank, [action(W), id(double), campaign(Old)], Q), ( Q = json(_) -> S = goes_on ; S = Q ) ), G2),
    check('so does each action of a suite go on beside a file that was cut', G2, ['summary.json'-goes_on, 'suite.json'-goes_on, 'report.json'-goes_on]),
    cp_sheet(double, 'n * 2', [2-4, 0-0], S3),
    Spec3 = [name-older, review- @(false), tasks-[json([kind-prompt, name-double, prompt-'double(n: int) -> int: twice n.', method-plan, repairs-0, targets-[python], sheets-S3])]],
    cp_campaign(older, Spec3, [], _), cp_gone(older, ['campaign.json', 'campaign.md', 'rows.jsonl']), cp_campaign(older, Spec3, [], Q3), cp_get(Q3, [pass], P3),
    check('a campaign before 3.1.0 that was stopped has its runs/ alone: another one goes on there', P3, @(true)).

%% the file as a full disk leaves it, which takes none of those that come Later
cp_cut(Dir, Name, Later) :-
    cp_text_in(Dir, Name, T), atom_length(T, N), Half is N // 2, sub_atom(T, 0, Half, _, A),
    cp_path(Dir, D), atomic_list_concat([D, '/', Name], F), cp_codes(F, A), cp_gone(Dir, Later).

cp_gone(Dir, Names) :- forall(( member(N, Names), cp_path(Dir, D), atomic_list_concat([D, '/', N], F), exists_file(F) ), delete_file(F)).

%% ---- the keys -----------------------------------------------------------------------

%% A program that a model wrote is run by these two commands. What it prints stands in
%% the result, which is a file to keep.
cp_no_key :-
    section('no program of arm M finds a key'),
    Key = 'a-made-up-key', cp_path('key.pl', F), cp_path(key_c, D), cp_quoted(F, QF), cp_quoted(D, QD),
    format(atom(S), ':- assertz(~q).', [reason_live_stub(' ', m_codegen, '#include <stdio.h>\n#include <stdlib.h>\nint main(void) { const char *k = getenv("REASON_LIVE_KEY"); puts(k ? k : "no key"); return 0; }\n')]),
    fixture(F, [':- use_module(library(reasoning/live)).', ':- use_module(\'coding/workflow/bench_m.pl\').', S]),
    atomic_list_concat(['-s ', QF, ' -- --out ', QD, ' 2>&1'], Args), cp_with('REASON_LIVE_KEY', Key, cocolog_run(Args, _, _)),
    cp_text_in(key_c, 'result.json', T1), ( sub_atom(T1, _, _, _, Key) -> G1 = key ; G1 = none ), has('the program ran', 'no key', T1),
    check('nor does the result hold one', G1, none),
    cp_lines(['import os', 'open("seen.txt", "w").write(os.environ.get("REASON_LIVE_KEY", "none"))', 'def triangle_kind(a, b, c):', '    return 0'], Py),
    cp_lines(['#include <stdio.h>', '#include <stdlib.h>', 'long long triangle_kind(long long a, long long b, long long c) {', '    const char *k = getenv("REASON_LIVE_KEY");',
              '    FILE *f = fopen("seen.txt", "w"); fputs(k ? k : "none", f); fclose(f); return 0; }'], C),
    cp_lines(['triangle_kind(_, _, _, 0) :- ( getenv(\'REASON_LIVE_KEY\', K) -> true ; K = none ), atom_codes(K, Cs), write_file_from_codes(\'seen.txt\', Cs).'], Co),
    cp_path(key_plan, D2), cp_with('REASON_LIVE_KEY', Key, cp_plan_m_run(Py, C, Co, D2, _, _)),
    findall(L-T, ( member(L, [python, c, cocolog]), atom_concat(L, '/seen.txt', N), cp_text_in(key_plan, N, T) ), G2),
    check('the programs in the three languages see none', G2, [python-none, c-none, cocolog-none]).

%% ---- the directory of a program of arm M --------------------------------------------

%% These three commands took the files of somebody else for their own, and one ran the
%% model's program where the command stands.
cp_their_files :-
    section('the files of somebody else, and those of the model''s program'),
    cp_path('made.pl', F1), cp_path(made_c, D1), cp_quoted(F1, QF1), cp_quoted(D1, QD1),
    format(atom(S1), ':- assertz(~q).', [reason_live_stub(' ', m_codegen, '#include <stdio.h>\nint main(void) { FILE *f = fopen("cp_made_by_a_model.txt", "w"); fputs("made", f); fclose(f); return 0; }\n')]),
    fixture(F1, [':- use_module(library(reasoning/live)).', ':- use_module(\'coding/workflow/bench_m.pl\').', S1]),
    atomic_list_concat(['-s ', QF1, ' -- --out ', QD1, ' 2>&1'], A1), cocolog_run(A1, _, _), cp_text_in(made_c, 'cp_made_by_a_model.txt', T1),
    ( exists_file('cp_made_by_a_model.txt') -> G1 = here, delete_file('cp_made_by_a_model.txt') ; G1 = none ),
    check('what the program writes stays in the directory of its run', T1-G1, made-none),
    cocolog_run(A1, _, _), cp_read_in(made_c, 'result.json', J1), cp_get(J1, [task], K1), check('a second run may have that directory', K1, mvccs),
    cp_triangle(python, Py), cp_path(older_plan, D3), cp_plan_m_run(Py, none, none, D3, _, _),
    findall(S3, ( member(Dir3-T3-Run3, [made_c-Tm-cocolog_run(A1, Tm, _), older_plan-Tp-cp_plan_m_run(Py, none, none, D3, Tp, _)]), member(Gone3, [['bench.json'], ['bench.json', 'result.json', 'summary.json']]),
                  cp_gone(Dir3, Gone3), call(Run3), ( sub_atom(T3, _, _, _, 'pass=') -> S3 = goes_on ; S3 = T3 ) ), G3),
    check('so may one of an earlier version, which wrote no bench.json, also one that was stopped', G3, [goes_on, goes_on, goes_on, goes_on]),
    forall(member(Cmd-Dir-File, ['bench_m.pl'-taken_m-'result.json', 'bench_plan_m.pl'-taken_plan-'c/model.c', 'bench.pl -- --tasks running_max'-taken_domains-'summary.json']),
           ( atomic_list_concat([Dir, '/', File], N2), cp_path(N2, F2), cp_path(Dir, D2), cp_quoted(D2, QD2), file_directory_name(F2, P2), make_directory_path(P2), fixture(F2, ['the text of somebody else']),
             ( sub_atom(Cmd, _, _, _, ' -- ') -> Dash = ' --out ' ; Dash = ' -- --out ' ),
             atomic_list_concat(['-s coding/workflow/', Cmd, Dash, QD2, ' 2>&1'], A2), cocolog_run(A2, T2, E2), cp_text(F2, Left2),
             ( sub_atom(T2, _, _, _, File) -> Named2 = named ; Named2 = T2 ), atomic_list_concat(['a file of somebody else is not written over: ', File], L2),
             check(L2, E2-Named2-Left2, 1-named-'the text of somebody else\n') )).

%% ---- the directory of a command that is given none ----------------------------------

cp_new_directories :-
    section('the directory of a command that is given none'),
    cp_tree(Dir), cp_tree_runs(Dir, None),
    findall(E, ( member(A, ['bugyguard_suite.pl -- --list', 'bugyguard_suite.pl -- --id no_such_task', 'bugyguard_suite.pl -- --report --campaign /no/such.json',
                            'bench_m.pl -- --task no_such_task', 'bench_plan_m.pl -- --task no_such_task']), cp_tree_run(Dir, A, E) ), Es), cp_tree_runs(Dir, Ns1),
    check('a list makes none, and so does a start that is refused', [None, Es, Ns1], [[], [0, 1, 1, 1, 1], []]),
    forall(( member(A, ['bench_m.pl -- --task sum_even', 'bench_plan_m.pl -- --task triangle_kind']), member(_, [1, 2]) ), cp_tree_run(Dir, A, _)), cp_tree_runs(Dir, Ns2),
    findall(K, ( member(K, ['m-sum_even-', 'plan-m-triangle_kind-']), member(N, Ns2), atom_concat(K, _, N) ), Ks),
    check('two runs of a program of arm M have two', Ks, ['m-sum_even-', 'm-sum_even-', 'plan-m-triangle_kind-', 'plan-m-triangle_kind-']),
    forall(member(_, [1, 2]), cp_tree_run(Dir, 'goals-amd/class_backend_runner.pl -- --ids btree_master --backends python', _)), cp_tree_runs(Dir, Ns3),
    findall(x, ( member(N3, Ns3), atom_concat('class-backends-', _, N3) ), Cs3), length(Cs3, C3),
    check('so have two of the class backends, whose recorded run stays as it is', C3, 2).

%% Such a directory is below coding/workflow/runs of the place where the command stands:
%% this one is a tree of links to the repository, with a runs/ of its own.
cp_tree(Dir) :-
    cp_path(tree, Dir), cp_quoted(Dir, D), root(Root), cp_quoted(Root, R),
    atomic_list_concat(['links() { for f in "$1"/*; do [ "${f##*/}" = "$2" ] || ln -s "$f" .; done; }; mkdir -p ', D, '/coding/workflow && cd ', D, ' && links ', R,
                        ' coding && cd coding && links ', R, '/coding workflow && cd workflow && links ', R, '/coding/workflow runs'], C), shell(C, _, 0).

cp_tree_run(Dir, Args, Exit) :-
    cocolog(B), cp_quoted(B, Q), cp_quoted(Dir, D),
    atomic_list_concat(['cd ', D, ' && ', Q, ' -s coding/workflow/', Args, ' 2>&1'], C), shell(C, _, Exit).

cp_tree_runs(Dir, Names) :-
    atom_concat(Dir, '/coding/workflow/runs', Runs),
    ( exists_directory(Runs) -> directory_files(Runs, Ns) ; Ns = [] ),
    findall(N, ( member(N, Ns), \+ memberchk(N, ['.', '..']) ), Names).

%% ---- the endpoint -------------------------------------------------------------------

%% A child process loads the endpoint, and answers two requests and one that it refuses.
cp_endpoint_routes :-
    section('the endpoint\'s routes for a suite and a campaign'),
    cp_numbers(Bank), cp_path(routes, D), cp_path('routes.pl', F),
    fixture(F, [':- use_module(\'coding/endpoint/httpd_core.pl\').', ':- use_module(library(reasoning/live)).', ':- use_module(library(json)).',
                ':- assertz(reason_live_stub(\'double(n: int)\', m_codegen, \'def double(n):\\n    return n * 2\\n\')).',
                'main :- current_prolog_flag(argv, [_, D, B]), setenv(\'CODING_ENDPOINT_CODE_DIR\', D), setenv(\'REASON_LIVE_MODEL\', \'model-alpha\'),',
                '    ep_suite_run(json([action-run, suite_file-B, id-double, repairs-0, test_repairs-1, review- @(false)]), R1),',
                '    catch(( ep_suite_run(json([action-export, suite_file-B, repeat-\'3\']), _) -> R2 = taken ; R2 = failed ), bs_error(R2), true),',
                '    ep_bench_run(json([name-x, review- @(false), tasks-[json([kind-m, name-a, prompt-\'double(n: int)\', test_cmd-true])]]), R3),',
                '    json_codes([R1, R2, R3], Cs), atom_codes(A, Cs), write(A), nl.']),
    cp_quoted(F, QF), cp_quoted(D, QD), cp_quoted(Bank, QB), atomic_list_concat(['-s ', QF, ' -- ', QD, ' ', QB, ' 2>/dev/null'], Args), cocolog_run(Args, T1, _),
    ( catch(json_parse(T1, J), _, fail) -> true ; J = [] ), cp_get(J, [1, suite_file], F2), ( atom(F2) -> cp_read(F2, S2) ; S2 = none ), cp_get(S2, [tasks, 1, test_repairs], R2),
    check('test_repairs of the request is in the suite that runs', R2, 1),
    cp_get(J, [1, model, model], M3), cp_get(J, [3, model, model], N3), check('both replies name the model', M3-N3, 'model-alpha'-'model-alpha'),
    cp_get(J, [1], J4), cp_gets(J4, [ok, e_accepted, e_answered, m_accepted, m_answered, test_repairs, bank_version], G4), check('the suite\'s reply has what its rates are made of', G4, [@(true), 1, 1, 1, 1, 1, t1]),
    cp_get(J, [2], R5), check('a number that is a text is refused', R5, 'repeat must be an integer, at least 1').

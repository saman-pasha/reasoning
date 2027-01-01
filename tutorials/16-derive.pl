%% The reasoning tutorial 16 -- method B: the reasoning finds the functions
%% a task needs, and what each one does, asking a model one concept at a
%% time.
%%
%% TIER 2: `use_module(library(reasoning/coding/plan/derive))', over the
%% fact sheet of lesson 15 (coding/plan/sheet.pl), the IR and its
%% reference (coding/ir/program.pl) and the writers of coding/compiler/.
%% The model here is a STUB (reason_live_stub/3): no call leaves the
%% machine.
%%
%%     cocolog -s tutorials/16-derive.pl
%%
%% TWO METHODS (since 2.8.0). In lesson 15 (method A, program_plan/3) the
%% model is asked for the whole design at once: the sheets of every
%% function the task needs. In method B (program_derive/3) the REASONING
%% finds the functions. It keeps an AGENDA of concepts and asks the model
%% about one concept at a time: what it MEANS, in a sentence of a fixed
%% form, its range, the inputs it refuses, and facts about it. A call in a
%% definition of a name that no concept is yet is a new concept: the
%% reasoning puts it on the agenda and asks about it next, saying where it
%% is used and what is known already. The model gives knowledge; the
%% reasoning decides what to ask, in what order, and when it knows enough.
%%
%% THE FORM OF A SENTENCE IS THE TEMPLATE. `the number of d from 1 to n
%% such that C' is a count; `the sum of E for i from A to B' a fold;
%% `Start with ... While ... H is E.' an iteration; `E1 when C1, ..., and
%% E otherwise' cases, each value a formula or (since 2.21.0) one of the
%% other forms. English words for the signs (`is greater than', `plus')
%% are read as the signs.
%%
%% THE CHECK. When the agenda is empty, each concept becomes a fact sheet,
%% and the sheets the program, as in lesson 15: the facts are run by the
%% reference and the edges of the ranges are run. A fault goes back to the
%% concept it names, which is asked again with the fault said in a
%% sentence.
%%
%% THE PROBE (since 2.9.0). The check holds what the facts hold, and no
%% more. Once it passes, the reasoning makes BIGGER inputs of the task's
%% function than any fact's, asks the model for their outcomes, and runs
%% the program on them. Where one differs, it walks the calls the program
%% made and asks the model what each should give, first wrong call first,
%% down to the concept whose outcome is wrong while its own calls' are
%% right. That concept takes the fact and is asked again. Sections 2 to 5
%% turn the probe off (probes(0)); section 6 shows it.
%%
%% THE REASONING'S OWN DEFINITIONS (since 2.10.0). The model's facts are
%% data: after each answer the reasoning SEARCHES a definition from them
%% (coding/plan/infer.pl), smallest first, in the same sentence forms. The
%% first question also asks the OUTCOMES of the probe's inputs, which the
%% search never sees and which hold what it finds. Where the model's
%% definition does not read, the reasoning's takes its place and no repair
%% is asked; where it names new concepts and the outcomes hold the
%% reasoning's, the new concepts are never asked about. Sections 2 to 6
%% turn this off (infer(false)) to show 2.9.0's flow; section 7 shows it.
%%
%% ONE QUESTION A CYCLE (since 2.11.0). Each question asks the model to
%% define, in the same answer and after a line `CONCEPT: name', the new
%% concepts its definition names, and theirs: the reasoning reads each
%% part when its agenda comes to the concept, and asks nothing. The
%% repairs a check finds are asked in one question, and the walk of the
%% probe asks the outcomes of the traced calls in one question. Section 8
%% shows the first.
%%
%% A HELPER THE REASONING NAMES (since 2.12.0). Where no sentence of one
%% form holds the facts, the search tries a fold INSIDE a formula: it
%% names the fold a helper concept of its own, `sum_for_NAME' or
%% `count_for_NAME', with its facts worked out from the fold, and the
%% concept's sentence calls it. The model's own helper, which its
%% definition names, is never asked about. Section 9 shows it. The search
%% also finds a text or a list as a result: `the text of E for v from A
%% to B', `the list of E for v from A to B' (test/infer.pl).
%%
%% TWO FOLDS (since 2.13.0). The formula may hold two folds, each a
%% helper the reasoning names (`sum_for_NAME', `count_for_NAME'), or the
%% square of one; and a fold's formula of v may be of size 5. Section 10
%% shows two. A list of strings or of lists is a result the search finds
%% too (`the list of substring(s, v - 1, v) for v from 1 to len(s)').
%%
%% A FOLD OF A FOLD (since 2.14.0). A count or a sum over v may hold a
%% fold of v: the inner fold is a helper of one parameter the reasoning
%% names and defines (`count_for_count_primes(n) is the number of v from
%% 1 to n such that (n rem v) == 0'), and the concept counts the v whose
%% helper value is 2. Section 11 shows it. The search also finds three
%% folds, a list of floats or of lists of strings, and an iteration of
%% three states (test/infer.pl).
%%
%% THE CONCEPTS KNOWN, AND A LIBRARY OF THEM (since 2.15.0). Method B is
%% the default of the tools now. The search CALLS the concepts it knows:
%% `count_primes(n) is the number of v from 1 to n such that is_prime(v)'
%% is a count whose condition is a known concept's call. A LIBRARY keeps
%% the concepts of each program made (program_derive/3's library(File)):
%% a later task starts with them known, and its questions name none of
%% them. And program_compose/4 makes a program from facts and the library
%% with NO model: the model gave the knowledge once, and the reasoning
%% discovers, composes, builds and checks a program it never made before.
%% Section 12 shows it. The search also finds four folds, three folds for
%% a bool, a fold of a fold of two parameters (`count_for_totient(n, m)'),
%% an iteration of four states, and a text or a list as a state
%% (test/infer.pl).
%%
%% TWO CONCEPTS INVENTED TOGETHER (since 2.16.0). The search names two
%% helpers at once where the one's definition calls the other: a fold of
%% a fold of a fold. From thirteen facts of cumulative_prime_count alone,
%% with no model and no library, program_compose/4 finds `the sum of
%% count_for_NAME(v) for v from 1 to n', the middle helper `the number of
%% v from 1 to n such that count_2_for_NAME(v) == 2', and the inner one
%% `the number of v from 1 to n such that (n rem v) == 0' -- the primes
%% are the numbers of two divisors, and nobody told it so. Section 13
%% shows it. The search also calls a known concept on a bigger formula
%% (`is_prime(1 + (v * v))'), finds three cases of two conditions and an
%% accumulator along a window of three or four states (test/infer.pl).
%%
%% TWO FOLDS THAT SHARE A HELPER (since 2.17.0). From thirteen facts of
%% mean_prime alone (the mean of the primes up to n), with no model and
%% no library, program_compose/4 finds `sum_for_NAME(n) quot
%% count_for_NAME(n)': two helpers, the sum and the number of the v whose
%% divisors are two, and both call ONE third helper, the number of
%% divisors, which the program defines once. Section 14 shows it. The
%% search also finds a fold four folds deep (three helpers in a chain), a
%% known concept of two parameters on a bigger formula (`binomial(n + n,
%% n)'), four cases and a window that is not linear (test/infer.pl).
%%
%% ONE TASK'S FUNCTIONS SHARE THEIR CONCEPTS (since 2.24.0). With
%% known(Concepts), program_derive/3 starts with those concepts known, as
%% a library's are, and writes nothing; program_derive_concepts/1 gives
%% the concepts a program made reaches. So a second function of a task
%% calls the concepts the first made, and asks nothing of them: section 15
%% makes is_prime (two questions), then count_primes with one question.
%% The coding endpoint derives a task's functions so (derive_note.pl).
%%
%% Section 4 needs a python3 and a clang on the path.

:- use_module(library(reasoning/coding/plan/derive)).
:- use_module(library(reasoning/coding/plan/tasks)).
:- use_module(library(reasoning/coding/compiler/run)).
:- use_module(library(reasoning/coding/ir/program)).
:- use_module(library(reasoning/reason)).

main :-
    a_definition,
    a_concept_found,
    a_repair,
    written,
    the_task_cases,
    the_probe,
    own_definitions,
    one_question,
    a_helper,
    two_helpers,
    fold_of_fold,
    a_library,
    two_invented,
    a_shared_helper,
    concepts_given,
    retractall(reason_live_stub(_, _, _)),
    format("~ndone~n", []).

%% ---- 1. a definition in words -------------------------------------------------

%% The form of the sentence chooses the template; a call of a name that is
%% not in the formula language is a concept the reasoning must ask about.
a_definition :-
    dv_definition('count_divisors(n) is the number of d from 1 to n such that n rem d is 0.',
                  sig(count_divisors, [n-int], int), C1, K1, F1),
    must('the faults of the sentence', F1, []),
    must('the computation it gives', C1,
         json([kind-count, var-d, from-'1', to-n, where-'n rem d == 0'])),
    must('the concepts it needs', K1, []),
    dv_definition('is_prime(n) is n is greater than 1 and count_divisors(n) == 2.',
                  sig(is_prime, [n-int], bool), C2, K2, []),
    must('is_prime as a formula', C2, json([kind-formula, value-'n > 1 and count_divisors(n) == 2'])),
    must('the concept is_prime needs', K2, [count_divisors/1]),
    dv_definition('count_primes(n) is 0 when n < 2, and the number of v from 2 to n such that is_prime(v) otherwise.',
                  sig(count_primes, [n-int], int), C3, K3, F3),
    must('a case whose value is a count: no fault (since 2.21.0)', F3, []),
    must('the kind cases, each value its own computation', C3,
         json([kind-cases, cases-[json([when-'n < 2', computation-json([kind-formula, value-'0'])])],
               otherwise-json([kind-count, var-v, from-'2', to-n, where-'is_prime(v)'])])),
    must('the concept count_primes needs', K3, [is_prime/1]).

%% ---- 2. a concept the reasoning finds -----------------------------------------

%% The model is asked about is_prime alone. Its definition calls
%% count_divisors, which no one asked for: the reasoning asks about it
%% next, and then builds and checks the program.
lesson_stubs :-
    retractall(reason_live_stub(_, _, _)),
    lesson_stub('THE CONCEPT TO DEFINE:\nis_prime(n: int)', derive,
                ['DEFINITION: is_prime(n) is n is greater than 1 and count_divisors(n) == 2.',
                 'RANGE: n is from -10000 to 10000.',
                 'FACT: is_prime(1) is false.', 'FACT: is_prime(2) is true.',
                 'FACT: is_prime(9) is false.', 'FACT: is_prime(7919) is true.']),
    lesson_stub('THE CONCEPT TO DEFINE:\ncount_divisors, a concept', derive,
                ['SIGNATURE: count_divisors(n: int) -> int',
                 'DEFINITION: count_divisors(n) is the number of d from 1 to n such that n rem d is 0.',
                 'RANGE: n is from -10000 to 10000.',
                 'FACT: count_divisors(1) is 1.', 'FACT: count_divisors(12) is 6.',
                 'FACT: count_divisors(0) is 0.']).

lesson_stub(Key, Round, Lines) :-
    atomic_list_concat(Lines, '\n', Reply),
    assertz(reason_live_stub(Key, Round, Reply)).

lesson_program(P) :-
    lesson_stubs,
    plan_task(is_prime, _, Task, _),
    program_derive(Task, [name(lesson), probes(0), infer(false)], planned(P, _, _)).

a_concept_found :-
    lesson_stubs,
    plan_task(is_prime, _, Task, _),
    program_derive(Task, [name(lesson), probes(0), infer(false)], Result),
    (   Result = planned(_, Sheets, Log)
    ->  must('the questions the reasoning asked', Log,
             [round(derive(is_prime), []), round(derive(count_divisors), [])]),
        findall(F, member(sheet(F, _, _, _, _, _, _), Sheets), Fs),
        must('the functions of the program', Fs, [is_prime, count_divisors])
    ;   must('the program is made', Result, planned)
    ),
    dv_question(Task, [], w(count_divisors, 1, used(sig(is_prime, [n-int], bool),
                'is_prime(n) is n > 1 and count_divisors(n) == 2.')), none, U),
    (   sub_atom(U, _, _, _, 'count_divisors, a concept of 1 input(s), as this definition uses it:')
    ->  Said = yes
    ;   Said = U
    ),
    must('the question about count_divisors says where it is used', Said, yes).

%% ---- 3. a repair --------------------------------------------------------------

%% A fact that its definition does not give: the check says so, and the
%% concept is asked again with the sentence.
a_repair :-
    retractall(reason_live_stub(_, _, _)),
    Def = 'DEFINITION: Start with m = abs(n), s = 0. While m > 0, m becomes m quot 10, s becomes s + m rem 10. digit_sum(n) is s.',
    lesson_stub('THE CONCEPT TO DEFINE:\ndigit_sum(n: int)', derive,
                [Def, 'FACT: digit_sum(0) is 0.', 'FACT: digit_sum(12345) is 14.',
                 'FACT: digit_sum(-9223372036854775808) raises int_overflow.']),
    lesson_stub('YOUR LAST ANSWER', derive_repair,
                [Def, 'FACT: digit_sum(0) is 0.', 'FACT: digit_sum(12345) is 15.',
                 'FACT: digit_sum(-9223372036854775808) raises int_overflow.']),
    plan_task(digit_sum, _, Task, _),
    program_derive(Task, [name(lesson), probes(0), infer(false)], Result),
    (   Result = planned(P, _, Log)
    ->  findall(R, member(round(R, _), Log), Rs),
        %% the fact alone is asked for again first (since 3.1.0), and no
        %% second answer comes here: then the whole concept is asked for
        must('the rounds', Rs, [derive(digit_sum), check, derive_fact_fix(digit_sum), derive_repair(digit_sum)]),
        memberchk(round(check, [Fault]), Log),
        (   sub_atom(Fault, 0, _, _, 'example digit_sum(12345): the example says the value 14, and the sheet\'s formulas give the value 15 [candidate formula nodes in this computation: iterate state 1 (start) `abs(n)`')
        ->  Said = said
        ;   Said = Fault
        ),
        must('the fault, said, with the formulas it can come from', Said, said),
        program_call(P, digit_sum, [-909], O),
        must('digit_sum(-909)', O, value(18))
    ;   must('the program is made', Result, planned)
    ).

%% ---- 4. written ---------------------------------------------------------------

written :-
    lesson_program(P),
    Calls = [1-call(is_prime, [7919]), 2-call(is_prime, [1]), 3-call(is_prime, [10001])],
    Want = outcomes([1-value(true), 2-value(false), 3-raised(out_of_range)]),
    program_run(cocolog, P, Calls, R1),
    must('run as Cocolog', R1, Want),
    (   shell('command -v python3 >/dev/null', 0)
    ->  program_run(python, P, Calls, R2), must('run as Python', R2, Want)
    ;   show('python3', 'not on the path: skipped')
    ),
    (   shell('command -v clang >/dev/null', 0)
    ->  program_run(c, P, Calls, R3), must('run as C', R3, Want)
    ;   show('clang', 'not on the path: skipped')
    ).

%% ---- 5. the task's own cases --------------------------------------------------

the_task_cases :-
    lesson_program(P),
    plan_task_check(P, is_prime, Wrong),
    must('the cases of the task is_prime it gets wrong', Wrong, []).


%% ---- 6. the probe -------------------------------------------------------------

%% max_upto looks at xs[0], xs[i - 1] and xs[i] alone: right on every list
%% of three elements or fewer -- every fact -- and wrong past them. The
%% stub gives the running maxima of the probe's longer lists, and of the
%% max_upto calls running_max made on them; the repair gives the right
%% definition.
probe_stubs :-
    retractall(reason_live_stub(_, _, _)),
    lesson_stub('THE CONCEPT TO DEFINE:\nrunning_max(xs: list(int))', derive,
                ['DEFINITION: running_max(xs) is the list of max_upto(xs, i) for i from 0 to len(xs) - 1.',
                 'RANGE: xs is from 0 to 100.',
                 'FACT: running_max([]) is [].', 'FACT: running_max([3, 1, 4]) is [3, 3, 4].']),
    lesson_stub('THE CONCEPT TO DEFINE:\nmax_upto, a concept', derive,
                ['SIGNATURE: max_upto(xs: list(int), i: int) -> int',
                 'DEFINITION: max_upto(xs, i) is the greatest of xs[j] for j from abs(i - 1) to i, starting from xs[0].',
                 'RANGE: i is from 0 to 100.',
                 'FACT: max_upto([3, 1, 4], 2) is 4.', 'FACT: max_upto([7], 0) is 7.']),
    lesson_stub('YOUR LAST ANSWER', derive_repair,
                ['SIGNATURE: max_upto(xs: list(int), i: int) -> int',
                 'DEFINITION: max_upto(xs, i) is the greatest of xs[j] for j from 1 to i, starting from xs[0].',
                 'RANGE: i is from 0 to 100.',
                 'FACT: max_upto([3, 1, 4], 2) is 4.', 'FACT: max_upto([7], 0) is 7.']),
    Known = [c(running_max, sig(running_max, [xs-'list(int)'], 'list(int)'), '',
               def(json([]), [], [range(xs, 0, 100)],
                   [fact(running_max, [[]], value([])), fact(running_max, [[3, 1, 4]], value([3, 3, 4]))], [], ''))],
    dv_probe_calls(running_max, Known, Calls),
    findall(L, ( member(call(_, [Xs]), Calls), lesson_running_max(Xs, M),
                 format(atom(L), 'FACT: running_max(~w) is ~w.', [Xs, M]) ), PLs),
    lesson_stub('THE QUESTION:', derive_probe, PLs),
    findall(L, ( member(call(_, [Xs]), Calls), lesson_running_max(Xs, M), nth0(I, M, V),
                 format(atom(L), 'FACT: max_upto(~w, ~w) is ~w.', [Xs, I, V]) ), FLs),
    lesson_stub('THE QUESTION:', derive_fact, FLs).

lesson_running_max([], []).
lesson_running_max([X|Xs], [X|Ms]) :- lesson_running_max_(Xs, X, Ms).
lesson_running_max_([], _, []).
lesson_running_max_([X|Xs], M0, [M|Ms]) :- M is max(M0, X), lesson_running_max_(Xs, M, Ms).

the_probe :-
    probe_stubs,
    plan_task(running_max, _, Task, _),
    program_derive(Task, [name(lesson), infer(false)], Result),
    (   Result = planned(P, _, Log)
    ->  findall(R, ( member(round(R, _), Log), R \= derive_fact(_) ), Rs),
        must('the rounds, the questions about the calls aside', Rs,
             [derive(running_max), derive(max_upto), derive_probe(running_max), probe,
              located(max_upto), check, derive_repair(max_upto), probe]),
        memberchk(round(located(max_upto), [Said]), Log),
        show('the concept the walk found', Said),
        plan_task_check(P, running_max, Wrong),
        must('the cases of the task running_max it gets wrong', Wrong, [])
    ;   must('the program is made', Result, planned)
    ).

%% ---- 7. the reasoning's own definitions ----------------------------------------

%% Two answers, one question each. factorial: the model's sentence puts a
%% product inside a case's formula (`n * the product of ...'), which no
%% form reads -- a case's value may be a product, not a part of one; the
%% reasoning finds `the product of v for v from 1 to n' from the facts and
%% no repair is asked.
%% digit_sum: the model's sentence calls sum_of_digits, a new concept; the
%% reasoning finds an iteration from the facts, the outcomes of the probe's
%% inputs hold it, and sum_of_digits is never asked about.
own_definitions :-
    retractall(reason_live_stub(_, _, _)),
    lesson_stub('THE CONCEPT TO DEFINE:\nfactorial(n: int)', derive,
                ['REFUSES: it raises negative_input when n < 0.',
                 'DEFINITION: factorial(n) is 1 when n == 0, n * the product of v for v from 1 to n - 1 otherwise.',
                 'FACT: factorial(0) is 1.', 'FACT: factorial(1) is 1.', 'FACT: factorial(5) is 120.',
                 'FACT: factorial(10) is 3628800.', 'FACT: factorial(20) is 2432902008176640000.',
                 'FACT: factorial(21) raises int_overflow.', 'FACT: factorial(-1) raises negative_input.']),
    plan_task(factorial, _, T1, _),
    reason_live_stats_reset,
    program_derive(T1, [name(lesson), probes(0)], R1),
    reason_live_stats(S1), memberchk(calls-N1, S1),
    (   R1 = planned(P1, Sh1, L1)
    ->  findall(R-K, ( member(round(R, Fs), L1), length(Fs, K) ), Rs1),
        must('factorial: the rounds and their faults', Rs1, [derive(factorial)-1, infer(factorial)-0]),
        must('factorial: the questions', N1, 1),
        memberchk(sheet(factorial, _, _, _, C1, _, _), Sh1),
        show('the reasoning\'s computation', C1),
        plan_task_check(P1, factorial, W1),
        must('the cases of the task factorial it gets wrong', W1, [])
    ;   must('factorial is made', R1, planned)
    ),
    retractall(reason_live_stub(_, _, _)),
    dv_sig_probe_calls(sig(digit_sum, [n-int], int), Asked),
    findall(L, ( member(call(_, [X]), Asked), lesson_digit_sum(X, D),
                 format(atom(L), 'OUTCOME: digit_sum(~w) is ~w.', [X, D]) ), OLs),
    append(['DEFINITION: digit_sum(n) is sum_of_digits(abs(n)).',
            'FACT: digit_sum(0) is 0.', 'FACT: digit_sum(7) is 7.', 'FACT: digit_sum(123) is 6.',
            'FACT: digit_sum(9999) is 36.', 'FACT: digit_sum(-45) is 9.', 'FACT: digit_sum(1000) is 1.',
            'FACT: digit_sum(-9223372036854775808) raises int_overflow.'], OLs, Ls2),
    lesson_stub('THE CONCEPT TO DEFINE:\ndigit_sum(n: int)', derive, Ls2),
    plan_task(digit_sum, _, T2, _),
    reason_live_stats_reset,
    program_derive(T2, [name(lesson)], R2),
    reason_live_stats(S2), memberchk(calls-N2, S2),
    (   R2 = planned(P2, Sh2, L2)
    ->  findall(R, member(round(R, _), L2), Rs2),
        must('digit_sum: the rounds', Rs2, [derive(digit_sum), infer(digit_sum), probe]),
        must('digit_sum: the questions', N2, 1),
        findall(F, member(sheet(F, _, _, _, _, _, _), Sh2), Fs2),
        must('the functions of the program: no sum_of_digits', Fs2, [digit_sum]),
        plan_task_check(P2, digit_sum, W2),
        must('the cases of the task digit_sum it gets wrong', W2, [])
    ;   must('digit_sum is made', R2, planned)
    ).

%% ---- 8. one question a cycle --------------------------------------------------

%% Section 2's task, but the model's answer about is_prime also defines
%% count_divisors, after a line CONCEPT: count_divisors. The reasoning
%% reads the part when its agenda comes to count_divisors (round
%% given(count_divisors)): one question, where section 2 asked two.
one_question :-
    retractall(reason_live_stub(_, _, _)),
    lesson_stub('THE CONCEPT TO DEFINE:\nis_prime(n: int)', derive,
                ['DEFINITION: is_prime(n) is n is greater than 1 and count_divisors(n) == 2.',
                 'RANGE: n is from -10000 to 10000.',
                 'FACT: is_prime(1) is false.', 'FACT: is_prime(2) is true.',
                 'FACT: is_prime(9) is false.', 'FACT: is_prime(7919) is true.',
                 'CONCEPT: count_divisors',
                 'SIGNATURE: count_divisors(n: int) -> int',
                 'DEFINITION: count_divisors(n) is the number of d from 1 to n such that n rem d is 0.',
                 'RANGE: n is from -10000 to 10000.',
                 'FACT: count_divisors(1) is 1.', 'FACT: count_divisors(12) is 6.',
                 'FACT: count_divisors(0) is 0.']),
    plan_task(is_prime, _, Task, _),
    reason_live_stats_reset,
    program_derive(Task, [name(lesson), probes(0), infer(false)], Result),
    reason_live_stats(St), memberchk(calls-N, St),
    (   Result = planned(P, _, Log)
    ->  findall(R, member(round(R, _), Log), Rs),
        must('the rounds', Rs, [derive(is_prime), given(count_divisors)]),
        must('the questions', N, 1),
        plan_task_check(P, is_prime, W),
        must('the cases of the task is_prime it gets wrong', W, [])
    ;   must('the program is made', Result, planned)
    ).

%% ---- 9. a helper the reasoning names -----------------------------------------

%% is_perfect: the model's sentence calls sum_of_proper_divisors, a new
%% concept, and its facts hold no sentence of one form. The search finds
%% `(n > 0) and (sum_for_is_perfect(n) == (n + n))' and defines the helper
%% sum_for_is_perfect as a fold (round helper(sum_for_is_perfect)): one
%% question, and sum_of_proper_divisors is never asked about.
a_helper :-
    retractall(reason_live_stub(_, _, _)),
    dv_sig_probe_calls(sig(is_perfect, [n-int], bool), Asked),
    findall(L, ( member(call(_, [X]), Asked), lesson_perfect(X, B),
                 format(atom(L), 'OUTCOME: is_perfect(~w) is ~w.', [X, B]) ), OLs),
    append(['DEFINITION: is_perfect(n) is n > 0 and sum_of_proper_divisors(n) == n.',
            'RANGE: n is from -100 to 10000.',
            'FACT: is_perfect(6) is true.', 'FACT: is_perfect(28) is true.', 'FACT: is_perfect(496) is true.',
            'FACT: is_perfect(1) is false.', 'FACT: is_perfect(12) is false.', 'FACT: is_perfect(0) is false.',
            'FACT: is_perfect(-6) is false.', 'FACT: is_perfect(8) is false.', 'FACT: is_perfect(20) is false.'], OLs, Ls),
    lesson_stub('THE CONCEPT TO DEFINE:\nis_perfect(n: int)', derive, Ls),
    plan_task(is_perfect, _, Task, _),
    reason_live_stats_reset,
    program_derive(Task, [name(lesson)], Result),
    reason_live_stats(St), memberchk(calls-N, St),
    (   Result = planned(P, Sheets, Log)
    ->  findall(R, member(round(R, _), Log), Rs),
        must('the rounds', Rs, [derive(is_perfect), infer(is_perfect), helper(sum_for_is_perfect), probe]),
        must('the questions', N, 1),
        findall(F, member(sheet(F, _, _, _, _, _, _), Sheets), Fs),
        must('the functions of the program: no sum_of_proper_divisors', Fs, [is_perfect, sum_for_is_perfect]),
        memberchk(sheet(sum_for_is_perfect, _, _, _, C, _, _), Sheets),
        show('the helper\'s computation', C),
        plan_task_check(P, is_perfect, W),
        must('the cases of the task is_perfect it gets wrong', W, [])
    ;   must('the program is made', Result, planned)
    ).

%% ---- 10. two helpers ---------------------------------------------------------

%% mean_divisor: the model's sentence calls two new concepts,
%% sum_divisors and count_divisors. The search finds the sum of the
%% divisors quot their number, two folds, and defines both helpers
%% (rounds helper(sum_for_mean_divisor) and helper(count_for_mean_divisor)):
%% one question, and neither of the model's concepts is asked about.
two_helpers :-
    retractall(reason_live_stub(_, _, _)),
    dv_sig_probe_calls(sig(mean_divisor, [n-int], int), Asked),
    findall(L, ( member(call(_, [X]), Asked), lesson_mean_divisor(X, M),
                 format(atom(L), 'OUTCOME: mean_divisor(~w) is ~w.', [X, M]) ), OLs),
    append(['DEFINITION: mean_divisor(n) is sum_divisors(n) quot count_divisors(n).',
            'RANGE: n is from 1 to 10000.',
            'FACT: mean_divisor(1) is 1.', 'FACT: mean_divisor(6) is 3.', 'FACT: mean_divisor(12) is 4.',
            'FACT: mean_divisor(7) is 4.', 'FACT: mean_divisor(10) is 4.', 'FACT: mean_divisor(9) is 4.',
            'FACT: mean_divisor(15) is 6.', 'FACT: mean_divisor(28) is 9.'], OLs, Ls),
    lesson_stub('THE CONCEPT TO DEFINE:\nmean_divisor(n: int)', derive, Ls),
    Task = 'mean_divisor(n: int) -> int: the mean of the positive divisors of n, their sum quot their number. n is at least 1.',
    reason_live_stats_reset,
    program_derive(Task, [name(lesson)], Result),
    reason_live_stats(St), memberchk(calls-N, St),
    (   Result = planned(P, Sheets, Log)
    ->  findall(R, member(round(R, _), Log), Rs),
        must('the rounds', Rs, [derive(mean_divisor), infer(mean_divisor), helper(sum_for_mean_divisor),
                                helper(count_for_mean_divisor), probe]),
        must('the questions', N, 1),
        memberchk(sheet(mean_divisor, _, _, _, C, _, _), Sheets),
        show('the computation of mean_divisor', C),
        findall(X, ( between(1, 200, X), lesson_mean_divisor(X, M), program_call(P, mean_divisor, [X], O), O \== value(M) ), Bad),
        must('the inputs from 1 to 200 it gets wrong', Bad, [])
    ;   must('the program is made', Result, planned)
    ).

%% ---- 11. a fold of a fold -----------------------------------------------------

%% count_primes: the model's sentence calls a new concept, is_prime. The
%% search finds the number of v from 1 to n whose divisors are two: a
%% count whose condition holds a count of v's divisors, the inner fold a
%% helper of one parameter (round helper(count_for_count_primes)). One
%% question, and is_prime is never asked about.
fold_of_fold :-
    retractall(reason_live_stub(_, _, _)),
    dv_sig_probe_calls(sig(count_primes, [n-int], int), Asked),
    findall(L, ( member(call(_, [X]), Asked), lesson_count_primes(X, M),
                 format(atom(L), 'OUTCOME: count_primes(~w) is ~w.', [X, M]) ), OLs),
    append(['DEFINITION: count_primes(n) is the number of v from 2 to n such that is_prime(v).',
            'RANGE: n is from 0 to 100.',
            'FACT: count_primes(0) is 0.', 'FACT: count_primes(1) is 0.', 'FACT: count_primes(2) is 1.',
            'FACT: count_primes(3) is 2.', 'FACT: count_primes(10) is 4.', 'FACT: count_primes(20) is 8.',
            'FACT: count_primes(30) is 10.', 'FACT: count_primes(100) is 25.'], OLs, Ls),
    lesson_stub('THE CONCEPT TO DEFINE:\ncount_primes(n: int)', derive, Ls),
    Task = 'count_primes(n: int) -> int: the number of primes from 2 to n. n is at least 0.',
    reason_live_stats_reset,
    program_derive(Task, [name(lesson)], Result),
    reason_live_stats(St), memberchk(calls-N, St),
    (   Result = planned(P, Sheets, Log)
    ->  findall(R, member(round(R, _), Log), Rs),
        must('the rounds', Rs, [derive(count_primes), infer(count_primes), helper(count_for_count_primes), probe]),
        must('the questions', N, 1),
        memberchk(sheet(count_for_count_primes, _, _, _, C, _, _), Sheets),
        show('the computation of the helper', C),
        findall(X, ( between(0, 100, X), lesson_count_primes(X, M), program_call(P, count_primes, [X], O), O \== value(M) ), Bad),
        must('the inputs from 0 to 100 it gets wrong', Bad, [])
    ;   must('the program is made', Result, planned)
    ).

%% ---- 12. a library of concepts, and a program composed with no model ---------

%% The model defines is_prime and count_divisors once; the library keeps
%% them. Then count_primes is made from its facts and the library alone:
%% no question, no call of a model.
a_library :-
    lesson_stubs,
    tmp_file(concepts, LF),
    plan_task(is_prime, _, Text, _),
    program_derive(Text, [name(lesson), probes(0), infer(false), library(LF)], R1),
    ( R1 = planned(_, _, _) -> G1 = planned ; G1 = R1 ),
    must('is_prime is made', G1, planned),
    concept_library_read(LF, Lib1),
    findall(N1, member(concept(N1, _, _, _, _, _), Lib1), Ns1),
    must('the concepts the library keeps', Ns1, [is_prime, count_divisors]),
    retractall(reason_live_stub(_, _, _)),
    reason_live_stats_reset,
    findall(fact(count_primes, [X], value(M)),
            ( member(X, [0, 1, 2, 3, 10, 20, 30, 100]), lesson_count_primes(X, M) ), Fs),
    program_compose(sig(count_primes, [n-int], int), Fs, [library(LF), ranges([range(n, 0, 100)])], R2),
    reason_live_stats(St), memberchk(calls-NC, St),
    must('the calls of the model', NC, 0),
    (   R2 = planned(P, _, Log)
    ->  must('the rounds', Log, [round(compose(count_primes), []), round(library(is_prime), []), round(library(count_divisors), [])]),
        concept_library_read(LF, Lib2),
        memberchk(concept(count_primes, _, Line, _, _, _), Lib2),
        must('the definition the reasoning composed', Line,
             'count_primes(n) is the number of v from 1 to n such that is_prime(v)'),
        findall(X, ( between(0, 100, X), lesson_count_primes(X, M), program_call(P, count_primes, [X], O), O \== value(M) ), Bad),
        must('the inputs from 0 to 100 it gets wrong', Bad, [])
    ;   must('the program is composed', R2, planned)
    ),
    delete_file(LF).

%% ---- 13. two concepts invented together ----------------------------------------

%% From thirteen facts alone, with no model and no library: the search
%% names two helpers at once, the middle one calling the inner one.
two_invented :-
    retractall(reason_live_stub(_, _, _)),
    reason_live_stats_reset,
    findall(fact(cumulative_prime_count, [X], value(M)),
            ( member(X, [0, 1, 2, 3, 4, 5, 6, 7, 8, 10, 12, 20, 30]), lesson_cumulative(X, M) ), Fs),
    program_compose(sig(cumulative_prime_count, [n-int], int), Fs, [ranges([range(n, 0, 100)])], R),
    reason_live_stats(St), memberchk(calls-NC, St),
    must('the calls of the model', NC, 0),
    (   R = planned(P, Sheets, Log)
    ->  findall(H, member(round(helper(H), []), Log), Hs),
        must('the helpers it invented', Hs, [count_for_cumulative_prime_count, count_2_for_cumulative_prime_count]),
        findall(F, member(sheet(F, _, _, _, _, _, _), Sheets), Fns0), msort(Fns0, Fns),
        must('the functions of the program', Fns,
             [count_2_for_cumulative_prime_count, count_for_cumulative_prime_count, cumulative_prime_count]),
        findall(X, ( between(0, 60, X), lesson_cumulative(X, M), program_call(P, cumulative_prime_count, [X], O), O \== value(M) ), Bad),
        must('the inputs from 0 to 60 it gets wrong', Bad, [])
    ;   must('the program is composed', R, planned)
    ).

%% ---- 14. two folds that share a helper ------------------------------------------

%% From thirteen facts alone, with no model and no library: the search
%% names three helpers, and two of them call the third.
a_shared_helper :-
    retractall(reason_live_stub(_, _, _)),
    reason_live_stats_reset,
    findall(fact(mean_prime, [X], value(M)),
            ( member(X, [2, 3, 4, 5, 6, 7, 8, 10, 11, 12, 13, 20, 30]), lesson_mean_prime(X, M) ), Fs),
    program_compose(sig(mean_prime, [n-int], int), Fs, [ranges([range(n, 2, 100)])], R),
    reason_live_stats(St), memberchk(calls-NC, St),
    must('the calls of the model', NC, 0),
    (   R = planned(P, Sheets, Log)
    ->  findall(H, member(round(helper(H), []), Log), Hs),
        must('the helpers it invented', Hs, [sum_for_mean_prime, count_for_mean_prime, count_2_for_mean_prime]),
        findall(F, member(sheet(F, _, _, _, _, _, _), Sheets), Fns0), msort(Fns0, Fns),
        must('the functions of the program', Fns,
             [count_2_for_mean_prime, count_for_mean_prime, mean_prime, sum_for_mean_prime]),
        findall(X, ( between(2, 100, X), lesson_mean_prime(X, M), program_call(P, mean_prime, [X], O), O \== value(M) ), Bad),
        must('the inputs from 2 to 100 it gets wrong', Bad, [])
    ;   must('the program is composed', R, planned)
    ).

%% ---- 15. concepts given: one task's functions share them -----------------------

%% is_prime is made (two questions: is_prime and count_divisors), and its
%% concepts are given to the next derive: count_primes takes both, and
%% only count_primes is asked about.
concepts_given :-
    lesson_stubs,
    reason_live_stats_reset,
    plan_task(is_prime, _, Text1, _),
    program_derive(Text1, [name(is_prime), probes(0), infer(false)], R1),
    ( R1 = planned(_, _, _) -> G1 = planned ; G1 = R1 ),
    must('is_prime is made', G1, planned),
    program_derive_concepts(Cs),
    findall(N, member(concept(N, _, _, _, _, _), Cs), Ns),
    must('the concepts it made', Ns, [is_prime, count_divisors]),
    reason_live_stats(St1), memberchk(calls-NC1, St1),
    must('the calls of the model for is_prime', NC1, 2),
    retractall(reason_live_stub(_, _, _)),
    lesson_stub('THE CONCEPT TO DEFINE:\ncount_primes(n: int)', derive,
                ['DEFINITION: count_primes(n) is the number of v from 2 to n such that is_prime(v).',
                 'RANGE: n is from 0 to 100.',
                 'FACT: count_primes(1) is 0.', 'FACT: count_primes(2) is 1.',
                 'FACT: count_primes(10) is 4.', 'FACT: count_primes(30) is 10.',
                 'FACT: count_primes(100) is 25.']),
    reason_live_stats_reset,
    program_derive('count_primes(n: int) -> int: the number of primes from 2 to n.',
                   [name(count_primes), probes(0), infer(false), known(Cs)], R2),
    reason_live_stats(St2), memberchk(calls-NC2, St2),
    must('the calls of the model for count_primes', NC2, 1),
    (   R2 = planned(P, _, Log)
    ->  findall(K, member(round(known(K), []), Log), Ks),
        must('the concepts it took, asked nothing', Ks, [is_prime, count_divisors]),
        findall(X, ( between(0, 100, X), lesson_count_primes(X, M), program_call(P, count_primes, [X], O), O \== value(M) ), Bad),
        must('the inputs from 0 to 100 it gets wrong', Bad, [])
    ;   must('count_primes is made', R2, planned)
    ).

lesson_mean_prime(X, M) :-
    aggregate_all(count, ( between(2, X, V), \+ ( between(2, V, D), D * D =< V, V mod D =:= 0 ) ), C),
    aggregate_all(sum(V), ( between(2, X, V), \+ ( between(2, V, D), D * D =< V, V mod D =:= 0 ) ), S),
    M is S // C.

lesson_cumulative(X, S) :-
    aggregate_all(sum(C), ( between(1, X, V), lesson_count_primes(V, C) ), S).

lesson_count_primes(X, C) :-
    aggregate_all(count, ( between(2, X, V), \+ ( between(2, V, D), D * D =< V, V mod D =:= 0 ) ), C).

lesson_mean_divisor(X, M) :-
    aggregate_all(sum(D), ( between(1, X, D), X mod D =:= 0 ), S),
    aggregate_all(count, ( between(1, X, D), X mod D =:= 0 ), C),
    M is S // C.

lesson_perfect(X, B) :-
    (   X > 0, aggregate_all(sum(D), ( between(1, X, D), D < X, X mod D =:= 0 ), X) -> B = true ; B = false ).

lesson_digit_sum(X, S) :-
    Y is abs(X), number_codes(Y, Cs),
    foldl([C, A0, A]>>(A is A0 + C - 0'0), Cs, 0, S).

%% Duplicated at the foot of every tutorial on purpose: one you can copy
%% anywhere and run is worth six repeated lines, and one that needs a support
%% file beside it stops working the moment it moves.

show(Label, Value) :- format("   ~w = ~q~n", [Label, Value]).

must(Label, Got, Want) :-
    (   Got == Want
    ->  format("   ~w = ~q~n", [Label, Got])
    ;   format("   ~w = ~q  BUT THIS LESSON SAYS ~q~n", [Label, Got, Want]),
        fail
    ).

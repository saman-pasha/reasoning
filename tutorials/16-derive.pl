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
%% E otherwise' cases. English words for the signs (`is greater than',
%% `plus') are read as the signs.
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
    must('the concept is_prime needs', K2, [count_divisors/1]).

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
    program_derive(Task, [name(lesson), probes(0)], planned(P, _, _)).

a_concept_found :-
    lesson_stubs,
    plan_task(is_prime, _, Task, _),
    program_derive(Task, [name(lesson), probes(0)], Result),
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
    program_derive(Task, [name(lesson), probes(0)], Result),
    (   Result = planned(P, _, Log)
    ->  findall(R, member(round(R, _), Log), Rs),
        must('the rounds', Rs, [derive(digit_sum), check, derive_repair(digit_sum)]),
        memberchk(round(check, [Fault]), Log),
        must('the fault, said', Fault,
             'example digit_sum(12345): the example says the value 14, and the sheet\'s formulas give the value 15'),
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
    program_derive(Task, [name(lesson)], Result),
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

%% The reasoning tutorial 14 -- a program as a term, written as Cocolog by
%% rules alone.
%%
%% TIER 2: `use_module(library(reasoning/coding/compiler/run))', over
%% coding/ir/program.pl (the IR, its check and its reference) and
%% coding/compiler/cocolog.pl (the writer). No model is called, and no
%% model writes any line of code here.
%%
%%     cocolog -s tutorials/14-program.pl
%%
%% A PROGRAM IS A TERM before it is the text of any language:
%% program(Name, Functions), each function(Name, Params, Type, Body), a
%% body of assign, if, while, return and raise. The meaning of each
%% construct is fixed once, in coding/ir/program.pl: an int is 64 bits,
%% quot truncates toward zero, a division by zero raises zero_division,
%% an int past 64 bits raises int_overflow. program_check/2 says whether a
%% program is one a writer can compile; program_call/4 runs it, and is the
%% meaning every writer is held to.
%%
%% A WRITER MAKES IT THE SOURCE OF A LANGUAGE by rules: Cocolog first
%% (since 2.1.0). A function is a predicate whose last argument is its
%% value; a loop is a predicate of its own; a division is guarded where the
%% code has not shown the divisor is not zero. program_run/4 writes the
%% program and a driver into a directory and runs them as a process of
%% their own, and each outcome is compared with the reference's.
%%
%% Python second (since 2.2.0), from the same IR and to the same meaning:
%% where Python's own is another -- an int with no bound, a // that
%% floors, an int compared with a float exactly -- the writer writes the
%% IR's meaning out (_i(), _quot(), float(...)). Section 7 needs a
%% python3 on the path.
%%
%% C third (since 2.3.0): an int64_t whose overflow raises where C's is
%% undefined (PG_add() over __builtin_add_overflow), INT64_MIN quot -1 an
%% int_overflow and INT64_MIN rem -1 a 0 where C's / and % are undefined,
%% a raise a longjmp. Section 8 needs a clang on the path.
%%
%% LISTS (since 2.7.0): a type list(T), with a literal list(T, Items),
%% get, set, insert, remove, sublist, len, concat, eq and ne. No construct
%% changes a list: set, insert and remove make a new one. An index outside
%% the list raises index_error. In Cocolog a list is list__(N, B), a
%% length and a term whose arguments are the elements (since 2.23.0; a
%% Prolog list where the program is called), in Python a list, in C a
%% PG_list (a length and an array). Section 9 needs a python3
%% and a clang on the path for its last two lines.
%%
%% IN PLACE (since 2.22.0): a list is still a value, but where no other
%% variable and no other list can see a list, its set, insert and remove
%% change it in place (coding/ir/owned.pl), which no part of the program
%% can tell. A sieve then counts the primes below 100 000 in fewer than a
%% million steps of the reference, where each mark used to copy the
%% list. Section 10.
%%
%% This is the place a model's work is meant to stop: a model may give
%% FACTS -- what a word means, which function a task wants -- but the code
%% is written by the rules, and the reference says what it must do.

:- use_module(library(reasoning/coding/compiler/run)).
:- use_module(library(reasoning/coding/programs/calculator)).

main :-
    a_program,
    the_check,
    the_reference,
    the_cocolog_text,
    run_as_a_process,
    the_calculator,
    in_python,
    in_c,
    the_lists,
    in_place,
    format("~ndone~n", []).

%% ---- 1. a program as a term ---------------------------------------------------

%% triangle(n) is 1 + 2 + ... + n; per(a, b) is a quot b, which truncates.
lesson_program(program(lesson, [
    function(triangle, [param(n, int)], int,
             [assign(s, int(0)),
              assign(i, int(1)),
              while(binary(le, var(i), var(n)),
                    [assign(s, binary(add, var(s), var(i))),
                     assign(i, binary(add, var(i), int(1)))]),
              return(var(s))]),
    function(per, [param(a, int), param(b, int)], int,
             [return(binary(quot, var(a), var(b)))])
])).

a_program :-
    lesson_program(program(Name, Fs)),
    findall(F/N, ( member(function(F, Ps, _, _), Fs), length(Ps, N) ), Names),
    show('the program', Name),
    must('its functions', Names, [triangle/1, per/2]).

%% ---- 2. the check -------------------------------------------------------------

%% A program a writer can compile has no errors; one that reads a variable
%% it never set is refused, by name.
the_check :-
    lesson_program(P),
    program_check(P, E),
    must('the errors of the lesson program', E, []),
    program_check(program(bad, [function(f, [param(a, int)], int, [return(var(t))])]), E2),
    must('a variable never set', E2, [undefined(f, t)]).

%% ---- 3. the reference ---------------------------------------------------------

%% The IR run as it is: what every writer's program must give.
the_reference :-
    lesson_program(P),
    program_call(P, triangle, [10], O1),
    must('triangle(10)', O1, value(55)),
    program_call(P, per, [-7, 2], O2),
    must('per(-7, 2) truncates', O2, value(-3)),
    program_call(P, per, [7, 0], O3),
    must('per(7, 0)', O3, raised(zero_division)),
    program_call(P, per, [-9223372036854775808, -1], O4),
    must('per of the least int by -1', O4, raised(int_overflow)).

%% ---- 4. the Cocolog text ------------------------------------------------------

%% A loop is a predicate of its own, named after its function, whose
%% arguments are what it reads; each new value is a new variable.
the_cocolog_text :-
    lesson_program(P),
    program_cocolog(P, T),
    lesson_clauses(T, 'triangle(', C1),
    must('triangle, written', C1,
         'triangle(N, Return) :-\n    triangle__1(1, N, 0, Return).\ntriangle__1(I, N, S, Return) :-\n    (   I=<N\n    ->  S__1 is S+I,\n        I__1 is I+1,\n        triangle__1(I__1, N, S__1, Return)\n    ;   Return=S\n    ).'),
    lesson_clauses(T, 'per(', C2),
    must('per, written: the zero guard', C2,
         'per(A, B, Return) :-\n    (   B=:=0\n    ->  throw(program_error(zero_division))\n    ;   true\n    ),\n    Return is A//B.').

%% The clauses of a text from the line that begins with Start to the first
%% blank line after it.
lesson_clauses(Text, Start, Clauses) :-
    atomic_list_concat(Lines, '\n', Text),
    append(_, [L|Rest], Lines),
    sub_atom(L, 0, _, _, Start), !,
    (   append(Body, [''|_], Rest) -> true ; Body = Rest ),
    atomic_list_concat([L|Body], '\n', Clauses).

%% ---- 5. run as a process ------------------------------------------------------

%% The written program and a driver run in a cocolog of their own; each
%% outcome comes back as the reference says it.
run_as_a_process :-
    lesson_program(P),
    Calls = [1-call(triangle, [10]), 2-call(per, [-7, 2]), 3-call(per, [7, 0]),
             4-call(per, [-9223372036854775808, -1])],
    program_run(cocolog, P, Calls, R),
    must('the outcomes', R,
         outcomes([1-value(55), 2-value(-3), 3-raised(zero_division), 4-raised(int_overflow)])),
    findall(I, ( member(I-call(F, As), Calls), program_call(P, F, As, W),
                 R = outcomes(Ps), memberchk(I-G, Ps), G \== W ), Differ),
    must('where the process and the reference differ', Differ, []).

%% ---- 6. the calculator --------------------------------------------------------

%% coding/programs/calculator.pl: nineteen functions, forty-four stated
%% cases. A name Cocolog already has is written with a `_' after it:
%% dcg_basics' remainder//1 is remainder/3 in every process.
the_calculator :-
    calculator_program(C),
    program_cocolog_name(C, remainder, N),
    must('remainder, as Cocolog names it', N, remainder_),
    findall(I-call(F, A), calculator_case(I, F, A, _), Calls),
    program_run(cocolog, C, Calls, outcomes(Pairs)),
    findall(I, ( member(I-G, Pairs), calculator_case(I, _, _, W), G \== W ), Wrong),
    length(Pairs, NP),
    must('calculator cases run', NP, 44),
    must('calculator cases the written program gets wrong', Wrong, []).

%% ---- 7. the same program in Python --------------------------------------------

%% The same IR, written as Python: per(-7, 2) is still -3 (Python's own
%% -7 // 2 is -4), and the least int quot -1 still raises int_overflow
%% (Python's int would hold 2^63).
in_python :-
    (   shell('command -v python3 >/dev/null', 0)
    ->  lesson_program(P),
        program_python(P, T),
        lesson_clauses(T, 'def per(', C),
        must('per, written in Python', C,
             'def per(a: int, b: int) -> int:\n    return _quot(a, b)'),
        Calls = [1-call(triangle, [10]), 2-call(per, [-7, 2]), 3-call(per, [7, 0]),
                 4-call(per, [-9223372036854775808, -1])],
        program_run(python, P, Calls, R),
        must('the outcomes in Python', R,
             outcomes([1-value(55), 2-value(-3), 3-raised(zero_division), 4-raised(int_overflow)])),
        calculator_program(Calc),
        findall(I-call(F, A), calculator_case(I, F, A, _), CCalls),
        program_run(python, Calc, CCalls, outcomes(Pairs)),
        findall(I, ( member(I-G, Pairs), calculator_case(I, _, _, W), G \== W ), Wrong),
        must('calculator cases the Python program gets wrong', Wrong, [])
    ;   show('python3', 'not on the path: section 7 skipped')
    ).

%% ---- 8. the same program in C -------------------------------------------------

%% The same IR, written as C: the least int quot -1, undefined in C,
%% raises int_overflow, and a raise is a longjmp the driver catches.
in_c :-
    (   shell('command -v clang >/dev/null', 0)
    ->  lesson_program(P),
        program_c(P, T),
        atomic_list_concat(Lines, '\n', T),
        append(_, ['int64_t per(int64_t a, int64_t b)'|Rest], Lines), !,
        append(Body, [''|_], Rest),
        atomic_list_concat(['int64_t per(int64_t a, int64_t b)'|Body], '\n', C),
        must('per, written in C', C,
             'int64_t per(int64_t a, int64_t b)\n{\n    return PG_quot(a, b);\n}'),
        Calls = [1-call(triangle, [10]), 2-call(per, [-7, 2]), 3-call(per, [7, 0]),
                 4-call(per, [-9223372036854775808, -1])],
        program_run(c, P, Calls, R),
        must('the outcomes in C', R,
             outcomes([1-value(55), 2-value(-3), 3-raised(zero_division), 4-raised(int_overflow)])),
        calculator_program(Calc),
        findall(I-call(F, A), calculator_case(I, F, A, _), CCalls),
        program_run(c, Calc, CCalls, outcomes(Pairs)),
        findall(I, ( member(I-G, Pairs), calculator_case(I, _, _, W), G \== W ), Wrong),
        must('calculator cases the C program gets wrong', Wrong, [])
    ;   show('clang', 'not on the path: section 8 skipped')
    ).

%% ---- 9. lists -----------------------------------------------------------------

%% evens(xs) is the elements of xs at the indexes 0, 2, 4, ...: each put
%% at the end of a list that starts empty (insert at len(r)). at(xs, i)
%% is get, which raises index_error outside the list.
lesson_lists(program(lists_lesson, [
    function(evens, [param(xs, list(int))], list(int),
             [assign(r, list(int, [])),
              assign(i, int(0)),
              while(binary(lt, var(i), unary(len, var(xs))),
                    [assign(r, insert(var(r), unary(len, var(r)), get(var(xs), var(i)))),
                     assign(i, binary(add, var(i), int(2)))]),
              return(var(r))]),
    function(at, [param(xs, list(int)), param(i, int)], int,
             [return(get(var(xs), var(i)))])
])).

the_lists :-
    lesson_lists(P),
    program_check(P, E),
    must('the faults of the program of lists', E, []),
    program_call(P, evens, [[5, 6, 7, 8, 9]], O1),
    must('evens([5, 6, 7, 8, 9])', O1, value([5, 7, 9])),
    program_call(P, at, [[4, 5], 2], O2),
    must('at([4, 5], 2)', O2, raised(index_error)),
    program_check(program(t, [function(f, [param(xs, list(float))], list(float),
                                       [return(set(var(xs), int(0), int(1)))])]), E2),
    must('an int set into a list of floats is refused', E2,
         [type(f, set(var(xs), int(0), int(1)),
               'a list, an int and a value of the list\'s element type', list(float)-int-int)]),
    Calls = [1-call(evens, [[1, 2, 3]]), 2-call(at, [[1], -1])],
    Want = outcomes([1-value([1, 3]), 2-raised(index_error)]),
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


%% ---- 10. lists changed in place -------------------------------------------------

%% A sieve: flags(n) is n + 1 trues, each put at the end; mark(fs, p, n)
%% sets the multiples of p from p * p to false; primes(n) counts the
%% flags still true, giving its list to mark and taking it back.
lesson_sieve(program(sieve_lesson, [
    function(flags, [param(n, int)], list(bool),
             [assign(xs, list(bool, [])), assign(i, int(0)),
              while(binary(le, var(i), var(n)),
                    [assign(xs, insert(var(xs), unary(len, var(xs)), bool(true))),
                     assign(i, binary(add, var(i), int(1)))]),
              return(var(xs))]),
    function(mark, [param(fs, list(bool)), param(p, int), param(n, int)], list(bool),
             [assign(i, binary(mul, var(p), var(p))),
              while(binary(le, var(i), var(n)),
                    [assign(fs, set(var(fs), var(i), bool(false))),
                     assign(i, binary(add, var(i), var(p)))]),
              return(var(fs))]),
    function(primes, [param(n, int)], int,
             [if(binary(lt, var(n), int(2)), [return(int(0))], []),
              assign(fs, call(flags, [var(n)])), assign(c, int(0)), assign(p, int(2)),
              while(binary(le, var(p), var(n)),
                    [if(get(var(fs), var(p)),
                        [assign(c, binary(add, var(c), int(1))),
                         assign(fs, call(mark, [var(fs), var(p), var(n)]))],
                        []),
                     assign(p, binary(add, var(p), int(1)))]),
              return(var(c))])
])).

in_place :-
    lesson_sieve(P),
    program_owned(P, owned(_, Fns, Consumed)),
    must('the functions that change the list they are given', Consumed, [mark-[1]]),
    memberchk(function(mark, _, _, [_, while(_, [assign(fs, Set)|_])|_]), Fns),
    must('the mark, done in place', Set, set_in(var(fs), var(i), bool(false))),
    program_call(P, primes, [100000], [steps(1000000)], O),
    must('primes(100000) within a million steps', O, value(9592)),
    program_run(cocolog, P, [1-call(primes, [100000])], R),
    must('primes(100000), run as Cocolog', R, outcomes([1-value(9592)])).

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

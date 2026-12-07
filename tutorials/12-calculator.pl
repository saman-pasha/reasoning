%% The reasoning tutorial 12 -- a simple calculator on the expander.
%%
%% TIER 2: `use_module(library(reasoning/expand))' (lesson 11), over
%% library(reasoning/mine) (lesson 10), library(reasoning/logic) (lesson 07)
%% and library(reasoning/typology) (lesson 06). No model is called.
%%
%%     cocolog -s tutorials/12-calculator.pl
%%
%% A CALCULATOR THAT READS ENGLISH. A line goes in (`What is 5 plus 3?',
%% `Five plus three is nine.'); the reader makes it an IR, the miner says
%% what it asks for, and the expander hands each action to every tool that
%% takes it. The built-in number tool works the sum out: plus, minus, and
%% since 1.226.0 times and divided by, and the number words of a decade
%% and a unit (`thirty-five'). Then INTEGRITY
%% (since 1.224.0) merges what the tools gave into one result, `merged':
%% the calculator answers with that one result, never with a tool's alone.
%%
%% The program adds a second calculator, `abacus', a tool of its own, so
%% two tools work each sum out and the merge says they agree. A wrong
%% calculator, `faulty', shows what integrity is for: two tools that give
%% two numbers are a dispute, and the more trusted tool's number is the
%% answer (the number tool is trusted over a program's tools).

:- use_module(library(reasoning/typology)).
:- use_module(library(reasoning/expand)).

main :-
    typology_load(english),
    expand_reset,
    asking,
    digits,
    times_and_divided_by,
    telling,
    two_calculators,
    a_wrong_calculator,
    format("~ndone~n", []).

%% ---- the calculator ----------------------------------------------------------

%% calc(+Line, -Answer): one line in, one answer out.
calc(Line, Answer) :-
    calc_words(Line, Text),
    expand_text(english, Text, Out),
    (   last(Out, _-sentence(_, _, _, Xs, _)), calc_answer(Xs, A) -> Answer = A
    ;   Answer = 'I cannot read that.'
    ).

%% The first action with an answer: its merged result where the tools
%% were siblings, else its one tool's.
calc_answer(Xs, A) :-
    member(expanded(_, Rs), Xs),
    calc_result(Rs, A), !.

calc_result(Rs, A) :- memberchk(merged-M, Rs), !, calc_merged(M, A).
calc_result(Rs, A) :- member(_-O, Rs), calc_outcome(O, A), !.

calc_merged(answers([answer(A, _)|_]), A).
calc_merged(agreed(true, _, _), 'Yes, that is right.').
calc_merged(agreed(false, _, _), 'No, that is wrong.').
calc_merged(disputed(N, For, Against), A) :-
    number(N),
    atomic_list_concat(For, ' and ', F), atomic_list_concat(Against, ' and ', Ag),
    format(atom(A), '~w (~w say so; ~w said another number)', [N, F, Ag]).

calc_outcome(found([answer(_, A)|_]), A).
calc_outcome(found([proved(_, number(_))]), 'Yes, that is right.').
calc_outcome(false([disproved(_, number(E))]), A) :- format(atom(A), 'No: ~w.', [E]).
calc_outcome(none(division_by_zero), 'You cannot divide by zero.').

%% Digits are made words, as the reader reads number words alone: `5 plus
%% 3' is `five plus three' (up to ninety-nine). A sign between two spaces
%% is its word: `6 * 7' is `six times seven', `9 / 3' `nine divided by
%% three'.
calc_words(Line, Text) :-
    atom_codes(Line, Cs),
    calc_digits(Cs, Ws),
    atom_codes(Text, Ws).

calc_digits([], []).
calc_digits([C|Cs], Ws) :-
    code_type(C, digit), !,
    calc_run(Cs, Ds, Rest),
    number_codes(N, [C|Ds]),
    (   calc_word(N, W) -> atom_codes(W, WCs) ; WCs = [C|Ds] ),
    calc_digits(Rest, Ws1),
    append(WCs, Ws1, Ws).
calc_digits([0' , S, 0' |Cs], Ws) :-
    calc_sign(S, W), !,
    atom_codes(W, WCs),
    calc_digits(Cs, Ws1),
    append([0' |WCs], [0' |Ws1], Ws).
calc_digits([C|Cs], [C|Ws]) :- calc_digits(Cs, Ws).

calc_sign(0'+, plus).
calc_sign(0'-, minus).
calc_sign(0'*, times).
calc_sign(0'/, 'divided by').

calc_run([C|Cs], [C|Ds], Rest) :- code_type(C, digit), !, calc_run(Cs, Ds, Rest).
calc_run(Cs, [], Cs).

calc_word(N, W) :- calc_unit(W, N), !.
calc_word(N, W) :-
    N > 20, N < 100, T is N - N mod 10, U is N mod 10, U > 0,
    calc_unit(TW, T), calc_unit(UW, U), atomic_list_concat([TW, '-', UW], W).

calc_unit(zero, 0). calc_unit(one, 1). calc_unit(two, 2). calc_unit(three, 3).
calc_unit(four, 4). calc_unit(five, 5). calc_unit(six, 6). calc_unit(seven, 7).
calc_unit(eight, 8). calc_unit(nine, 9). calc_unit(ten, 10). calc_unit(eleven, 11).
calc_unit(twelve, 12). calc_unit(thirteen, 13). calc_unit(fourteen, 14).
calc_unit(fifteen, 15). calc_unit(sixteen, 16). calc_unit(seventeen, 17).
calc_unit(eighteen, 18). calc_unit(nineteen, 19). calc_unit(twenty, 20).
calc_unit(thirty, 30). calc_unit(forty, 40). calc_unit(fifty, 50). calc_unit(sixty, 60).
calc_unit(seventy, 70). calc_unit(eighty, 80). calc_unit(ninety, 90).

%% ---- a second calculator, the program's own tool -----------------------------

%% abacus works out a sum of two number words by its own walk of the IR,
%% np_pp(X, pp(plus | minus | times | divided_by, Y)). It answers as the
%% number tool answers,
%% answer(Number, Text), so the merge finds that the two numbers are one.
abacus_takes(find_definition(E)) :- abacus_value(E, _).

abacus(find_definition(E), found([answer(V, T)])) :-
    abacus_value(E, V),
    format(atom(T), 'The abacus counts ~w.', [V]).

abacus_value(np_pp(np(X, sg, _, []), pp(Op, np(Y, sg, _, []))), V) :-
    calc_unit(X, A), calc_unit(Y, B),
    (   Op == plus -> V is A + B
    ;   Op == minus -> V is A - B
    ;   Op == times -> V is A * B
    ;   Op == divided_by -> B =\= 0, V is A / B
    ).

%% faulty works a sum out one too high.
faulty(find_definition(E), found([answer(V, T)])) :-
    abacus_value(E, V0), V is V0 + 1,
    format(atom(T), 'The faulty calculator says ~w.', [V]).

%% ---- the lesson ----------------------------------------------------------------

%% 1. ASKING. The number tool works the sum out, from the left as
%% arithmetic is. It is the only tool that takes the question, so there is
%% nothing to merge yet: the answer is its own.
asking :-
    calc('What is five plus three?', A1),
    must('a sum', A1, 'Five plus three is eight.'),
    calc('What is ten minus four plus two?', A2),
    must('a sum of three numbers, from the left', A2, 'Ten minus four plus two is eight.').

%% 2. DIGITS. The calculator makes them words before the reader reads. The
%% reader reads a number word from zero to ninety-nine, a decade and a unit
%% joined by a hyphen too (`thirty-five', since 1.226.0), and since
%% 1.227.0 `one' next to an arithmetic word (elsewhere it is an article or
%% a pronoun: `One of the boys left.').
digits :-
    calc('What is 12 plus 30?', A1),
    must('digits', A1, 'Twelve plus thirty is forty-two.'),
    calc('What is 7 plus 35?', A2),
    must('a number of two words, joined by a hyphen', A2, 'Seven plus thirty-five is forty-two.'),
    calc('What is 1 plus 2?', A3),
    must('one, a number next to plus', A3, 'One plus two is three.'),
    calc('What is 99 plus 1?', A4),
    must('a number past ninety-nine, in digits', A4, 'Ninety-nine plus one is 100.').

%% 3. TIMES AND DIVIDED BY (since 1.226.0). The products and the quotients
%% first, then the sums, from the left; a quotient that is no whole number
%% in digits, six places at most; a division by zero is no number.
times_and_divided_by :-
    calc('What is 6 times 7?', A1),
    must('a product', A1, 'Six times seven is forty-two.'),
    calc('What is 2 + 3 * 4?', A2),
    must('the product first', A2, 'Two plus three times four is fourteen.'),
    calc('What is 9 / 3?', A3),
    must('a quotient', A3, 'Nine divided by three is three.'),
    calc('What is 10 divided by 4?', A4),
    must('a quotient that is no whole number', A4, 'Ten divided by four is 2.5.'),
    calc('What is 5 divided by 0?', A5),
    must('a division by zero', A5, 'You cannot divide by zero.').

%% 4. TELLING. A sum said as a fact is checked: a true one is kept, a false
%% one is refused, and the knowledge base keeps no false sum.
telling :-
    expand_reset,
    calc('Five plus three is eight.', A1),
    must('a true sum, kept', A1, 'Yes, that is right.'),
    calc('Five plus three is nine.', A2),
    must('a false sum, refused', A2, 'No: 8, not 9.'),
    calc('Four minus three equals one.', A3),
    must('a claim of equals', A3, 'Yes, that is right.'),
    expand_kb(K),
    must('what the knowledge base keeps', K, ['eight(plus(five, three)).', 'equal(minus(four, three), one).']).

%% 5. TWO CALCULATORS. The program registers abacus; now two tools work
%% the sum out, and the merge keeps one answer that both gave.
two_calculators :-
    expand_register(abacus, abacus_takes, abacus, 'a second calculator'),
    expand_text(english, 'What is five plus three?', Out),
    last(Out, _-sentence(_, _, _, [expanded(_, Rs)|_], _)),
    (   memberchk(merged-M, Rs) -> true ; M = Rs ),
    must('one answer, two tools', M, answers([answer('Five plus three is eight.', [number, abacus])])).

%% 6. A WRONG CALCULATOR. faulty says 9: two numbers for one sum are a
%% dispute, and the number tool, trusted over a program's tools, decides.
a_wrong_calculator :-
    expand_register(faulty, abacus_takes, faulty, 'a calculator that is wrong'),
    calc('What is five plus three?', A),
    must('the dispute, and the trusted answer', A, '8 (number and abacus say so; faulty said another number)'),
    calc('What is 6 times 7?', A2),
    must('the same of a product', A2, '42 (number and abacus say so; faulty said another number)'),
    expand_unregister(faulty),
    expand_unregister(abacus).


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

%% test/infer.pl -- the reasoning finds a definition from facts
%% (coding/plan/infer.pl, since 2.10.0): method B's own inference.
%%
%%     cocolog -s test/infer.pl
%%
%% Each case gives a signature and a few facts, and the search finds a
%% sentence of the definition language that fits them; the sentence is
%% then read as derive.pl reads a model's, built into a program and HELD
%% TO A PROLOG REFERENCE ON INPUTS THE FACTS DO NOT HAVE, so a fit that
%% only repeats the facts is red. The sections: the words of a name; the
%% forms (a formula, an affine float, a count, a fold, the first such v,
%% an iteration with one state and with two, Euclid's pair); what the
%% search refuses (two outcomes of one input, a string result, a check
%% that holds no candidate); since 2.12.0 a string or a list as the
%% result (a formula, the text and the list folds) and a fold inside a
%% formula, whose fold is a helper concept the search names and defines
%% (is_perfect: n > 0 and the sum of the divisors below n is n).

:- use_module('test/prelude.pl').
:- use_module('coding/plan/infer.pl').
:- use_module('coding/plan/derive.pl').
:- use_module('coding/plan/sheet.pl').
:- use_module('coding/ir/program.pl').

main :-
    forall(member(S, [words, forms, texts, inner, known, refused, search_clock]), once(S)),
    checks_done.

%% ---- the words of a name --------------------------------------------------------------

words :-
    section('the words of a name'),
    infer_words(count_divisors, W1),
    check('count_divisors', W1, [count, divisors]),
    infer_words('_x__y', W2),
    check('empty parts dropped', W2, [x, y]).

%% ---- the forms ------------------------------------------------------------------------
%%
%% ti(Sig, Facts, Reference, HeldOut): Reference(Args, Value) the right
%% outcome, HeldOut the inputs the program is held to.

ti(sig(is_even, [n-int], bool), [[0]-true, [1]-false, [4]-true, [7]-false, [-2]-true],
   [[N], V]>>((N mod 2 =:= 0 -> V = true ; V = false)), Ins) :-
    findall([N], between(-30, 30, N), Ins).
ti(sig(to_fahrenheit, [c-float], float), [[0.0]-32.0, [100.0]-212.0, [-40.0]-(-40.0), [20.0]-68.0],
   [[C], F]>>(F is C * 1.8 + 32.0), Ins) :-
    findall([C], ( between(-20, 20, K), C is K * 7.5 ), Ins).
ti(sig(range_mean, [a-int, b-int], float), [[1, 3]-2.0, [0, 0]-0.0, [2, 3]-2.5, [-4, 4]-0.0, [10, 20]-15.0],
   [[A, B], M]>>(M is (A + B) / 2), Ins) :-
    findall([A, B], ( between(-6, 6, A), between(-3, 3, K), B is A + K * 3 ), Ins).
ti(sig(count_divisors, [n-int], int), [[1]-1, [6]-4, [12]-6, [7]-2, [16]-5],
   [[N], C]>>aggregate_all(count, ( between(1, N, D), N mod D =:= 0 ), C), Ins) :-
    findall([N], between(1, 60, N), Ins).
ti(sig(factorial, [n-int], int), [[0]-1, [1]-1, [5]-120, [10]-3628800, [3]-6],
   [[N], F]>>ti_fact(N, F), Ins) :-
    findall([N], between(0, 20, N), Ins).
ti(sig(sum_list, [xs-'list(int)'], int), [[[3, 1, 4]]-8, [[]]-0, [[-5, 5]]-0, [[10]]-10],
   [[Xs], S]>>sum_list(Xs, S), Ins) :-
    ti_lists(Ins).
ti(sig(max_of, [xs-'list(int)'], int), [[[3, 1, 4]]-4, [[7]]-7, [[-5, -2, -9]]-(-2), [[1, 9, 2, 9]]-9],
   [[Xs], M]>>max_list(Xs, M), Ins) :-
    ti_lists(Ins0), exclude(==([[]]), Ins0, Ins).
ti(sig(smallest_divisor, [n-int], int), [[2]-2, [9]-3, [15]-3, [49]-7, [17]-17, [35]-5],
   [[N], D]>>once(( between(2, N, D), N mod D =:= 0 )), Ins) :-
    findall([N], between(2, 80, N), Ins).
ti(sig(digit_sum, [n-int], int), [[0]-0, [7]-7, [123]-6, [9999]-36, [-45]-9, [1000]-1],
   [[N], S]>>ti_digit_sum(N, S), Ins) :-
    findall([N], ( between(-60, 60, K), N is K * 37 ), Ins).
ti(sig(count_bits, [n-int], int), [[0]-0, [1]-1, [7]-3, [8]-1, [255]-8, [10]-2],
   [[N], B]>>ti_bits(N, B), Ins) :-
    findall([N], between(0, 300, N), Ins).
ti(sig(reverse_digits, [n-int], int), [[0]-0, [123]-321, [1200]-21, [5]-5, [907]-709],
   [[N], R]>>( number_codes(N, Cs), reverse(Cs, Rs), number_codes(R, Rs) ), Ins) :-
    findall([N], between(0, 400, N), Ins).
ti(sig(fibonacci, [n-int], int), [[0]-0, [1]-1, [2]-1, [10]-55, [20]-6765, [5]-5],
   [[N], F]>>ti_fib(N, F), Ins) :-
    findall([N], between(0, 40, N), Ins).
%% Since 2.14.0 three states: a window (tribonacci) and a sum along a
%% window of two (fib_product, the product of the fibonacci numbers 1 to
%% n).
ti(sig(tribonacci, [n-int], int), [[0]-0, [1]-0, [2]-1, [3]-1, [4]-2, [5]-4, [6]-7, [10]-81],
   [[N], F]>>ti_trib(N, F), Ins) :-
    findall([N], between(0, 40, N), Ins).
ti(sig(fib_product, [n-int], int), [[0]-1, [1]-1, [2]-1, [3]-2, [4]-6, [5]-30, [6]-240, [7]-3120, [10]-122522400],
   [[N], P]>>( findall(F, ( between(1, N, I), ti_fib(I, F) ), Fs), foldl([F, A0, A]>>(A is A0 * F), Fs, 1, P) ), Ins) :-
    findall([N], between(0, 14, N), Ins).
%% Since 2.15.0 four states (tetranacci, a linear window), and a list or
%% a text as the state (digits_list, bits_text).
ti(sig(tetranacci, [n-int], int), [[0]-0, [1]-0, [2]-0, [3]-1, [4]-1, [5]-2, [6]-4, [7]-8, [8]-15, [12]-208],
   [[N], F]>>ti_tetra(N, F), Ins) :-
    findall([N], between(0, 40, N), Ins).
ti(sig(digits_list, [n-int], 'list(int)'), [[123]-[1, 2, 3], [0]-[], [5]-[5], [100]-[1, 0, 0], [907]-[9, 0, 7]],
   [[N], L]>>( N =:= 0 -> L = [] ; number_codes(N, Cs), maplist([C, D]>>(D is C - 0'0), Cs, L) ), Ins) :-
    findall([N], between(0, 300, N), Ins).
ti(sig(bits_text, [n-int], string), [[5]-'101', [0]-'', [1]-'1', [8]-'1000', [6]-'110'],
   [[N], S]>>( N =:= 0 -> atom_string('', S) ; format(string(S), '~2r', [N]) ), Ins) :-
    findall([N], between(0, 200, N), Ins).
%% Since 2.16.0 an accumulator along a window: three states, s + t * t
%% along the fibonacci pair (fibonacci_square_sum), and four states, s +
%% t along a window of three (tribonacci_sum); and three cases of two
%% conditions (clamp).
ti(sig(fibonacci_square_sum, [n-int], int), [[0]-0, [1]-1, [2]-2, [3]-6, [4]-15, [5]-40, [6]-104, [7]-273, [10]-4895],
   [[N], S]>>( findall(Q, ( between(1, N, I), ti_fib(I, F), Q is F * F ), Qs), sum_list(Qs, S) ), Ins) :-
    findall([N], between(0, 40, N), Ins).
ti(sig(tribonacci_sum, [n-int], int), [[0]-0, [1]-0, [2]-0, [3]-1, [4]-2, [5]-4, [6]-8, [7]-15, [8]-28, [10]-96],
   [[N], S]>>( N1 is N - 1, findall(T, ( between(0, N1, I), ti_trib(I, T) ), Ts), sum_list(Ts, S) ), Ins) :-
    findall([N], between(0, 40, N), Ins).
%% Since 2.17.0 a window that is not linear: the sum of the powers of
%% two at the fibonacci numbers, u becomes t * u from t = 1 and u = 2 (at
%% 10 u becomes 2 ** 89, past 64 bits).
ti(sig(fibonacci_power_sum, [n-int], int), [[0]-0, [1]-1, [2]-3, [3]-5, [4]-9, [5]-17, [6]-49, [7]-305, [8]-8497],
   [[N], S]>>ti_fps(N, 0, 1, 2, S), Ins) :-
    findall([N], between(0, 9, N), Ins).
%% Since 2.24.11 two accumulators along a window of two (the sum of the
%% products of the first fibonacci numbers: past 13 the loop's last step
%% makes the next product, past 64 bits) and an accumulator of five
%% states (the sum of the tetranacci numbers).
ti(sig(fibonacci_product_sum, [n-int], int), [[0]-0, [1]-1, [2]-2, [3]-4, [4]-10, [5]-40, [6]-280, [7]-3400, [8]-68920, [9]-2296600],
   [[N], S]>>( findall(P, ( between(1, N, K), findall(F, ( between(1, K, J), ti_fib(J, F) ), Fs),
                             foldl([F, A0, A]>>(A is A0 * F), Fs, 1, P) ), Ps), sum_list(Ps, S) ), Ins) :-
    findall([N], between(0, 13, N), Ins).
ti(sig(tetranacci_sum, [n-int], int), [[0]-0, [1]-0, [2]-0, [3]-0, [4]-1, [5]-2, [6]-4, [7]-8, [8]-16, [9]-31, [10]-60, [12]-224, [14]-833],
   [[N], S]>>( N1 is N - 1, findall(T, ( between(0, N1, I), ti_tetra(I, T) ), Ts), sum_list(Ts, S) ), Ins) :-
    findall([N], between(0, 30, N), Ins).
ti(sig(clamp, [x-int, lo-int, hi-int], int),
   [[5, 0, 10]-5, [-3, 0, 10]-0, [15, 0, 10]-10, [0, 0, 10]-0, [10, 0, 10]-10, [7, 2, 4]-4, [1, 2, 4]-2, [3, 2, 4]-3, [-8, -5, 5]-(-5), [9, -5, 5]-5],
   [[X, Lo, Hi], C]>>( X < Lo -> C = Lo ; X > Hi -> C = Hi ; C = X ), Ins) :-
    findall([X, Lo, Hi], ( between(-12, 12, X), between(-4, 4, Lo), member(D, [0, 1, 3, 7]), Hi is Lo + D ), Ins).
%% Since 2.17.0 four cases of three conditions (grade), the values ints
%% the facts give, and the smallest values first.
ti(sig(grade, [s-int, a-int, b-int, c-int], int),
   [[95, 50, 70, 90]-3, [75, 50, 70, 90]-2, [55, 50, 70, 90]-1, [20, 50, 70, 90]-0, [10, 5, 8, 12]-2, [8, 5, 8, 12]-2,
    [6, 5, 8, 12]-1, [3, 5, 8, 12]-0, [40, 10, 30, 40]-3, [31, 10, 30, 40]-2, [12, 10, 30, 40]-1, [0, 10, 30, 40]-0,
    [90, 60, 80, 85]-3, [84, 60, 80, 85]-2, [61, 60, 80, 85]-1, [59, 60, 80, 85]-0, [7, 1, 2, 3]-3, [2, 1, 2, 3]-2,
    [1, 1, 2, 3]-1, [-4, 1, 2, 3]-0, [33, 20, 25, 33]-3, [26, 20, 25, 33]-2, [24, 20, 25, 33]-1, [19, 20, 25, 33]-0],
   [[S, A, B, C], G]>>( S >= C -> G = 3 ; S >= B -> G = 2 ; S >= A -> G = 1 ; G = 0 ), Ins) :-
    findall([S, A, B, C], ( member(A-B-C, [1-2-3, 2-5-9, 0-4-8, 3-6-10, -5-0-5]), between(-7, 12, S) ), Ins).
%% Since 2.24.10 the form cases(big): five cases (letter_grade, the
%% values ints the facts give), values 13 in size in all
%% (direction_step on a board ten wide: 0 right, 1 left, 2 down, 3 up,
%% 4 stay) and conditions of size 7 (sign_of_sum).
ti(sig(letter_grade, [s-int, a-int, b-int, c-int, d-int], int),
   [[49, 50, 60, 70, 90]-0, [50, 50, 60, 70, 90]-1, [59, 50, 60, 70, 90]-1, [60, 50, 60, 70, 90]-2, [69, 50, 60, 70, 90]-2,
    [70, 50, 60, 70, 90]-3, [89, 50, 60, 70, 90]-3, [90, 50, 60, 70, 90]-4, [4, 5, 8, 12, 20]-0, [5, 5, 8, 12, 20]-1,
    [7, 5, 8, 12, 20]-1, [8, 5, 8, 12, 20]-2, [11, 5, 8, 12, 20]-2, [12, 5, 8, 12, 20]-3, [19, 5, 8, 12, 20]-3,
    [20, 5, 8, 12, 20]-4, [9, 10, 30, 40, 45]-0, [10, 10, 30, 40, 45]-1, [29, 10, 30, 40, 45]-1, [30, 10, 30, 40, 45]-2,
    [39, 10, 30, 40, 45]-2, [40, 10, 30, 40, 45]-3, [44, 10, 30, 40, 45]-3, [45, 10, 30, 40, 45]-4, [100, 60, 70, 80, 90]-4,
    [-3, 1, 2, 3, 4]-0, [7, 1, 2, 3, 4]-4],
   [[S, A, B, C, D], G]>>( S >= D -> G = 4 ; S >= C -> G = 3 ; S >= B -> G = 2 ; S >= A -> G = 1 ; G = 0 ), Ins) :-
    findall([S, A, B, C, D], ( member(A-B-C-D, [1-2-3-4, 0-3-6-9, -5-0-5-10, 2-4-6-8]), between(-7, 14, S) ), Ins).
ti(sig(direction_step, [p-int, d-int], int),
   [[44, 0]-45, [44, 1]-43, [44, 2]-54, [44, 3]-34, [44, 4]-44, [17, 0]-18, [17, 1]-16, [17, 2]-27, [17, 3]-7, [17, 4]-17,
    [60, 0]-61, [60, 1]-59, [60, 2]-70, [60, 3]-50, [60, 4]-60, [23, 0]-24, [23, 1]-22, [23, 2]-33, [23, 3]-13, [23, 4]-23],
   [[P, D], Q]>>( nth0(D, [1, -1, 10, -10, 0], K), Q is P + K ), Ins) :-
    findall([P, D], ( between(0, 99, P), between(0, 4, D) ), Ins).
ti(sig(sign_of_sum, [a-int, b-int, c-int], int),
   [[-9, -8, -6]-(-1), [-2, 3, -1]-0, [5, -3, 4]-1, [-7, 8, -4]-(-1), [0, 2, 1]-1, [7, -4, 6]-1, [-5, 7, -2]-0, [2, 1, 3]-1,
    [9, -5, -5]-(-1), [-3, 6, 0]-1, [4, 0, 5]-1, [-8, -6, -3]-(-1), [-1, 5, 2]-1, [6, -1, -6]-(-1), [-6, -7, -1]-(-1),
    [1, 4, 4]-1, [8, -2, -4]-1, [-4, -8, 1]-(-1), [3, 3, 6]-1, [-9, -3, -2]-(-1), [-2, 8, 3]-1, [5, 2, -5]-1,
    [-7, -4, 0]-(-1), [0, 7, 5]-1, [7, 1, -3]-1, [-5, -5, 2]-(-1), [2, 6, -6]-1, [9, 0, -1]-1, [-3, -6, 4]-(-1),
    [4, 5, -4]-1, [0, 0, 0]-0, [3, -3, 0]-0, [-2, 7, -5]-0, [5, -1, -4]-0, [1, 1, -2]-0],
   [[A, B, C], G]>>( S is A + B + C, ( S > 0 -> G = 1 ; S < 0 -> G = -1 ; G = 0 ) ), Ins) :-
    findall([A, B, C], ( between(-4, 4, A), between(-4, 4, B), between(-4, 4, C) ), Ins).
ti(sig(gcd, [a-int, b-int], int), [[12, 18]-6, [7, 5]-1, [0, 9]-9, [9, 0]-9, [-12, 18]-6, [100, 75]-25, [-20, 18]-2, [-9, 0]-9],
   [[A, B], G]>>(G is gcd(A, B)), Ins) :-
    findall([A, B], ( between(0, 12, I), between(0, 8, J), A is I * 7 - 20, B is J * 9 ), Ins).

ti_fps(0, S, _, _, S) :- !.
ti_fps(N, S0, T, U, S) :- N1 is N - 1, S1 is S0 + T, U1 is T * U, ti_fps(N1, S1, U, U1, S).

ti_fact(0, 1) :- !.
ti_fact(N, F) :- M is N - 1, ti_fact(M, F0), F is F0 * N.

ti_digit_sum(N, S) :- M is abs(N), number_codes(M, Cs), foldl([C, A0, A]>>(A is A0 + C - 0'0), Cs, 0, S).

ti_bits(0, 0) :- !.
ti_bits(N, B) :- M is N >> 1, ti_bits(M, B0), B is B0 + (N /\ 1).

ti_fib(N, F) :- ti_fib(N, 0, 1, F).
ti_fib(0, A, _, A) :- !.
ti_fib(N, A, B, F) :- M is N - 1, C is A + B, ti_fib(M, B, C, F).

ti_trib(N, F) :- ti_trib(N, 0, 0, 1, F).
ti_trib(0, A, _, _, A) :- !.
ti_trib(N, A, B, C, F) :- M is N - 1, D is A + B + C, ti_trib(M, B, C, D, F).

ti_tetra(N, F) :- ti_tetra(N, 0, 0, 0, 1, F).
ti_tetra(0, A, _, _, _, A) :- !.
ti_tetra(N, A, B, C, D, F) :- M is N - 1, E is A + B + C + D, ti_tetra(M, B, C, D, E, F).

ti_lists(Ins) :-
    set_random(seed(31)),
    findall([Xs], ( between(0, 40, K), L is K mod 9, length(Xs, L), maplist([X]>>(X is random(61) - 30), Xs) ), Ins).

forms :-
    section('the forms: each found from its facts and held to a reference elsewhere'),
    forall(ti(Sig, Fs0, Ref, Ins), ti_case(Sig, Fs0, Ref, Ins)).

ti_case(Sig, Fs0, Ref, Ins) :-
    Sig = sig(N, _, _),
    findall(fact(N, As, value(V)), member(As-V, Fs0), Fs),
    (   infer_definition(Sig, Fs, [deadline(30), verify(ti_verify(Sig, Fs))], Line),
        ti_program(Sig, Fs, Line, P)
    ->  findall(As-V-O, ( member(As, Ins), call(Ref, As, V),
                          program_call(P, N, As, [steps(2000000)], O), \+ ti_same(V, O) ), Bad0),
        ( Bad0 = [B|_] -> Bad = [B] ; Bad = [] ),
        format(atom(T), '~w: ~w', [N, Line]),
        check(T, Bad, []),
        forall(ti_line(N, L0), check(T, Line, L0))
    ;   check(N, none, found)
    ).

%% A line the search must give word for word (since 2.24.10: a negative
%% int the facts give is written (0 - 1), where it was (0 - - -1)).
ti_line(sign_of_sum, 'sign_of_sum(a, b, c) is 0 when (a + b) == (0 - c), 1 when (a + b) > (0 - c), and (0 - 1) otherwise').

ti_same(V, value(W)) :- ( V == W -> true ; number(V), number(W), abs(V - W) =< 1.0e-9 * max(1.0, abs(V)) ).

%% The real check of a sentence, as derive.pl reads a model's: it reads,
%% its sheet is built, the program is made and its facts hold.
ti_verify(Sig, Facts, Line) :-
    ti_program(Sig, Facts, Line, _).

ti_program(Sig, Facts, Line, P) :-
    Sig = sig(N, _, _),
    dv_definition(Line, Sig, Comp, Calls, []),
    Calls == [],
    C = c(N, Sig, '', def(Comp, [], [], Facts, [], Line)),
    dv_sheet(C, Sh, []),
    plan_program(t, [Sh], P, []),
    plan_examples(P, [Sh], []).

%% ---- strings and lists as the result (since 2.12.0) -----------------------------------
%%
%% tx(Sig, Facts, Reference, HeldOut) as ti/4, a string written as an
%% atom in a fact (the model's form) and as a string in a call.

tx(sig(reverse_string, [s-string], string), [[abc]-cba, ['']-'', [a]-a, [hello]-olleh, [ab]-ba],
   [[S], R]>>( string_chars(S, Cs), reverse(Cs, Rs), string_chars(R, Rs) ), Ins) :-
    tx_strings(Ins).
tx(sig(stutter, [s-string], string), [[abc]-aabbcc, ['']-'', [x]-xx, [ab]-aabb],
   [[S], R]>>( string_chars(S, Cs), foldl([C, A0, A]>>append(A0, [C, C], A), Cs, [], Ds), string_chars(R, Ds) ), Ins) :-
    tx_strings(Ins).
tx(sig(twice, [s-string], string), [[ab]-abab, ['']-'', [x]-xx, [abc]-abcabc],
   [[S], R]>>string_concat(S, S, R), Ins) :-
    tx_strings(Ins).
tx(sig(show, [n-int], string), [[5]-'5', [-12]-'-12', [0]-'0', [907]-'907'],
   [[N], R]>>( number_codes(N, Cs), string_codes(R, Cs) ), Ins) :-
    findall([N], between(-40, 40, N), Ins).
tx(sig(squares_upto, [n-int], 'list(int)'), [[3]-[1, 4, 9], [0]-[], [1]-[1], [5]-[1, 4, 9, 16, 25]],
   [[N], L]>>findall(Q, ( between(1, N, V), Q is V * V ), L), Ins) :-
    findall([N], between(0, 30, N), Ins).
tx(sig(reverse_list, [xs-'list(int)'], 'list(int)'), [[[1, 2, 3]]-[3, 2, 1], [[]]-[], [[5]]-[5], [[4, -1]]-[-1, 4]],
   [[Xs], R]>>reverse(Xs, R), Ins) :-
    ti_lists(Ins).
tx(sig(double_all, [xs-'list(int)'], 'list(int)'), [[[1, 2, 3]]-[2, 4, 6], [[]]-[], [[-4]]-[-8], [[0, 5]]-[0, 10]],
   [[Xs], R]>>maplist([X, Y]>>(Y is X * 2), Xs, R), Ins) :-
    ti_lists(Ins).
tx(sig(add_last, [xs-'list(int)', x-int], 'list(int)'), [[[1, 2], 3]-[1, 2, 3], [[], 5]-[5], [[7], 0]-[7, 0]],
   [[Xs, X], R]>>append(Xs, [X], R), Ins) :-
    ti_lists(Ins0), findall([Xs, X], ( member([Xs], Ins0), member(X, [-3, 0, 8]) ), Ins).
tx(sig(tail_of, [xs-'list(int)'], 'list(int)'), [[[1, 2, 3]]-[2, 3], [[5]]-[], [[4, 4]]-[4], [[9, 8, 7, 6]]-[8, 7, 6]],
   [[[_|T]], T]>>true, Ins) :-
    ti_lists(Ins0), exclude(==([[]]), Ins0, Ins).

%% Since 2.13.0 a list of strings and a list of lists, as the result and
%% as a parameter.
tx(sig(chars_of, [s-string], 'list(string)'), [[abc]-[a, b, c], ['']-[], [x]-[x], [hello]-[h, e, l, l, o]],
   [[S], L]>>( string_chars(S, Cs), maplist([C, X]>>atom_string(C, X), Cs, L) ), Ins) :-
    tx_strings(Ins).
tx(sig(suffixes, [s-string], 'list(string)'), [[abc]-[abc, bc, c], ['']-[], [x]-[x], [abcd]-[abcd, bcd, cd, d]],
   [[S], L]>>findall(X, ( string_length(S, N), N1 is N - 1, between(0, N1, B), sub_string(S, B, _, 0, X) ), L), Ins) :-
    tx_strings(Ins).
tx(sig(repeat_word, [s-string, n-int], 'list(string)'), [[ab, 3]-[ab, ab, ab], [x, 0]-[], [hi, 1]-[hi], [abc, 2]-[abc, abc]],
   [[S, N], L]>>findall(S, between(1, N, _), L), Ins) :-
    tx_strings(Ins0), findall([S, N], ( member([S], Ins0), member(N, [0, 1, 4]) ), Ins).
tx(sig(prefixes, [xs-'list(int)'], 'list(list(int))'),
   [[[1, 2, 3]]-[[1], [1, 2], [1, 2, 3]], [[]]-[], [[5]]-[[5]], [[4, -1]]-[[4], [4, -1]]],
   [[Xs], L]>>findall(P, ( append(P, _, Xs), P \== [] ), L), Ins) :-
    ti_lists(Ins).
tx(sig(singletons, [xs-'list(int)'], 'list(list(int))'),
   [[[1, 2, 3]]-[[1], [2], [3]], [[]]-[], [[5]]-[[5]], [[4, -1]]-[[4], [-1]]],
   [[Xs], L]>>maplist([X, [X]]>>true, Xs, L), Ins) :-
    ti_lists(Ins).
tx(sig(first_row, [m-'list(list(int))'], 'list(int)'),
   [[[[1, 2], [3, 4]]]-[1, 2], [[[5]]]-[5], [[[7, 8, 9], []]]-[7, 8, 9], [[[], [1]]]-[]],
   [[[R|_]], R]>>true, Ins) :-
    Ins = [[[[1, 2], [3, 4]]], [[[0]]], [[[6, 5, 4], [3]]], [[[], []]], [[[9, 9], [1], [2]]]].
tx(sig(diagonal, [m-'list(list(int))'], 'list(int)'),
   [[[[1, 2], [3, 4]]]-[1, 4], [[]]-[], [[[5]]]-[5], [[[1, 2, 3], [4, 5, 6], [7, 8, 9]]]-[1, 5, 9]],
   [[M], D]>>findall(X, ( nth0(I, M, R), nth0(I, R, X) ), D), Ins) :-
    Ins = [[[]], [[[0]]], [[[2, 7], [1, 8]]], [[[3, 1, 4], [1, 5, 9], [2, 6, 5]]], [[[9, 8, 7, 6], [5, 4, 3, 2], [1, 0, -1, -2], [-3, -4, -5, -6]]]].
tx(sig(word_lengths, [ws-'list(string)'], 'list(int)'),
   [[[ab, c]]-[2, 1], [[]]-[], [[hello]]-[5], [['', xyz, de]]-[0, 3, 2]],
   [[Ws], L]>>maplist([W, N]>>string_length(W, N), Ws, L), Ins) :-
    tx_words(Ins).
tx(sig(concat_all, [ws-'list(string)'], string),
   [[[ab, c]]-abc, [[]]-'', [[hello]]-hello, [['', xyz, de]]-xyzde],
   [[Ws], S]>>( atomic_list_concat(Ws, A), atom_string(A, S) ), Ins) :-
    tx_words(Ins).

%% Since 2.14.0 a list of floats, a list of lists of strings and a list
%% of lists of floats, as the result and as a parameter.
tx(sig(halves, [xs-'list(int)'], 'list(float)'),
   [[[2, 3]]-[1.0, 1.5], [[]]-[], [[5]]-[2.5], [[-4, 1, 0]]-[-2.0, 0.5, 0.0]],
   [[Xs], L]>>maplist([X, Y]>>(Y is X / 2.0), Xs, L), Ins) :-
    ti_lists(Ins).
tx(sig(scale, [xs-'list(float)', k-float], 'list(float)'),
   [[[1.5, 2.0], 2.0]-[3.0, 4.0], [[], 3.0]-[], [[0.5], -1.0]-[-0.5], [[1.0, 2.0, 3.0], 0.5]-[0.5, 1.0, 1.5]],
   [[Xs, K], L]>>maplist([X, Y]>>(Y is X * K), Xs, L), Ins) :-
    tx_floats(Ins0), findall([Xs, K], ( member([Xs], Ins0), member(K, [-2.0, 0.0, 0.25, 3.0]) ), Ins).
tx(sig(total_f, [xs-'list(float)'], float),
   [[[1.5, 2.5]]-4.0, [[]]-0.0, [[0.25]]-0.25, [[1.0, -3.5, 2.0]]-(-0.5)],
   [[Xs], S]>>foldl([X, A0, A]>>(A is A0 + X), Xs, 0.0, S), Ins) :-
    tx_floats(Ins).
tx(sig(float_singletons, [xs-'list(float)'], 'list(list(float))'),
   [[[1.5, 2.0]]-[[1.5], [2.0]], [[]]-[], [[0.5]]-[[0.5]], [[3.0, -1.0, 2.5]]-[[3.0], [-1.0], [2.5]]],
   [[Xs], L]>>maplist([X, [X]]>>true, Xs, L), Ins) :-
    tx_floats(Ins).
tx(sig(wrap_words, [ws-'list(string)'], 'list(list(string))'),
   [[[ab, c]]-[[ab], [c]], [[]]-[], [[hello]]-[[hello]], [['', x, yz]]-[[''], [x], [yz]]],
   [[Ws], L]>>maplist([W, [W]]>>true, Ws, L), Ins) :-
    tx_words(Ins).
tx(sig(word_prefixes, [ws-'list(string)'], 'list(list(string))'),
   [[[a, b, c]]-[[a], [a, b], [a, b, c]], [[]]-[], [[x]]-[[x]], [[hi, yo]]-[[hi], [hi, yo]]],
   [[Ws], L]>>findall(P, ( append(P, _, Ws), P \== [] ), L), Ins) :-
    tx_words(Ins).
tx(sig(first_words, [m-'list(list(string))'], 'list(string)'),
   [[[[a, b], [c]]]-[a, c], [[]]-[], [[[x, y, z]]]-[x], [[[p], [q], [r, s]]]-[p, q, r]],
   [[M], L]>>maplist([[W|_], W]>>true, M, L), Ins) :-
    findall([M], ( member(M0, [[], [[a]], [[ab, cd], [ef]], [[x, y], [z], ['', w]]]),
                   maplist([R0, R]>>maplist([A, S]>>atom_string(A, S), R0, R), M0, M) ), Ins).

%% Since 2.15.0 a list of lists of lists, as the result and as a
%% parameter.
tx(sig(wrap_rows, [m-'list(list(int))'], 'list(list(list(int)))'),
   [[[[1, 2], [3]]]-[[[1, 2]], [[3]]], [[]]-[], [[[5]]]-[[[5]]], [[[], [7, 8]]]-[[[]], [[7, 8]]]],
   [[M], L]>>maplist([R, [R]]>>true, M, L), Ins) :-
    Ins = [[[]], [[[0]]], [[[2, 7], [1, 8]]], [[[3, 1, 4], [], [2, 6, 5]]]].
tx(sig(corners, [t-'list(list(list(int)))'], 'list(int)'),
   [[[[[1, 2], [3]], [[4]]]]-[1, 4], [[]]-[], [[[[5, 6]]]]-[5], [[[[7]], [[8, 9], [0]], [[1]]]]-[7, 8, 1]],
   [[T], L]>>maplist([[[X|_]|_], X]>>true, T, L), Ins) :-
    Ins = [[[]], [[[[0]]]], [[[[2, 7], [1]], [[8]]]], [[[[3]], [[1, 4]], [[2, 6], [5]]]]].

texts :-
    section('strings and lists as the result'),
    forall(tx(Sig, Fs0, Ref, Ins), ti_case(Sig, Fs0, Ref, Ins)).

tx_strings(Ins) :-
    findall([S], ( member(A, ['', a, ab, xyz, hello, 'a b c', racecar, 'Zz9']), atom_string(A, S) ), Ins).

tx_floats(Ins) :-
    findall([Xs], member(Xs, [[], [1.0], [0.5, -2.25], [3.0, 3.0, -1.5], [10.0, 0.125, -7.5, 2.0]]), Ins).

tx_words(Ins) :-
    findall([Ws], ( member(As, [[], [a], [ab, cd], ['', x], [hello, world, '!']]),
                    maplist([A, W]>>atom_string(A, W), As, Ws) ), Ins).

%% ---- a fold inside a formula (since 2.12.0) ------------------------------------------
%%
%% The fold is a helper concept the search names and defines: the
%% program is the concept's sheet and the helper's.

tn(sig(is_perfect, [n-int], bool),
   [[6]-true, [28]-true, [1]-false, [12]-false, [8]-false, [0]-false, [496]-true, [2]-false, [20]-false],
   [[N], B]>>( N > 0, aggregate_all(sum(D), ( between(1, N, D), D < N, N mod D =:= 0 ), N) -> B = true ; B = false ), Ins) :-
    findall([N], between(0, 120, N), Ins).
tn(sig(abundance, [n-int], int),
   [[6]-0, [12]-4, [1]-(-1), [8]-(-1), [18]-3, [20]-2, [7]-(-6)],
   [[N], A]>>( aggregate_all(sum(D), ( between(1, N, D), N mod D =:= 0 ), S), A is S - 2 * N ), Ins) :-
    findall([N], between(1, 120, N), Ins).

%% Since 2.13.0: a fold of a formula of size 5 (sq_floor, the greatest
%% square at most n: the count of v with v * v <= n, squared), and two
%% folds, each a helper (mean_divisor: the sum of the divisors quot their
%% number; divisor_score: the sum of the divisors plus their number).
tn(sig(sq_floor, [n-int], int),
   [[0]-0, [1]-1, [3]-1, [4]-4, [8]-4, [9]-9, [15]-9, [16]-16, [26]-25, [100]-100],
   [[N], Q]>>( R is truncate(sqrt(N)), ( (R + 1) * (R + 1) =< N -> R1 is R + 1 ; R * R > N -> R1 is R - 1 ; R1 = R ), Q is R1 * R1 ), Ins) :-
    findall([N], between(0, 150, N), Ins).
tn(sig(mean_divisor, [n-int], int),
   [[1]-1, [6]-3, [12]-4, [7]-4, [10]-4, [9]-4, [15]-6, [28]-9],
   [[N], M]>>( aggregate_all(sum(D), ( between(1, N, D), N mod D =:= 0 ), S), aggregate_all(count, ( between(1, N, D), N mod D =:= 0 ), C), M is S // C ), Ins) :-
    findall([N], between(1, 120, N), Ins).
tn(sig(divisor_score, [n-int], int),
   [[1]-2, [6]-16, [12]-34, [7]-10, [10]-22, [9]-16, [15]-28, [28]-62],
   [[N], M]>>( aggregate_all(sum(D), ( between(1, N, D), N mod D =:= 0 ), S), aggregate_all(count, ( between(1, N, D), N mod D =:= 0 ), C), M is S + C ), Ins) :-
    findall([N], between(1, 120, N), Ins).

%% Since 2.14.0: three folds, each a helper (odd_divisor_mix: the
%% number of the divisors, their sum and the number of the odd ones).
tn(sig(odd_divisor_mix, [n-int], int),
   [[1]-3, [6]-18, [12]-36, [7]-12, [10]-24, [9]-19, [15]-32, [28]-64, [16]-37],
   [[N], M]>>( findall(D, ( between(1, N, D), N mod D =:= 0 ), Ds), length(Ds, C), sum_list(Ds, S),
               include([D]>>(D mod 2 =:= 1), Ds, Os), length(Os, O), M is C + S + O ), Ins) :-
    findall([N], between(1, 120, N), Ins).

%% Since 2.14.0: a fold of a fold, the inner fold a helper of one
%% parameter (count_primes: the number of v whose divisors are two;
%% odd_divisor_total: the sum of the numbers of odd divisors; count_perfects:
%% the number of v whose divisors sum to 2v, 500 run directly).
tn(sig(count_primes, [n-int], int),
   [[0]-0, [1]-0, [2]-1, [3]-2, [10]-4, [20]-8, [30]-10, [100]-25],
   [[N], C]>>aggregate_all(count, ( between(2, N, V), \+ ( between(2, V, D), D * D =< V, V mod D =:= 0 ) ), C), Ins) :-
    findall([N], between(0, 150, N), Ins).
tn(sig(odd_divisor_total, [n-int], int),
   [[0]-0, [1]-1, [2]-2, [3]-4, [4]-5, [6]-9, [10]-17, [12]-21, [30]-66],
   [[N], S]>>aggregate_all(sum(C), ( between(1, N, V), aggregate_all(count, ( between(1, V, D), V mod D =:= 0, D mod 2 =:= 1 ), C) ), S), Ins) :-
    findall([N], between(0, 100, N), Ins).
tn(sig(count_perfects, [n-int], int),
   [[1]-0, [5]-0, [6]-1, [27]-1, [28]-2, [30]-2, [100]-2, [500]-3],
   [[N], C]>>aggregate_all(count, ( between(1, N, V), aggregate_all(sum(D), ( between(1, V, D), V mod D =:= 0 ), S), S =:= 2 * V ), C), Ins) :-
    findall([N], between(0, 120, N), Ins).

%% Since 2.15.0: four folds (odd_divisor_blend: the number of the divisors
%% times their sum, less the number of the odd ones times the number of
%% the even ones), and three folds for a bool (odd_sum_over_divisors:
%% the number of the divisors times their sum under the sum of the odd
%% numbers up to n).
tn(sig(odd_divisor_blend, [n-int], int),
   [[1]-1, [2]-5, [3]-8, [4]-19, [6]-44, [7]-16, [9]-39, [10]-68, [12]-160, [15]-96, [16]-151, [28]-328],
   [[N], M]>>( findall(D, ( between(1, N, D), N mod D =:= 0 ), Ds), length(Ds, C), sum_list(Ds, S),
               include([D]>>(D mod 2 =:= 1), Ds, Os), length(Os, O), E is C - O, M is C * S - O * E ), Ins) :-
    findall([N], between(1, 120, N), Ins).
tn(sig(odd_sum_over_divisors, [n-int], bool),
   [[0]-false, [1]-false, [4]-false, [9]-false, [11]-true, [12]-false, [13]-true, [16]-false, [17]-true,
    [21]-false, [25]-true, [26]-true, [30]-false, [44]-false, [45]-true, [60]-false, [64]-true, [72]-false, [96]-false, [100]-true, [108]-false,
    [120]-false],
   [[N], B]>>( findall(D, ( between(1, N, D), N mod D =:= 0 ), Ds), length(Ds, C), sum_list(Ds, S),
               aggregate_all(sum(V), ( between(1, N, V), V mod 2 =:= 1 ), SO),
               ( C * S < SO -> B = true ; B = false ) ), Ins) :-
    findall([N], between(0, 120, N), Ins).

%% Since 2.15.0: a fold of a fold of two parameters (totient: the number
%% of v whose common divisors with n are one; the helper of n and m).
tn(sig(totient, [n-int], int),
   [[1]-1, [2]-1, [3]-2, [4]-2, [5]-4, [6]-2, [7]-6, [8]-4, [9]-6, [10]-4, [12]-4, [30]-8, [36]-12],
   [[N], C]>>aggregate_all(count, ( between(1, N, V), G is gcd(N, V), G =:= 1 ), C), Ins) :-
    findall([N], between(0, 120, N), Ins).

%% Since 2.16.0: a fold of a fold of a fold, two helpers the search
%% names together, the one's definition a call of the other
%% (cumulative_prime_count: the sum over v of the number of primes up to
%% v).
tn(sig(cumulative_prime_count, [n-int], int),
   [[0]-0, [1]-0, [2]-1, [3]-3, [4]-5, [5]-8, [6]-11, [7]-15, [8]-19, [10]-27, [12]-37, [20]-91, [30]-181],
   [[N], S]>>aggregate_all(sum(C), ( between(1, N, V), tn_pi(V, C) ), S), Ins) :-
    findall([N], between(0, 80, N), Ins).

%% Since 2.17.0: two folds that share a helper, a formula of the two
%% (mean_prime: the sum of the primes up to n quot their number); no
%% fact below 2, where the number is 0.
tn(sig(mean_prime, [n-int], int),
   [[2]-2, [3]-2, [4]-2, [5]-3, [6]-3, [7]-4, [8]-4, [10]-4, [11]-5, [12]-5, [13]-6, [20]-9, [30]-12],
   [[N], M]>>( aggregate_all(count, ( between(2, N, W), tn_prime(W) ), Cn),
               aggregate_all(sum(W), ( between(2, N, W), tn_prime(W) ), Sm),
               M is Sm // Cn ), Ins) :-
    findall([N], between(2, 80, N), Ins).

%% Since 2.17.0: a fold four folds deep, three helpers each a fold of
%% the next's values (double_cumulative_prime_count: the sum over v of
%% cumulative_prime_count(v)); the inputs to 30, the program's work
%% growing as n to the fourth.
tn(sig(double_cumulative_prime_count, [n-int], int),
   [[0]-0, [1]-0, [2]-1, [3]-4, [4]-9, [5]-17, [6]-28, [7]-43, [8]-62, [10]-112, [12]-181, [20]-706, [30]-2095],
   [[N], S]>>aggregate_all(sum(C), ( between(1, N, V), aggregate_all(sum(P), ( between(1, V, W), tn_pi(W, P) ), C) ), S), Ins) :-
    findall([N], between(0, 30, N), Ins).

%% Since 2.24.12: a fold five folds deep, four helpers each a fold of the
%% next's values (triple_cumulative_prime_count: the sum over v of
%% double_cumulative_prime_count(v)); the inputs to 20, the program's
%% work growing as n to the fifth.
tn(sig(triple_cumulative_prime_count, [n-int], int),
   [[0]-0, [1]-0, [2]-1, [3]-5, [4]-14, [5]-31, [6]-59, [7]-102, [8]-164, [10]-361, [12]-686, [20]-4210],
   [[N], S]>>aggregate_all(sum(C), ( between(1, N, V), aggregate_all(sum(D), ( between(1, V, W), aggregate_all(sum(P), ( between(1, W, U), tn_pi(U, P) ), D) ), C) ), S), Ins) :-
    findall([N], between(0, 20, N), Ins).

%% Since 2.24.12: two folds that share a helper over different ranges
%% (primes_between: the number of the primes from n + 1 to n + n, the
%% primes up to n + n less the primes up to n).
tn(sig(primes_between, [n-int], int),
   [[0]-0, [1]-1, [2]-1, [3]-1, [4]-2, [5]-1, [6]-2, [7]-2, [8]-2, [10]-4, [12]-4, [15]-4, [20]-4, [25]-6, [30]-7],
   [[N], C]>>( N2 is N + N, tn_pi(N2, A), tn_pi(N, B), C is A - B ), Ins) :-
    findall([N], between(0, 60, N), Ins).

%% Since 2.24.12: a helper of a helper of two parameters
%% (cumulative_totient: the sum over v of the totient of v, the
%% totient's helper of v and of a second parameter).
tn(sig(cumulative_totient, [n-int], int),
   [[0]-0, [1]-1, [2]-2, [3]-4, [4]-6, [5]-10, [6]-12, [7]-18, [8]-22, [10]-32, [12]-46, [15]-72, [20]-128, [30]-278],
   [[N], S]>>aggregate_all(sum(C), ( between(1, N, V), aggregate_all(count, ( between(1, V, W), G is gcd(V, W), G =:= 1 ), C) ), S), Ins) :-
    findall([N], between(0, 60, N), Ins).

tn_pi(V, C) :- aggregate_all(count, ( between(2, V, W), \+ ( between(2, W, D), D * D =< W, W mod D =:= 0 ) ), C).

tn_prime(W) :- W >= 2, \+ ( between(2, W, D), D * D =< W, W mod D =:= 0 ).

inner :-
    section('a fold inside a formula: a helper concept the search defines'),
    forall(tn(Sig, Fs0, Ref, Ins), tn_case(Sig, Fs0, Ref, Ins, [])),
    %% since 2.16.0, the formula over a fold of a fold, the second stage
    %% of nested3, the forms before it left out
    findall([N], between(0, 80, N), Ins3),
    tn_case(sig(twice_prime_count, [n-int], int),
            [[0]-0, [1]-0, [2]-2, [3]-4, [4]-4, [5]-6, [6]-6, [7]-8, [8]-8, [10]-8, [12]-10, [20]-16, [30]-20],
            [[N], C]>>( tn_pi(N, P), C is 2 * P ), Ins3,
            [exclude([affine, count, first, fold(sum), fold(product), fold(greatest), fold(least), formula(7), cases, iterate, inner, nested, nested2])]).

tn_case(Sig, Fs0, Ref, Ins, Opts) :-
    Sig = sig(N, _, _),
    findall(fact(N, As, value(V)), member(As-V, Fs0), Fs),
    (   infer_definition(Sig, Fs, [deadline(60), helpers(true), verify(tn_verify(Sig, Fs))|Opts], Line),
        infer_line_helpers(Line, Hs),
        tn_program(Sig, Fs, Line, P)
    ->  findall(As-V-O, ( member(As, Ins), call(Ref, As, V),
                          program_call(P, N, As, [steps(2000000)], O), \+ ti_same(V, O) ), Bad0),
        ( Bad0 = [B|_] -> Bad = [B] ; Bad = [] ),
        findall(HL, ( member(H, Hs), arg(2, H, HL) ), HLs),
        format(atom(T), '~w: ~w; ~w', [N, Line, HLs]),
        check(T, Bad, [])
    ;   check(N, none, found)
    ).

tn_verify(Sig, Facts, Line) :-
    tn_program(Sig, Facts, Line, _).

tn_program(Sig, Facts, Line, P) :-
    Sig = sig(N, Ps, _),
    infer_line_helpers(Line, Hs),
    Hs \== [],
    %% since 2.16.0 a helper may call another (nested3)
    findall(Sh, ( member(H, Hs), tn_helper_sig(H, Ps, HN, HL, HF, HSig),
                  dv_definition(HL, HSig, HC, HCalls, []),
                  dv_sheet(c(HN, HSig, '', def(HC, [], [], HF, HCalls, HL)), Sh, []) ), HShs),
    length(Hs, NH), length(HShs, NH),
    dv_definition(Line, Sig, Comp, Calls, []),
    C = c(N, Sig, '', def(Comp, [], [], Facts, Calls, Line)),
    dv_sheet(C, Sh, []),
    plan_program(t, [Sh|HShs], P, []),
    plan_examples(P, [Sh|HShs], []).

%% A helper of the concept's parameters (a fold inside a formula), of
%% one int parameter (since 2.14.0, a fold of a fold: on(P, Lo)), or of
%% two (since 2.15.0: on2(P, Q, Lo)).
tn_helper_sig(helper(HN, HL, HF), Ps, HN, HL, HF, sig(HN, Ps, int)).
tn_helper_sig(helper(HN, HL, HF, on(P, _)), _, HN, HL, HF, sig(HN, [P-int], int)).
tn_helper_sig(helper(HN, HL, HF, on2(P, Q, _)), _, HN, HL, HF, sig(HN, [P-int, Q-int], int)).

%% ---- the concepts the search knows (since 2.15.0) ------------------------------------
%%
%% concepts(Ks): a known concept is a leaf of the search, its call run by
%% its closure (in derive.pl the concept's program).

tk(sig(count_primes, [n-int], int), [[0]-0, [1]-0, [2]-1, [3]-2, [10]-4, [20]-8, [30]-10, [100]-25],
   'count_primes(n) is the number of v from 1 to n such that is_prime(v)').
tk(sig(next_prime_gap, [n-int], int), [[2]-1, [3]-2, [5]-2, [7]-4, [11]-2, [13]-4, [23]-6],
   'next_prime_gap(n) is the least v from 1 to n such that is_prime(n + v), or -1 if there is none').
tk(sig(fib_sum, [n-int], int), [[0]-0, [1]-1, [2]-2, [3]-4, [4]-7, [5]-12, [6]-20, [10]-143],
   'Start with x = n, s = 0. While x > 0, x becomes x - 1, s becomes s + fib(x). fib_sum(n) is s').
%% Since 2.16.0 a call on a bigger formula, 1 + v * v (v * v a piece the
%% word `square' gives).
tk(sig(square_plus_one_primes, [n-int], int), [[0]-0, [1]-1, [2]-2, [3]-2, [4]-3, [5]-3, [6]-4, [10]-5, [14]-6, [20]-8, [30]-10, [40]-12],
   'square_plus_one_primes(n) is the number of v from 1 to n such that is_prime(1 + (v * v))').

%% Since 2.17.0 a concept of two parameters on a bigger formula, and the
%% formulas of size 7 first where the name speaks of a known concept of
%% the concept's type (before the folds the search gave the sum of the
%% squares of binomial(n, v), right and bigger).
tk2(sig(central_binomial, [n-int], int), [[0]-1, [1]-2, [2]-6, [3]-20, [4]-70, [5]-252, [6]-924, [8]-12870, [10]-184756],
    'central_binomial(n) is binomial(n + n, n)').
tk2(sig(odd_central_binomial, [n-int], int), [[0]-1, [1]-3, [2]-10, [3]-35, [4]-126, [5]-462, [6]-1716, [8]-24310, [10]-352716],
    'odd_central_binomial(n) is binomial(n + (1 + n), n)').
%% Since 2.24.9 a concept of two parameters on two formulas, one of them
%% bigger than an operation of two leaves.
tk2(sig(shifted_binomial, [n-int], int), [[0]-0, [1]-0, [2]-5, [3]-252, [4]-12376, [5]-657800, [6]-38608020, [7]-2505433700, [8]-179013799328],
    'shifted_binomial(n) is binomial(1 + (n * n), 2 + n)').

%% Since 2.24.9 a concept of three parameters: on three leaves, and on a
%% formula and two leaves.
tk3(sig(clamped_value, [n-int], int), [[-3]-0, [0]-0, [4]-4, [7]-7, [10]-10, [12]-10, [25]-10],
    'clamped_value(n) is clamp(n, 0, 10)').
tk3(sig(clamped_twice, [n-int], int), [[-2]-0, [0]-0, [1]-2, [3]-6, [4]-8, [5]-10, [6]-10, [9]-10],
    'clamped_twice(n) is clamp(n + n, 0, 10)').

known :-
    section('the concepts the search knows: a call of each is a leaf'),
    Ks = [known(is_prime, [int], bool, tk_prime), known(fib, [int], int, tk_fib)],
    forall(tk(Sig, Fs0, Want),
           ( Sig = sig(N, _, _),
             findall(fact(N, As, value(V)), member(As-V, Fs0), Fs),
             ( infer_definition(Sig, Fs, [deadline(30), concepts(Ks)], Line) -> true ; Line = none ),
             check(N, Line, Want) )),
    Ks2 = [known(binomial, [int, int], int, tk_binom), known(is_prime, [int], bool, tk_prime)],
    forall(tk2(Sig, Fs0, Want),
           ( Sig = sig(N, _, _),
             findall(fact(N, As, value(V)), member(As-V, Fs0), Fs),
             ( infer_definition(Sig, Fs, [deadline(30), concepts(Ks2)], Line) -> true ; Line = none ),
             check(N, Line, Want) )),
    Ks3 = [known(clamp, [int, int, int], int, tk_clamp)],
    forall(tk3(Sig, Fs0, Want),
           ( Sig = sig(N, _, _),
             findall(fact(N, As, value(V)), member(As-V, Fs0), Fs),
             ( infer_definition(Sig, Fs, [deadline(30), concepts(Ks3)], Line) -> true ; Line = none ),
             check(N, Line, Want) )),
    Sig1 = sig(count_primes, [n-int], int),
    findall(fact(count_primes, As, value(V)), ( tk(Sig1, Fs1, _), member(As-V, Fs1) ), Fs2),
    ( infer_definition(Sig1, Fs2, [deadline(3)], L2) -> true ; L2 = none ),
    yes_no(sub_atom(L2, _, _, _, 'is_prime('), Y2),
    check('no concept known: no call of one', Y2, no).

tk_binom([N, K], B) :-
    integer(N), integer(K),
    (   ( K < 0 ; K > N ) -> B = 0
    ;   K1 is min(K, N - K),
        (   K1 =:= 0 -> B = 1
        ;   numlist(1, K1, Js),
            foldl([J, A0, A]>>( A is A0 * (N - J + 1) // J ), Js, 1, B)
        )
    ).

tk_clamp([X, Lo, Hi], V) :- V is max(Lo, min(Hi, X)).

tk_prime([N], B) :- ( N > 1, \+ ( between(2, N, D), D * D =< N, N mod D =:= 0 ) -> B = true ; B = false ).

tk_fib([N], F) :- N >= 0, N =< 90, tk_fib(N, 0, 1, F).

tk_fib(0, A, _, A) :- !.
tk_fib(N, A, B, F) :- N1 is N - 1, C is A + B, tk_fib(N1, B, C, F).

%% ---- what the search refuses ----------------------------------------------------------

refused :-
    section('what the search refuses'),
    yes_no(infer_definition(sig(f, [n-int], int), [fact(f, [1], value(2)), fact(f, [1], value(3))], [deadline(2)], _), Y1),
    check('two outcomes of one input', Y1, no),
    yes_no(infer_definition(sig(f, [n-int], 'list(list(list(list(int))))'), [fact(f, [1], value([[[[1]]]]))], [deadline(2)], _), Y2),
    check('a list four deep as the result: the model\'s definition is kept', Y2, no),
    yes_no(infer_definition(sig(f, [n-int], int), [fact(f, [1], value(2))], [deadline(2), verify(fail_all)], _), Y3),
    check('no candidate the check holds', Y3, no).

fail_all(_) :- fail.

%% ---- the search's clock (since 2.24.13) -----------------------------------------------
%%
%% The clock is the search's steps, 20 million a second: a search its
%% deadline ends makes the deadline's steps, the same at each run
%% (through 2.24.12 the clock was cputime, and the steps changed at each
%% run: 105 to 109 million in 6 s on the box of 2.24.12).

search_clock :-
    section('the search\'s clock: its steps'),
    findall(fact(noise, [N], value(V)), nth1(N, [7, 3, 19, 2, 11, 40, 1, 23, 5, 17], V), Fs),
    clock_steps(Fs, U1, L1),
    clock_steps(Fs, U2, _),
    check('no definition of the noise', L1, none),
    check('the same steps at each run', U1, U2),
    ( U1 >= 80000000, U1 < 81000000 -> In = yes ; In = U1 ),
    check('the deadline\'s steps: 4 s is 80 million', In, yes).

clock_steps(Fs, U, L) :-
    statistics(inferences, I0),
    ( infer_definition(sig(noise, [n-int], int), Fs, [deadline(4)], L0) -> L = L0 ; L = none ),
    statistics(inferences, I1),
    U is I1 - I0.

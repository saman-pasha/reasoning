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
    forall(member(S, [words, forms, texts, inner, refused]), once(S)),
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
ti(sig(gcd, [a-int, b-int], int), [[12, 18]-6, [7, 5]-1, [0, 9]-9, [9, 0]-9, [-12, 18]-6, [100, 75]-25, [-20, 18]-2, [-9, 0]-9],
   [[A, B], G]>>(G is gcd(A, B)), Ins) :-
    findall([A, B], ( between(0, 12, I), between(0, 8, J), A is I * 7 - 20, B is J * 9 ), Ins).

ti_fact(0, 1) :- !.
ti_fact(N, F) :- M is N - 1, ti_fact(M, F0), F is F0 * N.

ti_digit_sum(N, S) :- M is abs(N), number_codes(M, Cs), foldl([C, A0, A]>>(A is A0 + C - 0'0), Cs, 0, S).

ti_bits(0, 0) :- !.
ti_bits(N, B) :- M is N >> 1, ti_bits(M, B0), B is B0 + (N /\ 1).

ti_fib(N, F) :- ti_fib(N, 0, 1, F).
ti_fib(0, A, _, A) :- !.
ti_fib(N, A, B, F) :- M is N - 1, C is A + B, ti_fib(M, B, C, F).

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
        check(T, Bad, [])
    ;   check(N, none, found)
    ).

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

tx_strings(Ins) :-
    findall([S], ( member(A, ['', a, ab, xyz, hello, 'a b c', racecar, 'Zz9']), atom_string(A, S) ), Ins).

texts :-
    section('strings and lists as the result'),
    forall(tx(Sig, Fs0, Ref, Ins), ti_case(Sig, Fs0, Ref, Ins)).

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

inner :-
    section('a fold inside a formula: a helper concept the search defines'),
    forall(tn(Sig, Fs0, Ref, Ins), tn_case(Sig, Fs0, Ref, Ins)).

tn_case(Sig, Fs0, Ref, Ins) :-
    Sig = sig(N, _, _),
    findall(fact(N, As, value(V)), member(As-V, Fs0), Fs),
    (   infer_definition(Sig, Fs, [deadline(30), helpers(true), verify(tn_verify(Sig, Fs))], Line),
        infer_line_helpers(Line, Hs),
        tn_program(Sig, Fs, Line, P)
    ->  findall(As-V-O, ( member(As, Ins), call(Ref, As, V),
                          program_call(P, N, As, [steps(2000000)], O), \+ ti_same(V, O) ), Bad0),
        ( Bad0 = [B|_] -> Bad = [B] ; Bad = [] ),
        findall(HL, member(helper(_, HL, _), Hs), HLs),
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
    findall(Sh, ( member(helper(HN, HL, HF), Hs), HSig = sig(HN, Ps, int),
                  dv_definition(HL, HSig, HC, [], []),
                  dv_sheet(c(HN, HSig, '', def(HC, [], [], HF, [], HL)), Sh, []) ), HShs),
    length(Hs, NH), length(HShs, NH),
    dv_definition(Line, Sig, Comp, Calls, []),
    C = c(N, Sig, '', def(Comp, [], [], Facts, Calls, Line)),
    dv_sheet(C, Sh, []),
    plan_program(t, [Sh|HShs], P, []),
    plan_examples(P, [Sh|HShs], []).

%% ---- what the search refuses ----------------------------------------------------------

refused :-
    section('what the search refuses'),
    yes_no(infer_definition(sig(f, [n-int], int), [fact(f, [1], value(2)), fact(f, [1], value(3))], [deadline(2)], _), Y1),
    check('two outcomes of one input', Y1, no),
    yes_no(infer_definition(sig(f, [n-int], 'list(list(int))'), [fact(f, [1], value([[1]]))], [deadline(2)], _), Y2),
    check('a list of lists as the result: the model\'s definition is kept', Y2, no),
    yes_no(infer_definition(sig(f, [n-int], int), [fact(f, [1], value(2))], [deadline(2), verify(fail_all)], _), Y3),
    check('no candidate the check holds', Y3, no).

fail_all(_) :- fail.

%% coding/plan/infer.pl -- the REASONING finds a definition from facts
%% (since 2.10.0): method B's own inference, before it asks the model.
%%
%%     infer_definition(+Sig, +Facts, +Options, -Line)
%%     infer_line_helpers(+Line, -Helpers)
%%     infer_words(+Name, -Words)
%%
%% The owner (2026-12-13): "So reasoning couldn't solve anything and asks
%% every little steps from the model, review and try use less model call
%% and use more reasoning inference power in method B". Here the
%% reasoning WRITES definitions itself, in the definition language that
%% coding/plan/derive.pl reads (`count_divisors(n) is the number of v
%% from 1 to n such that (n rem v) == 0'), and keeps the first under which
%% every fact holds. The model is then a source of facts: the outcomes it
%% gives are the specification, and the reasoning finds the function.
%%
%% THE SEARCH. The candidates are enumerated SMALLEST FIRST (Occam: the
%% fewest parts that fit the facts) in each form of the language:
%%
%%   formula   H is E.
%%   cases     H is E1 when C, and E2 otherwise.
%%   count     H is the number of v from A to B such that C.
%%   fold      H is the sum (product, greatest, least) of E for v from A
%%             to B[, starting from S].
%%   first     H is the least v from A to B such that C, or E if there is
%%             none.
%%   every     H is true when C for every (some) v from A to B.
%%   iterate   Start with x = .., s = ... While C, x becomes .., s becomes
%%             ... H is s.
%%
%% Each formula is grown bottom-up from the parameters, the variable, the
%% states and a few constants (0, 1, 2, 10), by + - * quot rem abs, the
%% comparisons, and, or, not, len, xs[i] and if-then-else. An expression
%% that gives the SAME values as a smaller one on every input of the facts
%% is dropped (observational equivalence): two that agree on all the facts
%% cannot be told apart by them, and the smaller is the one Occam keeps.
%% A fast evaluator of its own (inf_eval/3) runs the candidates on the
%% facts; the meaning of every construct is the IR's (coding/ir/
%% program.pl): an int of 64 bits whose overflow raises, quot toward zero,
%% rem with the sign of its left side, / always a float.
%%
%% THE WORDS OF THE NAME are the reasoning's own hints (inf_word/2): `count'
%% puts the count form first, `sum' the sum, `smallest' the first form,
%% `digits' an iteration that takes the digits off (x quot 10), and
%% `divisor' gives the condition `(n rem v) == 0' at the size of a leaf.
%% They change the ORDER of the search and nothing else: every form is
%% still searched, and a hint never makes a candidate fit.
%%
%% A candidate that fits the facts is said as its sentence, and the
%% caller's verify(Goal) holds it to the real check (the reference, the
%% edges): call(Goal, Line). A candidate that fails there is passed over
%% and the search goes on, verifies(N) of them at most (30). The search
%% ends at its deadline (deadline(Seconds) of cputime, 10), and fails
%% where it found none.
%%
%% Options:
%%   verify(Goal)     the real check of a sentence (none: every fit taken)
%%   prefilter(Goal)  a cheap check before verify(Goal), call(Goal, Line):
%%                    a sentence it refuses is not counted in verifies(N)
%%   words(Ws)        more words to hint from (the name's are always read)
%%   deadline(S)      seconds of cputime for the search (10)
%%   verifies(N)      sentences held to verify(Goal), at most (30)
%%   size(N)          the greatest size of a formula (7)
%%   exclude(Forms)   forms not searched (cases: where nothing holds the
%%                    fit to the facts apart, the form that fits most
%%                    easily)
%%
%% A sentence that names no parameter of a concept that has one is never
%% taken (inf_names_param/3).
%%
%% SINCE 2.12.0 a string or a list of ints may be the RESULT: the formula
%% (with `+' of two strings or two lists, str, char, substring, [x],
%% append, remove, sublist, '' and []), cases, and the two folds of the
%% language that make them, `the text of E for v from A to B' and `the
%% list of E for v from A to B'. These calls are grown only where the
%% result is of their type, so a search of an int is as it was. A string
%% parameter gives the leaf `substring(s, v, v + 1)' (its character at v)
%% to the text fold, and the word `reverse' the character (or element)
%% at len - 1 - v.
%%
%% SINCE 2.12.0 A FOLD INSIDE A FORMULA (the form `inner', with the option
%% helpers(true)): an int or a bool that is a formula of a count or a sum
%% over v and of the parameters -- `is_perfect(n) is n > 0 and
%% sum_for_is_perfect(n) == n + n'. The language has no fold inside a
%% formula, so the reasoning NAMES A HELPER CONCEPT for the fold
%% (`sum_for_' or `count_for_' and the concept's name, of all its
%% parameters) and defines it (`sum_for_is_perfect(n) is the sum of (if
%% (n rem v) == 0 then v else 0) for v from 1 to n'), its facts the fold's
%% values at the inputs of the concept's facts. infer_line_helpers/2
%% gives a line's helpers, helper(Name, Line, Facts) each: the caller
%% makes them concepts before it checks the line. The folds are the count
%% and the sum of a formula of v (size 4 at most) over the first 12
%% ranges, 2000 that differ at the facts at most, made one at a time as
%% the search asks: a formula that holds a piece the words give first,
%% then the smaller, then the earlier range. The formula is a comparison
%% of the fold and a formula of the parameters (size 3 at most), or a bool
%% formula of the parameters `and' it, for a bool; + - * quot of the two
%% for an int. The words perfect, abundance, abundant, deficient and sigma
%% put the form first.
%%
%% SINCE 2.13.0:
%%   - a LIST OF STRINGS and a LIST OF LISTS OF INTS, as the result and as
%%     a parameter (`the list of substring(s, v - 1, v) for v from 1 to
%%     len(s)', `the list of sublist(xs, 0, v) for v from 1 to len(xs)',
%%     `m[v - 1][v - 1]'): the pool grows the calls of the result's type
%%     and of its elements' (inf_grows/1), and a range may end at the last
%%     place of a string or a list, len(s) - 1;
%%   - the fold of the inner form may be of a formula of v of SIZE 5,
%%     tried after the size of 4 and two folds;
%%   - the formula over a fold may hold its SQUARE (`count_for_sq_floor(n)
%%     * count_for_sq_floor(n)');
%%   - TWO FOLDS, each a helper (`sum_for_mean_divisor(n) quot
%%     count_for_mean_divisor(n)'): for an int, f + g, f - g, g - f, f * g
%%     (f or its square), g looked up by the values it must have; f quot g
%%     and, for a bool, f compared with g (or that and a guard) over the
%%     first 60 folds. A second helper of the same kind is `sum_2_for_NAME'.
%%     The words mean, average and avg put the form first;
%%   - the loop forms are 3 to 9 times faster where facts are big: the big
%%     facts are run one at a time, each tested as it is made, and a
%%     start (a default) is looked up by the value it must have, not
%%     tried among all the formulas of the parameters.
%%
%% SINCE 2.14.0:
%%   - a list or a list of lists of any of int, float, bool and string, as
%%     the result and as a parameter (`the list of xs[v - 1] / 2 for v
%%     from 1 to len(xs)', `m[v - 1][0]' of a list of lists of strings);
%%   - THREE FOLDS, each a helper, for an int: (f op1 g) op2 h, f and g of
%%     the first 60 folds, h looked up by the values it must have; tried
%%     after two folds and before the fold of size 5;
%%   - A FOLD OF A FOLD (the form `nested', with helpers(true)): a count or
%%     a sum over v whose term calls a fold of v, a helper of ONE int
%%     parameter (`count_primes(n) is the number of v from 1 to n such
%%     that count_for_count_primes(v) == 2'), given by
%%     infer_line_helpers/2 as helper(Name, Line, Facts, on(P, Lo)): the
%%     helper's parameter is the concept's P, called from Lo up. The words
%%     primes and perfects put the form first;
%%   - THREE STATES, for an int, in two shapes: a window (s becomes t, t
%%     becomes u, u a formula of the three and x: tribonacci) and a sum or
%%     a product along a window of two (s becomes s * t, t becomes u, u
%%     becomes t + u: the product of the fibonacci numbers). Two states
%%     take two thirds of the iteration's share of the time, three the
%%     rest.
%%
%% SINCE 2.15.0:
%%   - THE CONCEPTS KNOWN (option concepts(Ks), each known(Name, ParamTypes,
%%     Type, Closure), call(Closure, Values, Value) its value): a call of
%%     one on distinct variables of its types is a LEAF of the pool, and a
%%     call on an operation of two leaves a formula of size 2
%%     (`count_primes(n) is the number of v from 1 to n such that
%%     is_prime(v)', `the least v from 1 to n such that is_prime(n + v)',
%%     `s becomes s + fib(x)'); a memo keeps each value. derive.pl gives
%%     the concepts it knows, each run by its program;
%%   - a list of lists of lists, as the result and as a parameter;
%%   - FOUR FOLDS, for an int: (f op1 g) op2 (h op3 k), two pairs of the
%%     folds over the first range, the second pair looked up by the
%%     values it must have (`(count_for_NAME(n) * sum_for_NAME(n)) -
%%     (count_3_for_NAME(n) * count_4_for_NAME(n))');
%%   - THREE FOLDS FOR A BOOL: (f op g) compared with h (`(count_for_NAME(n)
%%     * sum_for_NAME(n)) < sum_3_for_NAME(n)');
%%   - A FOLD OF A FOLD OF TWO PARAMETERS (the form `nested2'): the inner
%%     fold a helper of the concept's P and of a second, m, which the outer
%%     v takes (`totient(n) is the number of v from 1 to n such that
%%     count_for_totient(n, v) < 2'), given as helper(Name, Line, Facts,
%%     on2(P, M, Lo)). The words totient, phi, coprime and relatively put
%%     the form first;
%%   - FOUR STATES, a linear window (s becomes t, t becomes u, u becomes
%%     w, w a sum of the four: tetranacci), and A TEXT OR A LIST AS A
%%     STATE (s becomes str(x rem 2) + s, s becomes [x rem 10] + s).
%%
%% What the search does not do: a call of a known concept on a formula
%% bigger than an operation of two leaves, a case with more than one
%% condition, an iteration of three or four states in other shapes, a
%% fold of a fold of a fold, a program of several concepts it would
%% invent together (one helper level at a time).

:- use_module('coding/plan/sheet.pl').

:- dynamic inf_kmemo/3.

%% ---- the entry ------------------------------------------------------------------------

infer_definition(sig(Name, Ps0, T0), Facts, Options, Line) :-
    inf_types(Ps0, Ps), inf_type(T0, T),
    inf_supported(Ps, T),
    findall(Env-W, ( member(fact(Name, As, value(V0)), Facts),
                     inf_env(Ps, As, Env),
                     catch(pls_ex_value(T, V0, W), _, fail) ), EWs0),
    findall(Env-As, ( member(fact(Name, As, value(_)), Facts), inf_env(Ps, As, Env) ), EAs),
    sort(EWs0, EWs1),
    inf_consistent(EWs1),
    EWs1 = [_|_],
    (   memberchk(deadline(DS), Options) -> true ; DS = 10 ),
    (   memberchk(verifies(NV), Options) -> true ; NV = 30 ),
    (   memberchk(size(MaxS), Options) -> true ; MaxS = 7 ),
    (   memberchk(words(Ws0), Options) -> true ; Ws0 = [] ),
    infer_words(Name, Ws1), append(Ws1, Ws0, Ws),
    findall(H, ( member(Wd, Ws), inf_word(Wd, H) ), Hs0),
    (   inf_part(T, string), memberchk(_-string, Ps) -> Hs01 = [piece(char_at)|Hs0] ; Hs01 = Hs0 ),
    (   memberchk(_-list(_), Ps) -> Hs1 = [piece(item)|Hs01] ; Hs1 = Hs01 ),
    Hs = [result(T)|Hs1],
    statistics(cputime, T0s), Deadline is T0s + DS,
    nb_setval('$inf_deadline', Deadline),
    nb_setval('$inf_form_deadline', Deadline),
    nb_setval('$inf_verified', NV),
    nb_setval('$inf_lctx', none),
    nb_setval('$inf_fpool', none),
    nb_setval('$inf_rtype', T),
    nb_setval('$inf_eas', EAs),
    nb_setval('$inf_helpers', none),
    nb_setval('$inf_start_ix', none),
    nb_setval('$inf_fds', none),
    nb_setval('$inf_nctx', none),
    nb_setval('$inf_n2ctx', none),
    nb_setval('$inf_nbig', none),
    nb_setval('$inf_iter3', none-none),
    (   memberchk(concepts(Ks0), Options) -> true ; Ks0 = [] ),
    findall(known(K, KTs, KT, KC), ( member(known(K, KTs0, KT0, KC), Ks0), K \== Name,
                                      inf_types_of(KTs0, KTs), inf_type(KT0, KT) ), Ks),
    nb_setval('$inf_known', Ks),
    retractall(inf_kmemo(_, _, _)),
    findall(P, member(P-_, Ps), PNs),
    atomic_list_concat(PNs, ', ', PT),
    format(atom(Head), '~w(~w)', [Name, PT]),
    G = g(Head, Ps, T, EWs1, Hs, MaxS),
    inf_forms(Hs, T, Forms0),
    (   memberchk(exclude(Excl0), Options) -> true ; Excl0 = [] ),
    (   memberchk(helpers(true), Options) -> Excl = Excl0 ; Excl = [inner, nested, nested2|Excl0] ),
    exclude([F]>>memberchk(F, Excl), Forms0, Forms),
    (   memberchk(verify(Goal), Options) -> true ; Goal = inf_true ),
    (   memberchk(prefilter(Pre), Options) -> true ; Pre = inf_true ),
    length(Forms, NF),
    Slice is max(1.0, DS / 3),
    member(Form, Forms),
    inf_slice(Deadline, Slice, NF),
    inf_time_ok,
    inf_form(Form, G, Line),
    ( memberchk(Form, [inner, nested, nested2]) -> true ; nb_setval('$inf_helpers', none) ),
    inf_names_param(Line, Head, PNs),
    catch(call(Pre, Line), _, fail),
    inf_verify(Goal, Line), !,
    inf_keep_helpers(Line).

inf_true(_).

%% The helpers of a line the search gave (none for a line of one
%% sentence): the line under check, or one a search returned.
infer_line_helpers(Line, Hs) :-
    (   nb_current('$inf_helpers', L-Hs0), L == Line -> Hs = Hs0
    ;   nb_current('$inf_kept', Kept), memberchk(L1-Hs1, Kept), L1 == Line -> Hs = Hs1
    ;   Hs = []
    ).

inf_keep_helpers(Line) :-
    (   nb_current('$inf_helpers', L-Hs), L == Line
    ->  ( nb_current('$inf_kept', K0) -> true ; K0 = [] ),
        nb_setval('$inf_kept', [Line-Hs|K0])
    ;   true
    ).

%% A sentence must name a parameter where the concept has one: a constant
%% that fits a few facts (`first_occurrence(xs, i) is 0', live, 2.10.0's
%% first run) is never the concept.
inf_names_param(_, _, []) :- !.
inf_names_param(Line, Head, PNs) :-
    %% the head at the start alone is taken off: a helper's call holds
    %% the head too (`count_for_sq_floor(n)', since 2.13.0)
    (   sub_atom(Line, 0, HL, _, Head) -> sub_atom(Line, HL, _, 0, Body)
    ;   atomic_list_concat(Parts, Head, Line), atomic_list_concat(Parts, ' ', Body)
    ),
    atom_codes(Body, Cs),
    findall(C, ( member(C0, Cs), ( code_type(C0, csym) -> C = C0 ; C = 0' ) ), Cs1),
    atom_codes(Body1, Cs1),
    atomic_list_concat(Ws, ' ', Body1),
    member(P, PNs), memberchk(P, Ws), !.

inf_verify(Goal, Line) :-
    nb_getval('$inf_verified', N),
    N > 0,
    N1 is N - 1, nb_setval('$inf_verified', N1),
    catch(call(Goal, Line), _, fail).

%% A form's share of the time: Slice seconds, and never past the whole
%% search's deadline.
inf_slice(Deadline, Slice, _) :-
    statistics(cputime, T),
    D is min(Deadline, T + Slice),
    nb_setval('$inf_form_deadline', D).

inf_time_ok :-
    nb_getval('$inf_form_deadline', D),
    statistics(cputime, T),
    T < D,
    nb_getval('$inf_verified', N),
    N > 0.

%% The facts must not give two outcomes of one input.
inf_consistent([]).
inf_consistent([E-W|Rest]) :-
    \+ ( member(E-W2, Rest), W2 \== W ),
    inf_consistent(Rest).

inf_types(Ps0, Ps) :- findall(P-T, ( member(P-T0, Ps0), inf_type(T0, T) ), Ps).
inf_type(T0, T) :- ( atom(T0), T0 \== int, T0 \== float, T0 \== bool, T0 \== string -> term_to_atom(T, T0) ; T = T0 ).

%% The types the search knows (since 2.13.0 a list of strings and a list
%% of lists of ints too; since 2.14.0 a list or a list of lists of any of
%% the four; since 2.15.0 a list of lists of lists).
inf_supported(Ps, T) :-
    inf_known_type(T),
    forall(member(_-PT, Ps), inf_known_type(PT)).

inf_known_type(T) :- inf_scalar(T), !.
inf_known_type(list(E)) :- inf_scalar(E), !.
inf_known_type(list(list(E))) :- inf_scalar(E), !.
inf_known_type(list(list(list(E)))) :- inf_scalar(E).

inf_scalar(T) :- memberchk(T, [int, bool, float, string]).

inf_env(Ps, As, Env) :-
    length(Ps, N), length(As, N),
    findall(P-V, ( nth1(I, Ps, P-T), nth1(I, As, A), catch(pls_ex_value(T, A, V), _, fail) ), Env),
    length(Env, N).

%% A known concept's value at some values: its closure called once (a
%% memo keeps it), a call that fails or raises an error value.
inf_kcall(K, Vals, R) :-
    (   inf_kmemo(K, Vals, R0) -> R = R0
    ;   nb_getval('$inf_known', Ks),
        memberchk(known(K, _, T, Cl), Ks),
        (   catch(call(Cl, Vals, X), _, fail), inf_type_ok(T, X) -> R0 = v(X) ; R0 = e(call) ),
        assertz(inf_kmemo(K, Vals, R0)),
        R = R0
    ).

inf_type_ok(int, X) :- integer(X).
inf_type_ok(bool, X) :- ( X == true ; X == false ).
inf_type_ok(float, X) :- number(X).
inf_type_ok(string, X) :- string(X).
inf_type_ok(list(_), X) :- is_list(X).

inf_types_of(Ts0, Ts) :- maplist([T0, T]>>inf_type(T0, T), Ts0, Ts).

%% The words of a name: its parts between the underscores.
infer_words(Name, Words) :-
    atomic_list_concat(Words0, '_', Name),
    exclude(==(''), Words0, Words).

%% ---- the words ------------------------------------------------------------------------
%%
%% inf_word(Word, Hint): form(F) puts the form F first; piece(K) adds a
%% formula of kind K at the size of a leaf; drive(D) an iteration's way
%% of taking its driver down; const(K) a constant.

inf_word(W, H) :- inf_word_(W, H).

inf_word_(W, form(count)) :- memberchk(W, [count, number, num, many, how]).
inf_word_(W, form(fold(sum))) :- memberchk(W, [sum, total, add]).
inf_word_(W, form(fold(product))) :- memberchk(W, [product, factorial, multiply, power, pow]).
inf_word_(W, form(fold(greatest))) :- memberchk(W, [max, maximum, greatest, largest, biggest, highest, most]).
inf_word_(W, form(first)) :- memberchk(W, [smallest, least, first, index, position, find, lowest]).
inf_word_(W, form(fold(least))) :- memberchk(W, [min, minimum, least, smallest, lowest, fewest]).
inf_word_(W, form(some)) :- memberchk(W, [has, contains, exists, any, some, includes]).
inf_word_(W, form(every)) :- memberchk(W, [all, every, each, prime, sorted, perfect]).
inf_word_(W, piece(divides)) :- memberchk(W, [divisor, divisors, divides, divisible, factor, factors, prime, perfect, gcd, lcm, abundance, abundant, deficient, sigma]).
inf_word_(W, piece(even)) :- memberchk(W, [even, odd, parity, collatz]).
inf_word_(W, piece(square)) :- memberchk(W, [square, squares, sqrt, isqrt, root]).
inf_word_(W, drive(quot(10))) :- memberchk(W, [digit, digits, decimal, reverse]).
inf_word_(W, drive(quot(2))) :- memberchk(W, [bit, bits, binary, halve, halves, log2]).
inf_word_(W, drive(minus(1))) :- memberchk(W, [fibonacci, fib, steps, times, power, factorial, tribonacci, trib, tetranacci]).
inf_word_(W, form(iterate)) :- memberchk(W, [digit, digits, reverse, bit, bits, binary, steps, fibonacci, fib, gcd, root, collatz, tribonacci, trib, tetranacci]).
inf_word_(W, piece(digit)) :- memberchk(W, [digit, digits, reverse, decimal]).
inf_word_(W, piece(bit)) :- memberchk(W, [bit, bits, binary]).
inf_word_(W, piece(reverse)) :- memberchk(W, [reverse, reversed, backwards]).
inf_word_(W, form(inner)) :- memberchk(W, [perfect, abundance, abundant, deficient, sigma, mean, average, avg]).
inf_word_(W, form(nested)) :- memberchk(W, [primes, perfects]).
inf_word_(W, form(nested2)) :- memberchk(W, [totient, phi, coprime, coprimes, relatively]).
inf_word_(W, piece(divides)) :- memberchk(W, [totient, phi, coprime, coprimes]).
inf_word_(W, piece(divides)) :- memberchk(W, [primes, perfects]).

%% The order of the forms: the hinted ones first, then all the rest.
inf_forms(Hs, T, Forms) :-
    findall(F, member(form(F), Hs), Hinted0),
    inf_all_forms(T, All),
    include([F]>>memberchk(F, All), Hinted0, Hinted1),
    inf_dedup(Hinted1, Hinted),
    findall(F, ( member(F, All), \+ memberchk(F, Hinted) ), Rest),
    append([formula(4)|Hinted], Rest, Forms).

inf_all_forms(int, [affine, count, fold(sum), first, fold(product), fold(greatest), fold(least), formula(7), cases, iterate, inner, nested, nested2]).
inf_all_forms(bool, [every, some, formula(7), cases, iterate, inner]).
inf_all_forms(float, [affine, formula(7), fold(sum), cases]).
inf_all_forms(string, [fold(text), formula(7), cases, iterate]).
inf_all_forms(list(_), [fold(list), formula(7), cases, iterate]).

inf_dedup([], []).
inf_dedup([X|Xs], [X|Ys]) :- exclude(==(X), Xs, Xs1), inf_dedup(Xs1, Ys).

%% ---- the forms ------------------------------------------------------------------------

%% formula: E of the result type with the values of the facts.
inf_form(formula(S0), G, Line) :-
    G = g(Head, _, T, EWs, _, MaxS),
    S is min(S0, MaxS),
    findall(v(W), member(_-W, EWs), Want),
    inf_fpool(G, Pool),
    member(e(Sz, T, X, Vec), Pool),
    Sz =< S,
    inf_time_ok,
    inf_same_vec(Vec, Want),
    inf_text(X, XT),
    format(atom(Line), '~w is ~w', [Head, XT]).

%% cases: E1 where C, E2 elsewhere; E1 and E2 each right on a part of the
%% facts and the two parts all of them, C true where E2 is wrong and false
%% where E1 is.
inf_form(cases, G, Line) :-
    G = g(Head, _, T, EWs, _, _),
    findall(v(W), member(_-W, EWs), Want),
    inf_fpool(G, Pool),
    findall(X-R, ( member(e(Sz, T, X, Vec), Pool), Sz =< 5, inf_right(Vec, Want, R), memberchk(1, R) ), XRs0),
    inf_first_n(XRs0, 200, XRs),
    findall(C-CV, ( member(e(Sz, bool, C, CV), Pool), Sz =< 5 ), Cs),
    member(X1-R1, XRs), member(X2-R2, XRs), X1 \== X2,
    inf_time_ok,
    inf_cover(R1, R2),
    memberchk(0, R1), memberchk(0, R2),
    member(C-CV, Cs),
    inf_splits(CV, R1, R2), !,
    inf_text(X1, T1), inf_text(C, CT), inf_text(X2, T2),
    format(atom(Line), '~w is ~w when ~w, and ~w otherwise', [Head, T1, CT, T2]).

%% count, fold, first, every and some: a range for v, then a formula of v.
inf_form(Form, G, Line) :-
    memberchk(Form, [count, fold(_), first, every, some]),
    G = g(Head, _, T, EWs, _, _),
    inf_lctx(G, LCtx),
    LCtx = l(Ranges, _, _, _, _, _),
    Ranges \== [],
    findall(v(W), member(_-W, EWs), Want),
    inf_loop_form(Form, Head, T, LCtx, Want, Line).

%% affine: x * A + B, A and B worked out from two facts of the one
%% numeric parameter, and held to the rest.
inf_form(affine, g(Head, Ps, T, EWs, _, _), Line) :-
    Ps = [X-XT], memberchk(XT, [int, float]), memberchk(T, [int, float]),
    member([X-X1]-Y1, EWs), member([X-X2]-Y2, EWs), X1 =\= X2, !,
    catch(( A0 is (Y2 - Y1) / (X2 - X1), B0 is Y1 - A0 * X1,
            (   T == int
            ->  A0 =:= truncate(A0), B0 =:= truncate(B0), A is truncate(A0), B is truncate(B0)
            ;   A is float(A0), B is float(B0)
            ),
            forall(member([X-XV]-W, EWs), ( R is XV * A + B, inf_same(v(R), v(W)) )),
            inf_affine_text(X, A, B, T, Text) ), error(_, _), fail),
    format(atom(Line), '~w is ~w', [Head, Text]).

%% iterate: a driver taken down to its end, and one or two states folded
%% along it; or two parameters that take each other's place (Euclid's).
inf_form(iterate, g(Head, Ps, T, EWs, Hs, _), Line) :-
    T \== float,
    inf_iterate(Head, Ps, T, EWs, Hs, Line).

%% inner (since 2.12.0): a formula of a fold and of the parameters, the
%% fold a helper concept the reasoning names and defines. The stages, in
%% order: one fold of a formula of v of size 4 at most; two folds of
%% those (since 2.13.0), each a helper; one fold of a formula of size 5
%% (since 2.13.0: its pool, 4.3 s on is_perfect's facts, is made only now
%% where no form made it before). Since 2.15.0 three folds for a bool and
%% four folds come before it; the first stage takes half of the form's
%% time at most (on 25 facts of a bool it took all of it), and the pool
%% of size 5 is made only while time is left, and only where its vectors
%% hold 600 values at most (the facts times the cap: on 22 facts of a bool
%% under 58, 1 254, and the pool went past the stack limit).
inf_form(inner, G, Line) :-
    G = g(Head, Ps, T, EWs, _, _),
    memberchk(T, [int, bool]),
    findall(v(W), member(_-W, EWs), Want),
    nb_getval('$inf_form_deadline', FD),
    (   inf_iter_share(FD, 0.5), inf_inner_one(G, 0, 4, Want, Fds, Outer)
    ;   nb_setval('$inf_form_deadline', FD), inf_inner_two(G, Want, Fds, Outer)
    ;   inf_inner_three(G, Want, Fds, Outer)
    ;   inf_inner_three_bool(G, Want, Fds, Outer)
    ;   inf_inner_four(G, Want, Fds, Outer)
    ;   inf_time_ok, inf_lctx_small(G), inf_inner_one(G, 5, 5, Want, Fds, Outer)
    ),
    sub_atom(Head, Bo, 1, _, '('), sub_atom(Head, 0, Bo, _, Name),
    findall(P, member(P-_, Ps), PNs), atomic_list_concat(PNs, ', ', PT),
    inf_helper_names(Fds, Name, PT, 1, [], Hds),
    findall(V-HHead, member(hd(V, _, HHead, _), Hds), Calls),
    inf_outer_text(Outer, Calls, OT),
    format(atom(Line), '~w is ~w', [Head, OT]),
    nb_getval('$inf_eas', EAs),
    findall(helper(HName, HLine, HFacts),
            ( member(hd(_, HName, HHead, fd(Op, A, B, C, FVec)), Hds),
              ( Op == count -> Form = count ; Form = fold(sum) ),
              inf_loop_line(Form, HHead, n(A), B, C, none, HLine),
              findall(fact(HName, As, value(X)),
                      ( nth0(I, EWs, Env-_), nth0(I, FVec, v(X)), memberchk(Env-As, EAs) ), HFacts) ),
            Helpers),
    nb_setval('$inf_helpers', Line-Helpers).

%% nested (since 2.14.0): a count or a sum over v whose term is a FOLD OF
%% V, the inner fold a helper concept of one int parameter the reasoning
%% names and defines: `count_primes(n) is the number of v from 2 to n
%% such that count_for_count_primes(v) == 2', and `count_for_count_primes
%% (n) is the number of v from 1 to n such that (n rem v) == 0'. The
%% inner folds are the inner form's, of a concept of the one parameter P
%% whose inputs are 0 to 24 (300 at most, made one at a time, a range
%% ending at most two past the parameter); a value
%% past 24 is run directly, and a fact whose range ends past 3000 is left
%% to the check. The outer is the sum of the helper's value, or the
%% number of v whose value compares with 0, 1, 2, v or v + v, over each
%% of the first 12 ranges; the facts are tested the smallest first.
inf_form(nested, G, Line) :-
    G = g(Head, Ps, int, EWs, Hs, _),
    member(P-int, Ps),
    inf_time_ok,
    inf_lctx(G, 4, l(Ranges0, _, Envs, _, _, _)),
    inf_first_n(Ranges0, 12, Ranges),
    findall(W, member(_-W, EWs), Wants),
    inf_nested_ctx(P, Hs, KCap, NCtx),
    inf_fold_cands(NCtx, [P-int], Hs, 0, 4, Cands0),
    %% an inner range ends at most two past its parameter
    include([c(_, _, _, _, _, IBV)]>>forall(nth0(K, IBV, v(X)), ( integer(X), X =< K + 2 )), Cands0, Cands),
    empty_assoc(Seen),
    inf_fold_gen(Cands, NCtx, [], Seen, 300, Fd),
    Fd = fd(IOp, IA, IB, IC, FVec),
    GT =.. [g|FVec],
    member(r(n(A), B, BV), Ranges),
    inf_time_ok,
    inf_nested_items(BV, Envs, Wants, A, KCap, GT, Small, Big),
    findall(Sh, ( inf_nested_shape(Sh), inf_nested_fits(Sh, Small) ), Shs),
    Shs \== [],
    inf_nested_big(Big, A, KCap, GT, P, Fd, BigIts),
    member(Sh, Shs),
    inf_nested_fits(Sh, BigIts),
    sub_atom(Head, Bo, 1, _, '('), sub_atom(Head, 0, Bo, _, Name),
    format(atom(HName), '~w_for_~w', [IOp, Name]),
    format(atom(HHead), '~w(~w)', [HName, P]),
    format(atom(HCall), '~w(v)', [HName]),
    inf_nested_line(Sh, Head, A, B, call(HCall, p('$g')), Line),
    ( IOp == count -> IForm = count ; IForm = fold(sum) ),
    inf_loop_line(IForm, HHead, n(IA), IB, IC, none, HLine),
    K2 is min(KCap, A + 15),
    findall(fact(HName, [K], value(X)), ( between(A, K2, K), K1 is K + 1, arg(K1, GT, v(X)) ), HFacts),
    nb_setval('$inf_helpers', Line-[helper(HName, HLine, HFacts, on(P, A))]).

%% nested2 (since 2.15.0): a fold of a fold of TWO parameters: the inner
%% fold a helper of the concept's int parameter P and of a second, m,
%% which the outer fold's v takes: `totient(n) is the number of v from 1
%% to n such that count_for_totient(n, v) == 1', and `count_for_totient
%% (n, m) is the number of v from 1 to m such that ((n rem v) == 0) and
%% ((m rem v) == 0)'. The inner folds are made over P from 0 to 8 and m
%% from 0 to 10 (99 inputs, 300 folds at most, a range ending at most
%% two past the greater parameter); a value past them is run directly,
%% and a fact whose range ends past 200 is left to the check. The outer
%% shapes are the nested form's.
inf_form(nested2, G, Line) :-
    G = g(Head, [P-int], int, EWs, Hs, _),
    inf_time_ok,
    once(( member(Q, [m, k, j]), Q \== P )),
    inf_lctx(G, 4, l(Ranges0, _, Envs, _, _, _)),
    inf_first_n(Ranges0, 12, Ranges),
    findall(W, member(_-W, EWs), Wants),
    inf_nested2_ctx(P, Q, Hs, NCtx),
    inf_fold_cands(NCtx, [P-int, Q-int], Hs, 0, 4, Cands0),
    include([c(_, _, _, _, _, IBV)]>>forall(nth0(I, IBV, X0),
                                            ( X0 = v(X), integer(X), K1 is I // 11, K2 is I mod 11, X =< max(K1, K2) + 2 )),
            Cands0, Cands),
    empty_assoc(Seen),
    inf_fold_gen(Cands, NCtx, [], Seen, 300, Fd),
    Fd = fd(IOp, IA, IB, IC, FVec),
    GT =.. [g|FVec],
    member(r(n(A), B, BV), Ranges),
    inf_time_ok,
    inf_nested2_items(BV, Envs, Wants, A, P, Q, GT, Fd, Small, Big),
    Small = [_, _|_],
    findall(Sh, ( inf_nested_shape(Sh), inf_nested_fits(Sh, Small) ), Shs),
    Shs \== [],
    inf_nested2_big(Big, A, P, Q, GT, Fd, BigIts),
    member(Sh, Shs),
    inf_nested_fits(Sh, BigIts),
    sub_atom(Head, Bo, 1, _, '('), sub_atom(Head, 0, Bo, _, Name),
    format(atom(HName), '~w_for_~w', [IOp, Name]),
    format(atom(HHead), '~w(~w, ~w)', [HName, P, Q]),
    format(atom(HCall), '~w(~w, v)', [HName, P]),
    inf_nested_line(Sh, Head, A, B, call(HCall, p('$g')), Line),
    ( IOp == count -> IForm = count ; IForm = fold(sum) ),
    inf_loop_line(IForm, HHead, n(IA), IB, IC, none, HLine),
    findall(fact(HName, [K1, K2], value(X)),
            ( between(1, 8, K1), between(A, 10, K2), I is K1 * 11 + K2 + 1, arg(I, GT, v(X)) ), HFacts),
    nb_setval('$inf_helpers', Line-[helper(HName, HLine, HFacts, on2(P, Q, A))]).

%% The inner folds' concept of nested2: P from 0 to 8, Q from 0 to 10.
inf_nested2_ctx(P, Q, Hs, NCtx) :-
    (   nb_current('$inf_n2ctx', P0-Q0-N0), P0 == P, Q0 == Q
    ->  NCtx = N0
    ;   findall([P-K1, Q-K2], ( between(0, 8, K1), between(0, 10, K2) ), NEnvs),
        inf_lctx_make([P-int, Q-int], NEnvs, Hs, 12, 4, NCtx),
        nb_setval('$inf_n2ctx', P-Q-NCtx)
    ).

%% it(Pairs, W) of the facts whose items all lie in the grid; the others
%% to Big (past 200, to the check alone).
inf_nested2_items([], [], [], _, _, _, _, _, [], []).
inf_nested2_items([v(B)|BVs], [Env|Envs], [W|Ws], A, P, Q, GT, Fd, Small, Big) :-
    integer(B),
    memberchk(P-N, Env),
    (   B > 200 -> Small = Small1, Big = Big1
    ;   ( N > 8 ; B > 10 ) -> Small = Small1, Big = [B-big(N, B, W)|Big1]
    ;   findall(V-GV, ( between(A, B, V), I is N * 11 + V + 1, arg(I, GT, GV0), ( GV0 = v(GV) -> true ; GV = GV0 ) ), Pairs),
        \+ memberchk(_-e(_), Pairs),
        Small = [it(Pairs, W)|Small1], Big = Big1
    ),
    inf_nested2_items(BVs, Envs, Ws, A, P, Q, GT, Fd, Small1, Big1).

%% The big facts' items, the smallest first, the helper run directly.
inf_nested2_big(Big0, A, P, Q, _, Fd, Its) :-
    keysort(Big0, Big1), pairs_values(Big1, Big),
    Fd = fd(Op, IA, IB, IC, _),
    findall(it(Pairs, W),
            ( member(big(N, B, W), Big),
              findall(V-GV, ( between(A, B, V), inf_nested2_at(Op, IA, IB, IC, P, Q, N, V, R), ( R = v(GV) -> true ; GV = R ) ), Pairs) ),
            Its),
    \+ ( member(it(Ps, _), Its), memberchk(_-e(_), Ps) ).

inf_nested2_at(Op, IA, IB, IC, P, Q, N, M, R) :-
    (   inf_eval(IB, [P-N, Q-M], v(BK)), integer(BK)
    ->  findall(X, ( between(IA, BK, W), inf_eval(IC, [v-W, P-N, Q-M], X) ), Xs),
        (   memberchk(e(E), Xs) -> R = e(E)
        ;   Op == count -> include(==(v(true)), Xs, Ts), length(Ts, C), R = v(C)
        ;   inf_fold(sum, Xs, 0, R0) -> R = R0
        ;   R = e(int_overflow)
        )
    ;   R = e(range)
    ).

%% The inner folds' concept: one int parameter P, its inputs 0 to 24.
inf_nested_ctx(P, Hs, 24, NCtx) :-
    (   nb_current('$inf_nctx', P0-N0), P0 == P
    ->  NCtx = N0
    ;   findall([P-K], between(0, 24, K), NEnvs),
        inf_lctx_make([P-int], NEnvs, Hs, 26, 4, NCtx),
        nb_setval('$inf_nctx', P-NCtx)
    ).

inf_nested_shape(sum).
inf_nested_shape(count(Op, X)) :-
    member(X, [n(2), n(0), n(1), p(v), add(p(v), p(v))]),
    member(Op, [eq, ne, lt, le, gt, ge]).

%% it(Pairs, W): each v from A to the fact's B with the helper's value
%% there. A fact whose B is past the cap goes to Big (past 3000, to the
%% check alone); a range where the helper raises is no range.
inf_nested_items([], [], [], _, _, _, [], []).
inf_nested_items([v(B)|BVs], [Env|Envs], [W|Ws], A, KCap, GT, Small, Big) :-
    integer(B),
    (   B > 3000 -> Small = Small1, Big = Big1
    ;   B > KCap -> Small = Small1, Big = [B-big(Env, B, W)|Big1]
    ;   findall(V-GV, ( between(A, B, V), V1 is V + 1, arg(V1, GT, GV0), ( GV0 = v(GV) -> true ; GV = GV0 ) ), Pairs),
        \+ memberchk(_-e(_), Pairs),
        Small = [it(Pairs, W)|Small1], Big = Big1
    ),
    inf_nested_items(BVs, Envs, Ws, A, KCap, GT, Small1, Big1).

%% The big facts' items, the smallest first: the helper's value past the
%% cap run directly, kept for the next range of the same fold.
inf_nested_big(Big0, A, KCap, GT, P, Fd, Its) :-
    keysort(Big0, Big1), pairs_values(Big1, Big),
    (   Big == [] -> Its = []
    ;   last(Big, big(_, MaxB, _)),
        inf_nested_gs(Fd, P, KCap, MaxB, GArr),
        findall(it(Pairs, W),
                ( member(big(_, B, W), Big),
                  findall(V-GV, ( between(A, B, V), inf_nested_g(V, KCap, GT, GArr, GV) ), Pairs) ),
                Its),
        \+ ( member(it(Ps, _), Its), memberchk(_-e(_), Ps) )
    ).

inf_nested_g(V, KCap, GT, GArr, GV) :-
    (   V =< KCap -> V1 is V + 1, arg(V1, GT, GV0)
    ;   I is V - KCap, arg(I, GArr, GV0)
    ),
    ( GV0 = v(GV) -> true ; GV = GV0 ).

%% The helper's values from KCap + 1 to MaxB, made once a fold.
inf_nested_gs(Fd, P, KCap, MaxB, GArr) :-
    (   nb_current('$inf_nbig', Fd0-M0-A0), Fd0 == Fd, M0 >= MaxB
    ->  GArr = A0
    ;   Fd = fd(Op, IA, IB, IC, _),
        K0 is KCap + 1,
        findall(R, ( between(K0, MaxB, K), inf_nested_at(Op, IA, IB, IC, P, K, R) ), Rs),
        GArr =.. [g|Rs],
        nb_setval('$inf_nbig', Fd-MaxB-GArr)
    ).

inf_nested_at(Op, IA, IB, IC, P, K, R) :-
    (   inf_eval(IB, [P-K], v(BK)), integer(BK)
    ->  findall(X, ( between(IA, BK, W), inf_eval(IC, [v-W, P-K], X) ), Xs),
        (   memberchk(e(E), Xs) -> R = e(E)
        ;   Op == count -> include(==(v(true)), Xs, Ts), length(Ts, N), R = v(N)
        ;   inf_fold(sum, Xs, 0, R0) -> R = R0
        ;   R = e(int_overflow)
        )
    ;   R = e(range)
    ).

inf_nested_fits(sum, Its) :-
    forall(member(it(Pairs, W), Its),
           ( findall(G, member(_-G, Pairs), Gs), sum_list(Gs, S), S =:= W )).
inf_nested_fits(count(Op, X), Its) :-
    forall(member(it(Pairs, W), Its),
           ( findall(V, ( member(V-G, Pairs), inf_eval(X, [v-V], v(XV)), inf_bin(Op, G, XV, v(true)) ), Vs),
             length(Vs, N), N =:= W )).

inf_nested_line(sum, Head, A, B, E, Line) :-
    inf_loop_line(fold(sum), Head, n(A), B, E, none, Line).
inf_nested_line(count(Op, X), Head, A, B, E, Line) :-
    C =.. [Op, E, X],
    inf_loop_line(count, Head, n(A), B, C, none, Line).

%% A helper's name: `sum_for_NAME', `count_for_NAME'; a second of the
%% same kind `sum_2_for_NAME' (a third `sum_3_for_NAME'). Each fold is
%% the variable '$f', '$g', '$h' or '$k' of the outer formula.
inf_helper_names([], _, _, _, _, []).
inf_helper_names([Fd|Fds], Name, PT, K, Used, [hd(V, HName, HHead, Fd)|Hds]) :-
    Fd = fd(Op, _, _, _, _),
    nth1(K, ['$f', '$g', '$h', '$k'], V),
    (   memberchk(Op, Used) -> format(atom(HName), '~w_~w_for_~w', [Op, K, Name])
    ;   format(atom(HName), '~w_for_~w', [Op, Name])
    ),
    format(atom(HHead), '~w(~w)', [HName, PT]),
    K1 is K + 1,
    inf_helper_names(Fds, Name, PT, K1, [Op|Used], Hds).

%% One fold, of a formula of v of a size from SMin to SMax.
inf_inner_one(G, SMin, SMax, Want, [Fd], Outer) :-
    G = g(_, Ps, T, _, Hs, _),
    inf_lctx(G, SMax, LCtx),
    LCtx = l(Ranges, _, _, _, PPool, _),
    Ranges \== [],
    inf_guards(T, PPool, Want, Guards),
    inf_fold_cands(LCtx, Ps, Hs, SMin, SMax, Cands),
    empty_assoc(Seen),
    inf_fold_gen(Cands, LCtx, Want, Seen, 2000, Fd),
    Fd = fd(_, _, _, _, FVec),
    inf_outer_of(T, FVec, PPool, Guards, Want, Outer).

inf_guards(T, PPool, Want, Guards) :-
    findall(G1-GV, ( T == bool, member(e(_, bool, G1, GV), PPool), inf_true_where(Want, GV) ), Guards).

%% The formula over the fold f: f itself or its square (since 2.13.0),
%% then one of inf_outer/7's shapes; for an int, the square alone.
inf_outer_of(T, FVec, PPool, Guards, Want, Outer) :-
    member(Tr-F, [id-p('$f'), sq-mul(p('$f'), p('$f'))]),
    inf_tr_vec(Tr, FVec, TVec),
    (   Tr == sq, T == int, TVec == Want, Outer = F
    ;   member(Shape, [plain, and]),
        inf_outer(Shape, T, TVec, PPool, Guards, Want, Outer0),
        inf_subst_f(Outer0, F, Outer)
    ).

inf_tr_vec(id, V, V).
inf_tr_vec(sq, V, W) :- inf_vec_bin(mul, V, V, W).

inf_subst_f(p('$f'), F, F) :- !.
inf_subst_f(X, F, Y) :-
    compound(X), X \= p(_), X \= n(_), X \= b(_), !,
    X =.. [Op|As], maplist([A, B]>>inf_subst_f(A, F, B), As, Bs), Y =.. [Op|Bs].
inf_subst_f(X, _, X).

%% Two folds (since 2.13.0): the folds of size 4 at most, 400 at most,
%% made first; for an int, f op g with op + - * (f or its square) where g
%% is looked up by the values it must have; for a bool and for quot, f
%% compared with g over the first 60, f `and' a guard.
inf_inner_two(G, Want, [F1, F2], Outer) :-
    G = g(_, _, T, _, _, _),
    inf_inner_fds(G, Want, PPool, Fds),
    (   T == int
    ->  inf_by_vec(Fds, ByVec),
        (   member(F1, Fds),
            inf_time_ok,
            F1 = fd(_, _, _, _, V1),
            member(Tr-F, [id-p('$f'), sq-mul(p('$f'), p('$f'))]),
            inf_tr_vec(Tr, V1, TV1),
            member(Op, [sub, add, rsub, mul]),
            inf_two_target(Op, TV1, Want, V2),
            get_assoc(V2, ByVec, F2), F2 \== F1,
            inf_two_outer(Op, F, Outer)
        ;   inf_first_n(Fds, 60, Fs60),
            member(F1, Fs60), inf_time_ok, member(F2, Fs60), F2 \== F1,
            F1 = fd(_, _, _, _, V1), F2 = fd(_, _, _, _, V2),
            inf_vec_bin(quot, V1, V2, Want),
            Outer = quot(p('$f'), p('$g'))
        )
    ;   inf_guards(T, PPool, Want, Guards),
        inf_first_n(Fds, 60, Fs60),
        member(F1, Fs60), inf_time_ok, member(F2, Fs60), F2 \== F1,
        F1 = fd(_, _, _, _, V1), F2 = fd(_, _, _, _, V2),
        member(Op, [eq, ne, lt, le, gt, ge]),
        inf_vec_bin(Op, V1, V2, HVec),
        Cmp =.. [Op, p('$f'), p('$g')],
        (   HVec == Want, Outer = Cmp
        ;   inf_true_where(Want, HVec),
            member(G1-GVec, Guards),
            inf_and_vec(GVec, HVec, Want),
            Outer = and(G1, Cmp)
        )
    ).

%% The folds of size 4 at most, 400 at most, of the stages of two and of
%% three folds: made once a search.
inf_inner_fds(G, Want, PPool, Fds) :-
    G = g(_, Ps, _, _, Hs, _),
    inf_time_ok,
    inf_lctx(G, 4, LCtx),
    LCtx = l(Ranges, _, _, _, PPool, _),
    Ranges \== [],
    (   nb_current('$inf_fds', Fds0), Fds0 \== none
    ->  Fds = Fds0
    ;   inf_fold_cands(LCtx, Ps, Hs, 0, 4, Cands),
        empty_assoc(Seen),
        findall(Fd, inf_fold_gen(Cands, LCtx, Want, Seen, 400, Fd), Fds),
        nb_setval('$inf_fds', Fds)
    ),
    Fds = [_, _|_],
    inf_time_ok.

inf_by_vec(Fds, ByVec) :-
    empty_assoc(A0),
    foldl([Fd, B0, B1]>>( Fd = fd(_, _, _, _, V), ( get_assoc(V, B0, _) -> B1 = B0 ; put_assoc(V, B0, Fd, B1) ) ), Fds, A0, ByVec).

%% Three folds (since 2.14.0), for an int: (f op1 g) op2 h, op1 one of
%% + - * over the first 60 folds, op2 one of + - * and h looked up by
%% the values it must have.
inf_inner_three(G, Want, [F1, F2, F3], Outer) :-
    G = g(_, _, int, _, _, _),
    inf_inner_fds(G, Want, _, Fds),
    Fds = [_, _, _|_],
    inf_by_vec(Fds, ByVec),
    inf_first_n(Fds, 60, Fs60),
    nth1(I1, Fs60, F1), inf_time_ok,
    nth1(I2, Fs60, F2), I2 =\= I1,
    F1 = fd(_, _, _, _, V1), F2 = fd(_, _, _, _, V2),
    member(Op1, [add, sub, mul]),
    ( memberchk(Op1, [add, mul]) -> I1 < I2 ; true ),
    inf_vec_bin(Op1, V1, V2, V12),
    member(Op2, [sub, add, rsub, mul]),
    inf_two_target(Op2, V12, Want, V3),
    get_assoc(V3, ByVec, F3), F3 \== F1, F3 \== F2,
    Inner =.. [Op1, p('$f'), p('$g')],
    inf_three_outer(Op2, Inner, Outer).

%% Three folds for a bool (since 2.15.0): (f op g) compared with h, f and
%% g of the first 16 folds over the first range, h of all of them; for ==
%% and != looked up by its values where Want is true (or false), for the
%% others each tried and given up at its first value that misses.
inf_inner_three_bool(G, Want, [F1, F2, F3], Outer) :-
    G = g(_, _, bool, _, _, _),
    inf_inner_fds(G, Want, _, Fds0),
    inf_inner_main(Fds0, Fds),
    Fds = [_, _, _|_],
    inf_first_n(Fds, 16, Fs16),
    inf_bool_index(Fds, Want, ByTrue, ByFalse),
    nth1(I1, Fs16, F1), inf_time_ok,
    nth1(I2, Fs16, F2), I2 =\= I1,
    F1 = fd(_, _, _, _, V1), F2 = fd(_, _, _, _, V2),
    member(Op1, [add, sub, mul]),
    ( memberchk(Op1, [add, mul]) -> I1 < I2 ; true ),
    inf_vec_bin(Op1, V1, V2, V12),
    \+ memberchk(e(_), V12),
    member(Cmp, [eq, ne, lt, le, gt, ge]),
    (   Cmp == eq
    ->  inf_pick(Want, v(true), V12, Key), get_assoc(Key, ByTrue, Hs), member(F3, Hs)
    ;   Cmp == ne
    ->  inf_pick(Want, v(false), V12, Key), get_assoc(Key, ByFalse, Hs), member(F3, Hs)
    ;   member(F3, Fds), F3 = fd(_, _, _, _, V3), inf_cmp_holds(Cmp, V12, V3, Want)
    ),
    F3 \== F1, F3 \== F2,
    F3 = fd(_, _, _, _, V3),
    inf_vec_bin(Cmp, V12, V3, HV), HV == Want,
    Inner =.. [Op1, p('$f'), p('$g')],
    Outer =.. [Cmp, Inner, p('$h')].

%% The folds over the first range, one of each vector of values, the
%% lighter first: the stages of four folds and of three for a bool take
%% them alone (on odd_divisor_blend's facts the four folds are the 1st,
%% 28th, 73rd and 121st of the 400; over the first range, 89 in all).
inf_inner_main(Fds, Main) :-
    Fds = [fd(_, A, B, _, _)|_],
    empty_assoc(S0),
    inf_inner_main(Fds, A, B, S0, Main0),
    findall(K-Fd, ( member(Fd, Main0), Fd = fd(_, _, _, C, _), inf_fd_weight(C, K) ), KFds),
    keysort(KFds, Sorted),
    findall(Fd, member(_-Fd, Sorted), Main).

%% A fold's formula's weight: its nodes, a constant other than 0 two more
%% and the parameter as a value one more (the sum of the divisors before
%% the sum of 10 at each even v).
inf_fd_weight(n(0), 1) :- !.
inf_fd_weight(n(_), 3) :- !.
inf_fd_weight(p(v), 1) :- !.
inf_fd_weight(p(_), 2) :- !.
inf_fd_weight(X, K) :-
    compound(X), !,
    X =.. [_|As],
    foldl([A, K0, K1]>>( inf_fd_weight(A, KA), K1 is K0 + KA ), As, 1, K).
inf_fd_weight(_, 1).

inf_inner_main([], _, _, _, []).
inf_inner_main([Fd|Fds], A, B, S0, Main) :-
    Fd = fd(_, A1, B1, _, V),
    (   A1 == A, B1 == B, \+ get_assoc(V, S0, _)
    ->  put_assoc(V, S0, t, S1), Main = [Fd|Main1]
    ;   S1 = S0, Main = Main1
    ),
    inf_inner_main(Fds, A, B, S1, Main1).

inf_cmp_holds(_, [], [], []).
inf_cmp_holds(Cmp, [v(A)|As], [v(B)|Bs], [v(W)|Ws]) :-
    inf_cmp(Cmp, A, B, v(W)),
    inf_cmp_holds(Cmp, As, Bs, Ws).

%% The folds by their values where Want is true, and where it is false.
inf_bool_index(Fds, Want, ByTrue, ByFalse) :-
    empty_assoc(A0),
    foldl([Fd, T0-F0, T1-F1]>>( Fd = fd(_, _, _, _, V),
                                 inf_pick(Want, v(true), V, KT), inf_push(KT, Fd, T0, T1),
                                 inf_pick(Want, v(false), V, KF), inf_push(KF, Fd, F0, F1) ),
          Fds, A0-A0, ByTrue-ByFalse).

inf_push(K, X, A0, A) :- ( get_assoc(K, A0, Xs) -> true ; Xs = [] ), append(Xs, [X], Xs1), put_assoc(K, A0, Xs1, A).

%% The values of V at the places where Want is W.
inf_pick([], _, [], []).
inf_pick([W0|Ws], W, [X|Xs], Ks) :- ( W0 == W -> Ks = [X|Ks1] ; Ks = Ks1 ), inf_pick(Ws, W, Xs, Ks1).

%% Four folds (since 2.15.0), for an int: (f op1 g) op2 (h op3 k), two
%% pairs of the first 40 folds, the second looked up by the values it
%% must have (the two pairs meet in the middle).
inf_inner_four(G, Want, [F1, F2, F3, F4], Outer) :-
    G = g(_, _, int, _, _, _),
    inf_inner_fds(G, Want, _, Fds0),
    inf_inner_main(Fds0, Fds),
    Fds = [_, _, _, _|_],
    inf_first_n(Fds, 90, Fs40),
    findall(V-p(I, J, Op), ( nth1(I, Fs40, fd(_, _, _, _, VI)), nth1(J, Fs40, fd(_, _, _, _, VJ)), I =\= J,
                             member(Op, [add, sub, mul]), ( memberchk(Op, [add, mul]) -> I < J ; true ),
                             inf_vec_bin(Op, VI, VJ, V), \+ memberchk(e(_), V) ), Pairs),
    inf_time_ok,
    empty_assoc(A0),
    foldl([V-Pr, B0, B1]>>( get_assoc(V, B0, _) -> B1 = B0 ; put_assoc(V, B0, Pr, B1) ), Pairs, A0, ByVec),
    member(V12-p(I1, I2, Op1), Pairs),
    inf_time_ok,
    member(Op2, [sub, add, rsub, mul]),
    inf_two_target(Op2, V12, Want, V34),
    get_assoc(V34, ByVec, p(I3, I4, Op3)),
    sort([I1, I2, I3, I4], Is), length(Is, 4),
    nth1(I1, Fs40, F1), nth1(I2, Fs40, F2), nth1(I3, Fs40, F3), nth1(I4, Fs40, F4),
    L =.. [Op1, p('$f'), p('$g')],
    R =.. [Op3, p('$h'), p('$k')],
    inf_three_outer(Op2, L, Outer0),
    inf_subst_h(Outer0, R, Outer).

inf_subst_h(p('$h'), R, R) :- !.
inf_subst_h(X, R, Y) :-
    compound(X), X \= p(_), X \= n(_), !,
    X =.. [Op|As], maplist([A, B]>>inf_subst_h(A, R, B), As, Bs), Y =.. [Op|Bs].
inf_subst_h(X, _, X).

inf_three_outer(sub, I, sub(I, p('$h'))).
inf_three_outer(add, I, add(I, p('$h'))).
inf_three_outer(rsub, I, sub(p('$h'), I)).
inf_three_outer(mul, I, mul(I, p('$h'))).

%% The values g must have for f op g to give Want, at every fact.
inf_two_target(sub, F, W, G) :- inf_vec_bin(sub, F, W, G).
inf_two_target(add, F, W, G) :- inf_vec_bin(sub, W, F, G).
inf_two_target(rsub, F, W, G) :- inf_vec_bin(add, W, F, G).
inf_two_target(mul, F, W, G) :-
    maplist([v(X), v(Y), v(Z)]>>( integer(X), integer(Y), X =\= 0, Y mod X =:= 0, Z is Y // X ), F, W, G).

inf_two_outer(sub, F, sub(F, p('$g'))).
inf_two_outer(add, F, add(F, p('$g'))).
inf_two_outer(rsub, F, sub(p('$g'), F)).
inf_two_outer(mul, F, mul(F, p('$g'))).

%% The folds: a count of a condition of v, or a sum of a formula of v
%% (of a size from SMin to SMax), over a range (one of the first 12), each with its
%% values at the facts (fd(Op, A, B, C, Vector)). They are made one at a
%% time as the search asks (since 2.12.0's first cut made all, 3 s on
%% is_perfect's facts): a formula that holds a piece the words give
%% first, then the smaller, then the earlier range; of two with the same
%% values the first kept, 2000 at most, none whose values are the
%% result's or all one value or a formula's of the parameters.
inf_fold_cands(l(Ranges, _, _, VPool, _, _), Ps, Hs, SMin, SMax, Cands) :-
    findall(X, ( member(piece(K), Hs), inf_piece(K, [v-int|Ps], _, X) ), Pcs),
    findall(k(P0, SC, RI)-c(Op, C, CVec, A, B, BV),
            ( member(Op-Kind, [count-bool, sum-int]),
              member(e(SC, Kind, C, CVec), VPool),
              SC >= SMin, SC =< SMax,
              inf_uses_v(C),
              ( member(Pc, Pcs), inf_holds(C, Pc) -> P0 = 0 ; P0 = 1 ),
              nth1(RI, Ranges, r(n(A), B, BV)), RI =< 12 ),
            Ks),
    keysort(Ks, Ks1),
    findall(Cd, member(_-Cd, Ks1), Cands).

inf_holds(C, X) :- C == X, !.
inf_holds(C, X) :- compound(C), C \= p(_), C \= n(_), C =.. [_|As], member(A, As), inf_holds(A, X), !.

inf_fold_gen([c(Op, C, CVec, A, B, BV)|Cs], LCtx, Want, Seen, N, Fd) :-
    N > 0,
    inf_time_ok,
    (   inf_fold_vec(Op, C, CVec, A, BV, LCtx, Want, FVec),
        \+ get_assoc(FVec, Seen, _)
    ->  put_assoc(FVec, Seen, x, Seen1), N1 is N - 1,
        (   Fd = fd(Op, A, B, C, FVec)
        ;   inf_fold_gen(Cs, LCtx, Want, Seen1, N1, Fd)
        )
    ;   inf_fold_gen(Cs, LCtx, Want, Seen, N, Fd)
    ).

inf_fold_vec(Op, C, CVec, A, BV, l(_, Segs, Envs, _, PPool, Cap), Want, FVec) :-
    length(Envs, NE), length(Dummy, NE), maplist(=(v(0)), Dummy),
    inf_seg_lists(Segs, CVec, PerFact),
    inf_items(BV, PerFact, Envs, Dummy, 0, Cap, A, Small, Big),
    inf_big_items(Big, A, C, BigItems),
    append(Small, BigItems, Its0),
    msort(Its0, Its),
    maplist(inf_fold_item(Op), Its, FVec),
    FVec \== Want,
    \+ ( FVec = [F0|_], maplist(==(F0), FVec) ),
    \+ ( member(e(_, int, _, PVec), PPool), PVec == FVec ).

inf_fold_item(count, it(_, P, _), R) :-
    (   member(e(K), P) -> R = e(K)
    ;   include(==(v(true)), P, Ts), length(Ts, N), R = v(N)
    ).
inf_fold_item(sum, it(_, P, _), R) :-
    (   member(e(K), P) -> R = e(K)
    ;   inf_fold(sum, P, 0, R0) -> R = R0
    ;   R = e(int_overflow)
    ).

%% A guard true at every fact whose outcome is true.
inf_true_where([], []).
inf_true_where([W|Ws], [G|Gs]) :- ( W == v(true) -> G == v(true) ; true ), inf_true_where(Ws, Gs).

%% The formula over the fold f and the parameters: for a bool, f compared
%% with a formula of the parameters (plain), or a bool formula of the
%% parameters `and' that (and); for an int, f + X, f - X, X - f, f * X or
%% f quot X.
inf_outer(plain, bool, FVec, PPool, _, Want, Cmp) :-
    member(Op, [eq, ne, lt, le, gt, ge]),
    member(e(_, int, X, XVec), PPool),
    inf_vec_bin(Op, FVec, XVec, Want),
    Cmp =.. [Op, p('$f'), X].
inf_outer(and, bool, FVec, PPool, Guards, Want, and(G, Cmp)) :-
    Guards \== [],
    member(Op, [eq, ne, lt, le, gt, ge]),
    member(e(_, int, X, XVec), PPool),
    inf_vec_bin(Op, FVec, XVec, HVec),
    inf_true_where(Want, HVec),
    member(G-GVec, Guards),
    inf_and_vec(GVec, HVec, Want),
    Cmp =.. [Op, p('$f'), X].
inf_outer(plain, int, FVec, PPool, _, Want, X) :-
    member(e(_, int, Y, YVec), PPool),
    member(Op-Ord, [add-fy, sub-fy, sub-yf, mul-fy, quot-fy]),
    (   Ord == fy -> inf_vec_bin(Op, FVec, YVec, Want), X =.. [Op, p('$f'), Y]
    ;   inf_vec_bin(Op, YVec, FVec, Want), X =.. [Op, Y, p('$f')]
    ).

%% Two vectors of values combined by Op, element by element.
inf_vec_bin(_, [], [], []).
inf_vec_bin(Op, [A|As], [B|Bs], [R|Rs]) :-
    (   A = v(XA), B = v(XB) -> inf_bin(Op, XA, XB, R0)
    ;   A = e(_) -> R0 = A
    ;   R0 = B
    ),
    R = R0,
    inf_vec_bin(Op, As, Bs, Rs).

inf_and_vec([], [], []).
inf_and_vec([G|Gs], [H|Hs], [W|Ws]) :-
    (   G == v(false) -> W == v(false)
    ;   G == v(true) -> H == W
    ;   fail
    ),
    inf_and_vec(Gs, Hs, Ws).

%% Calls: '$f'-Head, and '$g'-Head for a second fold.
inf_outer_text(Outer, Calls, Text) :-
    inf_put_call(Outer, Calls, X),
    inf_text(X, Text).

inf_put_call(p(V), Calls, call(HHead, p(V))) :- memberchk(V-HHead, Calls), !.
inf_put_call(X, H, Y) :-
    compound(X), X \= p(_), X \= n(_), X \= b(_), !,
    X =.. [F|As], maplist([A, B]>>inf_put_call(A, H, B), As, Bs), Y =.. [F|Bs].
inf_put_call(X, _, X).

inf_affine_text(X, A, B, T, Text) :-
    (   A =:= 1 -> AT = X ; format(atom(AT), '~w * ~w', [X, A]) ),
    (   B =:= 0, T == int -> Text = AT
    ;   B < 0 -> NB is -B, format(atom(Text), '~w - ~w', [AT, NB])
    ;   format(atom(Text), '~w + ~w', [AT, B])
    ).

%% The pools of the forms of v, made once for a concept: the ranges, the
%% vectors of the formulas of v over each fact's v from 0 to Cap, and the
%% formulas of the parameters alone (a fold's start, a first's default).
inf_lctx(G, LCtx) :- inf_lctx(G, 5, LCtx).

%% VS: the greatest size of a formula of v the form needs (the inner
%% form's folds take 4, which costs a sixteenth of 5's time: 0.3 s and
%% 4.3 s on is_perfect's facts); made again larger when a form needs it.
inf_lctx(G, VS, LCtx) :-
    nb_getval('$inf_lctx', L0),
    (   L0 = VS0-L1, VS0 >= VS
    ->  LCtx = L1
    ;   G = g(_, Ps, _, EWs, Hs, _),
        findall(E, member(E-_, EWs), Envs),
        inf_cap(EWs, Cap),
        inf_lctx_make(Ps, Envs, Hs, Cap, VS, LCtx),
        nb_setval('$inf_lctx', VS-LCtx)
    ).

inf_lctx_small(g(_, _, _, EWs, _, _)) :-
    inf_cap(EWs, Cap),
    length(EWs, NE),
    NE * (Cap + 1) =< 600.

%% The pools serve every form after this one: made under the whole
%% search's deadline, never cut at one form's share, and the time they
%% took given back to the form.
inf_lctx_make(Ps, Envs, Hs, Cap, VS, LCtx) :-
    nb_getval('$inf_form_deadline', FD),
    nb_getval('$inf_deadline', D),
    nb_setval('$inf_form_deadline', D),
    statistics(cputime, Ta),
    inf_ranges(Ps, Envs, Hs, Ranges),
    inf_vctx(Envs, Cap, VEnvs, Segs),
    inf_pool(VEnvs, [v-int|Ps], [v], Hs, VS, VPool),
    inf_pool(Envs, Ps, [], Hs, 3, PPool),
    statistics(cputime, Tb),
    FD1 is min(D, FD + (Tb - Ta)),
    nb_setval('$inf_form_deadline', FD1),
    LCtx = l(Ranges, Segs, Envs, VPool, PPool, Cap).

%% The facts' v runs from 0 to their greatest int (or length) under 58
%% and a few more, 12 at least; a fact whose range passes it is held
%% directly (since 2.12.0 one big fact no longer makes the cap 60: 496 of
%% is_perfect's made every formula of v run on 549 inputs).
inf_cap(EWs, Cap) :-
    findall(M, ( member(Env-_, EWs), member(_-V, Env),
                 ( integer(V) -> ( V >= 0 -> M = V ; M is -(V + 1) ) ; is_list(V) -> length(V, M) ; string(V) -> string_length(V, M) ),
                 M < 58 ), Ms),
    ( Ms == [] -> M0 = 0 ; max_list(Ms, M0) ),
    Cap is max(12, M0 + 2).

%% The pool of the formulas of the parameters, made once for a concept.
inf_fpool(G, Pool) :-
    nb_getval('$inf_fpool', P0),
    (   P0 \== none
    ->  Pool = P0
    ;   G = g(_, Ps, _, EWs, Hs, MaxS),
        findall(E, member(E-_, EWs), Envs),
        inf_pool(Envs, Ps, [], Hs, MaxS, Pool),
        nb_setval('$inf_fpool', Pool)
    ).

inf_first_n(L, N, F) :- length(L, Len), ( Len =< N -> F = L ; length(F, N), append(F, _, L) ).

inf_right([], [], []).
inf_right([V|Vs], [W|Ws], [B|Bs]) :- ( inf_same(V, W) -> B = 1 ; B = 0 ), inf_right(Vs, Ws, Bs).

inf_cover([], []).
inf_cover([A|As], [B|Bs]) :- ( A =:= 1 ; B =:= 1 ), !, inf_cover(As, Bs).

%% C is true where E2 is wrong, false where E1 is wrong.
inf_splits([], [], []).
inf_splits([C|Cs], [A|As], [B|Bs]) :-
    (   B =:= 0 -> C == v(true) ; A =:= 0 -> C == v(false) ; C = v(_) ),
    inf_splits(Cs, As, Bs).

inf_same_vec([], []).
inf_same_vec([V|Vs], [W|Ws]) :- inf_same(V, W), inf_same_vec(Vs, Ws).

inf_same(v(A), v(B)) :-
    (   A == B -> true
    ;   number(A), number(B), ( float(A) ; float(B) ),
        catch(abs(float(A) - float(B)) =< 1.0e-9 * max(1.0, max(abs(float(A)), abs(float(B)))), error(_, _), fail)
    ).

%% ---- ranges ---------------------------------------------------------------------------
%%
%% A range is A to B with A one of 0, 1, 2 and B a formula of the
%% parameters of size 3 at most (no constant). Segs: each fact's values
%% of v, 0 to Cap, as places in the vectors of the formulas of v.

%% The ends are the int formulas of the parameters of size 3 at most,
%% and (since 2.13.0) the last place of a string or a list, len(s) - 1.
inf_ranges(Ps, Envs, Hs, Ranges) :-
    inf_pool(Envs, Ps, [], Hs, 3, Pool0),
    findall(e(4, int, sub(len(p(P)), n(1)), BV),
            ( member(P-PT, Ps), ( PT == string -> true ; PT = list(_) ),
              inf_vector(sub(len(p(P)), n(1)), Envs, BV) ), Lasts),
    append(Pool0, Lasts, Pool),
    findall(S-I-r(A, B, BV), ( nth1(I, [1, 0, 2], A),
                               member(e(SB, int, B, BV), Pool),
                               B \= n(_),
                               S is SB + 1 ), Rs0),
    %% the smaller end first, then a start of 1, 0, 2 (since 2.13.0: the
    %% start of 0 came first, its order lost to the sort)
    msort(Rs0, Rs1),
    findall(r(n(A), B, BV), member(_-_-r(A, B, BV), Rs1), Ranges).

inf_vctx(Envs, Cap, VEnvs, Segs) :-
    numlist(0, Cap, Vs),
    findall([v-V|Env], ( member(Env, Envs), member(V, Vs) ), VEnvs),
    length(Vs, N),
    findall(seg(P, N), ( nth0(I, Envs, _), P is I * N ), Segs).

%% The form over one range: each fact's v from A to B. The facts whose
%% range lies under the cap are read off the vector of the formula of v;
%% once they fit, the others are run directly, v by v.
inf_loop_form(Form, Head, T, l(Ranges, Segs, Envs, VPool, PPool, Cap), Want, Line) :-
    inf_loop_kind(Form, T, Kind),
    findall(c(C, Vec), ( member(e(_, Kind, C, Vec), VPool), inf_loop_needs(Form, C) ), Cs),
    member(c(C, CVec), Cs),
    inf_time_ok,
    inf_seg_lists(Segs, CVec, PerFact),
    member(r(n(A), B, BV), Ranges),
    inf_items(BV, PerFact, Envs, Want, 0, Cap, A, Small, Big),
    inf_quick_items(Form, A, Small, PPool),
    findall(BB-Bg, ( member(Bg, Big), Bg = big(_, _, BB, _) ), BKs), keysort(BKs, BKs1), pairs_values(BKs1, BigS),
    inf_big_quick(BigS, A, C, Form, PPool, Small, All),
    inf_fit_items(Form, A, All, PPool, Extra),
    inf_loop_line(Form, Head, n(A), B, C, Extra, Line).

%% A test of items that needs no start (since 2.13.0): the whole fit for
%% a form whose start is fixed, the bound for a greatest or a least, the
%% places a v holds for a first. The big facts are run one at a time,
%% the smallest first, each tested as it is made: through 2.12.0 every
%% fit of the small facts ran them all, once for each start tried.
inf_quick_items(Form, A, Its, PPool) :-
    (   Form = fold(Op), \+ inf_fold_start(Op, _)
    ->  inf_fold_bound_ok(Op, Its),
        once(( inf_fold_starts(Op, Its, PPool, _, SVec), inf_start_holds(Op, Its, SVec) ))
    ;   Form == first
    ->  inf_first_true_ok(A, Its),
        once(( inf_first_defaults(Its, PPool, _, EVec), inf_default_holds(Its, EVec) ))
    ;   once(inf_fit_items(Form, A, Its, [], _))
    ).

%% A start that holds at every item where it must be the result.
inf_start_holds(Op, Its, SVec) :-
    forall(member(it(I, P, v(W)), Its),
           (   P == [] -> nth0(I, SVec, v(W))
           ;   findall(X, member(v(X), P), Xs),
               ( Op == greatest -> max_list(Xs, M), ( M < W -> nth0(I, SVec, v(W)) ; true )
               ; Op == least -> min_list(Xs, M), ( M > W -> nth0(I, SVec, v(W)) ; true )
               ; true )
           )).

inf_default_holds(Its, EVec) :-
    forall(( member(it(I, P, W), Its), \+ memberchk(v(true), P) ), nth0(I, EVec, W)).

%% The big facts one at a time, the small ones' items with them.
inf_big_quick([], _, _, _, _, All, All).
inf_big_quick([Bg|Bs], A, C, Form, PPool, Acc, All) :-
    inf_big_items([Bg], A, C, [It]),
    Acc1 = [It|Acc],
    inf_quick_items(Form, A, Acc1, PPool),
    inf_big_quick(Bs, A, C, Form, PPool, Acc1, All).

inf_loop_kind(count, int, bool).
inf_loop_kind(first, int, bool).
inf_loop_kind(every, bool, bool).
inf_loop_kind(some, bool, bool).
inf_loop_kind(fold(_), int, int).
inf_loop_kind(fold(sum), float, float).
inf_loop_kind(fold(list), list(E), E).
inf_loop_kind(fold(text), string, string).

%% A condition must name v; a sum's or a product's term need not (the
%% product of b for v from 1 to e).
inf_loop_needs(fold(Op), _) :- memberchk(Op, [sum, product, list, text]), !.
inf_loop_needs(_, C) :- inf_uses_v(C).

inf_uses_v(p(v)) :- !.
inf_uses_v(C) :- compound(C), C \= p(_), C =.. [_|As], member(A, As), inf_uses_v(A), !.

inf_seg_lists([], _, []).
inf_seg_lists([seg(P, N)|Ss], Vec, [L|Ls]) :-
    length(Skip, P), append(Skip, Rest, Vec),
    length(L, N), append(L, _, Rest),
    inf_seg_lists(Ss, Vec, Ls).

%% it(Index, Part, Want): Part the formula's values for v from A to the
%% fact's B, read off the vector; a fact whose B passes the cap goes to
%% Big, as big(Index, Env, B, Want).
inf_items([], [], [], [], _, _, _, [], []).
inf_items([v(B)|BVs], [L|Ls], [Env|Envs], [W|Ws], I, Cap, A, Small, Big) :- !,
    integer(B),
    I1 is I + 1,
    (   B > Cap
    ->  Big = [big(I, Env, B, W)|Big1], Small = Small1
    ;   ( A > B -> Part = [] ; inf_slice_list(L, A, B, Part) ),
        Small = [it(I, Part, W)|Small1], Big = Big1
    ),
    inf_items(BVs, Ls, Envs, Ws, I1, Cap, A, Small1, Big1).

%% The elements A to B of a list (since 2.13.0: read one by one with
%% nth0/3, which walked the list again for each).
inf_slice_list(L, A, B, Part) :-
    length(Pre, A), append(Pre, Rest, L),
    N is B - A + 1, length(Part, N), append(Part, _, Rest), !.

inf_big_items([], _, _, []).
inf_big_items([big(I, Env, B, W)|Bs], A, C, [it(I, Part, W)|Its]) :-
    B =< A + 20000,
    findall(R, ( between(A, B, V), inf_eval(C, [v-V|Env], R) ), Part),
    inf_big_items(Bs, A, C, Its).

%% The items fit the form: Extra is a fold's start or a first's default
%% where one is needed (chosen from the formulas of the parameters at
%% the first items, held at the rest), else none.
inf_fit_items(count, _, Its, _, none) :-
    forall(member(it(_, P, W), Its),
           ( \+ memberchk(e(_), P), include(==(v(true)), P, Ts), length(Ts, N), W == v(N) )).
inf_fit_items(every, _, Its, _, none) :-
    forall(member(it(_, P, W), Its),
           ( inf_upto(P, v(false), Q), \+ memberchk(e(_), Q), ( memberchk(v(false), P) -> W == v(false) ; W == v(true) ) )).
inf_fit_items(some, _, Its, _, none) :-
    forall(member(it(_, P, W), Its),
           ( inf_upto(P, v(true), Q), \+ memberchk(e(_), Q), ( memberchk(v(true), P) -> W == v(true) ; W == v(false) ) )).
inf_fit_items(fold(Op), _, Its, PPool, Extra) :-
    (   inf_fold_start(Op, S0)
    ->  Extra = none,
        forall(member(it(_, P, W), Its), ( inf_fold(Op, P, S0, R), inf_same(R, W) ))
    ;   inf_fold_bound_ok(Op, Its),
        (   nonvar(Extra) -> Extra = _-SVec
        ;   inf_fold_starts(Op, Its, PPool, SX0, SVec), Extra = SX0-SVec
        ),
        forall(member(it(I, P, W), Its),
               ( nth0(I, SVec, v(S)), integer(S), inf_fold(Op, P, S, R), inf_same(R, W) ))
    ).
inf_fit_items(first, A, Its, PPool, Extra) :-
    (   nonvar(Extra)
    ->  ( Extra == none -> EVec = none ; Extra = _-EVec ),
        forall(member(it(I, P, W), Its), inf_first_fits(P, A, I, EVec, W))
    ;   forall(member(it(I, P, W), Its), inf_first_fits(P, A, I, none, W))
    ->  Extra = none
    ;   inf_first_true_ok(A, Its),
        inf_first_defaults(Its, PPool, EX, EVec),
        forall(member(it(I, P, W), Its), inf_first_fits(P, A, I, EVec, W)),
        Extra = EX-EVec
    ).

%% The defaults to try: at an item where no v holds, the default is the
%% result there (since 2.13.0, as inf_fold_starts/5).
inf_first_defaults(Its, PPool, EX, EVec) :-
    (   member(it(I, P, v(W)), Its), \+ memberchk(v(true), P)
    ->  inf_start_index(PPool, Ix),
        ( get_assoc(I-W, Ix, Es) -> true ; Es = [] ),
        member(EX-EVec, Es)
    ;   member(e(_, int, EX, EVec), PPool)
    ).

%% Where a v holds, the least is that v whatever the default (since
%% 2.13.0: asked before a default is sought).
inf_first_true_ok(A, Its) :-
    forall(member(it(_, P, W), Its),
           (   inf_upto(P, v(true), Q), \+ memberchk(e(_), Q),
               (   last(Q, v(true)) -> length(Q, N), V is A + N - 1, W == v(V) ; true )
           )).

%% A greatest is at least each item's values, a least at most (since
%% 2.13.0: asked before a start is sought among the formulas of the
%% parameters, which made each try 50).
inf_fold_bound_ok(Op, Its) :-
    forall(member(it(_, P, W), Its),
           (   P == [] -> true
           ;   \+ memberchk(e(_), P), W = v(WV), number(WV),
               findall(X, member(v(X), P), Xs),
               (   Op == greatest -> max_list(Xs, M), M =< WV
               ;   Op == least -> min_list(Xs, M), M >= WV
               ;   true
               )
           )).

%% The starts to try: where an item's values are all below the result
%% (or it has none), the start is the result there, so only the formulas
%% with that value at that fact are tried (since 2.13.0: every formula of
%% the parameters was tried by a whole fold, a million folds on
%% mean_divisor's facts).
inf_fold_starts(Op, Its, PPool, SX, SVec) :-
    (   memberchk(Op, [greatest, least]),
        member(it(I, P, v(W)), Its),
        (   P == [] -> true
        ;   findall(X, member(v(X), P), Xs),
            ( Op == greatest -> max_list(Xs, M), M < W ; min_list(Xs, M), M > W )
        )
    ->  inf_start_index(PPool, Ix),
        ( get_assoc(I-W, Ix, Es) -> true ; Es = [] ),
        member(SX-SVec, Es)
    ;   member(e(_, int, SX, SVec), PPool)
    ).

%% The formulas of the parameters by fact and value, made once a search.
inf_start_index(PPool, Ix) :-
    (   nb_current('$inf_start_ix', K-Ix0), K == PPool
    ->  Ix = Ix0
    ;   findall((I-V)-(SX-SVec), ( member(e(_, int, SX, SVec), PPool), nth0(I, SVec, v(V)) ), Ps),
        keysort(Ps, Ps1),
        inf_group_pairs(Ps1, Gs),
        list_to_assoc(Gs, Ix),
        nb_setval('$inf_start_ix', PPool-Ix)
    ).

inf_group_pairs([], []).
inf_group_pairs([K-V|KVs], [K-[V|Vs]|Gs]) :-
    inf_same_key(K, KVs, Vs, Rest),
    inf_group_pairs(Rest, Gs).

inf_same_key(K, [K1-V|KVs], [V|Vs], Rest) :- K1 == K, !, inf_same_key(K, KVs, Vs, Rest).
inf_same_key(_, Rest, [], Rest).

inf_fold_start(sum, 0).
inf_fold_start(product, 1).
inf_fold_start(list, []).
inf_fold_start(text, S) :- atom_string('', S).

inf_upto([], _, []).
inf_upto([X|Xs], S, [X|Ys]) :- ( X == S -> Ys = [] ; inf_upto(Xs, S, Ys) ).

inf_first_fits(P, A, I, EVec, W) :-
    inf_upto(P, v(true), Q),
    \+ memberchk(e(_), Q),
    (   last(Q, v(true))
    ->  length(Q, N), V is A + N - 1, W == v(V)
    ;   EVec \== none, nth0(I, EVec, E), inf_same(E, W)
    ).

inf_fold(_, [], S, v(S)).
inf_fold(Op, [v(X)|Xs], S0, R) :-
    inf_fold_step(Op, S0, X, S),
    inf_fold(Op, Xs, S, R).

inf_fold_step(list, S0, X, S) :- !, append(S0, [X], S).
inf_fold_step(text, S0, X, S) :- !, string(X), string_concat(S0, X, S).
inf_fold_step(Op, S0, X, S) :-
    number(X),
    catch(( Op == sum -> S is S0 + X ; Op == product -> S is S0 * X ; Op == greatest -> S is max(S0, X) ; S is min(S0, X) ), _, fail).

inf_loop_line(count, Head, A, B, C, _, Line) :-
    inf_texts([A, B, C], [AT, BT, CT]),
    format(atom(Line), '~w is the number of v from ~w to ~w such that ~w', [Head, AT, BT, CT]).
inf_loop_line(every, Head, A, B, C, _, Line) :-
    inf_texts([A, B, C], [AT, BT, CT]),
    format(atom(Line), '~w is true when ~w for every v from ~w to ~w', [Head, CT, AT, BT]).
inf_loop_line(some, Head, A, B, C, _, Line) :-
    inf_texts([A, B, C], [AT, BT, CT]),
    format(atom(Line), '~w is true when ~w for some v from ~w to ~w', [Head, CT, AT, BT]).
inf_loop_line(fold(Op), Head, A, B, E, Start, Line) :-
    inf_texts([A, B, E], [AT, BT, ET]),
    (   Start == none
    ->  format(atom(Line), '~w is the ~w of ~w for v from ~w to ~w', [Head, Op, ET, AT, BT])
    ;   Start = SX-_, inf_text(SX, ST),
        format(atom(Line), '~w is the ~w of ~w for v from ~w to ~w, starting from ~w', [Head, Op, ET, AT, BT, ST])
    ).
inf_loop_line(first, Head, A, B, C, Else, Line) :-
    inf_texts([A, B, C], [AT, BT, CT]),
    (   Else == none
    ->  format(atom(Line), '~w is the least v from ~w to ~w such that ~w, or -1 if there is none', [Head, AT, BT, CT])
    ;   Else = EX-_, inf_text(EX, ET),
        format(atom(Line), '~w is the least v from ~w to ~w such that ~w, or ~w if there is none', [Head, AT, BT, CT, ET])
    ).

%% ---- iteration ------------------------------------------------------------------------
%%
%% A DRIVER x starts from an int parameter (or its abs) and is taken down
%% (x quot 10, x quot 2, x - 1, ...) while a test of it holds (x > 0, x !=
%% 0, x > 1, x != 1); one or two states s, t start from 0 or 1 and each
%% becomes a formula of the states and x at each step; H is s. Or (Euclid)
%% two int parameters a and b each become a formula of the two while a
%% test holds; H is one of them.

inf_iterate(Head, Ps, T, EWs, Hs, Line) :-
    findall(P, member(P-int, Ps), IPs),
    IPs \== [],
    findall(E, member(E-_, EWs), Envs),
    findall(v(W), member(_-W, EWs), Want),
    (   IPs = [_, _],
        inf_iter_pair(Head, IPs, T, Envs, Want, Line)
    ;   inf_iter_driver(Head, Ps, IPs, T, Envs, Want, Hs, Line)
    ).

inf_iter_driver(Head, _Ps, IPs, T, Envs, Want, Hs, Line) :-
    findall(D, member(drive(D), Hs), Ds0),
    append(Ds0, [minus(1), quot(10), quot(2)], Ds1), inf_dedup(Ds1, Ds),
    findall(dr(Start, Cond, Upd, Seqs),
            ( member(P, IPs),
              member(Start, [p(P), abs(p(P))]),
              member(D, Ds),
              member(Cond, [gt(p(x), n(0)), ne(p(x), n(0)), gt(p(x), n(1)), ne(p(x), n(1))]),
              inf_drive_upd(D, Upd),
              findall(Seq, ( member(Env, Envs), inf_drive_seq(Start, Cond, Upd, Env, Seq) ), Seqs),
              length(Seqs, NE), length(Envs, NE),
              \+ ( member(Seq, Seqs), Seq == over ),
              \+ maplist(==([]), Seqs) ),
            Drivers),
    nb_getval('$inf_form_deadline', FD),
    member(NS, [1, text, 2, 3, 4]),
    inf_iter_budget(NS, FD),
    member(dr(Start, Cond, Upd, Seqs), Drivers),
    inf_time_ok,
    inf_iter_states(NS, IPs, Hs, Seqs, Envs, T, Want, States),
    inf_iter_line(Head, x, Start, Cond, Upd, States, Line).

%% The share of the time: two states take half of what is left, three
%% states two thirds of the rest, and four states the rest (since 2.14.0:
%% the search of two states takes its whole share when it finds nothing;
%% four states since 2.15.0). One state and a text or a list as the
%% state take what they need.
inf_iter_budget(1, _).
inf_iter_budget(text, _).
inf_iter_budget(2, FD) :- inf_iter_share(FD, 0.5).
inf_iter_budget(3, FD) :- inf_iter_share(FD, 0.6667).
inf_iter_budget(4, FD) :- nb_setval('$inf_form_deadline', FD).

inf_iter_share(FD, K) :-
    statistics(cputime, T),
    D is T + max(0.0, FD - T) * K,
    nb_setval('$inf_form_deadline', D).

inf_drive_upd(minus(K), sub(p(x), n(K))).
inf_drive_upd(quot(K), quot(p(x), n(K))).

%% The values the driver takes, each step's x before its update; `over'
%% for a driver that does not end within 200 steps.
inf_drive_seq(Start, Cond, Upd, Env, Seq) :-
    inf_eval(Start, Env, v(X0)), integer(X0),
    inf_drive_run(X0, Cond, Upd, Env, 200, Seq).

inf_drive_run(X, Cond, Upd, Env, K, Seq) :-
    (   inf_eval(Cond, [x-X|Env], v(true))
    ->  (   K =< 0 -> Seq = over
        ;   inf_eval(Upd, [x-X|Env], v(X1)),
            K1 is K - 1,
            inf_drive_run(X1, Cond, Upd, Env, K1, Seq1),
            ( Seq1 == over -> Seq = over ; Seq = [X|Seq1] )
        )
    ;   Seq = []
    ).

%% The states folded along the driver: their starts, their updates (the
%% states, x and the parameters), the last state the result.
inf_iter_states(1, IPs, Hs, Seqs, Envs, T, Want, [s-S0-U]) :-
    inf_state_starts(T, Starts),
    inf_upd_pool([s], IPs, Hs, 5, Pool),
    member(S0, Starts),
    member(U, Pool),
    inf_time_ok,
    inf_iter_fits(Seqs, Envs, [s-S0-U], s, Want).
inf_iter_states(2, IPs, Hs, Seqs, Envs, T, Want, [s-S0-U, t-T0-V]) :-
    inf_state_starts(T, Starts),
    inf_upd_pool([s, t], IPs, Hs, 3, Pool),
    member(S0, Starts), member(T0, Starts),
    member(U, Pool), member(V, Pool),
    inf_time_ok,
    inf_iter_fits(Seqs, Envs, [s-S0-U, t-T0-V], s, Want).

%% Three states (since 2.14.0), for an int, in two shapes: a WINDOW (s
%% becomes t, t becomes u, u a formula of the three and x, size 5 at
%% most: `u becomes (s + t) + u', tribonacci), and a SUM OR A PRODUCT
%% ALONG A WINDOW OF TWO (s becomes s + t, s + u, s + x, s * t, s * u or
%% s * x; t becomes u; u a formula of t, u and x, size 3 at most: the sum
%% of the first fibonacci numbers). Each state starts from 0 or 1.
inf_iter_states(3, _, _, Seqs, Envs, int, Want, States) :-
    inf_state_starts(int, Starts),
    inf_iter3_pools(WPool, FPool),
    (   member(E, WPool),
        States = [s-S0-p(t), t-T0-p(u), u-U0-E]
    ;   member(Op, [add, mul]), member(Y, [p(t), p(u), p(x)]),
        Acc =.. [Op, p(s), Y],
        member(F, FPool),
        States = [s-S0-Acc, t-T0-p(u), u-U0-F]
    ),
    inf_time_ok,
    member(S0, Starts), member(T0, Starts), member(U0, Starts),
    inf_iter_fits(Seqs, Envs, States, s, Want).

%% Four states (since 2.15.0), for an int: a LINEAR WINDOW, s becomes t,
%% t becomes u, u becomes w, w a sum of the four, each 0, 1 or 2 times
%% (tetranacci: w becomes s + t + u + w). Each state starts from 0 or 1.
inf_iter_states(4, _, _, Seqs, Envs, int, Want, States) :-
    inf_state_starts(int, Starts),
    findall(K-E, ( member(A, [0, 1, 2]), member(B, [0, 1, 2]), member(C, [0, 1, 2]), member(D, [0, 1, 2]),
                   K is A + B + C + D, K > 0, D + C + B > 0,
                   inf_linear([A-s, B-t, C-u, D-w], E) ), KEs0),
    keysort(KEs0, KEs),
    member(_-E, KEs),
    States = [s-S0-p(t), t-T0-p(u), u-U0-p(w), w-W0-E],
    inf_time_ok,
    member(S0, Starts), member(T0, Starts), member(U0, Starts), member(W0, Starts),
    inf_iter_fits(Seqs, Envs, States, s, Want).
%% A text or a list as the state (since 2.15.0): s starts empty, and at
%% each step a formula of x (and the parameters, size 3 at most) is put
%% before it or after it: `s becomes str(x rem 2) + s', `s becomes
%% append(s, x rem 10)'.
inf_iter_states(text, IPs, Hs, Seqs, Envs, T, Want, [s-S0-U]) :-
    ( T == string -> true ; T = list(int) ),
    inf_empty(T, S0),
    findall(P-int, member(P, IPs), PVs),
    inf_sample_envs([x-int|PVs], 12, EEnvs),
    inf_pool(EEnvs, [x-int|PVs], [], Hs, 3, EP0),
    findall(E, ( member(e(_, int, E, _), EP0), inf_holds(E, p(x)) ), Es),
    member(E, Es),
    (   T == string -> member(U, [add(str(E), p(s)), add(p(s), str(E)), add(char(E), p(s)), add(p(s), char(E))])
    ;   member(U, [add(lst(E), p(s)), append(p(s), E)])
    ),
    inf_time_ok,
    inf_iter_fits(Seqs, Envs, [s-S0-U], s, Want).

%% a * s + b * t + ..., the terms whose count is 0 left out.
inf_linear(KVs, E) :-
    findall(X, ( member(K-V, KVs), K > 0, ( K =:= 1 -> X = p(V) ; X = mul(n(K), p(V)) ) ), [X0|Xs]),
    foldl([X, A0, A]>>(A = add(A0, X)), Xs, X0, E).

%% The updates of the two shapes, made once a search: told apart on
%% sample inputs, each naming a state.
inf_iter3_pools(WPool, FPool) :-
    (   nb_current('$inf_iter3', W0-F0), W0 \== none
    ->  WPool = W0, FPool = F0
    ;   WVars = [x-int, s-int, t-int, u-int],
        inf_sample_envs(WVars, 12, WEnvs),
        inf_pool(WEnvs, WVars, [], [], 5, WP0),
        findall(X, ( member(e(_, int, X, _), WP0), X \= n(_), X \== p(x), X \== p(u),
                     once(( member(St, [s, t, u]), inf_holds(X, p(St)) )) ), WPool),
        FVars = [x-int, t-int, u-int],
        inf_sample_envs(FVars, 12, FEnvs),
        inf_pool(FEnvs, FVars, [], [], 3, FP0),
        findall(X, ( member(e(_, int, X, _), FP0), X \= n(_), X \== p(u),
                     once(( member(St, [t, u]), inf_holds(X, p(St)) )) ), FPool),
        nb_setval('$inf_iter3', WPool-FPool)
    ).

inf_state_starts(int, [n(0), n(1)]).
inf_state_starts(bool, [b(true), b(false)]).

%% Updates of the states. First the shapes of an accumulator, each with E
%% a formula of x and the parameters (size 3 at most): S + E, S * E,
%% S * 2 + E, S * 10 + E, and E alone; then any formula of the states, x
%% and the parameters (size 3 at most). The values of the states are not
%% known before the update is chosen, so formulas are told apart on
%% sample inputs (inf_sample_envs/3).
inf_upd_pool(States, IPs, Hs, _MaxS, Pool) :-
    findall(P-int, member(P, IPs), PVs),
    inf_sample_envs([x-int|PVs], 12, EEnvs),
    inf_pool(EEnvs, [x-int|PVs], [], Hs, 3, EP0),
    findall(E, ( member(e(_, int, E, _), EP0), E \== n(0) ), Es),
    findall(U, ( member(S, States), member(E, Es),
                 member(U, [add(p(S), E), mul(p(S), E), add(mul(p(S), n(2)), E), add(mul(p(S), n(10)), E), E]) ),
            Us1),
    findall(S-int, member(S, States), SVs),
    append([[x-int], SVs, PVs], Vars),
    inf_sample_envs(Vars, 12, Envs),
    inf_pool(Envs, Vars, [], Hs, 3, P0),
    findall(X, ( member(e(_, int, X, _), P0), \+ X = n(_) ), Us2),
    append(Us1, Us2, Us3),
    inf_dedup(Us3, Pool).

%% Inputs to tell formulas of unknown values apart: each variable its own
%% values, the same in every run (a seed of their own).
inf_sample_envs(Vars, N, Envs) :-
    set_random(seed(77)),
    findall(Env, ( between(1, N, _),
                   findall(V-X, ( member(V-_, Vars), X is random(41) - 8 ), Env) ), Envs).

inf_iter_fits([], [], _, _, []).
inf_iter_fits([Seq|Seqs], [Env|Envs], States, R, [W|Ws]) :-
    findall(N-V, ( member(N-S0-_, States), inf_eval(S0, Env, v(V)) ), Vals0),
    inf_iter_run(Seq, Env, States, Vals0, Vals),
    memberchk(R-RV, Vals),
    inf_same(v(RV), W),
    inf_iter_fits(Seqs, Envs, States, R, Ws).

inf_iter_run([], _, _, Vals, Vals).
inf_iter_run([X|Xs], Env, States, Vals0, Vals) :-
    append([[x-X], Vals0, Env], E1),
    findall(N-V, ( member(N-_-U, States), inf_eval(U, E1, v(V)) ), Vals1),
    length(Vals1, K), length(States, K),
    inf_iter_run(Xs, Env, States, Vals1, Vals).

inf_iter_line(Head, D, Start, Cond, Upd, States, Line) :-
    inf_text(Start, ST), inf_text(Cond, CT), inf_text(Upd, UT),
    findall(Tx, ( member(N-S0-_, States), inf_text(S0, S0T), format(atom(Tx), '~w = ~w', [N, S0T]) ), Starts),
    findall(Tx, ( member(N-_-U, States), inf_text(U, U1), format(atom(Tx), '~w becomes ~w', [N, U1]) ), Upds),
    atomic_list_concat(Starts, ', ', StT),
    atomic_list_concat(Upds, ', ', UpT),
    States = [R-_-_|_],
    format(atom(Line), 'Start with ~w = ~w, ~w. While ~w, ~w becomes ~w, ~w. ~w is ~w',
           [D, ST, StT, CT, D, UT, UpT, Head, R]).

%% Euclid's: a and b each a formula of the two (size 3 at most), while a
%% test of one of them holds.
inf_iter_pair(Head, [A, B], T, Envs, Want, Line) :-
    T == int,
    inf_sample_envs([a-int, b-int], 12, PEnvs),
    inf_pool(PEnvs, [a-int, b-int], [], [], 3, P0),
    findall(X, ( member(e(_, int, X, _), P0), \+ X = n(_) ), Pool),
    member(Abs, [no, yes]),
    member(Cond, [ne(p(b), n(0)), gt(p(b), n(0)), ne(p(a), n(0)), ne(p(a), p(b))]),
    member(U, Pool), member(V, Pool),
    inf_time_ok,
    member(R, [a, b]),
    inf_pair_fits(Envs, A, B, Abs, Cond, U, V, R, Want),
    (   Abs == yes -> format(atom(SA), 'abs(~w)', [A]), format(atom(SB), 'abs(~w)', [B])
    ;   SA = A, SB = B
    ),
    inf_text(Cond, CT), inf_text(U, UT), inf_text(V, VT),
    format(atom(Line), 'Start with a = ~w, b = ~w. While ~w, a becomes ~w, b becomes ~w. ~w is ~w',
           [SA, SB, CT, UT, VT, Head, R]).

inf_pair_fits([], _, _, _, _, _, _, _, []).
inf_pair_fits([Env|Envs], A, B, Abs, Cond, U, V, R, [W|Ws]) :-
    memberchk(A-X0, Env), memberchk(B-Y0, Env),
    (   Abs == yes -> catch(( X is abs(X0), Y is abs(Y0) ), _, fail) ; X = X0, Y = Y0 ),
    inf_pair_run(X, Y, Cond, U, V, 300, XR, YR),
    ( R == a -> inf_same(v(XR), W) ; inf_same(v(YR), W) ),
    inf_pair_fits(Envs, A, B, Abs, Cond, U, V, R, Ws).

inf_pair_run(X, Y, Cond, U, V, K, XR, YR) :-
    (   inf_eval(Cond, [a-X, b-Y], v(true))
    ->  K > 0,
        inf_eval(U, [a-X, b-Y], v(X1)), inf_eval(V, [a-X, b-Y], v(Y1)),
        K1 is K - 1,
        inf_pair_run(X1, Y1, Cond, U, V, K1, XR, YR)
    ;   XR = X, YR = Y
    ).

%% ---- the pool -------------------------------------------------------------------------
%%
%% inf_pool(+Envs, +Vars, +LoopVars, +Hints, +MaxSize, -Pool): the
%% formulas of size 1 to MaxSize over Vars (Name-Type), each with its
%% vector of values over Envs (v(X) or e(Kind)), smallest first; of two
%% with the same type and vector only the first is kept. Pool is a list
%% of e(Size, Type, Formula, Vector).

inf_pool(Envs, Vars, _, Hs, MaxS, Pool) :-
    empty_assoc(Seen0),
    inf_leaves(Vars, Hs, Leaves),
    inf_add_all(Leaves, 1, Envs, Seen0, Seen1, [], L1),
    inf_grow(2, MaxS, Envs, Vars, Seen1, [1-L1], Levels),
    findall(E, ( member(_-L, Levels), member(E, L) ), Pool0),
    Pool = Pool0.

inf_add_all([], _, _, Seen, Seen, Acc, L) :- reverse(Acc, L).
inf_add_all([T-X|Xs], S, Envs, Seen0, Seen, Acc, L) :-
    (   inf_vector(X, Envs, Vec),
        \+ inf_all_errors(Vec),
        \+ get_assoc(T-Vec, Seen0, _)
    ->  put_assoc(T-Vec, Seen0, X, Seen1),
        inf_add_all(Xs, S, Envs, Seen1, Seen, [e(S, T, X, Vec)|Acc], L)
    ;   inf_add_all(Xs, S, Envs, Seen0, Seen, Acc, L)
    ).

inf_all_errors(Vec) :- \+ memberchk(v(_), Vec).

inf_vector(X, Envs, Vec) :- findall(R, ( member(Env, Envs), inf_eval(X, Env, R) ), Vec).


inf_grow(S, MaxS, _, _, _, Levels, Levels) :- S > MaxS, !.
inf_grow(S, MaxS, Envs, Vars, Seen0, Levels0, Levels) :-
    findall(T-X, inf_compose(S, Levels0, Vars, T, X), Xs0),
    inf_first_n(Xs0, 6000, Xs),
    inf_add_all(Xs, S, Envs, Seen0, Seen1, [], L),
    S1 is S + 1,
    append(Levels0, [S-L], Levels1),
    (   inf_time_ok -> inf_grow(S1, MaxS, Envs, Vars, Seen1, Levels1, Levels)
    ;   Levels = Levels1
    ).

%% The leaves: the variables, the constants, and the pieces the words
%% give.
inf_leaves(Vars, Hs, Leaves) :-
    findall(T-p(N), member(N-T, Vars), L1),
    findall(int-n(K), member(K, [0, 1, 2, 10]), L2),
    findall(T-X, ( member(piece(K), Hs), inf_piece(K, Vars, T, X) ), L3),
    findall(T-X, ( inf_grows(T), inf_empty(T, X) ), L4),
    findall(T-kc(K, Args), ( inf_known(K, ATs, T), inf_kargs(ATs, Vars, Args) ), L5),
    append([L1, L2, L5, L3, L4], Leaves).

%% A known concept (since 2.15.0, option concepts(Ks)): its name, its
%% parameters' types and its result's type.
inf_known(K, ATs, T) :- nb_current('$inf_known', Ks), member(known(K, ATs, T, _), Ks).

%% The arguments of a known concept's call at the leaves: distinct
%% variables of its parameters' types.
inf_kargs([], _, []).
inf_kargs([T|Ts], Vars, [p(N)|As]) :-
    member(N-T, Vars),
    inf_kargs(Ts, Vars, As),
    \+ memberchk(p(N), As).

%% The type of the result, whose calls the pool grows (a string's and a
%% list's are grown only where the result is one).
inf_rtype(T) :- nb_current('$inf_rtype', T0), T0 \== [], T = T0.

%% A type the pool grows the calls of: the result's, and its elements'
%% (since 2.13.0: a list of strings grows the strings' calls).
inf_grows(T) :- inf_rtype(R), inf_part(R, T).

inf_part(R, R).
inf_part(list(E), T) :- inf_part(E, T).

inf_empty(string, s(S)) :- atom_string('', S).
inf_empty(list(_), l([])).

inf_piece(divides, Vars, bool, eq(rem(p(N), p(v)), n(0))) :- memberchk(v-int, Vars), member(N-int, Vars), N \== v.
inf_piece(even, Vars, bool, eq(rem(p(N), n(2)), n(0))) :- member(N-int, Vars).
inf_piece(square, Vars, int, mul(p(N), p(N))) :- member(N-int, Vars).
inf_piece(digit, Vars, int, rem(p(N), n(10))) :- member(N-int, Vars).
inf_piece(bit, Vars, int, rem(p(N), n(2))) :- member(N-int, Vars).
inf_piece(char_at, Vars, string, substring(p(S), sub(p(v), n(1)), p(v))) :- memberchk(v-int, Vars), member(S-string, Vars).
inf_piece(item, Vars, E, get(p(X), sub(p(v), n(1)))) :- memberchk(v-int, Vars), member(X-list(E), Vars).
inf_piece(reverse, Vars, string, substring(p(S), sub(len(p(S)), p(v)), add(sub(len(p(S)), p(v)), n(1)))) :-
    memberchk(v-int, Vars), member(S-string, Vars).
inf_piece(reverse, Vars, E, get(p(X), sub(len(p(X)), p(v)))) :-
    memberchk(v-int, Vars), member(X-list(E), Vars).

%% A formula of size S: an operator over formulas whose sizes sum to S - 1.
inf_compose(S, Levels, _, T, X) :-
    S1 is S - 1,
    member(S1-L, Levels),
    member(e(_, TA, A, _), L),
    inf_unary(TA, A, T, X).
inf_compose(S, Levels, _, T, X) :-
    S1 is S - 1,
    between(1, S1, I), J is S1 - I, J >= 1,
    member(I-LA, Levels), member(J-LB, Levels),
    member(e(_, TA, A, _), LA),
    member(e(_, TB, B, _), LB),
    inf_binary(TA, TB, A, B, T, X).
inf_compose(S, Levels, _, T, ite(C, A, B)) :-
    S1 is S - 1, S1 >= 3,
    between(1, S1, I), between(1, S1, J), K is S1 - I - J, K >= 1,
    member(I-LC, Levels), member(J-LA, Levels), member(K-LB, Levels),
    member(e(_, bool, C, _), LC),
    member(e(_, T, A, _), LA), ( memberchk(T, [int, float, string]) -> true ; T = list(_) ),
    member(e(_, T, B, _), LB),
    A \== B.
inf_compose(S, Levels, _, T, X) :-
    inf_grows(T), ( T == string -> true ; T = list(_) ),
    S1 is S - 1, S1 >= 3,
    between(1, S1, I), between(1, S1, J), K is S1 - I - J, K >= 1,
    member(I-LA, Levels), member(e(_, T, A, _), LA),
    member(J-LB, Levels), member(e(_, int, B, _), LB),
    member(K-LC, Levels), member(e(_, int, C, _), LC),
    B \== C,
    ( T == string -> X = substring(A, B, C) ; X = sublist(A, B, C) ).

inf_unary(TA, A, T, kc(K, [A])) :- A \= p(_), A \= n(_), inf_kc_arg(A), inf_known(K, [TA], T).
inf_unary(int, A, int, abs(A)) :- A \= n(_), A \= abs(_).
inf_unary(bool, A, bool, not(A)) :- A \= not(_).
inf_unary(int, A, float, float(A)) :- A \= n(_).
inf_unary(string, A, int, len(A)).
inf_unary(list(_), A, int, len(A)).
inf_unary(int, A, string, str(A)) :- inf_grows(string).
inf_unary(int, A, string, char(A)) :- inf_grows(string).
inf_unary(E, A, list(E), lst(A)) :- inf_grows(list(E)).

%% An argument of a known concept's call inside a formula: a leaf, or an
%% operation on two leaves (`is_prime(n + 2)', `fib(n - 1)').
inf_kc_arg(p(_)) :- !.
inf_kc_arg(n(_)) :- !.
inf_kc_arg(X) :- X =.. [_, A, B], inf_kc_leaf(A), inf_kc_leaf(B).

inf_kc_leaf(p(_)).
inf_kc_leaf(n(_)).

inf_binary(TA, TB, A, B, T, kc(K, [A, B])) :-
    inf_kc_arg(A), inf_kc_arg(B), A \== B, \+ ( A = p(_), B = p(_) ), inf_known(K, [TA, TB], T).

inf_binary(int, int, A, B, int, X) :-
    member(Op, [add, sub, mul, quot, rem]),
    \+ ( A = n(_), B = n(_) ),
    inf_sym_ok(Op, A, B),
    \+ ( memberchk(Op, [quot, rem]), memberchk(B, [n(0), n(1)]) ),
    \+ ( memberchk(Op, [sub, quot, rem]), A == B ),
    \+ ( Op == mul, ( A == n(1) ; B == n(1) ; A == n(0) ; B == n(0) ) ),
    \+ ( memberchk(Op, [add, sub]), B == n(0) ),
    \+ ( Op == add, A == n(0) ),
    X =.. [Op, A, B].
inf_binary(int, int, A, B, bool, X) :-
    member(Op, [eq, ne, lt, le, gt, ge]),
    \+ ( A = n(_), B = n(_) ), A \== B,
    inf_sym_ok(Op, A, B),
    X =.. [Op, A, B].
inf_binary(bool, bool, A, B, bool, X) :-
    member(Op, [and, or]),
    A @< B,
    X =.. [Op, A, B].
inf_binary(TA, TB, A, B, float, X) :-
    memberchk(TA-TB, [float-float, float-int, int-float, int-int]),
    member(Op, [add, sub, mul, fdiv]),
    \+ ( TA == int, TB == int, Op \== fdiv ),
    \+ ( A = n(_), B = n(_) ),
    inf_sym_ok(Op, A, B),
    X =.. [Op, A, B].
inf_binary(float, float, A, B, bool, X) :-
    member(Op, [lt, le, gt, ge]),
    A \== B,
    X =.. [Op, A, B].
%% An element of a list parameter, or of an element of one (m[i][j]),
%% or of an element of that (t[i][j][k], since 2.15.0).
inf_binary(list(E), int, A, B, E, get(A, B)) :- ( A = p(_) -> true ; A = get(p(_), _) -> true ; A = get(get(p(_), _), _) ).
inf_binary(T, T, A, B, T, add(A, B)) :-
    ( T == string -> true ; T = list(_) ), inf_grows(T),
    \+ inf_empty(T, A), \+ inf_empty(T, B).
inf_binary(list(E), E, A, B, list(E), append(A, B)) :-
    inf_grows(list(E)).
inf_binary(list(E), int, A, B, list(E), remove(A, B)) :-
    inf_grows(list(E)).
inf_binary(T, T, A, B, bool, X) :-
    ( T == string -> true ; T = list(_) ),
    member(Op, [eq, ne]),
    A @< B,
    X =.. [Op, A, B].
inf_binary(string, int, A, B, int, code(A, B)) :- A = p(_).

inf_sym_ok(Op, A, B) :- ( memberchk(Op, [add, mul, eq, ne]) -> A @=< B ; true ).

%% ---- the evaluator --------------------------------------------------------------------
%%
%% inf_eval(+Formula, +Env, -R): R is v(Value) or e(Kind), the IR's
%% meaning (coding/ir/program.pl): an int of 64 bits, quot toward zero,
%% rem with the sign of its left side, / a float.

inf_eval(n(K), _, v(K)) :- !.
inf_eval(b(B), _, v(B)) :- !.
inf_eval(s(S), _, v(S)) :- !.
inf_eval(l(L), _, v(L)) :- !.
inf_eval(call(_, F), Env, R) :- !, inf_eval(F, Env, R).
inf_eval(kc(K, Args), Env, R) :- !,
    findall(RA, ( member(A, Args), inf_eval(A, Env, RA) ), RAs),
    (   memberchk(e(E), RAs) -> R = e(E)
    ;   findall(X, member(v(X), RAs), Vals),
        inf_kcall(K, Vals, R)
    ).
inf_eval(str(A), Env, R) :- !,
    inf_eval(A, Env, RA),
    ( RA = v(X), integer(X) -> number_codes(X, Cs), string_codes(S, Cs), R = v(S) ; RA = v(_) -> R = e(type) ; R = RA ).
inf_eval(char(A), Env, R) :- !,
    inf_eval(A, Env, RA),
    (   RA = v(X), integer(X)
    ->  ( X >= 1, X =< 0x10FFFF, \+ ( X >= 0xD800, X =< 0xDFFF ) -> string_codes(S, [X]), R = v(S) ; R = e(invalid_code) )
    ;   RA = v(_) -> R = e(type) ; R = RA
    ).
inf_eval(lst(A), Env, R) :- !,
    inf_eval(A, Env, RA),
    ( RA = v(X) -> R = v([X]) ; R = RA ).
inf_eval(substring(S, I, J), Env, R) :- !,
    inf_eval3(S, I, J, Env, RS, RI, RJ),
    (   RS = v(XS), RI = v(XI), RJ = v(XJ), string(XS), integer(XI), integer(XJ)
    ->  string_length(XS, N),
        (   XI >= 0, XI =< XJ, XJ =< N -> L is XJ - XI, sub_string(XS, XI, L, _, X), R = v(X) ; R = e(index_error) )
    ;   inf_first_error([RS, RI, RJ], R)
    ).
inf_eval(sublist(Ls, I, J), Env, R) :- !,
    inf_eval3(Ls, I, J, Env, RL, RI, RJ),
    (   RL = v(XL), RI = v(XI), RJ = v(XJ), is_list(XL), integer(XI), integer(XJ)
    ->  length(XL, N),
        (   XI >= 0, XI =< XJ, XJ =< N -> length(B, XI), append(B, Rest, XL), L is XJ - XI, length(X, L), append(X, _, Rest), R = v(X)
        ;   R = e(index_error)
        )
    ;   inf_first_error([RL, RI, RJ], R)
    ).
inf_eval(append(Ls, V), Env, R) :- !,
    inf_eval(Ls, Env, RL), inf_eval(V, Env, RV),
    (   RL = v(XL), RV = v(XV), is_list(XL) -> append(XL, [XV], X), R = v(X)
    ;   inf_first_error([RL, RV], R)
    ).
inf_eval(remove(Ls, I), Env, R) :- !,
    inf_eval(Ls, Env, RL), inf_eval(I, Env, RI),
    (   RL = v(XL), RI = v(K), is_list(XL), integer(K)
    ->  ( K >= 0, nth0(K, XL, _, X) -> R = v(X) ; R = e(index_error) )
    ;   inf_first_error([RL, RI], R)
    ).
inf_eval(p(N), Env, R) :- !, ( memberchk(N-X, Env) -> R = v(X) ; R = e(unbound) ).
inf_eval(not(A), Env, R) :- !,
    inf_eval(A, Env, RA),
    ( RA = v(true) -> R = v(false) ; RA = v(false) -> R = v(true) ; R = RA ).
inf_eval(and(A, B), Env, R) :- !,
    inf_eval(A, Env, RA),
    ( RA = v(false) -> R = RA ; RA = v(true) -> inf_eval(B, Env, R) ; R = RA ).
inf_eval(or(A, B), Env, R) :- !,
    inf_eval(A, Env, RA),
    ( RA = v(true) -> R = RA ; RA = v(false) -> inf_eval(B, Env, R) ; R = RA ).
inf_eval(ite(C, A, B), Env, R) :- !,
    inf_eval(C, Env, RC),
    ( RC = v(true) -> inf_eval(A, Env, R) ; RC = v(false) -> inf_eval(B, Env, R) ; R = RC ).
inf_eval(abs(A), Env, R) :- !,
    inf_eval(A, Env, RA),
    ( RA = v(X) -> inf_num(abs(X), R) ; R = RA ).
inf_eval(float(A), Env, R) :- !,
    inf_eval(A, Env, RA),
    ( RA = v(X), integer(X) -> Y is float(X), R = v(Y) ; RA = v(_) -> R = e(type) ; R = RA ).
inf_eval(len(A), Env, R) :- !,
    inf_eval(A, Env, RA),
    (   RA = v(X)
    ->  ( string(X) -> string_length(X, N), R = v(N) ; is_list(X) -> length(X, N), R = v(N) ; R = e(type) )
    ;   R = RA
    ).
inf_eval(get(L, I), Env, R) :- !,
    inf_eval(L, Env, RL), inf_eval(I, Env, RI),
    (   RL = v(Xs), RI = v(K), is_list(Xs), integer(K)
    ->  ( K >= 0, nth0(K, Xs, X) -> R = v(X) ; R = e(index_error) )
    ;   RL = e(_) -> R = RL ; RI = e(_) -> R = RI ; R = e(type)
    ).
inf_eval(code(S, I), Env, R) :- !,
    inf_eval(S, Env, RS), inf_eval(I, Env, RI),
    (   RS = v(Str), RI = v(K), string(Str), integer(K)
    ->  ( K >= 0, string_length(Str, Len), K < Len -> string_code(K1, Str, C), K1 is K + 1, R = v(C) ; R = e(index_error) )
    ;   RS = e(_) -> R = RS ; RI = e(_) -> R = RI ; R = e(type)
    ).
inf_eval(X, Env, R) :-
    X =.. [Op, A, B],
    inf_eval(A, Env, RA),
    (   RA = e(_) -> R = RA
    ;   inf_eval(B, Env, RB),
        (   RB = e(_) -> R = RB
        ;   RA = v(XA), RB = v(XB), inf_bin(Op, XA, XB, R)
        )
    ).

inf_eval3(A, B, C, Env, RA, RB, RC) :-
    inf_eval(A, Env, RA), inf_eval(B, Env, RB), inf_eval(C, Env, RC).

%% The first error of the operands, in their order, else a type error.
inf_first_error(Rs, R) :- ( member(e(K), Rs) -> R = e(K) ; R = e(type) ).

inf_bin(Op, A, B, R) :-
    (   memberchk(Op, [eq, ne, lt, le, gt, ge])
    ->  inf_cmp(Op, A, B, R)
    ;   Op == add, string(A), string(B)
    ->  string_concat(A, B, S), R = v(S)
    ;   Op == add, is_list(A), is_list(B)
    ->  append(A, B, L), R = v(L)
    ;   number(A), number(B)
    ->  inf_arith(Op, A, B, R)
    ;   R = e(type)
    ).

inf_cmp(Op, A, B, R) :-
    (   number(A), number(B)
    ->  ( inf_cmp_num(Op, A, B) -> R = v(true) ; R = v(false) )
    ;   memberchk(Op, [eq, ne]), ( atom(A), atom(B) ; is_list(A), is_list(B) )
    ->  ( ( Op == eq -> A == B ; A \== B ) -> R = v(true) ; R = v(false) )
    ;   string(A), string(B)
    ->  compare(O, A, B), ( inf_cmp_order(Op, O) -> R = v(true) ; R = v(false) )
    ;   R = e(type)
    ).

inf_cmp_order(eq, =).
inf_cmp_order(ne, <).
inf_cmp_order(ne, >).
inf_cmp_order(lt, <).
inf_cmp_order(le, <).
inf_cmp_order(le, =).
inf_cmp_order(gt, >).
inf_cmp_order(ge, >).
inf_cmp_order(ge, =).

inf_cmp_num(eq, A, B) :- A =:= B.
inf_cmp_num(ne, A, B) :- A =\= B.
inf_cmp_num(lt, A, B) :- A < B.
inf_cmp_num(le, A, B) :- A =< B.
inf_cmp_num(gt, A, B) :- A > B.
inf_cmp_num(ge, A, B) :- A >= B.

inf_arith(add, A, B, R) :- inf_num(A + B, R).
inf_arith(sub, A, B, R) :- inf_num(A - B, R).
inf_arith(mul, A, B, R) :- inf_num(A * B, R).
inf_arith(quot, A, B, R) :- ( integer(A), integer(B) -> ( B =:= 0 -> R = e(zero_division) ; inf_num(A // B, R) ) ; R = e(type) ).
inf_arith(rem, A, B, R) :- ( integer(A), integer(B) -> ( B =:= 0 -> R = e(zero_division) ; inf_num(A rem B, R) ) ; R = e(type) ).
inf_arith(fdiv, A, B, R) :- ( B =:= 0 -> R = e(zero_division) ; inf_num(float(A) / float(B), R) ).

inf_num(Expr, R) :-
    catch(( X is Expr, R = v(X) ), E, inf_err(E, R)).

inf_err(error(evaluation_error(K), _), e(K)) :- !.
inf_err(_, e(error)).

%% ---- the text -------------------------------------------------------------------------
%%
%% A formula said in the definition language: each operand that is not
%% a leaf or a call in brackets.

inf_texts(Xs, Ts) :- maplist(inf_text, Xs, Ts).

inf_text(n(K), T) :- !, ( K < 0 -> format(atom(T), '(0 - ~w)', [-K]) ; format(atom(T), '~w', [K]) ).
inf_text(b(B), B) :- !.
inf_text(p(N), N) :- !.
inf_text(s(_), '\'\'') :- !.
inf_text(l(_), '[]') :- !.
inf_text(call(T, _), T) :- !.
inf_text(kc(K, Args), T) :- !, inf_texts(Args, ATs), atomic_list_concat(ATs, ', ', AT), format(atom(T), '~w(~w)', [K, AT]).
inf_text(str(A), T) :- !, inf_text(A, AT), format(atom(T), 'str(~w)', [AT]).
inf_text(char(A), T) :- !, inf_text(A, AT), format(atom(T), 'char(~w)', [AT]).
inf_text(lst(A), T) :- !, inf_text(A, AT), format(atom(T), '[~w]', [AT]).
inf_text(substring(S, I, J), T) :- !, inf_texts([S, I, J], [ST, IT, JT]), format(atom(T), 'substring(~w, ~w, ~w)', [ST, IT, JT]).
inf_text(sublist(S, I, J), T) :- !, inf_texts([S, I, J], [ST, IT, JT]), format(atom(T), 'sublist(~w, ~w, ~w)', [ST, IT, JT]).
inf_text(append(L, V), T) :- !, inf_texts([L, V], [LT, VT]), format(atom(T), 'append(~w, ~w)', [LT, VT]).
inf_text(remove(L, V), T) :- !, inf_texts([L, V], [LT, VT]), format(atom(T), 'remove(~w, ~w)', [LT, VT]).
inf_text(not(A), T) :- !, inf_operand(A, AT), format(atom(T), 'not ~w', [AT]).
inf_text(abs(A), T) :- !, inf_text(A, AT), format(atom(T), 'abs(~w)', [AT]).
inf_text(float(A), T) :- !, inf_text(A, AT), format(atom(T), 'float(~w)', [AT]).
inf_text(len(A), T) :- !, inf_text(A, AT), format(atom(T), 'len(~w)', [AT]).
inf_text(get(L, I), T) :- !, inf_text(L, LT), inf_text(I, IT), format(atom(T), '~w[~w]', [LT, IT]).
inf_text(code(S, I), T) :- !, inf_text(S, ST), inf_text(I, IT), format(atom(T), 'code(~w, ~w)', [ST, IT]).
inf_text(ite(C, A, B), T) :- !,
    inf_text(C, CT), inf_operand(A, AT), inf_operand(B, BT),
    format(atom(T), '(if ~w then ~w else ~w)', [CT, AT, BT]).
inf_text(X, T) :-
    X =.. [Op, A, B],
    inf_op_text(Op, OT),
    inf_operand(A, AT), inf_operand(B, BT),
    format(atom(T), '~w ~w ~w', [AT, OT, BT]).

inf_operand(X, T) :-
    inf_text(X, T0),
    (   inf_leaf(X) -> T = T0 ; format(atom(T), '(~w)', [T0]) ).

inf_leaf(n(K)) :- K >= 0.
inf_leaf(b(_)).
inf_leaf(kc(_, _)).
inf_leaf(p(_)).
inf_leaf(abs(_)).
inf_leaf(float(_)).
inf_leaf(len(_)).
inf_leaf(get(_, _)).
inf_leaf(code(_, _)).
inf_leaf(ite(_, _, _)).
inf_leaf(s(_)).
inf_leaf(l(_)).
inf_leaf(call(_, _)).
inf_leaf(str(_)).
inf_leaf(char(_)).
inf_leaf(lst(_)).
inf_leaf(substring(_, _, _)).
inf_leaf(sublist(_, _, _)).
inf_leaf(append(_, _)).
inf_leaf(remove(_, _)).

inf_op_text(add, +).
inf_op_text(sub, -).
inf_op_text(mul, *).
inf_op_text(fdiv, /).
inf_op_text(quot, quot).
inf_op_text(rem, rem).
inf_op_text(eq, ==).
inf_op_text(ne, '!=').
inf_op_text(lt, <).
inf_op_text(le, <=).
inf_op_text(gt, >).
inf_op_text(ge, >=).
inf_op_text(and, and).
inf_op_text(or, or).

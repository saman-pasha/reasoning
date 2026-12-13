%% coding/plan/infer.pl -- the REASONING finds a definition from facts
%% (since 2.10.0): method B's own inference, before it asks the model.
%%
%%     infer_definition(+Sig, +Facts, +Options, -Line)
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
%% What the search does not do: a string or a list as the result (the
%% model's definition is kept for those), a call of another concept, a
%% case with more than one condition, an iteration with more than two
%% states besides the one that drives it.

:- use_module('coding/plan/sheet.pl').

%% ---- the entry ------------------------------------------------------------------------

infer_definition(sig(Name, Ps0, T0), Facts, Options, Line) :-
    inf_types(Ps0, Ps), inf_type(T0, T),
    inf_supported(Ps, T),
    findall(Env-W, ( member(fact(Name, As, value(V0)), Facts),
                     inf_env(Ps, As, Env),
                     catch(pls_ex_value(T, V0, W), _, fail) ), EWs0),
    sort(EWs0, EWs1),
    inf_consistent(EWs1),
    EWs1 = [_|_],
    (   memberchk(deadline(DS), Options) -> true ; DS = 10 ),
    (   memberchk(verifies(NV), Options) -> true ; NV = 30 ),
    (   memberchk(size(MaxS), Options) -> true ; MaxS = 7 ),
    (   memberchk(words(Ws0), Options) -> true ; Ws0 = [] ),
    infer_words(Name, Ws1), append(Ws1, Ws0, Ws),
    findall(H, ( member(Wd, Ws), inf_word(Wd, H) ), Hs),
    statistics(cputime, T0s), Deadline is T0s + DS,
    nb_setval('$inf_deadline', Deadline),
    nb_setval('$inf_form_deadline', Deadline),
    nb_setval('$inf_verified', NV),
    nb_setval('$inf_lctx', none),
    nb_setval('$inf_fpool', none),
    findall(P, member(P-_, Ps), PNs),
    atomic_list_concat(PNs, ', ', PT),
    format(atom(Head), '~w(~w)', [Name, PT]),
    G = g(Head, Ps, T, EWs1, Hs, MaxS),
    inf_forms(Hs, T, Forms0),
    (   memberchk(exclude(Excl), Options) -> true ; Excl = [] ),
    exclude([F]>>memberchk(F, Excl), Forms0, Forms),
    (   memberchk(verify(Goal), Options) -> true ; Goal = inf_true ),
    (   memberchk(prefilter(Pre), Options) -> true ; Pre = inf_true ),
    length(Forms, NF),
    Slice is max(1.0, DS / 3),
    member(Form, Forms),
    inf_slice(Deadline, Slice, NF),
    inf_time_ok,
    inf_form(Form, G, Line),
    inf_names_param(Line, Head, PNs),
    catch(call(Pre, Line), _, fail),
    inf_verify(Goal, Line), !.

inf_true(_).

%% A sentence must name a parameter where the concept has one: a constant
%% that fits a few facts (`first_occurrence(xs, i) is 0', live, 2.10.0's
%% first run) is never the concept.
inf_names_param(_, _, []) :- !.
inf_names_param(Line, Head, PNs) :-
    atomic_list_concat(Parts, Head, Line),
    atomic_list_concat(Parts, ' ', Body),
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

inf_supported(Ps, T) :-
    memberchk(T, [int, bool, float]),
    forall(member(_-PT, Ps), memberchk(PT, [int, bool, float, string, list(int)])).

inf_env(Ps, As, Env) :-
    length(Ps, N), length(As, N),
    findall(P-V, ( nth1(I, Ps, P-T), nth1(I, As, A), catch(pls_ex_value(T, A, V), _, fail) ), Env),
    length(Env, N).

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
inf_word_(W, piece(divides)) :- memberchk(W, [divisor, divisors, divides, divisible, factor, factors, prime, perfect, gcd, lcm]).
inf_word_(W, piece(even)) :- memberchk(W, [even, odd, parity, collatz]).
inf_word_(W, piece(square)) :- memberchk(W, [square, squares, sqrt, isqrt, root]).
inf_word_(W, drive(quot(10))) :- memberchk(W, [digit, digits, decimal, reverse]).
inf_word_(W, drive(quot(2))) :- memberchk(W, [bit, bits, binary, halve, halves, log2]).
inf_word_(W, drive(minus(1))) :- memberchk(W, [fibonacci, fib, steps, times, power, factorial]).
inf_word_(W, form(iterate)) :- memberchk(W, [digit, digits, reverse, bit, bits, binary, steps, fibonacci, fib, gcd, root, collatz]).
inf_word_(W, piece(digit)) :- memberchk(W, [digit, digits, reverse, decimal]).
inf_word_(W, piece(bit)) :- memberchk(W, [bit, bits, binary]).

%% The order of the forms: the hinted ones first, then all the rest.
inf_forms(Hs, T, Forms) :-
    findall(F, member(form(F), Hs), Hinted0),
    inf_all_forms(T, All),
    include([F]>>memberchk(F, All), Hinted0, Hinted1),
    inf_dedup(Hinted1, Hinted),
    findall(F, ( member(F, All), \+ memberchk(F, Hinted) ), Rest),
    append([formula(4)|Hinted], Rest, Forms).

inf_all_forms(int, [affine, count, fold(sum), first, fold(product), fold(greatest), fold(least), formula(7), cases, iterate]).
inf_all_forms(bool, [every, some, formula(7), cases, iterate]).
inf_all_forms(float, [affine, formula(7), fold(sum), cases]).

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

inf_affine_text(X, A, B, T, Text) :-
    (   A =:= 1 -> AT = X ; format(atom(AT), '~w * ~w', [X, A]) ),
    (   B =:= 0, T == int -> Text = AT
    ;   B < 0 -> NB is -B, format(atom(Text), '~w - ~w', [AT, NB])
    ;   format(atom(Text), '~w + ~w', [AT, B])
    ).

%% The pools of the forms of v, made once for a concept: the ranges, the
%% vectors of the formulas of v over each fact's v from 0 to Cap, and the
%% formulas of the parameters alone (a fold's start, a first's default).
inf_lctx(G, LCtx) :-
    nb_getval('$inf_lctx', L0),
    (   L0 \== none
    ->  LCtx = L0
    ;   G = g(_, Ps, _, EWs, Hs, _),
        findall(E, member(E-_, EWs), Envs),
        inf_cap(EWs, Cap),
        inf_ranges(Ps, Envs, Hs, Ranges),
        inf_vctx(Envs, Cap, VEnvs, Segs),
        inf_pool(VEnvs, [v-int|Ps], [v], Hs, 5, VPool),
        inf_pool(Envs, Ps, [], Hs, 3, PPool),
        LCtx = l(Ranges, Segs, Envs, VPool, PPool, Cap),
        nb_setval('$inf_lctx', LCtx)
    ).

%% The facts' v runs from 0 to their greatest int (or length) and a few
%% more, 60 at most; a fact whose range passes it is held directly.
inf_cap(EWs, Cap) :-
    findall(M, ( member(Env-_, EWs), member(_-V, Env),
                 ( integer(V) -> ( V >= 0 -> M = V ; M is -(V + 1) ) ; is_list(V) -> length(V, M) ; string(V) -> string_length(V, M) ) ), Ms),
    ( Ms == [] -> M0 = 0 ; max_list(Ms, M0) ),
    ( M0 >= 58 -> Cap = 60 ; Cap is max(12, M0 + 2) ).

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

inf_ranges(Ps, Envs, Hs, Ranges) :-
    inf_pool(Envs, Ps, [], Hs, 3, Pool),
    findall(S-r(A, B, BV), ( member(A, [1, 0, 2]),
                             member(e(SB, int, B, BV), Pool),
                             B \= n(_),
                             S is SB + 1 ), Rs0),
    msort(Rs0, Rs1),
    findall(r(n(A), B, BV), member(_-r(A, B, BV), Rs1), Ranges).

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
    inf_fit_items(Form, A, Small, PPool, Extra),
    inf_big_items(Big, A, C, BigItems),
    inf_fit_items(Form, A, BigItems, PPool, Extra),
    inf_loop_line(Form, Head, n(A), B, C, Extra, Line).

inf_loop_kind(count, int, bool).
inf_loop_kind(first, int, bool).
inf_loop_kind(every, bool, bool).
inf_loop_kind(some, bool, bool).
inf_loop_kind(fold(_), int, int).
inf_loop_kind(fold(sum), float, float).

%% A condition must name v; a sum's or a product's term need not (the
%% product of b for v from 1 to e).
inf_loop_needs(fold(Op), _) :- memberchk(Op, [sum, product]), !.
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
    ;   ( A > B -> Part = [] ; findall(X, ( between(A, B, K), nth0(K, L, X) ), Part) ),
        Small = [it(I, Part, W)|Small1], Big = Big1
    ),
    inf_items(BVs, Ls, Envs, Ws, I1, Cap, A, Small1, Big1).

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
    (   memberchk(Op, [sum, product])
    ->  ( Op == sum -> S0 = 0 ; S0 = 1 ),
        Extra = none,
        forall(member(it(_, P, W), Its), ( inf_fold(Op, P, S0, R), inf_same(R, W) ))
    ;   (   nonvar(Extra) -> Extra = _-SVec
        ;   member(e(_, int, SX0, SVec), PPool), Extra = SX0-SVec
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
    ;   member(e(_, int, EX, EVec), PPool),
        forall(member(it(I, P, W), Its), inf_first_fits(P, A, I, EVec, W)),
        Extra = EX-EVec
    ).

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
    number(X),
    catch(( Op == sum -> S is S0 + X ; Op == product -> S is S0 * X ; Op == greatest -> S is max(S0, X) ; S is min(S0, X) ), _, fail),
    inf_fold(Op, Xs, S, R).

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
    member(NS, [1, 2]),
    member(dr(Start, Cond, Upd, Seqs), Drivers),
    inf_time_ok,
    inf_iter_states(NS, IPs, Hs, Seqs, Envs, T, Want, States),
    inf_iter_line(Head, x, Start, Cond, Upd, States, Line).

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
    append([L1, L2, L3], Leaves).

inf_piece(divides, Vars, bool, eq(rem(p(N), p(v)), n(0))) :- memberchk(v-int, Vars), member(N-int, Vars), N \== v.
inf_piece(even, Vars, bool, eq(rem(p(N), n(2)), n(0))) :- member(N-int, Vars).
inf_piece(square, Vars, int, mul(p(N), p(N))) :- member(N-int, Vars).
inf_piece(digit, Vars, int, rem(p(N), n(10))) :- member(N-int, Vars).
inf_piece(bit, Vars, int, rem(p(N), n(2))) :- member(N-int, Vars).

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
    member(e(_, T, A, _), LA), memberchk(T, [int, float]),
    member(e(_, T, B, _), LB),
    A \== B.

inf_unary(int, A, int, abs(A)) :- A \= n(_), A \= abs(_).
inf_unary(bool, A, bool, not(A)) :- A \= not(_).
inf_unary(int, A, float, float(A)) :- A \= n(_).
inf_unary(string, A, int, len(A)).
inf_unary(list(int), A, int, len(A)).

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
inf_binary(list(int), int, A, B, int, get(A, B)) :- A = p(_).
inf_binary(string, int, A, B, int, code(A, B)) :- A = p(_).

inf_sym_ok(Op, A, B) :- ( memberchk(Op, [add, mul, eq, ne]) -> A @=< B ; true ).

%% ---- the evaluator --------------------------------------------------------------------
%%
%% inf_eval(+Formula, +Env, -R): R is v(Value) or e(Kind), the IR's
%% meaning (coding/ir/program.pl): an int of 64 bits, quot toward zero,
%% rem with the sign of its left side, / a float.

inf_eval(n(K), _, v(K)) :- !.
inf_eval(b(B), _, v(B)) :- !.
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

inf_bin(Op, A, B, R) :-
    (   memberchk(Op, [eq, ne, lt, le, gt, ge])
    ->  inf_cmp(Op, A, B, R)
    ;   number(A), number(B)
    ->  inf_arith(Op, A, B, R)
    ;   R = e(type)
    ).

inf_cmp(Op, A, B, R) :-
    (   number(A), number(B)
    ->  ( inf_cmp_num(Op, A, B) -> R = v(true) ; R = v(false) )
    ;   memberchk(Op, [eq, ne]), atom(A), atom(B)
    ->  ( ( Op == eq ) =:= ( A == B ) -> R = v(true) ; R = v(false) )
    ;   R = e(type)
    ).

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
inf_leaf(p(_)).
inf_leaf(abs(_)).
inf_leaf(float(_)).
inf_leaf(len(_)).
inf_leaf(get(_, _)).
inf_leaf(code(_, _)).
inf_leaf(ite(_, _, _)).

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

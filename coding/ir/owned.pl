%% coding/ir/owned.pl -- where a program may change a list in place.
%%
%%     program_owned(+Program, -Owned)
%%     owned_plain(+Term, -Plain)
%%
%% A list of the IR is a value (coding/ir/program.pl): set, insert and
%% remove make a new list. A loop that sets an element at each turn
%% therefore copies the whole list at each turn, and a sieve over n
%% numbers takes n * n steps. This pass finds each set, insert and remove
%% whose list no other variable can see, and makes it a change in place,
%% which keeps the IR's meaning: no part of the program can see the list
%% as it was.
%%
%% program_owned/2 answers owned(Name, Functions, Consumed) for a checked
%% program(Name, Functions): the same functions, in which
%%
%%     set_in(var(V), I, X)       is set(var(V), I, X), done in V's list
%%     insert_in(var(V), I, X)    is insert(var(V), I, X), done in V's list
%%     remove_in(var(V), I)       is remove(var(V), I), done in V's list
%%     copy(E)                    is a new list with the elements of E
%%     lend(var(V))               is V's list, given as it is: V's list
%%                                and the list given are each copied at
%%                                their first change (since 2.24.8)
%%
%% stand where the pass found them sound, and Consumed is a list of
%% F-Ks: function F changes in place the lists it is given for its
%% parameters Ks (from 1). A call of F inside the program gives each such
%% parameter a list no other variable can see (a copy(E) where it had
%% none, or since 2.24.8 lend(var(V)) where V owns its list and is read
%% after: the copy is made at the first change of either, so a call
%% that changes nothing on its path copies nothing; the reference and
%% the C and Cocolog writers do so, the Python writer copies at the
%% lend); a call from outside the program must do the same, and a writer
%% writes F as a function that copies those parameters and calls the
%% function that changes them.
%%
%% THE RULE. A variable OWNS its list where no other variable, and no
%% element of another list, can reach that list. A list a construct makes
%% (list, set, insert, remove, copy, concat of two lists, and a call of a
%% function whose value is always a list it owns) is owned by the
%% variable it is assigned to. A list of one element joined to the end of
%% a list V owns (`xs + [x]', binary(concat, var(V), list(T, [X]))) is
%% insert_in(var(V), len(V), X), and joined to its start insert_in(var(V),
%% 0, X), under the rule of an insert (since 2.24.6). Owning ends where the list is put where it
%% can be reached again: a variable assigned var(V) while V is still read
%% later, an element of a list (list, the value of set or insert),
%% sublist (a view of the list in C), or an argument of a call whose
%% value may hold a list. An assignment W = var(V) where V is not read
%% again moves the list to W. set(var(V), I, X), insert and remove are
%% done in place where V owns its list, V is not read after the statement
%% (or the statement assigns V), and V does not stand anywhere else in
%% the statement but in I and X, where no list of V can be kept. An if
%% keeps what both its branches own (a branch that returns or raises
%% does not count), and a while what is owned at its start and after its
%% body, found by turns until it does not change.
%%
%% A FUNCTION CONSUMES a list parameter whose list its body changes in
%% place, or gives to a parameter another function consumes; a function
%% RETURNS OWNED lists where every value it returns is a list it owns.
%% Both are found by turns, from the guess that every list parameter is
%% consumed and every list a function returns is owned, until no guess
%% changes: a parameter the body does not change is no longer consumed,
%% a function that returns a list it does not own no longer returns owned
%% lists. Each turn asks only what the turn before allowed, so the
%% answer is sound whatever it ends on.
%%
%% owned_plain/2 makes set_in, insert_in, remove_in, copy and lend the
%% constructs they stand for again, at any depth: what the checker and
%% the writers' types ask of them.

program_owned(program(Name, Defs), owned(Name, Defs2, Consumed)) :-
    (   catch(pgo_program(Defs, Defs1, Consumed1), _, fail)
    ->  Defs2 = Defs1, Consumed = Consumed1
    ;   Defs2 = Defs, Consumed = []
    ).

pgo_program(Defs, Defs2, Consumed) :-
    findall(F-Ks,
            ( member(function(F, Ps, _, _), Defs),
              findall(K, ( nth1(K, Ps, param(_, PT)), pgo_list_type(PT) ), Ks) ),
            C0),
    findall(F, ( member(function(F, _, T, _), Defs), pgo_list_type(T) ), R0),
    pgo_fix(Defs, C0, R0, Defs2, C),
    findall(F-Ks, ( member(F-Ks, C), Ks \== [] ), Consumed).

%% The turns: each function walked under the guesses C (consumed
%% parameters) and R (functions that return owned lists), and each guess
%% kept only where the walk bears it out.
pgo_fix(Defs, C0, R0, Defs2, C) :-
    pgo_sigs(Defs, Sigs),
    maplist(pgo_function(Sigs, C0, R0), Defs, Results),
    findall(F-Ks,
            ( member(r(F, _, Mutated, _), Results),
              memberchk(F-Ks0, C0),
              findall(K, ( member(K, Ks0), memberchk(K, Mutated) ), Ks) ),
            C1),
    findall(F, ( member(F, R0), memberchk(r(F, _, _, yes), Results) ), R1),
    (   C1 == C0, R1 == R0
    ->  findall(D, member(r(_, D, _, _), Results), Defs2),
        C = C0
    ;   pgo_fix(Defs, C1, R1, Defs2, C)
    ).

pgo_sigs(Defs, Sigs) :-
    findall(F-sig(PTs, T),
            ( member(function(F, Ps, T, _), Defs), findall(PT, member(param(_, PT), Ps), PTs) ),
            Sigs).

pgo_list_type(T) :- nonvar(T), T = list(_).

%% A type that holds a list, at any depth.
pgo_holds_list(T) :- nonvar(T), T = list(_).

%% ---- one function -----------------------------------------------------------------

%% The walk's context: ctx(Sigs, Consumed, ReturnsOwned).
%% Its state: st(Owned, Mutated, ReturnsOK), Owned a list of V-Origins
%% sorted by V, Origins a sorted list of parameter numbers and `fresh';
%% Mutated the sorted parameter numbers whose list was changed or given
%% away; ReturnsOK yes or no.
pgo_function(Sigs, C, R, function(F, Ps, T, Body), r(F, function(F, Ps, T, Body2), Mutated, ROK)) :-
    memberchk(F-Ks, C),
    findall(P-[K], ( nth1(K, Ps, param(P, _)), memberchk(K, Ks) ), O0),
    msort(O0, O),
    pgo_live_stmts(Body, [], ABody, _),
    Ctx = ctx(Sigs, C, R),
    pgo_stmts(ABody, Ctx, st(O, [], yes), Body2, st(_, Mutated, ROK0)),
    (   pgo_list_type(T) -> ROK = ROK0 ; ROK = no ).

%% ---- liveness ---------------------------------------------------------------------

%% pgo_live_stmts(+Stmts, +LiveOut, -Annotated, -LiveIn): each statement
%% as a(Stmt, LiveOut, Parts), LiveOut the variables read after it,
%% Parts if(Then, Else, AfterCond), while(Body, AfterCond) or none.
pgo_live_stmts([], Out, [], Out).
pgo_live_stmts([S|Ss], Out, [A|As], In) :-
    pgo_live_stmts(Ss, Out, As, Mid),
    pgo_live_stmt(S, Mid, A, In).

pgo_live_stmt(assign(V, E), Out, a(assign(V, E), Out, none), In) :- !,
    pgo_reads(E, R),
    ord_subtract(Out, [V], O1),
    ord_union(O1, R, In).
pgo_live_stmt(if(C, Th, El), Out, a(if(C, Th, El), Out, if(ATh, AEl, After)), In) :- !,
    pgo_live_stmts(Th, Out, ATh, InT),
    pgo_live_stmts(El, Out, AEl, InE),
    ord_union(InT, InE, After),
    pgo_reads(C, R),
    ord_union(After, R, In).
pgo_live_stmt(while(C, B), Out, a(while(C, B), Out, while(AB, After)), In) :- !,
    pgo_reads(C, R),
    ord_union(Out, R, L0),
    pgo_live_loop(B, Out, R, L0, AB, InB, In),
    ord_union(InB, Out, After).
pgo_live_stmt(return(E), _, a(return(E), [], none), In) :- !,
    pgo_reads(E, In).
pgo_live_stmt(do(E), Out, a(do(E), Out, none), In) :- !,
    pgo_reads(E, R),
    ord_union(Out, R, In).
pgo_live_stmt(S, _, a(S, [], none), []).

pgo_live_loop(B, Out, R, L, AB, InB, In) :-
    pgo_live_stmts(B, L, AB0, InB0),
    ord_union(Out, R, L1a),
    ord_union(L1a, InB0, L1),
    (   L1 == L
    ->  AB = AB0, InB = InB0, In = L
    ;   pgo_live_loop(B, Out, R, L1, AB, InB, In)
    ).

pgo_reads(T, Names) :-
    findall(V, pgo_read(T, V), Vs),
    sort(Vs, Names).

pgo_read(T, _) :- var(T), !, fail.
pgo_read(var(V), V) :- !, atom(V).
pgo_read(T, V) :-
    compound(T),
    T =.. [_|Args],
    member(A, Args),
    pgo_read(A, V).

%% ---- the forward walk ---------------------------------------------------------------

pgo_stmts([], _, St, [], St).
pgo_stmts([A|As], Ctx, St0, [S|Ss], St) :-
    (   pgo_take_window(A, As, St0, R)
    ->  A = a(S, _, none),
        St0 = st(O0, M0, R0),
        pgo_owned_put(R, [taken], O0, O1),
        St1 = st(O1, M0, R0)
    ;   pgo_stmt(A, Ctx, St0, S, St1a),
        pgo_deep_drop(A, Ctx, St1a, St1)
    ),
    pgo_stmts(As, Ctx, St1, Ss, St).

%% ---- an element taken out of a list of lists (since 2.24.7) ------------------------
%%
%% A list G owns is DEEP where each of its elements is a list no other
%% variable or element can reach: `deep' among G's origins. A list of
%% lists made of lists made in the statement (or moved there) is deep,
%% and an empty one; a set, an insert or a remove done in place of a deep
%% list keeps it deep where the element put is made or moved; a statement
%% whose value may keep an element of G ends it.
%%
%% A TAKE: `R = get(G, I)' of a deep G, followed in the same block by
%% statements that assign or do and read and assign neither G nor I's
%% variables, and then by `G = set(G, I, X)', X reading no G. R owns the
%% element from the take on (origins [taken]): G[I] is not read until it
%% is written over, so a change of R in place is seen by nobody. So
%% `row = grid[i]; row2 = set(row, j, v); grid = set(grid, i, row2)'
%% changes the row in place too.
pgo_take_window(a(assign(R, get(var(G), I)), _, none), As, st(O, _, _), R) :-
    R \== G,
    memberchk(G-Os, O),
    memberchk(deep, Os),
    pgo_reads(I, IVs),
    \+ memberchk(G, IVs),
    pgo_take_rest(As, G, I, IVs).

pgo_take_rest([a(assign(W, E), _, none)|As], G, I, IVs) :-
    (   W == G
    ->  E = set(var(U), I2, X), U == G, I2 == I,
        pgo_reads(X, XVs), \+ memberchk(G, XVs)
    ;   \+ memberchk(W, IVs),
        pgo_reads(E, EVs), \+ memberchk(G, EVs),
        pgo_take_rest(As, G, I, IVs)
    ).
pgo_take_rest([a(do(E), _, none)|As], G, I, IVs) :-
    pgo_reads(E, EVs), \+ memberchk(G, EVs),
    pgo_take_rest(As, G, I, IVs).

%% After a statement: a deep list one of whose elements the statement's
%% value may keep is deep no longer (a statement that assigns G itself
%% has its deep decided by pgo_assigned/7).
pgo_deep_drop(a(assign(W, E), _, none), Ctx, st(O0, M, R), st(O, M, R)) :- !,
    findall(V-Os,
            ( member(V-Os0, O0),
              (   memberchk(deep, Os0), V \== W, pgo_keeps_element(E, V, Ctx)
              ->  ord_subtract(Os0, [deep], Os)
              ;   Os = Os0
              ) ),
            O).
pgo_deep_drop(_, _, St, St).

%% E's value may hold an element of V's list: V's list itself, an element
%% got out of it, or a value made of one.
pgo_keeps_element(E, _, _) :- var(E), !, fail.
pgo_keeps_element(E, V, Ctx) :- pgo_retains(E, V, Ctx), !.
pgo_keeps_element(get(var(U), _), V, _) :- U == V, !.
pgo_keeps_element(get(L, _), V, Ctx) :- !,
    \+ ( nonvar(L), L = get(var(U), _), U == V ),
    pgo_keeps_element(L, V, Ctx).
pgo_keeps_element(list(_, Items), V, Ctx) :- !,
    member(It, Items), pgo_keeps_element(It, V, Ctx), !.
pgo_keeps_element(call(G, As), V, Ctx) :- !,
    Ctx = ctx(Sigs, _, _),
    memberchk(G-sig(_, RT), Sigs),
    pgo_holds_list(RT),
    member(A, As), pgo_keeps_element(A, V, Ctx), !.
pgo_keeps_element(E, V, Ctx) :-
    compound(E),
    functor(E, F, _),
    memberchk(F, [set, insert, remove, set_in, insert_in, remove_in, sublist, copy, lend, binary]),
    \+ ( E = binary(Op, _, _), Op \== concat ),
    E =.. [_|As],
    member(A, As), pgo_keeps_element(A, V, Ctx), !.

%% The origins of W's new list with `deep' where it is deep.
pgo_deep_origins(E2, Out, Ctx, OBefore, Os0, Os) :-
    ord_subtract(Os0, [deep], Os1),
    (   pgo_deep_made(E2, Out, Ctx, OBefore)
    ->  ord_union(Os1, [deep], Os)
    ;   Os = Os1
    ).

pgo_deep_made(list(T, Items), Out, Ctx, O) :- !,
    nonvar(T), T = list(_),
    pgo_occurrences(list(T, Items), Occ),
    forall(member(It, Items), pgo_unshared(It, Out, Ctx, O, Occ)).
pgo_deep_made(set_in(var(V), _, X), Out, Ctx, O) :- !,
    pgo_deep_var(V, O),
    pgo_occurrences(X, Occ),
    pgo_unshared(X, Out, Ctx, O, Occ).
pgo_deep_made(insert_in(var(V), _, X), Out, Ctx, O) :- !,
    pgo_deep_var(V, O),
    pgo_occurrences(X, Occ),
    pgo_unshared(X, Out, Ctx, O, Occ).
pgo_deep_made(remove_in(var(V), _), _, _, O) :-
    pgo_deep_var(V, O).

pgo_deep_var(V, O) :-
    memberchk(V-Os, O), memberchk(deep, Os).

%% A value put in a list that no variable or element can reach after
%% the statement: made there, or an owned list moved there.
pgo_unshared(X, _, Ctx, _, _) :-
    pgo_made(X, Ctx), !.
pgo_unshared(var(U), Out, _, O, Occ) :-
    memberchk(U-_, O),
    \+ ord_memberchk(U, Out),
    memberchk(U-1, Occ).

pgo_stmt(a(assign(W, E), Out, none), Ctx, St0, assign(W, E2), St) :- !,
    pgo_expr_top(E, W, Out, Ctx, St0, E2, St1),
    pgo_assigned(W, E2, Out, Ctx, St0, St1, St).
pgo_stmt(a(if(C, _, _), _, if(ATh, AEl, After)), Ctx, St0, if(C2, Th2, El2), St) :- !,
    pgo_expr_top(C, none, After, Ctx, St0, C2, St2),
    pgo_stmts(ATh, Ctx, St2, Th2, StT),
    pgo_stmts(AEl, Ctx, St2, El2, StE),
    pgo_join(Th2, El2, StT, StE, St).
pgo_stmt(a(while(C, _), _, while(AB, After)), Ctx, St0, while(C2, B2), St) :- !,
    St0 = st(O0, M0, R0),
    pgo_loop(C, AB, After, Ctx, O0, M0, R0, C2, B2, St).
pgo_stmt(a(return(E), _, none), Ctx, St0, return(E2), St) :- !,
    pgo_expr_top(E, none, [], Ctx, St0, E2, st(O1, M1, R1)),
    (   pgo_owned_value(E2, Ctx, st(O1, M1, R1)) -> R = R1 ; R = no ),
    St = st(O1, M1, R).
pgo_stmt(a(do(E), Out, none), Ctx, St0, do(E2), St) :- !,
    pgo_expr_top(E, none, Out, Ctx, St0, E2, St).
pgo_stmt(a(S, _, none), _, St, S, St).

%% After W = E2: the variables E2's list may keep lose their list, and W
%% owns its new list where E2 makes one W alone can reach. A variable
%% whose old list is dead after the statement moves it to W.
pgo_assigned(W, E2, Out, Ctx, st(OBefore, _, _), St1, St) :-
    (   E2 = var(V), V == W
    ->  St = St1
    ;   E2 = var(V), memberchk(V-Origins, OBefore), \+ ord_memberchk(V, Out)
    ->  St1 = st(O1, M, R),
        pgo_owned_del(V, O1, O2),
        pgo_owned_put(W, Origins, O2, O3),
        St = st(O3, M, R)
    ;   pgo_fresh_origins(E2, Ctx, OBefore, Origins0)
    ->  pgo_deep_origins(E2, Out, Ctx, OBefore, Origins0, Origins),
        pgo_drop_retained(E2, Ctx, St1, st(O2, M, R)),
        pgo_owned_put(W, Origins, O2, O3),
        St = st(O3, M, R)
    ;   pgo_drop_retained(E2, Ctx, St1, st(O2, M, R)),
        pgo_owned_del(W, O2, O3),
        St = st(O3, M, R)
    ).

%% The origins of a list E2 makes that the variable it is assigned to
%% alone can reach: a list changed in place keeps its own.
pgo_fresh_origins(set_in(var(V), _, _), _, O, Origins) :- !,
    memberchk(V-Origins, O).
pgo_fresh_origins(insert_in(var(V), _, _), _, O, Origins) :- !,
    memberchk(V-Origins, O).
pgo_fresh_origins(remove_in(var(V), _), _, O, Origins) :- !,
    memberchk(V-Origins, O).
pgo_fresh_origins(E, Ctx, _, [fresh]) :-
    pgo_fresh(E, Ctx).

pgo_fresh(list(_, _), _).
pgo_fresh(set(_, _, _), _).
pgo_fresh(insert(_, _, _), _).
pgo_fresh(remove(_, _), _).
pgo_fresh(copy(_), _).
pgo_fresh(binary(concat, _, _), _).
pgo_fresh(call(G, _), ctx(_, _, R)) :- memberchk(G, R).

%% A value a return gives that the function owns.
pgo_owned_value(var(V), _, st(O, _, _)) :- !,
    memberchk(V-_, O).
pgo_owned_value(E, Ctx, _) :-
    pgo_fresh(E, Ctx), !.
pgo_owned_value(set_in(_, _, _), _, _).
pgo_owned_value(insert_in(_, _, _), _, _).
pgo_owned_value(remove_in(_, _), _, _).

%% Every owned variable E2's value may keep loses its list.
pgo_drop_retained(E2, Ctx, st(O0, M, R), st(O, M, R)) :-
    findall(V-Os, ( member(V-Os, O0), \+ pgo_retains(E2, V, Ctx) ), O).

pgo_owned_put(V, Origins, O0, O) :-
    pgo_owned_del(V, O0, O1),
    msort([V-Origins|O1], O).

pgo_owned_del(V, O0, O) :-
    findall(U-Os, ( member(U-Os, O0), U \== V ), O).

%% An if: what both branches own, a branch that ends left out.
pgo_join(Th, El, StT, StE, St) :-
    (   pgo_ends(Th), pgo_ends(El)
    ->  StT = st(O, MT, RT), StE = st(_, ME, RE), pgo_merge_rest(MT, RT, O, ME, RE, St)
    ;   pgo_ends(Th) -> StE = st(O, ME, RE), StT = st(_, MT, RT), pgo_merge_rest(MT, RT, O, ME, RE, St)
    ;   pgo_ends(El) -> StT = st(O, MT, RT), StE = st(_, ME, RE), pgo_merge_rest(MT, RT, O, ME, RE, St)
    ;   StT = st(OT, MT, RT), StE = st(OE, ME, RE),
        pgo_meet(OT, OE, O),
        pgo_merge_rest(MT, RT, O, ME, RE, St)
    ).

pgo_merge_rest(MT, RT, O, ME, RE, st(O, M, R)) :-
    ord_union(MT, ME, M),
    (   RT == yes, RE == yes -> R = yes ; R = no ).

%% Owned in both, the origins of both.
pgo_meet(OA, OB, O) :-
    findall(V-Os,
            ( member(V-OsA, OA), memberchk(V-OsB, OB), ord_union(OsA, OsB, Os0),
              (   memberchk(deep, OsA), memberchk(deep, OsB) -> Os = Os0 ; ord_subtract(Os0, [deep], Os) ) ),
            O).

pgo_ends(Stmts) :-
    last(Stmts, S),
    pgo_ends1(S).

pgo_ends1(return(_)).
pgo_ends1(return).
pgo_ends1(raise(_)).
pgo_ends1(if(_, Th, El)) :- pgo_ends(Th), pgo_ends(El).

%% A while: the owned set at its head is what is owned before it and
%% after its body, found by turns from what is owned before it. The
%% walk of the last turn is the loop's.
pgo_loop(C, AB, After, Ctx, OH, M0, R0, C2, B2, St) :-
    pgo_expr_top(C, none, After, Ctx, st(OH, M0, R0), C2a, StC),
    pgo_stmts(AB, Ctx, StC, B2a, st(OB, MB, RB)),
    (   pgo_ends(B2a) -> OH1 = OH ; pgo_meet(OH, OB, OH1) ),
    (   OH1 == OH
    ->  C2 = C2a, B2 = B2a,
        StC = st(OC, _, _),
        St = st(OC, MB, RB)
    ;   pgo_loop(C, AB, After, Ctx, OH1, M0, R0, C2, B2, St)
    ).

%% ---- expressions --------------------------------------------------------------------

%% pgo_expr_top(+E, +W, +Out, +Ctx, +St0, -E2, -St): E rewritten in a
%% statement that assigns W (none if it assigns nothing), Out the
%% variables read after the statement. A variable's old list is dead
%% where it is not in Out or the statement assigns it.
pgo_expr_top(E, W, Out, Ctx, St0, E2, St) :-
    pgo_occurrences(E, Occ),
    X = x(W, Out, Occ),
    pgo_expr(E, X, Ctx, St0, E2, St).

pgo_occurrences(E, Occ) :-
    findall(V, pgo_read(E, V), Vs),
    msort(Vs, Sorted),
    pgo_counts(Sorted, Occ).

pgo_counts([], []).
pgo_counts([V|Vs], [V-N|Cs]) :-
    pgo_count_same(V, Vs, 1, N, Rest),
    pgo_counts(Rest, Cs).

pgo_count_same(V, [U|Us], N0, N, Rest) :-
    U == V, !,
    N1 is N0 + 1,
    pgo_count_same(V, Us, N1, N, Rest).
pgo_count_same(_, Rest, N, N, Rest).

%% V's old list is not read after the statement.
pgo_dead(V, x(W, Out, _)) :-
    (   V == W -> true ; \+ ord_memberchk(V, Out) ).

pgo_once(V, x(_, _, Occ)) :-
    memberchk(V-1, Occ).

pgo_expr(E, _, _, St, E, St) :- var(E), !.
pgo_expr(set(var(V), I, Y), X, Ctx, St0, E2, St) :- !,
    pgo_expr(I, X, Ctx, St0, I2, St1),
    pgo_expr(Y, X, Ctx, St1, Y2, St2),
    (   pgo_in_place(V, set(var(V), I, Y), [I2, Y2], X, Ctx, St2)
    ->  E2 = set_in(var(V), I2, Y2), pgo_mutate(V, St2, St)
    ;   E2 = set(var(V), I2, Y2), St = St2
    ).
pgo_expr(insert(var(V), I, Y), X, Ctx, St0, E2, St) :- !,
    pgo_expr(I, X, Ctx, St0, I2, St1),
    pgo_expr(Y, X, Ctx, St1, Y2, St2),
    (   pgo_in_place(V, insert(var(V), I, Y), [I2, Y2], X, Ctx, St2)
    ->  E2 = insert_in(var(V), I2, Y2), pgo_mutate(V, St2, St)
    ;   E2 = insert(var(V), I2, Y2), St = St2
    ).
pgo_expr(remove(var(V), I), X, Ctx, St0, E2, St) :- !,
    pgo_expr(I, X, Ctx, St0, I2, St1),
    (   pgo_in_place(V, remove(var(V), I), [I2], X, Ctx, St1)
    ->  E2 = remove_in(var(V), I2), pgo_mutate(V, St1, St)
    ;   E2 = remove(var(V), I2), St = St1
    ).
%% A list of one element joined to the end or the start of V's list
%% (since 2.24.6): an insert at len(V) or at 0, done in place where V owns
%% its list, as an insert is.
pgo_expr(binary(concat, var(V), list(T, [Y])), X, Ctx, St0, E2, St) :- !,
    pgo_expr(Y, X, Ctx, St0, Y2, St1),
    (   pgo_in_place(V, binary(concat, var(V), list(T, [Y])), [Y2], X, Ctx, St1)
    ->  E2 = insert_in(var(V), unary(len, var(V)), Y2), pgo_mutate(V, St1, St)
    ;   E2 = binary(concat, var(V), list(T, [Y2])), St = St1
    ).
pgo_expr(binary(concat, list(T, [Y]), var(V)), X, Ctx, St0, E2, St) :- !,
    pgo_expr(Y, X, Ctx, St0, Y2, St1),
    (   pgo_in_place(V, binary(concat, list(T, [Y]), var(V)), [Y2], X, Ctx, St1)
    ->  E2 = insert_in(var(V), int(0), Y2), pgo_mutate(V, St1, St)
    ;   E2 = binary(concat, list(T, [Y2]), var(V)), St = St1
    ).
pgo_expr(call(G, As), X, Ctx, St0, call(G, As2), St) :-
    is_list(As), !,
    Ctx = ctx(_, C, _),
    (   memberchk(G-Ks, C) -> true ; Ks = [] ),
    pgo_args(As, 1, Ks, G, X, Ctx, St0, As2, St).
pgo_expr(E, X, Ctx, St0, E2, St) :-
    compound(E), !,
    E =.. [F|Args],
    pgo_exprs(Args, X, Ctx, St0, Args2, St),
    E2 =.. [F|Args2].
pgo_expr(E, _, _, St, E, St).

pgo_exprs([], _, _, St, [], St).
pgo_exprs([A|As], X, Ctx, St0, [B|Bs], St) :-
    pgo_expr(A, X, Ctx, St0, B, St1),
    pgo_exprs(As, X, Ctx, St1, Bs, St).

%% A change in place of V's list: V owns it, its old list is dead after
%% the statement, V stands nowhere in the statement but in this
%% construct, and no operand keeps a list of V.
pgo_in_place(V, Orig, Ops2, X, Ctx, st(O, _, _)) :-
    memberchk(V-_, O),
    pgo_dead(V, X),
    X = x(_, _, Occ),
    memberchk(V-N, Occ),
    pgo_occurrences(Orig, OccIn),
    memberchk(V-N, OccIn),
    \+ ( member(Op, Ops2), pgo_retains(Op, V, Ctx) ).

%% V's list changed or given away: its origins are mutated, and V no
%% longer owns it (the statement's variable takes it, if any).
pgo_mutate(V, st(O, M0, R), st(O, M, R)) :-
    memberchk(V-Origins, O),
    findall(K, ( member(K, Origins), integer(K) ), Ks),
    msort(Ks, KsS),
    ord_union(M0, KsS, M).

%% The arguments of a call of G: a list given to a parameter G consumes
%% is moved where it is owned, dead after the statement and named once,
%% made where the argument makes a list, lent where a variable owns it
%% and it is read after (since 2.24.8), and copied otherwise.
pgo_args([], _, _, _, _, _, St, [], St).
pgo_args([A|As], K, Ks, G, X, Ctx, St0, [B|Bs], St) :-
    pgo_expr(A, X, Ctx, St0, A2, St1),
    (   memberchk(K, Ks)
    ->  (   A2 = var(V), St1 = st(O, _, _), memberchk(V-_, O),
            pgo_dead(V, X), pgo_once(V, X)
        ->  B = A2, pgo_mutate(V, St1, St2a), pgo_st_del(V, St2a, St2)
        ;   pgo_made(A2, Ctx)
        ->  B = A2, St2 = St1
        ;   A2 = var(V), St1 = st(O, _, _), memberchk(V-_, O)
        ->  B = lend(A2), St2 = St1
        ;   B = copy(A2), St2 = St1
        )
    ;   B = A2, St2 = St1
    ),
    K1 is K + 1,
    pgo_args(As, K1, Ks, G, X, Ctx, St2, Bs, St).

pgo_st_del(V, st(O0, M, R), st(O, M, R)) :-
    pgo_owned_del(V, O0, O).

%% An argument that makes a list no variable can reach.
pgo_made(E, Ctx) :- pgo_fresh(E, Ctx), !.
pgo_made(set_in(_, _, _), _).
pgo_made(insert_in(_, _, _), _).
pgo_made(remove_in(_, _), _).

%% pgo_retains(+E, +V, +Ctx): E's value may hold V's list, itself or as
%% an element at any depth. A variable owns its list, so no other
%% variable's value holds it; a call's value holds a list of its
%% arguments only where its type holds a list.
pgo_retains(E, _, _) :- var(E), !, fail.
pgo_retains(var(U), V, _) :- !, U == V.
pgo_retains(list(_, Items), V, Ctx) :- !,
    member(I, Items), pgo_retains(I, V, Ctx), !.
pgo_retains(get(L, _), V, Ctx) :- !,
    pgo_not_var(L), pgo_retains(L, V, Ctx).
pgo_retains(set(L, _, Y), V, Ctx) :- !,
    (   pgo_retains(Y, V, Ctx) -> true ; pgo_not_var(L), pgo_retains(L, V, Ctx) ).
pgo_retains(insert(L, _, Y), V, Ctx) :- !,
    (   pgo_retains(Y, V, Ctx) -> true ; pgo_not_var(L), pgo_retains(L, V, Ctx) ).
pgo_retains(remove(L, _), V, Ctx) :- !,
    pgo_not_var(L), pgo_retains(L, V, Ctx).
pgo_retains(set_in(var(U), _, Y), V, Ctx) :- !,
    (   U == V -> true ; pgo_retains(Y, V, Ctx) ).
pgo_retains(insert_in(var(U), _, Y), V, Ctx) :- !,
    (   U == V -> true ; pgo_retains(Y, V, Ctx) ).
pgo_retains(remove_in(var(U), _), V, _) :- !,
    U == V.
pgo_retains(sublist(L, _, _), V, Ctx) :- !,
    pgo_retains(L, V, Ctx).
pgo_retains(copy(L), V, Ctx) :- !,
    pgo_not_var(L), pgo_retains(L, V, Ctx).
pgo_retains(lend(_), _, _) :- !, fail.
pgo_retains(binary(concat, A, B), V, Ctx) :- !,
    (   pgo_not_var(A), pgo_retains(A, V, Ctx) -> true ; pgo_not_var(B), pgo_retains(B, V, Ctx) ).
pgo_retains(call(G, As), V, Ctx) :- !,
    Ctx = ctx(Sigs, _, _),
    memberchk(G-sig(_, RT), Sigs),
    pgo_holds_list(RT),
    member(A, As), pgo_retains(A, V, Ctx), !.
pgo_retains(_, _, _) :- fail.

pgo_not_var(L) :- \+ ( nonvar(L), L = var(_) ).

%% ---- back to the plain constructs -----------------------------------------------------

owned_plain(T, T) :- var(T), !.
owned_plain(set_in(L, I, X), set(L2, I2, X2)) :- !,
    owned_plain(L, L2), owned_plain(I, I2), owned_plain(X, X2).
owned_plain(insert_in(L, I, X), insert(L2, I2, X2)) :- !,
    owned_plain(L, L2), owned_plain(I, I2), owned_plain(X, X2).
owned_plain(remove_in(L, I), remove(L2, I2)) :- !,
    owned_plain(L, L2), owned_plain(I, I2).
owned_plain(copy(E), E2) :- !,
    owned_plain(E, E2).
owned_plain(lend(E), E2) :- !,
    owned_plain(E, E2).
owned_plain(T, T2) :-
    compound(T), !,
    T =.. [F|As],
    maplist(owned_plain, As, As2),
    T2 =.. [F|As2].
owned_plain(T, T).

%% coding/repo/pipeline.pl -- HOW A TRANSLATOR HAS A PROGRAM, FOUND BY RUNNING IT (2.102.0).
%%
%% A translator written in Prolog takes a program through forms: its
%% characters, a list of words, a tree, another tree. This file finds the
%% predicates that are given a whole program as a list of words, and the
%% form of a word, with no word of the translator's documents: a program
%% whose names are marks goes through it, and each clause, as it is entered,
%% looks whether an argument of its head holds all the marks in their order.
%% It is loaded into the translator's own process (mend_marks.sh):
%%
%%   pl_on                   from here each clause read looks
%%   pl_marks(+Marks)        the names; the library is loaded by now
%%   pl_watching(+PIs)       [Name/Arity-Arg, ...]: each call of these is
%%                           noted with the global variables of the moment
%%   pl_names(+Names)        atoms to follow: each predicate that is given one of them by itself is noted, with the
%%                           place of its last such call among all
%%   pl_note(+File)          what was seen, a term a line:
%%       seen(N, Name/Arity, Arg, File, Line, Words)
%%       call(Name/Arity, own|other, [Key-Value, ...])
%%       named(N, Name/Arity, Arg)
%%
%% ... and mend.pl reads the notes:
%%   pipeline_rep(+List, +Words, -Rep)   the words' form, by laying the
%%                           compiler's list beside the program's own words

:- dynamic(pl_seen/6).
:- dynamic(pl_call/3).
:- dynamic(pl_watched/2).
:- dynamic(pl_named/3).

pl_on :- nb_setval('$pl_on', yes), nb_setval('$pl_n', 0).
pl_marks(Ms) :- nb_setval('$pl_ms', Ms).
pl_watching(Ws) :- forall(member(PI-I, Ws), assertz(pl_watched(PI, I))).
pl_names(Ns) :- ( Ns == [] -> true ; nb_setval('$pl_names', Ns), nb_setval('$pl_k', 0) ).

term_expansion(T0, T) :- nb_current('$pl_on', yes), nonvar(T0), pl_wrap(T0, T).
pl_wrap((H :- B), (H :- pl_look(H, F, L), B)) :- callable(H), H \= term_expansion(_, _), compound(H), functor(H, N, A), A =< 9, \+ sub_atom(N, 0, _, _, pl_), ( source_location(F, L) -> true ; F = none, L = 0 ).

%% each argument of each predicate until it is seen to hold the marks; the watched ones at each call
pl_look(H, _, _) :- nb_current('$pl_names', Ns), functor(H, N, A), between(1, A, I), arg(I, H, X), atom(X), memberchk(X, Ns),
    nb_getval('$pl_k', K0), K is K0 + 1, nb_setval('$pl_k', K), retractall(pl_named(_, N/A, I)), assertz(pl_named(K, N/A, I)), fail.
pl_look(H, F, L) :- nb_current('$pl_ms', Ms), !, functor(H, N, A),
    ( between(1, A, I), arg(I, H, X), nonvar(X), X = [Y|_], compound(Y), ( pl_watched(N/A, I) -> pl_watch(N/A, X, Ms), fail ; \+ pl_seen(_, N/A, I, _, _, _), pl_holds(X, Ms), pl_add(N/A, I, F, L, X), fail ) ; true ).
pl_look(_, _, _).
pl_holds([X|Xs], Ms) :- X \= [_|_], is_list(Xs), length(Xs, Len), Len >= 8, Len =< 600, pl_marked([X|Xs], Ms).
pl_marked(Xs, Ms) :- findall(V, ( member(X, Xs), compound(X), X =.. [_|Vs], member(V, Vs), atom(V) ), As), pl_in_order(Ms, As).
pl_in_order([], _).
pl_in_order([M|Ms], As) :- append(_, [M|R], As), !, pl_in_order(Ms, R).
pl_add(PI, I, F, L, X) :- nb_getval('$pl_n', N0), N is N0 + 1, nb_setval('$pl_n', N), assertz(pl_seen(N, PI, I, F, L, X)).
%% ... a few calls of each are enough
pl_watch(PI, X, Ms) :- is_list(X), length(X, Len), ( Len =< 600, pl_marked(X, Ms) -> W = own ; W = other ), findall(x, pl_call(PI, W, _), Xs), length(Xs, NC), NC < 12, findall(K-V, ( nb_current(K, V), ground(V), ( V == [] ; atom(V) ) ), Gs), assertz(pl_call(PI, W, Gs)).

pl_note(File) :- nb_setval('$pl_ms', []), ( nb_current('$pl_names', _) -> nb_setval('$pl_names', []) ; true ), !,
    findall(A, ( pl_seen(N, PI, I, F, L, X), format(atom(A), '~q.~n', [seen(N, PI, I, F, L, X)]) ; pl_call(PI, W, Gs), format(atom(A), '~q.~n', [call(PI, W, Gs)]) ; pl_named(N, PI, I), format(atom(A), '~q.~n', [named(N, PI, I)]) ), As), atomic_list_concat(As, T), atom_codes(T, Cs), write_file_from_codes(File, Cs).

%% ---- the form of the words ------------------------------------------------------------------

%% Rep = tok(F, Size, W, K, L, Kinds, Joins) (same_write.pl): Ts the compiler's list, Ws the program's words, each
%% w(Kind, Word, Line), in the same order
pipeline_rep(Ts, Ws, tok(F, Size, W, K, L, Kinds, Joins)) :-
    Ts = [T1|_], functor(T1, F, Size), \+ ( member(T, Ts), \+ functor(T, F, Size) ),
    between(1, Size, W), pl_lay(Ts, Ws, W, Ps, Joins0), !, sort(Joins0, Joins),
    ( between(1, Size, K), K =\= W, findall(Kd-V, ( member(p(Kd, _, T2), Ps), arg(K, T2, V) ), KVs), pl_function(KVs), sort(KVs, Kinds0), length(Kinds0, NK), NK > 1 -> Kinds = Kinds0 ; K = 0, Kinds = [] ),
    ( between(1, Size, L), L =\= W, L =\= K, \+ ( member(p(_, Ln, T3), Ps), arg(L, T3, V3), V3 \== Ln ) -> true ; L = 0 ).
%% each kind of word has one value there
pl_function(KVs) :- \+ ( member(K-V, KVs), member(K-V1, KVs), V1 \== V ).
%% word by word; a number is itself in the compiler's list; a mark that is two words of the compiler's is a join
pl_lay([], [], _, [], []).
pl_lay([T|Ts], [w(Kd, X, Ln)|Ws], W, Ps, Js) :- memberchk(Kd, [literal, number]), !, ( arg(W, T, N), integer(N), atom_number(X, N) -> Ps = [p(number, Ln, T)|Ps1] ; Ps = Ps1 ), pl_lay(Ts, Ws, W, Ps1, Js).
pl_lay([T|Ts], [w(K, X, Ln)|Ws], W, [p(K, Ln, T)|Ps], Js) :- arg(W, T, X), !, pl_lay(Ts, Ws, W, Ps, Js).
pl_lay([T1, T2|Ts], [w(mark, X, _)|Ws], W, Ps, [X-Y|Js]) :- arg(W, T1, Y), arg(W, T2, Y1), Y == Y1, atom(Y), atom_concat(Y, Y, X), pl_lay(Ts, Ws, W, Ps, Js).

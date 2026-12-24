%% cocolog -- library(andpar): independent and-parallelism, Ciao's `A & B'.
%%
%%     :- use_module(library(andpar)).
%%
%%     fib(N, F) :- N > 15, !, N1 is N - 1, N2 is N - 2,
%%                  fib(N1, F1) & fib(N2, F2), F is F1 + F2.
%%
%% THE SURFACE
%%
%%   &(:A, :B)       A & B, the answers of (A, B), side by side where it can
%%
%% `A & B' (op 950 xfy: tighter than the comma, so `a, b & c, d' is
%% `a, (b & c), d') is the conjunction (A, B) with its two sides run at
%% once where nothing one does can be seen by the other.
%%
%% THE CHECK IS MADE AT RUN TIME: when the call is reached, A and B must
%% share no unbound variable (Ciao's strict independence). They then run in
%% parallel; otherwise the call is plain (A, B). `p(X) & q(X)' is parallel
%% where X is bound by then and sequential where it is not.
%%
%% HOW IT RUNS. Inside a green world (async_run/1,2) B is started as a
%% green task (go/2) and A runs in place, in the caller, its choice points
%% kept; B's answer is awaited at A's first. OUTSIDE A WORLD there is no
%% scheduler, so the call starts a world of its own for the first answer of
%% each side, about 0.2 ms: wrap a program that calls `&' often in ONE
%% async_run/1. A nested `&' finds the world it is in.
%%
%% THE ANSWERS ARE (A, B)'s, IN ITS ORDER: for each answer of A every
%% answer of B. A task brings back B's FIRST answer and whether another may
%% follow; on backtracking the rest are found by running B again in place,
%% past the answer already given (A too, outside a world). So an endless B
%% is as lazy as it is in (A, B), and a goal with one answer runs once.
%%
%% A FAILING B CUTS THE CONJUNCTION. No answer of A can help an
%% independent B, so once B has failed A is not asked for another, where
%% (A, B) would try them all. It is seen when A has its first answer: a
%% running A is not interrupted.
%%
%% THE ERROR IS (A, B)'s: A's ball if A raises, B's only once A has an
%% answer; a B that raises beside an A that fails is a failure.
%%
%% WHAT `&' ASKS OF ITS GOALS. The check sees variables and nothing else.
%% Goals that meet through the knowledge base, a global or a file are not
%% independent, and an effect may be made in either order, made though A
%% fails, or made again on backtracking. Write those with the comma.
%%
%% WHAT IS RUN AS PLAIN (A, B) THOUGH INDEPENDENT: a goal that holds a
%% string or a cyclic term (a goal crosses to its task as text, where a
%% string comes back a list of codes), and any call in a world whose 1024
%% tasks are spent -- a world never gives one back. An answer or a ball
%% that holds either is found again, its goal run in place.
%%
%% THE LIMITS. Each `&' is a task and two terms written and read, some
%% tens of microseconds, and 0.2 s for two sides that hold a list of
%% 100 000 integers each: stop at a grain, as fib/2 does above. A b_setval/2 of the caller's is not seen by a task. Inside a
%% world of the program's own a B whose A failed or raised is not stopped
%% but runs on to its end or the world's.
%%
%% tutorials/library/62-andpar.pl is the lesson, test/andpar.pl the case.
:- set_prolog_flag(generate_debug_info, false).

:- op(950, xfy, &).

:- meta_predicate &(0, 0).

A & B :-
    (   '$and_independent'(A, B),
        '$and_carried'(B)
    ->  (   '$and_in_world'
        ->  '$and_task'(A, B)
        ;   '$and_carried'(A)
        ->  '$and_world'(A, B)
        ;   call(A), call(B)
        )
    ;   call(A), call(B)
    ).

%% no unbound variable of A is one of B's: together they have as many
%% variables as apart
'$and_independent'(A, B) :-
    term_variables(A, As),
    term_variables(B, Bs),
    term_variables(As-Bs, Both),
    length(As, NA),
    length(Bs, NB),
    length(Both, N),
    N =:= NA + NB.

%% future_ready/1 of no task fails inside a world and raises outside one
'$and_in_world' :-
    catch(\+ future_ready(-1), error(cocolog_error(_), _), fail).

%% ---- inside a world: B a task, A in place ----------------------------------

'$and_task'(A, B) :-
    (   '$and_go'(B, F)
    ->  '$and_join'(A, B, F)
    ;   call(A), call(B)
    ).

%% fails where the world has no task left, or B is too deep to write
'$and_go'(B, F) :-
    catch(go('$and_first'(B, _), F), error(E, _), '$and_no_task'(E)).

'$and_no_task'(cocolog_error(_)) :- !, fail.
'$and_no_task'(resource_error(c_stack)) :- !, fail.
'$and_no_task'(E) :- throw(error(E, _)).

%% the cut takes A's choice points: B has failed. A task that has ended
%% keeps its status, so each answer of A awaits it again
'$and_join'(A, B, F) :-
    ( call(A) *-> true ; catch('$and_await'(F, _, _), _, true), fail ),
    (   '$and_await'(F, B1, More)
    ->  '$and_answers'(More, B, B1)
    ;   !, fail
    ).

'$and_await'(F, B1, More) :-
    catch(await(F, '$and_first'(B1, More)),
          error(resource_error(c_stack), _),
          More = again).

%% ---- outside one: a world for the two first answers ------------------------

'$and_world'(A, B) :-
    catch(async_run('$and_both'(A, B, _, _), '$and_both'(A1, B1, MoreA, MoreB)),
          error(resource_error(c_stack), _),
          ( MoreA = again, MoreB = again )),
    '$and_answers'(MoreA, A, A1),
    '$and_answers'(MoreB, B, B1).

'$and_both'(A, B, MoreA, MoreB) :-
    go('$and_first'(B, _), F),
    ( '$and_first'(A, MoreA) -> true ; catch(await(F, _), _, true), fail ),
    (   MoreA == raised
    ->  MoreB = again
    ;   await(F, '$and_first'(B, MoreB))
    ).

%% ---- a goal's answers ------------------------------------------------------

%% the first answer of G, and what to do for the others: `no' more, or
%% `yes', there may be. An answer that does not cross as it is is undone
%% and is `again', a ball that does not is `raised': G is then run in place.
%% (Left bound, a cyclic answer crossed as its factors, no '$and_first'/2, and
%% its await read as a B that failed.)
'$and_first'(G, More) :-
    Seen = seen(yes),
    catch('$and_first'(G, Seen, More0), Ball, '$and_raised'(Ball, More0)),
    !,
    More = More0.

'$and_first'(G, Seen, More) :-
    (   call_cleanup(G, Det = yes),
        ( Det == yes -> Next = no ; Next = yes ),
        ( '$and_carried'(G) -> true ; nb_setarg(1, Seen, no) )
    ->  arg(1, Seen, yes),
        More = Next
    ).
'$and_first'(_, seen(no), again).

'$and_raised'(Ball, _) :- '$and_carried'(Ball), !, throw(Ball).
'$and_raised'(_, raised).

'$and_answers'(no, G, G).
'$and_answers'(again, G, _) :- call(G).
'$and_answers'(raised, G, _) :- call(G).
'$and_answers'(yes, G, G1) :- ( G = G1 ; '$and_rest'(G) ).

%% G's answers past its first
'$and_rest'(G) :-
    Seen = seen(0),
    call(G),
    arg(1, Seen, N),
    (   N > 0
    ->  true
    ;   nb_setarg(1, Seen, 1),
        fail
    ).

%% ---- what crosses as text and comes back itself ----------------------------

'$and_carried'(T) :-
    acyclic_term(T),
    '$and_no_string'(T).

'$and_no_string'(T) :- var(T), !.
'$and_no_string'([H|T]) :- !, '$and_no_string'(H), '$and_no_string'(T).
'$and_no_string'(T) :- compound(T), !,
    compound_name_arity(T, _, N),
    '$and_no_string_args'(N, T).
'$and_no_string'(T) :- \+ string(T).

'$and_no_string_args'(0, _) :- !.
'$and_no_string_args'(N, T) :-
    arg(N, T, A),
    '$and_no_string'(A),
    N1 is N - 1,
    '$and_no_string_args'(N1, T).

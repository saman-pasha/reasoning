:- use_module(library(andpar)).
% A fails, is cut or raises while B has no end: what the conjunction does and when it comes back
:- dynamic(tick/1).
loop :- loop.
nat(0).
nat(N) :- nat(M), N is M + 1.
spin(0) :- !.
spin(N) :- N1 is N - 1, spin(N1).

c(a_fails_b_loops, ( fail & loop )).
c(a_fails_b_findall, ( fail & findall(X, nat(X), _) )).
c(a_fails_b_forall, ( fail & forall(repeat, true) )).
c(a_fails_b_not, ( fail & \+ ( nat(X), X < 0 ) )).
c(a_fails_b_sleep, ( fail & sleep(5) )).
c(a_fails_b_long_findall, ( fail & findall(X, between(1, 5000000, X), _) )).
c(a_throws_b_loops, catch(throw(oops) & loop, oops, true)).
c(a_throws_b_findall, catch(throw(oops) & findall(X, nat(X), _), oops, true)).
c(a_throws_b_sleep, catch(throw(oops) & sleep(5), oops, true)).
c(once_b_endless, once(true & nat(_))).
c(once_b_slow_second, once(true & ( true ; loop ))).
c(once_b_slow_second_findall, once(true & ( true ; findall(X, nat(X), _) ))).

main :- current_prolog_flag(argv, [_, Where, Name|_]), c(Name, G),
    get_time(T0),
    ( Where == in -> run_in(G, R) ; run(G, R) ),
    get_time(T1), T is (T1 - T0) * 1000,
    format("~w ~w: ~w, back after ~0f ms~n", [Where, Name, R, T]).
run(G, R) :- ( catch(G, E, true) -> ( nonvar(E) -> R = error(E) ; R = yes ) ; R = no ).
run_in(G, R) :- async_run(run(G, _), run(_, R)).

:- use_module(library(andpar)).
tm(L, G) :- get_time(T0), ( catch(G, E, true) -> ( var(E) -> R = yes ; R = threw(E) ) ; R = no ), get_time(T1), D is round((T1 - T0) * 10) / 10, format("~w: ~w after ~w s~n", [L, R, D]).
loop :- loop.
main :- current_prolog_flag(argv, [_, W|_]), t(W).
t(s1) :- tm('fail & sleep(4)', ( fail & sleep(4) )).
t(s2) :- tm('throw & sleep(4)', ( throw(z) & sleep(4) )).
t(l1) :- tm('fail & loop', ( fail & loop )).
t(l2) :- tm('throw & loop', ( throw(z) & loop )).
t(f1c) :- tm('fail , findall that never ends', ( fail, findall(x, ( repeat, fail ), _) )).
t(f1) :- tm('fail & findall that never ends', ( fail & findall(x, ( repeat, fail ), _) )).
t(f2) :- tm('throw & forall that never ends', ( throw(z) & forall(repeat, true) )).
t(f3) :- tm('fail & \\+ that never ends', ( fail & \+ ( repeat, fail ) )).
t(f4) :- tm('fail & with_output_to that never ends', ( fail & with_output_to(atom(_), ( repeat, fail )) )).
t(n1) :- tm('fail & a long numlist', ( fail & ( between(1, 60, _), numlist(1, 1000000, _), fail ) )).
t(q1) :- tm('member of 3 checks, fail & count to 3e7 in findall', ( fail & findall(x, ( between(1, 30000000, X), X < 0 ), _) )).

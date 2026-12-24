:- use_module(library(andpar)).
% two goals of the same work, each with three answers; every answer taken
spin(0) :- !.
spin(N) :- N1 is N - 1, spin(N1).
a(X) :- spin(8000000), member(X, [1, 2, 3]).
b(Y) :- spin(8000000), member(Y, [u, v, w]).
all(L) :- findall(X-Y, ( a(X) & b(Y) ), L).
first(X-Y) :- a(X) & b(Y), !.
last(X-Y) :- a(X) & b(Y), X == 1, Y == w, !.
t(Name, G) :- get_time(T0), catch(( G -> R0 = yes ; R0 = no ), E, R0 = E), get_time(T1), T is (T1 - T0) * 1000,
    format("~w: ~q ~0f ms~n", [Name, R0, T]), flush_output.
main :- t(in(first), async_run(first(_))), t(in(last_of_b), async_run(last(_))), t(in(all), async_run(all(_))),
        t(out(first), first(_)), t(out(last_of_b), last(_)), t(out(all), all(_)).

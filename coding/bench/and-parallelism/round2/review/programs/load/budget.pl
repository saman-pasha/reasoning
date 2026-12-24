:- use_module(library(andpar)).
% what is left of a world's 1024 tasks and 64 channels after K conjunctions
amps(0) :- !.
amps(K) :- ( X = 1 & Y = 2 ), 3 is X + Y, K1 is K - 1, amps(K1).
chans(N, N1) :- ( catch(channel(_), error(_, _), fail) -> N0 is N + 1, chans(N0, N1) ; N1 = N ).
tasks(N, N1, E) :- catch(( go(true, _), E0 = none ), error(E0, _), true), ( E0 == none -> N0 is N + 1, tasks(N0, N1, E) ; N1 = N, E = E0 ).
left(K, C, T, E) :- amps(K), chans(0, C), tasks(0, T, E).
% a program that starts 500 tasks after 600 conjunctions
prog(N) :- amps(600), findall(I, between(1, 500, I), Is), starts(Is, Ids), length(Ids, N), await_all(Ids).
starts([], []).
starts([I|Is], [F|Fs]) :- go(I = I, F), starts(Is, Fs).
main :- forall(member(K, [0, 10, 500, 1000, 1500]),
          ( async_run(left(K, _, _, _), left(_, C, T, E)), format("after ~w: ~w channels, ~w tasks left, then ~q~n", [K, C, T, E]) )),
        catch(( async_run(prog(_), prog(N)) -> true ; N = failed ), E2, N = E2), format("600 conjunctions, then 500 tasks: ~q~n", [N]).

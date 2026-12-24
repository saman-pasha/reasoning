:- use_module(library(andpar)).
% a given-up B that receives: it takes a message meant for the program
once_more(R) :- channel(C), ( ( fail & channel_recv(C, _) ) ; true ), go(channel_send(C, m1), _), channel_recv(C, R).
main :- findall(R, ( between(1, 60, _), catch(( async_run(once_more(_), once_more(R0)) -> R = R0 ; R = failed ), error(resource_error(R), _), true) ), Rs),
    msort(Rs, S), clumped_(S, L), format("~q~n", [L]).
clumped_([], []).
clumped_([X|Xs], [X-N|T]) :- run_(Xs, X, 1, N, R), clumped_(R, T).
run_([Y|Ys], X, N0, N, R) :- Y == X, !, N1 is N0 + 1, run_(Ys, X, N1, N, R).
run_(R, _, N, N, R).

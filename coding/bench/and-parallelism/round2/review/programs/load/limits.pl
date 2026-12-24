:- use_module(library(andpar)).
% a goal bounded by inferences, one side of its conjunction without end
loop :- loop.
c(inf_a, call_with_inference_limit(( loop & true ), 100000, R), R).
c(inf_b, call_with_inference_limit(( true & loop ), 100000, R), R).
c(lim_a, ( call_limited(( loop & true ), 100000, S) -> R = S ; R = failed ), R).
c(lim_b, ( call_limited(( true & loop ), 100000, S) -> R = S ; R = failed ), R).
c(met_b, ( call_metered(( true & loop ), 100000, U, S) -> R = S/U ; R = failed ), R).
c(inf_b_long, call_with_inference_limit(( true & spin(3000000) ), 100000, R), R).
c(met_count, ( call_metered(( spin(1000) & spin(2000) ), 1000000, U, S) -> R = S/U ; R = failed ), R).
spin(0) :- !.
spin(N) :- N1 is N - 1, spin(N1).
main :- current_prolog_flag(argv, [_, Where, Name|_]), c(Name, G, R), get_time(T0),
   ( Where == in -> ( catch(async_run(run(G, R, _), run(_, _, V)), E, V = E) -> true ; V = failed ) ; ( catch(G, E, R = E) -> V = R ; V = failed ) ),
   get_time(T1), T is round((T1 - T0) * 1000), format("~w ~w: ~q ~w ms~n", [Where, Name, V, T]).
run(G, R, R) :- call(G).

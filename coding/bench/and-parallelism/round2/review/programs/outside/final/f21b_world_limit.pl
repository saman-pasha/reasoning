%% inside a world: B never ends, under an inference limit
:- use_module(library(andpar)).
spin(0) :- !.
spin(N) :- N1 is N - 1, spin(N1).
main :- async_run(t(_), t(R)), write(R), nl.
t(R) :- call_with_inference_limit(( true & spin(5000000) ), 100000, R).

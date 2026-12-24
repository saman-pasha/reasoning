%% inside a world: B never ends, under an inference limit
:- use_module(library(andpar)).
loop :- loop.
main :- async_run(t(_), t(R)), write(R), nl.
t(R) :- call_with_inference_limit(( true & loop ), 100000, R).

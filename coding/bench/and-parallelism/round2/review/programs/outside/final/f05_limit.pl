%% a side that never ends, under an inference limit
:- use_module(library(andpar)).
loop :- loop.
main :- call_with_inference_limit(( loop & true ), 100000, R), write(R), nl.

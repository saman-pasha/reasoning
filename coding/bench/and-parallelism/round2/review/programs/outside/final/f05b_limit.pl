%% 10 million inferences under a limit of 100000, and 500 levels under one of 100
:- use_module(library(andpar)).
spin(0) :- !.
spin(N) :- N1 is N - 1, spin(N1).
deep(0) :- !.
deep(N) :- N1 is N - 1, deep(N1), true.
main :- call_with_inference_limit(( spin(5000000) & true ), 100000, R1), write(R1), nl,
        call_with_depth_limit(( true & deep(500) ), 100, R2), write(R2), nl.

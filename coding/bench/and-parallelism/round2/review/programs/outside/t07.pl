:- use_module(library(andpar)).
loop :- loop.
main :- current_prolog_flag(argv, [_, W|_]), t(W, R), writeq(W-R), nl.
t(ica, R) :- call_with_inference_limit(( loop, true ), 100000, R).
t(iaa, R) :- call_with_inference_limit(( loop & true ), 100000, R).
t(iab, R) :- call_with_inference_limit(( true & loop ), 100000, R).
t(dab, R) :- call_with_depth_limit(( inf(0) & true ), 1000, R).
t(dca, R) :- call_with_depth_limit(( inf(0), true ), 1000, R).
t(la, R) :- call_limited(( loop & true ), 100000, R).
t(ma, R-U) :- call_metered(( loop & true ), 100000, R, U).
t(wiab, R) :- async_run(call_with_inference_limit(( true & loop ), 100000, _), call_with_inference_limit(_, _, R)).
t(wiaa, R) :- async_run(call_with_inference_limit(( loop & true ), 100000, _), call_with_inference_limit(_, _, R)).
inf(N) :- N1 is N + 1, inf(N1), true.

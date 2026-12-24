:- use_module(library(andpar)).
p(1). p(2).
spin(0) :- !.
spin(N) :- N1 is N - 1, spin(N1).
deep(0) :- !.
deep(N) :- N1 is N - 1, deep(N1), true.

r(L, G, R) :- get_time(T0), catch(( G -> true ; R = failed ), E, R = threw(E)), get_time(T1), D is T1 - T0,
    ( D > 0.5 -> S = slow(D) ; S = quick ), format("~w: ~q ~w~n", [L, R, S]).

main :-
    r('ilimit ,  spin(1000) lim 100000', call_with_inference_limit(( spin(1000), true ), 100000, R1), R1),
    r('ilimit &  spin(1000) lim 100000', call_with_inference_limit(( spin(1000) & true ), 100000, R2), R2),
    r('ilimit ,  spin(5000000) A lim 100000', call_with_inference_limit(( spin(5000000), true ), 100000, R3), R3),
    r('ilimit &  spin(5000000) A lim 100000', call_with_inference_limit(( spin(5000000) & true ), 100000, R4), R4),
    r('ilimit ,  spin(5000000) B lim 100000', call_with_inference_limit(( true, spin(5000000) ), 100000, R5), R5),
    r('ilimit &  spin(5000000) B lim 100000', call_with_inference_limit(( true & spin(5000000) ), 100000, R6), R6),
    r('dlimit ,  deep(50) lim 1000', call_with_depth_limit(( deep(50), true ), 1000, R7), R7),
    r('dlimit &  deep(50) lim 1000', call_with_depth_limit(( deep(50) & true ), 1000, R8), R8),
    r('dlimit ,  deep(500) lim 100', call_with_depth_limit(( deep(500), true ), 100, R9), R9),
    r('dlimit &  deep(500) lim 100', call_with_depth_limit(( deep(500) & true ), 100, R10), R10),
    r('dlimit ,  deep(500) B lim 100', call_with_depth_limit(( true, deep(500) ), 100, R11), R11),
    r('dlimit &  deep(500) B lim 100', call_with_depth_limit(( true & deep(500) ), 100, R12), R12),
    r('call_limited ,  spin(5000000) lim 100000', ( call_limited(( spin(5000000), true ), 100000, X1) , R13 = X1 ), R13),
    r('call_limited &  spin(5000000) lim 100000', ( call_limited(( spin(5000000) & true ), 100000, X2) , R14 = X2 ), R14),
    r('call_metered ,  spin(5000000) lim 100000', ( call_metered(( spin(5000000), true ), 100000, X3, U3) , R15 = X3-U3 ), R15),
    r('call_metered &  spin(5000000) lim 100000', ( call_metered(( spin(5000000) & true ), 100000, X4, U4) , R16 = X4-U4 ), R16).

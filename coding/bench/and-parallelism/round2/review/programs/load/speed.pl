:- use_module(library(andpar)).
% the speed-up of two and of four equal goals
spin(0) :- !.
spin(N) :- N1 is N - 1, spin(N1).
g :- spin(20000000).
one :- g.
two_c :- g, g.
two_a :- g & g.
four_c :- g, g, g, g.
four_a :- g & g & g & g.
ms(G, T) :- get_time(T0), call(G), get_time(T1), T is (T1 - T0) * 1000.
in(G) :- async_run(G).
main :- ms(one, T1), ms(in(one), T1w), ms(two_c, C2), ms(in(two_c), C2w), ms(two_a, A2), ms(in(two_a), A2w), ms(four_c, C4), ms(four_a, A4), ms(in(four_a), A4w),
    format("one ~0f (in ~0f) | two: comma ~0f (in ~0f), & out ~0f, & in ~0f | four: comma ~0f, & out ~0f, & in ~0f ms~n", [T1, T1w, C2, C2w, A2, A2w, C4, A4, A4w]).

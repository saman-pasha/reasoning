:- use_module(library(andpar)).
main :- set_random(seed(42)),
    ( X is random(1000), true ), write(comma(X)), write(' '),
    set_random(seed(42)),
    ( Y is random(1000) & true ), write(and_a(Y)), write(' '),
    set_random(seed(42)),
    ( true & Z is random(1000) ), write(and_b(Z)), write(' '),
    set_random(seed(42)),
    ( ( U is random(1000), V is random(1000) ) & true ), write(two(U, V)), write(' '),
    ( set_random(seed(7)) & true ), Q is random(1000), write(seeded_in_a(Q)), nl.

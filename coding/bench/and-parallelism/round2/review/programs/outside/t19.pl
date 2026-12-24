%% a term that shares its parts: small in memory, big written out
:- use_module(library(andpar)).
dag(0, x) :- !.
dag(N, f(T, T)) :- N1 is N - 1, dag(N1, T).
top(f(_, _)).
main :- current_prolog_flag(argv, [_, NA, How|_]), atom_number(NA, N), dag(N, T),
    get_time(T0),
    ( How == comma -> ( top(T), Y = 1 ) ; How == a -> ( top(T) & Y = 1 ) ; How == b -> ( Y = 1 & top(T) ) ),
    get_time(T1), D is round((T1 - T0) * 1000), write(done(N, Y, ms(D))), nl.

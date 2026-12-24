%% each side captures its own output
:- use_module(library(andpar)).
rep(0, _) :- !.
rep(N, C) :- write(C), M is N - 1, rep(M, C).
cap(N, C, A) :- with_output_to(atom(A), rep(N, C)).
fmt(N, C, A) :- format(atom(A), '~@', [rep(N, C)]).
fm(N, C, A) :- numlist(1, N, L), findall(C, member(_, L), Cs), format(atom(A), '~w', [Cs]).
good(N, C, A) :- atom_length(A, N), atom_chars(A, Cs), \+ ( member(X, Cs), X \== C ).
loop(0, _, B, B) :- !.
loop(K, G, B0, B) :- N = 300, ( call(G, N, a, X) & call(G, N, b, Y) ), ( good(N, a, X), good(N, b, Y) -> B1 = B0 ; B1 is B0 + 1 ), K1 is K - 1, loop(K1, G, B1, B).
main :- async_run(loop(100, cap, 0, _), loop(_, _, _, B1)), async_run(loop(100, fmt, 0, _), loop(_, _, _, B2)),
    write(user_error, wrong_of_100(with_output_to(B1), format_at(B2))), nl(user_error).

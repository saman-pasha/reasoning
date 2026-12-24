%% the base alone: a green task and its caller each capture their own output
rep(0, _) :- !.
rep(N, C) :- write(C), M is N - 1, rep(M, C).
cap(N, C, A) :- with_output_to(atom(A), rep(N, C)).
good(N, C, A) :- atom_length(A, N), atom_chars(A, Cs), \+ ( member(X, Cs), X \== C ).
loop(0, B, B) :- !.
loop(K, B0, B) :- N = 300, go(cap(N, b, _), F), cap(N, a, X), await(F, cap(_, _, Y)), ( good(N, a, X), good(N, b, Y) -> B1 = B0 ; B1 is B0 + 1 ), K1 is K - 1, loop(K1, B1, B).
main :- async_run(loop(100, 0, _), loop(_, _, B1)), write(user_error, wrong_of_100(B1)), nl(user_error).

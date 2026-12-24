%% two independent files read side by side
:- use_module(library(andpar)).
:- use_module(library(stream)).
dir('<scratch>/blind/w/inside/').
file(N, F) :- dir(D), atom_concat(D, N, F).
line(S, L) :- read_line_to_string(S, L).
term(S, T) :- repeat, read(S, T), ( T == end_of_file -> !, fail ; true ).
main :- async_run(go1), async_run(go2).
go1 :- file('fa.txt', FA), file('fb.txt', FB), open(FA, read, A), open(FB, read, B),
    ( line(A, L1) & line(B, L2) ), print(L1/L2), nl,
    ( line(A, L3) & line(B, L4) ), print(L3/L4), nl,
    close(A), close(B).
go2 :- file('words.txt', FA), open(FA, read, A), open(FA, read, B),
    findall(X-Y, ( once(term(A, X)) & term(B, Y) ), L), print(L), nl, close(A), close(B).

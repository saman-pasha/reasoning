%% count the terms of two files side by side; open/3 is loaded at its first call
:- use_module(library(andpar)).
count(F, N) :- open(F, read, S), terms(S, 0, N), close(S).
terms(S, N0, N) :- read(S, T), ( T == end_of_file -> N = N0 ; N1 is N0 + 1, terms(S, N1, N) ).
main :- F = '<scratch>/blind/w/verify1/outside/facts3.txt', ( count(F, N1) & count(F, N2) ), write(N1-N2), nl.

%% B writes a file and closes it in its cleanup; the caller takes B's first answer and reads the file
:- use_module(library(andpar)).
:- use_module(library(stream)).
file('<scratch>/blind/w/verify1/inside/k2.out').
report(X) :- file(F), setup_call_cleanup(open(F, write, S), ( write(S, 'hello. '), member(X, [1, 2]) ), close(S)).
back(T) :- file(F), open(F, read, S), read(S, T), close(S).
main :- async_run(go).
go :-
    once(( Y = 0 & report(X) )), back(T), print(once(Y, X, T)), nl,
    ( ( Y2 = 0 & report(X2) ) -> back(T2), print(ite(Y2, X2, T2)), nl ; true ),
    \+ \+ ( ( true & report(_) ) ), back(T3), print(notnot(T3)), nl.

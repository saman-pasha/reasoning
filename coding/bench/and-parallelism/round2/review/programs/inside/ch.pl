%% B takes one message from a channel and answers it as a string
:- use_module(library(andpar)).
main :- async_run(go).
go :- channel(2, C), channel_send(C, hi),
    ( X = 1 & ( channel_recv(C, M), format(string(S), "got ~w", [M]) ) ),
    print(X-M-S), nl.

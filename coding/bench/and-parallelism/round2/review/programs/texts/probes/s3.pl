%% the notes' row "a string ... sent down a channel comes back as a code list", over each kind of channel
:- use_module(library(thread)).
k(X, K) :- ( string(X) -> K = string ; K = X ).
g(K) :- atom_string(abc, S), channel(1, C), channel_send(C, S), channel_recv(C, X), k(X, K).
main :-
    atom_string(abc, S), channel_new(C), channel_send(C, S), channel_recv(C, X), k(X, K), print(library_thread_channel(K)), nl,
    async_run(g(_), g(K2)), print(library_async_channel(K2)), nl.

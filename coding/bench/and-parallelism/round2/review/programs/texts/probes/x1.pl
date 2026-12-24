%% a program that relies on what COMPAT.md and SKILL.md say: a string sent down a channel comes back a code list. No library(andpar)
work(N) :- atom_string(hello, S), channel(C), go(channel_send(C, S), _), channel_recv(C, Cs), length(Cs, N).
main :- catch(( async_run(work(_), work(N)) -> print(length(N)) ; print(failed) ), error(E, _), print(raised(E))), nl.

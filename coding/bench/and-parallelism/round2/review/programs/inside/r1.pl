%% how often the goals of a chain run, when every answer is asked for
:- use_module(library(andpar)).
:- dynamic(ran/2).
%% one answer, and a choice point behind it
g(I) :- assertz(ran(I, x)), ( true ; fail ).
chain(I, N) :- I =:= N, !, g(I).
chain(I, N) :- J is I + 1, ( g(I) & chain(J, N) ).
count(N) :- retractall(ran(_, _)), async_run(all(N, _), all(_, A)),
    findall(I-C, ( between(1, N, I), findall(x, ran(I, _), L), length(L, C) ), Cs),
    write(chain(N)), write(' answers '), write(A), write(' runs of each goal '), print(Cs), nl, flush_output.
all(N, A) :- findall(x, chain(1, N), L), length(L, A).
main :- forall(member(N, [2, 4, 6, 8, 10, 12]), count(N)).

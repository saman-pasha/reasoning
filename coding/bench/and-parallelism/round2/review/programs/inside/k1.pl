%% B's own cleanup: B is cut after its first answer, as once/1 cuts (A, B)
:- use_module(library(andpar)).
:- dynamic(l/1).
note(X) :- assertz(l(X)).
b(X) :- setup_call_cleanup(note(open), member(X, [1,2,3]), note(close)).
job(X) :- once(( true & b(X) )).
main :-
    async_run(job(_), job(X)),
    findall(L, l(L), Ls), print(X-Ls), nl,
    %% and with the caller waiting a little, in the same world, before the end
    retractall(l(_)),
    async_run((job(_), findall(L, l(L), L1), print(seen_right_after(L1)), nl, busy(300000), findall(L, l(L), L2), print(seen_later(L2)), nl)),
    findall(L, l(L), L3), print(after_the_world(L3)), nl.
busy(0) :- !.
busy(N) :- M is N - 1, busy(M).

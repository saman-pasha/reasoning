%% the caller's b_setval/2 value, a flag set at run time and a setarg/3 term, read by each answer of B
:- use_module(library(andpar)).
seen(V) :- ( nb_current(v, V0) -> V = V0 ; V = none ).
dq(V) :- current_prolog_flag(double_quotes, V).
main :- async_run(go).
go :-
    b_setval(v, 10),
    findall(X-V, ( true & ( member(X, [1,2,3]), seen(V) ) ), L), print(L), nl,
    findall(X-V, ( ( member(X, [1,2,3]), seen(V) ) & true ), L2), print(L2), nl,
    set_prolog_flag(double_quotes, atom),
    findall(X-V, ( true & ( member(X, [1,2,3]), dq(V) ) ), L3), print(L3), nl,
    set_prolog_flag(double_quotes, codes).

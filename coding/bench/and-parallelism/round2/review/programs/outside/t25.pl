:- use_module(library(andpar)).
tm(L, T, G) :- catch(findall(T, G, R), E, R = threw(E)), format("~w: ~q~n", [L, R]).
main :- current_prolog_flag(argv, [_, W|_]), t(W).
t(uc) :- tm('use_module , then call', X, ( ( use_module('<scratch>/blind/w/outside/ld/extra.pl'), true ), ex(X) )).
t(ua) :- tm('use_module & then call', X, ( ( use_module('<scratch>/blind/w/outside/ld/extra.pl') & true ), ex(X) )).
t(ub) :- tm('use_module in B then call', X, ( ( true & use_module('<scratch>/blind/w/outside/ld/extra.pl') ), ex(X) )).
t(cc) :- tm('consult , then call', X, ( ( consult('<scratch>/blind/w/outside/ld/facts.pl'), true ), fa(X) )).
t(ca) :- tm('consult & then call', X, ( ( consult('<scratch>/blind/w/outside/ld/facts.pl') & true ), fa(X) )).
t(lc) :- tm('library , ', X, ( ( use_module(library(json)), true ), atom_codes(A, X), A = ok )).
t(la) :- tm('first call of open/3 in A', x, ( open('<scratch>/blind/w/outside/ld/facts.pl', read, S) & true, read(S, T), T = fa(1), close(S) )).
t(lac) :- tm('first call of open/3 in A by the comma', x, ( open('<scratch>/blind/w/outside/ld/facts.pl', read, S), read(S, T), T = fa(1), close(S) )).
t(lb) :- tm('first call of open/3 in B', x, ( true & open('<scratch>/blind/w/outside/ld/facts.pl', read, S), read(S, T), T = fa(1), close(S) )).
t(ps) :- tm('first call of predsort/3', L, ( predsort([O, A, B]>>compare(O, A, B), [c, a, b, a], L) & true )).
t(psc) :- tm('first call of predsort/3 by the comma', L, ( predsort([O, A, B]>>compare(O, A, B), [c, a, b, a], L), true )).
t(th) :- tm('first call of with_mutex/2 in A', x, ( with_mutex(m, true) & true )).
t(ran) :- tm('first call of random_member/2 in both', x, ( random_member(X, [a]) & random_member(Y, [b]), X-Y == a-b )).
t(ranc) :- tm('first call of random_member/2, comma', x, ( random_member(X, [a]), random_member(Y, [b]), X-Y == a-b )).

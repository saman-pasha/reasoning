:- set_prolog_flag(double_quotes, string).
% what a "..." of a program under this flag, and a string object, are on the other side
k(X, K) :- ( string(X) -> K = string(X) ; atom(X) -> K = atom(X) ; is_list(X) -> K = list(X) ; K = other(X) ).
id(X, X).
kinds(T, [K1, K2, K3, K4]) :- go(id(T, _), F), await(F, id(_, V1)), k(V1, K1), channel(C), go(channel_send(C, T), _), channel_recv(C, V2), k(V2, K2),
   go(throw(T), F3), catch(await(F3), V3, true), k(V3, K3), go(intask(T, _), F4), await(F4, intask(_, K4)).
intask(T, K) :- k(T, K).
own(T, K) :- term_to_atom(T, '"ab"'), k(T, K).
owns(K) :- go(own(_, _), F), await(F, own(_, K)).
main :- k("ab", K0), atom_string(ab, S), format("written ~q~n", [K0]),
  async_run(kinds("ab", _), kinds(_, Ks)), format("the literal: ~q~n", [Ks]),
  async_run(kinds(S, _), kinds(_, Ks2)), format("a string: ~q~n", [Ks2]),
  async_run(id("ab", _), id(_, R)), k(R, KR), format("the world's answer: ~q~n", [KR]),
  async_run(owns(_), owns(KO)), format("read by a task itself: ~q~n", [KO]).

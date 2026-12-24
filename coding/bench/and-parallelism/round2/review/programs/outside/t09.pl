:- use_module(library(andpar)).
:- at_halt((write(hook), nl)).
spin(0) :- !.
spin(N) :- N1 is N - 1, spin(N1).
main :- current_prolog_flag(argv, [_, W|_]), t(W), write(after), nl.
t(ac) :- halt(3), true.
t(aa) :- halt(3) & true.
t(bc) :- true, halt(4).
t(ba) :- true & halt(4).
t(bslowc) :- ( spin(300000), write(a_done), nl ), halt(5).
t(bslowa) :- ( spin(300000), write(a_done), nl ) & halt(5).
t(bfailc) :- ( spin(300000), fail ), halt(6).
t(bfaila) :- ( spin(300000), fail ) & halt(6).
t(bthrowc) :- ( spin(300000), throw(z) ), halt(6).
t(bthrowa) :- ( spin(300000), throw(z) ) & halt(6).
t(nestc) :- findall(X, ( member(X, [1,2]), halt(7) ), _).
t(nesta) :- findall(X, ( member(X, [1,2]) & halt(7) ), _).
t(wc) :- write(begin), nl, ( write(a), nl ), ( write(b), nl, halt ).
t(wa) :- write(begin), nl, ( write(a), nl ) & ( write(b), nl, halt ).
t(cleanc) :- setup_call_cleanup(true, ( true, halt(8) ), ( write(cleanup), nl )).
t(cleana) :- setup_call_cleanup(true, ( true & halt(8) ), ( write(cleanup), nl )).

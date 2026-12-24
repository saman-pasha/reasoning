%% mutable terms, globals, flags, operators: what the caller's machine holds
:- use_module(library(andpar)).
:- include('h.pl').
:- op(700, xfx, ===>).
main :- run_all.
p(1). p(2). p(3).
%% destructive assignment on a term both can see (ground: no unbound variable shared)
t(m1, T-X, (T = f(1), (setarg(1, T, 2) & true), X = T)).
t(m2, T, (T = f(1), (true & setarg(1, T, 2)))).
t(m3, T, (T = f(1), (true & nb_setarg(1, T, 2)))).
t(m4, N, (S = count(0), (true & (( member(_, [a,b,c]), arg(1, S, N0), N1 is N0 + 1, nb_setarg(1, S, N1), fail ; true ))), S = count(N))).
t(m5, T-Y, (T = f(1), (setarg(1, T, 2) & arg(1, T, Y)))).
t(m6, X, (true & (S = s(0), member(X, [1,2,3]), arg(1, S, A), B is A + X, nb_setarg(1, S, B), B > 2))).
t(m7, X-Y, (T = f(_), setarg(1, T, g(1)), (arg(1, T, X) & arg(1, T, Y)))).
%% globals
t(b1, V, (b_setval(k1, 7), (true & b_getval(k1, V)))).
t(b2, V, (b_setval(k2, 7), (b_getval(k2, V) & true))).
t(b3, V, (nb_setval(k3, 0), (true & b_setval(k3, 5)), b_getval(k3, V))).
t(b4, V, (nb_setval(k4, 0), (b_setval(k4, 5) & true), b_getval(k4, V))).
t(b5, V, (nb_setval(k5, 0), (true & nb_setval(k5, 5)), nb_getval(k5, V))).
t(b6, V, (nb_setval(k6, 0), (nb_setval(k6, 5) & true), nb_getval(k6, V))).
t(b7, V, (nb_setval(k7, f(_)), (true & nb_getval(k7, V)))).
%% operators and flags in the task
t(o1, T, (true & term_to_atom(a ===> b, T))).
t(o2, T, (true & atom_to_term('a ===> b', T, _))).
t(o3, T, (op(700, xfx, ~~>), (true & term_to_atom(T, 'a ~~> b')))).
t(o4, T, (op(700, xfx, ~~~), (true & with_output_to(atom(T), writeq(~~~(a,b)))))).
t(o5, T, (op(200, xfy, &&), (true & (term_to_atom(&&(a,b), T))))).
t(f1, V, (true & current_prolog_flag(double_quotes, V))).
t(f2, V, (set_prolog_flag(double_quotes, atom), (true & atom_to_term('"abc"', V, _)), set_prolog_flag(double_quotes, codes))).
t(f3, V, (set_prolog_flag(double_quotes, string), (true & atom_to_term('"abc"', V0, _)), set_prolog_flag(double_quotes, codes), (string(V0) -> V = string(V0) ; V = other(V0)))).
t(f4, V, (set_prolog_flag(float_zero_div, infinity), (true & (V is 1 / 0.0)), set_prolog_flag(float_zero_div, error))).
t(f5, V, (set_prolog_flag(text_units, bytes), (true & atom_length('é', V)), set_prolog_flag(text_units, characters))).
t(f6, x, (true & current_op(_, xfx, ===>))).
t(f7, x, (true & op(701, xfx, =:=>), current_op(701, xfx, =:=>))).

% programs of library(async) with no `&': each kind of term across go/await, channels, balls, the world's own answer
:- op(700, xfx, ===>).
:- op(200, xfy, **>).
:- op(9, fx, #).
t(atom, abc). t(quoted, 'A b\n''q'''). t(empty_atom, ''). t(nil, []). t(nil_atom, '[]'). t(curly, {}). t(curly1, {a, b}).
t(int, 42). t(neg, -7). t(big, 9223372036854775807). t(small, -9223372036854775808). t(tag, 576460752303423488).
t(float, 0.1). t(float2, 1.0e100). t(negzero, -0.0). t(inf, X) :- X is inf. t(nan, X) :- X is nan. t(rat, X) :- X is 1 rdiv 3.
t(string, S) :- atom_string('text "q" \\ é', S). t(empty_string, S) :- atom_string('', S). t(string_in, f(S, [S])) :- atom_string(abc, S).
t(codes, "abc"). t(chars, [a, b, c]). t(list, [1, [2, 3], x|T]) :- T = [z]. t(partial, [1, 2|_]).
t(var, _). t(vars, f(X, Y, X, _, Y)). t(nested, a(b(c(d(e, [f(g)]))))). t(op, (a :- b, c ; d -> e)). t(op2, - (1)). t(op3, 1 - (-1)). t(op4, a ===> (b **> c **> d)).
t(minus, - a). t(varnum, '$VAR'(3)). t(varname, '$VAR'('Foo')). t(noargs, X) :- compound_name_arguments(X, foo, []).
t(cyc, X) :- X = f(X, 1). t(amp, '&'(a, b)). t(unicode, 'é∀x'). t(newline, 'a\nb\tc'). t(comma, (',')). t(bar, '|'(a, b)). t(assoc, A) :- list_to_assoc([k-v, l-w], A).
t(long, L) :- numlist(1, 5000, L). t(deep, T) :- deep(3000, T). t(dq, 'say "hi"'). t(bq, '`x`').
deep(0, z) :- !.
deep(N, s(T)) :- N1 is N - 1, deep(N1, T).
kind(X, K) :- ( var(X) -> K = var ; string(X) -> K = string ; integer(X) -> K = integer ; float(X) -> K = float ; rational(X) -> K = rational ; atom(X) -> K = atom ; X == [] -> K = nil ; is_list(X) -> K = list ; compound(X) -> K = compound ; K = other ).
say(X, S) :- kind(X, K), ( acyclic_term(X) -> copy_term(X, Y), numbervars(Y, 0, _), with_output_to(atom(A), write_term(Y, [quoted(true), ignore_ops(true)])), ( sub_atom(A, 0, 120, _, B) -> true ; B = A ), atom_length(A, N), S = K/N/B ; S = cyclic(K) ).
same(X, Y, R) :- ( acyclic_term(X), acyclic_term(Y) -> ( X =@= Y -> R = same ; R = changed ) ; R = cyclic ).
id(X, X).
try(G, V, X, R) :- catch(( G -> same(X, V, S), say(V, K), R = S:K ; R = failed ), E, ( E = error(F, _) -> R = error(F) ; R = ball )).
goal(X, V) :- go(id(X, _), F), await(F, id(_, V)).
chan(Size, X, V) :- channel(Size, C), go(channel_send(C, X), _), channel_recv(C, V).
ball(X, V) :- go(throw(b(X)), F), catch(await(F), B, true), B = b(V).
main :- forall(clause(t(N, _), _), ( t(N, X), !, true ; true )), row.
row :- forall(clause(t(N, _), _), one(N)).
one(N) :- ( t(N, X) -> true ; X = none ),
    say(X, K0), format("~w = ~w~n", [N, K0]),
    try(async_run(id(X, _), id(_, V1)), V1, X, R1), format("   world: ~w~n", [R1]),
    try(async_run(goal(X, _), goal(_, V2)), V2, X, R2), ( R2 == R1 -> true ; format("   go/await: ~w~n", [R2]) ),
    try(async_run(chan(0, X, _), chan(_, _, V3)), V3, X, R3), ( R3 == R1 -> true ; format("   channel(0): ~w~n", [R3]) ),
    try(async_run(chan(2, X, _), chan(_, _, V4)), V4, X, R4), ( R4 == R1 -> true ; format("   channel(2): ~w~n", [R4]) ),
    try(async_run(ball(X, _), ball(_, V5)), V5, X, R5), ( R5 == R1 -> true ; format("   ball: ~w~n", [R5]) ), flush_output.

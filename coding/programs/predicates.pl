%% coding/programs/predicates.pl -- predicates of a Prolog system, as the
%% IR's terms.
%%
%%     predicates_program(-Program)
%%     predicates_case(?Id, ?Function, ?Args, ?Options, ?Outcome, ?After)
%%
%% The sixth program of coding/ir/program.pl's terms, and the first of
%% systems code (since 2.32.0; REPOSITORY-PLAN.md, stage 5's general
%% path, step 5e). Nothing in it is of one predicate of one system: the
%% shapes a foreign predicate has, written once in the IR, held here to
%% the reference.
%%
%%   - a term read: a list's first element tested (first_atom); a list
%%     walked to its end, an improper one refused with the ISO error
%%     (list_length); a compound taken apart (name_arity);
%%   - a binding and its undoing: unify, then fail, leaves nothing bound
%%     (bind_then_fail); a predicate called from another, true with its
%%     bindings and false without (either);
%%   - an option list read as swipl's options are, Name(Value), each
%%     known option's value taken and an unknown one passed by, an
%%     option that is no compound refused (option_value);
%%   - a registry of the module's state kept across calls, a name taken
%%     twice refused with permission_error (register), and given back
%%     (unregister);
%%   - a host function, the system's own, called with a term (spawn): the
%%     checks a creating predicate makes before it, in order -- the goal
%%     callable, the id unbound, the name not taken -- then the host's
%%     answer bound to the id.
%%
%% predicates_case/6: Options are program_call/5's (tables, hosts); After
%% is a goal over the arguments as the call left them (true where there
%% is nothing to say).

:- set_prolog_flag(double_quotes, string).

predicates_program(program(predicates, [
    table(names, string, int),
    host(start, [term], int),
    function(first_atom, [param(l, term)], pred,
             [if(t_is(cons, var(l)),
                 [if(t_is(atom, head(var(l))), [succeed], [fail])],
                 [fail])]),
    function(list_length, [param(l, term), param(n, term)], pred,
             [assign(k, int(0)), assign(c, var(l)),
              while(t_is(cons, var(c)),
                    [assign(k, binary(add, var(k), int(1))), assign(c, tail(var(c)))]),
              if(t_is(nil, var(c)), [],
                 [throw(t_compound(string("type_error"), [t_atom(string("list")), var(l)]))]),
              if(unify(var(n), t_int(var(k))), [succeed], [fail])]),
    function(name_arity, [param(t, term), param(n, term), param(a, term)], pred,
             [if(t_is(var, var(t)), [throw(t_atom(string("instantiation_error")))], []),
              if(binary(or, t_is(atom, var(t)), binary(and, t_is(compound, var(t)), unary(not, t_is(cons, var(t))))),
                 [if(binary(and, unify(var(n), t_atom(functor_name(var(t)))),
                                 unify(var(a), t_int(functor_arity(var(t))))),
                     [succeed], [fail])],
                 [throw(t_compound(string("type_error"), [t_atom(string("callable")), var(t)]))])]),
    function(bind_then_fail, [param(x, term)], pred,
             [if(unify(var(x), t_atom(string("a"))), [fail], [fail])]),
    function(either, [param(x, term)], pred,
             [if(call(bind_then_fail, [var(x)]), [succeed], []),
              if(unify(var(x), t_atom(string("b"))), [succeed], [fail])]),
    function(option_value, [param(opts, term), param(name, string), param(v, term)], pred,
             [assign(c, var(opts)),
              while(t_is(cons, var(c)),
                    [assign(o, head(var(c))),
                     if(binary(and, t_is(compound, var(o)), unary(not, t_is(cons, var(o)))), [],
                        [throw(t_compound(string("type_error"), [t_atom(string("option")), var(o)]))]),
                     if(binary(and, binary(eq, functor_name(var(o)), var(name)),
                                    binary(eq, functor_arity(var(o)), int(1))),
                        [if(unify(var(v), arg(int(1), var(o))), [succeed], [fail])], []),
                     assign(c, tail(var(c)))]),
              if(t_is(nil, var(c)), [fail],
                 [throw(t_compound(string("type_error"), [t_atom(string("list")), var(opts)]))])]),
    function(register, [param(name, term), param(n, int)], pred,
             [if(t_is(atom, var(name)), [],
                 [throw(t_compound(string("type_error"), [t_atom(string("atom")), var(name)]))]),
              if(table_has(names, atom_text(var(name))),
                 [throw(t_compound(string("permission_error"), [t_atom(string("create")), t_atom(string("name")), var(name)]))], []),
              table_put(names, atom_text(var(name)), var(n)),
              succeed]),
    function(unregister, [param(name, term)], pred,
             [if(table_has(names, atom_text(var(name))),
                 [table_remove(names, atom_text(var(name))), succeed], [fail])]),
    function(spawn, [param(goal, term), param(id, term), param(name, string)], pred,
             [if(unary(not, t_is(callable, var(goal))),
                 [throw(t_compound(string("type_error"), [t_atom(string("callable")), var(goal)]))], []),
              if(unary(not, t_is(var, var(id))),
                 [throw(t_compound(string("uninstantiation_error"), [var(id)]))], []),
              if(table_has(names, var(name)),
                 [throw(t_compound(string("permission_error"), [t_atom(string("create")), t_atom(string("thread")), t_atom(var(name))]))], []),
              assign(k, host(start, [var(goal)])),
              table_put(names, var(name), var(k)),
              if(unify(var(id), t_atom(var(name))), [succeed], [fail])])
])).

%% the reference's model of the host function start/1: a goal started
%% has the number 7 (called as call(Goal, Args, Value))
predicates_start([_], 7).

predicates_case(1, first_atom, [[a, 1]], [], succeeded, true).
predicates_case(2, first_atom, [[1, a]], [], failed, true).
predicates_case(3, first_atom, [[]], [], failed, true).
predicates_case(4, list_length, [[a, b, c], N], [], succeeded, N == 3).
predicates_case(5, list_length, [[a|b], _], [], raised_error(type_error(list, [a|b])), true).
predicates_case(6, list_length, [[a, b], 3], [], failed, true).
predicates_case(7, name_arity, [f(x, y), N, A], [], succeeded, N-A == f-2).
predicates_case(8, name_arity, [_, _, _], [], raised_error(instantiation_error), true).
predicates_case(9, name_arity, [3, _, _], [], raised_error(type_error(callable, 3)), true).
predicates_case(10, bind_then_fail, [X], [], failed, var(X)).
predicates_case(11, either, [X], [], succeeded, X == b).
predicates_case(12, option_value, [[foo(1), alias(x)], "alias", V], [], succeeded, V == x).
predicates_case(13, option_value, [[foo(1)], "alias", _], [], failed, true).
predicates_case(14, option_value, [[foo(1), 3], "alias", _], [], raised_error(type_error(option, 3)), true).
predicates_case(15, option_value, [[foo(1)|t], "alias", _], [], raised_error(type_error(list, [foo(1)|t])), true).
predicates_case(16, register, [w, 1], [tables([names-["v"-2]])], succeeded, true).
predicates_case(17, register, [v, 1], [tables([names-["v"-2]])], raised_error(permission_error(create, name, v)), true).
predicates_case(18, unregister, [v], [tables([names-["v"-2]])], succeeded, true).
predicates_case(19, spawn, [true, Id, "w"], [hosts([start-predicates_start])], succeeded, Id == w).
predicates_case(20, spawn, [1, _, "w"], [hosts([start-predicates_start])], raised_error(type_error(callable, 1)), true).
predicates_case(21, spawn, [true, foo, "w"], [hosts([start-predicates_start])], raised_error(uninstantiation_error(foo)), true).
predicates_case(22, spawn, [true, _, "v"], [hosts([start-predicates_start]), tables([names-["v"-2]])], raised_error(permission_error(create, thread, v)), true).

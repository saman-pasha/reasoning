%% library(reasoning/coding/repo/swipl_ir) -- a foreign predicate of
%% swipl's, read as C (c_reader.pl), made statements of the IR where its
%% API's meaning is known, and every other part named, never guessed
%% (2.34.0; REPOSITORY-PLAN.md, stage 5's general path, step 5g).
%%
%%     swipl_ir(+Function, +Options, -Result)
%%     swipl_api(?CCall, ?Meaning)
%%     swipl_raises(+Text, +Helper, +Options, -Formals)
%%
%% Result is ir(Stmts, Open): Stmts the function's statements as the IR's
%% (coding/ir/program.pl), where a statement the API facts do not cover
%% stands as open(N); Open a list of open(N, Why, Names), Why `system'
%% (swipl's own machinery: a call of a helper of its, a field of its
%% structures, its global state) and Names the C names that keep it open.
%% These are the facts the IR still needs: what a helper does, what of
%% swipl's machinery the target has, each a question for the knowledge
%% base (the repository model, or the model), never code.
%%
%% THE API FACTS (swipl_api/2): each of swipl's foreign interface calls
%% the translation knows, and what it means in the IR -- a type test
%% (PL_is_callable: t_is(callable, T)), a getter whose output is read
%% (PL_get_atom(T, &A): an atom's text), a unification, a raise
%% (PL_error with its ERR_ code, PL_type_error and its kin), the ends of
%% a predicate (TRUE, FALSE, fail, succeed). An ATOM_name constant is the
%% text name. PL_scan_options(...) is the option reader of option_ir.pl,
%% its output variables the record's fields, in the table's order.
%%
%% swipl_raises/4 reads a helper's definition in the same text and names
%% the ISO formals its body raises: what the knowledge base would be
%% asked of it, read from the source where the source has it.
%%
%% Options: spec(Spec), the option table PL_scan_options names
%% (options:option_spec/3), its record the IR variable `o'.

:- module(swipl_ir, [swipl_ir/3, swipl_api/2, swipl_raises/4, swipl_ir_measure/2]).

:- use_module(library(reasoning/coding/repo/c_reader)).

:- set_prolog_flag(double_quotes, string).

%% ---- the API facts ------------------------------------------------------------------

swipl_api(test('PL_is_callable', 1), t_is(callable, '$1')).
swipl_api(test('PL_is_variable', 1), t_is(var, '$1')).
swipl_api(test('PL_is_atom', 1), binary(or, t_is(atom, '$1'), t_is(nil, '$1'))).
swipl_api(test('PL_is_integer', 1), t_is(integer, '$1')).
swipl_api(test('PL_is_compound', 1), t_is(compound, '$1')).
swipl_api(test('PL_is_atomic', 1), t_is(atomic, '$1')).
swipl_api(test('PL_is_number', 1), t_is(number, '$1')).
swipl_api(getter('PL_get_atom', 2), get(binary(or, t_is(atom, '$1'), t_is(nil, '$1')), atom_text('$1'), string)).
swipl_api(getter('PL_get_integer', 2), get(t_is(integer, '$1'), int_value('$1'), int)).
swipl_api(getter('PL_get_int64', 2), get(t_is(integer, '$1'), int_value('$1'), int)).
swipl_api(value('PL_unify', 2), unify('$1', '$2')).
swipl_api(value('PL_unify_atom', 2), unify('$1', t_atom('$2'))).
swipl_api(value('PL_unify_integer', 2), unify('$1', t_int('$2'))).
swipl_api(raise('PL_uninstantiation_error', 1), t_compound(string("uninstantiation_error"), ['$1'])).
swipl_api(raise('PL_instantiation_error', 1), t_atom(string("instantiation_error"))).
swipl_api(raise('PL_type_error', 2), t_compound(string("type_error"), [t_atom('$1'), '$2'])).
swipl_api(raise('PL_domain_error', 2), t_compound(string("domain_error"), [t_atom('$1'), '$2'])).
swipl_api(raise('PL_existence_error', 2), t_compound(string("existence_error"), [t_atom('$1'), '$2'])).
swipl_api(raise('PL_permission_error', 3), t_compound(string("permission_error"), [t_atom('$1'), t_atom('$2'), '$3'])).
swipl_api(raise('PL_resource_error', 1), t_compound(string("resource_error"), [t_atom('$1')])).
%% PL_error(Pred, Arity, Msg, ERR_X, Args...): the formal by the code
swipl_api(err('ERR_TYPE', 2), t_compound(string("type_error"), [t_atom('$1'), '$2'])).
swipl_api(err('ERR_DOMAIN', 2), t_compound(string("domain_error"), [t_atom('$1'), '$2'])).
swipl_api(err('ERR_EXISTENCE', 2), t_compound(string("existence_error"), [t_atom('$1'), '$2'])).
swipl_api(err('ERR_PERMISSION', 3), t_compound(string("permission_error"), [t_atom('$1'), t_atom('$2'), '$3'])).
swipl_api(err('ERR_INSTANTIATION', 0), t_atom(string("instantiation_error"))).
swipl_api(err('ERR_UNINSTANTIATION', 2), t_compound(string("uninstantiation_error"), ['$2'])).
swipl_api(err('ERR_RESOURCE', 1), t_compound(string("resource_error"), [t_atom('$1')])).
swipl_api(err('ERR_REPRESENTATION', 1), t_compound(string("representation_error"), [t_atom('$1')])).
%% the ends of a predicate
swipl_api(end(fail), fail).
swipl_api(end(succeed), succeed).
swipl_api(end('FALSE'), fail).
swipl_api(end('TRUE'), succeed).
%% the C types and what the IR holds of them
swipl_api(type(term_t), term).
swipl_api(type(atom_t), string).
swipl_api(type(int), int).
swipl_api(type(long), int).
swipl_api(type(size_t), int).
swipl_api(type(int64_t), int).
swipl_api(type(word), int).
%% names that are nothing to the IR
swipl_api(nothing('GET_LD'), true).
swipl_api(nothing('PRED_LD'), true).

%% ---- the translation ---------------------------------------------------------------

swipl_ir(function(_, Params, Body), Options, ir(Stmts, Open)) :-
    nb_setval('$si_open', []), nb_setval('$si_n', 0),
    findall(N-T, ( member(param(CT, N), Params), swipl_api(type(CT), T) ), Env0),
    nb_setval('$si_env', Env0),
    si_options_vars(Body, Options, OVars),
    nb_setval('$si_ovars', OVars),
    Ctx = ctx(Env0, OVars, Options),
    si_stmts(Body, Ctx, Stmts0),
    exclude(==(skip), Stmts0, Stmts),
    nb_getval('$si_open', Open0), reverse(Open0, Open).

%% the option variables: each C variable PL_scan_options writes (&V, in
%% the call's order), paired with the table's option in its place: V-O-K,
%% O the record's field (has_O, the test that it was given)
si_options_vars(Body, Options, OVars) :-
    (   memberchk(spec(spec(_, _, _, Opts)), Options),
        si_sub(Body, call(id('PL_scan_options'), [_, _, _, _|Outs]))
    ->  findall(V-O-K, ( nth1(I, Outs, un('&', id(V))), nth1(I, Opts, opt(O, K, _, _, _)) ), OVars)
    ;   OVars = []
    ).

si_stmts([], _, []).
si_stmts([S|Ss], Ctx, Out) :-
    si_stmt(S, Ctx, Ir),
    ( is_list(Ir) -> append(Ir, Rest, Out) ; Out = [Ir|Rest] ),
    si_stmts(Ss, Ctx, Rest).

%% a statement, or open(N) with what keeps it so
si_stmt(S, Ctx, Ir) :-
    catch(si_stmt_(S, Ctx, Ir), si_open(Why, Names), si_note_open(S, Why, Names, Ir)).

si_note_open(_, Why, Names0, open(N)) :-
    sort(Names0, Names),
    nb_getval('$si_n', N0), N is N0 + 1, nb_setval('$si_n', N),
    nb_getval('$si_open', Os), nb_setval('$si_open', [open(N, Why, Names)|Os]).

si_stmt_(macro(M), _, skip) :- swipl_api(nothing(M), _), !.
si_stmt_(macro(M), _, _) :- !, throw(si_open(system, [M])).
si_stmt_(decl(CT, N, Init), Ctx, Ir) :- !,
    Ctx = ctx(_, OVars, _),
    (   memberchk(N-_-_, OVars) -> Ir = skip          % an option's variable: the record's field
    ;   \+ swipl_api(type(CT), _) -> throw(si_open(system, [CT]))
    ;   swipl_api(type(CT), T), si_env_add(N, T),
        (   Init == none -> Ir = skip
        ;   memberchk(CT, [term_t, atom_t]), memberchk(Init, [num(0), id('NULL_ATOM')]) -> Ir = skip
        ;   si_expr(Init, Ctx, E), Ir = assign(N, E)
        )
    ).
si_stmt_(expr(id(F)), _, Ir) :- swipl_api(end(F), Ir), !.
si_stmt_(return(id(F)), _, Ir) :- swipl_api(end(F), Ir), !.
si_stmt_(return(num(1)), _, succeed) :- !.
si_stmt_(return(num(0)), _, fail) :- !.
si_stmt_(return(call(id(F), Args)), Ctx, throw(Formal)) :-
    si_raise(F, Args, Ctx, Formal), !.
si_stmt_(expr(call(id(F), Args)), Ctx, throw(Formal)) :-
    si_raise(F, Args, Ctx, Formal), !.
si_stmt_(if(C, Th, El), Ctx, Ir) :- !,
    si_cond(C, Ctx, IC),
    si_stmts(Th, Ctx, ITh0), exclude(==(skip), ITh0, ITh),
    si_stmts(El, Ctx, IEl0), exclude(==(skip), IEl0, IEl),
    Ir = if(IC, ITh, IEl).
si_stmt_(block(Ss), Ctx, Ir) :- !, si_stmts(Ss, Ctx, Ir).
si_stmt_(S, _, _) :-
    si_names(S, Names), throw(si_open(system, Names)).

%% a raise: PL_error(_, _, _, ERR_X, Args...) or PL_X_error(...)
si_raise('PL_error', [_, _, _, id(Code)|Args], Ctx, Formal) :-
    length(Args, N), swipl_api(err(Code, N), F0), !,
    si_fill(F0, Args, Ctx, Formal).
si_raise(F, Args, Ctx, Formal) :-
    length(Args, N), swipl_api(raise(F, N), F0), !,
    si_fill(F0, Args, Ctx, Formal).

%% a pattern's '$I', each the I-th argument as a term (an ATOM_x its
%% text, made an atom where the pattern says t_atom)
si_fill('$1', [A|_], Ctx, E) :- !, si_term_arg(A, Ctx, E).
si_fill('$2', [_, A|_], Ctx, E) :- !, si_term_arg(A, Ctx, E).
si_fill('$3', [_, _, A|_], Ctx, E) :- !, si_term_arg(A, Ctx, E).
si_fill(t_atom(X), Args, Ctx, E) :- !,
    si_fill(X, Args, Ctx, X1),
    ( X1 = t_atom(_) -> E = X1 ; X1 = string(_) -> E = t_atom(X1) ; E = t_atom(X1) ).
si_fill(X, _, _, X) :- atomic(X), !.
si_fill(X, Args, Ctx, Y) :-
    X =.. [F|As], maplist([A, B]>>si_fill(A, Args, Ctx, B), As, Bs), Y =.. [F|Bs].

%% an argument of a raise: a term variable, an ATOM_x (its text), or an
%% expression
si_term_arg(id(A), _, string(S)) :- sub_atom(A, 0, 5, _, 'ATOM_'), !,
    sub_atom(A, 5, _, 0, Name), atom_string(Name, S).
si_term_arg(str(A), _, string(S)) :- !, atom_string(A, S).
si_term_arg(A, Ctx, E) :- si_expr(A, Ctx, E).

%% a condition: a test of the API's, its negation, && and ||, a getter's
%% output read in the same condition, an option given
si_cond(C, Ctx, IC) :- si_cond(C, Ctx, [], IC).

si_cond(un('!', A), Ctx, G, unary(not, IA)) :- !, si_cond(A, Ctx, G, IA).
si_cond(bin('&&', A, B), Ctx, G, binary(and, IA, IB)) :- !,
    si_getters(A, G, G1), si_cond(A, Ctx, G1, IA), si_cond(B, Ctx, G1, IB).
si_cond(bin('||', A, B), Ctx, G, binary(or, IA, IB)) :- !,
    si_cond(A, Ctx, G, IA), si_cond(B, Ctx, G, IB).
si_cond(call(id(F), Args), Ctx, _, IC) :-
    length(Args, N), swipl_api(test(F, N), P), !,
    si_fill(P, Args, Ctx, IC).
si_cond(call(id(F), [T, un('&', id(_))]), Ctx, _, IC) :-
    swipl_api(getter(F, 2), get(Test, _, _)), !,
    si_fill(Test, [T], Ctx, IC).
%% PL_scan_options(List, ...): the option reader of option_ir.pl, into the
%% record o
si_cond(call(id('PL_scan_options'), [L|_]), Ctx, _, call(options, [IL, var(o)])) :-
    Ctx = ctx(_, OVars, _), OVars \== [], !,
    si_expr(L, Ctx, IL).
%% an option given: `if (x)' of an option variable
si_cond(id(V), ctx(_, OVars, _), _, field(var(o), H)) :-
    memberchk(V-O-_, OVars), !, atom_concat(has_, O, H).
%% a comparison: X == alias, alias an atom option (given, and its text)
si_cond(bin(Op, A, B), Ctx, G, IC) :-
    memberchk(Op-IOp, ['=='-eq, '!='-ne, '<'-lt, '>'-gt, '<='-le, '>='-ge]), !,
    Ctx = ctx(_, OVars, _),
    (   B = id(V), memberchk(V-O-atom, OVars), Op == '=='
    ->  atom_concat(has_, O, H), atom_concat(O, '_name', VN),
        si_expr(A, Ctx, G, IA),
        IC = binary(and, field(var(o), H), binary(eq, IA, field(var(o), VN)))
    ;   si_expr(A, Ctx, G, IA), si_expr(B, Ctx, G, IB), IC = binary(IOp, IA, IB)
    ).
si_cond(C, _, _, _) :- si_names(C, Ns), throw(si_open(system, Ns)).

%% the getters of a condition's left side: V-Value, where PL_get_X(T, &V)
%% stands, so the right side's V reads the getter's output
si_getters(call(id(F), [T, un('&', id(V))]), G, [V-T-F|G]) :-
    swipl_api(getter(F, 2), _), !.
si_getters(_, G, G).

si_expr(E, Ctx, IE) :- si_expr(E, Ctx, [], IE).

si_expr(id(V), Ctx, G, IE) :- memberchk(V-T-F, G), !,
    swipl_api(getter(F, 2), get(_, Out, _)), si_fill(Out, [T], Ctx, IE).
si_expr(id(V), _, _, var(V)) :- nb_getval('$si_env', Env), memberchk(V-_, Env), !.
si_expr(id(V), ctx(_, OVars, _), _, field(var(o), O)) :- memberchk(V-O-_, OVars), !.
si_expr(id(A), _, _, string(S)) :- sub_atom(A, 0, 5, _, 'ATOM_'), !,
    sub_atom(A, 5, _, 0, N), atom_string(N, S).
si_expr(num(N), _, _, int(N)) :- integer(N), !.
si_expr(un('-', num(N)), _, _, int(M)) :- integer(N), !, M is -N.
si_expr(E, _, _, _) :- si_names(E, Ns), throw(si_open(system, Ns)).

si_env_add(N, T) :-
    nb_getval('$si_env', Env), ( memberchk(N-_, Env) -> true ; nb_setval('$si_env', [N-T|Env]) ).

%% the names of what keeps a part open: the calls, the fields and the
%% globals it uses that the API facts do not cover
si_names(X, Names) :-
    findall(N, si_name(X, N), Ns0),
    sort(Ns0, Ns),
    ( Ns == [] -> Names = [unknown] ; Names = Ns ).

si_name(call(id(F), _), F) :- \+ swipl_api(test(F, _), _), \+ swipl_api(getter(F, _), _),
                              \+ swipl_api(value(F, _), _), \+ swipl_api(raise(F, _), _), F \== 'PL_error'.
si_name(arrow(_, F), F).
si_name(id(G), G) :- memberchk(G, ['GD', 'LD']), !.
%% a name the translation does not hold: a variable of swipl's machinery
si_name(id(V), V) :- \+ sub_atom(V, 0, 5, _, 'ATOM_'), \+ swipl_api(end(V), _),
                     nb_getval('$si_env', Env), \+ memberchk(V-_, Env),
                     nb_getval('$si_ovars', OVs), \+ memberchk(V-_-_, OVs).
si_name(X, N) :- compound(X), X =.. [_|As], member(A, As), si_name(A, N).

%% ---- what a helper raises, read from its own definition ----------------------

swipl_raises(Text, Helper, Options, Formals) :-
    c_function(Text, Helper, Options, function(N, Ps, B)),
    findall(F, ( si_sub(B, S), si_raise_stmt(S, F0), si_formal_text(F0, F) ), Fs0),
    sort(Fs0, Formals),
    N = N, Ps = Ps.

si_sub(X, X).
si_sub(X, Y) :- is_list(X), !, member(Z, X), si_sub(Z, Y).
si_sub(X, Y) :- compound(X), X =.. [_|As], member(A, As), si_sub(A, Y).

si_raise_stmt(call(id('PL_error'), [_, _, _, id(Code)|Args]), err(Code, Args)) :-
    length(Args, N), swipl_api(err(Code, N), _).
si_raise_stmt(call(id(F), Args), raise(F, Args)) :-
    length(Args, N), swipl_api(raise(F, N), _).

%% a formal's shape, its arguments named: type_error(callable, _),
%% permission_error(create, thread, _) -- an ATOM_x its name, anything
%% else `_'
si_formal_text(err(Code, Args), F) :- swipl_api(err(Code, _), P), si_shape(P, Args, F).
si_formal_text(raise(R, Args), F) :- length(Args, N), swipl_api(raise(R, N), P), si_shape(P, Args, F).

si_shape(t_atom(string(S)), _, A) :- !, atom_string(A, S).
si_shape(t_compound(string(S), As), Args, F) :- !,
    atom_string(Name, S),
    maplist([P, X]>>si_shape_arg(P, Args, X), As, Xs),
    F =.. [Name|Xs].

si_shape_arg(t_atom(P), Args, X) :- !, si_shape_arg(P, Args, X).
si_shape_arg('$1', [A|_], X) :- !, si_arg_name(A, X).
si_shape_arg('$2', [_, A|_], X) :- !, si_arg_name(A, X).
si_shape_arg('$3', [_, _, A|_], X) :- !, si_arg_name(A, X).
si_shape_arg(_, _, '_').

si_arg_name(id(A), N) :- sub_atom(A, 0, 5, _, 'ATOM_'), !, sub_atom(A, 5, _, 0, N).
si_arg_name(str(S), S) :- !.
si_arg_name(_, '_').

%% ---- how much of it is the IR's -------------------------------------------------

%% measure(Translated, Conditions, Open): the statements made the IR's
%% (each a leaf: an assignment, a raise, an end, a call), the conditions
%% made the IR's (each if's), and the parts left open
swipl_ir_measure(ir(Stmts, Open), measure(NT, NC, NO)) :-
    si_count(Stmts, 0-0, NT-NC),
    length(Open, NO).

si_count([], A, A).
si_count([S|Ss], A0, A) :-
    si_count1(S, A0, A1),
    si_count(Ss, A1, A).

si_count1(open(_), A, A) :- !.
si_count1(if(_, Th, El), T0-C0, A) :- !,
    C1 is C0 + 1, si_count(Th, T0-C1, A1), si_count(El, A1, A).
si_count1(_, T0-C, T-C) :- T is T0 + 1.

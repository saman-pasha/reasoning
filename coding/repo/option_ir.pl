%% library(reasoning/coding/repo/option_ir) -- swipl's option reader as
%% a program of the IR (2.33.0; REPOSITORY-PLAN.md, stage 5's general path,
%% step 5f).
%%
%%     option_ir(+Spec, -Program)
%%
%% The same reader as option_reader/3's text, as a program of
%% coding/ir/program.pl's IR, which any writer of systems code writes
%% (coding/compiler/cicili.pl the first): a record `opts', has_O and O for
%% each option (O_name, the text, for an atom), reset to the table's
%% defaults; a value reader a kind (opt_bool, opt_size, opt_int64,
%% opt_atom), each raising the error swipl's PL_get_*_ex() raises;
%% list_cyclic, Floyd's two walkers; and the predicate `options', the walk
%% of vscan_options(). An atom here is as swipl's C reads one: `[]' is one
%% (PL_get_atom() takes it), where Prolog's atom/1 is false of it.

:- module(option_ir, [option_ir/2]).

:- use_module(library(reasoning/coding/repo/options)).

:- set_prolog_flag(double_quotes, string).

option_ir(spec(_, OptType, Flags, Opts), program(options, Defs)) :-
    forall(member(opt(_, K, _, _, _), Opts),
           (   memberchk(K, [bool, size, int64, atom, term]) -> true
           ;   throw(error(option_kind(K), context(option_ir/2, _)))
           )),
    findall(F, ( member(opt(O, K, _, _, D), Opts), oi_fields(O, K, D, Fs), member(F, Fs) ), Fields),
    findall(K, member(opt(_, K, _, _, _), Opts), Ks0), sort(Ks0, Ks),
    findall(Fn, ( member(K, Ks), oi_reader(K, Fn) ), Readers),
    oi_walk(OptType, Flags, Opts, Walk),
    append([[record(opts, Fields)], Readers, [oi_cyclic, Walk]], Defs0),
    oi_cyclic_fn(Cyc),
    findall(D, ( member(D0, Defs0), ( D0 == oi_cyclic -> D = Cyc ; D = D0 ) ), Defs).

oi_fields(O, K, D, Fs) :-
    atom_concat(has_, O, H),
    oi_field_type(K, T),
    oi_field_default(K, D, Def),
    (   K == atom
    ->  atom_concat(O, '_name', ON),
        Fs = [field(H, bool, bool(false)), field(O, T, Def), field(ON, string, none)]
    ;   Fs = [field(H, bool, bool(false)), field(O, T, Def)]
    ).

oi_field_type(bool, int).
oi_field_type(size, int).
oi_field_type(int64, int).
oi_field_type(atom, term).
oi_field_type(term, term).

oi_field_default(K, _, none) :- memberchk(K, [atom, term]), !.
oi_field_default(_, D, int(V)) :- or_default_number(D, V), !.
oi_field_default(_, _, int(0)).

%% `T' the IR's text of a string literal
oi_s(A, string(S)) :- atom_string(A, S).

%% an atom as swipl's C reads one: atom/1, or []
oi_atomish(E, binary(or, t_is(atom, E), t_is(nil, E))).

oi_type_error(Type, Culprit, throw(t_compound(string("type_error"), [t_atom(TS), Culprit]))) :-
    oi_s(Type, TS).

oi_reader(bool, function(opt_bool, [param(v, term)], int, [
    if(Atomish,
       [assign(a, atom_text(var(v))),
        if(binary(or, binary(eq, var(a), True), binary(eq, var(a), On)), [return(int(1))], []),
        if(binary(or, binary(eq, var(a), False), binary(eq, var(a), Off)), [return(int(0))], [])],
       []),
    if(t_is(integer, var(v)),
       [assign(n, int_value(var(v))),
        if(binary(or, binary(eq, var(n), int(0)), binary(eq, var(n), int(1))), [return(var(n))], [])],
       []),
    Err])) :-
    oi_atomish(var(v), Atomish),
    maplist(oi_s, [true, on, false, off], [True, On, False, Off]),
    oi_type_error(bool, var(v), Err).
oi_reader(size, function(opt_size, [param(v, term), param(inf, bool)], int, [
    if(binary(and, var(inf), t_is(atom, var(v))),
       [assign(a, atom_text(var(v))),
        if(binary(or, binary(eq, var(a), Inf), binary(eq, var(a), Infinite)), [return(int(-1))], [])],
       []),
    if(unary(not, t_is(integer, var(v))), [ErrI], []),
    if(binary(lt, int_value(var(v)), int(0)),
       [throw(t_compound(string("domain_error"), [t_atom(string("not_less_than_zero")), var(v)]))], []),
    return(int_value(var(v)))])) :-
    maplist(oi_s, [inf, infinite], [Inf, Infinite]),
    oi_type_error(integer, var(v), ErrI).
oi_reader(int64, function(opt_int64, [param(v, term)], int, [
    if(unary(not, t_is(integer, var(v))), [ErrI], []),
    return(int_value(var(v)))])) :-
    oi_type_error(integer, var(v), ErrI).
oi_reader(atom, function(opt_atom, [param(v, term)], string, [
    if(unary(not, Atomish), [Err], []),
    return(atom_text(var(v)))])) :-
    oi_atomish(var(v), Atomish),
    oi_type_error(atom, var(v), Err).

oi_cyclic_fn(function(list_cyclic, [param(t, term)], bool, [
    assign(slow, var(t)), assign(fast, var(t)),
    while(bool(true),
          [if(unary(not, t_is(cons, var(fast))), [return(bool(false))], []),
           assign(fast, tail(var(fast))),
           if(unary(not, t_is(cons, var(fast))), [return(bool(false))], []),
           assign(fast, tail(var(fast))),
           assign(slow, tail(var(slow))),
           if(same_cell(var(slow), var(fast)), [return(bool(true))], [])]),
    return(bool(false))])).

%% the walk, vscan_options()'s: each element classified (unbound, a bare
%% name, Name(V), Name = V, anything else no option), then the option it
%% names read by its kind's reader; at the end, [] or the list's error
oi_walk(OptType, Flags, Opts, function(options, [param(t, term), param(o, rec(opts))], pred, Body)) :-
    oi_type_error(option, var(h), ErrOpt),
    oi_type_error(list, var(t), ErrCyc),
    oi_type_error(list, var(l), ErrEnd),
    oi_atomish(var(nh), NameAtomish),
    findall(B, ( member(opt(O, K, Inf, _, _), Opts), oi_branch(O, K, Inf, B) ), Branches),
    (   memberchk(all, Flags)
    ->  oi_s(OptType, OTS),
        Unknown = [if(var(imp), [ErrOpt], []),
                   throw(t_compound(string("domain_error"), [t_atom(OTS), var(h)]))]
    ;   Unknown = [if(var(imp), [ErrOpt], [])]
    ),
    oi_chain(Branches, Unknown, Dispatch),
    Body = [reset(var(o)),
            assign(l, var(t)), assign(cnt, int(0)),
            while(t_is(cons, var(l)),
                  [assign(h, head(var(l))),
                   assign(l, tail(var(l))),
                   assign(cnt, binary(add, var(cnt), int(1))),
                   if(binary(and, binary(eq, var(cnt), int(1001)), call(list_cyclic, [var(l)])), [ErrCyc], []),
                   assign(imp, bool(false)),
                   assign(v, var(h)),
                   if(t_is(var, var(h)), [throw(t_atom(string("instantiation_error")))], []),
                   if(binary(and, t_is(compound, var(h)), unary(not, t_is(cons, var(h)))),
                      [assign(nm, functor_name(var(h))),
                       assign(ar, functor_arity(var(h))),
                       if(binary(and, binary(eq, var(ar), int(2)), binary(eq, var(nm), string("="))),
                          [assign(nh, arg(int(1), var(h))),
                           if(unary(not, NameAtomish), [ErrOpt], []),
                           assign(nm, atom_text(var(nh))),
                           assign(v, arg(int(2), var(h)))],
                          [if(binary(eq, var(ar), int(1)), [assign(v, arg(int(1), var(h)))], [ErrOpt])])],
                      [if(t_is(atom, var(h)),
                          [assign(nm, atom_text(var(h))), assign(imp, bool(true))],
                          [ErrOpt])])
                   |Dispatch]),
            if(t_is(nil, var(l)), [succeed], [ErrEnd])].

%% the branches in a chain of ifs, the unknown's statements last
oi_chain([], Unknown, Unknown).
oi_chain([c(Cond, Then)|Bs], Unknown, [if(Cond, Then, Else)]) :-
    oi_chain(Bs, Unknown, Else).

oi_branch(O, K, Inf, c(binary(eq, var(nm), OS), Then)) :-
    oi_s(O, OS),
    atom_concat(has_, O, H),
    oi_type_error(option, var(h), ErrOpt),
    oi_branch_then(K, O, H, Inf, ErrOpt, Then).

oi_branch_then(bool, O, H, _, _,
               [assign(b, int(1)),
                if(unary(not, var(imp)), [assign(b, call(opt_bool, [var(v)]))], []),
                set_field(var(o), H, bool(true)),
                set_field(var(o), O, var(b))]).
oi_branch_then(size, O, H, Inf, ErrOpt,
               [if(var(imp), [ErrOpt], []),
                assign(sz, call(opt_size, [var(v), bool(IB)])),
                set_field(var(o), H, bool(true)),
                set_field(var(o), O, var(sz))]) :-
    ( Inf == true -> IB = true ; IB = false ).
oi_branch_then(int64, O, H, _, ErrOpt,
               [if(var(imp), [ErrOpt], []),
                assign(n64, call(opt_int64, [var(v)])),
                set_field(var(o), H, bool(true)),
                set_field(var(o), O, var(n64))]).
oi_branch_then(atom, O, H, _, ErrOpt,
               [if(var(imp), [ErrOpt], []),
                assign(an, call(opt_atom, [var(v)])),
                set_field(var(o), H, bool(true)),
                set_field(var(o), O, var(v)),
                set_field(var(o), ON, var(an))]) :-
    atom_concat(O, '_name', ON).
oi_branch_then(term, O, H, _, ErrOpt,
               [if(var(imp), [ErrOpt], []),
                set_field(var(o), H, bool(true)),
                set_field(var(o), O, var(v))]).

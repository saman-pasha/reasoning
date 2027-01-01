%% coding/compiler/python.pl -- the program IR written as Python 3.
%%
%%     program_python(+Program, -Text)
%%     program_python_driver(+Program, +ProgramFile, +Calls, -Text)
%%     program_python_name(+Program, +Function, -Name)
%%
%% program_python/2 writes a checked program (coding/ir/program.pl) as the
%% text of a Python module. No model writes any of it: each construct is
%% written by a rule here, and the rules keep the IR's meaning where
%% Python's own is another.
%%
%%   - AN INT IS 64 BITS, where Python's int has no bound: each int that
%%     add, sub, mul, quot, neg, abs or trunc makes goes through _i(),
%%     which raises ProgramError('int_overflow') past the range.
%%   - A FLOAT IS FINITE: each float add, sub, mul and div makes goes
%%     through _f(), which raises ProgramError('float_overflow') for an
%%     infinity (Python's float makes one with no error).
%%   - QUOT TRUNCATES TOWARD ZERO, where Python's // floors, and REM HAS
%%     THE SIGN OF ITS LEFT SIDE, where Python's % has the right side's:
%%     _quot() and _rem() work on the magnitudes. A division by zero raises
%%     ProgramError('zero_division') in _div(), _quot() and _rem().
%%   - AN INT BESIDE A FLOAT IS MADE A FLOAT FIRST, written float(...):
%%     Python compares an int and a float exactly, which is not the IR's
%%     meaning past 2^53.
%%   - A STRING IS A str (since 2.6.0), whose index counts code points as
%%     the IR's does; but Python's index may be negative and its slice
%%     clips where the IR raises index_error, chr() makes a surrogate where
%%     the IR raises invalid_code, and int() reads spaces, `+', `_' and
%%     digits of other scripts where the IR raises not_a_number: _code(),
%%     _slice(), _char() and _parse() say the IR's meaning. A literal is
%%     written with escapes for all but printable ASCII.
%%   - A LIST IS A list (since 2.7.0): _set(), _insert(), _remove() and
%%     _sublist() make a new one, and they and _get() raise index_error
%%     where Python's index may be negative, its slice clips and its
%%     insert takes any index. len() and + are the IR's len and concat,
%%     and == compares two lists as the IR's eq does (each two numbers by
%%     value). Since 2.22.0 a list no other variable can reach is changed
%%     in place (coding/ir/owned.pl): _set_in(), _insert_in() and
%%     _remove_in(), with the same checks. A function that changes the
%%     list of a parameter is _own_F, which the program's own calls call;
%%     F copies that list (list()) and calls it. The IR's lend (since
%%     2.24.8) is a copy here, list(): a Python list has no room for a
%%     mark that says it is lent.
%%   - A NAME Python has -- a keyword, a soft keyword, a builtin the text
%%     calls -- takes a `_' after it, as does a variable named like one of
%%     the program's functions (which it would hide in its function)
%%     (program_python_name/3 says a function's name).
%%   - NOT KEPT: a function that calls itself deeper than Python's own
%%     limit (1000 calls where nobody set another) ends in Python's
%%     RecursionError, where the IR's has a value.
%%
%% The text is a module: the helpers, then each function with its type in
%% annotations. program_python_driver/4 writes the driver that
%% coding/compiler/run.pl runs: it loads the module by its path, makes
%% each call, and prints each outcome as the term case(Id, Outcome).

:- use_module('coding/ir/program.pl').

program_python(Program, Text) :-
    program_check(Program, Errors),
    (   Errors == []
    ->  true
    ;   throw(error(invalid_program(Errors), program_python/2))
    ),
    % a program of systems code (terms, predicates, tables, hosts; since
    % 2.32.0) is not this writer's
    program_systems(Program, Sys),
    (   Sys == []
    ->  true
    ;   throw(error(invalid_program([systems_code(python, Sys)]), program_python/2))
    ),
    Program = program(Name, Defs),
    pgp_fnames(Defs, FNames),
    program_owned(Program, owned(_, ODefs, Consumed)),
    nb_setval('$pgp_own', Consumed),
    pgp_functions(ODefs, Program, FNames, Lines),
    pgp_prelude(Name, Pre0),
    (   program_has_strings(Program)
    ->  pgp_string_helpers(SH), append(Pre0, SH, Pre1)
    ;   Pre1 = Pre0
    ),
    (   program_has_lists(Program)
    ->  pgp_list_helpers(LH), append(Pre1, LH, Pre)
    ;   Pre = Pre1
    ),
    append(Pre, Lines, All),
    atomic_list_concat(All, '\n', Body),
    atom_concat(Body, '\n', Text).

program_python_name(program(_, Defs), F, Name) :-
    pgp_fnames(Defs, FNames),
    memberchk(F-Name, FNames).

%% ---- names ------------------------------------------------------------------------

pgp_fnames(Defs, Names) :-
    findall(F, member(function(F, _, _, _), Defs), Fs),
    pgp_fname_all(Fs, Fs, [], Names).

pgp_fname_all([], _, Names, Names).
pgp_fname_all([F|Fs], All, Acc, Names) :-
    findall(N, member(_-N, Acc), Taken0),
    subtract(All, [F], Others),
    append(Others, Taken0, Taken),
    pgp_free(F, Taken, N),
    append(Acc, [F-N], Acc1),
    pgp_fname_all(Fs, All, Acc1, Names).

%% Name, or Name with `_' after it until it is no reserved word and none of
%% Taken.
pgp_free(Name, Taken, Free) :-
    (   ( pgp_reserved(Name) ; memberchk(Name, Taken) )
    ->  atom_concat(Name, '_', Name1),
        pgp_free(Name1, Taken, Free)
    ;   Free = Name
    ).

%% Python's keywords and soft keywords, and the names the written module
%% calls: a function or a variable of one of them would hide it.
pgp_reserved(N) :-
    memberchk(N, [and, as, assert, async, await, break, class, continue, def,
                  del, elif, else, except, finally, for, from, global, if,
                  import, in, is, lambda, nonlocal, not, or, pass, raise,
                  return, try, while, with, yield,
                  match, case, type,
                  abs, float, int, math, super, len, str, chr, ord, list]).

%% The Python name of each parameter and variable of a function: free of
%% the reserved words, of every function's Python name and of each other.
pgp_vnames(Ps, Body, FNames, VNames) :-
    findall(P, member(param(P, _), Ps), PNs),
    pgp_assigned(Body, [], As),
    subtract(As, PNs, As1),
    append(PNs, As1, Ns),
    findall(PN, member(_-PN, FNames), FPy),
    pgp_vname_all(Ns, Ns, FPy, [], VNames).

pgp_vname_all([], _, _, VNames, VNames).
pgp_vname_all([V|Vs], All, FPy, Acc, VNames) :-
    findall(N, member(_-N, Acc), Chosen),
    subtract(All, [V], Others),
    append([FPy, Others, Chosen], Taken),
    pgp_free(V, Taken, N),
    append(Acc, [V-N], Acc1),
    pgp_vname_all(Vs, All, FPy, Acc1, VNames).

%% The variables a body assigns, each once, in the order first met.
pgp_assigned([], Acc, Acc).
pgp_assigned([S|Ss], Acc0, Acc) :-
    pgp_assigned1(S, Acc0, Acc1),
    pgp_assigned(Ss, Acc1, Acc).

pgp_assigned1(assign(V, _), Acc0, Acc) :- !,
    ( memberchk(V, Acc0) -> Acc = Acc0 ; append(Acc0, [V], Acc) ).
pgp_assigned1(if(_, Th, El), Acc0, Acc) :- !,
    pgp_assigned(Th, Acc0, Acc1),
    pgp_assigned(El, Acc1, Acc).
pgp_assigned1(while(_, B), Acc0, Acc) :- !,
    pgp_assigned(B, Acc0, Acc).
pgp_assigned1(_, Acc, Acc).

%% ---- the module's head --------------------------------------------------------------

pgp_prelude(Name, Lines) :-
    format(atom(L1), '# ~w.py -- written by the reasoning library\'s Python writer', [Name]),
    Lines = [L1,
             '# (coding/compiler/python.pl) from the program IR. Change the IR, not',
             '# this file.',
             '#',
             '# An int is a 64-bit integer: a result past it raises',
             '# ProgramError(\'int_overflow\'). A float that is not finite raises',
             '# ProgramError(\'float_overflow\'). quot truncates toward zero and rem',
             '# has the sign of its left side; a division by zero raises',
             '# ProgramError(\'zero_division\'). An int beside a float is made a',
             '# float first.',
             '',
             'import math',
             '',
             '',
             'class ProgramError(Exception):',
             '    """An error the program raises; kind is its name."""',
             '',
             '    def __init__(self, kind):',
             '        super().__init__(kind)',
             '        self.kind = kind',
             '',
             '',
             'def _i(v):',
             '    if v < -9223372036854775808 or v > 9223372036854775807:',
             '        raise ProgramError(\'int_overflow\')',
             '    return v',
             '',
             '',
             'def _f(v):',
             '    if math.isinf(v) or math.isnan(v):',
             '        raise ProgramError(\'float_overflow\')',
             '    return v',
             '',
             '',
             'def _div(a, b):',
             '    if b == 0:',
             '        raise ProgramError(\'zero_division\')',
             '    return _f(a / b)',
             '',
             '',
             'def _quot(a, b):',
             '    if b == 0:',
             '        raise ProgramError(\'zero_division\')',
             '    q = abs(a) // abs(b)',
             '    return _i(q if (a < 0) == (b < 0) else -q)',
             '',
             '',
             'def _rem(a, b):',
             '    if b == 0:',
             '        raise ProgramError(\'zero_division\')',
             '    r = abs(a) % abs(b)',
             '    return -r if a < 0 else r',
             '',
             '',
             'def _trunc(x):',
             '    return _i(int(x))'].

%% The string helpers, for a program with a string in it.
pgp_string_helpers(
    ['',
     '',
     'def _code(s, i):',
     '    if i < 0 or i >= len(s):',
     '        raise ProgramError(\'index_error\')',
     '    return ord(s[i])',
     '',
     '',
     'def _slice(s, i, j):',
     '    if i < 0 or i > j or j > len(s):',
     '        raise ProgramError(\'index_error\')',
     '    return s[i:j]',
     '',
     '',
     'def _char(n):',
     '    if n < 1 or n > 0x10FFFF or 0xD800 <= n <= 0xDFFF:',
     '        raise ProgramError(\'invalid_code\')',
     '    return chr(n)',
     '',
     '',
     'def _parse(s):',
     '    neg = s[:1] == \'-\'',
     '    d = s[1:] if neg else s',
     '    if d == \'\':',
     '        raise ProgramError(\'not_a_number\')',
     '    for c in d:',
     '        if c < \'0\' or c > \'9\':',
     '            raise ProgramError(\'not_a_number\')',
     '    t = d.lstrip(\'0\') or \'0\'',
     '    if len(t) > 19:',
     '        raise ProgramError(\'int_overflow\')',
     '    return _i(-int(t) if neg else int(t))']).

%% The list helpers, for a program with a list in it.
pgp_list_helpers(
    ['',
     '',
     'def _get(l, i):',
     '    if i < 0 or i >= len(l):',
     '        raise ProgramError(\'index_error\')',
     '    return l[i]',
     '',
     '',
     'def _set(l, i, v):',
     '    if i < 0 or i >= len(l):',
     '        raise ProgramError(\'index_error\')',
     '    return l[:i] + [v] + l[i + 1:]',
     '',
     '',
     'def _insert(l, i, v):',
     '    if i < 0 or i > len(l):',
     '        raise ProgramError(\'index_error\')',
     '    return l[:i] + [v] + l[i:]',
     '',
     '',
     'def _remove(l, i):',
     '    if i < 0 or i >= len(l):',
     '        raise ProgramError(\'index_error\')',
     '    return l[:i] + l[i + 1:]',
     '',
     '',
     'def _sublist(l, i, j):',
     '    if i < 0 or i > j or j > len(l):',
     '        raise ProgramError(\'index_error\')',
     '    return l[i:j]',
     '',
     '',
     'def _set_in(l, i, v):',
     '    if i < 0 or i >= len(l):',
     '        raise ProgramError(\'index_error\')',
     '    l[i] = v',
     '    return l',
     '',
     '',
     'def _insert_in(l, i, v):',
     '    if i < 0 or i > len(l):',
     '        raise ProgramError(\'index_error\')',
     '    l.insert(i, v)',
     '    return l',
     '',
     '',
     'def _remove_in(l, i):',
     '    if i < 0 or i >= len(l):',
     '        raise ProgramError(\'index_error\')',
     '    del l[i]',
     '    return l']).

%% ---- functions ----------------------------------------------------------------------

pgp_functions([], _, _, []).
pgp_functions([function(F, Ps, T, Body)|Ds], Program, FNames, Lines) :-
    memberchk(F-PyF, FNames),
    pgp_vnames(Ps, Body, FNames, VNames),
    findall(A, ( member(param(P, PT), Ps), memberchk(P-PyP, VNames), pgp_hint(PT, H),
                 format(atom(A), '~w: ~w', [PyP, H]) ), As),
    atomic_list_concat(As, ', ', ArgText),
    pgp_hint(T, TH),
    findall(P-PT, member(param(P, PT), Ps), Env0),
    Ctx = x(Program, FNames, VNames, T),
    pgp_stmts(Body, Ctx, Env0, _, 4, BodyLines, []),
    pgp_functions(Ds, Program, FNames, Rest),
    nb_getval('$pgp_own', Consumed),
    (   memberchk(F-Ks, Consumed)
    ->  pgp_own_name(PyF, OwnF),
        format(atom(OwnHead), 'def ~w(~w) -> ~w:', [OwnF, ArgText, TH]),
        findall(X, ( nth1(K, Ps, param(P, _)), memberchk(P-PyP, VNames),
                     (   memberchk(K, Ks) -> format(atom(X), 'list(~w)', [PyP]) ; X = PyP ) ),
                Xs),
        atomic_list_concat(Xs, ', ', CallText),
        format(atom(Head), 'def ~w(~w) -> ~w:', [PyF, ArgText, TH]),
        format(atom(Wrap), '    return ~w(~w)', [OwnF, CallText]),
        append(['', '', OwnHead|BodyLines], ['', '', Head, Wrap|Rest], Lines)
    ;   format(atom(Head), 'def ~w(~w) -> ~w:', [PyF, ArgText, TH]),
        append(['', '', Head|BodyLines], Rest, Lines)
    ).

%% The function that changes the lists of a function's parameters in
%% place: the function the program's own calls call; the function of the
%% program's name copies those lists and calls it.
pgp_own_name(PyF, OwnF) :-
    atom_concat('_own_', PyF, OwnF).

pgp_hint(int, int).
pgp_hint(float, float).
pgp_hint(bool, bool).
pgp_hint(string, str).
pgp_hint(list(T), H) :- pgp_hint(T, HT), format(atom(H), 'list[~w]', [HT]).
pgp_hint(none, 'None').

%% ---- statements ---------------------------------------------------------------------
%%
%% pgp_stmts(+Stmts, +Ctx, +Env0, -Env, +Indent, -Lines, ?Tail): Env the
%% Name-Type of the variables defined, as the check defines them.

pgp_stmts([], _, Env, Env, _, L, L).
pgp_stmts([S|Ss], Ctx, Env0, Env, Ind, L0, L) :-
    pgp_stmt(S, Ctx, Env0, Env1, Ind, L0, L1),
    pgp_stmts(Ss, Ctx, Env1, Env, Ind, L1, L).

pgp_stmt(assign(V, E), Ctx, Env0, Env, Ind, [Line|L], L) :-
    pgp_expr(E, Ctx, Env0, D, TE),
    (   memberchk(V-TV, Env0)
    ->  Env = Env0
    ;   TV = TE, Env = [V-TE|Env0]
    ),
    pgp_convert(D, TE, TV, D1),
    pgp_text(D1, 0, X),
    pgp_vname(Ctx, V, PyV),
    pgp_line(Ind, Line, '~w = ~w', [PyV, X]).
pgp_stmt(return(E), Ctx, Env, Env, Ind, [Line|L], L) :-
    Ctx = x(_, _, _, T),
    pgp_expr(E, Ctx, Env, D, TE),
    pgp_convert(D, TE, T, D1),
    pgp_text(D1, 0, X),
    pgp_line(Ind, Line, 'return ~w', [X]).
pgp_stmt(return, _, Env, Env, Ind, [Line|L], L) :-
    pgp_line(Ind, Line, 'return', []).
pgp_stmt(raise(K), _, Env, Env, Ind, [Line|L], L) :-
    pgp_pystr(K, Q),
    pgp_line(Ind, Line, 'raise ProgramError(~w)', [Q]).
pgp_stmt(do(call(G, As)), Ctx, Env, Env, Ind, [Line|L], L) :-
    pgp_expr(call(G, As), Ctx, Env, D, _),
    pgp_text(D, 0, X),
    pgp_line(Ind, Line, '~w', [X]).
pgp_stmt(if(C, Th, El), Ctx, Env0, Env, Ind, L0, L) :-
    pgp_cond(C, Ctx, Env0, X),
    pgp_line(Ind, Line, 'if ~w:', [X]),
    L0 = [Line|L1],
    pgp_branch(Th, Ctx, Env0, EnvTh, Ind, L1, L2),
    pgp_else(El, Ctx, Env0, EnvEl, Ind, L2, L),
    pgp_meet(Th, EnvTh, El, EnvEl, Env0, Env).
pgp_stmt(while(C, B), Ctx, Env, Env, Ind, L0, L) :-
    pgp_cond(C, Ctx, Env, X),
    pgp_line(Ind, Line, 'while ~w:', [X]),
    L0 = [Line|L1],
    pgp_branch(B, Ctx, Env, _, Ind, L1, L).

%% A branch's statements one level in; `pass' for none.
pgp_branch([], _, Env, Env, Ind, [Line|L], L) :- !,
    I1 is Ind + 4,
    pgp_line(I1, Line, 'pass', []).
pgp_branch(Ss, Ctx, Env0, Env, Ind, L0, L) :-
    I1 is Ind + 4,
    pgp_stmts(Ss, Ctx, Env0, Env, I1, L0, L).

%% An else that is one if is an elif.
pgp_else([], _, Env, Env, _, L, L) :- !.
pgp_else([if(C, Th, El)], Ctx, Env0, Env, Ind, [Line|L1], L) :- !,
    pgp_cond(C, Ctx, Env0, X),
    pgp_line(Ind, Line, 'elif ~w:', [X]),
    pgp_branch(Th, Ctx, Env0, EnvTh, Ind, L1, L2),
    pgp_else(El, Ctx, Env0, EnvEl, Ind, L2, L),
    pgp_meet(Th, EnvTh, El, EnvEl, Env0, Env).
pgp_else(El, Ctx, Env0, Env, Ind, [Line|L1], L) :-
    pgp_line(Ind, Line, 'else:', []),
    pgp_branch(El, Ctx, Env0, Env, Ind, L1, L).

%% What is defined after an if: a branch that ends defines nothing after
%% it; else the variables both branches define.
pgp_meet(Th, EnvTh, El, EnvEl, Env0, Env) :-
    (   Th \== [], program_ends(Th) -> Env = EnvEl
    ;   El \== [], program_ends(El) -> Env = EnvTh
    ;   findall(V-T, ( member(V-T, EnvTh), memberchk(V-_, EnvEl) ), Both),
        pgp_union(Both, Env0, Env)
    ).

pgp_union([], Env, Env).
pgp_union([V-T|Vs], Env0, Env) :-
    (   memberchk(V-_, Env0) -> Env1 = Env0 ; Env1 = [V-T|Env0] ),
    pgp_union(Vs, Env1, Env).

pgp_line(Ind, Line, Fmt, Args) :-
    format(atom(Text), Fmt, Args),
    length(Sp, Ind),
    maplist(=(0' ), Sp),
    atom_codes(Pad, Sp),
    atom_concat(Pad, Text, Line).

pgp_vname(x(_, _, VNames, _), V, PyV) :-
    memberchk(V-PyV, VNames).

%% A Python string of an atom, in single quotes.
pgp_pystr(A, Q) :-
    atom_codes(A, Cs),
    pgp_escape(Cs, Es),
    atom_codes(Body, Es),
    atomic_list_concat(['\'', Body, '\''], Q).

pgp_escape([], []).
pgp_escape([C|Cs], Out) :-
    (   C =:= 0'\\ -> Out = [0'\\, 0'\\|Rest]
    ;   C =:= 0'' -> Out = [0'\\, 0''|Rest]
    ;   Out = [C|Rest]
    ),
    pgp_escape(Cs, Rest).

%% ---- expressions --------------------------------------------------------------------
%%
%% An expression is d(Prec, Text): Text binds as tightly as Prec, one of
%% Python's levels -- 1 or, 2 and, 3 not, 4 a comparison, 5 + and -, 6 *,
%% 7 a unary minus, 9 a name, a literal or a call.

pgp_cond(C, Ctx, Env, X) :-
    pgp_expr(C, Ctx, Env, D, _),
    pgp_text(D, 0, X).

%% The text of D where an operand of at least Min stands.
pgp_text(d(P, T), Min, X) :-
    (   P >= Min -> X = T ; format(atom(X), '(~w)', [T]) ).

pgp_expr(int(N), _, _, d(P, T), int) :-
    format(atom(T), '~w', [N]),
    ( N < 0 -> P = 7 ; P = 9 ).
pgp_expr(float(F), _, _, d(P, T), float) :-
    format(atom(T), '~w', [F]),
    ( sub_atom(T, 0, 1, _, '-') -> P = 7 ; P = 9 ).
pgp_expr(bool(true), _, _, d(9, 'True'), bool).
pgp_expr(bool(false), _, _, d(9, 'False'), bool).
pgp_expr(string(S), _, _, d(9, T), string) :-
    pgp_string_literal(S, T).
pgp_expr(slice(S, I, J), Ctx, Env, d(9, T), string) :-
    pgp_expr(S, Ctx, Env, DS, _),
    pgp_expr(I, Ctx, Env, DI, _),
    pgp_expr(J, Ctx, Env, DJ, _),
    pgp_text(DS, 0, XS), pgp_text(DI, 0, XI), pgp_text(DJ, 0, XJ),
    format(atom(T), '_slice(~w, ~w, ~w)', [XS, XI, XJ]).
pgp_expr(list(ET, Items), Ctx, Env, d(9, T), list(ET)) :-
    length(Items, N), length(Ts, N), maplist(=(ET), Ts),
    pgp_args(Items, Ts, Ctx, Env, Xs),
    atomic_list_concat(Xs, ', ', In),
    format(atom(T), '[~w]', [In]).
pgp_expr(get(L, I), Ctx, Env, d(9, T), ET) :-
    pgp_list_args(L, [I], [int], Ctx, Env, ET, Xs),
    atomic_list_concat(Xs, ', ', In),
    format(atom(T), '_get(~w)', [In]).
pgp_expr(set(L, I, V), Ctx, Env, d(9, T), list(ET)) :-
    pgp_list_args(L, [I, V], [int, ET], Ctx, Env, ET, Xs),
    atomic_list_concat(Xs, ', ', In),
    format(atom(T), '_set(~w)', [In]).
pgp_expr(insert(L, I, V), Ctx, Env, d(9, T), list(ET)) :-
    pgp_list_args(L, [I, V], [int, ET], Ctx, Env, ET, Xs),
    atomic_list_concat(Xs, ', ', In),
    format(atom(T), '_insert(~w)', [In]).
pgp_expr(remove(L, I), Ctx, Env, d(9, T), list(ET)) :-
    pgp_list_args(L, [I], [int], Ctx, Env, ET, Xs),
    atomic_list_concat(Xs, ', ', In),
    format(atom(T), '_remove(~w)', [In]).
pgp_expr(sublist(L, I, J), Ctx, Env, d(9, T), list(ET)) :-
    pgp_list_args(L, [I, J], [int, int], Ctx, Env, ET, Xs),
    atomic_list_concat(Xs, ', ', In),
    format(atom(T), '_sublist(~w)', [In]).
pgp_expr(set_in(L, I, V), Ctx, Env, d(9, T), list(ET)) :-
    pgp_list_args(L, [I, V], [int, ET], Ctx, Env, ET, Xs),
    atomic_list_concat(Xs, ', ', In),
    format(atom(T), '_set_in(~w)', [In]).
pgp_expr(insert_in(L, I, V), Ctx, Env, d(9, T), list(ET)) :-
    pgp_list_args(L, [I, V], [int, ET], Ctx, Env, ET, Xs),
    atomic_list_concat(Xs, ', ', In),
    format(atom(T), '_insert_in(~w)', [In]).
pgp_expr(remove_in(L, I), Ctx, Env, d(9, T), list(ET)) :-
    pgp_list_args(L, [I], [int], Ctx, Env, ET, Xs),
    atomic_list_concat(Xs, ', ', In),
    format(atom(T), '_remove_in(~w)', [In]).
pgp_expr(copy(L), Ctx, Env, d(9, T), list(ET)) :-
    pgp_expr(L, Ctx, Env, DL, list(ET)),
    pgp_text(DL, 0, XL),
    format(atom(T), 'list(~w)', [XL]).
pgp_expr(lend(L), Ctx, Env, D, T) :-
    pgp_expr(copy(L), Ctx, Env, D, T).
pgp_expr(var(V), Ctx, Env, d(9, PyV), T) :-
    memberchk(V-T, Env),
    pgp_vname(Ctx, V, PyV).
pgp_expr(call(G, As), Ctx, Env, d(9, T), RT) :-
    Ctx = x(Program, FNames, _, _),
    once(program_signature(Program, G, PTs, RT)),
    memberchk(G-PyG0, FNames),
    nb_getval('$pgp_own', Consumed),
    (   memberchk(G-_, Consumed) -> pgp_own_name(PyG0, PyG) ; PyG = PyG0 ),
    pgp_args(As, PTs, Ctx, Env, Xs),
    atomic_list_concat(Xs, ', ', ArgText),
    format(atom(T), '~w(~w)', [PyG, ArgText]).
pgp_expr(binary(Op, A, B), Ctx, Env, D, T) :-
    pgp_expr(A, Ctx, Env, DA, TA),
    pgp_expr(B, Ctx, Env, DB, TB),
    pgp_binary(Op, DA, TA, DB, TB, D, T).
pgp_expr(unary(Op, A), Ctx, Env, D, T) :-
    pgp_expr(A, Ctx, Env, DA, TA),
    pgp_unary(Op, DA, TA, D, T).

%% A list construct's operands: the list first, its element type ET
%% taken from it, then the others, each made the type it goes to.
pgp_list_args(L, Others, Types, Ctx, Env, ET, [XL|Xs]) :-
    pgp_expr(L, Ctx, Env, DL, list(ET)),
    pgp_text(DL, 0, XL),
    pgp_args(Others, Types, Ctx, Env, Xs).

pgp_args([], [], _, _, []).
pgp_args([A|As], [PT|PTs], Ctx, Env, [X|Xs]) :-
    pgp_expr(A, Ctx, Env, D, TA),
    pgp_convert(D, TA, PT, D1),
    pgp_text(D1, 0, X),
    pgp_args(As, PTs, Ctx, Env, Xs).

%% An int made a float where a float goes; anything else as it is.
pgp_convert(D, int, float, d(9, T)) :- !,
    pgp_text(D, 0, X),
    format(atom(T), 'float(~w)', [X]).
pgp_convert(D, _, _, D).

%% The type two numbers are taken as: int for two ints, else float.
pgp_numtype(int, int, int) :- !.
pgp_numtype(_, _, float).

pgp_binary(Op, DA, TA, DB, TB, d(9, T), RT) :-
    pgp_arith(Op, Sym), !,
    pgp_numtype(TA, TB, RT),
    pgp_convert(DA, TA, RT, CA),
    pgp_convert(DB, TB, RT, CB),
    (   Sym == '*'
    ->  pgp_text(CA, 6, XA), pgp_text(CB, 7, XB)
    ;   pgp_text(CA, 5, XA), pgp_text(CB, 6, XB)
    ),
    ( RT == int -> W = '_i' ; W = '_f' ),
    format(atom(T), '~w(~w ~w ~w)', [W, XA, Sym, XB]).
pgp_binary(div, DA, TA, DB, TB, d(9, T), float) :- !,
    pgp_convert(DA, TA, float, CA),
    pgp_convert(DB, TB, float, CB),
    pgp_text(CA, 0, XA),
    pgp_text(CB, 0, XB),
    format(atom(T), '_div(~w, ~w)', [XA, XB]).
pgp_binary(quot, DA, _, DB, _, d(9, T), int) :- !,
    pgp_text(DA, 0, XA),
    pgp_text(DB, 0, XB),
    format(atom(T), '_quot(~w, ~w)', [XA, XB]).
pgp_binary(rem, DA, _, DB, _, d(9, T), int) :- !,
    pgp_text(DA, 0, XA),
    pgp_text(DB, 0, XB),
    format(atom(T), '_rem(~w, ~w)', [XA, XB]).
pgp_binary(concat, DA, TA, DB, _, d(5, T), TA) :- !,
    pgp_text(DA, 5, XA),
    pgp_text(DB, 6, XB),
    format(atom(T), '~w + ~w', [XA, XB]).
pgp_binary(code_at, DA, _, DB, _, d(9, T), int) :- !,
    pgp_text(DA, 0, XA),
    pgp_text(DB, 0, XB),
    format(atom(T), '_code(~w, ~w)', [XA, XB]).
pgp_binary(Op, DA, TA, DB, TB, d(4, T), bool) :-
    pgp_compare(Op, Sym), !,
    (   ( memberchk(TA, [bool, string]) ; TA = list(_) )
    ->  CA = DA, CB = DB
    ;   pgp_numtype(TA, TB, NT),
        pgp_convert(DA, TA, NT, CA),
        pgp_convert(DB, TB, NT, CB)
    ),
    pgp_text(CA, 5, XA),
    pgp_text(CB, 5, XB),
    format(atom(T), '~w ~w ~w', [XA, Sym, XB]).
pgp_binary(and, DA, _, DB, _, d(2, T), bool) :- !,
    pgp_text(DA, 2, XA),
    pgp_text(DB, 3, XB),
    format(atom(T), '~w and ~w', [XA, XB]).
pgp_binary(or, DA, _, DB, _, d(1, T), bool) :-
    pgp_text(DA, 1, XA),
    pgp_text(DB, 2, XB),
    format(atom(T), '~w or ~w', [XA, XB]).

pgp_arith(add, '+').
pgp_arith(sub, '-').
pgp_arith(mul, '*').

pgp_compare(eq, '==').
pgp_compare(ne, '!=').
pgp_compare(lt, '<').
pgp_compare(le, '<=').
pgp_compare(gt, '>').
pgp_compare(ge, '>=').

pgp_unary(neg, DA, int, d(9, T), int) :- !,
    pgp_minus(DA, M),
    format(atom(T), '_i(~w)', [M]).
pgp_unary(neg, DA, float, d(7, M), float) :- !,
    pgp_minus(DA, M).
pgp_unary(abs, DA, int, d(9, T), int) :- !,
    pgp_text(DA, 0, X),
    format(atom(T), '_i(abs(~w))', [X]).
pgp_unary(abs, DA, float, d(9, T), float) :- !,
    pgp_text(DA, 0, X),
    format(atom(T), 'abs(~w)', [X]).
pgp_unary(not, DA, bool, d(3, T), bool) :- !,
    pgp_text(DA, 3, X),
    format(atom(T), 'not ~w', [X]).
pgp_unary(float, DA, TA, D, float) :- !,
    pgp_convert(DA, TA, float, D).
pgp_unary(trunc, DA, int, DA, int) :- !.
pgp_unary(trunc, DA, float, d(9, T), int) :- !,
    pgp_text(DA, 0, X),
    format(atom(T), '_trunc(~w)', [X]).
pgp_unary(Op, DA, _, d(9, T), RT) :-
    pgp_string_fn(Op, Fn, RT),
    pgp_text(DA, 0, X),
    format(atom(T), '~w(~w)', [Fn, X]).

pgp_string_fn(len, len, int).
pgp_string_fn(char, '_char', string).
pgp_string_fn(str, str, string).
pgp_string_fn(parse, '_parse', int).

%% A Python literal of a string: printable ASCII as it is (a quote and a
%% backslash escaped), each other code point as \xHH, \uHHHH or
%% \UHHHHHHHH.
pgp_string_literal(S, T) :-
    string_codes(S, Cs),
    phrase(pgp_lit_codes(Cs), Out),
    atom_codes(Body, Out),
    atomic_list_concat(['\'', Body, '\''], T).

pgp_lit_codes([]) --> [].
pgp_lit_codes([C|Cs]) --> pgp_lit_code(C), pgp_lit_codes(Cs).

pgp_lit_code(0'\\) --> !, "\\\\".
pgp_lit_code(0'') --> !, "\\'".
pgp_lit_code(C) --> { C >= 32, C =< 126 }, !, [C].
pgp_lit_code(C) -->
    {   C < 256 -> format(codes(H), '\\x~|~`0t~16r~2+', [C])
    ;   C < 65536 -> format(codes(H), '\\u~|~`0t~16r~4+', [C])
    ;   format(codes(H), '\\U~|~`0t~16r~8+', [C])
    },
    H.

%% -X, with X bracketed where it is not a name, a literal or a call, or
%% where its text begins with a minus.
pgp_minus(D, M) :-
    pgp_text(D, 9, X),
    (   sub_atom(X, 0, 1, _, '-')
    ->  format(atom(M), '-(~w)', [X])
    ;   format(atom(M), '-~w', [X])
    ).

%% ---- the driver ---------------------------------------------------------------------

program_python_driver(Program, File, Calls, Text) :-
    Program = program(Name, Defs),
    pgp_fnames(Defs, FNames),
    with_output_to(atom(Text), pgp_driver(Program, Name, FNames, File, Calls)).

pgp_driver(Program, Name, FNames, File, Calls) :-
    format("# The cases of ~w, written by coding/compiler/python.pl.~n~n", [File]),
    format("import importlib.machinery~nimport importlib.util~nimport os~nimport sys~n~n", []),
    format("_here = os.path.dirname(os.path.abspath(__file__))~n", []),
    pgp_pystr(Name, QName),
    pgp_pystr(File, QFile),
    % the loader is named: Python finds none for a file with no .py at its end
    format("_path = os.path.join(_here, ~w)~n", [QFile]),
    format("_spec = importlib.util.spec_from_file_location(~w, _path, loader=importlib.machinery.SourceFileLoader(~w, _path))~n", [QName, QName]),
    % a module that is being read stands in sys.modules, as import puts it
    % there (a dataclass of it asks); a standard module of its name stays
    format("_m = importlib.util.module_from_spec(_spec)~nsys.modules.setdefault(_spec.name, _m)~n_spec.loader.exec_module(_m)~n~n~n", []),
    format("def _pl(v):~n", []),
    format("    if v is None:~n        return 'none'~n", []),
    format("    if isinstance(v, str):~n", []),
    format("        return '\"' + ''.join(c if ' ' <= c <= '~~' and c not in '\"\\\\' else '\\\\x%X\\\\' % ord(c) for c in v) + '\"'~n", []),
    format("    if isinstance(v, list):~n        return '[' + ','.join(_pl(x) for x in v) + ']'~n", []),
    format("    if isinstance(v, bool):~n        return 'true' if v else 'false'~n", []),
    format("    if isinstance(v, int):~n        return str(v)~n", []),
    format("    r = repr(v)~n", []),
    format("    if 'e' in r:~n        m, e = r.split('e')~n", []),
    format("        if '.' not in m:~n            m += '.0'~n", []),
    format("        return m + 'e' + e~n", []),
    format("    return r~n~n~n", []),
    format("def _q(s):~n    return \"'\" + s.replace('\\\\', '\\\\\\\\').replace(\"'\", \"\\\\'\") + \"'\"~n~n~n", []),
    format("def _run(i, f, args):~n", []),
    format("    try:~n        o = 'value(' + _pl(f(*args)) + ')'~n", []),
    format("    except _m.ProgramError as e:~n        o = 'raised(' + _q(e.kind) + ')'~n", []),
    format("    except Exception as e:~n        o = 'error(' + _q(type(e).__name__) + ')'~n", []),
    format("    print('case(%d, %s)' % (i, o))~n~n~n", []),
    %% a call that the program has no function for is not written
    forall(( member(Id-call(F, Args), Calls),
             once(program_signature(Program, F, PTs, _)),
             memberchk(F-PyF, FNames),
             once(maplist(pgp_literal, PTs, Args, Xs)) ),
           (   (   Xs = [X1] -> format(atom(Tuple), '(~w,)', [X1])
               ;   atomic_list_concat(Xs, ', ', In), format(atom(Tuple), '(~w)', [In])
               ),
               format("_run(~w, _m.~w, ~w)~n", [Id, PyF, Tuple])
           )).

%% A call's argument as a Python literal of its parameter's type.
pgp_literal(float, A, X) :- integer(A), !, F is float(A), format(atom(X), '~w', [F]).
pgp_literal(bool, true, 'True') :- !.
pgp_literal(bool, false, 'False') :- !.
pgp_literal(string, S, X) :- !, pgp_string_literal(S, X).
pgp_literal(list(T), L, X) :- !,
    maplist(pgp_literal(T), L, Xs),
    atomic_list_concat(Xs, ', ', In),
    format(atom(X), '[~w]', [In]).
pgp_literal(_, A, X) :- format(atom(X), '~w', [A]).

%% coding/compiler/cocolog.pl -- the program IR written as Cocolog.
%%
%%     program_cocolog(+Program, -Text)
%%     program_cocolog_driver(+Program, +ProgramFile, +Calls, -Text)
%%     program_cocolog_name(+Program, +Function, -Name)
%%
%% program_cocolog/2 writes a checked program (coding/ir/program.pl) as
%% the text of a Cocolog file. No model writes any of it: each construct
%% is written by a rule here, and the rules keep the IR's meaning.
%%
%%   - A FUNCTION IS A PREDICATE whose last argument is its value:
%%     add(a, b) is add(A, B, Return). A name Cocolog already has for that
%%     arity -- a builtin, a library predicate, a helper of a library
%%     every process reads -- takes a `_' after it (program_cocolog_name/3
%%     says which: remainder is remainder_, for dcg_basics' remainder//1).
%%   - AN ASSIGNMENT IS A NEW VARIABLE: the second value of `result' is
%%     Result__1. A value that is a variable or a constant is no goal at
%%     all, only the name of that value.
%%   - A LOOP IS A PREDICATE of its own, Name__N, whose arguments are the
%%     variables the loop and what follows it read: the condition, then the
%%     body and a call of itself, else what follows the loop. An if whose
%%     branches both go on is a predicate of its own for what follows it
%%     (the two branches meet there); an if one of whose branches returns
%%     or raises is one if-then-else with what follows in the other branch.
%%   - THE IR'S ARITHMETIC IS COCOLOG'S, with three things said in the
%%     code: a division makes both sides floats (`/' of two integers is an
%%     integer where it is exact), an int beside a float is made a float,
%%     and a division by zero is checked before it, unless the code before
%%     it says the divisor is not zero. Cocolog's integers are 64 bits and
%%     raise evaluation_error(int_overflow) past them, and a float that is
%%     not finite raises evaluation_error(float_overflow), as the IR says.
%%   - ORDER: Cocolog evaluates an arithmetic term's arguments from the
%%     last, and the IR from the first. So a left operand that can raise is
%%     evaluated into a variable of its own before a right operand that
%%     can raise too, and before the call or the check the right one needs.
%%   - A RAISE IS throw(program_error(Kind)).
%%   - A STRING IS A Cocolog string (since 2.6.0): the file of a program
%%     with a string in it sets double_quotes to string, so a literal
%%     "..." is one, and its index counts characters, which are the IR's
%%     code points. string_length/2, string_concat/3 and the standard
%%     order (==, @<) are the IR's len, concat and comparisons; code_at,
%%     slice, char, str and parse are helpers the writer adds at the end
%%     of such a file (code_at__/3, slice__/4, char__/2, str__/2,
%%     parse__/2), which raise index_error, invalid_code and not_a_number
%%     where the IR does and Cocolog's own predicates would fail or take
%%     another text.
%%   - A LIST IS A Cocolog list (since 2.7.0). length/2 is the IR's len;
%%     get, set, insert, remove, sublist and concat are helpers the writer
%%     adds at the end of such a file (get__/3, set__/4, insert__/4,
%%     remove__/3, sublist__/4, lconcat__/3), which raise index_error
%%     where the IR does and nth0/3 would fail. Two lists are compared by
%%     ==, or by leq__/2 where a float is in them (== tells 0.0 from -0.0,
%%     which the IR's eq does not). Since 2.22.0 a list no other variable
%%     can reach is changed in place (coding/ir/owned.pl): set_in__/4,
%%     insert_in__/4 and remove_in__/3 change its cells by setarg/3, so
%%     each list the other helpers make shares no cell with another
%%     (through 2.21.0 set__/4 kept the tail of its list, and append/3 its
%%     second list). A function that changes the list of a parameter is
%%     Name__own, which the program's own calls call; Name copies that
%%     list (copy__/2) and calls it. get still walks the list (an index is
%%     no place in a Prolog list).
%%
%% program_cocolog_driver/4 writes a file that loads the program file and
%% runs Calls, each Id-call(Function, Args), printing one line a call,
%% case(Id, Outcome), Outcome value(V), raised(Kind), failed or error(E),
%% as coding/compiler/run.pl reads it.

:- use_module('coding/ir/program.pl').

program_cocolog(Program, Text) :-
    pgk_valid(Program),
    Program = program(Name, Defs),
    pgk_names(Defs, Names),
    program_owned(Program, owned(_, ODefs, Consumed)),
    nb_setval('$pgk_own', Consumed),
    with_output_to(atom(Text), pgk_file(Program, Name, ODefs, Names)).

pgk_valid(Program) :-
    program_check(Program, Errors),
    (   Errors == []
    ->  true
    ;   throw(error(invalid_program(Errors), program_cocolog/2))
    ).

program_cocolog_name(program(_, Defs), F, Name) :-
    pgk_names(Defs, Names),
    memberchk(F-Name, Names).

%% ---- names ------------------------------------------------------------------------

pgk_names(Defs, Names) :-
    findall(F-Name,
            ( member(function(F, Ps, _, _), Defs),
              length(Ps, N), A is N + 1,
              pgk_free_name(F, A, F, Defs, Name) ),
            Names).

pgk_free_name(Name0, A, F, Defs, Name) :-
    (   pgk_taken(Name0, A, F, Defs)
    ->  atom_concat(Name0, '_', Name1),
        pgk_free_name(Name1, A, F, Defs, Name)
    ;   Name = Name0
    ).

pgk_taken(Name, A, _, _) :-
    functor(H, Name, A),
    (   predicate_property(H, built_in)
    ;   predicate_property(H, imported_from(_))
    ;   pgk_hidden(H)
    ),
    !.
pgk_taken(Name, A, F, Defs) :-
    Name \== F,
    member(function(Name, Ps, _, _), Defs),
    length(Ps, N), A =:= N + 1,
    !.

%% A helper of a library every process reads at its start, which the
%% user's view does not show (dcg_basics' remainder//1 is remainder/3):
%% it has clauses and no property at all. A program's own predicate --
%% this library's, or a written program consulted here -- has properties,
%% so what the writer names does not depend on what is loaded beside it.
%% A predicate written in C refuses clause/2: taken too.
pgk_hidden(H) :-
    catch(( clause(H, _), \+ predicate_property(H, _) ),
          error(permission_error(access, private_procedure, _), _),
          true),
    !.

%% A variable's name: the IR name with a capital, then Name__1, Name__2 for
%% the later values of it. A temporary is Base__N from 1.
pgk_capital(Name, Cap) :-
    atom_codes(Name, [C|Cs]),
    (   C >= 0'a, C =< 0'z -> U is C - 32 ; U = C ),
    atom_codes(Cap, [U|Cs]).

pgk_fresh(Base, Var, sc(U0, V0), sc([Name|U0], [Name=Var|V0])) :-
    (   memberchk(Base, U0) -> pgk_suffix(Base, 1, U0, Name) ; Name = Base ).

pgk_temp(Base, Var, sc(U0, V0), sc([Name|U0], [Name=Var|V0])) :-
    pgk_suffix(Base, 1, U0, Name).

pgk_suffix(Base, K, U, Name) :-
    format(atom(Try), '~w__~w', [Base, K]),
    (   memberchk(Try, U) -> K1 is K + 1, pgk_suffix(Base, K1, U, Name) ; Name = Try ).

pgk_aux_name(Target, Name) :-
    nb_getval('$pgk_aux', N0),
    N is N0 + 1,
    nb_setval('$pgk_aux', N),
    format(atom(Name), '~w__~w', [Target, N]).

%% ---- the file ---------------------------------------------------------------------

pgk_file(Program, Name, Defs, Names) :-
    format("%% ~w.pl -- written by the reasoning library's Cocolog writer~n", [Name]),
    format("%% (coding/compiler/cocolog.pl) from the program IR. Change the IR,~n", []),
    format("%% not this file.~n%%~n", []),
    format("%% A raise is throw(program_error(Kind)). An integer past 64 bits~n", []),
    format("%% raises evaluation_error(int_overflow), and a float that is not~n", []),
    format("%% finite evaluation_error(float_overflow).~n", []),
    (   program_has_strings(Program)
    ->  format("~n:- set_prolog_flag(double_quotes, string).~n", [])
    ;   true
    ),
    forall(member(D, Defs), ( nl, pgk_function(Program, Names, D) )),
    (   program_has_strings(Program)
    ->  pgk_string_helpers(Hs),
        forall(member(H, Hs), format("~w~n", [H]))
    ;   true
    ),
    (   program_has_lists(Program)
    ->  pgk_list_helpers(Ls),
        forall(member(L, Ls), format("~w~n", [L]))
    ;   true
    ).

%% The list helpers, for a program with a list in it.
pgk_list_helpers(
    ['',
     '%% The list helpers of coding/compiler/cocolog.pl: each raises',
     '%% index_error where the IR raises it. set__/4, insert__/4,',
     '%% remove__/3 and lconcat__/3 make a new list that shares no cell',
     '%% with another; set_in__/4, insert_in__/4 and remove_in__/3 change',
     '%% the cells of a list only one variable can reach (setarg/3).',
     '',
     'get__(L, I, X) :-',
     '    length(L, N),',
     '    (   I>=0,',
     '        I<N',
     '    ->  nth0(I, L, X)',
     '    ;   throw(program_error(index_error))',
     '    ).',
     '',
     'set__(L, I, X, L1) :-',
     '    length(L, N),',
     '    (   I>=0,',
     '        I<N',
     '    ->  length(B, I),',
     '        append(B, [_|A], L),',
     '        append(A, [], A1),',
     '        append(B, [X|A1], L1)',
     '    ;   throw(program_error(index_error))',
     '    ).',
     '',
     'insert__(L, I, X, L1) :-',
     '    length(L, N),',
     '    (   I>=0,',
     '        I=<N',
     '    ->  length(B, I),',
     '        append(B, A, L),',
     '        append(A, [], A1),',
     '        append(B, [X|A1], L1)',
     '    ;   throw(program_error(index_error))',
     '    ).',
     '',
     'remove__(L, I, L1) :-',
     '    length(L, N),',
     '    (   I>=0,',
     '        I<N',
     '    ->  length(B, I),',
     '        append(B, [_|A], L),',
     '        append(A, [], A1),',
     '        append(B, A1, L1)',
     '    ;   throw(program_error(index_error))',
     '    ).',
     '',
     'sublist__(L, I, J, S) :-',
     '    length(L, N),',
     '    (   I>=0,',
     '        I=<J,',
     '        J=<N',
     '    ->  K is J-I,',
     '        length(B, I),',
     '        append(B, R, L),',
     '        length(S, K),',
     '        append(S, _, R)',
     '    ;   throw(program_error(index_error))',
     '    ).',
     '',
     'lconcat__(A, B, C) :-',
     '    append(B, [], B1),',
     '    append(A, B1, C).',
     '',
     'copy__(L, L1) :-',
     '    append(L, [], L1).',
     '',
     'set_in__(L, I, X, L) :-',
     '    length(L, N),',
     '    (   I>=0,',
     '        I<N',
     '    ->  cell__(I, L, C),',
     '        setarg(1, C, X)',
     '    ;   throw(program_error(index_error))',
     '    ).',
     '',
     'insert_in__(L, I, X, L1) :-',
     '    length(L, N),',
     '    (   I>=0,',
     '        I=<N',
     '    ->  (   I=:=0',
     '        ->  L1=[X|L]',
     '        ;   I0 is I-1,',
     '            cell__(I0, L, C),',
     '            arg(2, C, T),',
     '            setarg(2, C, [X|T]),',
     '            L1=L',
     '        )',
     '    ;   throw(program_error(index_error))',
     '    ).',
     '',
     'remove_in__(L, I, L1) :-',
     '    length(L, N),',
     '    (   I>=0,',
     '        I<N',
     '    ->  (   I=:=0',
     '        ->  L=[_|L1]',
     '        ;   I0 is I-1,',
     '            cell__(I0, L, C),',
     '            arg(2, C, [_|T]),',
     '            setarg(2, C, T),',
     '            L1=L',
     '        )',
     '    ;   throw(program_error(index_error))',
     '    ).',
     '',
     '%% The cell of a list whose first element is at index I.',
     'cell__(I, L, C) :-',
     '    (   I=:=0',
     '    ->  C=L',
     '    ;   L=[_|T],',
     '        I1 is I-1,',
     '        cell__(I1, T, C)',
     '    ).',
     '',
     '%% Two lists equal as the IR says: each two numbers by value.',
     'leq__([], []).',
     'leq__([A|As], [B|Bs]) :-',
     '    (   is_list(A)',
     '    ->  leq__(A, B)',
     '    ;   number(A)',
     '    ->  A=:=B',
     '    ;   A==B',
     '    ),',
     '    leq__(As, Bs).']).

%% The string helpers, for a program with a string in it.
pgk_string_helpers(
    ['',
     '%% The string helpers of coding/compiler/cocolog.pl: each raises',
     '%% the IR\'s error where the IR raises one.',
     '',
     'code_at__(S, I, C) :-',
     '    string_length(S, N),',
     '    (   I>=0,',
     '        I<N',
     '    ->  P is I+1,',
     '        string_code(P, S, C)',
     '    ;   throw(program_error(index_error))',
     '    ).',
     '',
     'slice__(S, I, J, T) :-',
     '    string_length(S, N),',
     '    (   I>=0,',
     '        I=<J,',
     '        J=<N',
     '    ->  L is J-I,',
     '        sub_string(S, I, L, _, T)',
     '    ;   throw(program_error(index_error))',
     '    ).',
     '',
     'char__(C, S) :-',
     '    (   C>=1,',
     '        C=<1114111,',
     '        \\+ ( C>=55296,',
     '             C=<57343',
     '           )',
     '    ->  string_codes(S, [C])',
     '    ;   throw(program_error(invalid_code))',
     '    ).',
     '',
     'str__(N, S) :-',
     '    number_codes(N, Cs),',
     '    string_codes(S, Cs).',
     '',
     '%% The digits gathered below zero, so the least int is reached; a',
     '%% positive number is negated after, which raises int_overflow past',
     '%% 2^63 - 1.',
     'parse__(S, V) :-',
     '    string_codes(S, Cs),',
     '    (   Cs=[0\'-|Ds]',
     '    ->  Sign=neg',
     '    ;   Ds=Cs,',
     '        Sign=pos',
     '    ),',
     '    (   Ds\\==[],',
     '        \\+ ( member(D, Ds),',
     '             \\+ between(0\'0, 0\'9, D)',
     '           )',
     '    ->  foldl(digit__, Ds, 0, V0),',
     '        (   Sign==neg',
     '        ->  V=V0',
     '        ;   V is -V0',
     '        )',
     '    ;   throw(program_error(not_a_number))',
     '    ).',
     '',
     'digit__(D, V0, V) :-',
     '    V is V0*10-(D-0\'0).']).

pgk_function(Program, Names, function(F, Ps, T, Body)) :-
    memberchk(F-Name, Names),
    nb_getval('$pgk_own', Consumed),
    (   memberchk(F-Ks, Consumed)
    ->  pgk_own_name(Name, Target),
        pgk_public(Name, Target, Ps, Ks, T)
    ;   Target = Name
    ),
    nb_setval('$pgk_aux', 0),
    pgk_params(Ps, sc([], []), Sc1, [], Env, Vars),
    pgk_fresh('Return', Out, Sc1, Sc2),
    Ctx = x(Program, Names, Target),
    pgk_stmts(Body, Ctx, Env, k(T, Out, ret), Goal, Sc2, sc(_, VNs), Aux, []),
    append(Vars, [Out], Args),
    Head =.. [Target|Args],
    pgk_comment(Target, Ps, T),
    pgk_print(Head, Goal, VNs),
    forall(member(aux(H, G, V), Aux), pgk_print(H, G, V)).

%% The predicate that changes the lists of a function's parameters in
%% place: the predicate the program's own calls call. The predicate of
%% the function's name copies those lists and calls it.
pgk_own_name(Name, Own) :-
    atom_concat(Name, '__own', Own).

pgk_public(Name, Own, Ps, Ks, T) :-
    pgk_params(Ps, sc([], []), Sc1, [], _, Vars),
    pgk_fresh('Return', Out, Sc1, sc(U2, V2)),
    pgk_lend(Ps, Vars, 1, Ks, Vars1, Copies, sc(U2, V2), sc(_, VNs)),
    append(Vars, [Out], Args),
    Head =.. [Name|Args],
    append(Vars1, [Out], OwnArgs),
    Call =.. [Own|OwnArgs],
    append(Copies, [Call], Goals),
    pgk_conj(Goals, Body),
    pgk_comment(Name, Ps, T),
    pgk_print(Head, Body, VNs),
    nl.

pgk_conj([G], G) :- !.
pgk_conj([G|Gs], (G, C)) :-
    pgk_conj(Gs, C).

pgk_lend([], [], _, _, [], [], Sc, Sc).
pgk_lend([param(P, _)|Ps], [X|Xs], K, Ks, [Y|Ys], Gs, Sc0, Sc) :-
    (   memberchk(K, Ks)
    ->  pgk_capital(P, Cap),
        pgk_temp(Cap, Y, Sc0, Sc1),
        Gs = [copy__(X, Y)|Gs1]
    ;   Y = X, Sc1 = Sc0, Gs = Gs1
    ),
    K1 is K + 1,
    pgk_lend(Ps, Xs, K1, Ks, Ys, Gs1, Sc1, Sc).

pgk_params([], Sc, Sc, Env, Env, []).
pgk_params([param(P, PT)|Ps], Sc0, Sc, Env0, Env, [X|Xs]) :-
    pgk_capital(P, Cap),
    pgk_fresh(Cap, X, Sc0, Sc1),
    append(Env0, [e(P, X, PT)], Env1),
    pgk_params(Ps, Sc1, Sc, Env1, Env, Xs).

pgk_comment(Target, Ps, T) :-
    findall(A, ( member(param(P, _), Ps), pgk_capital(P, C), atom_concat('+', C, A) ), As),
    findall(PT, ( member(param(_, PT0), Ps), format(atom(PT), '~w', [PT0]) ), PTs),
    append(As, ['-Return'], All),
    atomic_list_concat(All, ', ', ArgText),
    atomic_list_concat(PTs, ', ', TypeText),
    format("%% ~w(~w): ~w -> ~w~n", [Target, ArgText, TypeText, T]).

%% ---- statements -------------------------------------------------------------------
%%
%% pgk_stmts(+Stmts, +Ctx, +Env, +K, -Goal, ...): K = k(Type, Out, Next),
%% Out the clause's value, Next what the end of the list does: `ret'
%% (the function ends) or jump(Pred, Names) (a call of the loop or the
%% meeting predicate with those variables' values). Env holds e(Name, Var,
%% Type) for each variable and nz(Name) for one the code has shown is not
%% zero.

pgk_stmts([], _, Env, k(T, Out, Next), Goal, Sc, Sc, A, A) :-
    pgk_end(Next, T, Out, Env, Goal).
pgk_stmts([S|Rest], Ctx, Env, K, Goal, Sc0, Sc, A0, A) :-
    pgk_stmt(S, Rest, Ctx, Env, K, Goal, Sc0, Sc, A0, A).

pgk_end(ret, none, Out, _, Out = none) :- !.
pgk_end(ret, _, _, _, throw(program_error(missing_return))).
pgk_end(jump(P, Ls), _, Out, Env, Goal) :-
    pgk_values(Ls, Env, Xs),
    append(Xs, [Out], Args),
    Goal =.. [P|Args].

%% The values of names, the variables themselves (findall/3 would copy
%% them).
pgk_values([], _, []).
pgk_values([L|Ls], Env, [X|Xs]) :-
    memberchk(e(L, X, _), Env),
    pgk_values(Ls, Env, Xs).

pgk_stmt(assign(V, E), Rest, Ctx, Env0, K, Goal, Sc0, Sc, A0, A) :-
    pgk_expr(E, Ctx, Env0, R, TE, Pre, Sc0, Sc1),
    (   memberchk(e(V, _, TV), Env0) -> true ; TV = TE ),
    pgk_convert(R, TE, TV, R1),
    (   R1 = val(X)
    ->  Sc2 = Sc1, Set = true
    ;   R1 = ar(Term),
        pgk_capital(V, Cap),
        pgk_fresh(Cap, X, Sc1, Sc2),
        Set = (X is Term)
    ),
    pgk_set(Env0, V, X, TV, Env1),
    pgk_stmts(Rest, Ctx, Env1, K, GRest, Sc2, Sc, A0, A),
    pgk_and(Pre, Set, G1),
    pgk_and(G1, GRest, Goal).
pgk_stmt(return(E), _, Ctx, Env, k(T, Out, _), Goal, Sc0, Sc, A, A) :-
    pgk_expr(E, Ctx, Env, R, TE, Pre, Sc0, Sc),
    pgk_convert(R, TE, T, R1),
    (   R1 = val(X), var(X), \+ pgk_named(X, Env)
    ->  X = Out, Set = true
    ;   R1 = val(X)
    ->  Set = (Out = X)
    ;   R1 = ar(Term), Set = (Out is Term)
    ),
    pgk_and(Pre, Set, Goal).
pgk_stmt(return, _, _, _, k(_, Out, _), Out = none, Sc, Sc, A, A).
pgk_stmt(raise(Kind), _, _, _, _, throw(program_error(Kind)), Sc, Sc, A, A).
pgk_stmt(do(call(G, As)), Rest, Ctx, Env, K, Goal, Sc0, Sc, A0, A) :-
    pgk_expr(call(G, As), Ctx, Env, _, _, Pre, Sc0, Sc1),
    pgk_stmts(Rest, Ctx, Env, K, GRest, Sc1, Sc, A0, A),
    pgk_and(Pre, GRest, Goal).
pgk_stmt(if(C, Th, El), Rest, Ctx, Env, K, Goal, Sc0, Sc, A0, A) :-
    pgk_test(C, Ctx, Env, GC, Sc0, Sc1),
    pgk_known(C, Env, EnvYes, EnvNo),
    (   Rest == []
    ->  pgk_stmts(Th, Ctx, EnvYes, K, GT, Sc1, Sc2, A0, A1),
        pgk_stmts(El, Ctx, EnvNo, K, GE, Sc2, Sc, A1, A)
    ;   program_ends(Th)
    ->  pgk_stmts(Th, Ctx, EnvYes, K, GT, Sc1, Sc2, A0, A1),
        append(El, Rest, ElRest),
        pgk_stmts(ElRest, Ctx, EnvNo, K, GE, Sc2, Sc, A1, A)
    ;   program_ends(El)
    ->  append(Th, Rest, ThRest),
        pgk_stmts(ThRest, Ctx, EnvYes, K, GT, Sc1, Sc2, A0, A1),
        pgk_stmts(El, Ctx, EnvNo, K, GE, Sc2, Sc, A1, A)
    ;   pgk_meet(if(C, Th, El), Rest, Ctx, Env, K, J, Ls, A0, A1),
        K = k(T, Out, _),
        pgk_stmts(Th, Ctx, EnvYes, k(T, Out, jump(J, Ls)), GT, Sc1, Sc2, A1, A2),
        pgk_stmts(El, Ctx, EnvNo, k(T, Out, jump(J, Ls)), GE, Sc2, Sc, A2, A)
    ),
    Goal = ( GC -> GT ; GE ).
pgk_stmt(while(C, B), Rest, Ctx, Env, K, Goal, Sc, Sc, A0, A) :-
    Ctx = x(_, _, Target),
    K = k(T, Out, Next),
    pgk_aux_name(Target, L),
    pgk_next_reads(Next, NR),
    program_reads([C, B, Rest], R0),
    append(R0, NR, R1),
    findall(N, ( member(e(N, _, _), Env), memberchk(N, R1) ), Ls0),
    sort(Ls0, Ls),
    pgk_end(jump(L, Ls), T, Out, Env, Goal),
    pgk_aux_env(Ls, Env, sc([], []), LSc0, LEnv, LVars),
    pgk_fresh('Return', LOut, LSc0, LSc1),
    pgk_test(C, Ctx, LEnv, GC, LSc1, LSc2),
    pgk_known(C, LEnv, LYes, LNo),
    A0 = [aux(Head, (GC -> GB ; GR), VNs)|A1],
    pgk_stmts(B, Ctx, LYes, k(T, LOut, jump(L, Ls)), GB, LSc2, LSc3, A1, A2),
    pgk_stmts(Rest, Ctx, LNo, k(T, LOut, Next), GR, LSc3, sc(_, VNs), A2, A),
    append(LVars, [LOut], Args),
    Head =.. [L|Args].

%% A variable that is the value of a name: never bound in place of the
%% clause's value, which it would then be everywhere.
pgk_named(X, Env) :-
    member(e(_, Y, _), Env),
    Y == X,
    !.

%% What follows an if whose branches both go on: a predicate J of the
%% variables both branches leave and what follows reads.
pgk_meet(If, Rest, Ctx, Env, k(T, _, Next), J, Ls, A0, A) :-
    Ctx = x(Program, _, Target),
    pgk_aux_name(Target, J),
    findall(N-Ty, member(e(N, _, Ty), Env), Vars),
    program_stmts_vars(Program, Vars, [If], After),
    pgk_next_reads(Next, NR),
    program_reads(Rest, R0),
    append(R0, NR, R1),
    findall(N, ( member(N-_, After), memberchk(N, R1) ), Ls0),
    sort(Ls0, Ls),
    findall(e(N, _, Ty), ( member(N, Ls), memberchk(N-Ty, After) ), TypedEnv),
    pgk_aux_env(Ls, TypedEnv, sc([], []), JSc0, JEnv, JVars),
    pgk_fresh('Return', JOut, JSc0, JSc1),
    A0 = [aux(Head, GR, VNs)|A1],
    pgk_stmts(Rest, Ctx, JEnv, k(T, JOut, Next), GR, JSc1, sc(_, VNs), A1, A),
    append(JVars, [JOut], Args),
    Head =.. [J|Args].

pgk_next_reads(ret, []).
pgk_next_reads(jump(_, Ls), Ls).

%% The head of a loop or a meeting predicate: one fresh variable for each
%% name, its type the one it has where the predicate is called.
pgk_aux_env([], _, Sc, Sc, [], []).
pgk_aux_env([N|Ns], Env, Sc0, Sc, [e(N, X, T)|Es], [X|Xs]) :-
    memberchk(e(N, _, T), Env),
    pgk_capital(N, Cap),
    pgk_fresh(Cap, X, Sc0, Sc1),
    pgk_aux_env(Ns, Env, Sc1, Sc, Es, Xs).

pgk_set(Env0, V, X, T, [e(V, X, T)|Env]) :-
    exclude(pgk_about(V), Env0, Env).

pgk_about(V, e(V, _, _)).
pgk_about(V, nz(V)).

%% What a condition says of the variables in each branch: after `b == 0'
%% fails, b is not zero; after `b != 0' succeeds, the same. Where `a and b'
%% holds, both hold; where `a or b' fails, both fail; `not a' swaps the two.
pgk_known(binary(eq, var(V), Z), Env, Env, [nz(V)|Env]) :- pgk_zero(Z), !.
pgk_known(binary(eq, Z, var(V)), Env, Env, [nz(V)|Env]) :- pgk_zero(Z), !.
pgk_known(binary(ne, var(V), Z), Env, [nz(V)|Env], Env) :- pgk_zero(Z), !.
pgk_known(binary(ne, Z, var(V)), Env, [nz(V)|Env], Env) :- pgk_zero(Z), !.
pgk_known(binary(and, A, B), Env, Yes, Env) :- !,
    pgk_known(A, Env, Yes1, _),
    pgk_known(B, Yes1, Yes, _).
pgk_known(binary(or, A, B), Env, Env, No) :- !,
    pgk_known(A, Env, _, No1),
    pgk_known(B, No1, _, No).
pgk_known(unary(not, A), Env, Yes, No) :- !,
    pgk_known(A, Env, No, Yes).
pgk_known(_, Env, Env, Env).

pgk_zero(int(0)).
pgk_zero(float(Z)) :- Z =:= 0.

%% ---- expressions ------------------------------------------------------------------
%%
%% pgk_expr(+E, +Ctx, +Env, -R, -Type, -Pre, ...): R is val(X), a value
%% (a variable or a constant), or ar(Term), an arithmetic term an `is'
%% evaluates; Pre the goals that come first.

pgk_expr(int(N), _, _, val(N), int, true, Sc, Sc).
pgk_expr(float(X), _, _, val(X), float, true, Sc, Sc).
pgk_expr(bool(B), _, _, val(B), bool, true, Sc, Sc).
pgk_expr(string(S), _, _, val(S), string, true, Sc, Sc).
pgk_expr(slice(S, I, J), Ctx, Env, val(X), string, Pre, Sc0, Sc) :- !,
    pgk_args([S, I, J], [string, int, int], Ctx, Env, [XS, XI, XJ], PreA, Sc0, Sc1),
    pgk_temp('Text', X, Sc1, Sc),
    pgk_and(PreA, slice__(XS, XI, XJ, X), Pre).
pgk_expr(list(ET, Items), Ctx, Env, val(Xs), list(ET), Pre, Sc0, Sc) :- !,
    length(Items, N),
    length(Ts, N),
    maplist(=(ET), Ts),
    pgk_args(Items, Ts, Ctx, Env, Xs, Pre, Sc0, Sc).
pgk_expr(get(L, I), Ctx, Env, val(X), ET, Pre, Sc0, Sc) :- !,
    pgk_args([L, I], [list(ET), int], Ctx, Env, [XL, XI], PreA, Sc0, Sc1),
    pgk_temp('Elem', X, Sc1, Sc),
    pgk_and(PreA, get__(XL, XI, X), Pre).
pgk_expr(set(L, I, V), Ctx, Env, val(X), list(ET), Pre, Sc0, Sc) :- !,
    pgk_args([L, I, V], [list(ET), int, ET], Ctx, Env, [XL, XI, XV], PreA, Sc0, Sc1),
    pgk_temp('List', X, Sc1, Sc),
    pgk_and(PreA, set__(XL, XI, XV, X), Pre).
pgk_expr(insert(L, I, V), Ctx, Env, val(X), list(ET), Pre, Sc0, Sc) :- !,
    pgk_args([L, I, V], [list(ET), int, ET], Ctx, Env, [XL, XI, XV], PreA, Sc0, Sc1),
    pgk_temp('List', X, Sc1, Sc),
    pgk_and(PreA, insert__(XL, XI, XV, X), Pre).
pgk_expr(remove(L, I), Ctx, Env, val(X), list(ET), Pre, Sc0, Sc) :- !,
    pgk_args([L, I], [list(ET), int], Ctx, Env, [XL, XI], PreA, Sc0, Sc1),
    pgk_temp('List', X, Sc1, Sc),
    pgk_and(PreA, remove__(XL, XI, X), Pre).
pgk_expr(sublist(L, I, J), Ctx, Env, val(X), list(ET), Pre, Sc0, Sc) :- !,
    pgk_args([L, I, J], [list(ET), int, int], Ctx, Env, [XL, XI, XJ], PreA, Sc0, Sc1),
    pgk_temp('List', X, Sc1, Sc),
    pgk_and(PreA, sublist__(XL, XI, XJ, X), Pre).
pgk_expr(set_in(L, I, V), Ctx, Env, val(X), list(ET), Pre, Sc0, Sc) :- !,
    pgk_args([L, I, V], [list(ET), int, ET], Ctx, Env, [XL, XI, XV], PreA, Sc0, Sc1),
    pgk_temp('List', X, Sc1, Sc),
    pgk_and(PreA, set_in__(XL, XI, XV, X), Pre).
pgk_expr(insert_in(L, I, V), Ctx, Env, val(X), list(ET), Pre, Sc0, Sc) :- !,
    pgk_args([L, I, V], [list(ET), int, ET], Ctx, Env, [XL, XI, XV], PreA, Sc0, Sc1),
    pgk_temp('List', X, Sc1, Sc),
    pgk_and(PreA, insert_in__(XL, XI, XV, X), Pre).
pgk_expr(remove_in(L, I), Ctx, Env, val(X), list(ET), Pre, Sc0, Sc) :- !,
    pgk_args([L, I], [list(ET), int], Ctx, Env, [XL, XI], PreA, Sc0, Sc1),
    pgk_temp('List', X, Sc1, Sc),
    pgk_and(PreA, remove_in__(XL, XI, X), Pre).
pgk_expr(copy(L), Ctx, Env, val(X), list(ET), Pre, Sc0, Sc) :- !,
    pgk_args([L], [list(ET)], Ctx, Env, [XL], PreA, Sc0, Sc1),
    pgk_temp('List', X, Sc1, Sc),
    pgk_and(PreA, copy__(XL, X), Pre).
pgk_expr(var(V), _, Env, val(X), T, true, Sc, Sc) :-
    memberchk(e(V, X, T), Env).
pgk_expr(call(G, As), Ctx, Env, val(X), T, Pre, Sc0, Sc) :-
    Ctx = x(Program, Names, _),
    once(program_signature(Program, G, PTs, T)),
    pgk_args(As, PTs, Ctx, Env, Vals, PreA, Sc0, Sc1),
    pgk_temp('Value', X, Sc1, Sc),
    memberchk(G-Target0, Names),
    nb_getval('$pgk_own', Consumed),
    (   memberchk(G-_, Consumed) -> pgk_own_name(Target0, Target) ; Target = Target0 ),
    append(Vals, [X], Args),
    Call =.. [Target|Args],
    pgk_and(PreA, Call, Pre).
pgk_expr(binary(concat, A, B), Ctx, Env, val(X), T, Pre, Sc0, Sc) :- !,
    pgk_args([A, B], [T, T], Ctx, Env, [XA, XB], PreA, Sc0, Sc1),
    (   T == string
    ->  pgk_temp('Text', X, Sc1, Sc),
        pgk_and(PreA, string_concat(XA, XB, X), Pre)
    ;   pgk_temp('List', X, Sc1, Sc),
        pgk_and(PreA, lconcat__(XA, XB, X), Pre)
    ).
pgk_expr(binary(code_at, A, B), Ctx, Env, val(X), int, Pre, Sc0, Sc) :- !,
    pgk_args([A, B], [string, int], Ctx, Env, [XA, XB], PreA, Sc0, Sc1),
    pgk_temp('Code', X, Sc1, Sc),
    pgk_and(PreA, code_at__(XA, XB, X), Pre).
pgk_expr(binary(Op, A, B), Ctx, Env, val(X), bool, Pre, Sc0, Sc) :-
    pgk_bool_op(Op), !,
    pgk_test(binary(Op, A, B), Ctx, Env, G, Sc0, Sc1),
    pgk_temp('Bool', X, Sc1, Sc),
    Pre = ( G -> X = true ; X = false ).
pgk_expr(binary(Op, A, B), Ctx, Env, R, T, Pre, Sc0, Sc) :-
    pgk_expr(A, Ctx, Env, RA, TA, PA, Sc0, Sc1),
    pgk_expr(B, Ctx, Env, RB, TB, PB, Sc1, Sc2),
    pgk_arith(Op, B, Env, RA, TA, PA, RB, TB, PB, R, T, Pre, Sc2, Sc).
pgk_expr(unary(not, A), Ctx, Env, val(X), bool, Pre, Sc0, Sc) :- !,
    pgk_test(unary(not, A), Ctx, Env, G, Sc0, Sc1),
    pgk_temp('Bool', X, Sc1, Sc),
    Pre = ( G -> X = true ; X = false ).
pgk_expr(unary(len, A), Ctx, Env, val(X), int, Pre, Sc0, Sc) :- !,
    pgk_args([A], [AT], Ctx, Env, [XA], PreA, Sc0, Sc1),
    pgk_temp('Length', X, Sc1, Sc),
    (   AT == string -> G = string_length(XA, X) ; G = length(XA, X) ),
    pgk_and(PreA, G, Pre).
pgk_expr(unary(Op, A), Ctx, Env, val(X), T, Pre, Sc0, Sc) :-
    pgk_string_op(Op, AT, T, Temp, Name), !,
    pgk_args([A], [AT], Ctx, Env, [XA], PreA, Sc0, Sc1),
    pgk_temp(Temp, X, Sc1, Sc),
    G =.. [Name, XA, X],
    pgk_and(PreA, G, Pre).
pgk_expr(unary(Op, A), Ctx, Env, R, T, Pre, Sc0, Sc) :-
    pgk_expr(A, Ctx, Env, RA, TA, Pre, Sc0, Sc),
    pgk_term(RA, XA),
    pgk_unary(Op, TA, XA, RA, R, T).

pgk_unary(neg, T, X, _, ar(-(X)), T).
pgk_unary(abs, T, X, _, ar(abs(X)), T).
pgk_unary(float, int, _, RA, R, float) :- !, pgk_convert(RA, int, float, R).
pgk_unary(float, float, _, RA, RA, float).
pgk_unary(trunc, float, X, _, ar(truncate(X)), int) :- !.
pgk_unary(trunc, int, _, RA, RA, int).

pgk_bool_op(Op) :- memberchk(Op, [eq, ne, lt, le, gt, ge, and, or]).

%% A unary string operation: its argument's type, its type, the base of
%% its value's name and the predicate that makes the value.
pgk_string_op(char, int, string, 'Text', char__).
pgk_string_op(str, int, string, 'Text', str__).
pgk_string_op(parse, string, int, 'Number', parse__).

pgk_op(add, +).
pgk_op(sub, -).
pgk_op(mul, *).
pgk_op(quot, //).
pgk_op(rem, rem).

pgk_arith(Op, _, _, RA, TA, PA, RB, TB, PB, ar(Term), T, Pre, Sc0, Sc) :-
    pgk_op(Op, F),
    memberchk(Op, [add, sub, mul]), !,
    (   TA == int, TB == int -> T = int ; T = float ),
    pgk_ordered(RA, PA, RB, PB, RA1, PA1, Sc0, Sc),
    pgk_convert(RA1, TA, T, CA), pgk_convert(RB, TB, T, CB),
    pgk_term(CA, XA), pgk_term(CB, XB),
    Term =.. [F, XA, XB],
    pgk_and(PA1, PB, Pre).
pgk_arith(div, B, Env, RA, TA, PA, RB, TB, PB, ar(XA / XB), float, Pre, Sc0, Sc) :- !,
    pgk_divided(B, Env, RA, PA, RB, PB, RA1, PA1, D, Guard, Sc0, Sc),
    pgk_convert(RA1, TA, float, CA), pgk_term(CA, XA),
    pgk_convert(val(D), TB, float, CB), pgk_term(CB, XB),
    pgk_and(PA1, PB, P1), pgk_and(P1, Guard, Pre).
pgk_arith(Op, B, Env, RA, _, PA, RB, _, PB, ar(Term), int, Pre, Sc0, Sc) :-
    pgk_op(Op, F),
    pgk_divided(B, Env, RA, PA, RB, PB, RA1, PA1, D, Guard, Sc0, Sc),
    pgk_term(RA1, XA),
    Term =.. [F, XA, D],
    pgk_and(PA1, PB, P1), pgk_and(P1, Guard, Pre).

%% The left operand evaluated first where the right one can raise too, or
%% needs goals of its own first.
pgk_ordered(ar(T), PA, RB, PB, val(X), PA1, Sc0, Sc) :-
    ( RB = ar(_) ; PB \== true ), !,
    pgk_temp('V', X, Sc0, Sc),
    pgk_and(PA, (X is T), PA1).
pgk_ordered(RA, PA, _, _, RA, PA, Sc, Sc).

%% A divisor as a value D, and the check that it is not zero where the
%% code before has not shown it: the left operand is evaluated before the
%% check, as the IR evaluates it.
pgk_divided(B, Env, RA, PA, RB, PB, RA1, PA1, D, Guard, Sc0, Sc) :-
    (   RB = val(N), number(N), N =\= 0
    ->  D = N, Guard = true, RA1 = RA, PA1 = PA, Sc0 = Sc
    ;   B = var(V), memberchk(nz(V), Env), RB = val(D)
    ->  Guard = true, pgk_ordered(RA, PA, RB, PB, RA1, PA1, Sc0, Sc)
    ;   pgk_value_first(RA, PA, RA1, PA1, Sc0, Sc1),
        (   RB = val(D) -> Sc1 = Sc, Get = true
        ;   RB = ar(TB), pgk_temp('D', D, Sc1, Sc), Get = (D is TB)
        ),
        pgk_and(Get, ( D =:= 0 -> throw(program_error(zero_division)) ; true ), Guard)
    ).

pgk_value_first(ar(T), PA, val(X), PA1, Sc0, Sc) :- !,
    pgk_temp('V', X, Sc0, Sc),
    pgk_and(PA, (X is T), PA1).
pgk_value_first(R, PA, R, PA, Sc, Sc).

%% A value made the type it goes to: an int to a float; a constant is
%% made the float constant.
pgk_convert(R, T, T, R) :- !.
pgk_convert(val(N), int, float, val(F)) :- integer(N), !, F is float(N).
pgk_convert(R, int, float, ar(float(X))) :- !, pgk_term(R, X).
pgk_convert(R, _, _, R).

pgk_term(val(X), X).
pgk_term(ar(T), T).

%% A call's arguments, each a value, evaluated in order.
pgk_args([], [], _, _, [], true, Sc, Sc).
pgk_args([E|Es], [PT|PTs], Ctx, Env, [X|Xs], Pre, Sc0, Sc) :-
    pgk_expr(E, Ctx, Env, R, T, P0, Sc0, Sc1),
    pgk_convert(R, T, PT, R1),
    (   R1 = val(X) -> Sc2 = Sc1, P1 = P0
    ;   R1 = ar(Term), pgk_temp('Arg', X, Sc1, Sc2), pgk_and(P0, (X is Term), P1)
    ),
    pgk_args(Es, PTs, Ctx, Env, Xs, P2, Sc2, Sc),
    pgk_and(P1, P2, Pre).

%% ---- conditions -------------------------------------------------------------------

pgk_test(bool(true), _, _, true, Sc, Sc) :- !.
pgk_test(bool(false), _, _, fail, Sc, Sc) :- !.
pgk_test(var(V), _, Env, X == true, Sc, Sc) :- !,
    memberchk(e(V, X, _), Env).
pgk_test(binary(and, A, B), Ctx, Env, (GA, GB), Sc0, Sc) :- !,
    pgk_test(A, Ctx, Env, GA, Sc0, Sc1),
    pgk_known(A, Env, EnvB, _),
    pgk_test(B, Ctx, EnvB, GB, Sc1, Sc).
pgk_test(binary(or, A, B), Ctx, Env, (GA ; GB), Sc0, Sc) :- !,
    pgk_test(A, Ctx, Env, GA, Sc0, Sc1),
    pgk_known(A, Env, _, EnvB),
    pgk_test(B, Ctx, EnvB, GB, Sc1, Sc).
pgk_test(unary(not, A), Ctx, Env, \+ GA, Sc0, Sc) :- !,
    pgk_test(A, Ctx, Env, GA, Sc0, Sc).
pgk_test(binary(Op, A, B), Ctx, Env, Goal, Sc0, Sc) :-
    pgk_compare(Op, F), !,
    pgk_expr(A, Ctx, Env, RA, TA, PA, Sc0, Sc1),
    pgk_expr(B, Ctx, Env, RB, TB, PB, Sc1, Sc2),
    (   TA == bool
    ->  pgk_term(RA, XA), pgk_term(RB, XB), Sc2 = Sc, PA1 = PA,
        ( Op == eq -> Test = (XA == XB) ; Test = (XA \== XB) )
    ;   TA == string
    ->  pgk_term(RA, XA), pgk_term(RB, XB), Sc2 = Sc, PA1 = PA,
        pgk_order(Op, F2),
        Test =.. [F2, XA, XB]
    ;   TA = list(_)
    ->  pgk_term(RA, XA), pgk_term(RB, XB), Sc2 = Sc, PA1 = PA,
        (   pgk_has_float(TA)
        ->  ( Op == eq -> Test = leq__(XA, XB) ; Test = (\+ leq__(XA, XB)) )
        ;   ( Op == eq -> Test = (XA == XB) ; Test = (XA \== XB) )
        )
    ;   ( TA == int, TB == int -> T = int ; T = float ),
        pgk_ordered(RA, PA, RB, PB, RA1, PA1, Sc2, Sc),
        pgk_convert(RA1, TA, T, CA), pgk_convert(RB, TB, T, CB),
        pgk_term(CA, XA), pgk_term(CB, XB),
        Test =.. [F, XA, XB]
    ),
    pgk_and(PA1, PB, P1),
    pgk_and(P1, Test, Goal).
pgk_test(E, Ctx, Env, Goal, Sc0, Sc) :-
    pgk_expr(E, Ctx, Env, R, _, Pre, Sc0, Sc),
    pgk_term(R, X),
    pgk_and(Pre, X == true, Goal).

pgk_has_float(float).
pgk_has_float(list(T)) :- pgk_has_float(T).

pgk_compare(eq, =:=).
pgk_compare(ne, =\=).
pgk_compare(lt, <).
pgk_compare(le, =<).
pgk_compare(gt, >).
pgk_compare(ge, >=).

%% Two strings compared: the standard order of two strings is the order
%% of their code points.
pgk_order(eq, ==).
pgk_order(ne, \==).
pgk_order(lt, @<).
pgk_order(le, @=<).
pgk_order(gt, @>).
pgk_order(ge, @>=).

pgk_and(true, G, G) :- !.
pgk_and(G, true, G) :- !.
pgk_and(A, B, (A, B)).

%% ---- the layout -------------------------------------------------------------------
%%
%% A clause as listing/1 lays one out: the head, `:-', each goal on a line
%% of its own four columns in, an if-then-else in the columns of its
%% brackets. A variable met once is written with `_' before its name.

pgk_print(Head, Body, VNs0) :-
    pgk_occurrences((Head :- Body), Occ),
    reverse(VNs0, Oldest),
    pgk_names_of(Oldest, Occ, [], VNs),
    Opts = [quoted(true), variable_names(VNs), spacing(next_argument)],
    write_term(Head, Opts),
    (   Body == true
    ->  true
    ;   write(' :-'), nl,
        pgk_goal(Body, 4, false, Opts)
    ),
    write('.'), nl.

%% Each variable's oldest name, `_' before it where the clause has it once.
%% A variable a later name was bound to (a call's value bound to the
%% clause's) keeps the older name.
pgk_names_of([], _, _, []).
pgk_names_of([N0=V|NVs], Occ, Seen, VNs) :-
    (   ( var(V) -> \+ ( member(S, Seen), S == V ) ; true )
    ->  ( var(V) -> pgk_count(Occ, V, C) ; C = 0 ),
        (   C =:= 0 -> VNs = VNs1
        ;   C =:= 1 -> atom_concat('_', N0, N), VNs = [N=V|VNs1]
        ;   VNs = [N0=V|VNs1]
        ),
        pgk_names_of(NVs, Occ, [V|Seen], VNs1)
    ;   pgk_names_of(NVs, Occ, Seen, VNs)
    ).

%% Every occurrence of a variable in T, one element an occurrence.
pgk_occurrences(T, Vs) :-
    pgk_occ(T, [], Vs).

pgk_occ(T, Vs, [T|Vs]) :- var(T), !.
pgk_occ(T, Vs0, Vs) :-
    compound(T), !,
    T =.. [_|Args],
    pgk_occ_list(Args, Vs0, Vs).
pgk_occ(_, Vs, Vs).

pgk_occ_list([], Vs, Vs).
pgk_occ_list([A|As], Vs0, Vs) :-
    pgk_occ(A, Vs0, Vs1),
    pgk_occ_list(As, Vs1, Vs).

pgk_count(Occ, V, C) :-
    aggregate_all(count, ( member(X, Occ), X == V ), C).

pgk_goal((A, B), Ind, First, Opts) :- !,
    pgk_goal(A, Ind, First, Opts),
    write(','), nl,
    pgk_goal(B, Ind, false, Opts).
pgk_goal((C -> T ; E), Ind, First, Opts) :- !,
    pgk_indent(First, Ind),
    write('(   '),
    In is Ind + 4,
    pgk_goal(C, In, true, Opts), nl,
    tab(Ind), write('->  '),
    pgk_goal(T, In, true, Opts), nl,
    tab(Ind), write(';   '),
    pgk_goal(E, In, true, Opts), nl,
    tab(Ind), write(')').
pgk_goal((A ; B), Ind, First, Opts) :- !,
    pgk_indent(First, Ind),
    write('(   '),
    In is Ind + 4,
    pgk_goal(A, In, true, Opts), nl,
    tab(Ind), write(';   '),
    pgk_goal(B, In, true, Opts), nl,
    tab(Ind), write(')').
pgk_goal(\+ G, Ind, First, Opts) :-
    G = (_, _), !,
    pgk_indent(First, Ind),
    write('\\+ ( '),
    In is Ind + 5,
    pgk_goal(G, In, true, Opts), nl,
    Close is Ind + 3,
    tab(Close), write(')').
pgk_goal(\+ G, Ind, First, Opts) :-
    ( G = (_ ; _) ; G = (_ -> _ ; _) ), !,
    pgk_indent(First, Ind),
    write('\\+ '),
    In is Ind + 3,
    pgk_goal(G, In, true, Opts).
pgk_goal(G, Ind, First, Opts) :-
    pgk_indent(First, Ind),
    write_term(G, [priority(999)|Opts]).

pgk_indent(true, _) :- !.
pgk_indent(false, Ind) :- tab(Ind).

%% ---- the driver -------------------------------------------------------------------

program_cocolog_driver(Program, File, Calls, Text) :-
    Program = program(_, Defs),
    pgk_names(Defs, Names),
    with_output_to(atom(Text), pgk_driver(Program, Names, File, Calls)).

pgk_driver(Program, Names, File, Calls) :-
    format("%% The cases of ~w, written by coding/compiler/cocolog.pl.~n~n", [File]),
    (   program_has_strings(Program)
    ->  format(":- set_prolog_flag(double_quotes, string).~n", [])
    ;   true
    ),
    format(":- ensure_loaded(~q).~n~n", [File]),
    format("main :-~n    forall(case__(Id, Goal, Out), run__(Id, Goal, Out)).~n~n", []),
    format("run__(Id, Goal, Out) :-~n", []),
    format("    catch(( once(Goal) -> O = value(Out) ; O = failed ), Ball, kind__(Ball, O)),~n", []),
    format("    writeq(case(Id, O)),~n    nl.~n~n", []),
    format("kind__(program_error(K), raised(K)) :- !.~n", []),
    format("kind__(error(evaluation_error(int_overflow), _), raised(int_overflow)) :- !.~n", []),
    format("kind__(error(evaluation_error(float_overflow), _), raised(float_overflow)) :- !.~n", []),
    format("kind__(Ball, error(Ball)).~n~n", []),
    forall(member(Id-call(F, Args), Calls),
           (   once(program_signature(Program, F, PTs, _)),
               memberchk(F-Target, Names),
               maplist(pgk_arg_as, PTs, Args, Args1),
               append(Args1, [Out], All),
               Goal =.. [Target|All],
               write_term(case__(Id, Goal, Out), [quoted(true), variable_names(['Out'=Out])]),
               write('.'), nl
           )).

pgk_arg_as(float, A, F) :- integer(A), !, F is float(A).
pgk_arg_as(list(T), A, L) :- is_list(A), !, maplist(pgk_arg_as(T), A, L).
pgk_arg_as(_, A, A).

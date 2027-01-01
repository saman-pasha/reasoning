%% coding/compiler/cocolog.pl -- the program IR written as Cocolog.
%%
%%     program_cocolog(+Program, -Text)
%%     program_cocolog_driver(+Program, +ProgramFile, +Calls, -Text)
%%     program_cocolog_name(+Program, +Function, -Name)
%%     program_cocolog_clauses(+Program, +Options, -Lines)   (2.45.0, at the end)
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
%%   - A LIST IS list__(N, B) inside the program (since 2.23.0): its
%%     length N, and B, a term items__(...) whose first N arguments are
%%     its elements, so get is arg/3 and len a field, at any length
%%     (through 2.22.0 a Prolog list, which get and len walked: a sieve of
%%     10 000 numbers took 28 s, of 100 000 it takes 0.4). get, set,
%%     insert, remove, sublist, concat and len are helpers the writer adds
%%     at the end of such a file (get__/3, set__/4, insert__/4, remove__/3,
%%     sublist__/4, lconcat__/3, len__/2), which raise index_error where
%%     the IR does; two lists are compared by leq__/2 (each two numbers by
%%     value, so 0.0 is -0.0, which == would tell apart, and the room in B
%%     past N is no element). Since 2.22.0 a list no other variable can
%%     reach is changed in place (coding/ir/owned.pl): set_in__/4 and
%%     remove_in__/3 change B by setarg/3, and insert_in__/4 too where B
%%     has room, else it makes B twice as big; since 2.24.8 the IR's lend
%%     is lend__/2, which makes B lent__(B), a buffer the variable's list
%%     and the list given share, and each change in place copies a lent
%%     B first (own__/3). A function with a list in
%%     its parameters or its value is two predicates: Name__own, which the
%%     program's own calls call, and Name, which makes each Prolog list it
%%     is given a new list__ (in__/2) and its value a Prolog list again
%%     (out__/2), so its caller gives and takes Prolog lists and no list of
%%     its caller is changed.
%%
%% program_cocolog_driver/4 writes a file that loads the program file and
%% runs Calls, each Id-call(Function, Args), printing one line a call,
%% case(Id, Outcome), Outcome value(V), raised(Kind), failed or error(E),
%% as coding/compiler/run.pl reads it.

:- use_module(library(reasoning/coding/ir/program)).

program_cocolog(Program, Text) :-
    pgk_valid(Program),
    Program = program(Name, Defs),
    pgk_names(Defs, Names),
    program_owned(Program, owned(_, ODefs, _)),
    with_output_to(atom(Text), pgk_file(Program, Name, ODefs, Names)).

pgk_valid(Program) :-
    program_check(Program, Errors),
    (   Errors == []
    ->  true
    ;   throw(error(invalid_program(Errors), program_cocolog/2))
    ),
    % a program of systems code (terms, predicates, tables, hosts; since
    % 2.32.0) is not this writer's
    program_systems(Program, Sys),
    (   Sys == []
    ->  true
    ;   throw(error(invalid_program([systems_code(cocolog, Sys)]), program_cocolog/2))
    ).

program_cocolog_name(program(_, Defs), F, Name) :-
    pgk_names(Defs, Names),
    memberchk(F-Name, Names).

%% ---- names ------------------------------------------------------------------------

pgk_names(Defs, Names) :-
    pgk_sys(sys(P, Entries, _)), !,
    findall(F-Name,
            ( member(function(F, _, _, _), Defs),
              (   Entries = [_], memberchk(entry(Name, _, F), Entries) -> true ; atom_concat(P, F, Name) ) ),
            Names).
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
    (   pgk_sys(sys(P, _, _)), \+ sub_atom(Target, 0, _, _, P)
    ->  atom_concat(P, Target, T1)
    ;   T1 = Target
    ),
    format(atom(Name), '~w__~w', [T1, N]).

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
    ->  pgk_string_helpers(Hs), pgk_once_a_file('code_at__/3', Hs)
    ;   true
    ),
    (   program_has_lists(Program)
    ->  pgk_list_helpers(Ls), pgk_once_a_file('get__/3', Ls)
    ;   true
    ).

%% The helpers once a file, however many programs stand in it: clauses
%% written twice would give each answer twice.
pgk_once_a_file(PI, Lines) :-
    format("~n:- if(\\+ current_predicate(~w)).~n", [PI]),
    forall(member(L, Lines), format("~w~n", [L])),
    format("~n:- endif.~n", []).

%% The list helpers, for a program with a list in it.
pgk_list_helpers(
    ['',
     '%% The list helpers of coding/compiler/cocolog.pl. Inside the program a',
     '%% list is list__(N, B): its length N, and B, a term items__(...) whose',
     '%% first N arguments are its elements (B may have more arguments: the',
     '%% room an insert in place grows into), so get and len take the same',
     '%% time at any length. in__/2 and out__/2 make a Prolog list one and',
     '%% back, where the program is called. Each helper raises index_error',
     '%% where the IR raises it. set__/4, insert__/4, remove__/3, sublist__/4,',
     '%% lconcat__/3 and copy__/2 make a new list; set_in__/4, insert_in__/4',
     '%% and remove_in__/3 change a list only one variable can reach',
     '%% (setarg/3), a lent one (lend__/2) copied at its first change.',
     '',
     'in__(X, Y) :-',
     '    (   is_list(X)',
     '    ->  maplist(in__, X, Ys),',
     '        make__(Ys, Y)',
     '    ;   Y=X',
     '    ).',
     '',
     'out__(X, Y) :-',
     '    (   compound(X),',
     '        X=list__(_, _)',
     '    ->  items__(X, Es),',
     '        maplist(out__, Es, Y)',
     '    ;   Y=X',
     '    ).',
     '',
     'make__(Es, list__(N, B)) :-',
     '    length(Es, N),',
     '    B=..[items__|Es].',
     '',
     'items__(list__(N, B0), Es) :-',
     '    buf__(B0, B),',
     '    functor(B, _, C),',
     '    (   C=:=N',
     '    ->  B=..[_|Es]',
     '    ;   take__(1, N, B, Es)',
     '    ).',
     '',
     'take__(I, N, B, Es) :-',
     '    (   I>N',
     '    ->  Es=[]',
     '    ;   arg(I, B, E),',
     '        Es=[E|Es1],',
     '        I1 is I+1,',
     '        take__(I1, N, B, Es1)',
     '    ).',
     '',
     'len__(list__(N, _), N).',
     '',
     'get__(list__(N, B0), I, X) :-',
     '    buf__(B0, B),',
     '    (   I>=0,',
     '        I<N',
     '    ->  P is I+1,',
     '        arg(P, B, X)',
     '    ;   throw(program_error(index_error))',
     '    ).',
     '',
     'set__(L, I, X, L1) :-',
     '    L=list__(N, _),',
     '    (   I>=0,',
     '        I<N',
     '    ->  copy__(L, L1),',
     '        L1=list__(_, B),',
     '        P is I+1,',
     '        setarg(P, B, X)',
     '    ;   throw(program_error(index_error))',
     '    ).',
     '',
     'insert__(L, I, X, L1) :-',
     '    L=list__(N, _),',
     '    (   I>=0,',
     '        I=<N',
     '    ->  items__(L, Es),',
     '        length(Bf, I),',
     '        append(Bf, Af, Es),',
     '        append(Bf, [X|Af], Es1),',
     '        make__(Es1, L1)',
     '    ;   throw(program_error(index_error))',
     '    ).',
     '',
     'remove__(L, I, L1) :-',
     '    L=list__(N, _),',
     '    (   I>=0,',
     '        I<N',
     '    ->  items__(L, Es),',
     '        length(Bf, I),',
     '        append(Bf, [_|Af], Es),',
     '        append(Bf, Af, Es1),',
     '        make__(Es1, L1)',
     '    ;   throw(program_error(index_error))',
     '    ).',
     '',
     'sublist__(L, I, J, S) :-',
     '    L=list__(N, B0),',
     '    buf__(B0, B),',
     '    (   I>=0,',
     '        I=<J,',
     '        J=<N',
     '    ->  From is I+1,',
     '        take__(From, J, B, Es),',
     '        make__(Es, S)',
     '    ;   throw(program_error(index_error))',
     '    ).',
     '',
     'lconcat__(A, B, C) :-',
     '    items__(A, EA),',
     '    items__(B, EB),',
     '    append(EA, EB, E),',
     '    make__(E, C).',
     '',
     'copy__(L, L1) :-',
     '    items__(L, Es),',
     '    make__(Es, L1).',
     '',
     '%% A list lent: the list as it is, its B made lent__(B) (setarg/3),',
     '%% which the list of the variable and the list given share, so the',
     '%% first change of either copies it (own__/3).',
     'lend__(L, L) :-',
     '    L=list__(_, B0),',
     '    (   B0=lent__(_)',
     '    ->  true',
     '    ;   setarg(2, L, lent__(B0))',
     '    ).',
     '',
     '%% The term that holds the elements: of a lent list, the one it shares.',
     'buf__(B0, B) :-',
     '    (   B0=lent__(B1)',
     '    ->  B=B1',
     '    ;   B=B0',
     '    ).',
     '',
     '%% A list of its own: a lent one copied first into a new items__ with',
     '%% room for Room elements (four at least).',
     'own__(L, Room, L1) :-',
     '    L=list__(N, B0),',
     '    (   B0=lent__(B1)',
     '    ->  C is max(4, Room),',
     '        functor(B, items__, C),',
     '        fill__(1, N, B1, B),',
     '        L1=list__(N, B)',
     '    ;   L1=L',
     '    ).',
     '',
     'set_in__(L0, I, X, L) :-',
     '    L0=list__(N, _),',
     '    (   I>=0,',
     '        I<N',
     '    ->  own__(L0, N, L),',
     '        L=list__(_, B),',
     '        P is I+1,',
     '        setarg(P, B, X)',
     '    ;   throw(program_error(index_error))',
     '    ).',
     '',
     'insert_in__(L0, I, X, list__(N1, B)) :-',
     '    L0=list__(N, _),',
     '    (   I>=0,',
     '        I=<N',
     '    ->  N1 is N+1,',
     '        own__(L0, N1, list__(_, B0)),',
     '        room__(N, B0, B),',
     '        up__(N, I, B),',
     '        P is I+1,',
     '        setarg(P, B, X)',
     '    ;   throw(program_error(index_error))',
     '    ).',
     '',
     'remove_in__(L0, I, list__(N1, B)) :-',
     '    L0=list__(N, _),',
     '    (   I>=0,',
     '        I<N',
     '    ->  own__(L0, N, list__(_, B)),',
     '        P is I+2,',
     '        down__(P, N, B),',
     '        N1 is N-1',
     '    ;   throw(program_error(index_error))',
     '    ).',
     '',
     '%% B0 itself where it has room for one more element, else a term of',
     '%% twice its room (four at least) holding its N elements.',
     'room__(N, B0, B) :-',
     '    functor(B0, _, C),',
     '    (   N<C',
     '    ->  B=B0',
     '    ;   C1 is max(4, 2*C),',
     '        functor(B, items__, C1),',
     '        fill__(1, N, B0, B)',
     '    ).',
     '',
     'fill__(I, N, B0, B) :-',
     '    (   I>N',
     '    ->  true',
     '    ;   arg(I, B0, E),',
     '        arg(I, B, E),',
     '        I1 is I+1,',
     '        fill__(I1, N, B0, B)',
     '    ).',
     '',
     '%% The elements at the places I + 1 .. P moved one place up, from P.',
     'up__(P, I, B) :-',
     '    (   P=<I',
     '    ->  true',
     '    ;   arg(P, B, E),',
     '        P1 is P+1,',
     '        setarg(P1, B, E),',
     '        P0 is P-1,',
     '        up__(P0, I, B)',
     '    ).',
     '',
     '%% The elements at the places P .. N moved one place down.',
     'down__(P, N, B) :-',
     '    (   P>N',
     '    ->  true',
     '    ;   arg(P, B, E),',
     '        P0 is P-1,',
     '        setarg(P0, B, E),',
     '        P1 is P+1,',
     '        down__(P1, N, B)',
     '    ).',
     '',
     '%% Two lists equal as the IR says: one length, and each two elements',
     '%% equal (two numbers by value, two lists as lists).',
     'leq__(list__(N, A0), list__(N, B0)) :-',
     '    buf__(A0, A),',
     '    buf__(B0, B),',
     '    leq__(1, N, A, B).',
     '',
     'leq__(I, N, A, B) :-',
     '    (   I>N',
     '    ->  true',
     '    ;   arg(I, A, X),',
     '        arg(I, B, Y),',
     '        (   compound(X),',
     '            X=list__(_, _)',
     '        ->  leq__(X, Y)',
     '        ;   number(X)',
     '        ->  X=:=Y',
     '        ;   X==Y',
     '        ),',
     '        I1 is I+1,',
     '        leq__(I1, N, A, B)',
     '    ).']).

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
    (   pgk_wrapped(Program, F)
    ->  pgk_own_name(Name, Target),
        pgk_public(Name, Target, Ps, T)
    ;   Target = Name
    ),
    nb_setval('$pgk_aux', 0),
    pgk_params(Ps, sc([], []), Sc1, [], Env, Vars),
    pgk_fresh('Return', Out, Sc1, Sc2),
    Ctx = x(Program, Names, Target),
    pgk_stmts(Body, Ctx, Env, k(T, Out, ret), Goal, Sc2, sc(_, VNs), Aux, []),
    (   T == pred -> Args = Vars ; append(Vars, [Out], Args) ),
    Head =.. [Target|Args],
    (   pgk_sys(sys(_, _, _)) -> true ; pgk_comment(Target, Ps, T) ),
    pgk_print(Head, Goal, VNs),
    forall(member(aux(H, G, V), Aux), pgk_print(H, G, V)).

%% A function with a list in its parameters or its value is written as
%% two predicates: Name__own, which the program's own calls call and
%% which takes and gives lists as list__(N, B), and Name, which makes each
%% Prolog list it is given one (in__/2: a new term, so Name__own may
%% change it in place) and the value a Prolog list again (out__/2).
pgk_own_name(Name, Own) :-
    atom_concat(Name, '__own', Own).

pgk_wrapped(Program, F) :-
    once(program_signature(Program, F, PTs, T)),
    (   pgk_list_type(T) -> true ; member(PT, PTs), pgk_list_type(PT) ), !.

pgk_list_type(T) :- nonvar(T), T = list(_).

pgk_public(Name, Own, Ps, T) :-
    pgk_params(Ps, sc([], []), Sc1, [], _, Vars),
    pgk_fresh('Return', Out, Sc1, Sc2),
    pgk_lend(Ps, Vars, Vars1, Ins, Sc2, Sc3),
    append(Vars, [Out], Args),
    Head =.. [Name|Args],
    (   pgk_list_type(T)
    ->  pgk_temp('Return', Out1, Sc3, sc(_, VNs)),
        Outs = [out__(Out1, Out)]
    ;   Out1 = Out, Sc3 = sc(_, VNs), Outs = []
    ),
    append(Vars1, [Out1], OwnArgs),
    Call =.. [Own|OwnArgs],
    append([Ins, [Call], Outs], Goals),
    pgk_conj(Goals, Body),
    pgk_comment(Name, Ps, T),
    pgk_print(Head, Body, VNs),
    nl.

pgk_conj([G], G) :- !.
pgk_conj([G|Gs], (G, C)) :-
    pgk_conj(Gs, C).

pgk_lend([], [], [], [], Sc, Sc).
pgk_lend([param(P, PT)|Ps], [X|Xs], [Y|Ys], Gs, Sc0, Sc) :-
    (   pgk_list_type(PT)
    ->  pgk_capital(P, Cap),
        pgk_temp(Cap, Y, Sc0, Sc1),
        Gs = [in__(X, Y)|Gs1]
    ;   Y = X, Sc1 = Sc0, Gs = Gs1
    ),
    pgk_lend(Ps, Xs, Ys, Gs1, Sc1, Sc).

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
pgk_end(jump(P, Ls), T, Out, Env, Goal) :-
    pgk_values(Ls, Env, Xs),
    pgk_out_arg(T, Xs, Out, Args),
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
%% ---- systems code (since 2.45.0; program_cocolog_clauses/3) -----------------------
%% A predicate's ends are true and fail; a raise is the program's raise
%% helper, which makes swipl's ISO error with the context of the entry; a
%% record is a term of its fields, each set by setarg/3 (undone where the
%% call fails, as the IR says).
pgk_stmt(succeed, _, _, _, _, true, Sc, Sc, A, A).
pgk_stmt(fail, _, _, _, _, fail, Sc, Sc, A, A).
pgk_stmt(throw(E), _, Ctx, Env, _, Goal, Sc0, Sc, A, A) :-
    pgk_args([E], [term], Ctx, Env, [X], Pre, Sc0, Sc),
    pgk_helper(raise, H), G =.. [H, X],
    pgk_and(Pre, G, Goal).
pgk_stmt(throw(E, context(string(P), int(Ar), M)), _, Ctx, Env, _, Goal, Sc0, Sc, A, A) :-
    pgk_args([E], [term], Ctx, Env, [X], Pre, Sc0, Sc),
    atom_string(PA, P),
    (   M = string(MS) -> atom_string(MA, MS) ; true ),
    % cocolint: C2 -- the goal the written program throws, the context swipl's PL_error() makes; no ball is matched here
    pgk_and(Pre, throw(error(X, context(PA/Ar, MA))), Goal).
pgk_stmt(set_field(var(V), F, E), Rest, Ctx, Env, K, Goal, Sc0, Sc, A0, A) :-
    memberchk(e(V, XV, rec(RN)), Env),
    Ctx = x(Program, _, _),
    pgk_field(Program, RN, F, P, FT),
    pgk_args([E], [FT], Ctx, Env, [X], Pre, Sc0, Sc1),
    pgk_stmts(Rest, Ctx, Env, K, GRest, Sc1, Sc, A0, A),
    pgk_and(Pre, setarg(P, XV, X), G1),
    pgk_and(G1, GRest, Goal).
pgk_stmt(reset(var(V)), Rest, Ctx, Env, K, Goal, Sc0, Sc, A0, A) :-
    memberchk(e(V, XV, rec(RN)), Env),
    Ctx = x(program(_, Defs), _, _),
    memberchk(record(RN, Fs), Defs),
    pgk_field_goals(Fs, 1, setarg, XV, Sets),
    pgk_conj(Sets, G0),
    pgk_stmts(Rest, Ctx, Env, K, GRest, Sc0, Sc, A0, A),
    pgk_and(G0, GRest, Goal).
%% (2.75.0) a table's put and remove
pgk_stmt(table_put(Tb, Key, V), Rest, Ctx, Env, K, Goal, Sc0, Sc, A0, A) :- !,
    pgk_table_types(Ctx, Tb, KT, VT, TN),
    pgk_args([Key, V], [KT, VT], Ctx, Env, [XK, XV], Pre, Sc0, Sc1),
    G0 =.. [TN, XK, _], G1 =.. [TN, XK, XV],
    pgk_stmts(Rest, Ctx, Env, K, GRest, Sc1, Sc, A0, A),
    pgk_and(Pre, (retractall(G0), assertz(G1)), Ga),
    pgk_and(Ga, GRest, Goal).
pgk_stmt(table_remove(Tb, Key), Rest, Ctx, Env, K, Goal, Sc0, Sc, A0, A) :- !,
    pgk_table_types(Ctx, Tb, KT, _, TN),
    pgk_args([Key], [KT], Ctx, Env, [XK], Pre, Sc0, Sc1),
    G0 =.. [TN, XK, _],
    pgk_stmts(Rest, Ctx, Env, K, GRest, Sc1, Sc, A0, A),
    pgk_and(Pre, retractall(G0), Ga),
    pgk_and(Ga, GRest, Goal).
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
    ;   pgk_ends(Th)
    ->  pgk_stmts(Th, Ctx, EnvYes, K, GT, Sc1, Sc2, A0, A1),
        append(El, Rest, ElRest),
        pgk_stmts(ElRest, Ctx, EnvNo, K, GE, Sc2, Sc, A1, A)
    ;   pgk_ends(El)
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
    pgk_out_arg(T, LVars, LOut, Args),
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
    pgk_out_arg(T, JVars, JOut, Args),
    Head =.. [J|Args].

%% A predicate (since 2.45.0) has no value: its loops and meeting
%% predicates take no argument for one.
pgk_out_arg(pred, Xs, _, Xs) :- !.
pgk_out_arg(_, Xs, Out, Args) :- append(Xs, [Out], Args).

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
    pgk_helper(slice, H), G =.. [H, XS, XI, XJ, X],
    pgk_and(PreA, G, Pre).
pgk_expr(list(ET, Items), Ctx, Env, val(list__(N, B)), list(ET), Pre, Sc0, Sc) :- !,
    length(Items, N),
    length(Ts, N),
    maplist(=(ET), Ts),
    pgk_args(Items, Ts, Ctx, Env, Xs, Pre, Sc0, Sc),
    B =.. [items__|Xs].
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
pgk_expr(lend(L), Ctx, Env, val(X), list(ET), Pre, Sc0, Sc) :- !,
    pgk_args([L], [list(ET)], Ctx, Env, [XL], PreA, Sc0, Sc1),
    pgk_temp('List', X, Sc1, Sc),
    pgk_and(PreA, lend__(XL, X), Pre).
%% systems code (since 2.45.0): a predicate's call is a bool; a term is
%% made or read by a goal, the readers by the program's helpers, which
%% raise the IR's error where the IR raises one; a record is made by
%% functor/3 (a term of its own at each making, never one the clause
%% holds) and its fields read by arg/3
pgk_expr(call(G, As), Ctx, Env, val(X), bool, Pre, Sc0, Sc) :-
    pgk_pred(Ctx, G), !,
    pgk_test(call(G, As), Ctx, Env, Call, Sc0, Sc1),
    pgk_temp('Bool', X, Sc1, Sc),
    Pre = ( Call -> X = true ; X = false ).
pgk_expr(E, Ctx, Env, val(X), bool, Pre, Sc0, Sc) :-
    pgk_term_test(E), !,
    pgk_test(E, Ctx, Env, G, Sc0, Sc1),
    pgk_temp('Bool', X, Sc1, Sc),
    Pre = ( G -> X = true ; X = false ).
pgk_expr(t_string(S), Ctx, Env, val(X), term, Pre, Sc0, Sc) :- !,
    pgk_args([S], [string], Ctx, Env, [X], Pre, Sc0, Sc).
pgk_expr(t_int(I), Ctx, Env, val(X), term, Pre, Sc0, Sc) :- !,
    pgk_args([I], [int], Ctx, Env, [X], Pre, Sc0, Sc).
pgk_expr(t_nil, _, _, val([]), term, true, Sc, Sc) :- !.
pgk_expr(t_var, _, _, val(X), term, true, Sc0, Sc) :- !,
    pgk_temp('T', X, Sc0, Sc).
pgk_expr(t_atom(S), Ctx, Env, val(X), term, Pre, Sc0, Sc) :- !,
    pgk_args([S], [string], Ctx, Env, [XS], PreA, Sc0, Sc1),
    pgk_temp('Atom', X, Sc1, Sc),
    pgk_and(PreA, atom_string(X, XS), Pre).
pgk_expr(t_cons(H, R), Ctx, Env, val(X), term, Pre, Sc0, Sc) :- !,
    pgk_args([H, R], [term, term], Ctx, Env, [XH, XR], PreA, Sc0, Sc1),
    pgk_temp('List', X, Sc1, Sc),
    pgk_and(PreA, X = [XH|XR], Pre).
pgk_expr(t_compound(string(N), []), _, _, val(A), term, true, Sc, Sc) :- !,
    atom_string(A, N).
pgk_expr(t_compound(string(N), As), Ctx, Env, val(X), term, Pre, Sc0, Sc) :- !,
    length(As, K), length(Ts, K), maplist(=(term), Ts),
    pgk_args(As, Ts, Ctx, Env, Xs, PreA, Sc0, Sc1),
    atom_string(A, N), T =.. [A|Xs],
    pgk_temp('Term', X, Sc1, Sc),
    pgk_and(PreA, X = T, Pre).
pgk_expr(t_compound(N, As), Ctx, Env, val(X), term, Pre, Sc0, Sc) :- !,
    length(As, K), length(Ts, K), maplist(=(term), Ts),
    pgk_args([N|As], [string|Ts], Ctx, Env, [XN|Xs], PreA, Sc0, Sc1),
    pgk_temp('Name', XA, Sc1, Sc2),
    pgk_temp('Term', X, Sc2, Sc),
    pgk_and(PreA, (atom_string(XA, XN), X =.. [XA|Xs]), Pre).
pgk_expr(E, Ctx, Env, val(X), T, Pre, Sc0, Sc) :-
    pgk_term_reader(E, Base, Args, PTs, T, Temp), !,
    pgk_args(Args, PTs, Ctx, Env, Xs, PreA, Sc0, Sc1),
    pgk_temp(Temp, X, Sc1, Sc),
    pgk_helper(Base, H), append(Xs, [X], HAs), G =.. [H|HAs],
    pgk_and(PreA, G, Pre).
%% (2.75.0) a table's entry and whether it has one
pgk_expr(table_get(Tb, Key), Ctx, Env, val(X), VT, Pre, Sc0, Sc) :- !,
    pgk_table_types(Ctx, Tb, KT, VT, TN),
    pgk_args([Key], [KT], Ctx, Env, [XK], PreK, Sc0, Sc1),
    pgk_temp('Value', X, Sc1, Sc),
    pgk_helper(table_get, H), G =.. [H, TN, XK, X],
    pgk_and(PreK, G, Pre).
pgk_expr(table_has(Tb, Key), Ctx, Env, val(X), bool, Pre, Sc0, Sc) :- !,
    pgk_table_types(Ctx, Tb, KT, _, TN),
    pgk_args([Key], [KT], Ctx, Env, [XK], PreK, Sc0, Sc1),
    pgk_temp('Bool', X, Sc1, Sc),
    pgk_helper(table_has, H), G =.. [H, TN, XK, X],
    pgk_and(PreK, G, Pre).
pgk_expr(new_record(RN), Ctx, _, val(X), rec(RN), Pre, Sc0, Sc) :- !,
    Ctx = x(program(_, Defs), _, _),
    memberchk(record(RN, Fs), Defs),
    length(Fs, N),
    pgk_record_name(RN, F),
    pgk_temp('Rec', X, Sc0, Sc),
    pgk_field_goals(Fs, 1, arg, X, Sets),
    pgk_conj([functor(X, F, N)|Sets], Pre).
pgk_expr(field(var(V), F), Ctx, Env, val(X), FT, arg(P, XV, X), Sc0, Sc) :- !,
    memberchk(e(V, XV, rec(RN)), Env),
    Ctx = x(Program, _, _),
    pgk_field(Program, RN, F, P, FT),
    pgk_capital(F, Cap),
    pgk_temp(Cap, X, Sc0, Sc).
pgk_expr(var(V), _, Env, val(X), T, true, Sc, Sc) :-
    memberchk(e(V, X, T), Env).
pgk_expr(call(G, As), Ctx, Env, val(X), T, Pre, Sc0, Sc) :-
    Ctx = x(Program, Names, _),
    once(program_signature(Program, G, PTs, T)),
    pgk_args(As, PTs, Ctx, Env, Vals, PreA, Sc0, Sc1),
    pgk_temp('Value', X, Sc1, Sc),
    memberchk(G-Target0, Names),
    (   pgk_wrapped(Program, G) -> pgk_own_name(Target0, Target) ; Target = Target0 ),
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
    pgk_helper(code_at, H), G =.. [H, XA, XB, X],
    pgk_and(PreA, G, Pre).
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
    (   AT == string -> G = string_length(XA, X) ; G = len__(XA, X) ),
    pgk_and(PreA, G, Pre).
pgk_expr(unary(Op, A), Ctx, Env, val(X), T, Pre, Sc0, Sc) :-
    pgk_string_op(Op, AT, T, Temp, Base), !,
    pgk_helper(Base, Name),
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
pgk_string_op(char, int, string, 'Text', char).
pgk_string_op(str, int, string, 'Text', str).
pgk_string_op(parse, string, int, 'Number', parse).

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
%% systems code (since 2.45.0): a predicate's call is its goal; a term's
%% kind, a unification, identity and one cell are Cocolog's own tests
pgk_test(call(G, As), Ctx, Env, Goal, Sc0, Sc) :-
    pgk_pred(Ctx, G), !,
    Ctx = x(Program, Names, _),
    once(program_signature(Program, G, PTs, _)),
    pgk_args(As, PTs, Ctx, Env, Vals, PreA, Sc0, Sc),
    memberchk(G-Target, Names),
    Call =.. [Target|Vals],
    pgk_and(PreA, Call, Goal).
pgk_test(t_is(K, A), Ctx, Env, Goal, Sc0, Sc) :- !,
    pgk_args([A], [term], Ctx, Env, [X], PreA, Sc0, Sc),
    pgk_kind(K, X, G),
    pgk_and(PreA, G, Goal).
pgk_test(unify(A, B), Ctx, Env, Goal, Sc0, Sc) :- !,
    pgk_args([A, B], [term, term], Ctx, Env, [XA, XB], PreA, Sc0, Sc),
    pgk_and(PreA, XA = XB, Goal).
pgk_test(term_eq(A, B), Ctx, Env, Goal, Sc0, Sc) :- !,
    pgk_args([A, B], [term, term], Ctx, Env, [XA, XB], PreA, Sc0, Sc),
    pgk_and(PreA, XA == XB, Goal).
pgk_test(same_cell(A, B), Ctx, Env, Goal, Sc0, Sc) :- !,
    pgk_args([A, B], [term, term], Ctx, Env, [XA, XB], PreA, Sc0, Sc),
    pgk_and(PreA, same_term(XA, XB), Goal).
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
        ( Op == eq -> Test = leq__(XA, XB) ; Test = (\+ leq__(XA, XB)) )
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
    (   pgk_sys(sys(_, _, _))
    ->  pgk_sys_list_goals(Body, Body1),
        (   Body1 == true -> C = Head ; C = (Head :- Body1) ),
        write_term(C, Opts), write('.'), nl
    ;   pgk_print_laid(Head, Body, Opts)
    ).

pgk_print_laid(Head, Body, Opts) :-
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
    format(":- initialization(cases__, main).~n~n", []),
    format("cases__ :-~n    forall(case__(Id, Goal, Out), run__(Id, Goal, Out)).~n~n", []),
    format("run__(Id, Goal, Out) :-~n", []),
    % a second answer is asked for: once/1 would hide that the clauses of a
    % predicate stand twice, in this file and in one that it loads
    format("    catch(( once(findnsols(2, Out, Goal, Os)),~n", []),
    format("            ( Os = [V] -> O = value(V) ; Os == [] -> O = failed ; O = error(more_than_one_answer) ) ),~n", []),
    format("          Ball, kind__(Ball, O)),~n", []),
    format("    writeq(case(Id, O)),~n    nl.~n~n", []),
    format("kind__(program_error(K), raised(K)) :- !.~n", []),
    format("kind__(error(evaluation_error(int_overflow), _), raised(int_overflow)) :- !.~n", []),
    format("kind__(error(evaluation_error(float_overflow), _), raised(float_overflow)) :- !.~n", []),
    format("kind__(Ball, error(Ball)).~n~n", []),
    format(":- dynamic(case__/3).~n~n", []),
    %% a call that the program has no function for is not written
    forall(( member(Id-call(F, Args), Calls),
             once(program_signature(Program, F, PTs, _)),
             memberchk(F-Target, Names),
             once(maplist(pgk_arg_as, PTs, Args, Args1)) ),
           (   append(Args1, [Out], All),
               Goal =.. [Target|All],
               write_term(case__(Id, Goal, Out), [quoted(true), variable_names(['Out'=Out])]),
               write('.'), nl
           )).

pgk_arg_as(float, A, F) :- integer(A), !, F is float(A).
pgk_arg_as(list(T), A, L) :- is_list(A), !, maplist(pgk_arg_as(T), A, L).
pgk_arg_as(_, A, A).

%% ---- systems code (since 2.45.0) --------------------------------------------------
%%
%%     program_cocolog_clauses(+Program, +Options, -Lines)
%%
%% A program of systems code (a predicate, terms, records, and since
%% 2.75.0 tables, since 2.76.0 lists; not a host, which is the target's
%% own C function and no Prolog half can call it) written as clauses for a
%% system's Prolog half, one
%% clause a line: Options prefix(P), the start of every name the program
%% makes (`$coco_rs_normalize_space_'), and entries(Es), each
%% entry(Name, Arity, F), the function F written under the public name
%% Name. A raise is error(Formal, context(system:Name/Arity, _)) where the
%% program has one entry, as swipl's PL_error() names the foreign
%% predicate it raises in; with more than one, the context is unbound.
%% The lines begin by setting double_quotes to string and end by setting
%% it back to codes, so a string of the IR is a Cocolog string.

program_cocolog_clauses(Program, Options, Lines) :-
    program_check(Program, Errors),
    (   Errors == [] -> true
    ;   throw(error(invalid_program(Errors), program_cocolog_clauses/3))
    ),
    program_systems(Program, Sys),
    subtract(Sys, [pred, term, record, table], Bad),
    (   Bad == [] -> true
    ;   throw(error(invalid_program([systems_code(cocolog, Bad)]), program_cocolog_clauses/3))
    ),
    memberchk(prefix(P), Options),
    (   memberchk(entries(Es), Options) -> true ; Es = [] ),
    (   Es = [entry(N, A, _)] -> Ctx = context(system:N/A, _) ; true ),
    setup_call_cleanup(nb_setval('$pgk_sys', sys(P, Es, Ctx)),
                       pgk_sys_text(Program, P, Text),
                       nb_setval('$pgk_sys', none)),
    atomic_list_concat(Ls0, '\n', Text),
    exclude(==(''), Ls0, Ls1),
    append([[':- set_prolog_flag(double_quotes, string).'], Ls1,
            [':- set_prolog_flag(double_quotes, codes).']], Lines).

pgk_sys_text(Program, P, Text) :-
    Program = program(_, Defs),
    pgk_names(Defs, Names),
    nb_setval('$pgk_used', []),
    (   program_has_lists(Program)
    ->  pgk_list_helper_clauses(LCs),
        findall(N/A, ( member(C, LCs), ( C = (H :- _) -> true ; H = C ), functor(H, N, A) ), LPIs0),
        sort(LPIs0, LPIs),
        nb_setval('$pgk_sys_lists', lists(P, LPIs))
    ;   nb_setval('$pgk_sys_lists', none), LCs = []
    ),
    with_output_to(atom(T1),
                   forall(member(D, Defs),
                          ( D = function(_, _, _, _) -> pgk_function(Program, Names, D) ; true ))),
    with_output_to(atom(T0), pgk_entry_wrappers(Defs, Names)),
    with_output_to(atom(TT), pgk_tables(Defs)),
    nb_getval('$pgk_used', Used0),
    pgk_helper_closure(Used0, Used),
    nb_getval('$pgk_sys', sys(_, _, Ctx)),
    with_output_to(atom(T2),
                   forall(( member(B, Used), pgk_sys_helper(B, Ctx, C0) ),
                          ( pgk_rename_helpers(C0, P, C), pgk_print_clause(C) ))),
    with_output_to(atom(T3),
                   forall(member(C, LCs), ( pgk_sys_list_clause(C, C1), pgk_print_clause(C1) ))),
    nb_setval('$pgk_sys_lists', none),
    atomic_list_concat([TT, T0, T1, T2, T3], Text).

%% (2.76.0) A LIST OF SYSTEMS CODE is written as a program's own file
%% writes it (list__(N, B), the helpers of pgk_list_helpers/1), but the
%% helpers' predicates take the program's prefix where a goal names them
%% -- a clause's head, a goal of its body, a closure maplist/N calls --
%% so two programs in one half define helpers of their own; list__,
%% items__ and lent__ as data keep their names. The helpers are read from
%% their text, a clause ending at a line that ends with its full stop.
pgk_list_helper_clauses(Cs) :-
    pgk_list_helpers(Ls),
    pgk_clause_texts(Ls, [], Ts),
    findall(C, ( member(T, Ts), term_to_atom(C, T) ), Cs).

pgk_clause_texts([], _, []).
pgk_clause_texts([L|Ls], Acc, Ts) :-
    (   ( L == '' ; sub_atom(L, 0, _, _, '%') )
    ->  pgk_clause_texts(Ls, Acc, Ts)
    ;   append(Acc, [L], Acc1),
        (   sub_atom(L, _, 1, 0, '.')
        ->  atomic_list_concat(Acc1, '\n', T), Ts = [T|Ts1],
            pgk_clause_texts(Ls, [], Ts1)
        ;   pgk_clause_texts(Ls, Acc1, Ts)
        )
    ).

pgk_sys_list_clause((H :- B), (H1 :- B1)) :- !,
    pgk_sys_list_goal(H, H1), pgk_sys_list_goals(B, B1).
pgk_sys_list_clause(H, H1) :-
    pgk_sys_list_goal(H, H1).

%% a body's goals, the list helpers' renamed where the program has lists
pgk_sys_list_goals(B, B1) :-
    (   nb_current('$pgk_sys_lists', lists(_, _)) -> pgk_sys_list_walk(B, B1) ; B1 = B ).

pgk_sys_list_walk(G, G) :- var(G), !.
pgk_sys_list_walk((A, B), (A1, B1)) :- !, pgk_sys_list_walk(A, A1), pgk_sys_list_walk(B, B1).
pgk_sys_list_walk((A ; B), (A1 ; B1)) :- !, pgk_sys_list_walk(A, A1), pgk_sys_list_walk(B, B1).
pgk_sys_list_walk((A -> B), (A1 -> B1)) :- !, pgk_sys_list_walk(A, A1), pgk_sys_list_walk(B, B1).
pgk_sys_list_walk((A *-> B), (A1 *-> B1)) :- !, pgk_sys_list_walk(A, A1), pgk_sys_list_walk(B, B1).
pgk_sys_list_walk(\+ A, \+ A1) :- !, pgk_sys_list_walk(A, A1).
pgk_sys_list_walk(findall(T, G, L), findall(T, G1, L)) :- !, pgk_sys_list_walk(G, G1).
pgk_sys_list_walk(forall(C, A), forall(C1, A1)) :- !, pgk_sys_list_walk(C, C1), pgk_sys_list_walk(A, A1).
pgk_sys_list_walk(catch(G, E, R), catch(G1, E, R1)) :- !, pgk_sys_list_walk(G, G1), pgk_sys_list_walk(R, R1).
pgk_sys_list_walk(G, G1) :-
    compound(G), G =.. [maplist, F|As], atom(F), !,
    length(As, N), pgk_sys_list_name(F, N, F1), G1 =.. [maplist, F1|As].
pgk_sys_list_walk(G, G1) :-
    pgk_sys_list_goal(G, G1).

pgk_sys_list_goal(G, G1) :-
    (   callable(G), functor(G, N, A), pgk_sys_list_name(N, A, N1), N1 \== N
    ->  G =.. [_|As], G1 =.. [N1|As]
    ;   G1 = G
    ).

pgk_sys_list_name(N, A, N1) :-
    nb_getval('$pgk_sys_lists', lists(P, PIs)),
    (   memberchk(N/A, PIs) -> atom_concat(P, N, N1) ; N1 = N ).

%% (2.75.0) A TABLE OF SYSTEMS CODE is a dynamic predicate of the half,
%% `<prefix>tab_<Table>'(Key, Value), its first entries (the state the
%% system starts with) its first clauses: the state is the store's, where
%% a C table is the process's. table_get/2 of a key not there raises
%% key_error, as the IR's reference does.
pgk_tables(Defs) :-
    forall(( member(D, Defs), ( D = table(Tb, _, _, Init) -> true ; D = table(Tb, _, _), Init = [] ) ),
           ( pgk_table_name(Tb, TN),
             format(":- dynamic(~q).~n", [TN/2]),
             forall(member(K-V, Init), ( pgk_table_value(K, XK), pgk_table_value(V, XV),
                                         F =.. [TN, XK, XV], format("~q.~n", [F]) )) )).

pgk_table_name(Tb, TN) :-
    pgk_sys(sys(P, _, _)),
    atomic_list_concat([P, tab_, Tb], TN).

%% a first entry's literal: an int, a string or a bool as the IR keeps it
pgk_table_value(int(N), N) :- !.
pgk_table_value(string(S), X) :- !, ( string(S) -> X = S ; atom_string(S, X) ).
pgk_table_value(bool(B), B) :- !.
pgk_table_value(X, X).

%% (2.56.0) THE CONTEXT OF A RAISE WHERE A PROGRAM HAS MORE THAN ONE ENTRY.
%% Each function is written under its `$' name, and each entry is a clause
%% of its own that calls it under a catch: a raise names no predicate (the
%% helper raise/1 cannot know whose call it is in), and the catch names
%% the entry in a context the raise left unbound, as swipl's PL_error()
%% names the foreign predicate whose C is running -- the entry called,
%% also where its C calls another entry's function, as the program's own
%% calls do here. A context bound already is kept.
pgk_entry_wrappers(Defs, Names) :-
    (   pgk_sys(sys(_, Es, _)), Es = [_, _|_]
    ->  forall(( member(entry(N, A, F), Es), memberchk(function(F, Ps, T, _), Defs), memberchk(F-Int, Names) ),
               ( length(Ps, NP), ( T == pred -> NA = NP ; NA is NP + 1 ),
                 length(Vs, NA),
                 pgk_arg_names(Vs, 1, VNs0),
                 Head =.. [N|Vs], Call =.. [Int|Vs],
                 % cocolint: C2 -- the ball an entry raised, its context named as swipl's PL_error() names it
                 Goal = catch(Call, error(EF, EC), ( var(EC) -> throw(error(EF, context(system:N/A, _))) ; throw(error(EF, EC)) )),
                 append(VNs0, ['Formal'=EF, 'Context'=EC], VNs),
                 pgk_print(Head, Goal, VNs) ))
    ;   true
    ).

pgk_arg_names([], _, []).
pgk_arg_names([V|Vs], I, [N=V|NVs]) :-
    format(atom(N), 'A~w', [I]), I1 is I + 1,
    pgk_arg_names(Vs, I1, NVs).

pgk_sys(S) :- nb_current('$pgk_sys', S0), !, S = S0.
pgk_sys(none).

%% A helper's name: Base__ in a program's file, the prefix and Base in
%% systems code, where the use is noted so the helper is written after
pgk_helper(Base, Name) :-
    pgk_sys(sys(P, _, _)), !,
    atom_concat(P, Base, Name),
    nb_getval('$pgk_used', U0),
    (   memberchk(Base, U0) -> true ; nb_setval('$pgk_used', [Base|U0]) ).
pgk_helper(Base, Name) :-
    atom_concat(Base, '__', Name).

pgk_helper_closure(U0, U) :-
    findall(D, ( member(B, U0), pgk_helper_needs(B, D) ), Ds),
    append(U0, Ds, U1),
    sort(U1, U2),
    (   U2 == U0 -> U = U2 ; sort(U0, S0), ( U2 == S0 -> U = U2 ; pgk_helper_closure(U2, U) ) ).

pgk_helper_needs(parse, digit).

pgk_pred(x(Program, _, _), G) :-
    once(program_signature(Program, G, _, pred)).

pgk_term_test(t_is(_, _)).
pgk_term_test(unify(_, _)).
pgk_term_test(term_eq(_, _)).
pgk_term_test(same_cell(_, _)).

%% A term read by a helper: its base name, its operands and their types,
%% its type and the base of its value's name.
pgk_term_reader(t_char(I), t_char, [I], [int], term, 'Atom').
pgk_term_reader(t_codes(S, R), t_codes, [S, R], [string, term], term, 'List').
pgk_term_reader(t_chars(S, R), t_chars, [S, R], [string, term], term, 'List').
pgk_term_reader(atom_text(A), atom_text, [A], [term], string, 'Text').
pgk_term_reader(atomic_text(A), atomic_text, [A], [term], string, 'Text').
pgk_term_reader(written_text(A), written_text, [A], [term], string, 'Text').
pgk_term_reader(quoted_text(A), quoted_text, [A], [term], string, 'Text').
pgk_term_reader(canonical_text(A), canonical_text, [A], [term], string, 'Text').
pgk_term_reader(atom_char(A), atom_char, [A], [term], int, 'Code').
pgk_term_reader(string_char(A), string_char, [A], [term], int, 'Code').
pgk_term_reader(int_value(A), int_value, [A], [term], int, 'Int').
pgk_term_reader(functor_name(A), functor_name, [A], [term], string, 'Name').
pgk_term_reader(functor_arity(A), functor_arity, [A], [term], int, 'Arity').
pgk_term_reader(arg(I, A), arg_of, [I, A], [int, term], term, 'Arg').
pgk_term_reader(head(A), head_of, [A], [term], term, 'Head').
pgk_term_reader(tail(A), tail_of, [A], [term], term, 'Tail').

%% A term's kind as a Cocolog test.
pgk_kind(var, X, var(X)).
pgk_kind(atom, X, atom(X)).
pgk_kind(integer, X, integer(X)).
pgk_kind(float, X, float(X)).
pgk_kind(number, X, number(X)).
pgk_kind(atomic, X, atomic(X)).
pgk_kind(string, X, string(X)).
pgk_kind(compound, X, compound(X)).
pgk_kind(callable, X, callable(X)).
pgk_kind(cons, X, (compound(X), X = [_|_])).
pgk_kind(nil, X, X == []).

%% A record's field: its place in the record's term, from 1, and its type.
pgk_field(program(_, Defs), RN, F, P, FT) :-
    memberchk(record(RN, Fs), Defs),
    nth1(P, Fs, field(F, FT, _)), !.

pgk_record_name(RN, F) :-
    (   pgk_sys(sys(P, _, _)) -> atom_concat(P, RN, F) ; F = RN ).

%% The goals that give each field of a record X its default, in order (a
%% walk: findall/3 would copy X). arg/3 binds a field of a new record,
%% and gives none to a field whose default is none; setarg/3 sets each.
pgk_field_goals([], _, _, _, []).
pgk_field_goals([field(_, _, D0)|Fs], I, How, X, Gs) :-
    pgk_default(D0, D),
    (   How == arg, D0 == none -> Gs = Gs1 ; G =.. [How, I, X, D], Gs = [G|Gs1] ),
    I1 is I + 1,
    pgk_field_goals(Fs, I1, How, X, Gs1).

%% A field's default as a Cocolog value: none, a fresh variable.
pgk_default(int(N), N).
pgk_default(float(X), X).
pgk_default(bool(B), B).
pgk_default(string(S), S).
pgk_default(none, _).

%% The paths of a predicate end in succeed, fail or a raise as well.
pgk_ends(Stmts) :-
    last(Stmts, S),
    pgk_end_stmt(S).

pgk_end_stmt(return(_)).
pgk_end_stmt(return).
pgk_end_stmt(raise(_)).
pgk_end_stmt(succeed).
pgk_end_stmt(fail).
pgk_end_stmt(throw(_)).
pgk_end_stmt(throw(_, _)).
pgk_end_stmt(if(_, Th, El)) :- pgk_ends(Th), pgk_ends(El).

%% A clause on a line: quoted, a variable met once `_', the others named.
pgk_print_clause(C) :-
    copy_term(C, C1),
    numbervars(C1, 0, _, [singletons(true)]),
    write_term(C1, [quoted(true), numbervars(true), spacing(next_argument)]),
    write('.'), nl.

%% The helpers' names in systems code: the prefix before each.
pgk_rename_helpers(X, P, Y) :-
    (   var(X) -> Y = X
    ;   atom(X) -> ( pgk_sys_helper_name(X) -> atom_concat(P, X, Y) ; Y = X )
    ;   compound(X)
    ->  X =.. [F|As],
        maplist([A, B]>>pgk_rename_helpers(A, P, B), As, Bs),
        (   pgk_sys_helper_name(F) -> atom_concat(P, F, F1) ; F1 = F ),
        Y =.. [F1|Bs]
    ;   Y = X
    ).

%% (2.75.0) a table's key and value types and its predicate's name
pgk_table_types(x(program(_, Defs), _, _), Tb, KT, VT, TN) :-
    (   memberchk(table(Tb, KT, VT, _), Defs) -> true ; memberchk(table(Tb, KT, VT), Defs) ),
    pgk_table_name(Tb, TN).

pgk_sys_helper_name(N) :-
    memberchk(N, [raise, code_at, slice, char, str, parse, digit, t_char, t_codes, t_chars, table_get, table_has,
                  atom_text, atomic_text, written_text, quoted_text, canonical_text, atom_char, string_char, int_value, functor_name, functor_arity,
                  arg_of, head_of, tail_of]).

%% The helpers of systems code, each written once with its base names; the
%% prefix is put before them as they are written. raise takes the
%% program's context, and makes a type error of an unbound culprit an
%% instantiation error (swipl's PL_error()).
pgk_sys_helper(raise, Ctx,
               ( raise(F) :-
                     (   F = type_error(T, C), var(C), T \== variable
                     ->  E = instantiation_error
                     ;   E = F
                     ),
                     throw(error(E, Ctx)) )).
pgk_sys_helper(table_get, _,
               ( table_get(T, K, V) :- call(T, K, V0) -> V = V0 ; throw(program_error(key_error)) )).
pgk_sys_helper(table_has, _,
               ( table_has(T, K, B) :- call(T, K, _) -> B = true ; B = false )).
pgk_sys_helper(code_at, _,
               ( code_at(S, I, C) :-
                     string_length(S, N),
                     (   I >= 0, I < N
                     ->  P is I + 1, string_code(P, S, C)
                     ;   throw(program_error(index_error))
                     ) )).
pgk_sys_helper(slice, _,
               ( slice(S, I, J, T) :-
                     string_length(S, N),
                     (   I >= 0, I =< J, J =< N
                     ->  L is J - I, sub_string(S, I, L, _, T)
                     ;   throw(program_error(index_error))
                     ) )).
pgk_sys_helper(char, _,
               ( char(C, S) :-
                     (   C >= 1, C =< 1114111, \+ ( C >= 55296, C =< 57343 )
                     ->  string_codes(S, [C])
                     ;   throw(program_error(invalid_code))
                     ) )).
pgk_sys_helper(str, _, ( str(N, S) :- number_codes(N, Cs), string_codes(S, Cs) )).
pgk_sys_helper(parse, _,
               ( parse(S, V) :-
                     string_codes(S, Cs),
                     (   Cs = [0'-|Ds] -> Sign = neg ; Ds = Cs, Sign = pos ),
                     (   Ds \== [], \+ ( member(D, Ds), \+ between(0'0, 0'9, D) )
                     ->  foldl(digit, Ds, 0, V0),
                         (   Sign == neg -> V = V0 ; V is -V0 )
                     ;   throw(program_error(not_a_number))
                     ) )).
pgk_sys_helper(digit, _, ( digit(D, V0, V) :- V is V0 * 10 - (D - 0'0) )).
pgk_sys_helper(t_char, _,
               ( t_char(I, X) :-
                     (   I >= 0, I =< 1114111 -> char_code(X, I) ; throw(program_error(invalid_code)) ) )).
pgk_sys_helper(t_codes, _, ( t_codes(S, R, X) :- string_codes(S, Cs), append(Cs, R, X) )).
pgk_sys_helper(t_chars, _, ( t_chars(S, R, X) :- string_chars(S, Cs), append(Cs, R, X) )).
pgk_sys_helper(atom_text, _,
               ( atom_text(A, S) :-
                     (   atom(A) -> atom_string(A, S)
                     ;   A == [] -> S = "[]"
                     ;   throw(program_error(term_kind))
                     ) )).
pgk_sys_helper(atomic_text, _,
               ( atomic_text(A, S) :-
                     (   string(A) -> S = A
                     ;   atomic(A) -> format(string(S), '~w', [A])
                     ;   throw(program_error(term_kind))
                     ) )).
%% (2.81.0) any term written, as PL_get_text's CVT_WRITE, CVT_WRITEQ and
%% CVT_WRITE_CANONICAL write it
pgk_sys_helper(written_text, _,
               ( written_text(A, S) :- with_output_to(string(S), write_term(A, [numbervars(true)])) )).
pgk_sys_helper(quoted_text, _,
               ( quoted_text(A, S) :- with_output_to(string(S), write_term(A, [quoted(true), numbervars(true)])) )).
pgk_sys_helper(canonical_text, _,
               ( canonical_text(A, S) :- with_output_to(string(S), write_term(A, [quoted(true), ignore_ops(true), numbervars(true)])) )).
pgk_sys_helper(atom_char, _,
               ( atom_char(A, C) :-
                     (   atom(A) -> ( atom_length(A, 1) -> char_code(A, C) ; C = -1 )
                     ;   A == [] -> C = -1
                     ;   throw(program_error(term_kind))
                     ) )).
pgk_sys_helper(string_char, _,
               ( string_char(A, C) :-
                     (   string(A), string_length(A, 1) -> string_code(1, A, C) ; C = -1 ) )).
pgk_sys_helper(int_value, _,
               ( int_value(A, I) :- ( integer(A) -> I = A ; throw(program_error(term_kind)) ) )).
pgk_sys_helper(functor_name, _,
               ( functor_name(A, S) :-
                     (   A == []
                     ->  S = "[]"
                     ;   ( atom(A) ; compound(A), \+ A = [_|_] )
                     ->  functor(A, N, _), atom_string(N, S)
                     ;   throw(program_error(term_kind))
                     ) )).
pgk_sys_helper(functor_arity, _,
               ( functor_arity(A, N) :-
                     (   ( atom(A) ; A == [] ; compound(A), \+ A = [_|_] )
                     ->  functor(A, _, N)
                     ;   throw(program_error(term_kind))
                     ) )).
pgk_sys_helper(arg_of, _,
               ( arg_of(I, A, X) :-
                     (   compound(A), \+ A = [_|_]
                     ->  functor(A, _, N),
                         (   I >= 1, I =< N -> arg(I, A, X) ; throw(program_error(index_error)) )
                     ;   throw(program_error(term_kind))
                     ) )).
pgk_sys_helper(head_of, _,
               ( head_of(A, H) :- ( compound(A), A = [H0|_] -> H = H0 ; throw(program_error(term_kind)) ) )).
pgk_sys_helper(tail_of, _,
               ( tail_of(A, T) :- ( compound(A), A = [_|T0] -> T = T0 ; throw(program_error(term_kind)) ) )).

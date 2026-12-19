%% coding/ir/program.pl -- a program as a term: the IR the writers compile.
%%
%%     program_check(+Program, -Errors)
%%     program_call(+Program, +Function, +Args, -Outcome)
%%     program_call(+Program, +Function, +Args, +Options, -Outcome)
%%     program_signature(+Program, ?Function, -ParamTypes, -Type)
%%     program_expr_type(+Program, +Vars, +Expr, -Type)
%%     program_stmts_vars(+Program, +Vars, +Stmts, -VarsAfter)
%%     program_reads(+Terms, -Names)
%%     program_ends(+Stmts)
%%     program_has_strings(+Program)
%%     program_has_lists(+Program)
%%     program_values(?Set, ?Values)
%%     program_systems(+Program, -Parts)
%%
%% A PROGRAM IS A TERM, written in no programming language, and each
%% writer (coding/compiler/) makes it the source of one language. The
%% meaning of every construct is fixed HERE, once, and a writer must
%% produce code that has that meaning in its language: an integer is 64
%% bits in every target, a division of integers truncates in every
%% target, and a division by zero raises the same kind in every target.
%% No meaning is borrowed from a target. program_call/4 is the reference:
%% it runs the IR itself, and a writer's program must give the same
%% outcome for every call (test/program.pl holds them to it).
%%
%%     program(Name, Functions)
%%     function(Name, Params, Type, Body)      Params [param(Name, Type)]
%%
%% A type is int (a signed 64-bit integer), float (an IEEE double), bool
%% (true or false), string (since 2.6.0: a sequence of Unicode code
%% points, each from 1 to 0x10FFFF and none a surrogate, 0xD800 to
%% 0xDFFF; no NUL, at which the text of many a tool stops), list(T)
%% (since 2.7.0: a sequence of values of the type T, one of these types,
%% a list too), or, as a function's type alone, none. A list is a value
%% as an int is: no construct changes one, and set, insert, remove and
%% the rest make a new list. Two list types fit only where they are the
%% same: a list(int) is no list(float), though an int element of a
%% list(float) literal is made a float (set and insert take a value of
%% the element type itself: float(X) where X is an int). A tree is a list of nodes, each a list, its children the
%% indexes of other nodes. A body is a list of statements:
%%
%%     assign(Var, Expr)          the first assignment defines Var, its
%%                                type the expression's; a later one
%%                                keeps that type (an int to a float
%%                                variable is made a float)
%%     if(Cond, Then, Else)       Then and Else lists of statements
%%     while(Cond, Body)
%%     return(Expr)               the function's value (an int to a
%%                                float function is made a float)
%%     return                     a function of type none
%%     raise(Kind)                ends the call with the error Kind, an
%%                                atom
%%     do(call(F, Args))          a call for its effect; its value is
%%                                dropped
%%
%% An expression:
%%
%%     int(N)  float(F)  bool(true)  bool(false)  var(Name)
%%     string(S)                  S a string (a Prolog string) of the
%%                                code points above
%%     call(F, Args)              an int argument to a float parameter
%%                                is made a float
%%     slice(S, I, J)             a string and two ints: the code points
%%                                of S from index I to index J, I
%%                                included and J not (index 0 is the
%%                                first)
%%     list(T, Es)                a list of the type list(T), its
%%                                elements the values of Es in order,
%%                                each fitting T
%%     get(L, I)                  a list and an int: the element at index
%%                                I (index 0 is the first)
%%     set(L, I, V)               a new list, L with its element at index
%%                                I replaced by V
%%     insert(L, I, V)            a new list, L with V before its element
%%                                at index I (at the end where I is the
%%                                length)
%%     remove(L, I)               a new list, L without its element at
%%                                index I
%%     sublist(L, I, J)           a new list, the elements of L from index
%%                                I to index J, I included and J not
%%     binary(Op, A, B)           add sub mul: numbers; two ints give an
%%                                int, else both are made floats
%%                                div: numbers, both made floats, a float
%%                                quot rem: two ints; quot truncates
%%                                toward zero, rem has the sign of A
%%                                eq ne: two numbers, two bools, two
%%                                strings or two lists of one type (two
%%                                lists are equal where they have the
%%                                same length and each two elements at
%%                                one index are equal)
%%                                lt le gt ge: two numbers, or two
%%                                strings in the order of their code
%%                                points; an int beside a float is made
%%                                a float first
%%                                and or: two bools, B only where needed
%%                                concat: two strings or two lists of one
%%                                type, A then B
%%                                code_at: a string and an int, the code
%%                                point at index B
%%     unary(Op, A)               neg abs: a number, its type; not: a
%%                                bool; float: a number made a float;
%%                                trunc: a number made an int, toward
%%                                zero; len: the number of code points
%%                                of a string, or of elements of a list;
%%                                char: an int made the
%%                                string of that one code point; str: an
%%                                int as its decimal digits, `-' first
%%                                where it is negative; parse: a string
%%                                that is an optional `-' and one or
%%                                more of the digits 0-9 (nothing else:
%%                                no space, no `+') as its int
%%
%% WHAT RAISES, in every target: an int result outside -2^63 .. 2^63-1
%% (add, sub, mul, quot of the least int by -1, neg and abs of the least
%% int, trunc of a float outside the range, parse of a number past it)
%% raises int_overflow; a float result that is not finite raises
%% float_overflow; div, quot and rem by zero (0 or 0.0) raise
%% zero_division; code_at, get, set and remove outside 0 .. len - 1,
%% insert outside 0 .. len, and slice and sublist outside
%% 0 =< I =< J =< len raise index_error; char of an int that is no code
%% point of a string raises invalid_code; parse of a string that is not
%% of its form raises not_a_number (the form is asked first, then the
%% size); raise(Kind) raises Kind. The rem of the least int by -1 is 0.
%% A float that underflows is what IEEE makes of it. No construct makes a
%% NaN. The operands of a construct are evaluated from the first.
%%
%% SYSTEMS CODE (since 2.32.0; REPOSITORY-PLAN.md, stage 5's general path,
%% step 5e). The same IR, made wide enough for code that lives in a Prolog
%% system: a foreign predicate, its state, its calls of the system's own
%% functions. Written by the reasoning from facts, never by a model, and
%% held to the oracle in this reference before any target is built.
%%
%%     term                       a type: a Prolog term, a handle of the
%%                                target's (a cell, a term_t)
%%     function(F, Ps, pred, B)   a PREDICATE: it ends each path with
%%                                succeed, fail or throw; a call of it is
%%                                a bool, true where it succeeded (its
%%                                bindings kept) and false where it
%%                                failed (its bindings undone)
%%     table(Tb, KT, VT)          a table of the program's state, kept
%%                                across calls: keys int or string,
%%                                values int, string or bool
%%     table(Tb, KT, VT, Init)    (since 2.35.0) the same, its first
%%                                entries Init, a list of K-V literals
%%                                (the state a system starts with:
%%                                swipl's alias `main')
%%     host(H, PTs, T)            a function the target system has and the
%%                                program calls: its parameter types and
%%                                its type (pred: a bool)
%%     record(R, Fields)          (since 2.33.0) a record, a C struct:
%%                                Fields field(F, T, Default), T int,
%%                                bool, string or term, Default a literal
%%                                of T or none (a string or a term not
%%                                given); the type rec(R) is a record
%%                                PASSED BY ITS PLACE, so a function that
%%                                sets a field of its parameter sets the
%%                                caller's
%%
%% Statements: succeed and fail (a predicate's ends); throw(F), F a
%% term, which raises the ISO error error(F, Context), the Context the
%% target's own (the predicate's), as swipl's PL_error() and Cocolog's
%% coco_m_*_error() make it; table_put(Tb, K, V); table_remove(Tb, K);
%% do(host(H, Args)).
%%
%% Expressions, a term made: t_atom(S) and t_string(S) of a string;
%% t_int(I); t_char(I) (since 2.42.0), the atom of the one character whose
%% code is I, 0 to 0x10FFFF (swipl's codeToAtom()), else invalid_code;
%% t_codes(S, R) and t_chars(S, R) (since 2.45.0), the codes or the
%% one-character atoms of the string S in front of the term R;
%% t_nil, the empty list; t_cons(H, T); t_var, a fresh
%% variable; t_compound(Name, Args), Name a string and Args terms (none:
%% the atom). A term read: t_is(Kind, T), a bool, Kind var, atom,
%% integer, float, number, atomic, string, compound, callable, cons
%% (a list's cell) or nil; atom_text(T), a string; int_value(T), an int;
%% atom_char(T) (since 2.42.0), the code of an atom of one character, -1
%% of any other atom or [] (swipl's charCode()); string_char(T) (since
%% 2.53.0), the code of a string of one character, -1 of any other term
%% (PL_get_text's CVT_STRING in PL_get_char()); atomic_text(T) (since
%% 2.45.0), the text of an atomic term as swipl writes it (an atom's name,
%% a string itself, a number), term_kind of any other;
%% written_text(T), quoted_text(T) and canonical_text(T) (since 2.81.0),
%% the text of any term as swipl's PL_get_text() writes it under
%% CVT_WRITE, CVT_WRITEQ and CVT_WRITE_CANONICAL (write_term/2 with
%% numbervars(true); and quoted(true); and ignore_ops(true));
%% functor_name(T) and functor_arity(T) of an atom ([] too, since 2.69.0:
%% swipl's PL_get_name_arity() takes it, as atom_text does) or a compound
%% that is no list cell; arg(I, T), from 1; head(T), tail(T) of a list cell;
%% unify(A, B), a bool, true where the two unify (bindings kept), false
%% where they do not (none made); term_eq(A, B), a bool, identity (==).
%% A table: table_has(Tb, K), a bool; table_get(Tb, K) (a key not there
%% raises key_error). A host: host(H, Args). A record (since 2.33.0):
%% new_record(R), a record with its defaults, as an assignment's value;
%% field(var(V), F); the statements set_field(var(V), F, E) and
%% reset(var(V)), its fields back to their defaults. A failure undoes
%% what the failed call wrote into a record, as it undoes its bindings;
%% a target writes fields in place and keeps them, so a program reads no
%% record a call that failed or raised wrote. same_cell(A, B) (since
%% 2.33.0), a bool: A and B are one term, not two equal ones (swipl's
%% same_term/2): a cycle's walkers meet so. atom_text([]) is "[]" (since
%% 2.33.0): swipl's C takes [] for an atom, where Prolog's atom/1 does
%% not. throw(type_error(T, C)) of an unbound C raises instantiation_error
%% (since 2.33.0), as swipl's PL_error() and Cocolog's
%% coco_m_type_error() make it.
%%
%% What raises: a term read of a term that is not of its kind (atom_text
%% of no atom, head of no list cell) raises term_kind; arg outside 1 ..
%% arity raises index_error. The outcome of a predicate's call from
%% outside is `succeeded' (the caller's terms bound as the call left
%% them), `failed' (no binding left), raised_error(F) for throw(F),
%% raised_error(F, context(Pred/Arity, Msg)) for throw(F, context(Pred,
%% Arity, Msg)) (since 2.36.0: the context swipl's PL_error() makes where
%% it names its predicate, Pred a string literal, Arity an int, Msg a
%% string literal or none, an unbound message), or
%% raised(Kind) and limit as a function's. program_call/5 takes
%% tables(T0) and tables_out(T), the tables as Name-Pairs, each Pairs a
%% sorted list of Key-Value; and hosts([H-Goal]), the reference's model
%% of each host function, called as call(Goal, Args, Value) (a host
%% predicate's Value true or false, a Goal that fails false; a host
%% function's Goal that fails raises host_failed, one with no model
%% no_host). program_systems/2 names the systems parts a program uses;
%% the writers of values alone refuse such a program
%% (systems_code(Target, Parts)).
%%
%% THE CHECK. program_check/2 answers [] for a program every writer can
%% compile, else the errors, each a term: shape(Where, Term), name(Name),
%% duplicate_function(F), duplicate_param(F, P), param_type(F, P, T),
%% return_type(F, T), undefined(F, Var), unknown_function(F, G),
%% arity(F, G, N), type(F, Expr, Want, Got), condition(F, Expr, Got),
%% retype(F, Var, Was, Now), branch_type(F, Var), void_value(F, G),
%% return_value(F, Want, Got), missing_value(F), value_in_none(F),
%% missing_return(F) and dead_code(F, Stmt); for systems code also
%% missing_end(F), return_in_pred(F), end_outside_pred(F, Stmt),
%% unknown_table(F, Tb), unknown_host(F, H), table_type(Tb, KT, VT),
%% host_type(H, PTs, T), and since 2.33.0 record_type(R),
%% unknown_record(F, R) and unknown_field(F, R, Field). A variable must be defined
%% on every path before it is read: one an if defines in one branch alone
%% is not defined after it, and one a while's body defines is not defined
%% after the loop. A name is a lower-case letter, then letters, digits
%% and `_', with no `__' (the writers keep `__' for names of their own).
%%
%% THE OUTCOME of program_call/4 is value(V), raised(Kind), or `limit'
%% where the reference ran out of its ten million steps (a loop that does
%% not end; some two microseconds a step); program_call/5's steps(N) sets
%% another number. A string that concat, slice, char or str makes costs a
%% step a code point too, and a list that list, set, insert, remove,
%% sublist or concat makes a step an element, so a program that makes too
%% much text or copies too long a list ends in `limit', as one that loops
%% too long does. Inside the reference a list is '$l'(N, B), N its
%% length and B a term '$b' whose first N arguments are its elements, so
%% that len and get take the same time at any length: as a Prolog list,
%% each walked it, and a loop over a list of 8 000 elements took a
%% second. program_call/5 makes each argument so, and its value a Prolog
%% list again.
%%
%% IN PLACE (since 2.22.0). program_call/5 runs the program as
%% coding/ir/owned.pl rewrites it: each set, insert and remove of a list
%% that no other variable and no other list can reach is done in the list
%% itself (set_in, insert_in, remove_in, setarg/3 on B), which no part of
%% the program can tell from a new list. A set in place costs no step; an
%% insert or a remove in place a step an element it moves, and an insert
%% that finds B full a step an element for a B of twice the room (four at
%% least). So a loop that marks a list of n flags costs n steps, where
%% each mark used to copy the list: a sieve counts the primes below
%% 100 000 in 543 335 steps. A list argument from outside is made anew,
%% so a function that changes its parameter's list changes no caller's.
%% Since 2.24.8 a list a variable owns and reads after a call that
%% consumes it is lent (lend, no step), and copied, a step an element,
%% at the first change of V's list or of the list given (pgi_lend/1).
%% program_expr_type/4 and program_stmts_vars/4 take the rewritten
%% constructs too (owned_plain/2).
%%
%% THE TRACE (since 2.9.0). program_call/5's trace(Calls) gives each call
%% of a function the run made, in the order the calls began:
%% call(Id, Parent, Function, Args, Outcome), Id from 1, Parent the Id of
%% the call it was made in (0 for the call from outside), Args and the
%% outcome as program_call/4's (value(V), raised(Kind) or limit). A call
%% a raise or the limit stopped has that outcome, as each call around it.
%% derive.pl walks it to find the function whose outcome is wrong while
%% the outcomes of its own calls are right.
%%
%% THE EDGES. program_values/2 names the values a writer's program is
%% held to over many inputs, by set: `int' the edges of a 64-bit integer
%% (zero, the signs, the 32-bit bounds, the root of the 64-bit bound, the
%% first int a double cannot hold, 2^53 + 1, and the bound itself),
%% `float' those of a double (the signed zeros, the bounds, a subnormal,
%% values past the 64-bit integers, 2^53 and 2^63, where an int and a
%% float compared exactly and compared as doubles part), `small' a few
%% small ints (a loop's count, a power), `bool' the two, `string' (since
%% 2.6.0) the empty string, one character, letters past ASCII and past
%% the first 65536 code points, the texts of the 64-bit bounds and of
%% numbers just past them, texts parse refuses (`+1', ` 1', `1a', `-'),
%% and one of 300 code points, and list(T) (since 2.7.0) for any type T
%% of a list: the empty list, one element, two in each order, two the
%% same, every value of T's own set, and a list of 60 of them.

program_values(int, [0, 1, -1, 2, -2, 3, 7, -7, 10, 100,
                     2147483647, -2147483648, 4294967296,
                     3037000499, 3037000500, 9007199254740993,
                     9223372036854775807, -9223372036854775808,
                     9223372036854775806, -9223372036854775807]).
program_values(float, [0.0, -0.0, 0.5, 1.5, -2.25, 1.0e308, -1.0e308,
                       1.0e-308, 5.0e-324, 123456.789, 1.0e19, -1.0e19,
                       9.2e18, 3.0, 9007199254740992.0,
                       9223372036854775808.0]).
program_values(small, [-3, -1, 0, 1, 2, 5, 10, 62, 63, 64, 100]).
program_values(bool, [true, false]).
program_values(string, Vs) :-
    findall(S, ( member(A, ['', a, 'Z', '0', '-1', ' ', ab, ba, 'Hello, World!',
                            racecar, 'é', '€', '日本', '😀', 'a😀b',
                            '9223372036854775807', '9223372036854775808',
                            '-9223372036854775808', '-9223372036854775809',
                            '+1', ' 1', '1a', '-', '007', '-0', '\t']),
                 atom_string(A, S) ),
            Vs0),
    length(L, 100),
    maplist(=(abc), L),
    atomic_list_concat(L, Long0),
    atom_string(Long0, Long),
    append(Vs0, [Long], Vs).
program_values(list(T), Vs) :-
    pgv_elements(T, Es),
    Es = [A, B|_],
    length(Ks, 60),
    pgv_cycle(Ks, Es, Es),
    Vs = [[], [A], [A, B], [B, A], [A, A], Es, Ks].

%% The values a list of T is made of: T's own set (the edges of an int
%% for int), and for a list of lists the short lists of their own set.
pgv_elements(list(T), Es) :- !,
    program_values(list(T), Vs),
    findall(V, ( member(V, Vs), length(V, N), N =< 2 ), Es).
pgv_elements(T, Es) :-
    program_values(T, Es).

pgv_cycle([], _, _).
pgv_cycle([K|Ks], [], All) :- !,
    pgv_cycle([K|Ks], All, All).
pgv_cycle([E|Ks], [E|Es], All) :-
    pgv_cycle(Ks, Es, All).

%% ---- the check ------------------------------------------------------------------

program_check(Program, Errors) :-
    (   Program = program(Name, Defs), is_list(Defs)
    ->  pgc_program(Name, Defs, Errors0, [])
    ;   Errors0 = [shape(program, Program)]
    ),
    pgc_dedupe(Errors0, Errors).

pgc_program(Name, Defs, Es0, Es) :-
    pgc_name_ok(Name, Es0, Es1),
    pgc_defs_shape(Defs, Good, Es1, Es2),
    findall(F-sig(PTs, T),
            ( member(function(F, Ps, T, _), Good), findall(PT, member(param(_, PT), Ps), PTs) ),
            Sigs0),
    findall(host(H)-sig(PTs, T), member(host(H, PTs, T), Good), HSigs),
    findall(table(Tb)-tab(KT, VT), pg_table(Good, Tb, KT, VT, _), TSigs),
    findall(record(R)-rec(Fs), member(record(R, Fs), Good), RSigs),
    append([Sigs0, HSigs, TSigs, RSigs], Sigs),
    pgc_duplicates(Good, Es2, Es3),
    pgc_decls(Good, Es3, Es4),
    pgc_functions(Good, Sigs, Es4, Es).

%% A table's or a host's declaration (since 2.32.0): its name, its types.
%% a record field's default: a literal of its type, or none (a term or a
%% string not given)
pgc_default(int, int(N)) :- integer(N).
pgc_default(bool, bool(B)) :- memberchk(B, [true, false]).
pgc_default(string, string(S)) :- pgc_string(S).
pgc_default(string, none).
pgc_default(term, none).

pgc_decls([], Es, Es).
pgc_decls([D|Ds], Es0, Es) :-
    (   pg_table([D], Tb, KT, VT, Init)
    ->  pgc_name_ok(Tb, Es0, Es1),
        (   memberchk(KT, [int, string]), memberchk(VT, [int, string, bool]),
            forall(member(K-V, Init), ( pgc_literal(KT, K), pgc_literal(VT, V) ))
        ->  Es1 = Es2 ; Es1 = [table_type(Tb, KT, VT)|Es2] )
    ;   D = host(H, PTs, T)
    ->  pgc_name_ok(H, Es0, Es1),
        (   forall(member(PT, PTs), pgc_type(PT)), ( pgc_type(T) ; memberchk(T, [none, pred]) )
        ->  Es1 = Es2 ; Es1 = [host_type(H, PTs, T)|Es2] )
    ;   D = record(R, Fs)
    ->  pgc_name_ok(R, Es0, Es1),
        (   forall(member(field(FN, FT, FD), Fs),
                   ( pgc_name(FN), memberchk(FT, [int, bool, string, term]), pgc_default(FT, FD) ))
        ->  Es1 = Es2 ; Es1 = [record_type(R)|Es2] )
    ;   Es0 = Es2
    ),
    pgc_decls(Ds, Es2, Es).

pgc_dedupe([], []).
pgc_dedupe([E|Es], [E|Out]) :-
    exclude(==(E), Es, Rest),
    pgc_dedupe(Rest, Out).

pgc_name_ok(Name, Es, Es) :-
    pgc_name(Name), !.
pgc_name_ok(Name, [name(Name)|Es], Es).

%% A name: a lower-case letter, then lower-case letters, digits and `_',
%% no `__'.
pgc_name(Name) :-
    atom(Name),
    atom_codes(Name, [C|Cs]),
    C >= 0'a, C =< 0'z,
    forall(member(D, Cs), ( D >= 0'a, D =< 0'z ; D >= 0'0, D =< 0'9 ; D =:= 0'_ )),
    \+ sub_atom(Name, _, _, _, '__').

pgc_defs_shape([], [], Es, Es).
pgc_defs_shape([D|Ds], Good, Es0, Es) :-
    (   (   D = function(_, Ps, _, Body), is_list(Ps), is_list(Body),
            forall(member(P, Ps), P = param(_, _))
        ;   D = table(_, _, _)
        ;   D = table(_, _, _, I), is_list(I), forall(member(X, I), X = _-_)
        ;   D = host(_, PTs, _), is_list(PTs)
        ;   D = record(_, Fs), is_list(Fs), forall(member(F, Fs), F = field(_, _, _))
        )
    ->  Good = [D|Good1], Es0 = Es1
    ;   Good = Good1, Es0 = [shape(function, D)|Es1]
    ),
    pgc_defs_shape(Ds, Good1, Es1, Es).

pgc_duplicates(Defs, Es0, Es) :-
    findall(F, ( member(D, Defs), ( D = function(F, _, _, _) ; D = table(F, _, _) ; D = table(F, _, _, _) ; D = host(F, _, _) ; D = record(F, _) ) ), Fs),
    msort(Fs, Sorted),
    findall(duplicate_function(F), ( append(_, [F, F|_], Sorted) ), Dups0),
    sort(Dups0, Dups),
    append(Dups, Es, Es0).

pgc_functions([], _, Es, Es).
pgc_functions([D|Ds], Sigs, Es0, Es) :-
    (   D = function(_, _, _, _) -> pgc_function(D, Sigs, Es0, Es1) ; Es0 = Es1 ),
    pgc_functions(Ds, Sigs, Es1, Es).

pgc_function(function(F, Ps, T, Body), Sigs, Es0, Es) :-
    pgc_name_ok(F, Es0, Es1),
    (   ( T == none ; T == pred ; pgc_type(T) ) -> Es1 = Es2 ; Es1 = [return_type(F, T)|Es2] ),
    pgc_params(Ps, F, [], Env, Es2, Es3),
    Ctx = c(F, Sigs, T),
    pgc_stmts(Body, Ctx, Env, _, Ends, Es3, Es4),
    (   Ends == no, T == pred
    ->  Es4 = [missing_end(F)|Es]
    ;   Ends == no, T \== none
    ->  Es4 = [missing_return(F)|Es]
    ;   Es4 = Es
    ).

%% A type of a value: int, float, bool, string, or list(T) of one.
pgc_type(T) :- var(T), !, fail.
pgc_type(int).
pgc_type(float).
pgc_type(bool).
pgc_type(string).
pgc_type(term).
pgc_type(rec(R)) :- atom(R).
pgc_type(list(T)) :- pgc_type(T).

pgc_params([], _, Env, Env, Es, Es).
pgc_params([param(P, PT)|Ps], F, Env0, Env, Es0, Es) :-
    pgc_name_ok(P, Es0, Es1),
    (   pgc_type(PT) -> Es1 = Es2 ; Es1 = [param_type(F, P, PT)|Es2] ),
    (   memberchk(P-_, Env0)
    ->  Es2 = [duplicate_param(F, P)|Es3], Env1 = Env0
    ;   Es2 = Es3, append(Env0, [P-PT], Env1)
    ),
    pgc_params(Ps, F, Env1, Env, Es3, Es).

%% pgc_stmts(+Stmts, +Ctx, +Env0, -Env, -Ends, ...): Env the variables
%% defined after the list where it does not end; Ends yes where every path
%% through it returns or raises.
pgc_stmts([], _, Env, Env, no, Es, Es).
pgc_stmts([S|Ss], Ctx, Env0, Env, Ends, Es0, Es) :-
    pgc_stmt(S, Ctx, Env0, Env1, Ends1, Es0, Es1),
    (   Ends1 == yes
    ->  Env = Env1, Ends = yes,
        (   Ss = [Next|_]
        ->  Ctx = c(F, _, _), Es1 = [dead_code(F, Next)|Es]
        ;   Es1 = Es
        )
    ;   pgc_stmts(Ss, Ctx, Env1, Env, Ends, Es1, Es)
    ).

pgc_stmt(S, c(F, _, _), Env, Env, no, [shape(F, S)|Es], Es) :-
    var(S), !.
pgc_stmt(assign(V, E), Ctx, Env0, Env, no, Es0, Es) :- !,
    Ctx = c(F, _, _),
    pgc_name_ok(V, Es0, Es1),
    pgc_expr(Ctx, Env0, E, T, Es1, Es2),
    (   memberchk(V-T0, Env0)
    ->  Env = Env0,
        (   pgc_fits(T, T0) -> Es2 = Es ; Es2 = [retype(F, V, T0, T)|Es] )
    ;   append(Env0, [V-T], Env), Es2 = Es
    ).
pgc_stmt(if(C, Th, El), Ctx, Env0, Env, Ends, Es0, Es) :-
    is_list(Th), is_list(El), !,
    pgc_condition(Ctx, Env0, C, Es0, Es1),
    pgc_stmts(Th, Ctx, Env0, EnvT, EndsT, Es1, Es2),
    pgc_stmts(El, Ctx, Env0, EnvE, EndsE, Es2, Es3),
    (   EndsT == yes, EndsE == yes -> Ends = yes, Env = Env0, Es3 = Es
    ;   EndsT == yes -> Ends = no, Env = EnvE, Es3 = Es
    ;   EndsE == yes -> Ends = no, Env = EnvT, Es3 = Es
    ;   Ends = no, pgc_merge(EnvT, EnvE, Ctx, Env, Es3, Es)
    ).
pgc_stmt(while(C, B), Ctx, Env, Env, no, Es0, Es) :-
    is_list(B), !,
    pgc_condition(Ctx, Env, C, Es0, Es1),
    pgc_stmts(B, Ctx, Env, _, _, Es1, Es).
pgc_stmt(return(E), Ctx, Env, Env, yes, Es0, Es) :- !,
    Ctx = c(F, _, T),
    pgc_expr(Ctx, Env, E, TE, Es0, Es1),
    (   T == none -> Es1 = [value_in_none(F)|Es]
    ;   T == pred -> Es1 = [return_in_pred(F)|Es]
    ;   pgc_fits(TE, T) -> Es1 = Es
    ;   Es1 = [return_value(F, T, TE)|Es]
    ).
pgc_stmt(return, c(F, _, T), Env, Env, yes, Es0, Es) :- !,
    (   T == none -> Es0 = Es
    ;   T == pred -> Es0 = [return_in_pred(F)|Es]
    ;   Es0 = [missing_value(F)|Es]
    ).
pgc_stmt(succeed, c(F, _, T), Env, Env, yes, Es0, Es) :- !,
    (   T == pred -> Es0 = Es ; Es0 = [end_outside_pred(F, succeed)|Es] ).
pgc_stmt(fail, c(F, _, T), Env, Env, yes, Es0, Es) :- !,
    (   T == pred -> Es0 = Es ; Es0 = [end_outside_pred(F, fail)|Es] ).
pgc_stmt(throw(E), Ctx, Env, Env, yes, Es0, Es) :- !,
    pgc_expr(Ctx, Env, E, TE, Es0, Es1),
    pgc_want(Ctx, throw(E), term, TE, Es1, Es).
pgc_stmt(throw(E, C), Ctx, Env, Env, yes, Es0, Es) :- !,
    pgc_expr(Ctx, Env, E, TE, Es0, Es1),
    pgc_want(Ctx, throw(E, C), term, TE, Es1, Es2),
    Ctx = c(F, _, _),
    (   C = context(string(P), int(A), M), pgc_string(P), integer(A),
        ( M == none ; M = string(MS), pgc_string(MS) )
    ->  Es2 = Es
    ;   Es2 = [shape(F, throw(E, C))|Es]
    ).
pgc_stmt(table_put(Tb, K, V), Ctx, Env, Env, no, Es0, Es) :- !,
    pgc_table(Ctx, Env, table_put(Tb, K, V), Tb, K, Es0, Es1, VT),
    pgc_expr(Ctx, Env, V, TV, Es1, Es2),
    pgc_want(Ctx, table_put(Tb, K, V), VT, TV, Es2, Es).
pgc_stmt(set_field(var(V), FN, E), Ctx, Env, Env, no, Es0, Es) :- !,
    pgc_field(Ctx, Env, V, FN, set_field(var(V), FN, E), FT, Es0, Es1),
    pgc_expr(Ctx, Env, E, TE, Es1, Es2),
    ( FT == error -> Es2 = Es ; pgc_want(Ctx, set_field(var(V), FN, E), FT, TE, Es2, Es) ).
pgc_stmt(reset(var(V)), Ctx, Env, Env, no, Es0, Es) :- !,
    Ctx = c(F, _, _),
    (   memberchk(V-rec(_), Env) -> Es0 = Es ; Es0 = [type(F, reset(var(V)), record, V)|Es] ).
pgc_stmt(table_remove(Tb, K), Ctx, Env, Env, no, Es0, Es) :- !,
    pgc_table(Ctx, Env, table_remove(Tb, K), Tb, K, Es0, Es, _).
pgc_stmt(do(host(H, As)), Ctx, Env, Env, no, Es0, Es) :-
    is_list(As), !,
    pgc_host(Ctx, Env, H, As, void, _, Es0, Es).
pgc_stmt(raise(K), c(F, _, _), Env, Env, yes, Es0, Es) :- !,
    (   pgc_name(K) -> Es0 = Es ; Es0 = [shape(F, raise(K))|Es] ).
pgc_stmt(do(call(G, As)), Ctx, Env, Env, no, Es0, Es) :-
    is_list(As), !,
    pgc_call(Ctx, Env, G, As, void, _, Es0, Es).
pgc_stmt(S, c(F, _, _), Env, Env, no, [shape(F, S)|Es], Es).

%% After an if whose branches both go on: the variables both define, each
%% of one type.
pgc_merge(EnvT, EnvE, c(F, _, _), Env, Es0, Es) :-
    findall(V-T, ( member(V-T, EnvT), memberchk(V-T2, EnvE), pgc_same(T, T2) ), Env),
    findall(branch_type(F, V), ( member(V-T, EnvT), memberchk(V-T2, EnvE), \+ pgc_same(T, T2) ), Bad),
    append(Bad, Es, Es0).

pgc_same(T, T) :- !.
pgc_same(error, _) :- !.
pgc_same(_, error).

%% A value of type T where type W is wanted: the same type, or an int made
%% a float.
pgc_fits(T, T) :- !.
pgc_fits(int, float) :- !.
pgc_fits(error, _) :- !.
pgc_fits(_, error).

pgc_condition(Ctx, Env, C, Es0, Es) :-
    pgc_expr(Ctx, Env, C, T, Es0, Es1),
    Ctx = c(F, _, _),
    (   memberchk(T, [bool, error]) -> Es1 = Es ; Es1 = [condition(F, C, T)|Es] ).

%% pgc_expr(+Ctx, +Env, +Expr, -Type, ...): Type `error' where an error was
%% said already, so one fault is said once.
pgc_expr(c(F, _, _), _, E, error, [shape(F, E)|Es], Es) :-
    var(E), !.
pgc_expr(c(F, _, _), _, int(N), T, Es0, Es) :- !,
    (   integer(N) -> T = int, Es0 = Es ; T = error, Es0 = [shape(F, int(N))|Es] ).
pgc_expr(c(F, _, _), _, float(X), T, Es0, Es) :- !,
    (   float(X) -> T = float, Es0 = Es ; T = error, Es0 = [shape(F, float(X))|Es] ).
pgc_expr(c(F, _, _), _, bool(B), T, Es0, Es) :- !,
    (   memberchk(B, [true, false]) -> T = bool, Es0 = Es ; T = error, Es0 = [shape(F, bool(B))|Es] ).
pgc_expr(c(F, _, _), _, string(S), T, Es0, Es) :- !,
    (   pgc_string(S) -> T = string, Es0 = Es ; T = error, Es0 = [shape(F, string(S))|Es] ).
pgc_expr(c(F, _, _), Env, var(V), T, Es0, Es) :- !,
    (   memberchk(V-T0, Env) -> T = T0, Es0 = Es ; T = error, Es0 = [undefined(F, V)|Es] ).
pgc_expr(Ctx, Env, call(G, As), T, Es0, Es) :-
    is_list(As), !,
    pgc_call(Ctx, Env, G, As, value, T, Es0, Es).
pgc_expr(Ctx, Env, binary(Op, A, B), T, Es0, Es) :-
    pgc_binary_class(Op, Class), !,
    pgc_expr(Ctx, Env, A, TA, Es0, Es1),
    pgc_expr(Ctx, Env, B, TB, Es1, Es2),
    (   ( TA == error ; TB == error )
    ->  T = error, Es2 = Es
    ;   pgc_binary_type(Class, TA, TB, T0)
    ->  T = T0, Es2 = Es
    ;   Ctx = c(F, _, _), pgc_binary_want(Class, Want),
        T = error, Es2 = [type(F, binary(Op, A, B), Want, TA-TB)|Es]
    ).
pgc_expr(Ctx, Env, slice(S, I, J), T, Es0, Es) :- !,
    pgc_expr(Ctx, Env, S, TS, Es0, Es1),
    pgc_expr(Ctx, Env, I, TI, Es1, Es2),
    pgc_expr(Ctx, Env, J, TJ, Es2, Es3),
    (   ( TS == error ; TI == error ; TJ == error )
    ->  T = error, Es3 = Es
    ;   TS == string, TI == int, TJ == int
    ->  T = string, Es3 = Es
    ;   Ctx = c(F, _, _),
        T = error, Es3 = [type(F, slice(S, I, J), 'a string and two ints', TS-TI-TJ)|Es]
    ).
pgc_expr(Ctx, Env, list(ET, Items), T, Es0, Es) :-
    is_list(Items), !,
    Ctx = c(F, _, _),
    (   pgc_type(ET)
    ->  pgc_args(Items, Ctx, Env, ITs, Es0, Es1),
        findall(type(F, list(ET, Items), ET, IT), ( member(IT, ITs), \+ pgc_fits(IT, ET) ), Bad),
        (   memberchk(error, ITs) -> T = error, append(Bad, Es, Es1)
        ;   Bad == [] -> T = list(ET), Es1 = Es
        ;   T = error, append(Bad, Es, Es1)
        )
    ;   T = error, Es0 = [shape(F, list(ET, Items))|Es]
    ).
pgc_expr(Ctx, Env, get(L, I), T, Es0, Es) :- !,
    pgc_list_op(Ctx, Env, get(L, I), [L, I], T, Es0, Es).
pgc_expr(Ctx, Env, set(L, I, V), T, Es0, Es) :- !,
    pgc_list_op(Ctx, Env, set(L, I, V), [L, I, V], T, Es0, Es).
pgc_expr(Ctx, Env, insert(L, I, V), T, Es0, Es) :- !,
    pgc_list_op(Ctx, Env, insert(L, I, V), [L, I, V], T, Es0, Es).
pgc_expr(Ctx, Env, remove(L, I), T, Es0, Es) :- !,
    pgc_list_op(Ctx, Env, remove(L, I), [L, I], T, Es0, Es).
pgc_expr(Ctx, Env, sublist(L, I, J), T, Es0, Es) :- !,
    pgc_list_op(Ctx, Env, sublist(L, I, J), [L, I, J], T, Es0, Es).
pgc_expr(Ctx, Env, unary(Op, A), T, Es0, Es) :-
    memberchk(Op, [neg, abs, not, float, trunc, len, char, str, parse]), !,
    pgc_expr(Ctx, Env, A, TA, Es0, Es1),
    (   TA == error
    ->  T = error, Es1 = Es
    ;   pgc_unary_type(Op, TA, T0)
    ->  T = T0, Es1 = Es
    ;   Ctx = c(F, _, _), pgc_unary_want(Op, Want),
        T = error, Es1 = [type(F, unary(Op, A), Want, TA)|Es]
    ).
pgc_expr(Ctx, Env, E, T, Es0, Es) :-
    pgc_term_expr(E, Ops, Want, T0), !,
    pgc_args(Ops, Ctx, Env, Ts, Es0, Es1),
    (   memberchk(error, Ts)
    ->  T = error, Es1 = Es
    ;   pgc_all_fit(Ts, Want)
    ->  T = T0, Es1 = Es
    ;   Ctx = c(F, _, _), T = error, Es1 = [type(F, E, Want, Ts)|Es]
    ).
pgc_expr(Ctx, Env, t_compound(N, As), T, Es0, Es) :-
    is_list(As), !,
    pgc_expr(Ctx, Env, N, TN, Es0, Es1),
    pgc_args(As, Ctx, Env, Ts, Es1, Es2),
    (   ( TN == error ; memberchk(error, Ts) )
    ->  T = error, Es2 = Es
    ;   TN == string, forall(member(X, Ts), X == term)
    ->  T = term, Es2 = Es
    ;   Ctx = c(F, _, _), T = error, Es2 = [type(F, t_compound(N, As), 'a string and terms', TN-Ts)|Es]
    ).
pgc_expr(Ctx, Env, t_is(Kind, A), T, Es0, Es) :-
    memberchk(Kind, [var, atom, integer, float, number, atomic, string, compound, callable, cons, nil]), !,
    pgc_expr(Ctx, Env, A, TA, Es0, Es1),
    (   TA == error -> T = error, Es1 = Es
    ;   TA == term -> T = bool, Es1 = Es
    ;   Ctx = c(F, _, _), T = error, Es1 = [type(F, t_is(Kind, A), term, TA)|Es]
    ).
pgc_expr(Ctx, _, new_record(R), T, Es0, Es) :- !,
    Ctx = c(F, Sigs, _),
    (   memberchk(record(R)-rec(_), Sigs) -> T = rec(R), Es0 = Es ; T = error, Es0 = [unknown_record(F, R)|Es] ).
pgc_expr(Ctx, Env, field(var(V), FN), T, Es0, Es) :- !,
    pgc_field(Ctx, Env, V, FN, field(var(V), FN), T, Es0, Es).
pgc_expr(Ctx, Env, table_has(Tb, K), T, Es0, Es) :- !,
    pgc_table(Ctx, Env, table_has(Tb, K), Tb, K, Es0, Es, VT),
    ( VT == error -> T = error ; T = bool ).
pgc_expr(Ctx, Env, table_get(Tb, K), T, Es0, Es) :- !,
    pgc_table(Ctx, Env, table_get(Tb, K), Tb, K, Es0, Es, T).
pgc_expr(Ctx, Env, host(H, As), T, Es0, Es) :-
    is_list(As), !,
    pgc_host(Ctx, Env, H, As, value, T, Es0, Es).
pgc_expr(c(F, _, _), _, E, error, [shape(F, E)|Es], Es).

%% The constructs on terms (since 2.32.0): their operands, the types the
%% operands must have, and the type they make.
pgc_term_expr(t_atom(S), [S], [string], term).
pgc_term_expr(t_string(S), [S], [string], term).
pgc_term_expr(t_int(I), [I], [int], term).
pgc_term_expr(t_char(I), [I], [int], term).
pgc_term_expr(t_codes(S, R), [S, R], [string, term], term).
pgc_term_expr(t_chars(S, R), [S, R], [string, term], term).
pgc_term_expr(t_nil, [], [], term).
pgc_term_expr(t_var, [], [], term).
pgc_term_expr(t_cons(H, R), [H, R], [term, term], term).
pgc_term_expr(atom_text(A), [A], [term], string).
pgc_term_expr(int_value(A), [A], [term], int).
pgc_term_expr(atom_char(A), [A], [term], int).
pgc_term_expr(string_char(A), [A], [term], int).
pgc_term_expr(atomic_text(A), [A], [term], string).
pgc_term_expr(written_text(A), [A], [term], string).
pgc_term_expr(quoted_text(A), [A], [term], string).
pgc_term_expr(canonical_text(A), [A], [term], string).
pgc_term_expr(functor_name(A), [A], [term], string).
pgc_term_expr(functor_arity(A), [A], [term], int).
pgc_term_expr(arg(I, A), [I, A], [int, term], term).
pgc_term_expr(head(A), [A], [term], term).
pgc_term_expr(tail(A), [A], [term], term).
pgc_term_expr(unify(A, B), [A, B], [term, term], bool).
pgc_term_expr(term_eq(A, B), [A, B], [term, term], bool).
pgc_term_expr(same_cell(A, B), [A, B], [term, term], bool).

pgc_all_fit([], []).
pgc_all_fit([T|Ts], [W|Ws]) :- pgc_fits(T, W), pgc_all_fit(Ts, Ws).

pgc_want(_, _, W, T, Es, Es) :- pgc_fits(T, W), !.
pgc_want(c(F, _, _), E, W, T, [type(F, E, W, T)|Es], Es).

%% A record's field: V a variable of a record type, FN a field of it; FT
%% its type, `error' where a fault was said
pgc_field(Ctx, Env, V, FN, E, FT, Es0, Es) :-
    Ctx = c(F, Sigs, _),
    (   memberchk(V-rec(R), Env), memberchk(record(R)-rec(Fs), Sigs)
    ->  (   memberchk(field(FN, FT0, _), Fs) -> FT = FT0, Es0 = Es
        ;   FT = error, Es0 = [unknown_field(F, R, FN)|Es]
        )
    ;   memberchk(V-_, Env)
    ->  FT = error, Es0 = [type(F, E, record, V)|Es]
    ;   FT = error, Es0 = [undefined(F, V)|Es]
    ).

%% A table named by the program, and its key of the table's key type: VT
%% the table's value type, `error' where a fault was said
pgc_table(Ctx, Env, E, Tb, K, Es0, Es, VT) :-
    Ctx = c(F, Sigs, _),
    (   memberchk(table(Tb)-tab(KT, VT0), Sigs)
    ->  pgc_expr(Ctx, Env, K, TK, Es0, Es1),
        (   TK == error -> VT = error, Es1 = Es
        ;   pgc_fits(TK, KT) -> VT = VT0, Es1 = Es
        ;   VT = error, Es1 = [type(F, E, KT, TK)|Es]
        )
    ;   VT = error, Es0 = [unknown_table(F, Tb)|Es]
    ).

%% A call of a host function the program declares: its arguments as a
%% call's are; a host predicate's value is a bool.
pgc_host(Ctx, Env, H, As, Mode, T, Es0, Es) :-
    Ctx = c(F, Sigs, _),
    pgc_args(As, Ctx, Env, ATs, Es0, Es1),
    (   memberchk(host(H)-sig(PTs, RT), Sigs)
    ->  length(As, N), length(PTs, NP),
        (   N =\= NP
        ->  T = error, Es1 = [arity(F, host(H), N)|Es]
        ;   findall(type(F, host(H, As), PT, AT),
                    ( nth1(I, PTs, PT), nth1(I, ATs, AT), \+ pgc_fits(AT, PT) ),
                    Bad),
            (   Bad \== []
            ->  T = error, append(Bad, Es, Es1)
            ;   Mode == value, RT == none
            ->  T = error, Es1 = [void_value(F, host(H))|Es]
            ;   RT == pred -> T = bool, Es1 = Es
            ;   T = RT, Es1 = Es
            )
        )
    ;   T = error, Es1 = [unknown_host(F, H)|Es]
    ).

%% A list construct: its operands' types, and the type it makes.
pgc_list_op(Ctx, Env, E, Ops, T, Es0, Es) :-
    pgc_args(Ops, Ctx, Env, Ts, Es0, Es1),
    (   memberchk(error, Ts)
    ->  T = error, Es1 = Es
    ;   pgc_list_type(E, Ts, T0)
    ->  T = T0, Es1 = Es
    ;   Ctx = c(F, _, _), pgc_list_want(E, Want),
        Ts = [T1|Tr], foldl([X, A0, A]>>(A = A0-X), Tr, T1, Got),
        T = error, Es1 = [type(F, E, Want, Got)|Es]
    ).

pgc_list_type(get(_, _), [list(T), int], T).
pgc_list_type(set(_, _, _), [list(T), int, V], list(T)) :- V == T.
pgc_list_type(insert(_, _, _), [list(T), int, V], list(T)) :- V == T.
pgc_list_type(remove(_, _), [list(T), int], list(T)).
pgc_list_type(sublist(_, _, _), [list(T), int, int], list(T)).

pgc_list_want(get(_, _), 'a list and an int').
pgc_list_want(set(_, _, _), 'a list, an int and a value of the list\'s element type').
pgc_list_want(insert(_, _, _), 'a list, an int and a value of the list\'s element type').
pgc_list_want(remove(_, _), 'a list and an int').
pgc_list_want(sublist(_, _, _), 'a list and two ints').

pgc_binary_class(add, arith).
pgc_binary_class(sub, arith).
pgc_binary_class(mul, arith).
pgc_binary_class(div, div).
pgc_binary_class(quot, intop).
pgc_binary_class(rem, intop).
pgc_binary_class(eq, eq).
pgc_binary_class(ne, eq).
pgc_binary_class(lt, order).
pgc_binary_class(le, order).
pgc_binary_class(gt, order).
pgc_binary_class(ge, order).
pgc_binary_class(and, logic).
pgc_binary_class(or, logic).
pgc_binary_class(concat, concat).
pgc_binary_class(code_at, index).

%% A string of the IR: code points from 1 to 0x10FFFF, none a surrogate.
pgc_string(S) :-
    string(S),
    string_codes(S, Cs),
    forall(member(C, Cs), pgc_code(C)).

pgc_code(C) :-
    integer(C), C >= 1, C =< 0x10FFFF,
    \+ ( C >= 0xD800, C =< 0xDFFF ).

pgc_number(int).
pgc_number(float).

pgc_binary_type(arith, int, int, int) :- !.
pgc_binary_type(arith, A, B, float) :- pgc_number(A), pgc_number(B).
pgc_binary_type(div, A, B, float) :- pgc_number(A), pgc_number(B).
pgc_binary_type(intop, int, int, int).
pgc_binary_type(eq, bool, bool, bool) :- !.
pgc_binary_type(eq, string, string, bool) :- !.
pgc_binary_type(eq, list(T), list(T), bool) :- !.
pgc_binary_type(eq, A, B, bool) :- pgc_number(A), pgc_number(B).
pgc_binary_type(order, string, string, bool) :- !.
pgc_binary_type(order, A, B, bool) :- pgc_number(A), pgc_number(B).
pgc_binary_type(logic, bool, bool, bool).
pgc_binary_type(concat, string, string, string).
pgc_binary_type(concat, list(T), list(T), list(T)).
pgc_binary_type(index, string, int, int).

pgc_binary_want(arith, numbers).
pgc_binary_want(div, numbers).
pgc_binary_want(intop, ints).
pgc_binary_want(eq, 'two numbers, two bools, two strings or two lists of one type').
pgc_binary_want(order, 'two numbers or two strings').
pgc_binary_want(logic, bools).
pgc_binary_want(concat, 'two strings or two lists of one type').
pgc_binary_want(index, 'a string and an int').

pgc_unary_type(neg, T, T) :- pgc_number(T).
pgc_unary_type(abs, T, T) :- pgc_number(T).
pgc_unary_type(not, bool, bool).
pgc_unary_type(float, T, float) :- pgc_number(T).
pgc_unary_type(trunc, T, int) :- pgc_number(T).
pgc_unary_type(len, string, int).
pgc_unary_type(len, list(_), int).
pgc_unary_type(char, int, string).
pgc_unary_type(str, int, string).
pgc_unary_type(parse, string, int).

pgc_unary_want(neg, a_number).
pgc_unary_want(abs, a_number).
pgc_unary_want(not, a_bool).
pgc_unary_want(float, a_number).
pgc_unary_want(trunc, a_number).
pgc_unary_want(len, 'a string or a list').
pgc_unary_want(char, an_int).
pgc_unary_want(str, an_int).
pgc_unary_want(parse, a_string).

%% A call: a function the program has, its number of arguments, and each
%% argument fitting its parameter. Mode `value' wants a value of it.
pgc_call(Ctx, Env, G, As, Mode, T, Es0, Es) :-
    Ctx = c(F, Sigs, _),
    pgc_args(As, Ctx, Env, ATs, Es0, Es1),
    (   memberchk(G-sig(PTs, RT), Sigs)
    ->  length(As, N), length(PTs, NP),
        (   N =\= NP
        ->  T = error, Es1 = [arity(F, G, N)|Es]
        ;   findall(type(F, call(G, As), PT, AT),
                    ( nth1(I, PTs, PT), nth1(I, ATs, AT), \+ pgc_fits(AT, PT) ),
                    Bad),
            (   Bad \== []
            ->  T = error, append(Bad, Es, Es1)
            ;   Mode == value, RT == none
            ->  T = error, Es1 = [void_value(F, G)|Es]
            ;   RT == pred -> T = bool, Es1 = Es
            ;   T = RT, Es1 = Es
            )
        )
    ;   T = error, Es1 = [unknown_function(F, G)|Es]
    ).

pgc_args([], _, _, [], Es, Es).
pgc_args([A|As], Ctx, Env, [T|Ts], Es0, Es) :-
    pgc_expr(Ctx, Env, A, T, Es0, Es1),
    pgc_args(As, Ctx, Env, Ts, Es1, Es).

%% ---- what the writers ask ------------------------------------------------------

program_signature(program(_, Defs), F, PTs, T) :-
    member(function(F, Ps, T, _), Defs),
    findall(PT, member(param(_, PT), Ps), PTs).

%% The type of an expression of a checked program, Vars the Name-Type of
%% the variables defined where it stands.
program_expr_type(Program, Vars, Expr0, Type) :-
    owned_plain(Expr0, Expr),
    pgc_sigs(Program, Sigs),
    pgc_expr(c(none, Sigs, none), Vars, Expr, Type, _, []).

%% The variables defined after Stmts (where they do not end), from Vars
%% defined before: the check's own rule.
program_stmts_vars(Program, Vars, Stmts0, After) :-
    owned_plain(Stmts0, Stmts),
    pgc_sigs(Program, Sigs),
    pgc_stmts(Stmts, c(none, Sigs, none), Vars, After, _, _, []).

pgc_sigs(program(_, Defs), Sigs) :-
    findall(F-sig(PTs, T),
            ( member(function(F, Ps, T, _), Defs), findall(PT, member(param(_, PT), Ps), PTs) ),
            Sigs0),
    findall(host(H)-sig(PTs, T), member(host(H, PTs, T), Defs), HSigs),
    findall(table(Tb)-tab(KT, VT), pg_table(Defs, Tb, KT, VT, _), TSigs),
    findall(record(R)-rec(Fs), member(record(R, Fs), Defs), RSigs),
    append([Sigs0, HSigs, TSigs, RSigs], Sigs).

%% The parts of systems code a program uses (since 2.32.0), sorted: term,
%% pred, table, host; [] for a program of values alone. A writer that
%% takes values alone refuses a program with any.
program_systems(program(_, Defs), Parts) :-
    findall(P, pgy_part(Defs, P), Ps),
    sort(Ps, Parts).

pgy_part(Defs, table) :- once(pg_table(Defs, _, _, _, _)).

pgy_part(Defs, host) :- memberchk(host(_, _, _), Defs).
pgy_part(Defs, record) :- memberchk(record(_, _), Defs).
pgy_part(Defs, pred) :- memberchk(function(_, _, pred, _), Defs).
pgy_part(Defs, term) :-
    member(function(_, Ps, T, B), Defs),
    (   pgy_type_term(T)
    ;   member(param(_, PT), Ps), pgy_type_term(PT)
    ;   pgy_body_term(B)
    ), !.

%% a table of the definitions, of either form: its first entries Init, []
%% where it has none
pg_table(Defs, Tb, KT, VT, Init) :-
    member(D, Defs),
    (   D = table(Tb, KT, VT) -> Init = []
    ;   D = table(Tb, KT, VT, Init)
    ).

%% a literal of a table's type: an int an integer, a string a string, a
%% bool true or false
pgc_literal(int, X) :- integer(X).
pgc_literal(string, X) :- string(X), pgc_string(X).
pgc_literal(bool, X) :- memberchk(X, [true, false]).

%% a type that is term or holds it; a body with a construct on terms, or a
%% list literal of terms (a name that is `term' is no type)
pgy_type_term(T) :- nonvar(T), ( T == term -> true ; T = list(E), pgy_type_term(E) ).

pgy_body_term(X) :- var(X), !, fail.
pgy_body_term(X) :-
    compound(X),
    (   functor(X, N, A), pgy_term_construct(N/A) -> true
    ;   X = list(ET, _), pgy_type_term(ET) -> true
    ;   X =.. [_|As], member(A1, As), pgy_body_term(A1)
    ), !.

pgy_term_construct(t_atom/1). pgy_term_construct(t_string/1). pgy_term_construct(t_int/1).
pgy_term_construct(t_char/1). pgy_term_construct(atom_char/1). pgy_term_construct(string_char/1).
pgy_term_construct(t_codes/2). pgy_term_construct(t_chars/2). pgy_term_construct(atomic_text/1).
pgy_term_construct(written_text/1). pgy_term_construct(quoted_text/1). pgy_term_construct(canonical_text/1).
pgy_term_construct(t_cons/2). pgy_term_construct(t_compound/2). pgy_term_construct(t_is/2).
pgy_term_construct(atom_text/1). pgy_term_construct(int_value/1). pgy_term_construct(functor_name/1).
pgy_term_construct(functor_arity/1). pgy_term_construct(arg/2). pgy_term_construct(head/1).
pgy_term_construct(tail/1). pgy_term_construct(unify/2). pgy_term_construct(term_eq/2).
pgy_term_construct(throw/1). pgy_term_construct(throw/2). pgy_term_construct(same_cell/2).

%% Every variable name an expression, a statement or a list of them reads.
program_reads(Terms, Names) :-
    findall(V, pgr_read(Terms, V), Vs),
    sort(Vs, Names).

pgr_read(T, _) :- var(T), !, fail.
pgr_read(var(V), V) :- !, atom(V).
pgr_read(assign(_, E), V) :- !, pgr_read(E, V).
pgr_read(T, V) :-
    compound(T),
    T =.. [_|Args],
    member(A, Args),
    pgr_read(A, V).

%% A program with a string in it: a string parameter or result, or a
%% construct that makes or reads one (a writer adds its string helpers
%% for it alone).
program_has_strings(program(_, Defs)) :-
    member(function(_, Ps, T, Body), Defs),
    (   pgs_type_has(string, T)
    ;   member(param(_, PT), Ps), pgs_type_has(string, PT)
    ;   pgs_string_term(Body)
    ), !.

%% A type that is Want, or a list of one (at any depth).
pgs_type_has(Want, T) :- T == Want, !.
pgs_type_has(Want, list(T)) :- pgs_type_has(Want, T).

pgs_string_term(T) :- var(T), !, fail.
pgs_string_term(string(_)) :- !.
pgs_string_term(list(T, _)) :- pgs_type_has(string, T), !.
pgs_string_term(slice(_, _, _)) :- !.
pgs_string_term(unary(Op, _)) :- memberchk(Op, [len, char, str, parse]), !.
pgs_string_term(binary(Op, _, _)) :- memberchk(Op, [concat, code_at]), !.
pgs_string_term(T) :-
    compound(T),
    T =.. [_|Args],
    member(A, Args),
    pgs_string_term(A), !.

%% A program with a list in it: a list parameter or result, or a
%% construct that makes or reads one (a writer adds its list helpers for
%% it alone).
program_has_lists(program(_, Defs)) :-
    member(function(_, Ps, T, Body), Defs),
    (   T = list(_)
    ;   memberchk(param(_, list(_)), Ps)
    ;   pgl_list_term(Body)
    ), !.

pgl_list_term(T) :- var(T), !, fail.
pgl_list_term(list(_, Items)) :- is_list(Items), !.
pgl_list_term(get(_, _)) :- !.
pgl_list_term(set(_, _, _)) :- !.
pgl_list_term(insert(_, _, _)) :- !.
pgl_list_term(remove(_, _)) :- !.
pgl_list_term(sublist(_, _, _)) :- !.
pgl_list_term(T) :-
    compound(T),
    T =.. [_|Args],
    member(A, Args),
    pgl_list_term(A), !.

%% A list of statements every path through which returns or raises.
program_ends(Stmts) :-
    last(Stmts, S),
    pge_ends(S).

pge_ends(return(_)).
pge_ends(return).
pge_ends(raise(_)).
pge_ends(if(_, Th, El)) :- program_ends(Th), program_ends(El).

%% ---- the reference ----------------------------------------------------------------

:- use_module(library(reasoning/coding/ir/owned)).

:- dynamic pgi_traced/5.

program_call(Program, F, Args, Outcome) :-
    program_call(Program, F, Args, [], Outcome).

program_call(Program, F, Args, Options, Outcome) :-
    pgi_owned_defs(Program, Defs),
    (   memberchk(steps(Max), Options) -> true ; Max = 10000000 ),
    nb_setval('$pgi_fuel', Max),
    pgi_state_begin(Defs, Options),
    program_call_(Defs, F, Args, Options, Outcome),
    pgi_state_end(Options).

program_call_(Defs, F, Args, Options, Outcome) :-
    (   memberchk(trace(Calls), Options)
    ->  retractall(pgi_traced(_, _, _, _, _)),
        nb_setval('$pgi_trace', 1-0),
        catch(( pgi_entry(Defs, F, Args, V) -> pgi_outcome(V, Outcome) ; Outcome = failed ),
              Ball,
              pgi_ball(Ball, Outcome)),
        nb_setval('$pgi_trace', off),
        findall(call(I, Pa, G, As, O), pgi_traced(I, Pa, G, As, O), Calls0),
        msort(Calls0, Calls),
        retractall(pgi_traced(_, _, _, _, _))
    ;   catch(( pgi_entry(Defs, F, Args, V) -> pgi_outcome(V, Outcome) ; Outcome = failed ),
              Ball,
              pgi_ball(Ball, Outcome))
    ).

%% a predicate's success is `succeeded', its arguments bound as the call
%% left them; a function's value is value(V)
pgi_outcome('$pgi_succeeded', succeeded) :- !.
pgi_outcome(V, value(V)).

%% THE STATE OF A SYSTEMS PROGRAM (since 2.32.0): its tables, the module's
%% state across calls, Name-Pairs, each Pairs a sorted list of Key-Value,
%% given by tables(T0) and handed back by tables_out(T); and its host
%% functions' models, hosts([Name-Goal]), each Goal called with the
%% arguments' values and the value: call(Goal, Args, Value) (a host
%% predicate's Value true or false; a Goal that fails is false).
pgi_state_begin(Defs, Options) :-
    findall(Tb-Ps, ( pg_table(Defs, Tb, _, _, Init), msort(Init, Ps) ), T00),
    (   memberchk(tables(T0), Options)
    ->  findall(Tb-Ps, ( member(Tb-Ps1, T00), ( memberchk(Tb-Ps0, T0) -> Ps = Ps0 ; Ps = Ps1 ) ), T1)
    ;   T1 = T00
    ),
    nb_setval('$pgi_tables', T1),
    (   memberchk(hosts(Hs), Options) -> true ; Hs = [] ),
    nb_setval('$pgi_hosts', Hs).

pgi_state_end(Options) :-
    (   memberchk(tables_out(T), Options) -> nb_getval('$pgi_tables', T) ; true ).

%% The functions the reference runs: the program's, with each set,
%% insert and remove that coding/ir/owned.pl finds sound done in place.
%% The last program asked is kept with its answer: a check runs one
%% program on many calls.
pgi_owned_defs(Program, Defs) :-
    (   nb_current('$pgi_owned', P-D), P == Program
    ->  Defs = D
    ;   program_owned(Program, owned(_, Defs, _)),
        nb_setval('$pgi_owned', Program-Defs)
    ).

%% A call from outside: each argument made the reference's value of its
%% parameter's type, and the value made a Prolog term again.
pgi_entry(Defs, F, Args, V) :-
    (   memberchk(function(F, Ps, _, _), Defs), length(Ps, N), length(Args, N)
    ->  maplist(pgi_in_param, Ps, Args, Args1)
    ;   Args1 = Args
    ),
    pgi_call(Defs, F, Args1, V0),
    %% a predicate that failed fails here, so its bindings are undone
    V0 \== '$pgi_failed',
    pgi_out(V0, V).

pgi_in_param(param(_, T), A, V) :- pgi_in(T, A, V).

pgi_in(list(T), V0, V) :- is_list(V0), !, maplist(pgi_in(T), V0, Vs), pgi_list(Vs, V).
pgi_in(float, V0, V) :- integer(V0), !, V is float(V0).
pgi_in(_, V, V).

pgi_out(V0, V) :-
    (   pgi_is_list(V0)
    ->  pgi_elems(V0, Es0), maplist(pgi_out, Es0, V)
    ;   V = V0
    ).

%% A list of the reference: '$l'(N, B), N its length and B a term '$b'
%% whose first N arguments are its elements (B may have more, room a
%% list changed in place grows into; the atom '$b' has none), or '$c'
%% of such a term, a list lent (pgi_lend/1).
pgi_list(Es, '$l'(N, B)) :- length(Es, N), B =.. ['$b'|Es].
pgi_elems('$l'(N, B0), Es) :-
    pgi_buf(B0, B),
    functor(B, _, C),
    (   C =:= N -> B =.. [_|Es] ; pgi_take(1, N, B, Es) ).
pgi_is_list(X) :- compound(X), X = '$l'(_, _).
pgi_len('$l'(N, _), N).

pgi_take(I, N, B, Es) :-
    (   I > N
    ->  Es = []
    ;   arg(I, B, E), Es = [E|Es1],
        I1 is I + 1,
        pgi_take(I1, N, B, Es1)
    ).

pgi_ball(program_error(K), raised(K)) :- !.
pgi_ball(pgi_error(F), raised_error(F)) :- !.
pgi_ball(pgi_error(F, ctx(PI, M)), raised_error(F, C)) :- !, C =.. [context, PI, M].
pgi_ball(error(evaluation_error(int_overflow), _), raised(int_overflow)) :- !.
pgi_ball(error(evaluation_error(float_overflow), _), raised(float_overflow)) :- !.
pgi_ball(pgi_limit, limit) :- !.
pgi_ball(Ball, _) :- throw(Ball).

pgi_tick :-
    nb_getval('$pgi_fuel', N),
    (   N =< 0
    ->  throw(pgi_limit)
    ;   N1 is N - 1, nb_setval('$pgi_fuel', N1)
    ).

%% A string made: a step a code point; a list made: a step an element.
pgi_made(S) :-
    (   string(S) -> string_length(S, K) ; pgi_len(S, K) ),
    pgi_spend(K).

%% K steps spent at once: an element a list changed in place moves.
pgi_spend(K) :-
    nb_getval('$pgi_fuel', N),
    (   N < K
    ->  throw(pgi_limit)
    ;   N1 is N - K, nb_setval('$pgi_fuel', N1)
    ).

pgi_call(Defs, F, Args, V) :-
    (   nb_current('$pgi_trace', I-Parent)
    ->  pgi_call_traced(Defs, F, Args, V, I, Parent)
    ;   pgi_call_(Defs, F, Args, V)
    ).

%% A call of a traced run: its Id taken as it begins, its outcome noted as
%% it ends, whether it returns, raises or runs out of steps.
pgi_call_traced(Defs, F, Args, V, I, Parent) :-
    I1 is I + 1,
    nb_setval('$pgi_trace', I1-I),
    maplist(pgi_out, Args, As),
    catch(pgi_call_(Defs, F, Args, V), Ball,
          (   ( catch(pgi_ball(Ball, O), _, fail) -> true ; O = failed ),
              assertz(pgi_traced(I, Parent, F, As, O)),
              throw(Ball)
          )),
    pgi_out(V, VO),
    assertz(pgi_traced(I, Parent, F, As, value(VO))),
    nb_getval('$pgi_trace', Next-_),
    nb_setval('$pgi_trace', Next-Parent).

pgi_call_(Defs, F, Args, V) :-
    memberchk(function(F, Ps, T, Body), Defs),
    pgi_tick,
    pgi_bind(Ps, Args, Env),
    pgi_stmts(Body, Defs, T, Env, R),
    (   R = returned(V0) -> pgi_as(T, V0, V)
    ;   R = ended(V0) -> V = V0
    ;   V = none
    ).

pgi_bind([], [], []).
pgi_bind([param(P, T)|Ps], [A|As], [P=V|Env]) :-
    pgi_as(T, A, V),
    pgi_bind(Ps, As, Env).

%% A value made the type it goes to: an int to a float (a list of
%% floats holds floats alone: a literal's ints are made floats where it
%% is made, and each list type fits itself alone).
pgi_as(float, V0, V) :- integer(V0), !, V is float(V0).
pgi_as(_, V, V).

pgi_stmts([], _, _, Env, normal(Env)).
pgi_stmts([S|Ss], Defs, T, Env0, R) :-
    pgi_stmt(S, Defs, T, Env0, R0),
    (   R0 = normal(Env1) -> pgi_stmts(Ss, Defs, T, Env1, R) ; R = R0 ).

pgi_stmt(assign(V, E), Defs, _, Env0, normal(Env)) :-
    pgi_eval(E, Defs, Env0, X0),
    (   select(V=Old, Env0, Rest)
    ->  ( float(Old), integer(X0) -> X is float(X0) ; X = X0 ),
        Env = [V=X|Rest]
    ;   Env = [V=X0|Env0]
    ).
pgi_stmt(if(C, Th, El), Defs, T, Env, R) :-
    pgi_eval(C, Defs, Env, B),
    (   B == true -> pgi_stmts(Th, Defs, T, Env, R) ; pgi_stmts(El, Defs, T, Env, R) ).
pgi_stmt(while(C, B), Defs, T, Env, R) :-
    pgi_tick,
    pgi_eval(C, Defs, Env, X),
    (   X == true
    ->  pgi_stmts(B, Defs, T, Env, R0),
        (   R0 = normal(Env1) -> pgi_stmt(while(C, B), Defs, T, Env1, R) ; R = R0 )
    ;   R = normal(Env)
    ).
pgi_stmt(return(E), Defs, _, Env, returned(V)) :-
    pgi_eval(E, Defs, Env, V).
pgi_stmt(return, _, _, _, returned(none)).
pgi_stmt(raise(K), _, _, _, _) :-
    throw(program_error(K)).
pgi_stmt(do(call(G, As)), Defs, _, Env, normal(Env)) :-
    pgi_eval(call(G, As), Defs, Env, _).
pgi_stmt(succeed, _, _, _, ended('$pgi_succeeded')).
pgi_stmt(fail, _, _, _, ended('$pgi_failed')).
pgi_stmt(throw(E), Defs, _, Env, _) :-
    pgi_eval(E, Defs, Env, X0),
    %% a type error whose culprit is unbound is an instantiation error, as
    %% swipl's PL_error() and Cocolog's coco_m_type_error() make it
    (   X0 = type_error(Ty, C), var(C), Ty \== variable -> X = instantiation_error ; X = X0 ),
    throw(pgi_error(X)).
pgi_stmt(throw(E, context(string(P), int(A), M)), Defs, _, Env, _) :-
    pgi_eval(E, Defs, Env, X),
    atom_string(PA, P),
    (   M = string(MS) -> atom_string(MA, MS) ; true ),
    throw(pgi_error(X, ctx(PA/A, MA))).
pgi_stmt(table_put(Tb, K, V), Defs, _, Env, normal(Env)) :-
    pgi_evals([K, V], Defs, Env, [XK, XV]),
    pgi_table_update(Tb, XK, put(XV)).
pgi_stmt(set_field(var(V), FN, E), Defs, _, Env, normal(Env)) :-
    pgi_eval(E, Defs, Env, X),
    memberchk(V=R, Env),
    pgi_field_pos(Defs, R, FN, P),
    setarg(P, R, X).
pgi_stmt(reset(var(V)), Defs, _, Env, normal(Env)) :-
    memberchk(V=R, Env),
    arg(1, R, RN),
    memberchk(record(RN, Fs), Defs),
    %% a walk, not forall/2: a forall's setarg/3 is undone as it ends
    pgi_reset(Fs, 2, R).
pgi_stmt(table_remove(Tb, K), Defs, _, Env, normal(Env)) :-
    pgi_eval(K, Defs, Env, XK),
    pgi_table_update(Tb, XK, remove).
pgi_stmt(do(host(H, As)), Defs, _, Env, normal(Env)) :-
    pgi_eval(host(H, As), Defs, Env, _).

pgi_eval(int(N), _, _, N).
pgi_eval(float(X), _, _, X).
pgi_eval(bool(B), _, _, B).
pgi_eval(string(S), _, _, S).
pgi_eval(slice(S, I, J), Defs, Env, X) :-
    pgi_eval(S, Defs, Env, XS),
    pgi_eval(I, Defs, Env, XI),
    pgi_eval(J, Defs, Env, XJ),
    string_length(XS, N),
    (   XI >= 0, XI =< XJ, XJ =< N
    ->  L is XJ - XI,
        sub_string(XS, XI, L, _, X),
        pgi_made(X)
    ;   throw(program_error(index_error))
    ).
pgi_eval(list(T, Items), Defs, Env, X) :-
    pgi_evals(Items, Defs, Env, Xs),
    maplist(pgi_as(T), Xs, Ys),
    pgi_list(Ys, X),
    pgi_made(X).
pgi_eval(get(L, I), Defs, Env, X) :-
    pgi_evals([L, I], Defs, Env, [XL, XI]),
    XL = '$l'(N, B0),
    pgi_buf(B0, B),
    (   XI >= 0, XI < N -> P is XI + 1, arg(P, B, X) ; throw(program_error(index_error)) ).
pgi_eval(set(L, I, V), Defs, Env, X) :-
    pgi_evals([L, I, V], Defs, Env, [XL, XI, XV]),
    pgi_len(XL, N),
    (   XI >= 0, XI < N
    ->  pgi_elems(XL, Es),
        length(Before, XI),
        append(Before, [_|After], Es),
        append(Before, [XV|After], Es1),
        pgi_list(Es1, X),
        pgi_made(X)
    ;   throw(program_error(index_error))
    ).
pgi_eval(insert(L, I, V), Defs, Env, X) :-
    pgi_evals([L, I, V], Defs, Env, [XL, XI, XV]),
    pgi_len(XL, N),
    (   XI >= 0, XI =< N
    ->  pgi_elems(XL, Es),
        length(Before, XI),
        append(Before, After, Es),
        append(Before, [XV|After], Es1),
        pgi_list(Es1, X),
        pgi_made(X)
    ;   throw(program_error(index_error))
    ).
pgi_eval(remove(L, I), Defs, Env, X) :-
    pgi_evals([L, I], Defs, Env, [XL, XI]),
    pgi_len(XL, N),
    (   XI >= 0, XI < N
    ->  pgi_elems(XL, Es),
        length(Before, XI),
        append(Before, [_|After], Es),
        append(Before, After, Es1),
        pgi_list(Es1, X),
        pgi_made(X)
    ;   throw(program_error(index_error))
    ).
pgi_eval(sublist(L, I, J), Defs, Env, X) :-
    pgi_evals([L, I, J], Defs, Env, [XL, XI, XJ]),
    pgi_len(XL, N),
    (   XI >= 0, XI =< XJ, XJ =< N
    ->  K is XJ - XI,
        pgi_elems(XL, Es),
        length(Before, XI),
        append(Before, Rest, Es),
        length(Es1, K),
        append(Es1, _, Rest),
        pgi_list(Es1, X),
        pgi_made(X)
    ;   throw(program_error(index_error))
    ).
pgi_eval(set_in(L, I, V), Defs, Env, X) :-
    pgi_evals([L, I, V], Defs, Env, [XL0, XI, XV]),
    pgi_len(XL0, N),
    (   XI >= 0, XI < N
    ->  pgi_own(XL0, N, XL),
        XL = '$l'(_, B),
        P is XI + 1, setarg(P, B, XV), X = XL
    ;   throw(program_error(index_error))
    ).
pgi_eval(insert_in(L, I, V), Defs, Env, X) :-
    pgi_evals([L, I, V], Defs, Env, [XL0, XI, XV]),
    pgi_len(XL0, N),
    (   XI >= 0, XI =< N
    ->  N1 is N + 1,
        pgi_own(XL0, N1, '$l'(_, B0)),
        pgi_room(N, B0, B),
        pgi_shift_up(N, XI, B),
        P is XI + 1, setarg(P, B, XV),
        X = '$l'(N1, B)
    ;   throw(program_error(index_error))
    ).
pgi_eval(remove_in(L, I), Defs, Env, X) :-
    pgi_evals([L, I], Defs, Env, [XL0, XI]),
    pgi_len(XL0, N),
    (   XI >= 0, XI < N
    ->  pgi_own(XL0, N, '$l'(_, B)),
        P is XI + 2,
        pgi_shift_down(P, N, B),
        N1 is N - 1, X = '$l'(N1, B)
    ;   throw(program_error(index_error))
    ).
pgi_eval(copy(L), Defs, Env, X) :-
    pgi_eval(L, Defs, Env, XL),
    pgi_elems(XL, Es),
    pgi_list(Es, X),
    pgi_made(X).
pgi_eval(lend(L), Defs, Env, X) :-
    pgi_eval(L, Defs, Env, X),
    pgi_lend(X).
pgi_eval(var(V), _, Env, X) :- memberchk(V=X, Env).
pgi_eval(call(G, As), Defs, Env, X) :-
    pgi_evals(As, Defs, Env, Xs),
    (   memberchk(function(G, _, pred, _), Defs)
    ->  %% a predicate's call is true where it succeeded, its bindings
        %% kept; false where it failed, its bindings undone
        (   pgi_call(Defs, G, Xs, R), R == '$pgi_succeeded' -> X = true ; X = false )
    ;   pgi_call(Defs, G, Xs, X)
    ).
%% ---- terms (since 2.32.0): a term of the IR is a Prolog term ----------------
pgi_eval(t_atom(S), Defs, Env, X) :- pgi_eval(S, Defs, Env, XS), atom_string(X, XS).
pgi_eval(t_string(S), Defs, Env, X) :- pgi_eval(S, Defs, Env, X).
pgi_eval(t_int(I), Defs, Env, X) :- pgi_eval(I, Defs, Env, X).
pgi_eval(t_char(I), Defs, Env, X) :-
    pgi_eval(I, Defs, Env, XI),
    (   integer(XI), XI >= 0, XI =< 0x10FFFF -> char_code(X, XI) ; throw(program_error(invalid_code)) ).
pgi_eval(t_nil, _, _, []).
pgi_eval(t_var, _, _, _).
pgi_eval(t_cons(H, R), Defs, Env, [XH|XR]) :- pgi_evals([H, R], Defs, Env, [XH, XR]).
pgi_eval(t_compound(N, As), Defs, Env, X) :-
    pgi_eval(N, Defs, Env, XN), atom_string(A, XN),
    pgi_evals(As, Defs, Env, Xs),
    X =.. [A|Xs].
pgi_eval(t_is(Kind, A), Defs, Env, X) :-
    pgi_eval(A, Defs, Env, XA),
    ( pgi_term_is(Kind, XA) -> X = true ; X = false ).
pgi_eval(atom_text(A), Defs, Env, X) :-
    pgi_eval(A, Defs, Env, XA),
    (   atom(XA) -> atom_string(XA, X)
    ;   XA == [] -> X = "[]"
    ;   throw(program_error(term_kind))
    ).
pgi_eval(t_codes(S, R), Defs, Env, X) :-
    pgi_evals([S, R], Defs, Env, [XS, XR]), string_codes(XS, Cs), append(Cs, XR, X).
pgi_eval(t_chars(S, R), Defs, Env, X) :-
    pgi_evals([S, R], Defs, Env, [XS, XR]), string_chars(XS, Cs), append(Cs, XR, X).
pgi_eval(atomic_text(A), Defs, Env, X) :-
    pgi_eval(A, Defs, Env, XA),
    (   string(XA) -> X = XA
    ;   atomic(XA) -> format(string(X), '~w', [XA])
    ;   throw(program_error(term_kind))
    ).
pgi_eval(written_text(A), Defs, Env, X) :-
    pgi_eval(A, Defs, Env, XA), pgi_written(XA, [numbervars(true)], X).
pgi_eval(quoted_text(A), Defs, Env, X) :-
    pgi_eval(A, Defs, Env, XA), pgi_written(XA, [quoted(true), numbervars(true)], X).
pgi_eval(canonical_text(A), Defs, Env, X) :-
    pgi_eval(A, Defs, Env, XA), pgi_written(XA, [quoted(true), ignore_ops(true), numbervars(true)], X).
pgi_eval(atom_char(A), Defs, Env, X) :-
    pgi_eval(A, Defs, Env, XA),
    (   atom(XA) -> ( atom_length(XA, 1) -> char_code(XA, X) ; X = -1 )
    ;   XA == [] -> X = -1
    ;   throw(program_error(term_kind))
    ).
pgi_eval(string_char(A), Defs, Env, X) :-
    pgi_eval(A, Defs, Env, XA),
    (   string(XA), string_length(XA, 1) -> string_code(1, XA, X) ; X = -1 ).
pgi_eval(int_value(A), Defs, Env, X) :-
    pgi_eval(A, Defs, Env, XA),
    ( integer(XA) -> X = XA ; throw(program_error(term_kind)) ).
pgi_eval(functor_name(A), Defs, Env, X) :-
    pgi_eval(A, Defs, Env, XA),
    (   XA == []
    ->  X = "[]"
    ;   ( atom(XA) ; compound(XA) ), \+ pgi_cell(XA)
    ->  functor(XA, N, _), atom_string(N, X)
    ;   throw(program_error(term_kind))
    ).
pgi_eval(functor_arity(A), Defs, Env, X) :-
    pgi_eval(A, Defs, Env, XA),
    (   ( atom(XA) ; XA == [] ; compound(XA) ), \+ pgi_cell(XA)
    ->  functor(XA, _, X)
    ;   throw(program_error(term_kind))
    ).
pgi_eval(arg(I, A), Defs, Env, X) :-
    pgi_evals([I, A], Defs, Env, [XI, XA]),
    (   compound(XA), \+ pgi_cell(XA)
    ->  functor(XA, _, N),
        ( XI >= 1, XI =< N -> arg(XI, XA, X) ; throw(program_error(index_error)) )
    ;   throw(program_error(term_kind))
    ).
pgi_eval(head(A), Defs, Env, X) :-
    pgi_eval(A, Defs, Env, XA),
    ( pgi_cell(XA) -> XA = [X|_] ; throw(program_error(term_kind)) ).
pgi_eval(tail(A), Defs, Env, X) :-
    pgi_eval(A, Defs, Env, XA),
    ( pgi_cell(XA) -> XA = [_|X] ; throw(program_error(term_kind)) ).
pgi_eval(unify(A, B), Defs, Env, X) :-
    pgi_evals([A, B], Defs, Env, [XA, XB]),
    ( XA = XB -> X = true ; X = false ).
pgi_eval(term_eq(A, B), Defs, Env, X) :-
    pgi_evals([A, B], Defs, Env, [XA, XB]),
    ( XA == XB -> X = true ; X = false ).
pgi_eval(new_record(R), Defs, _, X) :-
    memberchk(record(R, Fs), Defs),
    findall(V, ( member(field(_, _, D), Fs), pgi_default(D, V) ), Vs),
    X =.. ['$r', R|Vs].
pgi_eval(field(var(V), FN), Defs, Env, X) :-
    memberchk(V=R, Env),
    pgi_field_pos(Defs, R, FN, P),
    arg(P, R, X).
pgi_eval(same_cell(A, B), Defs, Env, X) :-
    pgi_evals([A, B], Defs, Env, [XA, XB]),
    ( same_term(XA, XB) -> X = true ; X = false ).
pgi_eval(table_has(Tb, K), Defs, Env, X) :-
    pgi_eval(K, Defs, Env, XK),
    pgi_table_pairs(Tb, Ps),
    ( memberchk(XK-_, Ps) -> X = true ; X = false ).
pgi_eval(table_get(Tb, K), Defs, Env, X) :-
    pgi_eval(K, Defs, Env, XK),
    pgi_table_pairs(Tb, Ps),
    ( memberchk(XK-X0, Ps) -> X = X0 ; throw(program_error(key_error)) ).
pgi_eval(host(H, As), Defs, Env, X) :-
    pgi_evals(As, Defs, Env, Xs),
    nb_getval('$pgi_hosts', Hs),
    (   memberchk(H-Goal, Hs)
    ->  (   memberchk(host(H, _, pred), Defs)
        ->  ( call(Goal, Xs, X0), X0 == true -> X = true ; X = false )
        ;   ( call(Goal, Xs, X) -> true ; throw(program_error(host_failed)) )
        )
    ;   throw(program_error(no_host))
    ).
pgi_eval(binary(and, A, B), Defs, Env, X) :- !,
    pgi_eval(A, Defs, Env, XA),
    (   XA == true -> pgi_eval(B, Defs, Env, X) ; X = false ).
pgi_eval(binary(or, A, B), Defs, Env, X) :- !,
    pgi_eval(A, Defs, Env, XA),
    (   XA == true -> X = true ; pgi_eval(B, Defs, Env, X) ).
pgi_eval(binary(Op, A, B), Defs, Env, X) :-
    pgi_eval(A, Defs, Env, XA),
    pgi_eval(B, Defs, Env, XB),
    pgi_binary(Op, XA, XB, X).
pgi_eval(unary(Op, A), Defs, Env, X) :-
    pgi_eval(A, Defs, Env, XA),
    pgi_unary(Op, XA, X).

pgi_term_is(var, X) :- var(X).
pgi_term_is(atom, X) :- atom(X).
pgi_term_is(integer, X) :- integer(X).
pgi_term_is(float, X) :- float(X).
pgi_term_is(number, X) :- number(X).
pgi_term_is(atomic, X) :- atomic(X).
pgi_term_is(string, X) :- string(X).
pgi_term_is(compound, X) :- compound(X).
pgi_term_is(callable, X) :- callable(X).
pgi_term_is(cons, X) :- pgi_cell(X).
pgi_term_is(nil, X) :- X == [].

%% a record of the reference: '$r'(Name, F1, ..., Fn), changed in place by
%% setarg/3; a field's place in it, and a default's value
pgi_field_pos(Defs, R, FN, P) :-
    arg(1, R, RN),
    memberchk(record(RN, Fs), Defs),
    nth1(I, Fs, field(FN, _, _)), !,
    P is I + 1.

pgi_reset([], _, _).
pgi_reset([field(_, _, D)|Fs], P, R) :-
    pgi_default(D, X), setarg(P, R, X),
    P1 is P + 1,
    pgi_reset(Fs, P1, R).

pgi_default(none, '$none') :- !.
pgi_default(D, X) :- pgi_eval(D, [], [], X).

%% a list's cell, [H|T]
pgi_cell(X) :- nonvar(X), X = [_|_].

%% a table's pairs, and a change of them: put(V) or remove
pgi_table_pairs(Tb, Ps) :-
    nb_getval('$pgi_tables', T),
    ( memberchk(Tb-Ps, T) -> true ; Ps = [] ).

pgi_table_update(Tb, K, Change) :-
    nb_getval('$pgi_tables', T0),
    ( select(Tb-Ps0, T0, Rest) -> true ; Ps0 = [], Rest = T0 ),
    ( select(K-_, Ps0, Ps1) -> true ; Ps1 = Ps0 ),
    ( Change = put(V) -> msort([K-V|Ps1], Ps) ; Ps = Ps1 ),
    nb_setval('$pgi_tables', [Tb-Ps|Rest]).

pgi_evals([], _, _, []).
pgi_evals([A|As], Defs, Env, [X|Xs]) :-
    pgi_eval(A, Defs, Env, X),
    pgi_evals(As, Defs, Env, Xs).

%% A LENT LIST (since 2.24.8): lend(var(V)) gives V's list as it is,
%% with no step, and makes its B '$c'(B) in V's list (setarg/3), which
%% the list given shares: one buffer, its elements read through the
%% '$c' (pgi_buf/2). A change in place of a list whose B is '$c'(B1)
%% first makes it a list of its own, its N elements in a new '$b' with
%% room for Room (four at least), a step an element; the other keeps
%% the '$c', so its first change copies too.
pgi_lend(X) :-
    X = '$l'(_, B0),
    (   B0 = '$c'(_)
    ->  true
    ;   setarg(2, X, '$c'(B0))
    ).

pgi_buf(B0, B) :-
    (   B0 = '$c'(B1) -> B = B1 ; B = B0 ).

pgi_own(XL, Room, X) :-
    XL = '$l'(N, B0),
    (   B0 = '$c'(B1)
    ->  pgi_spend(N),
        C is max(4, Room),
        functor(B, '$b', C),
        pgi_fill(1, N, B1, B),
        X = '$l'(N, B)
    ;   X = XL
    ).

%% A buffer with room for one more element: B0 itself, or a new one of
%% twice its size (four at least) holding its N elements, a step each.
pgi_room(N, B0, B) :-
    functor(B0, _, C),
    (   N < C
    ->  B = B0
    ;   C1 is max(4, 2 * C),
        pgi_spend(N),
        functor(B, '$b', C1),
        pgi_fill(1, N, B0, B)
    ).

pgi_fill(I, N, B0, B) :-
    (   I > N
    ->  true
    ;   arg(I, B0, E), arg(I, B, E),
        I1 is I + 1,
        pgi_fill(I1, N, B0, B)
    ).

%% The elements at indexes I .. N - 1 moved one place up, a step each.
pgi_shift_up(N, I, B) :-
    K is N - I,
    pgi_spend(K),
    pgi_up(N, I, B).

pgi_up(P, I, B) :-
    (   P =< I
    ->  true
    ;   arg(P, B, E), P1 is P + 1, setarg(P1, B, E),
        P0 is P - 1,
        pgi_up(P0, I, B)
    ).

%% The elements at places P .. N moved one place down, a step each.
pgi_shift_down(P, N, B) :-
    K is N - P + 1,
    (   K > 0 -> pgi_spend(K) ; true ),
    pgi_down(P, N, B).

pgi_down(P, N, B) :-
    (   P > N
    ->  true
    ;   arg(P, B, E), P0 is P - 1, setarg(P0, B, E),
        P1 is P + 1,
        pgi_down(P1, N, B)
    ).

%% Two numbers as the IR combines them: two ints as they are, else both
%% made floats.
pgi_pair(A, B, A, B) :- integer(A), integer(B), !.
pgi_pair(A, B, FA, FB) :- FA is float(A), FB is float(B).

pgi_binary(add, A, B, X) :- pgi_pair(A, B, A1, B1), X is A1 + B1.
pgi_binary(sub, A, B, X) :- pgi_pair(A, B, A1, B1), X is A1 - B1.
pgi_binary(mul, A, B, X) :- pgi_pair(A, B, A1, B1), X is A1 * B1.
pgi_binary(div, A, B, X) :- pgi_nonzero(B), X is float(A) / float(B).
pgi_binary(quot, A, B, X) :- pgi_nonzero(B), X is A // B.
pgi_binary(rem, A, B, X) :- pgi_nonzero(B), X is A rem B.
pgi_binary(eq, A, B, X) :- pgi_truth(pgi_compare(=:=, A, B), X).
pgi_binary(ne, A, B, X) :- pgi_truth(\+ pgi_compare(=:=, A, B), X).
pgi_binary(lt, A, B, X) :- pgi_truth(pgi_compare(<, A, B), X).
pgi_binary(le, A, B, X) :- pgi_truth(pgi_compare(=<, A, B), X).
pgi_binary(gt, A, B, X) :- pgi_truth(pgi_compare(>, A, B), X).
pgi_binary(ge, A, B, X) :- pgi_truth(pgi_compare(>=, A, B), X).
pgi_binary(concat, A, B, X) :-
    (   string(A)
    ->  string_concat(A, B, X)
    ;   pgi_elems(A, EA), pgi_elems(B, EB), append(EA, EB, E), pgi_list(E, X)
    ),
    pgi_made(X).
pgi_binary(code_at, S, I, X) :-
    string_length(S, N),
    (   I >= 0, I < N
    ->  P is I + 1, string_code(P, S, X)
    ;   throw(program_error(index_error))
    ).

pgi_nonzero(B) :-
    (   B =:= 0 -> throw(program_error(zero_division)) ; true ).

pgi_compare(=:=, A, B) :- pgi_is_list(A), !, pgi_lists_equal(A, B).
pgi_compare(=:=, A, B) :- ( atom(A) ; string(A) ), !, A == B.
pgi_compare(Op, A, B) :-
    string(A), !,
    compare(O, A, B),
    pgi_order(Op, O).
pgi_compare(Op, A, B) :-
    pgi_pair(A, B, A1, B1),
    G =.. [Op, A1, B1],
    call(G).

%% Two lists equal: one length, and each two elements at one index
%% equal as the IR's eq says (two numbers by value).
pgi_lists_equal('$l'(N, A0), '$l'(N, B0)) :-
    pgi_buf(A0, A), pgi_buf(B0, B),
    pgi_args_equal(1, N, A, B).

pgi_args_equal(I, N, A, B) :-
    (   I > N
    ->  true
    ;   arg(I, A, X), arg(I, B, Y),
        pgi_compare(=:=, X, Y),
        I1 is I + 1,
        pgi_args_equal(I1, N, A, B)
    ).

pgi_order(<, <).
pgi_order(=<, <).
pgi_order(=<, =).
pgi_order(>, >).
pgi_order(>=, >).
pgi_order(>=, =).

pgi_truth(G, X) :-
    (   call(G) -> X = true ; X = false ).

pgi_unary(neg, A, X) :- X is -A.
pgi_unary(abs, A, X) :- X is abs(A).
pgi_unary(not, A, X) :- ( A == true -> X = false ; X = true ).
pgi_unary(float, A, X) :- X is float(A).
pgi_unary(trunc, A, X) :- ( integer(A) -> X = A ; X is truncate(A) ).
pgi_unary(len, S, N) :- ( string(S) -> string_length(S, N) ; pgi_len(S, N) ).
pgi_unary(char, N, X) :-
    (   pgc_code(N) -> string_codes(X, [N]), pgi_made(X)
    ;   throw(program_error(invalid_code))
    ).
pgi_unary(str, N, X) :- number_codes(N, Cs), string_codes(X, Cs), pgi_made(X).
pgi_unary(parse, S, X) :-
    string_codes(S, Cs),
    (   Cs = [0'-|Ds] -> Neg = true ; Ds = Cs, Neg = false ),
    (   Ds \== [], forall(member(D, Ds), ( D >= 0'0, D =< 0'9 ))
    ->  foldl(pgi_digit, Ds, 0, V),
        (   Neg == true -> X = V ; X is -V )
    ;   throw(program_error(not_a_number))
    ).

%% Digits gathered below zero, so the least int is reached: a positive
%% number is then negated, and past 2^63 - 1 raises int_overflow.
pgi_digit(D, V0, V) :- V is V0 * 10 - (D - 0'0).

%% (2.81.0) a term written to a string with write_term/2's options
pgi_written(T, Os, S) :-
    with_output_to(string(S), write_term(T, Os)).

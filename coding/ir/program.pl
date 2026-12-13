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
%%     program_values(?Set, ?Values)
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
%% 0xDFFF; no NUL, at which the text of many a tool stops), or, as a
%% function's type alone, none. A body is a list of statements:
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
%%     binary(Op, A, B)           add sub mul: numbers; two ints give an
%%                                int, else both are made floats
%%                                div: numbers, both made floats, a float
%%                                quot rem: two ints; quot truncates
%%                                toward zero, rem has the sign of A
%%                                eq ne: two numbers, two bools or two
%%                                strings
%%                                lt le gt ge: two numbers, or two
%%                                strings in the order of their code
%%                                points; an int beside a float is made
%%                                a float first
%%                                and or: two bools, B only where needed
%%                                concat: two strings, A then B
%%                                code_at: a string and an int, the code
%%                                point at index B
%%     unary(Op, A)               neg abs: a number, its type; not: a
%%                                bool; float: a number made a float;
%%                                trunc: a number made an int, toward
%%                                zero; len: the number of code points
%%                                of a string; char: an int made the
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
%% zero_division; code_at outside 0 .. len - 1 and slice outside
%% 0 =< I =< J =< len raise index_error; char of an int that is no code
%% point of a string raises invalid_code; parse of a string that is not
%% of its form raises not_a_number (the form is asked first, then the
%% size); raise(Kind) raises Kind. The rem of the least int by -1 is 0.
%% A float that underflows is what IEEE makes of it. No construct makes a
%% NaN. The operands of a construct are evaluated from the first.
%%
%% THE CHECK. program_check/2 answers [] for a program every writer can
%% compile, else the errors, each a term: shape(Where, Term), name(Name),
%% duplicate_function(F), duplicate_param(F, P), param_type(F, P, T),
%% return_type(F, T), undefined(F, Var), unknown_function(F, G),
%% arity(F, G, N), type(F, Expr, Want, Got), condition(F, Expr, Got),
%% retype(F, Var, Was, Now), branch_type(F, Var), void_value(F, G),
%% return_value(F, Want, Got), missing_value(F), value_in_none(F),
%% missing_return(F) and dead_code(F, Stmt). A variable must be defined
%% on every path before it is read: one an if defines in one branch alone
%% is not defined after it, and one a while's body defines is not defined
%% after the loop. A name is a lower-case letter, then letters, digits
%% and `_', with no `__' (the writers keep `__' for names of their own).
%%
%% THE OUTCOME of program_call/4 is value(V), raised(Kind), or `limit'
%% where the reference ran out of its ten million steps (a loop that does
%% not end; some two microseconds a step); program_call/5's steps(N) sets
%% another number. A string that concat, slice, char or str makes costs a
%% step a code point too, so a program that makes too much text ends in
%% `limit', as one that loops too long does.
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
%% and one of 300 code points.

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
            Sigs),
    pgc_duplicates(Good, Es2, Es3),
    pgc_functions(Good, Sigs, Es3, Es).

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
    (   D = function(_, Ps, _, Body), is_list(Ps), is_list(Body),
        forall(member(P, Ps), P = param(_, _))
    ->  Good = [D|Good1], Es0 = Es1
    ;   Good = Good1, Es0 = [shape(function, D)|Es1]
    ),
    pgc_defs_shape(Ds, Good1, Es1, Es).

pgc_duplicates(Defs, Es0, Es) :-
    findall(F, member(function(F, _, _, _), Defs), Fs),
    msort(Fs, Sorted),
    findall(duplicate_function(F), ( append(_, [F, F|_], Sorted) ), Dups0),
    sort(Dups0, Dups),
    append(Dups, Es, Es0).

pgc_functions([], _, Es, Es).
pgc_functions([D|Ds], Sigs, Es0, Es) :-
    pgc_function(D, Sigs, Es0, Es1),
    pgc_functions(Ds, Sigs, Es1, Es).

pgc_function(function(F, Ps, T, Body), Sigs, Es0, Es) :-
    pgc_name_ok(F, Es0, Es1),
    (   memberchk(T, [int, float, bool, string, none]) -> Es1 = Es2 ; Es1 = [return_type(F, T)|Es2] ),
    pgc_params(Ps, F, [], Env, Es2, Es3),
    Ctx = c(F, Sigs, T),
    pgc_stmts(Body, Ctx, Env, _, Ends, Es3, Es4),
    (   Ends == no, T \== none
    ->  Es4 = [missing_return(F)|Es]
    ;   Es4 = Es
    ).

pgc_params([], _, Env, Env, Es, Es).
pgc_params([param(P, PT)|Ps], F, Env0, Env, Es0, Es) :-
    pgc_name_ok(P, Es0, Es1),
    (   memberchk(PT, [int, float, bool, string]) -> Es1 = Es2 ; Es1 = [param_type(F, P, PT)|Es2] ),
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
    ;   pgc_fits(TE, T) -> Es1 = Es
    ;   Es1 = [return_value(F, T, TE)|Es]
    ).
pgc_stmt(return, c(F, _, T), Env, Env, yes, Es0, Es) :- !,
    (   T == none -> Es0 = Es ; Es0 = [missing_value(F)|Es] ).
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
pgc_expr(c(F, _, _), _, E, error, [shape(F, E)|Es], Es).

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
pgc_binary_type(eq, A, B, bool) :- pgc_number(A), pgc_number(B).
pgc_binary_type(order, string, string, bool) :- !.
pgc_binary_type(order, A, B, bool) :- pgc_number(A), pgc_number(B).
pgc_binary_type(logic, bool, bool, bool).
pgc_binary_type(concat, string, string, string).
pgc_binary_type(index, string, int, int).

pgc_binary_want(arith, numbers).
pgc_binary_want(div, numbers).
pgc_binary_want(intop, ints).
pgc_binary_want(eq, 'two numbers, two bools or two strings').
pgc_binary_want(order, 'two numbers or two strings').
pgc_binary_want(logic, bools).
pgc_binary_want(concat, strings).
pgc_binary_want(index, 'a string and an int').

pgc_unary_type(neg, T, T) :- pgc_number(T).
pgc_unary_type(abs, T, T) :- pgc_number(T).
pgc_unary_type(not, bool, bool).
pgc_unary_type(float, T, float) :- pgc_number(T).
pgc_unary_type(trunc, T, int) :- pgc_number(T).
pgc_unary_type(len, string, int).
pgc_unary_type(char, int, string).
pgc_unary_type(str, int, string).
pgc_unary_type(parse, string, int).

pgc_unary_want(neg, a_number).
pgc_unary_want(abs, a_number).
pgc_unary_want(not, a_bool).
pgc_unary_want(float, a_number).
pgc_unary_want(trunc, a_number).
pgc_unary_want(len, a_string).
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
program_expr_type(Program, Vars, Expr, Type) :-
    pgc_sigs(Program, Sigs),
    pgc_expr(c(none, Sigs, none), Vars, Expr, Type, _, []).

%% The variables defined after Stmts (where they do not end), from Vars
%% defined before: the check's own rule.
program_stmts_vars(Program, Vars, Stmts, After) :-
    pgc_sigs(Program, Sigs),
    pgc_stmts(Stmts, c(none, Sigs, none), Vars, After, _, _, []).

pgc_sigs(program(_, Defs), Sigs) :-
    findall(F-sig(PTs, T),
            ( member(function(F, Ps, T, _), Defs), findall(PT, member(param(_, PT), Ps), PTs) ),
            Sigs).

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
    (   T == string
    ;   memberchk(param(_, string), Ps)
    ;   pgs_string_term(Body)
    ), !.

pgs_string_term(T) :- var(T), !, fail.
pgs_string_term(string(_)) :- !.
pgs_string_term(slice(_, _, _)) :- !.
pgs_string_term(unary(Op, _)) :- memberchk(Op, [len, char, str, parse]), !.
pgs_string_term(binary(Op, _, _)) :- memberchk(Op, [concat, code_at]), !.
pgs_string_term(T) :-
    compound(T),
    T =.. [_|Args],
    member(A, Args),
    pgs_string_term(A), !.

%% A list of statements every path through which returns or raises.
program_ends(Stmts) :-
    last(Stmts, S),
    pge_ends(S).

pge_ends(return(_)).
pge_ends(return).
pge_ends(raise(_)).
pge_ends(if(_, Th, El)) :- program_ends(Th), program_ends(El).

%% ---- the reference ----------------------------------------------------------------

program_call(Program, F, Args, Outcome) :-
    program_call(Program, F, Args, [], Outcome).

program_call(program(_, Defs), F, Args, Options, Outcome) :-
    (   memberchk(steps(Max), Options) -> true ; Max = 10000000 ),
    nb_setval('$pgi_fuel', Max),
    catch(( pgi_call(Defs, F, Args, V) -> Outcome = value(V) ; Outcome = failed ),
          Ball,
          pgi_ball(Ball, Outcome)).

pgi_ball(program_error(K), raised(K)) :- !.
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

%% A string made: a step a code point.
pgi_made(S) :-
    string_length(S, K),
    nb_getval('$pgi_fuel', N),
    (   N < K
    ->  throw(pgi_limit)
    ;   N1 is N - K, nb_setval('$pgi_fuel', N1)
    ).

pgi_call(Defs, F, Args, V) :-
    memberchk(function(F, Ps, T, Body), Defs),
    pgi_tick,
    pgi_bind(Ps, Args, Env),
    pgi_stmts(Body, Defs, T, Env, R),
    (   R = returned(V0) -> pgi_as(T, V0, V) ; V = none ).

pgi_bind([], [], []).
pgi_bind([param(P, T)|Ps], [A|As], [P=V|Env]) :-
    pgi_as(T, A, V),
    pgi_bind(Ps, As, Env).

%% A value made the type it goes to: an int to a float.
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
pgi_eval(var(V), _, Env, X) :- memberchk(V=X, Env).
pgi_eval(call(G, As), Defs, Env, X) :-
    pgi_evals(As, Defs, Env, Xs),
    pgi_call(Defs, G, Xs, X).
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

pgi_evals([], _, _, []).
pgi_evals([A|As], Defs, Env, [X|Xs]) :-
    pgi_eval(A, Defs, Env, X),
    pgi_evals(As, Defs, Env, Xs).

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
pgi_binary(concat, A, B, X) :- string_concat(A, B, X), pgi_made(X).
pgi_binary(code_at, S, I, X) :-
    string_length(S, N),
    (   I >= 0, I < N
    ->  P is I + 1, string_code(P, S, X)
    ;   throw(program_error(index_error))
    ).

pgi_nonzero(B) :-
    (   B =:= 0 -> throw(program_error(zero_division)) ; true ).

pgi_compare(=:=, A, B) :- ( atom(A) ; string(A) ), !, A == B.
pgi_compare(Op, A, B) :-
    string(A), !,
    compare(O, A, B),
    pgi_order(Op, O).
pgi_compare(Op, A, B) :-
    pgi_pair(A, B, A1, B1),
    G =.. [Op, A1, B1],
    call(G).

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
pgi_unary(len, S, N) :- string_length(S, N).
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

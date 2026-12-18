%% coding/compiler/cicili.pl -- the IR written as Cicili over Cocolog's
%% module SDK, by rules, no model (2.33.0; REPOSITORY-PLAN.md, stage 5's
%% general path, step 5f).
%%
%%     program_cicili(+Program, +Options, -Text)
%%
%% Program is a program of coding/ir/program.pl, systems code among it:
%% terms, predicates, ISO errors, records and tables. Text is Cicili for a
%% loadable module of Cocolog's (modules/M/M.cicili), over the SDK every
%% module is written against (lib/sdk.cicili): its records as structs with
%% an init function, its functions each `(static)', callees before their
%% callers (Cicili wants a definition before its first use).
%%
%% Options:
%%     prefix(P)      put before every name the program defines (a
%%                    module's names share one C file), '' by default
%%     sdk(Names)     the coco_m_* functions the target's SDK declares; a
%%                    raiser not among them is refused as
%%                    missing_raiser(Formal) (without the option every
%%                    raiser of the map is taken as there)
%%     sdk_decls(Ds)  (since 2.36.0) Name-N for each function the target's
%%                    SDK declares, N its parameters: a raiser is called
%%                    as declared (db360be's coco_m_uninstantiation_error
%%                    takes the predicate, its arity and a message)
%%     entry(C, F)    (since 2.36.0) a function C of the module's
%%                    predicate table, `(func C ((coco_engine * e) (size_t
%%                    g)) (out int))', which calls the predicate F with the
%%                    goal's arguments, written last and not static; one
%%                    for each predicate of the table the program serves
%%                    (since 2.42.0, predicates that share a state)
%%
%% (2.36.0) A fresh variable and a compound made (t_var, t_compound) are
%% read from a skeleton's text, `'name'(_, ...)', by coco_m_read_term,
%% the SDK's one way to make a term with variables, and each argument
%% unified in. A table's first entries are put by its find at its first
%% use; a string key is the table's own copy (strdup), freed when it goes.
%%
%% THE RULES the live runs of stage 5 taught are properties of this
%% writer, not checks of a model's text: a local is declared once, at the
%% function's head, with `. VALUE' (a call's value set after); an address
%% is (aof x) and a null pointer nil; no C in (code "..."); each name
%% defined once; a function after what it calls.
%%
%% HOW A FUNCTION ANSWERS. A predicate answers 1 (succeeded), 0 (failed)
%% or the SDK's answer of a raise (2), as every module predicate of
%% Cocolog's does. A function that can raise -- a throw in it, an int
%% add or sub (int_overflow, raised as evaluation_error(int_overflow)), a
%% call of one that can -- answers 1 or the raise's answer, its value
%% through a last parameter `out'. Any other function returns its value.
%% A call passes a raise on; a predicate's call that failed, and a
%% unification that failed, give back their bindings (coco_m_mark,
%% coco_m_undo), as the IR's meaning says.
%%
%% THE SDK MAP: each construct on terms is the SDK's call, or a helper of
%% the writer's own over the SDK (the list's cell and its end), where the
%% SDK reads otherwise than Prolog does: coco_m_is_atom is true of [], so
%% an atom is that and no []. Refused as unsupported(What): a construct
%% this writer does not write yet (t_string, term_eq, lists of values,
%% string operations other than eq and ne, floats, mul, quot, rem, neg,
%% abs), never written wrong.

:- use_module(library(reasoning/coding/ir/program)).

:- set_prolog_flag(double_quotes, string).

program_cicili(Program, Options, Text) :-
    program_check(Program, Errors),
    (   Errors == [] -> true ; throw(error(invalid_program(Errors), program_cicili/3)) ),
    (   memberchk(prefix(P), Options) -> true ; P = '' ),
    Program = program(_, Defs),
    nb_setval('$cw_opts', Options),
    once(cw_throwing(Defs, Throwing)),
    cw_order(Defs, Order),
    findall(T, ( member(record(R, Fs), Defs), cw_record(P, R, Fs, T) ), RTs),
    findall(T, ( pg_table(Defs, Tb, KT, VT, Init), cw_table(P, Tb, KT, VT, Init, T) ), TTs),
    nb_setval('$cw_helpers', []),
    findall(T, ( member(F, Order), memberchk(function(F, Ps, Ty, B), Defs),
                 cw_function(P, Program, Throwing, function(F, Ps, Ty, B), T) ), FTs),
    nb_getval('$cw_helpers', Hs0), sort(Hs0, Hs),
    findall(T, ( member(H, Hs), cw_helper(P, H, T) ), HTs),
    findall(T, ( member(entry(CE, FE), Options), cw_entry(P, Defs, CE, FE, T) ), ETs),
    append([[';;; written by the reasoning from a program of the IR (coding/compiler/cicili.pl),\n;;; over Cocolog\'s module SDK; do not edit by hand: write the program again\n'],
            RTs, TTs, HTs, FTs, ETs], Parts),
    atomic_list_concat(Parts, '\n', Text).

cw_unsupported(What) :-
    throw(error(unsupported(What), program_cicili/3)).

%% ---- which functions can raise, and in what order to write them ----------------

cw_throwing(Defs, Throwing) :-
    findall(F, ( member(function(F, _, _, B), Defs), cw_raises_here(B) ), T0),
    cw_throwing_fix(Defs, T0, Throwing).

cw_throwing_fix(Defs, T0, T) :-
    findall(F, ( member(function(F, _, _, B), Defs), \+ memberchk(F, T0),
                 cw_calls(B, Gs), member(G, Gs), memberchk(G, T0) ), New0),
    sort(New0, New),
    (   New == [] -> T = T0 ; append(T0, New, T1), cw_throwing_fix(Defs, T1, T) ).

%% a raise in the body itself: a throw, an add or a sub, a host predicate,
%% and (2.68.0, 2.69.0) a term read of a term not of its kind
cw_raises_here(B) :-
    cw_sub(B, X),
    (   X = throw(_) ; X = throw(_, _) ; X = binary(add, _, _) ; X = binary(sub, _, _) ; X = raise(_) ; X = host(_, _)
    ;   X = int_value(_) ; X = atom_text(_)
    ;   X = functor_name(_) ; X = functor_arity(_) ; X = arg(_, _) ; X = head(_) ; X = tail(_)
    ;   X = atom_char(_) ), !.

cw_sub(X, X).
cw_sub(X, Y) :- compound(X), X =.. [_|As], member(A, As), cw_sub(A, Y).

cw_calls(B, Gs) :-
    findall(G, ( cw_sub(B, call(G, _)), atom(G) ), Gs0),
    sort(Gs0, Gs).

%% callees first; a cycle of calls is refused (no declarations written yet)
cw_order(Defs, Order) :-
    findall(F-Gs, ( member(function(F, _, _, B), Defs), cw_calls(B, Gs) ), Graph),
    once(cw_topo(Graph, [], Order)).

cw_topo([], Done, Order) :- reverse(Done, Order).
cw_topo(Graph, Done, Order) :-
    (   select(F-Gs, Graph, Rest),
        forall(member(G, Gs), ( memberchk(G, Done) ; G == F ; \+ memberchk(G-_, Graph) ))
    ->  ( memberchk(F, Gs) -> cw_unsupported(recursion(F)) ; true ),
        cw_topo(Rest, [F|Done], Order)
    ;   findall(F, member(F-_, Graph), Fs), cw_unsupported(recursion(Fs))
    ).

%% ---- names -------------------------------------------------------------------------

%% a variable's or a parameter's name in C: its own, unless Cicili or C
%% has it
cw_var(V, C) :-
    (   cw_reserved(V) -> atom_concat(V, '_v', C) ; C = V ).

cw_reserved(V) :-
    memberchk(V, [e, out, nil, if, set, let, letn, func, block, progn, while, for, do, return,
                  cond, and, or, not, struct, union, enum, member, var, cast, aof, cof, nth,
                  case, switch, default, break, continue, decl, static, inline, weak, cold,
                  sizeof, typeof, code, include, import, defer, auto, alloc, out, int, char,
                  long, short, double, float, void, const, unsigned, signed, typedef, goto,
                  register, extern, volatile, restrict, bool, true, false, u32, i64, size_t,
                  main, errno, strcmp, memset]).

cw_name(P, F, N) :- atom_concat(P, F, N).

%% ---- types -------------------------------------------------------------------------

cw_ctype(_, int, i64).
cw_ctype(_, bool, int).
cw_ctype(_, string, 'const char *').
cw_ctype(_, term, size_t).
cw_ctype(P, rec(R), T) :- cw_name(P, R, T).
cw_ctype(_, float, _) :- cw_unsupported(float).
cw_ctype(_, list(_), _) :- cw_unsupported(list).

cw_zero(int, '0').
cw_zero(bool, '0').
cw_zero(string, nil).
cw_zero(term, '0').

%% ---- records -------------------------------------------------------------------------

cw_record(P, R, Fs, Text) :-
    cw_name(P, R, N),
    findall(L, ( member(field(F, T, _), Fs), cw_ctype(P, T, CT),
                 format(atom(L), '    (member ~w ~w)', [CT, F]) ), Ls),
    atomic_list_concat(Ls, '\n', LT),
    findall(L, ( member(field(F, _, D), Fs), cw_default_text(D, DT), DT \== '0', DT \== nil,
                 format(atom(L), '\n        (set (-> r ~w) ~w)', [F, DT]) ), Ds),
    atomic_list_concat(Ds, DTs),
    format(atom(Text), '  (struct ~w\n~w)\n\n  (static)\n  (func ~w_init ((~w * r))\n        (memset r 0 (sizeof ~w))~w)\n', [N, LT, N, N, N, DTs]).

cw_default_text(none, '0').
cw_default_text(int(N), T) :- cw_int_text(N, T).
cw_default_text(bool(true), '1').
cw_default_text(bool(false), '0').
cw_default_text(string(S), T) :- cw_string_text(S, T).

cw_int_text(N, T) :-
    (   N =:= -9223372036854775808 -> T = '(- -9223372036854775807 1)' ; format(atom(T), '~d', [N]) ).

%% the text of a compound's skeleton, its name quoted and an anonymous
%% variable an argument: `'name'(_,_)'; a name a quote or a backslash would
%% need escaping in is refused
cw_skeleton(S, As, T) :-
    (   ( sub_string(S, _, _, _, "'") ; sub_string(S, _, _, _, "\\") ; sub_string(S, _, _, _, "\"") ; sub_string(S, _, _, _, "\n") )
    ->  cw_unsupported(name_escape(S))
    ;   length(As, N), length(Us, N), maplist(=('_'), Us), atomic_list_concat(Us, ',', UT),
        format(atom(T), '"\'~w\'(~w)"', [S, UT])
    ).

cw_string_text(S, T) :-
    (   sub_string(S, _, _, _, "\\") ; sub_string(S, _, _, _, "\"") ; sub_string(S, _, _, _, "\n") )
    ->  cw_unsupported(string_escape(S))
    ;   format(atom(T), '"~w"', [S]).

%% ---- tables: the module's state, a room of 256 beyond its first entries ----------
%% (256 through 2.41.0; since 2.42.0 a table swipl's setup fills, such as
%% its 257 characters, keeps room for 256 more)

cw_room(Init, R) :- length(Init, N), R is 256 + N.

cw_table_room(ctx(_, program(_, Defs), _, _, _, _), Tb, R) :-
    once(pg_table(Defs, Tb, _, _, Init)), cw_room(Init, R).

cw_table(P, Tb, KT, VT, Init, Text) :-
    cw_name(P, Tb, N),
    cw_ctype(P, KT, CK0), cw_ctype(P, VT, CV),
    (   KT == string -> CK = 'char *', Same = '(== 0 (strcmp (nth i ~w_k) k))' ; CK = CK0, Same = '(== (nth i ~w_k) k)' ),
    format(atom(SameT), Same, [N]),
    length(Init, NI), cw_room(Init, Room),
    findall(L, ( nth0(I, Init, K-V), cw_init_entry(N, KT, VT, I, K, V, L) ), Ls),
    (   Init == []
    ->  Ready = '', InitT = ''
    ;   format(atom(Ready), '  (static) (var int ~w_ready . 0)~n', [N]),
        atomic_list_concat(Ls, ' ', LT),
        format(atom(InitT), '        (if (not ~w_ready) (block (set ~w_ready 1) ~w (set ~w_n ~w)))~n', [N, N, LT, N, NI])
    ),
    format(atom(Text),
'  (static) (var ~w ~w_k [~w])
  (static) (var ~w ~w_v [~w])
  (static) (var int ~w_n . 0)
~w
  (static)
  (func ~w_find ((~w k)) (out int)
~w        (for ((int i . 0)) (< i ~w_n) ((++ i))
          (if ~w (return i)))
        (return -1))
', [CK, N, Room, CV, N, Room, N, Ready, N, CK0, InitT, N, SameT]).

%% a first entry, put at the table's first use: a string key its copy
cw_init_entry(N, KT, VT, I, K, V, L) :-
    cw_literal(KT, K, CK), cw_literal(VT, V, CV),
    (   KT == string
    ->  format(atom(L), '(set (nth ~w ~w_k) (strdup ~w)) (set (nth ~w ~w_v) ~w)', [I, N, CK, I, N, CV])
    ;   format(atom(L), '(set (nth ~w ~w_k) ~w) (set (nth ~w ~w_v) ~w)', [I, N, CK, I, N, CV])
    ).

cw_literal(int, X, X).
cw_literal(bool, true, 1).
cw_literal(bool, false, 0).
cw_literal(string, S, C) :- cw_string_text(S, C).

%% the module's predicate: the goal's arguments, the predicate called
cw_entry(P, Defs, CE, FE, Text) :-
    memberchk(function(FE, Ps, pred, _), Defs),
    cw_name(P, FE, N),
    findall(A, ( nth0(I, Ps, _), format(atom(A), '(coco_m_arg e g ~w)', [I]) ), As),
    atomic_list_concat([N, e|As], ' ', CallT),
    format(atom(Text), '  ;;; the module''s predicate: its goal''s arguments to ~w\n  (func ~w ((coco_engine * e) (size_t g)) (out int)\n        (return (~w)))\n', [N, CE, CallT]).

%% ---- helpers over the SDK, written once where a function uses them ----------------

cw_need(H) :-
    nb_getval('$cw_helpers', Hs),
    ( memberchk(H, Hs) -> true ; nb_setval('$cw_helpers', [H|Hs]) ).

cw_helper(P, is_cons, T) :-
    format(atom(T),
'  ;;; a list cell: cocolog''s list is ''.''/2
  (static)
  (func ~w_is_cons ((coco_engine * e) (size_t t)) (out int)
        (let ((u32 ar . 0) (const char * nm . #''(coco_m_functor e t (aof ar))))
          (return (and (!= nm nil) (== ar 2) (== 0 (strcmp nm "."))))))
', [P]).
cw_helper(P, is_nil, T) :-
    format(atom(T),
'  ;;; the list''s end: [], which coco_m_is_atom takes for an atom
  (static)
  (func ~w_is_nil ((coco_engine * e) (size_t t)) (out int)
        (let ((size_t n . 1))
          (return (and (coco_m_list_length e t (aof n)) (== n 0)))))
', [P]).

%% (2.42.0) a character as swipl's C makes and reads one: the atom of a
%% code (codeToAtom), and the code of an atom of one character, -1 of any
%% other (charCode)
cw_helper(P, t_char, T) :-
    format(atom(T),
'  ;;; the atom of the one character whose code is c
  (static)
  (func ~w_t_char ((coco_engine * e) (i64 c)) (out size_t)
        (let ((char u [8]) (int n . 0))
          (set n (coco_m_utf8_enc u c))
          (set (nth n u) 0)
          (return (coco_m_new_atom e u))))
', [P]).
%% (2.53.0) the code of a string of one character, -1 of any other term
%% (PL_get_text's CVT_STRING): no variable, no atom or compound, no
%% integer, and text coco_m_text reads whole into eight bytes (it reads
%% no float)
cw_helper(P, string_char, T) :-
    format(atom(T),
'  ;;; the code of a string of one character; -1 of any other term
  (static)
  (func ~w_string_char ((coco_engine * e) (size_t t)) (out i64)
        (let ((char b [8]) (size_t n . 0) (size_t i . 0) (i64 c . -1))
          (if (coco_m_is_var e t) (return -1))
          (if (!= (coco_m_functor e t nil) nil) (return -1))
          (if (coco_m_int e t (aof c)) (return -1))
          (if (not (coco_m_text e t b 8)) (return -1))
          (set n (strlen b))
          (if (== n 0) (return -1))
          (set c (coco_m_utf8_get b n (aof i)))
          (if (!= i n) (return -1))
          (return c)))
', [P]).
cw_helper(P, atom_char, T) :-
    format(atom(T),
'  ;;; the code of an atom of one character; -1 of any other
  (static)
  (func ~w_atom_char ((coco_engine * e) (size_t t)) (out i64)
        (let ((const char * s . #''(coco_m_atom e t)) (size_t n . 0) (size_t i . 0) (i64 c . -1))
          (if (== s nil) (return -1))
          (set n (strlen s))
          (if (== n 0) (return -1))
          (set c (coco_m_utf8_get s n (aof i)))
          (if (!= i n) (return -1))
          (return c)))
', [P]).

%% ---- one function ------------------------------------------------------------------

cw_function(P, Program, Throwing, function(F, Ps, Ty, Body), Text) :-
    cw_name(P, F, N),
    ( memberchk(F, Throwing) -> Raises = yes ; Raises = no ),
    cw_mode(Ty, Raises, Mode),
    findall(PT, ( member(param(V, T), Ps), cw_var(V, CV), cw_ctype(P, T, CT0),
                  ( T = rec(_) -> cw_ptr(CT0, CT) ; CT = CT0 ),
                  format(atom(PT), '(~w ~w)', [CT, CV]) ), PTs0),
    (   Mode = answer_value(VT) -> cw_ctype(P, VT, OT), cw_ptr(OT, OPT), format(atom(OutP), '(~w out)', [OPT]), append(PTs0, [OutP], PTs1)
    ;   PTs1 = PTs0
    ),
    atomic_list_concat(['(coco_engine * e)'|PTs1], ' ', PTT),
    cw_out(P, Mode, OutT),
    findall(V-T, member(param(V, T), Ps), Env0),
    cw_locals(Program, Env0, Body, Locals),
    Ctx = ctx(P, Program, Throwing, Mode, Locals, Ps),
    nb_setval('$cw_temps', []), nb_setval('$cw_tmp', 0),
    cw_stmts(Body, Ctx, 10, BodyT),
    nb_getval('$cw_temps', Temps0), reverse(Temps0, Temps),
    findall(B, ( member(V-T, Locals), \+ memberchk(param(V, _), Ps), cw_binding(P, V, T, B) ), Bs0),
    findall(B, ( member(V-CT, Temps), cw_temp_binding(V, CT, B) ), Bs1),
    append(Bs0, Bs1, Bs),
    (   Bs == []
    ->  nb_setval('$cw_temps', []), nb_setval('$cw_tmp', 0),
        cw_stmts(Body, Ctx, 8, BodyT8),
        format(atom(Text), '  (static)\n  (func ~w (~w)~w\n~w)\n', [N, PTT, OutT, BodyT8])
    ;   atomic_list_concat(Bs, ' ', BT),
        format(atom(Text), '  (static)\n  (func ~w (~w)~w\n        (let (~w)\n~w))\n', [N, PTT, OutT, BT, BodyT])
    ).

%% a pointer to a C type: one more star, as one token (`const char **')
cw_ptr(T, P) :-
    (   sub_atom(T, _, 1, 0, '*') -> atom_concat(T, '*', P) ; atom_concat(T, ' *', P) ).

%% pred; answer_value(T): a value through `out', 1 or a raise's answer;
%% answer_none: 1 or a raise's answer; value(T); none
cw_mode(pred, _, pred).
cw_mode(none, yes, answer_none) :- !.
cw_mode(none, no, none) :- !.
cw_mode(T, yes, answer_value(T)) :- !.
cw_mode(T, no, value(T)).

cw_out(_, pred, ' (out int)').
cw_out(_, answer_value(_), ' (out int)').
cw_out(_, answer_none, ' (out int)').
cw_out(P, value(T), O) :- cw_ctype(P, T, CT), format(atom(O), ' (out ~w)', [CT]).
cw_out(_, none, '').

cw_binding(P, V, rec(R), B) :- !,
    cw_var(V, CV), cw_name(P, R, N), format(atom(B), '(~w ~w)', [N, CV]).
cw_binding(P, V, T, B) :-
    cw_var(V, CV), cw_ctype(P, T, CT), cw_zero(T, Z),
    format(atom(B), '(~w ~w . ~w)', [CT, CV, Z]).

cw_temp_binding(V, CT, B) :-
    ( memberchk(CT, ['const char *']) -> Z = nil ; Z = '0' ),
    format(atom(B), '(~w ~w . ~w)', [CT, V, Z]).

%% every variable the body assigns, with its type, the parameters first
cw_locals(Program, Env0, Body, Locals) :-
    cw_locals_stmts(Body, Program, Env0, Env),
    Locals = Env.

cw_locals_stmts([], _, Env, Env).
cw_locals_stmts([S|Ss], Pr, Env0, Env) :-
    cw_locals_stmt(S, Pr, Env0, Env1),
    cw_locals_stmts(Ss, Pr, Env1, Env).

cw_locals_stmt(assign(V, E), Pr, Env0, Env) :- !,
    (   memberchk(V-_, Env0) -> Env = Env0
    ;   E = new_record(R) -> append(Env0, [V-rec(R)], Env)
    ;   program_expr_type(Pr, Env0, E, T), append(Env0, [V-T], Env)
    ).
cw_locals_stmt(if(_, Th, El), Pr, Env0, Env) :- !,
    cw_locals_stmts(Th, Pr, Env0, Env1),
    cw_locals_stmts(El, Pr, Env1, Env).
cw_locals_stmt(while(_, B), Pr, Env0, Env) :- !,
    cw_locals_stmts(B, Pr, Env0, Env).
cw_locals_stmt(_, _, Env, Env).

%% a temporary of the writer's own: t__N (no name of the IR has `__')
cw_temp(CT, V) :-
    nb_getval('$cw_tmp', I), I1 is I + 1, nb_setval('$cw_tmp', I1),
    format(atom(V), 't__~w', [I1]),
    nb_getval('$cw_temps', Ts), nb_setval('$cw_temps', [V-CT|Ts]).

%% ---- statements --------------------------------------------------------------------

cw_stmts(Ss, Ctx, Ind, Text) :-
    findall(T, ( member(S, Ss), cw_stmt(S, Ctx, Ind, T) ), Ts),
    atomic_list_concat(Ts, '\n', Text).

cw_ind(Ind, Pad) :- length(L, Ind), maplist(=(' '), L), atomic_list_concat(L, Pad).

%% statements: Pre lines, then the statement itself
cw_lines(Pre, Ind, Line, Text) :-
    cw_ind(Ind, Pad),
    findall(L, ( member(X, Pre), atom_concat(Pad, X, L) ), Ls),
    atom_concat(Pad, Line, L1),
    append(Ls, [L1], All),
    atomic_list_concat(All, '\n', Text).

cw_stmt(assign(V, new_record(R)), ctx(P, _, _, _, _, _), Ind, T) :- !,
    cw_var(V, CV), cw_name(P, R, N),
    format(atom(L), '(~w_init (aof ~w))', [N, CV]),
    cw_lines([], Ind, L, T).
cw_stmt(assign(V, E), Ctx, Ind, T) :- !,
    cw_expr(E, Ctx, Pre, C), cw_var(V, CV),
    format(atom(L), '(set ~w ~w)', [CV, C]),
    cw_lines(Pre, Ind, L, T).
cw_stmt(set_field(var(R), F, E), Ctx, Ind, T) :- !,
    cw_expr(E, Ctx, Pre, C), cw_field_ref(R, F, Ctx, FR),
    format(atom(L), '(set ~w ~w)', [FR, C]),
    cw_lines(Pre, Ind, L, T).
cw_stmt(reset(var(R)), Ctx, Ind, T) :- !,
    Ctx = ctx(P, _, _, _, Locals, Ps),
    memberchk(R-rec(RN), Locals), cw_name(P, RN, N), cw_var(R, CR),
    (   memberchk(param(R, _), Ps) -> format(atom(L), '(~w_init ~w)', [N, CR])
    ;   format(atom(L), '(~w_init (aof ~w))', [N, CR])
    ),
    cw_lines([], Ind, L, T).
cw_stmt(if(C, Th, El), Ctx, Ind, T) :- !,
    cw_expr(C, Ctx, Pre, CT),
    I2 is Ind + 4, I3 is Ind + 6,
    cw_stmts(Th, Ctx, I3, TT), cw_stmts(El, Ctx, I3, ET),
    cw_ind(I2, Pad2),
    (   El == []
    ->  format(atom(L), '(if ~w\n~w(block\n~w))', [CT, Pad2, TT])
    ;   Th == []
    ->  format(atom(L), '(if (not ~w)\n~w(block\n~w))', [CT, Pad2, ET])
    ;   format(atom(L), '(if ~w\n~w(block\n~w)\n~w(block\n~w))', [CT, Pad2, TT, Pad2, ET])
    ),
    cw_lines(Pre, Ind, L, T).
cw_stmt(while(C, B), Ctx, Ind, T) :- !,
    I2 is Ind + 2,
    cw_expr(C, Ctx, Pre, CT),
    cw_stmts(B, Ctx, I2, BT),
    cw_ind(I2, Pad2),
    (   Pre == []
    ->  format(atom(L), '(while ~w\n~w)', [CT, BT]), cw_lines([], Ind, L, T)
    ;   findall(X, ( member(Y, Pre), atom_concat(Pad2, Y, X) ), PreL),
        atomic_list_concat(PreL, '\n', PreT),
        format(atom(L), '(while 1\n~w\n~w(if (not ~w) break)\n~w)', [PreT, Pad2, CT, BT]),
        cw_lines([], Ind, L, T)
    ).
cw_stmt(return(E), Ctx, Ind, T) :- !,
    cw_expr(E, Ctx, Pre, C),
    Ctx = ctx(_, _, _, Mode, _, _),
    (   Mode = answer_value(_) -> format(atom(L), '(block (set (cof out) ~w) (return 1))', [C])
    ;   format(atom(L), '(return ~w)', [C])
    ),
    cw_lines(Pre, Ind, L, T).
cw_stmt(return, ctx(_, _, _, Mode, _, _), Ind, T) :- !,
    ( Mode == answer_none -> L = '(return 1)' ; L = '(return)' ),
    cw_lines([], Ind, L, T).
cw_stmt(succeed, _, Ind, T) :- !, cw_lines([], Ind, '(return 1)', T).
cw_stmt(fail, _, Ind, T) :- !, cw_lines([], Ind, '(return 0)', T).
cw_stmt(throw(F), Ctx, Ind, T) :- !,
    cw_raiser(F, Ctx, Pre, C),
    format(atom(L), '(return ~w)', [C]),
    cw_lines(Pre, Ind, L, T).
%% (2.36.0) a raise whose context names its predicate, as swipl's
%% PL_error("name", arity, ...) does: by the SDK's raiser that takes the
%% predicate, where the target's SDK declares one so; else the raiser
%% alone, its context the target's own
cw_stmt(throw(F, context(string(P), int(A), M)), Ctx, Ind, T) :- !,
    (   F = t_compound(string("uninstantiation_error"), [X]),
        cw_sdk_params(coco_m_uninstantiation_error, 5)
    ->  cw_sdk_has(coco_m_uninstantiation_error, F),
        cw_expr(X, Ctx, Pre, CX),
        cw_string_text(P, CP),
        ( M = string(MS) -> cw_string_text(MS, CM) ; CM = nil ),
        format(atom(L), '(return (coco_m_uninstantiation_error e ~w ~w ~w ~w))', [CX, CP, A, CM])
    ;   cw_raiser(F, Ctx, Pre, C),
        format(atom(L), '(return ~w)', [C])
    ),
    cw_lines(Pre, Ind, L, T).
cw_stmt(raise(K), _, Ind, T) :- !,
    format(atom(L), '(return (coco_m_error e "~w" "the program raised it"))', [K]),
    cw_lines([], Ind, L, T).
cw_stmt(do(call(G, As)), Ctx, Ind, T) :- !,
    cw_call(G, As, Ctx, Pre, C),
    Ctx = ctx(_, program(_, Defs), Throwing, _, _, _),
    memberchk(function(G, _, Ty, _), Defs),
    ( memberchk(G, Throwing) -> R = yes ; R = no ),
    cw_mode(Ty, R, M),
    (   memberchk(M, [value(_), none]), M \= pred
    ->  cw_lines(Pre, Ind, C, T)
    ;   cw_lines_only(Pre, Ind, T)
    ).
cw_stmt(do(host(H, As)), Ctx, Ind, T) :- !,
    cw_host(H, As, Ctx, Pre, C),
    Ctx = ctx(_, program(_, Defs), _, _, _, _),
    memberchk(host(H, _, Ty), Defs),
    (   Ty == pred -> cw_lines_only(Pre, Ind, T) ; cw_lines(Pre, Ind, C, T) ).
cw_stmt(table_put(Tb, K, V), Ctx, Ind, T) :- !,
    cw_expr(K, Ctx, P1, CK), cw_expr(V, Ctx, P2, CV),
    append(P1, P2, Pre),
    Ctx = ctx(P, _, _, _, _, _), cw_name(P, Tb, N),
    cw_temp(int, I), cw_table_room(Ctx, Tb, Room),
    (   cw_table_key(Ctx, Tb, string)
    ->  format(atom(L), '(block (set ~w (~w_find ~w)) (if (< ~w 0) (block (if (>= ~w_n ~w) (return (coco_m_resource_error e "table"))) (set (nth ~w_n ~w_k) (strdup ~w)) (if (== (nth ~w_n ~w_k) nil) (return (coco_m_resource_error e "memory"))) (set ~w ~w_n) (set ~w_n (+ ~w_n 1)))) (set (nth ~w ~w_v) ~w))',
               [I, N, CK, I, N, Room, N, N, CK, N, N, I, N, N, N, I, N, CV])
    ;   format(atom(L), '(block (set ~w (~w_find ~w)) (if (< ~w 0) (block (if (>= ~w_n ~w) (return (coco_m_resource_error e "table"))) (set ~w ~w_n) (set ~w_n (+ ~w_n 1)))) (set (nth ~w ~w_k) ~w) (set (nth ~w ~w_v) ~w))',
               [I, N, CK, I, N, Room, I, N, N, N, I, N, CK, I, N, CV])
    ),
    cw_lines(Pre, Ind, L, T).
cw_stmt(table_remove(Tb, K), Ctx, Ind, T) :- !,
    cw_expr(K, Ctx, Pre, CK),
    Ctx = ctx(P, _, _, _, _, _), cw_name(P, Tb, N),
    cw_temp(int, I),
    (   cw_table_key(Ctx, Tb, string) -> format(atom(Fr), '(free (nth ~w ~w_k)) ', [I, N]) ; Fr = '' ),
    format(atom(L), '(block (set ~w (~w_find ~w)) (if (>= ~w 0) (block ~w(set ~w_n (- ~w_n 1)) (set (nth ~w ~w_k) (nth ~w_n ~w_k)) (set (nth ~w ~w_v) (nth ~w_n ~w_v)))))',
           [I, N, CK, I, Fr, N, N, I, N, N, N, I, N, N, N]),
    cw_lines(Pre, Ind, L, T).
cw_stmt(S, _, _, _) :- cw_unsupported(S).

%% the key type of a table of the program
cw_table_key(ctx(_, program(_, Defs), _, _, _, _), Tb, KT) :- once(pg_table(Defs, Tb, KT, _, _)).

cw_lines_only(Pre, Ind, T) :-
    cw_ind(Ind, Pad),
    findall(L, ( member(X, Pre), atom_concat(Pad, X, L) ), Ls),
    atomic_list_concat(Ls, '\n', T).

%% a record's field: (-> r f) of a parameter, ($ r f) of a local
cw_field_ref(R, F, ctx(_, _, _, _, _, Ps), FR) :-
    cw_var(R, CR),
    (   memberchk(param(R, _), Ps) -> format(atom(FR), '(-> ~w ~w)', [CR, F])
    ;   format(atom(FR), '($ ~w ~w)', [CR, F])
    ).

%% ---- the raisers: an ISO formal to the SDK's call ------------------------------------

cw_raiser(F, Ctx, Pre, C) :-
    (   cw_raiser_(F, Ctx, Pre, C, Fn) -> cw_sdk_has(Fn, F)
    ;   cw_unsupported(throw(F))
    ).

cw_raiser_(t_atom(string(S)), _, [], '(coco_m_instantiation_error e)', coco_m_instantiation_error) :-
    S == "instantiation_error".
cw_raiser_(t_compound(string(K), [t_atom(string(A)), X]), Ctx, Pre, C, Fn) :-
    memberchk(K-Fn, ["type_error"-coco_m_type_error, "domain_error"-coco_m_domain_error,
                     "existence_error"-coco_m_existence_error]), !,
    cw_expr(X, Ctx, Pre, CX),
    format(atom(C), '(~w e "~w" ~w)', [Fn, A, CX]).
cw_raiser_(t_compound(string("permission_error"), [t_atom(string(A)), t_atom(string(T)), X]), Ctx, Pre, C, coco_m_permission_error) :- !,
    cw_expr(X, Ctx, Pre, CX),
    format(atom(C), '(coco_m_permission_error e "~w" "~w" ~w)', [A, T, CX]).
cw_raiser_(t_compound(string(K), [t_atom(string(A))]), _, [], C, Fn) :-
    memberchk(K-Fn, ["resource_error"-coco_m_resource_error, "evaluation_error"-coco_m_evaluation_error]), !,
    format(atom(C), '(~w e "~w")', [Fn, A]).
cw_raiser_(t_compound(string("uninstantiation_error"), [X]), Ctx, Pre, C, coco_m_uninstantiation_error) :- !,
    cw_expr(X, Ctx, Pre, CX),
    (   cw_sdk_params(coco_m_uninstantiation_error, 5)
    ->  format(atom(C), '(coco_m_uninstantiation_error e ~w nil 0 nil)', [CX])
    ;   format(atom(C), '(coco_m_uninstantiation_error e ~w)', [CX])
    ).
cw_raiser_(t_compound(string(K), [t_atom(string(A)), X]), Ctx, Pre, C, coco_m_error_msg) :- !,
    cw_expr(X, Ctx, Pre, CX),
    format(atom(C), '(coco_m_error_msg e "~w" "~w" nil ~w nil)', [K, A, CX]).
cw_raiser_(t_compound(string(K), [t_atom(string(A))]), _, [], C, coco_m_error_msg) :-
    format(atom(C), '(coco_m_error_msg e "~w" "~w" nil (cast size_t -1) nil)', [K, A]).

%% the parameters a function of the target's SDK takes, the engine among
%% them, as sdk_decls([Name-N]) says (2.36.0)
cw_sdk_params(Fn, N) :-
    nb_getval('$cw_opts', Os), memberchk(sdk_decls(Ds), Os), memberchk(Fn-N, Ds).

cw_sdk_has(Fn, F) :-
    nb_getval('$cw_opts', Os),
    (   memberchk(sdk(Names), Os), \+ memberchk(Fn, Names)
    ->  throw(error(missing_raiser(F), program_cicili/3))
    ;   true
    ).

%% ---- expressions: cw_expr(+E, +Ctx, -Pre, -C), Pre the lines to run first ------------

cw_expr(int(N), _, [], C) :- !, cw_int_text(N, C).
cw_expr(bool(true), _, [], '1') :- !.
cw_expr(bool(false), _, [], '0') :- !.
cw_expr(string(S), _, [], C) :- !, cw_string_text(S, C).
cw_expr(var(V), _, [], C) :- !, cw_var(V, C).
cw_expr(field(var(R), F), Ctx, [], C) :- !, cw_field_ref(R, F, Ctx, C).
cw_expr(binary(Op, A, B), Ctx, Pre, C) :-
    memberchk(Op, [and, or]), !,
    cw_expr(A, Ctx, PA, CA), cw_expr(B, Ctx, PB, CB),
    (   PB == []
    ->  Pre = PA, format(atom(C), '(~w ~w ~w)', [Op, CA, CB])
    ;   cw_temp(int, Tm),
        atomic_list_concat(PB, ' ', PBT),
        (   Op == and
        ->  format(atom(L), '(block (set ~w ~w) (if ~w (block ~w (set ~w ~w))))', [Tm, CA, Tm, PBT, Tm, CB])
        ;   format(atom(L), '(block (set ~w ~w) (if (not ~w) (block ~w (set ~w ~w))))', [Tm, CA, Tm, PBT, Tm, CB])
        ),
        append(PA, [L], Pre), C = Tm
    ).
cw_expr(binary(Op, A, B), Ctx, Pre, C) :-
    memberchk(Op, [eq, ne, lt, le, gt, ge]), !,
    Ctx = ctx(_, Program, _, _, Locals, _),
    program_expr_type(Program, Locals, A, TA),
    cw_expr(A, Ctx, PA, CA), cw_expr(B, Ctx, PB, CB), append(PA, PB, Pre),
    (   TA == string
    ->  ( Op == eq -> format(atom(C), '(== 0 (strcmp ~w ~w))', [CA, CB])
        ; Op == ne -> format(atom(C), '(!= 0 (strcmp ~w ~w))', [CA, CB])
        ; cw_unsupported(string_order(Op)) )
    ;   memberchk(TA, [int, bool])
    ->  cw_cmp_op(Op, COp), format(atom(C), '(~w ~w ~w)', [COp, CA, CB])
    ;   cw_unsupported(compare(TA))
    ).
cw_expr(binary(Op, A, B), Ctx, Pre, C) :-
    memberchk(Op, [add, sub]), !,
    Ctx = ctx(_, Program, _, _, Locals, _),
    program_expr_type(Program, Locals, A, TA), program_expr_type(Program, Locals, B, TB),
    ( TA == int, TB == int -> true ; cw_unsupported(float) ),
    cw_expr(A, Ctx, PA, CA), cw_expr(B, Ctx, PB, CB),
    cw_temp(i64, X), cw_temp(i64, Y), cw_temp(i64, Z),
    (   Op == add
    ->  format(atom(Chk), '(if (or (and (> ~w 0) (> ~w (- 9223372036854775807 ~w))) (and (< ~w 0) (< ~w (- (- -9223372036854775807 1) ~w)))) (return (coco_m_evaluation_error e "int_overflow")))', [Y, X, Y, Y, X, Y]),
        format(atom(Set), '(set ~w (+ ~w ~w))', [Z, X, Y])
    ;   format(atom(Chk), '(if (or (and (< ~w 0) (> ~w (+ 9223372036854775807 ~w))) (and (> ~w 0) (< ~w (+ (- -9223372036854775807 1) ~w)))) (return (coco_m_evaluation_error e "int_overflow")))', [Y, X, Y, Y, X, Y]),
        format(atom(Set), '(set ~w (- ~w ~w))', [Z, X, Y])
    ),
    format(atom(SX), '(set ~w ~w)', [X, CA]), format(atom(SY), '(set ~w ~w)', [Y, CB]),
    append([PA, [SX], PB, [SY, Chk, Set]], Pre), C = Z.
cw_expr(binary(Op, _, _), _, _, _) :- !, cw_unsupported(Op).
cw_expr(unary(not, A), Ctx, Pre, C) :- !,
    cw_expr(A, Ctx, Pre, CA), format(atom(C), '(not ~w)', [CA]).
cw_expr(unary(Op, _), _, _, _) :- !, cw_unsupported(Op).
%% terms
cw_expr(t_is(K, A), Ctx, Pre, C) :- !,
    cw_expr(A, Ctx, PA, CA),
    cw_is(K, CA, Ctx, PK, C),
    append(PA, PK, Pre).
%% (2.68.0) A TERM READ OF A TERM NOT OF ITS KIND RAISES term_kind, as the
%% IR's reference and the Cocolog writer raise it (cocolog_error, its
%% message beginning `term_kind'). Through 2.67.0 this writer read on: an
%% atom's int was 0, and in run L the built module raised existence_error
%% where the reference raised term_kind, so the fault finder found no goal
%% the two answered alike.
cw_expr(atom_text(A), Ctx, Pre, C) :- !,
    cw_expr(A, Ctx, PA, CA), cw_temp('const char *', N), cw_kind_raise(term_kind, R),
    format(atom(L), '(block (set ~w (coco_m_atom e ~w)) (if (== ~w nil) ~w))', [N, CA, N, R]),
    append(PA, [L], Pre), C = N.
cw_expr(int_value(A), Ctx, Pre, C) :- !,
    cw_expr(A, Ctx, PA, CA), cw_temp(i64, N), cw_kind_raise(term_kind, R),
    format(atom(L), '(if (not (coco_m_int e ~w (aof ~w))) ~w)', [CA, N, R]),
    append(PA, [L], Pre), C = N.
%% (2.69.0) functor_name, functor_arity, arg, head, tail and atom_char raise
%% too, each where the reference raises: a functor of no atom or compound
%% that is no list cell, an argument of no such compound or outside 1 ..
%% arity (index_error), a head or a tail of no list cell, a character of
%% no atom. Through 2.68.0 they read on, and a function that reads a term
%% raises: its mode is the raising one (cw_raises_here).
cw_expr(functor_name(A), Ctx, Pre, C) :- !,
    Ctx = ctx(P, _, _, _, _, _),
    cw_expr(A, Ctx, PA, CA), cw_temp(size_t, T), cw_temp('const char *', N),
    cw_need(is_cons), cw_kind_raise(term_kind, R),
    format(atom(L1), '(set ~w ~w)', [T, CA]),
    format(atom(L2), '(set ~w (coco_m_functor e ~w nil))', [N, T]),
    format(atom(L3), '(if (or (== ~w nil) (~w_is_cons e ~w)) ~w)', [N, P, T, R]),
    append(PA, [L1, L2, L3], Pre), C = N.
cw_expr(functor_arity(A), Ctx, Pre, C) :- !,
    Ctx = ctx(P, _, _, _, _, _),
    cw_expr(A, Ctx, PA, CA), cw_temp(size_t, T), cw_temp(u32, U),
    cw_need(is_cons), cw_kind_raise(term_kind, R),
    format(atom(L1), '(set ~w ~w)', [T, CA]),
    format(atom(L2), '(if (or (== (coco_m_functor e ~w (aof ~w)) nil) (~w_is_cons e ~w)) ~w)', [T, U, P, T, R]),
    append(PA, [L1, L2], Pre), format(atom(C), '(cast i64 ~w)', [U]).
cw_expr(arg(I, A), Ctx, Pre, C) :- !,
    Ctx = ctx(P, _, _, _, _, _),
    cw_expr(I, Ctx, PI, CI), cw_expr(A, Ctx, PA, CA),
    cw_temp(i64, K), cw_temp(size_t, T), cw_temp(u32, U),
    cw_need(is_cons), cw_kind_raise(term_kind, R1), cw_kind_raise(index_error, R2),
    format(atom(L1), '(set ~w ~w)', [K, CI]),
    format(atom(L2), '(set ~w ~w)', [T, CA]),
    format(atom(L3), '(if (or (or (== (coco_m_functor e ~w (aof ~w)) nil) (== ~w 0)) (~w_is_cons e ~w)) ~w)', [T, U, U, P, T, R1]),
    format(atom(L4), '(if (or (< ~w 1) (> ~w (cast i64 ~w))) ~w)', [K, K, U, R2]),
    append([PI, [L1], PA, [L2, L3, L4]], Pre),
    format(atom(C), '(coco_m_arg e ~w (cast u32 (- ~w 1)))', [T, K]).
cw_expr(head(A), Ctx, Pre, C) :- !,
    cw_cell_read(A, Ctx, 0, Pre, C).
cw_expr(tail(A), Ctx, Pre, C) :- !,
    cw_cell_read(A, Ctx, 1, Pre, C).
cw_expr(unify(A, B), Ctx, Pre, C) :- !,
    cw_expr(A, Ctx, PA, CA), cw_expr(B, Ctx, PB, CB),
    cw_temp(size_t, M), cw_temp(int, R),
    format(atom(L1), '(set ~w (coco_m_mark e))', [M]),
    format(atom(L2), '(set ~w (coco_m_unify e ~w ~w))', [R, CA, CB]),
    format(atom(L3), '(if (not ~w) (coco_m_undo e ~w))', [R, M]),
    append([PA, PB, [L1, L2, L3]], Pre), C = R.
cw_expr(same_cell(A, B), Ctx, Pre, C) :- !,
    cw_expr(A, Ctx, PA, CA), cw_expr(B, Ctx, PB, CB), append(PA, PB, Pre),
    format(atom(C), '(== ~w ~w)', [CA, CB]).
cw_expr(t_atom(S), Ctx, Pre, C) :- !,
    cw_expr(S, Ctx, Pre, CS), format(atom(C), '(coco_m_new_atom e ~w)', [CS]).
cw_expr(t_int(I), Ctx, Pre, C) :- !,
    cw_expr(I, Ctx, Pre, CI), format(atom(C), '(coco_m_new_int e ~w)', [CI]).
cw_expr(t_char(I), Ctx, Pre, C) :- !,
    Ctx = ctx(P, _, _, _, _, _),
    cw_expr(I, Ctx, Pre, CI), cw_need(t_char), format(atom(C), '(~w_t_char e ~w)', [P, CI]).
cw_expr(atom_char(A), Ctx, Pre, C) :- !,
    Ctx = ctx(P, _, _, _, _, _),
    cw_expr(A, Ctx, PA, CA), cw_temp(size_t, T), cw_need(atom_char), cw_kind_raise(term_kind, R),
    format(atom(L1), '(set ~w ~w)', [T, CA]),
    format(atom(L2), '(if (not (coco_m_is_atom e ~w)) ~w)', [T, R]),
    append(PA, [L1, L2], Pre), format(atom(C), '(~w_atom_char e ~w)', [P, T]).
cw_expr(string_char(A), Ctx, Pre, C) :- !,
    Ctx = ctx(P, _, _, _, _, _),
    cw_expr(A, Ctx, Pre, CA), cw_need(string_char), format(atom(C), '(~w_string_char e ~w)', [P, CA]).
cw_expr(t_nil, _, [], '(coco_m_nil e)') :- !.
cw_expr(t_var, _, [], '(coco_m_read_term e "_")') :- !.
cw_expr(t_compound(string(S), []), Ctx, Pre, C) :- !, cw_expr(t_atom(string(S)), Ctx, Pre, C).
cw_expr(t_compound(string(S), As), Ctx, Pre, C) :- !,
    cw_skeleton(S, As, Sk),
    findall(PA-CA, ( member(A, As), cw_expr(A, Ctx, PA, CA) ), PCs),
    findall(PA, member(PA-_, PCs), PAs), append(PAs, Pre0),
    cw_temp(size_t, C),
    format(atom(L0), '(set ~w (coco_m_read_term e ~w))', [C, Sk]),
    findall(L, ( nth0(I, PCs, _-CA), format(atom(L), '(coco_m_unify e (coco_m_arg e ~w ~w) ~w)', [C, I, CA]) ), Ls),
    append([Pre0, [L0], Ls], Pre).
cw_expr(t_cons(H, R), Ctx, Pre, C) :- !,
    cw_expr(H, Ctx, PH, CH), cw_expr(R, Ctx, PR, CR), append(PH, PR, Pre),
    format(atom(C), '(coco_m_cons e ~w ~w)', [CH, CR]).
cw_expr(call(G, As), Ctx, Pre, C) :- !,
    cw_call(G, As, Ctx, Pre, C).
cw_expr(host(H, As), Ctx, Pre, C) :- !,
    cw_host(H, As, Ctx, Pre, C).
cw_expr(table_has(Tb, K), Ctx, Pre, C) :- !,
    cw_expr(K, Ctx, Pre, CK), Ctx = ctx(P, _, _, _, _, _), cw_name(P, Tb, N),
    format(atom(C), '(>= (~w_find ~w) 0)', [N, CK]).
cw_expr(table_get(Tb, K), Ctx, Pre, C) :- !,
    cw_expr(K, Ctx, PK, CK), Ctx = ctx(P, _, _, _, _, _), cw_name(P, Tb, N),
    cw_temp(int, I),
    format(atom(L), '(block (set ~w (~w_find ~w)) (if (< ~w 0) (return (coco_m_error e "key_error" "a table has no such key"))))', [I, N, CK, I]),
    append(PK, [L], Pre), format(atom(C), '(nth ~w ~w_v)', [I, N]).
cw_expr(E, _, _, _) :- cw_unsupported(E).

%% the head (0) or the tail (1) of a list cell, term_kind of any other term
cw_cell_read(A, Ctx, I, Pre, C) :-
    Ctx = ctx(P, _, _, _, _, _),
    cw_expr(A, Ctx, PA, CA), cw_temp(size_t, T), cw_need(is_cons), cw_kind_raise(term_kind, R),
    format(atom(L1), '(set ~w ~w)', [T, CA]),
    format(atom(L2), '(if (not (~w_is_cons e ~w)) ~w)', [P, T, R]),
    append(PA, [L1, L2], Pre), format(atom(C), '(coco_m_arg e ~w ~w)', [T, I]).

%% the raise of a program error, as the reference throws program_error(K)
cw_kind_raise(term_kind, '(return (coco_m_error e "term_kind" "the program read a term of another kind"))').
cw_kind_raise(index_error, '(return (coco_m_error e "index_error" "the program read an argument past the term"))').

cw_cmp_op(eq, '=='). cw_cmp_op(ne, '!='). cw_cmp_op(lt, '<').
cw_cmp_op(le, '<='). cw_cmp_op(gt, '>'). cw_cmp_op(ge, '>=').

%% a term's kind, as Prolog's tests say it, over the SDK
cw_is(var, A, _, [], C) :- !, format(atom(C), '(coco_m_is_var e ~w)', [A]).
cw_is(nil, A, ctx(P, _, _, _, _, _), [], C) :- !,
    cw_need(is_nil), format(atom(C), '(~w_is_nil e ~w)', [P, A]).
cw_is(cons, A, ctx(P, _, _, _, _, _), [], C) :- !,
    cw_need(is_cons), format(atom(C), '(~w_is_cons e ~w)', [P, A]).
cw_is(atom, A, ctx(P, _, _, _, _, _), [], C) :- !,
    cw_need(is_nil), format(atom(C), '(and (coco_m_is_atom e ~w) (not (~w_is_nil e ~w)))', [A, P, A]).
cw_is(integer, A, _, [], C) :- !,
    cw_temp(i64, N), format(atom(C), '(coco_m_int e ~w (aof ~w))', [A, N]).
cw_is(compound, A, _, [], C) :- !,
    cw_temp(u32, U), format(atom(C), '(and (!= (coco_m_functor e ~w (aof ~w)) nil) (> ~w 0))', [A, U, U]).
cw_is(callable, A, ctx(P, _, _, _, _, _), [], C) :- !,
    cw_need(is_nil), format(atom(C), '(and (!= (coco_m_functor e ~w nil) nil) (not (~w_is_nil e ~w)))', [A, P, A]).
cw_is(K, _, _, _, _) :- cw_unsupported(t_is(K)).

%% a call of a function of the program: its arguments, a record passed by
%% its address; how it answers, by its mode
cw_call(G, As, Ctx, Pre, C) :-
    Ctx = ctx(P, Program, Throwing, _, _, _),
    Program = program(_, Defs),
    memberchk(function(G, Ps, Ty, _), Defs),
    cw_args(As, Ps, Ctx, PA, CAs),
    cw_name(P, G, N),
    atomic_list_concat(['e'|CAs], ' ', AT),
    ( memberchk(G, Throwing) -> R = yes ; R = no ),
    cw_mode(Ty, R, M),
    (   M == pred
    ->  cw_temp(size_t, Mk), cw_temp(int, Rc),
        format(atom(L1), '(set ~w (coco_m_mark e))', [Mk]),
        format(atom(L2), '(set ~w (~w ~w))', [Rc, N, AT]),
        format(atom(L4), '(if (== ~w 0) (coco_m_undo e ~w))', [Rc, Mk]),
        (   R == yes
        ->  format(atom(L3), '(if (and (!= ~w 0) (!= ~w 1)) (return ~w))', [Rc, Rc, Rc]),
            append(PA, [L1, L2, L3, L4], Pre)
        ;   append(PA, [L1, L2, L4], Pre)
        ),
        format(atom(C), '(== ~w 1)', [Rc])
    ;   M = answer_value(VT)
    ->  cw_ctype(P, VT, CT), cw_temp(CT, Out), cw_temp(int, Rc),
        format(atom(L2), '(set ~w (~w ~w (aof ~w)))', [Rc, N, AT, Out]),
        format(atom(L3), '(if (!= ~w 1) (return ~w))', [Rc, Rc]),
        append(PA, [L2, L3], Pre), C = Out
    ;   M == answer_none
    ->  cw_temp(int, Rc),
        format(atom(L2), '(set ~w (~w ~w))', [Rc, N, AT]),
        format(atom(L3), '(if (!= ~w 1) (return ~w))', [Rc, Rc]),
        append(PA, [L2, L3], Pre), C = ''
    ;   Pre = PA, format(atom(C), '(~w ~w)', [N, AT])
    ).

%% a call of a host function, the target's own: its own name, the engine
%% first (hosts([H-plain]) for one that takes none); a host predicate
%% answers as a predicate does, and is taken to raise
cw_host(H, As, Ctx, Pre, C) :-
    Ctx = ctx(_, program(_, Defs), _, _, _, _),
    memberchk(host(H, PTs, Ty), Defs),
    findall(param(x, PT), member(PT, PTs), Ps),
    cw_args(As, Ps, Ctx, PA, CAs),
    nb_getval('$cw_opts', Os),
    (   memberchk(hosts(Hs), Os), memberchk(H-plain, Hs) -> AL = CAs ; AL = ['e'|CAs] ),
    atomic_list_concat(AL, ' ', AT),
    (   Ty == pred
    ->  cw_temp(size_t, Mk), cw_temp(int, Rc),
        format(atom(L1), '(set ~w (coco_m_mark e))', [Mk]),
        format(atom(L2), '(set ~w (~w ~w))', [Rc, H, AT]),
        format(atom(L3), '(if (and (!= ~w 0) (!= ~w 1)) (return ~w))', [Rc, Rc, Rc]),
        format(atom(L4), '(if (== ~w 0) (coco_m_undo e ~w))', [Rc, Mk]),
        append(PA, [L1, L2, L3, L4], Pre), format(atom(C), '(== ~w 1)', [Rc])
    ;   Pre = PA, format(atom(C), '(~w ~w)', [H, AT])
    ).

cw_args([], [], _, [], []).
cw_args([A|As], [param(_, T)|Ps], Ctx, Pre, [C|Cs]) :-
    (   T = rec(_), A = var(V)
    ->  Ctx = ctx(_, _, _, _, _, Ps0), cw_var(V, CV), P1 = [],
        ( memberchk(param(V, _), Ps0) -> C = CV ; format(atom(C), '(aof ~w)', [CV]) )
    ;   cw_expr(A, Ctx, P1, C)
    ),
    cw_args(As, Ps, Ctx, P2, Cs),
    append(P1, P2, Pre).

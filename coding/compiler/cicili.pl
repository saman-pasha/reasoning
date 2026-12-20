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
%%     write_term_text(true) (since 2.91.0) the target has
%%                    coco_m_write_term_text (Cocolog 3.90.0) where sdk(Names)
%%                    does not say so: a program of the builtins, which see
%%                    lib/module.cicili's functions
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
%% this writer does not write yet (term_eq, lists of values, floats, mul,
%% quot, rem, neg, abs, a string literal with a NUL; since 2.91.0
%% written_text and its kin only where the target has no writer of
%% write_term/2's options), never written wrong. (2.87.0) A table of strings is written
%% where strings are views too, and a literal escapes what C would read
%% otherwise.
%%
%% (2.86.0) STRINGS. A program that makes strings or reads them by code
%% point is written with string views (the section `the program's
%% strings' below): concat, slice, code_at, len, char, str, parse, the
%% order of two strings, t_string, t_codes, t_chars, atomic_text, the atom
%% of a string made, a host's string. Through 2.85.0 these were refused,
%% and the system kind wrote such a program as clauses of the builtins'
%% Prolog half (normalize_space/2's). test/repo.pl's cicili_strings
%% builds a program of each and holds it to the reference.

:- use_module(library(reasoning/coding/ir/program)).

:- set_prolog_flag(double_quotes, string).

program_cicili(Program, Options, Text) :-
    program_check(Program, Errors),
    (   Errors == [] -> true ; throw(error(invalid_program(Errors), program_cicili/3)) ),
    (   memberchk(prefix(P), Options) -> true ; P = '' ),
    Program = program(_, Defs),
    nb_setval('$cw_opts', Options),
    cw_string_mode(Defs, SMode), nb_setval('$cw_smode', SMode),
    once(cw_throwing(Defs, Throwing)),
    cw_order(Defs, Order),
    nb_setval('$cw_helpers', []),
    findall(T, ( member(record(R, Fs), Defs), cw_record(P, R, Fs, T) ), RTs),
    findall(T, ( pg_table(Defs, Tb, KT, VT, Init), cw_table(P, Tb, KT, VT, Init, T) ), TTs),
    findall(T, ( member(F, Order), memberchk(function(F, Ps, Ty, B), Defs),
                 cw_function(P, Program, Throwing, function(F, Ps, Ty, B), T) ), FTs),
    findall(T, ( member(entry(CE, FE), Options), cw_entry(P, Defs, CE, FE, T) ), ETs),
    nb_getval('$cw_helpers', Hs0), sort(Hs0, Hs),
    %% (2.86.0) the string helpers first, in their order: a record's
    %% string field and a table's are of their type
    cw_s_helpers(SAll),
    findall(T, ( member(H, SAll), memberchk(H, Hs), cw_helper(P, H, T) ), STs),
    findall(T, ( member(H, Hs), \+ memberchk(H, SAll), cw_helper(P, H, T) ), HTs),
    append([[';;; written by the reasoning from a program of the IR (coding/compiler/cicili.pl),\n;;; over Cocolog\'s module SDK; do not edit by hand: write the program again\n'],
            STs, RTs, TTs, HTs, FTs, ETs], Parts),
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
    ;   X = atom_char(_)
    %% (2.87.0) a table read of a key not there (key_error), a table put
    %% past its room (resource_error): through 2.86.0 a function of a value
    %% that read or put a table answered the raise's 2 as its value
    ;   X = table_get(_, _) ; X = table_put(_, _, _)
    %% (2.86.0) a string made where strings are views: memory refused, an
    %% index outside the string, a code that is none, a number of no form
    ;   cw_views, ( X = binary(concat, _, _) ; X = binary(code_at, _, _) ; X = slice(_, _, _)
                  ; X = unary(char, _) ; X = unary(str, _) ; X = unary(parse, _) ; X = atomic_text(_)
                  ; cw_written_form(X, _)
                  ; X = t_atom(Y), Y \= string(_) ) ), !.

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
cw_ctype(P, string, T) :- !,
    (   cw_views -> cw_need_s(s_core), atom_concat(P, s__str, T) ; T = 'const char *' ).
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
    findall(L, ( member(field(F, FT, D0), Fs), cw_field_default(P, FT, D0, D), cw_default_text(P, D, DT), DT \== '0', DT \== nil,
                 format(atom(L), '\n        (set (-> r ~w) ~w)', [F, DT]) ), Ds),
    atomic_list_concat(Ds, DTs),
    format(atom(Text), '  (struct ~w\n~w)\n\n  (static)\n  (func ~w_init ((~w * r))\n        (memset r 0 (sizeof ~w))~w)\n', [N, LT, N, N, N, DTs]).

%% (2.86.0) a string field with no default is the empty string where
%% strings are views: a view is never of no bytes at nil
cw_field_default(_, string, none, string("")) :- cw_views, !.
cw_field_default(_, _, D, D).

cw_default_text(_, none, '0').
cw_default_text(_, int(N), T) :- cw_int_text(N, T).
cw_default_text(_, bool(true), '1').
cw_default_text(_, bool(false), '0').
cw_default_text(P, string(S), T) :-
    (   cw_views -> cw_s_lit(P, S, T) ; cw_string_text(S, T) ).

cw_int_text(N, T) :-
    (   N =:= -9223372036854775808 -> T = '(- -9223372036854775807 1)' ; format(atom(T), '~d', [N]) ).

%% the text of a compound's skeleton, its name quoted as Prolog quotes an
%% atom and an anonymous variable an argument, in a C literal:
%% `'name'(_,_)' (2.87.0: a quote, a backslash or a control code escaped
%% in the name; refused through 2.86.0)
cw_skeleton(S, As, T) :-
    string_codes(S, Cs),
    maplist(cw_pl_quoted, Cs, Qss), append(Qss, Qs),
    atom_codes(QA, Qs),
    length(As, N), length(Us, N), maplist(=('_'), Us), atomic_list_concat(Us, ',', UT),
    format(string(PT), '\'~w\'(~w)', [QA, UT]),
    cw_string_text(PT, T).

cw_pl_quoted(0'\\, [0'\\, 0'\\]) :- !.
cw_pl_quoted(0'', [0'\\, 0'']) :- !.
cw_pl_quoted(C, Es) :-
    C < 32, !,
    format(atom(H), '~16r', [C]), atom_codes(H, Hs),
    append([[0'\\, 0'x], Hs, [0'\\]], Es).
cw_pl_quoted(C, [C]).

%% a C string literal of a string (2.87.0): a quote, a backslash, a `?'
%% (no trigraph), a control code and DEL as three octal digits, which
%% Cicili passes to C as they are (a literal of Cicili's may not end in a
%% backslash, and none of these does); a code past ASCII as its UTF-8.
%% Through 2.86.0 a string with a backslash, a quote or a newline was
%% refused. A NUL, which ends a C string, is refused.
cw_string_text(S, T) :-
    string_codes(S, Cs),
    (   memberchk(0, Cs) -> cw_unsupported(string_nul(S)) ; true ),
    maplist(cw_c_char, Cs, Ess), append(Ess, Es),
    atom_codes(A, Es),
    format(atom(T), '"~w"', [A]).

cw_c_char(C, [0'\\, D1, D2, D3]) :-
    ( C < 32 ; C =:= 0'" ; C =:= 0'\\ ; C =:= 0'? ; C =:= 127 ), !,
    D1 is 0'0 + C // 64, D2 is 0'0 + (C // 8) mod 8, D3 is 0'0 + C mod 8.
cw_c_char(C, [C]).

%% ---- tables: the module's state, a room of 256 beyond its first entries ----------
%% (256 through 2.41.0; since 2.42.0 a table swipl's setup fills, such as
%% its 257 characters, keeps room for 256 more)

cw_room(Init, R) :- length(Init, N), R is 256 + N.

cw_table_room(ctx(_, program(_, Defs), _, _, _, _), Tb, R) :-
    once(pg_table(Defs, Tb, _, _, Init)), cw_room(Init, R).

cw_table(P, Tb, KT, VT, Init, Text) :-
    cw_name(P, Tb, N),
    cw_ctype(P, KT, CK0), cw_ctype(P, VT, CV),
    %% (2.87.0) where strings are views, a string key or value is a view of
    %% bytes the table keeps (s__own), compared as views
    (   KT == string, cw_views -> CK = CK0, cw_need_s(s_eq), cw_need_s(s_own), atomic_list_concat(['(', P, 's__eq (nth i ~w_k) k)'], Same)
    ;   KT == string -> CK = 'char *', Same = '(== 0 (strcmp (nth i ~w_k) k))'
    ;   CK = CK0, Same = '(== (nth i ~w_k) k)'
    ),
    (   VT == string, cw_views -> cw_need_s(s_own) ; true ),
    format(atom(SameT), Same, [N]),
    length(Init, NI), cw_room(Init, Room),
    findall(L, ( nth0(I, Init, K-V), cw_init_entry(P, N, KT, VT, I, K, V, L) ), Ls),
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
cw_init_entry(P, N, KT, VT, I, K, V, L) :-
    cw_literal(P, KT, K, CK), cw_literal(P, VT, V, CV),
    (   KT == string, \+ cw_views
    ->  format(atom(L), '(set (nth ~w ~w_k) (strdup ~w)) (set (nth ~w ~w_v) ~w)', [I, N, CK, I, N, CV])
    ;   format(atom(L), '(set (nth ~w ~w_k) ~w) (set (nth ~w ~w_v) ~w)', [I, N, CK, I, N, CV])
    ).

%% a first entry's literal; a string where strings are views the
%% table's own copy of it (2.87.0)
cw_literal(_, int, X, X).
cw_literal(_, bool, true, 1).
cw_literal(_, bool, false, 0).
cw_literal(P, string, S, C) :-
    (   cw_views -> cw_s_lit(P, S, CL), format(atom(C), '(~ws__own ~w)', [P, CL]) ; cw_string_text(S, C) ).

%% the module's predicate: the goal's arguments, the predicate called
cw_entry(P, Defs, CE, FE, Text) :-
    memberchk(function(FE, Ps, pred, _), Defs),
    cw_name(P, FE, N),
    findall(A, ( nth0(I, Ps, _), format(atom(A), '(coco_m_arg e g ~w)', [I]) ), As),
    atomic_list_concat([N, e|As], ' ', CallT),
    (   cw_views
    ->  %% (2.86.0) the strings the call made are freed when it answers
        cw_need_s(s_core),
        format(atom(Text), '  ;;; the module''s predicate: its goal''s arguments to ~w; the strings\n  ;;; the call made given back when it answers\n  (func ~w ((coco_engine * e) (size_t g)) (out int)\n        (let ((size_t nb . #''(+ ~ws__nb 0)) (size_t tu . #''(+ ~ws__tu 0)) (int rc . 0))\n          (set rc (~w))\n          (~ws__release nb tu)\n          (return rc)))\n',
               [N, CE, P, P, CallT, P])
    ;   format(atom(Text), '  ;;; the module''s predicate: its goal''s arguments to ~w\n  (func ~w ((coco_engine * e) (size_t g)) (out int)\n        (return (~w)))\n', [N, CE, CallT])
    ).

%% ---- (2.86.0) the program's strings, where it makes them ------------------------
%%
%% A program that makes strings or reads them by code point (concat,
%% slice, code_at, len, char, str, parse, t_string, t_codes, t_chars,
%% atomic_text) is written with STRING VIEWS: a string is its UTF-8 bytes
%% and their number, `(struct P_s__str (member const char * p) (member i64
%% n))', passed by value. The strings a call makes are put in blocks of
%% the module's own, one list a thread, and freed when the module's
%% predicate answers (its entry gives the blocks back to where they stood).
%% A string made at the top of the last block grows there: concat(A, B)
%% where A ends at the top writes B's bytes after A's, and where B is a
%% string the concat's own operand made (char, str, atomic_text) right
%% after A, B moves back over A's end -- so a text built a character at a
%% time costs its length, not its square. A view of A made before stays
%% what it was, as no byte it holds changes. A read by index (code_at,
%% slice) and len go on from where the last one stopped on the same
%% string (one place each, a thread's), so a scan of a string is linear.
%% A program that only names and compares strings (an option's atom, a
%% functor's name) keeps C strings, as through 2.85.0.

%% the helpers in the order they are written, each after what it calls
cw_s_helpers([s_core, s_c, s_eq, s_cmp, s_len, s_off, s_at, s_slice, s_cat, s_char,
              s_digits, s_parse, s_t_string, s_atomic, s_written, s_own, s_dup]).


cw_s_deps(s_c, [s_core]).
cw_s_deps(s_eq, [s_core]).
cw_s_deps(s_cmp, [s_core]).
cw_s_deps(s_len, [s_core]).
cw_s_deps(s_off, [s_core]).
cw_s_deps(s_at, [s_core, s_off]).
cw_s_deps(s_slice, [s_core, s_len, s_off]).
cw_s_deps(s_cat, [s_core]).
cw_s_deps(s_char, [s_core]).
cw_s_deps(s_digits, [s_core]).
cw_s_deps(s_parse, [s_core]).
cw_s_deps(s_t_string, [s_core]).
cw_s_deps(s_atomic, [s_core]).
cw_s_deps(s_written, [s_core]).
cw_s_deps(s_own, [s_core]).
cw_s_deps(s_dup, [s_core]).

%% whether the program is written with string views
cw_string_mode(Defs, Mode) :-
    (   member(function(_, _, _, B), Defs), cw_sub(B, X), cw_view_construct(X) -> Mode = view ; Mode = c ).

cw_view_construct(X) :- compound(X), X = binary(Op, _, _), memberchk(Op, [concat, code_at]).
cw_view_construct(X) :- compound(X), X = slice(_, _, _).
cw_view_construct(X) :- compound(X), X = unary(Op, _), memberchk(Op, [len, char, str, parse]).
cw_view_construct(X) :- compound(X), X = t_string(_).
cw_view_construct(X) :- compound(X), X = t_codes(_, _).
cw_view_construct(X) :- compound(X), X = t_chars(_, _).
cw_view_construct(X) :- compound(X), X = atomic_text(_).
cw_view_construct(X) :- compound(X), cw_written_form(X, _).

%% (2.91.0) the three writes of a term and the write_term/2 options each
%% is (swipl's PL_get_text() under CVT_WRITE, CVT_WRITEQ and
%% CVT_WRITE_CANONICAL, the IR's meaning)
cw_written_form(written_text(_), "[numbervars(true)]").
cw_written_form(quoted_text(_), "[quoted(true),numbervars(true)]").
cw_written_form(canonical_text(_), "[quoted(true),ignore_ops(true),numbervars(true)]").

%% (2.91.0) whether the target writes a term as write_term/2 does for a
%% module: its SDK names coco_m_write_term_text (Cocolog 3.90.0), or the
%% caller says it has it (write_term_text(true): a program of the
%% builtins, which see lib/module.cicili's functions)
cw_has_writer :-
    nb_getval('$cw_opts', Os),
    (   memberchk(write_term_text(true), Os) -> true
    ;   memberchk(sdk(Names), Os), memberchk(coco_m_write_term_text, Names)
    ).

cw_views :- nb_getval('$cw_smode', view).

%% a string helper and what it calls
cw_need_s(H) :-
    cw_need(H),
    (   cw_s_deps(H, Ds) -> maplist(cw_need, Ds) ; true ).

%% a string literal: a view of the C literal
cw_s_lit(P, S, C) :-
    cw_string_text(S, CS), cw_need_s(s_core), format(atom(C), '(~ws__lit ~w)', [P, CS]).

%% a helper's text, its `@' the prefix
cw_s_text(P, T0, T) :-
    atomic_list_concat(Parts, '@', T0), atomic_list_concat(Parts, P, T).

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


cw_helper(P, s_core, T) :- cw_s_text(P,
'  ;;; the program''s strings: a view of UTF-8 bytes and their number; the
  ;;; ones a call makes are kept in blocks, a thread''s, freed when the
  ;;; module''s predicate answers (2.86.0, coding/compiler/cicili.pl)
  (struct @s__str
    (member const char * p)
    (member i64 n))
  (static) (thread-local) (var char ** @s__bl . nil)
  (static) (thread-local) (var size_t * @s__bz . nil)
  (static) (thread-local) (var size_t @s__nb . 0)
  (static) (thread-local) (var size_t @s__bc . 0)
  (static) (thread-local) (var size_t @s__tu . 0)
  (static) (thread-local) (var const char * @s__lp . nil)
  (static) (thread-local) (var size_t @s__lb . 0)
  (static) (thread-local) (var i64 @s__lk . 0)
  (static) (thread-local) (var const char * @s__ip . nil)
  (static) (thread-local) (var size_t @s__ib . 0)
  (static) (thread-local) (var i64 @s__ik . 0)

  ;;; N bytes and a NUL after them at the top of the last block, or a new
  ;;; block twice the last; nil where memory is refused
  (static)
  (func @s__new ((size_t n)) (out char *)
        (let ((char * b . nil) (size_t c . 0) (char ** g . nil) (size_t * z . nil))
          (if (and (> @s__nb 0) (<= (+ (+ @s__tu n) 1) (nth (- @s__nb 1) @s__bz)))
              (block
                (set b (+ (nth (- @s__nb 1) @s__bl) @s__tu))
                (set @s__tu (+ (+ @s__tu n) 1))
                (set (nth n b) (cast char 0))
                (return b)))
          (if (== @s__nb @s__bc)
              (block
                (set c (+ (* 2 @s__bc) 16))
                (set g (cast (char **) (realloc @s__bl (* c (sizeof (char *))))))
                (if (== g nil) (return nil))
                (set @s__bl g)
                (set z (cast (size_t *) (realloc @s__bz (* c (sizeof size_t)))))
                (if (== z nil) (return nil))
                (set @s__bz z)
                (set @s__bc c)))
          (set c 4096)
          (if (> @s__nb 0) (set c (* 2 (nth (- @s__nb 1) @s__bz))))
          (if (< c (* 2 (+ n 1))) (set c (* 2 (+ n 1))))
          (set b (cast (char *) (malloc c)))
          (if (== b nil) (return nil))
          (set (nth @s__nb @s__bl) b)
          (set (nth @s__nb @s__bz) c)
          (set @s__nb (+ @s__nb 1))
          (set @s__tu (+ n 1))
          (set (nth n b) (cast char 0))
          (return b)))

  ;;; the blocks back to where they stood: the ones made since freed
  (static)
  (func @s__release ((size_t nb) (size_t tu))
        (while (> @s__nb nb)
          (set @s__nb (- @s__nb 1))
          (free (nth @s__nb @s__bl)))
        (set @s__tu tu)
        (set @s__lp nil)
        (set @s__lb 0)
        (set @s__lk 0)
        (set @s__ip nil)
        (set @s__ib 0)
        (set @s__ik 0))

  ;;; a view of a C string
  (static)
  (func @s__lit ((const char * s)) (out @s__str)
        (let ((@s__str r))
          (set ($ r p) s)
          (set ($ r n) (cast i64 (strlen s)))
          (return r)))
', T).

cw_helper(P, s_c, T) :- cw_s_text(P,
'  ;;; the text of S as a C string: its own bytes where a NUL ends them,
  ;;; else a copy; nil where memory is refused
  (static)
  (func @s__c ((@s__str s)) (out const char *)
        (let ((char * b . nil))
          (if (== ($ s n) 0) (return ""))
          (if (== (nth ($ s n) ($ s p)) (cast char 0)) (return ($ s p)))
          (set b (@s__new (cast size_t ($ s n))))
          (if (== b nil) (return nil))
          (memcpy b ($ s p) (cast size_t ($ s n)))
          (return b)))
', T).

cw_helper(P, s_eq, T) :- cw_s_text(P,
'  ;;; two strings of the same code points
  (static)
  (func @s__eq ((@s__str a) (@s__str b)) (out int)
        (if (!= ($ a n) ($ b n)) (return 0))
        (if (== ($ a n) 0) (return 1))
        (return (== 0 (memcmp ($ a p) ($ b p) (cast size_t ($ a n))))))
', T).

cw_helper(P, s_cmp, T) :- cw_s_text(P,
'  ;;; two strings in the order of their code points: -1, 0 or 1
  (static)
  (func @s__cmp ((@s__str a) (@s__str b)) (out int)
        (let ((size_t i . 0) (size_t j . 0) (i64 x . 0) (i64 y . 0)
              (size_t na . #''(cast size_t ($ a n))) (size_t nb . #''(cast size_t ($ b n))))
          (while (and (< i na) (< j nb))
            (set x (coco_m_utf8_get ($ a p) na (aof i)))
            (set y (coco_m_utf8_get ($ b p) nb (aof j)))
            (if (< x y) (return -1))
            (if (> x y) (return 1)))
          (if (< i na) (return 1))
          (if (< j nb) (return -1))
          (return 0)))
', T).

cw_helper(P, s_len, T) :- cw_s_text(P,
'  ;;; the number of code points of S, from where the last count of a
  ;;; string that begins where S begins stopped
  (static)
  (func @s__len ((@s__str s)) (out i64)
        (let ((size_t i . 0) (i64 k . 0) (size_t n . #''(cast size_t ($ s n))))
          (if (and (== ($ s p) @s__lp) (<= @s__lb n))
              (block (set i @s__lb) (set k @s__lk)))
          (while (< i n)
            (coco_m_utf8_get ($ s p) n (aof i))
            (set k (+ k 1)))
          (set @s__lp ($ s p))
          (set @s__lb n)
          (set @s__lk k)
          (return k)))
', T).

cw_helper(P, s_off, T) :- cw_s_text(P,
'  ;;; the byte at which the code point at index K of S begins (S''s byte
  ;;; length where K is its length or more), from where the last read by
  ;;; index of a string that begins where S begins stopped
  (static)
  (func @s__off ((@s__str s) (i64 k)) (out size_t)
        (let ((size_t i . 0) (i64 j . 0) (size_t n . #''(cast size_t ($ s n))))
          (if (and (and (== ($ s p) @s__ip) (<= @s__ib n)) (<= @s__ik k))
              (block (set i @s__ib) (set j @s__ik)))
          (while (and (< i n) (< j k))
            (coco_m_utf8_get ($ s p) n (aof i))
            (set j (+ j 1)))
          (set @s__ip ($ s p))
          (set @s__ib i)
          (set @s__ik j)
          (return i)))
', T).

cw_helper(P, s_at, T) :- cw_s_text(P,
'  ;;; the code point at index K of S; -1 where K is outside it
  (static)
  (func @s__at ((@s__str s) (i64 k)) (out i64)
        (let ((size_t i . 0) (size_t n . #''(cast size_t ($ s n))))
          (if (< k 0) (return -1))
          (set i (@s__off s k))
          (if (>= i n) (return -1))
          (return (coco_m_utf8_get ($ s p) n (aof i)))))
', T).

cw_helper(P, s_slice, T) :- cw_s_text(P,
'  ;;; the code points of S from index I to index J, a view of S''s own
  ;;; bytes; 0 where not 0 =< I =< J =< len
  (static)
  (func @s__slice ((@s__str s) (i64 i) (i64 j) (@s__str * out)) (out int)
        (let ((size_t a . 0) (size_t b . 0))
          (if (or (< i 0) (> i j)) (return 0))
          (if (> j (@s__len s)) (return 0))
          (set a (@s__off s i))
          (set b (@s__off s j))
          (set (cof out) s)
          (if (< a b) (set (-> out p) (+ ($ s p) a)))
          (set (-> out n) (cast i64 (- b a)))
          (return 1)))
', T).

cw_helper(P, s_cat, T) :- cw_s_text(P,
'  ;;; A then B: where A ends at the top of the last block, B''s bytes go
  ;;; after A''s there (where B is a string the concat''s own operand made,
  ;;; TB, right after A, B moves back over A''s end); else a new string.
  ;;; 0 where memory is refused
  (static)
  (func @s__cat ((@s__str a) (@s__str b) (int tb) (@s__str * out)) (out int)
        (let ((char * top . nil) (char * w . nil) (char * r . nil)
              (size_t na . #''(cast size_t ($ a n))) (size_t nb . #''(cast size_t ($ b n))))
          (if (== nb 0) (block (set (cof out) a) (return 1)))
          (if (== na 0) (block (set (cof out) b) (return 1)))
          (if (> @s__nb 0)
              (block
                (set top (+ (nth (- @s__nb 1) @s__bl) @s__tu))
                (set w (cast (char *) ($ a p)))
                (if (and tb (and (== (+ (+ w na) 1) ($ b p)) (== (+ (+ ($ b p) nb) 1) top)))
                    (block
                      (memmove (+ w na) ($ b p) nb)
                      (set @s__tu (- @s__tu 1))
                      (set (nth (+ na nb) w) (cast char 0))
                      (set (-> out p) w)
                      (set (-> out n) (cast i64 (+ na nb)))
                      (return 1)))
                (if (and (== (+ (+ w na) 1) top) (<= (+ @s__tu nb) (nth (- @s__nb 1) @s__bz)))
                    (block
                      (memcpy (+ w na) ($ b p) nb)
                      (set @s__tu (+ @s__tu nb))
                      (set (nth (+ na nb) w) (cast char 0))
                      (set (-> out p) w)
                      (set (-> out n) (cast i64 (+ na nb)))
                      (return 1)))))
          (set r (@s__new (+ na nb)))
          (if (== r nil) (return 0))
          (memcpy r ($ a p) na)
          (memcpy (+ r na) ($ b p) nb)
          (set (-> out p) r)
          (set (-> out n) (cast i64 (+ na nb)))
          (return 1)))
', T).

cw_helper(P, s_char, T) :- cw_s_text(P,
'  ;;; the string of the one code point C; 0 where memory is refused
  (static)
  (func @s__char ((i64 c) (@s__str * out)) (out int)
        (let ((char u [8]) (int k . 0) (char * b . nil))
          (set k (coco_m_utf8_enc u c))
          (set b (@s__new (cast size_t k)))
          (if (== b nil) (return 0))
          (memcpy b u (cast size_t k))
          (set (-> out p) b)
          (set (-> out n) (cast i64 k))
          (return 1)))
', T).

cw_helper(P, s_digits, T) :- cw_s_text(P,
'  ;;; V as its decimal digits; 0 where memory is refused
  (static)
  (func @s__digits ((i64 v) (@s__str * out)) (out int)
        (let ((char u [32]) (int k . 0) (char * b . nil))
          (set k (snprintf u 32 "%lld" (cast llong v)))
          (set b (@s__new (cast size_t k)))
          (if (== b nil) (return 0))
          (memcpy b u (cast size_t k))
          (set (-> out p) b)
          (set (-> out n) (cast i64 k))
          (return 1)))
', T).

cw_helper(P, s_parse, T) :- cw_s_text(P,
'  ;;; the int S says, an optional - and the digits 0-9: 1; 0 where S is
  ;;; not of that form, -1 where its number is past the range (the form is
  ;;; asked first); the digits gathered below zero, so the least int is one
  (static)
  (func @s__parse ((@s__str s) (i64 * out)) (out int)
        (let ((size_t i . 0) (size_t j . 0) (size_t n . #''(cast size_t ($ s n)))
              (int neg . 0) (i64 v . 0) (i64 d . 0))
          (if (and (> n 0) (== (nth 0 ($ s p)) 45)) (block (set neg 1) (set i 1)))
          (if (>= i n) (return 0))
          (set j i)
          (while (< j n)
            (if (or (< (nth j ($ s p)) 48) (> (nth j ($ s p)) 57)) (return 0))
            (set j (+ j 1)))
          (while (< i n)
            (set d (cast i64 (- (nth i ($ s p)) 48)))
            (if (< v (/ (+ (- -9223372036854775807 1) d) 10)) (return -1))
            (set v (- (* v 10) d))
            (set i (+ i 1)))
          (if (not neg)
              (block
                (if (== v (- -9223372036854775807 1)) (return -1))
                (set v (- 0 v))))
          (set (cof out) v)
          (return 1)))
', T).

cw_helper(P, s_t_string, T) :-
    %% (2.87.0) declared where the target's SDK does not declare it (an
    %% out-of-tree module: Cocolog's lib/module.cicili defines it, its
    %% lib/sdk.cicili through 3.82.1 declares it not)
    nb_getval('$cw_opts', Os),
    (   memberchk(sdk(Names), Os), \+ memberchk(coco_m_unify_string, Names)
    ->  Decl = '  (decl) (func coco_m_unify_string ((coco_engine * e) (size_t t) (const char * s) (size_t n)) (out int))\n\n'
    ;   Decl = ''
    ),
    cw_s_text(P,
'  ;;; the string term of S, a fresh variable unified with it
  (static)
  (func @s__t_string ((coco_engine * e) (@s__str s)) (out size_t)
        (let ((size_t v . #''(coco_m_read_term e "_")))
          (if (== ($ s n) 0)
              (coco_m_unify_string e v "" 0)
              (coco_m_unify_string e v ($ s p) (cast size_t ($ s n))))
          (return v)))
', T0), atom_concat(Decl, T0, T).

cw_helper(P, s_atomic, T) :- cw_s_text(P,
'  ;;; the text of an atomic term as swipl writes it (an atom''s name, [],
  ;;; a string itself, a number): 1; 0 of any other term, -1 where memory
  ;;; is refused
  (static)
  (func @s__atomic ((coco_engine * e) (size_t t) (@s__str * out)) (out int)
        (let ((i64 v . 0) (char u [32]) (int k . 0) (char * w . nil) (char * b . nil) (size_t m . 0))
          (if (coco_m_is_var e t) (return 0))
          (if (coco_m_is_atom e t)
              (block (set (cof out) (@s__lit (coco_m_atom e t))) (return 1)))
          (if (!= (coco_m_functor e t nil) nil) (return 0))
          (if (coco_m_int e t (aof v))
              (block
                (set k (snprintf u 32 "%lld" (cast llong v)))
                (set b (@s__new (cast size_t k)))
                (if (== b nil) (return -1))
                (memcpy b u (cast size_t k))
                (set (-> out p) b)
                (set (-> out n) (cast i64 k))
                (return 1)))
          (set w (coco_m_term_text e t))
          (if (== w nil) (return -1))
          (set m (strlen w))
          (set b (@s__new m))
          (if (== b nil) (block (free w) (return -1)))
          (if (and (> m 0) (== (nth 0 w) 34))
              (block
                (if (not (coco_m_text e t b (+ m 1))) (block (free w) (return -1))))
              (memcpy b w m))
          (free w)
          (set (-> out p) b)
          (set (-> out n) (cast i64 (strlen b)))
          (return 1)))
', T).

%% (2.91.0) a term written as write_term/2 writes it, through the target
%% SDK's coco_m_write_term_text (Cocolog 3.90.0): a string of the call's
%% own; 1, 0 where memory is refused, or the answer of the error the
%% write raised
cw_helper(P, s_written, T) :- cw_s_text(P,
'  ;;; the text of T as write_term(T, OPTS) writes it, a string of the
  ;;; call''s own: 1; 0 where memory is refused; the answer of the error
  ;;; the write raised (2 or -1), passed on
  (static)
  (func @s__written ((coco_engine * e) (size_t t) (const char * opts) (@s__str * out)) (out int)
        (let ((char * w . nil) (char * b . nil) (size_t m . 0) (size_t o . 0) (int rc . 0))
          (set o (coco_m_read_term e opts))
          (if (== o 0) (return 0))
          (set rc (coco_m_write_term_text e t o (aof w)))
          (if (!= rc 1) (return rc))
          (set m (strlen w))
          (set b (@s__new m))
          (if (== b nil) (block (free w) (return 0)))
          (memcpy b w m)
          (free w)
          (set (-> out p) b)
          (set (-> out n) (cast i64 m))
          (return 1)))
', T).

%% (2.87.0) a copy of S a table keeps: bytes of its own and a NUL, freed
%% when the entry is put again or removed
cw_helper(P, s_own, T) :- cw_s_text(P,
'  ;;; a copy of S the program''s state keeps (a table''s key or value),
  ;;; bytes of its own and a NUL; its p nil where memory is refused
  (static)
  (func @s__own ((@s__str s)) (out @s__str)
        (let ((@s__str r) (char * b . nil))
          (set b (cast (char *) (malloc (+ (cast size_t ($ s n)) 1))))
          (set ($ r p) b)
          (set ($ r n) ($ s n))
          (if (== b nil) (return r))
          (if (> ($ s n) 0) (memcpy b ($ s p) (cast size_t ($ s n))))
          (set (nth ($ s n) b) (cast char 0))
          (return r)))
', T).
%% (2.87.0) a string of the call's own with S's bytes (a table's value
%% read, which the table may free before the call answers)
cw_helper(P, s_dup, T) :- cw_s_text(P,
'  ;;; a string of the call''s own with S''s bytes; 0 where memory is
  ;;; refused
  (static)
  (func @s__dup ((@s__str s) (@s__str * out)) (out int)
        (let ((char * b . nil))
          (set b (@s__new (cast size_t ($ s n))))
          (if (== b nil) (return 0))
          (if (> ($ s n) 0) (memcpy b ($ s p) (cast size_t ($ s n))))
          (set (-> out p) b)
          (set (-> out n) ($ s n))
          (return 1)))
', T).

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
    cw_var(V, CV), cw_ctype(P, T, CT),
    (   T == string, cw_views -> cw_s_lit(P, "", Z0), format(atom(Z), '#''~w', [Z0]) ; cw_zero(T, Z) ),
    format(atom(B), '(~w ~w . ~w)', [CT, CV, Z]).

cw_temp_binding(V, CT, B) :-
    (   sub_atom(CT, _, _, 0, s__str) -> format(atom(B), '(~w ~w)', [CT, V])
    ;   ( memberchk(CT, ['const char *']) -> Z = nil ; Z = '0' ),
        format(atom(B), '(~w ~w . ~w)', [CT, V, Z])
    ).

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
    cw_string_text(K, CK), format(atom(L), '(return (coco_m_error e ~w "the program raised it"))', [CK]),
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
%% (2.87.0) a table of strings where strings are views: the value's copy
%% made first (memory refused, the table as it was), then the key's where
%% the key is new; the old value's bytes freed where it was there
cw_stmt(table_put(Tb, K, V), Ctx, Ind, T) :-
    cw_views, cw_table_types(Ctx, Tb, KT, VT), ( KT == string ; VT == string ), !,
    cw_expr(K, Ctx, P1, CK), cw_expr(V, Ctx, P2, CV),
    append(P1, P2, Pre),
    Ctx = ctx(P, _, _, _, _, _), cw_name(P, Tb, N),
    cw_temp(int, I), cw_temp(int, Fr), cw_table_room(Ctx, Tb, Room),
    cw_s_raise(memory, RM),
    (   VT == string
    ->  cw_ctype(P, string, ST), cw_temp(ST, TV),
        format(atom(OwnV), '(set ~w (~ws__own ~w)) (if (== ($ ~w p) nil) ~w) ', [TV, P, CV, TV, RM]),
        format(atom(FreeTV), '(free (cast (char *) ($ ~w p))) ', [TV]),
        format(atom(FreeOld), ' (if (not ~w) (free (cast (char *) ($ (nth ~w ~w_v) p))))', [Fr, I, N]),
        Val = TV
    ;   OwnV = '', FreeTV = '', FreeOld = '', Val = CV
    ),
    (   KT == string
    ->  format(atom(KeyNew), '(set (nth ~w_n ~w_k) (~ws__own ~w)) (if (== ($ (nth ~w_n ~w_k) p) nil) (block ~w~w)) ',
               [N, N, P, CK, N, N, FreeTV, RM]),
        KeySet = ''
    ;   KeyNew = '', format(atom(KeySet), ' (set (nth ~w ~w_k) ~w)', [I, N, CK])
    ),
    format(atom(L), '(block (set ~w (~w_find ~w)) (set ~w 0) ~w(if (< ~w 0) (block (if (>= ~w_n ~w) (block ~w(return (coco_m_resource_error e "table")))) ~w(set ~w ~w_n) (set ~w_n (+ ~w_n 1)) (set ~w 1)))~w~w (set (nth ~w ~w_v) ~w))',
           [I, N, CK, Fr, OwnV, I, N, Room, FreeTV, KeyNew, I, N, N, N, Fr, FreeOld, KeySet, I, N, Val]),
    cw_lines(Pre, Ind, L, T).
cw_stmt(table_remove(Tb, K), Ctx, Ind, T) :-
    cw_views, cw_table_types(Ctx, Tb, KT, VT), ( KT == string ; VT == string ), !,
    cw_expr(K, Ctx, Pre, CK),
    Ctx = ctx(P, _, _, _, _, _), cw_name(P, Tb, N),
    cw_temp(int, I),
    (   KT == string -> format(atom(FK), '(free (cast (char *) ($ (nth ~w ~w_k) p))) ', [I, N]) ; FK = '' ),
    (   VT == string -> format(atom(FV), '(free (cast (char *) ($ (nth ~w ~w_v) p))) ', [I, N]) ; FV = '' ),
    format(atom(L), '(block (set ~w (~w_find ~w)) (if (>= ~w 0) (block ~w~w(set ~w_n (- ~w_n 1)) (set (nth ~w ~w_k) (nth ~w_n ~w_k)) (set (nth ~w ~w_v) (nth ~w_n ~w_v)))))',
           [I, N, CK, I, FK, FV, N, N, I, N, N, N, I, N, N, N]),
    cw_lines(Pre, Ind, L, T).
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
cw_table_types(ctx(_, program(_, Defs), _, _, _, _), Tb, KT, VT) :- once(pg_table(Defs, Tb, KT, VT, _)).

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
    cw_string_text(A, CA), format(atom(C), '(~w e ~w ~w)', [Fn, CA, CX]).
cw_raiser_(t_compound(string("permission_error"), [t_atom(string(A)), t_atom(string(T)), X]), Ctx, Pre, C, coco_m_permission_error) :- !,
    cw_expr(X, Ctx, Pre, CX),
    cw_string_text(A, CA), cw_string_text(T, CT), format(atom(C), '(coco_m_permission_error e ~w ~w ~w)', [CA, CT, CX]).
cw_raiser_(t_compound(string(K), [t_atom(string(A))]), _, [], C, Fn) :-
    memberchk(K-Fn, ["resource_error"-coco_m_resource_error, "evaluation_error"-coco_m_evaluation_error]), !,
    cw_string_text(A, CA), format(atom(C), '(~w e ~w)', [Fn, CA]).
cw_raiser_(t_compound(string("uninstantiation_error"), [X]), Ctx, Pre, C, coco_m_uninstantiation_error) :- !,
    cw_expr(X, Ctx, Pre, CX),
    (   cw_sdk_params(coco_m_uninstantiation_error, 5)
    ->  format(atom(C), '(coco_m_uninstantiation_error e ~w nil 0 nil)', [CX])
    ;   format(atom(C), '(coco_m_uninstantiation_error e ~w)', [CX])
    ).
cw_raiser_(t_compound(string(K), [t_atom(string(A)), X]), Ctx, Pre, C, coco_m_error_msg) :- !,
    cw_expr(X, Ctx, Pre, CX),
    cw_string_text(K, CK), cw_string_text(A, CA), format(atom(C), '(coco_m_error_msg e ~w ~w nil ~w nil)', [CK, CA, CX]).
cw_raiser_(t_compound(string(K), [t_atom(string(A))]), _, [], C, coco_m_error_msg) :-
    cw_string_text(K, CK), cw_string_text(A, CA), format(atom(C), '(coco_m_error_msg e ~w ~w nil (cast size_t -1) nil)', [CK, CA]).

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
cw_expr(string(S), ctx(P, _, _, _, _, _), [], C) :- !,
    (   cw_views -> cw_s_lit(P, S, C) ; cw_string_text(S, C) ).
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
    Ctx = ctx(P, Program, _, _, Locals, _),
    program_expr_type(Program, Locals, A, TA),
    cw_expr(A, Ctx, PA, CA), cw_expr(B, Ctx, PB, CB), append(PA, PB, Pre),
    (   TA == string, cw_views
    ->  %% (2.86.0) two views: their bytes, or their code points in order
        (   Op == eq -> cw_need_s(s_eq), format(atom(C), '(~ws__eq ~w ~w)', [P, CA, CB])
        ;   Op == ne -> cw_need_s(s_eq), format(atom(C), '(not (~ws__eq ~w ~w))', [P, CA, CB])
        ;   cw_need_s(s_cmp), cw_cmp_op(Op, COp), format(atom(C), '(~w (~ws__cmp ~w ~w) 0)', [COp, P, CA, CB])
        )
    ;   TA == string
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
%% (2.86.0) strings made and read where they are views: the operands
%% from the first, each into a temporary of its own
cw_expr(binary(concat, A, B), Ctx, Pre, C) :- cw_views, !,
    Ctx = ctx(P, Program, _, _, Locals, _),
    program_expr_type(Program, Locals, A, TA),
    ( TA == string -> true ; cw_unsupported(concat(TA)) ),
    cw_expr(A, Ctx, PA, CA), cw_expr(B, Ctx, PB, CB),
    cw_ctype(P, string, ST), cw_temp(ST, X), cw_temp(ST, Y), cw_temp(ST, Z),
    ( cw_s_fresh(B) -> TB = 1 ; TB = 0 ),
    cw_need_s(s_cat), cw_s_raise(memory, R),
    format(atom(L1), '(set ~w ~w)', [X, CA]),
    format(atom(L2), '(set ~w ~w)', [Y, CB]),
    format(atom(L3), '(if (not (~ws__cat ~w ~w ~w (aof ~w))) ~w)', [P, X, Y, TB, Z, R]),
    append([PA, [L1], PB, [L2, L3]], Pre), C = Z.
cw_expr(binary(code_at, S, I), Ctx, Pre, C) :- cw_views, !,
    Ctx = ctx(P, _, _, _, _, _),
    cw_expr(S, Ctx, PS, CS), cw_expr(I, Ctx, PI, CI),
    cw_ctype(P, string, ST), cw_temp(ST, X), cw_temp(i64, K), cw_temp(i64, Z),
    cw_need_s(s_at), cw_s_raise(index_error, R),
    format(atom(L1), '(set ~w ~w)', [X, CS]),
    format(atom(L2), '(set ~w ~w)', [K, CI]),
    format(atom(L3), '(set ~w (~ws__at ~w ~w))', [Z, P, X, K]),
    format(atom(L4), '(if (< ~w 0) ~w)', [Z, R]),
    append([PS, [L1], PI, [L2, L3, L4]], Pre), C = Z.
cw_expr(binary(Op, _, _), _, _, _) :- !, cw_unsupported(Op).
cw_expr(unary(not, A), Ctx, Pre, C) :- !,
    cw_expr(A, Ctx, Pre, CA), format(atom(C), '(not ~w)', [CA]).
cw_expr(unary(len, S), Ctx, Pre, C) :- cw_views, !,
    Ctx = ctx(P, Program, _, _, Locals, _),
    program_expr_type(Program, Locals, S, TS),
    ( TS == string -> true ; cw_unsupported(len(TS)) ),
    cw_expr(S, Ctx, Pre, CS), cw_need_s(s_len),
    format(atom(C), '(~ws__len ~w)', [P, CS]).
cw_expr(unary(char, I), Ctx, Pre, C) :- cw_views, !,
    Ctx = ctx(P, _, _, _, _, _),
    cw_expr(I, Ctx, PI, CI),
    cw_ctype(P, string, ST), cw_temp(i64, K), cw_temp(ST, Z),
    cw_need_s(s_char), cw_s_raise(invalid_code, R1), cw_s_raise(memory, R2),
    format(atom(L1), '(set ~w ~w)', [K, CI]),
    format(atom(L2), '(if (or (or (< ~w 1) (> ~w 1114111)) (and (>= ~w 55296) (<= ~w 57343))) ~w)', [K, K, K, K, R1]),
    format(atom(L3), '(if (not (~ws__char ~w (aof ~w))) ~w)', [P, K, Z, R2]),
    append(PI, [L1, L2, L3], Pre), C = Z.
cw_expr(unary(str, I), Ctx, Pre, C) :- cw_views, !,
    Ctx = ctx(P, Program, _, _, Locals, _),
    program_expr_type(Program, Locals, I, TI),
    ( TI == int -> true ; cw_unsupported(float) ),
    cw_expr(I, Ctx, PI, CI),
    cw_ctype(P, string, ST), cw_temp(ST, Z),
    cw_need_s(s_digits), cw_s_raise(memory, R),
    format(atom(L1), '(if (not (~ws__digits ~w (aof ~w))) ~w)', [P, CI, Z, R]),
    append(PI, [L1], Pre), C = Z.
cw_expr(unary(parse, S), Ctx, Pre, C) :- cw_views, !,
    Ctx = ctx(P, _, _, _, _, _),
    cw_expr(S, Ctx, PS, CS),
    cw_temp(i64, V), cw_temp(int, Q),
    cw_need_s(s_parse), cw_s_raise(not_a_number, R),
    format(atom(L1), '(set ~w (~ws__parse ~w (aof ~w)))', [Q, P, CS, V]),
    format(atom(L2), '(if (== ~w 0) ~w)', [Q, R]),
    format(atom(L3), '(if (< ~w 0) (return (coco_m_evaluation_error e "int_overflow")))', [Q]),
    append(PS, [L1, L2, L3], Pre), C = V.
cw_expr(slice(S, I, J), Ctx, Pre, C) :- cw_views, !,
    Ctx = ctx(P, _, _, _, _, _),
    cw_expr(S, Ctx, PS, CS), cw_expr(I, Ctx, PI, CI), cw_expr(J, Ctx, PJ, CJ),
    cw_ctype(P, string, ST), cw_temp(ST, X), cw_temp(i64, K1), cw_temp(i64, K2), cw_temp(ST, Z),
    cw_need_s(s_slice), cw_s_raise(index_error, R),
    format(atom(L1), '(set ~w ~w)', [X, CS]),
    format(atom(L2), '(set ~w ~w)', [K1, CI]),
    format(atom(L3), '(set ~w ~w)', [K2, CJ]),
    format(atom(L4), '(if (not (~ws__slice ~w ~w ~w (aof ~w))) ~w)', [P, X, K1, K2, Z, R]),
    append([PS, [L1], PI, [L2], PJ, [L3, L4]], Pre), C = Z.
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
    append(PA, [L], Pre), cw_s_view(Ctx, N, C).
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
    append(PA, [L1, L2, L3], Pre), cw_s_view(Ctx, N, C).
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
cw_expr(t_atom(string(S)), _, [], C) :- !,
    cw_string_text(S, CS), format(atom(C), '(coco_m_new_atom e ~w)', [CS]).
%% (2.86.0) the atom of a view: its text as a C string first
cw_expr(t_atom(S), Ctx, Pre, C) :- cw_views, !,
    Ctx = ctx(P, _, _, _, _, _),
    cw_expr(S, Ctx, PS, CS),
    cw_ctype(P, string, ST), cw_temp(ST, X), cw_temp('const char *', W),
    cw_need_s(s_c), cw_s_raise(memory, R),
    format(atom(L1), '(set ~w ~w)', [X, CS]),
    format(atom(L2), '(set ~w (~ws__c ~w))', [W, P, X]),
    format(atom(L3), '(if (== ~w nil) ~w)', [W, R]),
    append(PS, [L1, L2, L3], Pre), format(atom(C), '(coco_m_new_atom e ~w)', [W]).
cw_expr(t_atom(S), Ctx, Pre, C) :- !,
    cw_expr(S, Ctx, Pre, CS), format(atom(C), '(coco_m_new_atom e ~w)', [CS]).
%% (2.86.0) a string term; the codes or the chars of a string in front of
%% a term, in the machine's units (coco_m_codes_of); the text of an
%% atomic term
cw_expr(t_string(S), Ctx, Pre, C) :- cw_views, !,
    Ctx = ctx(P, _, _, _, _, _),
    cw_expr(S, Ctx, Pre, CS), cw_need_s(s_t_string),
    format(atom(C), '(~ws__t_string e ~w)', [P, CS]).
cw_expr(t_codes(S, T), Ctx, Pre, C) :- cw_views, !,
    cw_s_codes(S, T, 0, Ctx, Pre, C).
cw_expr(t_chars(S, T), Ctx, Pre, C) :- cw_views, !,
    cw_s_codes(S, T, 1, Ctx, Pre, C).
%% (2.91.0) WRITTEN_TEXT, QUOTED_TEXT AND CANONICAL_TEXT, a term written
%% as swipl's PL_get_text() writes it under CVT_WRITE, CVT_WRITEQ and
%% CVT_WRITE_CANONICAL, are write_term/2 with the options of
%% cw_written_form/2, through the target SDK's coco_m_write_term_text
%% (Cocolog 3.90.0), the text a string of the call's own (the program is
%% written with string views); an error of the write passed on, memory
%% refused resource_error(memory). A target whose SDK has no such writer
%% (Cocolog through 3.89.0: its writer's options were no part of the SDK)
%% refuses the construct, as through 2.90.0.
cw_expr(E, Ctx, Pre, C) :- compound(E), cw_written_form(E, Os), !,
    ( cw_has_writer, cw_views -> true ; cw_unsupported(E) ),
    E =.. [_, A], Ctx = ctx(P, _, _, _, _, _),
    cw_expr(A, Ctx, PA, CA),
    cw_ctype(P, string, ST), cw_temp(size_t, T), cw_temp(ST, Z), cw_temp(int, Q),
    cw_need_s(s_written), cw_s_raise(memory, RM), cw_string_text(Os, COs),
    format(atom(L1), '(set ~w ~w)', [T, CA]),
    format(atom(L2), '(set ~w (~ws__written e ~w ~w (aof ~w)))', [Q, P, T, COs, Z]),
    format(atom(L3), '(if (== ~w 0) ~w)', [Q, RM]),
    format(atom(L4), '(if (!= ~w 1) (return ~w))', [Q, Q]),
    append(PA, [L1, L2, L3, L4], Pre), C = Z.
cw_expr(atomic_text(A), Ctx, Pre, C) :- cw_views, !,
    Ctx = ctx(P, _, _, _, _, _),
    cw_expr(A, Ctx, PA, CA),
    cw_ctype(P, string, ST), cw_temp(size_t, T), cw_temp(ST, Z), cw_temp(int, Q),
    cw_need_s(s_atomic), cw_kind_raise(term_kind, R1), cw_s_raise(memory, R2),
    format(atom(L1), '(set ~w ~w)', [T, CA]),
    format(atom(L2), '(set ~w (~ws__atomic e ~w (aof ~w)))', [Q, P, T, Z]),
    format(atom(L3), '(if (== ~w 0) ~w)', [Q, R1]),
    format(atom(L4), '(if (< ~w 0) ~w)', [Q, R2]),
    append(PA, [L1, L2, L3, L4], Pre), C = Z.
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
    (   cw_views, cw_table_types(Ctx, Tb, _, string)
    ->  %% (2.87.0) a string value as a string of the call's own: the
        %% table's bytes go when its entry is put again or removed
        cw_ctype(P, string, ST), cw_temp(ST, Z), cw_need_s(s_dup), cw_s_raise(memory, RM),
        format(atom(L2), '(if (not (~ws__dup (nth ~w ~w_v) (aof ~w))) ~w)', [P, I, N, Z, RM]),
        append(PK, [L, L2], Pre), C = Z
    ;   append(PK, [L], Pre), format(atom(C), '(nth ~w ~w_v)', [I, N])
    ).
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

%% (2.86.0) the raises of a string made or read, as the reference throws
%% program_error(K); memory refused is resource_error(memory)
cw_s_raise(memory, '(return (coco_m_resource_error e "memory"))').
cw_s_raise(index_error, '(return (coco_m_error e "index_error" "the program read past a string"))').
cw_s_raise(invalid_code, '(return (coco_m_error e "invalid_code" "the program made a string of a code that is none"))').
cw_s_raise(not_a_number, '(return (coco_m_error e "not_a_number" "the program read a number from a string that is none"))').

%% a string a construct of the concat's operand made, which no one else
%% holds: it may move back over the first operand's end
cw_s_fresh(unary(char, _)).
cw_s_fresh(unary(str, _)).
cw_s_fresh(atomic_text(_)).
cw_s_fresh(X) :- cw_written_form(X, _).

%% a C string the SDK gave (an atom's name, a functor's) as the
%% program's string: a view of it where strings are views
cw_s_view(ctx(P, _, _, _, _, _), N, C) :-
    (   cw_views -> cw_need_s(s_core), format(atom(C), '(~ws__lit ~w)', [P, N]) ; C = N ).

%% the codes (0) or the chars (1) of a string in front of a term
cw_s_codes(S, T, AsChars, Ctx, Pre, C) :-
    Ctx = ctx(P, _, _, _, _, _),
    cw_expr(S, Ctx, PS, CS), cw_expr(T, Ctx, PT, CT),
    cw_ctype(P, string, ST), cw_temp(ST, X), cw_temp(size_t, Y),
    format(atom(L1), '(set ~w ~w)', [X, CS]),
    format(atom(L2), '(set ~w ~w)', [Y, CT]),
    append([PS, [L1], PT, [L2]], Pre),
    format(atom(C), '(coco_m_codes_of e ($ ~w p) (cast size_t ($ ~w n)) ~w ~w)', [X, X, AsChars, Y]).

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
%% (2.86.0) an atomic term: no variable, no compound ([] an atom)
cw_is(atomic, A, _, [], C) :- !,
    format(atom(C), '(and (not (coco_m_is_var e ~w)) (or (coco_m_is_atom e ~w) (== (coco_m_functor e ~w nil) nil)))', [A, A, A]).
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
    cw_args(As, Ps, Ctx, PA0, CAs0),
    %% (2.86.0) where strings are views, a host takes a C string and
    %% answers one
    (   cw_views
    ->  Ctx = ctx(P, _, _, _, _, _),
        foldl(cw_host_arg(P), PTs, CAs0, CAs, [], PCs), append(PA0, PCs, PA)
    ;   CAs = CAs0, PA = PA0
    ),
    nb_getval('$cw_opts', Os),
    (   memberchk(hosts(Hs), Os), memberchk(H-plain, Hs) -> AL = CAs ; AL = ['e'|CAs] ),
    atomic_list_concat(AL, ' ', AT),
    (   Ty == string, cw_views
    ->  Pre = PA, cw_need_s(s_core), format(atom(C), '(~ws__lit (~w ~w))', [P, H, AT])
    ;   Ty == pred
    ->  cw_temp(size_t, Mk), cw_temp(int, Rc),
        format(atom(L1), '(set ~w (coco_m_mark e))', [Mk]),
        format(atom(L2), '(set ~w (~w ~w))', [Rc, H, AT]),
        format(atom(L3), '(if (and (!= ~w 0) (!= ~w 1)) (return ~w))', [Rc, Rc, Rc]),
        format(atom(L4), '(if (== ~w 0) (coco_m_undo e ~w))', [Rc, Mk]),
        append(PA, [L1, L2, L3, L4], Pre), format(atom(C), '(== ~w 1)', [Rc])
    ;   Pre = PA, format(atom(C), '(~w ~w)', [H, AT])
    ).

%% a host's argument: a view as a C string (2.86.0)
cw_host_arg(P, string, CA, W, Pre0, Pre) :- !,
    cw_ctype(P, string, ST), cw_temp(ST, X), cw_temp('const char *', W),
    cw_need_s(s_c), cw_s_raise(memory, R),
    format(atom(L1), '(set ~w ~w)', [X, CA]),
    format(atom(L2), '(set ~w (~ws__c ~w))', [W, P, X]),
    format(atom(L3), '(if (== ~w nil) ~w)', [W, R]),
    append(Pre0, [L1, L2, L3], Pre).
cw_host_arg(_, _, CA, CA, Pre, Pre).

cw_args([], [], _, [], []).
cw_args([A|As], [param(_, T)|Ps], Ctx, Pre, [C|Cs]) :-
    (   T = rec(_), A = var(V)
    ->  Ctx = ctx(_, _, _, _, _, Ps0), cw_var(V, CV), P1 = [],
        ( memberchk(param(V, _), Ps0) -> C = CV ; format(atom(C), '(aof ~w)', [CV]) )
    ;   cw_expr(A, Ctx, P1, C)
    ),
    cw_args(As, Ps, Ctx, P2, Cs),
    append(P1, P2, Pre).

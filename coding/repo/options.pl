%% library(reasoning/coding/repo/options) -- swipl's option tables, read
%% (2.31.0; REPOSITORY-PLAN.md, stage 5).
%%
%% swipl 9.0.4 reads a predicate's options with PL_scan_options()
%% (src/os/pl-option.c) over a table that is declarative C:
%%
%%     static const PL_option_t make_thread_options[] =
%%     { { ATOM_alias,          OPT_ATOM },
%%       { ATOM_debug,          OPT_BOOL },
%%       ...
%%       { NULL_ATOM,           0 }
%%     };
%%
%% and a call in the C function of the predicate:
%%
%%     PL_scan_options(options, 0, "thread_option", make_thread_options,
%%                     &alias, &debug, ...)
%%
%% This module reads both with no model: the table's entries, the call's
%% flags, the option type the errors name, and for each option the C
%% variable it is read into and the value that variable has where the
%% option is not given. A registration (FRG("thread_create", 3,
%% pl_thread_create, ...) in pl-ext.c, or PRED_IMPL("name", 2, f, ...))
%% says which predicate the function is.
%%
%%     option_spec(+Sources, +Name/Arity, -Spec)
%%         Spec = spec(Name/Arity, OptType, Flags, Opts), Opts a list of
%%         opt(Option, Kind, Inf, Var, Default): Kind bool, int, int64,
%%         uint64, size, double, string, atom, term or locale; Inf true
%%         where OPT_INF lets `inf' stand; Default the C initializer's
%%         text, or none. Flags a list: all for OPT_ALL.
%%     option_tables(+Text, -Tables)      table(Name, [opt(O, Kind, Inf)])
%%     option_calls(+Text, -Calls)        call(Function, Table, OptType,
%%                                        Flags, [Var-Default])
%%     option_registrations(+Text, -Regs) Name/Arity-Function
%%     swipl_source(+Rel, -Text)          a file of swipl 9.0.4's src/,
%%                                        fetched once into a cache
%%
%% Sources is a list of texts (the files' contents), of absolute paths, or of paths relative to
%% swipl's src/ ('pl-thread.c', 'pl-ext.c'), read with swipl_source/2.

:- module(options,
          [ option_spec/3,
            option_tables/2,
            option_calls/2,
            option_registrations/2,
            swipl_source/2,
            option_reader/3,
            or_default_number/2
          ]).

:- use_module(library(process)).

%% ---- the sources ---------------------------------------------------------------

%% the pinned release: the oracle's swipl
swipl_src_tag('V9.0.4').

%% a file of swipl's src/, from the cache, fetched the first time:
%% $REASON_SWIPL_SRC, else $HOME/.cache/reasoning/swipl-9.0.4
swipl_source(Rel, Text) :-
    swipl_src_dir(Dir),
    atomic_list_concat([Dir, '/', Rel], Path),
    (   exists_file(Path)
    ->  true
    ;   swipl_src_tag(Tag),
        file_directory_name(Path, PD),
        format(atom(Url), 'https://raw.githubusercontent.com/SWI-Prolog/swipl-devel/~w/src/~w', [Tag, Rel]),
        format(atom(Cmd), 'mkdir -p ''~w'' && curl -s -f -o ''~w.part'' ''~w'' && mv ''~w.part'' ''~w''',
               [PD, Path, Url, Path, Path]),
        proc_run(Cmd, 120000, _, Exit),
        Exit =:= 0
    ),
    read_file_to_codes(Path, Cs),
    atom_codes(Text, Cs).

swipl_src_dir(Dir) :-
    (   getenv('REASON_SWIPL_SRC', D0), D0 \== ''
    ->  Dir = D0
    ;   getenv('HOME', H)
    ->  atom_concat(H, '/.cache/reasoning/swipl-9.0.4', Dir)
    ;   Dir = '.cache/reasoning/swipl-9.0.4'
    ).

%% the texts of the sources: a text as it is, a path read
source_texts([], []).
source_texts([S|Ss], [T|Ts]) :-
    (   sub_atom(S, _, _, _, '\n') -> T = S
    ;   sub_atom(S, 0, 1, _, '/'), exists_file(S) -> read_file_to_codes(S, Cs), atom_codes(T, Cs)
    ;   sub_atom(S, _, _, 0, '.c') -> swipl_source(S, T)
    ;   T = S
    ),
    source_texts(Ss, Ts).

%% ---- the spec -------------------------------------------------------------------

option_spec(Sources, Name/Arity, spec(Name/Arity, OptType, Flags, Opts)) :-
    source_texts(Sources, Texts),
    atomic_list_concat(Texts, '\n', All),
    option_registrations(All, Regs),
    memberchk(Name/Arity-Fn, Regs),
    option_calls(All, Calls),
    memberchk(call(Fn, Table, OptType, Flags, Vars), Calls),
    option_tables(All, Tables),
    memberchk(table(Table, TOpts), Tables),
    findall(opt(O, K, Inf, V, D),
            ( nth1(I, TOpts, opt(O, K, Inf)),
              (   nth1(I, Vars, V-D) -> true ; V = none, D = none ) ),
            Opts).

%% ---- the tables -----------------------------------------------------------------

option_tables(Text, Tables) :-
    findall(table(N, Os),
            ( sub_atom(Text, B, _, _, 'PL_option_t '),
              sub_atom(Text, B, _, 0, From),
              atom_concat('PL_option_t ', R0, From),
              opt_name(R0, N, R1),
              opt_skip_ws(R1, R2),
              sub_atom(R2, 0, 2, _, '[]'),
              once(sub_atom(R2, EB, _, _, '};')),
              sub_atom(R2, 0, EB, _, Body),
              opt_entries(Body, Os) ),
            Tables).

%% the entries of a table's body: { ATOM_x, OPT_T|OPT_F }, up to NULL_ATOM
opt_entries(Body, Os) :-
    opt_strip_comments(Body, B1),
    atomic_list_concat(Parts, '{', B1),
    findall(opt(O, K, Inf),
            ( member(P, Parts),
              once(sub_atom(P, E, _, _, '}')),
              sub_atom(P, 0, E, _, In),
              atomic_list_concat([A0, T0], ',', In),
              opt_trim(A0, A), atom_concat('ATOM_', O, A),
              opt_trim(T0, T),
              atomic_list_concat(Fs, '|', T),
              maplist(opt_trim, Fs, Fs1),
              once(( member(F, Fs1), opt_kind(F, K) )),
              ( memberchk('OPT_INF', Fs1) -> Inf = true ; Inf = false ) ),
            Os).

opt_kind('OPT_BOOL', bool).
opt_kind('OPT_INT', int).
opt_kind('OPT_INT64', int64).
opt_kind('OPT_UINT64', uint64).
opt_kind('OPT_SIZE', size).
opt_kind('OPT_DOUBLE', double).
opt_kind('OPT_STRING', string).
opt_kind('OPT_ATOM', atom).
opt_kind('OPT_TERM', term).
opt_kind('OPT_LOCALE', locale).

%% ---- the calls ------------------------------------------------------------------

%% each PL_scan_options(List, Flags, "type", Table, &v, ...) and the C
%% function it stands in, with each variable's initializer there
option_calls(Text, Calls) :-
    opt_strip_comments(Text, T),
    findall(call(Fn, Table, OptType, Flags, VDs),
            ( sub_atom(T, B, _, _, 'PL_scan_options('),
              S is B + 16,
              sub_atom(T, S, _, 0, Rest),
              opt_args(Rest, Args),
              Args = [_, F0, Q0, Table0|Vs0],
              opt_trim(Q0, Q), atom_concat('"', Q1, Q), atom_concat(OptType, '"', Q1),
              opt_trim(Table0, Table),
              opt_flags(F0, Flags),
              sub_atom(T, 0, B, _, Before),
              opt_function(Before, Fn, FnText),
              findall(V-D, ( member(V0, Vs0), opt_trim(V0, V1), atom_concat('&', V, V1),
                             opt_default(FnText, V, D) ), VDs) ),
            Calls).

opt_flags(F0, Flags) :-
    opt_trim(F0, F),
    (   sub_atom(F, _, _, _, 'OPT_ALL') -> Flags = [all] ; Flags = [] ).

%% the arguments of a call, its text after the bracket: split at the
%% commas no bracket holds, up to the bracket that closes it
opt_args(Rest, Args) :-
    atom_codes(Rest, Cs),
    opt_args_(Cs, 0, [], [], Args).

opt_args_([], _, _, _, []).
opt_args_([C|Cs], D, Cur, Acc, Args) :-
    (   C == 0'), D =:= 0
    ->  reverse(Cur, R), atom_codes(A, R), reverse([A|Acc], Args)
    ;   C == 0',, D =:= 0
    ->  reverse(Cur, R), atom_codes(A, R), opt_args_(Cs, 0, [], [A|Acc], Args)
    ;   C == 0'( -> D1 is D + 1, opt_args_(Cs, D1, [C|Cur], Acc, Args)
    ;   C == 0') -> D1 is D - 1, opt_args_(Cs, D1, [C|Cur], Acc, Args)
    ;   opt_args_(Cs, D, [C|Cur], Acc, Args)
    ).

%% the function the text before a call ends in: its name, from the last
%% line that opens a definition at the margin (`name(' or PRED_IMPL(...)),
%% and its text from there
opt_function(Before, Fn, FnText) :-
    atomic_list_concat(Ls, '\n', Before),
    reverse(Ls, Rs),
    nth1(K, Rs, L),
    opt_def_line(L, Fn), !,
    length(Rs, NR), From is NR - K + 1,
    findall(X, ( nth1(J, Ls, X), J >= From ), FLs),
    atomic_list_concat(FLs, '\n', FnText).

opt_def_line(L, Fn) :-
    atom_codes(L, [C0|_]),
    code_type(C0, csymf),
    (   atom_concat('PRED_IMPL(', R, L)
    ->  atomic_list_concat([Q, A0, F0|_], ',', R),
        opt_trim(Q, Q1), atom_concat('"', Q2, Q1), atom_concat(N, '"', Q2),
        opt_trim(A0, A1), atom_number(A1, A),
        opt_trim(F0, F1), Fn = pred(N/A, F1)
    ;   sub_atom(L, E, _, _, '('), E > 0,
        sub_atom(L, 0, E, _, Fn),
        atom_codes(Fn, FCs), forall(member(X, FCs), code_type(X, csym)),
        \+ memberchk(Fn, [if, while, for, switch, return, sizeof])
    ).

%% a variable's initializer in a function's declarations: `x = V' up to
%% its `;' or `,'
opt_default(FnText, V, D) :-
    (   atom_codes(FnText, Cs), atom_codes(V, VCs),
        opt_decl(Cs, VCs, DCs)
    ->  atom_codes(D0, DCs), opt_trim(D0, D)
    ;   D = none
    ).

opt_decl(Cs, VCs, DCs) :-
    append(_, [P|Rest], Cs),
    \+ opt_csym(P),
    append(VCs, After, Rest),
    After = [N|_], \+ opt_csym(N),
    opt_ws(After, [0'=|A1]),
    A1 \= [0'=|_],
    opt_upto(A1, DCs), !.

opt_csym(C) :- code_type(C, csym).

opt_ws([C|Cs], R) :- ( code_type(C, space) -> opt_ws(Cs, R) ; R = [C|Cs] ).

opt_upto([], []).
opt_upto([C|Cs], R) :-
    (   ( C == 0'; ; C == 0', ; C == 0') ) -> R = [] ; R = [C|R1], opt_upto(Cs, R1) ).

%% ---- the registrations ----------------------------------------------------------

%% FRG("name", arity, function, flags) and PRED_IMPL("name", arity, f,
%% flags) (whose function the calls name pred(Name/Arity, f))
option_registrations(Text, Regs) :-
    findall(N/A-Fn,
            ( sub_atom(Text, B, _, _, 'FRG("'), S is B + 4,
              sub_atom(Text, S, _, 0, R),
              atomic_list_concat([Q, A0, F0|_], ',', R),
              atom_concat('"', Q1, Q), once(sub_atom(Q1, E, _, _, '"')),
              sub_atom(Q1, 0, E, _, N),
              opt_trim(A0, A1), atom_number(A1, A),
              opt_trim(F0, Fn) ),
            Rs1),
    findall(N/A-pred(N/A, F),
            ( sub_atom(Text, B, _, _, 'PRED_IMPL("'), S is B + 10,
              sub_atom(Text, S, _, 0, R),
              atomic_list_concat([Q, A0, F0|_], ',', R),
              atom_concat('"', Q1, Q), once(sub_atom(Q1, E, _, _, '"')),
              sub_atom(Q1, 0, E, _, N),
              opt_trim(A0, A1), atom_number(A1, A),
              opt_trim(F0, F) ),
            Rs2),
    append(Rs1, Rs2, Regs).

%% ---- text ------------------------------------------------------------------------

opt_name(T, N, Rest) :-
    atom_codes(T, Cs),
    opt_take_csym(Cs, NCs, RCs),
    NCs \== [],
    atom_codes(N, NCs), atom_codes(Rest, RCs).

opt_take_csym([C|Cs], [C|N], R) :- code_type(C, csym), !, opt_take_csym(Cs, N, R).
opt_take_csym(Cs, [], Cs).

opt_skip_ws(T, R) :- atom_codes(T, Cs), opt_ws(Cs, RCs), atom_codes(R, RCs).

opt_trim(A, T) :-
    split_string(A, '', ' \t\r\n', [S]),
    atom_string(T, S).

%% the text with its /* */ comments taken out, each a space
opt_strip_comments(T, S) :-
    atom_codes(T, Cs),
    opt_strip(Cs, SCs),
    atom_codes(S, SCs).

opt_strip([], []).
opt_strip([0'/, 0'*|Cs], [0' |R]) :- !, opt_strip_end(Cs, Rest), opt_strip(Rest, R).
opt_strip([C|Cs], [C|R]) :- opt_strip(Cs, R).

opt_strip_end([], []).
opt_strip_end([0'*, 0'/|Cs], Cs) :- !.
opt_strip_end([_|Cs], R) :- opt_strip_end(Cs, R).

%% ---- the writer: a Cicili option reader ---------------------------------------
%%
%%     option_reader(+Spec, +Prefix, -Text)
%%
%% The Cicili of a loadable module that reads Spec's options as
%% PL_scan_options() reads them (vscan_options() and get_optval() in
%% pl-option.c), its names begun with Prefix: a struct PREFIX_opts, a
%% member has_O and the value O for each option (an atom's text as
%% O_name too), PREFIX_opts_init/1 with the C defaults that are numbers,
%% the value readers of the kinds the table uses, and
%% PREFIX_options(e, List, o), which answers as a module's predicate does
%% (1, or the error's answer). The kinds written: bool, size (OPT_INF's
%% inf and infinite), int64, atom and term; any other refuses the table,
%% error(option_kind(Kind), _), where no SDK function raises its errors.
%% Not swipl's: the iso flag's domain_error for an option the table does
%% not name is not raised (OPT_ALL's is), and a dict of options is not read.

option_reader(spec(N/A, OptType, Flags, Opts), P, Text) :-
    forall(member(opt(_, K, _, _, _), Opts),
           (   memberchk(K, [bool, size, int64, atom, term]) -> true
           ;   throw(error(option_kind(K), context(option_reader/3, _)))
           )),
    findall(K, member(opt(_, K, _, _, _), Opts), Ks0), sort(Ks0, Ks),
    ( member(opt(_, size, true, _, _), Opts) -> Inf = true ; Inf = false ),
    or_doc(N/A, OptType, Flags, Doc),
    or_struct(P, Opts, Struct),
    or_init(P, Opts, Init),
    findall(R, ( member(K, Ks), or_value_reader(P, K, Inf, R) ), Rs),
    or_list_helpers(P, Helpers),
    or_walk(P, OptType, Flags, Opts, Walk),
    atomic_list_concat([Doc, Struct, Init|Rs], '\n', T1),
    atomic_list_concat([T1, Helpers, Walk], '\n', Text).

or_doc(N/A, OptType, Flags, Doc) :-
    (   memberchk(all, Flags)
    ->  format(atom(U), 'domain_error(~w, E)', [OptType])
    ;   U = 'passed by'
    ),
    format(atom(Doc),
'  ;;; ~w/~w''s options, read as swipl 9.0.4''s PL_scan_options() reads
  ;;; them (pl-option.c), written by the reasoning from swipl''s option
  ;;; table (library(reasoning/coding/repo/options)): a list, each element
  ;;; `Name(Value)'', `Name = Value'', or a boolean''s bare `Name'' (true).
  ;;; An unbound element is instantiation_error; a term of two arguments or
  ;;; more that is no `='', a number, a bare name that is no boolean option,
  ;;; and `N = V'' whose N is no atom are type_error(option, E); an option
  ;;; the table does not name is ~w; a list that ends in no [] is
  ;;; type_error(list, Tail), an unbound end instantiation_error, and a
  ;;; cyclic one type_error(list, Options) at its 1001st element. The last
  ;;; of an option given twice stands; has_O says O was given.~n', [N, A, U]).

%% the struct: has_O and O for each option, O_name for an atom's text
or_struct(P, Opts, S) :-
    findall(L, ( member(opt(O, K, _, _, _), Opts), or_members(O, K, L) ), Ls),
    atomic_list_concat(Ls, '\n', LT),
    format(atom(S), '  (struct ~w_opts~n~w)~n', [P, LT]).

or_members(O, K, L) :-
    or_ctype(K, T),
    (   K == atom
    ->  format(atom(L), '    (member int has_~w)~n    (member ~w ~w)~n    (member const char * ~w_name)', [O, T, O, O])
    ;   format(atom(L), '    (member int has_~w)~n    (member ~w ~w)', [O, T, O])
    ).

or_ctype(bool, int).
or_ctype(size, size_t).
or_ctype(int64, i64).
or_ctype(atom, size_t).
or_ctype(term, size_t).

%% the defaults: C's initializer where it is a number (FALSE 0, TRUE 1);
%% anything else, and a term's or an atom's, is 0 with has_O 0
or_init(P, Opts, S) :-
    findall(L, ( member(opt(O, K, _, _, D), Opts), K \== atom, K \== term,
                 or_default_number(D, V), V =\= 0,
                 format(atom(L), '~n        (set (-> o ~w) ~w)', [O, V]) ), Ls),
    atomic_list_concat(Ls, LT),
    format(atom(S), '  (static)~n  (func ~w_opts_init ((~w_opts * o))~n        (memset o 0 (sizeof ~w_opts))~w)~n', [P, P, P, LT]).

or_default_number('FALSE', 0) :- !.
or_default_number('TRUE', 1) :- !.
or_default_number(D, V) :- atom(D), D \== none, catch(atom_number(D, V), _, fail), integer(V).

%% the value readers, as get_optval() reads each kind
or_value_reader(P, bool, _, R) :-
    format(atom(R),
'  ;;; a boolean as PL_get_bool_ex() reads it: true, on or 1, false, off or
  ;;; 0, else type_error(bool, V) (an unbound V instantiation_error)
  (static)
  (func ~w_opt_bool ((coco_engine * e) (size_t v) (int * out)) (out int)
        (let ((i64 n . 0) (const char * a . #''(coco_m_atom e v)))
          (if (!= a nil)
              (block
                (if (or (== 0 (strcmp a "true")) (== 0 (strcmp a "on")))
                    (block (set (cof out) 1) (return 1)))
                (if (or (== 0 (strcmp a "false")) (== 0 (strcmp a "off")))
                    (block (set (cof out) 0) (return 1)))))
          (if (and (coco_m_int e v (aof n)) (or (== n 0) (== n 1)))
              (block (set (cof out) (cast int n)) (return 1)))
          (return (coco_m_type_error e "bool" v))))~n', [P]).
or_value_reader(P, size, Inf, R) :-
    (   Inf == true
    ->  InfText = '
          (let ((const char * a . #''(coco_m_atom e v)))
            (if (and (!= a nil) (or (== 0 (strcmp a "inf")) (== 0 (strcmp a "infinite"))))
                (block (set (cof out) (cast size_t -1)) (return 1))))',
        InfDoc = '; under OPT_INF inf and infinite the largest size'
    ;   InfText = '', InfDoc = ''
    ),
    format(atom(R),
'  ;;; a size as PL_get_size_ex() reads it: an integer of 0 or more, a
  ;;; negative one domain_error(not_less_than_zero, V), anything else
  ;;; type_error(integer, V)~w
  (static)
  (func ~w_opt_size ((coco_engine * e) (size_t v) (int inf) (size_t * out)) (out int)
        (let ((i64 n . 0))~w
          (if (not (coco_m_int e v (aof n)))
              (return (coco_m_type_error e "integer" v)))
          (if (< n 0)
              (return (coco_m_domain_error e "not_less_than_zero" v)))
          (set (cof out) (cast size_t n))
          (return 1)))~n', [InfDoc, P, InfText]).
or_value_reader(P, int64, _, R) :-
    format(atom(R),
'  ;;; a 64-bit integer as PL_get_int64_ex() reads it, else
  ;;; type_error(integer, V)
  (static)
  (func ~w_opt_int64 ((coco_engine * e) (size_t v) (i64 * out)) (out int)
        (if (not (coco_m_int e v out))
            (return (coco_m_type_error e "integer" v)))
        (return 1))~n', [P]).
or_value_reader(P, atom, _, R) :-
    format(atom(R),
'  ;;; an atom as PL_get_atom_ex() reads it, else type_error(atom, V)
  (static)
  (func ~w_opt_atom ((coco_engine * e) (size_t v) (const char ** out)) (out int)
        (if (not (coco_m_is_atom e v))
            (return (coco_m_type_error e "atom" v)))
        (set (cof out) (coco_m_atom e v))
        (return 1))~n', [P]).
or_value_reader(_, term, _, '').

%% the list's cells, its end and a cycle in it
or_list_helpers(P, S) :-
    format(atom(S),
'  ;;; a list cell: cocolog''s list is ''.''/2
  (static)
  (func ~w_is_cons ((coco_engine * e) (size_t t)) (out int)
        (let ((u32 ar . 0) (const char * nm . #''(coco_m_functor e t (aof ar))))
          (return (and (!= nm nil) (== ar 2) (== 0 (strcmp nm "."))))))

  ;;; the list''s end, as PL_get_nil(): [] and not the atom ''[]''
  (static)
  (func ~w_is_nil ((coco_engine * e) (size_t t)) (out int)
        (let ((size_t n . 1))
          (return (and (coco_m_list_length e t (aof n)) (== n 0)))))

  ;;; a list whose cells come round again (Floyd''s two walkers)
  (static)
  (func ~w_list_cyclic ((coco_engine * e) (size_t t)) (out int)
        (let ((size_t slow . t) (size_t fast . t))
          (while 1
            (if (not (~w_is_cons e fast)) (return 0))
            (set fast (coco_m_arg e fast 1))
            (if (not (~w_is_cons e fast)) (return 0))
            (set fast (coco_m_arg e fast 1))
            (set slow (coco_m_arg e slow 1))
            (if (== slow fast) (return 1)))
          (return 0)))~n', [P, P, P, P, P]).

%% the walk, vscan_options()'s
or_walk(P, OptType, Flags, Opts, S) :-
    or_locals(Opts, Locals),
    findall(B, ( member(opt(O, K, Inf, _, _), Opts), or_branch(P, O, K, Inf, B) ), Bs),
    atomic_list_concat(Bs, '\n', BT),
    (   memberchk(all, Flags)
    ->  format(atom(Unknown), '              (#t (block (if imp (return (coco_m_type_error e "option" h)))~n                       (return (coco_m_domain_error e "~w" h))))))', [OptType])
    ;   Unknown = '              (#t (if imp (return (coco_m_type_error e "option" h))))))'
    ),
    format(atom(S),
'  ;;; the options of List into o, as vscan_options() walks them
  (static)
  (func ~w_options ((coco_engine * e) (size_t t) (~w_opts * o)) (out int)
        (let ((size_t l . t) (size_t h . 0) (size_t v . 0) (size_t cnt . 0)
              (const char * nm . nil) (u32 ar . 0) (int imp . 0)~w)
          (~w_opts_init o)
          (while (~w_is_cons e l)
            (set h (coco_m_arg e l 0))
            (set l (coco_m_arg e l 1))
            (set cnt (+ cnt 1))
            (if (and (== cnt 1001) (~w_list_cyclic e l))
                (return (coco_m_type_error e "list" t)))
            (set imp 0)
            (set v 0)
            (set nm (coco_m_functor e h (aof ar)))
            (if (== nm nil)
                (if (coco_m_is_var e h)
                    (return (coco_m_instantiation_error e))
                  (return (coco_m_type_error e "option" h))))
            (cond
              ((and (== ar 2) (== 0 (strcmp nm "=")))
               (block
                 (set nm (coco_m_atom e (coco_m_arg e h 0)))
                 (if (== nm nil) (return (coco_m_type_error e "option" h)))
                 (set v (coco_m_arg e h 1))))
              ((== ar 1) (set v (coco_m_arg e h 0)))
              ((== ar 0) (set imp 1))
              (#t (return (coco_m_type_error e "option" h))))
            (cond
~w
~w
          (if (~w_is_nil e l) (return 1))
          (return (coco_m_type_error e "list" l))))~n', [P, P, Locals, P, P, P, BT, Unknown, P]).

or_branch(P, O, bool, _, B) :-
    format(atom(B),
'              ((== 0 (strcmp nm "~w"))
               (block
                 (set b 1)
                 (if (not imp)
                     (block
                       (set rc (~w_opt_bool e v (aof b)))
                       (if (!= rc 1) (return rc))))
                 (set (-> o has_~w) 1)
                 (set (-> o ~w) b)))', [O, P, O, O]).
or_branch(P, O, size, Inf, B) :-
    ( Inf == true -> I = 1 ; I = 0 ),
    format(atom(B),
'              ((== 0 (strcmp nm "~w"))
               (block
                 (if imp (return (coco_m_type_error e "option" h)))
                 (set rc (~w_opt_size e v ~w (aof sz)))
                 (if (!= rc 1) (return rc))
                 (set (-> o has_~w) 1)
                 (set (-> o ~w) sz)))', [O, P, I, O, O]).
or_branch(P, O, int64, _, B) :-
    format(atom(B),
'              ((== 0 (strcmp nm "~w"))
               (block
                 (if imp (return (coco_m_type_error e "option" h)))
                 (set rc (~w_opt_int64 e v (aof n64)))
                 (if (!= rc 1) (return rc))
                 (set (-> o has_~w) 1)
                 (set (-> o ~w) n64)))', [O, P, O, O]).
or_branch(P, O, atom, _, B) :-
    format(atom(B),
'              ((== 0 (strcmp nm "~w"))
               (block
                 (if imp (return (coco_m_type_error e "option" h)))
                 (set rc (~w_opt_atom e v (aof an)))
                 (if (!= rc 1) (return rc))
                 (set (-> o has_~w) 1)
                 (set (-> o ~w) v)
                 (set (-> o ~w_name) an)))', [O, P, O, O, O]).
or_branch(_, O, term, _, B) :-
    format(atom(B),
'              ((== 0 (strcmp nm "~w"))
               (block
                 (if imp (return (coco_m_type_error e "option" h)))
                 (set (-> o has_~w) 1)
                 (set (-> o ~w) v)))', [O, O, O]).

%% the walk's locals for the kinds the table uses: a reader's answer, and
%% the value each reader gives
or_locals(Opts, Locals) :-
    findall(K, member(opt(_, K, _, _, _), Opts), Ks),
    findall(L, ( member(K-L, [bool-' (int rc . 1) (int b . 0)', size-' (size_t sz . 0)',
                              int64-' (i64 n64 . 0)', atom-' (const char * an . nil)']),
                 memberchk(K, Ks) ), Ls0),
    (   ( memberchk(size, Ks) ; memberchk(int64, Ks) ; memberchk(atom, Ks) ), \+ memberchk(bool, Ks)
    ->  Ls = [' (int rc . 1)'|Ls0]
    ;   Ls = Ls0
    ),
    atomic_list_concat(Ls, Locals).


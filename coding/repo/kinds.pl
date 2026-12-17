%% library(reasoning/coding/repo/kinds) -- the kinds of change that recur,
%% their writers (2.31.1; REPOSITORY-PLAN.md, stage 5).
%%
%% A kind is a transformation: what the repository must hold before it,
%% the parts a writer makes (rows, tables, code read from a reference),
%% and the part left to the model. The loop applies the writers to the
%% base in a step of its own (`written', a branch loop/TASK/0) before its
%% first attempt, tells the model what they wrote, and counts their lines
%% as the reasoning's.
%%
%% The first kind, option_list(Name/Arity, Module, Prefix, Sources): a
%% loadable module's predicate that takes an option list as swipl's
%% does. Its writers:
%%
%%   - the option reader from swipl's table, read from Sources (swipl's
%%     src/ files, options:option_spec/3), made a program of the IR
%%     (option_ir:option_ir/2) and written by the Cicili writer
%%     (coding/compiler/cicili.pl) since 2.33.0, through 2.32 by
%%     options:option_reader/3's text, put
%%     in modules/MODULE/MODULE.cicili before the leading comment of the
%%     module's first function (the reader calls the SDK alone; Cicili
%%     wants a definition before its first use);
%%   - the predicate's row in the module's predicate table, ("Name" Arity
%%     Prefix), after its sibling's row;
%%   - where swipl's predicate is a system predicate, its row of
%%     *error-contexts* (lib/solve.cicili), after the table's last row of
%%     a name that shares the predicate's first word, unless it is there.
%%
%%   - (2.31.4) the row of lib/autoload.cicili, by the repository's own
%%     generator (tools/autoload/tables.pl) run with the base's binary, so
%%     a first call of the predicate loads its module;
%%   - (2.31.4) an SDK raiser the specification needs and the SDK lacks:
%%     where a goal's answer is error(KIND(Culprit)) for a KIND whose one
%%     argument is the culprit (uninstantiation_error), coco_m_KIND(e,
%%     culprit) in lib/module.cicili (declared and defined, after the
%%     permission error's, over the module seam's coco_m_raise) and
%%     declared in lib/sdk.cicili.
%%
%% Left to the model: Prefix's C function, the predicate's start, which
%% the row names and which reads the options with PREFIX_options/3.
%%
%%     kind_write(+Kind, +Worktree, -Parts)
%%     kind_write(+Kind, +Worktree, +Answers, -Parts)
%%         applies the writers; Parts a list of part(What, File, Lines);
%%         Answers the specification's required answers, as text
%%     kind_reader_insert(+ModText, +Name/Arity, +Reader, -ModText2)
%%     kind_row_insert(+ModText, +Name/Arity, +Prefix, -ModText2)
%%     kind_ectx_insert(+SolveText, +Name/Arity, -SolveText2)
%%     kind_prompt(+Kind, +Parts, +Worktree, -Text)
%%         what the model is told the writers wrote
%%
%% (2.36.0) Where the loop asks the model facts alone (knowledge(facts)),
%% the predicate's start is the reasoning's too: kind_swipl_function/4
%% finds swipl's C function of the predicate, kind_rows/3 the module's
%% predicates (the program's hosts), kind_sibling_text/3 the sibling's
%% text for the knowledge prompt, kind_sdk_decls/2 the target SDK's
%% declarations, and kind_program_insert/4 puts the written program
%% before the module's dispatcher; kind_write/5's no_reader leaves the
%% reader to that program.

:- module(kinds,
          [ kind_write/3,
            kind_write/4,
            kind_raiser_insert/4,
            kind_reader_insert/4,
            kind_row_insert/4,
            kind_ectx_insert/3,
            kind_ectx_insert_row/4,
            kind_swipl_system/1,
            kind_prompt/4,
            kind_reader/3,
            kind_places/3,
            kind_message/3,
            kind_write/5,
            kind_swipl_function/4,
            kind_rows/3,
            kind_sibling_text/3,
            kind_program_insert/4,
            kind_sdk_decls/2,
            kind_swipl_unit/4
          ]).
:- use_module(library(reasoning/coding/repo/c_facts)).
:- use_module(library(reasoning/coding/repo/swipl_ir)).
:- use_module(library(reasoning/coding/repo/library_kind)).

:- use_module(library(process)).
:- use_module(library(reasoning/coding/repo/options)).
:- use_module(library(reasoning/coding/repo/option_ir)).
:- use_module(library(reasoning/coding/compiler/cicili)).
:- use_module(library(reasoning/coding/repo/c_reader)).

%% the reader a kind writes
kind_reader(option_list(N/A, _, P, Srcs), Spec, Reader) :-
    option_spec(Srcs, N/A, Spec),
    %% through the IR since 2.33.0: swipl's table, the reader as a program
    %% of the IR (option_ir/2), written by the Cicili writer
    option_ir(Spec, Program),
    atom_concat(P, '_', Prefix),
    program_cicili(Program, [prefix(Prefix)], Reader).

kind_write(K, W, Parts) :-
    kind_write(K, W, [], Parts).

kind_write(K, W, Answers, Parts) :-
    kind_write(K, W, Answers, [], Parts).

%% kind_write(+Kind, +Worktree, +Answers, +Options, -Parts): Options
%% no_reader where the predicate's program, written later from the facts
%% (2.36.0), holds the reader
%% (2.42.0) swipl's foreign predicates of one state: the whole change is
%% the attempt's (system_kind.pl), as it reads the facts it may lack
kind_write(system(_, _, _), _, _, _, []) :- !.
kind_write(library(Name, Src), W, _, _, Parts) :- !,
    lk_write(Name, Src, W, Parts).
kind_write(K, W, Answers, Options, Parts) :-
    kind_write_main(K, W, Options, Parts0),
    kind_write_autoload(K, W, Parts1),
    kind_write_raisers(Answers, W, Parts2),
    append([Parts0, Parts1, Parts2], Parts).

kind_write_main(K, W, Options, Parts) :-
    K = option_list(N/A, M, P, _),
    atomic_list_concat(['modules/', M, '/', M, '.cicili'], MF),
    kind_read(W, MF, T0),
    (   memberchk(no_reader, Options)
    ->  T1 = T0, RParts = []
    ;   kind_reader(K, _, Reader),
        kind_reader_insert(T0, N/A, Reader, T1),
        kind_lines(Reader, RL),
        RParts = [part(reader(P), MF, RL)]
    ),
    kind_row_insert(T1, N/A, P, T2),
    kind_write_file(W, MF, T2),
    append(RParts, [part(row(N/A, P), MF, 1)], Parts0),
    (   kind_swipl_system(N/A)
    ->  SF = 'lib/solve.cicili',
        kind_read(W, SF, S0),
        (   kind_ectx_insert(S0, N/A, S1)
        ->  kind_write_file(W, SF, S1),
            append(Parts0, [part(error_context(N/A), SF, 1)], Parts)
        ;   Parts = Parts0
        )
    ;   Parts = Parts0
    ).

%% ---- the autoload row (2.31.4) ---------------------------------------------------

%% the repository's generator run again with the base's binary: where it
%% writes another table (the module is one it reads and the row is new),
%% the table is replaced and the part is said
kind_write_autoload(option_list(N/A, _, _, _), W, Parts) :-
    atomic_list_concat([W, '/tools/autoload/tables.pl'], Gen),
    atomic_list_concat([W, '/cocolog'], Bin),
    exists_file(Gen), exists_file(Bin),
    format(atom(Cmd), 'cd ''~w'' && ./cocolog -q --local run tools/cocolint/clauses.pl tools/cocolint/build.pl tools/autoload/tables.pl at_main', [W]),
    proc_run(Cmd, 600000, Out, 0),
    atom_codes(New, Out),
    sub_atom(New, _, _, _, '(DEFPARAMETER'),
    kind_read(W, 'lib/autoload.cicili', Old),
    New \== Old,
    format(atom(Row), '("~w" ~w ', [N, A]),
    sub_atom(New, _, _, _, Row), \+ sub_atom(Old, _, _, _, Row), !,
    kind_write_file(W, 'lib/autoload.cicili', New),
    Parts = [part(autoload(N/A), 'lib/autoload.cicili', 1)].
kind_write_autoload(_, _, []).

%% ---- an SDK raiser the specification needs (2.31.4) ----------------------------

%% the errors of one argument, that argument the culprit
kind_culprit_error(uninstantiation_error).

kind_write_raisers(Answers, W, Parts) :-
    findall(Kd, ( member(Ans, Answers), kind_answer_error(Ans, Kd), kind_culprit_error(Kd) ), Ks0),
    sort(Ks0, Ks),
    foldl(kind_write_raiser(W), Ks, [], Parts).

kind_write_raiser(W, Kd, P0, P) :-
    kind_read(W, 'lib/module.cicili', M0),
    kind_read(W, 'lib/sdk.cicili', S0),
    (   kind_raiser_insert(Kd, M0-S0, M1-S1, Lines)
    ->  kind_write_file(W, 'lib/module.cicili', M1),
        kind_write_file(W, 'lib/sdk.cicili', S1),
        append(P0, [part(raiser(Kd), 'lib/module.cicili', Lines), part(raiser_decl(Kd), 'lib/sdk.cicili', 1)], P)
    ;   P = P0
    ).

%% the formal of an answer error(F), or of an answer whose findall's
%% list holds one (error(F, _) caught)
kind_answer_error(Ans, Kd) :-
    catch(term_to_atom(T, Ans), _, fail),
    (   T = error(F) -> true
    ;   T = answers([findall(_, _, L)], _), member(F, L)
    ),
    compound(F), functor(F, Kd, 1).

%% the raiser: its declaration after the permission error's in the
%% module's declarations and in the SDK's, its definition after the
%% permission error's; none where the SDK has it
kind_raiser_insert(Kd, M0-S0, M-S, Lines) :-
    format(atom(Fn), 'coco_m_~w', [Kd]),
    atomic_list_concat(['(func ', Fn, ' '], FnP),
    \+ sub_atom(S0, _, _, _, FnP),
    \+ sub_atom(M0, _, _, _, FnP),
    format(atom(Decl), '  ;;; ~w(Culprit) (written by the reasoning''s kind: the error a\n  ;;; module raises when Culprit had to be otherwise)\n  (decl) (func ~w ((coco_engine * e) (size_t culprit)) (out int))\n', [Kd, Fn]),
    format(atom(Def), '  (func ~w ((coco_engine * e) (size_t culprit)) (out int)\n        (let ((coco_machine * m . #''(-> e m)) (size_t args [1]))\n          (set (nth 0 args) culprit)\n          (return (coco_m_raise e (coco_make m "~w" 1 args)))))\n\n', [Fn, Kd]),
    format(atom(SDecl), '(decl) (func ~w ((coco_engine * e) (size_t culprit)) (out int))\n', [Fn]),
    kind_after_decl(M0, '  (decl) (func coco_m_permission_error (', Decl, M1),
    kind_after_def(M1, '  (func coco_m_permission_error (', Def, M),
    kind_after_decl(S0, '(decl) (func coco_m_permission_error (', SDecl, S),
    kind_lines(Decl, L1), kind_lines(Def, L2), Lines is L1 + L2 - 3.

%% TEXT after the declaration that begins with HEAD: after the line that
%% ends it, `(out int))'
kind_after_decl(T0, Head, Text, T) :-
    sub_atom(T0, B, _, _, Head), !,
    sub_atom(T0, B, _, 0, R0),
    sub_atom(R0, E, _, _, '(out int))\n'), !,
    P is B + E + 11,
    sub_atom(T0, 0, P, _, Pre), sub_atom(T0, P, _, 0, Post),
    atomic_list_concat([Pre, Text, Post], T).

%% TEXT after the definition that begins with HEAD: after the blank line
%% that ends it
kind_after_def(T0, Head, Text, T) :-
    sub_atom(T0, B, _, _, Head), !,
    sub_atom(T0, B, _, 0, R0),
    sub_atom(R0, E, _, _, '\n\n'), !,
    P is B + E + 2,
    sub_atom(T0, 0, P, _, Pre), sub_atom(T0, P, _, 0, Post),
    atomic_list_concat([Pre, Text, Post], T).

%% ---- the reader's place ---------------------------------------------------------

%% before the leading comment of the module's first function: the reader
%% calls the SDK alone, and Cicili wants a function defined before its
%% first use, which the predicate's start, the model's, may put anywhere
%% (2.31.1: put before the sibling's function, it stood after the start's
%% helper that called it, and the build stopped at `unknown symbol')
kind_reader_insert(T0, _, Reader, T) :-
    atomic_list_concat(Ls, '\n', T0),
    nth1(I, Ls, L), kind_trim(L, TL),
    ( sub_atom(TL, 0, _, _, '(func ') ; sub_atom(TL, 0, _, _, '(static) (func ') ),
    \+ sub_atom(L, _, _, _, '(decl)'), !,
    (   I > 1, I1 is I - 1, nth1(I1, Ls, LA), kind_trim(LA, TA),
        ( TA == '(static)' ; TA == '(weak)' ; TA == '(inline)' )
    ->  kind_lead_start(Ls, I1, I0)
    ;   kind_lead_start(Ls, I, I0)
    ),
    K is I0 - 1, length(Pre, K), append(Pre, Post, Ls),
    atomic_list_concat(RLs, '\n', Reader),
    append([Pre, RLs, [''], Post], Ls2),
    atomic_list_concat(Ls2, '\n', T).

%% the first line of a definition's leading block: the `;;;' comments and
%% the attribute lines right above it
kind_lead_start(Ls, I, I0) :-
    J is I - 1,
    (   J >= 1, nth1(J, Ls, L), kind_trim(L, T),
        ( sub_atom(T, 0, 3, _, ';;;') ; T == '(static)' ; T == '(weak)' ; T == '(inline)' )
    ->  kind_lead_start(Ls, J, I0)
    ;   I0 = I
    ).

%% the C function of a row of the predicate's name and another arity
kind_sibling_fn(Ls, N/A, Fn) :-
    format(atom(Q), '("~w"', [N]),
    member(L, Ls), kind_trim(L, T), sub_atom(T, B, _, _, Q),
    S is B + 0, sub_atom(T, S, _, 0, R0),
    atom_concat(Q, R1, R0),
    split_string(R1, " )", " )", Ws0), exclude([X]>>string_length(X, 0), Ws0, [AS, FS|_]),
    number_string(A2, AS), A2 =\= A,
    atom_string(Fn, FS), !.

%% ---- the row ---------------------------------------------------------------------

%% ("Name" Arity Prefix) after the sibling's row, its spacing
kind_row_insert(T0, N/A, P, T) :-
    atomic_list_concat(Ls, '\n', T0),
    format(atom(Q), '("~w"', [N]),
    nth1(I, Ls, L), sub_atom(L, B, _, _, Q), !,
    sub_atom(L, B, _, 0, R0),
    (   sub_atom(R0, QE, _, _, '"'), QE > 1 -> true ; QE = 0 ),
    QL is QE + 1, sub_atom(R0, 0, QL, _, NameQ),
    sub_atom(R0, QL, _, 0, R1), atom_codes(R1, R1Cs),
    kind_spaces(R1Cs, Sp), length(Sp, NSp),
    (   sub_atom(L, 0, B, _, Lead0), sub_atom(Lead0, _, 2, 0, '\'(')
    ->  B2 is B - 2, length(SpL, B2), maplist(=(0' ), SpL), atom_codes(Pad0, SpL),
        atom_concat(Pad0, '  ', Pad)
    ;   sub_atom(L, 0, B, _, Pad)
    ),
    length(SpN, NSp), maplist(=(0' ), SpN), atom_codes(SpA, SpN),
    format(atom(Row), '~w~w~w~w ~w)', [Pad, NameQ, SpA, A, P]),
    I1 is I, length(Pre, I1), append(Pre, Post, Ls),
    append([Pre, [Row], Post], Ls2),
    atomic_list_concat(Ls2, '\n', T).

kind_spaces([0' |Cs], [0' |S]) :- !, kind_spaces(Cs, S).
kind_spaces(_, []).

%% ---- the error context ---------------------------------------------------------

%% ("Name" Arity) in *error-contexts*, after the table's last row of a
%% name that shares the predicate's first word; fails where it is there
kind_ectx_insert(T0, N/A, T) :-
    format(atom(Row), '("~w" ~w)', [N, A]),
    kind_ectx_insert_row(T0, N, Row, T).

%% (2.53.0) a row of *error-contexts* (Row its text) after the table's
%% last row of a name that shares the first word of N, or where none does
%% before the table's last line of rows (the one its brackets close);
%% fails where the row is there
kind_ectx_insert_row(T0, N, Row, T) :-
    atomic_list_concat(Ls, '\n', T0),
    nth1(I0, Ls, L0), sub_atom(L0, 0, _, _, '(DEFPARAMETER *error-contexts*'), !,
    kind_table_end(Ls, I0, IE),
    \+ ( between(I0, IE, J), nth1(J, Ls, LJ), sub_atom(LJ, _, _, _, Row) ),
    atomic_list_concat([W0|_], '_', N),
    format(atom(Q), '("~w_', [W0]),
    findall(J, ( between(I0, IE, J), nth1(J, Ls, LJ), sub_atom(LJ, _, _, _, Q) ), Js),
    (   Js \== [] -> last(Js, JL)
    ;   findall(J, ( between(I0, IE, J), nth1(J, Ls, LJ), sub_atom(LJ, _, _, _, '("') ), Rs),
        last(Rs, RL), JL is RL - 1
    ),
    nth1(JL, Ls, LL), atom_codes(LL, LCs), kind_spaces(LCs, Ind), atom_codes(IndA, Ind),
    atom_concat(IndA, Row, NewL),
    length(Pre, JL), append(Pre, Post, Ls),
    append([Pre, [NewL], Post], Ls2),
    atomic_list_concat(Ls2, '\n', T).

%% the table's last line: the next line at the margin that opens a form
kind_table_end(Ls, I0, IE) :-
    length(Ls, NL),
    (   between(I0, NL, J), J > I0, nth1(J, Ls, L), sub_atom(L, 0, 1, _, '(')
    ->  IE is J - 1
    ;   IE = NL
    ).

%% swipl's predicate is a system predicate (built in, not a library's)
kind_swipl_system(N/A) :-
    functor(H, N, A),
    format(atom(G), '( predicate_property(system:~q, defined), \\+ predicate_property(system:~q, imported_from(_)) -> write(yes) ; write(no) )', [H, H]),
    format(atom(Cmd), 'swipl -q -g ''~w'' -t halt 2>/dev/null', [G]),
    proc_run(Cmd, 60000, Out, _),
    atom_codes(O, Out), sub_atom(O, 0, 3, _, yes).

%% ---- what the model is told -------------------------------------------------------

kind_prompt(K, Parts, W, Text) :-
    K = option_list(N/A, M, P, _),
    kind_reader(K, _, Reader),
    findall(L, ( member(part(What, F, NL), Parts), kind_part_line(What, F, NL, L), L \== '' ), Ls),
    %% the function an earlier attempt wrote (2.31.4: the second live run's
    %% attempts 4 to 6 each defined it again, not seeing it)
    atomic_list_concat(['modules/', M, '/', M, '.cicili'], MF),
    format(atom(FP), '(func ~w (', [P]),
    (   catch(kind_read(W, MF, MT), _, fail), sub_atom(MT, _, _, _, FP)
    ->  format(atom(Stands), ' It stands in the places above, from an earlier attempt: change it where it stands, in edits whose SEARCH part is its lines; never define it, or a name it defines, a second time.', [])
    ;   Stands = ''
    ),
    atomic_list_concat(Ls, '\n', PT),
    format(atom(Text),
'~n# What the reasoning wrote (in the places above; do not write it again)~n~nThe kind of this change is "a module predicate with an option list". The reasoning wrote these parts from swipl''s own option table for ~w/~w (pl-thread.c''s PL_option_t table, read as pl-option.c reads it):~n~n~w~n~nThe option reader: `(func ~w_options ((coco_engine * e) (size_t t) (~w_opts * o)) (out int))` reads the option list T into o, as swipl does, and answers 1, or the error''s answer (return it as it is). It calls ~w_opts_init first; has_O is set where O was given. Here it is whole, as it stands in the module: Cicili over the same SDK your function calls, so read it as an example of the forms -- a local, a call''s value, a list walked, an atom''s text, an error raised:~n~n```~n~w~n```~n~nYours: the C function `~w`, which the module''s row for ~w/~w names, `(func ~w ((coco_engine * e) (size_t g)) (out int))` as the module''s other predicates'' functions are, and whatever it needs that is not above: it reads the options with ~w_options and starts the predicate''s work.~w~n',
           [N, A, PT, P, P, P, Reader, P, N, A, P, P, Stands]).

kind_part_line(reader(P), F, NL, L) :-
    format(atom(L), '- the option reader ~w_options and its struct ~w_opts, ~w lines in ~w;', [P, P, NL, F]).
kind_part_line(autoload(N/A), F, _, L) :-
    format(atom(L), '- the row ("~w" ~w ...) of ~w, by the repository''s own generator (tools/autoload/tables.pl), so a first call of ~w/~w loads its module;', [N, A, F, N, A]).
kind_part_line(raiser(Kd), F, _, L) :-
    format(atom(L), '- the SDK''s `(func coco_m_~w ((coco_engine * e) (size_t culprit)) (out int))`, in ~w (declared and defined) and declared in lib/sdk.cicili: it raises ~w(Culprit) and answers as the other raisers do (return its answer as it is);', [Kd, F, Kd]).
kind_part_line(raiser_decl(_), _, _, '') :- !.
kind_part_line(row(N/A, P), F, _, L) :-
    format(atom(L), '- the row ("~w" ~w ~w) of the module''s predicate table in ~w;', [N, A, P, F]).
kind_part_line(error_context(N/A), F, _, L) :-
    format(atom(L), '- the row ("~w" ~w) of *error-contexts* in ~w, so its errors name system:~w/~w as swipl''s do.', [N, A, F, N, A]).

%% ---- the predicate from swipl's C (2.36.0, stage 5's general path, 5h) -----------

%% swipl's build: the macros its sources are read with (threads on)
kind_swipl_defined(['O_PLMT']).

%% kind_swipl_function(+Kind, -Text, -CName, -Defined): the C function of
%% swipl's that implements the predicate, by swipl's own registration of
%% it (FRG or PRED_IMPL), from the first source that reads it whole
kind_swipl_function(option_list(N/A, _, _, Srcs), Text, CName, Ds) :-
    findall(T, ( member(S, Srcs), read_file_to_codes(S, Cs), atom_codes(T, Cs) ), Ts),
    atomic_list_concat(Ts, '\n', All),
    option_registrations(All, Regs),
    memberchk(N/A-R, Regs),
    ( R = pred(_, CName) -> true ; CName = R ),
    kind_swipl_defined(Ds),
    member(Text, Ts),
    catch(c_function(Text, CName, [defined(Ds)], _), error(_, _), fail), !.

%% kind_swipl_unit(+Kind, +Options, -CName, -Unit) (2.37.0): the source
%% that holds swipl's function of the predicate, read whole by cicilang
%% (coding/repo/c_facts.pl) with swipl's build's macros and the API facts'
%% empty names; Options c_facts_ast/3's
kind_swipl_unit(option_list(N/A, _, _, Srcs), Options, CName, Unit) :-
    findall(T, ( member(S, Srcs), read_file_to_codes(S, Cs), atom_codes(T, Cs) ), Ts),
    atomic_list_concat(Ts, '\n', All),
    option_registrations(All, Regs),
    memberchk(N/A-R, Regs),
    ( R = pred(_, CName) -> true ; CName = R ),
    kind_swipl_defined(Ds0), swipl_ir_defines(Ds1), append(Ds0, Ds1, Ds),
    member(S, Srcs),
    catch(c_facts_ast(S, [defines(Ds)|Options], Unit), error(_, _), fail),
    catch(c_facts_function(Unit, CName, _), _, fail), !.

%% kind_rows(+Kind, +Worktree, -Rows): the module's predicate table, each
%% Name/Arity-CFunction
kind_rows(option_list(_, M, _, _), W, Rows) :-
    atomic_list_concat(['modules/', M, '/', M, '.cicili'], MF),
    kind_read(W, MF, T),
    atomic_list_concat(Ls, '\n', T),
    findall(Nm/A-Fn, ( member(L, Ls), kind_row_of(L, Nm, A, Fn) ), Rows0),
    list_to_set(Rows0, Rows).

kind_row_of(L, Nm, A, Fn) :-
    sub_atom(L, B, _, _, '("'), B1 is B + 2,
    sub_atom(L, B1, _, 0, R0),
    sub_atom(R0, E, _, _, '"'), !,
    sub_atom(R0, 0, E, _, Nm),
    E1 is E + 1, sub_atom(R0, E1, _, 0, R1),
    split_string(R1, " )", " )", Ws0), exclude([X]>>string_length(X, 0), Ws0, [AS, FS|_]),
    number_string(A, AS), integer(A),
    atom_string(Fn, FS), atom(Fn),
    sub_atom(Fn, 0, 1, _, C), char_type(C, csymf).

%% the text of the sibling's function in the module ('' where there is no
%% sibling): from its (func line to the blank line after it
kind_sibling_text(option_list(N/A, M, _, _), W, Text) :-
    atomic_list_concat(['modules/', M, '/', M, '.cicili'], MF),
    kind_read(W, MF, T),
    atomic_list_concat(Ls, '\n', T),
    (   kind_sibling_fn(Ls, N/A, Fn),
        format(atom(Head), '(func ~w (', [Fn]),
        sub_atom(T, B, _, _, Head),
        sub_atom(T, B, _, 0, R0),
        ( sub_atom(R0, E, _, _, '\n\n') -> sub_atom(R0, 0, E, _, Body) ; Body = R0 )
    ->  atom_concat('  ', Body, Text)
    ;   Text = ''
    ).

%% kind_sdk_decls(+Worktree, -Decls): Name-N for each coco_m_* function
%% lib/sdk.cicili declares, N its parameters (the engine among them)
kind_sdk_decls(W, Decls) :-
    kind_read(W, 'lib/sdk.cicili', T),
    findall(Fn-N, kind_sdk_decl(T, Fn, N), Decls0),
    list_to_set(Decls0, Decls).

kind_sdk_decl(T, Fn, N) :-
    sub_atom(T, B, _, _, '(func coco_m_'), B1 is B + 6,
    sub_atom(T, B1, _, 0, R0),
    once(sub_atom(R0, E, _, _, ' (')),
    sub_atom(R0, 0, E, _, Fn),
    E1 is E + 2, sub_atom(R0, E1, _, 0, R1),
    atom_codes(R1, Cs),
    kind_groups(Cs, 0, 0, N).

%% the groups at the top of a parameter list up to its closing bracket
kind_groups([], _, N, N).
kind_groups([C|Cs], D, N0, N) :-
    (   C =:= 0'( -> ( D =:= 0 -> N1 is N0 + 1 ; N1 = N0 ), D1 is D + 1, kind_groups(Cs, D1, N1, N)
    ;   C =:= 0') -> ( D =:= 0 -> N = N0 ; D1 is D - 1, kind_groups(Cs, D1, N0, N) )
    ;   kind_groups(Cs, D, N0, N)
    ).

%% the predicate's program in the module, before the line that emits its
%% dispatcher: after every function it can call. Between two marks, so a
%% later attempt's program takes the place of the earlier one's.
kind_program_insert(T0, N/A, Prog, T) :-
    format(atom(Begin), '  ;;; <the reasoning''s program for ~w/~w>', [N, A]),
    format(atom(End), '  ;;; </the reasoning''s program for ~w/~w>', [N, A]),
    atomic_list_concat([Begin, '\n', Prog, '\n', End, '\n'], Block),
    (   sub_atom(T0, B, _, _, Begin), sub_atom(T0, EB, EL, _, End), EB > B
    ->  sub_atom(T0, 0, B, _, Pre), EE is EB + EL + 1,
        sub_atom(T0, EE, _, 0, Post),
        atomic_list_concat([Pre, Block, Post], T)
    ;   sub_atom(T0, D, _, _, '(coco-emit-module-dispatch'),
        sub_atom(T0, 0, D, _, Pre0),
        findall(I, sub_atom(Pre0, I, 1, _, '\n'), Is), last(Is, LS),
        L1 is LS + 1,
        sub_atom(T0, 0, L1, _, Pre), sub_atom(T0, L1, _, 0, Post),
        atomic_list_concat([Pre, Block, '\n', Post], T)
    ).

%% ---- files ------------------------------------------------------------------------

kind_read(W, F, T) :-
    atomic_list_concat([W, '/', F], Path),
    read_file_to_codes(Path, Cs),
    atom_codes(T, Cs).

kind_write_file(W, F, T) :-
    atomic_list_concat([W, '/', F], Path),
    atom_codes(T, Cs),
    write_file_from_codes(Path, Cs).

kind_lines(T, N) :-
    atomic_list_concat(Ls, '\n', T),
    length(Ls, N).

kind_trim(A, T) :-
    split_string(A, '', ' \t\r', [S]),
    atom_string(T, S).

%% the places a kind adds to the plan's: the sibling's C function
kind_places(option_list(N/A, M, _, _), W, Places) :-
    atomic_list_concat(['modules/', M, '/', M, '.cicili'], MF),
    kind_read(W, MF, T),
    atomic_list_concat(Ls, '\n', T),
    (   kind_sibling_fn(Ls, N/A, Fn) -> Places = [place(MF, Fn)] ; Places = [] ).

%% the commit message's words for what the writers wrote
kind_message(option_list(N/A, _, _, _), Parts, Text) :-
    findall(W, ( member(part(What, _, _), Parts), kind_part_word(What, W) ), Ws),
    atomic_list_concat(Ws, ', ', WT),
    format(atom(Text), '~w (written from swipl''s option table for ~w/~w), ', [WT, N, A]).

%% (2.42.0) the library kind's and the system kind's words
kind_message(library(Name, _), Parts, Text) :-
    format(atom(T0), 'swipl''s library(~w) with its README row, its generators'' lists and their tables (the repository''s own rules), ', [Name]),
    %% (2.49.0) an export the target defined as clauses, moved into the
    %% library, and the tree's lint findings the carry made, acknowledged
    findall(M, ( member(part(moved(N/A), F, _), Parts), format(atom(M), '~w/~w''s clauses taken out of ~w (the library defines it), ', [N, A, F]) ), Ms),
    atomic_list_concat(Ms, '', T1),
    findall(F, member(part(lint_ack, F, _), Parts), AFs), length(AFs, NA),
    (   NA > 0 -> format(atom(T2), 'the N1 findings of the tree''s lint the carry made, acknowledged where ~w file(s) prove them harmless, ', [NA]) ; T2 = '' ),
    atomic_list_concat([T0, T1, T2, 'the clauses the facts give, '], Text).
kind_message(system(Preds, _, _), Parts, Text) :-
    findall(PI, ( member(N/A-_, Preds), format(atom(PI), '~w/~w', [N, A]) ), PIs),
    atomic_list_concat(PIs, ', ', PT),
    (   memberchk(part(program, _, _), Parts)
    ->  format(atom(Text), 'the program of ~w from swipl''s C with its rows, its clauses and its mode line, ', [PT])
    ;   format(atom(Text), 'the program of ~w from swipl''s C written as clauses of the builtins'' Prolog half, ', [PT])
    ).

kind_part_word(reader(_), 'the option reader').
kind_part_word(autoload(_), 'the autoload row').
kind_part_word(raiser(Kd), W) :- format(atom(W), 'the SDK''s coco_m_~w', [Kd]).
kind_part_word(row(_, _), 'the module''s row').
kind_part_word(error_context(_), 'the error-context row').

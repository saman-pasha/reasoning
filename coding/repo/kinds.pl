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
%%   - the option reader (options:option_reader/3) from swipl's table,
%%     read from Sources (swipl's src/ files, options:option_spec/3), put
%%     in modules/MODULE/MODULE.cicili before the leading comment of the
%%     module's first function (the reader calls the SDK alone; Cicili
%%     wants a definition before its first use);
%%   - the predicate's row in the module's predicate table, ("Name" Arity
%%     Prefix), after its sibling's row;
%%   - where swipl's predicate is a system predicate, its row of
%%     *error-contexts* (lib/solve.cicili), after the table's last row of
%%     a name that shares the predicate's first word, unless it is there.
%%
%% Left to the model: Prefix's C function, the predicate's start, which
%% the row names and which reads the options with PREFIX_options/3.
%%
%%     kind_write(+Kind, +Worktree, -Parts)
%%         applies the writers; Parts a list of part(What, File, Lines)
%%     kind_reader_insert(+ModText, +Name/Arity, +Reader, -ModText2)
%%     kind_row_insert(+ModText, +Name/Arity, +Prefix, -ModText2)
%%     kind_ectx_insert(+SolveText, +Name/Arity, -SolveText2)
%%     kind_prompt(+Kind, +Parts, +Worktree, -Text)
%%         what the model is told the writers wrote

:- module(kinds,
          [ kind_write/3,
            kind_reader_insert/4,
            kind_row_insert/4,
            kind_ectx_insert/3,
            kind_prompt/4,
            kind_reader/3,
            kind_places/3,
            kind_message/3
          ]).

:- use_module(library(process)).
:- use_module(library(reasoning/coding/repo/options)).

%% the reader a kind writes
kind_reader(option_list(N/A, _, P, Srcs), Spec, Reader) :-
    option_spec(Srcs, N/A, Spec),
    option_reader(Spec, P, Reader).

kind_write(K, W, Parts) :-
    K = option_list(N/A, M, P, _),
    kind_reader(K, _, Reader),
    atomic_list_concat(['modules/', M, '/', M, '.cicili'], MF),
    kind_read(W, MF, T0),
    kind_reader_insert(T0, N/A, Reader, T1),
    kind_row_insert(T1, N/A, P, T2),
    kind_write_file(W, MF, T2),
    kind_lines(Reader, RL),
    Parts0 = [part(reader(P), MF, RL), part(row(N/A, P), MF, 1)],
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
    atomic_list_concat(Ls, '\n', T0),
    nth1(I0, Ls, L0), sub_atom(L0, 0, _, _, '(DEFPARAMETER *error-contexts*'), !,
    kind_table_end(Ls, I0, IE),
    format(atom(Row), '("~w" ~w)', [N, A]),
    \+ ( between(I0, IE, J), nth1(J, Ls, LJ), sub_atom(LJ, _, _, _, Row) ),
    atomic_list_concat([W0|_], '_', N),
    format(atom(Q), '("~w_', [W0]),
    findall(J, ( between(I0, IE, J), nth1(J, Ls, LJ), sub_atom(LJ, _, _, _, Q) ), Js),
    last(Js, JL),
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

kind_prompt(option_list(N/A, M, P, _), Parts, W, Text) :-
    atomic_list_concat(['modules/', M, '/', M, '.cicili'], MF),
    kind_read(W, MF, T),
    (   sub_atom(T, B, _, _, '(struct '), atom_concat('(struct ', P, SP), sub_atom(T, B, _, _, SP)
    ->  sub_atom(T, B, _, 0, R0), sub_atom(R0, E, _, _, '))'), !, E2 is E + 2,
        sub_atom(R0, 0, E2, _, Struct)
    ;   Struct = ''
    ),
    (   sub_atom(T, B2, _, _, '(func '), format(atom(IP), '(func ~w_opts_init', [P]), sub_atom(T, B2, _, _, IP)
    ->  sub_atom(T, B2, _, 0, R2), sub_atom(R2, E3, _, _, '\n\n'), !, E4 is E3 + 2,
        sub_atom(R2, 0, E4, _, Init0), atom_concat('  (static)\n  ', Init0, Init)
    ;   Init = ''
    ),
    findall(L, ( member(part(What, F, NL), Parts), kind_part_line(What, F, NL, L) ), Ls),
    atomic_list_concat(Ls, '\n', PT),
    format(atom(Text),
'~n# What the reasoning wrote (in the places above; do not write it again)~n~nThe kind of this change is "a module predicate with an option list". The reasoning wrote these parts from swipl''s own option table for ~w/~w (pl-thread.c''s PL_option_t table, read as pl-option.c reads it):~n~n~w~n~nThe option reader: `(func ~w_options ((coco_engine * e) (size_t t) (~w_opts * o)) (out int))` reads the option list T into o, as swipl does, and answers 1, or the error''s answer (return it as it is). It calls ~w_opts_init first. The struct it fills, has_O set where O was given:~n~n```~n~w~n```~n~n```~n~w```~n~nYours: the C function `~w`, which the module''s row for ~w/~w names, `(func ~w ((coco_engine * e) (size_t g)) (out int))` as the module''s other predicates'' functions are, and whatever it needs that is not above: it reads the options with ~w_options and starts the predicate''s work.~n',
           [N, A, PT, P, P, P, Struct, Init, P, N, A, P, P]).

kind_part_line(reader(P), F, NL, L) :-
    format(atom(L), '- the option reader ~w_options and its struct ~w_opts, ~w lines in ~w;', [P, P, NL, F]).
kind_part_line(row(N/A, P), F, _, L) :-
    format(atom(L), '- the row ("~w" ~w ~w) of the module''s predicate table in ~w;', [N, A, P, F]).
kind_part_line(error_context(N/A), F, _, L) :-
    format(atom(L), '- the row ("~w" ~w) of *error-contexts* in ~w, so its errors name system:~w/~w as swipl''s do.', [N, A, F, N, A]).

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

kind_part_word(reader(_), 'the option reader').
kind_part_word(row(_, _), 'the module''s row').
kind_part_word(error_context(_), 'the error-context row').

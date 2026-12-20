%% library(reasoning/coding/repo/system_kind) -- the kind of change that
%% carries swipl's foreign predicates of one state into the target's
%% builtins module (2.42.0; REPOSITORY-PLAN.md, the general acceptance's
%% step GA3).
%%
%%     sk_program(+Spec, -Result)
%%     sk_write(+Spec, +Result, +Worktree, -Parts)
%%     sk_rows_insert(+Text0, +Label, +Rows, -Text)
%%     sk_code_insert(+Text0, +Label, +Code, -Text)
%%
%% Spec is system(Preds, Sources, Setup): Preds the predicates, each
%% Name/Arity-CName, CName swipl's C function of it; Sources the file of
%% swipl's C that defines them and the state they share; Setup the file of
%% swipl's lines that call its setup functions (pl-setup.c's). The
%% reasoning writes the whole change, no model asked where the API facts
%% cover every part (swipl_ir:swipl_system/4):
%%
%%   lib/builtins-db.cicili   the program, written by the Cicili writer
%%                            (coding/compiler/cicili.pl), between marks
%%                            before the module's dispatcher, which wants a
%%                            definition before its use
%%   lib/builtins.cicili      a row of *builtins-predicates* for each
%%                            predicate the program serves, between marks
%%                            before the table's last row; and the clauses
%%                            of a nondeterministic predicate in the
%%                            builtins' Prolog half
%%                            (library_kind:lk_insert_marked/4)
%%
%% The rows, the program's names and the marks carry the first
%% predicate's name, so a second change of the kind stands beside the
%% first and a later attempt puts its own in their place.
%%
%% sk_program/2 answers program(Program, Entries, Clauses, Gaps) or
%% open(Missing, Open), as swipl_system/4 does.

:- module(system_kind, [sk_program/2, sk_program/3, sk_write/4, sk_rows_insert/4, sk_code_insert/4, sk_label/2]).

:- use_module(library(reasoning/coding/repo/swipl_ir)).
:- use_module(library(reasoning/coding/repo/library_kind)).
:- use_module(library(reasoning/coding/repo/kinds), [kind_ectx_insert_row/4, kind_swipl_system/1]).
:- use_module(library(reasoning/coding/compiler/cicili)).
:- use_module(library(reasoning/coding/compiler/cocolog)).

sk_program(Spec, Result) :-
    sk_program(Spec, [], Result).

%% (2.53.0) with the knowledge base's facts, which close the parts the
%% API facts leave open (swipl_ir's facts(Fs), as the option kind's)
sk_program(system(Preds, Sources, Setup), Facts, Result) :-
    read_file_to_codes(Sources, Cs), atom_codes(Text, Cs),
    (   Setup == none -> SOs = []
    ;   read_file_to_codes(Setup, SCs), atom_codes(SetupText, SCs), SOs = [setup(SetupText)]
    ),
    append(SOs, [defined(['GET_LD=', 'PRED_LD=']), facts(Facts)], Os),
    swipl_system(Text, Preds, Os, Result).

%% the label of a change: its predicates, `char_conversion/2,
%% current_char_conversion/2'
sk_label(system(Preds, _, _), Label) :-
    findall(PI, ( member(N/A-_, Preds), format(atom(PI), '~w/~w', [N, A]) ), PIs),
    atomic_list_concat(PIs, ', ', Label).

sk_prefix(system([Name/_-_|_], _, _), P) :- atomic_list_concat([coco_rs_, Name, '_'], P).

sk_write(Spec, program(Program, Entries, Clauses, _), W, Parts) :-
    sk_label(Spec, Label), sk_prefix(Spec, P),
    findall(entry(CE, F), ( member(entry(_, _, F), Entries), atomic_list_concat([P, entry_, F], CE) ), EOs),
    ( sk_has_writer(W) -> WOs = [write_term_text(true)|EOs] ; WOs = EOs ),
    (   catch(program_cicili(Program, [prefix(P)|WOs], Code), error(unsupported(_), _), fail)
    ->  sk_write_c(Spec, Program, Entries, Clauses, Label, P, Code, W, Parts)
    ;   sk_write_half(Spec, Program, Entries, Clauses, Label, W, Parts)
    ).

%% (2.91.0) whether the target writes a term with write_term/2's options
%% for a module: its lib/module.cicili defines coco_m_write_term_text
%% (Cocolog 3.90.0), which the builtins see. A program that writes a term
%% (written_text and its kin, PL_get_text() under CVT_WRITE) is then C;
%% where it does not, the Cicili writer refuses it and the program is
%% clauses of the Prolog half, as through 2.90.0.
sk_has_writer(W) :-
    atomic_list_concat([W, '/lib/module.cicili'], F),
    exists_file(F),
    read_file_to_codes(F, Cs), atom_codes(T, Cs),
    sub_atom(T, _, _, _, '(func coco_m_write_term_text ').

%% (2.45.0) a program the Cicili writer refuses (through 2.85.0 a string
%% made, which it writes since 2.86.0 as string views; now a construct
%% it writes none of yet) is written by the Cocolog writer as clauses of
%% the builtins' Prolog half (coding/compiler/cocolog.pl, program_cocolog_clauses/3),
%% its names after `$coco_rs_NAME_', a `$' name the engine's own; a
%% predicate of clauses wants no row and no mode line
sk_write_half(Spec, Program, Entries, Clauses, Label, W, Parts) :-
    Spec = system([Name/_-_|_], _, _),
    atomic_list_concat(['$coco_rs_', Name, '_'], HP),
    program_cocolog_clauses(Program, [prefix(HP), entries(Entries)], Lines0),
    append(Lines0, Clauses, Lines),
    sk_edit(W, 'lib/builtins.cicili', clauses(Label, Lines)),
    length(Lines, NL),
    Parts = [part(clauses, 'lib/builtins.cicili', NL)].

sk_write_c(Spec, Program, Entries, Clauses, Label, P, Code, W, Parts) :-
    Spec = system(_, _, _),
    findall(R, ( member(entry(N, A, F), Entries), atomic_list_concat([P, entry_, F], CE),
                 format(atom(R), '    ("~w" ~w ~w)', [N, A, CE]) ), Rows),
    sk_edit(W, 'lib/builtins-db.cicili', code(Label, Code)),
    sk_edit(W, 'lib/builtins.cicili', rows(Label, Rows)),
    (   Clauses == [] -> CParts = []
    ;   sk_edit(W, 'lib/builtins.cicili', clauses(Label, Clauses)),
        CParts = [part(clauses, 'lib/builtins.cicili', 1)]
    ),
    sk_modes(Program, Entries, Modes),
    (   Modes == [] -> MParts = []
    ;   sk_edit(W, 'library/flow/modes.pl', modes(Label, Modes)),
        length(Modes, NM), MParts = [part(modes, 'library/flow/modes.pl', NM)]
    ),
    sk_ectx(Spec, Entries, W, EParts),
    atomic_list_concat(CLs, '\n', Code), length(CLs, NC), length(Rows, NR),
    append([[part(program, 'lib/builtins-db.cicili', NC), part(rows, 'lib/builtins.cicili', NR)], CParts, MParts, EParts], Parts).

%% (2.53.0) THE ERRORS NAME THE PREDICATE, as swipl's do: a C row of the
%% builtins raises with its context unbound unless *error-contexts*
%% (lib/solve.cicili) has a row of its name, so each entry of a
%% predicate swipl calls a system one gets its row: ("Name" Arity) for the
%% predicate's own entry, and for the first call and the redo of a
%% nondeterministic one (`$Name_first', `$Name_next') a row that
%% maps them to the predicate, (... :MAP "system" "Name" Arity). Where the tree
%% has no lib/solve.cicili, or the row is there, nothing is written.
sk_ectx(system(Preds, _, _), Entries, W, Parts) :-
    SF = 'lib/solve.cicili',
    atomic_list_concat([W, '/', SF], SP),
    (   exists_file(SP)
    ->  read_file_to_codes(SP, Cs), atom_codes(T0, Cs),
        findall(PN/PA-Row, ( member(entry(N, A, _), Entries), sk_ectx_row(Preds, N, A, PN/PA, Row) ), Rs),
        foldl(sk_ectx_put, Rs, T0-[], T-Parts0),
        reverse(Parts0, Parts1),
        findall(part(error_context(PI), SF, 1), member(PI, Parts1), Parts),
        (   T == T0 -> true ; atom_codes(T, TCs), write_file_from_codes(SP, TCs) )
    ;   Parts = []
    ).

sk_ectx_row(Preds, N, A, N/A, Row) :-
    memberchk(N/A-_, Preds), kind_swipl_system(N/A), !,
    format(atom(Row), '("~w" ~w)', [N, A]).
sk_ectx_row(Preds, N, A, PN/PA, Row) :-
    atom_concat('$', Rest, N),
    member(PN/PA-_, Preds),
    ( atom_concat(PN, '_first', Rest) ; atom_concat(PN, '_next', Rest) ), !,
    kind_swipl_system(PN/PA),
    format(atom(Row), '("~w" ~w :MAP "system" "~w" ~w)', [N, A, PN, PA]).

sk_ectx_put(PI-Row, T0-Ps0, T-Ps) :-
    PI = PN/_,
    (   kind_ectx_insert_row(T0, PN, Row, T1) -> T = T1, Ps = [PI|Ps0] ; T = T0, Ps = Ps0 ).


%% the mode table's line of each C row a program names (the target's rule:
%% `a new C builtin wants a line in library/flow/modes.pl'), read from the
%% program: an argument whose first use is a raising getter's read is
%% `+', any other `?'; a predicate with no path that fails is det, else
%% semidet. A `$' name is the engine's own and wants none.
sk_modes(program(_, Defs), Entries, Modes) :-
    findall(L, ( member(entry(N, A, F), Entries), \+ sub_atom(N, 0, 1, _, '$'),
                 memberchk(function(F, Ps, pred, B), Defs),
                 findall(M, ( member(param(P, _), Ps), sk_mode(B, P, M) ), Ms),
                 ( sk_sub(B, fail) -> D = semidet ; D = det ),
                 findall(Q, ( member(M, Ms), format(atom(Q), '''~w''', [M]) ), Qs),
                 atomic_list_concat(Qs, ', ', QT),
                 format(atom(L), 'flow_mode(~q, ~w, [~w], ~w).', [N, A, QT, D]) ),
            Modes).

sk_mode(B, P, '+') :-
    once(( member(S, B), sk_sub(S, var(P)) )),
    S = assign(_, call(pl_get_char, [var(P)|_])), !.
sk_mode(_, _, '?').

sk_sub(X, X).
sk_sub(X, Y) :- compound(X), X =.. [_|As], member(A, As), sk_sub(A, Y).

%% the lines between marks after the table's last flow_mode/4 line
sk_modes_insert(T0, Label, Modes, T) :-
    format(atom(Open), '%% <the reasoning''s modes for ~w>', [Label]),
    format(atom(Close), '%% </the reasoning''s modes for ~w>', [Label]),
    atomic_list_concat(Ls0, '\n', T0),
    (   nth1(I0, Ls0, Open), nth1(I1, Ls0, Close), I1 > I0
    ->  N0 is I0 - 1, length(Pre, N0), append(Pre, _, Ls0),
        length(Upto, I1), append(Upto, Post, Ls0)
    ;   findall(I, ( nth1(I, Ls0, L), sub_atom(L, 0, _, _, 'flow_mode(') ), Is), last(Is, E),
        length(Pre, E), append(Pre, Post, Ls0)
    ),
    append([Pre, [Open], Modes, [Close], Post], Ls),
    atomic_list_concat(Ls, '\n', T).

sk_edit(W, Rel, Edit) :-
    atomic_list_concat([W, '/', Rel], F),
    read_file_to_codes(F, Cs), atom_codes(T0, Cs),
    sk_apply(Edit, T0, T),
    atom_codes(T, TCs), write_file_from_codes(F, TCs).

sk_apply(code(L, C), T0, T) :- sk_code_insert(T0, L, C, T).
sk_apply(rows(L, Rs), T0, T) :- sk_rows_insert(T0, L, Rs, T).
sk_apply(clauses(L, Cs), T0, T) :- lk_insert_marked(T0, L, Cs, T).
sk_apply(modes(L, Ms), T0, T) :- sk_modes_insert(T0, L, Ms, T).

%% the rows between marks before the table's last row; an earlier attempt's
%% in their place
sk_rows_insert(T0, Label, Rows, T) :-
    format(atom(Open), '    ;; <the reasoning''s rows for ~w>', [Label]),
    format(atom(Close), '    ;; </the reasoning''s rows for ~w>', [Label]),
    atomic_list_concat(Ls0, '\n', T0),
    (   nth1(I0, Ls0, Open), nth1(I1, Ls0, Close), I1 > I0
    ->  N0 is I0 - 1, length(Pre, N0), append(Pre, _, Ls0),
        length(Upto, I1), append(Upto, Post, Ls0)
    ;   nth1(D, Ls0, DL), sub_atom(DL, 0, _, _, '(DEFPARAMETER *builtins-predicates*'),
        once(( nth1(E, Ls0, EL), E > D, sub_atom(EL, _, _, 0, ')))') )),
        E0 is E - 1, length(Pre, E0), append(Pre, Post, Ls0)
    ),
    append([Pre, [Open], Rows, [Close], Post], Ls),
    atomic_list_concat(Ls, '\n', T).

%% the program between marks before the dispatcher's line
sk_code_insert(T0, Label, Code, T) :-
    format(atom(Open), '  ;;; <the reasoning''s program for ~w>', [Label]),
    format(atom(Close), '  ;;; </the reasoning''s program for ~w>', [Label]),
    atomic_list_concat(Ls0, '\n', T0),
    (   nth1(I0, Ls0, Open), nth1(I1, Ls0, Close), I1 > I0
    ->  N0 is I0 - 1, length(Pre, N0), append(Pre, _, Ls0),
        length(Upto, I1), append(Upto, Post0, Ls0),
        ( Post0 = [''|Post] -> true ; Post = Post0 )
    ;   once(( nth1(E, Ls0, EL), sub_atom(EL, _, _, _, '(coco-emit-module-dispatch coco_b_dispatch') )),
        E0 is E - 1, length(Pre, E0), append(Pre, Post, Ls0)
    ),
    atomic_list_concat(CLs, '\n', Code),
    append([Pre, [Open], CLs, [Close, ''], Post], Ls),
    atomic_list_concat(Ls, '\n', T).

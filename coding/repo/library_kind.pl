%% library(reasoning/coding/repo/library_kind) -- the kind "a swipl library
%% written in Prolog" (2.41.0; REPOSITORY-PLAN.md, the general acceptance,
%% step GA2).
%%
%% Cocolog carries swipl's own libraries written in Prolog unmodified, in
%% lib/swipl, and reads one when a program asks for it. Its CLAUDE.md
%% says what carrying one more takes -- "a new such library goes into
%% at_libraries/1, and into the modules and library_module lists of
%% tools/det/tables.pl and tools/props/tables.pl (run both again under the
%% reference swipl), never into lb_always or cocolint's tier-1 list" -- and
%% lib/swipl/README.md lists each file with its upstream path. The kind's
%% writers do exactly that, with no model:
%%
%%   lib/swipl/FILE                 swipl's file, as it stands
%%   lib/swipl/README.md            its row
%%   tools/autoload/tables.pl       the library in at_libraries/1, and
%%   lib/autoload.cicili            the table it writes, run again
%%   tools/det/tables.pl            the library loaded, its module listed,
%%   lib/swipl-det.cicili           the tables it writes under swipl
%%   tools/props/tables.pl          the same,
%%   lib/swipl-props.cicili         and its tables
%%
%% THE KNOWLEDGE STEP: the predicates the library calls that the target
%% does not define -- read from the library's clauses, less the library's
%% own, the ones its directives import and the control constructs, each
%% asked of the target's binary -- are the keys. A fact says what each is
%% in the target:
%%
%%   none                no call of it is reached in the target
%%   value(bool(false))  it fails of every call: `N(_, ...) :- fail.'
%%   value(bool(true))   it succeeds of every call, binding nothing
%%   call(Goal)          a call of it is the target's Goal, its arguments
%%                       arg(I): `N(A1, ...) :- Goal.'
%%   gap(Why)            the target cannot do it
%%
%% and the clauses the facts make go into the builtins' Prolog half
%% (lib/builtins.cicili, *builtins-prolog*), between marks, before its
%% last clause's comment: swipl's library(option) calls is_dict/1 as a
%% guard, Cocolog has no dicts, and swipl's is_dict/1 fails of every term
%% that is none -- `is_dict(_) :- fail.', as Cocolog's own
%% `has_type(dict, _) :- fail.' stands there already.
%%
%%     lk_write(+Name, +Src, +Worktree, -Parts)
%%     lk_module(+Src, -Module, -Exports)
%%     lk_callees(+Src, -Callees)
%%     lk_missing(+Exe, +Library, +Callees, -Missing)
%%     lk_prompt(+Name, +Src, +Missing, -System, -User)
%%     lk_clauses(+Facts, -Lines, -Gaps)
%%     lk_insert(+Text0, +Name, +Lines, -Text)

:- module(library_kind,
          [ lk_write/4,
            lk_module/3,
            lk_callees/2,
            lk_missing/4,
            lk_prompt/5,
            lk_clauses/3,
            lk_insert/4,
            lk_insert_marked/4,
            lk_autoload_modules/3
          ]).

:- use_module(library(process)).
:- use_module(library(reasoning/coding/repo/tiers)).
:- use_module(library(reasoning/coding/shell)).

%% ---- the writers ----------------------------------------------------------------

lk_write(Name, Src, W, Parts) :-
    lk_place_check(W, Name, Src),
    lk_module(Src, Mod, _),
    file_base_name(Src, Base),
    read_file_to_codes(Src, SCs), atom_codes(ST, SCs),
    atomic_list_concat(['lib/swipl/', Base], Rel),
    lk_write_file(W, Rel, ST),
    lk_upstream(Src, Up),
    lk_edit(W, 'lib/swipl/README.md', lk_readme_row(Base, Up)),
    lk_edit(W, 'tools/autoload/tables.pl', lk_list_add('at_libraries([', Name)),
    lk_edit(W, 'tools/det/tables.pl', lk_det(Name, Mod)),
    lk_edit(W, 'tools/props/tables.pl', lk_props(Name, Mod)),
    lk_run(W, '''./cocolog'' -q --local run tools/cocolint/clauses.pl tools/cocolint/build.pl tools/autoload/tables.pl at_main > lib/autoload.cicili'),
    lk_run(W, 'swipl -q -g main -t halt tools/det/tables.pl > lib/swipl-det.cicili'),
    lk_run(W, 'swipl -q -g main -t halt tools/props/tables.pl > lib/swipl-props.cicili'),
    Parts = [part(library(Name), Rel, 1), part(readme, 'lib/swipl/README.md', 1),
             part(at_libraries, 'tools/autoload/tables.pl', 1), part(table, 'lib/autoload.cicili', 1),
             part(modules, 'tools/det/tables.pl', 2), part(table, 'lib/swipl-det.cicili', 1),
             part(library_module, 'tools/props/tables.pl', 2), part(table, 'lib/swipl-props.cicili', 1)].

%% the path of the file below swipl's home: `library/option.pl'
lk_upstream(Src, Up) :-
    (   sub_atom(Src, B, _, _, '/library/') -> B1 is B + 1, sub_atom(Src, B1, _, 0, Up)
    ;   file_base_name(Src, Up)
    ).

lk_run(W, Cmd0) :-
    format(atom(Cmd), 'cd ''~w'' && ~w', [W, Cmd0]),
    proc_run(Cmd, 600000, Out, Exit),
    (   Exit =:= 0 -> true
    ;   atom_codes(A, Out), throw(error(lk_run(Cmd0, Exit, A), _))
    ).

lk_write_file(W, Rel, T) :-
    atomic_list_concat([W, '/', Rel], P),
    atom_codes(T, Cs),
    write_file_from_codes(P, Cs).

%% a file of the worktree changed by Edit(Text0, Text)
lk_edit(W, Rel, Edit) :-
    atomic_list_concat([W, '/', Rel], P),
    read_file_to_codes(P, Cs), atom_codes(T0, Cs),
    call(Edit, T0, T),
    lk_write_file(W, Rel, T).

%% (2.43.0) the library's place by the target's tiers (tiers.pl): no
%% export of it that the target defines already, in either tier, and no
%% library of its name there; a library the target has is no carry
lk_place_check(W, Name, Src) :-
    atom_concat(W, '/cocolog', Exe),
    tiers_read(W, 'HEAD', Exe, Ts),
    lk_module(Src, _, Exports),
    findall(PI-P, ( member(PI, Exports), tiers_place(Ts, PI, library(Name), P), P \= carry(_) ), Clashes),
    (   Clashes == [] -> true ; throw(error(lk_place(Name, Clashes), lk_write/4)) ).

%% (2.43.0) the modules a carried library's callees are in, added to the
%% autoload generator's at_modules/1 and the table made again: a first
%% call of such a name loads its module, as swipl's autoloader loads one
lk_autoload_modules(_, [], []) :- !.
lk_autoload_modules(W, Mods, [part(at_modules, 'tools/autoload/tables.pl', N), part(table, 'lib/autoload.cicili', 1)]) :-
    length(Mods, N),
    forall(member(M, Mods), lk_edit(W, 'tools/autoload/tables.pl', lk_list_add('at_modules([', M))),
    lk_run(W, '''./cocolog'' -q --local run tools/cocolint/clauses.pl tools/cocolint/build.pl tools/autoload/tables.pl at_main > lib/autoload.cicili').

%% the README's row after the last row of its table of files
lk_readme_row(Base, Up, T0, T) :-
    atomic_list_concat(Ls0, '\n', T0),
    format(atom(Row), '| `~w` | `~w` | BSD-2-Clause |', [Base, Up]),
    (   memberchk(Row, Ls0) -> T = T0
    ;   findall(I, ( nth1(I, Ls0, L), sub_atom(L, 0, _, _, '| `') ), Is), last(Is, Last),
        length(Pre, Last), append(Pre, Post, Ls0),
        append([Pre, [Row], Post], Ls),
        atomic_list_concat(Ls, '\n', T)
    ).

%% Item added to the list that follows Open (`at_libraries([`) up to `]'
lk_list_add(Open, Item, T0, T) :-
    sub_atom(T0, B, L, _, Open), !,
    B1 is B + L,
    sub_atom(T0, B1, _, 0, Rest),
    sub_atom(Rest, E, 1, _, ']'), !,
    sub_atom(Rest, 0, E, _, Inner),
    atomic_list_concat(Items0, ',', Inner),
    maplist([X, Y]>>( split_string(X, " \n", " \n", [S]), atom_string(Y, S) ), Items0, Items1),
    (   memberchk(Item, Items1) -> T = T0
    ;   sub_atom(Rest, E, _, 0, After),
        sub_atom(T0, 0, B1, _, Head),
        format(atom(T), '~w~w, ~w~w', [Head, Inner, Item, After])
    ).

%% the library loaded after the last library tools/det/tables.pl loads,
%% and its module in modules/1
lk_det(Name, Mod, T0, T) :-
    lk_use_module(Name, T0, T1),
    lk_list_add('modules([', Mod, T1, T).

lk_props(Name, Mod, T0, T) :-
    lk_use_module(Name, T0, T1),
    lk_list_add('member(M, [', Mod, T1, T).

lk_use_module(Name, T0, T) :-
    format(atom(D), ':- use_module(library(~w)).', [Name]),
    atomic_list_concat(Ls0, '\n', T0),
    (   memberchk(D, Ls0) -> T = T0
    ;   findall(I, ( nth1(I, Ls0, L), sub_atom(L, 0, _, _, ':- use_module(library(') ), Is), last(Is, Last),
        length(Pre, Last), append(Pre, Post, Ls0),
        append([Pre, [D], Post], Ls),
        atomic_list_concat(Ls, '\n', T)
    ).

%% ---- the library's clauses --------------------------------------------------------

%% its module/2: the module and the exports
lk_module(Src, Mod, Exports) :-
    lk_terms(Src, Ts),
    once(member((:- module(Mod, Exports)), Ts)).

lk_terms(Src, Ts) :-
    open(Src, read, S),
    call_cleanup(lk_read_all(S, Ts), close(S)).

lk_read_all(S, Ts) :-
    read_term(S, T, []),
    (   T == end_of_file -> Ts = [] ; Ts = [T|Ts1], lk_read_all(S, Ts1) ).

%% the predicates the library's clauses call that it does not define and
%% its directives do not import, Name/Arity, sorted
lk_callees(Src, Callees) :-
    lk_terms(Src, Ts),
    findall(N/A, ( member(T, Ts), lk_head(T, H), functor(H, N, A) ), Own0), sort(Own0, Own),
    findall(PI, ( member((:- D), Ts), lk_imports(D, PIs), member(PI, PIs) ), Imp0), sort(Imp0, Imp),
    findall(N/A, ( member(T, Ts), lk_body(T, B), lk_goal(B, G), functor(G, N, A),
                   \+ memberchk(N/A, Own), \+ memberchk(N/A, Imp), \+ lk_control(N/A) ), Cs0),
    sort(Cs0, Callees).

lk_head((:- _), _) :- !, fail.
lk_head((H :- _), H1) :- !, lk_plain_head(H, H1).
lk_head((H => _), H1) :- !, lk_plain_head(H, H1).
lk_head((H --> _), H1) :- !, lk_plain_head(H, H0), H0 =.. [N|As], append(As, [_, _], As1), H1 =.. [N|As1].
lk_head(H, H1) :- lk_plain_head(H, H1).

lk_plain_head((H, _), H1) :- !, lk_plain_head(H, H1).
lk_plain_head(_:H, H1) :- !, lk_plain_head(H, H1).
lk_plain_head(H, H) :- callable(H).

lk_body((_ :- B), B) :- !.
lk_body(((_, G) => B), (G, B)) :- !.
lk_body((_ => B), B) :- !.

lk_imports(autoload(_, PIs), PIs) :- is_list(PIs).
lk_imports(use_module(_, PIs), PIs) :- is_list(PIs).

%% each goal a body calls, through the control constructs
lk_goal(V, _) :- var(V), !, fail.
lk_goal((A, B), G) :- !, ( lk_goal(A, G) ; lk_goal(B, G) ).
lk_goal((A ; B), G) :- !, ( lk_goal(A, G) ; lk_goal(B, G) ).
lk_goal((A -> B), G) :- !, ( lk_goal(A, G) ; lk_goal(B, G) ).
lk_goal((A *-> B), G) :- !, ( lk_goal(A, G) ; lk_goal(B, G) ).
lk_goal(\+ A, G) :- !, lk_goal(A, G).
lk_goal(_:A, G) :- !, lk_goal(A, G).
lk_goal(A, A) :- callable(A).

lk_control(N/A) :-
    memberchk(N/A, [(',')/2, (;)/2, (->)/2, (*->)/2, (\+)/1, (!)/0, true/0, fail/0, false/0, (:)/2, call/1]).

%% the callees the target's binary does not define (current_predicate/1,
%% which answers for a system predicate named whole)
lk_missing(_, _, [], []) :- !.
lk_missing(Exe, Lib, Callees, Missing) :-
    format(atom(L), '~q', [Callees]),
    format(atom(G), 'forall(member(P, ~w), ( catch(current_predicate(P), _, fail) -> true ; writeq(P), nl ))', [L]),
    %% (2.48.0) the goal quoted for the shell, POSIX's way: a callee whose
    %% name holds a quote ('$x'/1) broke a goal written with ~q, and the
    %% probe that did not run read as nothing missing
    codegen_shell_quote(Lib, QLib), codegen_shell_quote(Exe, QExe), codegen_shell_quote(G, QG),
    format(atom(Cmd), 'COCOLOG_LIBRARY=~w ~w -q query ~w 2>/dev/null', [QLib, QExe, QG]),
    proc_run(Cmd, 120000, Out, St),
    (   St == 0 -> true ; throw(error(lk_probe(St, Callees), _)) ),
    atom_codes(A, Out),
    atomic_list_concat(Ls, '\n', A),
    findall(PI, ( member(Ln, Ls), Ln \== '', catch(term_to_atom(PI, Ln), _, fail), PI = _/_, memberchk(PI, Callees) ), Missing).

%% ---- the knowledge step ------------------------------------------------------------

lk_prompt(Name, Src, Missing, System, User) :-
    System = 'You are a knowledge base about SWI-Prolog and about Cocolog, the Prolog system the reasoning is extending. Answer with facts only, one per line, each a Prolog term `fact(Key, Meaning).` whose Key is one of the keys asked, written exactly as given and quoted. Write no code, no explanation and no Markdown: the reasoning writes all the code itself from your facts, and any line that is not such a fact is dropped.',
    read_file_to_codes(Src, Cs), atom_codes(T, Cs),
    atomic_list_concat(SLs, '\n', T),
    findall(L, ( member(N/A, Missing), lk_key_line(N/A, SLs, L) ), KLs),
    atomic_list_concat(KLs, '\n', KT),
    format(atom(User),
'# The task~n~nCocolog is to carry SWI-Prolog 9.0.4''s library(~w) as it stands, as it carries others of swipl''s libraries. The library calls these predicates, which Cocolog does not define. For each, say what it is in Cocolog.~n~n# The meanings (the Meaning of a fact is one of these)~n~n- `none`: no call of it is reached in Cocolog (the library calls it only where a test before it fails in Cocolog).~n- `value(bool(false))`: in Cocolog it fails of every call.~n- `value(bool(true))`: in Cocolog it succeeds of every call, binding nothing.~n- `call(Goal)`: a call of it is Cocolog''s Goal, its arguments `arg(I)` (the I-th argument of the call).~n- `gap(''Why'')`: Cocolog cannot do it; Why says what differs from swipl.~n~n# The keys~n~n~w~n~n# The library (~w)~n~n```prolog~n~w~n```~n',
           [Name, KT, Src, T]).

lk_key_line(N/A, SLs, L) :-
    format(atom(K), '~q', [N/A]),
    atom_concat(N, '(', P),
    findall(Q, ( member(SL, SLs), sub_atom(SL, _, _, _, P),
                 split_string(SL, "", " \t", [Q1]), string_length(Q1, QN), QN > 0, atom_string(Q, Q1) ), Qs0),
    list_to_set(Qs0, Qs1),
    (   Qs1 = [Q1, Q2|_] -> Qs = [Q1, Q2] ; Qs = Qs1 ),
    findall(X, ( member(Y, Qs), format(atom(X), '`~w`', [Y]) ), Xs),
    atomic_list_concat(Xs, '; ', XT),
    (   XT == '' -> format(atom(L), '- `''~w''` (a predicate)', [K])
    ;   format(atom(L), '- `''~w''` (a predicate): ~w', [K, XT])
    ).

%% the clauses the facts make, one a line, and the gaps they say
lk_clauses(Facts, Lines, Gaps) :-
    findall(L, ( member(fact(K, M), Facts), lk_pi(K, N/A), lk_clause(N/A, M, L) ), Lines),
    findall(gap(K, W), member(fact(K, gap(W)), Facts), Gaps).

lk_pi(K, N/A) :-
    (   K = N/A -> true ; atom(K), catch(term_to_atom(N/A, K), _, fail) ),
    atom(N), integer(A).

lk_clause(N/A, value(bool(false)), L) :- !,
    functor(H, N, A), lk_text((H :- fail), L).
lk_clause(N/A, value(bool(true)), L) :- !,
    functor(H, N, A), lk_text(H, L).
lk_clause(N/A, call(G0), L) :- !,
    functor(H, N, A), H =.. [_|Vs],
    lk_args(G0, Vs, G),
    lk_text((H :- G), L).

lk_args(arg(I), Vs, V) :- integer(I), !, nth1(I, Vs, V).
lk_args(X, _, X) :- \+ compound(X), !.
lk_args(X, Vs, Y) :- X =.. [F|As], maplist(lk_args_(Vs), As, Bs), Y =.. [F|Bs].

lk_args_(Vs, A, B) :- lk_args(A, Vs, B).

%% a clause as the text of a line of the Prolog half: quoted, a variable
%% met once `_', the others named, a full stop
lk_text(C, L) :-
    copy_term(C, C1), numbervars(C1, 0, _, [singletons(true)]),
    Os = [quoted(true), numbervars(true), spacing(next_argument)],
    (   C1 = (H :- B) -> format(atom(L), '~W :- ~W.', [H, Os, B, Os])
    ;   format(atom(L), '~W.', [C1, Os])
    ).

%% the clauses between marks before the comment of *builtins-prolog*'s
%% last clause; a block an earlier attempt put there in their place
lk_insert(T0, Name, Lines, T) :-
    format(atom(Label), 'library(~w)', [Name]),
    lk_insert_marked(T0, Label, Lines, T).

%% (2.42.0) the same for clauses of any change, named by Label
lk_insert_marked(T0, Label, Lines, T) :-
    format(atom(Open), '           ;; <the reasoning''s clauses for ~w>', [Label]),
    format(atom(Close), '           ;; </the reasoning''s clauses for ~w>', [Label]),
    atomic_list_concat(Ls0, '\n', T0),
    (   nth1(I0, Ls0, Open), nth1(I1, Ls0, Close), I1 > I0
    ->  N0 is I0 - 1, length(Pre, N0), append(Pre, _, Ls0),
        length(Upto, I1), append(Upto, Post, Ls0)
    ;   nth1(D, Ls0, DL), sub_atom(DL, 0, _, _, '(DEFPARAMETER *builtins-prolog*'),
        once(( nth1(E, Ls0, EL), E > D, sub_atom(EL, _, _, 0, '")))') )),
        lk_comment_start(Ls0, E, S),
        S0 is S - 1, length(Pre, S0), append(Pre, Post, Ls0)
    ),
    findall(Q, ( member(L, Lines), lk_lisp_string(L, Q) ), Qs),
    append([Pre, [Open], Qs, [Close], Post], Ls),
    atomic_list_concat(Ls, '\n', T).

%% the first line of the comment lines right before line E
lk_comment_start(Ls, E, S) :-
    E1 is E - 1,
    (   E1 >= 1, nth1(E1, Ls, L), split_string(L, " ", " ", [S0|_]), atom_string(A0, S0), sub_atom(A0, 0, 2, _, ';;')
    ->  lk_comment_start(Ls, E1, S)
    ;   S = E
    ).

%% a line of the Prolog half: the text in a Lisp string, its backslashes
%% and double quotes escaped
lk_lisp_string(L, Q) :-
    atom_codes(L, Cs),
    foldl([C, A0, A]>>( C =:= 0'\\ -> append(A0, [0'\\, 0'\\], A) ; C =:= 0'" -> append(A0, [0'\\, 0'"], A) ; append(A0, [C], A) ), Cs, [], Es),
    atom_codes(E, Es),
    format(atom(Q), '           "~w"', [E]).

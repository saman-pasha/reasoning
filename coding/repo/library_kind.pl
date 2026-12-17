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
            lk_autoload_modules/3,
            lk_moves/5,
            lk_move/3,
            lk_half_clauses/3,
            lk_tiers_moved/3,
            lk_lesson/6,
            lk_lint_acks/4
          ]).

:- use_module(library(process)).
:- use_module(library(reasoning/coding/repo/tiers)).
:- use_module(library(reasoning/coding/shell)).

%% ---- the writers ----------------------------------------------------------------

lk_write(Name, Src, W, Parts) :-
    lk_place_check(W, Name, Src, Moves),
    maplist(lk_move(W), Moves, MParts),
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
    lk_lint_acks(W, Name, Src, AParts),
    append(MParts, AParts, XParts),
    Parts = [part(library(Name), Rel, 1), part(readme, 'lib/swipl/README.md', 1),
             part(at_libraries, 'tools/autoload/tables.pl', 1), part(table, 'lib/autoload.cicili', 1),
             part(modules, 'tools/det/tables.pl', 2), part(table, 'lib/swipl-det.cicili', 1),
             part(library_module, 'tools/props/tables.pl', 2), part(table, 'lib/swipl-props.cicili', 1)|XParts].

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
lk_place_check(W, Name, Src) :- lk_place_check(W, Name, Src, _).

lk_place_check(W, Name, Src, Moves) :-
    atom_concat(W, '/cocolog', Exe),
    tiers_read(W, 'HEAD', Exe, Ts0),
    lk_module(Src, _, Exports),
    lk_moves(W, Ts0, Name, Exports, Moves),
    lk_tiers_moved(Ts0, Moves, Ts),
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

%% (2.49.0) AN EXPORT THE TARGET DEFINES AS CLAUSES OF A PROLOG HALF MOVES
%% INTO THE CARRIED LIBRARY. Where swipl defines the export in the library
%% being carried (tiers_swipl_module/2) and the target defines it in tier
%% 1 by clauses of a module's Prolog half (a string of the half's
%% DEFPARAMETER whose clause's head is the export), the two would be one
%% predicate in the target's one namespace, the library's clauses joining
%% the half's: Cocolog's builtins hold `random(R) :- R is random_float.',
%% swipl's library(random) the same clause, and a carried random/1 answered
%% twice. The carry takes the half's clauses out, and the comment block
%% right before them where its first line names the export; the library's
%% export is reached by its first call, as the library's others are. An
%% export the target defines any other way (a C row, a library of its
%% own) stays a clash.
lk_moves(W, Ts, Name, Exports, Moves) :-
    findall(move(PI, File), ( member(PI, Exports),
                              tiers_place(Ts, PI, library(Name), there(Lib, 1, compiled)),
                              memberchk(lib(Lib, 1, compiled, File, _), Ts),
                              lk_half_text(W, File, T),
                              lk_half_clauses(T, PI, [_|_]),
                              catch(tiers_swipl_module(PI, library(Name)), _, fail) ),
            Moves).

%% the tiers with the moved exports taken out of the libraries that held
%% them, as they stand once the carry is made
lk_tiers_moved(Ts, Moves, Ts1) :-
    findall(lib(L, T, Ld, F, Ks1),
            ( member(lib(L, T, Ld, F, Ks), Ts),
              findall(PI, ( member(PI, Ks), \+ memberchk(move(PI, F), Moves) ), Ks1) ),
            Ts1).

lk_half_text(W, File, T) :-
    atomic_list_concat([W, '/', File], P),
    catch(read_file_to_codes(P, Cs), _, fail),
    atom_codes(T, Cs).

%% the line numbers of the half's clauses whose head is N/A, each clause
%% the string lines from one whose text begins a clause to the one that
%% ends with its full stop
lk_half_clauses(T, N/A, Lines) :-
    atomic_list_concat(Ls, '\n', T),
    lk_half_strings(Ls, 1, out, Ss),
    lk_half_group(Ss, Cls),
    findall(Ks, ( member(cl(Ks, Text), Cls),
                  catch(term_to_atom(C, Text), _, fail),
                  lk_clause_head(C, H), callable(H), functor(H, N, A) ),
            Kss),
    append(Kss, Lines).

%% Ss: s(K, Content) for each string line inside a *X-prolog*
%% DEFPARAMETER, K its line number, Content the string's text unescaped
lk_half_strings([], _, _, []).
lk_half_strings([L|Ls], K, St, Ss) :-
    K1 is K + 1,
    (   St == out
    ->  (   sub_atom(L, 0, _, _, '(DEFPARAMETER *'), sub_atom(L, _, _, _, '-prolog*')
        ->  St1 = in ; St1 = out ),
        Ss = Ss1
    ;   (   sub_atom(L, 0, 1, _, '(') -> St1 = out, Ss = Ss1
        ;   lk_string_line(L, C) -> St1 = in, Ss = [s(K, C)|Ss1]
        ;   St1 = in, Ss = Ss1
        )
    ),
    lk_half_strings(Ls, K1, St1, Ss1).

%% a line that is one string literal, closers after it allowed: its text
lk_string_line(L, C) :-
    atom_codes(L, Cs0),
    lk_skip_blanks(Cs0, [0'"|Cs1]),
    append(Body, [0'"|Rest], Cs1),
    lk_closers(Rest),
    \+ lk_ends_escaped(Body), !,
    lk_unescape(Body, U),
    atom_codes(C, U).

lk_skip_blanks([C|Cs], R) :- ( C =:= 32 ; C =:= 9 ), !, lk_skip_blanks(Cs, R).
lk_skip_blanks(Cs, Cs).

lk_closers([]).
lk_closers([C|Cs]) :- ( C =:= 0') ; C =:= 32 ; C =:= 9 ), lk_closers(Cs).

lk_ends_escaped(Body) :- append(_, [0'\\], Body).

lk_unescape([], []).
lk_unescape([0'\\, C|Cs], [C|Us]) :- !, lk_unescape(Cs, Us).
lk_unescape([C|Cs], [C|Us]) :- lk_unescape(Cs, Us).

%% the strings grouped into clauses: a clause ends with a string whose
%% text ends with a full stop
lk_half_group([], []).
lk_half_group(Ss, [cl(Ks, Text)|Cls]) :-
    lk_half_take(Ss, Ks, Ts, Rest),
    atomic_list_concat(Ts, ' ', Text),
    lk_half_group(Rest, Cls).

lk_half_take([s(K, C)|Ss], [K|Ks], [C|Cs], Rest) :-
    (   lk_text_ends_clause(C) -> Ks = [], Cs = [], Rest = Ss
    ;   Ss == [] -> Ks = [], Cs = [], Rest = []
    ;   lk_half_take(Ss, Ks, Cs, Rest)
    ).

lk_text_ends_clause(C) :-
    atom_codes(C, Cs), reverse(Cs, R),
    lk_skip_blanks(R, [0'.|_]).

lk_clause_head((:- _), none) :- !.
lk_clause_head((H :- _), H) :- !.
lk_clause_head((H --> _), H) :- !.
lk_clause_head(H, H).

%% the carry's move: the half's clauses of each moved export taken out of
%% its file, with the comment lines right before them where the first of
%% them names the export (`;; ---- random/1 ----')
lk_move(W, move(N/A, File), part(moved(N/A), File, Count)) :-
    lk_half_text(W, File, T0),
    lk_half_clauses(T0, N/A, Ks0),
    atomic_list_concat(Ls, '\n', T0),
    format(atom(PIT), '~w/~w', [N, A]),
    lk_comment_before(Ls, Ks0, PIT, Cs),
    append(Ks0, Cs, Ks1), sort(Ks1, Ks2),
    lk_blank_after(Ls, Ks2, Ks),
    findall(L, ( nth1(K, Ls, L), \+ memberchk(K, Ks) ), Ls1),
    atomic_list_concat(Ls1, '\n', T),
    lk_write_file(W, File, T),
    length(Ks, Count).

%% the `;;' lines right before the first clause line, where the first of
%% them names the export; none else
lk_comment_before(Ls, [K0|_], PIT, Cs) :-
    K1 is K0 - 1,
    lk_comment_up(Ls, K1, [], Up),
    (   Up = [F|_], nth1(F, Ls, FL), sub_atom(FL, _, _, _, PIT)
    ->  Cs = Up ; Cs = [] ).
lk_comment_before(_, [], _, []).

lk_comment_up(Ls, K, Acc, Up) :-
    (   K >= 1, nth1(K, Ls, L), atom_codes(L, Cs0), lk_skip_blanks(Cs0, [0';, 0';|_])
    ->  K1 is K - 1, lk_comment_up(Ls, K1, [K|Acc], Up)
    ;   Up = Acc
    ).

%% a blank line after the lines taken out goes too where one stands
%% before them: no two blank lines where the clauses stood
lk_blank_after(Ls, Ks0, Ks) :-
    Ks0 = [F|_], last(Ks0, L),
    B is F - 1, A is L + 1,
    (   nth1(B, Ls, BL), lk_blank(BL), nth1(A, Ls, AL), lk_blank(AL)
    ->  append(Ks0, [A], Ks) ; Ks = Ks0 ).

lk_blank(L) :- atom_codes(L, Cs), lk_skip_blanks(Cs, []).

%% ---- the lesson (2.49.0) -------------------------------------------------------
%%
%% The target's rule (its CLAUDE.md, repo_rule new_library): "A new library
%% gets a tutorial in the same commit (tutorials/library/NN-name.pl)". The
%% kind writes the lesson from the specification, as it writes the test:
%% each goal a claim whose answers are swipl 9.0.4's (the specification's
%% required/3), the values of the goal's variables that every answer binds
%% ground, one list an answer, `yes' where an answer binds none; a goal
%% that fails has none. Each claim is a predicate of its own (a main of
%% forty claims would pass a page), its variables named with the claim's
%% number (a clause has one scope), a variable the claim names once `_'.
%% The lesson's helper is the must/3 every lesson carries, its last line
%% `done'. The tutorials' README gets the lesson's row, after the last.
%%
%%     lk_lesson(+W, +Name, +Src, +Goals, +Facts, -Parts)

lk_lesson(W, Name, Src, Goals, Facts, [part(lesson, Rel, NC), part(lesson_row, 'tutorials/library/README.md', 1)]) :-
    lk_lesson_number(W, Name, Num),
    (   Num < 10 -> format(atom(Base), '0~w-~w', [Num, Name]) ; format(atom(Base), '~w-~w', [Num, Name]) ),
    atomic_list_concat(['tutorials/library/', Base, '.pl'], Rel),
    lk_module(Src, _, Exports),
    lk_module_title(Src, Title),
    findall(C, ( member(g(I, GT, _, _), Goals),
                 memberchk(required(_, I, RT), Facts),
                 lk_claim(I, GT, RT, C) ), Cs),
    length(Cs, NC),
    findall(Hd, ( member(claim(Hd, _), Cs) ), Heads),
    findall(Cl, member(claim(_, Cl), Cs), Clauses),
    lk_lesson_text(Num, Name, Base, Title, Exports, Heads, Clauses, Text),
    lk_write_file(W, Rel, Text),
    file_base_name(Src, SB),
    length(Exports, NE),
    format(atom(Row), '| ~w | `lib/swipl/~w` | swipl''s library(~w), ~w: its ~w exports, each claim a goal and the answers swipl 9.0.4 gives it (~w claims, written by the reasoning from the task''s specification) | nothing to load: the first call of an export reads the library, as swipl''s autoloader does |',
           [Base, SB, Name, Title, NE, NC]),
    lk_edit(W, 'tutorials/library/README.md', lk_lesson_row(Base, Row)).

%% the lesson's number: the one a lesson of the library has already, else
%% one past the highest
lk_lesson_number(W, Name, Num) :-
    atomic_list_concat([W, '/tutorials/library'], Dir),
    directory_files(Dir, Fs),
    findall(N-B, ( member(F, Fs), file_name_extension(B, pl, F),
                   atomic_list_concat([NT|Rest], '-', B), Rest \== [],
                   catch(atom_number(NT, N), _, fail), integer(N) ), NBs),
    (   member(N0-B0, NBs), atomic_list_concat([_|R0], '-', B0), atomic_list_concat(R0, '-', Name)
    ->  Num = N0
    ;   findall(N, member(N-_, NBs), Ns), max_list(Ns, Max), Num is Max + 1
    ).

%% the title of the library's module documentation (`/** <module> Title')
lk_module_title(Src, Title) :-
    read_file_to_codes(Src, Cs), atom_codes(T, Cs),
    (   sub_atom(T, B, _, _, '/** <module> '),
        B1 is B + 13, sub_atom(T, B1, _, 0, R),
        sub_atom(R, E, 1, _, '\n'), !,
        sub_atom(R, 0, E, _, Title0),
        split_string(Title0, "", " \t", [TS]), atom_string(Title, TS)
    ->  true
    ;   Title = 'its predicates'
    ).

%% (a goal swipl raises an error of is a claim that it raises it, its
%% formal; one that raises a formal with a variable in it is no claim)
lk_claim(I, GT, RT, claim(Head, Clause)) :-
    catch(term_to_atom(error(F), RT), _, fail), !,
    ground(F),
    catch(read_term_from_atom(GT, G, [variable_names(Vs)]), _, fail),
    format(atom(Head), 'claim_~w', [I]),
    lk_claim_vars(G, Vs, [], I, VNs),
    term_variables(G, GVs),
    lk_anon(GVs, VNs, Anon),
    append(VNs, Anon, VNs1),
    WO = [quoted(true), variable_names(VNs1), spacing(next_argument), priority(999)],
    with_output_to(atom(GoalT), write_term(G, WO)),
    with_output_to(atom(FT), write_term(raised(F), [quoted(true), spacing(next_argument)])),
    atom_concat(GT, ' raises', Label),
    format(atom(Clause),
           '~w :-~n    format("~~n-- ~~w~~n", [~q]),~n    catch(( findall(yes, ~w, _), Got = none ), error(Ball, _), Got = raised(Ball)),~n    must(~q, Got, ~w).~n',
           [Head, GT, GoalT, Label, FT]).
%% claim(Head, ClauseText) of goal I: GT its text, RT swipl's answers
lk_claim(I, GT, RT, claim(Head, Clause)) :-
    catch(term_to_atom(answers(As, _), RT), _, fail),
    catch(read_term_from_atom(GT, G, [variable_names(Vs)]), _, fail),
    lk_claim_names(G, Vs, As, Names),
    findall(Want, ( member(A, As), copy_term(G-Vs, G1-Vs1), G1 = A,
                    lk_claim_values(Names, Vs1, Want) ), Wants),
    format(atom(Head), 'claim_~w', [I]),
    lk_claim_vars(G, Vs, Names, I, VNs),
    (   Names == [] -> Template = yes
    ;   lk_names_vars(Names, Vs, Template)
    ),
    term_variables(G, GVs),
    lk_anon(GVs, VNs, Anon),
    append(VNs, Anon, VNs1),
    WO = [quoted(true), variable_names(VNs1), spacing(next_argument), priority(999)],
    with_output_to(atom(GoalT), write_term(G, WO)),
    with_output_to(atom(TempT), write_term(Template, WO)),
    with_output_to(atom(WantT), write_term(Wants, [quoted(true), spacing(next_argument)])),
    (   Names == [] -> NT = '' ; atomic_list_concat(Names, ', ', NT0), atom_concat(': ', NT0, NT) ),
    atom_concat(GT, NT, Label),
    format(atom(Clause),
           '~w :-~n    format("~~n-- ~~w~~n", [~q]),~n    findall(~w, ~w, Got),~n    must(~q, Got, ~w).~n',
           [Head, GT, TempT, GoalT, Label, WantT]).

%% the names whose values every answer binds ground, in the goal's order;
%% none where the goal has no answer
lk_claim_names(_, _, [], []) :- !.
lk_claim_names(G, Vs, As, Names) :-
    findall(N, ( member(N=_, Vs),
                 forall(member(A, As),
                        ( copy_term(G-Vs, G1-Vs1), G1 = A, memberchk(N=V1, Vs1), ground(V1) )) ),
            Names).

lk_claim_values([], _, yes) :- !.
lk_claim_values(Names, Vs, Values) :-
    findall(V, ( member(N, Names), memberchk(N=V, Vs) ), Values).

%% the goal's names renamed with the claim's number; one the clause names
%% once is `_'
lk_claim_vars(_, [], _, _, []).
lk_claim_vars(G, [N=V|Vs], Names, I, [NN=V|VNs]) :-
    (   memberchk(N, Names) -> format(atom(NN), '~w~w', [N, I])
    ;   lk_occurrences(V, G, K), K > 1 -> format(atom(NN), '~w~w', [N, I])
    ;   NN = '_'
    ),
    lk_claim_vars(G, Vs, Names, I, VNs).

%% the values of the names, the goal's own variables (no copy)
lk_names_vars([], _, []).
lk_names_vars([N|Ns], Vs, [V|Ts]) :- memberchk(N=V, Vs), lk_names_vars(Ns, Vs, Ts).

%% each variable of the goal the names do not name, written `_'
lk_anon([], _, []).
lk_anon([V|Vs], VNs, As) :-
    (   member(_=V1, VNs), V1 == V -> As = As1 ; As = ['_'=V|As1] ),
    lk_anon(Vs, VNs, As1).

lk_occurrences(V, T, K) :-
    findall(x, ( lk_sub_var(S, T), S == V ), Xs),
    length(Xs, K).

lk_sub_var(T, T) :- var(T), !.
lk_sub_var(S, T) :- compound(T), arg(_, T, A), lk_sub_var(S, A).

lk_lesson_text(Num, Name, Base, Title, Exports, Heads, Clauses, Text) :-
    findall(E, ( member(N/A, Exports), format(atom(E), '~w/~w', [N, A]) ), ETs),
    atomic_list_concat(ETs, ', ', ET),
    lk_wrap(ET, 70, ELs),
    findall(L, ( member(L0, ELs), atom_concat('%% ', L0, L) ), ELs1),
    atomic_list_concat(ELs1, '\n', EText),
    findall(L, ( member(H, Heads), format(atom(L), '    ~w,', [H]) ), HLs),
    atomic_list_concat(HLs, '\n', HText),
    atomic_list_concat(Clauses, '\n', CText),
    format(atom(Text),
'%% LIBRARY ~w -- library(~w): ~w~n%%~n%%     ./cocolog run tutorials/library/~w.pl main~n%%~n%% NO IMPORT NEEDED. swipl''s own file, carried unedited in lib/swipl, and~n%% read the first time one of its exports is called, as swipl''s autoloader~n%% reads it. Its exports:~n%%~n~w~n%%~n%% EACH CLAIM IS A GOAL AND THE ANSWERS swipl 9.0.4 GIVES IT: the values of~n%% the goal''s variables that every answer binds, one list an answer (`yes''~n%% where an answer binds none); a goal that fails has none. The reasoning~n%% wrote this lesson from the task''s specification (its~n%% coding/repo/library_kind.pl), as it wrote the test that holds the same~n%% goals to swipl.~n~nmain :-~n~w~n    format("~~ndone~~n").~n~n~w~n%% ---- the helper every lesson here carries ------------------------------~n%% REPEATED ON PURPOSE, in every file: a tutorial you can copy anywhere~n%% and run. `must/3'' IS WHY THESE FILES ARE TESTS: every claim is a goal~n%% that has to hold, and `main'' FAILS, naming both answers, where one~n%% does not.~nmust(Label, Got, Want) :-~n    (   Got == Want~n    ->  format("   ~~w = ~~q~~n", [Label, Got])~n    ;   format("   ~~w = ~~q  BUT THIS LESSON SAYS ~~q~~n", [Label, Got, Want]),~n        fail~n    ).~n',
           [Num, Name, Title, Base, EText, HText, CText]).

%% a text cut into lines of at most W characters, at its spaces
lk_wrap(T, W, Ls) :-
    atomic_list_concat(Ws, ' ', T),
    lk_wrap_(Ws, W, '', Ls).
lk_wrap_([], _, Cur, Ls) :- ( Cur == '' -> Ls = [] ; Ls = [Cur] ).
lk_wrap_([X|Xs], W, Cur, Ls) :-
    (   Cur == '' -> Next = X ; atomic_list_concat([Cur, ' ', X], Next) ),
    atom_length(Next, L),
    (   L > W, Cur \== '' -> Ls = [Cur|Ls1], lk_wrap_([X|Xs], W, '', Ls1)
    ;   lk_wrap_(Xs, W, Next, Ls)
    ).

%% the lesson's row in the tutorials' README, after the last lesson's row;
%% a row of the lesson there already is replaced
lk_lesson_row(Base, Row, T0, T) :-
    atomic_list_concat(Ls0, '\n', T0),
    atom_concat('| ', Base, Own),
    exclude([L]>>sub_atom(L, 0, _, _, Own), Ls0, Ls1),
    findall(I, ( nth1(I, Ls1, L), lk_lesson_line(L) ), Is), last(Is, Last),
    findall(L, ( nth1(I, Ls1, L0), ( L = L0 ; I == Last, L = Row ) ), Ls),
    atomic_list_concat(Ls, '\n', T).

lk_lesson_line(L) :-
    sub_atom(L, 0, 2, _, '| '),
    sub_atom(L, 2, 2, _, D), atom_codes(D, [A, B]),
    code_type(A, digit), code_type(B, digit).

%% ---- the tree's lint (2.49.0) --------------------------------------------------
%%
%% The target's rule: the whole tree lints clean (test/lint.pl), a form a
%% file commits on purpose acknowledged on the line before it, `% cocolint:
%% ID -- why'. A carried file is read by the linter as tier 1 (its
%% blocklist reads lib/swipl/*.pl), so a file of the tree that defines a
%% name the carried file defines is a new N1 finding. The kind lints the
%% files that define one of those names, with the target's own linter, and
%% acknowledges each N1 that names the carried file where it can say why,
%% at the end of the finding's line,
%% from the file itself:
%%
%%   hook      the line's head is M:N, and the file declares M:N multifile:
%%             a clause of a hook the carried file adds to as well (the
%%             linter reads the carried file's `M:N' as user's N)
%%   no_call   the file calls no export of the library that it does not
%%             define itself: the library, read by a first call of an
%%             export, never joins the file's clauses
%%
%% A finding with no such reason stays, and the lint case says it.
%%
%%     lk_lint_acks(+W, +Name, +Src, -Parts)

lk_lint_acks(W, Name, Src, Parts) :-
    file_base_name(Src, Base),
    lk_defined_names(Src, Names),
    lk_name_files(W, Names, Files),
    (   Files == []
    ->  Parts = []
    ;   lk_lint_findings(W, Files, Base, Fs),
        lk_module(Src, _, Exports),
        findall(F-L-Why, ( member(f(F, L, K), Fs), lk_ack_reason(W, F, L, K, Name, Exports, Why) ), FLWs0),
        sort(FLWs0, FLWs),
        findall(F, member(F-_-_, FLWs), AFs0), sort(AFs0, AFs),
        findall(part(lint_ack, F, K),
                ( member(F, AFs),
                  findall(L-Why, member(F-L-Why, FLWs), LWs),
                  lk_ack_insert(W, F, LWs),
                  length(LWs, K) ),
                Parts)
    ).

%% the names the carried file's clauses define, their qualifiers off, as
%% the linter reads them (a grammar rule's two more arguments)
lk_defined_names(Src, Names) :-
    lk_terms(Src, Ts),
    findall(N, ( member(T, Ts), T \= (:- _), lk_clause_name(T, N) ), Ns0),
    sort(Ns0, Names).

lk_clause_name((H --> _), N) :- !, lk_unqualify(H, H1), callable(H1), functor(H1, N, _).
lk_clause_name((H :- _), N) :- !, lk_unqualify(H, H1), callable(H1), functor(H1, N, _).
lk_clause_name(H, N) :- lk_unqualify(H, H1), callable(H1), functor(H1, N, _).

lk_unqualify(M:H, H1) :- atom(M), !, lk_unqualify(H, H1).
lk_unqualify(H, H).

%% the .pl files of the tree (lib/swipl apart) with a line that begins a
%% clause of one of the names, qualified or not
lk_name_files(W, Names, Files) :-
    include(lk_plain_name, Names, Ns),
    (   Ns == [] -> Files = []
    ;   atomic_list_concat(Ns, '|', Alt),
        format(atom(Re), '^([a-z][a-zA-Z0-9_]*:)?(~w)( *\\(| *:-| *-->| *\\.)', [Alt]),
        codegen_shell_quote(W, QW), codegen_shell_quote(Re, QRe),
        format(atom(Cmd), 'cd ~w && git grep -l -E ~w -- ''*.pl'' '':!lib/swipl'' 2>/dev/null', [QW, QRe]),
        proc_run(Cmd, 120000, Out, _),
        atom_codes(A, Out),
        atomic_list_concat(Ls, '\n', A),
        exclude(==(''), Ls, Files)
    ).

lk_plain_name(N) :-
    atom_codes(N, [C|Cs]), code_type(C, lower),
    forall(member(D, Cs), ( code_type(D, alnum) ; D =:= 0'_ )).

%% the linter's N1 findings over Files that name the carried file:
%% f(File, Line, Key)
lk_lint_findings(W, Files, Base, Fs) :-
    atom_concat(W, '/cocolog', Bin),
    findall(Q, ( member(F, Files), codegen_shell_quote(F, Q) ), Qs),
    atomic_list_concat(Qs, ' ', QT),
    codegen_shell_quote(W, QW), codegen_shell_quote(Bin, QB),
    format(atom(Cmd), 'cd ~w && COCOLOG_BIN=~w sh tools/cocolint/lint.sh ~w 2>&1', [QW, QB, QT]),
    proc_run(Cmd, 600000, Out, _),
    atom_codes(A, Out),
    atomic_list_concat(Ls, '\n', A),
    atomic_list_concat(['is already defined by lib/swipl/', Base], By),
    findall(f(F, L, K), ( member(Ln, Ls), sub_atom(Ln, _, _, _, ' HARD N1 '), sub_atom(Ln, _, _, _, By),
                          lk_finding_place(Ln, W, F, L, K) ), Fs0),
    sort(Fs0, Fs).

lk_finding_place(Ln, W, F, L, K) :-
    sub_atom(Ln, B, _, _, ' HARD N1 '), !,
    sub_atom(Ln, 0, B, _, Place),
    atomic_list_concat(Ps, ':', Place),
    append(FPs, [LT, _], Ps),
    atomic_list_concat(FPs, ':', F0),
    atom_number(LT, L),
    (   atom_concat(W, '/', WS), atom_concat(WS, F, F0) -> true ; F = F0 ),
    sub_atom(Ln, Q0, _, _, '`'), Q1 is Q0 + 1,
    sub_atom(Ln, Q1, _, 0, R), sub_atom(R, E, _, _, ''''), !,
    sub_atom(R, 0, E, _, K).

%% the reason a finding at File:Line is acknowledged
lk_ack_reason(W, F, L, K, Name, Exports, Why) :-
    atomic_list_concat([W, '/', F], P),
    read_file_to_codes(P, Cs), atom_codes(T, Cs),
    atomic_list_concat(Ls, '\n', T),
    nth1(L, Ls, Line),
    (   lk_hook_line(Line, T, M, N)
    ->  format(atom(Why), 'a clause of the multifile hook ~w:~w, which library(~w) adds to as well: no ~w of user''s', [M, N, Name, K])
    ;   catch(lk_terms(P, Ts), _, fail),
        lk_file_defines(Ts, Defs),
        lk_file_calls(Ts, Calls),
        \+ ( member(E, Exports), \+ memberchk(E, Defs), memberchk(E, Calls) )
    ->  format(atom(Why), 'library(~w) is read by a first call of one of its exports, and this file calls none it does not define', [Name])
    ).

%% a line `M:N(...' or `M:N -->' whose file declares M:N multifile
lk_hook_line(Line, T, M, N) :-
    atom_codes(Line, Cs),
    append(MCs, [0':|Rest], Cs), MCs \== [],
    atom_codes(M, MCs), lk_plain_name(M),
    append(NCs, [C|_], Rest), \+ code_type(C, csym), NCs \== [], !,
    atom_codes(N, NCs),
    format(atom(Decl), '~w:~w/', [M, N]),
    sub_atom(T, _, _, _, multifile), sub_atom(T, _, _, _, Decl).

lk_file_defines(Ts, Defs) :-
    findall(N/A, ( member(T, Ts), T \= (:- _), lk_clause_pi(T, N/A) ), Ds0),
    sort(Ds0, Defs).

lk_clause_pi((H --> _), N/A) :- !, lk_unqualify(H, H1), callable(H1), functor(H1, N, A0), A is A0 + 2.
lk_clause_pi((H :- _), N/A) :- !, lk_unqualify(H, H1), callable(H1), functor(H1, N, A).
lk_clause_pi(H, N/A) :- lk_unqualify(H, H1), callable(H1), functor(H1, N, A).

%% every callable subterm of the clauses' bodies and the directives: what
%% the file may call (a term in an argument too, which can only add calls)
lk_file_calls(Ts, Calls) :-
    findall(N/A, ( member(T, Ts), lk_ack_body(T, B), lk_callable_sub(B, S), functor(S, N, A) ), Cs0),
    sort(Cs0, Calls).

lk_ack_body((:- B), B) :- !.
lk_ack_body((_ :- B), B) :- !.
lk_ack_body((_ --> B), B) :- !.

lk_callable_sub(T, T) :- callable(T).
lk_callable_sub(T, S) :- compound(T), arg(_, T, A), nonvar(A), lk_callable_sub(A, S).

%% the acknowledgements put in, each at the end of its line: a line of its
%% own would move every line after it, and a check that names a line of
%% the file (test/flowchart.pl names faults.pl's) would read another
lk_ack_insert(W, F, LWs) :-
    atomic_list_concat([W, '/', F], P),
    read_file_to_codes(P, Cs), atom_codes(T, Cs),
    atomic_list_concat(Ls, '\n', T),
    findall(X, ( nth1(I, Ls, Ln),
                 (   member(I-Why, LWs) -> format(atom(X), '~w   % cocolint: N1 -- ~w', [Ln, Why])
                 ;   X = Ln ) ), Ls1),
    atomic_list_concat(Ls1, '\n', T1),
    lk_write_file(W, F, T1).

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

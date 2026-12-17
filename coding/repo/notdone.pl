%% coding/repo/notdone.pl -- A NOT DONE ITEM AS A MEASURED SPECIFICATION
%% (2.29.0; REPOSITORY-PLAN.md, stage 3).
%%
%% Cocolog's NOTDONE.md, read at a commit with git and no model: each item
%% (`- **Title** (release)' under a section before "Kept on purpose"), its
%% code spans, and the notes section it points to (`The section "X"'):
%% that section's declarations (a ```prolog block of `:- G.'), its tables
%% (a `text' column is a text to READ, a `term' column a term to WRITE
%% with the writer the next column names) and its other code spans, but
%% for the subsections of a plan. From them goals are made, as TEXT
%% (nd_span_goals/3):
%%
%%     Name/Arity               a probe: its call's formal error, or none
%%                              (nd_probe/3)
%%     :- G                     G, run alone
%%     a call of a predicate    run alone, where the commit's model
%%     swipl's system has         (discover.pl) has swipl's system
%%                              predicate of that name and arity
%%     any other text           term_to_atom(T, Text), its reading
%%
%% and a file's name (`pl-read.c') is no goal. More goals may come from
%% elsewhere -- a model, a review -- as TEXT too (Proposals): what any goal
%% must do is never taken from where it came from, it is swipl's answer,
%% run by the oracle (oracle.pl). The specification is facts:
%%
%%     task(Item, Title, Releases)
%%     goal(Item, Id, Prelude, GoalText)
%%     current(Item, Id, CocologAnswer)    the build under test's answer
%%     required(Item, Id, SwiplAnswer)     swipl 9.0.4's
%%     evidence(Item, Id, notes(File, Line))  or proposal(From)
%%
%% and an item's ACCEPTANCE set is its goals whose two answers differ, its
%% REGRESSION set those that are the same now.
%%
%%     notdone_items(+Checkout, +Commit, -Items)
%%     notdone_spec(+Checkout, +Commit, +Title, +Proposals, -Spec)
%%         (since 2.40.0 Title may be Name/Arity of a predicate the target
%%         does not define and NOTDONE.md does not list: its probe and the
%%         proposals' goals)
%%     notdone_measure(+Spec, +OracleOptions, -Facts)
%%     notdone_sets(+Facts, -Acceptance, -Regression)

:- use_module(library(process)).
:- use_module(library(reasoning/coding/repo/oracle)).
:- use_module(library(reasoning/coding/repo/discover)).

%% ---- the file ------------------------------------------------------------

%% the lines of NOTDONE.md at Commit, blank ones too, so that a line's
%% number is its place
nd_lines(Checkout, Commit, Lines) :-
    format(atom(Cmd), 'cd ''~w'' && exec git show ~w:NOTDONE.md 2>/dev/null',
           [Checkout, Commit]),
    proc_run(Cmd, 60000, Out, 0),
    atom_codes(A, Out),
    atomic_list_concat(Lines, '\n', A).

%% ---- the items -----------------------------------------------------------
%%
%% item(Title, Releases, Section, Line, Spans, Notes): Spans the code spans
%% of the item's lines as S-LineNo, Notes the title of the section it
%% points to, or ''.

notdone_items(Checkout, Commit, Items) :-
    nd_lines(Checkout, Commit, Lines),
    nd_items(Lines, Items).

nd_items(Lines, Items) :-
    findall(N-L, nth1(N, Lines, L), NLs),
    nd_walk(NLs, '', Items).

nd_walk([], _, []).
nd_walk([N-L|Rest], Section, Items) :-
    (   atom_concat('## ', S, L)
    ->  (   nd_last_section(S)
        ->  Items = []
        ;   nd_walk(Rest, S, Items)
        )
    ;   Section \== '',
        atom_concat('- **', T0, L)
    ->  nd_item_lines(Rest, More, Rest1),
        nd_item(N, L, T0, More, Section, Item),
        Items = [Item|Items1],
        nd_walk(Rest1, Section, Items1)
    ;   nd_walk(Rest, Section, Items)
    ).

nd_last_section('Kept on purpose').
nd_last_section('Not re-checked').
nd_last_section('Closed since').

%% an item's further lines: indented, up to a blank line or the next item
nd_item_lines([N-L|Rest], [N-L|More], Rest1) :-
    sub_atom(L, 0, 2, _, '  '), !,
    nd_item_lines(Rest, More, Rest1).
nd_item_lines(Rest, [], Rest).

nd_item(N, L, T0, More, Section, item(Title, Releases, Section, N, Spans, Notes)) :-
    sub_atom(T0, B, 2, _, '**'), !,
    sub_atom(T0, 0, B, _, Title0),
    atomic_list_concat(TParts, '`', Title0),
    atomic_list_concat(TParts, Title),
    S0 is B + 2,
    sub_atom(T0, S0, _, 0, After),
    (   sub_atom(After, 0, 2, _, ' ('),
        sub_atom(After, E, 1, _, ')')
    ->  L2 is E - 2,
        sub_atom(After, 2, L2, _, Paren),
        nd_releases(Paren, Releases)
    ;   Releases = []
    ),
    findall(S-LN, ( member(LN-LL, [N-L|More]), nd_spans(LL, Ss), member(S, Ss) ), Spans),
    findall(LL, member(_-LL, More), MoreTexts),
    atomic_list_concat([L|MoreTexts], ' ', All),
    (   sub_atom(All, P, _, _, 'The section "'),
        P1 is P + 13,
        sub_atom(All, P1, _, 0, R),
        sub_atom(R, Q, 1, _, '"'), !,
        sub_atom(R, 0, Q, _, Notes0)
    ->  nd_squash(Notes0, Notes)
    ;   Notes = ''
    ).

%% each release named: N.N.N
nd_releases(Paren, Rs) :-
    split_string(Paren, ' ,;()', ' ,;()', Words),
    findall(R, ( member(W, Words), atom_string(R, W),
                 atomic_list_concat([A, B, C], '.', R),
                 maplist(nd_number, [A, B, C]) ),
            Rs).

nd_number(A) :- atom_number(A, N), integer(N).

%% the code spans of a line, `\|' read as `|'
nd_spans(L, Spans) :-
    atomic_list_concat(Parts, '`', L),
    findall(S, ( nth0(I, Parts, S0), I mod 2 =:= 1, S0 \== '',
                 atomic_list_concat(Ps, '\\|', S0), atomic_list_concat(Ps, '|', S) ),
            Spans).

%% ---- the notes section ----------------------------------------------------

%% nd_notes(+Lines, +Title, -Prelude, -Rows, -Spans): Prelude p(Goal, Line);
%% Rows r(Mode, Text, Line), Mode read or write(Directive); Spans S-Line
nd_notes(_, '', [], [], []) :- !.
nd_notes(Lines, Title, Prelude, Rows, Spans) :-
    atom_concat('## ', Title, Head),
    nth1(N0, Lines, Head), !,
    findall(N-L, ( nth1(N, Lines, L), N > N0 ), After),
    nd_section_body(After, Body),
    nd_notes_walk(Body, none, prose, Prelude, Rows, Spans).
nd_notes(_, _, [], [], []).

nd_section_body([], []).
nd_section_body([_-L|_], []) :- sub_atom(L, 0, 3, _, '## '), !.
nd_section_body([X|Xs], [X|Ys]) :- nd_section_body(Xs, Ys).

%% State: prose, code, skip (a plan's subsection), or table(Mode)
nd_notes_walk([], _, _, [], [], []).
nd_notes_walk([N-L|Rest], Header, State, Prelude, Rows, Spans) :-
    (   atom_concat('### ', H, L)
    ->  (   sub_atom(H, 0, _, _, 'The plan') -> S1 = skip ; S1 = prose ),
        nd_notes_walk(Rest, Header, S1, Prelude, Rows, Spans)
    ;   State == skip
    ->  nd_notes_walk(Rest, Header, skip, Prelude, Rows, Spans)
    ;   sub_atom(L, 0, 3, _, '```')
    ->  (   State == code -> S1 = prose ; S1 = code ),
        nd_notes_walk(Rest, Header, S1, Prelude, Rows, Spans)
    ;   State == code
    ->  findall(p(G, N), nd_directive(L, G), Ps),
        append(Ps, Prelude1, Prelude),
        nd_notes_walk(Rest, Header, code, Prelude1, Rows, Spans)
    ;   sub_atom(L, 0, 1, _, '|')
    ->  nd_cells(L, Cells),
        (   Cells = [C1|_], sub_atom(C1, 0, 3, _, '---')
        ->  nd_notes_walk(Rest, Header, State, Prelude, Rows, Spans)
        ;   State = table(Mode)
        ->  Cells = [First|_],
            nd_spans(First, Ss),
            findall(r(Mode, S, N), member(S, Ss), Rs),
            append(Rs, Rows1, Rows),
            nd_notes_walk(Rest, Header, State, Prelude, Rows1, Spans)
        ;   nd_table_mode(Cells, Mode)
        ->  nd_notes_walk(Rest, Header, table(Mode), Prelude, Rows, Spans)
        ;   nd_notes_walk(Rest, Header, State, Prelude, Rows, Spans)
        )
    ;   (   State = table(_) -> S1 = prose ; S1 = State ),
        nd_spans(L, Ss),
        findall(S-N, member(S, Ss), SNs),
        append(SNs, Spans1, Spans),
        nd_notes_walk(Rest, Header, S1, Prelude, Rows, Spans1)
    ).

%% each `:- G.' of a line of declarations, a comment after them dropped
nd_directive(L, G) :-
    atomic_list_concat(Parts, ':-', L),
    Parts = [_|Gs],
    member(G0, Gs),
    (   sub_atom(G0, P, 1, _, '%') -> sub_atom(G0, 0, P, _, G1) ; G1 = G0 ),
    nd_squash(G1, G2),
    sub_atom(G2, B, 1, 0, '.'),
    sub_atom(G2, 0, B, _, G).

%% the cells of a table row, `\|' kept inside its cell
nd_cells(L, Cells) :-
    atomic_list_concat(P0, '\\|', L),
    atomic_list_concat(P0, '<<bar>>', L1),
    atomic_list_concat(Cs0, '|', L1),
    findall(C, ( member(C0, Cs0), nd_squash(C0, C1), C1 \== '',
                 atomic_list_concat(Ps, '<<bar>>', C1), atomic_list_concat(Ps, '\\|', C) ),
            Cells).

%% a table's header: `text' is read, `term' written by the writer named
nd_table_mode([text|_], read).
nd_table_mode([term, W|_], write(D)) :-
    (   sub_atom(W, _, _, _, writeq) -> D = '~q'
    ;   sub_atom(W, _, _, _, print) -> D = '~p'
    ;   sub_atom(W, _, _, _, write_canonical) -> D = '~k'
    ;   D = '~w'
    ).

%% ---- the goals ----------------------------------------------------------------

%% nd_span_goals(+Facts, +Span, -Goals): Goals g(Text, Batch), Batch batch
%% or alone; [] for a file's name
nd_span_goals(_, S, []) :-
    member(Ext, ['.c', '.h', '.pl', '.md', '.cicili', '.sh']),
    sub_atom(S, _, _, 0, Ext), !.
nd_span_goals(_, S, [g(G, batch)]) :-
    nd_pi(S, Name, Arity), !,
    nd_probe(Name, Arity, G).
nd_span_goals(_, S, [g(G, alone)]) :-
    atom_concat(':-', G0, S), !,
    nd_squash(G0, G1),
    (   sub_atom(G1, B, 1, 0, '.') -> sub_atom(G1, 0, B, _, G) ; G = G1 ).
nd_span_goals(Facts, S, [g(S, alone)]) :-
    repo_head_name(S, Name),
    repo_head_arity(S, Name, Arity),
    integer(Arity),
    memberchk(def(row('swipl-system-predicates', Name, Arity, _), _, _), Facts), !.
nd_span_goals(_, S, [g(G, batch)]) :-
    nd_read_goal(S, G).

nd_pi(S, Name, Arity) :-
    atomic_list_concat([Name, A], '/', S),
    atom_codes(Name, [C|_]), C >= 0'a, C =< 0'z,
    repo_word(Name, Name),
    atom_number(A, Arity), integer(Arity), Arity >= 0.

%% a call of Name/Arity with unbound arguments, its bindings undone: L is
%% [none], or [Formal] of the error it raised. Neither the error's context
%% nor a handle it made (a swipl thread's address differs at each run) is
%% in the answer
nd_probe(Name, 0, G) :- !,
    format(atom(G), 'findall(E, catch((\\+ \\+ ~w, E = none), error(E, _), true), L)', [Name]).
nd_probe(Name, Arity, G) :-
    length(Us, Arity),
    maplist(=('_'), Us),
    atomic_list_concat(Us, ', ', Args),
    format(atom(G), 'findall(E, catch((\\+ \\+ ~w(~w), E = none), error(E, _), true), L)', [Name, Args]).

nd_read_goal(S, G) :-
    format(atom(G), 'term_to_atom(T, ~q)', [S]).

nd_write_goal(D, S, G) :-
    format(atom(G), 'format(atom(A), ~q, [~w])', [D, S]).

%% ---- the specification ----------------------------------------------------------
%%
%% spec(Item, Releases, Prelude, Goals): Prelude the goal texts run first;
%% Goals g(Id, Text, Batch, Evidence), the prelude's goals first

notdone_spec(Checkout, Commit, Title, Proposals, Spec) :-
    nd_lines(Checkout, Commit, Lines),
    nd_items(Lines, Items),
    (   memberchk(item(Title, _, _, _, _, _), Items)
    ->  nd_item_spec(Checkout, Commit, Lines, Items, Title, Proposals, Spec)
    ;   nd_pi(Title, Name, Arity)
    ->  nd_missing_spec(Title, Name, Arity, Proposals, Spec)
    ;   nd_library_title(Title)
    ->  nd_proposals_spec(Title, Proposals, Spec)
    ).

%% a predicate the target does not define, no item of NOTDONE.md (2.40.0,
%% the general acceptance: one of swipl's system predicates the target
%% does not answer, or a library's): the probe of its indicator, then the
%% proposals' goals
%% (2.49.0) a library to carry, no item of NOTDONE.md and no predicate
%% (`library(random)'): the proposals' goals alone
nd_library_title(Title) :-
    catch(term_to_atom(library(N), Title), _, fail), atom(N).

nd_proposals_spec(Title, Proposals, spec(Title, [], [], Goals)) :-
    findall(e(G, B, proposal(From)), member(proposal(From, G, B), Proposals), Es1),
    nd_dedup(Es1, [], Es),
    findall(g(Id, G, B, Ev), nth1(Id, Es, e(G, B, Ev)), Goals).

nd_missing_spec(Title, Name, Arity, Proposals, spec(Title, [], [], Goals)) :-
    nd_probe(Name, Arity, G0),
    findall(e(G, B, proposal(From)), member(proposal(From, G, B), Proposals), Es1),
    nd_dedup([e(G0, batch, missing(Title))|Es1], [], Es),
    findall(g(Id, G, B, Ev), nth1(Id, Es, e(G, B, Ev)), Goals).

nd_item_spec(Checkout, Commit, Lines, Items, Title, Proposals, spec(Title, Releases, Prelude, Goals)) :-
    memberchk(item(Title, Releases, _, _, ISpans, Notes), Items),
    repo_discover(Checkout, Commit, Facts),
    nd_notes(Lines, Notes, Ps, Rows, NSpans),
    findall(e(G, Batch, notes('NOTDONE.md', Ln)),
            (   member(p(G, Ln), Ps), Batch = pre
            ;   member(S-Ln, ISpans), nd_span_goals(Facts, S, Gs), member(g(G, Batch), Gs)
            ;   member(r(read, S, Ln), Rows), nd_read_goal(S, G), Batch = batch
            ;   member(r(write(D), S, Ln), Rows), nd_write_goal(D, S, G), Batch = batch
            ;   member(S-Ln, NSpans), nd_span_goals(Facts, S, Gs), member(g(G, Batch), Gs)
            ),
            Es0),
    findall(e(G, B, proposal(From)), member(proposal(From, G, B), Proposals), Es1),
    append(Es0, Es1, Es2),
    nd_dedup(Es2, [], Es),
    findall(g(Id, G, B, Ev), nth1(Id, Es, e(G, B, Ev)), Goals),
    findall(G, member(g(_, G, pre, _), Goals), Prelude).

%% the first goal of each text kept: a text the notes give twice is one goal
nd_dedup([], _, []).
nd_dedup([e(G, B, Ev)|Es], Seen, Out) :-
    (   memberchk(G, Seen)
    ->  nd_dedup(Es, Seen, Out)
    ;   Out = [e(G, B, Ev)|Out1],
        nd_dedup(Es, [G|Seen], Out1)
    ).

%% ---- the measure ---------------------------------------------------------------

notdone_measure(spec(Item, Releases, Prelude, Goals), Options, Facts) :-
    findall(Id-T, member(g(Id, T, pre, _), Goals), Pre),
    findall(Id-T, member(g(Id, T, batch, _), Goals), Batch),
    findall(Id-T, member(g(Id, T, alone, _), Goals), Alone),
    findall(T, member(_-T, Batch), BTexts),
    oracle_batch(Prelude, BTexts, Options, oracle(PVs, BVs)),
    findall(Id-V, ( nth1(I, Pre, Id-_), nth1(I, PVs, v(_, V)) ), A1),
    findall(Id-V, ( nth1(I, Batch, Id-_), nth1(I, BVs, v(_, V)) ), A2),
    findall(Id-V, ( member(Id-T, Alone),
                    oracle_batch(Prelude, [T], Options, oracle(_, [v(_, V)])) ),
            A3),
    append([A1, A2, A3], Answers),
    findall(F,
            (   F = task(Item, Item, Releases)
            ;   member(g(Id, T, _, Ev), Goals),
                memberchk(Id-V, Answers),
                (   V = same(X) -> C = X, S = X ; V = differ(C, S) ),
                (   F = goal(Item, Id, Prelude, T)
                ;   F = current(Item, Id, C)
                ;   F = required(Item, Id, S)
                ;   F = evidence(Item, Id, Ev)
                )
            ),
            Facts).

%% the goals whose two answers differ, and those the same now
notdone_sets(Facts, Acceptance, Regression) :-
    findall(Id, ( member(current(_, Id, C), Facts), memberchk(required(_, Id, S), Facts),
                  C \== S ), Acceptance),
    findall(Id, ( member(current(_, Id, C), Facts), memberchk(required(_, Id, S), Facts),
                  C == S ), Regression).

%% the text with its runs of spaces made one, and none at its ends (what
%% swipl's normalize_space(atom(A), T) gives; Cocolog has none)
nd_squash(T, A) :-
    split_string(T, ' \t', ' \t', Parts),
    exclude(==(""), Parts, Words),
    atomic_list_concat(Words, ' ', A).

%% (2.63.0) notdone_proposal_blocks(+File, -Blocks): the ```compare blocks of
%% a file, each block(Claim, Goals), the goals as notdone_proposals/3 reads
%% them (the work breakdown's first level, coding/repo/wbs.pl)
notdone_proposal_blocks(File, Blocks) :-
    read_file_to_codes(File, Cs),
    atom_codes(A, Cs),
    atomic_list_concat(Ls, '\n', A),
    nd_blocks(Ls, Blocks).

nd_blocks([], []).
nd_blocks([L|Ls], Blocks) :-
    (   sub_atom(L, 0, _, _, '```compare')
    ->  nd_block_lines(Ls, Body, Rest),
        nd_block_goals(['```compare'|Body], out, Gs),
        (   member(CL, Body), nd_squash(CL, CL1), sub_atom(CL1, 0, _, _, 'claim('),
            catch(term_to_atom(claim(Claim), CL1), _, fail) -> true ; Claim = '' ),
        Blocks = [block(Claim, Gs)|Bs],
        nd_blocks(Rest, Bs)
    ;   nd_blocks(Ls, Blocks)
    ).

nd_block_lines([], [], []).
nd_block_lines([L|Ls], [], Ls) :- sub_atom(L, 0, 3, _, '```'), !.
nd_block_lines([L|Ls], [L|Body], Rest) :- nd_block_lines(Ls, Body, Rest).

%% notdone_proposals(+File, +Batch, -Proposals): the goals of a file's
%% ```compare blocks, one a line as the claim check takes them (claims.pl),
%% each proposal(File, Text, Batch): `alone' for goals that change what a
%% later goal sees
notdone_proposals(File, Batch, Proposals) :-
    read_file_to_codes(File, Cs),
    atom_codes(A, Cs),
    atomic_list_concat(Ls, '\n', A),
    nd_block_goals(Ls, out, Gs),
    findall(proposal(File, G, Batch), member(G, Gs), Proposals).

nd_block_goals([], _, []).
nd_block_goals([L|Ls], S, Gs) :-
    (   sub_atom(L, 0, _, _, '```compare')
    ->  nd_block_goals(Ls, in, Gs)
    ;   sub_atom(L, 0, 3, _, '```')
    ->  nd_block_goals(Ls, out, Gs)
    ;   S == in,
        nd_squash(L, L1),
        L1 \== '',
        \+ sub_atom(L1, 0, _, _, 'claim('),
        \+ sub_atom(L1, 0, 1, _, '%')
    ->  (   sub_atom(L1, B, 1, 0, '.') -> sub_atom(L1, 0, B, _, G) ; G = L1 ),
        Gs = [G|Gs1],
        nd_block_goals(Ls, S, Gs1)
    ;   nd_block_goals(Ls, S, Gs)
    ).

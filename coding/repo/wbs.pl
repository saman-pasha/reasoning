%% coding/repo/wbs.pl -- the work breakdown structure of a loop's item, and
%% the three phases of its work (2.63.0).
%%
%% The owner's requests after 2.62.0: "The loop each cycle should do a WBS
%% work breakdown structure and check which one is done and tested; each
%% cycle work should be one piece of previous or parent work", and "Each
%% prompt answering process should contain initiating, working and
%% finalizing".
%%
%% THE TREE. The root is the item; its pieces are the claim blocks of the
%% item's proposals (each ```compare block, its claim the piece's name),
%% and the goals of the item's notes and its probe a piece each; a block
%% whose goals want answers of more than one kind has a piece for each
%% kind: a raise of one error (its name and its first argument, where that
%% is an atom), or an answer that is no raise. A piece that a cycle worked
%% on twice and still failed is split into a piece for each of its goals.
%% A node is node(Id, Name, Ids, Children): Id `0' the root, `1', `1.2' a
%% piece; Ids the specification's goal ids under it.
%%
%% THE STATUS. After each built attempt, a node is done (every goal under
%% it answered as swipl's, measured) or open; a node that was done and is
%% open now is broken. An attempt that was not built moves no status.
%%
%% THE NEXT PIECE. A cycle works on one node: the first attempt on the
%% root; then a broken node first; else, where the last cycle's node is
%% open, its first open piece (a piece of the previous work), or itself
%% where it has none, until it has failed twice (then split); where the
%% last cycle's node is done, the first open node under its parent (a
%% piece of the parent's work), and so up.
%%
%% THE SCHEDULE (2.64.0). Where the open pieces under the root are more
%% than the rounds left, a cycle works on more than one: the last round on
%% every open piece (wbs_schedule/6).
%%
%% THE RISKS (2.64.0). The pieces a risk register names come first under
%% the root, the highest score first (wbs_order/3).
%%
%% THE PHASES. Each step of the loop is in one: since 2.64.0 PMBOK's five
%% process groups, initiating, planning, executing, monitoring and
%% controlling, closing (2.63.0: initiating, working, finalizing).

:- module(wbs, [wbs_build/3, wbs_status/4, wbs_next/5, wbs_node/3, wbs_split/3,
                wbs_text/3, wbs_phase/2, wbs_phases/1, wbs_schedule/6, wbs_order/3]).

:- set_prolog_flag(double_quotes, codes).

%% ---- the tree -----------------------------------------------------------------

%% wbs_build(+Title, +Spec, -Tree): Spec the specification's goals and their
%% required answers, spec(Goals, Required): Goals g(Id, Text, Batch, Ev),
%% Required Id-Answer
wbs_build(Title, spec(Goals, Required), node('0', Title, AllIds, Children)) :-
    findall(Id, member(g(Id, _, _, _), Goals), AllIds),
    findall(Key-Id, ( member(g(Id, Text, _, Ev), Goals), wbs_block_key(Ev, Text, Key) ), KIs),
    wbs_keys_in_order(KIs, Keys),
    findall(N-Key, nth1(N, Keys, Key), NKs),
    findall(Node, ( member(N-Key, NKs), findall(Id, member(Key-Id, KIs), Ids),
                    atom_number(NA, N), wbs_block_node(NA, Key, Ids, Required, Node) ), Children).

%% the block a goal is in: its proposal file's compare block (its claim),
%% or what else its evidence is
wbs_block_key(proposal(File), Text, block(File, Claim)) :-
    catch(notdone_proposal_blocks(File, Bs), _, fail),
    member(block(Claim, Gs), Bs), memberchk(Text, Gs), !.
wbs_block_key(proposal(File), _, block(File, '')) :- !.
wbs_block_key(Ev, _, other(K)) :- functor(Ev, K, _).

wbs_keys_in_order(KIs, Keys) :-
    foldl([K-_, A0, A]>>( memberchk(K, A0) -> A = A0 ; append(A0, [K], A) ), KIs, [], Keys).

wbs_block_node(NA, Key, Ids, Required, node(NA, Name, Ids, Children)) :-
    wbs_key_name(Key, Name),
    findall(K-Id, ( member(Id, Ids), ( memberchk(Id-Req, Required) -> true ; Req = '' ), wbs_answer_kind(Req, K) ), KIs),
    wbs_keys_in_order(KIs, Kinds),
    (   Kinds = [_, _|_]
    ->  findall(node(CA, KN, KIds, []),
                ( nth1(C, Kinds, K), findall(Id, member(K-Id, KIs), KIds),
                  wbs_kind_name(K, KN), format(atom(CA), '~w.~w', [NA, C]) ),
                Children)
    ;   Children = []
    ).

wbs_key_name(block(_, Claim), Name) :- Claim \== '', !, Name = Claim.
wbs_key_name(block(File, _), Name) :- !, file_base_name(File, B), format(atom(Name), 'the goals of ~w', [B]).
wbs_key_name(other(notes), 'the goals of the item''s notes') :- !.
wbs_key_name(other(K), Name) :- format(atom(Name), 'the goals of the ~w', [K]).

%% an answer's kind: a raise of one error, by its name and its first
%% argument where that is an atom; or no raise
wbs_answer_kind(Req, raises(F, A1)) :-
    catch(term_to_atom(error(W), Req), _, fail), compound(W), !,
    functor(W, F, _), arg(1, W, X), ( atom(X) -> A1 = X ; A1 = '_' ).
wbs_answer_kind(Req, raises(W, '_')) :-
    catch(term_to_atom(error(W), Req), _, fail), atom(W), !.
wbs_answer_kind(_, answers).

wbs_kind_name(answers, 'the goals that raise nothing') :- !.
wbs_kind_name(raises(F, '_'), Name) :- !, format(atom(Name), 'the goals that raise ~w', [F]).
wbs_kind_name(raises(F, A), Name) :- format(atom(Name), 'the goals that raise ~w(~w, ...)', [F, A]).

%% wbs_node(+Tree, +Id, -Node)
wbs_node(T, Id, T) :- T = node(Id, _, _, _), !.
wbs_node(node(_, _, _, Cs), Id, N) :- member(C, Cs), wbs_node(C, Id, N), !.

wbs_parent(node(PId, _, _, Cs), Id, PId) :- member(node(Id, _, _, _), Cs), !.
wbs_parent(node(_, _, _, Cs), Id, PId) :- member(C, Cs), wbs_parent(C, Id, PId), !.

%% wbs_split(+Tree, +Id, -Tree1): the node a piece for each of its goals
wbs_split(node(Id, N, Ids, []), Id, node(Id, N, Ids, Cs)) :- !,
    findall(node(CA, CN, [G], []), ( nth1(C, Ids, G), format(atom(CA), '~w.~w', [Id, C]), format(atom(CN), 'goal ~w', [G]) ), Cs).
wbs_split(node(I, N, Ids, Cs0), Id, node(I, N, Ids, Cs)) :-
    maplist([C0, C]>>wbs_split(C0, Id, C), Cs0, Cs).

%% ---- the status ------------------------------------------------------------------

%% wbs_status(+Tree, +Measure, +Status0, -Status): Measure the facts of a
%% measured attempt (current/3, required/3), or none for an attempt that was
%% not built; Status Id-S, S done, open or broken
wbs_status(_, none, Status0, Status0) :- !.
wbs_status(Tree, Measure, Status0, Status) :-
    findall(Id-S, ( wbs_sub(Tree, node(Id, _, Ids, _)),
                    (   forall(member(G, Ids), wbs_passes(Measure, G)) -> S = done
                    ;   memberchk(Id-done, Status0) -> S = broken
                    ;   memberchk(Id-broken, Status0) -> S = broken
                    ;   S = open
                    ) ), Status).

wbs_passes(Measure, G) :-
    memberchk(current(_, G, C), Measure), memberchk(required(_, G, R), Measure), C == R.

wbs_sub(T, T).
wbs_sub(node(_, _, _, Cs), N) :- member(C, Cs), wbs_sub(C, N).

%% ---- the next piece -------------------------------------------------------------

%% wbs_next(+Tree, +Status, +History, -Tree1, -Next): History the cycles so
%% far, Id-Done (Done true where the node was done after its cycle), the
%% last first; Next node(...) the piece the next cycle works on, or none
%% where every node is done. Tree1 the tree, a node split where it failed
%% twice.
wbs_next(Tree, Status, _, Tree, none) :-
    \+ member(_-open, Status), \+ member(_-broken, Status), !.
wbs_next(Tree, Status, _, Tree, Node) :-
    wbs_sub(Tree, Node), Node = node(Id, _, _, _), memberchk(Id-broken, Status),
    \+ ( Node = node(_, _, _, Cs), member(node(CId, _, _, _), Cs), memberchk(CId-broken, Status) ), !.
wbs_next(Tree, Status, [], Tree, Tree) :- Tree = node(Id, _, _, _), memberchk(Id-open, Status), !.
wbs_next(Tree, Status, [Prev-_|Hist], Tree1, Next) :-
    wbs_node(Tree, Prev, PNode),
    (   memberchk(Prev-open, Status)
    ->  wbs_next_in(Tree, Status, [Prev-x|Hist], PNode, Tree1, Next)
    ;   wbs_next_up(Tree, Status, Prev, Tree1, Next)
    ).

%% the last cycle's node open: its first open piece, or itself, split
%% where it failed twice
wbs_next_in(Tree, Status, Hist, node(Id, _, _, Cs), Tree1, Next) :-
    (   member(C, Cs), C = node(CId, _, _, _), memberchk(CId-open, Status)
    ->  Tree1 = Tree, Next = C
    ;   findall(x, member(Id-_, Hist), Ts), length(Ts, NT),
        (   NT >= 2, Cs == [], wbs_node(Tree, Id, node(_, _, Ids, _)), Ids = [_, _|_]
        ->  wbs_split(Tree, Id, Tree1), wbs_node(Tree1, Id, node(_, _, _, [First|_])), Next = First
        ;   Tree1 = Tree, wbs_node(Tree, Id, Next)
        )
    ).

%% the last cycle's node done: the first open node under its parent, and so up
wbs_next_up(Tree, Status, Id, Tree, Next) :-
    (   wbs_parent(Tree, Id, PId)
    ->  wbs_node(Tree, PId, node(_, _, _, Cs)),
        (   member(C, Cs), C = node(CId, _, _, _), memberchk(CId-open, Status)
        ->  Next = C
        ;   wbs_next_up(Tree, Status, PId, _, Next)
        )
    ;   wbs_sub(Tree, Next), Next = node(NId, _, _, _), memberchk(NId-open, Status), !
    ).

%% ---- the text ---------------------------------------------------------------------

%% wbs_text(+Tree, +Status, -Text): a line a node, indented by its depth
wbs_text(Tree, Status, Text) :-
    wbs_lines(Tree, Status, 0, Ls),
    atomic_list_concat(Ls, '\n', Text).

wbs_lines(node(Id, Name, Ids, Cs), Status, D, [L|Ls]) :-
    length(Ids, NI),
    ( memberchk(Id-S, Status) -> true ; S = open ),
    Ind is D * 2, length(Sp, Ind), maplist(=(0' ), Sp), atom_codes(Pre, Sp),
    format(atom(L), '~w- ~w ~w (~w goals): ~w', [Pre, Id, Name, NI, S]),
    D1 is D + 1,
    foldl([C, A0, A]>>( wbs_lines(C, Status, D1, CL), append(A0, CL, A) ), Cs, [], Ls).

%% ---- the schedule (2.64.0) ---------------------------------------------------------

%% wbs_schedule(+Tree, +Status, +History, +Left, -Tree1, -Pieces): the
%% pieces the next cycle works on, where Left rounds are left (this one
%% too). The first is wbs_next/5's. Where the open pieces under the root
%% are more than the rounds left, a cycle works on as many as they need
%% to fit, the open pieces under the root in the tree's order (the risky
%% ones first, wbs_order/3) that hold none of the first and are in none
%% of it: the last round works on every open piece. Pieces [] where every
%% node is done.
wbs_schedule(Tree, Status, Hist, Left, Tree1, Pieces) :-
    wbs_next(Tree, Status, Hist, Tree1, Next),
    (   Next == none
    ->  Pieces = []
    ;   Tree1 = node(_, _, _, Top),
        findall(C, ( member(C, Top), C = node(CId, _, _, _), wbs_unclosed(CId, Status) ), Open),
        length(Open, NO),
        L is max(1, Left),
        K is max(1, (NO + L - 1) // L),
        Next = node(NId, _, _, _),
        findall(C, ( member(C, Open), C = node(CId, _, _, _),
                     \+ wbs_within(Tree1, NId, CId), \+ wbs_within(Tree1, CId, NId) ), Others),
        K1 is K - 1,
        wbs_take(K1, Others, More),
        Pieces = [Next|More]
    ).

wbs_unclosed(Id, Status) :- ( memberchk(Id-open, Status) -> true ; memberchk(Id-broken, Status) ).

%% wbs_within(+Tree, +A, +B): the node A is B or a piece of B
wbs_within(_, A, A) :- !.
wbs_within(Tree, A, B) :- wbs_node(Tree, B, NB), wbs_sub(NB, node(A, _, _, _)), !.

wbs_take(K, Xs, Ys) :- ( K =< 0 -> Ys = [] ; Xs = [] -> Ys = [] ; Xs = [X|Xs1], K1 is K - 1, Ys = [X|Ys1], wbs_take(K1, Xs1, Ys1) ).

%% ---- the risks (2.64.0) -----------------------------------------------------------

%% wbs_order(+Tree, +Risks, -Tree1): the pieces under the root that the
%% risk register names, the highest score first, before the others; the
%% others, and equal scores, in the tree's order. Risks Name-Score. The ids
%% stay: the order is the response, the cycles take the risky pieces first.
wbs_order(node(Id, N, Ids, Cs), Risks, node(Id, N, Ids, Cs1)) :-
    findall(NS-J-C, ( nth1(J, Cs, C), C = node(_, CN, _, _), memberchk(CN-S, Risks), S > 0, NS is -S ), L0),
    msort(L0, L1),
    findall(C, member(_-_-C, L1), Risky),
    exclude([C]>>memberchk(C, Risky), Cs, Rest),
    append(Risky, Rest, Cs1).

%% ---- the phases --------------------------------------------------------------------

%% (2.64.0) PMBOK's five process groups. INITIATING: chosen to specified,
%% and the charter. PLANNING: planned, written, wbs and plans. EXECUTING:
%% patched and built. MONITORING AND CONTROLLING: tested, checked,
%% controlled, cycle and focus. CLOSING: accepted or given_up, documented,
%% finalized, committed and lessons.
wbs_phase(Step, Phase) :-
    functor(Step, F, _),
    (   memberchk(F, [chosen, worktree, based, specified, charter]) -> Phase = initiating
    ;   memberchk(F, [planned, written, wbs, plans]) -> Phase = planning
    ;   memberchk(F, [patched, built]) -> Phase = executing
    ;   memberchk(F, [tested, checked, controlled, cycle, focus]) -> Phase = monitoring_controlling
    ;   Phase = closing
    ).

%% the five in their order
wbs_phases([initiating, planning, executing, monitoring_controlling, closing]).

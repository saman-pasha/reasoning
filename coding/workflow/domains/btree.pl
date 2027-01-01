%% coding/workflow/domains/btree.pl -- B-Tree plug-in domain for the
%% general reasoning workflow. This is only an EXAMPLE problem: the
%% workflow engine in ../workflow.pl knows nothing about trees.
%%
%% State: tree(T, Root), T the minimum degree, Root = n(Keys, Children).
%% Reference state: a sorted list of keys, an implementation independent
%% of the tree operations.
%%
%% Transitions: insert and delete. Deletion is the top-down recursive
%% algorithm with borrow-from-left, borrow-from-right, merge and root
%% contraction; insertion splits full nodes on the way down.
%%
%% Knowledge asked of the model (facts, no code): degree, definition,
%% invariants, rules.

:- use_module(library(random)).

bt_k(K, Key, Default, Value) :-
    (   K = json(Pairs), memberchk(Key-Value0, Pairs)
    ->  Value = Value0
    ;   Value = Default
    ).

bt_expected_t(K, T) :-
    bt_k(K, degree, 2, D),
    (   integer(D), D >= 2, D =< 8
    ->  T = D
    ;   T = 2
    ).

%% ---- domain metadata ---------------------------------------------------

domain_id(btree, btree).

question(btree, 'Maintain a B-Tree over integer keys under insert and delete; every node keeps sorted keys, bounded occupancy, child counts one more than keys, and all leaves at the same depth.').

knowledge_schema(btree, json([
    type-object,
    properties-json([
        degree-json([type-integer, minimum-2, maximum-8]),
        definition-json([type-string]),
        invariants-json([type-array, items-json([type-string])]),
        rules-json([type-object])
    ]),
    required-[degree, definition, invariants, rules]
])).

knowledge_prompt(btree, 'Give the B-Tree minimum degree t, a one-sentence definition, its structural invariants as a list of sentences, and the split/merge/borrow/root-contraction rules as an object of sentences. Facts only, no code.').

seed_knowledge(btree, json([
    degree-2,
    definition-'A self-balancing search tree in which every node holds sorted keys and all leaves lie at the same depth.',
    invariants-[
        'Keys inside every node are strictly increasing.',
        'Every non-root node has between t-1 and 2t-1 keys.',
        'An internal node with k keys has exactly k+1 children.',
        'A key in a node is greater than every key in its left subtree and less than every key in its right subtree.',
        'All leaves are at the same depth.',
        'The root is either a leaf or has at least one key.'
    ],
    rules-json([
        split-'When a node has 2t-1 keys, split it around its median: two nodes of t-1 keys and the median moves up to the parent.',
        merge-'When a key is deleted from a full-minimal node with a sibling of t-1 keys, merge the two siblings and the separating parent key into one node of 2t-1 keys.',
        borrow-'When a child has t-1 keys before descending, borrow a key from a sibling with at least t keys through the parent.',
        root_contraction-'When the root becomes empty with one child, replace the root by that child.'
    ])
])).

validate_knowledge(btree, K, Faults) :-
    findall(F, bt_validate_fault(K, F), Faults).

bt_validate_fault(K, 'knowledge must be a JSON object') :-
    \+ K = json(_).

bt_validate_fault(K, 'degree must be an integer between 2 and 8') :-
    K = json(Pairs),
    \+ ( memberchk(degree-D, Pairs), integer(D), D >= 2, D =< 8 ).

bt_validate_fault(K, 'definition must be a non-empty string') :-
    K = json(Pairs),
    \+ ( memberchk(definition-D, Pairs), atom(D), D \== '' ).

bt_validate_fault(K, 'invariants must be a non-empty list of sentences') :-
    K = json(Pairs),
    \+ ( memberchk(invariants-Inv, Pairs), is_list(Inv), Inv \== [] ).

bt_validate_fault(K, 'rules must be an object') :-
    K = json(Pairs),
    \+ ( memberchk(rules-R, Pairs), R = json(_) ).

obligation_docs(btree, K, [
    ob('node_keys_strictly_increasing', 'keys in every node are strictly increasing'),
    ob('occupancy', 'every non-root node has between t-1 and 2t-1 keys'),
    ob('child_count', 'an internal node with k keys has k+1 children and leaves have none'),
    ob('bst_order', 'the in-order traversal is strictly increasing (BST separation)'),
    ob('equal_leaf_depth', 'all leaves are at the same depth'),
    ob('root_contract', 'the root is a leaf or has at least one key and at most 2t-1 keys')
]) :-
    bt_expected_t(K, _).

transition_docs(btree, K, [
    doc(insert, 'insert a key, splitting a full root or full child on the way down', ['split']),
    doc(delete, 'delete a key, rebalancing via borrow, merge and root contraction', ['borrow', 'merge', 'root_contraction'])
]) :-
    bt_expected_t(K, _).

operation_names(btree, K, [insert, delete]) :-
    bt_expected_t(K, _).

%% ---- knowledge-derived state ------------------------------------------

initial_state(btree, K, tree(T, n([], []))) :-
    bt_expected_t(K, T).

reference_initial(btree, K, []) :-
    bt_expected_t(K, _).

serialize_state(btree, tree(T, Root), json([degree-T, root-RootJson])) :-
    bt_node_json(Root, RootJson).

bt_node_json(n(Keys, Children), json([keys-Keys, children-CJs])) :-
    bt_nodes_json(Children, CJs).

bt_nodes_json([], []).
bt_nodes_json([C|Cs], [J|Js]) :-
    bt_node_json(C, J),
    bt_nodes_json(Cs, Js).

observe(btree, State, Keys) :-
    State = tree(_, Root),
    bt_inorder(Root, Keys).

reference_observe(btree, Ref, Ref).

%% ---- in-order traversal ------------------------------------------------

bt_inorder(n(Keys, []), Keys) :- !.
bt_inorder(n(Keys, [C0|Cs]), Flat) :-
    bt_inorder(C0, K0),
    bt_inorder_rest(Cs, Keys, K0, Flat).

bt_inorder_rest([], [], Acc, Acc) :- !.
bt_inorder_rest([C|Cs], [K|Ks], Acc, Flat) :-
    append(Acc, [K], A1),
    bt_inorder(C, KC),
    append(A1, KC, A2),
    bt_inorder_rest(Cs, Ks, A2, Flat).

%% ---- operations (the workflow implementation) -------------------------

operation(btree, insert, State, Args, _K, Next) :- !,
    bt_k(Args, key, 0, Key),
    bt_insert(State, Key, Next).

operation(btree, delete, State, Args, _K, Next) :- !,
    bt_k(Args, key, 0, Key),
    bt_delete(State, Key, Next).

operation(btree, Name, _, _, _, _) :-
    format(atom(M), 'unknown B-Tree operation ~w', [Name]),
    throw(M).

%% ---- reference operations (sorted list, independent) ------------------

%% library(ordsets)' own clauses: bt_insert_sorted/3 and bt_delete_sorted/3
%% work on the tree's leaves, so a fault in them would be in both.
reference_operation(btree, insert, Ref, Args, _K, Ref1) :- !,
    bt_k(Args, key, 0, Key),
    ord_union(Ref, [Key], Ref1).

reference_operation(btree, delete, Ref, Args, _K, Ref1) :- !,
    bt_k(Args, key, 0, Key),
    ord_subtract(Ref, [Key], Ref1).

reference_operation(btree, Name, _, _, _, _) :-
    format(atom(M), 'unknown reference operation ~w', [Name]),
    throw(M).

%% ---- traces ------------------------------------------------------------

%% How many keys a trace has grows with the degree T: a node splits at 2T - 1
%% keys, and a tree that never splits tests no split, borrow, merge or root
%% contraction.
generate_trace(btree, Seed, Steps, K, Ops) :-
    bt_expected_t(K, T),
    Range is 12 * T,
    Below is 2 * T,
    set_random(seed(Seed)),
    findall(op(Name, json([key-Key])),
            ( between(1, Steps, _),
              Key is random(Range) - Below,
              R is random(100),
              ( R < 55 -> Name = insert ; Name = delete )
            ),
            Ops).

scripted_traces(btree, K, [Trace1, Trace2, Trace3, Trace4]) :-
    bt_expected_t(K, T),
    N is 5 * T,
    numlist(1, N, Up),
    reverse(Up, Down),
    bt_ops_ins(Up, Ops1),
    Trace1 = trace('ascending-splits', Ops1),
    bt_ops_ins(Down, Ops2),
    Trace2 = trace('descending-splits', Ops2),
    N3 is 15 * T // 2,
    numlist(1, N3, All),
    bt_ops_ins(All, Ops3a),
    bt_ops_del(All, Ops3b),
    append(Ops3a, Ops3b, Ops3),
    Trace3 = trace('delete-all-merges', Ops3),
    J is T - 2,
    findall(X, ( between(0, J, B), member(K0, [5,3,8,1,4,7,9,2,6,10,11,12]), X is K0 + 12 * B ), In4),
    findall(X, ( member(K0, [5,8,3,12,1,10,4,6,11,7,2,9]), between(0, J, B), X is K0 + 12 * B ), Out4),
    bt_ops_ins(In4, Ops4a),
    bt_ops_del(Out4, Ops4b),
    append(Ops4a, Ops4b, Ops4c),
    bt_ops_ins([4,4,5], Ops4d),
    append(Ops4c, Ops4d, Ops4),
    Trace4 = trace('delete-internal-and-missing', Ops4).

bt_ops_ins([], []).
bt_ops_ins([K|Ks], [op(insert, json([key-K]))|Ops]) :-
    bt_ops_ins(Ks, Ops).

bt_ops_del([], []).
bt_ops_del([K|Ks], [op(delete, json([key-K]))|Ops]) :-
    bt_ops_del(Ks, Ops).

%% ---- obligations -------------------------------------------------------

violations(btree, State, K, Vs) :-
    State = tree(T, Root),
    bt_expected_t(K, ET),
    findall(V, bt_violation(T, ET, Root, V), Vs).

bt_violation(T, ET, _Root, V) :-
    T =\= ET,
    format(atom(M), 'state degree ~w differs from knowledge degree ~w', [T, ET]),
    V = v(degree, M).

bt_violation(_, _, Root, V) :-
    bt_check_order(Root, Vs), member(V, Vs).

bt_violation(T, _, Root, V) :-
    bt_check_occupancy(T, Root, Vs), member(V, Vs).

bt_violation(_, _, Root, V) :-
    bt_check_children(Root, Vs), member(V, Vs).

bt_violation(_, _, Root, V) :-
    bt_check_bst(Root, Vs), member(V, Vs).

bt_violation(_, _, Root, V) :-
    bt_check_depth(Root, Vs), member(V, Vs).

bt_violation(T, _, Root, V) :-
    bt_check_root(T, Root, Vs), member(V, Vs).

bt_node_at(n(Keys, Children), [], Keys, Children).
bt_node_at(n(_, Children), [I|Rest], Keys, Grand) :-
    nth1(I, Children, Child),
    bt_node_at(Child, Rest, Keys, Grand).

bt_strictly([]).
bt_strictly([_]).
bt_strictly([A,B|Rest]) :-
    A < B,
    bt_strictly([B|Rest]).

bt_check_order(Root, Vs) :-
    findall(v(node_keys_strictly_increasing, M, Path),
            ( bt_node_at(Root, Path, Keys, _),
              \+ bt_strictly(Keys),
              format(atom(M), 'node keys ~w are not strictly increasing', [Keys])
            ),
            Vs).

bt_check_occupancy(T, Root, Vs) :-
    T1 is T - 1,
    T2 is 2 * T - 1,
    findall(v(occupancy, M, Path),
            ( bt_node_at(Root, Path, Keys, _),
              Path \== [],
              length(Keys, N),
              ( N < T1 ->
                  format(atom(M), 'non-root node has ~w keys, fewer than ~w', [N, T1])
              ; N > T2 ->
                  format(atom(M), 'non-root node has ~w keys, more than ~w', [N, T2])
              ; fail
              )
            ),
            Vs).

bt_check_children(Root, Vs) :-
    findall(v(child_count, M, Path),
            ( bt_node_at(Root, Path, Keys, Children),
              Children \== [],
              length(Keys, NK),
              length(Children, NC),
              NC =\= NK + 1,
              format(atom(M), 'internal node has ~w keys and ~w children', [NK, NC])
            ),
            Vs).

bt_check_bst(Root, Vs) :-
    (   catch(( bt_inorder(Root, Flat),
                \+ bt_strictly(Flat) ), _, fail)
    ->  findall(v(bst_order, M),
                ( bt_inorder(Root, Flat),
                  \+ bt_strictly(Flat),
                  format(atom(M), 'in-order traversal ~w is not strictly increasing', [Flat])
                ),
                Vs)
    ;   Vs = []
    ).

bt_check_depth(Root, Vs) :-
    findall(v(equal_leaf_depth, M, Path),
            ( bt_leaf_depths(Root, Depths),
              sort(Depths, Sorted),
              ( Sorted = [_] -> fail ; true ),
              format(atom(M), 'leaf depths are ~w, not all equal', [Sorted]),
              Path = []
            ),
            Vs).

bt_leaf_depths(n(_, []), [0]) :- !.
bt_leaf_depths(n(_, Children), Depths) :-
    Children \== [],
    findall(D1,
            ( member(C, Children),
              bt_leaf_depths(C, Ds),
              member(D, Ds),
              D1 is D + 1
            ),
            Depths).

bt_check_root(T, Root, Vs) :-
    T2 is 2 * T - 1,
    findall(v(root_contract, M),
            ( Root = n(Keys, Children),
              length(Keys, N),
              ( Children \== [], N =:= 0 ->
                  M = 'internal root has no keys; it must be contracted to its child'
              ; N > T2 ->
                  format(atom(M), 'root has ~w keys, more than ~w', [N, T2])
              ; fail
              )
            ),
            Vs).

%% ---- list and node utilities ------------------------------------------

bt_insert_sorted([], K, [K]).
bt_insert_sorted([H|T], K, Out) :-
    (   K < H
    ->  Out = [K,H|T]
    ;   K =:= H
    ->  Out = [H|T]
    ;   Out = [H|Rest],
        bt_insert_sorted(T, K, Rest)
    ).

bt_delete_sorted([], _, []).
bt_delete_sorted([H|T], K, Out) :-
    (   H =:= K
    ->  Out = T
    ;   H < K
    ->  Out = [H|Rest],
        bt_delete_sorted(T, K, Rest)
    ;   Out = [H|T]
    ).

bt_replace_nth([_|T], 1, X, [X|T]) :- !.
bt_replace_nth([H|T], I, X, [H|R]) :-
    I > 1,
    I1 is I - 1,
    bt_replace_nth(T, I1, X, R).

bt_remove_nth([_|T], 1, T) :- !.
bt_remove_nth([H|T], I, [H|R]) :-
    I > 1,
    I1 is I - 1,
    bt_remove_nth(T, I1, R).

bt_split_last(List, Init, Last) :-
    append(Init, [Last], List).

bt_member_index([K|_], Key, 1) :-
    K =:= Key, !.
bt_member_index([H|T], Key, I) :-
    H < Key,
    bt_member_index(T, Key, I0),
    I is I0 + 1.

bt_child_index(Keys, Key, I) :-
    bt_count_less(Keys, Key, N),
    I is N + 1.

bt_count_less([], _, 0) :- !.
bt_count_less([H|T], Key, N) :-
    (   H < Key
    ->  bt_count_less(T, Key, N1),
        N is N1 + 1
    ;   N = 0
    ).

bt_full(T, n(Keys, _)) :-
    length(Keys, N),
    N >= 2 * T - 1.

bt_node_min(T, n(Keys, _)) :-
    length(Keys, N),
    N =:= T - 1.

bt_node_more(T, n(Keys, _)) :-
    length(Keys, N),
    N >= T.

%% ---- insertion ---------------------------------------------------------

bt_insert(tree(T, Root), Key, tree(T, NewRoot)) :-
    (   bt_full(T, Root)
    ->  bt_split_node(T, Root, LKeys, Median, RKeys, LCh, RCh),
        Root1 = n([Median], [n(LKeys, LCh), n(RKeys, RCh)]),
        bt_insert_nonfull(T, Root1, Key, NewRoot)
    ;   bt_insert_nonfull(T, Root, Key, NewRoot)
    ).

bt_insert_nonfull(_T, n(Keys, []), Key, n(Keys1, [])) :- !,
    bt_insert_sorted(Keys, Key, Keys1).

bt_insert_nonfull(T, n(Keys, Children), Key, Out) :-
    (   memberchk(Key, Keys)
    ->  Out = n(Keys, Children)
    ;   bt_child_index(Keys, Key, I),
        nth1(I, Children, Child),
        (   bt_full(T, Child)
        ->  bt_split_child(T, n(Keys, Children), I, Node1, Median),
            Node1 = n(Keys1, Children1),
            (   memberchk(Key, Keys1)
            ->  Out = Node1
            ;   Key < Median
            ->  I2 = I,
                nth1(I2, Children1, C2),
                bt_insert_nonfull(T, C2, Key, C3),
                bt_replace_nth(Children1, I2, C3, Children2),
                Out = n(Keys1, Children2)
            ;   I2 is I + 1,
                nth1(I2, Children1, C2),
                bt_insert_nonfull(T, C2, Key, C3),
                bt_replace_nth(Children1, I2, C3, Children2),
                Out = n(Keys1, Children2)
            )
        ;   bt_insert_nonfull(T, Child, Key, Child1),
            bt_replace_nth(Children, I, Child1, Children1),
            Out = n(Keys, Children1)
        )
    ).

bt_split_node(T, n(CKeys, CChildren), LKeys, Median, RKeys, LCh, RCh) :-
    N1 is T - 1,
    length(LKeys, N1),
    append(LKeys, [Median|RKeys], CKeys),
    (   CChildren == []
    ->  LCh = [], RCh = []
    ;   length(LCh, T),
        append(LCh, RCh, CChildren)
    ).

bt_split_child(T, n(Keys, Children), I, n(Keys1, Children1), Median) :-
    nth1(I, Children, Child),
    bt_split_node(T, Child, LKeys, Median, RKeys, LCh, RCh),
    Left = n(LKeys, LCh),
    Right = n(RKeys, RCh),
    I0 is I - 1,
    length(Prefix, I0),
    append(Prefix, [Child|Suffix], Children),
    append(Prefix, [Left, Right|Suffix], Children1),
    bt_insert_sorted(Keys, Median, Keys1).

%% ---- deletion ----------------------------------------------------------

bt_delete(tree(T, Root), Key, tree(T, NewRoot)) :-
    bt_delete_rec(T, Root, Key, Root1),
    bt_root_fix(Root1, NewRoot).

bt_root_fix(n([], [Child]), Child) :- !.
bt_root_fix(Root, Root).

bt_delete_rec(_T, n(Keys, []), Key, n(Keys1, [])) :- !,
    bt_delete_sorted(Keys, Key, Keys1).

bt_delete_rec(T, n(Keys, Children), Key, Out) :-
    Children \== [],
    (   bt_member_index(Keys, Key, Idx)
    ->  nth1(Idx, Children, L),
        I2 is Idx + 1,
        nth1(I2, Children, R),
        (   bt_node_more(T, L)
        ->  bt_max_key(L, Pred),
            bt_replace_nth(Keys, Idx, Pred, Keys1),
            bt_delete_rec(T, L, Pred, L1),
            bt_replace_nth(Children, Idx, L1, Children1),
            Out = n(Keys1, Children1)
        ;   bt_node_more(T, R)
        ->  bt_min_key(R, Succ),
            bt_replace_nth(Keys, Idx, Succ, Keys1),
            bt_delete_rec(T, R, Succ, R1),
            bt_replace_nth(Children, I2, R1, Children1),
            Out = n(Keys1, Children1)
        ;   bt_merge_nodes(L, Key, R, M0),
            bt_remove_nth(Keys, Idx, Keys1),
            bt_merge_children(Children, Idx, M0, Children1),
            bt_delete_rec(T, M0, Key, M1),
            bt_replace_nth(Children1, Idx, M1, Children2),
            Out = n(Keys1, Children2)
        )
    ;   bt_child_index(Keys, Key, Idx),
        nth1(Idx, Children, Child),
        (   bt_node_min(T, Child)
        ->  bt_rebalance_child(T, n(Keys, Children), Idx, Node1),
            Node1 = n(Keys1, Children1),
            bt_child_index(Keys1, Key, Idx1),
            nth1(Idx1, Children1, C1),
            bt_delete_rec(T, C1, Key, C2),
            bt_replace_nth(Children1, Idx1, C2, Children2),
            Out = n(Keys1, Children2)
        ;   bt_delete_rec(T, Child, Key, Child1),
            bt_replace_nth(Children, Idx, Child1, Children1),
            Out = n(Keys, Children1)
        )
    ).

bt_max_key(n(Keys, Children), Max) :-
    (   Children == []
    ->  last(Keys, Max)
    ;   last(Children, LastChild),
        bt_max_key(LastChild, Max)
    ).

bt_min_key(n(Keys, Children), Min) :-
    (   Children == []
    ->  Keys = [Min|_]
    ;   Children = [First|_],
        bt_min_key(First, Min)
    ).

bt_merge_nodes(n(LKeys, LCh), Key, n(RKeys, RCh), n(Keys, Children)) :-
    append(LKeys, [Key|RKeys], Keys),
    append(LCh, RCh, Children).

bt_merge_children(Children, Idx, M, Children1) :-
    I0 is Idx - 1,
    length(Prefix, I0),
    append(Prefix, [_L, _R|Suffix], Children),
    append(Prefix, [M|Suffix], Children1).

bt_rebalance_child(T, Node, Idx, Node1) :-
    Node = n(Keys, Children),
    length(Children, NC),
    (   Idx > 1,
        LI is Idx - 1,
        nth1(LI, Children, Left),
        bt_node_more(T, Left)
    ->  bt_borrow_left(Node, Idx, Node1)
    ;   Idx < NC,
        RI is Idx + 1,
        nth1(RI, Children, Right),
        bt_node_more(T, Right)
    ->  bt_borrow_right(Node, Idx, Node1)
    ;   Idx < NC
    ->  nth1(Idx, Keys, P),
        nth1(Idx, Children, C),
        RI is Idx + 1,
        nth1(RI, Children, Right),
        bt_merge_nodes(C, P, Right, M),
        bt_remove_nth(Keys, Idx, Keys1),
        bt_merge_children(Children, Idx, M, Children1),
        Node1 = n(Keys1, Children1)
    ;   LI is Idx - 1,
        nth1(LI, Keys, P),
        nth1(LI, Children, Left),
        nth1(Idx, Children, C),
        bt_merge_nodes(Left, P, C, M),
        bt_remove_nth(Keys, LI, Keys1),
        bt_merge_children(Children, LI, M, Children1),
        Node1 = n(Keys1, Children1)
    ).

bt_borrow_left(n(Keys, Children), Idx, n(Keys1, Children1)) :-
    LI is Idx - 1,
    nth1(LI, Keys, P),
    nth1(LI, Children, L),
    nth1(Idx, Children, C),
    L = n(LKeys, LCh),
    C = n(CKeys, CCh),
    bt_split_last(LKeys, LKeys1, PL),
    CKeys1 = [P|CKeys],
    (   LCh == []
    ->  LCh1 = [], CCh1 = CCh
    ;   bt_split_last(LCh, LCh1, LastCh),
        CCh1 = [LastCh|CCh]
    ),
    bt_replace_nth(Keys, LI, PL, Keys1),
    bt_replace_nth(Children, LI, n(LKeys1, LCh1), ChA),
    bt_replace_nth(ChA, Idx, n(CKeys1, CCh1), Children1).

bt_borrow_right(n(Keys, Children), Idx, n(Keys1, Children1)) :-
    RI is Idx + 1,
    nth1(Idx, Keys, P),
    nth1(Idx, Children, C),
    nth1(RI, Children, R),
    R = n(RKeys, RCh),
    RKeys = [FR|RKeys1],
    C = n(CKeys, CCh),
    append(CKeys, [P], CKeys1),
    (   RCh == []
    ->  RCh1 = [], CCh1 = CCh
    ;   RCh = [FirstCh|RCh1],
        append(CCh, [FirstCh], CCh1)
    ),
    bt_replace_nth(Keys, Idx, FR, Keys1),
    bt_replace_nth(Children, Idx, n(CKeys1, CCh1), ChA),
    bt_replace_nth(ChA, RI, n(RKeys1, RCh1), Children1).

%% Repair hook: the B-Tree domain has no injected fault and no repair, so a
%% failing B-Tree trace is reported unresolved.
repair(btree, _, _, _) :- fail.

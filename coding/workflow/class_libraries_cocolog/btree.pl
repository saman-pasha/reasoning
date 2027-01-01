%% coding/workflow/class_libraries_cocolog/btree.pl
%%
%% BTree class contract implemented in Cocolog.  State lives in the dynamic
%% predicate bt_obj/3 (Id, MinDegree, Root); all tree transformations are
%% functional and update the root once, matching the top-down split and
%% deletion semantics of the reasoning-owned Python class library.
%%
%% Public predicates:
%%   bt_reset
%%   bt_new(+T, -Id)
%%   bt_insert(+Id, +Key)
%%   bt_contains(+Id, +Key, -Bool)
%%   bt_delete(+Id, +Key)
%%   bt_keys(+Id, -Keys)
%%   bt_height(+Id, -Height)
%%   bt_to_levels(+Id, -Levels)
%%   bt_validate(+Id, -Bool)
%%   bt_free(+Id)
%%
%% A node is leaf(Keys) or node(Keys, Children).  The empty tree is empty.

:- dynamic bt_obj/3.
:- dynamic bt_next/1.

bt_reset :-
    retractall(bt_obj(_, _, _)),
    retractall(bt_next(_)),
    assertz(bt_next(0)).

bt_new(T, Id) :-
    ( integer(T), T >= 2 -> true
    ; throw(error(type_error(minimum_degree, T), bt_new/2))
    ),
    retract(bt_next(N)),
    Id is N + 1,
    assertz(bt_next(Id)),
    assertz(bt_obj(Id, T, empty)).

bt_free(Id) :- retractall(bt_obj(Id, _, _)).

bt_lookup(Id, T, Root) :-
    bt_obj(Id, T, Root).

bt_update(Id, T, NewRoot) :-
    retract(bt_obj(Id, T, _)),
    assertz(bt_obj(Id, T, NewRoot)).

%% ---- node helpers ----------------------------------------------------
bt_node_leaf(leaf(_), true).
bt_node_leaf(node(_, _), false).

bt_node_keys(leaf(Keys), Keys).
bt_node_keys(node(Keys, _), Keys).

bt_node_children(leaf(_), []).
bt_node_children(node(_, Children), Children).

bt_build_node(true, Keys, _, leaf(Keys)) :- !.
bt_build_node(false, Keys, Children, node(Keys, Children)).

%% ---- list helpers ----------------------------------------------------
bt_split(0, List, [], List) :- !.
bt_split(N, [H|T], [H|A], B) :-
    N > 0,
    N1 is N - 1,
    bt_split(N1, T, A, B).

bt_insert_at([], 0, X, [X]) :- !.
bt_insert_at(List, 0, X, [X|List]) :- !.
bt_insert_at([H|T], N, X, [H|R]) :-
    N > 0,
    N1 is N - 1,
    bt_insert_at(T, N1, X, R).

bt_replace([_|T], 0, X, [X|T]) :- !.
bt_replace([H|T], N, X, [H|R]) :-
    N > 0,
    N1 is N - 1,
    bt_replace(T, N1, X, R).

bt_remove_at([_|T], 0, T) :- !.
bt_remove_at([H|T], N, [H|R]) :-
    N > 0,
    N1 is N - 1,
    bt_remove_at(T, N1, R).

bt_last([X], X) :- !.
bt_last([_|T], X) :- bt_last(T, X).

bt_remove_last([X], X, []) :- !.
bt_remove_last([H|T], Last, [H|Prefix]) :- bt_remove_last(T, Last, Prefix).

bt_all_equal([]).
bt_all_equal([X|Xs]) :- bt_all_eq_to(Xs, X).

bt_all_eq_to([], _).
bt_all_eq_to([Y|Ys], X) :-
    Y =:= X,
    bt_all_eq_to(Ys, X).

%% sorted key lookup: Index is the child slot / key index, Found says key
%% equals Keys[Index].  When absent, Index is where a new key would go.
bt_find_pos(Keys, Key, Index, Found) :-
    bt_find_pos_(Keys, Key, 0, Index, Found).

bt_find_pos_([], _, I, I, false).
bt_find_pos_([K|Ks], Key, I, Index, Found) :-
    ( Key > K ->
        I1 is I + 1,
        bt_find_pos_(Ks, Key, I1, Index, Found)
    ; Key =:= K ->
        Index = I,
        Found = true
    ; Index = I,
      Found = false
    ).

bt_find_slot(Keys, Key, Index) :-
    bt_find_pos(Keys, Key, Index, _).

bt_insert_sorted([], Key, [Key]).
bt_insert_sorted([K|Ks], Key, Out) :-
    ( Key < K ->
        Out = [Key, K|Ks]
    ; Key =:= K ->
        Out = [K|Ks]
    ; Out = [K|Rest],
      bt_insert_sorted(Ks, Key, Rest)
    ).

%% ---- containment -----------------------------------------------------
bt_contains_root(empty, _, false).
bt_contains_root(leaf(Keys), Key, Bool) :-
    bt_find_pos(Keys, Key, _, Found),
    ( Found == true -> Bool = true ; Bool = false ).
bt_contains_root(node(Keys, Children), Key, Bool) :-
    bt_find_pos(Keys, Key, Index, Found),
    ( Found == true ->
        Bool = true
    ; nth0(Index, Children, Child),
      bt_contains_root(Child, Key, Bool)
    ).

bt_contains(Id, Key, Bool) :-
    bt_lookup(Id, _, Root),
    bt_contains_root(Root, Key, Bool).

%% ---- insertion -------------------------------------------------------
bt_split_child_with_left(PKeys, PChildren, I, T, LeftNode, NewPKeys, NewPChildren) :-
    nth0(I, PChildren, Y),
    bt_node_leaf(Y, Leaf),
    bt_node_keys(Y, YKeys),
    bt_node_children(Y, YChildren),
    Mid is T - 1,
    bt_split(Mid, YKeys, YLeftKeys, RestKeys),
    RestKeys = [Median|YRightKeys],
    ( Leaf == true ->
        YLeftChildren = [],
        YRightChildren = []
    ; bt_split(T, YChildren, YLeftChildren, YRightChildren)
    ),
    bt_build_node(Leaf, YLeftKeys, YLeftChildren, LeftNode),
    bt_build_node(Leaf, YRightKeys, YRightChildren, RightNode),
    bt_insert_at(PKeys, I, Median, NewPKeys),
    I1 is I + 1,
    bt_insert_at(PChildren, I1, RightNode, NewPChildren).

bt_insert_nonfull(_, leaf(Keys), Key, leaf(NewKeys)) :-
    bt_insert_sorted(Keys, Key, NewKeys).
bt_insert_nonfull(T, node(Keys, Children), Key, OutNode) :-
    bt_find_slot(Keys, Key, I),
    nth0(I, Children, Child),
    bt_node_keys(Child, ChildKeys),
    length(ChildKeys, NK),
    Max is 2 * T - 1,
    ( NK =:= Max ->
        bt_split_child_with_left(Keys, Children, I, T, LeftChild,
                                 PKeys, PChildren),
        bt_replace(PChildren, I, LeftChild, PChildren1),
        bt_find_slot(PKeys, Key, I2),
        nth0(I2, PChildren1, Child2),
        bt_insert_nonfull(T, Child2, Key, NewChild),
        bt_replace(PChildren1, I2, NewChild, NewChildren),
        OutNode = node(PKeys, NewChildren)
    ; bt_insert_nonfull(T, Child, Key, NewChild),
      bt_replace(Children, I, NewChild, NewChildren),
      OutNode = node(Keys, NewChildren)
    ).

bt_insert(Id, Key) :-
    bt_lookup(Id, T, Root),
    bt_contains_root(Root, Key, Present),
    ( Present == true ->
        true
    ; bt_insert_root(T, Root, Key, NewRoot),
      bt_update(Id, T, NewRoot)
    ).

bt_insert_root(_T, empty, Key, leaf([Key])) :- !.
bt_insert_root(T, Root, Key, NewRoot) :-
    bt_node_keys(Root, RKeys),
    length(RKeys, NK),
    Max is 2 * T - 1,
    ( NK =:= Max ->
        bt_split_child_with_left([], [Root], 0, T, LeftRoot,
                                 NRKeys, NRChildren),
        bt_replace(NRChildren, 0, LeftRoot, NRChildren1),
        Root1 = node(NRKeys, NRChildren1),
        bt_insert_nonfull(T, Root1, Key, NewRoot)
    ; bt_insert_nonfull(T, Root, Key, NewRoot)
    ).

%% ---- deletion --------------------------------------------------------
bt_min_key(leaf([K|_]), K) :- !.
bt_min_key(node(_, [Child|_]), K) :- bt_min_key(Child, K).

bt_max_key(leaf(Keys), K) :- bt_last(Keys, K).
bt_max_key(node(_, Children), K) :-
    bt_last(Children, Child),
    bt_max_key(Child, K).

bt_remove_from_internal(T, Node, I, OutNode) :-
    bt_node_keys(Node, Keys),
    bt_node_children(Node, Children),
    nth0(I, Keys, Key),
    nth0(I, Children, Left),
    I1 is I + 1,
    nth0(I1, Children, Right),
    bt_node_keys(Left, LKeys),
    length(LKeys, LN),
    bt_node_keys(Right, RKeys),
    length(RKeys, RN),
    ( LN >= T ->
        bt_max_key(Left, Pred),
        bt_replace(Keys, I, Pred, NewKeys),
        bt_delete_nonroot(T, Left, Pred, NewLeft),
        bt_replace(Children, I, NewLeft, NewChildren),
        OutNode = node(NewKeys, NewChildren)
    ; RN >= T ->
        bt_min_key(Right, Succ),
        bt_replace(Keys, I, Succ, NewKeys),
        bt_delete_nonroot(T, Right, Succ, NewRight),
        bt_replace(Children, I1, NewRight, NewChildren),
        OutNode = node(NewKeys, NewChildren)
    ; bt_merge(T, Node, I, Node1),
      bt_node_keys(Node1, Keys1),
      bt_node_children(Node1, Children1),
      nth0(I, Children1, Merged),
      bt_delete_nonroot(T, Merged, Key, NewMerged),
      bt_replace(Children1, I, NewMerged, FinalChildren),
      OutNode = node(Keys1, FinalChildren)
    ).

bt_merge(_T, Parent, I, OutParent) :-
    bt_node_keys(Parent, Keys),
    bt_node_children(Parent, Children),
    nth0(I, Children, Child),
    I1 is I + 1,
    nth0(I1, Children, Right),
    nth0(I, Keys, Sep),
    bt_node_keys(Child, CK),
    bt_node_keys(Right, RK),
    bt_node_children(Child, CC),
    bt_node_children(Right, RC),
    bt_node_leaf(Child, Leaf),
    append(CK, [Sep|RK], NewCK),
    ( Leaf == true ->
        NewCC = []
    ; append(CC, RC, NewCC)
    ),
    bt_build_node(Leaf, NewCK, NewCC, Merged),
    bt_replace(Children, I, Merged, Children1),
    bt_remove_at(Children1, I1, NewChildren),
    bt_remove_at(Keys, I, NewKeys),
    OutParent = node(NewKeys, NewChildren).

bt_borrow_prev(_T, Parent, I, OutParent) :-
    I0 is I - 1,
    bt_node_keys(Parent, Keys),
    bt_node_children(Parent, Children),
    nth0(I, Children, Child),
    nth0(I0, Children, Prev),
    nth0(I0, Keys, Sep),
    bt_node_keys(Child, CK),
    bt_node_keys(Prev, PK),
    bt_node_children(Child, CC),
    bt_node_children(Prev, PC),
    bt_node_leaf(Child, Leaf),
    bt_remove_last(PK, PrevLastKey, NewPK),
    bt_replace(Keys, I0, PrevLastKey, NewKeys),
    ( Leaf == true ->
        NewCC = [],
        NewPC = []
    ; bt_remove_last(PC, MovedChild, NewPC),
      NewCC = [MovedChild|CC]
    ),
    bt_build_node(Leaf, [Sep|CK], NewCC, NewChild),
    bt_build_node(Leaf, NewPK, NewPC, NewPrev),
    bt_replace(Children, I, NewChild, Children1),
    bt_replace(Children1, I0, NewPrev, NewChildren),
    OutParent = node(NewKeys, NewChildren).

bt_borrow_next(_T, Parent, I, OutParent) :-
    I1 is I + 1,
    bt_node_keys(Parent, Keys),
    bt_node_children(Parent, Children),
    nth0(I, Children, Child),
    nth0(I1, Children, Nxt),
    nth0(I, Keys, Sep),
    bt_node_keys(Child, CK),
    bt_node_keys(Nxt, NK),
    bt_node_children(Child, CC),
    bt_node_children(Nxt, NC),
    bt_node_leaf(Child, Leaf),
    NK = [NextKey|RestNK],
    append(CK, [Sep], NewCK),
    bt_replace(Keys, I, NextKey, NewKeys),
    ( Leaf == true ->
        NewCC = [],
        NewNC = []
    ; NC = [MovedChild|RestNC],
      append(CC, [MovedChild], NewCC),
      NewNC = RestNC
    ),
    bt_build_node(Leaf, NewCK, NewCC, NewChild),
    bt_build_node(Leaf, RestNK, NewNC, NewNxt),
    bt_replace(Children, I, NewChild, Children1),
    bt_replace(Children1, I1, NewNxt, NewChildren),
    OutParent = node(NewKeys, NewChildren).

bt_ensure_child(T, Parent, I, OutParent) :-
    bt_node_children(Parent, Children),
    nth0(I, Children, Child),
    bt_node_keys(Child, CK),
    length(CK, CN),
    ( CN >= T ->
        OutParent = Parent
    ; bt_ensure_prev(T, Parent, I, Children, OutParent)
    ).

bt_ensure_prev(T, Parent, I, Children, OutParent) :-
    I > 0,
    I0 is I - 1,
    nth0(I0, Children, Prev),
    bt_node_keys(Prev, PK),
    length(PK, PN),
    ( PN >= T ->
        bt_borrow_prev(T, Parent, I, OutParent)
    ; bt_ensure_next(T, Parent, I, Children, OutParent)
    ).
bt_ensure_prev(T, Parent, I, Children, OutParent) :-
    I =:= 0,
    bt_ensure_next(T, Parent, I, Children, OutParent).

bt_ensure_next(T, Parent, I, Children, OutParent) :-
    length(Children, NC),
    I1 is I + 1,
    I1 < NC,
    nth0(I1, Children, Nxt),
    bt_node_keys(Nxt, NK),
    length(NK, NN),
    ( NN >= T ->
        bt_borrow_next(T, Parent, I, OutParent)
    ; bt_ensure_merge(T, Parent, I, OutParent)
    ).
bt_ensure_next(T, Parent, I, Children, OutParent) :-
    length(Children, NC),
    I1 is I + 1,
    I1 >= NC,
    bt_ensure_merge(T, Parent, I, OutParent).

bt_ensure_merge(T, Parent, I, OutParent) :-
    ( I > 0 ->
        I0 is I - 1,
        bt_merge(T, Parent, I0, OutParent)
    ; bt_merge(T, Parent, I, OutParent)
    ).

bt_delete_nonroot(T, Node, Key, OutNode) :-
    bt_node_keys(Node, Keys),
    bt_find_pos(Keys, Key, I, Found),
    ( Found == true ->
        bt_node_leaf(Node, Leaf),
        ( Leaf == true ->
            bt_node_children(Node, _),
            bt_remove_at(Keys, I, NewKeys),
            OutNode = leaf(NewKeys)
        ; bt_remove_from_internal(T, Node, I, OutNode)
        )
    ; bt_node_leaf(Node, Leaf),
      ( Leaf == true ->
          OutNode = Node
      ; bt_node_children(Node, Children),
        nth0(I, Children, Child),
        bt_node_keys(Child, CKeys),
        length(CKeys, CN),
        TMin is T - 1,
        ( CN =:= TMin ->
            bt_ensure_child(T, Node, I, Node1),
            bt_node_keys(Node1, Keys1),
            bt_find_pos(Keys1, Key, I2, Found2),
            ( Found2 == true ->
                bt_remove_from_internal(T, Node1, I2, OutNode)
            ; bt_node_children(Node1, Children1),
              nth0(I2, Children1, Child2),
              bt_delete_nonroot(T, Child2, Key, NewChild),
              bt_replace(Children1, I2, NewChild, NewChildren),
              OutNode = node(Keys1, NewChildren)
            )
        ; bt_delete_nonroot(T, Child, Key, NewChild),
          bt_replace(Children, I, NewChild, NewChildren),
          OutNode = node(Keys, NewChildren)
        )
      )
    ).

bt_delete(Id, Key) :-
    bt_lookup(Id, T, Root),
    bt_contains_root(Root, Key, Present),
    ( Present == true ->
        bt_delete_nonroot(T, Root, Key, R1),
        bt_node_keys(R1, RKeys),
        length(RKeys, RN),
        ( RN =:= 0 ->
            bt_node_leaf(R1, Leaf),
            ( Leaf == true ->
                NewRoot = empty
            ; bt_node_children(R1, [Child|_]),
              NewRoot = Child
            )
        ; NewRoot = R1
        ),
        bt_update(Id, T, NewRoot)
    ; true
    ).

%% ---- observation -----------------------------------------------------
bt_collect(leaf(Keys), Keys) :- !.
bt_collect(node(Keys, Children), Out) :-
    bt_collect_children(Children, Keys, Out).

bt_collect_children([Child], [], Out) :- !,
    bt_collect(Child, Out).
bt_collect_children([Child|Children], [Key|Keys], Out) :-
    bt_collect(Child, A),
    bt_collect_children(Children, Keys, B),
    append(A, [Key|B], Out).

bt_keys(Id, Keys) :-
    bt_lookup(Id, _, Root),
    ( Root == empty -> Keys = []
    ; bt_collect(Root, Keys)
    ).

bt_height_root(empty, 0) :- !.
bt_height_root(leaf(_), 1) :- !.
bt_height_root(node(_, [Child|_]), H) :-
    bt_height_root(Child, H0),
    H is H0 + 1.

bt_height(Id, H) :-
    bt_lookup(Id, _, Root),
    bt_height_root(Root, H).

bt_bfs([], []) :- !.
bt_bfs(Nodes, [KeyLists|RestLevels]) :-
    bt_node_key_lists(Nodes, KeyLists),
    bt_next_nodes(Nodes, NextNodes),
    bt_bfs(NextNodes, RestLevels).

bt_node_key_lists([], []) :- !.
bt_node_key_lists([Node|Nodes], [Keys|KeyLists]) :-
    bt_node_keys(Node, Keys),
    bt_node_key_lists(Nodes, KeyLists).

bt_next_nodes([], []) :- !.
bt_next_nodes([Node|Nodes], Out) :-
    bt_node_children(Node, Children),
    bt_next_nodes(Nodes, Rest),
    append(Children, Rest, Out).

bt_levels_root(empty, []) :- !.
bt_levels_root(Root, Levels) :-
    bt_bfs([Root], Levels).

bt_to_levels(Id, Levels) :-
    bt_lookup(Id, _, Root),
    bt_levels_root(Root, Levels).

bt_keys_strictly_ascending([]) :- !.
bt_keys_strictly_ascending([_]) :- !.
bt_keys_strictly_ascending([A, B|Rest]) :-
    A < B,
    bt_keys_strictly_ascending([B|Rest]).

bt_lower_ok([], _) :- !.
bt_lower_ok([_|_], none) :- !.
bt_lower_ok([First|_], Lo) :- First > Lo.

bt_upper_ok([], _) :- !.
bt_upper_ok([_|_], none) :- !.
bt_upper_ok(Keys, Hi) :-
    bt_last(Keys, Last),
    Last < Hi.

bt_occupancy_ok(N, true, _T) :- N >= 1.
bt_occupancy_ok(N, false, T) :- N >= T - 1.

bt_validate_children([Child], [], CurLo, Hi, Depth, T, Leaves) :- !,
    D1 is Depth + 1,
    bt_validate_node(Child, CurLo, Hi, D1, false, T, Leaves).
bt_validate_children([Child|Children], [Key|Keys], CurLo, Hi, Depth, T, Leaves) :-
    D1 is Depth + 1,
    bt_validate_node(Child, CurLo, Key, D1, false, T, L1),
    bt_validate_children(Children, Keys, Key, Hi, Depth, T, L2),
    append(L1, L2, Leaves).

bt_validate_node(Node, Lo, Hi, Depth, IsRoot, T, Leaves) :-
    bt_node_keys(Node, Keys),
    length(Keys, N),
    bt_keys_strictly_ascending(Keys),
    bt_lower_ok(Keys, Lo),
    bt_upper_ok(Keys, Hi),
    Max is 2 * T - 1,
    N =< Max,
    bt_occupancy_ok(N, IsRoot, T),
    bt_node_leaf(Node, Leaf),
    ( Leaf == true ->
        bt_node_children(Node, Children),
        Children == [],
        Leaves = [Depth]
    ; bt_node_children(Node, Children),
      length(Children, NC),
      NC =:= N + 1,
      bt_validate_children(Children, Keys, Lo, Hi, Depth, T, Leaves)
    ).

bt_validate(Id, Bool) :-
    bt_lookup(Id, T, Root),
    ( Root == empty ->
        Bool = true
    ; ( bt_validate_node(Root, none, none, 1, true, T, Leaves),
        bt_all_equal(Leaves)
      -> Bool = true
      ; Bool = false
      )
    ).

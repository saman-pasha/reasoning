%% coding/workflow/domains/task_mvccs.pl -- the mvccs benchmark task
%% (coding/bench/tasks.pl): a multi-version B-tree of minimum degree 2
%% with one writer and snapshot readers, commands i/c/b/r/p/e read from
%% stdin until EOF. Workflow state keeps the committed B-tree and each
%% reader's immutable snapshot tree; the reference keeps committed and
%% snapshot sorted key lists, an independent persistent map.

:- use_module(library(random)).
:- use_module(library(process)).
:- use_module('coding/workflow/domains/btree.pl').
:- use_module('coding/bench/tasks.pl').

mv_k(K, Key, Default, Value) :-
    (   K = json(Pairs), memberchk(Key-Value0, Pairs)
    ->  Value = Value0
    ;   Value = Default
    ).

domain_id(mvccs, mvccs).

question(mvccs, 'Simulate a multi-version B-tree of minimum degree 2 holding integer keys with one writer and snapshot readers: stage insertions, commit atomically with commit ids, begin/read/print/end readers at their snapshot, and print exactly what each command asks.').

knowledge_schema(mvccs, json([
    type-object,
    properties-json([
        min_degree-json([type-integer, enum-[2]]),
        definition-json([type-string]),
        invariants-json([type-array, items-json([type-string])]),
        rules-json([type-object])
    ]),
    required-[min_degree, definition, invariants, rules]
])).

knowledge_prompt(mvccs, 'This mvccs task simulates a multi-version B-tree of minimum degree 2 holding integer keys with one writer and snapshot readers. For this task min_degree must be 2. Reply with JSON having min_degree 2, a one-sentence definition of the multi-version B-tree with snapshot readers, invariants as a list of sentences, and rules as an object of sentences (insert, commit, begin, read, print, end). Facts only, no code.').

seed_knowledge(mvccs, json([
    min_degree-2,
    definition-'A multi-version B-tree of minimum degree 2 with one writer transaction and snapshot readers that each see the committed version at the commit id when they began.',
    invariants-[
        'The committed tree and every reader snapshot satisfy the B-tree of minimum degree 2 invariants.',
        'The commit id is a non-negative integer that rises by one on every commit.',
        'Staged insertions are unique, sorted keys and are invisible to readers until commit.',
        'A reader snapshot is exactly the committed tree at the moment the reader began.'
    ],
    rules-json([
        insert-'Stage an insertion of the key if it is new.',
        commit-'Insert every staged key into the committed tree, clear the staged keys and raise the commit id by one.',
        begin-'Record the current committed tree as the reader snapshot.',
        read-'Answer yes when the key is in the reader snapshot, otherwise no.',
        print-'Print the keys of the reader snapshot in ascending order, one per line.',
        end-'Forget the reader.'
    ])
])).

validate_knowledge(mvccs, K, Faults) :-
    findall(F, mv_fault(K, F), Faults).

mv_fault(K, 'knowledge must be a JSON object') :-
    \+ K = json(_).

mv_fault(K, 'min_degree must be 2 for this task') :-
    K = json(Pairs),
    \+ ( memberchk(min_degree-D, Pairs), D == 2 ).

mv_fault(K, 'definition must be a non-empty string') :-
    K = json(Pairs),
    \+ ( memberchk(definition-D, Pairs), atom(D), D \== '' ).

mv_fault(K, 'invariants must be a non-empty list of sentences') :-
    K = json(Pairs),
    \+ ( memberchk(invariants-Inv, Pairs), is_list(Inv), Inv \== [] ).

mv_fault(K, 'rules must be an object') :-
    K = json(Pairs),
    \+ ( memberchk(rules-R, Pairs), R = json(_) ).

obligation_docs(mvccs, _, [
    ob('committed_tree', 'committed B-tree keeps B-tree order, occupancy, child count, BST order, leaf depth and root contract for degree 2'),
    ob('reader_trees', 'every reader snapshot keeps the B-tree invariants for degree 2'),
    ob('staged_keys', 'staged insertions are strictly increasing and unique'),
    ob('commit_id', 'the commit id is a non-negative integer'),
    ob('readers_unique', 'active reader names are distinct')
]).

transition_docs(mvccs, _, [
    doc(line, 'apply one command line: i key, c, b reader, r reader key, p reader or e reader', ['committed_tree', 'reader_trees', 'staged_keys', 'commit_id', 'readers_unique'])
]).

operation_names(mvccs, _, [line]).

%% ---- parsing a command line --------------------------------------------

mv_tokens(Text, Tokens) :-
    atom_codes(Text, Codes),
    mv_split_tokens(Codes, Tokens).

mv_split_tokens([], []) :- !.
mv_split_tokens([32|Cs], Tokens) :- !,
    mv_skip_spaces(Cs, Rest),
    mv_split_tokens(Rest, Tokens).
mv_split_tokens(Cs, [Tok|Toks]) :-
    mv_take_word(Cs, WCs, Rest),
    atom_codes(Tok, WCs),
    mv_split_tokens(Rest, Toks).

mv_skip_spaces([32|Cs], Rest) :- !,
    mv_skip_spaces(Cs, Rest).
mv_skip_spaces(Cs, Cs).

mv_take_word([], [], []) :- !.
mv_take_word([32|Cs], [], Cs) :- !.
mv_take_word([C|Cs], [C|Ws], Rest) :-
    mv_take_word(Cs, Ws, Rest).

mv_line_text(Args, Text) :-
    mv_k(Args, text, '', Text0),
    ( atom(Text0) -> Text = Text0 ; Text = '' ).

%% ---- workflow state: B-tree + immutable snapshots ----------------------

initial_state(mvccs, _, mv(0, tree(2, n([], [])), [], [], [])).

serialize_state(mvccs, mv(C, tree(2, Root), Staged, Readers, OutRev),
                json([commit-C, staged-Staged, tree-RootJson,
                      readers-Names, output-Text])) :-
    bt_node_json(Root, RootJson),
    mv_reader_names(Readers, Names),
    reverse(OutRev, Lines),
    mv_join(Lines, Text).

observe(mvccs, mv(_, _, _, _, OutRev), Text) :-
    reverse(OutRev, Lines),
    mv_join(Lines, Text).

mv_join([], '').
mv_join([L], L) :- !.
mv_join([L|Ls], Text) :-
    mv_join(Ls, Rest),
    atomic_list_concat([L, '\n', Rest], Text).

mv_reader_names([], []).
mv_reader_names([rd(N, _)|Rs], [N|Ns]) :-
    mv_reader_names(Rs, Ns).

operation(mvccs, line, State, Args, K, Next) :- !,
    mv_line_text(Args, Text),
    mv_apply_line(Text, State, K, Next).

operation(mvccs, Name, _, _, _, _) :-
    format(atom(M), 'unknown mvccs operation ~w', [Name]),
    throw(M).

mv_apply_line(Text, mv(C, T, Staged, Readers, Out), _K,
              mv(C1, T1, Staged1, Readers1, Out1)) :-
    mv_tokens(Text, Tok),
    (   Tok == []
    ->  C1 = C, T1 = T, Staged1 = Staged, Readers1 = Readers, Out1 = Out
    ;   Tok = [Cmd|Args],
        mv_cmd(Cmd, Args, C, T, Staged, Readers, Out,
               C1, T1, Staged1, Readers1, Out1)
    ).

mv_cmd(i, Args, C, T, Staged, Readers, Out, C, T, Staged1, Readers, Out) :- !,
    mv_arg_key(Args, Key),
    bt_insert_sorted(Staged, Key, Staged1).

mv_cmd(c, _, C, T, Staged, Readers, Out, C1, T1, [], Readers, Out) :- !,
    mv_commit_tree(Staged, T, T1),
    C1 is C + 1.

mv_cmd(b, Args, C, T, Staged, Readers, Out, C, T, Staged, Readers1, Out) :- !,
    mv_arg_name(Args, Name),
    mv_reader_put(Readers, Name, T, Readers1).

mv_cmd(r, Args, C, T, Staged, Readers, Out, C, T, Staged, Readers, Out1) :- !,
    mv_arg_name_key(Args, Name, Key),
    mv_reader_tree(Readers, Name, RT),
    (   mv_tree_has(RT, Key)
    ->  Line = 'yes'
    ;   Line = 'no'
    ),
    Out1 = [Line|Out].

mv_cmd(p, Args, C, T, Staged, Readers, Out, C, T, Staged, Readers, Out1) :- !,
    mv_arg_name(Args, Name),
    mv_reader_tree(Readers, Name, tree(_, Root)),
    bt_inorder(Root, Keys),
    mv_key_lines(Keys, Out, Out1).

mv_cmd(e, Args, C, T, Staged, Readers, Out, C, T, Staged, Readers1, Out) :- !,
    mv_arg_name(Args, Name),
    mv_reader_del(Readers, Name, Readers1).

mv_cmd(Cmd, _, _, _, _, _, _, _, _, _, _, _) :-
    format(atom(M), 'unknown mvccs command ~w', [Cmd]),
    throw(M).

mv_arg_name([A|_], A) :- atom(A).
mv_arg_name([], '') :- !.
mv_arg_name([A|_], A).

mv_arg_key([A|_], Key) :-
    atom_number(A, Key).
mv_arg_key([], 0).

mv_arg_name_key([Name, KeyAtom|_], Name, Key) :-
    atom_number(KeyAtom, Key).
mv_arg_name_key([Name], Name, 0) :- !.
mv_arg_name_key([], '', 0).

mv_commit_tree([], Tree, Tree) :- !.
mv_commit_tree([Key|Keys], Tree0, Tree) :-
    bt_insert(Tree0, Key, Tree1),
    mv_commit_tree(Keys, Tree1, Tree).

mv_tree_has(tree(_, Root), Key) :-
    bt_inorder(Root, Keys),
    memberchk(Key, Keys).

mv_reader_put([], Name, Tree, [rd(Name, Tree)]) :- !.
mv_reader_put([rd(N, T)|Rs], Name, Tree, Out) :-
    (   N == Name
    ->  Out = [rd(Name, Tree)|Rs]
    ;   Out = [rd(N, T)|Rest],
        mv_reader_put(Rs, Name, Tree, Rest)
    ).

mv_reader_tree(Readers, Name, tree(2, Root)) :-
    (   memberchk(rd(Name, RT), Readers)
    ->  RT = tree(_, Root)
    ;   Root = n([], [])
    ).

mv_reader_del([], _, []) :- !.
mv_reader_del([rd(N, T)|Rs], Name, Out) :-
    (   N == Name
    ->  Out = Rs
    ;   Out = [rd(N, T)|Rest],
        mv_reader_del(Rs, Name, Rest)
    ).

mv_key_lines([], Acc, Acc).
mv_key_lines([K|Ks], Acc, Out) :-
    format(atom(A), '~w', [K]),
    mv_key_lines(Ks, [A|Acc], Out).

%% ---- reference state: persistent sorted key lists ----------------------

reference_initial(mvccs, _, mvr(0, [], [], [], [])).

reference_operation(mvccs, line, Ref, Args, _K, Ref1) :- !,
    mv_line_text(Args, Text),
    mv_ref_line(Text, Ref, Ref1).

reference_operation(mvccs, Name, _, _, _, _) :-
    format(atom(M), 'unknown mvccs reference operation ~w', [Name]),
    throw(M).

mv_ref_line(Text, mvr(C, Committed, Staged, Readers, Out),
            mvr(C1, Committed1, Staged1, Readers1, Out1)) :-
    mv_tokens(Text, Tok),
    (   Tok == []
    ->  C1 = C, Committed1 = Committed, Staged1 = Staged,
        Readers1 = Readers, Out1 = Out
    ;   Tok = [Cmd|Args],
        mv_ref_cmd(Cmd, Args, C, Committed, Staged, Readers, Out,
                   C1, Committed1, Staged1, Readers1, Out1)
    ).

mv_ref_cmd(i, Args, C, Cm, Staged, Rs, Out,
           C, Cm, Staged1, Rs, Out) :- !,
    mv_arg_key(Args, Key),
    ord_union(Staged, [Key], Staged1).

mv_ref_cmd(c, _, C, Cm, Staged, Rs, Out,
           C1, Cm1, [], Rs, Out) :- !,
    mv_merge_unique(Cm, Staged, Cm1),
    C1 is C + 1.

mv_ref_cmd(b, Args, C, Cm, Staged, Rs, Out,
           C, Cm, Staged, Rs1, Out) :- !,
    mv_arg_name(Args, Name),
    mv_ref_reader_put(Rs, Name, Cm, Rs1).

mv_ref_cmd(r, Args, C, Cm, Staged, Rs, Out,
           C, Cm, Staged, Rs, Out1) :- !,
    mv_arg_name_key(Args, Name, Key),
    (   memberchk(mrd(Name, Keys), Rs),
        memberchk(Key, Keys)
    ->  Line = 'yes'
    ;   Line = 'no'
    ),
    Out1 = [Line|Out].

mv_ref_cmd(p, Args, C, Cm, Staged, Rs, Out,
           C, Cm, Staged, Rs, Out1) :- !,
    mv_arg_name(Args, Name),
    (   memberchk(mrd(Name, Keys), Rs)
    ->  mv_key_lines(Keys, Out, Out1)
    ;   Out1 = Out
    ).

mv_ref_cmd(e, Args, C, Cm, Staged, Rs, Out,
           C, Cm, Staged, Rs1, Out) :- !,
    mv_arg_name(Args, Name),
    mv_ref_reader_del(Rs, Name, Rs1).

mv_ref_cmd(Cmd, _, _, _, _, _, _, _, _, _, _, _) :-
    format(atom(M), 'unknown mvccs reference command ~w', [Cmd]),
    throw(M).

mv_ref_reader_put([], Name, Keys, [mrd(Name, Keys)]) :- !.
mv_ref_reader_put([mrd(N, Ks)|Rs], Name, Keys, Out) :-
    (   N == Name
    ->  Out = [mrd(Name, Keys)|Rs]
    ;   Out = [mrd(N, Ks)|Rest],
        mv_ref_reader_put(Rs, Name, Keys, Rest)
    ).

mv_ref_reader_del([], _, []) :- !.
mv_ref_reader_del([mrd(N, Ks)|Rs], Name, Out) :-
    (   N == Name
    ->  Out = Rs
    ;   Out = [mrd(N, Ks)|Rest],
        mv_ref_reader_del(Rs, Name, Rest)
    ).

mv_merge_unique([], B, B) :- !.
mv_merge_unique(A, [], A) :- !.
mv_merge_unique([A|As], [B|Bs], Out) :-
    (   A < B
    ->  Out = [A|Rest],
        mv_merge_unique(As, [B|Bs], Rest)
    ;   B < A
    ->  Out = [B|Rest],
        mv_merge_unique([A|As], Bs, Rest)
    ;   Out = [A|Rest],
        mv_merge_unique(As, Bs, Rest)
    ).

reference_observe(mvccs, mvr(_, _, _, _, OutRev), Text) :-
    reverse(OutRev, Lines),
    mv_join(Lines, Text).

%% ---- traces and hidden cases -------------------------------------------

generate_trace(mvccs, Seed, Steps, _K, Ops) :-
    set_random(seed(Seed)),
    findall(op(line, json([text-Line])),
            ( between(1, Steps, _),
              R is random(12),
              X is random(21) - 10,
              N is random(3),
              mv_random_line(R, X, N, Line)
            ),
            Ops).

%% All six commands on three readers. observe/3 sees what r and p print: a
%% trace of i and c alone shows the same, empty, text whatever a commit does.
mv_random_line(R, X, _, Line) :- R < 4, !, format(atom(Line), 'i ~w', [X]).
mv_random_line(R, _, _, 'c') :- R < 6, !.
mv_random_line(R, _, N, Line) :- R < 8, !, format(atom(Line), 'b r~w', [N]).
mv_random_line(R, X, N, Line) :- R < 10, !, format(atom(Line), 'r r~w ~w', [N, X]).
mv_random_line(10, _, N, Line) :- !, format(atom(Line), 'p r~w', [N]).
mv_random_line(_, _, N, Line) :- format(atom(Line), 'e r~w', [N]).

scripted_traces(mvccs, _K, Traces) :-
    bench_cases(mvccs, Cases),
    findall(trace(Name, Ops),
            member(case(Name, Ops, _), Cases),
            Traces).

bench_cases(mvccs, CasesOut) :-
    bench_task(mvccs, _, RawCases),
    findall(case(Name, Ops, Expected),
            ( nth1(I, RawCases, case(Input, Expected)),
              format(atom(Name), 'mvccs-case-~w', [I]),
              mv_lines_from_atom(Input, Lines),
              findall(op(line, json([text-L])), member(L, Lines), Ops)
            ),
            CasesOut).

mv_lines_from_atom(Atom, Lines) :-
    atom_codes(Atom, Codes),
    mv_split_lines(Codes, Lines).

mv_split_lines([], []) :- !.
mv_split_lines(Codes, [L|Ls]) :-
    mv_take_line(Codes, LCs, Rest),
    atom_codes(L, LCs),
    mv_split_lines(Rest, Ls).

mv_take_line([], [], []) :- !.
mv_take_line([10|Cs], [], Cs) :- !.
mv_take_line([C|Cs], [C|Ws], Rest) :-
    mv_take_line(Cs, Ws, Rest).

%% ---- obligations -------------------------------------------------------

violations(mvccs, mv(C, T, Staged, Readers, _Out), K, Vs) :-
    mv_k(K, min_degree, 2, Tdeg),
    findall(V, mv_violation(C, Tdeg, T, Staged, Readers, V), Vs).

mv_violation(_, Tdeg, T, _, _, V) :-
    violations(btree, T, json([degree-Tdeg]), BVs),
    member(V, BVs).

mv_violation(_, Tdeg, _, _, Readers, V) :-
    member(rd(_, RT), Readers),
    violations(btree, RT, json([degree-Tdeg]), BVs),
    member(V, BVs).

mv_violation(_, _, _, Staged, _, v('staged_keys', M)) :-
    \+ bt_strictly(Staged),
    format(atom(M), 'staged keys ~w are not strictly increasing', [Staged]).

mv_violation(C, _, _, _, _, v('commit_id', M)) :-
    \+ ( integer(C), C >= 0 ),
    format(atom(M), 'commit id ~w is not a non-negative integer', [C]).

mv_violation(_, _, _, _, Readers, v('readers_unique', M)) :-
    mv_reader_names(Readers, Names),
    sort(Names, Sorted),
    length(Names, N1),
    length(Sorted, N2),
    N1 =\= N2,
    format(atom(M), 'reader names ~w are not distinct', [Names]).

repair(mvccs, _, _, _) :- fail.

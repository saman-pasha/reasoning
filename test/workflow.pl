%% coding/workflow/ -- the general six-stage reasoning workflow in Cocolog.
%%
%%     cocolog -s test/workflow.pl       from this repository's root
%%
%% The cases: a B-Tree plug-in domain end to end; the B-Tree obligation
%% checks on malformed trees; a bounded-counter domain proving the engine
%% is not B-Tree specific; counterexample preservation, repair and replay
%% on a faulty add transition; domain validation of acquired knowledge;
%% model knowledge acquisition and fault repair through a stub (two
%% rounds, then a full run whose knowledge source is model); and the CLI's
%% exit statuses and artifacts. No call leaves the machine.

:- use_module('test/prelude.pl').
:- use_module('coding/workflow/workflow.pl').
:- use_module('coding/workflow/domains/btree.pl').
:- use_module('coding/workflow/domains/counter.pl').
:- use_module('coding/workflow/domains/counter_faulty.pl').
:- use_module(library(reasoning/reason)).
:- use_module(library(json)).

main :-
    forall(member(S, [btree_workflow, btree_obligations, counter_workflow,
                      faulty_repair, knowledge_validation, knowledge_stub,
                      cli]),
           once(S)),
    retractall(reason_live_stub(_, _, _)),
    checks_done.

no_model :-
    forall(member(V, ['REASON_LIVE_KEY', 'ANTHROPIC_API_KEY', 'OPENAI_API_KEY']),
           unsetenv(V)),
    retractall(reason_live_stub(_, _, _)).

wf_t_yesno(G, R) :-
    (   call(G)
    ->  R = yes
    ;   R = no
    ).

wf_t_file(Dir, Name, File) :-
    atom_concat(Dir, '/', D1),
    atom_concat(D1, Name, File).

wf_t_exists(Dir, Name) :-
    wf_t_file(Dir, Name, File),
    exists_file(File).

wf_t_exists_file(File, R) :-
    (   exists_file(File)
    ->  R = yes
    ;   R = no
    ).

wf_t_json(File, Json) :-
    read_file_to_codes(File, Codes),
    atom_codes(Atom, Codes),
    json_parse(Atom, Json).

wf_t_contains(Text, Part, R) :-
    (   sub_atom(Text, _, _, _, Part)
    ->  R = yes
    ;   R = no
    ).

wf_t_vname(v(N, _), N).
wf_t_vname(v(N, _, _), N).

wf_t_names(Vs, Names) :-
    findall(N, ( member(V, Vs), wf_t_vname(V, N) ), Ns0),
    sort(Ns0, Names).

wf_t_has_ob(Vs, Ob, R) :-
    wf_t_names(Vs, Names),
    (   memberchk(Ob, Names)
    ->  R = yes
    ;   R = no
    ).

wf_t_all_files(Dir, Names, R) :-
    findall(N, ( member(N, Names), \+ wf_t_exists(Dir, N) ), Missing),
    (   Missing == []
    ->  R = yes
    ;   R = no
    ).

wf_t_dir(Dir, Name, R) :-
    wf_t_file(Dir, Name, Path),
    (   exists_directory(Path)
    ->  R = yes
    ;   R = no
    ).

%% ---- B-Tree end to end -------------------------------------------------

btree_workflow :-
    section('general workflow: B-Tree from seed facts'),
    no_model,
    scratch(Dir),
    workflow_run(btree, [out(Dir), steps(20), proof_seeds([1,2]),
                         exec_seeds([3,4])], R),
    R = wf_report(Pass, Q, Usage, Source, _, _),
    check('B-Tree workflow passes', Pass, true),
    check('B-Tree knowledge source is seed', Source, seed),
    wf_t_all_files(Dir, ['knowledge.json',
                         'formal_representation.json',
                         'transformations.json', 'proof.json',
                         'execution.json',
                         'counterexample_analysis.json', 'report.json'],
                   AllFiles),
    check('all artifacts written', AllFiles, yes),
    wf_t_dir(Dir, counterexamples, CeDir),
    check('counterexamples directory exists', CeDir, yes),
    wf_json_get(Q, proof_pass, no, PP),
    check('proof obligations pass', PP, @(true)),
    wf_json_get(Q, execution_pass, no, EP),
    check('execution against reference passes', EP, @(true)),
    wf_json_get(Q, obligations_checked, 0, OC),
    wf_t_yesno(OC > 0, OCYes),
    check('obligations were checked', OCYes, yes),
    wf_json_get(Q, counterexamples, -1, NCE),
    check('no counterexamples', NCE, 0),
    wf_json_get(Usage, calls, -1, Calls),
    check('seed mode made no model call', Calls, 0),
    wf_t_file(Dir, 'knowledge.json', KF),
    wf_t_json(KF, KJ),
    wf_json_get(KJ, source, no, KS),
    check('knowledge.json records seed source', KS, seed),
    wf_json_get(KJ, knowledge, no, KK),
    wf_json_get(KK, degree, 0, Deg),
    wf_t_yesno(integer(Deg), DegInt),
    check('knowledge degree is an integer', DegInt, yes),
    wf_t_yesno(Deg >= 2, DegTwo),
    check('knowledge degree is at least 2', DegTwo, yes),
    wf_t_file(Dir, 'formal_representation.json', FF),
    wf_t_json(FF, FJ),
    wf_json_get(FJ, obligations, [], Obls),
    length(Obls, NOb),
    check('six obligation documents', NOb, 6),
    wf_json_get(FJ, initial_violations, [], IVs),
    check('initial state has no violations', IVs, []),
    wf_t_file(Dir, 'transformations.json', TF),
    wf_t_json(TF, TJ),
    wf_json_get(TJ, operations, [], Ops),
    check('two operations recorded', Ops, [insert, delete]),
    wf_t_file(Dir, 'report.json', RF),
    wf_t_json(RF, RJ),
    wf_json_get(RJ, quality, no, RQ),
    wf_json_get(RQ, pass, no, RPass),
    check('report.json quality pass', RPass, @(true)).

%% ---- malformed trees caught by obligations -----------------------------

btree_obligations :-
    section('B-Tree obligations catch malformed trees'),
    seed_knowledge(btree, K),
    violations(btree,
               tree(2, n([1,3,2], [n([0],[]), n([4],[]),
                                   n([5],[]), n([6],[])])), K, V1),
    wf_t_has_ob(V1, node_keys_strictly_increasing, H1),
    check('unsorted node keys flagged', H1, yes),
    violations(btree,
               tree(2, n([5], [n([1,2,3,4], []), n([6], [])])), K, V2),
    wf_t_has_ob(V2, occupancy, H2),
    check('overfull non-root node flagged', H2, yes),
    violations(btree,
               tree(2, n([5], [n([1], [])])), K, V3),
    wf_t_has_ob(V3, child_count, H3),
    check('wrong child count flagged', H3, yes),
    violations(btree,
               tree(2, n([5], [n([1,6], []), n([7], [])])), K, V4),
    wf_t_has_ob(V4, bst_order, H4),
    check('BST separation violation flagged', H4, yes),
    violations(btree,
               tree(2, n([2], [n([1], []),
                               n([3], [n([4], []), n([5], [])])])), K, V5),
    wf_t_has_ob(V5, equal_leaf_depth, H5),
    check('unequal leaf depths flagged', H5, yes),
    violations(btree,
               tree(2, n([], [n([1], [])])), K, V6),
    wf_t_has_ob(V6, root_contract, H6),
    check('uncontracted root flagged', H6, yes),
    violations(btree,
               tree(2, n([2], [n([1], []), n([3], [])])), K, V7),
    check('well-formed small tree has no violation', V7, []),
    violations(btree, tree(3, n([], [])), K, V8),
    wf_t_has_ob(V8, degree, H8),
    check('state degree differing from knowledge flagged', H8, yes).

%% ---- bounded counter (not a tree) --------------------------------------

counter_workflow :-
    section('general workflow: bounded counter (a second domain)'),
    no_model,
    scratch(Dir),
    workflow_run(counter, [out(Dir), steps(15), proof_seeds([11]),
                           exec_seeds([12])], R),
    R = wf_report(Pass, Q, _, Source, _, _),
    check('counter workflow passes', Pass, true),
    check('counter knowledge source is seed', Source, seed),
    wf_json_get(Q, proof_pass, no, PP),
    check('counter proof passes', PP, @(true)),
    wf_json_get(Q, execution_pass, no, EP),
    check('counter execution passes', EP, @(true)),
    wf_json_get(Q, obligations_checked, 0, OC),
    wf_t_yesno(OC > 0, OCYes),
    check('counter obligations were checked', OCYes, yes),
    wf_t_file(Dir, 'knowledge.json', KF),
    wf_t_json(KF, KJ),
    wf_json_get(KJ, knowledge, no, KK),
    wf_json_get(KK, min, -99, Min),
    wf_json_get(KK, max, -99, Max),
    check('counter seed bounds copied from knowledge', Min-Max, 0-5),
    wf_t_file(Dir, 'transformations.json', TF),
    wf_t_json(TF, TJ),
    wf_json_get(TJ, operations, [], Ops),
    check('counter operations recorded', Ops, [add, remove]).

%% ---- counterexample preservation, repair and replay --------------------

faulty_repair :-
    section('counterexample preservation and repair'),
    no_model,
    scratch(Dir),
    workflow_run(counter_faulty, [out(Dir), steps(15), proof_seeds([21]),
                                  exec_seeds([22])], R),
    R = wf_report(Pass, Q, _, Source, _, _),
    check('faulty counter repairs and passes', Pass, true),
    check('faulty counter used seed knowledge', Source, seed),
    wf_json_get(Q, proof_pass, no, PP),
    check('proof passes after repair and replay', PP, @(true)),
    wf_json_get(Q, execution_pass, no, EP),
    check('execution passes with repaired add', EP, @(true)),
    wf_json_get(Q, counterexamples, 0, NCE),
    check('one counterexample preserved', NCE, 1),
    wf_json_get(Q, repairs_succeeded, 0, NR),
    check('one repair succeeded', NR, 1),
    wf_t_file(Dir, 'counterexamples/ce-1.json', CEF),
    wf_t_exists_file(CEF, CEFYes),
    check('ce-1.json exists', CEFYes, yes),
    wf_t_json(CEF, CEJ),
    wf_json_get(CEJ, stage, no, Stage),
    check('counterexample stage is proof', Stage, proof),
    wf_json_get(CEJ, problem, no, Prob),
    check('counterexample names the problem', Prob, 'counter-faulty'),
    wf_json_get(CEJ, trace_name, no, TrName),
    check('clamp-high scripted trace failed', TrName, 'clamp-high'),
    wf_json_get(CEJ, step, 0, Step),
    check('failing step is the second add', Step, 2),
    wf_json_get(CEJ, state_before, -1, Before),
    wf_json_get(CEJ, state_after, -1, After),
    check('failing transition state', Before-After, 5-10),
    wf_json_get(CEJ, violations, [], Vs),
    wf_t_yesno(Vs \== [], VsYes),
    check('violation list is not empty', VsYes, yes),
    Vs = [VJ|_],
    wf_json_get(VJ, obligation, none, Ob),
    check('violated obligation is bounds', Ob, bounds),
    wf_t_file(Dir, 'counterexample_analysis.json', AF),
    wf_t_json(AF, AJ),
    wf_json_get(AJ, count, 0, Count),
    check('analysis counts the counterexample', Count, 1),
    wf_json_get(AJ, repairs_succeeded, 0, ROk),
    check('analysis counts the repair', ROk, 1),
    wf_json_get(AJ, repairs, [], Repairs),
    Repairs = [RJ|_],
    wf_json_get(RJ, transition, none, Trans),
    wf_json_get(RJ, success, no, Succ),
    check('repair names add', Trans, add),
    check('repair succeeded', Succ, @(true)),
    wf_t_file(Dir, 'execution.json', EF),
    wf_t_json(EF, EJ),
    wf_json_get(EJ, pass, no, EPass),
    check('execution artifact pass after repair', EPass, @(true)),
    wf_t_file(Dir, 'report.json', RF),
    wf_t_json(RF, RFJ),
    wf_json_get(RFJ, quality, no, RQ),
    wf_json_get(RQ, pass, no, RPass),
    check('report.json quality pass after repair', RPass, @(true)).

%% ---- knowledge validation ----------------------------------------------

knowledge_validation :-
    section('domain validation of acquired knowledge'),
    no_model,
    seed_knowledge(btree, KB),
    validate_knowledge(btree, KB, BF),
    check('B-Tree seed knowledge is valid', BF, []),
    validate_knowledge(btree,
        json([degree-1, definition-'x', invariants-['a'], rules-json([])]),
        F1),
    wf_t_yesno(F1 \== [], F1Yes),
    check('B-Tree rejects degree 1', F1Yes, yes),
    validate_knowledge(btree,
        json([degree-2, definition-'x', invariants-[], rules-json([])]),
        F2),
    wf_t_yesno(F2 \== [], F2Yes),
    check('B-Tree rejects empty invariants', F2Yes, yes),
    seed_knowledge(counter, KC),
    validate_knowledge(counter, KC, CF),
    check('counter seed knowledge is valid', CF, []),
    validate_knowledge(counter,
        json([min-5, max-1, invariants-['a'], rules-json([])]), F3),
    wf_t_yesno(F3 \== [], F3Yes),
    check('counter rejects inverted bounds', F3Yes, yes),
    validate_knowledge(counter,
        json([min-0, max-3, invariants-[], rules-json([])]), F4),
    wf_t_yesno(F4 \== [], F4Yes),
    check('counter rejects empty invariants', F4Yes, yes).

%% ---- model acquisition through a stub ----------------------------------

knowledge_stub :-
    section('model knowledge acquisition and fault repair (stub)'),
    no_model,
    scratch(Dir),
    Good = '{"min":0,"max":10,"invariants":["bounded"],"rules":{"add":"clamp max","remove":"clamp min"}}',
    Bad = '{"min":0,"max":-5,"invariants":["bounded"],"rules":{}}',
    assertz(reason_live_stub('THE RULES FOUND THESE FAULTS',
                             workflow_knowledge, Good)),
    assertz(reason_live_stub('Give the counter bounds',
                             workflow_knowledge, Bad)),
    wf_acquire_knowledge(counter, [out(Dir), knowledge_attempts-3],
                         K, Src, Rounds, Usage),
    check('acquired knowledge source is model', Src, model),
    length(Rounds, NR),
    check('one fault round then one good round', NR, 2),
    wf_json_get(K, max, 0, Max),
    check('repaired knowledge has the corrected max', Max, 10),
    wf_json_get(Usage, calls, 0, Calls),
    check('usage counts both model calls', Calls, 2),
    Rounds = [R1|_],
    wf_json_get(R1, faults, [], F1),
    wf_t_yesno(F1 \== [], F1Yes),
    check('first round records its faults', F1Yes, yes),
    retractall(reason_live_stub(_, _, _)),
    assertz(reason_live_stub('Give the counter bounds',
                             workflow_knowledge, Good)),
    scratch(Dir2),
    workflow_run(counter, [out(Dir2), steps(10), proof_seeds([5]),
                           exec_seeds([6])], R),
    R = wf_report(Pass, Q, Usage2, Src2, _, _),
    check('workflow with model knowledge passes', Pass, true),
    check('workflow knowledge source is model', Src2, model),
    wf_json_get(Q, pass, no, QPass),
    check('workflow quality pass with model knowledge', QPass, @(true)),
    wf_json_get(Usage2, calls, 0, Calls2),
    check('workflow used the model once', Calls2, 1),
    wf_t_file(Dir2, 'knowledge.json', KF),
    wf_t_json(KF, KJ),
    wf_json_get(KJ, source, no, KS),
    check('knowledge.json source is model', KS, model),
    wf_json_get(KJ, knowledge, no, KK),
    wf_json_get(KK, max, 0, Max2),
    check('workflow state used the acquired max', Max2, 10),
    retractall(reason_live_stub(_, _, _)).

%% ---- command line ------------------------------------------------------

cli :-
    section('command line runner'),
    no_model,
    scratch(Dir),
    atom_concat(Dir, '/counter', OutC),
    format(atom(A1), '-s coding/workflow/run.pl -- --problem counter --out ~w --steps 8 --proof-seeds 1 --exec-seeds 2', [OutC]),
    cocolog_run(A1, T1, E1),
    check('CLI counter exit status', E1, 0),
    wf_t_contains(T1, 'quality: pass=true proof=true execution=true', C1),
    check('CLI counter reports pass', C1, yes),
    wf_t_file(OutC, 'report.json', RepC),
    wf_t_exists_file(RepC, RepCYes),
    check('CLI wrote counter report.json', RepCYes, yes),
    atom_concat(Dir, '/faulty', OutF),
    format(atom(A2), '-s coding/workflow/run.pl -- --problem counter-faulty --out ~w --steps 8 --proof-seeds 1 --exec-seeds 2', [OutF]),
    cocolog_run(A2, T2, E2),
    check('CLI faulty counter exit status', E2, 0),
    wf_t_contains(T2, 'counterexamples=1 repairs=1', C2),
    check('CLI faulty counter reports the repair', C2, yes),
    wf_t_file(OutF, 'counterexamples/ce-1.json', CeF),
    wf_t_exists_file(CeF, CeFYes),
    check('CLI faulty run preserved ce-1.json', CeFYes, yes),
    cocolog_run('-s coding/workflow/run.pl -- --problem nope', _, E3),
    check('CLI unknown problem exit status', E3, 1).

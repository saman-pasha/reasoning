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
:- use_module('coding/workflow/prompt_workflow.pl').
:- use_module('coding/workflow/bugyguard.pl').
:- use_module('coding/workflow/cases.pl').
:- use_module('coding/workflow/domains/btree.pl').
:- use_module('coding/workflow/domains/counter.pl').
:- use_module('coding/workflow/domains/counter_faulty.pl').
:- use_module('coding/workflow/domains/task_stable_sort.pl').
:- use_module('coding/workflow/domains/task_running_max.pl').
:- use_module('coding/workflow/domains/task_word_count.pl').
:- use_module('coding/workflow/domains/task_mvccs.pl').
:- use_module(library(reasoning/reason)).
:- use_module(library(json)).

main :-
    forall(member(S, [btree_workflow, btree_obligations, counter_workflow,
                      faulty_repair, knowledge_validation, knowledge_stub,
                      workflow_tasks, prompt_workflow, prompt_charter,
                      prompt_apply, cli]),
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

wf_t_lines(File, Lines) :-
    read_file_to_codes(File, Codes),
    atom_codes(Atom, Codes),
    atom_string(Atom, Str),
    split_string(Str, "\n", "", Raw),
    findall(L, ( member(L, Raw), string_length(L, N), N > 0 ), Lines).

wf_t_last_json_line(File, Json) :-
    wf_t_lines(File, Lines),
    reverse(Lines, [Last|_]),
    json_parse(Last, Json).

wf_t_has_text(File, Needle) :-
    read_file_to_codes(File, Codes),
    atom_codes(Atom, Codes),
    sub_atom(Atom, _, _, _, Needle).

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

%% ---- free-form prompt charter extraction ------------------------------

prompt_charter :-
    section('bugyguard free-form prompt -> task charter -> code'),
    no_model,
    scratch(Dir),
    Charter = '{"name":"double","params":[{"name":"n","type":"int"}],"result":"int","description":"twice n."}',
    Sheet = '{"functions":[{"name":"double","params":[{"name":"n","type":"int","min":-1000000000,"max":1000000000}],"result":"int","computation":{"kind":"formula","value":"n * 2"},"examples":[{"args":[2],"value":4},{"args":[-3],"value":-6}]}]}',
    retractall(reason_live_stub(_, _, _)),
    assertz(reason_live_stub('Write a function that doubles',
                             workflow_charter, Charter)),
    assertz(reason_live_stub('double(n: int)', plan, Sheet)),
    workflow_prompt_run('Write a function that doubles an integer.',
                        [out(Dir), method(plan), name(double), repairs(0),
                         history_file(off)],
                        Report),
    Report = wp_report(Pass, Q, Usage, model, _, _),
    check('bugyguard free-form prompt passes', Pass, true),
    wf_json_get(Q, pass, no, QP),
    check('bugyguard free-form quality pass', QP, @(true)),
    wf_json_get(Usage, calls, 0, Calls),
    check('bugyguard charter + plan made two fact calls', Calls, 2),
    wf_t_file(Dir, 'charter.json', CF),
    wf_t_json(CF, CJ),
    wf_json_get(CJ, mode, no, Mode),
    wf_json_get(CJ, status, no, Status),
    wf_json_get(CJ, task, no, TaskText),
    check('charter is model-extracted and proposed',
          Mode-Status, extracted-proposed),
    check('charter canonical task fed to planning', TaskText,
          'double(n: int) -> int: twice n.'),
    wf_t_all_files(Dir, ['charter.json', 'knowledge.json',
                         'formal_representation.json', 'evidence.json',
                         'double.pl', 'double.py', 'double.c'], FilesYes),
    check('bugyguard wrote charter, evidence and three sources',
          FilesYes, yes),
    scratch(DirP),
    retractall(reason_live_stub(_, _, _)),
    assertz(reason_live_stub('double(n: int)', plan, Sheet)),
    CharterJ = json([name-double, params-[json([name-n, type-int])],
                     result-int, description-'twice n.']),
    workflow_prompt_run('Make it double an integer.',
                        [out(DirP), method(plan), name(double), repairs(0),
                         charter(CharterJ), history_file(off)],
                        ReportP),
    ReportP = wp_report(PassP, _, UsageP, model, _, _),
    check('provided charter workflow passes', PassP, true),
    wf_json_get(UsageP, calls, 0, CallsP),
    check('provided charter skips model charter extraction', CallsP, 1),
    wf_t_file(DirP, 'charter.json', CFP),
    wf_t_json(CFP, CJP),
    wf_json_get(CJP, mode, no, ModeP),
    wf_json_get(CJP, status, no, StatusP),
    check('provided charter is caller-supported', ModeP-StatusP,
          provided-supported),
    scratch(DirF),
    atom_concat(DirF, '/charter-input.json', CFPath),
    read_file_to_codes(CFP, CFCodes),
    write_file_from_codes(CFPath, CFCodes),
    workflow_prompt_run('Make it double an integer.',
                        [out(DirF), method(plan), name(double), repairs(0),
                         charter_file(CFPath), history_file(off)],
                        ReportF),
    ReportF = wp_report(PassF, _, UsageF, model, _, _),
    check('charter-file workflow passes', PassF, true),
    wf_json_get(UsageF, calls, 0, CallsF),
    check('charter file skips model charter extraction', CallsF, 1),
    wf_t_file(DirF, 'charter.json', CFF),
    wf_t_json(CFF, CJF),
    wf_json_get(CJF, mode, no, ModeF),
    wf_json_get(CJF, status, no, StatusF),
    wf_json_get(CJF, task, no, TaskF),
    check('charter file is file-supported', ModeF-StatusF,
          charter_file-supported),
    check('charter file canonical task fed to planning', TaskF,
          'double(n: int) -> int: twice n.'),
    retractall(reason_live_stub(_, _, _)).

%% ---- safe workspace apply, diffs and history ---------------------------

prompt_apply :-
    section('bugyguard safe apply, diffs and run history'),
    no_model,
    Sheet = '{"functions":[{"name":"double","params":[{"name":"n","type":"int","min":-1000000000,"max":1000000000}],"result":"int","computation":{"kind":"formula","value":"n * 2"},"examples":[{"args":[2],"value":4},{"args":[-3],"value":-6}]}]}',
    assertz(reason_live_stub('double(n: int)', plan, Sheet)),
    scratch(Root),
    atom_concat(Root, '/ws', Ws),
    atom_concat(Root, '/out1', Out1),
    atom_concat(Root, '/out2', Out2),
    atom_concat(Root, '/out3', Out3),
    atom_concat(Root, '/out4', Out4),
    atom_concat(Root, '/history.jsonl', Hist),
    workflow_prompt_run('double(n: int) -> int: twice n.',
                        [out(Out1), write_dir(Ws), method(plan),
                         name(double), repairs(0), history_file(Hist)],
                        R1),
    R1 = wp_report(Pass1, Q1, _, model, _, _),
    check('first workspace apply passes', Pass1, true),
    wf_json_get(Q1, applied, [], Ap1),
    length(Ap1, NAp1),
    check('first workspace apply wrote three files', NAp1, 3),
    wf_t_lines(Hist, HL1),
    length(HL1, NH1),
    check('history appended one line', NH1, 1),
    wf_t_last_json_line(Hist, HJ1),
    wf_json_get(HJ1, tool, no, Tool1),
    wf_json_get(HJ1, pass, no, PassH1),
    wf_json_get(HJ1, version, no, VerH1),
    wf_json_get(HJ1, applied_count, -1, ApH1),
    wf_json_get(HJ1, conflict_count, -1, CoH1),
    check('history entry identifies bugyguard and pass',
          Tool1-PassH1, bugyguard-(@(true))),
    check('history entry version and apply counts',
          VerH1-ApH1-CoH1, '0.5.0'-3-0),
    workflow_prompt_run('double(n: int) -> int: twice n.',
                        [out(Out2), write_dir(Ws), method(plan),
                         name(double), repairs(0), history_file(Hist)],
                        R2),
    R2 = wp_report(Pass2, Q2, _, model, _, _),
    check('second identical apply passes', Pass2, true),
    wf_json_get(Q2, applied, [], Ap2),
    wf_json_get(Q2, conflicts, [], Co2),
    wf_json_get(Q2, transformations, [], Tr2),
    findall(St, ( member(Tr, Tr2),
                  wf_json_get(Tr, status, none, St) ), Sts2),
    check('identical files are same with no conflict',
          Ap2-Co2-Sts2, []-[]-[same, same, same]),
    wf_t_lines(Hist, HL2),
    length(HL2, NH2),
    check('history appended second line', NH2, 2),
    wf_t_file(Ws, 'double.py', PyFile),
    read_file_to_codes(PyFile, OldPy),
    append(OldPy, [10,35,32,99,104,97,110,103,101,100,10], NewPy),
    write_file_from_codes(PyFile, NewPy),
    workflow_prompt_run('double(n: int) -> int: twice n.',
                        [out(Out3), write_dir(Ws), method(plan),
                         name(double), repairs(0), history_file(Hist)],
                        R3),
    R3 = wp_report(Pass3, Q3, _, model, _, _),
    check('conflicting workspace apply does not pass', Pass3, false),
    wf_json_get(Q3, applied, [], Ap3),
    wf_json_get(Q3, conflicts, [], Co3),
    length(Co3, NCo3),
    check('conflicting workspace apply reports one conflict',
          Ap3-NCo3, []-1),
    (   wf_t_has_text(PyFile, 'changed')
    ->  Tm3 = yes
    ;   Tm3 = no
    ),
    check('conflict preserved the existing file', Tm3, yes),
    wf_t_last_json_line(Hist, HJ3),
    wf_json_get(HJ3, pass, no, PassH3),
    wf_json_get(HJ3, conflict_count, -1, CoH3),
    check('history records the conflict and failed pass',
          PassH3-CoH3, (@(false))-1),
    workflow_prompt_run('double(n: int) -> int: twice n.',
                        [out(Out4), write_dir(Ws), method(plan),
                         name(double), repairs(0), replace(true),
                         history_file(Hist)],
                        R4),
    R4 = wp_report(Pass4, Q4, _, model, _, _),
    check('replace workspace apply passes', Pass4, true),
    wf_json_get(Q4, applied, [], Ap4),
    length(Ap4, NAp4),
    wf_json_get(Q4, conflicts, [], Co4),
    length(Co4, NCo4),
    wf_json_get(Q4, replace, no, Rep4),
    check('replace reports one applied file and no conflicts',
          NAp4-NCo4-Rep4, 1-0-(@(true))),
    (   wf_t_has_text(PyFile, 'changed')
    ->  Tm4 = yes
    ;   Tm4 = no
    ),
    check('replace overwrote the old workspace file', Tm4, no),
    wf_t_file(Out4, 'patches/double.py.diff', Diff4),
    wf_t_exists_file(Diff4, DiffYes4),
    check('replace saved a diff patch', DiffYes4, yes),
    (   wf_t_has_text(Diff4, 'changed')
    ->  DiffContent = yes
    ;   DiffContent = no
    ),
    check('diff patch shows the replaced content', DiffContent, yes),
    wf_t_lines(Hist, HL4),
    length(HL4, NH4),
    check('history appended all four runs', NH4, 4),
    retractall(reason_live_stub(_, _, _)).

%% ---- generic prompt-driven workflow -----------------------------------

prompt_workflow :-
    section('prompt-driven workflow (no task domain)'),
    no_model,
    scratch(Dir),
    Reply = '{\"functions\":[{\"name\":\"double\",\"params\":[{\"name\":\"n\",\"type\":\"int\",\"min\":-1000000000,\"max\":1000000000}],\"result\":\"int\",\"computation\":{\"kind\":\"formula\",\"value\":\"n * 2\"},\"examples\":[{\"args\":[2],\"value\":4},{\"args\":[-3],\"value\":-6}]}]}',
    retractall(reason_live_stub(_, _, _)),
    assertz(reason_live_stub('double(n: int)', plan, Reply)),
    scratch(DirW),
    workflow_prompt_run('double(n: int) -> int: twice n.',
                        [out(Dir), write_dir(DirW), method(plan),
                         name(double), repairs(0), history_file(off)],
                        Report),
    Report = wp_report(Pass, Quality, Usage, model, _, _),
    check('prompt workflow passes', Pass, true),
    wf_json_get(Quality, proof_pass, no, ProofPass),
    check('prompt proof obligations pass', ProofPass, @(true)),
    wf_json_get(Quality, execution_pass, no, ExecPass),
    check('prompt execution in three targets passes', ExecPass, @(true)),
    wf_json_get(Usage, calls, 0, Calls),
    check('prompt knowledge acquisition called model once', Calls, 1),
    wf_t_all_files(Dir, ['charter.json', 'knowledge.json',
                         'formal_representation.json', 'transformations.json',
                         'proof.json', 'execution.json', 'evidence.json',
                         'workspace_verification.json',
                         'counterexample_analysis.json',
                         'report.json', 'double.pl', 'double.py', 'double.c'],
                   FilesYes),
    check('prompt artifacts and three sources written', FilesYes, yes),
    wf_t_file(Dir, 'evidence.json', EvF),
    wf_t_json(EvF, EvJ),
    wf_json_get(EvJ, counts, no, EvC),
    wf_json_get(EvC, proposed, -1, NProp),
    wf_json_get(EvC, supported, -1, NSup),
    wf_json_get(EvC, verified, -1, NVer),
    wf_json_get(EvC, rejected, -1, NRej),
    check('evidence statuses: proposed/supported/verified/rejected',
          [NProp, NSup, NVer, NRej], [0, 1, 2, 0]),
    wf_json_get(Quality, written, [], WrittenRows),
    length(WrittenRows, NWritten),
    check('write_dir written rows for three targets', NWritten, 3),
    wf_t_all_files(DirW, ['double.pl', 'double.py', 'double.c'], WFiles),
    check('write_dir received all three generated sources', WFiles, yes),
    wf_json_get(Quality, workspace_pass, no, WsPass),
    check('workspace verification pass', WsPass, @(true)),
    wf_json_get(Quality, workspace_verification, [], WsRows),
    length(WsRows, NWs),
    check('workspace verification ran three targets', NWs, 3),
    wf_t_file(Dir, 'execution.json', EF),
    wf_t_json(EF, EJ),
    wf_json_get(EJ, calls, 0, ExCalls),
    check('prompt execution covers the two examples', ExCalls, 2),
    retractall(reason_live_stub(_, _, _)).

%% ---- task domains and hidden cases ------------------------------------

workflow_tasks :-
    section('task domains and hidden benchmark cases'),
    no_model,
    forall(member(T, [stable_sort, running_max, word_count, mvccs]),
           once(wf_task_case(T))),
    retractall(reason_live_stub(_, _, _)),
    Good = '{"direction":"descending","ties":"preserve","definition":"Names sorted by score descending while preserving input order for equal scores.","invariants":["higher scores come first","equal scores keep input order"],"rules":{"push":"insert each record in its allowed order"}}',
    Bad = '{"direction":"ascending","ties":"preserve","definition":"Names sorted ascending.","invariants":["ascending order"],"rules":{"push":"insert ascending"}}',
    assertz(reason_live_stub('THE RULES FOUND THESE FAULTS',
                             workflow_knowledge, Good)),
    assertz(reason_live_stub('For this stable_sort task',
                             workflow_knowledge, Bad)),
    scratch(DirR),
    workflow_run(stable_sort, [out(DirR), steps(10), proof_seeds([7]),
                               exec_seeds([8]), knowledge_attempts-3], RR),
    RR = wf_report(PassR, _, UsageR, SrcR, _, _),
    check('stable_sort with model knowledge repaired passes', PassR, true),
    check('stable_sort knowledge source model', SrcR, model),
    wf_json_get(UsageR, calls, 0, CallsR),
    check('wrong fact took one repair question', CallsR, 2),
    wf_t_file(DirR, 'knowledge.json', KFR),
    wf_t_json(KFR, KJR),
    wf_json_get(KJR, rounds, [], RoundsR),
    length(RoundsR, NRounds),
    check('two knowledge rounds recorded', NRounds, 2),
    wf_json_get(KJR, knowledge, no, KR),
    wf_json_get(KR, direction, no, DirVal),
    check('repaired direction is descending', DirVal, descending),
    bench_cases(stable_sort, CasesR),
    wf_cases_check(stable_sort, KR, CasesR, wf_cases(CasePassR, RightR, TotalR, WrongR)),
    check('all stable_sort cases right after repair', CasePassR, yes),
    check('all seven stable_sort cases ran', RightR-TotalR, 7-7),
    check('no wrong cases after repair', WrongR, []),
    retractall(reason_live_stub(_, _, _)).

wf_task_case(T) :-
    format(atom(L1), '~w workflow passes', [T]),
    format(atom(L2), '~w source seed', [T]),
    format(atom(L3), '~w cases pass', [T]),
    format(atom(L4), '~w cases count', [T]),
    format(atom(L5), '~w obligations checked', [T]),
    format(atom(L6), '~w no wrong cases', [T]),
    scratch(Dir),
    workflow_run(T, [out(Dir), steps(12), proof_seeds([1]), exec_seeds([2])], R),
    R = wf_report(Pass, Q, _, Src, _, _),
    check(L1, Pass, true),
    check(L2, Src, seed),
    wf_t_file(Dir, 'knowledge.json', KF),
    wf_t_json(KF, KJ),
    wf_json_get(KJ, knowledge, no, K),
    bench_cases(T, Cases),
    wf_cases_check(T, K, Cases, wf_cases(CasePass, Right, Total, Wrong)),
    wf_expected_cases(T, Expected),
    check(L3, CasePass, yes),
    check(L4, Right-Total, Expected-Expected),
    wf_json_get(Q, obligations_checked, 0, OC),
    wf_t_yesno(OC > 0, OCYes),
    check(L5, OCYes, yes),
    check(L6, Wrong, []).

wf_expected_cases(stable_sort, 7).
wf_expected_cases(running_max, 4).
wf_expected_cases(word_count, 5).
wf_expected_cases(mvccs, 11).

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
    check('CLI unknown problem exit status', E3, 1),
    atom_concat(Dir, '/bench', OutB),
    format(atom(A4), '-s coding/workflow/bench.pl -- --out ~w --tasks stable_sort,running_max,word_count --steps 8 --proof-seeds 1 --exec-seeds 2', [OutB]),
    cocolog_run(A4, T4, E4),
    check('CLI bench exit status', E4, 0),
    wf_t_contains(T4, 'totals: tasks 3/3 cases 16/16', B4),
    check('CLI bench totals all pass', B4, yes),
    wf_t_file(OutB, 'summary.json', SumF),
    wf_t_exists_file(SumF, SumYes),
    check('CLI bench wrote summary.json', SumYes, yes),
    bugyguard:wpr_parse(['--prompt', 'p', '--write-dir', 'ws',
                         '--replace', '--charter-file', 'c.json',
                         '--history-file', 'h.jsonl'], PO1),
    PO1 = wpr_opts(p, '', '', derive, 2, [cocolog, python, c], task,
                   ws, 'c.json', true, 'h.jsonl'),
    check('CLI parses apply, charter and history options', yes, yes),
    bugyguard:wpr_parse(['--no-history'], PO2),
    PO2 = wpr_opts('', '', '', derive, 2, [cocolog, python, c], task,
                   '', '', false, off),
    check('CLI parses --no-history', yes, yes).

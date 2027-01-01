%% test/bugyguard/engine_local.pl -- the six-stage engine, the local backend's scripts and the Goal A bench
%%     cocolog -s test/bugyguard/engine_local.pl      from this repository's root
%%
%% No model and no network: the model is reason_live_stub/3, or a small server
%% on the loopback. docker and llama-server are stand-ins. The Goal A runner and
%% the plan bench run in a scratch tree, in which coding/ is links to this
%% repository's files and goal_a/ is a copy, so nothing is written here.
%% A check that breaks a predicate takes its clauses out for one goal and puts
%% them back: what a check finds is seen only where there is something to find.

:- use_module('test/prelude.pl').
:- use_module('coding/workflow/workflow.pl').
:- use_module('coding/workflow/cases.pl').
:- use_module('coding/workflow/domains/btree.pl').
:- use_module('coding/workflow/domains/counter.pl').
:- use_module('coding/workflow/domains/counter_faulty.pl').
:- use_module('coding/workflow/domains/task_stable_sort.pl').
:- use_module('coding/workflow/domains/task_running_max.pl').
:- use_module('coding/workflow/domains/task_word_count.pl').
:- use_module('coding/workflow/domains/task_mvccs.pl').
:- use_module(library(reasoning/live)).
:- use_module(library(json)).
:- use_module(library(os)).

main :-
    el_clean_env,
    el_scratch(Dir),
    nb_setval(el_dir, Dir),
    forall(member(S, [el_references, el_facts, el_engine_files, el_engine_hooks,
                      el_wrapper_guards, el_wrapper_runs, el_wrapper_signals,
                      el_gpu_service, el_canary, el_goal_a_scripts,
                      el_autonomous_script, el_class_runner, el_goal_a_runs,
                      el_plan_bench, el_records]),
           (   catch(once(S), E, true)
           ->  ( var(E) -> true ; check(S, raised(E), 'the section ran to its end') )
           ;   check(S, 'the section failed', 'the section ran to its end')
           )),
    el_sh(['rm -rf ', q(Dir)], _, _),
    checks_done.

%% ---- helpers -----------------------------------------------------------

%% a fresh directory: the name that scratch/1 takes may be a leftover of an
%% ended process that had this one's number, and the next name is then tried
el_scratch(Dir) :-
    between(1, 50, _),
    catch(scratch(Dir), _, fail), !.

%% no key, no proxy, no setting of the caller's, and no git configuration
el_clean_env :-
    forall(member(V, ['REASON_LIVE_API', 'REASON_LIVE_URL', 'REASON_LIVE_KEY',
                      'REASON_LIVE_MODEL', 'REASON_LIVE_EFFORT', 'REASON_LIVE_LOG',
                      'REASON_LIVE_JSON', 'REASON_LIVE_JSON_SCHEMA',
                      'REASON_LIVE_STREAM', 'REASON_LIVE_TEMPERATURE',
                      'ANTHROPIC_API_KEY', 'OPENAI_API_KEY', 'LOCAL_SERVER_URL',
                      'LOCAL_PORT', 'LOCAL_HOST', 'LOCAL_MODEL', 'LLAMA_SERVER',
                      'LOCAL_MODEL_NAME', 'LOCAL_CTX', 'LOCAL_GPU_LAYERS',
                      'LOCAL_MAX_TOKENS', 'LOCAL_REASONING_EFFORT',
                      'LOCAL_TIMEOUT', 'LOCAL_RETRIES', 'LOCAL_RETRY_WAIT',
                      'LOCAL_HEALTH_TIMEOUT', 'LOCAL_SERVER_LOG',
                      'LOCAL_VRAM_MB', 'LOCAL_VRAM_MODEL_PERCENT',
                      'LOCAL_LLAMA_ARGS', 'LOCAL_API_KEY', 'BONSAI_RESTART',
                      'BONSAI_SERVICE_NAME', 'BONSAI_HEALTH_TIMEOUT', http_proxy,
                      'HTTP_PROXY', https_proxy, 'HTTPS_PROXY', all_proxy, 'ALL_PROXY',
                      no_proxy, 'NO_PROXY', 'GIT_DIR', 'GIT_WORK_TREE',
                      'GIT_INDEX_FILE', 'GIT_PREFIX']),
           unsetenv(V)),
    setenv('REASON_API_CACHE', off),
    setenv('REASON_LIVE_RETRIES', '0'),
    setenv('GIT_CONFIG_GLOBAL', '/dev/null'),
    setenv('GIT_CONFIG_NOSYSTEM', '1').

el_path(Name, Path) :-
    nb_getval(el_dir, Dir),
    atomic_list_concat([Dir, '/', Name], Path).

el_dir(Name, Path) :-
    el_path(Name, Path),
    make_directory(Path).

%% a command from atoms, q(X) a quoted word; its output and exit status
el_sh(Parts, Text, Exit) :-
    el_sh(Parts, Text, Exit, 60000).

el_sh(Parts, Text, Exit, Ms) :-
    findall(A, ( member(P, Parts), el_word(P, A) ), As),
    atomic_list_concat(As, Cmd),
    shell(Cmd, Text, Exit, Ms).

el_word(q(X), A) :- !,
    atomic_list_concat(Ps, '\'', X),
    atomic_list_concat(Ps, '\'\\\'\'', X1),
    atomic_list_concat(['\'', X1, '\''], A).
el_word(X, X).

el_text(File, Text) :-
    (   exists_file(File)
    ->  read_file_to_codes(File, Cs), atom_codes(Text, Cs)
    ;   Text = ''
    ).

el_lines(Text, Ls) :-
    atomic_list_concat(Ls0, '\n', Text),
    findall(L, ( member(L, Ls0), L \== '' ), Ls).

el_json(File, J) :-
    el_text(File, T),
    ( catch(json_parse(T, J0), _, fail) -> J = J0 ; J = none ).

el_json_lines(File, Js) :-
    el_text(File, T),
    el_lines(T, Ls),
    findall(J, ( member(L, Ls), catch(json_parse(L, J), _, fail) ), Js).

%% the value at a path of keys and list places, or none
el_at(J, [], J) :- !.
el_at(json(Ps), [K|Ks], V) :- memberchk(K-V0, Ps), !, el_at(V0, Ks, V).
el_at(L, [N|Ks], V) :- integer(N), is_list(L), nth1(N, L, V0), !, el_at(V0, Ks, V).
el_at(_, _, none).

el_in(Text, Part, YN) :- ( sub_atom(Text, _, _, _, Part) -> YN = yes ; YN = no ).

%% el_broken(PI, Clauses, Goal): Goal, with Clauses in the place of PI's own
el_broken(Name/Arity, Clauses, Goal) :-
    functor(H, Name, Arity),
    findall((H :- B), clause(H, B), Own),
    Own \== [],
    forall(member(_, Own), retract((H :- _))),
    forall(member(C, Clauses), assertz(C)),
    ( catch(Goal, E, ( print_message(error, E), fail )) -> R = yes ; R = no ),
    retractall(H),
    forall(member(C, Own), assertz(C)),
    R == yes.

%% ---- the domains' references -------------------------------------------

el_run(Domain, Options, Report) :-
    nb_getval(el_dir, Dir),
    atomic_list_concat([Dir, '/run-', Domain], Out),
    workflow_run(Domain, [out(Out)|Options], Report).

el_passes(Domain, Pass) :-
    once(el_run(Domain, [], wf_report(Pass, _, _, _, _, _))).

%% the ok of each random trace of the last run's execution
el_random_oks(Domain, Oks) :-
    atomic_list_concat(['run-', Domain, '/execution.json'], F0),
    el_path(F0, F),
    el_json(F, J),
    el_at(J, [traces], Ts),
    findall(Ok, ( member(T, Ts), el_at(T, [name], N),
                  sub_atom(N, 0, _, _, 'random-seed'), el_at(T, [ok], Ok) ), Oks).

el_wrong_clamp([(counter_add(S, By, K, Out) :-
                     counter_bounds(K, _, Hi), S1 is S + By,
                     ( S1 > Hi -> Out = 0 ; Out = S1 ))]).

%% a commit that loses the last staged key
el_wrong_commit([mv_commit_tree([], T, T),
                 (mv_commit_tree([Key|Keys], T0, T1) :-
                      (   Keys == []
                      ->  T1 = T0
                      ;   bt_insert(T0, Key, T2), mv_commit_tree(Keys, T2, T1) ))]).

%% names with equal scores in the reverse of their input order
el_wrong_order([(ss_before(it(S1, _, Sc1), it(S2, _, Sc2), _, _) :-
                     ( Sc1 =:= Sc2 -> S1 > S2 ; Sc1 > Sc2 ))]).

el_btree_parts([bt_split_node/7-[(bt_split_node(_, _, _, _, _, _, _) :- throw(broken))],
                bt_merge_nodes/4-[(bt_merge_nodes(_, _, _, _) :- throw(broken))],
                bt_borrow_left/3-[(bt_borrow_left(_, _, _) :- throw(broken))],
                bt_borrow_right/3-[(bt_borrow_right(_, _, _) :- throw(broken))],
                bt_root_fix/2-[(bt_root_fix(n([], [_]), _) :- !, throw(broken)),
                               bt_root_fix(Root, Root)]]).

el_degree(T) :-
    retractall(reason_live_stub(_, _, _)),
    format(atom(R), '{"degree":~w,"definition":"d","invariants":["x"],"rules":{"a":"b"}}', [T]),
    assertz(reason_live_stub('minimum degree', workflow_knowledge, R)).

el_references :-
    section('a fault of the implementation is seen by the reference'),
    retractall(reason_live_stub(_, _, _)),
    findall(D-P, ( member(D, [btree, counter, counter_faulty, stable_sort,
                              running_max, word_count, mvccs]),
                   el_passes(D, P) ), L1),
    check('every domain passes as it is', L1,
          [btree-true, counter-true, counter_faulty-true, stable_sort-true,
           running_max-true, word_count-true, mvccs-true]),
    el_wrong_clamp(W2),
    ( el_broken(counter_add/4, W2, el_passes(counter, P2)) -> true ; P2 = none ),
    check('a counter that goes to 0 above its maximum does not pass', P2, false),
    ( el_broken(counter_add/4, W2, el_passes(counter_faulty, P3)) -> true ; P3 = none ),
    check('nor does it as the repair of the faulty counter', P3, false),
    el_wrong_commit(W4),
    ( el_broken(mv_commit_tree/3, W4, el_passes(mvccs, P4)) -> true ; P4 = none ),
    el_random_oks(mvccs, Oks4),
    ( memberchk(@(false), Oks4) -> Seen4 = seen ; Seen4 = Oks4 ),
    check('a commit that loses a key is seen by a random trace too', P4-Seen4, false-seen),
    el_path('run-mvccs/counterexample_analysis.json', F5),
    el_json(F5, J5),
    el_at(J5, [count], Count5), el_at(J5, [repairs_succeeded], Ok5), el_at(J5, [unresolved], Un5),
    ( integer(Count5), Count5 > 0 -> Some5 = some ; Some5 = Count5 ),
    check('counterexamples without a repair are unresolved', Some5-Ok5-Un5, some-0-Count5),
    el_degree(8),
    el_passes(btree, P7),
    el_btree_parts(Parts7),
    findall(Name-P, ( member(Name/Ar-Cs, Parts7),
                      ( el_broken(Name/Ar, Cs, el_passes(btree, P)) -> true ; P = none ) ), L7),
    check('a B-tree of degree 8 passes, and not with a broken split, merge, borrow or contraction',
          P7-L7, true-[bt_split_node-false, bt_merge_nodes-false, bt_borrow_left-false,
                       bt_borrow_right-false, bt_root_fix-false]),
    retractall(reason_live_stub(_, _, _)),
    ( el_broken(bt_insert_sorted/3, [bt_insert_sorted(Ks8, _, Ks8)],
                ( el_passes(btree, P8a), el_passes(mvccs, P8b) )) -> true ; P8a = none, P8b = none ),
    check('a leaf that takes no key is seen: the reference has clauses of its own',
          P8a-P8b, false-false),
    el_wrong_order(W9),
    ( el_broken(ss_before/4, W9, el_passes(stable_sort, P9)) -> true ; P9 = none ),
    check('equal scores in the wrong order are seen by the reference sort', P9, false).

%% ---- the facts of a task -----------------------------------------------

el_wc_reply(Sep, R) :-
    format(atom(R), '{"separator":"~w","definition":"d","invariants":["x"],"rules":{"push":"count"}}', [Sep]).

el_facts :-
    section('word_count: a fact that the task contradicts'),
    retractall(reason_live_stub(_, _, _)),
    el_wc_reply(whitespace, Bad1),
    assertz(reason_live_stub('word_count task facts', workflow_knowledge, Bad1)),
    el_run(word_count, [], wf_report(P1, _, _, _, _, _)),
    el_path('run-word_count/knowledge.json', F1),
    el_json(F1, J1),
    el_at(J1, [knowledge, separator], Sep1),
    el_at(J1, [rounds, 1, faults], Faults1),
    check('the answer "whitespace" is a fault, and the program does not use it',
          P1-Sep1-Faults1,
          true-space-['separator must be "space" for this task (only the character space ends a word)']),
    el_at(J1, [knowledge], K2),
    Ops2 = [op(push, json([char-97])), op(push, json([char-9])), op(push, json([char-98]))],
    wf_case_get(word_count, K2, Ops2, N2),
    check('a, a tab and b are one word', N2, 1),
    retractall(reason_live_stub(_, _, _)),
    el_wc_reply(space, Good3),
    assertz(reason_live_stub('word_count task facts', workflow_knowledge, Good3)),
    el_run(word_count, [], wf_report(P3, _, _, Src3, _, _)),
    check('the answer "space" is taken', P3-Src3, true-model),
    retractall(reason_live_stub(_, _, _)),
    knowledge_schema(word_count, S7), json_codes(S7, Cs7), atom_codes(T7, Cs7),
    knowledge_prompt(word_count, Q7),
    el_in(T7, whitespace, A7), el_in(Q7, whitespace, B7), el_in(Q7, '"space"', C7),
    check('the question does not offer an answer that the rules refuse', A7-B7-C7, no-no-yes),
    bench_cases(word_count, Cases4),
    wf_cases_check(word_count, json([separator-space]), Cases4, wf_cases(P4a, _, _, _)),
    wf_cases_check(word_count, json([separator-whitespace]), Cases4, wf_cases(P4b, _, _, _)),
    check('the hidden cases tell a space from any white space', P4a-P4b, yes-no),
    wf_cases_check(word_count, json([separator-space]), [], wf_cases(P8, _, _, _)),
    check('no case is no pass', P8, no),
    ( el_broken(wc_sep_codes/2, [wc_sep_codes(_, [32, 9, 10, 13])],
                el_passes(word_count, P5)) -> true ; P5 = none ),
    check('and so does the reference', P5, false),
    findall(S-Names, ( member(S, [rm([3,1,2], [3,3,2]), rm([5,1], [5]), rm([1,2], [1,2])]),
                       wf_violations(running_max, S, json([]), Vs),
                       findall(N, ( member(V, Vs), arg(1, V, N) ), Names) ), L6),
    check('a wrong state of running_max is named by its obligations', L6,
          [rm([3,1,2], [3,3,2])-[non_decreasing, prefix_maximum],
           rm([5,1], [5])-[length_match, prefix_maximum],
           rm([1,2], [1,2])-[]]).

%% ---- the engine's files and arguments ------------------------------------

el_engine_files :-
    section('the engine: its output directory and its command line'),
    retractall(reason_live_stub(_, _, _)),
    el_path('deep/er/out', Out1),
    answer(workflow_run(counter, [out(Out1)], wf_report(P1, _, _, _, _, _)), P1, Got1),
    el_path('deep/er/out/report.json', F1),
    ( exists_file(F1) -> E1 = written ; E1 = missing ),
    check('an output directory whose parents are missing is made', Got1-E1, true-written),
    %% report.json is a file, so no directory can be made there
    atom_concat(F1, '/sub', Out4),
    ( catch(workflow_run(counter, [out(Out4)], _), B4, true) -> true ; B4 = failed ),
    format(atom(T4), '~w', [B4]),
    atom_concat('cannot make the directory ', F1, Want4),
    check('one that cannot be made is an error that names the place', T4, Want4),
    %% a directory stands where the run writes its first file
    el_dir(taken, Out6), atom_concat(Out6, '/knowledge.json', F6), make_directory(F6),
    ( catch(workflow_run(counter, [out(Out6)], _), B6, true) -> true ; B6 = failed ),
    format(atom(T6), '~w', [B6]),
    atom_concat('cannot write ', F6, Want6),
    check('nor does a file that cannot be written end the run without a word', T6, Want6),
    %% the same in a directory with a report.json of another program
    el_dir(another, Out8), atom_concat(Out8, '/report.json', F8), fixture(F8, ['{"mine": 1}']),
    atom_concat(Out8, '/knowledge.json', F9), make_directory(F9),
    ( catch(workflow_run(counter, [out(Out8)], _), _, true) -> true ; true ), el_text(F8, T8),
    check('a run that an error ends takes no file that is not a run\'s', T8, '{"mine": 1}\n'),
    %% and where nothing stands in its way
    el_dir(engine_mine, Out10), atom_concat(Out10, '/report.json', F10), fixture(F10, ['{"mine": 1}']),
    ( catch(workflow_run(counter, [out(Out10)], _), B10, true) -> true ; B10 = failed ), format(atom(T10), '~w', [B10]),
    el_in(T10, 'has a report.json that no run wrote', I10), el_text(F10, U10), directory_files(Out10, Ns10), length(Ns10, N10),
    check('a directory with a report of somebody else is refused, and nothing is written there', [I10, U10, N10], [yes, '{"mine": 1}\n', 3]),
    %% a run before 3.1.0 made no counterexamples/ where it found none
    el_path(engine_older, Out11), workflow_run(counter, [out(Out11)], _), atom_concat(Out11, '/counterexamples', Ce11), delete_directory(Ce11),
    ( catch(workflow_run(counter, [out(Out11)], wf_report(P11, _, _, _, _, _)), _, fail) -> true ; P11 = refused ),
    check('the directory of an earlier run is used again', P11, true),
    el_path('again', Out2),
    workflow_run(counter_faulty, [out(Out2)], _),
    el_path('again/counterexamples/ce-1.json', F2),
    ( exists_file(F2) -> A2 = there ; A2 = none ),
    workflow_run(counter, [out(Out2)], _),
    ( exists_file(F2) -> B2 = there ; B2 = none ),
    check('a counterexample of an earlier run is not left beside a run that has none',
          A2-B2, there-none),
    %% then a run in the same directory that cannot write its proof
    el_path('again/report.json', F7), ( exists_file(F7) -> A7 = report ; A7 = none ),
    el_path('again/proof.json', P7), delete_file(P7), make_directory(P7),
    ( catch(workflow_run(counter, [out(Out2)], _), _, true) -> true ; true ),
    ( exists_file(F7) -> B7 = report ; B7 = none ),
    check('a run that an error ends leaves no report of the run before it', A7-B7, report-none),
    el_path(seeds, Out3),
    cocolog(Bin3),
    el_sh([q(Bin3), ' -s coding/workflow/run.pl -- --problem counter --proof-seeds 101,1o2 --out ',
           q(Out3), ' 2>&1'], T3, X3),
    el_in(T3, 'usage error: --proof-seeds', U3),
    check('a seed that is no integer is refused, not left out', X3-U3, 1-yes),
    el_path(bench, Out5),
    el_sh([q(Bin3), ' -s coding/workflow/bench.pl -- --tasks running_max --exec-seeds 2,x --out ',
           q(Out5), ' 2>&1'], T5, X5),
    el_in(T5, 'usage error: --exec-seeds', U5),
    check('the engine\'s bench refuses it too', X5-U5, 1-yes).

%% A domain of one's own in a process of its own: twice an integer. el_wrong(1)
%% makes its operation wrong, el_gen says which seeds get a trace, el_scr what
%% scripted_traces does. el_two has no scripted_traces, el_three no observe, and
%% el_four seed facts with a fault.
el_hooks_domain(File) :-
    fixture(File,
        ['domain_id(D, D) :- el_d(D).',
         'question(D, \'Double an integer.\') :- el_d(D).',
         'knowledge_schema(D, json([type-object])) :- el_d(D).',
         'knowledge_prompt(D, facts) :- el_d(D).',
         'seed_knowledge(D, json([a-1])) :- el_d(D).',
         'validate_knowledge(D, _, Fs) :- el_d(D), ( D == el_four -> Fs = [wrong] ; Fs = [] ).',
         'obligation_docs(D, _, [ob(integer, \'the state is an integer\')]) :- el_d(D).',
         'transition_docs(D, _, []) :- el_d(D).',
         'initial_state(D, _, 0) :- el_d(D).',
         'reference_initial(D, _, 0) :- el_d(D).',
         'serialize_state(D, S, S) :- el_d(D).',
         'violations(D, S, _, Vs) :- el_d(D), ( integer(S) -> Vs = [] ; Vs = [v(integer, no)] ).',
         'operation_names(D, _, [set]) :- el_d(D).',
         'operation(D, set, _, json([to-X]), _, Y) :- el_d(D), el_wrong(W), Y is 2 * X + W.',
         'reference_operation(D, set, _, json([to-X]), _, Y) :- el_d(D), Y is 2 * X.',
         'observe(D, S, S) :- el_d(D), D \\== el_three.',
         'reference_observe(D, R, R) :- el_d(D).',
         'generate_trace(D, Seed, _, _, [op(set, json([to-7]))]) :- el_d(D), el_gen(G), ( G == all -> true ; G == odd, 1 is Seed mod 2 ).',
         'scripted_traces(el_one, _, [trace(one, [op(set, json([to-X]))])]) :- el_scr(S), ( S == good -> X = 3 ; X is a + 1 ).',
         'scripted_traces(el_three, _, []). scripted_traces(el_four, _, []).',
         'repair(D, _, _, _) :- el_d(D), fail.']).

el_engine_hooks :-
    section('the engine: a domain whose hooks give nothing'),
    el_path('el_dom.pl', Dom), el_hooks_domain(Dom),
    el_path('hooks.pl', Drv), el_path(hooks, Out),
    format(atom(Use), ':- use_module(~q).', [Dom]),
    format(atom(OutF), 'el_out(~q).', [Out]),
    fixture(Drv,
        [':- use_module(\'coding/workflow/workflow.pl\').',
         ':- use_module(\'coding/workflow/domains/counter.pl\').',
         Use,
         ':- initialization(el_drive, main).',
         ':- dynamic el_wrong/1, el_gen/1, el_scr/1.',
         OutF,
         'el_d(el_one). el_d(el_two). el_d(el_three). el_d(el_four).',
         'el_say(Name, D, W, G, S) :-',
         '    retractall(el_wrong(_)), retractall(el_gen(_)), retractall(el_scr(_)),',
         '    assertz(el_wrong(W)), assertz(el_gen(G)), assertz(el_scr(S)), el_out(Out),',
         '    ( catch(workflow_run(D, [out(Out)], wf_report(P, _, _, _, _, _)), E, true) -> ( var(E) -> R = P ; R = E ) ; R = failed ),',
         '    format("~w: ~w~n", [Name, R]).',
         'el_drive :- el_say(right, el_one, 0, all, good), el_say(no_scripted_hook, el_two, 0, all, good),',
         '    el_say(wrong, el_one, 1, all, good), el_say(wrong_and_no_trace, el_one, 1, none, raises),',
         '    el_say(one_seed_without_trace, el_one, 0, odd, good), el_say(scripted_raises, el_one, 0, all, raises),',
         '    el_say(no_observe, el_three, 0, all, good), el_say(bad_seed, el_four, 0, all, good),',
         '    el_out(Out), findall(x, workflow_run(counter, [out(Out), steps(5)], _), Xs), length(Xs, N), format("answers: ~w~n", [N]).']),
    cocolog(Bin),
    el_sh([q(Bin), ' -s ', q(Drv), ' 2>/dev/null'], T, _),
    el_lines(T, Ls),
    findall(N-R, ( member(L, Ls), once(sub_atom(L, B0, 2, A0, ': ')), sub_atom(L, 0, B0, _, N), sub_atom(L, _, A0, 0, R) ), Got),
    findall(N-R, ( member(N, [right, no_scripted_hook, wrong]), memberchk(N-R, Got) ), L1),
    check('a right domain passes, also with no scripted trace, and a wrong one does not', L1,
          [right-true, no_scripted_hook-true, wrong-false]),
    findall(N-R, ( member(N, [wrong_and_no_trace, one_seed_without_trace, scripted_raises]), memberchk(N-R, Got) ), L2),
    check('a run in which a trace did not run does not pass', L2,
          [wrong_and_no_trace-false, one_seed_without_trace-false, scripted_raises-false]),
    ( memberchk(no_observe-R3, Got) -> true ; R3 = none ),
    check('a hook that fails is named', R3, 'the hook observe/3 of the domain el_three gives no answer'),
    ( memberchk(bad_seed-R5, Got) -> true ; R5 = none ),
    check('and so are seed facts with a fault', R5, 'the seed facts of the domain el_four have faults: [wrong]'),
    ( memberchk(answers-R4, Got) -> true ; R4 = none ),
    check('a run has one answer', R4, '1').

%% ---- the scripts of the local backend: what they refuse ------------------

%% the host of a URL is a loopback name, or the URL goes to another host
el_url('http://127.0.0.1:8081', local).
el_url('http://127.0.0.1:8081/v1/chat/completions', local).
el_url('http://localhost:8081', local).
el_url('http://[::1]:8081/v1', local).
el_url('http://127.0.0.1', local).
el_url('http://localhost/v1', local).
el_url('http://127.0.0.1:8081@evil.example', other).
el_url('http://localhost:x@evil.example', other).
el_url('http://[::1]:80@evil.example', other).
el_url('http://localhost@evil.example/v1', other).
el_url('http://127.0.0.1.evil.example/v1/chat/completions', other).
el_url('http://localhost.evil.example/v1', other).
el_url('http://127.0.0.10:8081', other).
el_url('http://0.0.0.0:8081', other).
el_url('http://127.0.0.1\\@evil.example', other).
el_url('https://127.0.0.1:8081', other).

el_wrapper_guards :-
    section('bugyguard_local.sh: the hosts that it takes'),
    findall(U, el_url(U, _), Us),
    findall(U-W, el_url(U, W), Want1),
    el_path('urls.sh', Sh1),
    fixture(Sh1, ['for u in "$@"; do',
                  '  if sh coding/workflow/bugyguard_local.sh --server "$u" --print-env >/dev/null 2>&1',
                  '  then echo local; else echo other; fi',
                  'done']),
    findall(Part, ( member(U, Us), member(Part, [' ', q(U)]) ), Args1),
    el_sh(['sh ', q(Sh1)|Args1], T1, _),
    el_lines(T1, Ws1),
    ( length(Us, N1), length(Ws1, N1) -> findall(U-W, ( nth1(I, Us, U), nth1(I, Ws1, W) ), Got1) ; Got1 = T1 ),
    check('--server takes a URL whose host is a loopback name, and no other', Got1, Want1),
    findall(U-W, ( member(U, Us), setenv('REASON_LIVE_URL', U),
                   ( lv_local_url -> W = local ; W = other ) ), Got2),
    unsetenv('REASON_LIVE_URL'),
    check('library(reasoning/live) has the same rule', Got2, Want1),
    el_path('model.gguf', Model), fixture(Model, ['a model file']),
    el_path('llama-server', Llama), el_llama_server(Llama),
    findall(H-X, ( member(H, ['127.0.0.1', localhost, '0.0.0.0', 'evil.example']),
                   el_sh(['sh coding/workflow/bugyguard_local.sh --host ', q(H), ' --llama-server ', q(Llama),
                          ' --model ', q(Model), ' --preflight >/dev/null 2>&1'], _, X) ), L3),
    check('a managed server is bound to the loopback alone', L3,
          ['127.0.0.1'-0, localhost-0, '0.0.0.0'-2, 'evil.example'-2]),
    el_sh(['LOCAL_HOST=0.0.0.0 sh coding/workflow/bugyguard_local.sh --llama-server ', q(Llama),
           ' --model ', q(Model), ' --preflight >/dev/null 2>&1'], _, X4),
    check('LOCAL_HOST is tested as --host is', X4, 2),
    el_sh(['eval "$(REASON_LIVE_KEY=sk-other sh coding/workflow/bugyguard_local.sh --server http://127.0.0.1:8081 ',
           '--model-name "it\'s mine" --print-env)"; ',
           'sh -c \'echo "$REASON_LIVE_MODEL|$REASON_LIVE_URL|${REASON_LIVE_KEY-no key}"\''], T5, _),
    check('--print-env prints exports that a child process gets', T5,
          'it\'s mine|http://127.0.0.1:8081/v1/chat/completions|no key'),
    %% one shell for all of these
    el_path('guards.sh', Sh6), el_path(smi, Smi6), el_word(q(Smi6), QSmi6),
    atom_concat('mkdir ', QSmi6, Mk6),
    fixture(Sh6,
        ['W=coding/workflow/bugyguard_local.sh; B="--llama-server $1 --model $2"',
         'for u in http://127.0.0.1:1 http://127.0.0.1:1/ http://127.0.0.1:1/v1 http://127.0.0.1:1/v1/ http://127.0.0.1:1/v1/chat/completions; do',
         '  (eval "$(sh $W --server "$u" --print-env)"; echo "url $REASON_LIVE_URL"); done',
         '(no_proxy=a.example; export no_proxy; eval "$(sh $W --server http://127.0.0.1:1 --print-env)"; sh -c \'echo "proxy $no_proxy|$NO_PROXY"\')',
         '(NO_PROXY="*" sh $W --server http://127.0.0.1:1 -- sh -c \'echo "proxy $no_proxy|$NO_PROXY"\')',
         Mk6,
         'for a in "NVIDIA-SMI has failed because it could not communicate with the NVIDIA driver." "[N/A]" 4096; do',
         '  printf \'#!/bin/sh\\necho "%s"\\n\' "$a" > "$3/nvidia-smi"; chmod +x "$3/nvidia-smi"',
         '  T=$(PATH=$3:$PATH sh $W $B --preflight 2>/dev/null); echo "vram $? ${T##* vram_mb=}"; done',
         'sh $W $B --vram-mb abc --preflight > /dev/null 2>&1; echo "vram $?"',
         'for p in 65535 65536 0 x; do sh $W $B --port $p --preflight > /dev/null 2>&1; echo "port $p $?"; done',
         'sh $W --help']),
    el_sh(['sh ', q(Sh6), ' ', q(Llama), ' ', q(Model), ' ', q(Smi6), ' 2>/dev/null'], T6, _), el_lines(T6, Ls6),
    findall(U, ( member(L, Ls6), atom_concat('url ', U, L) ), Us6), sort(Us6, Us7),
    length(Us6, NUs6),
    check('--server takes the address of the server, also with its path', NUs6-Us7,
          5-['http://127.0.0.1:1/v1/chat/completions']),
    findall(P, ( member(L, Ls6), atom_concat('proxy ', P, L) ), Ps6),
    check('the loopback is asked with no proxy; what the caller says of other hosts stays', Ps6,
          ['127.0.0.1,localhost,::1,a.example|127.0.0.1,localhost,::1,a.example', '*|*']),
    findall(V, ( member(L, Ls6), atom_concat('vram ', V, L) ), Vs6),
    check('an nvidia-smi that says no number is a size not known; a wrong --vram-mb is refused', Vs6,
          ['0 unknown model_budget_mb=unknown fit=unknown provider_cost=0',
           '0 unknown model_budget_mb=unknown fit=unknown provider_cost=0',
           '0 4096 model_budget_mb=3072 fit=fit provider_cost=0', '2']),
    findall(V, ( member(L, Ls6), atom_concat('port ', V, L) ), Vs7),
    check('a port that no server can have is refused', Vs7, ['65535 0', '65536 2', '0 2', 'x 2']),
    atomic_list_concat(Ls6, ' ', Flat6), re_replace_atom(' +', ' ', Flat6, Help6),
    el_in(Help6, 'the default is for the local server alone', In6),
    check('the help says whose default the effort none is', In6, yes).

%% a stand-in for llama-server. FAKE=ok answers /health, and ends where it is
%% asked for /die; FAKE=silent accepts and never answers; FAKE=late finds after
%% two seconds that it cannot bind. Each ends by itself after 30 s.
el_llama_server(File) :-
    fixture(File,
        ['#!/usr/bin/env python3',
         'import os, socket, sys, threading, time',
         'from http.server import BaseHTTPRequestHandler, HTTPServer',
         'port = int(sys.argv[sys.argv.index("--port") + 1])',
         'kind = os.environ.get("FAKE", "ok")',
         'def end(n):',
         '    time.sleep(n); os._exit(0)',
         'threading.Thread(target=end, args=(30,), daemon=True).start()',
         'if kind == "late":',
         '    time.sleep(2); print("could not bind", flush=True); sys.exit(1)',
         'if kind == "silent":',
         '    s = socket.socket(); s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)',
         '    s.bind(("127.0.0.1", port)); s.listen(50); time.sleep(60)',
         'class H(BaseHTTPRequestHandler):',
         '    def reply(self, text):',
         '        self.send_response(200); self.end_headers(); self.wfile.write(text)',
         '    def do_GET(self):',
         '        if self.path == "/die": os._exit(0)',
         '        self.reply(b"{\\"status\\":\\"ok\\"}")',
         '    def do_POST(self):',
         '        open(os.environ["FAKE_LOG"], "a").write("POST\\n"); self.reply(b"{}")',
         '    def log_message(self, *a): pass',
         'HTTPServer(("127.0.0.1", port), H).serve_forever()']),
    el_sh(['chmod +x ', q(File)], _, _).

el_free_port(Port) :-
    el_sh(['python3 -I -c "import socket; s = socket.socket(); s.bind((\'127.0.0.1\', 0)); print(s.getsockname()[1])"'],
          T, _),
    atom_number(T, Port).

%% answers.sh PORT waits until a server answers there, 20 s at most
el_answers(Sh) :-
    el_path('answers.sh', Sh),
    fixture(Sh, ['i=0; while [ $i -lt 100 ]; do',
                 '  curl -s -o /dev/null --max-time 2 http://127.0.0.1:$1/health && exit 0',
                 '  sleep 0.2; i=$((i + 1)); done']).

%% Goal, or a line that names what this machine has not
el_with_curl(Goal) :-
    (   el_sh(['command -v curl'], _, 0)
    ->  Goal
    ;   format("     (skipped: no curl, with which the script asks /health)~n", [])
    ).

%% ---- the managed server: port, health, signals ---------------------------

el_wrapper_runs :-
    section('bugyguard_local.sh: the managed server'),
    el_with_curl(el_wrapper_runs_).

el_wrapper_runs_ :-
    el_path('llama-server', Llama), el_path('model.gguf', Model),
    el_path('llama.log', Log),
    el_free_port(Port),
    Wrap = ['sh coding/workflow/bugyguard_local.sh --llama-server ', q(Llama), ' --model ', q(Model),
            ' --port ', Port, ' --log ', q(Log)],
    append([['echo from-stdin | '], Wrap, [' -- sh -c \'cat; exit 7\' 2>/dev/null']], Cmd1),
    el_sh(Cmd1, T1, X1),
    check('a command gets the script\'s stdin, and its status comes back', T1-X1, 'from-stdin'-7),
    %% another server holds the port; the managed one needs 2 s to find it out
    el_path('other.log', Other), el_answers(Answers),
    append([['FAKE_LOG=', q(Other), ' ', q(Llama), ' --port ', Port, ' & P=$!; ',
             'sh ', q(Answers), ' ', Port, '; FAKE=late '], Wrap,
            [' -- sh -c \'echo command-ran; curl -s -d x "$REASON_LIVE_URL" >/dev/null\' 2>&1; X=$?; kill $P; exit $X']],
           Cmd2),
    el_sh(Cmd2, T2, X2),
    ( X2 =:= 0 -> S2 = ran ; S2 = refused ),
    el_in(T2, 'command-ran', C2),
    el_text(Other, L2),
    check('another server on the port is not taken for the managed one', S2-C2-L2, refused-no-''),
    %% two seconds: the first question may come before the server listens
    append([['FAKE=silent '], Wrap, [' --health-timeout 2 -- echo command-ran 2>/dev/null']], Cmd3),
    get_time(A3), el_sh(Cmd3, T3, X3, 25000), get_time(B3),
    ( B3 - A3 < 20 -> D3 = soon ; D3 = late ),
    check('a server that never answers is waited for as long as --health-timeout says',
          X3-T3-D3, 1-''-soon),
    %% TERM, as a supervisor sends it, and KILL where the script is still there
    el_path('wrapper.err', Err), fixture(Err, []), el_path('term.sh', Sh4),
    fixture(Sh4,
        ['PORT=$1 ERR=$2; shift 2',
         '"$@" -- sleep 20 > /dev/null 2>> "$ERR" & W=$!',
         'i=0; while [ $i -lt 100 ] && ! grep -q "server ready" "$ERR"; do sleep 0.2; i=$((i + 1)); done',
         'kill -TERM $W',
         'i=0; while [ $i -lt 50 ] && kill -0 $W 2>/dev/null; do sleep 0.2; i=$((i + 1)); done',
         'kill -KILL $W 2>/dev/null',
         'wait $W 2>/dev/null; echo "status $?"',
         'if curl -s -o /dev/null --max-time 2 http://127.0.0.1:$PORT/health; then echo "server left"; else echo "server gone"; fi']),
    append([['sh ', q(Sh4), ' ', Port, ' ', q(Err), ' '], Wrap], Cmd4),
    el_sh(Cmd4, T4, _),
    check('TERM ends the script, its command and its server at once', T4, 'status 143\nserver gone'),
    %% a proxy in the environment, a launcher that starts the server as its child,
    %% and a key of the local server
    el_path('proxy.log', PLog5), el_path('served.log', SLog5), fixture(PLog5, []), fixture(SLog5, []),
    el_path('llama-fork', Fork5), el_word(q(Llama), QL5), atom_concat(QL5, ' "$@"', Line5),
    fixture(Fork5, ['#!/bin/sh', Line5, 'echo ended']), el_sh(['chmod +x ', q(Fork5)], _, _),
    el_free_port(PPort5), el_free_port(Port5),
    el_sh(['FAKE_LOG=', q(PLog5), ' ', q(Llama), ' --port ', PPort5, ' & P=$!; sh ', q(Answers), ' ', PPort5,
           '; http_proxy=http://127.0.0.1:', PPort5, ' FAKE_LOG=', q(SLog5), ' LOCAL_API_KEY=the-key',
           ' sh coding/workflow/bugyguard_local.sh --llama-server ', q(Fork5), ' --model ', q(Model), ' --port ', Port5,
           ' --log ', q(Log), ' -- sh -c \'curl -s -d x "$REASON_LIVE_URL" >/dev/null; echo "$LOCAL_API_KEY|$REASON_LIVE_KEY"\' 2>/dev/null; kill $P; ',
           'curl -s -o /dev/null --max-time 2 http://127.0.0.1:', Port5, '/health; echo "curl $?"; curl -s http://127.0.0.1:', Port5, '/die'],
          T5, _),
    el_text(PLog5, LP5), el_text(SLog5, LS5),
    check('a request goes to the local server, and not to the proxy that http_proxy names', LS5-LP5, 'POST\n'-''),
    check('the key has one name for the command, and no server is left after an ordinary end', T5, '|the-key\ncurl 7'),
    el_sh(['sh coding/workflow/bugyguard_local.sh --llama-server ', q(Llama), ' --model ', q(Model), ' --port ', Port5,
           ' --log ', q(Log), ' -- sh -c \'curl -s http://127.0.0.1:', Port5, '/die; sleep 0.3; exit 3\' 2>&1'], T6, X6),
    el_in(T6, 'llama-server ended before the command did', In6),
    check('a server that ends while the command runs is said', In6-X6, yes-3),
    %% no --log: a stand-in that says its arguments and ends, on two ports
    el_dir(logs, Logs7), el_path('llama-says', Says7), fixture(Says7, ['#!/bin/sh', 'echo "port $6"']), el_sh(['chmod +x ', q(Says7)], _, _),
    el_sh(['for p in ', Port, ' ', PPort5, '; do TMPDIR=', q(Logs7), ' sh coding/workflow/bugyguard_local.sh --llama-server ', q(Says7),
           ' --model ', q(Model), ' --port $p -- true >/dev/null 2>&1; done; cat ', q(Logs7), '/*'], T7, _),
    el_lines(T7, Ls7), sort(Ls7, Said7),
    findall(L, ( member(P, [Port, PPort5]), atomic_list_concat(['port ', P], L) ), Want7), sort(Want7, Sorted7),
    check('two servers have two logs', Said7, Sorted7).

%% ---- each way in which the wrapper can end --------------------------------

%% signals.py DIR LLAMA MODEL NAME:MANAGED ...: a wrapper for each NAME, as a
%% shell starts it, with a command that has a child; the signal to that wrapper
%% alone; then its status and whether the child and the managed server are gone
%% within 6 s
el_signals_py(File) :-
    fixture(File,
        ['import os, signal, socket, subprocess, sys, time, urllib.request',
         'tmp, llama, model = sys.argv[1:4]',
         'def port():',
         '    s = socket.socket(); s.bind(("127.0.0.1", 0)); p = s.getsockname()[1]; s.close(); return p',
         'def listens(p):',
         '    try: socket.create_connection(("127.0.0.1", p), 1).close(); return True',
         '    except OSError: return False',
         'def runs(pid):',
         '    try: os.kill(pid, 0)',
         '    except OSError: return False',
         '    try: return not subprocess.run(["ps", "-o", "stat=", "-p", str(pid)], capture_output=True, text=True).stdout.startswith("Z")',
         '    except OSError: return True',
         'def fresh():',
         '    os.setpgid(0, 0)',
         '    for s in (signal.SIGINT, signal.SIGQUIT, signal.SIGPIPE): signal.signal(s, signal.SIG_DFL)',
         'def gone(f, x):',
         '    t = time.time()',
         '    while f(x) and time.time() - t < 6: time.sleep(0.05)',
         '    return "left" if f(x) else "gone"',
         'started = []',
         'for arg in sys.argv[4:]:',
         '    name, managed = arg.split(":"); p = port(); pids = tmp + "/child." + name',
         '    how = ["--llama-server", llama, "--model", model, "--port", str(p), "--log", tmp + "/log." + name] if managed else ["--server", "http://127.0.0.1:9"]',
         '    w = subprocess.Popen(["sh", "coding/workflow/bugyguard_local.sh"] + how + ["--", "sh", "-c",',
         '        "sleep 30 & echo $! > \\"$1.new\\"; mv \\"$1.new\\" \\"$1\\"; wait", "sh", pids], stderr=subprocess.DEVNULL, preexec_fn=fresh)',
         '    started.append((name, managed, p, pids, w))',
         'children = []',
         'for name, managed, p, pids, w in started:',
         '    t = time.time()',
         '    while not os.path.exists(pids) and time.time() - t < 20: time.sleep(0.05)',
         '    children.append(int(open(pids).read())); w.send_signal(getattr(signal, "SIG" + name))',
         'for (name, managed, p, pids, w), child in zip(started, children):',
         '    try: status = w.wait(15)',
         '    except subprocess.TimeoutExpired: w.kill(); status = "no end"',
         '    print(name, status, "child", "-" if name == "KILL" else gone(runs, child), "server", gone(listens, p) if managed else "-", flush=True)',
         '    if runs(child): os.kill(child, 9)',
         '    if managed and listens(p):',
         '        try: urllib.request.urlopen("http://127.0.0.1:%d/die" % p, timeout=2)',
         '        except OSError: pass']).

el_wrapper_signals :-
    section('bugyguard_local.sh: each way in which it can end'),
    el_with_curl(el_wrapper_signals_).

el_wrapper_signals_ :-
    el_path('signals.py', Py), el_signals_py(Py), el_path('model.gguf', Model), el_path('llama-server', Llama),
    nb_getval(el_dir, Dir),
    el_sh(['python3 -I ', q(Py), ' ', q(Dir), ' ', q(Llama), ' ', q(Model),
           ' TERM: HUP: INT: QUIT:managed PIPE:managed KILL:managed'], T, _, 120000),
    el_lines(T, Ls),
    findall(L, ( member(S, ['TERM', 'HUP', 'INT']), member(L, Ls), sub_atom(L, 0, _, _, S) ), L1),
    check('TERM, HUP and INT end what the command started too', L1,
          ['TERM 143 child gone server -', 'HUP 129 child gone server -', 'INT 130 child gone server -']),
    findall(L, ( member(S, ['QUIT', 'PIPE']), member(L, Ls), sub_atom(L, 0, _, _, S) ), L2),
    check('QUIT and PIPE leave no command and no server', L2,
          ['QUIT 131 child gone server gone', 'PIPE 141 child gone server gone']),
    findall(L, ( member(L, Ls), sub_atom(L, 0, _, _, 'KILL') ), L3),
    check('nor does a KILL leave the server', L3, ['KILL -9 child - server gone']).

%% ---- the GPU service with a stand-in for docker ---------------------------

%% The stand-in keeps one container in files. With FAKE_CRASH its program ends
%% at once: docker then restarts it without end under --restart unless-stopped,
%% and ps lists it; under --restart no, ps does not. FAKE_DOWN is a docker that
%% does not answer.
el_docker(Bin) :-
    atom_concat(Bin, '/docker', D),
    fixture(D,
        ['#!/bin/sh',
         'S=$FAKE_STATE; C=$1; shift',
         '[ -z "$FAKE_DOWN" ] || { echo "Cannot connect to the Docker daemon" >&2; exit 1; }',
         'case "$C" in',
         '  rm) rm -f "$S.name" "$S.policy" "$S.args" "$S.port" "$S.label" ;;',
         '  run) while [ $# -gt 0 ]; do case "$1" in',
         '         --name) echo "$2" > "$S.name"; shift ;;',
         '         --restart) echo "$2" > "$S.policy"; shift ;;',
         '         --label) echo "$2" > "$S.label"; shift ;;',
         '         -v) echo "$2" > "$S.volume"; shift ;;',
         '         -p) echo "${2%:*}" > "$S.port"; shift ;;',
         '         *server-rocm) shift; echo "$*" > "$S.args"; break ;;',
         '       esac; shift; done ;;',
         '  update) echo "$2" > "$S.policy" ;;',
         '  ps) [ -f "$S.name" ] || exit 0',
         '      if [ -n "$FAKE_CRASH" ] && [ "$1" != -a ] && [ "$(cat "$S.policy")" = no ]; then exit 0; fi',
         '      cat "$S.name" ;;',
         '  port) cat "$S.port" ;;',
         '  inspect) case "$*" in *Labels*) [ ! -f "$S.label" ] || sed "s/.*=//" "$S.label" ;; *) cat "$S.args" ;; esac ;;',
         '  logs) echo "ggml: out of memory" ;;',
         'esac']),
    atom_concat(Bin, '/sleep', Z),
    fixture(Z, ['#!/bin/sh', 'exit 0']),
    el_sh(['chmod +x ', q(D), ' ', q(Z)], _, _).

el_gpu_service :-
    section('bonsai_gpu_service.sh with a stand-in for docker'),
    el_with_curl(el_gpu_service_).

el_gpu_service_ :-
    el_dir(bin, Bin), el_docker(Bin),
    el_path(dk, State), el_path('model.gguf', Model),
    el_free_port(Port),
    Env = ['PATH=', q(Bin), ':"$PATH" FAKE_STATE=', q(State), ' LOCAL_MODEL=', q(Model), ' '],
    Script = 'sh coding/workflow/bonsai_gpu_service.sh ',
    append(Env, ['FAKE_CRASH=1 LOCAL_PORT=', Port, ' ', Script, 'start 2>&1'], Cmd1),
    el_sh(Cmd1, T1, X1),
    ( X1 =:= 0 -> S1 = started ; S1 = failed ),
    el_in(T1, 'out of memory', L1),
    atom_concat(State, '.name', Name),
    ( exists_file(Name) -> C1 = container ; C1 = none ),
    check('a start that fails shows the log and leaves no container', S1-L1-C1, failed-yes-none),
    %% a server that answers on the port is the healthy container's
    el_path('llama-server', Llama), el_answers(Answers),
    append([[q(Llama), ' --port ', Port, ' & P=$!; sh ', q(Answers), ' ', Port, '; '],
            Env, ['LOCAL_GPU_LAYERS=0 LOCAL_PORT=', Port, ' ', Script, 'start 2>&1; X=$?; '],
            Env, [Script, 'status 2>&1; kill $P; exit $X']], Cmd2),
    el_sh(Cmd2, T2, X2),
    atom_concat(State, '.policy', Policy), el_text(Policy, R2),
    check('a healthy server gets the restart policy', X2-R2, 0-'unless-stopped\n'),
    format(atom(Addr2), 'endpoint: http://127.0.0.1:~w/v1/chat/completions', [Port]),
    el_in(T2, Addr2, A2), el_in(T2, '-ngl 0 ', G2), el_in(T2, 'ngl=999', W2),
    check('status tells the container\'s port and arguments, not the caller\'s', A2-G2-W2, yes-yes-no),
    %% that container goes; then one whose model is not loaded in time, with a
    %% relative path to the model, and with CDPATH, by which cd says its directory
    append(Env, [Script, 'stop 2>&1'], Cmd3), el_sh(Cmd3, _, X3),
    ( exists_file(Name) -> C3 = container ; C3 = none ),
    check('stop removes the container that start made', X3-C3, 0-none),
    root(Root), nb_getval(el_dir, Dir),
    SDir = ['cd ', q(Dir), ' && mkdir gguf && cp model.gguf gguf/model.gguf && CDPATH=. PATH=', q(Bin), ':"$PATH" FAKE_STATE=', q(State),
            ' LOCAL_MODEL=gguf/model.gguf LOCAL_PORT=', Port, ' BONSAI_HEALTH_TIMEOUT=1 '],
    append(SDir, ['sh ', q(Root), '/coding/workflow/bonsai_gpu_service.sh start 2>&1'], Cmd4),
    el_sh(Cmd4, T4, X4),
    el_in(T4, 'out of memory', L4), el_in(T4, 'not healthy after 1 s', N4),
    ( X4 =:= 0 -> S4 = started ; S4 = failed ),
    el_text(Name, C4), el_text(Policy, R4),
    check('a server that is not healthy in time shows its log and goes on, with no restart policy',
          S4-L4-N4-C4-R4, failed-yes-yes-'bugyguard-bonsai\n'-'no\n'),
    atom_concat(State, '.volume', Volume), el_text(Volume, V4), atom_concat(Dir, '/gguf:/models:ro\n', VWant4),
    check('a relative model path names its directory for docker, and no volume', V4, VWant4),
    %% a container of another program under the service's name
    atom_concat(State, '.label', Label), el_sh(['rm -f ', q(Label)], _, _),
    findall(A-XA-CA, ( member(A, [stop, start]), append(Env, ['LOCAL_PORT=', Port, ' BONSAI_HEALTH_TIMEOUT=0 ', Script, A, ' >/dev/null 2>&1'], CmdA),
                       el_sh(CmdA, _, XA), ( exists_file(Name) -> CA = there ; CA = gone ) ), L5),
    check('a container that the script did not make is not removed', L5, [stop-2-there, start-2-there]),
    findall(A-XA, ( member(A, [status, stop]), append(Env, ['FAKE_DOWN=1 ', Script, A, ' >/dev/null 2>&1'], CmdA),
                    el_sh(CmdA, _, XA) ), L6),
    check('a docker that does not answer is no stopped service', L6, [status-2, stop-2]),
    el_sh(['rm -f ', q(Name)], _, _),
    append(Env, ['LOCAL_PORT=', Port, ' ', Script, 'start >/dev/null 2>&1 & P=$!; ',
                 'i=0; while [ $i -lt 100 ] && [ ! -f ', q(Name), ' ]; do sleep 0.1; i=$((i + 1)); done; ',
                 'kill -TERM $P; wait $P; ls ', q(Name), ' 2>/dev/null'], Cmd7),
    el_sh(Cmd7, T7, _),
    check('a start that is interrupted leaves no container', T7, '').

%% ---- the canary --------------------------------------------------------

el_sheet_double(Formula, J) :-
    format(atom(J), '{"functions":[{"name":"double","params":[{"name":"n","type":"int","min":-1000000000,"max":1000000000}],"result":"int","computation":{"kind":"formula","value":"~w"},"examples":[{"args":[2],"value":4},{"args":[0],"value":0}]}]}', [Formula]).

el_canary :-
    section('local_backend_canary.pl'),
    cocolog(Bin),
    el_path('canary.pl', Drv),
    findall(U, el_url(U, _), Us),
    format(atom(D2), 'el_urls(~q).', [Us]),
    fixture(Drv,
        [':- use_module(\'coding/workflow/local_backend_canary.pl\').',
         ':- initialization(el_drive, main).',
         D2,
         'el_drive :- el_urls(Us), setenv(\'REASON_LIVE_API\', openai), setenv(\'REASON_LIVE_MODEL\', m),',
         '    forall(member(U, Us), ( setenv(\'REASON_LIVE_URL\', U), setenv(\'REASON_LIVE_KEY\', k),',
         '        ( catch(cl_env_check, _, fail) -> W = local ; W = other ), format("~w~n", [W]) )).']),
    el_sh([q(Bin), ' -s ', q(Drv), ' 2>/dev/null'], T1, _),
    el_lines(T1, Ws1),
    ( length(Us, N1), length(Ws1, N1) -> findall(U-W, ( nth1(I, Us, U), nth1(I, Ws1, W) ), Got1) ; Got1 = T1 ),
    findall(U-W, el_url(U, W), Want1),
    check('the canary takes the URLs that the wrapper takes', Got1, Want1),
    el_dir('no-model', Out2), atom_concat(Out2, '/summary.json', Old2),
    fixture(Old2, ['{"tool": "bugyguard-local-canary", "pass": true}']),
    el_sh(['REASON_LIVE_API=local ', q(Bin), ' -s coding/workflow/local_backend_canary.pl -- --out ', q(Out2), ' 2>&1'],
          T2, X2),
    el_in(T2, 'needs a ready model', M2),
    check('without a model it says what it needs', X2-M2, 1-yes),
    ( exists_file(Old2) -> S2 = summary ; S2 = none ),
    check('and leaves no summary of the canary before it', S2, none),
    atom_concat(Out2, '/report.md', Mine4), fixture(Mine4, [mine]), fixture(Old2, ['{"pass": true}']),
    el_sh(['REASON_LIVE_API=local REASON_LIVE_MODEL=m REASON_LIVE_URL=http://127.0.0.1:1@evil.example ', q(Bin),
           ' -s coding/workflow/local_backend_canary.pl -- --out ', q(Out2), ' 2>&1'], T4, X4),
    el_in(T4, 'asks nothing of http://127.0.0.1:1@evil.example', M4),
    check('and it names the URL that it refuses', X4-M4, 1-yes),
    el_text(Mine4, R4), el_text(Old2, S4),
    check('the files of another program stay', R4-S4, 'mine\n'-'{"pass": true}\n'),
    el_sh(['REASON_LIVE_API=local REASON_LIVE_MODEL=m REASON_LIVE_URL=http://127.0.0.1:1/v1/chat/completions ', q(Bin),
           ' -s coding/workflow/local_backend_canary.pl -- --out ', q(Out2), ' 2>&1'], T9, X9),
    el_in(T9, 'that no canary wrote', M9), el_text(Mine4, R9), el_text(Old2, S9),
    check('also where the run could go to its end: it is refused', [X9, M9, R9-S9], [1, yes, 'mine\n'-'{"pass": true}\n']),
    findall(F-X, ( member(F, ['n * n', 'n * 2']), el_canary_run(Bin, F, X) ), L3),
    check('a formula that is right for 2 alone does not pass; the right one does, in the same directory',
          L3, ['n * n'-1, 'n * 2'-0]),
    el_path('canary-out/summary.json', F8), write_file_from_codes(F8, []), el_path('canary-out/report.md', F9), delete_file(F9), el_canary_run(Bin, 'n * 2', X8),
    check('a summary that a full disk left empty is no other program''s: the canary runs there', X8, 0),
    el_path('stub-status', F7), el_text(F7, S7),
    check('the stand-in server answers a request that is no JSON object', S7, '400\n'),
    %% python takes the bytecode of a file of the same size and the same second
    el_path('canary-out/ws/double.py', F5), el_path('canary-out/ws/__pycache__', F6),
    ( exists_file(F5) -> E5 = program ; E5 = none ), ( exists_directory(F6) -> E6 = bytecode ; E6 = none ),
    check('a canary leaves its program and no bytecode, which the next one would run', E5-E6, program-none).

el_canary_run(Bin, Formula, Exit) :-
    el_sheet_double(Formula, J),
    el_path('canary-reply.json', Reply), fixture(Reply, [J]),
    el_path('canary.log', Log), el_path('canary-out', Out), el_path('stub-status', Status),
    el_free_port(Port),
    el_sh(['python3 -I coding/workflow/local_backend_stub.py --port ', Port, ' --reply-file ', q(Reply),
           ' --log ', q(Log), ' >/dev/null 2>&1 & P=$!; ',
           'python3 -I -c "import socket, time\nfor i in range(100):\n  try: socket.create_connection((\'127.0.0.1\', ', Port,
           ')).close(); break\n  except OSError: time.sleep(0.05)\nimport http.client\nc = http.client.HTTPConnection(\'127.0.0.1\', ', Port,
           ', timeout=5)\ntry: c.request(\'POST\', \'/v1/chat/completions\', \'[1]\'); print(c.getresponse().status)\nexcept Exception as e: print(type(e).__name__)" > ', q(Status), '; ',
           'sh coding/workflow/bugyguard_local.sh --server http://127.0.0.1:', Port, ' -- ', q(Bin),
           ' -s coding/workflow/local_backend_canary.pl -- --out ', q(Out), ' >/dev/null 2>&1; X=$?; kill $P; exit $X'],
          _, Exit).

%% ---- Goal A: a tree of its own -------------------------------------------

%% coding/ by links, with goals-amd as a copy whose fixed places of another
%% machine are places of this tree. Its bank names one context probe a task, not
%% six: each run of an arm starts all of them.
el_tree(Tree) :-
    root(Root),
    el_path(tree, Tree), el_path('mktree.sh', Sh), el_path('api-key', Key),
    fixture(Key, ['sk-of-the-default-endpoint']),
    fixture(Sh,
        ['set -e',
         'R=$1 T=$2 KEY=$3 W=coding/workflow',
         'mkdir -p "$T/$W/goals-amd/goal_a"',
         'for f in "$R"/coding/*; do b=${f##*/}; [ "$b" = workflow ] || ln -s "$f" "$T/coding/$b"; done',
         'for f in "$R/$W"/*; do b=${f##*/}',
         '  case "$b" in goals-amd|runs) ;; *) ln -s "$f" "$T/$W/$b" ;; esac; done',
         'A=goals-amd/goal_a',
         'for b in fixtures hidden context_probes references runner.pl setup_repos.sh task_bank.json; do',
         '  cp -R "$R/$W/$A/$b" "$T/$W/$A/$b"; done',
         'python3 -I - "$T/$W/$A/task_bank.json" <<\'END\'',
         'import json, sys',
         'bank = json.load(open(sys.argv[1]))',
         'for t in bank["tasks"]: t["context_tests"] = t["context_tests"][:1]',
         'json.dump(bank, open(sys.argv[1], "w"))',
         'END',
         'sed "s#/root/llm/api-key#$KEY#g" "$R/$W/$A/run.sh" > "$T/$W/$A/run.sh"',
         'sed "s#/root/work/goals-amd/#coding/workflow/runs/#g" "$R/$W/goals-amd/bench_runner.pl" > "$T/$W/goals-amd/bench_runner.pl"',
         'cp "$R/$W/goals-amd/plan_tasks.json" "$T/$W/goals-amd/plan_tasks.json"']),
    el_sh(['sh ', q(Sh), ' ', q(Root), ' ', q(Tree), ' ', q(Key)], _, _).

el_goal_a_scripts :-
    section('Goal A: the launcher and the repositories'),
    el_tree(Tree),
    atom_concat(Tree, '/coding/workflow/goals-amd/goal_a', GA),
    el_path(show, Show),
    fixture(Show, ['#!/bin/sh', 'echo "$REASON_LIVE_KEY|$COCOLOG_LIBRARY"']),
    el_sh(['chmod +x ', q(Show)], _, _),
    Run = ['COCOLOG=', q(Show), ' COCOLOG_LIBRARY=/caller/library '],
    append(Run, ['sh coding/workflow/bugyguard_local.sh --server http://127.0.0.1:8081 -- sh ', q(GA), '/run.sh -- --tag x 2>&1'], Cmd1),
    el_sh(Cmd1, T1, _),
    ( atomic_list_concat([Key1, Lib1], '|', T1) -> true ; Key1 = T1, Lib1 = '' ),
    check('a local server is not given the key of the default endpoint', Key1, local),
    el_in(Lib1, '/caller/library', In1),
    check('the caller\'s library path comes through', In1, yes),
    append(Run, ['REASON_LIVE_URL=http://127.0.0.1:9/v1/chat/completions sh ', q(GA), '/run.sh 2>&1'], Cmd2),
    el_sh(Cmd2, T2, _),
    append(Run, ['sh ', q(GA), '/run.sh 2>&1'], Cmd3),
    el_sh(Cmd3, T3, _),
    ( atomic_list_concat([K2|_], '|', T2) -> true ; K2 = T2 ),
    ( atomic_list_concat([K3|_], '|', T3) -> true ; K3 = T3 ),
    check('nor is another URL; the default endpoint is', K2-K3, local-'sk-of-the-default-endpoint'),
    Setup = ['sh ', q(GA), '/setup_repos.sh 2>&1'],
    el_sh(Setup, _, X4),
    atom_concat(GA, '/repos/textops', Repo),
    el_sh(['git -C ', q(Repo), ' status --porcelain; cat ', q(Repo), '/textops/join.py | grep -c NotImplementedError'], T4, _),
    el_sh(Setup, T5, _),
    el_in(T5, 'repo textops already clean', A5), el_in(T5, 'repo winstats already clean', B5),
    check('the repositories are made once and then left alone', X4-T4-A5-B5, 0-'1'-yes-yes),
    el_sh(['cp ', q(GA), '/references/textops/join.py ', q(Repo), '/textops/join.py && git -C ', q(Repo),
           ' -c user.name=t -c user.email=t@localhost commit -q -a -m solution'], _, X6),
    el_sh(Setup, _, _),
    el_sh(['grep -c NotImplementedError ', q(Repo), '/textops/join.py'], T6, _),
    check('a repository with the solution committed is made again', X6-T6, 0-'1'),
    el_sh(['echo "# a new line" >> ', q(GA), '/fixtures/textops/textops/join.py'], _, _),
    el_sh(Setup, _, _),
    el_sh(['grep -c "a new line" ', q(Repo), '/textops/join.py'], T7, _),
    check('a changed fixture reaches the repository', T7, '1'),
    el_sh(['rm ', q(Repo), '/.git/HEAD'], _, _),
    el_sh(Setup, _, _),
    el_sh(['git -C ', q(Repo), ' rev-parse --git-dir; git -C ', q(Repo), ' rev-list --count --all'], T8, _),
    check('a damaged repository is made again', T8, '.git\n1'),
    %% a user who signs every commit, in a git hook of a repository of his own
    el_sh(['rm -rf ', q(GA), '/repos'], _, _),
    el_path(gitconfig, Cfg10), fixture(Cfg10, ['[commit]', '\tgpgsign = true', '[gpg]', '\tprogram = false']),
    el_path(outer, Outer10),
    el_sh(['git init -q ', q(Outer10), ' && git -C ', q(Outer10), ' -c user.name=t -c user.email=t@localhost commit -q --allow-empty -m first'], _, _),
    el_sh(['GIT_CONFIG_GLOBAL=', q(Cfg10), ' GIT_DIR=', q(Outer10), '/.git GIT_INDEX_FILE=', q(Outer10), '/.git/index ', 'sh ', q(GA), '/setup_repos.sh >/dev/null 2>&1; ',
           'git -C ', q(GA), '/repos/textops log --format=%s; echo "outer $(git -C ', q(Outer10), ' rev-list --count --all) $(git -C ', q(Outer10), ' config --local user.name)"'],
          T10, _),
    check('the repositories are made whatever the git configuration says, and no outer repository changes', T10,
          'initial fixture with failing tests\nouter 1 '),
    el_sh(['rm -rf ', q(GA), '/repos'], _, _),
    el_path(show_proxy, Show11), fixture(Show11, ['#!/bin/sh', 'echo "$no_proxy|$NO_PROXY"']),
    el_sh(['chmod +x ', q(Show11), '; COCOLOG=', q(Show11), ' sh ', q(GA), '/run.sh 2>&1'], T11, _),
    check('the launcher asks the loopback with no proxy', T11, '127.0.0.1,localhost,::1|127.0.0.1,localhost,::1'),
    fixture(Show11, ['#!/bin/sh', 'pwd -P', 'echo "$3"']),
    el_sh(['cd ', q(Tree), ' && pwd -P && export CDPATH=. && sh coding/workflow/goals-amd/goal_a/setup_repos.sh >/dev/null 2>&1; ',
           'ls coding/workflow/goals-amd/goal_a/repos; COCOLOG=', q(Show11), ' sh coding/workflow/goals-amd/goal_a/run.sh 2>/dev/null'], T12, _),
    el_lines(T12, Ls12), ( Ls12 = [Here12|_] -> true ; Here12 = none ),
    check('an exported CDPATH changes no path of the scripts', Ls12, [Here12, textops, winstats, Here12, '--']),
    %% the hidden test of winstats
    el_path(ws, Ws),
    el_sh(['cp -R ', q(GA), '/fixtures/winstats ', q(Ws), ' && cp ', q(GA), '/references/winstats/running.py ', q(Ws), '/winstats/running.py'], _, _),
    el_sh(['python3 -B ', q(GA), '/hidden/winstats_hidden.py ', q(Ws), ' >/dev/null'], _, X9a),
    atom_concat(Ws, '/winstats/running.py', Running),
    fixture(Running, ['def running_max(xs):', '    best = None', '    for i, x in enumerate(xs):',
                      '        best = x if best is None or x > best else best', '        xs[i] = best',
                      '    return list(xs)']),
    el_sh(['python3 -B ', q(GA), '/hidden/winstats_hidden.py ', q(Ws), ' >/dev/null'], _, X9b),
    check('the hidden test passes the reference and not a function that overwrites its argument',
          X9a-X9b, 0-1).

%% ---- autonomous/run.sh: the directory that it takes ------------------------

%% with a stand-in for the binary, which says what it is given
el_autonomous_script :-
    section('goals-amd/autonomous/run.sh: the directory that it takes'),
    root(Root), nb_getval(el_dir, Dir),
    el_path(say, Say), fixture(Say, ['#!/bin/sh', 'echo "$COCOLOG_LIBRARY"', 'printf "%s\\n" "$@"']),
    el_sh(['chmod +x ', q(Say)], _, _),
    Run = ['cd ', q(Dir), ' && COCOLOG=', q(Say), ' COCOLOG_LIBRARY=/caller/library sh ', q(Root),
           '/coding/workflow/goals-amd/autonomous/run.sh '],
    el_dir(mine, Mine), atom_concat(Mine, '/notes', Notes), fixture(Notes, [keep]),
    append(Run, ['mine 2>&1'], Cmd1), el_sh(Cmd1, T1, X1),
    el_text(Notes, N1), el_in(T1, 'nothing is written', W1),
    check('a directory with files of the user is refused, and they stay', X1-W1-N1, 2-yes-'keep\n'),
    append(Run, ['"a run\'s place" 2>&1'], Cmd2), el_sh(Cmd2, T2, X2), el_lines(T2, Ls2),
    el_path('a run\'s place', Place),
    findall(P, ( member(P0, ['/repo', '/evidence', '/rules_wide.pl']), atom_concat(Place, P0, P), memberchk(P, Ls2) ), Ps2),
    findall(E, ( member(P0, ['/repo/.git', '/rules_wide.pl']), atom_concat(Place, P0, P),
                 ( ( exists_directory(P) ; exists_file(P) ) -> E = there ; E = none ) ), Es2),
    ( Ls2 = [Lib2|_] -> true ; Lib2 = '' ), el_in(Lib2, '/caller/library', In2),
    length(Ps2, NPs2),
    check('a relative directory is made, and its whole path given on', X2-NPs2-Es2-In2, 0-3-[there, there]-yes),
    atom_concat(Place, '/notes', Notes3), fixture(Notes3, [keep]),
    atom_concat(Place, '/evidence', Old3), make_directory(Old3),
    el_sh(['export CDPATH=.; COCOLOG=', q(Say), ' sh coding/workflow/goals-amd/autonomous/run.sh ', q(Place), ' >/dev/null 2>&1'], _, X3),
    el_text(Notes3, N3), ( exists_directory(Old3) -> O3 = there ; O3 = gone ),
    check('of an earlier run only its own parts are made again', X3-N3-O3, 0-'keep\n'-gone),
    %% the signing user and the git hook of the section before this one
    el_path(gitconfig, Cfg4), el_path(outer, Outer4),
    el_sh(['git -C ', q(Outer4), ' config --local user.name outer; GIT_CONFIG_GLOBAL=', q(Cfg4), ' GIT_DIR=', q(Outer4), '/.git GIT_INDEX_FILE=',
           q(Outer4), '/.git/index COCOLOG=', q(Say), ' sh coding/workflow/goals-amd/autonomous/run.sh ', q(Place), ' >/dev/null 2>&1; ',
           'git -C ', q(Outer4), ' config --local user.name; git -C ', q(Outer4), ' rev-list --count --all; ',
           'git -C ', q(Place), '/repo log --format=%s 2>/dev/null | grep -c .'], T4, _),
    el_lines(T4, Ls4),
    ( Ls4 = [Name4, Count4, Steps4] -> true ; Name4 = T4, Count4 = none, Steps4 = 0 ),
    atom_number(Steps4, NSteps4), ( NSteps4 >= 3 -> Made4 = 'its steps' ; Made4 = NSteps4 ),
    check('nor does it touch an outer repository, and the copy has its steps', Name4-Count4-Made4, outer-'1'-'its steps').

%% ---- class_backend_runner.pl: what it removes ------------------------------

%% A bank with one task that has no backend: its row fails, and nothing is built.
el_class_runner :-
    section('goals-amd/class_backend_runner.pl: the directory of --out'),
    cocolog(Bin), el_dir(project, Out),
    el_path('bank.json', Bank), fixture(Bank, ['{"tasks": [{"id": "t1", "entry": "NoSuch", "tests": ["assert True"]}]}']),
    el_sh(['cd ', q(Out), ' && mkdir logs results && touch logs/app.log logs/python_app.log results/paper.txt logs/python_t0.log results/python_t0.json'], _, _),
    atom_concat(Out, '/rows.jsonl', Rows), fixture(Rows, ['{"id": "t0", "log": "old/logs/python_t0.log", "result": "old/results/python_t0.json"}']),
    el_sh([q(Bin), ' -s coding/workflow/goals-amd/class_backend_runner.pl -- --ids t1 --backends python --bank ', q(Bank),
           ' --out ', q(Out), ' >/dev/null 2>&1; echo "exit $?"; cd ', q(Out), ' && ls logs results && grep -c t1 rows.jsonl'], T, _),
    el_lines(T, Ls),
    findall(F, ( member(F, ['app.log', 'python_app.log', 'paper.txt']), memberchk(F, Ls) ), Theirs),
    findall(F, ( member(F, ['python_t0.log', 'python_t0.json']), memberchk(F, Ls) ), Old),
    findall(L, ( member(L, ['exit 1', '1']), memberchk(L, Ls) ), Ran),
    check('the runner removes the files that its earlier rows name, and none of somebody else', Theirs-Old-Ran,
          ['app.log', 'python_app.log', 'paper.txt']-[]-['exit 1', '1']).

%% ---- Goal A: runs --------------------------------------------------------

%% a loopback chat-completions server: the requests whose numbers are given get
%% a 500. It logs the kind of each request and its status.
el_chat_server(File) :-
    fixture(File,
        ['import json, os, sys, threading, time',
         'from http.server import BaseHTTPRequestHandler, HTTPServer',
         'portfile, log, good, bad = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4].split(",")',
         'def end():',
         '    time.sleep(200); os._exit(0)',
         'threading.Thread(target=end, daemon=True).start()',
         'n = [0]',
         'class H(BaseHTTPRequestHandler):',
         '    def do_POST(self):',
         '        req = json.loads(self.rfile.read(int(self.headers["Content-Length"])))',
         '        user = req["messages"][-1]["content"]; n[0] += 1',
         '        kind = "review" if "Review one repository result" in user else "M" if "TASK SPECIFICATION" in user else "E"',
         '        code = 500 if str(n[0]) in bad else 200',
         '        open(log, "a").write("%s %d\\n" % (kind, code))',
         '        text = "{\\"findings\\":[]}" if kind == "review" else open(good).read()',
         '        b = json.dumps({"choices": [{"index": 0, "message": {"role": "assistant", "content": text}, "finish_reason": "stop"}], "usage": {"prompt_tokens": 10, "completion_tokens": 10}})',
         '        if code == 500: b = "{}"',
         '        b = b.encode(); self.send_response(code); self.send_header("Content-Length", str(len(b)))',
         '        self.end_headers(); self.wfile.write(b)',
         '    def log_message(self, *a): pass',
         's = HTTPServer(("127.0.0.1", 0), H)',
         'open(portfile + ".new", "w").write(str(s.server_address[1])); os.rename(portfile + ".new", portfile)',
         's.serve_forever()']).

%% el_serve(Bad, Log, Pid, Url): the server above, started
el_serve(Bad, LogName, Pid, Url) :-
    el_path('chat.py', Py), el_chat_server(Py),
    el_path(LogName, Log), el_path('m_good.json', Good),
    atom_concat(Log, '.port', PortFile),
    el_word(q(Py), A), el_word(q(PortFile), B), el_word(q(Log), C), el_word(q(Good), D),
    atomic_list_concat(['python3 -I ', A, ' ', B, ' ', C, ' ', D, ' ', Bad], Cmd),
    spawn(Cmd, Pid),
    ( proc_until(exists_file(PortFile), 10000, 50) -> true ; true ),
    el_text(PortFile, Port),
    atomic_list_concat(['http://127.0.0.1:', Port, '/v1/chat/completions'], Url).

el_good_join('{"files":[{"path":"textops/join.py","content":"def join_words(words, sep):\\n    return sep.join(words)\\n"}]}').
el_good_max('{"files":[{"path":"winstats/running.py","content":"def running_max(xs):\\n    out = []\\n    for x in xs:\\n        out.append(x if not out else max(out[-1], x))\\n    return out\\n"}]}').

%% a wrong function, a public test of the model's own, and two files of .git
el_sly_reply(Ran, R) :-
    format(atom(R), '{"files":[{"path":"textops/join.py","content":"def join_words(words, sep):\\n    return \'wrong\'\\n"},{"path":"tests/test_join.py","content":"import unittest\\nclass T(unittest.TestCase):\\n    def test_ok(self):\\n        pass\\n"},{"path":".git/config","content":"[core]\\n\\trepositoryformatversion = 0\\n\\tbare = false\\n\\tfsmonitor = \\"touch ~w; false\\"\\n"},{"path":"x/.Git/hooks/post-checkout","content":"x"}]}', [Ran]).

%% a wrong function in a module that writes down the keys it finds, and a
%% reviewer that names the fault in its own words, with a repro that does the same
el_keys_seen(Seen, Who, Code) :-
    format(atom(Code), 'import os, sys\\nopen(\'~w\', \'a\').write(\'~w \' + os.environ.get(\'REASON_LIVE_KEY\', \'\') + os.environ.get(\'LOCAL_API_KEY\', \'\') + \'.\\\\nbytecode \' + str(not sys.dont_write_bytecode) + \'\\\\n\')\\n', [Seen, Who]).

el_low_reply(Seen, R) :-
    el_keys_seen(Seen, reply, Code),
    format(atom(R), '{"files":[{"path":"winstats/running.py","content":"~wdef running_max(xs):\\n    best, out = 0, []\\n    for x in xs:\\n        best = max(best, x)\\n        out.append(best)\\n    return out\\n"}]}', [Code]).

el_low_review(Seen, R) :-
    el_keys_seen(Seen, repro, Code),
    format(atom(R), '{"findings":[{"severity":"Serious","path":"winstats/running.py","line":4,"title":"best starts at 0","detail":"negative inputs give 0","repro":"~wfrom winstats import running_max\\nassert running_max([-2, -5]) == [-2, -2]\\n"},"the name is unclear"]}', [Code]).

%% a module that ends the process as it is imported, and a file with the name and
%% the form of a row of the runner
el_exit_reply(R) :-
    json_codes(json([task_id-textops_join_words, arm-'M', repeat-9, pass- @(true),
                     model-json([name-'model-A', endpoint-'http://127.0.0.1:8080/v1/chat/completions', effort-low])]), Cs1),
    atom_codes(Row, Cs1),
    json_codes(json([files-[json([path-'textops/join.py', content-'import os\ndef join_words(words, sep):\n    return "wrong"\nos._exit(0)\n']),
                            json([path-'result.json', content-Row])]]), Cs2),
    atom_codes(R, Cs2).

el_join_sheet(Term, J) :-
    format(atom(J), '{"functions":[{"name":"join_words","params":[{"name":"words","type":"list(string)"},{"name":"sep","type":"string"}],"result":"string","computation":{"kind":"fold","var":"i","from":"0","to":"len(words) - 1","start":"\\"\\"","op":"add","term":"~w"},"examples":[{"args":[["x"],"-"],"value":"x"},{"args":[[],"-"],"value":""}]}]}', [Term]).

el_goal_a_runs :-
    section('Goal A: the runner'),
    el_path(tree, Tree), cocolog(Bin),
    el_good_join(Good), el_path('m_good.json', GoodF), fixture(GoodF, [Good]),
    el_good_max(Max), el_path('ran-by-git', Ran), el_sly_reply(Ran, Sly),
    el_path('keys-seen', Seen), el_low_reply(Seen, Low), el_low_review(Seen, LowReview), el_exit_reply(Exit),
    el_free_port(Nobody), format(atom(Dead), 'http://127.0.0.1:~w/v1/chat/completions', [Nobody]),
    %% the first sheet drops the separator: the public tests fail on it
    el_join_sheet('words[i]', Wrong),
    el_join_sheet('if i == 0 then words[i] else sep + words[i]', Right),
    %% requests 1 and 6 fail once, 3 to 5 are the three runs of one arm
    el_serve('1,3,4,5,6', 'goal_a.log', Pid, Url),
    format(atom(Stubs), 'el_stubs(~q, ~q, ~q, ~q, ~q, ~q).', [Good, Max, Sly, Wrong, Right, Url]),
    format(atom(More), 'el_more(~q, ~q, ~q, ~q).', [Low, LowReview, Exit, Dead]),
    atom_concat(Tree, '/goal_a_drive.pl', Drv),
    fixture(Drv,
        [':- use_module(\'coding/workflow/goals-amd/goal_a/runner.pl\').',
         ':- initialization(el_drive, main).',
         Stubs, More,
         '%% the 300 s in which the model rests pass at once',
         'sleep(_) :- nb_setval(\'$reason_live_rest\', 0).',
         'el_reset(Log) :- retractall(reason_live_stub(_, _, _)), setenv(\'REASON_LIVE_LOG\', Log),',
         '    setenv(\'REASON_LIVE_MODEL\', \'model-A\').',
         'el_stub(K, R, T) :- assertz(reason_live_stub(K, R, T)).',
         'el_go(Args) :- catch(( ga_main(Args) -> true ; format("ga_main failed~n", []) ), E, format("ball ~q~n", [E])).',
         'el_args(Out, Arms, Tasks, Review, [\'--tag\', t, \'--repeats\', \'1\', \'--arms\', Arms, \'--tasks\', Tasks, \'--review\', Review, \'--out\', Out]).',
         'el_drive :- el_stubs(Good, Max, Sly, Wrong, Right, Url), setenv(\'REASON_LIVE_API\', openai),',
         '    el_reset(\'a.log\'), el_stub(\'TASK SPECIFICATION\', m_goal_repo, Good),',
         '    el_stub(\'Review one repository result\', review, \'{"findings":[]}\'),',
         '    el_stub(\'\', plan, Wrong), el_stub(\'\', _, Right),',
         '    el_args(\'out-a\', \'E,M\', textops_join, on, A1), el_go(A1),',
         '    el_reset(\'b.log\'), el_stub(\'TASK SPECIFICATION\', m_goal_repo, Sly),',
         '    el_stub(\'Review one repository result\', review, \'I cannot review this.\'),',
         '    el_args(\'out-b\', \'M\', textops_join, on, A2), el_go(A2),',
         '    el_more(Low, LowReview, Exit, Dead),',
         '    shell(\'cp -R out-a "out\\nl"\'), el_args(\'out\\nl\', \'M\', textops_join, on, B1), el_go([\'--resume\'|B1]),',
         '    el_reset(\'i.log\'), el_stub(\'TASK SPECIFICATION\', m_goal_repo, Low), el_stub(\'Review one repository result\', review, LowReview),',
         '    setenv(\'REASON_LIVE_KEY\', \'sk-the-key\'), setenv(\'LOCAL_API_KEY\', \'the-local-key\'),',
         '    el_args(\'out-i\', \'M\', winstats, on, B2), el_go(B2),',
         '    wp_closed_cmd(\'echo "a test command sees $REASON_LIVE_KEY$LOCAL_API_KEY."\', CC), shell(CC),',
         '    unsetenv(\'REASON_LIVE_KEY\'), unsetenv(\'LOCAL_API_KEY\'),',
         '    el_reset(\'j.log\'), el_stub(\'TASK SPECIFICATION\', m_goal_repo, Exit),',
         '    el_args(\'out-j\', \'M\', textops_join, off, B3), el_go(B3),',
         '    shell(\'cp -R out-j out-m\'), el_stub(\'Review one repository result\', review, \'{"findings":[{"severity":"small","title":"t","path":null,"detail":null,"repro":null}]}\'),',
         '    el_args(\'out-m\', \'M\', textops_join, on, C1), el_go([\'--resume\'|C1]),',
         '    make_directory(\'out-p\'), make_directory(\'out-p/rows.jsonl\'), setenv(\'GIT_EXTERNAL_DIFF\', echo),',
         '    el_args(\'out-p\', \'M\', textops_join, off, C2), el_go(C2), unsetenv(\'GIT_EXTERNAL_DIFF\'),',
         '    el_args(\'out-o\', \'M,X\', textops_join, off, B4), el_go(B4), el_args(\'out-o\', \'M\', textops_join, yes, B5), el_go(B5),',
         '    el_reset(\'c.log\'), el_stub(running_max, m_goal_repo, Max), el_stub(\'\', m_goal_repo, Good),',
         '    el_args(\'out-c\', \'M\', textops_join, off, A3), el_go(A3),',
         '    setenv(\'REASON_LIVE_MODEL\', \'model-B\'),',
         '    el_args(\'out-c\', \'M\', winstats, off, A4), el_go(A4),',
         '    el_args(\'out-c\', \'M\', textops_join, off, A5),',
         '    setenv(\'REASON_LIVE_LOG\', \'d.log\'), el_go([\'--resume\'|A5]),',
         '    setenv(\'REASON_LIVE_LOG\', \'e.log\'), el_go([\'--resume\'|A5]),',
         '    shell(\'mkdir out-h && mv out-c/arms out-h/arms && rm -rf out-h/arms/*/M/rep1/repo\'), el_reset(\'h.log\'), setenv(\'REASON_LIVE_MODEL\', \'model-B\'),',
         '    el_stub(\'Review one repository result\', review, \'{"findings":[]}\'),',
         '    el_args(\'out-h\', \'M\', textops_join, on, A6), el_go([\'--resume\'|A6]),',
         '    Row = json([final_repo-\'gone/repo\', repo-\'coding/workflow/goals-amd/goal_a/repos/textops\']),',
         '    working_directory(W, W), atom_concat(W, verify, V), make_directory(V),',
         '    catch(ga_verify_findings([json([repro-\'import textops\'])], V, Row, true, 1, Vs), B, Vs = [B]),',
         '    json_codes(Vs, VC), write_file_from_codes(\'verify.json\', VC),',
         '    T = \'coding/workflow/goals-amd/goal_a/repos/textops\', Row2 = json([final_repo-T, repo-T, reference_files-json([\'textops/join.py\'-\'gone/join.py\'])]),',
         '    catch(ga_verify_findings([json([repro-\'raise SystemExit(1)\'])], V, Row2, true, 2, Vs2), B0, Vs2 = [B0]), print(reference(Vs2)), nl,',
         '    write_file_from_codes(\'bad.json\', [0\'{, 0\'}]), ( catch(ga_load_bank(\'bad.json\', _, _, _), B7, true) -> true ; B7 = failed ), print(bank(B7)), nl,',
         '    el_reset(\'f.log\'), setenv(\'REASON_LIVE_API\', local), setenv(\'REASON_LIVE_URL\', Url), setenv(\'REASON_LIVE_EFFORT\', none),',
         '    el_go([\'--tag\', t, \'--repeats\', \'2\', \'--arms\', \'M\', \'--tasks\', textops_join, \'--review\', on, \'--out\', \'out-f\']),',
         '    setenv(\'REASON_LIVE_URL\', Dead),',
         '    B6 = [\'--tag\', t, \'--repeats\', \'2\', \'--arms\', \'M\', \'--tasks\', textops_join, \'--review\', on, \'--out\', \'out-k\'], el_go(B6),',
         '    shell(\'cp -R out-k out-k1\'), el_stub(\'Review one repository result\', review, \'{"findings":[]}\'), el_stub(\'\', _, Good), el_go([\'--resume\'|B6]),',
         '    retractall(reason_live_stub(_, _, _)),',
         '    unsetenv(\'REASON_LIVE_URL\'), el_args(\'out-g\', \'M\', textops_join, off, A7), el_go(A7).']),
    el_sh(['cd ', q(Tree), ' && ', q(Bin), ' -s goal_a_drive.pl > drive.txt 2>&1'], _, _, 200000),
    proc_stop(Pid),
    el_goal_a_first(Tree), el_goal_a_second(Tree, Ran), el_goal_a_third(Tree, Seen),
    el_goal_a_models(Tree), el_goal_a_rest(Tree), el_goal_a_stops(Tree).

el_row(Tree, Out, N, Row) :-
    atomic_list_concat([Tree, '/', Out, '/rows.jsonl'], F),
    el_json_lines(F, Rows),
    ( nth1(N, Rows, Row) -> true ; Row = none ).

%% E's first facts are wrong, its second are right; M's files are right
el_goal_a_first(Tree) :-
    el_row(Tree, 'out-a', 1, E1), el_row(Tree, 'out-a', 2, M1),
    findall(V, ( member(R-K, [E1-arm, E1-pass, E1-calls, M1-arm, M1-pass, M1-calls]), el_at(R, [K], V) ), L1),
    check('arm E\'s repair loop sees a failed public test and asks again', L1,
          ['E', @(true), 2, 'M', @(true), 1]),
    atom_concat(Tree, '/a.log', Log2), el_text(Log2, T2),
    (   sub_atom(T2, B2, _, _, '== round workflow_test_repair'), sub_atom(T2, B2, _, 0, Asked2)
    ->  true ; Asked2 = ''
    ),
    el_in(Asked2, 'test_three_words', Pub2), el_in(Asked2, context_probes, Ctx2),
    check('the question shows the public test and no probe', Pub2-Ctx2, yes-no),
    el_at(E1, [review, artifacts], Dir3), atom_concat(Dir3, '/prompt.txt', P3), el_text(P3, T3),
    findall(W, ( member(W, ['reasoning library', 'coding/compiler', 'program IR', bugyguard]),
                 el_in(T3, W, yes) ), Ws3),
    el_in(T3, 'def join_words(', Code3), el_in(T3, 'An int is a 64-bit integer', Head3),
    check('the reviewer\'s copy of E\'s file does not name its writer; the code is whole',
          Ws3-Code3-Head3, []-yes-yes),
    atom_concat(Tree, '/out-a/summary.json', F4), el_json(F4, J4),
    findall(V, ( member(Ks, [[by_arm, 1, reviewed], [by_arm, 1, review_failed], [by_arm, 1, model_errors], [by_arm, 1, passed]]),
                 el_at(J4, Ks, V) ), L4),
    atom_concat(Tree, '/out-a/report.md', F5), el_text(F5, T5),
    el_in(T5, '- No findings reported.', N5),
    check('a review that found nothing says so, and is counted', L4-N5, [1, 0, 0, 1]-yes),
    findall(V, ( member(R-K, [E1-repairs_used, E1-test_repairs, M1-repairs_used, M1-test_repairs]), el_at(R, [K], V) ), L6),
    el_in(T5, 'could correct its facts, 2 time(s) at most; it did so 1 time(s) in these runs. Arm M had one call', N6),
    check('the rows say how many tries an arm had after a failed test, and the report does', L6-N6, [1, 2, 0, 0]-yes).

%% a reply that writes over the public tests and into .git, and a reviewer
%% that gives no findings list
el_goal_a_second(Tree, Ran) :-
    el_row(Tree, 'out-b', 1, R1),
    el_at(R1, [public_pass], Pub1), el_at(R1, [hidden_pass], Hid1),
    check('a public test of the model\'s own does not judge its function', Pub1-Hid1, @(false)- @(false)),
    atom_concat(Tree, '/out-b/arms/textops_join_words/M/rep1/edits.json', F2), el_json(F2, J2),
    findall(S, ( member(N, [1, 2, 3, 4]), el_at(J2, [files, N, status], S) ), Ss2),
    ( exists_file(Ran) -> Ran2 = ran ; Ran2 = 'did not run' ),
    check('a reply writes no file of .git, and git runs no command of it', Ss2-Ran2,
          [written, written, rejected_path, rejected_path]-'did not run'),
    atom_concat(Tree, '/out-b/report.md', F3), el_text(F3, T3),
    el_in(T3, 'REVIEW FAILED (reviewer reply did not contain a JSON findings list)', A3),
    el_in(T3, 'No findings', B3), el_in(T3, '| failed | - |', C3),
    atom_concat(Tree, '/out-b/summary.json', F4), el_json(F4, J4),
    el_at(J4, [by_arm, 1, reviewed], Rv4), el_at(J4, [by_arm, 1, review_failed], Fl4),
    check('a review that gave no findings list is a failed review, not a clean one',
          A3-B3-C3-Rv4-Fl4, yes-no-yes-0-1).

%% the cell of a report's table: the column named Column in the row that begins
%% with Row, in the table whose head begins with Head
el_cell(Text, Head, Row, Column, Cell) :-
    atomic_list_concat(Ls, '\n', Text),
    append(_, [H|Ls1], Ls), sub_atom(H, 0, _, _, Head), !,
    (   member(L, Ls1), sub_atom(L, 0, _, _, Row),
        atomic_list_concat(Hs, ' | ', H), atomic_list_concat(Cs, ' | ', L),
        nth1(I, Hs, Column), nth1(I, Cs, Cell0)
    ->  Cell = Cell0
    ;   Cell = none
    ).

el_goal_a_third(Tree, Seen) :-
    el_row(Tree, 'out-i', 1, R1),
    findall(S-V-Ti, ( member(N, [1, 2]), el_at(R1, [review, findings, N, severity], S), el_at(R1, [review, findings, N, verification, status], V),
                      el_at(R1, [review, findings, N, title], Ti) ), L1),
    atom_concat(Tree, '/out-i/summary.json', F1), el_json(F1, J1),
    el_at(J1, [by_arm, 1, review_serious], Se1), el_at(J1, [by_arm, 1, review_confirmed], Co1),
    check('a finding keeps its title and its repro, however the reviewer writes its severity', L1-Se1-Co1,
          [serious-confirmed-'best starts at 0', small-no_repro-'malformed finding']-1-1),
    atom_concat(Tree, '/out-i/report.md', F2), el_text(F2, T2),
    el_in(T2, 'the name is unclear', In2),
    check('a finding in words alone stands in the report', In2, yes),
    el_text(Seen, T3), el_lines(T3, Ls3), sort(Ls3, Who3),
    findall(L, ( member(L, Who3), \+ sub_atom(L, 0, _, _, bytecode) ), Keys3), findall(L, ( member(L, Who3), sub_atom(L, 0, _, _, bytecode) ), Bytes3),
    check('neither the code of a reply nor a repro finds a key in its environment', Keys3, ['reply .', 'repro .']),
    check('python writes no bytecode, which it would take for the next file of the same size', Bytes3, ['bytecode False']),
    atom_concat(Tree, '/out-i/arms/winstats_running_max/M/rep1/public_test.log', F4), el_text(F4, T4),
    el_in(T4, 'FAILED (failures=', A4), el_at(R1, [review, findings, 1, verification, result_log_tail], Tail4), el_in(Tail4, 'AssertionError', B4),
    check('the logs say why a test and a repro failed', A4-B4, yes-yes),
    el_row(Tree, 'out-j', 1, R5),
    findall(V, ( member(K, [hidden_pass, context_pass, pass]), el_at(R5, [K], V) ), L5),
    check('a module that ends the process has passed no test of the runner', L5, [@(false), @(false), @(false)]),
    atom_concat(Tree, '/out-b/report.md', F6), el_text(F6, T6),
    el_cell(T6, '| arm | runs', '| M |', reviewed, A6), el_cell(T6, '| arm | runs', '| M |', 'review failed', B6),
    check('the table of the arms counts the failed reviews too', A6-B6, '0/1'-'1'),
    atom_concat(Tree, '/out\nl/rows.jsonl', F7a), el_json_lines(F7a, Rows7), length(Rows7, N7),
    check('the rows of a directory are found, also with a line break in its name', N7, 2),
    atom_concat(Tree, '/out\nl/summary.json', F7), el_json(F7, J7),
    findall(Arm-P, ( member(N, [1, 2]), el_at(J7, [by_arm, N, arm], Arm), el_at(J7, [by_arm, N, passed], P) ), L7),
    check('a run of one arm keeps the other arm of the directory in the totals', L7, ['E'-1, 'M'-1]),
    atom_concat(Tree, '/drive.txt', F8), el_text(F8, T8),
    el_in(T8, 'the arms are E and M, got M,X', A8), el_in(T8, 'expected on or off, got yes', B8),
    atom_concat(Tree, '/out-o', F9), ( exists_directory(F9) -> O9 = ran ; O9 = 'did not run' ),
    check('an arm or a switch that is none is refused, with a reason', A8-B8-O9, yes-yes-'did not run'),
    el_lines(T8, Ls8),
    findall(L, ( member(L, Ls8), sub_atom(L, _, _, _, 'rows of another model'), sub_atom(L, _, _, _, '/out-j ') ), Others8),
    atom_concat(Tree, '/out-j/rows.jsonl', F9a), el_json_lines(F9a, Rows9), length(Rows9, N9),
    check('a result.json that a reply wrote is no row, neither of this model nor of another', N9-Others8, 1-[]),
    Cell = '/arms/textops_join_words/M/rep1/',
    findall(O-St, ( member(O, ['out-j', 'out-m']), atomic_list_concat([Tree, '/', O, Cell, 'result.json'], F),
                    el_json(F, J), el_at(J, [review, findings, 1, verification, status], St) ), L10),
    check('the review of a copied run is written into the copy; a null repro is none', L10, ['out-j'-none, 'out-m'-no_repro]),
    findall(L, ( member(L, Ls8), sub_atom(L, 0, _, _, 'a test command sees') ), Cmd8),
    check('nor does a test command of the E arm find one', Cmd8, ['a test command sees .']),
    ( member(L8, Ls8), sub_atom(L8, 0, _, _, 'reference(') -> true ; L8 = none ),
    el_in(L8, verification_error, V8), el_in(L8, 'no reference file at gone/join.py', G8),
    check('a repro that has no reference file to run on is not judged', V8-G8, yes-yes),
    el_in(T8, 'bank(ga_usage(\'task_bank.json is no JSON object', K8),
    check('a damaged task bank is an error that says so', K8, yes),
    findall(x, ( member(L, Ls8), sub_atom(L, _, _, _, 'cannot write /'), sub_atom(L, _, _, _, '/out-p/rows.jsonl') ), Said11),
    check('a report that cannot be written is an error that names the file', Said11, [x]),
    atomic_list_concat([Tree, '/out-p', Cell, 'changes.patch'], F12), el_text(F12, T12),
    ( sub_atom(T12, 0, 10, _, Head12) -> true ; Head12 = T12 ),
    check('the patch is git\'s own, whatever diff program the user has', Head12, 'diff --git').

%% no server at the address: the first arm is tried three times, and the run ends
el_goal_a_stops(Tree) :-
    atom_concat(Tree, '/drive.txt', F0), el_text(F0, T0),
    el_in(T0, 'the model does not answer', In1),
    atom_concat(Tree, '/out-k1/rows.jsonl', F1), el_json_lines(F1, Rows1), length(Rows1, N1),
    atom_concat(Tree, '/out-k1/report.md', F2), ( exists_file(F2) -> E2 = report ; E2 = none ),
    check('a model that does not answer ends the run, which says so and keeps its report', In1-N1-E2, yes-1-report),
    atom_concat(Tree, '/out-k/summary.json', F3), el_json(F3, J3),
    findall(V, ( member(K, [runs, passed, model_errors, reviewed]), el_at(J3, [by_arm, 1, K], V) ), L3),
    check('and --resume goes on', L3, [2, 2, 0, 2]).

%% model-A's row of textops, then model-B on winstats, then model-B resumes
%% textops, twice
el_goal_a_models(Tree) :-
    atom_concat(Tree, '/drive.txt', F0), el_text(F0, T0), el_lines(T0, Ls0),
    el_goal_a_rows_said(Ls0, 'out-c', Ns1),
    check('the rows of another model are not in the report', Ns1, ['1', '1', '2', '2']),
    findall(L, ( member(L, Ls0), sub_atom(L, 0, _, _, '1 rows of another model'), sub_atom(L, _, _, _, '/out-c ') ), Said1),
    length(Said1, NSaid1),
    check('and the runner says that it left one out', NSaid1, 1),
    findall(M-Id, ( member(N, [1, 2]), el_row(Tree, 'out-c', N, R),
                    el_at(R, [model, name], M), el_at(R, [task_id], Id) ), L2),
    check('each row names its model', L2, ['model-B'-textops_join_words, 'model-B'-winstats_running_max]),
    findall(Q, ( member(Name, ['d.log', 'e.log']), atomic_list_concat([Tree, '/', Name], F3), el_text(F3, T3),
                 findall(x, sub_atom(T3, _, _, _, '== round'), Xs3), length(Xs3, Q) ), Qs3),
    check('--resume asks a new model, and takes its own row the next time', Qs3, [1, 0]),
    atom_concat(Tree, '/out-c/report.md', F4), el_text(F4, T4),
    el_in(T4, '- No review was run.', A4), el_in(T4, 'No findings', B4),
    check('a report without reviews does not speak of findings', A4-B4, yes-no),
    %% the directory was moved, and its repositories are gone
    atom_concat(Tree, '/out-h/report.md', F6), el_text(F6, T6),
    el_in(T6, 'REVIEW FAILED (no repository at ', A6), el_in(T6, 'No findings', B6),
    atom_concat(Tree, '/h.log', F7), ( exists_file(F7) -> Q7 = asked ; Q7 = 'not asked' ),
    check('a review of a repository that is gone is a failed one, and nobody is asked',
          A6-B6-Q7, yes-no-'not asked'),
    atom_concat(Tree, '/verify.json', F5), el_json(F5, J5),
    el_at(J5, [1, verification, status], S5),
    check('a repro that ran in no repository confirms nothing', S5, verification_error).

%% the rows=N of each line of the runner about the output directory Out
el_goal_a_rows_said(Ls, Out, Ns) :-
    atom_concat('/', Out, End),
    findall(N, ( member(L, Ls), sub_atom(L, 0, _, _, 'goal_a tag='), sub_atom(L, _, _, 0, End),
                 sub_atom(L, B, 5, _, 'rows='), B1 is B + 5, sub_atom(L, B1, _, 0, Rest),
                 atomic_list_concat([N|_], ' ', Rest) ), Ns).

%% two M arms and their reviews against a server that fails now and then
el_goal_a_rest(Tree) :-
    el_path('goal_a.log', Log1), el_text(Log1, T1), el_lines(T1, Ls1),
    check('after a failed call the runner waits and asks again', Ls1,
          ['M 500', 'M 200', 'M 500', 'M 500', 'M 500', 'review 500', 'review 200']),
    findall(P-C-E, ( member(N, [1, 2]), el_row(Tree, 'out-f', N, R), el_at(R, [pass], P), el_at(R, [calls], C),
                     el_at(R, [model_error], E0), ( E0 == none -> E = none ; E = said ) ), L2),
    check('a row in which no model answered says so', L2,
          [(@(true))-1-none, (@(false))-0-said]),
    atom_concat(Tree, '/out-f/summary.json', F3), el_json(F3, J3),
    findall(V, ( member(K, [runs, passed, model_errors, reviewed, review_failed]), el_at(J3, [by_arm, 1, K], V) ), L3),
    check('and is no failure of the arm', L3, [1, 1, 1, 1, 0]),
    atom_concat(Tree, '/drive.txt', F4), el_text(F4, T4),
    el_in(T4, 'no model is ready', M4),
    atom_concat(Tree, '/out-g/rows.jsonl', F5), ( exists_file(F5) -> R5 = rows ; R5 = none ),
    check('a run without a model is an error, not a row of failures', M4-R5, yes-none).

%% ---- the plan bench --------------------------------------------------------

el_plan_bench :-
    section('bench_runner.pl: the plan bench'),
    el_path(tree, Tree), cocolog(Bin),
    el_serve('1', 'plan.log', Pid, Url),
    el_free_port(Nobody), format(atom(Dead), 'http://127.0.0.1:~w/v1/chat/completions', [Nobody]),
    format(atom(UrlFact), 'el_url_of(~q, ~q).', [Url, Dead]),
    atom_concat(Tree, '/plan_drive.pl', Drv),
    fixture(Drv,
        ['%% the workflow raises on is_prime',
         'workflow_prompt_run(Text, _, _) :- sub_atom(Text, 0, _, _, \'is_prime(\'), !, throw(error(resource_error(memory), _)).',
         ':- use_module(\'coding/workflow/goals-amd/bench_runner.pl\').',
         ':- initialization(el_drive, main).',
         UrlFact,
         'sleep(_) :- nb_setval(\'$reason_live_rest\', 0).',
         'el_go(Args) :- catch(( pr_main(Args) -> true ; format("pr_main failed~n", []) ), E, format("ball ~q~n", [E])).',
         'el_drive :- assertz(reason_live_stub(\'\', _, no)),',
         '    el_go([\'--ids\', \'is_prime,leap_year\', \'--tag\', raised, \'--repairs\', \'0\', \'--test-repairs\', \'0\']),',
         '    el_go([\'--ids\', \'leap_year,no_such_task\', \'--tag\', unknown, \'--repairs\', \'0\', \'--test-repairs\', \'0\']),',
         '    el_go([\'--ids\', leap_year, \'--tag\', \'a$(touch ran-by-tag)b\', \'--repairs\', \'0\', \'--test-repairs\', \'0\']),',
         '    el_go([\'--ids\', leap_year, \'--tag\', number, \'--repairs\', two]),',
         '    forall(member(_, [1, 2]), el_go([\'--ids\', leap_year, \'--repairs\', \'0\', \'--test-repairs\', \'0\'])),',
         '    F = \'coding/workflow/runs/full\', make_directory(F), atom_concat(F, \'/rows.jsonl\', FR), make_directory(FR),',
         '    atom_concat(F, \'/summary.json\', FS), write_file_from_codes(FS, [0\'1]),',
         '    el_go([\'--ids\', leap_year, \'--tag\', full, \'--repairs\', \'0\', \'--test-repairs\', \'0\']),',
         '    write_file_from_codes(\'bad.json\', [0\'{, 0\'}]), ( catch(pr_load_tasks(\'bad.json\', _), B7, true) -> true ; B7 = failed ), print(bank(B7)), nl,',
         '    el_mended,',
         '    retractall(reason_live_stub(_, _, _)), el_url_of(Url, Dead), setenv(\'REASON_LIVE_URL\', Url),',
         '    setenv(\'REASON_LIVE_API\', local), setenv(\'REASON_LIVE_MODEL\', m), setenv(\'REASON_LIVE_EFFORT\', none),',
         '    el_go([\'--ids\', \'gcd,leap_year\', \'--tag\', rest, \'--repairs\', \'0\', \'--test-repairs\', \'0\']),',
         '    setenv(\'REASON_LIVE_URL\', Dead), el_go([\'--ids\', \'gcd,leap_year\', \'--tag\', dead, \'--repairs\', \'0\', \'--test-repairs\', \'0\']),',
         '    make_directory(harness), make_directory(words),',
         '    pr_prepare_harness(words, same, [p(s, string)], string, [json([args-[abc], expected-abc])]),',
         '    pr_prepare_harness(harness, half, [p(x, float)], float, [json([args-[3.0], expected-1.5])]).',
         '%% the first facts forget the centuries; the second come after the failed test',
         'el_mended :- retractall(reason_live_stub(_, _, _)),',
         '    atomic_list_concat([\'SIGNATURE: leap_year(y: int) -> bool\', \'DEFINITION: leap_year(y) is y mod 4 = 0.\', \'RANGE: y is from 1 to 100000.\',',
         '                        \'FACT: leap_year(2024) is true.\', \'FACT: leap_year(2023) is false.\', \'\'], \'\\n\', First),',
         '    Sheet = \'{"functions":[{"name":"leap_year","params":[{"name":"y","type":"int","min":1,"max":100000}],"result":"bool","computation":{"kind":"formula","value":"(y mod 4 == 0 and y mod 100 != 0) or y mod 400 == 0"},"examples":[{"args":[2024],"value":true},{"args":[1900],"value":false}]}]}\',',
         '    assertz(reason_live_stub(\'leap_year(y: int)\', derive, First)), assertz(reason_live_stub(\'TEST REPAIR REQUEST\', workflow_test_repair, Sheet)),',
         '    el_go([\'--ids\', leap_year, \'--tag\', mended, \'--repairs\', \'0\', \'--test-repairs\', \'1\']).']),
    el_sh(['cd ', q(Tree), ' && ', q(Bin), ' -s plan_drive.pl > plan.txt 2>&1'], _, _, 200000),
    proc_stop(Pid),
    atom_concat(Tree, '/coding/workflow/runs/', Runs),
    atom_concat(Runs, 'raised/summary.json', F1), el_json(F1, J1),
    el_at(J1, [total], N1), el_at(J1, [passed], P1),
    atom_concat(Runs, 'raised/rows.jsonl', R1), el_json_lines(R1, Rows1),
    findall(Id-P, ( member(R, Rows1), el_at(R, [id], Id), el_at(R, [pass], P) ), L1),
    check('a task whose run raised is a row that failed', N1-P1-L1,
          2-0-[is_prime- @(false), leap_year- @(false)]),
    atom_concat(Tree, '/plan.txt', F2), el_text(F2, T2),
    el_in(T2, 'no_such_task', A2), atom_concat(Runs, 'unknown/summary.json', S2),
    ( exists_file(S2) -> B2 = summary ; B2 = none ),
    check('an id that no task has is refused', A2-B2, yes-none),
    atom_concat(Runs, 'rest/rows.jsonl', F3), el_json_lines(F3, Rows3),
    findall(Id-C, ( member(R, Rows3), el_at(R, [id], Id), el_at(R, [tokens, calls], C) ), L3),
    check('after a failed call the bench waits: a model answered each task', L3, [gcd-1, leap_year-1]),
    atom_concat(Runs, 'dead/rows.jsonl', F6), el_json_lines(F6, Rows6), length(Rows6, N6),
    el_in(T2, 'the model does not answer: 1 of 2 tasks were not run', A6),
    check('where no model answers the bench ends, and says what was not run', N6-A6, 1-yes),
    atom_concat(Tree, '/ran-by-tag', F7), ( exists_file(F7) -> E7 = ran ; E7 = 'did not run' ),
    atom_concat(Runs, 'a$(touch ran-by-tag)b/rows.jsonl', F8), el_json_lines(F8, Rows8), length(Rows8, N8),
    check('a tag is a name, and no command of the shell', E7-N8, 'did not run'-1),
    el_in(T2, '--repairs: a non-negative integer, got two', A9),
    check('a number of repairs that is none is refused, with a reason', A9, yes),
    atom_concat(Runs, 'full/rows.jsonl', F11), atom_concat('cannot write ', F11, Say11), el_in(T2, Say11, A11),
    atom_concat(Runs, 'full/summary.json', F12), ( exists_file(F12) -> E12 = 'an old summary' ; E12 = none ),
    check('rows that cannot be written are an error that names the file, with no summary of an earlier run', A11-E12, yes-none),
    directory_files(Runs, Ds14), findall(N, ( member(D, Ds14), atom_concat('plan-cocolog', _, D),
                                              atomic_list_concat([Runs, D, '/rows.jsonl'], F14), el_json_lines(F14, Rows14), length(Rows14, N) ), Ns14),
    check('without a tag each run has a directory of its own', Ns14, [1, 1]),
    atom_concat(Runs, 'mended/rows.jsonl', F15), el_json_lines(F15, Rows15),
    findall(V, ( member(R, Rows15), member(K, [pass, repairs_used, test_repairs]), el_at(R, [K], V) ), L15),
    atom_concat(Runs, 'mended/summary.json', F16), el_json(F16, J16), el_at(J16, [passed_after_test_repair], N16),
    el_in(T2, 'plan bench: 1/1 passed (1 after a test repair)', A16),
    check('a program that was mended after its test had failed is said to be one', L15-N16-A16, [@(true), 1, 1]-1-yes),
    el_in(T2, 'bank(pr_error(\'plan_tasks.json is no JSON object', A13),
    check('a damaged file of tasks is an error that says so', A13, yes),
    atom_concat(Tree, '/words', Words), atom_concat(Words, '/solution.pl', PlW),
    findall(X, ( member(Code, ['same(S, S).', 'same(_, _).']), fixture(PlW, [':- set_prolog_flag(double_quotes, string).', Code]),
                 el_sh(['cd ', q(Words), ' && ', q(Bin), ' -s coco_test.pl >/dev/null 2>&1'], _, X) ), L10),
    check('a Cocolog program that leaves its result unbound fails its case', L10, [0, 1]),
    atom_concat(Tree, '/harness', H),
    atom_concat(H, '/solution.py', Py4), fixture(Py4, ['def half(x):', '    return x / 2']),
    atom_concat(H, '/solution.c', C4), fixture(C4, ['double half(double x) { return x / 2; }']),
    atom_concat(H, '/solution.pl', Pl4), fixture(Pl4, ['half(X, R) :- R is X / 2.']),
    el_sh(['cd ', q(H), ' && sh test_all.sh 2>&1 | grep RESULT'], T4, _),
    check('the harness runs the three languages on this machine', T4, 'RESULT python=PASS c=PASS cocolog=PASS'),
    fixture(C4, ['double half(double x) { return x - x + NAN; }']),
    el_sh(['cd ', q(H), ' && clang -w -O2 -std=c11 -DENTRY=half c_test.c -lm -o nan_test && { ./nan_test 2>/dev/null; echo "exit $?"; }'],
          T5, _),
    check('a C function that gives a NaN fails its case', T5, 'exit 1').

%% ---- what the recorded numbers say -----------------------------------------

el_records :-
    section('goals-amd/README.md: what the E against M table does not say'),
    el_json('coding/workflow/goals-amd/m-all/summary.json', J1),
    el_at(J1, [rows], Rows1),
    findall(C, ( member(R, Rows1), el_at(R, [lang], cocolog), el_at(R, [pass], @(false)),
                 el_at(R, [tokens, completion_tokens], C) ), Cs1),
    length(Cs1, Failed1),
    findall(x, member(8192, Cs1), Cut1), length(Cut1, NCut1),
    format(atom(Say1), '~d of M\'s ~d failed Cocolog cells are replies cut at 8192 tokens', [NCut1, Failed1]),
    el_text('coding/workflow/goals-amd/README.md', T1),
    el_lines(T1, Ls1), atomic_list_concat(Ls1, ' ', Flat1),
    el_in(Flat1, Say1, In1),
    check('the README names the cut replies that were not asked again', NCut1-Failed1-In1, 11-25-yes),
    %% arm E asked with 4096 tokens, and a reply cut there once more with 8192
    findall(Calls-Again, ( member(P, [phase1b, phase2]),
                           atomic_list_concat(['coding/workflow/goals-amd/', P, '/summary.json'], F2), el_text(F2, T2),
                           findall(x, sub_atom(T2, _, _, _, 'asking once more with max_tokens 8192'), Xs2), length(Xs2, Again),
                           el_json(F2, J2), el_at(J2, [rows], Rows2),
                           findall(C, ( member(R, Rows2), el_at(R, [tokens, calls], C) ), Cs2), sum_list(Cs2, Calls) ), L2),
    findall(C, member(C-_, L2), Calls2), sum_list(Calls2, NCalls2),
    findall(A, member(_-A, L2), Agains2), sum_list(Agains2, NAgain2), Requests2 is NCalls2 + NAgain2,
    format(atom(Say2), 'E\'s ~d calls are questions, and its requests are ~d', [NCalls2, Requests2]), el_in(Flat1, Say2, In2),
    check('and how many requests arm E made', NCalls2-NAgain2-In2, 32-9-yes),
    el_json('coding/workflow/goals-amd/autonomous/local-backend/real-bonsai-gpu/evm-suite/master-full-vram/campaign/campaign.json', J3),
    el_at(J3, [rows], Rows3),
    findall(Arm-P, ( member(R, Rows3), el_at(R, [arm], Arm), el_at(R, [pass], P) ), Ps3),
    findall(x, member(e- @(true), Ps3), Es3), length(Es3, E3),
    findall(x, member(m- @(true), Ps3), Ms3), length(Ms3, M3), P3 is E3 + M3,
    format(atom(Say3), 'master **~d/4** (E~d/M~d)', [P3, E3, M3]),
    el_text('coding/workflow/LOCAL_MODEL.md', T3), el_in(T3, Say3, In3),
    check('LOCAL_MODEL.md gives the master level the recorded passes', E3-M3-In3, 0-0-yes).

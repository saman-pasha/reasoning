%% test/bugyguard/review.pl -- what the two reviews of a bugyguard run refuse, and what they go on accepting
%%
%%     cocolog -s test/bugyguard/review.pl      from this repository's root
%%
%% The semantic review (coding/workflow/semantic_review.pl) runs the targets
%% with new inputs and the run's own tests again. The closure review
%% (coding/workflow/review.pl) holds the run's claims to its files. A section
%% takes a genuine run, holds that it is accepted, changes one thing and
%% holds that it is refused.
%%
%% No model is called: every sheet is supplied. All files are made under one
%% scratch directory, which the program removes at its end.

:- use_module('test/prelude.pl').
:- use_module('coding/workflow/prompt_workflow.pl').
:- use_module('coding/workflow/repo_task.pl').
:- use_module('coding/workflow/patch_apply.pl').
:- use_module('coding/workflow/patch_batch.pl').
:- use_module('coding/workflow/campaign.pl').
:- use_module('coding/workflow/review.pl').
:- use_module('coding/workflow/semantic_review.pl').
:- use_module(library(json)).
:- use_module(library(os)).
:- use_module(library(sha)).

main :-
    rw_begin,
    forall(member(S, [rw_targets, rw_functions, rw_inputs, rw_ranges, rw_strings, rw_failed_runs, rw_commands,
                      rw_oracles, rw_results, rw_sources, rw_seals, rw_patches, rw_commits, rw_applies, rw_batches,
                      rw_odd_evidence, rw_options, rw_gates, rw_late_refusal, rw_places, rw_kinds, rw_reused, rw_killed, rw_left,
                      rw_old_reviews, rw_parts, rw_by_hand, rw_skipped, rw_campaign_by_hand,
                      rw_switches, rw_rows, rw_earlier_runs]),
           rw_section(S)),
    rw_end,
    checks_done.

%% A section that fails or raises is a red line, and the next one runs.
rw_section(S) :-
    answer(S, done, Got),
    (   Got == done -> true
    ;   format(atom(Label), '~w runs to its end', [S]), check(Label, Got, done)
    ).

%% No key of a model, and a git that knows neither the user's configuration
%% nor the repository that the program is started from.
rw_begin :-
    forall(member(V, ['REASON_LIVE_KEY', 'ANTHROPIC_API_KEY', 'OPENAI_API_KEY',
                      'GIT_DIR', 'GIT_WORK_TREE', 'GIT_INDEX_FILE']), unsetenv(V)),
    setenv('GIT_CONFIG_GLOBAL', '/dev/null'), setenv('GIT_CONFIG_NOSYSTEM', '1'),
    rw_scratch(Root), nb_setval(rw_root, Root).

%% A directory that a killed program with the same process id left is passed by.
rw_scratch(Root) :- between(1, 100, _), catch(scratch(Root), _, fail), !.

rw_end :-
    nb_getval(rw_root, Root), codegen_shell_quote(Root, Q),
    format(atom(Cmd), 'rm -rf -- ~w', [Q]), shell(Cmd, _, _).

%% ---- files -------------------------------------------------------------------------

%% rw_dir(+Name, -Dir): a new directory for one section.
rw_dir(Name, Dir) :- nb_getval(rw_root, Root), rw_in(Root, Name, Dir), make_directory(Dir).
rw_in(Dir, Name, File) :- atomic_list_concat([Dir, '/', Name], File).
rw_out(Name, File) :- nb_getval(rw_root, Root), rw_in(Root, Name, File).
rw_there(File, There) :- ( exists_file(File) -> There = there ; There = missing ).

%% rw_sh(+Format, +Args): a shell command that must succeed.
rw_sh(Format, Args) :-
    format(atom(Cmd), Format, Args), shell(Cmd, Text, Exit),
    ( Exit == 0 -> true ; throw(rw_command_failed(Cmd, Exit, Text)) ).

rw_copy(From, To) :- rw_sh('cp -R ~w ~w', [From, To]).

rw_text(File, Text) :- read_file_to_codes(File, Cs), atom_codes(Text, Cs).
rw_write(File, Text) :- atom_codes(Text, Cs), write_file_from_codes(File, Cs).

%% rw_replace(+File, +From, +To): every From in File becomes To. One must be there.
rw_replace(File, From, To) :-
    rw_text(File, Text0), atomic_list_concat(Parts, From, Text0),
    ( Parts = [_, _|_] -> true ; throw(rw_no_such_text(File, From)) ),
    atomic_list_concat(Parts, To, Text), rw_write(File, Text).

rw_json(File, J) :- rw_text(File, Text), json_parse(Text, J).
rw_put(File, J) :- json_codes(J, Cs0), append(Cs0, [10], Cs), write_file_from_codes(File, Cs).

%% A path is a list of keys, and of places from 0 in a list.
rw_get([], V, V) :- !.
rw_get([K|Ks], json(Ps), V) :- !, memberchk(K-X, Ps), rw_get(Ks, X, V).
rw_get([I|Ks], List, V) :- nth0(I, List, X), rw_get(Ks, X, V).
rw_set([], _, V, V) :- !.
rw_set([K|Ks], json(Ps), V, json(Qs)) :- !,
    (   append(A, [K-X0|B], Ps) -> rw_set(Ks, X0, V, X), append(A, [K-X|B], Qs)
    ;   Ks == [], append(Ps, [K-V], Qs) ).
rw_set([I|Ks], List0, V, List) :-
    length(A, I), append(A, [X0|B], List0), !, rw_set(Ks, X0, V, X), append(A, [X|B], List).

rw_json_get(File, Path, V) :- rw_json(File, J), rw_get(Path, J, V).
rw_json_set(File, Path, V) :- rw_json(File, J0), rw_set(Path, J0, V, J), rw_put(File, J).

%% rw_both(+Dir, +Name, +Path, +ReportPath, +V): the same change in an
%% artifact of the run and in the copy that report.json keeps of it.
rw_both(Dir, Name, Path, ReportPath, V) :-
    rw_in(Dir, Name, File), rw_json_set(File, Path, V),
    rw_in(Dir, 'report.json', Report), rw_json_set(Report, ReportPath, V).

%% rw_relative(+Path, -Relative): the same place, named from this directory.
rw_relative(Path, Relative) :-
    working_directory(W, W), atomic_list_concat(Parts, '/', W),
    findall('..', ( member(P, Parts), P \== '' ), Ups),
    atomic_list_concat(Ups, '/', Up), atom_concat(Up, Path, Relative).

%% ---- runs --------------------------------------------------------------------------

rw_task(double, 'double(n: int) -> int: twice n.',
    '{"functions":[{"name":"double","params":[{"name":"n","type":"int","min":-1000000000,"max":1000000000}],"result":"int","computation":{"kind":"formula","value":"n * 2"},"examples":[{"args":[2],"value":4},{"args":[-3],"value":-6}]}]}').
rw_task(both, 'both(p: bool, q: bool) -> bool: true when both are true.',
    '{"functions":[{"name":"both","params":[{"name":"p","type":"bool"},{"name":"q","type":"bool"}],"result":"bool","computation":{"kind":"formula","value":"p and q"},"examples":[{"args":[true,true],"value":true},{"args":[true,false],"value":false},{"args":[false,true],"value":false},{"args":[false,false],"value":false}]}]}').
rw_task(sum_sq, 'sum_sq(a: int, b: int) -> int: the sum of the squares of a and b.',
    '{"functions":[{"name":"sq","params":[{"name":"n","type":"int","min":-1000000,"max":1000000}],"result":"int","computation":{"kind":"formula","value":"n * n"},"examples":[{"args":[3],"value":9},{"args":[-2],"value":4}]},{"name":"sum_sq","params":[{"name":"a","type":"int","min":-1000000,"max":1000000},{"name":"b","type":"int","min":-1000000,"max":1000000}],"result":"int","computation":{"kind":"formula","value":"sq(a) + sq(b)"},"examples":[{"args":[3,4],"value":25},{"args":[0,0],"value":0}]}]}').
%% The program's name is no function of it, and its own function stands first.
rw_task(maths, 'sum_sq(a: int, b: int) -> int: the sum of the squares of a and b.',
    '{"functions":[{"name":"sum_sq","params":[{"name":"a","type":"int","min":-1000000,"max":1000000},{"name":"b","type":"int","min":-1000000,"max":1000000}],"result":"int","computation":{"kind":"formula","value":"sq(a) + sq(b)"},"examples":[{"args":[3,4],"value":25},{"args":[0,0],"value":0}]},{"name":"sq","params":[{"name":"n","type":"int","min":-1000000,"max":1000000}],"result":"int","computation":{"kind":"formula","value":"n * n"},"examples":[{"args":[3],"value":9},{"args":[-2],"value":4}]}]}').
rw_task(triangle, 'triangle(a: int, b: int, c: int) -> int: 0 when the lengths make no triangle, else 1 for three equal ones, 2 for two, and 3.',
    '{"functions":[{"name":"triangle","params":[{"name":"a","type":"int","min":-1000000,"max":1000000},{"name":"b","type":"int","min":-1000000,"max":1000000},{"name":"c","type":"int","min":-1000000,"max":1000000}],"result":"int","computation":{"kind":"cases","cases":[{"when":"a <= 0 or b <= 0 or c <= 0 or a >= b + c or b >= a + c or c >= a + b","computation":{"kind":"formula","value":"0"}},{"when":"a == b and b == c","computation":{"kind":"formula","value":"1"}},{"when":"a == b or b == c or a == c","computation":{"kind":"formula","value":"2"}}],"otherwise":{"kind":"formula","value":"3"}},"examples":[{"args":[3,4,5],"value":3},{"args":[3,3,5],"value":2},{"args":[3,3,3],"value":1},{"args":[1,2,3],"value":0},{"args":[0,2,3],"value":0}]}]}').
%% n * n turns: an input of 1000 has no outcome in a million steps.
rw_task(square, 'square(n: int) -> int: n times n, counted.',
    '{"functions":[{"name":"square","params":[{"name":"n","type":"int","min":0,"max":1000}],"result":"int","computation":{"kind":"fold","var":"i","from":"1","to":"n * n","start":"0","op":"add","term":"1"},"examples":[{"args":[3],"value":9},{"args":[0],"value":0}]}]}').
rw_task(count_up, 'count_up(n: int) -> int: n, counted.',
    '{"functions":[{"name":"count_up","params":[{"name":"n","type":"int","min":77,"max":177}],"result":"int","computation":{"kind":"fold","var":"i","from":"1","to":"n","start":"0","op":"add","term":"1"},"examples":[{"args":[78],"value":78},{"args":[90],"value":90}]}]}').
rw_task(greet, 'greet(s: string) -> string: hi and the name.',
    '{"functions":[{"name":"greet","params":[{"name":"s","type":"string"}],"result":"string","computation":{"kind":"formula","value":"\'hi \' + s"},"examples":[{"args":["ann"],"value":"hi ann"},{"args":[""],"value":"hi "}]}]}').
rw_task(joinall, 'joinall(xs: list(string)) -> string: all in one.',
    '{"functions":[{"name":"joinall","params":[{"name":"xs","type":"list(string)"}],"result":"string","computation":{"kind":"fold","var":"i","from":"0","to":"len(xs) - 1","start":"\'\'","op":"add","term":"xs[i]"},"examples":[{"args":[["a","b"]],"value":"ab"},{"args":[[]],"value":""}]}]}').
rw_task(narrow, 'narrow(a: int, s: string) -> int: a and the length of s.',
    '{"functions":[{"name":"narrow","params":[{"name":"a","type":"int","min":-1500,"max":-1200},{"name":"s","type":"string","min":5,"max":9}],"result":"int","computation":{"kind":"formula","value":"a + len(s)"},"examples":[{"args":[-1300,"abcde"],"value":-1295},{"args":[-1500,"abcdefghi"],"value":-1491}]}]}').
rw_task(far, 'far(a: int) -> int: how far a is above 9223372036854775000.',
    '{"functions":[{"name":"far","params":[{"name":"a","type":"int","min":9223372036854775000,"max":9223372036854775807}],"result":"int","computation":{"kind":"formula","value":"a - 9223372036854775000"},"examples":[{"args":[9223372036854775000],"value":0},{"args":[9223372036854775100],"value":100}]}]}').
rw_task(answer, 'answer() -> int: forty-two.',
    '{"functions":[{"name":"answer","params":[],"result":"int","computation":{"kind":"formula","value":"6 * 7"},"examples":[{"args":[],"value":42},{"args":[],"value":42}]}]}').

%% rw_run(+Function, +Out, +Options, -Pass): a prompt run.
rw_run(F, Out, Options, Pass) :-
    rw_task(F, Prompt, Sheet),
    append(Options, [out(Out), method(plan), name(F), repairs(0), sheets(Sheet),
                     history_file(off), cache(off)], All),
    answer(workflow_prompt_run(Prompt, All, wp_report(Pass0, _, _, _, _, _)), Pass0, Pass).

rw_task_json(F, json([prompt-Prompt, name-F, method-plan, repairs-0, targets-[python], sheets-SheetJ])) :-
    rw_task(F, Prompt, Sheet), json_parse(Sheet, SheetJ).

%% rw_bundle(+Functions, +Out, +Options, -Pass); rw_tasks/4 takes the tasks themselves.
rw_bundle(Fs, Out, Options, Pass) :-
    findall(J, ( member(F, Fs), rw_task_json(F, J) ), Tasks), rw_tasks(Tasks, Out, Options, Pass).
rw_tasks(Tasks, Out, Options, Pass) :-
    append(Options, [out(Out), history_file(off), cache(off)], All),
    answer(workflow_bundle_run(json([tasks-Tasks]), All, wp_report(Pass0, _, _, _, _, _)), Pass0, Pass).

%% rw_repo(-Dir): a git repository of two files and one commit.
rw_repo(Dir) :-
    rw_sh('mkdir -p ~w/src && cd ~w && git init -q . && git config user.name rw && git config user.email rw@example.invalid', [Dir, Dir]),
    rw_in(Dir, 'README.md', Readme), rw_write(Readme, 'initial\n'),
    rw_in(Dir, 'src/other.py', Other), rw_write(Other, 'def helper():\n    return 7\n'),
    rw_commit(Dir, initial).
rw_commit(Dir, Message) :- rw_sh('cd ~w && git add -A && git commit -q -m ~w', [Dir, Message]).

%% A test of double.py, in the directory where it runs or in its src. A test
%% that calls nothing of the change, as `true', is no oracle for it.
rw_gate('PYTHONPATH=src:. python3 -B -c "import double; assert double.double(4) == 8"').

%% rw_fields(+Base, +Fields, -All): Fields stand in the place of Base's own.
rw_fields(Base, Fields, All) :-
    findall(K-V, ( member(K-V, Base), \+ memberchk(K-_, Fields) ), Rest), append(Fields, Rest, All).

%% rw_spec(+Repo, +Fields, -Spec): a repository task that adds src/double.py;
%% Fields stand in the place of its own.
rw_spec(Repo, Fields, json(All)) :-
    rw_task_json(double, json(Task)), rw_gate(Gate),
    append([id-'T-1', objective-'add double', repo-Repo, write_dir-Repo,
            paths-json([python-'src/double.py']), test_cmd-Gate, acceptance-['true']], Task, Base),
    rw_fields(Base, Fields, All).

rw_repo_task(Spec, Out, Pass) :- rw_repo_task(Spec, Out, off, Pass).
rw_repo_task(Spec, Out, History, Pass) :-
    answer(workflow_repo_task_run(Spec, [out(Out), history_file(History), cache(off)],
                                  wp_report(Pass0, _, _, _, _, _)), Pass0, Pass).

%% rw_apply(+Run, +Repo, +Fields, +Out, -Pass): apply the patch of a run.
rw_apply(Run, Repo, Fields, Out, Pass) :-
    rw_gate(Gate), rw_fields([run-Run, repo-Repo, test_cmd-Gate], Fields, Spec),
    answer(workflow_patch_apply(json(Spec), [out(Out), history_file(off)],
                                wp_report(Pass0, _, _, _, _, _)), Pass0, Pass).

%% rw_batch(+Runs, +Repo, +Fields, +Out, -Pass): apply the patches of several runs as one.
rw_batch(Runs, Repo, Fields, Out, Pass) :-
    rw_gate(Gate), rw_fields([runs-Runs, repo-Repo, test_cmd-Gate], Fields, Spec),
    answer(workflow_patch_batch_run(json(Spec), [out(Out), history_file(off)],
                                    wp_report(Pass0, _, _, _, _, _)), Pass0, Pass).

rw_prompt_task(F, json([kind-prompt|Ps])) :- rw_task_json(F, json(Ps)).
rw_campaign(Tasks, Fields, Out, Pass) :-
    append([name-c, tasks-Tasks], Fields, Spec),
    answer(workflow_campaign_run(json(Spec), [out(Out), history_file(off)],
                                 wp_report(Pass0, _, _, _, _, _)), Pass0, Pass).

%% ---- the two reviews ---------------------------------------------------------------

%% rw_verdict(+Dir, -Verdict): accepted, or rejected(Names of the checks that failed).
rw_verdict(Dir, Verdict) :- rw_out('closure.json', File), rw_review(Dir, [out_file(File)], Verdict, _).
rw_review(Dir, Options, Verdict, Checks) :-
    answer(workflow_review_run(Dir, Options, wp_report(_, Q0, _, _, _, _)), Q0, Q),
    (   Q = json(_)
    ->  wp_json_get(Q, verdict, none, V), wp_json_get(Q, checks, [], Checks),
        findall(N, ( member(C, Checks), wp_json_get(C, pass, none, @(false)), wp_json_get(C, name, none, N) ), Names),
        ( V == accepted, Names == [] -> Verdict = accepted ; Verdict =.. [V, Names] )
    ;   Verdict = Q, Checks = []
    ).

%% rw_refused(+Dir, +Check, -Got): `refused' where that check refuses the run.
rw_refused(Dir, Check, Got) :-
    rw_verdict(Dir, Verdict),
    ( Verdict = rejected(Names), memberchk(Check, Names) -> Got = refused ; Got = Verdict ).

%% rw_said(+Dir, +Check, +Words, -Got): the verdict, and whether the detail of
%% Check holds Words.
rw_said(Dir, Check, Words, Verdict-Said) :-
    rw_out('closure.json', File), rw_review(Dir, [out_file(File)], Verdict, Checks),
    (   member(C, Checks), wp_json_get(C, name, none, Check), wp_json_get(C, detail, '', D),
        sub_atom(D, _, _, _, Words)
    ->  Said = said ; Said = silent ).

%% rw_status(+Dir, -Status): the status of the semantic review and whether it passes.
rw_status(Dir, Status) :- rw_status(Dir, [], Status, _).
rw_status(Dir, Options, Status) :- rw_status(Dir, Options, Status, _).
rw_status(Dir, Options, Status, Probes) :-
    rw_out('semantic.json', File),
    rw_semantic(Dir, [out_file(File)|Options], Status, Probes).
rw_semantic(Dir, Options, Status, Probes) :-
    answer(workflow_semantic_review_run(Dir, Options, wp_report(Pass, Q0, _, _, _, _)), Pass-Q0, Got),
    (   Got = P-Q, Q = json(_)
    ->  wp_json_get(Q, status, none, S), Status = S-P, wp_json_get(Q, probes, json([]), Probes)
    ;   Status = Got, Probes = json([])
    ).

%% rw_semantic_said(+Words, -Said): whether a detail or a risk of the last
%% semantic review of rw_status holds Words.
rw_semantic_said(Words, Said) :-
    rw_out('semantic.json', File), rw_json(File, J), rw_get([checks], J, Checks), rw_get([unresolved_risks], J, Risks),
    findall(D, ( member(C, Checks), wp_json_get(C, detail, '', D) ), Ds), append(Ds, Risks, Texts),
    ( member(T, Texts), sub_atom(T, _, _, _, Words) -> Said = said ; Said = silent ).
%% A field of that review.
rw_semantic_field(Key, V) :- rw_out('semantic.json', File), rw_json_get(File, [Key], V).

rw_probe(Probes, Key, V) :- ( Probes = json(_) -> wp_json_get(Probes, Key, none, V) ; V = none ).
rw_calls(Probes, Calls) :- rw_probe(Probes, calls, C), ( is_list(C) -> Calls = C ; Calls = [] ).
%% Whether the probes have a call, and each expected outcome is a value.
rw_all_values(Probes, All) :-
    rw_calls(Probes, Calls),
    (   Calls \== [], \+ ( member(C, Calls), wp_json_get(C, expected, '', E), \+ sub_atom(E, 0, _, _, 'value(') )
    ->  All = values ; All = Calls ).
rw_target_rows(Probes, Rows) :-
    rw_probe(Probes, targets, Ts),
    ( is_list(Ts) -> findall(T-P, ( member(R, Ts), wp_json_get(R, target, '', T), wp_json_get(R, pass, '', P) ), Rows) ; Rows = [] ).

%% ---- semantic review: the targets --------------------------------------------------

%% A target that crashes, does not compile or is gone answers no probe. That
%% is a wrong, and never silence. The run is the same one by every name.
rw_targets :-
    section('semantic review: every target answers'),
    rw_dir(targets, D), rw_in(D, run, Run), rw_in(D, ws, Ws),
    rw_run(double, Run, [write_dir(Ws), targets([python, c]),
                         test_cmd('python3 -B -c "import double; assert double.double(4) == 8"')], P1),
    rw_status(Run, S1),
    check('a right run with a passing test is adversarially_reviewed', P1-S1, true-(adversarially_reviewed-true)),
    atom_concat(Run, '/', Slash), rw_status(Slash, S2),
    check('the same run named with a slash at its end', S2, S1),
    rw_relative(Run, Relative), rw_status(Relative, S3),
    check('the same run named by a relative path', S3, S1),
    rw_in(D, copy, Copy), rw_copy(Run, Copy), rw_status(Copy, S4),
    check('a copy of the run', S4, S1),
    % by the command, which sends the messages of compiler and interpreter away
    rw_in(Run, 'double.py', Py), rw_text(Py, PyText), rw_write(Py, 'this is no Python (\n'),
    rw_semantic_command(Run, T5, X5), rw_line(T5, 'status: ', L5),
    check('a Python target that is no program: the command refuses the run', L5-X5, rejected-1),
    rw_out('command.json', Out5), rw_json_get(Out5, [probes], Probes5), rw_target_rows(Probes5, Rows5),
    check('the row of each target says how it did', Rows5, [python-(@(false)), c-(@(true))]),
    rw_write(Py, PyText), rw_in(Run, 'double.c', C), rw_text(C, CText), rw_write(C, 'this is no C;\n'),
    rw_semantic_command(Run, T6, X6), rw_line(T6, 'status: ', L6),
    check('a C target that does not compile: the command refuses the run', L6-X6, rejected-1),
    rw_sh('rm ~w', [C]), rw_status(Run, [], S7, Probes7), rw_target_rows(Probes7, Rows7),
    check('a target that is gone refuses the run, and has its row', S7-Rows7,
          (rejected-false)-[python-(@(true)), c-(@(false))]),
    rw_write(C, CText), rw_status(Run, S8),
    check('with its own files back the run is as before', S8, S1),
    % the user's test does not see it, and the run's own copy is right
    rw_in(Ws, 'double.py', File9), rw_replace(File9, 'n * 2', 'n * 3 - 4'),
    rw_status(Run, [], S9, Probes9), rw_target_rows(Probes9, Rows9), rw_semantic_said(File9, Said9),
    check('a delivered file that answers other things than the run\'s own copy is refused, by its name', S9-Rows9-Said9,
          (rejected-false)-[python-(@(false)), c-(@(true))]-said).

%% The command, its output and its exit status; the review goes to command.json.
rw_semantic_command(Run, Text, Exit) :-
    rw_out('command.json', File),
    format(atom(Args), '-s coding/workflow/bugyguard_semantic.pl -- --run ~w --out ~w 2>/dev/null', [Run, File]),
    cocolog_run(Args, Text, Exit).
rw_line(Text, Key, Value) :-
    atomic_list_concat(Lines, '\n', Text),
    ( member(L, Lines), atom_concat(Key, V, L) -> Value = V ; Value = none ).

%% Every function of the program is probed: the task's own one, and the helper
%% that stands before it. The task's own one is named as the review's function.
rw_functions :-
    section('semantic review: each function of the program'),
    rw_dir(functions, D), rw_in(D, run, Run), rw_in(D, ws, Ws),
    rw_run(sum_sq, Run, [write_dir(Ws), targets([python]),
                         test_cmd('python3 -B -c "import sum_sq as s; assert s.sum_sq(3, 4) == 25"')], P1),
    rw_status(Run, [], S1, Probes1), rw_probe(Probes1, function, F1),
    check('a program of two functions: the task\'s own one is probed', P1-S1-F1,
          true-(adversarially_reviewed-true)-sum_sq),
    rw_in(Run, 'sum_sq.py', File3), rw_text(File3, Text3),
    forall(member(Dir, [Run, Ws]),
           ( rw_in(Dir, 'sum_sq.py', File), rw_replace(File, 'sq(a) + sq(b)', 'a * a + b * b'), rw_replace(File, 'n * n', 'n * n + 1') )),
    rw_status(Run, S3),
    check('a helper that answers wrong, where the task\'s function does without it, is refused', S3, rejected-false),
    forall(member(Dir, [Run, Ws]), ( rw_in(Dir, 'sum_sq.py', File), rw_write(File, Text3) )),
    forall(member(Dir, [Run, Ws]),
           ( rw_in(Dir, 'sum_sq.py', File), rw_text(File, T), atomic_list_concat([Head|_], 'def sum_sq', T),
             atom_concat(Head, 'def sum_sq(a, b):\n    return 25\n', T1), rw_write(File, T1) )),
    rw_status(Run, S2),
    check('a target that answers 25 to everything is refused', S2, rejected-false),
    rw_in(D, run4, Run4), rw_in(D, ws4, Ws4),
    rw_run(maths, Run4, [write_dir(Ws4), targets([python]), test_cmd('python3 -B -c "import maths; assert maths.sum_sq(3, 4) == 25"')], P4),
    rw_status(Run4, S4),
    check('a program whose name is no function of it', P4-S4, true-(adversarially_reviewed-true)),
    forall(member(Dir, [Run4, Ws4]), ( rw_in(Dir, 'maths.py', File), rw_replace(File, '_i(sq(a) + sq(b))', '25') )),
    rw_status(Run4, S5),
    check('its first function answers 25 to everything: refused', S5, rejected-false).

%% The probes move every parameter inside its range, and are no inputs of the
%% run. An input for which the program has no outcome proves nothing.
rw_inputs :-
    section('semantic review: new inputs'),
    rw_dir(inputs, D), rw_in(D, run1, Run1), rw_in(D, ws1, Ws1),
    rw_run(triangle, Run1, [write_dir(Ws1), targets([python]),
                            test_cmd('python3 -B -c "import triangle as t; assert t.triangle(3, 4, 5) == 3"')], P1),
    rw_status(Run1, [], S1, Probes1), rw_calls(Probes1, Calls1),
    check('a right run of three parameters', P1-S1, true-(adversarially_reviewed-true)),
    findall(N, ( member(I, [0, 1, 2]), findall(A, ( member(C, Calls1), wp_json_get(C, args, [], As), nth0(I, As, A) ), Vs),
                 sort(Vs, Distinct), length(Distinct, N) ), Ns1),
    ( Ns1 = [N1, N2, N3], N1 > 3, N2 > 3, N3 > 3 -> Moving = all ; Moving = Ns1 ),
    check('each parameter takes several values', Moving, all),
    rw_all_values(Probes1, Values1),
    check('every probe is inside the ranges', Values1, values),
    rw_in(Run1, 'execution.json', Exec1), rw_json(Exec1, ExecJ1), wp_json_get(ExecJ1, inputs, [], Ran1),
    length(Ran1, NRan1), wp_json_get(ExecJ1, calls, none, NCalls1),
    findall(T, ( member(C, Calls1), wp_json_get(C, args, [], As), format(atom(T), '~q', [call(triangle, As)]),
                 memberchk(T, Ran1) ), Again1),
    check('the run records its inputs, and no probe is one of them', NRan1-Again1, NCalls1-[]),
    rw_in(D, foreign, Foreign1), rw_copy(Run1, Foreign1), rw_in(Foreign1, 'execution.json', Exec1b),
    rw_json_set(Exec1b, [inputs], ['call(double,[2])']), rw_status(Foreign1, S1b),
    check('with the inputs of another program no probe is known to be new', S1b, externally_verified-true),
    forall(member(Dir, [Run1, Ws1]),
           ( rw_in(Dir, 'triangle.py', File), rw_text(File, T), atomic_list_concat([Head|_], 'def triangle', T),
             atom_concat(Head, 'def triangle(a, b, c):\n    if min(a, b, c) < -1000000 or max(a, b, c) > 1000000:\n        raise ProgramError(\'out_of_range\')\n    return 3\n', T1),
             rw_write(File, T1) )),
    rw_status(Run1, S2),
    check('a target that answers 3 inside the ranges is refused', S2, rejected-false),
    rw_in(D, run3, Run3), rw_in(D, ws3, Ws3),
    rw_run(both, Run3, [write_dir(Ws3), targets([python]), test_cmd('python3 -B -c "import both; assert both.both(True, True)"')], P3),
    rw_status(Run3, [], S3, Probes3), rw_probe(Probes3, new_inputs, New3),
    check('two bools have no new input: externally_verified alone', P3-S3-New3, true-(externally_verified-true)-0),
    % the end of this range has no outcome: the run does not ask for its edges
    rw_in(D, run4, Run4), rw_run(square, Run4, [targets([c]), check_edges(false), edge_limit(0)], P4),
    rw_status(Run4, [probe_limit(10)], S4, Probes4), rw_probe(Probes4, new_inputs, New4),
    rw_probe(Probes4, call_count, N4),
    ( integer(N4), N4 > 0, N4 < 10 -> Some4 = some ; Some4 = N4 ),
    check('inputs with no outcome in the step limit are left out', P4-S4-Some4, true-(consistent_only-true)-some),
    check('and not counted as new inputs that agree', New4, N4),
    % The range of this run goes up in the program and in the source alike: a
    % run of that size takes longer. Every input now needs more than 100000 steps.
    rw_in(D, run5, Run5), rw_run(count_up, Run5, [targets([c])], P5),
    rw_in(Run5, 'formal_representation.json', F5), rw_in(Run5, 'count_up.c', C5),
    rw_replace(F5, 'int(77)', 'int(110000)'), rw_replace(F5, 'int(177)', 'int(110004)'),
    rw_replace(C5, 'n < 77', 'n < 110000'), rw_replace(C5, 'n > 177', 'n > 110004'),
    rw_status(Run5, [probe_limit(1)], S5),
    check('a slow program is probed all the same, and not refused for it', P5-S5, true-(consistent_only-true)).

%% A probe outside a range has no value and proves nothing. The review has
%% draws of its own: the random numbers of the process (the endpoint's server
%% runs reviews too) go on as if there was none.
rw_ranges :-
    section('semantic review: inputs inside the ranges'),
    rw_dir(ranges, D), rw_in(D, run1, Run1), rw_run(narrow, Run1, [targets([python])], P1),
    rw_status(Run1, [], S1, Probes1), rw_all_values(Probes1, V1),
    check('a narrow range below zero, and a string of 5 to 9 letters', P1-S1-V1, true-(consistent_only-true)-values),
    rw_in(D, run2, Run2), rw_run(far, Run2, [targets([python])], P2), rw_status(Run2, [], S2, Probes2),
    rw_all_values(Probes2, V2),
    check('a range at the end of the integers', P2-S2-V2, true-(consistent_only-true)-values),
    set_random(seed(7)), A1 is random(1000000), A2 is random(1000000),
    set_random(seed(7)), B1 is random(1000000), rw_status(Run1, S3), B2 is random(1000000),
    check('a review between two random numbers of the process changes neither', S3-[B1, B2], S1-[A1, A2]).

rw_strings :-
    section('semantic review: strings'),
    rw_dir(strings, D), rw_in(D, run1, Run1), rw_in(D, ws1, Ws1),
    rw_run(greet, Run1, [write_dir(Ws1), targets([python, c, cocolog]),
                         test_cmd('python3 -B -c "import greet; assert greet.greet(\'ann\') == \'hi ann\'"')], P1),
    rw_status(Run1, [], S1, Probes1), rw_all_values(Probes1, V1),
    check('a right run with a string constant and a string parameter', P1-S1-V1, true-(adversarially_reviewed-true)-values),
    rw_probe(Probes1, new_inputs, New1), ( integer(New1), New1 > 5 -> Many1 = many ; Many1 = New1 ),
    check('many strings are new to it', Many1, many),
    rw_in(D, run2, Run2), rw_run(joinall, Run2, [targets([python])], P2),
    rw_status(Run2, [], S2, Probes2), rw_all_values(Probes2, V2),
    check('a right run with a list of strings', P2-S2-V2, true-(consistent_only-true)-values).

%% ---- semantic review: runs that failed, and the commands it runs -------------------

%% A run that failed has put the old files back, or never wrote its own: its
%% test over the workspace says nothing of it.
rw_failed_runs :-
    section('semantic review: a run that failed itself'),
    rw_dir(failed, D),
    Old = 'def helper():\n    return 7\n\ndef double(n):\n    return n + n\n',
    Test = 'python3 -B -c "import double; assert double.double(4) == 8 and double.helper() == 7"',
    rw_in(D, ws1, Ws1), make_directory(Ws1), rw_in(Ws1, 'double.py', Py1), rw_write(Py1, Old),
    rw_in(D, run1, Run1),
    rw_run(double, Run1, [write_dir(Ws1), targets([python]), replace(true), rollback_on_failure(true), test_cmd(Test)], P1),
    rw_text(Py1, Back1), ( Back1 == Old -> Is1 = old ; Is1 = new ),
    check('a run that breaks the user\'s test fails and is rolled back', P1-Is1, false-old),
    rw_status(Run1, S1),
    check('the rolled-back run is refused, though its test passes over the old file', S1, rejected-false),
    rw_semantic_field(independent_oracle, Oracle1), rw_semantic_said('the run itself did not pass', Said1),
    check('and no oracle stands for it', Oracle1-Said1, (@(false))-said),
    rw_in(D, bare, Bare1), rw_copy(Run1, Bare1), rw_sh('rm ~w/report.json ~w/tests.json', [Bare1, Bare1]), rw_status(Bare1, S1b),
    check('nor is it a run that passed where its report.json and its tests.json are gone', S1b, rejected-false),
    rw_in(D, ws2, Ws2), make_directory(Ws2), rw_in(Ws2, 'double.py', Py2), rw_write(Py2, Old), rw_in(D, run2, Run2),
    rw_run(double, Run2, [write_dir(Ws2), targets([python]), test_cmd(Test)], P2), rw_status(Run2, S2),
    check('a run that met a workspace conflict is refused', P2-S2, false-(rejected-false)),
    rw_seal(Run2, V2-Sealed2), rw_own_review(Run2, V2b), ( V2b == V2, V2 = rejected(_) -> Same2 = same ; Same2 = V2-V2b ),
    check('a run that failed can be sealed as it is', Sealed2-Same2, (@(true))-same),
    rw_in(D, repo, Repo), rw_repo(Repo), rw_in(Repo, 'src/double.py', Py3), rw_write(Py3, Old), rw_commit(Repo, old),
    rw_spec(Repo, [dry_run-(@(false)), replace-(@(true)), commit_message-'new double',
                   test_cmd-'PYTHONPATH=src python3 -B -c "import double; assert double.double(3) == 6"',
                   acceptance-['PYTHONPATH=src python3 -B -c "import double; assert double.helper() == 7"']], Spec3),
    rw_in(D, task, Task3), rw_repo_task(Spec3, Task3, P3), rw_status(Task3, S3),
    check('a repository task that was rolled back is refused', P3-S3, false-(rejected-false)).

%% A command is run only where the closure of the run records the same one,
%% with the time that the run gave it.
rw_commands :-
    section('semantic review: the commands that it runs'),
    rw_dir(commands, D), rw_in(D, ran, Ran), format(atom(Touch), 'touch ~w', [Ran]),
    rw_in(D, run1, Run1), rw_in(D, ws1, Ws1),
    rw_run(double, Run1, [write_dir(Ws1), targets([python]), test_cmd(true)], P1),
    rw_in(Run1, 'tests.json', Tests1), rw_json_set(Tests1, [command], Touch), rw_status(Run1, S1), rw_there(Ran, R1),
    check('another command in tests.json is not run, and refuses the run', P1-S1-R1, true-(rejected-false)-missing),
    rw_sh('rm -f ~w', [Ran]),
    rw_in(D, bundle, Bundle), rw_in(D, ws2, Ws2),
    rw_gate(Gate2), rw_bundle([double, both], Bundle, [write_dir(Ws2), test_cmd(Gate2)], P2),
    rw_status(Bundle, S2),
    check('a right bundle is verified by its own test', P2-S2, true-(externally_verified-true)),
    rw_in(Bundle, 'tests.json', Tests2), rw_json_set(Tests2, [command], Touch), rw_status(Bundle, S3),
    rw_there(Ran, R3),
    check('another command in a bundle\'s tests.json is not run', S3-R3, (rejected-false)-missing),
    rw_json_set(Tests2, [command], Gate2), rw_json_set(Tests2, [timeout_ms], 7200000), rw_status(Bundle, S3b),
    check('nor is its own command run with another time', S3b, rejected-false),
    rw_sh('rm -f ~w', [Ran]),
    rw_in(D, repo, Repo), rw_repo(Repo),
    rw_spec(Repo, [], Spec4), rw_in(D, task4, Task4), rw_repo_task(Spec4, Task4, P4), rw_status(Task4, S4),
    check('a right repository task is verified by its own checks', P4-S4, true-(externally_verified-true)),
    rw_spec(Repo, [acceptance-[Touch]], Spec5), rw_in(D, task5, Task5), rw_repo_task(Spec5, Task5, P5),
    rw_sh('rm -f ~w && cp ~w/acceptance.json ~w/acceptance.json', [Ran, Task5, Task4]), rw_status(Task4, S5),
    rw_there(Ran, R5),
    check('the acceptance matrix of another task is not run', P5-S5-R5, true-(rejected-false)-missing),
    rw_in(D, apply, Apply), rw_apply(Run1, Repo, [review_source-(@(false)), acceptance-['true']], Apply, P6),
    rw_status(Apply, S6),
    check('a right apply is verified by its own checks', P6-S6, true-(externally_verified-true)),
    rw_in(D, changed, Changed), rw_copy(Apply, Changed), rw_both(Changed, 'tests.json', [command], [test, command], Touch),
    rw_status(Changed, S6b), rw_there(Ran, R6b),
    check('an apply whose tests.json and report.json name another test than its apply.json', S6b-R6b, (rejected-false)-missing),
    rw_sh('rm -f ~w', [Ran]),
    rw_in(Apply, 'acceptance.json', Acc7), rw_json_set(Acc7, [checks, 1, command], Touch), rw_status(Apply, S7),
    rw_there(Ran, R7),
    check('another command in an apply\'s acceptance matrix is not run', S7-R7, (rejected-false)-missing),
    % quick in the run, and slow from the moment that the file is there
    rw_in(D, slow, Slow), format(atom(Cmd8), 'if [ -e ~w ]; then sleep 8; fi', [Slow]),
    rw_in(D, run8, Run8), rw_in(D, ws8, Ws8),
    rw_run(double, Run8, [write_dir(Ws8), targets([python]), test_cmd(Cmd8), test_timeout(3000)], P8),
    rw_write(Slow, 'x'), rw_status(Run8, S8),
    check('the test gets the time that the run gave it, and no more', P8-S8, true-(rejected-false)).

%% A gate that passes is an oracle where it gives another result without the
%% run's change. It is asked in a copy, so the copy must be able to run it.
rw_oracles :-
    section('semantic review: a gate that tests the change'),
    rw_dir(oracles, D), rw_in(D, repo, Repo), rw_repo(Repo),
    % the first check builds what the second one runs, and passes without the change too
    rw_spec(Repo, [paths-json([python-'m\u00f3dulo/double.py']), dry_run-(@(false)), commit_message-add,
                   test_cmd-'mkdir -p out && cat src/other.py m*/double.py > out/built.py 2>/dev/null || true',
                   acceptance-['cd out && python3 -B -c "import built; assert built.double(4) == 8"']], Spec1),
    rw_in(D, task, Task), rw_repo_task(Spec1, Task, P1), rw_verdict(Task, V1), rw_status(Task, S1),
    check('a repository task that commits a path with a letter past ASCII', P1-V1, true-accepted),
    check('its checks build on each other: verified', S1, externally_verified-true),
    rw_in(D, bundle, Bundle),
    rw_bundle([double, both], Bundle, [test_cmd('PYTHONPATH=tasks/task-1 python3 -B -c "import double; assert double.double(4) == 8"')], P2),
    rw_status(Bundle, S2),
    check('a bundle with no workspace, verified by its own test', P2-S2, true-(externally_verified-true)),
    % two functions in one file that was not there
    rw_in(D, ws3, Ws3), rw_in(D, util, Util),
    findall(json([embed-(@(true)), paths-json([python-'util.py'])|Ps]), ( member(F, [double, both]), rw_task_json(F, json(Ps)) ), Tasks3),
    answer(workflow_bundle_run(json([tasks-Tasks3]), [out(Util), write_dir(Ws3), history_file(off), cache(off),
                                                      test_cmd('python3 -B -c "import util; assert util.double(3) == 6 and util.both(True, True)"')],
                               wp_report(Pass3, _, _, _, _, _)), Pass3, P3),
    rw_verdict(Util, V3), rw_status(Util, S3),
    check('two functions embedded in one new file, by both reviews', P3-V3-S3, true-accepted-(externally_verified-true)),
    % the same run again finds its file as it would write it
    rw_in(D, ws4, Ws4), rw_gate(Gate4), Options4 = [write_dir(Ws4), targets([python]), test_cmd(Gate4)],
    rw_in(D, run4, Run4), rw_run(double, Run4, Options4, P4), rw_in(D, run5, Run5), rw_run(double, Run5, Options4, P5),
    rw_status(Run5, S5), rw_semantic_said('the run changed no file', Said5),
    check('a run that changed nothing: its test is no oracle, and the review says why', P4-P5-S5-Said5, true-true-(consistent_only-true)-said),
    rw_in(D, repo6, Repo6), rw_repo(Repo6),
    rw_spec(Repo6, [write_dir-src, paths-json([python-'src/double.py']), test_cmd-'PYTHONPATH=src python3 -B -c "import double; assert double.double(4) == 8"', acceptance-[]], Spec6),
    rw_in(D, inner, Inner), rw_repo_task(Spec6, Inner, P6), rw_status(Inner, S6),
    check('a file whose name in the patch begins with the directory of the run, as src/src has it', P6-S6, true-(externally_verified-true)).

%% Whatever it is given, the semantic review has a result.
rw_results :-
    section('semantic review: always a result'),
    rw_dir(results, D), rw_in(D, run1, Run1), rw_run(answer, Run1, [targets([python])], P1),
    rw_status(Run1, [], S1, Probes1), rw_calls(Probes1, Calls1),
    findall(E, ( member(C, Calls1), wp_json_get(C, expected, '', E) ), Es1),
    check('a function with no parameter is probed once', P1-S1-Es1, true-(consistent_only-true)-['value(42)']),
    answer(call_with_inference_limit(rw_status(Run1, [probe_limit(1000000000000)], S1a), 20000000, Ended1a), S1a-Ended1a, G1a),
    ( G1a = (consistent_only-true)-In1a, In1a \== inference_limit_exceeded -> Is1a = ends ; Is1a = G1a ),
    check('a number of probes past all sense: the review ends', Is1a, ends),
    rw_in(D, none, None1), rw_copy(Run1, None1), rw_sh('rm ~w/answer.py', [None1]),
    rw_status(None1, S1b), rw_semantic_field(independent_execution, Exec1),
    check('a run whose one target is gone: refused, and the review says that it ran nothing', S1b-Exec1, (rejected-false)-(@(false))),
    rw_in(D, list, List1), rw_copy(Run1, List1), rw_in(List1, 'report.json', Report1), rw_write(Report1, '[1, 2]\n'),
    rw_status(List1, S1c),
    check('a report.json that holds no object: refused, and not without a word', S1c, rejected-false),
    rw_in(Run1, 'answer.py/no/review.json', Out1),
    forall(member(Name-Goal, [closure-workflow_review_run(Run1, [out_file(Out1)], _), semantic-workflow_semantic_review_run(Run1, [out_file(Out1)], _)]),
           ( written(Goal, done, W1), ( sub_atom(W1, _, _, _, 'cannot be written to') -> G1 = said ; G1 = W1 ),
             format(atom(L1), 'the ~w review says that it cannot write its file', [Name]), check(L1, G1, said) )),
    rw_in(D, run2, Run2), rw_task(double, Prompt, _),
    workflow_prompt_run(Prompt, [out(Run2), method(plan), name(double), repairs(0), sheets('{"functions":[]}'),
                                 history_file(off), cache(off)], wp_report(P2, _, _, _, _, _)),
    rw_semantic(Run2, [], S2, _), rw_in(Run2, 'semantic_review.json', File2), rw_there(File2, There2),
    rw_json_get(File2, [target_kind], Kind2),
    check('a run whose planning failed is refused, in writing, as the prompt run that it is', P2-S2-There2-Kind2,
          false-(rejected-false)-there-prompt),
    rw_in(D, nosuch, None3), rw_semantic_command(None3, T3, X3), rw_line(T3, 'status: ', L3),
    check('a directory that is not there: the command says not_verified', L3-X3, not_verified-1),
    rw_in(Run1, 'formal_representation.json', F4), rw_json_set(F4, [program], 'program('),
    rw_semantic_command(Run1, T4, X4), rw_line(T4, 'status: ', L4),
    check('a program that cannot be read: the command says rejected', L4-X4, rejected-1).

%% ---- closure review: the sources ---------------------------------------------------

%% Each source is what the writer makes of the formal program, in the run's
%% directory and in the workspace. One change at a time.
rw_sources :-
    section('closure review: the sources are the program\'s'),
    rw_dir(sources, D), rw_in(D, run1, Run1), rw_run(double, Run1, [targets([python, c, cocolog])], P1),
    rw_verdict(Run1, V1),
    check('a right run with no workspace', P1-V1, true-accepted),
    rw_in(D, gone, Gone), rw_copy(Run1, Gone), rw_in(Gone, 'double.c', C1), rw_write(C1, ''),
    rw_refused(Gone, transformations_artifact, G1),
    check('an emptied C source', G1, refused),
    rw_in(D, other, Other), rw_copy(Run1, Other), rw_in(Other, 'double.py', Py2), rw_replace(Py2, 'n * 2', 'n * 3'),
    rw_refused(Other, transformations_artifact, G2),
    check('a Python source that computes something else', G2, refused),
    rw_in(D, formal, Formal), rw_copy(Run1, Formal), rw_in(Formal, 'formal_representation.json', F3),
    rw_replace(F3, 'int(2)', 'int(3)'), rw_said(Formal, transformations_artifact, 'formal_representation.json', V3),
    check('another formal program, by its name', V3, rejected([transformations_artifact])-said),
    rw_in(D, run4, Run4), rw_in(D, ws4, Ws4), rw_run(double, Run4, [write_dir(Ws4), targets([python])], P4),
    rw_verdict(Run4, V4),
    check('a right run with a workspace', P4-V4, true-accepted),
    forall(member(Dir, [Run4, Ws4]), ( rw_in(Dir, 'double.py', File), rw_replace(File, 'n * 2', 'n * 3') )),
    rw_refused(Run4, transformations_artifact, G4),
    check('the same wrong code in the run and in the workspace', G4, refused),
    rw_in(D, run5, Run5), rw_in(D, ws5, Ws5), make_directory(Ws5), rw_in(Ws5, 'double.py', Py5),
    rw_write(Py5, '# user code\ndef helper():\n    return 7\n'),
    rw_run(double, Run5, [write_dir(Ws5), targets([python]), embed(true)], P5), rw_verdict(Run5, V5),
    check('a right run that embeds its block in the user\'s file', P5-V5, true-accepted),
    rw_write(Py5, '# bugyguard:begin double\n# bugyguard:end double\n'),
    rw_refused(Run5, transformations_artifact, G5),
    check('an emptied block', G5, refused),
    rw_in(D, run6, Run6), rw_in(D, ws6, Ws6),
    rw_run(greet, Run6, [write_dir(Ws6), targets([python, c, cocolog])], P6), rw_verdict(Run6, V6),
    check('a right run with a string constant', P6-V6, true-accepted).

%% ---- closure review: seals, patches, commits, applies ------------------------------

%% A change that the manifest shows is never sealed over, and a manifest that
%% is gone is missed.
rw_seals :-
    section('closure review: a sealed run'),
    rw_dir(seals, D), rw_in(D, run, Run), rw_in(D, ws, Ws),
    Options = [write_dir(Ws), targets([python]), test_cmd(true)],
    rw_run(double, Run, Options, P1), rw_seal(Run, S1),
    check('an accepted run is sealed', P1-S1, true-(accepted-(@(true)))),
    rw_in(D, copy, Copy), rw_copy(Run, Copy), rw_semantic(Copy, [], S2, _), rw_own_review(Copy, V2),
    check('a semantic review leaves a sealed run sealed and accepted', S2-V2, (consistent_only-true)-accepted),
    rw_in(D, ran, Ran), format(atom(Touch), 'touch ~w', [Ran]),
    rw_both(Copy, 'tests.json', [command], [quality, test, command], Touch), rw_semantic(Copy, [], S2b, _), rw_there(Ran, R2b),
    check('another command in both files of a sealed run is not run', S2b-R2b, (rejected-false)-missing),
    rw_in(Run, 'cache.json', File), rw_text(File, Text), atom_concat(Text, ' ', Changed), rw_write(File, Changed),
    rw_own_review(Run, V3),
    check('a changed file is refused by the manifest', V3, rejected([manifest_artifact])),
    rw_seal(Run, S4), rw_own_review(Run, V4),
    check('a refused run is not sealed again', S4-V4,
          (rejected([manifest_artifact])-(@(false)))-rejected([manifest_artifact])),
    rw_semantic(Run, [], S5, _), rw_own_review(Run, V5),
    check('the semantic review refuses it too, and seals nothing', S5-V5, (rejected-false)-rejected([manifest_artifact])),
    rw_run(double, Run, Options, P6), rw_own_review(Run, V6),
    check('a run made again in the directory is not held to the manifest of the one before', P6-V6, true-accepted),
    rw_seal(Run, S7), rw_sh('rm ~w/manifest.json', [Run]), rw_own_review(Run, V7), rw_semantic(Run, [], S7b, _),
    check('a sealed run whose manifest.json is gone is refused by both', S7-V7-S7b,
          (accepted-(@(true)))-rejected([manifest_artifact])-(rejected-false)),
    % a run that its own option seals
    rw_prompt_task(double, Task8), rw_in(D, campaign, Camp), rw_campaign([Task8], [manifest-(@(true))], Camp, P8),
    rw_verdict(Camp, V8), rw_sh('mv ~w/manifest.json ~w/kept.json', [Camp, D]),
    rw_refused(Camp, manifest_artifact, G8),
    check('a campaign misses its manifest too', P8-V8-G8, true-accepted-refused),
    rw_sh('mv ~w/kept.json ~w/manifest.json', [D, Camp]), rw_campaign([Task8], [], Camp, P9), rw_verdict(Camp, V9),
    check('and may be made again without one', P9-V9, true-accepted).

%% The review as the command makes it, with review.json in the run's directory.
rw_own_review(Dir, Verdict) :- rw_review(Dir, [], Verdict, _).
rw_seal(Dir, Verdict-Created) :-
    rw_out('closure.json', File), rw_review(Dir, [out_file(File)], Verdict, _),
    answer(workflow_review_run(Dir, [manifest(true)], wp_report(_, Q, _, _, _, _)), Q, Got),
    ( Got = json(_) -> wp_json_get(Got, manifest_created, none, Created) ; Created = Got ).

%% The patch that a user applies is the one that the run wrote.
rw_patches :-
    section('closure review: the patch of the run'),
    rw_dir(patches, D), rw_in(D, run, Run), rw_in(D, ws, Ws),
    rw_run(double, Run, [write_dir(Ws), targets([python])], P1), rw_in(Run, 'changes.patch', Patch),
    rw_text(Patch, Text),
    rw_replace(Patch, 'n * 2', 'n * 3'), rw_refused(Run, patch_artifact, G1),
    check('another digit in the patch, as many bytes', P1-G1, true-refused),
    rw_write(Patch, Text), rw_verdict(Run, V2),
    check('with its own patch back the run is accepted', V2, accepted),
    rw_both(Run, 'patch.json', [sha256], [quality, patch, sha256],
            '0000000000000000000000000000000000000000000000000000000000000000'),
    rw_refused(Run, patch_artifact, G3),
    check('a digest that is there must be the patch\'s', G3, refused).

%% The commit holds what the run wrote, in the place where the user's own
%% name of the directory leads.
rw_commits :-
    section('closure review: a run with a commit'),
    rw_dir(commits, D), rw_in(D, repo, Repo), rw_repo(Repo), rw_in(D, run, Run),
    rw_run(double, Run, [write_dir(Repo), targets([python]), commit_message('add double')], P1), rw_verdict(Run, V1),
    check('a right run with a commit', P1-V1, true-accepted),
    rw_in(Repo, 'double.py', Py), rw_text(Py, Text), rw_replace(Py, 'n * 2', 'n * 3'), rw_commit(Repo, other),
    rw_write(Py, Text),
    rw_verdict(Run, V2),
    check('a later commit of the user\'s is no matter of the run', V2, accepted),
    format(atom(HeadCmd), 'git -C ~w rev-parse HEAD', [Repo]), shell(HeadCmd, Head, _),
    rw_both(Run, 'git.json', [head_after], [quality, git, head_after], Head), rw_refused(Run, git_commit, G3),
    check('head_after names a commit with another content of the file', G3, refused),
    forall(member(Kind-Label, [relative-'a write directory named by a relative path', slash-'one with a slash at its end',
                               link-'one that leads through a symbolic link', letter-'a path with a letter past ASCII']),
           rw_commit_in(Kind, D, Label)),
    rw_in(D, letter, Run5), rw_in(Run5, 'git.json', Git5), rw_json_get(Git5, [files], Files5),
    append(Files5, ['nosuch.py'], More5),
    rw_both(Run5, 'git.json', [files], [quality, git, files], More5), rw_refused(Run5, git_commit, G5),
    check('a file that the commit does not hold', G5, refused),
    % the user goes on with the file after the run
    rw_in(D, repo6, Repo6), rw_repo(Repo6), rw_in(Repo6, 'lib.py', Lib), rw_write(Lib, 'def mine():\n    return 7\n'),
    rw_commit(Repo6, lib),
    rw_in(D, run6, Run6),
    rw_run(double, Run6, [write_dir(Repo6), targets([python]), embed(true), paths(json([python-'lib.py'])), commit_message(add)], P6),
    rw_replace(Lib, 'return 7', 'return 8'), rw_commit(Repo6, mine), rw_verdict(Run6, V6),
    check('an embedded block, committed, and the user\'s own code beside it changed since', P6-V6, true-accepted),
    % a filter is a command of the user's: a review reads, and runs none
    rw_in(D, ran, Ran7), rw_in(Repo6, '.git/info/attributes', Attributes7), rw_write(Attributes7, '*.py filter=up\n'),
    rw_sh('git -C ~w config filter.up.clean "touch ~w; cat"', [Repo6, Ran7]), rw_verdict(Run6, V7), rw_there(Ran7, There7),
    check('the review runs no filter of the repository', V7-There7, accepted-missing),
    rw_sh('git -C ~w config --unset filter.up.clean && rm ~w', [Repo6, Attributes7]),
    rw_in(D, run8, Run8),
    rw_run(double, Run8, [write_dir(Repo6), targets([python]), embed(true), paths(json([python-'lib.py'])), commit_message(again)], P8),
    rw_verdict(Run8, V8), rw_in(Run8, 'git.json', Git8), rw_json_get(Git8, [status], Status8),
    check('the same block again: there is nothing to commit', P8-V8-Status8, true-accepted-no_changes),
    % what the hook adds stands in the commit alone: the workspace shows nothing of it
    rw_in(D, repo9, Repo9), rw_repo(Repo9), rw_in(Repo9, '.git/hooks/pre-commit', Hook9), rw_in(D, blob, Blob9),
    format(atom(HookText9), '#!/bin/sh\n( git show :double.py; echo "EXTRA = 1" ) > ~w\ngit update-index --cacheinfo 100644,$(git hash-object -w ~w),double.py\n', [Blob9, Blob9]),
    rw_write(Hook9, HookText9), rw_sh('chmod +x ~w', [Hook9]), rw_in(D, run9, Run9),
    rw_run(double, Run9, [write_dir(Repo9), targets([python]), commit_message(add)], P9), rw_verdict(Run9, V9),
    check('a commit that holds more than the run wrote', P9-V9, false-rejected([reported_pass, git_commit])).

rw_commit_in(Kind, D, Label) :-
    atom_concat(Kind, '.repo', Name), rw_in(D, Name, Repo), rw_repo(Repo), rw_in(D, Kind, Run),
    (   Kind == relative -> rw_relative(Repo, R), rw_in(R, ws, Ws), Options = []
    ;   Kind == slash -> rw_in(Repo, 'ws/', Ws), Options = []
    ;   Kind == link -> rw_in(D, alias, Alias), rw_sh('ln -s ~w ~w', [Repo, Alias]), rw_in(Alias, ws, Ws),
    Options = []
    ;   Ws = Repo, Options = [paths(json([python-'m\u00f3dulo/double.py']))]
    ),
    append(Options, [write_dir(Ws), targets([python]), commit_message('add double')], All),
    rw_run(double, Run, All, Pass), rw_verdict(Run, Verdict),
    check(Label, Pass-Verdict, true-accepted).

%% The target of an apply holds what was applied, also when the source run's
%% clone is tidied away.
rw_applies :-
    section('closure review: an applied patch'),
    rw_dir(applies, D), rw_in(D, repo, Repo), rw_repo(Repo), rw_spec(Repo, [], Spec), rw_in(D, task, Task),
    rw_repo_task(Spec, Task, P1), rw_in(D, apply, Apply),
    rw_apply(Task, Repo, [dry_run-(@(false)), commit_message-apply], Apply, P2), rw_verdict(Apply, V2),
    check('a task is made, its patch is applied and committed', P1-P2-V2, true-true-accepted),
    rw_in(Task, 'changes.patch', Patch3), rw_text(Patch3, Text3), rw_replace(Patch3, 'n * 2', 'n * 3'),
    rw_refused(Task, patch_closure, G3),
    check('another digit in the patch of the task', G3, refused), rw_write(Patch3, Text3),
    rw_sh('mv ~w/work ~w/away', [Task, D]), rw_verdict(Apply, V4),
    check('the source run\'s clone is tidied away', V4, accepted),
    rw_in(Repo, 'src/double.py', File5), rw_write(File5, 'garbage\n'), rw_refused(Apply, files_artifact, G5),
    check('another content of the applied file', G5, refused),
    rw_in(D, run6, Run6), rw_in(D, ws6, Ws6), rw_in(D, repo6, Repo6), rw_repo(Repo6), rw_in(D, apply6, Apply6),
    rw_run(double, Run6, [write_dir(Ws6), targets([python]), paths(json([python-'my dir/double.py']))], P6),
    rw_apply(Run6, Repo6, [test_cmd-true], Apply6, P6a), rw_verdict(Apply6, V6),
    check('a patch of a path with a space is applied', P6-P6a-V6, true-true-accepted),
    rw_in(Ws6, 'my dir/double.py', File7), rw_text(File7, Text7), atom_concat(Text7, '# my next line\n', Text7b), rw_write(File7, Text7b),
    rw_verdict(Apply6, V7),
    check('the user goes on with the file in the source run\'s workspace', V7, accepted).

%% A batch applies the patches of several runs as one.
rw_batches :-
    section('closure review: a batch of patches'),
    rw_dir(batches, D), rw_in(D, repo, Repo), rw_repo(Repo),
    rw_in(D, run1, Run1), rw_in(D, ws1, Ws1), rw_run(double, Run1, [write_dir(Ws1), targets([python])], P1),
    rw_in(D, run2, Run2), rw_in(D, ws2, Ws2), rw_run(both, Run2, [write_dir(Ws2), targets([python])], P2),
    Runs = [Run1, Run2], rw_in(D, preview, Preview),
    rw_batch(Runs, Repo, [dry_run-(@(true)), review_gate-(@(true)), acceptance-['true']], Preview, P3),
    rw_verdict(Preview, V3), rw_status(Preview, S3),
    check('the gated preview of a batch, by both reviews', P1-P2-P3-V3-S3, true-true-true-accepted-(externally_verified-true)),
    rw_in(Preview, 'changes.patch', Patch4), rw_text(Patch4, Text4), rw_replace(Patch4, 'n * 2', 'n * 3'),
    rw_refused(Preview, files_artifact, G4),
    check('another digit in the patch of the batch', G4, refused), rw_write(Patch4, Text4),
    rw_sh('mv ~w/tests.log ~w/kept.log', [Preview, D]), rw_own_review(Preview, V5),
    rw_sh('mv ~w/kept.log ~w/tests.log', [D, Preview]), rw_own_review(Preview, V5b),
    check('refused while its test log is away, and accepted again', V5-V5b, rejected([tests_artifact])-accepted),
    rw_in(D, below, Below),
    rw_batch(Runs, Repo, [dry_run-(@(true)), test_dir-src, test_cmd-'PYTHONPATH=.. python3 -B -c "import both; assert both.both(True, True)"'], Below, P8),
    rw_verdict(Below, V8), rw_status(Below, S8),
    check('a batch whose test runs below the place of its patch', P8-V8-S8, true-accepted-(externally_verified-true)),
    rw_in(D, batch, Batch), rw_batch(Runs, Repo, [commit_message-both], Batch, P6), rw_verdict(Batch, V6),
    check('a batch that is applied and committed', P6-V6, true-accepted),
    rw_sh('mv ~w/work ~w/away', [Batch, D]), rw_verdict(Batch, V7),
    rw_in(Repo, 'double.py', File7), rw_replace(File7, 'n * 2', 'n * 3'), rw_refused(Batch, files_artifact, G7),
    check('its clone is tidied away, and then an applied file changed', V7-G7, accepted-refused),
    rw_sh('mkdir ~w/tidy && mv ~w ~w ~w/tidy', [D, Run1, Run2, D]), rw_verdict(Preview, V9),
    check('its source runs are tidied away', V9, accepted).

%% ---- closure review: odd evidence, documented options ------------------------------

%% A check that never ran has no exit status. Whatever the evidence holds,
%% the review has a verdict and the run a report.
rw_odd_evidence :-
    section('closure review: always a verdict'),
    rw_dir(odd, D), rw_in(D, repo, Repo), rw_repo(Repo),
    rw_spec(Repo, [sheets-json([functions-[]])], json(Ps0)), findall(K-V, ( member(K-V, Ps0), K \== acceptance ), Ps),
    rw_in(D, task, Task), rw_in(D, 'history.jsonl', History), rw_repo_task(json(Ps), Task, History, P1),
    rw_in(Task, 'review.json', Review1),
    ( exists_file(Review1) -> rw_json_get(Review1, [verdict], V1) ; V1 = missing ),
    check('a repository task whose planning fails has a report and a review', P1-V1, false-rejected),
    ( exists_file(History) -> rw_text(History, H1) ; H1 = '' ),
    ( sub_atom(H1, _, _, _, '"kind":"repo-task"') -> Kept1 = kept ; Kept1 = H1 ),
    check('and a record in the history', Kept1, kept),
    rw_prompt_task(double, Good), rw_in(D, camp2, Camp2),
    rw_campaign([Good, json([kind-'repo-task'|Ps])], [min_pass_rate-0.5], Camp2, P2), rw_rows_of(Camp2, N2),
    rw_verdict(Camp2, V2),
    check('a campaign keeps the rows of a good task and of that one', P2-N2-V2, true-2-accepted),
    rw_in(D, loop, Loop), rw_sh('ln -s loop ~w', [Loop]), rw_spec(Loop, [], json(Ps3)), rw_in(D, camp3, Camp3),
    rw_campaign([Good, json([kind-'repo-task'|Ps3])], [min_pass_rate-0.5], Camp3, P3), rw_rows_of(Camp3, N3),
    rw_verdict(Camp3, V3),
    check('and of a task whose repository cannot be resolved', P3-N3-V3, true-2-accepted),
    rw_in(D, run4, Run4), rw_in(D, ws4, Ws4), rw_run(double, Run4, [write_dir(Ws4), targets([python])], P4),
    rw_own_review(Run4, V4),
    rw_both(Run4, 'patch.json', [bytes], [quality, patch, bytes], unknown), rw_own_review(Run4, V4b),
    rw_in(Run4, 'review.json', Review4), rw_json_get(Review4, [verdict], Kept4),
    check('a size that is no number: refused, and review.json says so', P4-V4-V4b-Kept4, true-accepted-rejected([patch_artifact])-rejected),
    rw_in(D, bundle, Bundle), rw_bundle([double], Bundle, [], P5), rw_verdict(Bundle, V5),
    rw_in(Bundle, 'report.json', Report5), rw_json_set(Report5, [tasks, 0, index], one), rw_verdict(Bundle, V5b),
    check('a row number that is no number: refused', P5-V5-V5b, true-accepted-rejected([review_error])),
    rw_in(D, camp6, Camp6), rw_campaign([Good], [], Camp6, P6), rw_in(Camp6, 'campaign.json', File6),
    rw_json_set(File6, [rows], []), rw_verdict(Camp6, V6), ( V6 = rejected(_) -> G6 = rejected ; G6 = V6 ),
    check('a campaign with no rows: refused', P6-G6, true-rejected).

rw_rows_of(Camp, N) :-
    rw_in(Camp, 'rows.jsonl', File),
    (   exists_file(File)
    ->  rw_text(File, Text), atomic_list_concat(Lines, '\n', Text), findall(x, ( member(L, Lines), L \== '' ), Xs),
    length(Xs, N)
    ;   N = none ).

%% clang stands in for the cicilang compiler here: what is asked is that the
%% target's files are run and reviewed as the others are.
rw_options :-
    section('closure review: embedded files and the target cicilang'),
    rw_dir(options, D), rw_in(D, ws1, Ws1), rw_in(D, run1, Run1),
    Options1 = [write_dir(Ws1), embed(true), targets([python, c, cocolog])],
    rw_run(double, Run1, Options1, P1), rw_verdict(Run1, V1),
    check('a block embedded in files that are not there yet', P1-V1, true-accepted),
    rw_in(D, run2, Run2), rw_run(double, Run2, Options1, P2), rw_verdict(Run2, V2),
    check('the same again, where nothing changes', P2-V2, true-accepted),
    rw_in(D, repo, Repo), rw_repo(Repo), rw_spec(Repo, [embed-(@(true))], Spec3), rw_in(D, task, Task3),
    rw_repo_task(Spec3, Task3, P3),
    check('a repository task that embeds in a new file passes its gate', P3, true),
    rw_spec(Repo, [embed-(@(true)), dry_run-(@(false)), commit_message-embed], Spec3b),
    rw_repo_task(Spec3b, Task3, P3b), rw_repo_task(Spec3b, Task3, P3c), rw_verdict(Task3, V3c),
    check('so does one that is delivered, and the next one, which finds its block there', P3b-P3c-V3c, true-true-accepted),
    rw_in(D, compiler, Compiler), rw_write(Compiler, '#!/bin/sh\nexec clang -std=gnu17 -w "$@"\n'),
    rw_sh('chmod +x ~w', [Compiler]),
    ( getenv('CICILANG_BIN', Old) -> true ; Old = none ), setenv('CICILANG_BIN', Compiler),
    rw_in(D, run4, Run4), rw_in(D, ws4, Ws4), rw_run(double, Run4, [write_dir(Ws4), targets([cicilang])], P4),
    rw_verdict(Run4, V4), rw_status(Run4, S4),
    rw_in(D, run5, Run5), rw_in(D, ws5, Ws5), rw_run(double, Run5, [write_dir(Ws5), targets([python, cicilang])], P5),
    rw_verdict(Run5, V5), rw_in(Run5, 'workspace_verification.json', F5), rw_json_get(F5, [targets], Ts5),
    findall(T, ( member(R, Ts5), wp_json_get(R, target, '', T) ), Names5),
    ( Old == none -> unsetenv('CICILANG_BIN') ; setenv('CICILANG_BIN', Old) ),
    check('a right run of the target cicilang, by both reviews', P4-V4-S4, true-accepted-(consistent_only-true)),
    check('python and cicilang: both files are run where they were written', P5-V5-Names5, true-accepted-[python, cicilang]).

%% ---- closure review: gates, places, kinds, rows ------------------------------------

%% A review that refuses for a reason that passes takes nothing away.
rw_gates :-
    section('closure review: reviewed again'),
    rw_dir(gates, D), rw_in(D, repo, Repo), rw_repo(Repo), rw_spec(Repo, [], Spec), rw_in(D, task, Task),
    rw_repo_task(Spec, Task, P1), rw_own_review(Task, V1),
    check('a gated repository task', P1-V1, true-accepted),
    rw_in(Task, 'acceptance/check-2.log', Log1), rw_text(Log1, LogText1), rw_write(Log1, 'FAILED\n'),
    rw_refused(Task, acceptance_checks, G1),
    check('another log of an acceptance check', G1, refused), rw_write(Log1, LogText1),
    rw_sh('mv ~w/acceptance/check-2.rc ~w/kept.rc', [Task, D]), rw_own_review(Task, V2),
    check('a file of it is away', V2, rejected([acceptance_checks])),
    rw_sh('mv ~w/kept.rc ~w/acceptance/check-2.rc', [D, Task]), rw_own_review(Task, V3), rw_own_review(Task, V3b),
    check('the file is back: accepted again', V3-V3b, accepted-accepted),
    rw_sh('if [ -e ~w/gate_review.json ]; then mv ~w/gate_review.json ~w/kept.json; fi', [Task, Task, D]),
    rw_refused(Task, review_gate_artifact, G3),
    check('the review of its gate is gone', G3, refused),
    rw_sh('if [ -e ~w/kept.json ]; then mv ~w/kept.json ~w/gate_review.json; fi', [D, D, Task]),
    forall(member(c(Name, Path, V, Check, Label),
                  [c('gate_review.json', [passed], 1, review_gate_artifact, 'another count in the review of its gate'),
                   c('acceptance.json', [checks, 1, command], 'true # another', closure_consistency, 'another command in its acceptance matrix'),
                   c('context.json', [count], 3, closure_consistency, 'context checks that the closure does not know'),
                   c('task.json', [git, status], committed, closure_consistency, 'another git state in the closure'),
                   c('task.json', [dry_run], @(false), charter_artifact, 'a preview that says it is none')]),
           rw_one_change(Task, Name, Path, V, Check, Label)),
    rw_in(Task, 'task.json', Closure3), rw_text(Closure3, ClosureText3),
    rw_json_set(Closure3, [context], json([configured-(@(true)), checks-[], count-3, passed-3, failed-0, pass-(@(true))])),
    rw_status(Task, _), rw_semantic_said('3 task-provided context probe(s)', Said3), rw_write(Closure3, ClosureText3),
    check('the semantic review counts the context checks that it ran, and not a number in the closure', Said3, silent),
    rw_in(D, run, Run), rw_in(D, ws, Ws), rw_run(double, Run, [write_dir(Ws), targets([python])], P4),
    rw_in(D, apply, Apply), rw_apply(Run, Repo, [], Apply, P5), rw_own_review(Apply, V5),
    check('the preview of an apply', P4-P5-V5, true-true-accepted),
    rw_one_change(Apply, 'report.json', [pass], @(false), apply_artifacts, 'an apply whose report.json is not its apply.json'),
    rw_sh('mv ~w/apply.json ~w/kept.json', [Apply, D]), rw_verdict(Apply, V5b), rw_status(Apply, S5b),
    check('an apply without its apply.json, by both reviews', V5b-S5b, rejected([apply_json])-(rejected-false)),
    rw_sh('mv ~w/kept.json ~w/apply.json', [D, Apply]),
    rw_in(Repo, 'README.md', Readme), rw_write(Readme, 'more\n'), rw_commit(Repo, unrelated),
    rw_own_review(Apply, V6), rw_own_review(Task, V6b),
    check('an unrelated commit in the target refuses neither', V6-V6b, accepted-accepted),
    rw_sh('git -C ~w checkout -q --orphan other && git -C ~w commit -q -m other', [Repo, Repo]),
    rw_own_review(Apply, V6c), rw_own_review(Task, V6d),
    check('nor does another branch in it', V6c-V6d, accepted-accepted),
    rw_spec(Repo, [review_gate-(@(false))], Spec7), rw_repo_task(Spec7, Task, P7),
    rw_in(Task, 'gate_review.json', Gate7), rw_there(Gate7, There7),
    check('a task without a gate keeps no gate\'s review of the run before', P7-There7, true-missing).

%% One field of a file of the run becomes V, and then the file is as it was.
rw_one_change(Dir, Name, Path, V, Check, Label) :-
    rw_in(Dir, Name, File), rw_text(File, Text), rw_json_set(File, Path, V),
    rw_refused(Dir, Check, Got), rw_write(File, Text), check(Label, Got, refused).

%% The review after the delivery has the last word. Every file that quotes the
%% gate's review has it, so a later review finds the one reason.
rw_late_refusal :-
    section('closure review: a task refused after its delivery'),
    rw_dir(late, D), rw_in(D, repo, Repo), rw_repo(Repo), rw_in(Repo, '.git/hooks/pre-commit', Hook),
    rw_write(Hook, '#!/bin/sh\necho "# formatted" >> src/double.py\ngit add src/double.py\n'), rw_sh('chmod +x ~w', [Hook]),
    rw_spec(Repo, [dry_run-(@(false)), commit_message-add], Spec), rw_in(D, task, Task), rw_repo_task(Spec, Task, P1),
    findall(V, ( member(N-Path, ['task.json'-[review, verdict], 'report.json'-[review, verdict], 'charter.json'-[review, verdict],
                                 'gate_review.json'-[verdict]]), rw_in(Task, N, File), rw_json_get(File, Path, V) ), Vs1),
    check('a hook changed the file: every file of the closure says rejected', P1-Vs1, false-[rejected, rejected, rejected, rejected]),
    rw_verdict(Task, V2),
    ( V2 = rejected(Names2), \+ memberchk(review_gate_artifact, Names2), memberchk('bundle:task-1:transformations_artifact', Names2)
    -> G2 = one_reason ; G2 = V2 ),
    check('a later review finds the file that changed, and no quarrel about the gate', G2, one_reason).

%% A run is judged by the files of the directory that is named: a copy not by
%% the original's, and a run that was moved has its files still.
rw_places :-
    section('closure review: copies and moved runs'),
    rw_dir(places, D), rw_in(D, bundle, Bundle), rw_in(D, ws1, Ws1),
    rw_bundle([double, both], Bundle, [write_dir(Ws1), test_cmd('echo ok')], P1), rw_verdict(Bundle, V1),
    check('a right bundle', P1-V1, true-accepted),
    rw_in(D, less, Less), rw_copy(Bundle, Less), rw_sh('rm -rf ~w/tasks/task-2', [Less]),
    rw_refused(Less, tasks_artifacts, G2),
    check('a copy without its second task', G2, refused),
    rw_in(D, other, Other), rw_copy(Bundle, Other), rw_in(Other, 'tasks/task-1/double.py', Py3),
    rw_replace(Py3, 'n * 2', 'n * 3'),
    rw_refused(Other, 'task-1:transformations_artifact', G3),
    check('a copy with another source', G3, refused),
    rw_in(D, log, Log), rw_copy(Bundle, Log), rw_in(Log, 'tests.log', File4), rw_write(File4, 'FAILED\n'),
    rw_refused(Log, tests_artifact, G4),
    check('a copy with another test log', G4, refused),
    % neither says where the run was made: the original is not asked
    forall(member(Copy, [Other, Log]), rw_both(Copy, 'patch.json', [path], [patch, path], 'changes.patch')),
    rw_refused(Other, 'task-1:transformations_artifact', G3b), rw_refused(Log, tests_artifact, G4b),
    check('the same two copies, with no whole path of their patch', G3b-G4b, refused-refused),
    rw_in(D, bundle5, Bundle5), rw_sh('mv ~w ~w', [Bundle, Bundle5]), rw_verdict(Bundle5, V5),
    check('a bundle that was moved', V5, accepted),
    % made by a relative path, as the commands do by themselves
    rw_in(D, run6, Run6), rw_relative(Run6, Relative6), rw_in(D, ws6, Ws6), rw_in(D, moved6, Moved6),
    rw_gate(Gate6), rw_run(double, Relative6, [write_dir(Ws6), targets([python]), test_cmd(Gate6)], P6),
    rw_sh('mv ~w ~w', [Run6, Moved6]), rw_verdict(Moved6, V6), rw_status(Moved6, S6),
    check('a prompt run that was moved, by both reviews', P6-V6-S6, true-accepted-(adversarially_reviewed-true)),
    rw_in(D, repo, Repo), rw_repo(Repo), rw_spec(Repo, [], Spec7), rw_in(D, task, Task), rw_relative(Task, Relative7),
    rw_repo_task(Spec7, Relative7, P7), rw_in(D, task7, Task7), rw_sh('mv ~w ~w', [Task, Task7]),
    rw_verdict(Task7, V7), rw_status(Task7, S7),
    check('a repository task that was moved, its clone with it', P7-V7-S7, true-accepted-(externally_verified-true)),
    rw_in(D, task8, Task8), rw_copy(Task7, Task8), rw_in(Task8, 'work/repo/src/double.py', Py8),
    rw_replace(Py8, 'n * 2', 'n * 3'),
    rw_refused(Task8, 'bundle:task-1:transformations_artifact', G8),
    check('a copy of it with another file in its clone', G8, refused),
    rw_in(D, apply, Apply), rw_apply(Task7, Repo, [acceptance-['true']], Apply, P9), rw_in(D, apply9, Apply9),
    rw_sh('mv ~w ~w', [Apply, Apply9]), rw_verdict(Apply9, V9), rw_status(Apply9, S9),
    check('the preview of an apply that was moved', P9-V9-S9, true-accepted-(externally_verified-true)),
    rw_prompt_task(double, Task10), rw_in(D, camp, Camp), rw_campaign([Task10], [], Camp, P10), rw_verdict(Camp, V10),
    check('a right campaign', P10-V10, true-accepted),
    rw_in(Camp, 'runs/run-1/task-1/report.json', Report11), rw_sh('mv ~w ~w/kept.json', [Report11, D]),
    rw_refused(Camp, campaign_reviews, G11),
    check('a campaign whose run lost its report', G11, refused), rw_sh('mv ~w/kept.json ~w', [D, Report11]),
    rw_in(D, camp12, Camp12), rw_sh('mv ~w ~w', [Camp, Camp12]), rw_verdict(Camp12, V12),
    check('a campaign that was moved', V12, accepted),
    rw_status(Camp12, S12), rw_semantic_said('reviewed run by run', Said12),
    check('the semantic review of a campaign says what to review', S12-Said12, (not_verified-false)-said),
    % the other arm: a program that its test passed. Its reply is a stub here
    assertz(reason_live_stub('x is one', m_codegen, 'x = 1\n')),
    Other13 = json([kind-m, name-one, prompt-'x is one', test_cmd-'python3 -B -c "import solution; assert solution.x == 1"']),
    rw_in(D, camp13, Camp13), rw_campaign([Task10, Other13], [review-(@(false))], Camp13, P13),
    retractall(reason_live_stub('x is one', _, _)),
    rw_said(Camp13, campaign_reviews, '1 of them had no review', V13),
    check('a campaign with no reviews is accepted, and says so', P13-V13, true-(accepted-said)),
    rw_one_change(Camp13, 'runs/run-1/task-2/tests.json', [pass], @(false), campaign_reviews, 'a row that passed, and whose test failed').

rw_kinds :-
    section('closure review: the kind of a run'),
    rw_dir(kinds, D), rw_in(D, repo, Repo), rw_repo(Repo), rw_spec(Repo, [], Spec), rw_in(D, task, Task),
    rw_repo_task(Spec, Task, P1),
    rw_sh('rm ~w/task.json', [Task]), rw_out('closure.json', File), rw_verdict(Task, V1),
    rw_json_get(File, [mode], M1),
    check('a repository task without its task.json is no bundle', P1-V1-M1, true-rejected([task_json])-'repo-task'),
    rw_status(Task, S2),
    check('the semantic review does not verify it', S2, rejected-false),
    rw_sh('cd ~w && rm -r acceptance acceptance.json charter.json discovery.json review.json', [Task]),
    rw_verdict(Task, V3),
    check('nor is it one without its matrix, charter and discovery', V3, rejected([task_json])).

%% A directory that an earlier run of another kind used: each run there is
%% judged as what it is.
rw_reused :-
    section('both reviews: a directory used again'),
    rw_dir(reused, D), rw_in(D, repo, Repo), rw_repo(Repo), rw_spec(Repo, [review_gate-(@(false))], Spec), rw_in(D, out, Out),
    rw_repo_task(Spec, Out, P1), rw_in(D, ws, Ws),
    rw_run(double, Out, [write_dir(Ws), targets([python])], P2), rw_verdict(Out, V2), rw_status(Out, S2),
    check('a prompt run where a repository task was', P1-P2-V2-S2, true-true-accepted-(consistent_only-true)),
    rw_in(D, out4, Out4), rw_apply(Out, Repo, [], Out4, P4), rw_repo_task(Spec, Out4, P5), rw_verdict(Out4, V5),
    rw_out('closure.json', Review5), rw_json_get(Review5, [mode], Mode5),
    check('a repository task where an apply was', P4-P5-V5-Mode5, true-true-accepted-'repo-task'),
    rw_gate(Gate), rw_bundle([double, both], Out, [write_dir(Ws), test_cmd(Gate)], P3), rw_verdict(Out, V3), rw_status(Out, S3),
    rw_semantic_field(target_kind, Kind3),
    check('a bundle where the prompt run was', P3-V3-S3-Kind3, true-accepted-(not_verified-false)-repo_task),
    rw_in(D, source, Source), rw_in(D, ws6, Ws6), rw_run(double, Source, [write_dir(Ws6), targets([python])], P6),
    check('a run to apply', P6, true),
    forall(member(Kind-Label, [prompt-'a prompt run', bundle-'a bundle', task-'a repository task', apply-'an apply', batch-'a batch']),
           ( atom_concat(Kind, '.camp', Name), rw_in(D, Name, Out7), rw_tested(Kind, Source, Repo, Out7, true, P7),
             rw_tested(campaign, Source, Repo, Out7, false, P8), rw_verdict(Out7, V8),
             rw_out('closure.json', Review8), rw_json_get(Review8, [mode], Mode8),
             rw_status(Out7, S8), rw_semantic_said('reviewed run by run', Said8),
             atom_concat('a campaign where there was ', Label, Label8),
             check(Label8, P7-P8-V8-Mode8-S8-Said8, true-false-accepted-campaign-(not_verified-false)-said) )),
    rw_in(D, camp9, Camp9), rw_tested(campaign, Source, Repo, Camp9, true, P9), rw_in(Camp9, 'report.json', Report9),
    rw_write(Report9, '{"tool":"bugyguard","kind":"suite-report","campaign_pass":true}'),
    rw_status(Camp9, S9), rw_semantic_said('reviewed run by run', Said9),
    check('a campaign with the report of its suite beside it', P9-S9-Said9, true-(not_verified-false)-said),
    rw_in(D, 'prompt.camp', Out10), rw_sh('rm ~w/report.json', [Out10]), rw_status(Out10, S10), rw_semantic_said('reviewed run by run', Said10),
    check('a campaign where the report of the prompt run before is gone', S10-Said10, (not_verified-false)-said).

%% An apply or a batch that is killed while its tests run leaves the review of its source
%% and no closure. The next run in this directory is another one.
rw_killed :-
    section('closure review: a directory in which an apply was killed'),
    rw_dir(killed, D), rw_in(D, repo, Repo), rw_repo(Repo), rw_in(D, source, Source), rw_in(D, ws, Ws),
    rw_run(double, Source, [write_dir(Ws), targets([python])], P0),
    check('a run to apply', P0, true),
    forall(member(c(Program, Fields, Kind, Label),
                  [c('bugyguard_apply.pl', [run-Source], prompt, 'a prompt run where an apply was killed'),
                   c('bugyguard_apply.pl', [run-Source, review_source-(@(false))], bundle, 'a bundle where an apply was killed that had no review of its source'),
                   c('bugyguard_batch.pl', [runs-[Source]], campaign, 'a campaign where a batch was killed')]),
           ( rw_in(D, Kind, Out), rw_stopped(Program, [repo-Repo, dry_run-(@(true))|Fields], Out),
             rw_in(Out, 'source-review.json', SR), rw_there(SR, T1), rw_in(Out, 'apply.json', A), rw_there(A, T2),
             rw_tested(Kind, Source, Repo, Out, true, P), rw_verdict(Out, V),
             check(Label, T1-T2-P-V, there-missing-true-accepted) )),
    % killed before it had its backup.json
    rw_in(D, early, Out4), rw_stopped('bugyguard_apply.pl', [repo-Repo, dry_run-(@(true)), run-Source], Out4), rw_sh('rm ~w/backup.json ~w/tests.log', [Out4, Out4]),
    rw_tested(bundle, Source, Repo, Out4, true, P4), rw_verdict(Out4, V4),
    check('a bundle where an apply was killed as it made its copies', P4-V4, true-accepted).

%% rw_stopped(+Program, +Spec, +Out): the program is killed as soon as its tests run.
rw_stopped(Program, Spec, Out) :-
    atom_concat(Out, '.hold', Hold), rw_write(Hold, x), atom_concat(Out, '.json', File),
    format(atom(Wait), 'while test -e ~w; do sleep 0.1; done', [Hold]), rw_put(File, json([test_cmd-Wait|Spec])),
    cocolog(Bin), rw_in(Out, 'tests.log', Log),
    format(atom(Cmd), 'exec ''~w'' -s coding/workflow/~w -- --file ~w --out ~w --no-history > /dev/null 2>&1', [Bin, Program, File, Out]),
    proc_spawn(Cmd, Pid),
    ( between(1, 300, _), ( exists_file(Log) -> true ; sleep(0.1), fail ) -> true ; true ),
    rw_sh('kill -9 ~d', [Pid]), ( proc_wait(Pid, 5000, _) -> true ; true ), delete_file(Hold).

%% The sources that an earlier run left in the directory are none of this run's. A commit
%% is not held to them, and a test that asks for one of them alone tests nothing of this
%% run. Each run here writes lib.py, and each pair of them writes two texts of it.
rw_left :-
    section('both reviews: what an earlier run left in the directory'),
    rw_dir(left, D), rw_in_lib(double, Double), rw_in_lib(both, Both), rw_task_json(sum_sq, Other),
    Lib = paths(json([python-'lib.py'])), Gate = 'python3 -B -c "import lib; assert lib.double(4) == 8"',
    forall(member(Name-First-Second-Label,
                  [smaller-tasks([Other, Both])-tasks([Double])-'a bundle of one task where one of two was',
                   bundle-prompt(both)-tasks([Double])-'a bundle where a prompt run was',
                   prompt-tasks([Both])-prompt(double)-'a prompt run where a bundle was',
                   task-repo([Other, Both], true)-repo([Double], Gate)-'a repository task of one task where one of two was']),
           ( rw_in(D, Name, Out), atom_concat(Name, '.1', N1), rw_in(D, N1, Repo1), rw_repo(Repo1),
             atom_concat(Name, '.2', N2), rw_in(D, N2, Repo2), rw_repo(Repo2),
             rw_committed(First, Lib, Repo1, Out, P1), rw_committed(Second, Lib, Repo2, Out, P2), rw_verdict(Out, V),
             check(Label, P1-P2-V, true-true-accepted) )),
    rw_in(D, out5, Out5), rw_run(double, Out5, [targets([python]), Lib, test_cmd(Gate)], P5), rw_status(Out5, S5),
    rw_tasks([Both], Out5, [test_cmd(Gate)], P5b), rw_status(Out5, S5b), rw_semantic_said('passes without the change too', Said5),
    check('a test that asks for the file of the prompt run before', P5-S5-P5b-S5b-Said5,
          true-(adversarially_reviewed-true)-true-(not_verified-false)-said),
    Gate6 = 'python3 -B -c "import sys; sys.path.insert(0, \'tasks/task-2\'); import lib; assert lib.both(True, True)"',
    rw_in(D, out6, Out6), rw_tasks([Other, Both], Out6, [test_cmd(Gate6)], P6), rw_status(Out6, S6),
    rw_tasks([Double], Out6, [test_cmd(Gate6)], P6b), rw_status(Out6, S6b), rw_semantic_said('passes without the change too', Said6),
    check('a test that asks for the second task of the bundle before', P6-S6-P6b-S6b-Said6,
          true-(externally_verified-true)-true-(not_verified-false)-said).

rw_in_lib(F, json([paths-json([python-'lib.py'])|Ps])) :- rw_task_json(F, json(Ps)).

rw_committed(tasks(Tasks), _, Repo, Out, Pass) :-
    rw_tasks(Tasks, Out, [write_dir(Repo), commit_message(add)], Pass).
rw_committed(prompt(F), Lib, Repo, Out, Pass) :-
    rw_run(F, Out, [write_dir(Repo), targets([python]), Lib, commit_message(add)], Pass).
rw_committed(repo(Tasks, Cmd), _, Repo, Out, Pass) :-
    rw_repo_task(json([id-'T-1', objective-'add lib.py', repo-Repo, tasks-Tasks, test_cmd-Cmd,
                       dry_run-(@(false)), commit_message-add]), Out, Pass).

%% A review stands beside the run that it was made of. The next run there takes it away,
%% or it praises a run that it has not seen.
rw_old_reviews :-
    section('both reviews: the reviews of the run before'),
    rw_dir(old_reviews, D), rw_in(D, repo, Repo), rw_repo(Repo), rw_in(D, source, Source), rw_in(D, ws, Ws),
    rw_run(double, Source, [write_dir(Ws), targets([python])], P0),
    check('a run to apply', P0, true),
    forall(member(Kind-Label, [prompt-'a prompt run', bundle-'a bundle', task-'a repository task', apply-'an apply',
                               batch-'a batch', campaign-'a campaign']),
           ( rw_in(D, Kind, Out), rw_tested(Kind, Source, Repo, Out, true, P1), rw_own_review(Out, V1), rw_semantic(Out, [], _, _),
             rw_old_ones(Out, Old1), rw_tested(Kind, Source, Repo, Out, false, P2), rw_old_ones(Out, Old2),
             check(Label, P1-V1-Old1-P2-Old2, true-accepted-['review.json', 'semantic_review.json']-false-[]),
             % a manifest that was cut as it was written is the tool's too
             rw_in(Out, 'manifest.json', Manifest), rw_write(Manifest, '{"tool":"bugyguard","kind":"manifest","ver'),
             rw_tested(Kind, Source, Repo, Out, true, P3), rw_verdict(Out, V3), atom_concat(Label, ' where a manifest was cut', Label3),
             check(Label3, P3-V3, true-accepted) )),
    rw_in(D, gated, Out4), rw_spec(Repo, [], Spec4), rw_repo_task(Spec4, Out4, P4),
    rw_in(Out4, 'manifest.json', Manifest4), rw_write(Manifest4, ''), rw_repo_task(Spec4, Out4, P4b), rw_verdict(Out4, V4),
    check('a gated repository task where an empty manifest was left', P4-P4b-V4, true-true-accepted).

rw_old_ones(Dir, Names) :-
    findall(N, ( member(N, ['review.json', 'semantic_review.json']), rw_in(Dir, N, F), exists_file(F) ), Names).

%% rw_tested(+Kind, +Source, +Repo, +Out, +Cmd, -Pass): a run of that kind, which the
%% command Cmd tests. It asks for no review itself.
rw_tested(prompt, _, _, Out, Cmd, Pass) :- rw_run(double, Out, [targets([python]), test_cmd(Cmd)], Pass).
rw_tested(bundle, _, _, Out, Cmd, Pass) :- rw_bundle([double], Out, [test_cmd(Cmd)], Pass).
rw_tested(task, _, Repo, Out, Cmd, Pass) :-
    rw_spec(Repo, [test_cmd-Cmd, review_gate-(@(false))], Spec), rw_repo_task(Spec, Out, Pass).
rw_tested(apply, Source, Repo, Out, Cmd, Pass) :-
    rw_apply(Source, Repo, [test_cmd-Cmd, review_gate-(@(false))], Out, Pass).
rw_tested(batch, Source, Repo, Out, Cmd, Pass) :-
    rw_batch([Source], Repo, [test_cmd-Cmd, dry_run-(@(true))], Out, Pass).
rw_tested(campaign, _, _, Out, Cmd, Pass) :-
    rw_prompt_task(double, json(Ps)), rw_campaign([json([test_cmd-Cmd|Ps])], [], Out, Pass).

%% A sealed campaign is reviewed run by run, and a bundle task by task. What a review
%% writes there, and the report of the campaign's suite, breaks no seal, also where it was
%% sealed and is written again. Another file does, and a review that says something else of a
%% run than its row is refused by the rows.
rw_parts :-
    section('both reviews: what is written below a sealed run later'),
    rw_dir(parts, D), rw_prompt_task(double, Task1), rw_in(D, camp, Camp), rw_campaign([Task1], [manifest-(@(true))], Camp, P1),
    rw_in(Camp, 'runs/run-1/task-1', Run1), rw_semantic(Run1, [], S1, _), rw_verdict(Camp, V1),
    check('a run of a sealed campaign gets its semantic review', P1-S1-V1, true-(consistent_only-true)-accepted),
    rw_in(Camp, 'campaign.json', File2), rw_in(D, next, Next), rw_campaign([Task1], [resume-File2], Next, P2),
    rw_in(Next, 'campaign.json', NextFile2), rw_json_get(NextFile2, [resume, manifest_status], Status2), rw_json_get(NextFile2, [resume, reused], Reused2),
    rw_verdict(Next, V2),
    check('a campaign that resumes it takes its row', P2-Status2-Reused2-V2, true-verified-1-accepted),
    rw_seal(Camp, S3), rw_verdict(Next, V3),
    check('the first one is sealed again, with its review: the other one is accepted still', S3-V3, (accepted-(@(true)))-accepted),
    forall(member(N-T, ['report.json'-'{"tool":"bugyguard","kind":"suite-report"}', 'report.md'-'# suite\n', 'summary.json'-'{"tool":"bugyguard","kind":"suite"}']),
           ( rw_in(Camp, N, F4), rw_write(F4, T) )), rw_verdict(Camp, V4),
    check('the report of its suite is written beside it', V4, accepted),
    rw_in(D, bundle, Bundle), rw_bundle([double, both], Bundle, [], P5), rw_seal(Bundle, S5), rw_in(Bundle, 'tasks/task-1', Part5),
    rw_own_review(Part5, V5a), rw_semantic(Part5, [], S5a, _), rw_verdict(Bundle, V5), rw_status(Bundle, S5b),
    check('a task of a sealed bundle gets both reviews', P5-S5-V5a-S5a-V5-S5b,
          true-(accepted-(@(true)))-accepted-(consistent_only-true)-accepted-(not_verified-false)),
    forall(member(c(Name, Text, Check, Label),
                  [c('runs/run-1/task-1/notes.json', '{"tool":"bugyguard"}\n', manifest_artifact, 'another file in a run of the sealed campaign'),
                   c('runs/run-1/review.json', '{"name":"mine"}\n', manifest_artifact, 'a review.json of another program'),
                   c('runs/run-1/task-1/review.json', '{"name":"mine"}\n', manifest_artifact, 'the same in the place of the sealed one'),
                   c('runs/run-1/task-1/review.json', '{"tool":"bugyguard","kind":"review"}\n', campaign_reviews, 'another review in the place of the sealed one')]),
           ( rw_in(Camp, Name, F6), ( exists_file(F6) -> rw_text(F6, Old6) ; Old6 = none ), rw_write(F6, Text),
             rw_refused(Camp, Check, G6), ( Old6 == none -> delete_file(F6) ; rw_write(F6, Old6) ), check(Label, G6, refused) )),
    rw_seal(Camp, S7), atom_concat(Run1, '/', Run1Slash), rw_own_review(Run1Slash, V7a), rw_verdict(Camp, V7),
    check('a run that the campaign reviewed is reviewed again, its path with a slash at the end', S7-V7a-V7, (accepted-(@(true)))-accepted-accepted),
    rw_in(Camp, 'summary.json', F8), rw_write(F8, '{"tool":"bugyguard","kind":"suite","artifacts":"another"}'), rw_verdict(Camp, V8),
    check('the report of its suite is made again', V8, accepted),
    rw_campaign([Task1], [resume-File2], Next, P9), rw_json_get(NextFile2, [resume, manifest_status], Status9), rw_json_get(NextFile2, [resume, reused], Reused9),
    check('and its row is taken still', P9-Status9-Reused9, true-verified-1),
    rw_in(D, repo, Repo), rw_repo(Repo), rw_spec(Repo, [manifest-(@(true))], json(Spec)),
    rw_in(D, nested, Nested), rw_campaign([json([kind-'repo-task'|Spec])], [manifest-(@(true))], Nested, P10), rw_in(Nested, 'runs/run-1/task-1', Run10),
    rw_semantic(Run10, [], S10, _), rw_verdict(Nested, V10), rw_verdict(Run10, V10b),
    check('the semantic review of a run that is sealed by itself too', P10-S10-V10-V10b, true-(externally_verified-true)-accepted-accepted).

%% What a run says of itself is held to what it measured, also where the word is changed in
%% each file that has it.
rw_by_hand :-
    section('closure review: flags that were changed by hand'),
    rw_dir(by_hand, D), rw_in(D, run, Run), rw_in(D, ws, Ws), rw_run(double, Run, [write_dir(Ws), targets([python])], P1),
    rw_verdict(Run, V1),
    check('a right run that had no test', P1-V1, true-accepted),
    forall(member(Path-V-Label,
                  [[external_test_status]-passed-'its report says that a test passed',
                   [verification, semantic_review_status]-adversarially_reviewed-'its report says that it had a semantic review',
                   [generation_pass]-(@(false))-'its report says that no program was made',
                   [workspace_status]-failed-'its report says that the workspace failed']),
           rw_one_change(Run, 'report.json', [quality|Path], V, quality_consistency, Label)),
    forall(member(Path-V-Label,
                  [[counts, externally_verified]-1-'its evidence counts a verified test',
                   [counts, adversarially_reviewed]-1-'its evidence counts a semantic review',
                   [semantic_review, status]-adversarially_reviewed-'its evidence says that it had a semantic review',
                   [external_tests, pass]-(@(true))-'its evidence says that a test passed']),
           ( rw_changed(D, Run, evidence_artifact, 'evidence.json'-[], [quality, evidence], Path-V, Got), check(Label, Got, refused) )),
    rw_in(D, bundle, Bundle), rw_bundle([double, both], Bundle, [], P2), rw_verdict(Bundle, V2),
    check('a right bundle', P2-V2, true-accepted),
    rw_one_change(Bundle, 'report.json', [git_committed], @(true), git_artifact, 'a bundle that says it was committed'),
    rw_in(D, repo, Repo), rw_repo(Repo), rw_spec(Repo, [], Spec), rw_in(D, task, Task), rw_repo_task(Spec, Task, P3),
    rw_in(D, apply, Apply), rw_apply(Run, Repo, [], Apply, P4), rw_verdict(Task, V3), rw_verdict(Apply, V4),
    check('the previews of a repository task and of an apply', P3-V3-P4-V4, true-accepted-true-accepted),
    rw_all_say(D, Task, ['task.json', 'charter.json'], [dry_run], @(false), dry_run_evidence, 'a preview of a task that says it is none'),
    rw_all_say(D, Apply, ['apply.json', 'report.json'], [dry_run], @(false), dry_run_evidence, 'a preview of an apply that says it is none'),
    forall(member(Path-V-Label,
                  [[acceptance, pass]-(@(false))-'another result of the checks in the charter of a task',
                   [context, count]-3-'context checks in the charter that the task had not',
                   [review, verdict]-rejected-'another verdict of the gate in the charter']),
           rw_one_change(Task, 'charter.json', Path, V, charter_artifact, Label)),
    rw_spec(Repo, [dry_run-(@(false))], Spec5), rw_in(D, task5, Task5), rw_repo_task(Spec5, Task5, P5), rw_verdict(Task5, V5),
    rw_in(D, repo6, Repo6), rw_repo(Repo6), rw_in(D, apply6, Apply6), rw_apply(Run, Repo6, [dry_run-(@(false))], Apply6, P6),
    rw_verdict(Apply6, V6),
    check('a task and an apply that are delivered and not committed', P5-V5-P6-V6, true-accepted-true-accepted),
    rw_all_say(D, Task5, ['task.json', 'report.json'], [git_committed], @(true), 'bundle:git_artifact', 'a task that says it was committed'),
    rw_all_say(D, Apply6, ['apply.json', 'report.json'], [git_committed], @(true), git_artifact, 'an apply that says it was committed'),
    rw_all_say(D, Task5, ['task.json', 'charter.json'], [target_unchanged], @(true), dry_run_evidence, 'a task that says it left the target as it was'),
    rw_all_say(D, Apply6, ['apply.json', 'report.json'], [target_unchanged], @(true), dry_run_evidence, 'an apply that says so'),
    rw_one_change(Task5, 'charter.json', [target_unchanged], @(true), charter_artifact, 'the charter alone says so'),
    rw_in(D, counted, Counted), rw_copy(Task5, Counted),
    forall(( member(N-Path, ['task.json'-[context], 'charter.json'-[context], 'context.json'-[]]), member(K-V, [configured-(@(true)), count-1, passed-1, pass-(@(true))]) ),
           ( rw_in(Counted, N, F), append(Path, [K], Path1), rw_json_set(F, Path1, V) )),
    rw_in(Counted, 'task.json', CountedTask), rw_json_set(CountedTask, [context_pass], @(true)),
    rw_refused(Counted, closure_consistency, G7), check('a task that counts a context check which it had not', G7, refused).

%% A test that was given and did not run is `skipped'. Its run is refused, but not for its
%% flags: they agree.
rw_skipped :-
    section('closure review: a run whose test was skipped'),
    rw_dir(skipped, D), rw_in(D, run, Run), rw_in(D, ws, Ws), rw_task(double, Prompt, _),
    answer(workflow_prompt_run(Prompt, [out(Run), write_dir(Ws), name(double), method(plan), repairs(0), sheets('{"functions":[]}'),
                                        test_cmd(true), history_file(off), cache(off)], wp_report(Pass0, _, _, _, _, _)), Pass0, P1),
    rw_in(Run, 'tests.json', Tests), rw_json_get(Tests, [status], Status1), rw_verdict(Run, V1),
    ( V1 = rejected(Names), memberchk(reported_pass, Names), \+ memberchk(quality_consistency, Names) -> G1 = flags_agree ; G1 = V1 ),
    check('the facts make no program', P1-Status1-G1, false-skipped-flags_agree).

%% A campaign's numbers are made of its rows, and its rows of their runs. No model is set,
%% so arm M of the pair gets no answer.
rw_campaign_by_hand :-
    section('closure review: numbers of a campaign that were changed by hand'),
    rw_dir(camp_by_hand, D), rw_prompt_task(double, Task), rw_task_json(double, json(Ps)),
    Pair = json([kind-pair, test_cmd-'python3 -B -c "from solution import double; assert double(4) == 8"'|Ps]),
    rw_in(D, camp, Camp), rw_campaign([Pair, Task], [min_pass_rate-0.1], Camp, P1), rw_verdict(Camp, V1),
    rw_in(Camp, 'campaign.json', File), rw_json_get(File, [totals, no_reply], N1),
    check('a right campaign, in which one question got no answer', P1-V1-N1, true-accepted-1),
    forall(member(Path-V-Check-Label,
                  [[totals, no_reply]-0-campaign_totals-'the questions with no answer, in the totals',
                   [totals, requests]-7-campaign_totals-'the requests, in the totals',
                   [tasks, 1, no_reply]-0-campaign_summaries-'the questions with no answer, of a task',
                   [tasks, 0, attempts]-2-campaign_summaries-'the attempts of a task',
                   [tasks, 0, repairs_used]-1-campaign_summaries-'the repairs of a task',
                   [pairs, 0, m_no_reply]-0-campaign_pairs-'the questions with no answer, of a pair',
                   [pairs, 0, e_runs]-2-campaign_pairs-'the runs of a pair']),
           rw_one_change(Camp, 'campaign.json', Path, V, Check, Label)),
    rw_in(D, one, One), rw_campaign([Task], [], One, P2), rw_verdict(One, V2),
    forall(member(N, ['campaign.json', 'rows.jsonl']), ( rw_in(One, N, F2), rw_replace(F2, '"test_pass":false', '"test_pass":true') )),
    rw_refused(One, campaign_reviews, G2),
    check('a row that says its test passed, where its run had none', P2-V2-G2, true-accepted-refused).

%% rw_all_say(+D, +Run, +Files, +Path, +V, +Check, +Label): a copy of Run in which the
%% field Path is V in each of Files is refused.
rw_all_say(D, Run, Files, Path, V, Check, Label) :-
    rw_in(D, changed, Copy), rw_sh('rm -rf ~w', [Copy]), rw_copy(Run, Copy),
    forall(member(N, Files), ( rw_in(Copy, N, F), rw_json_set(F, Path, V) )),
    rw_refused(Copy, Check, Got), check(Label, Got, refused).

%% A spec writes a switch as true or false, or as one of the words on, yes, off, no. A run is
%% sealed as its spec says, and another value is refused before anything is done: passed by,
%% it would be a run with no seal, or a campaign with no reviews.
rw_switches :-
    section('the switches of a spec: manifest, and those of a campaign'),
    rw_dir(switches, D), rw_in(D, repo, Repo), rw_repo(Repo), rw_in(D, source, Source), rw_in(D, ws, Ws),
    rw_run(double, Source, [write_dir(Ws), targets([python])], P0),
    check('a run to apply', P0, true),
    forall(member(Kind-Label, [task-'manifest of a repository task: yes, off and 1', apply-'of an apply', batch-'of a batch', campaign-'of a campaign']),
           ( findall(V-P-There,
                     ( member(V, [yes, off, 1]), atomic_list_concat([Kind, V], '.', Name), rw_in(D, Name, Out),
                       rw_switched(Kind, Source, Repo, [manifest-V], Out, P), rw_in(Out, 'manifest.json', M), rw_there(M, There) ), Got),
             check(Label, Got, [yes-true-there, off-true-missing, 1-false-missing]) )),
    findall(K-P, ( member(K, [review, fail_fast, cache]), atom_concat(K, '.camp', Name), rw_in(D, Name, Out),
                   rw_switched(campaign, Source, Repo, [K-1], Out, P) ), Got2),
    check('the other switches of a campaign: 1 is refused', Got2, [review-false, fail_fast-false, cache-false]).

rw_switched(task, _, Repo, Fields, Out, Pass) :- rw_spec(Repo, Fields, Spec), rw_repo_task(Spec, Out, Pass).
rw_switched(apply, Source, Repo, Fields, Out, Pass) :- rw_apply(Source, Repo, Fields, Out, Pass).
rw_switched(batch, Source, Repo, Fields, Out, Pass) :- rw_batch([Source], Repo, [dry_run-(@(true))|Fields], Out, Pass).
rw_switched(campaign, _, _, Fields, Out, Pass) :- rw_prompt_task(double, Task), rw_campaign([Task], Fields, Out, Pass).

%% Counts, rows, target sets and logs are held to each other. Each change is
%% made in an artifact and in the copy that the report keeps of it.
rw_rows :-
    section('closure review: rows and counts'),
    rw_dir(rows, D), rw_in(D, run, Run), rw_in(D, ws, Ws),
    rw_run(double, Run, [write_dir(Ws), targets([python, c, cocolog]), random_cases(5), test_cmd('echo 3 tests ran, all right')], P1),
    rw_verdict(Run, V1),
    check('a right run of three targets, with random cases and a test', P1-V1, true-accepted),
    rw_changed(D, Run, evidence_artifact, 'evidence.json'-[], [quality, evidence], [facts, 1, status]-rejected, G2),
    check('a rejected fact', G2, refused),
    rw_changed(D, Run, evidence_artifact, 'evidence.json'-[], [quality, evidence], [target_equivalence, 1, status]-rejected, G3),
    check('a rejected target', G3, refused),
    rw_in(D, cases, Cases), rw_copy(Run, Cases),
    forall(( member(I, [0, 1, 2]), member(K, [cases_right, cases_total]) ),
           rw_both(Cases, 'execution.json', [targets, I, K], [quality, execution, I, K], 1)),
    rw_refused(Cases, execution_artifact, G4),
    check('one of one case, where the run has more calls', G4, refused),
    rw_first_target(D, Run, 'execution.json', execution, execution_artifact, G5),
    check('one of three targets executed', G5, refused),
    rw_first_target(D, Run, 'workspace_verification.json', workspace_verification, workspace_artifact, G6),
    check('one of three targets verified in the workspace', G6, refused),
    rw_in(D, inputs, Inputs), rw_copy(Run, Inputs), rw_in(Inputs, 'execution.json', F7),
    rw_json_set(F7, [inputs], []),
    rw_refused(Inputs, execution_artifact, G7),
    check('no inputs, where the run has calls', G7, refused),
    rw_json(F7, J7), J7 = json(Ps7), findall(K-V, ( member(K-V, Ps7), K \== inputs ), Less7), rw_put(F7, json(Less7)),
    rw_refused(Inputs, execution_artifact, G7b),
    check('no record of its inputs, where the run keeps one', G7b, refused),
    rw_in(D, log, Log), rw_copy(Run, Log), rw_in(Log, 'tests.log', F8),
    rw_write(F8, 'FAIL: test_double\nFAILED (failures=3)\n'),
    rw_refused(Log, tests_artifact, G8),
    check('a test log that says FAILED', G8, refused),
    rw_both(Log, 'patch.json', [path], [quality, patch, path], 'changes.patch'), rw_refused(Log, tests_artifact, G8b),
    check('the same copy, which does not say where the run was made', G8b, refused),
    forall(member(c(Path, V, Check, Label),
                  [c([quality, rolled_back], @(true), quality_consistency, 'a run that passed and was rolled back'),
                   c([quality, verification, independently_verified], @(true), quality_consistency, 'a run that says it was verified independently'),
                   c([quality, applied, 0, file], 'other.py', transformations_artifact, 'another file in the list of the applied ones'),
                   c([quality, written, 0, path], 'other.py', transformations_artifact, 'another path in the list of the written files')]),
           rw_one_change(Run, 'report.json', Path, V, Check, Label)),
    rw_in(D, run9, Run9), rw_in(D, ws9, Ws9),
    rw_run(double, Run9, [write_dir(Ws9), targets([python]), test_cmd('printf "\\377\\001\\033[31mred \\342\\234\\223 caf\\303\\251\\n"')], P9),
    rw_verdict(Run9, V9),
    check('a right run whose test prints bytes that are no text', P9-V9, true-accepted).

rw_changed(D, Run, Check, File-Path0, ReportPath0, Path-V, Got) :-
    rw_in(D, changed, Copy), rw_sh('rm -rf ~w', [Copy]), rw_copy(Run, Copy),
    append(Path0, Path, FilePath), append(ReportPath0, Path, ReportPath),
    rw_both(Copy, File, FilePath, ReportPath, V), rw_refused(Copy, Check, Got).
rw_first_target(D, Run, File, Key, Check, Got) :-
    rw_in(Run, File, F), rw_json_get(F, [targets], [First|_]),
    rw_in(D, changed, Copy), rw_sh('rm -rf ~w', [Copy]), rw_copy(Run, Copy),
    rw_both(Copy, File, [targets], [quality, Key], [First]), rw_refused(Copy, Check, Got).

%% ---- runs that an earlier version made ---------------------------------------------

%% A run that was made before the digests, the inputs and the gate's review
%% were kept is not refused for that alone; the review says what it lacks.
rw_earlier_runs :-
    section('closure review: a run of an earlier version'),
    rw_dir(earlier, D), rw_in(D, run1, Run1), rw_in(D, ws1, Ws1),
    rw_gate(Gate1), rw_run(double, Run1, [write_dir(Ws1), targets([python]), test_cmd(Gate1)], P1), rw_age(Run1),
    rw_said(Run1, patch_artifact, 'no digest', V1), rw_status(Run1, S1),
    check('no digest of the patch: accepted, and the check says so', P1-V1, true-(accepted-said)),
    rw_semantic_said('recorded no inputs of its own', Said1),
    rw_in(Run1, 'report.json', Report1), rw_json_set(Report1, [quality, verification, independently_verified], @(true)),
    rw_said(Run1, quality_consistency, 'an earlier version said', V1b),
    check('that version said independently_verified of each test that passed: accepted, and the check says so', V1b, accepted-said),
    check('the semantic review takes it too, and knows no input to be new', S1-Said1, (externally_verified-true)-said),
    rw_in(Run1, 'changes.patch', Patch), rw_text(Patch, Text2), rw_replace(Patch, 'n * 2', 'n * 22'),
    rw_refused(Run1, patch_artifact, G2),
    check('such a patch is held to its length', G2, refused), rw_write(Patch, Text2),
    rw_in(D, bundle, Bundle), rw_in(D, ws3, Ws3), rw_bundle([double, both], Bundle, [write_dir(Ws3)], P3),
    rw_age(Bundle),
    rw_said(Bundle, patch_artifact, 'no digest', V3),
    check('a bundle with no digest', P3-V3, true-(accepted-said)),
    rw_in(D, repo, Repo), rw_repo(Repo), rw_spec(Repo, [], Spec), rw_in(D, task, Task), rw_repo_task(Spec, Task, P4),
    rw_age(Task),
    rw_said(Task, patch_closure, 'no digest', V4),
    check('a repository task with no digest', P4-V4, true-(accepted-said)),
    rw_sh('mv ~w/tests.log ~w/kept.log', [Task, D]), rw_own_review(Task, V5),
    rw_sh('mv ~w/kept.log ~w/tests.log', [D, Task]),
    ( V5 = rejected(_) -> G5 = rejected ; G5 = V5 ),
    rw_said(Task, review_gate_artifact, 'no review of its gate', V5b),
    check('its gate\'s review was not kept: one refusal does not stand for ever', G5-V5b, rejected-(accepted-said)),
    rw_in(D, apply, Apply), rw_apply(Task, Repo, [dry_run-(@(false)), commit_message-apply], Apply, P6),
    rw_age(Apply),
    rw_said(Apply, files_artifact, 'no digest of its files', V6),
    check('an apply with no digest of its files', P6-V6, true-(accepted-said)),
    % the writer's text is another one now: here it is the run's that is made another
    rw_in(D, run7, Run7), rw_in(D, ws7, Ws7), rw_run(double, Run7, [write_dir(Ws7), targets([python])], P7),
    forall(member(Dir, [Run7, Ws7]), ( rw_in(Dir, 'double.py', F), rw_replace(F, 'written by', 'made by') )),
    rw_refused(Run7, transformations_artifact, G7),
    rw_in(D, aged7, Aged7), rw_copy(Run7, Aged7), rw_age(Aged7),
    rw_said(Aged7, transformations_artifact, 'an earlier version of the writer: double.py', V7a),
    check('a source that no writer and no digest holds is refused, by its name', V7a, rejected([transformations_artifact])-said),
    rw_in(Run7, 'double.py', Py7), read_file_to_codes(Py7, Cs7), rw_sha256(Cs7, Sha7),
    rw_both(Run7, 'transformations.json', [targets, 0, sha256], [quality, transformations, 0, sha256], Sha7),
    rw_said(Run7, transformations_artifact, 'the writer has changed since', V7),
    check('a source of an earlier writer is held to the digest that the run recorded', P7-G7-V7, true-refused-(accepted-said)),
    rw_in(Run7, 'formal_representation.json', F8), rw_replace(F8, 'int(2)', 'int(3)'),
    rw_refused(Run7, transformations_artifact, G8),
    check('and its formal program too', G8, refused),
    % a block had the name `task' where the run was given none
    rw_in(D, run9, Run9), rw_in(D, ws9, Ws9), make_directory(Ws9), rw_in(Ws9, 'task.py', Py9),
    rw_write(Py9, 'def mine():\n    return 7\n'),
    rw_task(double, Prompt9, Sheet9),
    answer(workflow_prompt_run(Prompt9, [out(Run9), write_dir(Ws9), targets([python]), embed(true), method(plan), repairs(0), sheets(Sheet9),
                                         history_file(off), cache(off)], wp_report(Pass9, _, _, _, _, _)), Pass9, P9),
    rw_text(Py9, Text9), atomic_list_concat(Parts9, 'bugyguard:begin double', Text9),
    atomic_list_concat(Parts9, 'bugyguard:begin task', Text9b),
    atomic_list_concat(Parts9b, 'bugyguard:end double', Text9b),
    atomic_list_concat(Parts9b, 'bugyguard:end task', Text9c), rw_write(Py9, Text9c),
    rw_verdict(Run9, V9),
    check('a block by its earlier name', P9-V9, true-accepted).

rw_sha256(Codes, Hex) :- atom_codes(A, Codes), sha_hash(sha256, A, H), format(atom(Hex), '~w', [H]).

%% rw_age(+Dir): the run as an earlier version left it. Every artifact loses
%% the fields that are new, and the gate's review is gone.
rw_age(Dir) :-
    format(atom(Cmd), 'find ~w -name "*.json" -not -path "*/work/*"', [Dir]), shell(Cmd, Text, _),
    atomic_list_concat(Files, '\n', Text),
    forall(( member(F, Files), F \== '' ), ( rw_json(F, J0), rw_old_json(J0, J), rw_put(F, J) )),
    rw_sh('rm -f ~w/gate_review.json', [Dir]).
rw_old_json(json(Ps0), json(Ps)) :- !,
    findall(K-V, ( member(K-V0, Ps0), \+ memberchk(K, [sha256, program_sha256, inputs]), rw_old_json(V0, V) ), Ps).
rw_old_json([X0|Xs0], [X|Xs]) :- !, rw_old_json(X0, X), rw_old_json(Xs0, Xs).
rw_old_json(X, X).

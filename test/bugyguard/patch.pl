%% test/bugyguard/patch.pl -- a run's patch applied to a repository: the single apply, the batch, and the store of regressions
%%
%%     cocolog -s test/bugyguard/patch.pl      from this repository's root
%%
%% A source run is a repository task with a supplied sheet (pt_source/3), or a
%% patch that is made here (pt_made/2) and applied with review_source false.
%% No model is asked. Each target is a copy of one small git repository. All
%% files lie under scratch/1, and git reads no configuration of the user.
%%
%% A commit hook of 31 s runs beside the other sections: pt_slow_hook_begins
%% starts it, and pt_slow_hook, the last section, waits for it.

:- use_module('test/prelude.pl').
:- use_module('coding/workflow/patch_apply.pl').
:- use_module('coding/workflow/patch_batch.pl').
:- use_module('coding/workflow/repo_task.pl').
:- use_module('coding/workflow/history.pl').
:- use_module(library(json)).
:- use_module(library(sha)).

:- dynamic pt_root/1, pt_child/1.

main :-
    pt_prepare,
    forall(member(S, [pt_source_runs, pt_slow_hook_begins, pt_links,
                      pt_half_written, pt_commit_refused, pt_switches,
                      pt_two_names, pt_fields, pt_sections,
                      pt_rollback_default, pt_gives_back, pt_users_edit,
                      pt_stops, pt_killed, pt_copies,
                      pt_old_realpath, pt_command_lines, pt_no_test,
                      pt_one_file, pt_source_directory, pt_last_review, pt_source_claims,
                      pt_tests_write, pt_time_limit, pt_target_names,
                      pt_regressions, pt_artifact_dir, pt_whose_directory,
                      pt_slow_hook]),
           pt_section(S)),
    pt_remove,
    checks_done.

%% A section that fails or raises is a red check with its name.
pt_section(S) :-
    (   catch(once(S), E, true)
    ->  ( var(E) -> true ; check(S, raised(E), proved) )
    ;   check(S, failed, proved)
    ).

%% ---- the fixtures --------------------------------------------------------

pt_prepare :-
    scratch(Dir),
    format(atom(Cmd), 'cd ''~w'' && pwd -P', [Dir]),
    shell(Cmd, Root, 0),
    assertz(pt_root(Root)),
    forall(member(V, ['REASON_LIVE_KEY', 'ANTHROPIC_API_KEY', 'OPENAI_API_KEY',
                      'BUGYGUARD_HISTORY', 'BUGYGUARD_REGRESSIONS',
                      'BUGYGUARD_CACHE_DIR', 'XDG_STATE_HOME',
                      'XDG_CONFIG_HOME', 'GIT_DIR', 'GIT_WORK_TREE',
                      'GIT_INDEX_FILE']),
           unsetenv(V)),
    setenv('GIT_CONFIG_GLOBAL', '/dev/null'),
    setenv('GIT_CONFIG_NOSYSTEM', '1'),
    setenv('LC_ALL', 'C'),                           % git's errors in English
    pt_path(home, Home),
    setenv('HOME', Home),
    pt_sh('mkdir -p home out runs targets base/sub', 0),
    pt_file('base/README.md', ['initial']),
    pt_file('base/sub/keep.txt', ['keep']),
    pt_file('base/.gitignore', ['build']),
    pt_util(Util), pt_file('base/util.py', Util),
    pt_two('n + n', 'n + n + n', Two), pt_file('base/two.py', Two),
    pt_file('base/victim.txt', ['line1', 'line2']),
    pt_file('base/config.ini', ['level=1']),
    pt_file('base/old.txt', ['old']),
    pt_sh('cd base && chmod +x util.py && git init -q && git config user.name pt && git config user.email pt@localhost && git add -A && git commit -q -m initial', 0).

pt_util(['# util', 'def base(n):', '    return n']).

%% A file with two functions, twenty lines apart.
pt_two(Double, Triple, Lines) :-
    format(atom(D), '    return ~w', [Double]), format(atom(T), '    return ~w', [Triple]),
    findall(L, ( between(1, 20, I), format(atom(L), '# line ~d between them', [I]) ), Between),
    append(['def double(n):', D|Between], ['def triple(n):', T, '# the end'], Lines).

%% Only the directory that scratch/1 made, by its whole name.
pt_remove :-
    pt_root(Root),
    (   sub_atom(Root, _, _, _, cocolog_test)
    ->  format(atom(Cmd), 'rm -rf -- ''~w''', [Root]), shell(Cmd, _, _)
    ;   true
    ).

pt_path(Rel, Path) :- pt_root(Root), format(atom(Path), '~w/~w', [Root, Rel]).

pt_file(Rel, Lines) :- pt_path(Rel, Path), fixture(Path, Lines).

%% Cmd in the scratch directory, with what it says on both streams.
pt_sh(Cmd, Exit) :- pt_sh(Cmd, _, Exit).
pt_sh(Cmd, Text, Exit) :-
    pt_root(Root),
    format(atom(All), 'cd ''~w'' && { ~w\n} 2>&1', [Root, Cmd]),
    shell(All, Text, Exit).

%% A fresh target: a copy of the base repository.
pt_target(Name, Repo) :-
    format(atom(Cmd), 'cp -R base targets/~w', [Name]), pt_sh(Cmd, 0),
    format(atom(Rel), 'targets/~w', [Name]), pt_path(Rel, Repo).

%% The target as it was made, so that no check depends on the one before it.
pt_clean(Repo, Head) :-
    format(atom(Cmd), 'cd ''~w'' && git reset -q --hard ~w && git clean -fdqx', [Repo, Head]),
    shell(Cmd, _, 0).

pt_git(Repo, Args, Text) :-
    format(atom(Cmd), 'git -C ''~w'' ~w', [Repo, Args]), shell(Cmd, Text, _).

pt_status(Repo, Text) :- pt_git(Repo, 'status --porcelain', Text).

pt_head(Repo, Head) :- pt_git(Repo, 'rev-parse HEAD', Head).

%% yes where the target has the commit Head and no change
pt_as_it_was(Repo, Head, YN) :-
    pt_head(Repo, H), pt_status(Repo, S), ( H-S == Head-'' -> YN = yes ; YN = no ).

pt_hook(Repo, Lines) :-
    format(atom(File), '~w/.git/hooks/pre-commit', [Repo]),
    format(atom(Dir), 'mkdir -p ''~w/.git/hooks''', [Repo]), shell(Dir, _, 0),
    fixture(File, ['#!/bin/sh'|Lines]),
    format(atom(Cmd), 'chmod +x ''~w''', [File]), shell(Cmd, _, 0).

pt_run(Name, Dir) :- format(atom(Rel), 'runs/~w', [Name]), pt_path(Rel, Dir).

pt_out(Name, Dir) :- format(atom(Rel), 'out/~w', [Name]), pt_path(Rel, Dir).

pt_sheet(double, 'double(n: int) -> int: twice n.', J) :-
    json_parse('{"functions":[{"name":"double","params":[{"name":"n","type":"int","min":-1000000000,"max":1000000000}],"result":"int","computation":{"kind":"formula","value":"n * 2"},"examples":[{"args":[2],"value":4},{"args":[-3],"value":-6}]}]}', J).
pt_sheet(triple, 'triple(n: int) -> int: three times n.', J) :-
    json_parse('{"functions":[{"name":"triple","params":[{"name":"n","type":"int","min":-1000000000,"max":1000000000}],"result":"int","computation":{"kind":"formula","value":"n * 3"},"examples":[{"args":[2],"value":6},{"args":[-3],"value":-9}]}]}', J).

pt_task(Function, File, Embed,
        [prompt-Prompt, name-Function, method-plan, repairs-0, targets-[python],
         sheets-Sheet, paths-json([python-File]), embed- @(Embed)]) :-
    pt_sheet(Function, Prompt, Sheet).

%% A repository task, run dry on the base repository: runs/Name.
pt_source(Name, More, Pass) :-
    pt_path(base, Base), pt_run(Name, Out),
    append([id-'PT', objective-'a source run', repo-Base, test_cmd-true, dry_run- @(true),
            review_gate- @(false)], More, Spec),
    workflow_repo_task_run(json(Spec), [out(Out), history_file(off), cache(off)], R),
    R = wp_report(Pass, _, _, _, _, _).

%% A source run that is its patch alone: f(File, Old, New), where Old is the
%% lines of the file in the base repository, or none.
pt_made(Name, Files) :-
    pt_run(Name, Dir),
    format(atom(Cmd), 'mkdir -p ''~w''', [Dir]), shell(Cmd, _, 0),
    findall(Row-Codes, ( nth1(I, Files, F), pt_made_section(Dir, I, F, Row, Codes) ), Sections),
    findall(Row, member(Row-_, Sections), Rows),
    findall(Codes, member(_-Codes, Sections), Lists), append(Lists, Patch),
    pt_write_patch(Dir, Rows, Patch).

pt_made_section(Dir, I, f(File, Old, New), Row, Codes) :-
    format(atom(Source), '~w/file-~d', [Dir, I]), fixture(Source, New),
    read_file_to_codes(Source, NewCodes),
    (   Old == none
    ->  Kind = added, OldCodes = [], OldLabel = '/dev/null'
    ;   Kind = modified, atom_concat('a/', File, OldLabel),
        findall(Cs, ( member(L, Old), atom_codes(L, C0), append(C0, [10], Cs) ), Ls),
        append(Ls, OldCodes)
    ),
    atom_concat('b/', File, NewLabel),
    wp_unified_diff(OldCodes, NewCodes, OldLabel, NewLabel, Codes),
    length(Codes, Chars),
    Row = json([file-File, target-python, old-Kind, status-written, path-Source, diff_chars-Chars]).

pt_write_patch(Dir, Rows, Codes) :-
    length(Codes, Bytes), pt_sha(Codes, Sha),
    format(atom(File), '~w/changes.patch', [Dir]), write_file_from_codes(File, Codes),
    pt_write_json(Dir, 'patch.json',
                  json([enabled- @(true), path-File, bytes-Bytes, sha256-Sha, files-Rows, skipped-[]])).

pt_sha(Codes, Sha) :- atom_codes(A, Codes), sha_hash(sha256, A, H), format(atom(Sha), '~w', [H]).

pt_write_json(Dir, Name, Json) :-
    format(atom(File), '~w/~w', [Dir, Name]), json_codes(Json, Codes), write_file_from_codes(File, Codes).

pt_read_json(File, Json) :-
    (   catch(( read_file_to_codes(File, Codes), atom_codes(A, Codes), json_parse(A, Json0) ), _, fail)
    ->  Json = Json0
    ;   Json = json([])
    ).

%% One apply, one batch: the artifacts are out/Name. An error that leaves the
%% predicate is the pass `raised', and no answer at all is `failed'.
pt_apply(Name, Spec, Pass, Q) :- pt_deliver(workflow_patch_apply, Name, Spec, Pass, Q).

pt_batch(Name, Spec, Pass, Q) :- pt_deliver(workflow_patch_batch_run, Name, Spec, Pass, Q).

pt_deliver(Pred, Name, Spec, Pass, Q) :- pt_out(Name, Out), pt_deliver_to(Pred, Out, Spec, Pass, Q).

pt_deliver_to(Pred, Out, Spec, Pass, Q) :-
    (   catch(call(Pred, json(Spec), [out(Out), history_file(off)], R), E, true)
    ->  (   var(E) -> R = wp_report(Pass, Q, _, _, _, _)
        ;   Pass = raised, Q = json([error-E])
        )
    ;   Pass = failed, Q = json([])
    ).

pt_get(json(Pairs), Key, V) :- !, ( memberchk(Key-V0, Pairs) -> V = V0 ; V = none ).
pt_get(_, _, none).

%% yes where the error of a report has the text
pt_says(Q, Needle, YN) :-
    pt_get(Q, error, E), format(atom(Text), '~w', [E]), pt_in(Needle, Text, YN).

pt_in(Needle, Text, YN) :- ( sub_atom(Text, _, _, _, Needle) -> YN = yes ; YN = no ).

%% the files of a rollback, sorted, and what became of each
pt_rolled(Q, Said) :-
    pt_get(Q, rollback, Rows),
    findall(F-S, ( is_list(Rows), member(R, Rows), pt_get(R, file, F), pt_get(R, status, S) ), Said0),
    msort(Said0, Said).

pt_there(Dir, Rel, YN) :-
    format(atom(File), '~w/~w', [Dir, Rel]), ( exists_file(File) -> YN = yes ; YN = no ).

pt_closure(Name, File, J) :-
    pt_out(Name, Out), format(atom(F), '~w/~w', [Out, File]), pt_read_json(F, J).

pt_executable(Repo, File, YN) :-
    format(atom(Cmd), 'test -x ''~w/~w''', [Repo, File]), shell(Cmd, _, X),
    ( X =:= 0 -> YN = yes ; YN = no ).

%% ---- the sections --------------------------------------------------------

%% new adds src/double.py, mod changes util.py, sub writes in a subdirectory,
%% both has two tasks for one new file. The made ones: plain adds src/n.py,
%% pair changes util.py too, half adds build/x.py and changes util.py, one and
%% two change one function of two.py each, and deep has a new file two
%% directories down beside two files of the base repository.
pt_source_runs :-
    section('the source runs'),
    pt_task(double, 'src/double.py', false, A1), pt_source(new, A1, P1),
    pt_task(triple, 'util.py', true, A2), pt_source(mod, A2, P2),
    pt_task(double, 'double.py', false, A3), pt_source(sub, [write_dir-sub|A3], P3),
    pt_task(double, 'lib.py', true, B1), pt_task(triple, 'lib.py', true, B2),
    pt_source(both, [tasks-[json(B1), json(B2)]], P4),
    pt_util(Util), append(Util, ['# changed'], Util2),
    pt_made(plain, [f('src/n.py', none, ['n = 1'])]),
    pt_made(pair, [f('src/n.py', none, ['n = 1']), f('util.py', Util, Util2)]),
    pt_made(half, [f('build/x.py', none, ['x = 1']), f('util.py', Util, Util2)]),
    pt_made(deep, [f('a/b/n.py', none, ['n = 1']), f('README.md', [initial], [initial, more]), f('util.py', Util, Util2)]),
    pt_two('n + n', 'n + n + n', Two0),
    pt_two('n * 2', 'n + n + n', Two1), pt_made(one, [f('two.py', Two0, Two1)]),
    pt_two('n + n', 'n * 3', Two2), pt_made(two, [f('two.py', Two0, Two2)]),
    check('four source runs pass', [P1, P2, P3, P4], [true, true, true, true]).

%% The staging clone has the links of the target, and a link names the same
%% place from there.
pt_links :-
    section('a directory that is a link'),
    pt_run(plain, Run), pt_target(links, R),
    pt_sh('mkdir outside targets/links/v2 && echo x > targets/links/v2/x.txt && ln -s "$PWD/outside" targets/links/ext && ln -s "$PWD/targets/links/v2" targets/links/current && cd targets/links && git add -A && git commit -q -m links', 0),
    pt_head(R, H0),
    Base = [repo-R, test_cmd-true, review_source- @(false)],
    pt_batch(links1, [runs-[json([run-Run, apply_dir-ext])], dry_run- @(true)|Base], P1, Q1),
    pt_says(Q1, escapes, E1), pt_sh('find outside -type f', F1, _),
    check('a batch preview refuses an apply_dir that leads out of the target, and writes nothing there',
          P1-E1-F1, false-yes-''),
    pt_clean(R, H0),
    pt_batch(links2, [runs-[json([run-Run, apply_dir-current])], dry_run- @(true)|Base], P2, Q2),
    pt_status(R, S2), pt_get(Q2, work_repo, W2), pt_there(W2, 'v2/src/n.py', T2),
    check('a batch preview through a link inside of the target writes to its clone alone', P2-S2-T2, true-''-yes),
    pt_clean(R, H0),
    pt_batch(links3, [runs-[Run], repo-R, test_dir-current, test_cmd-'echo t > made_by_the_test', dry_run- @(true),
                      review_source- @(false)], P3, _),
    pt_status(R, S3),
    check('the tests of a batch preview run in the clone, also in a test_dir that is a link', P3-S3, true-''),
    pt_clean(R, H0),
    pt_batch(links6, [runs-[Run], repo-R, test_dir-ext, test_cmd-'echo t > made_by_the_test', dry_run- @(true),
                      review_source- @(false)], P6, Q6),
    pt_says(Q6, escapes, E6), pt_sh('find outside -name made_by_the_test', F6, _),
    check('a test_dir that leads out of the target is refused, and no test runs there', P6-E6-F6, false-yes-''),
    pt_clean(R, H0),
    pt_apply(links4, [run-Run, apply_dir-ext|Base], P4, Q4), pt_says(Q4, escapes, E4),
    pt_apply(links5, [run-Run, apply_dir-current|Base], P5, _), pt_status(R, S5),
    check('the single apply refuses the first link and follows the second', P4-E4-P5-S5, false-yes-true-''),
    pt_clean(R, H0),
    pt_sh('cd targets/links && ln -s .git/hooks hooks && git add hooks && git commit -q -m hooks', 0), pt_head(R, H7),
    findall(Dir-P7-E7-Left7,
            ( member(Dir-Kind7, ['.git'-apply, '.git/hooks'-apply, hooks-apply, '.git/hooks'-batch]),
              (   Kind7 == apply -> pt_apply(links7, [run-Run, apply_dir-Dir, dry_run- @(false)|Base], P7, Q7)
              ;   pt_batch(links7, [runs-[json([run-Run, apply_dir-Dir])]|Base], P7, Q7)
              ),
              pt_says(Q7, 'in the directory of git itself', E7), pt_as_it_was(R, H7, Left7) ),
            Got7),
    check('an apply_dir that is git''s own directory is refused, through a link too', Got7,
          ['.git'-false-yes-yes, '.git/hooks'-false-yes-yes, hooks-false-yes-yes, '.git/hooks'-false-yes-yes]),
    pt_sh('find targets/links/.git -name n.py', F7, _),
    check('and nothing is written there', F7, '').

%% `git apply --check' passes and `git apply' fails: a plain file, ignored by
%% git, stands where the patch needs a directory. git has then removed the
%% files that it was to modify.
pt_half_written :-
    section('git apply that fails after its check'),
    pt_run(half, Half), pt_target(half1, R1), pt_target(half2, R2),
    pt_sh('echo log > targets/half1/build; echo log > targets/half2/build', 0),
    pt_batch(half1, [runs-[Half], repo-R1, test_cmd-true, review_source- @(false), rollback_on_failure- @(true),
                     commit_message-half], P1, Q1),
    pt_get(Q1, rolled_back, B1), pt_status(R1, S1), pt_executable(R1, 'util.py', X1),
    check('a batch gives the target back: no file is lost, and an executable file stays one',
          P1-B1-S1-X1, false-(@(true))-''-yes),
    pt_apply(half2, [run-Half, repo-R2, test_cmd-true, review_source- @(false), dry_run- @(false),
                     commit_message-half], P2, Q2),
    pt_get(Q2, rolled_back, B2), pt_status(R2, S2), pt_executable(R2, 'util.py', X2),
    check('the single apply does so too', P2-B2-S2-X2, false-(@(true))-''-yes),
    pt_get(Q2, applied, A2), pt_says(Q2, 'git apply failed', E2),
    check('its report says that the patch was not applied, and why', A2-E2, (@(false))-yes).

pt_commit_refused :-
    section('a commit that a hook of the target refuses'),
    pt_run(pair, Pair), Lint = ['echo "lint: refused"; exit 1'],
    Base = [test_cmd-true, review_source- @(false), dry_run- @(false), commit_message-pair],
    pt_target(hook1, R1), pt_hook(R1, Lint),
    pt_apply(hook1, [run-Pair, repo-R1|Base], P1, Q1),
    pt_get(Q1, rolled_back, B1), pt_says(Q1, 'lint: refused', E1),
    pt_git(R1, 'diff --cached --name-only', I1), pt_status(R1, S1), pt_get(Q1, target_unchanged, U1),
    check('the apply is rolled back, and nothing of it stays staged', P1-B1-E1-I1-S1, false-(@(true))-yes-''-''),
    check('its report says that the target is as it was', U1, @(true)),
    pt_target(hook2, R2), pt_hook(R2, Lint),
    pt_apply(hook2, [run-Pair, repo-R2, review_gate- @(false)|Base], P2, _),
    pt_closure(hook2, 'apply.json', J2), pt_says(J2, 'lint: refused', E2), pt_status(R2, S2),
    check('without the review gate too, and its closure has the reason', P2-E2-S2, false-yes-''),
    pt_target(hook3, R3), pt_hook(R3, Lint),
    pt_batch(hook3, [runs-[Pair], repo-R3, rollback_on_failure- @(true)|Base], P3, _),
    pt_closure(hook3, 'apply.json', J3), pt_says(J3, 'lint: refused', E3), pt_status(R3, S3),
    check('a batch whose commit is refused has the reason in its closure', P3-E3-S3, false-yes-''),
    pt_target(hook4, R4), pt_head(R4, H4),
    pt_batch(hook4, [runs-[Pair], repo-R4, test_cmd-'rm util.py; mkdir util.py; false', review_source- @(false),
                     rollback_on_failure- @(true)], P4, Q4),
    pt_get(Q4, rolled_back, B4), pt_status(R4, S4),
    check('a file that the test made a directory is given back', P4-B4-S4, false-(@(true))-''),
    pt_clean(R4, H4),
    pt_batch(hook5, [runs-[Pair], repo-R4, test_cmd-'rm util.py; mkdir util.py; echo mine > util.py/notes; false', review_source- @(false),
                     rollback_on_failure- @(true)], _, Q5),
    pt_get(Q5, rolled_back, B5), pt_rolled(Q5, Said5), pt_there(R4, 'util.py/notes', T5),
    check('a file that cannot be given back is among the rows, and rolled_back is false', B5-Said5,
          (@(false))-['src/n.py'-removed, 'util.py'-error]),
    check('a directory with a file in it that stands in its place is left', T5, yes),
    pt_clean(R4, H4),
    pt_hook(R4, ['echo "# formatted" >> util.py; exit 1']),
    findall(P6-B6-E6, ( member(N6-More6, [hook6-[], hook7-[review_gate- @(true)]]),
                        append([runs-[Pair], repo-R4|More6], Base, Spec6), pt_batch(N6, Spec6, P6, Q6), pt_get(Q6, rolled_back, B6),
                        pt_says(Q6, 'commit failed', E6) ), Got6),
    pt_status(R4, S6),
    findall(P6-B6, member(P6-B6-_, Got6), Backs6), findall(E6, member(_-E6, Got6), Errors6),
    check('a file that a hook changes before it refuses the commit is taken back', Backs6-S6,
          [false-(@(true)), false-(@(true))]-''),
    check('a commit that is refused without a word is an error too', Errors6, [yes, yes]),
    pt_target(hook8, R8), pt_path(base, Lib), pt_run(plain, Plain),
    format(atom(Add), 'cd ''~w'' && git -c protocol.file.allow=always submodule --quiet add ''~w'' lib && git commit -q -m lib', [R8, Lib]),
    pt_sh(Add, 0), pt_head(R8, H8),
    pt_batch(hook8, [runs-[json([run-Plain, apply_dir-lib])], repo-R8, rollback_on_failure- @(true)|Base], P8, Q8),
    pt_says(Q8, 'in submodule', E8), pt_as_it_was(R8, H8, Left8),
    check('a file in a submodule of the target does not pass for one with no change: git refuses its commit, and it goes', P8-E8-Left8, false-yes-yes).

%% A switch guards the target: read as false, an odd value takes the guard
%% away.
pt_switches :-
    section('the switches of a spec'),
    pt_run(new, New), pt_target(switch, R), pt_head(R, H0),
    Base = [repo-R, test_cmd-true, commit_message-new],
    findall(Key-P-E-Left,
            ( member(Key-Kind-Spec,
                     [dry_run-apply-[run-New, dry_run-1],
                      dry_run-batch-[runs-[New], dry_run-'True'],
                      review_source-apply-[run-New, dry_run- @(false), review_source-1],
                      review_gate-batch-[runs-[New], review_gate-'TRUE'],
                      rollback_on_failure-apply-[run-New, dry_run- @(false), rollback_on_failure-'1'],
                      regressions-apply-[run-New, regressions-1],
                      manifest-apply-[run-New, dry_run- @(false), manifest-1],
                      manifest-batch-[runs-[New], manifest-'True']]),
              format(atom(Name), 'switch-~w-~w', [Key, Kind]),
              append(Spec, Base, Pairs),
              ( Kind == apply -> pt_apply(Name, Pairs, P, Q) ; pt_batch(Name, Pairs, P, Q) ),
              pt_says(Q, Key, E), pt_as_it_was(R, H0, Left), pt_clean(R, H0) ),
            Got),
    check('1, "1", "True" and "TRUE" are refused by the name of the switch, and the target is as it was', Got,
          [dry_run-false-yes-yes, dry_run-false-yes-yes, review_source-false-yes-yes,
           review_gate-false-yes-yes, rollback_on_failure-false-yes-yes, regressions-false-yes-yes,
           manifest-false-yes-yes, manifest-false-yes-yes]),
    pt_apply(switch6, [run-New, dry_run- @(null), review_source- @(null), review_gate- @(null),
                       rollback_on_failure- @(null)|Base], P6, Q6),
    pt_get(Q6, dry_run, D6), pt_get(Q6, source_review_required, V6), pt_get(Q6, review, G6),
    ( G6 = json(_) -> Gate6 = yes ; Gate6 = no ), pt_as_it_was(R, H0, Left6),
    check('null is a switch that is not given: a preview, reviewed before and after', P6-D6-V6-Gate6-Left6,
          true-(@(true))-(@(true))-yes-yes),
    pt_clean(R, H0),
    pt_apply(switch7, [run-New, dry_run-false, review_gate-off, review_source-no|Base], P7, Q7),
    pt_get(Q7, git_committed, C7),
    check('the texts false, off and no are false', P7-C7, true-(@(true))),
    pt_clean(R, H0),
    findall(Kind-V-M, ( member(Kind, [apply, batch]), member(V, [on, yes, @(true), no]),
                        ( Kind == apply -> pt_apply(switch10, [run-New, manifest-V|Base], _, Q10) ; pt_batch(switch10, [runs-[New], dry_run- @(true), manifest-V|Base], _, Q10) ),
                        ( pt_get(Q10, manifest, json(_)) -> M = made ; M = none ) ), G10),
    check('a manifest is made for each text that is true', G10,
          [apply-on-made, apply-yes-made, apply-(@(true))-made, apply-no-none, batch-on-made, batch-yes-made, batch-(@(true))-made, batch-no-none]),
    pt_clean(R, H0),
    pt_run(sub, Sub), Null = [repo-R, test_cmd-'test -f double.py', acceptance- @(null)],
    pt_apply(null1, [run-Sub, apply_dir- @(null)|Null], P8, Q8), pt_get(Q8, apply_dir, D8),
    pt_batch(null2, [runs-[json([run-Sub, apply_dir- @(null)])], test_dir- @(null), dry_run- @(true)|Null], P9, Q9),
    pt_get(Q9, test_dir, D9),
    check('a null apply_dir or test_dir is not given: the directory of the source run counts', P8-D8-P9-D9,
          true-sub-true-sub),
    pt_batch(null3, [runs- @(null), patches-[Sub], dry_run- @(true)|Null], P10, _),
    check('so is a null list of runs beside one of patches', P10, true),
    pt_run(plain, Plain), pt_out(sealed, Out),
    findall(Kind-V-P-Sealed-E,
            ( member(Kind, [apply, batch]), member(V, [yes, off, 1]),
              Spec = [manifest-V, repo-R, test_cmd-true, dry_run- @(true), review_source- @(false)],
              ( Kind == apply -> pt_apply(sealed, [run-Plain|Spec], P, Q) ; pt_batch(sealed, [runs-[Plain]|Spec], P, Q) ),
              pt_there(Out, 'manifest.json', Sealed), pt_says(Q, '"manifest" must be true or false', E) ),
            Got11),
    check('"manifest" is read as the other switches are: yes makes one, and 1 is refused by its name', Got11,
          [apply-yes-true-yes-no, apply-off-true-no-no, apply-1-false-no-yes,
           batch-yes-true-yes-no, batch-off-true-no-no, batch-1-false-no-yes]).

%% A guard with two names is on where one of them says so, whichever it is.
pt_two_names :-
    section('a guard of the target with two names'),
    pt_run(new, New), pt_target(names2, R), pt_head(R, H0),
    On = @(true), Off = @(false), Base = [repo-R, test_cmd-true, commit_message-new],
    findall(Kind-D-V-Gate-Left,
            ( member(Kind, [apply, batch]),
              pt_two(Kind, New, Off, On, Base, Q), pt_get(Q, dry_run, D), pt_get(Q, source_review_required, V),
              pt_get(Q, review, G), ( G = json(_) -> Gate = gate ; Gate = no_gate ),
              pt_as_it_was(R, H0, Left), pt_clean(R, H0) ),
            Got),
    check('"dry_run", "review_source" and "review_gate" false beside "preview", "require_review" and "review" true: all three are on', Got,
          [apply-On-On-gate-yes, batch-On-On-gate-yes]),
    pt_sh('echo mine > targets/names2/mine', 0),
    findall(Kind-D-V, ( member(Kind, [apply, batch]), member([A, B], [[On, Off], [Off, On], [Off, Off]]),
                        pt_two(Kind, New, A, B, Base, Q), pt_get(Q, dry_run, D), pt_get(Q, source_review_required, V) ), Early),
    check('the report of a run that fails before it starts says it of the first two, whichever name is true', Early,
          [apply-On-On, apply-On-On, apply-Off-Off, batch-On-On, batch-On-On, batch-Off-Off]).

pt_two(Kind, Run, A, B, Base, Q) :-
    Spec = [dry_run-A, preview-B, review_source-A, require_review-B, review_gate-A, review-B|Base],
    (   Kind == apply -> pt_apply(names2, [run-Run|Spec], _, Q)
    ;   pt_batch(names2, [runs-[Run]|Spec], _, Q)
    ).

%% A field of another type is refused by its name: taken for one that is not
%% given, it is no test, no commit or no guard, and the run passes.
pt_fields :-
    section('the fields of a spec'),
    pt_run(plain, Run), pt_target(fields, R), pt_head(R, H0),
    Base = [repo-R, acceptance-[true], review_source- @(false)],
    findall(Kind-Key-P-E-Left,
            ( member(Kind-Key-More, [apply-test_cmd-[test_cmd-[pytest, '-q']], apply-commit_message-[commit_message-5],
                                     apply-revision-[revision-1234567], apply-apply_dir-[apply_dir-5], apply-task_id-[task_id-['T-1']],
                                     apply-timeout_ms-[timeout_ms-'600000'], batch-test_timeout-[test_timeout-0],
                                     batch-test_cmd-[test_cmd- @(true)], batch-commit_message-[commit_message-5],
                                     batch-revision-[revision-['12']], batch-test_dir-[test_dir-5],
                                     batch-apply_dir-[runs-[json([run-Run, apply_dir-5])]]]),
              format(atom(Name), 'fields-~w-~w', [Kind, Key]),
              (   Kind == apply -> append(More, [run-Run, dry_run- @(false)|Base], Spec), pt_apply(Name, Spec, P, Q)
              ;   append(More, [runs-[Run]|Base], Spec), pt_batch(Name, Spec, P, Q)
              ),
              format(atom(Says), '"~w" must be a', [Key]), pt_says(Q, Says, E),
              pt_as_it_was(R, H0, Left), pt_clean(R, H0) ),
            All),
    findall(Kind-Key, ( member(Kind-Key-P-E-Left, All), P-E-Left \== false-yes-yes ), Bad),
    length(All, N),
    check('a value of another type is refused, and the target is as it was: a list for a text, a text for a limit', N-Bad, 12-[]),
    findall(P0-E0, ( member(Pred0-Spec0, [pt_apply-[run-Run], pt_batch-[runs-[Run]]]), append(Spec0, [test_cmd-' \t ', repo-R, review_source- @(false), dry_run- @(true)], Spec),
                     call(Pred0, blank, Spec, P0, Q0), pt_says(Q0, 'test_cmd', E0) ), Got0),
    check('a test_cmd of blanks is no check, and a run with no other is refused', Got0, [false-yes, false-yes]),
    pt_batch(fields1, [runs-[Run], test_dir-'no/such', test_cmd-'set -e; true', commit_message-x|Base], P1, Q1),
    pt_says(Q1, 'test_dir does not exist: no/such', E1), pt_as_it_was(R, H0, Left1),
    check('a test_dir that is not there is refused before the target is touched', P1-E1-Left1, false-yes-yes),
    pt_clean(R, H0),
    pt_batch(fields2, [runs-[Run], test_dir-src, test_cmd-'test -f n.py', dry_run- @(true)|Base], P2, _),
    check('one that the patches make is there', P2, true).

%% git applies sections that are no `+++ b/FILE'. The closure, the rollback
%% and the commit know the listed files alone.
pt_sections :-
    section('a patch with more in it than its patch.json lists'),
    pt_target(sections, R), pt_head(R, H0),
    findall(Kind-P-E-Left,
            ( member(Kind-Text,
                     [deletion-'--- a/victim.txt\n+++ /dev/null\n@@ -1,2 +0,0 @@\n-line1\n-line2\n',
                      prefix-'--- a/config.ini\n+++ w/config.ini\n@@ -1 +1 @@\n-level=1\n+level=2\n',
                      rename-'diff --git a/old.txt b/new.txt\nsimilarity index 100%\nrename from old.txt\nrename to new.txt\n',
                      mode-'diff --git a/victim.txt b/victim.txt\nold mode 100644\nnew mode 100755\n',
                      binary-'diff --git a/bin.dat b/bin.dat\nnew file mode 100644\nindex 0000000000000000000000000000000000000000..bdc955b7b2e610ad5a72302b139a2e6cb325519a\nGIT binary patch\nliteral 2\nJcmZQz1ONa700IC2\n\nliteral 0\nHcmV?d00001\n\n']),
              pt_longer(Kind, Text, Run),
              atom_concat('sections-', Kind, Name),
              pt_apply(Name, [run-Run, repo-R, test_cmd-true, dry_run- @(false)], P, Q),
              pt_says(Q, malformed, E), pt_as_it_was(R, H0, Left), pt_clean(R, H0) ),
            Got),
    check('a deletion, another prefix, a rename, a mode and a binary file are refused before the target is touched', Got,
          [deletion-false-yes-yes, prefix-false-yes-yes, rename-false-yes-yes, mode-false-yes-yes, binary-false-yes-yes]),
    pt_run(link, Link), format(atom(C5), 'mkdir ''~w''', [Link]), pt_sh(C5, 0),
    atom_codes('diff --git a/x.txt b/x.txt\nnew file mode 120000\n--- /dev/null\n+++ b/x.txt\n@@ -0,0 +1 @@\n+/etc/hosts\n\\ No newline at end of file\n', Patch5),
    pt_write_patch(Link, [json([file-'x.txt', target-python, old-added, status-written, path-''])], Patch5),
    pt_apply(sections5, [run-Link, repo-R, test_cmd-true, review_source- @(false)], P5, Q5),
    pt_says(Q5, malformed, E5),
    check('a listed file that the patch makes a link is refused', P5-E5, false-yes),
    pt_made(names, [f('my file.py', none, [a]), f('it''s.py', none, [b]), f('caf\u00e9.py', none, [c]),
                    f('q"uote.py', none, [d]), f('$HOME.py', none, [e])]),
    pt_run(names, Names), pt_target(names, R6),
    pt_apply(names, [run-Names, repo-R6, test_cmd-true, review_source- @(false), dry_run- @(false),
                     commit_message-names], P6, Q6),
    pt_get(Q6, git_committed, C6), pt_get(Q6, error, E6),
    pt_closure(names, 'review.json', V6), pt_get(V6, verdict, Verdict6),
    check('names with a space, a quote, a dollar sign or an accent are applied, committed and accepted',
          P6-C6-E6-Verdict6, true-(@(true))-''-accepted).

%% runs/new with more at the end of its patch, the length and the digest that
%% its JSON files have of it corrected: runs/longer-Kind.
pt_longer(Kind, Text, Dir) :-
    format(atom(Name), 'longer-~w', [Kind]), pt_run(Name, Dir),
    format(atom(Cmd), 'cp -R runs/new runs/~w', [Name]), pt_sh(Cmd, 0),
    format(atom(File), '~w/changes.patch', [Dir]),
    read_file_to_codes(File, Old), atom_codes(Text, More), append(Old, More, New),
    write_file_from_codes(File, New),
    length(Old, N0), format(atom(B0), '"bytes":~d,', [N0]), pt_sha(Old, H0),
    length(New, N1), format(atom(B1), '"bytes":~d,', [N1]), pt_sha(New, H1),
    directory_files(Dir, Files),
    forall(( member(F, Files), atom_concat(_, '.json', F) ),
           ( format(atom(Path), '~w/~w', [Dir, F]),
             pt_replace_in(Path, B0, B1), pt_replace_in(Path, H0, H1) )).

pt_replace_in(File, Old, New) :-
    read_file_to_codes(File, Codes), atom_codes(Text, Codes),
    (   sub_atom(Text, _, _, _, Old)
    ->  atomic_list_concat(Parts, Old, Text), atomic_list_concat(Parts, New, Text1),
        atom_codes(Text1, Codes1), write_file_from_codes(File, Codes1)
    ;   true
    ).

pt_rollback_default :-
    section('a batch whose test fails'),
    pt_run(plain, Plain), pt_run(one, One),
    Base = [test_cmd-false, review_source- @(false), commit_message-two],
    pt_target(back1, R1), pt_head(R1, H1),
    pt_batch(back1, [runs-[Plain, One], repo-R1|Base], P1, Q1),
    pt_get(Q1, rolled_back, B1), pt_as_it_was(R1, H1, Left1),
    check('it leaves nothing in the target where the spec says nothing of a rollback',
          P1-B1-Left1, false-(@(true))-yes),
    pt_target(back2, R2),
    pt_batch(back2, [runs-[Plain], repo-R2, rollback_on_failure- @(false)|Base], P2, Q2),
    pt_get(Q2, rolled_back, B2), pt_there(R2, 'src/n.py', T2),
    check('an explicit false keeps the files', P2-B2-T2, false-(@(false))-yes).

%% The target after a rollback: what `git status' tells, and what it does not.
pt_gives_back :-
    section('the target after a rollback'),
    pt_run(deep, Deep),
    See = 'find . -path ./.git -prune -o -print | sort; ls -l README.md | cut -c1-10; find README.md -mtime +1000',
    pt_file('ran.sh', ['#!/bin/sh', 'echo ran > "$(git rev-parse --git-dir)/ran"']),
    findall(Same-S-Hook-Req-B,
            ( member(Kind, [apply, batch]),
              atom_concat(gives_, Kind, Name), pt_target(Name, R),
              format(atom(C0), 'cd targets/~w && chmod 600 README.md && touch -t 200001010000 README.md && mkdir -p empty .git/hooks && cp ../../ran.sh .git/hooks/post-checkout && chmod +x .git/hooks/post-checkout', [Name]),
              pt_sh(C0, 0),
              format(atom(C1), 'cd targets/~w && ~w', [Name, See]), pt_sh(C1, Before, _),
              Spec = [repo-R, test_cmd-'git add -A; false', review_source- @(false)],
              (   Kind == apply -> pt_apply(Name, [run-Deep, dry_run- @(false)|Spec], _, Q)
              ;   pt_batch(Name, [runs-[Deep]|Spec], _, Q)
              ),
              pt_sh(C1, After, _), ( After == Before -> Same = yes ; Same = After ),
              pt_status(R, S), pt_there(R, '.git/ran', Hook), pt_get(Q, rolled_back, B),
              pt_closure(Name, 'rollback.json', J), pt_get(J, requested, Req) ),
            Got),
    findall(X, member(X-_-_-_-_, Got), Sames), findall(X, member(_-X-_-_-_, Got), Ss),
    findall(X, member(_-_-X-_-_, Got), Hooks), findall(X-Y, member(_-_-_-X-Y, Got), Reqs),
    check('each file has its mode and its time again, and no new directory is left', Sames, [yes, yes]),
    check('nothing stays staged of what the tests staged', Ss, ['', '']),
    check('no hook of the target runs for it', Hooks, [no, no]),
    check('rollback.json says that it was asked for and made', Reqs, [(@(true))-(@(true)), (@(true))-(@(true))]),
    pt_target(gives3, R3), pt_out(gives3, Out3),
    format(atom(Spoil), 'echo "{}" > ''~w/source-review.json''', [Out3]),
    pt_apply(gives3, [run-Deep, repo-R3, test_cmd-Spoil, review_source- @(false), dry_run- @(false)], P3, Q3),
    pt_says(Q3, 'review gate rejected', E3), pt_get(Q3, rolled_back, B3), pt_get(Q3, target_unchanged, U3), pt_get(Q3, status_after, S3),
    check('the closure of an apply that the review gate takes back shows the target after that', P3-E3-B3-U3-S3,
          false-yes-(@(true))-(@(true))-[]).

%% The test command stands for the user, who works in the target while the
%% tests run.
pt_users_edit :-
    section('an edit that the user makes while the tests run'),
    pt_run(deep, Deep),
    Edit = 'echo "# mine" >> README.md; echo "# mine" >> a/b/n.py; ',
    atom_concat(Edit, false, Fails), atom_concat(Edit, true, Passes),
    findall(P-B-Said-Kept,
            ( member(Name-Kind-Cmd, [edit1-apply-Fails, edit2-batch-Fails, edit3-apply-Passes]),
              pt_target(Name, R), Spec = [repo-R, test_cmd-Cmd, review_source- @(false)],
              (   Kind == apply -> pt_apply(Name, [run-Deep, dry_run- @(false)|Spec], P, Q)
              ;   pt_batch(Name, [runs-[Deep]|Spec], P, Q)
              ),
              pt_get(Q, rolled_back, B), pt_rolled(Q, Said),
              format(atom(C), 'cd targets/~w && grep -l "# mine" README.md a/b/n.py; grep -c "# changed" util.py', [Name]), pt_sh(C, Kept, _) ),
            Got),
    findall(Said-Kept, member(_-_-Said-Kept, Got), Edits),
    Want = ['README.md'-changed_since, 'a/b/n.py'-changed_since, 'util.py'-restored]-'README.md\na/b/n.py\n0',
    check('it stays and the other files go back: an apply, a batch, and where the review gate rejects', Edits, [Want, Want, Want]),
    findall(P-B, member(P-B-_-_, Got), Backs),
    check('the run does not pass, and does not say that it is rolled back', Backs, [false-(@(false)), false-(@(false)), false-(@(false))]),
    pt_target(edit4, R4),
    pt_apply(edit4, [run-Deep, repo-R4, test_cmd-'git checkout -q -- util.py; rm a/b/n.py; false', review_source- @(false), dry_run- @(false)], _, Q4),
    pt_get(Q4, rolled_back, B4), pt_status(R4, S4),
    check('a file that he took back himself is as it was', B4-S4, (@(true))-'').

%% A directory stands where a file of the closure has to be written, or the
%% tests take the artifact directory away.
pt_stops :-
    section('a run that stops after the patch was applied'),
    pt_run(pair, Pair), pt_out(stop4, Out4), pt_sh('mkdir -p out/stop1/git.json out/stop2/git.json out/stop3/git.json out/stop5/git.json', 0),
    format(atom(Away), 'rm -rf ''~w''', [Out4]),
    findall(P-E-B-S-F,
            ( member(Name-Kind-Cmd, [stop1-apply-true, stop2-batch-true, stop4-apply-Away]),
              pt_target(Name, R), Spec = [repo-R, test_cmd-Cmd, review_source- @(false)],
              (   Kind == apply -> pt_apply(Name, [run-Pair, dry_run- @(false)|Spec], P, Q)
              ;   pt_batch(Name, [runs-[Pair]|Spec], P, Q)
              ),
              pt_says(Q, 'the run stopped before its closure was complete', E), pt_get(Q, rolled_back, B), pt_status(R, S),
              pt_closure(Name, 'apply.json', J), pt_get(J, pass, F) ),
            Got),
    Want = false-yes-(@(true))-''-(@(false)),
    check('the files go back, and there is a report that says why: an apply, a batch, and one whose tests remove its directory', Got,
          [Want, Want, Want]),
    pt_target(stop3, R3), pt_head(R3, H3),
    pt_batch(stop3, [runs-[Pair], repo-R3, test_cmd-true, review_source- @(false), commit_message-pair], P3, Q3),
    pt_says(Q3, 'the commit was made', E3), pt_get(Q3, git_committed, C3), pt_get(Q3, rolled_back, B3),
    pt_get(Q3, revision_after, V3), pt_head(R3, N3), pt_status(R3, S3),
    ( N3 \== H3, V3 == N3 -> New3 = yes ; New3 = no ),
    check('a commit that was made stays, and the report says so', P3-E3-C3-B3-New3-S3, false-yes-(@(true))-(@(false))-yes-''),
    pt_target(stop5, R5),
    pt_batch(stop5, [runs-[Pair], repo-R5, test_cmd-true, review_source- @(false), rollback_on_failure- @(false)], P5, Q5),
    pt_get(Q5, applied, A5), pt_get(Q5, rolled_back, B5), pt_get(Q5, status_after, S5),
    check('with no rollback asked for, the report says what is in the target', P5-A5-B5-S5,
          false-(@(true))-(@(false))-[' M util.py', '?? src/']),
    pt_no_room_to_seal.

%% The closure is written, and there is no room for the copy of it that says
%% that the run is sealed: a limit on the size of a file stands for a full
%% disk, half of `,"sealed":true' above the size of the closure.
pt_no_room_to_seal :-
    pt_run(plain, Plain), pt_target(stop6, R), pt_head(R, H0), pt_root(Root), cocolog(Bin),
    Spec = [run-Plain, repo-R, test_cmd-true, review_source- @(false), review_gate- @(false), dry_run- @(false),
            commit_message-sealed, manifest- @(true)],
    pt_apply(stop6, Spec, P1, _), pt_out(stop6, Out), pt_there(Out, 'manifest.json', M1),
    atom_concat(Out, '/apply.json', File), size_file(File, Size), Limit is Size - 7,
    pt_clean(R, H0), pt_write_json(Root, 'stop6.json', json(Spec)),
    (   pt_sh('command -v prlimit', 0)
    ->  format(atom(Cmd), 'trap "" XFSZ; prlimit --fsize=~d ''~w'' -s coding/workflow/bugyguard_apply.pl -- --file ''~w/stop6.json'' --out ''~w/out/stop7'' --no-history',
               [Limit, Bin, Root, Root]),
        format(atom(Here), '{ ~w\n} 2>&1', [Cmd]), shell(Here, T2, X2),
        pt_in('quality: pass=true', T2, Q2), pt_in('git_committed=true', T2, C2), pt_in('warning: the run is not sealed', T2, W2),
        pt_closure(stop7, 'apply.json', J2), pt_get(J2, pass, A2), pt_get(J2, git_committed, G2),
        check('a run that cannot be sealed any more, its commit made, still has its report and its closure', P1-M1-X2-Q2-C2-W2-A2-G2,
              true-yes-0-yes-yes-yes-(@(true))-(@(true)))
    ;   format("     (skipped: no prlimit(1))~n")
    ).

%% A program that is killed gives nothing back. Its tests end with the file
%% `hold'.
pt_killed :-
    section('a run that is killed while its tests run'),
    pt_run(pair, Pair), pt_target(killed, R), pt_out(killed, Out), pt_root(Root), pt_path(hold, Hold),
    pt_sh('echo x > hold', 0),
    format(atom(Wait), 'while test -e ''~w''; do sleep 0.1; done', [Hold]),
    pt_write_json(Root, 'killed.json',
                  json([run-Pair, repo-R, test_cmd-Wait, review_source- @(false), dry_run- @(false)])),
    cocolog(Bin),
    format(atom(Cmd), 'exec ''~w'' -s coding/workflow/bugyguard_apply.pl -- --file ''~w/killed.json'' --out ''~w'' --no-history > /dev/null 2>&1',
           [Bin, Root, Out]),
    proc_spawn(Cmd, Pid),
    ( between(1, 300, _), ( pt_there(Out, 'tests.log', yes) -> true ; sleep(0.1), fail ) -> true ; true ),
    format(atom(Kill), 'kill -9 ~d', [Pid]), shell(Kill, _, _), ( proc_wait(Pid, 5000, _) -> true ; true ),
    pt_sh('rm hold', 0),
    pt_status(R, S1), pt_there(Out, 'apply.json', A1),
    pt_sh('git -C targets/killed apply -R "$PWD/out/killed/changes.patch"', X1), pt_status(R, S2),
    check('the patch is there and no report, and git takes the patch out again', S1-A1-X1-S2, ' M util.py\n?? src/'-no-0-''),
    pt_apply(killed, [run-'no/such', repo-R, test_cmd-true], _, Q3), pt_get(Q3, source_review, J3), pt_get(J3, verdict, V3),
    pt_there(Out, 'changes.patch', C3),
    check('a run that fails early in this directory does not show its source review, and keeps its patch', V3-C3, not_run-yes),
    pt_apply(killed, [run-'no/such', repo-R, test_cmd-true], _, _), pt_there(Out, 'changes.patch', C4),
    check('so does the next one', C4, yes),
    % a prompt run that replaced a file of the user: a killed one has all but its report
    pt_sheet(double, Prompt, Sheet), pt_target(killed2, R5), pt_sh('echo mine > mine.txt', 0),
    findall(P5-X5, ( member(Kind, [apply, batch]), atom_concat('killed-run-', Kind, Name5), pt_out(Name5, Out5), atom_concat(Out5, '-ws', Ws5),
                     format(atom(Make), 'mkdir ''~w'' && cp mine.txt ''~w/util.py''', [Ws5, Ws5]), pt_sh(Make, 0),
                     workflow_prompt_run(Prompt, [name(double), sheets(Sheet), method(plan), targets([python]), target_path(python, 'util.py'), replace(true),
                                                  out(Out5), write_dir(Ws5), history_file(off), cache(off)], _),
                     atom_concat(Out5, '/report.json', Report5), delete_file(Report5),
                     ( Kind == apply -> pt_apply(Name5, [run-Pair, repo-R5, test_cmd-true, review_source- @(false)], P5, _)
                     ; pt_batch(Name5, [runs-[Pair], repo-R5, test_cmd-true, review_source- @(false), dry_run- @(true)], P5, _) ),
                     format(atom(Same), 'cmp mine.txt ''~w/backup.bak/util.py''', [Out5]), pt_sh(Same, _, X5) ), Got5),
    check('an apply and a batch keep the text that a killed run in their directory replaced', Got5, [true-0, true-0]).

%% A plain file stands where backup/ has to be, a directory where a staged
%% copy has to be written.
pt_copies :-
    section('a copy that cannot be written'),
    pt_run(pair, Pair), pt_sh('mkdir -p out/copy1 out/copy2 out/copy3/staged/util.py/x && echo x > out/copy1/backup && echo x > out/copy2/backup', 0),
    findall(P-E-Left,
            ( member(Name-Kind-Says, [copy1-apply-'util.py under backup/', copy2-batch-'util.py under backup/', copy3-batch-'util.py under staged/']),
              pt_target(Name, R), pt_head(R, H),
              Spec = [repo-R, test_cmd-true, review_source- @(false), commit_message-pair],
              (   Kind == apply -> pt_apply(Name, [run-Pair, dry_run- @(false)|Spec], P, Q)
              ;   pt_batch(Name, [runs-[Pair]|Spec], P, Q)
              ),
              pt_says(Q, Says, E), pt_as_it_was(R, H, Left) ),
            Got),
    check('no file is left out: the run says which copy, and the target is as it was', Got,
          [false-yes-yes, false-yes-yes, false-yes-yes]),
    pt_target(nolog, R4), pt_root(Root), pt_sh('mkdir -p out/nolog-apply/tests.log out/nolog-batch/tests.log', 0),
    findall(X4-Said, ( member(Kind-Field, [apply-(run-Pair), batch-(runs-[Pair])]), pt_write_json(Root, 'nolog.json', json([Field, repo-R4, test_cmd-true, review_source- @(false), dry_run- @(true)])),
                       format(atom(Args), '-s coding/workflow/bugyguard_~w.pl -- --file ''~w/nolog.json'' --out ''~w/out/nolog-~w'' --no-history 2>&1', [Kind, Root, Root, Kind]), cocolog_run(Args, Text, X4),
                       format(atom(Why), 'the test command was not run: the file ~w/out/nolog-~w/tests.log cannot be written', [Root, Kind]), pt_in(Why, Text, Said) ), Got4),
    check('where the log of the test cannot be written the command line says so', Got4, [1-yes, 1-yes]).

%% realpath(1) of macOS and of busybox has no -m.
pt_old_realpath :-
    section('paths where realpath has no -m'),
    pt_path('targets/links', R), pt_path(shim, Shim),
    pt_sh('mkdir shim', 0),
    pt_file('shim/realpath', ['#!/bin/sh', 'case "$1" in -*) exit 1 ;; esac', 'echo "$1"']),
    pt_sh('chmod +x shim/realpath', 0),
    getenv('PATH', Path0), format(atom(Path), '~w:~w', [Shim, Path0]),
    setenv('PATH', Path),
    findall(Rel-A, ( member(Rel, ['../x', 'ext/x', 'nowhere/../../x', 'sub/x.py', 'current/x.py']),
                     pt_under(R, Rel, A) ), Got),
    setenv('PATH', Path0),
    check('a path out of the repository is refused: by its text, by a link, behind a directory that is not there',
          Got, ['../x'-refused, 'ext/x'-refused, 'nowhere/../../x'-refused,
                'sub/x.py'-'sub/x.py', 'current/x.py'-'v2/x.py']).

pt_under(R, Rel, A) :-
    (   catch(rt_resolve_under(R, Rel, Abs), _, fail)
    ->  ( atom_concat(R, Rest, Abs), atom_concat('/', A0, Rest) -> A = A0 ; A = Abs )
    ;   A = refused
    ).

%% The two programs in a directory that has the files of this repository by
%% links: what they write by default is then no file of the repository.
pt_command_lines :-
    section('the command lines'),
    root(Here), file_directory_name(Here, Parent), cocolog(Bin),
    format(atom(C0), 'mkdir -p cwd/coding/workflow && for d in . coding coding/workflow; do for f in ''~w''/$d/*; do n=${f##*/}; case $d/$n in ./coding|coding/workflow|coding/workflow/runs) ;; *) ln -s "$f" cwd/$d/ ;; esac; done; done', [Here]),
    pt_sh(C0, 0),
    pt_run(new, New), pt_target(cli, R), pt_root(Root),
    pt_write_json(Root, 'apply.json', json([run-New, repo-R, test_cmd-true])),
    pt_write_json(Root, 'batch.json', json([runs-[New], repo-R, test_cmd-true, dry_run- @(true)])),
    format(atom(Env), 'cd cwd && COCOLOG_LIBRARY=''~w'':"$COCOLOG_LIBRARY" BUGYGUARD_HISTORY=../history.jsonl ''~w'' -s coding/workflow',
           [Parent, Bin]),
    % the directories that it would take in the next seconds are another run's
    pt_sh('T=$(date +%s); for i in 0 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 21 22 23 24 25 26 27 28 29; do mkdir -p cwd/coding/workflow/runs/apply-$((T + i)) && echo mine > cwd/coding/workflow/runs/apply-$((T + i))/patch.json; done', 0),
    format(atom(C1), '~w/bugyguard_apply.pl -- --file ../apply.json', [Env]),
    pt_sh(C1, T1, X1), pt_in('quality: pass=true', T1, Q1), pt_in('can''t open patch', T1, O1),
    check('bugyguard_apply with no --out passes', X1-Q1-O1, 0-yes-no),
    pt_sh('ls cwd/coding/workflow/runs/apply-*/apply.json | wc -l | tr -d " "', N1, _),
    check('its artifacts are in coding/workflow/runs', N1, '1'),
    pt_sh('cat cwd/coding/workflow/runs/apply-*/patch.json | grep -c "^mine$"', N4, _),
    check('in a directory of their own, whatever other runs the same second has', N4, '30'),
    pt_sh('grep -c patch-apply history.jsonl', L1, _), pt_sh('test -e cwd/auto', _, A1),
    check('its history line is in BUGYGUARD_HISTORY, and there is no file named auto', L1-A1, '1'-1),
    format(atom(C2), '~w/bugyguard_batch.pl -- --file ../batch.json --out out-batch --no-history', [Env]),
    pt_sh(C2, T2, X2), pt_in('quality: pass=true', T2, Q2),
    check('bugyguard_batch with a relative --out passes', X2-Q2, 0-yes),
    findall(X5-Q5, ( member(N5, ['bugyguard_apply.pl', 'bugyguard_batch.pl']),
                     format(atom(C5), '~w/~w -- --no-history', [Env, N5]), pt_sh(C5, T5, X5),
                     pt_in('usage error: --file SPEC.json is required', T5, Q5) ), Got5),
    check('both say that --file is missing', Got5, [1-yes, 1-yes]),
    findall(X6-Q6, ( member(N6-S6, ['bugyguard_apply.pl'-'apply.json', 'bugyguard_batch.pl'-'batch.json']),
                     format(atom(C6), '~w/~w -- --file ../~w --out ../runs/new --no-history', [Env, N6, S6]), pt_sh(C6, T6, X6),
                     pt_in('artifacts: none, ../runs/new stays as it was', T6, Q6) ), Got6),
    check('neither names a directory for its artifacts that it refused to write in', Got6, [1-yes, 1-yes]),
    format(atom(C3), 'mkdir ignore && cd ignore && git init -q && cp ''~w/.gitignore'' . && mkdir -p coding/workflow/runs/apply-1 && echo x > coding/workflow/runs/apply-1/apply.json && git status --porcelain --untracked-files=all', [Here]),
    pt_sh(C3, S3, _),
    check('git ignores the default directory in this repository', S3, '?? .gitignore').

pt_no_test :-
    section('a spec with no test_cmd'),
    pt_run(plain, Run), pt_target(notest, R), pt_head(R, H0),
    Base = [repo-R, review_source- @(false)],
    pt_apply(notest1, [run-Run, dry_run- @(false), rollback_on_failure- @(false)|Base], P1, Q1),
    pt_says(Q1, test_cmd, E1), pt_as_it_was(R, H0, Left1),
    check('an apply with no test_cmd and no acceptance is refused before the target is touched',
          P1-E1-Left1, false-yes-yes),
    pt_clean(R, H0),
    pt_batch(notest2, [runs-[Run], review_gate- @(true)|Base], P2, Q2), pt_says(Q2, test_cmd, E2), pt_as_it_was(R, H0, Left2),
    check('a batch too', P2-E2-Left2, false-yes-yes),
    pt_clean(R, H0),
    pt_apply(notest3, [run-Run, acceptance-['test -f src/n.py']|Base], P3, Q3), pt_rows(Q3, V3),
    check('acceptance checks alone are enough', P3-V3, true-['test -f src/n.py'-0]),
    pt_batch(notest4, [runs-[Run], acceptance-['exit 3', true], dry_run- @(true)|Base], P4, Q4), pt_rows(Q4, V4),
    check('and one that fails fails the batch with its own status', P4-V4, false-['exit 3'-3, true-0]),
    pt_clean(R, H0), pt_sh('mkdir -p targets/notest/src && echo mine > targets/notest/src/n.py && cd targets/notest && git add -A && git commit -q -m mine', 0),
    findall(Kind-Run5-St-X,
            ( member(Kind-Run5-Spec, [apply-'the patch does not apply'-[run-Run, test_cmd-true],
                                      apply-'refused before'-[run-'no/such', test_cmd-true],
                                      batch-'refused before'-[runs-['no/such'], test_cmd-true],
                                      apply-'none given'-[run-Run]]),
              append(Spec, [dry_run- @(true)|Base], Spec5),
              ( Kind == apply -> pt_apply(notest5, Spec5, _, Q5) ; pt_batch(notest5, Spec5, _, Q5) ),
              pt_get(Q5, test, T5), pt_get(T5, status, St), pt_get(T5, exit, X) ),
            Got5),
    check('a test that was given and did not run is skipped, and has no exit status', Got5,
          [apply-'the patch does not apply'-skipped-not_run, apply-'refused before'-skipped-not_run,
           batch-'refused before'-skipped-not_run, apply-'none given'-not_configured-not_run]).

pt_rows(Q, Rows) :-
    pt_get(Q, acceptance, A), pt_get(A, checks, Cs),
    findall(C-X, ( is_list(Cs), member(J, Cs), pt_get(J, command, C), pt_get(J, exit, X) ), Rows).

pt_one_file :-
    section('two changes to one file'),
    pt_run(one, One), pt_run(two, Two), pt_run(both, Both),
    pt_target(file1, R1), pt_head(R1, H0),
    Base = [repo-R1, review_source- @(false), commit_message-'two functions'],
    pt_batch(file1, [runs-[One, Two], test_cmd-'python3 -B -c "import two; assert two.double(4) + two.triple(4) == 20"'|Base],
             P1, Q1),
    pt_get(Q1, git_committed, C1), pt_git(R1, 'show HEAD:two.py', F1), pt_in('n * 2', F1, D1), pt_in('n * 3', F1, T1),
    check('a batch joins two runs that change two places of one file', P1-C1-D1-T1, true-(@(true))-yes-yes),
    pt_clean(R1, H0),
    pt_batch(file2, [runs-[One, Two, One], test_cmd-true|Base], P2, Q2), pt_says(Q2, 'does not apply cleanly', E2),
    pt_as_it_was(R1, H0, Left2),
    check('and refuses a run that changes what an earlier one changed', P2-E2-Left2, false-yes-yes),
    pt_clean(R1, H0),
    pt_edited(two, edited, 'n * 3', 'n * 9', Edited),
    pt_batch(file4, [runs-[One, Edited], test_cmd-true|Base], P4, Q4), pt_says(Q4, 'source 2 patch differs', E4),
    pt_as_it_was(R1, H0, Left4),
    check('and a second patch of one file that was edited after its run', P4-E4-Left4, false-yes-yes),
    pt_target(file3, R3),
    pt_apply(file3, [run-Both, repo-R3, test_cmd-'python3 -B -c "import lib; assert lib.double(4) + lib.triple(4) == 20"',
                     dry_run- @(false), commit_message-'one new file'], P3, Q3),
    pt_get(Q3, git_committed, C3), pt_get(Q3, error, E3),
    check('a run whose second task extends the file that the first one adds is applied', P3-C3-E3, true-(@(true))-'').

%% Where the patch of a source run is applied. What an apply leaves in its
%% directory is a source too: its patch is of the directory where it was applied.
pt_source_directory :-
    section('the directory of a source run'),
    pt_run(sub, Sub), pt_target(from1, R), pt_head(R, H0), pt_out(from1, From),
    pt_apply(from1, [run-Sub, repo-R, test_cmd-true], P1, _),
    findall(Kind-P-Where,
            ( member(Kind, [apply, batch]),
              Spec = [repo-R, test_cmd-true, commit_message-again],
              ( Kind == apply -> pt_apply(from2, [run-From, dry_run- @(false)|Spec], P, _) ; pt_batch(from2, [runs-[From]|Spec], P, _) ),
              pt_git(R, 'show --name-only --pretty= HEAD', Where), pt_clean(R, H0) ),
            Got),
    check('a preview in a subdirectory is applied there again, by an apply and by a batch', P1-Got,
          true-[apply-true-'sub/double.py', batch-true-'sub/double.py']),
    pt_target(from7, R7), atom_concat(R7, '/sub', Sub7), pt_out(from7, From7), All = 'status --porcelain --untracked-files=all',
    pt_apply(from7, [run-From, repo-Sub7, dry_run- @(false), test_cmd-true], P7, _), pt_git(R7, All, Where7),
    pt_apply(from8, [run-From7, repo-R, dry_run- @(false), test_cmd-true], P8, _), pt_git(R, All, Where8), pt_clean(R, H0),
    check('and where that directory of another clone is named as the target, and what is left there at the root of a third', P7-Where7-P8-Where8,
          true-'?? sub/double.py'-true-'?? sub/double.py'),
    pt_apply(from3, [run-From, repo-R, apply_dir-'', test_cmd-'test -f double.py'], P3, _),
    check('an apply_dir of the spec goes before that, the empty one too', P3, true),
    pt_sh('cd targets/from1 && git rm -q sub/keep.txt && git commit -q -m gone', 0),
    pt_apply(from4, [run-Sub, repo-R, test_cmd-true], _, Q4), pt_says(Q4, 'apply_dir does not exist in target repository: sub', E4),
    pt_run(plain, Plain), pt_batch(from5, [runs-[Plain, Sub], repo-R, test_cmd-true, review_source- @(false)], _, Q5),
    pt_says(Q5, 'source 2: apply_dir does not exist in target repository: sub', E5),
    check('the directory of a source run that is not in the target is named, and in a batch the source', E4-E5, yes-yes),
    pt_made(inner, [f('m.py', none, ['m = 1'])]), pt_run(inner, Inner), In = json([run-Inner, apply_dir-src]),
    findall(P6-Where6, ( member(Runs6, [[Plain, In], [In, Plain]]), pt_head(R, H6),
                         pt_batch(from6, [runs-Runs6, repo-R, test_cmd-true, review_source- @(false), commit_message-both], P6, _),
                         pt_git(R, 'show --name-only --pretty= HEAD', Where6), pt_clean(R, H6) ), Got6),
    check('a batch takes a source whose directory an earlier source makes, and not where a later one makes it', Got6,
          [true-'src/m.py\nsrc/n.py', false-'sub/keep.txt']).

%% A copy of a made run with another text in its patch, and its patch.json with
%% the digest of it: runs/Name2.
pt_edited(Name, Name2, Old, New, Dir) :-
    pt_run(Name2, Dir),
    format(atom(Cmd), 'cp -R runs/~w runs/~w', [Name, Name2]), pt_sh(Cmd, 0),
    format(atom(Patch), '~w/changes.patch', [Dir]), format(atom(Meta), '~w/patch.json', [Dir]),
    read_file_to_codes(Patch, Codes0), pt_replace_in(Patch, Old, New), read_file_to_codes(Patch, Codes1),
    pt_sha(Codes0, H0), pt_sha(Codes1, H1), pt_replace_in(Meta, H0, H1).

%% The last review looks at the commit: what it rejects must not read as
%% passed in the closure.
pt_last_review :-
    section('a hook that changes what is committed'),
    pt_run(plain, Run), Format = ['echo "# formatted" >> src/n.py; git add src/n.py'],
    Base = [test_cmd-true, review_source- @(false), commit_message-new],
    pt_target(last1, R1), pt_hook(R1, Format),
    pt_apply(last1, [run-Run, repo-R1, dry_run- @(false)|Base], P1, _),
    pt_closure(last1, 'apply.json', J1), pt_get(J1, pass, A1), pt_says(J1, 'src/n.py', E1),
    pt_get(J1, git_committed, C1), pt_status(R1, S1),
    check('the apply does not pass, and its closure says so, names the file and has the commit',
          P1-A1-C1-E1, false-(@(false))-(@(true))-yes),
    check('the index has what the commit has', S1, ''),
    pt_get(J1, review, V1), pt_get(V1, accepted, VA1), pt_get(V1, verdict, VV1),
    pt_out(last1, Out1), workflow_review_run(Out1, [], wp_report(_, RQ1, _, _, _, _)), pt_get(RQ1, findings, Fs1),
    check('the review in its closure is the one that rejects, and a later review finds no other fault', VA1-VV1-Fs1,
          (@(false))-rejected-['reported_pass: apply pass flag', 'git_commit: a hook of the repository changed src/n.py: the commit holds a text that was not verified; the commit holds another content of: src/n.py']),
    findall(P7-C7-E7-B7-S7-T7,
            ( member(Name7-Kind7, [last5-apply, last6-batch]),
              pt_target(Name7, R7), pt_hook(R7, Format),
              ( Kind7 == apply -> pt_apply(Name7, [run-Run, repo-R7, dry_run- @(false)|Base], P7, Q7)
              ; pt_batch(Name7, [runs-[Run], repo-R7|Base], P7, Q7) ),
              pt_get(Q7, git_committed, C7), pt_says(Q7, 'src/n.py', E7), pt_get(Q7, rolled_back, B7), pt_status(R7, S7),
              format(atom(Show7), 'git -C targets/~w show HEAD:src/n.py | tail -1', [Name7]), pt_sh(Show7, T7, _) ), G7),
    check('with no review gate neither of them passes, and the commit stays', G7,
          [false-(@(true))-yes-(@(false))-''-'# formatted', false-(@(true))-yes-(@(false))-''-'# formatted']),
    pt_target(last2, R2), pt_hook(R2, Format),
    pt_batch(last2, [runs-[Run], repo-R2, review_gate- @(true)|Base], P2, _),
    pt_closure(last2, 'apply.json', J2), pt_get(J2, pass, A2), pt_says(J2, 'src/n.py', E2),
    check('so it is in a batch', P2-A2-E2, false-(@(false))-yes),
    pt_run(pair, Pair),
    findall(P-E-B-Said-S,
            ( member(Name-Kind, [last3-apply, last4-batch]),
              pt_target(Name, R), pt_edit_between_reviews(Name),
              Spec = [repo-R, test_cmd-true, review_source- @(false), dry_run- @(false), review_gate- @(true)],
              ( Kind == apply -> pt_apply(Name, [run-Pair|Spec], P, _) ; pt_batch(Name, [runs-[Pair]|Spec], P, _) ),
              pt_closure(Name, 'apply.json', J), pt_says(J, 'final review rejected', E),
              pt_get(J, rolled_back, B), pt_rolled(J, Said), pt_get(J, status_after, S) ),
            Got),
    Want = false-yes-(@(false))-['src/n.py'-changed_since, 'util.py'-restored]-['?? src/'],
    check('with no commit the files go back where the last review rejects, in an apply and in a batch', Got, [Want, Want]),
    findall(P8-C8-E8-Said8-S8-T8,
            ( member(Name8-Kind8, [last7-apply, last8-batch]),
              pt_target(Name8, R8), pt_edit_between_reviews(Name8),
              Spec8 = [repo-R8, test_cmd-true, review_source- @(false), dry_run- @(false), review_gate- @(true), commit_message-pair],
              ( Kind8 == apply -> pt_apply(Name8, [run-Pair|Spec8], P8, _) ; pt_batch(Name8, [runs-[Pair]|Spec8], P8, _) ),
              pt_closure(Name8, 'apply.json', J8), pt_get(J8, git_committed, C8),
              pt_says(J8, 'not committed: src/n.py was changed after the run wrote it', E8),
              pt_rolled(J8, Said8), pt_get(J8, status_after, S8),
              format(atom(Show8), 'tail -1 targets/~w/src/n.py', [Name8]), pt_sh(Show8, T8, _) ), Got8),
    Want8 = false-(@(false))-yes-['src/n.py'-changed_since, 'util.py'-restored]-['?? src/']-'# mine',
    check('an edit that is saved between the review and the commit is not committed, and it stays', Got8, [Want8, Want8]).

%% `git status' runs the program of core.fsmonitor. It edits src/n.py when the
%% first review is made, as the user may.
pt_edit_between_reviews(Name) :-
    pt_out(Name, Out), atom_concat(Name, '.sh', Prog),
    format(atom(Edit), 'if test -e ''~w/gate_review.json'' && test -e src/n.py && ! grep -q mine src/n.py; then echo "# mine" >> src/n.py; fi', [Out]),
    pt_file(Prog, ['#!/bin/sh', Edit, 'exit 1']),
    format(atom(Cmd), 'chmod +x ~w && git -C targets/~w config core.fsmonitor "$PWD/~w"', [Prog, Name, Prog]), pt_sh(Cmd, 0).

pt_source_claims :-
    section('what a batch says of its sources'),
    pt_run(mod, Mod), pt_run(new, New), pt_target(claims, R), pt_head(R, H0),
    Base = [repo-R, test_cmd-true],
    pt_batch(claims1, [runs-[Mod, Mod], dry_run- @(true)|Base], P1, Q1),
    pt_closure(claims1, 'sources.json', J1), pt_get(J1, sources, Rows1),
    findall(I, ( is_list(Rows1), member(Row, Rows1), pt_get(Row, applied, @(true)), pt_get(Row, index, I) ), Said1),
    check('no source is said to be applied where the second one is not', P1-Said1, false-[]),
    pt_get(Q1, repo, Repo1), pt_get(Q1, dry_run, D1), pt_get(Q1, source_count, N1),
    ( Repo1 == R -> Same1 = yes ; Same1 = Repo1 ),
    check('the report of the failure names the target, the preview and two sources', Same1-D1-N1, yes-(@(true))-2),
    pt_closure(claims1, 'source-review.json', V1), pt_get(V1, required, VR1), pt_get(V1, verdict, VV1),
    pt_get(Q1, source_review_required, QR1),
    check('the source reviews that were made stay in it', VR1-VV1-QR1, (@(true))-accepted-(@(true))),
    pt_batch(claims2, [runs-[New, ''], commit_message-two|Base], P2, Q2),
    pt_says(Q2, 'entry 2 is empty', E2), pt_as_it_was(R, H0, Left2),
    check('an empty entry of runs is refused by its number', P2-E2-Left2, false-yes-yes),
    pt_root(Root), findall(E7, ( member(Dir7-Says7, ['no/such'-'source 2: source run directory does not exist', Root-'source 2: source run has no changes.patch']),
                                 pt_batch(claims10, [runs-[New, Dir7]|Base], _, Q7), pt_says(Q7, Says7, E7) ), Got7),
    check('and one that is not there, or is no run', Got7, [yes, yes]),
    pt_made(later, [f('src/n.py', none, ['n = 1'])]), pt_run(later, Later), atom_concat(Later, '/file-1', File11), pt_sh('echo "# later" >> runs/later/file-1', 0),
    pt_apply(claims11, [run-Later, review_source- @(false)|Base], P11, Q11), pt_says(Q11, File11, E11),
    check('a file of the source that was changed since its run fails the apply, and the error names it', P11-E11, false-yes),
    pt_clean(R, H0),
    pt_batch(claims3, [runs-[New, Mod], commit_message-two|Base], P3, _),
    pt_closure(claims3, 'sources.json', J3), pt_get(J3, sources, Rows3),
    findall(A, ( is_list(Rows3), member(Row, Rows3), pt_get(Row, applied, A) ), Said3),
    check('a batch that passes says it of both', P3-Said3, true-[@(true), @(true)]),
    pt_clean(R, H0),
    pt_sh('echo mine > targets/claims/mine', 0),
    findall(V6-R6, ( member(N6-Kind6-More6, [claims6-apply-[], claims7-batch-[], claims8-apply-[review_source- @(false)],
                                             claims9-batch-[require_review- @(false)]]),
                     ( Kind6 == apply -> append([run-New|More6], Base, S6), pt_apply(N6, S6, _, Q6)
                     ; append([runs-[New]|More6], Base, S6), pt_batch(N6, S6, _, Q6) ),
                     pt_get(Q6, source_review_required, R6), pt_get(Q6, source_review, SR6), pt_get(SR6, verdict, V6) ), Got6),
    check('a run that ends before its source review says whether one was asked for', Got6,
          [not_run-(@(true)), not_run-(@(true)), skipped-(@(false)), skipped-(@(false))]),
    pt_clean(R, H0),
    pt_sh('cp -R runs/new runs/forged && rm runs/forged/acceptance.json', 0), pt_run(forged, Forged),
    pt_apply(claims4, [run-Forged|Base], P4, Q4), pt_says(Q4, 'source review rejected', E4),
    pt_get(Q4, source_review_required, QR4), pt_get(Q4, source_review, V4), pt_get(V4, verdict, VV4),
    pt_batch(claims5, [runs-[New, Forged], dry_run- @(true)|Base], P5, Q5),
    pt_says(Q5, 'source review rejected for run 2', E5),
    pt_get(Q5, source_review_required, QR5), pt_get(Q5, source_review, V5), pt_get(V5, verdict, VV5),
    check('a source that its review rejects has this review in the report, of an apply and of a batch',
          [P4-E4-QR4-VV4, P5-E5-QR5-VV5],
          [false-yes-(@(true))-rejected, false-yes-(@(true))-rejected]).

%% The files are verified before the tests and committed after them.
pt_tests_write :-
    section('what the tests write'),
    pt_run(plain, Run), pt_target(writes, R), pt_head(R, H0),
    Base = [repo-R, review_source- @(false), commit_message-new],
    Format = [test_cmd-'echo "# formatted" >> src/n.py'|Base],
    pt_batch(writes1, [runs-[Run]|Format], P1, Q1), pt_says(Q1, 'src/n.py', E1), pt_head(R, H1), ( H1 == H0 -> Same1 = yes ; Same1 = no ),
    pt_get(Q1, rolled_back, B1), pt_rolled(Q1, Said1),
    check('a batch does not commit what its tests wrote into an applied file', P1-E1-Same1, false-yes-yes),
    check('the file is not the run''s any more: it is left, and the report says so', B1-Said1, (@(false))-['src/n.py'-changed_since]),
    pt_clean(R, H0),
    pt_apply(writes2, [run-Run, review_gate- @(false), dry_run- @(false)|Format], P2, Q2),
    pt_says(Q2, 'src/n.py', E2), pt_head(R, H2), ( H2 == H0 -> Same2 = yes ; Same2 = no ), pt_rolled(Q2, Said2),
    check('nor does the single apply without its review gate', P2-E2-Same2-Said2, false-yes-yes-['src/n.py'-changed_since]),
    pt_clean(R, H0),
    NoCommit = [repo-R, review_source- @(false), test_cmd-'echo "# formatted" >> src/n.py'],
    findall(P8-E8-A8, ( member(N8-More8, [writes8-[], writes9-[dry_run- @(true)]]),
                        append([runs-[Run]|More8], NoCommit, S8), pt_batch(N8, S8, P8, Q8), pt_says(Q8, 'src/n.py', E8),
                        pt_out(N8, O8), workflow_review_run(O8, [], wp_report(A8, _, _, _, _, _)), pt_clean(R, H0) ), Got8),
    check('a batch with no commit, and its preview, fail on it as their review does', Got8, [false-yes-false, false-yes-false]),
    pt_clean(R, H0),
    pt_batch(writes3, [runs-[Run], review_gate- @(true), dry_run- @(true)|Format], P3, _),
    pt_batch(writes4, [runs-[Run], dry_run- @(true)|Format], P4, _),
    check('a preview of that batch fails as the batch does, with the gate and without it', P3-P4, false-false),
    pt_batch(writes5, [runs-[Run], test_cmd-'echo log > build', dry_run- @(true)|Base], P5, Q5),
    pt_get(Q5, files, Files5),
    findall(y, ( is_list(Files5), member(F5, Files5), pt_get(F5, source, So), pt_get(F5, target, Ta), So \== Ta ), Apart5),
    check('a test that writes elsewhere does no harm, and the preview compares two files', P5-Apart5, true-[y]),
    pt_run(half, Half),
    pt_batch(writes6, [runs-[Half], test_cmd-true, dry_run- @(true)|Base], P6, Q6), pt_get(Q6, error, E6),
    check('a batch preview can add a file that git ignores', P6-E6, true-''),
    pt_apply(writes7, [run-Run, test_cmd-'printf "caf\\351"; false'|Base], P7, _),
    pt_sh('for f in out/writes7/*.json; do python3 -I -c "import json, sys; json.load(open(sys.argv[1], encoding=\'utf-8\'))" "$f" 2>/dev/null || echo "$f"; done', Bad7, _),
    pt_closure(writes7, 'tests.json', J7), pt_get(J7, log_tail, L7), pt_in(caf, L7, Log7),
    check('the JSON files are UTF-8 whatever a test prints', P7-Bad7-Log7, false-''-yes).

pt_time_limit :-
    section('the time limit of the tests'),
    pt_run(plain, Run), pt_target(limit, R), Base = [run-Run, repo-R, review_source- @(false)],
    pt_apply(limit1, [test_cmd-'sleep 2', timeout_ms-500|Base], P1, _),
    pt_closure(limit1, 'tests.json', J1), pt_get(J1, timeout_ms, T1),
    check('timeout_ms stops a longer test and is the limit in tests.json', P1-T1, false-500),
    pt_apply(limit2, [test_cmd-true, timeout_ms- @(null), test_timeout-700000|Base], P2, _),
    pt_closure(limit2, 'tests.json', J2), pt_get(J2, timeout_ms, T2),
    check('test_timeout is the limit too', P2-T2, true-700000).

pt_target_names :-
    section('the name of the target'),
    pt_run(sub, Sub), pt_target(named, R), pt_path(link, Link), pt_path('./targets/named', Dot),
    pt_sh('ln -s "$PWD/targets/named" link', 0),
    atom_concat(R, '/', Slash),
    findall(P-W, ( member(N-Repo, [named1-Slash, named2-Dot, named3-Link]),
                   pt_apply(N, [run-Sub, repo-Repo, test_cmd-'test -f double.py'], P, Q),
                   pt_get(Q, target_workspace, W0), ( atom_concat(R, W, W0) -> true ; W = W0 ) ), Got),
    check('a slash at the end, a dot and a link are the same target', Got, [true-'/sub', true-'/sub', true-'/sub']),
    atom_concat(R, '/sub', Inner), pt_run(new, New),
    pt_apply(named4, [run-New, repo-Inner, test_cmd-true], P4, Q4), atom_concat('"repo" must be ', R, Names4), pt_says(Q4, Names4, E4),
    pt_closure(named4, 'apply.json', J4), pt_get(J4, pass, A4), pt_get(J4, dry_run, D4), pt_get(J4, target_unchanged, U4),
    check('a target below the root of its repository ends in a report that names the root, and in a closure',
          P4-E4-A4-D4-U4, false-yes-(@(false))-(@(true))-(@(true))),
    pt_sh('mkdir targets/young && git -C targets/young init -q', 0), pt_path('targets/young', Young),
    pt_apply(named5, [run-New, repo-Young, test_cmd-true], _, Q5), pt_says(Q5, 'does not have any commits yet', E5),
    pt_batch(named6, [runs-[New], repo-Young, test_cmd-true], _, Q6), pt_says(Q6, 'does not have any commits yet', E6),
    check('a repository with no commit is refused with git''s own words', E5-E6, yes-yes).

pt_regressions :-
    section('the store of regressions, and the history'),
    pt_run(plain, Run), pt_target(store, R), pt_path(storelink, Link),
    pt_sh('ln -s "$PWD/targets/store" storelink', 0),
    % stored checks belong to a task's id, and a prompt run has none
    Spec = [run-Run, task_id-'T-1', test_cmd-true, review_source- @(false)],
    pt_apply(store1, [repo-R, regressions- @(true), acceptance-['test -f nowhere']|Spec], P1, Q1),
    pt_get(Q1, regressions, G1), pt_get(G1, recorded, N1),
    pt_path(home, Home), pt_there(Home, '.local/state/bugyguard/regressions.jsonl', T1),
    check('a check that fails is recorded below the home directory', P1-N1-T1, false-1-yes),
    pt_path('link.jsonl', History), pt_out(store2, Out2),
    (   catch(workflow_patch_apply(json([repo-Link, regressions- @(true)|Spec]),
                                   [out(Out2), history_file(History)], wp_report(P2, Q2, _, _, _, _)), _, fail)
    ->  pt_get(Q2, regressions, G2), pt_get(G2, loaded, L2), pt_get(G2, recorded, N2)
    ;   P2 = none, L2 = none, N2 = none
    ),
    check('the next run loads it and fails with it, also where it names the target through a link', P2-L2-N2, false-1-0),
    findall(Name-C, ( member(Name-Repo, [name-R, link-Link]),
                      workflow_history_run([history_file(History), repo(Repo)], wp_report(_, HQ, _, _, _, _)),
                      pt_get(HQ, entries, C) ), Hist3),
    findall(Name-C, ( member(Name-Repo, [name-R, link-Link]),
                      workflow_regressions_run([repo(Repo)], wp_report(_, GQ, _, _, _, _)),
                      pt_get(GQ, matched, C) ), Store3),
    check('the history and the store find the target by both names', Hist3-Store3,
          [name-1, link-1]-[name-1, link-1]).

pt_artifact_dir :-
    section('an artifact directory that is used again'),
    pt_run(new, New), pt_target(again, R),
    Spec = [run-New, repo-R, test_cmd-true, manifest- @(true)],
    pt_apply(again, Spec, P1, _), pt_apply(again, Spec, P2, Q2), pt_get(Q2, error, E2),
    check('a second apply with a manifest passes as the first one does', P1-P2-E2, true-true-''),
    Sum = 'cksum runs/new/report.json runs/new/tests.json runs/new/changes.patch',
    pt_sh(Sum, K3, _),
    (   catch(workflow_patch_apply(json(Spec), [out(New), history_file(off)], wp_report(P3, _, _, _, _, _)), _, fail)
    ->  true ; P3 = none ),
    pt_sh(Sum, K4, _), ( K3 == K4 -> Kept3 = yes ; Kept3 = no ),
    check('the directory of the source run is refused, and its evidence stays', P3-Kept3, false-yes).

pt_whose_directory :-
    section('an artifact directory with files of somebody else'),
    pt_run(plain, Run), pt_out(whose1, Out1), atom_concat(Out1, '/work/repo', R1),
    Base = [test_cmd-true, review_source- @(false)],
    pt_task(double, 'double.py', false, Task),
    atom_concat(R1, '-1', Clone1),
    findall(P-New-Left,
            ( member(Pred-Spec0, [workflow_patch_apply-[run-Run|Base], workflow_patch_batch_run-[runs-[Run], dry_run- @(true)|Base],
                                  workflow_repo_task_run-[id-'PT', objective-'a task', test_cmd-true|Task]]),
              pt_sh('rm -rf out/whose1 && mkdir -p out/whose1/work && cp -R base out/whose1/work/repo', 0), pt_head(R1, H1),
              pt_deliver_to(Pred, Out1, [repo-R1|Spec0], P, _),
              ( exists_directory(Clone1) -> New = clone ; New = none ), pt_as_it_was(R1, H1, Left) ),
            Got1),
    check('a target that stands at OUT/work/repo itself stays as it was, and the clone of the dry run has another name', Got1,
          [true-clone-yes, true-clone-yes, true-clone-yes]),
    pt_target(whose2, R2),
    pt_sh('cd targets/whose2 && echo "the results" > sub/tests.json && git add -A && git commit -q -m tests', 0), pt_head(R2, H2),
    atom_concat(R2, '/sub', Out2), pt_sh('ln -s targets/whose2/sub whose2', 0), pt_path(whose2, Link2),
    findall(P-E-Left,
            ( member(Pred-Dir-Spec0, [workflow_patch_apply-Out2-[run-Run|Base], workflow_patch_apply-Link2-[run-Run|Base],
                                      workflow_patch_batch_run-Out2-[runs-[Run]|Base]]),
              pt_deliver_to(Pred, Dir, [repo-R2|Spec0], P, Q), pt_says(Q, 'has files of the target', E),
              pt_as_it_was(R2, H2, Left), pt_git(R2, 'clean -ffdqx', _), pt_clean(R2, H2) ),
            Got2),
    check('a directory of the target that has files in git is refused, by a link to it too, and they stay', Got2,
          [false-yes-yes, false-yes-yes, false-yes-yes]),
    atom_concat(R2, '/build/art', Out3),
    pt_deliver_to(workflow_patch_apply, Out3, [run-Run, repo-R2|Base], P3, Q3), pt_get(Q3, target_unchanged, U3),
    check('one that git ignores there is good', P3-U3, true-(@(true))),
    pt_sh('mkdir out/whose3 out/whose4', 0),
    pt_file('out/whose3/apply.json', ['{"run": "my spec"}']), pt_file('out/whose3/tests.log', ['mine']),
    pt_file('out/whose4/report.json', ['{"tool": "bugyguard", "pass": true}']), pt_file('out/whose4/changes.patch', ['of another run']),
    Sum = 'cksum out/whose3/* out/whose4/*', pt_sh(Sum, K4, _),
    findall(P-E, ( member(Name-File, [whose3-'apply.json', whose4-'report.json']),
                   pt_apply(Name, [run-Run, repo-R2|Base], P, Q), pt_out(Name, Dir), format(atom(Says), 'no apply wrote ~w/~w', [Dir, File]), pt_says(Q, Says, E) ), Got4),
    pt_sh(Sum, L4, _), ( L4 == K4 -> Kept4 = yes ; Kept4 = no ),
    check('a report that no apply wrote stays, and the files beside it: of the user, of another run', Got4-Kept4, [false-yes, false-yes]-yes),
    Mine = 'rm -rf out/whose7 && mkdir -p out/whose7/backup && echo a > out/whose7/changes.patch && echo b > out/whose7/tests.log && echo c > out/whose7/backup/util.py',
    Sum7 = 'cksum out/whose7/changes.patch out/whose7/tests.log out/whose7/backup/util.py; ls out/whose7', pt_sh(Mine, 0), pt_sh(Sum7, K7, _),
    findall(P-E-Kept, ( member(Kind, [apply, batch]), pt_sh(Mine, 0),
                        ( Kind == apply -> pt_apply(whose7, [run-Run, repo-R2|Base], P, Q) ; pt_batch(whose7, [runs-[Run], repo-R2, dry_run- @(true)|Base], P, Q) ),
                        pt_says(Q, 'did not write: tests.log, changes.patch, backup', E), pt_sh(Sum7, L7, _), ( L7 == K7 -> Kept = yes ; Kept = L7 ) ), Got7),
    check('a directory where no run of the tool was, with a changes.patch, a tests.log and a backup of a person, is refused and stays', Got7, [false-yes-yes, false-yes-yes]),
    Full = 'rm -rf out/whose9 && mkdir -p out/whose9/backup && cd out/whose9 && touch apply.json report.json source-review.json regressions.json changes.patch',
    findall(P, ( member(Kind, [apply, batch]), pt_sh(Full, 0),
                 ( Kind == apply -> pt_apply(whose9, [run-Run, repo-R2|Base], P, _) ; pt_batch(whose9, [runs-[Run], repo-R2, dry_run- @(true)|Base], P, _) ) ), Got9),
    check('one where a full disk left the files of a run empty can be used again', Got9, [true, true]),
    pt_run(new, New), pt_out(whose10, Out10), atom_concat(Out10, '/review.json', Review10),
    findall(P, ( member(Kind, [apply, batch]), pt_sh('rm -rf out/whose10 && mkdir out/whose10', 0), workflow_review_run(New, [out_file(Review10)], _),
                 ( Kind == apply -> pt_apply(whose10, [run-Run, repo-R2|Base], P, _) ; pt_batch(whose10, [runs-[Run], repo-R2, dry_run- @(true)|Base], P, _) ) ), Got10),
    check('so can one that has no more of this tool than a review', Got10, [true, true]),
    pt_run(pair, Pair), pt_out(whose11, Out11), atom_concat(Out11, '/backup/util.py', Copy11),
    findall(P-Where, ( member(Kind, [apply, batch]), pt_sh('rm -rf out/whose11 && mkdir -p out/whose11/backup && echo "the only copy" > out/whose11/backup/util.py', 0),
                       pt_write_json(Out11, 'backup.json', json([snapshots-[json([file-'util.py', old-modified, backup-Copy11])]])),
                       ( Kind == apply -> pt_apply(whose11, [run-Pair, repo-R2|Base], P, _) ; pt_batch(whose11, [runs-[Pair], repo-R2, dry_run- @(true)|Base], P, _) ),
                       pt_sh('grep -rl "the only copy" out/whose11', Where, _) ), Got11),
    check('the copy that a killed run left in its directory is kept', Got11, [true-'out/whose11/backup.bak/util.py', true-'out/whose11/backup.bak/util.py']),
    atom_concat(R2, '/art', Out8),
    findall(P-E-Left, ( member(Pred-Spec0, [workflow_patch_apply-[run-Run|Base], workflow_patch_batch_run-[runs-[Run], dry_run- @(true)|Base]]),
                        pt_deliver_to(Pred, Out8, [repo-R2|Spec0], P, Q), pt_says(Q, 'a preview leaves the target as it is', E),
                        pt_as_it_was(R2, H2, Left), pt_git(R2, 'clean -ffdqx', _) ), Got8),
    check('a preview whose artifacts would lie in the target, where git sees them, is refused, and writes nothing there', Got8, [false-yes-yes, false-yes-yes]),
    pt_path('base/README.md/out', Out5),
    findall(P-E, ( member(Pred-Spec0, [workflow_patch_apply-[run-Run|Base], workflow_patch_batch_run-[runs-[Run]|Base]]),
                   pt_deliver_to(Pred, Out5, [repo-R2|Spec0], P, Q), pt_says(Q, 'cannot be written', E) ), Got5),
    check('one that cannot be made ends in a report that says so', Got5, [false-yes, false-yes]),
    pt_apply(whose6, [run-Run, repo-R2, acceptance-[true, true], review_source- @(false)], P6, _),
    pt_apply(whose6, [run-Run, repo-R2, acceptance-['sleep 2', true], timeout_ms-200, review_source- @(false)], P7, Q7), pt_rows(Q7, V7),
    check('the results of an earlier apply are not read for checks that did not come to their end', P6-P7-V7,
          true-false-['sleep 2'-not_run, true-not_run]).

%% The hooks of the target run inside of `git commit': it has more time than
%% the 30 s of the other git commands. A git that is killed leaves its lock.
pt_slow_hook_begins :-
    pt_run(new, New), pt_target(slow, R), pt_out(slow, Out), pt_hook(R, ['sleep 31']),
    pt_root(Root),
    pt_write_json(Root, 'slow.json',
                  json([run-New, repo-R, test_cmd-true, dry_run- @(false), commit_message-slow])),
    cocolog(Bin), pt_path('slow.txt', Log),
    format(atom(Cmd), '''~w'' -s coding/workflow/bugyguard_apply.pl -- --file ''~w/slow.json'' --out ''~w'' --no-history > ''~w'' 2>&1',
           [Bin, Root, Out, Log]),
    proc_spawn(Cmd, Pid),
    assertz(pt_child(Pid)).

pt_slow_hook :-
    section('a commit hook of 31 s'),
    pt_child(Pid), pt_path('targets/slow', R),
    ( proc_wait(Pid, 90000, X1) -> true ; proc_stop(Pid), X1 = stopped ),
    pt_git(R, 'log -1 --pretty=%s', M1), pt_status(R, S1),
    pt_sh('find targets/slow/.git -name "*.lock"', L1, _),
    check('the commit is made, and git leaves no lock', X1-M1-S1-L1, 0-slow-''-''),
    pt_hook(R, ['echo checking', 'sleep 8']), pt_sh('echo more >> targets/slow/README.md', 0),
    (   catch(wp_git_run(R, 'commit -m stopped -- README.md', 400, X2, T2), _, fail)
    ->  pt_in('stopped after 400 ms', T2, Says2), pt_in('index.lock', T2, Names2)
    ;   X2 = none, Says2 = no, Names2 = no
    ),
    pt_there(R, '.git/index.lock', There2),
    check('a git that is stopped at its limit says so, whatever its hook printed, and names a lock that it left', X2-Says2-Names2, 124-yes-There2),
    pt_sh('timeout -k 10 10 true', _, X3), pt_sh('find targets/slow/.git -name "*.lock"; rm -f targets/slow/.git/*.lock', L3, _),
    (   X3 =:= 0 -> check('and takes its lock away', L3, '')
    ;   format("     (skipped: no timeout(1) that ends git with a SIGTERM)~n")
    ),
    pt_sh('mkdir shim2', 0), pt_file('shim2/timeout', ['#!/bin/sh', 'exit 125']), pt_sh('chmod +x shim2/timeout', 0), pt_path(shim2, Shim),
    getenv('PATH', Path0), format(atom(Path), '~w:~w', [Shim, Path0]), setenv('PATH', Path), ignore(nb_delete('$wp_timeout')),
    wp_git_run(R, 'commit -m stopped -- README.md', 400, X5, T5),
    setenv('PATH', Path0), ignore(nb_delete('$wp_timeout')),
    pt_in('stopped after 400 ms and left its lock', T5, E5),
    check('where there is no timeout(1) git is killed at the limit, and the text names the lock that it leaves', X5-E5, 124-yes),
    pt_double(21, a, Long), atom_concat('log --grep=', Long, Args),
    wp_git_run(R, Args, 400, X4, T4), pt_in('git could not be started with a command line of 2', T4, E4),
    ( atom_length(T4, N4), N4 < 1000 -> Short4 = yes ; Short4 = no ),
    check('one that cannot be started, its command line is too long, says so too', X4-E4-Short4, 127-yes-yes).

%% the text A 2 ** N times
pt_double(N, A, B) :- ( N =:= 0 -> B = A ; atom_concat(A, A, A1), N1 is N - 1, pt_double(N1, A1, B) ).

%% test/bugyguard/stores.pl -- what bugyguard keeps and reads back: the run
%% history, the regression store and the artifact manifest.
%%
%%     cocolog -s test/bugyguard/stores.pl      from this repository's root
%%
%% No model is called: a task gets its sheet, or the reply of a stub. Every
%% file stands below one scratch directory, which goes at the end. A section
%% that stops before its end is a red check of its own.

:- use_module('test/prelude.pl').
:- use_module('coding/workflow/repo_task.pl').
:- use_module('coding/workflow/patch_apply.pl').
:- use_module('coding/workflow/patch_batch.pl').
:- use_module('coding/workflow/review.pl').
:- use_module('coding/workflow/history.pl').
:- use_module('coding/workflow/regression.pl').
:- use_module('coding/workflow/manifest.pl').
:- use_module(library(reasoning/reason)).
:- use_module(library(reasoning/live)).
:- use_module(library(json)).
:- use_module(library(process)).
:- use_module(library(stream)).

main :-
    so_environment,
    scratch(Root),
    nb_setval('$so_root', Root),
    so_dir(home0, H0), setenv('HOME', H0),      % the default stores are below it
    so_repo(repo, ['README.md'-'initial\n', 'pkg/keep.txt'-'a directory\n'], _),
    forall(member(S, [so_digests, so_links, so_left_out, so_own_manifest,
                      so_regression_file, so_regression_replay,
                      so_damaged, so_many_tasks, so_empty_value,
                      so_history_file, so_one_run, so_one_directory,
                      so_commits, so_expected_exit, so_ids,
                      so_where_it_ran, so_default_store, so_never_ran,
                      so_unwritable, so_no_summary, so_unreadable,
                      so_no_dot, so_two_kinds, so_beside, so_endpoint]),
           so_case(S)),
    so_remove(Root),
    checks_done.

so_case(S) :-
    (   catch(once(S), E, ( format("     ~w: ~w~n", [S, E]), fail ))
    ->  true
    ;   check(S, 'it stopped', 'it ran to its end')
    ),
    flush_output.

%% nothing of this machine: no key, no store of the user, no git settings
so_environment :-
    forall(member(V, ['REASON_LIVE_KEY', 'ANTHROPIC_API_KEY', 'OPENAI_API_KEY',
                      'BUGYGUARD_HISTORY', 'BUGYGUARD_REGRESSIONS',
                      'BUGYGUARD_CACHE_DIR', 'XDG_STATE_HOME']),
           unsetenv(V)),
    setenv('GIT_CONFIG_GLOBAL', '/dev/null'),
    setenv('GIT_CONFIG_NOSYSTEM', 1),
    retractall(reason_live_stub(_, _, _)).

%% ---- what the sections share -------------------------------------------

so_path(Rel, Path) :-
    nb_getval('$so_root', Root),
    atomic_list_concat([Root, '/', Rel], Path).

so_dir(Rel, Dir) :- so_path(Rel, Dir), make_directory(Dir).

so_file(Dir, Name, File) :- atomic_list_concat([Dir, '/', Name], File).

so_remove(Dir) :-
    sub_atom(Dir, _, _, _, coco_cocolog_test_),
    sub_atom(Dir, 0, 1, _, '/'),
    sh_join(['rm -rf -- ''', Dir, ''''], Cmd),
    shell(Cmd, _, _).

so_text(File, Text) :- atom_codes(Text, Cs), write_file_from_codes(File, Cs).

so_bytes(File, Bytes) :-
    open(File, write, S, [type(binary)]),
    forall(member(B, Bytes), put_byte(S, B)),
    close(S).

so_read(File, Text) :-
    (   catch(read_file_to_codes(File, Cs), _, fail)
    ->  atom_codes(Text, Cs)
    ;   Text = 'no file'
    ).

so_json(File, J) :-
    (   catch(( read_file_to_codes(File, Cs), json_parse(Cs, J0) ), _, fail)
    ->  J = J0
    ;   J = json([])
    ).

%% so_get(+J, +Path, -V): a field, or the field of a field for a list of names;
%% none where there is none
so_get(J, Path, V) :- is_list(Path), !, so_down(Path, J, V).
so_get(J, Key, V) :- so_down([Key], J, V).

so_down([], J, J).
so_down([K|Ks], J, V) :-
    ( J = json(_) -> wp_json_get(J, K, none, V1) ; V1 = none ),
    so_down(Ks, V1, V).

so_gets(J, Keys, Vs) :- findall(V, ( member(K, Keys), so_get(J, K, V) ), Vs).

%% so_run(+Goal, -Pass, -Q): Goal without its last argument, the report. A
%% run that raises or fails has none.
so_run(Goal, Pass, Q) :-
    (   catch(call(Goal, R), E, true)
    ->  (   nonvar(E) -> Pass = error(E), Q = json([])
        ;   R = wp_report(Pass, Q, _, _, _, _)
        )
    ;   Pass = failed, Q = json([])
    ).

%% a program of the tool, as a user starts it, with its artifacts in cli
so_cli(File, Args, Ms, Text, Exit) :-
    cocolog(C), so_path(cli, Out),
    sh_join([C, ' -s ', File, ' -- --out ''', Out, ''' ', Args, ' 2>&1'], Cmd),
    shell(Cmd, Text, Exit, Ms).

so_repo(Rel, Files, Dir) :-
    so_dir(Rel, Dir),
    forall(member(F-T, Files),
           ( so_file(Dir, F, P), file_directory_name(P, D),
             ( exists_directory(D) -> true ; make_directory(D) ), so_text(P, T) )),
    sh_join(['cd ''', Dir, ''' && git init -q && git config user.name t && git config user.email t@localhost',
             ' && git add -A && git commit -q -m first'], Cmd),
    shell(Cmd, _, 0).

%% so_lines(+File, +Rows, +End): a JSONL file. A row is a JSON term or the
%% text of a line; End is newline, or none for a last line without one.
so_lines(File, Rows, End) :-
    findall(T,
            ( member(R, Rows),
              ( R = json(_) -> json_codes(R, Cs), atom_codes(T, Cs) ; T = R ) ),
            Ts),
    atomic_list_concat(Ts, '\n', Text0),
    ( End == newline -> atom_concat(Text0, '\n', Text) ; Text = Text0 ),
    so_text(File, Text).

so_records(File, Records) :-
    so_read(File, Text),
    atomic_list_concat(Ls, '\n', Text),
    findall(R,
            ( member(L, Ls), L \== '',
              ( catch(json_parse(L, R), _, fail) -> true ; R = L ) ),
            Records).

so_record(Repo, Task, Cmd, Expect,
          json([ts-1, repo-Repo, task_id-Task, command-Cmd, expect_exit-Expect, exit-1])).

%% the sheet of positive_even with this formula
so_sheet(Value, T) :-
    format(atom(T), '{"functions":[{"name":"positive_even","params":[{"name":"n","type":"int","min":-1000000000,"max":1000000000}],"result":"bool","computation":{"kind":"formula","value":"~w"},"examples":[{"args":[2],"value":true},{"args":[4],"value":true},{"args":[-3],"value":false},{"args":[0],"value":false}]}]}', [Value]).

so_wrong('n > 0').
so_right('(n > 0) and ((n rem 2) == 0)').

so_says(Assertion, Cmd) :-
    sh_join(['PYTHONPATH=src python3 -B -c "import positive_even; assert ', Assertion, '"'], Cmd).

%% so_spec(+Id, +Sheet, +More, -Spec): a dry run of the task positive_even in
%% the shared repository. Sheet is the formula of its sheet, or model for
%% none; a pair of More is taken before the one that stands here.
so_spec(Id, Sheet, More, json(Pairs)) :-
    so_path(repo, Repo),
    ( Id == none -> Ids = [] ; Ids = [id-Id] ),
    ( Sheet == model -> Sheets = [] ; so_sheet(Sheet, T), json_parse(T, J), Sheets = [sheets-J] ),
    so_says('positive_even.positive_even(2)', Test),
    append([Ids, Sheets, More,
            [objective-'positive even', repo-Repo,
             prompt-'positive_even(n: int) -> bool: true when n is positive and even.',
             name-positive_even, method-plan, repairs-0, targets-[python],
             paths-json([python-'src/positive_even.py']), test_cmd-Test,
             dry_run- @(true)]], Pairs).

%% so_task(+Name, +Spec, +Options, -Pass, -Q): its artifacts are in Name
so_task(Name, Spec, Options, Pass, Q) :-
    so_path(Name, Out),
    append(Options, [out(Out), cache(off), history_file(off)], Os),
    so_run(workflow_repo_task_run(Spec, Os), Pass, Q).

%% ---- the manifest ------------------------------------------------------

so_manifest(Dir, Action, Options, Pass, Q) :-
    so_run(workflow_manifest_run([dir(Dir), action(Action)|Options]), Pass, Q).

%% Bytes-Digest of a file in the manifest of Dir
so_row(Dir, Path, Row) :-
    so_file(Dir, 'manifest.json', F), so_json(F, J), so_get(J, files, Rows),
    (   is_list(Rows), member(R, Rows), so_get(R, path, Path)
    ->  so_get(R, bytes, B), so_get(R, sha256, H), Row = B-H
    ;   Row = none
    ).

so_digests :-
    section('the manifest: the digest of every byte'),
    so_dir(digests, D1),
    so_file(D1, 'nul.bin', F1), so_bytes(F1, [0'A, 0'B, 0, 0'C, 0'D, 0'E, 0'F]),
    so_file(D1, 'word.txt', F2), so_bytes(F2, [0xC3, 0xA9, 10]),
    so_file(D1, 'plain.txt', F3), so_text(F3, 'hello\n'),
    so_manifest(D1, create, [], P1, _),
    so_row(D1, 'nul.bin', R1), so_row(D1, 'word.txt', B2-_), so_row(D1, 'plain.txt', R3),
    check('a file with a NUL has the digest of all its bytes', P1-R1,
          true-(7-'7d568b73f015e879494ae4ab960caeb50a9349eb0ac789766e6eb61d809ead03')),
    check('bytes counts bytes: a letter of two bytes and a newline are three', B2, 3),
    check('a plain text has the digest that it always had', R3,
          6-'5891b5b522d5df086d0ff0b110fbd9d21bb4fc7163af34d08286a2e846f6be03'),
    so_manifest(D1, verify, [], P4, Q4), so_get(Q4, verified, V4),
    check('the files as they were are verified', P4-V4, true-3),
    so_bytes(F1, [0'A, 0'B, 0, 0'C, 0'D, 0'E, 0'G]),
    so_manifest(D1, verify, [], P5, Q5), so_get(Q5, changed_files, C5),
    check('a change behind a NUL is found', P5-C5, false-['nul.bin']),
    so_dir('digests/big', D6), so_file(D6, 'big.txt', F6),
    numlist(1, 70000, Ns6), findall(0'a, member(_, Ns6), Cs6), write_file_from_codes(F6, Cs6),
    so_manifest(D6, create, [], P6, _), so_row(D6, 'big.txt', R6),
    check('a file of 70000 bytes has its digest', P6-R6,
          true-(70000-'66915c0872933db504e7578828dd85b7e74a4e0a061f9756793b89c4151bd4b5')),
    findall(Name-Same,
            ( member(Name-Cs7, [empty-[], nul-[0'A, 0, 0'B], long-Cs6, letters-[0xE9, 0x20AC, 10]]),
              so_path('digests/codes', F7), write_file_from_codes(F7, Cs7),
              (   catch(( wp_codes_sha256(Cs7, H7), wp_file_sha256(F7, H8) ), _, fail), H7 == H8
              ->  Same = one
              ;   Same = two
              ) ), Sames),
    check('codes and the file of their bytes have one digest', Sames,
          [empty-one, nul-one, long-one, letters-one]).

so_links :-
    section('the manifest: links, pipes, directories'),
    so_dir(links, D0), so_dir('links/run', D1),
    so_file(D1, 'a.txt', A1), so_text(A1, abc),
    so_file(D1, 'b.txt', B1), so_text(B1, same),
    so_file(D0, 'out.txt', O1), so_text(O1, same),
    so_manifest(D1, create, [], P1, _),
    sh_join(['cd ''', D1, ''' && rm b.txt && ln -s ../out.txt b.txt && mkfifo pipe && ln -s nowhere gone'], Cmd1),
    shell(Cmd1, _, E1),
    so_manifest(D1, verify, [], P2, Q2), so_gets(Q2, [verified, changed_files, extra_files], Vs2),
    check('a link in a file''s place is a change, though it leads to the same text; a pipe and a dangling link are extra',
          [P1, E1, P2|Vs2], [true, 0, false, 1, ['b.txt'], [gone, pipe]]),
    so_manifest(D1, create, [], P3, _),
    so_manifest(D1, verify, [], P4, Q4), so_get(Q4, verified, V4),
    check('a directory with links and a pipe is verified', [P3, P4, V4], [true, true, 4]),
    sh_join(['cd ''', D1, ''' && rm gone && ln -s elsewhere gone'], Cmd5), shell(Cmd5, _, _),
    so_manifest(D1, verify, [], P5, Q5), so_get(Q5, changed_files, C5),
    check('a link is known by its text', P5-C5, false-[gone]),
    so_dir('links/loop', D6), so_file(D6, 'a.txt', A6), so_text(A6, abc),
    sh_join(['cd ''', D6, ''' && ln -s . up1 && ln -s . up2'], Cmd6), shell(Cmd6, _, _),
    sh_join(['--create --dir ''', D6, ''''], Args6),
    so_cli('coding/workflow/bugyguard_manifest.pl', Args6, 20000, T6, E6),
    ( sub_atom(T6, _, _, _, 'files=3 ') -> N6 = three ; N6 = T6 ),
    check('two links to their own directory are two files: no walk without end', E6-N6, 0-three),
    so_dir('links/shut', D7), so_dir('links/shut/in', D8), so_file(D8, 'a.txt', A8), so_text(A8, abc),
    sh_join(['chmod 000 ''', D8, ''' && ls ''', D8, ''''], Cmd8), shell(Cmd8, _, E8),
    (   E8 == 0
    ->  format("     (skipped: a directory that cannot be read, for this user reads every one)~n", [])
    ;   so_manifest(D7, create, [], P9, Q9), so_get(Q9, error, W9),
        check('a directory that cannot be read is an error', P9, false),
        has('the error names the directory that cannot be read', '/links/shut/in', W9)
    ),
    sh_join(['chmod 755 ''', D8, ''''], Cmd9), shell(Cmd9, _, _).

so_left_out :-
    section('the manifest: what it leaves out'),
    so_dir(left, D1), so_dir('left/work', _), so_dir('left/work/repo', R1),
    so_dir('left/work/repo/.git', G1), so_dir('left/logs', L1),
    so_file(G1, index, I1), so_text(I1, one), so_file(R1, 'a.py', A1), so_text(A1, 'a = 1\n'),
    so_file(L1, 'one.log', O1), so_text(O1, one), so_file(D1, 'logs.txt', T1), so_text(T1, text),
    so_manifest(D1, create, [], P1, _),
    so_text(I1, two),
    so_manifest(D1, verify, [], P2, Q2), so_get(Q2, verified, V2),
    check('the index that git writes again is no change of the run', [P1, P2, V2], [true, true, 3]),
    so_dir('left/hooks', D5), so_dir('left/hooks/.git', G5), so_file(G5, index, I5), so_text(I5, one),
    so_file(G5, config, C5), so_text(C5, 'bare = false\n'),
    so_manifest(D5, create, [], P5, _), so_text(I5, two), so_manifest(D5, verify, [], P6, _),
    so_text(C5, 'hooksPath = /x\n'), so_manifest(D5, verify, [], P7, Q7), so_get(Q7, changed_files, C7),
    check('another file of git''s own is the run''s: a change of its config is found', [P5, P6, P7, C7],
          [true, true, false, ['.git/config']]),
    sh_join(['rm -rf -- ''', D5, ''''], Cmd7), shell(Cmd7, _, _),
    so_dir(inside, D8), so_file(D8, 'a.txt', A8), so_text(A8, abc), so_manifest(D8, create, [out(D8)], P8, _),
    findall(P9, ( member(O9, [[out(D8)], []]), so_manifest(D8, verify, O9, P9, _) ), Ps9),
    so_file(D8, 'sub/summary.json', S10), so_dir('inside/sub', _), so_text(S10, '{"kind":"suite"}\n'),
    so_manifest(D8, verify, [], P10, Q10), so_get(Q10, extra_files, X10),
    check('the summary of a call is no file of the directory, another summary.json is', [P8, Ps9, P10, X10],
          [true, [true, true], false, ['sub/summary.json']]),
    so_text(O1, two), so_file(L1, 'new.log', N3), so_text(N3, new),
    findall(P3-V3, ( member(Name3, [logs, 'logs/', './logs']),
                     so_manifest(D1, verify, [ignore([Name3])], P3, Q3), so_get(Q3, verified, V3) ), Ps3),
    check('an ignored directory is ignored with all that is below it, and no name that begins as it does', Ps3,
          [true-2, true-2, true-2]),
    so_manifest(D1, verify, [], P4, Q4), so_gets(Q4, [changed_files, extra_files], C4),
    check('with nothing ignored both changes are seen', P4-C4, false-[['logs/one.log'], ['logs/new.log']]).

so_own_manifest :-
    section('the manifest: whose file it is, and rows that say nothing'),
    so_dir(web, D1), so_file(D1, 'manifest.json', M1),
    findall(P1-Kept1,
            ( member(Text1, ['{}\n', '{"name":"my app"}\n', '// my app\n{"name":"my app"}\n']),
              so_text(M1, Text1), so_manifest(D1, create, [], P1, _), so_read(M1, Now1),
              ( Now1 == Text1 -> Kept1 = kept ; Kept1 = lost ) ),
            Ps1),
    check('a create does not write over the manifest.json of another program', Ps1,
          [false-kept, false-kept, false-kept]),
    so_manifest(D1, create, [], _, Q1), so_get(Q1, error, W1), so_read(M1, T1),
    has('its error names the file', '/web/manifest.json', W1),
    so_path('m3.json', M3), so_manifest(D1, create, [manifest(M3)], P3, _),
    so_manifest(D1, verify, [manifest(M3)], P4, Q4), so_get(Q4, verified, V4),
    check('under another name the manifest is made, and has a row for that file', [P3, P4, V4], [true, true, 1]),
    so_right(Right), so_spec('M-1', Right, [manifest- @(true)], Spec5),
    so_task(web, Spec5, [], P5, Q5), so_get(Q5, error, C5), so_read(M1, T5),
    check('a task that is to be sealed there does not begin, and leaves the file', [P5, T5], [false, T1]),
    has('its error names the file that stands there', 'manifest.json', C5),
    so_spec('M-1', Right, [review_gate- @(false)], Spec5a), so_task(web, Spec5a, [], P5a, _), so_read(M1, T5a),
    check('one that seals nothing passes, and leaves it too', [P5a, T5a], [true, T1]),
    cocolog(C5b), sh_join([C5b, ' -s coding/workflow/bugyguard_review.pl -- --run ''', D1, ''' --manifest 2>&1'], Cmd5),
    shell(Cmd5, T5b, E5, 60000), so_read(M1, T5c),
    check('a review that is to seal it accepts it and leaves the file', [E5, T5c], [0, T1]),
    has('the review says that the run is not sealed', 'the run is not sealed', T5b),
    so_path(plain2, F6), so_text(F6, x), atom_concat(F6, '/m.json', M6),
    so_manifest(D1, create, [manifest(M6)], P6, Q6), so_get(Q6, error, W6),
    check('a manifest that cannot be written is an error', P6, false),
    has('the error says which manifest cannot be written', '/plain2/m.json', W6),
    so_dir(cut, D6), so_file(D6, 'a.txt', A6), so_text(A6, abc), so_file(D6, 'manifest.json', M6b),
    so_manifest(D6, create, [], P6a, _), so_read(M6b, Whole6), sub_atom(Whole6, 0, 90, _, Cut6), so_text(M6b, Cut6),
    so_manifest(D6, verify, [], P6b, _), so_manifest(D6, create, [], P6c, _), so_manifest(D6, verify, [], P6d, _),
    check('a manifest that was cut as it was written is made again', [P6a, P6b, P6c, P6d], [true, false, true, true]),
    so_dir(rows, D7), so_path('m7.json', M7),
    findall(P7,
            ( member(Rows7, [[], ['a row'], [json([bytes-0, sha256-x])], [json([path-5, bytes-0, sha256-x])]]),
              length(Rows7, N7),
              so_lines(M7, [json([tool-bugyguard, kind-manifest, file_count-N7, total_bytes-0, files-Rows7])], newline),
              so_manifest(D7, verify, [manifest(M7)], P7, _) ),
            Ps7),
    check('a manifest of no files verifies an empty directory; one with a row that names no file does not', Ps7,
          [true, false, false, false]),
    so_path(rows_way, W8), sh_join(['ln -s ''', D7, ''' ''', W8, ''''], Cmd8), shell(Cmd8, _, _),
    so_file(D7, 'a.txt', A8), so_text(A8, abc), so_file(D7, 'm.json', M8),
    so_manifest(W8, create, [manifest(M8)], P8, _), so_manifest(W8, verify, [manifest(M8)], P9, Q9), so_get(Q9, extra_files, X9),
    check('the manifest is no file of the directory, whatever way leads to the two', [P8, P9, X9], [true, true, []]).

%% ---- the regression store ----------------------------------------------

so_regressions(File, Action, Options, Pass, Q) :-
    so_run(workflow_regressions_run([regression_file(File), action(Action)|Options]), Pass, Q).

so_regression_file :-
    section('the regression store: lines, clears, backups, transfers'),
    so_path('store1.jsonl', S1), so_path('import1.jsonl', I1),
    so_record('/r', t1, 'true 1', 0, R1), so_record('/r', t2, 'true 2', 0, R2),
    so_record('/r', t3, 'true 3', 0, R3), so_record('/r', t4, 'true 4', 0, R4),
    so_lines(S1, [R1, R2], none), so_lines(I1, [R3], none),
    so_regressions(S1, import, [import_file(I1)], P1, _), so_records(S1, L1),
    check('an import after a last line with no newline keeps both records', P1-L1, true-[R1, R2, R3]),
    so_path('store2.jsonl', S2), so_lines(S2, [R1], none),
    rg_append_record(S2, R4), so_records(S2, L2),
    check('a check that is recorded after such a line is a line of its own', L2, [R1, R4]),
    Odd = '{"repo":"/r","task_id":"t1","command":"true 5","exit":99999999999999999999}',
    so_path('store3.jsonl', S3), so_lines(S3, [R1, Odd, R2, R3], newline),
    so_regressions(S3, clear, [task_id(t1)], P4, Q4), so_regressions(S3, clear, [task_id(t2)], P5, Q5),
    so_read(S3, T5), so_lines(I1, [Odd, R3], newline), so_read(I1, W5),
    check('a clear keeps a line that it cannot read, byte for byte', [P4, P5, T5], [true, true, W5]),
    so_get(Q4, backup_path, B4), so_get(Q5, backup_path, B5),
    so_records(B4, L4), so_records(B5, L5),
    check('two clears leave two backups, each the store before it', [L4, L5], [[R1, Odd, R2, R3], [Odd, R2, R3]]),
    so_regressions(S3, clear, [], P6, _), so_read(S3, T6),
    check('a clear with no filter takes every line', P6-T6, true-''),
    so_path('store4.jsonl', S7), so_lines(S7, [R1, R2], newline), so_read(S7, T7),
    so_regressions(S7, export, [export_file(S7), task_id(t1)], P7, _), so_read(S7, T8),
    check('an export onto the store itself is refused, and the store stays',
          P7-T8, error(rg_error('export_file is the regression store itself'))-T7),
    so_regressions(S7, export, [export_file(I1), task_id(t1)], P9, _), so_records(I1, L9),
    check('an export to another file is made', P9-L9, true-[R1]),
    so_regressions(S7, clear, [task_id(json([]))], P10, _), so_read(S7, T10),
    check('a filter that is no text is refused, and nothing is cleared',
          P10-T10, error(rg_error('the filter task_id does not take json([])'))-T7).

so_regression_replay :-
    section('the regression store: replay, and how a repository is written'),
    so_path(repo, Repo), nb_getval('$so_root', Root),
    so_path('store5.jsonl', S1),
    numlist(1, 200, Ns),
    findall(R, ( member(N, Ns), format(atom(C), 'true ~d', [N]), so_record(Repo, t, C, 0, R) ), Rs),
    so_record(Repo, t, false, 0, Last), append(Rs, [Last], All),
    so_lines(S1, All, newline),
    so_regressions(S1, replay, [repo(Repo)], P1, Q1), so_gets(Q1, [replayed, replay_failed], N1),
    check('a replay runs every stored check: the last of 201 fails', P1-N1, false-[201, 1]),
    so_regressions(S1, replay, [repo(Repo), limit(3)], P2, Q2), so_gets(Q2, [replayed, replay_failed], N2),
    check('a replay takes the limit that is given', P2-N2, true-[3, 0]),
    so_path('no-store.jsonl', S3),
    sh_join(['--replay --file ''', S3, ''' --repo ''', Repo, ''''], Args3),
    so_cli('coding/workflow/bugyguard_regressions.pl', Args3, 20000, T3, E3),
    has('a replay of a store that is not there says so', 'there is no regression store', T3),
    check('a replay of a store that is not there does not pass', E3, 1),
    so_regressions(S3, stats, [], P4, Q4), so_gets(Q4, [file_exists, entries], N4),
    check('the statistics of a store that is not there are none', P4-N4, true-[@(false), 0]),
    so_path(way, Way), sh_join(['ln -s ''', Repo, ''' ''', Way, ''''], Cmd5), shell(Cmd5, _, _),
    atom_concat(Repo, '/', Slash5), atom_concat(Root, '/links/../repo', Dots5),
    working_directory(Here, Root),
    findall(M5,
            ( member(W5, [Repo, Slash5, Dots5, repo, Way]),
              so_regressions(S1, list, [repo(W5), limit(0)], _, Q5), so_get(Q5, matched, M5) ),
            Ms5),
    so_regressions(S1, list, [repo(Root)], _, Q6), so_get(Q6, matched, M6),
    working_directory(_, Here),
    check('a repository is found with a slash at its end, with .., relative and through a link', Ms5, [201, 201, 201, 201, 201]),
    check('another directory is not that repository', M6, 0).

so_damaged :-
    section('the regression store: records that do not read, and records that disagree'),
    so_path(repo, Repo), so_path('store12.jsonl', S1),
    so_record(Repo, 'D-1', true, 0, R1),
    Glued = '{"repo":"/other","comm{"repo":"/r","task_id":"D-1","command":"false"}',
    so_lines(S1, [R1, Glued], newline),
    so_right(Right), so_spec('D-1', Right, [regressions- @(true), regression_file-S1], Spec1),
    so_task(damaged, Spec1, [], P1, Q1), so_gets(Q1, [[regressions, loaded], [regressions, invalid]], N1),
    check('a task says how many lines of its store are no record', P1-N1, true-[1, 1]),
    so_regressions(S1, replay, [repo(Repo)], P2, Q2), so_gets(Q2, [replay_passed, replay_failed, invalid], N2),
    check('a replay does not pass over such a line', P2-N2, false-[1, 0, 1]),
    so_regressions(S1, stats, [], P3, Q3), so_gets(Q3, [entries, invalid], N3),
    check('the statistics count it', P3-N3, true-[1, 1]),
    so_lines(S1, [R1], newline), so_regressions(S1, replay, [repo(Repo)], P4, _),
    check('without that line the replay passes', P4, true),
    so_record(Repo, 'D-1', 'exit 1', 0, R5), so_record(Repo, 'D-1', 'exit 1', 1, R6),
    findall(P5-N5,
            ( member(Rs5, [[R5, R1, R6], [R6, R1, R5]]), so_lines(S1, Rs5, newline),
              so_regressions(S1, replay, [repo(Repo)], P5, Q5), so_gets(Q5, [replay_passed, replay_failed], N5) ),
            Ps5),
    check('of two records of one check with two expected exits the newest is replayed', Ps5, [true-[2, 0], false-[1, 1]]),
    R6 = json([_|Ps6]), so_lines(S1, [json([ts-2|Ps6])], newline), so_path('older.jsonl', F6), so_lines(F6, [R5], newline),
    so_regressions(S1, import, [import_file(F6)], _, Q6), so_get(Q6, imported, N6),
    so_regressions(S1, replay, [repo(Repo)], P6, _), so_task(older, Spec1, [], P6b, Q6b), so_get(Q6b, [regressions, checks], Rows6),
    so_commands(Rows6, Cs6),
    check('an older record that is imported after the newest is not the newest', [N6, P6, P6b, Cs6], [1, true, true, ['exit 1'-1]]),
    so_lines(S1, [json([ts-1, repo-Repo, task_id-t, expect_exit-0, exit-1])], newline),
    so_regressions(S1, replay, [repo(Repo)], P7, _),
    check('a record with no command is no check that passed', P7, false).

%% The work of a list of the tasks, counted in inferences: no clock.
so_many_tasks :-
    section('the regression store: as many tasks as records'),
    so_path('store13.jsonl', S1),
    findall(I,
            ( member(N, [200, 400]), numlist(1, N, Ks),
              findall(R, ( member(K, Ks), format(atom(T), 't~d', [K]), so_record('/r', T, true, 0, R) ), Rs),
              so_lines(S1, Rs, newline),
              statistics(inferences, I0), so_regressions(S1, stats, [], _, Q), statistics(inferences, I1),
              so_get(Q, tasks, Ts), length(Ts, N), I is I1 - I0 ),
            Is),
    ( Is = [A, B], B < 3 * A -> Grows = 'as their number' ; Grows = Is ),
    check('the statistics of twice as many tasks take twice the work', Grows, 'as their number').

%% A shell variable that is not set, where a command line has a value. The
%% default stores of these programs are below the HOME of this section.
so_empty_value :-
    section('the command lines: an empty value'),
    ( getenv('HOME', Home) -> true ; Home = none ),
    so_dir(home3, H1), setenv('HOME', H1), atom_concat(H1, '/.local/state/bugyguard', D1), wp_mkdir_p(D1),
    so_file(D1, 'history.jsonl', HF), so_file(D1, 'regressions.jsonl', RF),
    Row1 = json([ts-1, kind-prompt, repo-'/a', task_id-t1, command-true]),
    Row2 = json([ts-2, kind-bundle, repo-'/b', task_id-t2, command-true]),
    so_lines(HF, [Row1, Row2], newline), so_lines(RF, [Row1, Row2], newline),
    History = 'coding/workflow/bugyguard_history.pl', Regressions = 'coding/workflow/bugyguard_regressions.pl',
    findall(Opt-Exit-Left,
            ( member(p(Program, Store, Opts),
                     [p(History, HF, ['--file', '--kind', '--repo', '--task', '--task-id']),
                      p(Regressions, RF, ['--file', '--repo', '--task'])]),
              member(Opt, Opts),
              sh_join([Opt, ' '''' --clear'], Args), so_cli(Program, Args, 20000, _, Exit),
              so_records(Store, L), length(L, Left) ),
            Outs),
    check('a clear with an empty value is refused, and nothing is cleared', Outs,
          ['--file'-1-2, '--kind'-1-2, '--repo'-1-2, '--task'-1-2, '--task-id'-1-2,
           '--file'-1-2, '--repo'-1-2, '--task'-1-2]),
    so_cli(History, '--task t1 --clear', 20000, _, E2), so_records(HF, L2),
    so_cli(Regressions, '--task t2 --clear', 20000, _, E3), so_records(RF, L3),
    sh_join(['--export --export-file ', HF], Args4), so_cli(History, Args4, 20000, T4, E4),
    ( Home == none -> unsetenv('HOME') ; setenv('HOME', Home) ),
    check('a clear with a value clears what it names', [E2, L2, E3, L3], [0, [Row2], 0, [Row1]]),
    check('a refusal of the history is a sentence', E4-T4, 1-'error: export_file is the history itself').

%% ---- the history -------------------------------------------------------

so_history(File, Action, Options, Pass, Q) :-
    so_run(workflow_history_run([history_file(File), action(Action)|Options]), Pass, Q).

so_history_file :-
    section('the history: limits, filters, clears'),
    so_path('h1.jsonl', H1),
    E1 = json([ts-1900000000, kind-prompt, pass- @(true), task_id-'12']),
    E2 = json([ts-1900000001, kind-'repo-task', pass- @(false), task_id-'B-1']),
    E3 = json([kind-bundle, pass- @(true), task-'an old one']),
    Rows = [E1, 'no record', E2, E3],
    so_lines(H1, Rows, newline), so_read(H1, T1),
    so_history(H1, stats, [limit(0)], P1, Q1), so_gets(Q1, [entries, recent], N1),
    check('a limit of 0 shows no row', P1-N1, true-[3, []]),
    findall(Key-Out,
            ( member(F, [until('2026-01-01'), since(yesterday), pass(no), dry_run(maybe),
                         kind(json([])), task_id(json([]))]),
              F =.. [Key, _],
              so_lines(H1, Rows, newline),
              so_history(H1, clear, [F], P2, _), so_read(H1, T2),
              ( T2 \== T1 -> Out = cleared ; P2 = error(hist_error(_)) -> Out = refused ; Out = P2 ) ),
            Outs),
    check('a filter that cannot be read is refused, and nothing is cleared', Outs,
          [until-refused, since-refused, pass-refused, dry_run-refused, kind-refused, task_id-refused]),
    so_lines(H1, Rows, newline),
    so_history(H1, clear, [until(1)], P3, Q3), so_get(Q3, removed, N3),
    check('an entry with no time is in no range of time', P3-N3, true-0),
    so_history(H1, list, [task_id(12)], _, Q4), so_get(Q4, records, L4),
    so_history(H1, list, [pass('false')], _, Q5), so_get(Q5, records, L5),
    check('a number is the text of a task''s id, and a text can say false', L4-L5, [E1]-[E2]),
    so_history(H1, clear, [kind(prompt)], P6, Q6), so_history(H1, clear, [kind(bundle)], P7, Q7),
    so_records(H1, L7), so_get(Q6, backup_path, B6), so_get(Q7, backup_path, B7),
    so_records(B6, L8), so_records(B7, L9),
    check('two clears leave what they do not match, and two backups', [P6, P7, L7, L8, L9],
          [true, true, ['no record', E2], Rows, ['no record', E2, E3]]),
    so_read(H1, T10), so_history(H1, export, [export_file(H1), kind(none_such)], P10, _), so_read(H1, T11),
    check('an export onto the history itself is refused, and the history stays',
          P10-T11, error(hist_error('export_file is the history itself'))-T10).

%% One task with one model call (a stub): what its three entries add up to
so_one_run :-
    section('the history: one run, one call'),
    so_path('h2.jsonl', H1), so_path(repo, Repo),
    so_right(Right), so_sheet(Right, Sheet1),
    assertz(reason_live_stub('positive_even(n: int)', plan, Sheet1)),
    so_spec('B-1', model, [], Spec1),
    so_task(one, Spec1, [history_file(H1)], P1, _),
    retractall(reason_live_stub(_, _, _)),
    so_history(H1, stats, [], _, Q1),
    so_get(Q1, kinds, Ks1), findall(K, ( member(KR, Ks1), so_get(KR, kind, K) ), Ks2), msort(Ks2, Kinds),
    check('a task has an entry of its own, one of its bundle and one of its prompt', P1-Kinds,
          true-[bundle, prompt, 'repo-task']),
    so_gets(Q1, [[metrics, calls], passed, failed], Ms1),
    check('the totals count its one call and its one result', Ms1, [1, 1, 0]),
    so_history(H1, stats, [kind(prompt)], _, Q3), so_gets(Q3, [[metrics, calls], passed], Ms3),
    check('the totals of its prompt alone are the same', Ms3, [1, 1]),
    atom_concat(Repo, '/', Repo4),
    so_history(H1, list, [repo(Repo4)], _, Q4), so_get(Q4, records, L4),
    findall(K, ( member(KR, L4), so_get(KR, kind, K) ), Ks4),
    check('the task''s entry is found by its repository', Ks4, ['repo-task']),
    so_records(H1, L5), findall(R, ( member(E, L5), so_failed_bundle(E, R) ), L6),
    so_path('h3.jsonl', H3), so_lines(H3, L6, newline),
    so_history(H3, stats, [pass(true)], _, Q6), so_gets(Q6, [entries, [metrics, calls], passed], Ms6),
    check('a filter that leaves out the bundle between the two changes no total', Ms6, [2, 1, 1]),
    so_read(H1, T5), ( atom_concat(T6, '\n', T5) -> true ; T6 = T5 ), so_text(H1, T6),
    so_apply(apply1, H1, P7),
    so_history(H1, stats, [], _, Q7), so_gets(Q7, [entries, invalid, runs], Ms7),
    check('the entry of a patch apply after a last line with no newline spoils none, and is a run of its own', P7-Ms7,
          true-[4, 0, 2]),
    so_records(H1, L8), findall(K8-C8, ( member(E8, L8), so_gets(E8, [kind, commit_hash], [K8, C8]) ), Cs8),
    check('a run that commits nothing names no commit, though the repository has one', Cs8,
          [prompt-'', bundle-'', 'repo-task'-'', 'patch-apply'-'']).

%% Two runs of one call each that wrote into one directory: of the first one
%% the task failed after its bundle had passed.
so_one_directory :-
    section('the history: two runs in one directory'),
    so_path('h7.jsonl', H1),
    findall(E, ( member(T-P, [1- @(false), 2- @(true)]), so_run_entries(T, P, Es), member(E, Es) ), Rows),
    so_lines(H1, Rows, newline),
    findall(F-N,
            ( member(F, [all, pass(true), pass(false), kind(bundle)]),
              ( F == all -> Os = [] ; Os = [F] ),
              so_history(H1, stats, Os, _, Q), so_gets(Q, [runs, [metrics, calls]], N) ),
            Got),
    check('each run is counted once, by the outermost of its entries that match', Got,
          [all-[2, 2], pass(true)-[2, 2], pass(false)-[1, 1], kind(bundle)-[2, 2]]),
    so_history(H1, stats, [], _, Q2), so_get(Q2, [metrics, total_seconds], Sec2),
    check('the seconds of 0.1 and 0.2 are 0.3', Sec2, 0.3).

so_run_entries(Ts, Pass, [Prompt, Bundle, Task]) :-
    One = json([calls-1, prompt_tokens-0, completion_tokens-0, seconds-0]),
    None = json([calls-0, prompt_tokens-0, completion_tokens-0, seconds-0]),
    Sec is Ts / 10.0,
    Prompt = json([ts-Ts, kind-prompt, pass- @(true), tokens-One, seconds-Sec, artifacts-'o/tasks/task-1',
                   parent-json([kind-bundle, artifacts-o])]),
    Bundle = json([ts-Ts, kind-bundle, pass- @(true), tokens-None, tokens_of_tasks-One, seconds-Sec, artifacts-o,
                   parent-json([kind-'repo-task', artifacts-o])]),
    Task = json([ts-Ts, kind-'repo-task', pass-Pass, tokens-None, tokens_of_tasks-One, seconds-Sec, artifacts-o]).

so_commits :-
    section('the history: a run that commits'),
    so_repo(commits, ['README.md'-'initial\n'], Repo), so_path(commit1, Out1), so_path('h8.jsonl', H1),
    so_right(Right), so_sheet(Right, T1), json_parse(T1, J1),
    so_run(workflow_prompt_run('positive_even(n: int) -> bool: true when n is positive and even.',
                               [out(Out1), sheets(J1), name(positive_even), method(plan), repairs(0), targets([python]),
                                write_dir(Repo), commit_message('the right one'), history_file(H1), cache(off)]), P1, _),
    so_head(Repo, Head1), so_records(H1, L1), findall(C1, ( member(E1, L1), so_get(E1, commit_hash, C1) ), Cs1),
    check('the entry of a prompt names the commit that it made', P1-Cs1, true-[Head1]).

so_head(Repo, Head) :-
    sh_join(['git -C ''', Repo, ''' rev-parse HEAD'], Cmd), shell(Cmd, Head, _).

so_failed_bundle(json(Ps), json(Qs)) :-
    (   memberchk(kind-bundle, Ps)
    ->  findall(K-V, ( member(K-V0, Ps), ( K == pass -> V = @(false) ; V = V0 ) ), Qs)
    ;   Qs = Ps
    ).

%% so_apply(+Name, +History, -Pass): a dry-run apply of the patch of so_one_run
so_apply(Name, History, Pass) :-
    so_path(repo, Repo), so_path(one, Run), so_path(Name, Out),
    so_says('positive_even.positive_even(2)', Test),
    Spec = json([run-Run, repo-Repo, test_cmd-Test, dry_run- @(true)]),
    so_run(workflow_patch_apply(Spec, [out(Out), history_file(History)]), Pass, _).

%% ---- tasks with stored checks ------------------------------------------

so_expected_exit :-
    section('a stored check and its expected exit'),
    so_path('store6.jsonl', S1), so_path(repo, Repo),
    so_wrong(Wrong), so_right(Right), so_sheet(Right, Sheet1),
    so_says('positive_even.positive_even(3)', Odd),
    More = [regressions- @(true), regression_file-S1,
            acceptance-[json([name-odd_is_refused, cmd-Odd, expect_exit-1])]],
    so_path('h6.jsonl', H1), assertz(reason_live_stub('EXPECTED EXIT: 1', workflow_test_repair, Sheet1)),
    so_spec('B-1', Wrong, [test_repairs-1|More], Spec1), so_task(exit1, Spec1, [history_file(H1)], P1, _),
    retractall(reason_live_stub(_, _, _)),
    so_records(S1, L1), so_commands(L1, Cs1),
    check('a repair is asked for the exit that the check expects, and the check is stored with it', P1-Cs1, true-[Odd-1]),
    so_history(H1, stats, [], _, Q1), so_gets(Q1, [runs, [metrics, calls]], N1),
    check('the totals count the call of a repair, which no entry of a prompt has', N1, [1, 1]),
    so_record(Repo, 'B-0', Odd, 1, A1), so_record(Repo, 'B-0', Odd, 0, B1), so_lines(S1, [A1, B1|L1], newline),
    so_spec('B-0', Wrong, More, Spec1b), so_task(exit1b, Spec1b, [], P1b, Q1b), so_get(Q1b, [regressions, recorded], N1b),
    so_regressions(S1, replay, [repo(Repo), task_id('B-0')], _, Q1c), so_get(Q1c, replay, Rows1c), so_commands(Rows1c, Cs1c),
    check('an expected exit that was corrected and corrected back is stored again, and the replay has it', [P1b, N1b, Cs1c],
          [false, 1, [Odd-1]]),
    so_record(Repo, 'B-1', Odd, 0, A2),
    so_record(Repo, 'B-1', 'true # both', 1, B2), so_record(Repo, 'B-1', 'true # both', 0, C2),
    append([A2, B2, C2], L1, All2), so_lines(S1, All2, newline),
    so_spec('B-1', Right, More, Spec2), so_task(exit2, Spec2, [], P2, Q2),
    so_get(Q2, [regressions, checks], Rows2), so_commands(Rows2, Cs2),
    check('a stored record does not contradict the task''s own check, and of two the newest holds', P2-Cs2,
          true-['true # both'-0]),
    so_spec(none, Right, More, Spec3), so_task(exit3, Spec3, [], P3, Q3), so_get(Q3, error, W3),
    check('a task with no id has no stored checks', P3, false),
    has('a task with no id is told that stored checks need one', 'regressions need the id of the task', W3).

so_ids :-
    section('the id of a task, and the name of its store'),
    so_path('store14.jsonl', S1), so_path('h9.jsonl', H1), so_wrong(Wrong), so_right(Right),
    More = [regressions- @(true), regression_file-S1],
    so_spec(7, Wrong, [acceptance-[false]|More], Spec1), so_task(id1, Spec1, [history_file(H1)], P1, Q1),
    so_gets(Q1, [task_id, [regressions, recorded]], N1),
    so_spec(8, Right, More, Spec2), so_task(id2, Spec2, [], P2, Q2), so_get(Q2, [regressions, loaded], N2),
    check('a number is the id of a task, and its checks are not those of another number', [P1, N1, P2, N2],
          [false, ['7', 1], true, 0]),
    so_history(H1, stats, [task_id(7), kind('repo-task')], _, Q3), so_get(Q3, entries, N3),
    check('the history finds the task by that number', N3, 1),
    so_spec('', Right, More, Spec4), so_task(id4, Spec4, [], P4, Q4), so_get(Q4, error, W4),
    check('an empty id is none', P4, false),
    has('a task with an empty id is told that stored checks need one', 'regressions need the id of the task', W4),
    so_spec('B-9', Right, [regressions- @(true), regression_file-[S1]], Spec5), so_task(id5, Spec5, [], P5, Q5), so_get(Q5, error, W5),
    check('a store whose name is no text is not taken for the default one', P5, false),
    has('the error names the field', '"regression_file" must be a text', W5).

so_commands(Rows, Cs) :-
    ( is_list(Rows) -> Rs = Rows ; Rs = [] ),
    findall(C-X, ( member(R, Rs), so_get(R, command, C), so_get(R, expect_exit, X) ), Cs).

so_where_it_ran :-
    section('a replay runs a check where it ran'),
    so_repo(where_repo, ['README.md'-'initial\n'], Repo),
    so_path('store7.jsonl', S1), so_wrong(Wrong), so_right(Right),
    so_says('not positive_even.positive_even(3)', Check),
    More = [repo-Repo, write_dir-pkg, regressions- @(true), regression_file-S1, acceptance-[Check]],
    so_spec('B-2', Wrong, More, Spec1),
    so_task(where1, Spec1, [], P1, Q1), so_get(Q1, [regressions, recorded], N1),
    check('the wrong program in pkg fails its check, which is stored', P1-N1, false-1),
    so_spec('B-2', Right, [dry_run- @(false), commit_message-'the right one'|More], Spec2),
    so_task(where2, Spec2, [], P2, Q2), so_gets(Q2, [git_committed, [regressions, loaded]], N2),
    check('the right one goes into pkg/src, a directory that is not there yet, and is committed', P2-N2, true-[@(true), 1]),
    so_regressions(S1, replay, [repo(Repo)], P3, Q3), so_gets(Q3, [replay_passed, replay_failed], N3),
    check('the replay of the stored check passes in pkg', P3-N3, true-[1, 0]),
    so_path('where_repo/pkg/src/positive_even.py', F4), so_text(F4, 'def positive_even(n):\n    return n > 0\n'),
    so_regressions(S1, replay, [repo(Repo)], P4, Q4), so_gets(Q4, [replay_passed, replay_failed], N4),
    check('the replay fails when the program is wrong again', P4-N4, false-[0, 1]),
    sh_join(['rm -rf -- ''', Repo, '/pkg'''], Cmd5), shell(Cmd5, _, _),
    so_regressions(S1, replay, [repo(Repo)], P5, Q5), so_get(Q5, replay, Rows5),
    findall(T5, ( member(R5, Rows5), so_get(R5, log_tail, T5) ), Ts5), atomic_list_concat(Ts5, ' ', Tail5),
    check('the replay fails when the directory is gone', P5, false),
    has('the row of a replay with no directory says why', 'there is no directory', Tail5),
    so_path(repo, Repo6), so_path('store10.jsonl', S6),
    so_path(where3, Out6), so_path(where4, Out7), so_path(where5, Out8), so_path('h5.jsonl', H8),
    so_spec('B-6', Wrong, [write_dir-pkg], Spec6), so_task(where3, Spec6, [], P6, _),
    so_says('positive_even.positive_even(2)', Test6),
    Asked = [repo-Repo6, test_cmd-Test6, acceptance-[Check], dry_run- @(true),
             regressions- @(true), regression_file-S6],
    so_run(workflow_patch_apply(json([run-Out6, task_id-one|Asked]),
                                [out(Out7), history_file(off)]), P7, _),
    so_run(workflow_patch_batch_run(json([runs-[Out6], task_id-two|Asked]),
                                    [out(Out8), history_file(H8)]), P8, _),
    so_records(S6, L6), findall(T6-D6, ( member(R6, L6), so_get(R6, task_id, T6), so_get(R6, dir, D6) ), Ds6),
    check('a patch apply and a patch batch store where their checks ran', [P6, P7, P8, Ds6],
          [true, false, false, [one-pkg, two-pkg]]),
    so_records(H8, L8), findall(C8, ( member(E8, L8), so_get(E8, commit_hash, C8) ), Cs8),
    check('a batch that commits nothing names no commit', Cs8, ['']).

so_default_store :-
    section('the default regression store'),
    ( getenv('HOME', Home) -> true ; Home = none ),
    so_dir(home, H1), setenv('HOME', H1),
    so_wrong(Wrong), so_says('not positive_even.positive_even(3)', Check),
    so_spec('B-3', Wrong, [regressions- @(true), acceptance-[Check]], Spec1),
    so_task(home1, Spec1, [], P1, Q1), so_gets(Q1, [[regressions, file], [regressions, recorded]], N1),
    atom_concat(H1, '/.local/state/bugyguard/regressions.jsonl', Store1),
    so_records(Store1, L1), length(L1, M1),
    check('a task that names no store uses the one below HOME, and says its name', [P1, N1, M1], [false, [Store1, 1], 1]),
    unsetenv('HOME'),
    so_task(home2, Spec1, [], P2, Q2), so_get(Q2, error, W2),
    ( Home == none -> true ; setenv('HOME', Home) ),
    check('a task with no HOME and no name for its store fails', P2, false),
    has('a task with no HOME says what to give', 'no regression store: give regression_file', W2).

so_never_ran :-
    section('a check that never ran'),
    so_path('store8.jsonl', S1),
    so_spec('B-4', 'n >', [regressions- @(true), regression_file-S1,
                           acceptance-[true, json([name-three, cmd-'exit 3', expect_exit-3])]], Spec1),
    so_task(never, Spec1, [], P1, Q1), so_get(Q1, [regressions, recorded], N1), so_read(S1, T1),
    check('a refused sheet runs no check, and stores none as failed', [P1, N1, T1], [false, 0, 'no file']),
    so_path(repo, Repo), so_record(Repo, 'B-4', 'true # stored', 0, R2), so_lines(S1, [R2], newline),
    so_task(never2, Spec1, [], P2, Q2), so_gets(Q2, [[regressions, added], [regressions, recorded]], N2),
    so_path(never2, Out2), so_run(workflow_review_run(Out2, []), P3, Q3), so_get(Q3, checks, Rows3),
    findall(V3, ( member(Row3, Rows3), so_gets(Row3, [name, pass], ['regressions_artifact', V3]) ), Vs3),
    check('the review refuses such a run, and not for its stored check that did not run', [P2, N2, P3, Vs3],
          [false, [1, 0], false, [@(true)]]).

%% a store below a plain file: no user can make it
so_unwritable :-
    section('a store that cannot be written'),
    so_path(plain, F1), so_text(F1, x), atom_concat(F1, '/h.jsonl', H1), atom_concat(F1, '/r.jsonl', S1),
    so_wrong(Wrong), so_right(Right), so_sheet(Right, Sheet1), so_says('positive_even.positive_even(3)', Odd),
    assertz(reason_live_stub('TEST REPAIR REQUEST', workflow_test_repair, Sheet1)),
    so_spec('B-5', Wrong, [test_repairs-1, regressions- @(true), regression_file-S1,
                           acceptance-[json([name-odd_is_refused, cmd-Odd, expect_exit-1])]], Spec1),
    so_task(unwritable, Spec1, [history_file(H1)], P1, Q1),
    retractall(reason_live_stub(_, _, _)),
    so_gets(Q1, [[regressions, recorded], [review, accepted]], N1), so_get(Q1, [regressions, error], W1),
    so_path('unwritable/task.json', T1), ( exists_file(T1) -> F2 = there ; F2 = none ),
    check('a task that a repair put right passes, though neither store can be written', [P1, N1, F2],
          [true, [0, @(true)], there]),
    has('the report of the task says that its check is not stored', 'the regression store cannot be written', W1),
    so_apply(apply2, H1, P2),
    check('a patch apply passes without its history too', P2, true).

%% A directory for the summary below a plain file: no user can make it. What
%% the program did stands, so its report has to come out.
so_no_summary :-
    section('a summary that cannot be written'),
    so_path(plain3, F1), so_text(F1, x), atom_concat(F1, '/out', Out1),
    so_path('h10.jsonl', H1), so_path('store15.jsonl', S1), so_record('/r', t, true, 0, R1),
    so_lines(H1, [json([ts-1, kind-prompt])], newline), so_lines(S1, [R1], newline),
    so_history(H1, clear, [out(Out1)], P2, Q2), so_gets(Q2, [removed, backup_path], [N2, B2]), so_records(B2, L2),
    check('a clear of the history reports what it removed, and where it is', [P2, N2, L2], [true, 1, [json([ts-1, kind-prompt])]]),
    so_regressions(S1, clear, [out(Out1)], P3, Q3), so_gets(Q3, [removed, backup_path], [N3, B3]), so_records(B3, L3),
    check('a clear of the regression store does so too', [P3, N3, L3], [true, 1, [R1]]),
    so_dir(sum4, D4), so_file(D4, 'a.txt', A4), so_text(A4, abc),
    so_manifest(D4, create, [out(Out1)], P4, Q4), so_get(Q4, file_count, N4),
    so_manifest(D4, verify, [manifest(F1), out(Out1)], P5, Q5), so_get(Q5, error, W5),
    check('a manifest is made and said, and one that is none is refused with its reason', [P4, N4, P5, W5],
          [true, 1, false, 'manifest is not readable JSON']),
    so_right(Right), so_sheet(Right, T6), assertz(reason_live_stub('positive_even(n: int)', plan, T6)),
    so_path(log6, Out6), atom_concat(F1, '/live.log', Log6), setenv('REASON_LIVE_LOG', Log6),
    so_run(workflow_prompt_run('positive_even(n: int) -> bool: true when n is positive and even.',
                               [out(Out6), name(positive_even), method(plan), repairs(0), targets([python]),
                                history_file(off), cache(off)]), P6, _),
    unsetenv('REASON_LIVE_LOG'), retractall(reason_live_stub(_, _, _)),
    check('a reply of the model is used though its log cannot be written', P6, true).

so_unreadable :-
    section('a store that cannot be read'),
    so_path('h11.jsonl', H1), so_path('store16.jsonl', S1), so_record('/r', t, true, 0, R1),
    so_lines(H1, [json([ts-1, kind-prompt])], newline), so_lines(S1, [R1], newline),
    sh_join(['chmod 000 ''', H1, ''' ''', S1, ''' && cat ''', H1, ''' 2>/dev/null'], Cmd1), shell(Cmd1, _, E1),
    (   E1 == 0
    ->  format("     (skipped: a file that cannot be read, for this user reads every one)~n", [])
    ;   findall(Said,
                ( member(A, [list, clear]), member(K, [h, r]),
                  ( K == h -> so_history(H1, A, [], P, _) ; so_regressions(S1, A, [], P, _) ),
                  ( P = error(B), B =.. [_, M], atom(M), sub_atom(M, _, _, _, 'cannot be read') -> Said = said ; Said = P ) ),
                Ss),
        check('the error says that the store cannot be read', Ss, [said, said, said, said])
    ).

%% ---- files of every kind in a repository -------------------------------

so_no_dot :-
    section('a repository with files that have no suffix, and a long file'),
    numlist(1, 2000, Ns1),
    findall(L, ( member(N, Ns1), format(atom(L), '# line ~d, a caf\xE9\ of a long file that the task writes again~n', [N]) ), Ls1),
    atomic_list_concat(Ls1, Long),
    so_repo(plain_names, ['LICENSE'-'free\n', 'Makefile'-'all:\n', 'docs/notes'-'none\n',
                          'src/positive_even.py'-Long], Repo1),
    so_right(Right), so_spec(none, Right, [repo-Repo1, replace- @(true)], Spec1),
    so_task(no_dot, Spec1, [], P1, _),
    check('a task in such a repository passes, with no id too', P1, true),
    so_path('no_dot/changes.patch', C1), ( exists_file(C1) -> size_file(C1, N1) ; N1 = 0 ),
    ( N1 > 65536 -> Big = yes ; Big = N1 ),
    so_path(no_dot, Out1), so_run(workflow_review_run(Out1, []), P2, _),
    check('a patch of more than 64 KB is accepted by the review', Big-P2, yes-true),
    findall(Same,
            ( member(D2, ['no_dot/', 'no_dot/tasks/task-1/']),
              atom_concat(D2, 'patch.json', J2), so_path(J2, F2), so_json(F2, PJ2), so_get(PJ2, bytes, B2),
              atom_concat(D2, 'changes.patch', P2b), so_path(P2b, C2), size_file(C2, N2),
              ( B2 == N2 -> Same = bytes ; Same = B2-N2 ) ),
            Sames),
    check('the bytes of a patch with letters of two bytes are those of its file', Sames, [bytes, bytes]),
    so_path(no_dot_apply, Out3), so_path('store11.jsonl', S3),
    Spec3 = json([run-Out1, repo-Repo1, dry_run- @(true), regressions- @(true), regression_file-S3]),
    so_run(workflow_patch_apply(Spec3, [out(Out3), history_file(off)]), P3, Q3), so_get(Q3, error, W3),
    check('the patch of a task with no id has no stored checks', P3, false),
    has('the apply of the patch of a task with no id says why', 'regressions need the id of the task', W3).

%% ---- one artifact directory for two runs --------------------------------

%% The task of so_expected_exit that a repair put right is in exit1, and the
%% apply of so_one_run in apply1.
so_two_kinds :-
    section('a directory that a run of another kind has used'),
    so_path(one, Run1), so_path(exit1, Out1), so_path(repo, Repo), so_path('store17.jsonl', S1),
    Spec1 = json([run-Run1, repo-Repo, task_id-other, test_cmd-true, dry_run- @(true),
                  regressions- @(true), regression_file-S1]),
    so_file(Out1, 'acceptance.json', A1), so_read(A1, T1),
    so_run(workflow_patch_apply(Spec1, [out(Out1), history_file(off)]), P1, Q1), so_get(Q1, error, W1), so_read(A1, T1b),
    ( exists_file(S1) -> N1 = stored ; N1 = none ), ( T1 == T1b -> K1 = kept ; K1 = changed ),
    check('a patch apply in the directory of a task stores none of its failed checks', P1-N1, false-none),
    has('it is refused', 'name another artifact directory', W1), check('and the evidence of the task stays', K1, kept),
    so_right(Right), so_spec('S-1', Right, [], Spec2), so_task(apply1, Spec2, [], P2, Q2), so_get(Q2, error, W2),
    check('a task is not reviewed by the closure of the apply before it', P2-W2, true-''),
    so_spec('S-2', Right, [manifest- @(true)], Spec3), so_task(sealed3, Spec3, [], P3, Q3), so_get(Q3, [manifest, created], C3),
    so_path(app4, Out4), so_says('positive_even.positive_even(2)', Test4),
    Spec4 = json([run-Run1, repo-Repo, test_cmd-Test4, dry_run- @(true), manifest- @(true)]),
    so_run(workflow_patch_apply(Spec4, [out(Out4), history_file(off)]), P4, Q4), so_get(Q4, [manifest, created], C4), so_apply(app4, off, P4b),
    check('a task has its manifest, and an apply is not held to the manifest of the one before it', [P3, C3, P4, C4, P4b],
          [true, @(true), true, @(true), true]),
    so_dir(app5, D5), so_file(D5, 'manifest.json', M5), so_text(M5, '{"name":"my app"}\n'),
    so_apply(app5, off, P5), so_apply(app5, off, P6), so_read(M5, T6),
    check('two applies leave the manifest.json of another program', [P5, P6, T6], [true, true, '{"name":"my app"}\n']),
    %% sealed3 holds the closure of the task S-2, apply1 the one of a task too
    so_sheet(Right, T7), json_parse(T7, J7), Ask = 'positive_even(n: int) -> bool: true when n is positive and even.',
    so_path(sealed3, Out7), Opts7 = [sheets(J7), name(positive_even), method(plan), repairs(0), targets([python]), history_file(off), cache(off)],
    so_run(workflow_prompt_run(Ask, [out(Out7)|Opts7]), P7, _), so_reviewed(Out7, V7),
    check('a prompt is not reviewed as the task before it', P7-V7, true-[prompt, accepted]),
    so_path(apply1, Out8), so_run(workflow_bundle_run(json([tasks-[json([prompt-Ask, name-positive_even, sheets-J7])]]), [out(Out8), method(plan), repairs(0), targets([python]), history_file(off), cache(off)]), P8, _), so_reviewed(Out8, V8),
    check('nor is a bundle', P8-V8, true-[bundle, accepted]),
    so_dir(paid, D9), so_file(D9, 'campaign.json', F9), so_text(F9, '{"tool":"bugyguard","kind":"campaign","rows":[{"name":"a"}]}'),
    so_run(workflow_prompt_run(Ask, [out(D9)|Opts7]), P9, _), so_reviewed(D9, V9),
    so_file(D9, 'campaign.json.bak', B9), ( exists_file(B9) -> so_read(B9, T9) ; T9 = none ),
    check('a prompt keeps the report of the campaign before it under another name', [P9, V9, T9],
          [true, [prompt, accepted], '{"tool":"bugyguard","kind":"campaign","rows":[{"name":"a"}]}']).

so_reviewed(Dir, [Mode, Verdict]) :-
    so_run(workflow_review_run(Dir, []), _, Q), so_get(Q, mode, Mode), so_get(Q, verdict, Verdict).

%% ---- two processes ------------------------------------------------------

%% A shell loop appends to both stores while they are cleared. Each of its
%% lines has a number, and it says at its end how many it wrote. `env true' is
%% a short wait, which every system has.
so_beside :-
    section('a clear beside a run that appends'),
    so_dir(beside, D), so_file(D, 'h.jsonl', H), so_file(D, 'r.jsonl', R),
    so_file(D, stop, Stop), so_file(D, count, Count),
    numlist(1, 1500, Ns),
    findall(json([ts-N, kind-campaign, pass- @(true), repo-'/a', task_id-t, command-true]), member(N, Ns), Old),
    so_lines(H, Old, newline), so_lines(R, Old, newline),
    so_file(D, 'loop.sh', Sh), sh_join(['cd ''', D, ''''], Cd),
    fixture(Sh, [Cd, 'i=0', 'while test ! -e stop && test $i -lt 20000; do', '  i=$((i+1))',
                 '  l="{\\"ts\\":9,\\"kind\\":\\"prompt\\",\\"repo\\":\\"/b\\",\\"n\\":$i}"',
                 '  echo "$l" >> h.jsonl', '  echo "$l" >> r.jsonl', '  test $((i % 4)) -ne 0 || env true', 'done',
                 'echo $i > count.new', 'mv count.new count']),
    size_file(H, Size0), sh_join(['sh ''', Sh, ''''], Start), spawn(Start, Pid),
    proc_until(( size_file(H, Size1), Size1 > Size0 ), 20000, 10),
    so_history(H, clear, [kind(campaign)], P1, Q1), so_regressions(R, clear, [repo('/a')], P2, Q2),
    so_text(Stop, x), proc_until(exists_file(Count), 20000, 10), proc_stop(Pid),
    so_read(Count, C0), atomic_list_concat([C1|_], '\n', C0), atom_number(C1, N1),
    so_get(Q1, removed, R1), so_get(Q2, removed, R2),
    check('the clears take what they match', [P1, R1, P2, R2], [true, 1500, true, 1500]),
    findall(Lost,
            ( member(F, [H, R]),
              sh_join(['cat ''', F, ''' ''', F, '''.bak* | grep -o ''"n":[0-9]*'' | sort -u | wc -l'], Cmd),
              shell(Cmd, T, _),
              re_replace_atom(' ', '', T, T1), atom_number(T1, Kept), Lost is N1 - Kept ), Losts),
    check('no line of the other process is in neither the store nor the backup', Losts, [0, 0]),
    findall(Names,
            ( member(F, [h, r]), sh_join(['cd ''', D, ''' && echo ', F, '.*'], Cmd3), shell(Cmd3, Names, _) ),
            Left),
    check('nothing but the backup is left beside a store', Left, ['h.jsonl h.jsonl.bak', 'r.jsonl r.jsonl.bak']).

%% ---- the same through the endpoint -------------------------------------

%% One child asks every question, each on a line: the status of the reply and
%% the fields that are asked for.
so_endpoint :-
    section('the endpoint''s two routes'),
    so_path('asks.pl', F1), so_path(repo, Repo), so_dir(code, Code1),
    so_path(plain4, F0), so_text(F0, x), atom_concat(F0, '/log', Log1),
    so_path('h4.jsonl', H1), so_path('store9.jsonl', S1),
    so_lines(H1, [json([ts-1900000000, kind-prompt, pass- @(true), task_id-'12']),
                  json([kind-bundle, pass- @(true)])], newline),
    so_record(Repo, t, 'true 1', 0, R1), so_record(Repo, t, 'true 2', 0, R2), so_lines(S1, [R1, R2], newline),
    History = '/v1/bugyguard/history', Regressions = '/v1/bugyguard/regressions',
    Asks = [ask(History, json([file-H1, action-clear, until-'2026-01-01']), [ok, removed]),
            ask(History, json([file-H1, action-clear, pass-no]), [ok, removed]),
            ask(History, json([file-H1, action-clear, failed-no]), [ok, removed]),
            ask(History, json([file-H1, action-clear, task_id-json([a-1])]), [ok, removed]),
            ask(History, json([file-H1, action-clear, kind-[prompt]]), [ok, removed]),
            ask(History, json([file-H1, action-stats, kind- @(null)]), [ok, entries]),
            ask(Regressions, json([file-S1, action-clear, task_id-json([a-1])]), [ok, removed]),
            ask(Regressions, json([file-S1, action-stats]), [ok, entries]),
            ask(History, json([file-H1, action-list, task_id-12]), [ok, entries, runs]),
            ask(Regressions, json([file-S1, action-replay, repo-Repo]), [ok, replayed, limit]),
            ask(History, json([file-H1, action-stats, repo-repo]), [ok]),
            ask(History, json([file-5, action-stats]), [ok]),
            ask(History, json([file-[H1], action-clear]), [ok]),
            ask(History, json([file-H1, action-clear, task_id-'']), [ok]),
            ask(History, json([file-H1, action-clear, until-'']), [ok]),
            ask(History, json([file-H1, action-stats, task_id-'', until-'']), [ok, entries]),
            ask(Regressions, json([regression_file-json([a-1]), action-clear]), [ok]),
            ask(Regressions, json([file-S1, action-clear, repo-'']), [ok]),
            ask(Regressions, json([file- @(null), regression_file-S1, action-stats]), [ok, entries]),
            ask('/v1/bugyguard/task', json([repo-Repo, regression_file-'store.jsonl']), [ok]),
            log('CODING_ENDPOINT_TRACE', ep_again_trace(request(post, '/', [], http(1, 1), [], []), again, 200)),
            log('CODING_ENDPOINT_TRACE', ep_trace(request(post, '/', [], http(1, 1), [], []), 0, m, m, low, chat, 0, 0,
                                                  false, 1, 0, 200, stop, usage(0, 0, 0, 0, 0), 0)),
            log('CODING_ENDPOINT_IR_LOG', ep_ir_log(1, question, answer)),
            log('CODING_ENDPOINT_CLAIMS_LOG', ep_claims_log(key, [], 0, 0, 0))],
    findall(L, ( member(A, Asks), format(atom(L), ':- ~q.', [A]) ), Ls),
    format(atom(LogFact), 'log_file(~q).', [Log1]),
    append([':- use_module(''coding/endpoint/httpd_core.pl'').', ':- use_module(library(json)).',
            'ask(Path, Body, Keys) :-', '    json_codes(Body, Cs),',
            '    (   httpd_page(Path, request(post, Path, [], http(1, 1), [authorization-''Bearer t''], Cs), reply(Status, _, Out)),',
            '        json_parse(Out, J)',
            '    ->  findall(V, ( member(K, Keys), wp_json_get(J, K, none, V) ), Vs), format("~q~n", [Status-Vs])',
            '    ;   format("none~n", [])', '    ).', LogFact,
            'log(Env, Goal) :- log_file(F), setenv(Env, F), ( catch(Goal, _, fail) -> format("goes on~n") ; format("lost~n") ), unsetenv(Env).',
            ':- nb_setval(''$ep_restate_backend'', done).'|Ls], ['main.'], Lines),
    fixture(F1, Lines),
    setenv('CODING_ENDPOINT_TOKEN', t), setenv('CODING_ENDPOINT_CODE_DIR', Code1),
    %% a store that a request does not name is below HOME
    cocolog(C), sh_join(['HOME=''', Code1, ''' ', C, ' -s ''', F1, ''' 2>/dev/null'], Cmd1), shell(Cmd1, T1, _, 60000),
    unsetenv('CODING_ENDPOINT_TOKEN'), unsetenv('CODING_ENDPOINT_CODE_DIR'),
    atomic_list_concat(Got, '\n', T1),
    length(Clears, 8), length(Rest, 3), length(Named, 9),
    ( append([Clears, Rest, Named, Logs], Got) -> true ; Clears = Got, Rest = [], Named = [], Logs = [] ),
    Refused = '200-[@(false),none]', Whole = '200-[@(true),2]',
    check('a clear with a filter that cannot be read is refused, and the entries stay', Clears,
          [Refused, Refused, Refused, Refused, Refused, Whole, Refused, Whole]),
    check('a number is a task''s id; a replay with no limit has none; a repository is an absolute path', Rest,
          ['200-[@(true),1,1]', '200-[@(true),2,@(null)]', '400-[none]']),
    Bad = '400-[none]',
    check('a store that is no text, or no absolute path, is refused, and so is a clear with an empty filter', Named,
          [Bad, Bad, Bad, Bad, Whole, Bad, Bad, Whole, Bad]),
    check('a log that cannot be written loses no answer of the endpoint', Logs, ['goes on', 'goes on', 'goes on', 'goes on']).

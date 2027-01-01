%% coding/workflow/regression.pl -- persistent regression acceptance corpus.
%%
%% rg_setup(+Spec, +Options, +Repo, +TaskId, +BaseCmd, +Extra0, -Extra, -RegInfo)
%% rg_finalize(+Out, +Repo, +TaskId, +GitBefore, +AcceptanceJson, +RunInfo)
%%
%% Repository tasks with regression/regressions true load stored failing
%% acceptance checks for the same repository and task id from a JSONL store
%% (default ~/.local/state/bugyguard/regressions.jsonl, override with
%% regression_file or BUGYGUARD_REGRESSIONS), append them to the acceptance
%% matrix as named regression-N checks, and record any failing non-base
%% checks from the run (plus repair attempt failures) back into the store
%% with reproduction command, expected exit, actual exit, log tail, revision,
%% artifact directory and dir, the directory below the repository where the
%% command ran. Out/regressions.json summarizes replay outcomes and newly
%% recorded defects; its error says why none could be recorded, and its
%% invalid how many lines of the store are no record.

:- use_module('coding/workflow/prompt_workflow.pl').
:- use_module(library(json)).
:- use_module(library(os)).
:- use_module(library(process)).

rg_setup(Spec, Options, Repo, TaskId, BaseCmd, Extra0, Extra, RegInfo) :-
    rg_enabled(Spec, Options, Enabled),
    rg_store_file(Spec, Options, File0),
    (   Enabled == true
    ->  rg_need_id(Spec, TaskId),
        rg_need_file(Spec),
        rg_file(File0, File),
        rg_load_store(File, Records, NInvalid),
        rg_say_invalid(File, NInvalid, 'the checks in them do not run'),
        findall(R, ( member(R, Records),
                     rg_matches(R, Repo, TaskId) ), Matching0),
        rg_in_time(Matching0, Matching1),
        rg_from_here(Options, Repo, Matching1, Matching),
        length(Matching, NLoaded),
        rg_existing_commands(Extra0, BaseCmd, Existing),
        rg_regression_items(Matching, Existing, 1, Items, AddedRows),
        append(Extra0, Items, Extra),
        length(Items, NAdded),
        wp_bool_json(true, EnabledJ),
        RegInfo = json([enabled-EnabledJ, file-File, loaded-NLoaded,
                        invalid-NInvalid,
                        added-NAdded, added_checks-AddedRows,
                        base_cmd-BaseCmd])
    ;   Extra = Extra0,
        wp_bool_json(false, EnabledJ),
        RegInfo = json([enabled-EnabledJ, file-File0, loaded-0,
                        added-0, added_checks-[], base_cmd-BaseCmd])
    ).

%% rg_spec_id(+Spec, +Key, +Default, -Id): the id that a spec gives under Key,
%% as text. A number is an id, as the history's filter reads it; an empty text
%% is none.
rg_spec_id(Spec, Key, Default, Id) :-
    wp_json_get(Spec, Key, '', V), rg_atom(V, A),
    ( A == '' -> Id = Default ; Id = A ).

%% The stored checks are one task's. task, apply and batch are the ids of a
%% task that gives none: with one of them, each such task of the repository
%% would be held to the checks of all the others.
rg_need_id(Spec, TaskId) :-
    (   memberchk(TaskId, [task, apply, batch]),
        \+ ( member(Key, [id, task_id]), rg_spec_id(Spec, Key, '', TaskId) )
    ->  throw(rg_error('regressions need the id of the task: "id", or "task_id" of a patch apply or batch'))
    ;   true
    ).

%% A name of the store that is no text is no name for the default store.
rg_need_file(Spec) :-
    wp_json_get(Spec, regression_file, '', V),
    (   ( atom(V) ; string(V) ; V == @(null) )
    ->  true
    ;   format(atom(M), '"regression_file" must be a path, not ~w', [V]),
        throw(rg_error(M))
    ).

rg_enabled(Spec, Options, Enabled) :-
    rg_spec_bool(Spec, regressions, false, R0),
    rg_spec_bool(Spec, regression, R0, R1),
    wp_opt(Options, regressions, none, ROpt),
    (   ROpt == none
    ->  Enabled = R1
    ;   wp_switch_norm(ROpt, Enabled)
    ).

rg_spec_bool(Spec, Key, Default, B) :-
    (   Spec = json(Pairs),
        memberchk(Key-V, Pairs), V \== @(null)
    ->  (   memberchk(V, [@(true), true, on, yes]) -> B = true
        ;   memberchk(V, [@(false), false, off, no]) -> B = false
        ;   format(atom(Msg), '"~w" must be true or false, not ~w', [Key, V]),
            throw(rg_error(Msg))
        )
    ;   B = Default
    ).

rg_store_file(Spec, Options, File) :-
    wp_opt(Options, regression_file, '', O0),
    rg_atom(O0, OptFile),
    (   OptFile \== ''
    ->  File = OptFile
    ;   rg_spec_regression_file(Spec, SpecFile)
    ->  File = SpecFile
    ;   getenv('BUGYGUARD_REGRESSIONS', Env),
        Env \== '', rg_atom(Env, EFile), EFile \== ''
    ->  File = EFile
    ;   File = ''
    ).

rg_spec_regression_file(Spec, File) :-
    Spec = json(Pairs),
    memberchk(regression_file-V, Pairs),
    rg_atom(V, File),
    File \== ''.

rg_default_store(File) :-
    (   getenv('HOME', Home), rg_atom(Home, HomeA), HomeA \== ''
    ->  atom_concat(HomeA, '/.local/state/bugyguard/regressions.jsonl', File)
    ;   throw(rg_error('no regression store: give regression_file, BUGYGUARD_REGRESSIONS or HOME'))
    ).

%% rg_load_store(+File, -Records, -Invalid): Invalid is how many lines are
%% no record. A store that is not there has none of either.
rg_load_store(File, Records, Invalid) :-
    (   \+ exists_file(File)
    ->  Records = [], Invalid = 0
    ;   wp_store_read(File, Records0, Invalid0)
    ->  Records = Records0, Invalid = Invalid0
    ;   format(atom(M), 'the regression store cannot be read: ~w', [File]),
        throw(rg_error(M))
    ).

%% A line that an append left half written, or that holds two records in one,
%% can be the check that refuses the program: who passes by it says so.
rg_say_invalid(File, Invalid, Effect) :-
    (   Invalid =:= 0
    ->  true
    ;   format(user_error, "warning: ~d line(s) of the regression store ~w cannot be read: ~w~n",
               [Invalid, File, Effect])
    ).

rg_file(File0, File) :-
    ( File0 == '' -> rg_default_store(File) ; File = File0 ).

rg_matches(json(Pairs), Repo, TaskId) :-
    memberchk(task_id-T0, Pairs),
    rg_atom(T0, T),
    T == TaskId,
    memberchk(repo-R0, Pairs),
    rg_atom(R0, R),
    wp_same_dir(R, Repo).

%% rg_from_here(+Options, +Repo, +Records, -Here): a stored check runs in the
%% directory where it was recorded, as in a replay. The checks of this run
%% run in target_workspace(Dir) of the Options: where that is another one, the
%% command goes to its own first. (`./': CDPATH has no say in it.) A record of
%% an earlier version does not say where it ran.
rg_from_here(Options, Repo, Records, Here) :-
    wp_opt(Options, target_workspace, '', Workspace),
    (   Workspace == ''
    ->  Here = Records
    ;   rg_run_dir(Repo, json([target_workspace-Workspace]), Dir),
        findall(R, ( member(R0, Records), rg_record_from(Dir, R0, R) ), Here)
    ).

rg_record_from(Dir, R0, R) :-
    rg_record_dir(R0, To),
    rg_record_command(R0, Cmd, _),
    (   ( To == Dir ; Cmd == '' ; wp_json_get(R0, dir, none, none) )
    ->  R = R0
    ;   findall('../', ( Dir \== '', atomic_list_concat(Parts, '/', Dir), member(_, Parts) ), Ups),
        atomic_list_concat(['./'|Ups], '', Up),
        atom_concat(Up, To, Path), codegen_shell_quote(Path, QPath),
        format(atom(Cmd1), 'cd ~w || exit 127~n~w', [QPath, Cmd]),
        wp_json_replace(R0, command, Cmd1, R)
    ).

rg_existing_commands(Extra, BaseCmd, Existing) :-
    findall(Cmd-Expect,
            ( member(item(_, Cmd0, Expect), Extra),
              rg_atom(Cmd0, Cmd)
            ),
            E0),
    (   BaseCmd == ''
    ->  Existing = E0
    ;   Existing = [BaseCmd-0|E0]
    ).

%% A command has one expected exit, for no program can give it two: the one
%% of the task's own check, else the one of the newest record.
rg_regression_items([], _, _, [], []).
rg_regression_items([R|Rs], Existing, K, Items, Rows) :-
    rg_record_command(R, Cmd, Expect),
    (   Cmd \== '', \+ memberchk(Cmd-_, Existing),
        \+ ( member(Newer, Rs), rg_record_command(Newer, Cmd, Other),
             Other =\= Expect )
    ->  format(atom(Name), 'regression-~d', [K]),
        Items = [item(Name, Cmd, Expect)|Items1],
        Rows = [json([name-Name, command-Cmd, expect_exit-Expect])|Rows1],
        K1 is K + 1,
        rg_regression_items(Rs, [Cmd-Expect|Existing], K1, Items1, Rows1)
    ;   rg_regression_items(Rs, Existing, K, Items, Rows)
    ).

rg_record_command(json(Pairs), Cmd, Expect) :-
    ( memberchk(command-C0, Pairs) -> rg_atom(C0, Cmd) ; Cmd = '' ),
    ( memberchk(expect_exit-E0, Pairs), integer(E0) -> Expect = E0
    ; Expect = 0
    ).

rg_finalize(Out, Repo, TaskId, GitBefore, AcceptanceJson, RunInfo) :-
    wp_json_get(RunInfo, regression, json([enabled- @(false), file-'',
                                          loaded-0, added-0,
                                          added_checks-[], base_cmd-'']),
                RegInfo),
    wp_json_get(RegInfo, enabled, @(false), EnabledJ),
    wp_json_get(RegInfo, file, '', File),
    (   EnabledJ == @(true)
    ->  wp_json_get(RegInfo, loaded, 0, NLoaded),
        wp_json_get(RegInfo, invalid, 0, NInvalid),
        wp_json_get(RegInfo, added, 0, NAdded),
        wp_json_get(RegInfo, added_checks, [], AddedChecks),
        wp_json_get(RegInfo, base_cmd, '', BaseCmd),
        wp_json_get(AcceptanceJson, checks, [], AccChecks),
        rg_added_outcomes(AddedChecks, AccChecks, Outcomes),
        rg_repair_tests(Out, RunInfo, RepairTests),
        append(AccChecks, RepairTests, Checks0),
        %% a stored check that failed again is in the store already
        findall(C, ( member(C, Checks0), rg_record_command(C, Cmd0, _),
                     \+ ( member(A, AddedChecks), rg_record_command(A, Cmd0, _) ) ), Checks),
        wp_json_get(GitBefore, head, '', Rev),
        rg_run_dir(Repo, RunInfo, Dir),
        catch(( rg_load_store(File, Existing, _),
                rg_record_failures(Checks, BaseCmd,
                                   run(Repo, TaskId, Dir, Rev, Out),
                                   Existing, New),
                rg_append_records(File, New),
                Error = '' ),
              rg_error(Error),
              ( New = [], format(user_error, "warning: ~w~n", [Error]) )),
        length(New, NRecorded),
        findall(Cmd,
                ( member(Row, New),
                  wp_json_get(Row, command, '', Cmd)
                ),
                RecordedCmds),
        RegJson = json([enabled- @(true), file-File,
                        loaded-NLoaded, invalid-NInvalid, added-NAdded,
                        checks-Outcomes, recorded-NRecorded,
                        recorded_commands-RecordedCmds, error-Error])
    ;   RegJson = json([enabled- @(false), file-File,
                        loaded-0, added-0, checks-[], recorded-0,
                        recorded_commands-[]])
    ),
    wp_write_json_file(Out, 'regressions.json', RegJson).

%% Where the checks ran, below the repository: '' for its root, else the
%% write_dir of a task, the apply_dir of a patch or the test_dir of a batch.
%% A replay runs a check there.
rg_run_dir(Repo, RunInfo, Dir) :-
    wp_json_get(RunInfo, target_workspace, '', W0), rg_atom(W0, W),
    (   W \== '', \+ wp_same_dir(Repo, W),
        (   rg_below(Repo, W, Dir0) -> true
        ;   wp_real_path(Repo, RepoR), wp_real_path(W, WR),
            rg_below(RepoR, WR, Dir0)
        )
    ->  Dir = Dir0
    ;   Dir = ''
    ).

rg_below(Base, Path, Rel) :-
    wp_dir_name(Base, B), wp_dir_name(Path, P),
    atom_concat(B, '/', Prefix),
    atom_concat(Prefix, Rel, P).

rg_added_outcomes([], _, []).
rg_added_outcomes([Row|Rows], AccChecks, [OutRow|OutRows]) :-
    wp_json_get(Row, name, '', Name),
    wp_json_get(Row, command, '', Cmd),
    wp_json_get(Row, expect_exit, 0, Expect),
    (   member(C, AccChecks),
        wp_json_get(C, name, '', Name),
        wp_json_get(C, command, '', Cmd)
    ->  wp_json_get(C, exit, 0, Exit),
        wp_json_get(C, pass, @(false), PassJ),
        wp_json_get(C, log_tail, '', Tail),
        OutRow = json([name-Name, command-Cmd, expect_exit-Expect,
                       exit-Exit, pass-PassJ, log_tail-Tail])
    ;   OutRow = json([name-Name, command-Cmd, expect_exit-Expect,
                     exit-1, pass- @(false),
                     log_tail-'regression check missing from acceptance'])
    ),
    rg_added_outcomes(Rows, AccChecks, OutRows).

%% rg_record_failures(+Checks, +BaseCmd, +Run, +Existing, -New): the records of
%% the failed checks that the store does not have, or has with an expected exit
%% that a newer record corrected. A check that never ran (its exit is not_run)
%% has failed nothing.
rg_record_failures(Checks, BaseCmd, Run, Existing, New) :-
    Run = run(Repo, TaskId, Dir, _, _),
    findall(R,
            ( member(R, Existing),
              rg_matches(R, Repo, TaskId),
              rg_record_dir(R, Dir)
            ),
            Stored),
    rg_newest_records(Stored, Current),
    findall(Cmd-Expect, ( member(R, Current), rg_record_command(R, Cmd, Expect) ),
            Keys),
    rg_failures(Checks, BaseCmd, Run, Keys, New).

rg_failures([], _, _, _, []).
rg_failures([C|Cs], BaseCmd, Run, Keys, New) :-
    wp_json_get(C, pass, @(false), PassJ),
    wp_json_get(C, exit, not_run, Exit),
    rg_record_command(C, Cmd, Expect),
    (   PassJ == @(false), integer(Exit), Cmd \== '', Cmd \== BaseCmd,
        \+ memberchk(Cmd-Expect, Keys)
    ->  Run = run(Repo0, TaskId, Dir, Rev, Out),
        wp_dir_name(Repo0, Repo),
        wp_json_get(C, log_tail, '', Tail0), rg_atom(Tail0, Tail),
        get_time(Now),
        New = [json([ts-Now, repo-Repo, dir-Dir, task_id-TaskId,
                     command-Cmd, expect_exit-Expect, exit-Exit,
                     log_tail-Tail, revision-Rev, source_run-Out])|Rest],
        rg_failures(Cs, BaseCmd, Run, [Cmd-Expect|Keys], Rest)
    ;   rg_failures(Cs, BaseCmd, Run, Keys, New)
    ).

rg_record_dir(R, Dir) :-
    wp_json_get(R, dir, '', D0), rg_atom(D0, Dir).

%% The failing test of each repair attempt of this run. Only a repository
%% task repairs (its RunInfo has the work_repo): a repairs.json in the
%% directory of a patch apply or batch is an earlier run's.
rg_repair_tests(Out, RunInfo, Tests) :-
    (   wp_json_get(RunInfo, work_repo, none, none)
    ->  Tests = []
    ;   wp_file(Out, 'repairs.json', RF),
        wp_read_json_file(RF, RJ),
        wp_json_get(RJ, attempts, [], Attempts),
        findall(T, ( member(A, Attempts), wp_json_get(A, test, none, T), T = json(_) ),
                Tests)
    ).

rg_append_record(File, Rec) :-
    rg_append_records(File, [Rec]).

%% All of them in one write, or none.
rg_append_records(_, []) :- !.
rg_append_records(File, Records) :-
    rg_lines(Records, Codes),
    (   wp_store_append(File, Codes)
    ->  true
    ;   format(atom(M), 'the regression store cannot be written: ~w', [File]),
        throw(rg_error(M))
    ).

rg_lines(Records, Codes) :-
    findall(Cs,
            ( member(R, Records),
              json_codes(R, C),
              append(C, [10], Cs)
            ),
            Lines),
    append(Lines, Codes).

rg_atom(X, A) :-
    ( atom(X) -> A = X
    ; string(X) -> atom_string(A, X)
    ; number(X) -> format(atom(A), '~w', [X])
    ; A = ''
    ).

%% ---- regression corpus management --------------------------------------

workflow_regressions_run(Options, Report) :-
    get_time(T0),
    rg_option_file(Options, File),
    wp_opt(Options, action, stats, A0),
    rg_action(A0, Action),
    wp_opt(Options, repo, '', Repo0), rg_filter_text(repo, Repo0, Repo),
    wp_opt(Options, task_id, '', Task0), rg_filter_text(task_id, Task0, Task),
    wp_opt(Options, limit, none, L0),
    rg_limit(Action, L0, Limit),
    wp_opt(Options, timeout_ms, 120000, TMO),
    ( integer(TMO), TMO > 0 -> Timeout = TMO ; Timeout = 120000 ),
    wp_opt(Options, export_file, '', Ex0), rg_atom(Ex0, ExportFile),
    wp_opt(Options, import_file, '', Im0), rg_atom(Im0, ImportFile),
    wp_opt(Options, out, '', Out),
    ( exists_file(File) -> ExistsJ = @(true) ; ExistsJ = @(false) ),
    rg_load_store(File, Records, Invalid),
    length(Records, NTotal),
    rg_filter_records(Records, Repo, Task, Matched),
    length(Matched, NMatched),
    rg_repos_rows(Matched, RepoRows),
    rg_tasks_rows(Matched, TaskRows),
    (   Action == clear
    ->  rg_clear_records(File, Repo, Task, Removed, BaseRemaining,
                         BaseBackup)
    ;   Removed = 0, BaseRemaining = NTotal, BaseBackup = ''
    ),
    (   Action == list
    ->  rg_record_rows(Matched, Limit, RecRows)
    ;   RecRows = []
    ),
    (   Action == replay
    ->  (   Repo == ''
        ->  throw(rg_error('replay requires repo path'))
        ;   true
        ),
        (   exists_directory(Repo)
        ->  true
        ;   throw(rg_error('replay repository directory does not exist'))
        ),
        (   ExistsJ == @(true)
        ->  true
        ;   format(atom(NoStore), 'replay: there is no regression store ~w', [File]),
            throw(rg_error(NoStore))
        ),
        rg_say_invalid(File, Invalid, 'the checks in them do not run, and the replay does not pass'),
        rg_newest_records(Matched, Current),
        (   Limit == @(null)
        ->  ReplayRecords = Current
        ;   rg_take(Current, Limit, ReplayRecords)
        ),
        rg_replay_records(ReplayRecords, Repo, Timeout,
                          ReplayRows, RPassed, RFailed),
        length(ReplayRows, Replayed),
        ( Invalid =:= 0, RFailed =:= 0 -> Pass = true ; Pass = false )
    ;   Replayed = 0, RPassed = 0, RFailed = 0, ReplayRows = [],
        Pass = true
    ),
    (   Action == export
    ->  (   ExportFile \== '', same_file(File, ExportFile)
        ->  throw(rg_error('export_file is the regression store itself'))
        ;   true
        ),
        rg_export_records(Matched, ExportFile, Exported, ExportExistsJ)
    ;   Exported = 0, ExportExistsJ = @(false)
    ),
    (   Action == import
    ->  rg_import_records(File, ImportFile, Records, ImportScanned,
                          Imported, ImportDuplicates, ImportExistsJ,
                          Remaining, BackupPath)
    ;   ImportScanned = 0, Imported = 0, ImportDuplicates = 0,
        ImportExistsJ = @(false),
        Remaining = BaseRemaining, BackupPath = BaseBackup
    ),
    get_time(T1),
    Total0 is T1 - T0,
    WallSec is round(Total0 * 1000) / 1000,
    wp_bool_json(Pass, PassJ),
    SummaryJson = json([tool-bugyguard, kind-regressions, pass-PassJ,
                        action-Action, file-File, file_exists-ExistsJ,
                        entries-NTotal, invalid-Invalid,
                        matched-NMatched, removed-Removed,
                        remaining-Remaining, limit-Limit,
                        timeout_ms-Timeout, replayed-Replayed,
                        replay_passed-RPassed, replay_failed-RFailed,
                        replay-ReplayRows,
                        export_file-ExportFile,
                        export_exists-ExportExistsJ,
                        exported-Exported,
                        import_file-ImportFile,
                        import_exists-ImportExistsJ,
                        import_scanned-ImportScanned,
                        imported-Imported,
                        import_duplicates-ImportDuplicates,
                        repos-RepoRows, tasks-TaskRows,
                        records-RecRows, backup_path-BackupPath,
                        total_seconds-WallSec,
                        artifacts-json([summary-'summary.json'])]),
    wp_write_summary(Out, 'summary.json', SummaryJson),
    Zero = json([calls-0, prompt_tokens-0, completion_tokens-0, seconds-0]),
    Report = wp_report(Pass, SummaryJson, Zero, regressions, WallSec, Out).

%% A filter value that is no text is an error, never no filter: a clear with
%% no filter removes every record.
rg_filter_text(Key, V, A) :-
    (   ( atom(V) ; string(V) ; number(V) ) -> rg_atom(V, A)
    ;   V == @(null) -> A = ''
    ;   format(atom(M), 'the filter ~w does not take ~w', [Key, V]),
        throw(rg_error(M))
    ).

%% A list shows 200 records unless a limit is given, and 2000 at most. A
%% check that is not replayed has not passed, so a replay takes all of them
%% (null) unless the caller asks for fewer.
rg_limit(Action, L0, Limit) :-
    (   integer(L0), L0 >= 0
    ->  ( Action == replay -> Limit = L0 ; Limit is min(L0, 2000) )
    ;   Action == replay
    ->  Limit = @(null)
    ;   Limit = 200
    ).

rg_option_file(Options, File) :-
    wp_opt(Options, regression_file, '', F0),
    rg_atom(F0, F1),
    (   F1 \== ''
    ->  File = F1
    ;   wp_opt(Options, file, '', F2),
        rg_atom(F2, F3), F3 \== ''
    ->  File = F3
    ;   getenv('BUGYGUARD_REGRESSIONS', Env),
        Env \== '', rg_atom(Env, E1), E1 \== ''
    ->  File = E1
    ;   rg_default_store(File)
    ).

rg_action(X, A) :-
    rg_atom(X, A0),
    downcase_atom(A0, A),
    ( memberchk(A, [stats, list, clear, replay, export, import]) -> true
    ; throw(rg_error('action must be stats, list, clear, replay, export or import'))
    ).

%% rg_in_time(+Records, -InTime): in the order of their ts. An import appends
%% records that can be older than those of the store.
rg_in_time(Records, InTime) :-
    findall(T-R,
            ( member(R, Records), wp_json_get(R, ts, 0, T0),
              ( number(T0) -> T = T0 ; T = 0 ) ),
            Pairs),
    keysort(Pairs, Sorted),
    findall(R, member(_-R, Sorted), InTime).

%% rg_newest_records(+Records, -Current): the newest record of each check. A
%% check whose expected exit was corrected has two, and no program passes both:
%% as for a task, the newest holds.
rg_newest_records(Records, Current) :-
    rg_in_time(Records, InTime),
    reverse(InTime, Newest), empty_assoc(Seen),
    rg_newest_records(Newest, Seen, [], Current).

rg_newest_records([], _, Current, Current).
rg_newest_records([R|Rs], Seen, Acc, Current) :-
    rg_record_key(R, key(Repo, Dir, Task, Cmd, _)),
    (   get_assoc(check(Repo, Dir, Task, Cmd), Seen, _)
    ->  rg_newest_records(Rs, Seen, Acc, Current)
    ;   put_assoc(check(Repo, Dir, Task, Cmd), Seen, yes, Seen1),
        rg_newest_records(Rs, Seen1, [R|Acc], Current)
    ).

rg_replay_records([], _, _, [], 0, 0).
rg_replay_records([Rec|Recs], Repo, Timeout, [Row|Rows], Passed, Failed) :-
    wp_json_get(Rec, task_id, '', Task0), rg_atom(Task0, Task),
    wp_json_get(Rec, command, '', Cmd0), rg_atom(Cmd0, Cmd),
    wp_json_get(Rec, expect_exit, 0, Expect0),
    ( integer(Expect0) -> Expect = Expect0 ; Expect = 0 ),
    wp_json_get(Rec, ts, 0, Ts),
    wp_json_get(Rec, revision, '', Rev0), rg_atom(Rev0, Rev),
    wp_json_get(Rec, source_run, '', Src0), rg_atom(Src0, Src),
    rg_record_dir(Rec, Dir),
    ( Dir == '' -> RunDir = Repo ; atomic_list_concat([Repo, '/', Dir], RunDir) ),
    (   Cmd == ''
    ->  Exit = not_run, PassJ = @(false), Tail = 'the record has no command'
    ;   exists_directory(RunDir)
    ->  rg_replay_command(RunDir, Cmd, Timeout, Exit, Tail),
        ( Exit == Expect -> PassJ = @(true) ; PassJ = @(false) )
    ;   Exit = not_run, PassJ = @(false),
        format(atom(Tail), 'there is no directory ~w', [RunDir])
    ),
    ( PassJ == @(true) -> P = 1, F = 0 ; P = 0, F = 1 ),
    Row = json([repo-Repo, dir-Dir, task_id-Task, command-Cmd,
                expect_exit-Expect, exit-Exit, pass-PassJ,
                log_tail-Tail, ts-Ts, revision-Rev, source_run-Src]),
    rg_replay_records(Recs, Repo, Timeout, Rows, Passed0, Failed0),
    Passed is Passed0 + P,
    Failed is Failed0 + F.

rg_replay_command(Dir, Cmd, Timeout, Exit, Tail) :-
    codegen_shell_quote(Dir, QDir),
    wp_closed_cmd(Cmd, Closed),
    format(atom(Shell), '( cd ~w && ~w ) 2>&1', [QDir, Closed]),
    catch(proc_run(Shell, Timeout, Codes, Exit0), _, (Codes = [], Exit0 = not_run)),
    ( integer(Exit0) -> Exit = Exit0 ; Exit = not_run ),
    wp_tail_codes(Codes, 600, TailCodes),
    atom_codes(Tail, TailCodes).

rg_filter_records([], _, _, []).
rg_filter_records([R|Rs], Repo, Task, Out) :-
    rg_record_matches(R, Repo, Task),
    !,
    Out = [R|Rest],
    rg_filter_records(Rs, Repo, Task, Rest).
rg_filter_records([_|Rs], Repo, Task, Out) :-
    rg_filter_records(Rs, Repo, Task, Out).

rg_record_matches(R, Repo, Task) :-
    (   Repo == ''
    ->  true
    ;   wp_json_get(R, repo, '', R0), rg_atom(R0, RA), wp_same_dir(RA, Repo)
    ),
    (   Task == ''
    ->  true
    ;   wp_json_get(R, task_id, '', T0), rg_atom(T0, TA), TA == Task
    ).

rg_repos_rows(Records, Rows) :-
    findall(R,
            ( member(Rec, Records),
              wp_json_get(Rec, repo, '', R0),
              rg_atom(R0, R), R \== ''
            ),
            Repos),
    rg_counts(Repos, Counts),
    findall(json([repo-R, entries-N]), member(R-N, Counts), Rows).

rg_tasks_rows(Records, Rows) :-
    findall(R-T,
            ( member(Rec, Records),
              wp_json_get(Rec, repo, '', R0), rg_atom(R0, R),
              wp_json_get(Rec, task_id, '', T0), rg_atom(T0, T),
              R \== '', T \== ''
            ),
            Pairs),
    rg_counts(Pairs, Counts),
    findall(json([repo-R, task_id-T, entries-N]), member((R-T)-N, Counts), Rows).

%% rg_counts(+Keys, -Counts): Key-N for each key, in their order. A store has
%% as many tasks as its records may name.
rg_counts(Keys, Counts) :-
    msort(Keys, Sorted), clumped(Sorted, Counts).

rg_record_rows(Records, Limit, Rows) :-
    rg_take(Records, Limit, Taken),
    findall(json([ts-Ts, repo-Repo, dir-Dir, task_id-TaskId, command-Cmd,
                  expect_exit-Expect, exit-Exit, revision-Rev,
                  source_run-SourceRun, log_tail-Tail]),
            ( member(R, Taken),
              wp_json_get(R, ts, 0, Ts),
              wp_json_get(R, repo, '', Repo0), rg_atom(Repo0, Repo),
              rg_record_dir(R, Dir),
              wp_json_get(R, task_id, '', T0), rg_atom(T0, TaskId),
              wp_json_get(R, command, '', C0), rg_atom(C0, Cmd),
              wp_json_get(R, expect_exit, 0, Expect),
              wp_json_get(R, exit, 0, Exit),
              wp_json_get(R, revision, '', Rev0), rg_atom(Rev0, Rev),
              wp_json_get(R, source_run, '', S0), rg_atom(S0, SourceRun),
              wp_json_get(R, log_tail, '', L0), rg_atom(L0, Tail)
            ),
            Rows).

rg_take(_, 0, []) :- !.
rg_take([], _, []) :- !.
rg_take([X|Xs], N, [X|Ys]) :-
    N > 0, N1 is N - 1,
    rg_take(Xs, N1, Ys).

%% A line that is no record belongs to no task: only a clear with no filter
%% takes it out.
rg_clear_records(File, Repo, Task, Removed, Remaining, BackupPath) :-
    (   \+ exists_file(File)
    ->  Removed = 0, Remaining = 0, BackupPath = ''
    ;   wp_store_clear(File, rg_dropped(Repo, Task), Removed, Remaining,
                       _NLines, BackupPath)
    ->  true
    ;   format(atom(M), 'the regression store could not be rewritten: ~w', [File]),
        throw(rg_error(M))
    ).

rg_dropped(Repo, Task, Record) :-
    (   Record == none
    ->  Repo == '', Task == ''
    ;   rg_record_matches(Record, Repo, Task)
    ).

%% ---- export / import transfer ------------------------------------------

rg_export_records(_Records, '', _Exported, _ExistsJ) :- !,
    throw(rg_error('export requires export_file')).
rg_export_records(Records, ExportFile, Exported, ExistsJ) :-
    length(Records, Exported),
    wp_ensure_parent_dir(ExportFile),
    rg_lines(Records, Codes),
    (   catch(write_file_from_codes(ExportFile, Codes), _, fail)
    ->  ( exists_file(ExportFile) -> ExistsJ = @(true) ; ExistsJ = @(false) )
    ;   throw(rg_error('could not write regression export file'))
    ).

rg_import_records(_StoreFile, '', _Existing, _Scanned, _Imported,
                  _Duplicates, _ExistsJ, _Remaining, _BackupPath) :- !,
    throw(rg_error('import requires import_file')).
rg_import_records(StoreFile, ImportFile, Existing, Scanned, Imported,
                  Duplicates, ExistsJ, Remaining, BackupPath) :-
    (   exists_file(ImportFile)
    ->  ExistsJ = @(true)
    ;   throw(rg_error('import file does not exist'))
    ),
    (   wp_store_read(ImportFile, InRecords, Invalid)
    ->  (   Invalid =:= 0
        ->  true
        ;   throw(rg_error('import file contains invalid JSON records'))
        ),
        length(InRecords, Scanned),
        (   forall(member(R, InRecords), rg_validate_import_record(R))
        ->  true
        ;   throw(rg_error('import file contains invalid regression records'))
        )
    ;   throw(rg_error('import file is not readable'))
    ),
    rg_record_keys(Existing, Keys0),
    rg_merge_import(InRecords, Keys0, NewRows, Imported, Duplicates),
    length(Existing, NExist),
    Remaining is NExist + Imported,
    (   Imported =:= 0
    ->  BackupPath = ''
    ;   (   \+ exists_file(StoreFile)
        ->  BackupPath = ''
        ;   wp_store_copy(StoreFile, BackupPath)
        ->  true
        ;   throw(rg_error('could not write regression backup'))
        ),
        rg_append_records(StoreFile, NewRows)
    ).

rg_validate_import_record(json(Pairs)) :-
    memberchk(repo-R0, Pairs), rg_import_text(R0, R), R \== '',
    memberchk(task_id-T0, Pairs), rg_import_text(T0, T), T \== '',
    memberchk(command-C0, Pairs), rg_import_text(C0, C), C \== '',
    (   memberchk(expect_exit-E0, Pairs)
    ->  integer(E0)
    ;   true
    ).

rg_import_text(X, A) :-
    (   atom(X)
    ->  A = X
    ;   string(X)
    ->  atom_string(A, X)
    ;   fail
    ),
    A \== ''.

rg_record_keys(Records, Keys) :-
    findall(K,
            ( member(R, Records),
              rg_record_key(R, K)
            ),
            Keys).

rg_record_key(R, key(Repo, Dir, Task, Cmd, Expect)) :-
    wp_json_get(R, repo, '', R0), rg_atom(R0, R1),
    ( R1 == '' -> Repo = '' ; wp_dir_name(R1, Repo) ),
    rg_record_dir(R, Dir),
    wp_json_get(R, task_id, '', T0), rg_atom(T0, Task),
    rg_record_command(R, Cmd, Expect).

rg_merge_import([], _, [], 0, 0).
rg_merge_import([R|Rs], Keys, NewRows, Imported, Duplicates) :-
    rg_record_key(R, K),
    (   memberchk(K, Keys)
    ->  NewRows = NewRest,
        rg_merge_import(Rs, Keys, NewRest, ImportedRest, DuplicatesRest),
        Imported = ImportedRest,
        Duplicates is DuplicatesRest + 1
    ;   NewRows = [R|NewRest],
        rg_merge_import(Rs, [K|Keys], NewRest, ImportedRest, DuplicatesRest),
        Imported is ImportedRest + 1,
        Duplicates = DuplicatesRest
    ).

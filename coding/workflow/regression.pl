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
%% with reproduction command, expected exit, actual exit, log tail, revision
%% and artifact directory. Out/regressions.json summarizes replay outcomes and
%% newly recorded defects.

:- use_module('coding/workflow/prompt_workflow.pl').
:- use_module(library(json)).
:- use_module(library(os)).
:- use_module(library(process)).

rg_setup(Spec, Options, Repo, TaskId, BaseCmd, Extra0, Extra, RegInfo) :-
    rg_enabled(Spec, Options, Enabled),
    rg_store_file(Spec, Options, File),
    (   Enabled == true
    ->  rg_load_store(File, Records),
        findall(R, ( member(R, Records),
                     rg_matches(R, Repo, TaskId) ), Matching),
        length(Matching, NLoaded),
        rg_existing_commands(Extra0, BaseCmd, Existing),
        rg_regression_items(Matching, Existing, 1, Items, AddedRows),
        append(Extra0, Items, Extra),
        length(Items, NAdded),
        wp_bool_json(true, EnabledJ),
        RegInfo = json([enabled-EnabledJ, file-File, loaded-NLoaded,
                        added-NAdded, added_checks-AddedRows,
                        base_cmd-BaseCmd])
    ;   Extra = Extra0,
        wp_bool_json(false, EnabledJ),
        RegInfo = json([enabled-EnabledJ, file-File, loaded-0,
                        added-0, added_checks-[], base_cmd-BaseCmd])
    ).

rg_enabled(Spec, Options, Enabled) :-
    rg_spec_bool(Spec, regressions, false, R0),
    rg_spec_bool(Spec, regression, R0, R1),
    wp_opt(Options, regressions, none, ROpt),
    (   ROpt == none
    ->  Enabled = R1
    ;   rt_bool(ROpt, Enabled)
    ).

rg_spec_bool(Spec, Key, Default, B) :-
    (   Spec = json(Pairs),
        memberchk(Key-V, Pairs)
    ->  rt_bool(V, B)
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
    (   File \== '' -> true
    ;   getenv('HOME', Home),
        rg_atom(Home, HomeA),
        atom_concat(HomeA, '/.local/state/bugyguard/regressions.jsonl', File)
    ).

rg_load_store(File0, Records) :-
    rg_default_store(File0),
    rg_file(File0, File),
    (   exists_file(File)
    ->  catch(read_file_to_codes(File, Codes), _, fail),
        atom_codes(Atom, Codes),
        atom_string(Atom, S),
        split_string(S, "\n", "\r", Raw),
        findall(J,
                ( member(Line, Raw),
                  Line \== '',
                  catch(json_parse(Line, J), _, fail),
                  J = json(_)
                ),
                Records)
    ;   Records = []
    ).

rg_file(File0, File) :-
    ( File0 == '' -> rg_default_store(File) ; File = File0 ).

rg_matches(json(Pairs), Repo, TaskId) :-
    memberchk(repo-R0, Pairs),
    rg_atom(R0, R),
    R == Repo,
    memberchk(task_id-T0, Pairs),
    rg_atom(T0, T),
    T == TaskId.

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

rg_regression_items([], _, _, [], []).
rg_regression_items([R|Rs], Existing, K, Items, Rows) :-
    rg_record_command(R, Cmd, Expect),
    (   Cmd \== '', \+ memberchk(Cmd-Expect, Existing)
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
    (   EnabledJ == @(true)
    ->  wp_json_get(RegInfo, file, '', File0),
        rg_default_store(File0),
        rg_file(File0, File),
        wp_json_get(RegInfo, loaded, 0, NLoaded),
        wp_json_get(RegInfo, added, 0, NAdded),
        wp_json_get(RegInfo, added_checks, [], AddedChecks),
        wp_json_get(RegInfo, base_cmd, '', BaseCmd),
        wp_json_get(AcceptanceJson, checks, [], AccChecks),
        rg_added_outcomes(AddedChecks, AccChecks, Outcomes),
        rg_load_store(File, Existing),
        findall(Cmd-Expect,
                ( member(R, Existing),
                  rg_matches(R, Repo, TaskId),
                  rg_record_command(R, Cmd, Expect)
                ),
                Keys0),
        rg_record_failures(AccChecks, BaseCmd, Repo, TaskId, GitBefore,
                           Out, File, Keys0, Keys1, NewRows),
        rg_record_repairs(Out, BaseCmd, Repo, TaskId, GitBefore, File,
                          Keys1, _Keys2, RepairRows),
        append(NewRows, RepairRows, AllNew),
        length(AllNew, NRecorded),
        findall(Cmd,
                ( member(Row, AllNew),
                  wp_json_get(Row, command, '', Cmd)
                ),
                RecordedCmds),
        RegJson = json([enabled- @(true), file-File,
                        loaded-NLoaded, added-NAdded,
                        checks-Outcomes, recorded-NRecorded,
                        recorded_commands-RecordedCmds]),
        wp_write_json_file(Out, 'regressions.json', RegJson)
    ;   wp_json_get(RegInfo, file, '', File),
        RegJson = json([enabled- @(false), file-File,
                        loaded-0, added-0, checks-[], recorded-0,
                        recorded_commands-[]]),
        wp_write_json_file(Out, 'regressions.json', RegJson)
    ).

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

rg_record_failures([], _, _, _, _, _, _, Keys, Keys, []) :- !.
rg_record_failures([C|Cs], BaseCmd, Repo, TaskId, GitBefore, Out, File,
                   Keys0, Keys, Rows) :-
    wp_json_get(C, pass, @(false), PPass),
    wp_json_get(C, command, '', Cmd0),
    rg_atom(Cmd0, Cmd),
    (   PPass == @(false), Cmd \== '', Cmd \== BaseCmd,
        wp_json_get(C, expect_exit, 0, Expect),
        \+ memberchk(Cmd-Expect, Keys0)
    ->  wp_json_get(C, exit, 0, Exit),
        wp_json_get(C, log_tail, '', Tail0),
        rg_atom(Tail0, Tail),
        wp_json_get(GitBefore, head, '', Rev),
        get_time(Now),
        Rec = json([ts-Now, repo-Repo, task_id-TaskId, command-Cmd,
                    expect_exit-Expect, exit-Exit, log_tail-Tail,
                    revision-Rev, source_run-Out]),
        rg_append_record(File, Rec),
        Keys1 = [Cmd-Expect|Keys0],
        Rows = [Rec|RowsRest]
    ;   Keys1 = Keys0, Rows = RowsRest
    ),
    rg_record_failures(Cs, BaseCmd, Repo, TaskId, GitBefore, Out, File,
                       Keys1, Keys, RowsRest).

rg_record_repairs(Out, BaseCmd, Repo, TaskId, GitBefore, File,
                  Keys0, Keys, Rows) :-
    wp_file(Out, 'repairs.json', RF),
    (   exists_file(RF),
        catch(( read_file_to_codes(RF, Codes), atom_codes(A, Codes),
                json_parse(A, RJ), RJ = json(_) ), _, fail)
    ->  wp_json_get(RJ, attempts, [], Attempts),
        rg_record_repair_attempts(Attempts, BaseCmd, Repo, TaskId,
                                  GitBefore, Out, File, Keys0, Keys, Rows)
    ;   Keys = Keys0, Rows = []
    ).

rg_record_repair_attempts([], _, _, _, _, _, _, Keys, Keys, []) :- !.
rg_record_repair_attempts([A|As], BaseCmd, Repo, TaskId, GitBefore,
                          Out, File, Keys0, Keys, Rows) :-
    wp_json_get(A, test, json([]), Test),
    wp_json_get(Test, command, '', Cmd0),
    rg_atom(Cmd0, Cmd),
    wp_json_get(Test, pass, @(false), TPass),
    (   TPass == @(false), Cmd \== '', Cmd \== BaseCmd,
        \+ memberchk(Cmd-0, Keys0)
    ->  wp_json_get(Test, exit, 0, Exit),
        wp_json_get(Test, log_tail, '', Tail0),
        rg_atom(Tail0, Tail),
        wp_json_get(GitBefore, head, '', Rev),
        get_time(Now),
        Rec = json([ts-Now, repo-Repo, task_id-TaskId, command-Cmd,
                    expect_exit-0, exit-Exit, log_tail-Tail,
                    revision-Rev, source_run-Out]),
        rg_append_record(File, Rec),
        Keys1 = [Cmd-0|Keys0],
        Rows = [Rec|RowsRest]
    ;   Keys1 = Keys0, Rows = RowsRest
    ),
    rg_record_repair_attempts(As, BaseCmd, Repo, TaskId, GitBefore,
                              Out, File, Keys1, Keys, RowsRest).

rg_append_record(File, Rec) :-
    wp_ensure_parent_dir(File),
    json_codes(Rec, Codes),
    append(Codes, [10], Cs),
    catch(append_file_from_codes(File, Cs), E,
          ( format(atom(M), 'could not append regression record: ~q', [E]),
            throw(rg_error(M)) )).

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
    wp_opt(Options, repo, '', Repo0), rg_atom(Repo0, Repo),
    wp_opt(Options, task_id, '', Task0), rg_atom(Task0, Task),
    wp_opt(Options, limit, 200, L0),
    ( integer(L0), L0 >= 0 -> ( L0 > 2000 -> Limit = 2000 ; Limit = L0 ) ; Limit = 200 ),
    wp_opt(Options, timeout_ms, 120000, TMO),
    ( integer(TMO), TMO > 0 -> Timeout = TMO ; Timeout = 120000 ),
    wp_opt(Options, export_file, '', Ex0), rg_atom(Ex0, ExportFile),
    wp_opt(Options, import_file, '', Im0), rg_atom(Im0, ImportFile),
    wp_opt(Options, out, '', Out),
    rg_load_store_full(File, Records, Invalid, ExistsJ, ReadOk),
    length(Records, NTotal),
    rg_filter_records(Records, Repo, Task, Matched),
    length(Matched, NMatched),
    rg_repos_rows(Matched, RepoRows),
    rg_tasks_rows(Matched, TaskRows),
    (   Action == clear
    ->  rg_clear_records(File, Records, Matched, Out, Removed,
                         BaseRemaining, BaseBackup)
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
        rg_take(Matched, Limit, ReplayRecords),
        rg_replay_records(ReplayRecords, Repo, Timeout,
                          ReplayRows, RPassed, RFailed),
        length(ReplayRows, Replayed),
        ( ReadOk == true, RFailed =:= 0 -> Pass = true ; Pass = false )
    ;   Replayed = 0, RPassed = 0, RFailed = 0, ReplayRows = [],
        ( ReadOk == true -> Pass = true ; Pass = false )
    ),
    (   Action == export
    ->  (   ReadOk == true
        ->  rg_export_records(Matched, ExportFile, Exported, ExportExistsJ)
        ;   throw(rg_error('regression store is not readable'))
        )
    ;   Exported = 0, ExportExistsJ = @(false)
    ),
    (   Action == import
    ->  (   ReadOk == true
        ->  rg_import_records(File, ImportFile, Records, ImportScanned,
                              Imported, ImportDuplicates, ImportExistsJ,
                              Remaining, BackupPath)
        ;   throw(rg_error('regression store is not readable'))
        )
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
    (   Out == ''
    ->  true
    ;   wp_ensure_dir(Out),
        wp_write_json_file(Out, 'summary.json', SummaryJson)
    ),
    Zero = json([calls-0, prompt_tokens-0, completion_tokens-0, seconds-0]),
    Report = wp_report(Pass, SummaryJson, Zero, regressions, WallSec, Out).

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

rg_replay_records([], _, _, [], 0, 0).
rg_replay_records([Rec|Recs], Repo, Timeout, [Row|Rows], Passed, Failed) :-
    wp_json_get(Rec, task_id, '', Task0), rg_atom(Task0, Task),
    wp_json_get(Rec, command, '', Cmd0), rg_atom(Cmd0, Cmd),
    wp_json_get(Rec, expect_exit, 0, Expect0),
    ( integer(Expect0) -> Expect = Expect0 ; Expect = 0 ),
    wp_json_get(Rec, ts, 0, Ts),
    wp_json_get(Rec, revision, '', Rev0), rg_atom(Rev0, Rev),
    wp_json_get(Rec, source_run, '', Src0), rg_atom(Src0, Src),
    rg_replay_command(Repo, Cmd, Timeout, Exit, Tail),
    (   Exit =:= Expect
    ->  PassJ = @(true), P = 1, F = 0
    ;   PassJ = @(false), P = 0, F = 1
    ),
    Row = json([repo-Repo, task_id-Task, command-Cmd,
                expect_exit-Expect, exit-Exit, pass-PassJ,
                log_tail-Tail, ts-Ts, revision-Rev, source_run-Src]),
    rg_replay_records(Recs, Repo, Timeout, Rows, Passed0, Failed0),
    Passed is Passed0 + P,
    Failed is Failed0 + F.

rg_replay_command(Repo, Cmd, Timeout, Exit, Tail) :-
    codegen_shell_quote(Repo, QDir),
    format(atom(Shell), '( cd ~w && ~w ) 2>&1', [QDir, Cmd]),
    catch(proc_run(Shell, Timeout, Codes, Exit0), _, (Codes = [], Exit0 = 127)),
    ( integer(Exit0) -> Exit = Exit0 ; Exit = 127 ),
    wp_tail_codes(Codes, 600, TailCodes),
    atom_codes(Tail, TailCodes).

rg_load_store_full(File0, Records, Invalid, ExistsJ, ReadOk) :-
    rg_default_store(File0),
    rg_file(File0, File),
    (   File \== '', exists_file(File)
    ->  ExistsJ = @(true),
        (   catch(read_file_to_codes(File, Codes), _, fail)
        ->  atom_codes(Atom, Codes),
            atom_string(Atom, S),
            split_string(S, "\n", "\r", Raw),
            rg_parse_store_lines(Raw, Records, Invalid),
            ReadOk = true
        ;   Records = [], Invalid = 0, ReadOk = false
        )
    ;   ExistsJ = @(false), Records = [], Invalid = 0, ReadOk = true
    ).

rg_parse_store_lines([], [], 0).
rg_parse_store_lines([Line|Lines], Records, Invalid) :-
    rg_line_atom(Line, Atom),
    (   Atom == ''
    ->  rg_parse_store_lines(Lines, Records, Invalid)
    ;   catch(json_parse(Atom, J), _, fail),
        J = json(_)
    ->  Records = [J|Rest],
        rg_parse_store_lines(Lines, Rest, Invalid)
    ;   rg_parse_store_lines(Lines, Records, Invalid1),
        Invalid is Invalid1 + 1
    ).

rg_line_atom(Line, Atom) :-
    (   string(Line) -> atom_string(Atom, Line)
    ;   atom(Line) -> Atom = Line
    ;   format(atom(Atom), '~w', [Line])
    ).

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
    ;   wp_json_get(R, repo, '', R0), rg_atom(R0, RA), RA == Repo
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
            Repos0),
    sort(Repos0, Unique),
    findall(json([repo-R, entries-N]),
            ( member(R, Unique),
              findall(1, ( member(Rec, Records),
                           wp_json_get(Rec, repo, '', X0),
                           rg_atom(X0, X),
                           X == R ), L),
              length(L, N)
            ),
            Rows).

rg_tasks_rows(Records, Rows) :-
    findall(R-T,
            ( member(Rec, Records),
              wp_json_get(Rec, repo, '', R0), rg_atom(R0, R),
              wp_json_get(Rec, task_id, '', T0), rg_atom(T0, T),
              R \== '', T \== ''
            ),
            Pairs0),
    sort(Pairs0, Unique),
    findall(json([repo-R, task_id-T, entries-N]),
            ( member(R-T, Unique),
              findall(1, ( member(Rec, Records),
                           wp_json_get(Rec, repo, '', X0), rg_atom(X0, X),
                           wp_json_get(Rec, task_id, '', Y0), rg_atom(Y0, Y),
                           X == R, Y == T ), L),
              length(L, N)
            ),
            Rows).

rg_record_rows(Records, Limit, Rows) :-
    rg_take(Records, Limit, Taken),
    findall(json([ts-Ts, repo-Repo, task_id-TaskId, command-Cmd,
                  expect_exit-Expect, exit-Exit, revision-Rev,
                  source_run-SourceRun, log_tail-Tail]),
            ( member(R, Taken),
              wp_json_get(R, ts, 0, Ts),
              wp_json_get(R, repo, '', Repo0), rg_atom(Repo0, Repo),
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

rg_clear_records(File, Records, Matched, _Out, Removed, Remaining,
                 BackupPath) :-
    length(Matched, Removed),
    findall(R,
            ( member(R, Records),
              \+ memberchk(R, Matched)
            ),
            Kept),
    length(Kept, Remaining),
    (   Removed =:= 0
    ->  BackupPath = ''
    ;   atom_concat(File, '.bak', BackupFile),
        BackupPath = BackupFile,
        (   exists_file(File)
        ->  ( catch(read_file_to_codes(File, Orig), _, fail)
            -> true
            ; throw(rg_error('could not read regression store for backup'))
            ),
            ( catch(write_file_from_codes(BackupFile, Orig), _, fail)
            -> true
            ; throw(rg_error('could not write regression backup'))
            )
        ;   true
        ),
        findall(Cs,
                ( member(R, Kept),
                  json_codes(R, C),
                  append(C, [10], Cs)
                ),
                Lines),
        append(Lines, Codes),
        ( catch(write_file_from_codes(File, Codes), _, fail)
        -> true
        ; throw(rg_error('could not write regression store'))
        )
    ).


%% ---- export / import transfer ------------------------------------------

rg_export_records(_Records, '', _Exported, _ExistsJ) :- !,
    throw(rg_error('export requires export_file')).
rg_export_records(Records, ExportFile, Exported, ExistsJ) :-
    length(Records, Exported),
    wp_ensure_parent_dir(ExportFile),
    findall(Cs,
            ( member(R, Records),
              json_codes(R, C),
              append(C, [10], Cs)
            ),
            LineCodes),
    append(LineCodes, Codes),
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
    (   catch(read_file_to_codes(ImportFile, Codes), _, fail)
    ->  atom_codes(Atom, Codes),
        atom_string(Atom, S),
        split_string(S, "\n", "\r", Raw),
        rg_parse_import_lines(Raw, [], InRecords, Scanned),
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
    ;   (   exists_file(StoreFile)
        ->  atom_concat(StoreFile, '.bak', BackupPath),
            ( catch(read_file_to_codes(StoreFile, Orig), _, fail)
            -> true
            ; throw(rg_error('could not read regression store for backup'))
            ),
            ( catch(write_file_from_codes(BackupPath, Orig), _, fail)
            -> true
            ; throw(rg_error('could not write regression backup'))
            )
        ;   BackupPath = ''
        ),
        findall(Cs,
                ( member(NR, NewRows),
                  json_codes(NR, C),
                  append(C, [10], Cs)
                ),
                LineCodes),
        append(LineCodes, AppendCodes),
        wp_ensure_parent_dir(StoreFile),
        (   catch(append_file_from_codes(StoreFile, AppendCodes), _, fail)
        ->  true
        ;   throw(rg_error('could not write regression store'))
        )
    ).

rg_parse_import_lines([], Acc, Records, Scanned) :-
    reverse(Acc, Records),
    length(Records, Scanned).
rg_parse_import_lines([Line|Lines], Acc, Records, Scanned) :-
    rg_line_atom(Line, Atom),
    (   Atom == ''
    ->  rg_parse_import_lines(Lines, Acc, Records, Scanned)
    ;   catch(json_parse(Atom, J), _, fail),
        J = json(_)
    ->  rg_parse_import_lines(Lines, [J|Acc], Records, Scanned)
    ;   throw(rg_error('import file contains invalid JSON records'))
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

rg_record_key(R, key(Repo, Task, Cmd, Expect)) :-
    wp_json_get(R, repo, '', R0), rg_atom(R0, Repo),
    wp_json_get(R, task_id, '', T0), rg_atom(T0, Task),
    wp_json_get(R, command, '', C0), rg_atom(C0, Cmd),
    wp_json_get(R, expect_exit, 0, E0),
    ( integer(E0) -> Expect = E0 ; Expect = 0 ).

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

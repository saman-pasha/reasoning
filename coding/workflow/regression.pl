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
    catch(append_file_from_codes(File, Cs), _, true).

rg_atom(X, A) :-
    ( atom(X) -> A = X
    ; string(X) -> atom_string(A, X)
    ; number(X) -> format(atom(A), '~w', [X])
    ; A = ''
    ).

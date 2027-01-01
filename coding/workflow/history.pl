%% coding/workflow/history.pl -- bugyguard run history ledger summary.
%%
%% workflow_history_run(+Options, -Report)
%%
%% Reads a bugyguard history JSONL file (default via wp_history_file:
%% ~/.local/state/bugyguard/history.jsonl, env BUGYGUARD_HISTORY, or
%% history_file(File); off disables reading) and summarizes entries by kind:
%% pass/fail counts, calls/prompt/completion tokens, model and total seconds,
%% cache status counts, sources, review/repair/regression totals, dry-run
%% totals, pass rate and recent rows. Optional filters kind(K), repo(R),
%% task_id(T)/task(T), dry_run(Bool), pass(Bool), since(Ts), until(Ts) narrow
%% the ledger before aggregation and report scanned/entries/filtered_out,
%% active filters and filtered metrics; a filter value that is not understood
%% is an error. action(list) returns matching raw records up to limit;
%% action(export) writes all matching valid records as JSONL to export_file.
%% Writes history.json when out(Dir) is given.
%%
%% A repository task writes an entry for itself, one for its bundle and one
%% for each prompt, and the outer one has the calls, tokens and seconds of
%% the inner ones in its own. So runs, passed, failed, pass_rate and metrics
%% leave out an entry whose outer run (its parent field, and the parent's) is
%% among the matched ones; entries, kinds, cache and sources count every entry.

:- use_module('coding/workflow/prompt_workflow.pl').
:- use_module(library(json)).
:- use_module(library(os)).

workflow_history_run(Options, Report) :-
    get_time(T0),
    hist_resolve_file(Options, File),
    wp_opt(Options, limit, 10, Limit0),
    ( integer(Limit0), Limit0 >= 0 -> Limit is min(Limit0, 1000) ; Limit = 10 ),
    wp_opt(Options, action, stats, Action0),
    hist_action(Action0, Action),
    wp_opt(Options, export_file, '', Ex0), hist_norm_atom(Ex0, ExportFile),
    wp_opt(Options, out, '', Out),
    hist_resolve_filter(Options, Filter),
    Filter = hist_filter(FKind, FRepo, FTask, FDry, FPass, FSince, FUntil),
    hist_load(File, AllEntries, Invalid, ExistsJ),
    length(AllEntries, Scanned),
    hist_filter_entries(AllEntries, Filter, Entries),
    hist_infos(Entries, Infos),
    length(Infos, NValid),
    FilteredOut is Scanned - NValid,
    hist_outer_runs(AllEntries, Filter, Runs),
    length(Runs, NRuns),
    hist_infos(Runs, RunInfos),
    hist_pass_counts(RunInfos, Passed, Failed),
    hist_pass_rate(Passed, Failed, PassRate),
    hist_metrics(RunInfos, Calls, Prompt, Completion, ModelSec, TotalSec),
    hist_cache_rows(Infos, CacheRows),
    hist_source_rows(Infos, SourceRows),
    hist_kind_rows(Infos, KindRows),
    hist_dry_run_counts(Entries, DryTotal, DryPassed, DryFailed),
    hist_review_counts(Infos, _ReviewRows, Req, Acc, Rej),
    hist_sum_simple(Infos, repairs, RepUsed),
    hist_sum_simple(Infos, regressions_loaded, RegLoaded),
    hist_sum_simple(Infos, regressions_added, RegAdded),
    hist_sum_simple(Infos, regressions_recorded, RegRecorded),
    hist_recent_rows(Infos, Limit, RecentRows),
    ( Action == list -> hist_take(Entries, Limit, RecRows) ; RecRows = [] ),
    (   Action == clear
    ->  hist_clear_file(File, Filter, Removed, Remaining,
                        RemainingLines, BackupPath),
        Exported = 0, ExportExistsJ = @(false)
    ;   Action == export
    ->  Removed = 0, Remaining = NValid, RemainingLines = 0,
        BackupPath = '',
        (   ExportFile \== '', same_file(File, ExportFile)
        ->  throw(hist_error('export_file is the history itself'))
        ;   true
        ),
        hist_export_entries(Entries, ExportFile, Exported, ExportExistsJ)
    ;   Removed = 0, Remaining = NValid, RemainingLines = 0,
        BackupPath = '', Exported = 0, ExportExistsJ = @(false)
    ),
    Pass = true,                     % what stops a run of this raises
    wp_bool_json(Pass, PassJ),
    hist_filter_json(FKind, FRepo, FTask, FDry, FPass, FSince, FUntil,
                     FiltersJ),
    get_time(T1),
    Total0 is T1 - T0,
    WallSec is round(Total0 * 1000) / 1000,
    SummaryJson = json([tool-bugyguard, kind-history, pass-PassJ, file-File,
                        file_exists-ExistsJ, action-Action,
                        scanned-Scanned,
                        entries-NValid, filtered_out-FilteredOut,
                        runs-NRuns,
                        removed-Removed, remaining-Remaining,
                        remaining_lines-RemainingLines,
                        backup_path-BackupPath,
                        invalid-Invalid, passed-Passed, failed-Failed,
                        pass_rate-PassRate,
                        filters-FiltersJ,
                        metrics-json([calls-Calls,
                                      prompt_tokens-Prompt,
                                      completion_tokens-Completion,
                                      model_seconds-ModelSec,
                                      total_seconds-TotalSec]),
                        cache-CacheRows, sources-SourceRows,
                        kinds-KindRows,
                        dry_runs-json([total-DryTotal,
                                       passed-DryPassed,
                                       failed-DryFailed]),
                        review-json([requested-Req, accepted-Acc,
                                     rejected-Rej]),
                        repairs-json([used-RepUsed]),
                        regressions-json([loaded-RegLoaded,
                                          added-RegAdded,
                                          recorded-RegRecorded]),
                        records-RecRows,
                        export_file-ExportFile,
                        export_exists-ExportExistsJ,
                        exported-Exported,
                        recent-RecentRows, total_seconds-WallSec,
                        artifacts-json([history-'history.json'])]),
    wp_write_summary(Out, 'history.json', SummaryJson),
    Zero = json([calls-0, prompt_tokens-0, completion_tokens-0, seconds-0]),
    Report = wp_report(Pass, SummaryJson, Zero, history, WallSec, Out).

%% hist_outer_runs(+All, +Filter, -Runs): the entries that Filter matches,
%% without each one that ran inside another of them. Between the two can be a
%% run that the filter left out, as the failed bundle of a task that a repair
%% made pass. A run writes its entry after those of the runs inside it, and
%% several runs can use one directory: read from the last line back, an
%% entry's outer run is the one of that name that came last.
hist_outer_runs(All, Filter, Runs) :-
    reverse(All, Back), empty_assoc(Seen),
    hist_outer_runs(Back, Filter, Seen, [], Runs).

hist_outer_runs([], _, _, Runs, Runs).
hist_outer_runs([E|Es], Filter, Seen, Acc, Runs) :-
    ( hist_parent(E, P), get_assoc(P, Seen, yes) -> Inside = yes ; Inside = no ),
    ( hist_entry_matches(E, Filter) -> Matches = yes ; Matches = no ),
    ( Matches == yes, Inside == no -> Acc1 = [E|Acc] ; Acc1 = Acc ),
    (   hist_run(E, R)
    ->  ( memberchk(yes, [Matches, Inside]) -> Counted = yes ; Counted = no ),
        put_assoc(R, Seen, Counted, Seen1)
    ;   Seen1 = Seen
    ),
    hist_outer_runs(Es, Filter, Seen1, Acc1, Runs).

%% the runs that have others inside them
hist_run(E, run(K, A)) :-
    hist_entry_kind(E, K), memberchk(K, [bundle, 'repo-task']),
    wp_json_get(E, artifacts, '', A).

hist_parent(E, run(K, A)) :-
    wp_json_get(E, parent, '', json(P)),
    memberchk(kind-K, P), memberchk(artifacts-A, P).

hist_action(X, A) :-
    hist_norm_atom(X, A0),
    downcase_atom(A0, A),
    ( memberchk(A, [stats, clear, list, export]) -> true
    ; throw(hist_error('action must be stats, clear, list or export'))
    ).

hist_take(_, 0, []) :- !.
hist_take([], _, []) :- !.
hist_take([X|Xs], N, [X|Ys]) :-
    N > 0, N1 is N - 1,
    hist_take(Xs, N1, Ys).

hist_export_entries(_Entries, '', _Exported, _ExistsJ) :- !,
    throw(hist_error('export requires export_file')).
hist_export_entries(Entries, ExportFile, Exported, ExistsJ) :-
    wp_ensure_parent_dir(ExportFile),
    findall(Cs,
            ( member(E, Entries),
              json_codes(E, C),
              append(C, [10], Cs)
            ),
            LineCodes),
    append(LineCodes, Codes),
    (   catch(write_file_from_codes(ExportFile, Codes), _, fail)
    ->  length(Entries, Exported),
        ( exists_file(ExportFile) -> ExistsJ = @(true) ; ExistsJ = @(false) )
    ;   throw(hist_error('could not write history export file'))
    ).

hist_clear_file(File, _Filter, 0, 0, 0, '') :-
    \+ exists_file(File), !.
hist_clear_file(File, Filter, Removed, Remaining, RemainingLines,
                BackupPath) :-
    (   wp_store_clear(File, hist_dropped(Filter), Removed, Remaining,
                       RemainingLines, BackupPath)
    ->  true
    ;   format(atom(M), 'the history could not be rewritten: ~w', [File]),
        throw(hist_error(M))
    ).

hist_dropped(Filter, J) :-
    J = json(_),
    hist_entry_matches(J, Filter).

hist_resolve_filter(Options, hist_filter(Kind, Repo, Task, Dry, Pass,
                                         Since, Until)) :-
    hist_filter_text_opt(Options, kind, Kind),
    hist_filter_text_opt(Options, repo, Repo),
    hist_filter_text_opt(Options, task_id, TA),
    hist_filter_text_opt(Options, task, TB),
    ( TA \== '' -> Task = TA ; Task = TB ),
    hist_filter_bool_opt(Options, dry_run, Dry),
    hist_filter_bool_opt(Options, pass, Pass),
    hist_filter_num_opt(Options, since, Since),
    hist_filter_num_opt(Options, until, Until).

hist_norm_atom(X, A) :-
    (   atom(X) -> A = X
    ;   string(X) -> atom_string(A, X)
    ;   X == @(null) -> A = ''
    ;   A = ''
    ).

%% A filter value that is not understood is an error, never no filter: a
%% clear with no filter removes every entry.
hist_filter_text_opt(Options, Key, Value) :-
    wp_opt(Options, Key, '', V),
    (   ( atom(V) ; string(V) ; V == @(null) ) -> hist_norm_atom(V, Value)
    ;   number(V) -> format(atom(Value), '~w', [V])
    ;   hist_bad_filter(Key, V)
    ).

hist_filter_bool_opt(Options, Key, Value) :-
    wp_opt(Options, Key, none, V),
    (   memberchk(V, [none, '', @(null)])
    ->  Value = any
    ;   hist_bool_term(V, B) -> Value = B
    ;   hist_bad_filter(Key, V)
    ).

hist_filter_num_opt(Options, Key, Value) :-
    wp_opt(Options, Key, none, V),
    (   memberchk(V, [none, '', @(null)])
    ->  Value = none
    ;   number(V) -> Value = V
    ;   catch(atom_number(V, N), _, fail), number(N) -> Value = N
    ;   hist_bad_filter(Key, V)
    ).

hist_bad_filter(Key, V) :-
    format(atom(M), 'the filter ~w does not take ~w', [Key, V]),
    throw(hist_error(M)).

hist_bool_term(@(true), true) :- !.
hist_bool_term(@(false), false) :- !.
hist_bool_term(true, true) :- !.
hist_bool_term(false, false) :- !.
hist_bool_term('true', true) :- !.
hist_bool_term('false', false) :- !.

hist_filter_entries([], _, []).
hist_filter_entries([J|Js], Filter, Out) :-
    (   hist_entry_matches(J, Filter)
    ->  Out = [J|Rest],
        hist_filter_entries(Js, Filter, Rest)
    ;   hist_filter_entries(Js, Filter, Out)
    ).

hist_entry_matches(J, hist_filter(FKind, FRepo, FTask, FDry, FPass,
                                  FSince, FUntil)) :-
    hist_entry_kind(J, Kind),
    ( FKind == '' -> true ; Kind == FKind ),
    (   FRepo == ''
    ->  true
    ;   wp_json_get(J, repo, '', R0),
        hist_norm_atom(R0, Repo),
        wp_same_dir(Repo, FRepo)
    ),
    (   FTask == ''
    ->  true
    ;   hist_task_label(J, Label),
        Label == FTask
    ),
    (   FDry == any
    ->  true
    ;   hist_entry_bool(J, dry_run, DryB),
        DryB == FDry
    ),
    (   FPass == any
    ->  true
    ;   hist_entry_bool(J, pass, PassB),
        PassB == FPass
    ),
    (   FSince == none
    ->  true
    ;   wp_json_get(J, ts, none, Ts0), number(Ts0), Ts0 >= FSince
    ),
    (   FUntil == none
    ->  true
    ;   wp_json_get(J, ts, none, Ts1), number(Ts1), Ts1 =< FUntil
    ).

hist_entry_kind(J, Kind) :-
    wp_json_get(J, kind, '', K0),
    hist_norm_atom(K0, K),
    ( K == '' -> Kind = prompt ; Kind = K ).

hist_entry_bool(J, Key, B) :-
    wp_json_get(J, Key, @(false), V),
    ( hist_bool_term(V, B0) -> B = B0 ; B = false ).

hist_dry_run_counts(Entries, Total, Passed, Failed) :-
    findall(1, ( member(J, Entries), hist_entry_bool(J, dry_run, true) ), DL),
    length(DL, Total),
    findall(1,
            ( member(J, Entries),
              hist_entry_bool(J, dry_run, true),
              hist_entry_bool(J, pass, true)
            ),
            PL),
    length(PL, Passed),
    Failed is Total - Passed.

hist_pass_rate(Passed, Failed, Rate) :-
    N is Passed + Failed,
    ( N > 0 -> Rate is round((Passed / N) * 10000) / 10000 ; Rate = 0 ).

hist_filter_json(FKind, FRepo, FTask, FDry, FPass, FSince, FUntil,
                 json([kind-FKind, repo-FRepo, task_id-FTask,
                       dry_run-DryJ, pass-PassJ,
                       since-SinceJ, until-UntilJ])) :-
    hist_opt_bool_json(FDry, DryJ),
    hist_opt_bool_json(FPass, PassJ),
    hist_opt_num_json(FSince, SinceJ),
    hist_opt_num_json(FUntil, UntilJ).

hist_opt_bool_json(any, @(null)) :- !.
hist_opt_bool_json(true, @(true)) :- !.
hist_opt_bool_json(false, @(false)) :- !.

hist_opt_num_json(none, @(null)) :- !.
hist_opt_num_json(N, N) :- number(N).

hist_resolve_file(Options, File) :-
    wp_opt(Options, history_file, '', FileOpt),
    (   atom(FileOpt), FileOpt \== ''
    ->  File = FileOpt
    ;   string(FileOpt), atom_string(FileOptA, FileOpt), FileOptA \== ''
    ->  File = FileOptA
    ;   wp_history_file(Options, File0),
        ( memberchk(File0, [off, no, false]) -> File = '' ; File = File0 )
    ).

hist_load('', [], 0, @(false)) :- !.
hist_load(File, Entries, Invalid, ExistsJ) :-
    (   exists_file(File)
    ->  ExistsJ = @(true),
        (   wp_store_read(File, Entries0, Invalid0)
        ->  Entries = Entries0, Invalid = Invalid0
        ;   format(atom(M), 'the history cannot be read: ~w', [File]),
            throw(hist_error(M))
        )
    ;   ExistsJ = @(false), Entries = [], Invalid = 0
    ).

hist_infos([], []).
hist_infos([J|Js], [Info|Infos]) :-
    hist_info(J, Info),
    hist_infos(Js, Infos).

hist_info(J, h(Kind, PassB, Calls, Prompt, Completion, ModelSec, TotalSec,
               Cache, Source, Label, Ts, ReviewJ, RepUsed, RegLoaded,
               RegAdded, RegRecorded, Artifacts)) :-
    wp_json_get(J, kind, '', K0),
    hist_atom(K0, K),
    ( K == '' -> Kind = prompt ; Kind = K ),
    wp_json_get(J, pass, @(false), PJ),
    hist_bool(PJ, PassB),
    % a run that starts others has its own calls in tokens, and in
    % tokens_of_tasks those that the entries of the others have too
    wp_json_get(J, tokens, json([]), TJ0),
    (   wp_json_get(J, tokens_of_tasks, none, TJ1), TJ1 = json(_)
    ->  wp_bundle_sum_usage([json([tokens-TJ0]), json([tokens-TJ1])], TJ)
    ;   TJ = TJ0
    ),
    hist_tok_num(TJ, J, calls, 0, Calls),
    hist_tok_num(TJ, J, prompt_tokens, 0, Prompt),
    hist_tok_num(TJ, J, completion_tokens, 0, Completion),
    hist_model_seconds(TJ, J, ModelSec),
    wp_json_get(J, seconds, undefined, S0),
    (   number(S0)
    ->  TotalSec = S0
    ;   wp_json_get(J, total_seconds, 0, S1),
        ( number(S1) -> TotalSec = S1 ; TotalSec = 0 )
    ),
    wp_json_get(J, cache_status, none, C0), hist_atom(C0, Cache),
    wp_json_get(J, source, unknown, Src0), hist_atom(Src0, Source),
    hist_task_label(J, Label),
    wp_json_get(J, ts, 0, Ts),
    wp_json_get(J, review, @(null), ReviewJ),
    wp_json_get(J, repairs_used, 0, R0),
    ( integer(R0) -> RepUsed = R0 ; RepUsed = 0 ),
    wp_json_get(J, regressions_loaded, 0, L0),
    ( integer(L0) -> RegLoaded = L0 ; RegLoaded = 0 ),
    wp_json_get(J, regressions_added, 0, A0),
    ( integer(A0) -> RegAdded = A0 ; RegAdded = 0 ),
    wp_json_get(J, regressions_recorded, 0, D0),
    ( integer(D0) -> RegRecorded = D0 ; RegRecorded = 0 ),
    wp_json_get(J, artifacts, '', Artifacts).

hist_tok_num(TJ, J, Key, Default, V) :-
    (   TJ = json(_),
        wp_json_get(TJ, Key, undefined, V0),
        number(V0)
    ->  V = V0
    ;   wp_json_get(J, Key, Default, V1),
        ( number(V1) -> V = V1 ; V = Default )
    ).

hist_model_seconds(TJ, J, V) :-
    (   TJ = json(_),
        wp_json_get(TJ, seconds, undefined, V0),
        number(V0)
    ->  V = V0
    ;   wp_json_get(J, model_seconds, 0, V1),
        ( number(V1) -> V = V1 ; V = 0 )
    ).

hist_task_label(J, Label) :-
    (   member(Key, [task, name, task_id, objective]),
        wp_json_get(J, Key, '', V),
        hist_atom(V, A), A \== ''
    ->  Label = A
    ;   Label = ''
    ),
    !.

hist_pass_counts(Infos, Passed, Failed) :-
    findall(1, ( member(h(_, true, _,_,_,_,_,_,_,_,_,_,_,_,_,_,_), Infos) ), Ps),
    findall(1, ( member(h(_, false, _,_,_,_,_,_,_,_,_,_,_,_,_,_,_), Infos) ), Fs),
    length(Ps, Passed), length(Fs, Failed).

hist_metrics(Infos, Calls, Prompt, Completion, ModelSec, TotalSec) :-
    hist_sum_idx(Infos, 3, CallsInt),
    hist_sum_idx(Infos, 4, PromptInt),
    hist_sum_idx(Infos, 5, CompletionInt),
    hist_sum_idx(Infos, 6, Model),
    hist_sum_idx(Infos, 7, Total),
    Calls = CallsInt, Prompt = PromptInt, Completion = CompletionInt,
    ModelSec is round(Model * 1000) / 1000,
    TotalSec is round(Total * 1000) / 1000.

hist_sum_idx(Infos, Idx, Total) :-
    findall(V,
            ( member(Info, Infos),
              arg(Idx, Info, V),
              number(V)
            ),
            Vs),
    cb_sum_list_local(Vs, 0, Total).

cb_sum_list_local([], Acc, Acc).
cb_sum_list_local([V|Vs], Acc, Total) :-
    Acc1 is Acc + V,
    cb_sum_list_local(Vs, Acc1, Total).

hist_sum_simple(Infos, Field, Total) :-
    findall(V,
            ( member(Info, Infos),
              hist_simple_val(Info, Field, V)
            ),
            Vs),
    cb_sum_list_local(Vs, 0, Total).

hist_simple_val(h(_,_,_,_,_,_,_,_,_,_,_,_,R,_,_,_,_), repairs, R).
hist_simple_val(h(_,_,_,_,_,_,_,_,_,_,_,_,_,RL,_,_,_), regressions_loaded, RL).
hist_simple_val(h(_,_,_,_,_,_,_,_,_,_,_,_,_,_,RA,_,_), regressions_added, RA).
hist_simple_val(h(_,_,_,_,_,_,_,_,_,_,_,_,_,_,_,RR,_), regressions_recorded, RR).

hist_cache_rows(Infos, Rows) :-
    findall(C, ( member(h(_,_,_,_,_,_,_,C,_,_,_,_,_,_,_,_,_), Infos) ), Cs),
    hist_count_rows(Cs, Rows).

hist_source_rows(Infos, Rows) :-
    findall(S, ( member(h(_,_,_,_,_,_,_,_,S,_,_,_,_,_,_,_,_), Infos) ), Ss),
    hist_count_rows(Ss, Rows).

hist_count_rows(Values, Rows) :-
    sort(Values, Unique),
    findall(json([status-V, count-N]),
            ( member(V, Unique),
              findall(1, member(V, Values), L),
              length(L, N)
            ),
            Rows).

hist_kind_rows(Infos, Rows) :-
    findall(K, ( member(h(K,_,_,_,_,_,_,_,_,_,_,_,_,_,_,_,_), Infos) ), Ks),
    sort(Ks, Kinds),
    findall(Row,
            ( member(K, Kinds),
              findall(I, ( member(I, Infos), I = h(K,_,_,_,_,_,_,_,_,_,_,_,_,_,_,_,_) ), Sub),
              hist_kind_row(K, Sub, Row)
            ),
            Rows).

hist_kind_row(K, Sub, json([kind-K, entries-N, passed-P, failed-F,
                            calls-C, prompt_tokens-Pr,
                            completion_tokens-Co, model_seconds-M,
                            total_seconds-S, avg_seconds-Avg,
                            cache_hits-H])) :-
    length(Sub, N),
    hist_pass_counts(Sub, P, F),
    hist_metrics(Sub, C, Pr, Co, M, S),
    ( N > 0 -> Avg is round((S / N) * 1000) / 1000 ; Avg = 0 ),
    findall(1, ( member(h(_,_,_,_,_,_,_,hit,_,_,_,_,_,_,_,_,_), Sub) ), HL),
    length(HL, H).

hist_review_counts(Infos, Row, Req, Acc, Rej) :-
    findall(1, ( member(I, Infos), hist_review_requested(I) ), RL),
    findall(1, ( member(I, Infos), hist_review_accepted(I) ), AL),
    findall(1, ( member(I, Infos), hist_review_rejected(I) ), JL),
    length(RL, Req), length(AL, Acc), length(JL, Rej),
    Row = json([requested-Req, accepted-Acc, rejected-Rej]).

hist_review_requested(h(_,_,_,_,_,_,_,_,_,_,_,RJ,_,_,_,_,_)) :-
    RJ = json(_).
hist_review_accepted(h(_,_,_,_,_,_,_,_,_,_,_,RJ,_,_,_,_,_)) :-
    RJ = json(_), wp_json_get(RJ, accepted, @(false), @(true)).
hist_review_rejected(h(_,_,_,_,_,_,_,_,_,_,_,RJ,_,_,_,_,_)) :-
    RJ = json(_), wp_json_get(RJ, accepted, @(false), @(false)).

hist_recent_rows(Infos, Limit, Rows) :-
    reverse(Infos, Rev),
    hist_take(Rev, Limit, Taken),
    findall(Row,
            ( member(h(Kind,Pass,Calls,Prompt,Comp,Model,Total,Cache,Source,
                      Label,Ts,ReviewJ,RepUsed,RegLoaded,RegAdded,RegRecorded,
                      Artifacts), Taken),
              hist_bool_json(Pass, PassJ),
              ( ReviewJ = json(_) -> Rv = ReviewJ ; Rv = @(null) ),
              Row = json([ts-Ts, kind-Kind, pass-PassJ, task-Label,
                          source-Source, cache_status-Cache,
                          calls-Calls, prompt_tokens-Prompt,
                          completion_tokens-Comp, model_seconds-Model,
                          total_seconds-Total, review-Rv,
                          repairs_used-RepUsed,
                          regressions_loaded-RegLoaded,
                          regressions_added-RegAdded,
                          regressions_recorded-RegRecorded,
                          artifacts-Artifacts])
            ),
            Rows).

hist_bool(@(true), true) :- !.
hist_bool(_, false).

hist_bool_json(true, @(true)) :- !.
hist_bool_json(false, @(false)).

hist_atom(X, A) :-
    (   atom(X) -> A = X
    ;   string(X) -> atom_string(A, X)
    ;   number(X) -> format(atom(A), '~w', [X])
    ;   A = none
    ).

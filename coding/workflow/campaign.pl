%% coding/workflow/campaign.pl -- bugyguard benchmark campaign runner.
%%
%% workflow_campaign_run(+Spec, +Options, -Report)
%%
%% Spec is a JSON campaign:
%%   {"name":"smoke", "repeat":1, "review":true, "cache":false,
%%    "baseline":"optional/previous/campaign.json",
%%    "tasks":[{"kind":"prompt", "name":"double", "prompt":"...",
%%              "method":"plan", "repairs":0, "targets":["python"],
%%              "sheets":{...}, ...},
%%             {"kind":"repo-task", "id":"B-1", "repo":"/path", ...}]}
%% Each task runs through workflow_prompt_run or workflow_repo_task_run,
%% optionally followed by independent review, repeat times. Rows record
%% quality (proof/execution/workspace/test/acceptance, cases, edges, random),
%% review verdict/counts/findings, tokens, model/total seconds and artifacts.
%% Writes campaign.json, campaign.md (including review findings), rows.jsonl
%% and per-run artifacts under runs/. Task summaries, totals and top-level
%% review_metrics aggregate review passed/failed/total and findings. An
%% optional baseline campaign.json yields per-task and aggregate deltas
%% including review_failed_delta. resume(File) or spec "resume" reuses
%% accepted rows from a previous campaign with matching task_hash/index/repeat
%% and reruns missing, failed or changed tasks. When the resumed campaign has
%% a sibling manifest.json it is verified (review.json ignored) before any row
%% reuse: valid manifests allow reuse, missing manifests keep legacy reuse,
%% and failed manifests force every row to rerun. min_pass_rate (0..1, default
%% 1) lets a complete campaign pass when passed/total meets the rate; a
%% fail-fast stopped campaign always fails.

:- use_module('coding/workflow/prompt_workflow.pl').
:- use_module('coding/workflow/repo_task.pl').
:- use_module('coding/workflow/review.pl').
:- use_module('coding/workflow/manifest.pl').
:- use_module(library(json)).
:- use_module(library(os)).
:- use_module(library(process)).

:- discontiguous cb_run_kind/9.

workflow_campaign_run(Spec, Options, Report) :-
    get_time(T0),
    cb_out_dir(Options, Out),
    wp_ensure_dir(Out),
    (   catch(cb_build(Spec, Options, Out, Plan), cb_error(Msg),
              Plan = error(Msg))
    ->  true
    ;   Plan = error('campaign preparation failed')
    ),
    (   Plan = error(Err)
    ->  cb_fail_report(Out, T0, Err, ReportIn)
    ;   catch(cb_run(Plan, Out, T0, ReportIn), E,
              ( cb_error_text(E, Err2),
                cb_fail_report(Out, T0, Err2, ReportIn) ))
    ),
    workflow_manifest_attach(Spec, Options, Out, ReportIn, Report),
    cb_history_append(Options, Report, Out).

cb_out_dir(Options, Out) :-
    wp_opt(Options, out, '', Out0),
    (   Out0 == ''
    ->  get_time(T), Ti is round(T),
        format(atom(Out), 'coding/workflow/runs/campaign-~d', [Ti])
    ;   Out = Out0
    ).

cb_error_text(cb_error(Msg), Msg) :- !.
cb_error_text(rt_error(Msg), Msg) :- !.
cb_error_text(E, Msg) :- format(atom(Msg), '~q', [E]).

cb_atom(X, A) :-
    ( atom(X) -> A = X
    ; string(X) -> atom_string(A, X)
    ; A = ''
    ), !.

cb_build(Spec, Options, _Out, Plan) :-
    ( Spec = json(_) -> true
    ; throw(cb_error('campaign spec must be a JSON object')) ),
    wp_json_get(Spec, name, campaign, Name0),
    ( atom(Name0) -> Name = Name0
    ; string(Name0) -> atom_string(Name, Name0)
    ; Name = campaign
    ),
    wp_json_get(Spec, tasks, [], TasksRaw),
    (   is_list(TasksRaw), TasksRaw \== [],
        forall(member(T, TasksRaw), T = json(_))
    ->  true
    ;   throw(cb_error('campaign requires a non-empty "tasks" list'))
    ),
    cb_expand_tasks(TasksRaw, TasksExpanded),
    cb_names_input(Spec, Options, only, Only),
    cb_names_input(Spec, Options, skip, Skip),
    cb_number_tasks(TasksExpanded, 1, Numbered),
    cb_filter_task_entries(Numbered, Only, Skip, TaskEntries),
    cb_spec_bool(Spec, fail_fast, false, FF0),
    wp_opt(Options, fail_fast, none, FFOpt),
    ( FFOpt == none -> FailFast = FF0 ; rt_bool(FFOpt, FailFast) ),
    cb_min_pass_rate(Spec, Options, MinPassRate),
    wp_json_get(Spec, repeat, 1, Rep0),
    ( integer(Rep0), Rep0 >= 1 -> RepSpec = Rep0 ; RepSpec = 1 ),
    wp_opt(Options, repeat, none, RepOpt),
    ( integer(RepOpt), RepOpt >= 1 -> Repeat = RepOpt ; Repeat = RepSpec ),
    cb_spec_bool(Spec, review, true, RevSpec),
    wp_opt(Options, review, none, RevOpt),
    ( RevOpt == none -> Review = RevSpec ; rt_bool(RevOpt, Review) ),
    cb_spec_bool(Spec, cache, false, CacheB),
    ( CacheB == true -> CacheMode = auto ; CacheMode = off ),
    wp_json_get(Spec, baseline, '', BaseSpec0),
    cb_atom(BaseSpec0, BaseSpec),
    wp_opt(Options, baseline, '', BaseOpt0),
    cb_atom(BaseOpt0, BaseOpt),
    ( BaseOpt \== '' -> BaselineFile = BaseOpt ; BaselineFile = BaseSpec ),
    (   BaselineFile \== ''
    ->  ( exists_file(BaselineFile) -> true
        ; throw(cb_error('campaign baseline file does not exist')) )
    ;   true
    ),
    wp_json_get(Spec, resume, '', ResumeSpec0),
    cb_atom(ResumeSpec0, ResumeSpec),
    wp_opt(Options, resume, '', ResumeOpt0),
    cb_atom(ResumeOpt0, ResumeOpt),
    ( ResumeOpt \== '' -> ResumeFile = ResumeOpt ; ResumeFile = ResumeSpec ),
    (   ResumeFile \== ''
    ->  ( exists_file(ResumeFile) -> true
        ; throw(cb_error('campaign resume file does not exist')) )
    ;   true
    ),
    Plan = cb_plan(Name, Repeat, TaskEntries, Review, CacheMode,
                   BaselineFile, ResumeFile, Only, Skip, FailFast,
                   MinPassRate).

cb_min_pass_rate(Spec, Options, Rate) :-
    wp_opt(Options, min_pass_rate, none, OptV),
    (   OptV == none
    ->  wp_json_get(Spec, min_pass_rate, 1, Raw)
    ;   Raw = OptV
    ),
    cb_norm_rate(Raw, Rate).

cb_norm_rate(Raw, Rate) :-
    cb_rate_number(Raw, N),
    number(N), N >= 0, N =< 1, !,
    Rate is round(N * 10000) / 10000.
cb_norm_rate(_, _) :-
    throw(cb_error('min_pass_rate must be a number between 0 and 1')).

cb_rate_number(N, N) :- number(N), !.
cb_rate_number(X, N) :-
    ( atom(X) -> atom_number(X, N)
    ; string(X) -> atom_string(X, A), atom_number(A, N)
    ; fail
    ), !.

cb_spec_bool(Spec, Key, Default, B) :-
    ( rt_present(Spec, Key, V) -> rt_bool(V, B) ; B = Default ).

cb_run(Plan, Out, T0, Report) :-
    Plan = cb_plan(Name, Repeat, TaskEntries, Review, CacheMode,
                   BaselineFile, ResumeFile, Only, Skip, FailFast,
                   MinPassRate),
    cb_load_resume(ResumeFile, PrevRows, _NPrev),
    cb_resume_manifest(ResumeFile, PrevRows, ActivePrevRows,
                       ManStatus, ManFile, ManError, ManCount),
    cb_run_all(Repeat, TaskEntries, Review, CacheMode, Out, ResumeFile,
               ActivePrevRows, FailFast, Rows, StoppedEarly),
    length(Rows, TotalTasks),
    cb_count_resumed(Rows, ReusedRows),
    RerunRows is TotalTasks - ReusedRows,
    cb_resume_summary(ResumeFile, PrevRows, TotalTasks, ReusedRows,
                      RerunRows, ManStatus, ManFile, ManError, ManCount,
                      ResumeJson),
    cb_task_summaries(TaskEntries, Rows, Summaries),
    cb_pairs(Summaries, Pairs),
    cb_totals(Rows, Totals),
    cb_baseline(BaselineFile, Summaries, Totals, BaselineJson),
    length(TaskEntries, TaskCount),
    ExpectedTasks is TaskCount * Repeat,
    wp_json_get(Totals, passed, 0, Passed),
    wp_json_get(Totals, failed, 0, Failed),
    wp_json_get(Totals, calls, 0, Calls),
    wp_json_get(Totals, prompt_tokens, 0, PromptTokens),
    wp_json_get(Totals, completion_tokens, 0, CompletionTokens),
    wp_json_get(Totals, total_seconds, 0, RowSec),
    wp_json_get(Totals, review_passed, 0, RevPassed),
    wp_json_get(Totals, review_failed, 0, RevFailed),
    wp_json_get(Totals, review_total, 0, RevTotal),
    wp_json_get(Totals, review_findings, [], RevFindings),
    ReviewMetrics = json([passed-RevPassed, failed-RevFailed,
                          total-RevTotal, findings-RevFindings]),
    get_time(T1),
    Wall0 is T1 - T0,
    WallSec is round(Wall0 * 1000) / 1000,
    cb_pass_rate(Passed, TotalTasks, PassRate),
    (   StoppedEarly == false, TotalTasks > 0, PassRate >= MinPassRate
    ->  AllPass = true
    ;   AllPass = false
    ),
    wp_bool_json(AllPass, PassJ),
    ( Review == true -> RevJ = @(true) ; RevJ = @(false) ),
    ( CacheMode == auto -> CacheJ = auto ; CacheJ = off ),
    ( FailFast == true -> FFJ = @(true) ; FFJ = @(false) ),
    ( StoppedEarly == true -> StopJ = @(true) ; StopJ = @(false) ),
    TotalTokens = json([calls-Calls, prompt_tokens-PromptTokens,
                        completion_tokens-CompletionTokens,
                        seconds-RowSec]),
    CampaignJson = json([tool-bugyguard, kind-campaign, name-Name,
                         pass-PassJ, repeat-Repeat, task_count-TaskCount,
                         expected_tasks-ExpectedTasks,
                         total_tasks-TotalTasks, passed-Passed,
                         failed-Failed, pass_rate-PassRate,
                         min_pass_rate-MinPassRate,
                         review-RevJ, cache-CacheJ,
                         fail_fast-FFJ, stopped_early-StopJ,
                         review_metrics-ReviewMetrics,
                         resume-ResumeJson,
                         filters-json([only-Only, skip-Skip]),
                         tasks-Summaries, pairs-Pairs,
                         rows-Rows, totals-Totals,
                         baseline-BaselineJson, tokens-TotalTokens,
                         wall_seconds-WallSec, total_seconds-WallSec,
                         artifacts-json([campaign-'campaign.json',
                                         markdown-'campaign.md',
                                         rows-'rows.jsonl',
                                         runs-'runs/'])]),
    wp_write_json_file(Out, 'campaign.json', CampaignJson),
    cb_write_rows_jsonl(Out, Rows),
    cb_write_markdown(Out, CampaignJson, Summaries, Totals, BaselineJson),
    Report = wp_report(AllPass, CampaignJson, TotalTokens, campaign,
                       WallSec, Out).

cb_pass_rate(Passed, Total, Rate) :-
    (   Total > 0
    ->  Rate is round((Passed / Total) * 10000) / 10000
    ;   Rate = 0
    ).

cb_load_resume('', [], 0) :- !.
cb_load_resume(File, Rows, N) :-
    (   catch(( read_file_to_codes(File, Codes), atom_codes(A, Codes),
                json_parse(A, BaseJ), BaseJ = json(_) ), _, fail)
    ->  true
    ;   throw(cb_error('campaign resume file is not readable JSON'))
    ),
    wp_json_get(BaseJ, rows, [], Rows0),
    ( is_list(Rows0) -> Rows = Rows0 ; Rows = [] ),
    length(Rows, N).

cb_count_resumed(Rows, N) :-
    findall(1,
            ( member(R, Rows),
              wp_json_get(R, resumed_from, none, V),
              V \== none
            ),
            L),
    length(L, N).

cb_resume_manifest('', [], [], missing, '', '', 0) :- !.
cb_resume_manifest(File, PrevRows, ActiveRows, Status, ManFile, Error,
                   Count) :-
    (   catch(file_directory_name(File, Dir0), _, fail)
    ->  cb_atom(Dir0, Dir)
    ;   Dir = '.'
    ),
    wp_file(Dir, 'manifest.json', ManFile),
    (   exists_file(ManFile)
    ->  (   catch(( workflow_manifest_run(
                        [dir(Dir), manifest(ManFile), action(verify),
                         ignore(['review.json'])], MR),
                    MR = wp_report(MPass, MQ, _, _, _, _) ), _, fail)
        ->  wp_json_get(MQ, file_count, 0, Count),
            (   MPass == true
            ->  Status = verified, ActiveRows = PrevRows, Error = ''
            ;   Status = failed, ActiveRows = [],
                wp_json_get(MQ, error, 'manifest verification failed', Err0),
                cb_atom(Err0, Error)
            )
        ;   Status = failed, ActiveRows = [], Count = 0,
            Error = 'manifest verification failed'
        )
    ;   Status = missing, ActiveRows = PrevRows, Count = 0, Error = ''
    ).

cb_resume_summary('', [], _Total, _Reused, _Rerun,
                  _MS, _MF, _ME, _MC, @(null)) :- !.
cb_resume_summary(File, PrevRows, Total, Reused, Rerun,
                  ManStatus, ManFile, ManError, ManCount,
                  json([file-File, previous_rows-NPrev,
                        reused-Reused, rerun-Rerun, total_rows-Total,
                        manifest-ManFile, manifest_status-ManStatus,
                        manifest_error-ManError,
                        manifest_file_count-ManCount])) :-
    length(PrevRows, NPrev).

cb_resume_row(PrevRows, I, R, Arm, Kind, Name, Hash, Review, ResumeFile, Row) :-
    member(PRow, PrevRows),
    wp_json_get(PRow, index, 0, RI), RI =:= I,
    wp_json_get(PRow, repeat, 0, RR), RR =:= R,
    wp_json_get(PRow, arm, e, RA0), cb_atom(RA0, RA), RA == Arm,
    wp_json_get(PRow, kind, '', RK0), cb_atom(RK0, RK), RK == Kind,
    wp_json_get(PRow, name, '', RN0), cb_atom(RN0, RN), RN == Name,
    wp_json_get(PRow, task_hash, '', RH0), cb_atom(RH0, RH),
    RH == Hash,
    ( Review == true ->
        wp_json_get(PRow, review_verdict, skipped, RV),
        cb_atom(RV, RVA), RVA \== skipped, RVA \== rejected
    ; true ),
    wp_json_get(PRow, accepted, @(false), AccJ), AccJ == @(true),
    wp_json_get(PRow, pass, @(false), PassJ), PassJ == @(true),
    wp_json_get(PRow, artifacts, '', Art0), cb_atom(Art0, Art),
    Art \== '', exists_directory(Art),
    wp_json_replace(PRow, resumed_from, ResumeFile, Row),
    !.

cb_task_hash(Task, Hash) :-
    catch(( json_codes(Task, Codes), atom_codes(Text, Codes),
            sha_hash(sha256, Text, H0) ), _, fail),
    cb_atom(H0, Hash),
    Hash \== '',
    !.
cb_task_hash(_Task, '').

cb_task_identity(Task, I, Arm, Kind, Name) :-
    cb_task_kind(Task, Kind),
    (   Kind == m
    ->  Arm = m,
        wp_json_get(Task, name, '', N0), cb_atom(N0, N1),
        ( N1 \== '' -> Name = N1
        ; format(atom(Name), 'm-task-~d', [I]) )
    ;   Kind == 'repo-task'
    ->  Arm = e,
        wp_json_get(Task, id, '', Id0), cb_atom(Id0, Id),
        ( Id \== '' -> Name = Id
        ; format(atom(Name), 'task-~d', [I]) )
    ;   Arm = e,
        wp_json_get(Task, name, '', N0), cb_atom(N0, N1),
        (   N1 \== ''
        ->  Name = N1
        ;   wp_json_get(Task, prompt, '', P0), cb_atom(P0, Prompt),
            (   catch(dv_task_signature(Prompt, sig(F, _, _)), _, fail)
            ->  Name = F
            ;   Name = task
            )
        )
    ).

cb_run_all(Repeat, TaskEntries, Review, CacheMode, Out, ResumeFile,
           PrevRows, FailFast, Rows, Stopped) :-
    cb_run_repeats(1, Repeat, TaskEntries, Review, CacheMode, Out,
                   ResumeFile, PrevRows, FailFast, Rows, Stopped).

cb_run_repeats(R, Repeat, _, _, _, _, _, _, _, [], false) :-
    R > Repeat, !.
cb_run_repeats(R, Repeat, TaskEntries, Review, CacheMode, Out,
               ResumeFile, PrevRows, FailFast, Rows, Stopped) :-
    cb_run_tasks(TaskEntries, R, Review, CacheMode, Out,
                 ResumeFile, PrevRows, FailFast, RowsR, StoppedR),
    (   StoppedR == true
    ->  Rows = RowsR, Stopped = true
    ;   R1 is R + 1,
        cb_run_repeats(R1, Repeat, TaskEntries, Review, CacheMode, Out,
                       ResumeFile, PrevRows, FailFast, Rest, Stopped),
        append(RowsR, Rest, Rows)
    ).

cb_run_tasks([], _, _, _, _, _, _, _, [], false).
cb_run_tasks([I-Task|Entries], R, Review, CacheMode, Out,
             ResumeFile, PrevRows, FailFast, [Row|Rows], Stopped) :-
    cb_task_identity(Task, I, Arm, Kind, Name),
    cb_task_hash(Task, Hash),
    (   ResumeFile \== '',
        catch(cb_resume_row(PrevRows, I, R, Arm, Kind, Name, Hash, Review,
                            ResumeFile, ResumedRow), _, fail)
    ->  Row = ResumedRow
    ;   format(atom(Sub), 'runs/run-~d/task-~d', [R, I]),
        wp_file(Out, Sub, TaskOut),
        wp_ensure_dir(TaskOut),
        catch(( once(cb_run_task(Task, I, R, TaskOut, Review, CacheMode,
                                 Hash, Row))
              -> true
              ; cb_run_task_failed(Task, I, R, TaskOut, Hash,
                                   'task run failed', Row)
              ),
              E,
              ( cb_error_text(E, Msg),
                cb_run_task_failed(Task, I, R, TaskOut, Hash, Msg, Row) ))
    ),
    (   FailFast == true,
        wp_json_get(Row, accepted, @(false), AccJ),
        AccJ == @(false)
    ->  Rows = [], Stopped = true
    ;   cb_run_tasks(Entries, R, Review, CacheMode, Out,
                     ResumeFile, PrevRows, FailFast, Rows, Stopped)
    ).

%% A task that fails before writing a report still yields a failed campaign
%% row (and a minimal report) instead of aborting the whole campaign.
cb_run_task_failed(Task, I, R, TaskOut, Hash, Msg, Row) :-
    cb_task_identity(Task, I, _Arm, Kind, Name),
    format(atom(MsgAtom), '~w', [Msg]),
    ( TaskOut == '' -> true
    ; wp_ensure_dir(TaskOut),
      wp_write_json_file(TaskOut, 'report.json',
          json([tool-bugyguard, kind-task-failed, pass- @(false),
                error-MsgAtom, quality-json([pass- @(false),
                    planned- @(false), proof_pass- @(false),
                    execution_pass- @(false), workspace_pass- @(false),
                    test_pass- @(false), conflicts-[], applied-[],
                    rollback_on_failure- @(false), rolled_back- @(false),
                    evidence-json([counts-json([])])])]))
    ),
    cb_review_task(TaskOut, false, false, @(false), skipped, 0, 0, 0, [],
                   false),
    cb_row_json(Row, I, R, e, Name, Kind, TaskOut, false, @(false),
                error, 0, 0, 0, [], Hash, false,
                json([calls-0, prompt_tokens-0, completion_tokens-0,
                      seconds-0]), 0, 0, 0, 0, 0, 0,
                @(false), @(false), @(false), @(false), @(false),
                unknown, model_only, 0).

cb_run_task(Task, I, R, TaskOut, Review, CacheMode, Hash, Row) :-
    cb_task_kind(Task, Kind),
    cb_run_kind(Kind, Task, I, R, TaskOut, Review, CacheMode, Hash, Row).

cb_task_kind(Task, Kind) :-
    wp_json_get(Task, kind, '', K0),
    cb_atom(K0, K),
    (   ( K == 'repo-task' ; K == repo_task )
    ->  Kind = 'repo-task'
    ;   K == prompt
    ->  Kind = prompt
    ;   K == pair
    ->  Kind = pair
    ;   K == m
    ->  Kind = m
    ;   ( rt_present(Task, repo, _) ; rt_present(Task, repository, _) )
    ->  Kind = 'repo-task'
    ;   Kind = prompt
    ),
    !.

cb_names_input(Spec, Options, Key, Names) :-
    wp_opt(Options, Key, none, V),
    (   V == none
    ->  wp_json_get(Spec, Key, [], V0),
        cb_names_list(V0, Names)
    ;   cb_names_list(V, Names)
    ).

cb_names_list(L, Out) :-
    (   is_list(L)
    ->  findall(A,
                ( member(X, L),
                  cb_name_atom(X, A),
                  A \== ''
                ),
                Out)
    ;   ( atom(L) ; string(L) )
    ->  cb_name_atom(L, A),
        (   A == ''
        ->  Out = []
        ;   atom_string(A, S),
            split_string(S, ",", " \t", Parts0),
            findall(P,
                    ( member(X, Parts0),
                      atom_string(P, X),
                      P \== ''
                    ),
                    Out)
        )
    ;   Out = []
    ).

cb_name_atom(X, A) :-
    ( atom(X) -> A = X
    ; string(X) -> atom_string(A, X)
    ; A = ''
    ).

cb_number_tasks([], _, []).
cb_number_tasks([Task|Tasks], I, [I-Task|Rest]) :-
    I1 is I + 1,
    cb_number_tasks(Tasks, I1, Rest).

cb_filter_task_entries(Entries, Only, Skip, Kept) :-
    findall(I-Task,
            ( member(I-Task, Entries),
              once(cb_task_identity(Task, I, _Arm, _Kind, Name)),
              ( Only == [] -> true ; memberchk(Name, Only) ),
              \+ memberchk(Name, Skip)
            ),
            Kept),
    (   Kept == []
    ->  throw(cb_error('campaign has no tasks after only/skip filter'))
    ;   true
    ).

cb_expand_tasks([], []).
cb_expand_tasks([Task|Tasks], Out) :-
    cb_task_kind(Task, Kind),
    (   Kind == pair
    ->  cb_expand_pair(Task, PairTasks)
    ;   PairTasks = [Task]
    ),
    cb_expand_tasks(Tasks, Rest),
    append(PairTasks, Rest, Out).

cb_expand_pair(Task, [ETask, MTask]) :-
    wp_json_get(Task, name, '', N0), cb_atom(N0, Name),
    ( Name == '' -> format(atom(Name1), 'pair', []) ; Name1 = Name ),
    wp_json_get(Task, prompt, '', P0), cb_atom(P0, Prompt),
    wp_json_get(Task, m_prompt, '', MP0), cb_atom(MP0, MPrompt0),
    ( MPrompt0 == '' -> MPrompt = Prompt ; MPrompt = MPrompt0 ),
    wp_json_get(Task, language, python, L0), cb_atom(L0, Language),
    cb_pair_m_path(Task, Language, MPath),
    wp_json_get(Task, test_cmd, '', TC0), cb_atom(TC0, TestCmd),
    ( TestCmd == '' -> throw(cb_error('pair task requires "test_cmd"')) ; true ),
    wp_json_get(Task, m_system, '', Sys0), cb_atom(Sys0, MSystem),
    wp_json_get(Task, test_timeout, 120000, Timeout),
    %% build E task by replacing kind and name
    wp_json_replace(Task, kind, prompt, ETask1),
    wp_json_replace(ETask1, name, Name1, ETask),
    MTask = json([kind-m, name-Name1, prompt-MPrompt,
                  language-Language, path-MPath, test_cmd-TestCmd,
                  system-MSystem, test_timeout-Timeout]).

cb_safe_rel_path(P) :-
    atom(P), P \== '',
    \+ sub_atom(P, 0, 1, _, '/'),
    atomic_list_concat(Parts, '/', P),
    Parts \== [],
    forall(member(Part, Parts),
           ( Part \== '', Part \== '.', Part \== '..' )),
    \+ sub_atom(P, _, 1, _, '\\').

cb_pair_m_path(Task, Language, Path) :-
    wp_json_get(Task, m_path, '', P0), cb_atom(P0, P),
    (   P \== ''
    ->  Path = P
    ;   wp_json_get(Task, paths, json(Pairs), _),
        memberchk(Language-P1, Pairs),
        cb_atom(P1, P2), P2 \== ''
    ->  Path = P2
    ;   Path = 'solution.py'
    ).

cb_run_kind(prompt, Task, I, R, TaskOut, Review, CacheMode, Hash, Row) :-
    wp_json_get(Task, prompt, '', P0),
    cb_atom(P0, Prompt),
    ( Prompt \== '' -> true ; throw(cb_error('campaign prompt task needs "prompt"')) ),
    BaseOpts = [out(TaskOut), history_file(off), cache(CacheMode)],
    wp_bundle_options(BaseOpts, Task, TaskOut, Prompt, Name, TaskOpts0),
    cb_prompt_task_options(Task, TaskOpts0, TaskOpts),
    workflow_prompt_run(Prompt, TaskOpts, PR),
    PR = wp_report(Pass, Q, Usage, Source, TotalSec, _Out),
    cb_review_task(TaskOut, Review, Pass, RAccepted, RVerdict,
                   RFailed, RPassed, RTotal, RFindings, Accepted),
    cb_prompt_metrics(Q, CR, CT, Ex, Ed, Ra, PP, EP, WP, TP, CStatus, RepUsed),
    cb_row_json(Row, I, R, e, Name, prompt, TaskOut, Pass, RAccepted,
                RVerdict, RFailed, RPassed, RTotal, RFindings, Hash,
                Accepted, Usage, TotalSec, CR, CT, Ex, Ed, Ra, PP, EP,
                WP, TP, @(true), CStatus, Source, RepUsed).
cb_run_kind('repo-task', Task, I, R, TaskOut, Review, CacheMode, Hash, Row) :-
    workflow_repo_task_run(Task,
        [out(TaskOut), history_file(off), cache(CacheMode)], PR),
    PR = wp_report(Pass, Q, Usage, Source, TotalSec, _Out),
    wp_json_get(Q, task_id, '', Id),
    ( Id == '' -> format(atom(Name), 'task-~d', [I]) ; Name = Id ),
    cb_review_task(TaskOut, Review, Pass, RAccepted, RVerdict,
                   RFailed, RPassed, RTotal, RFindings, Accepted),
    cb_repo_metrics(Q, CR, CT, Ex, Ed, Ra, PP, EP, WP, TP,
                    AccPass, RepUsed),
    wp_json_get(Q, cache, json([]), CacheJ0),
    wp_json_get(CacheJ0, status, none, CStatus),
    cb_row_json(Row, I, R, e, Name, 'repo-task', TaskOut, Pass, RAccepted,
                RVerdict, RFailed, RPassed, RTotal, RFindings, Hash,
                Accepted, Usage, TotalSec, CR, CT, Ex, Ed, Ra, PP, EP,
                WP, TP, AccPass, CStatus, Source, RepUsed).

cb_prompt_task_options(Task, Opts0, Opts) :-
    wp_strip_options(Opts0, [test_cmd, test_timeout], Opts1),
    wp_json_get(Task, test_cmd, '', TC0), cb_atom(TC0, TC),
    ( TC \== '' -> TCO = [test_cmd(TC)] ; TCO = [] ),
    wp_json_get(Task, test_timeout, 0, TT),
    ( integer(TT), TT > 0 -> TTO = [test_timeout(TT)] ; TTO = [] ),
    append(Opts1, TCO, O1),
    append(O1, TTO, Opts).

cb_run_kind(m, Task, I, R, TaskOut, _Review, _CacheMode, Hash, Row) :-
    wp_json_get(Task, name, '', N0), cb_atom(N0, Name0),
    ( Name0 == '' -> format(atom(Name), 'm-task-~d', [I]) ; Name = Name0 ),
    wp_json_get(Task, prompt, '', P0), cb_atom(P0, Prompt),
    ( Prompt \== '' -> true ; throw(cb_error('m task requires "prompt"')) ),
    wp_json_get(Task, language, python, L0), cb_atom(L0, Language),
    wp_json_get(Task, path, 'solution.py', Path0), cb_atom(Path0, Path),
    ( cb_safe_rel_path(Path) -> true
    ; throw(cb_error('campaign task path must be a safe relative path')) ),
    wp_json_get(Task, test_cmd, '', TC0), cb_atom(TC0, TestCmd),
    ( TestCmd \== '' -> true ; throw(cb_error('m task requires "test_cmd"')) ),
    wp_json_get(Task, system, '', Sys0), cb_atom(Sys0, SysOpt),
    cb_m_system(Language, SysOpt, System),
    wp_json_get(Task, test_timeout, 120000, TT0),
    ( integer(TT0), TT0 > 0 -> Timeout = TT0 ; Timeout = 120000 ),
    wp_file(TaskOut, 'workspace', Workspace),
    wp_ensure_dir(Workspace),
    wp_file(TaskOut, 'prompt.txt', PromptFile),
    atom_codes(Prompt, PromptCodes),
    write_file_from_codes(PromptFile, PromptCodes),
    get_time(Tb),
    wp_stats(Sb),
    (   catch(lv_ask(m_codegen, System, Prompt, Reply0), _, fail)
    ->  Have = true, cb_atom(Reply0, Reply)
    ;   Have = false, Reply = ''
    ),
    get_time(Tc),
    wp_stats(Sc),
    wp_usage(Sb, Sc, Tb, Tc, Usage, _ModelSec0),
    wp_file(TaskOut, 'response.txt', RespFile),
    atom_codes(Reply, ReplyCodes),
    write_file_from_codes(RespFile, ReplyCodes),
    (   Have == true
    ->  cb_extract_code(Reply, Code),
        atom_codes(Code, CodeCodes),
        length(CodeCodes, CodeChars),
        wp_file(Workspace, Path, SourceFile),
        wp_ensure_parent_dir(SourceFile),
        write_file_from_codes(SourceFile, CodeCodes)
    ;   CodeChars = 0
    ),
    wp_run_test_cmd(TestCmd, Timeout, Workspace, TaskOut,
                    TestJson, TestPass, _Wrongs),
    wp_write_json_file(TaskOut, 'tests.json', TestJson),
    ( Have == true, TestPass == true -> Pass = true ; Pass = false ),
    get_time(Td),
    Total0 is Td - Tb,
    TotalSec is round(Total0 * 1000) / 1000,
    wp_json_get(Usage, calls, 0, Calls),
    wp_json_get(Usage, prompt_tokens, 0, PromptTokens),
    wp_json_get(Usage, completion_tokens, 0, CompletionTokens),
    wp_json_get(Usage, seconds, 0, ModelSec),
    ( TestPass == true -> CR = 1 ; CR = 0 ),
    CT = 1,
    wp_bool_json(Pass, PassJ),
    wp_bool_json(TestPass, TestPassJ),
    ( Have == true -> HaveJ = @(true) ; HaveJ = @(false) ),
    Row = json([index-I, repeat-R, arm-m, name-Name, kind-m,
                artifacts-TaskOut, pass-PassJ,
                review_verdict-not_applicable, review_pass- @(true),
                review_failed-0, review_passed-0, review_total-0,
                review_findings-[], accepted-PassJ,
                cases_right-CR, cases_total-CT, examples-0,
                edge_cases-0, random_cases-0,
                proof_pass- @(false), execution_pass- @(false),
                workspace_pass- @(true), test_pass-TestPassJ,
                acceptance_pass- @(true), cache_status-off,
                source-model_only, repairs_used-0, task_hash-Hash,
                have_reply-HaveJ, code_chars-CodeChars,
                calls-Calls, prompt_tokens-PromptTokens,
                completion_tokens-CompletionTokens,
                model_seconds-ModelSec, total_seconds-TotalSec]).

cb_m_system(Language, SysOpt, System) :-
    (   SysOpt \== ''
    ->  System = SysOpt
    ;   format(atom(System),
               'You are a ~w programmer. Reply with only the complete ~w program, with no explanation and no markdown fences.',
               [Language, Language])
    ).

cb_extract_code(Reply, Code) :-
    cb_atom(Reply, ReplyA),
    atom_string(ReplyA, S),
    split_string(S, "\n", "\r", Raw),
    findall(A, ( member(X, Raw), atom_string(A, X) ), Lines),
    (   nth0(Idx, Lines, L),
        atom(L),
        sub_atom(L, 0, 3, _, '```')
    ->  cb_fence_lines(Lines, Idx, Content),
        (   Content == []
        ->  Code = ReplyA
        ;   atomic_list_concat(Content, '\n', Code)
        )
    ;   Code = ReplyA
    ).

cb_fence_lines(Lines, Idx, Content) :-
    Idx1 is Idx + 1,
    length(Before, Idx1),
    append(Before, Rest, Lines),
    cb_until_fence(Rest, Content).

cb_until_fence([], []) :- !.
cb_until_fence([L|Ls], Out) :-
    (   atom(L), sub_atom(L, 0, 3, _, '```')
    ->  Out = []
    ;   Out = [L|Rest],
        cb_until_fence(Ls, Rest)
    ).

cb_review_task(_TaskOut, false, Pass, @(true), skipped, 0, 0, 0, [], Pass) :- !.
cb_review_task(TaskOut, true, Pass, RAcceptedJ, RVerdict, RFailed,
               RPassed, RTotal, RFindings, Accepted) :-
    workflow_review_run(TaskOut, [], RV),
    RV = wp_report(RAccepted, RQ, _, _, _, _),
    wp_json_get(RQ, verdict, rejected, RVerdict0),
    ( atom(RVerdict0) -> RVerdict = RVerdict0 ; RVerdict = rejected ),
    wp_json_get(RQ, failed, 0, RFailed),
    wp_json_get(RQ, passed, 0, RPassed),
    wp_json_get(RQ, total_checks, 0, RTotal0),
    ( integer(RTotal0) -> RTotal = RTotal0 ; RTotal is RPassed + RFailed ),
    wp_json_get(RQ, findings, [], RFindings0),
    ( is_list(RFindings0) -> RFindings = RFindings0 ; RFindings = [] ),
    wp_bool_json(RAccepted, RAcceptedJ),
    ( Pass == true, RAccepted == true -> Accepted = true ; Accepted = false ).

cb_prompt_metrics(Q, CR, CT, Ex, Ed, Ra, PP, EP, WP, TP, CacheStatus, 0) :-
    wp_json_get(Q, execution, [], ExecRows),
    cb_sum_exec_rows(ExecRows, CR, CT),
    wp_json_get(Q, examples, 0, Ex),
    wp_json_get(Q, edge_cases, 0, Ed),
    wp_json_get(Q, random_cases, 0, Ra),
    wp_json_get(Q, proof_pass, @(false), PP),
    wp_json_get(Q, execution_pass, @(false), EP),
    wp_json_get(Q, workspace_pass, @(false), WP),
    wp_json_get(Q, test_pass, @(false), TP),
    wp_json_get(Q, cache, json([]), CacheJ),
    wp_json_get(CacheJ, status, none, CacheStatus).

cb_repo_metrics(Q, CR, CT, Ex, Ed, Ra, PP, EP, WP, TP, AccPass, RepUsed) :-
    wp_json_get(Q, test_pass, @(false), TP),
    wp_json_get(Q, acceptance_pass, @(false), AccPass),
    wp_json_get(Q, repairs, json([]), RJ),
    wp_json_get(RJ, used, 0, RepUsed),
    cb_repo_task_reports(Q, Reports),
    findall(ER,
            ( member(RQ, Reports),
              wp_json_get(RQ, execution, [], ERows),
              member(ER, ERows)
            ),
            ExecRows),
    cb_sum_exec_rows(ExecRows, CR, CT),
    cb_sum_field(Reports, examples, Ex),
    cb_sum_field(Reports, edge_cases, Ed),
    cb_sum_field(Reports, random_cases, Ra),
    cb_all_pass_field(Reports, proof_pass, PP),
    cb_all_pass_field(Reports, execution_pass, EP),
    cb_all_pass_field(Reports, workspace_pass, WP).

cb_repo_task_reports(Q, Reports) :-
    wp_json_get(Q, tasks, [], TaskRows),
    findall(RQ,
            ( member(TR, TaskRows),
              wp_json_get(TR, artifacts, '', D0),
              cb_atom(D0, D), D \== '',
              wp_file(D, 'report.json', RF),
              catch(( read_file_to_codes(RF, Codes),
                      atom_codes(A, Codes), json_parse(A, RJ),
                      wp_json_get(RJ, quality, json([]), RQ), RQ = json(_) ), _, fail)
            ),
            Reports).

cb_sum_exec_rows([], 0, 0).
cb_sum_exec_rows(Rows, Right, Total) :-
    findall(R, ( member(Row, Rows),
                 wp_json_get(Row, cases_right, 0, R) ), Rs),
    findall(T, ( member(Row, Rows),
                 wp_json_get(Row, cases_total, 0, T) ), Ts),
    cb_sum_list(Rs, 0, Right),
    cb_sum_list(Ts, 0, Total).

cb_sum_field(Objs, Key, Total) :-
    findall(V,
            ( member(O, Objs),
              wp_json_get(O, Key, 0, V),
              number(V)
            ),
            Vs),
    cb_sum_list(Vs, 0, Total).

cb_all_pass_field(Objs, _Key, @(true)) :-
    Objs == [], !.
cb_all_pass_field(Objs, Key, Val) :-
    findall(1,
            ( member(O, Objs),
              wp_json_get(O, Key, @(false), @(true))
            ),
            L),
    length(Objs, N), length(L, M),
    ( M =:= N -> Val = @(true) ; Val = @(false) ).

cb_sum_list([], Acc, Acc).
cb_sum_list([V|Vs], Acc, Total) :-
    ( number(V) -> Acc1 is Acc + V ; Acc1 = Acc ),
    cb_sum_list(Vs, Acc1, Total).

cb_row_json(Row, I, R, Arm, Name, Kind, TaskOut, Pass, RAcceptedJ,
            RVerdict, RFailed, RPassed, RTotal, RFindings, Hash, Accepted,
            Usage, TotalSec, CR, CT, Ex, Ed, Ra, PP, EP, WP, TP,
            AccPass, CacheStatus, Source, RepUsed) :-
    wp_json_get(Usage, calls, 0, Calls),
    wp_json_get(Usage, prompt_tokens, 0, Prompt),
    wp_json_get(Usage, completion_tokens, 0, Completion),
    wp_json_get(Usage, seconds, 0, ModelSec),
    wp_bool_json(Pass, PassJ),
    wp_bool_json(Accepted, AcceptedJ),
    Row = json([index-I, repeat-R, arm-Arm, name-Name, kind-Kind,
                task_hash-Hash, artifacts-TaskOut, pass-PassJ,
                review_verdict-RVerdict, review_pass-RAcceptedJ,
                review_failed-RFailed, review_passed-RPassed,
                review_total-RTotal, review_findings-RFindings,
                accepted-AcceptedJ,
                cases_right-CR, cases_total-CT,
                examples-Ex, edge_cases-Ed, random_cases-Ra,
                proof_pass-PP, execution_pass-EP,
                workspace_pass-WP, test_pass-TP,
                acceptance_pass-AccPass, cache_status-CacheStatus,
                source-Source, repairs_used-RepUsed,
                calls-Calls, prompt_tokens-Prompt,
                completion_tokens-Completion,
                model_seconds-ModelSec, total_seconds-TotalSec]).

cb_task_summaries([], _, []).
cb_task_summaries([I-Task|Entries], Rows, [Summary|Summaries]) :-
    findall(Row,
            ( member(Row, Rows),
              wp_json_get(Row, index, 0, RI), RI =:= I
            ),
            TRows),
    (   TRows = [First|_]
    ->  wp_json_get(First, name, '', Name),
        wp_json_get(First, kind, '', Kind),
        cb_summarize_rows(TRows, Name, Kind, I, Summary)
    ;   wp_json_get(Task, name, task, Name0),
        cb_atom(Name0, Name),
        Summary = json([index-I, arm-e, name-Name, kind-prompt,
                        runs-0, passed_runs-0, pass_at_1- @(false),
                        calls-0, prompt_tokens-0, completion_tokens-0,
                        model_seconds-0, total_seconds-0, avg_seconds-0,
                        review_passed_total-0, review_failed_total-0,
                        review_total-0, review_findings-[]])
    ),
    cb_task_summaries(Entries, Rows, Summaries).

cb_summarize_rows(Rows, Name, Kind, I, Summary) :-
    Rows = [First|_],
    wp_json_get(First, arm, e, Arm),
    length(Rows, Runs),
    findall(1, ( member(R, Rows),
                 wp_json_get(R, accepted, @(false), @(true)) ), PL),
    length(PL, PassedRuns),
    wp_json_get(First, accepted, @(false), PassAt1),
    wp_json_get(First, review_verdict, skipped, ReviewVerdict),
    cb_sum_rows_field(Rows, calls, 0, Calls),
    cb_sum_rows_field(Rows, prompt_tokens, 0, Prompt),
    cb_sum_rows_field(Rows, completion_tokens, 0, Completion),
    cb_sum_rows_field(Rows, model_seconds, 0, ModelSec),
    cb_sum_rows_field(Rows, total_seconds, 0, TotalSec),
    ( Runs > 0 -> Avg is round((TotalSec / Runs) * 1000) / 1000 ; Avg = 0 ),
    cb_sum_rows_field(Rows, review_passed, 0, RevPassed),
    cb_sum_rows_field(Rows, review_failed, 0, RevFailed),
    cb_sum_rows_field(Rows, review_total, 0, RevTotal),
    cb_collect_findings(Rows, RevFindings),
    Summary = json([index-I, arm-Arm, name-Name, kind-Kind, runs-Runs,
                    passed_runs-PassedRuns, pass_at_1-PassAt1,
                    review_verdict-ReviewVerdict,
                    calls-Calls, prompt_tokens-Prompt,
                    completion_tokens-Completion,
                    model_seconds-ModelSec, total_seconds-TotalSec,
                    avg_seconds-Avg,
                    review_passed_total-RevPassed,
                    review_failed_total-RevFailed,
                    review_total-RevTotal,
                    review_findings-RevFindings]).

cb_sum_rows_field(Rows, Key, Default, Total) :-
    findall(V,
            ( member(R, Rows),
              wp_json_get(R, Key, Default, V),
              number(V)
            ),
            Vs),
    cb_sum_list(Vs, 0, Total).

cb_collect_findings(Rows, Findings) :-
    findall(F,
            ( member(R, Rows),
              wp_json_get(R, review_findings, [], Fs),
              is_list(Fs),
              member(F, Fs),
              atom(F), F \== ''
            ),
            Fs0),
    sort(Fs0, Findings).

cb_pairs(Summaries, Pairs) :-
    findall(Pair,
            ( member(E, Summaries),
              wp_json_get(E, arm, e, e),
              wp_json_get(E, name, '', Name),
              member(M, Summaries),
              wp_json_get(M, arm, e, m),
              wp_json_get(M, name, '', Name),
              cb_pair_summary(E, M, Name, Pair)
            ),
            Pairs).

cb_pair_summary(E, M, Name, Pair) :-
    cb_get_pair_fields(E, e, EP1, EPassed, ECalls, EPrompt, EComp,
                       EModel, ETotal),
    cb_get_pair_fields(M, m, MP1, MPassed, MCalls, MPrompt, MComp,
                       MModel, MTotal),
    DPassed is MPassed - EPassed,
    DCalls is MCalls - ECalls,
    DPrompt is MPrompt - EPrompt,
    DComp is MComp - EComp,
    DModel is round((MModel - EModel) * 1000) / 1000,
    DTotal is round((MTotal - ETotal) * 1000) / 1000,
    Pair = json([name-Name,
                 e_pass_at_1-EP1, m_pass_at_1-MP1,
                 e_passed_runs-EPassed, m_passed_runs-MPassed,
                 passed_runs_delta-DPassed,
                 e_calls-ECalls, m_calls-MCalls, calls_delta-DCalls,
                 e_prompt_tokens-EPrompt, m_prompt_tokens-MPrompt,
                 prompt_tokens_delta-DPrompt,
                 e_completion_tokens-EComp, m_completion_tokens-MComp,
                 completion_tokens_delta-DComp,
                 e_model_seconds-EModel, m_model_seconds-MModel,
                 model_seconds_delta-DModel,
                 e_total_seconds-ETotal, m_total_seconds-MTotal,
                 total_seconds_delta-DTotal]).

cb_get_pair_fields(S, _Arm, PassAt1, Passed, Calls, Prompt, Comp,
                   Model, Total) :-
    wp_json_get(S, pass_at_1, @(false), PassAt1),
    wp_json_get(S, passed_runs, 0, Passed),
    wp_json_get(S, calls, 0, Calls),
    wp_json_get(S, prompt_tokens, 0, Prompt),
    wp_json_get(S, completion_tokens, 0, Comp),
    wp_json_get(S, model_seconds, 0, Model),
    wp_json_get(S, total_seconds, 0, Total).

cb_totals(Rows, Totals) :-
    length(Rows, Total),
    findall(1, ( member(R, Rows),
                 wp_json_get(R, accepted, @(false), @(true)) ), PL),
    length(PL, Passed),
    Failed is Total - Passed,
    cb_sum_rows_field(Rows, calls, 0, Calls),
    cb_sum_rows_field(Rows, prompt_tokens, 0, Prompt),
    cb_sum_rows_field(Rows, completion_tokens, 0, Completion),
    cb_sum_rows_field(Rows, model_seconds, 0, ModelSec),
    cb_sum_rows_field(Rows, total_seconds, 0, TotalSec),
    cb_sum_rows_field(Rows, cases_right, 0, CR),
    cb_sum_rows_field(Rows, cases_total, 0, CT),
    cb_sum_rows_field(Rows, examples, 0, Ex),
    cb_sum_rows_field(Rows, edge_cases, 0, Ed),
    cb_sum_rows_field(Rows, random_cases, 0, Ra),
    cb_sum_rows_field(Rows, repairs_used, 0, RepUsed),
    cb_sum_rows_field(Rows, review_passed, 0, RevPassed),
    cb_sum_rows_field(Rows, review_failed, 0, RevFailed),
    cb_sum_rows_field(Rows, review_total, 0, RevTotal),
    cb_collect_findings(Rows, RevFindings),
    Totals = json([total_tasks-Total, passed-Passed, failed-Failed,
                   calls-Calls, prompt_tokens-Prompt,
                   completion_tokens-Completion,
                   model_seconds-ModelSec, total_seconds-TotalSec,
                   cases_right-CR, cases_total-CT,
                   examples-Ex, edge_cases-Ed, random_cases-Ra,
                   repairs_used-RepUsed, review_passed-RevPassed,
                   review_failed-RevFailed, review_total-RevTotal,
                   review_findings-RevFindings]).

cb_baseline('', _, _, @(null)) :- !.
cb_baseline(File, Summaries, Totals, BaselineJson) :-
    (   catch(( read_file_to_codes(File, Codes), atom_codes(A, Codes),
                json_parse(A, BaseJ), BaseJ = json(_) ), _, fail)
    ->  true
    ;   throw(cb_error('campaign baseline is not readable JSON'))
    ),
    wp_json_get(BaseJ, tasks, [], BaseTasks),
    findall(Delta,
            ( member(S, Summaries),
              cb_baseline_delta(S, BaseTasks, Delta)
            ),
            Deltas),
    findall(1, ( member(D, Deltas),
                 wp_json_get(D, found, @(false), @(true)) ), ML),
    length(ML, Matched),
    wp_json_get(BaseJ, totals, json([]), BaseTotals),
    cb_baseline_totals(Totals, BaseTotals, TotalsDelta),
    BaselineJson = json([path-File, matched-Matched,
                         tasks-Deltas, totals-TotalsDelta]).

cb_baseline_delta(S, BaseTasks, Delta) :-
    wp_json_get(S, name, '', Name),
    wp_json_get(S, kind, '', Kind),
    wp_json_get(S, arm, e, Arm),
    wp_json_get(S, runs, 0, Runs),
    wp_json_get(S, passed_runs, 0, Passed),
    wp_json_get(S, pass_at_1, @(false), PassAt1),
    wp_json_get(S, calls, 0, Calls),
    wp_json_get(S, prompt_tokens, 0, Prompt),
    wp_json_get(S, completion_tokens, 0, Completion),
    wp_json_get(S, model_seconds, 0, ModelSec),
    wp_json_get(S, total_seconds, 0, TotalSec),
    wp_json_get(S, review_failed_total, 0, RevFailedA),
    (   member(B, BaseTasks),
        wp_json_get(B, name, '', Name),
        wp_json_get(B, kind, '', Kind),
        wp_json_get(B, arm, e, Arm)
    ->  Found = @(true),
        wp_json_get(B, runs, 0, BRuns),
        wp_json_get(B, passed_runs, 0, BPassed),
        wp_json_get(B, pass_at_1, @(false), BPassAt1),
        wp_json_get(B, calls, 0, BCalls),
        wp_json_get(B, prompt_tokens, 0, BPrompt),
        wp_json_get(B, completion_tokens, 0, BCompletion),
        wp_json_get(B, model_seconds, 0, BModelSec),
        wp_json_get(B, total_seconds, 0, BTotalSec),
        wp_json_get(B, review_failed_total, 0, RevFailedB),
        DPassed is Passed - BPassed,
        DCalls is Calls - BCalls,
        DPrompt is Prompt - BPrompt,
        DCompletion is Completion - BCompletion,
        DModel is round((ModelSec - BModelSec) * 1000) / 1000,
        DTotal is round((TotalSec - BTotalSec) * 1000) / 1000
    ;   Found = @(false),
        BRuns = 0, BPassed = 0, BPassAt1 = @(false),
        BCalls = 0, BPrompt = 0, BCompletion = 0,
        BModelSec = 0, BTotalSec = 0, RevFailedB = 0,
        DPassed = 0, DCalls = 0, DPrompt = 0, DCompletion = 0,
        DModel = 0, DTotal = 0
    ),
    DRevFailed is RevFailedA - RevFailedB,
    Delta = json([name-Name, kind-Kind, arm-Arm, found-Found,
                  runs_after-Runs, runs_before-BRuns,
                  passed_runs_after-Passed, passed_runs_before-BPassed,
                  passed_runs_delta-DPassed,
                  pass_at_1_after-PassAt1, pass_at_1_before-BPassAt1,
                  calls_delta-DCalls, prompt_tokens_delta-DPrompt,
                  completion_tokens_delta-DCompletion,
                  model_seconds_delta-DModel,
                  total_seconds_delta-DTotal,
                  review_failed_after-RevFailedA,
                  review_failed_before-RevFailedB,
                  review_failed_delta-DRevFailed]).

cb_baseline_totals(Totals, BaseTotals, Delta) :-
    findall(Key-DeltaVal,
            ( member(Key, [passed, failed, calls, prompt_tokens,
                           completion_tokens, model_seconds, total_seconds,
                           cases_right, cases_total, examples, edge_cases,
                           random_cases, repairs_used, review_passed,
                           review_failed, review_total]),
              wp_json_get(Totals, Key, 0, A),
              wp_json_get(BaseTotals, Key, 0, B),
              cb_delta_value(Key, A, B, DeltaVal)
            ),
            Pairs),
    Delta = json(Pairs).

cb_delta_value(Key, A, B, D) :-
    (   number(A), number(B)
    ->  ( memberchk(Key, [model_seconds, total_seconds])
        ->  D is round((A - B) * 1000) / 1000
        ;   D is A - B
        )
    ;   D = 0
    ).

cb_write_rows_jsonl(Out, Rows) :-
    findall(Cs,
            ( member(Row, Rows),
              json_codes(Row, Codes),
              append(Codes, [10], Cs)
            ),
            Lines),
    append(Lines, All),
    wp_file(Out, 'rows.jsonl', File),
    write_file_from_codes(File, All).

cb_write_markdown(Out, CampaignJson, Summaries, Totals, BaselineJson) :-
    wp_json_get(CampaignJson, name, '', Name),
    wp_json_get(CampaignJson, pass, @(false), PassJ),
    ( PassJ == @(true) -> PassS = true ; PassS = false ),
    wp_json_get(Totals, total_tasks, 0, Total),
    wp_json_get(Totals, passed, 0, Passed),
    wp_json_get(Totals, failed, 0, Failed),
    wp_json_get(Totals, calls, 0, Calls),
    wp_json_get(Totals, prompt_tokens, 0, Prompt),
    wp_json_get(Totals, completion_tokens, 0, Completion),
    wp_json_get(Totals, model_seconds, 0, ModelSec),
    wp_json_get(Totals, total_seconds, 0, TotalSec),
    wp_json_get(Totals, review_passed, 0, RevPassed),
    wp_json_get(Totals, review_failed, 0, RevFailed),
    wp_json_get(Totals, review_findings, [], RevFindings),
    length(RevFindings, NRevFindings),
    wp_json_get(CampaignJson, pass_rate, 0, PassRateMd),
    wp_json_get(CampaignJson, min_pass_rate, 1, MinRateMd),
    format(atom(Header),
           '# Bugyguard campaign: ~w~n~npass: ~w  pass_rate: ~w  min_pass_rate: ~w  tasks: ~w (passed ~w, failed ~w)~ncalls: ~w  prompt_tokens: ~w  completion_tokens: ~w  model_seconds: ~ws  total_seconds: ~ws~nreview: passed=~w failed=~w findings=~w~n~n',
           [Name, PassS, PassRateMd, MinRateMd, Total, Passed, Failed,
            Calls, Prompt, Completion, ModelSec, TotalSec, RevPassed,
            RevFailed, NRevFindings]),
    format(atom(TableHdr),
           '| task | kind | runs | passed | pass@1 | calls | prompt | completion | model_s | total_s | review |~n|---|---|---|---|---|---|---|---|---|---|---|~n',
           []),
    findall(Line,
            ( member(S, Summaries),
              wp_json_get(S, name, '', SN),
              wp_json_get(S, kind, '', SK),
              wp_json_get(S, runs, 0, SRuns),
              wp_json_get(S, passed_runs, 0, SPass),
              wp_json_get(S, pass_at_1, @(false), SP1),
              ( SP1 == @(true) -> SP1S = true ; SP1S = false ),
              wp_json_get(S, calls, 0, SCalls),
              wp_json_get(S, prompt_tokens, 0, SPrompt),
              wp_json_get(S, completion_tokens, 0, SComp),
              wp_json_get(S, model_seconds, 0, SModel),
              wp_json_get(S, total_seconds, 0, STotal),
              wp_json_get(S, review_verdict, skipped, SRV),
              format(atom(Line),
                     '| ~w | ~w | ~w | ~w/~w | ~w | ~w | ~w | ~w | ~ws | ~ws | ~w |~n',
                     [SN, SK, SRuns, SPass, SRuns, SP1S, SCalls, SPrompt,
                      SComp, SModel, STotal, SRV])
            ),
            Lines),
    wp_json_get(CampaignJson, pairs, [], Pairs),
    (   Pairs == []
    ->  PairText = ''
    ;   PairHdr = '\n| pair | E pass@1 | M pass@1 | passed delta | calls delta | prompt delta |\n|---|---|---|---|---|---|\n',
        findall(PLine,
                ( member(PR, Pairs),
                  wp_json_get(PR, name, '', PN),
                  wp_json_get(PR, e_pass_at_1, @(false), PEP),
                  ( PEP == @(true) -> PEPS = true ; PEPS = false ),
                  wp_json_get(PR, m_pass_at_1, @(false), PMP),
                  ( PMP == @(true) -> PMPS = true ; PMPS = false ),
                  wp_json_get(PR, passed_runs_delta, 0, PPD),
                  wp_json_get(PR, calls_delta, 0, PCD),
                  wp_json_get(PR, prompt_tokens_delta, 0, PPTD),
                  format(atom(PLine),
                         '| ~w | ~w | ~w | ~w | ~w | ~w |~n',
                         [PN, PEPS, PMPS, PPD, PCD, PPTD])
                ),
                PLines),
        atomic_list_concat([PairHdr|PLines], PairText)
    ),
    (   BaselineJson == @(null)
    ->  BaseText = ''
    ;   wp_json_get(BaselineJson, matched, 0, Matched),
        format(atom(BaseText), '~nBaseline matched ~w task(s).~n', [Matched])
    ),
    (   RevFindings == []
    ->  FindingsText = ''
    ;   findall(BLine,
                ( member(F, RevFindings),
                  format(atom(BLine), '- ~w~n', [F])
                ),
                BLines),
        atomic_list_concat(['\nReview findings:\n'|BLines], FindingsText)
    ),
    wp_json_get(CampaignJson, resume, @(null), ResumeMdJ),
    (   ResumeMdJ == @(null)
    ->  ResumeText = ''
    ;   wp_json_get(ResumeMdJ, file, '', RFile),
        wp_json_get(ResumeMdJ, reused, 0, RReused),
        wp_json_get(ResumeMdJ, rerun, 0, RRerun),
        wp_json_get(ResumeMdJ, manifest_status, missing, RManStatus),
        wp_json_get(ResumeMdJ, manifest_file_count, 0, RManCount),
        format(atom(ResumeText),
               '~nResumed from ~w: reused ~w row(s), reran ~w row(s). Resume manifest: ~w (~w files).~n',
               [RFile, RReused, RRerun, RManStatus, RManCount])
    ),
    append([Header, TableHdr], Lines, Part1),
    append(Part1, [PairText, BaseText, ResumeText, FindingsText], Parts),
    atomic_list_concat(Parts, Text),
    atom_codes(Text, Codes),
    wp_file(Out, 'campaign.md', File),
    write_file_from_codes(File, Codes).

cb_fail_report(Out, T0, Msg, Report) :-
    get_time(T1),
    Total0 is T1 - T0,
    TotalSec is round(Total0 * 1000) / 1000,
    Zero = json([calls-0, prompt_tokens-0, completion_tokens-0, seconds-0]),
    CampaignJson = json([tool-bugyguard, kind-campaign, pass- @(false),
                         error-Msg, tasks-[], rows-[], totals-json([]),
                         review_metrics-json([passed-0, failed-0,
                                              total-0, findings-[]]),
                         resume- @(null),
                         filters-json([only-[], skip-[]]),
                         pass_rate-0, min_pass_rate-1,
                         fail_fast- @(false), stopped_early- @(false),
                         expected_tasks-0,
                         baseline- @(null), tokens-Zero,
                         wall_seconds-TotalSec, total_seconds-TotalSec,
                         artifacts-json([campaign-'campaign.json'])]),
    wp_write_json_file(Out, 'campaign.json', CampaignJson),
    Report = wp_report(false, CampaignJson, Zero, campaign, TotalSec, Out).

cb_history_append(Options, Report, Out) :-
    wp_history_file(Options, File),
    (   memberchk(File, [off, no, false])
    ->  true
    ;   Report = wp_report(Pass, Q, Usage, _, TotalSec, Out),
        get_time(Now),
        wp_tool_version(Version),
        wp_json_get(Q, name, '', Name),
        wp_json_get(Q, repeat, 0, Repeat),
        wp_json_get(Q, total_tasks, 0, Total),
        wp_json_get(Q, passed, 0, Passed),
        wp_json_get(Q, failed, 0, Failed),
        wp_json_get(Q, pass_rate, 0, PassRateH),
        wp_json_get(Q, min_pass_rate, 1, MinRateH),
        wp_bool_json(Pass, PJ),
        json_codes(json([ts-Now, tool-bugyguard, kind-campaign,
                         version-Version, pass-PJ, name-Name,
                         repeat-Repeat, total_tasks-Total,
                         passed-Passed, failed-Failed,
                         pass_rate-PassRateH,
                         min_pass_rate-MinRateH,
                         tokens-Usage, seconds-TotalSec,
                         artifacts-Out]), Codes),
        append(Codes, [10], Cs),
        wp_ensure_parent_dir(File),
        catch(append_file_from_codes(File, Cs), _, true)
    ).

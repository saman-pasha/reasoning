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
%% review verdict, tokens, model/total seconds and artifacts. Writes
%% campaign.json, campaign.md, rows.jsonl and per-run artifacts under runs/.
%% An optional baseline campaign.json yields per-task and aggregate deltas.

:- use_module('coding/workflow/prompt_workflow.pl').
:- use_module('coding/workflow/repo_task.pl').
:- use_module('coding/workflow/review.pl').
:- use_module(library(json)).
:- use_module(library(os)).
:- use_module(library(process)).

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
    ->  cb_fail_report(Out, T0, Err, Report)
    ;   catch(cb_run(Plan, Out, T0, Report), E,
              ( cb_error_text(E, Err2),
                cb_fail_report(Out, T0, Err2, Report) ))
    ),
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
    ).

cb_build(Spec, Options, _Out, Plan) :-
    ( Spec = json(_) -> true
    ; throw(cb_error('campaign spec must be a JSON object')) ),
    wp_json_get(Spec, name, campaign, Name0),
    ( atom(Name0) -> Name = Name0
    ; string(Name0) -> atom_string(Name, Name0)
    ; Name = campaign
    ),
    wp_json_get(Spec, tasks, [], Tasks),
    (   is_list(Tasks), Tasks \== [],
        forall(member(T, Tasks), T = json(_))
    ->  true
    ;   throw(cb_error('campaign requires a non-empty "tasks" list'))
    ),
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
    Plan = cb_plan(Name, Repeat, Tasks, Review, CacheMode, BaselineFile).

cb_spec_bool(Spec, Key, Default, B) :-
    ( rt_present(Spec, Key, V) -> rt_bool(V, B) ; B = Default ).

cb_run(Plan, Out, T0, Report) :-
    Plan = cb_plan(Name, Repeat, Tasks, Review, CacheMode, BaselineFile),
    cb_run_all(Repeat, Tasks, Review, CacheMode, Out, Rows),
    cb_task_summaries(Tasks, Rows, Summaries),
    cb_totals(Rows, Totals),
    cb_baseline(BaselineFile, Summaries, Totals, BaselineJson),
    length(Rows, TotalTasks),
    length(Tasks, TaskCount),
    wp_json_get(Totals, passed, 0, Passed),
    wp_json_get(Totals, failed, 0, Failed),
    wp_json_get(Totals, calls, 0, Calls),
    wp_json_get(Totals, prompt_tokens, 0, PromptTokens),
    wp_json_get(Totals, completion_tokens, 0, CompletionTokens),
    wp_json_get(Totals, total_seconds, 0, RowSec),
    get_time(T1),
    Wall0 is T1 - T0,
    WallSec is round(Wall0 * 1000) / 1000,
    (   TotalTasks > 0, Passed =:= TotalTasks
    ->  AllPass = true
    ;   AllPass = false
    ),
    wp_bool_json(AllPass, PassJ),
    ( Review == true -> RevJ = @(true) ; RevJ = @(false) ),
    ( CacheMode == auto -> CacheJ = auto ; CacheJ = off ),
    TotalTokens = json([calls-Calls, prompt_tokens-PromptTokens,
                        completion_tokens-CompletionTokens,
                        seconds-RowSec]),
    CampaignJson = json([tool-bugyguard, kind-campaign, name-Name,
                         pass-PassJ, repeat-Repeat, task_count-TaskCount,
                         total_tasks-TotalTasks, passed-Passed,
                         failed-Failed, review-RevJ, cache-CacheJ,
                         tasks-Summaries, rows-Rows, totals-Totals,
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

cb_run_all(Repeat, Tasks, Review, CacheMode, Out, Rows) :-
    cb_run_repeats(1, Repeat, Tasks, Review, CacheMode, Out, Rows).

cb_run_repeats(R, Repeat, _, _, _, _, []) :-
    R > Repeat, !.
cb_run_repeats(R, Repeat, Tasks, Review, CacheMode, Out, Rows) :-
    cb_run_tasks(Tasks, 1, R, Review, CacheMode, Out, RowsR),
    R1 is R + 1,
    cb_run_repeats(R1, Repeat, Tasks, Review, CacheMode, Out, Rest),
    append(RowsR, Rest, Rows).

cb_run_tasks([], _, _, _, _, _, []).
cb_run_tasks([Task|Tasks], I, R, Review, CacheMode, Out, [Row|Rows]) :-
    format(atom(Sub), 'runs/run-~d/task-~d', [R, I]),
    wp_file(Out, Sub, TaskOut),
    wp_ensure_dir(TaskOut),
    once(catch(cb_run_task(Task, I, R, TaskOut, Review, CacheMode, Row), E,
               ( cb_error_text(E, Msg),
                 format(atom(Why), 'task ~d run ~d failed to run: ~w',
                        [I, R, Msg]),
                 throw(cb_error(Why)) ))),
    I1 is I + 1,
    cb_run_tasks(Tasks, I1, R, Review, CacheMode, Out, Rows).

cb_run_task(Task, I, R, TaskOut, Review, CacheMode, Row) :-
    cb_task_kind(Task, Kind),
    cb_run_kind(Kind, Task, I, R, TaskOut, Review, CacheMode, Row).

cb_task_kind(Task, Kind) :-
    wp_json_get(Task, kind, '', K0),
    cb_atom(K0, K),
    (   ( K == 'repo-task' ; K == repo_task )
    ->  Kind = 'repo-task'
    ;   K == prompt
    ->  Kind = prompt
    ;   ( rt_present(Task, repo, _) ; rt_present(Task, repository, _) )
    ->  Kind = 'repo-task'
    ;   Kind = prompt
    ),
    !.

cb_run_kind(prompt, Task, I, R, TaskOut, Review, CacheMode, Row) :-
    wp_json_get(Task, prompt, '', P0),
    cb_atom(P0, Prompt),
    ( Prompt \== '' -> true ; throw(cb_error('campaign prompt task needs "prompt"')) ),
    BaseOpts = [out(TaskOut), history_file(off), cache(CacheMode)],
    wp_bundle_options(BaseOpts, Task, TaskOut, Prompt, Name, TaskOpts),
    workflow_prompt_run(Prompt, TaskOpts, PR),
    PR = wp_report(Pass, Q, Usage, Source, TotalSec, _Out),
    cb_review_task(TaskOut, Review, Pass, RAccepted, RVerdict,
                   RFailed, Accepted),
    cb_prompt_metrics(Q, CR, CT, Ex, Ed, Ra, PP, EP, WP, TP, CStatus, RepUsed),
    cb_row_json(Row, I, R, Name, prompt, TaskOut, Pass, RAccepted,
                RVerdict, RFailed, Accepted, Usage, TotalSec,
                CR, CT, Ex, Ed, Ra, PP, EP, WP, TP, @(true), CStatus,
                Source, RepUsed).
cb_run_kind('repo-task', Task, I, R, TaskOut, Review, CacheMode, Row) :-
    workflow_repo_task_run(Task,
        [out(TaskOut), history_file(off), cache(CacheMode)], PR),
    PR = wp_report(Pass, Q, Usage, Source, TotalSec, _Out),
    wp_json_get(Q, task_id, '', Id),
    ( Id == '' -> format(atom(Name), 'task-~d', [I]) ; Name = Id ),
    cb_review_task(TaskOut, Review, Pass, RAccepted, RVerdict,
                   RFailed, Accepted),
    cb_repo_metrics(Q, CR, CT, Ex, Ed, Ra, PP, EP, WP, TP,
                    AccPass, RepUsed),
    wp_json_get(Q, cache, json([]), CacheJ0),
    wp_json_get(CacheJ0, status, none, CStatus),
    cb_row_json(Row, I, R, Name, 'repo-task', TaskOut, Pass, RAccepted,
                RVerdict, RFailed, Accepted, Usage, TotalSec,
                CR, CT, Ex, Ed, Ra, PP, EP, WP, TP, AccPass, CStatus,
                Source, RepUsed).

cb_review_task(_TaskOut, false, Pass, @(true), skipped, 0, Pass) :- !.
cb_review_task(TaskOut, true, Pass, RAcceptedJ, RVerdict, RFailed, Accepted) :-
    workflow_review_run(TaskOut, [], RV),
    RV = wp_report(RAccepted, RQ, _, _, _, _),
    wp_json_get(RQ, verdict, rejected, RVerdict0),
    ( atom(RVerdict0) -> RVerdict = RVerdict0 ; RVerdict = rejected ),
    wp_json_get(RQ, failed, 0, RFailed),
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

cb_row_json(Row, I, R, Name, Kind, TaskOut, Pass, RAcceptedJ,
            RVerdict, RFailed, Accepted, Usage, TotalSec,
            CR, CT, Ex, Ed, Ra, PP, EP, WP, TP, AccPass, CacheStatus,
            Source, RepUsed) :-
    wp_json_get(Usage, calls, 0, Calls),
    wp_json_get(Usage, prompt_tokens, 0, Prompt),
    wp_json_get(Usage, completion_tokens, 0, Completion),
    wp_json_get(Usage, seconds, 0, ModelSec),
    wp_bool_json(Pass, PassJ),
    wp_bool_json(Accepted, AcceptedJ),
    Row = json([index-I, repeat-R, name-Name, kind-Kind,
                artifacts-TaskOut, pass-PassJ,
                review_verdict-RVerdict, review_pass-RAcceptedJ,
                review_failed-RFailed, accepted-AcceptedJ,
                cases_right-CR, cases_total-CT,
                examples-Ex, edge_cases-Ed, random_cases-Ra,
                proof_pass-PP, execution_pass-EP,
                workspace_pass-WP, test_pass-TP,
                acceptance_pass-AccPass, cache_status-CacheStatus,
                source-Source, repairs_used-RepUsed,
                calls-Calls, prompt_tokens-Prompt,
                completion_tokens-Completion,
                model_seconds-ModelSec, total_seconds-TotalSec]).

cb_task_summaries(Tasks, Rows, Summaries) :-
    cb_task_summaries(Tasks, 1, Rows, Summaries).

cb_task_summaries([], _, _, []).
cb_task_summaries([Task|Tasks], I, Rows, [Summary|Summaries]) :-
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
        Summary = json([index-I, name-Name, kind-prompt,
                        runs-0, passed_runs-0, pass_at_1- @(false),
                        calls-0, prompt_tokens-0, completion_tokens-0,
                        model_seconds-0, total_seconds-0, avg_seconds-0])
    ),
    I1 is I + 1,
    cb_task_summaries(Tasks, I1, Rows, Summaries).

cb_summarize_rows(Rows, Name, Kind, I, Summary) :-
    length(Rows, Runs),
    findall(1, ( member(R, Rows),
                 wp_json_get(R, accepted, @(false), @(true)) ), PL),
    length(PL, PassedRuns),
    Rows = [First|_],
    wp_json_get(First, accepted, @(false), PassAt1),
    wp_json_get(First, review_verdict, skipped, ReviewVerdict),
    cb_sum_rows_field(Rows, calls, 0, Calls),
    cb_sum_rows_field(Rows, prompt_tokens, 0, Prompt),
    cb_sum_rows_field(Rows, completion_tokens, 0, Completion),
    cb_sum_rows_field(Rows, model_seconds, 0, ModelSec),
    cb_sum_rows_field(Rows, total_seconds, 0, TotalSec),
    ( Runs > 0 -> Avg is round((TotalSec / Runs) * 1000) / 1000 ; Avg = 0 ),
    Summary = json([index-I, name-Name, kind-Kind, runs-Runs,
                    passed_runs-PassedRuns, pass_at_1-PassAt1,
                    review_verdict-ReviewVerdict,
                    calls-Calls, prompt_tokens-Prompt,
                    completion_tokens-Completion,
                    model_seconds-ModelSec, total_seconds-TotalSec,
                    avg_seconds-Avg]).

cb_sum_rows_field(Rows, Key, Default, Total) :-
    findall(V,
            ( member(R, Rows),
              wp_json_get(R, Key, Default, V),
              number(V)
            ),
            Vs),
    cb_sum_list(Vs, 0, Total).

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
    Totals = json([total_tasks-Total, passed-Passed, failed-Failed,
                   calls-Calls, prompt_tokens-Prompt,
                   completion_tokens-Completion,
                   model_seconds-ModelSec, total_seconds-TotalSec,
                   cases_right-CR, cases_total-CT,
                   examples-Ex, edge_cases-Ed, random_cases-Ra,
                   repairs_used-RepUsed]).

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
    wp_json_get(S, runs, 0, Runs),
    wp_json_get(S, passed_runs, 0, Passed),
    wp_json_get(S, pass_at_1, @(false), PassAt1),
    wp_json_get(S, calls, 0, Calls),
    wp_json_get(S, prompt_tokens, 0, Prompt),
    wp_json_get(S, completion_tokens, 0, Completion),
    wp_json_get(S, model_seconds, 0, ModelSec),
    wp_json_get(S, total_seconds, 0, TotalSec),
    (   member(B, BaseTasks),
        wp_json_get(B, name, '', Name),
        wp_json_get(B, kind, '', Kind)
    ->  Found = @(true),
        wp_json_get(B, runs, 0, BRuns),
        wp_json_get(B, passed_runs, 0, BPassed),
        wp_json_get(B, pass_at_1, @(false), BPassAt1),
        wp_json_get(B, calls, 0, BCalls),
        wp_json_get(B, prompt_tokens, 0, BPrompt),
        wp_json_get(B, completion_tokens, 0, BCompletion),
        wp_json_get(B, model_seconds, 0, BModelSec),
        wp_json_get(B, total_seconds, 0, BTotalSec),
        DPassed is Passed - BPassed,
        DCalls is Calls - BCalls,
        DPrompt is Prompt - BPrompt,
        DCompletion is Completion - BCompletion,
        DModel is round((ModelSec - BModelSec) * 1000) / 1000,
        DTotal is round((TotalSec - BTotalSec) * 1000) / 1000
    ;   Found = @(false),
        BRuns = 0, BPassed = 0, BPassAt1 = @(false),
        BCalls = 0, BPrompt = 0, BCompletion = 0,
        BModelSec = 0, BTotalSec = 0,
        DPassed = 0, DCalls = 0, DPrompt = 0, DCompletion = 0,
        DModel = 0, DTotal = 0
    ),
    Delta = json([name-Name, kind-Kind, found-Found,
                  runs_after-Runs, runs_before-BRuns,
                  passed_runs_after-Passed, passed_runs_before-BPassed,
                  passed_runs_delta-DPassed,
                  pass_at_1_after-PassAt1, pass_at_1_before-BPassAt1,
                  calls_delta-DCalls, prompt_tokens_delta-DPrompt,
                  completion_tokens_delta-DCompletion,
                  model_seconds_delta-DModel,
                  total_seconds_delta-DTotal]).

cb_baseline_totals(Totals, BaseTotals, Delta) :-
    findall(Key-DeltaVal,
            ( member(Key, [passed, failed, calls, prompt_tokens,
                           completion_tokens, model_seconds, total_seconds,
                           cases_right, cases_total, examples, edge_cases,
                           random_cases, repairs_used]),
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
    format(atom(Header),
           '# Bugyguard campaign: ~w~n~npass: ~w  tasks: ~w (passed ~w, failed ~w)~ncalls: ~w  prompt_tokens: ~w  completion_tokens: ~w  model_seconds: ~ws  total_seconds: ~ws~n~n',
           [Name, PassS, Total, Passed, Failed, Calls, Prompt, Completion,
            ModelSec, TotalSec]),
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
    (   BaselineJson == @(null)
    ->  BaseText = ''
    ;   wp_json_get(BaselineJson, matched, 0, Matched),
        format(atom(BaseText), '~nBaseline matched ~w task(s).~n', [Matched])
    ),
    append([Header, TableHdr], Lines, Part1),
    append(Part1, [BaseText], Parts),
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
                         baseline- @(null), tokens-Zero,
                         wall_seconds-TotalSec, total_seconds-TotalSec,
                         artifacts-json([campaign-'campaign.json'])]),
    wp_write_json_file(Out, 'campaign.json', CampaignJson),
    Report = wp_report(false, CampaignJson, Zero, campaign, TotalSec, Out).

cb_history_append(Options, Report, Out) :-
    wp_history_file(Options, File),
    (   memberchk(File, [off, no, false])
    ->  true
    ;   Report = wp_report(Pass, Q, _, _, TotalSec, Out),
        get_time(Now),
        wp_tool_version(Version),
        wp_json_get(Q, name, '', Name),
        wp_json_get(Q, repeat, 0, Repeat),
        wp_json_get(Q, total_tasks, 0, Total),
        wp_json_get(Q, passed, 0, Passed),
        wp_json_get(Q, failed, 0, Failed),
        wp_bool_json(Pass, PJ),
        json_codes(json([ts-Now, tool-bugyguard, kind-campaign,
                         version-Version, pass-PJ, name-Name,
                         repeat-Repeat, total_tasks-Total,
                         passed-Passed, failed-Failed,
                         seconds-TotalSec, artifacts-Out]), Codes),
        append(Codes, [10], Cs),
        wp_ensure_parent_dir(File),
        catch(append_file_from_codes(File, Cs), _, true)
    ).

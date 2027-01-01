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
%% including review_failed_delta; it is read before the first question, and a
%% task that was another one there says so (same_task). resume(File) or spec
%% "resume" reuses accepted rows from a previous campaign of the same model
%% with the same settings, with matching task_hash/index/repeat, and reruns
%% missing, failed or changed tasks. When the resumed campaign has
%% a sibling manifest.json it is verified (without the reports that can have
%% been written beside it since) before any row
%% reuse: valid manifests allow reuse, missing manifests keep the reuse,
%% and failed manifests force every row to rerun. min_pass_rate (0..1, default
%% 1) lets a complete campaign pass when passed/total meets the rate; a
%% fail-fast stopped campaign always fails.
%%
%% Each row is written to rows.jsonl as its task ends, so the rows of a
%% campaign that was ended before its last task can be resumed from that file.
%% A row also records what a comparison needs: model (what answered, with its
%% settings: cb_model/1), attempts (the campaigns in
%% which the model answered this row's task, this one among them),
%% repairs_used and test_repairs (the tries after a failed test, used and
%% allowed), no_reply (the task ended because a question got no answer),
%% requests (sent to the host) and replayed (replies taken from the reply
%% cache). pass@1 is true only for the first attempt with no repair used.
%%
%% Both arms of a pair get one test command, one path for their program and one
%% set of the model's settings.

:- use_module('coding/workflow/prompt_workflow.pl').
:- use_module('coding/workflow/repo_task.pl').
:- use_module('coding/workflow/review.pl').
:- use_module('coding/workflow/manifest.pl').
:- use_module('coding/workflow/reply_code.pl').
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
    ->  Ran = failed(Err)
    ;   catch(( cb_run(Plan, Out, T0, ReportIn) -> Ran = done
              ; Ran = failed('the campaign stopped part way: a step of it failed, or a file of it could not be written') ),
              E, ( cb_error_text(E, Err2), Ran = failed(Err2) ))
    ),
    (   Ran == done
    ->  workflow_manifest_attach(Spec, Options, Out, ReportIn, Report)
    ;   Ran = failed(Why), cb_fail_report(Out, T0, Why, Report)
    ),
    cb_history_append(Options, Report, Out).

cb_out_dir(Options, Out) :-
    wp_opt(Options, out, '', Out0),
    (   Out0 == ''
    ->  wp_runs_dir(campaign, Out)
    ;   Out = Out0
    ).

%% A campaign and a suite write over what stands in their directory under the names of their
%% files, and a task's directory below runs/ is emptied. So each of these must be this
%% tool's: a JSON file says whose it is, and a text begins as the tool's own do, also where
%% a full disk cut it.
cb_out_is_free(Out) :-
    cb_out_is_free(Out, ['campaign.json', 'campaign.md', 'rows.jsonl', runs, 'manifest.json']).

cb_out_is_free(Out, Names) :-
    (   member(N, Names), wp_file(Out, N, F), access_file(F, exist), \+ cb_own_file(N, Out, F)
    ->  format(atom(Why), 'out holds ~w, which this tool did not write: name another directory', [N]),
        throw(cb_error(Why))
    ;   true
    ).

cb_own_file(runs, Out, _) :- !,
    (   member(N, ['rows.jsonl', 'campaign.json']), wp_file(Out, N, F), cb_own_file(N, Out, F)
    ;   wp_file(Out, 'runs/run-1/task-1', First), rt_own_closure(First)        % before 3.1.0 a campaign wrote its rows at its end
    ), !.
cb_own_file('suite.json', Out, F) :-
    (   wp_read_json_file(F, J), \+ wp_json_get(J, bank_version, none, none)
    ;   wp_file(Out, 'summary.json', S), rt_own_json(S)
    ;   exists_file(F), read_file_to_codes(F, Cs), atom_codes(Cut, Cs), \+ catch(json_parse(Cut, _), _, fail),
        sub_atom(Cut, 0, _, _, '{"name":'), sub_atom(Cut, _, _, _, '"bank_version":')
    ), !.
cb_own_file('manifest.json', _, F) :- wp_own_manifest(F), !.       % one that was cut too
cb_own_file(_, _, F) :- rt_own_json(F), !.
cb_own_file(_, _, F) :-
    exists_file(F), read_file_to_codes(F, Codes),
    member(Head, ["{\"tool\":\"bugyguard\",", "# Bugyguard ", "{\"index\":", "{\"resumed_from\":",
                  "import atexit, os, sys\n_bg_end",
                  "import os, sys\nsys.path.insert(0, os.getcwd())\nfrom solution import "]),
    ( Codes == [] ; append(Head, _, Codes) ), !.

cb_error_text(cb_error(Msg), Msg) :- !.
cb_error_text(rt_error(Msg), Msg) :- !.
cb_error_text(wp_bad_paths(Msg), Msg) :- !.
cb_error_text(E, Msg) :- format(atom(Msg), '~q', [E]).

cb_atom(X, A) :-
    ( atom(X) -> A = X
    ; string(X) -> atom_string(A, X)
    ; A = ''
    ), !.

cb_build(Spec0, Options, Out, Plan) :-
    cb_out_is_free(Out),
    ( Spec0 = json(_) -> true
    ; throw(cb_error('campaign spec must be a JSON object')) ),
    %% null is `not given', in the campaign and in each of its tasks
    wp_bundle_given(Spec0, Spec),
    (   cb_bad_text([name, baseline, resume], Spec, WhyField)
    ->  atom_concat('campaign: ', WhyField, BadField), throw(cb_error(BadField))
    ;   true
    ),
    wp_json_get(Spec, name, campaign, Name0), cb_atom(Name0, Name),
    wp_json_get(Spec, tasks, [], TasksRaw0),
    (   is_list(TasksRaw0), TasksRaw0 \== [],
        forall(member(T, TasksRaw0), T = json(_))
    ->  findall(T, ( member(T0, TasksRaw0), wp_bundle_given(T0, T) ), TasksRaw)
    ;   throw(cb_error('campaign requires a non-empty "tasks" list'))
    ),
    (   member(BadTask, TasksRaw), wp_bundle_bad_targets(BadTask, Bad)
    ->  format(atom(BadMsg), 'campaign task: "targets" must be a list of cocolog, python, c and cicilang, and not ~w', [Bad]),
        throw(cb_error(BadMsg))
    ;   true
    ),
    (   member(BadTask1, TasksRaw),
        ( wp_bundle_bad_setting(BadTask1, Why) -> true ; cb_bad_task_field(BadTask1, Why) )
    ->  atom_concat('campaign task: ', Why, BadMsg1), throw(cb_error(BadMsg1))
    ;   true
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
    wp_json_get(Spec, repeat, 1, RepSpec),
    wp_opt(Options, repeat, none, RepOpt),
    ( RepOpt == none -> Repeat = RepSpec ; Repeat = RepOpt ),
    ( integer(Repeat), Repeat >= 1 -> true
    ; throw(cb_error('campaign repeat must be an integer, at least 1')) ),
    cb_spec_bool(Spec, review, true, RevSpec),
    wp_opt(Options, review, none, RevOpt),
    ( RevOpt == none -> Review = RevSpec ; rt_bool(RevOpt, Review) ),
    cb_spec_bool(Spec, manifest, false, _),        % workflow_manifest_attach/5 reads it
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
    wp_opt(Options, resume_ignore, [], ResumeIgnore),
    wp_json_get(Spec, bank_version, unknown, BankVersion),
    Plan = cb_plan(Name, Repeat, TaskEntries, Review, CacheMode,
                   BaselineFile, ResumeFile, Only, Skip, FailFast,
                   MinPassRate, ResumeIgnore, BankVersion).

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

%% null is not given, and a value that is no switch is refused by the name of its field.
cb_spec_bool(Spec, Key, Default, B) :-
    catch(wp_switch(Spec, Key, Default, B), wp_bad_switch(Why),
          ( atom_concat('campaign: ', Why, Msg), throw(cb_error(Msg)) )).

%% A text that is none, in a campaign or in a task of one. Read as a field that is not
%% given it would be a hidden test that nobody ran, or a campaign that asks again for all
%% that it was to take from another one.
cb_bad_text(Keys, json(Ps), Error) :-
    member(K, Keys), memberchk(K-V, Ps), \+ ( atom(V) ; string(V) ), !,
    format(atom(Error), '"~w" must be a text, and not ~w', [K, V]).

%% A repository task reads its own fields, and its row says which of them is wrong.
cb_bad_task_field(Task, Error) :-
    (   cb_bad_text([kind], Task, Error) -> true
    ;   catch(cb_task_kind(Task, 'repo-task'), cb_error(_), fail) -> fail
    ;   cb_bad_text([name, prompt, test_cmd, test_file, language, path, system,
                     m_prompt, m_path, m_system], Task, Error) -> true
    ;   rt_present(Task, test_timeout, V), \+ ( integer(V), V > 0 ),
        format(atom(Error), '"test_timeout" must be a whole number above 0, and not ~w', [V])
    ).

cb_run(Plan, Out, T0, Report) :-
    Plan = cb_plan(Name, Repeat, TaskEntries, Review, CacheMode,
                   BaselineFile, ResumeFile, Only, Skip, FailFast,
                   MinPassRate, ResumeIgnore, BankVersion),
    %% what the run needs of earlier campaigns is read before a question is asked
    cb_load_baseline(BaselineFile, BaseJ),
    cb_load_resume(ResumeFile, PrevRows, _NPrev),
    cb_resume_manifest(ResumeFile, ResumeIgnore, PrevRows, SealedPrevRows,
                       ManStatus, ManFile, ManError, ManCount),
    cb_model(Model),
    cb_same_model(SealedPrevRows, Model, ActivePrevRows, OtherModel),
    cb_open_rows(Out, ResumeFile, BaselineFile, BaselineNow),
    nb_setval('$cb_rests', 0),
    cb_reply_cache(CacheMode,
        cb_run_all(Repeat, TaskEntries, Review, CacheMode, Out, ResumeFile,
                   ActivePrevRows, FailFast, Rows, StoppedEarly)),
    length(Rows, TotalTasks),
    cb_count_resumed(Rows, ReusedRows),
    RerunRows is TotalTasks - ReusedRows,
    cb_resume_summary(ResumeFile, PrevRows, TotalTasks, ReusedRows,
                      RerunRows, OtherModel, ManStatus, ManFile, ManError,
                      ManCount, ResumeJson),
    cb_task_summaries(TaskEntries, Rows, Summaries),
    cb_pairs(Summaries, Pairs),
    cb_totals(Rows, Totals),
    cb_baseline(BaselineNow, BaseJ, Summaries, Rows, Totals, BaselineJson),
    length(TaskEntries, TaskCount),
    ExpectedTasks is TaskCount * Repeat,
    wp_json_get(Totals, passed, 0, Passed),
    wp_json_get(Totals, failed, 0, Failed),
    wp_json_get(Totals, calls, 0, Calls),
    wp_json_get(Totals, prompt_tokens, 0, PromptTokens),
    wp_json_get(Totals, completion_tokens, 0, CompletionTokens),
    wp_json_get(Totals, model_seconds, 0, ModelSec),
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
                        seconds-ModelSec]),
    (   member(RefusedRow, Rows), wp_json_get(RefusedRow, effort_refused, @(false), @(true))
    ->  EffortRefused = @(true) ; EffortRefused = @(false) ),
    CampaignJson = json([tool-bugyguard, kind-campaign, name-Name,
                         model-Model, effort_refused-EffortRefused,
                         bank_version-BankVersion,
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
    cb_keep_report(Out, _),
    wp_write_json_file(Out, 'campaign.json', CampaignJson),
    cb_write_rows_jsonl(Out, Rows),
    cb_write_markdown(Out, CampaignJson, Summaries, Totals, BaselineJson),
    Report = wp_report(AllPass, CampaignJson, TotalTokens, campaign,
                       WallSec, Out).

%% library(reasoning/live) keeps each reply by default, and answers the same
%% request from its file with no call and no tokens: a second repeat would be
%% the first one's reply again. So the reply cache is off for the run, unless
%% the spec says "cache": true.
cb_reply_cache(auto, Goal) :- !, call(Goal).
cb_reply_cache(_, Goal) :-
    (   getenv('REASON_API_CACHE', Old)
    ->  Back = setenv('REASON_API_CACHE', Old)
    ;   Back = unsetenv('REASON_API_CACHE')
    ),
    setup_call_cleanup(setenv('REASON_API_CACHE', off), once(Goal), Back).

%% The directory at the start of a run. What an earlier campaign left there is not this
%% one's: its review, its manifest (read by now) and the report of its suite go, where
%% they are this tool's own, and its campaign.json gets another name, as its rows were
%% paid for. The closure of a repository task or an apply goes too: a review would judge
%% the directory as that run. Where the campaign is resumed from this very directory, campaign.json and
%% the rows stand until the last task has ended, so a run ended again loses none of them;
%% then campaign.json gets another name there too.
%% Base is the baseline's file, or its new name where it was that campaign.json.
%% A repository task that was killed there has the only copy of what it replaced. That is
%% kept before task.json goes, the one file that says that the task did not end.
cb_open_rows(Out, ResumeFile, Base0, Base) :-
    wp_file(Out, 'rows.jsonl', RowsFile),
    wp_file(Out, 'campaign.json', CampaignFile),
    (   ResumeFile \== '', file_directory_name(ResumeFile, Dir), same_file(Dir, Out)
    ->  ( same_file(ResumeFile, RowsFile) -> true ; cb_keep_rows(Out, RowsFile) ),
        cb_can_write(append_file_from_codes(RowsFile, [])), Base = Base0
    ;   cb_keep_rows(Out, RowsFile), cb_can_write(write_file_from_codes(RowsFile, [])),
        ( Base0 \== '', same_file(Base0, CampaignFile) -> Base = Kept ; Base = Base0 ),
        cb_keep_report(Out, Kept)
    ),
    wp_keep_backups(Out), wp_forget_task_closure(Out), wp_forget_reviews(Out),
    forall(( member(N-Kinds-Fs, ['report.json'-['suite-report']-['report.md'], 'summary.json'-[suite]-[]]),
             wp_file(Out, N, F), exists_file(F), wp_read_json_file(F, J),
             wp_json_get(J, tool, '', bugyguard), wp_json_get(J, kind, '', K), memberchk(K, Kinds) ),
           cb_remove_files(Out, [N|Fs])).

%% The rows of a campaign that was ended stand in rows.jsonl alone: it has others than
%% the campaign.json beside it.
cb_keep_rows(Out, RowsFile) :-
    (   exists_file(RowsFile), cb_load_resume(RowsFile, _, N), N > 0,
        cb_report_rows(Out, Rows), \+ length(Rows, N)
    ->  wp_store_free_name(RowsFile, Kept), rename_file(RowsFile, Kept),
        format(user_error, "campaign: a campaign that was ended ran in this directory; its rows are now in ~w~n", [Kept])
    ;   true
    ).

cb_keep_report(Out, Kept) :-
    (   cb_has_rows(Out)
    ->  wp_file(Out, 'campaign.json', File), wp_store_free_name(File, Kept),
        rename_file(File, Kept),
        format(user_error, "campaign: an earlier campaign ran in this directory; its report is now ~w~n", [Kept]),
        cb_remove_files(Out, ['campaign.md'])
    ;   Kept = ''
    ).

cb_remove_files(Dir, Names) :-
    forall(( member(N, Names), wp_file(Dir, N, F), exists_file(F) ), delete_file(F)).

cb_can_write(Goal) :-
    (   catch(Goal, _, fail) -> true
    ;   throw(cb_error('the campaign directory cannot be written'))
    ).

%% the rows of the campaign.json there, [] where there is none
cb_report_rows(Dir, Rows) :-
    wp_file(Dir, 'campaign.json', File),
    (   exists_file(File), wp_read_json_file(File, J), wp_json_get(J, rows, [], Rows0), is_list(Rows0)
    ->  Rows = Rows0
    ;   Rows = []
    ).

cb_has_rows(Dir) :- cb_report_rows(Dir, [_|_]).

cb_pass_rate(Passed, Total, Rate) :-
    (   Total > 0
    ->  Rate is round((Passed / Total) * 10000) / 10000
    ;   Rate = 0
    ).

%% The campaigns in which the model answered this row's task, this one among
%% them: a row that was refused is run again in a resumed campaign, and its
%% success is then no pass@1. An earlier row with no answer is no attempt.
cb_attempts(PrevRows, I, R, Arm, Name, Hash, N) :-
    findall(K,
            ( member(P, PrevRows),
              wp_json_get(P, index, 0, I), wp_json_get(P, repeat, 0, R),
              wp_json_get(P, arm, e, Arm), wp_json_get(P, name, '', Name),
              wp_json_get(P, task_hash, '', Hash),
              wp_json_get(P, attempts, 1, K0),
              ( wp_json_get(P, no_reply, @(false), @(true))
              -> K is K0 - 1 ; K = K0 )
            ),
            Ks),
    max_list([0|Ks], Most),
    N is Most + 1.

%% What this campaign itself spent: a reused row was paid for by the one
%% before it, whose own record has it.
cb_fresh_usage(Q, json([calls-Calls, prompt_tokens-Prompt,
                        completion_tokens-Completion, seconds-Sec])) :-
    wp_json_get(Q, rows, [], Rows0),
    findall(R, ( member(R, Rows0),
                 wp_json_get(R, resumed_from, none, none) ), Rows),
    cb_sum_rows_field(Rows, calls, 0, Calls),
    cb_sum_rows_field(Rows, prompt_tokens, 0, Prompt),
    cb_sum_rows_field(Rows, completion_tokens, 0, Completion),
    cb_sum_rows_field(Rows, model_seconds, 0, Sec).

%% A row that another model gave, or this one with other settings, is no result of this
%% campaign, and no attempt of its model. A row that does not say is none too.
cb_same_model(Rows, Model, Same, Others) :-
    findall(R, ( member(R, Rows), wp_json_get(R, model, none, Model) ), Same),
    length(Rows, N0), length(Same, N1),
    Others is N0 - N1,
    (   Others =:= 0 -> true
    ;   format(user_error, "campaign: ~d row(s) of the resumed campaign are of another model or of other settings; they are not reused~n", [Others])
    ).

cb_append_row(Out, Row) :-
    wp_file(Out, 'rows.jsonl', File),
    json_codes(Row, Codes),
    append(Codes, [10], Cs),
    append_file_from_codes(File, Cs).

%% A resume file is a campaign.json, or the rows.jsonl of a campaign that
%% was ended before it wrote one (a last line cut in two is no row); or one of
%% them under the name that it got as another campaign began (.bak).
cb_load_resume('', [], 0) :- !.
cb_load_resume(File, _, _) :-
    \+ exists_file(File), !,
    cb_rows_beside(File, Hint),
    atom_concat('campaign resume file does not exist', Hint, Why),
    throw(cb_error(Why)).
cb_load_resume(File, Rows, N) :-
    file_base_name(File, Base), sub_atom(Base, _, _, _, '.jsonl'), !,
    read_file_to_codes(File, Codes), atom_codes(A, Codes),
    atomic_list_concat(Lines, '\n', A),
    findall(Row,
            ( member(Line, Lines), Line \== '',
              catch(json_parse(Line, Row), _, fail), Row = json(_)
            ),
            Rows),
    length(Rows, N).
cb_load_resume(File, Rows, N) :-
    (   catch(( read_file_to_codes(File, Codes), atom_codes(A, Codes),
                json_parse(A, BaseJ), BaseJ = json(_) ), _, fail)
    ->  true
    ;   throw(cb_error('campaign resume file is not readable JSON'))
    ),
    wp_json_get(BaseJ, rows, [], Rows0),
    (   Rows0 = [_|_] -> Rows = Rows0
    ;   cb_rows_beside(File, Hint), Hint \== ''
    ->  atom_concat('campaign resume file has no rows', Hint, NoRows),
        throw(cb_error(NoRows))
    ;   Rows = []
    ),
    length(Rows, N).

%% A campaign that was ended, or that failed, has its rows in rows.jsonl alone.
cb_rows_beside(File, Hint) :-
    (   catch(file_directory_name(File, Dir), _, fail),
        wp_file(Dir, 'rows.jsonl', RowsFile), RowsFile \== File,
        exists_file(RowsFile), size_file(RowsFile, Size), Size > 0
    ->  format(atom(Hint), '; the rows of an ended campaign are in ~w', [RowsFile])
    ;   Hint = ''
    ).

cb_count_resumed(Rows, N) :-
    findall(1,
            ( member(R, Rows),
              wp_json_get(R, resumed_from, none, V),
              V \== none
            ),
            L),
    length(L, N).

%% The evidence of a row is in campaign.json and under runs/. A review of the campaign and
%% a report on it can have been written beside them since (wrv_camp_later_files/1), and
%% Ignore names the files that the caller has written there again.
cb_resume_manifest('', _, [], [], missing, '', '', 0) :- !.
cb_resume_manifest(File, Ignore, PrevRows, ActiveRows, Status, ManFile, Error,
                   Count) :-
    (   catch(file_directory_name(File, Dir0), _, fail)
    ->  cb_atom(Dir0, Dir)
    ;   Dir = '.'
    ),
    wp_file(Dir, 'manifest.json', ManFile),
    once(wrv_camp_later_files(Later)), append(Later, Ignore, LeftOut),
    (   exists_file(ManFile)
    ->  (   catch(( workflow_manifest_verify(Dir, ManFile, LeftOut, MR),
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

cb_resume_summary('', [], _Total, _Reused, _Rerun, _Others,
                  _MS, _MF, _ME, _MC, @(null)) :- !.
cb_resume_summary(File, PrevRows, Total, Reused, Rerun, OtherModel,
                  ManStatus, ManFile, ManError, ManCount,
                  json([file-File, previous_rows-NPrev,
                        reused-Reused, rerun-Rerun, total_rows-Total,
                        other_model-OtherModel,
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
    Hash \== '', RH == Hash,
    ( Review == true ->
        wp_json_get(PRow, review_verdict, skipped, RV),
        cb_atom(RV, RVA), RVA \== skipped, RVA \== rejected
    ; true ),
    wp_json_get(PRow, accepted, @(false), AccJ), AccJ == @(true),
    wp_json_get(PRow, pass, @(false), PassJ), PassJ == @(true),
    wp_json_get(PRow, artifacts, '', Art0), cb_atom(Art0, Art),
    Art \== '', exists_directory(Art),
    cb_row_of_artifacts(Art, PRow),
    wp_json_replace(PRow, resumed_from, ResumeFile, Row),
    !.

%% A directory runs/run-R/task-I can be written over by a later run. Beside it stands the
%% row that it belongs to, runs/run-R/task-I.json ({} while a run writes there): a row
%% with another one's artifacts is not reused. A campaign made before had no such file.
cb_note_row(Art, Row) :-
    atom_concat(Art, '.json', File),
    json_codes(Row, Codes), write_file_from_codes(File, Codes).

cb_row_of_artifacts(Art, Row) :-
    atom_concat(Art, '.json', File),
    (   exists_file(File)
    ->  wp_read_json_file(File, json(Ps)), Row = json(Qs),
        findall(K-V, ( member(K-V, Qs), K \== resumed_from ), Rs), Rs == Ps
    ;   true
    ).

cb_task_hash(Task0, Hash) :-
    cb_hidden_test(Task0, Task),
    catch(( json_codes(Task, Codes), wp_codes_sha256(Codes, Hash) ), _, fail),
    !.
cb_task_hash(_Task, '').

%% The file of the hidden test, where the task names it (test_file), stands in the hash
%% by what it holds now and not by its path: a suite that was exported to another
%% directory keeps its rows, a changed test runs again, and so does a changed command.
cb_hidden_test(Task0, Task) :-
    wp_json_get(Task0, test_file, '', File0), cb_atom(File0, File), File \== '',
    wp_file_sha256(File, Sha), !,
    wp_json_get(Task0, test_cmd, '', Cmd0), cb_atom(Cmd0, Cmd),
    codegen_shell_quote(File, Quoted),
    atomic_list_concat(Parts, Quoted, Cmd), atomic_list_concat(Parts, Sha, Cmd1),
    wp_json_replace(Task0, test_cmd, Cmd1, Task1),
    wp_json_replace(Task1, test_file, Sha, Task).
cb_hidden_test(Task, Task).

cb_task_identity(Task, I, Arm, Kind, Name) :-
    cb_task_kind(Task, Kind),
    (   Kind == m
    ->  Arm = m,
        wp_json_get(Task, name, '', N0), cb_atom(N0, N1),
        ( N1 \== '' -> Name = N1
        ; format(atom(Name), 'm-task-~d', [I]) )
    ;   Kind == 'repo-task'
    ->  Arm = e,
        rt_spec_atom(Task, id, '', Id),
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
    ;   cb_wait_rest,
        format(atom(Sub), 'runs/run-~d/task-~d', [R, I]),
        wp_file(Out, Sub, TaskOut),
        cb_empty_dir(TaskOut), cb_note_row(TaskOut, json([])),
        cb_attempts(PrevRows, I, R, Arm, Name, Hash, Attempts),
        wp_stats(S0), get_time(T0),
        catch(( once(cb_run_task(Task, I, R, TaskOut, Review, CacheMode,
                                 Hash, Row0))
              -> true
              ; cb_run_task_failed(Task, I, R, TaskOut, Hash,
                                   'task run failed', S0-T0, Row0)
              ),
              E,
              ( cb_error_text(E, Msg),
                cb_run_task_failed(Task, I, R, TaskOut, Hash, Msg, S0-T0,
                                   Row0) )),
        cb_row_asked(Row0, Task, S0, Attempts, Row),
        cb_note_row(TaskOut, Row)
    ),
    cb_append_row(Out, Row),
    (   FailFast == true,
        wp_json_get(Row, accepted, @(false), AccJ),
        AccJ == @(false)
    ->  Rows = [], Stopped = true
    ;   cb_run_tasks(Entries, R, Review, CacheMode, Out,
                     ResumeFile, PrevRows, FailFast, Rows, Stopped)
    ).

%% After a failed call the live library refuses every request for 300 seconds:
%% a task started then would be recorded as a wrong program with no question
%% asked. So the rest is waited out (a second more than it says, as it rounds).
%% Three rests with no answer between them say that the model is not there:
%% no other is waited for, and the rows say no_reply. A stub answers in a rest too.
cb_wait_rest :-
    nb_getval('$cb_rests', N),
    (   N < 3, \+ reason_live_stub(_, _, _),
        catch(reason_live_resting(Left), _, fail)
    ->  N1 is N + 1,
        nb_setval('$cb_rests', N1),
        format(user_error, "campaign: the model rests; waiting ~w s~n", [Left]),
        Sec is Left + 1,
        sleep(Sec)
    ;   true
    ).

%% What the row's run asked, and what it got. no_reply: no program was made,
%% and the host gave no reply to a question -- so the row says nothing of the
%% model's programs, and the suite's report leaves it out of the rates. (A
%% reply with no text, its tokens all used, is a reply, and a failed row.)
%% Where no model is set, arm E asks no question at all: its row, which wanted
%% facts of the model, got no answer as arm M's got none. A repository task wanted them
%% where one of its tasks did.
cb_row_asked(Row0, Task, S0, Attempts, Row) :-
    wp_stats(S1),
    wp_delta(S0, S1, requests, Requests),
    wp_delta(S0, S1, cache_hits, Replayed),
    wp_delta(S0, S1, unanswered, Unanswered),
    wp_json_get(Row0, calls, 0, Calls),
    ( Calls > 0 -> nb_setval('$cb_rests', 0) ; true ),
    cb_model(Model), Model = json(Settings),
    (   ( Unanswered > 0
        ; memberchk(api-none, Settings), cb_wanted_facts(Row0) ),
        wp_json_get(Row0, pass, @(false), @(false)),
        wp_json_get(Row0, proof_pass, @(false), @(false)),
        wp_json_get(Row0, have_reply, @(false), @(false))
    ->  NoReply = @(true)
    ;   NoReply = @(false)
    ),
    wp_json_get(Row0, arm, e, Arm),
    wp_json_get(Task, test_repairs, 0, TR0),
    ( Arm == e, integer(TR0), TR0 > 0 -> TestRepairs = TR0 ; TestRepairs = 0 ),
    ( cb_effort_refused -> Refused = [effort_refused- @(true)] ; Refused = [] ),
    Row0 = json(Pairs),
    append(Pairs, [attempts-Attempts, test_repairs-TestRepairs,
                   no_reply-NoReply, requests-Requests,
                   replayed-Replayed, model-Model|Refused], Pairs1),
    Row = json(Pairs1).

cb_wanted_facts(Row) :- wp_json_get(Row, source, '', model), !.
cb_wanted_facts(Row) :-
    wp_json_get(Row, kind, '', 'repo-task'), wp_json_get(Row, artifacts, '', Dir),
    wp_file(Dir, 'report.json', File), wp_read_json_file(File, Bundle),
    wp_json_get(Bundle, tasks, [], Tasks), member(T, Tasks),
    wp_json_get(T, source, '', model), !.

%% A task that fails before writing a report still yields a failed campaign
%% row (and a minimal report) instead of aborting the whole campaign. What
%% its questions cost up to then is in the row.
cb_run_task_failed(Task, I, R, TaskOut, Hash, Msg, S0-T0, Row) :-
    cb_task_identity(Task, I, Arm, Kind, Name),
    format(atom(MsgAtom), '~w', [Msg]),
    wp_ensure_dir(TaskOut),
    wp_write_json_file(TaskOut, 'report.json',
        json([tool-bugyguard, kind-'task-failed', pass- @(false),
              error-MsgAtom, quality-json([pass- @(false),
                  planned- @(false), proof_pass- @(false),
                  execution_pass- @(false), workspace_pass- @(false),
                  test_pass- @(false), conflicts-[], applied-[],
                  rollback_on_failure- @(false), rolled_back- @(false),
                  evidence-json([counts-json([])])])])),
    wp_stats(S1), get_time(T1),
    wp_usage(S0, S1, T0, T1, Usage, _),
    TotalSec is round((T1 - T0) * 1000) / 1000,
    %% no review ran: arm M has none, and E's had nothing to read
    (   Arm == m -> Verdict = not_applicable, RevPass = @(true), Source = model_only
    ;   Verdict = error, RevPass = @(false), Source = none
    ),
    cb_row_json(Row, I, R, Arm, Name, Kind, TaskOut, false, RevPass,
                Verdict, 0, 0, 0, [], Hash, false,
                Usage, TotalSec, 0, 0, 0, 0, 0,
                @(false), @(false), @(false), @(false), @(false),
                unknown, Source, 0).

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
    ;   K \== ''
    ->  format(atom(Why), 'campaign task kind ~w is none of prompt, repo-task, m and pair', [K]),
        throw(cb_error(Why))
    ;   ( rt_present(Task, repo, _) ; rt_present(Task, repository, _) )
    ->  Kind = 'repo-task'
    ;   Kind = prompt
    ),
    !.

cb_names_input(Spec, Options, Key, Names) :-
    wp_opt(Options, Key, none, V),
    ( V == none -> wp_json_get(Spec, Key, [], V0) ; V0 = V ),
    (   cb_names_list(V0, Names) -> true
    ;   format(atom(Why), 'campaign: "~w" must be a list of names, or a text with commas between them', [Key]),
        throw(cb_error(Why))
    ).

cb_names_list(L, Out) :-
    (   is_list(L)
    ->  forall(member(X, L), ( atom(X) ; string(X) )),
        findall(A,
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

%% A name of the filter that no task has is refused: the campaign would pass with fewer
%% tasks, or with others, than the caller believes.
cb_filter_task_entries(Entries, Only, Skip, Kept) :-
    findall(Name-entry(I, Task),
            ( member(I-Task, Entries),
              once(cb_task_identity(Task, I, _Arm, _Kind, Name)) ),
            Named),
    findall(I-Task,
            ( member(Name-entry(I, Task), Named),
              ( Only == [] -> true ; memberchk(Name, Only) ),
              \+ memberchk(Name, Skip)
            ),
            Kept),
    (   Kept == []
    ->  throw(cb_error('campaign has no tasks after only/skip filter'))
    ;   ( member(X, Only) ; member(X, Skip) ), \+ memberchk(X-_, Named)
    ->  format(atom(Why), 'campaign has no task named ~w (only/skip)', [X]),
        throw(cb_error(Why))
    ;   true
    ).

cb_expand_tasks(Tasks, Out) :-
    cb_expand_tasks(Tasks, 1, Out).

%% The K-th pair of the suite, where it has no name of its own, is pair_K:
%% cb_pairs/2 joins the two arms by their name.
cb_expand_tasks([], _, []).
cb_expand_tasks([Task|Tasks], K, Out) :-
    cb_task_kind(Task, Kind),
    (   Kind == pair
    ->  cb_expand_pair(Task, K, PairTasks), K1 is K + 1
    ;   PairTasks = [Task], K1 = K
    ),
    cb_expand_tasks(Tasks, K1, Rest),
    append(PairTasks, Rest, Out).

cb_expand_pair(Task, K, [ETask, MTask]) :-
    wp_json_get(Task, name, '', N0), cb_atom(N0, Name),
    ( Name == '' -> format(atom(Name1), 'pair_~d', [K]) ; Name1 = Name ),
    wp_json_get(Task, prompt, '', P0), cb_atom(P0, Prompt),
    wp_json_get(Task, m_prompt, '', MP0), cb_atom(MP0, MPrompt0),
    ( MPrompt0 == '' -> MPrompt = Prompt ; MPrompt = MPrompt0 ),
    wp_json_get(Task, language, python, L0), cb_atom(L0, Language),
    cb_pair_m_path(Task, Language, MPath, EPaths),
    wp_json_get(Task, test_cmd, '', TC0), wp_test_cmd(TC0, TestCmd),
    ( TestCmd == '' -> throw(cb_error('pair task requires "test_cmd"')) ; true ),
    wp_json_get(Task, m_system, '', Sys0), cb_atom(Sys0, MSystem),
    wp_json_get(Task, test_timeout, 120000, Timeout),
    wp_json_get(Task, test_file, none, TestFile),
    ( TestFile == none -> FilePair = [] ; FilePair = [test_file-TestFile] ),
    %% build E task by replacing kind and name
    wp_json_replace(Task, kind, prompt, ETask1),
    wp_json_replace(ETask1, name, Name1, ETask2),
    ( EPaths == none -> ETask = ETask2
    ; wp_json_replace(ETask2, paths, EPaths, ETask) ),
    MTask = json([kind-m, name-Name1, prompt-MPrompt,
                  language-Language, path-MPath, test_cmd-TestCmd,
                  system-MSystem, test_timeout-Timeout|FilePair]).

cb_safe_rel_path(P) :-
    atom(P), P \== '',
    \+ sub_atom(P, 0, 1, _, '/'),
    atomic_list_concat(Parts, '/', P),
    Parts \== [],
    forall(member(Part, Parts),
           ( Part \== '', Part \== '.', Part \== '..' )),
    \+ sub_atom(P, _, 1, _, '\\').

%% The two programs of a pair are tested by one command, so they get one path: m_path,
%% else the path that `paths' has for the language, else `solution' with the language's
%% ending. EPaths is arm E's `paths' with that path, where it had none for the language.
cb_pair_m_path(Task, Language, Path, EPaths) :-
    downcase_atom(Language, L),
    ( wp_json_get(Task, paths, json([]), json(Pairs)) -> true ; Pairs = [] ),
    (   memberchk(L-P0, Pairs), cb_atom(P0, P1), P1 \== '' -> EPath = P1 ; EPath = '' ),
    wp_json_get(Task, m_path, '', M0), cb_atom(M0, M),
    (   M \== '' -> Path = M
    ;   EPath \== '' -> Path = EPath
    ;   cb_default_path(L, Path)
    ),
    (   EPath \== '' -> EPaths = none
    ;   wp_target_ext(L, _) -> EPaths = json([L-Path|Pairs])
    ;   EPaths = none
    ).

cb_default_path(Language, Path) :-
    downcase_atom(Language, L),
    ( wp_target_ext(L, Ext) -> atom_concat('solution.', Ext, Path) ; Path = 'solution.py' ).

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
    cb_prompt_metrics(Q, CR, CT, Ex, Ed, Ra, PP, EP, WP, TP, CStatus),
    cb_repairs_used(Task, TaskOut, RepUsed),
    cb_row_json(Row, I, R, e, Name, prompt, TaskOut, Pass, RAccepted,
                RVerdict, RFailed, RPassed, RTotal, RFindings, Hash,
                Accepted, Usage, TotalSec, CR, CT, Ex, Ed, Ra, PP, EP,
                WP, TP, @(true), CStatus, Source, RepUsed).
cb_run_kind('repo-task', Task, I, R, TaskOut, Review, CacheMode, Hash, Row) :-
    cb_task_identity(Task, I, _, _, Name),
    workflow_repo_task_run(Task,
        [out(TaskOut), history_file(off), cache(CacheMode)], PR),
    PR = wp_report(Pass, Q, Usage, Source, TotalSec, RunOut),
    %% one that is refused as its directory lies in its repository writes nothing there
    ( RunOut \== '' -> true ; wp_json_get(Q, error, '', Refused), throw(cb_error(Refused)) ),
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

%% A campaign's task name is the label of its rows. It is the program's name
%% too, but only where it can be one (pgc_name/1): arm E would else fail for
%% a label such as `two-sum', which arm M never sees. Then the program has the name
%% that it has where the task gives none, its function's.
cb_prompt_task_options(Task, Opts0, Opts) :-
    wp_json_get(Task, prompt, '', P0), cb_atom(P0, Prompt),
    (   memberchk(name(Label), Opts0), pgc_name(Label) -> NameO = [name(Label)]
    ;   catch(dv_task_signature(Prompt, sig(F, _, _)), _, fail) -> NameO = [name(F)]
    ;   NameO = []
    ),
    wp_strip_options(Opts0, [test_cmd, test_timeout, name], Opts2),
    append(NameO, Opts2, Opts1),
    wp_json_get(Task, test_cmd, '', TC0), cb_atom(TC0, TC),
    ( TC \== '' -> TCO = [test_cmd(TC)] ; TCO = [] ),
    wp_json_get(Task, test_timeout, 0, TT),
    ( integer(TT), TT > 0 -> TTO = [test_timeout(TT)] ; TTO = [] ),
    append(Opts1, TCO, O1),
    append(O1, TTO, Opts).

cb_run_kind(m, Task, I, R, TaskOut, _Review, CacheMode, Hash, Row) :-
    wp_json_get(Task, name, '', N0), cb_atom(N0, Name0),
    ( Name0 == '' -> format(atom(Name), 'm-task-~d', [I]) ; Name = Name0 ),
    wp_json_get(Task, prompt, '', P0), cb_atom(P0, Prompt),
    ( Prompt \== '' -> true ; throw(cb_error('m task requires "prompt"')) ),
    wp_json_get(Task, language, python, L0), cb_atom(L0, Language),
    cb_default_path(Language, DefaultPath),
    wp_json_get(Task, path, DefaultPath, Path0), cb_atom(Path0, Path),
    ( cb_safe_rel_path(Path) -> true
    ; throw(cb_error('campaign task path must be a safe relative path')) ),
    wp_json_get(Task, test_cmd, '', TC0), wp_test_cmd(TC0, TestCmd),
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
    wp_delta(Sb, Sc, cache_hits, Hits),
    (   CacheMode == off -> CacheStatus = off
    ;   Hits > 0 -> CacheStatus = hit
    ;   CacheStatus = miss
    ),
    wp_file(TaskOut, 'response.txt', RespFile),
    atom_codes(Reply, ReplyCodes),
    write_file_from_codes(RespFile, ReplyCodes),
    wp_file(Workspace, Path, SourceFile),
    (   Have == true
    ->  cb_extract_code(Language, Reply, Code),
        atom_codes(Code, CodeCodes),
        length(CodeCodes, CodeChars),
        wp_ensure_parent_dir(SourceFile),
        write_file_from_codes(SourceFile, CodeCodes)
    ;   CodeChars = 0
    ),
    %% no answer, no program: the test of an empty directory would say nothing of one
    (   Have == true
    ->  wp_run_test_cmd(TestCmd, Timeout, Workspace, TaskOut,
                        TestJson, TestPass, _Wrongs)
    ;   wp_test_skipped(TestCmd, Timeout, Workspace, TaskOut, TestJson),
        TestPass = false
    ),
    wp_write_json_file(TaskOut, 'tests.json', TestJson),
    Pass = TestPass,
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
                workspace_pass-HaveJ, test_pass-TestPassJ,
                acceptance_pass- @(true), cache_status-CacheStatus,
                source-model_only, repairs_used-0, task_hash-Hash,
                have_reply-HaveJ, code_chars-CodeChars,
                calls-Calls, prompt_tokens-PromptTokens,
                completion_tokens-CompletionTokens,
                model_seconds-ModelSec, total_seconds-TotalSec]).

%% A directory used again holds the program of the run before, the files that it made and
%% its results: no program of this run may find them, and no file there may be taken for
%% one of this run. Where a run was stopped that had replaced files, the directory has the
%% only copy of them, and gets another name.
cb_empty_dir(Dir) :-
    (   \+ exists_directory(Dir)
    ->  true
    ;   once(wp_only_copy(Dir, _))
    ->  wp_store_free_name(Dir, Kept), rename_file(Dir, Kept),
        format(user_error, "campaign: the last run in ~w left no report: its directory, with the files of before it, is now ~w~n", [Dir, Kept])
    ;   codegen_shell_quote(Dir, Q), atom_concat('rm -rf -- ', Q, Cmd),
        proc_run(Cmd, 60000, _, 0)
    ),
    wp_ensure_dir(Dir).

cb_m_system(Language, SysOpt, System) :-
    (   SysOpt \== ''
    ->  System = SysOpt
    ;   format(atom(System),
               'You are a ~w programmer. Reply with only the complete ~w program, with no explanation and no markdown fences.',
               [Language, Language])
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

%% The test repairs of a prompt run: the `used' of its repairs.json.
cb_repairs_used(Task, TaskOut, N) :-
    wp_file(TaskOut, 'repairs.json', File),
    (   wp_json_get(Task, test_repairs, 0, Allowed),
        integer(Allowed), Allowed > 0,
        exists_file(File), wp_read_json_file(File, J),
        wp_json_get(J, used, 0, N0), integer(N0)
    ->  N = N0
    ;   N = 0
    ).

cb_prompt_metrics(Q, CR, CT, Ex, Ed, Ra, PP, EP, WP, TP, CacheStatus) :-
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

cb_all_pass_field(Objs, _Key, @(false)) :-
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
    ;   cb_task_identity(Task, I, Arm, Kind, Name),
        Summary = json([index-I, arm-Arm, name-Name, kind-Kind,
                        runs-0, passed_runs-0, pass_at_1- @(false),
                        calls-0, prompt_tokens-0, completion_tokens-0,
                        model_seconds-0, total_seconds-0, avg_seconds-0,
                        review_passed_total-0, review_failed_total-0,
                        review_total-0, review_findings-[],
                        repairs_used-0, attempts-0, no_reply-0])
    ),
    cb_task_summaries(Entries, Rows, Summaries).

cb_summarize_rows(Rows, Name, Kind, I, Summary) :-
    Rows = [First|_],
    wp_json_get(First, arm, e, Arm),
    length(Rows, Runs),
    findall(1, ( member(R, Rows),
                 wp_json_get(R, accepted, @(false), @(true)) ), PL),
    length(PL, PassedRuns),
    wrv_camp_pass_at_1(Rows, PassAt1),
    findall(V, ( member(R, Rows), wp_json_get(R, review_verdict, skipped, V) ), Vs0),
    sort(Vs0, Vs), ( Vs = [ReviewVerdict] -> true ; ReviewVerdict = mixed ),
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
    cb_sum_rows_field(Rows, repairs_used, 0, RepUsed),
    findall(A, ( member(R, Rows), wp_json_get(R, attempts, 1, A) ), As),
    max_list(As, Attempts),
    cb_count_no_reply(Rows, NoReply),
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
                    review_findings-RevFindings,
                    repairs_used-RepUsed, attempts-Attempts,
                    no_reply-NoReply]).

cb_count_no_reply(Rows, N) :-
    findall(1, ( member(R, Rows),
                 wp_json_get(R, no_reply, @(false), @(true)) ), L),
    length(L, N).

cb_sum_rows_field(Rows, Key, Default, Total) :-
    findall(V,
            ( member(R, Rows),
              wp_json_get(R, Key, Default, V),
              number(V)
            ),
            Vs),
    cb_sum_list(Vs, 0, Sum),
    %% seconds: three digits after the point, in a sum as in a row
    ( float(Sum) -> Total is round(Sum * 1000) / 1000 ; Total = Sum ).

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

%% The pairs in which both arms ran (a campaign that was stopped has others). Of pairs
%% with one name the K-th E task goes with the K-th M task.
cb_pairs(Summaries, Pairs) :-
    findall(Name-E, ( member(E, Summaries), wp_json_get(E, arm, e, e),
                      wp_json_get(E, name, '', Name) ), Es),
    findall(Name-M, ( member(M, Summaries), wp_json_get(M, arm, e, m),
                      wp_json_get(M, name, '', Name) ), Ms),
    cb_join_pairs(Es, Ms, Joined),
    findall(Pair,
            ( member(pair(Name, E, M), Joined),
              wp_json_get(E, runs, 0, ERuns), ERuns > 0,
              wp_json_get(M, runs, 0, MRuns), MRuns > 0,
              cb_pair_summary(E, M, Name, Pair)
            ),
            Pairs).

cb_join_pairs([], _, []).
cb_join_pairs([Name-E|Es], Ms0, Joined) :-
    (   select(Name-M, Ms0, Ms) -> Joined = [pair(Name, E, M)|Js]
    ;   Ms = Ms0, Joined = Js
    ),
    cb_join_pairs(Es, Ms, Js).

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
    wp_json_get(E, runs, 0, ERuns), wp_json_get(E, no_reply, 0, ENoReply),
    wp_json_get(M, runs, 0, MRuns), wp_json_get(M, no_reply, 0, MNoReply),
    Pair = json([name-Name,
                 e_runs-ERuns, m_runs-MRuns,
                 e_no_reply-ENoReply, m_no_reply-MNoReply,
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
    cb_count_no_reply(Rows, NoReply),
    cb_sum_rows_field(Rows, requests, 0, Requests),
    cb_sum_rows_field(Rows, replayed, 0, Replayed),
    Totals = json([total_tasks-Total, passed-Passed, failed-Failed,
                   no_reply-NoReply, requests-Requests, replayed-Replayed,
                   calls-Calls, prompt_tokens-Prompt,
                   completion_tokens-Completion,
                   model_seconds-ModelSec, total_seconds-TotalSec,
                   cases_right-CR, cases_total-CT,
                   examples-Ex, edge_cases-Ed, random_cases-Ra,
                   repairs_used-RepUsed, review_passed-RevPassed,
                   review_failed-RevFailed, review_total-RevTotal,
                   review_findings-RevFindings]).

%% A baseline is a campaign.json with rows. Against anything else each difference would
%% be this campaign's own number.
cb_load_baseline('', none) :- !.
cb_load_baseline(File, BaseJ) :-
    (   catch(( read_file_to_codes(File, Codes), atom_codes(A, Codes),
                json_parse(A, BaseJ), BaseJ = json(_) ), _, fail)
    ->  true
    ;   throw(cb_error('campaign baseline is not readable JSON'))
    ),
    (   wp_json_get(BaseJ, kind, '', campaign),
        wp_json_get(BaseJ, rows, [], [_|_])
    ->  true
    ;   throw(cb_error('campaign baseline is no campaign.json with rows'))
    ).

cb_baseline('', _, _, _, _, @(null)) :- !.
cb_baseline(File, BaseJ, Summaries, Rows, Totals, BaselineJson) :-
    wp_json_get(BaseJ, tasks, [], BaseTasks),
    wp_json_get(BaseJ, rows, [], BaseRows),
    findall(Delta,
            ( member(S, Summaries),
              cb_baseline_delta(S, BaseTasks, Delta0),
              wp_json_get(Delta0, name, '', Name),
              wp_json_get(Delta0, kind, '', Kind),
              wp_json_get(Delta0, arm, e, Arm),
              (   cb_same_task(Rows, BaseRows, Name, Kind, Arm)
              ->  Same = @(true) ; Same = @(false) ),
              wp_json_replace(Delta0, same_task, Same, Delta)
            ),
            Deltas),
    findall(SameJ, ( member(D, Deltas),
                     wp_json_get(D, found, @(false), @(true)),
                     wp_json_get(D, same_task, @(false), SameJ) ), ML),
    length(ML, Matched),
    findall(1, member(@(false), ML), CL), length(CL, Changed),
    wp_json_get(BaseJ, model, @(null), BaseModel),
    wp_json_get(BaseJ, totals, json([]), BaseTotals),
    cb_baseline_totals(Totals, BaseTotals, TotalsDelta),
    BaselineJson = json([path-File, model-BaseModel, matched-Matched,
                         changed_tasks-Changed,
                         tasks-Deltas, totals-TotalsDelta]).

%% A task of the baseline with the same name can have been another one: another text,
%% another hidden test, other options. Its rows then have another task_hash.
cb_same_task(Rows, BaseRows, Name, Kind, Arm) :-
    member(R, Rows), cb_row_of_task(R, Name, Kind, Arm, Hash), Hash \== '',
    member(B, BaseRows), cb_row_of_task(B, Name, Kind, Arm, Hash), !.

cb_row_of_task(Row, Name, Kind, Arm, Hash) :-
    wp_json_get(Row, name, '', Name), wp_json_get(Row, kind, '', Kind),
    wp_json_get(Row, arm, e, Arm), wp_json_get(Row, task_hash, '', Hash).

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
        cb_pass_rate(Passed, Runs, RateA), cb_pass_rate(BPassed, BRuns, RateB),
        DRate is round((RateA - RateB) * 10000) / 10000,
        DCalls is Calls - BCalls,
        DPrompt is Prompt - BPrompt,
        DCompletion is Completion - BCompletion,
        DModel is round((ModelSec - BModelSec) * 1000) / 1000,
        DTotal is round((TotalSec - BTotalSec) * 1000) / 1000
    ;   Found = @(false),
        BRuns = 0, BPassed = 0, BPassAt1 = @(false),
        RevFailedB = 0,
        DPassed = 0, DRate = 0, DCalls = 0, DPrompt = 0, DCompletion = 0,
        DModel = 0, DTotal = 0
    ),
    DRevFailed is RevFailedA - RevFailedB,
    Delta = json([name-Name, kind-Kind, arm-Arm, found-Found,
                  runs_after-Runs, runs_before-BRuns,
                  passed_runs_after-Passed, passed_runs_before-BPassed,
                  passed_runs_delta-DPassed,
                  pass_rate_delta-DRate,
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
    cb_totals_rate(Totals, RateA), cb_totals_rate(BaseTotals, RateB),
    DRate is round((RateA - RateB) * 10000) / 10000,
    Delta = json([pass_rate-DRate|Pairs]).

%% The sums of two campaigns with a different `repeat' say nothing of each
%% other; their rates do.
cb_totals_rate(Totals, Rate) :-
    wp_json_get(Totals, passed, 0, Passed),
    wp_json_get(Totals, total_tasks, 0, Total),
    cb_pass_rate(Passed, Total, Rate).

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
    wp_json_get(CampaignJson, model, @(null), ModelJ),
    wp_json_get(CampaignJson, effort_refused, @(false), RefusedJ),
    cb_model_text(ModelJ, RefusedJ, ModelText),
    format(atom(Header),
           '# Bugyguard campaign: ~w~n~npass: ~w  pass_rate: ~w  min_pass_rate: ~w  tasks: ~w (passed ~w, failed ~w)~nmodel: ~w~ncalls: ~w  prompt_tokens: ~w  completion_tokens: ~w  model_seconds: ~ws  total_seconds: ~ws~nreview: passed=~w failed=~w findings=~w~n~n',
           [Name, PassS, PassRateMd, MinRateMd, Total, Passed, Failed,
            ModelText,
            Calls, Prompt, Completion, ModelSec, TotalSec, RevPassed,
            RevFailed, NRevFindings]),
    format(atom(TableHdr),
           '| task | kind | runs | passed | pass@1 | calls | prompt | completion | model_s | total_s | review | repairs | attempts |~n|---|---|---|---|---|---|---|---|---|---|---|---|---|~n',
           []),
    findall(Line,
            ( member(S, Summaries),
              wp_json_get(S, name, '', SN0), cb_md_cell(SN0, SN),
              wp_json_get(S, kind, '', SK),
              wp_json_get(S, runs, 0, SRuns),
              wp_json_get(S, passed_runs, 0, SPass),
              cb_first_word(S, pass_at_1, runs, no_reply, SP1S),
              wp_json_get(S, calls, 0, SCalls),
              wp_json_get(S, prompt_tokens, 0, SPrompt),
              wp_json_get(S, completion_tokens, 0, SComp),
              wp_json_get(S, model_seconds, 0, SModel),
              wp_json_get(S, total_seconds, 0, STotal),
              wp_json_get(S, review_verdict, skipped, SRV),
              wp_json_get(S, repairs_used, 0, SRep),
              wp_json_get(S, attempts, 1, SAtt),
              format(atom(Line),
                     '| ~w | ~w | ~w | ~w/~w | ~w | ~w | ~w | ~w | ~ws | ~ws | ~w | ~w | ~w |~n',
                     [SN, SK, SRuns, SPass, SRuns, SP1S, SCalls, SPrompt,
                      SComp, SModel, STotal, SRV, SRep, SAtt])
            ),
            Lines),
    wp_json_get(CampaignJson, pairs, [], Pairs),
    (   Pairs == []
    ->  PairText = ''
    ;   PairHdr = '\nThe differences are arm M\'s number less arm E\'s.\n\n| pair | E pass@1 | M pass@1 | passed M-E | calls M-E | prompt M-E |\n|---|---|---|---|---|---|\n',
        findall(PLine,
                ( member(PR, Pairs),
                  wp_json_get(PR, name, '', PN0), cb_md_cell(PN0, PN),
                  cb_first_word(PR, e_pass_at_1, e_runs, e_no_reply, PEPS),
                  cb_first_word(PR, m_pass_at_1, m_runs, m_no_reply, PMPS),
                  wp_json_get(PR, passed_runs_delta, 0, PPD),
                  wp_json_get(PR, calls_delta, 0, PCD),
                  wp_json_get(PR, prompt_tokens_delta, 0, PPTD),
                  format(atom(PLine),
                         '| ~w | ~w | ~w | ~w | ~w | ~w |~n',
                         [PN, PEPS, PMPS, PPD, PCD, PPTD])
                ),
                PLines),
        wp_json_get(CampaignJson, rows, [], MdRows),
        cb_rows_test_repairs(MdRows, TestRepairs),
        cb_test_repairs_text(TestRepairs, RepairText),
        atomic_list_concat([PairHdr|PLines], PairText0),
        atomic_list_concat([PairText0, '\n', RepairText, '\n'], PairText)
    ),
    wp_json_get(Totals, no_reply, 0, NNoReply),
    (   NNoReply =:= 0
    ->  NoReplyText = ''
    ;   format(atom(NoReplyText),
               '~nRows that got no answer from the model (no program to judge): ~w.~n',
               [NNoReply])
    ),
    wp_json_get(Totals, replayed, 0, NReplayed),
    cb_replayed_text(NReplayed, ReplayedText0),
    ( ReplayedText0 == '' -> ReplayedText = '' ; atomic_list_concat(['\n', ReplayedText0, '\n'], ReplayedText) ),
    (   BaselineJson == @(null)
    ->  BaseText = ''
    ;   wp_json_get(BaselineJson, matched, 0, Matched),
        wp_json_get(BaselineJson, changed_tasks, 0, Changed),
        (   Changed =:= 0 -> ChangedText = ''
        ;   format(atom(ChangedText), ', ~w of them with another text, test or option then: these are no comparison', [Changed])
        ),
        wp_json_get(BaselineJson, model, @(null), BaseModelJ),
        cb_model_text(BaseModelJ, @(false), BaseModel),
        wp_json_get(BaselineJson, totals, json([]), BaseDelta),
        wp_json_get(BaseDelta, pass_rate, 0, BaseRate),
        format(atom(BaseText),
               '~nBaseline matched ~w task(s)~w. Model of the baseline: ~w. pass_rate against it: ~w.~n',
               [Matched, ChangedText, BaseModel, BaseRate])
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
        wp_json_get(ResumeMdJ, other_model, 0, ROther),
        (   ROther =:= 0 -> OtherText = ''
        ;   format(atom(OtherText), ' ~w row(s) of another model or of other settings were not reused.', [ROther])
        ),
        format(atom(ResumeText),
               '~nResumed from ~w: reused ~w row(s), reran ~w row(s). Resume manifest: ~w (~w files).~w~n',
               [RFile, RReused, RRerun, RManStatus, RManCount, OtherText])
    ),
    append([Header, TableHdr], Lines, Part1),
    append(Part1, [PairText, NoReplyText, ReplayedText, BaseText,
                   ResumeText, FindingsText], Parts),
    atomic_list_concat(Parts, Text),
    atom_codes(Text, Codes),
    wp_file(Out, 'campaign.md', File),
    write_file_from_codes(File, Codes).

%% What the reports say where a run took replies from the reply cache ("cache": true).
cb_replayed_text(N, Text) :-
    (   number(N), N > 0
    ->  format(atom(Text), 'Replies taken from the reply cache, with no question to the model: ~w. A repeat that takes the same reply again is no second sample.', [N])
    ;   Text = ''
    ).

%% pass@1 as the reports say it: a task of which no run got an answer has no first
%% program, right or wrong, and one that did not run has none.
cb_first_word(J, PassKey, RunsKey, NoReplyKey, Word) :-
    wp_json_get(J, PassKey, @(false), Pass),
    wp_json_get(J, RunsKey, 1, Runs), wp_json_get(J, NoReplyKey, 0, NoReply),
    (   Pass == @(true) -> Word = true
    ;   Runs =:= 0 -> Word = 'not run'
    ;   Runs =:= NoReply -> Word = 'no answer'
    ;   Word = false
    ).

%% a text as one cell of a Markdown table
cb_md_cell(Text, Cell) :-
    atomic_list_concat(Ls, '\n', Text), atomic_list_concat(Ls, ' ', T1),
    atomic_list_concat(Ps, '|', T1), atomic_list_concat(Ps, '\\|', Cell).

%% The most tries after a failed test that a row of arm E was allowed, or
%% `unknown' where a row does not say (one of a campaign made before rows did).
cb_rows_test_repairs(Rows, N) :-
    findall(V, ( member(R, Rows), wp_json_get(R, arm, e, e),
                 wp_json_get(R, test_repairs, unknown, V) ), Vs),
    (   memberchk(unknown, Vs) -> N = unknown ; max_list([0|Vs], N) ).

%% What that means for a comparison of the two arms: for campaign.md and for
%% the suite's report.md.
cb_test_repairs_text(0, 'Test repairs: 0. No arm sees what a hidden test printed.') :- !.
cb_test_repairs_text(unknown, 'Test repairs: not recorded. Campaigns whose rows do not have the number gave arm E 2 tries after a failed hidden test, with its output, and arm M none.') :- !.
cb_test_repairs_text(N, Text) :-
    format(atom(Text),
           'Test repairs: ~w. Arm E had tries that arm M had not: after a failed hidden test it saw the command, the exit status and the end of the output, and could mend its facts up to ~w time(s). Arm M had one call. So the two arms were measured under different rules.',
           [N, N]).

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
    %% the report of a campaign that ran in this directory stays, as its rows were paid for,
    %% and so does a file of somebody else
    (   ( cb_has_rows(Out) ; \+ catch(cb_out_is_free(Out), _, fail) ) -> true
    ;   catch(wp_write_json_file(Out, 'campaign.json', CampaignJson), _, fail) -> true
    ;   true
    ),
    Report = wp_report(false, CampaignJson, Zero, campaign, TotalSec, Out).

cb_history_append(Options, Report, Out) :-
    wp_history_file(Options, File),
    (   memberchk(File, [off, no, false])
    ->  true
    ;   Report = wp_report(Pass, Q, _, _, TotalSec, Out),
        cb_fresh_usage(Q, Usage),
        get_time(Now),
        wp_tool_version(Version),
        wp_json_get(Q, name, '', Name),
        wp_json_get(Q, repeat, 0, Repeat),
        wp_json_get(Q, total_tasks, 0, Total),
        wp_json_get(Q, passed, 0, Passed),
        wp_json_get(Q, failed, 0, Failed),
        wp_json_get(Q, pass_rate, 0, PassRateH),
        wp_json_get(Q, min_pass_rate, 1, MinRateH),
        wp_json_get(Q, model, @(null), ModelH),
        wp_bool_json(Pass, PJ),
        Entry = json([ts-Now, tool-bugyguard, kind-campaign,
                         version-Version, pass-PJ, name-Name, model-ModelH,
                         repeat-Repeat, total_tasks-Total,
                         passed-Passed, failed-Failed,
                         pass_rate-PassRateH,
                         min_pass_rate-MinRateH,
                         tokens-Usage, seconds-TotalSec,
                         artifacts-Out]),
        wp_history_put(File, Entry)
    ).

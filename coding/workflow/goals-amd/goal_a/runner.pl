%% coding/workflow/goals-amd/goal_a/runner.pl -- Goal A repository benchmark
%%
%% Cocolog benchmark runner for GOALS.md Goal A's repeated repository-level
%% E-vs-M program with a blind review.  It is orchestration only; the E arm
%% calls bugyguard's workflow_repo_task_run/3 (the model gives facts, the
%% reasoning writes code), and the M arm makes one direct model call that
%% returns repository file contents.  A separate model call reviews each
%% final repository blind to the arm label and reports serious/middle/small
%% faults; where the reviewer supplies a repro, the runner checks that it
%% fails on the result and passes on the task's reference file.
%%
%%     cocolog -s coding/workflow/goals-amd/goal_a/runner.pl -- \
%%         [--tag smoke] [--repeats 1] [--arms E,M] [--tasks id,id] \
%%         [--review on|off] [--verify-repros on|off] [--resume] \
%%         [--out DIR] [--input-rate 0.27] [--output-rate 1.10] \
%%         [--no-setup]
%%
%% The model is library(reasoning/live)'s: REASON_LIVE_API, _URL, _MODEL,
%% _EFFORT, _KEY and the limits. run.sh beside this file sets the ones that
%% the caller leaves out, and COCOLOG_LIBRARY.
%%
%% A row tells what an arm did with a model that answered. An arm that failed
%% after a call to the model failed runs again, three times in all; after that
%% its row has `model_error' and is left out of the arm's totals. Where the
%% model gave no answer at all in these three runs, the runner stops there: it
%% writes the rows that it has and ends with an error, and --resume goes on.
%% Each row names its model; the rows of another model in the same directory
%% are not merged.
%%
%% The arms run code that a model wrote, with no sandbox: the tests, the probes
%% and the repros get no key in their environment (ga_run_cmd/5), and nothing
%% else is kept from them.
%%
%% Outputs under <out> (default coding/workflow/goals-amd/goal_a/evidence/<tag>):
%%   arms/<task>/<arm>/rep<N>/...  arm artifacts, final repo, tests, patch,
%%                                  result.json
%%   reviews/<blind>/...           blind prompt, reply, parsed findings,
%%                                  repro scripts and verification logs
%%   rows.jsonl, summary.json, blind_map.json, report.md

:- use_module('coding/workflow/repo_task.pl').
:- use_module('coding/shell.pl').
:- use_module(library(reasoning/live)).
:- use_module(library(json)).
:- use_module(library(os)).
:- use_module(library(process)).
:- use_module(library(sha)).
:- set_prolog_flag(double_quotes, string).

main :-
    current_prolog_flag(argv, [_|Args0]),
    catch(( ga_main(Args0) -> halt(0) ; throw(ga_error('the run gave no result')) ),
          E, ( format(user_error, 'goal_a runner error: ~q~n', [E]), halt(1) )).

ga_main(Args) :-
    %% in a git hook these name the outer repository, for every git that runs
    forall(member(V, ['GIT_DIR', 'GIT_WORK_TREE', 'GIT_INDEX_FILE', 'GIT_PREFIX',
                      'GIT_COMMON_DIR', 'GIT_OBJECT_DIRECTORY']), unsetenv(V)),
    %% python takes the bytecode of a file of the same size and the same second:
    %% a test would judge the version before the last one
    setenv('PYTHONDONTWRITEBYTECODE', '1'),
    ga_parse_args(Args, Pairs),
    ga_opt(Pairs, tag, smoke, Tag0), ga_text(Tag0, Tag),
    ga_opt(Pairs, repeats, 3, Rep0), ga_int(Rep0, Repeats),
    ( Repeats > 0 -> true ; throw(ga_usage('--repeats: an integer at least 1')) ),
    ga_opt(Pairs, arms, 'E,M', Arms0), ga_arm_list(Arms0, Arms),
    ga_opt(Pairs, tasks, '', Tasks0), ga_task_filter(Tasks0, TaskFilter),
    ga_opt(Pairs, review, on, Rev0), ga_onoff(Rev0, Review),
    ga_opt(Pairs, verify_repros, on, Ver0), ga_onoff(Ver0, Verify),
    ga_opt(Pairs, resume, off, Res0), ga_onoff(Res0, Resume),
    ga_opt(Pairs, out, '', Out0),
    ga_opt(Pairs, input_rate, 0.27, InRate0), ga_num(InRate0, InRate),
    ga_opt(Pairs, output_rate, 1.10, OutRate0), ga_num(OutRate0, OutRate),
    ga_opt(Pairs, setup, on, Set0), ga_onoff(Set0, Setup),
    ga_load_bank('coding/workflow/goals-amd/goal_a/task_bank.json',
                 Tasks, ModelJ0, Pricing0),
    ga_select_tasks(Tasks, TaskFilter, Selected),
    forall(member(F, TaskFilter),
           (   member(T, Selected), ga_task_id(T, Id), ga_task_matches(Id, F)
           ->  true
           ;   format(atom(M), 'no task ~w in task_bank.json', [F]),
               throw(ga_usage(M))
           )),
    (   Out0 == ''
    ->  format(atom(OutRaw), 'coding/workflow/goals-amd/goal_a/evidence/~w', [Tag])
    ;   OutRaw = Out0
    ),
    ga_abs_path(OutRaw, Out),
    wp_ensure_dir(Out),
    ( Setup == true -> ga_setup_repos ; true ),
    wp_json_replace(Pricing0, input_usd_per_million, InRate, Pricing1),
    wp_json_replace(Pricing1, output_usd_per_million, OutRate, PricingBase),
    ga_backend_env(ModelJ0, PricingBase, ModelJ, Pricing),
    nb_setval(ga_model, ModelJ),
    forall(member(T, Selected), ga_context_tests(T, _)),
    nb_setval(ga_no_answer, no),
    ga_run_matrix(Repeats, Selected, Arms, Out, Pricing, Resume, Rows0),
    (   Review == true
    ->  ga_review_matrix(Rows0, Out, Tag, Pricing, Verify, Rows, BlindMap0)
    ;   Rows = Rows0, BlindMap0 = []
    ),
    ga_merge_existing_rows(Out, Rows, RowsMerged),
    ga_read_blind_map(Out, RowsMerged, OldBlind),
    ga_merge_blind_maps(BlindMap0, OldBlind, BlindMap),
    %% the totals are of every arm that has a row in the report
    findall(A, ( member(A, ['E', 'M']),
                 once(( member(A, Arms) ; member(R, RowsMerged), ga_get(R, arm, '', A) )) ), AllArms),
    ga_write_outputs(Out, Tag, Repeats, AllArms, Selected, ModelJ, Pricing,
                     RowsMerged, BlindMap),
    length(RowsMerged, N),
    format("goal_a tag=~w rows=~d out=~w~n", [Tag, N, Out]),
    (   nb_getval(ga_no_answer, no)
    ->  true
    ;   throw(ga_error('the model does not answer: the run is not complete; run it again with --resume'))
    ).

%% ---- command line ------------------------------------------------------

ga_parse_args([], []).
ga_parse_args(['--tag', V|As], [tag-V|R]) :- !, ga_parse_args(As, R).
ga_parse_args(['--repeats', V|As], [repeats-V|R]) :- !, ga_parse_args(As, R).
ga_parse_args(['--arms', V|As], [arms-V|R]) :- !, ga_parse_args(As, R).
ga_parse_args(['--tasks', V|As], [tasks-V|R]) :- !, ga_parse_args(As, R).
ga_parse_args(['--review', V|As], [review-V|R]) :- !, ga_parse_args(As, R).
ga_parse_args(['--verify-repros', V|As], [verify_repros-V|R]) :- !,
    ga_parse_args(As, R).
ga_parse_args(['--resume'|As], [resume-on|R]) :- !, ga_parse_args(As, R).
ga_parse_args(['--out', V|As], [out-V|R]) :- !, ga_parse_args(As, R).
ga_parse_args(['--input-rate', V|As], [input_rate-V|R]) :- !,
    ga_parse_args(As, R).
ga_parse_args(['--output-rate', V|As], [output_rate-V|R]) :- !,
    ga_parse_args(As, R).
ga_parse_args(['--no-setup'|As], [setup-off|R]) :- !, ga_parse_args(As, R).
ga_parse_args([X|_], _) :-
    format(atom(M), 'unknown argument ~w', [X]),
    throw(ga_usage(M)).

ga_opt(Pairs, Key, Default, Value) :-
    ( memberchk(Key-V, Pairs) -> Value = V ; Value = Default ).

ga_onoff(on, true) :- !.
ga_onoff(true, true) :- !.
ga_onoff(off, false) :- !.
ga_onoff(false, false) :- !.
ga_onoff(X, _) :-
    format(atom(M), 'expected on or off, got ~w', [X]),
    throw(ga_usage(M)).

ga_int(X, N) :- atom(X), atom_number(X, N), integer(N), !.
ga_int(N, N) :- integer(N), !.
ga_int(_, _) :- throw(ga_usage('expected integer')).

ga_num(X, N) :- atom(X), atom_number(X, N), number(N), !.
ga_num(N, N) :- number(N), !.
ga_num(_, _) :- throw(ga_usage('expected number')).

ga_arm_list(V, Arms) :-
    ga_text(V, A),
    split_string(A, ",", "", Parts),
    findall(Arm,
            ( member(P, Parts), P \== "",
              upcase_atom(P, Arm) ),
            Arms0),
    (   Arms0 \== [], forall(member(Arm, Arms0), memberchk(Arm, ['E', 'M']))
    ->  list_to_set(Arms0, Arms)
    ;   format(atom(M), 'the arms are E and M, got ~w', [A]),
        throw(ga_usage(M))
    ).

ga_task_filter('', []) :- !.
ga_task_filter(V, Ids) :-
    ga_text(V, A),
    split_string(A, ",", "", Parts),
    findall(Id, (member(P, Parts), P \== "", ga_text(P, Id)), Ids).

ga_load_bank(File, Tasks, ModelJ, Pricing) :-
    ( exists_file(File) -> true ; throw(ga_usage('task_bank.json missing')) ),
    (   catch(( read_file_to_codes(File, Codes), atom_codes(A, Codes),
                json_parse(A, json(Pairs)) ), _, fail),
        memberchk(tasks-Tasks, Pairs), is_list(Tasks), Tasks \== [],
        memberchk(model-ModelJ, Pairs),
        memberchk(pricing-Pricing, Pairs)
    ->  true
    ;   throw(ga_usage('task_bank.json is no JSON object with tasks, model and pricing'))
    ).

ga_select_tasks(Tasks, [], Tasks) :- !.
ga_select_tasks(Tasks, Filter, Selected) :-
    findall(T,
            ( member(T, Tasks), ga_task_id(T, Id),
              member(F, Filter), ga_task_matches(Id, F) ),
            Selected0),
    ga_unique_tasks(Selected0, Selected).

%% Live env overrides bank metadata so a local Bonsai/llama.cpp backend is
%% reported honestly; API=local means no provider cost (zero pricing).
ga_backend_env(ModelJ0, Pricing0, ModelJ, Pricing) :-
    ga_get(ModelJ0, name, '', Name0), ga_text(Name0, NameA),
    ga_env_text('REASON_LIVE_MODEL', NameA, Name1),
    ga_get(ModelJ0, endpoint, '', Url0), ga_text(Url0, UrlA),
    ga_env_text('REASON_LIVE_URL', UrlA, Url1),
    ga_get(ModelJ0, effort, '', Eff0), ga_text(Eff0, EffA),
    ga_env_text('REASON_LIVE_EFFORT', EffA, Eff1),
    ModelJ = json([name-Name1, endpoint-Url1, effort-Eff1]),
    (   catch(getenv('REASON_LIVE_API', ApiV), _, fail), ApiV \== '',
        ga_text(ApiV, ApiA), downcase_atom(ApiA, ApiD), ApiD == local
    ->  Pricing = json([input_usd_per_million-0, output_usd_per_million-0,
                        note-'local backend: no provider cost'])
    ;   Pricing = Pricing0
    ).

ga_env_text(Var, Default, Value) :-
    (   catch(getenv(Var, Raw), _, fail), Raw \== ''
    ->  ga_text(Raw, Value)
    ;   Value = Default
    ).

ga_task_matches(Id, Filter) :-
    ( Id == Filter
    ; atom(Filter), atom_concat(Filter, '_', Prefix),
      atom_length(Prefix, L), sub_atom(Id, 0, L, _, Prefix)
    ).

ga_unique_tasks(Rows, Unique) :-
    findall(Id, (member(T, Rows), ga_task_id(T, Id)), Ids),
    list_to_set(Ids, UniqueIds),
    findall(T, (member(UId, UniqueIds), member(T, Rows),
                ga_task_id(T, Id), Id == UId), Unique).

%% ---- generic helpers ---------------------------------------------------

ga_text(X, A) :-
    ( atom(X) -> A = X
    ; string(X) -> atom_string(A, X)
    ; number(X) -> format(atom(A), '~w', [X])
    ; A = X
    ).

ga_bool_json(true, @(true)) :- !.
ga_bool_json(false, @(false)) :- !.
ga_bool_json(@(true), @(true)) :- !.
ga_bool_json(@(false), @(false)) :- !.
ga_bool_json(_, @(false)).

ga_bool_term(@(true), true) :- !.
ga_bool_term(true, true) :- !.
ga_bool_term(_, false).

ga_bool_show(@(true), 'PASS') :- !.
ga_bool_show(true, 'PASS') :- !.
ga_bool_show(_, 'FAIL').

ga_abs_path(Path0, Abs) :-
    ga_text(Path0, Path),
    (   sub_atom(Path, 0, 1, _, '/')
    ->  Abs = Path
    ;   working_directory(Cwd, Cwd),
        ( Cwd == '/' -> atom_concat('/', Path, Abs)
        ; atom_concat(Cwd, '/', C1), atom_concat(C1, Path, Abs) )
    ).

ga_read_atom(File, Atom) :-
    read_file_to_codes(File, Codes),
    atom_codes(Atom, Codes).

ga_write_atom(File, Atom) :-
    ga_text(Atom, A),
    atom_codes(A, Codes),
    ga_write_codes(File, Codes).

ga_write_codes(File, Codes) :-
    (   write_file_from_codes(File, Codes)
    ->  true
    ;   format(atom(M), 'cannot write ~w', [File]),
        throw(ga_error(M))
    ).

ga_rm_rf(Path) :-
    (   ( exists_directory(Path) ; exists_file(Path) )
    ->  ga_quote(Path, Q),
        format(atom(Cmd), 'rm -rf ~w', [Q]),
        catch(proc_run(Cmd, 30000, _, _), _, true)
    ;   true
    ).

ga_clean_dir(Dir) :- ga_rm_rf(Dir), wp_ensure_dir(Dir).

ga_quote(Value, Q) :- codegen_shell_quote(Value, Q).

%% What runs here can be code that a model wrote: it gets no key.
ga_run_cmd(Cwd, Cmd, Timeout, Exit, Codes) :-
    ga_quote(Cwd, QC), ga_quote(Cmd, QCmd),
    codegen_env_prefix('LOCAL_API_KEY', Env),
    format(atom(Full), 'cd ~w && ~wsh -c ~w', [QC, Env, QCmd]),
    catch(proc_run(Full, Timeout, Codes0, Exit0), E,
          ( format(atom(M), 'proc_run error: ~q', [E]),
            atom_codes(M, Codes1), Codes0 = Codes1, Exit0 = 127 )),
    ( integer(Exit0) -> Exit = Exit0 ; Exit = 127 ),
    ( is_list(Codes0) -> Codes = Codes0 ; atom_codes(Codes0, Codes) ).

%% The log has both outputs: unittest and a traceback write to stderr.
ga_run_cmd_log(Cwd, Cmd, Timeout, Exit, LogFile) :-
    format(atom(Both), '( ~w ) 2>&1', [Cmd]),
    ga_run_cmd(Cwd, Both, Timeout, Exit, Codes),
    ga_write_codes(LogFile, Codes).

ga_tail_codes(Codes, N, Tail) :-
    length(Codes, L),
    ( L =< N -> Tail = Codes
    ; S is L - N, length(P, S), append(P, Tail, Codes) ).

ga_tail_atom(A, N, T) :-
    atom_codes(A, Codes),
    ga_tail_codes(Codes, N, Tail),
    atom_codes(T, Tail).

ga_lines_atoms(Codes, Atoms) :-
    atom_codes(Text, Codes),
    atom_string(Text, S),
    split_string(S, "\n", "\r", Parts),
    findall(A, (member(P, Parts), P \== "", atom_string(A, P)), Atoms).

ga_sum_list([], 0).
ga_sum_list([X|Xs], S) :-
    ga_sum_list(Xs, S0),
    ( number(X) -> S is S0 + X ; S = S0 ).

ga_round4(X, R) :- R is round(X * 10000) / 10000.
ga_round1(X, R) :- R is round(X * 10) / 10.

ga_cost(Prompt, Completion, Pricing, Cost) :-
    ga_get(Pricing, input_usd_per_million, 0.27, In),
    ga_get(Pricing, output_usd_per_million, 1.10, Out),
    C0 is (Prompt * In + Completion * Out) / 1000000.0,
    ga_round4(C0, Cost).

ga_get(J, Key, Default, Value) :-
    ( J = json(Pairs), memberchk(Key-V, Pairs) -> Value = V ; Value = Default ).

ga_jset(J, Key, Value, J2) :-
    wp_json_replace(J, Key, Value, J2).

ga_stat(Stats, Key, Default, Value) :-
    ( memberchk(Key-V, Stats), number(V) -> Value = V ; Value = Default ).

ga_live_usage(Stats, Calls, Prompt, Completion) :-
    ga_stat(Stats, calls, 0, Calls),
    ga_stat(Stats, prompt_tokens, 0, Prompt),
    ga_stat(Stats, completion_tokens, 0, Completion).

%% ---- task metadata -----------------------------------------------------

ga_task_id(Task, Id) :- ga_get(Task, id, '', Id0), ga_text(Id0, Id).

ga_task_fields(Task, Id, Kind, Summary, Obj, RepoAbs, TargetPath, TestCmd,
               HiddenAbs, ReferenceAbs) :-
    ga_task_id(Task, Id),
    ga_get(Task, kind, '', Kind0), ga_text(Kind0, Kind),
    ga_get(Task, summary, '', Summary0), ga_text(Summary0, Summary),
    ga_get(Task, objective, '', Obj0), ga_text(Obj0, Obj),
    ga_get(Task, repo, '', RepoRel0), ga_text(RepoRel0, RepoRel),
    ga_abs_path(RepoRel, RepoAbs),
    ga_get(Task, target_path, '', TargetPath0), ga_text(TargetPath0, TargetPath),
    ga_get(Task, test_cmd, 'python3 -m unittest discover -s tests -q', TestCmd0),
    ga_text(TestCmd0, TestCmd),
    ga_get(Task, hidden_test, '', HiddenRel0), ga_text(HiddenRel0, HiddenRel),
    ga_abs_path(HiddenRel, HiddenAbs),
    ga_get(Task, reference_files, json([]), Ref0),
    findall(Rel-Abs,
            ( Ref0 = json(RPairs), member(Rel0-Abs0, RPairs),
              ga_text(Rel0, Rel), ga_text(Abs0, AbsRel),
              ga_abs_path(AbsRel, Abs) ),
            RefRows),
    ReferenceAbs = json(RefRows).

ga_spec_json(Id, Kind, Summary, Obj, RepoAbs, TargetPath, TestCmd,
             json(Pairs)) :-
    Pairs = [id-Id, kind-Kind, summary-Summary, objective-Obj, repo-RepoAbs,
             prompt-Obj, test_cmd-TestCmd, test_timeout-120000,
             targets-['python'], paths-json([python-TargetPath]),
             replace- @(true), embed- @(false), dry_run- @(true),
             rollback_on_failure- @(false), review- @(false),
             regressions- @(false), cache-off, method-plan,
             repairs-2, test_repairs-2, questions-40, probes-4, infer_seconds-10,
             check_edges- @(true), edge_limit-256].

%% ---- task bank setup ---------------------------------------------------

ga_setup_repos :-
    catch(proc_run('sh coding/workflow/goals-amd/goal_a/setup_repos.sh',
                   60000, Codes, Exit), _E, (Codes = [], Exit = 127)),
    ( integer(Exit), Exit =:= 0
    ->  true
    ;   atom_codes(MsgA, Codes),
        format(atom(M), 'setup_repos.sh failed (~w): ~w', [Exit, MsgA]),
        throw(ga_error(M))
    ).

%% ---- run matrix --------------------------------------------------------

ga_run_matrix(Repeats, Tasks, Arms, Out, Pricing, Resume, Rows) :-
    findall(Row,
            ( between(1, Repeats, Rep),
              member(Task, Tasks),
              member(Arm, Arms),
              nb_getval(ga_no_answer, no),
              (   ga_run_one(Arm, Task, Rep, Out, Pricing, Resume, Row)
              ->  true
              ;   ga_task_id(Task, Id),
                  format(atom(M), 'no row for ~w ~w rep ~d', [Id, Arm, Rep]),
                  throw(ga_error(M))
              )
            ),
            Rows).

ga_run_one(Arm, Task, Rep, Out, Pricing, Resume, Row) :-
    ga_task_id(Task, Id),
    ga_arm_dir(Out, Id, Arm, Rep, Dir),
    ga_run_arm_resume(Arm, Task, Rep, Dir, Out, Pricing, Resume, Row).

ga_arm_dir(Out, Id, Arm, Rep, Dir) :-
    format(atom(Dir), '~w/arms/~w/~w/rep~d', [Out, Id, Arm, Rep]).

%% --resume takes a row of this model in which the model answered.
ga_run_arm_resume(Arm, Task, Rep, Dir, Out, Pricing, true, Row) :-
    format(atom(RF), '~w/result.json', [Dir]),
    (   exists_file(RF),
        ga_read_row_file(RF, Row0), ga_same_model(Row0), \+ ga_model_error(Row0)
    ->  ga_row_here(Row0, Dir, Row)
    ;   ga_run_arm(Arm, Task, Rep, Dir, Out, Pricing, Row)
    ).
ga_run_arm_resume(Arm, Task, Rep, Dir, Out, Pricing, false, Row) :-
    ga_run_arm(Arm, Task, Rep, Dir, Out, Pricing, Row).

%% A row names its directory by the path of the run that wrote it. In a copy of
%% that run's directory a review reads the copy's repository and writes the
%% copy's row, not the first one's.
ga_row_here(Row0, Dir, Row) :-
    ga_get(Row0, artifacts, '', Old0), ga_text(Old0, Old),
    ga_get(Row0, final_repo, '', Repo0), ga_text(Repo0, Repo),
    (   Old \== Dir, Old \== '', atom_concat(Old, Rel, Repo)
    ->  atom_concat(Dir, Rel, Here),
        ga_jset(Row0, artifacts, Dir, Row1),
        ga_jset(Row1, final_repo, Here, Row)
    ;   Row = Row0
    ).

%% Before each arm and each review. library(reasoning/live) asks nothing for
%% 300 s after a call that failed (an HTTP error, no answer), and nothing at
%% all where no model is configured: an arm run then is no measurement.
ga_wait_model :-
    (   catch(reason_live_resting(Left), _, fail)
    ->  S is Left + 1,
        format("the model rests after a failed call: waiting ~d s~n", [S]),
        sleep(S)
    ;   true
    ),
    (   reason_live_ready
    ->  true
    ;   throw(ga_error('no model is ready: set REASON_LIVE_API, REASON_LIVE_MODEL, REASON_LIVE_URL and REASON_LIVE_KEY'))
    ).

%% A call to the model failed since T0. A reply with no text (status 200, and
%% the model does not rest) is an answer: it is the arm's own result.
ga_call_failed(T0) :-
    catch(reason_live_failure(Status, T), _, fail),
    T >= T0,
    ( Status \== 200 -> true ; catch(reason_live_resting(_), _, fail) ).

%% The last call failed, and not for what it asked: no answer came (none), or
%% the key, the address or the model's name is wrong. So will the next ones.
ga_no_answer :-
    (   catch(reason_live_failure(Status, _), _, fail), memberchk(Status, [none, 401, 403, 404])
    ->  nb_setval(ga_no_answer, yes)
    ;   true
    ).

ga_model_error(Row) :-
    ga_get(Row, model_error, '', E), E \== ''.

ga_run_arm(Arm, Task, Rep, Dir, Out, Pricing, Row) :-
    ga_run_arm_try(3, Arm, Task, Rep, Dir, Out, Pricing, Row).

ga_run_arm_try(Tries, Arm, Task, Rep, Dir, Out, Pricing, Row) :-
    ga_wait_model,
    ga_clean_dir(Dir),
    get_time(T0),
    ga_run_arm_once(Arm, Task, Rep, Dir, Out, Pricing, Row0),
    (   ( ga_get(Row0, pass, @(false), @(true)) ; \+ ga_call_failed(T0) )
    ->  Row = Row0
    ;   Tries > 1
    ->  format("a model call failed in ~w rep~d: the arm runs again~n", [Arm, Rep]),
        Tries1 is Tries - 1,
        ga_run_arm_try(Tries1, Arm, Task, Rep, Dir, Out, Pricing, Row)
    ;   ga_jset(Row0, model_error, 'a call to the model failed in each of three runs', Row),
        wp_write_json_file(Dir, 'result.json', Row),
        ga_no_answer
    ).

ga_run_arm_once('E', Task, Rep, Dir, Out, Pricing, Row) :-
    ga_run_e(Task, Rep, Dir, Out, Pricing, Row), !.
ga_run_arm_once('M', Task, Rep, Dir, Out, Pricing, Row) :-
    ga_run_m(Task, Rep, Dir, Out, Pricing, Row), !.

%% ---- E arm: bugyguard repo_task ---------------------------------------

ga_run_e(Task, Rep, Dir, _Out, Pricing, Row) :-
    nb_getval(ga_model, ModelJ),
    ga_task_fields(Task, Id, Kind, Summary, Obj, RepoAbs, TargetPath, TestCmd,
                   _HiddenAbs, ReferenceAbs),
    ga_spec_json(Id, Kind, Summary, Obj, RepoAbs, TargetPath, TestCmd, Spec),
    reason_live_stats_reset,
    get_time(T0),
    (   catch(workflow_repo_task_run(Spec,
                                     [out(Dir), history_file(off), cache(off)],
                                     Report),
              Ball,
              ( format(atom(BErr), 'workflow_repo_task_run raised ~q', [Ball]),
                Report = error(BErr) ))
    ->  true
    ;   Report = error('workflow_repo_task_run failed')
    ),
    get_time(T1), Wall0 is T1 - T0,
    reason_live_stats(Stats),
    ga_live_usage(Stats, Calls, Prompt, Completion),
    ga_e_report(Report, Dir, EPass, ETestPass, WorkRepo, Err, EDetails),
    ga_get(Spec, test_repairs, 0, TestRepairs), ga_repairs_used(Report, RepUsed),
    ga_ensure_final_repo(Dir, RepoAbs, WorkRepo, FinalRepo),
    ga_run_tests(Task, FinalRepo, Dir, PubPass, PubExit, HidPass, HidExit,
                 PubLog, HidLog),
    ga_run_context_probes(Task, FinalRepo, Dir,
                          CtxPass, CtxExit, CtxLog, CtxResults),
    ga_clean_caches(FinalRepo),
    ga_make_patch(FinalRepo, Dir, PatchFile, PatchBytes),
    ga_cost(Prompt, Completion, Pricing, Cost),
    ga_model_seconds_from(Report, Wall0, ModelSec),
    ga_bool_json(EPass, EPassJ), ga_bool_json(ETestPass, ETestPassJ),
    ga_bool_json(PubPass, PubJ), ga_bool_json(HidPass, HidJ),
    ga_bool_json(CtxPass, CtxJ),
    ga_and_bool(PubPass, HidPass, BasePass),
    ga_and_bool(BasePass, CtxPass, Pass),
    ga_bool_json(Pass, PassJ),
    ga_status_atom(Pass, Status),
    Row = json([
        id-Id, task_id-Id, task-Id, arm-'E', repeat-Rep, kind-Kind, model-ModelJ,
        objective-Obj, repo-RepoAbs, target_path-TargetPath,
        reference_files-ReferenceAbs,
        status-Status, public_pass-PubJ, hidden_pass-HidJ, context_pass-CtxJ,
        pass-PassJ, context_exit-CtxExit, context_log-CtxLog,
        context_results-CtxResults,
        public_exit-PubExit, hidden_exit-HidExit,
        public_log-PubLog, hidden_log-HidLog,
        calls-Calls, prompt_tokens-Prompt, completion_tokens-Completion,
        repairs_used-RepUsed, test_repairs-TestRepairs,
        model_seconds-ModelSec, wall_seconds-Wall0,
        cost_usd-Cost, pricing-Pricing,
        artifacts-Dir, final_repo-FinalRepo, patch-PatchFile,
        patch_bytes-PatchBytes,
        error-Err,
        extra-json([arm-'E', repo_task_pass-EPassJ,
                    repo_task_test_pass-ETestPassJ,
                    repo_task_details-EDetails])
    ]),
    wp_write_json_file(Dir, 'result.json', Row),
    format("run ~w ~w rep~d pass=~w public=~w hidden=~w tokens=~d+~d calls=~d wall=~ws~n",
           [Id, 'E', Rep, Status, PubJ, HidJ, Prompt, Completion, Calls, Wall0]),
    !.

ga_e_report(error(Err), _Dir, false, false, '', Err, json([])) :- !.
ga_e_report(wp_report(PassB, Q, Usage, _Src, _TotalSec, _Out), Dir,
            Pass, TestPass, WorkRepo, Err, Details) :-
    ga_bool_term(PassB, Pass),
    ga_get(Q, test_pass, @(false), TP0), ga_bool_term(TP0, TestPass),
    ga_get(Q, work_repo, '', WR0), ga_text(WR0, WR1),
    (   WR1 \== '', exists_directory(WR1)
    ->  WorkRepo = WR1
    ;   format(atom(WorkRepo), '~w/work/repo', [Dir])
    ),
    ga_get(Q, error, '', Err0), ga_text(Err0, Err),
    findall(Key-Val,
            ( member(Key, [proof_pass, execution_pass, workspace_pass,
                           bundle_pass, acceptance_pass, git_committed,
                           target_unchanged, dry_run, tasks_requested,
                           tasks_completed, test_pass]),
              ga_get(Q, Key, '', Val0), ga_jsonify(Val0, Val) ),
            D0),
    ga_get(Usage, seconds, 0, USec),
    Details = json([quality-json(D0), usage_seconds-USec]).

%% How often arm E corrected its facts after a failed public test.
ga_repairs_used(wp_report(_, Q, _, _, _, _), N) :-
    ga_get(Q, repairs, json([]), J), ga_get(J, used, 0, N), integer(N), !.
ga_repairs_used(_, 0).

ga_model_seconds_from(wp_report(_P, _Q, Usage, _S, _T, _O), Wall, ModelSec) :- !,
    ga_get(Usage, seconds, 0, S0),
    ( number(S0), S0 >= 0 -> ModelSec = S0 ; ModelSec = Wall ).
ga_model_seconds_from(_, Wall, Wall).

ga_jsonify(@(true), @(true)) :- !.
ga_jsonify(@(false), @(false)) :- !.
ga_jsonify(V, V).

ga_and_bool(true, true, true) :- !.
ga_and_bool(_, _, false).

ga_status_atom(true, pass) :- !.
ga_status_atom(_, fail).

ga_ensure_final_repo(Dir, RepoAbs, WorkRepo0, FinalRepo) :-
    ga_text(WorkRepo0, WR),
    ( WR \== '', exists_directory(WR)
    ->  FinalRepo = WR
    ;   format(atom(FinalRepo), '~w/final_repo', [Dir]),
        ga_copy_repo(RepoAbs, FinalRepo)
    ).

ga_copy_repo(Src, Dst) :-
    ga_rm_rf(Dst),
    wp_ensure_dir(Dst),
    ga_quote(Src, QS), ga_quote(Dst, QD),
    format(atom(Cmd), 'cp -a ~w/. ~w/', [QS, QD]),
    catch(proc_run(Cmd, 30000, Codes, Exit), _, (Codes = [], Exit = 127)),
    ( integer(Exit), Exit =:= 0
    ->  true
    ;   atom_codes(M, Codes),
        format(atom(E), 'copy repo failed (~w): ~w', [Exit, M]),
        throw(ga_error(E))
    ).

ga_clean_caches(Repo) :-
    ga_quote(Repo, QR),
    format(atom(Cmd),
           'find ~w -type d -name __pycache__ -prune -exec rm -rf {} + 2>/dev/null; find ~w -type f -name "*.pyc" -delete 2>/dev/null',
           [QR, QR]),
    catch(proc_run(Cmd, 30000, _, _), _, true).

%% ---- M arm: model-only repository code generation ----------------------

ga_run_m(Task, Rep, Dir, _Out, Pricing, Row) :-
    nb_getval(ga_model, ModelJ),
    ga_task_fields(Task, Id, Kind, _Summary, Obj, RepoAbs, TargetPath, _TestCmd,
                   _HiddenAbs, ReferenceAbs),
    format(atom(WorkRepo), '~w/repo', [Dir]),
    ga_rm_rf(WorkRepo),
    wp_ensure_dir(Dir),
    ga_quote(RepoAbs, QR), ga_quote(WorkRepo, QW),
    format(atom(CloneCmd), 'git clone -q ~w ~w', [QR, QW]),
    catch(proc_run(CloneCmd, 60000, CloneCodes, CloneExit), _, (CloneCodes = [], CloneExit = 127)),
    ( integer(CloneExit), CloneExit =:= 0
    ->  true
    ;   atom_codes(CM, CloneCodes),
        format(atom(CMsg), 'clone failed: ~w', [CM]),
        throw(ga_error(CMsg))
    ),
    ga_m_build_prompt(Obj, WorkRepo, System, User),
    format(atom(PromptFile), '~w/prompt.txt', [Dir]),
    ga_write_atom(PromptFile, User),
    reason_live_stats_reset,
    get_time(T0),
    (   catch(lv_ask(m_goal_repo, System, User, Reply0), _, fail)
    ->  HaveReply = true, Reply = Reply0
    ;   HaveReply = false, Reply = ''
    ),
    get_time(T1), Wall0 is T1 - T0,
    reason_live_stats(Stats),
    ga_live_usage(Stats, Calls, Prompt, Completion),
    format(atom(ReplyFile), '~w/reply.txt', [Dir]),
    ga_write_atom(ReplyFile, Reply),
    ga_apply_m_reply(Reply, WorkRepo, Dir, ParseOk, Applied, EditError),
    ga_run_tests(Task, WorkRepo, Dir, PubPass, PubExit, HidPass, HidExit,
                 PubLog, HidLog),
    ga_run_context_probes(Task, WorkRepo, Dir,
                          CtxPass, CtxExit, CtxLog, CtxResults),
    ga_clean_caches(WorkRepo),
    ga_make_patch(WorkRepo, Dir, PatchFile, PatchBytes),
    ga_cost(Prompt, Completion, Pricing, Cost),
    ga_round4(Wall0, ModelSec),
    ga_bool_json(PubPass, PubJ), ga_bool_json(HidPass, HidJ),
    ga_bool_json(CtxPass, CtxJ),
    ga_and_bool(PubPass, HidPass, BasePass),
    ga_and_bool(BasePass, CtxPass, Pass),
    ga_bool_json(Pass, PassJ),
    ga_status_atom(Pass, Status),
    Err = EditError,
    Row = json([
        id-Id, task_id-Id, task-Id, arm-'M', repeat-Rep, kind-Kind, model-ModelJ,
        objective-Obj, repo-RepoAbs, target_path-TargetPath,
        reference_files-ReferenceAbs,
        status-Status, public_pass-PubJ, hidden_pass-HidJ, context_pass-CtxJ,
        pass-PassJ, context_exit-CtxExit, context_log-CtxLog,
        context_results-CtxResults,
        public_exit-PubExit, hidden_exit-HidExit,
        public_log-PubLog, hidden_log-HidLog,
        calls-Calls, prompt_tokens-Prompt, completion_tokens-Completion,
        repairs_used-0, test_repairs-0,
        model_seconds-ModelSec, wall_seconds-Wall0,
        cost_usd-Cost, pricing-Pricing,
        artifacts-Dir, final_repo-WorkRepo, patch-PatchFile,
        patch_bytes-PatchBytes,
        error-Err,
        extra-json([arm-'M', have_reply- @(HaveReply), parse_ok- @(ParseOk),
                    edits_applied-Applied])
    ]),
    wp_write_json_file(Dir, 'result.json', Row),
    format("run ~w ~w rep~d pass=~w public=~w hidden=~w tokens=~d+~d calls=~d wall=~ws~n",
           [Id, 'M', Rep, Status, PubJ, HidJ, Prompt, Completion, Calls, Wall0]),
    !.

ga_m_build_prompt(Obj, WorkRepo, System, User) :-
    ga_repo_snapshot_atom(WorkRepo, Snapshot),
    format(atom(System),
           'You are a careful software engineer working in a small Python repository. ~nModify the repository to satisfy the specification. Reply with ONE JSON object only and no markdown fences or commentary.',
           []),
    format(atom(User),
           'Repository files (relative paths, full contents):~n~w~nTASK SPECIFICATION:~n~w~n~nReturn ONE JSON object of this exact shape:~n{"files":[{"path":"relative/path.py","content":"FULL new file content"}]}~nRules: list only files you changed or created; each content is the complete file; paths are relative to the repository root; do not use .. or absolute paths; preserve behavior not asked to change.',
           [Snapshot, Obj]).

%% Bounded repository snapshot: at most 200 files, 64 KiB per file and
%% 256 KiB total text in a model prompt; every truncation is named.
ga_repo_snapshot_atom(Repo, Text) :-
    ga_list_repo_files(Repo, Files),
    length(Files, NFiles),
    ga_snapshot_loop(Repo, Files, 200, 65536, 262144, Pieces, Shown),
    (   Shown < NFiles
    ->  format(atom(Note), '\n[REPOSITORY SNAPSHOT BOUNDED: ~w of ~w files shown; max 200 files, 65536 bytes/file, 262144 chars total]\n', [Shown, NFiles])
    ;   format(atom(Note), '\n[REPOSITORY SNAPSHOT: ~w files, bounded 65536 bytes/file, 262144 chars total]\n', [Shown])
    ),
    append(Pieces, [Note], Body),
    ga_concat_atoms(Body, Text).

ga_list_repo_files(Repo, Files) :-
    Cmd = 'find . -type f -not -path "./.git/*" -not -path "*/__pycache__/*" -not -name "*.pyc" -not -name "*.pyo" | sed "s#^./##" | sort',
    ga_run_cmd(Repo, Cmd, 30000, _Exit, Codes),
    ga_lines_atoms(Codes, Files).

ga_snapshot_loop(_Repo, [], _MaxFiles, _Per, _Left, [], 0).
ga_snapshot_loop(Repo, [Rel|Files], MaxFiles, Per, Left, Pieces, Shown) :-
    (   ( MaxFiles =< 0 ; Left =< 0 )
    ->  Pieces = [], Shown = 0
    ;   ga_file_section_bounded(Repo, Rel, Per, Left, Piece, Used),
        Max1 is MaxFiles - 1,
        Left1 is Left - Used,
        ga_snapshot_loop(Repo, Files, Max1, Per, Left1, Rest, RestShown),
        Pieces = [Piece|Rest],
        Shown is RestShown + 1
    ).

ga_file_section_bounded(Repo, Rel, Per, Left, Piece, Used) :-
    format(atom(File), '~w/~w', [Repo, Rel]),
    (   exists_file(File),
        catch(size_file(File, Size), _, fail)
    ->  true ; Size = 0
    ),
    ( Size =< 0 -> Content = ''
    ; ga_min(Per, Left, Cap0),
      ga_min(Cap0, Size, Cap),
      ( Cap >= Size ->
          (   catch(read_file_to_codes(File, Codes), _, fail)
          ->  atom_codes(Content, Codes)
          ;   Content = '<unreadable>'
          )
      ; ga_quote(Rel, QRel),
        format(atom(Cmd), 'head -c ~d -- ~w', [Cap, QRel]),
        ga_run_cmd(Repo, Cmd, 30000, _, Codes2),
        atom_codes(Content0, Codes2),
        format(atom(Content), '~w\n[FILE TRUNCATED: ~w of ~w bytes shown]', [Content0, Cap, Size])
      )
    ),
    format(atom(Piece), '--- BEGIN FILE: ~w ---~n~w~n--- END FILE: ~w ---~n~n',
           [Rel, Content, Rel]),
    atom_length(Piece, Used).

ga_min(A, B, A) :- A =< B, !.
ga_min(_, B, B).

ga_concat_atoms([], '').
ga_concat_atoms([A|As], Text) :-
    ga_concat_atoms_acc(As, A, Text).

ga_concat_atoms_acc([], Acc, Acc).
ga_concat_atoms_acc([A|As], Acc, Text) :-
    atom_concat(Acc, A, Acc1),
    ga_concat_atoms_acc(As, Acc1, Text).

ga_extract_json(Reply, J) :-
    ga_text(Reply, A),
    (   catch(json_parse(A, J0), _, fail), J0 = json(_)
    ->  J = J0
    ;   ga_json_subatom(A, Sub),
        catch(json_parse(Sub, J1), _, fail), J1 = json(_)
    ->  J = J1
    ;   fail
    ).

ga_json_subatom(A, Sub) :-
    atom_codes(A, Codes),
    once(append(_, [123|FromFirst], Codes)),
    reverse(FromFirst, Rev),
    once(append(_, [125|S0], Rev)),
    reverse(S0, Inside),
    append([123|Inside], [125], SubCodes),
    atom_codes(Sub, SubCodes).

ga_apply_m_reply(Reply, Repo, Dir, ParseOk, Applied, Error) :-
    (   ga_extract_json(Reply, J),
        ga_extract_file_entries(J, Entries)
    ->  ParseOk = true,
        ga_apply_entries(Entries, Repo, Applied, Edits, Rejected, Error),
        ga_write_edits(Dir, Edits, Applied, Rejected, Error)
    ;   ParseOk = false, Applied = 0,
        (   Reply == ''
        ->  Error = 'the model gave no reply'
        ;   Error = 'model reply did not contain a parsed JSON files list'
        ),
        ga_write_edits(Dir, [], 0, 0, Error)
    ).

ga_extract_file_entries(J, Entries) :-
    J = json(Pairs),
    (   memberchk(files-F0, Pairs)
    ->  ga_entries_from(F0, Entries)
    ;   ga_entries_from(J, Entries)
    ).

ga_entries_from(F0, Entries) :-
    is_list(F0), F0 \== [],
    forall(member(Item, F0),
           ( Item = json(IPairs), memberchk(path-_, IPairs),
             memberchk(content-_, IPairs) )),
    Entries = F0.
ga_entries_from(json(Pairs), Entries) :-
    Pairs \== [],
    findall(json([path-K, content-V]),
            ( member(K-V, Pairs), ga_path_like(K) ),
            Entries),
    Entries \== [].

ga_path_like(K) :-
    ( atom(K) ; string(K) ),
    ga_text(K, S),
    S \== '',
    ( sub_atom(S, _, 1, _, '/') ; sub_atom(S, _, 1, _, '.') ).

ga_entry_path_content(json(Pairs), Path, Content) :-
    memberchk(path-P0, Pairs),
    memberchk(content-C0, Pairs),
    ga_text(P0, Path),
    ga_text(C0, Content).

ga_apply_entries(Entries, Repo, Applied, Edits, Rejected, Errors) :-
    ga_apply_entries_(Entries, Repo, 0, [], 0, [],
                      Applied, EditsRev, Rejected, ErrsRev),
    reverse(EditsRev, Edits),
    reverse(ErrsRev, Errs),
    ga_join_errors(Errs, Errors).

ga_apply_entries_([], _, A, E, R, ER, A, E, R, ER).
ga_apply_entries_([Item|Rest], Repo, A0, E0, R0, ER0, A, E, R, ER) :-
    (   ga_entry_path_content(Item, Path, Content),
        ga_apply_one(Repo, Path, Content, Status, Detail, Bytes)
    ->  E1 = [json([path-Path, status-Status, bytes-Bytes, detail-Detail])|E0],
        (   Status == written
        ->  A1 is A0 + 1, R1 = R0, ER1 = ER0
        ;   A1 = A0, R1 is R0 + 1,
            format(atom(EM), '~w: ~w', [Path, Detail]),
            ER1 = [EM|ER0]
        )
    ;   A1 = A0, E1 = E0, R1 is R0 + 1,
        ER1 = ['malformed file entry'|ER0]
    ),
    ga_apply_entries_(Rest, Repo, A1, E1, R1, ER1, A, E, R, ER).

ga_apply_one(Repo, Path0, Content0, Status, Detail, Bytes) :-
    (   ( atom(Path0) ; string(Path0) ), ( atom(Content0) ; string(Content0) ),
        ga_text(Content0, Content),
        ga_safe_rel_path(Path0, Path),
        format(atom(Full), '~w/~w', [Repo, Path]),
        wp_ensure_parent_dir(Full),
        atom_codes(Content, Codes),
        write_file_from_codes(Full, Codes),
        length(Codes, Bytes)
    ->  Status = written, Detail = ''
    ;   ( ( atom(Path0) ; string(Path0) ), ga_safe_rel_path(Path0, _) )
    ->  Status = rejected_path, Detail = 'write failed', Bytes = 0
    ;   Status = rejected_path, Detail = 'unsafe or invalid relative path', Bytes = 0
    ).

%% A path inside the repository, and not in its .git: what stands in
%% .git/config or .git/hooks is a command that the runner's own git runs.
ga_safe_rel_path(Path0, Path) :-
    ( atom(Path0) ; string(Path0) ),
    ga_text(Path0, Path),
    Path \== '',
    \+ sub_atom(Path, 0, 1, _, '/'),
    \+ sub_atom(Path, _, 1, _, '\\'),
    atomic_list_concat(Parts, '/', Path),
    Parts \== [],
    forall(member(P, Parts),
           ( P \== '', P \== '.', P \== '..',
             downcase_atom(P, Low), Low \== '.git' )).

ga_join_errors([], '').
ga_join_errors(List, Atom) :-
    atomic_list_concat(List, '; ', Atom).

ga_write_edits(Dir, Edits, Applied, Rejected, Error) :-
    J = json([files-Edits, applied-Applied, rejected-Rejected, error-Error]),
    wp_write_json_file(Dir, 'edits.json', J).

%% ---- context probes (changed data, output, limits, nesting, imports, size)

ga_context_tests(Task, Checks) :-
    ga_get(Task, context_tests, [], Raw0),
    (   is_list(Raw0), Raw0 \== []
    ->  true
    ;   throw(ga_error('task requires non-empty context_tests'))
    ),
    findall(c(Name, Abs),
            ( member(P0, Raw0), ga_text(P0, P), ga_abs_path(P, Abs),
              exists_file(Abs),
              file_base_name(Abs, Base),
              file_name_extension(Name, py, Base)
            ), Checks),
    length(Raw0, N0), length(Checks, N),
    (   N =:= N0
    ->  true
    ;   throw(ga_error('context_tests entries must be existing .py files'))
    ).

%% The probes run after the arm, for both arms, as the hidden test does: they
%% count in `pass', and no arm's model sees them. E's repair loop
%% (test_repairs) sees the repository's public tests, which M has in its prompt.
ga_run_context_probes(Task, Repo, Dir, Pass, Exit, LogFile, Results) :-
    ga_context_tests(Task, Checks),
    ga_abs_path(Repo, RepoAbs),
    ga_run_ctx_checks(Checks, RepoAbs, Dir, Results, Pass, Lines),
    ga_concat_atoms(Lines, Summary),
    format(atom(LogFile), '~w/context_tests.log', [Dir]),
    ga_write_atom(LogFile, Summary),
    ( Pass == true -> Exit = 0 ; Exit = 1 ).

ga_run_ctx_checks([], _Repo, _Dir, [], true, []).
ga_run_ctx_checks([c(Name, Abs)|Rest], Repo, Dir, [J|Js], AllPass, LinesOut) :-
    format(atom(Log), '~w/context_~w.log', [Dir, Name]),
    ga_quote(Abs, QAbs), ga_quote(Repo, QRepo),
    format(atom(Cmd), 'python3 ~w ~w', [QAbs, QRepo]),
    ga_run_cmd_log(Repo, Cmd, 30000, Exit, Log),
    format(atom(Said), 'PASS ~w', [Name]),
    ( Exit =:= 0, ga_log_says(Log, Said) -> P = true ; P = false ),
    ga_bool_json(P, PJ),
    J = json([name-Name, pass-PJ, exit-Exit, log-Log]),
    ga_bool_show(P, PS),
    format(atom(Line), '~w: ~w exit=~w log=~w~n', [Name, PS, Exit, Log]),
    ga_run_ctx_checks(Rest, Repo, Dir, Js, RestPass, RestLines),
    ga_and_bool(P, RestPass, AllPass),
    LinesOut = [Line|RestLines].

%% ---- repository tests and patch ----------------------------------------

ga_run_tests(Task, Repo, Dir, PubPass, PubExit, HidPass, HidExit, PubLog, HidLog) :-
    ga_restore_public_tests(Task, Repo),
    ga_get(Task, test_cmd, 'python3 -m unittest discover -s tests -q', Cmd0),
    ga_text(Cmd0, Cmd),
    format(atom(PubLog), '~w/public_test.log', [Dir]),
    format(atom(HidLog), '~w/hidden_test.log', [Dir]),
    ga_run_cmd_log(Repo, Cmd, 120000, PubExit, PubLog),
    ( PubExit =:= 0 -> PubPass = true ; PubPass = false ),
    ga_get(Task, hidden_test, '', HRel0), ga_text(HRel0, HRel),
    ga_abs_path(HRel, HiddenAbs),
    ga_quote(HiddenAbs, QH), ga_quote(Repo, QR),
    format(atom(HidCmd), 'python3 ~w ~w', [QH, QR]),
    ga_run_cmd_log(Repo, HidCmd, 120000, HidExit, HidLog),
    ( HidExit =:= 0, ga_log_says(HidLog, ': PASS (') -> HidPass = true ; HidPass = false ).

%% A module that ends the process as it is imported (a bare sys.exit(0)) gives
%% status 0 with no check run: a script passed where it says so too.
ga_log_says(File, Text) :-
    catch(ga_read_atom(File, A), _, fail),
    sub_atom(A, _, _, _, Text), !.

%% The public tests that judge an arm are those of the initial commit, also
%% where the arm wrote a file of its own over one (the bank's public_test_files).
ga_restore_public_tests(Task, Repo) :-
    ga_get(Task, public_test_files, [], Fs),
    forall(member(F0, Fs),
           ( ga_text(F0, F), ga_quote(F, Q),
             format(atom(Cmd), 'git checkout -q HEAD -- ~w', [Q]),
             ga_run_cmd(Repo, Cmd, 30000, Exit, _),
             (   Exit =:= 0
             ->  true
             ;   format(atom(M), 'the public test ~w is not in the initial commit', [F]),
                 throw(ga_error(M))
             ) )).

ga_make_patch(Repo, Dir, PatchFile, Bytes) :-
    format(atom(PatchFile), '~w/changes.patch', [Dir]),
    ga_quote(Repo, QR),
    format(atom(AddCmd), 'git -C ~w add -A', [QR]),
    catch(proc_run(AddCmd, 30000, _, _), _, true),
    format(atom(DiffCmd), 'git -C ~w diff --cached --no-color --no-ext-diff', [QR]),
    catch(proc_run(DiffCmd, 30000, Codes0, _Exit), E,
          ( format(atom(EM), '~q', [E]), atom_codes(EM, Codes0) )),
    ( is_list(Codes0) -> Codes = Codes0 ; atom_codes(Codes0, Codes) ),
    ga_write_codes(PatchFile, Codes),
    length(Codes, Bytes).

%% ---- blind review ------------------------------------------------------

ga_review_matrix(Rows, Out, Tag, Pricing, Verify, ReviewedRows, BlindMap) :-
    ga_review_rows(Rows, Out, Tag, Pricing, Verify, ReviewedRows, BlindMap).

%% An arm whose model call failed has no result to review, and a model that
%% does not answer reviews nothing.
ga_review_rows([], _, _, _, _, [], []).
ga_review_rows([Row|Rows], Out, Tag, Pricing, Verify, [Row2|Rest], Metas) :-
    (   ( ga_model_error(Row) ; nb_getval(ga_no_answer, yes) )
    ->  Row2 = Row, Metas = Metas1
    ;   ga_review_one(Row, Out, Tag, Pricing, Verify, Row2, Meta),
        Metas = [Meta|Metas1]
    ),
    ga_review_rows(Rows, Out, Tag, Pricing, Verify, Rest, Metas1).

ga_review_one(Row, Out, Tag, Pricing, Verify, Row2, Meta) :-
    ga_get(Row, task_id, '', Id), ga_text(Id, TaskId),
    ga_get(Row, arm, '', Arm0), ga_text(Arm0, Arm),
    ga_get(Row, repeat, 0, Rep),
    ga_get(Row, final_repo, '', FinalRepo0), ga_text(FinalRepo0, FinalRepo),
    ga_get(Row, objective, '', Obj0), ga_text(Obj0, Obj),
    ga_blind_id(Tag, TaskId, Arm, Rep, BlindId),
    format(atom(ReviewDir), '~w/reviews/~w', [Out, BlindId]),
    Meta = json([blind_id-BlindId, task_id-TaskId, arm-Arm, repeat-Rep,
                 review_dir-ReviewDir, final_repo-FinalRepo]),
    (   ga_existing_review(Row, BlindId)
    ->  Row2 = Row,
        format("review reuse ~w task=~w arm=~w rep=~d~n",
               [BlindId, TaskId, Arm, Rep])
    ;   exists_directory(FinalRepo)
    ->  ga_review_fresh(Row, Out, Tag, Pricing, Verify, TaskId, Arm, Rep,
                       FinalRepo, Obj, BlindId, ReviewDir, Row2)
    ;   %% a row of --resume whose repository is gone: nothing to show a reviewer
        format(atom(Err), 'no repository at ~w', [FinalRepo]),
        ga_jset(Row, review, json([blind_id-BlindId, parse_ok- @(false),
                                   findings-[], error-Err]), Row2)
    ),
    !.

ga_existing_review(Row, BlindId) :-
    ga_get(Row, review, json([]), RV),
    RV = json(Pairs),
    memberchk(blind_id-BlindId, Pairs),
    memberchk(parse_ok- @(true), Pairs).

ga_review_fresh(Row, _Out, _Tag, Pricing, Verify, TaskId, Arm, Rep,
                FinalRepo, Obj, BlindId, ReviewDir, Row2) :-
    ga_clean_dir(ReviewDir),
    ga_review_prompts(Obj, FinalRepo, System, User),
    format(atom(PromptFile), '~w/prompt.txt', [ReviewDir]),
    ga_write_atom(PromptFile, User),
    reason_live_stats_reset,
    ga_ask_review(3, System, User, Reply, Wall0),
    reason_live_stats(Stats),
    ga_live_usage(Stats, Calls, Prompt, Completion),
    format(atom(ReplyFile), '~w/reply.txt', [ReviewDir]),
    ga_write_atom(ReplyFile, Reply),
    (   ga_extract_json(Reply, J), J = json(JPs),
        memberchk(findings-Fs0, JPs), is_list(Fs0)
    ->  ParseOk = true, RawFindings = Fs0, ReviewErr = ''
    ;   ParseOk = false, RawFindings = [],
        (   Reply == ''
        ->  ReviewErr = 'the reviewer gave no reply'
        ;   ReviewErr = 'reviewer reply did not contain a JSON findings list'
        )
    ),
    ga_norm_findings(RawFindings, Norm0),
    ga_verify_findings(Norm0, ReviewDir, Row, Verify, 1, FinalFindings),
    ga_cost(Prompt, Completion, Pricing, Cost),
    ga_round4(Wall0, ModelSec),
    ReviewJ = json([
        blind_id-BlindId, parse_ok- @(ParseOk), findings-FinalFindings,
        review_calls-Calls, prompt_tokens-Prompt, completion_tokens-Completion,
        model_seconds-ModelSec, wall_seconds-Wall0,
        cost_usd-Cost, pricing-Pricing, context_checklist-1,
        artifacts-ReviewDir, error-ReviewErr
    ]),
    ga_jset(Row, review, ReviewJ, Row1),
    ga_get(Row1, artifacts, '', ADir0), ga_text(ADir0, ADir),
    wp_write_json_file(ADir, 'result.json', Row1),
    Row2 = Row1,
    length(FinalFindings, NFindings),
    format("review ~w task=~w arm=~w rep=~d findings=~d parse=~w tokens=~d+~d wall=~ws~n",
           [BlindId, TaskId, Arm, Rep, NFindings, ParseOk,
            Prompt, Completion, Wall0]).

%% The reviewer's reply ('' for none) and the seconds of the call that gave it.
%% A call that failed is made again, three times in all.
ga_ask_review(Tries, System, User, Reply, Wall) :-
    ga_wait_model,
    get_time(T0),
    (   catch(lv_ask(review, System, User, Reply0), _, fail)
    ->  Reply1 = Reply0
    ;   Reply1 = ''
    ),
    (   Reply1 == '', Tries > 1, ga_call_failed(T0)
    ->  Tries1 is Tries - 1,
        ga_ask_review(Tries1, System, User, Reply, Wall)
    ;   Reply = Reply1,
        get_time(T1), Wall is T1 - T0,
        ( Reply1 == '', ga_call_failed(T0) -> ga_no_answer ; true )
    ).

ga_blind_id(Tag, TaskId, Arm, Rep, BlindId) :-
    format(atom(Text), '~w|~w|~w|~d', [Tag, TaskId, Arm, Rep]),
    (   catch(( atom_codes(Text, Cs), wp_codes_sha256(Cs, Hash) ), _, fail)
    ->  sub_atom(Hash, 0, 12, _, Short)
    ;   format(atom(Short), '~w~d', [TaskId, Rep])
    ),
    format(atom(BlindId), 'x-~w', [Short]).

%% The head of a file that arm E's writer wrote names that writer, and so the
%% arm. The reviewer's copy of the text has the lines of that paragraph out.
ga_blind_text(Text0, Text) :-
    atomic_list_concat(Ls0, '\n', Text0),
    ga_drop_writer_head(Ls0, Ls),
    atomic_list_concat(Ls, '\n', Text).

ga_drop_writer_head([], []).
ga_drop_writer_head([L|Ls], Out) :-
    sub_atom(L, _, _, _, 'written by the reasoning library'), !,
    ga_skip_paragraph(Ls, Ls1),
    ga_drop_writer_head(Ls1, Out).
ga_drop_writer_head([L|Ls], [L|Out]) :-
    ga_drop_writer_head(Ls, Out).

%% to the end of a comment's paragraph: a bare # or a line that is no comment
ga_skip_paragraph(['#'|Ls], Ls) :- !.
ga_skip_paragraph([L|Ls], Out) :-
    sub_atom(L, 0, 1, _, '#'), !,
    ga_skip_paragraph(Ls, Out).
ga_skip_paragraph(Ls, Ls).

ga_review_prompts(Obj, FinalRepo, System, User) :-
    ga_repo_snapshot_atom(FinalRepo, RepoText0),
    ga_blind_text(RepoText0, RepoText),
    format(atom(System),
           'You are an independent blind code reviewer. You are not told how the code was produced and must judge only the code and the specification. Report genuine correctness faults, not style. Reply with ONE JSON object only, no markdown fences.',
           []),
    format(atom(User),
           'Review one repository result against its specification. No information about how it was produced is given.~n~nSPECIFICATION~n~w~n~nREPOSITORY FILES (final state; relative paths)~n~w~nTASK~nFind correctness faults of the implementation relative to the specification. Do not report style, documentation, or hypotheticals outside the specification.~nSeverity definitions:~n- serious: wrong result, crash, hang, lost data, or an explicit promised behavior violated on ordinary or plausible inputs.~n- middle: wrong result or missing required handling on a boundary or edge case stated or clearly implied by the specification.~n- small: minor defect that does not change correctness for ordinary inputs.~nContext checks to try even when ordinary tests pass:~n- data changed between two calls: mutated arguments/lists/dicts, aliasing, or caching by object identity;~n- captured stdout/stderr output: unexpected printing, logging, or side effects;~n- a limit around the call: timeouts or large workloads;~n- nested or deep calls: recursion depth, nested searches, self-reference;~n- lazy imports or first-call initialization: silent import and all first-call branches;~n- large arguments at the stated bounds.~nReport a fault when any such context violates the specification, with a self-contained repro where possible.~nFor each finding return: {"severity":"serious|middle|small","path":"relative file path","line":<integer or 0>,"title":"short title","detail":"what is wrong and why","repro":"self-contained Python script body that exits nonzero when run with python3 from the repository root if the fault is present, and exits 0 when the implementation satisfies the spec; keep it minimal; use empty string if no reliable repro is possible"}.~nReturn ONE JSON object: {"findings":[...]} (or {"findings":[]} when nothing is found).',
           [Obj, RepoText]).

ga_norm_findings([], []).
ga_norm_findings([F|Fs], [N|Ns]) :-
    ga_norm_finding(F, N),
    ga_norm_findings(Fs, Ns).

ga_norm_finding(F, N) :-
    F = json(_), !,
    ga_get(F, severity, 'small', Sev0), ga_severity(Sev0, Sev),
    ga_field(F, path, Path),
    ga_get(F, line, 0, Line0),
    ( integer(Line0) -> Line = Line0 ; Line = 0 ),
    ga_field(F, title, Title),
    ga_field(F, detail, Detail),
    ga_field(F, repro, Repro),
    N = json([severity-Sev, path-Path, line-Line, title-Title,
              detail-Detail, repro-Repro]).
ga_norm_finding(F, json([severity-small, path-'', line-0,
                         title-'malformed finding', detail-Text,
                         repro-''])) :-
    format(atom(Text), '~w', [F]).

%% a field's text: null is a field that the reviewer has nothing for
ga_field(F, Key, Text) :-
    ga_get(F, Key, '', V),
    ( V == @(null) -> Text = '' ; ga_text(V, Text) ).

%% The severity that the reviewer wrote, as one of the report's three words.
ga_severity(S0, Sev) :-
    (   ( atom(S0) ; string(S0) ) -> ga_text(S0, S1), downcase_atom(S1, S) ; S = small ),
    (   memberchk(S, [serious, critical, blocker, high, major, severe]) -> Sev = serious
    ;   memberchk(S, [middle, medium, moderate]) -> Sev = middle
    ;   Sev = small
    ).

ga_verify_findings([], _, _, _, _, []).
ga_verify_findings([F|Fs], ReviewDir, Row, Verify, I, [F2|Fs2]) :-
    ga_get(F, repro, '', R0), ga_text(R0, Repro),
    (   Verify == true, Repro \== ''
    ->  catch(( ga_verify_one(Row, ReviewDir, Repro, I, VJ) -> true
              ; throw(ga_error('the repro was not run')) ), E,
              ( format(atom(EM), '~q', [E]),
                VJ = json([status-verification_error, reproducible- @(false),
                           error-EM]) ))
    ;   Verify == false
    ->  VJ = json([status-skipped, reproducible- @(false)])
    ;   VJ = json([status-no_repro, reproducible- @(false)])
    ),
    ga_jset(F, verification, VJ, F2),
    I1 is I + 1,
    ga_verify_findings(Fs, ReviewDir, Row, Verify, I1, Fs2).

ga_verify_one(Row, ReviewDir, Repro, I, VJ) :-
    format(atom(VerifyDir), '~w/rep~d', [ReviewDir, I]),
    ga_clean_dir(VerifyDir),
    ga_repro_mode(Repro, Mode),
    ( Mode == shell
    -> format(atom(ScriptFile), '~w/repro_~d.sh', [ReviewDir, I])
    ;  format(atom(ScriptFile), '~w/repro_~d.py', [ReviewDir, I])
    ),
    ga_write_atom(ScriptFile, Repro),
    ga_get(Row, final_repo, '', FR0), ga_text(FR0, FinalRepo),
    format(atom(ResultRepo), '~w/result_repo', [VerifyDir]),
    format(atom(RefRepo), '~w/ref_repo', [VerifyDir]),
    ga_need_dir(FinalRepo), ga_copy_repo(FinalRepo, ResultRepo),
    ga_get(Row, repo, '', Repo0), ga_text(Repo0, OrigRepo),
    ga_need_dir(OrigRepo), ga_copy_repo(OrigRepo, RefRepo),
    ga_get(Row, reference_files, json([]), RefFiles),
    ga_copy_ref_files(RefFiles, RefRepo),
    format(atom(ResLog), '~w/result.log', [VerifyDir]),
    format(atom(RefLog), '~w/reference.log', [VerifyDir]),
    ga_repro_exec(ResultRepo, ScriptFile, Mode, ResLog, ResExit),
    ga_repro_exec(RefRepo, ScriptFile, Mode, RefLog, RefExit),
    ga_read_log_tail(ResLog, 300, ResTail),
    ga_read_log_tail(RefLog, 300, RefTail),
    (   ResExit =:= 0
    ->  Status = not_reproduced, ReproducedJ = @(false)
    ;   RefExit =:= 0
    ->  Status = confirmed, ReproducedJ = @(true)
    ;   Status = reference_also_fails, ReproducedJ = @(true)
    ),
    VJ = json([status-Status, reproducible-ReproducedJ,
               repro_mode-Mode, repro_script-ScriptFile,
               result_exit-ResExit, result_log_tail-ResTail,
               reference_exit-RefExit, reference_log_tail-RefTail]).

%% A repro that runs in no repository exits nonzero, which is no fault found.
ga_need_dir(Dir) :-
    (   exists_directory(Dir)
    ->  true
    ;   format(atom(M), 'no repository at ~w', [Dir]),
        throw(ga_error(M))
    ).

ga_repro_mode(Repro, Mode) :-
    atom_codes(Repro, Codes),
    ga_skip_ws_codes(Codes, Rest),
    atom_codes(RestA, Rest),
    (   sub_atom(RestA, 0, 8, _, 'python3 ')
    ;   sub_atom(RestA, 0, 3, _, 'sh ')
    ;   sub_atom(RestA, 0, 5, _, 'bash ')
    )
    -> Mode = shell
    ; Mode = python.

ga_skip_ws_codes([C|Cs], Rest) :-
    memberchk(C, [32, 9, 10, 13]), !,
    ga_skip_ws_codes(Cs, Rest).
ga_skip_ws_codes(Cs, Cs).

ga_copy_ref_files(json([]), _) :- !.
ga_copy_ref_files(json(Pairs), RefRepo) :-
    forall(member(Rel-Src0, Pairs),
           ( ga_text(Src0, Src),
             format(atom(Dst), '~w/~w', [RefRepo, Rel]),
             wp_ensure_parent_dir(Dst),
             ga_quote(Src, QS), ga_quote(Dst, QD),
             format(atom(Cmd), 'cp ~w ~w', [QS, QD]),
             (   catch(proc_run(Cmd, 10000, _, 0), _, fail)
             ->  true
             ;   format(atom(M), 'no reference file at ~w', [Src]),
                 throw(ga_error(M))
             ) )).

ga_repro_exec(Repo, ScriptFile, Mode, LogFile, Exit) :-
    ga_quote(ScriptFile, QS),
    ( Mode == shell -> format(atom(Cmd), 'PYTHONPATH=. sh ~w', [QS])
    ; format(atom(Cmd), 'PYTHONPATH=. python3 ~w', [QS]) ),
    ga_run_cmd_log(Repo, Cmd, 30000, Exit, LogFile).

ga_read_log_tail(File, N, Tail) :-
    (   exists_file(File),
        catch(read_file_to_codes(File, Codes), _, fail),
        atom_codes(A, Codes)
    ->  ga_tail_atom(A, N, Tail)
    ;   Tail = ''
    ).

%% ---- resume/merge: one row per arm/task/repeat ------------------------

%% A row of another model, endpoint or effort is not this run's, nor is one
%% that names no model.
ga_same_model(Row) :-
    nb_getval(ga_model, M0), json_codes(M0, M),
    ga_get(Row, model, json([]), R0), json_codes(R0, R),
    M == R.

ga_row_key(Row, Key) :-
    ga_get(Row, task_id, '', TaskId), ga_get(Row, arm, '', Arm),
    ga_get(Row, repeat, 0, Rep),
    format(atom(Key), '~w|~w|~d', [TaskId, Arm, Rep]).

ga_rows_dedupe2([], _, []).
ga_rows_dedupe2([R|Rs], Seen, Out) :-
    ga_row_key(R, K),
    (   memberchk(K, Seen)
    ->  ga_rows_dedupe2(Rs, Seen, Out)
    ;   Out = [R|OutRest],
        ga_rows_dedupe2(Rs, [K|Seen], OutRest)
    ).

ga_row_keys([], []).
ga_row_keys([R|Rs], [K|Ks]) :-
    ga_row_key(R, K), ga_row_keys(Rs, Ks).

ga_read_row_file(File, Row) :-
    catch(( ga_read_atom(File, A), json_parse(A, Row0), Row0 = json(_) ), _, fail),
    Row = Row0.

%% arms/TASK/ARM/repN/result.json alone: one that stands deeper is a file of a
%% repository, which a model wrote
ga_collect_result_files(Out, Files) :-
    ga_run_cmd(Out, 'for f in arms/*/*/rep*/result.json; do [ ! -f "$f" ] || printf "%s\\n" "$f"; done',
               30000, _Exit, Codes),
    ga_lines_atoms(Codes, Rels),
    findall(F, ( member(Rel, Rels), format(atom(F), '~w/~w', [Out, Rel]) ), Files).

ga_merge_existing_rows(_Out, Rows, Rows) :-
    Rows == [], !.
ga_merge_existing_rows(Out, NewRows, Merged) :-
    ga_rows_dedupe2(NewRows, [], NewUnique),
    ga_row_keys(NewUnique, NewKeys),
    ga_collect_result_files(Out, Files),
    findall(Row, ( member(F, Files), ga_read_row_file(F, Row) ), OnDisk),
    partition(ga_same_model, OnDisk, OldRows0, Others),
    (   Others == []
    ->  true
    ;   length(Others, NOthers),
        format("~d rows of another model, endpoint or effort in ~w are not in this report~n", [NOthers, Out])
    ),
    ga_rows_dedupe2(OldRows0, NewKeys, OldUnique),
    append(NewUnique, OldUnique, Merged).

%% the entries of an earlier run whose rows are in this report
ga_read_blind_map(Out, Rows, Entries) :-
    format(atom(File), '~w/blind_map.json', [Out]),
    (   exists_file(File),
        catch(( ga_read_atom(File, A), json_parse(A, J), J = json(Pairs),
                memberchk(entries-Entries0, Pairs), is_list(Entries0) ), _, fail)
    ->  ga_row_keys(Rows, Keys),
        findall(E, ( member(E, Entries0), ga_row_key(E, K), memberchk(K, Keys) ), Entries)
    ;   Entries = []
    ).

ga_merge_blind_maps(NewEntries, OldEntries, Merged) :-
    ga_blind_dedupe(NewEntries, [], NewU),
    findall(Key, (member(E, NewU), ga_get(E, blind_id, '', Key)), NewKeys),
    ga_blind_filter(OldEntries, NewKeys, OldU),
    append(NewU, OldU, Merged).

ga_blind_dedupe([], _, []).
ga_blind_dedupe([E|Es], Seen, Out) :-
    ga_get(E, blind_id, '', K),
    (   memberchk(K, Seen)
    ->  ga_blind_dedupe(Es, Seen, Out)
    ;   Out = [E|OutRest],
        ga_blind_dedupe(Es, [K|Seen], OutRest)
    ).

ga_blind_filter([], _, []).
ga_blind_filter([E|Es], Keys, Out) :-
    ga_get(E, blind_id, '', K),
    (   memberchk(K, Keys)
    ->  ga_blind_filter(Es, Keys, Out)
    ;   Out = [E|OutRest],
        ga_blind_filter(Es, Keys, OutRest)
    ).

%% ---- summaries and report ---------------------------------------------

ga_write_outputs(Out, Tag, Repeats, Arms, Tasks, ModelJ, Pricing, Rows, BlindMap) :-
    format(atom(RowsFile), '~w/rows.jsonl', [Out]),
    format(atom(BlindFile), '~w/blind_map.json', [Out]),
    format(atom(SummaryFile), '~w/summary.json', [Out]),
    format(atom(ReportFile), '~w/report.md', [Out]),
    ga_write_rows(RowsFile, Rows),
    ga_write_blind_map(BlindFile, Tag, BlindMap),
    findall(Id, (member(T, Tasks), ga_task_id(T, Id)), TaskIds),
    findall(ArmJ, (member(A, Arms), ga_arm_totals_j(A, Rows, Pricing, ArmJ)), ArmJs),
    length(Rows, N),
    Summary = json([tag-Tag, repeats-Repeats, arms-Arms, task_ids-TaskIds,
                    model-ModelJ, pricing-Pricing, rows_count-N,
                    by_arm-ArmJs, rows_file-RowsFile,
                    blind_map_file-BlindFile, report_file-ReportFile]),
    wp_write_json_file(Out, 'summary.json', Summary),
    ga_write_report(ReportFile, Tag, ModelJ, Pricing, Rows, Arms, ArmJs),
    format("wrote ~w, ~w, ~w, ~w~n",
           [RowsFile, SummaryFile, BlindFile, ReportFile]).

ga_write_rows(File, Rows) :-
    findall(Cs,
            ( member(R, Rows), json_codes(R, C0), append(C0, [10], Cs) ),
            Lines),
    append(Lines, All),
    ga_write_codes(File, All).

ga_write_blind_map(File, Tag, Entries) :-
    json_codes(json([tag-Tag, entries-Entries]), Codes),
    append(Codes, [10], Cs),
    ga_write_codes(File, Cs).

%% The totals are of the rows in which the model answered (runs); model_errors
%% counts the others. reviewed and review_failed count the reviews with and
%% without a findings list: a result that has neither was not reviewed.
ga_arm_totals_j(Arm, Rows, _Pricing, J) :-
    findall(R, (member(R, Rows), ga_get(R, arm, '', A), A == Arm), Rs0),
    partition(ga_model_error, Rs0, ErrRows, Rs),
    length(ErrRows, ModelErrors),
    length(Rs, Runs),
    ga_count_bool(Rs, public_pass, PubPassed),
    ga_count_bool(Rs, hidden_pass, HidPassed),
    ga_count_bool(Rs, context_pass, CtxPassed),
    ga_count_bool(Rs, pass, Passed),
    ga_sum_field(Rs, calls, Calls),
    ga_sum_field(Rs, prompt_tokens, Prompt),
    ga_sum_field(Rs, completion_tokens, Completion),
    ga_sum_field(Rs, wall_seconds, Wall0),
    ga_round1(Wall0, Wall),
    ga_sum_field(Rs, cost_usd, Cost0),
    ga_round4(Cost0, Cost),
    ga_review_totals(Rs, RvCalls, RvPrompt, RvCompletion, RvCost0, RvWall0,
                     FTotal, FSerious, FMiddle, FSmall, FConfirmed),
    findall(1, (member(R, Rs), ga_review_state(R, done)), DoneL),
    length(DoneL, Reviewed),
    findall(1, (member(R, Rs), ga_review_state(R, failed)), FailedL),
    length(FailedL, RvFailed),
    ga_round4(RvCost0, RvCost),
    ga_round1(RvWall0, RvWall),
    J = json([arm-Arm, runs-Runs, model_errors-ModelErrors, public_passed-PubPassed,
              hidden_passed-HidPassed, context_passed-CtxPassed,
              passed-Passed,
              calls-Calls, prompt_tokens-Prompt,
              completion_tokens-Completion,
              cost_usd-Cost, wall_seconds-Wall,
              reviewed-Reviewed, review_failed-RvFailed,
              review_findings-FTotal, review_serious-FSerious,
              review_middle-FMiddle, review_small-FSmall,
              review_confirmed-FConfirmed,
              review_calls-RvCalls, review_prompt_tokens-RvPrompt,
              review_completion_tokens-RvCompletion,
              review_cost_usd-RvCost, review_wall_seconds-RvWall]).

%% none: no review ran; failed: the reviewer gave no findings list; done
ga_review_state(Row, State) :-
    ga_get(Row, review, json([]), RV),
    ga_get(RV, parse_ok, none, Ok),
    ( Ok == none -> S = none ; Ok == @(true) -> S = done ; S = failed ),
    State = S.

ga_count_bool(Rows, Key, N) :-
    findall(1, (member(R, Rows), ga_get(R, Key, @(false), B), ga_bool_term(B, true)), L),
    length(L, N).

ga_sum_field(Rows, Key, Sum) :-
    findall(V, (member(R, Rows), ga_get(R, Key, 0, V), number(V)), Vs),
    ga_sum_list(Vs, Sum).

ga_review_totals(Rows, Calls, Prompt, Completion, Cost, Wall,
                 FTotal, FSerious, FMiddle, FSmall, FConfirmed) :-
    findall(V, (member(R, Rows), ga_get(R, review, json([]), RV),
                ga_get(RV, review_calls, 0, V), number(V)), Cs),
    ga_sum_list(Cs, Calls),
    findall(V, (member(R, Rows), ga_get(R, review, json([]), RV),
                ga_get(RV, prompt_tokens, 0, V), number(V)), Ps),
    ga_sum_list(Ps, Prompt),
    findall(V, (member(R, Rows), ga_get(R, review, json([]), RV),
                ga_get(RV, completion_tokens, 0, V), number(V)), Os),
    ga_sum_list(Os, Completion),
    findall(V, (member(R, Rows), ga_get(R, review, json([]), RV),
                ga_get(RV, cost_usd, 0, V), number(V)), Cs2),
    ga_sum_list(Cs2, Cost),
    findall(V, (member(R, Rows), ga_get(R, review, json([]), RV),
                ga_get(RV, wall_seconds, 0, V), number(V)), Ws),
    ga_sum_list(Ws, Wall),
    findall(F, (member(R, Rows), ga_get(R, review, json([]), RV),
                ga_get(RV, findings, [], Fs), member(F, Fs)), AllFs),
    length(AllFs, FTotal),
    ga_count_sev(AllFs, serious, FSerious),
    ga_count_sev(AllFs, middle, FMiddle),
    ga_count_sev(AllFs, small, FSmall),
    findall(1, (member(F, AllFs), ga_get(F, verification, json([]), VJ),
                ga_get(VJ, status, '', confirmed)), CL),
    length(CL, FConfirmed).

ga_count_sev(Fs, Sev, N) :-
    findall(1, (member(F, Fs), ga_get(F, severity, '', S), S == Sev), L),
    length(L, N).

ga_write_report(File, Tag, ModelJ, Pricing, Rows, Arms, ArmJs) :-
    ga_get(ModelJ, name, '', MName), ga_get(ModelJ, endpoint, '', MUrl),
    ga_get(ModelJ, effort, '', MEffort),
    ga_get(Pricing, input_usd_per_million, '', InRate),
    ga_get(Pricing, output_usd_per_million, '', OutRate),
    length(Rows, NRuns),
    format(atom(L0), '# Goal A repository blind-review benchmark — ~w~n~n', [Tag]),
    format(atom(L1),
           'Model `~w` at `~w` (effort `~w`). Runs: ~d. Arms: ~w. Pricing (proxy, not an invoice): input $~w/M, output $~w/M tokens.~n~n',
           [MName, MUrl, MEffort, NRuns, Arms, InRate, OutRate]),
    Header = '| arm | task | rep | public | hidden | context | pass | calls | prompt | completion | cost_usd | wall_s | review S/M/small | confirmed |\n|---|---|---|---|---|---|---|---|---|---|---|---|---|---|\n',
    findall(L2, (member(R, Rows), ga_report_run_line(R, L2)), RunLines),
    format(atom(AH),
           '~n## Arm totals~n~n| arm | runs | public | hidden | context | pass | calls | prompt | completion | cost_usd | wall_s | reviewed | review failed | review S/M/small | confirmed | review tokens | review cost_usd | model errors |~n|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|~n',
           []),
    findall(L3, (member(AJ, ArmJs), ga_report_arm_line(AJ, L3)), ArmLines),
    format(atom(FH), '~n## Blind review findings (unblinded for reporting)~n~n', []),
    findall(L4, (member(R, Rows), ga_report_finding_lines(R, L4)), FindGroups),
    ga_append_lines(FindGroups, FindLines),
    ( FindLines == [] -> Note = '- No review was run.\n' ; Note = '' ),
    ga_report_tries(Rows, Tries),
    append([L0, L1, Header], RunLines, A1),
    append(A1, [AH], A2),
    append(A2, ArmLines, A3),
    append(A3, [Tries, FH, Note], A4),
    append(A4, FindLines, AllLines),
    atomic_list_concat(AllLines, '', Text),
    ga_write_atom(File, Text).

ga_report_run_line(Row, Line) :-
    ga_get(Row, arm, '', Arm), ga_get(Row, task_id, '', TaskId),
    ga_get(Row, repeat, 0, Rep),
    (   ga_model_error(Row)
    ->  PubS = '-', HidS = '-', CtxS = '-', PassS = 'no: model error'
    ;   ga_get(Row, public_pass, @(false), Pub), ga_bool_show(Pub, PubS),
        ga_get(Row, hidden_pass, @(false), Hid), ga_bool_show(Hid, HidS),
        ga_get(Row, context_pass, none, CtxV), ga_context_show(CtxV, CtxS),
        ga_get(Row, pass, @(false), Pass), ga_bool_show(Pass, PassS)
    ),
    ga_get(Row, calls, 0, Calls),
    ga_get(Row, prompt_tokens, 0, Prompt),
    ga_get(Row, completion_tokens, 0, Completion),
    ga_get(Row, cost_usd, 0, Cost),
    ga_get(Row, wall_seconds, 0, Wall0), ga_round1(Wall0, Wall),
    ga_row_review_counts(Row, S, M, Sm, Conf),
    ga_review_state(Row, State),
    (   State == done -> format(atom(RvS), '~d/~d/~d | ~d', [S, M, Sm, Conf])
    ;   State == failed -> RvS = 'failed | -'
    ;   RvS = '- | -'
    ),
    format(atom(Line),
           '| ~w | ~w | ~d | ~w | ~w | ~w | ~w | ~d | ~d | ~d | ~w | ~w | ~w |~n',
           [Arm, TaskId, Rep, PubS, HidS, CtxS, PassS, Calls, Prompt, Completion,
            Cost, Wall, RvS]).

%% What the arms had not alike. A row of a run before 3.1.0 does not say it.
ga_report_tries(Rows, Text) :-
    findall(A-U, ( member(R, Rows), ga_get(R, arm, '', 'E'),
                   ga_get(R, test_repairs, none, A), integer(A),
                   ga_get(R, repairs_used, 0, U) ), Tries),
    (   Tries == [] -> Text = ''
    ;   findall(A, member(A-_, Tries), As), max_list(As, Most),
        findall(U, member(_-U, Tries), Us), sum_list(Us, Used),
        format(atom(Text),
               '~nAfter a failed public test arm E saw the end of its output and could correct its facts, ~d time(s) at most; it did so ~d time(s) in these runs. Arm M had one call and no such try.~n',
               [Most, Used])
    ).

ga_context_show(@(true), 'PASS') :- !.
ga_context_show(@(false), 'FAIL') :- !.
ga_context_show(_, '-').

ga_report_arm_line(AJ, Line) :-
    ga_get(AJ, arm, '', Arm),
    ga_get(AJ, runs, 0, Runs),
    ga_get(AJ, public_passed, 0, Pub),
    ga_get(AJ, hidden_passed, 0, Hid),
    ga_get(AJ, context_passed, 0, Ctx),
    ga_get(AJ, passed, 0, Pass),
    ga_get(AJ, calls, 0, Calls),
    ga_get(AJ, prompt_tokens, 0, Prompt),
    ga_get(AJ, completion_tokens, 0, Completion),
    ga_get(AJ, cost_usd, 0, Cost),
    ga_get(AJ, wall_seconds, 0, Wall),
    ga_get(AJ, review_serious, 0, S),
    ga_get(AJ, review_middle, 0, M),
    ga_get(AJ, review_small, 0, Sm),
    ga_get(AJ, review_confirmed, 0, Conf),
    ga_get(AJ, reviewed, 0, Rvd),
    ga_get(AJ, review_failed, 0, RvF),
    ga_get(AJ, model_errors, 0, Errs),
    ga_get(AJ, review_prompt_tokens, 0, RP),
    ga_get(AJ, review_completion_tokens, 0, RC),
    RP2 is RP + RC,
    ga_get(AJ, review_cost_usd, 0, RCost),
    format(atom(Line),
           '| ~w | ~d | ~d/~d | ~d/~d | ~d/~d | ~d/~d | ~d | ~d | ~d | ~w | ~w | ~d/~d | ~d | ~d/~d/~d | ~d | ~d | ~w | ~d |~n',
           [Arm, Runs, Pub, Runs, Hid, Runs, Ctx, Runs, Pass, Runs,
            Calls, Prompt, Completion, Cost, Wall, Rvd, Runs, RvF, S, M, Sm, Conf,
            RP2, RCost, Errs]).

ga_row_review_counts(Row, S, M, Sm, Conf) :-
    ga_get(Row, review, json([]), RV),
    ga_get(RV, findings, [], Fs),
    ga_count_sev(Fs, serious, S),
    ga_count_sev(Fs, middle, M),
    ga_count_sev(Fs, small, Sm),
    findall(1, (member(F, Fs), ga_get(F, verification, json([]), VJ),
                ga_get(VJ, status, '', confirmed)), CL),
    length(CL, Conf).

ga_report_finding_lines(Row, Lines) :-
    ga_get(Row, review, json([]), RV),
    ( RV = json([]) -> Lines = []
    ; ga_get(RV, findings, [], Fs),
      ga_get(RV, blind_id, '', Blind),
      ga_get(Row, arm, '', Arm),
      ga_get(Row, task_id, '', TaskId),
      ga_get(Row, repeat, 0, Rep),
      format(atom(Head), '### `~w` — arm ~w, task ~w, rep ~d~n~n', [Blind, Arm, TaskId, Rep]),
      (   ga_review_state(Row, failed)
      ->  ga_get(RV, error, '', RvErr),
          format(atom(None), '- REVIEW FAILED (~w): the review says nothing of this result.~n~n', [RvErr])
      ;   Fs == [] -> format(atom(None), '- No findings reported.~n~n', [])
      ;   None = '' ),
      findall(FLine, (member(F, Fs), ga_finding_line(F, FLine)), FLines),
      append([Head, None], FLines, Lines)
    ).

ga_finding_line(F, Line) :-
    ga_get(F, severity, '', Sev), ga_get(F, title, '', Title),
    ga_get(F, path, '', Path), ga_get(F, line, 0, LLine),
    ga_get(F, detail, '', Detail),
    ga_get(F, verification, json([]), VJ),
    ga_get(VJ, status, '', Status),
    ga_get(VJ, result_exit, na, REx),
    ga_get(VJ, reference_exit, na, FEx),
    format(atom(Line),
           '- **[~w]** ~w (`~w:~d`) — ~w~n  - verification: `~w` (result exit `~w`, reference exit `~w`)~n',
           [Sev, Title, Path, LLine, Detail, Status, REx, FEx]).

ga_append_lines([], []).
ga_append_lines([X|Xs], Flat) :-
    ga_append_lines(Xs, Flat0),
    append(X, Flat0, Flat).

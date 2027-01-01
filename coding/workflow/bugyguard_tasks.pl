%% coding/workflow/bugyguard_tasks.pl -- bugyguard task-bundle CLI.
%% Reads a JSON bundle {"tasks":[{"prompt":..., "name":..., "sheets":..., ...}, ...]}
%% and runs every task in order with shared workspace/test options.
%%
%%     cocolog -s coding/workflow/bugyguard_tasks.pl -- --file FILE [OPTION ...]
%%
%% Shared options:
%%   --out DIR             bundle artifact directory
%%   --write-dir DIR       workspace directory for task outputs
%%   --targets A,B,C       cocolog,python,c,cicilang (default the first three)
%%   --method M            plan or derive (task may override)
%%   --repairs N           model fact repairs (2)
%%   --questions N         method B questions at most (40)
%%   --probes N            method B probe rounds at most (4)
%%   --no-infer            method B: use only the model's definitions
%%   --infer-seconds S     method B search seconds for one concept (10)
%%   --no-edges            skip edge checks and compiled edge verification
%%   --edge-limit N        compiled edge calls at most (256)
%%   --random-cases N      deterministic random differential cases (0)
%%   --random-seed S       random seed for differential cases (20261228)
%%   --name N              bundle name (bundle)
%%   --replace             overwrite conflicting workspace files
%%   --embed               embed generated code in existing files
%%   --rollback-on-fail    restore workspace files when the bundle fails
%%   --test-cmd CMD        bundle-level test command after all tasks
%%   --test-timeout MS     timeout in milliseconds (120000)
%%   --commit-message MSG  commit applied workspace files after a passing bundle
%%   --cache-dir DIR       cache directory
%%   --no-cache            disable verified knowledge cache
%%   --refresh-cache       bypass cached entries
%%   --history-file FILE   history JSONL file
%%   --no-history          disable history
%%
%% Exit 0 when every task and the bundle test command pass.

:- use_module('coding/workflow/prompt_workflow.pl').
:- use_module(library(json)).
:- use_module(library(os)).

main :-
    current_prolog_flag(argv, [_|Args0]),
    catch(bt_main(Args0), E, (bt_error(E), halt(1))).

bt_error(bt_usage(Why)) :- !,
    format(user_error, "usage error: ~w~n", [Why]).
bt_error(E) :-
    format(user_error, "error: ~w~n", [E]).

bt_main(Args) :-
    bt_parse(Args, bt_opts(File, Out0, WriteDir, Targets, Method, Repairs, Name,
                            Replace, Embed, Rollback, CacheMode, CacheDir,
                            Refresh, TestCmd, TestTimeout, HistFile, CommitMsg,
                            Questions, Probes, Infer, InferSeconds,
                            EdgesCheck, EdgeLimit, RandomCases, RandomSeed)),
    File \== '',
    (   catch(( read_file_to_codes(File, Codes), atom_codes(A, Codes),
                json_parse(A, Bundle) ), _, fail)
    ->  true
    ;   format(atom(Why), 'cannot read bundle JSON ~w', [File]),
        throw(bt_usage(Why))
    ),
    (   Out0 == ''
    ->  bt_ensure_dir('coding/workflow/runs'),
        get_time(T0), Ti is round(T0),
        format(atom(Out), 'coding/workflow/runs/bundle-~d', [Ti])
    ;   Out = Out0
    ),
    bt_ensure_dir(Out),
    Options = [out(Out), write_dir(WriteDir), targets(Targets),
               method(Method), repairs(Repairs), name(Name),
               replace(Replace), embed(Embed),
               rollback_on_failure(Rollback), questions(Questions),
               probes(Probes), infer(Infer), infer_seconds(InferSeconds),
               check_edges(EdgesCheck), edge_limit(EdgeLimit),
               random_cases(RandomCases), random_seed(RandomSeed),
               cache(CacheMode), cache_dir(CacheDir),
               refresh_cache(Refresh), test_cmd(TestCmd),
               test_timeout(TestTimeout), commit_message(CommitMsg),
               history_file(HistFile)],
    workflow_bundle_run(Bundle, Options, Report),
    Report = wp_report(Pass, Quality, Usage, _Source, TotalSec, _Out),
    wp_json_get(Quality, tasks_completed, 0, Completed),
    wp_json_get(Quality, task_count, 0, Count),
    wp_json_get(Quality, test_pass, @(false), TestPass),
    wp_json_get(Quality, rolled_back, @(false), RolledBack),
    wp_json_get(Quality, git_committed, @(false), GitCommitted),
    wp_json_get(Quality, patch, json([]), PatchJ),
    wp_json_get(PatchJ, path, '', PatchPath),
    bt_bool(Pass, PassS),
    bt_bool(TestPass, TestS),
    bt_bool(RolledBack, RolledBackS),
    bt_bool(GitCommitted, GitCommittedS),
    format("tool: bugyguard tasks~n"),
    format("tasks: completed=~w requested=~w~n", [Completed, Count]),
    format("quality: pass=~w test=~w rolled_back=~w git_committed=~w~n",
           [PassS, TestS, RolledBackS, GitCommittedS]),
    format("tokens: ~w~ntime: ~ws~nartifacts: ~w~npatch: ~w~n",
           [Usage, TotalSec, Out, PatchPath]),
    ( Pass == true -> halt(0) ; halt(1) ).

bt_bool(@(true), true) :- !.
bt_bool(@(false), false) :- !.
bt_bool(X, X).

bt_parse(Args, Opts) :-
    bt_loop(Args, bt_opts('', '', '', [cocolog, python, c], derive, 2,
                           bundle, false, false, false, auto, '', false,
                           '', 120000, '', '', 40, 4, true, 10,
                           true, 256, 0, 20261228), Opts).

bt_loop([], O, O).
bt_loop(['--file', F0|As], bt_opts(_, Out, W, T, M, R, N, Rep, Emb, RB, CM, CD, Ref, TC, TT, H, Msg, Qs, Ps, Inf, IS, EC, EL, RC, RS), O) :- !,
    bt_loop(As, bt_opts(F0, Out, W, T, M, R, N, Rep, Emb, RB, CM, CD, Ref, TC, TT, H, Msg, Qs, Ps, Inf, IS, EC, EL, RC, RS), O).
bt_loop(['--out', D|As], bt_opts(F, _, W, T, M, R, N, Rep, Emb, RB, CM, CD, Ref, TC, TT, H, Msg, Qs, Ps, Inf, IS, EC, EL, RC, RS), O) :- !,
    bt_loop(As, bt_opts(F, D, W, T, M, R, N, Rep, Emb, RB, CM, CD, Ref, TC, TT, H, Msg, Qs, Ps, Inf, IS, EC, EL, RC, RS), O).
bt_loop(['--write-dir', D|As], bt_opts(F, Out, _, T, M, R, N, Rep, Emb, RB, CM, CD, Ref, TC, TT, H, Msg, Qs, Ps, Inf, IS, EC, EL, RC, RS), O) :- !,
    bt_loop(As, bt_opts(F, Out, D, T, M, R, N, Rep, Emb, RB, CM, CD, Ref, TC, TT, H, Msg, Qs, Ps, Inf, IS, EC, EL, RC, RS), O).
bt_loop(['--name', N0|As], bt_opts(F, Out, W, T, M, R, _, Rep, Emb, RB, CM, CD, Ref, TC, TT, H, Msg, Qs, Ps, Inf, IS, EC, EL, RC, RS), O) :- !,
    bt_loop(As, bt_opts(F, Out, W, T, M, R, N0, Rep, Emb, RB, CM, CD, Ref, TC, TT, H, Msg, Qs, Ps, Inf, IS, EC, EL, RC, RS), O).
bt_loop(['--replace'|As], bt_opts(F, Out, W, T, M, R, N, _, Emb, RB, CM, CD, Ref, TC, TT, H, Msg, Qs, Ps, Inf, IS, EC, EL, RC, RS), O) :- !,
    bt_loop(As, bt_opts(F, Out, W, T, M, R, N, true, Emb, RB, CM, CD, Ref, TC, TT, H, Msg, Qs, Ps, Inf, IS, EC, EL, RC, RS), O).
bt_loop(['--embed'|As], bt_opts(F, Out, W, T, M, R, N, Rep, _, RB, CM, CD, Ref, TC, TT, H, Msg, Qs, Ps, Inf, IS, EC, EL, RC, RS), O) :- !,
    bt_loop(As, bt_opts(F, Out, W, T, M, R, N, Rep, true, RB, CM, CD, Ref, TC, TT, H, Msg, Qs, Ps, Inf, IS, EC, EL, RC, RS), O).
bt_loop(['--rollback-on-fail'|As], bt_opts(F, Out, W, T, M, R, N, Rep, Emb, _, CM, CD, Ref, TC, TT, H, Msg, Qs, Ps, Inf, IS, EC, EL, RC, RS), O) :- !,
    bt_loop(As, bt_opts(F, Out, W, T, M, R, N, Rep, Emb, true, CM, CD, Ref, TC, TT, H, Msg, Qs, Ps, Inf, IS, EC, EL, RC, RS), O).
bt_loop(['--cache-dir', D|As], bt_opts(F, Out, W, T, M, R, N, Rep, Emb, RB, CM, _, Ref, TC, TT, H, Msg, Qs, Ps, Inf, IS, EC, EL, RC, RS), O) :- !,
    bt_loop(As, bt_opts(F, Out, W, T, M, R, N, Rep, Emb, RB, CM, D, Ref, TC, TT, H, Msg, Qs, Ps, Inf, IS, EC, EL, RC, RS), O).
bt_loop(['--no-cache'|As], bt_opts(F, Out, W, T, M, R, N, Rep, Emb, RB, _, CD, Ref, TC, TT, H, Msg, Qs, Ps, Inf, IS, EC, EL, RC, RS), O) :- !,
    bt_loop(As, bt_opts(F, Out, W, T, M, R, N, Rep, Emb, RB, off, CD, Ref, TC, TT, H, Msg, Qs, Ps, Inf, IS, EC, EL, RC, RS), O).
bt_loop(['--refresh-cache'|As], bt_opts(F, Out, W, T, M, R, N, Rep, Emb, RB, CM, CD, _, TC, TT, H, Msg, Qs, Ps, Inf, IS, EC, EL, RC, RS), O) :- !,
    bt_loop(As, bt_opts(F, Out, W, T, M, R, N, Rep, Emb, RB, CM, CD, true, TC, TT, H, Msg, Qs, Ps, Inf, IS, EC, EL, RC, RS), O).
bt_loop(['--test-cmd', Cmd|As], bt_opts(F, Out, W, T, M, R, N, Rep, Emb, RB, CM, CD, Ref, _, TT, H, Msg, Qs, Ps, Inf, IS, EC, EL, RC, RS), O) :- !,
    bt_loop(As, bt_opts(F, Out, W, T, M, R, N, Rep, Emb, RB, CM, CD, Ref, Cmd, TT, H, Msg, Qs, Ps, Inf, IS, EC, EL, RC, RS), O).
bt_loop(['--history-file', H0|As], bt_opts(F, Out, W, T, M, R, N, Rep, Emb, RB, CM, CD, Ref, TC, TT, _, Msg, Qs, Ps, Inf, IS, EC, EL, RC, RS), O) :- !,
    bt_loop(As, bt_opts(F, Out, W, T, M, R, N, Rep, Emb, RB, CM, CD, Ref, TC, TT, H0, Msg, Qs, Ps, Inf, IS, EC, EL, RC, RS), O).
bt_loop(['--no-history'|As], bt_opts(F, Out, W, T, M, R, N, Rep, Emb, RB, CM, CD, Ref, TC, TT, _, Msg, Qs, Ps, Inf, IS, EC, EL, RC, RS), O) :- !,
    bt_loop(As, bt_opts(F, Out, W, T, M, R, N, Rep, Emb, RB, CM, CD, Ref, TC, TT, off, Msg, Qs, Ps, Inf, IS, EC, EL, RC, RS), O).
bt_loop(['--commit-message', Msg0|As], bt_opts(F, Out, W, T, M, R, N, Rep, Emb, RB, CM, CD, Ref, TC, TT, H, _, Qs, Ps, Inf, IS, EC, EL, RC, RS), O) :- !,
    bt_loop(As, bt_opts(F, Out, W, T, M, R, N, Rep, Emb, RB, CM, CD, Ref, TC, TT, H, Msg0, Qs, Ps, Inf, IS, EC, EL, RC, RS), O).
bt_loop(['--no-infer'|As], bt_opts(F, Out, W, T, M, R, N, Rep, Emb, RB, CM, CD, Ref, TC, TT, H, Msg, Qs, Ps, _, IS, EC, EL, RC, RS), O) :- !,
    bt_loop(As, bt_opts(F, Out, W, T, M, R, N, Rep, Emb, RB, CM, CD, Ref, TC, TT, H, Msg, Qs, Ps, false, IS, EC, EL, RC, RS), O).
bt_loop(['--no-edges'|As], bt_opts(F, Out, W, T, M, R, N, Rep, Emb, RB, CM, CD, Ref, TC, TT, H, Msg, Qs, Ps, Inf, IS, _, EL, RC, RS), O) :- !,
    bt_loop(As, bt_opts(F, Out, W, T, M, R, N, Rep, Emb, RB, CM, CD, Ref, TC, TT, H, Msg, Qs, Ps, Inf, IS, false, EL, RC, RS), O).
bt_loop(['--targets', L0|As], bt_opts(F, Out, W, _, M, R, N, Rep, Emb, RB, CM, CD, Ref, TC, TT, H, Msg, Qs, Ps, Inf, IS, EC, EL, RC, RS), O) :- !,
    split_string(L0, ",", "", Parts),
    findall(A, ( member(S, Parts), atom_string(A, S), memberchk(A, [cocolog, python, c, cicilang]) ), Ts),
    Ts \== [],
    bt_loop(As, bt_opts(F, Out, W, Ts, M, R, N, Rep, Emb, RB, CM, CD, Ref, TC, TT, H, Msg, Qs, Ps, Inf, IS, EC, EL, RC, RS), O).
bt_loop(['--method', M0|As], bt_opts(F, Out, W, T, _, R, N, Rep, Emb, RB, CM, CD, Ref, TC, TT, H, Msg, Qs, Ps, Inf, IS, EC, EL, RC, RS), O) :- !,
    ( memberchk(M0, [plan, derive]) -> true ; throw(bt_usage('--method: plan or derive')) ),
    bt_loop(As, bt_opts(F, Out, W, T, M0, R, N, Rep, Emb, RB, CM, CD, Ref, TC, TT, H, Msg, Qs, Ps, Inf, IS, EC, EL, RC, RS), O).
bt_loop(['--repairs', R0|As], bt_opts(F, Out, W, T, M, _, N, Rep, Emb, RB, CM, CD, Ref, TC, TT, H, Msg, Qs, Ps, Inf, IS, EC, EL, RC, RS), O) :- !,
    ( atom_number(R0, R), integer(R), R >= 0 -> true ; throw(bt_usage('--repairs: a non-negative integer')) ),
    bt_loop(As, bt_opts(F, Out, W, T, M, R, N, Rep, Emb, RB, CM, CD, Ref, TC, TT, H, Msg, Qs, Ps, Inf, IS, EC, EL, RC, RS), O).
bt_loop(['--test-timeout', T0|As], bt_opts(F, Out, W, T, M, R, N, Rep, Emb, RB, CM, CD, Ref, TC, _, H, Msg, Qs, Ps, Inf, IS, EC, EL, RC, RS), O) :- !,
    ( atom_number(T0, TT), integer(TT), TT > 0 -> true ; throw(bt_usage('--test-timeout: a positive integer of milliseconds')) ),
    bt_loop(As, bt_opts(F, Out, W, T, M, R, N, Rep, Emb, RB, CM, CD, Ref, TC, TT, H, Msg, Qs, Ps, Inf, IS, EC, EL, RC, RS), O).
bt_loop(['--questions', X0|As], bt_opts(F, Out, W, T, M, R, N, Rep, Emb, RB, CM, CD, Ref, TC, TT, H, Msg, _, Ps, Inf, IS, EC, EL, RC, RS), O) :- !,
    ( atom_number(X0, X), integer(X), X >= 0 -> true ; throw(bt_usage('--questions: a non-negative integer')) ),
    bt_loop(As, bt_opts(F, Out, W, T, M, R, N, Rep, Emb, RB, CM, CD, Ref, TC, TT, H, Msg, X, Ps, Inf, IS, EC, EL, RC, RS), O).
bt_loop(['--probes', X0|As], bt_opts(F, Out, W, T, M, R, N, Rep, Emb, RB, CM, CD, Ref, TC, TT, H, Msg, Qs, _, Inf, IS, EC, EL, RC, RS), O) :- !,
    ( atom_number(X0, X), integer(X), X >= 0 -> true ; throw(bt_usage('--probes: a non-negative integer')) ),
    bt_loop(As, bt_opts(F, Out, W, T, M, R, N, Rep, Emb, RB, CM, CD, Ref, TC, TT, H, Msg, Qs, X, Inf, IS, EC, EL, RC, RS), O).
bt_loop(['--infer-seconds', X0|As], bt_opts(F, Out, W, T, M, R, N, Rep, Emb, RB, CM, CD, Ref, TC, TT, H, Msg, Qs, Ps, Inf, _, EC, EL, RC, RS), O) :- !,
    ( atom_number(X0, X), number(X), X > 0 -> true ; throw(bt_usage('--infer-seconds: a positive number')) ),
    bt_loop(As, bt_opts(F, Out, W, T, M, R, N, Rep, Emb, RB, CM, CD, Ref, TC, TT, H, Msg, Qs, Ps, Inf, X, EC, EL, RC, RS), O).
bt_loop(['--edge-limit', X0|As], bt_opts(F, Out, W, T, M, R, N, Rep, Emb, RB, CM, CD, Ref, TC, TT, H, Msg, Qs, Ps, Inf, IS, EC, _, RC, RS), O) :- !,
    ( atom_number(X0, X), integer(X), X >= 0 -> true ; throw(bt_usage('--edge-limit: a non-negative integer')) ),
    bt_loop(As, bt_opts(F, Out, W, T, M, R, N, Rep, Emb, RB, CM, CD, Ref, TC, TT, H, Msg, Qs, Ps, Inf, IS, EC, X, RC, RS), O).
bt_loop(['--random-cases', X0|As], bt_opts(F, Out, W, T, M, R, N, Rep, Emb, RB, CM, CD, Ref, TC, TT, H, Msg, Qs, Ps, Inf, IS, EC, EL, _, RS), O) :- !,
    ( atom_number(X0, X), integer(X), X >= 0 -> true ; throw(bt_usage('--random-cases: a non-negative integer')) ),
    bt_loop(As, bt_opts(F, Out, W, T, M, R, N, Rep, Emb, RB, CM, CD, Ref, TC, TT, H, Msg, Qs, Ps, Inf, IS, EC, EL, X, RS), O).
bt_loop(['--random-seed', X0|As], bt_opts(F, Out, W, T, M, R, N, Rep, Emb, RB, CM, CD, Ref, TC, TT, H, Msg, Qs, Ps, Inf, IS, EC, EL, RC, _), O) :- !,
    ( atom_number(X0, X), integer(X) -> true ; throw(bt_usage('--random-seed: an integer')) ),
    bt_loop(As, bt_opts(F, Out, W, T, M, R, N, Rep, Emb, RB, CM, CD, Ref, TC, TT, H, Msg, Qs, Ps, Inf, IS, EC, EL, RC, X), O).
bt_loop([X|_], _, _) :-
    format(atom(Why), 'unknown argument ~w', [X]),
    throw(bt_usage(Why)).

bt_ensure_dir(Dir) :-
    (   exists_directory(Dir)
    ->  true
    ;   (   catch(file_directory_name(Dir, Parent), _, fail),
            Parent \== Dir,
            bt_ensure_dir(Parent),
            catch(make_directory(Dir), _, true)
        ->  true
        ;   catch(make_directory(Dir), _, true)
        )
    ), !.

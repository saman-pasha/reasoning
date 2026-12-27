%% coding/workflow/bugyguard_tasks.pl -- bugyguard task-bundle CLI.
%% Reads a JSON bundle {"tasks":[{"prompt":..., "name":..., "sheets":..., ...}, ...]}
%% and runs every task in order with shared workspace/test options.
%%
%%     cocolog -s coding/workflow/bugyguard_tasks.pl -- --file FILE [OPTION ...]
%%
%% Shared options:
%%   --out DIR           bundle artifact directory
%%   --write-dir DIR     workspace directory for task outputs
%%   --targets A,B,C     cocolog,python,c (default all three)
%%   --method M          plan or derive (task may override)
%%   --repairs N         model fact repairs (2)
%%   --name N            bundle name (bundle)
%%   --replace           overwrite conflicting workspace files
%%   --embed             embed generated code in existing files
%%   --rollback-on-fail  restore workspace files when the bundle fails
%%   --test-cmd CMD      bundle-level test command after all tasks
%%   --commit-message MSG commit applied workspace files after a passing bundle
%%   --test-timeout MS   timeout in milliseconds (120000)
%%   --cache-dir DIR     cache directory
%%   --no-cache          disable verified knowledge cache
%%   --refresh-cache     bypass cached entries
%%   --history-file FILE history JSONL file
%%   --no-history        disable history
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
                            Refresh, TestCmd, TestTimeout, HistFile, CommitMsg)),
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
               rollback_on_failure(Rollback), cache(CacheMode),
               cache_dir(CacheDir), refresh_cache(Refresh),
               test_cmd(TestCmd), test_timeout(TestTimeout),
               commit_message(CommitMsg), history_file(HistFile)],
    workflow_bundle_run(Bundle, Options, Report),
    Report = wp_report(Pass, Quality, Usage, _Source, TotalSec, _Out),
    wp_json_get(Quality, tasks_completed, 0, Completed),
    wp_json_get(Quality, task_count, 0, Count),
    wp_json_get(Quality, test_pass, @(false), TestPass),
    wp_json_get(Quality, rolled_back, @(false), RolledBack),
    wp_json_get(Quality, git_committed, @(false), GitCommitted),
    bt_bool(Pass, PassS),
    bt_bool(TestPass, TestS),
    bt_bool(RolledBack, RolledBackS),
    bt_bool(GitCommitted, GitCommittedS),
    format("tool: bugyguard tasks~n"),
    format("tasks: completed=~w requested=~w~n", [Completed, Count]),
    format("quality: pass=~w test=~w rolled_back=~w git_committed=~w~n",
           [PassS, TestS, RolledBackS, GitCommittedS]),
    format("tokens: ~w~ntime: ~ws~nartifacts: ~w~n", [Usage, TotalSec, Out]),
    ( Pass == true -> halt(0) ; halt(1) ).

bt_bool(@(true), true) :- !.
bt_bool(@(false), false) :- !.
bt_bool(X, X).

bt_parse(Args, Opts) :-
    bt_loop(Args, bt_opts('', '', '', [cocolog, python, c], derive, 2,
                           bundle, false, false, false, auto, '', false,
                           '', 120000, '', ''), Opts).

bt_loop([], O, O).
bt_loop(['--file', F0|As], bt_opts(_, Out, W, T, M, R, N, Rep, Emb, RB, CM, CD, Ref, TC, TT, H, Msg), O) :- !,
    bt_loop(As, bt_opts(F0, Out, W, T, M, R, N, Rep, Emb, RB, CM, CD, Ref, TC, TT, H, Msg), O).
bt_loop(['--out', D|As], bt_opts(F, _, W, T, M, R, N, Rep, Emb, RB, CM, CD, Ref, TC, TT, H, Msg), O) :- !,
    bt_loop(As, bt_opts(F, D, W, T, M, R, N, Rep, Emb, RB, CM, CD, Ref, TC, TT, H, Msg), O).
bt_loop(['--write-dir', D|As], bt_opts(F, Out, _, T, M, R, N, Rep, Emb, RB, CM, CD, Ref, TC, TT, H, Msg), O) :- !,
    bt_loop(As, bt_opts(F, Out, D, T, M, R, N, Rep, Emb, RB, CM, CD, Ref, TC, TT, H, Msg), O).
bt_loop(['--targets', L0|As], bt_opts(F, Out, W, _, M, R, N, Rep, Emb, RB, CM, CD, Ref, TC, TT, H, Msg), O) :- !,
    split_string(L0, ",", "", Parts),
    findall(A, ( member(S, Parts), atom_string(A, S), memberchk(A, [cocolog, python, c]) ), Ts),
    Ts \== [],
    bt_loop(As, bt_opts(F, Out, W, Ts, M, R, N, Rep, Emb, RB, CM, CD, Ref, TC, TT, H, Msg), O).
bt_loop(['--method', M0|As], bt_opts(F, Out, W, T, _, R, N, Rep, Emb, RB, CM, CD, Ref, TC, TT, H, Msg), O) :- !,
    ( memberchk(M0, [plan, derive]) -> true ; throw(bt_usage('--method: plan or derive')) ),
    bt_loop(As, bt_opts(F, Out, W, T, M0, R, N, Rep, Emb, RB, CM, CD, Ref, TC, TT, H, Msg), O).
bt_loop(['--repairs', R0|As], bt_opts(F, Out, W, T, M, _, N, Rep, Emb, RB, CM, CD, Ref, TC, TT, H, Msg), O) :- !,
    ( atom_number(R0, R), integer(R), R >= 0 -> true ; throw(bt_usage('--repairs: a non-negative integer')) ),
    bt_loop(As, bt_opts(F, Out, W, T, M, R, N, Rep, Emb, RB, CM, CD, Ref, TC, TT, H, Msg), O).
bt_loop(['--name', N0|As], bt_opts(F, Out, W, T, M, R, _, Rep, Emb, RB, CM, CD, Ref, TC, TT, H, Msg), O) :- !,
    bt_loop(As, bt_opts(F, Out, W, T, M, R, N0, Rep, Emb, RB, CM, CD, Ref, TC, TT, H, Msg), O).
bt_loop(['--replace'|As], bt_opts(F, Out, W, T, M, R, N, _, Emb, RB, CM, CD, Ref, TC, TT, H, Msg), O) :- !,
    bt_loop(As, bt_opts(F, Out, W, T, M, R, N, true, Emb, RB, CM, CD, Ref, TC, TT, H, Msg), O).
bt_loop(['--embed'|As], bt_opts(F, Out, W, T, M, R, N, Rep, _, RB, CM, CD, Ref, TC, TT, H, Msg), O) :- !,
    bt_loop(As, bt_opts(F, Out, W, T, M, R, N, Rep, true, RB, CM, CD, Ref, TC, TT, H, Msg), O).
bt_loop(['--rollback-on-fail'|As], bt_opts(F, Out, W, T, M, R, N, Rep, Emb, _, CM, CD, Ref, TC, TT, H, Msg), O) :- !,
    bt_loop(As, bt_opts(F, Out, W, T, M, R, N, Rep, Emb, true, CM, CD, Ref, TC, TT, H, Msg), O).
bt_loop(['--cache-dir', D|As], bt_opts(F, Out, W, T, M, R, N, Rep, Emb, RB, CM, _, Ref, TC, TT, H, Msg), O) :- !,
    bt_loop(As, bt_opts(F, Out, W, T, M, R, N, Rep, Emb, RB, CM, D, Ref, TC, TT, H, Msg), O).
bt_loop(['--no-cache'|As], bt_opts(F, Out, W, T, M, R, N, Rep, Emb, RB, _, CD, Ref, TC, TT, H, Msg), O) :- !,
    bt_loop(As, bt_opts(F, Out, W, T, M, R, N, Rep, Emb, RB, off, CD, Ref, TC, TT, H, Msg), O).
bt_loop(['--refresh-cache'|As], bt_opts(F, Out, W, T, M, R, N, Rep, Emb, RB, CM, CD, _, TC, TT, H, Msg), O) :- !,
    bt_loop(As, bt_opts(F, Out, W, T, M, R, N, Rep, Emb, RB, CM, CD, true, TC, TT, H, Msg), O).
bt_loop(['--test-cmd', Cmd0|As], bt_opts(F, Out, W, T, M, R, N, Rep, Emb, RB, CM, CD, Ref, _, TT, H, Msg), O) :- !,
    bt_loop(As, bt_opts(F, Out, W, T, M, R, N, Rep, Emb, RB, CM, CD, Ref, Cmd0, TT, H, Msg), O).
bt_loop(['--test-timeout', T0|As], bt_opts(F, Out, W, T, M, R, N, Rep, Emb, RB, CM, CD, Ref, TC, _, H, Msg), O) :- !,
    ( atom_number(T0, TT), integer(TT), TT > 0 -> true ; throw(bt_usage('--test-timeout: a positive integer of milliseconds')) ),
    bt_loop(As, bt_opts(F, Out, W, T, M, R, N, Rep, Emb, RB, CM, CD, Ref, TC, TT, H, Msg), O).
bt_loop(['--history-file', H0|As], bt_opts(F, Out, W, T, M, R, N, Rep, Emb, RB, CM, CD, Ref, TC, TT, _, Msg), O) :- !,
    bt_loop(As, bt_opts(F, Out, W, T, M, R, N, Rep, Emb, RB, CM, CD, Ref, TC, TT, H0, Msg), O).
bt_loop(['--no-history'|As], bt_opts(F, Out, W, T, M, R, N, Rep, Emb, RB, CM, CD, Ref, TC, TT, _, Msg), O) :- !,
    bt_loop(As, bt_opts(F, Out, W, T, M, R, N, Rep, Emb, RB, CM, CD, Ref, TC, TT, off, Msg), O).
bt_loop(['--commit-message', Msg0|As], bt_opts(F, Out, W, T, M, R, N, Rep, Emb, RB, CM, CD, Ref, TC, TT, H, _), O) :- !,
    bt_loop(As, bt_opts(F, Out, W, T, M, R, N, Rep, Emb, RB, CM, CD, Ref, TC, TT, H, Msg0), O).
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

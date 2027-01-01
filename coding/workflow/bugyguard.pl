%% coding/workflow/bugyguard.pl -- bugyguard coding tool CLI
%% Any task prompt goes through the six stages; no task-specific domain is
%% required. The model supplies facts only and the reasoning compiler writes
%% Cocolog, Python, C and Cicilang C programs.
%%
%%     cocolog -s coding/workflow/bugyguard.pl -- --prompt TEXT [OPTION ...]
%%     cocolog -s coding/workflow/bugyguard.pl -- --prompt-file FILE [OPTION ...]
%%
%% Options:
%%   --out DIR           artifact directory (default under coding/workflow/runs)
%%   --method M          plan (method A) or derive (method B, default)
%%   --repairs N         model fact repair rounds (2)
%%   --questions N       method B model questions at most (40)
%%   --probes N          method B probe rounds at most (4)
%%   --no-infer          method B: use only the model's definitions
%%   --infer-seconds S   method B search seconds for one concept (10)
%%   --no-edges          skip edge checks and compiled edge verification
%%   --edge-limit N      compiled edge calls at most (256)
%%   --test-repairs N    model fact repairs from failing external tests (0)
%%   --random-cases N    deterministic random differential cases (0)
%%   --random-seed S     random seed for differential cases (20261228)
%%   --targets A,B,C     cocolog,python,c,cicilang (default the first three)
%%   --name N            program name for the written sources (the function
%%                       that the prompt's signature names, else task)
%%   --write-dir DIR     also write the generated sources into DIR
%%   --charter-file FILE supply a JSON task charter instead of extracting one
%%   --sheet-file FILE   supply the plan sheets JSON (runs method A offline)
%%   --python-path PATH  write Python source to this relative path
%%   --c-path PATH       write C source to this relative path
%%   --cocolog-path PATH write Cocolog source to this relative path
%%   --replace           overwrite conflicting workspace files (diff saved)
%%   --embed             insert/update a marked block in existing files,
%%                       which keep their other text with --replace too
%%   --rollback-on-fail  restore workspace files when the run fails
%%   --commit-message MSG  commit applied workspace files after a passing run
%%   --history-file FILE append run records to FILE
%%   --no-history        do not append a run record
%%   --no-cache          do not reuse or write verified knowledge cache
%%   --refresh-cache     bypass a cached entry and store the new verified facts
%%   --cache-dir DIR     cache directory (default ~/.local/state/bugyguard/cache)
%%   --test-cmd CMD      shell command to run in the workspace after apply
%%   --test-timeout MS   timeout for --test-cmd in milliseconds (120000)
%%
%% Exit 0 when the prompt was planned, proof obligations held, the chosen
%% targets ran with the reference outcome, and any test command passed. Of a
%% run that did not pass, a line `reason:' says why, where the run knows it.

:- use_module('coding/workflow/prompt_workflow.pl').
:- use_module(library(os)).

main :-
    current_prolog_flag(argv, [_|Args0]),
    catch(wpr_main(Args0), E, (wpr_error(E), halt(1))).

wpr_error(wpr_usage(Why)) :- !,
    format(user_error, "usage error: ~w~n", [Why]).
wpr_error(wp_bad_paths(Why)) :- !,
    format(user_error, "error: ~w~n", [Why]).
wpr_error(E) :-
    format(user_error, "error: ~w~n", [E]).

wpr_main(Args) :-
    wpr_parse(Args, wpr_opts(Text0, File, Out0, Method, Repairs, Targets, Name0, WriteDir, CharterFile, Replace, HistoryFile, CacheMode, CacheDir, Refresh, TestCmd, TestTimeout, SheetFile, Embed, Rollback, PyPath, CPath, CgPath, CommitMsg, Questions, Probes, Infer, InferSeconds, EdgesCheck, EdgeLimit, TestRepairs, RandomCases, RandomSeed)),
    (   File \== ''
    ->  (   catch(read_file_to_codes(File, Codes0), _, fail)
        ->  true
        ;   format(atom(Why), 'cannot read --prompt-file ~w', [File]),
            throw(wpr_usage(Why))
        )
    ;   atom_codes(Text0, Codes0)
    ),
    (   wp_text_codes(Codes0, Codes0)     % it goes into JSON files and requests
    ->  true
    ;   throw(wpr_usage('the prompt is no UTF-8 text'))
    ),
    ( Codes0 = [0xFEFF|Codes] -> true ; Codes = Codes0 ),   % a byte order mark
    atom_codes(Text, Codes),
    (   \+ wp_blank(Text)
    ->  true
    ;   % not an exception: a program that loads this file has its own main/0
        % run only when this one fails
        ( Args \== [] -> true ; wp_is_program(['bugyguard.pl', 'run_prompt.pl']) ),
        wpr_error(wpr_usage('no task: give --prompt TEXT or --prompt-file FILE')), fail
    ),
    (   \+ memberchk('--name', Args),
        catch(dv_task_signature(Text, sig(F, _, _)), _, fail)
    ->  Name = F
    ;   Name = Name0
    ),
    (   Out0 == ''
    ->  wpr_ensure_dir('coding/workflow/runs'),
        get_time(T0), Ti is round(T0),
        format(atom(Base), 'coding/workflow/runs/prompt-~d', [Ti]),
        wp_fresh_dir(Base, 0, Out)
    ;   Out = Out0
    ),
    wpr_ensure_dir(Out),
    Options = [out(Out), method(Method), repairs(Repairs),
               targets(Targets), name(Name), write_dir(WriteDir),
               charter_file(CharterFile), replace(Replace), embed(Embed),
               rollback_on_failure(Rollback), sheet_file(SheetFile),
               target_path(python, PyPath), target_path(c, CPath),
               target_path(cocolog, CgPath), commit_message(CommitMsg),
               questions(Questions), probes(Probes), infer(Infer),
               infer_seconds(InferSeconds), check_edges(EdgesCheck),
               edge_limit(EdgeLimit), test_repairs(TestRepairs),
               random_cases(RandomCases), random_seed(RandomSeed),
               history_file(HistoryFile), cache(CacheMode),
               cache_dir(CacheDir), refresh_cache(Refresh),
               test_cmd(TestCmd), test_timeout(TestTimeout)],
    workflow_prompt_run(Text, Options, Report),
    Report = wp_report(Pass, Quality, Usage, Source, TotalSec, _Out),
    wp_json_get(Quality, proof_pass, @(false), ProofPass),
    wp_json_get(Quality, execution_pass, @(false), ExecPass),
    wp_json_get(Quality, examples, 0, Examples),
    wp_json_get(Quality, test_pass, @(false), TestPass),
    wp_json_get(Quality, rolled_back, @(false), RolledBack),
    wp_json_get(Quality, git_committed, @(false), GitCommitted),
    wp_json_get(Quality, cache, json([]), CacheJ),
    wp_json_get(CacheJ, status, none, CacheStatus),
    wp_json_get(Quality, patch, json([]), PatchJ),
    wp_json_get(PatchJ, path, '', PatchPath),
    wpr_bool(Pass, PassS),
    wpr_bool(ProofPass, ProofS),
    wpr_bool(ExecPass, ExecS),
    wpr_bool(TestPass, TestS),
    wpr_bool(RolledBack, RolledBackS),
    wpr_bool(GitCommitted, GitCommittedS),
    format("tool: bugyguard~nprompt: ~w~n", [Text]),
    format("quality: pass=~w proof=~w execution=~w examples=~w test=~w rolled_back=~w git_committed=~w~n",
           [PassS, ProofS, ExecS, Examples, TestS, RolledBackS, GitCommittedS]),
    (   Pass == false, wp_task_why(Quality, Whys), Whys \== []
    ->  maplist(wp_text_of, Whys, WhyTexts),
        atomic_list_concat(WhyTexts, '; ', WhyText),
        format("reason: ~w~n", [WhyText])
    ;   true
    ),
    format("knowledge: source=~w cache=~w tokens=~w~n",
           [Source, CacheStatus, Usage]),
    format("time: ~ws~nartifacts: ~w~npatch: ~w~n", [TotalSec, Out, PatchPath]),
    (   Pass == true -> halt(0) ; halt(1) ).

wpr_bool(@(true), true) :- !.
wpr_bool(@(false), false) :- !.
wpr_bool(X, X).

wpr_parse(Args, Opts) :-
    wpr_loop(Args, wpr_opts('', '', '', derive, 2,
                            [cocolog, python, c], task, '', '',
                            false, '', auto, '', false, '', 120000,
                            '', false, false, '', '', '', '',
                            40, 4, true, 10, true, 256, 0, 0, 20261228), Opts).

wpr_loop([], O, O).
wpr_loop(['--prompt', P|As], wpr_opts(_, F, Out, M, R, Ts, N, W, C, Rep, H, CM, CD, Ref, TC, TT, SF, Emb, Roll, Py, CP, Cg, Msg, Qs, Ps, Inf, IS, EC, EL, TR, RC, RS), O) :- !,
    wpr_loop(As, wpr_opts(P, F, Out, M, R, Ts, N, W, C, Rep, H, CM, CD, Ref, TC, TT, SF, Emb, Roll, Py, CP, Cg, Msg, Qs, Ps, Inf, IS, EC, EL, TR, RC, RS), O).
wpr_loop(['--prompt-file', F|As], wpr_opts(T, _, Out, M, R, Ts, N, W, C, Rep, H, CM, CD, Ref, TC, TT, SF, Emb, Roll, Py, CP, Cg, Msg, Qs, Ps, Inf, IS, EC, EL, TR, RC, RS), O) :- !,
    wpr_loop(As, wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, H, CM, CD, Ref, TC, TT, SF, Emb, Roll, Py, CP, Cg, Msg, Qs, Ps, Inf, IS, EC, EL, TR, RC, RS), O).
wpr_loop(['--out', D|As], wpr_opts(T, F, _, M, R, Ts, N, W, C, Rep, H, CM, CD, Ref, TC, TT, SF, Emb, Roll, Py, CP, Cg, Msg, Qs, Ps, Inf, IS, EC, EL, TR, RC, RS), O) :- !,
    wpr_loop(As, wpr_opts(T, F, D, M, R, Ts, N, W, C, Rep, H, CM, CD, Ref, TC, TT, SF, Emb, Roll, Py, CP, Cg, Msg, Qs, Ps, Inf, IS, EC, EL, TR, RC, RS), O).
wpr_loop(['--write-dir', D|As], wpr_opts(T, F, Out, M, R, Ts, N, _, C, Rep, H, CM, CD, Ref, TC, TT, SF, Emb, Roll, Py, CP, Cg, Msg, Qs, Ps, Inf, IS, EC, EL, TR, RC, RS), O) :- !,
    wpr_loop(As, wpr_opts(T, F, Out, M, R, Ts, N, D, C, Rep, H, CM, CD, Ref, TC, TT, SF, Emb, Roll, Py, CP, Cg, Msg, Qs, Ps, Inf, IS, EC, EL, TR, RC, RS), O).
wpr_loop(['--charter-file', C0|As], wpr_opts(T, F, Out, M, R, Ts, N, W, _, Rep, H, CM, CD, Ref, TC, TT, SF, Emb, Roll, Py, CP, Cg, Msg, Qs, Ps, Inf, IS, EC, EL, TR, RC, RS), O) :- !,
    wpr_loop(As, wpr_opts(T, F, Out, M, R, Ts, N, W, C0, Rep, H, CM, CD, Ref, TC, TT, SF, Emb, Roll, Py, CP, Cg, Msg, Qs, Ps, Inf, IS, EC, EL, TR, RC, RS), O).
wpr_loop(['--replace'|As], wpr_opts(T, F, Out, M, R, Ts, N, W, C, _, H, CM, CD, Ref, TC, TT, SF, Emb, Roll, Py, CP, Cg, Msg, Qs, Ps, Inf, IS, EC, EL, TR, RC, RS), O) :- !,
    wpr_loop(As, wpr_opts(T, F, Out, M, R, Ts, N, W, C, true, H, CM, CD, Ref, TC, TT, SF, Emb, Roll, Py, CP, Cg, Msg, Qs, Ps, Inf, IS, EC, EL, TR, RC, RS), O).
wpr_loop(['--embed'|As], wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, H, CM, CD, Ref, TC, TT, SF, _, Roll, Py, CP, Cg, Msg, Qs, Ps, Inf, IS, EC, EL, TR, RC, RS), O) :- !,
    wpr_loop(As, wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, H, CM, CD, Ref, TC, TT, SF, true, Roll, Py, CP, Cg, Msg, Qs, Ps, Inf, IS, EC, EL, TR, RC, RS), O).
wpr_loop(['--rollback-on-fail'|As], wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, H, CM, CD, Ref, TC, TT, SF, Emb, _, Py, CP, Cg, Msg, Qs, Ps, Inf, IS, EC, EL, TR, RC, RS), O) :- !,
    wpr_loop(As, wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, H, CM, CD, Ref, TC, TT, SF, Emb, true, Py, CP, Cg, Msg, Qs, Ps, Inf, IS, EC, EL, TR, RC, RS), O).
wpr_loop(['--history-file', H0|As], wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, _, CM, CD, Ref, TC, TT, SF, Emb, Roll, Py, CP, Cg, Msg, Qs, Ps, Inf, IS, EC, EL, TR, RC, RS), O) :- !,
    wpr_loop(As, wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, H0, CM, CD, Ref, TC, TT, SF, Emb, Roll, Py, CP, Cg, Msg, Qs, Ps, Inf, IS, EC, EL, TR, RC, RS), O).
wpr_loop(['--no-history'|As], wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, _, CM, CD, Ref, TC, TT, SF, Emb, Roll, Py, CP, Cg, Msg, Qs, Ps, Inf, IS, EC, EL, TR, RC, RS), O) :- !,
    wpr_loop(As, wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, off, CM, CD, Ref, TC, TT, SF, Emb, Roll, Py, CP, Cg, Msg, Qs, Ps, Inf, IS, EC, EL, TR, RC, RS), O).
wpr_loop(['--no-cache'|As], wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, H, _, CD, Ref, TC, TT, SF, Emb, Roll, Py, CP, Cg, Msg, Qs, Ps, Inf, IS, EC, EL, TR, RC, RS), O) :- !,
    wpr_loop(As, wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, H, off, CD, Ref, TC, TT, SF, Emb, Roll, Py, CP, Cg, Msg, Qs, Ps, Inf, IS, EC, EL, TR, RC, RS), O).
wpr_loop(['--refresh-cache'|As], wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, H, CM, CD, _, TC, TT, SF, Emb, Roll, Py, CP, Cg, Msg, Qs, Ps, Inf, IS, EC, EL, TR, RC, RS), O) :- !,
    wpr_loop(As, wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, H, CM, CD, true, TC, TT, SF, Emb, Roll, Py, CP, Cg, Msg, Qs, Ps, Inf, IS, EC, EL, TR, RC, RS), O).
wpr_loop(['--cache-dir', D|As], wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, H, CM, _, Ref, TC, TT, SF, Emb, Roll, Py, CP, Cg, Msg, Qs, Ps, Inf, IS, EC, EL, TR, RC, RS), O) :- !,
    wpr_loop(As, wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, H, CM, D, Ref, TC, TT, SF, Emb, Roll, Py, CP, Cg, Msg, Qs, Ps, Inf, IS, EC, EL, TR, RC, RS), O).
wpr_loop(['--test-cmd', Cmd|As], wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, H, CM, CD, Ref, _, TT, SF, Emb, Roll, Py, CP, Cg, Msg, Qs, Ps, Inf, IS, EC, EL, TR, RC, RS), O) :- !,
    wpr_loop(As, wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, H, CM, CD, Ref, Cmd, TT, SF, Emb, Roll, Py, CP, Cg, Msg, Qs, Ps, Inf, IS, EC, EL, TR, RC, RS), O).
wpr_loop(['--name', N|As], wpr_opts(T, F, Out, M, R, Ts, _, W, C, Rep, H, CM, CD, Ref, TC, TT, SF, Emb, Roll, Py, CP, Cg, Msg, Qs, Ps, Inf, IS, EC, EL, TR, RC, RS), O) :- !,
    wpr_loop(As, wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, H, CM, CD, Ref, TC, TT, SF, Emb, Roll, Py, CP, Cg, Msg, Qs, Ps, Inf, IS, EC, EL, TR, RC, RS), O).
wpr_loop(['--sheet-file', SF0|As], wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, H, CM, CD, Ref, TC, TT, _, Emb, Roll, Py, CP, Cg, Msg, Qs, Ps, Inf, IS, EC, EL, TR, RC, RS), O) :- !,
    wpr_loop(As, wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, H, CM, CD, Ref, TC, TT, SF0, Emb, Roll, Py, CP, Cg, Msg, Qs, Ps, Inf, IS, EC, EL, TR, RC, RS), O).
wpr_loop(['--python-path', P0|As], wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, H, CM, CD, Ref, TC, TT, SF, Emb, Roll, _, CP, Cg, Msg, Qs, Ps, Inf, IS, EC, EL, TR, RC, RS), O) :- !,
    wpr_loop(As, wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, H, CM, CD, Ref, TC, TT, SF, Emb, Roll, P0, CP, Cg, Msg, Qs, Ps, Inf, IS, EC, EL, TR, RC, RS), O).
wpr_loop(['--c-path', P0|As], wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, H, CM, CD, Ref, TC, TT, SF, Emb, Roll, Py, _, Cg, Msg, Qs, Ps, Inf, IS, EC, EL, TR, RC, RS), O) :- !,
    wpr_loop(As, wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, H, CM, CD, Ref, TC, TT, SF, Emb, Roll, Py, P0, Cg, Msg, Qs, Ps, Inf, IS, EC, EL, TR, RC, RS), O).
wpr_loop(['--cocolog-path', P0|As], wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, H, CM, CD, Ref, TC, TT, SF, Emb, Roll, Py, CP, _, Msg, Qs, Ps, Inf, IS, EC, EL, TR, RC, RS), O) :- !,
    wpr_loop(As, wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, H, CM, CD, Ref, TC, TT, SF, Emb, Roll, Py, CP, P0, Msg, Qs, Ps, Inf, IS, EC, EL, TR, RC, RS), O).
wpr_loop(['--commit-message', Msg0|As], wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, H, CM, CD, Ref, TC, TT, SF, Emb, Roll, Py, CP, Cg, _, Qs, Ps, Inf, IS, EC, EL, TR, RC, RS), O) :- !,
    wpr_loop(As, wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, H, CM, CD, Ref, TC, TT, SF, Emb, Roll, Py, CP, Cg, Msg0, Qs, Ps, Inf, IS, EC, EL, TR, RC, RS), O).
wpr_loop(['--no-infer'|As], wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, H, CM, CD, Ref, TC, TT, SF, Emb, Roll, Py, CP, Cg, Msg, Qs, Ps, _, IS, EC, EL, TR, RC, RS), O) :- !,
    wpr_loop(As, wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, H, CM, CD, Ref, TC, TT, SF, Emb, Roll, Py, CP, Cg, Msg, Qs, Ps, false, IS, EC, EL, TR, RC, RS), O).
wpr_loop(['--no-edges'|As], wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, H, CM, CD, Ref, TC, TT, SF, Emb, Roll, Py, CP, Cg, Msg, Qs, Ps, Inf, IS, _, EL, TR, RC, RS), O) :- !,
    wpr_loop(As, wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, H, CM, CD, Ref, TC, TT, SF, Emb, Roll, Py, CP, Cg, Msg, Qs, Ps, Inf, IS, false, EL, TR, RC, RS), O).
wpr_loop(['--questions', X0|As], wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, H, CM, CD, Ref, TC, TT, SF, Emb, Roll, Py, CP, Cg, Msg, _, Ps, Inf, IS, EC, EL, TR, RC, RS), O) :- !,
    ( atom_number(X0, X), integer(X), X >= 0 -> true ; throw(wpr_usage('--questions: a non-negative integer')) ),
    wpr_loop(As, wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, H, CM, CD, Ref, TC, TT, SF, Emb, Roll, Py, CP, Cg, Msg, X, Ps, Inf, IS, EC, EL, TR, RC, RS), O).
wpr_loop(['--probes', X0|As], wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, H, CM, CD, Ref, TC, TT, SF, Emb, Roll, Py, CP, Cg, Msg, Qs, _, Inf, IS, EC, EL, TR, RC, RS), O) :- !,
    ( atom_number(X0, X), integer(X), X >= 0 -> true ; throw(wpr_usage('--probes: a non-negative integer')) ),
    wpr_loop(As, wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, H, CM, CD, Ref, TC, TT, SF, Emb, Roll, Py, CP, Cg, Msg, Qs, X, Inf, IS, EC, EL, TR, RC, RS), O).
wpr_loop(['--edge-limit', X0|As], wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, H, CM, CD, Ref, TC, TT, SF, Emb, Roll, Py, CP, Cg, Msg, Qs, Ps, Inf, IS, EC, _, TR, RC, RS), O) :- !,
    ( atom_number(X0, X), integer(X), X >= 0 -> true ; throw(wpr_usage('--edge-limit: a non-negative integer')) ),
    wpr_loop(As, wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, H, CM, CD, Ref, TC, TT, SF, Emb, Roll, Py, CP, Cg, Msg, Qs, Ps, Inf, IS, EC, X, TR, RC, RS), O).
wpr_loop(['--test-repairs', X0|As], wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, H, CM, CD, Ref, TC, TT, SF, Emb, Roll, Py, CP, Cg, Msg, Qs, Ps, Inf, IS, EC, EL, _, RC, RS), O) :- !,
    ( atom_number(X0, X), integer(X), X >= 0 -> true ; throw(wpr_usage('--test-repairs: a non-negative integer')) ),
    wpr_loop(As, wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, H, CM, CD, Ref, TC, TT, SF, Emb, Roll, Py, CP, Cg, Msg, Qs, Ps, Inf, IS, EC, EL, X, RC, RS), O).
wpr_loop(['--random-cases', X0|As], wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, H, CM, CD, Ref, TC, TT, SF, Emb, Roll, Py, CP, Cg, Msg, Qs, Ps, Inf, IS, EC, EL, TR, _, RS), O) :- !,
    ( atom_number(X0, X), integer(X), X >= 0 -> true ; throw(wpr_usage('--random-cases: a non-negative integer')) ),
    wpr_loop(As, wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, H, CM, CD, Ref, TC, TT, SF, Emb, Roll, Py, CP, Cg, Msg, Qs, Ps, Inf, IS, EC, EL, TR, X, RS), O).
wpr_loop(['--random-seed', X0|As], wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, H, CM, CD, Ref, TC, TT, SF, Emb, Roll, Py, CP, Cg, Msg, Qs, Ps, Inf, IS, EC, EL, TR, RC, _), O) :- !,
    ( atom_number(X0, X), integer(X) -> true ; throw(wpr_usage('--random-seed: an integer')) ),
    wpr_loop(As, wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, H, CM, CD, Ref, TC, TT, SF, Emb, Roll, Py, CP, Cg, Msg, Qs, Ps, Inf, IS, EC, EL, TR, RC, X), O).
wpr_loop(['--infer-seconds', X0|As], wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, H, CM, CD, Ref, TC, TT, SF, Emb, Roll, Py, CP, Cg, Msg, Qs, Ps, Inf, _, EC, EL, TR, RC, RS), O) :- !,
    ( atom_number(X0, X), number(X), X > 0 -> true ; throw(wpr_usage('--infer-seconds: a positive number')) ),
    wpr_loop(As, wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, H, CM, CD, Ref, TC, TT, SF, Emb, Roll, Py, CP, Cg, Msg, Qs, Ps, Inf, X, EC, EL, TR, RC, RS), O).
wpr_loop(['--method', M|As], wpr_opts(T, F, Out, _, R, Ts, N, W, C, Rep, H, CM, CD, Ref, TC, TT, SF, Emb, Roll, Py, CP, Cg, Msg, Qs, Ps, Inf, IS, EC, EL, TR, RC, RS), O) :- !,
    ( memberchk(M, [plan, derive]) -> true ; throw(wpr_usage('--method: plan or derive')) ),
    wpr_loop(As, wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, H, CM, CD, Ref, TC, TT, SF, Emb, Roll, Py, CP, Cg, Msg, Qs, Ps, Inf, IS, EC, EL, TR, RC, RS), O).
wpr_loop(['--repairs', R0|As], wpr_opts(T, F, Out, M, _, Ts, N, W, C, Rep, H, CM, CD, Ref, TC, TT, SF, Emb, Roll, Py, CP, Cg, Msg, Qs, Ps, Inf, IS, EC, EL, TR, RC, RS), O) :- !,
    ( atom_number(R0, R), integer(R), R >= 0 -> true ; throw(wpr_usage('--repairs: a non-negative integer')) ),
    wpr_loop(As, wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, H, CM, CD, Ref, TC, TT, SF, Emb, Roll, Py, CP, Cg, Msg, Qs, Ps, Inf, IS, EC, EL, TR, RC, RS), O).
wpr_loop(['--targets', L0|As], wpr_opts(T, F, Out, M, R, _, N, W, C, Rep, H, CM, CD, Ref, TC, TT, SF, Emb, Roll, Py, CP, Cg, Msg, Qs, Ps, Inf, IS, EC, EL, TR, RC, RS), O) :- !,
    split_string(L0, ",", " ", Parts),
    findall(A, ( member(S, Parts), atom_string(A, S) ), Ts),
    (   Ts \== [], forall(member(A, Ts), memberchk(A, [cocolog, python, c, cicilang]))
    ->  true
    ;   throw(wpr_usage('--targets: a list of cocolog, python, c and cicilang'))
    ),
    wpr_loop(As, wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, H, CM, CD, Ref, TC, TT, SF, Emb, Roll, Py, CP, Cg, Msg, Qs, Ps, Inf, IS, EC, EL, TR, RC, RS), O).
wpr_loop(['--test-timeout', T0|As], wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, H, CM, CD, Ref, TC, _, SF, Emb, Roll, Py, CP, Cg, Msg, Qs, Ps, Inf, IS, EC, EL, TR, RC, RS), O) :- !,
    ( atom_number(T0, TT), integer(TT), TT > 0 -> true ; throw(wpr_usage('--test-timeout: a positive integer of milliseconds')) ),
    wpr_loop(As, wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, H, CM, CD, Ref, TC, TT, SF, Emb, Roll, Py, CP, Cg, Msg, Qs, Ps, Inf, IS, EC, EL, TR, RC, RS), O).
wpr_loop([X|_], _, _) :-
    (   clause(wpr_loop([X|As], _, _), _), nonvar(As)
    ->  format(atom(Why), '~w needs a value', [X])
    ;   format(atom(Why), 'unknown argument ~w', [X])
    ),
    throw(wpr_usage(Why)).

wpr_ensure_dir(Dir) :-
    (   catch(make_directory(Dir), _, fail) -> true ; true ).

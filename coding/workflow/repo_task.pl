%% coding/workflow/repo_task.pl -- repository task charter runner.
%%
%% workflow_repo_task_run(+Spec, +Options, -Report)
%%
%% Spec is a JSON object describing a bounded repository task:
%%   {"id":"B-1", "objective":"...", "repo":"/path/to/repo",
%%    "write_dir":"optional/relative", "test_cmd":"...",
%%    "revision":"optional full HEAD", "select":"NOTDONE item text",
%%    "notdone_file":"NOTDONE.md",
%%    "prompt":"...", "name":"func", "paths":{...}, "sheets":{...},
%%    "commit_message":"...", "targets":["python"], ...}
%% or a non-empty "tasks" list in the same shape as workflow_bundle_run.
%% The runner records repository/charter/selection evidence, executes the
%% task bundle with shared test command and optional commit/rollback, and
%% writes charter.json, selection.json and task.json closure evidence.

:- use_module('coding/workflow/prompt_workflow.pl').
:- use_module(library(json)).
:- use_module(library(os)).
:- use_module(library(process)).

workflow_repo_task_run(Spec, Options, Report) :-
    get_time(TStart),
    rt_out_dir(Options, Out),
    wp_ensure_dir(Out),
    rt_prepare(Spec, Options, Out, Prep),
    (   Prep = prep_error(Id, Obj, Repo, Error)
    ->  rt_fail_report(TStart, Out, Id, Obj, Repo, Error, Report)
    ;   Prep = prep(Id, Obj, Repo, WriteDir, TestCmd, CommitMsg,
                   BundleJson, BundleOpts, GitBefore, Selection),
        catch(rt_discover(Repo, WriteDir, Spec, BundleJson, DiscoveryJson), _,
              DiscoveryJson = json([tracked_count-0, symbols-[], target_files-[], related_files-[], test_files-[], manifests-[]])),
        wp_write_json_file(Out, 'discovery.json', DiscoveryJson),
        catch(workflow_bundle_run(BundleJson, BundleOpts, BR), E,
              ( format(atom(Msg), 'bundle raised ~q', [E]),
                BR = wp_report(false,
                               json([pass- @(false), faults-[Msg]]),
                               json([calls-0, prompt_tokens-0,
                                     completion_tokens-0, seconds-0]),
                               bundle, 0, Out) )),
        %% Bundle tokens are authoritative for both task and test model calls.
        rt_git_info(Repo, GitAfter),
        BR = wp_report(BPass, BQ, BUsage, _BSrc, _BSec, _BOut),
        ( BPass == true -> Pass = true ; Pass = false ),
        rt_build_closure(Out, Id, Obj, Repo, WriteDir, TestCmd, CommitMsg,
                         BundleJson, Selection, DiscoveryJson,
                         GitBefore, GitAfter, Pass, BQ, BUsage, TStart,
                         Report)
    ).

rt_fail_report(TStart, Out, Id, Obj, Repo, Error, Report) :-
    get_time(TEnd),
    Total0 is TEnd - TStart,
    TotalSec is round(Total0 * 1000) / 1000,
    Zero = json([calls-0, prompt_tokens-0, completion_tokens-0, seconds-0]),
    BQ = json([pass- @(false)]),
    GitEmpty = json([root-'', head-'', branch-'', status-[], dirty- @(false)]),
    NoDiscovery = json([tracked_count-0, symbols-[], target_files-[], related_files-[], test_files-[], manifests-[]]),
    wp_write_json_file(Out, 'discovery.json', NoDiscovery),
    rt_write_closure(Out, Id, Obj, Repo, '', '', '', json([]), @(null),
                     NoDiscovery, GitEmpty, GitEmpty, false, BQ, Zero,
                     TotalSec, Error, QualityJson),
    Report = wp_report(false, QualityJson, Zero, repo_task, TotalSec, Out).

rt_build_closure(Out, Id, Obj, Repo, WriteDir, TestCmd, CommitMsg,
                 BundleJson, Selection, DiscoveryJson, GitBefore, GitAfter,
                 Pass, BQ, Usage, TStart, Report) :-
    get_time(TEnd),
    Total0 is TEnd - TStart,
    TotalSec is round(Total0 * 1000) / 1000,
    rt_write_closure(Out, Id, Obj, Repo, WriteDir, TestCmd, CommitMsg,
                     BundleJson, Selection, DiscoveryJson, GitBefore,
                     GitAfter, Pass, BQ, Usage, TotalSec, '', QualityJson),
    Report = wp_report(Pass, QualityJson, Usage, repo_task, TotalSec, Out).

rt_write_closure(Out, Id, Obj, Repo, WriteDir, TestCmd, CommitMsg, BundleJson,
                 Selection, DiscoveryJson, GitBefore, GitAfter, Pass, BQ,
                 Usage, TotalSec, Error, QualityJson) :-
    wp_bool_json(Pass, PassJ),
    rt_quality(Out, Id, Obj, Repo, WriteDir, TestCmd, CommitMsg, BundleJson,
               Selection, DiscoveryJson, GitBefore, GitAfter, PassJ, BQ,
               Usage, TotalSec, Error, QualityJson),
    wp_json_get(QualityJson, revision_before, '', HeadB),
    wp_json_get(QualityJson, revision_after, '', HeadA),
    wp_json_get(QualityJson, branch_before, '', BranchB),
    wp_json_get(QualityJson, branch_after, '', BranchA),
    wp_json_get(QualityJson, status_before, [], StatusB),
    wp_json_get(QualityJson, status_after, [], StatusA),
    wp_json_get(QualityJson, git, json([]), GitOut),
    wp_json_get(QualityJson, git_committed, @(false), GitCommitted),
    wp_json_get(QualityJson, test_pass, @(false), TestPass),
    wp_json_get(QualityJson, rolled_back, @(false), RolledBack),
    wp_json_get(QualityJson, tasks_requested, 0, Req),
    wp_json_get(QualityJson, tasks_completed, 0, Comp),
    Charter = json([tool-bugyguard, kind-'repo-task', task_id-Id,
                    objective-Obj, repository-Repo,
                    revision_before-HeadB, branch_before-BranchB,
                    status_before-StatusB, workspace-WriteDir,
                    test_cmd-TestCmd, commit_message-CommitMsg,
                    selection-Selection, discovery-DiscoveryJson,
                    tasks_requested-Req, tasks_completed-Comp]),
    wp_write_json_file(Out, 'charter.json', Charter),
    wp_write_json_file(Out, 'selection.json', Selection),
    TaskJson = json([tool-bugyguard, kind-'repo-task', task_id-Id,
                     objective-Obj, repository-Repo,
                     revision_before-HeadB, revision_after-HeadA,
                     branch_before-BranchB, branch_after-BranchA,
                     status_before-StatusB, status_after-StatusA,
                     selection-Selection, discovery-DiscoveryJson,
                     pass-PassJ, bundle_pass-PassJ, test_pass-TestPass,
                     rolled_back-RolledBack, git_committed-GitCommitted,
                     commit_message-CommitMsg, git-GitOut,
                     tokens-Usage, total_seconds-TotalSec, error-Error,
                     artifacts-json([charter-'charter.json',
                                     selection-'selection.json',
                                     discovery-'discovery.json',
                                     bundle_report-'report.json',
                                     tests-'tests.json',
                                     tests_log-'tests.log',
                                     tasks-'tasks/',
                                     git-'git.json',
                                     rollback-'rollback.json'])]),
    wp_write_json_file(Out, 'task.json', TaskJson).

rt_quality(Out, Id, Obj, Repo, WriteDir, _TestCmd, _CommitMsg, _BundleJson,
           Selection, DiscoveryJson, GitBefore, GitAfter, PassJ, BQ, Usage,
           TotalSec, Error, QualityJson) :-
    wp_json_get(GitBefore, head, '', HeadB),
    wp_json_get(GitBefore, branch, '', BranchB),
    wp_json_get(GitBefore, status, [], StatusB),
    wp_json_get(GitAfter, head, '', HeadA),
    wp_json_get(GitAfter, branch, '', BranchA),
    wp_json_get(GitAfter, status, [], StatusA),
    wp_json_get(BQ, task_count, 0, Req),
    wp_json_get(BQ, tasks_completed, 0, Comp),
    wp_json_get(BQ, tasks, [], TaskRows),
    wp_json_get(BQ, test_pass, @(false), TestPass),
    wp_json_get(BQ, test, json([]), TestOut),
    wp_json_get(BQ, rolled_back, @(false), RolledBack),
    wp_json_get(BQ, rollback, [], RollbackRows),
    wp_json_get(BQ, git, json([]), GitOut),
    wp_json_get(BQ, git_committed, @(false), GitCommitted),
    wp_json_get(BQ, limits, json([]), LimitsOut),
    ( BQ = json(_) -> BundlePass = PassJ ; BundlePass = @(false) ),
    QualityJson = json([pass-PassJ, kind-'repo-task', task_id-Id,
                        objective-Obj, repository-Repo, workspace-WriteDir,
                        revision_before-HeadB, revision_after-HeadA,
                        branch_before-BranchB, branch_after-BranchA,
                        status_before-StatusB, status_after-StatusA,
                        selection-Selection, discovery-DiscoveryJson,
                        tasks_requested-Req, tasks_completed-Comp,
                        tasks-TaskRows, test_pass-TestPass,
                        test-TestOut, rolled_back-RolledBack,
                        rollback-RollbackRows, git-GitOut,
                        git_committed-GitCommitted, limits-LimitsOut,
                        bundle_pass-BundlePass, error-Error,
                        tokens-Usage, total_seconds-TotalSec,
                        artifacts-Out]).

%% ---- preparation -------------------------------------------------------

rt_out_dir(Options, Out) :-
    wp_opt(Options, out, '', Out0),
    (   Out0 == ''
    ->  get_time(T), Ti is round(T),
        format(atom(Out), 'coding/workflow/runs/task-~d', [Ti])
    ;   Out = Out0
    ).

rt_prepare(Spec, Options, Out, Prep) :-
    (   Spec = json(_)
    ->  rt_spec_atom(Spec, id, task, Id),
        rt_spec_atom(Spec, objective, '', Obj0),
        rt_spec_atom(Spec, prompt, '', Prompt),
        rt_spec_atom(Spec, repo, '', R1),
        rt_spec_atom(Spec, repository, '', R2),
        ( R1 == '' -> RepoRaw = R2 ; RepoRaw = R1 ),
        ( RepoRaw == '' -> Repo = '' ; rt_abs_path(RepoRaw, Repo) ),
        rt_objective(Obj0, Prompt, Spec, Obj),
        catch(rt_build(Spec, Options, Out, Id, Obj, Repo, Prep),
              rt_error(Msg),
              Prep = prep_error(Id, Obj, Repo, Msg))
    ;   Prep = prep_error(task, '', '', 'task must be a JSON object')
    ).

rt_build(Spec, Options, Out, Id, Obj, Repo,
         prep(Id, Obj, Repo, WriteDir, TestCmd, CommitMsg,
              BundleJson, BundleOpts, GitBefore, Selection)) :-
    rt_need(Repo \== '', 'task requires "repo"'),
    rt_need(exists_directory(Repo), 'repository directory does not exist'),
    rt_need(rt_git_info(Repo, GitBefore),
            'repository is not a git repository'),
    rt_spec_atom(Spec, revision, '', Rev),
    (   Rev == ''
    ->  true
    ;   wp_json_get(GitBefore, head, '', Head),
        ( Head == Rev -> true
        ; sub_atom(Head, 0, _, _, Rev) -> true
        ; throw(rt_error('repository revision does not match'))
        )
    ),
    rt_need(Obj \== '', 'task requires "objective" or a prompt'),
    rt_spec_atom(Spec, test_cmd, '', TestCmd),
    rt_need(TestCmd \== '', 'task requires "test_cmd"'),
    rt_spec_atom(Spec, write_dir, '', WD0),
    (   WD0 == ''
    ->  WriteDir = Repo
    ;   rt_resolve_under(Repo, WD0, WriteDir)
    ),
    wp_ensure_dir(WriteDir),
    rt_spec_atom(Spec, commit_message, '', CommitMsg),
    rt_spec_atom(Spec, select, '', Sel0),
    rt_spec_atom(Spec, notdone_select, '', Sel1),
    ( Sel0 == '' -> SelQ = Sel1 ; SelQ = Sel0 ),
    (   SelQ == ''
    ->  Selection = @(null)
    ;   rt_spec_atom(Spec, notdone_file, 'NOTDONE.md', NDF0),
        rt_resolve_under(Repo, NDF0, NDFile),
        rt_need(rt_select_notdone(NDFile, SelQ, Selection),
                'NOTDONE selection was not found')
    ),
    rt_bundle_json(Spec, BundleJson),
    rt_spec_timeout(Spec, Timeout),
    rt_optional_opts(Spec, Extra),
    Base = [out(Out), write_dir(WriteDir), test_cmd(TestCmd),
            test_timeout(Timeout), name(Id)|Extra],
    append(Options, Base, BundleOpts).

rt_need(Goal, Msg) :-
    ( catch(Goal, _, fail) -> true ; throw(rt_error(Msg)) ).

rt_objective(Obj0, Prompt, Spec, Obj) :-
    (   Obj0 \== ''
    ->  Obj = Obj0
    ;   Prompt \== ''
    ->  Obj = Prompt
    ;   wp_json_get(Spec, tasks, [], Tasks),
        is_list(Tasks),
        member(T, Tasks), T = json(_),
        wp_json_get(T, prompt, '', P2),
        rt_atom(P2, Obj),
        Obj \== ''
    ->  true
    ;   Obj = ''
    ).

rt_bundle_json(Spec, BundleJson) :-
    wp_json_get(Spec, tasks, [], Tasks),
    (   is_list(Tasks), Tasks \== [],
        forall(member(T, Tasks), T = json(_))
    ->  BundleJson = json([tasks-Tasks])
    ;   wp_json_get(Spec, prompt, '', P0),
        rt_atom(P0, Prompt),
        Prompt \== ''
    ->  BundleJson = json([tasks-[Spec]])
    ;   throw(rt_error('task needs "prompt" or a non-empty "tasks" list'))
    ).

rt_spec_timeout(Spec, Timeout) :-
    wp_json_get(Spec, test_timeout, 120000, T0),
    ( integer(T0), T0 > 0 -> Timeout = T0 ; Timeout = 120000 ).

%% ---- spec options ------------------------------------------------------

rt_optional_opts(Spec, Opts) :-
    findall(O, rt_optional_one(Spec, O), Opts).

rt_optional_one(Spec, commit_message(A)) :-
    rt_present(Spec, commit_message, V), rt_atom(V, A), A \== ''.
rt_optional_one(Spec, targets(Ts)) :-
    rt_present(Spec, targets, V), rt_targets_value(V, Ts).
rt_optional_one(Spec, method(M)) :-
    rt_present(Spec, method, V), rt_atom(V, M), memberchk(M, [plan, derive]).
rt_optional_one(Spec, repairs(N)) :-
    rt_present(Spec, repairs, V), integer(V), V >= 0, N = V.
rt_optional_one(Spec, questions(N)) :-
    rt_present(Spec, questions, V), integer(V), V >= 0, N = V.
rt_optional_one(Spec, probes(N)) :-
    rt_present(Spec, probes, V), integer(V), V >= 0, N = V.
rt_optional_one(Spec, edge_limit(N)) :-
    rt_present(Spec, edge_limit, V), integer(V), V >= 0, N = V.
rt_optional_one(Spec, test_repairs(N)) :-
    rt_present(Spec, test_repairs, V), integer(V), V >= 0, N = V.
rt_optional_one(Spec, infer_seconds(N)) :-
    rt_present(Spec, infer_seconds, V), number(V), V > 0, N = V.
rt_optional_one(Spec, infer(B)) :-
    rt_present(Spec, infer, V), rt_bool(V, B).
rt_optional_one(Spec, check_edges(B)) :-
    rt_present(Spec, check_edges, V), rt_bool(V, B).
rt_optional_one(Spec, replace(B)) :-
    rt_present(Spec, replace, V), rt_bool(V, B).
rt_optional_one(Spec, embed(B)) :-
    rt_present(Spec, embed, V), rt_bool(V, B).
rt_optional_one(Spec, rollback_on_failure(B)) :-
    rt_present(Spec, rollback_on_failure, V), rt_bool(V, B).
rt_optional_one(Spec, refresh_cache(B)) :-
    rt_present(Spec, refresh_cache, V), rt_bool(V, B).
rt_optional_one(Spec, cache(Mode)) :-
    rt_present(Spec, cache, V),
    (   memberchk(V, [off, false, no, @(false)])
    ->  Mode = off
    ;   Mode = auto
    ).
rt_optional_one(Spec, cache_dir(A)) :-
    rt_present(Spec, cache_dir, V), rt_atom(V, A), A \== ''.
rt_optional_one(Spec, history_file(A)) :-
    rt_present(Spec, history_file, V), rt_atom(V, A), A \== ''.
rt_optional_one(Spec, paths(V)) :-
    rt_present(Spec, paths, V), V = json(_).

rt_present(Spec, Key, Value) :-
    Spec = json(Pairs),
    memberchk(Key-Value, Pairs).

rt_targets_value(V, Ts) :-
    is_list(V),
    findall(T, ( member(X, V), rt_target_atom(X, T) ), Ts),
    Ts \== [].

rt_target_atom(X, T) :-
    ( atom(X) -> A = X ; string(X) -> atom_string(A, X) ; fail ),
    downcase_atom(A, T),
    memberchk(T, [cocolog, python, c]).

rt_bool(V, B) :-
    ( memberchk(V, [@(true), true, on, yes]) -> B = true ; B = false ).

rt_spec_atom(Spec, Key, Default, A) :-
    wp_json_get(Spec, Key, Default, V),
    (   atom(V) -> A = V
    ;   string(V) -> atom_string(A, V)
    ;   A = Default
    ).

rt_atom(X, A) :-
    ( atom(X) -> A = X ; string(X) -> atom_string(A, X) ; number(X) -> format(atom(A), '~w', [X]) ; fail ).

rt_abs_path(Path, Abs) :-
    (   sub_atom(Path, 0, 1, _, '/')
    ->  Abs = Path
    ;   working_directory(Cwd, Cwd),
        (   Cwd == '/'
        ->  atom_concat('/', Path, Abs)
        ;   atom_concat(Cwd, '/', C1), atom_concat(C1, Path, Abs)
        )
    ).

rt_resolve_under(Base, Path, Abs) :-
    (   sub_atom(Path, 0, 1, _, '/')
    ->  Abs = Path
    ;   atom_concat(Base, '/', B1), atom_concat(B1, Path, Abs)
    ).

%% ---- repository discovery ----------------------------------------------

rt_discover(Repo, WriteDir, Spec, BundleJson, DiscoveryJson) :-
    (   rt_git_run(Repo, 'ls-files', 0, LsOut) -> rt_lines(LsOut, Tracked)
    ;   Tracked = []
    ),
    length(Tracked, TrackedCount),
    rt_discover_symbols(BundleJson, Spec, Symbols),
    rt_discover_targets(Spec, BundleJson, WriteDir, TargetRows),
    rt_discover_related(Repo, Tracked, Symbols, Related0),
    findall(F, ( member(F, Tracked), rt_is_test_file(F) ), TestFiles0),
    sort(TestFiles0, TestFiles1),
    rt_cap_list(TestFiles1, 60, TestFiles),
    rt_discover_manifests(Tracked, Manifests),
    DiscoveryJson = json([tracked_count-TrackedCount,
                          symbols-Symbols,
                          target_files-TargetRows,
                          related_files-Related0,
                          test_files-TestFiles,
                          manifests-Manifests]).

rt_discover_symbols(BundleJson, Spec, Symbols) :-
    wp_json_get(BundleJson, tasks, [], Tasks),
    findall(N,
            ( member(T, Tasks), T = json(_),
              (   wp_json_get(T, name, '', N0), rt_atom(N0, N), N \== ''
              ;   wp_json_get(T, prompt, '', P0), rt_atom(P0, P),
                  catch(dv_task_signature(P, sig(N, _, _)), _, fail),
                  N \== ''
              )
            ),
            Syms0),
    (   Syms0 == []
    ->  wp_json_get(Spec, name, '', N1), rt_atom(N1, N2),
        ( N2 == '' -> Symbols = [] ; Symbols = [N2] )
    ;   sort(Syms0, Symbols)
    ).

rt_discover_targets(Spec, BundleJson, WriteDir, Rows) :-
    findall(Path,
            ( rt_spec_paths(Spec, Ps0),
              member(Path, Ps0)
            ),
            Paths0),
    findall(Path,
            ( wp_json_get(BundleJson, tasks, [], Tasks),
              member(T, Tasks), T = json(_),
              rt_spec_paths(T, Ps1),
              member(Path, Ps1)
            ),
            Paths1),
    append(Paths0, Paths1, All),
    sort(All, Paths),
    findall(Row,
            ( member(Path, Paths),
              rt_resolve_under(WriteDir, Path, Full),
              ( exists_file(Full) -> Exists = @(true) ; Exists = @(false) ),
              Row = json([path-Path, exists-Exists])
            ),
            Rows).

rt_spec_paths(Spec, Paths) :-
    (   rt_present(Spec, paths, json(Pairs))
    ->  findall(P, ( member(_-V, Pairs), rt_atom(V, P), P \== '' ), Paths)
    ;   Paths = []
    ).

rt_discover_related(Repo, Tracked, Symbols, Related) :-
    findall(F,
            ( member(S, Symbols),
              (   rt_git_grep(Repo, S, Files) -> true ; Files = [] ),
              member(F, Files)
            ),
            Hits),
    findall(F,
            ( member(F, Tracked),
              member(S, Symbols),
              downcase_atom(F, LF), downcase_atom(S, LS),
              sub_atom(LF, _, _, _, LS)
            ),
            NameHits),
    append(Hits, NameHits, All),
    sort(All, Related0),
    rt_cap_list(Related0, 60, Related).

rt_git_grep(Repo, Symbol, Files) :-
    codegen_shell_quote(Repo, QRepo),
    codegen_shell_quote(Symbol, QSym),
    format(atom(Cmd), 'git -C ~w grep -l -F -- ~w 2>/dev/null', [QRepo, QSym]),
    catch(proc_run(Cmd, 30000, Codes, Exit), _, (Codes = [], Exit = 127)),
    (   integer(Exit), Exit =:= 0
    ->  atom_codes(Out0, Codes),
        rt_lines(Out0, Files)
    ;   Files = []
    ).

rt_is_test_file(File) :-
    downcase_atom(File, Lower),
    (   sub_atom(Lower, _, _, _, 'test')
    ;   sub_atom(Lower, _, _, _, 'spec')
    ).

rt_discover_manifests(Tracked, Manifests) :-
    Known = ['requirements.txt', 'pyproject.toml', 'setup.py', 'setup.cfg',
             'package.json', 'Cargo.toml', 'go.mod', 'Makefile',
             'CMakeLists.txt', 'pytest.ini', 'tox.ini'],
    findall(F,
            ( member(F, Tracked),
              (   member(K, Known), ( F == K ; sub_atom(F, _, _, 0, K) )
              ;   sub_atom(F, 0, _, _, '.github/workflows/')
              )
            ),
            Ms0),
    sort(Ms0, Manifests).

rt_cap_list(L, Max, Out) :-
    length(L, N),
    (   N =< Max -> Out = L
    ;   length(Out, Max), append(Out, _, L)
    ).

%% ---- git evidence ------------------------------------------------------

rt_git_info(Repo, json([root-Root, head-Head, branch-Branch,
                        status-StatusLines, dirty-DirtyJ])) :-
    rt_git_run(Repo, 'rev-parse --show-toplevel', 0, Root),
    Root \== '',
    rt_git_run(Repo, 'rev-parse HEAD', 0, Head),
    Head \== '',
    (   rt_git_run(Repo, 'branch --show-current', 0, Branch0) -> true
    ;   Branch0 = '', Branch = ''
    ),
    ( var(Branch) -> Branch = Branch0 ; true ),
    rt_git_run(Repo, 'status --porcelain', 0, Status0),
    rt_lines(Status0, StatusLines),
    ( StatusLines == [] -> DirtyJ = @(false) ; DirtyJ = @(true) ).

rt_git_run(Dir, Args, Expect, OutAtom) :-
    codegen_shell_quote(Dir, QDir),
    format(atom(Cmd), 'git -C ~w ~w 2>&1', [QDir, Args]),
    catch(proc_run(Cmd, 30000, Codes, Exit0), E,
          ( Codes = [], Exit0 = error(E) )),
    ( integer(Exit0) -> Exit = Exit0 ; Exit = 127 ),
    Exit =:= Expect,
    atom_codes(Out0, Codes),
    rt_trim(Out0, OutAtom).

rt_trim(A, T) :-
    (   catch(( atom_string(A, S),
                split_string(S, "", " \t\r\n", [T0]),
                atom_string(T, T0) ), _, fail)
    ->  true
    ;   T = A
    ).

rt_lines(Atom, Lines) :-
    atom_string(Atom, S),
    split_string(S, "\n", "\r", Raw),
    findall(A, ( member(X, Raw), atom_string(A, X), A \== '' ), Lines).

%% ---- NOTDONE selection ------------------------------------------------

rt_select_notdone(File, Needle0, json([file-File, query-Needle,
                                       matched- @(true), line-Index,
                                       lines-Count, text-ItemText])) :-
    rt_atom(Needle0, Needle),
    catch(read_file_to_codes(File, Codes), _, fail),
    atom_codes(Text, Codes),
    rt_lines(Text, Lines),
    rt_find_item(Lines, Needle, 1, Taken, Index),
    atomic_list_concat(Taken, '\n', ItemText),
    length(Taken, Count).

rt_find_item([Line|Rest], Needle, I, Taken, I) :-
    rt_notdone_line_match(Line, Needle), !,
    rt_collect_item(Rest, [Line], Taken).
rt_find_item([_|Rest], Needle, I, Taken, Idx) :-
    I1 is I + 1,
    rt_find_item(Rest, Needle, I1, Taken, Idx).

rt_notdone_line_match(Line, Needle) :-
    atom(Line),
    sub_atom(Line, 0, 1, _, '-'),
    sub_atom(Line, _, _, _, Needle).

rt_collect_item([Line|Rest], Acc, Taken) :-
    rt_cont_line(Line), !,
    append(Acc, [Line], Acc1),
    rt_collect_item(Rest, Acc1, Taken).
rt_collect_item(_, Acc, Acc).

rt_cont_line(Line) :-
    atom(Line),
    Line \== '',
    sub_atom(Line, 0, 1, _, C),
    ( C == ' ' ; C == '\t' ).

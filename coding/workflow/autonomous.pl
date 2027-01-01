%% coding/workflow/autonomous.pl -- Bugyguard autonomous progression runner.
%%
%% Integrates the existing reasoning-owned repository loop (coding/repo/pick.pl)
%% into a scored, reproducible Bugyguard run. The model writes no implementation:
%% the loop selects a bounded task from the repository's own open-work list,
%% derives/applies reasoning rules, repairs and makes a tested repository step.
%%
%%     workflow_autonomous_run(+Spec, +Options, -Report)
%%
%% Spec JSON: repo, out (or option out; a directory with no run in it yet),
%% rounds (2), jobs (2), review_secs (0), commit (true|false), rules_file
%% (optional; a widening knowledge database). null is as if a field were not
%% there; a value of another type is refused by the name of its field.
%% The runner materialises no repository itself: the caller gives a checkout
%% with no uncommitted change, or the run is refused before the loop starts.
%%
%% The repository changes by the loop's own steps alone, each one commit of
%% its files. With commit false the step is a commit of its clone
%% (OUT/1/mend/step) and the repository stays as it is. A repair that the
%% loop refuses to make a step of (a red proof, a lost program) stays a tree
%% below OUT, named in the summary: the run never puts it into the
%% repository, and its round is not done.

:- use_module('coding/repo/pick.pl').
:- use_module('coding/workflow/prompt_workflow.pl').
:- use_module(library(json)).
:- use_module(library(os)).
:- use_module(library(process)).

%% Every run has a report: where it cannot begin or go on, the reason is its
%% error. In a directory that is refused nothing is written, and its name is ''.
workflow_autonomous_run(Spec, Options, Report) :-
    get_time(T0),
    aut_out(Spec, Options, Out),
    (   catch(( aut_own_out(Spec, Out), aut_run(Spec, Out, T0, Report0) ), E,
              ( aut_error_text(E, Msg), wp_out_for(E, Out, Place),
                aut_fail_report(Spec, Place, T0, Msg, Report0) ))
    ->  Report = Report0
    ;   aut_fail_report(Spec, Out, T0, 'the autonomous run failed without a result', Report)
    ).

aut_need(Goal, _) :- call(Goal), !.
aut_need(_, Msg) :- throw(aut_error(Msg)).

%% The caller's directory, the spec's, or a new one.
aut_out(Spec, Options, Out) :-
    wp_opt(Options, out, '', Opt0), aut_atom(Opt0, Opt),
    aut_given(Spec, out, '', Own0), aut_atom(Own0, Own),
    ( member(Raw, [Opt, Own]), Raw \== '' -> aut_abs(Raw, Out) ; wp_runs_dir(autonomous, Out) ).

aut_own_out(Spec, Out) :-
    atom_concat(Out, '/1', Round1),         % the loop makes its clones there, each once
    (   exists_directory(Round1)
    ->  throw(wp_bad_paths('the output directory has the rounds of an earlier run: name another one'))
    ;   true
    ),
    aut_given(Spec, repo, '', Repo0), aut_atom(Repo0, Repo),
    wp_own_out(Out, Repo, ['summary.json', 'rounds.jsonl', 'report.md', 'test.log']).

aut_given(Spec, Key, Default, Value) :-
    ( Spec = json(Ps), memberchk(Key-V, Ps), V \== @(null) -> Value = V ; Value = Default ).

%% Read as the default, rounds 0 would make two rounds, and two commits.
aut_count(Spec, Key, Least, Default, N) :-
    aut_given(Spec, Key, Default, N0),
    (   integer(N0), N0 >= Least -> N = N0
    ;   format(atom(M), '"~w" must be a whole number, ~d or more, not ~q', [Key, Least, N0]), throw(aut_error(M))
    ).

aut_run(Spec, Out, T0, Report) :-
    aut_need(Spec = json(_), 'the spec must be a JSON object'),
    aut_given(Spec, repo, '', Repo0), aut_atom(Repo0, RepoRaw),
    aut_need(RepoRaw \== '', 'no repo is given'), aut_abs(RepoRaw, Repo),
    aut_need(exists_directory(Repo), 'the repository does not exist'),
    aut_count(Spec, rounds, 1, 2, Rounds),
    aut_count(Spec, jobs, 1, 2, Jobs),
    aut_count(Spec, review_secs, 0, 0, Review),
    wp_switch(Spec, commit, true, Commit),
    %% the loop writes both paths between quotes into its commands
    aut_need(\+ ( member(P, [Repo, Out]), sub_atom(P, _, 1, _, '\'') ),
             'the path of the repository or of the output directory has a quote'),
    wp_ensure_dir(Out),
    aut_need(exists_directory(Out), 'the output directory cannot be made'),
    aut_git(Repo, 'rev-parse HEAD', BaseRev),
    aut_need(BaseRev \== '', 'the repository has no commit that git can read'),
    aut_need(aut_status(Repo, StatusBefore), 'git cannot read the state of the repository'),
    aut_need(StatusBefore == [],
             'the repository has changes that are not committed: commit them, or give the run a clone'),
    aut_tool_env,
    Work = Out, % pick_rounds writes under W/1, W/2
    aut_rules_setup(Spec, Out, RulesInfo),
    Opts = [work(Work), jobs(Jobs), review(Review), commit(Commit),
            asked(2), pieces(1), cases(no)],
    %% The loop asks no model, and it builds and tests what the repository has:
    %% this process has no keys while it runs.
    codegen_env_keys('', Keys),
    findall(Key-Was, ( member(Key, Keys), catch(getenv(Key, Was), _, fail) ), Held),
    setup_call_cleanup(forall(member(Key1-_, Held), unsetenv(Key1)),
        (   catch(pick_rounds(Repo, Opts, Rounds, Dones), E,
                  ( aut_error_text(E, Msg), Dones = [stopped(Msg)] ))
        ->  true
        ;   Dones = [stopped('loop failed without result')]
        ),
        forall(member(Key2-Was2, Held), setenv(Key2, Was2))),
    aut_refused(Dones, RefusedInfo),
    findall(RoundJson,
            ( nth1(I, Dones, D),
              aut_round_json(I, D, RoundJson)
            ),
            RoundRows),
    length(RoundRows, NRounds),
    wp_file(Out, 'rounds.jsonl', RoundsFile),
    Unwritten = 'the report cannot be written in the output directory; what the loop has committed stays in the repository',
    aut_need(aut_write_jsonl(RoundsFile, RoundRows), Unwritten),
    findall(1, ( member(D, Dones), nonvar(D), D = done(_,_,_) ), DoneOnes),
    length(DoneOnes, NDone),
    ( NDone > 0 -> AllDone = true ; AllDone = false ),
    findall(C, ( member(D, Dones), nonvar(D), D = done(_,_,step(_,C,_,_)) ), Commits),
    findall(V, ( member(D, Dones), nonvar(D), D = done(_,_,step(V,_,_,_)) ), Versions),
    findall(json([verdict-Status, detail-DetailA]),
            ( member(D, Dones), nonvar(D), D = done(_,_,step(_,_,Vs,_)),
              member(v(review, Status, Detail), Vs),
              aut_safe_atom(Detail, DetailA) ), ReviewRows),
    ( ReviewRows = [ReviewJson|_] -> true ; ReviewJson = json([verdict-not_run]) ),
    aut_git(Repo, 'rev-parse HEAD', FinalRev),
    aut_git(Repo, 'log -1 --format=%s', HeadSubject0),
    atom_codes(HeadSubject0, HsCs0), wp_text_codes(HsCs0, HsCs), atom_codes(HeadSubject, HsCs),
    aut_step_tree(Commit, Repo, Out, Dones, TestTree),
    aut_test(TestTree, Out, TestJson, TestPass),
    ( AllDone == true, TestPass == passed -> FinalPass = true ; FinalPass = false ),
    wp_json_get(TestJson, exit, 0, TestExit),
    aut_why(AllDone, TestPass, TestExit, RoundRows, Error),
    aut_bool_pass(FinalPass, PassJ), aut_bool_pass(Commit, CommitJ),
    ( Commit == true -> DryJ = @(false) ; DryJ = @(true) ),
    wp_json_get(TestJson, pass, @(false), TestPassBoolJ),
    Zero = json([calls-0, prompt_tokens-0, completion_tokens-0, seconds-0]),
    Quality = json([pass-PassJ, kind-'autonomous-run', backend-'reasoning-loop',
                    repository-Repo, base_revision-BaseRev,
                    final_revision-FinalRev, head_subject-HeadSubject,
                    dry_run-DryJ, commit-CommitJ, rounds_requested-Rounds,
                    rounds_returned-NRounds, done_rounds-NDone,
                    completed_rounds-NDone, fallback_rounds-0,
                    versions-Versions, independent_review-ReviewJson,
                    rounds-RoundRows, commits-Commits,
                    status_before-StatusBefore,
                    rules_info-RulesInfo, salvage-RefusedInfo,
                    test-TestJson, test_pass-TestPassBoolJ,
                    model_calls-0, model_role-'none',
                    implementation_origin-'reasoning-rules',
                    real_test_script-'test/run.sh',
                    error-Error]),
    aut_need(( wp_write_json_file(Out, 'summary.json', Quality), aut_write_report(Out, Quality) ), Unwritten),
    get_time(T1), Sec0 is T1 - T0, Sec is round(Sec0 * 1000) / 1000,
    Report = wp_report(FinalPass, Quality, Zero, autonomous, Sec, Out).

aut_fail_report(Spec, Out, T0, Msg, Report) :-
    aut_given(Spec, repo, '', Repo0),
    aut_atom(Repo0, Repo),
    Zero = json([calls-0, prompt_tokens-0, completion_tokens-0, seconds-0]),
    Quality = json([pass- @(false), kind-'autonomous-run',
                    backend-'reasoning-loop', repository-Repo,
                    error-Msg, model_calls-0, rounds-[]]),
    ( Out \== '', catch(( wp_ensure_dir(Out), wp_write_json_file(Out, 'summary.json', Quality),
                          aut_write_report(Out, Quality) ), _, true) -> true ; true ),
    get_time(T1), Sec0 is T1 - T0, Sec is round(Sec0 * 1000) / 1000,
    Report = wp_report(false, Quality, Zero, autonomous, Sec, Out).

%% Why a run that came to its end does not pass.
aut_why(true, passed, _, _, '') :- !.
aut_why(true, not_configured, _, _, 'the repository has no test/run.sh') :- !.
aut_why(true, _, 124, _, 'sh test/run.sh does not end in 120 s after the step') :- !.
aut_why(true, _, Exit, _, Error) :- !, format(atom(Error), 'sh test/run.sh fails after the step with exit ~w', [Exit]).
aut_why(_, _, _, Rows, Error) :-
    last(Rows, Row), !,
    wp_json_get(Row, status, '', Status), wp_json_get(Row, detail, '', Detail),
    format(atom(Error), 'no round made a step; the last one: ~w: ~w', [Status, Detail]).
aut_why(_, _, _, _, 'the loop made no round').

aut_tool_env :-
    (   catch(getenv('TOY_COCOLOG', V), _, fail), V \== ''
    ->  true
    ;   current_prolog_flag(executable, Me),
        setenv('TOY_COCOLOG', Me)
    ).

aut_rules_setup(Spec, _Out, Info) :-
    aut_given(Spec, rules_file, '', RF0), aut_atom(RF0, RF),
    (   RF == ''
    ->  nb_setval('$sw_file', none),
        Info = json([widened- @(false), file-'', source-'coding/repo/same_rules.pl'])
    ;   aut_abs(RF, Abs),
        aut_need(exists_file(Abs), 'the rules file does not exist'),
        nb_setval('$sw_file', Abs),
        sw_fresh,
        Info = json([widened- @(true), file-Abs, source-Abs])
    ).

%% The repairs that the loop made and refused to make a step of: their trees
%% stay for the owner to read.
aut_refused(Dones, json([applied- @(false), refused_trees-Trees])) :-
    findall(Tree, ( member(D, Dones), nonvar(D), D = no_step(_, Mended), nonvar(Mended),
                    Mended = mended(_, _, _, _, _, Tree), atom(Tree) ), Trees).

%% Where the tests of the repository run after the loop: where the step is.
aut_step_tree(false, _, Out, Dones, Tree) :-
    nth1(I, Dones, D), nonvar(D), D = done(_, _, _),
    format(atom(Tree), '~w/~d/mend/step', [Out, I]), exists_directory(Tree), !.
aut_step_tree(_, Repo, _, _, Repo).

aut_round_json(I, D, Row) :- D = done(Picked, Mended, Step), !, aut_round_done(I, Picked, Mended, Step, Row).
aut_round_json(I, nothing(Picked), Row) :- !,
    aut_picked_left_rows(Picked, LeftRows), length(LeftRows, NLeft),
    Row = json([round-I, status-nothing, detail-'no eligible task',
                left_count-NLeft, left_rows-LeftRows]).
aut_round_json(I, no_change(Picked), Row) :- !,
    aut_picked_left_rows(Picked, LeftRows), length(LeftRows, NLeft),
    Row = json([round-I, status-no_change, detail-'no change stood proof',
                left_count-NLeft, left_rows-LeftRows]).
aut_round_json(I, no_step(Picked, _), Row) :- !,
    aut_picked_left_rows(Picked, LeftRows), length(LeftRows, NLeft),
    Row = json([round-I, status-no_step, detail-'repair made without step',
                left_count-NLeft, left_rows-LeftRows]).
aut_round_json(I, stopped(E), json([round-I, status-stopped, detail-A])) :- !, aut_safe_atom(E, A).
aut_round_json(I, D, json([round-I, status-other, detail-A])) :- aut_safe_atom(D, A).

aut_round_done(I, picked(task(Items, Ps, Rules), Left),
               mended(Faults, Ids, _Rules2, _Plan, Lost, _Tree),
               step(V, C, Vs, Ns), Row) :-
    findall(A, ( member(item(_,_,_,T,_), Items), aut_safe_atom(T, A) ), Titles),
    findall(A, ( member(X, Rules), aut_safe_atom(X, A) ), RuleNames),
    findall(json([name-N, status-S, detail-D]),
            ( member(v(N0, S0, D0), Vs),
              aut_safe_atom(N0, N), aut_safe_atom(S0, S),
              aut_safe_atom(D0, D) ),
            Verdicts),
    findall(A, ( member(X, Ns), aut_safe_atom(X, A) ), Notes),
    length(Items, NItems), length(Ps, NProgs), length(Left, NLeft),
    length(Faults, NF), length(Ids, NI), length(Lost, NL),
    aut_left_rows(Left, LeftRows),
    Row = json([round-I, status-done, selected_items-Titles,
                items-NItems, open_programs-NProgs, rules-RuleNames,
                faults-NF, mended-NI, lost-NL,
                version-V, commit-C, verdicts-Verdicts,
                notes-Notes, left_count-NLeft, left_rows-LeftRows]).

aut_picked_left_rows(picked(_, Left), Rows) :- aut_left_rows(Left, Rows).
aut_picked_left_rows(_, []).

aut_left_rows([], []).
aut_left_rows([left(Item, Prog, Why)|Ls], [Row|Rows]) :- !,
    ( Item = item(_,_,_,Title0,_) -> auto_safe_title(Title0, TitleA) ; TitleA = '' ),
    ( Prog = p(Id,Lang,_,_) -> aut_safe_atom(Id, IdA), aut_safe_atom(Lang, LangA)
    ; IdA = '', LangA = '' ),
    aut_safe_atom(Why, WhyA),
    Row = json([item-TitleA, program-IdA, language-LangA, reason-WhyA]),
    aut_left_rows(Ls, Rows).
aut_left_rows([_|Ls], Rows) :- aut_left_rows(Ls, Rows).

auto_safe_title(T, A) :- aut_safe_atom(T, A).

aut_write_jsonl(File, Rows) :-
    findall(Codes, ( member(R, Rows), json_codes(R, Cs), append(Cs, [10], Codes) ), Chunks),
    append(Chunks, All), write_file_from_codes(File, All).

aut_terms_atoms([], []).
aut_terms_atoms([X|Xs], [A|As]) :- aut_safe_atom(X, A), aut_terms_atoms(Xs, As).

aut_safe_atom(X, A) :-
    ( atom(X) -> A = X
    ; string(X) -> atom_string(A, X)
    ; format(atom(A), '~q', [X])
    ).

aut_test(Repo, Out, TestJson, Status) :-
    atom_concat(Repo, '/test/run.sh', Script),
    (   exists_file(Script)
    ->  atom_concat(Out, '/test.log', Log),
        codegen_shell_quote(Repo, QRepo),
        codegen_shell_quote(Log, QLog),
        wp_closed_cmd('sh test/run.sh', Closed),
        format(atom(Cmd), '( cd ~w && ~w ) > ~w 2>&1',
               [QRepo, Closed, QLog]),
        catch(proc_run(Cmd, 120000, _, Exit), _, Exit = 127),
        ( catch(read_file_to_codes(Log, Codes), _, fail) -> true ; Codes = [] ),
        length(Codes, Chars), wp_tail_codes(Codes, 800, TailCodes),
        atom_codes(Tail, TailCodes),
        ( Exit =:= 0 -> Status = passed, Pass = true
        ; Status = failed, Pass = false ),
        aut_bool_pass(Pass, PassJ),
        TestJson = json([configured- @(true), status-Status,
                         pass-PassJ, command-'sh test/run.sh',
                         dir-Repo, exit-Exit, log-Log,
                         log_chars-Chars, log_tail-Tail])
    ;   Status = not_configured,
        TestJson = json([configured- @(false), status-not_configured,
                         pass- @(false), command-'', dir-Repo, exit-not_run])
    ).

aut_write_report(Out, Quality) :-
    atom_concat(Out, '/report.md', File),
    wp_json_get(Quality, repository, '', Repo),
    wp_json_get(Quality, base_revision, '', Base),
    wp_json_get(Quality, final_revision, '', Final),
    wp_json_get(Quality, model_calls, 0, Calls),
    wp_json_get(Quality, completed_rounds, 0, Done),
    wp_json_get(Quality, fallback_rounds, 0, Fall),
    wp_json_get(Quality, versions, [], Versions),
    wp_json_get(Quality, independent_review, json([]), ReviewJ),
    wp_json_get(ReviewJ, verdict, not_run, ReviewVerdict),
    wp_json_get(Quality, error, '', Err),
    format(atom(A),
           '# Bugyguard autonomous run\n\nRepository: ~w\nBase revision: ~w\nFinal revision: ~w\nCompleted repair/commit rounds: ~d (fallback rounds: ~d)\nVersions: ~w\nIndependent reference review: ~w\nModel calls: ~d\nImplementation origin: reasoning rules (no model-written patch)\nError: ~w\n\nArtifacts: summary.json, rounds.jsonl, test.log (when tested).\n',
           [Repo, Base, Final, Done, Fall, Versions, ReviewVerdict, Calls, Err]),
    atom_codes(A, Codes), write_file_from_codes(File, Codes).

aut_git(Dir, Args, Out) :-
    codegen_shell_quote(Dir, Q),
    format(atom(Cmd), 'git -C ~w ~w 2>/dev/null', [Q, Args]),
    catch(proc_run(Cmd, 30000, Codes, Exit), _, Exit = 127),
    ( Exit =:= 0 -> atom_codes(A0, Codes), aut_trim(A0, Out) ; Out = '' ).

aut_status(Repo, Lines) :-
    codegen_shell_quote(Repo, Q),
    format(atom(Cmd), 'git -C ~w status --porcelain --untracked-files=normal 2>/dev/null', [Q]),
    catch(proc_run(Cmd, 30000, Codes, 0), _, fail),
    atom_codes(A, Codes), aut_lines(A, Lines).

aut_lines(Atom, Lines) :-
    atom_string(Atom, S),
    split_string(S, "\n", "\r", Raw),
    findall(A, ( member(X, Raw), atom_string(A, X), A \== '' ), Lines).

aut_trim(A, T) :-
    ( catch(( atom_string(A, S), split_string(S, "", " \t\r\n", [T0]), atom_string(T, T0) ), _, fail)
    -> true ; T = A ).

aut_abs(P, A) :-
    ( sub_atom(P, 0, 1, _, '/') -> A = P
    ; working_directory(Cwd, Cwd),
      ( Cwd == '/' -> atom_concat('/', P, A) ; atom_concat(Cwd, '/', C1), atom_concat(C1, P, A) )
    ).

aut_atom(X, A) :-
    ( atom(X) -> A = X ; string(X) -> atom_string(A, X) ; format(atom(A), '~w', [X]) ).
aut_bool_pass(true, @(true)) :- !.
aut_bool_pass(false, @(false)) :- !.
aut_error_text(aut_error(M), M) :- !.
aut_error_text(wp_bad_switch(M), M) :- !.
aut_error_text(wp_bad_paths(M), M) :- !.
aut_error_text(E, M) :- format(atom(M), '~q', [E]).

%% coding/workflow/autonomous.pl -- Bugyguard autonomous progression runner.
%%
%% Integrates the existing reasoning-owned repository loop (coding/repo/pick.pl)
%% into a scored, reproducible Bugyguard run. The model writes no implementation:
%% the loop selects a bounded task from the repository's own open-work list,
%% derives/applies reasoning rules, repairs and makes a tested repository step.
%%
%%     workflow_autonomous_run(+Spec, +Options, -Report)
%%
%% Spec JSON: repo, out (or option out), rounds (2), jobs (2), review_secs (0),
%% commit (true|false), rules_file (optional; a widening knowledge database).
%% The runner materialises no repository itself: the caller gives a checkout.

:- use_module('coding/repo/pick.pl').
:- use_module('coding/workflow/prompt_workflow.pl').
:- use_module(library(json)).
:- use_module(library(os)).
:- use_module(library(process)).

workflow_autonomous_run(Spec, Options, Report) :-
    get_time(T0),
    catch(aut_run(Spec, Options, T0, Report), aut_error(Msg),
          aut_fail_report(Spec, Options, T0, Msg, Report)).

aut_run(Spec, Options, T0, Report) :-
    Spec = json(_),
    wp_json_get(Spec, repo, '', Repo0), aut_atom(Repo0, RepoRaw),
    RepoRaw \== '', aut_abs(RepoRaw, Repo), exists_directory(Repo),
    wp_json_get(Spec, out, '', Out0), wp_opt(Options, out, '', OutOpt0),
    ( Out0 \== '' -> OutRaw = Out0 ; OutOpt0 \== '' -> OutRaw = OutOpt0 ; OutRaw = '' ),
    ( OutRaw == '' -> get_time(Tt), Ti is round(Tt), format(atom(Out), 'coding/workflow/runs/autonomous-~d', [Ti])
    ; aut_abs(OutRaw, Out) ),
    wp_ensure_dir(Out),
    wp_json_get(Spec, rounds, 2, R0), (integer(R0), R0 > 0 -> Rounds = R0 ; Rounds = 2),
    wp_json_get(Spec, jobs, 2, J0), (integer(J0), J0 > 0 -> Jobs = J0 ; Jobs = 2),
    wp_json_get(Spec, review_secs, 0, RV0), (integer(RV0), RV0 >= 0 -> Review = RV0 ; Review = 0),
    wp_json_get(Spec, commit, @(true), CoJ), aut_bool(CoJ, Commit),
    aut_git(Repo, 'rev-parse HEAD', BaseRev),
    BaseRev \== '',
    aut_tool_env,
    Work = Out, % pick_rounds writes under W/1, W/2
    aut_rules_setup(Spec, Out, RulesInfo),
    aut_git(Repo, 'status --porcelain', StatusBeforeAtom),
    aut_lines(StatusBeforeAtom, StatusBefore),
    ( Commit == true -> true ; true ),
    Opts = [work(Work), jobs(Jobs), review(Review), commit(Commit),
            asked(2), pieces(1), cases(no)],
    (   catch(pick_rounds(Repo, Opts, Rounds, Dones), E,
              ( aut_error_text(E, Msg), Dones = [stopped(Msg)] ))
    ->  true
    ;   Dones = [stopped('loop failed without result')]
    ),
    aut_salvage(Repo, Dones, Dones1, SalvageInfo),
    findall(RoundJson,
            ( nth1(I, Dones1, D),
              aut_round_json(I, D, RoundJson)
            ),
            RoundRows),
    length(RoundRows, NRounds),
    wp_file(Out, 'rounds.jsonl', RoundsFile),
    aut_write_jsonl(RoundsFile, RoundRows),
    findall(1, ( member(D, Dones1), ( D = done(_,_,_) ; D = patched(_,_,_) ) ), DoneOnes),
    length(DoneOnes, NDone),
    findall(1, ( member(D, Dones1), D = patched(_,_,_) ), PatchedOnes),
    length(PatchedOnes, NPatched),
    ( NDone > 0 -> AllDone = true ; AllDone = false ),
    findall(C, ( member(D, Dones1), nonvar(D), ( D = done(_,_,step(_,C,_,_)) ; D = patched(_,_,C) ) ), Commits),
    findall(V, ( member(D, Dones1), nonvar(D), D = done(_,_,step(V,_,_,_)) ), Versions),
    findall(json([verdict-Status, detail-DetailA]),
            ( member(D, Dones1), nonvar(D), D = done(_,_,step(_,_,Vs,_)),
              member(v(review, Status, Detail), Vs),
              aut_safe_atom(Detail, DetailA) ), ReviewRows),
    ( ReviewRows = [ReviewJson|_] -> true ; ReviewJson = json([verdict-not_run]) ),
    aut_git(Repo, 'rev-parse HEAD', FinalRev),
    aut_git(Repo, 'log -1 --format=%s', HeadSubject),
    aut_test(Repo, Out, TestJson, TestPass),
    ( AllDone == true, TestPass == passed -> FinalPass = true ; FinalPass = false ),
    aut_bool_pass(FinalPass, PassJ),
    wp_json_get(TestJson, pass, @(false), TestPassBoolJ),
    Zero = json([calls-0, prompt_tokens-0, completion_tokens-0, seconds-0]),
    Quality = json([pass-PassJ, kind-'autonomous-run', backend-'reasoning-loop',
                    repository-Repo, base_revision-BaseRev,
                    final_revision-FinalRev, head_subject-HeadSubject,
                    dry_run- @(false), rounds_requested-Rounds,
                    rounds_returned-NRounds, done_rounds-NDone,
                    completed_rounds-NDone, fallback_rounds-NPatched,
                    versions-Versions, independent_review-ReviewJson,
                    rounds-RoundRows, commits-Commits,
                    status_before-StatusBefore,
                    rules_info-RulesInfo, salvage-SalvageInfo,
                    test-TestJson, test_pass-TestPassBoolJ,
                    model_calls-0, model_role-'none',
                    implementation_origin-'reasoning-rules',
                    real_test_script-'test/run.sh',
                    error-'']),
    wp_write_json_file(Out, 'summary.json', Quality),
    aut_write_report(Out, Quality),
    get_time(T1), Sec0 is T1 - T0, Sec is round(Sec0 * 1000) / 1000,
    Report = wp_report(FinalPass, Quality, Zero, autonomous, Sec, Out).

aut_fail_report(Spec, Options, T0, Msg, Report) :-
    wp_json_get(Spec, repo, '', Repo0), catch(aut_atom(Repo0, Repo), _, Repo = ''),
    wp_json_get(Spec, out, '', Out0), wp_opt(Options, out, '', OutOpt0),
    ( Out0 \== '' -> OutRaw = Out0 ; OutOpt0 \== '' -> OutRaw = OutOpt0 ; OutRaw = '' ),
    ( OutRaw == '' -> Out = '' ; aut_abs(OutRaw, Out) ),
    ( Out \== '' -> catch(wp_ensure_dir(Out), _, true) ; true ),
    Zero = json([calls-0, prompt_tokens-0, completion_tokens-0, seconds-0]),
    Quality = json([pass- @(false), kind-'autonomous-run',
                    backend-'reasoning-loop', repository-Repo,
                    error-Msg, model_calls-0, rounds-[]]),
    ( Out \== '' -> catch(( wp_write_json_file(Out, 'summary.json', Quality),
                            aut_write_report(Out, Quality) ), _, true) ; true ),
    get_time(T1), Sec0 is T1 - T0, Sec is round(Sec0 * 1000) / 1000,
    Report = wp_report(false, Quality, Zero, autonomous, Sec, Out).

aut_tool_env :-
    (   catch(getenv('TOY_COCOLOG', V), _, fail), V \== ''
    ->  true
    ;   current_prolog_flag(executable, Me),
        setenv('TOY_COCOLOG', Me)
    ).

aut_rules_setup(Spec, _Out, Info) :-
    wp_json_get(Spec, rules_file, '', RF0), aut_atom(RF0, RF),
    (   RF == ''
    ->  nb_setval('$sw_file', none),
        Info = json([widened- @(false), file-'', source-'coding/repo/same_rules.pl'])
    ;   aut_abs(RF, Abs),
        exists_file(Abs),
        nb_setval('$sw_file', Abs),
        sw_fresh,
        Info = json([widened- @(true), file-Abs, source-Abs])
    ).

aut_salvage(_Repo, Dones, Dones, json([applied- @(false)])) :-
    \+ ( member(D, Dones), nonvar(D), D = no_step(_, _) ), !.
aut_salvage(Repo, Dones0, Dones, Info) :-
    member(D, Dones0), nonvar(D), D = no_step(Picked, Mended),
    Mended = mended(_Faults, Ids, _Rules, _Plan, _Lost, Tree),
    Ids \== [],
    atom(Tree), exists_directory(Tree),
    aut_apply_tree(Tree, Repo, Commit),
    select(D, Dones0, Rest),
    Dones = [patched(Picked, Mended, Commit)|Rest],
    Info = json([applied- @(true), commit-Commit, tree-Tree,
                 status-'mend tree applied after step-broken-check fallback']).

aut_apply_tree(Tree, Repo, Commit) :-
    aut_shell_quote(Tree, QT), aut_shell_quote(Repo, QR),
    format(atom(Cmd),
           '( cd ~w && tar cf - --exclude=./.git . ) | ( cd ~w && tar xf - )',
           [QT, QR]),
    catch(proc_run(Cmd, 120000, _, CopyExit), _, CopyExit = 127),
    CopyExit =:= 0,
    aut_git(Repo, 'add -A', _),
    ignore(aut_git(Repo, 'commit -q -m reasoning-loop-mends-open-work', _)),
    aut_git(Repo, 'rev-parse HEAD', Commit),
    Commit \== ''.

aut_shell_quote(A, Q) :- codegen_shell_quote(A, Q).

aut_round_json(I, D, Row) :- D = patched(Picked, Mended, Commit), !,
    Picked = picked(task(Items, Ps, Rules), Left),
    Mended = mended(Faults, Ids, _R2, _Plan, Lost, _Tree),
    findall(A, ( member(item(_,_,_,T,_), Items), aut_safe_atom(T, A) ), Titles),
    findall(A, ( member(X, Rules), aut_safe_atom(X, A) ), RuleNames),
    length(Items, NItems), length(Ps, NProgs), length(Left, NLeft),
    length(Faults, NF), length(Ids, NI), length(Lost, NL),
    aut_left_rows(Left, LeftRows),
    Row = json([round-I, status-patched, selected_items-Titles,
                items-NItems, open_programs-NProgs, rules-RuleNames,
                faults-NF, mended-NI, lost-NL, version-'unversioned',
                commit-Commit, verdicts-[], notes-['mend_step fallback'],
                fallback- @(true), left_count-NLeft, left_rows-LeftRows]).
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
        format(atom(Cmd), '( cd ~w && sh test/run.sh ) > ~w 2>&1',
               [QRepo, QLog]),
        catch(proc_run(Cmd, 120000, _, Exit), _, Exit = 127),
        catch(read_file_to_codes(Log, Codes), _, Codes = []),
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
aut_bool(@(true), true) :- !.
aut_bool(true, true) :- !.
aut_bool(@(false), false) :- !.
aut_bool(false, false) :- !.
aut_bool(_, false).
aut_bool_pass(true, @(true)) :- !.
aut_bool_pass(false, @(false)) :- !.
aut_error_text(aut_error(M), M) :- !.
aut_error_text(E, M) :- format(atom(M), '~q', [E]).

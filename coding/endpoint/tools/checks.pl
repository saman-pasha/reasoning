%% coding/endpoint/tools/checks.pl -- THE CHECKS OF A CHANGE IN ONE CALL (2.93.0).
%%
%% An agent spends a reply on each check it runs -- the build, a lint, the
%% card check, each test case, the version on master -- and each reply
%% reads the whole conversation again (NOTDONE.md, 2.92.0's count: 82 of
%% 385 steps were such mechanical runs). The checks tool runs them all from the
%% working tree's change, with the rules the reasoning already reads:
%%
%%   1. the builds the changed files need (loop.pl's loop_build_kinds/2:
%%      `make' for the engine, a module's build.sh for modules/M/), each
%%      with the environment the loop builds with;
%%      and, since 2.96.0, the test binaries the change reaches: each
%%      test/NAME.cicili that imports a changed file of lib/ (or is one),
%%      built and run (tools/testbin.sh), beside `make' where the memory
%%      allows. `make' builds the interpreter alone: run C's Cocolog
%%      3.92.4 named a function of lib/green.cicili in a file two test
%%      binaries emit without it, every check here was green, and the
%%      full suite found both unbuildable three releases later;
%%   2. lint of each changed Prolog file (tools/cocolint/lint.sh);
%%   3. the card check where lib/ or cocolog.cicili changed, and, since
%%      2.96.0, the linter's index check where library/, modules/ or
%%      tools/cocolint/ changed: a library its index finds `thin' (no
%%      signature list in its header) or `unrouted' (no capability row)
%%      turns Cocolog's lint case red, which the AND-parallelism
%%      benchmark's arms E and E1 shipped;
%%   4. the cases named on the command line, the case of each changed
%%      test/NAME.pl and the file case of each changed test/files/NAME.pl;
%%   5. the repository's closing rules the change leaves open
%%      (finalize.pl's finalize_tree_open/2, the closing check's), and the
%%      version master has.
%%
%% A failed build stops the checks (nothing after it would mean anything);
%% a test binary that fails does not, the interpreter being there.
%% Each part prints a line or two; a red case its FAIL lines.
%%
%%     checks.sh [--no-build] [CASE...]

:- use_module(library(process)).
:- use_module(library(lists)).
:- use_module(library(reasoning/coding/repo/loop)).
:- use_module(library(reasoning/coding/repo/finalize)).
:- use_module(library(reasoning/coding/shell)).

main :-
    current_prolog_flag(argv, [_|Args]),
    (   Args = [Repo|_], \+ catch(repo_git(Repo, 'rev-parse --git-dir', _), _, fail)
    ->  format(user_error, "checks.sh: no git repository at ~w~n", [Repo]),
        halt(2)
    ;   Args = [Repo|Rest]
    ->  checks(Repo, Rest, Ok),
        ( Ok == true -> halt(0) ; halt(1) )
    ;   format(user_error, "usage: checks.pl REPO [--no-build] [CASE...]~n", []),
        halt(2)
    ).

checks(Repo, Args, Ok) :-
    ( selectchk('--no-build', Args, Cases0) -> Build = false ; Build = true, Cases0 = Args ),
    checks_changed(Repo, Changed),
    checks_options(Repo, Options),
    format("checks: ~w changed file(s)~n", [Changed]),
    checks_test_binaries(Repo, Changed, Bins),
    (   Build == true
    ->  checks_builds(Options, Changed, Bins, BOk, TOk)
    ;   BOk = true, TOk = true,
        ( Bins == [] -> true ; format("test binaries ~w: not built (--no-build)~n", [Bins]) )
    ),
    (   BOk == true
    ->  checks_lint(Repo, Changed, LOk),
        checks_card(Repo, Changed, COk),
        checks_index(Repo, Changed, IOk),
        checks_case_names(Repo, Changed, Cases0, Cases),
        checks_cases(Options, Cases, KOk),
        ( maplist(==(true), [TOk, LOk, COk, IOk, KOk]) -> Ok = true ; Ok = false )
    ;   Ok = false
    ),
    checks_rules(Repo).

%% the changed files of the working tree: git status, untracked too, less
%% the deleted. -z: without it git puts a name that holds a space or a
%% letter outside ASCII between quotes, and no check would know it
checks_changed(Repo, Changed) :-
    checks_cd(Repo, 'git status --porcelain -z --no-renames --untracked-files=all | tr ''\\000'' ''\\n''', Cmd),
    checks_sh(Cmd, 60, Out, _),
    atomic_list_concat(Ls, '\n', Out),
    findall(P, ( member(L, Ls), atom_length(L, N), N > 3,
                 sub_atom(L, 0, 2, _, XY), \+ sub_atom(XY, _, _, _, 'D'),
                 sub_atom(L, 3, _, 0, P) ),
            Changed).

%% the loop's options: the work tree is the repository; Cicili and
%% ZiguratIP from the environment, else the repository's siblings
checks_options(Repo, [work(Repo), checkout(Repo), keep(Keep), cicili(Ci), ziguratip(Z)]) :-
    file_directory_name(Repo, Parent),
    checks_dir('CICILI', Parent, cicili, Ci),
    checks_dir('ZIGURATIP', Parent, 'ZiguratIP', Z),
    os_pid_text(Pid),
    format(atom(Keep), '/tmp/reason-checks-~w', [Pid]).

checks_dir(Var, Parent, Base, Dir) :-
    (   getenv(Var, D), D \== ''
    ->  Dir = D
    ;   format(atom(Dir), '~w/~w', [Parent, Base])
    ).

os_pid_text(Pid) :-
    (   catch(os_pid(Pid), _, fail) -> true ; get_time(T), Pid is truncate(T) ).

checks_env(Options, Env) :-
    memberchk(work(W), Options),
    memberchk(cicili(Ci), Options),
    memberchk(ziguratip(Z), Options),
    atom_concat(Z, '/home', ZH), atom_concat(Ci, '/:', Reg), atom_concat(W, '/library', L),
    maplist(codegen_shell_quote, [Ci, Z, ZH, Reg, L], Qs),
    format(atom(Env), 'CICILI=~w ZIGURATIP=~w ZIGURATIP_HOME=~w CL_SOURCE_REGISTRY=~w COCOLOG_LIBRARY=~w', Qs).

%% ---- 1. the builds ----------------------------------------------------------

checks_build(Options, Changed, Ok) :-
    loop_build_kinds(Changed, Kinds),
    (   Kinds == []
    ->  format("build: none needed~n", []), Ok = true
    ;   get_time(T0),
        catch(loop_build(Options, Kinds, Out), E, (format(atom(Out), 'the build raised ~q', [E]))),
        get_time(T1), S is round(T1 - T0),
        (   Out == ok
        ->  format("build ~w: ok (~w s)~n", [Kinds, S]), Ok = true
        ;   format("build ~w: FAILED (~w s)~n~w~n", [Kinds, S, Out]), Ok = false
        )
    ).

%% ---- 1b. the test binaries (2.96.0) -------------------------------------------

%% checks_test_binaries(+Repo, +Changed, -Names): the test/NAME.cicili
%% that makes a binary of its own (it names cocolog_NAME_test) and is
%% changed, or imports a changed file of lib/
checks_test_binaries(Repo, Changed, Names) :-
    (   member(F, Changed),
        ( sub_atom(F, 0, _, _, 'lib/') ; sub_atom(F, 0, _, _, 'test/') ),
        file_name_extension(_, cicili, F)
    ->  checks_cd(Repo, 'grep -l "cocolog_[a-z]*_test" test/*.cicili 2>/dev/null', Cmd),
        checks_sh(Cmd, 60, Out, _),
        atomic_list_concat(Fs, '\n', Out),
        findall(N, ( member(T, Fs), T \== '', atom_concat('test/', B, T),
                     file_name_extension(N, cicili, B),
                     checks_binary_reached(Repo, T, Changed) ), Names)
    ;   Names = []
    ).

checks_binary_reached(_, T, Changed) :-
    memberchk(T, Changed), !.
checks_binary_reached(Repo, T, Changed) :-
    format(atom(P), '~w/~w', [Repo, T]),
    read_file_to_codes(P, Cs), atom_codes(Text, Cs),
    member(F, Changed), sub_atom(F, 0, _, _, 'lib/'),
    format(atom(I), '(import "../~w"', [F]),
    sub_atom(Text, _, _, _, I), !.

%% checks_builds(+Options, +Changed, +Bins, -BuildOk, -BinsOk): the builds,
%% and the test binaries' in a pool: beside `make' where two builds and it
%% fit (checks_slots/1) and the client library they link stands, else
%% after it. A failed `make' stops the pool.
checks_builds(Options, Changed, [], BOk, true) :- !,
    checks_build(Options, Changed, BOk).
checks_builds(Options, Changed, Bins, BOk, TOk) :-
    checks_slots(Slots),
    (   checks_beside(Options, Changed, Slots)
    ->  N is Slots - 1,
        checks_pool(Options, Bins, N, Pid),
        checks_build(Options, Changed, BOk),
        (   BOk == true
        ->  checks_pool_wait(Options, Bins, Pid, TOk)
        ;   checks_pool_stop(Pid), TOk = false
        )
    ;   checks_build(Options, Changed, BOk),
        (   BOk == true
        ->  checks_pool(Options, Bins, Slots, Pid),
            checks_pool_wait(Options, Bins, Pid, TOk)
        ;   TOk = false
        )
    ).

checks_beside(Options, Changed, Slots) :-
    Slots >= 2,
    \+ ( member(F, Changed), sub_atom(F, 0, _, _, 'client/') ),
    memberchk(work(W), Options),
    format(atom(L), '~w/build/libcocologc.a', [W]),
    exists_file(L).

%% how many builds at once: one a core, three at most, and 5 GB of the
%% memory that is free for each (a transpile's peak is 3.2 GB, 3.78.22);
%% where the system does not say (no /proc/meminfo), two
checks_slots(N) :-
    checks_sh('nproc 2>/dev/null || sysctl -n hw.ncpu 2>/dev/null || echo 1', 20, C0, _),
    checks_sh('awk ''/^MemAvailable/ {print int($2/5242880)}'' /proc/meminfo 2>/dev/null', 20, M0, _),
    checks_first_number(C0, 1, C),
    checks_first_number(M0, 2, M),
    N is max(1, min(3, min(C, M))).

checks_first_number(Text, Default, N) :-
    (   atomic_list_concat([L|_], '\n', Text), atom_number(L, N0) -> N = N0 ; N = Default ).

checks_pool(Options, Bins, N, Pid) :-
    memberchk(work(W), Options),
    memberchk(keep(K), Options),
    checks_env(Options, Env),
    checks_tool('testbin.sh', Tool),
    atomic_list_concat(Bins, ' ', BT),
    maplist(codegen_shell_quote, [K, Tool, W], [QK, QTool, QW]),
    format(atom(Cmd), 'mkdir -p ~w && for n in ~w; do rm -f ~w/$n.res; echo $n; done | env ~w xargs -P ~w -n 1 sh ~w ~w ~w',
           [QK, BT, QK, Env, N, QTool, QW, QK]),
    proc_spawn(Cmd, Pid).

checks_tool(Name, Path) :-
    format(atom(Rel), 'reasoning/coding/endpoint/tools/~w', [Name]),
    getenv('COCOLOG_LIBRARY', L),
    atomic_list_concat(Ds, ':', L),
    member(D, Ds), format(atom(Path), '~w/~w', [D, Rel]), exists_file(Path), !.

%% proc_spawn/2 gives the pool a session of its own: its group is all of
%% it, each build's transpiler and compiler too
checks_pool_stop(Pid) :-
    format(atom(Cmd), 'kill -TERM -- -~w 2>/dev/null; true', [Pid]),
    checks_sh(Cmd, 20, _, _),
    proc_stop(Pid).

%% an hour at most for the whole pool, as nine builds one at a time are;
%% the seconds said are those waited past the build
checks_pool_wait(Options, Bins, Pid, Ok) :-
    get_time(T0),
    ( proc_wait(Pid, 3600000, _) -> true ; checks_pool_stop(Pid) ),
    get_time(T1), S is round(T1 - T0),
    memberchk(keep(K), Options),
    format("test binaries ~w (~w s past the build):~n", [Bins, S]),
    findall(V, ( member(B, Bins), checks_binary_said(K, B, V) ), Vs),
    ( member(V, Vs), \+ memberchk(V, [green, skip]) -> Ok = false ; Ok = true ).

checks_binary_said(K, B, V) :-
    format(atom(Res), '~w/~w.res', [K, B]),
    format(atom(Log), '~w/~w.log', [K, B]),
    (   exists_file(Res),
        read_file_to_codes(Res, Cs), atom_codes(A0, Cs),
        atomic_list_concat([A|_], '\n', A0),
        atomic_list_concat([V, S, How], ' ', A)
    ->  true
    ;   V = none, S = 0, How = 'not finished'
    ),
    (   memberchk(V-Say, [green-green, skip-'SKIP'])
    ->  format("  ~w: ~w (~w, ~w s)~n", [B, Say, How, S])
    ;   ( V == build -> Say = 'DOES NOT BUILD' ; Say = 'RED' ),
        checks_binary_why(V, Log, Why),
        format("  ~w: ~w (~w, ~w s)~n~w~n", [B, Say, How, S, Why])
    ).

%% a build's: the first lines that name an error; a run's: its FAIL lines
checks_binary_why(build, Log, Why) :- !,
    format(atom(Cmd), 'grep -v "^[0-9]*: (" ''~w'' | grep -i -m3 -A1 "error:\\|unknown symbol\\|unmatched\\|heap exhausted\\|undefined reference" | cut -c1-200; echo "    (the whole log: ~w)"', [Log, Log]),
    checks_sh(Cmd, 60, Why, _).
checks_binary_why(_, Log, Why) :-
    format(atom(Cmd), 'cat ''~w'' 2>/dev/null', [Log]),
    checks_sh(Cmd, 60, Out, _),
    checks_fail_lines(Out, Why).

%% ---- 2. lint ----------------------------------------------------------------

checks_lint(Repo, Changed, Ok) :-
    findall(F, ( member(F, Changed), file_name_extension(_, pl, F),
                 \+ sub_atom(F, 0, _, _, 'lib/swipl/') ), Fs),
    format(atom(Tool), '~w/tools/cocolint/lint.sh', [Repo]),
    (   Fs == []
    ->  Ok = true
    ;   \+ exists_file(Tool)
    ->  Ok = true
    ;   maplist(codegen_shell_quote, Fs, QFs),
        atomic_list_concat(QFs, ' ', FT),
        format(atom(C), 'sh tools/cocolint/lint.sh ~w 2>&1 | tail -15', [FT]),
        checks_cd(Repo, C, Cmd),
        checks_sh(Cmd, 600, Out, _),
        (   checks_lint_clean(Out)
        ->  format("lint ~w: clean~n", [Fs]), Ok = true
        ;   format("lint ~w:~n~w~n", [Fs, Out]), Ok = false
        )
    ).

%% lint.sh's last line says how many findings: `0 HARD, 0 WARN'
checks_lint_clean(Out) :-
    sub_atom(Out, _, _, _, ' 0 HARD, 0 WARN').

%% ---- 3. the card --------------------------------------------------------------

checks_card(Repo, Changed, Ok) :-
    format(atom(Tool), '~w/tools/cocolint/tool.sh', [Repo]),
    (   exists_file(Tool),
        ( member(F, Changed), ( sub_atom(F, 0, _, _, 'lib/') ; F == 'cocolog.cicili' ) )
    ->  checks_cd(Repo, 'sh tools/cocolint/tool.sh card --check 2>&1 | tail -4', Cmd),
        checks_sh(Cmd, 600, Out, Exit),
        (   checks_card_clean(Exit, Out)
        ->  format("card: clean~n", []), Ok = true
        ;   format("card:~n~w~n", [Out]), Ok = false
        )
    ;   Ok = true
    ).

%% (2.93.2) the card check exits 0 with complaints too: clean is its
%% last line's `all anchored' and no complaint (arm B's run was told
%% `clean' over `23 rows, 1 complaints', a cite its edit had moved)
checks_card_clean(Exit, Out) :-
    Exit =:= 0,
    sub_atom(Out, _, _, _, 'all anchored'),
    \+ sub_atom(Out, _, _, _, 'complaint'),
    \+ sub_atom(Out, _, _, _, 'refused').

%% ---- 3b. the linter's index (2.96.0) --------------------------------------------

%% `tool.sh index --check' exits 0 over a thin or an unrouted library, as
%% the card check does over a complaint: its lines are read
checks_index(Repo, Changed, Ok) :-
    format(atom(Tool), '~w/tools/cocolint/index.pl', [Repo]),
    (   exists_file(Tool),
        member(F, Changed), member(D, ['library/', 'modules/', 'tools/cocolint/']),
        sub_atom(F, 0, _, _, D)
    ->  checks_cd(Repo, 'sh tools/cocolint/tool.sh index --check 2>&1', Cmd),
        checks_sh(Cmd, 600, Out, Exit),
        checks_index_notes(Out, Notes),
        (   Exit =:= 0, Notes == []
        ->  format("index: clean~n", []), Ok = true
        ;   Notes == []
        ->  format("index: exit ~w~n~w~n", [Exit, Out]), Ok = false
        ;   atomic_list_concat(Notes, '\n', T),
            format("index: the repository's lint case is red over this:~n~w~n", [T]), Ok = false
        )
    ;   Ok = true
    ).

checks_index_notes(Out, Notes) :-
    atomic_list_concat(Ls, '\n', Out),
    findall(L, ( member(L, Ls), ( sub_atom(L, 0, _, _, 'thin ') ; sub_atom(L, 0, _, _, 'unrouted') ) ), Notes).

%% ---- 4. the cases -----------------------------------------------------------------

checks_case_names(Repo, Changed, Named, Cases) :-
    findall(C, ( member(F, Changed), checks_case_of(Repo, F, C) ), Cs0),
    append(Named, Cs0, Cs1),
    list_to_set(Cs1, Cases).

checks_case_of(Repo, F, C) :-
    atom_concat('test/files/', R, F), file_name_extension(C0, pl, R),
    \+ sub_atom(C0, _, _, _, '/'), !,
    atom_concat('files:', C0, C),
    atom_concat(Repo, '/test/files.pl', T), exists_file(T).
checks_case_of(_, F, C) :-
    atom_concat('test/', R, F), file_name_extension(C, pl, R),
    \+ sub_atom(C, _, _, _, '/'),
    \+ memberchk(C, [prelude, run, files]).

checks_cases(_, [], true) :- !.
checks_cases(Options, [C|Cs], Ok) :-
    checks_case(Options, C, Ok1),
    checks_cases(Options, Cs, Ok2),
    ( Ok1 == true, Ok2 == true -> Ok = true ; Ok = false ).

checks_case(Options, Case, Ok) :-
    memberchk(work(W), Options),
    checks_env(Options, Env),
    (   atom_concat('files:', F, Case)
    ->  codegen_shell_quote(F, QF), format(atom(Run), './cocolog -s test/files.pl -- ~w', [QF])
    ;   codegen_shell_quote(Case, QC), format(atom(Run), './cocolog -s test/run.pl -- ~w', [QC])
    ),
    format(atom(C), 'env ~w ~w 2>&1', [Env, Run]),
    checks_cd(W, C, Cmd),
    get_time(T0),
    checks_sh(Cmd, 1800, Out, Exit),
    get_time(T1), S is round(T1 - T0),
    (   Exit =:= 0, \+ sub_atom(Out, _, _, _, 'FAIL'), \+ sub_atom(Out, _, _, _, 'RED'),
        \+ sub_atom(Out, _, _, _, 'red: 1')
    ->  ( sub_atom(Out, _, _, _, 'SKIP') -> W2 = ' (a SKIP in it)' ; W2 = '' ),
        format("case ~w: green (~w s)~w~n", [Case, S, W2]), Ok = true
    ;   checks_fail_lines(Out, Lines),
        format("case ~w: RED (~w s, exit ~w)~n~w~n", [Case, S, Exit, Lines]), Ok = false
    ).

%% each FAIL line and the three after it, at most 40 lines; else the
%% output's last 20
checks_fail_lines(Out, Text) :-
    atomic_list_concat(Ls, '\n', Out),
    findall(L, ( nth1(I, Ls, F), sub_atom(F, _, _, _, 'FAIL'),
                 between(0, 3, D), J is I + D, nth1(J, Ls, L) ), Fs),
    (   Fs == []
    ->  length(Ls, N), K is max(0, N - 20), length(P, K), append(P, Tail, Ls)
    ;   length(Fs, N), ( N > 40 -> length(Tail, 40), append(Tail, _, Fs) ; Tail = Fs )
    ),
    maplist(checks_cut_line, Tail, Tail1),
    atomic_list_concat(Tail1, '\n', Text).

checks_cut_line(L, C) :-
    atom_length(L, N),
    (   N =< 200 -> C = L ; sub_atom(L, 0, 200, _, C0), atom_concat(C0, ' ...', C) ).

%% ---- 5. the rules -----------------------------------------------------------------

checks_rules(Repo) :-
    (   catch(finalize_tree_open(Repo, Open), _, fail)
    ->  (   Open == []
        ->  format("rules: none open~n", [])
        ;   forall(member(open(_, W, What, F:N), Open),
                   format("rule open: ~w: ~w (~w:~w)~n", [W, What, F, N]))
        )
    ;   true
    ),
    checks_version(Repo).

%% the version line master has and the working tree's, where the
%% repository keeps one (repo_rule version's file)
checks_version(Repo) :-
    format(atom(File), '~w/cocolog.cicili', [Repo]),
    (   exists_file(File)
    ->  checks_cd(Repo, '(timeout 20 git fetch -q 2>/dev/null; git show origin/master:cocolog.cicili 2>/dev/null | grep -m1 -o ''coco_version_text () (out const char \\*) (return "[^"]*"''; grep -m1 -o ''coco_version_text () (out const char \\*) (return "[^"]*"'' cocolog.cicili)', Cmd),
        checks_sh(Cmd, 60, Out, _),
        atomic_list_concat(Ls, '\n', Out),
        findall(V, ( member(L, Ls), sub_atom(L, B, 9, _, '(return "'), S is B + 9, sub_atom(L, S, _, 1, V) ), Vs),
        (   Vs = [Master, Here]
        ->  format("version: origin/master ~w, here ~w~n", [Master, Here])
        ;   Vs = [Here]
        ->  format("version: here ~w (origin/master not read)~n", [Here])
        ;   true
        )
    ;   true
    ).

%% a command in the repository; a directory's name may hold any character
checks_cd(Repo, C, Cmd) :-
    codegen_shell_quote(Repo, Q),
    format(atom(Cmd), 'cd ~w && ~w', [Q, C]).

checks_sh(Cmd, Seconds, Out, Exit) :-
    Ms is Seconds * 1000,
    proc_run(Cmd, Ms, Codes, Exit),
    atom_codes(Out, Codes).

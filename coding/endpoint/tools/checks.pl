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
%%   2. lint of each changed Prolog file (tools/cocolint/lint.sh);
%%   3. the card check where lib/ or cocolog.cicili changed;
%%   4. the cases named on the command line, the case of each changed
%%      test/NAME.pl and the file case of each changed test/files/NAME.pl;
%%   5. the repository's closing rules the change leaves open
%%      (finalize.pl's finalize_tree_open/2, the closing check's), and the
%%      version master has.
%%
%% A failed build stops the checks (nothing after it would mean anything).
%% Each part prints a line or two; a red case its FAIL lines.
%%
%%     checks.sh [--no-build] [CASE...]

:- use_module(library(process)).
:- use_module(library(lists)).
:- use_module(library(reasoning/coding/repo/loop)).
:- use_module(library(reasoning/coding/repo/finalize)).

main :-
    current_prolog_flag(argv, [_|Args]),
    (   Args = [Repo|Rest]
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
    (   Build == true
    ->  checks_build(Options, Changed, BOk)
    ;   BOk = true
    ),
    (   BOk == true
    ->  checks_lint(Repo, Changed, LOk),
        checks_card(Repo, Changed, COk),
        checks_case_names(Repo, Changed, Cases0, Cases),
        checks_cases(Options, Cases, KOk),
        ( LOk == true, COk == true, KOk == true -> Ok = true ; Ok = false )
    ;   Ok = false
    ),
    checks_rules(Repo).

%% the changed files of the working tree: git status, untracked too, less
%% the deleted
checks_changed(Repo, Changed) :-
    format(atom(Cmd), 'cd ''~w'' && git status --porcelain --untracked-files=all', [Repo]),
    checks_sh(Cmd, 60, Out, _),
    atomic_list_concat(Ls, '\n', Out),
    findall(P, ( member(L, Ls), atom_length(L, N), N > 3,
                 sub_atom(L, 0, 2, _, XY), \+ sub_atom(XY, _, _, _, 'D'),
                 sub_atom(L, 3, _, 0, P0),
                 ( sub_atom(P0, B, _, _, ' -> ') -> B1 is B + 4, sub_atom(P0, B1, _, 0, P) ; P = P0 ) ),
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
    format(atom(Env), 'CICILI=''~w'' ZIGURATIP=''~w'' ZIGURATIP_HOME=''~w/home'' CL_SOURCE_REGISTRY=''~w/:'' COCOLOG_LIBRARY=''~w/library''',
           [Ci, Z, Z, Ci, W]).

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

%% ---- 2. lint ----------------------------------------------------------------

checks_lint(Repo, Changed, Ok) :-
    findall(F, ( member(F, Changed), file_name_extension(_, pl, F),
                 \+ sub_atom(F, 0, _, _, 'lib/swipl/') ), Fs),
    format(atom(Tool), '~w/tools/cocolint/lint.sh', [Repo]),
    (   Fs == []
    ->  Ok = true
    ;   \+ exists_file(Tool)
    ->  Ok = true
    ;   atomic_list_concat(Fs, ''' ''', FT),
        format(atom(Cmd), 'cd ''~w'' && sh tools/cocolint/lint.sh ''~w'' 2>&1 | tail -15', [Repo, FT]),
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
    ->  format(atom(Cmd), 'cd ''~w'' && sh tools/cocolint/tool.sh card --check 2>&1 | tail -4', [Repo]),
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
    ->  format(atom(Run), './cocolog -s test/files.pl -- ~w', [F])
    ;   format(atom(Run), './cocolog -s test/run.pl -- ~w', [Case])
    ),
    format(atom(Cmd), 'cd ''~w'' && env ~w ~w 2>&1', [W, Env, Run]),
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
    ->  format(atom(Cmd), 'cd ''~w'' && (timeout 20 git fetch -q 2>/dev/null; git show origin/master:cocolog.cicili 2>/dev/null | grep -m1 -o ''coco_version_text () (out const char \\*) (return "[^"]*"''; grep -m1 -o ''coco_version_text () (out const char \\*) (return "[^"]*"'' cocolog.cicili)', [Repo]),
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

checks_sh(Cmd, Seconds, Out, Exit) :-
    Ms is Seconds * 1000,
    proc_run(Cmd, Ms, Codes, Exit),
    atom_codes(Out, Codes).

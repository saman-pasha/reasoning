%% coding/endpoint/times.pl -- EACH COMMAND'S TIMEOUT FROM MEASURED TIMES (2.99.0).
%%
%% The owner, after a test program that never ended held cicilang's group
%% run for 20 minutes: "I think reasoning endpoint should estimate time for
%% any command and set appropriate timeout". Over the 390 shell commands of
%% nine recorded sessions the agent's own timeouts were wrong both ways.
%% Three commands met the default of two minutes and went on in the
%% background, and each look at them after that was a call of the model; two
%% that never ended had 15 minutes and an hour.
%%
%% No model is needed for it. The endpoint hands the command out and gets
%% its result back, so it knows how long each took:
%%
%%   1. WHAT A COMMAND RUNS (ep_time_command/2): the shell text is cut into
%%      its simple commands (quotes, here-documents, comments and functions
%%      read), each named by its program and script, `sh:flow.sh',
%%      `make:schema', `bash:driver.sh+DRIVER_ONLY'. A look (cat, grep, git)
%%      costs nothing; a sleep its seconds.
%%   2. HOW LONG IT TOOK (ep_time_results/1): the time from the reply that
%%      called to the request that brings the result, kept a repository and
%%      a key, the eight newest, in CODING_ENDPOINT_TIMES' file. Only from a
%%      reply whose other calls cost nothing. The names above are what the
%%      file holds, never the command's text. A line from before 2.106.0 has
%%      no `measure' 2 and is not read: its time can hold the 302 s that the
%%      agent's next request came late then (httpd.pl).
%%   3. THE TIMEOUT (ep_time_ms/5), put into the call as it goes out:
%%        known     the longest run and twice it again, that part one
%%                  minute at least and fifteen at most; in all at least
%%                  ten minutes after one run, five after two, down to two
%%                  minutes after five (a script run once for 7 s took 335
%%                  the next time)
%%        a look    two minutes, and its sleeps
%%        unknown   ten minutes: a new gate has its room, and a command
%%                  that never ends gives the agent its turn back
%%        a wait    (`wait', `tail --pid=PID') ten minutes, or what the
%%                  agent asks up to thirty: it knows what it waits for
%%      The agent's own number stands where it is over the longest run and
%%      under that. Only a client whose tool says that a command past its
%%      timeout goes on in the background is given less than the agent
%%      asked; where it would be stopped, a timeout is only ever raised.
%%   4. WHAT THE AGENT READS (ep_time_note/2): the longest runs measured
%%      here, for the timeouts inside its own scripts, and what to look at
%%      when a command passes its timeout. Made at a session's first
%%      request and kept, so the prompt cache keeps the prefix.
%%
%% Settings:
%%   CODING_ENDPOINT_TIMES   the file; off: no timeout is set and nothing
%%                           kept. Unset, coding-endpoint/times.jsonl under
%%                           XDG_STATE_HOME, or HOME's .local/state

:- dynamic(ep_time_runs/3).      % Repo, Key, [S or over(S), ...], newest first
:- dynamic(ep_time_call/7).      % Id, Keys, Sleep, T0, Ms, Alone, Session
:- dynamic(ep_time_noted/2).     % Session, Note

ep_time_file(File) :-
    ep_env('CODING_ENDPOINT_TIMES', '', F0),
    (   F0 \== '' -> File = F0
    ;   ep_env('XDG_STATE_HOME', '', X), X \== ''
    ->  atom_concat(X, '/coding-endpoint/times.jsonl', File)
    ;   ep_env('HOME', '', H), H \== ''
    ->  atom_concat(H, '/.local/state/coding-endpoint/times.jsonl', File)
    ;   File = off
    ).

ep_time_on :- ep_time_file(F), \+ memberchk(F, [off, no, false, '0']).

ep_time_repo(Repo) :- ep_env('CODING_ENDPOINT_REPO', '-', Repo).

ep_time_reset :-
    retractall(ep_time_runs(_, _, _)), retractall(ep_time_call(_, _, _, _, _, _, _)),
    retractall(ep_time_noted(_, _)), nb_setval('$ep_time_loaded', none).

%% ---- 1. what a command runs ------------------------------------------------

%% ep_time_command(+Command, -runs(Keys, Sleep, Waits)): the programs that
%% take time, each once; the seconds it sleeps; true where it waits for
%% something else (wait, tail --pid, a loop that sleeps)
ep_time_command(Command, runs(Keys, Sleep, Waits)) :-
    atom_codes(Command, Cs),
    ep_sh_commands(Cs, Cmds),
    findall(D, member(def(D), Cmds), Defs),
    findall(K, ( member(C, Cmds), ep_time_key(C, Defs, K) ), Ks0),
    findall(S, member(sleep(S), Ks0), Ss), sum_list(Ss, Sleep0),
    findall(K, ( member(key(K), Ks0) ), Ks1), sort(Ks1, Keys),
    (   ( memberchk(waits, Ks0)
        ; Sleep0 > 0, member([W|_], Cmds), memberchk(W, [while, until, for]) )
    ->  Waits = true ; Waits = false ),
    Sleep is ceiling(Sleep0).

%% one command: key(K), sleep(S), waits, or none
ep_time_key(def(_), _, _) :- !, fail.
ep_time_key(Words0, Defs, K) :-
    ep_time_head(Words0, [], Words, Env),
    Words = [P|Args],
    \+ memberchk(P, Defs),
    \+ memberchk(P, [for, case, select, function, done, fi, esac, in, '[[', ']]']),
    \+ ( sub_atom(P, 0, 1, _, C), memberchk(C, ['$', '*', '?', '<', '>', '=', '-']) ),
    file_base_name(P, Prog), Prog \== '',
    ep_time_key_(Prog, Args, Env, Words, K).

ep_time_key_(sleep, [A|_], _, _, sleep(S)) :- !, ep_time_seconds(A, S).
ep_time_key_(sleep, [], _, _, _) :- !, fail.
ep_time_key_(wait, _, _, _, waits) :- !.
ep_time_key_(tail, Args, _, _, waits) :-
    member(A, Args), ( A == '-f' ; A == '-F' ; sub_atom(A, 0, _, _, '--pid') ), !.
%% a shell given its text reads as that text does
ep_time_key_(P, Args, _, _, K) :-
    ( memberchk(P, [sh, bash, dash]), append(_, [F, T|_], Args), memberchk(F, ['-c', '-lc', '-ec']) ; P == eval, atomic_list_concat(Args, ' ', T) ), !,
    ep_time_command(T, runs(Ks, S, W)),
    ( member(K0, Ks), K = key(K0) ; S > 0, K = sleep(S) ; W == true, K = waits ).
ep_time_key_(P, _, _, _, _) :- ep_time_look(P), !, fail.
ep_time_key_(P, Args, Env, _, key(K)) :-
    ep_time_runner(P), !,
    \+ memberchk('-c', Args), \+ memberchk('-e', Args),
    ep_time_script(P, Args, Names), Names \== [],
    maplist(file_base_name, Names, Bases),
    atomic_list_concat(Bases, ' ', B),
    ep_time_only(Env, O),
    atomic_list_concat([P, ':', B, O], K).
ep_time_key_(make, Args, _, _, key(K)) :- !,
    findall(A, ( member(A, Args), sub_atom(A, 0, 1, _, C), char_type(C, alpha), \+ sub_atom(A, _, _, _, '=') ), Ts),
    ( Ts = [T|_] -> atom_concat('make:', T, K) ; K = make ).
ep_time_key_(P, _, Env, _, key(K)) :-
    ep_time_only(Env, O), atom_concat(P, O, K).

%% DRIVER_ONLY=x and its kind: part of a gate, another time than the whole
ep_time_only(Env, O) :-
    ( member(E, Env), atom_concat(_, '_ONLY', E) -> atom_concat('+', E, O) ; O = '' ).

ep_time_runner(P) :- memberchk(P, [sh, bash, dash, python3, python, perl, node, ruby, cocolog, swipl]).

ep_time_script(cocolog, Args, Names) :- !,
    (   append(_, ['-s', F|R], Args)
    ->  ( append(_, ['--', N|_], R) -> Names = [F, N] ; Names = [F] )
    ;   findall(A, ( member(A, Args), \+ sub_atom(A, 0, 1, _, '-'), \+ sub_atom(A, _, _, _, ' ') ), As),
        ( As = [A1|_] -> Names = [A1] ; Names = [cocolog] )
    ).
ep_time_script(_, Args, Names) :-
    ( append(_, ['-m', M|_], Args) -> Names = [M]
    ; member(A, Args), \+ sub_atom(A, 0, 1, _, '-'), \+ sub_atom(A, _, _, _, '\n') -> Names = [A] ; Names = [] ).

%% what stands before the program: a keyword, an assignment, a wrapper
ep_time_head([W|Ws], Env0, Words, Env) :-
    memberchk(W, [if, then, else, elif, do, while, until, '!', time, nohup, setsid, exec, env, 'xvfb-run', command, builtin, nice, '{', '}']), !,
    ep_time_head(Ws, Env0, Words, Env).
ep_time_head([timeout|Ws0], Env0, Words, Env) :- !,
    ep_time_options(Ws0, Ws1), ( Ws1 = [_|Ws] -> true ; Ws = [] ),
    ep_time_head(Ws, Env0, Words, Env).
ep_time_head([W|Ws], Env0, Words, Env) :-
    sub_atom(W, B, 1, _, '='), B > 0, !,
    sub_atom(W, 0, B, _, N),
    (   atom_codes(N, Cs), \+ ( member(C, Cs), \+ ep_time_name_code(C) )
    ->  ep_time_head(Ws, [N|Env0], Words, Env)
    ;   Words = [W|Ws], Env = Env0
    ).
ep_time_head(Ws, Env, Ws, Env).

ep_time_name_code(C) :- ( C >= 0'a, C =< 0'z ; C >= 0'A, C =< 0'Z ; C >= 0'0, C =< 0'9 ; C == 0'_ ), !.

ep_time_options(['-s', _|Ws0], Ws) :- !, ep_time_options(Ws0, Ws).
ep_time_options(['-k', _|Ws0], Ws) :- !, ep_time_options(Ws0, Ws).
ep_time_options([W|Ws0], Ws) :- sub_atom(W, 0, 1, _, '-'), !, ep_time_options(Ws0, Ws).
ep_time_options(Ws, Ws).

ep_time_seconds(A, S) :-
    (   atom_number(A, N), number(N) -> S = N
    ;   member(U-F, [s-1, m-60, h-3600]), atom_concat(A1, U, A), atom_number(A1, N) -> S is N * F
    ;   S = 1
    ).

%% programs whose time is nothing beside a model's call
ep_time_look(P) :-
    memberchk(P, [cat, grep, egrep, fgrep, rg, sed, head, tail, cut, ls, echo, cd, pushd, popd, mkdir, rm, rmdir, cp, mv, printf, sort, uniq, tr, wc, diff, cmp, test, '[', true, false, ':', export,
                  awk, gawk, touch, chmod, chown, find, git, ps, pgrep, pkill, kill, killall, date, stat, file, which, readelf, nm, objdump, strings, basename, dirname, realpath, readlink, tee, xargs, jq,
                  set, unset, local, declare, typeset, source, '.', read, shift, return, exit, break, continue, trap, pwd, ln, nl, od, xxd, hexdump, column, paste, comm, seq, type, hash, ulimit, umask, nproc,
                  free, df, du, uname, ldd, shopt, alias, id, whoami, hostname, yes, expr, let, md5sum, sha256sum, patch, tac, rev, fold, fmt, shuf, split, join, look, mktemp, sync, lsof, ss]).

%% ---- the shell's text, cut into simple commands ----------------------------
%%
%% ep_sh_commands(+Codes, -Commands): each a list of words, or def(Name)
%% for a function's name. What stands in quotes is one word, its text; a
%% here-document's lines are no commands.
ep_sh_commands(Cs, Cmds) :- ep_sh(Cs, none, [], [], Cmds).

%% ep_sh(Codes, Word, Words, HereDocs, Commands): Word `none' or its codes
%% reversed; Words reversed
ep_sh([], W, Ws, _, Cmds) :- !, ep_sh_end(W, Ws, [], Cmds).
ep_sh([0'\\, 0'\n|Cs], W, Ws, H, Cmds) :- !, ep_sh(Cs, W, Ws, H, Cmds).
ep_sh([0'\\, C|Cs], W, Ws, H, Cmds) :- !, ep_sh_add([C], W, W1), ep_sh(Cs, W1, Ws, H, Cmds).
ep_sh([0''|Cs0], W, Ws, H, Cmds) :- !, ep_sh_single(Cs0, Q, Cs), ep_sh_add(Q, W, W1), ep_sh(Cs, W1, Ws, H, Cmds).
ep_sh([0'"|Cs0], W, Ws, H, Cmds) :- !, ep_sh_double(Cs0, Q, Cs), ep_sh_add(Q, W, W1), ep_sh(Cs, W1, Ws, H, Cmds).
ep_sh([0'#|Cs0], none, Ws, H, Cmds) :- !, ep_sh_line(Cs0, _, Cs), ep_sh(Cs, none, Ws, H, Cmds).
ep_sh([0'<, 0'<, 0'<|Cs], W, Ws, H, Cmds) :- !, ep_sh_word(W, Ws, Ws1), ep_sh(Cs, none, Ws1, H, Cmds).
ep_sh([0'<, 0'<|Cs0], W, Ws, H, Cmds) :- !,
    ep_sh_heredoc(Cs0, D, Cs), ep_sh_word(W, Ws, Ws1), append(H, [D], H1), ep_sh(Cs, none, Ws1, H1, Cmds).
ep_sh([C, 0'&|Cs], W, Ws, H, Cmds) :- memberchk(C, [0'>, 0'<]), !, ep_sh_redirect(Cs, W, Ws, H, Cmds).
ep_sh([0'&, 0'>|Cs], W, Ws, H, Cmds) :- !, ep_sh_redirect(Cs, W, Ws, H, Cmds).
ep_sh([0'>, 0'>|Cs], W, Ws, H, Cmds) :- !, ep_sh_redirect(Cs, W, Ws, H, Cmds).
ep_sh([C, 0'(|Cs], W, Ws, H, Cmds) :- memberchk(C, [0'>, 0'<]), !, ep_sh_end(W, Ws, Cmds1, Cmds), ep_sh(Cs, none, [], H, Cmds1).
ep_sh([C|Cs], W, Ws, H, Cmds) :- memberchk(C, [0'>, 0'<]), !, ep_sh_redirect(Cs, W, Ws, H, Cmds).
%% case WORD in PATTERN) ... ;; PATTERN) ... esac: a pattern is no program
ep_sh([C|Cs0], [0'n, 0'i], [_, case|_], H, Cmds) :- memberchk(C, [0' , 0'\t, 0'\n]), !,
    ep_sh_pattern(Cs0, Cs), ep_sh(Cs, none, [], H, Cmds).
ep_sh([0';, 0';|Cs0], W, Ws, H, Cmds) :- !,
    ep_sh_pattern(Cs0, Cs), ep_sh_end(W, Ws, Cmds1, Cmds), ep_sh(Cs, none, [], H, Cmds1).
ep_sh([0'\n|Cs0], W, Ws, H, Cmds) :- !,
    ep_sh_skip(H, Cs0, Cs), ep_sh_end(W, Ws, Cmds1, Cmds), ep_sh(Cs, none, [], [], Cmds1).
ep_sh([C|Cs], W, Ws, H, Cmds) :- ( C == 0'  ; C == 0'\t ), !, ep_sh_word(W, Ws, Ws1), ep_sh(Cs, none, Ws1, H, Cmds).
%% $((...)) is a number, $(...) and `...` are commands
ep_sh([0'$, 0'(, 0'(|Cs0], W, Ws, H, Cmds) :- append(_, [0'), 0')|Cs], Cs0), !, ep_sh_add([0'0], W, W1), ep_sh(Cs, W1, Ws, H, Cmds).
ep_sh([0'$, 0'(|Cs], W, Ws, H, Cmds) :- !, ep_sh_end(W, Ws, Cmds1, Cmds), ep_sh(Cs, none, [], H, Cmds1).
ep_sh([0'$, 0'{|Cs0], W, Ws, H, Cmds) :- append(_, [0'}|Cs], Cs0), !, ep_sh_add([0'$], W, W1), ep_sh(Cs, W1, Ws, H, Cmds).
%% NAME() { ...
ep_sh([0'(, 0')|Cs], W, [], H, [def(N)|Cmds]) :- W \== none, W \== [], !,
    reverse(W, R), atom_codes(N, R), ep_sh(Cs, none, [], H, Cmds).
ep_sh([C|Cs], W, Ws, H, Cmds) :- memberchk(C, [0';, 0'|, 0'&, 0'(, 0'), 0'`]), !,
    ep_sh_end(W, Ws, Cmds1, Cmds), ep_sh(Cs, none, [], H, Cmds1).
ep_sh([C|Cs], W, Ws, H, Cmds) :- ep_sh_add([C], W, W1), ep_sh(Cs, W1, Ws, H, Cmds).

ep_sh_pattern([C|Cs0], Cs) :- memberchk(C, [0' , 0'\t, 0'\n, 0'&, 0';]), !, ep_sh_pattern(Cs0, Cs).
ep_sh_pattern([0'e, 0's, 0'a, 0'c|Cs], Cs) :- !.
ep_sh_pattern(Cs0, Cs) :- append(_, [0')|Cs], Cs0), !.
ep_sh_pattern(Cs, Cs).

ep_sh_add(Cs, none, W) :- !, reverse(Cs, W).
ep_sh_add(Cs, W0, W) :- reverse(Cs, R), append(R, W0, W).

ep_sh_word(none, Ws, Ws) :- !.
ep_sh_word(W, Ws, [A|Ws]) :- reverse(W, Cs), atom_codes(A, Cs).

ep_sh_end(W, Ws0, Rest, Cmds) :-
    ep_sh_word(W, Ws0, Ws),
    ( Ws == [] -> Cmds = Rest ; reverse(Ws, Cmd), Cmds = [Cmd|Rest] ).

%% a redirection: a number before it and the file after it are no words
ep_sh_redirect(Cs0, W, Ws, H, Cmds) :-
    ( W \== none, \+ ( member(C, W), \+ ( C >= 0'0, C =< 0'9 ) ) -> Ws1 = Ws ; ep_sh_word(W, Ws, Ws1) ),
    ep_sh_blank(Cs0, Cs1), ep_sh_target(Cs1, Cs),
    ep_sh(Cs, none, Ws1, H, Cmds).

ep_sh_blank([C|Cs0], Cs) :- ( C == 0'  ; C == 0'\t ), !, ep_sh_blank(Cs0, Cs).
ep_sh_blank(Cs, Cs).

ep_sh_target([], []) :- !.
ep_sh_target([0''|Cs0], Cs) :- !, ep_sh_single(Cs0, _, Cs1), ep_sh_target(Cs1, Cs).
ep_sh_target([0'"|Cs0], Cs) :- !, ep_sh_double(Cs0, _, Cs1), ep_sh_target(Cs1, Cs).
ep_sh_target([C|Cs], [C|Cs]) :- memberchk(C, [0' , 0'\t, 0'\n, 0';, 0'|, 0'&, 0'(, 0'), 0'<, 0'>, 0'`]), !.
ep_sh_target([_|Cs0], Cs) :- ep_sh_target(Cs0, Cs).

ep_sh_single([], [], []) :- !.
ep_sh_single([0''|Cs], [], Cs) :- !.
ep_sh_single([C|Cs0], [C|Q], Cs) :- ep_sh_single(Cs0, Q, Cs).

ep_sh_double([], [], []) :- !.
ep_sh_double([0'"|Cs], [], Cs) :- !.
ep_sh_double([0'\\, C|Cs0], [C|Q], Cs) :- !, ep_sh_double(Cs0, Q, Cs).
ep_sh_double([C|Cs0], [C|Q], Cs) :- ep_sh_double(Cs0, Q, Cs).

%% a line's codes, and the rest from its newline on
ep_sh_line([], [], []) :- !.
ep_sh_line([0'\n|Cs], [], [0'\n|Cs]) :- !.
ep_sh_line([C|Cs0], [C|L], Cs) :- ep_sh_line(Cs0, L, Cs).

ep_sh_heredoc(Cs0, here(Dash, D), Cs) :-
    ( Cs0 = [0'-|Cs1] -> Dash = true ; Dash = false, Cs1 = Cs0 ),
    ep_sh_blank(Cs1, Cs2), ep_sh_delimiter(Cs2, D, Cs).

ep_sh_delimiter([0''|Cs0], D, Cs) :- !, ep_sh_single(Cs0, D, Cs).
ep_sh_delimiter([0'"|Cs0], D, Cs) :- !, ep_sh_double(Cs0, D, Cs).
ep_sh_delimiter([0'\\|Cs0], D, Cs) :- !, ep_sh_delimiter(Cs0, D, Cs).
ep_sh_delimiter([C|Cs0], [C|D], Cs) :- ep_time_name_code(C), !, ep_sh_delimiter(Cs0, D, Cs).
ep_sh_delimiter(Cs, [], Cs).

%% past the lines of the here-documents a line began
ep_sh_skip([], Cs, Cs) :- !.
ep_sh_skip([H|Hs], Cs0, Cs) :- ep_sh_skip_one(H, Cs0, Cs1), ep_sh_skip(Hs, Cs1, Cs).

ep_sh_skip_one(_, [], []) :- !.
ep_sh_skip_one(here(Dash, D), Cs0, Cs) :-
    ep_sh_line(Cs0, L0, R0), ( R0 = [_|R] -> true ; R = [] ),
    ( Dash == true -> ep_sh_tabs(L0, L) ; L = L0 ),
    ( L == D -> Cs = R ; ep_sh_skip_one(here(Dash, D), R, Cs) ).

ep_sh_tabs([0'\t|L0], L) :- !, ep_sh_tabs(L0, L).
ep_sh_tabs(L, L).

%% ---- 2. how long it took ---------------------------------------------------

%% once a process, and the file alone: over a store (run-httpd.sh) the runs
%% of the process before this one are there too, and the calls it sent out,
%% whose times can hold the restart
ep_time_load :-
    ep_time_file(File),
    (   catch(nb_getval('$ep_time_loaded', File), _, fail) -> true
    ;   nb_setval('$ep_time_loaded', File),
        retractall(ep_time_runs(_, _, _)), retractall(ep_time_call(_, _, _, _, _, _, _)),
        (   exists_file(File), catch(read_file_to_codes(File, Cs), _, fail)
        ->  ep_time_lines(Cs)
        ;   true
        )
    ).

ep_time_lines([]) :- !.
ep_time_lines(Cs0) :-
    ep_sh_line(Cs0, L, R0), ( R0 = [_|R] -> true ; R = [] ),
    (   catch(json_parse(L, json(P)), _, fail),
        memberchk(measure-2, P),
        memberchk(repo-Repo, P), memberchk(key-K, P), memberchk(seconds-S, P), number(S)
    ->  ( memberchk(over- @(true), P) -> V = over(S) ; V = S ),
        ep_time_put(Repo, K, V)
    ;   true
    ),
    ep_time_lines(R).

ep_time_put(Repo, K, V) :-
    ( retract(ep_time_runs(Repo, K, Vs0)) -> true ; Vs0 = [] ),
    ( length(P, 7), append(P, [_|_], Vs0) -> Vs = P ; Vs = Vs0 ),
    assertz(ep_time_runs(Repo, K, [V|Vs])).

ep_time_keep(Repo, K, V) :-
    ep_time_put(Repo, K, V),
    ( V = over(S0) -> O = @(true) ; S0 = V, O = @(false) ),
    S is round(S0 * 10) / 10.0,
    get_time(T0), T is truncate(T0),
    json_codes(json([ts-T, measure-2, repo-Repo, key-K, seconds-S, over-O]), Cs),
    append(Cs, [10], Line),
    ep_time_file(File),
    ep_time_directory(File),
    append_file_from_codes(File, Line).

ep_time_directory(File) :-
    file_directory_name(File, D),
    (   exists_directory(D) -> true
    ;   format(atom(C), 'mkdir -p ''~w''', [D]), proc_run(C, 10000, _, _)
    ).

%% ep_time_longest(+Repo, +Keys, -S, -Runs): the longest of the runs kept,
%% and how many: of the keys together where they ran together, else the sum
%% of each one's
ep_time_longest(Repo, Keys, S, Runs) :-
    atomic_list_concat(Keys, ' + ', K),
    (   ep_time_runs(Repo, K, Vs) -> ep_time_top(Vs, S), length(Vs, Runs)
    ;   Keys = [_, _|_],
        findall(S1-N1, ( member(K1, Keys), ep_time_runs(Repo, K1, Vs1), ep_time_top(Vs1, S1), length(Vs1, N1) ), SNs),
        length(Keys, L), length(SNs, L),
        pairs_keys_values(SNs, Ss, Ns), sum_list(Ss, S), min_list(Ns, Runs)
    ).

%% a run that passed its timeout says only that it takes longer, and may be
%% one that never ends: it counts, twice its timeout, where no run ended
%% or the two newest both passed
ep_time_top(Vs, S) :-
    findall(V, ( member(V, Vs), number(V) ), Ns),
    (   ( Ns == [] ; Vs = [over(_), over(_)|_] )
    ->  findall(V2, ( member(over(V), Vs), V2 is 2 * V ), Os), append(Os, Ns, As), max_list(As, S)
    ;   max_list(Ns, S)
    ).

%% ep_time_results(+Session, +Messages): the request's last messages bring
%% the results of the calls that went out last in this session; another
%% session's calls in hand stay until its own request brings them
ep_time_results(Messages) :-
    ep_time_results('-', Messages).

ep_time_results(Session, Messages) :-
    (   ep_time_on, ep_time_call(_, _, _, _, _, _, _)
    ->  ep_time_load, get_time(Now), ep_time_repo(Repo),
        reverse(Messages, Rs), ep_time_tail(Rs, Tail),
        forall(( member(json(P), Tail), memberchk(tool_call_id-Id, P),
                 retract(ep_time_call(Id, Keys, Sleep, T0, Ms, Alone, Session)) ),
               ( Alone == true, Keys \== [], ep_time_waited(T0, W), W < 1
               ->  ( ep_time_message_text(P, Text) -> true ; Text = '' ),
                   atomic_list_concat(Keys, ' + ', K),
                   (   ep_time_passed(Text) -> V is Ms / 1000, ignore(catch(ep_time_keep(Repo, K, over(V)), _, true))
                   ;   D is max(0, Now - T0 - Sleep), ignore(catch(ep_time_keep(Repo, K, D), _, true)) )
               ;   true )),
        retractall(ep_time_call(_, _, _, _, _, _, Session))
    ;   true
    ).

%% ONE REQUEST IS SERVED AT A TIME, so a result that comes while another
%% request is served (another session's, a bugyguard route's) waits, and the
%% wait is no time of its command's. Such a request is served right after
%% the others: one that begins two seconds or more after them has not
%% waited, and its command's time is kept, whatever was served meanwhile.
%% again.pl says when a page begins and when it ends. Pages that follow one
%% another are one stretch: busy(First, Last, End), when its first page
%% began, when its last one began and when that ended
ep_time_page_begins :-
    get_time(B),
    (   catch(nb_getval('$ep_time_busy', busy(F0, L0, E0)), _, fail), B - E0 < 2
    ->  nb_setval('$ep_time_queue', wait(F0, L0)), F = F0
    ;   nb_setval('$ep_time_queue', none), F = B
    ),
    nb_setval('$ep_time_page', F-B).

ep_time_page_ends :-
    get_time(E), nb_getval('$ep_time_page', F-B),
    nb_setval('$ep_time_busy', busy(F, B, E)).

%% ep_time_waited(+T0, -S): the longest that the result of a call which went
%% out at T0 can have waited for this page. A call for which this is a
%% second or more is not measured
ep_time_waited(T0, S) :-
    (   catch(nb_getval('$ep_time_queue', wait(F, L)), _, fail), L > T0
    ->  get_time(N), S is N - max(F, T0)
    ;   S = 0
    ).

ep_time_tail([json(P)|Ms], [json(P)|Ts]) :- memberchk(role-tool, P), !, ep_time_tail(Ms, Ts).
ep_time_tail(_, []).

ep_time_message_text(P, T) :-
    memberchk(content-C, P),
    (   atom(C) -> T = C
    ;   is_list(C), member(json(Q), C), memberchk(text-T, Q), atom(T) ), !.

ep_time_passed(T) :-
    member(S, ['did not finish within its timeout', 'terminated command after exceeding timeout', 'command timed out']),
    sub_atom(T, _, _, _, S), !.

%% ---- 3. the timeout ----------------------------------------------------------

%% ep_time_reply(+Session, +Body, +Resp0, -Resp): the reply's shell calls,
%% each with its timeout; what went out is kept for this session until its
%% result comes
ep_time_reply(Body, Resp0, Resp) :-
    ep_time_reply('-', Body, Resp0, Resp).

ep_time_reply(Session, Body, Resp0, Resp) :-
    (   ep_time_on,
        ep_json_get(Body, tools, Tools), is_list(Tools),
        catch(json_parse(Resp0, json(Pairs0)), _, fail),
        memberchk(choices-[json(Choice0)|Choices], Pairs0),
        memberchk(message-json(Message0), Choice0),
        memberchk(tool_calls-Calls0, Message0), is_list(Calls0), Calls0 \== []
    ->  ep_time_load, ep_time_repo(Repo), get_time(T0),
        ep_time_calls(Calls0, Tools, Repo, Calls, Outs),
        findall(x, ( member(out(_, Ks, Sl, _), Outs), ( Ks \== [] ; Sl > 0 ) ), Xs),
        ( Xs = [_, _|_] -> Alone = false ; Alone = true ),
        forall(member(out(Id, Ks, Sl, Ms), Outs),
               assertz(ep_time_call(Id, Ks, Sl, T0, Ms, Alone, Session))),
        (   Calls == Calls0 -> Resp = Resp0
        ;   ep_json_set(json(Message0), tool_calls, Calls, Message),
            ep_json_set(json(Choice0), message, Message, Choice),
            ep_json_set(json(Pairs0), choices, [Choice|Choices], Reply),
            json_codes(Reply, Resp)
        )
    ;   Resp = Resp0
    ).

ep_time_calls([], _, _, [], []).
ep_time_calls([C0|Cs0], Tools, Repo, [C|Cs], Outs) :-
    (   catch(ep_time_one(C0, Tools, Repo, C, Out), _, fail) -> Outs = [Out|Outs1]
    ;   C = C0, Outs = Outs1 ),
    ep_time_calls(Cs0, Tools, Repo, Cs, Outs1).

ep_time_one(json(C0), Tools, Repo, C, out(Id, Keys, Sleep, Ms)) :-
    memberchk(id-Id, C0),
    memberchk(function-json(F0), C0),
    memberchk(name-Name, F0), memberchk(arguments-A0, F0),
    ep_time_tool(Tools, Name, Default, Goes),
    atom_codes(A0, ACs), json_parse(ACs, json(As0)),
    memberchk(command-Command, As0), atom(Command),
    \+ memberchk(background- @(true), As0),
    ep_time_command(Command, runs(Keys, Sleep, Waits)),
    ( memberchk(timeout-G, As0), number(G), G > 0 -> Given = G ; Given = none ),
    (   Waits == true -> Est = wait
    ;   Keys == [] -> Est = look(Sleep)
    ;   ep_time_longest(Repo, Keys, S0, Runs) -> S is S0 + Sleep, Est = known(S, Runs)
    ;   Est = unknown
    ),
    ep_time_ms(Est, Given, Default, Goes, Ms),
    (   Ms == Given -> C = json(C0)
    ;   Given == none, Ms =:= Default -> C = json(C0)
    ;   ( select(timeout-_, As0, As1) -> true ; As1 = As0 ),
        append(As1, [timeout-Ms], As),
        json_codes(json(As), Cs), atom_codes(A, Cs),
        ep_json_set(json(F0), arguments, A, F),
        ep_json_set(json(C0), function, F, C)
    ).

%% a shell tool with a timeout in milliseconds: its default, and what
%% becomes of a command past it
ep_time_tool(Tools, Name, Default, Goes) :-
    member(json(T), Tools), memberchk(function-json(F), T), memberchk(name-Name, F), !,
    memberchk(parameters-json(Ps), F), memberchk(properties-json(Qs), Ps),
    memberchk(command-_, Qs), memberchk(timeout-json(TP), Qs),
    ( memberchk(description-D0, TP), atom(D0) -> true ; D0 = '' ),
    ( memberchk(description-D1, F), atom(D1) -> true ; D1 = '' ),
    atomic_list_concat([D0, ' ', D1], D),
    ( sub_atom(D, _, _, _, millisecond) ; sub_atom(D, _, _, _, '(ms)') ), !,
    (   sub_atom(D, B, _, _, 'default 1'), sub_atom(D, B, 40, _, X), ep_time_number(X, N), N >= 1000 -> Default = N ; Default = 120000 ),
    ( sub_atom(D, _, _, _, 'to the background') -> Goes = background ; Goes = stopped ).

ep_time_number(X, N) :-
    atom_codes(X, Cs), append(_, [C|R], Cs), C >= 0'0, C =< 0'9, !,
    ep_time_digits([C|R], Ds), number_codes(N, Ds).

ep_time_digits([C|Cs], [C|Ds]) :- C >= 0'0, C =< 0'9, !, ep_time_digits(Cs, Ds).
ep_time_digits(_, []).

%% ep_time_ms(+Estimate, +Given, +Default, +Goes, -Ms)
ep_time_ms(Est, Given, Default, Goes, Ms) :-
    ep_time_room(Est, Least, Room),
    (   Given == none -> ( Goes == stopped -> Ms is max(Room, Default) ; Ms = Room )
    ;   Given < Least -> Ms = Room
    ;   Goes == background, ( Est == wait -> Most = 1800000 ; Most = Room ), Given > Most -> Ms = Most
    ;   Ms = Given
    ).

%% ep_time_room(+Estimate, -Least, -Room): a timeout under Least is met for
%% certain; Room is what the command is given, whole tens of seconds
ep_time_room(known(S, Runs), Least, Room) :-
    Least is truncate(S * 1000),
    R is S + min(900, max(60, 2 * S)),
    Room is max(max(120, 600 // Runs), ceiling(R / 10) * 10) * 1000.
ep_time_room(look(S), Least, Room) :-
    Least is S * 1000,
    ( S =< 0 -> Room = 120000 ; Room is (S + 60) * 1000 ).
ep_time_room(unknown, 0, 600000).
ep_time_room(wait, 0, 600000).

%% ---- 4. what the agent reads -----------------------------------------------

%% ep_time_note(+Session, -Note): made once a session
ep_time_note(Session, Note) :-
    ep_time_on,
    (   ep_time_noted(Session, Note0) -> Note = Note0
    ;   ep_time_load, ep_time_repo(Repo),
        findall(S-K, ( ep_time_runs(Repo, K, Vs), ep_time_top(Vs, S), S >= 10 ), SKs0),
        msort(SKs0, SKs1), reverse(SKs1, SKs2),
        ( length(P, 12), append(P, [_|_], SKs2) -> SKs = P ; SKs = SKs2 ),
        findall(L, ( member(S-K, SKs), S1 is ceiling(S), format(atom(L), '`~w` ~w s', [K, S1]) ), Ls),
        (   Ls == [] -> Times = ''
        ;   atomic_list_concat(Ls, ', ', T), format(atom(Times), ' The longest runs measured in this repository: ~w.', [T]) ),
        format(atom(Note),
'- **Time.** The endpoint measures each command and sets the `timeout` of your shell calls from it: leave it out.~w Give each program that a script or a test of yours starts a `timeout` of its own (`timeout 20 ./prog`), so one that never ends is a failure of that test alone. A command that passed its timeout ran far longer than before, or is new: do not sleep and look again; look once at `ps -eo pid,etimes,time,args --forest`. A test''s program whose TIME grows with its age is in an endless loop: stop that pid and read what the test says.
', [Times]),
        assertz(ep_time_noted(Session, Note))
    ).

%% ep_time_guide(+Request, +Body, +Guide0, -Guide): the note, where the
%% request offers a shell tool this file gives timeouts to
ep_time_guide(Request, Body, G0, G) :-
    (   ep_time_on,
        ep_json_get(Body, tools, Tools), is_list(Tools),
        member(json(T), Tools), memberchk(function-json(F), T), memberchk(name-Name, F),
        catch(ep_time_tool(Tools, Name, _, _), _, fail),
        ep_session_id(Request, Session),
        catch(ep_time_note(Session, Note), _, fail)
    ->  ( G0 == '' -> G = Note ; atomic_list_concat([G0, '\n', Note], G) )
    ;   G = G0
    ).

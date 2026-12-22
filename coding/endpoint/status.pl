%% coding/endpoint/status.pl -- WHAT WAS DONE AND WHAT COMES NEXT (2.100.0).
%%
%% The owner, after asking "Working?" of a run whose gate took a quarter of
%% an hour: "I think endpoint should send back some status about what is
%% going to do, what has done, or something meaningful". The endpoint knows
%% it with no model: the calls it hands out, how long each took before
%% (times.pl), what their results said, and the repository's state.
%%
%%   > (mark) **Status** step 41, 2 h 5 min, $6.23
%%   > Done: `driver.sh` 46 s, 105 ok; 16 files changed, 480 insertions(+), 77 deletions(-)
%%   > Next: `flow.sh`, 14 min the last times; 2 look-ups
%%
%% The lines end a reply's text. They are for the user alone: every request
%% has them taken out of the assistant's messages first (ep_status_strip/2),
%% so the model never reads one, the conversation is the one the backend
%% made, and the prompt cache holds. They begin with a mark of their own,
%% so no text of the model's is taken for one.
%%
%% When (CODING_ENDPOINT_STATUS):
%%   on    (the default) at a turn's first tool call, before a command that
%%         takes a minute or waits, after one that did, after a commit, each
%%         five minutes, and at the turn's end
%%   each  every reply that calls a tool, and the turn's end
%%   off   none
%% GET /status (the bearer token, as every page) says the same of each
%% session at the moment it is asked, with how long its command has run.

:- dynamic(ep_status_turn/7).    % Session, Turn, Start, Steps, Cost, Shown, Head
:- dynamic(ep_status_call/4).    % Id, Session, What, T0
:- dynamic(ep_status_done/2).    % Session, [done(What, Seconds, Said)], oldest first
:- dynamic(ep_status_next/3).    % Session, Whats, T0

ep_status_mode(Mode) :-
    ep_env('CODING_ENDPOINT_STATUS', on, V0), downcase_atom(V0, V),
    ( memberchk(V, [off, no, false, '0']) -> Mode = off ; V == each -> Mode = each ; Mode = on ).

ep_status_mark('> \u25C6 **Status** ').

ep_status_reset :-
    retractall(ep_status_turn(_, _, _, _, _, _, _)), retractall(ep_status_call(_, _, _, _)),
    retractall(ep_status_done(_, _)), retractall(ep_status_next(_, _, _)).

%% ---- taken out of what comes back --------------------------------------------

ep_status_strip(Body0, Body) :-
    (   ep_json_get(Body0, messages, Ms0), is_list(Ms0),
        ep_status_strip_all(Ms0, Ms), Ms \== Ms0
    ->  ep_json_set(Body0, messages, Ms, Body)
    ;   Body = Body0
    ).

ep_status_strip_all([], []).
ep_status_strip_all([M0|Ms0], [M|Ms]) :-
    (   M0 = json(P), memberchk(role-assistant, P), memberchk(content-C0, P),
        ep_status_strip_content(C0, C), C \== C0
    ->  ep_status_put(P, content, C, P1), M = json(P1)
    ;   M = M0
    ),
    ep_status_strip_all(Ms0, Ms).

ep_status_strip_content(C0, C) :- atom(C0), !, ep_status_strip_text(C0, C).
ep_status_strip_content(Ps0, Ps) :-
    is_list(Ps0),
    findall(P, ( member(P0, Ps0),
                 (   P0 = json(Q), memberchk(text-T0, Q), atom(T0), ep_status_strip_text(T0, T), T \== T0
                 ->  T \== '', ep_status_put(Q, text, T, Q1), P = json(Q1)
                 ;   P = P0 ) ), Ps).

%% a key's value, its place kept
ep_status_put([K-_|Ps], K, V, [K-V|Ps]) :- !.
ep_status_put([P|Ps0], K, V, [P|Ps]) :- ep_status_put(Ps0, K, V, Ps).

ep_status_strip_text(T0, T) :-
    ep_status_mark(Mark),
    (   sub_atom(T0, B, _, _, Mark),
        ( B =:= 0 -> E = 0 ; B1 is B - 1, sub_atom(T0, B1, 1, _, '\n') -> E = B1 )
    ->  sub_atom(T0, 0, E, _, T1),
        (   sub_atom(T1, _, 1, 0, '\n') -> E2 is E - 1, sub_atom(T1, 0, E2, _, T) ; T = T1 )
    ;   T = T0
    ).

%% ---- what a call is ----------------------------------------------------------

%% ep_status_what(+Call, -What): run(Keys, Sleep, Waits), edit(File) or look
ep_status_what(json(C), What) :-
    memberchk(function-json(F), C), memberchk(name-Name, F),
    ( memberchk(arguments-A, F), atom(A), atom_codes(A, Cs), catch(json_parse(Cs, json(As)), _, fail) -> true ; As = [] ),
    (   memberchk(command-Cmd, As), atom(Cmd), catch(ep_time_command(Cmd, runs(Ks, S, W)), _, fail), ( Ks \== [] ; S > 0 ; W == true )
    ->  What = run(Ks, S, W)
    ;   member(N, [edit, write, patch]), sub_atom(Name, _, _, _, N)
    ->  ( member(K, [filePath, file_path, path]), memberchk(K-Path, As), atom(Path) -> file_base_name(Path, B) ; B = 'files' ),
        What = edit(B)
    ;   Name == question -> What = question
    ;   What = look
    ).

%% `bash:driver.sh+DRIVER_ONLY' is `driver.sh' to a reader
ep_status_name(K0, N) :-
    ( sub_atom(K0, B, 1, _, '+') -> sub_atom(K0, 0, B, _, K1), Part = ' (a part)' ; K1 = K0, Part = '' ),
    (   sub_atom(K1, B2, 1, _, ':'), sub_atom(K1, 0, B2, _, P), B3 is B2 + 1, sub_atom(K1, B3, _, 0, R)
    ->  ( P == make -> atom_concat('make ', R, K2) ; K2 = R )
    ;   K2 = K1 ),
    format(atom(N), '`~w`~w', [K2, Part]).

ep_status_names(Ks, T) :-
    ( length(P, 3), append(P, [_|_], Ks) -> true ; P = Ks ),
    findall(N, ( member(K, P), ep_status_name(K, N) ), Ns),
    atomic_list_concat(Ns, ', ', T0),
    ( P == Ks -> T = T0 ; length(Ks, L), M is L - 3, format(atom(T), '~w and ~w more', [T0, M]) ).

ep_status_time(S, T) :-
    (   S < 90 -> R is round(S), format(atom(T), '~w s', [R])
    ;   S < 5400 -> R is round(S / 60), format(atom(T), '~w min', [R])
    ;   M is round(S / 60), H is M // 60, M1 is M mod 60, format(atom(T), '~w h ~w min', [H, M1])
    ).

%% ---- what a result said --------------------------------------------------------

%% the line a gate ends on, its counts of ok and FAIL, or its first error
ep_status_said(Text, Said) :-
    (   ep_time_passed(Text) -> Said = 'goes on in the background past its timeout'
    ;   sub_atom(Text, _, _, _, 'THE REVIEW: ')
    ->  atomic_list_concat(RLs, '\n', Text), findall(x, ( member(L, RLs), member(Dg, ['1', '2', '3', '4', '5', '6', '7', '8', '9']), sub_atom(L, 0, 1, _, Dg), ( sub_atom(L, _, _, _, '. BROKEN') ; sub_atom(L, _, _, _, '. WRONG') ; sub_atom(L, _, _, _, '. REFUSED') ) ), Fs0),
        length(Fs0, NFs), findall(x, ( member(L, RLs), sub_atom(L, 0, _, _, 'RED: ') ), Rs0), length(Rs0, NRs),
        format(atom(Said), '~w findings, ~w gates red', [NFs, NRs])
    ;   atomic_list_concat(Ls, '\n', Text),
        (   findall(L, ( member(L, Ls), ( sub_atom(L, _, _, _, 'GREEN') ; sub_atom(L, _, _, _, 'RED:') ; L == 'RED' ) ), Vs), Vs \== []
        ->  last(Vs, V), ep_status_short(V, Said)
        ;   findall(L, ( member(L, Ls), sub_atom(L, 0, _, _, 'FAIL') ), Fs), Fs = [F|_]
        ->  length(Fs, NF), ep_status_short(F, F1), format(atom(Said), '~w FAIL: ~w', [NF, F1])
        ;   findall(x, ( member(L, Ls), ( sub_atom(L, 0, _, _, 'ok ') ; L == ok ) ), Os), Os \== []
        ->  length(Os, NO), format(atom(Said), '~w ok', [NO])
        ;   member(L, Ls), member(E, ['error:', 'Error:', 'ERROR', ' passed', ' failed']), sub_atom(L, _, _, _, E)
        ->  ep_status_short(L, Said)
        ;   Said = ''
        )
    ).

%% one line, no backquote and no table's bar, a hundred characters
ep_status_short(L0, L) :-
    atom_codes(L0, Cs0),
    findall(C, ( member(C, Cs0), C \== 0'`, C >= 32 ), Cs1), atom_codes(L1, Cs1),
    split_string(L1, "", " \t", [S]), atom_string(L2, S),
    ( atom_length(L2, N), N > 100 -> sub_atom(L2, 0, 100, _, L3), atom_concat(L3, '...', L) ; L = L2 ).

%% ---- a request and its reply ------------------------------------------------------

%% ep_status_request(+Request, +Body): the results the request brings
ep_status_request(Request, Body) :-
    (   ep_status_mode(M), M \== off
    ->  get_time(Now),
        ep_claims_turn(Request, Body, Session-Turn),
        ep_json_get(Body, messages, Ms),
        (   ep_status_turn(Session, Turn, _, _, _, _, _) -> true
        ;   retractall(ep_status_turn(Session, _, _, _, _, _, _)), retractall(ep_status_done(Session, _)),
            ep_status_head(Head),
            assertz(ep_status_turn(Session, Turn, Now, 0, 0, 0, Head))
        ),
        retractall(ep_status_next(Session, _, _)),
        reverse(Ms, Rs), ep_time_tail(Rs, Tail0), reverse(Tail0, Tail),
        findall(done(W, S, Said),
                ( member(json(P), Tail), memberchk(tool_call_id-Id, P), ep_status_call(Id, Session, W, T0), W = run(_, _, _),
                  S is Now - T0, ( ep_time_message_text(P, T) -> true ; T = '' ), ep_status_said(T, Said) ), Ds),
        retractall(ep_status_call(_, Session, _, _)),
        ( retract(ep_status_done(Session, Ds0)) -> true ; Ds0 = [] ),
        append(Ds0, Ds, Ds1),
        assertz(ep_status_done(Session, Ds1))
    ;   true
    ).

ep_status_head(Head) :-
    ( ep_closing_repo(Repo), catch(repo_git(Repo, 'rev-parse HEAD', [Head0|_]), _, fail) -> Head = Head0 ; Head = none ).

%% ep_status_reply(+Request, +Body, +Resp0, -Resp): the reply with its lines
ep_status_reply(Request, Body, Resp0, Resp) :-
    (   ep_status_mode(Mode), Mode \== off,
        ep_claims_turn(Request, Body, Session-Turn),
        ep_status_turn(Session, Turn, Start, Steps0, Cost0, Shown, Head0),
        catch(json_parse(Resp0, json(Pairs)), _, fail),
        memberchk(choices-[json(Choice)|_], Pairs), memberchk(message-json(Message), Choice),
        ( memberchk(tool_calls-Calls, Message), is_list(Calls) -> true ; Calls = [] )
    ->  get_time(Now), Steps is Steps0 + 1,
        ep_status_cost(Resp0, C), Cost is Cost0 + C,
        findall(W, ( member(Call, Calls), catch(ep_status_what(Call, W), _, fail) ), Ws),
        forall(( member(json(CP), Calls), memberchk(id-Id, CP), catch(ep_status_what(json(CP), W1), _, fail) ), assertz(ep_status_call(Id, Session, W1, Now))),
        ( Ws == [] -> true ; assertz(ep_status_next(Session, Ws, Now)) ),
        ( ep_status_done(Session, Ds) -> true ; Ds = [] ),
        ep_status_commits(Head0, Head, Commits),
        (   ep_status_due(Mode, Ws, Ds, Commits, Steps, Now, Shown)
        ->  ep_status_lines(Steps, Now - Start, Cost, Ds, Commits, Ws, Lines),
            ep_reply_text(Resp0, Text),
            ( Text == '' -> New = Lines ; atomic_list_concat([Text, '\n\n', Lines], New) ),
            ep_reply_with_text(Resp0, New, Resp),
            Shown1 = Now, Head1 = Head,
            retractall(ep_status_done(Session, _))
        ;   Resp = Resp0, Shown1 = Shown, Head1 = Head0
        ),
        retractall(ep_status_turn(Session, _, _, _, _, _, _)),
        assertz(ep_status_turn(Session, Turn, Start, Steps, Cost, Shown1, Head1))
    ;   Resp = Resp0
    ).

ep_status_cost(Resp, C) :-
    (   ep_backend_mode(anthropic)
    ->  ep_usage(Resp, usage(P, O, _, _, H)), ep_cache_writes(w(W, W1)), ep_request_cost(P, H, W, W1, O, C)
    ;   C = 0
    ).

%% the commits made since the last lines, their subjects, oldest first
ep_status_commits(Head0, Head, Commits) :-
    (   Head0 \== none, ep_status_head(Head), Head \== none, Head \== Head0,
        ep_closing_repo(Repo),
        format(atom(Args), 'log --reverse --format=%s ~w..~w', [Head0, Head]),
        catch(repo_git(Repo, Args, Ls), _, fail)
    ->  exclude(==(''), Ls, Commits)
    ;   Commits = [], ( nonvar(Head) -> true ; Head = Head0 )
    ).

%% ep_status_due(+Mode, +Next, +Done, +Commits, +Steps, +Now, +Shown)
ep_status_due(_, [], _, _, Steps, _, _) :- !, Steps > 1.
ep_status_due(each, _, _, _, _, _, _) :- !.
ep_status_due(on, _, _, _, 1, _, _) :- !.
ep_status_due(on, _, _, [_|_], _, _, _) :- !.
ep_status_due(on, _, _, _, _, Now, Shown) :- Now - Shown >= 300, !.
ep_status_due(on, _, Ds, _, _, _, _) :- member(done(_, S, _), Ds), S >= 60, !.
ep_status_due(on, Ws, _, _, _, _, _) :- member(question, Ws), !.
ep_status_due(on, Ws, _, _, _, _, _) :-
    member(run(Ks, S, W), Ws),
    ( W == true ; S >= 60 ; Ks \== [], ep_time_repo(R), ep_time_longest(R, Ks, L, _), L >= 60 ), !.

%% ---- the lines ---------------------------------------------------------------------

ep_status_lines(Steps, Age0, Cost, Ds, Commits, Ws, Lines) :-
    ep_status_mark(Mark), Age is Age0, ep_status_time(Age, AgeT),
    ( Cost > 0 -> ep_status_money(Cost, M), atom_concat(', ', M, CostT) ; CostT = '' ),
    ( Ws == [] -> Head = 'finished: ' ; Head = 'step ' ),
    ( Ws == [] -> ( Steps =:= 1 -> U = ' step' ; U = ' steps' ) ; U = '' ),
    format(atom(L1), '~w~w~w~w, ~w~w', [Mark, Head, Steps, U, AgeT, CostT]),
    ep_status_done_parts(Ds, Commits, DPs),
    ep_status_next_parts(Ws, NPs),
    ( DPs == [] -> L2 = [] ; atomic_list_concat(DPs, '; ', D), atom_concat('> Done: ', D, D1), L2 = [D1] ),
    ( NPs == [] -> L3 = [] ; atomic_list_concat(NPs, '; ', N), atom_concat('> Next: ', N, N1), L3 = [N1] ),
    append([[L1], L2, L3], Ls), atomic_list_concat(Ls, '\n', Lines).

ep_status_money(C, T) :- Cents is round(C * 100), D is Cents // 100, R is Cents mod 100, ( R < 10 -> P = '0' ; P = '' ), format(atom(T), '$~w.~w~w', [D, P, R]).

%% the commits, the programs that ran (the last run of each, five at
%% most), and what the working tree holds
ep_status_done_parts(Ds, Commits, Parts) :-
    findall(T, ( member(C, Commits), ep_status_short(C, C1), format(atom(T), 'committed "~w"', [C1]) ), P1),
    reverse(Ds, Rs), ep_status_newest(Rs, [], Ns0),
    ( length(F, 5), append(F, [_|_], Ns0) -> Ns1 = F ; Ns1 = Ns0 ), reverse(Ns1, Ns),
    findall(T, ( member(done(run(Ks, _, _), S, Said), Ns), ep_status_names(Ks, N), ep_status_time(S, ST),
                 ( Said == '' -> format(atom(T), '~w ~w', [N, ST]) ; format(atom(T), '~w ~w, ~w', [N, ST, Said]) ) ), P2),
    (   ep_closing_repo(Repo), catch(repo_git(Repo, 'diff --shortstat HEAD', [Sh0|_]), _, fail), Sh0 \== ''
    ->  ep_status_short(Sh0, Sh), P3 = [Sh] ; P3 = [] ),
    append([P1, P2, P3], Parts).

ep_status_newest([], _, []).
ep_status_newest([done(run(Ks, S, W), T, Said)|Ds], Seen, Ns) :-
    (   ( Ks == [] ; memberchk(Ks, Seen) ) -> ep_status_newest(Ds, Seen, Ns)
    ;   Ns = [done(run(Ks, S, W), T, Said)|Ns1], ep_status_newest(Ds, [Ks|Seen], Ns1) ).

ep_status_next_parts(Ws, Parts) :-
    ep_time_repo(Repo),
    findall(T, ( member(run(Ks, S, W), Ws), ep_status_run(Repo, Ks, S, W, T) ), P1),
    findall(F, member(edit(F), Ws), Fs0), sort(Fs0, Fs),
    ( Fs == [] -> P2 = [] ; atomic_list_concat(Fs, '`, `', FT), format(atom(E), 'edits `~w`', [FT]), P2 = [E] ),
    ( memberchk(question, Ws) -> P3 = ['a question to you'] ; P3 = [] ),
    findall(x, member(look, Ws), Ls), length(Ls, NL),
    ( NL =:= 0 -> P4 = [] ; NL =:= 1 -> P4 = ['a look-up'] ; format(atom(L), '~w look-ups', [NL]), P4 = [L] ),
    append([P1, P2, P3, P4], Parts).

ep_status_run(_, [], S, false, T) :- !, ep_status_time(S, ST), format(atom(T), 'waits ~w', [ST]).
ep_status_run(_, [], _, true, 'waits for a command in the background') :- !.
ep_status_run(Repo, Ks, _, _, T) :-
    ep_status_names(Ks, N),
    (   ep_time_longest(Repo, Ks, L, Runs)
    ->  ep_status_time(L, LT), ( Runs =:= 1 -> format(atom(T), '~w, ~w the last time', [N, LT]) ; format(atom(T), '~w, up to ~w before', [N, LT]) )
    ;   format(atom(T), '~w, not measured yet', [N])
    ).

%% ---- the page ------------------------------------------------------------------------

%% ep_status_page(-Codes): each session, now
ep_status_page(Codes) :-
    get_time(Now),
    findall(T, ( ep_status_turn(S, _, Start, Steps, Cost, _, _), ep_status_session(S, Start, Steps, Cost, Now, T) ), Ts),
    ( Ts == [] -> A = 'no session yet\n' ; atomic_list_concat(Ts, '\n', A) ),
    atom_codes(A, Codes).

ep_status_session(S, Start, Steps, Cost, Now, T) :-
    Age is Now - Start, ep_status_time(Age, AT),
    ( Cost > 0 -> ep_status_money(Cost, M), atom_concat(', ', M, CT) ; CT = '' ),
    (   ep_status_next(S, Ws, T0)
    ->  ep_status_next_parts(Ws, Ps), atomic_list_concat(Ps, '; ', P), R is Now - T0, ep_status_time(R, RT),
        format(atom(L), 'in hand for ~w: ~w', [RT, P])
    ;   L = 'no tool call in hand' ),
    ( ep_status_done(S, Ds) -> true ; Ds = [] ),
    ep_status_done_parts(Ds, [], DPs),
    ( DPs == [] -> DT = '' ; atomic_list_concat(DPs, '; ', D), format(atom(DT), 'done: ~w~n', [D]) ),
    ( Steps =:= 1 -> StepT = step ; StepT = steps ),
    format(atom(T), 'session ~w: ~w ~w, ~w~w~n~w~n~w', [S, Steps, StepT, AT, CT, L, DT]).

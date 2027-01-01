%% coding/endpoint/keepalive.pl -- THE PROMPT CACHE KEPT WHILE A TOOL RUNS (2.98.0).
%%
%% A conversation's cache is kept five minutes from its last use. A gate, a
%% build or a question to the user takes longer, and the next request writes
%% its whole prefix again: over the nine measured arms of the AND-parallelism
%% benchmark, the two cicilang runs and the candles', the writes cost $13.11,
%% and $5.8 of it was prefixes written a second time. An hour's cache for the
%% conversation would have made it $10.26 (each write costs 2 times the input
%% price, not 1.25); a read of the prefix every four minutes, $7.29.
%%
%% So, where a reply hands the agent a tool call, the endpoint leaves the
%% request it answered, its max_tokens 1, in a file of the session's, and
%% starts keepalive.sh, which posts it every CODING_ENDPOINT_KEEPALIVE_EVERY
%% seconds until the session's next request takes the mark away. A read
%% costs a twentieth of the input price; twelve of them, 48 minutes, less
%% than half of one write.
%%
%% The process outlives the reply, so it is started by closed.sh, without
%% the server's sockets (2.106.0; httpd.pl says what it cost).
%%
%% It is the FIRST request the endpoint forwards for the agent's that is
%% kept: a continuation, a claims' question or a nudge is another
%% conversation, and the agent's next request goes on from its own.
%%
%% Settings:
%%   CODING_ENDPOINT_KEEPALIVE        12; the reads a tool call has, 0 or off
%%                                    none. Only where prompts are cached
%%                                    (ep_prompt_cache_on/0) and the backend
%%                                    speaks Anthropic's wire
%%   CODING_ENDPOINT_KEEPALIVE_EVERY  240 seconds
%%   CODING_ENDPOINT_KEEPALIVE_MIN    30000; the prompt tokens under which a
%%                                    prefix is not worth a read
%%   CODING_ENDPOINT_KEEPALIVE_DIR    the files' directory, /tmp unless set

:- use_module(library(process)).
:- use_module(library(os)).
:- use_module('coding/shell.pl').

ep_keep_max(Max) :-
    ep_env('CODING_ENDPOINT_KEEPALIVE', '12', V0),
    downcase_atom(V0, V),
    (   atom_number(V, N), integer(N), N >= 0 -> Max = N
    ;   memberchk(V, [off, no, false]) -> Max = 0
    ;   Max = 12
    ).

ep_keep_on :-
    ep_backend_mode(anthropic),
    ep_prompt_cache_on,
    ep_keep_max(Max), Max > 0.

%% the session's files: its name in letters, digits, `_' and `-' alone. A
%% body is a request's own, named by the time too: keepalive.sh takes its
%% body away as it ends, and must not take the next request's
ep_keep_files(Session, Body, Mark) :-
    ep_env('CODING_ENDPOINT_KEEPALIVE_DIR', '/tmp', Dir),
    atom_codes(Session, Cs0),
    findall(C, ( member(C, Cs0), ep_keep_code(C) ), Cs),
    Cs \== [],
    atom_codes(S, Cs),
    os_pid(Pid),
    get_time(T), Ms is truncate(T * 1000),
    format(atom(Body), '~w/ep_keep_~w_~w_~w.json', [Dir, Pid, S, Ms]),
    format(atom(Mark), '~w/ep_keep_~w_~w.mark', [Dir, Pid, S]).

ep_keep_code(C) :-
    ( C >= 0'a, C =< 0'z ; C >= 0'A, C =< 0'Z ; C >= 0'0, C =< 0'9 ; C == 0'_ ; C == 0'- ), !.

%% ep_keep_begin(+Request, +Aside): a request of the session has come: the
%% reads for the one before it end, and the first request forwarded for
%% this one is the one to keep
ep_keep_begin(Request, Aside) :-
    nb_setval('$ep_keep_body', none),
    (   Aside == false,
        ep_keep_on,
        ep_session_id(Request, Session), Session \== '-',
        ep_keep_files(Session, Body, Mark)
    ->  ( exists_file(Mark) -> catch(delete_file(Mark), _, true) ; true ),
        nb_setval('$ep_keep_body', Body)
    ;   true
    ).

%% ep_keep_codes(+Codes): the wire body as it is posted, kept once a
%% request, its reply one token. ep_anthropic_post/6 puts max_tokens first
ep_keep_codes(Codes) :-
    (   catch(nb_getval('$ep_keep_body', Body), _, fail),
        atom(Body), Body \== none,
        ep_keep_one_token(Codes, Kept)
    ->  nb_setval('$ep_keep_body', kept(Body)),
        get_time(T), nb_setval('$ep_keep_time', T),
        ( catch(ep_keep_write(Body, Kept), _, fail) -> true ; nb_setval('$ep_keep_body', none) )
    ;   true
    ).

%% the file is the conversation: its owner's alone
ep_keep_write(File, Codes) :-
    write_file_from_codes(File, []),
    codegen_shell_quote(File, QFile),
    format(atom(Cmd), 'chmod 600 ~w', [QFile]),
    proc_run(Cmd, 10000, _, 0),
    write_file_from_codes(File, Codes).

ep_keep_one_token(Codes, Kept) :-
    atom_codes('{"max_tokens":', Head),
    append(Head, Rest0, Codes),
    ep_keep_digits(Rest0, Rest), Rest \== Rest0,
    append(Head, [0'1|Rest], Kept).

ep_keep_digits([C|Cs], Rest) :- C >= 0'0, C =< 0'9, !, ep_keep_digits(Cs, Rest).
ep_keep_digits(Cs, Cs).

%% ep_keep_start(+Request, +Status, +Resp): the reply goes to the agent.
%% One with a tool call starts the reads
%% (and takes the body with it as it ends); any other's body goes now
ep_keep_start(Request, Status, Resp) :-
    (   catch(nb_getval('$ep_keep_body', kept(Body)), _, fail)
    ->  nb_setval('$ep_keep_body', none),
        (   Status =:= 200,
            ep_reply_calls(Resp),
            ep_usage(Resp, usage(Prompt, _, _, _, _)),
            ep_int('CODING_ENDPOINT_KEEPALIVE_MIN', 30000, Min), Prompt >= Min,
            ep_session_id(Request, Session),
            ep_keep_files(Session, _, Mark),
            nb_getval('$ep_keep_time', T0),
            catch(ep_keep_spawn(Session, Body, Mark, T0), _, fail)
        ->  true
        ;   catch(delete_file(Body), _, true)
        )
    ;   true
    ).

%% THE SESSION IS A CLIENT'S TEXT, from a header of its request: each word of
%% the command is quoted, so the shell runs nothing of it. keepalive.sh puts
%% it into a line of the trace, so it goes there as the inside of a JSON
%% string
ep_keep_spawn(Session, Body, Mark, T0) :-
    Start is truncate(T0), Part is truncate(T0 * 1000) mod 1000,
    format(atom(Word), '~w-~w', [Start, Part]),
    atom_codes(Word, WCs), write_file_from_codes(Mark, WCs),
    ep_int('CODING_ENDPOINT_KEEPALIVE_EVERY', 240, Every),
    ep_keep_max(Max),
    ep_backend_url(Url),
    ep_env('CODING_ENDPOINT_TRACE', '', Trace),
    os_pid(Pid),
    absolute_file_name('coding/endpoint/closed.sh', Closed),
    absolute_file_name('coding/endpoint/keepalive.sh', Sh),
    json_codes(Session, SCs0), append([0'"|SCs], [0'"], SCs0), atom_codes(SessionJ, SCs),
    maplist(codegen_shell_quote, [Closed, Sh, Body, Mark, Every, Max, Pid, Url, Trace, SessionJ], [QClosed|Qs]),
    atomic_list_concat(Qs, ' ', Words),
    %% spawned by a shell that ends at once: no child is left for the
    %% endpoint to reap
    format(atom(Cmd), '( exec sh ~w sh ~w ) </dev/null >/dev/null 2>&1 &', [QClosed, Words]),
    proc_spawn(Cmd, P),
    proc_wait(P, 5000, _).

%% a reply that hands the agent a tool call
ep_reply_calls(Resp) :-
    catch(json_parse(Resp, json(Pairs)), _, fail),
    memberchk(choices-[json(Choice)|_], Pairs),
    memberchk(message-json(Message), Choice),
    memberchk(tool_calls-Calls, Message),
    is_list(Calls), Calls \== [].

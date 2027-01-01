%% coding/endpoint/httpd.pl -- start the non-streaming cocolog endpoint.
%%
%%     ../cocolog/cocolog -s coding/endpoint/httpd.pl
%%
%% The pages live in httpd_core.pl. This file only reads the port, says
%% what the guards are, and serves.
%%
%% The endpoint binds INADDR_ANY because library(tcp) has no host argument;
%% set CODING_ENDPOINT_TOKEN and keep the port behind a firewall.
%%
%% EACH REPLY ENDS ITS CONNECTION (2.106.0). One connection is served at a
%% time, so an agent's idle one held up every other request until it was
%% given up, two seconds after its last reply. From 2.98.0 to 2.105.0 it did
%% not even end then: keepalive.sh, which runs on after a reply that hands
%% out a tool call, had inherited it and held it open. So the agent sent its
%% next request where nobody read it, and asked again only when it had
%% waited 300 s for the reply. Half the time of two agent runs went so
%% (coding/bench/and-parallelism/round2/waits/).

:- use_module(library(httpd)).
:- use_module(library(tcp)).
:- use_module(library(process)).
:- use_module('coding/endpoint/httpd_core.pl').

%% The English template (library(reasoning/typology)) loads as the file
%% loads, not in main/0: a goal the load runs writes nothing through to the
%% store, so under --embed (run-httpd.sh) the template's tables stay in
%% this process and the store holds only what the requests taught
%% (ir_repair.pl). main/0's call is then a no-op.
:- initialization(ep_english_template).

main :-
    ep_int('CODING_ENDPOINT_PORT', 8787, Port),
    ep_port_wait(Port, 25),
    ep_backend_url(Backend),
    format("cocolog coding endpoint on port ~w (non-streaming backend: ~w)~n",
           [Port, Backend]),
    ep_english_template,
    ep_token(Token),
    %% A page's inferences: method B's searches (derive_note.pl) are
    %% bounded by their seconds, and one function's can pass 100 million.
    ep_int('CODING_ENDPOINT_PAGE_LIMIT', 10000000000, PageLimit),
    (   Token == ''
    ->  format(user_error,
               "warning: CODING_ENDPOINT_TOKEN is empty: the chat is open to every client of the port, so no claim of a reply is run, nothing is looked up in CODING_ENDPOINT_REPO, and the routes of bugyguard are refused~n", [])
    ;   format(user_error, "every request needs Authorization: Bearer TOKEN~n", [])
    ),
    httpd_serve(Port, [ max_request(16777216),
                        page_limit(PageLimit),
                        concurrency(none),
                        keep_alive(false),
                        read_timeout(15000),
                        accept_timeout(-1) ]).     % for ever: at an hour's silence, the default, it ended

%% ep_port_wait(+Port, +Tries): the port can be had. What an endpoint that
%% was killed a moment ago leaves behind can hold it for a moment more: so a
%% port in use is tried five times a second. One that stays taken, or is
%% refused for another reason, is said by name.
ep_port_wait(Port, N) :-
    (   tcp_listen(Port, S)
    ->  tcp_close(S)
    ;   tcp_why(Why),
        (   N > 0, sub_atom(Why, _, _, 0, 'in use')
        ->  proc_sleep(200), N1 is N - 1, ep_port_wait(Port, N1)
        ;   format(user_error, "the endpoint cannot listen on port ~w: ~w~n", [Port, Why]),
            halt(1)
        )
    ).

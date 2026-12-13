%% coding/endpoint/httpd.pl -- start the non-streaming cocolog endpoint.
%%
%%     ../cocolog/cocolog -s coding/endpoint/httpd.pl
%%
%% The pages live in httpd_core.pl. This file only reads the port, says
%% what the guards are, and serves.
%%
%% The endpoint binds INADDR_ANY because library(tcp) has no host argument;
%% set CODING_ENDPOINT_TOKEN and keep the port behind a firewall.

:- use_module(library(httpd)).
:- use_module('coding/endpoint/httpd_core.pl').

%% The English template (library(reasoning/typology)) loads as the file
%% loads, not in main/0: a goal the load runs writes nothing through to the
%% store, so under --embed (run-httpd.sh) the template's tables stay in
%% this process and the store holds only what the requests taught
%% (ir_repair.pl). main/0's call is then a no-op.
:- initialization(ep_english_template).

main :-
    ep_int('CODING_ENDPOINT_PORT', 8787, Port),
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
               "warning: CODING_ENDPOINT_TOKEN is empty; the port is open to every client~n", [])
    ;   format(user_error, "every request needs Authorization: Bearer TOKEN~n", [])
    ),
    httpd_serve(Port, [ max_request(16777216),
                        page_limit(PageLimit),
                        concurrency(none),
                        keep_alive(true),
                        read_timeout(15000),
                        accept_timeout(3600000) ]).

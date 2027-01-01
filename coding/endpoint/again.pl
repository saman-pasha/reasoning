%% coding/endpoint/again.pl -- A CLIENT THAT HAS LEFT, AND ONE THAT ASKS AGAIN (2.107.0).
%%
%% An agent waits a limited time for a reply to begin, OpenCode 300 s, then it
%% leaves and asks the same again. The endpoint sends a reply when all of it
%% is there, and answers one request at a time. So the reply to a request of
%% several model calls, or to one that had waited for others, went to nobody,
%% and the work was done and paid for again. config/ lets a reply take an
%% hour. For a client that leaves earlier:
%%
%%   1. No work is begun for a client that has left while it waited.
%%   2. A reply that is ready when its client has left is kept for an hour.
%%      The same request has it at once: the same page, session, token and
%%      x-coding-reasoning, and the same body, compared whole. A reply that
%%      was taken is not kept, so the same request again is a new question.
%%      (Codex can write the keys of an object in another order when it asks
%%      again: such a body is the same.)
%%
%% Work in hand goes on when its client leaves: it may be back in two seconds.
%%
%% A client has left when its side of the connection has ended. One that ends
%% its sending side before the work begins, as `nc -N' does, looks the same,
%% to nginx too: it has a 499 that says so, and no reply.

:- use_module(library(tcp)).

%% ep_again(+Request, :Page, -Reply)
ep_again(Request, Page, Reply) :-
    ep_time_page_begins,
    ep_again_(Request, Page, Reply), !,
    ep_time_page_ends.

ep_again_(Request, Page, Reply) :-
    (   ep_client_left, ep_token_ok(Request)
    ->  ep_again_trace(Request, left, 499),
        ep_error_reply(Request, 499, 'the client ended its side of the connection before the reply', Reply)
    ;   ep_again_key(Request, Key, Body),
        (   ep_again_take(Key, Body, Reply0)
        ->  ep_again_trace(Request, again, 200),
            ep_again_begins(Request),
            Reply = Reply0
        ;   call(Page, Request, Reply)
        ),
        !,
        (   Reply = reply(200, _, _), ep_client_left
        ->  ep_again_keep(Key, Body, Reply)
        ;   true
        )
    ).

%% the endpoint's sockets are its port and the one connection it serves. A
%% read that does not wait fails on both; on a connection that the client has
%% ended it says so
ep_client_left :-
    catch(tcp_sockets(Ss), _, fail),
    member(S, Ss),
    \+ tcp_read(S, 1, 0, _),
    tcp_why(W), memberchk(W, ['end of stream', 'Connection reset by peer']), !.

ep_again_key(Request, key(Path, Session, Token, Note), Body) :-
    Request = request(_, Path, _, _, _, Body),
    ep_session_id(Request, Session),
    ep_header(Request, authorization, '-', Token),
    ep_header(Request, 'x-coding-reasoning', '-', Note).

%% ---- the replies kept --------------------------------------------------------
%%
%% Four at most, in globals of this process: a conversation is not written
%% to the store. The index is small, and the body and the reply of an entry
%% are read only where its key and its length fit.

ep_again_index(Is) :-
    ( catch(nb_getval('$ep_again', Is0), _, fail) -> true ; Is0 = [] ),
    get_time(Now),
    findall(I, ( member(I, Is0), I = kept(_, T, _, _), Now - T < 3600 ), Is),
    (   Is == Is0 -> true
    ;   forall(( member(I, Is0), \+ memberchk(I, Is), I = kept(N, _, _, _) ), ep_again_set(N, none)),
        nb_setval('$ep_again', Is)
    ).

ep_again_set(N, V) :- atom_concat('$ep_again_', N, G), nb_setval(G, V).

ep_again_take(Key, Body, Reply) :-
    ep_again_index(Is), Is \== [],
    length(Body, L),
    member(I, Is), I = kept(N, _, Key0, L0), Key0 == Key, L0 =:= L,
    atom_concat('$ep_again_', N, G), nb_getval(G, Body0-Reply0), ep_again_same(Body0, Body), !,
    Reply = Reply0,
    ep_again_set(N, none),
    exclude(==(I), Is, Is1), nb_setval('$ep_again', Is1).

ep_again_same(B0, B) :- B0 == B, !.
ep_again_same(B0, B) :-
    catch(( json_parse(B0, J0), json_parse(B, J) ), _, fail),
    ep_again_sorted(J0, S0), ep_again_sorted(J, S), S0 == S.

ep_again_sorted(json(Ps0), json(Ps)) :- !, findall(K-V, ( member(K-V0, Ps0), ep_again_sorted(V0, V) ), Ps1), msort(Ps1, Ps).
ep_again_sorted([V0|Vs0], [V|Vs]) :- !, ep_again_sorted(V0, V), ep_again_sorted(Vs0, Vs).
ep_again_sorted(V, V).

%% the reply's tools begin now, not when it was ready: times.pl does not
%% measure them, and status.pl counts from here
ep_again_begins(Request) :-
    ep_session_id(Request, S), get_time(Now),
    retractall(ep_time_call(_, _, _, _, _, _, S)),
    forall(retract(ep_status_call(Id, S, W, _)), assertz(ep_status_call(Id, S, W, Now))),
    forall(retract(ep_status_next(S, Ws, _)), assertz(ep_status_next(S, Ws, Now))).

%% What the work taught the store is committed here: the reply cannot be
%% written, and then the server takes the connection's changes back
ep_again_keep(Key, Body, Reply) :-
    catch(zigurat_commit, _, true),
    ep_again_index(Is0),
    (   member(N, [1, 2, 3, 4]), \+ memberchk(kept(N, _, _, _), Is0) -> Is = Is0
    ;   Is0 = [kept(N, _, _, _)|Is]
    ),
    length(Body, L), get_time(T),
    ep_again_set(N, Body-Reply),
    append(Is, [kept(N, T, Key, L)], Is1), nb_setval('$ep_again', Is1).

%% a line of the trace: no model was asked
ep_again_trace(Request, Mode, Status) :-
    ep_env('CODING_ENDPOINT_TRACE', '', File),
    (   File == '' -> true
    ;   get_time(Now), ep_session_id(Request, Session),
        json_codes(json([ts-Now, session-Session, mode-Mode, status-Status]), Cs), append(Cs, [10], Line),
        ignore(catch(append_file_from_codes(File, Line), _, true))
    ).

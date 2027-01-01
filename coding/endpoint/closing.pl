%% coding/endpoint/closing.pl -- THE CLOSING CHECK (2.85.0).
%%
%% NOTDONE.md's project frame entry: the coding endpoint gave its prompts
%% the process groups (2.73.0) and checked no closing obligation itself;
%% its claims check was the monitoring. The loop the reasoning owns
%% checks its FINALIZING pieces (the version, STATUS.md, a test file swipl
%% also runs, ...) against the repository's own rules. Now the endpoint
%% does the same at the end of an agent's turn.
%%
%% When a reply ends the agent's turn (no tool call; after the claims
%% check), the endpoint reads the repository the agent works in
%% (CODING_ENDPOINT_REPO): the files its working tree changed against
%% HEAD, the change's kinds by where they are, and the rules of those
%% kinds that the repository states (coding/repo/finalize.pl's
%% finalize_tree_open/2, over discover.pl's repo_rules/3). Where a rule's
%% piece is open -- its file not changed, its condition met -- the endpoint
%% asks the backend once more, in the same conversation, with the open
%% rules and the lines of the repository that state them, and the agent
%% gets THAT reply, headed by what the reasoner found. Once a user turn.
%%
%% Settings:
%%   CODING_ENDPOINT_REPO      unset; the repository's checkout, which
%%                             turns the check on where a token is set
%%   CODING_ENDPOINT_CLOSING   on; off checks nothing

:- use_module('coding/repo/discover.pl').
:- use_module('coding/repo/finalize.pl').

ep_closing_on :-
    ep_env('CODING_ENDPOINT_CLOSING', on, V), V \== off.

%% the repository that the chat reads. With no CODING_ENDPOINT_TOKEN there is
%% none: each client of the port would be told what it holds (3.1.0)
ep_closing_repo(Repo) :-
    ep_token(Token), Token \== '',
    ep_env('CODING_ENDPOINT_REPO', '', Repo), Repo \== ''.

%% ep_closing_reply(+Request, +Body, +Alias, +Title, +ToolCount, +Status,
%% +Resp0, -Resp): an agent's turn (tools offered, no title request)
ep_closing_reply(Request, Body, Alias, Title, ToolCount, Status, Resp0, Resp) :-
    (   Status =:= 200,
        Title == false,
        ToolCount > 0,
        ep_closing_on,
        ep_closing_repo(Repo),
        ep_reply_final(Resp0),
        ep_claims_turn(Request, Body, Key),
        \+ ep_closing_done(Key),
        ep_work_base(Key, Base),
        catch(finalize_tree_open(Repo, Base, Open), _, fail),
        Open \== []
    ->  ep_closing_note(Key),
        ep_closing_texts(Open, Found, Nudge),
        ep_reply_text(Resp0, Text0),
        (   ep_closing_answered(Text0, Open)
        ->  %% (2.94.0) the reply names each open rule already: it met it or
            %% said why not, and the backend is not asked again
            atomic_list_concat([Found, '\n\n', Text0], Text),
            ep_reply_with_text(Resp0, Text, Resp)
        ;   catch(ep_closing_ask(Body, Alias, Resp0, Nudge, Found, Resp1), _, fail)
        ->  Resp = Resp1
        ;   atomic_list_concat([Found, '\n\n', Text0], Text),
            ep_reply_with_text(Resp0, Text, Resp)
        )
    ;   Resp = Resp0
    ).

%% (2.94.0) THE REPLY ALREADY ANSWERS THE RULES. In the A/B run (2.93.2)
%% both agents' last replies said why COMPAT.md and test/files/ did not
%% apply, as checks.sh had listed them open, and the closing check asked
%% again all the same: a call that brought the same answer. A reply that
%% names the file (or the directory) of every open rule has met it or said
%% why not; the agent gets the head, and the backend is not asked.
ep_closing_answered(Text, Open) :-
    atom(Text),
    forall(member(open(_, W, _, _), Open),
           (   ( sub_atom(W, B, 1, 0, '/') -> sub_atom(W, 0, B, _, W1) ; W1 = W ),
               sub_atom(Text, _, _, _, W1) )).

%% the backend asked once more: the conversation, the agent's last reply,
%% and the open rules; the reply headed by what the reasoner found
ep_closing_ask(Body, Alias, Resp0, Nudge, Found, Resp) :-
    ep_reply_text(Resp0, Text0),
    ep_json_get(Body, messages, Messages),
    append(Messages, [json([role-assistant, content-Text0]),
                      json([role-user, content-Nudge])], Messages2),
    ep_json_set(Body, messages, Messages2, Body2),
    ep_forward(Body2, Alias, Status2, Resp2),
    Status2 =:= 200,
    ep_usage(Resp0, U0), ep_usage(Resp2, U2), ep_usage_add(U0, U2, U),
    ep_reply_text(Resp2, Text2),
    atomic_list_concat([Found, '\n\n', Text2], Text),
    ep_reply_with_text(Resp2, Text, Resp2a),
    ep_reply_usage(Resp2a, U, Resp).

%% the head the agent sees and the question the backend gets
ep_closing_texts(Open, Found, Nudge) :-
    length(Open, N),
    findall(L, ( member(open(_, W, What, F:Ln), Open), format(atom(L), '- ~w: ~w (~w:~w)', [W, What, F, Ln]) ), Ls),
    atomic_list_concat(Ls, '\n', LT),
    format(atom(Found), '[The reasoner read the repository''s closing rules for the change in the working tree. Rules not met: ~w.\n~w]', [N, LT]),
    format(atom(Nudge), 'The reasoner read the files your work changed against the last commit and the repository''s own rules for a change of that kind. These rules are not met yet: the file each names did not change.\n\n~w\n\nMeet each of them now, or say in one line why it does not apply to this change. Then end your turn as before.', [LT]).

%% once a user turn
ep_closing_done(Key) :-
    catch(nb_getval('$ep_closing_turns', Ks), _, fail),
    memberchk(Key, Ks).

ep_closing_note(Key) :-
    (   catch(nb_getval('$ep_closing_turns', Ks0), _, fail) -> true ; Ks0 = [] ),
    nb_setval('$ep_closing_turns', [Key|Ks0]).

ep_closing_reset :-
    nb_setval('$ep_closing_turns', []).

%% (2.93.0) THE CLOSING RULES JOINED TO THE CLAIMS' QUESTION. Where the
%% claim check asks the backend again (a check that fails), the rules the
%% change leaves open go into the same question, and the closing check is
%% done for the turn: one call where there were two.
ep_closing_join(Key, Nudge0, Found0, Nudge, Found) :-
    (   ep_closing_on,
        ep_closing_repo(Repo),
        \+ ep_closing_done(Key),
        ep_work_base(Key, Base),
        catch(finalize_tree_open(Repo, Base, Open), _, fail),
        Open \== []
    ->  ep_closing_note(Key),
        ep_closing_texts(Open, CFound, CNudge),
        atomic_list_concat([Nudge0, '\n\n', CNudge], Nudge),
        atomic_list_concat([Found0, '\n\n', CFound], Found)
    ;   Nudge = Nudge0,
        Found = Found0
    ).

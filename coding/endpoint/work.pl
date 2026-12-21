%% coding/endpoint/work.pl -- A TURN THAT ENDS WITH NOTHING DONE (2.97.0).
%%
%% The first run in cicilang's repository ("do a group of the not done
%% tasks") ended after 16 steps, 14 of them look-ups: the agent asked which
%% group, was told, looked up five more places and ended its turn with
%% "I haven't changed any files", the group too large for one session. The
%% endpoint took that for the end of the work. The reasoning's own loop
%% never ends so: it breaks a task down and does its first piece
%% (coding/repo/loop.pl's WBS), and takes a piece out only where it was
%% tried and failed.
%%
%% So, where CODING_ENDPOINT_REPO names the repository and the user's turn
%% asks for work (ep_task_of_work/1: it begins with a verb that changes
%% something), the endpoint notes the repository's state at the turn's
%% first request (its HEAD, git status and the diff). When a reply ends the
%% turn and the state is the same, nothing was done: the endpoint asks the
%% backend once more, in the same conversation, for the breakdown and the
%% first piece (ep_work_nudge/2). A piece may be left out only with the
%% command that failed. Once a user turn, before the claims and the closing
%% rules are asked of the reply, which have nothing to read in a tree with
%% no change.
%%
%% The commit a turn began at is also the closing check's base (closing.pl):
%% an agent that commits its step leaves a clean tree, and through 2.96.1
%% its closing rules were asked of nothing.
%%
%% Settings:
%%   CODING_ENDPOINT_WORK      on; off asks nothing (the base is still kept)

ep_work_on :-
    ep_env('CODING_ENDPOINT_WORK', on, V),
    \+ memberchk(V, [off, '0', no, false]).

:- dynamic(ep_work_start/3).
:- dynamic(ep_work_asked/1).

%% ep_work_begin(+Request, +Body): the repository's state at the first
%% request of a user turn (its last message is the user's)
ep_work_begin(Request, Body) :-
    (   ep_closing_repo(Repo),
        ep_json_get(Body, messages, Ms),
        last(Ms, M), ep_message_role(M, user),
        ep_claims_turn(Request, Body, Key),
        \+ ep_work_start(Key, _, _),
        catch(ep_work_state(Repo, Head, State), _, fail)
    ->  assertz(ep_work_start(Key, Head, State))
    ;   true
    ).

%% HEAD, and what the working tree holds beside it
ep_work_state(Repo, Head, State) :-
    repo_git(Repo, 'rev-parse HEAD', [Head|_]),
    repo_git(Repo, 'status --porcelain --untracked-files=all', Status),
    ( catch(repo_git(Repo, 'diff HEAD', Diff), _, fail) -> true ; Diff = [] ),
    atomic_list_concat(Diff, '\n', D),
    ep_value_digest(D, Dg),
    State = Status-Dg.

%% the commit the turn began at; HEAD where the endpoint did not see it
ep_work_base(Key, Base) :-
    (   ep_work_start(Key, Base0, _) -> Base = Base0 ; Base = 'HEAD' ).

ep_work_reset :-
    retractall(ep_work_start(_, _, _)),
    retractall(ep_work_asked(_)).

%% ep_work_reply(+Request, +Body, +Alias, +Title, +ToolCount, +Status,
%% +Resp0, -Resp)
ep_work_reply(Request, Body, Alias, Title, ToolCount, Status, Resp0, Resp) :-
    (   Status =:= 200,
        Title == false,
        ToolCount > 0,
        ep_work_on,
        ep_closing_repo(Repo),
        ep_reply_final(Resp0),
        ep_claims_turn(Request, Body, Key),
        \+ ep_work_asked(Key),
        ep_work_start(Key, Head, State),
        ep_work_task(Body, Task),
        ep_task_of_work(Task),
        catch(ep_work_state(Repo, Head1, State1), _, fail),
        Head1 == Head, State1 == State
    ->  assertz(ep_work_asked(Key)),
        (   catch(ep_work_ask(Body, Alias, Resp0, Task, Resp1), _, fail)
        ->  Resp = Resp1
        ;   Resp = Resp0
        )
    ;   Resp = Resp0
    ).

%% the user's words this turn is for: the last user message
ep_work_task(Body, Task) :-
    ep_json_get(Body, messages, Ms),
    findall(T, ( member(M, Ms), ep_message_role(M, user), M = json(P),
                 memberchk(content-C, P), ep_content_text(C, T) ), Ts),
    last(Ts, Task).

ep_work_ask(Body, Alias, Resp0, Task, Resp) :-
    ep_reply_text(Resp0, Text0),
    ep_json_get(Body, messages, Messages),
    ep_work_nudge(Task, Nudge),
    append(Messages, [json([role-assistant, content-Text0]),
                      json([role-user, content-Nudge])], Messages2),
    ep_json_set(Body, messages, Messages2, Body2),
    ep_forward(Body2, Alias, Status2, Resp2),
    Status2 =:= 200,
    ep_usage(Resp0, U0), ep_usage(Resp2, U2), ep_usage_add(U0, U2, U),
    ( ep_reply_text(Resp2, Text2) -> true ; Text2 = '' ),
    ep_claims_join('[The reasoner read the repository: nothing in it has changed since this turn began. It asked for the task to be broken down and the first piece done.]',
                   Text2, Text),
    ep_reply_with_text(Resp2, Text, Resp2a),
    ep_reply_usage(Resp2a, U, Resp).

ep_work_nudge(Task0, Nudge) :-
    (   atom_length(Task0, L), L > 400
    ->  sub_atom(Task0, 0, 400, _, T1), atom_concat(T1, ' ...', Task)
    ;   Task = Task0
    ),
    format(atom(Nudge),
'The reasoner read the repository: nothing in it has changed since your turn began, and the task asks for work: "~w". That a task is large, or that its proof takes long, is no reason to end the turn. Do it in pieces, in this session:

1. Break it down. Each piece is one small change that can be proved alone: a reduction, the expected output from the reference, the edit, the check. Where a piece needs something the code does not keep yet, adding that is a piece of its own, and it comes first.
2. A piece is taken out only where you tried it and it failed: give the command and its output. That a piece looks hard takes nothing out; a narrower form of it is a piece too.
3. Do the first piece now: make its tool call in this reply. Then the next, each built on the pieces before it.
4. Run a long check in the background with its output in a file, its independent parts at the same time, and do the next piece while it runs.

If a decision is the owner''s, ask it with the question tool and go on. End your turn when the pieces are done and proved, or when each piece left has failed as 2 says.', [Task]).

%% ep_task_of_work(+Text): the text asks for a change: past the words that
%% open a request (please, now, can you, ...) it begins with a verb that
%% changes something. A question ("do you know", "is there any") and a
%% request to look (explain, show, check, run) are none.
ep_task_of_work(Text) :-
    downcase_atom(Text, Low),
    split_string(Low, " \t\n\r,.;:!?\"()`", " \t\n\r,.;:!?\"()`", Ws0),
    findall(W, ( member(S, Ws0), \+ string_length(S, 0), atom_string(W, S) ), Ws),
    ep_work_words(Ws).

ep_work_words([W|Ws]) :-
    (   ep_work_opener(W) -> ep_work_words(Ws)
    ;   W == do, Ws = [Next|_], memberchk(Next, [you, we, i, they, these, those, not]) -> fail
    ;   ep_work_verb(W)
    ).

ep_work_opener(W) :-
    memberchk(W, [please, now, yes, ok, okay, and, then, next, first, also, so, just,
                  can, could, would, will, you, we, i, want, need, to, 'let''s', lets,
                  should, must, go, ahead, with]).

ep_work_verb(W) :-
    memberchk(W, [do, fix, implement, add, make, write, change, remove, update, port,
                  build, finish, complete, continue, refactor, rewrite, replace, support,
                  correct, convert, create, move, rename, improve, reduce, clean, resolve,
                  choose, pick, take, extend, extract, split, merge, delete, drop, close,
                  solve, repair, handle, teach, introduce, migrate, optimize, optimise]).

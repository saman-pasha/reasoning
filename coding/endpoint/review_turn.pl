%% coding/endpoint/review_turn.pl -- THE REVIEW AT A TURN'S END (2.101.0).
%%
%% The owner: "The way you guide agent to correct these four points should
%% be the part of loop itself." A reviewer outside the session did three
%% things when the agent said it was done: ran the quick gates, ran the
%% forms beside the change, and sent back what was wrong, exactly.
%% coding/repo/review.pl does the first two with no model; this file puts
%% it where the agent's turn would end:
%%
%%   agent ends its turn -> the endpoint calls the review (a shell call it
%%   makes itself, in the agent's own client) -> findings: the agent mends
%%   them and ends again -> the review again, other forms -> ...
%%                                             -> none: the turn ends, with
%%   the agent's own last text and what the review ran; no model is asked
%%
%% The call is the client's to run, as any the agent makes: its timeout is
%% times.pl's, the user reads it in the status lines, and a review of some
%% minutes holds no request open. At most CODING_ENDPOINT_REVIEW rounds a
%% user's turn (2); the last round's findings are told to the user with
%% the reply, not to the agent again.
%%
%% When: the repository is one review_target/2 can judge, and the turn
%% changed something it can judge (a program, or what the compiler is made
%% of) since it began.
%%
%% Settings:
%%   CODING_ENDPOINT_REVIEW          2 rounds; 0 or off none
%%   CODING_ENDPOINT_REVIEW_SECONDS  180, the forms' time in a round

:- use_module('coding/repo/review.pl').

:- dynamic(ep_review_round/2).    % Turn's key, rounds begun
:- dynamic(ep_review_open/3).     % Call's id, Turn's key, the reply it stands for

ep_review_max(N) :-
    ep_env('CODING_ENDPOINT_REVIEW', '2', V0), downcase_atom(V0, V),
    ( atom_number(V, N0), integer(N0), N0 >= 0 -> N = N0 ; memberchk(V, [off, no, false]) -> N = 0 ; N = 2 ).

ep_review_reset :- retractall(ep_review_round(_, _)), retractall(ep_review_open(_, _, _)).

ep_review_mark('ep_review_').

%% ep_review_ask(+Request, +Body, +ToolCount, +Status, +Resp0, -Resp): a
%% reply that would end a turn whose change is not reviewed yet goes out
%% with the review's call in it
ep_review_ask(Request, Body, ToolCount, Status, Resp0, Resp) :-
    (   Status =:= 200, ToolCount > 0,
        ep_review_max(Max), Max > 0,
        ep_closing_repo(Repo),
        ep_reply_final(Resp0),
        ep_claims_turn(Request, Body, Key),
        ( ep_review_round(Key, N0) -> true ; N0 = 0 ), N0 < Max,
        catch(review_target(Repo, _), _, fail),
        ep_work_base(Key, Base), Base \== 'HEAD',
        ep_review_changed(Repo, Base),
        ep_review_shell(Body, Tool)
    ->  N is N0 + 1, retractall(ep_review_round(Key, _)), assertz(ep_review_round(Key, N)),
        ep_review_command(Request, Repo, Base, N, Command),
        ep_review_mark(Mark), get_time(T), Ms is truncate(T * 1000), format(atom(Id), '~w~w', [Mark, Ms]),
        json_codes(json([command-Command, timeout-900000]), ACs), atom_codes(Args, ACs),
        ep_review_with_call(Resp0, json([id-Id, type-function, function-json([name-Tool, arguments-Args])]), Resp),
        ep_reply_text(Resp0, Text),
        assertz(ep_review_open(Id, Key, Text))
    ;   Resp = Resp0
    ).

%% something of the turn's a review can judge: committed or not
ep_review_changed(Repo, Base) :-
    format(atom(D), 'diff --name-only ~w', [Base]), repo_git(Repo, D, L1),
    repo_git(Repo, 'ls-files --others --exclude-standard', L2),
    append(L1, L2, Ls), member(F, Ls), F \== '',
    member(E, ['.c', '.cpp', '.cc', '.pl', '.cicili', '.h', '.sh']), atom_concat(_, E, F), !.

%% the client's shell tool, by its name
ep_review_shell(Body, Name) :-
    ep_json_get(Body, tools, Tools), member(json(T), Tools), memberchk(function-json(F), T), memberchk(name-Name, F),
    memberchk(Name, [shell, bash]), !.

%% the user's words are a file the review reads the task's programs from
ep_review_command(Request, Repo, Base, N, Command) :-
    ep_tools_dir(Dir), ep_seconds('CODING_ENDPOINT_REVIEW_SECONDS', 180, S),
    ep_session_id(Request, Session), ep_review_text(Request, Session, File),
    ( File == none -> TextA = '' ; format(atom(TextA), ' --text ~w', [File]) ),
    maplist(ep_review_word, [Repo, Dir], [QRepo, QDir]),
    format(atom(Command), 'cd ~w && sh ~w/review.sh ~w --seconds ~w --seed ~w~w', [QRepo, QDir, Base, S, N, TextA]).

%% the user reads the command: a word is quoted only where the shell would
%% read it as another
ep_review_word(W, Q) :-
    atom_codes(W, Cs),
    ( member(C, Cs), \+ code_type(C, alnum), \+ memberchk(C, [0'/, 0'., 0'-, 0'_]) -> codegen_shell_quote(W, Q) ; Q = W ).

:- dynamic(ep_review_words/2).    % Session, File

ep_review_text(_, Session, File) :- ( ep_review_words(Session, File) -> true ; File = none ).

%% ep_review_note(+Request, +Body): the user's messages of the session,
%% kept for the review in a file that is its owner's alone
ep_review_note(Request, Body) :-
    (   ep_review_max(M), M > 0, ep_closing_repo(Repo), catch(review_target(Repo, _), _, fail),
        ep_json_get(Body, messages, Ms), last(Ms, L), ep_message_role(L, user),
        ep_session_id(Request, Session),
        findall(T, ( member(X, Ms), ep_message_role(X, user), ep_review_user_text(X, T) ), Ts), Ts \== []
    ->  os_pid(Pid), atom_codes(Session, SCs), findall(C, ( member(C, SCs), ep_keep_code(C) ), Cs), atom_codes(S, Cs),
        format(atom(File), '/tmp/ep_review_~w_~w.txt', [Pid, S]),
        atomic_list_concat(Ts, '\n', A), atom_codes(A, ACs), ep_keep_write(File, ACs),
        retractall(ep_review_words(Session, _)), assertz(ep_review_words(Session, File))
    ;   true
    ).

ep_review_user_text(json(P), T) :-
    memberchk(content-C, P),
    ( atom(C) -> T = C ; is_list(C), findall(X, ( member(json(Q), C), memberchk(text-X, Q), atom(X) ), Xs), atomic_list_concat(Xs, '\n', T) ).

%% the reply's text goes on, and its end is the call
ep_review_with_call(Resp0, Call, Resp) :-
    json_parse(Resp0, json(Pairs)), memberchk(choices-[json(C0)|Cs], Pairs), memberchk(message-json(M0), C0),
    ep_json_set(json(M0), tool_calls, [Call], M),
    ep_json_set(json(C0), message, M, C1), ep_json_set(C1, finish_reason, tool_calls, C),
    ep_json_set(json(Pairs), choices, [C|Cs], R), json_codes(R, Resp).

%% ep_review_result(+Body, -What): the request brings a review's result:
%% clean(Text, Reply) where it found nothing (the turn ends with the
%% agent's own reply, no backend asked), last(Text, Reply) where it found
%% something and no round is left, failed(Text, Reply) where it could not
%% run; else fails and the agent reads it
ep_review_result(Body, What) :-
    ep_json_get(Body, messages, Ms), last(Ms, json(P)), memberchk(role-tool, P), memberchk(tool_call_id-Id, P),
    ep_review_open(Id, Key, Reply),
    ( ep_time_message_text(P, Text) -> true ; Text = '' ),
    (   ( ep_time_passed(Text) ; \+ sub_atom(Text, _, _, _, 'THE REVIEW: ') ) -> What = failed(Text, Reply)
    ;   ep_review_clean(Text) -> What = clean(Text, Reply)
    ;   ep_review_max(Max), ep_review_round(Key, N), N >= Max -> What = last(Text, Reply) ).

ep_review_clean(Text) :- sub_atom(Text, _, _, _, 'No finding.'), \+ sub_atom(Text, _, _, _, '\nRED: '), !.

%% the reply that ends the turn with no backend asked
ep_review_end(What, Alias, Resp) :-
    (   What = clean(T, R) -> ep_review_from(T, T1), format(atom(A), '~w~n~n---~n~w', [R, T1])
    ;   What = failed(T, R) -> atomic_list_concat([T1|_], '\n', T), format(atom(A), '~w~n~n---~nThe reasoner''s review of this change could not run: ~w', [R, T1])
    ;   What = last(T, R), ep_review_from(T, T1), format(atom(A), '~w~n~n---~nThe reasoner''s last review found this, and it is not mended:~n~n~w', [R, T1]) ),
    get_time(Now), Created is truncate(Now),
    json_codes(json([id-'review', object-'chat.completion', created-Created, model-Alias,
                     choices-[json([index-0, message-json([role-assistant, content-A]), finish_reason-stop])],
                     usage-json([prompt_tokens-0, completion_tokens-0, total_tokens-0])]), Resp).

ep_review_from(T, T1) :- ( sub_atom(T, B, _, _, 'THE REVIEW: ') -> sub_atom(T, B, _, 0, T1) ; T1 = T ).

%% what the agent is told with a review's findings: put after the result,
%% each request the same
ep_review_told(Messages0, Messages) :-
    (   member(json(P), Messages0), ep_review_is(P)
    ->  findall(M, ( member(M0, Messages0), ( M0 = json(Q), ep_review_is(Q), ep_time_message_text(Q, T), sub_atom(T, _, _, _, 'THE REVIEW: '), \+ ep_review_clean(T)
                                            -> ep_review_ask_text(A), atomic_list_concat([T, '\n\n', A], C), ep_status_put(Q, content, C, Q1), M = json(Q1) ; M = M0 ) ), Messages)
    ;   Messages = Messages0
    ).

ep_review_is(P) :- memberchk(role-tool, P), memberchk(tool_call_id-Id, P), atom(Id), ep_review_mark(M), sub_atom(Id, 0, _, _, M).

ep_review_ask_text('The reasoner ran this review of your change as your turn was about to end; you did not call it. Each program above is valid by the reference and was made small. Now:\n- BROKEN and WRONG: mend each, and prove it with the program as it stands above, not one like it.\n- RED: a gate you did not run. Mend the code, or the check where the check is what is out of date, and run the gate whole.\n- REFUSED: mend it where that is a few lines; else name its form in the repository''s list of what is not done.\nThen commit as the repository''s rules say and end your turn. The review runs again with other forms.').

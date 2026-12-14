%% coding/endpoint/claims.pl -- THE REASONER RUNS THE AGENT'S CLAIMS (2.25.0).
%%
%% The owner (2026-12-14): "make the reasoning help on tasks that name no
%% function". Method B (derive_note.pl) helps a task that names its
%% functions by a signature: it derives them and sends the programs. A
%% task such as "do one item from the not done list" names none, and
%% through 2.24.15 the endpoint passed each of its turns to the backend
%% with the task said again in controlled English and nothing more. The
%% run on a real repository (README, "A task in a real repository") showed
%% the gap: the agent read swipl's `( call(Goal) -> fail ; fail )' as a
%% loop over every answer, wrote its code and its test from that reading,
%% and said it was done. A run of the clause it had quoted says otherwise.
%%
%% THE CLAIM CHECK. When the agent's reply ends its turn -- a reply with
%% no tool call, on a task the reasoning derived nothing for -- the
%% endpoint asks the backend, in the same conversation, for the claims
%% the work depends on, each as a Prolog check (ep_claims_prompt/1):
%%
%%     ```check
%%     claim('One sentence: what the code does.').
%%     <the code the claim is about, as Prolog clauses>
%%     check :- <a goal that succeeds only if the claim is true>.
%%     ```
%%
%% Each block is run in a process of its own by claim_run.pl, which
%% refuses a block that names a file, a process, the network or a load,
%% and proves `check' under an inference limit and a timeout. Where every
%% check holds, or there is none, the agent gets its reply as it was.
%% Where one fails or raises, the endpoint asks the backend once more,
%% with the checks that do not hold, and the agent gets THAT reply,
%% headed by what the reasoner found, so its history keeps it.
%%
%% The question goes after the conversation the backend has already seen,
%% with the same tools, so a backend that keeps a prefix cache reads all
%% but the question from it. A turn of the user's is checked at most
%% CODING_ENDPOINT_CLAIMS_LIMIT times (2), so a check that keeps failing
%% does not hold the agent for ever.
%%
%% Settings:
%%   CODING_ENDPOINT_CLAIMS          on; off checks nothing
%%   CODING_ENDPOINT_CLAIMS_LIMIT    2; the passes a user turn
%%   CODING_ENDPOINT_CLAIMS_MAX      5; the checks a pass runs
%%   CODING_ENDPOINT_CLAIMS_SECONDS  20; the time a check has
%%   CODING_ENDPOINT_CLAIMS_LOG      unset; a file each pass appends its
%%                                   checks to (2.25.1, ep_claims_log/5)

:- use_module(library(json)).
:- use_module(library(process)).
:- use_module(library(os)).

%% ---- the statistics a request's trace line carries --------------------

ep_claims_reset :-
    nb_setval('$ep_claims', claims(0, 0, 0, 0)).

%% claims(Passes, Run, Held, Failed)
ep_claims_stats(S) :-
    (   catch(nb_getval('$ep_claims', S0), _, fail)
    ->  S = S0
    ;   S = claims(0, 0, 0, 0)
    ).

ep_claims_count(Passes, Run, Held, Failed) :-
    ep_claims_stats(claims(P0, R0, H0, F0)),
    P is P0 + Passes, R is R0 + Run, H is H0 + Held, F is F0 + Failed,
    nb_setval('$ep_claims', claims(P, R, H, F)).

%% ---- when ---------------------------------------------------------------

ep_claims_on :-
    ep_env('CODING_ENDPOINT_CLAIMS', on, Value),
    downcase_atom(Value, Lower),
    \+ memberchk(Lower, [off, '0', no, false]).

%% ep_claims_reply(+Request, +Body, +Alias, +Title, +Mode, +Derived,
%%                 +ToolCount, +Status, +Resp0, -Resp)
%%
%% Resp is Resp0 unless the claim check ran and found a check that does
%% not hold. It never fails: a pass that goes wrong gives Resp0.
ep_claims_reply(Request, Body, Alias, Title, Mode, Derived, ToolCount,
                Status, Resp0, Resp) :-
    (   Status =:= 200,
        Title == false,
        Mode == reasoning,
        Derived =:= 0,
        ToolCount > 0,
        ep_claims_on,
        ep_reply_final(Resp0),
        ep_claims_turn(Request, Body, Key),
        ep_claims_room(Key)
    ->  ep_claims_note_pass(Key),
        (   catch(ep_claims_pass(Key, Body, Alias, Resp0, Resp1), _, fail)
        ->  Resp = Resp1
        ;   Resp = Resp0
        )
    ;   Resp = Resp0
    ).

%% A reply that ends the agent's turn: no tool call, and the backend
%% stopped of its own accord.
ep_reply_final(Resp) :-
    catch(json_parse(Resp, json(Pairs)), _, fail),
    memberchk(choices-[json(Choice)|_], Pairs),
    memberchk(message-json(Message), Choice),
    \+ ( memberchk(tool_calls-Calls, Message),
         is_list(Calls),
         Calls \== [] ),
    (   memberchk(finish_reason-Finish, Choice)
    ->  Finish == stop
    ;   true
    ).

%% A user's turn is the session and the number of the user's messages.
ep_claims_turn(Request, Body, Session-N) :-
    ep_session_id(Request, Session),
    ep_json_get(Body, messages, Messages),
    findall(x, ( member(M, Messages), ep_message_role(M, user) ), Xs),
    length(Xs, N).

ep_claims_room(Key) :-
    ep_int('CODING_ENDPOINT_CLAIMS_LIMIT', 2, Limit),
    ep_claims_passes(Key, Done),
    Done < Limit.

ep_claims_passes(Key, Done) :-
    (   catch(nb_getval('$ep_claims_turns', Turns), _, fail),
        memberchk(Key-Done0, Turns)
    ->  Done = Done0
    ;   Done = 0
    ).

ep_claims_note_pass(Key) :-
    (   catch(nb_getval('$ep_claims_turns', Turns0), _, fail)
    ->  true
    ;   Turns0 = []
    ),
    ep_claims_passes(Key, Done),
    Done1 is Done + 1,
    (   selectchk(Key-_, Turns0, Turns1)
    ->  true
    ;   Turns1 = Turns0
    ),
    nb_setval('$ep_claims_turns', [Key-Done1|Turns1]).

%% ---- the pass -----------------------------------------------------------

ep_claims_pass(Key, Body, Alias, Resp0, Resp) :-
    ep_claims_count(1, 0, 0, 0),
    ep_claims_ask_body(Body, Resp0, Body1),
    ep_forward(Body1, Alias, Status1, Resp1),
    Status1 =:= 200,
    ep_reply_text(Resp1, Text1),
    ep_claim_blocks(Text1, Blocks),
    ep_claims_run_all(Blocks, Results),
    include(ep_claim_failed, Results, Failed),
    length(Results, NRun),
    length(Failed, NFailed),
    NHeld is NRun - NFailed,
    ep_claims_count(0, NRun, NHeld, NFailed),
    catch(ep_claims_log(Key, Results, NRun, NHeld, NFailed), _, true),
    ep_usage(Resp0, U0),
    ep_usage(Resp1, U1),
    ep_usage_add(U0, U1, U01),
    (   Failed == []
    ->  ep_reply_usage(Resp0, U01, Resp)
    ;   ep_claims_nudge(Results, Nudge),
        ep_json_get(Body1, messages, Messages1),
        append(Messages1, [json([role-assistant, content-Text1]),
                           json([role-user, content-Nudge])], Messages2),
        ep_json_set(Body1, messages, Messages2, Body2),
        ep_claims_found(Failed, NRun, Found),
        (   catch(ep_forward(Body2, Alias, Status2, Resp2), _, fail),
            Status2 =:= 200
        ->  ep_usage(Resp2, U2),
            ep_usage_add(U01, U2, U),
            ep_reply_text(Resp2, Text2),
            ep_claims_join(Found, Text2, Text),
            ep_reply_with_text(Resp2, Text, Resp2a),
            ep_reply_usage(Resp2a, U, Resp)
        ;   ep_reply_text(Resp0, Text0),
            ep_claims_join(Found, Text0, Text),
            ep_reply_with_text(Resp0, Text, Resp0a),
            ep_reply_usage(Resp0a, U01, Resp)
        )
    ).

%% ---- the log (2.25.1) ----------------------------------------------------
%%
%% CODING_ENDPOINT_CLAIMS_LOG names a file that each pass appends to, as
%% Prolog terms that read_term/2 reads back:
%%
%%     claims_pass(Session-N, Pass, Run, Held, Failed).
%%     claim_check(Session-N, Pass, I, Claim, Verdict, Block).
%%
%% one claims_pass/5 and then one claim_check/6 a check, so that the
%% checks a run made and what each said are kept after the run: the first
%% run on a real repository (README) ran five checks, all held, and kept
%% none of them. Unset, nothing is written; a write that fails changes no
%% reply.
ep_claims_log(Key, Results, NRun, NHeld, NFailed) :-
    ep_env('CODING_ENDPOINT_CLAIMS_LOG', '', File),
    (   File == ''
    ->  true
    ;   ep_claims_passes(Key, Pass),
        findall(claim_check(Key, Pass, I, C, V, Block),
                nth1(I, Results, r(Block, verdict(C, V))),
                Checks),
        findall(Line,
                ( member(T, [claims_pass(Key, Pass, NRun, NHeld, NFailed)|Checks]),
                  format(atom(Line), '~q.~n', [T]) ),
                Lines),
        atomic_list_concat(Lines, Text),
        atom_codes(Text, Codes),
        append_file_from_codes(File, Codes)
    ).

ep_claims_join(Found, '', Found) :- !.
ep_claims_join(Found, Text, Joined) :-
    atomic_list_concat([Found, '\n\n', Text], Joined).

%% The agent's last reply and the question, after the conversation.
ep_claims_ask_body(Body, Resp0, Body1) :-
    catch(json_parse(Resp0, json(Pairs)), _, fail),
    memberchk(choices-[json(Choice)|_], Pairs),
    memberchk(message-Message, Choice),
    ep_json_get(Body, messages, Messages),
    ep_claims_prompt(Prompt),
    append(Messages, [Message, json([role-user, content-Prompt])], Messages1),
    ep_json_set(Body, messages, Messages1, Body1).

ep_claims_prompt(Prompt) :-
    atomic_list_concat(
        [ '# The reasoner checks your claims',
          '',
          'Your turn is about to end. Before it ends, the repository''s reasoner runs the claims that your work depends on. Do not call a tool now: answer with text only.',
          '',
          'Write each claim about how code BEHAVES that your change, its tests or your notes depend on: code you read (a reference implementation, a library, a source you fetched, the repository) and code you wrote. Choose the claims where a mistake would hurt most. Give each claim as one Prolog check in a fenced block marked `check`:',
          '',
          '```check',
          'claim(''One sentence: what the code does.'').',
          '% The code the claim is about, as Prolog clauses: copied exactly',
          '% where the source is Prolog, else a small faithful model of it.',
          'check :- <a goal that succeeds only if the claim is true>.',
          '```',
          '',
          'The rules:',
          '- One block is one whole Prolog file (SWI-Prolog syntax), run alone in a fresh process. It may define its own predicates and declare `:- dynamic(Name/Arity).`; no other directive.',
          '- No file, process, network, environment, load, flag or halt: the reasoner refuses a block that names one.',
          '- `check` must end in a few seconds.',
          '- At most 5 blocks. If no claim can be checked in Prolog, answer `no checks`.'
        ], '\n', Prompt).

%% ---- the blocks -----------------------------------------------------------

%% ep_claim_blocks(+Text, -Blocks): the text of each ```check block, in
%% order, at most CODING_ENDPOINT_CLAIMS_MAX.
ep_claim_blocks(Text, Blocks) :-
    atom(Text),
    split_string(Text, '\n', '', Lines),
    ep_claim_lines(Lines, Blocks0),
    ep_int('CODING_ENDPOINT_CLAIMS_MAX', 5, Max),
    ep_claims_first(Blocks0, Max, Blocks).

ep_claim_lines([], []).
ep_claim_lines([Line|Lines], Blocks) :-
    (   ep_claim_fence_open(Line)
    ->  ep_claim_body(Lines, Body, Rest),
        atomic_list_concat(Body, '\n', Block),
        Blocks = [Block|Blocks1],
        ep_claim_lines(Rest, Blocks1)
    ;   ep_claim_lines(Lines, Blocks)
    ).

ep_claim_fence_open(Line) :-
    split_string(Line, '', ' \t\r', [T]),
    atom_string(A, T),
    sub_atom(A, 0, _, After, '```check'),
    (   After =:= 0
    ->  true
    ;   sub_atom(A, 8, 1, _, C),
        memberchk(C, [' ', '\t'])
    ).

ep_claim_body([], [], []).
ep_claim_body([Line|Lines], Body, Rest) :-
    split_string(Line, '', ' \t\r', [T]),
    atom_string(A, T),
    (   A == '```'
    ->  Body = [],
        Rest = Lines
    ;   Body = [Line|Body1],
        ep_claim_body(Lines, Body1, Rest)
    ).

ep_claims_first(Xs, N, Ys) :-
    (   length(Xs, L), L > N
    ->  length(Ys, N),
        append(Ys, _, Xs)
    ;   Ys = Xs
    ).

%% ---- running them -------------------------------------------------------

ep_claims_run_all(Blocks, Results) :-
    os_pid(Pid),
    get_time(T),
    Stamp is truncate(T * 1000) mod 1000000000,
    format(atom(Dir), '/tmp/ep_claims_~w_~w', [Pid, Stamp]),
    (   catch(make_directory(Dir), _, fail)
    ->  true
    ;   true
    ),
    findall(r(Block, Verdict),
            ( nth1(I, Blocks, Block),
              ep_claim_run(Dir, I, Block, Verdict) ),
            Results),
    format(atom(Clean), 'rm -rf ~w', [Dir]),
    catch(proc_run(Clean, 60000, _, _), _, true).

%% ep_claim_run(+Dir, +I, +Block, -Verdict): verdict(Claim, V) from
%% claim_run.pl, or verdict('', error(Why)) where it said nothing.
ep_claim_run(Dir, I, Block, Verdict) :-
    format(atom(File), '~w/check~w.pl', [Dir, I]),
    atom_codes(Block, Codes),
    write_file_from_codes(File, Codes),
    ep_claim_runner(Runner),
    current_prolog_flag(executable, Exe),
    ep_int('CODING_ENDPOINT_CLAIMS_SECONDS', 20, Seconds),
    format(atom(Cmd), 'cd ~w && exec timeout ~w ~w -s ~w -- check~w.pl 2>/dev/null',
           [Dir, Seconds, Exe, Runner, I]),
    Ms is (Seconds + 10) * 1000,
    (   catch(proc_run(Cmd, Ms, Out, Exit), _, fail)
    ->  true
    ;   Out = '', Exit = -1
    ),
    (   ep_claim_verdict(Out, Verdict0)
    ->  Verdict = Verdict0
    ;   Exit =:= 124
    ->  Verdict = verdict('', limit)
    ;   format(atom(Why), 'the check ended with exit status ~w and said nothing', [Exit]),
        Verdict = verdict('', error(Why))
    ).

ep_claim_runner(Runner) :-
    absolute_file_name('coding/endpoint/claim_run.pl', Runner).

ep_claim_verdict(Out, Verdict) :-
    (   atom(Out) -> A = Out
    ;   string(Out) -> atom_string(A, Out)
    ;   is_list(Out) -> atom_codes(A, Out)
    ),
    split_string(A, '\n', ' \t\r', Lines),
    member(L, Lines),
    sub_string(L, 0, _, _, 'verdict('),
    catch(term_string(T, L), _, fail),
    T = verdict(_, _),
    !,
    Verdict = T.

ep_claim_failed(r(_, verdict(_, V))) :-
    (   V == fails
    ->  true
    ;   nonvar(V),
        V = error(_)
    ).

%% ---- what the backend and the agent are told ----------------------------

ep_claims_nudge(Results, Nudge) :-
    include(ep_claim_failed, Results, Failed),
    exclude(ep_claim_failed, Results, Others),
    findall(Section, ( member(R, Failed), ep_claim_section(R, Section) ), Sections),
    atomic_list_concat(Sections, '\n\n', Body),
    findall(Line,
            ( member(r(_, verdict(C, holds)), Others),
              ep_claim_name(C, Name),
              format(atom(Line), '- ~w', [Name]) ),
            Held),
    (   Held == []
    ->  HeldText = ''
    ;   atomic_list_concat(Held, '\n', HeldLines),
        format(atom(HeldText), '~n~nThese checks hold:~n~n~w', [HeldLines])
    ),
    format(atom(Nudge),
           '# The reasoner ran your checks~n~nThese checks do not hold:~n~n~w~n~nSo the code does not do what the claim says, or the check does not say what you meant. Find out which: read the source again, and run the code itself where you can. Then correct your change, its tests and its notes where they rest on a wrong claim, run the tests again, and give your final answer.~w',
           [Body, HeldText]).

ep_claim_section(r(Block, verdict(C, V)), Section) :-
    ep_claim_name(C, Name),
    ep_claim_outcome(V, Outcome),
    format(atom(Section), '## ~w~n~nThe check ~w:~n~n```prolog~n~w~n```',
           [Name, Outcome, Block]).

ep_claim_name('', 'a claim with no claim/1 fact') :- !.
ep_claim_name(C, C).

ep_claim_outcome(fails, failed) :- !.
ep_claim_outcome(error(T), Outcome) :- !,
    format(atom(Outcome), 'raised ~w', [T]).
ep_claim_outcome(V, Outcome) :-
    format(atom(Outcome), 'gave ~q', [V]).

%% The head of the reply the agent gets.
ep_claims_found(Failed, NRun, Found) :-
    length(Failed, NF),
    findall(Line,
            ( member(r(_, verdict(C, V)), Failed),
              ep_claim_name(C, Name),
              ep_claim_outcome(V, Outcome),
              format(atom(Line), '- ~w (the check ~w)', [Name, Outcome]) ),
            Lines),
    atomic_list_concat(Lines, '\n', Body),
    (   NF =:= 1 -> Verb = 'does' ; Verb = 'do' ),
    format(atom(Found),
           '[The reasoner ran ~w checks of the claims this work depends on; ~w ~w not hold:~n~w]',
           [NRun, NF, Verb, Body]).

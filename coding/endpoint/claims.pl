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
%% THE COMPARISON (2.27.0, REPOSITORY-PLAN.md's stage 1). A check is the
%% agent's own reading of the reference written as Prolog, so where the
%% reading is wrong the check holds (NOTDONE.md, 2.25.1). Where the
%% reference is swipl and CODING_ENDPOINT_COMPARE names the repository's
%% build of Cocolog, the question also asks for compare blocks:
%%
%%     ```compare
%%     claim('What swipl does that the repository must do the same.').
%%     :- op(200, xf, ff).
%%     X = (a ff), write_canonical(X).
%%     ```
%%
%% one goal a line, no expected answer. The oracle (coding/repo/oracle.pl)
%% runs the goals in that build and in swipl 9.0.4, and each goal the two
%% answer differently is a finding (`differs(Ds)'): swipl's answer is run,
%% not believed. A line that begins with `:-' runs first.
%%
%% The question goes after the conversation the backend has already seen,
%% with the same tools, so a backend that keeps a prefix cache reads all
%% but the question from it. A turn of the user's is checked at most
%% CODING_ENDPOINT_CLAIMS_LIMIT times (2), so a check that keeps failing
%% does not hold the agent for ever.
%%
%% Settings:
%%   CODING_ENDPOINT_CLAIMS          on; off checks nothing, and so it is
%%                                    with no CODING_ENDPOINT_TOKEN (3.1.0)
%%   CODING_ENDPOINT_CLAIMS_ASK      on; ask for claims where the reply
%%                                    wrote none; off asks nothing, repo
%%                                    asks only where CODING_ENDPOINT_REPO
%%                                    is set (3.0.0)
%%   CODING_ENDPOINT_CLAIMS_LIMIT    2; the passes a user turn
%%   CODING_ENDPOINT_CLAIMS_MAX      5; the checks a pass runs
%%   CODING_ENDPOINT_CLAIMS_SECONDS  20; the time a check has
%%   CODING_ENDPOINT_CLAIMS_LOG      unset; a file each pass appends its
%%                                   checks to (2.25.1, ep_claims_log/5)
%%   CODING_ENDPOINT_COMPARE         unset; the repository's Cocolog
%%                                   binary, which turns the comparison on
%%                                   where swipl 9.0.4 is there (2.27.0)
%%   CODING_ENDPOINT_COMPARE_LIBRARY its library path: the binary's
%%                                   directory's library/
%%   CODING_ENDPOINT_COMPARE_SWIPL   swipl
%%   CODING_ENDPOINT_COMPARE_GOALS   20; the goals of a compare block

:- use_module(library(json)).
:- use_module(library(process)).
:- use_module(library(os)).
:- use_module('coding/repo/oracle.pl').
:- use_module('coding/shell.pl').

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

%% A BLOCK IS A PROGRAM, and a client can have the model say one: claim_run.pl's
%% guard is against a mistake, and a name that is made at run time passes it. So
%% where no token is set, and each client of the port and each web page that a
%% user opens is answered, no claim is asked for and no block is run
ep_claims_on :-
    ep_token(Token), Token \== '',
    ep_env('CODING_ENDPOINT_CLAIMS', on, Value),
    downcase_atom(Value, Lower),
    \+ memberchk(Lower, [off, '0', no, false]).

%% Whether a final reply that wrote no check blocks asks the backend for
%% claims: on (default), off, or repo (only where CODING_ENDPOINT_REPO is
%% set). Inline ```check blocks in the reply are always run.
ep_claims_ask_on :-
    ep_env('CODING_ENDPOINT_CLAIMS_ASK', on, Value),
    downcase_atom(Value, Lower),
    (   memberchk(Lower, [off, '0', no, false])
    ->  fail
    ;   memberchk(Lower, [repo, repository])
    ->  ep_closing_repo(_)
    ;   true
    ).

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
        ->  true
        ;   Resp1 = Resp0
        ),
        ep_claims_none_drop(Resp1, Resp)
    ;   Resp = Resp0
    ).

%% (2.97.0) `no checks' as the reply's last line is the answer to the
%% claims' question (ep_claims_prompt_checks/1), for the reasoner and not
%% for the user: Before is the text with the line taken off
ep_claims_none_said(Text, Before) :-
    atom(Text),
    atomic_list_concat(Lines, '\n', Text),
    reverse(Lines, Back0),
    ep_claims_blank_off(Back0, [Last|Back1]),
    downcase_atom(Last, Low),
    split_string(Low, "", " \t\r`*_.", [S]),
    atom_string(A, S),
    memberchk(A, ['no checks', 'no check']),
    ep_claims_blank_off(Back1, Back2),
    reverse(Back2, Kept),
    atomic_list_concat(Kept, '\n', Before).

ep_claims_blank_off([L|Ls], Out) :-
    split_string(L, "", " \t\r", [S]), string_length(S, 0), !,
    ep_claims_blank_off(Ls, Out).
ep_claims_blank_off(Ls, Ls).

%% the reply without that line, where it says more than it
ep_claims_none_drop(Resp0, Resp) :-
    (   catch(ep_reply_text(Resp0, T0), _, fail),
        ep_claims_none_said(T0, T), T \== '',
        catch(ep_reply_with_text(Resp0, T, Resp1), _, fail)
    ->  Resp = Resp1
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
    ep_compare_setting(Compare),
    (   ep_reply_text(Resp0, Text0),
        ep_claim_blocks(Text0, Blocks0),
        Blocks0 \== []
    ->  %% (2.93.0) the checks came in the reply that ends the turn, as
        %% the economy note asks (economy.pl): no call to ask for them
        Body1 = Body, Resp1 = none, Text1 = Text0
    ;   ep_reply_text(Resp0, Text0n),
        ep_claims_none_said(Text0n, _)
    ->  %% (2.97.0) the reply answers `no checks', as the note offers: the
        %% question is answered, and is not asked
        Body1 = Body, Resp1 = none, Text1 = ''
    ;   ep_claims_ask_on
    ->  %% a question with no answer fails the pass: the agent has its own
        %% reply, and no pass is logged
        ep_claims_ask_body(Body, Resp0, Compare, Body1),
        ep_forward(Body1, Alias, Status1, Resp1),
        Status1 =:= 200,
        ep_reply_text(Resp1, Text1)
    ;   %% CODING_ENDPOINT_CLAIMS_ASK=off (or `repo' with no repository)
        %% keeps the claim question from making a full-context call when
        %% the reply wrote no check blocks (3.0.0)
        Body1 = Body, Resp1 = none, Text1 = ''
    ),
    ep_claim_blocks(Text1, Blocks),
    ep_claims_run_all(Blocks, Compare, Results),
    include(ep_claim_failed, Results, Failed),
    length(Results, NRun),
    length(Failed, NFailed),
    NHeld is NRun - NFailed,
    ep_claims_count(0, NRun, NHeld, NFailed),
    ignore(catch(ep_claims_log(Key, Results, NRun, NHeld, NFailed), _, true)),
    ep_usage(Resp0, U0),
    (   Resp1 == none
    ->  U01 = U0
    ;   ep_usage(Resp1, U1),
        ep_usage_add(U0, U1, U01)
    ),
    (   Failed == []
    ->  ep_reply_usage(Resp0, U01, Resp)
    ;   forall(member(F, Failed), ep_claim_misquoted(F))
    ->  %% (2.93.0) a check that quotes its reference wrongly says nothing
        %% of the claim: the agent is told, the backend not asked again
        ep_claims_found(Failed, NRun, Found),
        ep_reply_text(Resp0, Text0m),
        ep_claims_join(Found, Text0m, TextM),
        ep_reply_with_text(Resp0, TextM, Resp0m),
        ep_reply_usage(Resp0m, U01, Resp)
    ;   ep_claims_nudge(Results, Nudge0),
        ep_json_get(Body1, messages, Messages1),
        ep_claims_found(Failed, NRun, Found0),
        %% (2.93.0) the closing rules in the same question (closing.pl)
        ep_closing_join(Key, Nudge0, Found0, Nudge, Found),
        append(Messages1, [json([role-assistant, content-Text1]),
                           json([role-user, content-Nudge])], Messages2),
        ep_json_set(Body1, messages, Messages2, Body2),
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
        ( catch(append_file_from_codes(File, Codes), _, fail) -> true ; true )
    ).

ep_claims_join(Found, '', Found) :- !.
ep_claims_join(Found, Text, Joined) :-
    atomic_list_concat([Found, '\n\n', Text], Joined).

%% The agent's last reply and the question, after the conversation.
ep_claims_ask_body(Body, Resp0, Compare, Body1) :-
    catch(json_parse(Resp0, json(Pairs)), _, fail),
    memberchk(choices-[json(Choice)|_], Pairs),
    memberchk(message-Message, Choice),
    ep_json_get(Body, messages, Messages),
    ep_claims_prompt(Compare, Prompt),
    append(Messages, [Message, json([role-user, content-Prompt])], Messages1),
    ep_json_set(Body, messages, Messages1, Body1).

ep_claims_prompt(Prompt) :-
    ep_claims_prompt(none, Prompt).

%% Compare is the oracle's options where the comparison is on (2.27.0),
%% and then the question asks for compare blocks too
ep_claims_prompt(Compare, Prompt) :-
    ep_claims_prompt_checks(Checks),
    (   Compare == none
    ->  Lines = Checks
    ;   ep_int('CODING_ENDPOINT_COMPARE_GOALS', 20, MaxGoals),
        ep_claims_prompt_compare(MaxGoals, More),
        append(Checks, More, Lines)
    ),
    atomic_list_concat(Lines, '\n', Prompt).

ep_claims_prompt_compare(MaxGoals, Lines) :-
    format(atom(Max), '- At most ~w goals a block. No file, process, network, environment or load.', [MaxGoals]),
    Lines =
        [ '',
          '# Claims about what SWI-Prolog does',
          '',
          'Where a claim is about what SWI-Prolog does and this repository must do the same, give it as a compare block instead, with no expected answer. The reasoner runs its goals in the repository''s build of Cocolog as it is now (build it first) and in swipl 9.0.4, the reference, and shows you each goal that the two answer differently. Swipl''s own answer is the reference, not your reading of its source.',
          '',
          '```compare',
          'claim(''One sentence: what swipl does that this repository must do the same.'').',
          ':- op(200, xf, ff).',
          'X = (a ff), write_canonical(X).',
          'catch(atom_length(f(x), _), error(E, _), true).',
          '```',
          '',
          'The rules of a compare block:',
          '- One goal a line, in SWI-Prolog syntax. A line that begins with `:-` runs first, before the goals, in order (an op/3 declaration). The goals run in order in one process, so a goal sees what the goals before it did.',
          '- Each system reads the lines as text when it runs them, so a goal that one of them cannot read is an answer too.',
          '- A goal''s answer is its first solutions as instantiated and what it wrote, or the error it raised (its formal part). Bind no variable to what differs by design, such as a thread''s or a stream''s handle: put such a goal inside findall/3.',
          Max,
          '- The 5 blocks at most are of both kinds together.'
        ].

ep_claims_prompt_checks(Lines) :-
    Lines =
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
          '- Where the code a claim is about is neither Prolog nor SWI-Prolog''s (a C library, a standard, a source you fetched), quote the lines of it that the expected answer comes from, as a fact `quote(''path/in/the/repository'', FirstLine, LastLine, "the lines, exactly").` before `check`. The reasoner reads the file and refuses a check whose quotation is not what the file holds there.',
          '- At most 5 blocks. If no claim can be checked in Prolog, answer `no checks`.'
        ].

%% ---- the blocks -----------------------------------------------------------

%% ep_claim_blocks(+Text, -Blocks): each ```check block's text, and each
%% ```compare block's as compare(Text) (2.27.0), in order, at most
%% CODING_ENDPOINT_CLAIMS_MAX.
ep_claim_blocks(Text, Blocks) :-
    atom(Text),
    split_string(Text, '\n', '', Lines),
    ep_claim_lines(Lines, Blocks0),
    ep_int('CODING_ENDPOINT_CLAIMS_MAX', 5, Max),
    ep_claims_first(Blocks0, Max, Blocks).

ep_claim_lines([], []).
ep_claim_lines([Line|Lines], Blocks) :-
    (   ep_claim_fence(Line, Kind)
    ->  ep_claim_body(Lines, Body, Rest),
        atomic_list_concat(Body, '\n', Block0),
        (   Kind == check
        ->  Block = Block0
        ;   Block = compare(Block0)
        ),
        Blocks = [Block|Blocks1],
        ep_claim_lines(Rest, Blocks1)
    ;   ep_claim_lines(Lines, Blocks)
    ).

%% ep_claim_fence(+Line, -Kind): Line opens a block of Kind, check or
%% compare: the fence and the kind's name, then nothing or a space
ep_claim_fence(Line, Kind) :-
    split_string(Line, '', ' \t\r', [T]),
    atom_string(A, T),
    member(Kind-Fence, [check-'```check', compare-'```compare']),
    sub_atom(A, 0, L, After, Fence),
    (   After =:= 0
    ->  true
    ;   sub_atom(A, L, 1, _, C),
        memberchk(C, [' ', '\t'])
    ),
    !.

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
    (   memberchk(compare(_), Blocks)
    ->  ep_compare_setting(Compare)
    ;   Compare = none
    ),
    ep_claims_run_all(Blocks, Compare, Results).

%% Compare: the oracle's options, or none (ep_compare_setting/1)
ep_claims_run_all(Blocks, Compare, Results) :-
    os_pid(Pid),
    get_time(T),
    Stamp is truncate(T * 1000) mod 1000000000,
    format(atom(Dir0), '/tmp/ep_claims_~w_~w', [Pid, Stamp]),
    ep_code_unique_dir(Dir0, 0, Dir),
    findall(r(Block, Verdict),
            ( nth1(I, Blocks, Block),
              (   Block = compare(Text)
              ->  ep_compare_run(Compare, Text, Verdict)
              ;   ep_claim_run(Dir, I, Block, Verdict)
              ) ),
            Results),
    format(atom(Clean), 'rm -rf ~w', [Dir]),
    catch(proc_run(Clean, 60000, _, _), _, true).

%% ep_claim_run(+Dir, +I, +Block, -Verdict): verdict(Claim, V) from
%% claim_run.pl, or verdict('', error(Why)) where it said nothing.
ep_claim_run(Dir, I, Block, Verdict) :-
    format(atom(File), '~w/check~w.pl', [Dir, I]),
    atom_codes(Block, Codes),
    write_file_from_codes(File, Codes),
    ep_claim_command(Dir, I, Seconds, Cmd),
    Ms is (Seconds + 10) * 1000,
    (   catch(proc_run(Cmd, Ms, Out, Exit), _, fail)
    ->  true
    ;   Out = '', Exit = -1
    ),
    (   ep_claim_verdict(Out, Verdict1),
        ep_claim_quoted(File, Verdict1, Verdict0)
    ->  Verdict = Verdict0
    ;   Exit =:= 124
    ->  Verdict = verdict('', limit)
    ;   format(atom(Why), 'the check ended with exit status ~w and said nothing', [Exit]),
        Verdict = verdict('', error(Why))
    ).

%% by closed.sh: an endpoint that is stopped meanwhile leaves the check, and
%% it must not hold the port. The check is a model's text: it has neither
%% the endpoint's keys nor its tokens in its environment
ep_claim_command(Dir, I, Seconds, Cmd) :-
    ep_claim_runner(Runner),
    current_prolog_flag(executable, Exe),
    ep_int('CODING_ENDPOINT_CLAIMS_SECONDS', 20, Seconds),
    absolute_file_name('coding/endpoint/closed.sh', Closed),
    codegen_env_prefix('', Env),
    maplist(codegen_shell_quote, [Dir, Closed, Exe, Runner], [QDir, QClosed, QExe, QRunner]),
    format(atom(Cmd), 'cd ~w && exec sh ~w ~wtimeout ~w ~w -s ~w -- check~w.pl 2>/dev/null',
           [QDir, QClosed, Env, Seconds, QExe, QRunner, I]).

%% (2.55.0) A CLAIM ABOUT CODE THAT IS NEITHER PROLOG NOR SWIPL QUOTES ITS
%% REFERENCE. A check is the agent's own reading of its reference, so
%% where the reference is a C library, a standard or a source fetched and
%% the reading is wrong, the check holds (NOTDONE.md, 2.27.0). A block may
%% hold facts quote(File, First, Last, Text): the lines First to Last of
%% File, a path in the repository (CODING_ENDPOINT_QUOTE_ROOT, else
%% CODING_ENDPOINT_REPO, else the directory of CODING_ENDPOINT_COMPARE's
%% binary), as the agent read them.
%% The endpoint reads the file and compares, each line's spaces at its ends
%% and runs of spaces inside it taken as one: a quotation that is not
%% there makes the verdict misquoted([q(File, First, Last, Lines)]), Lines
%% what the file holds there (none where the file is not in the
%% repository), whatever the check gave; a quotation where no root is set
%% is not compared.
ep_claim_quoted(File, verdict(C, V0), verdict(C, V)) :-
    (   ep_quote_root(Root),
        catch(ep_claim_terms(File, Ts), _, fail),
        findall(q(F, A, B, Have),
                ( member(T, Ts), nonvar(T), T = quote(F, A, B, Text),
                  ep_quote_check(Root, F, A, B, Text, Have), Have \== ok ),
                Qs),
        Qs \== []
    ->  V = misquoted(Qs)
    ;   V = V0
    ).

ep_quote_root(Root) :-
    (   getenv('CODING_ENDPOINT_QUOTE_ROOT', R0), R0 \== ''
    ->  Root = R0
    ;   %% (2.97.2) the repository the agent works in, before the directory
        %% of the Cocolog the comparison runs: in cicilang's checkout the
        %% two are apart, and every right quotation was refused
        getenv('CODING_ENDPOINT_REPO', P0), P0 \== ''
    ->  Root = P0
    ;   getenv('CODING_ENDPOINT_COMPARE', B0), B0 \== ''
    ->  file_directory_name(B0, Root)
    ).

ep_claim_terms(File, Ts) :-
    setup_call_cleanup(open(File, read, S), ep_claim_read(S, Ts), close(S)).

ep_claim_read(S, Ts) :-
    read_term(S, T, []),
    (   T == end_of_file -> Ts = [] ; Ts = [T|Ts1], ep_claim_read(S, Ts1) ).

%% ok where the file is in the repository and its lines First to Last are
%% the text's; else the lines the file holds there, or none where it is no
%% file of the repository or has no such lines
ep_quote_check(Root, F, A, B, Text, Result) :-
    (   atomic(F), integer(A), integer(B), A >= 1, B >= A,
        atom_string(FA, F), \+ sub_atom(FA, 0, _, _, '/'), \+ sub_atom(FA, _, _, _, '..'),
        atomic_list_concat([Root, '/', FA], Path), exists_file(Path),
        read_file_to_codes(Path, Cs), atom_codes(All, Cs),
        atomic_list_concat(Ls, '\n', All), length(Ls, NL), B =< NL
    ->  findall(L, ( between(A, B, I), nth1(I, Ls, L) ), Have),
        (   catch(text_to_string(Text, TS), _, fail) -> atom_string(TA, TS), atomic_list_concat(Want, '\n', TA) ; Want = [] ),
        maplist(ep_quote_norm, Have, HN), maplist(ep_quote_norm, Want, WN),
        (   HN == WN -> Result = ok ; Result = Have )
    ;   Result = none
    ).

ep_quote_norm(L, N) :-
    split_string(L, " \t\r", " \t\r", Ws0), exclude(==(""), Ws0, Ws),
    atomic_list_concat(Ws, ' ', N).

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

%% A check that fails or raises, and a comparison that found a goal the
%% two systems answer differently (2.27.0), is a finding.
ep_claim_misquoted(r(_, verdict(_, V))) :-
    nonvar(V), V = misquoted(_).

ep_claim_failed(r(_, verdict(_, V))) :-
    (   V == fails
    ->  true
    ;   nonvar(V),
        (   V = error(_)
        ;   V = differs(_)
        ;   V = misquoted(_)
        )
    ),
    !.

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
    (   member(r(_, verdict(_, differs(_))), Failed)
    ->  CompareText = '\n\nWhere a comparison shows a goal that the repository''s Cocolog and swipl 9.0.4 answer differently, swipl''s answer is the reference: change the repository until it answers the same, or say in your notes why it must not. An answer is `answers(Solutions, Output)`, the goal''s first solutions as instantiated and what it wrote, or `error(Formal)`, the error it raised; `unread(Error)` is a goal that the system could not read. Each is written as write_canonical/1 writes it.'
    ;   CompareText = ''
    ),
    format(atom(Nudge),
           '# The reasoner ran your checks~n~nThese checks do not hold:~n~n~w~n~nSo the code does not do what the claim says, or the check does not say what you meant. Find out which: read the source again, and run the code itself where you can. Then correct your change, its tests and its notes where they rest on a wrong claim, run the tests again, and give your final answer.~w~w',
           [Body, CompareText, HeldText]).

ep_claim_section(r(_, verdict(C, differs(Ds))), Section) :- !,
    ep_claim_name(C, Name),
    findall(Item,
            ( member(d(G, CA, SA), Ds),
              ep_compare_short(CA, CS),
              ep_compare_short(SA, SS),
              format(atom(Item), '- `~w`~n  - Cocolog: `~w`~n  - swipl: `~w`', [G, CS, SS]) ),
            Items),
    atomic_list_concat(Items, '\n', List),
    format(atom(Section),
           '## ~w~n~nThe repository''s Cocolog and swipl 9.0.4 answer these goals differently:~n~n~w',
           [Name, List]).
%% (2.55.0) a quotation the file does not hold: the lines it does hold
ep_claim_section(r(_, verdict(C, misquoted(Qs))), Section) :- !,
    ep_claim_name(C, Name),
    findall(Item,
            ( member(q(F, A, B, Have), Qs),
              (   Have == none
              ->  format(atom(Item), '- `~w` lines ~w to ~w: no such lines in a file of the repository', [F, A, B])
              ;   atomic_list_concat(Have, '\n', HT),
                  format(atom(Item), '- `~w` lines ~w to ~w hold:~n~n```~n~w~n```', [F, A, B, HT])
              ) ),
            Items),
    atomic_list_concat(Items, '\n', List),
    format(atom(Section),
           '## ~w~n~nThe check quotes lines its reference does not hold there, so its expected answer does not come from the reference. Read the lines again and write the check from them:~n~n~w',
           [Name, List]).
ep_claim_section(r(Block, verdict(C, V)), Section) :-
    ep_claim_name(C, Name),
    ep_claim_outcome(V, Outcome),
    format(atom(Section), '## ~w~n~nThe check ~w:~n~n```prolog~n~w~n```',
           [Name, Outcome, Block]).

ep_claim_name('', 'a claim with no claim/1 fact') :- !.
ep_claim_name(C, C).

ep_claim_outcome(fails, failed) :- !.
ep_claim_outcome(differs(Ds), Outcome) :- !,
    length(Ds, N),
    (   N =:= 1 -> W = goal ; W = goals ),
    format(atom(Outcome), 'found ~w ~w that swipl 9.0.4 answers differently', [N, W]).
ep_claim_outcome(misquoted(Qs), Outcome) :- !,
    length(Qs, N),
    (   N =:= 1 -> W = quotation ; W = quotations ),
    format(atom(Outcome), 'quotes its reference wrongly (~w ~w)', [N, W]).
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

%% ---- the comparison (2.27.0) ---------------------------------------------
%%
%% A compare block's goals run in the repository's build of Cocolog and in
%% swipl 9.0.4 through the oracle (coding/repo/oracle.pl, stage 0 of
%% REPOSITORY-PLAN.md). Its verdict is
%%
%%     holds               every goal is answered the same
%%     differs(Ds)         d(Goal, Cocolog, Swipl) for each goal that is not
%%     refused(Why)        no goal, or a name a goal may not use
%%     unrun(Why)          no build or no swipl 9.0.4, or the oracle failed
%%
%% and only differs(_) is a finding: the reasoner's own trouble is not the
%% agent's.

%% ep_compare_setting(-Compare): the oracle's options where the comparison
%% is on -- CODING_ENDPOINT_COMPARE names a file, and swipl is 9.0.4 --
%% else none
ep_compare_setting(Compare) :-
    (   ep_env('CODING_ENDPOINT_COMPARE', '', Exe),
        Exe \== '',
        exists_file(Exe),
        file_directory_name(Exe, Dir),
        atomic_list_concat([Dir, '/library'], Lib0),
        ep_env('CODING_ENDPOINT_COMPARE_LIBRARY', Lib0, Lib),
        ep_env('CODING_ENDPOINT_COMPARE_SWIPL', swipl, Swipl),
        catch(oracle_swipl_version(Swipl, '9.0.4'), _, fail)
    ->  ep_int('CODING_ENDPOINT_CLAIMS_SECONDS', 20, Seconds),
        Compare = [cocolog(Exe), library(Lib), reference(swipl, Swipl),
                   seconds(Seconds)]
    ;   Compare = none
    ).

%% ep_compare_run(+Compare, +Text, -Verdict)
ep_compare_run(Compare, Text, verdict(Claim, V)) :-
    ep_compare_parse(Text, Claim, Prelude0, Goals0),
    ep_int('CODING_ENDPOINT_COMPARE_GOALS', 20, Max),
    ep_claims_first(Prelude0, Max, Prelude),
    ep_claims_first(Goals0, Max, Goals),
    append(Prelude, Goals, All),
    (   Goals == []
    ->  V = refused('no goal')
    ;   ep_compare_denied_in(All, Name)
    ->  format(atom(Why), 'the name ~q', [Name]),
        V = refused(Why)
    ;   Compare == none
    ->  V = unrun('no build of the repository or no swipl 9.0.4 to compare with')
    ;   catch(oracle_batch(Prelude, Goals, Compare, oracle(PVs, GVs)), E, true),
        (   nonvar(E)
        ->  format(atom(Why0), '~q', [E]),
            ep_compare_short(Why0, Why),
            V = unrun(Why)
        ;   append(PVs, GVs, Vs),
            findall(d(G, C, S), member(v(G, differ(C, S)), Vs), Ds),
            (   Ds == []
            ->  V = holds
            ;   V = differs(Ds)
            )
        )
    ).

%% ep_compare_parse(+Text, -Claim, -Prelude, -Goals): a compare block's
%% lines. An empty line and a `%' line are passed by; `claim(...).' is the
%% claim; a line that begins with `:-' is a prelude goal; any other is a
%% goal. A goal is its line's TEXT, its last full stop taken off: the two
%% systems read it, not the endpoint.
ep_compare_parse(Text, Claim, Prelude, Goals) :-
    split_string(Text, '\n', ' \t\r', Lines0),
    findall(A, ( member(L, Lines0), atom_string(A, L), A \== '',
                 \+ sub_atom(A, 0, 1, _, '%') ),
            Lines),
    (   member(CL, Lines),
        sub_atom(CL, 0, _, _, 'claim('),
        ep_compare_text(CL, CT),
        catch(term_to_atom(claim(C0), CT), _, fail),
        atomic(C0)
    ->  format(atom(Claim), '~w', [C0])
    ;   Claim = ''
    ),
    findall(P, ( member(L, Lines),
                 sub_atom(L, 0, 2, After, ':-'),
                 sub_atom(L, 2, After, 0, P0),
                 ep_compare_text(P0, P),
                 P \== '' ),
            Prelude),
    findall(G, ( member(L, Lines),
                 \+ sub_atom(L, 0, _, _, 'claim('),
                 \+ sub_atom(L, 0, 2, _, ':-'),
                 ep_compare_text(L, G),
                 G \== '' ),
            Goals).

%% the text with its spaces and one full stop at its end taken off
ep_compare_text(A, T) :-
    split_string(A, '', ' \t\r', [S0]),
    atom_string(A0, S0),
    (   sub_atom(A0, B, 1, 0, '.')
    ->  sub_atom(A0, 0, B, _, A1),
        split_string(A1, '', ' \t\r', [S1]),
        atom_string(T, S1)
    ;   T = A0
    ).

%% An answer as the agent is shown it: 300 characters at most.
ep_compare_short(A, S) :-
    atom_length(A, L),
    (   L > 300
    ->  sub_atom(A, 0, 300, _, S0),
        atom_concat(S0, '...', S)
    ;   S = A
    ).

%% ---- what a compared goal may not name -------------------------------------
%%
%% The goals run in a process of each system, in a directory of their own,
%% under a time limit. A goal may not reach outside it: no file, process,
%% network, environment or load. The names are found in the TEXT, as a
%% goal one system cannot read has no term to walk: each lower-case word
%% and each quoted atom (ep_compare_names/2). This is a guard against a
%% mistake, as claim_run.pl's is, not against a hostile writer. Unlike a
%% check, a goal may name op/3, a flag, a thread or a halt: the oracle
%% runs each system's own.

ep_compare_denied_in(Texts, Name) :-
    member(T, Texts),
    atom_codes(T, Cs),
    ep_compare_names(Cs, Names),
    member(Name, Names),
    ep_compare_denied(Name),
    !.

ep_compare_denied(N) :- ep_compare_deny(N), !.
ep_compare_denied(N) :-
    member(P, [proc_, process_, tcp_, udp_, socket_, http_, curl_, tls_,
               ws_, zigurat_, kb_, tmp_]),
    sub_atom(N, 0, _, _, P),
    !.

ep_compare_deny(shell).
ep_compare_deny(open).
ep_compare_deny(see).
ep_compare_deny(tell).
ep_compare_deny(append_file_from_codes).
ep_compare_deny(write_file_from_codes).
ep_compare_deny(read_file_to_codes).
ep_compare_deny(read_file_to_string).
ep_compare_deny(read_file_to_terms).
ep_compare_deny(delete_file).
ep_compare_deny(delete_directory).
ep_compare_deny(rename_file).
ep_compare_deny(copy_file).
ep_compare_deny(make_directory).
ep_compare_deny(make_directory_path).
ep_compare_deny(directory_files).
ep_compare_deny(exists_file).
ep_compare_deny(exists_directory).
ep_compare_deny(access_file).
ep_compare_deny(size_file).
ep_compare_deny(time_file).
ep_compare_deny(set_time_file).
ep_compare_deny(chmod).
ep_compare_deny(working_directory).
ep_compare_deny(chdir).
ep_compare_deny(consult).
ep_compare_deny(load_files).
ep_compare_deny(ensure_loaded).
ep_compare_deny(use_module).
ep_compare_deny(include).
ep_compare_deny(getenv).
ep_compare_deny(setenv).
ep_compare_deny(unsetenv).
ep_compare_deny(qsave_program).

%% ep_compare_names(+Codes, -Names): each word that begins with a
%% lower-case letter, and each quoted atom, in order. A variable, a number
%% and a string are passed by, and so is a character code (0'c).
ep_compare_names([], []).
ep_compare_names([C|Cs], Names) :-
    (   C >= 0'a, C =< 0'z
    ->  ep_compare_word(Cs, W, Rest),
        atom_codes(N, [C|W]),
        Names = [N|Names1],
        ep_compare_names(Rest, Names1)
    ;   C == 0'0, Cs = [39, _|Rest]                 % 0'c, a code
    ->  ep_compare_names(Rest, Names)
    ;   ep_compare_alnum(C)                         % a variable, a number
    ->  ep_compare_word(Cs, _, Rest),
        ep_compare_names(Rest, Names)
    ;   C == 39                                     % a quoted atom
    ->  ep_compare_quoted(Cs, 39, Q, Rest),
        atom_codes(N, Q),
        Names = [N|Names1],
        ep_compare_names(Rest, Names1)
    ;   C == 34                                     % a string
    ->  ep_compare_quoted(Cs, 34, _, Rest),
        ep_compare_names(Rest, Names)
    ;   ep_compare_names(Cs, Names)
    ).

ep_compare_alnum(C) :-
    (   C >= 0'a, C =< 0'z
    ;   C >= 0'A, C =< 0'Z
    ;   C >= 0'0, C =< 0'9
    ;   C == 95
    ),
    !.

ep_compare_word([], [], []).
ep_compare_word([C|Cs], W, Rest) :-
    (   ep_compare_alnum(C)
    ->  W = [C|W1],
        ep_compare_word(Cs, W1, Rest)
    ;   W = [],
        Rest = [C|Cs]
    ).

%% the codes up to the closing Q: QQ is one Q, and a backslash takes the
%% code after it
ep_compare_quoted([], _, [], []).
ep_compare_quoted([C|Cs], Q, Out, Rest) :-
    (   C == Q, Cs = [Q|Cs1]
    ->  Out = [Q|Out1],
        ep_compare_quoted(Cs1, Q, Out1, Rest)
    ;   C == Q
    ->  Out = [],
        Rest = Cs
    ;   C == 92, Cs = [D|Cs1]
    ->  Out = [D|Out1],
        ep_compare_quoted(Cs1, Q, Out1, Rest)
    ;   Out = [C|Out1],
        ep_compare_quoted(Cs, Q, Out1, Rest)
    ).

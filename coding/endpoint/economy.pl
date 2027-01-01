%% coding/endpoint/economy.pl -- FEWER CALLS AND FEWER TOKENS A CALL (2.93.0).
%%
%% NOTDONE.md's count of the five "do a group of the not done list" runs
%% (2.92.0): 410 backend calls, of which 82 were mechanical runs, 148
%% look-ups and 23 the endpoint's own calls that no model needed; and
%% every call read some 180 000 tokens before the conversation began,
%% Cocolog's CLAUDE.md (422 KB), which OpenCode puts in each request's
%% system prompt. This file holds what the endpoint does about it:
%%
%%   1. The instruction files (ep_instructions/2). OpenCode sends each
%%      instruction file whole, `Instructions from: PATH' and its text,
%%      in every request. CODING_ENDPOINT_INSTRUCTIONS:
%%        off    (the default since 2.94.0) its digest in every request;
%%        first  whole in a session's first request (no assistant message
%%               yet), its digest in every request after it;
%%        keep   as it came (the default through 2.93.2).
%%      The A/B run (STATUS.md, 2.93.2): 54 requests and $7.03 with the
%%      file in every request, 40 and $1.83 with `first', 29 and $1.42
%%      with `off', each item done right.
%%      The digest (ep_instructions_digest/3) is what the reasoning reads
%%      of the file anyway: its first section past a table of contents (the
%%      owner's standing rules in Cocolog's and in cicilang's), the
%%      closing rules it states with their lines (by the anchors of discover.pl, as the closing check's), the generated
%%      files, and how to read the rest on a subject (look.sh --rules).
%%      It is made from the text that the request holds, never from a file
%%      that the request names, and kept as long as the first section is the
%%      same, so each request's prefix is the same and the prompt cache
%%      keeps it.
%%   2. The title (ep_title_by_rule/2). A title request is answered from
%%      the first message's first line, with no backend call;
%%      CODING_ENDPOINT_TITLE=model asks the backend as before.
%%   3. The economy note (ep_economy_text/1), put after the project frame:
%%      look-ups in one reply, the tools that answer many at once
%%      (tools/look.sh) and run every check of a change at once
%%      (tools/checks.sh), edits and notes in one reply, and the claim
%%      checks in the last reply (claims.pl runs them with no second
%%      call). CODING_ENDPOINT_ECONOMY=off sends none.

%% ---- 1. the instruction files --------------------------------------------------

ep_instructions_mode(Mode) :-
    ep_env('CODING_ENDPOINT_INSTRUCTIONS', off, V0),
    downcase_atom(V0, V),
    (   memberchk(V, [first, keep]) -> Mode = V ; Mode = off ).

%% ep_instructions(+Messages0, -Messages): the system message's
%% instruction files as the mode says
ep_instructions(Messages0, Messages) :-
    ep_instructions_mode(Mode),
    (   Mode == keep
    ->  Messages = Messages0
    ;   Mode == first,
        \+ ( member(json(P), Messages0), memberchk(role-assistant, P) )
    ->  Messages = Messages0
    ;   ep_instructions_digested(Messages0, Messages)
    ).

%% a request the files go to whole under `first': no assistant message
%% yet, and a system message that holds one
ep_instructions_whole(Messages) :-
    ep_instructions_mode(first),
    \+ ( member(json(P), Messages), memberchk(role-assistant, P) ),
    member(json(P1), Messages), memberchk(role-system, P1),
    memberchk(content-C, P1), atom(C),
    sub_atom(C, _, _, _, 'Instructions from: '), !.

ep_instructions_digested([], []).
ep_instructions_digested([json(P0)|Ms], [json(P)|Ms]) :-
    memberchk(role-system, P0),
    memberchk(content-C0, P0),
    atom(C0),
    sub_atom(C0, _, _, _, 'Instructions from: '),
    !,
    ep_instructions_text(C0, C),
    ep_json_set(json(P0), content, C, json(P)).
ep_instructions_digested([M|Ms0], [M|Ms]) :-
    ep_instructions_digested(Ms0, Ms).

%% each `Instructions from: PATH' block up to what OpenCode puts after
%% the files (the date, the environment), its digest in its place
ep_instructions_text(C0, C) :-
    (   sub_atom(C0, B, _, _, 'Instructions from: ')
    ->  sub_atom(C0, 0, B, _, Before),
        sub_atom(C0, B, _, 0, Rest),
        ep_instructions_block(Rest, Block, After),
        ep_instructions_path(Block, Path),
        ep_instructions_digest(Path, Block, Digest),
        ep_instructions_text(After, After1),
        atomic_list_concat([Before, Digest, After1], C)
    ;   C = C0
    ).

ep_instructions_block(Rest, Block, After) :-
    sub_atom(Rest, 19, _, 0, Tail),
    findall(E, ( member(M, ['\nInstructions from: ', '\nToday''s date:',
                            '\nHere is some useful information about the environment', '\n<env>']),
                 sub_atom(Tail, E0, _, _, M), E is E0 + 19 ), Es),
    (   Es == []
    ->  Block = Rest, After = ''
    ;   min_list(Es, End),
        sub_atom(Rest, 0, End, _, Block),
        sub_atom(Rest, End, _, 0, After)
    ).

ep_instructions_path(Block, Path) :-
    sub_atom(Block, 19, _, 0, R),
    (   sub_atom(R, E, _, _, '\n') -> sub_atom(R, 0, E, _, P0) ; P0 = R ),
    split_string(P0, "", " \t\r", [S]),
    atom_string(Path, S).

:- dynamic(ep_digest_kept/3).

%% the digest of an instruction file, made once for a first section: one
%% that the owner changes is read again. THE TEXT IS THE REQUEST'S: the
%% client sends the file whole, and the file that a request names is not
%% opened, as with no token any client could read any file of this machine so
ep_instructions_digest(Path, Block, Digest) :-
    atomic_list_concat([_|Ls0], '\n', Block),
    reverse(Ls0, Rs0), ep_digest_end(Rs0, Rs), reverse(Rs, Lines),
    ep_first_section(Lines, First),
    atomic_list_concat(First, '\n', FirstText),
    ep_value_digest(FirstText, Key),
    (   ep_digest_kept(Path, Key, D)
    ->  Digest = D
    ;   ep_instructions_digest_make(Path, Lines, First, Digest),
        %% a store takes no row past its page
        ignore(catch(assertz(ep_digest_kept(Path, Key, Digest)), _, true))
    ).

%% the blank lines between this text and what follows it are not the file's
ep_digest_end([''|Ls0], Ls) :- !, ep_digest_end(Ls0, Ls).
ep_digest_end(Ls, Ls).

ep_instructions_digest_make(Path, Lines, First, Digest) :-
    length(Lines, NLines),
    length(First, NFirst),
    atomic_list_concat(First, '\n', FirstText),
    file_base_name(Path, Base),
    ep_digest_rules(Base, Lines, RulesText),
    ep_tools_dir(Tools),
    format(atom(Digest),
'Instructions from: ~w (a digest: ~w of its ~w lines are sent)

~w

## The rules the reasoner checks (the closing rules this file states)

~w
## The rest of the file

The reasoner holds the whole file. To read what it says on a subject, run `sh ~w/look.sh --rules WORD...` (each paragraph that holds every word, with its line), or `grep -n` it.
', [Path, NFirst, NLines, FirstText, RulesText, Tools]).

%% the title, the text before the first `## ' heading, and the sections up
%% to the first that is no table of contents (2.96.1: cicilang's CLAUDE.md
%% begins with `## Contents', and the digest sent that and none of the
%% owner's rules, the section after it)
ep_first_section(Lines, First) :-
    ep_upto_heading(Lines, 0, First).

ep_upto_heading([], _, []).
ep_upto_heading([L|Ls], Seen, Out) :-
    (   sub_atom(L, 0, 3, _, '## ')
    ->  (   Seen >= 1
        ->  Out = []
        ;   ep_contents_heading(L)
        ->  Out = [L|Out1], ep_upto_heading(Ls, 0, Out1)
        ;   Out = [L|Out1], ep_upto_heading(Ls, 1, Out1)
        )
    ;   Out = [L|Out1], ep_upto_heading(Ls, Seen, Out1)
    ).

ep_contents_heading(L) :-
    downcase_atom(L, D),
    split_string(D, " ", " \t\r#", Ws0),
    exclude(ep_empty_text, Ws0, Ws1),
    atomic_list_concat(Ws1, ' ', N),
    memberchk(N, [contents, 'table of contents', toc, index]).

%% the closing rules the file states and the files tools generate, one
%% line each, by discover.pl's anchors in the lines that the client sent
ep_digest_rules(Base, Lines, Text) :-
    findall(L, ( repo_rule(_, W, What, Base, Anchor), repo_evidence([Base-Lines], Base, Anchor, evidence(F, N)), F \== none,
                 format(atom(L), '- `~w`: ~w (~w:~w)~n', [W, What, F, N]) ), Ls1),
    findall(L, ( repo_generator(T, O, Base, Anchor), repo_evidence([Base-Lines], Base, Anchor, evidence(F, N)), F \== none,
                 format(atom(L), '- `~w` is generated by `~w`: run it again, never edit it (~w:~w)~n', [O, T, F, N]) ), Ls2),
    append(Ls1, Ls2, Ls),
    (   Ls == []
    ->  format(atom(Text), '(none read from ~w)~n', [Base])
    ;   atomic_list_concat(Ls, Text)
    ).

%% where the tools are: the endpoint runs from the reasoning's root
ep_tools_dir(Dir) :-
    absolute_file_name('coding/endpoint/tools', Dir).

%% ---- 2. the title ------------------------------------------------------------------

ep_title_model :-
    ep_env('CODING_ENDPOINT_TITLE', rule, V), V == model.

%% ep_title_by_rule(+Messages, -Title): the first line of the message the
%% title request quotes (`<message>...</message>'), else of its last user
%% message, at most six words and 50 characters, no closing stop
ep_title_by_rule(Messages, Title) :-
    findall(T, ( member(json(P), Messages), memberchk(role-user, P),
                 memberchk(content-C, P), ep_content_text(C, T) ), Ts),
    (   last(Ts, Text) -> true ; Text = '' ),
    (   sub_atom(Text, B, _, _, '<message>'),
        B1 is B + 9, sub_atom(Text, B1, _, 0, R),
        ( sub_atom(R, E, _, _, '</message>') -> sub_atom(R, 0, E, _, Inner) ; Inner = R )
    ->  true
    ;   Inner = Text
    ),
    split_string(Inner, "\n", " \t\r", Lines0),
    exclude(ep_empty_text, Lines0, Lines),
    (   Lines = [First|_] -> true ; First = "Session" ),
    split_string(First, " \t", " \t", Ws0),
    exclude(ep_empty_text, Ws0, Ws),
    ep_title_words(Ws, 0, 6, Kept),
    atomic_list_concat(Kept, ' ', T0),
    ep_title_end(T0, Title).

ep_empty_text(S) :- string_length(S, 0).

ep_title_words(Ws, _, Max, Kept) :-
    length(Ws, N),
    (   N =< Max -> Kept = Ws ; length(Kept, Max), append(Kept, _, Ws) ).

ep_title_end(T0, Title) :-
    atom_length(T0, L),
    (   L > 50 -> sub_atom(T0, 0, 50, _, T1) ; T1 = T0 ),
    atom_codes(T1, Cs0),
    reverse(Cs0, R0),
    ep_title_drop(R0, R1),
    reverse(R1, Cs),
    (   Cs == [] -> Title = 'Session' ; atom_codes(Title, Cs) ).

ep_title_drop([C|Cs], Out) :- memberchk(C, [0'., 0':, 0',, 0';, 0' ]), !, ep_title_drop(Cs, Out).
ep_title_drop(Cs, Cs).

%% a chat completion that holds the title, as a backend's would. (2.107.0)
%% Its time too: without it no stream is made of it, and OpenCode asks for one
ep_title_reply(Messages, Resp) :-
    ep_title_by_rule(Messages, Title),
    get_time(Now), Created is truncate(Now),
    json_codes(json([id-'title', object-'chat.completion', created-Created, model-reasoning,
                     choices-[json([index-0, message-json([role-assistant, content-Title]),
                                    finish_reason-stop])],
                     usage-json([prompt_tokens-0, completion_tokens-0, total_tokens-0])]), Resp).

%% ---- 3. the economy note ----------------------------------------------------------

ep_economy_on :-
    ep_env('CODING_ENDPOINT_ECONOMY', on, V),
    \+ memberchk(V, [off, '0', no, false]).

ep_economy_text(Text) :-
    ep_tools_dir(D),
    (   ep_claims_on
    ->  ep_claims_prompt_checks(Checks0),
        exclude(ep_claims_turn_line, Checks0, Checks),
        atomic_list_concat(Checks, '\n', ChecksText),
        atom_concat('- In the reply that ends your work, give the claims your work depends on as check blocks, as below, so that the reasoner runs them without asking you again.\n\n', ChecksText, ClaimTail)
    ;   ClaimTail = ''
    ),
    ep_economy_checks(D, CheckLine, RulesLine),
    format(atom(Text),
'# Economy

Each reply you give makes the backend read this whole conversation again. So give as few replies as the work allows:

- Put every look-up you need now into ONE reply: several tool calls side by side, or one shell command that does them all. Do not read again what you have read.
- To see functions, macros or predicates and the lines that use them, run `sh ~w/look.sh NAME...` with all the names at once. For an item of a notes file, run `sh ~w/look.sh --text ''THE ITEM''`: it shows the commits its versions name, their code diff, and the definitions and uses of its names. For what the repository''s rules say on a subject, run `sh ~w/look.sh --rules WORD...`.
- Make all the edits of a step in one reply.
~w
- Prove a change on the forms beside the one you change too (before it, after it, twice, in the other order), each against the reference, with the code as it was and as it is. A form that was right and is wrong now is a fault of the change, not a thing it leaves: change the design, or take the piece out. Never write it down as left and go on.
- To wait for a command you put in the background, wait on its process id (`tail --pid=PID -f /dev/null`) or on a line it writes as it ends. Never wait on `pgrep -f NAME`: the shell that waits has NAME in its own command line, finds itself, and waits until its time limit.
- Write all the notes (STATUS, NOTDONE, CLAUDE.md, ...) in one reply.
~w- After a step whose tool result you asked for, the reasoner may add what it looked up ahead for you: the commits of the versions you named and the definitions and uses of the names. Read them there before you look again.
~w', [D, D, D, CheckLine, RulesLine, ClaimTail]).

%% (2.96.1) checks.sh runs Cocolog's build, lint, card and cases, so it is
%% named only where the repository is a Cocolog checkout (or none is set).
%% Any other repository is checked by its own gates, when its rules say
ep_economy_checks(D, Check, Rules) :-
    (   ep_env('CODING_ENDPOINT_REPO', '', Repo), Repo \== '', \+ ep_cocolog_checkout(Repo)
    ->  Check = '- To check a change, use the repository\'s own checks, at the moments its rules name: after a group of edits, not after each. Run the checks that do not depend on each other at the same time, in one command, each with its output in a file, and print only the verdicts and the lines that failed.',
        Rules = ''
    ;   format(atom(Check), '- To check a change, run `sh ~w/checks.sh [CASE...]` once after a group of edits, not the build, the lint and each case one by one: it builds what the change needs, and the test binaries that import a changed file of lib/, lints the changed Prolog files, runs the card check and the linter''s index check, the cases you name and the cases of the changed test files, and says which of the repository''s rules (the version, the notes) are still open, and the version on master. It can take some minutes.', [D]),
        Rules = '- In the reply that ends your work, name each rule checks.sh says is still open, by its file: meet it, or say in one line why it does not apply. Then the reasoner does not ask you again.\n'
    ).

ep_cocolog_checkout(Repo) :-
    atom_concat(Repo, '/cocolog.cicili', F1), exists_file(F1),
    atom_concat(Repo, '/test/run.pl', F2), exists_file(F2).

%% the claims prompt's lines that speak of a turn about to end
ep_claims_turn_line(L) :-
    sub_atom(L, 0, _, _, 'Your turn is about to end').

%% the guide with the economy note after it
ep_economy_guide(G0, G) :-
    (   ep_economy_on
    ->  ep_economy_text(E),
        (   G0 == '' -> G = E ; atomic_list_concat([G0, '\n\n', E], G) )
    ;   G = G0
    ).


%% ---- 4. the look-ahead (2.94.0) ---------------------------------------------------
%%
%% The A/B run's look-ups did not fall (24, 26 and 17 steps): the agent
%% ran look.sh twice a run and grep or sed for the rest, each a reply that
%% read the whole conversation again. So the endpoint looks ahead: when a
%% request ends in a tool's result, the names and versions the step that
%% asked for it named -- in its text and in its tool calls' arguments --
%% are looked up (tools/look.sh --ahead: the commit of each version, the
%% definition and uses of each name the repository defines, bounded), and
%% what was found is put after that tool's result, headed so. What a
%% session was shown is not shown again, nor a name whose definition the
%% conversation already holds; each note is kept by the tool call's id and
%% put back in every later request of the session, so the prompt cache
%% keeps it. CODING_ENDPOINT_LOOKAHEAD: on where CODING_ENDPOINT_REPO is
%% set; `off' adds none. With no CODING_ENDPOINT_TOKEN there is none: each
%% client of the port could have the repository's text at a word (3.1.0).

:- dynamic(ep_ahead_note/3).
:- dynamic(ep_ahead_seen/2).

ep_lookahead_on :-
    ep_token(Token), Token \== '',
    ep_env('CODING_ENDPOINT_LOOKAHEAD', on, V),
    \+ memberchk(V, [off, '0', no, false]).

%% ep_lookahead(+Request, +Messages0, -Messages)
ep_lookahead(Request, Ms0, Ms) :-
    (   ep_lookahead_on,
        ep_closing_repo(Repo),
        ep_session_id(Request, Session),
        Session \== '-'
    ->  ignore(catch(ep_ahead_new(Session, Repo, Ms0), _, true)),
        maplist(ep_ahead_attach(Session), Ms0, Ms)
    ;   Ms = Ms0
    ).

%% the note of the request's last tool result, made once
ep_ahead_new(Session, Repo, Ms) :-
    last(Ms, json(P)),
    memberchk(role-tool, P),
    memberchk(tool_call_id-Id, P),
    \+ ep_ahead_note(Session, Id, _),
    (   ep_ahead_step(Ms, Id, Step),
        ep_ahead_words(Step, Ws0),
        exclude(ep_ahead_was_seen(Session), Ws0, Ws1),
        exclude(ep_ahead_visible(Ms), Ws1, Ws2),
        ep_ahead_first(Ws2, 16, Ws),
        Ws \== [],
        ep_ahead_run(Repo, Ws, Out),
        Out \== ''
    ->  forall(member(W, Ws), assertz(ep_ahead_seen(Session, W))),
        atom_concat('\n\n[The reasoner looked ahead (look.sh --ahead): the commits and the definitions this step named, with their uses. They are not shown again.]\n', Out, Note),
        assertz(ep_ahead_note(Session, Id, Note))
    ;   assertz(ep_ahead_note(Session, Id, ''))
    ).

%% the assistant message whose tool calls hold Id: its text and its calls'
%% arguments
ep_ahead_step(Ms, Id, Step) :-
    member(json(P), Ms),
    memberchk(role-assistant, P),
    memberchk(tool_calls-Calls, P), is_list(Calls),
    member(json(C), Calls), memberchk(id-Id, C), !,
    findall(A, ( member(json(C1), Calls), memberchk(function-json(F), C1),
                 memberchk(arguments-A, F), atom(A) ), As),
    (   memberchk(content-Content, P), ep_content_text(Content, T) -> true ; T = '' ),
    atomic_list_concat([T|As], '\n', Step).

ep_ahead_was_seen(Session, W) :- ep_ahead_seen(Session, W).

%% a name whose definition a message already holds: `(func W ' or
%% `(DEFMACRO W ' in its text
ep_ahead_visible(Ms, W) :-
    \+ ep_ahead_is_version(W),
    format(atom(F), '(func ~w ', [W]),
    format(atom(D), '(DEFMACRO ~w ', [W]),
    member(json(P), Ms),
    memberchk(content-C, P),
    ep_content_text(C, T),
    ( sub_atom(T, _, _, _, F) ; sub_atom(T, _, _, _, D) ), !.

ep_ahead_first(L, N, F) :-
    length(L, Len),
    (   Len =< N -> F = L ; length(F, N), append(F, _, L) ).

%% the versions (X.Y.Z) and the names (a word of letters, digits, _ $ -
%% with a _ or a - in it, four characters at least) a text holds, in order
ep_ahead_words(Text, Words) :-
    atom_codes(Text, Cs),
    findall(V, ( append(_, R, Cs), ep_ahead_version(R, V) ), Vs),
    ep_ahead_tokens(Cs, [], Ts),
    findall(N, ( member(T, Ts), ep_ahead_name(T, N) ), Ns),
    append(Vs, Ns, Ws0),
    list_to_set(Ws0, Words).

ep_ahead_version(Cs, V) :-
    ep_ahead_digits(Cs, D1, [0'.|R1]), D1 \== [],
    ep_ahead_digits(R1, D2, [0'.|R2]), D2 \== [],
    ep_ahead_digits(R2, D3, _), D3 \== [],
    append([D1, [0'.], D2, [0'.], D3], VC),
    atom_codes(V, VC).

ep_ahead_digits([C|Cs], [C|Ds], R) :- code_type(C, digit), !, ep_ahead_digits(Cs, Ds, R).
ep_ahead_digits(R, [], R).

ep_ahead_is_version(W) :-
    atom_codes(W, Cs), ep_ahead_version(Cs, V), V == W.

ep_ahead_tokens([], [], []) :- !.
ep_ahead_tokens([], Acc, [T]) :- !, reverse(Acc, R), atom_codes(T, R).
ep_ahead_tokens([C|Cs], Acc, Ts) :-
    (   ep_ahead_code(C)
    ->  ep_ahead_tokens(Cs, [C|Acc], Ts)
    ;   Acc == []
    ->  ep_ahead_tokens(Cs, [], Ts)
    ;   reverse(Acc, R), atom_codes(T, R), Ts = [T|Ts1],
        ep_ahead_tokens(Cs, [], Ts1)
    ).

ep_ahead_code(C) :- code_type(C, alnum), !.
ep_ahead_code(0'_).
ep_ahead_code(0'$).
ep_ahead_code(0'-).

ep_ahead_name(T0, N) :-
    atom_codes(T0, Cs0),
    ep_ahead_trim(Cs0, Cs1), reverse(Cs1, R1), ep_ahead_trim(R1, R2), reverse(R2, Cs),
    length(Cs, L), L >= 4,
    ( memberchk(0'_, Cs) ; memberchk(0'-, Cs) ),
    Cs = [C0|_], \+ code_type(C0, digit),
    atom_codes(N, Cs).

ep_ahead_trim([C|Cs], Out) :- memberchk(C, [0'-, 0'_]), !, ep_ahead_trim(Cs, Out).
ep_ahead_trim(Cs, Cs).

%% look.sh --ahead over the repository; '' where it shows nothing. A name
%% may begin with $: to the shell each one is a word as it stands
ep_ahead_run(Repo, Ws, Out) :-
    ep_tools_dir(D),
    maplist(codegen_shell_quote, [Repo, D|Ws], [QRepo, QD|QWs]),
    atomic_list_concat(QWs, ' ', WT),
    format(atom(Cmd), 'LOOK_REPO=~w sh ~w/look.sh --ahead ~w 2>/dev/null', [QRepo, QD, WT]),
    proc_run(Cmd, 60000, Codes, _),
    atom_codes(Out0, Codes),
    (   sub_atom(Out0, _, _, _, '## ') -> Out = Out0 ; Out = '' ).

%% a tool's result with its note after it
ep_ahead_attach(Session, json(P0), json(P)) :-
    (   memberchk(role-tool, P0),
        memberchk(tool_call_id-Id, P0),
        ep_ahead_note(Session, Id, Note),
        Note \== '',
        memberchk(content-C0, P0)
    ->  (   atom(C0)
        ->  atom_concat(C0, Note, C1)
        ;   is_list(C0)
        ->  append(C0, [json([type-text, text-Note])], C1)
        ;   C1 = C0
        ),
        ep_json_set(json(P0), content, C1, json(P))
    ;   P = P0
    ).

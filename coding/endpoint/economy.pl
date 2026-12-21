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
%%        keep   (the default) as it came;
%%        first  whole in a session's first request (no assistant message
%%               yet), its digest in every request after it;
%%        off    its digest in every request.
%%      The digest (ep_instructions_digest/2) is what the reasoning reads
%%      of the file anyway: its first section (the owner's standing rules
%%      in Cocolog's), the closing rules it states with their lines
%%      (discover.pl's repo_rules/3, the closing check's), the generated
%%      files, and how to read the rest on a subject (look.sh --rules).
%%      It is made once a file and kept, so each request's prefix is the
%%      same and the prompt cache keeps it.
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
    ep_env('CODING_ENDPOINT_INSTRUCTIONS', keep, V0),
    downcase_atom(V0, V),
    (   memberchk(V, [first, off]) -> Mode = V ; Mode = keep ).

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
        ep_instructions_digest(Path, Digest),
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

:- dynamic(ep_digest_kept/2).

%% the digest of an instruction file, made once
ep_instructions_digest(Path, Digest) :-
    (   ep_digest_kept(Path, D)
    ->  Digest = D
    ;   catch(ep_instructions_digest_make(Path, D), _, fail)
    ->  assertz(ep_digest_kept(Path, D)),
        Digest = D
    ;   format(atom(Digest), 'Instructions from: ~w (not sent: the reasoner could not read it)~n', [Path])
    ).

ep_instructions_digest_make(Path, Digest) :-
    read_file_to_codes(Path, Codes),
    atom_codes(Text, Codes),
    atomic_list_concat(Lines, '\n', Text),
    length(Lines, NLines),
    ep_first_section(Lines, First),
    length(First, NFirst),
    atomic_list_concat(First, '\n', FirstText),
    file_directory_name(Path, Repo),
    file_base_name(Path, Base),
    ep_digest_rules(Repo, Base, RulesText),
    ep_tools_dir(Tools),
    format(atom(Digest),
'Instructions from: ~w (a digest: ~w of its ~w lines are sent)

~w

## The rules the reasoner checks (the closing rules this file states)

~w
## The rest of the file

The reasoner holds the whole file. To read what it says on a subject, run `sh ~w/look.sh --rules WORD...` (each paragraph that holds every word, with its line), or `grep -n` it.
', [Path, NFirst, NLines, FirstText, RulesText, Tools]).

%% the title, the text before the first `## ' heading, and that section
ep_first_section(Lines, First) :-
    ep_upto_heading(Lines, 0, First).

ep_upto_heading([], _, []).
ep_upto_heading([L|Ls], Seen, Out) :-
    (   sub_atom(L, 0, 3, _, '## ')
    ->  (   Seen >= 1
        ->  Out = []
        ;   Out = [L|Out1], ep_upto_heading(Ls, 1, Out1)
        )
    ;   Out = [L|Out1], ep_upto_heading(Ls, Seen, Out1)
    ).

%% the closing rules the file states and the files tools generate, one
%% line each, by discover.pl's repo_rules/3 at HEAD
ep_digest_rules(Repo, Base, Text) :-
    (   catch(repo_rules(Repo, 'HEAD', Rules), _, fail)
    ->  true
    ;   Rules = []
    ),
    findall(L, ( member(rule(_, obligation(W, What), evidence(F, N)), Rules), F \== none,
                 format(atom(L), '- `~w`: ~w (~w:~w)~n', [W, What, F, N]) ), Ls1),
    findall(L, ( member(generator(T, O, evidence(F, N)), Rules), F \== none,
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

%% a chat completion that holds the title, as a backend's would
ep_title_reply(Messages, Resp) :-
    ep_title_by_rule(Messages, Title),
    json_codes(json([id-'title', object-'chat.completion', model-reasoning,
                     choices-[json([index-0, message-json([role-assistant, content-Title]),
                                    finish_reason-stop])],
                     usage-json([prompt_tokens-0, completion_tokens-0, total_tokens-0])]), Resp).

%% ---- 3. the economy note ----------------------------------------------------------

ep_economy_on :-
    ep_env('CODING_ENDPOINT_ECONOMY', on, V),
    \+ memberchk(V, [off, '0', no, false]).

ep_economy_text(Text) :-
    ep_tools_dir(D),
    ep_claims_prompt_checks(Checks0),
    exclude(ep_claims_turn_line, Checks0, Checks),
    atomic_list_concat(Checks, '\n', ChecksText),
    format(atom(Text),
'# Economy

Each reply you give makes the backend read this whole conversation again. So give as few replies as the work allows:

- Put every look-up you need now into ONE reply: several tool calls side by side, or one shell command that does them all. Do not read again what you have read.
- To see functions, macros or predicates and the lines that use them, run `sh ~w/look.sh NAME...` with all the names at once. For an item of a notes file, run `sh ~w/look.sh --text ''THE ITEM''`: it shows the commits its versions name, their code diff, and the definitions and uses of its names. For what the repository''s rules say on a subject, run `sh ~w/look.sh --rules WORD...`.
- Make all the edits of a step in one reply.
- To check a change, run `sh ~w/checks.sh [CASE...]` once after a group of edits, not the build, the lint and each case one by one: it builds what the change needs, lints the changed Prolog files, runs the card check, the cases you name and the cases of the changed test files, and says which of the repository''s rules (the version, the notes) are still open, and the version on master. It can take some minutes.
- Write all the notes (STATUS, NOTDONE, CLAUDE.md, ...) in one reply.
- In the reply that ends your work, give the claims your work depends on as check blocks, as below, so that the reasoner runs them without asking you again.

~w', [D, D, D, D, ChecksText]).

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

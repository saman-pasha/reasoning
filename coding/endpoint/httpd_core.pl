%% coding/endpoint/httpd_core.pl -- the cocolog endpoint, without main.
%%
%% The pages, JSON, backend call, SSE synthesis, CORS, token guard and
%% trace. httpd.pl supplies main/0 and calls httpd_serve/2; test.pl imports
%% these predicates without starting a server.

:- use_module(library(httpd)).
:- use_module(library(http)).
:- use_module(library(json)).
:- use_module(library(curl)).
:- use_module('coding/endpoint/reasoning_core.pl').
:- use_module('coding/endpoint/ir_repair.pl').
:- use_module('coding/languages.pl').
:- use_module('coding/endpoint/derive_note.pl').
:- use_module('coding/workflow/repo_task.pl').
:- use_module('coding/workflow/review.pl').
:- use_module('coding/workflow/semantic_review.pl').
:- use_module('coding/workflow/master_contract.pl').
:- use_module('coding/workflow/patch_apply.pl').
:- use_module('coding/workflow/patch_batch.pl').
:- use_module('coding/workflow/bench_suite.pl').
:- use_module('coding/workflow/campaign.pl').
:- use_module('coding/workflow/history.pl').
:- use_module('coding/workflow/regression.pl').
:- use_module('coding/workflow/notdone.pl').
:- use_module('coding/workflow/manifest.pl').
:- use_module('coding/endpoint/claims.pl').
:- use_module('coding/endpoint/closing.pl').
:- use_module('coding/endpoint/economy.pl').
:- use_module('coding/endpoint/work.pl').
:- use_module('coding/endpoint/keepalive.pl').
:- use_module('coding/endpoint/times.pl').
:- use_module('coding/endpoint/status.pl').
:- use_module('coding/endpoint/review_turn.pl').
:- use_module('coding/endpoint/again.pl').
:- discontiguous(httpd_page/3).

%% ---- configuration -----------------------------------------------------

ep_env(Name, Default, Value) :-
    (   getenv(Name, V), V \== ''
    ->  Value = V
    ;   Value = Default
    ).

%% A setting that is no whole number is said once, and is not used.
ep_int(Name, Default, N) :-
    ep_env(Name, '', V),
    (   V \== '', atom_number(V, N0), integer(N0)
    ->  N = N0
    ;   N = Default,
        (   ( V == '' ; nb_current(Name, V) ) -> true
        ;   nb_setval(Name, V),
            format(user_error, "warning: ~w=~w is no whole number: ~w is used~n", [Name, V, Default])
        )
    ).

%% a time in seconds may have a fraction
ep_seconds(Name, Default, S) :-
    (   ep_env(Name, '', V), V \== '', atom_number(V, S0), float(S0), S0 > 0
    ->  S = S0
    ;   ep_int(Name, Default, S)
    ).

ep_backend_url(Url) :-
    ep_backend_mode(Mode),
    (   Mode == anthropic
    ->  ep_env('CODING_ENDPOINT_BACKEND',
               'https://api.deepseek.com/anthropic/v1/messages', Url)
    ;   ep_env('CODING_ENDPOINT_BACKEND',
               'https://api.deepseek.com/v1/chat/completions', Url)
    ).

ep_backend_timeout(Timeout) :-
    ep_int('CODING_ENDPOINT_TIMEOUT', 600, Timeout).

ep_backend_model(c, Model) :-
    ep_env('CODING_ENDPOINT_C_MODEL', '', M0),
    (   M0 \== '' -> Model = M0
    ;   ep_env('CODING_ENDPOINT_MODEL', 'deepseek-chat', Model)
    ).
ep_backend_model(cocolog, Model) :-
    ep_env('CODING_ENDPOINT_COCOLOG_MODEL', '', M0),
    (   M0 \== '' -> Model = M0
    ;   ep_env('CODING_ENDPOINT_MODEL', 'deepseek-chat', Model)
    ).
ep_backend_model(python, Model) :-
    ep_env('CODING_ENDPOINT_PYTHON_MODEL', '', M0),
    (   M0 \== '' -> Model = M0
    ;   ep_env('CODING_ENDPOINT_MODEL', 'deepseek-chat', Model)
    ).
ep_backend_model(auto, Model) :-
    ep_env('CODING_ENDPOINT_AUTO_MODEL', '', M0),
    (   M0 \== '' -> Model = M0
    ;   ep_env('CODING_ENDPOINT_MODEL', 'deepseek-chat', Model)
    ).

%% Despite its name, CODING_ENDPOINT_KEY_ENV holds the backend key itself;
%% it is not the name of another variable. The generators read the same one.
ep_key(Key) :-
    ep_env('CODING_ENDPOINT_KEY_ENV', '', Key),
    (   Key \== ''
    ->  true
    ;   throw(error(ep_no_key('CODING_ENDPOINT_KEY_ENV'), ep_key/1))
    ).

ep_token(Token) :-
    ep_env('CODING_ENDPOINT_TOKEN', '', Token).

ep_allowed_origins(Origins) :-
    ep_env('CODING_ENDPOINT_ALLOW_ORIGIN',
           'http://localhost:3000,http://127.0.0.1:3000,http://localhost:4096,http://127.0.0.1:4096',
           Text),
    atom_string(Text, String),
    split_string(String, ",", " \t", Parts),
    include(ep_nonempty_string, Parts, Kept),
    maplist(atom_string, Origins, Kept).

ep_nonempty_string(S) :- S \== ''.

%% ---- paths and guides --------------------------------------------------

ep_read_text(Path, Text) :-
    catch(read_file_to_codes(Path, Codes), _, fail),
    atom_codes(Text, Codes).

%% NO MODEL IS SENT A GUIDE BY DEFAULT (since 2.20.0). Cocolog's guide
%% (SKILL.md and its addendum, 75 KB) is not sent since 2.19.0 (the owner:
%% "Don't send guide for cocolog"), and C's and Python's
%% (prompts/c.md, prompts/python.md) not since 2.20.0: in 480 cells of
%% the bench (coding/bench/v2/results/guide-c-python-20261213.md) neither
%% made the first or the final program right more often, Python's made
%% the first one right less often (86/120 against 97/120, CMH p = 0.009),
%% and C's cost 21 % more tokens. CODING_ENDPOINT_C_GUIDE,
%% CODING_ENDPOINT_PYTHON_GUIDE and CODING_ENDPOINT_COCOLOG_GUIDE `on'
%% send each as before.
ep_guide(c, Guide) :-
    (   ep_guide_on('CODING_ENDPOINT_C_GUIDE')
    ->  ep_read_text('coding/endpoint/prompts/c.md', Guide)
    ;   Guide = ''
    ).
ep_guide(cocolog, Guide) :-
    (   ep_guide_on('CODING_ENDPOINT_COCOLOG_GUIDE')
    ->  ep_env('COCOLOG_SKILL', 'coding/cocolog/SKILL.md', SkillPath),
        ep_read_text(SkillPath, Skill),
        ep_read_text('coding/endpoint/prompts/cocolog.md', Add),
        atomic_list_concat([Skill, '\n\n', Add], Guide)
    ;   Guide = ''
    ).
ep_guide(python, Guide) :-
    (   ep_guide_on('CODING_ENDPOINT_PYTHON_GUIDE')
    ->  ep_read_text('coding/endpoint/prompts/python.md', Guide)
    ;   Guide = ''
    ).

%% auto (since 2.19.0) has no guide of its own: a request's guide is the
%% guides of the languages its task names (ep_request_guide/3), each sent
%% only where its switch is on.
ep_guide(auto, '').

%% (2.73.0) THE WORK AS A PROJECT. The owner: each prompt is a project's
%% statement, and its answer the project's five process groups (PMBOK:
%% initiating, planning, executing, monitoring and controlling, closing).
%% The loop has worked so since 2.64.0; the endpoint's prompts had none.
%% Now every request but a title's is sent the frame below, after the
%% guide its languages have (none by default, ep_guide/2): a short text,
%% the same each time, so the backend's prompt cache keeps it.
%% CODING_ENDPOINT_PROJECT_FRAME `off' sends none. Not measured: the
%% bench that found the language guides of no use (2.20.0) has not run
%% with it.
ep_frame_on :-
    ep_env('CODING_ENDPOINT_PROJECT_FRAME', on, V),
    \+ memberchk(V, [off, '0', no, false]).

ep_frame_text(
'# The work as a project

Do the task as a small project, in five process groups:

1. Initiating: say the goal in one sentence, and what shows that it is done (a test, or the answers of the reference).
2. Planning: divide the work into pieces that you can test one at a time. Name the files that each piece changes.
3. Executing: do one piece at a time.
4. Monitoring and controlling: after each piece, run its test and compare the result with the reference. A piece that does not pass is not done. If the reasoner says that a claim does not hold, correct the work or say why the claim is wrong.
5. Closing: do what the repository requires for each change (for example its version, its notes of what changed and of what is not done, its tests). Then say what you did, what you checked, and what stays open.

If the request is only a question, answer it: the five groups are for work that changes files.').

ep_frame_guide(Guide0, Guide) :-
    (   ep_frame_on
    ->  ep_frame_text(F),
        (   Guide0 == '' -> Guide = F ; atomic_list_concat([Guide0, '\n\n', F], Guide) )
    ;   Guide = Guide0
    ).

%% A guide's switch: `on', `1', `yes' or `true' sends it; `off' is the
%% default.
ep_guide_on(Var) :-
    ep_env(Var, off, Switch),
    memberchk(Switch, [on, '1', yes, true]).

%% The guide a request is sent with: its model's, and auto's the guides of
%% the languages the task names (ep_auto_languages/2), joined.
ep_request_guide(auto, Messages, Guide) :-
    !,
    (   ep_task_text(Messages, Text) -> true ; Text = '' ),
    ep_auto_languages(Text, Languages),
    findall(G, ( member(L, Languages), ep_guide(L, G), G \== '' ), Gs),
    atomic_list_concat(Gs, '\n\n', Guide).
ep_request_guide(Alias, _, Guide) :-
    ep_guide(Alias, Guide).

%% ep_auto_languages(+Text, -Languages): the languages a task names, in
%% the order it first names them; CODING_ENDPOINT_AUTO_DEFAULT (python)
%% where it names none. A word is a language's where it is a file name of
%% the language (`primes.py', `lib.h', `main.pl'), its name (`Python',
%% `C', `Cocolog', `Prolog'), a standard of it (`C99' to `C23') or a tool
%% of it (`pytest', `clang').
ep_auto_languages(Text, Languages) :-
    split_string(Text, " \t\n\r()[]{}<>,;:!?\"'`*/\\|=", " .", Strings),
    findall(L, ( member(S, Strings),
                 atom_string(W, S),
                 W \== '',
                 ep_auto_word(W, L) ), Ls0),
    ep_unique_first(Ls0, Ls),
    (   Ls == []
    ->  ep_env('CODING_ENDPOINT_AUTO_DEFAULT', python, D),
        Languages = [D]
    ;   Languages = Ls
    ).

%% A word is an atom; `"..."' in this file is codes.
ep_auto_word(W, c) :-
    (   memberchk(W, ['C', 'C89', 'C99', 'C11', 'C17', 'C23'])
    ;   downcase_atom(W, Low), memberchk(Low, [clang, gcc, makefile])
    ;   ep_auto_ext(W, ['.c', '.h'])
    ),
    !.
ep_auto_word(W, python) :-
    (   downcase_atom(W, Low),
        memberchk(Low, [python, python3, pytest, unittest, pip])
    ;   ep_auto_ext(W, ['.py'])
    ),
    !.
ep_auto_word(W, cocolog) :-
    (   downcase_atom(W, Low), memberchk(Low, [cocolog, prolog])
    ;   ep_auto_ext(W, ['.pl'])
    ),
    !.

%% A file name: a name, then the extension.
ep_auto_ext(W, Exts) :-
    member(E, Exts),
    atom_concat(Stem, E, W),
    Stem \== '',
    !.

ep_unique_first([], []).
ep_unique_first([X|Xs], [X|Ys]) :-
    exclude(==(X), Xs, Xs1),
    ep_unique_first(Xs1, Ys).

%% A model name may end in -rN: c-r8, cocolog-r2. The base chooses the
%% language guide; -r0 turns the controlled English note off, and any
%% other N leaves it on (N was the number of reasoning checks, which the
%% endpoint no longer sends; the names stay, as clients name them).
ep_model_count(Model, N) :-
    atom(Model),
    atom_string(Model, String),
    split_string(String, "-", "", Parts),
    reverse(Parts, [LastString|_]),
    atom_string(Last, LastString),
    atom_concat('r', Digits, Last),
    atom_number(Digits, N),
    integer(N),
    N >= 0.

ep_model_base(Model, Base) :-
    (   ep_model_count(Model, _)
    ->  atom_string(Model, String),
        split_string(String, "-", "", Parts),
        append(BaseParts, [_], Parts),
        atomic_list_concat(BaseParts, '-', Base0),
        atom_string(Base, Base0)
    ;   Base = Model
    ).

ep_alias(Model, Alias) :-
    atom(Model),
    downcase_atom(Model, Low),
    ep_model_base(Low, Base),
    (   memberchk(Base, [c, c89, c99, c11, c17, c23])
    ->  Alias = c
    ;   memberchk(Base, [cocolog, 'cocolog-card'])
    ->  Alias = cocolog
    ;   Base == python
    ->  Alias = python
    ;   Base == auto
    ->  Alias = auto
    ).

%% x-coding-reasoning wins; then a -rN model suffix; then the endpoint's
%% environment. The answer is default, off or count(N).
ep_reasoning_setting(Request, Model, Setting) :-
    (   http_header(Request, 'x-coding-reasoning', Value)
    ->  ep_reasoning_value(Value, Setting)
    ;   ep_model_count(Model, N)
    ->  (   N =:= 0
        ->  Setting = off
        ;   Setting = count(N)
        )
    ;   Setting = default
    ).

ep_reasoning_value(Value, Setting) :-
    (   memberchk(Value, [off, none, plain, '0'])
    ->  Setting = off
    ;   atom_number(Value, N),
        integer(N),
        N >= 0
    ->  Setting = count(N)
    ;   Setting = default
    ).

%% ---- JSON pairs --------------------------------------------------------

ep_json_get(json(Pairs), Key, Value) :-
    memberchk(Key-Value, Pairs).

ep_json_set(json(Pairs), Key, Value, json(Out)) :-
    (   select(Key-_, Pairs, Rest)
    ->  Out = [Key-Value|Rest]
    ;   Out = [Key-Value|Pairs]
    ).

ep_json_del(json(Pairs), Key, json(Out)) :-
    exclude(ep_key_is(Key), Pairs, Out).

ep_key_is(Key, Key-_).

ep_json_set_field(Body0, Key, Value, Body) :-
    (   ep_json_get(Body0, Key, _)
    ->  ep_json_set(Body0, Key, Value, Body)
    ;   ep_json_set(Body0, Key, Value, Body)
    ).

%% ---- messages ----------------------------------------------------------

ep_messages(Body, Messages) :-
    ep_json_get(Body, messages, Messages),
    is_list(Messages),
    Messages \== [],
    \+ ( member(M, Messages), ( M \= json(_) ; ep_call_unnamed(M) ) ).

%% a tool call whose id or name is no text
ep_call_unnamed(json(P)) :-
    memberchk(tool_calls-Cs, P), is_list(Cs), member(json(C), Cs),
    ( member(id-V, C) ; member(function-json(F), C), member(name-V, F) ),
    \+ ( atom(V) ; string(V) ; number(V) ).

ep_message_role(json(Pairs), Role) :-
    memberchk(role-Role, Pairs).

ep_last_user_text(Messages, Text) :-
    reverse(Messages, Reversed),
    member(json(Pairs), Reversed),
    memberchk(role-user, Pairs),
    memberchk(content-Text, Pairs),
    atom(Text),
    Text \== '',
    !.

%% The task is the FIRST user turn. Later turns in a tool session are
%% results and follow-ups; the request the reasoning checks belong to is
%% the one that opened the session.
ep_task_text(Messages, Text) :-
    member(json(Pairs), Messages),
    memberchk(role-user, Pairs),
    memberchk(content-Content, Pairs),
    ep_content_text(Content, Text),
    Text \== '',
    !.

%% A turn's content is text, or (OpenCode 2, since 2.18.0) a list of
%% parts: its text is the text parts' text, joined by newlines.
ep_content_text(Content, Text) :-
    atom(Content),
    !,
    Text = Content.
ep_content_text(Parts, Text) :-
    is_list(Parts),
    findall(T, ( member(json(P), Parts),
                 memberchk(type-text, P),
                 memberchk(text-T, P),
                 atom(T) ), Ts),
    Ts \== [],
    atomic_list_concat(Ts, '\n', Text).

ep_title_request(Messages) :-
    Messages = [json(Pairs)|_],
    memberchk(role-system, Pairs),
    memberchk(content-Content, Pairs),
    atom(Content),
    sub_atom(Content, 0, _, _, 'You name conversations').

%% (2.92.0) OPENCODE'S COMPACTION. When a conversation nears its model's
%% context, OpenCode 2 asks the model for a summary: the conversation, then
%% a user message that asks for it in a template of `##' headings (or, after
%% an earlier summary, for that summary brought up to date), and, where the
%% reply holds none of the headings, one more user message that asks again.
%% A reply with none of them twice ends the session: `Compaction summary did
%% not match the required template'. Through 2.91.0 the endpoint took the
%% request for an agent's turn, and the checks it runs on a turn's reply --
%% the continuation, the claims, the closing rules -- asked the backend
%% again with notes of their own, so the reply was about the work and not
%% the summary (the fourth group run, 82 calls: the claims' note on the first try, a
%% tool call on the second). The request is still sent as a turn is (the
%% frame, the notes, the reasoning put back), so the backend's prompt cache
%% keeps the conversation; its reply comes back as it was, and the loop
%% guard passes it by, as a summary repeats no tool call.
ep_compaction_request(Messages) :-
    last(Messages, json(Pairs)),
    memberchk(role-user, Pairs),
    memberchk(content-Content, Pairs),
    ep_content_text(Content, Text),
    ep_compaction_prompt(Prompt),
    sub_atom(Text, 0, _, _, Prompt),
    !.

ep_compaction_prompt('You MUST summarize the conversation above into a structured summary').
ep_compaction_prompt('Update the existing checkpoint in the conversation above into one consolidated summary').
ep_compaction_prompt('The previous response did not fill in the required summary template').

ep_add_guide(Messages, '', Messages) :-
    !.
ep_add_guide([json(Pairs)|Rest], Guide, [json(Pairs1)|Rest]) :-
    memberchk(role-system, Pairs),
    !,
    (   memberchk(content-Content, Pairs),
        atom(Content)
    ->  atomic_list_concat([Content, '\n\n', Guide], Content1),
        ep_json_set(json(Pairs), content, Content1, json(Pairs1))
    ;   memberchk(content-Parts, Pairs),      % a text in parts
        is_list(Parts)
    ->  append(Parts, [json([type-text, text-Guide])], Parts1),
        ep_json_set(json(Pairs), content, Parts1, json(Pairs1))
    ;   ep_json_set(json(Pairs), content, Guide, json(Pairs1))
    ).
ep_add_guide(Messages, Guide,
             [json([role-system, content-Guide])|Messages]).

%% ---- the reasoning pre-pass -------------------------------------------

ep_reasoning_on :-
    ep_env('CODING_ENDPOINT_REASONING', 'on', V),
    \+ memberchk(V, [off, '0', no, false]).

ep_unique([], []).
ep_unique([X|Xs], [X|Ys]) :-
    \+ memberchk(X, Xs),
    ep_unique(Xs, Ys).
ep_unique([X|Xs], Ys) :-
    memberchk(X, Xs),
    ep_unique(Xs, Ys).

ep_bullet(Check, Bullet) :-
    format(atom(Bullet), '- ~w', [Check]).

ep_note([], '').
ep_note(Checks, Note) :-
    maplist(ep_bullet, Checks, Bullets),
    atomic_list_concat(Bullets, '\n', Body),
    format(atom(Note),
           '~n~n# Reasoning pre-pass~n~nA deterministic pass by the repository reasoner read the request and found these checks. Verify each one before you say the task is done:~n~n~w',
           [Body]).

%% ---- what the request is about -----------------------------------------
%%
%% The reasoner's concepts and topics, and the question they raise. The
%% note is appended after the checks so the model names what the request
%% is about and says why it matters before it writes code.

ep_about_note(Terms, Note) :-
    (   Terms == []
    ->  Note = ''
    ;   (   catch(endpoint_about(Terms, Concepts, Topics), _, fail)
        ->  true
        ;   Concepts = [], Topics = []
        ),
        (   Concepts == [],
            Topics == []
        ->  Note = ''
        ;   ep_about_lines(Concepts, Topics, Lines),
            atomic_list_concat(Lines, '\n', Body),
            format(atom(Note), '~n~n# What the request is about~n~n~w', [Body])
        )
    ).

ep_about_lines(Concepts, Topics, Lines) :-
    ep_concept_section(Concepts, A),
    ep_topic_section(Topics, B),
    ep_about_questions(Concepts, Topics, Questions),
    append(A, B, AB),
    append(AB,
           ['', 'Answer these for yourself before you begin, and let the answers shape the code:'|Questions],
           Lines).

ep_concept_section([], []).
ep_concept_section(Concepts, Lines) :-
    findall(Line,
            ( member(concept(Name, Kind, Mentions), Concepts),
              format(atom(Line), '- `~w` (~w, ~w mention(s))',
                     [Name, Kind, Mentions]) ),
            Bullets),
    Lines = ['The reasoner read the request as these concepts, the most mentioned first:'|Bullets].

ep_topic_section([], []).
ep_topic_section(Topics, Lines) :-
    findall(Line,
            ( member(topic(Subject, Kind, _), Topics),
              format(atom(Line), '- `~w` (~w)', [Subject, Kind]) ),
            Bullets),
    Lines = ['', 'The subjects it says something about:'|Bullets].

ep_about_questions(Concepts, Topics, Questions) :-
    findall(Name, member(concept(Name, _, _), Concepts), ConceptNames),
    findall(Subject, member(topic(Subject, _, _), Topics), TopicNames),
    append(ConceptNames, TopicNames, Names0),
    ep_unique(Names0, Names),
    (   length(Names, N),
        N > 5
    ->  length(Top, 5),
        append(Top, _, Names)
    ;   Top = Names
    ),
    findall(Line,
            ( member(Name, Top),
              format(atom(Line), '- Why is `~w` important to this task?', [Name]) ),
            Questions).

%% ---- the request in the translator's IR ---------------------------------
%%
%% The translator -- library(reasoning/typology)'s English template --
%% reads the request, sentence by sentence, into the intermediate
%% representation every language is written from (ir_repair.pl). The model
%% checks each reading, said back in English; a sentence read wrongly or
%% not read goes back to it, and it classifies the unknown nouns and
%% adjectives -- added as template rows -- and rewrites the sentence in a
%% shape the template reads. The note goes after the concepts, so the
%% model is sent the reading as well as the checks: what was read as it
%% stands, and what was read from a rewrite, with the rewrite. A reading
%% the model judged wrong is not sent. A request no sentence of which was
%% read adds nothing.

ep_ir_note(Text, Note) :-
    (   catch(ep_ir_readings(Text, Readings), _, fail),
        include(ep_ir_was_read, Readings, Read),
        Read = [_|_]
    ->  findall(Line, ( member(R, Read), ep_ir_lines(R, Lines), member(Line, Lines) ), All),
        atomic_list_concat(All, '\n', Body),
        length(Readings, N),
        length(Read, NRead),
        (   NRead < N
        ->  Missing is N - NRead,
            format(atom(Tail), '~n~nThe translator did not read ~w of the ~w sentences it was given.', [Missing, N])
        ;   Tail = ''
        ),
        format(atom(Note),
               '~n~n# The request in the translator''s IR~n~nThe translator read the request as:~n~n~w~w',
               [Body, Tail])
    ;   Note = ''
    ).

ep_ir_was_read(reading(_, How, _)) :- How \== unread.

ep_ir_lines(reading(S, rewrite(Rs), IRs), [Head|Lines]) :- !,
    ep_ir_display(S, D),
    atomic_list_concat(Rs, ' ', Rewrite),
    format(atom(Head), '- "~w", rewritten for the translator as "~w":', [D, Rewrite]),
    findall(L, ( member(IR, IRs), ep_ir_term(IR, T), format(atom(L), '  - `~w`', [T]) ), Lines).
ep_ir_lines(reading(_, _, IRs), Lines) :-
    findall(L, ( member(IR, IRs), ep_ir_term(IR, T), format(atom(L), '- `~w`', [T]) ), Lines).

%% An IR written as a term, its variables lettered.
ep_ir_term(IR0, T) :-
    copy_term(IR0, IR),
    numbervars(IR, 0, _),
    format(atom(T), '~q', [IR]).

%% The checks every code task gets when its wording gives fewer than the
%% minimum. They are deliberately generic: the task's own obligations, when
%% it has any, stay first.
ep_general_check('Read the input exactly as the task describes; do not assume more input than it gives.').
ep_general_check('Write exactly the required result; do not print a prompt, label or debugging text.').
ep_general_check('Compile and run the program before you say the task is done.').
ep_general_check('Handle empty input, end of file and malformed input without crashing.').
ep_general_check('Check every allocation, bound, index and null before it is used.').
ep_general_check('Keep the result deterministic; no timestamps, random values or environment-dependent output.').
ep_general_check('Remove debugging output from the final program.').
ep_general_check('Run the task''s own example and compare its exact output before you say it is done.').

%% By default exactly two checks: the task's first two when it has that
%% many, general ones when it has fewer, and no more when it has more.
%% A request's x-coding-reasoning header overrides both ends: 0 or off
%% turns the pass off, N keeps N checks.
ep_checks(Checks0, Checks) :-
    ep_reasoning_count_from_env(Min, Max),
    ep_checks(Min, Max, Checks0, Checks).

ep_checks(Min, Max, Checks0, Checks) :-
    ep_checks(c, Min, Max, Checks0, Checks).

ep_checks(Language, Min, Max, Checks0, Checks) :-
    ep_general_checks(Language, General),
    ep_limit_checks(Checks0, Max, Limited),
    ep_fill_checks(General, Min, Max, Limited, Checks).

ep_general_checks(c, Checks) :-
    findall(Check, ep_general_check(Check), Checks).
ep_general_checks(cocolog, Checks) :-
    ep_general_checks(c, Checks).
ep_general_checks(python, Checks) :-
    codegen_language(python, Language),
    codegen_language_checks(Language, Checks).

ep_reasoning_count_from_env(Min, Max) :-
    ep_int('CODING_ENDPOINT_REASONING_MIN', 2, Min),
    ep_int('CODING_ENDPOINT_REASONING_MAX', 2, Max).

ep_reasoning_count(default, Min, Max) :-
    ep_reasoning_count_from_env(Min, Max).
ep_reasoning_count(off, 0, 0).
ep_reasoning_count(count(N), N, N).

ep_mode(true, _, title) :-
    !.
ep_mode(false, off, plain) :-
    !.
ep_mode(false, count(0), plain) :-
    !.
ep_mode(false, _, Mode) :-
    (   ep_reasoning_on
    ->  Mode = reasoning
    ;   Mode = plain
    ).

ep_limit_checks(_, Max, []) :-
    Max =< 0,
    !.
ep_limit_checks(Checks, Max, Checks) :-
    length(Checks, N),
    N =< Max,
    !.
ep_limit_checks(Checks, Max, Limited) :-
    length(Limited, Max),
    append(Limited, _, Checks).

ep_fill_checks(_, Min, _, Checks, Checks) :-
    length(Checks, N),
    N >= Min,
    !.
ep_fill_checks(General, Min, Max, Checks, Out) :-
    (   Max > 0, length(Checks, N), N >= Max
    ->  Out = Checks
    ;   member(Check, General),
        \+ memberchk(Check, Checks),
        !,
        append(Checks, [Check], Checks1),
        ep_fill_checks(General, Min, Max, Checks1, Out)
    ;   Out = Checks
    ).

%% ---- the controlled English note --------------------------------------
%%
%% The ONE note the endpoint adds: the task -- the session's first user
%% turn, ep_task_text/2 -- said again in the controlled English the
%% repository's reasoner reads, one sentence a line, after the task in that
%% same turn. That is the note and the place coding/bench/v2 measured: in
%% Python it made the first program right in 104 of 180 trials against 79
%% of 180 (three runs, Cochran-Mantel-Haenszel one-sided p = 0.0058),
%% in C it changed nothing, and in cocolog with its guide it made 2 of 20
%% right against 15 of 20. So it was on for C and Python and off for
%% cocolog through 2.18. Since 2.19.0 it is on for every model, and
%% cocolog's guide is not sent (the owner: "Don't send guide for cocolog
%% too and return fallback like others"); method B's note comes first
%% (ep_note/7). CODING_ENDPOINT_CONTROLLED_LANGS, comma-separated:
%% auto,c,cocolog,python unless set; none for no model. The checks, the
%% about note and the IR note
%% are no longer sent (coding/bench/v2/ir_prep.pl still writes them for a
%% benchmark), and the system prompt is the language guide alone.
%%
%% The sentences are reason_restate/3's in live mode: a text the grammar
%% reads already is its own sentences, one restated before is read from
%% the knowledge base (reason_live_restatement/2, kept in the endpoint's
%% embedded store), and any other is said again by a model and kept, so a
%% session's later turns and the next process ask no model. The model is
%% REASON_LIVE_*'s, and where REASON_LIVE_KEY is unset, the IR repair's:
%% its API, URL, key and model (ep_restate_backend/0). With no key, or
%% CODING_ENDPOINT_RESTATE=off, no model is asked, and a task that is
%% neither controlled nor restated before gets no note. A task past
%% CODING_ENDPOINT_CONTROLLED_MAX characters (12000) gets none either: a
%% first turn that long carries more than the request.
%%
%% N is the note's sentences, 0 for no note.

ep_controlled(Language, Mode, Title, Messages0, Messages, N) :-
    (   Mode == reasoning,
        Title == false,
        ep_controlled_on(Language),
        ep_task_text(Messages0, Text),
        ep_int('CODING_ENDPOINT_CONTROLLED_MAX', 12000, Max),
        atom_length(Text, Length),
        Length =< Max,
        ep_restated(Text, Sentences),
        Sentences = [_|_]
    ->  ep_controlled_note(Sentences, Note),
        ep_append_task(Messages0, Text, Note, Messages),
        length(Sentences, N)
    ;   Messages = Messages0,
        N = 0
    ).

ep_controlled_on(Language) :-
    ep_env('CODING_ENDPOINT_CONTROLLED_LANGS', 'auto,c,cocolog,python', V),
    split_string(V, ",", " \t", Parts),
    member(Part, Parts),
    atom_string(Atom, Part),
    downcase_atom(Atom, Language),
    !.

ep_restated(Text, Sentences) :-
    (   ep_env('CODING_ENDPOINT_RESTATE', on, Switch),
        \+ memberchk(Switch, [off, '0', no, false])
    ->  ep_restate_backend,
        Options = [mode(live)]
    ;   Options = [mode(static)]
    ),
    catch(reason_restate(Text, Options, Sentences), _, fail).

%% Live mode's model is REASON_LIVE_*'s. Where REASON_LIVE_KEY is unset,
%% the four are set once from the IR repair's settings, so one key and
%% one model serve the endpoint's two model calls. A model on this machine
%% needs no key: where REASON_LIVE_API is local, or REASON_LIVE_URL names
%% this machine, all four stay as the user set them (3.1.0: the prompts
%% went to the provider of the IR repair instead).
ep_restate_backend :-
    (   catch(nb_getval('$ep_restate_backend', done), _, fail)
    ->  true
    ;   ep_env('REASON_LIVE_KEY', '', Own),
        (   Own == '',
            \+ lv_local_backend,
            \+ lv_local_url,
            ep_ir_key(Key)
        ->  ep_ir_mode(Api),
            ep_ir_url(Api, Url),
            ep_ir_model(Model),
            setenv('REASON_LIVE_API', Api),
            setenv('REASON_LIVE_URL', Url),
            setenv('REASON_LIVE_MODEL', Model),
            setenv('REASON_LIVE_KEY', Key),
            %% the effort too (since 2.18.1): a model that thinks with no
            %% effort named spent method B's whole reply thinking
            (   ep_env('REASON_LIVE_EFFORT', '', ''),
                ep_env('CODING_ENDPOINT_IR_EFFORT', '', Effort),
                Effort \== ''
            ->  setenv('REASON_LIVE_EFFORT', Effort)
            ;   true
            )
        ;   true
        ),
        nb_setval('$ep_restate_backend', done)
    ).

ep_controlled_note(Sentences, Note) :-
    atomic_list_concat(Sentences, '\n', Body),
    format(atom(Note),
           '~n~n# The request in controlled English~n~nThe same requirement, said again in the controlled English the repository''s reasoner reads, one sentence a line:~n~n~w',
           [Body]).

%% The note goes after the task in the turn ep_task_text/2 took it from.
ep_append_task([json(Pairs)|Rest], Text, Note, [json(Pairs1)|Rest]) :-
    memberchk(role-user, Pairs),
    memberchk(content-Content, Pairs),
    ep_content_text(Content, Text),
    !,
    (   atom(Content)
    ->  atom_concat(Text, Note, Content1)
    ;   append(Content, [json([type-text, text-Note])], Content1)
    ),
    ep_json_set(json(Pairs), content, Content1, json(Pairs1)).
ep_append_task([M|Rest], Text, Note, [M|Rest1]) :-
    ep_append_task(Rest, Text, Note, Rest1).

%% ep_reasoning_notes(+Language, +Setting, +Text, -Note, -About, -N, -Terms)
%%
%% The pre-pass's first two notes, which call no model: the N checks under
%% "Reasoning pre-pass" and "What the request is about". The IR note is the
%% third (ep_ir_note/2), and coding/bench/v2/ir_prep.pl writes these two
%% for a benchmark requirement as the endpoint would send them.
ep_reasoning_notes(Language, Setting, Text, Note, About, N, Terms) :-
    endpoint_reason(Language, Text, Obs, CObs, Terms),
    append(Obs, CObs, All0),
    ep_unique(All0, All1),
    ep_reasoning_count(Setting, Min, Max),
    ep_checks(Language, Min, Max, All1, All),
    length(All, N),
    ep_note(All, Note),
    ep_about_note(Terms, About).

%% ---- backend -----------------------------------------------------------

%% max_completion_tokens is max_tokens under its later name: the backend gets
%% the number under the name that each of them reads. Where the endpoint sets no
%% limit an OpenAI host gets the client's as it came: one that takes the later
%% name alone is asked so
ep_max_tokens(Body, Body) :-
    ep_int('CODING_ENDPOINT_MAX_TOKENS', 32768, 0), \+ ep_backend_mode(anthropic), !.
ep_max_tokens(Body0, Body) :-
    ep_json_del(Body0, max_completion_tokens, Body1),
    (   ep_json_get(Body0, max_completion_tokens, N), integer(N),
        \+ ( ep_json_get(Body0, max_tokens, M), integer(M) )
    ->  ep_json_set_field(Body1, max_tokens, N, Body)
    ;   Body = Body1
    ).

ep_cap_tokens(Body0, Body) :-
    ep_int('CODING_ENDPOINT_MAX_TOKENS', 32768, Max),
    (   Max > 0
    ->  (   ep_json_get(Body0, max_tokens, N0),
            integer(N0), N0 > 0, N0 =< Max
        ->  Body = Body0
        ;   ep_json_set(Body0, max_tokens, Max, Body)
        )
    ;   Body = Body0
    ).

%% An omitted, blank or null effort is the endpoint's default: low. The
%% backend distinguishes an absent effort from an explicit one, so the
%% endpoint writes it rather than leave the provider's default in place.
ep_default_effort(Body0, Body) :-
    (   ep_json_get(Body0, reasoning_effort, Value),
        Value \== '',
        Value \== @(null)
    ->  Body = Body0
    ;   ep_backend_mode(anthropic), ep_no_effort(Ms),
        ep_json_get(Body0, model, Model), memberchk(Model, Ms)
    ->  ep_json_set_field(Body0, reasoning_effort, none, Body)
    ;   ep_json_set_field(Body0, reasoning_effort, low, Body)
    ).

%% ep_sent_effort(+Body, +Model, -Effort): the effort a request goes out with
%% to the backend's Model, for the trace; none where no field is sent
ep_sent_effort(Body00, Model, Effort) :-
    ep_json_set_field(Body00, model, Model, Body0),
    ep_default_effort(Body0, Body),
    (   ep_backend_mode(anthropic)
    ->  ( ep_main_effort(Body, Effort0) -> Effort = Effort0 ; Effort = none )
    ;   ep_json_get(Body, reasoning_effort, Effort)
    ).

ep_forward(Body0, Alias, Status, Resp) :-
    ep_backend_model(Alias, Model),
    ep_json_set_field(Body0, model, Model, BodyM),
    ep_default_effort(BodyM, Body1),
    ep_json_set_field(Body1, stream, @(false), Body2),
    ep_json_del(Body2, stream_options, Body2a),
    ep_max_tokens(Body2a, Body3),
    ep_cap_tokens(Body3, Body4),
    ep_backend_mode(Mode),
    ep_backend_url(Url),
    ep_backend_timeout(Timeout),
    ep_key(Key),
    (   Mode == anthropic
    ->  ( ep_effort_named(Body0) -> Default = no ; Default = Model ),
        ep_anthropic_ask(2, Default, Body4, Url, Key, Timeout, Status1, AnthropicResp),
        ep_anthropic_reply(Status1, AnthropicResp, Status, Resp)
    ;   json_codes(Body4, Codes),
        format(atom(Auth), 'Authorization: Bearer ~w', [Key]),
        ep_backend_post(Url, Codes,
                        [header(Auth), timeout(Timeout), max_size(16777216)],
                        Status, Resp)
    ).

%% ep_anthropic_ask(+N, +Default, ...): the request, and up to N more where
%% a 400 says which part of it the backend does not take
ep_anthropic_ask(N, Default, Body, Url, Key, Timeout, Status, Resp) :-
    ep_anthropic_post(Body, Url, Key, Timeout, Status0, Resp0),
    (   Status0 == 400, N > 0, ep_refused_part(Default, Resp0, Body, Body1)
    ->  N1 is N - 1,
        ep_anthropic_ask(N1, Default, Body1, Url, Key, Timeout, Status, Resp)
    ;   Status = Status0, Resp = Resp0
    ).

ep_refused_part(_, Resp, Body, Body) :-
    \+ ep_backend_signs,
    ep_signature_refused(Resp),
    !,
    nb_setval('$ep_signed_seen', true).
ep_refused_part(Model, Resp, Body, Body1) :-
    Model \== no,
    ep_effort_refused(Resp),
    ep_effort_off(Model),
    ep_json_set_field(Body, reasoning_effort, none, Body1).

ep_anthropic_post(Body, Url, Key, Timeout, Status, Resp) :-
    ep_anthropic_body(Body, AnthropicBody0),
    ep_anthropic_effort(Body, AnthropicBody0, json(WirePairs0)),
    %% (2.98.0) max_tokens first, where keepalive.pl makes it one
    (   select(max_tokens-MaxTokens, WirePairs0, WirePairs1)
    ->  AnthropicBody = json([max_tokens-MaxTokens|WirePairs1])
    ;   AnthropicBody = json(WirePairs0)
    ),
    json_codes(AnthropicBody, AnthropicCodes),
    ep_keep_codes(AnthropicCodes),
    format(atom(KeyHeader), 'x-api-key: ~w', [Key]),
    %% (2.107.0) one body for one call. A call with no reply (a cut connection,
    %% the timeout) fails, and through 2.106.0 it was made again with the body
    %% made the next way: with no tool_choice, then with no tools
    !,
    ep_backend_post(Url, AnthropicCodes,
                    [ header(KeyHeader),
                      header('anthropic-version: 2023-06-01'),
                      timeout(Timeout), max_size(16777216) ],
                    Status, Resp).

%% (2.95.1) A BACKEND THAT REFUSES AN UNSIGNED THINKING BLOCK SIGNS. After a
%% restart the endpoint holds none of a session's signed blocks, and it
%% knew the backend signed only where its URL was api.anthropic.com
%% (ep_backend_signs/0): behind a pass-through or a gateway of another
%% name, a resumed session's first request carried the placeholder and
%% was refused (`messages.1.content.0.thinking.signature: Field
%% required`), the AND-parallelism benchmark's resumed arm, whose session
%% then stopped. The refusal says the backend signs: it is noted, and the
%% request goes again once, its unkept turns carrying no thinking.
ep_signature_refused(Resp) :-
    ep_refusal_text(Resp, A),
    sub_atom(A, _, _, _, 'signature: Field required').

ep_refusal_text(Resp, A) :-
    (   is_list(Resp) -> atom_codes(A, Resp) ; atom(Resp) -> A = Resp ; string(Resp), atom_string(A, Resp) ).

%% A MODEL THAT TAKES NO EFFORT. The effort that nobody named is low, and a
%% Messages backend or model that does not know output_config.effort refuses
%% each request that has it (400). Its message names the field: the request
%% goes again without it, and this process asks the model without it from
%% then on. An effort that the client or CODING_ENDPOINT_EFFORT names is
%% not taken out: its refusal is the client's to read.
ep_effort_refused(Resp) :-
    ep_refusal_text(Resp, A),
    ( sub_atom(A, _, _, _, effort) -> true ; sub_atom(A, _, _, _, output_config) -> true ).

ep_effort_off(Model) :-
    ( ep_no_effort(Ms) -> true ; Ms = [] ),
    ( memberchk(Model, Ms) -> true ; nb_setval('$ep_no_effort', [Model|Ms]) ).

ep_no_effort(Ms) :- catch(nb_getval('$ep_no_effort', Ms), _, fail), is_list(Ms).

ep_effort_named(Body) :-
    (   ep_env('CODING_ENDPOINT_EFFORT', '', E), E \== '' -> true
    ;   ep_json_get(Body, reasoning_effort, V), V \== '', V \== @(null) ).

%% (2.95.0) THE AGENT'S CALLS TAKE AN EFFORT. Through 2.94.0 a call the
%% agent made reached the Anthropic API with no effort, whatever the client
%% asked, so the model ran at its default (medium for the current Opus),
%% and a benchmark against the model alone at effort high compared two
%% efforts. CODING_ENDPOINT_EFFORT names it (low, medium, high, xhigh,
%% max; none or another word sends no effort); where it is not set, the
%% client's reasoning_effort is sent, and low where the client names none.
%% The IR repair's own calls keep CODING_ENDPOINT_IR_EFFORT: they do not
%% come here.
ep_anthropic_effort(Body, json(Pairs0), json(Pairs)) :-
    (   ep_main_effort(Body, Effort)
    ->  (   select(output_config-json(OC0), Pairs0, Rest)
        ->  (   select(effort-_, OC0, OC1) -> true ; OC1 = OC0 ),
            append(Rest, [output_config-json([effort-Effort|OC1])], Pairs)
        ;   append(Pairs0, [output_config-json([effort-Effort])], Pairs)
        )
    ;   Pairs = Pairs0
    ).

ep_main_effort(Body, Effort) :-
    ep_env('CODING_ENDPOINT_EFFORT', '', E0),
    (   E0 \== ''
    ->  downcase_atom(E0, Effort)
    ;   ep_json_get(Body, reasoning_effort, E1),
        atom(E1)
    ->  downcase_atom(E1, Effort)
    ;   Effort = low
    ),
    memberchk(Effort, [low, medium, high, xhigh, max]).

%% THE CHAT ROUTE'S REPLIES ARE KEPT ONLY WHERE A USER SAYS SO (since
%% 1.183.0): CODING_ENDPOINT_CACHE=on answers a request asked before from
%% the file library(reasoning/reason) keeps its reply in, as the IR check
%% does (ep_ir_wire/5), and keeps each reply of status 2xx that holds no
%% error. Off by default:
%% an agent's turn and a benchmark's trial are each a new sample, and with
%% it on a trial run again is the first one's replay, the usage the first
%% call's ('$ep_ir_kept' says a reply came from a file).
ep_backend_post(Url, Codes, Opts, Status, Resp) :-
    (   ep_env('CODING_ENDPOINT_CACHE', off, On0),
        downcase_atom(On0, On),
        memberchk(On, [on, true, yes, '1'])
    ->  ep_ir_wire(Url, Codes, Opts, Status, Resp)
    ;   nb_setval('$ep_ir_kept', no),
        ep_wire_post(Url, Codes, Opts, Status, Resp)
    ).

%% ---- the Anthropic backend --------------------------------------------
%%
%% CODING_ENDPOINT_API=anthropic speaks the Messages wire: the system
%% prompt goes beside the messages, an assistant's tool calls are tool_use
%% blocks and the tool results are tool_result blocks in a user message.

ep_backend_mode(Mode) :-
    ep_env('CODING_ENDPOINT_API', 'openai', Api0),
    downcase_atom(Api0, Api),
    (   Api == anthropic
    ->  Mode = anthropic
    ;   Mode = openai
    ).

ep_anthropic_body(json(Pairs), json(Out)) :-
    memberchk(model-Model, Pairs),
    memberchk(messages-Messages, Pairs),
    ep_anthropic_system(Messages, System, Rest),
    ep_anthropic_messages(Rest, Wire),
    ep_anthropic_max_tokens(Pairs, MaxTokens),
    Base = [model-Model, max_tokens-MaxTokens, messages-Wire],
    ep_anthropic_system_field(System, Base, Base1),
    ep_anthropic_tools_field(Pairs, Base1, Base2),
    ep_anthropic_choice_field(Pairs, Base2, Base3),
    ep_anthropic_sampling_fields(Pairs, Base3, Out0),
    ep_anthropic_cache_fields(Out0, Out).

%% (2.70.0) PROMPT CACHING. An agent's requests repeat their whole prefix:
%% OpenCode's system prompt, its tools and the session so far, some 225 000
%% tokens a request in the third OpenCode run on Cocolog, of which the cache
%% read none (25 requests, 5.38 million input tokens). Where the backend
%% caches prompts, the system prompt ends at an explicit breakpoint (the
%% tools and the system, the large shared part, keep a read point whatever
%% the messages do) and the request asks for the automatic one, which the
%% API puts on its last cacheable block and moves on as the session grows.
%% CODING_ENDPOINT_PROMPT_CACHE: `on', `off'; by default on for Anthropic's
%% own API (a backend URL at api.anthropic.com), off elsewhere, where
%% another provider's messages endpoint may refuse the fields.
ep_anthropic_cache_fields(Pairs0, Pairs) :-
    (   ep_prompt_cache_on
    ->  Cache = json([type-ephemeral]),
        ep_system_cache(SysCache),
        (   select(system-System, Pairs0, Rest), atom(System)
        ->  Pairs1 = [system-[json([type-text, text-System, cache_control-SysCache])]|Rest]
        ;   Pairs1 = Pairs0
        ),
        append(Pairs1, [cache_control-Cache], Pairs)
    ;   Pairs = Pairs0
    ).

%% (2.93.0) THE SYSTEM PROMPT'S BREAKPOINT LIVES AN HOUR. A tool run longer
%% than five minutes (a build, a long case) let the cache expire, and the
%% next request paid its whole prefix uncached: four times in the fourth
%% and fifth group runs, some 245 000 tokens each. The tools and the
%% system prompt, the part every request shares, are kept an hour (a write
%% costs twice the input price where five minutes' costs 1.25 times); the
%% conversation's tail keeps five minutes, as a longer TTL must come first.
%% CODING_ENDPOINT_SYSTEM_TTL: `1h' (the default) or `5m'.
ep_system_cache(Cache) :-
    ep_env('CODING_ENDPOINT_SYSTEM_TTL', '1h', T),
    (   T == '1h'
    ->  Cache = json([type-ephemeral, ttl-'1h'])
    ;   Cache = json([type-ephemeral])
    ).

ep_prompt_cache_on :-
    ep_env('CODING_ENDPOINT_PROMPT_CACHE', '', V0),
    downcase_atom(V0, V),
    (   V == on -> true
    ;   V == off -> fail
    ;   ep_backend_url(Url), sub_atom(Url, _, _, _, 'api.anthropic.com')
    ).

ep_anthropic_system([], '', []).
ep_anthropic_system([json(Pairs)|Rest], System, Messages) :-
    memberchk(role-system, Pairs),
    !,
    ep_anthropic_field(content, Pairs, Text),
    ep_anthropic_system(Rest, More, Messages),
    ep_anthropic_join_system(Text, More, System).
ep_anthropic_system([Message|Rest], System, [Message|Messages]) :-
    ep_anthropic_system(Rest, System, Messages).

ep_anthropic_join_system('', More, More) :-
    !.
ep_anthropic_join_system(Text, '', Text) :-
    !.
ep_anthropic_join_system(Text, More, System) :-
    atomic_list_concat([Text, '\n\n', More], System).

ep_anthropic_field(Key, Pairs, Text) :-
    (   memberchk(Key-Value, Pairs)
    ->  ep_anthropic_text(Value, Text)
    ;   Text = ''
    ).

ep_anthropic_text(Value, Text) :-
    atom(Value),
    !,
    Text = Value.
ep_anthropic_text(Value, Text) :-
    string(Value),
    !,
    atom_string(Text, Value).
ep_anthropic_text(Value, Text) :-
    is_list(Value),
    !,
    ep_anthropic_parts(Value, Parts),
    atomic_list_concat(Parts, '\n', Text).
ep_anthropic_text(Value, Text) :-
    number(Value),
    !,
    format(atom(Text), '~w', [Value]).
ep_anthropic_text(_, '').

ep_anthropic_parts([], []).
ep_anthropic_parts([json(Pairs)|Rest], [Text|Texts]) :-
    !,
    ep_anthropic_field(text, Pairs, Text),
    ep_anthropic_parts(Rest, Texts).
ep_anthropic_parts([Other|Rest], [Text|Texts]) :-
    ep_anthropic_text(Other, Text),
    ep_anthropic_parts(Rest, Texts).

ep_anthropic_messages([], []).
ep_anthropic_messages([json(Pairs)|Rest], Out) :-
    memberchk(role-tool, Pairs),
    !,
    ep_anthropic_tool_results([json(Pairs)|Rest], Blocks, Rest1),
    ep_anthropic_messages(Rest1, More),
    Out = [json([role-user, content-Blocks])|More].
ep_anthropic_messages([json(Pairs)|Rest], [Wire|More]) :-
    memberchk(role-Role0, Pairs),
    (   Role0 == assistant
    ->  Role = assistant
    ;   Role = user
    ),
    ep_anthropic_message_content(Role, Pairs, Content),
    Wire = json([role-Role, content-Content]),
    ep_anthropic_messages(Rest, More).

%% DeepSeek's thinking mode refuses a replayed assistant turn with tool
%% calls that does not carry the thinking of that round, and its blocks
%% are unsigned: the reasoning_content a reply gave is one thinking block.
%% A round whose thinking the endpoint no longer holds (a restart cleared
%% the memo, or the client kept none) gets the proxy's placeholder rather
%% than a refused request.
ep_anthropic_message_content(assistant, Pairs, Blocks) :-
    memberchk(tool_calls-Calls, Pairs),
    is_list(Calls),
    Calls \== [],
    !,
    ep_anthropic_field(content, Pairs, Text),
    ep_memo_calls_key(Calls, Key),
    ep_thinking_blocks(Key, Pairs, Thinking),
    ep_anthropic_text_blocks(Text, TextBlocks),
    ep_anthropic_tool_blocks(Calls, ToolBlocks),
    append([Thinking, TextBlocks, ToolBlocks], Blocks).
ep_anthropic_message_content(assistant, Pairs, Blocks) :-
    ep_anthropic_field(content, Pairs, Text),
    ep_anthropic_field(reasoning_content, Pairs, Reasoning),
    (   Reasoning == ''
    ->  Blocks = Text
    ;   ep_memo_text_key(Text, Key),
        ep_thinking_blocks(Key, Pairs, Thinking),
        ep_anthropic_text_blocks(Text, TextBlocks),
        append(Thinking, TextBlocks, Blocks0),
        ( Blocks0 == [] -> Blocks = Text ; Blocks = Blocks0 )
    ).
ep_anthropic_message_content(_, Pairs, Text) :-
    ep_anthropic_field(content, Pairs, Text).

ep_anthropic_thinking_block(Pairs, Block) :-
    ep_anthropic_field(reasoning_content, Pairs, Reasoning),
    (   Reasoning == ''
    ->  Thinking = '(thinking omitted)'
    ;   Thinking = Reasoning
    ),
    Block = json([type-thinking, thinking-Thinking]).

%% (2.69.2) THE THINKING A REPLY GAVE, KEPT AS IT CAME. Anthropic's own API
%% signs each thinking block and refuses a replayed one without its
%% signature (`messages.1.content.0.thinking.signature: Field required`),
%% and a reply may hold no thinking at all: the third OpenCode run's second
%% request, where DeepSeek's blocks, unsigned and always there, had passed
%% with the placeholder. The thinking blocks a reply gave (signed, redacted
%% or not, none too) are kept whole under its tool calls and its text, and
%% a replayed turn carries exactly them. A turn the endpoint keeps none for
%% (a restart cleared them) carries none once a backend has signed (an
%% unsigned block would be refused), and the placeholder otherwise, as
%% before.
ep_thinking_blocks(Key, Pairs, Blocks) :-
    (   ep_signed_get(Key, Signed)
    ->  Blocks = Signed
    ;   ep_backend_signs
    ->  Blocks = []
    ;   ep_anthropic_thinking_block(Pairs, Thinking),
        Blocks = [Thinking]
    ).

%% (2.70.1) a backend signs its thinking once a reply was signed, or from
%% the start where it is Anthropic's own API: after a restart, the resumed
%% session's first request replayed the placeholder, and the API refused it
ep_backend_signs :-
    (   catch(nb_getval('$ep_signed_seen', true), _, fail) -> true
    ;   ep_backend_mode(anthropic), ep_backend_url(Url), sub_atom(Url, _, _, _, 'api.anthropic.com')
    ).

ep_signed_note(Content, Text, Calls) :-
    findall(json(P), ( member(json(P), Content),
                       ( memberchk(type-thinking, P) ; memberchk(type-redacted_thinking, P) ) ),
            Kept),
    (   member(json(P), Kept),
        ( memberchk(signature-S, P), atom(S), S \== '' ; memberchk(type-redacted_thinking, P) )
    ->  nb_setval('$ep_signed_seen', true)
    ;   true
    ),
    (   Calls == [] -> true ; ep_memo_calls_key(Calls, CK), ep_signed_put(CK, Kept) ),
    (   Text == '' -> true ; ep_memo_text_key(Text, TK), ep_signed_put(TK, Kept) ).

%% (2.70.2) A REPLY ASKED FOR IN ANOTHER CONVERSATION KEEPS NO THINKING.
%% Where the endpoint asks the backend again (a continuation's nudge, the
%% claims' note), the reply it returns was made in a conversation the
%% client never holds, and Anthropic's API binds a thinking block to the
%% conversation that made it: replayed, the block was refused (`Invalid
%% signature in thinking block. The block is bound to a different
%% conversation`), the third OpenCode run's 24th request after it resumed.
%% Such a reply's turn carries no thinking.
ep_thinking_unkeep(Resp0, Resp) :-
    Resp \== Resp0,
    ep_thinking_drop(Resp).

%% (2.93.0) Resp's turn replays no thinking: also a reply made with the
%% instruction files whole (CODING_ENDPOINT_INSTRUCTIONS=first), whose
%% signature binds the system prompt the next request changes -- the first
%% live run of `first' was refused at its second request (`Invalid
%% signature in thinking block').
ep_thinking_drop(Resp) :-
    catch(json_parse(Resp, json(Pairs)), _, fail),
    memberchk(choices-[json(Choice)|_], Pairs),
    memberchk(message-json(Message), Choice),
    (   memberchk(tool_calls-Calls, Message), is_list(Calls), Calls \== []
    ->  ep_memo_calls_key(Calls, CK), ep_signed_put(CK, [])
    ;   true
    ),
    (   memberchk(content-Text, Message), atom(Text), Text \== ''
    ->  ep_memo_text_key(Text, TK), ep_signed_put(TK, [])
    ;   true
    ).

ep_signed_get(Key, Blocks) :-
    catch(nb_getval('$ep_signed_memo', Memo), _, fail),
    memberchk(Key-Blocks, Memo).

ep_signed_put(Key, Blocks) :-
    (   catch(nb_getval('$ep_signed_memo', Memo0), _, fail) -> true ; Memo0 = [] ),
    exclude([K-_]>>(K == Key), Memo0, Memo1),
    ep_memo_trim([Key-Blocks|Memo1], Memo),
    nb_setval('$ep_signed_memo', Memo).

ep_anthropic_text_blocks('', []) :-
    !.
ep_anthropic_text_blocks(Text, [json([type-text, text-Text])]).

ep_anthropic_tool_blocks([], []).
ep_anthropic_tool_blocks([json(Pairs)|Calls], [Block|Blocks]) :-
    memberchk(id-Id, Pairs),
    memberchk(function-json(Function), Pairs),
    memberchk(name-Name, Function),
    (   memberchk(arguments-Arguments, Function)
    ->  ep_anthropic_input(Arguments, Input)
    ;   Input = json([])
    ),
    Block = json([type-tool_use, id-Id, name-Name, input-Input]),
    ep_anthropic_tool_blocks(Calls, Blocks).

ep_anthropic_input(Arguments, Input) :-
    (   atom(Arguments),
        catch(json_parse(Arguments, Parsed), _, fail)
    ->  Input = Parsed
    ;   Arguments = json(_)
    ->  Input = Arguments
    ;   Input = json([])
    ).

ep_anthropic_tool_results([json(Pairs)|Rest], [Block|Blocks], Rest1) :-
    memberchk(role-tool, Pairs),
    !,
    memberchk(tool_call_id-Id, Pairs),
    ep_anthropic_field(content, Pairs, Text),
    Block = json([type-tool_result, tool_use_id-Id, content-Text]),
    ep_anthropic_tool_results(Rest, Blocks, Rest1).
ep_anthropic_tool_results(Rest, [], Rest).

ep_anthropic_max_tokens(Pairs, Max) :-
    (   memberchk(max_tokens-Value, Pairs),
        integer(Value),
        Value > 0
    ->  Max = Value
    ;   Max = 32768
    ).

ep_anthropic_system_field('', Pairs, Pairs).
ep_anthropic_system_field(System, Pairs, [system-System|Pairs]).

ep_anthropic_tools_field(Pairs, Base, [tools-Tools|Base]) :-
    memberchk(tools-ChatTools, Pairs),
    is_list(ChatTools),
    ep_anthropic_tools(ChatTools, Tools),
    Tools \== [].
ep_anthropic_tools_field(_, Base, Base).

ep_anthropic_tools([], []).
ep_anthropic_tools([json(Pairs)|Rest], [Tool|Tools]) :-
    memberchk(type-function, Pairs),
    memberchk(function-json(Function), Pairs),
    memberchk(name-Name, Function),
    !,
    (   memberchk(description-Description, Function)
    ->  true
    ;   Description = ''
    ),
    (   memberchk(parameters-Parameters, Function)
    ->  true
    ;   Parameters = json([type-object])
    ),
    Tool = json([name-Name, description-Description,
                 input_schema-Parameters]),
    ep_anthropic_tools(Rest, Tools).
ep_anthropic_tools([_|Rest], Tools) :-
    ep_anthropic_tools(Rest, Tools).

ep_anthropic_choice_field(Pairs, Base, [tool_choice-Choice|Base]) :-
    memberchk(tool_choice-Value, Pairs),
    ep_anthropic_choice(Value, Choice),
    Choice \== none.
ep_anthropic_choice_field(_, Base, Base).

ep_anthropic_choice(auto, json([type-auto])).
ep_anthropic_choice(none, json([type-none])).
ep_anthropic_choice(required, json([type-any])).
ep_anthropic_choice(Value, json([type-tool, name-Name])) :-
    Value = json(Pairs),
    memberchk(type-function, Pairs),
    memberchk(function-json(Function), Pairs),
    memberchk(name-Name, Function).
ep_anthropic_choice(_, none).

ep_anthropic_sampling_fields(Pairs, Base, Out) :-
    findall(Key-Value, ep_anthropic_sampling(Pairs, Key, Value), Extra),
    append(Extra, Base, Out).

ep_anthropic_sampling(Pairs, temperature, Value) :-
    memberchk(temperature-Value, Pairs),
    number(Value).
ep_anthropic_sampling(Pairs, top_p, Value) :-
    memberchk(top_p-Value, Pairs),
    number(Value).

%% The reply becomes the chat reply the rest of the endpoint reads.
ep_anthropic_reply(Status, Codes, Status, Out) :-
    Status >= 200,
    Status < 300,
    catch(json_parse(Codes, json(Pairs)), _, fail),
    memberchk(content-Content, Pairs),      % an object with none is no message, and goes on as it came
    is_list(Content),
    !,
    ep_anthropic_chat_reply(Pairs, Reply),
    json_codes(Reply, Out).
ep_anthropic_reply(Status, Codes, Status, Out) :-
    Status >= 400,
    catch(json_parse(Codes, json(Pairs)), _, fail),
    !,
    ep_anthropic_error_reply(Pairs, Reply),
    json_codes(Reply, Out).
ep_anthropic_reply(Status, Codes, Status, Codes).

ep_anthropic_chat_reply(Pairs, json(Out)) :-
    (   memberchk(id-Id, Pairs)
    ->  true
    ;   Id = 'chatcmpl-anthropic'
    ),
    (   memberchk(model-Model, Pairs)
    ->  true
    ;   Model = anthropic
    ),
    (   memberchk(content-Content, Pairs),
        is_list(Content)
    ->  true
    ;   Content = []
    ),
    ep_anthropic_blocks(Content, Text, Calls, Reasoning),
    ep_signed_note(Content, Text, Calls),
    (   memberchk(stop_reason-Stop, Pairs)
    ->  true
    ;   Stop = end_turn
    ),
    ep_anthropic_finish(Stop, Finish),
    ep_anthropic_usage(Pairs, Usage),
    ep_anthropic_message(Text, Calls, Reasoning, Message),
    get_time(Now),
    Created is round(Now),
    Out = [id-Id, object-'chat.completion', created-Created, model-Model,
           choices-[json([index-0, message-Message, finish_reason-Finish])],
           usage-Usage].

ep_anthropic_usage(Pairs, json([prompt_tokens-Prompt,
                                completion_tokens-Completion,
                                total_tokens-Total,
                                prompt_cache_hit_tokens-Cache,
                                completion_tokens_details-
                                    json([reasoning_tokens-Reasoning])])) :-
    (   memberchk(usage-json(U), Pairs)
    ->  true
    ;   U = []
    ),
    ep_anthropic_count(U, input_tokens, Input),
    ep_anthropic_count(U, output_tokens, Completion),
    ep_anthropic_count(U, cache_read_input_tokens, Cache),
    ep_anthropic_count(U, cache_creation_input_tokens, CacheNew),
    (   memberchk(cache_creation-json(CW), U)
    ->  ep_anthropic_count(CW, ephemeral_1h_input_tokens, Hour)
    ;   Hour = 0
    ),
    ep_cache_writes_add(CacheNew, Hour),
    Prompt is Input + Cache + CacheNew,
    (   memberchk(output_tokens_details-json(Details), U),
        memberchk(thinking_tokens-Reasoning, Details)
    ->  true
    ;   Reasoning = 0
    ),
    Total is Prompt + Completion.

%% (2.94.0) THE CACHE WRITES OF A REQUEST and what the request cost. The
%% trace kept the prompt and the tokens read from the cache, and the runs'
%% cost counted every other input token at the input price, where a write
%% to the cache costs 1.25 times it (five minutes) or twice it (an hour).
%% Each reply of the backend's (the claims' and the closing's too) adds
%% its writes here; the trace says them and the cost at
%% CODING_ENDPOINT_PRICE_INPUT, _OUTPUT and _READ (dollars a million
%% tokens: 4, 20 and 0.2 by default, the model the runs used).
ep_cache_writes_reset :-
    nb_setval('$ep_cache_writes', w(0, 0)).

ep_cache_writes_add(All, Hour) :-
    (   catch(nb_getval('$ep_cache_writes', w(A0, H0)), _, fail) -> true ; A0 = 0, H0 = 0 ),
    A is A0 + All, H is H0 + Hour,
    nb_setval('$ep_cache_writes', w(A, H)).

ep_cache_writes(w(A, H)) :-
    (   catch(nb_getval('$ep_cache_writes', w(A, H)), _, fail) -> true ; A = 0, H = 0 ).

%% Live-mode model calls (restatement, method B) are not the endpoint's
%% completion call, so their tokens are not in the backend's usage of that
%% call: keep the counters from before the request, and put the difference
%% in the trace (since 3.0.0).
ep_live_trace_begin :-
    catch(( live:reason_live_stats(S), nb_setval('$ep_live_trace_before', S) ), _, true).

ep_live_trace_delta(Calls, Prompt, Completion) :-
    (   catch(nb_getval('$ep_live_trace_before', S0), _, fail)
    ->  true
    ;   S0 = []
    ),
    catch(live:reason_live_stats(S1), _, fail),
    ep_live_stat_delta(calls, S0, S1, Calls),
    ep_live_stat_delta(prompt_tokens, S0, S1, Prompt),
    ep_live_stat_delta(completion_tokens, S0, S1, Completion).

ep_live_stat_delta(K, S0, S1, D) :-
    (   memberchk(K-0, S0) -> V0 = 0
    ;   memberchk(K-V0, S0) -> true
    ;   V0 = 0
    ),
    (   memberchk(K-V1, S1) -> true
    ;   V1 = 0
    ),
    D is max(0, V1 - V0).

ep_price(Name, Default, P) :-
    ep_env(Name, '', V),
    (   V \== '', atom_number(V, P0) -> P = P0 ; P = Default ).

%% the cost of a request: Prompt input tokens of which Hit read from the
%% cache and W written to it (H of them for an hour), Out output tokens
ep_request_cost(Prompt, Hit, W, H, Out, Cost) :-
    ep_price('CODING_ENDPOINT_PRICE_INPUT', 4, In),
    ep_price('CODING_ENDPOINT_PRICE_OUTPUT', 20, OutP),
    ep_price('CODING_ENDPOINT_PRICE_READ', 0.2, Read),
    Plain is max(0, Prompt - Hit - W),
    W5 is W - H,
    Cost0 is (Plain * In + Hit * Read + W5 * In * 1.25 + H * In * 2 + Out * OutP) / 1000000,
    Cost is round(Cost0 * 1000000) / 1000000.0.

ep_anthropic_count(Pairs, Key, Number) :-
    (   memberchk(Key-Value, Pairs),
        integer(Value)
    ->  Number = Value
    ;   Number = 0
    ).

%% DeepSeek's /anthropic endpoint, whose thinking is always on, returns
%% its reasoning as `thinking` blocks beside the text. They are carried as
%% reasoning_content, the OpenAI wire's field, so the client and the
%% session memo can give them back on the next request.
ep_anthropic_blocks([], '', [], '').
ep_anthropic_blocks([json(Pairs)|Rest], Text, Calls, Reasoning) :-
    memberchk(type-thinking, Pairs),
    !,
    (   memberchk(thinking-Here, Pairs),
        atom(Here)
    ->  true
    ;   Here = ''
    ),
    ep_anthropic_blocks(Rest, Text, Calls, Reasoning0),
    ep_anthropic_join_text(Here, Reasoning0, Reasoning).
ep_anthropic_blocks([json(Pairs)|Rest], Text, Calls, Reasoning) :-
    memberchk(type-text, Pairs),
    memberchk(text-Here, Pairs),
    !,
    ep_anthropic_blocks(Rest, More, Calls, Reasoning),
    ep_anthropic_join_text(Here, More, Text).
ep_anthropic_blocks([json(Pairs)|Rest], Text, [Call|Calls], Reasoning) :-
    memberchk(type-tool_use, Pairs),
    !,
    ep_anthropic_call(Pairs, Call),
    ep_anthropic_blocks(Rest, Text, Calls, Reasoning).
ep_anthropic_blocks([_|Rest], Text, Calls, Reasoning) :-
    ep_anthropic_blocks(Rest, Text, Calls, Reasoning).

ep_anthropic_join_text('', More, More) :-
    !.
ep_anthropic_join_text(Text, '', Text) :-
    !.
ep_anthropic_join_text(Text, More, Both) :-
    atom_concat(Text, More, Both).

ep_anthropic_call(Pairs, json([id-Id, type-function,
                              function-json([name-Name,
                                             arguments-Arguments])])) :-
    memberchk(id-Id, Pairs),
    memberchk(name-Name, Pairs),
    (   memberchk(input-Input, Pairs)
    ->  true
    ;   Input = json([])
    ),
    json_codes(Input, Codes),
    atom_codes(Arguments, Codes).

ep_anthropic_finish(tool_use, tool_calls) :-
    !.
ep_anthropic_finish(max_tokens, length) :-
    !.
ep_anthropic_finish(_, stop).

ep_anthropic_message('', [], Reasoning,
                     json([role-assistant, content-'',
                           reasoning_content-Reasoning])).
ep_anthropic_message(Text, [], Reasoning,
                     json([role-assistant, content-Text,
                           reasoning_content-Reasoning])).
ep_anthropic_message('', Calls, Reasoning,
                     json([role-assistant, content- @(null),
                           tool_calls-Calls, reasoning_content-Reasoning])).
ep_anthropic_message(Text, Calls, Reasoning,
                     json([role-assistant, content-Text,
                           tool_calls-Calls, reasoning_content-Reasoning])).

ep_anthropic_error_reply(Pairs, json([error-json([message-Message])])) :-
    (   memberchk(error-json(Error), Pairs),
        memberchk(message-Message, Error)
    ->  true
    ;   Message = 'backend error'
    ).

%% The backend's usage object, as flat numbers for the trace. A reply
%% without usage (an error, or a backend that reports none) is all zero.
ep_usage(Resp, Usage) :-
    (   catch(json_parse(Resp, json(Pairs)), _, fail),
        memberchk(usage-json(U), Pairs)
    ->  ep_usage_count(U, prompt_tokens, P),
        ep_usage_count(U, completion_tokens, C),
        ep_usage_reasoning(U, R),
        ep_usage_total(U, P, C, T),
        ep_usage_cache(U, H),
        Usage = usage(P, C, R, T, H)
    ;   Usage = usage(0, 0, 0, 0, 0)
    ).

ep_usage_count(Pairs, Key, N) :-
    (   memberchk(Key-V, Pairs),
        integer(V),
        V >= 0
    ->  N = V
    ;   N = 0
    ).

ep_usage_reasoning(Pairs, R) :-
    (   memberchk(completion_tokens_details-json(Details), Pairs)
    ->  ep_usage_count(Details, reasoning_tokens, R)
    ;   R = 0
    ).

ep_usage_total(Pairs, P, C, T) :-
    (   memberchk(total_tokens-T0, Pairs),
        integer(T0),
        T0 >= 0
    ->  T = T0
    ;   T is P + C
    ).

ep_usage_cache(Pairs, H) :-
    (   memberchk(prompt_cache_hit_tokens-H0, Pairs),
        integer(H0),
        H0 >= 0
    ->  H = H0
    ;   memberchk(prompt_tokens_details-json(Details), Pairs)
    ->  ep_usage_count(Details, cached_tokens, H)
    ;   H = 0
    ).

ep_usage_json(usage(P, C, R, T, H),
              [prompt_tokens-P, completion_tokens-C, reasoning_tokens-R,
               total_tokens-T, cache_hit_tokens-H]).

%% The usage chunk OpenCode reads for the session's token counts. It is
%% the OpenAI streaming shape: an empty choices list and one usage object,
%% sent before [DONE]. DeepSeek's cache fields and OpenAI's details are
%% both written, so a client may read either.
ep_usage_stream_json(usage(P, C, R, T, H),
                     json([prompt_tokens-P,
                           completion_tokens-C,
                           total_tokens-T,
                           prompt_tokens_details-json([cached_tokens-H]),
                           completion_tokens_details-
                               json([reasoning_tokens-R]),
                           prompt_cache_hit_tokens-H,
                           prompt_cache_miss_tokens-M])) :-
    M is max(0, P - H).

ep_usage_chunk(Id, Created, Model, Usage, Chunk) :-
    ep_usage_stream_json(Usage, UsageJson),
    Chunk = json([id-Id,
                  object-'chat.completion.chunk',
                  created-Created,
                  model-Model,
                  choices-[],
                  usage-UsageJson]).

%% ---- the reply as JSON or as one SSE body ------------------------------

ep_chunk(Id, Created, Model, Delta, Finish, Chunk) :-
    Chunk = json([id-Id,
                  object-'chat.completion.chunk',
                  created-Created,
                  model-Model,
                  choices-[json([index-0,
                                 delta-json(Delta),
                                 finish_reason-Finish])]]).

ep_indexed([], _, []).
ep_indexed([json(Pairs)|Rest], I, [json([index-I|Pairs])|Out]) :-
    I1 is I + 1,
    ep_indexed(Rest, I1, Out).

ep_delta(Content, ToolCalls, Reasoning, Delta) :-
    (   atom(Content), Content \== ''
    ->  D0 = [role-assistant, content-Content]
    ;   D0 = [role-assistant]
    ),
    (   atom(Reasoning), Reasoning \== ''
    ->  D1 = [reasoning_content-Reasoning|D0]
    ;   D1 = D0
    ),
    (   is_list(ToolCalls), ToolCalls \== []
    ->  ep_indexed(ToolCalls, 0, Indexed),
        append(D1, [tool_calls-Indexed], Delta)
    ;   Delta = D1
    ).

ep_sse(Resp, Alias, Sse) :-
    json_parse(Resp, json(Pairs)),
    memberchk(id-Id, Pairs),
    memberchk(created-Created, Pairs),
    memberchk(choices-[json(Choice)|_], Pairs),
    memberchk(message-json(Message), Choice),
    (   memberchk(finish_reason-Finish, Choice)
    ->  true
    ;   Finish = stop
    ),
    (   memberchk(content-Content, Message)
    ->  true
    ;   Content = @(null)
    ),
    (   memberchk(tool_calls-ToolCalls, Message)
    ->  true
    ;   ToolCalls = []
    ),
    (   memberchk(reasoning_content-Reasoning, Message)
    ->  true
    ;   Reasoning = ''
    ),
    ep_backend_model(Alias, Model),
    ep_delta(Content, ToolCalls, Reasoning, Delta),
    ep_chunk(Id, Created, Model, Delta, @(null), Chunk1),
    ep_chunk(Id, Created, Model, [], Finish, Chunk2),
    ep_usage(Resp, Usage),
    ep_usage_chunk(Id, Created, Model, Usage, Chunk3),
    json_codes(Chunk1, C1),
    json_codes(Chunk2, C2),
    json_codes(Chunk3, C3),
    atom_codes('data: ', Prefix),
    atom_codes('data: [DONE]\n\n', Done),
    append(Prefix, C1, L1), append(L1, [10, 10], S1),
    append(Prefix, C2, L2), append(L2, [10, 10], S2),
    append(Prefix, C3, L3), append(L3, [10, 10], S3),
    append(S1, S2, S12),
    append(S12, S3, S123),
    append(S123, Done, Sse).

%% ---- CORS and token ----------------------------------------------------

ep_cors(Request, Headers) :-
    (   http_header(Request, origin, Origin),
        Origin \== '',
        ep_allowed_origins(Origins),
        memberchk(Origin, Origins)
    ->  Headers = ['Access-Control-Allow-Origin'-Origin,
                   'Vary'-'Origin']
    ;   Headers = []
    ).

ep_preflight(Request, reply(204, Headers, '')) :-
    ep_cors(Request, Cors),
    append(Cors, ['Access-Control-Allow-Headers'-'Authorization, Content-Type',
                  'Access-Control-Allow-Methods'-'GET, POST, OPTIONS'],
           Headers).

%% A token list is comma-separated, so two clients can hold different
%% tokens without either one learning the other's. The time of the
%% comparison says nothing of a token: each one is compared whole.
ep_token_ok(Request) :-
    ep_token(Token),
    (   Token == ''
    ->  true
    ;   ep_tokens(Token, Tokens),
        Tokens \== [],
        http_header(Request, authorization, Header),
        atom_string(Header, String),
        split_string(String, " ", "", [SchemeS, GivenS]),
        atom_string(Scheme, SchemeS),
        atom_string(Given, GivenS),
        downcase_atom(Scheme, bearer),
        atom_codes(Given, Gs),
        findall(D, ( member(T, Tokens), atom_codes(T, Ts), ep_token_diff(Gs, Ts, 0, D) ), Ds),
        memberchk(0, Ds)
    ).

%% ep_token_diff(+Given, +Token, +D0, -D): D is 0 where the two are the same.
%% The walk is as long as Given, whatever the first code that differs is
ep_token_diff([], [], D, D) :- !.
ep_token_diff([], _, _, 1).
ep_token_diff([G|Gs], Ts0, D0, D) :-
    ( Ts0 = [T|Ts] -> D1 is D0 \/ (G xor T) ; Ts = [], D1 = 1 ),
    ep_token_diff(Gs, Ts, D1, D).

ep_tokens(Text, Tokens) :-
    atom_string(Text, String),
    split_string(String, ",", " \t", Parts),
    include(ep_nonempty_string, Parts, Kept),
    maplist(atom_string, Tokens, Kept).

ep_error_reply(Request, Status, Message, reply(Status, Headers, Codes)) :-
    ep_cors(Request, Cors),
    append(Cors, ['Content-Type'-'application/json'], Headers),
    json_codes(json([error-json([message-Message])]), Codes).

%% ---- trace -------------------------------------------------------------

ep_header(Request, Name, Default, Value) :-
    (   http_header(Request, Name, V), V \== ''
    ->  Value = V
    ;   Value = Default
    ).

%% (2.69.2) no trace file, no trace: through 2.69.1 the clause failed
%% there, the page with it, and every chat request was a 405
ep_trace(_, _, _, _, _, _, _, _, _, _, _, _, _, _, _) :-
    ep_env('CODING_ENDPOINT_TRACE', '', ''),
    !.
ep_trace(Request, Start, Alias, Backend, Effort, Mode, N, Terms,
         Stream, MessageCount, ToolCount, Status, Finish, Usage,
         Continued) :-
    ep_env('CODING_ENDPOINT_TRACE', '', File),
    File \== '',
    get_time(Now),
    Seconds is Now - Start,
    ep_session_id(Request, Session),
    ep_header(Request, 'x-opencode-project', '-', Project),
    (   Stream == true -> StreamJson = @(true) ; StreamJson = @(false) ),
    ep_usage_json(Usage, UsagePairs0),
    ep_ir_stats(ir(IS, IRd, IWd, IRw, IUn, IRo, ICl, IPt, ICt, ICk, IWr)),
    (   catch(nb_getval('$ep_derived', Derived), _, fail) -> true ; Derived = 0 ),
    ep_claims_stats(claims(CP, CR, CH, CF)),
    ep_cache_writes(w(CW, CW1)),
    ep_live_trace_delta(LCalls, LPrompt, LCompletion),
    Usage = usage(UP, UC, _, _, UH),
    ep_request_cost(UP, UH, CW, CW1, UC, Cost),
    append(UsagePairs0,
           [ir_sentences-IS, ir_read-IRd, ir_words-IWd, ir_rewrite-IRw,
            ir_unread-IUn, ir_rows-IRo, ir_calls-ICl,
            ir_prompt_tokens-IPt, ir_completion_tokens-ICt,
            ir_checked-ICk, ir_wrong-IWr,
            claims_passes-CP, claims_run-CR, claims_held-CH,
            claims_failed-CF,
            cache_write_tokens-CW, cache_write_1h_tokens-CW1, cost_usd-Cost,
            live_calls-LCalls, live_prompt_tokens-LPrompt,
            live_completion_tokens-LCompletion],
           UsagePairs),
    json_codes(json([ts-Now, session-Session, project-Project,
                     seconds-Seconds, status-Status, model-Alias,
                     backend-Backend, effort-Effort, mode-Mode,
                     reasoning-N, derived-Derived, terms-Terms,
                     stream-StreamJson,
                     messages-MessageCount, tools-ToolCount,
                     finish-Finish, continued-Continued | UsagePairs]),
               Codes),
    append(Codes, [10], Line),
    %% a file that cannot be written fails here, and the reply is the client's
    ignore(catch(append_file_from_codes(File, Line), _, true)).

%% The backend's finish reason, for the trace: "stop", "length", "tool_calls".
ep_reply_finish(Resp, Finish) :-
    (   catch(json_parse(Resp, json(Pairs)), _, fail),
        memberchk(choices-[json(Choice)|_], Pairs),
        memberchk(finish_reason-Value, Choice),
        atom(Value)
    ->  Finish = Value
    ;   Finish = none
    ).

%% OpenCode names the session in its headers; Codex names it in
%% `session-id'. Both are what the thinking-mode memo is keyed by.
ep_session_id(Request, Session) :-
    ep_header(Request, 'x-opencode-session-id', '-', Session0),
    ep_header(Request, 'x-opencode-session', '-', Session1),
    ep_header(Request, 'x-session-id', '-', Session2),
    ep_header(Request, 'session-id', '-', Session3),
    (   Session0 \== '-' -> Session = Session0
    ;   Session1 \== '-' -> Session = Session1
    ;   Session2 \== '-' -> Session = Session2
    ;   Session = Session3
    ).

%% ---- the loop guard ----------------------------------------------------

ep_repeat_limit(Limit) :-
    ep_int('CODING_ENDPOINT_REPEAT_LIMIT', 16, Limit).

ep_loop_verdict(Messages, Verdict) :-
    ep_repeat_limit(Limit),
    (   Limit > 0,
        ep_tool_signatures(Messages, Signatures),
        ep_signature_counts(Signatures, Counts),
        member(Signature-Count, Counts),
        Count >= Limit
    ->  Verdict = repeat(Signature, Count, Limit)
    ;   Verdict = ok
    ).

ep_tool_signatures([], []).
ep_tool_signatures([json(Pairs)|Messages], Signatures) :-
    (   memberchk(tool_calls-Calls, Pairs),
        is_list(Calls)
    ->  ep_call_signatures(Calls, Here),
        ep_tool_signatures(Messages, Rest),
        append(Here, Rest, Signatures)
    ;   ep_tool_signatures(Messages, Signatures)
    ).

ep_call_signatures([], []).
ep_call_signatures([json(Pairs)|Calls], Signatures) :-
    (   ep_wait_call(Pairs)
    ->  ep_call_signatures(Calls, Signatures)
    ;   (   memberchk(function-json(Function), Pairs),
            memberchk(name-Name, Function),
            memberchk(arguments-Arguments, Function)
        ->  ep_tool_signature(Name, Arguments, Signature)
        ;   Signature = unknown
        ),
        ep_call_signatures(Calls, Rest),
        Signatures = [Signature|Rest]
    ).

%% Codex polls a running PTY with write_stdin and empty chars; a long
%% build or test run legitimately makes many such calls, and the session
%% id and timeouts normalise to one signature. Waiting is not a loop.
ep_wait_call(Pairs) :-
    memberchk(function-json(Function), Pairs),
    memberchk(name-write_stdin, Function),
    memberchk(arguments-Arguments, Function),
    catch(ep_tool_arguments(Arguments, json(ArgumentPairs)), _, fail),
    memberchk(chars-Chars, ArgumentPairs),
    Chars == ''.

ep_tool_signature(Name, Arguments, Signature) :-
    (   catch(ep_tool_arguments(Arguments, Value), _, fail)
    ->  true
    ;   Value = none
    ),
    (   Name == shell,
        Value = json(ArgumentPairs),
        memberchk(command-Command, ArgumentPairs)
    ->  Key0 = Command
    ;   Value = json(ArgumentPairs),
        memberchk(path-Path, ArgumentPairs)
    ->  ep_path_key(ArgumentPairs, Path, Key0)
    ;   atom(Arguments)
    ->  Key0 = Arguments
    ;   Key0 = none
    ),
    ep_signature_atom(Key0, Key),
    atomic_list_concat([Name, ':', Key], Signature).

%% A tool whose only argument is the path is keyed by that path. A tool
%% that writes, edits or reads a named part of a file carries its other
%% arguments in the key too: eighteen edits of one file, each a different
%% hunk, are eighteen signatures, and the same edit twice is one. Without
%% this, a session that legitimately edits one file many times is stopped.
ep_path_key([path-_], Path, Path) :-
    !.
ep_path_key(ArgumentPairs, Path, Key) :-
    ep_value_digest(json(ArgumentPairs), Digest),
    format(atom(Key), '~w#~w', [Path, Digest]).

%% A 32-bit FNV-1a digest of a value's text, as seven letters. Letters,
%% not digits: the signature's digit normalisation would fold two decimal
%% digests to one '#'. It keeps the signature short; two values that meet
%% here are the same edit, which is what the guard is counting.
ep_value_digest(Value, Digest) :-
    (   atom(Value)
    ->  atom_codes(Value, Codes)
    ;   string(Value)
    ->  string_codes(Value, Codes)
    ;   number(Value)
    ->  format(atom(Text), '~w', [Value]),
        atom_codes(Text, Codes)
    ;   format(atom(Text), '~q', [Value]),
        atom_codes(Text, Codes)
    ),
    ep_codes_digest(Codes, 2166136261, Hash),
    ep_digest_letters(7, Hash, Letters),
    atom_codes(Digest, Letters).

ep_codes_digest([], Hash, Hash).
ep_codes_digest([Code|Codes], Hash0, Hash) :-
    Mixed is Hash0 xor Code,
    Hash1 is (Mixed * 16777619) mod 4294967296,
    ep_codes_digest(Codes, Hash1, Hash).

ep_digest_letters(0, _, []).
ep_digest_letters(N, Hash, [Letter|Letters]) :-
    N > 0,
    Digit is Hash mod 26,
    Letter is 97 + Digit,
    Next is Hash div 26,
    N1 is N - 1,
    ep_digest_letters(N1, Next, Letters).

ep_tool_arguments(Value, Value) :-
    Value = json(_),
    !.
ep_tool_arguments(Arguments, Value) :-
    catch(json_parse(Arguments, Value), _, fail).

ep_signature_atom(Value, Atom) :-
    (   atom(Value)
    ->  Text = Value
    ;   string(Value)
    ->  atom_string(Text, Value)
    ;   number(Value)
    ->  format(atom(Text), '~w', [Value])
    ;   format(atom(Text), '~q', [Value])
    ),
    downcase_atom(Text, Lower),
    atom_codes(Lower, Codes),
    ep_digits_normal(Codes, Normal),
    atom_codes(Atom, Normal).

ep_digits_normal([], []).
ep_digits_normal([C|Codes], Out) :-
    (   C >= 0'0,
        C =< 0'9
    ->  Out = [0'#|Rest],
        ep_digits_skip(Codes, Rest)
    ;   Out = [C|Rest],
        ep_digits_normal(Codes, Rest)
    ).

ep_digits_skip([C|Codes], Out) :-
    C >= 0'0,
    C =< 0'9,
    !,
    ep_digits_skip(Codes, Out).
ep_digits_skip(Codes, Codes).

ep_signature_counts([], []).
ep_signature_counts([Signature|Signatures], Counts) :-
    ep_signature_counts(Signatures, Rest),
    ep_signature_bump(Signature, Rest, Counts).

ep_signature_bump(Signature, [], [Signature-1]).
ep_signature_bump(Signature, [Signature-N|Rest], [Signature-N1|Rest]) :-
    !,
    N1 is N + 1.
ep_signature_bump(Signature, [Other|Rest], [Other|Out]) :-
    ep_signature_bump(Signature, Rest, Out).

%% ---- the chat route ----------------------------------------------------

ep_chat(Request, Reply) :-
    nb_setval('$ep_continued', 0),
    get_time(Start),
    (   \+ ep_token_ok(Request)
    ->  ep_error_reply(Request, 401,
                       'Authorization: Bearer TOKEN is required', Reply)
    ;   Request = request(_, _, _, _, _, BodyCodes),
        ignore(catch(ep_dump_request(BodyCodes), _, true)),
        (   catch(( ep_body_json_codes(BodyCodes, SafeCodes),
                    json_parse(SafeCodes, Body) ), _, fail)
        ->  ep_chat_body(Request, Body, Start, Reply)
        ;   ep_error_reply(Request, 400, 'the body is not JSON', Reply)
        )
    ).

%% (2.93.0) CODING_ENDPOINT_DUMP=DIR keeps each request's body as the
%% agent sent it, DIR/request-N.json, N counted from the files there: what
%% a request holds (the system prompt, the tools, the history) is read
%% from them, as the trace keeps only the counts.
ep_dump_request(Codes) :-
    ep_env('CODING_ENDPOINT_DUMP', '', Dir),
    Dir \== '',
    catch(make_directory(Dir), _, true),
    ep_dump_next(Dir, 1, File),
    setup_call_cleanup(open(File, write, S, [encoding(utf8)]),
                       format(S, "~s", [Codes]),
                       close(S)).

ep_dump_next(Dir, N, File) :-
    format(atom(F), '~w/request-~w.json', [Dir, N]),
    (   exists_file(F)
    ->  N1 is N + 1, ep_dump_next(Dir, N1, File)
    ;   File = F
    ).

%% JSON lets a string hold \u0000, and cocolog's json_parse stops at it:
%% a tool that prints binary puts thousands of them into the next request,
%% and the whole body used to be refused. The escape becomes �, the
%% replacement character, so the document still parses and the tool's
%% text stays where it was. Only the escape is touched: an escaped
%% backslash before the letters u0000 is source text, and goes on as it
%% came. A raw NUL byte is not JSON and is still refused.
ep_body_json_codes([], []).
ep_body_json_codes([92, 92 | Codes], [92, 92 | Out]) :-
    !,
    ep_body_json_codes(Codes, Out).
ep_body_json_codes([92, 117, 48, 48, 48, 48 | Codes],
                   [92, 117, 70, 70, 70, 68 | Out]) :-
    !,
    ep_body_json_codes(Codes, Out).
ep_body_json_codes([C|Codes], [C|Out]) :-
    ep_body_json_codes(Codes, Out).

%% A loop guard. OpenCode sends the session's whole tool history, so the
%% endpoint can see the same shell command (or file access) requested again
%% and again. Digits are normalised, so names848.pl and names855.pl are one
%% signature. At the limit the request is refused before the model is paid
%% for another turn.
ep_chat_body(Request, BodyS, Start, Reply) :-
    %% (2.100.0) the status lines are the user's, not the model's (status.pl)
    ( catch(ep_status_strip(BodyS, Body0), _, fail) -> Body = Body0 ; Body = BodyS ),
    ep_ir_stats_reset,
    ep_cache_writes_reset,
    ep_live_trace_begin,
    nb_setval('$ep_derived', 0),
    nb_setval('$ep_review_ended', false),
    ep_claims_reset,
    (   ep_messages(Body, Messages),
        \+ ep_compaction_request(Messages),
        ep_loop_verdict(Messages, repeat(Signature, Count, Limit))
    ->  format(atom(Message),
               'loop guard: the same tool call was repeated ~w times (limit ~w): ~s. Stop repeating it and summarize what you found.',
               [Count, Limit, Signature]),
        ep_error_reply(Request, 409, Message, Reply)
    ;   ep_chat_body_1(Request, Body, Start, Reply)
    ).

%% On the Messages wire a tool's answer names its call, or nobody can be asked.
ep_bad_message(Messages, Why) :-
    ep_backend_mode(anthropic),
    nth1(N, Messages, json(Pairs)), memberchk(role-tool, Pairs),
    \+ ( memberchk(tool_call_id-Id, Pairs), ( atom(Id) ; string(Id) ), Id \== '' ), !,
    format(atom(Why), 'message ~d is the answer of a tool and has no tool_call_id', [N]).

ep_chat_body_1(Request, Body, Start, Reply) :-
    (   ep_json_get(Body, model, Model0),
        ep_alias(Model0, Alias),
        ep_messages(Body, Messages),
        \+ ep_bad_message(Messages, _)
    ->  (   ep_request_guide(Alias, Messages, Guide0)
        ->  (   ep_title_request(Messages)
            ->  Title = true
            ;   Title = false
            ),
            %% (2.92.0) a title or a summary: no check on the reply
            (   Title == false,
                ep_compaction_request(Messages)
            ->  Aside = true,
                TraceMode = compaction
            ;   Aside = Title,
                TraceMode = Mode
            ),
            ep_reasoning_setting(Request, Model0, Setting),
            ep_mode(Title, Setting, Mode),
            ep_note(Alias, Mode, Title, Messages, Messages0, N, Derived),
            nb_setval('$ep_derived', Derived),
            TermCount = 0,
            ep_backend_model(Alias, BackendModel),
            (   Title == true
            ->  Body1 = Body
            ;   %% (2.73.0) the work as a project: PMBOK's five process groups
                ep_frame_guide(Guide0, Guide1),
                %% (2.93.0) fewer replies, and the instruction files as
                %% CODING_ENDPOINT_INSTRUCTIONS says (economy.pl)
                ep_economy_guide(Guide1, Guide2a),
                %% (2.99.0) how long the last calls took, and the times
                %% measured here (times.pl)
                ( Aside == false -> ignore(catch(ep_status_request(Request, Body), _, true)), ignore(catch((ep_session_id(Request, TSession), ep_time_results(TSession, Messages)), _, true)) ; true ),
                ep_time_guide(Request, Body, Guide2a, Guide2),
                ep_instructions(Messages0, Messages0i),
                %% (2.94.0) the look-ahead's notes after their tool results
                %% (2.101.0) what a review found, and what to do with it
                ep_review_told(Messages0i, Messages0r),
                ep_lookahead(Request, Messages0r, Messages0a),
                ep_add_guide(Messages0a, Guide2, Messages1),
                ep_chat_restore(Request, Messages1, Messages2),
                ep_json_set(Body, messages, Messages2, Body1)
            ),
            %% (2.97.0) the repository as the user's turn begins (work.pl)
            ( Aside == false -> ignore(catch(ep_work_begin(Request, Body1), _, true)), ignore(catch(ep_review_note(Request, Body), _, true)) ; true ),
            %% (2.98.0) the reads that kept the session's cache end here
            ignore(catch(ep_keep_begin(Request, Aside), _, true)),
            (   ep_json_get(Body1, stream, Stream0)
            ->  true
            ;   Stream0 = @(true)
            ),
            (   Stream0 == @(true) -> Stream = true ; Stream = false ),
            (   ep_json_get(Body1, tools, Tools), is_list(Tools)
            ->  length(Tools, ToolCount)
            ;   ToolCount = 0
            ),
            length(Messages, MessageCount),
            ep_cors(Request, Cors),
            (   Title == true, \+ ep_title_model
            ->  %% (2.93.0) a title made by rule: no backend call
                Status0 = 200,
                ep_title_reply(Messages, Resp0)
            ;   %% (2.101.0) a review with nothing left to mend ends the turn
                %% with the agent's own reply (review_turn.pl)
                Aside == false, catch(ep_review_result(Body1, Review), _, fail)
            ->  nb_setval('$ep_review_ended', true),
                Status0 = 200,
                ep_review_end(Review, Alias, Resp0)
            ;   catch(ep_forward(Body1, Alias, Status0, Resp0), Error,
                      ( Status0 = 502,
                        format(atom(Message), 'backend failed: ~q', [Error]),
                        json_codes(json([error-json([message-Message])]), Resp0) ))
            ->  true
            ;   Status0 = 502,
                json_codes(json([error-json([message-'backend failed'])]), Resp0)
            ),
            Status = Status0,
            ep_continue_reply(Body1, Alias, Aside, ToolCount, Status0, Resp0,
                              RespN),
            %% (2.97.0) a reply that ends a turn of work with nothing done
            %% (work.pl)
            %% (2.101.0) but first a reply that ends a turn with a change is
            %% reviewed: its end is the review's call (review_turn.pl)
            (   Aside == false, \+ nb_getval('$ep_review_ended', true),
                catch(ep_review_ask(Request, Body1, ToolCount, Status0, RespN, RespV0), _, fail)
            ->  RespV = RespV0 ; RespV = RespN ),
            ep_work_reply(Request, Body1, Alias, Aside, ToolCount, Status0, RespV, RespK),
            %% a reply that ends the turn of a task that names no
            %% function: the reasoner runs the claims (claims.pl)
            ep_claims_reply(Request, Body1, Alias, Aside, Mode, Derived,
                            ToolCount, Status0, RespK, RespC),
            %% (2.85.0) a reply that ends the turn: the repository's
            %% closing rules the change has not met (closing.pl)
            ep_closing_reply(Request, Body1, Alias, Aside, ToolCount, Status0, RespC, RespL),
            %% (2.99.0) each shell call with its timeout (times.pl)
            ( Aside == false, Status0 =:= 200, catch((ep_session_id(Request, TSession), ep_time_reply(TSession, Body1, RespL, RespT)), _, fail) -> Resp = RespT ; Resp = RespL ),
            %% (2.98.0) a tool call goes out: the cache is kept while it runs
            ignore(catch(ep_keep_start(Request, Status0, Resp), _, true)),
            %% (2.70.2) a reply the endpoint asked for again (a continuation,
            %% the claims' note) was made in another conversation
            %% (2.99.0) but one whose calls only took their timeouts was not:
            %% a thinking block binds what stands before it
            ignore(ep_thinking_unkeep(Resp0, RespL)),
            ignore(( ep_instructions_whole(Messages), ep_thinking_drop(Resp) )),
            %% (2.100.0) what was done and what comes next, for the user
            (   Aside == false, Status =:= 200, ToolCount > 0,
                catch(ep_status_reply(Request, Body1, Resp, RespS0), _, fail)
            ->  RespS = RespS0
            ;   RespS = Resp
            ),
            (   Status =:= 200, Stream == true
            ->  (   catch(ep_sse(RespS, Alias, Sse), _, fail)
                ->  append(Cors, ['Content-Type'-'text/event-stream',
                                  'Cache-Control'-'no-cache',
                                  'X-Accel-Buffering'-'no'], Headers),
                    Reply = reply(200, Headers, Sse)
                ;   ep_error_reply(Request, 502,
                                   'the backend reply could not be read as SSE',
                                   Reply)
                )
            ;   Status =:= 200, \+ ep_reply_read(RespS)
            ->  ep_error_reply(Request, 502, 'the backend reply could not be read', Reply)
            ;   append(Cors, ['Content-Type'-'application/json'], Headers),
                Reply = reply(Status, Headers, RespS)
            ),
            Reply = reply(Sent, _, _),
            ep_usage(Resp, Usage),
            ep_reply_finish(Resp, Finish),
            %% (2.69.2) a reply with no choice (a backend's error) leaves
            %% nothing to remember: through 2.69.1 the memo failed on it,
            %% the page with it, and the client was told 405
            ignore(ep_chat_memo(Request, Resp)),
            ep_continued(Continued),
            ep_sent_effort(Body1, BackendModel, Effort),
            ep_trace(Request, Start, Alias, BackendModel, Effort, TraceMode,
                     N, TermCount, Stream, MessageCount, ToolCount, Sent,
                     Finish, Usage, Continued)
        ;   ep_error_reply(Request, 500,
                           'the language guide is missing', Reply)
        )
    ;   ep_messages(Body, Messages1), ep_bad_message(Messages1, Bad)
    ->  ep_error_reply(Request, 400, Bad, Reply)
    ;   ep_json_get(Body, model, Model1), atom(Model1), \+ ep_alias(Model1, _)
    ->  format(atom(Why), 'unknown model ~w: c, cocolog, python or auto', [Model1]),
        ep_error_reply(Request, 400, Why, Reply)
    ;   ep_error_reply(Request, 400,
                       'model and messages are required', Reply)
    ).

%% ---- a reply that stops at a preamble --------------------------------
%%
%% Codex ends its turn when a reply carries no function call. A model
%% that writes "I'm running the gate now" and stops therefore leaves the
%% work undone, and the user has to prompt it again. When a reply with no
%% tool call ends on an announcement of the next action, the endpoint
%% puts that reply in the history, adds a nudge and asks the backend
%% once more; the reply with the tool call is the one returned. The
%% extra calls are capped, and the guard can be switched off.

ep_continue_reply(Body, Alias, Title, ToolCount, Status0, Resp0, Resp) :-
    (   Status0 =:= 200,
        Title == false,
        ToolCount > 0,
        ep_continue_on,
        ep_continue_limit(Limit),
        Limit > 0,
        catch(ep_continue_loop(Body, Alias, Limit, Resp0, Resp, Count), _, fail)
    ->  ep_continued_add(Count)
    ;   Resp = Resp0
    ).

ep_continue_on :-
    ep_env('CODING_ENDPOINT_CONTINUE', on, Value),
    downcase_atom(Value, Lower),
    Lower \== off,
    Lower \== '0',
    Lower \== false.

ep_continue_limit(Limit) :-
    ep_int('CODING_ENDPOINT_CONTINUE_LIMIT', 2, Limit).

ep_continue_loop(Body, Alias, Limit, Resp0, Resp, Count) :-
    (   Limit > 0,
        ep_reply_dangles(Resp0)
    ->  ep_continue_messages(Body, Resp0, Body1),
        ep_forward(Body1, Alias, Status1, Resp1),
        (   Status1 =:= 200
        ->  ep_usage(Resp0, Usage0),
            ep_usage(Resp1, Usage1),
            ep_usage_add(Usage0, Usage1, Usage),
            ep_reply_usage(Resp1, Usage, Resp1a),
            ep_merge_continuation(Resp0, Resp1a, Resp1b),
            Limit1 is Limit - 1,
            ep_continue_loop(Body1, Alias, Limit1, Resp1b, Resp, Count1),
            Count is Count1 + 1
        ;   Resp = Resp0,
            Count = 1
        )
    ;   Resp = Resp0,
        Count = 0
    ).

%% The assistant's own message and the nudge: the backend sees what it
%% said and is told either that the message was cut off or that the
%% action it announced has not happened.
ep_continue_messages(Body, Resp, Body1) :-
    catch(json_parse(Resp, json(Pairs)), _, fail),
    memberchk(choices-[json(Choice)|_], Pairs),
    memberchk(message-Message, Choice),
    ep_json_get(Body, messages, Messages),
    ep_continue_nudge(Choice, Message, Nudge),
    append(Messages, [Message, json([role-user, content-Nudge])], Messages1),
    ep_json_set(Body, messages, Messages1, Body1).

ep_continue_nudge(Choice, Message, Nudge) :-
    (   Message = json(Pairs),
        memberchk(content-Content, Pairs)
    ->  true
    ;   Content = ''
    ),
    (   ep_reply_truncated(Choice, Content)
    ->  Nudge = 'Your last message was cut off before it finished. Continue it from the exact point where it stopped, without repeating what is already written; when the analysis allows, make the next tool call. If the task is actually complete, give the final answer.'
    ;   Nudge = 'Your last message announced the next action but made no tool call, so the turn ended before the work. Continue the task now: make the tool call that performs the next step. Do not end your turn with a plan, a preamble or a progress note. If the task is actually complete, give the final answer.'
    ).

%% A reply is continued when it was cut before it finished — the token
%% limit, or a last word that stops in the middle ("... is not y") — or
%% when its last sentence announces the next action.
ep_reply_dangles(Resp) :-
    catch(json_parse(Resp, json(Pairs)), _, fail),
    memberchk(choices-[json(Choice)|_], Pairs),
    memberchk(message-json(Message), Choice),
    (   memberchk(tool_calls-Calls, Message),
        is_list(Calls),
        Calls \== []
    ->  fail
    ;   true
    ),
    (   memberchk(content-Content, Message)
    ->  true
    ;   Content = ''
    ),
    (   ep_reply_truncated(Choice, Content)
    ->  true
    ;   (   memberchk(finish_reason-Finish, Choice)
        ->  Finish == stop
        ;   true
        ),
        ep_text_dangles(Content)
    ).

%% "length" is the backend saying the token limit cut the reply. A reply
%% that ends on a single letter other than "a" or "i" stopped in the
%% middle of a word: "The exact line is not y" was "not yet".
ep_reply_truncated(Choice, Content) :-
    (   memberchk(finish_reason-Finish, Choice),
        Finish == length
    ->  true
    ;   ep_mid_word(Content)
    ).

ep_mid_word(Text) :-
    atom(Text),
    atom_length(Text, Length),
    Length > 1,
    atom_codes(Text, Codes),
    reverse(Codes, Back),
    ep_first_nonspace(Back, Start),
    %% (2.97.0) the letters first, then the test that there is one: asked
    %% for [L] the walk stopped at the last letter of ANY word, and every
    %% reply that ended on a word with no stop after it was asked again
    ep_letters_prefix(Start, Letters, _),
    Letters = [L],
    \+ ep_single_word_end(L).

ep_letters_prefix([C|Codes], [C|Out], Rest) :-
    ep_ascii_letter(C),
    !,
    ep_letters_prefix(Codes, Out, Rest).
ep_letters_prefix(Codes, [], Codes).

ep_ascii_letter(C) :-
    C >= 65,
    C =< 90,
    !.
ep_ascii_letter(C) :-
    C >= 97,
    C =< 122.

ep_single_word_end(97).
ep_single_word_end(65).
ep_single_word_end(105).
ep_single_word_end(73).

%% The LAST sentence is inspected, with curly apostrophes folded to
%% straight ones, and the two last sentences for a reply that announces
%% an action and then explains it ("... let me look at X. That affects
%% ..."). A phrase that announces an action in an earlier sentence and a
%% final answer after it are not a dangling preamble.
ep_text_dangles(Text) :-
    atom(Text),
    Text \== '',
    ep_straight_apostrophes(Text, Flat),
    downcase_atom(Flat, Lower),
    atom_codes(Lower, Codes),
    ep_last_sentence_codes(Codes, SentenceCodes),
    ep_last_clause_codes(Codes, ClauseCodes),
    atom_codes(LastSentence, SentenceCodes),
    atom_codes(LastClause, ClauseCodes),
    (   ep_dangle_subject_phrase(LastSentence, _Before)
    ->  true
    ;   ep_heading_gerund(LastSentence)
    ->  true
    ;   ep_wh_fragment(LastSentence)
    ->  true
    ;   ep_sequence_fragment(LastSentence)
    ->  true
    ;   ep_colon_fragment(LastSentence)
    ->  true
    ;   ep_pending_announcement(Flat)
    ->  true
    ;   ep_sentence_gerund(LastClause, After),
        ep_without_relative(After, Main),
        ep_no_finite_verb(Main)
    ).

%% A subject announcement is looked for in the last sentence, so "Let me
%% simplify: drop ..." keeps its head across the colon. A gerund is looked
%% for at the head of the last clause, so "The AST is right; comparing
%% ..." is read from after the semicolon. Both stop at periods,
%% exclamation marks, question marks and newlines; only a clause also
%% stops at a semicolon or colon.
ep_last_sentence_codes(Codes, Last) :-
    reverse(Codes, Back),
    ep_after_last_break(Back, sentence, [], Last).

ep_last_clause_codes(Codes, Last) :-
    reverse(Codes, Back),
    ep_after_last_break(Back, clause, [], Last).

ep_after_last_break([P|_], _, Acc, Acc) :-
    P =:= 10,
    !.
ep_after_last_break([Space, P|_], Kind, Acc, Acc) :-
    ep_space(Space),
    ep_break_term(Kind, P),
    !.
ep_after_last_break([C|Rest], Kind, Acc, Out) :-
    ep_after_last_break(Rest, Kind, [C|Acc], Out).
ep_after_last_break([], _, Acc, Acc).

ep_break_term(sentence, 46).
ep_break_term(sentence, 33).
ep_break_term(sentence, 63).
ep_break_term(clause, 46).
ep_break_term(clause, 33).
ep_break_term(clause, 63).
ep_break_term(clause, 59).
ep_break_term(clause, 58).

ep_straight_apostrophes(Text, Flat) :-
    atom_codes('’', [Curly]),
    atom_codes(Text, Codes),
    ep_straight_codes(Codes, Curly, FlatCodes),
    atom_codes(Flat, FlatCodes).

ep_straight_codes([], _, []).
ep_straight_codes([Curly|Codes], Curly, [39|Out]) :-
    !,
    ep_straight_codes(Codes, Curly, Out).
ep_straight_codes([C|Codes], Curly, [C|Out]) :-
    ep_straight_codes(Codes, Curly, Out).

ep_sentence_start(_, 0) :- !.
ep_sentence_start(Text, Before) :-
    Before > 0,
    sub_atom(Text, 0, Before, _, Prefix),
    atom_codes(Prefix, Codes),
    reverse(Codes, Back),
    (   ep_first_nonspace(Back, [C|_])
    ->  ( ep_sentence_mark(C)
        ; C =:= 44                 % a comma: the main clause after a front
        ; ep_last_word(Prefix, Word),
          ep_clause_word(Word)
        )
    ;   true
    ).

%% "..., so I'm narrowing" is a clause after a conjunction, not a new
%% sentence, and the conjunction carries the announcement. A comma opens
%% a main clause too: "Since make modules is a tracked build target,
%% I'll use it."
ep_last_word(Text, Word) :-
    atom_codes(Text, Codes),
    reverse(Codes, Back),
    (   ep_first_nonspace(Back, NonSpace)
    ->  ep_take_word(NonSpace, WordCodes),
        reverse(WordCodes, Forward),
        atom_codes(Word, Forward)
    ;   Word = ''
    ).

ep_take_word([C|Codes], [C|Out]) :-
    \+ ep_space(C),
    !,
    ep_take_word(Codes, Out).
ep_take_word(_, []).

ep_space(32).
ep_space(9).
ep_space(10).
ep_space(13).

ep_clause_word(so).
ep_clause_word(and).
ep_clause_word(but).
ep_clause_word(then).
ep_clause_word(thus).
ep_clause_word(therefore).
ep_clause_word(because).
ep_clause_word(which).
ep_clause_word(while).
ep_clause_word(yet).

ep_first_nonspace([C|Codes], Out) :-
    (   C =:= 32
    ;   C =:= 9
    ;   C =:= 10
    ;   C =:= 13
    ),
    !,
    ep_first_nonspace(Codes, Out).
ep_first_nonspace(Codes, Codes).

ep_sentence_mark(C) :-
    memberchk(C, [46, 33, 63, 58, 59, 34, 39, 45, 42, 35, 40, 91, 10]).

%% The announcements seen in Codex turns: a subject and the action it is
%% about to take, and a bare gerund at the head of a sentence. A gerund
%% sentence with a finite verb is a statement ("Testing shows ..."), not
%% an announcement.
ep_dangle_subject_phrase(Text, Before) :-
    ep_dangle_subject(Subject, Kind),
    atomic_list_concat([Subject, ' '], Prefix),
    sub_atom(Text, Before, Length, _, Prefix),
    ep_sentence_start(Text, Before),
    End is Before + Length,
    sub_atom(Text, End, _, 0, Rest),
    ep_dangle_action(Kind, Rest).

%% "Now the report page drawing: ..." announces the next piece of work
%% as a heading, with no subject pronoun. The last word before the colon
%% is a gerund.
ep_heading_gerund(Text) :-
    ep_first_word(Text, now, Rest),
    ep_first_word(Rest, the, _),
    atom_codes(Text, Codes),
    (   append(BeforeColon, [58|_], Codes)
    ->  atom_codes(BeforeAtom, BeforeColon),
        ep_last_word(BeforeAtom, Word),
        ep_gerund_action(Word, '')
    ;   fail
    ).

%% "First, what a systemd unit sees of PATH." is a wh-clause with no
%% main verb: a heading for the next look, not a final answer. A sentence
%% whose wh-clause is the subject of a finite verb ("What matters is the
%% result") is a statement.
ep_wh_fragment(Text) :-
    ep_first_word(Text, Word, Rest),
    (   ep_wh_word(Word)
    ->  After = Rest
    ;   ep_sequence_word(Word)
    ->  ep_first_word(Rest, Word1, Rest1),
        ep_wh_word(Word1),
        After = Rest1
    ;   fail
    ),
    ep_no_finite_verb(After).

ep_wh_word(what).
ep_wh_word(which).
ep_wh_word(how).
ep_wh_word(why).
ep_wh_word(where).
ep_wh_word(when).
ep_wh_word(who).
ep_wh_word(whom).
ep_wh_word(whose).
ep_wh_word(whether).

ep_sequence_word(first).
ep_sequence_word(second).
ep_sequence_word(third).
ep_sequence_word(next).
ep_sequence_word(then).
ep_sequence_word(now).
ep_sequence_word(finally).
ep_sequence_word(also).

%% "First, the tool's options." is a bare noun phrase after a sequence
%% word, the heading of the next look. A sentence with a finite verb
%% ("First, the results are good") is a statement.
ep_sequence_fragment(Text) :-
    ep_first_word(Text, Word, Rest),
    ep_sequence_word(Word),
    ep_no_finite_verb(Rest).

%% A sentence that ends on a colon, with no finite verb, is a heading
%% whose body never came: "One more probe to confirm the message text:".
%% "The answer is:" keeps its finite verb and stays a statement.
ep_colon_fragment(Text) :-
    atom_codes(Text, Codes),
    reverse(Codes, Back),
    ep_first_nonspace(Back, [58|_]),
    ep_no_finite_verb(Text).

%% A reply that announces an action and then explains why it matters
%% stops mid-work as surely as one that ends on the announcement itself:
%% "While that runs, let me look at GitHub Actions ... . That affects any
%% fix I deploy." The last two sentences are asked: an announcement in
%% the one before, and neither an announcement nor a question in the
%% last (a question waits for the user, which is a legitimate stop).
ep_pending_announcement(Text) :-
    atom_codes(Text, Codes),
    ep_last_two_sentences_codes(Codes, PenultCodes, LastCodes),
    PenultCodes \== [],
    atom_codes(Penult, PenultCodes),
    atom_codes(Last, LastCodes),
    ep_announcement_in(Penult),
    \+ ep_announcement_in(Last),
    \+ ep_question_last(Last).

%% The last sentence and the one before it: ep_last_sentence_codes stops
%% at the last break, this walks on to the break before it.
ep_last_two_sentences_codes(Codes, Penult, Last) :-
    reverse(Codes, Back),
    ep_sentence_back(Back, [], Last, Rest),
    Rest \== [],
    ep_sentence_back(Rest, [], Penult, _).

ep_sentence_back([P|Rest], Acc, Acc, Rest) :-
    P =:= 10,
    !.
ep_sentence_back([Space, P|Rest], Acc, Acc, Rest) :-
    ep_space(Space),
    ep_break_term(sentence, P),
    !.
ep_sentence_back([C|Rest], Acc, Out, Tail) :-
    ep_sentence_back(Rest, [C|Acc], Out, Tail).
ep_sentence_back([], Acc, Acc, []).

%% "Let me look at", "I'll check", "I need to run": the announcement can
%% stand anywhere in the sentence ("While that runs, let me look at ...").
ep_announcement_in(Text) :-
    downcase_atom(Text, Lower),
    ep_announcement_phrase(Phrase),
    sub_atom(Lower, Before, Length, After, Phrase),
    Pos is Before + Length,
    sub_atom(Lower, Pos, After, 0, Rest),
    ep_bare_action(Rest),
    !.

ep_announcement_phrase('let me ').
ep_announcement_phrase('let\'s ').
ep_announcement_phrase('i\'ll ').
ep_announcement_phrase('i will ').
ep_announcement_phrase('i need to ').
ep_announcement_phrase('i have to ').
ep_announcement_phrase('i should ').
ep_announcement_phrase('i\'m going to ').
ep_announcement_phrase('i\'m about to ').

ep_question_last(Text) :-
    atom_codes(Text, Codes),
    reverse(Codes, Back),
    ep_first_nonspace(Back, [63|_]).


ep_dangle_action(gerund, Rest) :-
    ep_first_word(Rest, Word, Rest1),
    (   ep_bare_leading_adverb(Word)
    ->  ep_first_word(Rest1, Word1, Rest2),
        ep_gerund_action(Word1, Rest2)
    ;   ep_gerund_action(Word, Rest1)
    ).
ep_dangle_action(bare, Rest) :-
    ep_bare_action(Rest).

%% After "I'll", "Let me", "I need to", any word but a closing one is an
%% action: revert, rewrite, tweak, sanity-check, ... The stop list keeps
%% offers and explanations from being read as work. An adverb before the
%% verb is stepped over: "I'll just explain" is still an explanation.
ep_bare_action(Rest) :-
    ep_first_word(Rest, Word, Rest1),
    (   ep_bare_leading_adverb(Word)
    ->  ep_bare_action(Rest1)
    ;   ep_action_word(Word, Rest1)
    ).

ep_bare_leading_adverb(just).
ep_bare_leading_adverb(now).
ep_bare_leading_adverb(next).
ep_bare_leading_adverb(then).
ep_bare_leading_adverb(first).
ep_bare_leading_adverb(also).
ep_bare_leading_adverb(simply).
ep_bare_leading_adverb(only).
ep_bare_leading_adverb(quickly).
ep_bare_leading_adverb(briefly).
ep_bare_leading_adverb(immediately).
ep_bare_leading_adverb(still).

%% "Let me confirm the rendering failure" is work; "Let me confirm that
%% ..." explains what was already found.
ep_action_word(confirm, Rest) :-
    !,
    \+ ep_rest_empty(Rest),
    \+ ep_rest_begins(Rest, that),
    \+ ep_rest_begins(Rest, this).
ep_action_word(Word, Rest) :-
    (   ep_closing_word(Word)
    ->  \+ ep_closing_rest(Word, Rest)
    ;   \+ ep_nonaction_word(Word)
    ).

%% A closing word closes only with a closing rest: "finish" and "stop
%% here" end the turn, "finish the code" and "stop the server" are work.
ep_closing_word(wait).
ep_closing_word(finish).
ep_closing_word(stop).
ep_closing_word(close).
ep_closing_word(end).
ep_closing_word(leave).
ep_closing_word(wrap).

ep_closing_rest(wait, Rest) :-
    (   ep_rest_empty(Rest)
    ;   ep_rest_begins(Rest, here)
    ;   ep_rest_begins(Rest, 'for your')
    ;   ep_rest_begins(Rest, 'for input')
    ;   ep_rest_begins(Rest, 'for instructions')
    ;   ep_rest_begins(Rest, 'for a response')
    ).
ep_closing_rest(Word, Rest) :-
    memberchk(Word, [finish, stop, close, end, wrap]),
    (   ep_rest_empty(Rest)
    ;   ep_rest_begins(Rest, here)
    ;   ep_rest_begins(Rest, 'for now')
    ;   ep_rest_begins(Rest, up)
    ).
ep_closing_rest(leave, Rest) :-
    (   ep_rest_empty(Rest)
    ;   ep_rest_begins(Rest, 'the rest')
    ;   ep_rest_begins(Rest, 'the remaining')
    ;   ep_rest_begins(Rest, 'the decision')
    ;   ep_rest_begins(Rest, it)
    ;   ep_rest_begins(Rest, that)
    ;   ep_rest_begins(Rest, you)
    ;   ep_rest_begins(Rest, here)
    ).

ep_rest_empty(Rest) :-
    atom_codes(Rest, Codes),
    ep_skip_nonletter(Codes, []).

ep_rest_begins(Rest, Phrase) :-
    atom_codes(Rest, Codes),
    ep_skip_nonletter(Codes, Codes1),
    atom_codes(Flat, Codes1),
    sub_atom(Flat, 0, _, _, Phrase).

ep_sentence_gerund(Text, After) :-
    ep_first_word(Text, Word, Rest),
    (   ep_leading_adverb(Word)
    ->  ep_first_word(Rest, Word1, After),
        ep_gerund_action(Word1, After)
    ;   ep_gerund_action(Word, Rest),
        After = Rest
    ).

%% A finite verb inside a subordinate clause ("..., which would confirm
%% it", "..., since the job must inherit the token") makes a gerund
%% sentence no statement, so the clause from a comma and its opener on is
%% left out of the finite-verb test. "Comparing the paths shows the
%% difference, which would confirm it" keeps its finite verb before the
%% relative clause.
ep_without_relative(Text, Main) :-
    atom_codes(Text, Codes),
    (   ep_relative_at(Codes, Before)
    ->  atom_codes(Main, Before)
    ;   Main = Text
    ).

ep_relative_at(Codes, Before) :-
    append(Before, [44, 32|Rest], Codes),
    (   append("which", _, Rest)
    ;   append("whom", _, Rest)
    ;   append("whose", _, Rest)
    ;   append("who", _, Rest)
    ;   append("where", _, Rest)
    ;   ep_reason_rest(Rest)
    ),
    !.

%% "..., since ..." and "..., because ..." open a reason clause after
%% the gerund's object: the sentence's main clause never came.
ep_reason_rest(Rest) :-
    (   append("since", Tail, Rest)
    ;   append("because", Tail, Rest)
    ),
    (   Tail = []
    ;   Tail = [C|_],
        \+ ep_letter(C)
    ).

ep_leading_adverb(now).
ep_leading_adverb(next).
ep_leading_adverb(then).
ep_leading_adverb(currently).
ep_leading_adverb(still).

%% The first word, skipping leading spaces and marks (**Comparing**).
ep_first_word(Text, Word, After) :-
    atom_codes(Text, Codes),
    ep_skip_nonletter(Codes, Codes1),
    ep_take_letters(Codes1, WordCodes, Rest),
    WordCodes \== [],
    atom_codes(Word, WordCodes),
    atom_codes(After, Rest).

ep_skip_nonletter([C|Codes], Rest) :-
    \+ ep_letter(C),
    !,
    ep_skip_nonletter(Codes, Rest).
ep_skip_nonletter(Codes, Codes).

%% A hyphen between two letters is part of the word: "re-reading" is one
%% gerund, not "re" and the rest.
ep_take_letters([45, C|Codes], [45|Word], Rest) :-
    ep_letter(C),
    !,
    ep_take_letters([C|Codes], Word, Rest).
ep_take_letters([C|Codes], [C|Word], Rest) :-
    ep_letter(C),
    !,
    ep_take_letters(Codes, Word, Rest).
ep_take_letters(Codes, [], Codes).

ep_letter(C) :-
    C >= 97,
    C =< 122.

%% A word in -ing heads a sentence: comparing, checking, desugaring,
%% investigating. A few nouns and prepositions that happen to end in
%% -ing are not actions. "Confirming on the published binary" announces
%% the check; "Confirming that ..." explains what is already known, as
%% "Let me confirm that" does.
ep_gerund_action(confirming, Rest) :-
    !,
    \+ ep_rest_begins(Rest, that),
    \+ ep_rest_begins(Rest, this),
    \+ ep_rest_begins(Rest, 'the fact').
ep_gerund_action(Word, Rest) :-
    ep_ing_base_word(Word),
    (   ep_ing_closing(Word)
    ->  \+ ep_ing_closing_rest(Word, Rest)
    ;   \+ ep_ing_nonaction(Word)
    ).

ep_ing_base_word(Word) :-
    atom_codes(Word, Codes),
    length(Codes, Length),
    Length >= 5,
    append(_, [105, 110, 103], Codes),
    \+ ep_ing_noun_stop(Word).

ep_ing_noun_stop(during).
ep_ing_noun_stop(something).
ep_ing_noun_stop(nothing).
ep_ing_noun_stop(anything).
ep_ing_noun_stop(everything).
ep_ing_noun_stop(thing).
ep_ing_noun_stop(things).
ep_ing_noun_stop(string).
ep_ing_noun_stop(strings).
ep_ing_noun_stop(spring).
ep_ing_noun_stop(king).
ep_ing_noun_stop(ring).
ep_ing_noun_stop(wing).
ep_ing_noun_stop(morning).
ep_ing_noun_stop(evening).

%% A gerund closing word closes with a closing rest, as its bare form
%% does: "Waiting for your input" ends, "Waiting for the rest" is work.
ep_ing_closing(waiting).
ep_ing_closing(finishing).
ep_ing_closing(stopping).
ep_ing_closing(closing).
ep_ing_closing(ending).
ep_ing_closing(leaving).
ep_ing_closing(wrapping).

ep_ing_closing_rest(waiting, Rest) :-
    (   ep_rest_begins(Rest, here)
    ;   ep_rest_begins(Rest, 'for your')
    ;   ep_rest_begins(Rest, 'for input')
    ;   ep_rest_begins(Rest, 'for instructions')
    ;   ep_rest_begins(Rest, 'for a response')
    ).
ep_ing_closing_rest(Word, Rest) :-
    memberchk(Word, [finishing, stopping, closing, ending, wrapping]),
    (   ep_rest_empty(Rest)
    ;   ep_rest_begins(Rest, here)
    ;   ep_rest_begins(Rest, 'for now')
    ;   ep_rest_begins(Rest, up)
    ).
ep_ing_closing_rest(leaving, Rest) :-
    (   ep_rest_empty(Rest)
    ;   ep_rest_begins(Rest, 'the rest')
    ;   ep_rest_begins(Rest, 'the remaining')
    ;   ep_rest_begins(Rest, 'the decision')
    ;   ep_rest_begins(Rest, it)
    ;   ep_rest_begins(Rest, that)
    ;   ep_rest_begins(Rest, you)
    ;   ep_rest_begins(Rest, here)
    ).

ep_ing_nonaction(explaining).
ep_ing_nonaction(summarizing).
ep_ing_nonaction(summarising).
ep_ing_nonaction(noting).
ep_ing_nonaction(mentioning).
ep_ing_nonaction(clarifying).
ep_ing_nonaction(concluding).
ep_ing_nonaction(saying).
ep_ing_nonaction(telling).
ep_ing_nonaction(answering).
ep_ing_nonaction(describing).
ep_ing_nonaction(offering).
ep_ing_nonaction(suggesting).
ep_ing_nonaction(recommending).
ep_ing_nonaction(highlighting).
ep_ing_nonaction(emphasizing).
ep_ing_nonaction(emphasising).
ep_ing_nonaction(outlining).
ep_ing_nonaction(recapping).
ep_ing_nonaction(restating).
ep_ing_nonaction(being).

ep_no_finite_verb(After) :-
    ep_flat_punct(After, Flat),
    atomic_list_concat([' ', Flat, ' '], '', Padded),
    \+ (   ep_finite_verb(Verb),
           atomic_list_concat([' ', Verb, ' '], '', Mark),
           sub_atom(Padded, _, _, _, Mark)
       ).

ep_flat_punct(Text, Flat) :-
    atom_codes(Text, Codes),
    ep_flat_codes(Codes, FlatCodes),
    atom_codes(Flat, FlatCodes).

ep_flat_codes([], []).
ep_flat_codes([C|Codes], [32|Out]) :-
    memberchk(C, [46, 44, 59, 58, 33, 63, 40, 41, 34, 96]),
    !,
    ep_flat_codes(Codes, Out).
ep_flat_codes([C|Codes], [C|Out]) :-
    ep_flat_codes(Codes, Out).

ep_finite_verb(is).
ep_finite_verb(are).
ep_finite_verb(was).
ep_finite_verb(were).
ep_finite_verb(has).
ep_finite_verb(have).
ep_finite_verb(had).
ep_finite_verb(shows).
ep_finite_verb(show).
ep_finite_verb(takes).
ep_finite_verb(take).
ep_finite_verb(makes).
ep_finite_verb(make).
ep_finite_verb(gives).
ep_finite_verb(give).
ep_finite_verb(means).
ep_finite_verb(mean).
ep_finite_verb(proves).
ep_finite_verb(prove).
ep_finite_verb(produces).
ep_finite_verb(produce).
ep_finite_verb(works).
ep_finite_verb(work).
ep_finite_verb(seems).
ep_finite_verb(seem).
ep_finite_verb(appears).
ep_finite_verb(appear).
ep_finite_verb(noticed).
ep_finite_verb(found).
ep_finite_verb(saw).
ep_finite_verb(realized).
ep_finite_verb(observed).
ep_finite_verb(will).
ep_finite_verb(can).
ep_finite_verb(could).
ep_finite_verb(should).
ep_finite_verb(would).
ep_finite_verb(must).
ep_finite_verb(may).
ep_finite_verb(might).
ep_finite_verb(does).
ep_finite_verb(do).
ep_finite_verb(did).
ep_finite_verb(needs).
ep_finite_verb(need).
ep_finite_verb(requires).
ep_finite_verb(require).
ep_finite_verb(enables).
ep_finite_verb(enable).
ep_finite_verb(allows).
ep_finite_verb(allow).
ep_finite_verb(lets).
ep_finite_verb(let).
ep_finite_verb(causes).
ep_finite_verb(cause).

ep_dangle_subject('i\'m', gerund).
ep_dangle_subject('i’m', gerund).
ep_dangle_subject('i am', gerund).
ep_dangle_subject('i\'m now', gerund).
ep_dangle_subject('i’m now', gerund).
ep_dangle_subject('i am now', gerund).
ep_dangle_subject('i\'m going to', bare).
ep_dangle_subject('i’m going to', bare).
ep_dangle_subject('i am going to', bare).
ep_dangle_subject('i\'m about to', bare).
ep_dangle_subject('i’m about to', bare).
ep_dangle_subject('i am about to', bare).
ep_dangle_subject('i need to', bare).
ep_dangle_subject('now i need to', bare).
ep_dangle_subject('next i need to', bare).
ep_dangle_subject('i have to', bare).
ep_dangle_subject('now i have to', bare).
ep_dangle_subject('i should', bare).
ep_dangle_subject('now i should', bare).
ep_dangle_subject('let\'s', bare).
ep_dangle_subject('i\'ll', bare).
ep_dangle_subject('i’ll', bare).
ep_dangle_subject('i will', bare).
ep_dangle_subject('i\'ll now', bare).
ep_dangle_subject('i’ll now', bare).
ep_dangle_subject('i will now', bare).
ep_dangle_subject('now i\'ll', bare).
ep_dangle_subject('now i’ll', bare).
ep_dangle_subject('now i will', bare).
ep_dangle_subject('now let me', bare).
ep_dangle_subject('now, i\'ll', bare).
ep_dangle_subject('now, i’ll', bare).
ep_dangle_subject('now, i will', bare).
ep_dangle_subject('now, let me', bare).
ep_dangle_subject('next i\'ll', bare).
ep_dangle_subject('next i’ll', bare).
ep_dangle_subject('next i will', bare).
ep_dangle_subject('next, i\'ll', bare).
ep_dangle_subject('next, i’ll', bare).
ep_dangle_subject('next, i will', bare).
ep_dangle_subject('next let me', bare).
ep_dangle_subject('next, let me', bare).
ep_dangle_subject('then i\'ll', bare).
ep_dangle_subject('then i’ll', bare).
ep_dangle_subject('then i will', bare).
ep_dangle_subject('then let me', bare).
ep_dangle_subject('then, i\'ll', bare).
ep_dangle_subject('then, i’ll', bare).
ep_dangle_subject('then, i will', bare).
ep_dangle_subject('then, let me', bare).
ep_dangle_subject('after that, i\'ll', bare).
ep_dangle_subject('after that, i’ll', bare).
ep_dangle_subject('after that, i will', bare).
ep_dangle_subject('after that, let me', bare).
ep_dangle_subject('let me', bare).

ep_nonaction_word(know).
ep_nonaction_word(explain).
ep_nonaction_word(summarize).
ep_nonaction_word(summarise).
ep_nonaction_word(note).
ep_nonaction_word(mention).
ep_nonaction_word(clarify).
ep_nonaction_word(say).
ep_nonaction_word(tell).
ep_nonaction_word(answer).
ep_nonaction_word(describe).
ep_nonaction_word(conclude).
ep_nonaction_word(restate).
ep_nonaction_word(recap).
ep_nonaction_word(highlight).
ep_nonaction_word(emphasize).
ep_nonaction_word(emphasise).
ep_nonaction_word(outline).
ep_nonaction_word(offer).
ep_nonaction_word(suggest).
ep_nonaction_word(recommend).
ep_nonaction_word(assure).
ep_nonaction_word(confirm).
ep_nonaction_word(be).

ep_usage_add(usage(P1, C1, R1, T1, H1), usage(P2, C2, R2, T2, H2),
             usage(P, C, R, T, H)) :-
    P is P1 + P2,
    C is C1 + C2,
    R is R1 + R2,
    T is T1 + T2,
    H is H1 + H2.

ep_usage_object(usage(P, C, R, T, H),
                json([prompt_tokens-P,
                      completion_tokens-C,
                      total_tokens-T,
                      prompt_tokens_details-json([cached_tokens-H]),
                      completion_tokens_details-json([reasoning_tokens-R])])).

ep_reply_usage(Resp0, Usage, Resp) :-
    (   catch(json_parse(Resp0, Body0), _, fail),
        ep_usage_object(Usage, Object),
        ep_json_set(Body0, usage, Object, Body)
    ->  json_codes(Body, Resp)
    ;   Resp = Resp0
    ).

%% The preamble said before the action and the continuation's text are
%% one assistant message, as they would have been had the tool call come
%% with the preamble. A continuation with a tool call and no text keeps
%% the preamble.
ep_merge_continuation(Resp0, Resp1, Resp) :-
    ep_reply_text(Resp0, Text0),
    ep_reply_text(Resp1, Text1),
    (   Text0 == ''
    ->  Text = Text1
    ;   Text1 == ''
    ->  Text = Text0
    ;   Text1 == Text0
    ->  Text = Text0
    ;   ep_mid_word(Text0)
    ->  atomic_list_concat([Text0, Text1], Text)
    ;   atomic_list_concat([Text0, '\n\n', Text1], Text)
    ),
    (   Text == ''
    ->  Resp = Resp1
    ;   ep_reply_with_text(Resp1, Text, Resp)
    ).

%% a chat completion: a choice with its message. A page of a host on the way,
%% or an empty object, is none, with a status of 200 too. What json_parse/2 does
%% not take (\u0000, half of a pair, an integer over 64 bits, a byte order mark)
%% can be a whole reply for the client, which reads it itself: one that stands
%% between braces and has choices goes on as it came
ep_reply_read(Resp) :-
    (   catch(json_parse(Resp, Body), _, fail)
    ->  Body = json(Pairs),
        memberchk(choices-[json(Choice)|_], Pairs),
        memberchk(message-json(_), Choice)
    ;   atom_codes(Text0, Resp), split_string(Text0, "", " \t\r\n\uFEFF", [Text1]), atom_string(Text, Text1),
        sub_atom(Text, 0, 1, _, '{'), sub_atom(Text, _, 1, 0, '}'),
        once(sub_atom(Text, _, _, _, '"choices"'))
    ).

ep_reply_text(Resp, Text) :-
    (   catch(json_parse(Resp, json(Pairs)), _, fail),
        memberchk(choices-[json(Choice)|_], Pairs),
        memberchk(message-json(Message), Choice),
        memberchk(content-Text0, Message),
        atom(Text0),
        Text0 \== ''
    ->  Text = Text0
    ;   Text = ''
    ).

ep_reply_with_text(Resp0, Text, Resp) :-
    (   catch(json_parse(Resp0, json(Pairs)), _, fail),
        memberchk(choices-[json(Choice0)|Rest], Pairs),
        memberchk(message-json(Message0), Choice0),
        ep_json_set(json(Message0), content, Text, Message),
        ep_json_set(json(Choice0), message, Message, Choice),
        ep_json_set(json(Pairs), choices, [Choice|Rest], Body)
    ->  json_codes(Body, Resp)
    ;   Resp = Resp0
    ).

ep_continued_add(Count) :-
    (   catch(nb_getval('$ep_continued', Was), _, fail)
    ->  true
    ;   Was = 0
    ),
    Now is Was + Count,
    nb_setval('$ep_continued', Now).

ep_continued(Continued) :-
    (   catch(nb_getval('$ep_continued', Value), _, fail)
    ->  Continued = Value
    ;   Continued = 0
    ).

%% ---- the Responses route (Codex) --------------------------------------
%%
%% Codex speaks only the Responses API. A Responses request is translated
%% to the chat request the rest of the endpoint already knows -- same
%% messages, guide, reasoning checks, loop guard and backend -- and the
%% chat reply is written back as Responses events (when Codex asked for a
%% stream) or as one Responses object. Codex's developer messages become
%% system messages, so ep_add_guide appends the language guide to the
%% first of them.

ep_responses(Request, Reply) :-
    (   \+ ep_token_ok(Request)
    ->  ep_error_reply(Request, 401,
                       'Authorization: Bearer TOKEN is required', Reply)
    ;   Request = request(_, _, _, _, _, BodyCodes),
        ignore(catch(ep_dump_request(BodyCodes), _, true)),
        (   catch(( ep_body_json_codes(BodyCodes, SafeCodes),
                    json_parse(SafeCodes, Body) ), _, fail)
        ->  ep_responses_body(Request, Body, Reply)
        ;   ep_error_reply(Request, 400, 'the body is not JSON', Reply)
        )
    ).

ep_responses_body(Request, Body, Reply) :-
    ep_session_id(Request, Session),
    (   ep_responses_chat_body(Session, Body, ChatBody)
    ->  ep_json_get(Body, model, Model),
        (   ep_json_get(Body, stream, Stream0),
            Stream0 == @(true)
        ->  Stream = true
        ;   Stream = false
        ),
        json_codes(ChatBody, ChatCodes),
        Request = request(Method, Path, Headers, Version, Host, _),
        ChatRequest = request(Method, Path, Headers, Version, Host, ChatCodes),
        (   catch(ep_chat(ChatRequest, ChatReply), Error,
                  ( format(user_error, "endpoint: ~q~n", [Error]),
                    ep_error_reply(Request, 500, 'internal error', ChatReply) ))
        ->  true
        ;   ep_error_reply(Request, 500, 'internal error', ChatReply)
        ),
        ChatReply = reply(Status, ChatHeaders, ChatReplyCodes),
        (   Status =\= 200
        ->  Reply = reply(Status, ChatHeaders, ChatReplyCodes)
        ;   catch(ep_responses_reply(Session, Request, Model, Stream,
                                     ChatReplyCodes, Reply), _, fail)
        ->  true
        ;   ep_error_reply(Request, 502, 'the backend reply could not be read', Reply)
        )
    ;   ep_error_reply(Request, 400, 'model and input are required', Reply)
    ).

ep_responses_chat_body(Body, ChatBody) :-
    ep_responses_chat_body('-', Body, ChatBody).

ep_responses_chat_body(Session, Body, ChatBody) :-
    ep_json_get(Body, model, Model),
    ep_json_get(Body, input, Input),
    ep_responses_messages(Session, Input, Messages0),
    Messages0 \== [],
    ep_responses_instructions(Body, Messages0, Messages),
    ep_responses_tools(Body, Tools),
    ep_responses_extras(Body, Extras),
    Base = [model-Model, messages-Messages, stream- @(false)],
    ep_responses_tools_pair(Tools, Base, Base1),
    append(Extras, Base1, Pairs),
    ChatBody = json(Pairs).

ep_responses_tools_pair([], Pairs, Pairs).
ep_responses_tools_pair(Tools, Pairs, [tools-Tools|Pairs]) :-
    Tools = [_|_].

ep_responses_instructions(Body, Messages0, Messages) :-
    (   ep_json_get(Body, instructions, Text),
        atom(Text),
        Text \== ''
    ->  Messages = [json([role-system, content-Text])|Messages0]
    ;   Messages = Messages0
    ).

%% The input is a string or a list of items. A run of function_call items
%% is one assistant message with several tool calls; the outputs that
%% follow are the tool messages that answer them.
ep_responses_messages(Input, Messages) :-
    ep_responses_messages('-', Input, Messages).

ep_responses_messages(_Session, Input, Messages) :-
    atom(Input),
    Input \== '',
    !,
    Messages = [json([role-user, content-Input])].
ep_responses_messages(Session, Input, Messages) :-
    is_list(Input),
    !,
    ep_r_items(Session, Input, [], Messages).

ep_r_items(Session, [], Pending, Messages) :-
    ep_r_flush(Session, Pending, Messages).
ep_r_items(Session, [json(Pairs)|Items], Pending, Messages) :-
    memberchk(type-function_call, Pairs),
    !,
    ep_r_function_call(json(Pairs), Call),
    ep_r_items(Session, Items, [Call|Pending], Messages).
ep_r_items(Session, [Item|Items], Pending, Messages) :-
    ep_r_flush(Session, Pending, Here),
    ep_r_item_message(Session, Item, Message),
    !,
    ep_r_items(Session, Items, [], Rest),
    ep_r_cons(Here, Message, Rest, Messages).
ep_r_items(Session, [_|Items], Pending, Messages) :-
    ep_r_flush(Session, Pending, Here),
    ep_r_items(Session, Items, [], Rest),
    append(Here, Rest, Messages).

ep_r_flush(_, [], []).
ep_r_flush(Session, Pending, [Message]) :-
    Pending = [_|_],
    reverse(Pending, Calls),
    ep_reasoning_memo_calls(Session, Calls, Reasoning),
    ep_r_assistant_calls(Calls, Reasoning, Message).

%% The field is always present, empty when the reply has no reasoning:
%% DeepSeek's thinking mode refuses an assistant turn that omits it, and
%% accepts an empty one when thinking is off.
ep_r_assistant_calls(Calls, Reasoning,
                     json([role-assistant, tool_calls-Calls,
                           reasoning_content-Reasoning])).

ep_r_cons(Here, none, Rest, Messages) :-
    append(Here, Rest, Messages).
ep_r_cons(Here, Message, Rest, Messages) :-
    Message \== none,
    append(Here, [Message|Rest], Messages).

ep_r_function_call(json(Pairs),
                   json([id-Id, type-function,
                         function-json([name-Name, arguments-Arguments])])) :-
    memberchk(call_id-Id, Pairs),
    memberchk(name-Name, Pairs),
    \+ ep_call_unnamed(json([tool_calls-[json([id-Id, function-json([name-Name])])]])),
    ep_r_arguments(Pairs, Arguments).

ep_r_arguments(Pairs, Arguments) :-
    (   memberchk(arguments-Value, Pairs),
        atom(Value)
    ->  Arguments = Value
    ;   Arguments = '{}'
    ).

ep_r_item_message(Session, json(Pairs), Message) :-
    ( memberchk(type-Type, Pairs) -> Type == message ; true ),    % an item with a role needs no type
    memberchk(role-Role0, Pairs),
    ep_r_role(Role0, Role),
    (   memberchk(content-Content0, Pairs)
    ->  ep_r_text(Content0, Text)
    ;   Text = ''
    ),
    (   Role == assistant
    ->  ep_reasoning_memo_text(Session, Text, Reasoning)
    ;   Reasoning = ''
    ),
    ep_r_assistant_text(Role, Text, Reasoning, Message).
ep_r_item_message(_, json(Pairs), Message) :-
    memberchk(type-function_call_output, Pairs),
    memberchk(call_id-Id, Pairs),
    (   memberchk(output-Output, Pairs)
    ->  ep_r_text(Output, Text)
    ;   Text = ''
    ),
    Message = json([role-tool, tool_call_id-Id, content-Text]).

ep_r_assistant_text(Role, Text, Reasoning,
                    json([role-Role, content-Text,
                          reasoning_content-Reasoning])).

ep_r_role(developer, system) :-
    !.
ep_r_role(Role, Role).

%% DeepSeek's thinking mode requires an assistant turn's reasoning_content
%% back on the next request, and Codex does not carry a reasoning item
%% through (it drops one from its input). The endpoint remembers the last
%% reasoning per session, under the tool calls or the text it belonged to,
%% and puts it on the assistant messages the next request rebuilds.
ep_reasoning_memo_calls(Session, Calls, Reasoning) :-
    ep_memo_calls_key(Calls, Key),
    ep_reasoning_memo_get(Session, Key, Reasoning).

ep_reasoning_memo_text(_, '', '') :-
    !.
ep_reasoning_memo_text(Session, Text, Reasoning) :-
    ep_memo_text_key(Text, Key),
    ep_reasoning_memo_get(Session, Key, Reasoning).

ep_memo_calls_key(Calls, Key) :-
    findall(Id, ep_memo_call_id(Calls, Id), Ids),
    atomic_list_concat(Ids, ',', Joined),
    atomic_list_concat(['calls:', Joined], Key).

ep_memo_call_id(Calls, Id) :-
    member(Call, Calls),
    Call = json(Pairs),
    memberchk(id-Id, Pairs).

ep_memo_text_key(Text, Key) :-
    ep_value_digest(Text, Digest),
    atomic_list_concat(['text:', Digest], Key).

ep_reasoning_memo_get('-', _, '') :-
    !.
ep_reasoning_memo_get(Session, Key, Text) :-
    (   catch(nb_getval('$ep_reasoning_memo', Memo), _, fail)
    ->  true
    ;   Memo = []
    ),
    (   memberchk(memo(Session, Key)-Found, Memo)
    ->  Text = Found
    ;   Text = ''
    ).

ep_reasoning_memo_store('-', _, _) :-
    !.
ep_reasoning_memo_store(_, _, '') :-
    !.
ep_reasoning_memo_store(Session, Key, Text) :-
    (   catch(nb_getval('$ep_reasoning_memo', Memo0), _, fail)
    ->  true
    ;   Memo0 = []
    ),
    exclude(ep_memo_same(Session, Key), Memo0, Memo1),
    Memo2 = [memo(Session, Key)-Text|Memo1],
    ep_memo_trim(Memo2, Memo),
    nb_setval('$ep_reasoning_memo', Memo).

ep_memo_same(Session, Key, memo(Session0, Key0)-_) :-
    Session0 == Session,
    Key0 == Key.

%% (2.107.0) At most 2,000 entries, a new one first; past that the oldest half
%% goes at once. An entry that goes changes the conversation that it belongs
%% to at its place, and the model's cache of it ends there: so not one a reply.
%% Through 2.106.0 it was 200, and each new entry after them was dropped
ep_memo_trim(List, Trimmed) :-
    (   length(Newest, 2000), append(Newest, [_|_], List)
    ->  length(Trimmed, 1000), append(Trimmed, _, List)
    ;   Trimmed = List
    ).

ep_reasoning_memo_reply('-', _, _, _) :-
    !.
ep_reasoning_memo_reply(_, _, _, '') :-
    !.
ep_reasoning_memo_reply(Session, Content, Calls, Reasoning) :-
    ep_reasoning_memo_reply_text(Session, Content, Reasoning),
    ep_reasoning_memo_reply_calls(Session, Calls, Reasoning).

ep_reasoning_memo_reply_text(_, '', _) :-
    !.
ep_reasoning_memo_reply_text(Session, Content, Reasoning) :-
    ep_memo_text_key(Content, Key),
    ep_reasoning_memo_store(Session, Key, Reasoning).

ep_reasoning_memo_reply_calls(_, [], _) :-
    !.
ep_reasoning_memo_reply_calls(Session, Calls, Reasoning) :-
    ep_memo_calls_key(Calls, Key),
    ep_reasoning_memo_store(Session, Key, Reasoning).

%% ---- the chat route's thinking -----------------------------------------
%%
%% Codex is not the only client: OpenCode sends its history back as chat
%% messages and may keep no reasoning. The reply's reasoning_content is
%% remembered under the session and put back on an assistant turn by its
%% tool calls or its text, as the Responses route does. A turn the memo
%% does not know is left as it came.

ep_chat_memo(Request, Resp) :-
    ep_session_id(Request, Session),
    catch(json_parse(Resp, json(Pairs)), _, fail),
    memberchk(choices-[json(Choice)|_], Pairs),
    memberchk(message-json(Message), Choice),
    ep_json_get(json(Message), content, Content0),
    (   atom(Content0)
    ->  Content = Content0
    ;   Content = ''
    ),
    (   memberchk(tool_calls-Calls, Message),
        is_list(Calls)
    ->  true
    ;   Calls = []
    ),
    (   memberchk(reasoning_content-Reasoning, Message),
        atom(Reasoning)
    ->  true
    ;   Reasoning = ''
    ),
    ep_reasoning_memo_reply(Session, Content, Calls, Reasoning).

ep_chat_restore(Request, Messages, Out) :-
    ep_session_id(Request, Session),
    (   Session == '-'
    ->  Out = Messages
    ;   ep_chat_restore_each(Session, Messages, Out)
    ).

ep_chat_restore_each(_, [], []).
ep_chat_restore_each(Session, [json(Pairs)|Rest], [json(Pairs1)|Out]) :-
    (   memberchk(role-assistant, Pairs),
        \+ ep_chat_has_reasoning(Pairs)
    ->  ep_chat_reasoning(Pairs, Session, Reasoning),
        (   Reasoning == ''
        ->  Pairs1 = Pairs
        ;   ep_json_set(json(Pairs), reasoning_content, Reasoning, json(Pairs1))
        )
    ;   Pairs1 = Pairs
    ),
    ep_chat_restore_each(Session, Rest, Out).

ep_chat_has_reasoning(Pairs) :-
    memberchk(reasoning_content-Reasoning, Pairs),
    atom(Reasoning),
    Reasoning \== ''.

ep_chat_reasoning(Pairs, Session, Reasoning) :-
    (   memberchk(tool_calls-Calls, Pairs),
        is_list(Calls),
        Calls \== []
    ->  ep_reasoning_memo_calls(Session, Calls, Reasoning)
    ;   memberchk(content-Text, Pairs),
        atom(Text)
    ->  ep_reasoning_memo_text(Session, Text, Reasoning)
    ;   Reasoning = ''
    ).

ep_r_text(Value, Text) :-
    atom(Value),
    !,
    Text = Value.
ep_r_text(Value, Text) :-
    string(Value),
    !,
    atom_string(Text, Value).
ep_r_text(Value, Text) :-
    is_list(Value),
    !,
    ep_r_parts(Value, Parts),
    atomic_list_concat(Parts, '\n', Text).
ep_r_text(_, '').

ep_r_parts([], []).
ep_r_parts([json(Pairs)|Rest], [Text|Texts]) :-
    !,
    (   memberchk(text-Value, Pairs)
    ->  ep_r_text(Value, Text)
    ;   Text = ''
    ),
    ep_r_parts(Rest, Texts).
ep_r_parts([Other|Rest], [Text|Texts]) :-
    ep_r_text(Other, Text),
    ep_r_parts(Rest, Texts).

ep_responses_tools(Body, Tools) :-
    (   ep_json_get(Body, tools, Raw),
        is_list(Raw)
    ->  ep_r_tools(Raw, Tools)
    ;   Tools = []
    ).

ep_r_tools([], []).
ep_r_tools([Item|Items], Tools) :-
    ep_r_tool(Item, Tool),
    !,
    ep_r_tools(Items, Rest),
    ep_r_tools_add(Tool, Rest, Tools).
ep_r_tools([_|Items], Tools) :-
    ep_r_tools(Items, Tools).

ep_r_tools_add(none, Rest, Rest) :-
    !.
ep_r_tools_add(Tool, Rest, [Tool|Rest]).

ep_r_tool(json(Pairs), Tool) :-
    memberchk(type-function, Pairs),
    memberchk(name-Name, Pairs),
    !,
    (   memberchk(description-Description, Pairs)
    ->  true
    ;   Description = ''
    ),
    (   memberchk(parameters-Parameters, Pairs)
    ->  true
    ;   Parameters = json([])
    ),
    Tool = json([type-function,
                 function-json([name-Name, description-Description,
                                parameters-Parameters])]).
ep_r_tool(_, none).

ep_responses_extras(Body, Extras) :-
    findall(Key-Value, ep_responses_extra(Body, Key, Value), Extras).

ep_responses_extra(Body, tool_choice, Value) :-
    ep_json_get(Body, tool_choice, Value),
    Value \== @(null).
ep_responses_extra(Body, parallel_tool_calls, Value) :-
    ep_json_get(Body, parallel_tool_calls, Value),
    (   Value == @(true)
    ;   Value == @(false)
    ).
ep_responses_extra(Body, max_tokens, Value) :-
    ep_json_get(Body, max_output_tokens, Value),
    integer(Value),
    Value > 0.
ep_responses_extra(Body, temperature, Value) :-
    ep_json_get(Body, temperature, Value),
    number(Value).
ep_responses_extra(Body, reasoning_effort, Value) :-
    ep_json_get(Body, reasoning, json(Pairs)),
    memberchk(effort-Value, Pairs),
    atom(Value),
    Value \== ''.

%% ---- the chat reply as Responses --------------------------------------

ep_responses_reply(Session, Request, Model, Stream, ChatCodes, Reply) :-
    ep_cors(Request, Cors),
    (   Stream == true
    ->  ep_responses_events(Session, ChatCodes, Model, Events, _Response),
        ep_responses_sse(Events, Sse),
        append(Cors, ['Content-Type'-'text/event-stream',
                      'Cache-Control'-'no-cache'], Headers),
        Reply = reply(200, Headers, Sse)
    ;   ep_responses_events(Session, ChatCodes, Model, _Events, Response),
        json_codes(Response, Codes),
        Reply = reply(200, ['Content-Type'-'application/json'|Cors], Codes)
    ).

ep_responses_events(ChatCodes, Model, Events, Response) :-
    ep_responses_events('-', ChatCodes, Model, Events, Response).

ep_responses_events(Session, ChatCodes, Model, Events, Response) :-
    ep_responses_chat(ChatCodes, Content, Calls, Reasoning),
    ep_reasoning_memo_reply(Session, Content, Calls, Reasoning),
    ep_responses_outputs(Content, Calls, Items, ItemEvents),
    ep_usage(ChatCodes, Usage),
    ep_responses_usage_json(Usage, UsageJson),
    get_time(Now),
    Created is round(Now),
    IdBase is round(Now * 1000),
    format(atom(RespId), 'resp_~w', [IdBase]),
    Resp0 = json([id-RespId, object-response, created_at-Created,
                  status-in_progress, model-Model, output-[]]),
    Response = json([id-RespId, object-response, created_at-Created,
                     status-completed, model-Model, output-Items,
                     usage-UsageJson]),
    CreatedEvent = 'response.created'-json([type-'response.created',
                                            response-Resp0]),
    DoneEvent = 'response.completed'-json([type-'response.completed',
                                           response-Response]),
    append([CreatedEvent|ItemEvents], [DoneEvent], Events).

ep_responses_chat(ChatCodes, Content, Calls, Reasoning) :-
    json_parse(ChatCodes, json(Pairs)),
    memberchk(choices-[json(Choice)|_], Pairs),
    memberchk(message-json(Message), Choice),
    ep_responses_content(Message, Content),
    ep_responses_calls(Message, Calls),
    ep_responses_reasoning(Message, Reasoning).

ep_responses_reasoning(Message, Reasoning) :-
    (   memberchk(reasoning_content-Value, Message),
        atom(Value)
    ->  Reasoning = Value
    ;   Reasoning = ''
    ).

ep_responses_content(Message, Content) :-
    (   memberchk(content-Value, Message),
        Value \== @(null)
    ->  ep_r_text(Value, Content)
    ;   Content = ''
    ).

ep_responses_calls(Message, Calls) :-
    (   memberchk(tool_calls-Value, Message),
        is_list(Value)
    ->  Calls = Value
    ;   Calls = []
    ).

ep_responses_outputs(Content, Calls, Items, Events) :-
    ep_responses_message_part(Content, Calls, 0, MsgItems, MsgEvents),
    length(MsgItems, MsgCount),
    Next is MsgCount,
    ep_responses_call_parts(Calls, Next, CallItems, CallEvents),
    append(MsgItems, CallItems, Items),
    append(MsgEvents, CallEvents, Events).

%% A reply that has only tool calls carries no message item.
ep_responses_message_part('', [_|_], _, [], []) :-
    !.
ep_responses_message_part(Content, _, Index, [Item1], Events) :-
    get_time(Now),
    IdBase is round(Now * 1000),
    format(atom(MsgId), 'msg_~w', [IdBase]),
    Part = json([type-output_text, text-Content, annotations-[]]),
    EmptyPart = json([type-output_text, text-'', annotations-[]]),
    Item0 = json([type-message, id-MsgId, status-in_progress,
                  role-assistant, content-[]]),
    Item1 = json([type-message, id-MsgId, status-completed,
                  role-assistant, content-[Part]]),
    Events = [
        'response.output_item.added'-json([type-'response.output_item.added',
                                           output_index-Index, item-Item0]),
        'response.content_part.added'-json([type-'response.content_part.added',
                                            item_id-MsgId,
                                            output_index-Index,
                                            content_index-0,
                                            part-EmptyPart]),
        'response.output_text.delta'-json([type-'response.output_text.delta',
                                           item_id-MsgId,
                                           output_index-Index,
                                           content_index-0,
                                           delta-Content]),
        'response.output_text.done'-json([type-'response.output_text.done',
                                          item_id-MsgId,
                                          output_index-Index,
                                          content_index-0,
                                          text-Content]),
        'response.content_part.done'-json([type-'response.content_part.done',
                                           item_id-MsgId,
                                           output_index-Index,
                                           content_index-0,
                                           part-Part]),
        'response.output_item.done'-json([type-'response.output_item.done',
                                          output_index-Index, item-Item1])
    ].

ep_responses_call_parts([], _, [], []).
ep_responses_call_parts([json(Pairs)|Calls], Index, [Item1|Items], Events) :-
    memberchk(id-CallId, Pairs),
    memberchk(function-json(Function), Pairs),
    memberchk(name-Name, Function),
    (   memberchk(arguments-Arguments, Function)
    ->  true
    ;   Arguments = '{}'
    ),
    format(atom(FcId), 'fc_~w', [CallId]),
    Item0 = json([type-function_call, id-FcId, call_id-CallId,
                  name-Name, arguments-Arguments, status-in_progress]),
    Item1 = json([type-function_call, id-FcId, call_id-CallId,
                  name-Name, arguments-Arguments, status-completed]),
    Added = 'response.output_item.added'-json([type-'response.output_item.added',
                                               output_index-Index,
                                               item-Item0]),
    Done = 'response.output_item.done'-json([type-'response.output_item.done',
                                             output_index-Index,
                                             item-Item1]),
    Next is Index + 1,
    ep_responses_call_parts(Calls, Next, Items, Rest),
    Events = [Added, Done|Rest].

ep_responses_usage_json(usage(Prompt, Completion, Reasoning, Total, Cache),
                        json([input_tokens-Prompt,
                              output_tokens-Completion,
                              total_tokens-Total,
                              input_tokens_details-
                                  json([cached_tokens-Cache]),
                              output_tokens_details-
                                  json([reasoning_tokens-Reasoning])])).

ep_responses_sse([], []).
ep_responses_sse([Type-Event|Events], Codes) :-
    atom_codes(Type, TypeCodes),
    json_codes(Event, EventCodes),
    append("event: ", TypeCodes, A),
    append(A, "\ndata: ", B),
    append(B, EventCodes, C),
    append(C, "\n\n", D),
    ep_responses_sse(Events, Rest),
    append(D, Rest, Codes).

%% ---- bugyguard coding route: POST /v1/bugyguard/code (/v1/code alias) --
%%
%% An endpoint that codes: a prompt goes through the prompt-driven general
%% workflow (coding/workflow/prompt_workflow.pl). The model answers facts
%% only during knowledge acquisition; the reasoning compiler writes the
%% Cocolog, Python and C sources, proof obligations and reference
%% execution run, and the response returns the source files. No agent loop
%% and no model-written implementation is needed.
%%
%% Body JSON: prompt (or messages), optional language / targets
%% (cocolog,python,c), method (plan|derive), repairs, name.
%% Reply JSON: ok, prompt, method, quality, tokens, total_seconds,
%% artifacts directory, files [{file, language, source}].

ep_code_reply(Request, Status, Codes, reply(Status, Headers, Codes)) :-
    ep_cors(Request, Cors),
    append(Cors, ['Content-Type'-'application/json'], Headers).

ep_code_get(json(Pairs), Key, Default, Value) :-
    ( memberchk(Key-Value0, Pairs) -> Value = Value0 ; Value = Default ).

ep_code_run(Body, ResponseJson) :-
    ( ep_code_prompt(Body, Prompt) -> true ; throw(ep_refused('prompt (or messages) is required')) ),
    ep_code_targets(Body, Targets),
    ep_code_method(Body, Method),
    ep_code_repairs(Body, Repairs),
    ep_code_name(Body, Name0),
    (   Name0 == task, \+ ep_json_get(Body, name, task),    % none given: the name of the signature, as the command line has it
        catch(dv_task_signature(Prompt, sig(F, _, _)), _, fail)
    ->  Name = F
    ;   Name = Name0
    ),
    ep_code_write_dir(Body, WriteDir),
    ep_code_charter(Body, Charter),
    ep_code_replace(Body, Replace),
    ep_code_embed(Body, Embed),
    ep_code_rollback(Body, Rollback),
    ep_code_sheets(Body, Sheets),
    ep_code_paths(Body, Paths),
    ep_code_commit(Body, CommitMsg),
    ep_code_budget(Body, b(BQ, BP, BI, BIS, BEC, BEL)),
    ep_code_int_field(Body, test_repairs, 0, TestRepairs),
    ep_code_int_field(Body, random_cases, 0, RandomCases),
    ep_code_int_field(Body, random_seed, 20261228, RandomSeed),
    ep_code_cache(Body, Cache, Refresh),
    ep_code_test(Body, TestCmd, TestTimeout),
    ep_restate_backend,
    ep_code_out_dir(Dir),
    Options = [out(Dir), method(Method), repairs(Repairs),
               targets(Targets), name(Name), write_dir(WriteDir),
               charter(Charter), replace(Replace), embed(Embed),
               rollback_on_failure(Rollback), sheets(Sheets),
               paths(Paths), commit_message(CommitMsg),
               questions(BQ), probes(BP), infer(BI),
               infer_seconds(BIS), check_edges(BEC), edge_limit(BEL),
               test_repairs(TestRepairs), random_cases(RandomCases),
               random_seed(RandomSeed),
               cache(Cache), refresh_cache(Refresh),
               test_cmd(TestCmd), test_timeout(TestTimeout)],
    workflow_prompt_run(Prompt, Options, Report),
    Report = wp_report(Pass, Quality, Usage, ReportSource, TotalSec, _Out),
    ep_code_get(Quality, transformations, [], TransRows),
    ep_code_get(Quality, written, [], Written),
    ep_code_get(Quality, applied, [], Applied),
    ep_code_get(Quality, conflicts, [], Conflicts),
    ep_code_get(Quality, cache, json([]), CacheOut),
    ep_code_get(Quality, test_pass, @(false), TestPassOut),
    ep_code_get(Quality, test, json([]), TestOut),
    ep_code_get(Quality, rolled_back, @(false), RolledBackOut),
    ep_code_get(Quality, git, json([]), GitOut),
    ep_code_get(Quality, git_committed, @(false), GitCommittedOut),
    ep_code_get(Quality, limits, json([]), LimitsOut),
    ep_code_get(Quality, patch, json([]), PatchOut),
    ep_code_files(TransRows, Files),
    ep_code_read_json(Dir, 'charter.json', CharterOut),
    ep_code_read_json(Dir, 'formal_representation.json', FormalOut),
    ep_code_read_json(Dir, 'repairs.json', RepairsOut),
    ep_code_get(FormalOut, method, Method, ReportMethod),
    ( Pass == true -> PassJ = @(true) ; PassJ = @(false) ),
    ( Replace == true -> ReplaceJ = @(true) ; ReplaceJ = @(false) ),
    ( Embed == true -> EmbedJ = @(true) ; EmbedJ = @(false) ),
    ( Rollback == true -> RollbackJ = @(true) ; RollbackJ = @(false) ),
    ResponseJson = json([tool-bugyguard, ok-PassJ, prompt-Prompt, method-ReportMethod,
                         knowledge_source-ReportSource,
                         cache-CacheOut, test_pass-TestPassOut,
                         test-TestOut, rolled_back-RolledBackOut,
                         git-GitOut, git_committed-GitCommittedOut,
                         limits-LimitsOut, patch-PatchOut, repairs-RepairsOut,
                         quality-Quality, tokens-Usage,
                         total_seconds-TotalSec, artifacts-Dir,
                         write_dir-WriteDir, replace-ReplaceJ,
                         embed-EmbedJ,
                         rollback_on_failure-RollbackJ,
                         written-Written, applied-Applied,
                         conflicts-Conflicts,
                         charter-CharterOut, files-Files]).

%% ---- bugyguard task bundle route: POST /v1/bugyguard/tasks ------------

ep_tasks_run(Body, ResponseJson) :-
    (   ep_json_get(Body, tasks, Tasks0), is_list(Tasks0), Tasks0 \== [] -> maplist(ep_tasks_own, Tasks0, Tasks)
    ;   throw(ep_refused('tasks, a list of one task or more, is required'))
    ),
    ep_code_targets(Body, Targets),
    ep_code_method(Body, Method),
    ep_code_repairs(Body, Repairs),
    ep_code_name(Body, Name),
    ep_code_write_dir(Body, WriteDir),
    ep_code_replace(Body, Replace),
    ep_code_embed(Body, Embed),
    ep_code_rollback(Body, Rollback),
    ep_code_paths(Body, Paths),
    ep_code_commit(Body, CommitMsg),
    ep_code_budget(Body, b(BQ, BP, BI, BIS, BEC, BEL)),
    ep_code_int_field(Body, random_cases, 0, RandomCases),
    ep_code_int_field(Body, random_seed, 20261228, RandomSeed),
    ep_code_cache(Body, Cache, Refresh),
    ep_code_test(Body, TestCmd, TestTimeout),
    ep_restate_backend,
    ep_code_out_dir(Dir),
    Options = [out(Dir), method(Method), repairs(Repairs),
               targets(Targets), name(Name), write_dir(WriteDir),
               replace(Replace), embed(Embed),
               rollback_on_failure(Rollback), paths(Paths),
               commit_message(CommitMsg),
               questions(BQ), probes(BP), infer(BI),
               infer_seconds(BIS), check_edges(BEC), edge_limit(BEL),
               random_cases(RandomCases), random_seed(RandomSeed),
               cache(Cache), refresh_cache(Refresh),
               test_cmd(TestCmd), test_timeout(TestTimeout)],
    Bundle = json([tasks-Tasks]),
    workflow_bundle_run(Bundle, Options, Report),
    Report = wp_report(Pass, Quality, Usage, _Source, TotalSec, _Out),
    ep_code_get(Quality, tasks, [], TaskRows),
    ep_code_get(Quality, task_count, 0, TaskCount),
    ep_code_get(Quality, tasks_completed, 0, TaskCompleted),
    ep_code_get(Quality, test_pass, @(false), TestPassOut),
    ep_code_get(Quality, test, json([]), TestOut),
    ep_code_get(Quality, rolled_back, @(false), RolledBackOut),
    ep_code_get(Quality, git, json([]), GitOut),
    ep_code_get(Quality, git_committed, @(false), GitCommittedOut),
    ep_code_get(Quality, limits, json([]), BundleLimitsOut),
    ep_code_get(Quality, patch, json([]), PatchOut),
    ( Pass == true -> PassJ = @(true) ; PassJ = @(false) ),
    ( Rollback == true -> RollbackJ = @(true) ; RollbackJ = @(false) ),
    ResponseJson = json([tool-bugyguard, kind-bundle,
                         ok-PassJ,
                         tasks_requested-TaskCount,
                         tasks_completed-TaskCompleted,
                         tasks-TaskRows,
                         test_pass-TestPassOut, test-TestOut,
                         rolled_back-RolledBackOut,
                         git-GitOut, git_committed-GitCommittedOut,
                         limits-BundleLimitsOut, patch-PatchOut,
                         rollback_on_failure-RollbackJ,
                         quality-Quality, tokens-Usage,
                         total_seconds-TotalSec, artifacts-Dir,
                         write_dir-WriteDir]).

%% a task's own fields are read as the shared ones are, before the first task
%% runs: an unknown target is refused, and one alone, or `language', is its list
ep_tasks_own(Task0, Task) :-
    (   ( ep_json_get(Task0, targets, V), V \== [] ; ep_json_get(Task0, language, V), V \== '' )
    ->  ep_code_targets(Task0, Targets),
        ep_json_set(Task0, targets, Targets, Task)
    ;   Task = Task0
    ).

%% ---- bugyguard repository task route: POST /v1/bugyguard/task ---------

ep_task_run(Body, ResponseJson) :-
    ep_restate_backend,
    ep_code_out_dir(Dir),
    workflow_repo_task_run(Body, [out(Dir)], Report),
    Report = wp_report(Pass, Quality, Usage, _Source, TotalSec, _Out),
    ep_code_get(Quality, task_id, '', TaskId),
    ep_code_get(Quality, objective, '', Objective),
    ep_code_get(Quality, repository, '', Repository),
    ep_code_get(Quality, revision_before, '', RevBefore),
    ep_code_get(Quality, revision_after, '', RevAfter),
    ep_code_get(Quality, branch_before, '', BranchBefore),
    ep_code_get(Quality, branch_after, '', BranchAfter),
    ep_code_get(Quality, selection, @(null), Selection),
    ep_code_get(Quality, tasks_requested, 0, TaskCount),
    ep_code_get(Quality, tasks_completed, 0, TaskCompleted),
    ep_code_get(Quality, test_pass, @(false), TestPassOut),
    ep_code_get(Quality, test, json([]), TestOut),
    ep_code_get(Quality, rolled_back, @(false), RolledBackOut),
    ep_code_get(Quality, git_committed, @(false), GitCommittedOut),
    ep_code_get(Quality, git, json([]), GitOut),
    ep_code_get(Quality, error, '', ErrorOut),
    ep_code_get(Quality, patch, json([]), PatchOut),
    ep_code_get(Quality, repairs, json([]), RepairsOut),
    ep_code_get(Quality, regressions, json([]), RegressionsOut),
    ep_code_get(Quality, review, @(null), ReviewOut),
    ep_code_get(Quality, manifest, @(null), ManifestOut),
    ep_code_get(Quality, dry_run, @(false), DryRunOut),
    ep_code_get(Quality, target_unchanged, @(false), TargetUnchangedOut),
    ep_code_get(Quality, work_repo, '', WorkRepoOut),
    ep_code_get(Quality, workspace, '', WorkspaceOut),
    ep_code_get(Quality, target_workspace, '', TargetWorkspaceOut),
    ep_code_get(Quality, patch_apply_dir, '', PatchApplyDirOut),
    ep_code_read_json(Dir, 'task.json', TaskOut),
    ep_code_read_json(Dir, 'charter.json', CharterOut),
    ep_code_read_json(Dir, 'discovery.json', DiscoveryOut),
    ep_code_read_json(Dir, 'acceptance.json', AcceptanceOut),
    ( Pass == true -> PassJ = @(true) ; PassJ = @(false) ),
    ResponseJson = json([tool-bugyguard, kind-'repo-task',
                         ok-PassJ,
                         task_id-TaskId, objective-Objective,
                         repository-Repository,
                         revision_before-RevBefore,
                         revision_after-RevAfter,
                         branch_before-BranchBefore,
                         branch_after-BranchAfter,
                         selection-Selection,
                         tasks_requested-TaskCount,
                         tasks_completed-TaskCompleted,
                         test_pass-TestPassOut, test-TestOut,
                         rolled_back-RolledBackOut,
                         git_committed-GitCommittedOut,
                         git-GitOut, patch-PatchOut, repairs-RepairsOut,
                         regressions-RegressionsOut,
                         review-ReviewOut,
                         manifest-ManifestOut,
                         dry_run-DryRunOut,
                         target_unchanged-TargetUnchangedOut,
                         work_repo-WorkRepoOut, workspace-WorkspaceOut,
                         target_workspace-TargetWorkspaceOut,
                         patch_apply_dir-PatchApplyDirOut,
                         charter-CharterOut,
                         discovery-DiscoveryOut,
                         acceptance-AcceptanceOut, closure-TaskOut,
                         error-ErrorOut,
                         quality-Quality, tokens-Usage,
                         total_seconds-TotalSec, artifacts-Dir]).

%% ---- bugyguard independent review route: POST /v1/bugyguard/review ----

ep_review_run(Body, ResponseJson) :-
    ep_review_field(Body, run, '', R0),
    ep_review_field(Body, run_dir, '', R1),
    ( R0 \== '' -> RRaw = R0 ; RRaw = R1 ),
    ep_review_atom(RRaw, Run),
    ( Run \== '' -> true ; throw(ep_refused('run (or run_dir) is required')) ),
    ep_review_field(Body, out_file, '', O0),
    ep_review_atom(O0, OutFile),
    ep_review_field(Body, manifest, false, ManOpt),
    ep_code_bool(ManOpt, ManB),
    workflow_review_run(Run, [out_file(OutFile), manifest(ManB)], Report),
    Report = wp_report(Pass, Quality, _Usage, _Source, _Sec, _Out),
    ep_code_get(Quality, mode, '', Mode),
    ep_code_get(Quality, verdict, rejected, Verdict),
    ep_code_get(Quality, claimed_pass, @(false), ClaimedOut),
    ep_code_get(Quality, checks, [], Checks),
    ep_code_get(Quality, passed, 0, Passed),
    ep_code_get(Quality, failed, 0, Failed),
    ep_code_get(Quality, total_checks, 0, Total),
    ep_code_get(Quality, findings, [], Findings),
    ep_code_get(Quality, review_file, '', ReviewFile),
    ep_code_get(Quality, manifest_created, @(false), ManifestCreated),
    ep_code_get(Quality, manifest_file, '', ManifestFile),
    ep_code_get(Quality, manifest_file_count, 0, ManifestCount),
    ( Pass == true -> PassJ = @(true) ; PassJ = @(false) ),
    ResponseJson = json([tool-bugyguard, kind-review,
                         ok-PassJ, run-Run, mode-Mode, verdict-Verdict,
                         pass-PassJ, claimed_pass-ClaimedOut,
                         checks-Checks, passed-Passed, failed-Failed,
                         total_checks-Total, findings-Findings,
                         review_file-ReviewFile,
                         manifest_created-ManifestCreated,
                         manifest_file-ManifestFile,
                         manifest_file_count-ManifestCount]).

ep_review_field(Body, Key, Default, Value) :-
    ( ep_json_get(Body, Key, V0) -> Value = V0 ; Value = Default ).

ep_review_atom(X, A) :-
    ( atom(X) -> A = X
    ; string(X) -> atom_string(A, X)
    ; A = ''
    ).

%% ---- bugyguard semantic review route: POST /v1/bugyguard/semantic ----

ep_semantic_run(Body, ResponseJson) :-
    ep_review_field(Body, run, '', R0),
    ep_review_field(Body, run_dir, '', R1),
    ( R0 \== '' -> RRaw = R0 ; RRaw = R1 ),
    ep_review_atom(RRaw, Run),
    ( Run \== '' -> true ; throw(ep_refused('run (or run_dir) is required')) ),
    ep_review_field(Body, out_file, '', O0),
    ep_review_atom(O0, OutFile),
    ep_review_field(Body, probe_limit, 24, L0),
    ( integer(L0), L0 > 0 -> Limit = L0 ; Limit = 24 ),
    workflow_semantic_review_run(Run,
        [out_file(OutFile), probe_limit(Limit)], Report),
    Report = wp_report(Pass, Quality, _Usage, _Source, Sec, _Out),
    ep_code_get(Quality, target_kind, '', Kind),
    ep_code_get(Quality, status, rejected, Status),
    ep_code_get(Quality, independent, @(false), Independent),
    ep_code_get(Quality, independent_execution, @(false), IndExec),
    ep_code_get(Quality, independent_oracle, @(false), IndOracle),
    ep_code_get(Quality, external_acceptance, not_configured, ExtAcc),
    ep_code_get(Quality, checks, [], Checks),
    ep_code_get(Quality, probes, json([]), Probes),
    ep_code_get(Quality, unresolved_risks, [], Risks),
    ep_code_get(Quality, review_file, '', ReviewFile),
    ( Pass == true -> PassJ = @(true) ; PassJ = @(false) ),
    ResponseJson = json([tool-bugyguard, kind-'semantic-review',
                         ok-PassJ, run-Run,
                         target_kind-Kind, status-Status, pass-PassJ,
                         independent-Independent,
                         independent_execution-IndExec,
                         independent_oracle-IndOracle,
                         external_acceptance-ExtAcc, checks-Checks,
                         probes-Probes, unresolved_risks-Risks,
                         review_file-ReviewFile, seconds-Sec]).

%% ---- bugyguard artifact manifest route: POST /v1/bugyguard/manifest -

ep_manifest_run(Body, ResponseJson) :-
    ep_review_field(Body, dir, '', D0), ep_review_atom(D0, Dir0),
    ep_review_field(Body, run, '', R0), ep_review_atom(R0, Run0),
    ( Dir0 \== '' -> Dir = Dir0 ; Dir = Run0 ),
    ep_review_field(Body, manifest, '', M0), ep_review_atom(M0, Manifest),
    ep_review_field(Body, base, '', B0), ep_review_atom(B0, Base0),
    ep_review_field(Body, base_manifest, '', B1), ep_review_atom(B1, Base1),
    ( Base0 \== '' -> Base = Base0 ; Base = Base1 ),
    ep_review_field(Body, action, verify, A0), ep_review_atom(A0, Action),
    ep_review_field(Body, ignore, [], IgnRaw),
    ep_manifest_ignore_list(IgnRaw, Ignore),
    ep_restate_backend,
    ep_tool_out(Action, OutDir, 'summary.json', SummaryFile),
    ep_manifest_options(Dir, Manifest, Action, Ignore, Base, Opts0),
    Options = [out(OutDir)|Opts0],
    workflow_manifest_run(Options, Report),
    Report = wp_report(Pass, Q, _Usage, _Source, TotalSec, _Out),
    ep_code_get(Q, action, '', ActionOut),
    ep_code_get(Q, root, '', RootOut),
    ep_code_get(Q, manifest, '', ManifestOut),
    ep_code_get(Q, manifest_exists, @(false), ManifestExists),
    ep_code_get(Q, ignored, [], IgnoredOut),
    ep_code_get(Q, file_count, 0, FileCount),
    ep_code_get(Q, total_bytes, 0, TotalBytes),
    ep_code_get(Q, verified, 0, Verified),
    ep_code_get(Q, missing, 0, Missing),
    ep_code_get(Q, changed, 0, Changed),
    ep_code_get(Q, extra, 0, Extra),
    ep_code_get(Q, missing_files, [], MissingFiles),
    ep_code_get(Q, changed_files, [], ChangedFiles),
    ep_code_get(Q, extra_files, [], ExtraFiles),
    ep_code_get(Q, files, [], Files),
    ep_code_get(Q, base, '', BaseOut),
    ep_code_get(Q, base_exists, @(false), BaseExistsOut),
    ep_code_get(Q, base_file_count, 0, BaseFileCountOut),
    ep_code_get(Q, base_total_bytes, 0, BaseTotalBytesOut),
    ep_code_get(Q, added, 0, AddedOut),
    ep_code_get(Q, removed, 0, RemovedOut),
    ep_code_get(Q, unchanged, 0, UnchangedOut),
    ep_code_get(Q, identical, @(false), IdenticalOut),
    ep_code_get(Q, added_files, [], AddedFilesOut),
    ep_code_get(Q, removed_files, [], RemovedFilesOut),
    ep_code_get(Q, error, '', Error),
    ( Pass == true -> PassJ = @(true) ; PassJ = @(false) ),
    ResponseJson = json([tool-bugyguard, kind-manifest,
                         ok-PassJ,
                         action-ActionOut, root-RootOut,
                         manifest-ManifestOut,
                         manifest_exists-ManifestExists,
                         ignored-IgnoredOut,
                         base-BaseOut, base_exists-BaseExistsOut,
                         base_file_count-BaseFileCountOut,
                         base_total_bytes-BaseTotalBytesOut,
                         added-AddedOut, removed-RemovedOut,
                         unchanged-UnchangedOut, identical-IdenticalOut,
                         added_files-AddedFilesOut,
                         removed_files-RemovedFilesOut,
                         file_count-FileCount, total_bytes-TotalBytes,
                         verified-Verified, missing-Missing,
                         changed-Changed, extra-Extra,
                         missing_files-MissingFiles,
                         changed_files-ChangedFiles,
                         extra_files-ExtraFiles, files-Files,
                         error-Error, total_seconds-TotalSec,
                         artifacts-OutDir, manifest_file-ManifestOut,
                         summary_file-SummaryFile]).

ep_manifest_options(Dir, Manifest, Action, Ignore, Base, Opts) :-
    findall(O,
            ( member(O, [dir(Dir), manifest(Manifest), action(Action),
                         ignore(Ignore), base(Base)]),
              ep_manifest_opt_keep(O)
            ),
            Opts0),
    ( memberchk(action(_), Opts0) -> Opts = Opts0
    ; Opts = [action(verify)|Opts0]
    ).

ep_manifest_ignore_list(Raw, Ignore) :-
    (   is_list(Raw)
    ->  findall(A,
                ( member(X, Raw),
                  ep_review_atom(X, A),
                  A \== ''
                ),
                Ignore)
    ;   Ignore = []
    ).

ep_manifest_opt_keep(dir(D)) :- D \== ''.
ep_manifest_opt_keep(manifest(M)) :- M \== ''.
ep_manifest_opt_keep(action(A)) :- A \== ''.
ep_manifest_opt_keep(ignore(L)) :- L \== [].
ep_manifest_opt_keep(base(B)) :- B \== ''.

%% ---- bugyguard NOTDONE board route: POST /v1/bugyguard/notdone ------

ep_notdone_run(Body, ResponseJson) :-
    ep_review_field(Body, file, '', File0), ep_review_atom(File0, File),
    ep_review_field(Body, repo, '', Repo0), ep_review_atom(Repo0, Repo),
    ep_review_field(Body, action, list, A0), ep_review_atom(A0, Action),
    ep_review_field(Body, query, '', Q0), ep_review_atom(Q0, Query),
    ep_review_field(Body, id, '', Id0), ep_review_atom(Id0, Id),
    ep_notdone_number(Body, index, 0, Index),
    ep_notdone_number(Body, limit, 200, Limit),
    ep_restate_backend,
    ep_tool_out(Action, Dir, 'summary.json', SummaryFile),
    ep_notdone_options(File, Repo, Action, Query, Id, Index, Limit,
                       Opts0),
    Options = [out(Dir)|Opts0],
    workflow_notdone_run(Options, Report),
    Report = wp_report(Pass, Q, _Usage, _Source, TotalSec, _Out),
    ep_code_get(Q, action, '', ActionOut),
    ep_code_get(Q, file, '', FileOut),
    ep_code_get(Q, file_exists, @(false), FileExists),
    ep_code_get(Q, file_lines, 0, FileLines),
    ep_code_get(Q, total, 0, Total),
    ep_code_get(Q, matched, 0, Matched),
    ep_code_get(Q, count, 0, Count),
    ep_code_get(Q, limit, 200, LimitOut),
    ep_code_get(Q, query, '', QueryOut),
    ep_code_get(Q, id, '', IdOut),
    ep_code_get(Q, index, 0, IndexOut),
    ep_code_get(Q, items, [], Items),
    ep_code_get(Q, selected, @(null), Selected),
    ep_code_get(Q, error, '', Error),
    ( Pass == true -> PassJ = @(true) ; PassJ = @(false) ),
    ResponseJson = json([tool-bugyguard, kind-notdone,
                         ok-PassJ,
                         action-ActionOut, file-FileOut,
                         file_exists-FileExists, file_lines-FileLines,
                         total-Total, matched-Matched, count-Count,
                         limit-LimitOut, query-QueryOut, id-IdOut,
                         index-IndexOut, items-Items, selected-Selected,
                         error-Error, total_seconds-TotalSec,
                         artifacts-Dir, summary_file-SummaryFile]).

%% Another value read as not given would select another item.
ep_notdone_number(Body, Key, Default, N) :-
    ep_review_field(Body, Key, Default, V0),
    ( V0 == @(null) -> V = Default ; V = V0 ),
    (   integer(V), V >= 0 -> N = V
    ;   format(atom(Why), '~w must be a whole number of 0 or more', [Key]),
        throw(ep_refused(Why))
    ).

ep_notdone_options(File, Repo, Action, Query, Id, Index, Limit, Opts) :-
    findall(O,
            ( member(O, [file(File), repo(Repo), action(Action),
                         query(Query), id(Id), index(Index),
                         limit(Limit)]),
              ep_notdone_opt_keep(O)
            ),
            Opts0),
    ( memberchk(action(_), Opts0) -> Opts = Opts0
    ; Opts = [action(list)|Opts0]
    ).

ep_notdone_opt_keep(file(F)) :- F \== ''.
ep_notdone_opt_keep(repo(R)) :- R \== ''.
ep_notdone_opt_keep(action(A)) :- A \== ''.
ep_notdone_opt_keep(query(Q)) :- Q \== ''.
ep_notdone_opt_keep(id(I)) :- I \== ''.
ep_notdone_opt_keep(index(I)) :- I > 0.
ep_notdone_opt_keep(limit(_)).

%% ---- bugyguard patch apply route: POST /v1/bugyguard/apply -----------

ep_apply_run(Body, ResponseJson) :-
    ep_restate_backend,
    ep_code_out_dir(Dir),
    workflow_patch_apply(Body, [out(Dir)], Report),
    Report = wp_report(Pass, Q, Usage, _Source, TotalSec, _Out),
    ep_code_get(Q, source_run, '', SourceRun),
    ep_code_get(Q, repo, '', Repo),
    ep_code_get(Q, apply_dir, '', ApplyDir),
    ep_code_get(Q, workspace, '', Workspace),
    ep_code_get(Q, dry_run, @(false), DryRunOut),
    ep_code_get(Q, target_unchanged, @(false), TargetUnchangedOut),
    ep_code_get(Q, work_repo, '', WorkRepoOut),
    ep_code_get(Q, target_workspace, '', TargetWorkspaceOut),
    ep_code_get(Q, revision_before, '', RevB),
    ep_code_get(Q, revision_after, '', RevA),
    ep_code_get(Q, branch_before, '', BranchB),
    ep_code_get(Q, branch_after, '', BranchA),
    ep_code_get(Q, files, [], Files),
    ep_code_get(Q, applied, @(false), AppliedOut),
    ep_code_get(Q, verified, @(false), VerifiedOut),
    ep_code_get(Q, test_pass, @(false), TestPass),
    ep_code_get(Q, test, json([]), Test),
    ep_code_get(Q, acceptance, json([]), Acceptance),
    ep_code_get(Q, acceptance_pass, @(false), AcceptancePass),
    ep_code_get(Q, rolled_back, @(false), RolledBack),
    ep_code_get(Q, rollback, [], Rollback),
    ep_code_get(Q, git, json([]), Git),
    ep_code_get(Q, git_committed, @(false), GitCommitted),
    ep_code_get(Q, source_review, json([]), SourceReviewOut),
    ep_code_get(Q, source_review_required, @(false), SourceReviewReqOut),
    ep_code_get(Q, regressions, json([]), RegressionsOut),
    ep_code_get(Q, review, @(null), ReviewOut),
    ep_code_get(Q, manifest, @(null), ManifestOut),
    ep_code_get(Q, error, '', Error),
    ( Pass == true -> PassJ = @(true) ; PassJ = @(false) ),
    ResponseJson = json([tool-bugyguard, kind-'patch-apply',
                         ok-PassJ,
                         source_run-SourceRun, repo-Repo,
                         apply_dir-ApplyDir, workspace-Workspace,
                         dry_run-DryRunOut,
                         target_unchanged-TargetUnchangedOut,
                         work_repo-WorkRepoOut,
                         target_workspace-TargetWorkspaceOut,
                         revision_before-RevB, revision_after-RevA,
                         branch_before-BranchB, branch_after-BranchA,
                         files-Files, applied-AppliedOut,
                         verified-VerifiedOut,
                         test_pass-TestPass, test-Test,
                         acceptance-Acceptance,
                         acceptance_pass-AcceptancePass,
                         rolled_back-RolledBack, rollback-Rollback,
                         git-Git, git_committed-GitCommitted,
                         source_review-SourceReviewOut,
                         source_review_required-SourceReviewReqOut,
                         regressions-RegressionsOut, review-ReviewOut,
                         manifest-ManifestOut,
                         error-Error, quality-Q, tokens-Usage,
                         total_seconds-TotalSec, artifacts-Dir]).

%% ---- bugyguard patch batch route: POST /v1/bugyguard/batch ---------

ep_batch_run(Body, ResponseJson) :-
    ep_restate_backend,
    ep_code_out_dir(Dir),
    workflow_patch_batch_run(Body, [out(Dir)], Report),
    Report = wp_report(Pass, Q, Usage, _Source, TotalSec, _Out),
    ep_code_get(Q, source_runs, [], SourceRuns),
    ep_code_get(Q, source_count, 0, SourceCount),
    ep_code_get(Q, sources, [], Sources),
    ep_code_get(Q, repo, '', Repo),
    ep_code_get(Q, apply_dir, '', ApplyDir),
    ep_code_get(Q, test_dir, '', TestDir),
    ep_code_get(Q, workspace, '', Workspace),
    ep_code_get(Q, dry_run, @(false), DryRunOut),
    ep_code_get(Q, target_unchanged, @(false), TargetUnchangedOut),
    ep_code_get(Q, work_repo, '', WorkRepoOut),
    ep_code_get(Q, target_workspace, '', TargetWorkspaceOut),
    ep_code_get(Q, revision_before, '', RevB),
    ep_code_get(Q, revision_after, '', RevA),
    ep_code_get(Q, branch_before, '', BranchB),
    ep_code_get(Q, branch_after, '', BranchA),
    ep_code_get(Q, files, [], Files),
    ep_code_get(Q, applied, @(false), AppliedOut),
    ep_code_get(Q, verified, @(false), VerifiedOut),
    ep_code_get(Q, test_pass, @(false), TestPass),
    ep_code_get(Q, test, json([]), Test),
    ep_code_get(Q, acceptance, json([]), Acceptance),
    ep_code_get(Q, acceptance_pass, @(false), AcceptancePass),
    ep_code_get(Q, rolled_back, @(false), RolledBack),
    ep_code_get(Q, rollback, [], Rollback),
    ep_code_get(Q, git, json([]), Git),
    ep_code_get(Q, git_committed, @(false), GitCommitted),
    ep_code_get(Q, source_review, json([]), SourceReviewOut),
    ep_code_get(Q, source_review_required, @(false), SourceReviewReqOut),
    ep_code_get(Q, regressions, json([]), RegressionsOut),
    ep_code_get(Q, review, @(null), ReviewOut),
    ep_code_get(Q, manifest, @(null), ManifestOut),
    ep_code_get(Q, error, '', Error),
    ( Pass == true -> PassJ = @(true) ; PassJ = @(false) ),
    ResponseJson = json([tool-bugyguard, kind-'patch-batch',
                         ok-PassJ,
                         source_runs-SourceRuns,
                         source_count-SourceCount, sources-Sources,
                         repo-Repo, apply_dir-ApplyDir, test_dir-TestDir,
                         workspace-Workspace, dry_run-DryRunOut,
                         target_unchanged-TargetUnchangedOut,
                         work_repo-WorkRepoOut,
                         target_workspace-TargetWorkspaceOut,
                         revision_before-RevB, revision_after-RevA,
                         branch_before-BranchB, branch_after-BranchA,
                         files-Files, applied-AppliedOut,
                         verified-VerifiedOut,
                         test_pass-TestPass, test-Test,
                         acceptance-Acceptance,
                         acceptance_pass-AcceptancePass,
                         rolled_back-RolledBack, rollback-Rollback,
                         git-Git, git_committed-GitCommitted,
                         source_review-SourceReviewOut,
                         source_review_required-SourceReviewReqOut,
                         regressions-RegressionsOut, review-ReviewOut,
                         manifest-ManifestOut,
                         error-Error, quality-Q, tokens-Usage,
                         total_seconds-TotalSec, artifacts-Dir]).

%% ---- bugyguard benchmark campaign route: POST /v1/bugyguard/bench ---

ep_bench_run(Body, ResponseJson) :-
    ep_restate_backend,
    ep_code_out_dir(Dir),
    ep_bench_names_field(Body, only, Only),
    ep_bench_names_field(Body, skip, Skip),
    ep_bench_bool_field(Body, fail_fast, FailFast),
    ( Only == [] -> OO = [] ; OO = [only(Only)] ),
    ( Skip == [] -> SS = [] ; SS = [skip(Skip)] ),
    ( FailFast == true -> FF = [fail_fast(true)] ; FF = [] ),
    append([out(Dir)], OO, O1),
    append(O1, SS, O2),
    append(O2, FF, Options),
    workflow_campaign_run(Body, Options, Report),
    Report = wp_report(Pass, Q, Usage, _Source, TotalSec, _Out),
    ep_code_get(Q, name, '', Name),
    ep_code_get(Q, model, @(null), ModelOut),
    ep_code_get(Q, effort_refused, @(false), RefusedOut),
    ep_code_get(Q, repeat, 0, Repeat),
    ep_code_get(Q, task_count, 0, TaskCount),
    ep_code_get(Q, total_tasks, 0, TotalTasks),
    ep_code_get(Q, passed, 0, Passed),
    ep_code_get(Q, failed, 0, Failed),
    ep_code_get(Q, pass_rate, 0, PassRateOut),
    ep_code_get(Q, min_pass_rate, 1, MinPassRateOut),
    ep_code_get(Q, tasks, [], Summaries),
    ep_code_get(Q, pairs, [], Pairs),
    ep_code_get(Q, rows, [], Rows),
    ep_code_get(Q, review_metrics, json([]), ReviewMetrics),
    ep_code_get(Q, resume, @(null), ResumeOut),
    ep_code_get(Q, filters, json([]), FiltersOut),
    ep_code_get(Q, manifest, @(null), ManifestOut),
    ep_code_get(Q, fail_fast, @(false), FailFastOut),
    ep_code_get(Q, stopped_early, @(false), StoppedEarlyOut),
    ep_code_get(Q, expected_tasks, 0, ExpectedTasksOut),
    ep_code_get(Q, totals, json([]), Totals),
    ep_code_get(Q, baseline, @(null), Baseline),
    ep_code_get(Q, error, '', Error),
    ( Pass == true -> PassJ = @(true) ; PassJ = @(false) ),
    format(atom(CampaignFile), '~w/campaign.json', [Dir]),
    ResponseJson = json([tool-bugyguard, kind-campaign,
                         ok-PassJ,
                         name-Name, model-ModelOut,
                         effort_refused-RefusedOut, repeat-Repeat,
                         task_count-TaskCount, total_tasks-TotalTasks,
                         passed-Passed, failed-Failed,
                         pass_rate-PassRateOut,
                         min_pass_rate-MinPassRateOut,
                         tasks-Summaries, pairs-Pairs,
                         rows-Rows, review_metrics-ReviewMetrics,
                         resume-ResumeOut, filters-FiltersOut,
                         manifest-ManifestOut,
                         fail_fast-FailFastOut,
                         stopped_early-StoppedEarlyOut,
                         expected_tasks-ExpectedTasksOut,
                         totals-Totals,
                         baseline-Baseline, error-Error,
                         tokens-Usage, total_seconds-TotalSec,
                         artifacts-Dir, campaign_file-CampaignFile]).

ep_bench_bool_field(Body, Key, Value) :-
    (   ep_json_get(Body, Key, V),
        ( V == @(true) -> B = true
        ; V == @(false) -> B = false
        ; V == true -> B = true
        ; V == false -> B = false
        ; fail
        )
    ->  Value = B
    ;   Value = false
    ).

ep_bench_names_field(Body, Key, Names) :-
    ep_review_field(Body, Key, [], Raw),
    (   is_list(Raw)
    ->  findall(A,
                ( member(X, Raw),
                  ep_review_atom(X, A),
                  A \== ''
                ),
                Names)
    ;   ( atom(Raw) ; string(Raw) )
    ->  ep_review_atom(Raw, A),
        atom_string(A, S),
        split_string(S, ",", " \t", Parts0),
        findall(P,
                ( member(X, Parts0),
                  atom_string(P, X),
                  P \== ''
                ),
                Names)
    ;   Names = []
    ).

%% ---- bugyguard benchmark suite route: POST /v1/bugyguard/suite ----

ep_suite_bool_field(Body, Key, Default, B) :-
    ep_review_field(Body, Key, Default, V),
    ( memberchk(V, [@(true), true, on, yes, 'true']) -> B = true
    ; memberchk(V, [@(false), false, off, no, 'false']) -> B = false
    ; B = Default
    ).

ep_suite_run(Body, ResponseJson) :-
    ep_review_field(Body, action, list, A0), ep_review_atom(A0, Action),
    ep_review_field(Body, difficulty, all, D0), ep_review_atom(D0, Difficulty),
    ep_review_field(Body, category, '', C0), ep_review_atom(C0, Category),
    ep_review_field(Body, id, '', I0), ep_review_atom(I0, Id),
    ep_review_field(Body, name, 'bugyguard-evm-suite', N0),
    ep_review_atom(N0, Name),
    %% the suite refuses a number that it cannot use
    ep_review_field(Body, limit, 0, Limit),
    ep_review_field(Body, repeat, 1, Repeat),
    ep_review_field(Body, repairs, 2, Repairs),
    ep_review_field(Body, test_repairs, 0, TestRepairs),
    ep_review_field(Body, suite_file, '', F0), ep_review_atom(F0, F1),
    ( F1 \== '' -> FOpt = [suite_file(F1)] ; FOpt = [] ),
    ep_review_field(Body, campaign, '', Cm0), ep_review_atom(Cm0, CmA),
    ep_review_field(Body, campaign_file, '', CmB0), ep_review_atom(CmB0, CmB),
    ( CmA \== '' -> Campaign = CmA ; Campaign = CmB ),
    ep_review_field(Body, resume, '', Rs0), ep_review_atom(Rs0, RsA),
    ep_review_field(Body, resume_file, '', RsB0), ep_review_atom(RsB0, RsB),
    ( RsA \== '' -> Resume = RsA ; Resume = RsB ),
    ep_suite_bool_field(Body, fail_fast, false, FailFast),
    ep_suite_bool_field(Body, review, true, ReviewB),
    ep_suite_bool_field(Body, cache, false, CacheB),
    ep_suite_bool_field(Body, manifest, true, ManifestB),
    ep_restate_backend,
    ep_tool_out(Action, Dir, 'summary.json', SummaryFile),
    append(FOpt, [action(Action), difficulty(Difficulty),
                  category(Category), id(Id), limit(Limit),
                  name(Name), repeat(Repeat), repairs(Repairs),
                  test_repairs(TestRepairs),
                  campaign(Campaign), review(ReviewB), cache(CacheB),
                  manifest(ManifestB), out(Dir)], O0),
    ( Resume \== '' -> append(O0, [resume(Resume)], O1) ; O1 = O0 ),
    ( FailFast == true -> append(O1, [fail_fast(true)], Options)
    ; Options = O1
    ),
    workflow_bench_suite_run(Options, Report),
    Report = wp_report(Pass, Q, _Usage, _Source, TotalSec, _Out),
    ep_code_get(Q, action, '', ActionOut),
    ep_code_get(Q, bank_file, '', BankFile),
    ep_code_get(Q, difficulty, '', DifficultyOut),
    ep_code_get(Q, category, '', CategoryOut),
    ep_code_get(Q, id, '', IdOut),
    ep_code_get(Q, limit, 0, LimitOut),
    ep_code_get(Q, total, 0, Total),
    ep_code_get(Q, matched, 0, Matched),
    ep_code_get(Q, selected, 0, Selected),
    ep_code_get(Q, suite_name, '', SuiteName),
    ep_code_get(Q, suite_file, '', SuiteFileOut),
    ep_code_get(Q, tests_dir, '', TestsDir),
    ep_code_get(Q, exported, 0, Exported),
    ep_code_get(Q, validated, 0, Validated),
    ep_code_get(Q, failed, -1, Failed),
    ep_code_get(Q, validation, [], Validation),
    ep_code_get(Q, tasks, [], Tasks),
    ep_code_get(Q, campaign_file, '', CampaignFileOut),
    ep_code_get(Q, campaign_name, '', CampaignNameOut),
    ep_code_get(Q, campaign_pass, @(false), CampaignPassOut),
    ep_code_get(Q, report_rows, 0, ReportRowsOut),
    ep_code_get(Q, e_rows, 0, ERowsOut),
    ep_code_get(Q, m_rows, 0, MRowsOut),
    ep_code_get(Q, e_passed, 0, EPassedOut),
    ep_code_get(Q, m_passed, 0, MPassedOut),
    ep_code_get(Q, e_accepted, 0, EAcceptedOut),
    ep_code_get(Q, m_accepted, 0, MAcceptedOut),
    ep_code_get(Q, e_pass_rate, 0, ERateOut),
    ep_code_get(Q, m_pass_rate, 0, MRateOut),
    findall(K-V, ( member(K-D, [model- @(null), effort_refused- @(false),
                                bank_version-'', test_repairs-0,
                                e_answered-0, m_answered-0,
                                e_no_reply-0, m_no_reply-0]),
                   ep_code_get(Q, K, D, V) ), ArmFields),
    ep_code_get(Q, difficulties, [], DifficultiesOut),
    ep_code_get(Q, categories, [], CategoriesOut),
    ep_code_get(Q, report_tasks, [], ReportTasksOut),
    ep_code_get(Q, failures, [], FailuresOut),
    ep_code_get(Q, unmatched, [], UnmatchedOut),
    ep_code_get(Q, report_file, '', ReportFileOut),
    ep_code_get(Q, markdown_file, '', MarkdownFileOut),
    ( Pass == true -> PassJ = @(true) ; PassJ = @(false) ),
    SuiteFields = [      action-ActionOut, bank_file-BankFile,
                         difficulty-DifficultyOut,
                         category-CategoryOut, id-IdOut,
                         limit-LimitOut, total-Total,
                         matched-Matched, selected-Selected,
                         suite_name-SuiteName, suite_file-SuiteFileOut,
                         tests_dir-TestsDir,
                         exported-Exported, validated-Validated,
                         failed-Failed, validation-Validation,
                         tasks-Tasks,
                         campaign_file-CampaignFileOut,
                         campaign_name-CampaignNameOut,
                         campaign_pass-CampaignPassOut,
                         report_rows-ReportRowsOut,
                         e_rows-ERowsOut, m_rows-MRowsOut,
                         e_passed-EPassedOut, m_passed-MPassedOut,
                         e_accepted-EAcceptedOut, m_accepted-MAcceptedOut,
                         e_pass_rate-ERateOut, m_pass_rate-MRateOut,
                         difficulties-DifficultiesOut,
                         categories-CategoriesOut,
                         report_tasks-ReportTasksOut,
                         failures-FailuresOut, unmatched-UnmatchedOut,
                         report_file-ReportFileOut,
                         markdown_file-MarkdownFileOut,
                         total_seconds-TotalSec,
                         artifacts-Dir, summary_file-SummaryFile],
    append([[tool-bugyguard, kind-suite, ok-PassJ], ArmFields, SuiteFields], Fields),
    ResponseJson = json(Fields).

%% ---- bugyguard master contract route: POST /v1/bugyguard/master ----

ep_master_run(Body, ResponseJson) :-
    ep_review_field(Body, action, validate, A0),
    ep_review_atom(A0, Action0),
    downcase_atom(Action0, Action),
    ( memberchk(Action, [list, export, validate, run]) -> true ; throw(ep_refused('action must be list, export, validate or run')) ),
    ep_review_field(Body, id, '', I0),
    ep_review_atom(I0, Id),
    ep_code_out_dir(Dir),
    format(atom(SummaryFile), '~w/summary.json', [Dir]),
    ( Id == '' -> IdOpts = [] ; IdOpts = [id(Id)] ),
    append([out(Dir), action(Action)], IdOpts, Options),
    workflow_master_run(Options, Report),
    Report = wp_report(Pass, Q, _Usage, _Source, TotalSec, _Out),
    ep_code_get(Q, selected, 0, Selected),
    ep_code_get(Q, exported, 0, Exported),
    ep_code_get(Q, validated, 0, Validated),
    ep_code_get(Q, failed, -1, Failed),
    ep_code_get(Q, tasks, [], Rows),
    ( Pass == true -> PassJ = @(true) ; PassJ = @(false) ),
    ResponseJson = json([tool-bugyguard, kind-'master-contracts',
                         ok-PassJ,
                         action-Action, selected-Selected,
                         exported-Exported, validated-Validated,
                         failed-Failed, tasks-Rows, artifacts-Dir,
                         summary_file-SummaryFile,
                         total_seconds-TotalSec]).

%% ---- bugyguard history ledger route: POST /v1/bugyguard/history -------

ep_history_run(Body, ResponseJson) :-
    ep_review_field(Body, file, '', File0),
    ep_review_atom(File0, File),
    ep_review_field(Body, limit, 10, L0),
    ( integer(L0), L0 >= 0 -> Limit = L0 ; Limit = 10 ),
    ep_review_field(Body, action, stats, Act0), ep_review_atom(Act0, Action),
    ep_store_named(Body, Action, [file], [kind, repo, task_id, task, dry_run, pass, failed, since, until]),
    ep_review_field(Body, export_file, '', Ex0), ep_review_atom(Ex0, ExportFile),
    ep_review_field(Body, kind, '', Kind),
    ep_review_field(Body, repo, '', Repo),
    ep_history_task_field(Body, Task),
    ep_history_bool_field(Body, dry_run, DryOpt),
    ep_history_pass_field(Body, PassOpt),
    ep_history_num_field(Body, since, SinceOpt),
    ep_history_num_field(Body, until, UntilOpt),
    ep_restate_backend,
    ep_tool_out(Action, Dir, 'history.json', HistFile),
    ep_history_filter_opts(Kind, Repo, Task, DryOpt, PassOpt,
                           SinceOpt, UntilOpt, FOpts0),
    ( Action == '' -> FOpts = FOpts0 ; FOpts = [action(Action)|FOpts0] ),
    ( File == ''
    -> Options0 = FOpts
    ; Options0 = [history_file(File)|FOpts]
    ),
    append([out(Dir), limit(Limit), export_file(ExportFile)], Options0, Options),
    workflow_history_run(Options, Report),
    Report = wp_report(Pass, Q, _Usage, _Source, TotalSec, _Out),
    ep_code_get(Q, file, '', FileOut),
    ep_code_get(Q, file_exists, @(false), FileExists),
    ep_code_get(Q, scanned, 0, Scanned),
    ep_code_get(Q, entries, 0, Entries),
    ep_code_get(Q, filtered_out, 0, FilteredOut),
    ep_code_get(Q, runs, 0, Runs),
    ep_code_get(Q, action, '', ActionOut),
    ep_code_get(Q, invalid, 0, Invalid),
    ep_code_get(Q, removed, 0, Removed),
    ep_code_get(Q, remaining, 0, Remaining),
    ep_code_get(Q, remaining_lines, 0, RemainingLines),
    ep_code_get(Q, backup_path, '', BackupPath),
    ep_code_get(Q, passed, 0, Passed),
    ep_code_get(Q, failed, 0, Failed),
    ep_code_get(Q, pass_rate, 0, PassRate),
    ep_code_get(Q, filters, json([]), Filters),
    ep_code_get(Q, dry_runs, json([]), DryRuns),
    ep_code_get(Q, metrics, json([]), Metrics),
    ep_code_get(Q, cache, [], Cache),
    ep_code_get(Q, sources, [], Sources),
    ep_code_get(Q, kinds, [], Kinds),
    ep_code_get(Q, review, json([]), Review),
    ep_code_get(Q, repairs, json([]), Repairs),
    ep_code_get(Q, regressions, json([]), Regressions),
    ep_code_get(Q, records, [], RecordsOut),
    ep_code_get(Q, export_file, '', ExportFileOut),
    ep_code_get(Q, export_exists, @(false), ExportExistsOut),
    ep_code_get(Q, exported, 0, ExportedOut),
    ep_code_get(Q, recent, [], Recent),
    ( Pass == true -> PassJ = @(true) ; PassJ = @(false) ),
    ResponseJson = json([tool-bugyguard, kind-history,
                         ok-PassJ,
                         file-FileOut, file_exists-FileExists,
                         action-ActionOut,
                         scanned-Scanned, entries-Entries,
                         filtered_out-FilteredOut, runs-Runs,
                         removed-Removed, remaining-Remaining,
                         remaining_lines-RemainingLines,
                         backup_path-BackupPath,
                         invalid-Invalid, passed-Passed, failed-Failed,
                         pass_rate-PassRate, filters-Filters,
                         dry_runs-DryRuns,
                         metrics-Metrics, cache-Cache, sources-Sources,
                         kinds-Kinds, review-Review, repairs-Repairs,
                         regressions-Regressions, records-RecordsOut,
                         export_file-ExportFileOut,
                         export_exists-ExportExistsOut,
                         exported-ExportedOut, recent-Recent,
                         total_seconds-TotalSec, artifacts-Dir,
                         history_file-HistFile]).

%% ep_store_named(+Body, +Action, +Files, +Filters): a file that is no text
%% is refused: read as none it would be the user's own store. So is a clear
%% with an empty text, the value that a client did not have: read as no
%% filter it would remove every entry.
ep_store_named(Body, Action, Files, Filters) :-
    (   member(K, Files), ep_json_get(Body, K, V),
        V \== @(null), \+ atom(V), \+ string(V)
    ->  format(atom(Why), '~w must be a path, not ~q', [K, V]),
        throw(ep_refused(Why))
    ;   downcase_atom(Action, clear), append(Files, Filters, Keys),
        member(K1, Keys), ep_json_get(Body, K1, V1),
        ( atom(V1) ; string(V1) ), ep_review_atom(V1, '')
    ->  format(atom(Why1), '~w is empty: give it a value, or leave it out', [K1]),
        throw(ep_refused(Why1))
    ;   true
    ).

%% A filter's value goes on as it came, and what it cannot be is the
%% ledger's to refuse: a filter dropped here makes a clear remove every entry.
ep_history_task_field(Body, Task) :-
    ep_review_field(Body, task_id, '', T0),
    (   T0 \== '', T0 \== @(null)
    ->  Task = T0
    ;   ep_review_field(Body, task, '', Task)
    ).

ep_history_bool_field(Body, Key, Value) :-
    (   ep_json_get(Body, Key, V), V \== @(null)
    ->  ( V == @(true) -> Value = true
        ; V == @(false) -> Value = false
        ; Value = V
        )
    ;   Value = none
    ).

ep_history_pass_field(Body, Value) :-
    ep_history_bool_field(Body, pass, P),
    (   P \== none
    ->  Value = P
    ;   ep_history_bool_field(Body, failed, F),
        (   F == true -> Value = false
        ;   F == false -> Value = true
        ;   Value = F
        )
    ).

ep_history_num_field(Body, Key, Value) :-
    (   ep_json_get(Body, Key, V), V \== @(null)
    ->  Value = V
    ;   Value = none
    ).

ep_history_filter_opts(Kind, Repo, Task, DryOpt, PassOpt, SinceOpt,
                       UntilOpt, Opts) :-
    findall(O,
            ( member(O, [kind(Kind), repo(Repo), task_id(Task),
                         dry_run(DryOpt), pass(PassOpt),
                         since(SinceOpt), until(UntilOpt)]),
              ep_history_opt_keep(O)
            ),
            Opts).

ep_history_opt_keep(kind(K)) :- K \== ''.
ep_history_opt_keep(repo(R)) :- R \== ''.
ep_history_opt_keep(task_id(T)) :- T \== ''.
ep_history_opt_keep(dry_run(D)) :- D \== none.
ep_history_opt_keep(pass(P)) :- P \== none.
ep_history_opt_keep(since(S)) :- S \== none.
ep_history_opt_keep(until(U)) :- U \== none.

%% ---- bugyguard regression corpus route: POST /v1/bugyguard/regressions -

ep_regressions_run(Body, ResponseJson) :-
    ep_review_field(Body, action, stats, A0),
    ep_review_atom(A0, Action),
    ep_store_named(Body, Action, [file, regression_file], [repo, task_id]),
    ep_review_field(Body, file, '', F0),
    ep_review_atom(F0, File0),
    ep_review_field(Body, regression_file, '', F1),
    ep_review_atom(F1, File1),
    ( File0 \== '' -> File = File0 ; File = File1 ),
    ep_review_field(Body, repo, '', Repo),
    ep_review_field(Body, task_id, '', TaskId),
    ep_review_field(Body, export_file, '', EX0),
    ep_review_atom(EX0, ExportFile),
    ep_review_field(Body, import_file, '', IM0),
    ep_review_atom(IM0, ImportFile),
    ep_review_field(Body, limit, none, L0),
    ( integer(L0), L0 >= 0 -> LOpts = [limit(L0)] ; LOpts = [] ),
    ep_review_field(Body, timeout_ms, 120000, TM0),
    ( integer(TM0), TM0 > 0 -> Timeout = TM0 ; Timeout = 120000 ),
    ep_restate_backend,
    ep_tool_out(Action, Dir, 'summary.json', SummaryFile),
    ( File == '' -> FOpts = [] ; FOpts = [regression_file(File)] ),
    append(LOpts, FOpts, MoreOpts),
    Options = [out(Dir), action(Action), repo(Repo), task_id(TaskId),
               timeout_ms(Timeout), export_file(ExportFile),
               import_file(ImportFile)|MoreOpts],
    workflow_regressions_run(Options, Report),
    Report = wp_report(Pass, Q, _Usage, _Source, TotalSec, _Out),
    ep_code_get(Q, action, stats, ActionOut),
    ep_code_get(Q, file, '', FileOut),
    ep_code_get(Q, file_exists, @(false), FileExists),
    ep_code_get(Q, entries, 0, Entries),
    ep_code_get(Q, invalid, 0, Invalid),
    ep_code_get(Q, matched, 0, Matched),
    ep_code_get(Q, removed, 0, Removed),
    ep_code_get(Q, remaining, 0, Remaining),
    ep_code_get(Q, limit, 200, LimitOut),
    ep_code_get(Q, timeout_ms, 120000, TimeoutOut),
    ep_code_get(Q, replayed, 0, Replayed),
    ep_code_get(Q, replay_passed, 0, ReplayPassed),
    ep_code_get(Q, replay_failed, 0, ReplayFailed),
    ep_code_get(Q, replay, [], ReplayRows),
    ep_code_get(Q, repos, [], Repos),
    ep_code_get(Q, tasks, [], Tasks),
    ep_code_get(Q, records, [], Records),
    ep_code_get(Q, backup_path, '', BackupPath),
    ep_code_get(Q, export_file, '', ExportFileOut),
    ep_code_get(Q, export_exists, @(false), ExportExistsOut),
    ep_code_get(Q, exported, 0, ExportedOut),
    ep_code_get(Q, import_file, '', ImportFileOut),
    ep_code_get(Q, import_exists, @(false), ImportExistsOut),
    ep_code_get(Q, import_scanned, 0, ImportScannedOut),
    ep_code_get(Q, imported, 0, ImportedOut),
    ep_code_get(Q, import_duplicates, 0, ImportDuplicatesOut),
    ( Pass == true -> PassJ = @(true) ; PassJ = @(false) ),
    ResponseJson = json([tool-bugyguard, kind-regressions,
                         ok-PassJ,
                         action-ActionOut, file-FileOut,
                         file_exists-FileExists, entries-Entries,
                         invalid-Invalid, matched-Matched,
                         removed-Removed, remaining-Remaining,
                         limit-LimitOut, timeout_ms-TimeoutOut,
                         replayed-Replayed, replay_passed-ReplayPassed,
                         replay_failed-ReplayFailed, replay-ReplayRows,
                         export_file-ExportFileOut,
                         export_exists-ExportExistsOut,
                         exported-ExportedOut,
                         import_file-ImportFileOut,
                         import_exists-ImportExistsOut,
                         import_scanned-ImportScannedOut,
                         imported-ImportedOut,
                         import_duplicates-ImportDuplicatesOut,
                         repos-Repos, tasks-Tasks,
                         records-Records, backup_path-BackupPath,
                         total_seconds-TotalSec, artifacts-Dir,
                         summary_file-SummaryFile]).

ep_code_prompt(Body, Prompt) :-
    (   ep_json_get(Body, prompt, P0), atom(P0), P0 \== ''
    ->  Prompt = P0
    ;   ep_messages(Body, Msgs),
        ep_task_text(Msgs, Prompt),
        Prompt \== ''
    ).

ep_code_targets(Body, Targets) :-
    (   ep_json_get(Body, targets, L0), L0 \== []
    ->  ( is_list(L0) -> Xs = L0 ; Xs = [L0] )
    ;   ep_json_get(Body, language, Lang0), atom(Lang0), Lang0 \== ''
    ->  split_string(Lang0, ",", " \t", Xs)
    ;   Xs = [cocolog, python, c]
    ),
    (   member(X, Xs), \+ ep_code_target(X, _)
    ->  format(atom(Why), 'unknown target ~w: cocolog, python, c or cicilang', [X]),
        throw(ep_refused(Why))
    ;   maplist(ep_code_target, Xs, Targets)
    ).

ep_code_target(X, T) :-
    (   atom(X) -> A = X
    ;   string(X), atom_string(A, X)
    ),
    downcase_atom(A, T),
    memberchk(T, [cocolog, python, c, cicilang]).

ep_code_method(Body, Method) :-
    (   ep_json_get(Body, method, M0), M0 \== ''
    ->  ( memberchk(M0, [plan, derive]) -> Method = M0 ; throw(ep_refused('method must be plan or derive')) )
    ;   Method = derive
    ).

ep_code_repairs(Body, Repairs) :-
    (   ep_json_get(Body, repairs, R0), integer(R0), R0 >= 0
    ->  Repairs is min(R0, 8)
    ;   Repairs = 2
    ).

ep_code_name(Body, Name) :-
    (   ep_json_get(Body, name, N0), atom(N0), N0 \== ''
    ->  Name = N0
    ;   Name = task
    ).

ep_code_write_dir(Body, Dir) :-
    (   ep_json_get(Body, write_dir, D0),
        ( atom(D0) -> Dir = D0
        ; string(D0) -> atom_string(Dir, D0)
        ; fail
        ),
        Dir \== ''
    ->  true
    ;   Dir = ''
    ).

ep_code_charter(Body, Charter) :-
    (   ep_json_get(Body, charter, J), J = json(_)
    ->  Charter = J
    ;   Charter = none
    ).

ep_code_replace(Body, Replace) :-
    (   ep_json_get(Body, replace, R)
    ->  ep_code_bool(R, Replace)
    ;   Replace = false
    ).

ep_code_embed(Body, Embed) :-
    (   ep_json_get(Body, embed, E)
    ->  ep_code_bool(E, Embed)
    ;   Embed = false
    ).

ep_code_rollback(Body, Rollback) :-
    (   ep_json_get(Body, rollback_on_failure, R)
    ->  ep_code_bool(R, Rollback)
    ;   Rollback = false
    ).

ep_code_budget(Body, b(Q, P, I, IS, EC, EL)) :-
    ep_code_int_field(Body, questions, 40, Q),
    ep_code_int_field(Body, probes, 4, P),
    ep_code_bool_field(Body, infer, true, I),
    ep_code_num_field(Body, infer_seconds, 10, IS),
    ep_code_bool_field(Body, check_edges, true, EC),
    ep_code_int_field(Body, edge_limit, 256, EL).

ep_code_int_field(Body, Key, Default, Value) :-
    (   ep_json_get(Body, Key, V), integer(V), V >= 0
    ->  Value = V
    ;   Value = Default
    ).

ep_code_num_field(Body, Key, Default, Value) :-
    (   ep_json_get(Body, Key, V), number(V), V > 0
    ->  Value = V
    ;   Value = Default
    ).

ep_code_bool_field(Body, Key, Default, Value) :-
    (   ep_json_get(Body, Key, V)
    ->  ep_code_bool(V, Value)
    ;   Value = Default
    ).

ep_code_commit(Body, Msg) :-
    (   ep_json_get(Body, commit_message, M0),
        ( atom(M0) -> Msg = M0
        ; string(M0) -> atom_string(Msg, M0)
        ; fail
        )
    ->  true
    ;   Msg = ''
    ).

ep_code_paths(Body, Paths) :-
    (   ep_json_get(Body, paths, P)
    ->  Paths = P
    ;   Paths = none
    ).

ep_code_sheets(Body, Sheets) :-
    (   ep_json_get(Body, sheets, S)
    ->  Sheets = S
    ;   Sheets = none
    ).

ep_code_cache(Body, Cache, Refresh) :-
    (   ep_json_get(Body, cache, C0)
    ->  ep_code_bool(C0, Cb)
    ;   Cb = true
    ),
    ( Cb == true -> Cache = auto ; Cache = off ),
    (   ep_json_get(Body, refresh_cache, R0)
    ->  ep_code_bool(R0, Refresh)
    ;   Refresh = false
    ).

ep_code_test(Body, Cmd, Timeout) :-
    (   ep_json_get(Body, test_cmd, C0),
        ( atom(C0) -> Cmd = C0
        ; string(C0) -> atom_string(Cmd, C0)
        ; fail
        )
    ->  true
    ;   Cmd = ''
    ),
    (   ep_json_get(Body, test_timeout, T0),
        integer(T0), T0 > 0
    ->  Timeout = T0
    ;   Timeout = 120000
    ).

ep_code_bool(@(true), true) :- !.
ep_code_bool(true, true) :- !.
ep_code_bool(_, false).

ep_code_read_json(Dir, Name, Json) :-
    atom_concat(Dir, '/', D1),
    atom_concat(D1, Name, File),
    (   catch(( read_file_to_codes(File, Codes), atom_codes(A, Codes),
                json_parse(A, J) ), _, fail)
    ->  Json = J
    ;   Json = @(null)
    ).

%% A directory of its own for each run, and the user's alone: a dry run puts
%% a copy of the user's repository into it. mkdir is the test and the claim.
ep_code_out_dir(Dir) :-
    ep_env('CODING_ENDPOINT_CODE_DIR', '', Base),
    get_time(T0), Ti is round(T0 * 1000),
    (   Base == ''
    ->  format(atom(D0), '/tmp/coding-endpoint-code-~d', [Ti])
    ;   ignore(catch(wp_ensure_dir(Base), _, true)),      % where it is not made, mkdir says why
        format(atom(D0), '~w/~d', [Base, Ti])
    ),
    ep_code_unique_dir(D0, 0, Dir).

ep_code_unique_dir(Base, N, Dir) :-
    ( N =:= 0 -> Try = Base ; format(atom(Try), '~w-~d', [Base, N]) ),
    codegen_shell_quote(Try, Q),
    format(atom(Cmd), 'mkdir -m 700 ~w 2>&1', [Q]),
    proc_run(Cmd, 10000, Out, Exit),
    (   Exit == 0
    ->  Dir = Try
    ;   N < 20, exists_directory(Try)
    ->  N1 is N + 1,
        ep_code_unique_dir(Base, N1, Dir)
    ;   atom_codes(Why, Out),
        throw(ep_no_directory(Try, Why))
    ).

ep_code_files([], []).
ep_code_files(TransRows, Files) :-
    findall(json([file-F, language-T, source-Src]),
            ( member(Row, TransRows),
              ep_code_get(Row, ok, @(false), @(true)),
              ep_code_get(Row, file, '', F), F \== '',
              ep_code_get(Row, target, '', T),
              ep_code_get(Row, path, '', Path), Path \== '',
              catch(read_file_to_codes(Path, Codes), _, fail),
              atom_codes(Src, Codes)
            ),
            Files).

%% ---- routes ------------------------------------------------------------

%% The models listed (since 2.19.0): one a language and auto, from
%% coding/languages.pl's table. A name with a -rN suffix is still served
%% (ep_alias/2), -r0 with no note, and listed no more.
ep_models(Names) :-
    codegen_language_models(Names).

ep_model_name(Name, Label) :-
    codegen_language_label(Name, Label).

ep_models_reply(Request, reply(200, Headers, Codes)) :-
    ep_cors(Request, Cors),
    append(Cors, ['Content-Type'-'application/json'], Headers),
    ep_int('CODING_ENDPOINT_CONTEXT', 1000000, Context),
    ep_int('CODING_ENDPOINT_MAX_TOKENS', 32768, Output),
    ep_models(Names),
    findall(json([id-Name, object-model, created-0,
                  owned_by-'reasoning-coding',
                  name-Label,
                  context_length-Context,
                  max_output_tokens-Output]),
            ( member(Name, Names), ep_model_name(Name, Label) ),
            Data),
    json_codes(json([object-list, data-Data]), Codes).

ep_health_reply(Request, reply(200, Headers, Codes)) :-
    ep_cors(Request, Cors),
    append(Cors, ['Content-Type'-'application/json'], Headers),
    ep_backend_url(Backend),
    ep_token(Token),
    ep_env('CODING_ENDPOINT_TRACE', '', Trace),
    ep_env('CODING_ENDPOINT_REASONING', 'on', Reasoning),
    (   Token == '' -> Auth = none ; Auth = bearer ),
    ep_models(Names),
    json_codes(json([ok- @(true),
                     service-'reasoning-coding/1.0',
                     models-Names,
                     backend-Backend,
                     reasoning-Reasoning,
                     trace-Trace,
                     auth-Auth]), Codes).

ep_chat_page(Request, Reply) :- ep_page_reply(ep_chat, Request, Reply).

ep_responses_page(Request, Reply) :- ep_page_reply(ep_responses, Request, Reply).

%% a page that raises, or that has no answer, is the endpoint's own fault: its
%% request is not told 405, which the next clause of httpd_page/3 says
ep_page_reply(Page, Request, Reply) :-
    (   catch(call(Page, Request, Reply), Error,
              ( format(user_error, "endpoint: ~q~n", [Error]),
                ep_error_reply(Request, 500, 'internal error', Reply) ))
    ->  true
    ;   format(user_error, "endpoint: ~w has no answer~n", [Page]),
        ep_error_reply(Request, 500, 'internal error', Reply)
    ).

httpd_page('/v1/models', Request, Reply) :-
    Request = request(get, _, _, _, _, _),
    ep_models_reply(Request, Reply).
httpd_page('/v1/models', Request, Reply) :-
    Request = request(options, _, _, _, _, _),
    ep_preflight(Request, Reply).
httpd_page('/v1/models', _, reply(405, ['Allow'-'GET, OPTIONS'], 'method not allowed')).

httpd_page('/health', Request, Reply) :-
    Request = request(get, _, _, _, _, _),
    ep_health_reply(Request, Reply).
httpd_page('/health', Request, Reply) :-
    Request = request(options, _, _, _, _, _),
    ep_preflight(Request, Reply).
httpd_page('/health', _, reply(405, ['Allow'-'GET, OPTIONS'], 'method not allowed')).

%% (2.100.0) what each session does now (status.pl); it names programs and
%% a cost, so it asks for the token as the chat does
httpd_page('/status', Request, Reply) :-
    Request = request(get, _, _, _, _, _),
    (   ep_token_ok(Request)
    ->  ep_cors(Request, Cors), ep_status_page(Codes),
        append(Cors, ['Content-Type'-'text/plain; charset=utf-8'], Headers),
        Reply = reply(200, Headers, Codes)
    ;   ep_error_reply(Request, 401, 'a valid Authorization: Bearer token is required', Reply)
    ).
httpd_page('/status', Request, Reply) :-
    Request = request(options, _, _, _, _, _),
    ep_preflight(Request, Reply).
httpd_page('/status', _, reply(405, ['Allow'-'GET, OPTIONS'], 'method not allowed')).

httpd_page('/v1/chat/completions', Request, Reply) :-
    Request = request(post, _, _, _, _, _),
    ep_again(Request, ep_chat_page, Reply).
httpd_page('/v1/chat/completions', Request, Reply) :-
    Request = request(options, _, _, _, _, _),
    ep_preflight(Request, Reply).
httpd_page('/v1/chat/completions', _, reply(405, ['Allow'-'POST, OPTIONS'], 'method not allowed')).

httpd_page('/v1/responses', Request, Reply) :-
    Request = request(post, _, _, _, _, _),
    ep_again(Request, ep_responses_page, Reply).
httpd_page('/v1/responses', Request, Reply) :-
    Request = request(options, _, _, _, _, _),
    ep_preflight(Request, Reply).
httpd_page('/v1/responses', _, reply(405, ['Allow'-'POST, OPTIONS'], 'method not allowed')).

%% ---- the routes of the tool bugyguard ---------------------------------
%%
%% ep_tool_route(Path, Kind, Run, Files): a POST to Path is answered by
%% Run(+Body, -Response). Files names the fields whose text is a path, of
%% the body and of the tasks and the runs in it.
ep_tool_route('/v1/code', code, ep_code_run, [write_dir]).
ep_tool_route('/v1/bugyguard/code', code, ep_code_run, [write_dir]).
ep_tool_route('/v1/bugyguard/tasks', bundle, ep_tasks_run, [write_dir]).
ep_tool_route('/v1/bugyguard/task', 'repo-task', ep_task_run, [repo, repository, history_file, regression_file, cache_dir]).
ep_tool_route('/v1/bugyguard/review', review, ep_review_run, [run, run_dir, out_file]).
ep_tool_route('/v1/bugyguard/semantic', 'semantic-review', ep_semantic_run, [run, run_dir, out_file]).
ep_tool_route('/v1/bugyguard/manifest', manifest, ep_manifest_run, [dir, run, manifest, base, base_manifest]).
ep_tool_route('/v1/bugyguard/notdone', notdone, ep_notdone_run, [repo, file]).
ep_tool_route('/v1/bugyguard/apply', 'patch-apply', ep_apply_run, [repo, repository, run, run_dir, history_file, regression_file]).
ep_tool_route('/v1/bugyguard/batch', 'patch-batch', ep_batch_run, [repo, repository, run, run_dir, runs, patches, history_file, regression_file]).
ep_tool_route('/v1/bugyguard/bench', campaign, ep_bench_run, [repo, repository, regression_file, cache_dir, resume, baseline]).
ep_tool_route('/v1/bugyguard/suite', suite, ep_suite_run, [suite_file, campaign, campaign_file, resume, resume_file]).
ep_tool_route('/v1/bugyguard/master', 'master-contracts', ep_master_run, []).
ep_tool_route('/v1/bugyguard/history', history, ep_history_run, [repo, file, export_file]).
ep_tool_route('/v1/bugyguard/regressions', regressions, ep_regressions_run, [repo, file, regression_file, export_file, import_file]).

httpd_page(Path, Request, Reply) :-
    ep_tool_route(Path, Kind, Run, Files),
    !,
    Request = request(Method, _, _, _, _, _),
    (   Method == post
    ->  ep_tool_page(Kind, Run, Files, Request, Reply)
    ;   Method == options
    ->  ep_preflight(Request, Reply)
    ;   Reply = reply(405, ['Allow'-'POST, OPTIONS'], 'method not allowed')
    ).

%% THESE ROUTES RUN THE COMMANDS THAT A REQUEST NAMES AND WRITE FILES WHERE
%% IT SAYS, so they are never open to every client, as the chat's route is
%% without a token. With no CODING_ENDPOINT_TOKEN each is refused (403), and
%% so is a web page that CODING_ENDPOINT_ALLOW_ORIGIN does not name: a page
%% in the user's browser can send a POST to this machine with no question.
%% ep_again/3 as for the chat: no work for a client that has left, and its
%% reply kept for one that asks again.
ep_tool_page(Kind, Run, Files, Request, Reply) :-
    (   ep_token('')
    ->  ep_error_reply(Request, 403, 'this route runs commands on this machine: set CODING_ENDPOINT_TOKEN and send it', Reply)
    ;   http_header(Request, origin, Origin), Origin \== '',
        ep_allowed_origins(Origins), \+ memberchk(Origin, Origins)
    ->  ep_error_reply(Request, 403, 'CODING_ENDPOINT_ALLOW_ORIGIN does not name this origin', Reply)
    ;   ep_again(Request, ep_tool_answer(Kind, Run, Files), Reply)
    ).

ep_tool_answer(Kind, Run, Files, Request, Reply) :-
    catch(ep_tool_answer_(Kind, Run, Files, Request, Reply), Error,
          ( format(user_error, "endpoint ~w: ~q~n", [Kind, Error]),
            ep_error_reply(Request, 500, 'internal error', Reply) )).

ep_tool_answer_(Kind, Run, Files, Request, Reply) :-
    Request = request(_, _, _, _, _, BodyCodes),
    (   \+ ep_token_ok(Request)
    ->  ep_error_reply(Request, 401, 'Authorization: Bearer TOKEN is required', Reply)
    ;   catch(( ep_body_json_codes(BodyCodes, SafeCodes), json_parse(SafeCodes, Body) ), _, fail)
    ->  ep_tool_run(Kind, Run, Files, Body, Got),
        ep_tool_reply(Got, Kind, Request, Reply)
    ;   ep_error_reply(Request, 400, 'the body is not JSON', Reply)
    ).

%% done(Response), refused(Why) for a body the route cannot use, or
%% failed(Error) for a run that raised or that failed: it may have written
%% files by then, and its request may be right
ep_tool_run(Kind, Run, Files, Body0, Got) :-
    catch(( ep_tool_clears(Kind, Body0), ep_tool_given(Body0, Body), ep_tool_types(Kind, Body), ep_tool_files(Files, Body), call(Run, Body, Response) -> Got = done(Response)
          ; Got = failed('no result: a file or a directory of the request cannot be used, or the run failed; what it has written stays') ),
          Error,
          ( Error = ep_refused(Why) -> Got = refused(Why) ; Got = failed(Error) )).

ep_tool_reply(refused(Why), _, Request, Reply) :-
    ep_error_reply(Request, 400, Why, Reply).
ep_tool_reply(failed(Error), Kind, Request, Reply) :-
    format(user_error, "endpoint ~w: ~q~n", [Kind, Error]),
    ( atom(Error) -> W = Error ; format(atom(W), '~q', [Error]) ),
    format(atom(Message), '~w failed: ~w', [Kind, W]),
    ep_tool_reply(done(json([tool-bugyguard, kind-Kind, ok- @(false), error-Message])), Kind, Request, Reply).
ep_tool_reply(done(json([Tool|Fields])), _, Request, Reply) :-
    wp_tool_version(Version),
    json_codes(json([Tool, version-Version|Fields]), Codes),
    ep_code_reply(Request, 200, Codes, Reply).

%% A PATH OF A REQUEST IS ABSOLUTE: the endpoint does not know its client's
%% directory, and resolved against its own, `src' was a directory of this
%% repository, written and committed to with ok:true.
ep_tool_files(Files, Body) :-
    (   ep_tool_file(Body, Files, Key, Path), \+ sub_atom(Path, 0, 1, _, '/')
    ->  format(atom(Why), '~w must be an absolute path, not ~w: the endpoint does not know its client''s directory', [Key, Path]),
        throw(ep_refused(Why))
    ;   true
    ).

ep_tool_file(json(Pairs), Files, Key, Path) :-
    member(K-V, Pairs),
    (   memberchk(K, Files), ( is_list(V) -> member(P, V) ; P = V ),
        ep_review_atom(P, Path), Path \== '', Key = K
    ;   memberchk(K, [tasks, runs, patches]), ep_tool_file(V, Files, Key, Path)
    ).
ep_tool_file([X|Xs], Files, Key, Path) :-
    member(Y, [X|Xs]), ep_tool_file(Y, Files, Key, Path).

%% null is a field that is not given, as a client writes an option that is not
%% set: in the body, and in each of its tasks and runs
ep_tool_given(json(Pairs), json(Given)) :- !,
    findall(K-V, ( member(K-V0, Pairs), V0 \== @(null),
                   ( memberchk(K, [tasks, runs, patches]) -> ep_tool_given(V0, V) ; V = V0 ) ), Given).
ep_tool_given(L, Given) :- is_list(L), !, maplist(ep_tool_given, L, Given).
ep_tool_given(V, V).

%% A FIELD OF ANOTHER TYPE IS REFUSED BY ITS NAME. Passed by, a test command
%% that is a list is no test, and the answer is ok: true; an id that is a
%% number is no filter, and a run takes every task; and "dry_run": 1 is no dry
%% run, so that an apply writes into its target and commits there
ep_tool_types(Kind, Body) :-
    (   Body = json(Pairs) -> true
    ;   throw(ep_refused('the body, and each task in it, must be a JSON object'))
    ),
    (   memberchk(tasks-Tasks, Pairs), is_list(Tasks) -> forall(member(Task, Tasks), ep_tool_types(Kind, Task)) ; true ),
    (   member(K-V, Pairs), ep_tool_type(Kind, K, Type), \+ ep_tool_is(Type, V)
    ->  format(atom(Why), '~w must be ~w', [K, Type]),
        throw(ep_refused(Why))
    ;   true
    ).

%% A CLEAR TAKES ALL THAT ITS FILTERS LEAVE: one whose name is no filter's would
%% clear the whole file, and so would one whose only filters are null, which is
%% not given: whoever sends it has a filter, and no value for it. Asked of the
%% body as it came.
ep_tool_clears(Kind, Body) :-
    (   memberchk(Kind, [history, regressions]), Body = json(Pairs), memberchk(action-A, Pairs), ep_tool_action(A, clear)
    ->  (   member(K-_, Pairs), \+ ep_tool_filter(Kind, K)
        ->  format(atom(Why), 'clear knows no field ~w', [K]),
            throw(ep_refused(Why))
        ;   findall(K1-V1, ( member(K1-V1, Pairs), ep_tool_selects(Kind, K1) ), Selects),
            member(K2-(@(null)), Selects), \+ ( member(_-V2, Selects), V2 \== @(null) )
        ->  format(atom(Why), 'clear: ~w is null: leave it out to clear every entry', [K2]),
            throw(ep_refused(Why))
        ;   true
        )
    ;   true
    ).

ep_tool_selects(history, K) :- memberchk(K, [kind, task, task_id, repo, dry_run, pass, failed, since, until]), !.
ep_tool_selects(regressions, K) :- memberchk(K, [repo, task_id]).

%% an action is the same word in any letters, as the tools read it
ep_tool_action(A0, Action) :- ep_review_atom(A0, A), downcase_atom(A, Action).

ep_tool_filter(_, K) :- memberchk(K, [action, file, repo, task_id, limit, export_file]), !.
ep_tool_filter(history, K) :- memberchk(K, [kind, task, dry_run, pass, failed, since, until]), !.
ep_tool_filter(regressions, K) :- memberchk(K, [regression_file, timeout_ms, import_file]).

ep_tool_type(manifest, manifest, 'a text') :- !.
ep_tool_type(manifest, ignore, 'a list of texts') :- !.
ep_tool_type(campaign, K, 'a text or a list of texts') :- memberchk(K, [only, skip]), !.
ep_tool_type(_, K, 'a text') :-
    memberchk(K, [name, language, method, write_dir, commit_message, test_cmd, run, run_dir, out_file, dir, base, base_manifest,
                  file, regression_file, export_file, import_file, suite_file, campaign, campaign_file, resume, resume_file,
                  action, query, id, difficulty, category, repository, revision, objective, apply_dir, test_dir, baseline]), !.
ep_tool_type(_, K, 'an integer, 0 or more') :-
    memberchk(K, [repairs, test_repairs, random_cases, random_seed, questions, probes, edge_limit, test_timeout,
                  limit, index, probe_limit, repeat, timeout_ms, select_index]), !.
ep_tool_type(_, infer_seconds, 'a number over 0') :- !.
ep_tool_type(_, K, 'an object') :- memberchk(K, [charter, paths]), !.
ep_tool_type(_, sheets, 'an object, or a text of one') :- !.
%% a spec and the suite take words for a truth value too
ep_tool_type(Kind, K, 'true or false (on, off, yes, no)') :-
    memberchk(Kind, ['repo-task', 'patch-apply', 'patch-batch', campaign, suite]), !,
    memberchk(K, [replace, embed, rollback_on_failure, infer, check_edges, cache, refresh_cache, fail_fast, review, manifest,
                  dry_run, preview, patch_only, review_gate, review_source, require_review, regressions, regression, acceptance_parallel]).
ep_tool_type(_, K, 'true or false') :-
    memberchk(K, [replace, embed, rollback_on_failure, infer, check_edges, cache, refresh_cache, manifest]).

ep_tool_is('a text', V) :- ( atom(V) ; string(V) ), !.
ep_tool_is('a list of texts', V) :- is_list(V), \+ ( member(X, V), \+ ep_tool_is('a text', X) ).
ep_tool_is('a text or a list of texts', V) :- ( ep_tool_is('a text', V) ; ep_tool_is('a list of texts', V) ), !.
ep_tool_is('an integer, 0 or more', V) :- integer(V), V >= 0.
ep_tool_is('a number over 0', V) :- number(V), V > 0.
ep_tool_is('an object', json(_)).
ep_tool_is('an object, or a text of one', V) :- ( V = json(_) ; ep_tool_is('a text', V) ), !.
ep_tool_is('true or false', V) :- memberchk(V, [@(true), @(false), true, false]).
ep_tool_is('true or false (on, off, yes, no)', V) :- memberchk(V, [@(true), @(false), true, false, on, off, yes, no]).

%% ep_tool_out(+Action, -Dir, +Name, -File): the run's directory and the
%% file it keeps there. An action that only reads makes none of them, and the
%% one that a tool takes for an empty text only reads.
ep_tool_out(Action0, Dir, Name, File) :-
    ep_tool_action(Action0, Action),
    (   memberchk(Action, ['', list, stats, select, verify, diff])
    ->  Dir = '', File = ''
    ;   ep_code_out_dir(Dir),
        format(atom(File), '~w/~w', [Dir, Name])
    ).

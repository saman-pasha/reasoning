%% cocolog -- library(reasoning/live): the readers' LIVE mode.
%%
%%     :- use_module(library(reasoning/live)).     % or let a live call load it
%%
%%     ?- reason_set_mode(live),
%%        reason_text("Alice owns a red car.", Terms).
%%
%% library(reasoning/reason)'s header, STATIC AND LIVE, says what the two
%% modes are. This file is the live half: it asks a language model about
%% the static reading, saves what the model teaches, and leaves the
%% extraction to the static reader, which then reads with what was saved.
%% reason.pl loads it at the first live call; a static program never does.
%%
%%     reason_live_read(+Kind, +Text)
%%         The rounds for a text, before a reader of kind Kind reads it:
%%         text, reason.pl's readers. (Through 2.107.1 also prose, the
%%         tagger's, and through 1.245.0 ir(From), translate.pl's reader;
%%         both are gone: a sentence of a language goes to the typology's
%%         live mode, reason_live_typology/2, below.)
%%     reason_live_kinds(+Terms, +Items)
%%         The check of reason_concepts/2's concepts or reason_topics/2's
%%         topics, Terms the text's terms.
%%     reason_live_explanation(+Text)
%%         The check of an explanation's sentences.
%%     reason_live_restate(+Text, -Sentences)
%%         The restatement of a text in the grammar's forms
%%         (reason_restate/2,3), saved as reason_live_restatement(Text,
%%         Sentences) when any sentence of it reads; a save the store
%%         refuses (a clause past its page) is said on stderr, and the
%%         sentences are answered all the same.
%%     reason_live_topics(+Lang, +Text, +Meanings, +Known)
%%         The topics of library(reasoning/typology)'s meanings that its
%%         tables give none: each meaning of Meanings not asked before
%%         (the IR's meanings of the words of Text, a sentence in Lang),
%%         in ONE call, given 0 to 3 topics of Known. Saved as
%%         reason_live_topics(Meaning, Topics), Topics [] for a meaning
%%         the reply gives none or does not name, so no meaning is asked
%%         twice. A meaning's topics are kept only where the reference
%%         sentences of Lang (typology_references/2) still hold with
%%         them; else it is saved with [] (`topics_refused' in the stats).
%%     reason_live_typology(+Lang, +Sentences)
%%         (since 1.180.0) the sentences of Lang the typology reads
%%         nothing of, or level 2 has no Cocolog for, in ONE call, each
%%         asked once: the template rows of the words no table has, the
%%         IR and the Cocolog, each kept where it reads and writes back
%%         (the section A TYPOLOGY SENTENCE below). typology_read/3,4 and
%%         logic_read/3 call it in live mode; tools/logic/live.pl for a
%%         file.
%%     reason_live_ready
%%         There is a model to ask (or a stub, below).
%%     reason_live_failure(-Status, -Time)
%%     reason_live_resting(-SecondsLeft)
%%         The last failed call's HTTP status (none where no reply came)
%%         and its time (get_time/1); and, for 300 seconds after it, the
%%         seconds left of the rest in which reason_live_ready fails
%%         (since 1.229.0). A rest stops calls, not the cache: a request
%%         asked before is answered while it lasts (since 2.5.0).
%%     reason_live_stats(-Pairs)
%%     reason_live_stats_reset
%%         This process's counts: calls, prompt and completion tokens,
%%         verdicts, lessons, rewrites, kinds, verb forms, restatements
%%         the meanings given topics saved, and the meanings whose topics
%%         a reference sentence refused (topics_refused); and since
%%         1.180.0 the typology's: the sentences answered (typology_items),
%%         read with their Cocolog and not sent (typology_read), the rows
%%         kept and refused (typology_rows, typology_rows_refused), and
%%         the IRs and Cocologs saved (typology_irs, typology_codes). Since
%%         3.1.0 lv_ask/4's: the milliseconds its questions took (model_ms,
%%         one with no answer too), the questions to which the host gave no
%%         reply (unanswered; a reply with no text is none of them), and
%%         the requests sent to it (requests: a retry and the second try
%%         of a cut reply are one each, where calls has one a question).
%%         Since 3.2.0 the requests that broke on their way (lost_requests)
%%         with a high estimate of the tokens that the host may have read and
%%         written for them, and billed (lost_prompt_tokens, lost_tokens),
%%         and the requests whose max_tokens the budget made smaller
%%         (capped).
%%     reason_live_forget
%%         Every saved fact taken back: the verdicts, the rewrites, the
%%         kinds, the verb forms, the topics, the template rows and the
%%         lexicon facts live mode taught.
%%
%% ---- ONE ROUND ----------------------------------------------------------
%%
%% A text is cut into sentences (reason.pl's rv_split/2: a stop before
%% layout), each read statically -- as its saved rewrite, where it has one
%% -- and every sentence whose reading has no verdict is sent in ONE call:
%% the whole text for context, then each sentence with its reading. The
%% reply is JSON (below); each verdict is saved; for a sentence judged
%% wrong, its words are taught, each alone, and taken back if it changed a
%% reading the model confirmed (a word the grammar reads by a construction
%% of its own elsewhere, the IR repair's finding of `if'); then its
%% rewrite is saved, if every sentence of it reads and the words did not
%% already change the sentence's own reading. What changed is a new
%% reading, which the next round sends. REASON_LIVE_ROUNDS (default 2)
%% rounds at most a text.
%%
%% A WORD FOR reason.pl's READERS is a lexicon fact (reason_noun/1,
%% reason_adj/1, reason_verb/2, reason_proper/2), and only a word of the
%% sentence. A word for the translator is a template row, which the
%% typology's live mode gives (A TYPOLOGY SENTENCE, below): a language is
%% facts, and no lesson in controlled English gives a word of one.
%%
%% The reply asked for:
%%
%%   {"sentences": [{"n": 1, "verdict": "right" | "wrong",
%%                   "words": [{"word": W, "class": C, "base": B}],
%%                   "rewrite": ["Short plain sentence.", ...]}]}
%%
%%   {"kinds": [{"n": 1, "verdict": "right" | "wrong", "kind": K}]}
%%
%%   {"verdict": "right" | "wrong", "verbs": [{"base": B, "third": T}]}
%%
%%   {"sentences": ["One sentence.", "Another sentence."]}   (a restatement)
%%
%%   {"topics": [{"meaning": M, "topics": [T, ...]}]}       (the typology's)
%%
%% The JSON may come in a fence or after prose: the first `{' to the last
%% `}' is parsed. A reply that will not parse is no answer, and the round
%% saves nothing.
%%
%% ---- THE MODEL ----------------------------------------------------------
%%
%%     REASON_LIVE_KEY         the key; else ANTHROPIC_API_KEY or
%%                             OPENAI_API_KEY, the API's own
%%     REASON_LIVE_MODEL       the model (default claude-opus-5-5 for
%%                             anthropic; none for openai)
%%     REASON_LIVE_API         anthropic (default), openai, or local (an
%%                             OpenAI-compatible server on this machine; no key
%%                             is needed for loopback URLs)
%%     REASON_LIVE_URL         the complete URL (default the API's own)
%%     REASON_LIVE_EFFORT      output_config.effort / reasoning_effort
%%                             (default low everywhere; `none' sends none;
%%                             a model that refuses the default is asked
%%                             without it, since 3.1.0);
%%                             with openai, reasoning_effort is sent
%%                             explicitly, as the endpoint sends it to the
%%                             backend (since 1.191.0)
%%     REASON_LIVE_MAX_TOKENS  the reply's limit, thinking included (8000)
%%     REASON_LIVE_RETRY_MAX_TOKENS  the most a second try of a reply the
%%                             limit cut with no text may ask: it asks
%%                             twice the limit, this at most (32000; since
%%                             2.20.1)
%%     REASON_LIVE_TIMEOUT     seconds a call may take (120)
%%     REASON_LIVE_RETRIES     tries more of a call the host refused as busy
%%                             (429, 5xx) or that failed on the way (4; since
%%                             1.191.0)
%%     REASON_LIVE_RETRY_WAIT  seconds before the first of them, the K-th
%%                             waiting K times as long (30)
%%     REASON_LIVE_STREAM      yes: the reply streamed and made one (no; with
%%                             openai since 1.191.0, with anthropic since
%%                             3.2.0): a call that thinks past a gateway's
%%                             time limit
%%     REASON_LIVE_JSON        yes: with openai, response_format json_object,
%%                             the reply one JSON object (no; since 1.191.0)
%%     REASON_LIVE_JSON_SCHEMA a JSON Schema file or its JSON text: with
%%                             openai, response_format json_schema, for
%%                             backends that serve structured output; one
%%                             that refuses it (400/422) is asked again
%%                             without it (since 3.0.0)
%%     REASON_LIVE_ROUNDS      rounds at most a text (2)
%%     REASON_LIVE_RESTATE_ROUNDS  calls at most a restatement (3)
%%     REASON_LIVE_LOG         a file each call's prompt and reply are
%%                             appended to (default none)
%%     REASON_API_CACHE        the directory the API's replies are kept in
%%                             (default cache/ beside this file, in the
%%                             repository's tree; `off' keeps none)
%%
%% EACH REPLY IS KEPT, KEYED BY ITS REQUEST (since 1.182.0;
%% library(reasoning/reason)'s reason_api_cache_file/3): the SHA-256 of
%% the URL and the request's body (never the key) names a file of the
%% cache directory, cache/XX/HASH.json (XX the hash's first two
%% characters), which holds the reply the API gave; the same request
%% again is answered from the file, with no call and no tokens counted
%% (the stats' cache_hits counts it). A request is the same where its
%% model, its prompt, its limits and, in a conversation, every turn
%% before it are, so a run asked again replays from the files. Only a
%% reply of status 2xx in the API's own form is kept (a body that holds an
%% error is none: lv_is_reply/2); one the directory will not
%% take is passed by. It needs library(sha) (cocolog's `make modules',
%% with ZiguratIP built); without it nothing is kept, and every request
%% is a call.
%%
%% With no key or no model nothing is asked, and live mode reads as static
%% mode does. A call that fails says why on stderr, once, and rests the
%% model for five minutes. The key is never written anywhere. A request to
%% this machine goes to no proxy that the environment names.
%%
%% reason_live_stub(Key, Round, Reply) (dynamic, reason.pl) is a test's
%% model: while one such fact exists the backend is never called, and a
%% prompt that contains Key in round Round is answered Reply; a prompt no
%% stub answers ends the rounds.

:- use_module(library(json)).
:- use_module(library(curl)).
:- use_module(library(reasoning/reason)).
:- use_module(library(reasoning/logic)).

%% ---- the entry points ---------------------------------------------------

reason_live_read(Kind, Text) :- ( rv_text(Text) -> lv_busy(lv_rounds(Kind, Text, 1)) ; true ).
reason_live_kinds(Terms, Items) :- lv_busy(lv_kinds(Terms, Items)).
reason_live_explanation(Text) :- lv_busy(lv_explanation(Text)).
reason_live_topics(Lang, Text, Meanings, Known) :- lv_busy(lv_topics(Lang, Text, Meanings, Known)).
reason_live_restate(Text, Sentences) :-
    lv_busy(lv_restate(Text, Sentences)),
    is_list(Sentences).

%% WHILE LIVE MODE WORKS, EVERY READER IS STATIC (reason.pl's rv_quiet/0):
%% the readings it shows the model are the static ones, and nothing it
%% calls asks the model again. Whatever goes wrong inside -- a failure, a
%% ball -- is live mode's, never the reader's: the reader goes on with the
%% static result.
lv_busy(Goal) :-
    (   catch(nb_getval('$reason_live_busy', yes), _, fail)
    ->  true
    ;   setup_call_cleanup(nb_setval('$reason_live_busy', yes),
                           ignore(catch(once(Goal), Ball, lv_warn(Ball))),
                           nb_setval('$reason_live_busy', no))
    ).

lv_warn(Ball) :-
    catch(format(user_error, "reason live: ~q~n", [Ball]), _, true).

%% ---- a text, in rounds ----------------------------------------------------

lv_rounds(Kind, Text, Round) :-
    lv_int('REASON_LIVE_ROUNDS', 2, Max),
    rv_split(Text, Ss),
    lv_items(Kind, Ss, Items),
    include(lv_open(Kind), Items, Open),
    (   Open == []
    ->  true
    ;   Round > Max
    ->  true
    ;   \+ reason_live_ready
    ->  true
    ;   lv_prompt(Kind, Text, Open, System, User),
        lv_ask(Round, System, User, Reply),
        lv_answers(Reply, Answers)
    ->  lv_apply(Kind, Ss, Open, Answers),
        Round1 is Round + 1,
        lv_rounds(Kind, Text, Round1)
    ;   true
    ).

%% item(Sentence, Current, Reading): the sentence, the sentences read for
%% it (its saved rewrite, or itself), and their reading -- read(List) or
%% refused. A text's sentences are read in one pass, so a pronoun reads
%% after its antecedent.
lv_items(Kind, Ss, Items) :-
    findall(S-Cur, ( member(S, Ss), lv_current(Kind, S, Cur) ), Pairs),
    findall(C, ( member(_-Cur, Pairs), member(C, Cur) ), Flat),
    lv_readings(Kind, Flat, Readings),
    lv_regroup(Pairs, Readings, Items).

lv_current(Kind, S, Cur) :-
    (   rv_rewrite(Kind, S, Rs) -> Cur = Rs ; Cur = [S] ).

lv_regroup([], _, []).
lv_regroup([S-Cur|Ps], Rs0, [item(S, Cur, R)|Is]) :-
    length(Cur, N), length(Mine, N), append(Mine, Rest, Rs0),
    lv_join(Mine, R),
    lv_regroup(Ps, Rest, Is).

lv_join(Rs, R) :-
    (   memberchk(refused, Rs)
    ->  R = refused
    ;   findall(X, member(read(X), Rs), Xs),
        append(Xs, All),
        R = read(All)
    ).

lv_readings(text, Ss, Rs) :- rv_text_readings(Ss, Rs).

%% a reading the model has not judged: none of its verdicts, or a wrong one
%% given under an older minor version
lv_open(Kind, item(S, _, R)) :-
    lv_reading_text(Kind, R, RT),
    \+ lv_judged(Kind, S, RT).

lv_judged(Kind, S, RT) :-
    (   reason_live_verdict(Kind, S, RT, right)
    ->  true
    ;   reason_live_verdict(Kind, S, RT, wrong(M)),
        lv_minor(M)
    ).

lv_minor(M) :- reason_version(_, M, _).

%% A READING IS SHOWN AS ITS LOGICAL FORM.
lv_reading_text(_, refused, 'none: the parser could not read it') :- !.
lv_reading_text(_, read(Terms), Text) :- lv_term_text(Terms, Text).

lv_term_text(T0, Text) :-
    copy_term(T0, T),
    numbervars(T, 0, _),
    format(atom(Text), '~W', [T, [quoted(true), numbervars(true)]]).

%% ---- the prompt ---------------------------------------------------------------

lv_prompt(Kind, Text, Open, System, User) :-
    lv_system(Kind, System),
    findall(Block, ( nth1(N, Open, item(S, _, R)), lv_reading_text(Kind, R, RT),
                     format(atom(Block), '~w. ~w~n   reading: ~w', [N, S, RT]) ),
            Blocks),
    atomic_list_concat(Blocks, '\n', Body),
    lv_text_atom(Text, Whole),
    format(atom(User), 'The whole text, for context:~n~n~w~n~nThe sentences, and what the parser made of each:~n~n~w',
           [Whole, Body]).

lv_system(Kind, System) :-
    lv_describe(Kind, What, Classes),
    format(atom(System),
'You check a deterministic parser and teach it. ~w For each numbered sentence you get the parser\'s reading, or the note that it could not read the sentence.

Answer with one JSON object and nothing else:
{"sentences": [{"n": 1, "verdict": "right", "words": [], "rewrite": []}]}

- verdict: "right" when the reading keeps the sentence\'s meaning, each word in its role; "wrong" when it does not, and when the parser could not read the sentence.
- words: for a wrong sentence, each word the parser read in the wrong role or did not know, as {"word": the word as written, "class": one of ~w, "base": its base form (a verb\'s infinitive; for a proper noun the name in lower case, with _ for a space)}.
- rewrite: for a wrong sentence, short plain sentences with the same meaning that such a parser can read: each one subject, one verb and its objects; no pronoun whose referent is in another sentence; no and, or, but; no subordinate clause. Keep the sentence\'s names and numbers, and end each sentence with a full stop.
Give words, a rewrite or both for a wrong sentence, and neither for a right one.', [What, Classes]).

lv_describe(text,
    'It reads controlled English, one clause a sentence, into Prolog terms: a fact such as own(alice, A) with car(A), a rule (Head :- Body), neg(Fact) for a denial, question(Goal) or question(X, Goal) for a question; a variable is a thing the sentence introduced with a or every. A noun phrase with the (the car) reads as a constant of that name (car), never as a thing an earlier sentence introduced. So a rewrite cannot share one thing between two sentences: say which meaning it keeps, one car for each owner (each sentence with its own a car), or the one shared car as a name.',
    'noun, adjective, verb, proper').

lv_text_atom(Text, A) :- ( atom(Text) -> A = Text ; atom_codes(A, Text) ).

%% ---- a restatement: the whole text said again in the grammar's forms ----
%%
%% ONE CALL A ROUND. The first sends the text; a later one sends the text
%% and the last answer, each sentence marked read or not, and asks for the
%% whole list again with each unread sentence said again or left out. A
%% sentence counts where the grammar ALONE reads it (the reply's sentences
%% are read with no saved rewrite, live mode's own readers being static).
%% The rounds end when every sentence reads or at
%% REASON_LIVE_RESTATE_ROUNDS (3). A round that gets no answer, or a later
%% round that reads fewer sentences than an earlier one, keeps the best
%% round's sentences: a model that rewrites the whole list badly in its
%% last round does not lose what it had already said in a form the grammar
%% read. What reads is saved, in the model's order; no sentence that reads
%% anywhere saves nothing.
lv_restate(Text, Read) :-
    reason_live_ready,
    lv_int('REASON_LIVE_RESTATE_ROUNDS', 3, Max0),
    Max is max(1, Max0),
    lv_restate_rounds(1, Max, Text, none, none, Read),
    Read \== [],
    lv_count(restatements),
    catch(( retractall(reason_live_restatement(Text, _)),
            assertz(reason_live_restatement(Text, Read)) ),
          Ball, lv_warn(Ball)).

lv_restate_rounds(R, Max, Text, Last, Best, Read) :-
    lv_restate_prompt(Text, Last, System, User),
    (   lv_ask(R, System, User, Reply),
        lv_restated(Reply, All),
        All \== []
    ->  partition(lv_grammar_reads, All, Read0, Unread),
        lv_restate_best(Best, Read0, Best1),
        (   ( Unread == [] ; R >= Max )
        ->  Read = Best1
        ;   R >= 2, Best1 == []
        ->  Read = []
        ;   Last = last(_, PrevUnread, _),
            Unread == PrevUnread
        ->  Read = Best1
        ;   R1 is R + 1,
            lv_restate_rounds(R1, Max, Text, last(All, Unread, Read0), Best1, Read)
        )
    ;   Best == none
    ->  fail
    ;   Read = Best
    ).

%% the round whose sentences read best so far, by the count that read
lv_restate_best(none, Read, Read) :- !.
lv_restate_best(Best, Read, Best) :-
    length(Read, N), length(Best, N0), N < N0, !.
lv_restate_best(_, Read, Read).

lv_grammar_reads(S) :- catch(reason_text(S, _), _, fail).

%% the reply's sentences: each one sentence with its stop, short
lv_restated(Reply, Sentences) :-
    lv_json(Reply, J),
    lv_get(J, sentences, Items), is_list(Items),
    findall(S, ( member(I, Items), atom(I), lv_sentence(I, S) ), Sentences).

lv_restate_prompt(Text, Last, System, User) :-
    lv_restate_system(System),
    lv_text_atom(Text, Whole),
    (   Last == none
    ->  format(atom(User), 'The requirement:~n~n~w', [Whole])
    ;   Last = last(All, Unread, _),
        findall(Line, ( nth1(N, All, S),
                        ( memberchk(S, Unread) -> M = 'NOT READ' ; M = read ),
                        format(atom(Line), '~w. ~w (~w)', [N, S, M]) ),
                Lines),
        atomic_list_concat(Lines, '\n', Body),
        format(atom(User), 'The requirement:~n~n~w~n~nYour sentences, and whether the parser read each:~n~n~w~n~nGive the whole list again: each read sentence as it is, and each sentence the parser did not read said again in other forms, in two or three sentences where one will not do (the list of what the parser refuses says how). Leave a sentence out only when no form can carry its rule.',
               [Whole, Body])
    ).

lv_restate_system(
'You say a requirement again in controlled English: the input language of a deterministic parser, which reads each sentence into a logical term. A programmer will read your sentences beside the requirement, so they must say exactly what the requirement says.

Rules:
- Say what the requirement says, and nothing more. Never add a fact, a value, a default, an output or a format it does not state. Where the requirement leaves a thing open -- what an error prints, how the output is laid out -- leave it open.
- Say every rule, each in a sentence of its own, in the order of the requirement. A rule that no one form says whole is said in two or three sentences of the forms. Leave a rule out only when no sentence of the forms can carry any of it, and never change a rule to fit a form.
- One clause a sentence. No pronoun; no and, or, but, if, when, because; no comparison; no parentheses, code, symbols or lists. End each sentence with a full stop.
- Name the program and each single thing with a proper noun (Ledger, Alice). Say a class with a noun (every account, a key).
- Join the words of a compound noun or a name with _ (latest_version, commit_id, number_of_keys). A command named by a letter or a word is a compound noun: the command d is a d_command. After a verb with no object, join a preposition to the verb (Alice lives_in Rome).
- A word between quotation marks stands for itself.

What the parser refuses, and the form it reads instead:
- An adjective after Every: not "Every visible key gets "yes"." but "Every key that is visible gets "yes"."
- Every anywhere but at the head of the sentence: not "Ledger reads every line." but "Ledger reads the lines."
- A condition said with for, with, per or of a: not "Every q_command prints "yes" for a known key." but "Every q_command that names a known_account prints "yes"."
- No as a determiner: not "Ledger prints no prompt." but "Ledger does not print a prompt."
- An object with no article: not "Ledger uses recursion." but "Ledger uses a recursion."
- A or the before a noun as the subject of a verb: not "A view is a snapshot." or "The last_writer wins." but "Every view is a snapshot." and "Every last_writer wins." The goes before a subject only with is and a value: "The maximum_amount is 1000."
- A phrase after an object takes the: "from the standard_input", "in the ascending_order", "to the balance", "of the account".

The forms the parser reads:
Alice owns a red car.
Alice is happy.
Alice is not happy.
Bob does not own a car.
Alice sleeps.
Alice may access the server.
Alice lives_in Rome.
Alice pays 500 euros.
The rent is 500 euros.
Alice is the mother of Bob.
Every employee is a person.
Every employee has a badge.
Every employee that is authorized may access the server.
Every employee that owns a car may park.
Every noun that ends in "a" is feminine.
Ledger reads the lines from the standard_input.
Every line that is blank is ignored.
Every amount is an integer.
Every account_name is a word.
Every account has a balance.
Every d_command adds an amount to the balance.
Every w_command that names a closed_account causes an error.
Every account that is not open causes an error.
Every withdrawal that exceeds the balance causes an error.
Every account that is open may receive a deposit.
Every q_command that names a known_account prints "yes".
Every account that is frozen gets "frozen".
Every l_command prints the names in the ascending_order.
Every l_command that names an empty_ledger prints nothing.
Every c_command closes the account.
Every report holds the balances of the accounts.
Every b_command begins a session at the latest_state.
Every session excludes the later deposits.
Every output_line ends with a newline.
Every insertion is recursive.
Ledger allocates the records dynamically.
Ledger uses a hash_table.
Ledger does not print a prompt.
Ledger has an unbounded number_of_accounts.
The maximum_amount is 1000.

Answer with one JSON object and nothing else:
{"sentences": ["First sentence.", "Second sentence."]}').

%% ---- the reply -------------------------------------------------------------------

%% answer(N, Verdict, Words, Rewrite): Verdict right or wrong, Words a list
%% of word(W, Class, Base), Rewrite a list of sentences.
lv_answers(Reply, Answers) :-
    lv_json(Reply, J),
    lv_get(J, sentences, Items), is_list(Items),
    findall(A, ( member(I, Items), lv_answer(I, A) ), Answers).

lv_answer(I, answer(N, V, Words, Rewrite)) :-
    lv_get(I, n, N), integer(N),
    lv_get(I, verdict, V0), lv_verdict(V0, V),
    (   lv_get(I, words, Ws0), is_list(Ws0)
    ->  findall(word(W, C, B), ( member(Wj, Ws0), lv_get(Wj, word, W), atom(W),
                                lv_get(Wj, class, C), atom(C),
                                ( lv_get(Wj, base, B0), atom(B0), B0 \== '' -> B = B0 ; B = W ) ),
                Words)
    ;   Words = []
    ),
    (   lv_get(I, rewrite, Rs0), is_list(Rs0)
    ->  findall(R, ( member(R0, Rs0), atom(R0), lv_sentence(R0, R) ), Rewrite)
    ;   Rewrite = []
    ).

lv_verdict(right, right).
lv_verdict(wrong, wrong).

%% the first `{' to the last `}': a fence, or prose around it, is no JSON.
%% Since 3.0.0 a model's Python-like spelling of the same object is read
%% too: single-quoted strings, True/False/None, and trailing commas.
lv_json(Reply, J) :-
    atom(Reply),
    sub_atom(Reply, B, _, _, '{'), !,
    findall(E, sub_atom(Reply, E, 1, _, '}'), Es), Es \== [],
    max_list(Es, E0),
    E0 > B, L is E0 - B + 1,
    sub_atom(Reply, B, L, _, Inner),
    (   catch(json_parse(Inner, J), _, fail)
    ->  true
    ;   lv_loose_json(Inner, J)
    ->  true
    ;   lv_one_object(Inner, J)
    ).

%% The one object of a text that has other braces too, as in a closing word
%% (`Done {x}.'). Of two objects that both read, nobody knows which one is the
%% answer: there is none then.
lv_one_object(Text, J) :-
    atom_codes(Text, Cs), lv_objects(Cs, Os), Os = [_,_|_],
    findall(O, ( member(X, Os), atom_codes(A, X), lv_loose_parse(A, O), O = json([_|_]) ), [J]).

%% the texts from a `{' to the `}' that closes it, one behind the other
lv_objects([], []).
lv_objects([0'{|Cs], Os) :- lv_object(Cs, 1, none, Body, Rest), !,
    Os = [[0'{|Body]|Os1], lv_objects(Rest, Os1).
lv_objects([_|Cs], Os) :- lv_objects(Cs, Os).

lv_object([0'\\,C|Cs], N, in, [0'\\,C|B], R) :- !, lv_object(Cs, N, in, B, R).
lv_object([0'"|Cs], N, in, [0'"|B], R) :- !, lv_object(Cs, N, none, B, R).
lv_object([0'"|Cs], N, none, [0'"|B], R) :- !, lv_object(Cs, N, in, B, R).
lv_object([0'{|Cs], N, none, [0'{|B], R) :- !, N1 is N + 1, lv_object(Cs, N1, none, B, R).
lv_object([0'}|Cs], 1, none, [0'}], Cs) :- !.
lv_object([0'}|Cs], N, none, [0'}|B], R) :- !, N1 is N - 1, lv_object(Cs, N1, none, B, R).
lv_object([C|Cs], N, Q, [C|B], R) :- lv_object(Cs, N, Q, B, R).

lv_loose_json(Text, J) :-
    lv_loose_parse(Text, J).

%% Any JSON value, also written the way Python prints one (single quotes,
%% True/False/None, trailing commas). A word of another kind stays as it is,
%% so a text that is no JSON fails here, with no ball.
lv_loose_parse(Text, J) :-
    (   catch(json_parse(Text, J), _, fail)
    ->  true
    ;   atom_codes(Text, Cs0),
        lv_loose_codes(Cs0, none, Cs),
        atom_codes(Text1, Cs),
        catch(json_parse(Text1, J), _, fail)
    ).

lv_loose_codes([], _, []).
lv_loose_codes([39|Cs], none, [34|Out]) :- !,
    lv_loose_codes(Cs, quote(39), Out).
lv_loose_codes([34|Cs], none, [34|Out]) :- !,
    lv_loose_codes(Cs, quote(34), Out).
lv_loose_codes([C,D|Cs], quote(39), Out) :-
    C =:= 92, !,
    (   D =:= 39 -> Out = [39|Out1]
    ;   D =:= 34 -> Out = [92, 34|Out1]
    ;   Out = [92, D|Out1]
    ),
    lv_loose_codes(Cs, quote(39), Out1).
lv_loose_codes([C,D|Cs], quote(34), Out) :-
    C =:= 92, !,
    Out = [92, D|Out1],
    lv_loose_codes(Cs, quote(34), Out1).
lv_loose_codes([39|Cs], quote(39), [34|Out]) :- !,
    lv_loose_codes(Cs, none, Out).
lv_loose_codes([34|Cs], quote(34), [34|Out]) :- !,
    lv_loose_codes(Cs, none, Out).
lv_loose_codes([34|Cs], quote(39), [92,34|Out]) :- !,
    lv_loose_codes(Cs, quote(39), Out).
lv_loose_codes([C|Cs], quote(Q), [C|Out]) :-
    lv_loose_codes(Cs, quote(Q), Out).
lv_loose_codes(Cs, none, Out) :-
    lv_loose_word(Cs, W, Rest), W \== [], !,
    (   W == [84,114,117,101] -> W1 = [116,114,117,101]
    ;   W == [70,97,108,115,101] -> W1 = [102,97,108,115,101]
    ;   W == [78,111,110,101] -> W1 = [110,117,108,108]
    ;   W1 = W
    ),
    append(W1, Out1, Out),
    lv_loose_codes(Rest, none, Out1).
lv_loose_codes([44|Cs], none, Out) :- !,
    lv_loose_skip_ws(Cs, Rest),
    (   Rest = [N|_], memberchk(N, [125, 93])
    ->  lv_loose_codes(Rest, none, Out)
    ;   Out = [44|Out1],
        lv_loose_codes(Cs, none, Out1)
    ).
lv_loose_codes([C|Cs], none, [C|Out]) :-
    lv_loose_codes(Cs, none, Out).

lv_loose_word([C|Cs], [C|Ws], Rest) :-
    lv_letter(C), !,
    lv_loose_word(Cs, Ws, Rest).
lv_loose_word(Cs, [], Cs).

lv_letter(C) :- ( C >= 0'a, C =< 0'z ; C >= 0'A, C =< 0'Z ; C =:= 0'_ ).

lv_loose_skip_ws([C|Cs], Rest) :-
    memberchk(C, [32, 9, 10, 13]), !,
    lv_loose_skip_ws(Cs, Rest).
lv_loose_skip_ws(Cs, Cs).

lv_get(json(Pairs), K, V) :- memberchk(K-V, Pairs).

%% a sentence of a rewrite: trimmed, a stop at its end, and short
lv_sentence(R0, R) :-
    rv_split(R0, [S]),
    atom_length(S, L), L =< 300,
    (   sub_atom(S, _, 1, 0, Stop), memberchk(Stop, ['.', '!', '?']) -> R = S ; atom_concat(S, '.', R) ).

%% ---- saving an answer ---------------------------------------------------------

lv_apply(Kind, Ss, Open, Answers) :-
    lv_minor(Minor),
    forall(( member(answer(N, V, _, _), Answers), nth1(N, Open, item(S, _, R)) ),
           lv_verdict_save(Kind, S, R, V, Minor)),
    forall(( member(answer(N, wrong, Words, Rewrite), Answers), nth1(N, Open, Item) ),
           lv_repair(Kind, Ss, Item, Words, Rewrite)).

lv_verdict_save(Kind, S, R, V, Minor) :-
    lv_reading_text(Kind, R, RT),
    retractall(reason_live_verdict(Kind, S, RT, _)),
    (   V == right -> W = right ; W = wrong(Minor) ),
    assertz(reason_live_verdict(Kind, S, RT, W)),
    lv_count(verdicts).

lv_repair(Kind, Ss, item(S, _, R0), Words, Rewrite) :-
    forall(member(word(W, C, B), Words), lv_teach(Kind, Ss, S, W, C, B)),
    lv_items(Kind, Ss, Items1),
    (   memberchk(item(S, _, R1), Items1) -> true ; R1 = R0 ),
    (   R1 \== R0, R1 \== refused
    ->  true                                % the words changed it: judged next round
    ;   Rewrite \== [],
        lv_readings(Kind, Rewrite, RRs),
        \+ memberchk(refused, RRs)
    ->  retractall(reason_live_rewrite(Kind, S, _)),
        retractall(reason_live_verdict(Kind, S, tagger, _)),       % an old store's mark (rv_rewrite/3)
        assertz(reason_live_rewrite(Kind, S, Rewrite)),
        lv_count(rewrites)
    ;   true
    ).

%% A WORD IS TAUGHT ALONE, AND TAKEN BACK IF IT MOVED A CONFIRMED READING.
%% Only a word of the sentence is taught, in letters, and only what does
%% not hold already.
lv_teach(Kind, Ss, S, W0, C0, B0) :-
    downcase_atom(W0, W), downcase_atom(C0, C), downcase_atom(B0, B1),
    lv_letters(W),
    (   lv_lesson(Kind, S, W, C, B1, Lesson, Facts)
    ->  lv_confirmed(Kind, Ss, Before),
        forall(member(F, Facts), assertz(F)),
        lv_moved(Kind),
        lv_confirmed_now(Kind, Ss, Before, Kept),
        (   Kept == Before
        ->  assertz(reason_live_lesson(Kind, Lesson)),
            lv_count(lessons)
        ;   forall(member(F, Facts), ignore(retract(F))),
            lv_moved(Kind)
        )
    ;   true
    ).

%% the lexicon fact of a word for reason.pl's readers
lv_lesson(text, S, W, C, B, Fact, [Fact]) :-
    lv_in_sentence(S, W),
    lv_word_fact(C, W, B, Fact),
    \+ catch(Fact, _, fail).

lv_word_fact(noun, W, _, reason_noun(W)).
lv_word_fact(adjective, W, _, reason_adj(W)).
lv_word_fact(verb, W, B, reason_verb(W, B)) :- lv_letters(B).
lv_word_fact(proper, W, B, reason_proper(W, B)) :- lv_name(B).

lv_in_sentence(S, W) :-
    catch(reason_tokens(S, Tokens), _, fail),
    memberchk(word(W, _), Tokens).

lv_letters(W) :-
    atom(W), atom_codes(W, Cs), Cs \== [],
    length(Cs, L), L =< 40,
    forall(member(C, Cs), ( C >= 0'a, C =< 0'z )).

lv_name(W) :-
    atom(W), atom_codes(W, Cs), Cs \== [],
    forall(member(C, Cs), ( C >= 0'a, C =< 0'z ; C >= 0'0, C =< 0'9 ; C =:= 0'_ )).

%% a reader that caches what its words say is told a word changed (none
%% does since translate.pl went, at 2.0.0)
lv_moved(_).

%% S-ReadingText of each sentence whose reading the model confirmed, and
%% the same of the ones still read so after a lesson
lv_confirmed(Kind, Ss, Confirmed) :-
    lv_items(Kind, Ss, Items),
    findall(S-RT, ( member(item(S, _, R), Items), lv_reading_text(Kind, R, RT),
                    reason_live_verdict(Kind, S, RT, right) ),
            Confirmed).

lv_confirmed_now(Kind, Ss, Before, Kept) :-
    lv_items(Kind, Ss, Items),
    findall(S-RT, ( member(item(S, _, R), Items), lv_reading_text(Kind, R, RT),
                    memberchk(S-RT, Before) ),
            Kept).

%% ---- concepts and topics: the kinds ------------------------------------------------

lv_kinds(Terms, Items) :-
    findall(N-K, ( member(I, Items), lv_kind_item(I, N, K) ), Pairs0),
    list_to_set(Pairs0, Pairs),
    exclude(lv_kind_judged, Pairs, Open),
    (   Open == [] -> true
    ;   \+ reason_live_ready -> true
    ;   lv_kind_prompt(Terms, Open, System, User),
        lv_ask(1, System, User, Reply),
        lv_json(Reply, J),
        lv_get(J, kinds, Ks), is_list(Ks)
    ->  lv_minor(Minor),
        forall(( member(Kj, Ks), lv_get(Kj, n, N), integer(N), nth1(N, Open, Name-Kind),
                 lv_get(Kj, verdict, V0), lv_verdict(V0, V) ),
               lv_kind_save(Name, Kind, V, Kj, Minor))
    ;   true
    ).

lv_kind_item(concept(N, K, _), N, K).
lv_kind_item(topic(N, K, _), N, K).

lv_kind_judged(N-K) :-
    (   reason_live_verdict(kinds, N, K, right)
    ->  true
    ;   reason_live_verdict(kinds, N, K, wrong(M)), lv_minor(M)
    ).

lv_kind_save(Name, Kind, V, Kj, Minor) :-
    retractall(reason_live_verdict(kinds, Name, Kind, _)),
    (   V == right
    ->  assertz(reason_live_verdict(kinds, Name, Kind, right))
    ;   assertz(reason_live_verdict(kinds, Name, Kind, wrong(Minor))),
        (   lv_get(Kj, kind, K0), atom(K0), downcase_atom(K0, K),
            lv_kind_name(K), K \== Kind
        ->  retractall(reason_live_kind(Name, _)),
            assertz(reason_live_kind(Name, K)),
            lv_count(kinds)
        ;   true
        )
    ),
    lv_count(verdicts).

lv_kind_name(name).
lv_kind_name(individual).
lv_kind_name(class).
lv_kind_name(property).
lv_kind_name(relation).
lv_kind_name(word).

lv_kind_prompt(Terms, Open, System, User) :-
    System = 'You check what a reader of controlled English said each subject of a text is. The kinds are: name (a proper noun: a person, a place, a company), individual (a thing the text introduced with a or an, named like car_1), class (a common noun), property (an adjective), relation (a verb that relates things), word (a quoted word the text talks about).

Answer with one JSON object and nothing else:
{"kinds": [{"n": 1, "verdict": "right"}, {"n": 2, "verdict": "wrong", "kind": "name"}]}

verdict is "right" when the kind given is the subject\'s kind in the text; for "wrong", kind is the right one.',
    lv_term_text(Terms, TermsText),
    findall(Line, ( nth1(N, Open, Name-Kind), format(atom(Line), '~w. ~w: ~w', [N, Name, Kind]) ), Lines),
    atomic_list_concat(Lines, '\n', Body),
    format(atom(User), 'The text, as the terms the reader made of it:~n~n~w~n~nEach subject and the kind it was given:~n~n~w', [TermsText, Body]).

%% ---- an explanation: its verbs ---------------------------------------------------

lv_explanation(Text) :-
    (   Text == '' -> true
    ;   lv_judged(explanation, Text, Text) -> true
    ;   \+ reason_live_ready -> true
    ;   System = 'A program wrote an explanation in English from a proof. Check its verbs: after a singular subject a verb is in the third person singular (owns, has, carries, goes). Give each verb form that is wrong, with its base form and its right third person singular.

Answer with one JSON object and nothing else:
{"verdict": "right", "verbs": []}
or
{"verdict": "wrong", "verbs": [{"base": "carry", "third": "carries"}]}',
        format(atom(User), 'The explanation:~n~n~w', [Text]),
        lv_ask(1, System, User, Reply),
        lv_json(Reply, J),
        lv_get(J, verdict, V0), lv_verdict(V0, V)
    ->  lv_minor(Minor),
        retractall(reason_live_verdict(explanation, Text, Text, _)),
        (   V == right
        ->  assertz(reason_live_verdict(explanation, Text, Text, right))
        ;   assertz(reason_live_verdict(explanation, Text, Text, wrong(Minor))),
            (   lv_get(J, verbs, Vs), is_list(Vs) -> true ; Vs = [] ),
            forall(member(Vj, Vs), lv_third_save(Vj))
        ),
        lv_count(verdicts)
    ;   true
    ).

lv_third_save(Vj) :-
    (   lv_get(Vj, base, B0), lv_get(Vj, third, T0), atom(B0), atom(T0),
        downcase_atom(B0, B), downcase_atom(T0, T),
        lv_letters(B), lv_letters(T),
        \+ ( catch(reason_third(B, T1), _, fail), T1 == T )
    ->  retractall(reason_live_third(B, _)),
        assertz(reason_live_third(B, T)),
        lv_count(thirds)
    ;   true
    ).

%% ---- the typology's meanings: their topics ----------------------------------------
%%
%% A meaning library(reasoning/typology) reads is an English word for one
%% sense (`lime', `file'). Where a word has several and the tables give a
%% meaning no topic, the reader cannot choose by the context; the model
%% gives such a meaning its topics, from the topics the tables know, and
%% the reader then chooses as with a topic row.

lv_topics(Lang, Text, Meanings0, Known) :-
    exclude(lv_topics_asked, Meanings0, Meanings),
    (   Meanings == [] -> true
    ;   Known == [] -> true
    ;   \+ reason_live_ready -> true
    ;   lv_topic_prompt(Lang, Text, Meanings, Known, System, User),
        lv_ask(topics, System, User, Reply),
        lv_json(Reply, J),
        lv_get(J, topics, Items), is_list(Items)
    ->  forall(member(M, Meanings), lv_topic_save(M, Items, Known)),
        lv_topics_held(Lang, Meanings)
    ;   true
    ).

lv_topics_asked(M) :- reason_live_topics(M, _).

%% the topics the reply gives M, each one of Known, three at most; none
%% where it does not name M
lv_topic_save(M, Items, Known) :-
    (   member(I, Items), lv_get(I, meaning, M0), atom(M0), downcase_atom(M0, M)
    ->  (   lv_get(I, topics, Ts0), is_list(Ts0) -> true ; Ts0 = [] ),
        findall(T, ( member(T0, Ts0), atom(T0), downcase_atom(T0, T), memberchk(T, Known) ), Ts1),
        list_to_set(Ts1, Ts2),
        lv_topics_first(3, Ts2, Ts)
    ;   Ts = []
    ),
    retractall(reason_live_topics(M, _)),
    assertz(reason_live_topics(M, Ts)).

%% THE REFERENCE SENTENCES HOLD THE TOPICS (templates/references.pl,
%% typology_references/2): each meaning's topics, one meaning at a time in
%% the reply's order, are kept only where no reference sentence of the
%% language stops holding for them; a meaning whose topics take a reading
%% away gets none (`topics_refused'), and is not asked again. The readings
%% are static ones: this runs while live mode works. The meanings are saved
%% again in the order asked.
lv_topics_held(Lang, Meanings) :-
    findall(M-Ts, ( member(M, Meanings), reason_live_topics(M, Ts) ), All),
    forall(member(M-_, All), lv_topics_set(M, [])),
    lv_refs_failed(Lang, F0),
    forall(( member(M-Ts, All), Ts \== [] ),
           (   lv_topics_set(M, Ts),
               lv_refs_failed(Lang, F),
               (   subtract(F, F0, [])
               ->  lv_count(topics)
               ;   lv_topics_set(M, []),
                   lv_count(topics_refused)
               )
           )),
    findall(M-Ts, ( member(M-_, All), reason_live_topics(M, Ts) ), Final),
    forall(member(M-_, All), retractall(reason_live_topics(M, _))),
    forall(member(M-Ts, Final), assertz(reason_live_topics(M, Ts))).

lv_topics_set(M, Ts) :-
    retractall(reason_live_topics(M, _)),
    assertz(reason_live_topics(M, Ts)).

lv_refs_failed(Lang, F) :-
    catch(typology_references(Lang, F), _, F = []).

lv_topics_first(N, Xs, Ys) :-
    (   length(Xs, L), L =< N -> Ys = Xs ; length(Ys, N), append(Ys, _, Xs) ).

lv_topic_prompt(Lang, Text, Meanings, Known, System, User) :-
    System = 'A reader of sentences chooses between the meanings of a word by the topics of the words around it. Each meaning is an English word for one sense of a word in the sentence. Give each meaning 0 to 3 topics, only from the topics listed, and only a topic the meaning is clearly about; give [] where none fits.

Answer with one JSON object and nothing else, one entry a meaning:
{"topics": [{"meaning": "apple", "topics": ["food", "plant"]}, {"meaning": "hammer", "topics": ["tool"]}, {"meaning": "idea", "topics": []}]}',
    atomic_list_concat(Known, ', ', KnownText),
    atomic_list_concat(Meanings, '\n', MeaningText),
    format(atom(User), 'The language: ~w~nThe sentence: ~w~n~nThe topics: ~w~n~nThe meanings:~n~w',
           [Lang, Text, KnownText, MeaningText]).

%% ---- a typology sentence the grammar does not read (since 1.180.0) ----------------
%%
%% reason_live_typology(+Lang, +Sentences): the sentences of Lang the
%% grammar reads nothing of, or reads into an IR level 2 has no logic form
%% for, in ONE call, each asked once. typology_read/3,4 and logic_read/3
%% call it in live mode for a text they read nothing of; tools/logic/
%% live.pl calls it for a file of them, some at a time. The model is shown
%% the read sentences nearest each one (lexicon/prose-read.tsv: a sentence,
%% its IR and its Cocolog) and the words no table of Lang has, and gives
%% for each sentence the template rows of those words, its IR, its Cocolog
%% and a REWRITE: the same meaning in one or more plain sentences. What is
%% kept:
%%
%%   a row        a fact of the template's own kinds (a noun, an
%%                adjective, an adverb, a verb, a name) for a word the
%%                sentence has and no table has, and no row of its kind
%%                has its meaning and its word; added to this machine's
%%                tables (the store muted) and kept where no read sentence
%%                with its word (ten at most) then reads otherwise:
%%                reason_live_row(Lang, Row). typology_load/1 adds the
%%                rows saved. In a language other than English a row
%%                gives its meaning, a word of an open class (no adverb
%%                `sin' meaning `without'), a noun its gender where the
%%                template's nouns have one, a verb a row a form
%%                (ty_verb/6, ty_participle/3), and an adposition no
%%                table has is a row too (ty_adposition/3); a German noun
%%                keeps its capital, and is a word no table has, not a
%%                name; the read sentences are English, so no row of
%%                another language is held to them.
%%   an IR        where the grammar still reads nothing: the model's IR,
%%                where typology_write/3 writes it into Lang and the text
%%                written keeps the sentence's words (lv_ty_faithful/2);
%%                else the grammar's reading of the rewrite, where every
%%                sentence of it reads (several joined, and([...])), it
%%                keeps the sentence's words, and the reading writes:
%%                reason_live_ir(Lang, Sentence, IR).
%%   a Cocolog    level 2's, from the IR the sentence has, and nothing
%%                else (since 1.183.0: the path is the text, the IR, the
%%                Cocolog). Where level 2 has no logic form for the IR,
%%                or there is no IR, a REFERENCE is kept, which is no
%%                translation: the model's Cocolog, where it keeps the
%%                sentence's words (in another language, where the
%%                sentences it is said back as keep them: its words are
%%                the meanings), cocolog_read/2 reads it and every group
%%                of its items is said as a sentence of Lang that reads
%%                back to them (no general sentence: `zzqq holds for
%%                force.' is none); else level 2's Cocolog of the
%%                rewrite's reading, said back the same way:
%%                reason_live_code(Lang, Sentence, Cocolog), what level 2
%%                should make of the sentence (logic_reference/3).
%%   the answer   reason_live_asked(Lang, Sentence, live(IRFrom, CodeFrom,
%%                IRText, CodeText)): IRFrom grammar, rows, model, rewrite
%%                or none; CodeFrom logic or none (through 1.182.0 model
%%                and rewrite too, the reference counted); the two
%%                texts what the IR and the Cocolog were written back as
%%                ('' for none). A sentence with this fact is never sent
%%                again. A sentence the grammar reads into an IR is not
%%                sent, and nothing is saved (since 1.183.0; through
%%                1.182.0 only one level 2 had a Cocolog for).
%%
%% A SECOND ROUND (REASON_LIVE_ROUNDS, 2 unless set) sends the sentences
%% with no IR again (through 1.182.0 those with no Cocolog too), in one
%% call, each with what was wrong:
%% the IR that did not write, or the words its text left out; the rewrite
%% sentence that did not read, or the words it left out; the Cocolog that
%% did not read or say back. What the first round kept stands. A reply
%% that will not parse saves nothing for its round, and a sentence no
%% round answered is asked again at its next read. Each read and write the
%% checks make has 4 000 000 inferences.

reason_live_typology(L, Ss) :- lv_busy(lv_typology(L, Ss)).

lv_typology(L, Ss0) :-
    findall(S, ( member(S0, Ss0), ty_live_key(S0, S), \+ reason_live_asked(L, S, _) ), Ss1),
    list_to_set(Ss1, Ss),
    (   Ss == [] -> true
    ;   \+ reason_live_ready -> true
    ;   lv_ty_items(L, Ss, 1, Items0),
        partition(lv_ty_reads, Items0, Read, Items1),
        length(Read, NR), lv_count(typology_read, NR),
        lv_ty_renumber(Items1, 1, Items),
        Items \== [],
        lv_ty_round(L, Items, 1, Outs)
    ->  forall(member(S-Out, Outs),
               ( assertz(reason_live_asked(L, S, Out)), lv_count(typology_items) ))
    ;   true
    ).

%% A sentence the grammar reads into an IR is not sent: nothing is saved
%% for it, and nothing need be. ITS COCOLOG IS LEVEL 2'S, FROM THAT IR, OR
%% NONE (since 1.183.0: the path is the text, the IR, the Cocolog; through
%% 1.182.0 one level 2 had no form for was sent, and the model's Cocolog
%% was kept as its translation).
lv_ty_reads(item(_, _, IR, _, _, _)) :-
    IR \== none.

%% item(N, Sentence, IR, From, Unknown, Why): IR the grammar's first
%% reading, or what a round before kept, or none; From where it came from
%% (grammar, model, rewrite, none); Unknown the words no table has; Why
%% what was wrong in the round before ([] in the first).
lv_ty_items(_, [], _, []).
lv_ty_items(L, [S|Ss], N, [item(N, S, IR, From, Us, [])|Is]) :-
    lv_ty_static(L, S, IR),
    ( IR == none -> From = none ; From = grammar ),
    lv_ty_unknown(L, S, Us),
    N1 is N + 1,
    lv_ty_items(L, Ss, N1, Is).

%% One round: the call, the rows, each sentence's answer; then, for the
%% sentences with no IR, the next round, whose answers stand
%% in their place where it gave any.
lv_ty_round(L, Items, Round, Outs) :-
    lv_ty_prompt(L, Items, System, User),
    lv_ask(typology, System, User, Reply),
    lv_json(Reply, J),
    lv_get(J, sentences, As), is_list(As),
    lv_ty_rows(L, Items, As, Kept),
    findall(S-Out-Why, ( member(I, Items), arg(2, I, S), lv_ty_one(L, I, As, Kept, Out, Why) ), R1),
    lv_int('REASON_LIVE_ROUNDS', 2, Max),
    findall(I2, ( Round < Max,
                  member(S-live(F, _, _, _)-Why, R1), F == none,
                  member(I, Items), arg(2, I, S),
                  lv_ty_again(L, I, F, Why, I2) ), Again0),
    lv_ty_renumber(Again0, 1, Again),
    (   Again == []
    ->  Outs2 = []
    ;   Round1 is Round + 1,
        ( lv_ty_round(L, Again, Round1, Outs2) -> true ; Outs2 = [] )
    ),
    findall(S-Out, ( member(S-Out1-_, R1), ( memberchk(S-Out2, Outs2) -> Out = Out2 ; Out = Out1 ) ), Outs).

%% The item of a sentence asked again: the IR a round kept, where it kept
%% one, and what was wrong.
lv_ty_again(L, item(N, S, IR0, From0, Us, _), F, Why, item(N, S, IR, From, Us, Why)) :-
    (   F \== none, reason_live_ir(L, S, IR1) -> IR = IR1, From = F
    ;   F \== none -> IR = IR0, From = From0
    ;   IR = IR0, From = From0
    ).

lv_ty_renumber([], _, []).
lv_ty_renumber([item(_, S, IR, F, Us, W)|Is], N, [item(N, S, IR, F, Us, W)|Js]) :-
    N1 is N + 1,
    lv_ty_renumber(Is, N1, Js).

lv_ty_limit(G) :-
    catch(call_with_inference_limit(once(G), 4000000, R), _, fail),
    R \== inference_limit_exceeded.

%% The grammar's first reading, a refused one passed by (since 1.190.0,
%% typology.pl's ty_live_refused/3, as typology_read/4 passes it by).
lv_ty_static(L, S, IR) :-
    (   lv_ty_limit(( ty_read_static(L, S, IR0, []), \+ ty_live_refused(L, S, IR0) ))
    ->  IR = IR0
    ;   IR = none
    ).

lv_ty_logic(IR, U) :- lv_ty_limit(logic_from_ir(IR, U)).

%% A joined reading's logic form: the whole's, else its parts' items in
%% one utterance.
lv_ty_logic_any(IR, U) :-
    (   lv_ty_logic(IR, U) -> true
    ;   nonvar(IR), IR = and(IRs), is_list(IRs),
        maplist(lv_ty_logic, IRs, Us),
        findall(I, ( member(utterance(_, Is), Us), member(I, Is) ), Items),
        U = utterance(assertion, Items)
    ).

lv_ty_unknown(L, S, Us) :- typology_unknown(L, S, Us).

%% The words a row may name (since 1.191.0): the ones no table has first,
%% then every other word of the sentence, as written and in small letters.
lv_ty_row_words(L, S, Us0, Us) :-
    findall(W, ( catch(( ty_surface(S, _, _, _, Ws0), ty_uncomma(L, Ws0, Ws) ), _, fail),
                 member(W0, Ws), atom(W0), W0 \== ',',
                 ( W = W0 ; downcase_atom(W0, W), W \== W0 ) ), Ws1),
    append(Us0, Ws1, Us2),
    list_to_set(Us2, Us).

%% ---- the examples: the read sentences nearest a sentence ----

%% lexicon/prose-read.tsv, read once a process into '$lv_ex'(Id, Sentence,
%% IR, Cocolog) and '$lv_exw'(Word, Id), this machine's own (the store
%% muted). A sentence's words are its letters' runs in lower case, three
%% letters or more, less the commonest words.
lv_ex_ready :-
    (   nb_current('$lv_ex_made', yes) -> true
    ;   with_local_clauses(lv_ex_make),
        nb_setval('$lv_ex_made', yes)
    ).

lv_ex_make :-
    retractall('$lv_ex'(_, _, _, _)),
    retractall('$lv_exw'(_, _)),
    retractall('$lv_exk'(_, _)),
    (   catch(absolute_file_name(library('reasoning/lexicon/prose-read.tsv'), F, [access(read)]), _, fail)
    ->  read_file_to_codes(F, Cs), atom_codes(A, Cs),
        atomic_list_concat(Ls, '\n', A),
        lv_ex_lines(Ls, 1)
    ;   true
    ).

lv_ex_lines([], _).
lv_ex_lines([Line|Ls], Id) :-
    (   atomic_list_concat([S, IR, C], '\t', Line)
    ->  assertz('$lv_ex'(Id, S, IR, C)),
        (   sub_atom(IR, B, 1, _, '('), sub_atom(IR, 0, B, _, K), \+ '$lv_exk'(K, _)
        ->  assertz('$lv_exk'(K, Id))
        ;   true
        ),
        lv_words(S, Ws),
        forall(member(W, Ws), assertz('$lv_exw'(W, Id)))
    ;   true
    ),
    Id1 is Id + 1,
    lv_ex_lines(Ls, Id1).

:- dynamic('$lv_ex'/4).
:- dynamic('$lv_exw'/2).
:- dynamic('$lv_exk'/2).

lv_words(S, Ws) :-
    atom_codes(S, Cs),
    maplist(lv_word_code, Cs, Cs1),
    atom_codes(A, Cs1),
    atomic_list_concat(Ws0, ' ', A),
    lv_uncontract(Ws0, Ws2),
    findall(W, ( member(W, Ws2), atom_length(W, N), N >= 3, \+ lv_common(W), \+ lv_read_as_word(W) ), Ws1),
    list_to_set(Ws1, Ws).

%% A WORD THE GRAMMAR READS AS OTHER WORDS IS NO WORD TO KEEP (since
%% 1.206.0): a row of ty_read_as/3 of one word (`hereof' read as `of
%% this', `thereof' as `of it') is written back as its words, so `The twigs
%% hereof are physic.' is said back as `The twigs of this are physic.'.
lv_read_as_word(W) :-
    catch(typology:'$ty_readas'(W, _, [], _), _, fail), !.

%% A CONTRACTION'S VERB IS NO WORD TO KEEP (since 1.191.0): `wasn't' is
%% `wasn' and `t' once its quote is a space, and the writer says `was not',
%% so `He wasn't going to admit his mistake.' lost `wasn' and one word in
%% four. The verb before n't is an auxiliary (was, could, do, can, would);
%% its `not' is the logic words' (lv_logic_word/2), which hold it.
lv_uncontract([W, t|R], R1) :- sub_atom(W, _, 1, 0, n), !, lv_uncontract(R, R1).
lv_uncontract([W|R], [W|R1]) :- !, lv_uncontract(R, R1).
lv_uncontract([], []).

lv_word_code(C, D) :-
    (   C >= 0'A, C =< 0'Z -> D is C + 32
    ;   C >= 0'a, C =< 0'z -> D = C
    ;   C > 127 -> D = C
    ;   D = 32
    ).

lv_common(W) :-
    memberchk(W, [the, and, for, with, was, were, are, his, her, him, she, they, them,
                  their, this, that, from, into, not, but, has, had, have, its, our,
                  you, your, who, which, what, all, one, will, would, can, could,
                  los, las, una, unos, unas, del, por, para, les, des, une, aux, dans, sur, avec,
                  pour, gli, della, delle, dei, degli, nel, nella, nei, sul, sulla, per, uno,
                  der, das, dem, ein, eine, einen, einem, einer, und, mit, von, zum, zur, sie,
                  ist, sind, est, sont, che, que, qui, wie]).

%% The examples of a batch: the first read sentence of each kind of IR
%% (its functor's name, '$lv_exk'/2, twelve at most), then for each sentence the three read
%% sentences that share the most of its words; each once.
lv_ty_examples(Items, Exs) :-
    lv_ex_ready,
    findall(Id, '$lv_exk'(_, Id), Base0),
    lv_take(12, Base0, Base),
    findall(Id, ( member(item(_, S, _, _, _, _), Items), lv_nearest(S, 3, Ids), member(Id, Ids) ), Near),
    append(Base, Near, All0),
    list_to_set(All0, All),
    findall(ex(S, IR, C), ( member(Id, All), '$lv_ex'(Id, S, IR, C) ), Exs).

lv_take(N, Xs, Ys) :- ( length(Xs, L), L =< N -> Ys = Xs ; length(Ys, N), append(Ys, _, Xs) ).

lv_nearest(S, K, Ids) :-
    lv_words(S, Ws),
    findall(Id, ( member(W, Ws), '$lv_exw'(W, Id) ), Hits),
    msort(Hits, Sorted),
    clumped(Sorted, Counts),
    findall(Neg-Id, ( member(Id-C, Counts), Neg is -C ), Ps),
    keysort(Ps, Best),
    findall(Id, member(_-Id, Best), Ids0),
    lv_take(K, Ids0, Ids).

%% ---- the prompt ----

%% THE SYSTEM PROMPT HAS EVERY SHAPE OF THE IR (since 1.181.0): each
%% functor/arity the read sentences' IRs have, how many of them have it,
%% and the shortest with it; and the tenses and determiners they have. It
%% is made once a process from lexicon/prose-read.tsv, and the API keeps
%% it in its cache (lv_body/7), so a call after the first pays a tenth for
%% it. Through 1.180.0 the model saw twelve examples and the three nearest
%% a sentence, and made up shapes the writer has no rule for.
lv_ty_system_all(System) :-
    lv_ty_system(S0),
    lv_ty_shapes(Shapes),
    atomic_list_concat([S0, '\n\n', Shapes], System).

lv_ty_shapes(Text) :-
    (   nb_current('$lv_shapes', T0), atom(T0)
    ->  Text = T0
    ;   lv_ex_ready,
        findall(F/A-Len-S-IRt, ( '$lv_ex'(_, S, IRt, _), catch(term_to_atom(IR, IRt), _, fail),
                                 atom_length(IRt, Len), lv_sub(IR, X), compound(X), X \= [_|_], functor(X, F, A) ), Rs),
        findall(K, member(K-_-_-_, Rs), Ks0), msort(Ks0, Ks1), clumped(Ks1, KC0),
        findall(N-K, ( member(K-C, KC0), N is -C ), KC1), keysort(KC1, KC),
        %% F/A written as text (~a/~d), never ~w: an operator a library the
        %% process loaded declares would be bracketed, `(abs)/1', and the
        %% system text -- a cached request's bytes -- would hang on the libraries
        findall(Line, ( member(N-K, KC), C is -N, K = F1/A1,
                        findall(Len-S-IRt, member(K-Len-S-IRt, Rs), Es), msort(Es, [_-S1-I1|_]),
                        format(atom(Line), '~a/~d (~d): ~w  =>  ~w', [F1, A1, C, S1, I1]) ), Lines),
        atomic_list_concat(Lines, '\n', ShapeText),
        lv_ty_values(tense, TT), lv_ty_values(det, DT),
        format(atom(Text), '== Every shape of the IR the translator writes: functor/arity (how many read sentences have it): the shortest of them  =>  its IR ==~n~w~n~n== The tenses (a clause\'s second argument, a copula\'s and an existence\'s first) ==~n~w~n~n== The determiners (np/4\'s third argument) ==~n~w~n~nAn IR with a functor, a tense or a determiner not in these lists does not write.',
               [ShapeText, TT, DT]),
        nb_setval('$lv_shapes', Text)
    ).

lv_ty_values(Kind, Text) :-
    findall(V, ( '$lv_ex'(_, _, IRt, _), catch(term_to_atom(IR, IRt), _, fail), lv_sub(IR, X), lv_ty_value(Kind, X, V) ), Vs0),
    msort(Vs0, Vs1), clumped(Vs1, VC0),
    findall(N-V, ( member(V-C, VC0), N is -C ), VC1), keysort(VC1, VC),
    findall(T, ( member(N-V, VC), C is -N, format(atom(T), '~q (~d)', [V, C]) ), Ts),
    atomic_list_concat(Ts, ', ', Text).

lv_ty_value(tense, X, V) :- compound(X), ( X = clause(_, V, _, _, _) ; X = clause(_, V, _, _, _, _) ; X = copula(V, _, _, _) ; X = exist(V, _, _) ), ground(V).
lv_ty_value(det, X, V) :- compound(X), X = np(_, _, V, _), ground(V).

lv_sub(T, T).
lv_sub(T, X) :- compound(T), T =.. [_|As], member(A, As), lv_sub(A, X).

lv_ty_prompt(L, Items, System, User) :-
    lv_ty_system_all(System),
    lv_ty_examples(Items, Exs),
    findall(Line, ( member(ex(S, IR, C), Exs),
                    format(atom(Line), 'Sentence: ~w~nIR: ~w~nCocolog: ~w~n', [S, IR, C]) ), ExLines),
    atomic_list_concat(ExLines, '\n', ExText),
    findall(Line, ( member(I, Items), lv_ty_item_text(I, Line) ), ItemLines),
    atomic_list_concat(ItemLines, '\n', ItemText),
    (   member(item(_, _, _, _, _, W), Items), W \== []
    ->  Head = '== The sentences, asked again: give what was wrong anew =='
    ;   Head = '== The sentences =='
    ),
    format(atom(User), 'The language: ~w~n~n== Examples: sentences the translator reads, with their IR and Cocolog ==~n~n~w~n~w~n~n~w',
           [L, ExText, Head, ItemText]).

lv_ty_item_text(item(N, S, IR, From, Us, Why), Line) :-
    (   Us == [] -> UT = 'none' ; atomic_list_concat(Us, ', ', UT) ),
    (   IR == none
    ->  Note = 'The grammar reads nothing of it.'
    ;   From == grammar
    ->  format(atom(Note), 'The grammar reads its IR as ~q, but level 2 has no Cocolog for that IR.', [IR])
    ;   format(atom(Note), 'Its IR is kept: ~q; level 2 has no Cocolog for it.', [IR])
    ),
    (   Why == []
    ->  WT = ''
    ;   atomic_list_concat(Why, '\n   ', W0),
        format(atom(WT), '   What was wrong:~n   ~w~n', [W0])
    ),
    lv_ty_refused_note(S, RN0),
    ( RN0 == '' -> RN = '' ; format(atom(RN), '   ~w', [RN0]) ),
    format(atom(Line), '~w. ~w~n   Words no table has: ~w~n   ~w~n~w~w', [N, S, UT, Note, RN, WT]).

%% WHAT A READER OF MEANING REFUSED (since 1.190.0): each IR refused for
%% the sentence (reason_live_refused/4) and why, a line each, so the model
%% asked the line again reads it otherwise; '' where none was.
lv_ty_refused_note(S, Note) :-
    findall(Line, ( reason_live_refused(_, S, R, W),
                    format(atom(Line), 'A reader of meaning refused the IR ~q: ~w~n', [R, W]) ), Lines),
    atomic_list_concat(Lines, '', Note).

lv_ty_system('You help a rule-based translator. It reads a sentence into an IR (level 1: one Prolog term) and the IR into Cocolog (level 2: Prolog facts and rules). The sentences below are ones it cannot read, or whose IR has no Cocolog. For each sentence give:

1. "rows": a template row for each word in its list of words no table has, so the translator knows the word. Give a row only for a listed word. The kinds:
   {"kind": "noun", "word": "tiger", "plural": "tigers", "animacy": "animate"}   (animacy: person, animate or inanimate)
   {"kind": "adjective", "word": "devilled"}
   {"kind": "adverb", "word": "straightaway"}
   {"kind": "verb", "base": "dynamize", "past": "dynamized", "participle": "dynamized"}
   {"kind": "name", "written": "Hollywood", "gender": "none", "animacy": "inanimate"}   (gender: m, f or none)
   For a language other than English: every row adds "meaning", the English word for it; a noun row adds "gender" (m or f; in German also n); a verb row gives, in place of base, past and participle, "forms": every form of the verb the sentence has and its other forms of the same tense, each {"tense": T, "person": P, "form": F} with T present, past, imperfect, future, conditional or infinitive and P sg, pl, sg(1), sg(2), pl(1) or pl(2) (sg alone is the third person; an infinitive is sg), and "participle"; and an adposition no table has is a row too: {"kind": "adposition", "word": "sin", "meaning": "without"}.
2. "ir": the sentence as ONE IR term, in exactly the shapes and argument orders the examples use. A meaning is the English base word in lower case (a noun in the singular, a verb in its base form); a meaning of several words is joined by _ (no_longer, round_off). A variable is a capital letter. Use only functors the examples use. The translator writes the IR back into the language, and the IR is kept only where that text keeps the sentence\'s words.
3. "cocolog": the sentence in Cocolog, in the shapes the examples use: facts and rules, each ending with a full stop, separated by a space. Keep the sentence\'s words in it.
4. "rewrite": the WHOLE meaning said again in plain sentences of the language, in the forms the example sentences have (a subject, a verb and its objects, common words): one sentence where one will do, else two or three short ones. Keep every content word of the sentence (its nouns, verbs, adjectives and adverbs); leave nothing out. The translator reads each sentence of the rewrite, and keeps it only where every one reads and the rewrite keeps the sentence\'s words. For a sentence that is already plain, the sentence itself.

Answer with one JSON object and nothing else, one entry a sentence, n its number:
{"sentences": [{"n": 1, "rows": [], "ir": "phrase(np(egg,pl,indef,[devilled]))", "cocolog": "egg(a(pl(devilled(egg)))). devilled(a(pl(devilled(egg)))).", "rewrite": "Devilled eggs."}]}').

%% ---- the answer ----

%% The rows of the reply: built, added, and kept where no read sentence
%% with the word reads otherwise. A ROW MAY NAME ANY WORD OF THE SENTENCE
%% (since 1.191.0), not only one no table has: a word a table has in
%% another class only (`tailgate', a noun of noun.txt, the verb of `It is
%% dangerous to tailgate another vehicle.'; `Hungarians', an adjective's
%% word) had no way in. A row must still be new for its kind
%% (lv_ty_row_new/1) and hold for the read sentences with its word
%% (lv_ty_row_holds/2), as a row of a word no table has must.
lv_ty_rows(L, Items, As, Kept) :-
    findall(R-W, ( member(I, Items), I = item(N, S, _, _, Us0, _),
                   lv_ty_row_words(L, S, Us0, Us),
                   member(A, As), lv_get(A, n, N),
                   lv_get(A, rows, Rs), is_list(Rs),
                   member(Rj, Rs), lv_ty_row(L, Us, Rj, R, W) ), RWs0),
    list_to_set(RWs0, RWs1),
    include(lv_ty_row_new, RWs1, RWs),
    (   RWs == []
    ->  Kept = []
    ;   with_local_clauses(forall(member(R-_, RWs), assertz(R))),
        lv_ty_remake(L),
        partition(lv_ty_row_holds(L), RWs, Kept, Dropped),
        (   Dropped == []
        ->  true
        ;   lv_ty_rows_drop(L, Dropped)
        ),
        forall(( member(R-_, Kept), \+ reason_live_row(L, R) ),
               ( assertz(reason_live_row(L, R)), lv_count(typology_rows) )),
        length(Dropped, ND), lv_count(typology_rows_refused, ND)
    ).

%% A row is new where no row of its kind has its meaning and its word: the
%% model gave `hero' the regular class beside the table's `oes' row, and
%% the two made one plural twice.
lv_ty_row_new(R-_) :-
    \+ call(R),
    \+ lv_ty_row_had(R).

lv_ty_row_had(ty_noun_in(L, M, _, _, W, _)) :-
    once(( ty_noun_in(L, M, _, _, W, _) ; ty_noun(L, M, _, _, W, _) )).
lv_ty_row_had(ty_noun(L, M, _, _, W, _)) :-
    once(( ty_noun_in(L, M, _, _, W, _) ; ty_noun(L, M, _, _, W, _) )).
lv_ty_row_had(ty_adjective(L, M, _, _, W)) :- once(ty_adjective(L, M, _, _, W)).
lv_ty_row_had(ty_adverb(L, M, W)) :- once(ty_adverb(L, M, W)).
lv_ty_row_had(ty_verb_in(L, M, B, _)) :-
    once(( ty_verb_in(L, M, B, _) ; ty_irregular_verb(L, M, B, _, _) )).
lv_ty_row_had(ty_irregular_verb(L, M, B, _, _)) :-
    once(( ty_verb_in(L, M, B, _) ; ty_irregular_verb(L, M, B, _, _) )).
lv_ty_row_had(ty_participle(L, M, _)) :- once(ty_participle(L, M, _)).

lv_ty_remake(L) :-
    with_local_clauses(( ty_unexpand(L), ty_expand(L),
                         ty_vfirst_make(L), ty_feats_make(L), ty_marked_make(L) )).

%% ROWS REFUSED GO WITH THEIR FORMS (since 1.186.0): the forms the classes
%% made go first, while their rows are there for ty_unexpand/1 to find
%% them by, then the rows, then the tables are made again (as
%% lv_rows_forget/0 does). Through 1.185.0 the rows went first, and their
%% forms stayed in the process: the model's noun row of `mailing' was
%% refused (it made a read sentence read otherwise), `mailings' still read,
%% and the answer said its IR was the grammar's with rows no store kept --
%% 8 of the 253 lines asked in 1.186.0's run, none of which a fresh process
%% read back.
lv_ty_rows_drop(L, Dropped) :-
    with_local_clauses(( ty_unexpand(L), forall(member(R-_, Dropped), ignore(retract(R))) )),
    lv_ty_remake(L).

%% One sentence's answer: its IR (the one it has, the grammar's with the
%% rows, the model's, the rewrite's), its Cocolog (level 2's, the model's,
%% the rewrite's), the IR and the Cocolog saved where they are new, and
%% Why, what was wrong with each part that was refused.
lv_ty_one(L, item(N, S, IR0, From0, _, _), As, Kept, live(From, Code, T1, T2), Why) :-
    (   member(A, As), lv_get(A, n, N) -> true ; A = json([]) ),
    (   IR0 \== none
    ->  IR = IR0, From = From0, WI = []
    ;   Kept \== [], lv_ty_static(L, S, IR1), IR1 \== none
    ->  IR = IR1, From = rows, WI = []
    ;   lv_ty_model_ir(L, S, A, IR2, W1), W1 == ok
    ->  IR = IR2, From = model, WI = [],
        assertz(reason_live_ir(L, S, IR2)), lv_count(typology_irs)
    ;   lv_ty_model_ir(L, S, A, _, W1),
        lv_ty_rewrite_ir(L, S, A, IR3, W2),
        (   W2 == ok
        ->  IR = IR3, From = rewrite, WI = [],
            assertz(reason_live_ir(L, S, IR3)), lv_count(typology_irs)
        ;   IR = none, From = none, WI = [W1, W2]
        )
    ),
    (   IR \== none, lv_ty_limit(typology_write(L, IR, T10)) -> T1 = T10 ; T1 = '' ),
    (   IR \== none, lv_ty_logic_any(IR, U0)
    ->  Code = logic, WC = [],
        ( lv_ty_limit(logic_write(L, U0, T20)) -> T2 = T20 ; T2 = '' )
    ;   %% NO TRANSLATION (since 1.183.0): the Cocolog is level 2's, from
        %% the IR, or none. The model's Cocolog, or level 2's of the
        %% rewrite's reading, where it checks, is kept as a REFERENCE --
        %% what level 2 should make of this sentence (reason_live_code/3,
        %% logic's logic_reference/3) -- and counts as no Cocolog.
        Code = none, T2 = '',
        (   lv_ty_model_code(L, S, A, C, _, W3), W3 == ok
        ->  WC = [], lv_ty_reference(L, S, C)
        ;   lv_ty_model_code(L, S, A, _, _, W3),
            lv_ty_rewrite_code(L, S, A, C4, _, W4),
            (   W4 == ok
            ->  WC = [], lv_ty_reference(L, S, C4)
            ;   WC = [W3, W4]
            )
        )
    ),
    append(WI, WC, Why0),
    exclude(==(ok), Why0, Why1),
    list_to_set(Why1, Why).

%% a reference kept once (a second round asks a sentence with no IR again)
lv_ty_reference(L, S, C) :-
    (   reason_live_code(L, S, C)
    ->  true
    ;   assertz(reason_live_code(L, S, C)), lv_count(typology_codes)
    ).

%% The model's IR: ok, or what was wrong with it.
lv_ty_model_ir(L, S, A, IR, Why) :-
    (   lv_get(A, ir, IRt0), atom(IRt0) -> IRt = IRt0 ; IRt = '' ),
    (   IRt == ''
    ->  Why = 'You gave no IR.'
    ;   \+ ( catch(term_to_atom(IR0, IRt), _, fail), nonvar(IR0) )
    ->  Why = 'Your IR is no Prolog term.'
    ;   term_to_atom(IR0, IRt),
        (   lv_ty_variant(IR0, IR), lv_ty_limit(typology_write(L, IR, TW))
        ->  lv_ty_lost(S, TW, Lost),
            (   Lost == [], lv_ty_logic_kept(S, TW, Why0), Why0 \== ok
            ->  Why = Why0
            ;   Lost == [], lv_ty_logic_added(S, TW, Why1), Why1 \== ok
            ->  Why = Why1
            ;   Lost == []
            ->  lv_ty_ir_kept(L, S, TW, IR, Why)
            ;   atomic_list_concat(Lost, ', ', LT),
                format(atom(Why), 'Your IR is written back as "~w", which leaves out: ~w.', [TW, LT])
            )
        ;   IR = IR0,
            lv_ty_write_why(L, IR, Why)
        )
    ).

%% AN IR'S OTHER FORM (since 1.181.0): a noun before a noun is n(M) where
%% M stands alone as no other word, and the bare M where it does (`a gold
%% necklace' np(necklace, sg, indef, [gold]), `rag ore' [n(rag)]); a model
%% cannot tell which. The IR as given, then each n(M) bare, then each
%% bare modifier of a noun phrase that is a noun's meaning n(M); the first
%% the writer writes is the IR kept.
lv_ty_variant(IR, IR).
lv_ty_variant(IR, IR2) :- lv_ty_map_mods(unn, IR, IR2), IR2 \== IR.
lv_ty_variant(IR, IR2) :- lv_ty_map_mods(ton, IR, IR2), IR2 \== IR.

lv_ty_map_mods(_, T, T) :- \+ compound(T), !.
lv_ty_map_mods(K, np(M, N, D, Ms), np(M, N, D, Ms2)) :- is_list(Ms), !,
    maplist(lv_ty_map_mod(K), Ms, Ms1),
    maplist(lv_ty_map_mods(K), Ms1, Ms2).
lv_ty_map_mods(K, T, T2) :-
    T =.. [F|As], maplist(lv_ty_map_mods(K), As, As2), T2 =.. [F|As2].

lv_ty_map_mod(unn, n(M), M) :- atom(M), !.
lv_ty_map_mod(ton, M, n(M)) :- atom(M), once(( ty_noun(english, M, _, _, _, _) ; ty_noun_in(english, M, _, _, _, _) )), !.
lv_ty_map_mod(_, X, X).

%% WHY AN IR DOES NOT WRITE (since 1.181.0): the part the writer stops at,
%% so the model knows what to change -- the first noun phrase that does not
%% write alone (its meaning no noun row has, or a modifier no rule writes),
%% else a clause's adjuncts (it writes without them), else its shape.
lv_ty_write_why(L, IR, Why) :-
    (   lv_ty_sub_np(IR, NP), \+ lv_ty_writes(L, phrase(NP))
    ->  NP = np(M, _, _, Ms),
        (   \+ ty_noun(L, M, _, _, _, _), \+ ty_noun_in(L, M, _, _, _, _)
        ->  format(atom(Why), 'The translator cannot write your IR: no noun row has the meaning ~q (in ~q). Give a noun row for its word, or a meaning a table has.', [M, NP])
        ;   Ms \== [], lv_ty_writes(L, phrase(np(M, sg, def, [])))
        ->  format(atom(Why), 'The translator cannot write your IR: no rule writes the modifiers ~q of ~q. Use only modifiers of the shapes the examples use.', [Ms, NP])
        ;   format(atom(Why), 'The translator cannot write your IR: no rule writes the noun phrase ~q.', [NP])
        )
    ;   IR = clause(V, T, P, Su, O, As), As \== [],
        lv_ty_writes(L, clause(V, T, P, Su, O, []))
    ->  format(atom(Why), 'The translator cannot write your IR: no rule writes its adjuncts ~q. Use only adjuncts of the shapes the examples use.', [As])
    ;   functor(IR, N, A),
        format(atom(Why), 'The translator cannot write your IR: no rule writes ~w/~w with these arguments. Use only the shapes the examples use, with their argument orders.', [N, A])
    ).

lv_ty_writes(L, IR) :- lv_ty_limit(typology_write(L, IR, _)).

lv_ty_sub_np(T, T) :- compound(T), T = np(_, _, _, _).
lv_ty_sub_np(T, X) :- compound(T), T =.. [_|As], member(A, As), lv_ty_sub_np(A, X).

%% NO NEGATION IS ADDED (since 1.181.0): a text said back that has a word
%% of negation (not, no, never, nobody, nothing, neither, nor, without)
%% where the sentence has none is refused -- a rewrite of `He had so
%% rapaciously desired and so obtusely expected to find her alone.' said
%% `He did not find her alone.'
lv_ty_logic_added(S, T, Why) :-
    lv_logic_words(S, Ws),
    lv_logic_words(T, Ts),
    Neg = [not, no, never, nobody, nothing, neither, nor, without],
    (   member(N, Ts), memberchk(N, Neg), \+ ( member(N2, Ws), memberchk(N2, Neg) )
    ->  format(atom(Why), '"~w" adds a word that turns the meaning: ~w.', [T, N])
    ;   Why = ok
    ).

%% THE NUMBERS AND THE NOUNS ARE THE SENTENCE'S (since 1.187.0): the
%% number words of the text written back (two to a billion and a dozen,
%% a run of digits; not `one', also a pronoun) are the sentence's, none
%% left out and none added, and each noun of the IR (a noun phrase's head,
%% a noun before its noun) is a word of the sentence -- its meaning or a
%% form its rows give, as lv_word_match/2 matches words -- or a general
%% noun (thing, something, someone, way, place, ...). Four in five of the
%% sentence's words kept (lv_ty_lost/3) let through `Four times three
%% equals twelve.' as equal(four times, twelve eggs) and `A Cadillac makes
%% a statement about who you are.' as a statement about identity: of the
%% 211 IRs 1.186.0's run kept, 4 left out a number and 78 added a word.
%% Why is ok, or what was wrong. AN IR A READER OF MEANING REFUSED FOR
%% THE SENTENCE (since 1.190.0: reason_live_refused/4, tools/logic/
%% meaning.pl's verdict) is refused again, with that reader's reason: the
%% model asked the line again gave the same IR back.
lv_ty_ir_kept(L, S, _, IR, Why) :-
    reason_live_refused(L, S, R, W), R =@= IR, !,
    format(atom(Why), 'A reader of meaning refused this IR: ~w', [W]).
lv_ty_ir_kept(L, S, T, IR, Why) :-
    lv_number_words(S, Ns),
    lv_number_words(T, Nt),
    subtract(Ns, Nt, Lost),
    subtract(Nt, Ns, Added),
    (   Lost \== []
    ->  atomic_list_concat(Lost, ', ', LT),
        format(atom(Why), '"~w" leaves out the numbers: ~w.', [T, LT])
    ;   Added \== []
    ->  atomic_list_concat(Added, ', ', AT),
        format(atom(Why), '"~w" adds numbers the sentence has not: ~w.', [T, AT])
    ;   lv_sentence_words(S, Ws),
        findall(M, ( lv_ir_noun(IR, M), \+ lv_noun_said(L, M, Ws) ), Ms0),
        sort(Ms0, Ms),
        Ms \== []
    ->  atomic_list_concat(Ms, ', ', MT),
        format(atom(Why), 'Your IR has nouns the sentence has not: ~w. Use the sentence\'s own nouns.', [MT])
    ;   Why = ok
    ).

lv_number_words(S, Ns) :-
    downcase_atom(S, D),
    atom_codes(D, Cs),
    maplist(lv_number_code, Cs, Cs1),
    atom_codes(A, Cs1),
    atomic_list_concat(Ws, ' ', A),
    findall(N, ( member(W, Ws), lv_number_word(W, N) ), Ns0),
    msort(Ns0, Ns).

lv_number_code(C, D) :- ( C >= 0'a, C =< 0'z -> D = C ; C >= 0'0, C =< 0'9 -> D = C ; D = 32 ).

lv_number_word(W, N) :-
    (   W == dozen -> N = twelve
    ;   W == dozens -> N = twelve
    ;   atom_concat(W0, s, W), lv_number(W0) -> N = W0
    ;   lv_number(W) -> N = W
    ;   W \== '', atom_codes(W, Cs), forall(member(C, Cs), ( C >= 0'0, C =< 0'9 )) -> N = W
    ).

lv_number(W) :-
    memberchk(W, [two, three, four, five, six, seven, eight, nine, ten, eleven, twelve,
                  thirteen, fourteen, fifteen, sixteen, seventeen, eighteen, nineteen,
                  twenty, thirty, forty, fifty, sixty, seventy, eighty, ninety,
                  hundred, thousand, million, billion, dozen]).

%% the words of a sentence, of any length, a hyphen's parts and the whole
lv_sentence_words(S, Ws) :-
    downcase_atom(S, D),
    atom_codes(D, Cs),
    maplist(lv_hyphen_code, Cs, Cs1),
    atom_codes(A, Cs1),
    atomic_list_concat(Ws0, ' ', A),
    findall(W, ( member(W0, Ws0), W0 \== '', ( W = W0 ; atomic_list_concat(Ps, '-', W0), Ps = [_, _|_], member(W, Ps), W \== '' ) ), Ws1),
    sort(Ws1, Ws).

lv_hyphen_code(C, D) :- ( C >= 0'a, C =< 0'z -> D = C ; C == 0'- -> D = C ; C > 127 -> D = C ; D = 32 ).

%% a noun of an IR: a noun phrase's head, a noun before its noun
lv_ir_noun(IR, M) :-
    lv_ty_sub_np(IR, np(M0, _, _, Ms)),
    (   atom(M0), M = M0
    ;   is_list(Ms), member(n(M1), Ms), atom(M1), M = M1
    ).

lv_noun_said(L, M, Ws) :-
    (   lv_general_noun(M)
    ->  true
    ;   ( F0 = M ; ty_noun(L, M, _, _, Sg, Pl), ( F0 = Sg ; F0 = Pl ) ),
        atom(F0),
        downcase_atom(F0, F1),
        ( F = F1 ; split_string(F1, " _-", " _-", Ps), Ps = [_, _|_], member(P, Ps), atom_string(F, P), F \== '' ),
        member(W, Ws),
        ( lv_word_match(F, W) -> true ; atom_concat(F, R, W), memberchk(R, [s, es, ses, zes]) )
    ->  true
    ).

lv_general_noun(M) :-
    memberchk(M, [thing, something, anything, nothing, everything, someone, somebody, anyone,
                  anybody, everyone, everybody, nobody, one, way, place, time, person, people, kind]).

%% The rewrite: every sentence of it read by the grammar, one IR, or
%% and([...]) of several where the writer writes it; ok, or what was wrong.
lv_ty_rewrite_ir(L, S, A, IR, Why) :-
    (   \+ ( lv_get(A, rewrite, RW0), atom(RW0), RW0 \== '' )
    ->  Why = 'You gave no rewrite.'
    ;   lv_get(A, rewrite, RW0),
        rv_split(RW0, Rs0),
        findall(R, ( member(R0, Rs0), lv_sentence(R0, R) ), Rs),
        Rs \== [],
        atomic_list_concat(Rs, ' ', RW),
        (   RW == S
        ->  Why = 'Your rewrite is the sentence itself, which the translator cannot read.'
        ;   member(R1, Rs), lv_ty_static(L, R1, none)
        ->  format(atom(Why), 'The translator cannot read "~w" of your rewrite: use shorter sentences in the forms of the examples.', [R1])
        ;   lv_ty_lost(S, RW, Lost), Lost \== []
        ->  atomic_list_concat(Lost, ', ', LT),
            format(atom(Why), 'Your rewrite "~w" leaves out: ~w.', [RW, LT])
        ;   lv_ty_logic_kept(S, RW, W0), W0 \== ok
        ->  Why = W0
        ;   lv_ty_logic_added(S, RW, W1), W1 \== ok
        ->  Why = W1
        ;   maplist(lv_ty_static(L), Rs, IRs),
            lv_ty_text_ir(L, IRs, IR)
        ->  lv_ty_ir_kept(L, S, RW, IR, Why)
        ;   format(atom(Why), 'The translator reads your rewrite "~w" but cannot write it back.', [RW])
        )
    ).

%% A rewrite's IR (since 1.181.0): its one sentence's; of several,
%% and([...]) where the writer writes them as one sentence, else
%% text([...]), each sentence written as it was read.
lv_ty_text_ir(L, [IR0], IR) :- !,
    IR = IR0,
    lv_ty_limit(typology_write(L, IR, _)).
lv_ty_text_ir(L, IRs, IR) :-
    (   lv_ty_limit(typology_write(L, and(IRs), _)) -> IR = and(IRs)
    ;   lv_ty_limit(typology_write(L, text(IRs), _)) -> IR = text(IRs)
    ).

%% The model's Cocolog: ok and its text said back, or what was wrong. A
%% Cocolog of a language other than English has the meanings, English
%% words, and not the sentence's: it is kept where it is said back as
%% sentences of the language that keep the sentence's words.
lv_ty_model_code(L, S, A, C, T, Why) :-
    L \== english,
    !,
    (   lv_get(A, cocolog, C0), atom(C0) -> C = C0 ; C = '' ),
    (   C == ''
    ->  Why = 'You gave no Cocolog.', T = ''
    ;   \+ lv_ty_limit(cocolog_read(C, _))
    ->  Why = 'Your Cocolog does not read as Cocolog.', T = ''
    ;   lv_ty_limit(cocolog_read(C, U)),
        \+ lv_ty_limit(lv_ty_code_back(L, U, _))
    ->  Why = 'Your Cocolog is not said back as sentences of the language: give a row for each word, and the shapes of the examples.', T = ''
    ;   lv_ty_limit(cocolog_read(C, U)),
        lv_ty_limit(lv_ty_code_back(L, U, T0)),
        lv_ty_lost(S, T0, Lost), Lost \== []
    ->  atomic_list_concat(Lost, ', ', LT),
        format(atom(Why), 'Your Cocolog is said back as "~w", which leaves out: ~w.', [T0, LT]), T = ''
    ;   lv_ty_limit(cocolog_read(C, U)),
        lv_ty_limit(lv_ty_code_back(L, U, T0)),
        lv_ty_logic_kept(S, T0, W0), W0 \== ok
    ->  Why = W0, T = ''
    ;   lv_ty_limit(cocolog_read(C, U)),
        lv_ty_limit(lv_ty_code_back(L, U, T)),
        Why = ok
    ).
lv_ty_model_code(L, S, A, C, T, Why) :-
    (   lv_get(A, cocolog, C0), atom(C0) -> C = C0 ; C = '' ),
    (   C == ''
    ->  Why = 'You gave no Cocolog.', T = ''
    ;   lv_ty_lost(S, C, Lost), Lost \== []
    ->  atomic_list_concat(Lost, ', ', LT),
        format(atom(Why), 'Your Cocolog leaves out: ~w.', [LT]), T = ''
    ;   \+ lv_ty_limit(cocolog_read(C, _))
    ->  Why = 'Your Cocolog does not read as Cocolog.', T = ''
    ;   lv_ty_limit(cocolog_read(C, U)),
        lv_ty_limit(lv_ty_code_back(L, U, T)),
        lv_ty_logic_kept(S, T, ok)
    ->  Why = ok
    ;   lv_ty_code_logic_kept(S, C),
        lv_ty_limit(cocolog_read(C, U)),
        lv_ty_limit(logic_write(L, U, T))
    ->  Why = ok
    ;   T = '',
        Why = 'Your Cocolog leaves out the words that turn the meaning (if as a rule, not as is_not).'
    ).

%% A Cocolog no group of which is said as a sentence of the language is
%% kept where its own text keeps the logic words: a condition (if, unless,
%% because, when) as a rule's `:-' or the word, a negation as not, is_not
%% or never, a choice as or. Its text said back is logic_write/3's, a
%% general sentence where no other is.
lv_ty_code_logic_kept(S, C) :-
    lv_logic_words(S, Ws),
    forall(member(W, Ws), lv_ty_code_has(W, C)).

lv_ty_code_has(W, C) :-
    (   memberchk(W, [if, unless, because]) -> sub_atom(C, _, _, _, ':-')
    ;   memberchk(W, [not, no, never, nor, neither, nobody, nothing, without])
    ->  once(( member(X, [not, is_not, never, no, nobody, nothing, without]), sub_atom(C, _, _, _, X) ))
    ;   sub_atom(C, _, _, _, W)
    ).

%% Level 2's Cocolog of the rewrite's reading, said back as sentences.
lv_ty_rewrite_code(L, S, A, C, T, Why) :-
    (   lv_ty_rewrite_ir(L, S, A, IR, ok),
        lv_ty_logic_any(IR, U),
        cocolog_write(U, C),
        lv_ty_limit(lv_ty_code_back(L, U, T)),
        lv_ty_logic_kept(S, T, ok)
    ->  Why = ok
    ;   Why = 'The rewrite has no Cocolog that says back as sentences.', C = '', T = ''
    ).

%% WHAT THE MODEL GIVES KEEPS THE SENTENCE'S WORDS: four in five of the
%% sentence's words (lv_words/2: three letters or more, the commonest
%% left out) are in the text it is checked against -- the model's IR
%% written back, its rewrite, its Cocolog -- a word matching one that
%% begins with the same four letters (`admitted', `admission'). An IR the
%% writer writes is not yet an IR of the sentence: the writer passes by a
%% shape it has no rule for (that(clause(...)) after `believe'), and the
%% first test of the model's IRs wrote `Sometimes she wished she were back
%% in England.' as `She sometimes wished in England.' Lost is the words
%% the text leaves out where it leaves out more than one in five, else [].
lv_ty_lost(S, T, Lost) :-
    lv_words(S, Ws),
    lv_words(T, Ts),
    findall(W, ( member(W, Ws), \+ ( member(X, Ts), lv_word_match(W, X) ) ), Lost0),
    length(Ws, N), length(Lost0, K),
    (   K * 5 =< N -> Lost = [] ; Lost = Lost0 ).

%% THE WORDS OF THE LOGIC ARE KEPT TOO: a word of the sentence that turns
%% its meaning (if, not, or, every, ...) is in the text said back, or the
%% answer is refused: the first test with a second round kept `If my
%% partner has a spade stopper I can bid no trump.' as two facts, its
%% Cocolog said back as `My partner has a spade stopper. I can bid no
%% trump.' Why is ok, or what was left out.
lv_ty_logic_kept(S, T, Why) :-
    lv_logic_words(S, Ws),
    lv_logic_words(T, Ts0),
    (   lv_has_whether(T) -> Ts = [if|Ts0] ; Ts = Ts0 ),
    subtract(Ws, Ts, Lost),
    (   Lost == [] -> Why = ok
    ;   atomic_list_concat(Lost, ', ', LT),
        format(atom(Why), '"~w" leaves out the words that turn the meaning: ~w.', [T, LT])
    ).

%% (since 1.206.0 a text that says `whether' keeps an `if' of the
%% sentence: the writer writes a yes or no question after a verb with
%% `whether', so `I decided to see if I could find him.' is said back as
%% `... to see whether I could find him.')
lv_has_whether(T) :-
    downcase_atom(T, D),
    atomic_list_concat(Ws, ' ', D),
    memberchk(whether, Ws).

lv_logic_words(S, Ws) :-
    downcase_atom(S, D),
    atom_codes(D, Cs),
    maplist(lv_logic_code, Cs, Cs1),
    atom_codes(A, Cs1),
    atomic_list_concat(Ws0, ' ', A),
    findall(W1, ( member(W, Ws0), lv_logic_word(W, W1) ), Ws1),
    sort(Ws1, Ws).

lv_logic_code(C, D) :- ( C >= 0'a, C =< 0'z -> D = C ; C == 0'' -> D = C ; D = 32 ).

lv_logic_word(W, W1) :-
    (   memberchk(W, [if, unless, not, no, never, nor, or, because, without, every, nobody, nothing, neither])
    ->  W1 = W
    ;   lv_logic_other(W, W0)
    ->  W1 = W0
    ;   atom_concat(_, 'n\'t', W)
    ->  W1 = not
    ;   W == cannot
    ->  W1 = not
    ).

%% The same words of the other templates (letters a to z alone: a word
%% with an accent is not one), and English's poetic `ne'er' (since 1.191.0:
%% `Faint heart ne'er won fair lady.' said back with `never' added one).
lv_logic_other(W, W1) :-
    memberchk(W-W1, [si-if, wenn-if, falls-if,
                     non-not, pas-not, nicht-not, kein-not, keine-not, keinen-not, keinem-not,
                     keiner-not, keines-not,
                     nunca-never, mai-never, jamais-never, nie-never, niemals-never,
                     'ne\'er'-never,
                     ni-nor, weder-nor, o-or, ou-or, oder-or,
                     porque-because, weil-because, parce-because,
                     sin-without, senza-without, sans-without, ohne-without,
                     nadie-nobody, nessuno-nobody, niemand-nobody,
                     nada-nothing, niente-nothing, nulla-nothing, rien-nothing, nichts-nothing,
                     cada-every, ogni-every, chaque-every, jeder-every, jede-every, jedes-every,
                     jeden-every, jedem-every]).

lv_word_match(W, X) :-
    (   W == X -> true
    ;   atom_length(W, LW), atom_length(X, LX),
        LW >= 4, LX >= 4,
        sub_atom(W, 0, 4, _, P), sub_atom(X, 0, 4, _, P)
    ).

%% A Cocolog said back: every group of its items a sentence of the
%% language that reads back to them (logic.pl's lg_say_all/3), none a
%% general sentence.
lv_ty_code_back(L, utterance(_, Items), T) :-
    lg_code_loaded(cocolog),
    lg_groups(Items, Gs),
    lg_say_all(L, Gs, Said),
    \+ memberchk(_-general, Said),
    findall(S, member(S-_, Said), Ss),
    atomic_list_concat(Ss, ' ', T).

%% A row holds where the read sentences with its word (ten at most) read
%% as lexicon/prose-read.tsv says they read. Those are English sentences:
%% a row of another language has no read sentences to hold to (the French
%% noun `bus' is no English sentence's word).
lv_ty_row_holds(L, _) :-
    L \== english,
    !.
lv_ty_row_holds(L, _-W) :-
    lv_ex_ready,
    findall(Id, '$lv_exw'(W, Id), Ids0),
    lv_take(10, Ids0, Ids),
    forall(( member(Id, Ids), '$lv_ex'(Id, S, IRt, _) ),
           (   catch(term_to_atom(IRf, IRt), _, fail),
               lv_ty_static(L, S, IR2),
               IR2 =@= IRf
           )).

%% A row from the reply: the word one of the sentence's words no table
%% has; its meaning the "meaning" given, else the word.
lv_ty_row(L, Us, J, Row, W) :-
    lv_get(J, kind, K),
    lv_ty_row_(K, L, Us, J, Row, W).

lv_ty_row_(noun, L, Us, J, Row, W) :-
    lv_ty_noun_word(L, J, word, W),
    ( lv_ty_noun_word(L, J, plural, P) -> true ; atom_concat(W, s, P) ),
    once(( memberchk(W, Us) ; memberchk(P, Us)
         ; atom_concat(W, '\'s', X1), memberchk(X1, Us)
         ; atom_concat(P, '\'', X2), memberchk(X2, Us)
         ; member(U, Us), lv_ty_elided(U, W) )),
    lv_ty_meaning(J, W, M),
    lv_ty_other(L, J, M),
    ( lv_get(J, animacy, A0), atom(A0), memberchk(A0, [person, animate, inanimate]) -> A = A0 ; A = unknown ),
    lv_ty_gender(J, G),
    ( lv_ty_genders(L) -> G \== none ; true ),
    (   ty_noun_class(L, C, Es), ty_class_form(Es, W, P1), P1 == P
    ->  Row = ty_noun_in(L, M, G, A, W, C)
    ;   Row = ty_noun(L, M, G, A, W, P)
    ).
lv_ty_row_(adjective, L, Us, J, ty_adjective(L, M, any, any, W), W) :-
    lv_ty_word(J, word, W), memberchk(W, Us),
    lv_ty_meaning(J, W, M),
    lv_ty_other(L, J, M).
lv_ty_row_(adverb, L, Us, J, ty_adverb(L, M, W), W) :-
    lv_ty_word(J, word, W), memberchk(W, Us),
    lv_ty_meaning(J, W, M),
    lv_ty_other(L, J, M).
%% A verb row with "forms" (the prompt asks them of every language but
%% English) gives its forms, whatever classes of conjugation the language
%% has; one with "base" its base, past and participle. Through 2.7.0 the
%% forms were read only for a language with no class, and German's and
%% French's verb rows, given as the prompt asks, were lost (test/live.pl's
%% German check, red since).
lv_ty_row_(verb, L, Us, J, Row, W) :-
    lv_get(J, forms, Fs), is_list(Fs),
    !,
    findall(T-P-F, ( member(Fj, Fs), lv_ty_form(L, Fj, T, P, F) ), TPFs),
    once(( member(_-_-F1, TPFs), memberchk(F1, Us) )),
    lv_ty_meaning_given(J, _),
    lv_ty_meaning(J, F1, M),
    lv_ty_meaning_open(M),
    (   member(T-P-W, TPFs), Row = ty_verb(L, M, T, P, pos, [W])
    ;   lv_ty_word(J, participle, W), \+ ty_participle(L, M, _), Row = ty_participle(L, M, W)
    ).
lv_ty_row_(verb, L, Us, J, Row, B) :-
    lv_ty_word(J, base, B),
    ( lv_ty_word(J, past, Pa) -> true ; atom_concat(B, ed, Pa) ),
    ( lv_ty_word(J, participle, Pp) -> true ; Pp = Pa ),
    once(( member(F, [B, Pa, Pp]), memberchk(F, Us)
         ; member(U, Us), atom_concat(B, _, U) )),
    lv_ty_meaning(J, B, M),
    (   ty_conjugation(L, C, Parts),
        ty_verb_part(past(sg), Parts, [], B, Pa1, 0), Pa1 == Pa,
        ty_verb_part(participle, Parts, [], B, Pp1, 0), Pp1 == Pp
    ->  Row = ty_verb_in(L, M, B, C)
    ;   once(ty_conjugation(L, C0, _)),
        Row = ty_irregular_verb(L, M, B, C0, [past(sg)-Pa, participle-Pp])
    ).
lv_ty_row_(adposition, L, Us, J, ty_adposition(L, M, [W]), W) :-
    L \== english,
    lv_ty_word(J, word, W), memberchk(W, Us),
    lv_ty_meaning_given(J, M),
    lv_ty_preposition(M),
    \+ ty_adposition(L, M, _).
lv_ty_row_(name, L, Us, J, ty_name(L, M, Wr, G, A), W) :-
    lv_get(J, written, Wr), atom(Wr), Wr \== '',
    downcase_atom(Wr, W0),
    atomic_list_concat(Parts, ' ', W0),
    once(( member(W, Parts), memberchk(W, Us) )),
    atomic_list_concat(Parts, '_', M),
    lv_ty_gender(J, G0), ( memberchk(G0, [m, f]) -> G = G0 ; G = none ),
    ( lv_get(J, animacy, A0), atom(A0), memberchk(A0, [person, animate, inanimate]) -> A = A0 ; A = inanimate ).

lv_ty_form(L, Fj, T, P, F) :-
    lv_get(Fj, tense, T), atom(T),
    memberchk(T, [present, past, imperfect, future, conditional, infinitive]),
    once(ty_verb(L, _, T, _, _, _)),
    lv_get(Fj, person, P0), atom(P0),
    catch(term_to_atom(P, P0), _, fail),
    memberchk(P, [sg, pl, sg(1), sg(2), pl(1), pl(2)]),
    ( T == infinitive -> P == sg ; true ),
    lv_ty_word(Fj, form, F).

%% A row's meaning is a word of an open class: a model that gives the
%% Spanish `sin' as an adverb meaning `without', or `nadie' as one meaning
%% `nobody', gives a word the grammar has rows of its own for.
lv_ty_meaning_open(M) :-
    \+ lv_ty_preposition(M),
    \+ memberchk(M, [nobody, nothing, someone, something, somebody, everyone, everything, everybody,
                     anyone, anything, none, no, not, never, nor, neither, either, and, or, but, if,
                     because, unless, although, though, while, the, a, an, this, that, these, those,
                     he, she, it, they, we, you, i, me, him, her, them, us, my, your, his, its, our,
                     their, who, whom, whose, which, what, where, when, why, how, all, every, each,
                     some, any, many, much, few, more, most, less, least, very, too, also, only]).

lv_ty_preposition(M) :-
    memberchk(M, [about, above, across, after, against, along, among, around, at, before, behind,
                  below, beneath, beside, between, beyond, by, despite, during, except, for, from,
                  in, inside, into, like, near, of, off, on, onto, outside, over, past, since,
                  through, throughout, to, toward, towards, under, until, upon, with, within,
                  without]).

%% A row's word: letters and hyphens, no possessive form (`nation's' is
%% the noun `nation'), and no word of a closed class the grammar has rows
%% of its own for (whether, whatever, than, ...).
lv_ty_word(J, K, W) :-
    lv_get(J, K, W0), atom(W0), W0 \== '',
    downcase_atom(W0, W),
    atom_codes(W, Cs),
    forall(member(C, Cs), ( C >= 0'a, C =< 0'z ; C == 0'- ; C > 127 )),
    \+ memberchk(W, [whether, whatever, whoever, whomever, whichever, wherever, whenever,
                     if, unless, than, that, which, who, whom, whose, what, where, when]).

%% A token of an elided article and a noun (French and Italian `l'orchestre').
lv_ty_elided(U, W) :-
    atom_concat(Pre, W, U),
    atom_length(Pre, N), N >= 2, N =< 3,
    sub_atom(Pre, _, 1, 0, '\'').

%% A noun's word, with its capital where the template's nouns keep theirs.
lv_ty_noun_word(L, J, K, W) :-
    lv_ty_word(J, K, W1),
    (   ty_capital_nouns(L)
    ->  sub_atom(W1, 0, 1, _, C), upcase_atom(C, U), sub_atom(W1, 1, _, 0, R), atom_concat(U, R, W)
    ;   W = W1
    ).

%% A row's meaning: the "meaning" given, its words joined by _ (`almond
%% tree' and `almond_tree' are almond_tree), else the word.
lv_ty_meaning(J, W, M) :-
    (   lv_ty_meaning_given(J, M0) -> M = M0 ; M = W ).

lv_ty_meaning_given(J, M) :-
    lv_get(J, meaning, M0), atom(M0), M0 \== '',
    downcase_atom(M0, M1),
    atomic_list_concat(Ps0, ' ', M1), exclude(==(''), Ps0, Ps),
    atomic_list_concat(Ps, '_', M),
    atom_codes(M, Cs),
    forall(member(C, Cs), ( C >= 0'a, C =< 0'z ; C == 0'_ ; C == 0'- )).

%% A row of a language other than English gives its meaning, a word of
%% an open class.
lv_ty_other(english, _, _) :- !.
lv_ty_other(_, J, M) :-
    lv_ty_meaning_given(J, _),
    lv_ty_meaning_open(M).

%% A template whose nouns have a gender: a noun row with none is refused.
lv_ty_genders(L) :-
    L \== english,
    once(( ty_noun(L, _, G, _, _, _), G \== none )).

lv_ty_gender(J, G) :-
    ( lv_get(J, gender, G0), atom(G0), memberchk(G0, [m, f, n]) -> G = G0 ; G = none ).


%% ---- the grammar as the model's tools (since 1.181.0) -----------------------------
%%
%% reason_live_typology_tools(+Lang, +Sentence, -Answer): ONE sentence the
%% grammar reads nothing of, asked of the model in a conversation where the
%% grammar is the model's tools -- `read' a sentence (its IR, or the words
%% no table has), `write' an IR (the text, the sentence's words it leaves
%% out, or the part no rule writes), `rows' for the words no table has
%% (kept as a batch keeps them), and `answer' (an IR, a rewrite, a
%% Cocolog: the batch's checks, lv_ty_one/6; refused, the reasons go back
%% as the tool's result). The conversation ends at the first answer with
%% an IR, at a turn with no content, or after REASON_LIVE_TURNS calls (8
%% unless set); Answer is
%% live(IRFrom, CodeFrom, IRText, CodeText), the best answer given, and
%% what it kept is saved as a batch saves it. The batch (reason_live_
%% typology/2) asks each sentence once with twelve examples; here the
%% model tries a shape and is told at once whether the grammar takes it.
%% A stub, reason_live_tools_stub(Key, Turn, Content) -- Key a part of the
%% sentence, Turn the call's number, Content the reply's content blocks
%% as JSON text -- answers where there is one.

:- dynamic(reason_live_tools_stub/3).

reason_live_typology_tools(L, S0, Out) :-
    lv_busy(lv_tools(L, S0, Out0)),
    ( nonvar(Out0) -> Out = Out0 ; Out = live(none, none, '', '') ).

lv_tools(L, S0, Out) :-
    ty_live_key(S0, S),
    lv_ty_items(L, [S], 1, [Item]),
    Item = item(_, _, IR0, From0, Us, _),
    lv_ty_system_tools(Sys),
    lv_tools_defs(Tools),
    lv_tools_first(Item, U0),
    lv_int('REASON_LIVE_TURNS', 8, Max),
    findall(X, reason_live_ir(L, S, X), Irs0),
    findall(X, reason_live_code(L, S, X), Cs0),
    nb_setval('$lv_tools_kept', no),
    lv_count(agent_sentences),
    ( IR0 == none -> F0 = none ; F0 = From0 ),
    lv_tools_loop(t(L, S, Item, Us, Sys, Tools, Max, Irs0-Cs0), [json([role-user, content-U0])], 1,
                  best(live(F0, none, '', ''), Irs0, Cs0), Out).

lv_tools_loop(Ctx, Msgs, T, Best, Out) :-
    Ctx = t(L, S, _, _, Sys, Tools, Max, _),
    (   T > Max
    ->  lv_tools_end(L, S, Best, Out)
    ;   lv_tools_call(S, T, Sys, Tools, Msgs, J),
        lv_count(agent_turns),
        lv_get(J, content, Blocks), Blocks = [_|_]      % no turn can follow one with no content
    ->  findall(B, ( member(B, Blocks), lv_get(B, type, tool_use) ), Uses),
        (   Uses == []
        ->  Res = [json([type-text, text-'Call a tool: answer with your IR, or read, write or rows first.'])],
            Best1 = Best, Done = no
        ;   lv_tools_run(Ctx, Uses, Res, Best, Best1, Done)
        ),
        (   Done = yes(Out0)
        ->  Out = Out0
        ;   append(Msgs, [json([role-assistant, content-Blocks]), json([role-user, content-Res])], Msgs1),
            T1 is T + 1,
            lv_tools_loop(Ctx, Msgs1, T1, Best1, Out)
        )
    ;   lv_tools_end(L, S, Best, Out)
    ).

%% no answer took: the best given stands, with what it saved
lv_tools_end(L, S, best(Out, Irs, Cs), Out) :-
    retractall(reason_live_ir(L, S, _)), retractall(reason_live_code(L, S, _)),
    forall(member(X, Irs), assertz(reason_live_ir(L, S, X))),
    forall(member(X, Cs), assertz(reason_live_code(L, S, X))).

lv_tools_run(_, [], [], Best, Best, no).
lv_tools_run(Ctx, [U|Us], [R|Rs], Best0, Best, Done) :-
    lv_get(U, id, Id),
    ( lv_get(U, name, Name) -> true ; Name = '' ),
    ( lv_get(U, input, In) -> true ; In = json([]) ),
    (   catch(lv_tools_one(Name, Ctx, In, Text, Best0, Best1, D1), E, ( format(atom(Text), 'The tool failed: ~q', [E]), Best1 = Best0, D1 = no ))
    ->  true
    ;   Text = 'The tool failed.', Best1 = Best0, D1 = no
    ),
    R = json([type-tool_result, tool_use_id-Id, content-Text]),
    (   D1 = yes(_)
    ->  Done = D1, Best = Best1, Rs = []
    ;   lv_tools_run(Ctx, Us, Rs, Best1, Best, Done)
    ).

lv_tools_one(read, t(L, S, _, _, _, _, _, _), In, Text, B, B, no) :- !,
    ( lv_get(In, sentence, S1), atom(S1) -> true ; S1 = '' ),
    (   lv_sentence(S1, S2), lv_ty_static(L, S2, IR), IR \== none
    ->  ( lv_ty_limit(typology_write(L, IR, TW)) -> true ; TW = '' ),
        ( lv_ty_logic_any(IR, _) -> CT = 'level 2 has a Cocolog for it' ; CT = 'level 2 has no Cocolog for it' ),
        ( lv_ty_lost(S, S2, Lost), Lost \== [] -> atomic_list_concat(Lost, ', ', LT), format(atom(LW), ' It leaves out of the sentence: ~w.', [LT]) ; LW = '' ),
        format(atom(Text), 'It reads: ~q. Written back: "~w"; ~w.~w', [IR, TW, CT, LW])
    ;   lv_sentence(S1, S2)
    ->  lv_ty_unknown(L, S2, Us), ( Us == [] -> UT = none ; atomic_list_concat(Us, ', ', UT) ),
        format(atom(Text), 'It does not read. Words no table has: ~w.', [UT])
    ;   Text = 'Give one sentence, with its full stop.'
    ).
lv_tools_one(write, t(L, S, _, _, _, _, _, _), In, Text, B, B, no) :- !,
    ( lv_get(In, ir, IRt), atom(IRt) -> true ; IRt = '' ),
    (   \+ ( catch(term_to_atom(IR, IRt), _, fail), nonvar(IR) )
    ->  Text = 'It is no Prolog term.'
    ;   term_to_atom(IR0, IRt),
        (   lv_ty_variant(IR0, IR), lv_ty_limit(typology_write(L, IR, TW))
        ->  lv_ty_lost(S, TW, Lost),
            ( Lost == [] -> LT = 'it keeps the sentence\'s words' ; atomic_list_concat(Lost, ', ', L0), format(atom(LT), 'it leaves out: ~w', [L0]) ),
            lv_ty_logic_kept(S, TW, K), lv_ty_logic_added(S, TW, A), lv_ty_ir_kept(L, S, TW, IR, NN),
            ( IR == IR0 -> VT = '' ; format(atom(VT), ' (written as ~q)', [IR]) ),
            format(atom(Text), 'It writes: "~w"~w; ~w; logic words: ~w ~w; numbers and nouns: ~w', [TW, VT, LT, K, A, NN])
        ;   lv_ty_write_why(L, IR0, Text)
        )
    ).
lv_tools_one(rows, t(L, _, _, Us, _, _, _, _), In, Text, B, B, no) :- !,
    ( lv_get(In, rows, Rs), is_list(Rs) -> true ; Rs = [] ),
    findall(R-W, ( member(Rj, Rs), lv_ty_row(L, Us, Rj, R, W) ), RWs0),
    list_to_set(RWs0, RWs1),
    include(lv_ty_row_new, RWs1, RWs),
    length(Rs, NG), length(RWs, NN),
    (   RWs == []
    ->  Kept = []
    ;   with_local_clauses(forall(member(R-_, RWs), assertz(R))),
        lv_ty_remake(L),
        partition(lv_ty_row_holds(L), RWs, Kept, Dropped),
        (   Dropped == [] -> true
        ;   lv_ty_rows_drop(L, Dropped)
        ),
        forall(( member(R-_, Kept), \+ reason_live_row(L, R) ), ( assertz(reason_live_row(L, R)), lv_count(typology_rows) )),
        ( Kept == [] -> true ; nb_setval('$lv_tools_kept', yes) )
    ),
    findall(R, member(R-_, Kept), KRs),
    ( Us == [] -> UT = none ; atomic_list_concat(Us, ', ', UT) ),
    format(atom(Text), 'Of ~d rows, ~d are new rows of the words no table has (~w), and kept: ~q. A row of another word, of a word a table has, or that makes a read sentence read otherwise, is not kept.', [NG, NN, UT, KRs]).
lv_tools_one(answer, t(L, S, Item, _, _, _, _, _), In, Text, best(B0, Bi, Bc), Best, Done) :- !,
    ( lv_get(In, ir, IRt), atom(IRt) -> true ; IRt = '' ),
    ( lv_get(In, rewrite, RW), atom(RW) -> true ; RW = '' ),
    ( lv_get(In, cocolog, C), atom(C) -> true ; C = '' ),
    A = json([n-1, rows-[], ir-IRt, cocolog-C, rewrite-RW]),
    ( nb_getval('$lv_tools_kept', yes) -> Kept = [x] ; Kept = [] ),
    lv_ty_one(L, Item, [A], Kept, Out, Why),
    Out = live(F, Code, _, _),
    findall(X, reason_live_ir(L, S, X), Irs),
    findall(X, reason_live_code(L, S, X), Cs),
    (   F \== none
    ->  Done = yes(Out), Best = best(Out, Irs, Cs),
        format(atom(Text), 'Taken: the IR from ~w, the Cocolog from ~w.', [F, Code])
    ;   Done = no,
        ( lv_tools_better(Out, B0) -> Best = best(Out, Irs, Cs) ; Best = best(B0, Bi, Bc) ),
        atomic_list_concat(Why, '\n', WT),
        format(atom(Text), 'Not taken: no IR passed.~n~w', [WT])
    ).
lv_tools_one(Name, _, _, Text, B, B, no) :-
    format(atom(Text), 'There is no tool ~w.', [Name]).

lv_tools_better(New, Old) :- lv_tools_score(New, N), lv_tools_score(Old, O), N > O.
lv_tools_score(live(F, C, _, _), N) :- ( F == none -> A = 0 ; A = 2 ), ( C == none -> B0 = 0 ; B0 = 1 ), N is A + B0.

%% the first message: the sentence, the words no table has, what the
%% grammar has of it
lv_tools_first(item(_, S, IR, _, Us, _), Text) :-
    ( Us == [] -> UT = none ; atomic_list_concat(Us, ', ', UT) ),
    (   IR == none -> Note = 'The grammar reads nothing of it.'
    ;   format(atom(Note), 'The grammar reads its IR as ~q, but level 2 has no Cocolog for it.', [IR])
    ),
    lv_ty_refused_note(S, RN),
    format(atom(Text), 'The sentence: ~w~nWords no table has: ~w~n~w~n~wFind an IR of the whole sentence that the translator writes back with its words, or a rewrite whose every sentence reads; then call answer.', [S, UT, Note, RN]).

lv_ty_system_tools(System) :-
    lv_ty_shapes(Shapes),
    atomic_list_concat(['You help a rule-based translator read ONE English sentence into its IR (level 1: one Prolog term), the IR into Cocolog (level 2). The grammar cannot read the sentence. Use the tools: `read\' tries a sentence on the grammar (its IR, or the words no table has); `write\' tries an IR on the writer (the text it writes, or the part no rule writes); `rows\' adds template rows for the words no table has; `answer\' gives your final IR, rewrite and Cocolog, which the translator checks.

The goal is an IR of the WHOLE sentence: the translator writes the IR back into English and keeps it only where that text keeps four in five of the sentence\'s words (nouns, verbs, adjectives, adverbs) and its logic words (if, unless, not, no, never, or, because, without, every, nobody, nothing, neither, nor), and adds no negation. Two ways:
1. An IR in the shapes below. A meaning is the English base word in lower case (a noun singular, a verb\'s base form); a meaning of several words is joined by _. Try it with write until it writes and keeps the words.
2. A rewrite: the same meaning in plain sentences, each of which read accepts; together they keep the sentence\'s words. Try each sentence with read first. Then answer with "rewrite" (and "ir" empty).
Rows: a noun {"kind": "noun", "word": "tiger", "plural": "tigers", "animacy": "animate"}, {"kind": "adjective", "word": "devilled"}, {"kind": "adverb", "word": "straightaway"}, {"kind": "verb", "base": "dynamize", "past": "dynamized", "participle": "dynamized"}, {"kind": "name", "written": "Hollywood", "gender": "none", "animacy": "inanimate"}; only for a word the sentence has and no table has.
Answer as soon as write shows an IR that keeps the words, or every sentence of a rewrite reads. Keep each tool call short.

', Shapes], System).

lv_tools_defs([
    json([name-read, description-'Try a sentence on the grammar: its IR, written back, whether level 2 has a Cocolog for it; or the words no table has.',
          input_schema-json([type-object, properties-json([sentence-json([type-string])]), required-[sentence]])]),
    json([name-write, description-'Try an IR on the writer: the text it writes and the sentence\'s words it leaves out; or the part of the IR no rule writes.',
          input_schema-json([type-object, properties-json([ir-json([type-string])]), required-[ir]])]),
    json([name-rows, description-'Add template rows for words of the sentence no table has; says which are kept.',
          input_schema-json([type-object, properties-json([rows-json([type-array, items-json([type-object])])]), required-[rows]])]),
    json([name-answer, description-'Give the final answer: an IR (or empty), a rewrite in plain sentences (or empty), a Cocolog (or empty). Says whether it is taken, and why not.',
          input_schema-json([type-object, properties-json([ir-json([type-string]), rewrite-json([type-string]), cocolog-json([type-string])])]),
          cache_control-json([type-ephemeral])])
]).

%% A turn's request body: ONE place builds it, so tools/logic/live.pl's
%% cache= files a logged turn under the very request this code sends.
lv_tools_body(Url, Model, Max, Sys, Tools, Msgs, json(Pairs)) :-
    lv_effort(Url, Effort),
    Pairs0 = [model-Model, max_tokens-Max,
              system-[json([type-text, text-Sys, cache_control-json([type-ephemeral])])],
              tools-Tools, messages-Msgs],
    ( Effort == none -> Pairs = Pairs0 ; append(Pairs0, [output_config-json([effort-Effort])], Pairs) ).

%% one call of the conversation: the stub's reply for this turn, or the API's
lv_tools_call(S, T, Sys, Tools, Msgs, J) :-
    (   reason_live_tools_stub(_, _, _)
    ->  reason_live_tools_stub(Key, T, Content),
        sub_atom(S, _, _, _, Key),
        !,
        atom_codes(Content, CCs),
        json_parse(CCs, Blocks),
        J = json([content-Blocks, stop_reason-tool_use])
    ;   lv_api(anthropic),
        lv_key(anthropic, Key),
        lv_model(Model),
        lv_url(anthropic, Url),
        lv_int('REASON_LIVE_MAX_TOKENS', 8000, Max0),
        json_codes([Tools, Msgs], SCs), atom_codes(Said, SCs),
        lv_budget_cap(Sys, Said, Max0, Max),
        lv_tools_body(Url, Model, Max, Sys, Tools, Msgs, Body),
        lv_post(anthropic, Url, Key, Body, J)
    ),
    lv_count(calls),
    last(Msgs, json([role-user, content-Last])),
    ( atom(Last) -> LT = Last ; json_codes(Last, LC), atom_codes(LT, LC) ),
    ( lv_get(J, content, Bl) -> json_codes(Bl, RC), atom_codes(RT, RC) ; RT = '' ),
    format(atom(Head), 'tools ~w turn ~d', [S, T]),
    lv_log(Head, LT, RT).

%% ---- the model ---------------------------------------------------------------------

reason_live_ready :-
    (   reason_live_stub(_, _, _)
    ->  true
    ;   lv_configured,
        \+ lv_resting
    ).

%% a key, a model and a URL for the API that is set
lv_configured :-
    (   lv_api(Api) -> true
    ;   lv_env('REASON_LIVE_API', anthropic, A),
        catch(format(user_error, "reason live: REASON_LIVE_API=~w is none of anthropic, openai and local; no model is asked~n", [A]), _, true),
        fail
    ),
    lv_key(Api, _),
    lv_model(_),
    lv_url(Api, _).

lv_ask(Round, System, User, Reply) :-
    get_time(T0),
    (   lv_asked(Round, System, User, Reply) -> Got = yes ; Got = no ),
    get_time(T1),
    Ms is round((T1 - T0) * 1000),
    lv_count(model_ms, Ms),
    (   Got == yes
    ->  lv_count(calls),
        lv_log(Round, User, Reply)
    ;   (   reason_live_failure(200, At), At >= T0,
            \+ ( nb_current('$reason_live_rest', R), number(R), R >= T0 )
        ->  true                            % a reply, with no text: no rest began
        ;   lv_count(unanswered)
        ),
        fail
    ).

lv_asked(Round, System, User, Reply) :-
    (   reason_live_stub(_, _, _)
    ->  reason_live_stub(Key, Round, Reply),
        sub_atom(User, _, _, _, Key),
        !
    ;   lv_backend(System, User, Reply)
    ).

lv_log(Round, User, Reply) :-
    lv_env('REASON_LIVE_LOG', '', File),
    (   File == ''
    ->  true
    ;   format(codes(Cs), '== round ~w~n-- prompt~n~w~n-- reply~n~w~n~n', [Round, User, Reply]),
        % it fails where the log cannot be written: the answer is there, and paid for
        ( catch(append_file_from_codes(File, Cs), _, fail) -> true ; true )
    ).

lv_backend(System, User, Reply) :-
    lv_api(Api),
    lv_key(Api, Key),
    lv_model(Model),
    lv_url(Api, Url),
    lv_int('REASON_LIVE_MAX_TOKENS', 8000, Max0),
    lv_budget_cap(System, User, Max0, Max),
    lv_body(Api, Url, Model, Max, System, User, Body),
    lv_backend_text(Api, Url, Key, Body, 2, Reply).

%% A REPLY WITH NO TEXT IS ASKED ONCE MORE (since 2.4.0): a model can end
%% its turn after a thinking block alone (twice in coding/plan/'s first
%% runs), and such a reply is not kept (lv_reply_cut/2) where the second
%% try is the same request, so that try is a call of its own. A second reply with no text fails the call,
%% and since 2.7.1 it does NOT rest the model: the host answered (200),
%% and the fault is this request's -- a model whose thinking took the whole
%% REASON_LIVE_MAX_TOKENS -- so the next request is asked. Rested, the
%% 2.7.0 run of the 28 tasks of 2.6.0 lost the 25 after the one that was
%% cut.
%%
%% THE SECOND TRY OF A REPLY THE LIMIT CUT ASKS TWICE THE LIMIT (since
%% 2.20.1; lv_body_again/4): where the reply stopped at its limit
%% (max_tokens, length), the request is sent again with max_tokens twice
%% what it was, REASON_LIVE_RETRY_MAX_TOKENS (32000) at most; any other
%% reply with no text is asked again as it was. Through 2.20.0 the second
%% try was the same request, and a thinking model that had used the whole
%% limit used it again: count_primes's edge repair in the auto model's live
%% run (coding/endpoint/README.md) stopped so twice. The bench's generator
%% has done the same since 1.15.1 (coding/bench/v2/lang_gen.pl).
%%
%% A REPLY THE LIMIT CUT IS KEPT WHERE THE SECOND TRY IS ANOTHER REQUEST
%% (since 2.24.1): the cache keeps it under its own request, so a replay
%% from the cache reads it, sends the second request and finds that one
%% kept too -- the run's own path, with no call. Through 2.24.0 no reply
%% with no text was kept, and a replay of a run whose reply was asked again
%% sent the first request to the host (with no key, a 401) and went
%% another way from there. A reply with no text whose second try is the
%% same request is not kept: the second try would read it again.
%%
%% A REPLY THE LIMIT CUT PART WAY IS ASKED AGAIN TOO (since 2.24.15): a
%% reply that stopped at its limit (max_tokens, length) WITH some text is
%% asked again at twice the limit, as one with no text is; where the
%% second try has no text, or its call fails, the first try's text is the
%% reply. Through 2.24.14 such a text was the reply as it stood: in the
%% auto model's seventh live run (coding/endpoint/README.md) a repair
%% question of nine concepts was answered for one, and another stopped in
%% the middle of a fact, which cost a repair. A reply the limit cut with
%% text is kept by lv_post/6 as any reply with text is.
%%
%% THE LAST TRY'S REPLY WITH NO TEXT IS KEPT (since 2.24.15): where no
%% try is left, the reply is kept under its request, so a replay of the
%% run fails the call there with no request to the host, as the run did
%% (through 2.24.14 the replay sent it, and with no key the call failed
%% with a 401 and rested the model). A later run that shares the cache
%% reads that reply too: a new cache, or the file taken out, asks the
%% model again.
lv_backend_text(Api, Url, Key, Body, Tries, Reply) :-
    lv_backend_text(Api, Url, Key, Body, Tries, '', Reply).

%% Prev: the text of an earlier try that the limit cut ('' for none).
lv_backend_text(Api, Url, Key, Body, Tries, Prev, Reply) :-
    (   lv_post(Api, Url, Key, Body, J, Cut)
    ->  true
    ;   Prev \== '', J = none, Cut = none
    ),
    ( lv_reply_text(Api, J, Text) -> true ; Text = '' ),
    lv_stop_reason(J, Stop),
    (   Text \== '',
        Tries > 1,
        lv_body_again(Stop, Body, Body1a, Note),
        Note \== '',
        lv_budget_retry(Body1a, Body1)
    ->  catch(format(user_error, "reason live: a reply the limit cut part way (it stopped: ~w); asking once more~w~n", [Stop, Note]), _, true),
        T1 is Tries - 1,
        lv_backend_text(Api, Url, Key, Body1, T1, Text, Reply)
    ;   Text \== ''
    ->  Reply = Text
    ;   Tries > 1, lv_body_again(Stop, Body, Body1a, Note), lv_budget_retry(Body1a, Body1)
    ->  (   Note \== '', Cut = cut(File, Kept)
        ->  reason_api_cache_put(File, Kept)
        ;   true
        ),
        catch(format(user_error, "reason live: a reply with no text (it stopped: ~w); asking once more~w~n", [Stop, Note]), _, true),
        T1 is Tries - 1,
        lv_backend_text(Api, Url, Key, Body1, T1, Prev, Reply)
    ;   (   Cut = cut(File, Kept)
        ->  reason_api_cache_put(File, Kept)
        ;   true
        ),
        (   Prev \== ''
        ->  catch(format(user_error, "reason live: the second try had no text (it stopped: ~w); the text the limit cut is the reply~n", [Stop]), _, true),
            Reply = Prev
        ;   format(atom(Why), 'a reply with no text (it stopped: ~w)', [Stop]),
            lv_failed(_, 200, Why, no_rest),
            fail
        )
    ).

%% (2.66.0) A TOKEN BUDGET HELD EXACTLY. reason_live_budget(B): B the count
%% of prompt, completion and lost tokens (reason_live_stats/1's) this process may
%% reach, or none. Where one is set, a request's max_tokens is what the
%% budget leaves less its prompt's estimate (the prompt's characters over
%% two: more than its tokens), and a request it leaves under 1000 tokens is
%% not sent; a second try is held the same way. Run K: the coding loop's
%% limit was held by the mean of its calls, and one call that thought four
%% times as long as the mean ended the run 2 594 tokens past it.
reason_live_budget(B) :- nb_setval('$reason_live_budget', B).

lv_budget_cap(System, User, Max0, Max) :-
    (   nb_current('$reason_live_budget', B), integer(B)
    ->  atom_length(System, LS), atom_length(User, LU),
        In is (LS + LU) // 2,
        nb_setval('$reason_live_inest', In),
        lv_live_used(Used),
        Left is B - Used - In,
        (   Left >= 1000
        ->  Max is min(Max0, Left), ( Max < Max0 -> lv_count(capped) ; true )
        ;   catch(format(user_error, "reason live: the token budget leaves ~d; no request~n", [Left]), _, true),
            fail
        )
    ;   Max = Max0
    ).

lv_budget_retry(Body0, Body) :-
    (   nb_current('$reason_live_budget', B), integer(B)
    ->  ( nb_current('$reason_live_inest', In), integer(In) -> true ; In = 0 ),
        lv_live_used(Used),
        Left is B - Used - In,
        Left >= 1000,
        (   Body0 = json(Ps0), memberchk(max_tokens-N0, Ps0), integer(N0), N0 > Left
        ->  lv_pair_set(Ps0, max_tokens, Left, Ps), Body = json(Ps)
        ;   Body = Body0
        )
    ;   Body = Body0
    ).

lv_live_used(U) :-
    reason_live_stats(S),
    ( memberchk(prompt_tokens-P, S) -> true ; P = 0 ),
    ( memberchk(completion_tokens-C, S) -> true ; C = 0 ),
    ( memberchk(lost_tokens-L, S) -> true ; L = 0 ),
    ( memberchk(lost_prompt_tokens-LP, S) -> true ; LP = 0 ),
    U is P + C + L + LP.

%% lv_body_again(+Stop, +Body, -Body1, -Note): the request a second try
%% sends, and the words that say how it differs ('' where it does not).
lv_body_again(Stop, json(Pairs0), json(Pairs), Note) :-
    memberchk(Stop, [max_tokens, length]),
    memberchk(max_tokens-N0, Pairs0),
    integer(N0),
    lv_int('REASON_LIVE_RETRY_MAX_TOKENS', 32000, Cap),
    N is min(Cap, 2 * N0),
    N > N0,
    !,
    lv_pair_set(Pairs0, max_tokens, N, Pairs),
    format(atom(Note), ' with max_tokens ~d', [N]).
lv_body_again(_, Body, Body, '').

lv_pair_set([], _, _, []).
lv_pair_set([K-_|Ps], K, V, [K-V|Qs]) :-
    !,
    lv_pair_set(Ps, K, V, Qs).
lv_pair_set([P|Ps], K, V, [P|Qs]) :-
    lv_pair_set(Ps, K, V, Qs).

%% Why a reply stopped: Anthropic's stop_reason, OpenAI's finish_reason
%% (max_tokens and length are the limit: REASON_LIVE_MAX_TOKENS).
lv_stop_reason(J, Stop) :-
    (   lv_get(J, stop_reason, S), atom(S) -> Stop = S
    ;   lv_get(J, choices, [C|_]), lv_get(C, finish_reason, S), atom(S) -> Stop = S
    ;   Stop = unknown
    ).

%% one request: the reply parsed, its tokens counted; a failure said once.
%% A request asked before is answered from the cache with no call. A REST
%% STOPS CALLS, NOT THE CACHE (since 2.5.0): while the model rests after a
%% failed call, a request asked before is answered as ever, and any other
%% is refused here, with no call -- through 2.4.0 only reason_live_ready
%% kept the rest, and coding/plan/'s run, whose last 19 tasks were in the
%% cache, made none of them after one task's call failed.
lv_post(Api, Url, Key, Body, J) :-
    lv_post(Api, Url, Key, Body, J, _).

%% lv_post(+Api, +Url, +Key, +Body, -J, -Cut): Cut is cut(File, Kept)
%% where the host's reply had no text and so was not kept (File the
%% request's cache file, Kept the reply), else none.
lv_post(Api, Url, Key, Body, J, Cut) :-
    lv_body_codes(Body, Codes),
    (   reason_api_cache_file(Url, Codes, File)
    ->  true
    ;   File = none
    ),
    (   File \== none,
        reason_api_cache_get(File, Kept),
        catch(json_parse(Kept, J), _, fail),
        lv_is_reply(Api, J)
    ->  lv_count(cache_hits),
        Cut = none
    ;   lv_effort_known(Url, Body, Body1)
    ->  lv_post(Api, Url, Key, Body1, J, Cut1),
        lv_keep_refused(Cut1, File, Url, Body1, Cut)
    ;   lv_resting
    ->  catch(format(user_error, "reason live: the model rests after a failed call; a request not in the cache is not asked~n", []), _, true),
        fail
    ;   lv_int('REASON_LIVE_TIMEOUT', 120, Timeout),
        lv_headers(Api, Key, Headers),
        append(Headers, [timeout(Timeout), max_size(16777216)], Opts),
        lv_int('REASON_LIVE_RETRIES', 4, Tries),
        ( lv_stream -> Stream = yes ; Stream = no ),
        ( lv_get(Body, max_tokens, Asked), integer(Asked) -> true ; Asked = 0 ), nb_setval('$reason_live_asked_max', Asked),
        lv_post_try(Url, Codes, Opts, Stream, Tries, 1, E, Status, Resp),
        (   var(E),
            integer(Status), Status >= 200, Status < 300,
            lv_reply_json(Stream, Resp, J, Kept),
            lv_is_reply(Api, J)
        ->  lv_usage(Api, J),
            (   File == none
            ->  Cut = none
            ;   lv_reply_cut(Api, J)
            ->  Cut = cut(File, Kept)
            ;   reason_api_cache_put(File, Kept),
                Cut = none
            )
        ;   integer(Status), memberchk(Status, [400, 422]),
            lv_refused_off(Url, Resp, Body, Body1)
        ->  lv_post(Api, Url, Key, Body1, J, Cut1),
            lv_keep_refused(Cut1, File, Url, Body1, Cut)
        ;   lv_failed(E, Status, Resp),
            fail
        )
    ).

%% the reply kept for the request without the refused field is kept under
%% the refused request's file too, so a run asked again replays from the
%% files, in a later process too, which does not know of the refusal; one
%% with no text, which lv_post/6 does not keep, is handed on as the refused
%% request's, and is kept where that request's would be
lv_keep_refused(cut(_, Kept), File, _, _, cut(File, Kept)) :- !.
lv_keep_refused(none, File, Url, Body1, none) :-
    (   File \== none,
        lv_body_codes(Body1, Codes1),
        reason_api_cache_file(Url, Codes1, File1),
        reason_api_cache_get(File1, Kept)
    ->  reason_api_cache_put(File, Kept)
    ;   true
    ).

%% The request's text. A byte of a file that is no UTF-8 is a code of its own
%% in Cocolog (U+DC80 to U+DCFF), which no JSON text can hold: it is sent as
%% U+FFFD, and not as the byte, for which the host refused the whole request.
lv_body_codes(Body, Codes) :-
    json_codes(Body, Codes0),
    maplist(lv_body_code, Codes0, Codes).

lv_body_code(C, D) :- ( C >= 0xD800, C =< 0xDFFF -> D = 0xFFFD ; D = C ).

%% A REPLY HAS THE API'S FORM. A host can answer 200 with an error in the body
%% (a gateway does, whose own host failed on the way) or with JSON of another
%% form. That is a failed call: it is said in the body's own words and never
%% kept (3.1.0: it was a reply with no text, and the cache gave it to each
%% later run).
lv_is_reply(Api, J) :-
    \+ lv_error_in(J, _),
    (   Api == anthropic
    ->  lv_get(J, content, Blocks), is_list(Blocks)
    ;   lv_get(J, choices, [_|_])
    ).

%% the error that a body, or its first choice, holds
lv_error_in(J, E) :-
    (   lv_get(J, error, E) ; lv_get(J, choices, [C|_]), lv_get(C, error, E) ),
    \+ memberchk(E, [@(null), @(false), '', json([])]), !.

%% What a refused request is asked again without: the effort that nobody
%% named, where the refusal names that field, else the json_schema.
lv_refused_off(Url, Resp, Body, Body1) :-
    lv_effort_refused(Resp),
    lv_effort_off(Body, Body1), !,
    lv_effort_note(Url, Body).
lv_refused_off(_, _, Body, Body1) :-
    lv_schema_off(Body, Body1).

%% the request with its json_schema taken out; fails where it has none
lv_schema_off(json(Pairs0), json(Pairs)) :-
    select(response_format-json([type-'json_schema'|_]), Pairs0, Pairs), !.

%% A MODEL THAT TAKES NO EFFORT (since 3.1.0). `low' is sent where nobody
%% names an effort, and a model or a host that does not know the field
%% refuses each request that has it, with a message that names the field.
%% Such a request is asked again without it, and each further request of
%% this process to that model goes without it at once. An effort that
%% REASON_LIVE_EFFORT names is not taken out: its refusal is the caller's
%% to read.
lv_effort_refused(Resp) :-
    (   atom(Resp) -> A = Resp
    ;   string(Resp) -> atom_string(A, Resp)
    ;   is_list(Resp), catch(atom_codes(A, Resp), _, fail)
    ),
    ( sub_atom(A, _, _, _, effort) -> true ; sub_atom(A, _, _, _, output_config) -> true ).

%% the request with its effort taken out; fails where it has none, and
%% where REASON_LIVE_EFFORT names one
lv_effort_off(json(Pairs0), json(Pairs)) :-
    lv_env('REASON_LIVE_EFFORT', '', ''),
    (   select(output_config-json([effort-_]), Pairs0, Pairs) -> true
    ;   select(reasoning_effort-_, Pairs0, Pairs) -> true
    ).

lv_effort_note(Url, json(Pairs)) :-
    ( memberchk(model-Model, Pairs) -> true ; Model = '' ),
    lv_no_efforts(L),
    (   memberchk(Url-Model, L) -> true
    ;   nb_setval('$reason_live_no_effort', [Url-Model|L]),
        catch(format(user_error, "reason live: the model takes no effort; it is asked without one~n", []), _, true)
    ).

lv_effort_known(Url, json(Pairs), Body1) :-
    lv_no_efforts(L), L \== [],
    memberchk(model-Model, Pairs),
    memberchk(Url-Model, L),
    lv_effort_off(json(Pairs), Body1).

lv_no_efforts(L) :-
    ( catch(nb_getval('$reason_live_no_effort', L0), _, fail), is_list(L0) -> L = L0 ; L = [] ).

%% A HOST THAT IS BUSY IS ASKED AGAIN (since 1.191.0): a reply of 408, 429
%% or 5xx, or a call that failed on the way (a timeout, a broken
%% connection), is tried again after REASON_LIVE_RETRY_WAIT seconds, the
%% K-th time after K times as many, REASON_LIVE_RETRIES times at most; the
%% last answer is the call's. A host that serves many (`at capacity')
%% refuses one call in a few, and a run of hundreds of calls stopped at the
%% first.
%%
%% A REQUEST THAT BROKE ON ITS WAY CAN BE BILLED (3.2.0). Nobody here knows how
%% much of its reply the host had written, so a high estimate is counted (lv_lost/2):
%% 600 tokens for each second that it took, its max_tokens at most, and what was
%% sent. The budget counts both, and where it has no room for another such request
%% none is sent.
lv_post_try(Url, Codes, Opts, Stream, Tries, K, E, Status, Resp) :-
    lv_count(requests),
    lv_no_proxy(Url),
    get_time(T0),
    (   catch(curl_post(Url, 'application/json', Codes, Opts, S1, R1), E1, true)
    ->  true
    ;   E1 = post_failed
    ),
    (   var(E1), integer(S1), S1 >= 200, S1 < 300
    ->  lv_body_said(Stream, R1, S1, E0, S0, R0, Broke)
    ;   E0 = E1, S0 = S1, R0 = R1, ( nonvar(E1) -> Broke = yes ; Broke = no )
    ),
    ( Broke == yes -> lv_lost(T0, Codes) ; true ),
    (   K =< Tries,
        lv_retry_due(E0, S0),
        lv_retry_afforded
    ->  lv_int('REASON_LIVE_RETRY_WAIT', 30, W0),
        W is W0 * K,
        (   var(S0) -> Why = E0 ; Why = S0 ),
        catch(format(user_error, "reason live: the call failed (~w); trying again in ~d s~n", [Why, W]), _, true),
        sleep(W),
        K1 is K + 1,
        lv_post_try(Url, Codes, Opts, Stream, Tries, K1, E, Status, Resp)
    ;   E = E0, Status = S0, Resp = R0
    ).

%% 600 tokens a second: more than twice the fastest speed that was measured (258). What
%% was sent counts as in the budget: half its characters, more than its tokens.
lv_lost(T0, Codes) :-
    get_time(T1), ( nb_current('$reason_live_asked_max', M), integer(M) -> true ; M = 0 ),
    N is min(M, ceiling((T1 - T0) * 600)), length(Codes, LC), P is LC // 2,
    lv_count(lost_requests), lv_count(lost_tokens, N), lv_count(lost_prompt_tokens, P).

lv_retry_afforded :-
    (   nb_current('$reason_live_budget', B), integer(B)
    ->  ( nb_current('$reason_live_inest', In), integer(In) -> true ; In = 0 ),
        ( nb_current('$reason_live_asked_max', M), integer(M) -> true ; M = 0 ),
        lv_live_used(Used), Used + In + M =< B
    ;   true
    ).

%% What a body of status 200 says. An error in it is the host's answer, with
%% the status that it names as its code (a gateway's own host was busy: 429,
%% 502), so the rules for that status hold; Anthropic's API names the kind, in a
%% stream that it breaks off. A stream with no end is a call that failed on the
%% way.
lv_body_said(Stream, Resp0, S0, _, S, Resp, yes) :-
    lv_reply_json(Stream, Resp0, J, _),
    lv_error_in(J, Err), !,
    json_codes(json([error-Err]), Resp),
    ( lv_error_status(Err, C) -> S = C ; S = S0 ).
lv_body_said(yes, Resp, S, stream_cut, S, Resp, yes) :-
    \+ lv_sse_done(Resp),
    \+ lv_reply_json(no, Resp, _, _), !.
lv_body_said(_, Resp, S, _, S, Resp, no).

lv_error_status(Err, C) :- lv_get(Err, code, C), integer(C), C >= 400, !.
lv_error_status(Err, C) :-
    lv_get(Err, type, T),
    memberchk(T-C, [overloaded_error-529, rate_limit_error-429, api_error-500, timeout_error-504, invalid_request_error-400, authentication_error-401,
                    billing_error-402, permission_error-403, not_found_error-404, request_too_large-413]).

%% libcurl sends a request for this machine to the proxy that http_proxy
%% names, prompt and all, where no_proxy does not name the host.
lv_no_proxy(Url) :-
    (   lv_loopback_url(Url),
        Here = '127.0.0.1,localhost,::1',
        ( lv_env(no_proxy, '', P0), P0 \== '' -> true ; lv_env('NO_PROXY', '', P0) ),
        P0 \== '*',                         % no proxy for any host
        \+ sub_atom(P0, 0, _, _, Here)
    ->  ( P0 == '' -> P = Here ; atomic_list_concat([Here, ',', P0], P) ),
        setenv(no_proxy, P)
    ;   true
    ).

%% A STREAMED REPLY (since 1.191.0, REASON_LIVE_STREAM=yes, the OpenAI
%% API's form; since 3.2.0 Anthropic's too, whose events name their kind and
%% end with message_stop): the host sends the reply in pieces as it is made, so a
%% call that thinks for minutes is not cut at a gateway's time limit (60 s
%% at the host the owner gave, where one line at the most effort took
%% longer). The pieces are made one reply, the form a reply that is no
%% stream has, and that reply is what the cache keeps; a stream with no
%% end (`data: [DONE]') is a call that failed on the way, and one of whose
%% pieces says an error is that error. A host that does not stream answers
%% with one JSON object, which is read as it is.
lv_stream :-
    lv_env('REASON_LIVE_STREAM', no, V0),
    downcase_atom(V0, V),
    memberchk(V, [yes, on, true, '1']).

lv_reply_json(no, Resp, J, Resp) :-
    catch(json_parse(Resp, J), _, fail).
lv_reply_json(yes, Resp, J, Kept) :-
    (   lv_sse_json(Resp, J0)
    ->  J = J0, json_codes(J, Kept)
    ;   lv_reply_json(no, Resp, J, Kept)
    ).

lv_sse_done(Resp) :-
    is_list(Resp),
    (   append(_, [0'[, 0'D, 0'O, 0'N, 0'E, 0']|_], Resp) -> true
    ;   atom_codes(message_stop, Stop), append(_, More, Resp), append(Stop, _, More) -> true
    ).

%% the events' data, each a piece (`[DONE]' is no JSON): the text's pieces
%% joined, the last finish reason and usage kept
lv_sse_json(Resp, J) :-
    atom_codes(A, Resp),
    atomic_list_concat(Lines, '\n', A),
    findall(C, ( member(L, Lines),
                 atom_concat('data:', D, L),
                 catch(json_parse(D, C), _, fail) ), Chunks),
    Chunks \== [],
    (   member(C, Chunks), lv_error_in(C, Err)
    ->  J = json([error-Err])
    ;   lv_sse_joined(Chunks, J)
    ).

lv_sse_joined(Chunks, J) :-
    member(C0, Chunks), lv_get(C0, type, message_start), lv_get(C0, message, M0), !,
    findall(T, ( member(C, Chunks), lv_get(C, type, content_block_delta), lv_get(C, delta, D), lv_get(D, text, T), atom(T) ), Ts),
    atomic_list_concat(Ts, '', Text),
    ( Text == '' -> Bs = [] ; Bs = [json([type-text, text-Text])] ),
    findall(S, ( member(C, Chunks), lv_get(C, type, message_delta), lv_get(C, delta, D), lv_get(D, stop_reason, S), atom(S) ), Ss),
    ( last(Ss, Stop) -> true ; Stop = end_turn ),
    ( lv_get(M0, usage, json(U0)) -> true ; U0 = [] ),
    findall(K-V, ( member(C, Chunks), lv_get(C, type, message_delta), lv_get(C, usage, json(U)), member(K-V, U), integer(V) ), Us0), reverse(Us0, Us),
    lv_last_of_each(Us, U0, U1),
    J = json([type-message, role-assistant, content-Bs, stop_reason-Stop, usage-json(U1)]).
lv_sse_joined(Chunks, J) :-
    findall(T, ( member(C, Chunks), lv_get(C, choices, [Ch|_]),
                 lv_get(Ch, delta, Dl), lv_get(Dl, content, T), atom(T) ), Ts),
    atomic_list_concat(Ts, '', Text),
    findall(F, ( member(C, Chunks), lv_get(C, choices, [Ch|_]),
                 lv_get(Ch, finish_reason, F), atom(F), F \== null ), Fs),
    ( last(Fs, Fin) -> true ; Fin = stop ),
    findall(U, ( member(C, Chunks), lv_get(C, usage, U), U = json(_) ), Us),
    Msg = json([role-assistant, content-Text]),
    Choice = json([index-0, message-Msg, finish_reason-Fin]),
    (   last(Us, U0)
    ->  J = json([object-'chat.completion', choices-[Choice], usage-U0])
    ;   J = json([object-'chat.completion', choices-[Choice]])
    ).

%% the counts of the last events (the first of Us) in the place of the first ones
lv_last_of_each(Us, U0, U) :- append(Us, U0, All), lv_firsts(All, [], U).

lv_firsts([], _, []).
lv_firsts([K-V|Ps], Seen, Out) :-
    ( memberchk(K, Seen) -> Out = Out1 ; Out = [K-V|Out1] ), lv_firsts(Ps, [K|Seen], Out1).

lv_retry_due(E, _) :- nonvar(E), !.
lv_retry_due(_, S) :- integer(S), ( memberchk(S, [408, 429]) -> true ; S >= 500 ).

lv_body(anthropic, Url, Model, Max, System, User, json(Pairs)) :- !,
    Pairs0 = [model-Model, max_tokens-Max,
              system-[json([type-text, text-System, cache_control-json([type-ephemeral])])],
              messages-[json([role-user, content-User])]],
    lv_effort(Url, Effort),
    (   Effort == none
    ->  Pairs1 = Pairs0
    ;   append(Pairs0, [output_config-json([effort-Effort])], Pairs1)
    ),
    ( lv_stream -> append(Pairs1, [stream- @(true)], Pairs2) ; Pairs2 = Pairs1 ),
    lv_temperature(Pairs2, Pairs).
lv_body(_, Url, Model, Max, System, User, json(Pairs)) :-
    Pairs0 = [model-Model, max_tokens-Max,
              messages-[json([role-system, content-System]),
                        json([role-user, content-User])]],
    lv_effort(Url, Effort),
    (   Effort == none
    ->  Pairs1 = Pairs0
    ;   append(Pairs0, [reasoning_effort-Effort], Pairs1)
    ),
    (   lv_stream
    ->  append(Pairs1, [stream- @(true), stream_options-json([include_usage- @(true)])], Pairs2)
    ;   Pairs2 = Pairs1
    ),
    (   lv_json_schema(Schema)
    ->  append(Pairs2, [response_format-json([type-'json_schema',
                                              json_schema-json([name-plan_sheet, schema-Schema])])], Pairs3)
    ;   lv_env('REASON_LIVE_JSON', no, J0), downcase_atom(J0, J1), memberchk(J1, [yes, on, true, '1'])
    ->  append(Pairs2, [response_format-json([type-json_object])], Pairs3)
    ;   Pairs3 = Pairs2
    ),
    lv_temperature(Pairs3, Pairs).

%% REASON_LIVE_TEMPERATURE: an optional numeric temperature sent with the
%% request (e.g. 0 for repeatable local-model facts); unset keeps the
%% backend's default.
lv_temperature(Pairs0, Pairs) :-
    lv_env('REASON_LIVE_TEMPERATURE', '', T0),
    (   T0 \== '', atom_number(T0, T), number(T)
    ->  append(Pairs0, [temperature-T], Pairs)
    ;   Pairs = Pairs0
    ).

%% REASON_LIVE_JSON_SCHEMA names a file holding a JSON Schema, or holds
%% its JSON text: an OpenAI-compatible backend that serves structured
%% output is asked for that schema (since 3.0.0). A backend that refuses
%% it (400/422) is asked again without it (lv_post/6).
lv_json_schema(Schema) :-
    lv_env('REASON_LIVE_JSON_SCHEMA', '', V),
    V \== '',
    atom_codes(V, VCs),
    (   lv_loose_skip_ws(VCs, [0'{|_])
    ->  Text = V
    ;   catch(read_file_to_codes(V, Codes), _, fail)
    ->  atom_codes(Text, Codes)
    ;   Text = ''
    ),
    (   lv_json(Text, Schema)
    ->  true
    ;   catch(format(user_error, "reason live: REASON_LIVE_JSON_SCHEMA names no file with a JSON object and holds none; no schema is sent~n", []), _, true),
        fail
    ).

lv_headers(anthropic, Key, [header(H), header('anthropic-version: 2023-06-01')]) :- !,
    format(atom(H), 'x-api-key: ~w', [Key]).
lv_headers(_, Key, [header(H)]) :-
    format(atom(H), 'Authorization: Bearer ~w', [Key]).

%% A REPLY WITH NO TEXT AND NO TOOL CALL IS NOT KEPT (since 1.191.0 one the
%% limit cut, since 2.4.0 any): a model at its most effort can think past
%% max_tokens and stop with no text (stop_reason max_tokens, finish_reason
%% length), and a model can also end its turn after a thinking block alone
%% (stop_reason end_turn: the first call of coding/plan/'s run did, with
%% no effort sent); kept, the reply would answer every later try of the
%% same request with nothing. A reply of tool calls has no text and is
%% kept: it is the turn's answer.
lv_reply_cut(anthropic, J) :- !,
    \+ ( lv_reply_text(anthropic, J, T), T \== '' ),
    \+ ( lv_get(J, content, Bs), is_list(Bs), member(B, Bs), lv_get(B, type, tool_use) ).
lv_reply_cut(_, J) :-
    \+ ( lv_reply_text(openai, J, T), T \== '' ),
    \+ ( lv_get(J, choices, [C|_]), lv_get(C, message, M),
          lv_get(M, tool_calls, TC), is_list(TC), TC \== [] ).

%% A REPLY'S TEXT IS ITS TEXT BLOCKS. A reply with only a thinking block, or
%% none -- a refusal reads so -- has no text, and is no answer.
lv_reply_text(anthropic, J, Reply) :- !,
    lv_get(J, content, Blocks), is_list(Blocks),
    lv_blocks_text(Blocks, Reply).
lv_reply_text(_, J, Reply) :-
    lv_get(J, choices, [C|_]),
    lv_get(C, message, M),
    lv_get(M, content, Content),
    (   is_list(Content)                    % some hosts give it in blocks too
    ->  lv_blocks_text(Content, Reply)
    ;   atom(Content), Reply = Content
    ).

lv_blocks_text(Blocks, Text) :-
    findall(T, ( member(B, Blocks), lv_get(B, type, text), lv_get(B, text, T), atom(T) ), Ts),
    atomic_list_concat(Ts, '', Text).

%% The tokens that the reply says; a count that is no int (null, where the
%% host does not count) is 0, and never the end of the call.
lv_usage(Api, J) :-
    (   lv_get(J, usage, U)
    ->  (   Api == anthropic
        ->  ( lv_get(U, input_tokens, P), integer(P) -> true ; P = 0 ),
            ( lv_get(U, output_tokens, C), integer(C) -> true ; C = 0 ),
            ( lv_get(U, cache_creation_input_tokens, CW), integer(CW) -> lv_count(cache_write_tokens, CW) ; true ),
            ( lv_get(U, cache_read_input_tokens, CR), integer(CR) -> lv_count(cache_read_tokens, CR) ; true )
        ;   ( lv_get(U, prompt_tokens, P), integer(P) -> true ; P = 0 ),
            ( lv_get(U, completion_tokens, C), integer(C) -> true ; C = 0 ),
            %% a host that says what the call cost (since 1.191.0): the
            %% tools price the calls by it, not by a price a token
            (   lv_get(U, cost, Cost), number(Cost)
            ->  ND is round(Cost * 1000000000), lv_count(cost_nanodollars, ND)
            ;   true
            )
        ),
        lv_count(prompt_tokens, P),
        lv_count(completion_tokens, C)
    ;   true
    ).

%% a failed call says why once, and rests the model for five minutes (a
%% reply with no text, lv_backend_text/6: no rest)
lv_failed(E, Status, Resp) :-
    lv_failed(E, Status, Resp, rest).

lv_failed(E, Status, Resp, Rest) :-
    (   nonvar(E)
    ->  format(atom(Why), '~q', [E])
    ;   is_list(Resp)
    ->  atom_codes(Why0, Resp), lv_first(Why0, 300, Why)
    ;   atom(Resp)
    ->  lv_first(Resp, 300, Why)
    ;   Why = 'no reply'
    ),
    (   var(Status) -> S = none ; S = Status ),
    catch(format(user_error, "reason live: the model call failed (status ~w): ~w~n", [S, Why]), _, true),
    get_time(Now),
    ( Rest == rest -> nb_setval('$reason_live_rest', Now) ; true ),
    nb_setval('$reason_live_failure', failed(S, Now)).

%% The last failed call's status (an HTTP status, or none) and its time;
%% the seconds left of the rest after it (since 1.229.0, for
%% library(reasoning/answer)'s report).
reason_live_failure(Status, Time) :-
    catch(nb_getval('$reason_live_failure', failed(Status, Time)), _, fail).

reason_live_resting(Left) :-
    lv_resting,
    nb_getval('$reason_live_rest', Then),
    get_time(Now),
    Left is max(1, round(300 - (Now - Then))).

lv_first(Text, Max, First) :-
    atom_length(Text, L),
    (   L > Max -> sub_atom(Text, 0, Max, _, First) ; First = Text ).

lv_resting :-
    catch(nb_getval('$reason_live_rest', Then), _, fail),
    number(Then),
    get_time(Now),
    Now - Then < 300.

%% A name that is none has no form: read as one of them, a misspelt `openia'
%% would send the one provider's key to the other.
lv_api(Api) :-
    lv_env('REASON_LIVE_API', anthropic, A0),
    downcase_atom(A0, A),
    memberchk(A-Api0, [anthropic-anthropic, openai-openai, local-openai]),
    Api = Api0.

lv_local_backend :-
    lv_env('REASON_LIVE_API', anthropic, A0), downcase_atom(A0, A), A == local.

%% The host is exactly 127.0.0.1, localhost or [::1]: after it the URL ends,
%% its path begins, or a port of digits stands. So http://localhost.example.com
%% and http://127.0.0.1:80@example.com (the host is what follows the @) are none.
lv_local_url :-
    lv_env('REASON_LIVE_URL', '', U0), U0 \== '',
    lv_loopback_url(U0).

lv_loopback_url(U0) :-
    downcase_atom(U0, U),
    member(H, ['http://127.0.0.1', 'http://localhost', 'http://[::1]']),
    atom_concat(H, After, U),
    atom_codes(After, Cs),
    lv_url_after_host(Cs), !.

lv_url_after_host([0':|Cs]) :- !, lv_url_port(Cs).
lv_url_after_host(Cs) :- lv_url_path(Cs).

lv_url_port([C|Cs]) :- C >= 0'0, C =< 0'9, !, lv_url_port(Cs).
lv_url_port(Cs) :- lv_url_path(Cs).

lv_url_path([]).
lv_url_path([C|_]) :- memberchk(C, [0'/, 0'?, 0'#]).

lv_key(Api, Key) :-
    (   lv_env('REASON_LIVE_KEY', '', K0), K0 \== ''
    ->  Key = K0
    ;   Api == openai, lv_local_backend
    ->  Key = local                          % the profile sends no provider's key
    ;   ( Api == openai -> Var = 'OPENAI_API_KEY' ; Var = 'ANTHROPIC_API_KEY' ),
        (   lv_env(Var, '', K1), K1 \== ''
        ->  Key = K1
        ;   Api == openai, lv_local_url, Key = local
        )
    ).
lv_key(Key) :- lv_api(Api), lv_key(Api, Key).

lv_model(Model) :-
    (   lv_env('REASON_LIVE_MODEL', '', M0), M0 \== ''
    ->  Model = M0
    ;   lv_api(anthropic),
        Model = 'claude-opus-5-5'
    ).

lv_url(Api, Url) :-
    (   lv_env('REASON_LIVE_URL', '', U0), U0 \== ''
    ->  Url = U0
    ;   Api == anthropic
    ->  Url = 'https://api.anthropic.com/v1/messages'
    ;   lv_local_backend
    ->  fail
    ;   Url = 'https://api.openai.com/v1/chat/completions'
    ).

%% THE MODEL THINKS UNLESS IT IS TOLD HOW MUCH, and the thinking counts
%% against max_tokens: the reasoning repository uses effort `low' as its
%% default everywhere (`none' only when explicitly named).
lv_effort(_, low) :-
    lv_env('REASON_LIVE_EFFORT', '', ''),
    !.
lv_effort(_, Effort) :-
    lv_env('REASON_LIVE_EFFORT', low, Effort).

lv_env(Name, Default, Value) :-
    (   getenv(Name, V0), V0 \== ''
    ->  atom_string(Value, V0)
    ;   Value = Default
    ).

lv_int(Name, Default, N) :-
    lv_env(Name, '', V),
    (   V \== '', catch(atom_number(V, N0), _, fail), integer(N0), N0 >= 0
    ->  N = N0
    ;   N = Default
    ).

%% ---- the counts, and forgetting ----------------------------------------------------

lv_count(K) :- lv_count(K, 1).
lv_count(K, N) :-
    atom_concat('$reason_live_', K, G),
    (   catch(nb_getval(G, V0), _, fail), integer(V0) -> true ; V0 = 0 ),
    V is V0 + N,
    nb_setval(G, V).

reason_live_stats(Pairs) :-
    findall(K-V, ( member(K, [calls, prompt_tokens, completion_tokens, verdicts,
                              lessons, rewrites, kinds, thirds, restatements, topics,
                              topics_refused, typology_items, typology_read, typology_rows, cache_write_tokens, cache_read_tokens, cache_hits, agent_turns, agent_sentences,
                              typology_rows_refused, typology_irs, typology_codes, cost_nanodollars, model_ms, requests, unanswered, lost_requests, lost_tokens, lost_prompt_tokens, capped]),
                   atom_concat('$reason_live_', K, G),
                   ( catch(nb_getval(G, V0), _, fail), integer(V0) -> V = V0 ; V = 0 ) ),
            Pairs).

reason_live_stats_reset :-
    forall(member(K, [calls, prompt_tokens, completion_tokens, verdicts,
                      lessons, rewrites, kinds, thirds, restatements, topics,
                      topics_refused, typology_items, typology_read, typology_rows, cache_write_tokens, cache_read_tokens, cache_hits, agent_turns, agent_sentences,
                      typology_rows_refused, typology_irs, typology_codes, cost_nanodollars, model_ms, requests, unanswered, lost_requests, lost_tokens, lost_prompt_tokens, capped]),
           ( atom_concat('$reason_live_', K, G), nb_setval(G, 0) )).

reason_live_forget :-
    nb_setval('$rv_tagged', []),
    forall(reason_live_lesson(Kind, Lesson), lv_unteach(Kind, Lesson)),
    retractall(reason_live_lesson(_, _)),
    retractall(reason_live_verdict(_, _, _, _)),
    retractall(reason_live_rewrite(_, _, _)),
    retractall(reason_live_kind(_, _)),
    retractall(reason_live_third(_, _)),
    retractall(reason_live_restatement(_, _)),
    retractall(reason_live_topics(_, _)),
    lv_rows_forget,
    retractall(reason_live_ir(_, _, _)),
    retractall(reason_live_code(_, _, _)),
    retractall(reason_live_asked(_, _, _)),
    retractall(reason_live_refused(_, _, _, _)).

%% The rows live mode saved, out of the tables: the forms the classes made
%% go first (ty_unexpand/1 finds them by their rows), then the rows, then
%% the forms and the derived tables are made again.
lv_rows_forget :-
    findall(L-Row, reason_live_row(L, Row), LRs),
    findall(L, member(L-_, LRs), Ls0), sort(Ls0, Ls),
    forall(member(L, Ls), with_local_clauses(catch(ty_unexpand(L), _, true))),
    forall(member(_-Row, LRs), with_local_clauses(ignore(retract(Row)))),
    retractall(reason_live_row(_, _)),
    forall(member(L, Ls), catch(lv_ty_remake(L), _, true)).

lv_unteach(_, Fact) :- ignore(retract(Fact)).

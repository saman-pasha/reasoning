%% coding/endpoint/ir_repair.pl -- the model checks and helps the typology's reading.
%%
%%     ep_ir_readings(+Text, -Readings)
%%     ep_ir_stats(-Stats)
%%     ep_english_template
%%
%% The endpoint's IR note is the reading of the request by
%% library(reasoning/typology): each sentence read by the English
%% template into the IR (typology_read/3), the intermediate representation
%% every language of the typology is written from. (Through reasoning
%% 1.245.0 it was translate.pl's reading, reason_ir/2, over an English
%% lesson of 47 000 words; translate.pl is gone, and a language is a
%% template, facts and no lesson.) The template reads the words its tables
%% have and the shapes its grammar knows. So a request may have sentences
%% it cannot read: a word no table has, or a shape the grammar does not
%% read. And a sentence it does read can be read WRONGLY.
%%
%% ep_ir_readings/2 reads the request sentence by sentence
%% (typology_sentences/2), and then asks the model about EVERY sentence,
%% not only those the template could not read (CODING_ENDPOINT_IR_CHECK,
%% below). One call covers the request. For a sentence the template read,
%% the prompt gives its reading said back in English (typology_write/3)
%% and its IR, and the model says whether that reading keeps the
%% sentence's meaning: the IR, because a wrong parse that keeps the word
%% order says itself back as the very sentence. For a sentence it read
%% wrongly, or did not read, the model gives:
%%
%%   - for each unknown English noun or adjective, its class and its base
%%     form. Each becomes a ROW of the English template's tables
%%     (typology_noun_add/3, typology_adjective_add/2), kept as
%%     ep_ir_row(Class, Word);
%%   - a REWRITE: short plain sentences with the same meaning. A rewrite
%%     counts only if the template reads every sentence of it.
%%
%% What the model's answer made read -- a sentence after a row, or a
%% rewrite -- is a new reading, which the next round sends to be checked
%% too. A sentence that still does not read goes back in the next round,
%% with the rewrite it tried and the words the template did not know in
%% it. CODING_ENDPOINT_IR_ROUNDS (default 3) is the number of calls at most
%% for one request: a round to check and repair, one to check what the
%% repair made, and one more for a rewrite the template read wrongly. A
%% reading the rounds left unchecked is used as it stands: one the model
%% saw and passed over is not sent again, and one made in the last round,
%% which it never saw, is sent with the next request.
%%
%% WHAT IS LEARNED IS KEPT. Each row is a fact, ep_ir_row(Class, Word),
%% which ep_english_template/0 adds to the template's tables in every
%% process; the rewrite that read is a fact, ep_ir_rewrite(Sentence,
%% Rewrites); and so is each verdict, ep_ir_verdict(Sentence, Reading,
%% right|wrong|unjudged), Reading the reading's text, `unjudged' one the
%% model was shown and passed over. Under `--embed' (run-httpd.sh) all of
%% them are written into the store when the request commits, so the next
%% request and the next process read the sentence with no model call, and
%% a reading judged wrong is never sent to the coding model again. A
%% verdict is about one reading: when a row changes how the template reads
%% a sentence, the new reading is checked again. A sentence that no
%% rewrite read is kept as ep_ir_unread(Sentence, Version), so the model is
%% not asked about it again until the reasoning version's minor number
%% moves (`2.0', ep_ir_version/1):
%%
%%     cocolog --embed STORE query "forall(ep_ir_row(C, W), (write(C-W), nl))"
%%
%% Each reading in Readings is reading(Sentence, How, IRs), IRs a list of
%% typology IRs, How one of:
%%
%%     read           the template read the sentence as it stands
%%     words          it read after the words the model classified were
%%                    added as rows
%%     rewrite(Rs)    it read the model's rewrite Rs, a list of sentences
%%     unread         nothing read it, or only wrongly; IRs is []
%%
%% THE MODEL. The backend is the endpoint's own unless these name another:
%%
%%     CODING_ENDPOINT_IR_REPAIR      on (default) or off
%%     CODING_ENDPOINT_IR_CHECK       all (default): every reading the model
%%                                    has not judged is sent to be checked;
%%                                    always: every reading, every request,
%%                                    judged or not; failed: only what the
%%                                    template could not read
%%     CODING_ENDPOINT_IR_API         openai or anthropic (default CODING_ENDPOINT_API)
%%     CODING_ENDPOINT_IR_BACKEND     the complete URL (default: the endpoint's
%%                                    backend, or the provider's own URL when
%%                                    CODING_ENDPOINT_IR_API is set)
%%     CODING_ENDPOINT_IR_KEY         the key (default CODING_ENDPOINT_KEY_ENV)
%%     CODING_ENDPOINT_IR_MODEL       the model (default CODING_ENDPOINT_MODEL)
%%     CODING_ENDPOINT_IR_ROUNDS      calls at most for one request (default 3)
%%     CODING_ENDPOINT_IR_TRIES       requests at most whose rounds end on a
%%                                    reading the model never saw (default 2)
%%     CODING_ENDPOINT_IR_SENTENCES   sentences of the request read (default 6)
%%     CODING_ENDPOINT_IR_MAX_TOKENS  the reply's limit, thinking included (default 8000)
%%     CODING_ENDPOINT_IR_EFFORT      output_config.effort (default low; none
%%                                    sends no field)
%%     CODING_ENDPOINT_IR_LOG         a file each round's prompt and reply are
%%                                    appended to (default none)
%%
%% With no key the model is not asked, and the note carries what the
%% template read alone, less the readings a model judged wrong before. A
%% call that fails is not repeated for five minutes, so a backend that is
%% down does not cost every request a timeout.
%%
%% ep_ir_model_stub(Key, Round, Reply) is a test's model: while one such
%% fact exists, the backend is never called, and a round's prompt that
%% contains Key is answered Reply. A round no stub answers ends the rounds.
%% The server never asserts one.

:- use_module(library(json)).
:- use_module(library(curl)).
:- use_module(library(reasoning/reason)).
:- use_module(library(reasoning/typology)).

:- dynamic ep_ir_rewrite/2.
:- dynamic ep_ir_unread/2.
:- dynamic ep_ir_verdict/3.
:- dynamic ep_ir_tries/3.
:- dynamic ep_ir_row/2.
:- dynamic ep_ir_model_stub/3.

%% ---- the readings -------------------------------------------------------
%%
%% THE ENGLISH TEMPLATE, once a process: typology_load(english), and the
%% rows the model gave before (ep_ir_row/2, the store's under --embed). The
%% server's main calls it before the port is served; ep_ir_readings/2 calls
%% it too.
ep_english_template :-
    (   catch(nb_getval('$ep_english_template', yes), _, fail)
    ->  true
    ;   catch(( typology_load(english),
                forall(ep_ir_row(C, W), ignore(ep_ir_row_add(C, W))) ),
              Ball,
              format(user_error, "warning: the English template did not load: ~q~n", [Ball])),
        nb_setval('$ep_english_template', yes)
    ).

%% While the rounds run, a reading may also be reading(S, check(How), IRs),
%% read and waiting for the model's verdict, or reading(S, pending(F), []),
%% waiting for a rewrite, F what was tried.

ep_ir_readings(Text, Readings) :-
    ep_english_template,
    ep_ir_stats_reset,
    ep_ir_sentences(Text, Sentences),
    ep_ir_check_mode(Mode),
    maplist(ep_ir_first(Mode), Sentences, Readings0),
    (   ep_ir_open(Readings0),
        ep_ir_repair_ready
    ->  ep_ir_int('CODING_ENDPOINT_IR_ROUNDS', 3, Max),
        ep_ir_repair(1, Max, Mode, Readings0, Readings1)
    ;   Readings1 = Readings0
    ),
    maplist(ep_ir_settle, Readings1, Readings),
    ep_ir_count_readings(Readings).

ep_ir_open(Readings) :-
    member(reading(_, How, _), Readings),
    ( How = pending(_) ; How = check(_) ),
    !.

%% The request's first sentences, each with the mark that ended it.
ep_ir_sentences(Text, Sentences) :-
    ep_ir_int('CODING_ENDPOINT_IR_SENTENCES', 6, Max),
    ep_ir_sentences_all(Text, All),
    ep_ir_take(Max, All, Sentences).

ep_ir_take(N, List, Taken) :-
    (   length(List, L), L > N
    ->  length(Taken, N), append(Taken, _, List)
    ;   Taken = List
    ).

%% What the template reads with no model: the sentence itself, or the
%% rewrite a model gave before -- never a reading a model judged wrong. A
%% sentence nothing read under this version of the library is not sent
%% again.
ep_ir_first(Mode, S, R) :-
    (   ep_ir_try(S, IRs), \+ ep_ir_judged(S, IRs, wrong)
    ->  ep_ir_to_check(Mode, S, read, IRs, R)
    ;   ep_ir_rewrite(S, Rs), ep_ir_try_all(Rs, IRs), \+ ep_ir_judged(S, IRs, wrong)
    ->  ep_ir_to_check(Mode, S, rewrite(Rs), IRs, R)
    ;   ep_ir_version(V), ep_ir_unread(S, V)
    ->  R = reading(S, unread, [])
    ;   R = reading(S, pending([]), [])
    ).

%% A reading, settled or sent to be checked as the mode says.
ep_ir_to_check(failed, S, How, IRs, reading(S, How, IRs)) :- !.
ep_ir_to_check(all, S, How, IRs, reading(S, How, IRs)) :-
    ep_ir_settled(S, IRs),
    !.
ep_ir_to_check(_, S, How, IRs, reading(S, check(How), IRs)).

%% A reading the model judged right, or saw and passed over.
ep_ir_settled(S, IRs) :-
    (   ep_ir_judged(S, IRs, right)
    ->  true
    ;   ep_ir_judged(S, IRs, unjudged)
    ).

ep_ir_settle(reading(S, pending(_), _), reading(S, unread, [])) :- !,
    (   nb_getval('$ep_ir_answered', yes)
    ->  ep_ir_version(V), assertz(ep_ir_unread(S, V))
    ;   true
    ).
%% A READING THE MODEL SAW AND PASSED OVER IS NOT SENT AGAIN. The endpoint
%% reads the task at every turn of the coding model, and a reading the
%% model never answered for was sent again each time, three calls a turn
%% (two readings of `balanced' in a live run, reasoning 1.13.2). One it
%% was shown in a round that answered is kept as ep_ir_verdict(S, Reading,
%% unjudged) and used as it stands; a reading made in the last round, which
%% the model never saw, is sent with the next request.
ep_ir_settle(reading(S, check(How), IRs), Out) :- !,
    ep_ir_reading_text(IRs, Text),
    (   nb_getval('$ep_ir_answered', yes)
    ->  nb_getval('$ep_ir_seen', Seen),
        (   memberchk(S-Text, Seen)
        ->  retractall(ep_ir_verdict(S, Text, _)),
            assertz(ep_ir_verdict(S, Text, unjudged)),
            Out = reading(S, How, IRs)
        ;   ep_ir_tried(S, How, IRs, Out)
        )
    ;   Out = reading(S, How, IRs)
    ).
ep_ir_settle(R, R).

%% A SENTENCE WHOSE ROUNDS KEEP ENDING ON A NEW READING IS GIVEN UP. A
%% reading made in the last round is sent with the next request, and a
%% sentence the model judges wrong round after round -- `... with one writer
%% and any number of readers.', whose rewrites translate.pl read as
%% `number of readers any', and whose `many readers' the model refused --
%% ended every request that way, three calls a request (a live run,
%% reasoning 1.13.2). ep_ir_tries(Sentence, Version, N) counts the requests
%% that so ended, and at CODING_ENDPOINT_IR_TRIES (default 2) the sentence
%% is unread under this version: its unchecked rewrite is dropped, and no
%% reading nobody checked reaches the coding model.
ep_ir_tried(S, How, IRs, Out) :-
    ep_ir_version(V),
    (   retract(ep_ir_tries(S, V, N0))
    ->  true
    ;   N0 = 0
    ),
    N is N0 + 1,
    ep_ir_int('CODING_ENDPOINT_IR_TRIES', 2, Max),
    (   N >= Max
    ->  retractall(ep_ir_rewrite(S, _)),
        assertz(ep_ir_unread(S, V)),
        Out = reading(S, unread, [])
    ;   assertz(ep_ir_tries(S, V, N)),
        Out = reading(S, How, IRs)
    ).

%% THE VERSION A SENTENCE IS GIVEN UP UNDER IS THE MINOR ONE, `1.13'. This
%% repository moves its patch number with every commit, and a patch is no
%% reason the template reads a sentence better: keyed by `1.13.1', the
%% fifteen sentences the benchmark tasks gave up would all have gone to the
%% model again at the commit that recorded them.
ep_ir_version(V) :-
    reason_version(Major, Minor, _),
    format(atom(V), '~w.~w', [Major, Minor]).

ep_ir_saw(S, IRs) :-
    ep_ir_reading_text(IRs, Text),
    nb_getval('$ep_ir_seen', Seen),
    nb_setval('$ep_ir_seen', [S-Text|Seen]).

%% One reading of a sentence by the English template, its first, as a
%% list of one IR; its inferences bounded: a sentence the reader takes a
%% long way round is no help to a request waiting for a reply.
ep_ir_try(Text, IRs) :-
    catch(call_metered(once(typology_read(english, Text, IR0)), 5000000, _, Result), _, fail),
    Result == true,
    IRs = [IR0].

ep_ir_try_all([], []).
ep_ir_try_all([S|Ss], IRs) :-
    ep_ir_try(S, IRs1),
    ep_ir_try_all(Ss, IRs2),
    append(IRs1, IRs2, IRs).

%% Each sentence of a rewrite read alone: the IRs of those that read, and
%% failed(Sentence, Unknown) for those that did not.
ep_ir_try_each([], [], []).
ep_ir_try_each([S|Ss], IRs, Failed) :-
    ep_ir_try_each(Ss, IRs2, Failed2),
    (   ep_ir_try(S, IRs1)
    ->  append(IRs1, IRs2, IRs), Failed = Failed2
    ;   IRs = IRs2, ep_ir_unknown(S, U), Failed = [failed(S, U)|Failed2]
    ).

%% The words of a sentence no table of the English template has.
ep_ir_unknown(S, Words) :-
    (   catch(typology_unknown(english, S, Words0), _, fail)
    ->  Words = Words0
    ;   Words = []
    ).

%% A sentence as the model and the coding model are shown it: a line break
%% is a blank. The sentence itself, as the store keys it, is unchanged.
ep_ir_display(S, Text) :-
    atom_codes(S, Cs0),
    maplist(ep_ir_display_code, Cs0, Cs),
    atom_codes(Text, Cs).

ep_ir_display_code(10, 32) :- !.
ep_ir_display_code(C, C).

%% ---- the verdicts -------------------------------------------------------

%% A reading's text: the IRs written with their variables numbered, so one
%% reading has one text in every process.
ep_ir_reading_text(IRs, Text) :-
    copy_term(IRs, Copy),
    numbervars(Copy, 0, _),
    format(atom(Text), '~q', [Copy]).

ep_ir_judged(S, IRs, Verdict) :-
    ep_ir_reading_text(IRs, Text),
    ep_ir_verdict(S, Text, Verdict),
    !.

ep_ir_judge(S, IRs, Verdict) :-
    ep_ir_reading_text(IRs, Text),
    retractall(ep_ir_verdict(S, Text, _)),
    assertz(ep_ir_verdict(S, Text, Verdict)),
    (   Verdict == right
    ->  ep_ir_count(checked)
    ;   ep_ir_count(wrong)
    ).

%% The reading said back in English (typology_write/3 of each IR), which
%% is what the model judges. A reading the writer cannot say is shown as
%% the IR itself.
ep_ir_english(IRs, Text) :-
    (   catch(maplist(ep_ir_write_english, IRs, Ts), _, fail),
        Ts \== []
    ->  atomic_list_concat(Ts, ' ', Text)
    ;   format(atom(Text), 'the IR ~q', [IRs])
    ).

ep_ir_write_english(IR, Text) :-
    once(typology_write(english, IR, Text)).

%% ---- the rounds ---------------------------------------------------------

ep_ir_repair(K, Max, Mode, Rs0, Rs) :-
    K =< Max,
    ep_ir_numbered(Rs0, 1, Open),
    Open \== [],
    !,
    ep_ir_prompt(K, Open, System, User),
    (   ep_ir_ask(K, System, User, Reply)
    ->  nb_setval('$ep_ir_answered', yes),
        forall(member(_-check(S, _, IRs), Open), ep_ir_saw(S, IRs)),
        (   ep_ir_reply(Reply, Words, Oks, Rewrites)
        ->  true
        ;   Words = [], Oks = [], Rewrites = []
        ),
        ep_ir_allowed_words(Open, Allowed),
        ep_ir_learn(Words, Allowed),
        ep_ir_after_all(Rs0, 1, Mode, Oks, Rewrites, Rs1),
        K1 is K + 1,
        ep_ir_repair(K1, Max, Mode, Rs1, Rs)
    ;   Rs = Rs0
    ).
ep_ir_repair(_, _, _, Rs, Rs).

%% The readings still open, numbered as the prompt numbers them.
ep_ir_numbered([], _, []).
ep_ir_numbered([reading(S, How, IRs)|Rs], N, [N-Item|Ps]) :-
    ep_ir_open_item(How, S, IRs, Item),
    !,
    N1 is N + 1,
    ep_ir_numbered(Rs, N1, Ps).
ep_ir_numbered([_|Rs], N, Ps) :-
    ep_ir_numbered(Rs, N, Ps).

ep_ir_open_item(pending(F), S, _, pending(S, F)).
ep_ir_open_item(check(How), S, IRs, check(S, How, IRs)).

ep_ir_after_all([], _, _, _, _, []).
ep_ir_after_all([R0|Rs], N, Mode, Oks, Rewrites, [R|Out]) :-
    R0 = reading(S, How, IRs),
    ep_ir_open_item(How, S, IRs, Item),
    !,
    ep_ir_after(Item, N, Mode, Oks, Rewrites, R),
    N1 is N + 1,
    ep_ir_after_all(Rs, N1, Mode, Oks, Rewrites, Out).
ep_ir_after_all([R|Rs], N, Mode, Oks, Rewrites, [R|Out]) :-
    ep_ir_after_all(Rs, N, Mode, Oks, Rewrites, Out).

%% After a reply. A reading the model sent a rewrite for is wrong, and
%% the rewrite is tried -- a kept rewrite so judged is dropped; a reading
%% it named ok is right; a reading it
%% said nothing of is sent again in the next round.
ep_ir_after(check(S, How, IRs), N, Mode, Oks, Rewrites, R) :-
    (   ep_ir_rewrite_of(N, Rewrites, Rs)
    ->  ep_ir_judge(S, IRs, wrong),
        (   How = rewrite(_)
        ->  retractall(ep_ir_rewrite(S, _))
        ;   true
        ),
        ep_ir_rewrite_try(Mode, S, Rs, [], R)
    ;   memberchk(N, Oks)
    ->  ep_ir_judge(S, IRs, right),
        R = reading(S, How, IRs)
    ;   R = reading(S, check(How), IRs)
    ).
%% A sentence that was not read: the rows the reply gave may make it
%% read as it stands; else its rewrite must read whole; else it waits for
%% the next round with what was tried.
ep_ir_after(pending(S, F), N, Mode, _, Rewrites, R) :-
    (   ep_ir_try(S, IRs), \+ ep_ir_judged(S, IRs, wrong)
    ->  ep_ir_next(Mode, S, words, IRs, R)
    ;   ep_ir_rewrite_of(N, Rewrites, Rs)
    ->  ep_ir_rewrite_try(Mode, S, Rs, F, R)
    ;   R = reading(S, pending(F), [])
    ).

ep_ir_rewrite_of(N, Rewrites, Rs) :-
    memberchk(N-Texts, Rewrites),
    ep_ir_split_all(Texts, Rs),
    Rs = [_|_].

ep_ir_rewrite_try(Mode, S, Rs, F, R) :-
    ep_ir_try_each(Rs, IRs, Failed),
    (   Failed == [],
        \+ ep_ir_judged(S, IRs, wrong)
    ->  retractall(ep_ir_rewrite(S, _)),
        assertz(ep_ir_rewrite(S, Rs)),
        ep_ir_next(Mode, S, rewrite(Rs), IRs, R)
    ;   R = reading(S, pending([tried(Rs, Failed)|F]), [])
    ).

%% A reading the model's answer made: settled when only failures are
%% checked, else sent to be checked in the next round, as the model has
%% not seen it.
ep_ir_next(failed, S, How, IRs, reading(S, How, IRs)) :- !.
ep_ir_next(_, S, How, IRs, R) :-
    (   ep_ir_settled(S, IRs)
    ->  R = reading(S, How, IRs)
    ;   R = reading(S, check(How), IRs)
    ).

ep_ir_split_all([], []).
ep_ir_split_all([T|Ts], Rs) :-
    ep_ir_sentences_all(T, R1),
    ep_ir_split_all(Ts, R2),
    append(R1, R2, Rs).

ep_ir_sentences_all(Text, Sentences) :-
    (   catch(typology_sentences(Text, Sentences0), _, fail)
    ->  Sentences = Sentences0
    ;   Sentences = []
    ).

%% ---- the words, as template rows ---------------------------------------

%% The words a reply may give: those the template named unknown in a
%% sentence it did not read or in a rewrite it tried. A reply never gives
%% a word a table already has.
ep_ir_allowed_words(Open, Allowed) :-
    findall(W, ( member(_-pending(S, F), Open),
                 (   ep_ir_unknown(S, Ws)
                 ;   member(tried(_, Failed), F), member(failed(_, Ws), Failed)
                 ),
                 member(W0, Ws), atom(W0), downcase_atom(W0, W) ),
            Allowed0),
    sort(Allowed0, Allowed).

ep_ir_learn(Words, Allowed) :-
    findall(row(C, B), ( member(word(W, Class, Base), Words),
                         ep_ir_row_of(W, Class, Base, Allowed, C, B) ),
            Rows0),
    sort(Rows0, Rows),
    (   Rows == []
    ->  true
    ;   ep_ir_confirmed(Confirmed),
        forall(member(row(C, B), Rows), ep_ir_learn_row(C, B, Confirmed))
    ).

%% A ROW MAY NOT CHANGE A READING THE MODEL CONFIRMED. A word a reply
%% classifies is unknown somewhere, but the grammar may read it elsewhere
%% by a construction of its own (translate.pl's `if', unknown in the middle
%% of a sentence and read at its head, was the case that showed it, a
%% live run of reasoning 1.13.2). So each row is added alone, every
%% confirmed reading is read again, and a row that changed one is taken
%% back. A row for a word truly unknown changes none, as no confirmed
%% sentence holds an unknown word.
ep_ir_learn_row(C, W, Confirmed) :-
    (   ep_ir_row_add(C, W)
    ->  (   member(S-Text, Confirmed),
            \+ ep_ir_current_text(S, Text)
        ->  ep_ir_row_del(C, W),
            format(atom(Taken), '~w ~w', [C, W]),
            ep_ir_refused(Refused0),
            nb_setval('$ep_ir_refused', [Taken|Refused0])
        ;   assertz(ep_ir_row(C, W)),
            ep_ir_count(rows)
        )
    ;   true
    ).

%% A row of the English template's tables, this machine's (the store
%% keeps ep_ir_row/2, and ep_english_template/0 adds it again): a noun
%% with its plural by the English rule, or an adjective.
ep_ir_row_add(noun, W) :-
    ep_ir_plural(W, P),
    typology_noun_add(english, W, P).
ep_ir_row_add(adjective, W) :-
    typology_adjective_add(english, W).

ep_ir_row_del(noun, W) :-
    ep_ir_plural(W, P),
    typology_noun_del(english, W, P).
ep_ir_row_del(adjective, W) :-
    typology_adjective_del(english, W).

ep_ir_plural(W, P) :-
    (   catch(ty_chance_plural(W, P0), _, fail), atom(P0)
    ->  P = P0
    ;   atom_concat(W, s, P)
    ).

%% The readings the model confirmed, as they stand: each sentence with a
%% verdict `right' whose reading is that one now.
ep_ir_confirmed(Confirmed) :-
    findall(S-Text, ep_ir_verdict(S, Text, right), All0),
    sort(All0, All),
    include(ep_ir_current, All, Confirmed).

ep_ir_current(S-Text) :- ep_ir_current_text(S, Text).

%% The text of the reading a sentence has now: the sentence's own, or its
%% kept rewrite's, as ep_ir_first/3 takes them.
ep_ir_current_text(S, Text) :-
    (   ep_ir_try(S, IRs), \+ ep_ir_judged(S, IRs, wrong)
    ->  true
    ;   ep_ir_rewrite(S, Rs), ep_ir_try_all(Rs, IRs)
    ),
    ep_ir_reading_text(IRs, Text).

%% A word the reply classified: an unknown word of the sentence, a noun or
%% an adjective, its base form in letters, which no row of its class has.
ep_ir_row_of(W0, Class, Base0, Allowed, Class, Base) :-
    downcase_atom(W0, W),
    memberchk(W, Allowed),
    memberchk(Class, [noun, adjective]),
    (   atom(Base0), Base0 \== ''
    ->  downcase_atom(Base0, Base)
    ;   Base = W
    ),
    ep_ir_word_letters(Base),
    \+ catch(typology_meaning(english, Class, Base), _, fail).

ep_ir_word_letters(W) :-
    atom_codes(W, Codes),
    length(Codes, L), L > 0, L =< 24,
    forall(member(C, Codes), ( C >= 0'a, C =< 0'z )).

%% ---- the prompt ---------------------------------------------------------

ep_ir_prompt(K, Open, System, User) :-
    ep_ir_system(System),
    findall(Block, ( member(N-Item, Open), ep_ir_block(N, Item, Block) ), Blocks),
    atomic_list_concat(Blocks, '\n', Body),
    format(atom(User), 'Round ~w. The sentences of the task, and what the parser made of each:~n~n~w',
           [K, Body]).

%% A READING IS SHOWN AS ITS IR AS WELL AS IN ENGLISH. The English is the
%% reading said back, and a wrong parse that keeps the word order says
%% itself back as the sentence: `Blank lines are ignored.' read with
%% `lines' for its verb said back `Blank lines are ignored.', and the
%% model judged it right (the mvccs_acid benchmark's translation, reasoning
%% 1.14.0). The IR shows each word's role.
ep_ir_block(N, check(S, How, IRs), Block) :-
    ep_ir_display(S, D),
    ep_ir_english(IRs, English),
    ep_ir_form(IRs, Form),
    (   How = rewrite(Rs)
    ->  atomic_list_concat(Rs, ' ', R),
        format(atom(Block), '~w. "~w"~n   Rewritten as: "~w"~n   Read as: "~w"~n   IR: ~w', [N, D, R, English, Form])
    ;   format(atom(Block), '~w. "~w"~n   Read as: "~w"~n   IR: ~w', [N, D, English, Form])
    ).
ep_ir_block(N, pending(S, F), Block) :-
    ep_ir_display(S, D),
    (   ep_ir_try(S, IRs)
    ->  ep_ir_english(IRs, English),
        format(atom(Head), '~w. "~w"~n   Read wrongly as: "~w"', [N, D, English])
    ;   ep_ir_unknown(S, Ws),
        ep_ir_words_text(Ws, WsText),
        format(atom(Head), '~w. "~w"~n   Not read. Unknown words: ~w.', [N, D, WsText])
    ),
    findall(T, ( member(tried(Rs, Failed), F), ep_ir_tried_text(Rs, Failed, T) ), Ts),
    atomic_list_concat([Head|Ts], '\n', Block).

ep_ir_form(IRs, Form) :-
    findall(T, ( member(IR0, IRs), copy_term(IR0, IR), numbervars(IR, 0, _),
                 format(atom(T), '~q', [IR]) ), Ts),
    atomic_list_concat(Ts, ' ; ', Form).

ep_ir_tried_text(Rs, [], T) :- !,
    atomic_list_concat(Rs, ' ', Tried),
    format(atom(T), '   Tried before: "~w". Its reading was wrong.', [Tried]).
ep_ir_tried_text(Rs, Failed, T) :-
    atomic_list_concat(Rs, ' ', Tried),
    findall(FT, ( member(failed(FS, FU), Failed),
                  ep_ir_words_text(FU, FUText),
                  format(atom(FT), '"~w" (unknown words: ~w)', [FS, FUText]) ),
            FTs),
    atomic_list_concat(FTs, '; ', FailedText),
    format(atom(T), '   Tried before: "~w". Not read: ~w.', [Tried, FailedText]).

ep_ir_words_text([], none) :- !.
ep_ir_words_text(Ws, Text) :- atomic_list_concat(Ws, ', ', Text).

ep_ir_system(System) :-
    atomic_list_concat([
'You check a rule-based English parser that reads the task a user gave to a coding assistant. ',
'The parser reads English sentences into an intermediate representation (IR), one Prolog term a sentence. ',
'Below, each numbered sentence of the task is shown with what the parser made of it: its reading, said back ',
'by the parser in its own English, and its IR; or that it could not read the sentence. ',
'Answer with one JSON object and nothing else:\n',
'{"ok": [1], "words": [{"word": "subarray", "class": "noun", "base": "subarray"}], ',
'"rewrites": [{"id": 2, "sentences": ["...", "..."]}]}\n\n',
'OK. List the id of each sentence whose reading has the meaning of the sentence. ',
'Judge the IR, not only the English said back. A meaning in the IR is an English base word. ',
'clause(Verb, Tense, Polarity, Subject, Object) and clause(Verb, Tense, Polarity, Subject, Object, Adjuncts) ',
'are a clause, Object none where there is no object; copula(Tense, Polarity, Subject, Predicate) a clause with be; ',
'np(Noun, Number, Determiner, Modifiers) a noun phrase; name(N) a name; pron(Person, Number, _) a pronoun; ',
'of(Owner, NounPhrase) a noun phrase with an owner; pp(Adposition, NounPhrase) a phrase with a preposition; ',
'sub(if, Main, Condition) a clause with its condition; question(Clause) a question; ',
'a clause in the tense imperative an instruction. ',
'A reading is wrong when a word has the wrong role, even if the English said back is the same sentence: ',
'a noun read as the verb, a verb read as a noun, an adjective read as a noun. ',
'A different word order, article or plural is not an error when the meaning stays. ',
'A reading is wrong when it changes who does what, an action, a number, a limit, a condition, ',
'a negation, a quantity or a format, or leaves out a requirement.\n\n',
'REWRITES. For each sentence whose reading is wrong, and for each sentence that was not read, ',
'give one or more sentences that the parser can read and that keep its meaning:\n',
'- Keep every fact and requirement: numbers, limits, input, output and formats. Add nothing.\n',
'- Each sentence is one short clause: a subject, a verb in the present tense, an object, and phrases ',
'with prepositions. A subject such as "It" or "The program" is read more safely than an imperative.\n',
'- One if-clause before the main clause, with a comma, is allowed: "If the input is empty, it prints zero."\n',
'- Do not use brackets, quotation marks, colons, semicolons, dashes, slashes, symbols, code, ',
'abbreviations or lists. Do not join clauses with "and", "or", "that", "which", "until" or "unless".\n',
'- Write a symbol in words, for example "the plus sign". Write a number in words, for example "zero" or "ten".\n',
'- Use common English words. The name of a language or a format stays a name with a capital letter.\n',
'- If a sentence was tried before, write it in another way, with other words.\n\n',
'WORDS. For each unknown word of a sentence that was not read, if it is an English noun or adjective, ',
'give its class (noun or adjective) and its base form: the singular of a noun. ',
'Leave out names, symbols, numbers, codes and words of other classes.\n\n',
'Sentences the parser reads correctly:\n',
'- It prints the maximum sum.\n',
'- If the input is empty, it prints zero.\n',
'- It converts each word to lower case.\n',
'- Write a program in C.\n',
'- The program reads integers from the standard input.'], System).

%% ---- the reply ----------------------------------------------------------

%% The JSON object in the reply text, so a fence or a sentence around it
%% does no harm. A task can hold braces (`only the characters ()[]{}'),
%% and a sentence before the object may quote them, so the first `{' to
%% the last `}' is no object there: an object that parses, with one of the
%% reply's keys, is the reply (ep_ir_json_object/2).
ep_ir_reply(Text, Words, Oks, Rewrites) :-
    atom_codes(Text, Codes),
    ep_ir_json_object(Codes, Pairs),
    (   memberchk(words-WordList, Pairs), is_list(WordList)
    ->  findall(word(W, C, B), ( member(json(WP), WordList),
                                 memberchk(word-W, WP), atom(W),
                                 memberchk(class-C0, WP), atom(C0), downcase_atom(C0, C),
                                 ( memberchk(base-B, WP), atom(B) -> true ; B = W ) ),
                Words)
    ;   Words = []
    ),
    (   memberchk(ok-OkList, Pairs), is_list(OkList)
    ->  include(integer, OkList, Oks)
    ;   Oks = []
    ),
    (   memberchk(rewrites-RewriteList, Pairs), is_list(RewriteList)
    ->  findall(Id-Ss, ( member(json(RP), RewriteList),
                         memberchk(id-Id, RP), integer(Id),
                         memberchk(sentences-Ss0, RP), is_list(Ss0),
                         include(atom, Ss0, Ss) ),
                Rewrites)
    ;   Rewrites = []
    ).

%% THE LAST OBJECT IS THE ANSWER. The model writes an answer, then `Wait,
%% that violates the rule against "and". Here is the corrected answer:'
%% and a second object (a live run, reasoning 1.13.2): the first that
%% parsed was the answer it took back. So the `{' are tried from the
%% right, and an inner object without the reply's keys -- a rewrite's own
%% {"id": 1, ...} -- is passed by.
ep_ir_json_object(Codes, Pairs) :-
    findall(Rest, append(_, [0'{|Rest], Codes), Starts0),
    reverse(Starts0, Starts),
    member(Rest, Starts),
    findall(I, nth0(I, Rest, 0'}), Is0),
    reverse(Is0, Is),
    member(I, Is),
    length(Inner, I),
    append(Inner, _, Rest),
    append([0'{|Inner], [0'}], Object),
    catch(json_parse(Object, json(Pairs)), _, fail),
    (   memberchk(ok-_, Pairs)
    ;   memberchk(words-_, Pairs)
    ;   memberchk(rewrites-_, Pairs)
    ),
    !.

%% ---- the backend --------------------------------------------------------

ep_ir_repair_ready :-
    ep_ir_env('CODING_ENDPOINT_IR_REPAIR', on, Switch),
    \+ memberchk(Switch, [off, '0', no, false]),
    (   ep_ir_model_stub(_, _, _)
    ->  true
    ;   ep_ir_key(_),
        \+ ep_ir_backend_resting
    ).

ep_ir_check_mode(Mode) :-
    ep_ir_env('CODING_ENDPOINT_IR_CHECK', all, Mode0),
    downcase_atom(Mode0, Mode1),
    (   memberchk(Mode1, [all, always, failed])
    ->  Mode = Mode1
    ;   Mode = all
    ).

ep_ir_ask(Round, System, User, Reply) :-
    (   ep_ir_model_stub(_, _, _)
    ->  ep_ir_model_stub(Key, Round, Reply),
        sub_atom(User, _, _, _, Key),
        !,
        ep_ir_count(calls)
    ;   ep_ir_count(calls),
        ep_ir_backend(System, User, Reply)
    ),
    ep_ir_log(Round, User, Reply).

%% CODING_ENDPOINT_IR_LOG names a file each round's prompt and reply are
%% appended to, so a live run can be read afterwards: what the model was
%% shown and what it said.
ep_ir_log(Round, User, Reply) :-
    ep_ir_env('CODING_ENDPOINT_IR_LOG', '', File),
    (   File == ''
    ->  true
    ;   format(codes(Cs), '== round ~w~n-- prompt~n~w~n-- reply~n~w~n~n', [Round, User, Reply]),
        ignore(catch(append_file_from_codes(File, Cs), _, true))
    ).

ep_ir_backend(System, User, Reply) :-
    ep_ir_key(Key),
    ep_ir_mode(Mode),
    ep_ir_url(Mode, Url),
    ep_ir_model(Model),
    ep_ir_int('CODING_ENDPOINT_IR_MAX_TOKENS', 8000, MaxTokens),
    ep_backend_timeout(Timeout),
    Body = json([model-Model, max_tokens-MaxTokens, stream- @(false),
                 messages-[json([role-system, content-System]),
                           json([role-user, content-User])]]),
    (   catch(ep_ir_post(Mode, Url, Key, Timeout, Body, Status, Resp), E, true)
    ->  true
    ;   E = post_failed
    ),
    (   var(E),
        integer(Status), Status >= 200, Status < 300,
        ep_reply_text(Resp, Reply),
        Reply \== ''
    ->  (   catch(nb_getval('$ep_ir_kept', yes), _, fail)
        ->  true                                    % from the cache: no tokens
        ;   ep_usage(Resp, usage(P, C, _, _, _)),
            ep_ir_count(prompt_tokens, P),
            ep_ir_count(completion_tokens, C)
        )
    ;   ep_ir_say_failed(E, Status, Resp),
        get_time(Now),
        nb_setval('$ep_ir_rest_until', Now),
        fail
    ).

%% A failed call says why on stderr, once: the status and the start of the
%% reply, which names the refusal (`temperature` is deprecated for this
%% model.). The key is never in it.
ep_ir_say_failed(E, Status, Resp) :-
    (   nonvar(E)
    ->  format(atom(Why), '~q', [E])
    ;   is_list(Resp)
    ->  atom_codes(Why0, Resp), ep_ir_first_chars(Why0, 300, Why)
    ;   atom(Resp)
    ->  ep_ir_first_chars(Resp, 300, Why)
    ;   Why = 'no reply'
    ),
    (   var(Status) -> S = none ; S = Status ),
    catch(format(user_error, "ir_repair: the model call failed (status ~w): ~w~n", [S, Why]), _, true).

ep_ir_first_chars(Text, Max, First) :-
    atom_length(Text, L),
    (   L > Max
    ->  sub_atom(Text, 0, Max, _, First)
    ;   First = Text
    ).

ep_ir_post(anthropic, Url, Key, Timeout, Body, Status, Resp) :- !,
    ep_anthropic_body(Body, json(Pairs0)),
    ep_ir_effort_field(Url, Pairs0, Pairs),
    ep_ir_post_(Url, Key, Timeout, Pairs, Status0, Resp0),
    (   Status0 == 400, Pairs \== Pairs0,
        ep_ir_env('CODING_ENDPOINT_IR_EFFORT', '', ''),
        ep_effort_refused(Resp0),
        memberchk(model-Model, Pairs0)
    ->  ep_effort_off(Model),
        ep_ir_post_(Url, Key, Timeout, Pairs0, Status1, Resp1)
    ;   Status1 = Status0, Resp1 = Resp0
    ),
    ep_anthropic_reply(Status1, Resp1, Status, Resp).
%% The OpenAI wire takes temperature 0 for one answer a prompt; Anthropic's
%% newer models refuse the field, so its body has none.
ep_ir_post(_, Url, Key, Timeout, json(Pairs), Status, Resp) :-
    json_codes(json([reasoning_effort-low, temperature-0|Pairs]), Codes),
    format(atom(Auth), 'Authorization: Bearer ~w', [Key]),
    ep_ir_wire(Url, Codes,
               [header(Auth), timeout(Timeout), max_size(16777216)],
               Status, Resp).

ep_ir_post_(Url, Key, Timeout, Pairs, Status, Resp) :-
    json_codes(json(Pairs), Codes),
    format(atom(KeyHeader), 'x-api-key: ~w', [Key]),
    ep_ir_wire(Url, Codes,
               [ header(KeyHeader),
                 header('anthropic-version: 2023-06-01'),
                 timeout(Timeout), max_size(16777216) ],
               Status, Resp).

%% THE REPLIES ARE KEPT (since 1.182.0): a request asked before is answered
%% from the file library(reasoning/reason) keeps its reply in
%% (reason_api_cache_file/3: the SHA-256 of the URL and the body, never the
%% key; REASON_API_CACHE, default cache/ in the repository's tree), with no
%% call and no tokens counted; a reply of status 2xx that holds no error, and
%% holds a message, is kept: the page of a host on the way, kept, would answer
%% the request for ever.
ep_ir_wire(Url, Codes, Opts, Status, Resp) :-
    nb_setval('$ep_ir_kept', no),
    (   catch(reason_api_cache_file(Url, Codes, File), _, fail)
    ->  true
    ;   File = none
    ),
    (   File \== none,
        reason_api_cache_get(File, Kept), \+ ep_wire_error(Kept, _), ep_wire_message(Kept)
    ->  nb_setval('$ep_ir_kept', yes),
        Status = 200,
        Resp = Kept
    ;   ep_wire_post(Url, Codes, Opts, Status, Resp),
        (   File \== none,
            integer(Status), Status >= 200, Status < 300, ep_wire_message(Resp)
        ->  reason_api_cache_put(File, Resp)
        ;   true
        )
    ).

%% One call of a host. A host can answer 200 with an error in the body (a
%% gateway, whose own host failed on the way): that is a failed call, with the
%% status that the error names, as live.pl has it. A request for this machine
%% goes to no proxy that the environment names.
ep_wire_post(Url, Codes, Opts, Status, Resp) :-
    lv_no_proxy(Url),
    curl_post(Url, 'application/json', Codes, Opts, Status0, Resp),
    (   integer(Status0), Status0 >= 200, Status0 < 300, ep_wire_error(Resp, E)
    ->  ( lv_get(E, code, C), integer(C), C >= 400, C < 600 -> Status = C ; Status = 502 )
    ;   Status = Status0
    ).

ep_wire_error(Resp, E) :-
    catch(json_parse(Resp, J), _, fail),
    lv_error_in(J, E).

%% a message of either wire
ep_wire_message(Resp) :-
    (   ep_reply_read(Resp)
    ->  true
    ;   catch(json_parse(Resp, json(Pairs)), _, fail),
        memberchk(content-Content, Pairs), is_list(Content)
    ).

%% THE MODEL THINKS UNLESS IT IS TOLD HOW MUCH. claude-sonnet-5-5 thinks by
%% default at effort high, the thinking is billed as output and counts
%% against max_tokens, and one call spent its 2000 tokens thinking and
%% answered no text (finish_reason length). A verdict and a rewrite need
%% little: output_config.effort is `low', and CODING_ENDPOINT_IR_EFFORT names
%% another level, or `none' for no field. A model that refused the field is
%% asked without it (ep_effort_refused/1, httpd_core.pl). At `low' the twelve
%% benchmark tasks' second run spent some 300 completion tokens a call, where
%% the runs before it spent 1 150.
ep_ir_effort_field(_Url, Pairs0, Pairs) :-
    ep_ir_env('CODING_ENDPOINT_IR_EFFORT', '', E0),
    (   E0 \== ''
    ->  E = E0
    ;   ep_no_effort(Ms), memberchk(model-Model, Pairs0), memberchk(Model, Ms)
    ->  E = none
    ;   E = low
    ),
    (   E == none
    ->  Pairs = Pairs0
    ;   append(Pairs0, [output_config-json([effort-E])], Pairs)
    ).

%% A call that failed rests the backend for five minutes.
ep_ir_backend_resting :-
    catch(nb_getval('$ep_ir_rest_until', Then), _, fail),
    number(Then),
    get_time(Now),
    Now - Then < 300.

ep_ir_key(Key) :-
    ep_ir_env('CODING_ENDPOINT_IR_KEY', '', Key0),
    (   Key0 \== ''
    ->  Key = Key0
    ;   ep_ir_env('CODING_ENDPOINT_KEY_ENV', '', Key),
        Key \== ''
    ).

ep_ir_mode(Mode) :-
    ep_ir_env('CODING_ENDPOINT_IR_API', '', Api0),
    (   Api0 \== ''
    ->  downcase_atom(Api0, Api),
        ( Api == anthropic -> Mode = anthropic ; Mode = openai )
    ;   ep_backend_mode(Mode)
    ).

ep_ir_url(Mode, Url) :-
    (   ep_ir_env('CODING_ENDPOINT_IR_BACKEND', '', Url0), Url0 \== ''
    ->  Url = Url0
    ;   ep_ir_env('CODING_ENDPOINT_IR_API', '', Api), Api \== ''
    ->  (   Mode == anthropic
        ->  Url = 'https://api.anthropic.com/v1/messages'
        ;   Url = 'https://api.openai.com/v1/chat/completions'
        )
    ;   ep_backend_url(Url)
    ).

ep_ir_model(Model) :-
    ep_ir_env('CODING_ENDPOINT_IR_MODEL', '', Model0),
    (   Model0 \== ''
    ->  Model = Model0
    ;   ep_ir_env('CODING_ENDPOINT_MODEL', 'deepseek-chat', Model)
    ).

ep_ir_env(Name, Default, Value) :-
    (   getenv(Name, V), V \== ''
    ->  Value = V
    ;   Value = Default
    ).

ep_ir_int(Name, Default, N) :-
    ep_ir_env(Name, '', V),
    (   V \== '', atom_number(V, N0), integer(N0)
    ->  N = N0
    ;   N = Default
    ).

%% ---- the counts, for the trace ------------------------------------------

ep_ir_stats_reset :-
    nb_setval('$ep_ir_answered', no),
    nb_setval('$ep_ir_refused', []),
    nb_setval('$ep_ir_seen', []),
    nb_setval('$ep_ir_stats', ir(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)).

ep_ir_stats(Stats) :-
    (   catch(nb_getval('$ep_ir_stats', Stats0), _, fail)
    ->  Stats = Stats0
    ;   Stats = ir(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
    ).

%% The rows this request took back, as `Class Word', the last first.
ep_ir_refused(Lines) :-
    (   catch(nb_getval('$ep_ir_refused', Lines0), _, fail)
    ->  Lines = Lines0
    ;   Lines = []
    ).

%% ir(Sentences, Read, Words, Rewrite, Unread, Rows, Calls,
%%    PromptTokens, CompletionTokens, Checked, Wrong): the first five count
%% the readings by How; Rows the rows the model gave and this request kept;
%% Checked and Wrong the verdicts this request gave.
ep_ir_count(What) :- ep_ir_count(What, 1).

ep_ir_count(What, N) :-
    ep_ir_stats(S0),
    ep_ir_field(What, I),
    arg(I, S0, V0),
    V is V0 + N,
    S0 =.. [F|Args0],
    ep_ir_set_nth(I, Args0, V, Args),
    S =.. [F|Args],
    nb_setval('$ep_ir_stats', S).

ep_ir_field(sentences, 1).
ep_ir_field(read, 2).
ep_ir_field(words, 3).
ep_ir_field(rewrite, 4).
ep_ir_field(unread, 5).
ep_ir_field(rows, 6).
ep_ir_field(calls, 7).
ep_ir_field(prompt_tokens, 8).
ep_ir_field(completion_tokens, 9).
ep_ir_field(checked, 10).
ep_ir_field(wrong, 11).

ep_ir_set_nth(1, [_|T], V, [V|T]) :- !.
ep_ir_set_nth(I, [H|T], V, [H|T1]) :-
    I1 is I - 1,
    ep_ir_set_nth(I1, T, V, T1).

ep_ir_count_readings(Readings) :-
    length(Readings, N),
    ep_ir_count(sentences, N),
    forall(member(reading(_, How, _), Readings),
           (   How = rewrite(_)
           ->  ep_ir_count(rewrite)
           ;   ep_ir_count(How)
           )).

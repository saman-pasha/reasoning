%% reasoning tutorial 05 -- library(reasoning/live): the readers' two modes.
%%
%% TIER 2: `use_module(library(reasoning/reason))', from reason.pl; the
%% live half, live.pl, loads itself at the first live call. Clauses only.
%%
%%     cocolog -s tutorials/05-live.pl
%%
%% A READER HAS TWO MODES. Static reads with the grammar and the lexicon as
%% they stand and asks no one: everything lessons 01 and 04 showed. Live
%% first asks a language model about the static reading -- is it right,
%% and if not, which words did the reader get wrong and how would the
%% sentence read in plain short sentences -- SAVES what the model teaches,
%% and then reads statically again, with what was saved. And what was saved
%% is the reader's from then on, in both modes: a lexicon fact, a rewrite,
%% a kind, a verb form. Under `cocolog --embed' it is in the store, and the
%% next process reads it with no model at all.
%%
%% The model here is a STUB, reason_live_stub(Key, Round, Reply): a prompt
%% that contains Key is answered Reply, and no call leaves the process. A
%% real one is named by the environment (REASON_LIVE_KEY, REASON_LIVE_MODEL;
%% live.pl's header has the rest), and with none, live mode reads as static
%% mode does.

:- use_module(library(reasoning/reason)).

main :-
    reason_set_mode(static),
    reason_set_tagger(off),           % sections 1-7 are the model's; 8 is the tagger's

    %% 1. A sentence static mode refuses: the grammar reads no conjunction.
    ( reason_text('Alice and Bob own a car.', _) -> R1 = read ; R1 = refused ),
    must('static mode refuses a conjunction', R1, refused),

    %% 2. Live mode asks. The model says the reading is wrong (there was
    %% none) and gives a rewrite the grammar reads; the rewrite is saved,
    %% and the text is read again with it.
    assertz(reason_live_stub('Alice and Bob', 1,
        '{"sentences": [{"n": 1, "verdict": "wrong", "rewrite": ["Alice owns a car.", "Bob owns a car."]}]}')),
    reason_text('Alice and Bob own a car.', [mode(live)], T2),
    must('live mode reads the rewrite where the sentence stood', T2,
         [car(car_1), own(alice, car_1), car(car_2), own(bob, car_2)]),
    reason_live_rewrite(text, 'Alice and Bob own a car.', Rw),
    show('what was saved', Rw),

    %% 3. And static mode reads the same, with no model asked: the stub is
    %% gone, and so is the mode.
    retractall(reason_live_stub(_, _, _)),
    reason_text('Alice and Bob own a car.', T3),
    must('static mode reads the saved rewrite', T3, T2),

    %% 4. A word. `acme' in lower case is no object to the grammar; the
    %% model names it a proper noun, and the lexicon learns it.
    ( reason_sentence('Dave joins acme.', _) -> R4 = read ; R4 = refused ),
    must('a lower-case company is refused', R4, refused),
    assertz(reason_live_stub('joins acme', 1,
        '{"sentences": [{"n": 1, "verdict": "wrong", "words": [{"word": "acme", "class": "proper", "base": "acme_corp"}]}]}')),
    reason_set_mode(live),
    reason_sentence('Dave joins acme.', T4),
    must('live mode: the word is in the lexicon, and the sentence reads', T4, [join(dave, acme_corp)]),
    ( reason_proper(acme, C4) -> true ; C4 = none ),
    must('as reason_proper/2, the lexicon every reader asks first', C4, acme_corp),

    %% 5. A word that would change a reading the model CONFIRMED is taken
    %% back: the model says the first sentence is right, and teaches a
    %% surface form for `owns' that would make it owns/2.
    assertz(reason_live_stub('Dave owns a bike', 1,
        '{"sentences": [{"n": 1, "verdict": "right"}, {"n": 2, "verdict": "wrong", "words": [{"word": "owns", "class": "verb", "base": "owns"}]}]}')),
    reason_text('Carol owns a car. Dave owns a bike.', T5),
    must('the confirmed reading stands', T5,
         [car(car_1), own(carol, car_1), bike(bike_1), own(dave, bike_1)]),
    ( reason_verb(owns, owns) -> R5 = kept ; R5 = taken_back ),
    must('and the word is taken back', R5, taken_back),

    %% 6. A verdict is kept, so a reading the model judged is not sent again.
    use_module(library(reasoning/live)),
    reason_live_stats(S6a), memberchk(calls-C6a, S6a),
    reason_text('Carol owns a car. Dave owns a bike.', _),
    reason_live_stats(S6b), memberchk(calls-C6b, S6b),
    must('the same text again asks nothing', C6b, C6a),

    %% 7. Forgetting takes back every saved fact and every word taught.
    retractall(reason_live_stub(_, _, _)),
    reason_live_forget,
    reason_set_mode(static),
    ( reason_text('Alice and Bob own a car.', _) -> R7 = read ; R7 = refused ),
    must('after reason_live_forget/0 static mode refuses again', R7, refused),

    %% 8. THE TAGGER, a step before any model (since 1.17.0). A sentence the
    %% grammar refuses is tagged alone by the network of lesson 03 -- its
    %% model in the knowledge base, or the one shipped beside the library
    %% -- and the controlled text it makes, if the grammar reads it, is
    %% saved as the sentence's rewrite, in both modes; live mode then asks
    %% the model only about what the tagger could not read. It is on unless
    %% reason_set_tagger(off), REASON_TAGGER=off or a call's tagger(false)
    %% says otherwise, and it needs library(torch).
    reason_set_tagger(on),
    (   catch(( use_module(library(torch)), use_module(library(reasoning/tagger)) ), _, fail)
    ->  ( reason_text('Well, Bob lives in Bristol.', [tagger(false)], _) -> R8 = read ; R8 = refused ),
        must('the grammar alone refuses a word of prose in front', R8, refused),
        reason_text('Alice owns a red car. Well, Bob lives in Bristol.', T8),
        must('the tagger reads it, and the grammar reads the rest', T8,
             [car(car_1), red(car_1), own(alice, car_1), live_in(bob, bristol)]),
        reason_live_rewrite(text, 'Well, Bob lives in Bristol.', Rw8),
        show('the controlled text it made, saved', Rw8)
    ;   show('the tagger', 'library(torch) is not built here, and the grammar reads alone')
    ),
    reason_live_forget,
    restate,
    typology_live,
    typology_tools,
    api_kept,
    format("~ndone~n", []).

%% 9. A TEXT SAID AGAIN (since 1.18.0). reason_restate/2,3 gives a text in
%% the grammar's own sentences, each one read by the grammar alone. A text
%% that reads already is its own sentences; one restated before is read
%% from the knowledge base; and in live mode a model says any other again,
%% and each sentence the grammar does not read goes back to it once. The
%% coding endpoint sends this after a C or Python request: its one note.
restate :-
    reason_set_mode(static),
    reason_restate('Alice owns a car. Bob sleeps.', S9a),
    must('a controlled text is its own sentences', S9a, ['Alice owns a car.', 'Bob sleeps.']),
    ( reason_restate('Carol and Dan own a car.', _) -> R9 = restated ; R9 = refused ),
    must('static mode cannot say prose again', R9, refused),
    assertz(reason_live_stub('Carol and Dan', 1,
        '{"sentences": ["Carol owns a car.", "Dan and Carol own a car."]}')),
    assertz(reason_live_stub('Carol and Dan', 2,
        '{"sentences": ["Carol owns a car.", "Dan owns a car."]}')),
    reason_restate('Carol and Dan own a car.', [mode(live)], S9b),
    must('live mode: the second sentence went back, and came back read', S9b,
         ['Carol owns a car.', 'Dan owns a car.']),
    retractall(reason_live_stub(_, _, _)),
    reason_restate('Carol and Dan own a car.', S9c),
    must('and static mode reads what was saved', S9c, S9b),
    reason_live_forget.

%% 10. A TYPOLOGY SENTENCE THE GRAMMAR DOES NOT READ (since 1.180.0).
%% typology_read/3 reads a sentence into the IR (lesson 06), logic_read/3
%% into Cocolog (lesson 07). Where the grammar reads nothing, live mode asks
%% the model ONCE for the template rows of the words no table has, the
%% IR, the Cocolog and a rewrite in plain sentences, and keeps each only
%% where it checks: a row where the read sentences with its word read as
%% before, an IR where the typology writes it back with the sentence's
%% words, a rewrite where the grammar reads every sentence of it and it
%% keeps the sentence's words, a Cocolog where level 2 reads it. What it
%% keeps, static mode reads too, and under `cocolog --embed' the next
%% process. tools/logic/live.pl asks for a file of such sentences.

typology_live :-
    use_module(library(reasoning/typology)),
    use_module(library(reasoning/logic)),
    typology_load(english),
    reason_set_mode(static),
    S = 'The judges all wigged and robed.',
    ( typology_read(english, S, _) -> R10 = read ; R10 = refused ),
    must('static mode: the grammar reads nothing of it', R10, refused),
    assertz(reason_live_stub('The judges all wigged', typology,
        '{"sentences": [{"n": 1, "rows": [], "ir": "", "cocolog": "", "rewrite": "The judges were wigged and robed."}]}')),
    reason_set_mode(live),
    typology_read(english, S, IR10),
    must('live mode: the grammar\'s reading of the model\'s rewrite', IR10,
         copula(past, pos, np(judge, pl, def, []), adj([wigged, robed]))),
    logic_read(english, S, U10),
    cocolog_write(U10, C10),
    show('its Cocolog', C10),
    reason_live_asked(english, S, W10),
    show('the answer saved', W10),
    retractall(reason_live_stub(_, _, _)),
    reason_set_mode(static),
    ( typology_read(english, S, _) -> R11 = read ; R11 = refused ),
    must('static mode reads what was saved', R11, read),
    reason_live_forget.

%% 11. THE GRAMMAR AS THE MODEL'S TOOLS (since 1.181.0). One question a
%% sentence is not always enough: the model may give an IR the typology
%% cannot write, or a rewrite with a word the grammar does not read.
%% reason_live_typology_tools/3 lets the model use the grammar itself, a
%% sentence at a time, in a conversation of a few turns: `read' a sentence
%% (its IR, or why not), `write' an IR (its English, or the part no rule
%% writes), `rows' for the words no table has, and `answer'. The answer is
%% checked as section 10's is, and kept only where it checks. A text of
%% several sentences is one IR too, text(IRs), written sentence by
%% sentence.

typology_tools :-
    use_module(library(reasoning/typology)),
    use_module(library(reasoning/logic)),
    typology_load(english),
    W12 = copula(past, pos, np(judge, pl, def, []), adj([wigged])),
    R12 = copula(past, pos, np(judge, pl, def, []), adj([robed])),
    typology_write(english, text([W12, R12]), T12),
    must('a text of two sentences, written', T12, 'The judges were wigged. The judges were robed.'),
    S = 'The judges all wigged and robed.',
    assertz(reason_live_tools_stub('The judges all', 1,
        '[{"type":"tool_use","id":"t1","name":"read","input":{"sentence":"The judges were wigged and robed."}}]')),
    assertz(reason_live_tools_stub('The judges all', 2,
        '[{"type":"tool_use","id":"t2","name":"answer","input":{"ir":"","rewrite":"The judges were wigged and robed.","cocolog":""}}]')),
    reason_set_mode(live),
    reason_live_typology_tools(english, S, O12),
    must('the model read a sentence with the grammar, then answered', O12,
         live(rewrite, logic, 'The judges were wigged and robed.', 'The judges were wigged. The judges were robed.')),
    retractall(reason_live_tools_stub(_, _, _)),
    reason_set_mode(static),
    ( typology_read(english, S, IR13) -> true ; IR13 = none ),
    must('static mode reads what was saved', IR13, copula(past, pos, np(judge, pl, def, []), adj([wigged, robed]))),
    reason_live_forget.

%% 12. THE API'S REPLIES, KEPT (since 1.182.0). A request is never paid
%% for twice: before each call live mode asks reason_api_cache_file/3 for
%% the request's file -- the SHA-256 of the URL and the body, never the
%% key -- and a reply it finds there is the answer, with no call. Each
%% reply of status 2xx is written there. The directory is cache/ in the
%% repository's tree unless REASON_API_CACHE names another (`off', none);
%% this section keeps its file in a directory of its own.

api_kept :-
    tmp_file(kept, Dir),
    make_directory(Dir),
    setenv('REASON_API_CACHE', Dir),
    Url = 'https://api.anthropic.com/v1/messages',
    atom_codes('{"model":"m","messages":[{"role":"user","content":"Read it."}]}', Body),
    (   reason_api_cache_file(Url, Body, File)
    ->  ( reason_api_cache_get(File, _) -> R14 = kept ; R14 = none ),
        must('a request asked for the first time: no reply kept', R14, none),
        atom_codes('{"content":[{"type":"text","text":"read"}]}', Reply),
        reason_api_cache_put(File, Reply),
        ( reason_api_cache_get(File, Got) -> atom_codes(A14, Got) ; A14 = none ),
        must('the same request again: the reply, from its file', A14,
             '{"content":[{"type":"text","text":"read"}]}'),
        atom_codes('{"model":"m","messages":[{"role":"user","content":"Read this."}]}', Body2),
        reason_api_cache_file(Url, Body2, File2),
        ( File2 == File -> R15 = same ; R15 = another ),
        must('another request, another file', R15, another),
        catch(( delete_file(File), file_directory_name(File, Sub),
                delete_directory(Sub), delete_directory(Dir) ), _, true)
    ;   show('the replies kept', 'library(sha) is not built here, and every request is a call')
    ),
    unsetenv('REASON_API_CACHE').

%% Duplicated at the foot of every tutorial on purpose: one you can copy
%% anywhere and run is worth six repeated lines, and one that needs a support
%% file beside it stops working the moment it moves.

show(Label, Value) :- format("   ~w = ~q~n", [Label, Value]).

must(Label, Got, Want) :-
    (   Got == Want
    ->  format("   ~w = ~q~n", [Label, Got])
    ;   format("   ~w = ~q  BUT THIS LESSON SAYS ~q~n", [Label, Got, Want]),
        fail
    ).

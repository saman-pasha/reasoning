%% library(reasoning/live) -- the readers' two modes: static reads as it
%% always has and asks no one; live asks a model about the static reading,
%% saves what the model teaches, and reads again with it, and what was
%% saved is read in static mode too.
%%
%%     cocolog -s test/live.pl        from this repository's root
%%
%% Every model here is a STUB, reason_live_stub(Key, Round, Reply): no
%% call leaves the process, so the case runs everywhere and costs nothing.
%% The keys are unset first, so a key in the environment cannot reach a
%% real model through a section that has no stub.

:- use_module('test/prelude.pl').
:- use_module(library(reasoning/reason)).
:- use_module(library(reasoning/live)).
:- use_module(library(reasoning/typology)).
:- use_module(library(reasoning/logic)).

main :-
    forall(member(V, ['REASON_LIVE_KEY', 'ANTHROPIC_API_KEY', 'OPENAI_API_KEY', 'REASON_MODE', 'REASON_API_CACHE']),
           catch(unsetenv(V), _, true)),
    modes, splitting, static_asks_nothing, no_model, rewrite, words, take_back,
    second_round, context, bad_reply, kinds, explanation, grammar_alone, restate,
    typology_live, typology_refused, typology_other, rows_kept, typology_tools, api_cache, api_host, local_backend, json_schema, schema_refused, host_answers,
    retry_limit, effort_refused, tools_cache, forget, kept_words,
    checks_done.

%% ---- the words an answer keeps (since 1.206.0) --------------------------------
%% `whether' in the text keeps an `if' of the sentence (the writer writes a
%% yes or no question after a verb with it), and a word the grammar reads
%% as other words (`hereof', `of it') is no word to keep.
kept_words :-
    section('the words an answer keeps'),
    typology_load(english),
    live:lv_ty_logic_kept('I decided to see if I could find him.', 'I decided to see whether I could find him.', W1),
    check('whether keeps an if', W1, ok),
    live:lv_ty_logic_kept('If he comes, I go.', 'He comes. I go.', W2),
    ( W2 == ok -> V2 = kept ; V2 = refused ),
    check('a text with no if or whether keeps no if', V2, refused),
    live:lv_words('The twigs hereof are physic.', Ws3),
    check('a word read as other words is no word to keep', Ws3, [twigs, physic]).

fresh :-
    retractall(reason_live_stub(_, _, _)),
    retractall(reason_live_tools_stub(_, _, _)),
    reason_live_forget,
    reason_live_stats_reset,
    reason_set_mode(static).

calls(N) :- reason_live_stats(S), memberchk(calls-N, S).

%% ---- the mode ----------------------------------------------------------------

modes :-
    section('the mode'),
    fresh,
    nb_setval('$reason_mode', none),
    reason_mode(M1),
    check('static unless something says otherwise', M1, static),
    setenv('REASON_MODE', 'Live'),
    reason_mode(M2),
    check('REASON_MODE names the mode, in either case', M2, live),
    reason_set_mode(static),
    reason_mode(M3),
    check('reason_set_mode/1 comes before the environment', M3, static),
    unsetenv('REASON_MODE'),
    catch(( reason_set_mode(loud), E4 = none ), error(E4, _), true),
    check('a mode that is none is a domain error', E4, domain_error(reason_mode, loud)),
    catch(( reason_text('Alice sleeps.', [mode(loud)], _), E5 = none ), error(E5, _), true),
    check('and so is a mode(M) option that names none', E5, domain_error(reason_mode, loud)),
    reason_text('Alice sleeps.', [mode(live)], T6),
    check('mode(live) on one call, with no model to ask, reads as static does', T6, [sleep(alice)]).

%% ---- the sentences live mode keys by -------------------------------------------

splitting :-
    section('the sentences'),
    rv_split('Alice owns 5.5 acres.  Is she happy?  Yes!', S1),
    check('a stop before layout ends a sentence, and 5.5 is one number', S1,
          ['Alice owns 5.5 acres.', 'Is she happy?', 'Yes!']),
    rv_split("No stop at the end", S2),
    check('codes, and a last sentence with no stop', S2, ['No stop at the end']).

%% ---- static mode asks nothing -------------------------------------------------

static_asks_nothing :-
    section('static mode'),
    fresh,
    assertz(reason_live_stub('Alice', _, '{"sentences": [{"n": 1, "verdict": "wrong", "rewrite": ["Alice owns a car.", "Bob owns a car."]}]}')),
    yes_no(reason_text('Alice and Bob own a car.', _), R1),
    check('a refused sentence stays refused in static mode', R1, no),
    calls(C1),
    check('and no model is asked', C1, 0),
    findall(x, reason_live_verdict(_, _, _, _), V1),
    check('and nothing is saved', V1, []).

no_model :-
    section('live mode with no model'),
    fresh,
    reason_set_mode(live),
    yes_no(reason_live_ready, R0),
    check('no key and no stub: nothing to ask', R0, no),
    yes_no(reason_text('Alice and Bob own a car.', _), R1),
    check('live mode reads as static mode does', R1, no),
    calls(C1),
    check('and asks no one', C1, 0).

%% ---- a rewrite --------------------------------------------------------------------

rewrite :-
    section('a rewrite'),
    fresh,
    reason_set_mode(live),
    assertz(reason_live_stub('Alice and Bob', 1,
        '```json\n{"sentences": [{"n": 1, "verdict": "wrong", "words": [], "rewrite": ["Alice owns a car.", "Bob owns a car."]}]}\n```')),
    reason_text('Alice and Bob own a car.', T1),
    check('the rewrite is read where the sentence stood (the JSON in a fence)', T1,
          [car(car_1), own(alice, car_1), car(car_2), own(bob, car_2)]),
    findall(K-S-R, reason_live_rewrite(K, S, R), Rs),
    check('and saved, keyed by the sentence', Rs,
          [text-'Alice and Bob own a car.'-['Alice owns a car.', 'Bob owns a car.']]),
    reason_version(_, Minor, _),
    findall(V, reason_live_verdict(text, 'Alice and Bob own a car.', _, V), Vs),
    check('the verdict on the refused reading is saved, with the minor version', Vs, [wrong(Minor)]),
    calls(C1),
    check('one call: the stub answers no second round', C1, 1),
    reason_set_mode(static),
    reason_text('Alice and Bob own a car.', T2),
    check('static mode reads the saved rewrite', T2, T1),
    calls(C2),
    check('and asks nothing', C2, 1),
    reason_refused('Alice and Bob own a car. Bob and Carol sleep.', F3),
    check('reason_refused/2 reads the rewrite too: the refused one is the next', F3, 'bob and carol sleep').

%% ---- a word ---------------------------------------------------------------------

words :-
    section('a word'),
    fresh,
    reason_set_mode(live),
    assertz(reason_live_stub('joins acme', 1,
        'The verdict: {"sentences": [{"n": 1, "verdict": "wrong", "words": [{"word": "acme", "class": "proper", "base": "acme_corp"}]}]}')),
    reason_text('Dave joins acme.', T1),
    check('a proper noun the model named is in the lexicon, and the sentence reads', T1,
          [join(dave, acme_corp)]),
    findall(L, reason_live_lesson(text, L), Ls),
    check('kept as the lesson it is', Ls, [reason_proper(acme, acme_corp)]),
    retractall(reason_live_stub(_, _, _)),
    reason_set_mode(static),
    reason_sentence('Acme employs Dave.', T2),
    check('static mode reads with the word as well', T2, [employ(acme_corp, dave)]),
    fresh,
    yes_no(reason_sentence('Dave joins acme.', _), R3),
    check('forgetting takes the word back', R3, no).

take_back :-
    section('a word that moves a confirmed reading'),
    fresh,
    reason_set_mode(live),
    assertz(reason_live_stub('Dave owns a bike', 1,
        '{"sentences": [{"n": 1, "verdict": "right"}, {"n": 2, "verdict": "wrong", "words": [{"word": "owns", "class": "verb", "base": "owns"}]}]}')),
    reason_text('Carol owns a car. Dave owns a bike.', T1),
    check('the confirmed reading is the one read', T1,
          [car(car_1), own(carol, car_1), bike(bike_1), own(dave, bike_1)]),
    yes_no(reason_verb(owns, owns), R2),
    check('the word that changed it is taken back', R2, no),
    findall(L, reason_live_lesson(_, L), Ls),
    check('and kept as no lesson', Ls, []).

second_round :-
    section('the next round'),
    fresh,
    reason_set_mode(live),
    assertz(reason_live_stub('Alice and Bob', 1,
        '{"sentences": [{"n": 1, "verdict": "wrong", "rewrite": ["Alice owns a car.", "Bob owns a car."]}]}')),
    assertz(reason_live_stub('own(alice', 2, '{"sentences": [{"n": 1, "verdict": "right"}]}')),
    reason_text('Alice and Bob own a car.', _),
    calls(C1),
    check('the rewrite\'s reading goes back to be judged', C1, 2),
    findall(V, reason_live_verdict(text, 'Alice and Bob own a car.', _, V), Vs),
    reason_version(_, Minor, _),
    check('a verdict on each reading the sentence had', Vs, [wrong(Minor), right]),
    reason_text('Alice and Bob own a car.', _),
    calls(C2),
    check('a judged reading is not sent again', C2, 2).

%% the readings are made with the state carried, as reason_text/2 reads:
%% a pronoun is read after its antecedent, not refused alone
context :-
    section('the context'),
    fresh,
    reason_set_mode(live),
    assertz(reason_live_stub('own(alice', 1,
        '{"sentences": [{"n": 1, "verdict": "right"}, {"n": 2, "verdict": "right"}]}')),
    reason_text('Alice is a baker. She owns a car.', _),
    findall(S, reason_live_verdict(text, S, _, right), Ss),
    check('the pronoun\'s sentence was shown with its reading, and confirmed', Ss,
          ['Alice is a baker.', 'She owns a car.']).

bad_reply :-
    section('a reply that is no answer'),
    fresh,
    reason_set_mode(live),
    assertz(reason_live_stub('Alice and Bob', 1, 'I cannot help with that.')),
    yes_no(reason_text('Alice and Bob own a car.', _), R1),
    check('the static result stands', R1, no),
    findall(x, reason_live_verdict(_, _, _, _), V1),
    check('and nothing is saved', V1, []),
    %% Python's literals in a reply (3.1.0: `true', `null' and the e of 1e5
    %% were put in as a list, and the reader's error ended the request)
    forall(loose(T, Want),
           ( catch(( live:lv_json(T, J) -> true ; J = failed ), E, J = raised(E)),
             format(atom(L), 'reads ~w', [T]), check(L, J, Want) )),
    findall(a, between(1, 24, _), Ws2), atomic_list_concat(Ws2, ' ', Words2), atomic_list_concat(['{', Words2, '}'], Prose2),
    call_with_inference_limit(catch(( live:lv_json(Prose2, _) -> G2 = read ; G2 = failed ), E2, G2 = raised(E2)), 200000, Lim2),
    ( Lim2 == inference_limit_exceeded -> K2 = too_long ; K2 = G2 ),
    check('twenty-four words in braces are no JSON, which takes no search', K2, failed),
    forall(host(U, Want),
           ( setenv('REASON_LIVE_URL', U),
             ( live:lv_local_url -> H = local ; H = other ),
             format(atom(L), 'the host of ~w', [U]), check(L, H, Want) )),
    unsetenv('REASON_LIVE_URL').

loose('{\'a\': True, \'b\': None}', json([a- @(true), b- @(null)])).
loose('{\'a\': true, \'b\': null}', json([a- @(true), b- @(null)])).
loose('{\'a\': 1e5}', json([a-100000.0])).
loose('{"a": "x, ]", "b": [1,],}', json([a-'x, ]', b-[1]])).
loose('Sure: {"a": "None of them, True", \'b\': False}', json([a-'None of them, True', b- @(false)])).
loose('{"ok": true, "x": null,}', json([ok- @(true), x- @(null)])).
%% a word in braces that is no JSON: no object, and no ball (3.1.0: a type error)
loose('I cannot do {this}.', failed).
loose('{a: 1}', failed).
loose('int main(void) { return 0; }', failed).

%% a local backend needs no key: the whole host is asked (3.1.0: a prefix was)
host('http://127.0.0.1:8081/v1/chat/completions', local).
host('http://localhost/v1', local).
host('http://[::1]:80/x', local).
host('http://127.0.0.1', local).
host('HTTP://LocalHost:8080/v1', local).
host('http://127.0.0.1.example.com/v1', other).
host('http://127.0.0.100:8080/v1', other).
host('http://localhost@example.com/v1', other).
host('http://localhost:80@example.com/v1', other).
host('http://[::1]@example.com/v1', other).
host('https://example.com/v1', other).

%% ---- concepts and topics ------------------------------------------------------------

kinds :-
    section('the kinds of concepts and topics'),
    fresh,
    reason_text('Alice owns a car. Acme employs Alice.', Terms),
    reason_concepts(Terms, C0),
    check('static', C0, [concept(car_1, individual, 2), concept(alice, name, 2), concept(car, class, 1),
                         concept(own, relation, 1), concept(employ, relation, 1), concept(acme, name, 1)]),
    reason_set_mode(live),
    assertz(reason_live_stub('kind it was given', 1,
        '{"kinds": [{"n": 1, "verdict": "right"}, {"n": 6, "verdict": "wrong", "kind": "individual"}]}')),
    reason_concepts(Terms, C1),
    check('a kind the model corrects is the concept\'s', C1,
          [concept(car_1, individual, 2), concept(alice, name, 2), concept(car, class, 1),
           concept(own, relation, 1), concept(employ, relation, 1), concept(acme, individual, 1)]),
    findall(N-K, reason_live_kind(N, K), Ks),
    check('saved as reason_live_kind/2', Ks, [acme-individual]),
    reason_set_mode(static),
    reason_topics(Terms, Tp),
    findall(S-K2, member(topic(S, K2, _), Tp), SKs),
    check('and reason_topics/2 reads it in static mode', SKs,
          [car_1-individual, alice-name, acme-individual]).

%% ---- an explanation -------------------------------------------------------------------

explanation :-
    section('an explanation'),
    fresh,
    reason_learn('Every baker sells a cake. Alice is a baker.'),
    reason_explanation(sell(alice, cake), E0),
    check('static', E0, 'Alice sells the cake because Alice is a baker.'),
    reason_set_mode(live),
    assertz(reason_live_stub('The explanation', 1,
        '{"verdict": "wrong", "verbs": [{"base": "sell", "third": "vends"}]}')),
    reason_explanation(sell(alice, cake), E1),
    check('a verb form the model gives is the one written', E1,
          'Alice vends the cake because Alice is a baker.'),
    findall(B-T, reason_live_third(B, T), BTs),
    check('saved as reason_live_third/2', BTs, [sell-vends]),
    reason_set_mode(static),
    reason_third(sell, T2),
    check('reason_third/2 reads it in static mode', T2, vends),
    retractall(sell(_, _)), retractall(baker(_)).

%% ---- the grammar alone, and no tagger (3.0.0) ------------------------------------

%% From 1.17.0 to 2.107.1 a network, the tagger, read a sentence that the
%% grammar refused. It is gone: the sentence is refused, or the model is
%% asked, and a rewrite the tagger left in a store is not read.
grammar_alone :-
    section('the grammar alone, and no tagger'),
    fresh,
    yes_no(reason_text('Well, Bob lives in Bristol.', _), R1),
    check('typed prose that the grammar refuses is refused', R1, no),
    assertz(reason_live_rewrite(text, 'Well, Bob lives in Bristol.', ['Bob lives_in Bristol.'])),
    reason_text('Alice owns a red car. Well, Bob lives in Bristol.', T2),
    check('a saved rewrite is read in the sentence''s place', T2,
          [car(car_1), red(car_1), own(alice, car_1), live_in(bob, bristol)]),
    yes_no(reason_grammar(reason_text('Well, Bob lives in Bristol.', _)), R3),
    check('reason_grammar/1 reads with the grammar alone', R3, no),
    reason_refused('Well, Bob lives in Bristol. Alice and Bob own a car.', F4),
    check('reason_refused/2 names what neither reads', F4, 'alice and bob own a car'),
    catch(( reason_text(f(x), _), E5 = none ), error(E5, _), true),
    check('a term that is no text raises the reader''s own error, rewrites saved or not', E5, type_error(text, f(x))),
    assertz(reason_live_verdict(text, 'Well, Bob lives in Bristol.', tagger, tagger)),
    yes_no(reason_text('Well, Bob lives in Bristol.', _), R6),
    check('a rewrite marked the tagger''s, from an old store, is not read', R6, no),
    reason_set_mode(live),
    assertz(reason_live_stub('lives in Bristol', 1,
        '{"sentences": [{"n": 1, "verdict": "wrong", "rewrite": ["Bob lives_in Rome."]}]}')),
    reason_text('Well, Bob lives in Bristol.', T7),
    check('live mode asks the model about the sentence', T7, [live_in(bob, rome)]),
    calls(C7),
    check('in one call', C7, 1),
    reason_set_mode(static),
    reason_text('Well, Bob lives in Bristol.', T8),
    check('and the model''s rewrite is the one read after that', T8, [live_in(bob, rome)]),
    fresh.

%% ---- a text said again in controlled English ---------------------------------------

restate :-
    section('a text said again'),
    fresh,
    reason_restate('Alice owns a car.  Bob sleeps.', S1),
    check('a text the grammar reads already is its own sentences', S1,
          ['Alice owns a car.', 'Bob sleeps.']),
    yes_no(reason_restate('Alice and Bob own a car.', _), R2),
    check('prose with nothing saved fails in static mode', R2, no),
    calls(C2),
    check('and no model is asked', C2, 0),
    reason_set_mode(live),
    assertz(reason_live_stub('Alice and Bob', 1,
        '{"sentences": ["Alice owns a car.", "Bob and Alice own a car."]}')),
    assertz(reason_live_stub('Alice and Bob', 2,
        '{"sentences": ["Alice owns a car.", "Bob owns a car"]}')),
    reason_restate('Alice and Bob own a car.', S3),
    check('live: a sentence the grammar does not read goes back once more', S3,
          ['Alice owns a car.', 'Bob owns a car.']),
    calls(C3),
    check('two rounds, two calls', C3, 2),
    findall(T-S, reason_live_restatement(T, S), Saved4),
    check('the restatement is saved under the text', Saved4,
          ['Alice and Bob own a car.'-['Alice owns a car.', 'Bob owns a car.']]),
    reason_restate("  Alice and Bob own a car. ", S5),
    calls(C5),
    check('the same text again, as a string with layout, asks nothing', C5-S5,
          2-['Alice owns a car.', 'Bob owns a car.']),
    reason_set_mode(static),
    reason_restate('Alice and Bob own a car.', S6),
    check('static mode reads what live mode saved', S6, ['Alice owns a car.', 'Bob owns a car.']),
    reason_restate('Alice owns a car.', [mode(live)], S7),
    calls(C7),
    check('a text that reads already asks no model in live mode', C7-S7, 2-['Alice owns a car.']),
    fresh,
    reason_set_mode(live),
    assertz(reason_live_stub('Carol and Dan', 1,
        '{"sentences": ["Carol owns a car.", "Dan and Carol own a car."]}')),
    reason_restate('Carol and Dan own a car.', S8),
    check('a round with no answer keeps what the round before read', S8, ['Carol owns a car.']),
    fresh,
    reason_set_mode(live),
    assertz(reason_live_stub('Carol and Dan', 1,
        '{"sentences": ["Carol owns a car.", "Dan and Carol own a car."]}')),
    assertz(reason_live_stub('Carol and Dan', 2,
        '{"sentences": ["Dan and Carol own a car."]}')),
    reason_restate('Carol and Dan own a car.', S8b),
    check('a later round that reads none keeps the best earlier round', S8b, ['Carol owns a car.']),
    Three = '{"sentences": ["Carol owns a car.", "Dan owns a car.", "Dan and Carol own a car."]}',
    Two = ['Carol owns a car.', 'Dan owns a car.'],
    forall(member(What8-Reply8, ['a later round whose one sentence reads keeps the two of the best round (3.1.0: the one)'-'{"sentences": ["Alice sleeps."]}',
                                 'a later reply with a word in braces keeps them too (3.1.0: the reader\'s error)'-'I cannot say {this} in other words.']),
           ( fresh, reason_set_mode(live),
             assertz(reason_live_stub('Carol and Dan', 1, Three)),
             assertz(reason_live_stub('Carol and Dan', 2, Reply8)),
             answer(reason_restate('Carol and Dan own a car. Alice sleeps.', S8c), S8c, G8c),
             findall(S, reason_live_restatement(_, S), Saved8),
             check(What8, G8c-Saved8, Two-[Two]) )),
    fresh,
    reason_set_mode(live),
    assertz(reason_live_stub('Carol and Dan', 1, '{"sentences": ["Carol owns a car.", "Dan and Carol own a car."]}')),
    assertz(reason_live_stub('Carol and Dan', 2, '{"sentences": ["Carol owns a bike."]}')),
    answer(reason_restate('Carol and Dan own a car.', S8d), S8d, G8d),
    check('of two rounds that read as many the later one is kept', G8d, ['Carol owns a bike.']),
    fresh,
    reason_set_mode(live),
    assertz(reason_live_stub('Carol and Dan', 1,
        '{"sentences": ["Dan and Carol own a car."]}')),
    assertz(reason_live_stub('Carol and Dan', 2,
        '{"sentences": ["Carol and Dan own a car."]}')),
    assertz(reason_live_stub('Carol and Dan', 3,
        '{"sentences": ["Carol owns a car."]}')),
    yes_no(reason_restate('Carol and Dan own a car.', _), R9b),
    calls(C9b),
    check('two rounds with nothing read stop asking', R9b-C9b, no-2),
    fresh,
    reason_set_mode(live),
    assertz(reason_live_stub('Carol and Dan', 1, '{"sentences": ["Dan and Carol own a car."]}')),
    yes_no(reason_restate('Carol and Dan own a car.', _), R9),
    findall(x, reason_live_restatement(_, _), Saved9),
    check('nothing read is no restatement, and nothing is saved', R9-Saved9, no-[]),
    fresh,
    reason_set_mode(live),
    assertz(reason_live_stub('Carol and Dan', 1, 'No.')),
    yes_no(reason_restate('Carol and Dan own a car.', _), R10),
    check('a reply that is no answer fails', R10, no),
    fresh.

%% ---- a typology sentence the grammar does not read (since 1.180.0) -------------

typology_live :-
    section('a typology sentence the grammar does not read'),
    fresh,
    typology_load(english),
    S1 = 'The brush provided a covert for game.',
    IR1 = clause(provide, past, pos, np(brush, sg, def, []), np(covert, sg, indef, []), [pp(for, np(game, sg, mass, []))]),
    yes_no(typology_read(english, S1, _), R0),
    check('static mode reads nothing of it', R0, no),
    calls(C0),
    check('and asks nothing', C0, 0),
    reason_set_mode(live),
    assertz(reason_live_stub('The brush provided', typology,
        '{"sentences": [{"n": 1, "rows": [], "ir": "clause(provide,past,pos,np(brush,sg,def,[]),np(covert,sg,indef,[]),[pp(for,np(game,sg,mass,[]))])", "cocolog": ""}]}')),
    ( typology_read(english, S1, G1) -> true ; G1 = none ),
    check('live mode keeps the model\'s IR, which the typology writes back', G1, IR1),
    ( logic_read(english, S1, U1), cocolog_write(U1, K1) -> true ; K1 = none ),
    check('and level 2 has a Cocolog for it', K1, 'covert(a(covert)).\npast(for(provide(the(brush), a(covert)), game)).\n'),
    ( typology_read(english, S1, _) -> true ; true ),
    calls(C1),
    check('the sentence is asked once', C1, 1),
    findall(W1, reason_live_asked(english, S1, W1), Ws1),
    check('the answer saved, with the IR and the Cocolog written back',
          Ws1, [live(model, logic, 'The brush provided a covert for game.', 'The brush provided a covert for game.')]),
    S2 = 'Quokkas are transmitters of plant diseases.',
    assertz(reason_live_stub('Quokkas are', typology,
        '{"sentences": [{"n": 1, "rows": [{"kind": "noun", "word": "quokka", "plural": "quokkas", "animacy": "animate"}, {"kind": "noun", "word": "plant", "plural": "plants"}], "ir": "", "cocolog": ""}]}')),
    ( typology_read(english, S2, G2) -> true ; G2 = none ),
    check('a row the model gives a word no table has makes the grammar read the sentence',
          G2, copula(present, pos, np(quokka, pl, indef, []), of(np(disease, pl, indef, [n(plant)]), np(transmitter, pl, indef, [])))),
    findall(Row, reason_live_row(english, Row), Rows),
    check('the row saved, and none for a word a table has', Rows, [ty_noun_in(english, quokka, none, animate, quokka, regular)]),
    findall(F2, reason_live_asked(english, S2, live(F2, _, _, _)), Fs2),
    check('the IR is the grammar\'s, with the row', Fs2, [rows]),
    %% 1.183.0: THE PATH IS THE TEXT, THE IR, THE COCOLOG. A sentence the
    %% grammar reads is not sent, and where level 2 has no form for its IR
    %% it has no Cocolog; a Cocolog the model wrote is a reference only.
    S3 = 'Force equals mass times acceleration.',
    assertz(reason_live_stub('Force equals', typology,
        '{"sentences": [{"n": 1, "rows": [], "ir": "", "cocolog": "equal(force, mass_times_acceleration)."}]}')),
    calls(C30),
    ( logic_read(english, S3, U3), cocolog_write(U3, K3) -> true ; K3 = none ),
    calls(C31),
    check('where level 2 has no form for the grammar\'s IR, there is no Cocolog, and the model is not asked',
          K3-C31, none-C30),
    findall(W3, reason_live_asked(english, S3, W3), Ws3),
    check('and nothing is saved', Ws3, []),
    S6 = 'Mum\'s the word.',
    assertz(reason_live_stub('Mum\'s the', typology,
        '{"sentences": [{"n": 1, "rows": [], "ir": "", "cocolog": "word(mum)."}]}')),
    ( typology_read(english, S6, _) -> true ; true ),
    findall(W6, reason_live_asked(english, S6, W6), Ws6),
    check('a sentence with no IR whose Cocolog the model wrote has no Cocolog', Ws6, [live(none, none, '', '')]),
    yes_no(logic_read(english, S6, _), R61),
    check('logic_read/3 gives none for it', R61, no),
    ( logic_reference(english, S6, U62), cocolog_write(U62, K62) -> true ; K62 = none ),
    check('the model\'s Cocolog is kept once, a reference: what level 2 should make of it', K62, 'word(mum).\n'),
    findall(X63, reason_live_code(english, S6, X63), Xs63),
    check('once', Xs63, ['word(mum).']),
    S5 = 'The judges all wigged and robed.',
    assertz(reason_live_stub('leaves out: robed', typology,
        '{"sentences": [{"n": 1, "rows": [], "ir": "", "cocolog": "", "rewrite": "The judges were wigged and robed."}]}')),
    assertz(reason_live_stub('The judges all wigged', typology,
        '{"sentences": [{"n": 1, "rows": [], "ir": "", "cocolog": "", "rewrite": "The judges were wigged."}]}')),
    calls(C50),
    ( typology_read(english, S5, G5) -> true ; G5 = none ),
    calls(C51), C5d is C51 - C50,
    check('a rewrite that leaves a word out is sent back with the word, and the second round\'s is kept', C5d, 2),
    check('its IR the grammar\'s reading of the rewrite', G5, copula(past, pos, np(judge, pl, def, []), adj([wigged, robed]))),
    findall(W5, reason_live_asked(english, S5, W5), Ws5),
    check('and its Cocolog level 2\'s', Ws5, [live(rewrite, logic, 'The judges were wigged and robed.', 'The judges were wigged. The judges were robed.')]),
    S4 = 'The twigs hereof are physic.',
    assertz(reason_live_stub('The twigs hereof', typology,
        '{"sentences": [{"n": 1, "rows": [], "ir": "phrase(np(zzqqx,sg,def,[]))", "cocolog": "zzqq(twig)."}]}')),
    yes_no(typology_read(english, S4, _), R4),
    check('an IR the typology cannot write is refused', R4, no),
    findall(W4, reason_live_asked(english, S4, W4), Ws4),
    check('and a Cocolog said back only as a general sentence too, the answer saved as none', Ws4, [live(none, none, '', '')]),
    calls(C4), yes_no(typology_read(english, S4, _), _), calls(C5),
    check('and not asked again', C5, C4),
    reason_set_mode(static),
    retractall(reason_live_stub(_, _, _)),
    yes_no(typology_read(english, S1, _), R5),
    check('static mode reads the saved IR', R5, yes),
    yes_no(( logic_read(english, S6, _) ), R6),
    check('and no Cocolog of the model\'s', R6, no),
    %% 1.186.0: a saved IR is asked before the grammar, alone
    S7 = 'The dog barks.',
    findall(G71, typology_read(english, S7, G71), Gs71),
    check('the grammar reads a sentence with no saved IR', Gs71, [clause(bark, present, pos, np(dog, sg, def, []), none)]),
    assertz(reason_live_ir(english, S7, phrase(np(dog, sg, def, [])))),
    findall(G72, typology_read(english, ' The dog barks.\n', G72), Gs72),
    check('a saved IR is asked first, and alone, the text trimmed', Gs72, [phrase(np(dog, sg, def, []))]),
    retract(reason_live_ir(english, S7, _)),
    with_local_clauses(( ty_unexpand(english), forall(reason_live_row(english, Rw), ignore(retract(Rw))) )),
    typology_load(english),
    yes_no(typology_read(english, S2, _), R7),
    check('typology_load/1 adds the rows saved', R7, yes),
    reason_live_forget,
    typology_load(english),
    yes_no(typology_read(english, S1, _), R8),
    check('forgetting takes the IR back', R8, no),
    yes_no(typology_read(english, S2, _), R9),
    check('and the row', R9, no).

%% 1.190.0: an IR a reader of meaning refused (reason_live_refused/4) is
%% no reading of the grammar's, the item asked again says so, the model's
%% same IR is refused again, and another one is kept.
typology_refused :-
    section('an IR a reader of meaning refused'),
    fresh,
    typology_load(english),
    S = 'The dog barks.',
    IR0 = clause(bark, present, pos, np(dog, sg, def, []), none),
    assertz(reason_live_refused(english, S, IR0, 'a test reason')),
    yes_no(typology_read(english, S, _), R1),
    check('the grammar\'s one reading, refused, is no reading', R1, no),
    lv_ty_static(english, S, IR1),
    check('nor the reading a batch shows the model', IR1, none),
    lv_ty_item_text(item(1, S, none, none, [], []), Line),
    yes_no(sub_atom(Line, _, _, _, 'A reader of meaning refused the IR clause(bark,present,pos,np(dog,sg,def,[]),none): a test reason'), R2),
    check('the item says what was refused, and why', R2, yes),
    reason_set_mode(live),
    assertz(reason_live_stub('refused this IR', typology,
        '{"sentences": [{"n": 1, "rows": [], "ir": "clause(bark,present,pos,np(dog,sg,def,[]),none,[adv(loudly)])", "cocolog": ""}]}')),
    assertz(reason_live_stub('The dog barks', typology,
        '{"sentences": [{"n": 1, "rows": [], "ir": "clause(bark,present,pos,np(dog,sg,def,[]),none)", "cocolog": ""}]}')),
    calls(C0),
    reason_live_typology(english, [S]),
    calls(C1), DC is C1 - C0,
    check('the same IR given back is refused, and the line asked a second round', DC, 2),
    findall(I3, reason_live_ir(english, S, I3), Is3),
    check('the second round\'s IR is kept', Is3, [clause(bark, present, pos, np(dog, sg, def, []), none, [adv(loudly)])]),
    reason_set_mode(static),
    reason_live_forget,
    findall(R4, reason_live_refused(english, S, R4, _), Rs4),
    check('forgetting takes the refusal back', Rs4, []),
    yes_no(typology_read(english, S, _), R5),
    check('and the grammar reads the line again', R5, yes),
    %% a second round that answers in prose with a word in braces: the line
    %% stays noted as asked
    fresh,
    S6 = 'Zorblat quaffles the frimbulous wug.',
    assertz(reason_live_stub('asked again', typology, 'I cannot give {that} sentence an IR.')),
    assertz(reason_live_stub('The sentences', typology, '{"sentences": [{"n": 1, "rows": [], "ir": "", "cocolog": "", "rewrite": ""}]}')),
    calls(C6),
    ( catch(reason_live_typology(english, [S6]), E6, true) -> true ; true ),
    ( var(E6) -> K6 = none ; K6 = E6 ),
    calls(C7), DC7 is C7 - C6,
    findall(X6, reason_live_asked(english, X6, _), Xs6),
    check('a second round in prose ends nothing, and the line is not asked a third time', K6-DC7-Xs6, none-2-[S6]),
    fresh.

%% the other templates: a noun's gender, a verb's forms a row each, the
%% capital of a German noun, a meaning of a closed class refused
typology_other :-
    section('a sentence of another template the grammar does not read'),
    fresh,
    typology_load(spanish),
    reason_set_mode(live),
    S1 = 'El dron sobrevoló el invernadero.',
    assertz(reason_live_stub('El dron sobrevol', typology,
      '{"sentences": [{"n": 1, "rows": [{"kind": "noun", "word": "dron", "plural": "drones", "gender": "m", "meaning": "drone"}, {"kind": "noun", "word": "invernadero", "plural": "invernaderos", "gender": "m", "meaning": "greenhouse"}, {"kind": "verb", "meaning": "overfly", "forms": [{"tense": "past", "person": "sg", "form": "sobrevoló"}, {"tense": "past", "person": "pl", "form": "sobrevolaron"}], "participle": "sobrevolado"}, {"kind": "adverb", "word": "sobrevoló", "meaning": "over"}], "ir": "", "cocolog": ""}]}')),
    ( typology_read(spanish, S1, G1) -> true ; G1 = none ),
    check('Spanish: the rows the model gives make the grammar read it',
          G1, clause(overfly, past, pos, np(drone, sg, def, []), np(greenhouse, sg, def, []))),
    ( logic_read(spanish, S1, U1), cocolog_write(U1, K1) -> true ; K1 = none ),
    check('and level 2 has its Cocolog', K1, 'past(overfly(the(drone), the(greenhouse))).\n'),
    findall(R1, reason_live_row(spanish, R1), Rs1),
    check('a noun with its gender, each form of a verb a row, and no adverb meaning a preposition',
          Rs1, [ty_noun(spanish, drone, m, unknown, dron, drones),
                ty_noun(spanish, greenhouse, m, unknown, invernadero, invernaderos),
                ty_verb(spanish, overfly, past, sg, pos, ['sobrevoló']),
                ty_verb(spanish, overfly, past, pl, pos, [sobrevolaron]),
                ty_participle(spanish, overfly, sobrevolado)]),
    typology_load(german),
    S2 = 'Die Bienen bestäuben die Mandelbäume.',
    assertz(reason_live_stub('Die Bienen', typology,
      '{"sentences": [{"n": 1, "rows": [{"kind": "noun", "word": "Biene", "plural": "Bienen", "gender": "f", "meaning": "bee"}, {"kind": "noun", "word": "Mandelbaum", "plural": "Mandelbäume", "gender": "m", "meaning": "almond tree"}, {"kind": "noun", "word": "Gewächs", "plural": "Gewächse", "meaning": "plant"}, {"kind": "verb", "meaning": "pollinate", "forms": [{"tense": "present", "person": "pl", "form": "bestäuben"}, {"tense": "present", "person": "sg", "form": "bestäubt"}], "participle": "bestäubt"}], "ir": "", "cocolog": ""}]}')),
    ( typology_read(german, S2, G2) -> true ; G2 = none ),
    check('German: a noun with a capital is a noun no table has, not a name',
          G2, clause(pollinate, present, pos, np(bee, pl, def, []), np(almond_tree, pl, def, []))),
    findall(N2, reason_live_row(german, ty_noun(german, N2, _, _, _, _)), Ns2),
    check('a meaning of two words joined by _, and no noun with no gender', Ns2, [bee, almond_tree]),
    reason_live_forget,
    typology_load(spanish),
    typology_load(german).

%% THE SAVED ROWS OUTLIVE THE PROCESS THAT SAVED THEM: three processes over
%% one store, each loading the template and saving a row; through the first
%% cut of 1.180.0 the load read the stored rows with the store muted, and
%% each process's write kept its own row alone
rows_kept :-
    section('rows saved by several processes over one store'),
    scratch(Dir),
    atomic_list_concat([Dir, '/rows.pl'], F),
    atomic_list_concat([Dir, '/kb'], KB),
    setup_call_cleanup(open(F, write, S),
        format(S, "~w~n~w~n~w~n~w~n",
               [':- use_module(library(reasoning/reason)).',
                ':- use_module(library(reasoning/typology)).',
                'main :- current_prolog_flag(argv, [_, N]), typology_load(german), atom_concat(w, N, W), assertz(reason_live_row(german, ty_adverb(german, W, W))),',
                '    aggregate_all(count, reason_live_row(german, _), C), format("rows ~d~n", [C]).']),
        close(S)),
    findall(O, ( member(N, ['1', '2', '3']),
                 atomic_list_concat(['--embed ', KB, ' -s ', F, ' -- ', N], Args),
                 cocolog_out(Args, Cs), atom_codes(O0, Cs),
                 ( sub_atom(O0, B, _, _, 'rows ') -> sub_atom(O0, B, 6, _, O) ; O = O0 ) ), Os),
    (   no_embedded_store(Os)
    ->  format("     SKIP: this Cocolog has no embedded store (it was built with EMBED=0)~n")
    ;   check('each process sees the rows of those before it', Os, ['rows 1', 'rows 2', 'rows 3'])
    ).

no_embedded_store([O|_]) :- atom(O), sub_atom(O, _, _, _, 'carries no embedded engine'), !.

%% since 1.181.0: a text of several sentences, no negation added, the part
%% of an IR no rule writes, and the grammar as the model's tools
typology_tools :-
    section('the grammar as the model\'s tools'),
    fresh,
    typology_load(english),
    W1 = copula(past, pos, np(judge, pl, def, []), adj([wigged])),
    R1 = copula(past, pos, np(judge, pl, def, []), adj([robed])),
    ( typology_write(english, text([W1, R1]), T1) -> true ; T1 = none ),
    check('a text of several sentences is written sentence by sentence', T1, 'The judges were wigged. The judges were robed.'),
    ( logic_from_ir(text([W1, R1]), U1), cocolog_write(U1, C1) -> true ; C1 = none ),
    check('and level 2 has its sentences\' items', C1, 'past(wigged(the(pl(judge)))).\npast(robed(the(pl(judge)))).\n'),
    lv_ty_logic_added('He had so obtusely expected to find her alone.', 'He did not find her alone.', A2),
    yes_no(A2 \== ok, R2),
    check('a text said back with a negation the sentence has not is refused', R2, yes),
    lv_ty_write_why(english, phrase(np(zzqqx, sg, def, [])), W3),
    yes_no(sub_atom(W3, _, _, _, 'no noun row has the meaning zzqqx'), R3),
    check('an IR that does not write is refused with the part no rule writes', R3, yes),
    reason_set_mode(live),
    S4 = 'The judges all wigged and robed.',
    assertz(reason_live_tools_stub('The judges all', 1, '[{"type":"tool_use","id":"t1","name":"read","input":{"sentence":"The judges were wigged and robed."}}]')),
    assertz(reason_live_tools_stub('The judges all', 2, '[{"type":"tool_use","id":"t2","name":"write","input":{"ir":"phrase(np(zzqqx,sg,def,[]))"}}]')),
    assertz(reason_live_tools_stub('The judges all', 3, '[{"type":"tool_use","id":"t3","name":"answer","input":{"ir":"","rewrite":"The judges were wigged. The judges were robed.","cocolog":""}}]')),
    reason_live_typology_tools(english, S4, O4),
    check('the model reads with the grammar as its tools, and the third call\'s answer is taken',
          O4, live(rewrite, logic, 'The judges were wigged and the judges were robed.', 'The judges were wigged. The judges were robed.')),
    calls(C4),
    check('three calls', C4, 3),
    findall(X4, reason_live_ir(english, S4, X4), Xs4),
    check('its IR saved', Xs4, [and([W1, R1])]),
    %% 1.186.0: a row the check refuses goes with the forms it made
    S9 = 'The candidate sent out three large mailings.',
    assertz(reason_live_tools_stub('The candidate sent', 1, '[{"type":"tool_use","id":"t1","name":"rows","input":{"rows":[{"kind":"noun","word":"mailing","plural":"mailings","animacy":"inanimate"}]}}]')),
    assertz(reason_live_tools_stub('The candidate sent', 2, '[{"type":"tool_use","id":"t2","name":"answer","input":{"ir":"","rewrite":"","cocolog":""}}]')),
    reason_live_typology_tools(english, S9, O9),
    check('a row refused (it makes a read sentence read otherwise) reads nothing: the answer is none, not the grammar\'s with rows',
          O9, live(none, none, '', '')),
    findall(R9, ( reason_live_row(english, R9), arg(2, R9, mailing) ), Rs9),
    check('and no row of it is kept', Rs9, []),
    reason_set_mode(static),
    yes_no(typology_read(english, S9, _), R9b),
    check('and its forms are gone with it: the sentence reads nothing', R9b, no),
    %% 1.187.0: the numbers and the nouns are the sentence's
    lv_ty_ir_kept(english, 'Four times three equals twelve.', 'Four times equal twelve eggs.',
                  clause(equal, present, pos, np(time, pl, four, []), np(egg, pl, twelve, [])), W10),
    check('an IR that leaves out a number is refused, naming it', W10, '"Four times equal twelve eggs." leaves out the numbers: three.'),
    lv_ty_ir_kept(english, 'Four times three equals twelve.', 'Four times three equal twelve eggs.',
                  clause(equal, present, pos, np(time, pl, four, []), np(egg, pl, twelve, [])), W11),
    check('one that adds a noun is refused, naming it', W11, 'Your IR has nouns the sentence has not: egg. Use the sentence\'s own nouns.'),
    lv_ty_ir_kept(english, 'The boss hired three men.', 'The boss hired four men.',
                  clause(hire, past, pos, np(boss, sg, def, []), np(man, pl, four, [])), W12),
    yes_no(sub_atom(W12, _, _, _, 'leaves out the numbers: three'), R12),
    check('and one that says another number', R12, yes),
    lv_ty_ir_kept(english, 'They took vows of poverty.', 'They took vows of poverty.',
                  clause(take, past, pos, pron(3, pl, _), of(np(poverty, sg, mass, []), np(vow, pl, indef, []))), W13),
    check('a noun of the sentence in its plural, or of a few more letters than its word, is the sentence\'s', W13, ok),
    lv_ty_ir_kept(english, 'He took along a dozen tapes.', 'He took along twelve tapes and something.',
                  clause(take_along, past, pos, pron(3, sg, m), np(tape, pl, twelve, [])), W14),
    check('a dozen is twelve', W14, ok),
    retractall(reason_live_tools_stub(_, _, _)),
    reason_live_forget,
    typology_load(english).

%% ---- the replies kept --------------------------------------------------------------

%% 1.182.0: each reply of the API is kept in a file named by the SHA-256 of
%% its request, and the same request again is answered from it, with no
%% call. The URL here answers nothing: a request the cache does not answer
%% would fail.
api_cache :-
    section('the replies kept, keyed by the request'),
    fresh,
    scratch(Dir),
    setenv('REASON_API_CACHE', Dir),
    Url = 'http://127.0.0.1:9/v1/messages',
    Body = json([model-m, max_tokens-10, messages-[json([role-user, content-'Is a kept reply a call?'])]]),
    json_codes(Body, Codes),
    ( reason_api_cache_file(Url, Codes, File) -> true ; File = none ),
    yes_no(( atom(File), atom_concat(Dir, Rest, File), sub_atom(Rest, _, 5, 0, '.json') ), R1),
    check('a request names a file of the cache directory', R1, yes),
    atom_codes('{"content":[{"type":"text","text":"kept"}],"usage":{"input_tokens":5,"output_tokens":7}}', Resp),
    reason_api_cache_put(File, Resp),
    yes_no(exists_file(File), R2),
    check('a reply is written to its file', R2, yes),
    ( lv_post(anthropic, Url, k, Body, J), lv_reply_text(anthropic, J, T3) -> true ; T3 = none ),
    check('the same request is answered from its file, with no call', T3, kept),
    reason_live_stats(St), memberchk(cache_hits-H4, St), memberchk(prompt_tokens-P4, St),
    check('counted as a hit, and no tokens', H4-P4, 1-0),
    Body5 = json([model-m, max_tokens-10, messages-[json([role-user, content-'Is a kept reply a call? '])]]),
    json_codes(Body5, Codes5),
    ( reason_api_cache_file(Url, Codes5, File5) -> true ; File5 = none ),
    yes_no(( atom(File5), File5 \== File ), R5),
    check('another request, another file', R5, yes),
    ( reason_api_cache_file('http://127.0.0.1:9/v2/messages', Codes, File6) -> true ; File6 = none ),
    yes_no(( atom(File6), File6 \== File ), R6),
    check('another URL, another file', R6, yes),
    %% a request of 64 KB or more; the file is its text's SHA-256, whichever
    %% road made it
    numlist(1, 70000, Ns9), findall(0'a, member(_, Ns9), Codes9),
    ( reason_api_cache_file(Url, Codes9, File9) -> true ; File9 = none ),
    atom_codes(Url, UCs9), append(UCs9, [10|Codes9], Text9),
    atom_concat(Dir, '/text', TFile9), write_file_from_codes(TFile9, Text9),
    sha_file(sha256, TFile9, Hex9), sub_atom(Hex9, 0, 2, _, XX9),
    atomic_list_concat([Dir, '/', XX9, '/', Hex9, '.json'], Want9),
    yes_no(File9 == Want9, R9),
    check('a request of 70,000 characters has its file too', R9, yes),
    reason_api_cache_put(File9, Resp),
    ( reason_api_cache_file(Url, Codes9, File9b), reason_api_cache_get(File9b, Got9), Got9 == Resp -> R9b = kept ; R9b = none ),
    check('and its reply is kept', R9b, kept),
    setenv('REASON_API_CACHE', off),
    yes_no(\+ reason_api_cache_file(Url, Codes, _), R7),
    check('REASON_API_CACHE=off keeps none', R7, yes),
    unsetenv('REASON_API_CACHE'),
    rv_home(Home),
    atom_concat(Home, '/cache/', Pre),
    ( reason_api_cache_file(Url, Codes, File8) -> true ; File8 = none ),
    yes_no(( atom(File8), sub_atom(File8, 0, _, _, Pre) ), R8),
    check('by default the files are under cache/ beside reason.pl, in the tree', R8, yes),
    fresh,
    api_cache_served.

%% A request the files do not have goes to the API once, and its reply is
%% kept: the API here is a server of one request, so the same request
%% again can only be answered from the file.
api_cache_served :-
    scratch(Dir),
    setenv('REASON_API_CACHE', Dir),
    atomic_list_concat([Dir, '/server.pl'], Srv),
    Reply = '{"content":[{"type":"text","text":"from the server"}],"usage":{"input_tokens":3,"output_tokens":4}}',
    setup_call_cleanup(open(Srv, write, S),
        ( format(S, "~q.~n", [(:- use_module(library(httpd)))]),
          format(S, "~q.~n", [httpd_page('/v1/messages', _, reply(200, [], Reply))]),
          format(S, "~w~n", ['main :- current_prolog_flag(argv, [_, P]), atom_number(P, Port), httpd_serve(Port, [], 1).']) ),
        close(S)),
    Port is 30000 + random(30000),
    cocolog(C),
    sh_join(['timeout 25 ', C, ' -s ', Srv, ' -- ', Port, ' >/dev/null 2>&1'], Cmd),
    spawn(Cmd, Pid),
    sh_join(['lsof -iTCP:', Port, ' -sTCP:LISTEN >/dev/null 2>&1'], Listening),
    ( proc_until(sh_exit(Listening, 0), 8000, 100) -> true ; true ),
    format(atom(Url), 'http://127.0.0.1:~d/v1/messages', [Port]),
    Body = json([model-m, max_tokens-10, messages-[json([role-user, content-'Asked once?'])]]),
    ( lv_post(anthropic, Url, k, Body, J1), lv_reply_text(anthropic, J1, T1) -> true ; T1 = none ),
    check('a request the files do not have is asked, and answered', T1, 'from the server'),
    ( proc_wait(Pid, 10000, _) -> true ; proc_stop(Pid) ),
    ( lv_post(anthropic, Url, k, Body, J2), lv_reply_text(anthropic, J2, T2) -> true ; T2 = none ),
    check('asked again, it is answered from its file: the server has gone', T2, 'from the server'),
    reason_live_stats(St), memberchk(cache_hits-H3, St), memberchk(prompt_tokens-P3, St),
    check('one hit, and the tokens of the one call', H3-P3, 1-3),
    unsetenv('REASON_API_CACHE'),
    nb_setval('$reason_live_rest', 0),
    fresh.

%% 3.2.0: the other API's stream: its events name their kind, the text comes in
%% pieces, the counts come in the first event and in the last but one.
anthropic_stream :-
    Start = 'event: message_start\ndata: {"type":"message_start","message":{"type":"message","role":"assistant","content":[],"usage":{"input_tokens":12,"cache_read_input_tokens":5,"cache_creation_input_tokens":7,"output_tokens":1}}}\n',
    Text = 'event: content_block_start\ndata: {"type":"content_block_start","index":1,"content_block":{"type":"text","text":""}}\n\nevent: content_block_delta\ndata: {"type":"content_block_delta","index":0,"delta":{"type":"thinking_delta","thinking":"hm"}}\n\ndata: {"type":"ping"}\n\ndata: {"type":"content_block_delta","index":1,"delta":{"type":"text_delta","text":"one\\n"}}\n\ndata: {"type":"content_block_delta","index":1,"delta":{"type":"text_delta","text":"\u00e9 two"}}\n',
    End = 'event: message_delta\ndata: {"type":"message_delta","delta":{"stop_reason":"max_tokens"},"usage":{"output_tokens":42}}\n\nevent: message_stop\ndata: {"type":"message_stop"}\n',
    Busy = 'event: error\ndata: {"type":"error","error":{"type":"overloaded_error","message":"Overloaded"}}\n',
    atomic_list_concat([Start, Text, End], '\n', Whole), atom_codes(Whole, WCs),
    lv_body_said(yes, WCs, 200, E1, S1, _, B1), lv_reply_json(yes, WCs, J1, Kept), lv_reply_text(anthropic, J1, T1), lv_stop_reason(J1, Stop1),
    ( var(E1) -> E1s = none ; E1s = E1 ),
    check('a stream of the other API is one reply', E1s-S1-T1-Stop1, none-200-'one\n\u00e9 two'-max_tokens),
    ( lv_reply_json(no, Kept, J1b, _) -> true ; J1b = none ), check('and is kept as one', J1b, J1),
    reason_live_stats_reset, lv_usage(anthropic, J1), reason_live_stats(St1),
    findall(N, ( member(K, [prompt_tokens, completion_tokens, cache_read_tokens, cache_write_tokens]), memberchk(K-N, St1) ), Ns1),
    check('with the counts of its last event', Ns1, [12, 42, 5, 7]),
    atomic_list_concat([Start, Text], '\n', Half), atom_codes(Half, HCs), lv_body_said(yes, HCs, 200, E2, S2, _, B2),
    check('one that breaks off is a call that failed on the way', E2-S2, stream_cut-200),
    atomic_list_concat([Start, Text, Busy], '\n', Broken), atom_codes(Broken, BCs), lv_body_said(yes, BCs, 200, _, S3, _, B3), ( lv_retry_due(_, S3) -> Due3 = yes ; Due3 = no ),
    check('one that breaks off with an error has the status of its kind', S3-Due3, 529-yes),
    check('both can have been billed', [B1, B2, B3], [no, yes, yes]),
    nb_setval('$reason_live_asked_max', 1000), reason_live_stats_reset, get_time(T4), Long is T4 - 60, Short is T4 - 0.5,
    atom_codes('a request of thirty characters', Sent), lv_lost(Long, Sent), reason_live_stats(St4), memberchk(lost_tokens-L4, St4), lv_lost(Short, Sent), reason_live_stats(St5), memberchk(lost_tokens-L5, St5), memberchk(lost_requests-R5, St5), memberchk(lost_prompt_tokens-P5, St5), D5 is L5 - L4,
    ( D5 >= 300, D5 < 400 -> Near = yes ; Near = D5 ), check('a broken request counts with a high estimate of its reply, and of what was sent', [L4, Near, R5, P5], [1000, yes, 2, 30]),
    reason_live_budget(3000), nb_setval('$reason_live_inest', 100), ( lv_retry_afforded -> A6 = yes ; A6 = no ), reason_live_budget(2000), ( lv_retry_afforded -> A7 = yes ; A7 = no ), reason_live_budget(none), ( lv_retry_afforded -> A8 = yes ; A8 = no ),
    check('and is asked again where the budget has room for another such one', [A6, A7, A8], [yes, no, yes]),
    setenv('REASON_LIVE_STREAM', yes), lv_body(anthropic, 'https://example.invalid/v1/messages', m, 10, sys, user, json(P9)), unsetenv('REASON_LIVE_STREAM'), ( memberchk(stream-S9, P9) -> true ; S9 = none ),
    lv_body(anthropic, 'https://example.invalid/v1/messages', m, 10, sys, user, json(P10)), ( memberchk(stream-_, P10) -> S10 = asked ; S10 = none ),
    check('it is asked for where REASON_LIVE_STREAM says so', S9-S10, @(true)-none),
    reason_live_stats_reset.

%% 1.191.0: a host of the OpenAI API's form (the owner's, 2026-12-05): its
%% reply streamed and made one, a busy host asked again, the cost it says
%% counted, the effort sent as reasoning_effort.
api_host :-
    section('a host: a stream made one reply, its cost, a busy host asked again, the effort'),
    fresh,
    host_sse(Lines),
    atomic_list_concat(Lines, '\n', SSE), atom_codes(SSE, Codes),
    ( lv_sse_done(Codes) -> B1 = yes ; B1 = no ),
    check('a stream that ends with [DONE] is whole', B1, yes),
    length(Cut, 120), append(Cut, _, Codes),
    ( lv_sse_done(Cut) -> B2 = yes ; B2 = no ),
    check('one cut on the way is not', B2, no),
    ( lv_sse_json(Codes, J3), lv_reply_text(openai, J3, T3) -> true ; T3 = none ),
    check('its text is its pieces joined, the reasoning left out', T3, '{"wrong": []}'),
    lv_reply_json(yes, Codes, J4, Kept4),
    ( lv_reply_json(no, Kept4, J4b, _) -> true ; J4b = none ),
    check('what the cache keeps is that one reply, which reads back the same', J4b, J4),
    reason_live_stats_reset,
    lv_usage(openai, J4),
    reason_live_stats(St5), memberchk(prompt_tokens-P5, St5), memberchk(cost_nanodollars-C5, St5),
    check('its usage is counted, and the cost the host says', P5-C5, 10-2000),
    findall(S6, ( member(S6, [200, 400, 408, 429, 500, 503]), lv_retry_due(_, S6) ), Due6),
    check('a busy host is asked again, a refusal is not', Due6, [408, 429, 500, 503]),
    ( lv_retry_due(timeout, none) -> B7 = yes ; B7 = no ),
    check('nor is a call that failed on the way left', B7, yes),
    anthropic_stream,
    setenv('REASON_LIVE_EFFORT', max), setenv('REASON_LIVE_STREAM', yes),
    lv_body(openai, 'https://example.invalid/v1/chat/completions', m, 10, sys, user, json(P8)),
    unsetenv('REASON_LIVE_EFFORT'), unsetenv('REASON_LIVE_STREAM'),
    ( memberchk(reasoning_effort-E8, P8) -> true ; E8 = none ),
    ( memberchk(stream-St8, P8) -> true ; St8 = none ),
    check('the effort is reasoning_effort, and the stream is asked for', E8-St8, max- @(true)),
    lv_body(openai, 'https://example.invalid/v1/chat/completions', m, 10, sys, user, json(P9)),
    ( memberchk(reasoning_effort-E9, P9) -> true ; E9 = none ),
    ( memberchk(stream-_, P9) -> S9 = yes ; S9 = no ),
    check('with neither set, reasoning_effort is low and no stream is asked for', E9-S9, low-no),
    sent_efforts(Es9),
    check('the effort is low at the other API too, and in a conversation with tools', Es9, [low, low]),
    setenv('REASON_LIVE_EFFORT', none), sent_efforts(Ns9), unsetenv('REASON_LIVE_EFFORT'),
    check('none sends no field', Ns9, [unsent, unsent]),
    %% a server on this machine that wants a key gets the one that is set
    setenv('REASON_LIVE_URL', 'http://127.0.0.1:4000/v1/chat/completions'),
    findall(K, ( member(Api-Var, [openai-'a-key-of-the-user', openai-'', local-'a-key-of-the-user']),
                 setenv('REASON_LIVE_API', Api), setenv('OPENAI_API_KEY', Var),
                 ( lv_key(K) -> true ; K = none ) ), Keys),
    forall(member(V, ['REASON_LIVE_URL', 'REASON_LIVE_API', 'OPENAI_API_KEY']), unsetenv(V)),
    check('a loopback host gets the key that is set, and the local profile none', Keys, ['a-key-of-the-user', local, local]),
    lv_json('Here: {\'a\': [1, 2,], \'b\': True, \'c\': None} done', J10),
    findall(J11, ( member(T11, ['```json\n{"a": "x}", "b": {"c": 1}}\n```\nDone {x}.', 'Of {x}: {"a": 2}', '{"a": 1} or {"a": 2}', 'no {x} and no {y}']),
                   ( lv_json(T11, J11) -> true ; J11 = none ) ), Js11),
    check('3.1.0: the one object of a text with other braces is read, and of two none', Js11,
          [json([a-'x}', b-json([c-1])]), json([a-2]), none, none]),
    check('a model''s Python-like JSON is read', J10,
          json([a-[1,2], b- @(true), c- @(null)])),
    fresh.

host_sse([': ping', '',
          'data: {"choices":[{"index":0,"delta":{"role":"assistant","content":""},"finish_reason":null}]}', '',
          'data: {"choices":[{"index":0,"delta":{"reasoning":"one line, read it"},"finish_reason":null}]}', '',
          'data: {"choices":[{"index":0,"delta":{"content":"{\\"wrong\\": "},"finish_reason":null}]}', '',
          'data: {"choices":[{"index":0,"delta":{"content":"[]}"},"finish_reason":"stop"}]}', '',
          'data: {"choices":[],"usage":{"prompt_tokens":10,"completion_tokens":5,"cost":0.000002}}', '',
          'data: [DONE]', '']).

%% the effort of an anthropic request, and of a turn with tools
sent_efforts([E1, E2]) :-
    Url = 'https://example.invalid/v1/messages',
    lv_body(anthropic, Url, m, 10, sys, user, json(P1)),
    lv_tools_body(Url, m, 10, sys, [], [], json(P2)),
    maplist([P, E]>>( memberchk(output_config-json([effort-E0]), P) -> E = E0 ; E = unsent ), [P1, P2], [E1, E2]).

%% ---- a model on this machine -----------------------------------------------------

%% Each variable of the model unset, and then the ones given set.
live_env(Pairs) :-
    forall(member(V, ['REASON_LIVE_API', 'REASON_LIVE_URL', 'REASON_LIVE_MODEL', 'REASON_LIVE_KEY', 'OPENAI_API_KEY',
                      'REASON_LIVE_MAX_TOKENS', 'REASON_LIVE_RETRIES', 'REASON_LIVE_JSON_SCHEMA', 'REASON_API_CACHE']),
           catch(unsetenv(V), _, true)),
    forall(member(V-X, Pairs), setenv(V, X)),
    nb_setval('$reason_live_rest', 0),
    nb_setval('$reason_live_failure', none).

%% A server on this machine needs no key, and no other host does without one.
%% A model wants a URL: with none nothing is ready, and nothing is asked.
%% Nobody listens on port 9, so a request that goes out is a failed call.
local_backend :-
    section('a model on this machine: its key, its URL, its rest'),
    fresh,
    forall(ready(What, Env, Want),
           ( live_env(Env), yes_no(reason_live_ready, R), check(What, R, Want) )),
    forall(member(What2-Url2, ['a URL whose host stands after an @ is sent nothing'-'http://localhost:80@127.0.0.1:9/v1',
                               'nor is anything with no URL'-none]),
           ( ( Url2 == none -> Env2 = ['REASON_LIVE_API'-local] ; Env2 = ['REASON_LIVE_API'-openai, 'REASON_LIVE_URL'-Url2] ),
             live_env(['REASON_LIVE_MODEL'-m, 'REASON_LIVE_RETRIES'-0, 'REASON_API_CACHE'-off|Env2]),
             backend(sys, 'a question', A2),
             ( reason_live_failure(_, _) -> C2 = a_call ; C2 = no_call ),
             check(What2, A2-C2, none-no_call) )),
    scratch(Dir),
    Url = 'http://127.0.0.1:9/v1/chat/completions',
    live_env(['REASON_LIVE_API'-local, 'REASON_LIVE_MODEL'-m, 'REASON_LIVE_URL'-Url, 'REASON_LIVE_RETRIES'-0, 'REASON_API_CACHE'-Dir]),
    lv_body(openai, Url, m, 8000, sys, 'asked before', Body),
    kept_reply(Url, Body, '{"choices":[{"index":0,"message":{"role":"assistant","content":"kept"},"finish_reason":"stop"}]}'),
    get_time(Now), nb_setval('$reason_live_rest', Now),
    backend(sys, 'asked before', A3), backend(sys, 'not asked before', A4),
    ( reason_live_failure(_, _) -> C4 = a_call ; C4 = no_call ),
    check('while it rests a request asked before is answered from the cache, and no other is asked', A3-A4-C4, kept-none-no_call),
    live_env([]),
    fresh.

ready('a URL of this machine needs no key', ['REASON_LIVE_API'-openai, 'REASON_LIVE_MODEL'-m, 'REASON_LIVE_URL'-'http://127.0.0.1:9/v1'], yes).
ready('one whose host stands after an @ needs one (3.1.0: it was ready)', ['REASON_LIVE_API'-openai, 'REASON_LIVE_MODEL'-m, 'REASON_LIVE_URL'-'http://127.0.0.1:80@example.invalid/v1'], no).
ready('so does a name that begins as this machine\'s', ['REASON_LIVE_API'-openai, 'REASON_LIVE_MODEL'-m, 'REASON_LIVE_URL'-'http://localhost.example.invalid/v1'], no).
ready('with a key each is ready', ['REASON_LIVE_API'-openai, 'REASON_LIVE_MODEL'-m, 'REASON_LIVE_KEY'-k, 'REASON_LIVE_URL'-'https://example.invalid/v1'], yes).
ready('the local profile with no URL has no model (3.1.0: it was ready)', ['REASON_LIVE_API'-local, 'REASON_LIVE_MODEL'-m], no).
ready('with its URL it has one', ['REASON_LIVE_API'-local, 'REASON_LIVE_MODEL'-m, 'REASON_LIVE_URL'-'http://127.0.0.1:9/v1'], yes).
ready('a misspelt API has no model, and no provider gets its key', ['REASON_LIVE_API'-openia, 'REASON_LIVE_MODEL'-m, 'REASON_LIVE_KEY'-k, 'REASON_LIVE_URL'-'https://example.invalid/v1'], no).
ready('an API with its own key needs no URL', ['REASON_LIVE_API'-openai, 'REASON_LIVE_MODEL'-m, 'OPENAI_API_KEY'-k], yes).

backend(System, User, Reply) :-
    ( lv_backend(System, User, Reply0) -> Reply = Reply0 ; Reply = none ).

%% The reply of a request, in the cache as a run before would have left it.
kept_reply(Url, Body, Reply) :-
    json_codes(Body, Codes), reason_api_cache_file(Url, Codes, File),
    atom_codes(Reply, RCodes), reason_api_cache_put(File, RCodes).

%% ---- the schema of a reply ---------------------------------------------------------

%% REASON_LIVE_JSON_SCHEMA is a file, or the schema's JSON text, longer than a
%% path may be (3.1.0: the call ended in an error). A name that gives no
%% schema is said on stderr, and the request goes without one.
json_schema :-
    section('the schema of a reply: its text, its file, a name that is none'),
    fresh,
    findall(X, ( between(1, 300, I), format(atom(X), '"k~d":{"type":"string"}', [I]) ), Xs),
    atomic_list_concat(Xs, ',', Ps),
    atomic_list_concat(['{"type":"object","properties":{', Ps, '}}'], Long),
    atom_length(Long, NL), yes_no(NL > 5000, Is1),
    schema_sent(Long, S1),
    ( S1 = json([type-object, properties-json(Sent)]) -> length(Sent, N1) ; N1 = S1 ),
    check('a text of more than 5000 characters is sent whole', Is1-N1, yes-300),
    schema_sent('{"type":"object"}', S2),
    check('a short one too', S2, json([type-object])),
    schema_sent('coding/plan/schema.json', S3),
    ( S3 = json(Ps3), memberchk(type-T3, Ps3) -> true ; T3 = S3 ),
    check('and the one a file holds', T3, object),
    scratch(Dir), atom_concat(Dir, '/a{1}.json', Odd), fixture(Odd, ['{"type":"object"}']),
    schema_sent(Odd, S5),
    check('one with a { in its name too (3.1.0: no schema was sent)', S5, json([type-object])),
    setenv('REASON_LIVE_JSON_SCHEMA', 'coding/plan/shcema.json'),
    cocolog_run('query "use_module(library(reasoning/live)), lv_body(openai, u, m, 10, s, t, json(P)), ( memberchk(response_format-_, P) -> write(one_is_sent) ; write(none_is_sent) ), nl" 2>&1', Said4, _),
    has('with a name that is not there no schema is sent', none_is_sent, Said4),
    has('and the name is said', 'REASON_LIVE_JSON_SCHEMA names no file', Said4),
    live_env([]).

schema_sent(Value, Schema) :-
    setenv('REASON_LIVE_JSON_SCHEMA', Value),
    answer(( lv_body(openai, u, m, 10, sys, user, json(Ps)),
             memberchk(response_format-json([type-json_schema, json_schema-json(Fs)]), Ps),
             memberchk(schema-S, Fs) ), S, Schema),
    unsetenv('REASON_LIVE_JSON_SCHEMA').

%% A host of the OpenAI API's form that serves no json_schema answers 400,
%% and the request is sent again without it. The reply is the first request's
%% too, so the run asked again finds it with the host gone (3.1.0: it was
%% kept under the second request alone): a reply, one the limit cut with no
%% text, whose second try is kept as well, and one that was asked without the
%% schema before. The host answers seven requests and ends.
schema_refused :-
    section('a host that refuses the schema: the run asked again'),
    fresh,
    scratch(Dir),
    atomic_list_concat([Dir, '/host.pl'], Srv),
    setup_call_cleanup(open(Srv, write, S),
        ( format(S, "~q.~n", [(:- use_module(library(httpd)))]),
          format(S, "~q.~n", [(httpd_page('/v1/chat/completions', request(_, _, _, _, _, B), reply(Code, [], R)) :-
                                  ( is_list(B) -> atom_codes(A, B) ; A = B ),
                                  (   sub_atom(A, _, _, _, json_schema) -> Code = 400, R = '{"error":{"message":"no such response_format"}}'
                                  ;   sub_atom(A, _, _, _, 'cut it'), sub_atom(A, _, _, _, '"max_tokens":100,')
                                  ->  Code = 200, R = '{"choices":[{"index":0,"message":{"role":"assistant","content":""},"finish_reason":"length"}]}'
                                  ;   Code = 200, R = '{"choices":[{"index":0,"message":{"role":"assistant","content":"the answer"},"finish_reason":"stop"}]}'
                                  ))]),
          format(S, "~w~n", ['main :- current_prolog_flag(argv, [_, P]), atom_number(P, Port), httpd_serve(Port, [], 7).']) ),
        close(S)),
    Port is 30000 + random(30000),
    cocolog(C),
    sh_join(['timeout 60 ', C, ' -s ', Srv, ' -- ', Port, ' >/dev/null 2>&1'], Cmd),
    spawn(Cmd, Pid),
    sh_join(['lsof -iTCP:', Port, ' -sTCP:LISTEN >/dev/null 2>&1'], Listening),
    ( proc_until(sh_exit(Listening, 0), 8000, 100) -> true ; true ),
    format(atom(Url), 'http://127.0.0.1:~d/v1/chat/completions', [Port]),
    atomic_list_concat([Dir, '/kept'], CDir),
    live_env(['REASON_LIVE_API'-local, 'REASON_LIVE_MODEL'-m, 'REASON_LIVE_URL'-Url, 'REASON_LIVE_RETRIES'-0, 'REASON_LIVE_MAX_TOKENS'-100, 'REASON_API_CACHE'-CDir]),
    lv_body(openai, Url, m, 100, sys, 'asked before', Body),
    kept_reply(Url, Body, '{"choices":[{"index":0,"message":{"role":"assistant","content":"the answer"},"finish_reason":"stop"}]}'),
    setenv('REASON_LIVE_JSON_SCHEMA', '{"type":"object"}'),
    Qs = [a_question, 'cut it', 'asked before'],
    findall(A1, ( member(Q, Qs), backend(sys, Q, A1) ), As1),
    check('each request refused is answered without the schema', As1, ['the answer', 'the answer', 'the answer']),
    ( proc_wait(Pid, 10000, _) -> true ; proc_stop(Pid) ),
    findall(A2-H2, ( member(Q, Qs), reason_live_stats_reset, nb_setval('$reason_live_rest', 0),
                     backend(sys, Q, A2), reason_live_stats(St), memberchk(cache_hits-H2, St) ), As2),
    check('the host gone, each is answered from the cache, the one the limit cut by its two tries', As2,
          ['the answer'-1, 'the answer'-2, 'the answer'-1]),
    live_env([]),
    fresh.

%% What a host can say with status 200: the API's reply; an error, as a
%% gateway does whose own host is down; the reply as one JSON object where a
%% stream was asked for. One host answers each question by its words, and is
%% down while the file `down' is there.
host_answers :-
    section('a host that answers 200 with an error, or with a reply of another form'),
    fresh,
    scratch(Dir),
    atom_concat(Dir, '/host.pl', Srv), atom_concat(Dir, '/down', Down), atom_concat(Dir, '/kept', CDir),
    Ok = '{"choices":[{"index":0,"message":{"role":"assistant","content":"the answer"},"finish_reason":"stop"}]}',
    setup_call_cleanup(open(Srv, write, S),
        ( format(S, "~q.~n", [(:- use_module(library(httpd)))]),
          format(S, "~q.~n", [(said(A, R) :-
                                  (   exists_file(Down) -> R = '{"error":{"message":"my own host is down","code":502}}'
                                  ;   sub_atom(A, _, _, _, '"tools":') -> R = '{"content":[],"stop_reason":"refusal"}'
                                  ;   sub_atom(A, _, _, _, 'cut it'), sub_atom(A, _, _, _, '"max_tokens":100,') -> R = '{"choices":[{"index":0,"message":{"role":"assistant","content":"the ans"},"finish_reason":"length"}]}'
                                  ;   sub_atom(A, _, _, _, 'no count') -> R = '{"choices":[{"index":0,"message":{"role":"assistant","content":"the answer"},"finish_reason":"stop"}],"error":null,"usage":{"prompt_tokens":null,"completion_tokens":"7"}}'
                                  ;   sub_atom(A, _, _, _, 'no code') -> R = '{"error":{"message":"my own host is down"}}'
                                  ;   sub_atom(A, _, _, _, 'no text') -> R = '{"choices":[{"index":0,"message":{"role":"assistant","content":""},"finish_reason":"stop"}]}'
                                  ;   sub_atom(A, _, _, _, 'in blocks') -> R = '{"choices":[{"index":0,"message":{"role":"assistant","content":[{"type":"text","text":"the "},{"type":"text","text":"answer"}]},"finish_reason":"stop"}]}'
                                  ;   sub_atom(A, _, _, _, 'broken stream') -> R = 'data: {"choices":[{"index":0,"delta":{"content":"the "}}]}\n\ndata: {"error":{"message":"my own host is down","code":502}}\n\ndata: [DONE]\n\n'
                                  ;   sub_atom(A, _, _, _, 'a stream') -> R = 'data:{"choices":[{"index":0,"delta":{"content":"the "}}]}\n\ndata:{"choices":[{"index":0,"delta":{"content":"answer"},"finish_reason":"stop"}]}\n\ndata:[DONE]\n\n'
                                  ;   atom_codes(A, Cs), member(X, Cs), X >= 0xDC80, X =< 0xDCFF -> R = '{"choices":[{"index":0,"message":{"role":"assistant","content":"that is no UTF-8"},"finish_reason":"stop"}]}'
                                  ;   R = Ok
                                  ))]),
          format(S, "~q.~n", [(httpd_page(_, request(_, _, _, _, _, B), reply(St, [], R)) :-
                                  ( is_list(B) -> atom_codes(A, B) ; A = B ),
                                  ( sub_atom(A, _, _, _, 'cut it'), sub_atom(A, _, _, _, '"max_tokens":200,') -> St = 400, R = '{"error":{"message":"too much"}}' ; St = 200, said(A, R) ))]),
          format(S, "~w~n", ['main :- current_prolog_flag(argv, [_, P]), atom_number(P, Port), httpd_serve(Port, [], 40).']) ),
        close(S)),
    Port is 30000 + random(30000),
    cocolog(C),
    sh_join(['timeout 60 ', C, ' -s ', Srv, ' -- ', Port, ' >/dev/null 2>&1'], Cmd),
    spawn(Cmd, Pid),
    sh_join(['lsof -iTCP:', Port, ' -sTCP:LISTEN >/dev/null 2>&1'], Listening),
    ( proc_until(sh_exit(Listening, 0), 8000, 100) -> true ; true ),
    format(atom(Url), 'http://127.0.0.1:~d/v1/chat/completions', [Port]),
    live_env(['REASON_LIVE_API'-local, 'REASON_LIVE_MODEL'-m, 'REASON_LIVE_URL'-Url, 'REASON_LIVE_RETRIES'-0, 'REASON_API_CACHE'-CDir]),
    fixture(Down, ['']),
    host_asked('well again', A1),
    ( reason_live_failure(F1, _) -> true ; F1 = none ),
    check('an error is a call that failed, with the status it names (3.1.0: a reply with no text)', A1-F1, none-502),
    delete_file(Down),
    host_asked('well again', A2),
    check('and it is not kept: the host is well, and the same question is answered', A2, 'the answer'),
    host_asked('no count', A3),
    check('a count of tokens that is none costs no answer (3.1.0: a type error)', A3, 'the answer'),
    findall(N-T, ( member(Q, ['no code', 'no text']), reason_live_stats_reset, nb_setval('$reason_live_rest', 0),
                   ( lv_ask(test, sys, Q, _) -> T = text ; T = none ),
                   reason_live_stats(St3), memberchk(unanswered-N, St3) ), Ns3),
    check('an error that names no status is no answer, a reply with no text is one (3.1.0: both were)', Ns3, [1-none, 0-none]),
    host_asked('in blocks', A4),
    check('a text in blocks is a text', A4, 'the answer'),
    atom_codes(Latin, [0'c, 0'a, 0'f, 0xDCE9]),
    host_asked(Latin, A5),
    check('a byte of a file that is no UTF-8 is sent as a character (3.1.0: as the byte)', A5, 'the answer'),
    setenv('REASON_LIVE_STREAM', yes),
    host_asked('a stream', A6),
    check('a stream, with no blank after its data:', A6, 'the answer'),
    host_asked('an object', A7),
    check('a host that does not stream is heard too (3.1.0: no reply)', A7, 'the answer'),
    host_asked('a broken stream', A8),
    check('a stream that breaks with an error is no reply (3.1.0: its first words were)', A8, none),
    unsetenv('REASON_LIVE_STREAM'),
    setenv('REASON_LIVE_MAX_TOKENS', 100),
    host_asked('cut it', A11),
    unsetenv('REASON_LIVE_MAX_TOKENS'),
    check('a reply the limit cut stands where the second try\'s call fails (3.1.0: it was lost)', A11, 'the ans'),
    %% libcurl would give the request to the proxy, where nobody listens
    findall(V-X, ( member(V, [http_proxy, no_proxy, 'NO_PROXY']), ( getenv(V, X) -> true ; X = none ) ), Olds),
    setenv(http_proxy, 'http://127.0.0.1:9'), unsetenv(no_proxy), unsetenv('NO_PROXY'),
    host_asked('with a proxy', A9),
    forall(member(V-X, Olds), ( X == none -> unsetenv(V) ; setenv(V, X) )),
    check('a request to this machine goes to no proxy', A9, 'the answer'),
    %% a turn of a conversation with tools holds the run's budget too
    setenv('REASON_LIVE_API', anthropic), setenv('REASON_LIVE_KEY', k),
    findall(N10, ( member(B10, [500, 100000]), reason_live_budget(B10), reason_live_stats_reset, nb_setval('$reason_live_rest', 0),
                   ( lv_tools_call(s, 1, sys, [], [json([role-user, content-q])], _) -> true ; true ),
                   reason_live_stats(St10), memberchk(requests-N10, St10) ), Ns10),
    reason_live_budget(none),
    check('a tool\'s turn that the budget has no room for is not asked', Ns10, [0, 1]),
    typology_load(english), reason_live_stats_reset, nb_setval('$reason_live_rest', 0),
    reason_live_typology_tools(english, 'The judges all wigged and robed.', _),
    reason_live_stats(St12), memberchk(requests-N12, St12),
    check('a turn with no content ends the conversation: no turn can follow it', N12, 1),
    proc_stop(Pid),
    live_env([]),
    fresh.

host_asked(User, Answer) :-
    nb_setval('$reason_live_rest', 0),
    catch(backend(sys, User, Answer), E, Answer = raised(E)).

%% 2.20.1: a reply the limit cut with no text is asked once more with
%% twice the limit, REASON_LIVE_RETRY_MAX_TOKENS at most; any other reply
%% with no text is asked again as it was. The replies are files of the
%% cache, keyed by the request, so the URL answers nothing and a request
%% the files miss would fail the case.
retry_limit :-
    section('a second try of a reply the limit cut asks twice the limit'),
    fresh,
    scratch(Dir),
    Url = 'http://127.0.0.1:9/v1/messages',
    forall(member(V-X, ['REASON_API_CACHE'-Dir, 'REASON_LIVE_URL'-Url,
                        'REASON_LIVE_MODEL'-m, 'REASON_LIVE_KEY'-k,
                        'REASON_LIVE_API'-anthropic]),
           setenv(V, X)),
    catch(unsetenv('REASON_LIVE_EFFORT'), _, true),
    catch(unsetenv('REASON_LIVE_RETRY_MAX_TOKENS'), _, true),
    Cut = '{"content":[{"type":"thinking","thinking":"..."}],"stop_reason":"max_tokens","usage":{"input_tokens":2,"output_tokens":100}}',
    Ended = '{"content":[{"type":"thinking","thinking":"..."}],"stop_reason":"end_turn","usage":{"input_tokens":2,"output_tokens":5}}',
    Text = '{"content":[{"type":"text","text":"the answer"}],"stop_reason":"end_turn","usage":{"input_tokens":2,"output_tokens":150}}',
    retry_file(Url, 100, sys, 'cut once', Cut),
    retry_file(Url, 200, sys, 'cut once', Text),
    setenv('REASON_LIVE_MAX_TOKENS', 100),
    ( lv_backend(sys, 'cut once', R1) -> true ; R1 = none ),
    check('cut at 100 tokens, it is asked once more at 200, and answered',
          R1, 'the answer'),
    CutText = '{"content":[{"type":"text","text":"the ans"}],"stop_reason":"max_tokens","usage":{"input_tokens":2,"output_tokens":100}}',
    CutText2 = '{"content":[{"type":"text","text":"the answ"}],"stop_reason":"max_tokens","usage":{"input_tokens":2,"output_tokens":200}}',
    retry_file(Url, 100, sys, 'part cut', CutText),
    retry_file(Url, 200, sys, 'part cut', Text),
    ( lv_backend(sys, 'part cut', P1) -> true ; P1 = none ),
    check('2.24.15: cut part way at 100, it is asked once more at 200, and answered', P1, 'the answer'),
    retry_file(Url, 100, sys, 'part then none', CutText),
    retry_file(Url, 200, sys, 'part then none', Cut),
    ( lv_backend(sys, 'part then none', P2) -> true ; P2 = none ),
    check('2.24.15: cut part way, and no text at 200: the text the limit cut is the reply', P2, 'the ans'),
    retry_file(Url, 100, sys, 'part twice', CutText),
    retry_file(Url, 200, sys, 'part twice', CutText2),
    ( lv_backend(sys, 'part twice', P3) -> true ; P3 = none ),
    check('2.24.15: cut part way twice: the second try\'s text', P3, 'the answ'),
    retry_file(Url, 100, sys, 'ended', Ended),
    retry_file(Url, 200, sys, 'ended', Text),
    ( lv_backend(sys, ended, R2) -> true ; R2 = none ),
    check('a reply that ended with no text is asked again as it was', R2,
          none),
    nb_setval('$reason_live_rest', 0),
    setenv('REASON_LIVE_MAX_TOKENS', 20000),
    retry_file(Url, 20000, sys, 'near the cap', Cut),
    retry_file(Url, 32000, sys, 'near the cap', Text),
    ( lv_backend(sys, 'near the cap', R3) -> true ; R3 = none ),
    check('twice the limit is 32000 at most', R3, 'the answer'),
    setenv('REASON_LIVE_MAX_TOKENS', 32000),
    retry_file(Url, 32000, sys, 'at the cap', Cut),
    ( lv_backend(sys, 'at the cap', R4) -> true ; R4 = none ),
    check('a request at the cap is asked again as it was', R4, none),
    retry_file(Url, 32000, sys, 'part at the cap', CutText),
    ( lv_backend(sys, 'part at the cap', P4) -> true ; P4 = none ),
    check('2.24.15: a request at the cap cut part way: its text, not asked again', P4, 'the ans'),
    nb_setval('$reason_live_rest', 0),
    setenv('REASON_LIVE_RETRY_MAX_TOKENS', 150),
    setenv('REASON_LIVE_MAX_TOKENS', 100),
    retry_file(Url, 100, sys, 'own cap', Cut),
    retry_file(Url, 150, sys, 'own cap', Text),
    ( lv_backend(sys, 'own cap', R5) -> true ; R5 = none ),
    check('REASON_LIVE_RETRY_MAX_TOKENS sets the cap', R5, 'the answer'),
    findall(S-N, ( member(S, [max_tokens, length, end_turn, stop]),
                   lv_body_again(S, json([model-m, max_tokens-100]),
                                 json(P), _),
                   memberchk(max_tokens-N, P) ),
            Again),
    check('the stops of the limit are max_tokens and length', Again,
          [max_tokens-150, length-150, end_turn-100, stop-100]),
    retry_kept(Cut, Ended, Text, CutText),
    forall(member(V, ['REASON_API_CACHE', 'REASON_LIVE_URL', 'REASON_LIVE_MODEL',
                      'REASON_LIVE_KEY', 'REASON_LIVE_API', 'REASON_LIVE_MAX_TOKENS',
                      'REASON_LIVE_RETRY_MAX_TOKENS']),
           catch(unsetenv(V), _, true)),
    nb_setval('$reason_live_rest', 0),
    fresh.

%% 2.24.1: a reply the limit cut is kept where its second try is another
%% request, so a replay from the cache takes the run's own path with no
%% call. 2.24.15: the last try's reply with no text is kept too, and a
%% reply cut part way is asked again. The host here answers six requests,
%% by their bodies, and is gone before the replay.
retry_kept(Cut, Ended, Text, CutText) :-
    scratch(Dir),
    atomic_list_concat([Dir, '/kept'], CDir),
    setenv('REASON_API_CACHE', CDir),
    setenv('REASON_LIVE_RETRIES', 0),
    atomic_list_concat([Dir, '/host.pl'], Srv),
    setup_call_cleanup(open(Srv, write, S),
        ( format(S, "~q.~n", [(:- use_module(library(httpd)))]),
          format(S, "~q.~n", [(httpd_page('/v1/messages', request(_, _, _, _, _, B), reply(200, [], R)) :-
                                  ( is_list(B) -> atom_codes(A, B) ; A = B ),
                                  (   sub_atom(A, _, _, _, ended) -> R = Ended
                                  ;   sub_atom(A, _, _, _, 'part then none'), sub_atom(A, _, _, _, '"max_tokens":100,') -> R = CutText
                                  ;   sub_atom(A, _, _, _, 'part then none') -> R = Cut
                                  ;   sub_atom(A, _, _, _, '"max_tokens":100,') -> R = Cut
                                  ;   R = Text
                                  ))]),
          format(S, "~w~n", ['main :- current_prolog_flag(argv, [_, P]), atom_number(P, Port), httpd_serve(Port, [], 6).']) ),
        close(S)),
    Port is 30000 + random(30000),
    cocolog(C),
    sh_join(['timeout 25 ', C, ' -s ', Srv, ' -- ', Port, ' >/dev/null 2>&1'], Cmd),
    spawn(Cmd, Pid),
    sh_join(['lsof -iTCP:', Port, ' -sTCP:LISTEN >/dev/null 2>&1'], Listening),
    ( proc_until(sh_exit(Listening, 0), 8000, 100) -> true ; true ),
    format(atom(Url), 'http://127.0.0.1:~d/v1/messages', [Port]),
    setenv('REASON_LIVE_URL', Url),
    setenv('REASON_LIVE_MAX_TOKENS', 100),
    catch(unsetenv('REASON_LIVE_RETRY_MAX_TOKENS'), _, true),
    nb_setval('$reason_live_rest', 0),
    ( lv_backend(sys, 'kept cut', R1) -> true ; R1 = none ),
    check('the host cuts the reply at 100, and answers at 200', R1, 'the answer'),
    ( lv_backend(sys, ended, R2) -> true ; R2 = none ),
    nb_setval('$reason_live_rest', 0),
    check('a reply that ended with no text twice fails the call', R2, none),
    ( lv_backend(sys, 'part then none', R5) -> true ; R5 = none ),
    check('2.24.15: the host cuts the reply part way at 100, and gives no text at 200: the first text', R5, 'the ans'),
    ( proc_wait(Pid, 10000, _) -> true ; proc_stop(Pid) ),
    reason_live_stats_reset,
    ( lv_backend(sys, 'kept cut', R3) -> true ; R3 = none ),
    reason_live_stats(St3), memberchk(cache_hits-H3, St3),
    check('the host gone, the replay takes the run\'s path from the cache: both requests kept',
          R3-H3, 'the answer'-2),
    reason_live_stats_reset,
    ( lv_backend(sys, 'part then none', R6) -> true ; R6 = none ),
    reason_live_stats(St6), memberchk(cache_hits-H6, St6),
    check('2.24.15: the replay of the reply cut part way: both tries from the cache',
          R6-H6, 'the ans'-2),
    reason_live_stats_reset,
    nb_setval('$reason_live_rest', 0),
    ( lv_backend(sys, ended, R7) -> true ; R7 = none ),
    reason_live_stats(St7), memberchk(cache_hits-H7, St7),
    ( reason_live_failure(F7, _) -> true ; F7 = none ),
    check('2.24.15: the last try\'s reply with no text is kept: the replay fails the call from the cache (status 200)',
          R7-H7-F7, none-2-200),
    catch(unsetenv('REASON_LIVE_RETRIES'), _, true),
    nb_setval('$reason_live_rest', 0).

%% 3.1.0: `low' is the effort that is sent where nobody names one, and a
%% model that takes no effort refused every request (400). The host here
%% refuses a request that has an effort and a model whose name begins with
%% `plain', in the words of the two APIs, and answers any other. It writes
%% what it was asked, one letter a request: e for one with an effort, n
%% for one without.
effort_refused :-
    section('a model that takes no effort is asked without it'),
    fresh,
    scratch(Dir),
    atomic_list_concat([Dir, '/host.pl'], Srv),
    atomic_list_concat([Dir, '/seen'], Seen),
    atomic_list_concat([Dir, '/kept'], CDir),
    write_file_from_codes(Seen, []),
    Ok = '{"content":[{"type":"text","text":"answered"}],"stop_reason":"end_turn","usage":{"input_tokens":2,"output_tokens":5}}',
    OkO = '{"choices":[{"index":0,"message":{"role":"assistant","content":"answered"},"finish_reason":"stop"}],"usage":{"prompt_tokens":2,"completion_tokens":5}}',
    NoA = '{"type":"error","error":{"type":"invalid_request_error","message":"This model does not support the effort parameter."}}',
    NoO = '{"error":{"message":"Unsupported parameter: \'reasoning_effort\' is not supported with this model.","type":"invalid_request_error"}}',
    NoT = '{"type":"error","error":{"type":"invalid_request_error","message":"messages: at least one message is required"}}',
    setup_call_cleanup(open(Srv, write, S),
        ( format(S, "~q.~n", [(:- use_module(library(httpd)))]),
          format(S, "~q.~n", [(httpd_page(Path, request(_, _, _, _, _, B), reply(St, [], R)) :-
                                  ( is_list(B) -> atom_codes(A, B) ; A = B ),
                                  ( sub_atom(A, _, _, _, effort) -> E = yes ; E = no ),
                                  ( E == yes -> L = 0'e ; L = 0'n ),
                                  append_file_from_codes(Seen, [L]),
                                  (   sub_atom(A, _, _, _, 'refuse me') -> St = 400, R = NoT
                                  ;   E == yes, sub_atom(A, _, _, _, '"model":"plain')
                                  ->  ( Path == '/v1/messages' -> St = 400, R = NoA ; St = 422, R = NoO )
                                  ;   St = 200, ( Path == '/v1/messages' -> R = Ok ; R = OkO )
                                  ))]),
          format(S, "~w~n", ['main :- current_prolog_flag(argv, [_, P]), atom_number(P, Port), httpd_serve(Port, [], 40).']) ),
        close(S)),
    Port is 30000 + random(30000),
    cocolog(C),
    sh_join(['timeout 40 ', C, ' -s ', Srv, ' -- ', Port, ' >/dev/null 2>&1'], Cmd),
    spawn(Cmd, Pid),
    sh_join(['lsof -iTCP:', Port, ' -sTCP:LISTEN >/dev/null 2>&1'], Listening),
    ( proc_until(sh_exit(Listening, 0), 8000, 100) -> true ; true ),
    format(atom(Url), 'http://127.0.0.1:~d/v1/messages', [Port]),
    format(atom(UrlO), 'http://127.0.0.1:~d/v1/chat/completions', [Port]),
    forall(member(V-X, ['REASON_API_CACHE'-CDir, 'REASON_LIVE_URL'-Url, 'REASON_LIVE_MODEL'-plain,
                        'REASON_LIVE_KEY'-k, 'REASON_LIVE_API'-anthropic, 'REASON_LIVE_RETRIES'-0]),
           setenv(V, X)),
    catch(unsetenv('REASON_LIVE_EFFORT'), _, true),
    nb_setval('$reason_live_no_effort', []),
    nb_setval('$reason_live_rest', 0),
    effort_asked(Seen, one, A1, S1),
    check('the request is refused for its effort, and asked again without it', A1-S1, answered-en),
    effort_asked(Seen, two, A2, S2),
    check('the next request to that model has none from the start', A2-S2, answered-n),
    nb_setval('$reason_live_no_effort', []),
    effort_asked(Seen, two, A3, S3),
    check('a later process asks the same request and is answered from the files', A3-S3, answered-''),
    setenv('REASON_LIVE_MODEL', thinker),
    nb_setval('$reason_live_no_effort', [Url-plain]),
    effort_asked(Seen, one, A4, S4),
    check('another model of the same host still has its effort', A4-S4, answered-e),
    setenv('REASON_LIVE_MODEL', plain),
    nb_setval('$reason_live_no_effort', []),
    setenv('REASON_LIVE_EFFORT', high),
    effort_asked(Seen, three, A5, S5),
    check('an effort that the caller names is not taken out: the call is refused', A5-S5, none-e),
    catch(unsetenv('REASON_LIVE_EFFORT'), _, true),
    nb_setval('$reason_live_rest', 0),
    effort_asked(Seen, 'refuse me', A6, S6),
    check('nor is it taken out for a refusal that does not name it', A6-S6, none-e),
    nb_setval('$reason_live_rest', 0),
    setenv('REASON_LIVE_API', openai), setenv('REASON_LIVE_URL', UrlO),
    effort_asked(Seen, one, A7, S7),
    check('the same with the OpenAI API''s field and words', A7-S7, answered-en),
    setenv('REASON_LIVE_JSON_SCHEMA', '{"type":"object"}'),
    nb_setval('$reason_live_no_effort', []),
    effort_asked(Seen, schema, A8, S8),
    check('a refusal that names the effort takes the effort, not the schema', A8-S8, answered-en),
    proc_stop(Pid),
    forall(member(V, ['REASON_API_CACHE', 'REASON_LIVE_URL', 'REASON_LIVE_MODEL', 'REASON_LIVE_KEY',
                      'REASON_LIVE_API', 'REASON_LIVE_RETRIES', 'REASON_LIVE_JSON_SCHEMA']),
           catch(unsetenv(V), _, true)),
    nb_setval('$reason_live_no_effort', []),
    nb_setval('$reason_live_rest', 0),
    fresh.

%% the answer to User, and the letters that the host wrote meanwhile
effort_asked(Seen, User, Answer, Letters) :-
    write_file_from_codes(Seen, []),
    ( lv_backend(sys, User, Answer0) -> Answer = Answer0 ; Answer = none ),
    read_file_to_codes(Seen, Cs),
    atom_codes(Letters, Cs).

%% The cache file of the request lv_backend/3 sends with Max tokens holds
%% Reply.
retry_file(Url, Max, System, User, Reply) :-
    lv_body(anthropic, Url, m, Max, System, User, Body),
    json_codes(Body, Codes),
    reason_api_cache_file(Url, Codes, File),
    atom_codes(Reply, RCodes),
    reason_api_cache_put(File, RCodes).

%% 1.183.0: tools/logic/live.pl's cache= files a log's tool turns under
%% the requests that asked them. A conversation the stub answers writes the
%% log; the filed turns then answer the same conversation with no call (the
%% URL answers nothing, so a turn the files miss would end it).
tools_cache :-
    section('a log\'s tool turns filed in the cache'),
    fresh,
    typology_load(english),
    scratch(Dir),
    atomic_list_concat([Dir, '/run.log'], Log),
    setenv('REASON_API_CACHE', Dir),
    setenv('REASON_LIVE_LOG', Log),
    setenv('REASON_LIVE_URL', 'http://127.0.0.1:9/v1/messages'),
    setenv('REASON_LIVE_MODEL', m),
    setenv('REASON_LIVE_KEY', k),
    S = 'The judges all wigged and robed.',
    reason_set_mode(live),
    assertz(reason_live_tools_stub('The judges all', 1, '[{"type":"tool_use","id":"t1","name":"read","input":{"sentence":"The judges were wigged and robed."}}]')),
    assertz(reason_live_tools_stub('The judges all', 2, '[{"type":"tool_use","id":"t2","name":"answer","input":{"ir":"","rewrite":"The judges were wigged. The judges were robed.","cocolog":""}}]')),
    reason_live_typology_tools(english, S, O1),
    retractall(reason_live_tools_stub(_, _, _)),
    reason_live_forget,
    unsetenv('REASON_LIVE_LOG'),
    cocolog(C),
    sh_join([C, ' -s tools/logic/live.pl -- cache=', Log, ' 2>/dev/null | tail -1'], Cmd),
    shell(Cmd, Out2, _),
    check('the two turns of the log are filed', Out2, 'turns 2: filed 2, there already 0, passed by 0'),
    reason_live_stats_reset,
    reason_live_typology_tools(english, S, O3),
    check('the same conversation again, from the files', O3, O1),
    reason_live_stats(St), memberchk(cache_hits-H3, St), memberchk(calls-K3, St), memberchk(prompt_tokens-P3, St),
    check('two hits, two calls answered, no tokens', H3-K3-P3, 2-2-0),
    shell(Cmd, Out4, _),
    check('filed again, both are there already', Out4, 'turns 2: filed 0, there already 2, passed by 0'),
    forall(member(V, ['REASON_API_CACHE', 'REASON_LIVE_URL', 'REASON_LIVE_MODEL', 'REASON_LIVE_KEY']), unsetenv(V)),
    nb_setval('$reason_live_rest', 0),
    reason_set_mode(static),
    reason_live_forget,
    typology_load(english).

%% ---- forgetting --------------------------------------------------------------------

forget :-
    section('forgetting'),
    fresh,
    findall(x, ( reason_live_verdict(_, _, _, _) ; reason_live_rewrite(_, _, _) ; reason_live_kind(_, _)
               ; reason_live_third(_, _) ; reason_live_lesson(_, _)
               ; reason_live_restatement(_, _) ; reason_live_row(_, _) ; reason_live_ir(_, _, _)
               ; reason_live_code(_, _, _) ; reason_live_asked(_, _, _) ), Left),
    check('reason_live_forget/0 leaves nothing saved', Left, []),
    reason_mode(M),
    check('and the tests leave the mode static', M, static).

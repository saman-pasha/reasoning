%% cocolog -- library(reasoning/answer): a question ANSWERED by a loop of
%% mining, expanding and integrating (since 1.228.0). The miner says what
%% the question asks for (library(reasoning/mine), lesson 10), the expander
%% hands the action to its tools (library(reasoning/expand), lesson 11),
%% and where the local tools give no answer of their own, a language model
%% is asked. Each sentence of its reply is read back, mined and checked by
%% the tools against what they know: kept and marked CHECKED, kept as the
%% MODEL's, or DROPPED. The nouns new in the kept sentences are defined in
%% the next round, and what is kept is written as one answer, each
%% sentence with its source.
%%
%%     :- use_module(library(reasoning/answer)).
%%
%%     ?- answer_question(english, 'What is a calculator?', Text, Result),
%%        answer_say(Result, Report), write(Report).
%%
%% The owner (2026-12-07): "How is it possible to make a loop over mining,
%% expanding and integrating to use llm for find definition and achive
%% something like llm response?", then "Yes, build it and test with the
%% stub first".
%%
%% ---- THE PREDICATES ----------------------------------------------------
%%
%%   answer_question(+Lang, +Text, -Answer)   Answer is the paragraph
%%   answer_question(+Lang, +Text, -Answer, -Result)
%%                     Result is answer(Text, Items, Dropped, stats(Calls,
%%                     Rounds)): Items are item(Sentence, Sources, Kind) in
%%                     the paragraph's order, Dropped are dropped(Sentence,
%%                     Why); Calls the model calls made, Rounds the rounds
%%   answer_say(+Result, -Report)              the answer and each
%%                                             sentence's source in English
%%   answer_set(+Option, +Value), answer_get(+Option, -Value)
%%
%% ---- THE LOOP -----------------------------------------------------------
%%
%%   1. The text is expanded (expand_text/3, the expander's own model tool
%%      off for the loop): its earlier sentences are stored as any text's
%%      are, and its last sentence's first action is the question.
%%   2. The local tools answer first: a worked-out answer (number, clock),
%%      the knowledge base's proof or answers, and for a definition
%%      WordNet's gloss of the sense that fits best: the sense whose gloss
%%      shares the most content words with the question and the model's
%%      reply (WordNet's first sense of `calculator' is `an expert at
%%      calculation'); the first sense where none shares a word. Two words
%%      are one where they are the same or share their first six letters
%%      (`mathematics', `mathematical'). The sense is chosen again when the
%%      loop ends, with the whole answer as the context: a later round's
%%      definition can choose it.
%%   3. The model is asked (option model): enrich, the default, asks it
%%      where no local tool gave an answer of its own (a WordNet gloss
%%      alone does not stop it); needed asks it only where WordNet has no
%%      gloss either; off never asks. No more than `calls' (3) calls a
%%      question, and a model that is not ready (no key, no stub) is not
%%      asked. The prompt asks for short sentences of one fact each and
%%      gives the local answers. A test's model is reason_live_stub(Key,
%%      answer, Reply) (library(reasoning/live)).
%%   4. Each sentence of the reply is read and mined. A statement's claim
%%      is checked by the tools (verify): one a tool proves is CHECKED,
%%      item(S, [model|Tools], checked); one no tool knows is the MODEL's,
%%      item(S, [model], model); one a tool disproves is dropped,
%%      dropped(S, disagrees(Tools)). A sentence that claims nothing is
%%      dropped(S, other); one the reader cannot read dropped(S, unread)
%%      (option unread: keep keeps it, item(S, [model], unread)). A kept
%%      sentence is said as the writer writes its IR. Option store: on
%%      keeps the kept sentences in the expander's knowledge base too.
%%   5. The nouns of the kept sentences that the answer has not defined
%%      yet are defined in the next round (option depth, 2: the question's
%%      round and one more; option terms, 3 nouns a round): WordNet's
%%      sense that shares a content word with the answer so far, else the
%%      model asked with the sentence that holds the noun (as needed asks:
%%      within the calls), else the noun is left (dropped(Noun, no_sense)).
%%   6. The answer is the items' sentences in order, each once: the
%%      question's round first, then each noun's definition.

:- module(answer, [ answer_question/3, answer_question/4, answer_say/2,
                    answer_set/2, answer_get/2 ]).

:- use_module(library(reasoning/typology)).
:- use_module(library(reasoning/mine)).
:- use_module(library(reasoning/expand)).

:- dynamic '$aq_opt'/2.         % Option, Value

%% ---- options ---------------------------------------------------------------

aq_default(model, enrich).
aq_default(calls, 3).
aq_default(depth, 2).
aq_default(terms, 3).
aq_default(unread, drop).
aq_default(store, off).

answer_set(O, V) :-
    must_be(atom, O),
    (   aq_default(O, _) -> true ; throw(error(domain_error(answer_option, O), _)) ),
    retractall('$aq_opt'(O, _)),
    assertz('$aq_opt'(O, V)).

answer_get(O, V) :- ( '$aq_opt'(O, V0) -> V = V0 ; aq_default(O, V) ).

%% ---- the loop --------------------------------------------------------------

answer_question(L, Text, Answer) :- answer_question(L, Text, Answer, _).

answer_question(L, Text, Answer, answer(Text, Items, Dropped, stats(Calls, Rounds))) :-
    expand_get(model, M0), expand_get(lang, L0),
    setup_call_cleanup(( expand_set(model, off), expand_set(lang, L) ),
                       once(aq_run(L, Text, Items0, Dropped, Calls, Rounds)),
                       ( expand_set(model, M0), expand_set(lang, L0) )),
    aq_once(Items0, [], Items),
    aq_paragraph(Items, Answer).

aq_run(L, Text, Items, Dropped, Calls, Rounds) :-
    nb_setval('$aq_calls', 0),
    expand_text(L, Text, Out),
    (   last(Out, Q-sentence(_, _, _, Xs, _)), Xs = [expanded(A, Rs)|_]
    ->  aq_round(L, Q, A, Rs, main, Items1a, Dropped1, Terms, Defs),
        aq_done(A, Done),
        aq_context(Q, Items1a, Ctx),
        aq_rounds(L, Terms, 2, Done, Ctx, Items2, Dropped2, Rounds),
        aq_relead(L, A, Defs, Q, Items1a, Items2, Items1),
        append(Items1, Items2, Items),
        append(Dropped1, Dropped2, Dropped)
    ;   Items = [], Dropped = [dropped(Text, unread)], Rounds = 0
    ),
    nb_getval('$aq_calls', Calls).

%% One question's round: the local answers, the model's reply checked, and
%% the nouns the kept sentences bring. Kind is main (the question) or
%% term(Context) (a noun of an earlier round, Context its sentence).
aq_round(L, Q, A, Rs, Kind, Items, Dropped, Terms, Defs) :-
    aq_local(L, A, Rs, Local, Defs),
    (   aq_ask(Kind, Local, Defs, Q)
    ->  aq_prompt(Kind, Q, Local, User),
        aq_model(User, Reply)
    ;   Reply = none
    ),
    (   Reply == none
    ->  Kept = [], MDropped = [], RText = ''
    ;   aq_reply(L, Reply, Kept, MDropped), RText = Reply
    ),
    aq_lead(L, A, Defs, Kind, Q, RText, Lead, LDropped),
    findall(I, member(kept(I, _, _), Kept), MItems),
    append([Local, Lead, MItems], Items),
    append(MDropped, LDropped, Dropped),
    findall(term(NP, S), ( member(kept(item(S, _, _), C, _), Kept), aq_np(C, NP0), aq_term_np(NP0, NP) ), Terms).

%% A noun to define as it stood: a mass noun bare (`arithmetic'), any
%% other with `a'.
aq_term_np(np(N, _, D, _), NP) :- ( D == mass -> NP = np(N, sg, mass, []) ; NP = np(N, sg, indef, []) ).

%% The question's definition chosen again with the whole answer: the
%% question's words and every other item's.
aq_relead(L, A, Defs, Q, Items1, Items2, Items) :-
    (   Defs \== [], aq_def_np(A, NP),
        append(Pre, [item(_, [wordnet], definition)|Post], Items1)
    ->  append(Pre, Post, Rest), append(Rest, Items2, Others),
        aq_words(Q, W0), aq_context_more(W0, Others, Ws),
        aq_best_def(Defs, Ws, _, G),
        aq_gloss_sentence(L, NP, G, T),
        append(Pre, [item(T, [wordnet], definition)|Post], Items)
    ;   Items = Items1
    ).

%% The rounds after the question's: each a noun of the last round's kept
%% sentences that the answer has not defined, `terms' of them a round.
aq_rounds(_, [], _, _, _, [], [], 1) :- !.
aq_rounds(L, Terms0, R, Done, Ctx, Items, Dropped, Rounds) :-
    answer_get(depth, Max),
    (   R > Max
    ->  Items = [], Dropped = [], Rounds = 1
    ;   answer_get(terms, K),
        aq_new_terms(Terms0, Done, K, Terms),
        (   Terms == []
        ->  Items = [], Dropped = [], Rounds = 1
        ;   findall(N, member(term(np(N, _, _, _), _), Terms), Ns), append(Done, Ns, Done1),
            aq_terms_round(L, Terms, Ctx, Items1, Dropped1, Next),
            aq_context_more(Ctx, Items1, Ctx1),
            R1 is R + 1,
            aq_rounds(L, Next, R1, Done1, Ctx1, Items2, Dropped2, Rounds1),
            Rounds is Rounds1 + 1,
            append(Items1, Items2, Items),
            append(Dropped1, Dropped2, Dropped)
        )
    ).

aq_terms_round(_, [], _, [], [], []).
aq_terms_round(L, [term(NP, S)|Ts], Ctx, Items, Dropped, Next) :-
    A = find_definition(NP),
    expand_action(A, expanded(_, Rs)),
    aq_np_text(L, NP, NT),
    format(atom(Q), 'What is ~w?', [NT]),
    aq_round(L, Q, A, Rs, term(S, Ctx), Items1, Dropped1, Next1, _),
    aq_terms_round(L, Ts, Ctx, Items2, Dropped2, Next2),
    append(Items1, Items2, Items),
    append(Dropped1, Dropped2, Dropped),
    append(Next1, Next2, Next).

%% The nouns not defined yet, each once, no more than K; no number's word.
aq_new_terms(Ts0, Done, K, Ts) :- aq_new_terms(Ts0, Done, K, [], Ts).

aq_new_terms([], _, _, _, []).
aq_new_terms(_, _, 0, _, []) :- !.
aq_new_terms([term(NP, S)|Ts0], Done, K, Seen, Ts) :-
    NP = np(N, _, _, _),
    (   ( memberchk(N, Done) ; memberchk(N, Seen) ; aq_number_word(N) )
    ->  aq_new_terms(Ts0, Done, K, Seen, Ts)
    ;   Ts = [term(NP, S)|Ts1], K1 is K - 1,
        aq_new_terms(Ts0, Done, K1, [N|Seen], Ts1)
    ).

aq_number_word(N) :- catch(expand:ex_nb_word(N, _), _, fail), !.
aq_number_word(one).

%% The nouns the question asks about: the answer defines them already.
aq_done(A, Done) :- findall(N, aq_np(A, np(N, _, _, _)), Done).

%% ---- the local tools -------------------------------------------------------

%% Local: the items of the tools that are no model's and no WordNet gloss;
%% Defs: WordNet's definitions.
aq_local(L, A, Rs, Local, Defs) :-
    (   memberchk(wordnet-found(Is), Rs)
    ->  findall(D, ( member(D, Is), D = definition(_, _, _) ), Defs)
    ;   Defs = []
    ),
    (   aq_claim_action(A, C)
    ->  aq_verdict(Rs, V),
        aq_verdict_items(L, C, V, Local)
    ;   memberchk(merged-answers(As), Rs)
    ->  findall(item(T, Ts, answer), ( member(answer(T, Ts), As), Ts \== [wordnet] ), Local)
    ;   findall(item(T, [Tool], answer), ( member(Tool-found(Is), Rs), Tool \== wordnet, member(answer(_, T), Is) ), Local)
    ).

aq_claim_action(A, C) :- A =.. [F, C], memberchk(F, [verify, check_truth, check_feasibility, check_possibility]).

%% A claim's verdict from the tools' results: the merge's, else each tool's.
aq_verdict(Rs, V) :-
    (   memberchk(merged-agreed(true, Ts, _), Rs) -> V = agrees(Ts)
    ;   memberchk(merged-agreed(false, Ts, _), Rs) -> V = disagrees(Ts)
    ;   memberchk(merged-disputed(true, Ts, _), Rs) -> V = agrees(Ts)
    ;   memberchk(merged-disputed(false, Ts, _), Rs) -> V = disagrees(Ts)
    ;   findall(T, ( member(T-found(_), Rs), T \== merged ), Ts1), Ts1 \== [] -> V = agrees(Ts1)
    ;   findall(T, ( member(T-false(_), Rs), T \== merged ), Ts2), Ts2 \== [] -> V = disagrees(Ts2)
    ;   V = not_known
    ).

aq_verdict_items(L, C, agrees(Ts), [item(T, Ts, proved)]) :- !,
    aq_write(L, C, '', T0), atom_concat('Yes. ', T0, T).
aq_verdict_items(L, C, disagrees(Ts), [item(T, Ts, disproved)]) :-
    aq_deny(C, D), !,
    aq_write(L, D, '', T0), atom_concat('No. ', T0, T).
aq_verdict_items(_, _, _, []).

aq_deny(copula(T, pos, S, P), copula(T, neg, S, P)).
aq_deny(C, D) :- C =.. [clause, V, T, pos|R], D =.. [clause, V, T, neg|R].

%% ---- the model -------------------------------------------------------------

%% Asked by option model: enrich where no local answer came, needed where
%% WordNet gave no gloss either; a noun of a later round as needed asks.
aq_ask(Kind, Local, Defs, Q) :-
    answer_get(model, M), M \== off,
    Local == [],
    (   M == needed -> Defs == []
    ;   Kind == main -> true
    ;   Kind = term(_, Ctx), \+ aq_fitting_def(Defs, Q, Ctx, _)
    ),
    nb_getval('$aq_calls', N), answer_get(calls, Max), N < Max,
    aq_model_ready.

aq_model_ready :-
    catch(( use_module(library(reasoning/reason)), use_module(library(reasoning/live)) ), _, fail),
    catch(reason_live_ready, _, fail).

aq_system('You help a reasoning program that reads plain English. Answer in two to four short sentences. Each sentence says one fact: a subject, a verb and what follows it. Begin each sentence with its subject, a noun with a or the (A calculator ...). Use no pronouns, no commas, no brackets and no lists.').

aq_prompt(main, Q, Local, User) :-
    (   Local == []
    ->  format(atom(User), 'Question: ~w~nAnswer the question.', [Q])
    ;   findall(T, member(item(T, _, _), Local), Ts), atomic_list_concat(Ts, ' ', K),
        format(atom(User), 'Question: ~w~nKnown: ~w~nAnswer the question.', [Q, K])
    ).
aq_prompt(term(S, _), Q, _, User) :-
    format(atom(User), 'Question: ~w~nThe word is used in this sentence: ~w~nAnswer the question.', [Q, S]).

%% One call, counted; none where the model gave no reply.
aq_model(User, Reply) :-
    nb_getval('$aq_calls', N), N1 is N + 1, nb_setval('$aq_calls', N1),
    aq_system(S),
    (   catch(lv_ask(answer, S, User, R0), _, fail), atom(R0)
    ->  aq_trim(R0, Reply)
    ;   Reply = none
    ).

%% The reply's sentences: kept(Item, Claim, Mined), or dropped(...).
aq_reply(L, Reply, Kept, Dropped) :-
    (   catch(mine_sentences(L, Reply, Ms), _, fail) -> true ; Ms = [] ),
    (   Ms == []
    ->  Kept = [], Dropped = [dropped(Reply, unread)]
    ;   aq_sentences(Ms, L, Kept, Dropped)
    ).

aq_sentences([], _, [], []).
aq_sentences([S-M|Ms], L, Kept, Dropped) :-
    aq_sentence(L, S, M, O),
    (   O = kept(_, _, _) -> Kept = [O|Kept1], Dropped = Dropped1
    ;   Kept = Kept1, Dropped = [O|Dropped1]
    ),
    aq_sentences(Ms, L, Kept1, Dropped1).

aq_sentence(L, S, M, O) :-
    (   M = mined(_, _, _, As, _), member(Act, As), Act =.. [F, C],
        memberchk(F, [store_fact, store_definition, store_rule])
    ->  (   F == store_rule -> V = not_known
        ;   expand_action(verify(C), expanded(_, VRs)), aq_verdict(VRs, V)
        ),
        aq_write(L, C, S, T),
        (   V = agrees(Ts) -> O = kept(item(T, [model|Ts], checked), C, M)
        ;   V = disagrees(Ts) -> O = dropped(S, disagrees(Ts))
        ;   O = kept(item(T, [model], model), C, M)
        ),
        aq_store(O)
    ;   M = mined(_, _, _, _, _)
    ->  O = dropped(S, other)
    ;   answer_get(unread, keep)
    ->  O = kept(item(S, [model], unread), none, none)
    ;   O = dropped(S, unread)
    ).

aq_store(kept(_, _, M)) :- answer_get(store, on), M \== none, !, ignore(expand_mined(M, _)).
aq_store(_).

%% ---- WordNet's sense -------------------------------------------------------

%% The definition the question's round leads with: the gloss whose words
%% the question and the reply share most, else the first; a noun of a
%% later round only a gloss that shares a word with the answer so far.
aq_lead(_, _, [], _, _, _, [], []) :- !.
aq_lead(L, A, Defs, main, Q, Reply, [item(T, [wordnet], definition)], []) :-
    aq_def_np(A, NP), !,
    aq_words(Q, W1), aq_words(Reply, W2), append(W1, W2, Ws),
    aq_best_def(Defs, Ws, _, G),
    aq_gloss_sentence(L, NP, G, T).
aq_lead(L, A, Defs, term(_, Ctx), Q, Reply, Items, Dropped) :-
    aq_def_np(A, NP), !,
    (   Reply == ''
    ->  (   aq_fitting_def(Defs, Q, Ctx, G)
        ->  aq_gloss_sentence(L, NP, G, T), Items = [item(T, [wordnet], definition)], Dropped = []
        ;   NP = np(N, _, _, _), Items = [], Dropped = [dropped(N, no_sense)]
        )
    ;   Items = [], Dropped = []
    ).
aq_lead(_, _, _, _, _, _, [], []).

aq_def_np(A, NP) :- A =.. [F, NP], memberchk(F, [find_definition, find_explanation]), NP = np(_, _, _, _).

%% A gloss that shares a content word with the context (the answer so far
%% and the noun's sentence).
aq_fitting_def(Defs, Q, Ctx, G) :-
    aq_words(Q, W0), append(W0, Ctx, Ws),
    aq_best_def(Defs, Ws, Score, G),
    Score > 0.

aq_best_def(Defs, Ws, Score, G) :-
    findall(S-I-G0, ( nth1(I, Defs, definition(W, _, G1)), aq_gloss(G1, G0),
                      aq_words(G0, GWs), exclude(==(W), GWs, GWs1),
                      aq_shared(GWs1, Ws, S) ), Scored),
    aq_top(Scored, Score-_-G).

%% The highest score, the first sense of it.
aq_top([X|Xs], Best) :- aq_top(Xs, X, Best).
aq_top([], B, B).
aq_top([S-I-G|Xs], S0-I0-G0, B) :-
    (   S > S0 -> aq_top(Xs, S-I-G, B) ; aq_top(Xs, S0-I0-G0, B) ).

aq_shared(GWs, Ws, S) :- findall(W, ( member(W, GWs), once(( member(W1, Ws), aq_like(W, W1) )) ), Sh), sort(Sh, U), length(U, S).

%% The same word, or two that share their first six letters.
aq_like(W, W) :- !.
aq_like(W1, W2) :- sub_atom(W1, 0, 6, _, P), sub_atom(W2, 0, 6, _, P).

%% A gloss up to its first semicolon, with no brackets.
aq_gloss(G0, G) :-
    (   sub_atom(G0, B, _, _, ';') -> sub_atom(G0, 0, B, _, G1) ; G1 = G0 ),
    atom_codes(G1, Cs0), aq_unbracket(Cs0, Cs1), atom_codes(G2, Cs1),
    atomic_list_concat(Ps, ' ', G2), exclude(==(''), Ps, Ps1), atomic_list_concat(Ps1, ' ', G).

aq_unbracket([], []).
aq_unbracket([0'(|Cs], Out) :- !, aq_close(Cs, Rest), aq_unbracket(Rest, Out).
aq_unbracket([C|Cs], [C|Out]) :- aq_unbracket(Cs, Out).

aq_close([], []).
aq_close([0')|Cs], Cs) :- !.
aq_close([_|Cs], Rest) :- aq_close(Cs, Rest).

aq_gloss_sentence(L, NP, G, T) :-
    aq_np_text(L, NP, NT0),
    sub_atom(NT0, 0, 1, _, F), sub_atom(NT0, 1, _, 0, R), upcase_atom(F, F1), atom_concat(F1, R, NT),
    ( NP = np(_, pl, _, _) -> Be = are ; Be = is ),
    format(atom(T), '~w ~w ~w.', [NT, Be, G]).

%% ---- texts -----------------------------------------------------------------

%% The content words of a text: small letters, four letters or more, no
%% word of the list below, a last s taken off a word of five or more.
aq_words(Text, Ws) :-
    (   atom(Text) -> T = Text ; format(atom(T), '~w', [Text]) ),
    downcase_atom(T, D), atom_codes(D, Cs),
    aq_split(Cs, Parts),
    findall(W, ( member(P, Parts), atom_codes(W0, P), atom_length(W0, N), N >= 4,
                 \+ aq_stop(W0), aq_stem(W0, W) ), Ws).

aq_split([], []).
aq_split(Cs, Parts) :-
    Cs = [_|_],
    aq_letters(Cs, W, Rest),
    (   W == [] -> Rest = [_|Rest1], aq_split(Rest1, Parts)
    ;   Parts = [W|Parts1], aq_split(Rest, Parts1)
    ).

aq_letters([C|Cs], [C|W], Rest) :- code_type(C, alpha), !, aq_letters(Cs, W, Rest).
aq_letters(Cs, [], Cs).

aq_stem(W0, W) :- atom_length(W0, N), N >= 5, sub_atom(W0, B, 1, 0, s), \+ sub_atom(W0, _, 2, 0, ss), !, sub_atom(W0, 0, B, _, W).
aq_stem(W, W).

aq_stop(W) :- memberchk(W, [that, this, these, those, with, from, used, uses, which, what, when, where,
                            there, their, they, them, then, than, into, onto, such, some, other, more,
                            most, have, been, being, does, done, very, also, only, each, every, answer,
                            question, word, sentence]).

%% The answer so far as content words: the question's and the items'.
aq_context(Q, Items, Ws) :- aq_words(Q, W0), aq_context_more(W0, Items, Ws).

aq_context_more(W0, Items, Ws) :-
    findall(W, ( member(item(T, _, _), Items), aq_words(T, Ts), member(W, Ts) ), W1),
    append(W0, W1, Ws).

%% A noun phrase as text, its first letter small (`a machine').
aq_np_text(L, NP, T) :-
    (   catch(typology_write(L, phrase(NP), P), _, fail)
    ->  ( sub_atom(P, B, 1, 0, '.') -> sub_atom(P, 0, B, _, T0) ; T0 = P ),
        sub_atom(T0, 0, 1, _, F), sub_atom(T0, 1, _, 0, R), downcase_atom(F, F1), atom_concat(F1, R, T)
    ;   NP = np(N, _, _, _), T = N
    ).

%% A claim said as the writer writes it, else Fallback.
aq_write(L, C, Fallback, T) :-
    (   catch(typology_write(L, C, T0), _, fail) -> T = T0 ; T = Fallback ).

%% A term's noun phrases of one noun.
aq_np(T, NP) :-
    compound(T),
    (   T = np(N0, _, _, _), atom(N0), NP = T
    ;   T =.. [_|As], member(A, As), aq_np(A, NP)
    ).

aq_trim(A, T) :-
    atom_codes(A, Cs0), aq_strip(Cs0, Cs1),
    reverse(Cs1, R0), aq_strip(R0, R1), reverse(R1, Cs),
    atom_codes(T, Cs).

aq_strip([C|Cs], R) :- code_type(C, space), !, aq_strip(Cs, R).
aq_strip(Cs, Cs).

%% Each sentence once, the first kept.
aq_once([], _, []).
aq_once([item(T, S, K)|Is], Seen, Out) :-
    (   memberchk(T, Seen) -> Out = Out1 ; Out = [item(T, S, K)|Out1] ),
    aq_once(Is, [T|Seen], Out1).

aq_paragraph([], 'I do not know.') :- !.
aq_paragraph(Items, P) :-
    findall(T, member(item(T, _, _), Items), Ts),
    atomic_list_concat(Ts, ' ', P).

%% ---- saying it -------------------------------------------------------------

answer_say(answer(Q, Items, Dropped, stats(Calls, Rounds)), Report) :-
    aq_paragraph(Items, P),
    findall(Line, ( member(item(T, S, K), Items), aq_source_text(S, K, ST),
                    format(atom(Line), '  - ~w (~w)', [T, ST]) ), Ls1),
    findall(Line, ( member(dropped(T, Why), Dropped), aq_why(Why, WT),
                    format(atom(Line), '  - ~w (~w)', [T, WT]) ), Ls2),
    format(atom(H), 'Question: ~w~nAnswer: ~w~nSources:', [Q, P]),
    (   Ls2 == [] -> Ls3 = [] ; Ls3 = ['Dropped:'|Ls2] ),
    format(atom(F), 'Model calls: ~w. Rounds: ~w.', [Calls, Rounds]),
    append([[H], Ls1, Ls3, [F]], All),
    atomic_list_concat(All, '\n', Report).

aq_source_text([model|Ts], checked, T) :- !,
    aq_tools_text(Ts, TT), format(atom(T), 'the model, checked by ~w', [TT]).
aq_source_text([model], model, 'the model, not checked') :- !.
aq_source_text([model], unread, 'the model, not read') :- !.
aq_source_text(Ts, _, T) :- aq_tools_text(Ts, T).

aq_tools_text(Ts, T) :-
    findall(N, ( member(X, Ts), aq_tool_name(X, N) ), Ns),
    atomic_list_concat(Ns, ' and ', T).

aq_tool_name(wordnet, 'WordNet') :- !.
aq_tool_name(kb, 'the knowledge base') :- !.
aq_tool_name(number, 'the number tool') :- !.
aq_tool_name(clock, 'the clock') :- !.
aq_tool_name(X, X).

aq_why(disagrees(Ts), T) :- !, aq_tools_text(Ts, TT), format(atom(T), '~w says otherwise', [TT]).
aq_why(unread, 'the reader cannot read it') :- !.
aq_why(other, 'it says no fact') :- !.
aq_why(no_sense, 'no sense of WordNet fits, and no model was asked') :- !.
aq_why(W, T) :- format(atom(T), '~q', [W]).

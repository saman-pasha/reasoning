%% cocolog -- library(reasoning/mine): what a sentence DOES, read from its
%% IR, and the actions it asks for.
%%
%%     :- use_module(library(reasoning/mine)).
%%
%%     ?- typology_load(english),
%%        mine_text(english, 'Can you open the door?', M),
%%        mine_say(M, Text).
%%     M = mined(question(yes_no), request, request,
%%               [perform(clause(open, imperative, pos, pron(2, sg, _),
%%                               np(door, sg, def, []))),
%%                check_feasibility(clause(open, modal(can), pos,
%%                               pron(2, sg, _), np(door, sg, def, [])))],
%%               [indirect]),
%%     Text = 'Form: a yes/no question.\nFunction: a request. It asks ...'
%%
%% A SENTENCE HAS A FORM AND A FUNCTION, and they are not always the same.
%% `Can you open the door?' has the form of a question and the function of a
%% request: the speaker does not want to know whether the listener can open
%% the door, the speaker wants the door open. The miner reads the form from
%% the IR's shape (question/1, the tense imperative, excl/1, phrase/1) and
%% the function from the words the IR keeps (the modal verb, the person of
%% the subject, `please', the verb, the predicate's adjective), and gives
%% the actions a program can take to answer the sentence.
%%
%% THE IR IS THE SAME FOR EVERY LANGUAGE, with English meanings in it
%% (library(reasoning/typology)), so the rules here are written once: a
%% Spanish or a Persian sentence the reader reads is mined by the same
%% rules. The rules ask for meanings (can, please, available), never for
%% the words of a language.
%%
%% THE RESULT is one of two terms:
%%
%%     mined(Form, Family, Act, Actions, Notes)
%%     several(Kind, Parts)            parts joined by Kind (and, but, or,
%%                                     dash, or text: several sentences
%%                                     the IR keeps as one), each a result
%%                                     of its own
%%
%%   Form     the sentence's shape: statement, question(yes_no),
%%            question(W) (W the question word: who, what, where, when,
%%            why, how, which), command, exclamation, phrase, answer,
%%            unknown
%%   Family   what the sentence does, in a few words (mine_families/1):
%%            tell, question, order, request, suggest, offer, exclaim,
%%            social, mention, unknown
%%   Act      the finer kind (mine_acts/1): define, deny, rule,
%%            ask_feasibility, ask_permission, request, prohibit, ...
%%   Actions  a list, the first the one to try first (mine_actions/1):
%%            find_definition(NP), verify(Claim), check_feasibility(Claim),
%%            check_possibility(Claim), check_availability(NP),
%%            find_answer(Sought, Question), perform(Command), ...; each
%%            argument an IR, so typology_write/3 can say it in any
%%            language the templates have; when(Condition, Action) where an
%%            `if' or a `when' clause comes before it
%%   Notes    what changes the reading: neg, polite, indirect (the form
%%            is not the function), exclaimed (the text ended in `!'),
%%            tense(T) (a tense other than the present), conditional,
%%            sub(Kind) (a subordinate clause of Kind), interjection(W)
%%
%% WHAT IS PUBLIC:
%%
%%     mine_ir(+IR, -Result)            the result for one IR; every IR has
%%                                      one (`unknown' for a shape no rule
%%                                      has)
%%     mine_text(+Lang, +Text, -Result) read Text (one sentence) with
%%                                      typology_read/3, then mine_ir/2;
%%                                      fails where the reader reads
%%                                      nothing; a text that ends in `!' is
%%                                      read with `.' where it does not
%%                                      read as it is
%%     mine_sentences(+Lang, +Text, -Rs) a text of several sentences, cut
%%                                      after `.', `?' and `!': each
%%                                      Sentence-Result, or Sentence-unread
%%     mine_say(+Result, -Text)         the result in English, the IRs in
%%                                      it written by typology_write/3
%%     mine_say(+Lang, +Result, -Text)  the IRs written in Lang
%%     mine_family(?Act, ?Family)       the family of an act
%%     mine_families(-Rows)             Family-Description, every family
%%     mine_acts(-Rows)                 Act-Family-Description, every act
%%     mine_actions(-Rows)              Name/Arity-Description, every action
%%     mine_counts(+IRs, -Counts)       Family-Act-N for a list of IRs,
%%                                      the most first

:- module(mine, [ mine_ir/2, mine_text/3, mine_sentences/3, mine_say/2, mine_say/3,
                  mine_family/2, mine_families/1, mine_acts/1, mine_actions/1,
                  mine_counts/2 ]).

:- use_module(library(reasoning/typology)).
:- use_module(library(reasoning/logic)).

%% ---------------------------------------------------------------------
%% THE TABLES. Every family, every act and every action, each with the
%% sentence mine_say/3 writes for it.

mn_family(tell,     'It tells something.').
mn_family(question, 'It asks a question.').
mn_family(order,    'It gives an order.').
mn_family(request,  'It makes a request.').
mn_family(suggest,  'It makes a suggestion or gives advice.').
mn_family(offer,    'It makes an offer or a promise.').
mn_family(exclaim,  'It shows a feeling.').
mn_family(social,   'It greets, thanks or answers.').
mn_family(mention,  'It names something, with no clause.').
mn_family(unknown,  'No rule knows this shape.').

mn_act(tell,             tell,     'It says that something is so.').
mn_act(deny,             tell,     'It says that something is not so.').
mn_act(define,           tell,     'It says what something is.').
mn_act(rule,             tell,     'It gives a rule.').
mn_act(reason,           tell,     'It says why something is so.').
mn_act(existence,        tell,     'It says that something exists.').
mn_act(ability,          tell,     'It says what someone or something can do.').
mn_act(possibility,      tell,     'It says what can or may happen.').
mn_act(obligation,       tell,     'It says what must be done.').
mn_act(permit,           tell,     'It gives permission.').
mn_act(wish,             tell,     'It says what the speaker wants.').
mn_act(expect,           tell,     'It says what is expected.').
mn_act(predict,          tell,     'It says what will happen.').
mn_act(ask_truth,        question, 'It asks whether something is true.').
mn_act(ask_definition,   question, 'It asks what something is.').
mn_act(ask_feasibility,  question, 'It asks whether an action can be done.').
mn_act(ask_possibility,  question, 'It asks whether something is possible.').
mn_act(ask_availability, question, 'It asks whether something is available.').
mn_act(ask_advice,       question, 'It asks what to do.').
mn_act(ask(person),      question, 'It asks for a person.').
mn_act(ask(thing),       question, 'It asks for a thing.').
mn_act(ask(place),       question, 'It asks for a place.').
mn_act(ask(time),        question, 'It asks for a time.').
mn_act(ask(reason),      question, 'It asks for a reason.').
mn_act(ask(manner),      question, 'It asks for a way or a method.').
mn_act(ask(choice),      question, 'It asks for a choice among things.').
mn_act(ask(quantity),    question, 'It asks for a number or an amount.').
mn_act(ask_alternative,  question, 'It asks which of the choices it names is true.').
mn_act(order,            order,    'It tells the listener to do something.').
mn_act(prohibit,         order,    'It tells the listener not to do something.').
mn_act(request,          request,  'It asks the listener to do something.').
mn_act(ask_for,          request,  'It asks for a thing.').
mn_act(ask_permission,   request,  'It asks for permission.').
mn_act(ask_explanation,  request,  'It asks the listener to explain something.').
mn_act(suggest,          suggest,  'It suggests an action for the speaker and the listener.').
mn_act(advise,           suggest,  'It gives advice to the listener.').
mn_act(offer,            offer,    'It offers to do something.').
mn_act(commit,           offer,    'It says what the speaker will do.').
mn_act(exclaim,          exclaim,  'It shows a strong feeling about something.').
mn_act(greet,            social,   'It greets.').
mn_act(thank,            social,   'It thanks.').
mn_act(apologize,        social,   'It says sorry.').
mn_act(answer,           social,   'It answers a yes or no question.').
mn_act(mention,          mention,  'It names a thing or a place.').
mn_act(unknown,          unknown,  'No rule knows this shape.').

mn_action(verify/1,             'Find whether it is true').
mn_action(find_answer/2,        'Find the answer').
mn_action(find_definition/1,    'Find the definition').
mn_action(find_explanation/1,   'Find an explanation').
mn_action(check_feasibility/1,  'Check whether it is feasible').
mn_action(check_possibility/1,  'Check whether it is possible').
mn_action(check_availability/1, 'Check whether it is available').
mn_action(check_permission/1,   'Check whether it is allowed').
mn_action(check_truth/1,        'Check whether it is true').
mn_action(check_compliance/1,   'Check that it is done').
mn_action(check_consistency/1,  'Check that it agrees with the known facts').
mn_action(perform/1,            'Do it').
mn_action(avoid/1,              'Do not do it').
mn_action(provide/1,            'Give it to the speaker').
mn_action(store_fact/1,         'Keep it as a fact').
mn_action(store_rule/1,         'Keep it as a rule').
mn_action(store_definition/1,   'Keep it as a definition').
mn_action(record_commitment/1,  'Keep it as a plan of the speaker').
mn_action(record_wish/1,        'Keep it as a wish of the speaker').
mn_action(consider/1,           'Think about the advice').
mn_action(evaluate/1,           'Find whether it is a good action').
mn_action(decide_offer/1,       'Accept or refuse the offer').
mn_action(note_topic/1,         'Note the topic').
mn_action(note_feeling/1,       'Note the feeling of the speaker').
mn_action(reply/1,              'Answer politely').
mn_action(match_answer/1,       'Use the answer for the question before it').
mn_action(query/1,              'Run the Cocolog query').
mn_action(when/2,               'Do it when the condition is true').

mine_families(Rows) :- findall(F-D, mn_family(F, D), Rows).
mine_acts(Rows) :- findall(A-F-D, mn_act(A, F, D), Rows).
mine_actions(Rows) :- findall(N-D, mn_action(N, D), Rows).

mine_family(Act, Family) :- mn_act(Act, Family, _).

%% ---------------------------------------------------------------------
%% THE WORDS THE RULES ASK FOR: meanings, the same in every language.

%% A greeting, a thanks or a sorry is a phrase of its word ALONE, with no
%% article and no adjective (`Hello.', `Thanks.'), or `good' before a time
%% of the day (`Good morning.'): `A musical evening.' and `A clumsy
%% apology.' name a thing.
mn_greeting(hello).  mn_greeting(hi).      mn_greeting(goodbye).
mn_greeting(bye).    mn_greeting(welcome). mn_greeting(greetings).
mn_day_time(morning). mn_day_time(afternoon). mn_day_time(evening).
mn_day_time(night).   mn_day_time(day).
mn_thanks(thanks).   mn_thanks(thank).
mn_sorry(sorry).     mn_sorry(pardon).

mn_bare_word(np(W, _, D, As), W, As) :- D == mass.

mn_social(X, greet) :- mn_bare_word(X, W, As), ( As == [], mn_greeting(W) ; As == [good], mn_day_time(W) ), !.
mn_social(X, thank) :- mn_bare_word(X, W, []), mn_thanks(W), !.
mn_social(X, apologize) :- mn_bare_word(X, W, []), mn_sorry(W), !.
mn_social(adj([A]), greet) :- A == welcome, !.
mn_social(adj([A]), apologize) :- A == sorry, !.

%% A verb that says a state, not an action: `You may need your umbrella.'
%% says a possibility, `You may go.' gives permission.
mn_state_verb(V) :- memberchk(V, [be, have, need, want, know, like, love, hate, find, feel, see,
    hear, notice, seem, appear, think, believe, wish, remember, forget, understand, prefer,
    recognize, own, belong, mean, contain, depend, deserve, matter, include, involve, lack,
    consist, require, suppose, expect, doubt, fear, regret]).

%% A verb whose result the speaker does not decide: `We will win.' says what
%% will happen, not what the speaker will do.
mn_outcome_verb(V) :- memberchk(V, [win, lose, succeed, fail, die, survive, arrive, become, get,
    grow, recover, happen, need]).

mn_adj_kind(possible, possibility).    mn_adj_kind(impossible, possibility).
mn_adj_kind(likely, possibility).      mn_adj_kind(unlikely, possibility).
mn_adj_kind(probable, possibility).    mn_adj_kind(improbable, possibility).
mn_adj_kind(feasible, feasibility).    mn_adj_kind(infeasible, feasibility).
mn_adj_kind(practicable, feasibility). mn_adj_kind(doable, feasibility).
mn_adj_kind(achievable, feasibility).  mn_adj_kind(viable, feasibility).
mn_adj_kind(workable, feasibility).    mn_adj_kind(practical, feasibility).
mn_adj_kind(able, feasibility).        mn_adj_kind(capable, feasibility).
mn_adj_kind(available, availability). mn_adj_kind(unavailable, availability).
mn_adj_kind(free, availability).       mn_adj_kind(vacant, availability).
mn_adj_kind(open, availability).       mn_adj_kind(ready, availability).
mn_adj_kind(accessible, availability). mn_adj_kind(present, availability).
mn_adj_kind(true, truth).              mn_adj_kind(false, truth).
mn_adj_kind(correct, truth).           mn_adj_kind(incorrect, truth).
mn_adj_kind(right, truth).             mn_adj_kind(wrong, truth).
mn_adj_kind(real, truth).              mn_adj_kind(accurate, truth).
mn_adj_kind(valid, truth).             mn_adj_kind(invalid, truth).
mn_adj_kind(allowed, permission).      mn_adj_kind(permitted, permission).
mn_adj_kind(legal, permission).        mn_adj_kind(illegal, permission).
mn_adj_kind(forbidden, permission).    mn_adj_kind(prohibited, permission).

mn_have(have).  mn_have(have_got).  mn_have(possess).  mn_have(sell).  mn_have(stock).
mn_want(want).  mn_want(need).  mn_want(wish).  mn_want(desire).
mn_like(like).  mn_like(love).  mn_like(prefer).
mn_explain(define, find_definition).
mn_explain(explain, find_explanation).
mn_explain(describe, find_explanation).
mn_tell(tell). mn_tell(show). mn_tell(explain). mn_tell(say). mn_tell(ask).

mn_sought(who, person).  mn_sought(whom, person).  mn_sought(what, thing).
mn_sought(where, place). mn_sought(when, time).    mn_sought(why, reason).
mn_sought(how, manner).  mn_sought(which, choice).
mn_sought(how_many, quantity). mn_sought(how_much, quantity).

%% ---------------------------------------------------------------------
%% THE PARTS OF A CLAUSE.

mn_tense(clause(_, T, _, _, _), T).
mn_tense(clause(_, T, _, _, _, _), T).
mn_tense(copula(T, _, _, _), T).
mn_tense(exist(T, _, _), T).

mn_pol(clause(_, _, P, _, _), P).
mn_pol(clause(_, _, P, _, _, _), P).
mn_pol(copula(_, P, _, _), P).
mn_pol(exist(_, P, _), P).

mn_subject(clause(_, _, _, S, _), S).
mn_subject(clause(_, _, _, S, _, _), S).
mn_subject(copula(_, _, S, _), S).

mn_verb(clause(V, _, _, _, _), V).
mn_verb(clause(V, _, _, _, _, _), V).

mn_object(clause(_, _, _, _, O), O).
mn_object(clause(_, _, _, _, O, _), O).

mn_adjuncts(clause(_, _, _, _, _, As), As) :- !.
mn_adjuncts(_, []).

mn_with_tense(clause(V, _, P, S, O), T, clause(V, T, P, S, O)).
mn_with_tense(clause(V, _, P, S, O, As), T, clause(V, T, P, S, O, As)).
mn_with_tense(copula(_, P, S, X), T, copula(T, P, S, X)).

%% A command made of a clause: the tense imperative, the subject the
%% listener, the polarity Pol.
mn_command(C, Pol, Cmd) :-
    (   C = clause(V, _, _, _, O)
    ->  Cmd = clause(V, imperative, Pol, pron(2, sg, _), O)
    ;   C = clause(V, _, _, _, O, As)
    ->  Cmd = clause(V, imperative, Pol, pron(2, sg, _), O, As)
    ;   C = copula(_, _, _, X)
    ->  Cmd = copula(imperative, Pol, pron(2, sg, _), X)
    ).

%% The modal verb a tense says, if any: can, could, may, might, must,
%% should, shall, will (the future), would (the conditional).
mn_modal(T, M) :-
    nonvar(T),
    (   T = modal(M0) -> M = M0
    ;   T = modal_perfect(M0) -> M = M0
    ;   T == future -> M = will
    ;   T == conditional -> M = would
    ;   T = prog(T0) -> mn_modal(T0, M)
    ;   T = pass(T0) -> mn_modal(T0, M)
    ).

mn_second(S) :- nonvar(S), S = pron(P, _, _), ( P == 2 ; P == polite ), !.
mn_first(S, N) :- nonvar(S), S = pron(P, N, _), P == 1.
mn_first(S) :- mn_first(S, _).
%% `it' or a thing: no agent, so `can' says a possibility. A pronoun the
%% text links to a noun (pron(3, N, ref(M))) is that noun's, an agent.
mn_no_agent(S) :- nonvar(S), ( S = pron(3, _, K), K == n ; S = qp(_, thing) ), !.

mn_generic(np(_, _, D, _)) :- nonvar(D), memberchk(D, [indef, mass]).
mn_generic(np_pp(NP, _)) :- mn_generic(NP).
mn_generic(name(_)).

mn_quantified(np(_, _, D, _)) :- nonvar(D), memberchk(D, [every, each, all, no, any]).
mn_quantified(qp(Q, _)) :- nonvar(Q), memberchk(Q, [every, each, all, no, any]).
mn_quantified(np_pp(NP, _)) :- mn_quantified(NP).
mn_quantified(rel(NP, _)) :- mn_quantified(NP).

mn_np(X) :- nonvar(X), X \== none, functor(X, F, _),
    memberchk(F, [np, np_pp, of, rel, name, qp, and, or]).

%% A term inside a term, every one, the term first.
mn_sub(X, X).
mn_sub(X, T) :- compound(T), T =.. [_|As], member(A, As), mn_sub(X, A).

%% The question word of a question's clause: wh(W) where it stands, or a
%% noun phrase of an article that asks: `which', and since 1.218.0 `how
%% many' and `how much' (how_many, how_much).
mn_wh(C, W) :-
    (   mn_sub(S, C), nonvar(S), S = wh(W0), atom(W0) -> W = W0
    ;   mn_sub(S, C), nonvar(S), S = np(_, _, D, _), atom(D), memberchk(D, [which, how_many, how_much]) -> W = D
    ).

%% The kind of a copula's adjective, and the claim a question of it asks
%% about: the copula itself, or the clause after `it is ADJ that' (since
%% 1.218.0: `Is it true that the dog barks?' verifies that the dog barks).
mn_adj_claim(C, adj([A]), Kind, S) :-
    nonvar(A), A = ap(A0, X), nonvar(X), X = that(S), !,
    mn_adj_of(adj([A0]), Kind), ( var(S) -> S = C ; true ).
mn_adj_claim(C, Pred, Kind, C) :- mn_adj_of(Pred, Kind).

mn_adj_of(adj(As), Kind) :-
    member(A, As),
    (   atom(A) -> A1 = A ; nonvar(A), A = adv(_, A1), atom(A1) ),
    mn_adj_kind(A1, Kind), !.

mn_please(C) :- mn_adjuncts(C, As), memberchk(adv(please), As).

mn_tense_note(C, Ns0, Ns) :-
    (   mn_tense(C, T), nonvar(T), T \== present, T \== imperative
    ->  Ns = [tense(T)|Ns0]
    ;   Ns = Ns0
    ).

mn_pol_note(C, Ns0, Ns) :-
    (   mn_pol(C, P), P == neg -> Ns = [neg|Ns0] ; Ns = Ns0 ).

%% ---------------------------------------------------------------------
%% THE MINER.

mine_ir(IR, R) :- var(IR), !, R = mined(unknown, unknown, unknown, [], []).
mine_ir(lead(_, IR), R) :- !, mine_ir(IR, R).
mine_ir(and(Ps), R) :- is_list(Ps), !, mn_several(and, Ps, R).
mine_ir(but(Ps), R) :- is_list(Ps), !, mn_several(but, Ps, R).
mine_ir(or(Ps), R) :- is_list(Ps), !, mn_several(or, Ps, R).
mine_ir(dash(A, B), R) :- !, mn_several(dash, [A, B], R).
mine_ir(text(Ps), R) :- is_list(Ps), !, mn_several(text, Ps, R).
mine_ir(sub(K, Main, C), R) :- Main == none, !, mine_ir(C, R0), mn_add_note(R0, sub(K), R).
mine_ir(dep(_, IR), R) :- !, mine_ir(IR, R).
mine_ir(intj(W, IR), R) :- IR == none, !, mn_intj(W, R).
mine_ir(intj(W, IR), R) :- !, mine_ir(IR, R0), mn_add_note(R0, interjection(W), R).
mine_ir(excl(IR), mined(exclamation, exclaim, exclaim, [note_feeling(IR)], [])) :- !.
mine_ir(IR, R) :- mn_one(IR, R0), !, R = R0.
mine_ir(_, mined(unknown, unknown, unknown, [], [])).

mn_several(Kind, Ps, several(Kind, Rs)) :- maplist(mine_ir, Ps, Rs).

mn_add_note(mined(F, Fa, A, Xs, Ns), N, mined(F, Fa, A, Xs, [N|Ns])) :- !.
mn_add_note(R, _, R).

mn_result(Form, Act, Actions, Notes, mined(Form, Family, Act, Actions, Notes)) :-
    mn_act(Act, Family, _), !.

%% An answer to a yes or no question.
mn_one(IR, R) :-
    ( IR = answer(P, _) ; IR = answer(P, _, _) ), !,
    mn_result(answer, answer, [match_answer(P)], [], R).

%% A noun phrase alone: a greeting, a thanks, or a thing named.
mn_one(phrase(X), R) :- !,
    (   mn_social(X, Act) -> mn_social_reply(Act, K), mn_result(phrase, Act, [reply(K)], [], R)
    ;   mn_np(X) -> mn_result(phrase, mention, [note_topic(X), find_definition(X)], [], R)
    ;   mn_result(phrase, mention, [note_topic(X)], [], R)
    ).

%% A clause and a subordinate clause. A reason keeps the whole statement
%% (since 1.221.0: store_fact(sub(because, Main, C)), so the expander's
%% knowledge base knows why).
mn_one(sub(K, Main, C), R) :- !,
    mine_ir(Main, R0),
    (   R0 = mined(Form, tell, Act0, _, Ns0)
    ->  (   K == if
        ->  mn_result(Form, rule, [store_rule(sub(K, Main, C)), check_consistency(sub(K, Main, C))], Ns0, R)
        ;   K == because
        ->  mn_result(Form, reason, [store_fact(sub(K, Main, C)), verify(C)], Ns0, R)
        ;   mn_result(Form, Act0, [store_fact(sub(K, Main, C)), check_consistency(sub(K, Main, C))],
                      [sub(K)|Ns0], R)
        )
    ;   R0 = mined(Form, Fam, Act, As, Ns0), memberchk(K, [if, when, as_soon_as, once, whenever])
    ->  maplist(mn_when(C), As, As1),
        R = mined(Form, Fam, Act, As1, [conditional|Ns0])
    ;   R0 = mined(Form, Fam, Act, As, Ns0)
    ->  R = mined(Form, Fam, Act, As, [sub(K)|Ns0])
    ;   R = R0
    ).

%% A question.
mn_one(question(C), R) :- !,
    (   mn_wh(C, W) -> mn_wh_question(C, W, R)
    ;   mn_yes_no(C, R)
    ).

%% A command.
mn_one(C, R) :-
    mn_tense(C, T), T == imperative, !,
    mn_command_act(C, R).

%% A statement.
mn_one(C, R) :-
    ( C = clause(_, _, _, _, _) ; C = clause(_, _, _, _, _, _) ; C = copula(_, _, _, _) ; C = exist(_, _, _) ), !,
    mn_statement(C, R).

mn_when(C, A, when(C, A)).

%% An interjection alone (since 1.218.0): a greeting (`Hi.'), a thanks
%% (`Many thanks.', `Thank you very much.'), else a feeling (`Oh.', `Alas.').
mn_intj(W, R) :-
    (   memberchk(W, [hi, hey, hello]) -> mn_result(interjection, greet, [reply(greeting)], [], R)
    ;   memberchk(W, [many_thanks, thank_you_very_much, thank_you_so_much, thanks]) -> mn_result(interjection, thank, [reply(thanks)], [], R)
    ;   mn_result(interjection, exclaim, [note_feeling(intj(W, none))], [], R)
    ).

mn_social_reply(greet, greeting).
mn_social_reply(thank, thanks).
mn_social_reply(apologize, apology).

%% THE QUESTION WITH A QUESTION WORD. `What is a calculator?' asks for a
%% definition; any other asks for what its word names, and level 2's
%% query, where it has one, is the action that finds it.
mn_wh_question(C, W, R) :-
    ( mn_sought(W, S) -> true ; S = thing ),
    Ns = [],
    (   W == what, C = copula(_, P, X, Y), P == pos,
        (   X == wh(what), mn_generic(Y) -> NP = Y
        ;   Y == wh(what), mn_generic(X) -> NP = X
        )
    ->  mn_result(question(W), ask_definition, [find_definition(NP)], Ns, R)
    %% `What does X mean?' (since 1.218.0)
    ;   W == what, ( C = clause(mean, _, P, X, O) ; C = clause(mean, _, P, X, O, _) ), P == pos, O == wh(what)
    ->  mn_result(question(W), ask_definition, [find_definition(X)], Ns, R)
    ;   mn_query(question(C), Q),
        mn_result(question(W), ask(S), [find_answer(S, question(C))|Q], Ns, R)
    ).

%% THE YES OR NO QUESTION: the modal verb and the subject's person say
%% whether it asks for an action, for permission, about what can be done,
%% or whether something is true.
mn_yes_no(C, R) :-
    mn_tense(C, T),
    mn_subject_or_none(C, S),
    Form = question(yes_no),
    mn_pol_note(C, [], Ns),
    (   mn_modal(T, M), mn_second(S), memberchk(M, [can, could, would, will])
    ->  mn_command(C, pos, Cmd),
        (   memberchk(M, [can, could])
        ->  mn_result(Form, request, [perform(Cmd), check_feasibility(C)], [indirect|Ns], R)
        ;   mn_result(Form, request, [perform(Cmd)], [indirect|Ns], R)
        )
    ;   mn_modal(T, M), mn_first(S, N),
        ( M == may ; memberchk(M, [can, could]), N == sg )
    ->  mn_result(Form, ask_permission, [check_permission(C)], [indirect|Ns], R)
    ;   mn_modal(T, M), M == shall, mn_first(S, N)
    ->  (   N == sg
        ->  mn_result(Form, offer, [decide_offer(C)], [indirect|Ns], R)
        ;   mn_result(Form, suggest, [evaluate(C)], [indirect|Ns], R)
        )
    ;   mn_modal(T, M), memberchk(M, [should, ought]), mn_first(S)
    ->  mn_result(Form, ask_advice, [evaluate(C)], Ns, R)
    ;   mn_modal(T, M), memberchk(M, [can, could]), \+ mn_no_agent(S)
    ->  mn_result(Form, ask_feasibility, [check_feasibility(C)], Ns, R)
    ;   mn_modal(T, M), memberchk(M, [can, could, may, might])
    ->  mn_result(Form, ask_possibility, [check_possibility(C)], Ns, R)
    ;   mn_alternatives(C, Cs)
    ->  findall(verify(Ci), member(Ci, Cs), Vs),
        mn_result(question(alternative), ask_alternative, [find_answer(choice, question(C))|Vs], Ns, R)
    ;   C = copula(_, _, X, Pred), mn_adj_claim(C, Pred, Kind, Claim)
    ->  mn_adj_question(Kind, Claim, X, Form, Ns, R)
    ;   C = exist(_, _, X)
    ->  mn_result(Form, ask_availability, [check_availability(X)], Ns, R)
    ;   mn_verb(C, V), mn_have(V), mn_second(S), mn_object(C, O), mn_np(O)
    ->  mn_result(Form, ask_availability, [check_availability(O)], [indirect|Ns], R)
    ;   mn_query(question(C), Q),
        mn_result(Form, ask_truth, [verify(C)|Q], Ns, R)
    ).

mn_subject_or_none(C, S) :- ( mn_subject(C, S0) -> S = S0 ; S = none ).

mn_adj_question(possibility, C, _, F, Ns, R) :- mn_result(F, ask_possibility, [check_possibility(C)], Ns, R).
mn_adj_question(feasibility, C, _, F, Ns, R) :- mn_result(F, ask_feasibility, [check_feasibility(C)], Ns, R).
mn_adj_question(availability, _, X, F, Ns, R) :- mn_result(F, ask_availability, [check_availability(X)], Ns, R).
mn_adj_question(truth, C, X, F, Ns, R) :-
    (   C = copula(_, _, _, adj(_)) -> mn_result(F, ask_truth, [check_truth(X)], Ns, R)
    ;   mn_query(question(C), Q), mn_result(F, ask_truth, [verify(C)|Q], Ns, R)
    ).

%% The choices of a question of `or' (since 1.218.0): a copula's predicate
%% or adjective, or a clause's object, each a claim of its own (`Is a
%% calculator a device or a tool?': a calculator is a device; a calculator is
%% a tool).
mn_alternatives(copula(T, P, S, X), Cs) :- nonvar(X), X = or(Is), is_list(Is), !,
    findall(copula(T, P, S, I), member(I, Is), Cs).
mn_alternatives(copula(T, P, S, adj([X])), Cs) :- nonvar(X), X = or(Is), is_list(Is), !,
    findall(copula(T, P, S, adj([I])), member(I, Is), Cs).
mn_alternatives(clause(V, T, P, S, X), Cs) :- nonvar(X), X = or(Is), is_list(Is), !,
    findall(clause(V, T, P, S, I), member(I, Is), Cs).
mn_alternatives(clause(V, T, P, S, X, Js), Cs) :- nonvar(X), X = or(Is), is_list(Is), !,
    findall(clause(V, T, P, S, I, Js), member(I, Is), Cs).
mn_adj_question(permission, C, _, F, Ns, R) :- mn_result(F, ask_permission, [check_permission(C)], Ns, R).

%% Level 2's query of a question, as Cocolog text: the action that finds
%% the true answer in a knowledge base. None where level 2 has no form.
mn_query(Q, As) :-
    (   catch(logic_from_ir(Q, U), _, fail), U = utterance(question, _),
        catch(cocolog_write(U, T0), _, fail)
    ->  mn_trim(T0, T), As = [query(T)]
    ;   As = []
    ).

mn_trim(T0, T) :-
    atom_codes(T0, Cs0), reverse(Cs0, R0), mn_drop_space(R0, R1), reverse(R1, Cs), atom_codes(T, Cs).
mn_drop_space([C|Cs], R) :- memberchk(C, [10, 13, 32, 9]), !, mn_drop_space(Cs, R).
mn_drop_space(Cs, Cs).

%% THE COMMAND. Thanks, a suggestion (`Let us go.'), a prohibition, a
%% request to explain or to answer a question, a polite request, and the
%% plain order.
mn_command_act(C, R) :-
    mn_pol(C, P),
    mn_pol_note(C, [], Ns0),
    (   mn_please(C) -> Ns = [polite|Ns0] ; Ns = Ns0 ),
    (   mn_verb(C, V), mn_thanks(V)
    ->  mn_result(command, thank, [reply(thanks)], Ns, R)
    ;   mn_verb(C, let), P == pos, mn_object(C, O), nonvar(O),
        O = clause(W, _, _, S1, O1), mn_first(S1, pl)
    ->  mn_result(command, suggest, [evaluate(clause(W, modal(should), pos, S1, O1))], Ns, R)
    ;   mn_verb(C, let), P == pos, mn_object(C, O), nonvar(O),
        O = clause(W, _, _, S1, O1, As1), mn_first(S1, pl)
    ->  mn_result(command, suggest, [evaluate(clause(W, modal(should), pos, S1, O1, As1))], Ns, R)
    ;   P == neg
    ->  mn_command(C, pos, Pos0), mn_keep_adjuncts(C, Pos0, Pos),
        mn_result(command, prohibit, [avoid(Pos)], Ns, R)
    ;   mn_verb(C, V), mn_tell(V), mn_object(C, O), mn_asked(O, Q)
    ->  mine_ir(question(Q), R0),
        (   R0 = mined(_, _, Act, As, Ns1)
        ->  append(Ns, [indirect|Ns1], Ns2), R = mined(command, request, Act, As, Ns2)
        ;   R = R0
        )
    ;   mn_verb(C, V), mn_explain(V, Find), mn_object(C, O), mn_np(O)
    ->  X =.. [Find, O],
        mn_result(command, ask_explanation, [X], Ns, R)
    ;   memberchk(polite, Ns)
    ->  mn_result(command, request, [perform(C)], Ns, R)
    ;   mn_verb(C, help), mn_object(C, O), mn_first(O)
    ->  mn_result(command, request, [perform(C)], Ns, R)
    ;   mn_result(command, order, [perform(C)], Ns, R)
    ).

mn_keep_adjuncts(clause(_, _, _, _, _, As), clause(V, T, P, S, O), clause(V, T, P, S, O, As)) :- !.
mn_keep_adjuncts(_, C, C).

%% The question a command asks: `Tell me what a calculator is.'
mn_asked(O, Q) :- nonvar(O), ( O = q(Q) ; O = io(_, q(Q)) ), !.

%% THE STATEMENT. The modal verb and the subject's person first, then what
%% the speaker wants, then the shapes: a definition, a rule, an existence,
%% a denial, a plain fact.
mn_statement(C, R) :-
    ( mn_tense(C, T) -> true ; T = present ),
    mn_subject_or_none(C, S),
    mn_pol(C, P),
    mn_pol_note(C, [], Ns1), mn_tense_note(C, Ns1, Ns),
    Store = [store_fact(C), check_consistency(C)],
    (   mn_modal(T, M), M == must, mn_second(S), P == pos
    ->  mn_command(C, pos, Cmd), mn_keep_adjuncts(C, Cmd, Cmd1),
        mn_result(statement, order, [perform(Cmd1)], [indirect|Ns], R)
    ;   mn_modal(T, M), M == must, mn_second(S)
    ->  mn_command(C, pos, Cmd), mn_keep_adjuncts(C, Cmd, Cmd1),
        mn_result(statement, prohibit, [avoid(Cmd1)], [indirect|Ns], R)
    ;   mn_modal(T, M), memberchk(M, [must, have_to, need]), P == pos
    ->  mn_result(statement, obligation, [store_fact(C), check_compliance(C)], Ns, R)
    ;   mn_modal(T, M), memberchk(M, [should, ought]), mn_second(S)
    ->  mn_result(statement, advise, [consider(C)], Ns, R)
    %% should of a state, or of the copula, says what is expected (since
    %% 1.218.0: `We should have news before long.', `It should be fine.')
    ;   mn_modal(T, M), memberchk(M, [should, ought]), ( C = copula(_, _, _, _) ; mn_verb(C, V), mn_state_verb(V) )
    ->  mn_result(statement, expect, [store_fact(C), check_possibility(C)], Ns, R)
    ;   mn_modal(T, M), memberchk(M, [should, ought]), mn_first(S, pl)
    ->  mn_result(statement, suggest, [evaluate(C)], Ns, R)
    ;   mn_modal(T, M), memberchk(M, [should, ought])
    ->  mn_result(statement, obligation, [store_fact(C), check_compliance(C)], Ns, R)
    ;   T == modal(may), mn_second(S), P == pos, mn_verb(C, V), \+ mn_state_verb(V)
    ->  mn_result(statement, permit, [store_fact(C)], Ns, R)
    ;   mn_modal(T, M), memberchk(M, [can, could]), \+ mn_no_agent(S), C \= copula(_, _, _, _)
    ->  mn_result(statement, ability, [store_fact(C), check_feasibility(C)], Ns, R)
    ;   mn_modal(T, M), memberchk(M, [can, could, may, might])
    ->  mn_result(statement, possibility, [store_fact(C), check_possibility(C)], Ns, R)
    %% will of the speaker's action commits; of a state, an outcome or any
    %% other subject it predicts (since 1.218.0: `In the long run we will
    %% win.', `It will rain.')
    ;   mn_modal(T, M), memberchk(M, [will, shall]), mn_first(S), mn_verb(C, V), \+ mn_state_verb(V), \+ mn_outcome_verb(V)
    ->  mn_result(statement, commit, [record_commitment(C)], Ns, R)
    ;   mn_modal(T, M), memberchk(M, [will, shall])
    ->  mn_result(statement, predict, [store_fact(C), check_possibility(C)], Ns, R)
    ;   mn_first(S), P == pos, mn_verb(C, V), ( mn_want(V) ; mn_like(V), T == conditional ),
        mn_object(C, O), nonvar(O), mn_want_result(C, V, O, Ns, R)
    ->  true
    ;   mn_first(S), C = copula(_, pos, _, Adj), mn_social(Adj, Act)
    ->  mn_social_reply(Act, K), mn_result(statement, Act, [reply(K)], Ns, R)
    ;   C = copula(T1, pos, X, Y), T1 == present, mn_generic(X), \+ X = name(_), mn_indef_head(Y),
        \+ mn_quantified(X)
    ->  mn_result(statement, define, [store_definition(C), check_consistency(C)], Ns, R)
    ;   mn_quantified(S), \+ ( S = qp(_, _), C = copula(_, _, _, adj(_)) )
    ->  mn_result(statement, rule, [store_rule(C), check_consistency(C)], Ns, R)
    ;   C = exist(_, pos, _)
    ->  mn_result(statement, existence, Store, Ns, R)
    ;   P == neg
    ->  mn_result(statement, deny, Store, Ns, R)
    ;   mn_result(statement, tell, Store, Ns, R)
    ).

%% What the speaker wants: a thing (`I want a coffee.'), an action of the
%% listener's (`I want you to open the door.'), or an action of the
%% speaker's own (`I want to go.').
mn_want_result(C, V, O, Ns, R) :-
    (   mn_np(O)
    ->  mn_result(statement, ask_for, [provide(O), check_availability(O)], [indirect|Ns], R)
    ;   ( O = clause(_, _, _, S2, _) ; O = clause(_, _, _, S2, _, _) ), mn_second(S2)
    ->  mn_command(O, pos, Cmd), mn_keep_adjuncts(O, Cmd, Cmd1),
        mn_result(statement, request, [perform(Cmd1)], [indirect|Ns], R)
    ;   V == need, ( O = inf(_, _) ; O = inf(_, _, _) )
    ->  mn_result(statement, obligation, [store_fact(C), check_compliance(C)], Ns, R)
    ;   ( O = inf(_, _) ; O = inf(_, _, _) ; O = clause(_, _, _, _, _) ; O = clause(_, _, _, _, _, _) )
    ->  mn_result(statement, wish, [record_wish(C)], Ns, R)
    ).

%% A noun phrase whose head is indefinite: `a device', `devices', `a number
%% that is not a fraction'. A definition says what a kind is in terms of
%% another kind; `Cooking is his forte.' says no kind.
mn_indef_head(np(_, _, D, _)) :- D == indef.
mn_indef_head(np_pp(NP, _)) :- mn_indef_head(NP).
mn_indef_head(rel(NP, _)) :- mn_indef_head(NP).

%% ---------------------------------------------------------------------
%% THE TEXT.

mine_text(L, Text, R) :-
    mn_read(L, Text, IR, Ex),
    mn_mine_read(IR, Ex, R).

%% A sentence's IR, its first reading; a text that ends in `!' and does not
%% read as it is is read with `.' (Ex yes).
mn_read(L, Text, IR, Ex) :-
    (   once(typology_read(L, Text, IR))
    ->  Ex = no
    ;   atom(Text), sub_atom(Text, B, 1, 0, '!'),
        sub_atom(Text, 0, B, _, T0), atom_concat(T0, '.', T1),
        once(typology_read(L, T1, IR))
    ->  Ex = yes
    ).

mn_mine_read(IR, Ex, R) :-
    mine_ir(IR, R0),
    (   Ex == yes, R0 \= mined(exclamation, _, _, _, _) -> mn_add_note(R0, exclaimed, R) ; R = R0 ).

%% A text of several sentences: cut after `.', `?' or `!' that a space or
%% the end follows. A sentence the reader cannot read within its budget is
%% unread. THE CONTEXT (since 1.218.0): the sentences that read alone are
%% read again as one text (typology_read_text/3), so a pronoun stands for
%% the noun before it (`A calculator is a device. It can draw graphs.':
%% pron(3, sg, ref(calculator)), an agent, so an ability); and a statement
%% that fills the question word of the question before it, or a yes or no
%% answer after a question, notes that it answers it (answers(Question)).
%% WHERE THE WHOLE TEXT DOES NOT READ within its budget (400 million
%% inferences; since 1.220.0), each sentence is read with the two before
%% it, else with the one before it (100 million each), its IR that
%% window's last; else its own. So a pronoun still stands for a noun of
%% the two sentences before it. The budgets are the globals
%% '$mn_text_budget' and '$mn_window_budget' where a program sets them (a
%% test's).
mine_sentences(L, Text, Rs) :-
    mn_split(Text, Ss),
    findall(S-X, ( member(S, Ss), mn_read_budget(L, S, X) ), Ps0),
    mn_context(L, Ps0, Ps),
    mn_mine_all(Ps, none, Rs).

mn_read_budget(L, S, X) :-
    (   catch(call_with_inference_limit(mn_read(L, S, IR, Ex), 200000000, Lim), _, fail),
        Lim \== inference_limit_exceeded
    ->  X = ir(IR, Ex)
    ;   X = unread
    ).

%% The readable sentences read again as one text, within one budget; where
%% that reads nothing, each sentence's own IR stands.
mn_context(L, Ps0, Ps) :-
    findall(T, ( member(S-ir(_, Ex), Ps0), mn_text_form(S, Ex, T) ), Ts),
    length(Ts, N),
    (   N < 2
    ->  Ps = Ps0
    ;   mn_budget('$mn_text_budget', 400000000, B), mn_text_read(L, Ts, B, IRs)
    ->  mn_put_irs(Ps0, IRs, Ps)
    ;   findall(IR0, member(_-ir(IR0, _), Ps0), Own),
        mn_window_irs(L, Ts, Own, 1, IRs),
        mn_put_irs(Ps0, IRs, Ps)
    ).

mn_budget(K, D, B) :- ( nb_current(K, B0), integer(B0) -> B = B0 ; B = D ).

mn_text_read(L, Ts, B, IRs) :-
    catch(call_with_inference_limit(once(typology_read_text(L, Ts, IRs)), B, Lim), _, fail),
    Lim \== inference_limit_exceeded.

%% Each sentence I with the two before it, then the one before it; its own
%% IR where neither window reads.
mn_window_irs(_, Ts, _, I, []) :- length(Ts, N), I > N, !.
mn_window_irs(L, Ts, Own, I, [IR|IRs]) :-
    mn_budget('$mn_window_budget', 100000000, B),
    (   member(K, [2, 1]), I > K, From is I - K,
        mn_slice(Ts, From, I, W),
        mn_text_read(L, W, B, WIRs)
    ->  last(WIRs, IR)
    ;   nth1(I, Own, IR)
    ),
    I1 is I + 1,
    mn_window_irs(L, Ts, Own, I1, IRs).

mn_slice(Ts, From, To, W) :-
    findall(T, ( between(From, To, J), nth1(J, Ts, T) ), W).

mn_text_form(S, no, S).
mn_text_form(S, yes, T) :- sub_atom(S, B, 1, 0, '!'), sub_atom(S, 0, B, _, T0), atom_concat(T0, '.', T).

mn_put_irs([], _, []).
mn_put_irs([S-unread|Ps0], IRs, [S-unread|Ps]) :- !, mn_put_irs(Ps0, IRs, Ps).
mn_put_irs([S-ir(_, Ex)|Ps0], [IR|IRs], [S-ir(IR, Ex)|Ps]) :- mn_put_irs(Ps0, IRs, Ps).

mn_mine_all([], _, []).
mn_mine_all([S-unread|Ps], _, [S-unread|Rs]) :- !, mn_mine_all(Ps, none, Rs).
mn_mine_all([S-ir(IR, Ex)|Ps], Prev, [S-R|Rs]) :-
    mn_mine_read(IR, Ex, R0),
    (   Prev = q(QS, Q), mn_answers(Q, IR) -> mn_add_note(R0, answers(QS), R) ; R = R0 ),
    (   nonvar(IR), IR = question(_) -> Next = q(S, IR) ; Next = none ),
    mn_mine_all(Ps, Next, Rs).

%% An answer to the question before it: a yes or no to a yes or no
%% question, or a statement the question's clause matches with its
%% question word (and an asking article's noun phrase) left open.
mn_answers(question(C), IR) :-
    nonvar(IR),
    (   ( IR = answer(_, _) ; IR = answer(_, _, _) ) -> \+ mn_wh(C, _)
    ;   mn_wh(C, _), mn_unwh(C, P), \+ \+ P = IR
    ).

mn_unwh(X, _) :- nonvar(X), X = wh(_), !.
mn_unwh(X, np(N, Num, _, _)) :- nonvar(X), X = np(N, Num, D, _), atom(D), memberchk(D, [which, how_many, how_much]), !.
mn_unwh(X, Y) :- compound(X), !, X =.. [F|As], maplist(mn_unwh, As, Bs), Y =.. [F|Bs].
mn_unwh(X, X).

mn_split(Text, Ss) :-
    atom_codes(Text, Cs),
    mn_split_codes(Cs, [], Ss0),
    exclude(==(''), Ss0, Ss).

mn_split_codes([], Acc, [S]) :- !, mn_part(Acc, S).
mn_split_codes([C, N|Cs], Acc, [S|Ss]) :-
    memberchk(C, `.?!`), memberchk(N, [32, 10, 9]), !,
    mn_part([C|Acc], S),
    mn_skip_space(Cs, Cs1),
    mn_split_codes(Cs1, [], Ss).
mn_split_codes([C|Cs], Acc, Ss) :- mn_split_codes(Cs, [C|Acc], Ss).

mn_skip_space([C|Cs], R) :- memberchk(C, [32, 10, 9]), !, mn_skip_space(Cs, R).
mn_skip_space(Cs, Cs).

mn_part(Rev, S) :-
    reverse(Rev, Cs0), mn_drop_space(Cs0, Cs1), reverse(Cs1, R1), mn_drop_space(R1, R2), reverse(R2, Cs),
    atom_codes(S, Cs).

%% ---------------------------------------------------------------------
%% SAYING A RESULT.

mine_say(R, Text) :- mine_say(english, R, Text).

mine_say(L, R, Text) :-
    mn_say(L, R, '', Lines),
    atomic_list_concat(Lines, '\n', Text).

mn_say(L, several(Kind, Rs), Ind, [Head|Lines]) :- !,
    length(Rs, N),
    format(atom(Head), '~wThe sentence has ~d parts, joined by `~w\'.', [Ind, N, Kind]),
    atom_concat(Ind, '    ', Ind1),
    mn_say_parts(Rs, 1, L, Ind1, Lines).
mn_say(L, mined(Form, Fam, Act, As, Ns), Ind, Lines) :-
    mn_form_text(Form, FT),
    format(atom(L1), '~wForm: ~w.', [Ind, FT]),
    mn_family(Fam, FD), ( mn_act(Act, _, AD) -> true ; AD = '' ),
    format(atom(L2), '~wFunction: ~w ~w', [Ind, FD, AD]),
    (   As == []
    ->  format(atom(L3), '~wActions: none.', [Ind]), AL = []
    ;   format(atom(L3), '~wActions:', [Ind]),
        mn_say_actions(As, 1, L, Ind, AL)
    ),
    (   Ns == [] -> NL = []
    ;   maplist(mn_note_text, Ns, NTs), atomic_list_concat(NTs, ', ', NT),
        format(atom(L4), '~wNotes: ~w.', [Ind, NT]), NL = [L4]
    ),
    append([[L1, L2, L3], AL, NL], Lines).

mn_say_parts([], _, _, _, []).
mn_say_parts([R|Rs], I, L, Ind, [H|Lines]) :-
    format(atom(H), '~wPart ~d:', [Ind, I]),
    atom_concat(Ind, '    ', Ind1),
    mn_say(L, R, Ind1, L0),
    I1 is I + 1,
    mn_say_parts(Rs, I1, L, Ind, L1),
    append(L0, L1, Lines).

mn_say_actions([], _, _, _, []).
mn_say_actions([A|As], I, L, Ind, [Line|Lines]) :-
    mn_action_text(L, A, T),
    format(atom(Line), '~w  ~d. ~w', [Ind, I, T]),
    I1 is I + 1,
    mn_say_actions(As, I1, L, Ind, Lines).

mn_form_text(statement, 'a statement').
mn_form_text(question(yes_no), 'a yes/no question').
mn_form_text(question(W), T) :- W \== yes_no, W \== alternative, format(atom(T), 'a question with `~w\'', [W]).
mn_form_text(command, 'a command').
mn_form_text(exclamation, 'an exclamation').
mn_form_text(phrase, 'a phrase with no verb').
mn_form_text(answer, 'an answer').
mn_form_text(question(alternative), 'a question with choices').
mn_form_text(interjection, 'an interjection').
mn_form_text(unknown, 'a shape no rule knows').

mn_note_text(neg, negative) :- !.
mn_note_text(answers(Q), X) :- !, format(atom(X), 'it answers the question before it (~w)', [Q]).
mn_note_text(polite, 'polite (please)') :- !.
mn_note_text(indirect, 'its function is not the function of its form') :- !.
mn_note_text(exclaimed, 'said with force (!)') :- !.
mn_note_text(conditional, 'under a condition') :- !.
mn_note_text(tense(T), X) :- !, mn_tense_word(T, W), format(atom(X), 'the ~w', [W]).
mn_note_text(sub(K), X) :- !, format(atom(X), 'with a clause of `~w\'', [K]).
mn_note_text(interjection(W), X) :- !, format(atom(X), 'after the interjection `~w\'', [W]).
mn_note_text(N, X) :- format(atom(X), '~q', [N]).

mn_tense_word(T, W) :-
    (   atom(T) -> W = T
    ;   T = pass(T0) -> mn_tense_word(T0, W0), atom_concat(W0, ' passive', W)
    ;   T = prog(T0) -> mn_tense_word(T0, W0), atom_concat(W0, ' progressive', W)
    ;   T = modal(M) -> format(atom(W), 'modal `~w\'', [M])
    ;   T = modal_perfect(M) -> format(atom(W), 'modal `~w\' with the perfect', [M])
    ;   format(atom(W), '~q', [T])
    ).

mn_sought_word(person, person). mn_sought_word(thing, thing). mn_sought_word(place, place).
mn_sought_word(time, time). mn_sought_word(reason, reason). mn_sought_word(manner, way).
mn_sought_word(choice, choice). mn_sought_word(quantity, 'number or amount').

mn_action_text(L, when(C, A), T) :- !,
    mn_ir_text(L, C, CT), mn_action_text(L, A, AT),
    format(atom(T), 'When this is true: ~w -- then: ~w', [CT, AT]).
mn_action_text(L, find_answer(S, Q), T) :- !,
    ( mn_sought_word(S, W) -> true ; W = answer ),
    mn_ir_text(L, Q, QT),
    format(atom(T), 'Find the ~w that answers: ~w', [W, QT]).
mn_action_text(_, query(Q), T) :- !, format(atom(T), 'Run this Cocolog query: ~w', [Q]).
mn_action_text(_, reply(K), T) :- !, format(atom(T), 'Answer politely (~w).', [K]).
mn_action_text(_, match_answer(P), T) :- !,
    ( P == pos -> W = yes ; P == neg -> W = no ; W = P ),
    format(atom(T), 'Use the answer (~w) for the question before it.', [W]).
mn_action_text(L, A, T) :-
    A =.. [N, X], mn_action_frame(N, Kind, Pre), !,
    (   Kind == np -> mn_np_text(L, X, XT), format(atom(T), '~w ~w.', [Pre, XT])
    ;   mn_ir_text(L, X, XT), format(atom(T), '~w: ~w', [Pre, XT])
    ).
mn_action_text(_, A, T) :- format(atom(T), '~q', [A]).

mn_action_frame(verify, ir, 'Find whether this is true').
mn_action_frame(find_definition, np, 'Find the definition of').
mn_action_frame(find_explanation, np, 'Find an explanation of').
mn_action_frame(check_feasibility, ir, 'Check whether this is feasible').
mn_action_frame(check_possibility, ir, 'Check whether this is possible').
mn_action_frame(check_availability, np, 'Check the availability of').
mn_action_frame(check_permission, ir, 'Check whether this is allowed').
mn_action_frame(check_truth, np, 'Check the truth of').
mn_action_frame(check_compliance, ir, 'Check that this is done').
mn_action_frame(check_consistency, ir, 'Check that this agrees with the known facts').
mn_action_frame(perform, ir, 'Do this').
mn_action_frame(avoid, ir, 'Do not do this').
mn_action_frame(provide, np, 'Give the speaker').
mn_action_frame(store_fact, ir, 'Keep this as a fact').
mn_action_frame(store_rule, ir, 'Keep this as a rule').
mn_action_frame(store_definition, ir, 'Keep this as a definition').
mn_action_frame(record_commitment, ir, 'Keep this as a plan of the speaker').
mn_action_frame(record_wish, ir, 'Keep this as a wish of the speaker').
mn_action_frame(consider, ir, 'Think about this advice').
mn_action_frame(evaluate, ir, 'Find whether this is a good action').
mn_action_frame(decide_offer, ir, 'Accept or refuse this offer').
mn_action_frame(note_topic, np, 'Note the topic:').
mn_action_frame(note_feeling, ir, 'Note the feeling of the speaker about this').

%% An IR as text: the writer's sentence, else the term.
mn_ir_text(L, IR, T) :-
    (   catch(typology_write(L, IR, T0), _, fail) -> T = T0
    ;   format(atom(T), '~q', [IR])
    ).

%% A noun phrase as text: the writer's phrase, its full stop taken off and
%% its first letter small (a name keeps its capital).
mn_np_text(L, X, T) :-
    (   catch(typology_write(L, phrase(X), T0), _, fail)
    ->  (   sub_atom(T0, B, 1, 0, '.') -> sub_atom(T0, 0, B, _, T1) ; T1 = T0 ),
        (   X = name(_) -> T = T1
        ;   sub_atom(T1, 0, 1, _, F), sub_atom(T1, 1, _, 0, Rest),
            downcase_atom(F, F1), atom_concat(F1, Rest, T)
        )
    ;   format(atom(T), '~q', [X])
    ).

%% ---------------------------------------------------------------------
%% COUNTS: how many IRs of a list have each family and act, the most
%% first. Several parts count once each.

mine_counts(IRs, Counts) :-
    foldl(mn_count_ir, IRs, [], Ks),
    msort(Ks, S),
    mn_runs(S, Rs),
    sort(2, @>=, Rs, Counts0),
    findall(F-A-N, member(F/A-N, Counts0), Counts).

mn_count_ir(IR, K0, K) :-
    mine_ir(IR, R),
    mn_result_keys(R, Ks),
    append(Ks, K0, K).

mn_result_keys(several(_, Rs), Ks) :- !, foldl(mn_keys_acc, Rs, [], Ks).
mn_result_keys(mined(_, F, A, _, _), [F/A]).

mn_keys_acc(R, K0, K) :- mn_result_keys(R, Ks), append(Ks, K0, K).

mn_runs([], []).
mn_runs([X|Xs], [X-N|Rs]) :- mn_take(X, Xs, 1, N, Rest), mn_runs(Rest, Rs).
mn_take(X, [Y|Ys], N0, N, R) :- X == Y, !, N1 is N0 + 1, mn_take(X, Ys, N1, N, R).
mn_take(_, R, N, N, R).

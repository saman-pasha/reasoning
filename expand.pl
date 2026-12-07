%% cocolog -- library(reasoning/expand): the ACTIONS of a mined sentence,
%% EXPANDED (since 1.219.0). The miner (library(reasoning/mine), lesson 10)
%% says what a sentence does and which actions it asks for; the expander
%% hands each action to every TOOL that takes it, calls each of those
%% tools, and gathers all their results.
%%
%%     :- use_module(library(reasoning/expand)).
%%
%%     ?- expand_text(english, 'A calculator is a device. Is a calculator a device?', Out),
%%        expand_say(Out, Text), write(Text).
%%
%% The owner (2026-12-07): "build a tool for any action it means
%% expansion, for any action expander take a tool(s), call them, gather
%% all results".
%%
%% ---- THE PREDICATES ----------------------------------------------------
%%
%%   expand_text(+Lang, +Text, -Out)      mine_sentences/3, then each
%%                                        sentence expanded in turn: Out is
%%                                        [Sentence-X, ...]
%%   expand_mined(+Mined, -X)             a result of mine_ir/2 or
%%                                        mine_text/3 expanded
%%   expand_action(+Action, -expanded(Action, Results))
%%                                        Results is [Tool-Outcome, ...],
%%                                        one for each tool that takes the
%%                                        action, in the order of the tools
%%   expand_tools(-Tools)                 [Name-Description, ...], the tools
%%                                        that are on
%%   expand_register(+Name, +Accepts, +Run)
%%   expand_register(+Name, +Accepts, +Run, +Description)
%%                                        a program's own tool: Accepts is a
%%                                        list of Name/Arity or a closure
%%                                        called with the action; Run a
%%                                        closure called with the action and
%%                                        the outcome (below)
%%   expand_unregister(+Name)             a program's tool taken away, or a
%%                                        built-in tool turned off
%%   expand_enable(+Name)                 a built-in tool turned on again
%%   expand_set(+Option, +Value), expand_get(+Option, -Value)
%%   expand_reset                         the knowledge base, the agenda and
%%                                        the conditions made empty, their
%%                                        numbers from 1 again
%%   expand_kb(-Clauses)                  the knowledge base's clauses, as
%%                                        Cocolog text
%%   expand_agenda(-Items)                item(N, Kind, Text), in order
%%   expand_say(+Out, -Text), expand_say(+Lang, +Out, -Text)
%%                                        the results said in English (the
%%                                        IRs in them written in Lang)
%%
%% ---- AN OUTCOME --------------------------------------------------------
%%
%%   found(Items)      proved(Text), answer(Cocolog, Text), count(N, Answers),
%%                     definition(Word, Sense, Gloss), is_a(Word, Kind, Path),
%%                     consistent, model(Reply)
%%   false(Items)      disproved(Text), conflict(Text)
%%   done(Items)       stored(Cocolog), queued(Kind, Text), reply(Text),
%%                     fired(Expanded)
%%   none(Why)         nothing found: not_known, no_entry, no_logic, ...
%%   waiting(Text)     a condition that is not known to be true yet
%%   error(E)          the tool raised E
%%
%% ---- THE TOOLS ---------------------------------------------------------
%%
%%   kb       a knowledge base of the session: store_fact, store_rule and
%%            store_definition keep level 2's clauses (library(reasoning/
%%            logic)); verify, check_*, find_answer and query prove a claim
%%            or a question against them with a bounded prover (a depth of
%%            12 by default, expand_set(depth, N)). A claim is tried in
%%            each of its logic readings: a generic one (`A calculator is a
%%            device.': device(A) :- calculator(A)) is proved for a new
%%            individual that has the body's properties; an indefinite
%%            one (`Can a calculator draw graphs?') for some individual. A
%%            fact is_not(P) disproves P. A condition that waits (when/2)
%%            is fired by the store that makes it true.
%%   wordnet  WordNet 3.0's nouns (/usr/share/wordnet, or expand_set(
%%            wordnet, Dir)): find_definition and find_explanation give the
%%            glosses of a noun's senses; verify and check_truth of `X is a
%%            Y' follow X's hypernyms to Y.
%%   agenda   what the sentence asks a person or a program to do, kept in
%%            order: perform, avoid, provide, record_commitment,
%%            record_wish, consider, evaluate, decide_offer, note_topic,
%%            note_feeling; reply answers a greeting, a thanks or an
%%            apology.
%%   model    a language model, asked one question an action
%%            (library(reasoning/live)'s call, its cache and its key: OFF
%%            unless expand_set(model, on), so no call is made and no
%%            credit is spent by default; a test's stub is
%%            reason_live_stub(Key, expand, Reply)).
%%
%% A program's tool is called after the built-in ones. A tool that fails
%% gives none(failed), and one that raises gives error(E): every tool that
%% takes an action is in its results.

:- module(expand, [ expand_text/3, expand_mined/2, expand_action/2,
                    expand_tools/1, expand_register/3, expand_register/4, expand_unregister/1, expand_enable/1,
                    expand_set/2, expand_get/2, expand_reset/0,
                    expand_kb/1, expand_kb_save/1, expand_kb_load/1, expand_agenda/1,
                    expand_say/2, expand_say/3 ]).

:- use_module(library(reasoning/typology)).
:- use_module(library(reasoning/logic)).
:- use_module(library(reasoning/mine)).
:- use_module(library(stream)).

:- dynamic '$ex_tool'/4.        % Name, Accepts, Run, Description: a program's
:- dynamic '$ex_off'/1.         % a built-in tool turned off
:- dynamic '$ex_opt'/2.         % Option, Value
:- dynamic '$ex_kb'/4.          % N, Head, Body, Text: the knowledge base
:- dynamic '$ex_agenda'/3.      % N, Kind, IR
:- dynamic '$ex_wait'/3.        % N, Condition, Action
:- dynamic '$ex_count'/1.
:- dynamic '$ex_lastq'/1.       % the claim of the last yes/no question

%% ---- options ---------------------------------------------------------------

ex_default(model, off).
ex_default(depth, 12).
ex_default(answers, 10).
ex_default(senses, 3).
ex_default(lang, english).
ex_default(wordnet, Dir) :-
    (   getenv('WNSEARCHDIR', D0), D0 \== '' -> Dir = D0
    ;   Dir = '/usr/share/wordnet'
    ).

expand_set(O, V) :-
    must_be(atom, O),
    (   ex_default(O, _) -> true ; throw(error(domain_error(expand_option, O), _)) ),
    retractall('$ex_opt'(O, _)),
    assertz('$ex_opt'(O, V)).

expand_get(O, V) :-
    (   '$ex_opt'(O, V0) -> V = V0 ; ex_default(O, V) ).

expand_reset :-
    retractall('$ex_kb'(_, _, _, _)),
    retractall('$ex_agenda'(_, _, _)),
    retractall('$ex_wait'(_, _, _)),
    retractall('$ex_lastq'(_)),
    retractall('$ex_count'(_)).

ex_next(N) :-
    (   retract('$ex_count'(N0)) -> N is N0 + 1 ; N = 1 ),
    assertz('$ex_count'(N)).

%% ---- the tools ---------------------------------------------------------------

%% ex_builtin(Name, Accepts, Run, Description), in the order they are called.
ex_builtin(kb, ex_kb_takes, ex_kb_run,
           'a knowledge base of the session: keeps level 2''s clauses, proves claims and questions against them').
ex_builtin(wordnet, ex_wn_takes, ex_wn_run,
           'WordNet''s nouns: the senses of a noun, and whether a thing is a kind of another').
ex_builtin(agenda, ex_ag_takes, ex_ag_run,
           'what is asked to be done, kept in order; a reply to a greeting, a thanks or an apology').
ex_builtin(model, ex_md_takes, ex_md_run,
           'a language model, asked one question an action (off unless expand_set(model, on))').

expand_tools(Ts) :-
    findall(N-D, ( ex_builtin(N, _, _, D), ex_on(N) ), T1),
    findall(N-D, '$ex_tool'(N, _, _, D), T2),
    append(T1, T2, Ts).

ex_on(model) :- !, \+ '$ex_off'(model), expand_get(model, on).
ex_on(N) :- \+ '$ex_off'(N).

expand_register(Name, Accepts, Run) :-
    expand_register(Name, Accepts, Run, 'a program''s tool').
expand_register(Name, Accepts, Run, Desc) :-
    must_be(atom, Name),
    (   ex_builtin(Name, _, _, _) -> throw(error(permission_error(register, expand_tool, Name), _)) ; true ),
    retractall('$ex_tool'(Name, _, _, _)),
    assertz('$ex_tool'(Name, Accepts, Run, Desc)).

expand_unregister(Name) :-
    (   ex_builtin(Name, _, _, _)
    ->  ( '$ex_off'(Name) -> true ; assertz('$ex_off'(Name)) )
    ;   retractall('$ex_tool'(Name, _, _, _))
    ).

expand_enable(Name) :-
    (   ex_builtin(Name, _, _, _) -> retractall('$ex_off'(Name)) ; throw(error(existence_error(expand_tool, Name), _)) ).

%% The tools that take an action: Name-Run, the built-in ones first.
ex_tools_for(A, Ts) :-
    findall(N-R, ( ex_builtin(N, Acc, R, _), ex_on(N), ex_takes(Acc, A) ), T1),
    findall(N-R, ( '$ex_tool'(N, Acc, R, _), ex_takes(Acc, A) ), T2),
    append(T1, T2, Ts).

ex_takes(Acc, A) :-
    (   is_list(Acc)
    ->  functor(A, N, Ar), memberchk(N/Ar, Acc)
    ;   catch(once(call(Acc, A)), _, fail)
    ).

ex_call(Run, A, O) :-
    catch(( once(call(Run, A, O0)) -> O = O0 ; O = none(failed) ), E, O = error(E)).

%% ---- expanding ---------------------------------------------------------------

expand_action(when(C, A), expanded(when(C, A), Rs)) :- !,
    (   ex_holds(C)
    ->  expand_action(A, X), Rs = [expander-done([fired(X)])]
    ;   ex_next(N), assertz('$ex_wait'(N, C, A)),
        ex_ir_text(C, CT), Rs = [expander-waiting(CT)]
    ).
expand_action(A, expanded(A, Rs)) :-
    ex_tools_for(A, Ts),
    findall(N-O, ( member(N-Run, Ts), ex_call(Run, A, O) ), Rs).

expand_mined(several(K, Ps), several(K, Xs)) :- !,
    maplist(expand_mined, Ps, Xs).
expand_mined(mined(F, Fam, Act, As, Ns), sentence(F, Fam, Act, Xs, Ns)) :- !,
    maplist(expand_action, As, Xs),
    (   F == question(yes_no), member(A, As), ex_question_claim(A, C)
    ->  retractall('$ex_lastq'(_)), assertz('$ex_lastq'(C))
    ;   true
    ).
expand_mined(R, unread(R)).

%% The claim a yes/no question asks about, which `Yes.' or `No.' after it
%% answers.
ex_question_claim(A, C) :-
    A =.. [N, X],
    (   memberchk(N, [verify, check_feasibility, check_possibility, check_permission]) -> C = X
    ;   N == check_availability -> C = copula(present, pos, X, adj([available]))
    ;   N == check_truth -> C = copula(present, pos, X, adj([true]))
    ), !.

expand_text(L, Text, Out) :-
    mine_sentences(L, Text, Rs),
    ex_text(Rs, Out).

ex_text([], []).
ex_text([S-R|Rs], [S-X|Xs]) :-
    expand_mined(R, X),
    ex_text(Rs, Xs).

%% A condition holds where the knowledge base proves it (no other tool is
%% asked: a condition is asked again at every store).
ex_holds(C) :-
    ex_verify(C, found(Is)), memberchk(proved(_, _), Is), !.

%% ---- the knowledge base ------------------------------------------------------

ex_kb_takes(A) :-
    functor(A, N, Ar),
    memberchk(N/Ar, [store_fact/1, store_rule/1, store_definition/1, verify/1, check_truth/1,
                     check_feasibility/1, check_possibility/1, check_availability/1,
                     check_permission/1, check_compliance/1, check_consistency/1,
                     find_answer/2, query/1, match_answer/1]).

ex_kb_run(store_fact(C), O) :- ex_store(C, O).
ex_kb_run(store_rule(C), O) :- ex_store(C, O).
ex_kb_run(store_definition(C), O) :- ex_store(C, O).
ex_kb_run(verify(C), O) :- ex_verify(C, O).
ex_kb_run(check_feasibility(C), O) :- ex_verify_either(C, O).
ex_kb_run(check_possibility(C), O) :- ex_verify_either(C, O).
ex_kb_run(check_permission(C), O) :- ex_verify(C, O).
ex_kb_run(check_compliance(C), O) :- ex_unmodal(C, C1), ex_verify(C1, O).
ex_kb_run(check_truth(NP), O) :- ex_verify(copula(present, pos, NP, adj([true])), O).
ex_kb_run(check_availability(NP), O) :- ex_verify(copula(present, pos, NP, adj([available])), O).
ex_kb_run(check_consistency(C), O) :- ex_consistent(C, O).
ex_kb_run(find_answer(S, Q), O) :- ex_find_answer(S, Q, O).
ex_kb_run(query(Q), O) :- ex_query_text(Q, O).
ex_kb_run(match_answer(P), O) :-
    (   '$ex_lastq'(C)
    ->  (   P == pos -> ex_store(C, O)
        ;   P == neg -> ex_negate(C, C1), ex_store(C1, O)
        ;   O = none(no_answer)
        )
    ;   O = none(no_question)
    ).

%% A claim's clauses: level 2's first logic reading, as Cocolog text, each
%% clause read back as a term.
ex_clauses(C0, Cls) :-
    ex_unref(C0, C),
    catch(once(logic_from_ir(C, U)), _, fail),
    U = utterance(assertion, Items),
    ex_items_clauses(Items, Cls).

ex_items_clauses(Items, Cls) :-
    catch(cocolog_write(utterance(assertion, Items), Text), _, fail),
    ex_split_clauses(Text, Ts),
    findall(T-Cl, ( member(T, Ts), catch(term_to_atom(Cl, T), _, fail) ), Cls),
    Cls \== [].

ex_split_clauses(Text, Ts) :-
    atomic_list_concat(Ps, '.\n', Text),
    findall(T, ( member(P0, Ps), ex_one_line(P0, P1), P1 \== '', ex_drop_stop(P1, T) ), Ts).

ex_one_line(A, T) :-
    atomic_list_concat(Ls0, '\n', A),
    findall(L, ( member(L0, Ls0), ex_trim(L0, L), L \== '' ), Ls),
    atomic_list_concat(Ls, ' ', T).

ex_drop_stop(P, T) :- ( sub_atom(P, B, 1, 0, '.') -> sub_atom(P, 0, B, 1, T) ; T = P ).

ex_trim(A, T) :-
    atom_codes(A, Cs0), ex_strip(Cs0, Cs1),
    reverse(Cs1, R0), ex_strip(R0, R1), reverse(R1, Cs),
    atom_codes(T, Cs).

ex_strip([C|Cs], R) :- C =< 32, !, ex_strip(Cs, R).
ex_strip(Cs, Cs).

ex_store(C, O) :-
    (   ex_clauses(C, Cls)
    ->  findall(S, ( member(T-Cl, Cls), ex_clause_parts(Cl, H, B), atom_concat(T, '.', T1),
                         (   '$ex_kb'(N0, H0, B0, _), N0 \== hyp, (H0 :- B0) =@= (H :- B)
                         ->  S = known(T1)
                         ;   ex_next(N), assertz('$ex_kb'(N, H, B, T1)), S = stored(T1)
                         ) ), Ss),
        ex_fire_waits(Fs),
        append(Ss, Fs, Done),
        O = done(Done)
    ;   O = none(no_logic)
    ).

ex_clause_parts((H :- B), H, B) :- !.
ex_clause_parts(H, H, true).

%% The conditions that wait, fired by what is known now (each once).
ex_fire_waits(Fs) :-
    findall(N-C-A, '$ex_wait'(N, C, A), Ws),
    ex_fire(Ws, Fs).

ex_fire([], []).
ex_fire([N-C-A|Ws], Fs) :-
    (   '$ex_wait'(N, C, A), ex_holds(C)
    ->  retractall('$ex_wait'(N, _, _)),
        expand_action(A, X), Fs = [fired(X)|Fs1]
    ;   Fs = Fs1
    ),
    ex_fire(Ws, Fs1).

%% The bounded prover over the knowledge base. A goal of one argument whose
%% name is a noun holds of a constant of that noun (`dog(the(dog))').
ex_prove(G) :- expand_get(depth, D), ex_prove(G, D).

ex_prove(true, _) :- !.
ex_prove((A, B), D) :- !, ex_prove(A, D), ex_prove(B, D).
ex_prove((A ; B), D) :- !, ( ex_prove(A, D) ; ex_prove(B, D) ).
ex_prove(\+ A, D) :- !, \+ ex_prove(A, D).
ex_prove(G, _) :- ex_kind_goal(G).
ex_prove(G, D) :-
    D > 0, D1 is D - 1,
    '$ex_kb'(_, G, B, _),
    ex_prove(B, D1).

ex_kind_goal(G) :-
    compound(G), functor(G, N, 1), arg(1, G, X),
    (   nonvar(X) -> ex_const_noun(X, N)
    ;   findall(C, ( '$ex_kb'(_, H, _, _), ex_sub_const(H, C), ex_const_noun(C, N) ), Cs0),
        sort(Cs0, Cs), member(X, Cs)
    ).

ex_const_noun(the(T), N) :- ex_noun_of(T, N).
ex_const_noun(a(T), N) :- ex_noun_of(T, N).
ex_noun_of(T, N) :- ( T = pl(T0) -> ex_noun_of(T0, N) ; atom(T) -> T == N ; T = of(T0, _) -> ex_noun_of(T0, N) ).

ex_sub_const(T, C) :- compound(T), ( ( T = the(_) ; T = a(_) ) -> C = T ; arg(_, T, A), ex_sub_const(A, C) ).

%% A claim's goals in each logic reading: a fact's an indefinite constant
%% a(T) made a variable (some individual), a generic reading's a rule.
%% A pronoun the text linked to a noun (pron(3, sg, ref(calculator)): `It
%% can draw graphs.' after `A calculator is a device.') is that noun,
%% indefinite, for level 2 has no form for the link; the `it' of a verb of
%% weather (`It rains.') is no thing's.
ex_unref(X, X) :- var(X), !.
ex_unref(X, Y) :-
    compound(X), X =.. [clause, V, T, P, S|R], atom(V), ex_weather(V),
    nonvar(S), S = pron(Pe, N, K), nonvar(K), K = ref(_), !,
    ex_unref_list(R, R1), Y =.. [clause, V, T, P, pron(Pe, N, n)|R1].
ex_unref(pron(_, N, K), np(M, N, indef, [])) :- nonvar(K), K = ref(M), atom(M), !.
ex_unref(X, Y) :- compound(X), !, X =.. [F|As], ex_unref_list(As, Bs), Y =.. [F|Bs].
ex_unref(X, X).

ex_unref_list([], []).
ex_unref_list([X|Xs], [Y|Ys]) :- ex_unref(X, Y), ex_unref_list(Xs, Ys).

ex_weather(V) :- memberchk(V, [rain, snow, hail, sleet, drizzle, thunder, pour, freeze, storm]).

ex_readings(C0, Rs) :-
    ex_unref(C0, C),
    findall(R, ( catch(once(findnsols(4, U, logic_from_ir(C, U), Us)), _, Us = []),
                 member(utterance(assertion, Items), Us),
                 ex_reading(Items, R) ), Rs0),
    ex_dedup(Rs0, Rs).

ex_reading(Items, R) :-
    ex_items_clauses(Items, Cls),
    (   member(_-(_ :- _), Cls)
    ->  member(_-(H :- B), Cls), R = rule(H, B)
    ;   findall(G, member(_-G, Cls), Gs0),
        ex_indef_vars(Gs0, Gs),
        ex_conj(Gs, G), R = goal(G)
    ).

ex_dedup([], []).
ex_dedup([R|Rs], [R|Ds]) :- exclude(=@=(R), Rs, Rs1), ex_dedup(Rs1, Ds).

ex_indef_vars(Gs0, Gs) :- ex_indef(Gs0, Gs, [], _).

ex_indef(T, V, M0, M) :-
    (   var(T) -> V = T, M = M0
    ;   T = a(_) -> ( memberchk(T-V0, M0) -> V = V0, M = M0 ; M = [T-V|M0] )
    ;   is_list(T) -> ex_indef_list(T, V, M0, M)
    ;   compound(T) -> T =.. [F|As], ex_indef_list(As, Vs, M0, M), V =.. [F|Vs]
    ;   V = T, M = M0
    ).
ex_indef_list([], [], M, M).
ex_indef_list([X|Xs], [Y|Ys], M0, M) :- ex_indef(X, Y, M0, M1), ex_indef_list(Xs, Ys, M1, M).

ex_conj([], true).
ex_conj([G], G) :- !.
ex_conj([G|Gs], (G, C)) :- ex_conj(Gs, C).

%% A reading proved, and how: a goal as it is (the fact proved, its
%% variables bound), a rule for a new individual, the body's facts kept
%% while the head is proved (and taken back after).
ex_reading_proved(goal(G), fact(Code)) :- ex_prove(G), !, ex_goal_code(G, Code).
ex_reading_proved(rule(H, B), rule(Code)) :-
    ex_goal_code((H :- B), Code),
    copy_term(H-B, H1-B1),
    term_variables(H1-B1, Vs), ex_new_individuals(Vs, 1),
    ex_conj_list(B1, Bs),
    setup_call_cleanup(forall(member(F, Bs), assertz('$ex_kb'(hyp, F, true, ''))),
                       once(ex_prove(H1)),
                       retractall('$ex_kb'(hyp, _, _, _))).

ex_new_individuals([], _).
ex_new_individuals([V|Vs], I) :- V = new(I), I1 is I + 1, ex_new_individuals(Vs, I1).

ex_conj_list((A, B), L) :- !, ex_conj_list(A, LA), ex_conj_list(B, LB), append(LA, LB, L).
ex_conj_list(true, []) :- !.
ex_conj_list(A, [A]).

ex_verify(C, O) :-
    ex_readings(C, Rs),
    (   Rs == [] -> O = none(no_logic)
    ;   member(R, Rs), ex_reading_proved(R, How)
    ->  ex_ir_text(C, T), O = found([proved(T, How)])
    ;   member(R, Rs), ex_reading_denied(R, G)
    ->  ex_ir_text(C, T), ex_goal_code(G, Code), O = false([disproved(T, fact(Code))])
    ;   O = none(not_known)
    ).

%% A claim is denied where the knowledge base holds is_not of it, or the
%% claim is itself is_not(P) and P is proved.
ex_reading_denied(goal(G), D) :-
    ex_conj_list(G, Gs),
    member(G1, Gs),
    (   G1 = is_not(P) -> ex_prove(P), D = P
    ;   ex_prove(is_not(G1)), D = is_not(G1)
    ), !.

%% can, may and could: the claim with its modal, or done without it.
ex_verify_either(C, O) :-
    ex_verify(C, O1),
    (   O1 = found(_) -> O = O1
    ;   ex_unmodal(C, C1), C1 \== C, ex_verify(C1, O2), O2 = found(_) -> O = O2
    ;   O = O1
    ).

ex_unmodal(C, C1) :-
    (   C =.. [clause, V, T|Rest], nonvar(T), ex_modal_tense(T) -> C1 =.. [clause, V, present|Rest]
    ;   C =.. [copula, T|Rest], nonvar(T), ex_modal_tense(T) -> C1 =.. [copula, present|Rest]
    ;   C1 = C
    ).
ex_modal_tense(modal(_)).
ex_modal_tense(conditional).
ex_modal_tense(future).

ex_negate(C, C1) :-
    (   C =.. [clause, V, T, pos|Rest] -> C1 =.. [clause, V, T, neg|Rest]
    ;   C =.. [copula, T, pos|Rest] -> C1 =.. [copula, T, neg|Rest]
    ;   C =.. [exist, T, pos|Rest] -> C1 =.. [exist, T, neg|Rest]
    ;   C1 = C
    ).

%% A claim agrees with what is known where its denial is not proved: for
%% a rule, its head's denial for a new individual of its body.
ex_consistent(C, O) :-
    ex_readings(C, Rs),
    (   Rs == [] -> O = none(no_logic)
    ;   member(R, Rs), ex_conflict(R, G)
    ->  ex_goal_code(G, Code), ex_code_english(Code, T), O = false([conflict(T, Code)])
    ;   O = found([consistent])
    ).

ex_conflict(goal(G), G1) :-
    ex_conj_list(G, Gs), member(G0, Gs),
    (   G0 = is_not(P) -> ex_prove(P), G1 = P
    ;   ex_prove(is_not(G0)), G1 = is_not(G0)
    ), !.
ex_conflict(rule(H, B), is_not(H)) :- ex_reading_proved(rule(is_not(H), B), _).

%% A question word's answers: level 2's query of the question, every
%% answer the prover finds (expand_set(answers, N) at most), each written
%% in English. `how many' and `how much' count them.
ex_find_answer(S, Q, O) :-
    (   S == quantity -> ex_count(Q, O)
    ;   ex_question_goal(Q, G)
    ->  ex_answers(G, O)
    ;   O = none(no_logic)
    ).

ex_question_goal(Q0, G) :-
    ex_unref(Q0, Q),
    catch(once(logic_from_ir(Q, U)), _, fail),
    U = utterance(question, [query(P)]),
    catch(cocolog_write(utterance(question, [query(P)]), T0), _, fail),
    ex_query_goal(T0, G).

ex_query_goal(T0, G) :-
    ex_trim(T0, T1),
    ( atom_concat('?- ', T2, T1) -> true ; T2 = T1 ),
    ex_drop_stop(T2, T3),
    catch(term_to_atom(G, T3), _, fail).

ex_query_text(Q, O) :-
    (   ex_query_goal(Q, G) -> ex_answers(G, O) ; O = none(no_query) ).

ex_answers(G, O) :-
    expand_get(answers, Max),
    findall(G, ex_prove(G), Gs0),
    ex_dedup(Gs0, Gs1),
    ex_take(Max, Gs1, Gs),
    (   Gs == []
    ->  (   ground(G), ex_prove(is_not(G))
        ->  ex_goal_code(G, C0), ex_code_english(C0, T0), ex_goal_code(is_not(G), C1),
            O = false([disproved(T0, fact(C1))])
        ;   O = none(not_known)
        )
    ;   findall(answer(Code, T), ( member(G1, Gs), ex_goal_code(G1, Code), ex_answer_text(G1, T) ), As),
        O = found(As)
    ).

ex_take(N, L, T) :- length(L, Len), ( Len =< N -> T = L ; length(T, N), append(T, _, L) ).

%% `How many dogs bark?': the question's clause with an indefinite noun
%% phrase where `how many' stood, its individuals counted.
ex_count(question(C), O) :- !, ex_count(C, O).
ex_count(C, O) :-
    ex_how_indef(C, C1, Hole),
    (   ex_readings(C1, Rs), member(goal(G), Rs)
    ->  term_variables(G, Vs),
        findall(Vs, ex_prove(G), Ss0), sort(Ss0, Ss),
        length(Ss, N),
        findall(answer(Code, T), ( member(Vs1, Ss), copy_term(Vs-G, Vs1-G1), ex_goal_code(G1, Code), ex_answer_text(G1, T) ), As0),
        expand_get(answers, Max), ex_take(Max, As0, As),
        O = found([count(N, Hole)|As])
    ;   O = none(no_logic)
    ).

ex_how_indef(T, T1, D) :-
    (   compound(T), T = np(N, Nb, D0, Ms), memberchk(D0, [how_many, how_much])
    ->  D = D0, ( D0 == how_many -> T1 = np(N, Nb, indef, Ms) ; T1 = np(N, Nb, mass, Ms) )
    ;   compound(T) -> T =.. [F|As], ex_how_list(As, Bs, D), T1 =.. [F|Bs]
    ;   fail
    ).
ex_how_list([A|As], [B|As], D) :- ex_how_indef(A, B, D), !.
ex_how_list([A|As], [A|Bs], D) :- ex_how_list(As, Bs, D).

ex_goal_code((H :- B), Code) :- !,
    copy_term(H-B, H1-B1), numbervars(H1-B1, 0, _),
    format(atom(Code), '~W :- ~W.', [H1, [quoted(true), numbervars(true), spacing(next_argument)],
                                     B1, [quoted(true), numbervars(true), spacing(next_argument)]]).
ex_goal_code(G, Code) :-
    copy_term(G, G1), numbervars(G1, 0, _),
    format(atom(Code), '~W.', [G1, [quoted(true), numbervars(true), spacing(next_argument)]]).

%% An answer in English: each goal of it but those that only name an
%% individual's kind (dog(the(dog))), each written alone.
ex_answer_text(G, T) :-
    ex_conj_list(G, Gs0),
    exclude(ex_kind_only, Gs0, Gs1),
    ( Gs1 == [] -> Gs = Gs0 ; Gs = Gs1 ),
    findall(T1, ( member(G1, Gs), ex_goal_code(G1, C1), ex_code_english(C1, T1) ), Ts),
    atomic_list_concat(Ts, ' ', T).

ex_kind_only(G) :- compound(G), functor(G, N, 1), arg(1, G, X), nonvar(X), ex_const_noun(X, N).

ex_code_english(Code, T) :-
    expand_get(lang, L),
    (   catch(logic_translate(cocolog, L, Code, T0), _, fail) -> T = T0 ; T = Code ).


%% ---- WordNet -----------------------------------------------------------------

ex_wn_takes(A) :-
    (   A = find_definition(X) ; A = find_explanation(X) ), !,
    ex_np_word(X, _).
ex_wn_takes(A) :-
    (   A = verify(C) ; A = check_truth(C) ), !,
    ex_isa_claim(C, _, _).

ex_wn_run(find_definition(X), O) :- ex_wn_define(X, O).
ex_wn_run(find_explanation(X), O) :- ex_wn_define(X, O).
ex_wn_run(verify(C), O) :- ex_wn_isa(C, O).
ex_wn_run(check_truth(C), O) :- ex_wn_isa(C, O).

ex_np_word(np(N, _, _, _), N) :- atom(N), !.
ex_np_word(name(N), N) :- atom(N), !.
ex_np_word(N, N) :- atom(N), N \== none.

%% `X is a Y', `X is the Y', `Xs are Ys': the two nouns.
ex_isa_claim(C, X, Y) :-
    compound(C), C = copula(T, P, S, Pr),
    nonvar(T), P == pos,
    ex_np_word(S, X), nonvar(Pr), Pr = np(Y, _, _, _), atom(Y).

ex_wn_dir(Dir) :-
    expand_get(wordnet, Dir),
    atom_concat(Dir, '/index.noun', F), exists_file(F).

ex_wn_define(X, O) :-
    (   \+ ex_wn_dir(_) -> O = none(no_wordnet)
    ;   ex_np_word(X, W), ex_wn_offsets(W, Offs), Offs \== []
    ->  expand_get(senses, Max),
        findall(definition(W, I, G), ( nth1(I, Offs, Off), I =< Max, ex_wn_synset(Off, _, _, G) ), Ds),
        O = found(Ds)
    ;   O = none(no_entry)
    ).

ex_wn_isa(C, O) :-
    ex_isa_claim(C, X, Y),
    (   \+ ex_wn_dir(_) -> O = none(no_wordnet)
    ;   ex_wn_offsets(X, Offs), Offs \== []
    ->  (   ex_wn_path(Offs, Y, Path)
        ->  O = found([is_a(X, Y, Path)])
        ;   O = none(not_a_kind)
        )
    ;   O = none(no_entry)
    ).

%% The synsets of a noun: its index line found by halving the file.
ex_wn_offsets(W0, Offs) :-
    ex_wn_dir(Dir),
    downcase_atom(W0, W),
    atom_concat(Dir, '/index.noun', F),
    size_file(F, Size),
    setup_call_cleanup(open(F, read, S), ex_wn_find(S, W, 0, Size, Line), close(S)),
    Line \== none,
    ex_fields(Line, Fs),
    Fs = [_, _, SC, PC|Rest],
    atom_number(SC, NS), atom_number(PC, NP),
    length(Ptrs, NP), append(Ptrs, [_, _|OffsS], Rest),
    length(OffsS, NS0), NS0 >= NS,
    findall(Off, ( member(OS, OffsS), OS \== '', atom_number(OS, Off) ), Offs).

%% A line's fields, split at its spaces, each an atom.
ex_fields(Line, Fs) :-
    split_string(Line, ' ', '', Ss),
    findall(A, ( member(S, Ss), atom_string(A, S) ), Fs).

ex_wn_find(S, Key, Lo, Hi, Line) :-
    Hi - Lo > 8192, !,
    Mid is (Lo + Hi) // 2,
    stream_seek(S, Mid), read_line_to_string(S, _),
    read_line_to_string(S, L),
    (   L == end_of_file -> ex_wn_find(S, Key, Lo, Mid, Line)
    ;   ex_wn_key(L, K), K @< Key -> ex_wn_find(S, Key, Mid, Hi, Line)
    ;   ex_wn_find(S, Key, Lo, Mid, Line)
    ).
ex_wn_find(S, Key, Lo, _, Line) :-
    stream_seek(S, Lo),
    ( Lo > 0 -> read_line_to_string(S, _) ; true ),
    ex_wn_scan(S, Key, Line).

ex_wn_scan(S, Key, Line) :-
    read_line_to_string(S, L),
    (   L == end_of_file -> Line = none
    ;   ex_wn_key(L, K),
        (   K == Key -> Line = L
        ;   K @> Key, \+ sub_string(L, 0, 1, _, ' ') -> Line = none
        ;   ex_wn_scan(S, Key, Line)
        )
    ).

ex_wn_key(L, K) :-
    (   sub_string(L, B, _, _, ' ') -> sub_string(L, 0, B, _, K0) ; K0 = L ),
    atom_string(K, K0).

%% A synset of data.noun: its words, its hypernyms and its gloss.
ex_wn_synset(Off, Words, Hypers, Gloss) :-
    ex_wn_dir(Dir),
    atom_concat(Dir, '/data.noun', F),
    setup_call_cleanup(open(F, read, S), ( stream_seek(S, Off), read_line_to_string(S, L) ), close(S)),
    (   sub_string(L, B, _, A, ' | ') -> sub_string(L, 0, B, _, Head), sub_string(L, _, A, 0, G0)
    ;   Head = L, G0 = ''
    ),
    atom_string(G1, G0), ex_trim(G1, Gloss),
    ex_wn_words(Head, Words, Hypers).

ex_wn_words(Head, Words, Hypers) :-
    ex_fields(Head, [_, _, _, WC|Rest]),
    atom_concat('0x', WC, Hex), atom_number(Hex, NW),
    N2 is NW * 2, length(WL, N2), append(WL, [PC|Ptrs], Rest),
    findall(W, ( nth1(I, WL, W0), I mod 2 =:= 1, downcase_atom(W0, W) ), Words),
    atom_number(PC, NP),
    ex_wn_ptrs(NP, Ptrs, Hypers).

ex_wn_ptrs(0, _, []) :- !.
ex_wn_ptrs(N, [Sym, OffS, Pos, _|Rest], Hs) :-
    N1 is N - 1,
    (   memberchk(Sym, ['@', '@i']), Pos == n -> atom_number(OffS, Off), Hs = [Off|Hs1] ; Hs = Hs1 ),
    ex_wn_ptrs(N1, Rest, Hs1).

%% A path up the hypernyms from one of X's senses to a synset with the word
%% Y (twelve steps at most), each step named by its synset's first word.
ex_wn_path(Offs, Y, Path) :-
    member(Off, Offs),
    ex_wn_up([Off], Y, 12, [], Rev), !,
    reverse(Rev, Path0), Path = Path0.

ex_wn_up([Off|_], Y, _, Seen, [W|Seen]) :-
    ex_wn_synset(Off, Ws, _, _), memberchk(Y, Ws), !, Ws = [W|_].
ex_wn_up([Off|Offs], Y, D, Seen, Path) :-
    D > 0, D1 is D - 1,
    ex_wn_synset(Off, Ws, Hs, _), Ws = [W|_],
    (   member(H, Hs), ex_wn_up([H], Y, D1, [W|Seen], Path)
    ->  true
    ;   ex_wn_up(Offs, Y, D, Seen, Path)
    ).

%% ---- the agenda --------------------------------------------------------------

ex_ag_takes(A) :-
    functor(A, N, 1),
    memberchk(N, [perform, avoid, provide, record_commitment, record_wish, consider, evaluate,
                  decide_offer, note_topic, note_feeling, reply]).

ex_ag_run(reply(K), done([reply(T)])) :- !, ex_reply(K, T).
ex_ag_run(A, done([queued(K, T)])) :-
    A =.. [K, X],
    ex_next(N), assertz('$ex_agenda'(N, K, X)),
    ex_ir_text(X, T).

ex_reply(greeting, 'Hello.').
ex_reply(thanks, 'You are welcome.').
ex_reply(apology, 'That is all right.').

expand_agenda(Is) :-
    findall(item(N, K, T), ( '$ex_agenda'(N, K, X), ex_ir_text(X, T) ), Is).

expand_kb(Ts) :-
    findall(T, ( '$ex_kb'(N, _, _, T), N \== hyp ), Ts).

%% The knowledge base kept in a file of Cocolog, a clause a line, and read
%% back (its clauses after the ones the session holds).
expand_kb_save(File) :-
    expand_kb(Ts),
    setup_call_cleanup(open(File, write, O), forall(member(T, Ts), format(O, "~w~n", [T])), close(O)).

expand_kb_load(File) :-
    read_file_to_codes(File, Cs), atom_codes(A, Cs),
    atomic_list_concat(Ls, '\n', A),
    forall(( member(L0, Ls), ex_trim(L0, L), L \== '', ex_drop_stop(L, T0), catch(term_to_atom(Cl, T0), _, fail) ),
           ( ex_clause_parts(Cl, H, B), atom_concat(T0, '.', T1), ex_next(N), assertz('$ex_kb'(N, H, B, T1)) )).
%% ---- the model ---------------------------------------------------------------

ex_md_takes(A) :-
    functor(A, N, Ar),
    memberchk(N/Ar, [find_definition/1, find_explanation/1, find_answer/2, verify/1, check_truth/1,
                     check_feasibility/1, check_possibility/1, check_availability/1, check_permission/1,
                     evaluate/1, consider/1, decide_offer/1]).

ex_md_run(A, O) :-
    (   ex_md_ready
    ->  ex_action_text(A, T),
        format(atom(U), 'A program read a sentence and has this task: ~w Answer in one or two short sentences of plain English.', [T]),
        (   lv_ask(expand, 'You help a reasoning program. You answer briefly and plainly.', U, Reply)
        ->  ex_trim(Reply, R), O = found([model(R)])
        ;   O = none(no_reply)
        )
    ;   O = none(no_model)
    ).

ex_md_ready :-
    catch(( use_module(library(reasoning/reason)), use_module(library(reasoning/live)) ), _, fail),
    catch(reason_live_ready, _, fail).

%% ---- texts -------------------------------------------------------------------

ex_ir_text(X, T) :-
    expand_get(lang, L),
    (   atom(X) -> T = X
    ;   ( X = np(_, _, _, _) ; X = name(_) ), catch(mn_np_text(L, X, T0), _, fail) -> T = T0
    ;   catch(mn_ir_text(L, X, T0), _, fail) -> T = T0
    ;   format(atom(T), '~q', [X])
    ).

ex_action_text(A, T) :-
    expand_get(lang, L),
    (   catch(mn_action_text(L, A, T0), _, fail) -> T = T0 ; format(atom(T), '~q', [A]) ).

expand_say(Out, Text) :- expand_say(english, Out, Text).

expand_say(L, Out, Text) :-
    expand_get(lang, L0),
    setup_call_cleanup(expand_set(lang, L),
                       ( ex_say_out(Out, Lines0) -> Lines = Lines0 ; Lines = ['(nothing to say)'] ),
                       expand_set(lang, L0)),
    atomic_list_concat(Lines, '\n', Text).

ex_say_out(Out, Lines) :-
    (   is_list(Out)
    ->  findall(Ls, ( member(S-X, Out), ex_say_x(X, '  ', Ls0), Ls = [S|Ls0] ), LLs)
    ;   ex_say_x(Out, '', Ls), LLs = [Ls]
    ),
    append(LLs, Lines).

ex_say_x(sentence(_, _, Act, Xs, _), Ind, [L1|Ls]) :- !,
    (   mine_acts(As), memberchk(Act-_-D, As) -> true ; D = '' ),
    format(atom(L1), '~w~q: ~w', [Ind, Act, D]),
    ex_say_actions(Xs, 1, Ind, Ls).
ex_say_x(several(K, Xs), Ind, [L1|Ls]) :- !,
    length(Xs, N),
    format(atom(L1), '~w~d parts, joined by `~w''', [Ind, N, K]),
    atom_concat(Ind, '  ', Ind1),
    findall(L, ( member(X, Xs), ex_say_x(X, Ind1, L) ), LLs), append(LLs, Ls).
ex_say_x(unread(R), Ind, [L]) :- !, format(atom(L), '~w~w', [Ind, R]).
ex_say_x(expanded(A, Rs), Ind, Ls) :- ex_say_actions([expanded(A, Rs)], 1, Ind, Ls).

ex_say_actions([], _, _, []).
ex_say_actions([expanded(A, Rs)|Xs], I, Ind, Lines) :-
    ex_action_text(A, T),
    format(atom(L1), '~w~d. ~w', [Ind, I, T]),
    atom_concat(Ind, '   ', Ind1),
    (   Rs == []
    ->  format(atom(L2), '~wno tool takes it', [Ind1]), Ls = [L2]
    ;   findall(L, ( member(N-O, Rs), once(ex_say_outcome(N, O, Ind1, L0)), member(L, L0) ), Ls)
    ),
    I1 is I + 1,
    ex_say_actions(Xs, I1, Ind, Rest),
    append([[L1], Ls, Rest], Lines).

ex_say_outcome(N, found(Is), Ind, Ls) :- !, ex_say_items(N, Is, Ind, Ls).
ex_say_outcome(N, false(Is), Ind, Ls) :- !, ex_say_items(N, Is, Ind, Ls).
ex_say_outcome(N, done(Is), Ind, Ls) :- !, ex_say_items(N, Is, Ind, Ls).
ex_say_outcome(N, none(Why), Ind, [L]) :- !, once(ex_why(Why, W)), format(atom(L), '~w~w: ~w', [Ind, N, W]).
ex_say_outcome(N, waiting(T), Ind, [L]) :- !, format(atom(L), '~w~w: waiting until this is true: ~w', [Ind, N, T]).
ex_say_outcome(N, error(E), Ind, [L]) :- !, format(atom(L), '~w~w: an error: ~q', [Ind, N, E]).
ex_say_outcome(N, O, Ind, [L]) :- format(atom(L), '~w~w: ~q', [Ind, N, O]).

ex_say_items(_, [], _, []).
ex_say_items(N, [fired(X)|Is], Ind, Ls) :- !,
    format(atom(L1), '~w~w: a condition is true now, so:', [Ind, N]),
    atom_concat(Ind, '   ', Ind1),
    ex_say_x(X, Ind1, L2),
    ex_say_items(N, Is, Ind, L3),
    append([[L1], L2, L3], Ls).
ex_say_items(N, [I|Is], Ind, [L|Ls]) :-
    once(ex_item_text(I, T)),
    format(atom(L), '~w~w: ~w', [Ind, N, T]),
    ex_say_items(N, Is, Ind, Ls).

ex_item_text(proved(T, How), X) :- ex_how_text(How, H), format(atom(X), 'true: ~w (~w)', [T, H]).
ex_item_text(disproved(T, How), X) :- ex_how_text(How, H), format(atom(X), 'false: ~w (~w)', [T, H]).
ex_item_text(conflict(T, C), X) :- format(atom(X), 'it disagrees with a known fact: ~w (~w)', [T, C]).
ex_item_text(consistent, 'it agrees with the known facts').
ex_item_text(answer(_, T), X) :- format(atom(X), 'an answer: ~w', [T]).
ex_item_text(count(N, _), X) :- format(atom(X), 'the number: ~d', [N]).
ex_item_text(definition(W, I, G), X) :- format(atom(X), '~w, sense ~d: ~w', [W, I, G]).
ex_item_text(is_a(W, K, P), X) :-
    atomic_list_concat(P, ' > ', PT),
    format(atom(X), 'true: a ~w is a kind of ~w (~w)', [W, K, PT]).
ex_item_text(model(R), X) :- format(atom(X), 'the model says: ~w', [R]).
ex_item_text(stored(T), X) :- format(atom(X), 'kept: ~w', [T]).
ex_item_text(queued(K, T), X) :- format(atom(X), 'on the agenda (~w): ~w', [K, T]).
ex_item_text(reply(T), X) :- format(atom(X), 'the reply: ~w', [T]).
ex_item_text(known(T), X) :- format(atom(X), 'known already: ~w', [T]).
ex_item_text(I, X) :- format(atom(X), '~q', [I]).

ex_how_text(fact(C), T) :- format(atom(T), 'shown by ~w', [C]).
ex_how_text(rule(C), T) :- format(atom(T), 'shown for any individual of ~w', [C]).

ex_why(not_known, 'nothing known proves it or its denial').
ex_why(no_logic, 'level 2 has no logic form for it').
ex_why(no_entry, 'no entry').
ex_why(no_wordnet, 'WordNet''s files are not there').
ex_why(not_a_kind, 'no path up its hypernyms reaches it').
ex_why(no_question, 'no question before it').
ex_why(no_query, 'no query').
ex_why(no_model, 'no model (expand_set(model, on), and a key or a stub)').
ex_why(no_reply, 'the model gave no reply').
ex_why(failed, 'the tool failed').
ex_why(W, T) :- format(atom(T), '~q', [W]).

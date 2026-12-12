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
%%   expand_handle(+Key, +Closure)        (since 1.223.0) the do tool's
%%                                        handler for a verb's meaning, or
%%                                        for provide: call(Closure, IR,
%%                                        Said) does it and binds Said to
%%                                        what it says it did
%%   expand_unhandle(+Key)                a handler taken away
%%   expand_revise(+Out, -Changes)        (since 1.224.0) each question
%%                                        and claim of a text expanded
%%                                        earlier asked again against the
%%                                        knowledge base as it is now:
%%                                        changed(Sentence, Action, Was,
%%                                        Now) for each result that changed
%%   expand_say_changes(+Changes, -Text)  the changes said in English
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
%%                     consistent, model(Reply), checked(Verdict, Sentence)
%%   false(Items)      disproved(Text), conflict(Text), prohibited(Text)
%%   done(Items)       stored(Cocolog), alternative(Cocolog), queued(Kind,
%%                     Text), reply(Text), fired(Expanded), performed(Text,
%%                     Said), provided(Text, Said)
%%   none(Why)         nothing found: not_known, no_entry, no_logic, ...
%%   waiting(Text)     a condition that is not known to be true yet
%%   error(E)          the tool raised E
%%
%% ---- INTEGRITY (since 1.224.0) -----------------------------------------
%%
%% The results of one action are SIBLINGS. Where two tools or more take
%% an action, their results are MERGED into one more result, merged-M, put
%% last (expand_set(merge, off) turns it off):
%%
%%   a claim's (verify, check_*):
%%     agreed(V, Tools, Silent)    every tool that answered says V (true or
%%                                 false); Silent the tools that did not
%%     disputed(V, For, Against)   they differ: V is the most trusted
%%                                 tool's (undecided where two of one trust
%%                                 differ)
%%     unknown(Silent)             no tool answered
%%   a question's (find_answer, find_definition, find_explanation, query):
%%     answers([answer(Text, Tools), ...])
%%                                 each answer once, with the tools that
%%                                 gave it: the ones more tools gave first,
%%                                 then the more trusted; a model's reply
%%                                 the knowledge base disagrees with is no
%%                                 answer but refuted(Sentence); answers
%%                                 whose code is a number are one where the
%%                                 number is (since 1.225.0), and two tools
%%                                 that give two numbers are disputed(N,
%%                                 For, Against), N the most trusted one's
%%
%% The trust: number and clock (worked out), then kb (what the text said)
%% and do, then wordnet and a program's tools, then the model.
%%
%% The actions of one sentence are siblings too: where a statement is
%% stored and its check of consistency finds a known fact it disagrees
%% with, the knowledge base is REVISED (revised-done([withdrawn(Text,
%% Which)]) after the check's results): by expand_set(revise, newest), the
%% default, the older fact is withdrawn; by oldest, the new one; by keep,
%% both stay (revised-none(kept_both)). A conflict no stored fact's head
%% matches (one a rule or an adjunct entails) is none(not_withdrawn).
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
%%            is fired by the store that makes it true. Since 1.221.0: a
%%            fact also says what it holds inside an adjunct (`The dog
%%            barked yesterday.': the dog barked), a perfect the past, a
%%            reason given with because (both clauses), and one name what
%%            the other says where same(X, Y) is kept; a statement's other
%%            logic readings are kept apart (alternative(Cocolog)) and tried
%%            where the first prove nothing; `where', `when', `how' and
%%            `why' are answered by the adjunct of that kind that holds the
%%            question's clause, written as a phrase (`in the house',
%%            `yesterday', `because the dog is hungry').
%%   number   (since 1.221.0) number words joined by plus, minus or times:
%%            find_definition and find_explanation work one out (`What is
%%            five minus two?'), check_consistency, verify and check_truth
%%            check a statement of one (`Two plus two is four.'); a false
%%            one is not kept by the knowledge base.
%%   wordnet  WordNet 3.0's nouns (wordnet/ in this repository, or expand_set(
%%            wordnet, Dir)): find_definition and find_explanation give the
%%            glosses of a noun's senses; verify and check_truth of `X is a
%%            Y' follow X's hypernyms to Y.
%%   agenda   what the sentence asks a person or a program to do, kept in
%%            order: perform, avoid, provide, record_commitment,
%%            record_wish, consider, evaluate, decide_offer, note_topic,
%%            note_feeling; reply answers a greeting, a thanks or an
%%            apology.
%%   do       (since 1.223.0) a command done by a program's handler for
%%            its verb's meaning (expand_handle/2), then kept in the
%%            knowledge base as done (`Open the door.': past(open(you,
%%            the(door))), `You opened the door.'); provide by a handler
%%            for provide; a command an avoid on the agenda forbids (`Do
%%            not open the door.') is not done. Without a handler it takes
%%            nothing.
%%   model    a language model, asked one question an action
%%            (library(reasoning/live)'s call, its cache and its key: OFF
%%            unless expand_set(model, on), so no call is made and no
%%            credit is spent by default; a test's stub is
%%            reason_live_stub(Key, expand, Reply)). Since 1.223.0 each
%%            sentence of the reply is read back and its claim checked
%%            against the knowledge base: checked(agrees | disagrees |
%%            not_known | unread | other, Sentence).
%%
%% A program's tool is called after the built-in ones. A tool that fails
%% gives none(failed), and one that raises gives error(E): every tool that
%% takes an action is in its results.

:- module(expand, [ expand_text/3, expand_mined/2, expand_action/2,
                    expand_tools/1, expand_register/3, expand_register/4, expand_unregister/1, expand_enable/1,
                    expand_handle/2, expand_unhandle/1, expand_revise/2, expand_say_changes/2,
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
:- dynamic '$ex_alt'/3.         % Head, Body, Text: a statement's other readings
:- dynamic '$ex_handler'/2.     % Key, Closure: the do tool's handlers
:- dynamic '$ex_wn'/6.          % Pos, Offset, Words, Pointers, Lexfile, Gloss: WordNet's synsets read

%% ---- options ---------------------------------------------------------------

ex_default(model, off).
ex_default(depth, 12).
ex_default(answers, 10).
ex_default(senses, 3).
ex_default(lang, english).
ex_default(clock, now).
ex_default(zone, local).
ex_default(merge, on).
ex_default(revise, newest).
ex_default(wordnet, Dir) :-
    (   getenv('WNSEARCHDIR', D0), D0 \== '' -> Dir = D0
    ;   ex_wn_own(D1) -> Dir = D1
    ;   Dir = '/usr/share/wordnet'
    ).

%% The repository's own copy of WordNet 3.0 (wordnet/, since 2.0.0), beside
%% this file.
ex_wn_own(Dir) :-
    catch(absolute_file_name(library(reasoning/expand), F, [file_type(prolog), access(read)]), _, fail),
    file_directory_name(F, Lib),
    atom_concat(Lib, '/wordnet', Dir),
    atom_concat(Dir, '/index.noun', I),
    exists_file(I).

expand_set(O, V) :-
    must_be(atom, O),
    (   ex_default(O, _) -> true ; throw(error(domain_error(expand_option, O), _)) ),
    retractall('$ex_opt'(O, _)),
    assertz('$ex_opt'(O, V)),
    ( O == wordnet -> retractall('$ex_wn'(_, _, _, _, _, _)) ; true ).

expand_get(O, V) :-
    (   '$ex_opt'(O, V0) -> V = V0 ; ex_default(O, V) ).

expand_reset :-
    retractall('$ex_kb'(_, _, _, _)),
    retractall('$ex_agenda'(_, _, _)),
    retractall('$ex_wait'(_, _, _)),
    retractall('$ex_lastq'(_)),
    retractall('$ex_alt'(_, _, _)),
    retractall('$ex_count'(_)).

ex_next(N) :-
    (   retract('$ex_count'(N0)) -> N is N0 + 1 ; N = 1 ),
    assertz('$ex_count'(N)).

%% ---- the tools ---------------------------------------------------------------

%% ex_builtin(Name, Accepts, Run, Description), in the order they are called.
ex_builtin(kb, ex_kb_takes, ex_kb_run,
           'a knowledge base of the session: keeps level 2''s clauses, proves claims and questions against them').
ex_builtin(number, ex_nb_takes, ex_nb_run,
           'numbers said in words: a sum, a difference or a product worked out, and a statement of one checked').
ex_builtin(clock, ex_ck_takes, ex_ck_run,
           'the date and the time of day, from the system''s clock').
ex_builtin(wordnet, ex_wn_takes, ex_wn_run,
           'WordNet: the senses of a word, whether a thing is a kind or an instance of another, and whether it is a part of another').
ex_builtin(agenda, ex_ag_takes, ex_ag_run,
           'what is asked to be done, kept in order; a reply to a greeting, a thanks or an apology').
ex_builtin(do, ex_do_takes, ex_do_run,
           'what a command asks, done by a program''s handler for its verb; a command an avoid forbids is not done').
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

% cocolint: X3 -- when/2 here is a mined action's term (a condition and its action), not SWI's when/2
expand_action(when(C, A), expanded(when(C, A), Rs)) :- !,
    (   ex_holds(C)
    ->  expand_action(A, X), Rs = [expander-done([fired(X)])]
    ;   ex_next(N), assertz('$ex_wait'(N, C, A)),
        ex_ir_text(C, CT), Rs = [expander-waiting(CT)]
    ).
expand_action(A, expanded(A, Rs)) :-
    ex_tools_for(A, Ts),
    findall(N-O, ( member(N-Run, Ts), ex_call(Run, A, O) ), Rs0),
    ex_merge(A, Rs0, Rs).

expand_mined(several(K, Ps), several(K, Xs)) :- !,
    maplist(expand_mined, Ps, Xs).
expand_mined(mined(F, Fam, Act, As, Ns), sentence(F, Fam, Act, Xs, Ns)) :- !,
    maplist(expand_action, As, Xs0),
    ex_revise_sentence(Xs0, Xs),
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

%% ---- integrity ---------------------------------------------------------------

ex_merge_kind(A, claim) :-
    functor(A, N, 1),
    memberchk(N, [verify, check_truth, check_feasibility, check_possibility, check_availability,
                  check_permission, check_compliance, check_consistency]), !.
ex_merge_kind(A, answer) :-
    functor(A, N, Ar), memberchk(N/Ar, [find_answer/2, find_definition/1, find_explanation/1, query/1]).

ex_trust(number, 0). ex_trust(clock, 0).
ex_trust(kb, 1). ex_trust(do, 1). ex_trust(agenda, 1).
ex_trust(wordnet, 2).
ex_trust(model, 4).
ex_rank(T, R) :- ( ex_trust(T, R0) -> R = R0 ; R = 3 ).

ex_merge(A, Rs0, Rs) :-
    (   expand_get(merge, on), ex_merge_kind(A, K), Rs0 = [_, _|_], ex_merged(K, Rs0, M)
    ->  append(Rs0, [merged-M], Rs)
    ;   Rs = Rs0
    ).

ex_merged(claim, Rs, M) :-
    findall(T-S, ( member(T-O, Rs), ex_stance(O, S) ), TSs),
    findall(T, ( member(T-_, Rs), \+ memberchk(T-_, TSs) ), Silent),
    (   TSs == [] -> M = unknown(Silent)
    ;   findall(S, member(_-S, TSs), Ss0), sort(Ss0, Ss),
        (   Ss = [V] -> pairs_keys(TSs, Ts), M = agreed(V, Ts, Silent)
        ;   ex_most_trusted(TSs, V),
            findall(T, member(T-V, TSs), For),
            findall(T, ( member(T-S, TSs), S \== V ), Against),
            M = disputed(V, For, Against)
        )
    ).
ex_merged(answer, Rs, M) :-
    findall(T-N, ( member(T-found(Is), Rs), member(answer(N, _), Is), number(N) ), TNs),
    findall(N, member(_-N, TNs), Ns0), sort(Ns0, Ns),
    Ns = [_, _|_], !,
    ex_most_trusted(TNs, V),
    findall(T, member(T-V, TNs), For0), ex_dedup(For0, For),
    findall(T, ( member(T-N, TNs), N \== V ), Ag0), ex_dedup(Ag0, Against),
    M = disputed(V, For, Against).
ex_merged(answer, Rs, M) :-
    findall(K-(T-X), ( member(T-found(Is), Rs), \+ memberchk(checked(disagrees, _), Is),
                       member(I, Is), ex_answer_key(I, K, X) ), KTs),
    findall(refuted(S), ( member(model-found(Is), Rs), member(checked(disagrees, S), Is) ), Rf),
    (   KTs == [], Rf == []
    ->  pairs_keys(Rs, Ts), M = unknown(Ts)
    ;   KTs == []
    ->  M = answers(Rf)
    ;   findall(K, member(K-_, KTs), Ks0), ex_dedup(Ks0, Ks),
        findall(o(NegN, R, I)-answer(X, Ts),
                ( nth1(I, Ks, K),
                  findall(T, member(K-(T-_), KTs), Ts0), ex_dedup(Ts0, Ts),
                  length(Ts, N), NegN is -N,
                  findall(R1-X1, ( member(K-(T1-X1), KTs), ex_rank(T1, R1) ), RXs),
                  keysort(RXs, [R-X|_]) ),
                Os),
        keysort(Os, Os1), pairs_values(Os1, As0), append(As0, Rf, As),
        M = answers(As)
    ).

%% A result's stance on a claim: true where it proves it or finds it
%% agrees, false where it disproves it; none else (a model's reply is text).
ex_stance(found(Is), true) :- member(I, Is), ex_true_item(I), !.
ex_stance(false(_), false).

ex_true_item(proved(_, _)).
ex_true_item(consistent).
ex_true_item(is_a(_, _, _)).
ex_true_item(instance_of(_, _, _)).
ex_true_item(part_of(_, _, _, _)).

%% The most trusted tools' stance, undecided where two of one trust differ.
ex_most_trusted(TSs, V) :-
    findall(R-S, ( member(T-S, TSs), ex_rank(T, R) ), RSs),
    keysort(RSs, [R0-S0|Rest]),
    (   member(R0-S1, Rest), S1 \== S0 -> V = undecided ; V = S0 ).

%% An answer's key: its text in lower case, the full stop off.
ex_answer_key(answer(C, T), K, T) :- ( number(C) -> format(atom(K), 'number ~w', [C]) ; ex_norm(T, K) ).
ex_answer_key(count(N, _), K, X) :- format(atom(X), '~w', [N]), K = X.
ex_answer_key(definition(_, _, G), K, G) :- ex_norm(G, K).
ex_answer_key(model(R), K, R) :- ex_norm(R, K).

ex_norm(T, K) :-
    format(atom(T0), '~w', [T]), downcase_atom(T0, T1),
    (   sub_atom(T1, B, 1, 0, '.') -> sub_atom(T1, 0, B, _, K) ; K = T1 ).

%% A sentence's actions revised: a store and a check of consistency that
%% finds a known fact it disagrees with.
ex_revise_sentence(Xs0, Xs) :-
    findall(T, ( member(expanded(A, Rs), Xs0), functor(A, F, 1),
                 memberchk(F, [store_fact, store_rule, store_definition]),
                 member(kb-done(Is), Rs), member(stored(T), Is) ), New),
    (   New == [] -> Xs = Xs0
    ;   expand_get(revise, P),
        maplist(ex_revise_one(P, New), Xs0, Xs)
    ).

ex_revise_one(P, New, expanded(A, Rs0), expanded(A, Rs)) :-
    (   A = check_consistency(_), member(kb-false([conflict(_, Code)]), Rs0)
    ->  ex_revision(P, Code, New, O), append(Rs0, [revised-O], Rs)
    ;   Rs = Rs0
    ).

ex_revision(keep, _, _, none(kept_both)) :- !.
ex_revision(oldest, _, New, done(Ws)) :- !,
    findall(withdrawn(T, newer), member(T, New), Ws),
    forall(member(T, New), retractall('$ex_kb'(_, _, _, T))).
ex_revision(_, Code, New, O) :-
    (   ex_drop_stop(Code, C0), catch(term_to_atom(G, C0), _, fail),
        ( G = (Hg :- _) -> true ; Hg = G ),
        findall(T0, ( '$ex_kb'(N, H0, _, T0), N \== hyp, \+ memberchk(T0, New), H0 =@= Hg ), Ws0),
        Ws0 \== []
    ->  forall(member(T0, Ws0), retractall('$ex_kb'(_, _, _, T0))),
        findall(withdrawn(T0, older), member(T0, Ws0), Ws),
        O = done(Ws)
    ;   O = none(not_withdrawn)
    ).

%% THE RESULTS REVISED: each question and claim of an earlier text asked
%% again (no model, nothing stored), its verdict compared.
expand_revise(Out, Cs) :-
    findall(changed(S, A, Was, Now),
            ( member(S-X, Out), ex_x_expanded(X, expanded(A, Rs)), ex_merge_kind(A, _),
              ex_verdict(A, Rs, Was), ex_reask(A, Rs1), ex_verdict(A, Rs1, Now),
              Was \=@= Now ),
            Cs).

ex_x_expanded(sentence(_, _, _, Xs, _), E) :- member(E, Xs).
ex_x_expanded(several(_, Ps), E) :- member(P, Ps), ex_x_expanded(P, E).

ex_reask(A, Rs) :-
    ex_tools_for(A, Ts0),
    exclude([N-_]>>( N == model ), Ts0, Ts),
    findall(N-O, ( member(N-Run, Ts), ex_call(Run, A, O) ), Rs).

%% A result's verdict, its tools merged without the model, the merge and the
%% revision: a claim's true, false, undecided or unknown; a question's
%% answers' texts.
ex_verdict(A, Rs0, V) :-
    exclude([N-_]>>memberchk(N, [model, merged, revised]), Rs0, Rs),
    ex_merge_kind(A, K),
    (   Rs == [] -> V = unknown
    ;   ex_merged(K, Rs, M),
        (   M = agreed(V0, _, _) -> V = V0
        ;   M = disputed(V0, _, _) -> V = V0
        ;   M = answers(As), findall(X, member(answer(X, _), As), V0), V0 \== [] -> V = V0
        ;   memberchk(_-false(_), Rs) -> V = false
        ;   V = unknown
        )
    ).

expand_say_changes(Cs, Text) :-
    findall(L, ( member(changed(S, _, Was, Now), Cs),
                 ex_verdict_text(Was, W), ex_verdict_text(Now, N),
                 format(atom(L), '~w was ~w, now ~w', [S, W, N]) ), Ls),
    atomic_list_concat(Ls, '\n', Text).

ex_verdict_text(V, T) :-
    (   is_list(V) -> ( V == [] -> T = 'no answer' ; atomic_list_concat(V, '; ', T0), format(atom(T), 'answered: ~w', [T0]) )
    ;   T = V
    ).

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
    ex_unref_each(C0, C),
    catch(once(logic_from_ir(C, U)), _, fail),
    U = utterance(assertion, Items),
    ex_items_clauses(Items, Cls), !.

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
    (   ex_nb_takes(check_consistency(C)), ex_nb_run(check_consistency(C), false(Is))
    ->  O = false(Is)
    ;   ex_clauses(C, Cls)
    ->  findall(S, ( member(T-Cl, Cls), ex_clause_parts(Cl, H, B), atom_concat(T, '.', T1),
                         (   '$ex_kb'(N0, H0, B0, _), N0 \== hyp, N0 \== alt, (H0 :- B0) =@= (H :- B)
                         ->  S = known(T1)
                         ;   ex_next(N), assertz('$ex_kb'(N, H, B, T1)), S = stored(T1)
                         ) ), Ss),
        ex_store_alts(C, As),
        ex_fire_waits(Fs),
        append([Ss, As, Fs], Done),
        O = done(Done)
    ;   O = none(no_logic)
    ).

%% THE OTHER READINGS (since 1.221.0): a statement's logic readings after
%% its first (four at most) are kept apart ('$ex_alt'/3: `A cat barks.' is
%% the rule bark(A) :- cat(A) first, and cat(a(cat)), bark(a(cat)) after),
%% and a claim the first readings do not prove is tried with them too
%% (proved(Text, other(How))). They are not in expand_kb/1 nor saved.
ex_store_alts(C0, As) :-
    (   once(( ex_unref_each(C0, C), catch(once(findnsols(4, U, logic_from_ir(C, U), Us)), _, fail), Us = [_|_] )),
        Us = [_|More]
    ->  findall(alternative(T1),
                ( member(utterance(assertion, Items), More),
                  ex_items_clauses(Items, Cls), member(T-Cl, Cls),
                  ex_clause_parts(Cl, H, B), atom_concat(T, '.', T1),
                  \+ ( '$ex_kb'(N0, H0, B0, _), N0 \== hyp, (H0 :- B0) =@= (H :- B) ),
                  \+ ( '$ex_alt'(H1, B1, _), (H1 :- B1) =@= (H :- B) ),
                  assertz('$ex_alt'(H, B, T1)) ), As)
    ;   As = []
    ).

%% A goal proved with the other readings beside the knowledge base.
ex_with_alts(G) :-
    once('$ex_alt'(_, _, _)),
    setup_call_cleanup(forall('$ex_alt'(H, B, T), assertz('$ex_kb'(alt, H, B, T))),
                       G,
                       retractall('$ex_kb'(alt, _, _, _))).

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
ex_prove(G, D) :-
    D > 0, D1 is D - 1,
    compound(G),
    ex_entailed(G, D1).

%% WHAT A FACT SAYS BESIDE ITSELF (since 1.221.0): a fact with an adjunct
%% says the fact without it (`The dog barked yesterday.' past(yesterday(
%% bark(the(dog)))) says past(bark(the(dog))): `Did the dog bark?'), a
%% perfect or a pluperfect says the past (`The dog has barked.'), and one
%% name of an individual stands for another the knowledge base says is the
%% same (`John is the boy.' same(john, the(boy)): `John sees the dog.' says
%% see(the(boy), the(dog))). Each is one step of the prover's depth.
ex_entailed(G, _) :-
    '$ex_kb'(_, F, true, _),
    ex_unlayer(F, G).
ex_entailed(G, _) :-
    '$ex_kb'(_, F, true, _),
    ex_layer(F, _, pp(because, R)),
    ( G = R ; ex_unlayer(R, G) ).
ex_entailed(G, D) :-
    G =.. [past, C],
    ( ex_prove(perfect(C), D) ; ex_prove(pluperfect(C), D) ).
ex_entailed(G, D) :-
    \+ G = same(_, _),
    ex_same_variant(G, G2),
    ex_prove(G2, D).

ex_same(A, B) :- '$ex_kb'(_, same(X, Y), true, _), ( X == A -> B = Y ; Y == A -> B = X ).

%% The goal with one of its constants put for another the knowledge base
%% says is the same (`John sleeps in the garden.' is in(is_sleep(the(boy)),
%% the(garden)) where same(john, the(boy))), each place the constant
%% stands.
ex_same_variant(G, G2) :-
    ex_term_const(G, A), ex_same(A, B),
    ex_replace(G, A, B, G2).

ex_term_const(T, C) :- compound(T), ex_formula(T), !, arg(_, T, A), nonvar(A), ex_term_const(A, C).
ex_term_const(T, T) :- ground(T).

ex_replace(T, A, B, R) :-
    (   T == A -> R = B
    ;   compound(T) -> T =.. [F|As], maplist([X, Y]>>ex_replace(X, A, B, Y), As, Bs), R =.. [F|Bs]
    ;   R = T
    ).

%% A fact less one or more of its adjuncts: a layer M(Inner) or M(Inner,
%% Arg) whose Inner is a formula, not a constant, and whose M is no tense,
%% modal or denial; inside a tense, the same tense.
ex_unlayer(F, G) :-
    compound(F), F =.. [M, Inner|Rest], ( Rest == [] ; Rest = [_] ),
    ex_mod_name(M), ex_formula(Inner),
    ( Inner = G ; ex_unlayer(Inner, G) ).
ex_unlayer(F, G) :-
    compound(F), F =.. [T, FI], ex_tense_name(T),
    compound(G), G =.. [T, GI],
    ex_unlayer(FI, GI).

ex_mod_name(M) :-
    atom(M), \+ ex_tense_name(M),
    \+ memberchk(M, [is_not, same, not, and, or, if, can, could, may, might, must, should, would,
                     will, shall, ought, need, dare, modal, prog, someone, new]).

ex_tense_name(T) :- memberchk(T, [past, perfect, pluperfect, future, conditional, imperfect, future_perfect]).

ex_formula(X) :-
    compound(X), functor(X, N, A),
    \+ memberchk(N/A, [the/1, a/1, pl/1, of/2, nn/2, plus/2, minus/2, new/1, '$VAR'/1]).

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
%% weather (`It rains.') is no thing's. Where level 2 has no form for the
%% indefinite (`The dog barks because a dog is hungry.'), the claim is that
%% noun DEFINITE (since 1.221.0: `because the dog is hungry'):
%% ex_unref_each/2 gives the indefinite, then the definite where a pronoun
%% was linked, and a claim's readings are those of both.
ex_unref(X, Y) :- ex_unref_as(indef, X, Y).

ex_unref_each(X, Y) :-
    ex_unref_as(indef, X, Y0),
    (   Y = Y0
    ;   ex_unref_as(def, X, Y1), Y1 \== Y0, Y = Y1
    ).

ex_unref_as(_, X, X) :- var(X), !.
ex_unref_as(D, X, Y) :-
    compound(X), X =.. [clause, V, T, P, S|R], atom(V), ex_weather(V),
    nonvar(S), S = pron(Pe, N, K), nonvar(K), K = ref(_), !,
    ex_unref_list(D, R, R1), Y =.. [clause, V, T, P, pron(Pe, N, n)|R1].
ex_unref_as(D, pron(_, N, K), np(M, N, D, [])) :- nonvar(K), K = ref(M), atom(M), !.
ex_unref_as(D, X, Y) :- compound(X), !, X =.. [F|As], ex_unref_list(D, As, Bs), Y =.. [F|Bs].
ex_unref_as(_, X, X).

ex_unref_list(_, [], []).
ex_unref_list(D, [X|Xs], [Y|Ys]) :- ex_unref_as(D, X, Y), ex_unref_list(D, Xs, Ys).

ex_weather(V) :- memberchk(V, [rain, snow, hail, sleet, drizzle, thunder, pour, freeze, storm]).

ex_readings(C0, Rs) :-
    findall(R, ( ex_unref_each(C0, C),
                 catch(once(findnsols(4, U, logic_from_ir(C, U), Us)), _, Us = []),
                 member(utterance(assertion, Items), Us),
                 ex_reading(Items, R) ), Rs0),
    ex_dedup(Rs0, Rs).

ex_reading(Items, R) :-
    ex_items_clauses(Items, Cls),
    (   member(_-(_ :- _), Cls)
    ->  member(_-(H :- B), Cls), R = rule(H, B)
    ;   findall(G, member(_-G, Cls), Gs0),
        ex_indef_vars(Gs0, Gs),
        ex_list_conj(Gs, G), R = goal(G)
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

ex_list_conj([], true).
ex_list_conj([G], G) :- !.
ex_list_conj([G|Gs], (G, C)) :- ex_list_conj(Gs, C).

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
    ;   ex_with_alts(once(( member(R, Rs), ex_reading_proved(R, How) )))
    ->  ex_ir_text(C, T), O = found([proved(T, other(How))])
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
%% A generic claim is disproved by a generic denial of it (since 1.223.0:
%% `A calculator is not a fish.' disproves `A calculator is a fish.').
ex_reading_denied(rule(H, B), (is_not(H) :- B)) :-
    \+ H = is_not(_),
    ex_reading_proved(rule(is_not(H), B), _), !.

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
    ;   memberchk(S, [place, time, manner, reason]) -> ex_adjunct_answer(S, Q, O)
    ;   ex_question_goal(Q, G)
    ->  ex_answers(G, O)
    ;   O = none(no_logic)
    ).

%% WHERE, WHEN, HOW AND WHY (since 1.221.0): level 2 has no query of them,
%% so the question's clause without its question word is the core asked
%% (`Where does the dog sleep?': is_sleep(the(dog))), and each known fact
%% that holds it inside an adjunct of the kind asked answers: a place's
%% adposition phrase (in, on, at, under, near, ...) whose noun is no time's,
%% a time's (an adverb of time, an adposition phrase of a time's noun, or
%% before, after, during, since, until), a manner's adverb, a reason
%% (because). Each answer is the adjunct written in the session's
%% language (`in the house'), else the fact said.
ex_adjunct_answer(K, Q0, O) :-
    ( Q0 = question(Q) -> true ; Q = Q0 ),
    (   ex_core_ir(Q, C), ex_readings(C, Rs), member(goal(G), Rs)
    ->  expand_get(answers, Max),
        findall(answer(Code, T),
                ( '$ex_kb'(N, F, true, FT), N \== hyp,
                  copy_term(G, G0), ( G1 = G0 ; ex_same_variant(G0, G1) ),
                  ex_layer(F, G1, Mod), ex_mod_kind(Mod, K),
                  ex_mod_code(Mod, Code), ex_mod_text(Mod, FT, T) ), As0),
        ex_dedup(As0, As1), ex_take(Max, As1, As),
        ( As == [] -> O = none(not_known) ; O = found(As) )
    ;   O = none(no_logic)
    ).

ex_core_ir(Q, C) :-
    compound(Q), Q =.. [clause, V, T, P, S, Ob, Js],
    exclude([J]>>( nonvar(J), J = wh(_) ), Js, Js1),
    (   Js1 == [] -> C =.. [clause, V, T, P, S, Ob] ; C =.. [clause, V, T, P, S, Ob, Js1] ).

%% Each adjunct layer of a fact whose inside holds the goal.
ex_layer(F, G, Mod) :-
    compound(F), F =.. [M, Inner|Rest], ( Rest == [] ; Rest = [_] ),
    ex_mod_name(M), ex_formula(Inner),
    ( Rest = [Arg] -> Mod0 = pp(M, Arg) ; Mod0 = adv(M) ),
    (   ( Inner = G ; ex_unlayer(Inner, G) ), Mod = Mod0
    ;   ex_layer(Inner, G, Mod)
    ).
ex_layer(F, G, Mod) :-
    compound(F), F =.. [T, FI], ex_tense_name(T),
    compound(G), G =.. [T, GI],
    ex_layer(FI, GI, Mod).

ex_mod_kind(pp(because, R), reason) :- !, ex_formula(R).
ex_mod_kind(pp(P, A), time) :- memberchk(P, [before, after, during, since, until, till]), !, \+ ex_formula(A).
ex_mod_kind(pp(P, A), K) :-
    \+ ex_formula(A),
    (   ex_time_const(A) -> memberchk(P, [at, on, in, by, from, to]), K = time
    ;   memberchk(P, [in, on, at, under, near, behind, inside, outside, beside, above, below, over,
                     into, onto, across, around, between, among, by, from, to, through, along, beyond]),
        K = place
    ).
ex_mod_kind(adv(M), time) :- ex_time_adverb(M), !.
ex_mod_kind(adv(M), place) :- memberchk(M, [here, there, home, abroad, outside, inside, upstairs, downstairs, everywhere, nowhere, somewhere, away, nearby]), !.
ex_mod_kind(adv(_), manner).

ex_time_adverb(M) :-
    memberchk(M, [yesterday, today, tomorrow, now, then, later, soon, early, late, recently, already,
                  tonight, once, afterwards, again, always, never, often, sometimes, daily, weekly,
                  monthly, yearly, nightly, lately, earlier, still, yet, before, ago]).

ex_time_const(A) :-
    (   atom(A) -> N = A ; ex_const_noun(A, N) ),
    memberchk(N, [noon, night, midnight, morning, evening, afternoon, dawn, dusk, day, week, month, year,
                  hour, minute, moment, time, weekend, monday, tuesday, wednesday, thursday, friday,
                  saturday, sunday, january, february, march, april, may, june, july, august,
                  september, october, november, december, spring, summer, autumn, fall, winter,
                  christmas, easter, today, tomorrow, yesterday, century, decade, season]).

ex_mod_code(pp(P, A), Code) :- format(atom(Code), '~q', [P-A]).
ex_mod_code(adv(M), M).

ex_mod_text(pp(because, R), _, T) :- !,
    ex_goal_code(R, C), ex_code_english(C, T0), ex_drop_stop(T0, T1), ex_lower_first(T1, T2),
    atom_concat('because ', T2, T).
ex_mod_text(adv(M), _, T) :-
    expand_get(lang, L), once(ty_adverb(L, M, W)), !,
    ( atom(W) -> T = W ; atomic_list_concat(W, ' ', T) ).
ex_mod_text(pp(P, A), _, T) :-
    expand_get(lang, L),
    ex_const_np(A, NP),
    catch(typology_write(L, phrase(pp(P, NP)), T0), _, fail), !,
    ex_drop_stop(T0, T1), ex_lower_first(T1, T).
ex_mod_text(_, FT, T) :- ex_code_english(FT, T).

ex_lower_first(A, B) :-
    (   sub_atom(A, 0, 1, _, C0), sub_atom(A, 1, _, 0, R) -> downcase_atom(C0, C), atom_concat(C, R, B) ; B = A ).

%% A constant made a noun phrase again: the(T) definite, a(T) indefinite,
%% pl(T) plural, an adjective's layer an adjective (the(nearest(dollar))),
%% an atom a mass noun, or a name where no noun has it.
ex_const_np(the(X), np(N, Nb, def, Ms)) :- !, ex_noun_mods(X, N, Nb, Ms).
ex_const_np(a(X), np(N, Nb, D, Ms)) :- !, ex_noun_mods(X, N, Nb, Ms), ( Nb == pl -> D = indef ; D = indef ).
ex_const_np(X, NP) :-
    atom(X),
    (   expand_get(lang, L), catch(typology_write(L, phrase(np(X, sg, mass, [])), _), _, fail)
    ->  NP = np(X, sg, mass, [])
    ;   sub_atom(X, 0, 1, _, C0), upcase_atom(C0, C), sub_atom(X, 1, _, 0, R), atom_concat(C, R, Nm),
        NP = name(Nm)
    ).

ex_noun_mods(X, X, sg, []) :- atom(X), !.
ex_noun_mods(pl(X), N, pl, Ms) :- !, ex_noun_mods(X, N, _, Ms).
ex_noun_mods(X, N, Nb, [A|Ms]) :- compound(X), X =.. [A, Y], atom(A), ex_noun_mods(Y, N, Nb, Ms).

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
    findall(G, ex_prove(G), Gs00),
    (   Gs00 == [], ex_with_alts(findall(G, ex_prove(G), Gs01)) -> Gs0 = Gs01 ; Gs0 = Gs00 ),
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


%% ---- numbers -----------------------------------------------------------------

%% THE NUMBER TOOL (since 1.221.0): a noun phrase of number words joined by
%% plus, minus or times (`five minus two': np_pp(np(five, ...), pp(minus,
%% np(two, ...)))) is worked out: `What is five minus two?' answers `Five
%% minus two is three.', and `Two plus two is four.' agrees with it where
%% `Two plus two is five.' does not. The words are English's, from zero to
%% ninety-nine; a number past them is written in digits. Since 1.226.0
%% `divided by' too, and the words of a decade and a unit (`thirty-five')
%% as the reader reads them: `What is ten divided by four?' answers `Ten
%% divided by four is 2.5.', a division by zero none(division_by_zero).
ex_nb_takes(A) :-
    (   A = find_definition(NP) ; A = find_explanation(NP) ), !,
    ex_nb_expr(NP).
ex_nb_takes(A) :-
    A =.. [F, C], memberchk(F, [check_consistency, verify, check_truth]),
    ex_nb_claim(C, _, _, _, _), !.

ex_nb_expr(np_pp(_, pp(Op, _))) :- ex_nb_op(Op).

ex_nb_op(Op) :- memberchk(Op, [plus, minus, times, divided_by]).

%% A claim is `X is Y', and since 1.227.0 `X equals Y' (`Four minus three
%% equals one.').
ex_nb_claim(C0, Pol, X, VX, VY) :-
    ex_unref(C0, C),
    ( C = copula(present, Pol, X, Y) -> true ; C = clause(equal, present, Pol, X, Y) ),
    ( ex_nb_expr(X) ; ex_nb_expr(Y) ), !,
    ex_nb_value(X, VX), ex_nb_value(Y, VY).

ex_nb_run(A, O) :-
    (   A = find_definition(NP) ; A = find_explanation(NP) ), !,
    (   ex_nb_value(NP, V)
    ->  ex_nb_np(V, VNP), expand_get(lang, L),
        (   catch(typology_write(L, copula(present, pos, NP, VNP), T0), _, fail) -> T = T0
        ;   catch(typology_write(L, phrase(NP), P0), _, fail)
        ->  ex_drop_stop(P0, P1), ex_nb_text(V, W), format(atom(T), '~w is ~w.', [P1, W])
        ;   ex_nb_text(V, T)
        ),
        O = found([answer(V, T)])
    ;   ex_nb_zero(NP)
    ->  O = none(division_by_zero)
    ;   O = none(not_a_number)
    ).
ex_nb_run(A, O) :-
    A =.. [_, C],
    ex_nb_claim(C, Pol, _, VX, VY), ex_ir_text(C, T),
    format(atom(E), '~w = ~w', [VX, VY]),
    (   ( VX =:= VY -> Pol == pos ; Pol == neg )
    ->  O = found([proved(T, number(E))])
    ;   format(atom(E1), '~w, not ~w', [VX, VY]),
        O = false([disproved(T, number(E1))])
    ).

%% A run of the operators is worked out from the left, as arithmetic is
%% (since 1.225.0): the reader nests `ten minus four plus two' from the
%% right, np_pp(ten, pp(minus, np_pp(four, pp(plus, two)))), which is 8,
%% not 4; times before plus and minus.
ex_nb_value(np(W, sg, _, []), V) :- !, ex_nb_word(W, V).
%% A number's word the reader takes for an adjective's, a copula's
%% predicate (since 1.226.0: `Nineteen times two is thirty-eight.').
ex_nb_value(adj([W]), V) :- !, atom(W), ex_nb_word(W, V).
ex_nb_value(E, V) :-
    E = np_pp(_, pp(_, _)),
    ex_nb_flat(E, [X|OYs]),
    ex_nb_leaf(X, V0),
    ex_nb_times(OYs, V0, Ts),
    ex_nb_sum(Ts, V).

ex_nb_flat(np_pp(X, pp(Op, Y)), [X, Op|Rest]) :- !,
    ex_nb_op(Op), ex_nb_flat(Y, Rest).
ex_nb_flat(X, [X]).

ex_nb_leaf(X, V) :- X = np(_, _, _, _), ex_nb_value(X, V).

%% The products and the quotients first, from the left: [V0, plus, V1,
%% times, V2] is [V0, plus, V1*V2].
ex_nb_times([], V, [V]).
ex_nb_times([Op, Y|Rest], V0, Ts) :-
    memberchk(Op, [times, divided_by]), !,
    ex_nb_leaf(Y, VY), ex_nb_apply(Op, V0, VY, V1), ex_nb_times(Rest, V1, Ts).
ex_nb_times([Op, Y|Rest], V0, [V0, Op|Ts]) :- ex_nb_leaf(Y, VY), ex_nb_times(Rest, VY, Ts).

ex_nb_apply(times, A, B, V) :- V is A * B.
ex_nb_apply(divided_by, A, B, V) :- B =\= 0, V is A / B.

%% A division by zero in the phrase.
ex_nb_zero(E) :-
    ex_nb_flat(E, Xs), append(_, [divided_by, Y|_], Xs), ex_nb_leaf(Y, VY), VY =:= 0, !.

ex_nb_sum([V], V) :- !.
ex_nb_sum([A, Op, B|Rest], V) :-
    (   Op == plus -> C is A + B ; C is A - B ),
    ex_nb_sum([C|Rest], V).

ex_nb_word(W, V) :- ex_nb_unit(W, V), !.
ex_nb_word(W, V) :-
    atom(W), ( sub_atom(W, B, 1, A, '-') ; sub_atom(W, B, 1, A, '_') ), !,
    sub_atom(W, 0, B, _, T), sub_atom(W, _, A, 0, U),
    ex_nb_unit(T, VT), VT >= 20, VT mod 10 =:= 0, ex_nb_unit(U, VU), VU >= 1, VU =< 9,
    V is VT + VU.

ex_nb_unit(zero, 0). ex_nb_unit(one, 1). ex_nb_unit(two, 2). ex_nb_unit(three, 3).
ex_nb_unit(four, 4). ex_nb_unit(five, 5). ex_nb_unit(six, 6). ex_nb_unit(seven, 7).
ex_nb_unit(eight, 8). ex_nb_unit(nine, 9). ex_nb_unit(ten, 10). ex_nb_unit(eleven, 11).
ex_nb_unit(twelve, 12). ex_nb_unit(thirteen, 13). ex_nb_unit(fourteen, 14).
ex_nb_unit(fifteen, 15). ex_nb_unit(sixteen, 16). ex_nb_unit(seventeen, 17).
ex_nb_unit(eighteen, 18). ex_nb_unit(nineteen, 19). ex_nb_unit(twenty, 20).
ex_nb_unit(thirty, 30). ex_nb_unit(forty, 40). ex_nb_unit(fifty, 50). ex_nb_unit(sixty, 60).
ex_nb_unit(seventy, 70). ex_nb_unit(eighty, 80). ex_nb_unit(ninety, 90).

%% A number's words: one of the table, a ten and a unit joined by a hyphen,
%% `minus' before a number under zero, digits past ninety-nine.
ex_nb_text(V, T) :- V < 0, !, V1 is -V, ex_nb_text(V1, T1), atom_concat('minus ', T1, T).
ex_nb_text(V, T) :- float(V), !, ex_nb_float_text(V, T).
ex_nb_text(V, T) :- ex_nb_unit(T, V), !.
ex_nb_text(V, T) :-
    V < 100, !, VT is V - V mod 10, VU is V mod 10,
    ex_nb_unit(TT, VT), ex_nb_unit(TU, VU), atomic_list_concat([TT, '-', TU], T).
ex_nb_text(V, T) :- atom_number(T, V).

ex_nb_np(V, np(W, sg, mass, [])) :- ex_nb_text(V, W).

%% A quotient that is no whole number in digits, six places at most, the
%% zeros after its last digit taken off (2.5, 0.333333).
ex_nb_float_text(V, T) :-
    format(atom(A), '~6f', [V]), atom_codes(A, Cs0),
    reverse(Cs0, R0), ex_nb_trim(R0, R), reverse(R, Cs), atom_codes(T, Cs).

ex_nb_trim([0'0|R0], R) :- !, ex_nb_trim(R0, R).
ex_nb_trim([0'.|R], R) :- !.
ex_nb_trim(R, R).

%% ---- the clock ---------------------------------------------------------------

%% THE CLOCK (since 1.222.0): `What is the date?', `What is the time?', the
%% year, the month and the day, `What is today?', and `Is it Monday?' are
%% answered from the system's clock (get_time/1), or from the stamp
%% expand_set(clock, Seconds) gives (a test's), in local time or in the
%% zone expand_set(zone, Z) names (stamp_date_time/3's: 'UTC', or an
%% offset in seconds west). Its answers are
%% English's, written by format/3, whatever the session's language.
ex_ck_takes(find_answer(_, Q)) :- ex_ck_question(Q, _).
ex_ck_takes(find_definition(X)) :- ex_ck_today(X).
ex_ck_takes(find_explanation(X)) :- ex_ck_today(X).
ex_ck_takes(A) :- ( A = verify(C) ; A = check_truth(C) ), ex_ck_claim(C, _, _).

ex_ck_question(question(Q), K) :- !, ex_ck_question(Q, K).
ex_ck_question(copula(present, pos, wh(what), np(K, sg, def, [])), K) :- ex_ck_kind(K).
ex_ck_question(copula(present, pos, np(K, sg, def, []), wh(what)), K) :- ex_ck_kind(K).

ex_ck_kind(K) :- memberchk(K, [date, time, year, month, day]).

ex_ck_today(np(today, sg, _, [])).

%% `Is it Monday?', `It is December.', `Today is Monday.': a weekday's or
%% a month's name said of it or of today.
ex_ck_claim(C0, Pol, W) :-
    ex_unref(C0, C), compound(C),
    C = copula(present, Pol, S, np(W, sg, _, [])),
    ( S = pron(3, sg, _) -> true ; ex_ck_today(S) ),
    ( ex_ck_weekday(W, _) -> true ; ex_ck_month(W, _) ).

ex_ck_run(find_answer(_, Q), found([answer(Code, T)])) :-
    ex_ck_question(Q, K), ex_ck_now(St), ex_ck_say(K, St, Code, T).
ex_ck_run(find_definition(_), found([answer(Code, T)])) :- ex_ck_now(St), ex_ck_say(today, St, Code, T).
ex_ck_run(find_explanation(_), found([answer(Code, T)])) :- ex_ck_now(St), ex_ck_say(today, St, Code, T).
ex_ck_run(A, O) :-
    A =.. [_, C], ex_ck_claim(C, Pol, W), ex_ck_now(St), ex_ir_text(C, T),
    ex_ck_date(St, DT), DT = date(_, Mo, _, _, _, _, _, _, _),
    format_time(atom(Dn0), '%A', DT), downcase_atom(Dn0, Dn),
    ex_ck_month(Mn, Mo),
    (   ex_ck_weekday(W, _) -> Is = Dn ; Is = Mn ),
    (   ( W == Is -> Pol == pos ; Pol == neg )
    ->  O = found([proved(T, clock(Is))])
    ;   O = false([disproved(T, clock(Is))])
    ).

ex_ck_now(St) :-
    expand_get(clock, C),
    (   number(C) -> St = C ; get_time(St) ).

%% Each answer's Cocolog-like code and its English.
ex_ck_say(K, St, Code, T) :-
    ex_ck_date(St, DT), DT = date(Y, Mo, D, H, Mi, _, _, _, _),
    format_time(atom(Dn0), '%A', DT), downcase_atom(Dn0, Dn),
    ex_ck_month(Mn, Mo), ex_cap(Mn, MN), ex_cap(Dn, DN),
    (   K == date -> Code = date(Y, Mo, D), format(atom(T), 'The date is ~d ~w ~d.', [D, MN, Y])
    ;   K == time -> Code = time(H, Mi), format(atom(T), 'The time is ~d:~|~`0t~d~2+.', [H, Mi])
    ;   K == year -> Code = year(Y), format(atom(T), 'The year is ~d.', [Y])
    ;   K == month -> Code = month(Mn), format(atom(T), 'The month is ~w.', [MN])
    ;   K == day -> Code = day(Dn), format(atom(T), 'The day is ~w.', [DN])
    ;   K == today -> Code = today(Dn, date(Y, Mo, D)), format(atom(T), 'Today is ~w, ~d ~w ~d.', [DN, D, MN, Y])
    ).

ex_ck_date(St, DT) :- expand_get(zone, Z), stamp_date_time(St, DT, Z).

ex_cap(A, B) :- sub_atom(A, 0, 1, _, C0), sub_atom(A, 1, _, 0, R), upcase_atom(C0, C), atom_concat(C, R, B).

ex_ck_weekday(monday, 1). ex_ck_weekday(tuesday, 2). ex_ck_weekday(wednesday, 3).
ex_ck_weekday(thursday, 4). ex_ck_weekday(friday, 5). ex_ck_weekday(saturday, 6).
ex_ck_weekday(sunday, 7).
ex_ck_month(january, 1). ex_ck_month(february, 2). ex_ck_month(march, 3). ex_ck_month(april, 4).
ex_ck_month(may, 5). ex_ck_month(june, 6). ex_ck_month(july, 7). ex_ck_month(august, 8).
ex_ck_month(september, 9). ex_ck_month(october, 10). ex_ck_month(november, 11). ex_ck_month(december, 12).

%% ---- WordNet -----------------------------------------------------------------

%% WordNet 3.0's four parts of speech (since 1.222.0; nouns alone through
%% 1.221.0). A noun phrase with an article is defined by the noun's senses,
%% a bare word (`What does run mean?', `What is today?') by every part of
%% speech it has, each up to the senses option; a noun's senses in a
%% lexicographer file of the knowledge base's nouns come first (`The
%% computer has a keyboard. What is a mouse?': the device before the
%% rodent). `X is a Y' follows X's hypernyms and its instance hypernyms
%% (`Is Paris a city?': an instance); `X is a part of Y' and `Y has an X'
%% follow Y's kinds up to one with a part, a member or a substance that is
%% X or a kind of X (`A wheel is a part of a car.': a car is a wheeled
%% vehicle, which has the part wheel).
ex_wn_takes(A) :-
    (   A = find_definition(X) ; A = find_explanation(X) ), !,
    ex_np_word(X, _).
ex_wn_takes(A) :-
    (   A = verify(C) ; A = check_truth(C) ), !,
    (   ex_isa_claim(C, _, _) -> true ; ex_part_claim(C, _, _) ).

ex_wn_run(find_definition(X), O) :- ex_wn_define(X, O).
ex_wn_run(find_explanation(X), O) :- ex_wn_define(X, O).
ex_wn_run(verify(C), O) :- ex_wn_claim(C, O).
ex_wn_run(check_truth(C), O) :- ex_wn_claim(C, O).

ex_wn_claim(C, O) :- ( ex_isa_claim(C, _, _) -> ex_wn_isa(C, O) ; ex_wn_part(C, O) ).

ex_np_word(np(N, _, _, _), N) :- atom(N), !.
ex_np_word(name(N), N) :- atom(N), !.
ex_np_word(N, N) :- atom(N), N \== none.

%% `X is a Y', `X is the Y', `Xs are Ys': the two nouns.
ex_isa_claim(C, X, Y) :-
    compound(C), C = copula(T, P, S, Pr),
    nonvar(T), P == pos,
    ex_np_word(S, X), nonvar(Pr), Pr = np(Y, _, _, _), atom(Y).

%% `X is a part of Y', `X is part of Y', `Y has an X': X and Y.
ex_part_claim(C0, X, Y) :-
    ex_unref(C0, C), compound(C),
    (   C = copula(_, pos, S, Of), nonvar(Of), Of = of(P, np(part, _, _, _))
    ->  ex_np_word(S, X), ex_np_word(P, Y)
    ;   C = clause(have, _, pos, P, S)
    ->  ex_np_word(P, Y), ex_np_word(S, X)
    ),
    atom(X), atom(Y).

ex_wn_dir(Dir) :-
    expand_get(wordnet, Dir),
    atom_concat(Dir, '/index.noun', F), exists_file(F).

ex_wn_define(X, O) :-
    (   \+ ex_wn_dir(_) -> O = none(no_wordnet)
    ;   ex_np_word(X, W),
        ( X = np(_, _, mass, _) -> Ps = [noun, verb, adj, adv] ; X = np(_, _, _, _) -> Ps = [noun] ; Ps = [noun, verb, adj, adv] ),
        findall(Ds, ( member(Pos, Ps), ex_wn_pos_defs(Pos, W, Ds) ), Dss),
        append(Dss, All), All \== []
    ->  O = found(All)
    ;   O = none(no_entry)
    ).

ex_wn_pos_defs(Pos, W, Ds) :-
    ex_wn_offsets(Pos, W, Offs), Offs \== [],
    expand_get(senses, Max),
    findall(I-Off, nth1(I, Offs, Off), IOs0),
    ( Pos == noun -> ex_wn_by_topic(IOs0, IOs1) ; IOs1 = IOs0 ),
    ex_take(Max, IOs1, IOs),
    findall(definition(W, S, G),
            ( member(I-Off, IOs), ex_wn_synset(Pos, Off, _, _, _, G), ( Pos == noun -> S = I ; S =.. [Pos, I] ) ), Ds).

%% The senses whose lexicographer file holds a first sense of a noun the
%% knowledge base names come first, the rest after, each in WordNet's order.
ex_wn_by_topic(IOs, IOs1) :-
    findall(L, ( '$ex_kb'(N, H, _, _), N \== hyp, ex_sub_const(H, C), ex_const_head(C, Nn),
                 ex_wn_offsets(noun, Nn, [O1|_]), ex_wn_synset(noun, O1, _, _, L, _) ), Ls0),
    sort(Ls0, Ls),
    (   Ls == [] -> IOs1 = IOs
    ;   partition([_-Off]>>( ex_wn_synset(noun, Off, _, _, L1, _), memberchk(L1, Ls) ), IOs, In, Out),
        append(In, Out, IOs1)
    ).

ex_const_head(the(X), N) :- ex_noun_mods(X, N, _, _).
ex_const_head(a(X), N) :- ex_noun_mods(X, N, _, _).

ex_wn_isa(C, O) :-
    ex_isa_claim(C, X, Y),
    (   \+ ex_wn_dir(_) -> O = none(no_wordnet)
    ;   ex_wn_offsets(noun, X, Offs), Offs \== []
    ->  (   ex_wn_path(Offs, Y, Off, Path)
        ->  (   ex_wn_synset(noun, Off, _, Ptrs, _, _), memberchk('@i'-_-n, Ptrs)
            ->  O = found([instance_of(X, Y, Path)])
            ;   O = found([is_a(X, Y, Path)])
            )
        ;   O = none(not_a_kind)
        )
    ;   O = none(no_entry)
    ).

ex_wn_part(C, O) :-
    ex_part_claim(C, X, Y),
    (   \+ ex_wn_dir(_) -> O = none(no_wordnet)
    ;   ex_wn_offsets(noun, X, OXs), OXs \== [], ex_wn_offsets(noun, Y, OYs), OYs \== []
    ->  (   member(OY, OYs), ex_wn_part_up(OY, OXs, 8, [], Rev, M)
        ->  reverse(Rev, Path), O = found([part_of(X, Y, Path, M)])
        ;   O = none(not_a_part)
        )
    ;   O = none(no_entry)
    ).

%% Up Y's kinds (eight steps at most) to one with a part, a member or a
%% substance (%p, %m, %s) that is one of X's senses or a kind of one (four
%% steps up at most); M names that part.
ex_wn_part_up(Off, OXs, _, Seen, [W|Seen], M) :-
    ex_wn_synset(noun, Off, [W|_], Ptrs, _, _),
    member(Sym-P-n, Ptrs), memberchk(Sym, ['%p', '%m', '%s']),
    ex_wn_reaches(P, OXs, 4), !,
    ex_wn_synset(noun, P, [M|_], _, _, _).
ex_wn_part_up(Off, OXs, D, Seen, Path, M) :-
    D > 0, D1 is D - 1,
    ex_wn_synset(noun, Off, [W|_], Ptrs, _, _),
    member(Sym-H-n, Ptrs), memberchk(Sym, ['@', '@i']),
    ex_wn_part_up(H, OXs, D1, [W|Seen], Path, M), !.

ex_wn_reaches(P, OXs, _) :- memberchk(P, OXs), !.
ex_wn_reaches(P, OXs, D) :-
    D > 0, D1 is D - 1,
    ex_wn_synset(noun, P, _, Ptrs, _, _),
    member(Sym-H-n, Ptrs), memberchk(Sym, ['@', '@i']),
    ex_wn_reaches(H, OXs, D1), !.

%% The synsets of a word of a part of speech: its index line found by
%% halving the file.
ex_wn_offsets(Pos, W0, Offs) :-
    ex_wn_dir(Dir),
    downcase_atom(W0, W),
    atomic_list_concat([Dir, '/index.', Pos], F),
    exists_file(F),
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

%% A synset of a part of speech's data file: its words, its pointers
%% (Symbol-Offset-Pos), its lexicographer file and its gloss; each read once
%% a process ('$ex_wn'/6, cleared when the wordnet option changes).
ex_wn_synset(Pos, Off, Words, Ptrs, Lex, Gloss) :-
    (   '$ex_wn'(Pos, Off, Words0, Ptrs0, Lex0, Gloss0) -> true
    ;   ex_wn_read(Pos, Off, Words0, Ptrs0, Lex0, Gloss0),
        assertz('$ex_wn'(Pos, Off, Words0, Ptrs0, Lex0, Gloss0))
    ),
    Words = Words0, Ptrs = Ptrs0, Lex = Lex0, Gloss = Gloss0.

ex_wn_read(Pos, Off, Words, Ptrs, Lex, Gloss) :-
    ex_wn_dir(Dir),
    atomic_list_concat([Dir, '/data.', Pos], F),
    setup_call_cleanup(open(F, read, S), ( stream_seek(S, Off), read_line_to_string(S, L) ), close(S)),
    (   sub_string(L, B, _, A, ' | ') -> sub_string(L, 0, B, _, Head), sub_string(L, _, A, 0, G0)
    ;   Head = L, G0 = ''
    ),
    atom_string(G1, G0), ex_trim(G1, Gloss),
    ex_fields(Head, [_, LexA, _, WC|Rest]),
    atom_number(LexA, Lex),
    atom_concat('0x', WC, Hex), atom_number(Hex, NW),
    N2 is NW * 2, length(WL, N2), append(WL, [PC|PtrF], Rest),
    findall(W, ( nth1(I, WL, W0), I mod 2 =:= 1, ex_wn_lemma(W0, W) ), Words),
    atom_number(PC, NP),
    ex_wn_ptrs(NP, PtrF, Ptrs).

%% An adjective's lemma may carry its place in parentheses (`galore(ip)').
ex_wn_lemma(W0, W) :-
    downcase_atom(W0, W1),
    (   sub_atom(W1, B, 1, _, '('), sub_atom(W1, _, 1, 0, ')') -> sub_atom(W1, 0, B, _, W) ; W = W1 ).

ex_wn_ptrs(0, _, []) :- !.
ex_wn_ptrs(N, [Sym, OffS, Pos0, _|Rest], [Sym-Off-Pos|Ps]) :-
    N1 is N - 1,
    atom_number(OffS, Off), ( Pos0 == s -> Pos = a ; Pos = Pos0 ),
    ex_wn_ptrs(N1, Rest, Ps).

%% A path up the hypernyms and the instance hypernyms from one of X's senses
%% (Off) to a synset with the word Y (twelve steps at most), each step named
%% by its synset's first word.
ex_wn_path(Offs, Y, Off, Path) :-
    member(Off, Offs),
    ex_wn_up([Off], Y, 12, [], Rev), !,
    reverse(Rev, Path).

ex_wn_up([Off|_], Y, _, Seen, [W|Seen]) :-
    ex_wn_synset(noun, Off, Ws, _, _, _), memberchk(Y, Ws), !, Ws = [W|_].
ex_wn_up([Off|Offs], Y, D, Seen, Path) :-
    D > 0, D1 is D - 1,
    ex_wn_synset(noun, Off, Ws, Ptrs, _, _), Ws = [W|_],
    (   member(Sym-H-n, Ptrs), memberchk(Sym, ['@', '@i']), ex_wn_up([H], Y, D1, [W|Seen], Path)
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
%% ---- doing -------------------------------------------------------------------

expand_handle(Key, Closure) :-
    must_be(atom, Key),
    retractall('$ex_handler'(Key, _)),
    assertz('$ex_handler'(Key, Closure)).

expand_unhandle(Key) :- retractall('$ex_handler'(Key, _)).

ex_do_takes(perform(C)) :- ex_cmd_verb(C, V), '$ex_handler'(V, _), !.
ex_do_takes(provide(_)) :- '$ex_handler'(provide, _), !.

ex_do_run(perform(C), O) :- !,
    ex_ir_text(C, T),
    (   ex_forbidden(C) -> O = false([prohibited(T)])
    ;   ex_cmd_verb(C, V), '$ex_handler'(V, H), once(call(H, C, Said))
    ->  ex_cmd_done(C, D), ex_store(D, SO),
        ( SO = done(Is) -> true ; Is = [] ),
        O = done([performed(T, Said)|Is])
    ;   O = none(not_done)
    ).
ex_do_run(provide(X), O) :-
    ex_ir_text(X, T), '$ex_handler'(provide, H),
    (   once(call(H, X, Said)) -> O = done([provided(T, Said)]) ; O = none(not_done) ).

ex_cmd_verb(C, V) :- compound(C), functor(C, clause, Ar), Ar >= 5, arg(2, C, imperative), arg(1, C, V), atom(V).

%% An avoid kept on the agenda forbids a command of its verb and its object.
ex_forbidden(C) :-
    '$ex_agenda'(_, avoid, A), compound(A), functor(A, clause, _),
    arg(1, A, V), arg(1, C, V1), V == V1,
    arg(5, A, O), arg(5, C, O1), O =@= O1, !.

%% The command done: its clause in the past, please taken away.
ex_cmd_done(C, D) :-
    C =.. [clause, V, imperative, P, S, O|R],
    (   R = [Js] -> exclude(==(adv(please)), Js, Js1), ( Js1 == [] -> R1 = [] ; R1 = [Js1] ) ; R1 = R ),
    D =.. [clause, V, past, P, S, O|R1].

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
        ->  ex_trim(Reply, R), ex_md_check(R, Cs), O = found([model(R)|Cs])
        ;   O = none(no_reply)
        )
    ;   O = none(no_model)
    ).

%% THE REPLY READ BACK (since 1.223.0): the model's reply read as English
%% (library(reasoning/mine)), each sentence's claim checked against the
%% knowledge base: agrees (proved), disagrees (disproved), not_known, unread
%% (no IR, or no logic form), other (a sentence that claims nothing).
ex_md_check(R, Cs) :-
    (   catch(mine_sentences(english, R, Ms), _, fail)
    ->  findall(checked(V, S), ( member(S-M, Ms), ex_md_verdict(M, V) ), Cs)
    ;   Cs = []
    ).

ex_md_verdict(mined(_, _, _, As, _), V) :-
    member(A, As), A =.. [F, C], memberchk(F, [store_fact, store_rule, store_definition]), !,
    ex_verify(C, O),
    (   O = found(_) -> V = agrees
    ;   O = false(_) -> V = disagrees
    ;   O = none(no_logic) -> V = unread
    ;   V = not_known
    ).
ex_md_verdict(mined(_, _, _, _, _), other) :- !.
ex_md_verdict(_, unread).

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
ex_say_outcome(N, agreed(V, Ts, Si), Ind, [L]) :- !,
    atomic_list_concat(Ts, ', ', TT),
    (   Si == [] -> format(atom(L), '~w~w: ~w, the tools agree (~w)', [Ind, N, V, TT])
    ;   atomic_list_concat(Si, ', ', ST),
        format(atom(L), '~w~w: ~w (~w; no answer from ~w)', [Ind, N, V, TT, ST])
    ).
ex_say_outcome(N, disputed(V, For, Ag), Ind, [L]) :- !,
    atomic_list_concat(For, ', ', FT), atomic_list_concat(Ag, ', ', AT),
    (   V == undecided
    ->  format(atom(L), '~w~w: disputed, and undecided: ~w against ~w', [Ind, N, FT, AT])
    ;   format(atom(L), '~w~w: disputed: ~w by ~w, against ~w; the more trusted says ~w', [Ind, N, V, FT, AT, V])
    ).
ex_say_outcome(N, unknown(_), Ind, [L]) :- !, format(atom(L), '~w~w: no tool knows', [Ind, N]).
ex_say_outcome(N, answers(As), Ind, Ls) :- !,
    findall(L, ( member(A, As),
                 (   A = answer(X, Ts) -> atomic_list_concat(Ts, ', ', TT), format(atom(L), '~w~w: ~w (~w)', [Ind, N, X, TT])
                 ;   A = refuted(S), format(atom(L), '~w~w: not taken, the knowledge base disagrees: ~w', [Ind, N, S])
                 ) ), Ls).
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
ex_item_text(definition(W, I, G), X) :-
    (   integer(I) -> format(atom(X), '~w, sense ~d: ~w', [W, I, G])
    ;   I =.. [Pos, N], ex_pos_name(Pos, PN), format(atom(X), '~w (~w), sense ~d: ~w', [W, PN, N, G])
    ).
ex_pos_name(verb, 'a verb').
ex_pos_name(adj, 'an adjective').
ex_pos_name(adv, 'an adverb').
ex_item_text(instance_of(W, K, P), X) :-
    atomic_list_concat(P, ' > ', PT),
    ex_a(K, AK),
    format(atom(X), 'true: ~w is an instance of ~w (~w)', [W, AK, PT]).
ex_item_text(part_of(W, Y, P, M), X) :-
    atomic_list_concat(P, ' > ', PT),
    ex_a(W, AW), ex_a(Y, AY),
    format(atom(X), 'true: ~w is a part of ~w (~w, which has the part ~w)', [AW, AY, PT, M]).

%% A noun with its indefinite article (an before a vowel's letter).
ex_a(W, A) :-
    (   sub_atom(W, 0, 1, _, C), memberchk(C, [a, e, i, o, u]) -> atom_concat('an ', W, A) ; atom_concat('a ', W, A) ).
ex_item_text(is_a(W, K, P), X) :-
    atomic_list_concat(P, ' > ', PT),
    format(atom(X), 'true: a ~w is a kind of ~w (~w)', [W, K, PT]).
ex_item_text(model(R), X) :- format(atom(X), 'the model says: ~w', [R]).
ex_item_text(stored(T), X) :- format(atom(X), 'kept: ~w', [T]).
ex_item_text(queued(K, T), X) :- format(atom(X), 'on the agenda (~w): ~w', [K, T]).
ex_item_text(reply(T), X) :- format(atom(X), 'the reply: ~w', [T]).
ex_item_text(known(T), X) :- format(atom(X), 'known already: ~w', [T]).
ex_item_text(withdrawn(T, older), X) :- !, format(atom(X), 'withdrawn, an older fact the new one disagrees with: ~w', [T]).
ex_item_text(withdrawn(T, newer), X) :- !, format(atom(X), 'withdrawn, the new fact an older one disagrees with: ~w', [T]).
ex_item_text(alternative(T), X) :- format(atom(X), 'kept apart, another reading: ~w', [T]).
ex_item_text(performed(T, S), X) :- format(atom(X), 'done: ~w (~w)', [T, S]).
ex_item_text(provided(T, S), X) :- format(atom(X), 'given: ~w (~w)', [T, S]).
ex_item_text(prohibited(T), X) :- format(atom(X), 'not done, an earlier sentence forbids it: ~w', [T]).
ex_item_text(checked(V, S), X) :- ex_checked_text(V, W), format(atom(X), '~w: ~w', [W, S]).
ex_item_text(I, X) :- format(atom(X), '~q', [I]).

ex_how_text(fact(C), T) :- format(atom(T), 'shown by ~w', [C]).
ex_how_text(rule(C), T) :- format(atom(T), 'shown for any individual of ~w', [C]).
ex_how_text(other(H), T) :- ex_how_text(H, T0), format(atom(T), '~w, in another reading of a statement', [T0]).
ex_how_text(number(E), T) :- format(atom(T), 'worked out: ~w', [E]).
ex_how_text(clock(E), T) :- format(atom(T), 'the clock says: ~w', [E]).

ex_why(not_known, 'nothing known proves it or its denial').
ex_why(no_logic, 'level 2 has no logic form for it').
ex_why(no_entry, 'no entry').
ex_why(no_wordnet, 'WordNet''s files are not there').
ex_why(not_a_kind, 'no path up its hypernyms reaches it').
ex_why(not_a_part, 'none of its kinds has it as a part').
ex_why(not_done, 'the handler did not do it').
ex_why(kept_both, 'both facts are kept (expand_set(revise, keep))').
ex_why(not_withdrawn, 'no kept fact is the one it disagrees with; nothing is withdrawn').

ex_checked_text(agrees, 'the reply agrees with the knowledge base').
ex_checked_text(disagrees, 'the reply disagrees with the knowledge base').
ex_checked_text(not_known, 'the reply says what the knowledge base does not know').
ex_checked_text(unread, 'the reply has a sentence that is not read').
ex_checked_text(other, 'the reply has a sentence that claims nothing').
ex_why(no_question, 'no question before it').
ex_why(no_query, 'no query').
ex_why(no_model, 'no model (expand_set(model, on), and a key or a stub)').
ex_why(no_reply, 'the model gave no reply').
ex_why(failed, 'the tool failed').
ex_why(division_by_zero, 'a division by zero').
ex_why(W, T) :- format(atom(T), '~q', [W]).

%% coding/plan/derive.pl -- METHOD B (since 2.8.0): a task made a program
%% by the REASONING, with the language model as a knowledge base alone.
%%
%%     program_derive(+Task, -Result)
%%     program_derive(+Task, +Options, -Result)
%%     program_compose(+Sig, +Facts, +Options, -Result)
%%     program_derive_concepts(-Concepts)
%%     program_rebuild(+Root, +Concepts, +Options, -Result)
%%     concept_library_read(+File, -Concepts)
%%     derive_prompt(-System)
%%
%% The owner (2026-12-13): "my goal is reasoning itself can find functions
%% and their contents". Method A (coding/plan/ask.pl, program_plan/3)
%% asks the model once for the sheets of every function the task needs:
%% the model designs the program. Here the reasoning keeps an AGENDA of
%% CONCEPTS and asks the model about ONE concept at a time:
%%
%%   1. the agenda starts with the concept the task names (its signature,
%%      where the task gives one: `is_prime(n: int) -> bool: ...');
%%   2. for the first concept on it, the model is asked a question of
%%      knowledge: the concept's definition in a definition language of
%%      English sentences (below), the inputs it refuses, the ranges the
%%      task allows, and facts (`FACT: is_prime(7) is true.');
%%   3. the reasoning READS the definition with its own grammar: the form
%%      of the sentence chooses the template (`the number of d from 1 to
%%      n such that ...' a count, `the sum of ...' a fold, `Start with
%%      ... While ...' an iterate), and each call in it of a name that is
%%      no parameter, no call of the formula language and no concept known
%%      is a NEW CONCEPT, put on the agenda with the definition that uses
%%      it (count_divisors(n) in `is_prime(n) is n > 1 and
%%      count_divisors(n) == 2');
%%   4. until the agenda is empty; then the concepts the task's concept
%%      reaches are sheets (coding/plan/sheet.pl), and the program is
%%      built, checked, run on the facts and on the edges as method A's;
%%   5. a fault is said to the concept it is about, alone: its last answer
%%      and the sentences, and the model answers for that concept again
%%      (round `derive_repair'), `repairs' times at most for each;
%%   6. once the check passes, THE PROBE (since 2.9.0, below): inputs of
%%      the task's function bigger than any fact's, their outcomes asked
%%      of the model and held to the program's; where one differs, the
%%      calls the program made are walked, the model asked what each
%%      should give, to the concept whose outcome is wrong while its own
%%      calls' are right, and that concept takes the fact and is repaired.
%%
%% SINCE 2.10.0 THE REASONING DEFINES WHAT IT CAN ITSELF. The owner:
%% "reasoning couldn't solve anything and asks every little steps from
%% the model ... use less model call and use more reasoning inference
%% power in method B". The model's facts are the reasoning's data:
%%
%%   a. the reasoning searches a definition of the concept from its facts
%%      (coding/plan/infer.pl) where that can save a question: where the
%%      model's does not read, does not hold, or names concepts that the
%%      same answer does not define, the reasoning's is used -- no repair is
%%      asked, and the concepts the model's named are never asked about
%%      (dv_reason/10). Never where the task's own examples are the only
%%      evidence (3.2.0);
%%   b. the probe's inputs are made from the task's signature at the
%%      start, and the first question asks their OUTCOMES with the
%%      definition: the probe asks nothing of its own, and the outcomes
%%      are held out from the search, a check of what it found;
%%   c. the concepts a definition names are asked in ONE question (four
%%      at most, CONCEPT: before each) where they are several;
%%   d. a fault grouped to a concept is mended first without a question
%%      (dv_mend/4): the model's own definition where the reasoning's was
%%      in use, then a new search from the facts and the taught ones, held
%%      to the whole program and to the task's outcomes; a repair is asked
%%      only where neither holds.
%%
%% SINCE 2.11.0 ONE QUESTION A CYCLE. The owner: "Is it possible at each
%% cycle aggregate all question in one call to model?":
%%
%%   e. THE TREE IN ONE ANSWER: every question asks the model to define,
%%      after a line CONCEPT: name, the new concepts its definitions name,
%%      and theirs, in the same answer. The parts are kept in Tried as
%%      '$given'; a concept the agenda reaches with a part given is read
%%      from it (round given(Concept)) and asked nothing;
%%   f. ALL REPAIRS IN ONE QUESTION: after a check, the concepts whose
%%      faults the reasoning cannot mend are asked again in one question
%%      (`THERE ARE SEVERAL CONCEPTS TO DEFINE AGAIN'), each part after a
%%      line CONCEPT: name;
%%   g. THE WALK ASKS ONCE: at a difference of the probe, one question
%%      asks the outcomes of the traced calls level by level (20 at most);
%%      the walk reads them, and asks again only of a call they do not
%%      answer.
%%
%% SINCE 2.12.0 A HELPER THE REASONING NAMES. The search of a concept's
%% definition (infer.pl, helpers(true)) may find a formula over a fold
%% that no sentence of the language holds whole (`is_perfect(n) is (n >
%% 0) and (sum_for_is_perfect(n) == (n + n))'): it names the fold a
%% helper concept and defines it with facts of its own. The helpers are
%% concepts of Known while the line is checked (dv_helpers_known/4), and
%% kept when the line is used (round helper(Name), Tried's `'$helpers'');
%% the model's own helper, which its definition names, is never asked
%% about. Since 2.13.0 a line may name two helpers, each a concept (round
%% helper(Name) for each). Since 2.16.0 one helper's definition may call
%% the other (the search's form nested3: a fold of a fold of a fold, or a
%% formula of a fold of a fold): the two are made concepts together, and
%% program_compose/4 makes such a program with no model
%% (`cumulative_prime_count').
%%
%% The model gives no JSON, no kind's name and no list of functions: it
%% defines one meaning at a time, and the program's parts are the ones
%% the reasoning found. Result is the form of program_plan/3's:
%% planned(Program, Sheets, Log) or failed(Faults, Log), Log a list of
%% round(derive(Concept) | derive_repair(Concept), Faults), the faults of
%% the answer as it was read, and round(check, Faults), the faults the
%% check of the whole program found, before the questions they start;
%% since 2.9.0 round(derive_probe(Concept) | derive_fact(Concept),
%% Faults) for a question of the probe (the calls the model gave no
%% outcome of), round(probe, Differences), and round(located(Concept),
%% [Sentence]) for the concept the walk found; since 2.10.0
%% round(infer(Concept), []) where the reasoning's definition took the
%% place of the model's, and round(switch(Concept), []) where a fault sent
%% the concept back to the model's; since 2.11.0
%% round(given(Concept), Faults) for a part an earlier answer gave, read
%% with no question; since 2.12.0 round(helper(Name), []) for a helper
%% concept the reasoning named and defined, after the round infer of the
%% concept whose definition calls it.
%% Options:
%%   name(N)        the program's name (task)
%%   repairs(R)     questions again about one concept, at most (2)
%%   questions(Q)   questions in all, at most (40)
%%   edges(E)       as program_plan/3's
%%   probes(P)      rounds of the probe, at most (4; 0 for none)
%%   infer(B)       the reasoning's own definitions (true; false: 2.9.0's
%%                  flow, every definition the model's)
%%   infer_seconds(S)  cputime for one search (10)
%%   library(File)  a concept library (below): its concepts known, and
%%                  the program's new ones written to it
%%   known(Cs)      concepts known from the start, the library's terms
%%                  (since 2.24.0, below); nothing is written
%%
%% A stub for a test is reason_live_stub(Key, derive, Reply) (or
%% derive_repair, derive_probe, derive_fact), Key a part of the question
%% (`ALSO give the OUTCOME' the first question that asks outcomes, `THERE
%% ARE SEVERAL CONCEPTS TO DEFINE' a question about several, `THERE ARE
%% SEVERAL CONCEPTS TO DEFINE AGAIN' a repair of several):
%% `THE CONCEPT TO DEFINE:\nname' names the concept the question is
%% about, and a call a probe's question asks about is written as it is
%% (`  name(1, [2, 3])').

:- use_module('coding/plan/sheet.pl').
:- use_module('coding/plan/ask.pl').
:- use_module('coding/plan/infer.pl').
:- use_module('coding/ir/program.pl').
:- use_module(library(reasoning/live)).
:- use_module(library(json)).

program_derive(Task, Result) :-
    program_derive(Task, [], Result).

program_derive(Task, Options, Result) :-
    (   memberchk(name(Name), Options) -> true ; Name = task ),
    (   memberchk(repairs(R), Options) -> true ; R = 2 ),
    (   memberchk(questions(Q), Options) -> true ; Q = 40 ),
    (   memberchk(edges(E), Options) -> true ; E = true ),
    (   memberchk(probes(PN), Options) -> true ; PN = 4 ),
    (   memberchk(infer(IB), Options) -> true ; IB = true ),
    (   memberchk(infer_seconds(IS), Options) -> true ; IS = 10 ),
    ( IB == true -> nb_setval('$dv_infer', on(IS)) ; nb_setval('$dv_infer', off) ),
    (   pla_model
    ->  (   dv_task_signature(Task, Sig)
        ->  Sig = sig(F, Ps, _), length(Ps, N), W = w(F, N, root(Sig)),
            (   dv_examples_enough(Task, Sig)
            ->  Tried0 = ['$examples'-true]
            ;   PN > 0, dv_sig_probe_calls(Sig, Asked), Asked \== []
            ->  Tried0 = ['$asked'-Asked]
            ;   Tried0 = []
            )
        ;   W = w('$root', _, root(none)), Tried0 = [], F = '$root'
        ),
        (   memberchk(library(LF), Options)
        ->  concept_library_read(LF, Lib),
            dv_library_known(Lib, F, KnownL)
        ;   KnownL = []
        ),
        (   memberchk(known(Given), Options)
        ->  findall(G, ( member(G, Given), G = concept(GN, _, _, _, _, _),
                         \+ memberchk(c(GN, _, _, _), KnownL) ), Given1),
            dv_library_known(Given1, F, KnownG)
        ;   KnownG = []
        ),
        append(KnownL, KnownG, Known0),
        nb_setval('$dv_final', none),
        dv_loop(dv(Task, Name-E-PN, R, none, Known0, [W], Q, [], Tried0), Result0),
        (   Result0 = planned(P, Sheets, Log),
            ( nonvar(LF) ; KnownG \== [] ),
            nb_getval('$dv_final', Root-KnownF), Root \== none
        ->  dv_library_used(Root, KnownF, KnownL, Used),
            findall(round(library(U), []), member(U, Used), LRs),
            dv_library_used(Root, KnownF, KnownG, UsedG),
            findall(round(known(U), []), member(U, UsedG), KRs),
            append([Log, LRs, KRs], Log1),
            Result = planned(P, Sheets, Log1),
            (   nonvar(LF) -> dv_library_learn(LF, Root, KnownF) ; true )
        ;   Result = Result0
        )
    ;   Result = failed(['no model'], [])
    ).

%% ---- the concept library (since 2.15.0) ----------------------------------------------
%%
%% The owner (2026-12-13), from a review: "make Method B the foundation of
%% the next generation of the coding system": the knowledge a model gave
%% once is KEPT. A library is a file of concept(Name, Sig, Line, Refuses,
%% Ranges, Facts) terms, each a concept of a program the check and the
%% probe held. With library(File), program_derive/3 starts with the
%% library's concepts known (but one named as the task's function): the
%% agenda asks nothing of one, the search calls them (infer.pl's
%% concepts(Ks)), and the model's question lists them; a program made
%% adds the concepts it reaches and the library had not (round
%% library(Name) for each it took from there). program_compose/4 makes a
%% program from facts and the library with NO model.

%% KNOWN CONCEPTS GIVEN (since 2.24.0): with known(Concepts), a list of
%% the library's terms, program_derive/3 starts with those concepts known
%% too, after the library's (a name the library holds is the library's,
%% and the one named as the task's function is not taken), and Log gets
%% round(known(Name), []) for each the program took from them. So the
%% functions of one task share their concepts: program_derive_concepts/1
%% gives what a program made reaches, and the next function's derive
%% takes it (coding/endpoint/derive_note.pl). Nothing is written to a
%% file.

%% program_derive_concepts(-Concepts): after a program_derive/3 that
%% answered planned, the concepts its program reaches, the task's
%% function first, as the library's terms concept(Name, Sig, Line,
%% Refuses, Ranges, Facts); [] where it made none.
program_derive_concepts(Cs) :-
    (   catch(nb_getval('$dv_final', Root-Known), _, fail),
        Root \== none
    ->  dv_reached(Root, Known, Rs),
        findall(concept(N, Sig, Line, Rq, Rg, Facts),
                ( member(c(N, Sig, _, def(_, Rq, Rg, Facts, _, Line)), Rs),
                  atom(Line) ),
                Cs)
    ;   Cs = []
    ).

%% program_rebuild(+Root, +Concepts, +Options, -Result) (since 2.24.4):
%% the program of Root from concepts already made (the library's terms,
%% as program_derive_concepts/1 gives them), with NO model: the concepts
%% Root reaches made sheets, the program built, and the check a derive
%% makes -- each concept's facts run by the reference, then the edges
%% (edges(false) for none). Result is planned(Program, Sheets, Reached),
%% Reached the concepts the program reaches, Root first, or
%% failed(Faults). The coding endpoint builds a function again so with
%% the concepts a later function of its task made
%% (coding/endpoint/derive_note.pl).
program_rebuild(Root, Concepts, Options, Result) :-
    (   memberchk(edges(E), Options) -> true ; E = true ),
    findall(C, ( member(T, Concepts), catch(dv_lib_concept(T, C), _, fail) ), Known),
    length(Concepts, N0), length(Known, N1),
    (   N0 =:= N1, memberchk(c(Root, _, _, _), Known)
    ->  catch(dv_check(Root, Known, Root-E-0, Outcome), _, Outcome = faults(['the check raised'])),
        (   Outcome = ok(P, Sheets)
        ->  dv_reached(Root, Known, Rs),
            findall(T, ( member(c(N, _, _, _), Rs), member(T, Concepts), T = concept(N, _, _, _, _, _) ), Reached),
            Result = planned(P, Sheets, Reached)
        ;   Outcome = faults(Fs),
            Result = failed(Fs)
        )
    ;   Result = failed(['a concept given does not read, or none is the root'])
    ).

%% The concepts of a library file ([] where there is none).
concept_library_read(File, Cs) :-
    (   exists_file(File)
    ->  setup_call_cleanup(open(File, read, S), dv_lib_terms(S, Cs), close(S))
    ;   Cs = []
    ).

dv_lib_terms(S, Cs) :-
    read_term(S, T, []),
    (   T == end_of_file -> Cs = []
    ;   T = concept(_, _, _, _, _, _) -> Cs = [T|Cs1], dv_lib_terms(S, Cs1)
    ;   dv_lib_terms(S, Cs)
    ).

%% The library's concepts made concepts, but those named Skip.
dv_library_known(Lib, Skip, Known) :-
    findall(C, ( member(E, Lib), E = concept(N, _, _, _, _, _), N \== Skip,
                 catch(dv_lib_concept(E, C), _, fail) ), Known).

dv_lib_concept(concept(N, Sig, Line, Rq, Rg, Facts), C) :-
    dv_sig_text(Sig, ST),
    format(atom(Ans), 'SIGNATURE: ~w~nDEFINITION: ~w.', [ST, Line]),
    dv_line_concept(c(N, Sig, Ans, def(_, Rq, Rg, Facts, _, _)), Line, C).

%% The concepts the program reaches that the library gave (in the order
%% they are reached), as the library has them.
dv_library_used(Root, Known, Known0, Used) :-
    dv_reached(Root, Known, Cs),
    findall(N, ( member(c(N, _, _, def(_, _, _, _, _, Line)), Cs), N \== Root, memberchk(c(N, _, _, def(_, _, _, _, _, Line0)), Known0), Line0 == Line ), Used).

%% The concepts the program reaches, written to the library where it has
%% none of their names. Where the program has another definition of one that
%% is there (a repair corrected it, 3.2.0), nothing is written: the new
%% concepts would stand beside a helper that they were not made with.
dv_library_learn(File, Root, Known) :-
    concept_library_read(File, Lib),
    dv_reached(Root, Known, Cs),
    findall(concept(N, Sig, Line, Rq, Rg, Facts),
            ( member(c(N, Sig, _, def(_, Rq, Rg, Facts, _, Line)), Cs),
              atom(Line),
              \+ memberchk(concept(N, _, _, _, _, _), Lib),
              \+ ( member(c(M, _, _, def(_, _, _, _, _, LineM)), Cs), memberchk(concept(M, _, LineL, _, _, _), Lib), LineL \== LineM ) ),
            New),
    (   New == [] -> true
    ;   setup_call_cleanup(open(File, append, S),
                           forall(member(E, New), ( writeq(S, E), write(S, '.'), nl(S) )),
                           close(S))
    ).

%% program_compose(+Sig, +Facts, +Options, -Result): the function of Sig
%% from its facts and the library, with NO model: the search, the
%% library's concepts known (each a leaf it may call) and helpers of its
%% own, keeps the first definition the check holds; the program is that
%% concept and what it reaches. Result is planned(Program, Sheets, Log),
%% Log [round(compose(Name), []), round(library(N), []) ...,
%% round(helper(H), []) ...], or failed(Faults, Log). Options:
%%   library(File)    the library (none: an empty one)
%%   seconds(S)       cputime for the search (30)
%%   ranges(Rg)       the parameters' ranges ([range(P, Lo, Hi)])
%%   learn(B)         write the program's new concepts to the library (true)
program_compose(Sig, Facts0, Options, Result) :-
    Sig = sig(N, _, _),
    (   memberchk(library(LF), Options) -> concept_library_read(LF, Lib) ; Lib = [], LF = none ),
    (   memberchk(seconds(DS), Options) -> true ; DS = 30 ),
    (   memberchk(ranges(Rg), Options) -> true ; Rg = [] ),
    (   memberchk(learn(Learn), Options) -> true ; Learn = true ),
    findall(fact(N, As, O), member(fact(N, As, O), Facts0), Facts),
    dv_library_known(Lib, N, Known),
    format(atom(Ans0), 'SIGNATURE: ~w', [N]),
    C0 = c(N, Sig, Ans0, def(json([]), [], Rg, Facts, [], '')),
    dv_known_concepts(N, Known, Ks),
    NE = N-true-0,
    (   Facts \== [],
        catch(infer_definition(Sig, Facts, [deadline(DS), helpers(true), concepts(Ks),
                                            verify(dv_try_line(C0, Known, NE, [], ''))], Line),
              error(_, _), fail)
    ->  dv_line_concept(C0, Line, Ci),
        dv_line_helpers(C0, Line, Known, Hcs),
        foldl([Ch, Ka, Kb]>>dv_replace(Ka, Ch, Kb), Hcs, Known, KnownH),
        dv_replace(KnownH, Ci, Known1),
        dv_reached(N, Known1, Cs),
        findall(S, ( member(C1, Cs), dv_sheet(C1, S, []) ), Sheets),
        plan_program(N, Sheets, P, []),
        findall(round(library(U), []), ( member(c(U, _, _, _), Cs), U \== N, memberchk(c(U, _, _, _), Known) ), LRs),
        findall(round(helper(HN), []), member(c(HN, _, _, _), Hcs), HRs),
        append([[round(compose(N), [])], LRs, HRs], Log),
        Result = planned(P, Sheets, Log),
        (   Learn == true, LF \== none -> dv_library_learn(LF, N, Known1) ; true )
    ;   Result = failed(['the search found no definition the facts and the library hold'], [round(compose(N), [])])
    ).

%% ---- the loop ------------------------------------------------------------------------
%%
%% dv(Task, Name-Edges-Probes, Repairs, Root, Known, Agenda, Questions,
%% Log, Tried): Root the task's concept's name once known; Known
%% [c(Name, Sig, Answer, Def)] in the order they were defined; Agenda
%% [w(Name, Arity, Use)]; Tried [Name-K], the repairs asked of each
%% concept, '$probe'-K, the probe's rounds, and '$answers'-Facts, the
%% model's outcomes of the probe's inputs (asked once: they are the
%% task's, whatever the definitions).

dv_loop(dv(T, NE, R, Root, Known, [W|Ws], Q, Log, Tried), Result) :- !,
    W = w(N, _, _),
    (   N \== '$root', memberchk(c(N, _, _, _), Known)
    ->  dv_loop(dv(T, NE, R, Root, Known, Ws, Q, Log, Tried), Result)
    ;   dv_given_want([W|Ws], Tried, GW, Part, Ws1, Tried1)
    ->  dv_answer(dv(T, NE, R, Root, Known, Ws1, Q, Log, Tried1), GW, none, derive(given), Part, top(Result))
    ;   W = w(_, _, used(_, _)),
        dv_batch(Ws, Known, More, Ws1),
        More \== []
    ->  dv_ask_batch(dv(T, NE, R, Root, Known, Ws1, Q, Log, Tried), [W|More], top(Result))
    ;   dv_ask(dv(T, NE, R, Root, Known, Ws, Q, Log, Tried), W, none, top(Result))
    ).
dv_loop(dv(T, NE, R, Root, Known0, [], Q, Log, Tried), Result) :-
    dv_helpers_typed(Known0, Known),
    dv_check(Root, Known, NE, Outcome),
    (   Outcome = ok(Program, Sheets)
    ->  dv_probe(dv(T, NE, R, Root, Known, [], Q, Log, Tried), Program, Sheets, Result)
    ;   Outcome = faults(Fs),
        append(Log, [round(check, Fs)], Log1),
        dv_group(Fs, Root, Known, Groups),
        dv_repairs(Groups, dv(T, NE, R, Root, Known, [], Q, Log1, Tried), Result)
    ).

%% Each concept with faults, in the order the concepts were defined: mended
%% with no question where it can be (dv_suspect/3, dv_mend/4), else put
%% on the list of the cycle's repairs; since 2.11.0 the repairs of one
%% check are asked in ONE question (dv_ask_repairs/3), each concept's last
%% answer and faults in a part of it; then the loop goes on (a new concept
%% a repair names is on the agenda).
dv_repairs(Gs, S, Result) :-
    dv_repairs_(Gs, S, [], Result).

dv_repairs_([], S, Asks0, Result) :-
    reverse(Asks0, Asks),
    (   Asks == []
    ->  dv_loop(S, Result)
    ;   Asks = [ask(W, Prev)]
    ->  dv_ask(S, W, Prev, top(Result))
    ;   dv_ask_repairs(S, Asks, top(Result))
    ).
dv_repairs_([N-Fs|Gs], S0, Asks, Result) :-
    S0 = dv(_, _, R, Root, Known, _, _, _, Tried),
    findall(O, member(O-_, Gs), Others),
    (   dv_suspect(N, S0, S1)
    ->  dv_repairs_(Gs, S1, Asks, Result)
    ;   dv_suspect_unread(N, S0, S1, M, Prev)
    ->  memberchk(c(M, MSig, _, _), Known),
        dv_use(M, Root, Known, MSig, MUse),
        MSig = sig(_, MPs, _), length(MPs, MAr),
        dv_add_ask(ask(w(M, MAr, MUse), Prev), Asks, Asks1),
        dv_repairs_(Gs, S1, Asks1, Result)
    ;   dv_mend(N, Others, S0, S1)
    ->  dv_repairs_(Gs, S1, Asks, Result)
    ;   dv_local_fixes([formula, definition, fact], N, Fs, S0, S1, Taken),
        (   Taken == yes
        ->  dv_loop(S1, Result)
        ;   (   memberchk(N-K, Tried) -> true ; K = 0 ),
            (   K >= R
            ->  S1 = dv(_, _, _, _, _, _, _, Log1, _),
                Result = failed(Fs, Log1)
            ;   memberchk(c(N, Sig, Ans, _), Known),
                dv_use(N, Root, Known, Sig, Use),
                Sig = sig(_, Ps, _), length(Ps, Ar),
                dv_add_ask(ask(w(N, Ar, Use), prev(Ans, Fs)), Asks, Asks1),
                dv_repairs_(Gs, S1, Asks1, Result)
            )
        )
    ).

%% ---- one part of a concept corrected (bugyguard's; 3.1.0) -------------------------
%%
%% Before a whole answer is asked again, a small model is asked for the
%% faulty part alone, in one of three ways, each once a concept: the
%% updates of a loop that makes no progress, the DEFINITION line a fault
%% of its own names, and the FACTs that alone disagree with a definition
%% that reads. The model supplies formulas and facts, never code.
%%
%% EACH QUESTION COUNTS, TAKEN OR NOT (3.1.0): it is one of questions(Q),
%% its round is in the log and its mark in Tried. Before, a reply that did
%% not fit left the state as it was: nothing of the question was counted
%% or logged, and it was asked again in each round.
dv_local_fixes([], _, _, S, S, no).
dv_local_fixes([W|Ws], N, Fs, S0, S, Taken) :-
    (   dv_local_fix(W, N, Fs, S0, S1, T1) -> true ; S1 = S0, T1 = no ),
    (   T1 == yes
    ->  S = S1, Taken = yes
    ;   dv_local_fixes(Ws, N, Fs, S1, S, Taken)
    ).

dv_not_taken('the reply was not taken').

%% The state after a question: one less, its round logged, its mark set.
dv_asked_one(dv(T, NE, R, Root, Known, Ws, Q, Log, Tried), Mark, Round, Said,
             dv(T, NE, R, Root, Known, Ws, Q1, Log1, [Mark|Tried])) :-
    Q1 is Q - 1,
    append(Log, [round(Round, Said)], Log1).

%% A concept corrected: in the place of the old one, and the concepts its
%% new line names and nobody defined on the agenda.
dv_put_concept(C, dv(T, NE, R, Root, Known0, Ws0, Q, Log, Tried), dv(T, NE, R, Root, Known, Ws, Q, Log, Tried)) :-
    C = c(N, _, _, def(_, _, _, _, Calls, _)),
    dv_replace(Known0, C, Known),
    dv_wants(Calls, N, C, Known, Ws0, Ws).

%% An answer with another DEFINITION line: its tagged lines, each on a
%% line of its own. By the tag, as the old line may stand on several lines
%% of the answer, or after an apostrophe of a sentence.
dv_answer_line(Ans0, Line, Ans) :-
    dv_lines(Ans0, Tagged0),
    (   memberchk(definition-_, Tagged0) -> Tagged = Tagged0
    ;   Tagged = [definition-Line|Tagged0]
    ),
    findall(L, ( member(Tag-T0, Tagged),
                 ( Tag == definition -> T = Line ; T = T0 ),
                 upcase_atom(Tag, U), format(atom(L), '~w: ~w', [U, T]) ), Ls),
    atomic_list_concat(Ls, '\n', Ans).

%% The DEFINITION line of an answer that is not accepted yet: the answer
%% with the corrected line, to be read again, or `none'.
dv_line_asked(w(N, _, _), Reply, C, Fs, S0, S, ReplyNew) :-
    S0 = dv(T, _, _, _, _, _, Q, _, Tried),
    Q > 0,
    \+ memberchk('$def'-N, Tried),
    nonvar(C),
    C = c(N, Sig, _, def(_, _, _, _, _, Line)),
    Line \== '',
    findall(F, ( member(F, Fs), dv_definition_fix_fault(F) ), DFs),
    DFs \== [],
    (   dv_ask_line(T, Sig, Line, DFs, NewLine)
    ->  dv_answer_line(Reply, NewLine, ReplyNew),
        S0 = dv(T, NE, R, Root, Known, Ws, Q, Log, Tried),
        Q1 is Q - 1,
        S = dv(T, NE, R, Root, Known, Ws, Q1, Log, ['$def'-N|Tried])     % dv_answer/6 logs the round
    ;   ReplyNew = none,
        dv_not_taken(No),
        dv_asked_one(S0, '$def'-N, derive_definition_fix(N), [No], S)
    ).

%% The question for one DEFINITION line, and a new line that reads.
dv_ask_line(T, Sig, Line, DFs, NewLine) :-
    derive_local_definition_system(System),
    dv_local_definition_user(T, Sig, Line, DFs, User),
    lv_ask(derive_definition_fix, System, User, Reply),
    atom(Reply),
    dv_definition_reply_text(Reply, NewLine),
    NewLine \== Line,
    dv_line_reads(NewLine, Sig, [], _, _).

%% A corrected line read as an answer's line is: a count or a fold in
%% parentheses inside a formula, the form that the fault's own hint asks
%% for, is a helper (dv_lift/4; before, such a line was not taken).
dv_line_reads(Line0, Sig, Ranges, Line, Lifted) :-
    dv_lift(Line0, Sig, Line, Hs),
    dv_definition(Line, Sig, _, _, []),
    dv_lifted_concepts(Hs, Ranges, Lifted, []).

%% The helpers that a concept's new line took, known before it.
dv_put_helpers(C, Lifted, dv(T, NE, R, Root, Known0, Ws, Q, Log0, Tried), dv(T, NE, R, Root, Known, Ws, Q, Log, Tried)) :-
    dv_lifted_reached(C, Lifted, Keep),
    foldl([Cl, Ka, Kb]>>dv_replace(Ka, Cl, Kb), Keep, Known0, Known),
    findall(round(lifted(LN), []), member(c(LN, _, _, _), Keep), LRs),
    append(Log0, LRs, Log).

%% The updates of a loop that can stay where it is.
dv_local_fix(formula, N, Fs, S0, S, Taken) :-
    S0 = dv(T, _, _, _, Known, _, Q, _, Tried),
    Q > 0,
    \+ memberchk('$local'-N, Tried),
    memberchk(c(N, Sig, Ans, def(_, Rq, Rg, Facts, _, Line)), Known),
    dv_loop_fix_targets(Fs, Targets),
    Targets \== [],
    derive_local_formula_system(System),
    dv_local_formula_user(T, Sig, Line, Targets, User),
    (   lv_ask(derive_formula_fix, System, User, Reply),
        atom(Reply),
        dv_fix_parse(Reply, Targets, News),
        dv_fix_apply(Line, Ans, Sig, Known, N, Targets, News, LineNew, AnsNew),
        dv_line_concept(c(N, Sig, AnsNew, def(_, Rq, Rg, Facts, _, _)), LineNew, C)
    ->  dv_asked_one(S0, '$local'-N, derive_formula_fix(N), [], S1),
        dv_put_concept(C, S1, S), Taken = yes
    ;   dv_not_taken(No),
        dv_asked_one(S0, '$local'-N, derive_formula_fix(N), [No], S), Taken = no
    ).
%% The DEFINITION line of a concept whose fault names it.
dv_local_fix(definition, N, Fs, S0, S, Taken) :-
    S0 = dv(T, _, _, _, Known, _, Q, _, Tried),
    Q > 0,
    \+ memberchk('$def'-N, Tried),
    memberchk(c(N, Sig, Ans, def(_, Rq, Rg, Facts, _, Line)), Known),
    findall(F, ( member(F, Fs), dv_definition_fix_fault(F) ), DFs),
    DFs \== [],
    (   dv_ask_line(T, Sig, Line, DFs, NewLine),
        dv_answer_line(Ans, NewLine, AnsNew),
        dv_line_reads(NewLine, Sig, Rg, Line1, Lifted),
        dv_line_concept(c(N, Sig, AnsNew, def(_, Rq, Rg, Facts, _, _)), Line1, C)
    ->  dv_asked_one(S0, '$def'-N, derive_definition_fix(N), [], S1),
        dv_put_helpers(C, Lifted, S1, S2),
        dv_put_concept(C, S2, S), Taken = yes
    ;   dv_not_taken(No),
        dv_asked_one(S0, '$def'-N, derive_definition_fix(N), [No], S), Taken = no
    ).
%% FACTs that alone disagree with a definition that reads (3.1.0: a second
%% answer that does not know the first). The model is asked for the
%% outcomes of those calls again, and sees neither what it claimed nor
%% what the definition gives. Where the second answer of EACH is what the
%% definition gives, two answers stand against one and the facts are
%% corrected, both outcomes in the log; else the definition can be wrong,
%% and the whole concept is asked again. An outcome of a call that the
%% task's own text names is never changed. (Before, the question showed
%% the claim, the definition and its value, and took whatever came back:
%% right facts, the task's own among them, were changed to the values of a
%% wrong definition, and the evidence then called them consistent.)
dv_local_fix(fact, N, Fs, S0, S, Taken) :-
    S0 = dv(T, _, _, _, Known, _, Q, _, Tried),
    Q > 0,
    \+ memberchk('$fact'-N, Tried),
    Fs \== [],
    forall(member(F, Fs), dv_example_value_fault(F)),
    memberchk(c(N, Sig, Ans, def(Comp, Rq, Rg, Facts, Calls, Line)), Known),
    dv_wrong_facts(N, Sig, Known, Facts, Wrong),
    length(Fs, NF), length(Wrong, NF),
    \+ ( member(wrong(_, As, _, _), Wrong), dv_call_text(N, As, CT), dv_text_has(T, CT) ),
    derive_fact_fix_system(System),
    dv_local_fact_user(T, N, Sig, Wrong, User),
    (   lv_ask(derive_fact_fix, System, User, Reply),
        atom(Reply),
        dv_fact_fix_parse(Reply, N, NF, NewFacts, NewLines),
        dv_second_answers(Wrong, NewFacts, N, Sig, Said)
    ->  dv_replace_fact_list(NewFacts, Facts, Facts1),
        dv_answer_facts(Ans, N, NewLines, Ans1),
        dv_asked_one(S0, '$fact'-N, derive_fact_fix(N), Said, S1),
        dv_put_concept(c(N, Sig, Ans1, def(Comp, Rq, Rg, Facts1, Calls, Line)), S1, S),
        Taken = yes
    ;   dv_not_taken(No),
        dv_asked_one(S0, '$fact'-N, derive_fact_fix(N), [No], S), Taken = no
    ).

%% A fault of the DEFINITION line itself. An example or an edge that
%% disagrees is none (3.1.0): the FACT can be the wrong one, and the
%% question of the line alone made a right definition give a wrong fact.
dv_definition_fix_fault(F) :-
    atom(F),
    \+ sub_atom(F, 0, _, _, 'example '),
    \+ sub_atom(F, 0, _, _, 'edge '),
    \+ sub_atom(F, _, _, _, 'candidate formula nodes'),
    (   sub_atom(F, _, _, _, 'DEFINITION:')
    ;   sub_atom(F, _, _, _, 'iterate')
    ;   sub_atom(F, _, _, _, '[failing ')
    ),
    !.

derive_local_definition_system('You correct ONLY one DEFINITION line in Bugyguard\'s formula language. These are formulas, never code. Reply with exactly one line starting `DEFINITION: `, with no facts, ranges, refusals, tags other than DEFINITION, markdown or explanation. Use these forms: H is E. | H is E1 when C1, E2 when C2, and E3 otherwise. | H is the number of v from A to B such that C. | H is the sum/product/list/text/greatest/least of E for v from A to B, starting from S. (no `such that` there: write E as if C then E else 0) | Start with x = E1, y = E2. While C, x becomes E3, y becomes E4. H is E5. Formula syntax: numbers, single-quoted strings, [lists], names, + - * / quot rem, == != < <= > >=, and or not, parentheses, len/code(s,i)/substring(s,i,j)/char(n)/str/int, xs[i], set/insert/append/remove/sublist, and if C then A else B. Never use s[i], in, one of, append(x) to res, return, Python A if C else B, // % = && || ! or code. An iteration is exactly three sentences: ONE Start with x = E, y = E.; ONE While C, x becomes E, y becomes E.; ONE HEAD is E. Every update is state becomes formula; every update state must be in Start; every control state of the While must change on every path that can repeat; never return or write prose inside an update. List example: keep(xs) is Start with i = 0, res = []. While i < len(xs), if xs[i] != 0 then res becomes res + [xs[i]], i becomes i + 1, else i becomes i + 1. keep(xs) is res. Count example: count_marks(s) is the number of v from 0 to len(s) - 1 such that code(s, v) == 44 or code(s, v) == 59.').

dv_local_definition_user(T, Sig, Line, DFs, User) :-
    dv_sig_text(Sig, ST),
    findall(L, ( member(F, DFs), format(atom(L), '- ~w', [F]) ), Ls),
    atomic_list_concat(Ls, '\n', LT),
    dv_fault_remedies_text(DFs, RM),
    format(atom(User),
           'TASK:~n~w~n~nFUNCTION: ~w~n~nCURRENT DEFINITION LINE:~nDEFINITION: ~w~n~nTHE RULES FOUND THESE DEFINITION/FORMULA FAULTS:~n~w~w~n~nRewrite ONLY the DEFINITION line so these faults are fixed, keeping the function meaning and parameter types. Reply with exactly one line: DEFINITION: <corrected definition line>.',
           [T, ST, Line, LT, RM]).

dv_definition_reply_text(Reply, Line) :-
    atomic_list_concat(Lines0, '\n', Reply),
    findall(L, ( member(L0, Lines0), dv_fix_clean_line(L0, L), L \== '' ), Lines),
    Lines \== [],
    findall(R, ( member(L, Lines), dv_starts(L, 'definition:', R) ), Rs),
    (   Rs = [R0|_]
    ->  dv_trim(R0, Line), Line \== ''
    ;   Lines = [Line0], \+ dv_starts(Line0, 'definition:', _)
    ->  dv_trim(Line0, Line), Line \== ''
    ),
    !.

derive_local_formula_system('You correct exact formula parts in Bugyguard\'s formula language. These are formulas, never code. Reply with ONLY the corrected formulas, one per line in the same order, with no tags, labels, markdown or explanation. Use this formula syntax: numbers, single-quoted strings, [lists], names, + - * / quot rem, == != < <= > >=, and or not, parentheses, len, code(s, i) for the character code of string s at i, substring(s, i, j), char(n) for the one-character string of code n, str, int, xs[i], set/insert/append/remove/sublist, and if C then A else B. Never use char(s, i), s[i], in, one of, append(x) to res, return, Python A if C else B, // % = && || ! or code. On every path through the loop at least one of the target states must change; a formula keeps its state on a branch only where another target moves on that branch.').

dv_local_formula_user(T, Sig, Line, Targets, User) :-
    dv_sig_text(Sig, ST),
    findall(L, ( nth1(I, Targets, slot(Label, OldF)),
                 format(atom(L), '~d. ~w: `~w`', [I, Label, OldF]) ), Ls),
    atomic_list_concat(Ls, '\n', LT),
    length(Targets, NT),
    format(atom(User),
           'TASK:~n~w~n~nFUNCTION: ~w~n~nCURRENT DEFINITION:~nDEFINITION: ~w~n~nTHE ERROR: the loop can repeat with a control state unchanged, because the target update formula(s) do not make progress on every path.~n~nTARGET FORMULAS TO REWRITE:~n~w~n~nRewrite the target formulas so that on EVERY path through the loop at least one of their states changes: a formula may keep its state on a branch only where another target moves on that branch. The loop must end, and the function must keep its meaning. Use code(s, i) for string characters, not char(s, i). Reply with exactly ~d line(s), one corrected formula per target in this order.',
           [T, ST, Line, LT, NT]).

dv_loop_fix_targets(Fs, Targets) :-
    findall(slot(Label, Formula),
            ( member(F, Fs),
              sub_atom(F, _, _, _, 'loop progress fault'),
              atom(F),
              sub_atom(F, B, Len, _, '[failing update in '),
              B1 is B + Len,
              sub_atom(F, B1, _, 0, Tail),
              dv_fix_split_label(Tail, Label, Formula)
            ),
            Ts0),
    sort(Ts0, Targets).

dv_fix_split_label(Tail, Label, Formula) :-
    atom_codes(Tail, Cs),
    append(LabelCs, [58, 32|RestCs], Cs),
    LabelCs \== [],
    atom_codes(Label, LabelCs),
    RestCs = [96|AfterOpen],
    append(FormulaCs, [96|_], AfterOpen),
    FormulaCs \== [],
    atom_codes(Formula, FormulaCs),
    !.

dv_fix_parse(Reply, Targets, News) :-
    atomic_list_concat(Lines0, '\n', Reply),
    findall(L, ( member(L0, Lines0),
                 dv_fix_clean_line(L0, L),
                 L \== '' ), Lines),
    length(Targets, N), length(Lines, N),
    findall(New, ( member(L, Lines), dv_e(L, New), plan_formula(New, ok(_)) ), News),
    length(News, N).

dv_fix_clean_line(L0, L) :-
    dv_trim(L0, L1),
    atom_codes(L1, Cs0),
    exclude(==(96), Cs0, Cs1),          % drop markdown backticks
    atom_codes(L2, Cs1),
    dv_fix_strip_list_prefix(L2, L).

dv_fix_strip_list_prefix(L0, L) :-
    (   ( sub_atom(L0, 0, 2, _, '- ') ; sub_atom(L0, 0, 2, _, '* ') )
    ->  sub_atom(L0, 2, _, 0, R), dv_trim(R, L)
    ;   dv_fix_numbered_line(L0, R)
    ->  dv_trim(R, L)
    ;   L = L0
    ).

dv_fix_numbered_line(L0, R) :-
    atom_codes(L0, Cs),
    append(Digits, [46, 32|Rest], Cs),
    Digits \== [],
    length(Digits, N), N =< 3,
    forall(member(D, Digits), ( D >= 0'0, D =< 0'9 )),
    atom_codes(R, Rest).

%% The corrected updates put in the concept's computation, its DEFINITION
%% line written again from that, and the answer with the new line.
dv_fix_apply(Line0, Ans0, Sig, Known, N, Targets, News, LineNew, AnsNew) :-
    memberchk(c(N, _, _, def(CompJSON0, _, _, _, _, _)), Known),
    length(Targets, NT), length(News, NT),
    dv_fix_patch_targets(Targets, News, CompJSON0, CompJSON1),
    dv_fix_rebuild_definition(CompJSON1, Sig, LineNew),
    LineNew \== Line0,
    dv_definition(LineNew, Sig, _, _, []),
    dv_answer_line(Ans0, LineNew, AnsNew).

dv_fix_rebuild_definition(json(Fields), Sig, Line) :-
    Sig = sig(Name, Ps, _),
    findall(P, member(P-_, Ps), ParamNames),
    atomic_list_concat(ParamNames, ', ', ArgTxt),
    format(atom(Head), '~w(~w)', [Name, ArgTxt]),
    memberchk(state-States, Fields),
    memberchk(while-W, Fields),
    memberchk(update-Us, Fields),
    memberchk(result-R, Fields),
    findall(S, ( member(json(SJ), States),
                 member(name-SN, SJ),
                 member(start-SV, SJ),
                 format(atom(S), '~w = ~w', [SN, SV]) ), Ss),
    atomic_list_concat(Ss, ', ', ST),
    findall(U, ( member(json(UJ), Us),
                 member(name-UN, UJ),
                 member(value-UV, UJ),
                 format(atom(U), '~w becomes ~w', [UN, UV]) ), Us1),
    atomic_list_concat(Us1, ', ', UT),
    format(atom(Line), 'Start with ~w. While ~w, ~w. ~w is ~w.', [ST, W, UT, Head, R]).

%% One control state alone must change on every branch. Of several states a
%% right formula may keep its own on a branch where another one moves (the
%% two places of a merge: `if a[i] <= b[j] then i + 1 else i' and `if a[i]
%% >= b[j] then j + 1 else j'), and there the check that follows decides
%% (3.1.0: the right correction was refused, and the question asked for
%% `i + 1' and `j + 1', another function).
dv_fix_patch_targets(Targets, News, JSON0, JSON) :-
    (   Targets = [slot(Label, _)], News = [New]
    ->  dv_update_label_index(Label, Idx),
        dv_json_update_control(JSON0, Idx, State),
        plan_formula(New, ok(AST)),
        \+ pls_self_paths(AST, State, [], [_|_])
    ;   true
    ),
    dv_fix_patch_each(Targets, News, JSON0, JSON).

dv_fix_patch_each([], [], JSON, JSON).
dv_fix_patch_each([slot(Label, _)|Ts], [New|Ns], JSON0, JSON) :-
    dv_update_label_index(Label, Idx),
    dv_json_patch_update(JSON0, Idx, New, JSON1),
    dv_fix_patch_each(Ts, Ns, JSON1, JSON).

dv_json_update_control(json(Fields), Idx, State) :-
    append(_, [update-Us|_], Fields),
    nth1(Idx, Us, U),
    U = json(UFields),
    member(name-State, UFields),
    !.

dv_update_label_index(Label, N) :-
    dv_starts(Label, 'iterate update ', Rest),
    atom_codes(Rest, Cs),
    append(DigitCs, [32|_], Cs),
    DigitCs \== [],
    forall(member(D, DigitCs), ( D >= 0'0, D =< 0'9 )),
    atom_codes(Digits, DigitCs),
    atom_number(Digits, N),
    !.

dv_json_patch_update(json(Fields), Idx, New, json(Fields1)) :-
    append(Pre, [update-Us|Suf], Fields),
    dv_update_nth1(Idx, Us, New, Us1),
    append(Pre, [update-Us1|Suf], Fields1),
    !.

dv_update_nth1(1, [U0|T], New, [U1|T]) :-
    !,
    dv_json_update_value(U0, New, U1).
dv_update_nth1(N, [H|T], New, [H|T1]) :-
    N > 1,
    N1 is N - 1,
    dv_update_nth1(N1, T, New, T1).

dv_json_update_value(json(Ps), New, json(Ps1)) :-
    append(Pre, [value-_|Suf], Ps),
    append(Pre, [value-New|Suf], Ps1),
    !.

%% The facts of a concept that the program of its definition does not
%% give: wrong(Args0, Args, Said, Got), the arguments as the fact has them
%% and as the reference does.
dv_wrong_facts(N, Sig, Known, Facts, Wrong) :-
    dv_reached(N, Known, Cs),
    findall(S, ( member(C, Cs), dv_sheet(C, S, []) ), Sheets),
    plan_program(N, Sheets, P, []),
    dv_sig_terms(Sig, Ps, Ty),
    findall(wrong(As0, As, O, Got),
            ( member(fact(N, As0, O0), Facts),
              catch(( maplist(dv_arg_ref, Ps, As0, As), dv_outcome_ref(Ty, O0, O) ), _, fail),
              program_call(P, N, As, [steps(1000000)], Got),
              \+ dv_same_outcome(O, Got) ),
            Wrong).

%% Each second answer, in the calls' order, is what the definition gives.
dv_second_answers([], [], _, _, []).
dv_second_answers([wrong(As0, As, O, Got)|Ws], [fact(N, As0, O1)|Fs], N, Sig, [Tx|Txs]) :-
    dv_sig_terms(Sig, _, Ty),
    catch(dv_outcome_ref(Ty, O1, O2), _, fail),
    dv_same_outcome(O2, Got),
    dv_call_text(N, As, CT),
    pls_outcome_said(O, S1), pls_outcome_said(Got, S2),
    format(atom(Tx), 'FACT ~w corrected: the first answer was ~w; asked again with the call alone, ~w, as the definition gives', [CT, S1, S2]),
    dv_second_answers(Ws, Fs, N, Sig, Txs).

%% a call's text stands in the task, whatever its spaces
dv_text_has(T, CT) :-
    dv_no_spaces(T, T1), dv_no_spaces(CT, CT1),
    sub_atom(T1, _, _, _, CT1), !.

dv_no_spaces(T0, T) :-
    atom_codes(T0, Cs0),
    findall(C, ( member(C, Cs0), \+ code_type(C, space) ), Cs),
    atom_codes(T, Cs).

%% (A claimed error is no such fact: the formulas give a value because the
%% REFUSES line is missing more often than because the claim is wrong.)
dv_example_value_fault(F) :-
    atom(F),
    dv_starts(F, 'example ', _),
    sub_atom(F, _, _, _, ': the example says the value '),
    sub_atom(F, _, _, _, 'give the value '),
    \+ sub_atom(F, _, _, _, 'loop progress fault'),
    \+ sub_atom(F, _, _, _, 'range mismatch').

derive_fact_fix_system('You work out what a function gives for some calls, from the MEANING of a task. Reply ONLY with FACT lines, one per call in the same order: `FACT: name(JSON arguments) is VALUE.` or `FACT: name(JSON arguments) raises NAME.` Use JSON arguments and values: double-quoted strings, square-bracket lists, numbers, true, false. Apply the wording of the task exactly: every character counts as written (spaces, capitals and signs count unless the task says to ignore them). Never write code, formulas, tags other than FACT, markdown or explanation.').

dv_local_fact_user(T, N, Sig, Wrong, User) :-
    dv_sig_text(Sig, ST),
    findall(L, ( member(wrong(_, As, _, _), Wrong), dv_call_text(N, As, CT),
                 format(atom(L), '- ~w', [CT]) ), Ls),
    atomic_list_concat(Ls, '\n', LT),
    length(Ls, NE),
    format(atom(User),
           'TASK:~n~w~n~nFUNCTION: ~w~n~nTHE CALLS TO WORK OUT:~n~w~n~nWork out what each call gives from the TASK MEANING, applying the wording exactly: do not ignore spaces, capitals or signs unless the task says so. Reply with exactly ~d line(s), one FACT per call in this order.', [T, ST, LT, NE]).

dv_fact_fix_parse(Reply, N, NE, NewFacts, NewLines) :-
    atomic_list_concat(Lines0, '\n', Reply),
    findall(L, ( member(L0, Lines0),
                 dv_fix_clean_line(L0, L),
                 L \== '' ), Lines),
    length(Lines, NE),
    findall(Fact-T0,
            ( member(L, Lines),
              ( dv_starts(L, 'fact:', R) -> dv_trim(R, T0) ; T0 = L ),
              dv_fact(T0, N, Fact),
              Fact = fact(_, _, _)
            ),
            Ps),
    length(Ps, NE),
    pairs_keys_values(Ps, NewFacts, NewLines).

%% An answer with corrected FACT lines: each call that a new line names has
%% that line. The question of a later repair shows the last answer, and
%% with the old line there the wrong fact came back (3.1.0).
dv_answer_facts(Ans0, N, NewLines, Ans) :-
    dv_lines(Ans0, Tagged),
    findall(L, ( member(Tag-T0, Tagged),
                 (   Tag == fact,
                     dv_fact(T0, N, fact(N, As0, _)),
                     member(T1, NewLines),
                     dv_fact(T1, N, fact(N, As1, _)), As1 == As0
                 ->  T = T1
                 ;   T = T0
                 ),
                 upcase_atom(Tag, U), format(atom(L), '~w: ~w', [U, T]) ), Ls),
    atomic_list_concat(Ls, '\n', Ans).

dv_replace_fact_list([], Facts, Facts).
dv_replace_fact_list([NewF|NewFs], Facts0, Facts) :-
    NewF = fact(_, As, _),
    dv_replace_one_fact(Facts0, As, NewF, Facts1),
    dv_replace_fact_list(NewFs, Facts1, Facts).

dv_replace_one_fact([F|Fs], As, NewF, [NewF|Fs]) :-
    F = fact(_, As0, _),
    As0 == As,
    !.
dv_replace_one_fact([F|Fs], As, NewF, [F|Fs1]) :-
    dv_replace_one_fact(Fs, As, NewF, Fs1).

%% A concept is asked about once a cycle: its faults joined.
dv_add_ask(ask(w(N, A, U), prev(Ans, Fs)), Asks0, Asks) :-
    (   selectchk(ask(w(N, A0, U0), prev(Ans0, Fs0)), Asks0, Asks1)
    ->  append(Fs0, Fs, Fs1), Asks = [ask(w(N, A0, U0), prev(Ans0, Fs1))|Asks1]
    ;   Asks = [ask(w(N, A, U), prev(Ans, Fs))|Asks0]
    ).

%% The repairs of a cycle in one question: a part for each concept, its
%% last answer and the faults; the reply cut by its CONCEPT: lines, each
%% part read as that concept's repair answer, and a concept the reply
%% did not answer asked alone.
dv_ask_repairs(dv(T, NE, R, Root, Known, Ws, Q, Log, Tried), Asks, Then) :-
    (   Q =< 0
    ->  dv_done(Then, failed(['the questions ran out before every concept was defined'], Log))
    ;   derive_focus_prompt(System),
        dv_repairs_question(T, Known, Asks, Tried, User),
        Q1 is Q - 1,
        findall(W, member(ask(W, _), Asks), Batch),
        (   lv_ask(derive_repair, System, User, Reply)
        ->  dv_batch_parts(Reply, Batch, Items, Extras),
            dv_correct_helpers(T, Root, Extras, '', k(Known, Ws, Log, Tried), k(KnownC, WsC, LogC, TriedC)),
            dv_give(Extras, KnownC, TriedC, Tried1),
            findall(rep(W, Prev, Part), ( member(item(W, Part), Items), memberchk(ask(W, Prev), Asks) ), Reps),
            dv_repair_items(Reps, dv(T, NE, R, Root, KnownC, WsC, Q1, LogC, Tried1), Then)
        ;   findall(N, member(w(N, _, _), Batch), Ns),
            append(Log, [round(derive_repair(Ns), ['the model gave no reply'])], Log1),
            dv_done(Then, failed(['the model gave no reply'], Log1))
        )
    ).

%% The parts of a repair question's reply (since 2.24.14): each part the
%% reply answered is read, in order; then the concepts it did not answer
%% are asked again, all in one question (one alone), and a concept that
%% the task's concept no longer reaches (dv_reached/3) is passed by
%% (round(unreached(N), []) in the log), at its turn and again before the
%% question. Through 2.24.13 each concept the reply did not answer was a
%% question of its own, asked where it stood in the list made when the
%% reply came: in the auto model's seventh live run
%% (coding/endpoint/README.md) a cut reply answered one of is_prime's
%% nine helpers, and the others, one question each, spent the function's
%% eight questions; and count_small_divisors, which is_prime's answer
%% before it no longer called, was asked all the same, and that failed
%% call ended count_primes.
dv_repair_items(Rs, S, Then) :-
    dv_repair_items(Rs, [], S, Then).

dv_repair_items([], Miss, S0, Then) :-
    reverse(Miss, Asks0),
    dv_asks_reached(Asks0, S0, Asks, S),
    (   Asks == []
    ->  dv_next(Then, S)
    ;   Asks = [ask(W, Prev)]
    ->  dv_ask(S, W, Prev, Then)
    ;   dv_ask_repairs(S, Asks, Then)
    ).
dv_repair_items([rep(W, Prev, Part)|Rs], Miss, S0, Then) :-
    W = w(N, _, _),
    (   \+ dv_still_reached(N, S0)
    ->  dv_log_unreached(N, S0, S),
        dv_repair_items(Rs, Miss, S, Then)
    ;   Part == none
    ->  dv_repair_items(Rs, [ask(W, Prev)|Miss], S0, Then)
    ;   dv_answer(S0, W, Prev, derive_repair(N), Part, repairs(Rs, Miss, Then))
    ).

%% The asks whose concepts the task's concept still reaches; each other
%% one noted in the log.
dv_asks_reached([], S, [], S).
dv_asks_reached([ask(W, Prev)|As], S0, Out, S) :-
    W = w(N, _, _),
    (   dv_still_reached(N, S0)
    ->  Out = [ask(W, Prev)|Out1], S1 = S0
    ;   dv_log_unreached(N, S0, S1), Out = Out1
    ),
    dv_asks_reached(As, S1, Out1, S).

dv_still_reached(N, dv(_, _, _, Root, Known, _, _, _, _)) :-
    (   ( Root == none ; N == Root )
    ->  true
    ;   dv_reached(Root, Known, Cs),
        memberchk(c(N, _, _, _), Cs)
    ).

dv_log_unreached(N, dv(T, NE, R, Root, Known, Ws, Q, Log, Tried), dv(T, NE, R, Root, Known, Ws, Q, Log1, Tried)) :-
    append(Log, [round(unreached(N), [])], Log1).

dv_repairs_question(Task, Known, Asks, Tried, User) :-
    dv_known_text(Known, KT), dv_refused_text(Tried, NT),
    findall(B, ( member(ask(W, prev(Ans, Fs)), Asks),
                 dv_want_text(W, WT),
                 findall(L, ( member(F, Fs), dv_task_said(Task, Known, F, TS), format(atom(L), '- ~w~w', [F, TS]) ), Ls),
                 atomic_list_concat(Ls, '\n', FT),
                 dv_failing_subformulas_text(Fs, SN),
                 dv_candidate_conditional_text(Fs, SN, CN),
                 dv_fault_remedies_text(Fs, RM),
                 format(atom(B), 'THE CONCEPT TO DEFINE AGAIN:~n~w~n~nYOUR LAST ANSWER FOR IT:~n~w~n~nTHE RULES FOUND THESE FAULTS:~n~w~w~w~w', [WT, Ans, FT, SN, CN, RM]) ),
            Bs),
    atomic_list_concat(Bs, '\n\n', BT),
    format(atom(User),
           'TASK:~n~w~n~nKNOWN CONCEPTS:~n~w~n~nTHERE ARE SEVERAL CONCEPTS TO DEFINE AGAIN.~n~n~w~w~n~nAnswer for each of them in this order: a line CONCEPT: name, then all its lines again, with each fault corrected. If a fault names a failing subformula in brackets, correct that part of the formula. If a fault lists candidate formula nodes, compare them with the failing example, choose the part that disagrees, and correct that part; if the example\'s arguments break an input condition stated in the task (for example a list said to be ascending), correct that FACT instead. Where a fact and the definition disagree, decide from the MEANING which of the two is wrong, and correct that one. If the error lies in a KNOWN concept that they call, give that concept\'s lines again after a line CONCEPT: name. A concept that a corrected definition calls and that is not known is defined after them, each after a line CONCEPT: name.',
           [Task, KT, BT, NT]).

%% A short remedy for each recurring formula/definition fault, shown in
%% the repair question so a small model is told how to correct that part.
dv_fault_remedies_text(Fs, Text) :-
    findall(R, ( member(F, Fs), dv_fault_remedy(F, R) ), Rs0),
    sort(Rs0, Rs),
    (   Rs == []
    ->  Text = ''
    ;   findall(L, ( member(R, Rs), format(atom(L), '- ~w', [R]) ), Ls),
        atomic_list_concat(Ls, '\n', LT),
        format(atom(Text), '~n~nHOW TO CORRECT THESE FAULTS:~n~w', [LT])
    ).

dv_fault_remedy(F, 'For an iteration update fault, write sentence 2 as `While C, x becomes E, y becomes E.`: each state has one `state becomes formula`, and an `if` belongs inside the formula (`x becomes if C then A else B`); never write `return`, prose or more than one assignment in one comma item.') :-
    sub_atom(F, _, _, _, 'x becomes E'), !.
dv_fault_remedy(F, 'For a state start fault, write `Start with x = E, y = E.` with only state names and formulas; conditions belong in the While sentence or in cases.') :-
    sub_atom(F, _, _, _, 'x = E'), !.
dv_fault_remedy(F, 'An iteration is exactly three sentences: `Start with ... .`, `While C, ... .`, and `HEAD is E.`; do not return early inside the loop.') :-
    sub_atom(F, _, _, _, 'three sentences'), !.
dv_fault_remedy(F, 'Every name in an update must be declared as a state in `Start with ...`; add that state there (with its start value and type) or remove it from the updates.') :-
    sub_atom(F, _, _, _, 'which is no state'), !.
dv_fault_remedy(F, 'For a string or list parameter, RANGE uses two lengths: `RANGE: P is from 0 to 1000000.`; where the task does not limit the length, leave the line out. Never use `[]`, `""`, or the word length. Where the task limits the elements of a list: `RANGE: P[i] is from A to B.`') :-
    ( sub_atom(F, _, _, _, 'RANGE:') ; sub_atom(F, _, _, _, 'range mismatch') ), !.
dv_fault_remedy(F, 'A refusal line is exactly `REFUSES: it raises NAME when CONDITION.` where CONDITION is a formula over the parameters, never `if`, TypeError or prose.') :-
    sub_atom(F, _, _, _, 'REFUSES:'), !.
dv_fault_remedy(F, 'Give 6 to 10 FACT lines with plain JSON literal arguments and values (double-quoted strings, square-bracket lists, numbers, true/false); never use `*`, `+`, slicing or huge/overflow string/list facts.') :-
    sub_atom(F, _, _, _, 'FACT:'), !.
dv_fault_remedy(F, 'The DEFINITION line must begin with `HEAD is ...`, or `Start with ...` for an iteration, and its last sentence must be `HEAD is E.`.') :-
    ( sub_atom(F, _, _, _, 'it must begin with') ; sub_atom(F, _, _, _, 'its last sentence must be') ), !.
dv_fault_remedy(F, 'Correct the named failing subformula/formula node in its formula slot; keep the rest of the definition valid and rewrite the whole concept lines.') :-
    ( sub_atom(F, _, _, _, '[failing ') ; sub_atom(F, _, _, _, 'candidate formula nodes') ), !.

%% The smallest failing subformula names in faults are pulled out as a
%% short explicit list in the repair question, so the model sees the part
%% to correct separately from the full fault sentences.
dv_failing_subformulas_text(Fs, Text) :-
    dv_failing_subformulas(Fs, Ss),
    (   Ss == []
    ->  Text = ''
    ;   findall(L, ( member(S, Ss), format(atom(L), '- ~w', [S]) ), Ls),
        atomic_list_concat(Ls, '\n', LT),
        format(atom(Text), '~n~nTHE FAILING SUBFORMULAS (correct these parts):~n~w', [LT])
    ).

dv_failing_subformulas(Fs, Ss) :-
    findall(S, ( member(F, Fs), dv_failing_subformula(F, S) ), Ss0),
    sort(Ss0, Ss).

dv_failing_subformula(F, S) :-
    atom(F),
    sub_atom(F, B, Len, _, '[failing '),
    B1 is B + Len,
    sub_atom(F, B1, _, 0, Tail),
    %% the first text between two backquotes after the bracket: the other
    %% backquotes of the sentence quote other things
    once(( atom_codes(Tail, Cs),
           append(_, [96|AfterOpen], Cs),
           append(SCs, [96|_], AfterOpen) )),
    SCs \== [],
    atom_codes(S, SCs).

%% Compound-computation mismatches list candidate formula nodes with their
%% source spans. Pull those blocks out for the repair question and tell the
%% model to choose the wrong part (or fix a fact that breaks a task input
%% condition) before rewriting the concept.
dv_candidate_formulas_text(Fs, Text) :-
    findall(Block, ( member(F, Fs), dv_candidate_block(F, Block) ), Bs0),
    sort(Bs0, Bs),
    (   Bs == []
    ->  Text = ''
    ;   atomic_list_concat(Bs, '\n', BT),
        format(atom(Text), '~n~nTHE CANDIDATE FORMULAS TO CHECK (find the wrong part and correct it):~n~w', [BT])
    ).

dv_candidate_block(F, Block) :-
    atom(F),
    sub_atom(F, B, Len, _, '[candidate formula nodes in this computation: '),
    atom_length(F, Total),
    Pos is B + Len,
    RestLen is Total - Pos,
    RestLen > 0,
    Last is Total - 1,
    sub_atom(F, Last, 1, _, ']'),
    InnerLen is RestLen - 1,
    sub_atom(F, Pos, InnerLen, _, Block).

dv_candidate_conditional_text(Fs, SN, CN) :-
    (   SN == ''
    ->  dv_candidate_formulas_text(Fs, CN)
    ;   CN = ''
    ).

%% One question: asked, read, and the concept kept or asked again.
dv_ask(dv(T, NE, R, Root, Known, Ws, Q, Log, Tried), W, Prev, Then) :-
    W = w(N, _, _),
    (   Q =< 0
    ->  dv_done(Then, failed(['the questions ran out before every concept was defined'], Log))
    ;   ( Prev == none -> derive_prompt(System) ; derive_focus_prompt(System) ),
        dv_question(T, Known, W, Prev, Tried, User),
        (   Prev == none -> Round = derive(N) ; Round = derive_repair(N) ),
        Round =.. [RN|_],
        Q1 is Q - 1,
        (   lv_ask(RN, System, User, Reply)
        ->  dv_answer(dv(T, NE, R, Root, Known, Ws, Q1, Log, Tried), W, Prev, Round, Reply, Then)
        ;   append(Log, [round(Round, ['the model gave no reply'])], Log1),
            dv_done(Then, failed(['the model gave no reply'], Log1))
        )
    ).

%% An answer read: its outcomes kept (the task's function's first
%% answer), the reasoning's own definition put in the place of the
%% model's where it finds one (dv_reason/10), and the concept kept or
%% asked again.
dv_answer(dv(T, NE, R, Root, Known00, Ws00, Q, Log000, Tried00a), W, Prev, Round, Reply0, Then) :-
    W = w(N, _, _),
    (   Prev = prev(Last, _), dv_helpers_alone(Reply0, N, Known00, Extras)
    ->  ( memberchk(c(N, _, _, def(_, _, _, _, _, LineN)), Known00), atom(LineN), LineN \== '' -> dv_answer_line(Last, LineN, Reply00) ; Reply00 = Last )
    ;   dv_split_reply(Reply0, N, Reply00, Extras)
    ),
    (   Prev = prev(_, _)
    ->  dv_correct_helpers(T, Root, Extras, N, k(Known00, Ws00, Log000, Tried00a), k(Known, Ws, Log00, Tried00b))
    ;   Known = Known00, Ws = Ws00, Log00 = Log000, Tried00b = Tried00a
    ),
    dv_with_examples(T, Root, Known, N, Reply00, Reply, XRs), append(Log00, XRs, Log),
    dv_give(Extras, Known, Tried00b, Tried),
    dv_read(Reply, W, Known, C00, Fs0, Lifted),
    dv_examples_back(T, Root, Known, Reply, C00, C0),
    foldl([Cl, Ka, Kb]>>dv_replace(Ka, Cl, Kb), Lifted, Known, KnownL0),
    dv_helpers_typed(KnownL0, KnownL),
    (   N == '$root', Fs0 == [], C0 = c(CN0, _, _, _)
    ->  Said = derive(CN0)
    ;   Round == derive(given)
    ->  Said = given(N)
    ;   Said = Round
    ),
    dv_left_out(Reply, C0, LORs),
    append(Log, [round(Said, Fs0)|LORs], Log0),
    dv_outcomes(Reply, W, Prev, C0, Tried, Tried0),
    ( W = w(_, _, used(_, _)), NE = PrN-E-PrT, E \== false -> NE1 = PrN-helper-PrT ; NE1 = NE ),
    dv_reason(C0, Fs0, KnownL, NE1, Tried0, C, Fs, Tried00, Log0, Log1a),
    dv_tried(N, Prev, Tried00, Tried1h, K),
    (   Fs == []
    ->  dv_lifted_reached(C, Lifted, Keep),
        %% the model's definition, put aside, may come back (dv_mend/4)
        C = c(CN, _, _, _),
        (   memberchk('$model'-CN-Cm, Tried1h) -> dv_lifted_reached(Cm, Lifted, Aside) ; Aside = [] ),
        append(Keep, Aside, Keeps),
        foldl([Cl, Ka, Kb]>>dv_replace(Ka, Cl, Kb), Keeps, Known, KnownK),
        findall(round(lifted(LN), []), member(c(LN, _, _, _), Keep), LRs),
        append(Log1a, LRs, Log1),
        dv_take_helpers(Tried1h, KnownK, KnownH, Tried1),
        dv_keep_taught(KnownH, C, C1),
        C1 = c(CN, _, _, def(_, _, _, _, Calls, _)),
        dv_replace(KnownH, C1, Known1),
        ( Root == none -> Root1 = CN ; Root1 = Root ),
        dv_wants(Calls, CN, C1, Known1, Ws, Ws1),
        dv_next(Then, dv(T, NE, R, Root1, Known1, Ws1, Q, Log1, Tried1))
    ;   K >= R
    ->  dv_done(Then, failed(Fs, Log1a))
    ;   S1 = dv(T, NE, R, Root, Known, Ws, Q, Log1a, Tried1h),
        (   dv_line_asked(W, Reply, C, Fs, S1, S2, Reply1) -> true ; S2 = S1, Reply1 = none ),
        (   Reply1 == none
        ->  dv_ask(S2, W, prev(Reply, Fs), Then)
        ;   dv_answer(S2, W, none, derive_definition_fix(N), Reply1, Then)
        )
    ).

%% ---- a repair that corrects a helper (since 3.2.0) -----------------------------------
%%
%% THE CONCEPT THAT A FAULT NAMES IS NOT ALWAYS THE ONE THAT IS WRONG. An
%% example of the task fails, the fault is said of the task's function, and
%% the model finds its error in a helper, which is known already. Such a part
%% of an answer was passed by, as any part of a known concept is, and the next
%% question was the same one. In an answer to a repair it takes the helper's
%% place now: it must read, with the same inputs and result, and the check of
%% the whole program judges it. Its old facts go with its old definition, for
%% they come from the same reading; what it was taught stays. The log has
%% round(corrected(Concept), []), or the faults that refused it. Where an
%% answer has such parts alone, the concept asked about stays as it was.

%% Each such part keeps to the task's examples, where it is the task's function
%% that it defines again. What the rules refuse of one is said in the next
%% question ('$refused'-Pairs in Tried, dv_refused_text/2).
dv_correct_helpers(T, Root, Extras, N, k(Known0, Ws0, Log0, Tried0), k(Known, Ws, Log, Tried)) :-
    dv_errors_said(Log0, Ks),
    findall(M-MT, ( member(M-MT0, Extras), dv_with_examples(T, Root, Known0, M, MT0, MT1, _), dv_part_kept(M, MT1, Known0, Ks, MT) ), Parts),
    dv_corrected(Parts, N, k(Known0, Ws0, Log0), k(Known, Ws, Log)),
    append(Log0, New, Log), findall(M-Fs, ( member(round(corrected(M), Fs), New), Fs \== [] ), Refused),
    exclude([X]>>( X = '$refused'-_ ), Tried0, Tried1),
    ( Refused == [] -> Tried = Tried1 ; Tried = ['$refused'-Refused|Tried1] ).

dv_refused_text(Tried, Text) :-
    (   memberchk('$refused'-Ps, Tried)
    ->  findall(L, ( member(M-Fs, Ps), member(F, Fs), format(atom(L), '~n- ~w: ~w', [M, F]) ), Ls), atomic_list_concat(Ls, LT),
        atom_concat('\n\nOF YOUR LAST ANSWER THE LINES FOR A KNOWN CONCEPT WERE NOT TAKEN:', LT, Text)
    ;   Text = ''
    ).

%% the types of a signature, its parameters' names left out
dv_sig_types(sig(M, Ps, T), t(M, PTs, T)) :- findall(PT, member(_-PT, Ps), PTs).

%% A part has the known concept's REFUSES lines where it gives none, and each of its
%% RANGE lines for a place that it gives no range for, under the part's own names of the
%% parameters. But an error that the last check found at an example (Ks) is what the
%% part may have taken out: its line does not come back.
dv_part_kept(M, T0, Known, Ks, T) :-
    (   memberchk(c(M, sig(_, Ps, _), _, def(_, Rqs, Rgs, _, _, _)), Known)
    ->  dv_lines(T0, Tagged),
        ( memberchk(signature-ST, Tagged), dv_parse_signature(ST, sig(_, Qs, _)), length(Ps, K0), length(Qs, K0) -> true ; Qs = Ps ),
        findall(A-B, ( nth1(I, Ps, A-_), nth1(I, Qs, B-_), A \== B ), Names),
        ( memberchk(refuses-_, Tagged) -> L1 = []
        ; findall(L, ( member(refuses(K, C0), Rqs), \+ memberchk(K, Ks), dv_names_in(C0, Names, C), format(atom(L), 'REFUSES: it raises ~w when ~w.', [K, C]) ), L1) ),
        findall(P, ( member(range-Tx, Tagged), dv_range(Tx, Qs, range(P, _, _)) ), Given),
        findall(L, ( member(range(P0, Lo, Hi), Rgs), number(Lo), number(Hi), dv_place_named(P0, Names, P), \+ memberchk(P, Given), dv_place_text(P, PT), format(atom(L), 'RANGE: ~w is from ~w to ~w.', [PT, Lo, Hi]) ), L2),
        append([[T0], L1, L2], Ls), atomic_list_concat(Ls, '\n', T)
    ;   T = T0
    ).

%% the errors that the last check's examples met and did not want
dv_errors_said(Log, Ks) :-
    findall(Fs, member(round(check, Fs), Log), Fss), ( last(Fss, Fs1) -> true ; Fs1 = [] ),
    findall(K, ( member(F, Fs1), atom(F), dv_after(F, 'formulas give the error ', A), atom_codes(A, Cs), dv_code_run(Cs, csym, KCs, _), atom_codes(K, KCs) ), Ks).

dv_place_named(item(P0), Names, item(P)) :- !, dv_place_named(P0, Names, P).
dv_place_named(P0, Names, P) :- atom(P0), ( memberchk(P0-P1, Names) -> P = P1 ; P = P0 ).

dv_place_text(item(P), T) :- !, dv_place_text(P, T0), atom_concat(T0, '[i]', T).
dv_place_text(P, P).

%% a condition's text with other names for the parameters
dv_names_in(T, [], T) :- !.
dv_names_in(T0, Names, T) :- atom_codes(T0, Cs0), dv_words_in(Cs0, Names, Ws), atomic_list_concat(Ws, T).

dv_words_in([], _, []) :- !.
dv_words_in(Cs, Names, [W|Ws]) :-
    dv_code_run(Cs, csym, Run, Rest0),
    ( Run == [] -> Cs = [C|Rest], char_code(W, C) ; Rest = Rest0, atom_codes(W0, Run), ( memberchk(W0-W, Names) -> true ; W = W0 ) ),
    dv_words_in(Rest, Names, Ws).

dv_corrected([], _, K, K).
dv_corrected([M-Text|Es], N, k(Known0, Ws0, Log0), K) :-
    (   M \== N, memberchk(c(M, Sig, _, _), Known0)
    ->  Sig = sig(_, Ps, _), length(Ps, Ar),
        (   dv_lines(Text, Tg), memberchk(signature-SigT, Tg), dv_parse_signature(SigT, SigN), dv_sig_types(SigN, Tys), dv_sig_types(Sig, Tys) -> Text1 = Text
        ;   dv_sig_text(Sig, ST), format(atom(Text1), 'SIGNATURE: ~w~n~w', [ST, Text])
        ),
        dv_read(Text1, w(M, Ar, used(Sig, '')), Known0, C0, Fs0, Lifted),
        exclude([F]>>sub_atom(F, 0, _, _, 'FACT: give two facts at least'), Fs0, Fs),
        (   Fs == []
        ->  C0 = c(M, _, _, def(_, _, _, _, Calls, _)),
            dv_keep_taught(Known0, C0, C),
            dv_lifted_reached(C, Lifted, Keep), foldl([Cl, Ka, Kb]>>dv_replace(Ka, Cl, Kb), Keep, Known0, Known1),
            dv_replace(Known1, C, Known2), dv_wants(Calls, M, C, Known2, Ws0, Ws1)
        ;   Known2 = Known0, Ws1 = Ws0
        ),
        append(Log0, [round(corrected(M), Fs)], Log1),
        dv_corrected(Es, N, k(Known2, Ws1, Log1), K)
    ;   dv_corrected(Es, N, k(Known0, Ws0, Log0), K)
    ).

%% every part of the answer is about another concept, and one at least about
%% a known one
dv_helpers_alone(Reply, N, Known, Parts) :-
    N \== '$root',
    atomic_list_concat(Ls, '\n', Reply),
    dv_split_concepts(Ls, none, [], Parts0),
    findall(M-T, ( member(M-Ls1, Parts0), atomic_list_concat(Ls1, '\n', T), dv_lines(T, [_|_]) ), Parts),
    \+ memberchk(unnamed-_, Parts), \+ memberchk(N-_, Parts),
    member(M-_, Parts), memberchk(c(M, _, _, _), Known), !.

%% ---- the task's own examples (since 3.2.0) -------------------------------------------
%%
%% A TASK THAT GIVES EXAMPLES GIVES FACTS. Where its text calls the function
%% and says the outcome -- `late_fee(3, true) is 250', `f([]) raises empty',
%% `f(2) == 4', `f(2) -> 4', `f(2) gives 4', `f(2) returns 4' --, each is a
%% FACT of the function before the model is asked anything: it is put before
%% the model's facts, and a fact of the model's about the same call goes.
%% The check holds the definition to it, the search reads it, and a repair is
%% told that the task itself says so. (Before, the rules read the signature
%% alone. A definition that broke an example of the task was accepted, and
%% only a test that the caller had written for it said so, after which the
%% model was asked for sheets in another language.)
%%
%% Read are calls with plain JSON arguments and an outcome of the signature's
%% types, up to the end of the value: `f(3) is 7 times as much' is no example.

%%
%% WHAT IS NO EXAMPLE. A call in a bigger expression (`tri(3) + tri(2) is 9',
%% `the sum of f(1) and f(2) is 5') says nothing of itself, and a call that the
%% text gives two outcomes is not known by it: a wrong fact read from the task
%% would refuse a right definition, and no answer of the model could change it.
dv_task_examples(Task, Sig, Facts) :-
    Sig = sig(N, Ps, _), length(Ps, K),
    atom_concat(N, '(', Call),
    dv_sig_terms(Sig, TPs, Ty),
    atomic_list_concat(TLs0, '\n', Task), dv_sessions(TLs0, TLs1), maplist(dv_no_backquotes, TLs1, TLs), atomic_list_concat(TLs, '\n', Task1),
    findall(F, ( sub_atom(Task1, B, _, _, Call), dv_word_begins(Task1, B), \+ dv_in_a_sum(Task1, B), sub_atom(Task1, B, _, 0, Rest),
                 dv_example_text(Rest, L), dv_fact(L, N, F), F = fact(N, As, O), length(As, K),
                 catch(( maplist(dv_arg_ref, TPs, As, _), dv_outcome_ref(Ty, O, _) ), _, fail) ), Fs0),
    dv_first_answers(Fs0, [], Fs1),
    findall(F, ( member(F, Fs1), F = fact(_, As, O1), \+ ( member(fact(_, As2, O2), Fs0), As2 == As, \+ dv_one_outcome(Ty, O1, O2) ) ), Facts).

%% a line of a Python session and the one that Python writes after it
dv_sessions([], []).
dv_sessions([L0, L1|Ls0], [L|Ls]) :-
    dv_trim(L0, T0), atom_concat('>>> ', C, T0), dv_trim(L1, T1), T1 \== '', \+ sub_atom(T1, 0, 3, _, '>>>'), \+ sub_atom(T1, 0, 3, _, '...'), !,
    atomic_list_concat([C, ' == ', T1], L), dv_sessions(Ls0, Ls).
dv_sessions([L|Ls0], [L|Ls]) :- dv_sessions(Ls0, Ls).

%% backquotes are the writer's, but not within a text in double quotes
dv_no_backquotes(L0, L) :- ( sub_atom(L0, _, _, _, '`') -> atom_codes(L0, Cs0), dv_no_backquotes(Cs0, out, Cs), atom_codes(L, Cs) ; L = L0 ).

dv_no_backquotes([], _, []).
dv_no_backquotes([0'\\, C|Cs0], in, [0'\\, C|Cs]) :- !, dv_no_backquotes(Cs0, in, Cs).
dv_no_backquotes([0'"|Cs0], S0, [0'"|Cs]) :- !, ( S0 == in -> S = out ; S = in ), dv_no_backquotes(Cs0, S, Cs).
dv_no_backquotes([0'`|Cs0], out, Cs) :- !, dv_no_backquotes(Cs0, out, Cs).
dv_no_backquotes([C|Cs0], S, [C|Cs]) :- dv_no_backquotes(Cs0, S, Cs).

%% the same outcome of this type: 2 and 2.0 are one value of a float
dv_one_outcome(_, A, B) :- A == B, !.
dv_one_outcome(Ty, A, B) :- catch(( dv_outcome_ref(Ty, A, A1), dv_outcome_ref(Ty, B, B1) ), _, fail), dv_same_outcome(A1, B1).

%% the call is a part of a bigger expression: an operator with something before
%% it on its line, or a call that has no outcome of its own. `is 30 (3 * 10), f(6)'
%% has no call before it: its bracket closes a remark.
dv_in_a_sum(T, B) :-
    sub_atom(T, 0, B, _, P0), atomic_list_concat(Ls, '\n', P0), last(Ls, L), dv_trim(L, L1),
    (   sub_atom(L1, B1, 1, 0, Op), memberchk(Op, [+, -, *, /, '%']), B1 > 0
    ;   member(W, [') and', ') or', '),', ') plus', ') minus', ') times']), atom_concat(Before, W, L1), dv_call_closed(Before)
    ), !.

%% Before is a text up to the bracket that closes a call: a name stands right before the
%% bracket that opens it
dv_call_closed(Before) :- atom_codes(Before, Cs0), reverse(Cs0, Cs), dv_to_open(Cs, 1, [C|_]), code_type(C, csym).

dv_to_open([0'(|Cs], 1, Cs) :- !.
dv_to_open([C|Cs0], D0, Cs) :- ( C =:= 0'( -> D is D0 - 1 ; C =:= 0') -> D is D0 + 1 ; D = D0 ), dv_to_open(Cs0, D, Cs).

dv_word_begins(T, B) :-
    (   B =:= 0 -> true
    ;   B1 is B - 1, sub_atom(T, B1, 1, _, C), char_code(C, X), \+ code_type(X, csym), C \== '.'
    ).

%% The text of one example as a FACT line has it: `name(args) is VALUE' or
%% `name(args) raises NAME'. The value is JSON, or what Python writes (True,
%% 'text'), and it stands alone: a point, a comma, a semicolon, a bracket, `and'
%% or the end of the line comes after it. `4 times as much' is no value, and neither
%% is the 12 of `12,000'. In a table the value's cell is the last of its row.
dv_example_text(T, Line) :-
    sub_atom(T, B, 1, _, '('), !, B1 is B + 1,
    sub_atom(T, 0, B1, _, Open), sub_atom(T, B1, _, 0, Ins),
    dv_find_top(Ins, ')', As, R0), atom_concat(Open, As, Call),
    atom_codes(R0, RCs0), dv_lead_blanks(RCs0, RCs), atom_codes(R1, RCs),
    (   dv_starts(R1, '|', V0)
    ->  atom_codes(V0, VCs0), dv_lead_blanks(VCs0, VCs1), dv_first_line(VCs1, VCs),
        dv_value_codes(VCs, Cs, Rest0), dv_lead_blanks(Rest0, Rest1), ( Rest1 = [0'||Rest2] -> true ; Rest2 = Rest1 ), dv_lead_blanks(Rest2, []),
        atom_codes(V, Cs), dv_example_value(V), atomic_list_concat([Call, ') is ', V], Line)
    ;   member(W, ['is equal to ', 'equals ', 'is ', 'gives ', 'returns ', 'should be ', 'must be ', '==', '->', '=>', '\x2192\', '=']), dv_starts(R1, W, V0)
    ->  atom_codes(V0, VCs0), dv_lead_blanks(VCs0, VCs1), dv_first_line(VCs1, VCs),
        dv_value_codes(VCs, Cs, Rest), dv_value_alone(Rest), atom_codes(V, Cs), dv_example_value(V),
        atomic_list_concat([Call, ') is ', V], Line)
    ;   member(W, ['raises ', 'must raise ', 'should raise ']), dv_starts(R1, W, K0)
    ->  atom_codes(K0, KCs0), dv_lead_blanks(KCs0, KCs1), dv_first_line(KCs1, KCs),
        dv_code_run(KCs, csym, Cs, Rest), dv_value_alone(Rest), atom_codes(K, Cs), dv_is_name(K),
        atomic_list_concat([Call, ') raises ', K], Line)
    ).

dv_lead_blanks([C|Cs0], Cs) :- code_type(C, space), !, dv_lead_blanks(Cs0, Cs).
dv_lead_blanks(Cs, Cs).

dv_first_line([], []).
dv_first_line([C|_], []) :- C =:= 10, !.
dv_first_line([C|Cs], [C|Ds]) :- dv_first_line(Cs, Ds).

%% dv_value_codes(+Codes, -Value, -Rest): a text or a list to its closing mark, else
%% a number or a word
dv_value_codes([0'[|Cs], [0'[|V], Rest) :- !, atom_codes(A, Cs), dv_find_top(A, ']', In, R), atom_codes(In, ICs), append(ICs, [0']], V), atom_codes(R, Rest).
dv_value_codes([Q|Cs], [Q|V], Rest) :- memberchk(Q, [0'", 0'\']), !, dv_to_quote(Cs, Q, V, Rest).
dv_value_codes(Cs, V, Rest) :-
    dv_code_run(Cs, value, V0, R0), V0 \== [],
    ( append(V, [0'.], V0) -> Rest = [0'.|R0] ; V = V0, Rest = R0 ).

dv_to_quote([0'\\, C|Cs], Q, [0'\\, C|V], Rest) :- !, dv_to_quote(Cs, Q, V, Rest).
dv_to_quote([Q|Cs], Q, [Q], Cs) :- !.
dv_to_quote([C|Cs], Q, [C|V], Rest) :- dv_to_quote(Cs, Q, V, Rest).

dv_code_run([C|Cs], K, [C|V], Rest) :- ( code_type(C, csym) -> true ; K == value, memberchk(C, [0'., 0'-, 0'+]) ), !, dv_code_run(Cs, K, V, Rest).
dv_code_run(Cs, _, [], Cs).

dv_value_alone([]) :- !.
dv_value_alone([0',, D|_]) :- code_type(D, digit), !, fail.
dv_value_alone([C|_]) :- memberchk(C, [0'., 0',, 0';, 0'), 13]), !.
dv_value_alone(Cs) :- atom_codes(T, Cs), member(W, [' and ', ' (', ' )']), sub_atom(T, 0, _, _, W), !.
dv_value_alone(Cs) :- \+ ( member(C, Cs), \+ code_type(C, space) ).

dv_example_value(V) :- catch(json_parse(V, _), _, fail), !.
dv_example_value(V) :- memberchk(V, ['True', 'False']), !.
dv_example_value(V) :-
    sub_atom(V, 0, 1, _, A), memberchk(A, ['\'', '[']), catch(lv_loose_parse(V, X), _, fail), ( A == '[' -> is_list(X) ; atom(X) ).

%% An answer about the task's function with the task's examples before its
%% facts; where a fact of the answer says another outcome of such a call, a
%% round of the log says both.
%%
%% A ROUNDED EXAMPLE. `celsius(100.0) is 37.78' is no outcome of the right
%% definition, which gives 37.77777777777778. Where a fact of the answer rounds to
%% the task's value at the places that the task wrote (two at least), the answer's
%% fact stands. The question says that an example may be such a one
%% (dv_task_said/4). Not where the task asks for a rounded value (dv_task_rounds/1):
%% there the example shows the rounding, and a definition that forgets it is wrong.
dv_with_examples(T, Root, Known, W0, Reply0, Reply, Rounds) :-
    (   dv_examples_signature(T, Root, Known, W0, Reply0, Sig), Sig = sig(N, _, Ty), dv_task_examples(T, Sig, Facts0), Facts0 \== []
    ->  dv_lines(Reply0, Tagged),
        findall(fact(N, As, O), ( member(fact-Tx, Tagged), dv_fact(Tx, N, fact(N, As, O)) ), Given),
        ( dv_task_rounds(T) -> Near = [] ; Near = Given ),
        findall(F, ( member(F, Facts0), \+ dv_rounded_example(F, Near) ), Facts),
        findall(Said, ( member(fact(N, As, O), Given), member(fact(N, As1, O1), Facts0), As1 == As, \+ dv_one_outcome(Ty, O1, O),
                        dv_json_call(N, As, CT), dv_fact_outcome(O, OT), dv_fact_outcome(O1, OT1),
                        ( dv_rounded_example(fact(N, As1, O1), Near) -> RT = ', which rounds to it' ; RT = '' ),
                        format(atom(Said), '~w: the task says ~w, and the answer said ~w~w', [CT, OT1, OT, RT]) ), Saids),
        findall(L, ( member(fact(N, As, O), Facts), dv_fact_line(N, As, O, L) ), Ls1),
        findall(L, ( member(Tag-Tx, Tagged),
                     \+ ( Tag == fact, dv_fact(Tx, N, fact(N, As, _)), member(fact(N, As1, _), Facts), As1 == As ),
                     upcase_atom(Tag, U), format(atom(L), '~w: ~w', [U, Tx]) ), Ls2),
        dv_examples_placed(Ls2, Ls1, Ls), atomic_list_concat(Ls, '\n', Reply),
        ( Saids == [] -> Rounds = [] ; Rounds = [round(task_example(N), Saids)] )
    ;   Reply = Reply0, Rounds = []
    ).

%% The signature of the task's function, where the answer is about it: the task's
%% own, else the one known already, else the answer's line.
dv_examples_signature(T, Root, Known, W, Reply, Sig) :-
    (   dv_task_signature(T, Sig0) -> Sig = Sig0
    ;   Root \== none, memberchk(c(Root, Sig0, _, _), Known) -> Sig = Sig0
    ;   memberchk(W, ['$root', Root]), dv_lines(Reply, Tagged), memberchk(signature-ST, Tagged), dv_parse_signature(ST, Sig)
    ),
    Sig = sig(N, _, _), memberchk(W, ['$root', N]).

dv_rounded_example(fact(N, As, value(V)), Given) :-
    number(V), member(fact(N, As1, value(X)), Given), As1 == As, number(X), dv_rounds_to(X, V), !.

%% The task's text asks for a rounded value: `rounded to 2 places', `round half up'. Not
%% `do not round', nor a remark on an example (`37.78 (rounded)', `the examples are rounded').
dv_task_rounds(Task) :-
    downcase_atom(Task, T), member(W, ['rounded', 'rounding', 'round half', 'round up', 'round down', 'round to', 'round the', 'round it', 'round each', 'round off', 'rounds to', 'rounds half', 'rounds up', 'rounds down', 'rounds the']),
    sub_atom(T, B, _, _, W), dv_word_begins(T, B), sub_atom(T, 0, B, _, P0), \+ sub_atom(P0, _, 1, 0, '('),
    atom_codes(P0, Cs), dv_last_clause(Cs, [], P1), atom_codes(P, [0' |P1]),
    \+ ( member(No, [' not ', 'n\'t ', ' never ', ' without ', ' no ', ' example']), sub_atom(P, _, _, _, No) ), !.

%% the codes after the last point, colon or semicolon
dv_last_clause([], A, Cs) :- reverse(A, Cs).
dv_last_clause([C|Cs0], A, Cs) :- ( memberchk(C, [0'., 0':, 0';, 10]) -> dv_last_clause(Cs0, [], Cs) ; dv_last_clause(Cs0, [C|A], Cs) ).

%% X is V at the places after the point that V has, two at least, and not V itself
dv_rounds_to(X, V) :-
    float(V), X =\= V, format(atom(A), '~w', [V]), sub_atom(A, B, 1, _, '.'), !, B1 is B + 1, sub_atom(A, B1, D, 0, Ds), D >= 2,
    atom_codes(Ds, Cs), \+ ( member(C, Cs), \+ code_type(C, digit) ),
    abs(X - V) =< 0.5 * 10.0 ** (-D) * (1 + 1.0e-9).

%% A fact of the task's that a RANGE leaves out is a fact still (dv_filter_range_facts/4
%% drops what the model invents there): the check then says that the RANGE is too narrow.
dv_examples_back(T, Root, Known, Reply, C0, C) :-
    (   nonvar(C0), C0 = c(N, Sig, Ans, def(Comp, Rq, Rg, Facts, Calls, Line)), is_list(Facts),
        dv_examples_signature(T, Root, Known, N, Reply, sig(N, Ps, Ty)), dv_task_examples(T, sig(N, Ps, Ty), Xs),
        findall(F, ( member(F, Xs), F = fact(_, As, raised(int_overflow)), \+ ( member(fact(N, As1, _), Facts), As1 == As ) ), Back), Back \== []
    ->  append(Back, Facts, Facts1), C = c(N, Sig, Ans, def(Comp, Rq, Rg, Facts1, Calls, Line))
    ;   C = C0
    ).

%% before the first fact of the answer, or after its last line
dv_examples_placed([], Ls, Ls).
dv_examples_placed([L|Ls0], Xs, Ls) :-
    ( sub_atom(L, 0, _, _, 'FACT:') -> append(Xs, [L|Ls0], Ls) ; Ls = [L|Ls1], dv_examples_placed(Ls0, Xs, Ls1) ).

dv_fact_line(N, As, O, L) :-
    dv_json_call(N, As, CT),
    ( O = value(V) -> json_atom(V, VT), format(atom(L), 'FACT: ~w is ~w.', [CT, VT]) ; O = raised(K), format(atom(L), 'FACT: ~w raises ~w.', [CT, K]) ).

%% a fact's call, its arguments as the JSON that it was read from
dv_json_call(N, As, T) :-
    maplist(json_atom, As, Ts), atomic_list_concat(Ts, ', ', T0), format(atom(T), '~w(~w)', [N, T0]).

dv_fact_outcome(value(V), T) :- !, json_atom(V, VT), format(atom(T), 'the value ~w', [VT]).
dv_fact_outcome(raised(K), T) :- format(atom(T), 'the error ~w', [K]).

%% WHERE THE TASK GIVES EXAMPLES, LESS IS ASKED. Two examples with a value
%% are evidence from the one who gives the task, where a fact of the model's
%% comes from the same head as its definition. So the first question asks for
%% three more facts of the function at most, two of each other concept, and
%% for no outcomes, and the program that holds the examples gets no probe.
%% (To ask for no fact at all was tried on twelve tasks: the answers were as
%% long as with them. A probe after a fault was tried too, with calls made
%% from the examples, an example's list with one element less among them: two
%% of its first three were inputs that the task does not allow, and the
%% model's word on those would have sent a right program to a repair.)
dv_examples_enough(Task, Sig) :-
    dv_task_examples(Task, Sig, Facts),
    findall(x, member(fact(_, _, value(_)), Facts), [_, _|_]).

%% The facts that dv_filter_range_facts/4 left out, a round of the log: a
%% reader of the evidence sees that the answer had them.
dv_left_out(Reply, C, [round(left_out(N), Ls)]) :-
    nonvar(C), C = c(N, _, _, def(_, _, _, Facts, _, _)), is_list(Facts),
    dv_lines(Reply, Tagged),
    findall(L, ( member(fact-T, Tagged),
                 dv_fact(T, N, F), F = fact(N, As, raised(int_overflow)),
                 \+ ( member(fact(N, As1, _), Facts), As1 == As ),
                 dv_call_text(N, As, CT),
                 format(atom(L), 'FACT ~w raises int_overflow: outside the RANGE, where the program refuses the argument itself', [CT]) ),
            Ls),
    Ls \== [], !.
dv_left_out(_, _, []).

%% The lifted helpers the concept reaches: those its definition calls, and
%% those theirs call.
dv_lifted_reached(C, Lifted, Keep) :-
    C = c(_, _, _, def(_, _, _, _, Calls, _)),
    findall(M, member(M/_, Calls), Ms),
    dv_lifted_reach(Ms, Lifted, [], Names),
    findall(Cl, ( member(Cl, Lifted), Cl = c(LN, _, _, _), memberchk(LN, Names) ), Keep).

dv_lifted_reach([], _, Seen, Seen).
dv_lifted_reach([M|Ms], Lifted, Seen, Out) :-
    (   \+ memberchk(M, Seen),
        memberchk(c(M, _, _, def(_, _, _, _, Calls, _)), Lifted)
    ->  findall(X, member(X/_, Calls), Xs),
        append(Ms, Xs, Ms1),
        dv_lifted_reach(Ms1, Lifted, [M|Seen], Out)
    ;   dv_lifted_reach(Ms, Lifted, Seen, Out)
    ).

dv_next(cont(Gs, Result), S) :- dv_repairs(Gs, S, Result).
dv_next(top(Result), S) :- dv_loop(S, Result).
dv_next(batch(Is, Miss, Then), S) :- dv_batch_items(Is, Miss, S, Then).
dv_next(repairs(Rs, Miss, Then), S) :- dv_repair_items(Rs, Miss, S, Then).

dv_done(cont(_, Result), Result).
dv_done(top(Result), Result).
dv_done(batch(_, _, Then), Result) :- dv_done(Then, Result).
dv_done(repairs(_, _, Then), Result) :- dv_done(Then, Result).

%% ---- the tree in one answer (since 2.11.0) -------------------------------------------
%%
%% An answer may define, after its own lines, the concepts its definition
%% names and the ones theirs name, each after a line CONCEPT: name (the
%% question asks it to). The reply is cut there: the lines before the
%% first CONCEPT: line (or the part named for the concept asked) are the
%% answer; every other part is GIVEN, kept in Tried as '$given'-[Name-
%% Text], and read when the agenda comes to its concept, with no question
%% (round given(Name)). A part of a concept known already is passed by;
%% the first part given of a name is the one kept.

dv_split_reply(Reply, N, Own, Extras) :-
    atomic_list_concat(Ls, '\n', Reply),
    dv_split_concepts(Ls, none, [], Parts0),
    findall(Name-Text, ( member(Name-Lines, Parts0), atomic_list_concat(Lines, '\n', Text) ), Parts),
    (   N \== '$root', memberchk(N-Own0, Parts), \+ dv_part_has_lines(unnamed, Parts)
    ->  Own = Own0, OwnName = N
    ;   N == '$root', \+ dv_part_has_lines(unnamed, Parts),
        member(OwnName-Own, Parts), OwnName \== unnamed
    ->  true
    ;   memberchk(unnamed-Own0, Parts)
    ->  Own = Own0, OwnName = unnamed
    ;   Parts = [OwnName-Own|_]
    ->  true
    ;   Own = Reply, OwnName = unnamed
    ),
    findall(Name-Text, ( member(Name-Text, Parts), Name \== unnamed, Name \== OwnName ), Extras).

%% The lines before the first CONCEPT: line hold a tagged line.
dv_part_has_lines(Name, Parts) :-
    memberchk(Name-Text, Parts),
    dv_lines(Text, [_|_]).

dv_give([], _, Tried, Tried) :- !.
dv_give(Extras, Known, Tried0, Tried) :-
    (   selectchk('$given'-G0, Tried0, Tried1) -> true ; G0 = [], Tried1 = Tried0 ),
    findall(Name-Text, ( member(Name-Text, Extras), \+ memberchk(c(Name, _, _, _), Known),
                         \+ memberchk(Name-_, G0) ), New0),
    dv_first_names(New0, [], New),
    append(G0, New, G1),
    Tried = ['$given'-G1|Tried1].

dv_first_names([], _, []).
dv_first_names([N-T|Ps], Seen, Out) :-
    (   memberchk(N, Seen) -> Out = Out1 ; Out = [N-T|Out1] ),
    dv_first_names(Ps, [N|Seen], Out1).

%% The first concept on the agenda whose part was given: taken off the
%% agenda and out of '$given'.
dv_given_want(Ws, Tried, W, Part, Ws1, Tried1) :-
    memberchk('$given'-G, Tried),
    member(W, Ws), W = w(N, _, used(_, _)),
    memberchk(N-Part, G), !,
    selectchk(W, Ws, Ws1),
    selectchk(N-Part, G, G1),
    selectchk('$given'-G, Tried, Tried0),
    Tried1 = ['$given'-G1|Tried0].

dv_tried(_, none, Tried, Tried, 0) :- !.
dv_tried(N, prev(_, _), Tried0, [N-K|Tried1], K) :-
    (   selectchk(N-K0, Tried0, Tried1) -> true ; K0 = 0, Tried1 = Tried0 ),
    K is K0 + 1.

%% A concept defined again takes its place; a new one goes last.
dv_replace(Known0, C, Known) :-
    C = c(N, _, _, _),
    (   append(B, [c(N, _, _, _)|A], Known0)
    ->  append(B, [C|A], Known)
    ;   append(Known0, [C], Known)
    ).

%% The concepts a definition calls that no concept known is, and none on
%% the agenda: on the agenda, last, each with the concept that uses it. So
%% is what the helpers taken out of its formulas call, each helper known
%% with no facts (3.1.0: a new concept that a form in parentheses alone
%% names was asked of nobody, and its part of the answer was not read).
dv_wants(_, _, C, Known, Ws0, Ws) :-
    findall(H, ( member(H, Known), H = c(_, _, _, def(_, _, _, [], _, _)) ), Hs0),
    dv_lifted_reached(C, Hs0, Hs),
    foldl(dv_wants_of(Known), [C|Hs], Ws0, Ws).

dv_wants_of(Known, c(_, Sig, _, def(_, _, _, _, Calls, Line)), Ws0, Ws) :-
    findall(w(M, Ar, used(Sig, Line)),
            ( member(M/Ar, Calls),
              \+ memberchk(c(M, _, _, _), Known),
              \+ memberchk(w(M, _, _), Ws0) ),
            New0),
    dv_dedup(New0, New),
    append(Ws0, New, Ws).

dv_dedup([], []).
dv_dedup([w(M, A, U)|Ws], [w(M, A, U)|Ds]) :-
    exclude(dv_same_want(M), Ws, Ws1),
    dv_dedup(Ws1, Ds).
dv_same_want(M, w(M, _, _)).

%% Where a concept is used, for its question: the task's own, or the
%% definition of a concept known that calls it.
dv_use(N, Root, _, Sig, root(Sig)) :- N == Root, !.
dv_use(N, _, Known, _, used(USig, Line)) :-
    member(c(_, USig, _, def(_, _, _, _, Calls, Line)), Known),
    memberchk(N/_, Calls), !.
dv_use(_, _, _, Sig, root(Sig)).

%% ---- the reasoning's own definitions (since 2.10.0) ---------------------------------
%%
%% The owner: "use less model call and use more reasoning inference
%% power in method B". After each answer the reasoning SEARCHES a
%% definition of the concept from its facts (coding/plan/infer.pl,
%% infer_definition/4): candidates in the definition language, smallest
%% first, each held to the facts by a fast evaluator and then to the real
%% check -- the concept's program, its facts, the edges (300 000 steps
%% each), and for the task's function the OUTCOMES the first question
%% asked, which no candidate was fitted to (a held-out set). Then:
%%
%%   - the model's definition does not read: the reasoning's is used, and
%%     no repair is asked;
%%   - the model's definition names concepts not known yet, and the
%%     concept is the task's function, whose held-out outcomes the
%%     reasoning's holds too: the reasoning's is used, and those concepts
%%     are never asked about (without outcomes to hold it to, a definition
%%     found from a few facts is a guess: the lesson's is_prime from four
%%     facts was wrong on three of the task's cases, and the concepts are
%%     asked);
%%   - the model's definition fails its own facts, an edge or a held-out
%%     outcome: the reasoning's is used, which holds them all.
%%
%% Where the reasoning's is used, the log has round(infer(C), []) and the
%% model's concept is kept ('$model'-C-Concept in Tried; '$unread'-C-
%% prev(Answer, Faults) where it did not read): a fault the check finds
%% later in that concept is mended first by the model's definition (round
%% switch(C)), then by a new search with the facts and the taught facts
%% (round infer(C)), and only then asked (dv_mend/4). A fault of a concept
%% that CALLS such a concept suspects the callee first (dv_suspect/3): a
%% helper's definition the reasoning found from a few facts may fit them
%% and be wrong where the caller needs it, and the fault is said of the
%% caller. The callees the reasoning defined are given the model's
%% definitions back (round switch(C)), or, where the model's did not
%% read, the repair question is about the callee.
%% Where no held-out outcome and no definition of the model's can be
%% compared, the search leaves out the form of cases, the one form that
%% fits a few facts most easily.
%%
%% A GUESS WITH NOTHING TO JUDGE IT IS NO DEFINITION (3.2.0). Where the task
%% gives two examples with a value, no outcomes are asked and there is no probe
%% ('$examples' in Tried): a definition found from those examples and a few facts
%% holds all that there is to hold it to, and nothing would notice that it is
%% wrong (`score(n) is n * 3' for a score that changes after the tenth win). So
%% there the search is off, and a fault is asked of the model.
%%
%% THE SEARCH RUNS WHERE IT CAN SAVE A QUESTION (3.2.0, dv_stands/6). Where
%% the model's definition reads and holds, or names concepts that the same
%% answer defines, there is none to save: a formula that fits eight facts is a
%% worse guess at the task's meaning than the model's own tree. (Before, a
%% second definition was searched for each concept of a right answer, only to
%% say in the log where the two differ: minutes for a task of six concepts.)

dv_infer_on(S) :- nb_current('$dv_infer', on(S)).

dv_reason(C0, Fs0, Known, NE, Tried, C, Fs, Tried1, Log0, Log1) :-
    (   dv_infer_on(_),
        \+ memberchk('$examples'-true, Tried),
        nonvar(C0),
        C0 = c(N, _, _, def(_, _, _, _, MCalls, _)),
        forall(member(F, Fs0), dv_definition_fault(F)),
        dv_holdout(N, Tried, Holdout),
        dv_wants(MCalls, N, C0, Known, [], Unknown),
        \+ ( Fs0 == [], dv_stands(C0, Unknown, Known, NE, Holdout, Tried) ),
        (   Holdout == [], Fs0 \== [] -> Excl = [cases] ; Excl = [] ),
        dv_infer_on(DS),
        dv_infer_concept(C0, Known, NE, Holdout, Excl, DS, Ci)
    ->  C = Ci, Fs = [],
        exclude(dv_marker_of(N), Tried, Tried0),
        C0 = c(_, _, Ans0, _),
        (   Fs0 == [] -> Tried01 = ['$model'-N-C0|Tried0] ; Tried01 = ['$unread'-N-prev(Ans0, Fs0)|Tried0] ),
        Ci = c(_, _, _, def(_, _, _, _, _, ILine)),
        dv_line_helpers(C0, ILine, Known, Hcs),
        findall(round(helper(HN), []), member(c(HN, _, _, _), Hcs), HRs),
        ( Hcs == [] -> Tried1 = Tried01 ; Tried1 = ['$helpers'-Hcs|Tried01] ),
        append(Log0, [round(infer(N), [])|HRs], Log1)
    ;   C = C0, Fs = Fs0, Tried1 = Tried, Log1 = Log0
    ).

%% The model's definition, which reads, needs no other: each concept that it
%% names and nobody knows is defined in the same answer, or there is no
%% outcome to hold a second definition to; or a concept that one of its own
%% names is still to come, and no program can judge it yet; or all is known,
%% and it holds its facts, and the task's function its edges and the outcomes.
%% (A helper's edges wait for the whole program: its texts of 500 characters
%% and lists of 10 000 elements took half a minute for each of 24 helpers.)
dv_stands(C0, Unknown, Known, NE, Holdout, Tried) :-
    (   Unknown \== []
    ->  ( Holdout == [] -> true ; dv_all_given(Unknown, Tried) )
    ;   dv_reach_open(C0, Known)
    ->  true
    ;   ( NE = PrN-helper-PrT -> NE1 = PrN-false-PrT ; NE1 = NE ),
        dv_concept_faults(C0, Known, NE1, Holdout, [])
    ).

dv_reach_open(C0, Known) :-
    C0 = c(N, _, _, _),
    dv_replace(Known, C0, Known1),
    dv_reached(N, Known1, Cs),
    member(c(_, _, _, def(_, _, _, _, Calls, _)), Cs),
    member(M/_, Calls),
    \+ memberchk(c(M, _, _, _), Known1).

dv_marker_of(N, '$model'-N-_).
dv_marker_of(N, '$unread'-N-_).

dv_definition_fault(F) :-
    (   F == 'the answer has no DEFINITION: line' -> true ; sub_atom(F, 0, _, _, 'DEFINITION') ).

%% The outcomes the first question asked of the task's function: held out
%% from the search, and its check.
dv_holdout(N, Tried, Holdout) :-
    (   memberchk('$answers'-A, Tried), A = [fact(N, _, _)|_] -> Holdout = A ; Holdout = [] ).

%% Each of these concepts is defined in the same answer.
dv_all_given(Ws, Tried) :-
    memberchk('$given'-G, Tried),
    forall(member(w(M, _, _), Ws), memberchk(M-_, G)).

%% The reasoning's definition of a concept, from its facts and what it was
%% taught: a candidate the real check holds.
dv_infer_concept(C0, Known, NE, Holdout, Excl, DS, Ci) :-
    C0 = c(N, Sig, _, def(_, _, _, Facts, _, Line0)),
    findall(fact(N, As, O), ( member(Fa, Facts), ( Fa = fact(N, As, O) ; Fa = taught(N, As, O) ) ), IFacts),
    IFacts \== [],
    dv_known_concepts(N, Known, Ks),
    catch(infer_definition(Sig, IFacts, [deadline(DS), exclude(Excl), helpers(true), concepts(Ks), prefilter(dv_quick_line(C0, Known, Holdout)),
                                         verify(dv_try_line(C0, Known, NE, Holdout, Line0))], Line),
          error(_, _), fail),
    dv_line_concept(C0, Line, Ci).

%% The concepts the search may call (since 2.15.0): each concept known
%% with a definition, but N and those that reach N, run by its program.
dv_known_concepts(N, Known, Ks) :-
    findall(known(K, KTs, KT, dv_kcall(P, K)),
            ( member(C, Known), C = c(K, sig(K, KPs, KT), _, _),
              K \== N,
              dv_reached(K, Known, Rs), \+ memberchk(c(N, _, _, _), Rs),
              findall(T, member(_-T, KPs), KTs),
              catch(dv_program_of(C, Known, P), _, fail) ),
            Ks).

dv_kcall(P, K, Vals, X) :-
    program_call(P, K, Vals, [steps(20000)], value(X)).

%% The cheap check before the real one: the line read, its program made
%% with no edge check, and the held-out outcomes right.
dv_quick_line(_, _, [], _) :- !.
dv_quick_line(C0, Known, Holdout, Line) :-
    C0 = c(N, _, _, _),
    dv_quick_at(C0, N, Known, Holdout, Line).

%% The same of the outcomes of the concept At's calls (the task's
%% function's, where a concept it reaches is mended).
dv_quick_at(_, _, _, [], _) :- !.
dv_quick_at(C0, At, Known, Facts, Line) :-
    dv_line_concept(C0, Line, Ci),
    dv_helpers_known(C0, Line, Known, Known0),
    dv_replace(Known0, Ci, Known1),
    memberchk(c(At, AS, AA, AD), Known1),
    dv_program_of(c(At, AS, AA, AD), Known1, P),
    forall(member(fact(F, As, Right), Facts),
           ( program_call(P, F, As, [steps(100000)], Got), dv_same_outcome(Right, Got) )).

dv_try_line(C0, Known, NE, Holdout, Line0, Line) :-
    Line \== Line0,
    dv_line_concept(C0, Line, Ci),
    dv_helpers_known(C0, Line, Known, Known0),
    dv_concept_faults(Ci, Known0, NE, Holdout, []).

%% The helper concepts a line of the search names (since 2.12.0: the fold
%% inside a formula is a helper the search names and defines), made
%% concepts: the concept's parameters, an int, the concept's ranges, the
%% fold's values at the facts' inputs its facts. A helper whose name a
%% concept known has already is left out (the line is then checked with
%% that concept, and the check refuses it where the two differ).
dv_line_helpers(C0, Line, Known, Hcs) :-
    infer_line_helpers(Line, Hs),
    C0 = c(_, sig(_, Ps, _), _, def(_, _, Rg, _, _, _)),
    findall(Ch, ( member(H, Hs),
                  dv_helper_of(H, Ps, Rg, HN, HL, HF, HPs, HRg),
                  \+ memberchk(c(HN, _, _, _), Known),
                  HSig = sig(HN, HPs, int),
                  dv_sig_text(HSig, HST),
                  format(atom(Ans), 'SIGNATURE: ~w~nDEFINITION: ~w.', [HST, HL]),
                  dv_line_concept(c(HN, HSig, Ans, def(_, [], HRg, HF, _, _)), HL, Ch) ), Hcs).

%% A helper of the concept's parameters and ranges (a fold inside a
%% formula), or (since 2.14.0, a fold of a fold) of one int parameter P
%% called from Lo up, its range P's own past Lo.
dv_helper_of(helper(HN, HL, HF), Ps, Rg, HN, HL, HF, Ps, Rg).
dv_helper_of(helper(HN, HL, HF, on(P, Lo)), _, Rg, HN, HL, HF, [P-int], [range(P, Lo, Hi)]) :-
    ( memberchk(range(P, _, Hi0), Rg) -> Hi = Hi0 ; Hi = any ).
dv_helper_of(helper(HN, HL, HF, on2(P, Q, Lo)), _, Rg, HN, HL, HF, [P-int, Q-int], [range(P, Lo0, Hi), range(Q, Lo, Hi)]) :-
    ( memberchk(range(P, Lo0, Hi0), Rg) -> Hi = Hi0 ; Lo0 = 0, Hi = any ).

dv_helpers_known(C0, Line, Known, Known1) :-
    dv_line_helpers(C0, Line, Known, Hcs),
    foldl([Ch, K0, K1]>>dv_replace(K0, Ch, K1), Hcs, Known, Known1).

%% The helpers the reasoning's definition took, put in Known before it.
dv_take_helpers(Tried0, Known0, Known, Tried) :-
    (   selectchk('$helpers'-Hcs, Tried0, Tried)
    ->  foldl([Ch, K0, K1]>>dv_replace(K0, Ch, K1), Hcs, Known0, Known)
    ;   Known = Known0, Tried = Tried0
    ).

%% The concept with another definition line.
dv_line_concept(c(N, Sig, Ans, def(_, Rq, Rg, Facts, _, _)), Line, c(N, Sig, Ans, def(Comp, Rq, Rg, Facts, Calls, Line))) :-
    dv_definition(Line, Sig, Comp, Calls0, []),
    findall(M/A, ( member(refuses(_, Cd), Rq), dv_calls(Cd, M/A) ), Calls1),
    append(Calls0, Calls1, Calls2),
    exclude(dv_self(N), Calls2, Calls3),
    sort(Calls3, Calls).

%% A concept checked in the program of what it reaches: its facts, its
%% edges (300 000 steps each), and the held-out outcomes; the faults.
dv_concept_faults(C, Known, Name-E-PN, Holdout, Faults) :-
    C = c(N, _, _, _),
    dv_replace(Known, C, Known1),
    ( E == false -> E1 = false ; E == helper -> E1 = helper(N) ; E1 = steps(300000) ),
    dv_check(N, Known1, Name-E1-PN, Outcome),
    (   Outcome = faults(Faults)
    ->  true
    ;   Outcome = ok(P, _),
        findall(Tx, ( member(fact(F, As, Right), Holdout),
                      program_call(P, F, As, [steps(300000)], Got),
                      \+ dv_same_outcome(Right, Got),
                      dv_difference_said(m(F, As, Right, Got), Tx) ), Faults)
    ).

dv_program_of(C, Known, P) :-
    C = c(N, _, _, _),
    dv_replace(Known, C, Known1),
    dv_reached(N, Known1, Cs),
    findall(S, ( member(C1, Cs), dv_sheet(C1, S, []) ), Sheets),
    length(Cs, NC), length(Sheets, NC),
    plan_program(N, Sheets, P, []).

%% The concepts a concept with faults reaches (itself not) whose
%% definition the reasoning found and the model's reads: each given the
%% model's back, once.
dv_suspect(N, S0, S) :-
    S0 = dv(T, NE, R, Root, Known, Ws, Q, Log, Tried),
    dv_reached(N, Known, Cs),
    findall(M-Cm, ( member(c(M, _, _, _), Cs), M \== N, memberchk('$model'-M-Cm, Tried) ), Ms),
    Ms \== [],
    foldl(dv_switch_one, Ms, s(Known, Ws, Log, Tried), s(Known1, Ws1, Log1, Tried1)),
    S = dv(T, NE, R, Root, Known1, Ws1, Q, Log1, Tried1).

dv_switch_one(M-Cm, s(Known, Ws, Log, Tried), s(Known1, Ws1, Log1, Tried1)) :-
    exclude(dv_marker_of(M), Tried, Tried1),
    dv_keep_taught(Known, Cm, Cm1),
    Cm1 = c(_, _, _, def(_, _, _, _, Calls, _)),
    dv_replace(Known, Cm1, Known1),
    dv_wants(Calls, M, Cm1, Known1, Ws, Ws1),
    append(Log, [round(switch(M), [])], Log1).

%% The first such concept whose model's definition did not read: asked
%% again with that answer and its faults.
dv_suspect_unread(N, S0, S, M, Prev) :-
    S0 = dv(T, NE, R, Root, Known, Ws, Q, Log, Tried),
    dv_reached(N, Known, Cs),
    member(c(M, _, _, _), Cs), M \== N,
    memberchk('$unread'-M-Prev, Tried), !,
    exclude(dv_marker_of(M), Tried, Tried1),
    S = dv(T, NE, R, Root, Known, Ws, Q, Log, Tried1).

%% A concept with faults mended without a question: the model's own
%% definition where the reasoning's was in use (once), else a new search
%% from the facts and the taught facts (twice at most) that leaves the
%% program with no fault of the concept, no fault of a concept that had
%% none (Others: the concepts with faults besides it), and the outcomes
%% the task's function was asked right.
dv_mend(N, Others, S0, S) :-
    S0 = dv(T, NE, R, Root, Known, Ws, Q, Log, Tried),
    (   memberchk('$model'-N-Cm, Tried)
    ->  exclude(dv_marker_of(N), Tried, Tried1),
        dv_keep_taught(Known, Cm, Cm1),
        Cm1 = c(_, _, _, def(_, _, _, _, Calls, _)),
        dv_replace(Known, Cm1, Known1),
        dv_wants(Calls, N, Cm1, Known1, Ws, Ws1),
        append(Log, [round(switch(N), [])], Log1),
        S = dv(T, NE, R, Root, Known1, Ws1, Q, Log1, Tried1)
    ;   dv_infer_on(DS),
        \+ memberchk('$examples'-true, Tried),
        ( memberchk('$mended'-N-K, Tried) -> true ; K = 0 ),
        K < 2,
        memberchk(c(N, Sig, _, def(_, _, _, Facts, _, Line0)), Known),
        C0 = c(N, Sig, _, _), memberchk(C0, Known),
        findall(fact(N, As, O), ( member(Fa, Facts), ( Fa = fact(N, As, O) ; Fa = taught(N, As, O) ) ), IFacts),
        (   memberchk('$answers'-A, Tried), A = [fact(Root, _, _)|_] -> Answers = A ; Answers = [] ),
        ( Answers == [] -> Excl = [cases] ; Excl = [] ),
        dv_known_concepts(N, Known, Ks),
        catch(infer_definition(Sig, IFacts, [deadline(DS), exclude(Excl), helpers(true), concepts(Ks), prefilter(dv_quick_at(C0, Root, Known, Answers)),
                                             verify(dv_mend_line(C0, Root, Known, NE, Others, Answers, Line0))], Line),
              error(_, _), fail),
        dv_line_concept(C0, Line, Ci),
        dv_line_helpers(C0, Line, Known, Hcs),
        foldl([Ch, Ka, Kb]>>dv_replace(Ka, Ch, Kb), Hcs, Known, KnownH),
        findall(round(helper(HN), []), member(c(HN, _, _, _), Hcs), HRs),
        dv_replace(KnownH, Ci, Known1),
        K1 is K + 1,
        exclude(==('$mended'-N-K), Tried, Tried0),
        append(Log, [round(infer(N), [])|HRs], Log1),
        S = dv(T, NE, R, Root, Known1, Ws, Q, Log1, ['$mended'-N-K1|Tried0])
    ).

dv_mend_line(C0, Root, Known, Name-E-PN, Others, Answers, Line0, Line) :-
    Line \== Line0,
    dv_line_concept(C0, Line, Ci),
    C0 = c(N, _, _, _),
    dv_helpers_known(C0, Line, Known, KnownH),
    dv_replace(KnownH, Ci, Known1),
    ( E == false -> E1 = false ; E1 = steps(300000) ),
    dv_check(Root, Known1, Name-E1-PN, Outcome),
    (   Outcome = faults(Fs)
    ->  dv_group(Fs, Root, Known1, Groups),
        forall(member(G-_, Groups), ( G \== N, memberchk(G, Others) )),
        dv_quick_at(C0, Root, Known, Answers, Line)
    ;   Outcome = ok(P, _),
        forall(member(fact(F, As, Right), Answers),
               ( program_call(P, F, As, [steps(300000)], Got), dv_same_outcome(Right, Got) ))
    ).

%% ---- the outcomes the first question asks (since 2.10.0) ----------------------------
%%
%% The probe's inputs are made from the task's signature before anything
%% is asked, and the task's function's first question asks their OUTCOMES
%% too: the probe needs no question of its own, and the outcomes are held
%% out from the reasoning's search (dv_holdout/3). An outcome of an input
%% the ranges the answer gives leave out is dropped.

dv_sig_probe_calls(Sig, Calls) :-
    Sig = sig(F, _, _),
    dv_sig_terms(Sig, Ps, _),
    set_random(seed(2027)),
    findall(call(F, As),
            ( between(0, 3, J),
              findall(A, ( nth0(I, Ps, P-T), dv_probe_value(T, I, J, A0), dv_arg_ref(P-T, A0, A) ), As),
              length(As, N), length(Ps, N) ),
            Calls0),
    dv_first_of(Calls0, Calls).

dv_probe_value(int, I, J, V) :-
    nth0(I, [[13, 37, 250, 1000], [26, 12, 100, 450], [3, 5, 2, 7]], L), !, nth0(J, L, V).
dv_probe_value(int, _, J, V) :- nth0(J, [4, 9, 1, 6], V).
dv_probe_value(float, _, J, V) :- nth0(J, [12.5, 37.0, 0.25, 1000.0], V).
dv_probe_value(bool, _, J, V) :- nth0(J, [true, false, true, false], V).
dv_probe_value(string, _, J, V) :-
    nth0(J, ['the quick brown fox', 'Hello, World!', 'racecar', 'a man a plan a canal panama'], V).
dv_probe_value(list(int), _, J, V) :-
    nth0(J, [12, 18, 7, 25], L),
    findall(X, ( between(1, L, _), X is random(81) - 20 ), V).

dv_outcomes(Reply, W, Prev, C, Tried, Tried1) :-
    (   Prev == none, W = w(_, _, root(Sig)), Sig \== none,
        nonvar(C),
        memberchk('$asked'-Asked, Tried),
        \+ memberchk('$answers'-_, Tried),
        C = c(N, CSig, _, def(_, _, Ranges, _, _, _))
    ->  dv_lines(Reply, Tagged),
        dv_sig_terms(CSig, Ps, T),
        findall(fact(N, As, O),
                ( member(outcome-Tx, Tagged),
                  dv_fact(Tx, N, fact(N, As0, O0)),
                  length(Ps, K), length(As0, K),
                  catch(maplist(dv_arg_ref, Ps, As0, As), _, fail),
                  catch(dv_outcome_ref(T, O0, O), _, fail),
                  memberchk(call(N, As), Asked),
                  dv_within_ranges(Ps, As, Ranges) ),
                A0),
        dv_first_answers(A0, [], A),
        ( A == [] -> Tried1 = Tried ; Tried1 = ['$answers'-A|Tried] )
    ;   Tried1 = Tried
    ).

dv_within_ranges(Ps, As, Ranges) :-
    forall(( nth1(I, Ps, P-_), nth1(I, As, A), memberchk(range(P, Lo, Hi), Ranges) ),
           dv_value_within(A, Lo, Hi) ),
    forall(( nth1(I, Ps, P-_), nth1(I, As, A), is_list(A), member(E, A) ),
           ( ( memberchk(range(item(P), Lo, Hi), Ranges) -> dv_value_within(E, Lo, Hi) ; true ),
             ( is_list(E), memberchk(range(item(item(P)), Lo2, Hi2), Ranges) -> forall(member(X, E), dv_value_within(X, Lo2, Hi2)) ; true ) )).

dv_value_within(A, Lo, Hi) :-
    ( number(A) -> X = A ; string(A) -> string_length(A, X) ; is_list(A) -> length(A, X) ; X = none ),
    ( X == none -> true ; ( Lo == any -> true ; X >= Lo ), ( Hi == any -> true ; X =< Hi ) ).

%% ---- several concepts in one question (since 2.10.0) --------------------------------
%%
%% The concepts a definition names are asked about together, four at most,
%% in one question: each answered after a line CONCEPT: name. A part is
%% matched to its concept by that line, or else by its SIGNATURE line; the
%% concepts with no part are asked again after the others, in one question
%% (one alone).

dv_batch(Ws, Known, More, Rest) :-
    dv_batch_(Ws, Known, 3, More, Rest).

dv_batch_([W|Ws], Known, K, [W|More], Rest) :-
    K > 0,
    W = w(N, _, used(_, _)),
    \+ memberchk(c(N, _, _, _), Known), !,
    K1 is K - 1,
    dv_batch_(Ws, Known, K1, More, Rest).
dv_batch_(Ws, _, _, [], Ws).

dv_ask_batch(dv(T, NE, R, Root, Known, Ws, Q, Log, Tried), Batch, Then) :-
    (   Q =< 0
    ->  dv_done(Then, failed(['the questions ran out before every concept was defined'], Log))
    ;   derive_prompt(System),
        dv_batch_question(T, Known, Batch, User),
        Q1 is Q - 1,
        (   lv_ask(derive, System, User, Reply)
        ->  dv_batch_parts(Reply, Batch, Items, Extras),
            dv_give(Extras, Known, Tried, Tried1),
            dv_batch_items(Items, dv(T, NE, R, Root, Known, Ws, Q1, Log, Tried1), Then)
        ;   findall(N, member(w(N, _, _), Batch), Ns),
            append(Log, [round(derive(Ns), ['the model gave no reply'])], Log1),
            dv_done(Then, failed(['the model gave no reply'], Log1))
        )
    ).

%% The parts of a reply read in order; then the concepts it did not
%% answer and no answer defined are asked again, all in one question (one
%% alone; since 2.24.14, through 2.24.13 each alone where it stood).
dv_batch_items(Is, S, Then) :-
    dv_batch_items(Is, [], S, Then).

dv_batch_items([], Miss, S, Then) :-
    S = dv(_, _, _, _, Known, _, _, _, _),
    reverse(Miss, Ws0),
    findall(W, ( member(W, Ws0), W = w(N, _, _), \+ memberchk(c(N, _, _, _), Known) ), Ws),
    (   Ws == []
    ->  dv_next(Then, S)
    ;   Ws = [W]
    ->  dv_ask(S, W, none, Then)
    ;   dv_ask_batch(S, Ws, Then)
    ).
dv_batch_items([item(W, Part)|Is], Miss, S, Then) :-
    W = w(N, _, _),
    S = dv(_, _, _, _, Known, _, _, _, _),
    (   memberchk(c(N, _, _, _), Known)
    ->  dv_batch_items(Is, Miss, S, Then)
    ;   Part == none
    ->  dv_batch_items(Is, [W|Miss], S, Then)
    ;   dv_answer(S, W, none, derive(N), Part, batch(Is, Miss, Then))
    ).

dv_batch_question(Task, Known, Batch, User) :-
    dv_known_text(Known, KT),
    findall(B, ( member(W, Batch), dv_want_text(W, WT), format(atom(B), 'THE CONCEPT TO DEFINE:~n~w', [WT]) ), Bs),
    atomic_list_concat(Bs, '\n\n', BT),
    format(atom(User),
           'TASK:~n~w~n~nKNOWN CONCEPTS:~n~w~n~nTHERE ARE SEVERAL CONCEPTS TO DEFINE.~n~n~w~n~nAnswer for each of them in this order: a line CONCEPT: name, then all its lines. A concept that one of these definitions calls and that is not known is defined after them, each after a line CONCEPT: name, and so on until every concept named is defined.',
           [Task, KT, BT]).

%% The parts of a reply, each with its concept: item(W, Part), Part none
%% for a concept the reply did not answer.
dv_batch_parts(Reply, Batch, Items) :-
    dv_batch_parts(Reply, Batch, Items, _).

dv_batch_parts(Reply, Batch, Items, Extras) :-
    atomic_list_concat(Ls, '\n', Reply),
    dv_split_concepts(Ls, none, [], Parts0),
    findall(Name-Text, ( member(Name0-Lines, Parts0), atomic_list_concat(Lines, '\n', Text),
                         dv_part_name(Name0, Text, Name) ), Parts),
    findall(item(W, Part),
            ( member(W, Batch), W = w(N, _, _),
              ( memberchk(N-Part, Parts) -> true ; Part = none ) ),
            Items),
    findall(Name-Text, ( member(Name-Text, Parts), \+ memberchk(w(Name, _, _), Batch) ), Extras).

dv_split_concepts([], Cur, Acc, Parts) :-
    dv_close_part(Cur, Acc, Acc1), reverse(Acc1, Parts).
dv_split_concepts([L0|Ls], Cur, Acc, Parts) :-
    dv_trim(L0, L1), dv_strip_bullet(L1, L),
    (   dv_tag(L, concept, Name0)
    ->  dv_close_part(Cur, Acc, Acc1),
        dv_strip_dot(Name0, Name1), dv_trim(Name1, Name),
        dv_split_concepts(Ls, Name-[], Acc1, Parts)
    ;   Cur == none
    ->  dv_split_concepts(Ls, unnamed-[L0], Acc, Parts)
    ;   Cur = Name-Lines,
        append(Lines, [L0], Lines1),
        dv_split_concepts(Ls, Name-Lines1, Acc, Parts)
    ).

dv_close_part(none, Acc, Acc) :- !.
dv_close_part(Part, Acc, [Part|Acc]).

dv_part_name(unnamed, Text, Name) :- !,
    dv_lines(Text, Tagged),
    memberchk(signature-ST, Tagged),
    dv_parse_signature(ST, sig(Name, _, _)).
dv_part_name(Name, _, Name).

%% ---- the check ----------------------------------------------------------------------

%% The concepts the task's concept reaches, made sheets, then the program
%% built, checked, its facts run by the reference, and its edges: the
%% faults of each, or the program.
dv_check(Root, Known, Name-E-_, Outcome) :-
    dv_reached(Root, Known, Cs),
    findall(S-Fs, ( member(C, Cs), dv_sheet(C, S, Fs) ), SFs),
    findall(F, ( member(_-Fs1, SFs), member(F, Fs1) ), Faults0),
    findall(S, member(S-_, SFs), Sheets),
    (   Faults0 \== []
    ->  Outcome = faults(Faults0)
    ;   plan_program(Name, Sheets, Program, Faults1),
        (   Faults1 \== []
        ->  Outcome = faults(Faults1)
        ;   plan_examples(Program, Sheets, Ms),
            (   Ms \== []
            ->  findall(T, ( member(M, Ms), plan_mismatch_said(M, T) ), Ts),
                Outcome = faults(Ts)
            ;   E \== false,
                ( E = steps(N) -> EO = [steps(N)] ; E = helper(H) -> EO = [steps(300000), helpers([H])] ; EO = [] ),
                plan_edges(Program, Sheets, EO, Es),
                Es \== []
            ->  Outcome = faults(Es)
            ;   Outcome = ok(Program, Sheets)
            )
        )
    ).

%% The task's concept first, then each concept a reached one calls.
dv_reached(Root, Known, Cs) :-
    dv_reach([Root], Known, [], Ns),
    findall(C, ( member(N, Ns), member(C, Known), C = c(N, _, _, _) ), Cs).

dv_reach([], _, Seen, Ns) :- reverse(Seen, Ns).
dv_reach([N|Ns], Known, Seen, Out) :-
    (   memberchk(N, Seen)
    ->  dv_reach(Ns, Known, Seen, Out)
    ;   memberchk(c(N, _, _, def(_, _, _, _, Calls, _)), Known)
    ->  findall(M, member(M/_, Calls), Ms),
        append(Ns, Ms, Ns1),
        dv_reach(Ns1, Known, [N|Seen], Out)
    ;   dv_reach(Ns, Known, Seen, Out)
    ).

%% A concept as the JSON a sheet is read from, and read.
dv_sheet(c(N, sig(_, Ps, T), _, def(Comp, Requires, Ranges, Facts, _, _)), S, Faults) :-
    findall(json(PJ), ( member(P-PT, Ps), dv_param_json(P, PT, Ranges, PJ) ), PsJ),
    findall(json([when-C, raise-K]), member(refuses(K, C), Requires), RsJ),
    findall(X, ( member(F, Facts), dv_fact_json(F, X) ), Exs),
    J = json([name-N, params-PsJ, result-T, requires-RsJ, computation-Comp, examples-Exs]),
    plan_sheet(J, sheet(SN, SPs, ST, Rq0, Comp0, SExs, SRs), Fs0),
    dv_no_source(Rq0-Comp0, Rq1-Comp1),
    S = sheet(SN, SPs, ST, Rq1, Comp1, SExs, SRs),
    findall(Txt, ( member(X1, Fs0), format(atom(Txt), '~w: ~w', [N, X1]) ), Faults).

%% The formulas of a concept's sheet are texts that the rules here made of
%% its DEFINITION line (`(if n > 0 then (n / 2) else (n))'), which the model
%% never saw: a fault names the formula, and says no place in such a text.
dv_no_source(T, U) :-
    (   T = f(Where, AST, _) -> U = f(Where, AST, none)
    ;   compound(T) -> T =.. [F|As], maplist(dv_no_source, As, Bs), U =.. [F|Bs]
    ;   U = T
    ).

dv_param_json(P, T, Ranges, [name-P, type-T|MM]) :-
    dv_range_json(P, Ranges, MM).

dv_range_json(P, Ranges, MM) :-
    (   memberchk(range(P, Lo, Hi), Ranges)
    ->  findall(K-V, ( member(K-V, [min-Lo, max-Hi]), V \== any ), M0)
    ;   M0 = []
    ),
    (   member(range(Q, _, _), Ranges), dv_inside(Q, P)
    ->  dv_range_json(item(P), Ranges, IM), append(M0, [items-json(IM)], MM)
    ;   MM = M0
    ).

%% the place is an element of P, or of an element of it
dv_inside(item(Q), P) :- ( Q == P -> true ; dv_inside(Q, P) ).

dv_fact_json(fact(_, As, value(V)), json([args-As, value-V])).
dv_fact_json(fact(_, As, raised(K)), json([args-As, raise-K])).
dv_fact_json(taught(_, As, O), J) :- dv_fact_json(fact(_, As, O), J).

%% Each fault given to the concept it names: `example F(', `edge F(' or
%% `F: '; any other is the task's concept's.
dv_group(Fs, Root, Known, Groups) :-
    findall(N-F, ( member(F, Fs), dv_fault_concept(F, Root, Known, N) ), NFs),
    findall(N, ( member(c(N, _, _, _), Known), memberchk(N-_, NFs) ), Ns),
    findall(N-NF, ( member(N, Ns), findall(F, member(N-F, NFs), NF) ), Groups).

dv_fault_concept(F, Root, Known, N) :-
    (   ( sub_atom(F, 0, _, _, 'example ') -> P = 8 ; sub_atom(F, 0, _, _, 'edge ') -> P = 5 ; P = 0 ),
        sub_atom(F, P, _, 0, Rest),
        dv_lead_name(Rest, N0),
        memberchk(c(N0, _, _, _), Known)
    ->  N = N0
    ;   N = Root
    ).

dv_lead_name(T, N) :-
    atom_codes(T, Cs),
    dv_ident_codes(Cs, NCs, _),
    NCs \== [],
    atom_codes(N, NCs).

dv_ident_codes([C|Cs], [C|Ns], R) :-
    ( code_type(C, alnum) ; C == 0'_ ), !,
    dv_ident_codes(Cs, Ns, R).
dv_ident_codes(R, [], R).

%% ---- the probe ----------------------------------------------------------------------
%%
%% THE PROBE (since 2.9.0). The check holds what the facts hold and no
%% more: 2.8.0's live B-Tree passed it and was wrong on every tree of three
%% levels or more, as no fact of a concept held one. Once the check
%% passes, the reasoning makes inputs of the task's function BIGGER than
%% any of its facts' (dv_probe_calls/3), asks the model for their outcomes
%% from the task's meaning (round derive_probe), and runs the program on
%% them. Where an outcome differs, it finds the concept at fault: it runs
%% the program on that input with a trace (program_call/5's trace/1) and
%% walks the calls down from the task's function, asking the model what
%% each call should give (round derive_fact), the first wrong call first,
%% until it stands at a call whose outcome is wrong while the outcomes of
%% its own calls are right: that concept's definition is wrong (an
%% algorithmic debugging, Shapiro's, with the model the oracle). The
%% concept TAKES the right outcome as a TAUGHT fact, which stays with it
%% after a repair; the check says the fact to its repair round as any
%% fact's, and its repairs start again. A call whose outcome a fact of its
%% concept says is known, and asked of nobody; an outcome the model gave
%% and the program agrees with is taught too, for the calls of a batch
%% before its first wrong one (dv_before_wrong/3). `probes' rounds at most.

dv_probe(S, P, Sheets, Result) :-
    S = dv(T, NE, R, Root, _, Ws, _, Log, Tried),
    NE = _-_-PN,
    (   memberchk('$probe'-K, Tried) -> true ; K = 0 ),
    (   K < PN,
        dv_probe_ask(S, Calls, Answers, S1)
    ->  findall(m(F, As, Right, Got),
                ( member(call(F, As), Calls), memberchk(fact(F, As, Right), Answers),
                  program_call(P, F, As, [steps(5000000)], Got),
                  \+ dv_same_outcome(Right, Got) ),
                Ms),
        findall(Tx, ( member(M, Ms), dv_difference_said(M, Tx) ), Txs),
        S1 = dv(_, _, _, _, Known1, _, Q1, Log1, _),
        append(Log1, [round(probe, Txs)], Log2),
        (   Ms = [m(F, As, Right, _)|_]
        ->  K1 is K + 1,
            dv_counter('$probe', K1, Tried, Tried0),
            dv_counter('$answers', Answers, Tried0, Tried1),
            dv_locate(dv(T, NE, R, Root, Known1, Ws, Q1, Log2, Tried1), P, F, As, Right, S2,
                      fact(G, GA, GR)),
            S2 = dv(_, _, _, _, Known2, _, Q2, Log3, Tried2),
            dv_teach(Known2, [fact(G, GA, GR)], Known3),
            dv_difference_said(m(G, GA, GR, none), Said),
            append(Log3, [round(located(G), [Said])], Log4),
            exclude(dv_counter_of(G), Tried2, Tried3),
            dv_loop(dv(T, NE, R, Root, Known3, Ws, Q2, Log4, Tried3), Result)
        ;   nb_setval('$dv_final', Root-Known1),
            Result = planned(P, Sheets, Log2)
        )
    ;   S = dv(_, _, _, _, Known0, _, _, _, _),
        nb_setval('$dv_final', Root-Known0),
        Result = planned(P, Sheets, Log)
    ).

%% The probe's calls and the model's outcomes of them: those the first
%% question asked (since 2.10.0, `$answers'), or asked now of the facts'
%% calls made bigger (dv_probe_calls/3).
dv_probe_ask(S, Calls, Answers, S1) :-
    S = dv(_, _, _, Root, Known, _, Q, _, Tried),
    (   memberchk('$answers'-Answers, Tried)
    ->  findall(call(F, As), member(fact(F, As, _), Answers), Calls),
        Calls \== [],
        S1 = S
    ;   Q > 0,
        \+ memberchk('$examples'-true, Tried),
        dv_probe_calls(Root, Known, Calls),
        Calls \== [],
        dv_oracle(S, derive_probe(Root), Calls, Answers, S1)
    ).

dv_counter(N, K, Tried0, [N-K|Tried]) :-
    exclude(dv_counter_of(N), Tried0, Tried).

dv_counter_of(N, N-_).

dv_difference_said(m(F, As, Right, Got), Text) :-
    dv_call_text(F, As, CT),
    dv_outcome_text(Right, RT),
    (   Got == none
    ->  format(atom(Text), '~w should give ~w', [CT, RT])
    ;   dv_outcome_text(Got, GT),
        format(atom(Text), '~w: the model says ~w, and the program gives ~w', [CT, RT, GT])
    ).

dv_outcome_text(value(V), T) :- !, dv_json_text(V, VT), format(atom(T), 'the value ~w', [VT]).
dv_outcome_text(raised(K), T) :- !, format(atom(T), 'the error ~w', [K]).
dv_outcome_text(O, T) :- format(atom(T), '~w', [O]).

%% The inputs of the probe: from the task's function's facts with the
%% biggest inputs (one for each choice of the arguments that are no
%% lists, two at most), each list argument made two and three times as
%% long as the fact's longest list (within its range, 20 elements at
%% most): an int list of random ints over five times the span of the
%% fact's own (a seed of its own, so that a run asks the same), any other
%% list the fact's elements again; with no list argument, each int
%% argument ten and fifteen times the fact's, within its range (one that
%% 64 bits cannot hold so is kept as it is).
dv_probe_calls(Root, Known, Calls) :-
    memberchk(c(Root, Sig, _, def(_, _, Ranges, Facts, _, _)), Known),
    dv_sig_terms(Sig, Ps, _),
    findall(Sz-As, ( member(fact(Root, As, value(_)), Facts), dv_size(As, Sz) ), L0),
    msort(L0, L1), reverse(L1, L2),
    dv_shapes(L2, Ps, [], Picked),
    findall(call(Root, ArgsR),
            ( nth1(I, Picked, As0),
              member(Times, [2, 3]),
              Seed is 100 * I + Times,
              dv_grow(Ps, As0, Ranges, Times, Seed, As1),
              As1 \== As0,
              maplist(dv_arg_ref, Ps, As1, ArgsR) ),
            Calls0),
    dv_first_of(Calls0, Calls).

dv_size(As, Sz) :-
    foldl(dv_size_add, As, 0, Sz).
dv_size_add(A, S0, S) :-
    (   is_list(A) -> length(A, N), foldl(dv_size_add, A, 0, M), S is S0 + 1 + N + M
    ;   S is S0 + 1
    ).

%% Two facts at most, each with arguments that are no lists unlike the
%% ones picked before.
dv_shapes([], _, Picked0, Picked) :- reverse(Picked0, Picked).
dv_shapes([_-As|Rest], Ps, Picked0, Picked) :-
    length(Picked0, N),
    (   N >= 2
    ->  reverse(Picked0, Picked)
    ;   dv_shape(Ps, As, Sh),
        \+ ( member(B, Picked0), dv_shape(Ps, B, Sh) )
    ->  dv_shapes(Rest, Ps, [As|Picked0], Picked)
    ;   dv_shapes(Rest, Ps, Picked0, Picked)
    ).

dv_shape(Ps, As, Sh) :-
    findall(A, ( nth1(I, Ps, _-T), T \= list(_), nth1(I, As, A) ), Sh).

dv_grow(Ps, As0, Ranges, Times, Seed, As) :-
    set_random(seed(Seed)),
    findall(L, ( member(A, As0), is_list(A), length(A, L) ), Ls),
    (   Ls == []
    ->  maplist(dv_grow_int(Ranges, Times), Ps, As0, As)
    ;   max_list(Ls, Max),
        Len0 is max(3, Max) * Times,
        maplist(dv_grow_list(Ranges, Len0), Ps, As0, As)
    ).

dv_grow_int(Ranges, Times, P-int, A0, A) :-
    integer(A0),
    current_prolog_flag(max_integer, Max),
    M is Times * 5, Most is Max // M,
    A0 =< Most, A0 >= -Most, !,
    A1 is A0 * M,
    dv_within(Ranges, P, A1, A).
dv_grow_int(_, _, _, A, A).

dv_within(Ranges, P, A0, A) :-
    (   memberchk(range(P, Lo, Hi), Ranges)
    ->  ( integer(Hi), A0 > Hi -> A1 = Hi ; A1 = A0 ),
        ( integer(Lo), A1 < Lo -> A = Lo ; A = A1 )
    ;   A = A0
    ).

dv_grow_list(Ranges, Len0, P-list(T), A0, A) :-
    is_list(A0), A0 \== [], !,
    dv_within(Ranges, P, Len0, Len1),
    Len is min(Len1, 20),
    (   T == int, maplist(integer, A0), dv_grow_width(A0, Lo0, W0)
    ->  dv_grow_span(Ranges, P, Lo0, W0, Lo, W),
        length(A, Len),
        maplist(dv_random_from(Lo, W), A)
    ;   length(A0, N0),
        findall(E, ( between(1, Len, J), I is (J - 1) mod N0, nth0(I, A0, E) ), A)
    ).
dv_grow_list(_, _, _, A, A).

dv_random_from(Lo, W, E) :- E is Lo + random(W).

%% Inside the range of the elements, where there is one (3.2.0): a value that
%% the task does not allow has no outcome that the model could find.
dv_grow_span(Ranges, P, Lo0, W0, Lo, W) :-
    (   memberchk(range(item(P), L1, H1), Ranges)
    ->  ( integer(L1) -> Lo = L1 ; Lo = Lo0 ),
        ( integer(H1) -> W is max(1, min(W0, H1 - Lo + 1)) ; W = W0 )
    ;   Lo = Lo0, W = W0
    ).

%% The least element, and five times the width of all of them. It fails where
%% that passes 64 bits, and the elements are then taken again and again
%% (3.1.0: the run ended with int_overflow at a fact f([1, 2^63 - 1])).
dv_grow_width(Xs, Lo, W) :-
    min_list(Xs, Lo), max_list(Xs, Hi),
    catch(( W is max(10, 5 * (Hi - Lo + 1)), _ is Lo + W ), error(evaluation_error(_), _), fail).

%% A signature's types as terms (a signature keeps each as its text,
%% 'list(int)').
dv_sig_terms(sig(_, Ps0, T0), Ps, T) :-
    findall(P-PT, ( member(P-PT0, Ps0), dv_type_term(PT0, PT) ), Ps),
    dv_type_term(T0, T).

dv_type_term(T0, T) :-
    (   atom(T0) -> term_to_atom(T, T0) ; T = T0 ).

%% An argument as JSON (a fact's) made the reference's value of its
%% parameter's type, and back.
dv_arg_ref(P-T, A0, A) :- pls_arg(param(P, T), A0, A).

dv_ref_json(V, J) :-
    (   string(V) -> atom_string(J, V)
    ;   is_list(V) -> maplist(dv_ref_json, V, J)
    ;   J = V
    ).

%% The JSON text of a value of the reference.
dv_json_text(V, T) :-
    (   string(V)
    ->  atom_string(A, V), json_atom(A, T)
    ;   is_list(V)
    ->  maplist(dv_json_text, V, Ts),
        atomic_list_concat(Ts, ', ', T0),
        format(atom(T), '[~w]', [T0])
    ;   format(atom(T), '~w', [V])
    ).

dv_call_text(F, As, T) :-
    maplist(dv_json_text, As, Ts),
    atomic_list_concat(Ts, ', ', T0),
    format(atom(T), '~w(~w)', [F, T0]).

dv_first_of([], []).
dv_first_of([X|Xs], [X|Ys]) :-
    exclude(==(X), Xs, Xs1),
    dv_first_of(Xs1, Ys).

%% Two outcomes the same: a float the same within a billionth of its size,
%% in a list too.
dv_same_outcome(value(A), value(B)) :- !, dv_same_value(A, B).
dv_same_outcome(A, B) :- A == B.

dv_same_value(A, B) :- A == B, !.
dv_same_value(A, B) :-
    number(A), number(B), (float(A) ; float(B)), !,
    catch(abs(A - B) =< 1.0e-9 * max(1.0, max(abs(A), abs(B))), error(evaluation_error(_), _), fail).
dv_same_value(A, B) :-
    is_list(A), is_list(B),
    maplist(dv_same_value, A, B).

%% The walk: the calls the call Id made, in their order, each once. Since
%% 2.11.0 the walk asks once at its start: the outcomes of the traced
%% calls level by level from the task's function's call (20 at most, none
%% a fact of its concept answers), kept in Tried as '$oracle'; the walk
%% reads them there, and asks again only of a call they do not answer.
dv_locate(S0, P, F, As, Right, S, Found) :-
    program_call(P, F, As, [steps(5000000), trace(Rs)], _),
    (   memberchk(call(Id, 0, F, As, _), Rs) -> true ; Id = 1 ),
    dv_prefetch(S0, Rs, Id, F, S1),
    dv_descend(S1, Rs, Id, F, As, Right, S, Found).

dv_prefetch(S0, Rs, Id, F, S) :-
    S0 = dv(_, _, _, _, Known, _, Q, _, _),
    dv_levels([Id], Rs, Known, [], 20, Calls),
    (   Q > 0, Calls \== []
    ->  dv_oracle(S0, derive_fact(F), Calls, Answers, S1),
        S1 = dv(T1, NE1, R1, Root1, Known1, Ws1, Q1, Log1, Tried1),
        dv_oracle_keep(Answers, Tried1, Tried2),
        S = dv(T1, NE1, R1, Root1, Known1, Ws1, Q1, Log1, Tried2)
    ;   S = S0
    ).

%% The calls made by the calls of a level, then by theirs, each once, N at
%% most, none whose outcome a fact of its concept says.
dv_levels([], _, _, _, _, []) :- !.
dv_levels(_, _, _, _, N, []) :- N =< 0, !.
dv_levels(Ids, Rs, Known, Seen, N, Calls) :-
    findall(c(CI, G, GA), ( member(P, Ids), member(call(CI, P, G, GA, _), Rs) ), Cs0),
    dv_level_take(Cs0, Known, Seen, N, Taken, Seen1, N1),
    findall(CI, member(c(CI, _, _), Cs0), Next),
    findall(call(G, GA), member(c(_, G, GA), Taken), Here),
    dv_levels(Next, Rs, Known, Seen1, N1, More),
    append(Here, More, Calls).

dv_level_take([], _, Seen, N, [], Seen, N).
dv_level_take([c(CI, G, GA)|Cs], Known, Seen, N, Taken, Seen1, N1) :-
    (   ( N =< 0 ; memberchk(G-GA, Seen) ; dv_known_outcome(Known, G, GA, _) )
    ->  dv_level_take(Cs, Known, Seen, N, Taken, Seen1, N1)
    ;   Taken = [c(CI, G, GA)|Taken1], N0 is N - 1,
        dv_level_take(Cs, Known, [G-GA|Seen], N0, Taken1, Seen1, N1)
    ).

dv_oracle_keep(Answers, Tried0, [ '$oracle'-A1 | Tried1 ]) :-
    (   selectchk('$oracle'-A0, Tried0, Tried1) -> true ; A0 = [], Tried1 = Tried0 ),
    append(A0, Answers, A1).

dv_oracle_has(dv(_, _, _, _, _, _, _, _, Tried), Calls) :-
    memberchk('$oracle'-A0, Tried),
    forall(member(call(G, GA), Calls), memberchk(fact(G, GA, _), A0)).

%% The model's outcomes of some calls: those the walk's first question
%% answered, and a question of the rest.
dv_oracle_cached(S0, Round, Calls, Answers, S) :-
    S0 = dv(T, NE, R, Root, Known, Ws, Q, Log, Tried),
    (   memberchk('$oracle'-A0, Tried) -> true ; A0 = [] ),
    findall(fact(G, GA, O), ( member(call(G, GA), Calls), memberchk(fact(G, GA, O), A0) ), Have),
    findall(call(G, GA), ( member(call(G, GA), Calls), \+ memberchk(fact(G, GA, _), A0) ), Missing),
    (   Missing == []
    ->  Answers = Have, S = S0
    ;   dv_oracle(dv(T, NE, R, Root, Known, Ws, Q, Log, Tried), Round, Missing, New, S1),
        S1 = dv(T1, NE1, R1, Root1, Known1, Ws1, Q1, Log1, Tried1),
        dv_oracle_keep(New, Tried1, Tried2),
        S = dv(T1, NE1, R1, Root1, Known1, Ws1, Q1, Log1, Tried2),
        append(Have, New, Answers)
    ).

dv_descend(S0, Rs, Id, F, As, Right, S, Found) :-
    findall(c(CI, G, GA, GO), member(call(CI, Id, G, GA, GO), Rs), Cs0),
    dv_first_calls(Cs0, [], Cs),
    dv_children(Cs, S0, Rs, F, As, Right, S, Found).

dv_first_calls([], _, []).
dv_first_calls([c(CI, G, GA, GO)|Cs], Seen, Out) :-
    (   memberchk(G-GA, Seen)
    ->  dv_first_calls(Cs, Seen, Out)
    ;   Out = [c(CI, G, GA, GO)|Out1],
        dv_first_calls(Cs, [G-GA|Seen], Out1)
    ).

%% A call known right (a fact of its concept says its outcome) is passed
%% by, one known wrong walked into; the others are asked about, six to a
%% question, in their order, and the first wrong one walked into. Where
%% each is right, the call Id is at fault, with its right outcome.
dv_children([], S, _, F, As, Right, S, fact(F, As, Right)).
dv_children([C|Cs], S0, Rs, F, As, Right, S, Found) :-
    S0 = dv(_, _, _, _, Known, _, Q, _, _),
    C = c(CI, G, GA, GO),
    (   dv_known_outcome(Known, G, GA, KO)
    ->  (   dv_same_outcome(KO, GO)
        ->  dv_children(Cs, S0, Rs, F, As, Right, S, Found)
        ;   dv_descend(S0, Rs, CI, G, GA, KO, S, Found)
        )
    ;   dv_batch([C|Cs], Known, 6, Batch, _),
        findall(call(G1, GA1), member(c(_, G1, GA1, _), Batch), Calls),
        Q =< 0, \+ dv_oracle_has(S0, Calls)
    ->  S = S0, Found = fact(F, As, Right)
    ;   dv_batch([C|Cs], Known, 6, Batch, Rest),
        findall(call(G1, GA1), member(c(_, G1, GA1, _), Batch), Calls),
        dv_oracle_cached(S0, derive_fact(F), Calls, Answers, S1a),
        dv_before_wrong(Batch, Answers, Before),
        findall(fact(G2, GA2, GR2),
                ( member(c(_, G2, GA2, GO2), Before), memberchk(fact(G2, GA2, GR2), Answers),
                  dv_same_outcome(GR2, GO2) ),
                Agreed),
        S1a = dv(T1, NE1, R1, Root1, Known1, Ws1, Q1, Log1, Tried1),
        dv_teach(Known1, Agreed, Known2),
        S1 = dv(T1, NE1, R1, Root1, Known2, Ws1, Q1, Log1, Tried1),
        (   member(c(CI1, G1, GA1, GO1), Batch),
            memberchk(fact(G1, GA1, GR1), Answers),
            \+ dv_same_outcome(GR1, GO1)
        ->  dv_descend(S1, Rs, CI1, G1, GA1, GR1, S, Found)
        ;   dv_children(Rest, S1, Rs, F, As, Right, S, Found)
        )
    ).

%% The calls of a batch before its first wrong one: a later call's input
%% is already wrong, and what the model says of it is taught to nobody.
dv_before_wrong([], _, []).
dv_before_wrong([C|Cs], Answers, Before) :-
    C = c(_, G, GA, GO),
    (   memberchk(fact(G, GA, GR), Answers), \+ dv_same_outcome(GR, GO)
    ->  Before = []
    ;   Before = [C|Before1],
        dv_before_wrong(Cs, Answers, Before1)
    ).

dv_batch([], _, _, [], []).
dv_batch([C|Cs], Known, N, Batch, Rest) :-
    C = c(_, G, GA, _),
    (   N > 0, \+ dv_known_outcome(Known, G, GA, _)
    ->  Batch = [C|Batch1], N1 is N - 1,
        dv_batch(Cs, Known, N1, Batch1, Rest)
    ;   Batch = [], Rest = [C|Cs]
    ).

%% The outcome a fact of the concept (said or taught) gives the call, as
%% the reference's value.
dv_known_outcome(Known, G, GA, O) :-
    memberchk(c(G, Sig, _, def(_, _, _, Facts, _, _)), Known),
    dv_sig_terms(Sig, Ps, T),
    member(Fa, Facts),
    ( Fa = fact(G, As0, O0) ; Fa = taught(G, As0, O0) ),
    catch(maplist(dv_arg_ref, Ps, As0, As1), _, fail),
    As1 == GA,
    dv_outcome_ref(T, O0, O), !.

dv_outcome_ref(T, value(V0), value(V)) :- !, pls_ex_value(T, V0, V).
dv_outcome_ref(_, O, O).

%% A question of the probe: the calls, and the model's outcome of each as
%% fact(F, Args, Outcome) in the reference's values (a fact of a call not
%% asked about, or one that does not read, is passed by).
dv_oracle(S0, Round, Calls, Answers, S) :-
    S0 = dv(T, NE, R, Root, Known, Ws, Q, Log, Tried),
    Q1 is Q - 1,
    derive_prompt(System),
    dv_oracle_question(T, Known, Calls, User),
    Round =.. [RN|_],
    (   lv_ask(RN, System, User, Reply)
    ->  dv_lines(Reply, Tagged),
        findall(fact(G, As, O),
                ( member(fact-Tx, Tagged), dv_fact_call(Tx, Known, fact(G, As, O)),
                  memberchk(call(G, As), Calls) ),
                Answers0),
        dv_first_answers(Answers0, [], Answers),
        findall(Fx, ( member(call(G, As), Calls), \+ memberchk(fact(G, As, _), Answers),
                      dv_call_text(G, As, CT),
                      format(atom(Fx), 'no outcome of ~w', [CT]) ), Faults)
    ;   Answers = [], Faults = ['the model gave no reply']
    ),
    append(Log, [round(Round, Faults)], Log1),
    S = dv(T, NE, R, Root, Known, Ws, Q1, Log1, Tried).

dv_first_answers([], _, []).
dv_first_answers([fact(G, As, O)|Fs], Seen, Out) :-
    (   memberchk(G-As, Seen)
    ->  dv_first_answers(Fs, Seen, Out)
    ;   Out = [fact(G, As, O)|Out1],
        dv_first_answers(Fs, [G-As|Seen], Out1)
    ).

%% `FACT: name(args) is VALUE.' of a concept known, in the reference's
%% values.
dv_fact_call(Tx0, Known, fact(G, As, O)) :-
    dv_strip_dot(Tx0, Tx),
    sub_atom(Tx, B, 1, _, '('),
    sub_atom(Tx, 0, B, _, G0), dv_trim(G0, G),
    memberchk(c(G, Sig, _, _), Known),
    dv_sig_terms(Sig, Ps, T),
    dv_fact(Tx, G, fact(G, As0, O0)),
    length(Ps, N), length(As0, N),
    catch(maplist(dv_arg_ref, Ps, As0, As), _, fail),
    catch(dv_outcome_ref(T, O0, O), _, fail).

dv_oracle_question(Task, Known, Calls, User) :-
    dv_known_text(Known, KT),
    findall(L, ( member(call(G, As), Calls), dv_call_text(G, As, CT), format(atom(L), '  ~w', [CT]) ), Ls),
    atomic_list_concat(Ls, '\n', CallsText),
    format(atom(User),
           'TASK:~n~w~n~nKNOWN CONCEPTS:~n~w~n~nTHE QUESTION:~nWhat does each of these calls give? Find each outcome from what its concept MEANS for the task -- what the task needs it to give -- and not by following its definition, which may be wrong.~n~w~n~nAnswer with one FACT: line for each call, in this order: FACT: name(arg, ...) is VALUE. or FACT: name(arg, ...) raises NAME.',
           [Task, KT, CallsText]).

%% Facts taught to their concepts: each in the JSON a fact is kept in,
%% none where a fact of the concept has its arguments already.
dv_teach(Known, [], Known) :- !.
dv_teach(Known0, [fact(G, As, O)|Fs], Known) :-
    (   append(B, [c(G, Sig, Ans, def(Comp, Rq, Rg, Facts, Calls, Line))|A], Known0),
        maplist(dv_ref_json, As, AsJ),
        \+ ( member(Fa, Facts), ( Fa = fact(G, AsJ, _) ; Fa = taught(G, AsJ, _) ) )
    ->  ( O = value(V) -> dv_ref_json(V, VJ), OJ = value(VJ) ; OJ = O ),
        append(Facts, [taught(G, AsJ, OJ)], Facts1),
        append(B, [c(G, Sig, Ans, def(Comp, Rq, Rg, Facts1, Calls, Line))|A], Known1)
    ;   Known1 = Known0
    ),
    dv_teach(Known1, Fs, Known).

%% A concept answered again keeps what it was taught, where its new facts
%% do not give the same arguments.
dv_keep_taught(Known, C0, C) :-
    C0 = c(N, Sig, Ans, def(Comp, Rq, Rg, Facts0, Calls, Line)),
    (   memberchk(c(N, _, _, def(_, _, _, Old, _, _)), Known)
    ->  findall(taught(N, As, O),
                ( member(taught(N, As, O), Old), \+ member(fact(N, As, _), Facts0) ),
                Kept),
        append(Facts0, Kept, Facts),
        C = c(N, Sig, Ans, def(Comp, Rq, Rg, Facts, Calls, Line))
    ;   C = C0
    ).

%% ---- the questions ------------------------------------------------------------------

%% dv_question/5 is 2.9.0's: a question with nothing asked besides.
dv_question(Task, Known, W, Prev, User) :-
    dv_question(Task, Known, W, Prev, [], User).

dv_question(Task, Known, W, Prev, Tried, User) :-
    dv_known_text(Known, KT),
    dv_want_text(W, WT0),
    (   Prev == none, W = w(_, _, root(_)), memberchk('$examples'-true, Tried)
    ->  format(atom(WT), '~w~nThe examples in the task are facts of it already: do not write them again. Give at most three more FACT: lines for it, for cases that they do not show, and two for each other concept.', [WT0])
    ;   Prev == none, W = w(_, _, root(Sig)), Sig \== none,
        memberchk('$asked'-Asked, Tried)
    ->  findall(L, ( member(call(G, As), Asked), dv_call_text(G, As, CT), format(atom(L), '  ~w', [CT]) ), Ls0),
        atomic_list_concat(Ls0, '\n', AT),
        format(atom(WT), '~w~nALSO give the OUTCOME of each of these calls of it, one OUTCOME: line each, from what the task means:~n~w', [WT0, AT])
    ;   WT = WT0
    ),
    (   Prev = prev(Ans, Fs)
    ->  findall(L, ( member(F, Fs), dv_task_said(Task, Known, F, TS), format(atom(L), '- ~w~w', [F, TS]) ), Ls),
        atomic_list_concat(Ls, '\n', FT),
        dv_failing_subformulas_text(Fs, SN),
        dv_candidate_conditional_text(Fs, SN, CN),
        dv_fault_remedies_text(Fs, RM), dv_refused_text(Tried, NT),
        format(atom(User),
               'TASK:~n~w~n~nKNOWN CONCEPTS:~n~w~n~nTHE CONCEPT TO DEFINE:~n~w~n~nYOUR LAST ANSWER FOR IT:~n~w~n~nTHE RULES FOUND THESE FAULTS:~n~w~w~w~w~w~n~nAnswer with all the lines for this concept again, with each fault corrected. If a fault names a failing subformula in brackets, correct that part of the formula. If a fault lists candidate formula nodes, compare them with the failing example, choose the part that disagrees, and correct that part; if the example\'s arguments break an input condition stated in the task (for example a list said to be ascending), correct that FACT instead. Where a fact and the definition disagree, decide from the MEANING which of the two is wrong, and correct that one. If the error lies in a KNOWN concept that this one calls, give that concept\'s lines again after a line CONCEPT: name. A concept that the corrected definition calls and that is not known is defined after its lines, each after a line CONCEPT: name.',
               [Task, KT, WT, Ans, FT, SN, CN, RM, NT])
    ;   format(atom(User),
               'TASK:~n~w~n~nKNOWN CONCEPTS:~n~w~n~nTHE CONCEPT TO DEFINE:~n~w~n~nAnswer with the lines. A concept that the definition calls and that is not known is defined after them, each after a line CONCEPT: name, and so on until every concept named is defined.',
               [Task, KT, WT])
    ).

%% what a fault about an example of the task's own text adds (3.2.0)
dv_task_said(Task, Known, F, TS) :-
    (   dv_starts(F, 'example ', F1), dv_find_top(F1, ': ', CT0, _), dv_no_quotes(CT0, CT1), dv_no_spaces(CT1, CT),
        ( dv_task_signature(Task, Sig0) -> Sig = Sig0 ; sub_atom(CT0, BN, 1, _, '('), sub_atom(CT0, 0, BN, _, N0), memberchk(c(N0, Sig, _, _), Known) ), Sig = sig(N, _, _), dv_sig_terms(Sig, Ps, _), dv_task_examples(Task, Sig, Facts),
        member(fact(N, As0, _), Facts), maplist(dv_arg_ref, Ps, As0, As), dv_call_text(N, As, X0), dv_no_quotes(X0, X1), dv_no_spaces(X1, CT)
    ->  (   dv_fault_values(F, V, X), dv_rounds_to(X, V), \+ dv_task_rounds(Task)
        ->  TS = ' (the task itself gives this example, and its value may be a rounded one: where the definition is right, give this call\'s exact value in a FACT: line)'
        ;   TS = ' (the task itself gives this example, so it is right: correct the definition)'
        )
    ;   TS = ''
    ).

%% the two numbers of such a fault: the example's and the formulas'
dv_fault_values(F, V, X) :-
    dv_after(F, ': the example says the value ', A1), dv_find_top(A1, ', and the sheet', VT, A2), atom_number(VT, V),
    dv_after(A2, 'formulas give the value ', A3), ( sub_atom(A3, B, 1, _, ' ') -> sub_atom(A3, 0, B, _, XT) ; XT = A3 ), atom_number(XT, X).

dv_after(T, P, A) :- sub_atom(T, B, L, _, P), !, B1 is B + L, sub_atom(T, B1, _, 0, A).

%% a call as a fault writes it ('a string', \'an atom\') and as a task does
dv_no_quotes(T0, T) :-
    atom_codes(T0, Cs0), exclude([C]>>memberchk(C, [0'", 0'\', 0'\\]), Cs0, Cs), atom_codes(T, Cs).

dv_known_text([], 'none yet') :- !.
dv_known_text(Known, Text) :-
    findall(L, ( member(c(_, Sig, _, def(_, _, _, _, _, Line)), Known),
                 dv_sig_text(Sig, ST),
                 format(atom(L), '~w~n  DEFINITION: ~w', [ST, Line]) ), Ls),
    atomic_list_concat(Ls, '\n', Text).

dv_want_text(w(_, _, root(none)), 'the function that the task asks for. Give its SIGNATURE line first, then all its other lines.') :- !.
dv_want_text(w(_, _, root(Sig)), Text) :- !,
    dv_sig_text(Sig, ST),
    format(atom(Text), '~w, the function that the task asks for.', [ST]).
dv_want_text(w(N, Ar, used(USig, Line)), Text) :-
    dv_sig_text(USig, UT),
    format(atom(Text), '~w, a concept of ~d input(s), as this definition uses it:~n  ~w~n  DEFINITION: ~w~nGive its SIGNATURE line first, then all its other lines.', [N, Ar, UT, Line]).

dv_sig_text(sig(N, Ps, T), Text) :-
    findall(X, ( member(P-PT, Ps), format(atom(X), '~w: ~w', [P, PT]) ), Xs),
    atomic_list_concat(Xs, ', ', PT1),
    format(atom(Text), '~w(~w) -> ~w', [N, PT1, T]).

%% ---- reading an answer --------------------------------------------------------------
%%
%% dv_read(+Reply, +Want, +Known, -Concept, -Faults): the tagged lines of
%% the reply read; Faults the sentences of what does not read ([] where
%% the concept is read).

dv_read(Reply, W, Known, C, Faults) :-
    dv_read(Reply, W, Known, C, Faults, _).

%% dv_read(+Reply, +Want, +Known, -Concept, -Faults, -Lifted): Lifted the
%% helpers the reasoning took out of the definition's formulas (since
%% 2.24.2, dv_lift/4), each a concept.
dv_read(Reply, W, Known, C, Faults, Lifted) :-
    dv_lines(Reply, Tagged),
    W = w(N0, Ar0, Use),
    findall(F, dv_read_fault(Tagged, Use, F), F0),
    (   F0 \== []
    ->  Faults = F0, Lifted = []
    ;   dv_signature(Tagged, Use, N0, Sig, F1),
        (   F1 \== []
        ->  Faults = F1, Lifted = []
        ;   Sig = sig(N, Ps, _),
            length(Ps, Ar),
            (   N0 \== '$root', N \== N0
            ->  format(atom(F2), 'SIGNATURE: the concept is ~w, not ~w', [N0, N]), Faults = [F2], Lifted = []
            ;   nonvar(Ar0), Ar \== Ar0
            ->  format(atom(F2), 'SIGNATURE: ~w takes ~d input(s) where it is used, not ~d', [N, Ar0, Ar]), Faults = [F2], Lifted = []
            ;   N \== N0, memberchk(c(N, _, _, _), Known)
            ->  format(atom(F2), 'SIGNATURE: ~w is a concept known already; give the task\'s function a name of its own', [N]), Faults = [F2], Lifted = []
            ;   dv_definition_line(Tagged, Line0),
                findall(Fr, ( member(range-T, Tagged),
                              dv_range_segments(T, Segs),
                              member(Seg, Segs),
                              dv_range(Seg, Ps, Fr) ), Rs),
                findall(Fr, ( member(Fr, Rs), Fr \= range(_, _, _) ), F4),
                findall(Fr, ( member(Fr, Rs), Fr = range(_, _, _) ), Ranges),
                (   Line0 == ''
                ->  Line = '', Comp = json([]), Calls0 = [], F3 = ['the answer has no DEFINITION: line'], Lifted = []
                ;   dv_lift(Line0, Sig, Line, Hs),
                    dv_lifted_concepts(Hs, Ranges, Lifted, FL),
                    dv_definition(Line, Sig, Comp, Calls0, F30),
                    append(F30, FL, F3)
                ),
                findall(Rq, ( member(refuses-T, Tagged), dv_refuses(T, Rq) ), Rq0),
                findall(Rq, ( member(Rq, Rq0), Rq \= refuses(_, _) ), F5),
                findall(Rq, ( member(Rq, Rq0), Rq = refuses(_, _) ), Requires),
                findall(Fa, ( member(fact-T, Tagged), dv_fact(T, N, Fa) ), Fa0),
                findall(Fa, ( member(Fa, Fa0), Fa \= fact(_, _, _), Fa \== other ), F6),
                findall(Fa, ( member(Fa, Fa0), Fa = fact(N, _, _) ), FactsRaw),
                dv_filter_range_facts(FactsRaw, Ps, Ranges, Facts),
                length(Facts, NF),
                (   Ar == 0
                ->  ( NF < 1 -> format(atom(F7), 'FACT: give the fact of ~w, its one value', [N]), F8 = [F7] ; F8 = [] )
                ;   NF < 2
                ->  format(atom(F7), 'FACT: give two facts at least of ~w, each with its outcome', [N]), F8 = [F7]
                ;   F8 = []
                ),
                findall(M/A, ( member(refuses(_, Cd), Requires), dv_calls(Cd, M/A) ), Calls1),
                append(Calls0, Calls1, Calls2),
                exclude(dv_self(N), Calls2, Calls3),
                sort(Calls3, Calls),
                (   F3 == [] -> dv_end_case_faults(Line, Sig, Facts, Ranges, F9) ; F9 = [] ),
                append([F3, F4, F5, F6, F8, F9], Faults),
                C = c(N, Sig, Reply, def(Comp, Requires, Ranges, Facts, Calls, Line))
            )
        )
    ).

dv_self(N, N/_).

%% An int_overflow that the model invents for an argument outside the
%% RANGE it gave is dropped: the program refuses that argument itself. Any
%% other fact is kept and judged by the check, which names a RANGE that is
%% too narrow (3.1.0: each fact out there was dropped with no word, and a
%% wrong definition whose right facts said so was accepted).
dv_filter_range_facts([], _, _, []).
dv_filter_range_facts([F|Fs], Ps, Ranges, Out) :-
    (   F = fact(_, Args, raised(int_overflow)),
        length(Args, N), length(Ps, N),
        \+ dv_args_in_ranges(Args, Ps, Ranges)
    ->  Out = Rest
    ;   Out = [F|Rest]
    ),
    dv_filter_range_facts(Fs, Ps, Ranges, Rest).

dv_args_in_ranges([], [], _).
dv_args_in_ranges([A|As], [P-T|Ps], Ranges) :-
    (   memberchk(T, [int, float]),
        memberchk(range(P, Lo, Hi), Ranges),
        number(Lo), number(Hi)
    ->  number(A), A >= Lo, A =< Hi
    ;   true
    ),
    dv_args_in_ranges(As, Ps, Ranges).

%% ---- a case that writes out the outcomes at the range's end (since 2.24.5)
%%
%% The endpoint's live run (2.18.1): count_primes failed the edge check
%% at count_primes(2147483647), more than a million steps, and the repair
%% was `count_primes(n) is 0 when n < 2, 105097565 when n >= 2147483647,
%% 105097564 when n >= 2147483646, and count_primes_slow(n) otherwise',
%% which the check took. A case whose value is a number past every fact's
%% value, and whose condition holds at no fact's input and at an end of
%% the range (each parameter at its range's end, or at an int's end where
%% no RANGE says), is an outcome written out where the definition cannot
%% go. It is refused, and the fault says what to give. A condition the
%% evaluation here cannot read (a call, a list) is no such case.
dv_end_case_faults(Line0, sig(N, Ps, _), Facts, Ranges, Faults) :-
    dv_strip_dot(Line0, Line),
    (   dv_find_top(Line, ' is ', _, R),
        catch(dv_cases(R, Cases, _), _, fail),
        findall(A, ( member(fact(N, _, value(O)), Facts), number(O), A is abs(float(O)) ), As),     % the least int has no abs of its own
        As \== []
    ->  max_list(As, Most),
        findall(F, ( member(V0-C0, Cases),
                     dv_e(V0, V), atom(V), atom_number(V, X), abs(float(X)) > Most,
                     dv_e(C0, C), plan_formula(C, ok(AST)),
                     forall(member(fact(N, Args, _), Facts), dv_case_value(AST, Ps, Args, false)),
                     dv_case_at_end(AST, Ps, Ranges),
                     format(atom(F), 'DEFINITION: the case `~w when ~w\' holds at no fact\'s input but at an end of the range, and gives ~w, past every fact\'s value: an outcome is not written out where the definition cannot go; give a definition that reaches it, or a RANGE that ends where the definition can go', [V0, C0, V0]) ),
                Faults)
    ;   Faults = []
    ).

%% The value of a condition at some inputs (ints and floats alone).
dv_case_value(AST, Ps, Args, V) :-
    findall(P-A, ( nth1(I, Ps, P-_), nth1(I, Args, A) ), Env),
    forall(member(_-A, Env), number(A)),
    catch(dv_cv(AST, Env, V0), _, fail),
    V = V0.

%% An end of the range where the condition holds: each parameter at its
%% RANGE's least or greatest value, an int's where none is said.
dv_case_at_end(AST, Ps, Ranges) :-
    findall(Ends, ( member(P-T, Ps),
                    (   memberchk(range(P, Lo, Hi), Ranges), number(Lo), number(Hi) -> Ends = [Lo, Hi]
                    ;   T == int -> Ends = [-2147483648, 2147483647]
                    ;   Ends = []
                    ) ),
            EndsL),
    maplist(member, Args, EndsL),
    dv_case_value(AST, Ps, Args, true),
    !.

dv_cv(num(_, X), _, X).
dv_cv(bool(B), _, B).
dv_cv(name(X), Env, V) :- memberchk(X-V, Env).
dv_cv(un(neg, A), Env, V) :- dv_cv(A, Env, X), number(X), V is -X.
dv_cv(un(not, A), Env, V) :- dv_cv(A, Env, X), dv_cnot(X, V).
dv_cv(bin(Op, A, B), Env, V) :- dv_cv(A, Env, X), dv_cv(B, Env, Y), dv_cop(Op, X, Y, V).

dv_cnot(true, false).
dv_cnot(false, true).

dv_cop(and, X, Y, V) :- memberchk(X, [true, false]), memberchk(Y, [true, false]), ( X == true, Y == true -> V = true ; V = false ).
dv_cop(or, X, Y, V) :- memberchk(X, [true, false]), memberchk(Y, [true, false]), ( ( X == true ; Y == true ) -> V = true ; V = false ).
dv_cop(Op, X, Y, V) :-
    number(X), number(Y),
    (   memberchk(Op-G, [gt-(>), ge-(>=), lt-(<), le-(=<), eq-(=:=), ne-(=\=)])
    ->  T =.. [G, X, Y], ( call(T) -> V = true ; V = false )
    ;   Op == add -> V is X + Y
    ;   Op == sub -> V is X - Y
    ;   Op == mul -> V is X * Y
    ).

dv_read_fault(Tagged, _, F) :-
    findall(x, member(definition-_, Tagged), [_, _|_]),
    F = 'the answer has more than one DEFINITION: line; give one definition'.

dv_definition_line(Tagged, Line) :-
    (   memberchk(definition-Line, Tagged) -> true ; Line = '' ).

%% The lines of a reply: each that begins with a tag (SIGNATURE, DEFINITION,
%% RANGE, REFUSES, FACT; a `-' or `*' before it passed over), a line with
%% no tag joined to the tagged line before it. Text before the first tag
%% is not read.
dv_lines(Reply, Tagged) :-
    atomic_list_concat(Ls0, '\n', Reply),
    dv_tag_lines(Ls0, none, Tagged).

dv_tag_lines([], Cur, Out) :- dv_flush(Cur, [], Out).
dv_tag_lines([L0|Ls], Cur, Out) :-
    dv_trim(L0, L1),
    dv_strip_bullet(L1, L),
    (   ( L == '' ; sub_atom(L1, 0, 3, _, '```') )      % a code fence is no line
    ->  dv_tag_lines(Ls, Cur, Out)
    ;   dv_tag(L, Tag, Text)
    ->  dv_flush(Cur, Rest, Out),
        dv_tag_lines(Ls, Tag-Text, Rest)
    ;   Cur = Tag-Text0
    ->  atomic_list_concat([Text0, ' ', L], Text1),
        dv_tag_lines(Ls, Tag-Text1, Out)
    ;   dv_tag_lines(Ls, Cur, Out)
    ).

dv_flush(none, Rest, Rest) :- !.
dv_flush(Tag-Text, Rest, [Tag-T|Rest]) :-
    dv_trim(Text, T).

dv_strip_bullet(L0, L) :-
    (   ( sub_atom(L0, 0, _, _, '- ') ; sub_atom(L0, 0, _, _, '* ') )
    ->  sub_atom(L0, 2, _, 0, L)
    ;   L = L0
    ).

dv_tag(L, Tag, Text) :-
    member(Tag-W, [signature-'SIGNATURE:', definition-'DEFINITION:', range-'RANGE:',
                   refuses-'REFUSES:', fact-'FACT:', outcome-'OUTCOME:', concept-'CONCEPT:']),
    atom_length(W, N),
    sub_atom(L, 0, N, _, W0),
    upcase_atom(W0, W),
    !,
    sub_atom(L, N, _, 0, T0),
    dv_trim(T0, Text).

%% The signature: the task's, or the SIGNATURE: line of the reply; of a
%% concept N whose answer has none that reads, what its other lines say.
dv_signature(_, root(Sig), _, Sig, []) :- Sig \== none, !.
dv_signature(Tagged, _, N, Sig, Faults) :-
    (   memberchk(signature-T, Tagged), dv_parse_signature(T, Sig)
    ->  Faults = []
    ;   dv_signature_said(Tagged, N, Sig)
    ->  Faults = []
    ;   memberchk(signature-T, Tagged)
    ->  format(atom(F), 'SIGNATURE: `~w\' is no signature name(param: TYPE, ...) -> TYPE', [T]),
        Faults = [F]
    ;   Faults = ['the answer has no SIGNATURE: line']
    ).

%% THE LINES SAY THE SIGNATURE (3.2.0): the head of the definition names the
%% parameters, and the facts show a value of each, and of the result. A small
%% model left the line out of eight concepts of one answer, each with three
%% facts, and a question went to each. A type that the facts leave open (the
%% empty list alone, two types in one place) is asked for, as before.
dv_signature_said(Tagged, N, sig(N, Ps, T)) :-
    N \== '$root',
    dv_definition_line(Tagged, Line),
    atom_concat(N, '(', Call),
    sub_atom(Line, B, L, _, Call), dv_word_begins(Line, B),
    B1 is B + L, sub_atom(Line, B1, _, 0, R0),
    dv_find_top(R0, ')', In, _),
    dv_split_top(In, ',', Names0), maplist(dv_trim, Names0, Names),
    forall(member(P, Names), dv_is_name(P)), !,
    length(Names, K),
    findall(As-O, ( member(fact-Tx, Tagged), dv_fact(Tx, N, fact(N, As, O)), length(As, K) ), Rows),
    findall(V, member(_-value(V), Rows), Vs),
    dv_values_type(Vs, T),
    findall(P-PT, ( nth1(I, Names, P), findall(A, ( member(As-_, Rows), nth1(I, As, A) ), Is), ( dv_values_type(Is, PT) -> true ; PT = none ) ), Ps),
    \+ memberchk(_-none, Ps).

%% the one type of these JSON values, as a signature's text
dv_values_type(Vs, T) :-
    Vs = [_|_], maplist(dv_value_type, Vs, Ts), foldl(dv_type_join, Ts, any, T0),
    \+ dv_ast_has(T0, any), term_to_atom(T0, T).

dv_value_type(V, T) :-
    (   integer(V) -> T = int
    ;   number(V) -> T = float
    ;   ( V = @(true) ; V = @(false) ) -> T = bool
    ;   is_list(V) -> maplist(dv_value_type, V, Ts), foldl(dv_type_join, Ts, any, E), T = list(E)
    ;   atomic(V) -> T = string
    ).

dv_type_join(A, B, T) :-
    (   A == B -> T = A
    ;   A == any -> T = B
    ;   B == any -> T = A
    ;   memberchk(A, [int, float]), memberchk(B, [int, float]) -> T = float
    ;   A = list(A1), B = list(B1), dv_type_join(A1, B1, T1), T = list(T1)
    ).

%% `name(p: T, ...) -> T', the types as sheet.pl reads them (checked
%% there); a task's text that begins with one gives its concept.
dv_task_signature(Task, Sig) :-
    dv_find_top(Task, '->', Head, After),
    sub_atom(After, 0, _, 0, After1),
    (   dv_find_top(After1, ':', T0, _) -> true ; T0 = After1 ),
    dv_trim(T0, T),
    T \== '',
    \+ sub_atom(T, _, _, _, ' '),
    atomic_list_concat([Head, '-> ', T], S),
    dv_parse_signature(S, Sig).

dv_parse_signature(S0, sig(N, Ps, T)) :-
    dv_trim(S0, S),
    dv_find_top(S, '->', Head0, T0),
    dv_trim(Head0, Head),
    dv_trim(T0, T1),
    dv_strip_dot(T1, T),
    T \== '',
    sub_atom(Head, B, 1, _, '('), !,
    sub_atom(Head, 0, B, _, N0),
    dv_trim(N0, N),
    dv_is_name(N),
    sub_atom(Head, _, 1, 0, ')'),
    B1 is B + 1,
    sub_atom(Head, B1, _, 1, In0),
    dv_trim(In0, In),
    (   In == ''
    ->  Ps = []
    ;   dv_split_top(In, ',', Parts),
        maplist(dv_param, Parts, Ps)
    ).

dv_param(P0, P-T) :-
    sub_atom(P0, B, 1, _, ':'), !,
    sub_atom(P0, 0, B, _, N0),
    B1 is B + 1, sub_atom(P0, B1, _, 0, T0),
    dv_trim(N0, P),
    dv_trim(T0, T1),
    atomic_list_concat(Ws, ' ', T1), atomic_list_concat(Ws, '', T),
    dv_is_name(P).

dv_is_name(N) :-
    atom(N), atom_codes(N, [C|Cs]),
    code_type(C, lower),
    forall(member(X, Cs), ( code_type(X, alnum) ; X == 0'_ )).

dv_strip_dot(T0, T) :-
    (   sub_atom(T0, B, 1, 0, '.') -> sub_atom(T0, 0, B, _, T1), dv_trim(T1, T) ; T = T0 ).

%% ---- a form inside a formula (since 2.24.2) ---------------------------------------
%%
%% A COUNT OR A FOLD INSIDE A FORMULA IS A HELPER THE REASONING NAMES. The
%% formula language has no loop, so `is_prime(n) is n >= 2 and (the number
%% of v from 2 to n - 1 such that n rem v == 0) == 0' did not read, and in
%% the auto model's fourth live run (2.23.0) a repair went on it. A form in
%% parentheses -- `(the number of ...)', `(the sum of ... for ...)', the
%% product, the list, the text, the greatest and the least of, `(the
%% least v ...)', `(true when C for every / for some ...)' -- is taken out
%% of the formula: the reasoning names it a helper (`count_for_NAME',
%% `sum_for_NAME', `count_2_for_NAME' for a second of one kind, as
%% infer.pl names its own), of the names its formulas use that it does not
%% bind (the concept's parameters with their types and ranges, any other
%% name an int: an enclosing form's variable), defines it with the form,
%% and calls it where the form stood. A form inside the form is taken out
%% first. dv_read/6 gives the helpers, each a concept with no facts of its
%% own: the concept's facts and edges check them, and its question shows
%% them as known. The log has round(lifted(Name), []) for each helper the
%% concept uses.

%% dv_lift(+Line0, +Sig, -Line, -Helpers): Helpers [h(Name, Sig, Line)],
%% in the order they were made.
dv_lift(Line0, sig(N, Ps, _), Line, Hs) :-
    dv_iter_wrap(Line0, Ps, Line1),
    dv_lift_text(Line1, N, Ps, [], Line, Hs0),
    reverse(Hs0, Hs).

%% An iteration's start, update or result that is a form (since 2.24.3),
%% `Start with flags = the list of true for i from 0 to n, ...': put in
%% parentheses where the form reads no name but the concept's parameters
%% and its own variable (a state's type is not known), so that the lift
%% takes it as a helper. A form that reads a state is left as it is.
dv_iter_wrap(Line0, Ps, Line) :-
    (   dv_strip_dot(Line0, LineN),
        ( LineN == Line0 -> Dot = '' ; Dot = '.' ),
        dv_iter_parts(LineN, Pre, Rest),
        dv_split_top(Rest, '. ', [S0, W0, R0])
    ->  dv_split_top(S0, ',', SPs0), dv_join_parts(SPs0, SPs),
        maplist(dv_iter_wrap_part(' = ', Ps), SPs, SPs1),
        atomic_list_concat(SPs1, ', ', S1),
        (   dv_starts(W0, 'while ', W1), dv_find_top(W1, ',', C0, U0)
        ->  sub_atom(W0, 0, 6, _, WW),
            dv_trim(C0, C),
            dv_split_top(U0, ',', UPs0), dv_join_parts(UPs0, UPs),
            maplist(dv_iter_wrap_part(' becomes ', Ps), UPs, UPs1),
            atomic_list_concat(UPs1, ', ', U1),
            atomic_list_concat([WW, C, ', ', U1], W2)
        ;   W2 = W0
        ),
        dv_iter_wrap_part(' is ', Ps, R0, R1),
        atomic_list_concat([S1, W2, R1], '. ', Rest1),
        atomic_list_concat([Pre, Rest1, Dot], Line)
    ;   Line = Line0
    ).

%% `Start with REST' or `HEAD is Start with REST': the text up to REST.
dv_iter_parts(Line, Pre, Rest) :-
    (   dv_starts(Line, 'start with ', Rest)
    ->  sub_atom(Line, 0, 11, _, Pre)
    ;   dv_find_top(Line, ' is ', H, R1),
        dv_starts(R1, 'start with ', Rest),
        sub_atom(R1, 0, 11, _, SW),
        atomic_list_concat([H, ' is ', SW], Pre)
    ).

dv_iter_wrap_part(Sep, Ps, P0, P) :-
    dv_trim(P0, P1),
    (   dv_starts(P1, 'and ', P2) -> sub_atom(P1, 0, 4, _, And) ; P2 = P1, And = '' ),
    (   dv_find_top(P2, Sep, X0, E0),
        dv_trim(X0, X),
        ( Sep == ' is ' -> true ; dv_is_name(X) ),
        dv_trim(E0, E),
        dv_iter_liftable(E, Ps)
    ->  atomic_list_concat([And, X, Sep, '(', E, ')'], P)
    ;   P = P1
    ).

dv_iter_liftable(E, Ps) :-
    dv_lift_prefix(E, _),
    dv_form(E, json([kind-K|CP]), Texts),
    \+ memberchk(K, [formula, cases]),
    memberchk(var-V, CP),
    forall(( member(Tx, Texts), plan_formula(Tx, ok(AST)), dv_ast_name(AST, X) ),
           ( X == V ; memberchk(X-_, Ps) )).

dv_lift_text(T0, N, Ps, Acc0, T, Acc) :-
    (   dv_lift_group(T0, Pre, G, Post)
    ->  dv_lift_text(G, N, Ps, Acc0, G1, Acc1),
        (   dv_lift_one(G1, N, Ps, Acc1, Call, H)
        ->  Acc2 = [H|Acc1],
            dv_lift_text(Post, N, Ps, Acc2, Post1, Acc),
            atomic_list_concat([Pre, Call, Post1], T)
        ;   dv_lift_text(Post, N, Ps, Acc1, Post1, Acc),
            atomic_list_concat([Pre, '(', G1, ')', Post1], T)
        )
    ;   T = T0, Acc = Acc0
    ).

%% The first group `( FORM )' outside the strings: the text before its
%% `(', the text inside, and the text after its `)'.
dv_lift_group(T, Pre, G, Post) :-
    sub_atom(T, B, 1, _, '('),
    sub_atom(T, 0, B, _, Pre),
    dv_quotes_closed(Pre),
    B1 is B + 1,
    sub_atom(T, B1, _, 0, After0),
    dv_trim(After0, After),
    dv_lift_prefix(After, _),
    sub_atom(T, E, 1, _, ')'),
    E > B,
    L is E - B1,
    sub_atom(T, B1, L, _, G0),
    dv_top(G0),
    !,
    dv_trim(G0, G),
    E1 is E + 1,
    sub_atom(T, E1, _, 0, Post).

%% The prefixes of the forms that are taken out, and each one's word.
dv_lift_prefix(T, Kind) :-
    member(P-Kind, ['the number of '-count, 'the sum of '-sum, 'the product of '-product,
                    'the list of '-list, 'the text of '-text, 'the greatest of '-greatest,
                    'the least of '-least, 'the least '-first, 'true when '-truth]),
    dv_starts(T, P, _),
    !.

%% One form taken out: the call that stands for it, and the helper.
dv_lift_one(G, N, Ps, Acc, Call, h(HN, sig(HN, HPs, HT), HLine)) :-
    dv_lift_prefix(G, Kind0),
    dv_form(G, Comp, Texts),
    Comp = json([kind-K|_]),
    \+ memberchk(K, [formula, cases]),
    (   Kind0 == truth -> Kind = K ; Kind = Kind0 ),
    findall(X, ( member(Tx, Texts), plan_formula(Tx, ok(AST)), dv_ast_name(AST, X) ), Xs0),
    Comp = json(CP),
    memberchk(var-V, CP),
    findall(P, ( member(P-_, Ps), memberchk(P, Xs0) ), XsP),
    findall(X, ( member(X, Xs0), X \== V, \+ memberchk(X-_, Ps) ), XsO0),
    list_to_set(XsO0, XsO),
    append(XsP, XsO, Xs),
    findall(X-XT, ( member(X, Xs), ( memberchk(X-XT, Ps) -> true ; XT = int ) ), HPs),
    dv_lift_type(Kind, V, Texts, HPs, Acc, HT),
    dv_lift_name(Kind, N, Acc, HN),
    atomic_list_concat(Xs, ', ', XT0),
    format(atom(Call), '~w(~w)', [HN, XT0]),
    format(atom(HLine), '~w is ~w', [Call, G]).

dv_ast_name(name(X), X).
dv_ast_name(T, X) :-
    compound(T),
    T \= name(_),
    T =.. [_|As],
    member(A, As),
    dv_ast_name(A, X).

%% The helper's result: a count, the least v an int, a truth a bool, a text
%% a string, and a list, a sum, a product, a greatest or a least of the type
%% that the sheet gives its term and its start (3.1.0: a text was a `str',
%% which is no type, and an element of a list of floats or of strings an
%% int). Acc is the helpers taken out before, a form inside this one among
%% them. Where the term calls a concept its type is not known here: a list
%% of the term's type as far as its text says it, and any other an int
%% unless a float takes part.
dv_lift_type(count, _, _, _, _, int) :- !.
dv_lift_type(first, _, _, _, _, int) :- !.
dv_lift_type(all, _, _, _, _, bool) :- !.
dv_lift_type(any, _, _, _, _, bool) :- !.
dv_lift_type(text, _, _, _, _, string) :- !.
dv_lift_type(_, V, Texts, HPs, Acc, T) :-
    append(_, [Start, Term], Texts),
    findall(Sig, member(h(_, Sig, _), Acc), Sigs),
    dv_fold_type(V, Start, Term, HPs, Sigs, T), !.
dv_lift_type(list, _, Texts, HPs, _, T) :- !,
    last(Texts, Term0),
    (   atom_concat('[', T1, Term0), atom_concat(Term, ']', T1) -> true ; Term = Term0 ),
    (   sub_atom(Term, _, _, _, '"') -> E = string
    ;   dv_lift_truth(Term, HPs) -> E = bool
    ;   dv_lift_floaty(Texts, HPs) -> E = float
    ;   E = int
    ),
    format(atom(T), 'list(~w)', [E]).
dv_lift_type(_, _, Texts, HPs, _, T) :-
    ( dv_lift_floaty(Texts, HPs) -> T = float ; T = int ).

%% The type of a fold over V by the sheet's rules, HPs the parameters it
%% reads and Sigs0 the signatures of the concepts it may call. It fails
%% where the two formulas have no type yet.
dv_fold_type(V, Start, Term, HPs, Sigs0, T) :-
    findall(X-XT, ( member(X-XT0, HPs), dv_type_term(XT0, XT) ), Env),
    findall(F-sig(PTs, FT), ( member(Sig, Sigs0), Sig = sig(F, _, _), dv_sig_terms(Sig, Ps, FT), findall(PT, member(_-PT, Ps), PTs) ), Sigs),
    catch(( dv_fold_value_type(Start, [V-int|Env], Sigs, TS), dv_fold_value_type(Term, [V-int|Env], Sigs, TT) ), _, fail),
    pls_join_type(TS, TT, T1), ground(T1),
    format(atom(T), '~w', [T1]).

dv_fold_value_type(Text, Env, Sigs, T) :-
    plan_formula(Text, ok(AST0)),
    pls_type_ends(AST0, 'the fold', Env, Sigs, T).

%% The helpers whose form calls a concept that was not known when they were
%% taken out, each given the type that its form has now (3.1.0: the sum of a
%% concept's floats stayed an int).
dv_helpers_typed(Known0, Known) :-
    (   append(B, [c(N, Sig0, _, D)|A], Known0),
        D = def(json([kind-fold|CP]), [], _, [], _, Line),
        Sig0 = sig(N, HPs, T0),
        memberchk(var-V, CP), memberchk(start-S, CP), memberchk(term-Term, CP),
        findall(Sg, member(c(_, Sg, _, _), Known0), Sigs),
        dv_fold_type(V, S, Term, HPs, Sigs, T),
        dv_type_term(T0, TT0), dv_type_term(T, TT), TT \== TT0
    ->  dv_sig_text(sig(N, HPs, T), ST),
        format(atom(Ans), 'SIGNATURE: ~w~nDEFINITION: ~w.', [ST, Line]),
        append(B, [c(N, sig(N, HPs, T), Ans, D)|A], Known1),
        dv_helpers_typed(Known1, Known)
    ;   Known = Known0
    ).

%% A term that is a truth (since 2.24.3): true or false, a comparison, a
%% not, an and or an or, or a parameter of type bool.
dv_lift_truth(Term, HPs) :-
    plan_formula(Term, ok(AST)),
    (   AST = bool(_)
    ->  true
    ;   AST = un(not, _)
    ->  true
    ;   AST = bin(Op, _, _)
    ->  memberchk(Op, [gt, lt, ge, le, eq, ne, and, or])
    ;   AST = name(X)
    ->  memberchk(X-bool, HPs)
    ).

dv_lift_floaty(Texts, HPs) :-
    member(Tx, Texts),
    plan_formula(Tx, ok(AST)),
    (   dv_ast_has(AST, num(float, _))
    ;   dv_ast_has(AST, call(float, _))
    ;   dv_ast_name(AST, X), memberchk(X-float, HPs)
    ),
    !.

dv_ast_has(T, P) :- subsumes_term(P, T), !.
dv_ast_has(T, P) :-
    compound(T),
    T =.. [_|As],
    member(A, As),
    dv_ast_has(A, P),
    !.

%% `count_for_NAME', then `count_2_for_NAME' ... where a helper of the
%% line has the name.
dv_lift_name(Kind, N, Acc, HN) :-
    between(1, 50, I),
    (   I =:= 1 -> format(atom(HN), '~w_for_~w', [Kind, N]) ; format(atom(HN), '~w_~d_for_~w', [Kind, I, N]) ),
    \+ memberchk(h(HN, _, _), Acc),
    !.

%% The helpers as concepts, each with the ranges of the concept's
%% parameters it takes and no facts; Faults what a helper's definition
%% does not read.
dv_lifted_concepts(Hs, Ranges, Cs, Faults) :-
    findall(HL, member(h(_, _, HL), Hs), Lines),
    findall(Ch, ( member(h(HN, HSig, HL), Hs),
                  HSig = sig(_, HPs, _),
                  findall(Rg, ( member(P-_, HPs), ( dv_lifted_range(P, Ranges, Lines, Rg) ; member(Rg, Ranges), Rg = range(Q, _, _), dv_inside(Q, P) ) ), HRg),
                  dv_sig_text(HSig, HST),
                  format(atom(HA), 'SIGNATURE: ~w~nDEFINITION: ~w.', [HST, HL]),
                  dv_line_concept(c(HN, HSig, HA, def(_, [], HRg, [], _, _)), HL, Ch) ),
            Cs),
    findall(F, ( member(h(_, HSig, HL), Hs),
                 dv_definition(HL, HSig, _, _, HF),
                 member(F, HF) ),
            Faults).

%% A helper's parameter's range: the concept's where it is the concept's
%% parameter; else the range of the loop that binds it in another helper
%% (`v from A to B'), A where it is an int and B's greatest value (an
%% int, or a parameter P, P - K, P + K with P's range).
dv_lifted_range(P, Ranges, _, range(P, Lo, Hi)) :-
    memberchk(range(P, Lo, Hi), Ranges), !.
dv_lifted_range(P, Ranges, Lines, range(P, Lo, Hi)) :-
    format(atom(Pat), ' ~w from ', [P]),
    member(L, Lines),
    sub_atom(L, B, Len, _, Pat),
    sub_atom(L, 0, B, _, Pre), dv_quotes_closed(Pre),
    B1 is B + Len,
    sub_atom(L, B1, _, 0, R0),
    dv_find_top(R0, ' to ', A0, R1),
    dv_trim(A0, A),
    atom_number(A, Lo), integer(Lo),
    dv_lifted_end(R1, E0),
    dv_trim(E0, E),
    dv_lifted_hi(E, Ranges, Hi),
    !.

%% The end of a range's text: up to ` such that ', ` for ', `, ' or the end.
dv_lifted_end(R, E) :-
    (   member(S, [' such that ', ' for ', ',']), dv_find_top(R, S, E, _) -> true ; E = R ).

dv_lifted_hi(E, _, Hi) :- atom_number(E, Hi), integer(Hi), !.
dv_lifted_hi(E, Ranges, Hi) :- memberchk(range(E, _, Hi), Ranges), integer(Hi), !.
dv_lifted_hi(E, Ranges, Hi) :-
    member(Op, [' - ', ' + ']),
    dv_find_top(E, Op, P0, K0),
    dv_trim(P0, P), dv_trim(K0, K1),
    atom_number(K1, K), integer(K),
    memberchk(range(P, _, H0), Ranges), integer(H0),
    !,
    ( Op == ' - ' -> Hi is H0 - K ; Hi is H0 + K ).

%% ---- the definition -----------------------------------------------------------------
%%
%% dv_definition(+Line, +Sig, -Comp, -Calls, -Faults): Comp the JSON of a
%% sheet's computation, Calls the concepts the formulas call (Name/Arity).

dv_definition(Line0, Sig, Comp, Calls, Faults) :-
    dv_strip_dot(Line0, Line),
    Sig = sig(N, Ps, _),
    findall(P, member(P-_, Ps), PNs),
    atomic_list_concat(PNs, ', ', PT),
    format(atom(Head), '~w(~w)', [N, PT]),
    (   (   dv_starts(Line, 'start with ', Rest)
        ;   dv_find_top(Line, ' is ', H1, R1),
            dv_same_head(H1, Head),
            dv_starts(R1, 'start with ', Rest)
        )
    ->  dv_iterate(Rest, Head, Comp0, Texts, F0)
    ;   dv_find_top(Line, ' is ', H0, R),
        dv_same_head(H0, Head)
    ->  (   dv_form(R, Comp0, Texts) -> F0 = []
        ;   format(atom(F), 'DEFINITION: `~w\' is in none of the forms', [R]), F0 = [F]
        )
    ;   format(atom(F), 'DEFINITION: it must begin with `~w is \' or with `Start with \'', [Head]),
        F0 = [F]
    ),
    (   F0 == []
    ->  dv_int_divisions(Sig, Comp0, Comp),
        findall(Fx, ( member(Tx, Texts), dv_formula_fault(Tx, Fx) ), F1),
        findall(C, ( member(Tx, Texts), dv_calls(Tx, C) ), Calls),
        Faults = F1
    ;   Comp = json([]), Calls = [], Faults = F0
    ).

dv_starts(T, P, Rest) :-
    atom_length(P, N),
    sub_atom(T, 0, N, _, P0),
    downcase_atom(P0, P),
    sub_atom(T, N, _, 0, Rest).

dv_same_head(H0, Head) :-
    atomic_list_concat(W1, ' ', H0), atomic_list_concat(W1, '', A),
    atomic_list_concat(W2, ' ', Head), atomic_list_concat(W2, '', A).

%% The forms after `HEAD is ': the JSON of the computation, and the texts
%% of its formulas (each rewritten from English, below). `the text of the
%% strings E for ...' and `the text of (the strings E for ...)' are `the
%% text of E for ...': the prompt's gloss of the form, copied into the
%% sentence (2.10.0's live caesar, three times).
%%
%% CASES, `E1 when C1, E2 when C2, and E otherwise', are read first,
%% whatever form their first value has. Where each value is a plain
%% formula the computation is a formula, one if in another (as through
%% 2.20.1); where a value is in another form -- `the number of ...',
%% `the sum of ...', `the least v ...', `true when C for every ...' --
%% the computation is of the kind cases (since 2.21.0), each value its own
%% computation. 2.20.1's live count_primes wrote `0 when n < 2, and the
%% number of v from 2 to n such that is_prime(v) otherwise', which the
%% formula language could not read, and two repairs went on the form.
dv_form(R, J, Ts) :-
    dv_cases(R, Cases0, Else0), !,
    (   forall(( member(V0-_, Cases0) ; V0 = Else0 ), dv_plain_value(V0))
    ->  maplist(dv_case_plain, Cases0, Cases),
        dv_e(Else0, Else),
        dv_cases_text(Cases, Else, E),
        J = json([kind-formula, value-E]),
        findall(X, ( member(Ca-Cb, Cases), member(X, [Ca, Cb]) ), Ts0),
        append(Ts0, [Else], Ts)
    ;   maplist(dv_case_form, Cases0, CJs, CTss),
        dv_form(Else0, EJ, ETs),
        J = json([kind-cases, cases-CJs, otherwise-EJ]),
        append(CTss, CTs),
        append(CTs, ETs, Ts)
    ).
dv_form(R, J, Ts) :-
    dv_starts(R, 'the text of ', R1),
    (   dv_starts(R1, '(the strings ', R2), sub_atom(R2, B, 1, 0, ')')
    ->  sub_atom(R2, 0, B, 1, R3)
    ;   dv_starts(R1, 'the strings ', R3)
    ), !,
    atom_concat('the text of ', R3, R4),
    dv_form(R4, J, Ts).
dv_form(R, json([kind-count, var-V, from-A, to-B, where-C]), [A, B, C]) :-
    dv_starts(R, 'the number of ', R1), !,
    dv_range_of(R1, V, A, B0),
    dv_find_top(B0, ' such that ', B1, C1),
    dv_range_bound(B1, B), dv_e(C1, C).
dv_form(R, json([kind-fold, var-V, from-A, to-B, start-S, op-Op, term-T]), [A, B, S, T]) :-
    member(P-Op-S0-Wrap, ['the sum of '-add-'0'-no, 'the product of '-mul-'1'-no,
                          'the list of '-add-'[]'-list, 'the text of '-add-'\'\''-no,
                          'the greatest of '-max-none-no, 'the least of '-min-none-no]),
    dv_starts(R, P, R1), !,
    dv_find_top(R1, ' for ', T0, R2),
    (   dv_find_top(R2, ', starting from ', R3, S1)
    ->  dv_e(S1, S)
    ;   S0 \== none, R3 = R2, S = S0
    ),
    dv_range_of(R3, V, A, B0), dv_range_bound(B0, B),
    dv_e(T0, T1),
    ( Wrap == list -> format(atom(T), '[~w]', [T1]) ; T = T1 ).
dv_form(R, json([kind-first, var-V, from-A, to-B, where-C, Else]), Texts) :-
    dv_starts(R, 'the least ', R1),
    \+ dv_starts(R1, 'of ', _), !,
    dv_range_of(R1, V, A, B0),
    dv_find_top(B0, ' such that ', B1, R2),
    dv_range_bound(B1, B),
    dv_find_top(R2, ', or ', C1, O0),
    dv_e(C1, C),
    (   dv_starts(O0, 'it raises ', O1),
        dv_find_top(O1, ' if there is none', K0, _)
    ->  dv_trim(K0, K), Else = otherwise_raise-K, Texts = [A, B, C]
    ;   dv_find_top(O0, ' if there is none', O1, _),
        dv_e(O1, O), Else = otherwise-O, Texts = [A, B, C, O]
    ).
%% Bonsai-style quantifier order: `for every v from A to B, C` (and for some),
%% with or without a leading `true when `.
dv_form(R, json([kind-Kind, var-V, from-A, to-B, where-C]), [A, B, C]) :-
    ( dv_starts(R, 'for every ', R1), Kind = all
    ; dv_starts(R, 'for some ', R1), Kind = any
    ; dv_starts(R, 'true when for every ', R1), Kind = all
    ; dv_starts(R, 'true when for some ', R1), Kind = any
    ), !,
    dv_find_top(R1, ' from ', V0, R2), dv_trim(V0, V), dv_is_name(V),
    dv_find_top(R2, ' to ', A0, R3),
    ( dv_find_top(R3, ', ', B0, C0) -> true
    ; dv_find_top(R3, ',', B0, C0) -> true
    ; dv_find_top(R3, ': ', B0, C0)
    ),
    dv_range_bound(A0, A), dv_range_bound(B0, B), dv_e(C0, C).
dv_form(R, json([kind-Kind, var-V, from-A, to-B, where-C]), [A, B, C]) :-
    dv_starts(R, 'true when ', R1),
    member(Q-Kind, [' for every '-all, ' for some '-any]),
    dv_find_top(R1, Q, C1, R2), !,
    dv_range_of(R2, V, A, B0),
    dv_range_bound(B0, B), dv_e(C1, C).
dv_form(R, json([kind-formula, value-E]), [C]) :-
    dv_starts(R, 'true when ', C0),
    \+ dv_find_top(C0, ' for every ', _, _),
    \+ dv_find_top(C0, ' for some ', _, _),
    dv_e(C0, C),
    format(atom(E), '(if ~w then (true) else (false))', [C]).
dv_form(R, json([kind-formula, value-E]), [C]) :-
    dv_starts(R, 'false when ', C0),
    \+ dv_find_top(C0, ' for every ', _, _),
    \+ dv_find_top(C0, ' for some ', _, _),
    dv_e(C0, C),
    format(atom(E), '(if ~w then (false) else (true))', [C]).
%% Python's `A if C else B'. The language's own `if C1 then A else if C2
%% then B else D' has an ` if ' in its middle too, and is a formula as it
%% stands (3.1.0: it was cut there and did not read).
dv_form(R, json([kind-formula, value-E]), [C, A, B]) :-
    \+ dv_starts(R, 'if ', _),
    dv_find_top(R, ' if ', A0, R1),
    dv_find_top(R1, ' else ', C0, B0),
    \+ dv_find_top(C0, ' then ', _, _),
    dv_e(C0, C), dv_e(A0, A), dv_e(B0, B),
    format(atom(E), '(if ~w then (~w) else (~w))', [C, A, B]).
dv_form(R, json([kind-formula, value-E]), [E]) :-
    \+ dv_find_top(R, ' when ', _, _),
    dv_e(R, E).

%% The cases of a definition, as texts: [Value-Condition], and the value
%% otherwise. The parts are joined by commas at the top level; a part that
%% begins `starting from ' or `or ' goes on the part before it (a fold's
%% start, the least's value if there is none). A case's condition is after
%% its LAST `when' at the top level, as a value may be `true when C for
%% every v ...'. `V when C else E' is one case; an `else' after a `then'
%% belongs to an if of the condition (3.1.0: `true when if C then A else B
%% for every v ...' was cut there and did not read).
dv_cases(R, [V-C], Else) :-
    dv_find_top(R, ' when ', _, _),
    \+ dv_find_top(R, ',', _, _),
    dv_find_top(R, ' else ', Right0, Else0),
    dv_find_top(Right0, ' when ', V0, C0),
    \+ dv_find_top(C0, ' then ', _, _),
    dv_trim(V0, V), dv_trim(C0, C), dv_trim(Else0, Else).
dv_cases(R, Cases, Else) :-
    dv_find_top(R, ' when ', _, _),
    dv_split_top(R, ',', Parts0),
    dv_join_parts(Parts0, Parts),
    append(Cases0, [Last0], Parts),
    Cases0 \== [],
    (   dv_starts(Last0, 'and ', L1) -> true ; L1 = Last0 ),
    (   dv_starts(L1, 'else ', E1)
    ->  dv_trim(E1, Else)
    ;   dv_find_top(L1, ' otherwise', E0, Tail), dv_trim(Tail, ''),
        dv_trim(E0, Else)
    ),
    maplist(dv_case_texts, Cases0, Cases).

dv_join_parts([], []).
dv_join_parts([P|Ps], Out) :-
    dv_join_parts(Ps, P, Out).

dv_join_parts([], P, [P]).
dv_join_parts([Q|Qs], P, Out) :-
    (   ( dv_starts(Q, 'starting from ', _) ; dv_starts(Q, 'or ', _) )
    ->  atomic_list_concat([P, ', ', Q], P1),
        dv_join_parts(Qs, P1, Out)
    ;   Out = [P|Out1],
        dv_join_parts(Qs, Q, Out1)
    ).

dv_case_texts(T0, V-C) :-
    dv_find_last_top(T0, ' when ', V0, C0),
    dv_trim(V0, V), dv_trim(C0, C).

%% A value that is in none of the forms but the formula.
dv_plain_value(V0) :-
    \+ ( dv_form(V0, json([kind-K|_]), _), K \== formula ).

dv_case_plain(V0-C0, V-C) :-
    dv_e(V0, V), dv_e(C0, C).

dv_case_form(V0-C0, json([when-C, computation-VJ]), [C|VTs]) :-
    dv_e(C0, C),
    (   dv_form(V0, VJ, VTs) -> true
    ;   dv_e(V0, V), VJ = json([kind-formula, value-V]), VTs = [V]
    ).

dv_cases_text([], Else, Else).
dv_cases_text([E-C|Cs], Else, T) :-
    dv_cases_text(Cs, Else, T1),
    format(atom(T), '(if ~w then (~w) else (~w))', [C, E, T1]).

%% `V from A to B': the variable, and the two ends' texts.
dv_range_of(R, V, A, B) :-
    dv_find_top(R, ' from ', V0, R1),
    dv_trim(V0, V),
    dv_is_name(V),
    dv_find_top(R1, ' to ', A0, B),
    dv_range_bound(A0, A).

%% `Start with x = E, y = E. While C, x becomes E, y becomes E. HEAD is E'
dv_iterate(Rest, Head, json([kind-iterate, state-States, while-C, update-Updates, result-Res]), Texts, Faults) :-
    (   dv_split_top(Rest, '. ', [S0, W0, R0])
    ->  dv_split_top(S0, ',', SPs),
        findall(json([name-X, start-E]), ( member(P, SPs), dv_assign(P, ' = ', X, E) ), States),
        length(SPs, NS), length(States, NS1),
        (   dv_starts(W0, 'while ', W1), dv_find_top(W1, ',', C0, U0)
        ->  dv_e(C0, C),
            ( dv_update_list(U0, UPs0) -> UPs = UPs0 ; UPs = [U0] ),
            findall(json([name-X, value-E]), ( member(P, UPs), dv_update_assign(P, X, E) ), Updates),
            length(UPs, NU), length(Updates, NU1)
        ;   C = '', Updates = [], NU = 1, NU1 = 0
        ),
        (   dv_find_top(R0, ' is ', H0, Res0), dv_same_head(H0, Head)
        ->  dv_e(Res0, Res), HF = []
        ;   format(atom(HF0), 'DEFINITION: its last sentence must be `~w is E\'', [Head]), HF = [HF0], Res = ''
        ),
        (   NS1 =:= NS, NS > 0
        ->  SF = []
        ;   findall(F, ( member(P, SPs), \+ dv_assign(P, ' = ', _, _), dv_trim(P, PT),
                         format(atom(F), 'DEFINITION: `~w\' is not `x = E\', a state x (a name of lower-case letters, digits and _, a letter first) and its start E; the states are joined by commas', [PT]) ),
                    SF0),
            ( SF0 == [] -> SF = ['DEFINITION: `Start with x = E, y = E\' names each state and its start, the states joined by commas'] ; SF = SF0 )
        ),
        (   C == ''
        ->  UF = ['DEFINITION: the second sentence must be `While C, x becomes E, y becomes E\', the condition and then each update, joined by commas']
        ;   NU1 =:= NU, dv_named_twice(Updates, Twice), Twice \== []
        ->  findall(F, ( member(X, Twice),
                         format(atom(F), 'DEFINITION: the state `~w\' gets two new values in one step; all the updates occur at the same time, so write one formula for it', [X]) ),
                    UF)
        ;   NU1 =:= NU
        ->  UF = []
        ;   UPs = [U1], dv_trim(U1, UT), dv_starts(UT, 'if ', _)
        ->  format(atom(UF0), 'DEFINITION: `~w\' does not say which updates its condition guards, or gives a state two new values; write one update for each state, the condition inside it, `x becomes (if C then A else x)\', joined by commas', [UT]),
            UF = [UF0]
        ;   findall(F, ( member(P, UPs), \+ dv_update_assign(P, _, _), dv_trim(P, PT),
                         format(atom(F), 'DEFINITION: `~w\' is not `x becomes E\', a state x (a name of lower-case letters, digits and _, a letter first) and its new value E; the updates are joined by commas', [PT]) ),
                    UF)
        ),
        append([SF, UF, HF], Faults),
        findall(T, ( member(json([_-_, _-T]), States) ; member(json([_-_, _-T]), Updates) ), Ts),
        append(Ts, [C, Res], Texts0),
        exclude(==(''), Texts0, Texts)
    ;   Faults = ['DEFINITION: an iteration is three sentences, `Start with ...\', `While ...\' and `HEAD is ...\''],
        States = [], C = '', Updates = [], Res = '', Texts = []
    ).

%% The states that the updates of one step name twice. All the updates
%% occur at the same time, so the second value is no later step (3.1.0:
%% two updates of one state were both kept).
dv_named_twice(Updates, Twice) :-
    dv_update_names(Updates, Xs),
    findall(X, ( append(_, [X|Rest], Xs), memberchk(X, Rest) ), Ys),
    sort(Ys, Twice).

%% Bonsai may write an update as `if C then x becomes A, y becomes B else
%% x becomes D, ...`; rewrite it into simultaneous updates with formula
%% conditionals `x becomes if C then A else D`, preserving states omitted in
%% one branch.
dv_update_list(U0, Items) :-
    dv_trim(U0, U1),
    (   dv_starts(U1, 'if ', R1)
    ->  (   dv_find_top(R1, ' then ', C0, Rest)
        ->  dv_conditional_update(C0, Rest, Items)
        ;   dv_find_top(R1, ', ', C0, Rest)
        ->  dv_bonsai_if_comma_update(C0, Rest, Items)
        ;   fail
        )
    ;   dv_update_items(U1, Items)
    ).

dv_update_items(T0, Items) :-
    dv_split_top(T0, ';', SemiParts),
    findall(P,
            ( member(S, SemiParts),
              dv_split_top(S, ',', Raw),
              member(R, Raw),
              dv_trim(R, P),
              P \== ''
            ), Items).

%% A `then` update chain, including Bonsai's nested `else if ... then ...`.
dv_conditional_update(C0, Rest, Items) :-
    dv_e(C0, C),
    dv_parse_cond_tail(C, Rest, Chain),
    dv_chain_names(Chain, Xs0),
    list_to_set(Xs0, Xs),
    findall(Item,
            ( member(X, Xs),
              dv_chain_value(Chain, X, V),
              format(atom(Item), '~w becomes ~w', [X, V])
            ), Items).

dv_parse_cond_tail(C, Rest, chain(C, TUs, ElsePart)) :-
    (   dv_find_top(Rest, ' else ', Then0, Else0)
    ->  dv_strip_update_edges(Then0, Then1),
        dv_update_assigns(Then1, TUs),
        dv_trim(Else0, E0),
        (   dv_starts(E0, 'if ', ER)
        ->  dv_parse_if_update(ER, ElsePart)
        ;   dv_strip_update_edges(E0, Else1),
            dv_update_assigns(Else1, EUs),
            ElsePart = updates(EUs)
        )
    ;   dv_strip_update_edges(Rest, Then1),
        dv_update_assigns(Then1, TUs),
        ElsePart = updates([])
    ).

dv_parse_if_update(R0, Chain) :-
    dv_find_top(R0, ' then ', C0, Rest),
    dv_e(C0, C),
    dv_parse_cond_tail(C, Rest, Chain).

dv_chain_names(updates(Us), Xs) :- !,
    dv_update_names(Us, Xs).
dv_chain_names(chain(_, TUs, Else), Xs) :-
    dv_update_names(TUs, TXs),
    dv_chain_names(Else, EXs),
    append(TXs, EXs, Xs0),
    list_to_set(Xs0, Xs).

dv_update_names(Us, Xs) :-
    findall(X, ( member(U, Us), U = json(P), memberchk(name-X, P) ), Xs).

dv_chain_value(updates(Us), X, V) :- !,
    dv_update_value(Us, X, V).
dv_chain_value(chain(C, TUs, Else), X, V) :-
    dv_update_value(TUs, X, A),
    dv_chain_value(Else, X, B),
    (   A == B
    ->  V = A
    ;   format(atom(V), '(if ~w then (~w) else (~w))', [C, A, B])
    ).

%% Bonsai also writes `if C, x becomes A, else x becomes B, y becomes D`
%% (comma instead of `then`, and sometimes `, else`). In this comma form the
%% condition guards the updates before the `else`, the first one after it,
%% and a later one whose state the first part names too; an update after
%% those runs every step (`..., else c becomes c, i becomes i + 1'), and of
%% those there is one at most: of two nobody can say which one the `else'
%% guards. Each
%% guarded state keeps its value on the side that does not name it: `if C, x
%% becomes 1, else y becomes 7' is two states (through 3.0.0's bugyguard the
%% 7 went to x). With no `else` one guarded update and one that runs every
%% step are read; with three updates nobody can say which ones the condition
%% guards, and the text is refused.
dv_bonsai_if_comma_update(C0, Rest, Items) :-
    dv_e(C0, C),
    (   dv_find_top(Rest, ' else ', Then0, Else0)
    ->  dv_strip_update_edges(Then0, Then1),
        dv_strip_update_edges(Else0, Else1),
        dv_update_assigns(Then1, TUs), TUs \== [],
        dv_update_assigns(Else1, [E1|EMore]),
        dv_update_names(TUs, TXs),
        dv_update_names([E1], [EX]),
        include(dv_update_names_one([EX|TXs]), EMore, EGuarded),
        exclude(dv_update_names_one([EX|TXs]), EMore, EFree),
        EFree \= [_, _|_],
        append(TXs, [EX], Xs0), list_to_set(Xs0, Xs),
        findall(Item,
                ( member(X, Xs),
                  dv_update_value(TUs, X, A),
                  dv_update_value([E1|EGuarded], X, B),
                  (   A == B -> format(atom(Item), '~w becomes ~w', [X, A])
                  ;   format(atom(Item), '~w becomes if ~w then ~w else ~w', [X, C, A, B])
                  ) ),
                Items0),
        findall(Item, ( member(json(U), EFree), memberchk(name-X, U), memberchk(value-V, U),
                        format(atom(Item), '~w becomes ~w', [X, V]) ), Items1),
        append(Items0, Items1, Items)
    ;   dv_update_items(Rest, Ups),
        Ups = [First|More],
        More \= [_, _|_],
        dv_update_assign(First, X, E), !,
        format(atom(Item), '~w becomes if ~w then ~w else ~w', [X, C, E, X]),
        Items = [Item|More]
    ).

dv_update_names_one(Xs, json(P)) :- memberchk(name-X, P), memberchk(X, Xs).

dv_strip_update_edges(T0, T) :-
    dv_trim(T0, T1),
    (   dv_starts(T1, ', ', R0) -> R = R0
    ;   dv_starts(T1, ',', R0) -> R = R0
    ;   dv_starts(T1, '; ', R0) -> R = R0
    ;   dv_starts(T1, ';', R0) -> R = R0
    ;   R = T1
    ),
    dv_trim(R, R1),
    atom_length(R1, N),
    (   N > 0,
        N1 is N - 1,
        sub_atom(R1, N1, 1, _, Edge),
        ( Edge == ',' ; Edge == ';' ),
        sub_atom(R1, 0, N1, _, R2),
        dv_trim(R2, T)
    ;   T = R1
    ).

dv_update_assigns('', []) :- !.
dv_update_assigns(T0, Us) :-
    dv_update_items(T0, Ps),
    findall(json([name-X, value-E]),
            ( member(P, Ps), dv_update_assign(P, X, E) ), Us),
    length(Ps, N), length(Us, N),
    %% all the updates occur at once: a state with two new values in one
    %% branch is a fault, not a choice (3.1.0: the second was dropped)
    findall(X, member(json([name-X|_]), Us), Xs),
    list_to_set(Xs, Xs1), length(Xs1, N).

dv_update_assign(P, X, E) :-
    ( dv_assign(P, ' becomes ', X, E) -> true
    ; dv_assign(P, ' = ', X, E)
    ).

dv_update_for(Us, X, V) :-
    member(U, Us), U = json(P),
    memberchk(name-X, P), memberchk(value-V, P).

dv_update_value(Us, X, V) :-
    ( dv_update_for(Us, X, V0) -> V = V0 ; V = X ).

dv_assign(P0, Sep, X, E) :-
    dv_trim(P0, P1),
    (   dv_starts(P1, 'and ', P) -> true ; P = P1 ),
    dv_find_top(P, Sep, X0, E0),
    dv_trim(X0, X),
    dv_is_name(X),
    dv_e(E0, E).

%% A model writes Python's `/` for the int division of an iteration's
%% state (`m becomes m / 2'); the formula language's `/` gives a float, so
%% for an int state that is a type fault, and it can mean `quot` alone. It
%% is read so ONLY THERE (3.1.0): the state's start is an int, the division
%% is the update's value or a term of it -- no condition's, no argument's
%% -- and neither side is a float. Through 3.0.0's bugyguard every `/` of an
%% iteration was made `quot`, and Newton's `g becomes (g + x / g) / 2.0',
%% a right definition over floats, was read as another one.
dv_int_divisions(sig(_, Ps, _), json(Fs0), json(Fs)) :-
    memberchk(state-States, Fs0),
    append(Pre, [update-Us0|Post], Fs0), !,
    findall(P-T, member(P-T, Ps), Env0),
    dv_state_kinds(States, Env0, Env),
    maplist(dv_int_division(Env), Us0, Us),
    append(Pre, [update-Us|Post], Fs).
dv_int_divisions(_, Comp, Comp).

dv_state_kinds([], Env, Env).
dv_state_kinds([json(SF)|Ss], Env0, Env) :-
    (   memberchk(name-N, SF), memberchk(start-F, SF),
        catch(plan_formula(F, ok(A)), _, fail)
    ->  dv_ast_kind(A, Env0, K),
        exclude(dv_kind_of(N), Env0, Env1),
        dv_state_kinds(Ss, [N-K|Env1], Env)
    ;   dv_state_kinds(Ss, Env0, Env)
    ).

dv_kind_of(N, N-_).

dv_int_division(Env, json(UF0), json(UF)) :-
    (   memberchk(name-N, UF0), memberchk(N-int, Env),
        append(Pre, [value-F0|Post], UF0),
        catch(plan_formula(F0, ok(A0)), _, fail),
        dv_div_quot(A0, Env, A),
        A \== A0
    ->  (   dv_has_div(A) -> plan_said(A, F) ; dv_bonsai_quot(F0, F) ),
        append(Pre, [value-F|Post], UF)
    ;   UF = UF0
    ).

%% the kind of a formula's value: int, float, or other (not known here)
dv_ast_kind(num(K, _), _, K) :- !.
dv_ast_kind(name(N), Env, K) :- !,
    ( memberchk(N-T, Env), memberchk(T, [int, float]) -> K = T ; K = other ).
dv_ast_kind(un(neg, A), Env, K) :- !, dv_ast_kind(A, Env, K).
dv_ast_kind(bin(div, _, _), _, float) :- !.
dv_ast_kind(bin(Op, _, _), _, int) :- memberchk(Op, [quot, rem, mod]), !.
dv_ast_kind(bin(Op, A, B), Env, K) :- memberchk(Op, [add, sub, mul]), !,
    dv_ast_kind(A, Env, KA), dv_ast_kind(B, Env, KB), dv_kind_join(KA, KB, K).
dv_ast_kind(cond(_, A, B), Env, K) :- !,
    dv_ast_kind(A, Env, KA), dv_ast_kind(B, Env, KB), dv_kind_join(KA, KB, K).
dv_ast_kind(call(abs, [A]), Env, K) :- !, dv_ast_kind(A, Env, K).
dv_ast_kind(call(float, _), _, float) :- !.
dv_ast_kind(call(F, _), _, int) :- memberchk(F, [trunc, len, code, int]), !.
dv_ast_kind(_, _, other).

dv_kind_join(KA, KB, K) :-
    (   ( KA == float ; KB == float ) -> K = float
    ;   KA == int, KB == int -> K = int
    ;   K = other
    ).

%% `/` made quot where it is the value, or a term of it
dv_div_quot(bin(div, A0, B0), Env, E) :- !,
    dv_div_quot(A0, Env, A), dv_div_quot(B0, Env, B),
    dv_ast_kind(A, Env, KA), dv_ast_kind(B, Env, KB),
    (   KA \== float, KB \== float -> E = bin(quot, A, B) ; E = bin(div, A0, B0) ).
dv_div_quot(bin(Op, A0, B0), Env, bin(Op, A, B)) :- memberchk(Op, [add, sub, mul, quot, rem, mod]), !,
    dv_div_quot(A0, Env, A), dv_div_quot(B0, Env, B).
dv_div_quot(un(neg, A0), Env, un(neg, A)) :- !, dv_div_quot(A0, Env, A).
dv_div_quot(cond(C, A0, B0), Env, cond(C, A, B)) :- !,
    dv_div_quot(A0, Env, A), dv_div_quot(B0, Env, B).
dv_div_quot(call(abs, [A0]), Env, call(abs, [A])) :- !, dv_div_quot(A0, Env, A).
dv_div_quot(E, _, E).

dv_has_div(E) :- compound(E), ( E = bin(div, _, _) -> true ; E =.. [_|As], member(A, As), dv_has_div(A) ), !.

%% each `/` outside the strings made ` quot `, the rest as it stands
dv_bonsai_quot(T0, T) :-
    atom_codes(T0, Cs0),
    dv_quot_codes(Cs0, none, 0'x, Cs),
    atom_codes(T, Cs).

dv_quot_codes([], _, _, []).
dv_quot_codes([C|Cs], none, _, [C|Out]) :-
    memberchk(C, [0'', 0'"]), !,
    dv_quot_codes(Cs, C, C, Out).
dv_quot_codes([0'/|Cs], none, Last, Out) :- !,
    ( Last =:= 32 -> Out = Out1 ; Out = [32|Out1] ),
    append(`quot`, Out2, Out1),
    ( Cs = [32|_] -> Out2 = Out3 ; Out2 = [32|Out3] ),
    dv_quot_codes(Cs, none, 32, Out3).
dv_quot_codes([0'\\, D|Cs], Q, _, [0'\\, D|Out]) :- Q \== none, !,
    dv_quot_codes(Cs, Q, D, Out).
dv_quot_codes([C|Cs], Q0, _, [C|Out]) :-
    ( C == Q0 -> Q = none ; Q = Q0 ),
    dv_quot_codes(Cs, Q, C, Out).

%% A formula's text: trimmed, and English rewritten as the formula
%% language's signs (outside the strings).
dv_e(T0, T) :-
    dv_trim(T0, T1),
    dv_bonsai_phrase(T1, T2),
    dv_english(T2, T3),
    pls_normalize_formula(T3, T4),      % before the chain: `! n == 1 or 2' is a `not'
    dv_bonsai_chain(T4, T5),
    dv_bonsai_code_alias(T5, T).

%% Bonsai often writes predicate phrases instead of operators: `n is
%% even`, `n is not odd`, also as a part of a longer formula (`n > 3 and n
%% is even', `if n is even then ...'). The phrase's subject is the operand
%% before `is`, back to the nearest and, or, not, if, then, else, comma,
%% comparison or open bracket.
dv_bonsai_phrase(T0, T) :-
    (   dv_phrase_tokens(T0, Ts0),
        dv_even_tokens(Ts0, [], Ts), Ts \== Ts0
    ->  (   append(Sub, [name(is), name(W)], Ts0), memberchk(W, [even, odd]),
            \+ ( member(B, Sub), dv_phrase_edge(B) ),
            dv_find_top(T0, ' is ', X, _)
        ->  dv_trim(X, XA),
            ( W == even -> Op = '==' ; Op = '!=' ),
            format(atom(T), 'rem(~w, 2) ~w 0', [XA, Op])
        ;   maplist(pls_tok_text, Ts, As),
            atomic_list_concat(As, ' ', T)
        )
    ;   T = T0
    ).

dv_phrase_tokens(T, Ts) :-
    sub_atom(T, _, _, _, ' is '),
    ( sub_atom(T, _, _, _, ' even') ; sub_atom(T, _, _, _, ' odd') ), !,
    catch(( atom_codes(T, Cs), pls_tokens(Cs, Ts) ), _, fail).

%% Acc the tokens before, the last first
dv_even_tokens([], Acc, Ts) :- reverse(Acc, Ts).
dv_even_tokens([name(is)|Rest0], Acc, Ts) :-
    (   Rest0 = [kw(not), name(W)|Rest] -> Neg = yes ; Rest0 = [name(W)|Rest], Neg = no ),
    memberchk(W, [even, odd]),
    dv_phrase_subject(Acc, 0, Sub, Acc1), Sub \== [], !,
    ( ( W == even, Neg == no ; W == odd, Neg == yes ) -> Op = op('==') ; Op = op('!=') ),
    append([kw(rem), op('(')|Sub], [op(','), num(int, 2), op(')'), Op, num(int, 0)], New),
    reverse(New, RNew), append(RNew, Acc1, Acc2),
    dv_even_tokens(Rest, Acc2, Ts).
dv_even_tokens([Tok|Rest], Acc, Ts) :- dv_even_tokens(Rest, [Tok|Acc], Ts).

%% the operand that ends the tokens before (the last first), and the rest
dv_phrase_subject(Acc, D, Sub, Rest) :- dv_phrase_back(Acc, D, [], Sub, Rest).
dv_phrase_back([], _, Sub, Sub, []).
dv_phrase_back([T|Ts], D, Sub0, Sub, Rest) :-
    (   memberchk(T, [op(')'), op(']')]) -> D1 is D + 1, dv_phrase_back(Ts, D1, [T|Sub0], Sub, Rest)
    ;   memberchk(T, [op('('), op('[')]), D > 0 -> D1 is D - 1, dv_phrase_back(Ts, D1, [T|Sub0], Sub, Rest)
    ;   D =:= 0, ( memberchk(T, [op('('), op('['), op(',')]) ; dv_phrase_edge(T) ) -> Sub = Sub0, Rest = [T|Ts]
    ;   dv_phrase_back(Ts, D, [T|Sub0], Sub, Rest)
    ).

dv_phrase_edge(kw(W)) :- memberchk(W, [and, or, not, if, then, else]).
dv_phrase_edge(op(W)) :- memberchk(W, ['==', '!=', '<', '<=', '>', '>=', '=', '&&', '||', '!']).

%% Bonsai chains equality alternatives: `char(s, i) is 'a' or 'e' or 'u'`
%% becomes `(char(s, i) == 'a') or (char(s, i) == 'e') or ...`.
dv_bonsai_chain(T0, T) :-
    (   dv_find_top(T0, ' == ', A0, R0),
        dv_trim(A0, A),
        %% `not n == 1 or 2' is no chain: made one, it held for each n
        \+ dv_starts(A, 'not ', _), \+ dv_find_top(A, ' not ', _, _),
        dv_split_top(R0, ' or ', Ps),
        Ps = [_,_|_],
        maplist(dv_bonsai_literal, Ps)
    ->  findall(Side,
                ( member(P, Ps), dv_trim(P, PT),
                  format(atom(Side), '(~w == ~w)', [A, PT]) ),
                Sides),
        atomic_list_concat(Sides, ' or ', T)
    ;   T = T0
    ).

dv_bonsai_literal(P) :-
    dv_trim(P, PT),
    catch(plan_formula(PT, ok(AST)), _, fail),
    ( AST = str(_) -> true
    ; AST = num(_, _) -> true
    ; fail
    ).

%% Bonsai writes `char(s, i)` for the standard formula's `code(s, i)`
%% (the standard `char` takes one code point). The two-argument call is
%% otherwise a type error, so rewrite it safely at the token level.
dv_bonsai_code_alias(T0, T) :-
    (   catch(( atom_codes(T0, Cs),
                pls_tokens(Cs, Ts0),
                dv_alias_tokens(Ts0, Ts),
                (   Ts == Ts0
                ->  T = T0
                ;   maplist(pls_tok_text, Ts, As),
                    atomic_list_concat(As, ' ', T)
                ) ), _, fail)
    ->  true
    ;   T = T0
    ).

dv_alias_tokens([], []).
dv_alias_tokens([name(char), op('(')|Rest], Out) :- !,
    dv_take_group(Rest, 0, Inner, After),
    (   dv_top_commas(Inner, 1)
    ->  %% beside a number it is the code, in any other place the character
        (   After = [op(O), num(_, _)|_], memberchk(O, ['==', '!=', '<', '<=', '>', '>=', '-', '+'])
        ->  append([name(code), op('(')|Inner], [op(')')], Mid)
        ;   append([name(char), op('('), name(code), op('(')|Inner], [op(')'), op(')')], Mid)
        ),
        dv_alias_tokens(After, After1),
        append(Mid, After1, Out)
    ;   dv_alias_tokens(Rest, RestOut),
        Out = [name(char), op('(')|RestOut]
    ).
dv_alias_tokens([Tok|Rest], [Tok|Out]) :-
    dv_alias_tokens(Rest, Out).

dv_take_group([op(')')|Rest], 0, [], Rest) :- !.
dv_take_group([op('(')|Rest], D, [op('(')|Inner], After) :- !,
    D1 is D + 1, dv_take_group(Rest, D1, Inner, After).
dv_take_group([op(')')|Rest], D, [op(')')|Inner], After) :- D > 0, !,
    D1 is D - 1, dv_take_group(Rest, D1, Inner, After).
dv_take_group([Tok|Rest], D, [Tok|Inner], After) :-
    dv_take_group(Rest, D, Inner, After).

dv_top_commas(Ts, N) :-
    dv_top_commas_(Ts, 0, 0, N).
dv_top_commas_([], _, N, N).
dv_top_commas_([op('(')|Ts], D, N, N1) :- !,
    D1 is D + 1, dv_top_commas_(Ts, D1, N, N1).
dv_top_commas_([op(')')|Ts], D, N, N1) :- D > 0, !,
    D1 is D - 1, dv_top_commas_(Ts, D1, N, N1).
dv_top_commas_([op('[')|Ts], D, N, N1) :- !,
    D1 is D + 1, dv_top_commas_(Ts, D1, N, N1).
dv_top_commas_([op(']')|Ts], D, N, N1) :- D > 0, !,
    D1 is D - 1, dv_top_commas_(Ts, D1, N, N1).
dv_top_commas_([op(',')|Ts], 0, N, N1) :- !,
    N2 is N + 1, dv_top_commas_(Ts, 0, N2, N1).
dv_top_commas_([_|Ts], D, N, N1) :-
    dv_top_commas_(Ts, D, N, N1).

dv_english(T0, T) :-
    foldl(dv_rewrite,
          [' is greater than or equal to '-' >= ', ' is less than or equal to '-' <= ',
           ' is at least '-' >= ', ' is at most '-' <= ', ' is greater than '-' > ',
           ' is less than '-' < ', ' is not equal to '-' != ', ' is equal to '-' == ',
           ' equals '-' == ', ' is not '-' != ', ' is '-' == ',
           ' plus '-' + ', ' minus '-' - ', ' times '-' * '],
          T0, T).

dv_rewrite(From-To, T0, T) :-
    (   sub_atom(T0, B, L, _, From),
        sub_atom(T0, 0, B, _, Pre),
        dv_quotes_closed(Pre)
    ->  B2 is B + L, sub_atom(T0, B2, _, 0, Post),
        dv_rewrite(From-To, Post, Post1),
        atomic_list_concat([Pre, To, Post1], T)
    ;   T = T0
    ).

dv_formula_fault(T, F) :-
    plan_formula(T, R),
    R = error(M),
    (   dv_form_inside(T)
    ->  Hint = '; a count or a fold inside a formula is written in parentheses, `(the number of v from A to B such that C)\', and then it is a concept of its own'
    ;   Hint = ''
    ),
    format(atom(F), 'DEFINITION: the formula `~w\' does not read: ~w~w', [T, M, Hint]).

%% A form's words in a formula (since 2.24.2): a count or a fold written
%% in it with no parentheses. Since 2.24.3 at the formula's start too: an
%% iteration's part that is a form the wrap did not take (it reads a
%% state), which in parentheses is a helper.
dv_form_inside(T) :-
    member(P, ['the number of ', 'the sum of ', 'the product of ', 'the list of ',
               'the text of ', 'the greatest of ', 'the least of ']),
    sub_atom(T, _, _, _, P),
    !.

%% The calls a formula makes of a name that is no call of the formula
%% language: Name/Arity.
dv_calls(T, N/A) :-
    plan_formula(T, ok(AST)),
    dv_ast_call(AST, N, As),
    \+ dv_builtin(N),
    length(As, A).

dv_ast_call(call(N, As), N, As).
dv_ast_call(T, N, As) :-
    compound(T),
    T =.. [_|Args],
    member(X, Args),
    dv_ast_call(X, N, As).

dv_builtin(N) :-
    memberchk(N, [len, get, set, insert, append, remove, sublist, abs, float, trunc,
                  code, substring, char, str, int, mod]).

%% `p is from A to B.', `p is at least A.', `p is at most B.' Of a list's
%% elements (3.2.0): `xs[i] is from A to B.', `rows[i][j] is ...', `each
%% element of xs is ...'; the range is then item(xs)'s, item(item(rows))'s.
%% A RANGE line may hold several `P is from A to B.' ranges separated by
%% `. `; split it into those segments before reading each one.
dv_range_segments(T0, Segs) :-
    atom_codes(T0, Cs),
    dv_split_range_codes(Cs, 0, none, [], Raw),
    findall(Seg,
            ( member(R, Raw),
              atom_codes(S0, R),
              dv_trim(S0, Seg),
              Seg \== ''
            ),
            Segs).

%% cut at a point or a comma before white space, outside brackets (D deep)
%% and quotes (Q)
dv_split_range_codes([], _, _, Acc, [Part]) :- !,
    reverse(Acc, Part).
dv_split_range_codes([C, E|Cs], 0, none, Acc, [Part|Rest]) :-
    memberchk(C, [0'., 0',]),
    memberchk(E, [32, 9, 10, 13]), !,
    reverse(Acc, Part),
    dv_split_range_codes(Cs, 0, none, [], Rest).
dv_split_range_codes([C|Cs], D, Q, Acc, Out) :-
    (   Q \== none -> D1 = D, ( C == Q -> Q1 = none ; Q1 = Q )
    ;   memberchk(C, [0'', 0'"]) -> D1 = D, Q1 = C
    ;   memberchk(C, [0'[, 0'(]) -> D1 is D + 1, Q1 = none
    ;   memberchk(C, [0'], 0')]) -> D1 is max(0, D - 1), Q1 = none
    ;   D1 = D, Q1 = none
    ),
    dv_split_range_codes(Cs, D1, Q1, [C|Acc], Out).

dv_range(T0, Ps, R) :-
    dv_strip_dot(T0, T),
    (   ( dv_find_top(T, ' is ', P0, R0) -> true ; dv_find_top(T, ' are ', P0, R0) ),
        dv_trim(P0, P1),
        dv_range_place(P1, Ps, P, PT)
    ->  (   dv_starts(R0, 'from ', R1), dv_find_top(R1, ' to ', A0, B0),
            dv_bound(PT, A0, A), dv_bound(PT, B0, B)
        ->  R = range(P, A, B)
        ;   dv_starts(R0, 'at least ', A0), dv_number(A0, A)
        ->  R = range(P, A, any)
        ;   dv_starts(R0, 'at most ', B0), dv_number(B0, B)
        ->  R = range(P, any, B)
        ;   format(atom(R), 'RANGE: `~w\' is not `P is from A to B.\' with two numbers', [T0])
        )
    ;   format(atom(R), 'RANGE: `~w\' does not name a parameter', [T0])
    ).

dv_range_place(P, Ps, P, T) :- memberchk(P-T, Ps), !.
%% `rows[i][0]': one column, and no word about the others: read, and held to nothing
dv_range_place(P0, Ps, one(Q), T) :-
    sub_atom(P0, _, 1, 0, ']'), dv_find_last_open(P0, P1), atom_length(P1, L1), L2 is L1 + 1, sub_atom(P0, L2, _, 1, Ix), atom_number(Ix, _), !,
    dv_trim(P1, P3), dv_range_place(P3, Ps, Q, QT), dv_element_type(QT, T).
dv_range_place(P0, Ps, item(Q), T) :-
    (   member(W, ['each element of ', 'every element of ', 'an element of ', 'the elements of ', 'elements of ']), dv_starts(P0, W, P1) -> true
    ;   sub_atom(P0, _, 1, 0, ']'), dv_find_last_open(P0, P1)
    ;   dv_starts(P0, 'get(', P2), dv_find_top(P2, ',', P1, _)
    ),
    dv_trim(P1, P3),
    dv_range_place(P3, Ps, Q, QT),
    dv_element_type(QT, T).

%% the text before the last `['
dv_find_last_open(T, Before) :-
    findall(B, sub_atom(T, B, 1, _, '['), Bs), last(Bs, B), sub_atom(T, 0, B, _, Before).

dv_element_type(T0, T) :- atom(T0), atom_concat('list(', T1, T0), atom_concat(T, ')', T1).

%% Bonsai may give a string/list literal as a RANGE endpoint; its length is
%% the range bound the length-based range language means. For a string or a
%% list alone: the "100" of an int is no length.
dv_bound(_, A0, A) :- dv_number(A0, A), !.
dv_bound(PT, A0, A) :-
    \+ memberchk(PT, [int, float, bool]),
    dv_e(A0, E), plan_formula(E, ok(AST)),
    dv_bound_ast(AST, A).
dv_bound_ast(str(S), A) :- !, string_codes(S, Cs), length(Cs, A).
dv_bound_ast(lst(L), A) :- is_list(L), length(L, A).

%% A range bound is an int; Bonsai writes Python's `/` for an integer
%% quotient, e.g. `len(s) / 2`: each top-level `/' is made quot of the
%% factors on its left and of the one on its right, as `/' binds (3.1.0:
%% `rows / 2 * cols' was read as quot(rows, 2 * cols)).
dv_range_bound(T0, T) :-
    dv_trim(T0, T1),
    (   dv_find_top(T1, ' / ', A0, B0),
        dv_last_factors(A0, Pre, A1),
        dv_first_factor(B0, B1, Post)
    ->  format(atom(T2), '~wquot(~w, ~w)~w', [Pre, A1, B1, Post]),
        dv_range_bound(T2, T)
    ;   dv_e(T1, T)
    ).

%% The factors before a `/' (from the last top-level + or -), and the one
%% after it (up to the next top-level sign).
dv_last_factors(T, Pre, F) :-
    findall(E, ( dv_sign_at(T, [' + ', ' - '], B, L), E is B + L ), Es),
    (   Es == []
    ->  Pre = '', F = T
    ;   max_list(Es, E), sub_atom(T, 0, E, _, Pre), sub_atom(T, E, _, 0, F)
    ).
dv_first_factor(T, F, Post) :-
    findall(B, dv_sign_at(T, [' + ', ' - ', ' * ', ' / ', ' quot ', ' rem ', ' mod ', ' % '], B, _), Bs),
    (   Bs == []
    ->  F = T, Post = ''
    ;   min_list(Bs, B), sub_atom(T, 0, B, _, F), sub_atom(T, B, _, 0, Post)
    ).

dv_sign_at(T, Signs, B, L) :-
    member(S, Signs),
    sub_atom(T, B, L, _, S),
    sub_atom(T, 0, B, _, P), dv_top(P).

%% A text with each run of white space made one space, and none at its
%% ends. What stands in quotes on one line is kept as it is (3.1.0: the two
%% spaces of a fact's "a  b" were made one). A quote that is not closed, as
%% in `it's', is a character like another.
dv_trim(T0, T) :-
    atom_codes(T0, Cs0),
    dv_trim_codes(Cs0, start, Cs),
    atom_codes(T, Cs).

dv_trim_codes([], _, []).
dv_trim_codes([C|Cs], St, Out) :-
    (   code_type(C, space)
    ->  ( St == text -> St1 = gap ; St1 = St ),
        dv_trim_codes(Cs, St1, Out)
    ;   ( St == gap -> Out = [32, C|Out1] ; Out = [C|Out1] ),
        (   ( C =:= 39 ; C =:= 34 ), dv_trim_quoted(Cs, C, Out1, Out2, Cs1)
        ->  dv_trim_codes(Cs1, text, Out2)
        ;   dv_trim_codes(Cs, text, Out1)
        )
    ).

dv_trim_quoted([C|Cs], Q, [C|Out], Out1, Rest) :-
    C =\= 10,
    (   C =:= Q
    ->  Out1 = Out, Rest = Cs
    ;   C =:= 92, Cs = [D|Cs1]
    ->  Out = [D|Out2], dv_trim_quoted(Cs1, Q, Out2, Out1, Rest)
    ;   dv_trim_quoted(Cs, Q, Out, Out1, Rest)
    ).

dv_number(T0, N) :-
    dv_trim(T0, T),
    atom_number(T, N).

%% `it raises NAME when C.' (or `HEAD raises NAME when C.')
dv_refuses(T0, R) :-
    dv_strip_dot(T0, T),
    (   dv_find_top(T, 'raises ', _, R1),
        dv_find_top(R1, ' when ', K0, C0),
        dv_trim(K0, K),
        dv_is_name(K)
    ->  dv_e(C0, C),
        (   dv_formula_fault(C, F) -> R = F ; R = refuses(K, C) )
    ;   format(atom(R), 'REFUSES: `~w\' is not `it raises NAME when CONDITION.\'', [T0])
    ).

%% `name(args) is VALUE.' or `name(args) raises NAME.', the arguments and
%% the value as JSON.
dv_fact(T0, Concept, Fact) :-
    dv_strip_dot(T0, T),
    (   sub_atom(T, B, 1, _, '('),
        sub_atom(T, 0, B, _, N0),
        dv_trim(N0, N),
        B1 is B + 1, sub_atom(T, B1, _, 0, R0),
        dv_find_top(R0, ')', As0, R1)
    ->  (   N \== Concept
        ->  Fact = other
        ;   format(atom(AT), '[~w]', [As0]),
            catch(lv_loose_parse(AT, As), _, fail),
            is_list(As)
        ->  dv_trim(R1, R2),
            (   dv_starts(R2, 'is ', V0), catch(lv_loose_parse(V0, V), _, fail)
            ->  Fact = fact(N, As, value(V))
            ;   dv_starts(R2, 'raises ', K0), dv_trim(K0, K), dv_is_name(K)
            ->  Fact = fact(N, As, raised(K))
            ;   format(atom(Fact), 'FACT: `~w\': after the arguments, `is VALUE\' (a JSON value) or `raises NAME\'', [T0])
            )
        ;   format(atom(Fact), 'FACT: `~w\': the arguments are JSON values (a string in double quotes, a list in square brackets)', [T0])
        )
    ;   format(atom(Fact), 'FACT: `~w\' is not `name(arguments) is VALUE.\'', [T0])
    ).

%% ---- top-level text -----------------------------------------------------------------
%%
%% A place is TOP-LEVEL where the text before it has its brackets closed
%% and its strings ended.

dv_find_top(T, P, Before, After) :-
    sub_atom(T, B, L, _, P),
    sub_atom(T, 0, B, _, Before),
    dv_top(Before),
    !,
    B2 is B + L,
    sub_atom(T, B2, _, 0, After).

dv_find_last_top(T, P, Before, After) :-
    findall(B, ( sub_atom(T, B, _, _, P), sub_atom(T, 0, B, _, Pre), dv_top(Pre) ), Bs),
    last(Bs, B),
    atom_length(P, L),
    sub_atom(T, 0, B, _, Before),
    B2 is B + L,
    sub_atom(T, B2, _, 0, After).

dv_split_top(T, Sep, [P|Ps]) :-
    (   dv_find_top(T, Sep, P0, A)
    ->  dv_trim(P0, P),
        dv_split_top(A, Sep, Ps)
    ;   dv_trim(T, P),
        Ps = []
    ).

dv_top(T) :-
    atom_codes(T, Cs),
    dv_scan(Cs, 0, none).

dv_scan([], 0, none).
dv_scan([C|Cs], D, Q) :-
    (   Q \== none
    ->  (   C =:= 92, Cs = [_|Cs1] -> dv_scan(Cs1, D, Q)
        ;   C =:= Q -> dv_scan(Cs, D, none)
        ;   dv_scan(Cs, D, Q)
        )
    ;   ( C =:= 39 ; C =:= 34 )
    ->  dv_scan(Cs, D, C)
    ;   memberchk(C, [40, 91, 123])
    ->  D1 is D + 1, dv_scan(Cs, D1, Q)
    ;   memberchk(C, [41, 93, 125])
    ->  D > 0, D1 is D - 1, dv_scan(Cs, D1, Q)
    ;   dv_scan(Cs, D, Q)
    ).

dv_quotes_closed(T) :-
    atom_codes(T, Cs),
    dv_qscan(Cs, none).

dv_qscan([], none).
dv_qscan([C|Cs], Q) :-
    (   Q \== none
    ->  (   C =:= 92, Cs = [_|Cs1] -> dv_qscan(Cs1, Q)
        ;   C =:= Q -> dv_qscan(Cs, none)
        ;   dv_qscan(Cs, Q)
        )
    ;   ( C =:= 39 ; C =:= 34 ) -> dv_qscan(Cs, C)
    ;   dv_qscan(Cs, Q)
    ).

%% ---- the system prompt --------------------------------------------------------------
%%
%% NO EXAMPLE OF THESE PROMPTS IS A TASK that the tool is measured on, by its
%% name or by what it computes (3.1.0): not of coding/workflow/suites/
%% evm_tasks.json, not of coding/plan/tasks.pl. A model that copies an example
%% must pass no task (test/bugyguard/campaign.pl asks the bank's own tests).

derive_prompt(System) :-
    findall(Ls, dv_prompt_lines(_, Ls), Lss),
    append(Lss, Lines),
    atomic_list_concat(Lines, '\n', System).

%% A short, focused repair prompt: the model corrects one concept from its
%% last answer and the localized faults, without the full derivation guide.
derive_focus_prompt(System) :-
    atomic_list_concat([
'You correct the definitions and facts of the concepts that the question names, in Bugyguard\'s formula language. Reply ONLY with tagged lines; for each concept: SIGNATURE: name(param: TYPE, ...) -> TYPE (if needed), exactly one DEFINITION:, RANGE:, REFUSES:, and FACT: lines. Where the question names several concepts, or a definition calls a new one, write a line CONCEPT: name before the lines of each. Keep facts/ranges/refusals unless a fault says they are wrong. Never write code or prose.',
'',
'DEFINITION forms:',
'H is E.',
'H is E1 when C1, E2 when C2, and E3 otherwise.',
'H is the number of v from A to B such that C.',
'H is the sum of E for v from A to B. Also the product/list/text of; the greatest/least of E for v from A to B, starting from S. (the comma before `starting from\' is needed; a sum can have it too)',
'H is the least v from A to B such that C, or E if there is none.',
'H is true when C for every v from A to B. (or for some)',
'Start with x = E1, y = E2. While C, x becomes E3, y becomes E4. H is E5.',
'',
'FORMULAS: numbers, strings in single quotes, lists in [ ], names, + - * / quot rem, == != < <= > >=, and or not, parentheses, abs float trunc len code(s,i) substring(s,i,j) char(n) str int, xs[i] get set insert append remove sublist. / is a float; quot and rem take ints. Write if C then A else B, never A if C else B. Never // % = && || ! ** or min/max.',
'STRINGS/LISTS: use code(s,i) for a character code, substring(s,i,j), len(s), res + [x] for appending. Never write s[i], in, one of, append(x) to res, for all, ord, floor, sqrt.',
'ITERATION is EXACTLY three sentences: ONE Start with x = E, y = E.; ONE While C, x becomes E, y becomes E.; ONE HEAD is E. Every update is `state becomes formula`; put if/else inside the formula. Never return or write prose inside an update. Every state in an update must be declared in Start. Every control state of the While must change on every path that can repeat.',
'LIST example (use your own names): keep(xs) is Start with i = 0, res = []. While i < len(xs), if xs[i] != 0 then res becomes res + [xs[i]], i becomes i + 1, else i becomes i + 1. keep(xs) is res.',
'COUNT example: count_marks(s) is the number of v from 0 to len(s) - 1 such that code(s, v) == 44 or code(s, v) == 59.',
'RANGE for a string/list parameter stands only where the task limits its length, and uses two lengths: RANGE: s is from 0 to 1000000. Never [], "", or words. Where the task limits the elements of a list: RANGE: xs[i] is from 0 to 500 (rows[i][j] in a list of lists).',
'REFUSES is exactly: REFUSES: it raises NAME when CONDITION.',
'FACT: 6 to 10 lines with plain JSON arguments and values (double-quoted strings, square-bracket lists, numbers, true/false); never write arithmetic, *, +, slicing or huge facts.',
'When a fault names a failing subformula/update/state/range or candidate formula nodes, compare it with the task and failing example, correct that exact part, and do not repeat the same wrong formula.'
    ], '\n', System).

dv_prompt_lines(1, [
'You answer questions about the MEANING of one concept at a time, for a task that a program is to do. You do not write code and you do not design the program: rules read your definitions, find the other concepts that each one uses, ask you about each of those in turn, and write the code.',
'',
'Answer with these lines and nothing else, each line beginning with its tag. Give SIGNATURE: name(param: TYPE, ...) -> TYPE only where the question asks for it. Give one DEFINITION: line, in one of the forms below. Give RANGE: lines for the function that the task asks for alone, one RANGE: param is from A to B. line for each of its numeric parameters whose values the task limits (for a string or a list, A and B are its least and greatest length); give none where the task allows any value of the type, and none for another concept. Give a REFUSES: it raises NAME when CONDITION. line for each kind of input that the concept refuses, in the order they are tested, before the definition. Give 6 to 10 FACT: lines for the function that the task asks for, 3 to 6 for another concept (where the question names fewer, that number); each argument and value as JSON: a string in double quotes, a list in square brackets, true, false. Give OUTCOME: lines only where the question asks for the outcomes of some calls, one line for each such call, in its order. Where an answer is about several concepts, write a CONCEPT: name line before the lines of each concept: the concepts a question asks about, then each new concept that their definitions name, with its own lines, and so on until every concept named is defined. Do not repeat any sentence of these instructions in your answer: every line you write must be one of these tagged lines:',
'SIGNATURE: name(param: TYPE, ...) -> TYPE',
'DEFINITION: the concept\'s definition, in one of the forms below',
'RANGE: param is from A to B.',
'REFUSES: it raises NAME when CONDITION.',
'FACT: name(arg, ...) is VALUE.',
'FACT: name(arg, ...) raises NAME.',
'OUTCOME: name(arg, ...) is VALUE.',
'OUTCOME: name(arg, ...) raises NAME.',
'CONCEPT: name',
''
    ]).

dv_prompt_lines(2, [
'THE FORMS OF A DEFINITION. H is the head, the name and the parameters as in the signature: name(a, b). Write the concept\'s actual name and parameters instead of H; never write the letter H in your answer.',
'H is E.',
'H is E1 when C1, E2 when C2, and E3 otherwise.',
'    each of E1, E2 and E3 can also be one of the forms below, without H is: 0 when b < a, and the number of v from a to b such that C otherwise',
'H is the number of v from A to B such that C.',
'H is the sum of E for v from A to B.',
'    also: the product of; the list of (a list of the values of E); the text of (the strings E one after the other); add `, starting from S` to start from S',
'H is the greatest of E for v from A to B, starting from S.',
'    also: the least of',
'H is the least v from A to B such that C, or E if there is none.',
'    or: ..., or it raises NAME if there is none.',
'H is true when C for every v from A to B.',
'    or: for some v',
'Start with x = E1, y = E2. While C, x becomes E3, y becomes E4. H is E5.',
'    the states take their starts in order; while C is true, all the updates occur at the same time, each from the old values; then H is E5',
'v, x and y are NAMES: lower-case letters, digits and _, a letter first (i, node, keys_left). In a range, A and B are both included, and v counts up by 1. v must not be the name of a parameter. A state can have the name of a parameter: its start can read the parameter, and the starts after it read the state.',
''
    ]).

dv_prompt_lines(3, [
'E, C, A, B and S are FORMULAS: numbers (a point or an exponent makes a float), true, false, strings in single quotes (\'abc\', with \\\' for a quote and \\\\ for a backslash), lists in square brackets ([1, 2, 3]), the parameters, the variable, the states, + - * /, quot, rem, == != < <= > >=, and, or, not, parentheses, abs(x), float(x), trunc(x), the string and list calls below, and calls of concepts. Write no apostrophe outside a string.',
'These English words may stand for signs: is greater than, is less than, is at least, is at most, is equal to, is not, is, plus, minus, times.',
'/ always gives a float. quot is an int division that truncates toward zero. rem is its remainder, with the sign of the left side; a mod b is the remainder with the sign of b. trunc makes a float an int, toward zero.',
'A value can be: if C then A else B, in brackets. Never write Python\'s `A if C else B`; write `if C then A else B`. For example: parcel_fee(w) is 4 when w <= 10, 9 when w <= 50, and 20 otherwise.',
'Do not use // % = && || ! ** or calls of min or max.',
'',
'A CONCEPT THAT A DEFINITION NEEDS: write it as a call, name(args), with a new name of lower-case words joined by _ that says what it is (row_total(rows, i), tree_height(nodes, i)). Define it in the same answer, after a line CONCEPT: name, with its own lines (SIGNATURE, DEFINITION, its facts); the rules ask about a concept only where an answer does not define it. A concept that is known already keeps its name and its meaning. A concept must not have the name of a call of the formulas (len, get, set, insert, append, remove, sublist, abs, float, trunc, code, substring, char, str, int, quot, rem, mod), and must not call itself.',
''
    ]).

dv_prompt_lines(4, [
'A TYPE is int, float, bool, string, or list(T) with T a TYPE (a list of lists is list(list(int))). An int has 64 bits: a result past it raises int_overflow. A float is a double. A division by zero raises zero_division. Do not invent a smaller integer range (such as 32-bit bounds) than the type or the task gives: if the task states a range for a parameter, emit its RANGE from A to B; if the task allows any int, leave RANGE out and include int_overflow facts for overflows that evaluating the definition at the ends of the full 64-bit signed range causes (or the named error where the task names it).',
'STRINGS: a + b puts string b after string a. == != < <= > >= compare two strings in the order of their code points. len(s) is the number of characters. code(s, i) is the code point of the character at index i (index_error outside 0 to len(s) - 1). substring(s, i, j) is the characters from index i to index j, i included and j not. char(n) is the string of the one character with code point n (invalid_code where n is no code point). str(n) is the decimal text of an int. int(s) is the int of a string that is an optional - and the digits 0 to 9 (not_a_number for any other string). A string and a number do not mix.',
'LISTS: [a, b, c] is a list, and [] is the empty list. All the elements of a list have one type. xs[i] (or get(xs, i)) is the element at index i, from 0. len(xs) is the number of elements. set(xs, i, v) is xs with the element at index i made v. insert(xs, i, v) is xs with v put at index i. append(xs, v) is xs with v put last. remove(xs, i) is xs without the element at index i. sublist(xs, i, j) is the elements from index i to index j, i included and j not. Each raises index_error for an index outside the list. a + b is list b after list a. == and != compare two lists. No call changes a list: each gives a new list.',
'A TREE or a graph is a list of nodes: each node is a list, and a node refers to another node by its index in the list of nodes. Keep one representation of a structure in all its concepts: the known concepts show it.',
'',
'THE CHECK: the rules run the function that the task asks for on the edges of its ranges (the ends, and values such as 0, -1, 2147483648 and 9223372036854775807 inside them; for a string or a list, the empty one, short ones, and the first fact\'s made as long as the ends, 500 characters or 10000 elements at most). Each such input must give its outcome within a million steps; for a range of large numbers, a definition that halves or divides, not one that counts through the range. An int_overflow, float_overflow, zero_division, index_error, invalid_code or not_a_number of the function that the task asks for must be in a fact, where the task means it. A concept that a definition calls gets its arguments from there alone, and has no RANGE.',
'FACTS: find the outcome of each fact from the MEANING of the concept, not from your definition: the facts are the check of the definition, and the rules also find definitions from the facts themselves, so give facts that tell the concept apart from a near one: small inputs and larger ones, not only the smallest. Include the edge cases (zero, negative values, the empty string, the empty list, the smallest inputs) and each error that the concept raises. Write every FACT argument and value as a plain JSON number, string or list (for example -1 or 999999999), never an arithmetic expression such as 0 - 1 or 2^31 - 1.',
'',
'An example answer for score(n: int) -> int with the range -100 to 100 (write your own values, not this one):',
'SIGNATURE: score(n: int) -> int',
'DEFINITION: score(n) is n * 7 - 3.',
'RANGE: n is from -100 to 100.',
'FACT: score(0) is -3.',
'FACT: score(3) is 18.',
'An example of a loop definition (write your own values):',
'SIGNATURE: first_after_swaps(a: int, b: int, n: int) -> int',
'DEFINITION: Start with x = a, y = b, i = 0. While i < n, x becomes y, y becomes x, i becomes i + 1. first_after_swaps(a, b, n) is x.',
'RANGE: n is from 0 to 1000.',
'FACT: first_after_swaps(4, 9, 0) is 4.',
'FACT: first_after_swaps(4, 9, 1) is 9.',
'FACT: first_after_swaps(4, 9, 2) is 4.',
'FACT: first_after_swaps(4, 9, 7) is 9.',
'More loop examples (write your own values and names):',
'SIGNATURE: trailing_zeros(n: int) -> int',
'DEFINITION: Start with m = n, c = 0. While m > 0 and rem(m, 2) == 0, c becomes c + 1, m becomes quot(m, 2). trailing_zeros(n) is c.',
'RANGE: n is from 0 to 1000000000000000000.',
'FACT: trailing_zeros(0) is 0.',
'FACT: trailing_zeros(7) is 0.',
'FACT: trailing_zeros(40) is 3.',
'SIGNATURE: power_of_two(n: int) -> bool',
'DEFINITION: Start with m = n, p = n >= 1. While m > 1 and p, p becomes m rem 2 == 0, m becomes m quot 2. power_of_two(n) is p.',
'RANGE: n is from 0 to 1000000.',
'FACT: power_of_two(0) is false.',
'FACT: power_of_two(1) is true.',
'FACT: power_of_two(6) is false.',
'FACT: power_of_two(64) is true.',
'SIGNATURE: grow(s: int, k: int) -> int',
'DEFINITION: Start with i = 0, r = s. While i < k, r becomes 2 * r + 5, i becomes i + 1. grow(s, k) is r.',
'RANGE: s is from 0 to 1000. k is from 0 to 80.',
'FACT: grow(0, 2) is 15.',
'FACT: grow(1, 3) is 43.',
'FACT: grow(1000, 80) raises int_overflow.',
'NEVER define a concept by calling itself (recursive definitions are not a form). NEVER use bitwise operators (&, |, ^, <<, >>): use rem and quot on bits like trailing_zeros above. Updates after each comma are formulas, never a sentence like `if i is odd\'; use if C then A else B inside a formula. NEVER write prose such as `0 if n == 0, 4 if n < 10, ... otherwise\'; write a Start with/While definition or the when/otherwise form. FACT arguments and values must lie inside the stated RANGE and be small JSON numbers; never invent enormous integers: an int is 64 bits, so a result past 9223372036854775807 or below -9223372036854775808 is written `FACT: name(args) raises int_overflow.\' (for example grow(1000, 80) raises int_overflow), never as a number longer than 19 digits.',
'Write only tagged lines: no code, no markdown fences, one DEFINITION line using exactly the forms above, and JSON values in every FACT (double-quoted strings, square-bracket lists).'
    ]).

dv_prompt_lines(5, [
'STRICT STRING/LIST SYNTAX RULES AND GENERIC EXAMPLES (use the task\'s own names and values; never copy these names):',
'- Write exactly one SIGNATURE line and exactly one DEFINITION line for the task function. Never write a second DEFINITION line unless it follows a CONCEPT: name line. Never write code or prose.',
'- Strings have no s[i], in, one of, list comprehensions, s[::-1], ord(), floor(), sqrt(), append() to x, for all, or for each. Use code(s, i) for the integer code point at index i, char(code(s, i)) for its character, substring(s, i, j) for a slice, len(s) for length. String concatenation is a + b. List concatenation is a + b and a one-element list is [x]. Never write append(x) to res; write res becomes res + [x].',
'- To test membership in a set of values, write equality alternatives: code(s, v) == 44 or code(s, v) == 59.',
'- count_marks(s) is the number of v from 0 to len(s) - 1 such that code(s, v) == 44 or code(s, v) == 59.',
'- in_order(xs) is true when xs[v - 1] <= xs[v] for every v from 1 to len(xs) - 1.',
'- dot(a, b) is the sum of a[v] * b[v] for v from 0 to len(a) - 1.',
'- every_second(xs) is the list of xs[2 * v] for v from 0 to quot(len(xs) + 1, 2) - 1.',
'- number_row(n) is the text of str(v) + "; " for v from 1 to n.',
'- A string or list parameter has a RANGE only where the task limits its length. The RANGE then uses two integer lengths, the least and the greatest: RANGE: s is from 0 to 1000000. Never write string/list literals, repeated strings, the word length/elements/characters, or expressions in a RANGE. Where the task limits the ELEMENTS of a list, a RANGE of their own says it: RANGE: xs[i] is from 0 to 500 (rows[i][j] for the ints in a list of lists; for elements that are strings, A and B are lengths). The rules run the function on elements at the ends of that range; without the line they take any value of the type.',
'- A list parameter is indexed xs[i], its length is len(xs), and a one-element list is [xs[i]]. Never use append(xs[i]) to res or in.',
'- An iteration is EXACTLY three sentences: ONE sentence starting `Start with ... .`; ONE sentence starting `While C, ... .` using `x becomes E` (never append ... to x); and ONE sentence `name(args) is E.`. Never use two or three While sentences. Conditional updates in the while sentence use `if C then x becomes E else x becomes E` or a comma form; every state keeps its old value in a branch that does not update it.',
'- longest_run(xs) is Start with best = 0, run = 0, i = 0. While i < len(xs), best becomes (if i > 0 and xs[i] == xs[i - 1] then (if run + 1 > best then run + 1 else best) else (if best > 0 then best else 1)), run becomes (if i > 0 and xs[i] == xs[i - 1] then run + 1 else 1), i becomes i + 1. longest_run(xs) is best.',
'- without_zeros(xs) is Start with i = 0, res = []. While i < len(xs), if xs[i] != 0 then res becomes res + [xs[i]], i becomes i + 1, else i becomes i + 1. without_zeros(xs) is res.',
'- A REFUSES condition is a formula over the parameters, never English prose: write `REFUSES: it raises too_short when len(xs) < 3.` Never write `xs has few elements` or `xs is in no order`.',
'- NEVER write Python conditional expressions `A if C else B`; write `if C then A else B` in every formula, including an iteration result.',
'- Every FACT argument and value is a plain JSON literal: double-quoted strings, square-bracket lists, numbers, true or false. Never write arithmetic, concatenation, multiplication, slicing, or Python expressions inside a FACT argument: never write "a" * 1000000 or "a" + "b" or xs[i]. Give ordinary JSON facts within the RANGE; do not invent gigantic or overflowing string/list facts.',
''
    ]).

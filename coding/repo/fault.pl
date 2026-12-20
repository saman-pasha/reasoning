%% coding/repo/fault.pl -- THE FAULT FINDER (2.67.0).
%%
%% The owner's question after 2.66.0: why can the reasoning not find a
%% raised error itself, and needs a model to describe it? The reasoning
%% has its own reference interpreter for the programs it makes (the IR's
%% program_call/5). So before it asks the knowledge base which facts are
%% wrong, it runs the specification's goals in that reference, finds the
%% facts that decide the path to a wrong answer, and tries the meanings
%% each such fact may have, keeping one that makes the goals answer as
%% swipl's. The knowledge base is asked only what the reference cannot
%% decide.
%%
%% THE GOALS. A goal is the specification's text, run in the reference: a
%% call of the predicate, a conjunction, findall/3 of a goal, true and
%% sleep/1, and since 2.89.0 fail, aggregate_all/3, \+, once/1, ignore/1,
%% call/1, catch/3, if-then-else and a disjunction; since 2.90.0 the
%% builtins that test or make terms (comparisons, arithmetic, type tests,
%% lists, atoms, strings: fr_builtin/1), run as Prolog runs them, forall/2
%% and call/N, a part that does not succeed leaving no bindings, and
%% findall/3's and aggregate_all/3's results bound; anything else is
%% `unknown'. Its outcome is succeeded, failed, raised(Formal), or
%% unknown. Each host function of the program (the target's predicates it
%% calls) is modelled as one that succeeds and binds what it leaves
%% unbound to a fresh number, which a builtin test reads as unknown.
%%
%% CALIBRATION. The reference is not the target: a goal counts only where
%% the reference answers as the last built attempt answered in the target
%% (its measure), so the reference reproduces the fault. Of those, the
%% targets are the ones swipl answers otherwise, and the guarded ones the
%% ones it answers the same.
%%
%% THE SEARCH. The suspects are the keys whose facts decide the path to a
%% wrong answer (the program's notes: a raise a goal wants that facts keep
%% out, a raise no goal wants that facts make) and the helpers given gaps.
%% Each suspect's candidates are the meanings its roles allow: for a
%% function called in a condition, true, false, a type test of the core on
%% each of its call's arguments, and `helper' where the sources define it;
%% for a name read as a truth, none, true and false; since 2.82.0 for a
%% value compared, the integers the sources compare it with, one each side
%% of each, and -1, 0 and 1, and for a value read -1, 0, 1, true and false
%% (values(Ms): tried alone where no other candidate fixes a target, 100
%% at most, never in a pair or a triple; since 2.88.0 a constant compared
%% is read as C writes it, hex, octal or a char, and a value read takes the
%% strings a strcmp compares it with). A candidate is good
%% where its program is made and checked clean, it makes at least one
%% target answer as swipl's, and no guarded goal answer otherwise. The
%% best is taken where it is one; where several are best, they are a
%% choice the knowledge base makes. Three rounds at most, each taking one
%% change.
%%
%% TWO FACTS AT ONCE (2.69.0). Where no single candidate fixes a target, a
%% pair is tried: two suspects' candidates together, and a candidate with
%% each meaning of a key its facts leave open (a closure the caller gives,
%% fault_search/8: run L's attempt 2 wanted `symbol_thread_handle' a test
%% that calls `isTextAtom', a key no fact had given). The pair whose
%% program fixes the most targets, guarded goals kept, is taken where it is
%% one; 400 pairs are tried at most. Through 2.68.0 such a fix was no
%% candidate.
%%
%% THREE FACTS AT ONCE (2.71.0). Where no pair fixes a target, three are
%% tried: three suspects' candidates, or a pair and a meaning of a key
%% their facts leave open (fr_triple/10); the one best triple is taken.
%%
%% FOUR FACTS AT ONCE (2.84.0). Where no triple fixes a target, four are
%% tried (fr_quad/10), 400 at most; the one best quadruple is taken.
%% Several best triples are the knowledge base's choice, as before: no
%% quadruple is tried for them.

:- module(fault, [fault_goals/4, fault_outcome/5, fault_kind/2, fault_same/2,
                  fault_suspects/5, fault_candidates/4, fault_search/7, fault_search/8, fault_text/2]).

:- use_module(library(reasoning/coding/ir/program)).

%% ---- the goals in the reference ----------------------------------------------------

%% fault_goals(+Program, +PI, +Goals, -Outcomes): Goals g(Id, Text); each
%% Id-Outcome
fault_goals(P, PI, Goals, Outs) :-
    findall(Id-O, ( member(g(Id, Text), Goals), fault_outcome(P, PI, Text, O) ), Outs).

%% fault_outcome(+Program, +PI, +Text, -Outcome)
fault_outcome(P, PI, Text, O) :-
    fault_outcome(P, PI, Text, [], O).

fault_outcome(P, PI, Text, _, O) :-
    (   catch(term_to_atom(G, Text), _, fail)
    ->  P = program(_, Defs),
        findall(H-(fault:fr_host(T)), member(host(H, _, T), Defs), Hs),
        nb_setval('$fr_fresh', 100), nb_setval('$fr_made', []),
        catch(fr_run(G, P, PI, Hs, none, _, O0), _, O0 = unknown),
        O = O0
    ;   O = unknown
    ).

fr_run(G, _, _, _, T, T, unknown) :- var(G), !.
%% (2.90.0) a goal that is not the control's and holds a result the
%% reference does not know (findall/3's list of a goal that succeeded, an
%% aggregate's count) is unknown
fr_run(G, _, _, _, T, T, unknown) :-
    \+ fr_control(G), fr_sub(G, S), S == '$fr_opaque', !.
%% (2.90.0) a goal of builtins alone (the comparisons, arithmetic, the type
%% tests, terms, lists, atoms and strings: fr_builtin/1), under any
%% control, none of them the target's, runs as Prolog runs it: its first
%% answer, a million inferences at most; unknown where it holds a number
%% a host made (the reference cannot say what the target's host gives)
fr_run(G, _, PI, _, T, T, O) :-
    fr_pure(G, PI), !,
    (   nb_getval('$fr_made', M), fr_sub(G, S), ( S == '$fr_opaque' ; integer(S), memberchk(S, M) )
    ->  O = unknown
    ;   catch(call_with_inference_limit(G, 1000000, R), E, R = raised(E))
    ->  (   R = raised(error(F, _)) -> O = raised(F)
        ;   R = raised(_) -> O = unknown
        ;   R == inference_limit_exceeded -> O = unknown
        ;   O = succeeded
        )
    ;   O = failed
    ).
fr_run((A, B), P, PI, Hs, T0, T, O) :- !,
    fr_run(A, P, PI, Hs, T0, T1, O1),
    (   O1 == succeeded -> fr_run(B, P, PI, Hs, T1, T, O) ; T = T1, O = O1 ).
%% findall/3: [] where its goal fails; where it succeeds a list the
%% reference does not know (since 2.90.0: the goal's bindings undone, the
%% list bound to it, a list given [] failing)
fr_run(findall(_, G, L), P, PI, Hs, T0, T, O) :- !,
    fr_copy(G, P, PI, Hs, T0, T, O1),
    (   O1 == failed -> ( L = [] -> O = succeeded ; O = failed )
    ;   O1 == succeeded -> fr_opaque(L, [], O)
    ;   O = O1
    ).
fr_run(true, _, _, _, T, T, succeeded) :- !.
fr_run(fail, _, _, _, T, T, failed) :- !.
fr_run(false, _, _, _, T, T, failed) :- !.
fr_run(sleep(_), _, _, _, T, T, succeeded) :- !.
%% (2.89.0) the control and the aggregates the specifications write, each
%% decided by its goal's first answer where that decides it, else unknown:
%% aggregate_all/3 of count, sum, bag and set (succeeds where its goal
%% fails; through 2.88.0 unknown, so the acceptance goal
%% `aggregate_all(count, current_char_conversion(_, _), N)' was) and of
%% max and min (fails with it); \+, once/1, ignore/1, call/1; catch/3, its
%% recovery run where the ball's formal unifies with the catcher's (the
%% context unknown to the reference; a program error of the reference is
%% the target's error(cocolog_error(_), _)); if-then-else, if-then and a
%% disjunction. Since 2.90.0 a part that does not succeed leaves no
%% bindings (fr_part/7), the goal of \+, findall/3, aggregate_all/3 and
%% forall/2 none at all (fr_copy/7), as Prolog's; aggregate_all/3 binds
%% its result (0 or [] where its goal fails, a count or a list the
%% reference does not know where it succeeds); forall/2; call/N
fr_run(aggregate_all(Spec, G, R), P, PI, Hs, T0, T, O) :-
    nonvar(Spec), ( Spec = count ; Spec = sum(_) ; Spec = bag(_) ; Spec = set(_) ; Spec = max(_) ; Spec = min(_) ), !,
    fr_copy(G, P, PI, Hs, T0, T, O1),
    (   O1 == failed
    ->  (   ( Spec = max(_) ; Spec = min(_) ) -> O = failed
        ;   ( Spec == count ; Spec = sum(_) ) -> ( R = 0 -> O = succeeded ; O = failed )
        ;   R = [] -> O = succeeded
        ;   O = failed
        )
    ;   O1 == succeeded, Spec == count -> fr_opaque(R, 0, O)
    ;   O1 == succeeded, ( Spec = bag(_) ; Spec = set(_) ) -> fr_opaque(R, [], O)
    ;   O1 == succeeded -> O = unknown
    ;   O = O1
    ).
fr_run(\+ G, P, PI, Hs, T0, T, O) :- !,
    fr_copy(G, P, PI, Hs, T0, T, O1),
    (   O1 == succeeded -> O = failed ; O1 == failed -> O = succeeded ; O = O1 ).
fr_run(once(G), P, PI, Hs, T0, T, O) :- !, fr_run(G, P, PI, Hs, T0, T, O).
fr_run(call(G), P, PI, Hs, T0, T, O) :- !, fr_run(G, P, PI, Hs, T0, T, O).
fr_run(G, P, PI, Hs, T0, T, O) :-
    compound(G), G =.. [call, C|Xs], Xs \== [], !,
    (   callable(C), \+ C = _:_
    ->  C =.. L0, append(L0, Xs, L), G2 =.. L, fr_run(G2, P, PI, Hs, T0, T, O)
    ;   T = T0, O = unknown
    ).
fr_run(ignore(G), P, PI, Hs, T0, T, O) :- !,
    fr_part(G, P, PI, Hs, T0, T, O1),
    (   O1 == failed -> O = succeeded ; O = O1 ).
fr_run(forall(C, A), P, PI, Hs, T0, T, O) :- !,
    findall(O1-T1, fr_forall(C, A, P, PI, Hs, T0, T1, O1), [O-T|_]).
fr_run(catch(G, E, R), P, PI, Hs, T0, T, O) :- !,
    fr_part(G, P, PI, Hs, T0, T1, O1),
    (   O1 = raised(F0), ( F0 = program(_) -> F = cocolog_error(_) ; F = F0 ), \+ \+ E = error(F, _)
    ->  E = error(F, _), fr_run(R, P, PI, Hs, T1, T, O)
    ;   T = T1, O = O1
    ).
fr_run((C -> Th ; El), P, PI, Hs, T0, T, O) :- !,
    fr_part(C, P, PI, Hs, T0, T1, O1),
    (   O1 == succeeded -> fr_run(Th, P, PI, Hs, T1, T, O)
    ;   O1 == failed -> fr_run(El, P, PI, Hs, T1, T, O)
    ;   T = T1, O = O1
    ).
fr_run((C -> Th), P, PI, Hs, T0, T, O) :- !,
    fr_part(C, P, PI, Hs, T0, T1, O1),
    (   O1 == succeeded -> fr_run(Th, P, PI, Hs, T1, T, O) ; T = T1, O = O1 ).
fr_run((A ; B), P, PI, Hs, T0, T, O) :- !,
    fr_part(A, P, PI, Hs, T0, T1, O1),
    (   O1 == failed -> fr_run(B, P, PI, Hs, T1, T, O) ; T = T1, O = O1 ).
%% (2.78.0) a system's goals: PI entries(Es), each Name/Arity-Function,
%% a goal of an entry run by its function where it takes the goal's
%% arguments (a function of an enumeration's first or next answer takes
%% more: its goal is unknown)
fr_run(G, P, entries(Es), Hs, T0, T, O) :-
    compound(G), functor(G, Name, Arity),
    memberchk(Name/Arity-Fn, Es), !,
    P = program(_, Defs),
    (   memberchk(function(Fn, Ps, _, _), Defs), length(Ps, Arity)
    ->  G =.. [_|Args],
        (   T0 == none -> Os = [hosts(Hs), tables_out(T)] ; Os = [hosts(Hs), tables(T0), tables_out(T)] ),
        program_call(P, Fn, Args, Os, Out),
        fr_out(Out, O)
    ;   T = T0, O = unknown
    ).
%% (2.83.0) a nondeterministic predicate of a system: its entries are its
%% first call's function and its redo's, '$Name_first'/(Arity + 1) and
%% '$Name_next'/(Arity + 2), which the target's three clauses run: the
%% first call, then each context tried on a copy of the arguments, the
%% arguments unified with what it bound (swipl_ir:swipl_redo_clauses/3).
%% Its first answer is the goal's outcome, 10000 tries at most. Through
%% 2.82.0 such a goal was unknown.
fr_run(G, P, entries(Es), Hs, T0, T, O) :-
    compound(G), functor(G, Name, Arity),
    A1 is Arity + 1, A2 is Arity + 2,
    atomic_list_concat(['$', Name, '_first'], N1), atomic_list_concat(['$', Name, '_next'], N2),
    memberchk(N1/A1-F1, Es), memberchk(N2/A2-F2, Es), !,
    G =.. [_|Args],
    append(Args, [C], As1),
    fr_call(P, F1, As1, Hs, T0, T1, Out1),
    (   Out1 == succeeded
    ->  (   C == det -> T = T1, O = succeeded
        ;   integer(C) -> fr_redo(C, Args, P, F2, Hs, T1, T, 10000, O)
        ;   T = T1, O = unknown
        )
    ;   T = T1, fr_out(Out1, O)
    ).
fr_run(G, P, Name/Arity, Hs, T0, T, O) :-
    compound(G), functor(G, Name, Arity), !,
    G =.. [_|Args],
    P = program(Fn, _),
    (   T0 == none -> Os = [hosts(Hs), tables_out(T)] ; Os = [hosts(Hs), tables(T0), tables_out(T)] ),
    program_call(P, Fn, Args, Os, Out),
    fr_out(Out, O).
fr_run(_, _, _, _, T, T, unknown).

fr_out(succeeded, succeeded) :- !.
fr_out(failed, failed) :- !.
fr_out(raised_error(F), raised(F)) :- !.
fr_out(raised_error(F, _), raised(F)) :- !.
%% (2.68.0) a program error of the reference (term_kind, key_error, ...)
%% is the target's program error of that name
fr_out(raised(K), raised(program(K))) :- atom(K), !.
fr_out(raised(K), raised(K)) :- !.
fr_out(_, unknown).

%% (2.90.0) a part of a control construct: its bindings kept only where it
%% succeeded, as Prolog undoes a failed or raised part's
fr_part(G, P, PI, Hs, T0, T, O) :-
    (   fr_run(G, P, PI, Hs, T0, T1, O1), O1 == succeeded
    ->  T = T1, O = O1
    ;   fr_copy(G, P, PI, Hs, T0, T, O)
    ).

%% (2.90.0) a goal run for its outcome and its tables alone, none of its
%% bindings kept (\+, findall/3, aggregate_all/3, forall/2)
fr_copy(G, P, PI, Hs, T0, T, O) :-
    findall(O1-T1, fr_run(G, P, PI, Hs, T0, T1, O1), [O-T|_]).

%% (2.90.0) a result the reference does not know: bound to '$fr_opaque',
%% which a goal reads as unknown; a result given fails where it is the
%% one value the result cannot be (Never: [] of a goal that succeeded)
fr_opaque(R, Never, O) :-
    (   var(R) -> R = '$fr_opaque', O = succeeded
    ;   R == Never -> O = failed
    ;   O = unknown
    ).

%% (2.90.0) forall/2 by its condition's first answer: no answer holds, an
%% answer the action fails for fails, and an action that succeeds for the
%% first answer leaves the others unknown
fr_forall(C, A, P, PI, Hs, T0, T, O) :-
    fr_part(C, P, PI, Hs, T0, T1, O1),
    (   O1 == failed -> T = T1, O = succeeded
    ;   O1 == succeeded
    ->  fr_copy(A, P, PI, Hs, T1, T, O2),
        (   O2 == failed -> O = failed ; O2 == succeeded -> O = unknown ; O = O2 )
    ;   T = T1, O = O1
    ).

%% the control constructs fr_run/7 walks
fr_control((_, _)).
fr_control((_ ; _)).
fr_control((_ -> _)).
fr_control(\+ _).
fr_control(findall(_, _, _)).
fr_control(aggregate_all(_, _, _)).
fr_control(forall(_, _)).
fr_control(once(_)).
fr_control(ignore(_)).
fr_control(catch(_, _, _)).
fr_control(G) :- compound(G), functor(G, call, _).

%% fr_sub(+Term, -Sub): Term and each of its subterms
fr_sub(T, T).
fr_sub(T, S) :- compound(T), T =.. [_|As], member(A, As), fr_sub(A, S).

%% (2.90.0) fr_pure(+Goal, +PI): Goal is builtins alone under control
%% constructs, true, fail and false, none of them a predicate of the
%% target (PI, or a system's entries, an enumeration's by its first call)
fr_pure(G, _) :- var(G), !, fail.
fr_pure((A, B), PI) :- !, fr_pure(A, PI), fr_pure(B, PI).
fr_pure((A ; B), PI) :- !, fr_pure(A, PI), fr_pure(B, PI).
fr_pure((A -> B), PI) :- !, fr_pure(A, PI), fr_pure(B, PI).
fr_pure(\+ A, PI) :- !, fr_pure(A, PI).
fr_pure(once(A), PI) :- !, fr_pure(A, PI).
fr_pure(ignore(A), PI) :- !, fr_pure(A, PI).
fr_pure(call(A), PI) :- !, fr_pure(A, PI).
fr_pure(findall(_, A, _), PI) :- !, fr_pure(A, PI).
fr_pure(forall(A, B), PI) :- !, fr_pure(A, PI), fr_pure(B, PI).
fr_pure(aggregate_all(S, A, _), PI) :- !, nonvar(S), fr_pure(A, PI).
fr_pure(catch(A, _, B), PI) :- !, fr_pure(A, PI), fr_pure(B, PI).
fr_pure(true, _) :- !.
fr_pure(fail, _) :- !.
fr_pure(false, _) :- !.
fr_pure(G, PI) :-
    callable(G), \+ G = _:_, functor(G, N, A),
    fr_builtin(N/A), \+ fr_target(PI, N/A).

fr_target(N/A, N/A) :- !.
fr_target(entries(Es), N/A) :-
    (   memberchk(N/A-_, Es) -> true
    ;   A1 is A + 1, atomic_list_concat(['$', N, '_first'], N1), memberchk(N1/A1-_, Es)
    ).

%% (2.90.0) the builtins a goal may run in the reference: no output, no
%% database, no stream, no meta-call; a term's test, its arithmetic,
%% lists, atoms and strings
fr_builtin(B) :-
    memberchk(B, [(=)/2, (\=)/2, (==)/2, (\==)/2, (@<)/2, (@>)/2, (@=<)/2, (@>=)/2,
                  compare/3, (=@=)/2, (\=@=)/2, unify_with_occurs_check/2, subsumes_term/2,
                  (is)/2, (=:=)/2, (=\=)/2, (<)/2, (>)/2, (=<)/2, (>=)/2, succ/2, plus/3, between/3,
                  var/1, nonvar/1, atom/1, number/1, integer/1, float/1, atomic/1, compound/1,
                  callable/1, is_list/1, ground/1, string/1,
                  functor/3, arg/3, (=..)/2, copy_term/2, term_variables/2,
                  length/2, member/2, memberchk/2, nth0/3, nth1/3, append/3, append/2, last/2,
                  reverse/2, msort/2, sort/2, sort/4, keysort/2, sum_list/2, max_list/2,
                  min_list/2, numlist/3, list_to_set/2, subtract/3, intersection/3, union/3,
                  delete/3, select/3, selectchk/3, permutation/2, pairs_keys_values/3,
                  atom_length/2, atom_codes/2, atom_chars/2, char_code/2, atom_number/2,
                  atom_string/2, number_codes/2, number_chars/2, atom_concat/3, sub_atom/5,
                  atomic_list_concat/2, atomic_list_concat/3, upcase_atom/2, downcase_atom/2,
                  char_type/2, code_type/2, term_to_atom/2,
                  string_concat/3, string_chars/2, string_codes/2, string_code/3, string_length/2,
                  sub_string/5, split_string/4, number_string/2, string_lower/2, string_upper/2]).

%% a host of the target: it succeeds, and what it leaves unbound is a
%% fresh number (since 2.90.0 noted: a builtin test of a goal that holds
%% one is unknown, as the reference cannot say what the target's host
%% gives)
fr_host(Type, Args, V) :-
    term_variables(Args, Vs),
    maplist(fr_fresh, Vs),
    (   Type == pred -> V = true
    ;   Type == bool -> V = true
    ;   Type == int -> fr_fresh(V)
    ;   V = true
    ).

fr_fresh(X) :-
    nb_getval('$fr_fresh', N), N1 is N + 1, nb_setval('$fr_fresh', N1),
    nb_getval('$fr_made', M), nb_setval('$fr_made', [N|M]),
    X = N.

%% fault_kind(+AnswerText, -Kind): an answer as the measure writes it
%% (error(W), answers(Solutions, Output)) made an outcome's kind
fault_kind(Text, K) :-
    (   catch(term_to_atom(T, Text), _, fail)
    ->  (   T = error(W) -> K = raised(W)
        ;   T = answers([], _) -> K = failed
        ;   T = answers(_, _) -> K = succeeded
        ;   K = unknown
        )
    ;   K = unknown
    ).

%% two outcomes the same: a raise by its name, its arity and its first
%% argument
fault_same(A, B) :-
    A \== unknown, B \== unknown,
    (   A = raised(EA), B = raised(EB)
    ->  fr_formal_like(EA, EB)
    ;   A == B
    ).

%% (2.68.0) the reference's program error K: the Cicili writer's
%% cocolog_error, its message beginning K, or the Cocolog writer's
%% program_error(K)
fr_formal_like(program(K), B) :- !, fr_program_error(B, K).
fr_formal_like(A, program(K)) :- !, fr_program_error(A, K).
fr_formal_like(A, B) :-
    (   compound(A), compound(B)
    ->  functor(A, F, N), functor(B, F, N),
        arg(1, A, A1), arg(1, B, B1),
        (   ( atomic(A1), atomic(B1) ) -> A1 == B1 ; true )
    ;   A == B
    ).

%% ---- the suspects and their candidates -----------------------------------------------

%% fault_suspects(+Notes, +Gaps, +Wrong, +Keys0, -Keys): Notes the
%% program's dropped(Formals, Key-Meanings) and made(Formals, Key-Meanings);
%% Wrong the targets' Want-Got outcome pairs; Keys0 keys suspect already
fault_suspects(Notes, Gaps, Wrong, Keys0, Keys) :-
    findall(K, ( member(Want-Got, Wrong),
                 (   Want = raised(W), member(dropped(Ss, KMs), Notes), member(S, Ss), fr_formal_like(S, W)
                 ;   Got = raised(E), member(made(Ss, KMs), Notes), member(S, Ss), fr_formal_like(S, E)
                 ),
                 member(K-_, KMs) ), Ks1),
    findall(K, member(gap(K, _), Gaps), Ks2),
    append([Keys0, Ks1, Ks2], Ks3),
    list_to_set(Ks3, Keys).

%% fault_candidates(+Key, +Roles, +CText, -Meanings): the meanings the
%% key's roles allow
fault_candidates(K, Rs, CText, Ms) :-
    (   memberchk(test_call, Rs)
    ->  fr_call_args(CText, K, As),
        findall(call(G), ( member(A, As),
                           member(T, [atom, integer, string, compound, var, atomic, number, callable, float]),
                           G =.. [T, same(A)] ), Tests),
        (   fr_defines(CText, K) -> Hs = [helper] ; Hs = [] ),
        append([[value(bool(true)), value(bool(false))], Tests, Hs], Ms)
    ;   memberchk(test, Rs), \+ memberchk(compare, Rs), \+ memberchk(value, Rs)
    ->  Ms = [none, value(bool(true)), value(bool(false))]
    %% (2.82.0) a value compared: the integers the sources compare it
    %% with, one each side of each (a bound of < or <=), and -1, 0 and 1
    ;   memberchk(compare, Rs)
    ->  fr_compare_consts(CText, K, Ns0),
        findall(N, ( member(N0, Ns0), ( N = N0 ; N is N0 - 1 ; N is N0 + 1 ) ), Ns1),
        append(Ns1, [-1, 0, 1], Ns2), sort(Ns2, Ns),
        findall(value(int(N)), member(N, Ns), Ms0), Ms = values(Ms0)
    %% (2.82.0) a value read: the integers -1, 0 and 1 and the two truths,
    %% and (2.88.0) the strings the sources compare it with (strcmp and its
    %% kin); a meaning of another type makes no program, and is no candidate
    ;   ( memberchk(read, Rs) ; memberchk(value, Rs) )
    ->  fr_compare_strings(CText, K, Ss),
        findall(value(string(S)), member(S, Ss), SMs),
        append([value(int(0)), value(int(1)), value(int(-1)), value(bool(true)), value(bool(false))], SMs, Ms0),
        Ms = values(Ms0)
    ;   Ms = []
    ).

%% the names a call of the function passes: each argument that is a plain
%% C name
fr_call_args(CText, K, As) :-
    atom_concat(K, '(', Open),
    findall(A, ( sub_atom(CText, B, L, _, Open),
                 ( B =:= 0 -> true ; B1 is B - 1, sub_atom(CText, B1, 1, _, C), \+ fr_ident_char(C) ),
                 B2 is B + L, sub_atom(CText, B2, _, 0, Rest),
                 sub_atom(Rest, E, 1, _, ')'), !, sub_atom(Rest, 0, E, _, Inner),
                 atomic_list_concat(Parts, ',', Inner), member(P0, Parts),
                 atom_string(P0, PS0), split_string(PS0, "", " \t\n", [PS]), atom_string(A, PS), fr_ident(A) ), As0),
    list_to_set(As0, As).

fr_ident(A) :- atom_codes(A, [C|Cs]), fr_ident_start(C), forall(member(X, Cs), fr_ident_code(X)).
fr_ident_start(C) :- ( C >= 0'a, C =< 0'z ; C >= 0'A, C =< 0'Z ; C =:= 0'_ ), !.
fr_ident_code(C) :- ( fr_ident_start(C) ; C >= 0'0, C =< 0'9 ), !.
fr_ident_char(C) :- atom_codes(C, [X]), fr_ident_code(X).

%% the sources define the function: its name at the start of a line,
%% after its type, and an opening brace before the next semicolon
fr_defines(CText, K) :-
    atomic_list_concat(Ls, '\n', CText),
    member(L, Ls), sub_atom(L, B, _, _, K), B =< 20,
    atom_concat(K, '(', KO), sub_atom(L, B, _, _, KO),
    \+ sub_atom(L, _, _, _, ';'), !.

%% ---- the search -------------------------------------------------------------------

%% fault_search(+Make, +Facts0, +Goals, +Measured, +Suspects, +Roles, -Result):
%% Make a closure call(Make, Facts, Program) (fails where no clean
%% program is made); Goals g(Id, Text); Measured Id-Current-Required
%% answer texts of the last built attempt; Suspects Key-Candidates.
%% Result fault(Changes, Choices, Fixed, Targets): Changes
%% change(Key, Old, New, FixedIds), Choices choice(Key, Meanings,
%% FixedIds), Fixed the targets the changes fix in the reference, Targets
%% the calibrated goals swipl answers otherwise.
fault_search(Make, Facts0, Goals, Measured, Suspects, PI, Result) :-
    fault_search(Make, none, Facts0, Goals, Measured, Suspects, PI, Result).

%% (2.69.0) Opened: none, or a closure call(Opened, Facts, Key-Candidates)
%% that gives each key the facts leave open with the meanings its roles
%% allow
fault_search(Make, Opened, Facts0, Goals, Measured, Suspects, PI, Result) :-
    call(Make, Facts0, P0),
    fault_goals(P0, PI, Goals, O0),
    findall(Id-Req, ( member(Id-Cur-Req0, Measured), memberchk(Id-O, O0), fault_kind(Cur, CK),
                      fault_same(O, CK), fault_kind(Req0, Req) ), Cal),
    findall(Id-Req, ( member(Id-Req, Cal), memberchk(Id-O, O0), \+ fault_same(O, Req) ), Targets),
    findall(Id-Req, ( member(Id-Req, Cal), memberchk(Id-O, O0), fault_same(O, Req) ), Guarded),
    findall(Id, member(Id-_, Targets), TIds),
    fr_rounds(3, Make, Opened, Facts0, Goals, Targets, Guarded, Suspects, PI, [], Changes, [], Choices, Fixed),
    Result = fault(Changes, Choices, Fixed, TIds).

fr_rounds(0, _, _, _, _, _, _, _, _, C, C, H, H, []) :- !.
fr_rounds(_, _, _, _, _, [], _, _, _, C, C, H, H, []) :- !.
fr_rounds(R, Make, Opened, Facts0, Goals, Targets, Guarded, Suspects, PI, C0, C, H0, H, Fixed) :-
    findall(score(N, K, M, FIds),
            ( member(K-Ms, Suspects), is_list(Ms), \+ memberchk(change(K, _, _, _), C0),
              member(M, Ms), \+ memberchk(fact(K, M), Facts0),
              fr_try(Make, Facts0, K, M, Goals, Targets, Guarded, PI, FIds),
              length(FIds, N), N > 0 ),
            Ss1),
    %% (2.82.0) a value read or compared (its candidates values(Ms)) is
    %% tried alone, where no candidate of 2.67.0's kinds fixes a target,
    %% 100 at most: no pair or triple holds one
    (   Ss1 == []
    ->  findall(K-M, ( member(K-values(Ms), Suspects), \+ memberchk(change(K, _, _, _), C0),
                       member(M, Ms), \+ memberchk(fact(K, M), Facts0) ), VMs0),
        fr_first(100, VMs0, VMs),
        findall(score(N, K, M, FIds),
                ( member(K-M, VMs), fr_try(Make, Facts0, K, M, Goals, Targets, Guarded, PI, FIds),
                  length(FIds, N), N > 0 ),
                Ss)
    ;   Ss = Ss1
    ),
    (   Ss == []
    ->  (   fr_pair(Make, Opened, Facts0, Goals, Targets, Guarded, Suspects, PI, C0, Pair)
        ->  (   Pair = pair(K1, M1, K2, M2, FIds2)
            ->  ( memberchk(fact(K1, Old1), Facts0) -> true ; Old1 = none ),
                ( memberchk(fact(K2, Old2), Facts0) -> true ; Old2 = none ),
                fr_set(Facts0, K1, M1, Fa), fr_set(Fa, K2, M2, Facts1),
                fr_rounds_after(R, Make, Opened, Facts1, Goals, Targets, Guarded, Suspects, PI,
                                [change(K2, Old2, M2, FIds2), change(K1, Old1, M1, FIds2)|C0], C, H0, H, FIds2, Fixed)
            ;   %% several meanings: a key of one meaning taken, each other
                %% one a choice the knowledge base makes
                Pair = pair_choice(K1, M1s, K2, M2s, FIds2),
                findall(change(K, Old, M, FIds2), ( member(K-[M], [K1-M1s, K2-M2s]),
                                                    ( memberchk(fact(K, Old), Facts0) -> true ; Old = none ) ), Cs),
                findall(choice(K, Ms, FIds2, with(KO)), ( member(K-Ms-KO, [K1-M1s-K2, K2-M2s-K1]), Ms = [_, _|_] ), Hs),
                append(Cs, C0, C), append(H0, Hs, H), Fixed = []
            )
        ;   fr_triple(Make, Opened, Facts0, Goals, Targets, Guarded, Suspects, PI, C0, Res3)
        ->  (   Res3 = triple(K1, M1, K2, M2, K3, M3, FIds3)
            ->  %% (2.71.0) three facts at once
                findall(change(K, Old, M, FIds3),
                        ( member(K-M, [K3-M3, K2-M2, K1-M1]),
                          ( memberchk(fact(K, Old), Facts0) -> true ; Old = none ) ), Cs3),
                fr_set(Facts0, K1, M1, Fa3), fr_set(Fa3, K2, M2, Fb3), fr_set(Fb3, K3, M3, Facts3),
                append(Cs3, C0, C3),
                fr_rounds_after(R, Make, Opened, Facts3, Goals, Targets, Guarded, Suspects, PI,
                                C3, C, H0, H, FIds3, Fixed)
            ;   C = C0, H = H0, Fixed = []
            )
        ;   fr_quad(Make, Opened, Facts0, Goals, Targets, Guarded, Suspects, PI, C0,
                    quad(K1, M1, K2, M2, K3, M3, K4, M4, FIds4))
        ->  %% (2.84.0) four facts at once
            findall(change(K, Old, M, FIds4),
                    ( member(K-M, [K4-M4, K3-M3, K2-M2, K1-M1]),
                      ( memberchk(fact(K, Old), Facts0) -> true ; Old = none ) ), Cs4),
            fr_set(Facts0, K1, M1, Fa4), fr_set(Fa4, K2, M2, Fb4), fr_set(Fb4, K3, M3, Fc4), fr_set(Fc4, K4, M4, Facts4),
            append(Cs4, C0, C4),
            fr_rounds_after(R, Make, Opened, Facts4, Goals, Targets, Guarded, Suspects, PI,
                            C4, C, H0, H, FIds4, Fixed)
        ;   C = C0, H = H0, Fixed = []
        )
    ;   aggregate_all(max(N), member(score(N, _, _, _), Ss), Best),
        findall(K-M-FIds, member(score(Best, K, M, FIds), Ss), Bs),
        findall(K, member(K-_-_, Bs), BKs0), list_to_set(BKs0, BKs),
        (   BKs = [K1], findall(M, member(K1-M-_, Bs), [M1]), memberchk(K1-M1-FIds1, Bs)
        ->  ( memberchk(fact(K1, Old), Facts0) -> true ; Old = none ),
            fr_set(Facts0, K1, M1, Facts1),
            fr_rounds_after(R, Make, Opened, Facts1, Goals, Targets, Guarded, Suspects, PI,
                            [change(K1, Old, M1, FIds1)|C0], C, H0, H, FIds1, Fixed)
        ;   findall(choice(K, Ms, FIds), ( member(K, BKs), findall(M, member(K-M-_, Bs), Ms),
                                           memberchk(K-_-FIds, Bs) ), New),
            append(H0, New, H), C = C0, Fixed = []
        )
    ).

%% the next round after a change that fixed FIds: those targets guarded
fr_rounds_after(R, Make, Opened, Facts1, Goals, Targets, Guarded, Suspects, PI, C1, C, H0, H, FIds, Fixed) :-
    exclude([Id-_]>>memberchk(Id, FIds), Targets, Targets1),
    findall(Id-Rq, ( member(Id-Rq, Targets), memberchk(Id, FIds) ), NewG),
    append(Guarded, NewG, Guarded1),
    R1 is R - 1,
    fr_rounds(R1, Make, Opened, Facts1, Goals, Targets1, Guarded1, Suspects, PI, C1, C, H0, H, Fixed1),
    append(FIds, Fixed1, Fixed).

%% (2.69.0) the best pair where it is one: two suspects' candidates, or a
%% candidate and a meaning of a key its facts leave open. Where the best
%% pairs are every meaning of a few of one key with every one of a few of
%% another, pair_choice(K1, Meanings1, K2, Meanings2, Fixed): a key of one
%% meaning taken, the other the knowledge base's choice (run L's attempt
%% 2: `symbol_thread_handle' an integer or a number test, with
%% `isTextAtom' true or an atom, atomic or callable test, fix all three)
fr_pair(Make, Opened, Facts0, Goals, Targets, Guarded, Suspects, PI, C0, Pair) :-
    findall(K-M, ( member(K-Ms, Suspects), is_list(Ms), \+ memberchk(change(K, _, _, _), C0),
                   member(M, Ms), \+ memberchk(fact(K, M), Facts0) ), Singles),
    findall(K-M-K2o-Ms2, ( Opened \== none, member(K-M, Singles), fr_set(Facts0, K, M, F1),
                           catch(call(Opened, F1, K2o-Ms2), _, fail), K2o \== K ), Opens),
    findall(p(A, MA, B, MB), ( member(A-MA, Singles), member(B-MB, Singles), A @< B ), Ps1),
    findall(p(A, MA, B, MB), ( member(A-MA-B-MBs, Opens), member(MB, MBs) ), Ps2),
    append(Ps2, Ps1, Ps0),
    length(Ps0, NP), ( NP > 400 -> length(Ps, 400), append(Ps, _, Ps0) ; Ps = Ps0 ),
    findall(score(N, A, MA, B, MB, F),
            ( member(p(A, MA, B, MB), Ps), fr_set(Facts0, A, MA, Fa),
              fr_try(Make, Fa, B, MB, Goals, Targets, Guarded, PI, F),
              length(F, N), N > 0 ),
            Ss),
    Ss \== [],
    aggregate_all(max(N), member(score(N, _, _, _, _, _), Ss), Best),
    findall(s(A, MA, B, MB, F), member(score(Best, A, MA, B, MB, F), Ss), Bs),
    Bs = [s(K1, _, K2, _, FIds)|_],
    forall(member(s(A, _, B, _, F), Bs), ( A == K1, B == K2, F == FIds )),
    findall(MA, member(s(_, MA, _, _, _), Bs), M1s0), list_to_set(M1s0, M1s),
    findall(MB, member(s(_, _, _, MB, _), Bs), M2s0), list_to_set(M2s0, M2s),
    forall(( member(MA, M1s), member(MB, M2s) ), memberchk(s(K1, MA, K2, MB, _), Bs)),
    (   M1s = [M1], M2s = [M2] -> Pair = pair(K1, M1, K2, M2, FIds)
    ;   Pair = pair_choice(K1, M1s, K2, M2s, FIds)
    ).

%% (2.71.0) THREE FACTS AT ONCE, where no pair fixes a target: three
%% suspects' candidates together, or a pair and a meaning of a key their
%% facts leave open, 400 triples at most (the triples with an opened key
%% first, of 100 pairs at most). The triple whose program fixes the most
%% targets, guarded goals kept, is taken where it is the only one; where
%% several fix as many, none is, and the knowledge base is asked as
%% before. Through 2.70.3 a fix of three facts was no candidate.
fr_triple(Make, Opened, Facts0, Goals, Targets, Guarded, Suspects, PI, C0, Res) :-
    findall(K-M, ( member(K-Ms, Suspects), is_list(Ms), \+ memberchk(change(K, _, _, _), C0),
                   member(M, Ms), \+ memberchk(fact(K, M), Facts0) ), Singles),
    findall(A-MA-B-MB, ( member(A-MA, Singles), member(B-MB, Singles), A @< B ), Pairs0),
    fr_first(100, Pairs0, Pairs),
    findall(t(A, MA, B, MB, Co, MC),
            ( Opened \== none, member(A-MA-B-MB, Pairs),
              fr_set(Facts0, A, MA, Fa), fr_set(Fa, B, MB, Fb),
              catch(call(Opened, Fb, Co-MCs), _, fail), Co \== A, Co \== B,
              member(MC, MCs) ), Ts2),
    findall(t(A, MA, B, MB, Co, MC),
            ( member(A-MA-B-MB, Pairs0), member(Co-MC, Singles), B @< Co ), Ts1),
    append(Ts2, Ts1, Ts0),
    fr_first(400, Ts0, Ts),
    findall(score(N, A, MA, B, MB, Co, MC, F),
            ( member(t(A, MA, B, MB, Co, MC), Ts),
              fr_set(Facts0, A, MA, Fa), fr_set(Fa, B, MB, Fb),
              fr_try(Make, Fb, Co, MC, Goals, Targets, Guarded, PI, F),
              length(F, N), N > 0 ),
            Ss),
    Ss \== [],
    aggregate_all(max(N), member(score(N, _, _, _, _, _, _, _), Ss), Best),
    %% (2.84.0) several best triples: `several', the knowledge base's
    %% (through 2.83.0 a failure, the same then)
    (   findall(s, member(score(Best, _, _, _, _, _, _, _), Ss), [_])
    ->  memberchk(score(Best, K1, M1, K2, M2, K3, M3, FIds), Ss),
        Res = triple(K1, M1, K2, M2, K3, M3, FIds)
    ;   Res = several
    ).

%% the first N of a list, or all of it
fr_first(N, L0, L) :-
    length(L0, Len),
    (   Len > N -> length(L, N), append(L, _, L0) ; L = L0 ).

%% a candidate's targets fixed, where its program is made and no guarded
%% goal answers otherwise
fr_try(Make, Facts0, K, M, Goals, Targets, Guarded, PI, FIds) :-
    fr_set(Facts0, K, M, Facts1),
    catch(call(Make, Facts1, P), _, fail),
    findall(Id, ( member(Id-Req, Targets), memberchk(g(Id, T), Goals),
                  fault_outcome(P, PI, T, O), fault_same(O, Req) ), FIds),
    forall(( member(Id-Req, Guarded), memberchk(g(Id, T), Goals) ),
           ( fault_outcome(P, PI, T, O), fault_same(O, Req) )).

fr_set(Facts0, K, M, Facts) :-
    (   memberchk(fact(K, _), Facts0)
    ->  maplist([F0, F]>>( F0 = fact(K, _) -> F = fact(K, M) ; F = F0 ), Facts0, Facts)
    ;   append(Facts0, [fact(K, M)], Facts)
    ).

%% fault_text(+Result, -Text): what the reference found, for the question
fault_text(fault([], [], _, _), '') :- !.
fault_text(fault(Changes, Choices, _, _), Text) :-
    findall(L, ( member(change(K, Old, New, Ids), Changes),
                 format(atom(L), '- `~w`: given `~q`; with `~q` the reasoning''s reference answers goals ~w as swipl does, and no other goal otherwise: the reasoning takes it', [K, Old, New, Ids]) ), L1),
    findall(L, ( member(choice(K, Ms, Ids), Choices),
                 findall(Q, ( member(M, Ms), format(atom(Q), '`~q`', [M]) ), Qs), atomic_list_concat(Qs, ', ', QT),
                 format(atom(L), '- `~w`: each of ~w makes the reasoning''s reference answer goals ~w as swipl does: give the one that is right', [K, QT, Ids]) ), L2),
    %% (2.69.0) a meaning of a pair: with the other key's meaning named here
    findall(L, ( member(choice(K, Ms, Ids, with(KO)), Choices),
                 findall(Q, ( member(M, Ms), format(atom(Q), '`~q`', [M]) ), Qs), atomic_list_concat(Qs, ', ', QT),
                 format(atom(L), '- `~w`: each of ~w, together with the meaning of `~w` named here, makes the reasoning''s reference answer goals ~w as swipl does (no single fact does): give the one that is right', [K, QT, KO, Ids]) ), L3),
    append([L1, L2, L3], Ls),
    atomic_list_concat(Ls, '\n', LT),
    format(atom(Text), '~n~n# What the reasoning found in its own reference~n~nThe reasoning ran the goals in its reference interpreter of the program, and tried the meanings each fact on the path to a wrong answer may have:~n~n~w', [LT]).

fr_program_error(program(K), K) :- !.
fr_program_error(program_error(K), K) :- !.
fr_program_error(cocolog_error(M), K) :- atom(M), sub_atom(M, 0, _, _, K).

%% (2.82.0; 2.88.0 reads the sources as C's tokens) the integers the
%% sources compare a key with: `K Op N' and `N Op K', Op one of == != <
%% > <= >=, N a decimal, hex or octal integer (2.88.0: through 2.87.0
%% decimal alone) or a char constant ('a', '\n', '\x80', '\0': 2.88.0), a
%% `-' before it where it is no operand's
fr_compare_consts(CText, K, Ns) :-
    fr_tokens(CText, Ts),
    findall(N, ( append(_, [id(K), op(Op)|R], Ts), fr_cmp_op(Op), fr_const_at(R, N)
               ; append(Pre, [op(Op), id(K)|_], Ts), fr_cmp_op(Op), fr_const_before(Pre, N)
               ), Ns0),
    sort(Ns0, Ns).

fr_cmp_op(Op) :- memberchk(Op, ['==', '!=', '<', '>', '<=', '>=']).

fr_const_at([int(N)|_], N).
fr_const_at([op('-'), int(N0)|_], N) :- N is -N0.

fr_const_before(Pre, N) :-
    append(Front, [int(N0)], Pre),
    (   append(F2, [op('-')], Front), \+ fr_operand_end(F2) -> N is -N0 ; N = N0 ).

%% the token before a `-' that makes it a subtraction
fr_operand_end(F) :- last(F, T), ( T = id(_) ; T = int(_) ; T = str(_) ; T == punct(')') ; T == punct(']') ), !.

%% (2.88.0) the strings the sources compare a key with: a call of
%% strcmp, strncmp, strcasecmp or streq of the key and a string literal,
%% either way round
fr_compare_strings(CText, K, Ss) :-
    fr_tokens(CText, Ts),
    findall(S, ( append(_, [id(F), punct('(')|R], Ts),
                 memberchk(F, [strcmp, strncmp, strcasecmp, streq]),
                 ( R = [id(K), punct(','), str(S)|_] ; R = [str(S), punct(','), id(K)|_] ) ), Ss0),
    sort(Ss0, Ss).

%% ---- C's tokens: names, integers (a char constant its code), strings,
%% operators and punctuation; comments and the preprocessor's lines
%% passed by
fr_tokens(Text, Ts) :-
    atom_codes(Text, Cs),
    phrase(fr_toks(Ts), Cs), !.
fr_tokens(_, []).

fr_toks(Ts) --> fr_skip, ( fr_tok(T) -> { Ts = [T|Ts1] }, fr_toks(Ts1) ; { Ts = [] } ).

fr_skip --> [C], { code_type(C, space) }, !, fr_skip.
fr_skip --> "/*", !, fr_block, fr_skip.
fr_skip --> "//", !, fr_line, fr_skip.
fr_skip --> "#", !, fr_line, fr_skip.
fr_skip --> [].

fr_block --> "*/", !.
fr_block --> [_], !, fr_block.
fr_block --> [].

fr_line --> "\n", !.
fr_line --> [_], !, fr_line.
fr_line --> [].

fr_tok(id(A)) --> [C], { fr_ident_start(C) }, !, fr_idrest(Cs), { atom_codes(A, [C|Cs]) }.
fr_tok(int(N)) --> "0", [X], { memberchk(X, [0'x, 0'X]) }, !, fr_hexes(Hs), { Hs \== [], fr_hex_value(Hs, 0, N) }, fr_isuffix.
fr_tok(int(N)) --> [D], { D >= 0'0, D =< 0'9 }, !, fr_decs(Ds), { fr_int_text([D|Ds], N) }, fr_isuffix.
fr_tok(int(N)) --> "'", !, fr_char_body(N), "'".
fr_tok(str(S)) --> "\"", !, fr_str_body(Cs), { string_codes(S, Cs) }.
fr_tok(op(O)) --> { member(O, ['<<=', '>>=', '==', '!=', '<=', '>=', '&&', '||', '->', '++', '--', '<<', '>>', '+=', '-=', '*=', '/=', '%=', '&=', '|=', '^=']), atom_codes(O, OCs) }, OCs, !.
fr_tok(op(O)) --> [C], { atom_codes('<>=!+-*/%&|^~?:', OpCs), memberchk(C, OpCs) }, !, { atom_codes(O, [C]) }.
fr_tok(punct(P)) --> [C], { atom_codes(P, [C]) }.

fr_idrest([C|Cs]) --> [C], { fr_ident_code(C) }, !, fr_idrest(Cs).
fr_idrest([]) --> [].

fr_decs([D|Ds]) --> [D], { D >= 0'0, D =< 0'9 }, !, fr_decs(Ds).
fr_decs([]) --> [].

fr_hexes([H|Hs]) --> [H], { code_type(H, xdigit(_)) }, !, fr_hexes(Hs).
fr_hexes([]) --> [].

fr_isuffix --> [C], { memberchk(C, [0'u, 0'U, 0'l, 0'L]) }, !, fr_isuffix.
fr_isuffix --> [].

fr_hex_value([], N, N).
fr_hex_value([H|Hs], N0, N) :- code_type(H, xdigit(W)), N1 is N0 * 16 + W, fr_hex_value(Hs, N1, N).

%% a decimal integer, or an octal one where it begins with 0
fr_int_text([0'0|Os], N) :- Os \== [], !, foldl([O, A0, A]>>( A is A0 * 8 + O - 0'0 ), Os, 0, N).
fr_int_text(Ds, N) :- number_codes(N, Ds).

%% a char constant's code: a plain char, or an escape
fr_char_body(N) --> "\\", !, fr_escape(N).
fr_char_body(N) --> [N], { N \== 0'' }.

fr_escape(N) --> [X], { memberchk(X, [0'x, 0'X]) }, !, fr_hexes(Hs), { Hs \== [], fr_hex_value(Hs, 0, N) }.
fr_escape(N) --> [O], { O >= 0'0, O =< 0'7 }, !, fr_octs(Os, 2), { foldl([D, A0, A]>>( A is A0 * 8 + D - 0'0 ), [O|Os], 0, N) }.
fr_escape(N) --> [C], { fr_escape_code(C, N) }.

fr_octs([O|Os], K) --> { K > 0 }, [O], { O >= 0'0, O =< 0'7 }, !, { K1 is K - 1 }, fr_octs(Os, K1).
fr_octs([], _) --> [].

fr_escape_code(0'n, 10). fr_escape_code(0't, 9). fr_escape_code(0'r, 13). fr_escape_code(0'a, 7).
fr_escape_code(0'b, 8). fr_escape_code(0'f, 12). fr_escape_code(0'v, 11). fr_escape_code(0'e, 27).
fr_escape_code(C, C) :- memberchk(C, [0'\\, 0'', 0'", 0'?]).

%% a string literal's codes, its escapes read
fr_str_body([]) --> "\"", !.
fr_str_body([N|Cs]) --> "\\", !, fr_escape(N), fr_str_body(Cs).
fr_str_body([C|Cs]) --> [C], fr_str_body(Cs).
%% (2.83.0) the redo from context C0: a try on a copy of the arguments,
%% the arguments unified with it, else the next context
fr_redo(_, _, _, _, _, T, T, 0, unknown) :- !.
fr_redo(C0, Args, P, F2, Hs, T0, T, K, O) :-
    copy_term(Args, Bs),
    append([C0|Bs], [C], As),
    fr_call(P, F2, As, Hs, T0, T1, Out),
    (   Out == succeeded
    ->  (   Args = Bs -> T = T1, O = succeeded
        ;   C == det -> T = T1, O = failed
        ;   integer(C) -> K1 is K - 1, fr_redo(C, Args, P, F2, Hs, T1, T, K1, O)
        ;   T = T1, O = unknown
        )
    ;   T = T1, fr_out(Out, O)
    ).

%% a function of the program called with the hosts and the tables
fr_call(P, Fn, Args, Hs, T0, T, Out) :-
    (   T0 == none -> Os = [hosts(Hs), tables_out(T)] ; Os = [hosts(Hs), tables(T0), tables_out(T)] ),
    program_call(P, Fn, Args, Os, Out).

%% (2.84.0) FOUR FACTS AT ONCE, where no triple fixes a target: four
%% suspects' candidates together, or a triple and a meaning of a key their
%% facts leave open, 400 quadruples at most (those with an opened key
%% first, of 100 triples at most). The quadruple whose program fixes the
%% most targets, guarded goals kept, is taken where it is the only one, as
%% a triple is. Through 2.83.0 a fix of four facts was no candidate.
fr_quad(Make, Opened, Facts0, Goals, Targets, Guarded, Suspects, PI, C0,
        quad(K1, M1, K2, M2, K3, M3, K4, M4, FIds)) :-
    findall(K-M, ( member(K-Ms, Suspects), is_list(Ms), \+ memberchk(change(K, _, _, _), C0),
                   member(M, Ms), \+ memberchk(fact(K, M), Facts0) ), Singles),
    TG = ( member(A0-MA0, Singles), member(B0-MB0, Singles), A0 @< B0, member(C1-MC1, Singles), B0 @< C1 ),
    once(findnsols(100, A0-MA0-B0-MB0-C1-MC1, TG, Triples)),
    findall(q(A, MA, B, MB, Cc, MC, D, MD),
            ( Opened \== none, member(A-MA-B-MB-Cc-MC, Triples),
              fr_set(Facts0, A, MA, Fa), fr_set(Fa, B, MB, Fb), fr_set(Fb, Cc, MC, Fc),
              catch(call(Opened, Fc, D-MDs), _, fail), \+ memberchk(D, [A, B, Cc]),
              is_list(MDs), member(MD, MDs) ), Qs2),
    QG = ( TG, member(D1-MD1, Singles), C1 @< D1 ),
    once(findnsols(400, q(A0, MA0, B0, MB0, C1, MC1, D1, MD1), QG, Qs1)),
    append(Qs2, Qs1, Qs0),
    fr_first(400, Qs0, Qs),
    findall(score(N, A, MA, B, MB, Cc, MC, D, MD, F),
            ( member(q(A, MA, B, MB, Cc, MC, D, MD), Qs),
              fr_set(Facts0, A, MA, Fa), fr_set(Fa, B, MB, Fb), fr_set(Fb, Cc, MC, Fc),
              fr_try(Make, Fc, D, MD, Goals, Targets, Guarded, PI, F),
              length(F, N), N > 0 ),
            Ss),
    Ss \== [],
    aggregate_all(max(N), member(score(N, _, _, _, _, _, _, _, _, _), Ss), Best),
    findall(s, member(score(Best, _, _, _, _, _, _, _, _, _), Ss), [_]),
    memberchk(score(Best, K1, M1, K2, M2, K3, M3, K4, M4, FIds), Ss).

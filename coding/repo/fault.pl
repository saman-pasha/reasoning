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
%% sleep/1; anything else is `unknown'. Its outcome is succeeded, failed,
%% raised(Formal), or unknown. Each host function of the program (the
%% target's predicates it calls) is modelled as one that succeeds and binds
%% what it leaves unbound to a fresh number.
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
%% for a name read as a truth, none, true and false. A candidate is good
%% where its program is made and checked clean, it makes at least one
%% target answer as swipl's, and no guarded goal answer otherwise. The
%% best is taken where it is one; where several are best, they are a
%% choice the knowledge base makes. Three rounds at most, each taking one
%% change.

:- module(fault, [fault_goals/4, fault_outcome/5, fault_kind/2, fault_same/2,
                  fault_suspects/5, fault_candidates/4, fault_search/7, fault_text/2]).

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
        nb_setval('$fr_fresh', 100),
        catch(fr_run(G, P, PI, Hs, none, _, O0), _, O0 = unknown),
        O = O0
    ;   O = unknown
    ).

fr_run(G, _, _, _, T, T, unknown) :- var(G), !.
fr_run((A, B), P, PI, Hs, T0, T, O) :- !,
    fr_run(A, P, PI, Hs, T0, T1, O1),
    (   O1 == succeeded -> fr_run(B, P, PI, Hs, T1, T, O) ; T = T1, O = O1 ).
fr_run(findall(_, G, _), P, PI, Hs, T0, T, O) :- !,
    fr_run(G, P, PI, Hs, T0, T, O1),
    (   O1 == failed -> O = succeeded ; O = O1 ).
fr_run(true, _, _, _, T, T, succeeded) :- !.
fr_run(sleep(_), _, _, _, T, T, succeeded) :- !.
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

%% a host of the target: it succeeds, and what it leaves unbound is a
%% fresh number
fr_host(Type, Args, V) :-
    term_variables(Args, Vs),
    maplist([X]>>( nb_getval('$fr_fresh', N), N1 is N + 1, nb_setval('$fr_fresh', N1), X = N ), Vs),
    (   Type == pred -> V = true
    ;   Type == bool -> V = true
    ;   Type == int -> nb_getval('$fr_fresh', N), N1 is N + 1, nb_setval('$fr_fresh', N1), V = N
    ;   V = true
    ).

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
    call(Make, Facts0, P0),
    fault_goals(P0, PI, Goals, O0),
    findall(Id-Req, ( member(Id-Cur-Req0, Measured), memberchk(Id-O, O0), fault_kind(Cur, CK),
                      fault_same(O, CK), fault_kind(Req0, Req) ), Cal),
    findall(Id-Req, ( member(Id-Req, Cal), memberchk(Id-O, O0), \+ fault_same(O, Req) ), Targets),
    findall(Id-Req, ( member(Id-Req, Cal), memberchk(Id-O, O0), fault_same(O, Req) ), Guarded),
    findall(Id, member(Id-_, Targets), TIds),
    fr_rounds(3, Make, Facts0, Goals, Targets, Guarded, Suspects, PI, [], Changes, [], Choices, Fixed),
    Result = fault(Changes, Choices, Fixed, TIds).

fr_rounds(0, _, _, _, _, _, _, _, C, C, H, H, []) :- !.
fr_rounds(_, _, _, _, [], _, _, _, C, C, H, H, []) :- !.
fr_rounds(R, Make, Facts0, Goals, Targets, Guarded, Suspects, PI, C0, C, H0, H, Fixed) :-
    findall(score(N, K, M, FIds),
            ( member(K-Ms, Suspects), \+ memberchk(change(K, _, _, _), C0),
              member(M, Ms), \+ memberchk(fact(K, M), Facts0),
              fr_try(Make, Facts0, K, M, Goals, Targets, Guarded, PI, FIds),
              length(FIds, N), N > 0 ),
            Ss),
    (   Ss == []
    ->  C = C0, H = H0, Fixed = []
    ;   aggregate_all(max(N), member(score(N, _, _, _), Ss), Best),
        findall(K-M-FIds, member(score(Best, K, M, FIds), Ss), Bs),
        findall(K, member(K-_-_, Bs), BKs0), list_to_set(BKs0, BKs),
        (   BKs = [K1], findall(M, member(K1-M-_, Bs), [M1]), memberchk(K1-M1-FIds1, Bs)
        ->  ( memberchk(fact(K1, Old), Facts0) -> true ; Old = none ),
            fr_set(Facts0, K1, M1, Facts1),
            exclude([Id-_]>>memberchk(Id, FIds1), Targets, Targets1),
            findall(Id-Rq, ( member(Id-Rq, Targets), memberchk(Id, FIds1) ), NewG),
            append(Guarded, NewG, Guarded1),
            R1 is R - 1,
            fr_rounds(R1, Make, Facts1, Goals, Targets1, Guarded1, Suspects, PI,
                      [change(K1, Old, M1, FIds1)|C0], C, H0, H, Fixed1),
            append(FIds1, Fixed1, Fixed)
        ;   findall(choice(K, Ms, FIds), ( member(K, BKs), findall(M, member(K-M-_, Bs), Ms),
                                           memberchk(K-_-FIds, Bs) ), New),
            append(H0, New, H), C = C0, Fixed = []
        )
    ).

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
    append(L1, L2, Ls),
    atomic_list_concat(Ls, '\n', LT),
    format(atom(Text), '~n~n# What the reasoning found in its own reference~n~nThe reasoning ran the goals in its reference interpreter of the program, and tried the meanings each fact on the path to a wrong answer may have:~n~n~w', [LT]).

fr_program_error(program(K), K) :- !.
fr_program_error(program_error(K), K) :- !.
fr_program_error(cocolog_error(M), K) :- atom(M), sub_atom(M, 0, _, _, K).

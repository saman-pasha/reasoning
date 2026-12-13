%% coding/plan/derive.pl -- METHOD B (since 2.8.0): a task made a program
%% by the REASONING, with the language model as a knowledge base alone.
%%
%%     program_derive(+Task, -Result)
%%     program_derive(+Task, +Options, -Result)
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
%%      (round `derive_repair'), `repairs' times at most for each.
%%
%% The model gives no JSON, no kind's name and no list of functions: it
%% defines one meaning at a time, and the program's parts are the ones
%% the reasoning found. Result is the form of program_plan/3's:
%% planned(Program, Sheets, Log) or failed(Faults, Log), Log a list of
%% round(derive(Concept) | derive_repair(Concept), Faults), the faults of
%% the answer as it was read, and round(check, Faults), the faults the
%% check of the whole program found, before the questions they start.
%% Options:
%%   name(N)        the program's name (task)
%%   repairs(R)     questions again about one concept, at most (2)
%%   questions(Q)   questions in all, at most (40)
%%   edges(E)       as program_plan/3's
%%
%% A stub for a test is reason_live_stub(Key, derive, Reply) (or
%% derive_repair), Key a part of the question: `THE CONCEPT TO
%% DEFINE:\nname' names the concept the question is about.

:- use_module('coding/plan/sheet.pl').
:- use_module('coding/plan/ask.pl').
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
    (   pla_model
    ->  (   dv_task_signature(Task, Sig)
        ->  Sig = sig(F, Ps, _), length(Ps, N), W = w(F, N, root(Sig))
        ;   W = w('$root', _, root(none))
        ),
        dv_loop(dv(Task, Name-E, R, none, [], [W], Q, [], []), Result)
    ;   Result = failed(['no model'], [])
    ).

%% ---- the loop ------------------------------------------------------------------------
%%
%% dv(Task, Name-Edges, Repairs, Root, Known, Agenda, Questions, Log, Tried):
%% Root the task's concept's name once known; Known [c(Name, Sig, Answer,
%% Def)] in the order they were defined; Agenda [w(Name, Arity, Use)];
%% Tried [Name-K], the repairs asked of each concept.

dv_loop(dv(T, NE, R, Root, Known, [W|Ws], Q, Log, Tried), Result) :- !,
    W = w(N, _, _),
    (   N \== '$root', memberchk(c(N, _, _, _), Known)
    ->  dv_loop(dv(T, NE, R, Root, Known, Ws, Q, Log, Tried), Result)
    ;   dv_ask(dv(T, NE, R, Root, Known, Ws, Q, Log, Tried), W, none, top(Result))
    ).
dv_loop(dv(T, NE, R, Root, Known, [], Q, Log, Tried), Result) :-
    dv_check(Root, Known, NE, Outcome),
    (   Outcome = ok(Program, Sheets)
    ->  Result = planned(Program, Sheets, Log)
    ;   Outcome = faults(Fs),
        append(Log, [round(check, Fs)], Log1),
        dv_group(Fs, Root, Known, Groups),
        dv_repairs(Groups, dv(T, NE, R, Root, Known, [], Q, Log1, Tried), Result)
    ).

%% Each concept with faults asked again, in the order the concepts were
%% defined; then the loop goes on (a new concept a repair names is on the
%% agenda).
dv_repairs([], S, Result) :-
    dv_loop(S, Result).
dv_repairs([N-Fs|Gs], S0, Result) :-
    S0 = dv(_, _, R, Root, Known, _, _, Log, Tried),
    (   memberchk(N-K, Tried) -> true ; K = 0 ),
    (   K >= R
    ->  Result = failed(Fs, Log)
    ;   memberchk(c(N, Sig, Ans, _), Known),
        dv_use(N, Root, Known, Sig, Use),
        Sig = sig(_, Ps, _), length(Ps, Ar),
        dv_ask(S0, w(N, Ar, Use), prev(Ans, Fs), cont(Gs, Result))
    ).

%% One question: asked, read, and the concept kept or asked again.
dv_ask(dv(T, NE, R, Root, Known, Ws, Q, Log, Tried), W, Prev, Then) :-
    W = w(N, _, _),
    (   Q =< 0
    ->  dv_done(Then, failed(['the questions ran out before every concept was defined'], Log))
    ;   derive_prompt(System),
        dv_question(T, Known, W, Prev, User),
        (   Prev == none -> Round = derive(N) ; Round = derive_repair(N) ),
        Round =.. [RN|_],
        Q1 is Q - 1,
        (   lv_ask(RN, System, User, Reply)
        ->  dv_read(Reply, W, Known, C, Fs),
            (   N == '$root', Fs == [], C = c(CN0, _, _, _)
            ->  Said = derive(CN0)
            ;   Said = Round
            ),
            append(Log, [round(Said, Fs)], Log1),
            dv_tried(N, Prev, Tried, Tried1, K),
            (   Fs == []
            ->  C = c(CN, _, _, def(_, _, _, _, Calls, _)),
                dv_replace(Known, C, Known1),
                ( Root == none -> Root1 = CN ; Root1 = Root ),
                dv_wants(Calls, CN, C, Known1, Ws, Ws1),
                dv_next(Then, dv(T, NE, R, Root1, Known1, Ws1, Q1, Log1, Tried1))
            ;   K >= R
            ->  dv_done(Then, failed(Fs, Log1))
            ;   dv_ask(dv(T, NE, R, Root, Known, Ws, Q1, Log1, Tried1), W, prev(Reply, Fs), Then)
            )
        ;   append(Log, [round(Round, ['the model gave no reply'])], Log1),
            dv_done(Then, failed(['the model gave no reply'], Log1))
        )
    ).

dv_next(cont(Gs, Result), S) :- dv_repairs(Gs, S, Result).
dv_next(top(Result), S) :- dv_loop(S, Result).

dv_done(cont(_, Result), Result).
dv_done(top(Result), Result).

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
%% the agenda: on the agenda, last, each with the concept that uses it.
dv_wants(Calls, _, C, Known, Ws0, Ws) :-
    C = c(_, Sig, _, def(_, _, _, _, _, Line)),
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

%% ---- the check ----------------------------------------------------------------------

%% The concepts the task's concept reaches, made sheets, then the program
%% built, checked, its facts run by the reference, and its edges: the
%% faults of each, or the program.
dv_check(Root, Known, Name-E, Outcome) :-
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
                ( E = steps(N) -> EO = [steps(N)] ; EO = [] ),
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
    plan_sheet(J, S, Fs0),
    findall(Txt, ( member(X1, Fs0), format(atom(Txt), '~w: ~w', [N, X1]) ), Faults).

dv_param_json(P, T, Ranges, [name-P, type-T|MM]) :-
    (   memberchk(range(P, Lo, Hi), Ranges)
    ->  findall(K-V, ( member(K-V, [min-Lo, max-Hi]), V \== any ), MM)
    ;   MM = []
    ).

dv_fact_json(fact(_, As, value(V)), json([args-As, value-V])).
dv_fact_json(fact(_, As, raised(K)), json([args-As, raise-K])).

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

%% ---- the questions ------------------------------------------------------------------

dv_question(Task, Known, W, Prev, User) :-
    dv_known_text(Known, KT),
    dv_want_text(W, WT),
    (   Prev = prev(Ans, Fs)
    ->  findall(L, ( member(F, Fs), format(atom(L), '- ~w', [F]) ), Ls),
        atomic_list_concat(Ls, '\n', FT),
        format(atom(User),
               'TASK:~n~w~n~nKNOWN CONCEPTS:~n~w~n~nTHE CONCEPT TO DEFINE:~n~w~n~nYOUR LAST ANSWER FOR IT:~n~w~n~nTHE RULES FOUND THESE FAULTS:~n~w~n~nAnswer with all the lines for this concept again, with each fault corrected. Where a fact and the definition disagree, decide from the MEANING which of the two is wrong, and correct that one.',
               [Task, KT, WT, Ans, FT])
    ;   format(atom(User),
               'TASK:~n~w~n~nKNOWN CONCEPTS:~n~w~n~nTHE CONCEPT TO DEFINE:~n~w~n~nAnswer with the lines.',
               [Task, KT, WT])
    ).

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
    dv_lines(Reply, Tagged),
    W = w(N0, Ar0, Use),
    findall(F, dv_read_fault(Tagged, Use, F), F0),
    (   F0 \== []
    ->  Faults = F0
    ;   dv_signature(Tagged, Use, Sig, F1),
        (   F1 \== []
        ->  Faults = F1
        ;   Sig = sig(N, Ps, _),
            length(Ps, Ar),
            (   N0 \== '$root', N \== N0
            ->  format(atom(F2), 'SIGNATURE: the concept is ~w, not ~w', [N0, N]), Faults = [F2]
            ;   nonvar(Ar0), Ar \== Ar0
            ->  format(atom(F2), 'SIGNATURE: ~w takes ~d input(s) where it is used, not ~d', [N, Ar0, Ar]), Faults = [F2]
            ;   N \== N0, memberchk(c(N, _, _, _), Known)
            ->  format(atom(F2), 'SIGNATURE: ~w is a concept known already; give the task\'s function a name of its own', [N]), Faults = [F2]
            ;   dv_definition_line(Tagged, Line),
                dv_definition(Line, Sig, Comp, Calls0, F3),
                findall(Fr, ( member(range-T, Tagged), dv_range(T, Ps, Fr) ), Rs),
                findall(Fr, ( member(Fr, Rs), Fr \= range(_, _, _) ), F4),
                findall(Fr, ( member(Fr, Rs), Fr = range(_, _, _) ), Ranges),
                findall(Rq, ( member(refuses-T, Tagged), dv_refuses(T, Rq) ), Rq0),
                findall(Rq, ( member(Rq, Rq0), Rq \= refuses(_, _) ), F5),
                findall(Rq, ( member(Rq, Rq0), Rq = refuses(_, _) ), Requires),
                findall(Fa, ( member(fact-T, Tagged), dv_fact(T, N, Fa) ), Fa0),
                findall(Fa, ( member(Fa, Fa0), Fa \= fact(_, _, _), Fa \== other ), F6),
                findall(Fa, ( member(Fa, Fa0), Fa = fact(N, _, _) ), Facts),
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
                append([F3, F4, F5, F6, F8], Faults),
                C = c(N, Sig, Reply, def(Comp, Requires, Ranges, Facts, Calls, Line))
            )
        )
    ).

dv_self(N, N/_).

dv_read_fault(Tagged, _, F) :-
    \+ memberchk(definition-_, Tagged),
    F = 'the answer has no DEFINITION: line'.
dv_read_fault(Tagged, _, F) :-
    findall(x, member(definition-_, Tagged), [_, _|_]),
    F = 'the answer has more than one DEFINITION: line; give one definition'.

dv_definition_line(Tagged, Line) :-
    memberchk(definition-Line, Tagged).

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
    (   L == ''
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
                   refuses-'REFUSES:', fact-'FACT:']),
    atom_length(W, N),
    sub_atom(L, 0, N, _, W0),
    upcase_atom(W0, W),
    !,
    sub_atom(L, N, _, 0, T0),
    dv_trim(T0, Text).

%% The signature: the task's, or the SIGNATURE: line of the reply.
dv_signature(_, root(Sig), Sig, []) :- Sig \== none, !.
dv_signature(Tagged, _, Sig, Faults) :-
    (   memberchk(signature-T, Tagged)
    ->  (   dv_parse_signature(T, Sig)
        ->  Faults = []
        ;   format(atom(F), 'SIGNATURE: `~w\' is no signature name(param: TYPE, ...) -> TYPE', [T]),
            Faults = [F]
        )
    ;   Faults = ['the answer has no SIGNATURE: line']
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
    ->  Comp = Comp0,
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
%% of its formulas (each rewritten from English, below).
dv_form(R, json([kind-count, var-V, from-A, to-B, where-C]), [A, B, C]) :-
    dv_starts(R, 'the number of ', R1), !,
    dv_range_of(R1, V, A, B0),
    dv_find_top(B0, ' such that ', B1, C1),
    dv_e(B1, B), dv_e(C1, C).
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
    dv_range_of(R3, V, A, B0), dv_e(B0, B),
    dv_e(T0, T1),
    ( Wrap == list -> format(atom(T), '[~w]', [T1]) ; T = T1 ).
dv_form(R, json([kind-first, var-V, from-A, to-B, where-C, Else]), Texts) :-
    dv_starts(R, 'the least ', R1),
    \+ dv_starts(R1, 'of ', _), !,
    dv_range_of(R1, V, A, B0),
    dv_find_top(B0, ' such that ', B1, R2),
    dv_e(B1, B),
    dv_find_top(R2, ', or ', C1, O0),
    dv_e(C1, C),
    (   dv_starts(O0, 'it raises ', O1),
        dv_find_top(O1, ' if there is none', K0, _)
    ->  dv_trim(K0, K), Else = otherwise_raise-K, Texts = [A, B, C]
    ;   dv_find_top(O0, ' if there is none', O1, _),
        dv_e(O1, O), Else = otherwise-O, Texts = [A, B, C, O]
    ).
dv_form(R, json([kind-Kind, var-V, from-A, to-B, where-C]), [A, B, C]) :-
    dv_starts(R, 'true when ', R1),
    member(Q-Kind, [' for every '-all, ' for some '-any]),
    dv_find_top(R1, Q, C1, R2), !,
    dv_range_of(R2, V, A, B0),
    dv_e(B0, B), dv_e(C1, C).
dv_form(R, json([kind-formula, value-E]), Texts) :-
    (   dv_find_top(R, ' when ', _, _)
    ->  dv_split_top(R, ',', Parts),
        append(Cases0, [Last0], Parts),
        Cases0 \== [],
        (   dv_starts(Last0, 'and ', L1) -> true ; L1 = Last0 ),
        dv_find_top(L1, ' otherwise', E0, Tail), dv_trim(Tail, ''),
        dv_e(E0, Else),
        maplist(dv_case, Cases0, Cases),
        dv_cases_text(Cases, Else, E),
        findall(X, ( member(Ca-Cb, Cases), member(X, [Ca, Cb]) ), Ts0),
        append(Ts0, [Else], Texts)
    ;   dv_e(R, E), Texts = [E]
    ).

dv_case(T0, E-C) :-
    dv_find_top(T0, ' when ', E0, C0),
    dv_e(E0, E), dv_e(C0, C).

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
    dv_e(A0, A).

%% `Start with x = E, y = E. While C, x becomes E, y becomes E. HEAD is E'
dv_iterate(Rest, Head, json([kind-iterate, state-States, while-C, update-Updates, result-Res]), Texts, Faults) :-
    (   dv_split_top(Rest, '. ', [S0, W0, R0])
    ->  dv_split_top(S0, ',', SPs),
        findall(json([name-X, start-E]), ( member(P, SPs), dv_assign(P, ' = ', X, E) ), States),
        length(SPs, NS), length(States, NS1),
        (   dv_starts(W0, 'while ', W1), dv_find_top(W1, ',', C0, U0)
        ->  dv_e(C0, C),
            dv_split_top(U0, ',', UPs),
            findall(json([name-X, value-E]), ( member(P, UPs), dv_assign(P, ' becomes ', X, E) ), Updates),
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
        ;   NU1 =:= NU
        ->  UF = []
        ;   findall(F, ( member(P, UPs), \+ dv_assign(P, ' becomes ', _, _), dv_trim(P, PT),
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

dv_assign(P0, Sep, X, E) :-
    dv_trim(P0, P1),
    (   dv_starts(P1, 'and ', P) -> true ; P = P1 ),
    dv_find_top(P, Sep, X0, E0),
    dv_trim(X0, X),
    dv_is_name(X),
    dv_e(E0, E).

%% A formula's text: trimmed, and English rewritten as the formula
%% language's signs (outside the strings).
dv_e(T0, T) :-
    dv_trim(T0, T1),
    dv_english(T1, T).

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
    format(atom(F), 'DEFINITION: the formula `~w\' does not read: ~w', [T, M]).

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
                  code, substring, char, str, int]).

%% `p is from A to B.', `p is at least A.', `p is at most B.'
dv_range(T0, Ps, R) :-
    dv_strip_dot(T0, T),
    (   dv_find_top(T, ' is ', P0, R0),
        dv_trim(P0, P),
        memberchk(P-_, Ps)
    ->  (   dv_starts(R0, 'from ', R1), dv_find_top(R1, ' to ', A0, B0),
            dv_number(A0, A), dv_number(B0, B)
        ->  R = range(P, A, B)
        ;   dv_starts(R0, 'at least ', A0), dv_number(A0, A)
        ->  R = range(P, A, any)
        ;   dv_starts(R0, 'at most ', B0), dv_number(B0, B)
        ->  R = range(P, any, B)
        ;   format(atom(R), 'RANGE: `~w\' is not `P is from A to B.\' with two numbers', [T0])
        )
    ;   format(atom(R), 'RANGE: `~w\' does not name a parameter', [T0])
    ).

%% A text with each run of white space made one space, and none at its
%% ends.
dv_trim(T0, T) :-
    atom_codes(T0, Cs0),
    dv_trim_codes(Cs0, start, Cs),
    atom_codes(T, Cs).

dv_trim_codes([], _, []).
dv_trim_codes([C|Cs], St, Out) :-
    (   code_type(C, space)
    ->  ( St == text -> St1 = gap ; St1 = St ),
        dv_trim_codes(Cs, St1, Out)
    ;   St == gap
    ->  Out = [32, C|Out1], dv_trim_codes(Cs, text, Out1)
    ;   Out = [C|Out1], dv_trim_codes(Cs, text, Out1)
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
            catch(json_parse(AT, As), _, fail),
            is_list(As)
        ->  dv_trim(R1, R2),
            (   dv_starts(R2, 'is ', V0), catch(json_parse(V0, V), _, fail)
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

derive_prompt(System) :-
    findall(Ls, dv_prompt_lines(_, Ls), Lss),
    append(Lss, Lines),
    atomic_list_concat(Lines, '\n', System).

dv_prompt_lines(1, [
'You answer questions about the MEANING of one concept at a time, for a task that a program is to do. You do not write code and you do not design the program: rules read your definitions, find the other concepts that each one uses, ask you about each of those in turn, and write the code.',
'',
'Answer with these lines and nothing else, each line beginning with its tag:',
'SIGNATURE: name(param: TYPE, ...) -> TYPE',
'    only where the question asks for it',
'DEFINITION: the concept\'s definition, in one of the forms below',
'RANGE: param is from A to B.',
'    one line for each parameter whose values the task limits (for a string or a list, A and B are its least and greatest length); none where the task allows any value of the type',
'REFUSES: it raises NAME when CONDITION.',
'    one line for each kind of input that the concept refuses, in the order they are tested, before the definition',
'FACT: name(arg, ...) is VALUE.    or    FACT: name(arg, ...) raises NAME.',
'    4 to 8 facts for the function that the task asks for, 2 to 5 for another concept; each argument and value as JSON: a string in double quotes, a list in square brackets, true, false',
''
    ]).

dv_prompt_lines(2, [
'THE FORMS OF A DEFINITION. H is the head, the name and the parameters as in the signature: name(a, b).',
'H is E.',
'H is E1 when C1, E2 when C2, and E3 otherwise.',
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
'v, x and y are NAMES: lower-case letters, digits and _, a letter first (i, node, keys_left). In a range, A and B are both included, and v counts up by 1. v must not be the name of a parameter. A state can have the name of a parameter: it then starts from the parameter.',
''
    ]).

dv_prompt_lines(3, [
'E, C, A, B and S are FORMULAS: numbers (a point or an exponent makes a float), true, false, strings in single quotes (\'abc\', with \\\' for a quote and \\\\ for a backslash), lists in square brackets ([1, 2, 3]), the parameters, the variable, the states, + - * /, quot, rem, == != < <= > >=, and, or, not, parentheses, abs(x), float(x), trunc(x), the string and list calls below, and calls of concepts. Write no apostrophe outside a string.',
'These English words may stand for signs: is greater than, is less than, is at least, is at most, is equal to, is not, is, plus, minus, times.',
'/ always gives a float. quot is an int division that truncates toward zero. rem is its remainder, with the sign of the left side. trunc makes a float an int, toward zero.',
'A value can be: if C then A else B, in brackets.',
'Do not use // % = && || ! ** or calls of min or max.',
'',
'A CONCEPT THAT A DEFINITION NEEDS: write it as a call, name(args), with a new name of lower-case words joined by _ that says what it is (count_divisors(n), tree_height(nodes, i)). The rules ask you about each such concept next. A concept that is known already keeps its name and its meaning. A concept must not have the name of a call of the formulas (len, get, set, insert, append, remove, sublist, abs, float, trunc, code, substring, char, str, int), and must not call itself.',
''
    ]).

dv_prompt_lines(4, [
'A TYPE is int, float, bool, string, or list(T) with T a TYPE (a list of lists is list(list(int))). An int has 64 bits: a result past it raises int_overflow. A float is a double. A division by zero raises zero_division.',
'STRINGS: a + b puts string b after string a. == != < <= > >= compare two strings in the order of their code points. len(s) is the number of characters. code(s, i) is the code point of the character at index i (index_error outside 0 to len(s) - 1). substring(s, i, j) is the characters from index i to index j, i included and j not. char(n) is the string of the one character with code point n (invalid_code where n is no code point). str(n) is the decimal text of an int. int(s) is the int of a string that is an optional - and the digits 0 to 9 (not_a_number for any other string). A string and a number do not mix.',
'LISTS: [a, b, c] is a list, and [] is the empty list. All the elements of a list have one type. xs[i] (or get(xs, i)) is the element at index i, from 0. len(xs) is the number of elements. set(xs, i, v) is xs with the element at index i made v. insert(xs, i, v) is xs with v put at index i. append(xs, v) is xs with v put last. remove(xs, i) is xs without the element at index i. sublist(xs, i, j) is the elements from index i to index j, i included and j not. Each raises index_error for an index outside the list. a + b is list b after list a. == and != compare two lists. No call changes a list: each gives a new list.',
'A TREE or a graph is a list of nodes: each node is a list, and a node refers to another node by its index in the list of nodes. Keep one representation of a structure in all its concepts: the known concepts show it.',
'',
'THE CHECK: the rules run each function on the edges of its ranges (the ends, and values such as 0, -1, 2^31 and 2^63 - 1 inside them; for a string or a list, the empty one, short ones, and the first fact\'s made as long as the ends). Each such input must give its outcome within a million steps; for a range of large numbers, a definition that halves or divides, not one that counts through the range. An int_overflow, float_overflow, zero_division, index_error, invalid_code or not_a_number of the function that the task asks for must be in a fact, where the task means it.',
'FACTS: find the outcome of each fact from the MEANING of the concept, not from your definition: the facts are the check of the definition. Include the edge cases (zero, negative values, the empty string, the empty list, the smallest inputs) and each error that the concept raises.'
    ]).

%% tools/logic/roundtrip.pl -- the reverse-engineering measure (since
%% 1.212.0; STATUS.md, THE REVERSE-ENGINEERING GOAL): how many of
%% cocolog's definitions go Cocolog -> IR -> English -> IR -> Cocolog and
%% come back the same.
%%
%%     COCOLOG_LIBRARY="$(dirname "$PWD"):$PWD/../cocolog/library" \
%%         ../cocolog/cocolog -s tools/logic/roundtrip.pl [-- [FILE] [jobs=N] [table=OUT]]
%%
%% FILE is corpus/cocolog/defs.pl unless named (tools/logic/defs.pl writes
%% it from cocolog's sources: a cocolog_def/6 fact a clause, or a mode line
%% of a predicate written in C). Each goes the way of library(reasoning/
%% code) (since 1.213.0):
%%
%%   ir     its text read as a term, and that term made sentences of the
%%          IR (code_ir/2: the clause, and a sentence a compound in it);
%%   said   each sentence written in English (typology_write/3);
%%   read   each English sentence read into the IR again
%%          (typology_read/3, its first reading);
%%   back   those sentences made a term again (code_clause/2);
%%   same   that term the same as the input: a variant of it (=@=), every
%%          name and number in its place, and its text, written quoted,
%%          read back as the same term.
%%
%% A clause's stage is the last it passes (none: its text read as no
%% term, or it made no IR); a predicate is the same where every clause of
%% it is. Each step is given 8 000 000 inferences (each sentence its own).
%% Prints the clauses and predicates of each tier and of each stage, and
%% the sources the commonest stages of failure come from. jobs=N reads the
%% clauses in N child processes at once (as tools/logic/prose.pl does);
%% table=OUT writes a line a clause: source, predicate, its place, stage,
%% the English (or none) and the term that came back (or none), its
%% variables named as the English names them, tab between.
%%
%% dataset=OUT writes THE DATASET (since 1.214.0; STATUS.md's step 5): a
%% line a predicate of a tier (its clauses, or a builtin's modes: length/2
%% has both) every line of which came back the same, in the
%% corpus's order -- its English (each clause's sentences, clause after
%% clause, a space between two sentences: code_sentences/2 and
%% code_split/2 cut it again), its Cocolog (each clause as it came back,
%% `.' after it, a space between two), its tier, its source and its
%% predicate, tab between.
%%
%% English -> IR and IR -> English are typology.pl's and are not changed by
%% this goal: what changes is Cocolog -> IR and IR -> Cocolog (code.pl).
%% Through 1.212.0 the way was logic.pl's level 2 (cocolog_read/2,
%% logic_write/3, logic_read/3, cocolog_write/2), which no clause of the
%% corpus came back the same through.

:- use_module(library(reasoning/typology)).
:- use_module(library(reasoning/code)).
:- use_module(library(process)).
:- use_module(library(os)).
:- use_module(library(stream)).

:- dynamic rt_self/1, cocolog_def/6, cocolog_op/4, rt_op_was/3.
:- prolog_load_context(file, F), assertz(rt_self(F)).

main :-
    current_prolog_flag(argv, [_|Args0]),
    ( append(_, ['--'|Args], Args0) -> true ; Args = Args0 ),
    rt_args(Args, 'corpus/cocolog/defs.pl', F, 1, Jobs, none, Table, none, Part, none, Out),
    ( member(A, Args), atom_concat('dataset=', DS, A) -> true ; DS = none ),
    nb_setval(rt_dataset, DS),
    rt_load(F, Defs),
    (   Part = K/N
    ->  typology_load(english),
        rt_part(Defs, K, N, Out)
    ;   Jobs > 1
    ->  rt_jobs(F, Jobs, Defs, Recs),
        rt_report(F, Defs, Recs, Table)
    ;   typology_load(english),
        rt_all(Defs, Recs),
        rt_report(F, Defs, Recs, Table)
    ).

rt_args([], F, F, J, J, T, T, P, P, O, O).
rt_args([A|As], F0, F, J0, J, T0, T, P0, P, O0, O) :-
    (   atom_concat('jobs=', V, A) -> atom_number(V, J1), rt_args(As, F0, F, J1, J, T0, T, P0, P, O0, O)
    ;   atom_concat('table=', V, A) -> rt_args(As, F0, F, J0, J, V, T, P0, P, O0, O)
    ;   atom_concat('part=', V, A) -> term_to_atom(P1, V), rt_args(As, F0, F, J0, J, T0, T, P1, P, O0, O)
    ;   atom_concat('out=', V, A) -> rt_args(As, F0, F, J0, J, T0, T, P0, P, V, O)
    ;   atom_concat('dataset=', _, A) -> rt_args(As, F0, F, J0, J, T0, T, P0, P, O0, O)
    ;   rt_args(As, A, F, J0, J, T0, T, P0, P, O0, O)
    ).

%% The corpus's clauses, d(Tier, Source, PI, N, Opts, Text) each, in its order.
rt_load(F, Defs) :-
    retractall(cocolog_def(_, _, _, _, _, _)), retractall(cocolog_op(_, _, _, _)),
    open(F, read, In), rt_facts(In), close(In),
    findall(d(T, S, PI, N, O, X), cocolog_def(T, S, PI, N, O, X), Defs).

rt_facts(In) :-
    read_term(In, T, []),
    (   T == end_of_file -> true
    ;   ( T = (:- _) -> true ; assertz(T) ), rt_facts(In)
    ).

rt_all(Defs, Recs) :-
    findall(R, ( member(D, Defs), rt_rec(D, R) ), Recs).

%% A clause's record: r(Stage, English, Cocolog).
rt_rec(d(_, S, _, _, Opts, Text), r(Stage, En, Co)) :-
    rt_ops(S, on),
    (   memberchk(double_quotes(DQ), Opts) -> set_prolog_flag(double_quotes, DQ) ; true ),
    catch(rt_stages(Text, Stage, En, Co), _, ( Stage = none, En = none, Co = none )),
    set_prolog_flag(double_quotes, codes),
    rt_ops(S, off), !.
rt_rec(_, r(none, none, none)).

%% A source's operators stand for its clauses alone: what stood for each
%% name and kind before is put back after them (op(0, ...) took away the
%% system's `:=').
rt_ops(S, on) :-
    forall(cocolog_op(S, P, T, N),
           (   rt_op_kind(T, K),
               findall(P0-T0, ( current_op(P0, T0, N), rt_op_kind(T0, K) ), Was),
               asserta(rt_op_was(T, N, Was)),
               catch(op(P, T, N), _, true) )).
rt_ops(_, off) :-
    forall(retract(rt_op_was(T, N, Was)),
           (   catch(op(0, T, N), _, true),
               forall(member(P0-T0, Was), catch(op(P0, T0, N), _, true)) )).

rt_op_kind(T, prefix) :- memberchk(T, [fy, fx]), !.
rt_op_kind(T, postfix) :- memberchk(T, [xf, yf]), !.
rt_op_kind(_, infix).

rt_stages(Text, Stage, En, Co) :-
    (   catch(read_term_from_atom(Text, Clause, []), _, fail),
        rt_limit(once(code_ir(Clause, IRs)))
    ->  (   maplist([IR, S]>>rt_limit(once(typology_write(english, IR, S))), IRs, Ss)
        ->  atomic_list_concat(Ss, ' ', En),
            (   maplist([S, IR]>>rt_limit(once(typology_read(english, S, IR))), Ss, IRs2)
            ->  (   rt_limit(once(code_clause(IRs2, C, Ns)))
                ->  rt_text(C, Ns, Co),
                    ( rt_same(Co, C, Clause) -> Stage = same ; Stage = back )
                ;   Stage = read, Co = none
                )
            ;   Stage = said, Co = none
            )
        ;   Stage = ir, En = none, Co = none
        )
    ;   Stage = none, En = none, Co = none
    ).

%% The term written quoted, its variables named as the English names them
%% (code_clause/3), a rule `Head :- Body' with a space around the operator
%% (as defs.pl writes it).
rt_text(C, Ns, Co) :-
    Os = [quoted(true), variable_names(Ns), spacing(next_argument)],
    Ps = [priority(1199)|Os],
    (   nonvar(C), C = (H :- B), nonvar(H) -> format(atom(Co), '~W :- ~W', [H, Ps, B, Ps])
    ;   format(atom(Co), '~W', [C, Os])
    ).

%% The term that came back is a variant of the input, and so is its text
%% read back.
rt_same(Co, C, Clause) :-
    C =@= Clause,
    catch(read_term_from_atom(Co, C2, []), _, fail),
    C2 =@= Clause.

rt_terms(In, Ts) :-
    read_term(In, T, []), ( T == end_of_file -> Ts = [] ; Ts = [T|Ts1], rt_terms(In, Ts1) ).

rt_limit(G) :-
    catch(call_with_inference_limit(G, 8000000, R), _, fail),
    R \== inference_limit_exceeded.

%% ---- the report ----------------------------------------------------------------

rt_stage_order([none, ir, said, read, back, same]).

rt_report(F, Defs, Recs, Table) :-
    length(Defs, N),
    format("~w clauses (~w)~n", [N, F]),
    forall(member(T, [tier1, tier2, builtin]), rt_tier(T, Defs, Recs)),
    rt_tier(all, Defs, Recs),
    format("the stage each clause reached:~n", []),
    rt_stage_order(Os),
    forall(member(St, Os),
           (   aggregate_all(count, member(r(St, _, _), Recs), C),
               format("  ~w ~w~n", [St, C]) )),
    format("where the clauses that do not come back the same come from, the commonest first:~n", []),
    findall(S-St, ( nth1(I, Defs, d(_, S, _, _, _, _)), nth1(I, Recs, r(St, _, _)), St \== same ), Ss0),
    msort(Ss0, Ss1), clumped(Ss1, Cs), sort(2, @>=, Cs, Cs1),
    forall(( nth1(K, Cs1, S1-C1), K =< 12 ), format("  ~w ~w~n", [C1, S1])),
    ( Table == none -> true ; rt_table(Table, Defs, Recs) ),
    nb_getval(rt_dataset, DS),
    ( DS == none -> true ; rt_dataset(DS, Defs, Recs) ).

rt_tier(T, Defs, Recs) :-
    findall(S-PI-St, ( nth1(I, Defs, d(T0, S, PI, _, _, _)), ( T == all -> true ; T0 == T ),
                       nth1(I, Recs, r(St, _, _)) ), Xs),
    length(Xs, NC),
    aggregate_all(count, member(_-_-same, Xs), NS),
    findall(S-PI, member(S-PI-_, Xs), Ps0), sort(Ps0, Ps), length(Ps, NP),
    aggregate_all(count, ( member(S-PI, Ps), \+ ( member(S-PI-St, Xs), St \== same ) ), NPS),
    format("~w: clauses ~w, the same ~w; predicates ~w, every clause the same ~w~n", [T, NC, NS, NP, NPS]).

rt_table(Table, Defs, Recs) :-
    open(Table, write, O),
    forall(nth1(I, Defs, d(_, S, PI, N, _, _)),
           ( nth1(I, Recs, r(St, En, Co)), format(O, "~w\t~q\t~w\t~w\t~w\t~w~n", [S, PI, N, St, En, Co]) )),
    close(O).

%% The dataset: a line a predicate whose every line is the same, the
%% predicates in the order their first lines stand.
rt_dataset(File, Defs, Recs) :-
    findall(K-(I-x(T, N, En, Co)),
            ( nth1(I, Defs, d(T, S, PI, N, _, _)), nth1(I, Recs, r(St, En0, Co)),
              K = T-S-PI, ( St == same -> En = En0 ; En = none ) ),
            KRs),
    keysort(KRs, Sorted),
    rt_groups(Sorted, Groups),
    findall(I0-(K-Rs), ( member(K-Rs, Groups), Rs = [I0-_|_] ), Firsts0),
    keysort(Firsts0, Firsts),
    open(File, write, O),
    forall(( member(_-(_-S-PI-Rs), Firsts), \+ member(_-x(_, _, none, _), Rs) ),
           (   Rs = [_-x(T, _, _, _)|_],
               findall(E, member(_-x(_, _, E, _), Rs), Es), atomic_list_concat(Es, ' ', En),
               findall(C, ( member(_-x(_, _, _, C0), Rs), atom_concat(C0, '.', C) ), Cs),
               atomic_list_concat(Cs, ' ', Co),
               format(O, "~w\t~w\t~w\t~w\t~q~n", [En, Co, T, S, PI]) )),
    close(O).

%% K-V pairs sorted by K, grouped: K-[V, ...] each, the Vs in their order.
rt_groups([], []).
rt_groups([K-V|KVs], [K-[V|Vs]|Gs]) :-
    rt_same_key(K, KVs, Vs, Rest),
    rt_groups(Rest, Gs).

rt_same_key(K, [K1-V|KVs], [V|Vs], Rest) :- K1 == K, !, rt_same_key(K, KVs, Vs, Rest).
rt_same_key(_, Rest, [], Rest).

%% ---- the children -------------------------------------------------------------

%% A child's part: the clauses whose number (from 0) modulo N is K, each
%% record i(Number, Record) written to Out.
rt_part(Defs, K, N, Out) :-
    open(Out, write, O),
    forall(( nth0(I, Defs, D), I mod N =:= K ),
           ( rt_rec(D, R), writeq(O, i(I, R)), write(O, '.\n') )),
    close(O).

rt_jobs(F, N, Defs, Recs) :-
    rt_self(Self), current_prolog_flag(executable, Exe),
    os_tmp(Tmp), os_pid(Pid), N1 is N - 1,
    findall(K-Out, ( between(0, N1, K), format(atom(Out), '~w/roundtrip_~w_~w.txt', [Tmp, Pid, K]) ), Parts),
    findall(K-P, ( member(K-Out, Parts),
                   format(atom(Cmd), 'exec ~q -s ~q -- ~q part=~w/~w out=~q', [Exe, Self, F, K, N, Out]),
                   proc_spawn(Cmd, P) ), Pids),
    forall(member(K-P, Pids), ( proc_wait(P, 86400000, X), ( X == 0 -> true ; format(user_error, "part ~w exited ~w~n", [K, X]), fail ) )),
    findall(I-R, ( member(_-Out, Parts), rt_read(Out, Is), member(i(I, R), Is) ), IRs0),
    forall(member(_-Out, Parts), delete_file(Out)),
    keysort(IRs0, IRs), pairs_values(IRs, Recs),
    length(Defs, L), length(Recs, L).

rt_read(File, Ts) :-
    open(File, read, In), rt_terms(In, Ts), close(In).

%% tools/logic/natural.pl -- the dataset's natural English (since 1.215.0;
%% STATUS.md, THE REVERSE-ENGINEERING GOAL, steps 5 and 6): each row of
%% corpus/cocolog/dataset.tsv said as library(reasoning/explain) says a
%% Cocolog program, beside the frame English the round trip writes.
%%
%%     COCOLOG_LIBRARY="$(dirname "$PWD"):$PWD/../cocolog/library" \
%%         ../cocolog/cocolog -s tools/logic/natural.pl -- [jobs=N]
%%             [dataset=FILE] [out=OUT] [clauses=CLAUSES]
%%
%% FILE is corpus/cocolog/dataset.tsv (five columns, as tools/logic/
%% roundtrip.pl's dataset= writes it), OUT the same file with a sixth
%% column, the natural English (FILE itself unless named), and CLAUSES
%% corpus/cocolog/clauses.tsv unless named: a row a clause, the network's
%% pairs --
%%
%%     natural English, Cocolog, frame English, tier, source, predicate, N
%%
%% tab between. A clause of tier 1 or 2 is explain_text/3's paragraph for
%% it (the first clause of a predicate also the sentence of its arguments,
%% where explain says one); a builtin's line is explain_mode/3's sentence.
%% The Cocolog is the clause as the dataset holds it, its variables named
%% as both Englishes name them. Each row is read with its source's
%% operators (corpus/cocolog/defs.pl's cocolog_op/4), and explained within
%% 200 000 000 inferences: a row past that, or one explain says nothing
%% for, has `none' for its natural English and no clause rows.

:- use_module(library(reasoning/typology)).
:- use_module(library(reasoning/code)).
:- use_module(library(reasoning/explain)).
:- use_module(library(process)).
:- use_module(library(os)).
:- use_module(library(stream)).

:- dynamic nt_self/1, cocolog_def/6, cocolog_op/4, nt_op_was/3.
:- prolog_load_context(file, F), assertz(nt_self(F)).

main :-
    current_prolog_flag(argv, [_|Args0]),
    ( append(_, ['--'|Args], Args0) -> true ; Args = Args0 ),
    nt_opt(Args, 'dataset=', 'corpus/cocolog/dataset.tsv', DS),
    nt_opt(Args, 'out=', DS, Out),
    nt_opt(Args, 'clauses=', 'corpus/cocolog/clauses.tsv', CF),
    nt_opt(Args, 'jobs=', '1', JA), atom_number(JA, Jobs),
    nt_opt(Args, 'part=', none, PA),
    nt_opt(Args, 'records=', none, RF),
    nt_load_ops('corpus/cocolog/defs.pl'),
    nt_rows(DS, Rows),
    (   PA \== none
    ->  term_to_atom(K/N, PA), typology_load(english),
        nt_part(Rows, K, N, RF)
    ;   (   Jobs > 1
        ->  nt_jobs(DS, Jobs, Rows, Recs)
        ;   typology_load(english), findall(R, ( member(Row, Rows), nt_rec(Row, R) ), Recs)
        ),
        nt_write(Rows, Recs, Out, CF)
    ).

nt_opt(Args, P, Def, V) :- ( member(A, Args), atom_concat(P, V0, A) -> V = V0 ; V = Def ).

nt_load_ops(F) :-
    retractall(cocolog_op(_, _, _, _)),
    open(F, read, In), nt_ops_in(In), close(In).

nt_ops_in(In) :-
    read_term(In, T, []),
    (   T == end_of_file -> true
    ;   ( T = cocolog_op(_, _, _, _) -> assertz(T) ; true ), nt_ops_in(In)
    ).

%% The dataset's rows: row(English, Cocolog, Tier, Source, PI), PI its text.
nt_rows(File, Rows) :-
    read_file_to_codes(File, Cs), atom_codes(A, Cs),
    atomic_list_concat(Ls, '\n', A),
    findall(row(E, C, T, S, P), ( member(L, Ls), L \== '', atomic_list_concat([E, C, T, S, P|_], '\t', L) ), Rows).

%% ---- a row --------------------------------------------------------------------------

%% r(Natural, Clauses): Clauses c(Natural, Cocolog, Frame) a clause, or
%% r(none, []).
nt_rec(row(En, Co, T, S, _), R) :-
    nt_ops(S, on),
    (   catch(nt_rec_(En, Co, T, R0), _, fail) -> R = R0 ; R = r(none, []) ),
    nt_ops(S, off), !.
nt_rec(_, r(none, [])).

nt_rec_(En, Co, T, r(Nat, Cls)) :-
    code_sentences(En, Ss), code_split(Ss, Groups),
    maplist(nt_clause, Groups, Clauses),
    findall(X, member(x(_, X, _), Clauses), Xs), atomic_list_concat(Xs, ' ', Co1),
    Co1 == Co,
    (   T == builtin
    ->  maplist([x(C, _, _), P]>>explain_mode(english, C, P), Clauses, Ps)
    ;   nt_limit(explain_text(english, Co, E)),
        atomic_list_concat(Ps0, '\n\n', E),
        maplist(nt_flat, Ps0, Ps1),
        length(Clauses, NC), length(Ps1, NP),
        (   NP =:= NC -> Ps = Ps1
        ;   NP =:= NC + 1, Ps1 = [A, P1|Rest] -> atomic_list_concat([A, P1], ' ', P1A), Ps = [P1A|Rest]
        )
    ),
    atomic_list_concat(Ps, ' ', Nat),
    findall(c(P, X, F), ( nth1(I, Clauses, x(_, X, F)), nth1(I, Ps, P) ), Cls).

%% A clause's sentences: its term, its text as the dataset writes it, and
%% its frame English.
nt_clause(Ss, x(C, X, F)) :-
    code_read(english, Ss, C, Ns),
    code_text(C, Ns, X),
    atomic_list_concat(Ss, ' ', F).

%% A paragraph on one line: no tab, no newline.
nt_flat(P0, P) :-
    atomic_list_concat(Ws, '\n', P0), atomic_list_concat(Ws, ' ', P1),
    atomic_list_concat(Ts, '\t', P1), atomic_list_concat(Ts, ' ', P).

nt_limit(G) :-
    call_with_inference_limit(G, 200000000, R), R \== inference_limit_exceeded.

%% A source's operators stand for its rows alone (as in roundtrip.pl).
nt_ops(S, on) :-
    forall(cocolog_op(S, P, T, N),
           (   nt_op_kind(T, K),
               findall(P0-T0, ( current_op(P0, T0, N), nt_op_kind(T0, K) ), Was),
               asserta(nt_op_was(T, N, Was)),
               catch(op(P, T, N), _, true) )).
nt_ops(_, off) :-
    forall(retract(nt_op_was(T, N, Was)),
           (   catch(op(0, T, N), _, true),
               forall(member(P0-T0, Was), catch(op(P0, T0, N), _, true)) )).

nt_op_kind(T, prefix) :- memberchk(T, [fy, fx]), !.
nt_op_kind(T, postfix) :- memberchk(T, [xf, yf]), !.
nt_op_kind(_, infix).

%% ---- the files ------------------------------------------------------------------------

nt_write(Rows, Recs, Out, CF) :-
    open(Out, write, O),
    forall(nth1(I, Rows, row(E, C, T, S, P)),
           ( nth1(I, Recs, r(N, _)), format(O, "~w\t~w\t~w\t~w\t~w\t~w~n", [E, C, T, S, P, N]) )),
    close(O),
    open(CF, write, O2),
    forall(( nth1(I, Rows, row(_, _, T, S, P)), nth1(I, Recs, r(_, Cls)), nth1(K, Cls, c(N, X, F)) ),
           format(O2, "~w\t~w\t~w\t~w\t~w\t~w\t~w~n", [N, X, F, T, S, P, K])),
    close(O2),
    length(Rows, NR),
    aggregate_all(count, member(r(none, _), Recs), NN),
    aggregate_all(sum(L), ( member(r(_, Cls), Recs), length(Cls, L) ), NC),
    format("~d rows, ~d with natural English, ~d none; ~d clause rows~n", [NR, NR - NN, NN, NC]),
    forall(( nth1(I, Rows, row(_, _, T, S, P)), nth1(I, Recs, r(none, _)) ), format("  none: ~w ~w ~w~n", [T, S, P])).

%% ---- the children (as tools/logic/roundtrip.pl's) ------------------------------------

nt_part(Rows, K, N, Out) :-
    open(Out, write, O),
    forall(( nth0(I, Rows, Row), I mod N =:= K ),
           ( nt_rec(Row, R), writeq(O, i(I, R)), write(O, '.\n') )),
    close(O).

nt_jobs(DS, N, Rows, Recs) :-
    nt_self(Self), current_prolog_flag(executable, Exe),
    os_tmp(Tmp), os_pid(Pid), N1 is N - 1,
    findall(K-Out, ( between(0, N1, K), format(atom(Out), '~w/natural_~w_~w.txt', [Tmp, Pid, K]) ), Parts),
    findall(K-P, ( member(K-Out, Parts),
                   format(atom(Cmd), 'exec ~q -s ~q -- dataset=~q part=~w/~w records=~q', [Exe, Self, DS, K, N, Out]),
                   proc_spawn(Cmd, P) ), Pids),
    forall(member(K-P, Pids), ( proc_wait(P, 86400000, X), ( X == 0 -> true ; format(user_error, "part ~w exited ~w~n", [K, X]), fail ) )),
    findall(I-R, ( member(_-Out, Parts), nt_read(Out, Is), member(i(I, R), Is) ), IRs0),
    forall(member(_-Out, Parts), delete_file(Out)),
    keysort(IRs0, IRs), pairs_values(IRs, Recs),
    length(Rows, L), length(Recs, L).

nt_read(File, Ts) :-
    open(File, read, In), nt_terms(In, Ts), close(In).

nt_terms(In, Ts) :-
    read_term(In, T, []), ( T == end_of_file -> Ts = [] ; Ts = [T|Ts1], nt_terms(In, Ts1) ).

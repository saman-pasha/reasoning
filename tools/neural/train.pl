%% tools/neural/train.pl -- trains library(reasoning/neural)'s network on
%% lexicon/prose-read.tsv and writes its rows (since 1.191.0).
%%
%%     COCOLOG_LIBRARY="$(dirname "$PWD"):$PWD/../cocolog/library" \
%%         ../cocolog/cocolog -s tools/neural/train.pl -- [out=neural.rows] [steps=N]
%%             [batch=N] [lr=R] [d=D] [layers=E/D] [dropout=P] [eval=K] [test=yes]
%%             [pairs=FILE] [text=code] [lmax=L] [tmax=T] [name=NAME]
%%
%% pairs=, text=code, lmax= and tmax= (since 1.215.0) train the network
%% that writes Cocolog: pairs=corpus/cocolog/clauses.tsv text=code
%% name=code (library(reasoning/neural)'s text(code); STATUS.md, THE
%% REVERSE-ENGINEERING GOAL, step 6); name= is the model's name (neural
%% unless given).
%%
%% Trains under the name `neural' (neural_train/2, verbose), then writes the
%% rows neural_pretrained/1 consults (neural_export/2) to out= (neural.rows
%% beside the library unless named), and with test=yes reads the held-out
%% test lines (5 % of the pairs, by a hash of the sentence) and prints the
%% exact and complete fractions.

:- use_module(library(reasoning/neural)).

main :-
    current_prolog_flag(argv, [_|Args]),
    nt_arg(Args, 'out=', 'neural.rows', Out),
    nt_arg(Args, 'name=', neural, Name),
    nt_arg(Args, 'pairs=', 'lexicon/prose-read.tsv', PF),
    findall(O, ( member(A, Args), nt_option(A, O) ), Opts),
    get_time(T0),
    neural_train(Name, [verbose(true), pairs_file(PF)|Opts]),
    get_time(T1), Dt is T1 - T0,
    format("trained in ~0f s~n", [Dt]),
    neural_export(Name, Out),
    format("wrote ~w~n", [Out]),
    (   memberchk('test=yes', Args)
    ->  neural_load(Name, M),
        neural_pairs(PF, Ps), neural_split(Ps, _, _, Test),
        neural_evaluate(M, Test, report(Ex, Co, N)),
        format("test: ~d lines, exact ~4f, complete ~4f~n", [N, Ex, Co])
    ;   true
    ).

nt_arg(Args, P, Def, V) :- ( member(A, Args), atom_concat(P, V, A) -> true ; V = Def ).

nt_option(A, steps(N)) :- atom_concat('steps=', V, A), atom_number(V, N).
nt_option(A, lmax(N)) :- atom_concat('lmax=', V, A), atom_number(V, N).
nt_option(A, tmax(N)) :- atom_concat('tmax=', V, A), atom_number(V, N).
nt_option(A, text(K)) :- atom_concat('text=', K, A).
nt_option(A, seed(N)) :- atom_concat('seed=', V, A), atom_number(V, N).
nt_option(A, batch(N)) :- atom_concat('batch=', V, A), atom_number(V, N).
nt_option(A, lr(N)) :- atom_concat('lr=', V, A), atom_number(V, N).
nt_option(A, d(N)) :- atom_concat('d=', V, A), atom_number(V, N).
nt_option(A, eval(N)) :- atom_concat('eval=', V, A), atom_number(V, N).
nt_option(A, dropout(N)) :- atom_concat('dropout=', V, A), atom_number(V, N).
nt_option(A, layers(E, Dc)) :- atom_concat('layers=', V, A), atomic_list_concat([E0, D0], '/', V), atom_number(E0, E), atom_number(D0, Dc).

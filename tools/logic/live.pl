%% tools/logic/live.pl -- the sentences the library does not read, asked
%% of a model some at a time, each answer kept once (since 1.180.0).
%%
%%     COCOLOG_LIBRARY="$(dirname "$PWD"):$PWD/../cocolog/library" \
%%         ../cocolog/cocolog --embed KB -s tools/logic/live.pl -- \
%%             [FILE] [from=I] [to=J] [batch=N] [lang=L] [price=IN/OUT] [report]
%%             [export=OUT] [import=IN]
%%
%% FILE is lexicon/prose-unread.tsv unless named (tools/logic/split.pl
%% writes it): a sentence a line, anything after a tab passed by. Lines I
%% to J (from 1; all unless named) of language L (english unless named)
%% are read in live mode, batch=N sentences in one call of the model (10
%% unless named), by library(reasoning/live)'s reason_live_typology/2:
%% the template rows of the words no table has, the IR and the Cocolog,
%% each kept where it reads and writes back. A sentence the store has an
%% answer for (reason_live_asked/3) is passed by, so a store asks each
%% sentence once however often the tool runs; under `--embed KB' (or the
%% server) the answers are written into the store when the process ends,
%% so a run of the lines in parts keeps each part's. The model is live
%% mode's (REASON_LIVE_KEY, REASON_LIVE_MODEL, ...), or a test's stub.
%%
%% A sentence the grammar reads into an IR level 2 has a Cocolog for is
%% not sent and nothing is saved for it (each batch line counts them).
%% Prints a line a batch, then the counts of the lines: answered (the IR
%% from the grammar, the rows, the model, or none; the Cocolog from level
%% 2, the model, or none), the calls and tokens of this process, and their
%% price in dollars at IN and OUT dollars a million input and output tokens
%% (2/10 unless named). `report' asks nothing: it counts what the store
%% holds for the lines, and writes each answered line, the sentence, the
%% IR's and the Cocolog's sources, and the two texts written back, to the
%% output. export=OUT writes every answer the store holds, of any
%% sentence -- reason_live_row/2, reason_live_ir/3, reason_live_code/3 and
%% reason_live_asked/3 facts -- to OUT, a term a line, and asks nothing
%% (after import=IN where both are named); import=IN reads such
%% a file into the store, each sentence's answers where the store has no
%% answer for the sentence and each row where the store does not have it,
%% and asks nothing: so stores filled apart, a process each, become one.
%% lexicon/prose-live.pl is such a file: the answers of the 2 883 lines of
%% lexicon/prose-unread.tsv, which import=lexicon/prose-live.pl puts into
%% a store with no call.

:- use_module(library(reasoning/reason)).
:- use_module(library(reasoning/typology)).
:- use_module(library(reasoning/logic)).
:- use_module(library(reasoning/live)).

main :-
    current_prolog_flag(argv, [_|Args]),
    lt_args(Args, o('lexicon/prose-unread.tsv', 1, inf, 10, english, 2, 10, ask), o(F, From, To, B, L, PIn, POut, Mode)),
    read_file_to_codes(F, Codes), atom_codes(Text, Codes),
    atomic_list_concat(Lines0, '\n', Text),
    exclude(==(''), Lines0, Lines1),
    findall(S, ( nth1(I, Lines1, Line), I >= From, ( To == inf -> true ; I =< To ),
                 atomic_list_concat([S|_], '\t', Line) ), Ss),
    (   lt_import_arg(Args, In)
    ->  lt_import(In)
    ;   lt_export_arg(Args, _)
    ->  true
    ;   lt_main(Args, F, Ss, B, L, PIn, POut, Mode)
    ),
    (   lt_export_arg(Args, Out) -> lt_export(Out) ; true ).

lt_main(_, _, Ss, B, L, PIn, POut, Mode) :-
    typology_load(L),
    (   Mode == report
    ->  lt_report(L, Ss, yes)
    ;   reason_set_mode(live),
        reason_live_stats_reset,
        exclude(lt_asked(L), Ss, Open),
        length(Ss, NS), length(Open, NO),
        format("lines ~d, not asked yet ~d, ~d a call~n", [NS, NO, B]),
        flush_output,
        lt_batches(Open, B, L, 1),
        reason_set_mode(static),
        lt_report(L, Ss, no),
        reason_live_stats(St),
        memberchk(calls-Calls, St), memberchk(prompt_tokens-PT, St), memberchk(completion_tokens-CT, St),
        memberchk(typology_read-NRead, St),
        Dollars is (PT * PIn + CT * POut) / 1000000,
        format("read by the grammar with their Cocolog, so not asked: ~d~n", [NRead]),
        format("calls ~d, input tokens ~d, output tokens ~d, $~4f~n", [Calls, PT, CT, Dollars])
    ).

lt_import_arg(Args, In) :- member(A, Args), atom_concat('import=', In, A), !.
lt_export_arg(Args, Out) :- member(A, Args), atom_concat('export=', Out, A), !.

%% Every answer the store holds, a term a line.
lt_export(Out) :-
    open(Out, write, S, [encoding(utf8)]),
    forall(( member(G, [reason_live_row(_, _), reason_live_ir(_, _, _), reason_live_code(_, _, _),
                        reason_live_asked(_, _, _)]),
             call(G) ),
           format(S, "~q.~n", [G])),
    close(S),
    aggregate_all(count, reason_live_asked(_, _, _), N),
    format("exported the answers of ~d sentences to ~w~n", [N, Out]).

%% A file of answers into the store: a sentence's, where the store has
%% none for it; a row, where the store does not have it.
lt_import(In) :-
    open(In, read, S, [encoding(utf8)]),
    read_term(S, T0, []),
    lt_import_terms(S, T0, Ts),
    close(S),
    findall(L-X, ( member(reason_live_asked(L, X, _), Ts), \+ reason_live_asked(L, X, _) ), New0),
    sort(New0, New),
    forall(( member(T, Ts), lt_import_take(T, New) ), assertz(T)),
    length(New, NN),
    aggregate_all(count, reason_live_asked(_, _, _), NA),
    format("imported the answers of ~d sentences; the store has ~d~n", [NN, NA]).

lt_import_terms(_, end_of_file, []) :- !.
lt_import_terms(S, T, [T|Ts]) :- read_term(S, T1, []), lt_import_terms(S, T1, Ts).

lt_import_take(reason_live_row(L, R), _) :- !, \+ reason_live_row(L, R).
lt_import_take(T, New) :-
    T =.. [_, L, X|_],
    memberchk(L-X, New).

lt_args([], O, O).
lt_args([A|As], o(F, Fr, T, B, L, PI, PO, M), O) :-
    (   atom_concat('from=', V, A) -> atom_number(V, X), lt_args(As, o(F, X, T, B, L, PI, PO, M), O)
    ;   atom_concat('to=', V, A) -> atom_number(V, X), lt_args(As, o(F, Fr, X, B, L, PI, PO, M), O)
    ;   atom_concat('batch=', V, A) -> atom_number(V, X), lt_args(As, o(F, Fr, T, X, L, PI, PO, M), O)
    ;   atom_concat('lang=', V, A) -> lt_args(As, o(F, Fr, T, B, V, PI, PO, M), O)
    ;   atom_concat('price=', V, A) -> atomic_list_concat([I0, O0], '/', V), atom_number(I0, I1), atom_number(O0, O1),
        lt_args(As, o(F, Fr, T, B, L, I1, O1, M), O)
    ;   A == report -> lt_args(As, o(F, Fr, T, B, L, PI, PO, report), O)
    ;   ( atom_concat('export=', _, A) ; atom_concat('import=', _, A) ) -> lt_args(As, o(F, Fr, T, B, L, PI, PO, M), O)
    ;   lt_args(As, o(A, Fr, T, B, L, PI, PO, M), O)
    ).

lt_asked(L, S) :- reason_live_asked(L, S, _).

lt_batches([], _, _, _).
lt_batches(Ss, B, L, K) :-
    Ss \== [],
    lt_first(B, Ss, Batch, Rest),
    lt_stat(typology_read, R0),
    reason_live_typology(L, Batch),
    lt_stat(typology_read, R1),
    include(lt_asked(L), Batch, Done),
    length(Batch, NB), length(Done, ND0),
    NR is R1 - R0, ND is ND0 + NR,
    format("batch ~d: ~d sentences, ~d answered, ~d of them read by the grammar with no call~n", [K, NB, ND0, NR]),
    flush_output,
    K1 is K + 1,
    (   ND == 0, \+ reason_live_ready
    ->  format("no model to ask: stopped~n", [])
    ;   lt_batches(Rest, B, L, K1)
    ).

lt_stat(K, V) :- reason_live_stats(St), memberchk(K-V, St).

lt_first(N, Xs, Ys, Rest) :-
    (   length(Xs, Len), Len =< N -> Ys = Xs, Rest = []
    ;   length(Ys, N), append(Ys, Rest, Xs)
    ).

%% The counts of the lines' answers; with Each, a line an answered one.
lt_report(L, Ss, Each) :-
    length(Ss, N),
    findall(W, ( member(S, Ss), reason_live_asked(L, S, W) ), Ws),
    length(Ws, NA),
    findall(F, member(live(F, _, _, _), Ws), Fs), msort(Fs, Fs1), clumped(Fs1, FC),
    findall(C, member(live(_, C, _, _), Ws), Cs), msort(Cs, Cs1), clumped(Cs1, CC),
    aggregate_all(count, ( member(live(F1, C1, _, _), Ws), F1 \== none, C1 \== none ), Both),
    aggregate_all(count, reason_live_row(L, _), NR),
    format("lines ~d, answered ~d, with an IR and a Cocolog ~d~n", [N, NA, Both]),
    format("the IR from: ~w~n", [FC]),
    format("the Cocolog from: ~w~n", [CC]),
    format("rows kept: ~d~n", [NR]),
    (   Each == yes
    ->  forall(( member(S, Ss), reason_live_asked(L, S, live(F2, C2, T1, T2)) ),
               format("~w\t~w\t~w\t~w\t~w~n", [S, F2, C2, T1, T2]))
    ;   true
    ).

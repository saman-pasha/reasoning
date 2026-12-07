%% tools/mine/measure.pl -- what the corpus's sentences DO (since 1.217.0;
%% library(reasoning/mine)): every IR of the two sets mined, and the count
%% of each family and act.
%%
%%     COCOLOG_LIBRARY="$(dirname "$PWD"):$PWD/../cocolog/library" \
%%         ../cocolog/cocolog -s tools/mine/measure.pl -- [out=FILE]
%%
%% The IRs are lexicon/prose-read.tsv's (the reader's, a line a sentence)
%% and lexicon/prose-live.pl's reason_live_ir/3 rows for a sentence the
%% reader has no row for (the model's, checked). A sentence of lexicon/
%% prose.txt is the first set's, one of lexicon/prose16k.txt the second's.
%% With out=FILE each sentence's row goes to FILE: the sentence, its set,
%% the family, the act and the first action's name, tab between (several
%% parts: each part's, joined by `+').
%%
%% Every IR has a result; a shape no rule knows is `unknown', and the
%% measure names the first ten such shapes.

:- use_module(library(reasoning/typology)).
:- use_module(library(reasoning/mine)).
:- use_module(library(assoc)).

main :-
    current_prolog_flag(argv, [_|Args]),
    ( member(A, Args), atom_concat('out=', Out, A) -> true ; Out = none ),
    typology_load(english),
    empty_assoc(E0),
    mm_set('lexicon/prose.txt', first, E0, S1),
    mm_set('lexicon/prose16k.txt', second, S1, Sets),
    mm_read_rows(Rows0),
    mm_live_rows(Rows0, Rows),
    length(Rows, N),
    format("IRs: ~d~n", [N]),
    foldl(mm_one(Sets), Rows, mm([], [], []), mm(Ks, Us, Lines)),
    msort(Ks, S), mm_runs(S, C0), sort(2, @>=, C0, C),
    format("~nfamily / act / sentences (first set, second set):~n", []),
    forall(member(F/Act-M, C),
           ( mm_count_set(Ks, F/Act, first, M1), mm_count_set(Ks, F/Act, second, M2),
             format("  ~w~t~12|~w~t~34|~d~t~42|(~d, ~d)~n", [F, Act, M, M1, M2]) )),
    findall(F, member(F/_-_, C), Fs0), sort(Fs0, Fs),
    format("~nfamilies:~n", []),
    forall(member(F, Fs),
           ( aggregate_all(sum(M), member(F/_-M, C), T), P is 100 * T / N,
             format("  ~w~t~12|~d~t~20|~1f %~n", [F, T, P]) )),
    ( memberchk(unknown/unknown-NU, C) -> true ; NU = 0 ),
    format("~nunknown shapes: ~d (the first ten below)~n", [NU]),
    forall(( nth1(I, Us, U), I =< 10 ), format("  ~q~n", [U])),
    (   Out == none -> true
    ;   reverse(Lines, Ls), atomic_list_concat(Ls, '\n', Text),
        open(Out, write, St), write(St, Text), nl(St), close(St),
        format("~nwrote ~w~n", [Out])
    ).

%% The sentences of a set, as keys of an assoc.
mm_set(File, Name, A0, A) :-
    read_file_to_codes(File, Cs), atom_codes(Text, Cs),
    atomic_list_concat(Ls, '\n', Text),
    foldl(mm_put(Name), Ls, A0, A).
mm_put(Name, L, A0, A) :- ( L == '' -> A = A0 ; put_assoc(L, A0, Name, A) ).

mm_read_rows(Rows) :-
    read_file_to_codes('lexicon/prose-read.tsv', Cs), atom_codes(Text, Cs),
    atomic_list_concat(Ls, '\n', Text),
    findall(T-IR, ( member(L, Ls), L \== '',
                    atomic_list_concat([T, I|_], '\t', L),
                    catch(term_to_atom(IR, I), _, fail) ), Rows).

%% The model's IRs, for the sentences the reader has no row for.
mm_live_rows(Rows0, Rows) :-
    foldl(mm_seen, Rows0, t, Seen),
    open('lexicon/prose-live.pl', read, St),
    mm_live_terms(St, Seen, Live),
    close(St),
    append(Rows0, Live, Rows).
mm_seen(T-_, A0, A) :- put_assoc(T, A0, x, A).

mm_live_terms(St, Seen, Rows) :-
    read(St, Term),
    (   Term == end_of_file
    ->  Rows = []
    ;   Term = reason_live_ir(english, T, IR), \+ get_assoc(T, Seen, _)
    ->  put_assoc(T, Seen, x, Seen1), Rows = [T-IR|Rest], mm_live_terms(St, Seen1, Rest)
    ;   mm_live_terms(St, Seen, Rows)
    ).

mm_one(Sets, T-IR, mm(K0, U0, L0), mm(K, U, [Line|L0])) :-
    ( get_assoc(T, Sets, Set) -> true ; Set = none ),
    mine_ir(IR, R),
    mm_keys(R, Set, Ks),
    append(Ks, K0, K),
    (   mm_has_unknown(R), length(U0, NU), NU < 10 -> U = [IR|U0] ; U = U0 ),
    mm_row(R, Fam, Act, First),
    atomic_list_concat([T, Set, Fam, Act, First], '\t', Line).

mm_keys(several(_, Rs), Set, Ks) :- !, foldl(mm_keys_acc(Set), Rs, [], Ks).
mm_keys(mined(_, F, A, _, _), Set, [F/A-Set]).
mm_keys_acc(Set, R, K0, K) :- mm_keys(R, Set, Ks), append(Ks, K0, K).

mm_has_unknown(mined(_, unknown, _, _, _)).
mm_has_unknown(several(_, Rs)) :- member(R, Rs), mm_has_unknown(R), !.

mm_row(mined(_, F, A, As, _), F, A1, N) :- !,
    format(atom(A1), '~w', [A]),
    ( As = [X|_] -> ( X = when(_, Y) -> functor(Y, N0, _), atom_concat('when:', N0, N) ; functor(X, N, _) ) ; N = none ).
mm_row(several(_, Rs), F, A, N) :-
    maplist(mm_row, Rs, Fs, As, Ns),
    atomic_list_concat(Fs, '+', F), atomic_list_concat(As, '+', A), atomic_list_concat(Ns, '+', N).

%% Runs of a sorted list of F/A-Set keys, counted by F/A.
mm_runs(S, C) :-
    findall(K, member(K-_, S), Ks0), msort(Ks0, Ks),
    mm_runs_(Ks, C).
mm_runs_([], []).
mm_runs_([X|Xs], [X-N|Rs]) :- mm_take(X, Xs, 1, N, Rest), mm_runs_(Rest, Rs).
mm_take(X, [Y|Ys], N0, N, R) :- X == Y, !, N1 is N0 + 1, mm_take(X, Ys, N1, N, R).
mm_take(_, R, N, N, R).

mm_count_set(Ks, Key, Set, N) :- aggregate_all(count, member(Key-Set, Ks), N).

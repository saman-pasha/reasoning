%% tools/mine/mine.pl -- what each sentence of a text does, and the actions
%% it asks for, from a shell (since 1.217.0; library(reasoning/mine)).
%%
%%     COCOLOG_LIBRARY="$(dirname "$PWD"):$PWD/../cocolog/library" \
%%         ../cocolog/cocolog -s tools/mine/mine.pl -- [lang=L] TEXT ...
%%     ... -s tools/mine/mine.pl -- [lang=L] file=FILE
%%
%% Each TEXT (or FILE's text) is cut into its sentences, and each sentence
%% is said: its form, its function and its actions (mine_say/3), the IRs in
%% them written in L (english unless named). A sentence the reader does
%% not read says so. Exit 0 when every sentence was read, 1 when one was
%% not, 2 for no text.

:- use_module(library(reasoning/typology)).
:- use_module(library(reasoning/mine)).

main :-
    current_prolog_flag(argv, [_|Args]),
    ( member(A, Args), atom_concat('lang=', L, A) -> true ; L = english ),
    findall(T, ( member(A, Args), atom_concat('file=', F, A),
                 read_file_to_codes(F, Cs), atom_codes(T, Cs) ), Fs),
    findall(A, ( member(A, Args), \+ sub_atom(A, _, _, _, '=') ), Ts0),
    append(Ts0, Fs, Ts),
    (   Ts == []
    ->  format(user_error, "usage: mine.pl -- [lang=L] TEXT ... | file=FILE~n", []), halt(2)
    ;   true
    ),
    typology_load(L),
    ( L == english -> true ; typology_load(english) ),
    foldl(mn_cli_text(L), Ts, 0, Unread),
    ( Unread =:= 0 -> halt(0) ; halt(1) ).

mn_cli_text(L, T, U0, U) :-
    mine_sentences(L, T, Rs),
    foldl(mn_cli_one(L), Rs, U0, U).

mn_cli_one(L, S-R, U0, U) :-
    format("~w~n", [S]),
    (   R == unread
    ->  format("    The reader does not read this sentence.~n~n", []), U is U0 + 1
    ;   mine_say(L, R, Text),
        atomic_list_concat(Lines, '\n', Text),
        forall(member(Line, Lines), format("    ~w~n", [Line])),
        nl, U = U0
    ).

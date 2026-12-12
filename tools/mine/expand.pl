%% tools/mine/expand.pl -- each sentence of a text mined, and its actions
%% EXPANDED: every tool that takes an action is called, and all their
%% results are said, from a shell (since 1.219.0; library(reasoning/expand)).
%%
%%     COCOLOG_LIBRARY="$(dirname "$PWD"):$PWD/../cocolog/library" \
%%         ../cocolog/cocolog -s tools/mine/expand.pl -- [OPTION ...] TEXT ...
%%
%% The options:
%%
%%     lang=L          the language of the text and of what is said (english)
%%     file=FILE       a text in a file, after the TEXTs
%%     kb=FILE         the knowledge base read from FILE first (when it is
%%                     there) and kept in it after
%%     wordnet=DIR     WordNet's dict directory (wordnet/ in this repository)
%%     model=on        the model tool too: one call an action it takes,
%%                     through library(reasoning/live) (its key, its model and
%%                     its cache); OFF unless named, so nothing is spent
%%     tools           say the tools that are on, and stop
%%
%% The texts are expanded in order, in one session: what a statement keeps
%% is known to the questions after it. Exit 0 when every sentence was read,
%% 1 when one was not, 2 for no text.

:- use_module(library(reasoning/typology)).
:- use_module(library(reasoning/expand)).

main :-
    current_prolog_flag(argv, [_|Args]),
    ( member(A, Args), atom_concat('lang=', L, A) -> true ; L = english ),
    forall(( member(A, Args), atom_concat('wordnet=', W, A) ), expand_set(wordnet, W)),
    ( memberchk('model=on', Args) -> expand_set(model, on) ; true ),
    expand_set(lang, L),
    (   memberchk(tools, Args)
    ->  expand_tools(Tools),
        forall(member(N-D, Tools), format("~w: ~w~n", [N, D])),
        halt(0)
    ;   true
    ),
    findall(T, ( member(A, Args), atom_concat('file=', F, A),
                 read_file_to_codes(F, Cs), atom_codes(T, Cs) ), Fs),
    findall(A, ( member(A, Args), \+ sub_atom(A, _, _, _, '='), A \== tools ), Ts0),
    append(Ts0, Fs, Ts),
    (   Ts == []
    ->  format(user_error, "usage: expand.pl -- [lang=L] [kb=FILE] [wordnet=DIR] [model=on] TEXT ... | file=FILE | tools~n", []),
        halt(2)
    ;   true
    ),
    typology_load(L),
    ( L == english -> true ; typology_load(english) ),
    (   member(A, Args), atom_concat('kb=', K, A)
    ->  ( exists_file(K) -> expand_kb_load(K) ; true )
    ;   K = none
    ),
    foldl(ex_cli_text(L), Ts, 0, Unread),
    ( K == none -> true ; expand_kb_save(K) ),
    ( Unread =:= 0 -> halt(0) ; halt(1) ).

ex_cli_text(L, T, U0, U) :-
    expand_text(L, T, Out),
    expand_say(L, Out, Text),
    format("~w~n~n", [Text]),
    findall(x, member(_-unread(_), Out), Us),
    length(Us, N),
    U is U0 + N.

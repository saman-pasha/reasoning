%% cocolog -- library/reasoning/page.pl: a page translated, sentence by sentence.
%%
%%     cocolog -s library/reasoning/page.pl -- page.txt spanish english
%%     cocolog -s library/reasoning/page.pl -- page.txt italian spanish
%%
%% The first argument is the file, the second the language the page is IN
%% and the third the language to translate it INTO; each is a template of
%% library(reasoning/typology) (english, spanish, italian, persian, french,
%% german). Each sentence of the file comes out as its translation, or as
%% `?' with the words no table of the first language has, and the last
%% line counts both. EVERY SENTENCE GOES THROUGH THE INTERMEDIATE
%% REPRESENTATION: it is read into the IR with the first language's
%% template and that IR is written with the second's
%% (typology_translate_page/4). No word of one language is put for a word
%% of the other. No store is needed: typology_load/1 reads a template in
%% about a second. Through reasoning 1.245.0 this program translated over
%% a store teach.pl had taught translate.pl's lessons; both are gone.
%%
%%     main/0                                  the program: each sentence, then the count
%%     page_lines(+Text, +From, +Into, -Lines) the page as Sentence-Out pairs
%%     page_line(+Sentence, +Out)              one pair written, or `?' and its unknown words

:- use_module(library(reasoning/typology)).

main :-
    current_prolog_flag(argv, [_|Args]),
    (   Args = [File, From, Into|_]
    ->  typology_load(From),
        ( Into == From -> true ; typology_load(Into) ),
        read_file_to_codes(File, Codes), atom_codes(Text, Codes),
        page_lines(Text, From, Into, Lines),
        forall(member(S-Out, Lines), page_line(S, Out)),
        aggregate_all(count, ( member(_-Out, Lines), Out \= refused(_) ), Done),
        length(Lines, All),
        format("~n~d of ~d sentences translated~n", [Done, All])
    ;   format("usage: cocolog -s library/reasoning/page.pl -- FILE FROM INTO~n", [])
    ).

page_lines(Text, From, Into, Lines) :-
    typology_translate_page(From, Into, Text, Lines).

page_line(S, refused(Ws)) :- !, format("? ~w~n    (untranslated: ~w)~n", [S, Ws]).
page_line(S, Out) :- format("~w~n    ~w~n", [S, Out]).

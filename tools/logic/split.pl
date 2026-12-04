%% tools/logic/split.pl -- the goal's sentences in two files: the ones the
%% library reads, and the ones it does not (since 1.180.0).
%%
%%     COCOLOG_LIBRARY="$(dirname "$PWD"):$PWD/../cocolog/library" \
%%         ../cocolog/cocolog -s tools/logic/split.pl -- TABLE... [read=OUT] [unread=OUT]
%%
%% Each TABLE is a table tools/logic/prose.pl wrote (table=OUT: a line a
%% sentence, the sentence, its first IR (writeq) and its Cocolog, or none,
%% tab between); the two sets' tables, lexicon/prose.txt's and
%% lexicon/prose16k.txt's, in that order. A sentence is READ where it has
%% an IR and a Cocolog, and it goes into read=OUT (lexicon/prose-read.tsv
%% unless named): the sentence, its IR and its Cocolog, tab between. Every
%% other sentence goes into unread=OUT (lexicon/prose-unread.tsv unless
%% named): the sentence and its IR, or none where the grammar reads
%% nothing. A sentence is written once, where it is first. An IR's
%% variables are written as letters (numbervars/3), so a file made again
%% from the same readings is the same file; a line whose IR will not read
%% back as a term is unread. Prints the counts.
%%
%% lexicon/prose-read.tsv is library(reasoning/live)'s source of examples:
%% the model that gives a sentence's IR and Cocolog is shown the read
%% sentences nearest it, and a template row it gives is kept only where no
%% read sentence with its word reads otherwise. lexicon/prose-unread.tsv is
%% tools/logic/live.pl's input.

main :-
    current_prolog_flag(argv, [_|Args]),
    split_args(Args, [], Tables, 'lexicon/prose-read.tsv', ReadF, 'lexicon/prose-unread.tsv', UnreadF),
    (   Tables == []
    ->  format(user_error, "split: no table named~n", []), fail
    ;   true
    ),
    findall(Line, ( member(T, Tables), split_lines(T, Ls), member(Line, Ls) ), Lines),
    open(ReadF, write, R, [encoding(utf8)]),
    open(UnreadF, write, U, [encoding(utf8)]),
    nb_setval(split_seen, []),
    split_each(Lines, R, U, 0, NR, 0, NU),
    close(R), close(U),
    format("read ~d, unread ~d~n", [NR, NU]).

split_args([], Ts0, Ts, R, R, U, U) :- reverse(Ts0, Ts).
split_args([A|As], Ts0, Ts, R0, R, U0, U) :-
    (   atom_concat('read=', V, A) -> split_args(As, Ts0, Ts, V, R, U0, U)
    ;   atom_concat('unread=', V, A) -> split_args(As, Ts0, Ts, R0, R, V, U)
    ;   split_args(As, [A|Ts0], Ts, R0, R, U0, U)
    ).

split_lines(File, Lines) :-
    read_file_to_codes(File, Codes), atom_codes(Text, Codes),
    atomic_list_concat(Lines0, '\n', Text),
    exclude(==(''), Lines0, Lines).

%% Each sentence once: the sentences already written are kept in an
%% assoc, the first line of a sentence wins.
split_each([], _, _, NR, NR, NU, NU).
split_each([Line|Ls], R, U, NR0, NR, NU0, NU) :-
    atomic_list_concat([S, IR0, C|_], '\t', Line),
    (   split_seen(S)
    ->  NR1 = NR0, NU1 = NU0
    ;   split_note(S),
        (   IR0 \== none, C \== none, split_ir(IR0, IR)
        ->  format(R, "~w\t~w\t~w~n", [S, IR, C]), NR1 is NR0 + 1, NU1 = NU0
        ;   ( IR0 \== none, split_ir(IR0, IR) -> true ; IR = none ),
            format(U, "~w\t~w~n", [S, IR]), NU1 is NU0 + 1, NR1 = NR0
        )
    ),
    split_each(Ls, R, U, NR1, NR, NU1, NU).
split_each([_|Ls], R, U, NR0, NR, NU0, NU) :-
    split_each(Ls, R, U, NR0, NR, NU0, NU).

split_seen(S) :- nb_getval(split_seen, A), split_assoc(A, As), get_assoc(S, As, _).
split_note(S) :-
    nb_getval(split_seen, A), split_assoc(A, As0),
    put_assoc(S, As0, t, As),
    nb_setval(split_seen, As).

split_assoc([], As) :- !, empty_assoc(As).
split_assoc(As, As).

%% the IR as a term, its variables written as letters
split_ir(Text, IR) :-
    catch(term_to_atom(T, Text), _, fail),
    numbervars(T, 0, _),
    format(atom(IR), "~W", [T, [quoted(true), numbervars(true)]]).

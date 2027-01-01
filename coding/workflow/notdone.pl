%% coding/workflow/notdone.pl -- NOTDONE board discovery and selection.
%%
%% workflow_notdone_run(+Options, -Report)
%%
%% Reads a repository NOTDONE markdown file (option file(File), or repo(Repo)
%% -> <Repo>/NOTDONE.md), parses top-level bullet items (lines starting with
%% '-' or '*' and a space) with all that Markdown counts to them, and supports:
%%   action(list)   list items, optional query/id/index filter and limit
%%   action(select) select by query (case-insensitive title/text substring),
%%                  id (SHA-256 of item text) or index (1-based item number);
%%                  where more than one is given, the item agrees with each
%% Each item carries index, id, line (1-based physical line), lines, title
%% and text. Writes summary.json when out(Dir) is given.

:- use_module('coding/workflow/prompt_workflow.pl').
:- use_module(library(json)).
:- use_module(library(os)).

workflow_notdone_run(Options, Report) :-
    get_time(T0),
    wp_opt(Options, out, '', Out),
    (   catch(ndr_do(Options, Out, T0, Report), nd_error(Msg),
              ndr_fail_report(Out, T0, Msg, Report))
    ->  true
    ;   ndr_fail_report(Out, T0, 'notdone failed', Report)
    ).

ndr_do(Options, Out, T0, Report) :-
    wp_opt(Options, action, list, A0), ndr_atom(A0, Action0),
    downcase_atom(Action0, Action),
    ( memberchk(Action, [list, select]) -> true
    ; throw(nd_error('action must be list or select'))
    ),
    wp_opt(Options, file, '', F0), ndr_atom(F0, FileOpt),
    wp_opt(Options, repo, '', R0), ndr_atom(R0, Repo),
    ndr_resolve_file(FileOpt, Repo, File),
    wp_opt(Options, query, '', Q0), ndr_atom(Q0, Query),
    wp_opt(Options, id, '', I0), ndr_atom(I0, Id),
    wp_opt(Options, index, 0, Idx0),
    (   integer(Idx0), Idx0 >= 0 -> Index = Idx0
    ;   throw(nd_error('index must be an integer of 1 or more'))
    ),
    wp_opt(Options, limit, 200, L0),
    (   integer(L0), L0 >= 0 -> Limit is min(L0, 2000)
    ;   throw(nd_error('limit must be an integer of 0 or more'))
    ),
    (   Action == select, Query == '', Id == '', Index =:= 0
    ->  throw(nd_error('select requires query, id or index'))
    ;   true
    ),
    ndr_read_file(File, ExistsJ, ReadOk, Lines, ReadError),
    length(Lines, LineCount),
    ( ReadOk == true -> ndr_parse_items(Lines, 1, 1, AllItems) ; AllItems = [] ),
    length(AllItems, TotalItems),
    (   ReadOk == true
    ->  ndr_filter_items(AllItems, Query, Id, Index, MatchedItems),
        length(MatchedItems, NMatched),
        (   Action == select
        ->  (   NMatched > 0
            ->  MatchedItems = [Selected|_],
                ItemsOut = [Selected],
                Count = 1,
                Pass = true,
                Error = ''
            ;   Selected = @(null),
                ItemsOut = [],
                Count = 0,
                Pass = false,
                Error = 'NOTDONE selection was not found'
            )
        ;   ndr_take(MatchedItems, Limit, ItemsOut),
            length(ItemsOut, Count),
            Selected = @(null),
            Pass = true,
            Error = ''
        )
    ;   NMatched = 0, ItemsOut = [], Count = 0, Selected = @(null),
        Pass = false, Error = ReadError
    ),
    wp_bool_json(Pass, PassJ),
    ( ExistsJ == true -> ExistsJson = @(true) ; ExistsJson = @(false) ),
    get_time(T1),
    Total0 is T1 - T0,
    WallSec is round(Total0 * 1000) / 1000,
    SummaryJson = json([tool-bugyguard, kind-notdone, pass-PassJ,
                        action-Action, file-File,
                        file_exists-ExistsJson, file_lines-LineCount,
                        total-TotalItems, matched-NMatched,
                        count-Count, limit-Limit,
                        query-Query, id-Id, index-Index,
                        items-ItemsOut, selected-Selected,
                        error-Error, total_seconds-WallSec,
                        artifacts-json([summary-'summary.json'])]),
    (   Out == ''
    ->  true
    ;   catch(( wp_ensure_dir(Out),
                wp_write_json_file(Out, 'summary.json', SummaryJson) ), _, fail)
    ->  true
    ;   format(atom(NoOut), 'summary.json cannot be written in ~w', [Out]),
        throw(nd_error(NoOut))
    ),
    Zero = json([calls-0, prompt_tokens-0, completion_tokens-0, seconds-0]),
    Report = wp_report(Pass, SummaryJson, Zero, notdone, WallSec, Out).

ndr_fail_report(Out, T0, Msg, Report) :-
    get_time(T1),
    Total0 is T1 - T0,
    WallSec is round(Total0 * 1000) / 1000,
    Zero = json([calls-0, prompt_tokens-0, completion_tokens-0, seconds-0]),
    SummaryJson = json([tool-bugyguard, kind-notdone,
                        pass- @(false), action-'', file-'',
                        file_exists- @(false), file_lines-0,
                        total-0, matched-0, count-0, limit-200,
                        query-'', id-'', index-0, items-[], selected- @(null),
                        error-Msg, total_seconds-WallSec,
                        artifacts-json([summary-'summary.json'])]),
    (   Out == ''
    ->  true
    ;   ignore(catch(( wp_ensure_dir(Out),
                       wp_write_json_file(Out, 'summary.json', SummaryJson) ),
                     _, true))
    ),
    Report = wp_report(false, SummaryJson, Zero, notdone, WallSec, Out).

ndr_atom(X, A) :-
    (   atom(X) -> A = X
    ;   string(X) -> atom_string(A, X)
    ;   number(X) -> format(atom(A), '~w', [X])
    ;   format(atom(Msg), 'a text is wanted, not ~q', [X]), throw(nd_error(Msg))
    ).

ndr_resolve_file(FileOpt, Repo, File) :-
    (   FileOpt \== ''
    ->  File = FileOpt
    ;   Repo \== ''
    ->  atom_concat(Repo, '/NOTDONE.md', File)
    ;   throw(nd_error('notdone requires file or repo'))
    ).

%% ndr_select_item(+File, +sel(Query, Id, Index), -Item)
%% Pure helper for repository task board selection by query/id/index.
ndr_select_item(File, sel(Query0, Id0, Index0), Item) :-
    ndr_atom(Query0, Query),
    ndr_atom(Id0, Id),
    ndr_read_file(File, _ExistsJ, ReadOk, Lines, _Error),
    ReadOk == true,
    ndr_parse_items(Lines, 1, 1, Items),
    ndr_filter_items(Items, Query, Id, Index0, Matched),
    Matched = [Item|_].

%% A file that holds a NUL is no text (UTF-16 is full of them): read as one,
%% its board would be empty. A single byte that is no UTF-8 is U+FFFD.
ndr_read_file(File, ExistsJ, ReadOk, Lines, Error) :-
    (   exists_file(File)
    ->  ExistsJ = true,
        (   catch(read_file_to_codes(File, Codes0), _, fail)
        ->  (   memberchk(0, Codes0)
            ->  Lines = [], ReadOk = false,
                Error = 'NOTDONE file is not a UTF-8 text'
            ;   ( Codes0 = [0xFEFF|Codes1] -> true ; Codes1 = Codes0 ),   % a byte order mark
                wp_text_codes(Codes1, Codes),
                atom_codes(Text, Codes),
                ndr_split_lines(Text, Lines),
                ReadOk = true,
                Error = ''
            )
        ;   Lines = [], ReadOk = false,
            Error = 'NOTDONE file could not be read'
        )
    ;   ExistsJ = false,
        Lines = [], ReadOk = false,
        Error = 'NOTDONE file does not exist'
    ).

ndr_split_lines(Text, Lines) :-
    atom_string(Text, S),
    split_string(S, "\n", "\r", Raw),
    findall(A,
            ( member(X, Raw),
              atom_string(A, X)
            ),
            Lines0),
    ndr_drop_trailing_empty(Lines0, Lines).

ndr_drop_trailing_empty(Lines0, Lines) :-
    reverse(Lines0, Rev0),
    ndr_drop_empty_front(Rev0, Rev),
    reverse(Rev, Lines).

ndr_drop_empty_front([L|Ls], Out) :-
    atom(L), L == '', !,
    ndr_drop_empty_front(Ls, Out).
ndr_drop_empty_front(Ls, Ls).

ndr_parse_items([], _, _, []).
ndr_parse_items([Line|Rest], LineNo, ItemNo, Items) :-
    (   ndr_bullet_line(Line)
    ->  ndr_take_cont(Rest, [Line], Taken, Remaining),
        length(Taken, NConsumed),
        atomic_list_concat(Taken, '\n', Text),
        ndr_title(Line, Title),
        ndr_hash(Text, Id),
        Item = json([index-ItemNo, id-Id, line-LineNo,
                     lines-NConsumed, title-Title, text-Text]),
        Items = [Item|RestItems],
        NextLine is LineNo + NConsumed,
        ItemNo1 is ItemNo + 1,
        ndr_parse_items(Remaining, NextLine, ItemNo1, RestItems)
    ;   ndr_fence_line(Line, Mark, Width)
    ->  ndr_take_fence(Rest, Mark, Width, Block, Remaining),
        length(Block, NBlock),
        NextLine is LineNo + 1 + NBlock,
        ndr_parse_items(Remaining, NextLine, ItemNo, Items)
    ;   NextLine is LineNo + 1,
        ndr_parse_items(Rest, NextLine, ItemNo, Items)
    ).

%% A bullet is '-' or '*' and then a space or a tab: '---' and '- - -' are
%% rules and '**Note.**' a paragraph.
ndr_bullet_line(Line) :-
    atom(Line),
    sub_atom(Line, 0, 1, _, C), memberchk(C, [-, *]),
    sub_atom(Line, 1, 1, _, S), memberchk(S, [' ', '\t']),
    \+ ndr_rule_line(Line),
    !.

%% Three or more of one of - * _ and nothing else but blanks.
ndr_rule_line(Line) :-
    atom_codes(Line, Cs),
    findall(C, ( member(C, Cs), \+ memberchk(C, [0'\s, 0'\t]) ), [M, M, M|Ms]),
    memberchk(M, [0'-, 0'*, 0'_]),
    \+ ( member(X, Ms), X =\= M ).

ndr_cont_line(Line) :-
    atom(Line), Line \== '',
    sub_atom(Line, 0, 1, _, C),
    ( C == ' ' ; C == '\t' ),
    \+ ndr_blank_line(Line),
    !.

ndr_blank_line(Line) :-
    split_string(Line, "", " \t", [T]),
    string_length(T, 0).

%% A line that opens a code block with Width marks, ` or ~. After ` no other
%% ` stands in it: ```f(X)``` is code inside a line.
ndr_fence_line(Line, Mark, Width) :-
    ndr_marks(Line, Mark, Width, After),
    \+ ( Mark =:= 0'`, memberchk(Mark, After) ).

ndr_marks(Line, M, Width, After) :-
    split_string(Line, "", " \t", [T]), atom_string(A, T), atom_codes(A, [M|Cs]),
    memberchk(M, [0'`, 0'~]),
    ndr_same(Cs, M, 1, Width, After),
    Width >= 3.

ndr_same([M|Cs], M, N0, N, After) :- !, N1 is N0 + 1, ndr_same(Cs, M, N1, N, After).
ndr_same(Cs, _, N, N, Cs).

%% An item goes on over its indented lines, a code block among them, over
%% blank lines that an indented line follows, and over a line that is not
%% indented but goes on with its paragraph. A bullet in the first column is a
%% new item, also where a block of the item above stands open.
ndr_take_cont(Lines, Acc, Taken, Remaining) :-
    ndr_blanks(Lines, Blanks, [Line|Rest]),
    ndr_cont_line(Line),
    !,
    append([Acc, Blanks, [Line]], Acc1),
    ndr_take_cont(Rest, Acc1, Taken, Remaining).
ndr_take_cont([Line|Rest], Acc, Taken, Remaining) :-
    last(Acc, Before), \+ ndr_marks(Before, _, _, _),
    ndr_paragraph_line(Line),
    !,
    append(Acc, [Line], Acc1),
    ndr_take_cont(Rest, Acc1, Taken, Remaining).
ndr_take_cont(Rest, Acc, Acc, Rest).

%% A line that begins no block of its own: no item, heading, quotation, rule,
%% table, tag nor code block.
ndr_paragraph_line(Line) :-
    \+ ndr_blank_line(Line), \+ ndr_bullet_line(Line), \+ ndr_rule_line(Line),
    \+ ndr_fence_line(Line, _, _),
    atom_codes(Line, Cs), Cs = [C|_],
    \+ memberchk(C, [0'#, 0'>, 0'<, 0'|, 0'=, 0'+]),
    \+ ( append(Ds, [P, 0'\s|_], Cs), memberchk(P, [0'., 0')]), Ds \== [],
         \+ ( member(D, Ds), \+ ( D >= 0'0, D =< 0'9 ) ) ).

ndr_blanks([L|Ls], [L|Bs], Rest) :- ndr_blank_line(L), !, ndr_blanks(Ls, Bs, Rest).
ndr_blanks(Ls, [], Ls).

%% The block ends at a line of the same marks, as many at least, alone.
ndr_take_fence([], _, _, [], []).
ndr_take_fence([L|Ls], M, W, [L|Block], Rest) :-
    (   ndr_marks(L, M, N, []), N >= W -> Block = [], Rest = Ls
    ;   ndr_take_fence(Ls, M, W, Block, Rest)
    ).

ndr_title(Line, Title) :-
    split_string(Line, "", " \t", [T0]),
    (   sub_atom(T0, 0, 1, _, '-')
    ->  sub_atom(T0, 1, _, 0, Rest0)
    ;   sub_atom(T0, 0, 1, _, '*')
    ->  sub_atom(T0, 1, _, 0, Rest0)
    ;   Rest0 = T0
    ),
    split_string(Rest0, "", " \t", [T1]),
    atom_string(Title, T1).

ndr_hash(Text, Id) :- atom_codes(Text, Cs), wp_codes_sha256(Cs, Id).

%% The items that agree with every selector that is given.
ndr_filter_items(Items, Query, Id, Index, Out) :-
    downcase_atom(Query, QLow),
    findall(Item, ( member(Item, Items), ndr_item_is(Item, QLow, Id, Index) ), Out).

ndr_item_is(Item, QLow, Id, Index) :-
    ( Id == '' -> true ; wp_json_get(Item, id, '', Id) ),
    ( Index =:= 0 -> true ; wp_json_get(Item, index, 0, Index) ),
    (   QLow == '' -> true
    ;   wp_json_get(Item, text, '', Text), downcase_atom(Text, TLow),
        once(sub_atom(TLow, _, _, _, QLow))
    ).

ndr_take(_, 0, []) :- !.
ndr_take([], _, []) :- !.
ndr_take([X|Xs], N, [X|Ys]) :-
    N > 0, N1 is N - 1,
    ndr_take(Xs, N1, Ys).

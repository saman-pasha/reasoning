%% coding/workflow/notdone.pl -- NOTDONE board discovery and selection.
%%
%% workflow_notdone_run(+Options, -Report)
%%
%% Reads a repository NOTDONE markdown file (option file(File), or repo(Repo)
%% -> <Repo>/NOTDONE.md), parses top-level bullet items (lines starting with
%% '-' or '*') plus indented continuation lines, and supports:
%%   action(list)   list items, optional query/id/index filter and limit
%%   action(select) select by query (case-insensitive title/text substring),
%%                  id (SHA-256 of item text) or index (1-based item number)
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
    ( integer(Idx0), Idx0 >= 0 -> Index = Idx0 ; Index = 0 ),
    wp_opt(Options, limit, 200, L0),
    (   integer(L0), L0 >= 0
    ->  ( L0 > 2000 -> Limit = 2000 ; Limit = L0 )
    ;   Limit = 200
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
    ;   wp_ensure_dir(Out),
        wp_write_json_file(Out, 'summary.json', SummaryJson)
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
    ;   catch(( wp_ensure_dir(Out),
                wp_write_json_file(Out, 'summary.json', SummaryJson) ),
              _, true)
    ),
    Report = wp_report(false, SummaryJson, Zero, notdone, WallSec, Out).

ndr_atom(X, A) :-
    (   atom(X) -> A = X
    ;   string(X) -> atom_string(A, X)
    ;   A = ''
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
    ( integer(Index0), Index0 >= 0 -> Index = Index0 ; Index = 0 ),
    ndr_read_file(File, _ExistsJ, ReadOk, Lines, _Error),
    ReadOk == true,
    ndr_parse_items(Lines, 1, 1, Items),
    ndr_filter_items(Items, Query, Id, Index, Matched),
    Matched = [Item|_].

ndr_read_file(File, ExistsJ, ReadOk, Lines, Error) :-
    (   exists_file(File)
    ->  ExistsJ = true,
        (   catch(read_file_to_codes(File, Codes), _, fail)
        ->  atom_codes(Text, Codes),
            ndr_split_lines(Text, Lines),
            ReadOk = true,
            Error = ''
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
    ;   NextLine is LineNo + 1,
        ndr_parse_items(Rest, NextLine, ItemNo, Items)
    ).

ndr_bullet_line(Line) :-
    atom(Line), Line \== '',
    sub_atom(Line, 0, 1, _, C),
    ( C == '-' ; C == '*' ).

ndr_cont_line(Line) :-
    atom(Line), Line \== '',
    sub_atom(Line, 0, 1, _, C),
    ( C == ' ' ; C == '\t' ).

ndr_take_cont([Line|Rest], Acc, Taken, Remaining) :-
    ndr_cont_line(Line), !,
    append(Acc, [Line], Acc1),
    ndr_take_cont(Rest, Acc1, Taken, Remaining).
ndr_take_cont(Rest, Acc, Acc, Rest).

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

ndr_hash(Text, Id) :-
    catch(sha_hash(sha256, Text, H0), _, fail),
    ndr_atom(H0, Id0),
    (   Id0 \== '' -> Id = Id0
    ;   format(atom(Id), '~w', [H0])
    ),
    !.
ndr_hash(Text, Id) :-
    length(Text, N),
    format(atom(Id), 'item-~w', [N]).

ndr_filter_items(Items, Query, Id, Index, Out) :-
    (   Id \== ''
    ->  findall(Item,
                ( member(Item, Items),
                  wp_json_get(Item, id, '', I),
                  I == Id
                ),
                Out)
    ;   Index > 0
    ->  findall(Item,
                ( member(Item, Items),
                  wp_json_get(Item, index, 0, I),
                  I =:= Index
                ),
                Out)
    ;   Query \== ''
    ->  downcase_atom(Query, QLow),
        findall(Item,
                ( member(Item, Items),
                  wp_json_get(Item, title, '', T0), ndr_atom(T0, Title),
                  wp_json_get(Item, text, '', X0), ndr_atom(X0, Text),
                  downcase_atom(Title, TLow),
                  downcase_atom(Text, XLow),
                  once(( sub_atom(TLow, _, _, _, QLow)
                       ; sub_atom(XLow, _, _, _, QLow) ))
                ),
                Out)
    ;   Out = Items
    ).

ndr_take(_, 0, []) :- !.
ndr_take([], _, []) :- !.
ndr_take([X|Xs], N, [X|Ys]) :-
    N > 0, N1 is N - 1,
    ndr_take(Xs, N1, Ys).

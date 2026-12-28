%% coding/workflow/bugyguard_notdone.pl -- inspect/select NOTDONE board items.
%%
%%     cocolog -s coding/workflow/bugyguard_notdone.pl -- [OPTION ...]
%%
%% Reads a repository NOTDONE markdown file (--file or <repo>/NOTDONE.md) and
%% lists or selects top-level bullet items with optional continuation lines.
%% Writes <out>/summary.json.
%%
%% Options:
%%   --repo PATH         repository containing NOTDONE.md
%%   --file FILE         explicit NOTDONE markdown file
%%   --action ACTION     list (default) or select
%%   --list              same as --action list
%%   --select            same as --action select
%%   --query TEXT        case-insensitive title/text substring (list filter or select)
%%   --index N           1-based item number (select/filter)
%%   --id HASH           item SHA-256 id (select/filter)
%%   --limit N           max listed items (200)
%%   --out DIR           summary artifact directory
%%
%% Exit 0 when the board was read (list) or an item was selected; missing
%% files and unmatched selections exit 1.

:- use_module('coding/workflow/notdone.pl').
:- use_module(library(json)).
:- use_module(library(os)).

main :-
    current_prolog_flag(argv, [_|Args0]),
    catch(bnd_main(Args0), E, (bnd_error(E), halt(1))).

bnd_error(bnd_usage(Why)) :- !,
    format(user_error, "usage error: ~w~n", [Why]).
bnd_error(E) :-
    format(user_error, "error: ~w~n", [E]).

bnd_main(Args) :-
    bnd_parse(Args, bnd_opts(Repo, File, Action, Query, Index, Id, Limit, Out0)),
    (   Out0 == ''
    ->  bnd_ensure_dir('coding/workflow/runs'),
        get_time(T0), Ti is round(T0),
        format(atom(Out), 'coding/workflow/runs/notdone-~d', [Ti])
    ;   Out = Out0
    ),
    bnd_ensure_dir(Out),
    bnd_options(Repo, File, Action, Query, Index, Id, Limit, Out, Options),
    workflow_notdone_run(Options, Report),
    Report = wp_report(Pass, Q, _, _, TotalSec, _Out),
    wp_json_get(Q, file, '', FileOut),
    wp_json_get(Q, file_exists, @(false), ExistsJ),
    wp_json_get(Q, action, '', ActionOut),
    wp_json_get(Q, total, 0, Total),
    wp_json_get(Q, matched, 0, Matched),
    wp_json_get(Q, count, 0, Count),
    wp_json_get(Q, items, [], Items),
    wp_json_get(Q, selected, @(null), Selected),
    wp_json_get(Q, error, '', Error),
    ( ExistsJ == @(true) -> ExistsS = yes ; ExistsS = no ),
    bnd_bool(Pass, PassS),
    format("tool: bugyguard notdone  pass=~w~n", [PassS]),
    format("file: ~w  exists=~w  action=~w~n", [FileOut, ExistsS, ActionOut]),
    format("board: total=~w matched=~w count=~w~n", [Total, Matched, Count]),
    (   Selected == @(null)
    ->  true
    ;   wp_json_get(Selected, index, 0, SI),
        wp_json_get(Selected, id, '', SId),
        wp_json_get(Selected, line, 0, SLine),
        wp_json_get(Selected, title, '', STitle),
        format("selected: index=~w id=~w line=~w title=~w~n",
               [SI, SId, SLine, STitle])
    ),
    forall(member(Item, Items),
           ( wp_json_get(Item, index, 0, II),
             wp_json_get(Item, id, '', IId),
             wp_json_get(Item, line, 0, ILine),
             wp_json_get(Item, lines, 0, ILines),
             wp_json_get(Item, title, '', ITitle),
             format("item: ~w id=~w line=~w lines=~w title=~w~n",
                    [II, IId, ILine, ILines, ITitle])
           )),
    ( Error \== '' -> format("error: ~w~n", [Error]) ; true ),
    format("time: ~ws~nartifacts: ~w~n", [TotalSec, Out]),
    ( Pass == true -> halt(0) ; halt(1) ).

bnd_options(Repo, File, Action, Query, Index, Id, Limit, Out, Options) :-
    findall(O,
            ( member(O, [repo(Repo), file(File), action(Action),
                         query(Query), index(Index), id(Id),
                         limit(Limit), out(Out)]),
              bnd_opt_keep(O)
            ),
            Options).

bnd_opt_keep(file(F)) :- F \== ''.
bnd_opt_keep(repo(R)) :- R \== ''.
bnd_opt_keep(action(_)).
bnd_opt_keep(query(Q)) :- Q \== ''.
bnd_opt_keep(index(I)) :- I > 0.
bnd_opt_keep(id(I)) :- I \== ''.
bnd_opt_keep(limit(_)).
bnd_opt_keep(out(_)).

bnd_bool(@(true), true) :- !.
bnd_bool(@(false), false) :- !.
bnd_bool(X, X).

bnd_parse(Args, Opts) :-
    bnd_loop(Args, bnd_opts('', '', list, '', 0, '', 200, ''), Opts).

bnd_loop([], O, O).
bnd_loop(['--repo', R|As], bnd_opts(_, F, A, Q, I, Id, L, O), Res) :- !,
    bnd_loop(As, bnd_opts(R, F, A, Q, I, Id, L, O), Res).
bnd_loop(['--file', F|As], bnd_opts(R, _, A, Q, I, Id, L, O), Res) :- !,
    bnd_loop(As, bnd_opts(R, F, A, Q, I, Id, L, O), Res).
bnd_loop(['--action', A0|As], bnd_opts(R, F, _, Q, I, Id, L, O), Res) :- !,
    bnd_action_arg(A0, A),
    bnd_loop(As, bnd_opts(R, F, A, Q, I, Id, L, O), Res).
bnd_loop(['--list'|As], bnd_opts(R, F, _, Q, I, Id, L, O), Res) :- !,
    bnd_loop(As, bnd_opts(R, F, list, Q, I, Id, L, O), Res).
bnd_loop(['--select'|As], bnd_opts(R, F, _, Q, I, Id, L, O), Res) :- !,
    bnd_loop(As, bnd_opts(R, F, select, Q, I, Id, L, O), Res).
bnd_loop(['--query', Q0|As], bnd_opts(R, F, A, _, I, Id, L, O), Res) :- !,
    bnd_atom_arg(Q0, Q),
    bnd_loop(As, bnd_opts(R, F, A, Q, I, Id, L, O), Res).
bnd_loop(['--index', N0|As], bnd_opts(R, F, A, Q, _, Id, L, O), Res) :- !,
    ( atom_number(N0, N), integer(N), N >= 0 -> true
    ; throw(bnd_usage('--index: a non-negative integer'))
    ),
    bnd_loop(As, bnd_opts(R, F, A, Q, N, Id, L, O), Res).
bnd_loop(['--id', Id0|As], bnd_opts(R, F, A, Q, I, _, L, O), Res) :- !,
    bnd_atom_arg(Id0, Id),
    bnd_loop(As, bnd_opts(R, F, A, Q, I, Id, L, O), Res).
bnd_loop(['--limit', N0|As], bnd_opts(R, F, A, Q, I, Id, _, O), Res) :- !,
    ( atom_number(N0, N), integer(N), N >= 0 -> true
    ; throw(bnd_usage('--limit: a non-negative integer'))
    ),
    bnd_loop(As, bnd_opts(R, F, A, Q, I, Id, N, O), Res).
bnd_loop(['--out', D|As], bnd_opts(R, F, A, Q, I, Id, L, _), Res) :- !,
    bnd_loop(As, bnd_opts(R, F, A, Q, I, Id, L, D), Res).
bnd_loop([X|_], _, _) :-
    format(atom(Why), 'unknown argument ~w', [X]),
    throw(bnd_usage(Why)).

bnd_action_arg(X0, A) :-
    bnd_atom_arg(X0, X),
    downcase_atom(X, A),
    memberchk(A, [list, select]),
    !.
bnd_action_arg(X, _) :-
    format(atom(Why), '--action: list or select (got ~w)', [X]),
    throw(bnd_usage(Why)).

bnd_atom_arg(X, A) :-
    ( atom(X) -> A = X
    ; string(X) -> atom_string(A, X)
    ; A = ''
    ).

bnd_ensure_dir(Dir) :-
    (   exists_directory(Dir)
    ->  true
    ;   catch(make_directory(Dir), _, true)
    ).

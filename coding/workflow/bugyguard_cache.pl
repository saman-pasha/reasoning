%% coding/workflow/bugyguard_cache.pl -- inspect or clear bugyguard's
%% verified-knowledge cache.
%%
%%     cocolog -s coding/workflow/bugyguard_cache.pl -- [--dir DIR] [--list|--stats|--clear]
%%
%% The cache lives under BUGYGUARD_CACHE_DIR, else XDG_STATE_HOME/bugyguard/cache,
%% else ~/.local/state/bugyguard/cache. --list is the default; --clear removes
%% only the cache's .pl entries, and its exit status is 1 where one stays.

:- use_module(library(os)).

main :-
    current_prolog_flag(argv, [_|Args0]),
    catch(bc_main(Args0), E, (bc_error(E), halt(1))).

bc_error(bc_usage(Why)) :- !,
    format(user_error, "usage error: ~w~n", [Why]).
bc_error(E) :-
    format(user_error, "error: ~w~n", [E]).

bc_main(Args) :-
    bc_parse(Args, bc_opts(Dir0, Action)),
    bc_dir(Dir0, Dir),
    (   Action == clear
    ->  bc_clear(Dir)
    ;   Action == stats
    ->  bc_stats(Dir)
    ;   bc_list(Dir)
    ).

bc_parse(Args, Opts) :-
    bc_loop(Args, bc_opts('', list), Opts).

bc_loop([], O, O).
%% An empty value is the one that the caller did not have: taken for the
%% default, `--dir "$DIR" --clear' would clear the user's whole cache.
bc_loop(['--dir', ''|_], _, _) :- !,
    throw(bc_usage('--dir needs a value')).
bc_loop(['--dir', D|As], bc_opts(_, A), O) :- !,
    bc_loop(As, bc_opts(D, A), O).
bc_loop(['--list'|As], bc_opts(D, _), O) :- !,
    bc_loop(As, bc_opts(D, list), O).
bc_loop(['--stats'|As], bc_opts(D, _), O) :- !,
    bc_loop(As, bc_opts(D, stats), O).
bc_loop(['--clear'|As], bc_opts(D, _), O) :- !,
    bc_loop(As, bc_opts(D, clear), O).
bc_loop(['--dir'], _, _) :- !,
    throw(bc_usage('--dir needs a value')).
bc_loop([X|_], _, _) :-
    format(atom(Why), 'unknown argument ~w', [X]),
    throw(bc_usage(Why)).

bc_dir('', Dir) :- !,
    (   getenv('BUGYGUARD_CACHE_DIR', D0), D0 \== ''
    ->  atom_string(Dir, D0)
    ;   getenv('XDG_STATE_HOME', X), X \== ''
    ->  atom_string(XA, X), atom_concat(XA, '/bugyguard/cache', Dir)
    ;   getenv('HOME', H), H \== ''
    ->  atom_string(HA, H), atom_concat(HA, '/.local/state/bugyguard/cache', Dir)
    ;   Dir = '.bugyguard-cache'
    ).
bc_dir(Dir, Dir).

bc_files(Dir, Files) :-
    (   exists_directory(Dir)
    ->  directory_files(Dir, All),
        atom_concat(Dir, '/', D1),
        findall(File, ( member(Name, All), Name \== '.', Name \== '..',
                        bc_entry_name(Name),
                        atom_concat(D1, Name, File), exists_file(File) ), Files0),
        msort(Files0, Files)
    ;   Files = []
    ).

%% An entry's name is its key, a SHA-256 in hex: no other .pl file of the
%% directory is the cache's.
bc_entry_name(Name) :-
    atom_concat(Key, '.pl', Name),
    atom_length(Key, 64),
    atom_codes(Key, Cs),
    forall(member(C, Cs),
           ( C >= 0'0, C =< 0'9 ; C >= 0'a, C =< 0'f )).

bc_read(File, entry(Method, Task, Kind)) :-
    setup_call_cleanup(open(File, read, S), read_term(S, T, []), close(S)),
    T = bugyguard_cache(v1, Method, _Raw, Task, _Charter, Data),
    (   Data = concepts(_) -> Kind = concepts
    ;   Data = sheets(_) -> Kind = sheets
    ;   Kind = other
    ).

bc_short(Task, Short) :-
    (   atom(Task), atom_length(Task, N), N > 90
    ->  sub_atom(Task, 0, 87, _, S0), atom_concat(S0, '...', Short)
    ;   Short = Task
    ).

bc_list(Dir) :-
    bc_files(Dir, Files),
    length(Files, N),
    format("cache: ~w~nentries: ~w~n", [Dir, N]),
    forall(member(File, Files),
           (   catch(bc_read(File, entry(Method, Task, Kind)), _, fail)
           ->  bc_short(Task, Short),
               format("  ~w  ~w  ~w  ~w~n", [File, Method, Kind, Short])
           ;   format("  ~w  unreadable~n", [File])
           )).

bc_stats(Dir) :-
    bc_files(Dir, Files),
    length(Files, N),
    findall(M, ( member(File, Files), catch(bc_read(File, entry(M, _, _)), _, fail) ), Ms),
    findall(x, member(plan, Ms), Plans),
    findall(x, member(derive, Ms), Derives),
    length(Plans, NP), length(Derives, ND),
    Other is N - NP - ND,
    format("cache: ~w~nentries: ~w~nplan: ~w~nderive: ~w~nother: ~w~n",
           [Dir, N, NP, ND, Other]).

bc_clear(Dir) :-
    bc_files(Dir, Files),
    length(Files, N),
    forall(member(File, Files), catch(delete_file(File), _, true)),
    findall(File, ( member(File, Files), exists_file(File) ), Left),
    length(Left, NLeft), Cleared is N - NLeft,
    format("cache: ~w~ncleared: ~w~n", [Dir, Cleared]),
    (   Left == [] -> true
    ;   format(user_error, "error: ~w could not be removed~n", [NLeft]),
        halt(1)
    ).

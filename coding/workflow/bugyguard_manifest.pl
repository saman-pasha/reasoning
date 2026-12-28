%% coding/workflow/bugyguard_manifest.pl -- create/list/verify artifact manifests.
%%
%%     cocolog -s coding/workflow/bugyguard_manifest.pl -- [OPTION ...]
%%
%% Creates manifest.json with SHA-256 hashes for every file under an artifact
%% directory (excluding the manifest itself), lists current file hashes, or
%% verifies a directory against its manifest. Writes <out>/summary.json.
%%
%% Options:
%%   --run DIR           artifact directory (alias --dir)
%%   --dir DIR           artifact directory
%%   --manifest FILE     manifest path (default <run>/manifest.json)
%%   --ignore PATH       relative path to ignore (repeatable)
%%   --create            create manifest.json
%%   --verify            verify directory against manifest (default)
%%   --list              list current files and SHA-256 hashes
%%   --out DIR           summary artifact directory
%%
%% Exit 0 when create/list succeeded or verify matched the manifest.

:- use_module('coding/workflow/manifest.pl').
:- use_module(library(json)).
:- use_module(library(os)).

main :-
    current_prolog_flag(argv, [_|Args0]),
    catch(bmf_main(Args0), E, (bmf_error(E), halt(1))).

bmf_error(bmf_usage(Why)) :- !,
    format(user_error, "usage error: ~w~n", [Why]).
bmf_error(E) :-
    format(user_error, "error: ~w~n", [E]).

bmf_main(Args) :-
    bmf_parse(Args, bmf_opts(Run, Manifest, Action, Ignore, Out0)),
    (   Out0 == ''
    ->  bmf_ensure_dir('coding/workflow/runs'),
        get_time(T0), Ti is round(T0),
        format(atom(Out), 'coding/workflow/runs/manifest-~d', [Ti])
    ;   Out = Out0
    ),
    bmf_ensure_dir(Out),
    bmf_options(Run, Manifest, Action, Ignore, Out, Options),
    workflow_manifest_run(Options, Report),
    Report = wp_report(Pass, Q, _, _, TotalSec, _Out),
    wp_json_get(Q, action, '', ActionOut),
    wp_json_get(Q, root, '', Root),
    wp_json_get(Q, manifest, '', ManOut),
    wp_json_get(Q, manifest_exists, @(false), ManExistsJ),
    wp_json_get(Q, file_count, 0, FileCount),
    wp_json_get(Q, total_bytes, 0, TotalBytes),
    wp_json_get(Q, verified, 0, Verified),
    wp_json_get(Q, missing, 0, Missing),
    wp_json_get(Q, changed, 0, Changed),
    wp_json_get(Q, extra, 0, Extra),
    wp_json_get(Q, missing_files, [], MissingFiles),
    wp_json_get(Q, changed_files, [], ChangedFiles),
    wp_json_get(Q, extra_files, [], ExtraFiles),
    wp_json_get(Q, files, [], Files),
    wp_json_get(Q, error, '', Error),
    ( ManExistsJ == @(true) -> ManExistsS = yes ; ManExistsS = no ),
    bmf_bool(Pass, PassS),
    format("tool: bugyguard manifest  pass=~w~n", [PassS]),
    format("action: ~w  root: ~w~n", [ActionOut, Root]),
    format("manifest: ~w  exists=~w~n", [ManOut, ManExistsS]),
    ( Ignore \== [] -> format("ignored: ~w~n", [Ignore]) ; true ),
    format("files=~w total_bytes=~w  verified=~w missing=~w changed=~w extra=~w~n",
           [FileCount, TotalBytes, Verified, Missing, Changed, Extra]),
    ( MissingFiles \== [] -> format("missing_files: ~w~n", [MissingFiles]) ; true ),
    ( ChangedFiles \== [] -> format("changed_files: ~w~n", [ChangedFiles]) ; true ),
    ( ExtraFiles \== [] -> format("extra_files: ~w~n", [ExtraFiles]) ; true ),
    forall(member(Row, Files),
           ( wp_json_get(Row, path, '', Path),
             wp_json_get(Row, bytes, 0, Bytes),
             wp_json_get(Row, sha256, '', Hash),
             format("file: ~w bytes=~w sha256=~w~n", [Path, Bytes, Hash])
           )),
    ( Error \== '' -> format("error: ~w~n", [Error]) ; true ),
    format("time: ~ws~nartifacts: ~w~n", [TotalSec, Out]),
    ( Pass == true -> halt(0) ; halt(1) ).

bmf_options(Run, Manifest, Action, Ignore, Out, Options) :-
    ( Ignore == [] -> IOpts = [] ; IOpts = [ignore(Ignore)] ),
    append(IOpts, [dir(Run), manifest(Manifest), action(Action), out(Out)],
           Raw),
    findall(O, (member(O, Raw), bmf_opt_keep(O)), Options).

bmf_opt_keep(dir(D)) :- D \== ''.
bmf_opt_keep(manifest(M)) :- M \== ''.
bmf_opt_keep(action(_)).
bmf_opt_keep(ignore(L)) :- L \== [].
bmf_opt_keep(out(_)).

bmf_bool(@(true), true) :- !.
bmf_bool(@(false), false) :- !.
bmf_bool(X, X).

bmf_parse(Args, Opts) :-
    bmf_loop(Args, bmf_opts('', '', verify, [], ''), Opts).

bmf_loop([], O, O).
bmf_loop(['--run', R|As], bmf_opts(_, M, A, I, O), Res) :- !,
    bmf_loop(As, bmf_opts(R, M, A, I, O), Res).
bmf_loop(['--dir', R|As], bmf_opts(_, M, A, I, O), Res) :- !,
    bmf_loop(As, bmf_opts(R, M, A, I, O), Res).
bmf_loop(['--manifest', M0|As], bmf_opts(R, _, A, I, O), Res) :- !,
    bmf_atom_arg(M0, M),
    bmf_loop(As, bmf_opts(R, M, A, I, O), Res).
bmf_loop(['--ignore', G0|As], bmf_opts(R, M, A, I, O), Res) :- !,
    bmf_atom_arg(G0, G),
    ( memberchk(G, I) -> I1 = I ; append(I, [G], I1) ),
    bmf_loop(As, bmf_opts(R, M, A, I1, O), Res).
bmf_loop(['--create'|As], bmf_opts(R, M, _, I, O), Res) :- !,
    bmf_loop(As, bmf_opts(R, M, create, I, O), Res).
bmf_loop(['--verify'|As], bmf_opts(R, M, _, I, O), Res) :- !,
    bmf_loop(As, bmf_opts(R, M, verify, I, O), Res).
bmf_loop(['--list'|As], bmf_opts(R, M, _, I, O), Res) :- !,
    bmf_loop(As, bmf_opts(R, M, list, I, O), Res).
bmf_loop(['--out', D|As], bmf_opts(R, M, A, I, _), Res) :- !,
    bmf_loop(As, bmf_opts(R, M, A, I, D), Res).
bmf_loop([X|_], _, _) :-
    format(atom(Why), 'unknown argument ~w', [X]),
    throw(bmf_usage(Why)).

bmf_atom_arg(X, A) :-
    ( atom(X) -> A = X
    ; string(X) -> atom_string(A, X)
    ; A = ''
    ).

bmf_ensure_dir(Dir) :-
    (   exists_directory(Dir)
    ->  true
    ;   catch(make_directory(Dir), _, true)
    ).

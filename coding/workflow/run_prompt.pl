%% coding/workflow/run_prompt.pl -- CLI for the prompt-driven general
%% reasoning workflow. Any task prompt goes through the six stages; no
%% task-specific domain is required. The model supplies facts only and the
%% reasoning compiler writes Cocolog, Python and C programs.
%%
%%     cocolog -s coding/workflow/run_prompt.pl -- --prompt TEXT [OPTION ...]
%%     cocolog -s coding/workflow/run_prompt.pl -- --prompt-file FILE [OPTION ...]
%%
%% Options:
%%   --out DIR           artifact directory (default under coding/workflow/runs)
%%   --method M          plan (method A) or derive (method B, default)
%%   --repairs N         model fact repair rounds (2)
%%   --targets A,B,C     cocolog,python,c (default all three)
%%   --name N            program name for the written sources (task)
%%   --write-dir DIR     also write the generated sources into DIR
%%   --charter-file FILE supply a JSON task charter instead of extracting one\n%%   --replace           overwrite conflicting workspace files (diff saved)\n%%   --history-file FILE append run records to FILE\n%%   --no-history        do not append a run record
%%
%% Exit 0 when the prompt was planned, proof obligations held, and every
%% written target ran on the examples with the reference outcome.

:- use_module('coding/workflow/prompt_workflow.pl').
:- use_module(library(os)).

main :-
    current_prolog_flag(argv, [_|Args0]),
    catch(wpr_main(Args0), E, (wpr_error(E), halt(1))).

wpr_error(wpr_usage(Why)) :- !,
    format(user_error, "usage error: ~w~n", [Why]).
wpr_error(E) :-
    format(user_error, "error: ~w~n", [E]).

wpr_main(Args) :-
    wpr_parse(Args, wpr_opts(Text0, File, Out0, Method, Repairs, Targets, Name, WriteDir, CharterFile, Replace, HistoryFile)),
    (   File \== ''
    ->  (   catch(read_file_to_codes(File, Codes), _, fail)
        ->  atom_codes(Text, Codes)
        ;   format(atom(Why), 'cannot read --prompt-file ~w', [File]),
            throw(wpr_usage(Why))
        )
    ;   Text = Text0
    ),
    Text \== '',
    (   Out0 == ''
    ->  wpr_ensure_dir('coding/workflow/runs'),
        get_time(T0), Ti is round(T0),
        format(atom(Out), 'coding/workflow/runs/prompt-~d', [Ti])
    ;   Out = Out0
    ),
    wpr_ensure_dir(Out),
    Options = [out(Out), method(Method), repairs(Repairs),
               targets(Targets), name(Name), write_dir(WriteDir),
               charter_file(CharterFile), replace(Replace),
               history_file(HistoryFile)],
    workflow_prompt_run(Text, Options, Report),
    Report = wp_report(Pass, Quality, Usage, Source, TotalSec, _Out),
    wp_json_get(Quality, proof_pass, @(false), ProofPass),
    wp_json_get(Quality, execution_pass, @(false), ExecPass),
    wp_json_get(Quality, examples, 0, Examples),
    wpr_bool(Pass, PassS),
    wpr_bool(ProofPass, ProofS),
    wpr_bool(ExecPass, ExecS),
    format("prompt: ~w~n", [Text]),
    format("quality: pass=~w proof=~w execution=~w examples=~w~n",
           [PassS, ProofS, ExecS, Examples]),
    format("knowledge: source=~w tokens=~w~n", [Source, Usage]),
    format("time: ~ws~nartifacts: ~w~n", [TotalSec, Out]),
    (   Pass == true -> halt(0) ; halt(1) ).

wpr_bool(@(true), true) :- !.
wpr_bool(@(false), false) :- !.
wpr_bool(X, X).

wpr_parse(Args, Opts) :-
    wpr_loop(Args, wpr_opts('', '', '', derive, 2,
                            [cocolog, python, c], task, '', '',
                            false, ''), Opts).

wpr_loop([], O, O).
wpr_loop(['--prompt', P|As], wpr_opts(_, F, Out, M, R, T, N, W, C, Rep, H), O) :- !,
    wpr_loop(As, wpr_opts(P, F, Out, M, R, T, N, W, C, Rep, H), O).
wpr_loop(['--prompt-file', F|As], wpr_opts(T, _, Out, M, R, Ts, N, W, C, Rep, H), O) :- !,
    wpr_loop(As, wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, H), O).
wpr_loop(['--out', D|As], wpr_opts(T, F, _, M, R, Ts, N, W, C, Rep, H), O) :- !,
    wpr_loop(As, wpr_opts(T, F, D, M, R, Ts, N, W, C, Rep, H), O).
wpr_loop(['--write-dir', D|As], wpr_opts(T, F, Out, M, R, Ts, N, _, C, Rep, H), O) :- !,
    wpr_loop(As, wpr_opts(T, F, Out, M, R, Ts, N, D, C, Rep, H), O).
wpr_loop(['--charter-file', C|As], wpr_opts(T, F, Out, M, R, Ts, N, W, _, Rep, H), O) :- !,
    wpr_loop(As, wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, H), O).
wpr_loop(['--replace'|As], wpr_opts(T, F, Out, M, R, Ts, N, W, C, _, H), O) :- !,
    wpr_loop(As, wpr_opts(T, F, Out, M, R, Ts, N, W, C, true, H), O).
wpr_loop(['--history-file', H0|As], wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, _), O) :- !,
    wpr_loop(As, wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, H0), O).
wpr_loop(['--no-history'|As], wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, _), O) :- !,
    wpr_loop(As, wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, off), O).
wpr_loop(['--method', M|As], wpr_opts(T, F, Out, _, R, Ts, N, W, C, Rep, H), O) :- !,
    ( memberchk(M, [plan, derive]) -> true
    ; throw(wpr_usage('--method: plan or derive')) ),
    wpr_loop(As, wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, H), O).
wpr_loop(['--repairs', R0|As], wpr_opts(T, F, Out, M, _, Ts, N, W, C, Rep, H), O) :- !,
    ( atom_number(R0, R), integer(R), R >= 0 -> true
    ; throw(wpr_usage('--repairs: a non-negative integer')) ),
    wpr_loop(As, wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, H), O).
wpr_loop(['--targets', L0|As], wpr_opts(T, F, Out, M, R, _, N, W, C, Rep, H), O) :- !,
    split_string(L0, ",", "", Parts),
    findall(A, ( member(S, Parts), atom_string(A, S), memberchk(A, [cocolog, python, c]) ), Ts),
    Ts \== [],
    wpr_loop(As, wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, H), O).
wpr_loop(['--name', N|As], wpr_opts(T, F, Out, M, R, Ts, _, W, C, Rep, H), O) :- !,
    wpr_loop(As, wpr_opts(T, F, Out, M, R, Ts, N, W, C, Rep, H), O).
wpr_loop([X|_], _, _) :-
    format(atom(Why), 'unknown argument ~w', [X]),
    throw(wpr_usage(Why)).

wpr_ensure_dir(Dir) :-
    (   catch(make_directory(Dir), _, fail) -> true ; true ).

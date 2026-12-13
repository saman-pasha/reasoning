%% tools/plan/code.pl -- a task said in words, made a program: the facts
%% from a language model, the code from rules (coding/plan/).
%%
%%     cocolog -s tools/plan/code.pl -- [OPTION ...] TASK WORDS ...
%%
%% Options:
%%   --target T    cocolog (the default), python, c, or ir (the program as
%%                 a term)
%%   --name N      the program's name (task)
%%   --repairs R   repair rounds at most (2)
%%   --file F      the task is the text of F
%%   --method M    derive (the default since 2.15.0: coding/plan/
%%                 derive.pl, method B, the reasoning asking about one
%%                 concept at a time and finding definitions itself) or
%%                 plan (method A, coding/plan/ask.pl: one question for
%%                 every sheet; the default through 2.14.0)
%%   --library L   (derive) a concept library file: its concepts are known
%%                 from the start, and the program's new concepts are
%%                 written to it
%%
%% The program goes to stdout; each round and its faults, and the
%% examples run by the written program, go to stderr. Exit 0 where the
%% program was made and the written program gives each example's outcome,
%% 1 where not. The model is library(reasoning/live)'s: REASON_LIVE_KEY,
%% REASON_LIVE_MODEL and the rest of its header.

:- use_module('coding/plan/ask.pl').
:- use_module('coding/plan/derive.pl').
:- use_module('coding/compiler/run.pl').
:- use_module(library(reasoning/reason)).

main :-
    current_prolog_flag(argv, [_|Args0]),
    (   append(B, ['--method', M|A], Args0)
    ->  (   memberchk(M, [plan, derive]) -> true
        ;   format(user_error, "--method: plan or derive~n", []), halt(1)
        ),
        append(B, A, Args)
    ;   M = derive, Args = Args0
    ),
    (   append(B1, ['--library', LF|A1], Args)
    ->  append(B1, A1, Args2), LOpts = [library(LF)]
    ;   Args2 = Args, LOpts = []
    ),
    (   catch(pc_options(Args2, o(cocolog, task, 2, []), O), pc_usage(U), ( format(user_error, "~w~n", [U]), fail ))
    ->  true
    ;   format(user_error, "usage: cocolog -s tools/plan/code.pl -- [--method derive|plan] [--library L] [--target cocolog|python|c|ir] [--name N] [--repairs R] [--file F | TASK WORDS ...]~n", []),
        halt(1)
    ),
    O = o(Target, Name, R, Words),
    (   Words == [] -> format(user_error, "no task~n", []), halt(1) ; true ),
    atomic_list_concat(Words, ' ', Task),
    (   M == derive
    ->  append([name(Name), repairs(R)], LOpts, DOpts),
        program_derive(Task, DOpts, Result)
    ;   program_plan(Task, [name(Name), repairs(R)], Result)
    ),
    (   Result = planned(P, Sheets, Log)
    ->  pc_log(Log),
        pc_write(Target, P),
        pc_run(Target, P, Sheets, Ok),
        ( Ok == yes -> halt(0) ; halt(1) )
    ;   Result = failed(Faults, Log),
        pc_log(Log),
        (   Log == []
        ->  atomic_list_concat(Faults, '; ', FT),
            format(user_error, "not made: ~w~n", [FT])
        ;   length(Faults, K),
            format(user_error, "not made: ~d fault(s) in the last reply~n", [K])
        ),
        halt(1)
    ).

pc_options([], O, O).
pc_options(['--target', T|As], o(_, N, R, W), O) :- !,
    (   memberchk(T, [cocolog, python, c, ir]) -> true ; throw(pc_usage('--target: cocolog, python, c or ir')) ),
    pc_options(As, o(T, N, R, W), O).
pc_options(['--name', N|As], o(T, _, R, W), O) :- !,
    pc_options(As, o(T, N, R, W), O).
pc_options(['--repairs', R0|As], o(T, N, _, W), O) :- !,
    (   atom_number(R0, R), integer(R), R >= 0 -> true ; throw(pc_usage('--repairs: a number')) ),
    pc_options(As, o(T, N, R, W), O).
pc_options(['--file', F|As], o(T, N, R, W), O) :- !,
    (   catch(read_file_to_codes(F, Cs), _, fail) -> atom_codes(A, Cs) ; throw(pc_usage('--file: no such file')) ),
    append(W, [A], W1),
    pc_options(As, o(T, N, R, W1), O).
pc_options([A|As], o(T, N, R, W), O) :-
    append(W, [A], W1),
    pc_options(As, o(T, N, R, W1), O).

pc_log(Log) :-
    forall(nth1(I, Log, round(Round, Fs)),
           (   length(Fs, K),
               format(user_error, "round ~d (~w): ~d fault(s)~n", [I, Round, K]),
               forall(member(F, Fs), format(user_error, "  - ~w~n", [F]))
           )).

pc_write(ir, P) :- !,
    print(P), nl.
pc_write(Target, P) :-
    program_source(Target, P, Text),
    format("~s", [Text]).

%% The examples, run by the program as written: the written program's
%% outcomes are the reference's, or the writer is at fault.
pc_run(ir, _, _, yes) :- !.
pc_run(Target, P, Sheets, Ok) :-
    findall(call(F, A), ( member(sheet(F, _, _, _, _, Exs, _), Sheets), member(example(A, _), Exs) ), Cs),
    findall(I-C, nth1(I, Cs, C), Calls),
    program_run(Target, P, Calls, R),
    (   R = outcomes(Pairs)
    ->  findall(I, ( member(I-call(F, A), Calls), memberchk(I-O, Pairs),
                     program_call(P, F, A, W), O \== W ), Bad),
        length(Calls, N), length(Bad, NB),
        K is N - NB,
        format(user_error, "the examples run as ~w: ~d of ~d as the reference~n", [Target, K, N]),
        ( Bad == [] -> Ok = yes ; Ok = no )
    ;   format(user_error, "the ~w program did not run: ~q~n", [Target, R]),
        Ok = no
    ).

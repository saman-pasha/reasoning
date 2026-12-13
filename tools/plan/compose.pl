%% tools/plan/compose.pl -- a function made from its facts and a library
%% of concepts, with NO model (since 2.15.0): program_compose/4 of
%% coding/plan/derive.pl.
%%
%%     cocolog -s tools/plan/compose.pl -- --library L [OPTION ...] SIGNATURE FACT ...
%%
%% SIGNATURE is `name(p: type, ...) -> type'; each FACT is `name(args) is
%% VALUE', the arguments and the value as JSON (`count_primes(10) is 4').
%% The library is a file program_derive/3's library(L) wrote (code.pl's
%% `--library L'): the search composes a definition over its concepts and
%% helpers of its own, and the program is built and checked. No model is
%% asked anything, and no key is read.
%%
%% Options:
%%   --library L   the library (needed)
%%   --target T    cocolog (the default), python, c, or ir (the program as
%%                 a term)
%%   --seconds S   cputime for the search (30)
%%   --no-learn    do not write the program's new concepts to the library
%%
%% The program goes to stdout; the rounds, and the facts run by the
%% written program, go to stderr. Exit 0 where the program was made and
%% the written program gives each fact's outcome, 1 where not.

:- use_module('coding/plan/derive.pl').
:- use_module('coding/compiler/run.pl').

main :-
    current_prolog_flag(argv, [_|Args]),
    (   catch(cp_options(Args, o(none, cocolog, 30, true, []), O), cp_usage(U), ( format(user_error, "~w~n", [U]), fail ))
    ->  true
    ;   format(user_error, "usage: cocolog -s tools/plan/compose.pl -- --library L [--target cocolog|python|c|ir] [--seconds S] [--no-learn] SIGNATURE FACT ...~n", []),
        halt(1)
    ),
    O = o(LF, Target, DS, Learn, Words),
    (   LF == none -> format(user_error, "no --library~n", []), halt(1) ; true ),
    (   Words = [SigText|FactTexts], dv_parse_signature(SigText, Sig)
    ->  true
    ;   format(user_error, "the first argument is not `name(p: type, ...) -> type'~n", []), halt(1)
    ),
    Sig = sig(N, _, _),
    findall(F, ( member(T, FactTexts), dv_fact(T, N, F) ), Fs0),
    (   member(Bad, Fs0), \+ Bad = fact(_, _, _)
    ->  ( atom(Bad) -> format(user_error, "~w~n", [Bad]) ; format(user_error, "a fact of another name: ~w~n", [N]) ),
        halt(1)
    ;   true
    ),
    (   Fs0 == [] -> format(user_error, "no fact~n", []), halt(1) ; true ),
    program_compose(Sig, Fs0, [library(LF), seconds(DS), learn(Learn)], Result),
    (   Result = planned(P, _, Log)
    ->  cp_log(Log),
        cp_write(Target, P),
        cp_run(Target, P, Fs0, Ok),
        ( Ok == yes -> halt(0) ; halt(1) )
    ;   Result = failed(Faults, Log),
        cp_log(Log),
        atomic_list_concat(Faults, '; ', FT),
        format(user_error, "not made: ~w~n", [FT]),
        halt(1)
    ).

cp_options([], O, O).
cp_options(['--library', L|As], o(_, T, S, Ln, W), O) :- !,
    cp_options(As, o(L, T, S, Ln, W), O).
cp_options(['--target', T|As], o(L, _, S, Ln, W), O) :- !,
    (   memberchk(T, [cocolog, python, c, ir]) -> true ; throw(cp_usage('--target: cocolog, python, c or ir')) ),
    cp_options(As, o(L, T, S, Ln, W), O).
cp_options(['--seconds', S0|As], o(L, T, _, Ln, W), O) :- !,
    (   atom_number(S0, S), S > 0 -> true ; throw(cp_usage('--seconds: a number')) ),
    cp_options(As, o(L, T, S, Ln, W), O).
cp_options(['--no-learn'|As], o(L, T, S, _, W), O) :- !,
    cp_options(As, o(L, T, S, false, W), O).
cp_options([A|As], o(L, T, S, Ln, W), O) :-
    append(W, [A], W1),
    cp_options(As, o(L, T, S, Ln, W1), O).

cp_log(Log) :-
    forall(nth1(I, Log, round(Round, Fs)),
           (   length(Fs, K),
               format(user_error, "round ~d (~w): ~d fault(s)~n", [I, Round, K])
           )).

cp_write(ir, P) :- !,
    print(P), nl.
cp_write(Target, P) :-
    program_source(Target, P, Text),
    format("~s", [Text]).

%% The facts, run by the program as written.
cp_run(ir, _, _, yes) :- !.
cp_run(Target, P, Facts, Ok) :-
    findall(I-call(F, A), nth1(I, Facts, fact(F, A, _)), Calls),
    program_run(Target, P, Calls, R),
    (   R = outcomes(Pairs)
    ->  findall(I, ( member(I-call(F, A), Calls), memberchk(I-O, Pairs),
                     program_call(P, F, A, W), O \== W ), Bad),
        length(Calls, N), length(Bad, NB),
        K is N - NB,
        format(user_error, "the facts run as ~w: ~d of ~d as the reference~n", [Target, K, N]),
        ( Bad == [] -> Ok = yes ; Ok = no )
    ;   format(user_error, "the ~w program did not run: ~q~n", [Target, R]),
        Ok = no
    ).

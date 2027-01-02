%% coding/bench/facts/run.pl -- the program of the benchmark. The head of runner.pl beside
%% this file has the options of a run, and the head of report.pl those of the report.
%%
%%     cocolog -s coding/bench/facts/run.pl -- --out DIR --limit USD --price IN,OUT,READ,WRITE ...
%%     cocolog -s coding/bench/facts/run.pl -- report DIR ...

:- use_module('coding/bench/facts/runner.pl').
:- use_module('coding/bench/facts/report.pl').

main :-
    current_prolog_flag(argv, [_|Args]),
    catch(( Args = [report, Dir|As] -> fr_main(Dir, As) ; fb_main(Args) ), E,
          ( fb_error_text(E, T), format(user_error, "error: ~w~n", [T]), halt(2) )).

%% coding/repo/mend_step_main.pl -- mend_step.pl from a shell (coding/endpoint/tools/step.sh):
%%   cocolog -s coding/repo/mend_step_main.pl -- REPO WORK JOBS COMMIT GATES REVIEW     REVIEW seconds, 0 none; COMMIT yes|no; GATES names with a comma between, usual (no
%%   more than those a step is proved by there), or none
:- use_module('coding/repo/mend_step.pl').
main :-
    current_prolog_flag(argv, [_, Repo, W, JA, Co, GA, RA]), atom_number(JA, J), atom_number(RA, Rv), ( GA == none -> Gs = none ; GA == usual -> Gs = [] ; atomic_list_concat(Gs, ',', GA) ), ( Co == yes -> Do = true ; Do = false ),
    ( catch(mend_step(Repo, W, [jobs(J), gates(Gs), commit(Do), review(Rv)], step(V, C, Vs, Ns)), step_stopped, fail) -> true ; format("no step is made~n"), halt(1) ),
    format("~w: ~w~n", [V, C]), forall(member(v(N, X, Y), Vs), format("~w ~w ~w~n", [N, X, Y])), forall(member(N, Ns), format("note: ~w~n", [N])).

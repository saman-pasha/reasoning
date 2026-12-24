%% coding/repo/pick_main.pl -- pick.pl from a shell (coding/endpoint/tools/pick.sh):
%%   cocolog -s coding/repo/pick_main.pl -- REPO WORK JOBS say                             the task that the loop selects, and why it leaves the rest
%%   cocolog -s coding/repo/pick_main.pl -- REPO WORK JOBS do ROUNDS COMMIT GATES REVIEW   ... done: the repair, and the step of the repository
%%                                                                                         (mend_step_main.pl says what the last three are), ROUNDS times at most
:- use_module('coding/repo/pick.pl').
main :- current_prolog_flag(argv, [_, Repo, W, JA, Do|More]), atom_number(JA, J), ( catch(main(Do, Repo, W, J, More, X), todo_no_translator(R), ( format(user_error, "pick.sh: no translator that the loop knows is in ~w~n", [R]), X = 2 )) -> true ; X = 2 ), halt(X).
main(say, Repo, W, J, _, X) :- !, pick(Repo, [work(W), jobs(J)], P), pick_say(P), P = picked(T, _), ( T == none -> X = 1 ; T = task(_, Ps, _), pick_files(W, Ps), X = 0 ).
main(do, Repo, W, J, [NA, Co, GA, RA], X) :-
    atom_number(NA, N), atom_number(RA, Rv), ( GA == none -> Gs = none ; GA == usual -> Gs = [] ; atomic_list_concat(Gs, ',', GA) ), ( Co == yes -> Cm = true ; Cm = false ),
    pick_rounds(Repo, [work(W), jobs(J), gates(Gs), commit(Cm), review(Rv)], N, Ds), ( Ds = [stopped(E)|_], E = todo_no_translator(_) -> throw(E) ; true ), forall(member(D, Ds), main_done(D)), ( Ds = [done(_, _, _)|_] -> X = 0 ; Ds = [stopped(_)|_] -> X = 2 ; X = 1 ).
%% how many of the task's programs are right now: a revision has mended those of the last version's pass as well
main_done(done(picked(task(_, Ps, _), _), mended(_, Ids, Rs, _, _, _), step(V, C, Vs, Ns))) :- !,
    length(Ps, NF), findall(Id, ( member(p(Id, _, _, _), Ps), memberchk(Id, Ids) ), Is), length(Is, NI), format("~w: ~w~n~w of ~w open programs, by ~w~n", [V, C, NI, NF, Rs]), forall(member(v(N, X, Y), Vs), format("~w ~w ~w~n", [N, X, Y])), forall(member(N, Ns), format("note: ~w~n", [N])).
main_done(D) :- ( D = nothing(_) -> M = 'no open program is one that the loop can do' ; D = no_change(_) -> M = 'the loop has no change that makes any of them right and stands the proof' ; D = stopped(E) -> format(atom(M), 'the round stopped: ~q', [E]) ; M = 'the repair is made, and no step of it' ), format("~w~n", [M]).

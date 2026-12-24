%% how often is a goal with ONE answer called? (P's header: "a goal with one answer runs once"; Q's: "B RUNS ONCE")
%% one/1 leaves no choice point, last/1 has one answer and leaves one, text/1's one answer holds a string
:- use_module(library(andpar)).
:- dynamic(ran/1).
one(1).
last(1).
last(_) :- fail.
text(S) :- atom_string(abc, S).
note(W, G) :- assertz(ran(W)), call(G).
count(W, N) :- findall(x, retract(ran(W)), L), length(L, N).
ask(G, NA, NB) :- retractall(ran(_)), findall(x, G, L), length(L, K), count(a, NA), count(b, NB), nb_setval(answers, K).
say(Name, G) :-
    ask(G, A1, B1), nb_getval(answers, K1),
    async_run(ask(G, _, _), ask(_, A2, B2)), nb_getval(answers, K2),
    format("~w: outside a world ~w answer(s), A called ~w, B called ~w; inside ~w answer(s), A called ~w, B called ~w~n", [Name, K1, A1, B1, K2, A2, B2]).
main :-
    say('one & one', note(a, one(_)) & note(b, one(_))),
    say('one & last', note(a, one(_)) & note(b, last(_))),
    say('last & one', note(a, last(_)) & note(b, one(_))),
    say('one & text', note(a, one(_)) & note(b, text(_))),
    say('text & one', note(a, text(_)) & note(b, one(_))),
    say('member 3 & member 2', note(a, member(_, [1, 2, 3])) & note(b, member(_, [u, v]))),
    say('the comma: member 3, member 2', ( note(a, member(_, [1, 2, 3])), note(b, member(_, [u, v])) )).

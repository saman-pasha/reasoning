:- use_module(library(andpar)).
:- dynamic(ev/1).
p(1). p(2).
q(a). q(b).
note(X) :- assertz(ev(X)).
evs(L) :- findall(X, retract(ev(X)), L).

run(L, G1, G2) :-
    evs(_), res(G1, R1), evs(E1), res(G2, R2), evs(E2),
    ( R1 =@= R2, E1 == E2 -> V = same ; V = 'DIFFER' ),
    format("~w: ~w~n     , ~q ~q~n     & ~q ~q~n", [L, V, R1, E1, R2, E2]).
res(G-T, R) :- catch(( findall(T, G, L), R = L ), E, R = threw(E)).

main :-
    run('around, det', setup_call_cleanup(note(s), ( p(X1), X1 = 2, q(Y1), Y1 = b ), note(c))-x,
                       setup_call_cleanup(note(s), ( ( p(X2), X2 = 2 ) & ( q(Y2), Y2 = b ) ), note(c))-x),
    run('around, all answers', setup_call_cleanup(note(s), ( p(X3), q(Y3) ), note(c))-(X3-Y3),
                       setup_call_cleanup(note(s), ( p(X4) & q(Y4) ), note(c))-(X4-Y4)),
    run('around, once', once(setup_call_cleanup(note(s), ( p(X5), q(Y5) ), note(c)))-(X5-Y5),
                       once(setup_call_cleanup(note(s), ( p(X6) & q(Y6) ), note(c)))-(X6-Y6)),
    run('around, B fails', setup_call_cleanup(note(s), ( p(_), fail ), note(c))-x,
                       setup_call_cleanup(note(s), ( p(_) & fail ), note(c))-x),
    run('around, B throws', setup_call_cleanup(note(s), ( p(_), throw(z) ), note(c))-x,
                       setup_call_cleanup(note(s), ( p(_) & throw(z) ), note(c))-x),
    run('catcher, det', ( setup_call_catcher_cleanup(true, ( true, true ), C1, note(C1)) )-x,
                       ( setup_call_catcher_cleanup(true, ( true & true ), C2, note(C2)) )-x),
    run('catcher, last answer', ( setup_call_catcher_cleanup(true, ( p(X7), true ), C3, note(C3)) )-X7,
                       ( setup_call_catcher_cleanup(true, ( p(X8) & true ), C4, note(C4)) )-X8),
    run('catcher, last answer of B', ( setup_call_catcher_cleanup(true, ( true, p(X9) ), C5, note(C5)) )-X9,
                       ( setup_call_catcher_cleanup(true, ( true & p(X10) ), C6, note(C6)) )-X10),
    run('inside A, det', ( setup_call_cleanup(note(s), true, note(c)), note(b) )-x,
                       ( setup_call_cleanup(note(s), true, note(c)) & note(b) )-x),
    run('inside A, all', ( setup_call_cleanup(note(s), p(X11), note(c)), true )-X11,
                       ( setup_call_cleanup(note(s), p(X12), note(c)) & true )-X12),
    run('inside B, all', ( true, setup_call_cleanup(note(s), p(X13), note(c)) )-X13,
                       ( true & setup_call_cleanup(note(s), p(X14), note(c)) )-X14),
    run('inside A, once', once(( setup_call_cleanup(note(s), p(X15), note(c)), true ))-X15,
                       once(( setup_call_cleanup(note(s), p(X16), note(c)) & true ))-X16),
    run('inside A, B fails', ( setup_call_cleanup(note(s), p(_), note(c)), fail )-x,
                       ( setup_call_cleanup(note(s), p(_), note(c)) & fail )-x),
    run('inside B, A fails', ( fail, setup_call_cleanup(note(s), p(_), note(c)) )-x,
                       ( fail & setup_call_cleanup(note(s), p(_), note(c)) )-x),
    run('catcher inside A, B fails', ( setup_call_catcher_cleanup(true, p(_), C7, note(C7)), fail )-x,
                       ( setup_call_catcher_cleanup(true, p(_), C8, note(C8)) & fail )-x),
    run('catcher inside A, B throws', ( setup_call_catcher_cleanup(true, p(_), C9, note(C9)), throw(z) )-x,
                       ( setup_call_catcher_cleanup(true, p(_), C10, note(C10)) & throw(z) )-x),
    run('with cleanup inside A binding', ( setup_call_cleanup(X17 = 1, true, note(X17)), true )-X17,
                       ( setup_call_cleanup(X18 = 1, true, note(X18)) & true )-X18).

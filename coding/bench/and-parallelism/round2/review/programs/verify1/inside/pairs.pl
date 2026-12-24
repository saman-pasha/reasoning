%% every pair of a two-element list and a list of 6000: 12000 answers
:- use_module(library(andpar)).
main :- numlist(1, 6000, L), nb_setval(l, L), async_run(pairs).
pairs :- nb_getval(l, L), get_time(T0),
    catch(( findall(X-Y, ( member(X, [a, b]) & member(Y, L) ), Ps), length(Ps, N) ), error(E, _), N = E),
    get_time(T1), D is round((T1 - T0) * 10) / 10, print(answers(N)), ( D > 1 -> write(' after '), write(D), write(' s') ; true ), nl.

%% coding/repo/fixtures/cct_seq.pl -- a table of systems code written by
%% the Cocolog writer, held to swipl 9.0.4 (2.75.0). The char_conversion
%% program (swipl's pl-prims.c char_conversion/2 and
%% current_char_conversion/2, its table of 256 first entries) is written as
%% clauses of a Prolog half, its entries renamed t_cc/2 and t_ccc/3 (the
%% first answer of current_char_conversion/2: an ISO predicate's name is
%% not the half's to take over), and run in Cocolog; swipl runs the same
%% goals, in order, the table's state carried from each to the next, with
%% its own char_conversion/2 and current_char_conversion/2. The two lists
%% must be the same. cct_main(Sys) prints them, Sys swipl or written.

cct_goals([ccc(a, _), cc(a, b), ccc(a, _), ccc(b, _), cc(b, c), ccc(b, _), cc(a, a), ccc(a, _),
           cc(_, b), cc(1, b), cc(ab, b), cc(a, f(x)), ccc(1, _), cc('\x00E9\', z), ccc('\x00E9\', _),
           cc(z, '\x00E9\'), ccc(z, _)]).

cct_run(Sys, cc(A, B), R) :-
    catch(( cct_cc(Sys, A, B) -> R = cc(A, B) ; R = fail ), E, ( E = error(F, _) -> R = error(F) ; R = caught(E) )).
cct_run(Sys, ccc(A, X), R) :-
    catch(( cct_ccc(Sys, A, X) -> R = ccc(A, X) ; R = fail ), E, ( E = error(F, _) -> R = error(F) ; R = caught(E) )).

cct_cc(swipl, A, B) :- char_conversion(A, B).
cct_cc(written, A, B) :- t_cc(A, B).
cct_ccc(swipl, A, X) :- current_char_conversion(A, X).
cct_ccc(written, A, X) :- t_ccc(A, X, _).

cct_main(Sys) :-
    cct_goals(Gs),
    forall(member(G, Gs), ( cct_run(Sys, G, R), print(R), nl )).

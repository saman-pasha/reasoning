%% B raises a ball that holds a cyclic term: the handler written for (A, B) must catch it
:- use_module(library(andpar)).
main :- async_run(go).
go :-
    ( catch(( catch(( true & ( X = [a|X], atom_length(X, _) ) ), error(type_error(T, _), _), ( print(caught_type_error(T)), nl )) ), Other, ( write('not caught by it: '), write_term(Other, [max_depth(8)]), nl )) -> true ; write(failed), nl ),
    ( catch(( catch(( true & ( Y = f(Y), throw(my(Y)) ) ), my(_), ( print(caught_my), nl )) ), Other2, ( write('not caught by it: '), write_term(Other2, [max_depth(8)]), nl )) -> true ; write(failed), nl ),
    ( true & ( atom_string(s, S), Z = f(S, Z) ) ), ( Z = f(S1, _), string(S1), cyclic_term(Z) -> print(cyclic_with_string_ok) ; print(bad) ), nl.

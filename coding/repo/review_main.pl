%% coding/repo/review_main.pl -- the review from a shell (coding/endpoint/tools/review.sh)
:- use_module('coding/repo/review.pl').

main :-
    current_prolog_flag(argv, [_, Repo|As]),
    review_args(As, Os),
    catch(review([repo(Repo)|Os], R), E, ( print_message(error, E), halt(2) )),
    R = review(Cs, Gs, Fs),
    (   Cs == [], Gs == []
    ->  format(user_error, "review.sh: ~w holds nothing that it can judge, no compiler that it knows and no gate~n", [Repo]),
        halt(2)
    ;   true
    ),
    review_text(R, T), write(T),
    ( ( Fs \== [] ; member(gate(_, red, _, _), Gs) ) -> halt(1) ; true ).

review_args([], []).
review_args(['--no-gates'|As], [gates(false)|Os]) :- !, review_args(As, Os).
review_args([O, V|As], [T|Os]) :-
    memberchk(O-N, ['--seconds'-seconds, '--jobs'-jobs, '--seed'-seed, '--most'-most, '--work'-work, '--text'-text]), !,
    ( N == text -> read_file_to_codes(V, Cs), atom_codes(X, Cs) ; atom_number(V, X) -> true ; X = V ),
    T =.. [N, X], review_args(As, Os).
review_args([O|_], _) :-
    sub_atom(O, 0, 2, _, '--'), !,
    format(user_error, "review.sh: no option ~w, or no value for it~n", [O]),
    halt(2).
review_args([B|As], [base(B)|Os]) :- review_args(As, Os).

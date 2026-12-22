%% coding/repo/toy -- A SMALL TRANSLATOR WITH TWO FAULTS, for the test of mend.pl (coding/endpoint/test.pl).
%%
%% It takes C or C++ to C or C++: the words of a file, one unit, the words
%% written again, and clang does the rest. It is wrong in two ways: it
%% refuses a typedef of an unnamed struct, and takes n::t for the t that a
%% body declares. Its words are not cicilang's: w(Line, Word, Kind), and
%% `::' is two of them.

:- use_module(library(toy_read)).

toy_run(F, O, L) :-
    nb_setval('$toy_lang', L), nb_setval('$toy_in', []), nb_setval('$toy_own', none),
    toy_text(F, Ts), toy_headers(Ts), toy_unit(Ts, U), toy_print(U, T), atom_codes(T, Cs), write_file_from_codes(O, Cs).

toy_text(F, Ts) :- read_file_to_codes(F, Cs), toy_words(Cs, 1, Ts).

%% a header is read before the file, by the same predicate
toy_headers(Ts) :-
    forall(( member(w(_, D, dir), Ts), atomic_list_concat([_, H|_], '"', D) ),
           ( nb_setval('$toy_in', [H]), toy_text(H, Us), toy_unit(Us, _), nb_setval('$toy_in', []) )).

toy_print(unit(Ts), A) :-
    findall(P, ( member(w(_, W, K), Ts), ( K == dir -> atomic_list_concat(['\n', W, '\n'], P) ; memberchk(W, [':', '.']) -> P = W ; atom_concat(W, ' ', P) ) ), Ps), atomic_list_concat(Ps, A).

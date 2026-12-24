%% httpd's page_limit and a page that calls `&': a page that loops must be a 500 after page_limit inferences
:- use_module(library(httpd)).
:- use_module(library(andpar)).
loop :- loop.
httpd_page('/a', _, reply(200, [], hi)) :- loop & true.
httpd_page('/b', _, reply(200, [], hi)) :- true & loop.
httpd_page('/ok', _, reply(200, [], hi)) :- true & true.
main :- current_prolog_flag(argv, [_, P|_]),
    httpd_answer([page_limit(100000)], request(get, P, [], http(1,1), [], []), Cs), atom_codes(A, Cs), sub_atom(A, 9, 3, _, S), format("~w: status ~w~n", [P, S]).

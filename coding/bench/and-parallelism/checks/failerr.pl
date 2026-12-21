:- use_module(library(andpar)).
main :-
    ( catch((fail & throw(x)), E, (format("outside a world: raised ~w~n", [E]), fail)) -> true ; format("outside a world: failed~n") ),
    async_run(( catch((fail & throw(x)), E2, (format("inside async_run: raised ~w~n", [E2]), fail)) -> true ; format("inside async_run: failed~n") )),
    ( catch((fail, throw(x)), E3, (format("plain: raised ~w~n", [E3]), fail)) -> true ; format("plain (A, B): failed~n") ).

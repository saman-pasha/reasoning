%% take every item out; neither side has an effect, the caller's loop has
:- use_module(library(andpar)).
:- dynamic(item/1).
item(1). item(2). item(3). item(4).
ok(_).
main :- ( ( item(X) & ok(yes) ), retract(item(X)), fail ; true ),
        findall(Y, item(Y), L), write(left(L)), nl.

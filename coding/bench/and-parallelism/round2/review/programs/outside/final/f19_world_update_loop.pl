%% f02 with the item read by B, inside a world
:- use_module(library(andpar)).
:- dynamic(item/1).
item(1). item(2). item(3). item(4).
ok(_).
main :- async_run(t(_), t(L)), write(left(L)), nl.
t(L) :- ( ( ok(yes) & item(X) ), retract(item(X)), fail ; true ), findall(Y, item(Y), L).

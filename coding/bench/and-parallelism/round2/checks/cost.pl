%% cost.pl -- what one `&' costs: 1000 conjunctions of nothing in one world
:- use_module(library(andpar)).
main :- async_run(( get_time(T0), forall(between(1, 1000, I), ( X = I & Y = I )), get_time(T1), forall(between(1, 1000, I), ( X = I , Y = I )), get_time(T2), A is round((T1-T0)*1000)/1000, C is round((T2-T1)*1000)/1000, format("1000 x (X = I & Y = I) in one world: ~ws; with the comma ~ws~n", [A, C]) )).

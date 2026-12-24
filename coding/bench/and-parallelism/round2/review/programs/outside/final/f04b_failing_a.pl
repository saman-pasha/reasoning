%% A fails at once; B counts to 30 million in a findall/3
:- use_module(library(andpar)).
main :- get_time(T0), ( ( fail & findall(x, ( between(1, 30000000, X), X < 0 ), _) ) -> true ; true ),
        get_time(T1), D is round((T1 - T0) * 10) / 10, write(failed_after_s(D)), nl.

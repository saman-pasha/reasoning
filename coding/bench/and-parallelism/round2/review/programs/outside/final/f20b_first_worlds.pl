%% the first worlds of a process, one by one, microseconds
main :- findall(D, ( between(1, 8, _), get_time(T0), async_run(true), get_time(T1), D is round((T1 - T0) * 1000000) ), Ds), write(Ds), nl.

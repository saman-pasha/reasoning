:- set_prolog_flag(double_quotes, string).
:- style_check(-singleton).
cs_print_case(Id, value(V)) :- !,
    format('case(~w, value(', [Id]), cs_write_value(V), format('))~n', []).
cs_print_case(Id, raised(K)) :-
    format('case(~w, raised(~w))~n', [Id, K]).

cs_write_value(none) :- !, write(none).
cs_write_value(V) :- number(V), !, format('~w', [V]).
cs_write_value(V) :- string(V), !, cs_write_quoted(V).
cs_write_value(V) :- (V == true ; V == false), !, write(V).
cs_write_value(V) :- is_list(V), !, cs_write_list(V).
cs_write_value(V) :- write(V).

cs_write_quoted(S) :-
    string_codes(S, Cs),
    cs_esc_codes(Cs, Es),
    append([34|Es], [34], All),
    atom_codes(A, All), write(A).
cs_esc_codes([], []).
cs_esc_codes([C|Cs], Out) :-
    (   C == 34 -> Out = [92, 34|Rest]
    ;   C == 92 -> Out = [92, 92|Rest]
    ;   C == 10 -> Out = [92, 110|Rest]
    ;   C == 9 -> Out = [92, 116|Rest]
    ;   C == 13 -> Out = [92, 114|Rest]
    ;   C >= 32, C =< 126 -> Out = [C|Rest]
    ;   format(codes(H), '~16r', [C]), append([92, 120|H], [92|Rest], Out)
    ),
    cs_esc_codes(Cs, Rest).

cs_write_list(L) :- write('['), cs_write_list_tail(L), write(']').
cs_write_list_tail([]).
cs_write_list_tail([H]) :- !, format('~w', [H]).
cs_write_list_tail([H|T]) :- format('~w,', [H]), cs_write_list_tail(T).


run_all :-     run_scen_livecounterbasic.

main :-
    consult("solution.pl"),
    ( catch(run_all, E, (format('driver_error(~q)~n', [E]))) -> true ; format('driver_error(run_failed)~n', []) ),
    halt(0).

run_scen_livecounterbasic :-
    counter_new(O0),
    ( catch((counter_value(O0, O1, R1), Out1 = value(R1)), class_error(K1), (O1 = O0, Out1 = raised(K1))) -> true ; format('driver_error(step(1))~n', []), fail ),
    cs_print_case(1, Out1),
    ( catch((counter_increment(O1, 3, O2, R2), Out2 = value(R2)), class_error(K2), (O2 = O1, Out2 = raised(K2))) -> true ; format('driver_error(step(2))~n', []), fail ),
    cs_print_case(2, Out2),
    ( catch((counter_increment(O2, 2, O3, R3), Out3 = value(R3)), class_error(K3), (O3 = O2, Out3 = raised(K3))) -> true ; format('driver_error(step(3))~n', []), fail ),
    cs_print_case(3, Out3),
    ( catch((counter_increment(O3, -1, O4, R4), Out4 = value(R4)), class_error(K4), (O4 = O3, Out4 = raised(K4))) -> true ; format('driver_error(step(4))~n', []), fail ),
    cs_print_case(4, Out4),
    ( catch((counter_value(O4, O5, R5), Out5 = value(R5)), class_error(K5), (O5 = O4, Out5 = raised(K5))) -> true ; format('driver_error(step(5))~n', []), fail ),
    cs_print_case(5, Out5),
    ( catch((counter_reset(O5, O6), Out6 = value(none)), class_error(K6), (O6 = O5, Out6 = raised(K6))) -> true ; format('driver_error(step(6))~n', []), fail ),
    cs_print_case(6, Out6),
    ( catch((counter_value(O6, O7, R7), Out7 = value(R7)), class_error(K7), (O7 = O6, Out7 = raised(K7))) -> true ; format('driver_error(step(7))~n', []), fail ),
    cs_print_case(7, Out7).


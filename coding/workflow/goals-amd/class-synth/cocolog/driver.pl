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


run_all :-     run_scen_counterbasic,     run_scen_counterapply,     run_scen_bankaccount,     run_scen_pointmoves,     run_scen_stackops,     run_scen_meterops,     run_scen_switchops.

main :-
    consult("solution.pl"),
    ( catch(run_all, E, (format('driver_error(~q)~n', [E]))) -> true ; format('driver_error(run_failed)~n', []) ),
    halt(0).

run_scen_counterbasic :-
    counter_new(O0),
    ( catch((counter_increment(O0, 3, O1, R1), Out1 = value(R1)), class_error(K1), (O1 = O0, Out1 = raised(K1))) -> true ; format('driver_error(step(1))~n', []), fail ),
    cs_print_case(1, Out1),
    ( catch((counter_increment(O1, 2, O2, R2), Out2 = value(R2)), class_error(K2), (O2 = O1, Out2 = raised(K2))) -> true ; format('driver_error(step(2))~n', []), fail ),
    cs_print_case(2, Out2),
    ( catch((counter_value(O2, O3, R3), Out3 = value(R3)), class_error(K3), (O3 = O2, Out3 = raised(K3))) -> true ; format('driver_error(step(3))~n', []), fail ),
    cs_print_case(3, Out3),
    ( catch((counter_increment(O3, -1, O4, R4), Out4 = value(R4)), class_error(K4), (O4 = O3, Out4 = raised(K4))) -> true ; format('driver_error(step(4))~n', []), fail ),
    cs_print_case(4, Out4),
    ( catch((counter_value(O4, O5, R5), Out5 = value(R5)), class_error(K5), (O5 = O4, Out5 = raised(K5))) -> true ; format('driver_error(step(5))~n', []), fail ),
    cs_print_case(5, Out5),
    ( catch((counter_reset(O5, O6), Out6 = value(none)), class_error(K6), (O6 = O5, Out6 = raised(K6))) -> true ; format('driver_error(step(6))~n', []), fail ),
    cs_print_case(6, Out6),
    ( catch((counter_value(O6, O7, R7), Out7 = value(R7)), class_error(K7), (O7 = O6, Out7 = raised(K7))) -> true ; format('driver_error(step(7))~n', []), fail ),
    cs_print_case(7, Out7).

run_scen_counterapply :-
    counter_new(O0),
    ( catch((counter_apply(O0, 20, O1, R1), Out1 = value(R1)), class_error(K1), (O1 = O0, Out1 = raised(K1))) -> true ; format('driver_error(step(8))~n', []), fail ),
    cs_print_case(8, Out1),
    ( catch((counter_apply(O1, 3, O2, R2), Out2 = value(R2)), class_error(K2), (O2 = O1, Out2 = raised(K2))) -> true ; format('driver_error(step(9))~n', []), fail ),
    cs_print_case(9, Out2),
    ( catch((counter_apply(O2, -1, O3, R3), Out3 = value(R3)), class_error(K3), (O3 = O2, Out3 = raised(K3))) -> true ; format('driver_error(step(10))~n', []), fail ),
    cs_print_case(10, Out3),
    ( catch((counter_value(O3, O4, R4), Out4 = value(R4)), class_error(K4), (O4 = O3, Out4 = raised(K4))) -> true ; format('driver_error(step(11))~n', []), fail ),
    cs_print_case(11, Out4).

run_scen_bankaccount :-
    bankaccount_new(O0),
    ( catch((bankaccount_get_balance(O0, O1, R1), Out1 = value(R1)), class_error(K1), (O1 = O0, Out1 = raised(K1))) -> true ; format('driver_error(step(12))~n', []), fail ),
    cs_print_case(12, Out1),
    ( catch((bankaccount_deposit(O1, 100, O2, R2), Out2 = value(R2)), class_error(K2), (O2 = O1, Out2 = raised(K2))) -> true ; format('driver_error(step(13))~n', []), fail ),
    cs_print_case(13, Out2),
    ( catch((bankaccount_deposit(O2, 50, O3, R3), Out3 = value(R3)), class_error(K3), (O3 = O2, Out3 = raised(K3))) -> true ; format('driver_error(step(14))~n', []), fail ),
    cs_print_case(14, Out3),
    ( catch((bankaccount_deposit(O3, -5, O4, R4), Out4 = value(R4)), class_error(K4), (O4 = O3, Out4 = raised(K4))) -> true ; format('driver_error(step(15))~n', []), fail ),
    cs_print_case(15, Out4),
    ( catch((bankaccount_deposit(O4, 0, O5, R5), Out5 = value(R5)), class_error(K5), (O5 = O4, Out5 = raised(K5))) -> true ; format('driver_error(step(16))~n', []), fail ),
    cs_print_case(16, Out5),
    ( catch((bankaccount_withdraw(O5, 40, O6, R6), Out6 = value(R6)), class_error(K6), (O6 = O5, Out6 = raised(K6))) -> true ; format('driver_error(step(17))~n', []), fail ),
    cs_print_case(17, Out6),
    ( catch((bankaccount_withdraw(O6, 1000, O7, R7), Out7 = value(R7)), class_error(K7), (O7 = O6, Out7 = raised(K7))) -> true ; format('driver_error(step(18))~n', []), fail ),
    cs_print_case(18, Out7),
    ( catch((bankaccount_withdraw(O7, -1, O8, R8), Out8 = value(R8)), class_error(K8), (O8 = O7, Out8 = raised(K8))) -> true ; format('driver_error(step(19))~n', []), fail ),
    cs_print_case(19, Out8),
    ( catch((bankaccount_get_balance(O8, O9, R9), Out9 = value(R9)), class_error(K9), (O9 = O8, Out9 = raised(K9))) -> true ; format('driver_error(step(20))~n', []), fail ),
    cs_print_case(20, Out9),
    ( catch((bankaccount_withdraw(O9, 110, O10, R10), Out10 = value(R10)), class_error(K10), (O10 = O9, Out10 = raised(K10))) -> true ; format('driver_error(step(21))~n', []), fail ),
    cs_print_case(21, Out10).

run_scen_pointmoves :-
    point_new(O0),
    ( catch((point_norm1(O0, O1, R1), Out1 = value(R1)), class_error(K1), (O1 = O0, Out1 = raised(K1))) -> true ; format('driver_error(step(22))~n', []), fail ),
    cs_print_case(22, Out1),
    ( catch((point_move(O1, 3, -4, O2), Out2 = value(none)), class_error(K2), (O2 = O1, Out2 = raised(K2))) -> true ; format('driver_error(step(23))~n', []), fail ),
    cs_print_case(23, Out2),
    ( catch((point_get_x(O2, O3, R3), Out3 = value(R3)), class_error(K3), (O3 = O2, Out3 = raised(K3))) -> true ; format('driver_error(step(24))~n', []), fail ),
    cs_print_case(24, Out3),
    ( catch((point_get_y(O3, O4, R4), Out4 = value(R4)), class_error(K4), (O4 = O3, Out4 = raised(K4))) -> true ; format('driver_error(step(25))~n', []), fail ),
    cs_print_case(25, Out4),
    ( catch((point_norm1(O4, O5, R5), Out5 = value(R5)), class_error(K5), (O5 = O4, Out5 = raised(K5))) -> true ; format('driver_error(step(26))~n', []), fail ),
    cs_print_case(26, Out5),
    ( catch((point_move_to(O5, -2, 5, O6), Out6 = value(none)), class_error(K6), (O6 = O5, Out6 = raised(K6))) -> true ; format('driver_error(step(27))~n', []), fail ),
    cs_print_case(27, Out6),
    ( catch((point_norm1(O6, O7, R7), Out7 = value(R7)), class_error(K7), (O7 = O6, Out7 = raised(K7))) -> true ; format('driver_error(step(28))~n', []), fail ),
    cs_print_case(28, Out7),
    ( catch((point_move(O7, 0, 0, O8), Out8 = value(none)), class_error(K8), (O8 = O7, Out8 = raised(K8))) -> true ; format('driver_error(step(29))~n', []), fail ),
    cs_print_case(29, Out8),
    ( catch((point_get_x(O8, O9, R9), Out9 = value(R9)), class_error(K9), (O9 = O8, Out9 = raised(K9))) -> true ; format('driver_error(step(30))~n', []), fail ),
    cs_print_case(30, Out9).

run_scen_stackops :-
    stack_new(O0),
    ( catch((stack_size(O0, O1, R1), Out1 = value(R1)), class_error(K1), (O1 = O0, Out1 = raised(K1))) -> true ; format('driver_error(step(31))~n', []), fail ),
    cs_print_case(31, Out1),
    ( catch((stack_pop(O1, O2, R2), Out2 = value(R2)), class_error(K2), (O2 = O1, Out2 = raised(K2))) -> true ; format('driver_error(step(32))~n', []), fail ),
    cs_print_case(32, Out2),
    ( catch((stack_push(O2, 10, O3, R3), Out3 = value(R3)), class_error(K3), (O3 = O2, Out3 = raised(K3))) -> true ; format('driver_error(step(33))~n', []), fail ),
    cs_print_case(33, Out3),
    ( catch((stack_push(O3, 20, O4, R4), Out4 = value(R4)), class_error(K4), (O4 = O3, Out4 = raised(K4))) -> true ; format('driver_error(step(34))~n', []), fail ),
    cs_print_case(34, Out4),
    ( catch((stack_size(O4, O5, R5), Out5 = value(R5)), class_error(K5), (O5 = O4, Out5 = raised(K5))) -> true ; format('driver_error(step(35))~n', []), fail ),
    cs_print_case(35, Out5),
    ( catch((stack_pop(O5, O6, R6), Out6 = value(R6)), class_error(K6), (O6 = O5, Out6 = raised(K6))) -> true ; format('driver_error(step(36))~n', []), fail ),
    cs_print_case(36, Out6),
    ( catch((stack_pop(O6, O7, R7), Out7 = value(R7)), class_error(K7), (O7 = O6, Out7 = raised(K7))) -> true ; format('driver_error(step(37))~n', []), fail ),
    cs_print_case(37, Out7),
    ( catch((stack_pop(O7, O8, R8), Out8 = value(R8)), class_error(K8), (O8 = O7, Out8 = raised(K8))) -> true ; format('driver_error(step(38))~n', []), fail ),
    cs_print_case(38, Out8),
    ( catch((stack_size(O8, O9, R9), Out9 = value(R9)), class_error(K9), (O9 = O8, Out9 = raised(K9))) -> true ; format('driver_error(step(39))~n', []), fail ),
    cs_print_case(39, Out9),
    ( catch((stack_push(O9, 7, O10, R10), Out10 = value(R10)), class_error(K10), (O10 = O9, Out10 = raised(K10))) -> true ; format('driver_error(step(40))~n', []), fail ),
    cs_print_case(40, Out10),
    ( catch((stack_clear(O10, O11), Out11 = value(none)), class_error(K11), (O11 = O10, Out11 = raised(K11))) -> true ; format('driver_error(step(41))~n', []), fail ),
    cs_print_case(41, Out11),
    ( catch((stack_size(O11, O12, R12), Out12 = value(R12)), class_error(K12), (O12 = O11, Out12 = raised(K12))) -> true ; format('driver_error(step(42))~n', []), fail ),
    cs_print_case(42, Out12).

run_scen_meterops :-
    meter_new(O0),
    ( catch((meter_get_value(O0, O1, R1), Out1 = value(R1)), class_error(K1), (O1 = O0, Out1 = raised(K1))) -> true ; format('driver_error(step(43))~n', []), fail ),
    cs_print_case(43, Out1),
    ( catch((meter_get_label(O1, O2, R2), Out2 = value(R2)), class_error(K2), (O2 = O1, Out2 = raised(K2))) -> true ; format('driver_error(step(44))~n', []), fail ),
    cs_print_case(44, Out2),
    ( catch((meter_add(O2, 2.5, O3, R3), Out3 = value(R3)), class_error(K3), (O3 = O2, Out3 = raised(K3))) -> true ; format('driver_error(step(45))~n', []), fail ),
    cs_print_case(45, Out3),
    ( catch((meter_add(O3, 1.25, O4, R4), Out4 = value(R4)), class_error(K4), (O4 = O3, Out4 = raised(K4))) -> true ; format('driver_error(step(46))~n', []), fail ),
    cs_print_case(46, Out4),
    ( catch((meter_scale(O4, 2.0, O5, R5), Out5 = value(R5)), class_error(K5), (O5 = O4, Out5 = raised(K5))) -> true ; format('driver_error(step(47))~n', []), fail ),
    cs_print_case(47, Out5),
    ( catch((meter_relabel(O5, "k", O6, R6), Out6 = value(R6)), class_error(K6), (O6 = O5, Out6 = raised(K6))) -> true ; format('driver_error(step(48))~n', []), fail ),
    cs_print_case(48, Out6),
    ( catch((meter_relabel(O6, "c", O7, R7), Out7 = value(R7)), class_error(K7), (O7 = O6, Out7 = raised(K7))) -> true ; format('driver_error(step(49))~n', []), fail ),
    cs_print_case(49, Out7),
    ( catch((meter_get_label(O7, O8, R8), Out8 = value(R8)), class_error(K8), (O8 = O7, Out8 = raised(K8))) -> true ; format('driver_error(step(50))~n', []), fail ),
    cs_print_case(50, Out8).

run_scen_switchops :-
    switch_new(O0),
    ( catch((switch_get(O0, O1, R1), Out1 = value(R1)), class_error(K1), (O1 = O0, Out1 = raised(K1))) -> true ; format('driver_error(step(51))~n', []), fail ),
    cs_print_case(51, Out1),
    ( catch((switch_flip(O1, O2, R2), Out2 = value(R2)), class_error(K2), (O2 = O1, Out2 = raised(K2))) -> true ; format('driver_error(step(52))~n', []), fail ),
    cs_print_case(52, Out2),
    ( catch((switch_flip(O2, O3, R3), Out3 = value(R3)), class_error(K3), (O3 = O2, Out3 = raised(K3))) -> true ; format('driver_error(step(53))~n', []), fail ),
    cs_print_case(53, Out3),
    ( catch((switch_set(O3, true, O4, R4), Out4 = value(R4)), class_error(K4), (O4 = O3, Out4 = raised(K4))) -> true ; format('driver_error(step(54))~n', []), fail ),
    cs_print_case(54, Out4),
    ( catch((switch_get(O4, O5, R5), Out5 = value(R5)), class_error(K5), (O5 = O4, Out5 = raised(K5))) -> true ; format('driver_error(step(55))~n', []), fail ),
    cs_print_case(55, Out5),
    ( catch((switch_set(O5, false, O6, R6), Out6 = value(R6)), class_error(K6), (O6 = O5, Out6 = raised(K6))) -> true ; format('driver_error(step(56))~n', []), fail ),
    cs_print_case(56, Out6).


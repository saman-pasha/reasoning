:- style_check(-singleton).
:- set_prolog_flag(double_quotes, string).

cslist_get__(L, I, V) :-
    ( integer(I), I >= 0, cslist_get_rec__(L, I, V) -> true ; throw(class_error(index_error)) ).
cslist_get_rec__([H|_], 0, H) :- !.
cslist_get_rec__([_|T], I, V) :- I > 0, I1 is I - 1, cslist_get_rec__(T, I1, V).

cslist_append_list__([], B, B).
cslist_append_list__([H|T], B, [H|R]) :- cslist_append_list__(T, B, R).
cslist_append__(L, V, R) :- cslist_append_list__(L, [V], R).
cslist_concat__(A, B, R) :- cslist_append_list__(A, B, R).

cslist_remove__(L, I, R) :-
    ( integer(I), I >= 0, cslist_remove_rec__(L, I, R) -> true ; throw(class_error(index_error)) ).
cslist_remove_rec__([_|T], 0, T) :- !.
cslist_remove_rec__([H|T], I, [H|R]) :- I > 0, I1 is I - 1, cslist_remove_rec__(T, I1, R).

cslist_set__(L, I, V, R) :-
    ( integer(I), I >= 0, cslist_set_rec__(L, I, V, R) -> true ; throw(class_error(index_error)) ).
cslist_set_rec__([_|T], 0, V, [V|T]) :- !.
cslist_set_rec__([H|T], I, V, [H|R]) :- I > 0, I1 is I - 1, cslist_set_rec__(T, I1, V, R).

cslist_insert__(L, I, V, R) :-
    ( integer(I), I >= 0, cslist_insert_rec__(L, I, V, R) -> true ; throw(class_error(index_error)) ).
cslist_insert_rec__(L, 0, V, [V|L]) :- !.
cslist_insert_rec__([H|T], I, V, [H|R]) :- I > 0, I1 is I - 1, cslist_insert_rec__(T, I1, V, R).

cslist_take__([], 0, []) :- !.
cslist_take__([H|T], J, [H|R]) :- J > 0, J1 is J - 1, cslist_take__(T, J1, R).
cslist_drop_take__(L, 0, J, R) :- !, cslist_take__(L, J, R).
cslist_drop_take__([_|T], I, J, R) :- I > 0, I1 is I - 1, cslist_drop_take__(T, I1, J, R).
cslist_sublist__(L, I, J, R) :-
    ( integer(I), integer(J), I >= 0, J >= I, cslist_drop_take__(L, I, J, R) -> true ; throw(class_error(index_error)) ).

cslist_eq__([], []) :- !.
cslist_eq__([H|T], [H2|T2]) :- H =:= H2, cslist_eq__(T, T2).

counter_new(cs_counter(0)).

counter_increment(cs_counter(F_count__0), P_step__0, ObjOut, Res) :-
    ((((P_step__0 >= 0)) -> true ; throw(class_error(negative_step))), V__2 is (F_count__0) + (P_step__0), F_count__3 = V__2, ObjOut = cs_counter(F_count__3), Res = F_count__3).

counter_apply(cs_counter(F_count__0), P_step__0, ObjOut, Res) :-
    ((((P_step__0 >= 0)) -> true ; throw(class_error(negative_step))), (((P_step__0 > 10)) -> ((V__3 is (F_count__0) + (10), F_count__4 = V__3, F_count__2 = F_count__4)) ; ((V__5 is (F_count__0) + (P_step__0), F_count__6 = V__5, F_count__2 = F_count__6))), ObjOut = cs_counter(F_count__2), Res = F_count__2).

counter_reset(cs_counter(F_count__0), ObjOut) :-
    (F_count__2 = 0, ObjOut = cs_counter(F_count__2)).

counter_value(cs_counter(F_count__0), ObjOut, Res) :-
    (ObjOut = cs_counter(F_count__0), Res = F_count__0).

bankaccount_new(cs_bankaccount(0)).

bankaccount_deposit(cs_bankaccount(F_balance__0), P_amount__0, ObjOut, Res) :-
    ((((P_amount__0 > 0)) -> true ; throw(class_error(invalid_amount))), V__2 is (F_balance__0) + (P_amount__0), F_balance__3 = V__2, ObjOut = cs_bankaccount(F_balance__3), Res = F_balance__3).

bankaccount_withdraw(cs_bankaccount(F_balance__0), P_amount__0, ObjOut, Res) :-
    ((((P_amount__0 > 0)) -> true ; throw(class_error(invalid_amount))), (((F_balance__0 >= P_amount__0)) -> true ; throw(class_error(insufficient_funds))), V__2 is (F_balance__0) - (P_amount__0), F_balance__3 = V__2, ObjOut = cs_bankaccount(F_balance__3), Res = F_balance__3).

bankaccount_get_balance(cs_bankaccount(F_balance__0), ObjOut, Res) :-
    (ObjOut = cs_bankaccount(F_balance__0), Res = F_balance__0).

point_new(cs_point(0, 0)).

point_move(cs_point(F_x__0, F_y__0), P_dx__0, P_dy__0, ObjOut) :-
    (V__2 is (F_x__0) + (P_dx__0), F_x__3 = V__2, V__4 is (F_y__0) + (P_dy__0), F_y__5 = V__4, ObjOut = cs_point(F_x__3, F_y__5)).

point_move_to(cs_point(F_x__0, F_y__0), P_nx__0, P_ny__0, ObjOut) :-
    (F_x__2 = P_nx__0, F_y__3 = P_ny__0, ObjOut = cs_point(F_x__2, F_y__3)).

point_norm1(cs_point(F_x__0, F_y__0), ObjOut, Res) :-
    (V__2 is abs(F_x__0), V__3 is abs(F_y__0), V__4 is (V__2) + (V__3), ObjOut = cs_point(F_x__0, F_y__0), Res = V__4).

point_get_x(cs_point(F_x__0, F_y__0), ObjOut, Res) :-
    (ObjOut = cs_point(F_x__0, F_y__0), Res = F_x__0).

point_get_y(cs_point(F_x__0, F_y__0), ObjOut, Res) :-
    (ObjOut = cs_point(F_x__0, F_y__0), Res = F_y__0).

stack_new(cs_stack([])).

stack_push(cs_stack(F_items__0), P_value__0, ObjOut, Res) :-
    (length(F_items__0, V__2), cslist_insert__(F_items__0, V__2, P_value__0, V__3), F_items__4 = V__3, length(F_items__4, V__5), ObjOut = cs_stack(F_items__4), Res = V__5).

stack_pop(cs_stack(F_items__0), ObjOut, Res) :-
    ((((length(F_items__0, V__2), (V__2 > 0))) -> true ; throw(class_error(empty_stack))), length(F_items__0, V__3), V__4 is (V__3) - (1), cslist_get__(F_items__0, V__4, V__5), L_top__6 = V__5, length(F_items__0, V__7), V__8 is (V__7) - (1), cslist_remove__(F_items__0, V__8, V__9), F_items__10 = V__9, ObjOut = cs_stack(F_items__10), Res = L_top__6).

stack_size(cs_stack(F_items__0), ObjOut, Res) :-
    (length(F_items__0, V__2), ObjOut = cs_stack(F_items__0), Res = V__2).

stack_clear(cs_stack(F_items__0), ObjOut) :-
    (F_items__2 = [], ObjOut = cs_stack(F_items__2)).

meter_new(cs_meter(0.0, "m")).

meter_add(cs_meter(F_value__0, F_label__0), P_delta__0, ObjOut, Res) :-
    (V__2 is (F_value__0) + (P_delta__0), F_value__3 = V__2, ObjOut = cs_meter(F_value__3, F_label__0), Res = F_value__3).

meter_scale(cs_meter(F_value__0, F_label__0), P_factor__0, ObjOut, Res) :-
    (V__2 is (F_value__0) * (P_factor__0), F_value__3 = V__2, ObjOut = cs_meter(F_value__3, F_label__0), Res = F_value__3).

meter_relabel(cs_meter(F_value__0, F_label__0), P_prefix__0, ObjOut, Res) :-
    (string_concat(P_prefix__0, F_label__0, V__2), F_label__3 = V__2, ObjOut = cs_meter(F_value__0, F_label__3), Res = F_label__3).

meter_get_value(cs_meter(F_value__0, F_label__0), ObjOut, Res) :-
    (ObjOut = cs_meter(F_value__0, F_label__0), Res = F_value__0).

meter_get_label(cs_meter(F_value__0, F_label__0), ObjOut, Res) :-
    (ObjOut = cs_meter(F_value__0, F_label__0), Res = F_label__0).

switch_new(cs_switch(false)).

switch_flip(cs_switch(F_flag__0), ObjOut, Res) :-
    ((\+ ((F_flag__0 == true)) -> V__2 = true ; V__2 = false), F_flag__3 = V__2, ObjOut = cs_switch(F_flag__3), Res = F_flag__3).

switch_set(cs_switch(F_flag__0), P_value__0, ObjOut, Res) :-
    (F_flag__2 = P_value__0, ObjOut = cs_switch(F_flag__2), Res = F_flag__2).

switch_get(cs_switch(F_flag__0), ObjOut, Res) :-
    (ObjOut = cs_switch(F_flag__0), Res = F_flag__0).


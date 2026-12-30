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

counter_reset(cs_counter(F_count__0), ObjOut) :-
    (F_count__2 = 0, ObjOut = cs_counter(F_count__2)).

counter_value(cs_counter(F_count__0), ObjOut, Res) :-
    (ObjOut = cs_counter(F_count__0), Res = F_count__0).


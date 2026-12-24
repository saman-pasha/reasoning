:- use_module(library(andpar)).
:- set_prolog_flag(double_quotes, atom).

show(L, G, T) :- catch(findall(T, G, R), E, (R = threw(E))), format("~w: ~q~n", [L, R]).

both(L, T, A, B) :-
    copy_term(T-A-B, T1-A1-B1), copy_term(T-A-B, T2-A2-B2),
    atom_concat(L, ' ,', L1), show(L1, (A1, B1), T1),
    atom_concat(L, ' &', L2), show(L2, (A2 & B2), T2).

main :-
    set_prolog_flag(double_quotes, atom),
    both('dq=atom, read in A', T, term_to_atom(T, 'f("ab")'), true),
    both('dq=atom, read in B', T, true, term_to_atom(T, 'f("ab")')),
    set_prolog_flag(double_quotes, string),
    both('dq=string, read in A', T, term_to_atom(T, 'f("ab")'), true),
    both('dq=string, read in B', T, true, term_to_atom(T, 'f("ab")')),
    both('dq flag', F, current_prolog_flag(double_quotes, F), true),
    set_prolog_flag(double_quotes, chars),
    both('dq=chars, read in A', T, term_to_atom(T, 'f("ab")'), true),
    set_prolog_flag(double_quotes, codes),
    set_prolog_flag(float_zero_div, infinity),
    both('float_zero_div=infinity in A', X, X is 1/0.0, true),
    both('float_zero_div=infinity in B', X, true, X is 1/0.0),
    set_prolog_flag(float_zero_div, error),
    both('float_zero_div=error in A', X, X is 1/0.0, true),
    set_prolog_flag(float_undefined, nan),
    both('nan', X, X is nan, true),
    both('inf', X, X is inf, X2 is -inf),
    set_prolog_flag(float_undefined, error),
    ( op(700, xfx, =~=>), true ),
    catch(term_to_atom(T9, 'a =~=> b'), E9, (T9 = threw(E9))), writeq(op_by_comma(T9)), nl,
    ( op(700, xfx, =^=>) & true ),
    catch(term_to_atom(T8, 'a =^=> b'), E8, (T8 = threw(E8))), writeq(op_by_and_A(T8)), nl,
    ( true & op(700, xfx, =#=>) ),
    catch(term_to_atom(T7, 'a =#=> b'), E7, (T7 = threw(E7))), writeq(op_by_and_B(T7)), nl,
    ( set_prolog_flag(double_quotes, atom), true ),
    current_prolog_flag(double_quotes, D1), writeq(flag_by_comma(D1)), nl,
    set_prolog_flag(double_quotes, codes),
    ( set_prolog_flag(double_quotes, atom) & true ),
    current_prolog_flag(double_quotes, D2), writeq(flag_by_and_A(D2)), nl,
    set_prolog_flag(double_quotes, codes),
    ( true & set_prolog_flag(double_quotes, atom) ),
    current_prolog_flag(double_quotes, D3), writeq(flag_by_and_B(D3)), nl,
    set_prolog_flag(double_quotes, codes),
    ( set_prolog_flag(float_zero_div, infinity) & true ),
    current_prolog_flag(float_zero_div, D4), writeq(fzd_by_and_A(D4)), nl.

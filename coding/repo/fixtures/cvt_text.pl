%% coding/repo/fixtures/cvt_text.pl -- PL_get_text()'s flags held to swipl
%% 9.0.4 (2.74.0). swipl runs cvt_main/0 of this file and prints, for each
%% set of flags and each term, what a builtin that reads the term with
%% those flags answers; test/repo.pl runs the reasoning's helper of the
%% same flags (swipl_ir's pl_get_text_mM) in the IR's reference on the same
%% terms, and the two lists must be the same:
%%
%%     5   CVT_ATOM|CVT_LIST     text_to_string(T, S), T no string (a
%%                               string is passed through before the read)
%%     6   CVT_STRING|CVT_LIST   string_codes(S, T), S unbound
%%     55  CVT_ALL               get_string_code(1, T, C): the first code
%%                               (an empty text is the builtin's own index
%%                               error, `empty' on both sides)
%%
%% each with CVT_EXCEPTION. A term is a text read with double_quotes
%% codes; string(A) is the string of A.

cvt_terms(['abc', 'string(str)', 'string(\'\')', '42', '1.5', '[]', '[0\'a,0\'b]', '[a,b]', '[0\'a|_]', '[a,0\'b]', '[0\'a,b]',
           '[foo]', '[x|y]', 'f(x)', '_', '[-1]', '[1114112]', '[_]', '\'\'', '[0\'a,0\'b|c]', '[0\'a,1.5]', '[a,f(x)]',
           '[0\'\\x3B1\\]', '-7']).

cvt_term(Text, X) :- term_to_atom(X0, Text), ( nonvar(X0), X0 = string(A) -> atom_string(A, X) ; X = X0 ).

cvt_line(M, T, R) :- ( M == 5, cvt_term(T, X), string(X) -> true ; format("~w ~w ~q~n", [M, T, R]) ).

cvt_swipl(5, X, R) :- catch(( text_to_string(X, S) -> R = value(S) ; R = fail ), error(E, _), R = error(E)).
cvt_swipl(6, X, R) :- catch(( string_codes(S, X) -> R = value(S) ; R = fail ), error(E, _), R = error(E)).
cvt_swipl(55, X, R) :-
    catch(( get_string_code(1, X, C) -> R = code(C) ; R = fail ), error(E, _), R0 = error(E)),
    ( R0 == error(domain_error(range(1, 0), 1)) -> R = empty ; var(R) -> R = R0 ; true ).

cvt_main :-
    set_prolog_flag(double_quotes, codes),
    cvt_terms(Ts),
    forall(( member(M, [5, 6, 55]), member(T, Ts) ),
           ( cvt_term(T, X), cvt_swipl(M, X, R), cvt_line(M, T, R) )).

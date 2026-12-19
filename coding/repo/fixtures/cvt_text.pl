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

%% (2.81.0) CVT_VARIABLE (64) and the write flags, CVT_WRITE (128),
%% CVT_WRITE_CANONICAL (256) and CVT_WRITEQ (512), held to swipl's own
%% PL_get_text(): cvt_get/3 of coding/repo/fixtures/cvt_get.c, built by
%% swipl-ld, reads each term with each mask (4096 CVT_EXCEPTION) and the
%% reasoning's helper of the same mask runs in the IR's reference. A
%% variable's name is the system's own (swipl's _123, Cocolog's _G123):
%% both are written `_'.
cvt_get_masks([128, 4224, 4608, 4352, 4161, 4165, 4229, 65, 4147]).

cvt_wterms(['f(x,\'A b\')', '\'A b\'', '1+2', '- (1)', '\'$VAR\'(1)', '{x}', '(a:-b)', '[x,\'Y\']', 'g(_,_)']).

cvt_all_terms(Ts) :- cvt_terms(T1), cvt_wterms(T2), append(T1, T2, Ts).

%% a text's variable names made `_'
cvt_norm(S0, S) :- string_codes(S0, Cs0), cvt_norm_codes(Cs0, Cs), string_codes(S, Cs).

cvt_norm_codes([], []).
cvt_norm_codes([0'_|Cs0], [0'_|Cs]) :-
    ( Cs0 = [0'G|R0] -> true ; R0 = Cs0 ),
    R0 = [D|_], code_type(D, digit), !,
    cvt_digits(R0, R1),
    cvt_norm_codes(R1, Cs).
cvt_norm_codes([C|Cs0], [C|Cs]) :- cvt_norm_codes(Cs0, Cs).

cvt_digits([D|Ds], R) :- code_type(D, digit), !, cvt_digits(Ds, R).
cvt_digits(R, R).

cvt_get_line(M, T, R) :- format(string(S0), "~w ~w ~q", [M, T, R]), cvt_norm(S0, S), format("~w~n", [S]).

cvt_get_main :-
    set_prolog_flag(double_quotes, codes),
    cvt_get_masks(Ms), cvt_all_terms(Ts),
    forall(( member(M, Ms), member(T, Ts) ),
           ( cvt_term(T, X),
             catch(( cvt_get(X, M, S0) -> cvt_norm(S0, S), R = value(S) ; R = fail ), error(E, _), R = error(E)),
             cvt_get_line(M, T, R) )).

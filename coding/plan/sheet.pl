%% coding/plan/sheet.pl -- a function as FACTS, and the rules that make
%% it a program.
%%
%%     plan_sheet(+Json, -Sheet, -Errors)
%%     plan_program(+Name, +Sheets, -Program, -Errors)
%%     plan_examples(+Program, +Sheets, -Mismatches)
%%     plan_edges(+Program, +Sheets, -Faults)
%%     plan_edges(+Program, +Sheets, +Options, -Faults)
%%     plan_edge_calls(+Sheets, -Calls)
%%     plan_random_calls(+Sheets, +Options, -Calls)
%%     plan_formula(+Text, -Result)
%%     plan_said(+Fact, -Text)
%%     plan_mismatch_said(+Mismatch, -Text)
%%
%% A SHEET is what a model may give about a function, and nothing that is
%% code: its name, its parameters and their types, its result's type, the
%% inputs it refuses (and the name of each refusal), WHICH KIND OF
%% COMPUTATION it is, the formulas that fill that kind's slots, and
%% examples -- inputs with the outcome the model knows for them. The
%% control structure -- the loops, the order, where an error is raised, the
%% variables a loop keeps -- is a TEMPLATE's, one of a fixed list, built by
%% the rules here into coding/ir/program.pl's IR, which the writers of
%% coding/compiler/ make Cocolog, Python or C.
%%
%% THE KINDS, each a template:
%%
%%   formula   value                          the value
%%   fold      var from to start op term      start, then for var from `from'
%%                                            to `to' (both included): the
%%                                            value op term (op add, mul, max
%%                                            or min)
%%   count     var from to where              how many var in the range hold
%%   first     var from to where otherwise    the least var in the range that
%%                                            holds, else otherwise (a value,
%%                                            or otherwise_raise: a kind)
%%   all       var from to where              true when every var holds
%%   any       var from to where              true when some var holds
%%   iterate   state while update result      each state name its start; while
%%                                            the condition holds, every update
%%                                            at once, each from the old
%%                                            values; then the result
%%   cases     cases otherwise                each case a condition (when)
%%                                            and a computation of any kind
%%                                            (since 2.21.0); the first case
%%                                            whose condition holds gives the
%%                                            value, else the computation
%%                                            otherwise
%%
%% THE FORMULA LANGUAGE is a value written as in most languages:
%% + - * / (a division that gives a float), `quot' (an int division that
%% truncates toward zero) and `rem' (its remainder, the sign of the left
%% side), each also as a call, quot(a, b) (since the first live run, where
%% a model wrote rem(x, y) in four sheets of five), `a mod b' (the remainder
%% with the sign of b), == != < <= > >=, and or not, abs(x), float(x),
%% trunc(x), a call of another function of the same program, true, false,
%% numbers (one with a point or an exponent is a float), parentheses, and as
%% a WHOLE value `if C then A else B' -- since 2.5.0 in brackets too, said in
%% other words (pls_lift/2: the IR has no conditional expression). `//', `='
%% and `**' are refused by name: each means another thing in another
%% language. So are `&&', `||', `!' and `%' by plan_formula/2, but in a slot
%% of a sheet they are read as and, or, not and mod
%% (pls_normalize_formula/2). An int is 64 bits and a float a double, as the
%% IR says.
%%
%% STRINGS (since 2.6.0): a parameter or a result may be a string, a
%% sequence of Unicode code points. In a formula a string is written in
%% single or double quotes ('abc', with \' \" \\ \n \t), + of two strings
%% is the two one after the other, == != < <= > >= compare two strings in
%% the order of their code points, and six calls work on them: len(s) its
%% code points, code(s, i) the code point at index i (0 the first),
%% substring(s, i, j) the code points from index i to index j (i included,
%% j not), char(n) the string of one code point, str(n) an int's digits
%% and int(s) the int a string of digits says (an optional - first) --
%% the IR's len, code_at, slice, char, str and parse, which raise
%% index_error, invalid_code and not_a_number where it raises them. A
%% fold may add strings (start and term two strings: the term after the
%% value), or take the max or the min of them. An example's string is a
%% JSON string. A string parameter's min and max are lengths.
%%
%% LISTS (since 2.7.0): a parameter or a result may be a list, its type
%% written list(T) (list[T] is read as list(T)), T one of the types, a
%% list among them. In a formula a list is written [a, b, c] -- [] the
%% empty list, whose elements take their type from where it stands, an
%% int among floats made a float -- xs[i] is the element at index i (0
%% the first), + of two lists of one type is the second after the first,
%% == and != compare two lists element by element, and seven calls work
%% on them: len(xs), get(xs, i) (xs[i]), set(xs, i, v) (xs with the
%% element at i made v), insert(xs, i, v) (v put before the element at
%% i; i may be len(xs)), append(xs, v) (v put last), remove(xs, i) and
%% sublist(xs, i, j) (the elements from index i to index j, j not
%% included) -- the IR's len, get, set, insert, remove and sublist, which
%% raise index_error where it raises it. No call changes a list: each
%% makes a new one. A fold may add lists (start and term two lists of one
%% type: the term after the value). An example's list is a JSON array,
%% and so may a slot's formula be where it holds no JSON string (`"start":
%% []' is `"start": "[]"'). A list parameter's min and max are lengths. A TREE is a list of nodes,
%% each node a list, its children the indexes of other nodes of the same
%% list.
%%
%% plan_sheet/3 reads a sheet from the JSON a model replied (library(json)'s
%% term); plan_program/4 builds sheets into one checked program;
%% plan_examples/3 runs each example by coding/ir/program.pl's reference
%% and says where the model's example and the model's formulas disagree.
%% Every error is a sentence for the model, which names the fact it is
%% about.
%%
%% THE RANGES (since 2.5.0): a number parameter may say the least and the
%% greatest value the task allows (`min', `max'; none, any value of its
%% type), and a string or a list parameter the least and the greatest
%% length (since 2.6.0; lists since 2.7.0). plan_edges/3 runs each
%% function on the edges of its parameters' ranges --
%% coding/ir/program.pl's values of the type that lie in the range, and
%% the range's own ends (for a string, the first example's string,
%% repeated or cut to each end's length, 500 code points at most; for a
%% list the same, 10 000 elements at most: pls_edge_length/4 says why) --
%% one parameter at a time, the others
%% as in the sheet's first example that gives a value. A list of lists --
%% a tree's nodes, whose elements are indexes of the list -- has no
%% values of its type for edges, as these would be nodes no tree holds:
%% its edges are the empty list and the example's list repeated up to a
%% longer end, which keeps each index on a node. An input that gives
%% no outcome within a million steps is a fault: the computation is right
%% (the examples said so) and too long, which 2.4.0's live run met in
%% isqrt, a search up through 0 to n, right on every example and too long
%% at 2^63 - 1. An input that raises int_overflow, float_overflow,
%% zero_division, index_error, invalid_code, not_a_number or out_of_range
%% (of a function that its formulas call) where no
%% example of the function raises it is said too,
%% as a question: the model adds an example where the task means it, or
%% changes the computation or the range where it does not. A range is
%% KEPT: the program raises out_of_range for an argument outside it, after
%% the sheet's own refusals (pls_ranges_ir/3).

:- use_module('coding/ir/program.pl').

%% ---- the sheet, from JSON ---------------------------------------------------------
%%
%% sheet(Name, Params, Result, Requires, Computation, Examples, Ranges):
%%   Params      [param(N, T)]
%%   Requires    [require(Cond, Kind)], Cond a formula
%%   Computation formula(V) | fold(Var, From, To, Start, Op, Term)
%%               | count(Var, From, To, Where) | first(Var, From, To, Where,
%%               Otherwise) | all(...) | any(...) | iterate(States, While,
%%               Updates, Result); each slot a formula (pls_f/2's terms),
%%               Otherwise a formula or raise(Kind), States [state(N, F)],
%%               Updates [N-F]; or cases(Cases, Otherwise), Cases
%%               [case(When, Computation)], When a formula, Otherwise a
%%               Computation
%%   Examples    [example(Args, Outcome)], Outcome value(V) or raised(K)
%%   Ranges      [N-range(Min, Max)], a parameter each, a bound `any' where
%%               the sheet gives none

plan_sheet(J, Sheet, Errors) :-
    pls_reset_errors,
    pls_field(J, name, '', Name0),
    pls_name(Name0, 'the function\'s name', Name),
    pls_field(J, params, [], Ps0),
    pls_params(Ps0, Params),
    pls_ranges(Ps0, Params, Ranges),
    pls_field(J, result, '', R0),
    pls_type(R0, 'the result', Result),
    pls_field(J, requires, [], Rq0),
    pls_requires(Rq0, 1, Requires),
    pls_field(J, computation, json([]), C0),
    pls_computation(C0, Computation),
    pls_field(J, examples, [], Ex0),
    pls_examples(Ex0, Params, Result, 1, Examples),
    Sheet = sheet(Name, Params, Result, Requires, Computation, Examples, Ranges),
    pls_errors(Errors).

pls_reset_errors :- nb_setval('$pls_errors', []).
pls_error(Fmt, Args) :-
    format(atom(M0), Fmt, Args),
    atomic_list_concat(Parts, ' a int', M0),
    atomic_list_concat(Parts, ' an int', M),
    nb_getval('$pls_errors', Es),
    append(Es, [M], Es1),
    nb_setval('$pls_errors', Es1).
pls_errors(Es) :- nb_getval('$pls_errors', Es).

%% A field of a JSON object; one that is null is not given.
pls_field(json(Pairs), K, Default, V) :- !,
    (   memberchk(K-V0, Pairs), V0 \== @(null) -> V = V0 ; V = Default ).
pls_field(_, _, Default, Default).

%% Each name that stands twice is said, by a sentence of one name.
pls_twice(Names, Fmt) :-
    msort(Names, S),
    findall(N, ( append(_, [N, N|_], S), N \== invalid ), Ds0),
    sort(Ds0, Ds),
    forall(member(D, Ds), pls_error(Fmt, [D])).

%% A name of the IR: a lower-case letter, then letters, digits and `_',
%% no `__'. A word of the formulas is none: a helper `rem' was never called,
%% and a parameter `then' cannot be read.
pls_name(N0, What, N) :-
    (   atom(N0), N0 \== '', pls_name_ok(N0), \+ pls_formula_word(N0)
    ->  N = N0
    ;   pls_error('~w must be a name of lower-case letters, digits and single underscores, a letter first, and no word of the formulas (and, or, not, quot, rem, if, then, else, true, false); it was ~q', [What, N0]),
        N = invalid
    ).

pls_formula_word(W) :- memberchk(W, [and, or, not, quot, rem, if, then, else, true, false]).

pls_name_ok(N) :-
    atom_codes(N, [C|Cs]),
    C >= 0'a, C =< 0'z,
    forall(member(D, Cs), ( D >= 0'a, D =< 0'z ; D >= 0'0, D =< 0'9 ; D =:= 0'_ )),
    \+ sub_atom(N, _, _, _, '__').

pls_type(T0, What, T) :-
    (   pls_type_text(T0, T1)
    ->  T = T1
    ;   pls_error('~w must be int, float, bool, string or list(T), T one of these; it was ~q', [What, T0]),
        T = int
    ).

%% A type's text: int, float, bool, string, or list(T) (list[T] read as
%% list(T)), spaces anywhere.
pls_type_text(T0, T) :-
    atom(T0),
    atom_codes(T0, Cs0),
    exclude(pls_space, Cs0, Cs),
    phrase(pls_type_codes(T), Cs).

pls_type_codes(T) --> pls_type_word(W), pls_type_rest(W, T).

pls_type_word(W) --> pls_type_letters(Ls), { Ls \== [], atom_codes(W, Ls) }.

pls_type_letters([C|Cs]) --> [C], { C >= 0'a, C =< 0'z }, !, pls_type_letters(Cs).
pls_type_letters([]) --> [].

pls_type_rest(list, list(T)) --> [0'(], !, pls_type_codes(T), [0')].
pls_type_rest(list, list(T)) --> [0'[], !, pls_type_codes(T), [0']].
pls_type_rest(W, W) --> { memberchk(W, [int, float, bool, string]) }.

%% A type said in a message: an element type no formula has shown yet
%% (of an empty list) is `?'.
pls_ty(T0, Text) :-
    copy_term(T0, T),
    term_variables(T, Vs),
    maplist(=('?'), Vs),
    format(atom(Text), '~w', [T]).

pls_list_type(T) :- nonvar(T), T = list(_).

pls_params(Ps0, Params) :-
    (   is_list(Ps0)
    ->  findall(P, ( nth1(I, Ps0, P0), pls_param(P0, I, P) ), Params),
        findall(N, ( member(param(N, _), Params), N \== invalid ), Ns),
        (   msort(Ns, S), sort(Ns, S) -> true
        ;   pls_error('two parameters have one name', [])
        )
    ;   pls_error('params must be a list', []),
        Params = []
    ).

%% Each parameter's range: range(Min, Max), `any' for a bound the sheet
%% does not give. A bound is a JSON number or the text of one (a formula
%% that is a number: `-9223372036854775808'), an int for an int, a
%% length (an int of 0 or more) for a string; a bool has none.
pls_ranges(Ps0, Params, Ranges) :-
    (   is_list(Ps0), length(Ps0, N), length(Params, N)
    ->  findall(Q-R, ( nth1(I, Ps0, P0), nth1(I, Params, param(P, T)),
                       pls_range_of(P0, P, T, Q, R) ), Ranges)
    ;   Ranges = []
    ).

%% the range of a parameter, and those of its elements: item(P) is an
%% element of the list P, item(item(P)) an element of an element
pls_range_of(P0, P, T, P, R) :- pls_range(P0, P, T, R).
pls_range_of(P0, P, T, Q, R) :-
    pls_field(P0, items, none, J), J \== none,
    (   J = json(_), T = list(T1)
    ->  pls_range_of(J, item(P), T1, Q, R), R \== range(any, any)
    ;   pls_place(P, PT), json_atom(J, JT), pls_error('parameter ~w: items is for the elements of a list: {"min": A, "max": B}; it was ~w', [PT, JT]), fail
    ).

pls_place(item(P), T) :- !, pls_place(P, T0), atom_concat(T0, '[i]', T).
pls_place(P, P).

pls_range(P0, P, T, range(Lo, Hi)) :-
    pls_field(P0, min, any, L0),
    pls_field(P0, max, any, H0),
    pls_bound(L0, T, P, min, Lo),
    pls_bound(H0, T, P, max, Hi),
    (   number(Lo), number(Hi), Lo > Hi
    ->  pls_place(P, PT), pls_error('parameter ~w: min ~w is greater than max ~w', [PT, Lo, Hi])
    ;   true
    ).

pls_bound(any, _, _, _, any) :- !.
pls_bound(B0, T, P, Which, B) :-
    (   T == bool
    ->  pls_place(P, PT), pls_error('parameter ~w is a bool, which has no ~w', [PT, Which]), B = any
    ;   pls_bound_number(B0, V), pls_bound_fits(T, V, B)
    ->  true
    ;   ( T == string -> TN = string ; pls_list_type(T) -> TN = list )
    ->  pls_place(P, PT), pls_error('parameter ~w is a ~w: its ~w is a length, an int of 0 or more; it was ~q', [PT, TN, Which, B0]),
        B = any
    ;   pls_place(P, PT), pls_error('parameter ~w: ~w must be a number that is a ~w; it was ~q', [PT, Which, T, B0]),
        B = any
    ).

pls_bound_number(V, V) :- number(V), !.
pls_bound_number(A, V) :- atom(A), plan_formula(A, ok(num(_, V))).

%% (an int may be written 1e9, as in an example)
pls_bound_fits(int, V, I) :- pls_ex_value(int, V, I), !.
pls_bound_fits(float, V, F) :- number(V), !, F is float(V).
pls_bound_fits(string, V, I) :- pls_ex_value(int, V, I), I >= 0.
pls_bound_fits(list(_), V, I) :- pls_ex_value(int, V, I), I >= 0.

pls_param(P0, I, param(N, T)) :-
    pls_field(P0, name, '', N0),
    format(atom(W), 'parameter ~d\'s name', [I]),
    pls_name(N0, W, N),
    pls_field(P0, type, '', T0),
    format(atom(WT), 'parameter ~w\'s type', [N]),
    pls_type(T0, WT, T).

pls_requires(Rq0, _, []) :- Rq0 == [], !.
pls_requires(Rq0, I, Requires) :-
    (   is_list(Rq0)
    ->  findall(R, ( nth1(K, Rq0, R0), J is I + K - 1, pls_require(R0, J, R) ), Requires)
    ;   pls_error('requires must be a list', []),
        Requires = []
    ).

pls_require(R0, I, require(F, Kind)) :-
    pls_field(R0, when, '', W0),
    format(atom(Where), 'requires ~d (when)', [I]),
    pls_slot_formula(W0, Where, F),
    pls_field(R0, raise, '', K0),
    format(atom(WK), 'requires ~d (raise)', [I]),
    pls_name(K0, WK, Kind).

pls_computation(C0, Computation) :-
    pls_field(C0, kind, '', Kind),
    (   Kind == cases
    ->  pls_cases(C0, Computation)
    ;   pls_kind_slots(Kind, Slots)
    ->  findall(S-F, ( member(S, Slots), pls_kind_slot(C0, Kind, S, F) ), Got),
        pls_kind_term(Kind, C0, Got, Computation)
    ;   pls_error('computation kind must be one of formula, fold, count, first, all, any, iterate, cases; it was ~q', [Kind]),
        Computation = none
    ).

%% CASES (since 2.21.0): `cases', a list of {when, computation}, one at
%% least, and `otherwise', a computation; each computation of any kind,
%% so a case's value may be a count or a fold (`0 when n < 2, and the
%% number of v from 2 to n such that is_prime(v) otherwise', which the
%% formula language cannot say: it has no loop).
pls_cases(C0, cases(Cases, Otherwise)) :-
    pls_field(C0, cases, [], Cs0),
    (   is_list(Cs0), Cs0 \== []
    ->  findall(case(W, C),
                ( nth1(I, Cs0, X),
                  pls_field(X, when, '', W0),
                  format(atom(Where), 'cases ~d (when)', [I]),
                  pls_slot_formula(W0, Where, W),
                  pls_field(X, computation, json([]), XC),
                  pls_computation(XC, C) ),
                Cases)
    ;   pls_error('cases: cases must be a list of {when, computation}, one at least', []),
        Cases = []
    ),
    pls_field(C0, otherwise, none, O0),
    (   O0 == none
    ->  pls_error('cases: otherwise, the computation where no case holds, is missing', []),
        Otherwise = none
    ;   pls_computation(O0, Otherwise)
    ).

pls_kind_slots(formula, [value]).
pls_kind_slots(fold, [from, to, start, op, term]).
pls_kind_slots(count, [from, to, where]).
pls_kind_slots(first, [from, to, where]).
pls_kind_slots(all, [from, to, where]).
pls_kind_slots(any, [from, to, where]).
pls_kind_slots(iterate, [while, result]).

pls_kind_slot(C0, Kind, op, Op) :- !,
    pls_field(C0, op, '', Op0),
    (   memberchk(Op0, [add, mul, max, min])
    ->  Op = Op0
    ;   pls_error('~w: op must be add, mul, max or min; it was ~q', [Kind, Op0]),
        Op = add
    ).
pls_kind_slot(C0, Kind, S, F) :-
    pls_field(C0, S, '', T),
    format(atom(Where), '~w (~w)', [Kind, S]),
    pls_slot_formula(T, Where, F).

pls_kind_term(formula, _, Got, formula(V)) :-
    memberchk(value-V, Got).
pls_kind_term(fold, C0, Got, fold(Var, From, To, Start, Op, Term)) :-
    pls_var(C0, fold, Var),
    maplist(pls_got(Got), [from, to, start, op, term], [From, To, Start, Op, Term]).
pls_kind_term(count, C0, Got, count(Var, From, To, Where)) :-
    pls_var(C0, count, Var),
    maplist(pls_got(Got), [from, to, where], [From, To, Where]).
pls_kind_term(first, C0, Got, first(Var, From, To, Where, Otherwise)) :-
    pls_var(C0, first, Var),
    maplist(pls_got(Got), [from, to, where], [From, To, Where]),
    pls_field(C0, otherwise, '', O0),
    pls_field(C0, otherwise_raise, '', K0),
    (   K0 \== ''
    ->  pls_name(K0, 'first (otherwise_raise)', K), Otherwise = raise(K)
    ;   pls_slot_formula(O0, 'first (otherwise)', Otherwise)
    ).
pls_kind_term(all, C0, Got, all(Var, From, To, Where)) :-
    pls_var(C0, all, Var),
    maplist(pls_got(Got), [from, to, where], [From, To, Where]).
pls_kind_term(any, C0, Got, any(Var, From, To, Where)) :-
    pls_var(C0, any, Var),
    maplist(pls_got(Got), [from, to, where], [From, To, Where]).
pls_kind_term(iterate, C0, Got, iterate(States, While, Updates, Result)) :-
    maplist(pls_got(Got), [while, result], [While, Result]),
    pls_field(C0, state, [], S0),
    (   is_list(S0), S0 \== []
    ->  findall(state(N, F), ( nth1(I, S0, X), pls_named_formula(X, iterate, state, start, I, N, F) ), States)
    ;   pls_error('iterate: state must be a list of {name, start}, one at least', []),
        States = []
    ),
    pls_field(C0, update, [], U0),
    (   is_list(U0)
    ->  findall(N-F, ( nth1(I, U0, X), pls_named_formula(X, iterate, update, value, I, N, F) ), Updates)
    ;   pls_error('iterate: update must be a list of {name, value}', []),
        Updates = []
    ),
    findall(N, member(state(N, _), States), SNs),
    pls_twice(SNs, 'iterate: state has the name `~w\' twice; each state has one name and one start'),
    findall(N, member(N-_, Updates), UNs),
    pls_twice(UNs, 'iterate: update gives `~w\' two values; all the updates occur at the same time, so write one formula for it').

pls_got(Got, S, F) :- memberchk(S-F, Got).

pls_var(C0, Kind, Var) :-
    pls_field(C0, var, '', V0),
    format(atom(W), '~w (var)', [Kind]),
    pls_name(V0, W, Var).

pls_named_formula(X, Kind, List, Key, I, N, F) :-
    pls_field(X, name, '', N0),
    format(atom(W), '~w ~w ~d (name)', [Kind, List, I]),
    pls_name(N0, W, N),
    pls_field(X, Key, '', T),
    format(atom(WF), '~w ~w ~d (~w)', [Kind, List, I, Key]),
    pls_slot_formula(T, WF, F).

%% A slot's text read as a formula: f(Where, AST), or bad(Where) once the
%% error is said. A JSON number or boolean is its own text, and so is a
%% JSON array of them and of such arrays (since 2.7.0: `"start": []' is
%% the list `[]'); an array that holds a JSON string is refused by name,
%% as its string could be a text or a formula.
pls_slot_formula(T0, Where, F) :-
    (   is_list(T0)
    ->  (   pls_json_text(T0, T) -> true
        ;   pls_error('~w is a JSON array with a text in it; a formula is one JSON string, such as "[\'a\', x]"', [Where]),
            T = '$bad'
        )
    ;   pls_json_text(T0, T) -> true
    ;   T = T0
    ),
    (   T == '$bad'
    ->  F = bad(Where)
    ;   atom(T), T \== ''
    ->  pls_normalize_formula(T, TN),
        pls_read_formula(TN, T, R),
        (   R = ok(AST) -> F = f(Where, AST, T)        % its source: the text as the model wrote it
        ;   R = error(Msg), pls_error('~w: ~w', [Where, Msg]), F = bad(Where)
        )
    ;   pls_error('~w is missing', [Where]),
        F = bad(Where)
    ).

%% Model answers often use the operators of their language (&&, ||, !)
%% instead of the formula language's words (and, or, not). The formula
%% parser itself still refuses them by name; the model-facing adapter
%% accepts them in a slot and rewrites them before reading (3.0.0).
pls_normalize_formula(T0, T) :-
    atom_codes(T0, Cs0),
    pls_norm_codes(Cs0, none, Cs),
    atom_codes(T, Cs).

pls_norm_codes([], _, []).
pls_norm_codes([Q|Cs], none, [Q|Out]) :-
    memberchk(Q, [0'', 0'"]), !,
    pls_norm_codes(Cs, Q, Out).
pls_norm_codes([C,D|Cs], Q, [C,D|Out]) :-
    Q \== none, C =:= 0'\\, !,
    pls_norm_codes(Cs, Q, Out).
pls_norm_codes([C|Cs], Q, [C|Out]) :-
    Q \== none, C =:= Q, !,
    pls_norm_codes(Cs, none, Out).
pls_norm_codes([C|Cs], Q, [C|Out]) :-
    Q \== none, !,
    pls_norm_codes(Cs, Q, Out).
pls_norm_codes([38, 38|Cs], none, Out) :- !,
    append([32,97,110,100,32], Rest, Out), pls_norm_codes(Cs, none, Rest).
pls_norm_codes([124, 124|Cs], none, Out) :- !,
    append([32,111,114,32], Rest, Out), pls_norm_codes(Cs, none, Rest).
pls_norm_codes([33, 61|Cs], none, [33,61|Out]) :- !,
    pls_norm_codes(Cs, none, Out).
pls_norm_codes([33|Cs], none, Out) :- !,
    append([32,110,111,116,32], Rest, Out), pls_norm_codes(Cs, none, Rest).
%% `%' is the formula language's `mod', the sign of the right side as in
%% Python and in mathematics, and not its rem (3.1.0: made rem, `n % 2 ==
%% 1' was false for -3).
pls_norm_codes([37|Cs], none, Out) :- !,
    append([32,109,111,100,32], Rest, Out), pls_norm_codes(Cs, none, Rest).
pls_norm_codes([C|Cs], none, Out) :-
    pls_word_code(C), !,
    pls_norm_take([C|Cs], W, Rest),
    pls_norm_word(W, Rest, Out).
pls_norm_codes([C|Cs], none, [C|Out]) :-
    pls_norm_codes(Cs, none, Out).

pls_norm_take([C|Cs], [C|Ws], Rest) :-
    pls_word_code(C), !,
    pls_norm_take(Cs, Ws, Rest).
pls_norm_take(Cs, [], Cs).

pls_norm_word(W, Rest, Out) :-
    (   Rest = [46|R1],
        pls_norm_take(R1, W2, R2),
        memberchk(W2, [[108,101,110], [108,101,110,103,116,104], [115,105,122,101]])
    ->  (   R2 = [40, 41|R3] -> R = R3 ; R = R2 ),
        append([108,101,110,40], W, T0),
        append(T0, [41], Pre),
        append(Pre, Out1, Out),
        pls_norm_codes(R, none, Out1)
    ;   W == [84,114,117,101]
    ->  append([116,114,117,101], Out1, Out),
        pls_norm_codes(Rest, none, Out1)
    ;   W == [70,97,108,115,101]
    ->  append([102,97,108,115,101], Out1, Out),
        pls_norm_codes(Rest, none, Out1)
    ;   append(W, Out1, Out),
        pls_norm_codes(Rest, none, Out1)
    ).

%% The formula text of a JSON number, boolean, or array of these.
pls_json_text(N, T) :- number(N), !, format(atom(T), '~w', [N]).
pls_json_text(@(true), true) :- !.
pls_json_text(@(false), false) :- !.
pls_json_text(L, T) :-
    is_list(L),
    maplist(pls_json_text, L, Ts),
    atomic_list_concat(Ts, ', ', In),
    format(atom(T), '[~w]', [In]).

%% The examples: each its arguments, one a parameter, of its type; and a
%% value of the result's type or the kind it raises.
pls_examples(Ex0, Params, Result, _, Examples) :-
    (   is_list(Ex0)
    ->  findall(E, ( nth1(I, Ex0, X), pls_example(X, I, Params, Result, E) ), Examples)
    ;   pls_error('examples must be a list', []),
        Examples = []
    ).

pls_example(X, I, Params, Result, example(Args, Outcome)) :-
    pls_field(X, args, '$none', A0),
    length(Params, NP),
    (   is_list(A0), length(A0, NP)
    ->  (   maplist(pls_arg, Params, A0, Args) -> true
        ;   pls_error('example ~d: an argument is not of its parameter\'s type', [I]), fail
        )
    ;   pls_error('example ~d: args must be a list with one value for each parameter (~d)', [I, NP]), fail
    ),
    pls_field(X, value, '$none', V0),
    pls_field(X, raise, '$none', K0),
    (   K0 \== '$none'
    ->  format(atom(W), 'example ~d (raise)', [I]),
        pls_name(K0, W, K), Outcome = raised(K)
    ;   V0 \== '$none', pls_ex_value(Result, V0, V)
    ->  Outcome = value(V)
    ;   pls_error('example ~d: value must be a ~w, or raise a kind', [I, Result]), fail
    ).

pls_arg(param(_, T), A0, A) :- pls_ex_value(T, A0, A).

pls_ex_value(int, V, V) :- integer(V), !.
pls_ex_value(int, V, I) :- float(V), abs(V) < 9.0e18, V =:= truncate(V), !, I is truncate(V).
pls_ex_value(float, V, F) :- number(V), !, F is float(V).
pls_ex_value(bool, @(true), true) :- !.
pls_ex_value(bool, @(false), false) :- !.
pls_ex_value(bool, true, true) :- !.
pls_ex_value(bool, false, false) :- !.
pls_ex_value(string, V, S) :- atom(V), atom_string(V, S), pgc_string(S).
pls_ex_value(list(T), V, L) :- is_list(V), maplist(pls_ex_value(T), V, L).

%% ---- the formula language -------------------------------------------------------------
%%
%% plan_formula(+Text, -Result): ok(AST) or error(Message). The AST:
%% num(int, N), num(float, F), bool(B), str(S) (S a string), name(N),
%% call(F, Args), bin(Op, A, B) (add sub mul div quot rem mod eq ne lt le
%% gt ge and or), un(Op, A) (neg not), cond(C, A, B).
%%
%% `a mod b' (3.1.0) is the remainder with the sign of b, as Python's `%' and
%% the mod of mathematics; rem's has the sign of a. The IR has rem alone, so
%% mod is written (a rem b + b) rem b, which raises int_overflow where a rem b
%% and b together are past 64 bits (only for a b past 2^62). mod(a, b) is the
%% same where the program has no function of that name; anywhere else `mod' is
%% a name.

plan_formula(Text, Result) :-
    pls_read_formula(Text, Text, Result).

%% pls_read_formula(+Text, +Own, -Result): Text read as a formula; a fault
%% quotes Own, the text as the model wrote it, and counts its place there.
pls_read_formula(Text, Own, Result) :-
    catch(( atom_codes(Text, Cs),
            pls_tokens(Cs, Ts),
            (   Ts == [] -> throw(pls_syntax('it is empty')) ; true ),
            (   phrase(pls_expr(AST0), Ts, Rest) -> true ; throw(pls_syntax('it does not read')) ),
            (   Rest == [] -> true
            ;   Rest = [T|After], pls_tok_text(T, TT), length(After, Left),
                format(atom(M), 'unexpected `~w\' after the value', [TT]),
                throw(pls_syntax(M, Left))
            ),
            ( memberchk(name(mod), Ts) -> pls_mod_plain(AST0, AST) ; AST = AST0 ),
            Result = ok(AST) ),
          Ball,
          ( (   Ball = pls_syntax(Msg, At) -> true
            ;   Ball = pls_syntax(Msg) -> At = text
            ;   throw(Ball)
            ),
            format(atom(M2), '`~w\' does not read: ~w', [Own, Msg]),
            (   catch(pls_syntax_near(At, Own, Msg, N0), _, fail)
            ->  Near = N0
            ;   Near = ''
            ),
            format(atom(M3), '~w~w', [M2, Near]),
            Result = error(M3) )).

%% The place of a syntax error. At is what the parser says of it: the
%% number of tokens after the one it stopped at, `end' where the formula
%% ends too early, or `text' for a fault of the characters themselves (a
%% character of no token, a name that is none), which stands where the
%% reading with places stops.
pls_syntax_near(end, Text, _, Near) :- !,
    atom_length(Text, Len),
    pls_text_line_col(Text, Len, Line, Col),
    format(atom(Near), ' [near the end of the formula after character ~d, line ~d, column ~d]',
           [Len, Line, Col]).
pls_syntax_near(Left, Text, _, Near) :-
    integer(Left), !,
    atom_codes(Text, Cs), pls_tokens_loc(Cs, Locs),
    length(Locs, N), I is N - Left,
    nth1(I, Locs, loc(Start, End, _)),
    pls_near_text(Text, Start, End, Near).
pls_syntax_near(text, Text, Msg, Near) :-
    atom_codes(Text, Cs),
    catch(( pls_tokens_loc(Cs, _), fail ), pls_syntax(Msg1, at(Start)), true),
    Msg1 == Msg,
    length(Before, Start), append(Before, After, Cs),
    pls_take(pls_word_code, After, W, _), length(W, L),
    End is Start + max(1, L),
    pls_near_text(Text, Start, End, Near).

pls_near_text(Text, Start, End, Near) :-
    Start1 is Start + 1,
    pls_text_line_col(Text, Start, Line, Col),
    format(atom(Near), ' [near characters ~d-~d, line ~d, column ~d]', [Start1, End, Line, Col]).

%% The number of tokens left where the parser stands.
pls_left(N, S, S) :- length(S, N).

%% 1-based line and column of a 0-based source character offset.
pls_text_line_col(Text, Off, Line, Col) :-
    atom_codes(Text, Cs),
    length(Prefix, Off), append(Prefix, _, Cs),
    foldl(pls_line_col_code, Prefix, 1-1, Line-Col).

%% -- tokens: num(Kind, N), str(S), name(N), kw(W), op(Text), bad(Text)

pls_tokens([], []).
pls_tokens([Q|Cs], [str(S)|Ts]) :-
    ( Q =:= 0'' ; Q =:= 0'" ), !,
    pls_quoted(Cs, Q, Body, Rest),
    string_codes(S, Body),
    pls_tokens(Rest, Ts).
pls_tokens([C|Cs], Ts) :-
    pls_space(C), !,
    pls_tokens(Cs, Ts).
pls_tokens([C|Cs], [T|Ts]) :-
    C >= 0'0, C =< 0'9, !,
    pls_number([C|Cs], T, Rest),
    pls_tokens(Rest, Ts).
pls_tokens([C|Cs], [T|Ts]) :-
    pls_letter(C), !,
    pls_word([C|Cs], W, Rest),
    (   pls_formula_word(W)
    ->  T = kw(W)
    ;   T = name(W)
    ),
    pls_tokens(Rest, Ts).
pls_tokens([A, B|Cs], [op(O)|Ts]) :-
    atom_codes(O, [A, B]),
    memberchk(O, ['==', '!=', '<=', '>=', '//', '&&', '||', '**']), !,
    pls_tokens(Cs, Ts).
pls_tokens([C|Cs], [op(O)|Ts]) :-
    atom_codes(O, [C]),
    memberchk(O, ['<', '>', '+', '-', '*', '/', '(', ')', '[', ']', ',', '%', '=', '!']), !,
    pls_tokens(Cs, Ts).
pls_tokens([C|_], _) :-
    atom_codes(A, [C]),
    format(atom(M), 'the character `~w\' is no part of a formula', [A]),
    throw(pls_syntax(M)).

%% A string's text up to its closing quote, the same quote it opened
%% with: \' \" \\ \n \t are the quote, the backslash, a new line and a tab.
pls_quoted([], _, _, _) :-
    throw(pls_syntax('a string has no closing quote')).
pls_quoted([Q|Cs], Q, [], Cs) :- !.
pls_quoted([0'\\, C|Cs], Q, [D|Ds], Rest) :- !,
    (   pls_escape(C, D) -> true
    ;   atom_codes(A, [0'\\, C]),
        format(atom(M), '`~w\' is no escape in a string: write \\\' \\" \\\\ \\n or \\t', [A]),
        throw(pls_syntax(M))
    ),
    pls_quoted(Cs, Q, Ds, Rest).
pls_quoted([C|Cs], Q, [C|Ds], Rest) :-
    pls_quoted(Cs, Q, Ds, Rest).

pls_escape(0'', 0'').
pls_escape(0'", 0'").
pls_escape(0'\\, 0'\\).
pls_escape(0'n, 10).
pls_escape(0't, 9).

pls_space(C) :- memberchk(C, [0' , 0'\t, 0'\n, 0'\r]).
pls_letter(C) :- ( C >= 0'a, C =< 0'z ; C >= 0'A, C =< 0'Z ; C =:= 0'_ ).

pls_word(Cs, W, Rest) :-
    pls_take(pls_word_code, Cs, Ws, Rest),
    atom_codes(W, Ws),
    (   pls_name_ok(W) -> true
    ;   format(atom(M), '`~w\' is no name: a name is lower-case letters, digits and single underscores, a letter first', [W]),
        throw(pls_syntax(M))
    ).

pls_word_code(C) :- ( pls_letter(C) ; C >= 0'0, C =< 0'9 ).

pls_take(P, [C|Cs], [C|Ws], Rest) :- call(P, C), !, pls_take(P, Cs, Ws, Rest).
pls_take(_, Cs, [], Cs).

pls_digit(C) :- C >= 0'0, C =< 0'9.

%% A number: digits, a point and digits, an exponent; a float where it
%% has a point or an exponent.
pls_number(Cs, num(Kind, N), Rest) :-
    pls_take(pls_digit, Cs, Ds, R1),
    (   R1 = [0'., D|R2], pls_digit(D)
    ->  pls_take(pls_digit, [D|R2], Fs, R3), Frac = [0'.|Fs]
    ;   R1 = [0'.|_]
    ->  throw(pls_syntax('a point must have a digit after it'))
    ;   Frac = [], R3 = R1
    ),
    (   R3 = [E|R4], memberchk(E, [0'e, 0'E])
    ->  (   R4 = [S|R5], memberchk(S, [0'+, 0'-]) -> Sign = [S] ; Sign = [], R5 = R4 ),
        pls_take(pls_digit, R5, Xs, Rest),
        (   Xs == [] -> throw(pls_syntax('an exponent must have digits')) ; true ),
        Exp = [0'e|Sign]
    ;   Exp = [], Xs = [], Rest = R3
    ),
    (   Rest = [L|_], pls_letter(L)
    ->  throw(pls_syntax('a number runs into a name: put an operator between'))
    ;   true
    ),
    (   Frac == [], Exp == []
    ->  Kind = int,
        (   pls_digits_over(Ds) -> N = over
        ;   catch(number_codes(N, Ds), _, throw(pls_syntax('an int past 64 bits')))
        )
    ;   Kind = float,
        ( Frac == [] -> Frac1 = ".0" ; Frac1 = Frac ),
        append([Ds, Frac1, Exp, Xs], NCs),
        catch(number_codes(N, NCs), _, throw(pls_syntax('a float past a double'))),
        (   float(N) -> true ; throw(pls_syntax('a float past a double')) )
    ).

%% 2^63 is no int, but the least int is its negation: the literal is kept
%% as `over' for a minus before it to take.
pls_digits_over(Ds) :- atom_codes('9223372036854775808', Ds).

pls_tok_text(num(_, over), '9223372036854775808') :- !.
pls_tok_text(num(_, N), T) :- format(atom(T), '~w', [N]).
pls_tok_text(str(S), T) :- pls_show(str(S), 0, T).
pls_tok_text(name(N), N).
pls_tok_text(kw(W), W).
pls_tok_text(op(O), O).

%% -- the grammar

pls_expr(E) --> [kw(if)], !, pls_expr(C), pls_need(kw(then)), pls_expr(A),
    pls_need(kw(else)), pls_expr(B), { E = cond(C, A, B) }.
pls_expr(E) --> pls_or(E).

pls_or(E) --> pls_and(A), pls_or_rest(A, E).
pls_or_rest(A, E) --> [kw(or)], !, pls_and(B), pls_or_rest(bin(or, A, B), E).
pls_or_rest(A, E) --> [op('||')], !, { throw(pls_syntax('write `or\', not `||\'')) }, pls_or_rest(A, E).
pls_or_rest(A, A) --> [].

pls_and(E) --> pls_not(A), pls_and_rest(A, E).
pls_and_rest(A, E) --> [kw(and)], !, pls_not(B), pls_and_rest(bin(and, A, B), E).
pls_and_rest(A, E) --> [op('&&')], !, { throw(pls_syntax('write `and\', not `&&\'')) }, pls_and_rest(A, E).
pls_and_rest(A, A) --> [].

pls_not(E) --> [kw(not)], !, pls_not(A), { E = un(not, A) }.
pls_not(E) --> [op('!')], !, { throw(pls_syntax('write `not\', not `!\'')) }, pls_not(E).
pls_not(E) --> pls_cmp(E).

pls_cmp(E) --> pls_sum(A), pls_cmp_rest(A, E).
pls_cmp_rest(A, E) -->
    [op(O)], { pls_cmp_op(O, Op) }, !,
    pls_sum(B),
    { E = bin(Op, A, B) },
    pls_no_chain.
pls_cmp_rest(_, _) --> [op('=')], !, pls_left(Left), { throw(pls_syntax('write `==\' to compare; `=\' is no operator here', Left)) }.
pls_cmp_rest(A, A) --> [].

pls_no_chain(S, S) :-
    (   S = [op(O)|After], pls_cmp_op(O, _)
    ->  length(After, Left),
        throw(pls_syntax('a comparison of a comparison: write `a < b and b < c\'', Left))
    ;   true
    ).

pls_cmp_op('==', eq).
pls_cmp_op('!=', ne).
pls_cmp_op('<', lt).
pls_cmp_op('<=', le).
pls_cmp_op('>', gt).
pls_cmp_op('>=', ge).

pls_sum(E) --> pls_prod(A), pls_sum_rest(A, E).
pls_sum_rest(A, E) --> [op('+')], !, pls_prod(B), pls_sum_rest(bin(add, A, B), E).
pls_sum_rest(A, E) --> [op('-')], !, pls_prod(B), pls_sum_rest(bin(sub, A, B), E).
pls_sum_rest(A, A) --> [].

pls_prod(E) --> pls_unary(A), pls_prod_rest(A, E).
pls_prod_rest(A, E) --> [op('*')], !, pls_unary(B), pls_prod_rest(bin(mul, A, B), E).
pls_prod_rest(A, E) --> [op('/')], !, pls_unary(B), pls_prod_rest(bin(div, A, B), E).
pls_prod_rest(A, E) --> [kw(quot)], !, pls_unary(B), pls_prod_rest(bin(quot, A, B), E).
pls_prod_rest(A, E) --> [kw(rem)], !, pls_unary(B), pls_prod_rest(bin(rem, A, B), E).
pls_prod_rest(A, E) --> [name(mod)], !, pls_unary(B), pls_prod_rest(bin(mod, A, B), E).
pls_prod_rest(_, _) --> [op('//')], !, pls_left(Left),
    { throw(pls_syntax('write `quot\' for an int division that truncates toward zero; `//\' floors in one language and is a comment in another', Left)) }.
pls_prod_rest(_, _) --> [op('%')], !,
    { throw(pls_syntax('write `rem\' for the remainder with the sign of the left side, `mod\' for the one with the sign of the right side; `%\' means one in one language and the other in another')) }.
pls_prod_rest(_, _) --> [op('**')], !, pls_left(Left),
    { throw(pls_syntax('there is no power operator: use the fold kind with op mul', Left)) }.
pls_prod_rest(A, A) --> [].

%% `a mod b' compared with 0 is `a rem b' compared with 0.
pls_mod_plain(E0, E) :-
    (   E0 = bin(Op, bin(mod, A0, B0), num(int, 0)), memberchk(Op, [eq, ne])
    ->  pls_mod_plain(A0, A), pls_mod_plain(B0, B),
        E = bin(Op, bin(rem, A, B), num(int, 0))
    ;   compound(E0)
    ->  E0 =.. [F|As0],
        maplist(pls_mod_plain, As0, As),
        E =.. [F|As]
    ;   E = E0
    ).

pls_unary(num(int, N)) --> [op('-'), num(int, over)], !,
    { N is -9223372036854775807 - 1 }.
pls_unary(E) --> [op('-')], !, pls_unary(A),
    %% the least int has no negative: the formula stays a negation, which
    %% raises int_overflow when it runs (3.1.0: the reader itself raised)
    { (   A = num(K, N), catch(N1 is -N, _, fail) -> E = num(K, N1) ; E = un(neg, A) ) }.
pls_unary(E) --> pls_primary(E).

%% A primary, then each index after it: xs[i][j] is get(get(xs, i), j).
pls_primary(E) --> pls_atom(A), pls_index(A, E).

pls_index(A, E) --> [op('[')], !, pls_expr(I), pls_need(op(']')), pls_index(call(get, [A, I]), E).
pls_index(A, A) --> [].

pls_atom(_) --> [num(int, over)], !, pls_left(Left), { throw(pls_syntax('an int past 64 bits', Left)) }.
pls_atom(num(K, N)) --> [num(K, N)], !.
pls_atom(bool(true)) --> [kw(true)], !.
pls_atom(bool(false)) --> [kw(false)], !.
pls_atom(str(S)) --> [str(S)], !.
pls_atom(lst(Items)) --> [op('[')], !, pls_items(Items), pls_need(op(']')).
pls_atom(call(F, Args)) --> [name(F), op('(')], !, pls_args(Args), pls_need(op(')')).
pls_atom(bin(Op, A, B)) --> [kw(Op), op('(')], { memberchk(Op, [quot, rem]) }, !,
    pls_left(Left0), pls_args(Args), pls_need(op(')')),
    { (   Args = [A, B] -> true
      ;   format(atom(M), '~w( ) takes two arguments: write a ~w b, or ~w(a, b)', [Op, Op, Op]),
          Left is Left0 + 1,                           % the place of Op, before its `('
          throw(pls_syntax(M, Left))
      ) }.
pls_atom(name(N)) --> [name(N)], !.
pls_atom(E) --> [op('(')], !, pls_expr(E), pls_need(op(')')).
pls_atom(_) --> [T], !, pls_left(Left),
    { pls_tok_text(T, TT), format(atom(M), 'a value was wanted where `~w\' stands', [TT]), throw(pls_syntax(M, Left)) }.
pls_atom(_) --> [], { throw(pls_syntax('it ends where a value was wanted', end)) }.

pls_args([], S, S) :- S = [op(')')|_], !.
pls_args([A|As], S0, S) :- pls_expr(A, S0, S1), pls_args_rest(As, S1, S).

pls_items([], S, S) :- S = [op(']')|_], !.
pls_items([A|As], S0, S) :- pls_expr(A, S0, S1), pls_args_rest(As, S1, S).
pls_args_rest([A|As]) --> [op(',')], !, pls_expr(A), pls_args_rest(As).
pls_args_rest([]) --> [].

pls_need(T) --> [T], !.
pls_need(T) --> [X], !, pls_left(Left),
    { pls_tok_text(T, TT), pls_tok_text(X, XT),
      format(atom(M), '`~w\' was wanted where `~w\' stands', [TT, XT]), throw(pls_syntax(M, Left)) }.
pls_need(T) --> [],
    { pls_tok_text(T, TT), format(atom(M), 'it ends where `~w\' was wanted', [TT]), throw(pls_syntax(M, end)) }.

%% plan_said(+AST, -Text): a formula said again, for a message.
plan_said(AST, Text) :-
    pls_show(AST, 0, Text).

pls_show(num(_, N), _, T) :- format(atom(T), '~w', [N]).
pls_show(bool(B), _, B).
pls_show(str(S), _, T) :-
    string_codes(S, Cs),
    phrase(pls_show_codes(Cs), Out),
    atom_codes(Body, Out),
    atomic_list_concat(['\'', Body, '\''], T).
pls_show(name(N), _, N).
pls_show(lst(Items), _, T) :-
    maplist(pls_show_arg, Items, Ts),
    atomic_list_concat(Ts, ', ', A),
    format(atom(T), '[~w]', [A]).
pls_show(call(get, [L, I]), _, T) :- !,
    pls_show(L, 8, TL), pls_show(I, 0, TI),
    format(atom(T), '~w[~w]', [TL, TI]).
pls_show(call(F, As), _, T) :-
    maplist(pls_show_arg, As, Ts),
    atomic_list_concat(Ts, ', ', A),
    format(atom(T), '~w(~w)', [F, A]).
pls_show(cond(C, A, B), P, T) :-
    maplist(pls_show_arg, [C, A, B], [TC, TA, TB]),
    format(atom(T0), 'if ~w then ~w else ~w', [TC, TA, TB]),
    pls_paren(P, 0, T0, T).
pls_show(un(neg, A), P, T) :-
    pls_show(A, 7, TA), format(atom(T0), '-~w', [TA]), pls_paren(P, 7, T0, T).
pls_show(un(not, A), P, T) :-
    pls_show(A, 3, TA), format(atom(T0), 'not ~w', [TA]), pls_paren(P, 3, T0, T).
pls_show(bin(Op, A, B), P, T) :-
    pls_op_show(Op, S, L),
    L1 is L + 1,
    ( L =:= 4 -> L0 = L1 ; L0 = L ),          % a comparison of a comparison wants its brackets
    pls_show(A, L0, TA), pls_show(B, L1, TB),
    format(atom(T0), '~w ~w ~w', [TA, S, TB]),
    pls_paren(P, L, T0, T).

pls_show_arg(A, T) :- pls_show(A, 0, T).

pls_show_codes([]) --> [].
pls_show_codes([C|Cs]) --> pls_show_code(C), pls_show_codes(Cs).

pls_show_code(0'') --> !, [0'\\, 0''].
pls_show_code(0'\\) --> !, [0'\\, 0'\\].
pls_show_code(10) --> !, [0'\\, 0'n].
pls_show_code(9) --> !, [0'\\, 0't].
pls_show_code(C) --> [C].

pls_paren(P, L, T0, T) :- ( P > L -> format(atom(T), '(~w)', [T0]) ; T = T0 ).

pls_op_show(or, or, 1).
pls_op_show(and, and, 2).
pls_op_show(eq, '==', 4).
pls_op_show(ne, '!=', 4).
pls_op_show(lt, '<', 4).
pls_op_show(le, '<=', 4).
pls_op_show(gt, '>', 4).
pls_op_show(ge, '>=', 4).
pls_op_show(add, '+', 5).
pls_op_show(sub, '-', 5).
pls_op_show(mul, '*', 6).
pls_op_show(div, '/', 6).
pls_op_show(quot, quot, 6).
pls_op_show(rem, rem, 6).
pls_op_show(mod, mod, 6).

%% ---- a formula as an IR expression ----------------------------------------------------
%%
%% pls_ir(+AST, +Env, +Sigs, -Expr, -Type), Env the Name-Type of the names
%% a formula may read where it stands, Sigs the program's F-sig(PTs, T).
%% A type error is thrown as pls_type(Message).

%% pls_ir/5 reports the smallest subformula that fails its type check,
%% with its source span when the subformula can be located in the current
%% slot text. Each recursive call wraps its own node; an error already tagged
%% by an inner node is passed through unchanged, so the smallest failing
%% node wins.
pls_ir(AST, Env, Sigs, Expr, Type) :-
    catch(pls_ir_(AST, Env, Sigs, Expr, Type),
          pls_type(M),
          ( pls_type_localize(AST, M, M1),
            throw(pls_type(M1)) )).

pls_type_localize(_, M, M) :-
    sub_atom(M, _, _, _, ' [failing subformula: '), !.
pls_type_localize(AST, M, M1) :-
    (   catch(plan_said(AST, S), _, fail), atom(S)
    ->  (   pls_type_source_span(AST, span(Start, End)),
            pls_source_line_col(Start, Line, Col),
            Start1 is Start + 1,
            format(atom(M1), '~w [failing subformula: `~w` at characters ~d-~d, line ~d, column ~d]',
                   [M, S, Start1, End, Line, Col])
        ;   format(atom(M1), '~w [failing subformula: `~w`]', [M, S])
        )
    ;   M1 = M
    ).

%% The source text of the slot currently being checked (set by pls_slot/3).
pls_current_source(Src) :-
    catch(nb_current('$pls_source', Src), _, fail),
    atom(Src), Src \== none.

%% Tokenize with source character positions: loc(Start, End, Token), with
%% Start inclusive and End exclusive. A token's consumed codes give its span;
%% a fault of the characters is thrown with its place, at(Start).
pls_tokens_loc(Cs, Ls) :- pls_tokens_loc(Cs, 0, Ls).

pls_at(Pos, Goal) :-
    catch(Goal, pls_syntax(M), throw(pls_syntax(M, at(Pos)))).

pls_tokens_loc([], _, []).
pls_tokens_loc([Q|Cs], Pos, [loc(Pos, End, str(S))|Ls]) :-
    ( Q =:= 0'' ; Q =:= 0'" ), !,
    pls_at(Pos, pls_quoted(Cs, Q, Body, Rest)),
    string_codes(S, Body),
    length(Cs, L0), length(Rest, L1),
    End is Pos + 1 + (L0 - L1),
    pls_tokens_loc(Rest, End, Ls).
pls_tokens_loc([C|Cs], Pos, Ls) :-
    pls_space(C), !,
    Pos1 is Pos + 1,
    pls_tokens_loc(Cs, Pos1, Ls).
pls_tokens_loc([C|Cs], Pos, [loc(Pos, End, T)|Ls]) :-
    C >= 0'0, C =< 0'9, !,
    pls_at(Pos, pls_number([C|Cs], T, Rest)),
    length([C|Cs], L0), length(Rest, L1),
    End is Pos + (L0 - L1),
    pls_tokens_loc(Rest, End, Ls).
pls_tokens_loc([C|Cs], Pos, [loc(Pos, End, T)|Ls]) :-
    pls_letter(C), !,
    pls_at(Pos, pls_word([C|Cs], W, Rest)),
    (   pls_formula_word(W)
    ->  T = kw(W)
    ;   T = name(W)
    ),
    length([C|Cs], L0), length(Rest, L1),
    End is Pos + (L0 - L1),
    pls_tokens_loc(Rest, End, Ls).
pls_tokens_loc([A, B|Cs], Pos, [loc(Pos, End, op(O))|Ls]) :-
    atom_codes(O, [A, B]),
    memberchk(O, ['==', '!=', '<=', '>=', '//', '&&', '||', '**']), !,
    End is Pos + 2,
    pls_tokens_loc(Cs, End, Ls).
pls_tokens_loc([C|Cs], Pos, [loc(Pos, End, op(O))|Ls]) :-
    atom_codes(O, [C]),
    memberchk(O, ['<', '>', '+', '-', '*', '/', '(', ')', '[', ']', ',', '%', '=', '!']), !,
    End is Pos + 1,
    pls_tokens_loc(Cs, End, Ls).
pls_tokens_loc([C|_], Pos, _) :-
    atom_codes(A, [C]),
    format(atom(M), 'the character `~w\' is no part of a formula', [A]),
    throw(pls_syntax(M, at(Pos))).

pls_locs_only([], []).
pls_locs_only([loc(_, _, T)|Ls], [T|Ts]) :-
    pls_locs_only(Ls, Ts).

%% Locate AST's smallest failing source span in the current slot text. The
%% AST is matched recursively against the located source tokens, so equivalent
%% spellings (quot(x, 2) / x quot 2, get(xs, i) / xs[i], parentheses, negative
%% literals, && / and) keep their exact source span.
pls_type_source_span(AST, span(Start, End)) :-
    pls_current_source(Src),
    pls_ast_span_in(Src, AST, span(Start, End)).

%% A place is said only where the text holds the formula ONCE: in
%% `len(s) + code(s, s)' the `s' that fails is one of three, and the first
%% is not it. The search is bounded, as brackets nested at the left
%% multiply its roads (((((a) * 10 + b) * 10 + c) ...), six times a level).
pls_ast_span_in(Text, AST, Span) :-
    Text \== none,
    atom_codes(Text, Cs),
    catch(pls_tokens_loc(Cs, Locs0), _, fail),
    maplist(pls_loc_own, Locs0, Locs),
    call_with_inference_limit(pls_ast_spans(Locs, AST, Spans), 300000, R),
    R \== inference_limit_exceeded,
    Spans = [Span].

%% A sign of another language is the token that pls_normalize_formula/2
%% reads it as, in its own place.
pls_loc_own(loc(S, E, op(O)), loc(S, E, T)) :-
    memberchk(O-T, ['&&'-kw(and), '||'-kw(or), '!'-kw(not), '%'-name(mod)]), !.
pls_loc_own(L, L).

%% The innermost spans: `(n)' and the `n' in it are one place.
pls_ast_spans(Locs, AST, Spans) :-
    findall(span(S, E), pls_find_ast_span(Locs, AST, S, E), Ss0),
    sort(Ss0, Ss),
    findall(span(S, E),
            ( member(span(S, E), Ss),
              \+ ( member(span(S1, E1), Ss), span(S1, E1) \== span(S, E), S1 >= S, E1 =< E ) ),
            Spans).

%% A slot's WHOLE formula AST and its place in the slot's text, for a fault
%% sentence: from the text's first token to its last, so nothing is searched.
pls_span_note(Text, AST, Note) :-
    plan_said(AST, S),
    (   Text \== none,
        atom_codes(Text, Cs), catch(pls_tokens_loc(Cs, Locs), _, fail),
        Locs = [loc(Start, _, _)|_], last(Locs, loc(_, End, _)),
        Start1 is Start + 1,
        pls_text_line_col(Text, Start, Line, Col)
    ->  format(atom(Note), '`~w` at characters ~d-~d, line ~d, column ~d',
               [S, Start1, End, Line, Col])
    ;   format(atom(Note), '`~w`', [S])
    ).

pls_find_ast_span(Locs, AST, Start, End) :-
    append(_, Suffix, Locs),
    pls_locs_only(Suffix, Toks),
    pls_match_ast_tokens(Toks, AST, Rest),
    length(Toks, LT), length(Rest, LR),
    Consumed is LT - LR,
    Consumed > 0,
    length(PrefixLoc, Consumed),
    append(PrefixLoc, _, Suffix),
    PrefixLoc = [loc(Start, _, _)|_],
    last(PrefixLoc, loc(_, End, _)).

pls_match_ast_tokens(Toks, AST, Rest) :-
    (   Toks = [op('(')|T1],
        pls_match_ast_tokens(T1, AST, T2),
        T2 = [op(')')|Rest]
    ->  true
    ;   pls_match_ast_bare(Toks, AST, Rest)
    ).

pls_match_ast_bare([Tok|Rest], num(int, N), Rest) :-
    N >= 0, Tok = num(int, N).
pls_match_ast_bare([op('-'), num(int, A)|Rest], num(int, N), Rest) :-
    N < 0,
    (   A == over -> N =:= -9223372036854775807 - 1
    ;   N =:= -A
    ).
pls_match_ast_bare([Tok|Rest], num(float, F), Rest) :-
    F >= 0, Tok = num(float, F).
pls_match_ast_bare([op('-'), Tok|Rest], num(float, F), Rest) :-
    F < 0, Tok = num(float, A), A =:= -F.
pls_match_ast_bare([kw(B)|Rest], bool(B), Rest).
pls_match_ast_bare([str(S)|Rest], str(S), Rest).
pls_match_ast_bare([name(N)|Rest], name(N), Rest).
pls_match_ast_bare(Toks, call(get, [L, I]), Rest) :-
    pls_match_ast_tokens(Toks, L, T1),
    T1 = [op('[')|T2],
    pls_match_ast_tokens(T2, I, T3),
    T3 = [op(']')|Rest].
pls_match_ast_bare([name(F), op('(')|Toks], call(F, Args), Rest) :- !,
    pls_match_call_args(Toks, Args, T1),
    T1 = [op(')')|Rest].
pls_match_ast_bare([op('[')|Toks], lst(Items), Rest) :- !,
    pls_match_call_args(Toks, Items, T1),
    T1 = [op(']')|Rest].
pls_match_ast_bare([op('-')|Toks], un(neg, A), Rest) :- !,
    pls_match_ast_tokens(Toks, A, Rest).
pls_match_ast_bare([kw(not)|Toks], un(not, A), Rest) :- !,
    pls_match_ast_tokens(Toks, A, Rest).
pls_match_ast_bare([kw(Op), op('(')|T1], bin(Op, A, B), Rest) :-
    pls_match_ast_tokens(T1, A, T2),
    T2 = [op(',')|T3],
    pls_match_ast_tokens(T3, B, T4),
    T4 = [op(')')|Rest].
pls_match_ast_bare(Toks, bin(Op, A, B), Rest) :-
    pls_op_token(Op, OpTok),
    pls_match_ast_tokens(Toks, A, T1),
    T1 = [OpTok|T2],
    pls_match_ast_tokens(T2, B, Rest).
pls_match_ast_bare(Toks, cond(C, A, B), Rest) :- !,
    Toks = [kw(if)|T1],
    pls_match_ast_tokens(T1, C, T2),
    T2 = [kw(then)|T3],
    pls_match_ast_tokens(T3, A, T4),
    T4 = [kw(else)|T5],
    pls_match_ast_tokens(T5, B, Rest).

pls_match_call_args(Toks, [], Rest) :- !,
    Rest = Toks.
pls_match_call_args(Toks, [A], Rest) :- !,
    pls_match_ast_tokens(Toks, A, Rest).
pls_match_call_args(Toks, [A|As], Rest) :-
    As \== [],
    pls_match_ast_tokens(Toks, A, T1),
    T1 = [op(',')|T2],
    pls_match_call_args(T2, As, Rest).

pls_op_token(and, kw(and)).
pls_op_token(or, kw(or)).
pls_op_token(eq, op('==')).
pls_op_token(ne, op('!=')).
pls_op_token(lt, op('<')).
pls_op_token(le, op('<=')).
pls_op_token(gt, op('>')).
pls_op_token(ge, op('>=')).
pls_op_token(add, op('+')).
pls_op_token(sub, op('-')).
pls_op_token(mul, op('*')).
pls_op_token(div, op('/')).
pls_op_token(quot, kw(quot)).
pls_op_token(rem, kw(rem)).
pls_op_token(rem, name(mod)).          % `a mod b' compared with 0 (pls_mod_plain/2)
pls_op_token(mod, name(mod)).

pls_source_line_col(Off, Line, Col) :-
    pls_current_source(Src),
    pls_text_line_col(Src, Off, Line, Col).

pls_line_col_code(10, L-_, L1-1) :- !, L1 is L + 1.
pls_line_col_code(_, L-C, L-C1) :- C1 is C + 1.


pls_ir_(num(int, N), _, _, int(N), int).
pls_ir_(num(float, F), _, _, float(F), float).
pls_ir_(bool(B), _, _, bool(B), bool).
pls_ir_(str(S), _, _, string(S), string) :-
    (   pgc_string(S) -> true
    ;   throw(pls_type('a string holds a NUL or a surrogate, which no string of the IR holds'))
    ).
pls_ir_(name(N), Env, _, var(N), T) :-
    (   memberchk(N-T, Env) -> true
    ;   findall(K, member(K-_, Env), Ks),
        atomic_list_concat(Ks, ', ', KT),
        format(atom(M), '`~w\' is no name here (the names here: ~w)', [N, KT]),
        throw(pls_type(M))
    ).
pls_ir_(lst(Items), Env, Sigs, list(ET, IEs), list(ET)) :- !,
    maplist(pls_ir_typed(Env, Sigs), Items, IEs0, Ts),
    (   foldl(pls_join_type, Ts, _, ET0) -> true
    ;   plan_said(lst(Items), S),
        maplist(pls_ty, Ts, TTs), atomic_list_concat(TTs, ', ', TT),
        format(atom(M), '`~w\': the elements of a list are of one type; these are ~w', [S, TT]),
        throw(pls_type(M))
    ),
    ET = ET0,
    maplist(pls_coerce_item(ET, lst(Items)), Items, IEs0, Ts, IEs).
pls_ir_(call(F, As), Env, Sigs, E, T) :-
    pls_list_call(F, N), !,
    length(As, NA),
    (   NA =:= N -> true
    ;   format(atom(M), '~w takes ~d arguments, not ~d', [F, N, NA]), throw(pls_type(M))
    ),
    pls_list_ir(F, As, Env, Sigs, E, T).
pls_ir_(call(F, As), Env, Sigs, E, T) :-
    pls_builtin(F, Op), !,
    (   As = [A] -> true
    ;   format(atom(M), '~w takes one argument', [F]), throw(pls_type(M))
    ),
    pls_ir(A, Env, Sigs, IA, TA),
    pls_number_or_say(TA, call(F, As)),
    pls_unary_type(Op, TA, T),
    E = unary(Op, IA).
pls_ir_(call(F, As), Env, Sigs, E, T) :-
    pls_text_builtin(F, PTs, T), !,
    length(As, NA), length(PTs, NP),
    (   NA =:= NP -> true
    ;   format(atom(M), '~w takes ~d arguments, not ~d', [F, NP, NA]), throw(pls_type(M))
    ),
    maplist(pls_ir_exact(Env, Sigs, F), As, PTs, IAs),
    pls_text_ir(F, IAs, E).
pls_ir_(call(mod, [A, B]), Env, Sigs, E, T) :-
    \+ memberchk(mod-_, Sigs), !,
    pls_ir_(bin(mod, A, B), Env, Sigs, E, T).
pls_ir_(call(F, As), Env, Sigs, call(F, IAs), T) :-
    (   memberchk(F-sig(PTs, T), Sigs) -> true
    ;   format(atom(M), '`~w\' is no function of this program, nor one of abs, float, trunc, len, code, substring, char, str, int, get, set, insert, append, remove, sublist', [F]),
        throw(pls_type(M))
    ),
    length(As, NA), length(PTs, NP),
    (   NA =:= NP -> true
    ;   format(atom(M), '~w takes ~d arguments, not ~d', [F, NP, NA]), throw(pls_type(M))
    ),
    (   T == none -> format(atom(M), '~w gives no value', [F]), throw(pls_type(M)) ; true ),
    maplist(pls_ir_arg(Env, Sigs, F), As, PTs, IAs).
pls_ir_(un(neg, A), Env, Sigs, unary(neg, IA), TA) :-
    pls_ir(A, Env, Sigs, IA, TA),
    pls_number_or_say(TA, un(neg, A)).
pls_ir_(un(not, A), Env, Sigs, unary(not, IA), bool) :-
    pls_ir(A, Env, Sigs, IA, TA),
    pls_bool_or_say(TA, un(not, A)).
pls_ir_(bin(mod, A, B), Env, Sigs, binary(rem, binary(add, binary(rem, IA, IB), IB), IB), int) :- !,
    pls_ir(A, Env, Sigs, IA, TA),
    pls_ir(B, Env, Sigs, IB, TB),
    pls_binary_type(rem, TA, TB, bin(mod, A, B), _).
pls_ir_(bin(Op, A, B), Env, Sigs, binary(Op1, IA, IB), T) :-
    pls_ir(A, Env, Sigs, IA0, TA),
    pls_ir(B, Env, Sigs, IB0, TB),
    (   memberchk(Op, [add, eq, ne]), pls_list_type(TA), pls_list_type(TB),
        pls_join_type(TA, TB, J),
        pls_coerce(IA0, TA, J, IA1), pls_coerce(IB0, TB, J, IB1)
    ->  IA = IA1, IB = IB1,
        ( Op == add -> T = J ; T = bool )
    ;   IA = IA0, IB = IB0,
        pls_binary_type(Op, TA, TB, bin(Op, A, B), T)
    ),
    (   Op == add, ( TA == string ; pls_list_type(TA) ) -> Op1 = concat ; Op1 = Op ).
pls_ir_(cond(C, A, B), Env, Sigs, binary(or, binary(and, IC, IA), binary(and, unary(not, IC), IB)), bool) :-
    pls_lift_branch(A, A1), pls_ir(A1, Env, Sigs, IA, TA),
    pls_lift_branch(B, B1), pls_ir(B1, Env, Sigs, IB, TB),
    (   TA == bool, TB == bool
    ->  pls_lift(C, C1), pls_ir(C1, Env, Sigs, IC, TC),
        pls_bool_or_say(TC, C)
    ;   plan_said(cond(C, A, B), S),
        format(atom(M), '`~w\': an if ... then ... else ... that gives a number or a string may stand as a whole value or in brackets, but not in the right side of `and\' or `or\', nor in a range\'s end', [S]),
        throw(pls_type(M))
    ).

pls_ir_arg(Env, Sigs, F, A, PT, IA) :-
    pls_ir(A, Env, Sigs, IA0, TA),
    (   TA == int, PT == float -> IA = IA0
    ;   pls_coerce(IA0, TA, PT, IA1) -> IA = IA1
    ;   plan_said(A, S), pls_ty(TA, TAT),
        format(atom(M0), '`~w\' is a ~w where ~w takes a ~w', [S, TAT, F, PT]),
        pls_type_localize(A, M0, M),
        throw(pls_type(M))
    ).

pls_ir_typed(Env, Sigs, A, IE, T) :-
    pls_ir(A, Env, Sigs, IE, T).

%% TYPES WITH A HOLE (since 2.7.0): the elements of [] have no type until
%% a formula shows one -- the place it is put, a list it is added to, an
%% element put in it. The element type is a variable until then, and the
%% types are unified, not compared; one still open when the function is
%% built is an int (pls_function/3).
pls_type_unify(A, B) :- var(A), !, A = B.
pls_type_unify(A, B) :- var(B), !, B = A.
pls_type_unify(list(A), list(B)) :- !, pls_type_unify(A, B).
pls_type_unify(A, B) :- A == B.

%% Two types joined: one type, an int and a float a float, or two lists
%% whose elements' types join.
pls_join_type(A, B, J) :- var(A), !, A = B, J = B.
pls_join_type(A, B, J) :- var(B), !, B = A, J = A.
pls_join_type(list(A), list(B), list(J)) :- !, pls_join_type(A, B, J).
pls_join_type(A, B, A) :- A == B, !.
pls_join_type(int, float, float) :- !.
pls_join_type(float, int, float).

%% A value of type T made a value of type Want: the same type; an int
%% made a float; a list written out, each element made Want's element
%% type.
pls_coerce(E, T, Want, E) :- pls_type_unify(T, Want), !.
pls_coerce(E, int, float, unary(float, E)) :- !.
pls_coerce(list(ET, Items0), list(ET), list(W), list(W, Items)) :-
    maplist(pls_coerce_elem(ET, W), Items0, Items).

pls_coerce_elem(ET, W, E0, E) :- pls_coerce(E0, ET, W, E).

pls_coerce_item(ET, AST, A, E0, T, E) :-
    (   pls_coerce(E0, T, ET, E1) -> E = E1
    ;   plan_said(AST, S), plan_said(A, SA), pls_ty(T, TT), pls_ty(ET, ETT),
        format(atom(M0), '`~w\': the element `~w\' is a ~w in a list of ~w', [S, SA, TT, ETT]),
        pls_type_localize(A, M0, M),
        throw(pls_type(M))
    ).

%% An argument of a string call: of the type it takes, exactly. An element
%% of [] has any type (3.1.0: the fault named an unbound variable).
pls_ir_exact(Env, Sigs, F, A, PT, IA) :-
    pls_ir(A, Env, Sigs, IA, TA),
    (   pls_type_unify(TA, PT) -> true
    ;   plan_said(A, S),
        format(atom(M0), '`~w\' is a ~w where ~w takes a ~w', [S, TA, F, PT]),
        pls_type_localize(A, M0, M),
        throw(pls_type(M))
    ).

pls_builtin(abs, abs).
pls_builtin(float, float).
pls_builtin(trunc, trunc).

%% The calls on strings: each its parameters' types and its type, and the
%% IR it is.
pls_text_builtin(len, [string], int).
pls_text_builtin(code, [string, int], int).
pls_text_builtin(substring, [string, int, int], string).
pls_text_builtin(char, [int], string).
pls_text_builtin(str, [int], string).
pls_text_builtin(int, [string], int).

pls_text_ir(len, [S], unary(len, S)).
pls_text_ir(code, [S, I], binary(code_at, S, I)).
pls_text_ir(substring, [S, I, J], slice(S, I, J)).
pls_text_ir(char, [N], unary(char, N)).
pls_text_ir(str, [N], unary(str, N)).
pls_text_ir(int, [S], unary(parse, S)).

%% THE CALLS ON LISTS (since 2.7.0): each its number of arguments; len
%% takes a string or a list.
pls_list_call(len, 1).
pls_list_call(get, 2).
pls_list_call(set, 3).
pls_list_call(insert, 3).
pls_list_call(append, 2).
pls_list_call(remove, 2).
pls_list_call(sublist, 3).

pls_list_ir(len, [A], Env, Sigs, unary(len, IA), int) :-
    pls_ir(A, Env, Sigs, IA, TA),
    (   ( TA == string ; pls_list_type(TA) ) -> true
    ;   plan_said(A, S), pls_ty(TA, TT),
        format(atom(M), '`~w\' is a ~w where len takes a string or a list', [S, TT]),
        throw(pls_type(M))
    ).
pls_list_ir(get, [L, I], Env, Sigs, get(IL, II), ET) :-
    pls_list_of(get, L, Env, Sigs, IL, ET),
    pls_ir_exact(Env, Sigs, get, I, int, II).
pls_list_ir(set, [L, I, V], Env, Sigs, set(IL, II, IV), list(ET)) :-
    pls_list_of(set, L, Env, Sigs, IL, ET),
    pls_ir_exact(Env, Sigs, set, I, int, II),
    pls_elem_of(set, V, ET, Env, Sigs, IV).
pls_list_ir(insert, [L, I, V], Env, Sigs, insert(IL, II, IV), list(ET)) :-
    pls_list_of(insert, L, Env, Sigs, IL, ET),
    pls_ir_exact(Env, Sigs, insert, I, int, II),
    pls_elem_of(insert, V, ET, Env, Sigs, IV).
pls_list_ir(append, [L, V], Env, Sigs, insert(IL, unary(len, IL), IV), list(ET)) :-
    pls_list_of(append, L, Env, Sigs, IL, ET),
    pls_elem_of(append, V, ET, Env, Sigs, IV).
pls_list_ir(remove, [L, I], Env, Sigs, remove(IL, II), list(ET)) :-
    pls_list_of(remove, L, Env, Sigs, IL, ET),
    pls_ir_exact(Env, Sigs, remove, I, int, II).
pls_list_ir(sublist, [L, I, J], Env, Sigs, sublist(IL, II, IJ), list(ET)) :-
    pls_list_of(sublist, L, Env, Sigs, IL, ET),
    pls_ir_exact(Env, Sigs, sublist, I, int, II),
    pls_ir_exact(Env, Sigs, sublist, J, int, IJ).

%% The list a call works on, and its elements' type.
pls_list_of(F, L, Env, Sigs, IL, ET) :-
    pls_ir(L, Env, Sigs, IL, TL),
    (   pls_list_type(TL) -> TL = list(ET)
    ;   plan_said(L, S), pls_ty(TL, TT),
        (   TL == string
        ->  format(atom(M), '`~w\' is a string where ~w takes a list (code(s, i) and substring(s, i, j) read a string)', [S, F])
        ;   format(atom(M), '`~w\' is a ~w where ~w takes a list', [S, TT, F])
        ),
        throw(pls_type(M))
    ).

%% A value put in a list: of the list's element type (an int made a
%% float, a list written out made the element type).
pls_elem_of(F, V, ET, Env, Sigs, IV) :-
    pls_ir(V, Env, Sigs, IV0, TV),
    (   pls_coerce(IV0, TV, ET, IV1) -> IV = IV1
    ;   plan_said(V, S), pls_ty(TV, TT), pls_ty(ET, ETT),
        format(atom(M), '`~w\' is a ~w where ~w puts an element of a list of ~w', [S, TT, F, ETT]),
        throw(pls_type(M))
    ).

%% A name no function of a sheet may have: a call of it is the builtin.
pls_builtin_name(F) :- pls_builtin(F, _).
pls_builtin_name(F) :- pls_text_builtin(F, _, _).
pls_builtin_name(F) :- pls_list_call(F, _).

pls_unary_type(abs, T, T).
pls_unary_type(float, _, float).
pls_unary_type(trunc, _, int).

pls_number_or_say(T, AST) :-
    (   memberchk(T, [int, float]) -> true
    ;   plan_said(AST, S),
        format(atom(M), '`~w\' wants a number, and is given a ~w', [S, T]),
        throw(pls_type(M))
    ).

pls_bool_or_say(T, AST) :-
    (   T == bool -> true
    ;   plan_said(AST, S), pls_ty(T, TT),
        format(atom(M), '`~w\' wants a bool, and is given a ~w', [S, TT]),
        throw(pls_type(M))
    ).

pls_binary_type(Op, TA, TB, AST, T) :-
    (   ( pls_list_type(TA) ; pls_list_type(TB) )
    ->  plan_said(AST, S), pls_ty(TA, TAT), pls_ty(TB, TBT),
        (   memberchk(Op, [add, eq, ne])
        ->  format(atom(M), '`~w\' wants two lists of one type, and is given a ~w and a ~w', [S, TAT, TBT])
        ;   format(atom(M), '`~w\': lists are joined with + and compared with == and != alone, and these are a ~w and a ~w', [S, TAT, TBT])
        ),
        throw(pls_type(M))
    ;   Op == add, ( TA == string ; TB == string )
    ->  (   TA == string, TB == string -> T = string
        ;   plan_said(AST, S),
            format(atom(M), '`~w\' wants two numbers or two strings, and is given a ~w and a ~w (str(n) is the text of an int)', [S, TA, TB]),
            throw(pls_type(M))
        )
    ;   memberchk(Op, [add, sub, mul])
    ->  pls_two_numbers(TA, TB, AST), pls_join(TA, TB, T)
    ;   Op == div
    ->  pls_two_numbers(TA, TB, AST), T = float
    ;   memberchk(Op, [quot, rem])
    ->  (   TA = int, TB = int -> T = int     % an element of [] has no type of its own
        ;   plan_said(AST, S),
            format(atom(M), '`~w\': quot and rem take two ints', [S]), throw(pls_type(M))
        )
    ;   memberchk(Op, [eq, ne])
    ->  (   TA == bool, TB == bool -> true
        ;   TA == string, TB == string -> true
        ;   pls_two_numbers(TA, TB, AST)
        ),
        T = bool
    ;   memberchk(Op, [lt, le, gt, ge])
    ->  (   TA == string, TB == string -> true ; pls_two_numbers(TA, TB, AST) ),
        T = bool
    ;   pls_bool_or_say(TA, AST), pls_bool_or_say(TB, AST), T = bool
    ).

pls_two_numbers(TA, TB, AST) :-
    (   memberchk(TA, [int, float]), memberchk(TB, [int, float]) -> true
    ;   plan_said(AST, S),
        format(atom(M), '`~w\' wants two numbers, and is given a ~w and a ~w', [S, TA, TB]),
        throw(pls_type(M))
    ).

pls_join(int, int, int) :- !.
pls_join(_, _, float).

%% The type of a value that may be `if C then A else B': its branches'
%% join (an int and a float are a float).
pls_value_type(cond(_, A, B), Env, Sigs, T) :- !,
    pls_value_type(A, Env, Sigs, TA),
    pls_value_type(B, Env, Sigs, TB),
    (   pls_type_unify(TA, TB) -> T = TA              % an element of [] has any type
    ;   memberchk(TA, [int, float]), memberchk(TB, [int, float]) -> T = float
    ;   pls_list_type(TA), pls_list_type(TB), pls_join_type(TA, TB, J) -> T = J
    ;   pls_ty(TA, TAT), pls_ty(TB, TBT),
        format(atom(M), 'the two branches of an if are a ~w and a ~w', [TAT, TBT]),
        throw(pls_type(M))
    ).
pls_value_type(AST, Env, Sigs, T) :-
    pls_ir(AST, Env, Sigs, _, T).

%% ---- the templates ------------------------------------------------------------------

plan_program(Name, Sheets, Program, Errors) :-
    pls_chosen_taken(Sheets),
    findall(F-sig(PTs, T), ( member(sheet(F, Ps, T, _, _, _, _), Sheets),
                             findall(PT, member(param(_, PT), Ps), PTs) ), Sigs),
    pls_reset_errors,
    findall(F, member(F-_, Sigs), Names),
    pls_twice(Names, '~w: two sheets have this name; give one sheet for each function'),
    findall(Fn, ( member(S, Sheets), pls_function(S, Sigs, Fn) ), Fns),
    pls_errors(Errors0),
    (   Errors0 == []
    ->  Program = program(Name, Fns),
        program_check(Program, Check),
        (   Check == [] -> Errors = []
        ;   format(atom(M), 'the program the facts make fails the check: ~q', [Check]),
            Errors = [M]
        )
    ;   Errors = Errors0,
        Program = none
    ).

pls_function(sheet(F, Ps, T, Requires, Comp, _, Ranges), Sigs, function(F, Ps, T, Body)) :-
    findall(P-PT, member(param(P, PT), Ps), Env),
    findall(P, member(param(P, _), Ps), Taken1),
    findall(G, member(G-_, Sigs), Fns),
    append(Taken1, Fns, Taken0),
    catch(( (   pls_builtin_name(F)
            ->  format(atom(M1), '`~w\' is the name of a call the formulas have; give the function another name', [F]),
                throw(pls_type(M1))
            ;   true
            ),
            forall(member(P, Taken1),
                   (   memberchk(P, Fns)
                   ->  format(atom(M0), 'parameter `~w\' has a function\'s name', [P]),
                       throw(pls_type(M0))
                   ;   true
                   )),
            pls_requires_ir(Requires, Env, Sigs, Pre0),
            pls_ranges_ir(Ps, Ranges, Pre1),
            pls_comp(Comp, T, Env, Sigs, Taken0, Main)
          -> append([Pre0, Pre1, Main], Body0),
             term_variables(Body0, Open), maplist(=(int), Open),
             R = ok(Body0)
          ;  R = none ),
          pls_type(M), R = error(M)),
    (   R = ok(Body) -> true
    ;   R = error(M) -> pls_error('~w: ~w', [F, M]), fail
    ;   pls_error('~w: the template could not be built (a fault of the rules, not of the sheet)', [F]), fail
    ).

pls_requires_ir([], _, _, []).
pls_requires_ir([require(bad(_), _)|_], _, _, _) :-
    throw(pls_type('a formula above did not read')).
pls_requires_ir([require(F, K)|Rs], Env, Sigs, [if(IC, [raise(K)], [])|Ss]) :-
    pls_slot(F, W, C),
    pls_cond(C, W, Env, Sigs, IC),
    pls_requires_ir(Rs, Env, Sigs, Ss).

%% A RANGE IS KEPT (since 2.5.0): after the sheet's own refusals, an
%% argument below its parameter's min or above its max raises
%% out_of_range. The edges are run inside the ranges alone, so an input
%% outside them is one nothing checked, and the program refuses it rather
%% than answer it: a computation that counts up through a max the model
%% gave would answer wrong past it. A string's range is its length's.
pls_ranges_ir(Ps, Ranges, Stmts) :-
    findall(if(binary(Op, X, Lit), [raise(out_of_range)], []),
            ( member(param(P, T), Ps),
              memberchk(P-range(Lo, Hi), Ranges),
              ( Op = lt, B = Lo ; Op = gt, B = Hi ),
              number(B),
              pls_bound_literal(T, P, B, X, Lit) ),
            Stmts).

pls_bound_literal(int, P, B, var(P), int(B)).
pls_bound_literal(float, P, B, var(P), float(B)).
pls_bound_literal(string, P, B, unary(len, var(P)), int(B)).
pls_bound_literal(list(_), P, B, unary(len, var(P)), int(B)).

%% A condition: a formula of type bool. An if in it that gives a number
%% is lifted out (pls_lift/2); one that gives a bool is said in place
%% (pls_ir/5).
pls_cond(C, W, Env, Sigs, IC) :-
    catch(( pls_lift(C, C1),
            pls_value_type(C1, Env, Sigs, T),
            (   T == bool
            ->  pls_ir(C1, Env, Sigs, IC, _)
            ;   plan_said(C, S), pls_ty(T, TT),
                format(atom(M00), '`~w\' is a ~w, and a condition must be a bool', [S, TT]),
                pls_type_localize(C, M00, M0),
                throw(pls_type(M0))
            ) ),
          pls_type(M), ( format(atom(M2), '~w: ~w', [W, M]), throw(pls_type(M2)) )).

%% A BRACKETED IF (since 2.5.0). The IR has no conditional expression,
%% so an if ... then ... else ... inside a formula is said in other words:
%%   - one whose branches are bools, in place, by pls_ir/5: (C and A) or
%%     (not C and B), C read twice where it holds and A does not (the
%%     formula language has no effect, so the second reading gives what
%%     the first gave);
%%   - any if of a value or a condition, lifted to its top by pls_lift/2:
%%     E[if C then A else B] is if C then E[A] else E[B], so C is decided
%%     before the rest of E, and E is written once for each branch; at the
%%     top of a value it is an if statement, at the top of a condition the
%%     first form. The first if in the order a formula is read is lifted
%%     first.
%% An if in the right side of `and' or `or' is not lifted (it would be
%% decided where the formula does not look), nor one in a range's end:
%% there an if that gives a number is refused. Each if that is lifted so
%% doubles what stands around it, so a condition holds eight at most. A value
%% holds any number (3.2.0: a right definition of eight cases, two with an if
%% of their own, was refused, and a list of fifteen elements, nine of them
%% ifs): its cases are statements as they are, and of more than eight ifs
%% within one end of them each is a variable of its own, in the order they
%% are read, before the rest (pls_value_ends/7).
pls_lift(F0, F) :-
    pls_count_ifs(F0, 0, N),
    (   N =< 8 -> true
    ;   plan_said(F0, S),
        format(atom(M), '`~w\': a condition may hold eight if ... then ... else ... at most', [S]),
        throw(pls_type(M))
    ),
    pls_lift_(F0, F).

%% a branch that was lifted with the formula around it holds more ifs than the
%% text had: it is not counted again
pls_lift_branch(A0, A) :- ( pls_lifted(A0) -> A = A0 ; pls_lift(A0, A) ).
pls_lifted(cond(_, A, B)) :- !, pls_lifted(A), pls_lifted(B).
pls_lifted(F) :- \+ pls_hole(F, _, _, _).

pls_lift_(cond(C, A0, B0), cond(C, A, B)) :- !,
    pls_lift_(A0, A),
    pls_lift_(B0, B).
pls_lift_(F0, F) :-
    (   pls_hole(F0, H, Ctx, cond(C, A0, B0))
    ->  copy_term(H-Ctx, HA-EA), HA = A0,
        copy_term(H-Ctx, HB-EB), HB = B0,
        pls_lift_(EA, A),
        pls_lift_(EB, B),
        F = cond(C, A, B)
    ;   F = F0
    ).

%% pls_hole(+F, -H, -Ctx, -Cond): Cond is the first if of F that may be
%% lifted, and Ctx is F with the variable H in its place.
pls_hole(cond(C, A, B), H, H, cond(C, A, B)) :- !.
pls_hole(bin(Op, A, B), H, Ctx, Cd) :- !,
    (   pls_hole(A, H, CA, Cd)
    ->  Ctx = bin(Op, CA, B)
    ;   \+ memberchk(Op, [and, or]),
        pls_hole(B, H, CB, Cd),
        Ctx = bin(Op, A, CB)
    ).
pls_hole(un(Op, A), H, un(Op, CA), Cd) :- !,
    pls_hole(A, H, CA, Cd).
pls_hole(call(F, As), H, call(F, CAs), Cd) :- !,
    pls_hole_args(As, H, CAs, Cd).
pls_hole(lst(Items), H, lst(CIs), Cd) :-
    pls_hole_args(Items, H, CIs, Cd).

%% THE ERRORS COME IN THE ORDER OF THE FORMULA. pls_part(+F, -H, -Ctx, -Part) is
%% the first part of F to take out (pls_out/7): an if, or an operand before one
%% that is more than a name or a literal. Such an operand gets a variable too,
%% for it is evaluated before the if, and may raise: `1 quot n + (if n == 0
%% then code(s, 5) else 1) + ...' raises zero_division for n = 0, with nine ifs
%% as with eight. (With eight and fewer a condition that raises itself is still
%% asked before the operand on its left: NOTDONE.md.)
pls_part(cond(C, A, B), H, H, cond(C, A, B)) :- !.
pls_part(bin(Op, A, B), H, Ctx, P) :- !,
    (   pls_part(A, H, CA, P) -> Ctx = bin(Op, CA, B)
    ;   \+ memberchk(Op, [and, or]), pls_part_args([A, B], H, [CA, CB], P), Ctx = bin(Op, CA, CB)
    ).
pls_part(un(Op, A), H, un(Op, CA), P) :- !, pls_part(A, H, CA, P).
pls_part(call(F, As), H, call(F, CAs), P) :- !, pls_part_args(As, H, CAs, P).
pls_part(lst(Is), H, lst(CIs), P) :- pls_part_args(Is, H, CIs, P).

pls_part_args([A|As], H, [CA|As], P) :- pls_part(A, H, CA, P), !.
pls_part_args([A|As], H, [CA|CAs], P) :-
    \+ \+ ( member(X, As), pls_hole(X, _, _, _) ),
    (   pls_plain(A) -> CA = A, pls_part_args(As, H, CAs, P) ; CA = H, CAs = As, P = A ).

pls_plain(name(_)).
pls_plain(num(_, _)).
pls_plain(bool(_)).
pls_plain(str(_)).
pls_plain(lst(Is)) :- \+ ( member(I, Is), \+ pls_plain(I) ).

pls_hole_args([A|As], H, [CA|As], Cd) :-
    pls_hole(A, H, CA, Cd), !.
pls_hole_args([A|As], H, [A|CAs], Cd) :-
    pls_hole_args(As, H, CAs, Cd).

pls_count_ifs(cond(C, A, B), N0, N) :- !,
    N1 is N0 + 1,
    pls_count_ifs(C, N1, N2),
    pls_count_ifs(A, N2, N3),
    pls_count_ifs(B, N3, N).
pls_count_ifs(bin(_, A, B), N0, N) :- !,
    pls_count_ifs(A, N0, N1),
    pls_count_ifs(B, N1, N).
pls_count_ifs(un(_, A), N0, N) :- !,
    pls_count_ifs(A, N0, N).
pls_count_ifs(call(_, As), N0, N) :- !,
    foldl(pls_count_ifs, As, N0, N).
pls_count_ifs(lst(Items), N0, N) :- !,
    foldl(pls_count_ifs, Items, N0, N).
pls_count_ifs(_, N, N).


%% A number of a range: an int formula.
pls_int(F, W, Env, Sigs, IE) :-
    catch(pls_ir(F, Env, Sigs, IE, T),
          pls_type(M), ( format(atom(M2), '~w: ~w', [W, M]), throw(pls_type(M2)) )),
    (   T == int -> true
    ;   plan_said(F, S),
        format(atom(M0), '~w: `~w\' is a ~w, and a range\'s end must be an int', [W, S, T]),
        pls_type_localize(F, M0, M),
        throw(pls_type(M))
    ).

pls_slot(f(W, AST), W, AST) :- !,
    nb_setval('$pls_source', none).
pls_slot(f(W, AST, Src), W, AST) :- !,
    nb_setval('$pls_source', Src).
pls_slot(bad(W), _, _) :-
    format(atom(M), '~w did not read', [W]),
    throw(pls_type(M)).

%% The value a slot gives to Target -- return, or assign(Var) -- as
%% statements, its type made Want: an if ... then ... else ... is an if
%% statement, each branch the same again.
pls_value(F, _, Env, Sigs, Target, Want, Stmts) :-
    pls_slot(F, W, AST0), nb_setval('$pls_chosen', []),
    catch(pls_value_ends(AST0, W, Env, Sigs, Target, Want, Stmts),
          pls_type(M0),
          ( pls_chosen_said(M0, M),
            ( sub_atom(M, 0, _, _, W) -> throw(pls_type(M))
            ; format(atom(M2), '~w: ~w', [W, M]), throw(pls_type(M2)) ) )).

%% A fault that names a variable of pls_out/7 says which part of the formula
%% it is: nobody wrote that name.
pls_chosen_said(M0, M) :-
    nb_getval('$pls_chosen', Cs),
    findall(S, ( member(V-PT, Cs), pls_names_it(M0, V), format(atom(S), '~w is `~w\'', [V, PT]) ), Ss),
    ( Ss == [] -> M = M0 ; atomic_list_concat(Ss, ', ', ST), format(atom(M), '~w (~w)', [M0, ST]) ).

pls_names_it(T, V) :-
    sub_atom(T, _, _, A, V), ( A =:= 0 -> true ; sub_atom(T, _, A, 0, R), sub_atom(R, 0, 1, _, C), char_code(C, X), \+ code_type(X, csym) ), !.

%% the cases as they are, and what stands at the end of each branch: with
%% eight ifs in it or fewer these are lifted, with more each is a variable
%% that the statements before give its value
pls_value_ends(cond(C, A, B), W, Env, Sigs, Target, Want, [if(IC, SA, SB)]) :- !,
    pls_cond(C, W, Env, Sigs, IC),
    pls_value_ends(A, W, Env, Sigs, Target, Want, SA),
    pls_value_ends(B, W, Env, Sigs, Target, Want, SB).
pls_value_ends(F, W, Env, Sigs, Target, Want, Stmts) :-
    pls_out(F, W, Env, Sigs, Env1, F1, S0),
    pls_lift_(F1, AST),
    pls_value_ast(AST, W, Env1, Sigs, Target, Want, S1),
    append(S0, S1, Stmts).

pls_out(F0, W, Env0, Sigs, Env, F, Stmts) :-
    pls_count_ifs(F0, 0, N),
    (   N > 8 -> pls_out_(F0, W, Env0, Sigs, Env, F, Stmts) ; Env = Env0, F = F0, Stmts = [] ).

pls_out_(F0, W, Env0, Sigs, Env, F, Stmts) :-
    (   pls_part(F0, H, Ctx, If)
    ->  pls_type_ends(If, W, Env0, Sigs, T),
        pls_if_name(T, Env0, V),
        plan_said(If, IfT), nb_getval('$pls_chosen', Cs), ( memberchk(V-IfT, Cs) -> true ; nb_setval('$pls_chosen', [V-IfT|Cs]) ),
        pls_value_ends(If, W, Env0, Sigs, assign(V), T, S1),
        H = name(V),
        ( memberchk(V-_, Env0) -> Env1 = Env0 ; Env1 = [V-T|Env0] ),
        pls_out_(Ctx, W, Env1, Sigs, Env, F, S2),
        append(S1, S2, Stmts)
    ;   Env = Env0, F = F0, Stmts = []
    ).

%% `chosen_int', `chosen_list_int' ...: a name of no variable that stands
%% there, `_2', `_3' ... after it for the next of the same formula. A name of
%% the sheets that begins so (a state that comes later) is taken too
%% ('$pls_chosen_taken', plan_program/4).
pls_if_name(T0, Env, V) :-
    copy_term(T0, T), term_variables(T, Vs), maplist(=(any), Vs),
    term_to_atom(T, A0), atom_codes(A0, Cs),
    findall(C, ( member(C0, Cs), ( C0 =:= 0'( -> C = 0'_ ; code_type(C0, alpha), C = C0 ) ), Ds), atom_codes(A, Ds),
    ( nb_current('$pls_chosen_taken', Taken) -> true ; Taken = [] ),
    atom_concat(chosen_, A, Base), findall(N, ( member(N-_, Env) ; member(N, Taken) ), Ns), pls_fresh(Base, Ns, V).

pls_chosen_taken(Sheets) :-
    findall(A, pls_chosen_atom(Sheets, A), As0), sort(As0, As), nb_setval('$pls_chosen_taken', As).
pls_chosen_atom(T, T) :- atom(T), sub_atom(T, 0, _, _, chosen_).
pls_chosen_atom(T, A) :- compound(T), T =.. [_|Xs], member(X, Xs), pls_chosen_atom(X, A).

%% the type of a formula whose ends may hold many ifs
pls_type_ends(F0, W, Env, Sigs, T) :-
    pls_flat(F0, W, Env, Sigs, Env1, F1),
    pls_lift_(F1, AST),
    pls_value_type(AST, Env1, Sigs, T).

pls_flat(cond(C, A0, B0), W, Env0, Sigs, Env, cond(C, A, B)) :- !,
    pls_flat(A0, W, Env0, Sigs, Env1, A),
    pls_flat(B0, W, Env1, Sigs, Env, B).
pls_flat(F0, W, Env0, Sigs, Env, F) :-
    pls_count_ifs(F0, 0, N),
    (   N > 8 -> pls_flat_(F0, W, Env0, Sigs, Env, F) ; Env = Env0, F = F0 ).

%% pls_out_/7's variables and their types, and no statements
pls_flat_(F0, W, Env0, Sigs, Env, F) :-
    (   pls_part(F0, H, Ctx, If)
    ->  pls_type_ends(If, W, Env0, Sigs, T),
        pls_if_name(T, Env0, V),
        H = name(V),
        pls_flat_(Ctx, W, [V-T|Env0], Sigs, Env, F)
    ;   Env = Env0, F = F0
    ).

pls_value_ast(cond(C, A, B), W, Env, Sigs, Target, Want, [if(IC, SA, SB)]) :- !,
    pls_cond(C, W, Env, Sigs, IC),
    pls_value_ast(A, W, Env, Sigs, Target, Want, SA),
    pls_value_ast(B, W, Env, Sigs, Target, Want, SB).
pls_value_ast(AST, W, Env, Sigs, Target, Want, [S]) :-
    pls_ir(AST, Env, Sigs, IE, T),
    pls_fit(T, Want, IE, IE1, AST, W),
    (   Target == return -> S = return(IE1) ; Target = assign(V), S = assign(V, IE1) ).

pls_fit(T, Want, E, E1, _, _) :- pls_coerce(E, T, Want, E1), !.
pls_fit(T, Want, _, _, AST, W) :-
    plan_said(AST, S), pls_ty(T, TT), pls_ty(Want, WT),
    format(atom(M0), '~w: `~w\' is a ~w where a ~w is wanted', [W, S, TT, WT]),
    pls_type_localize(AST, M0, M),
    throw(pls_type(M)).

%% The type a value slot gives.
pls_slot_type(F, _, Env, Sigs, T) :-
    pls_slot(F, W, AST0),
    catch(pls_type_ends(AST0, W, Env, Sigs, T),
          pls_type(M), ( format(atom(M2), '~w: ~w', [W, M]), throw(pls_type(M2)) )).

%% A name of the template's own, not one the function has: Base, else
%% Base_2, Base_3, ...
pls_fresh(Base, Taken, N) :- pls_fresh(Base, 1, Taken, N).
pls_fresh(Base, K, Taken, N) :-
    (   K =:= 1 -> N0 = Base ; format(atom(N0), '~w_~d', [Base, K]) ),
    (   memberchk(N0, Taken) -> K1 is K + 1, pls_fresh(Base, K1, Taken, N) ; N = N0 ).

%% The loop's variable: a new name, an int.
pls_loop_var(Var, Taken, Kind) :-
    (   memberchk(Var, Taken)
    ->  format(atom(M), '~w (var): `~w\' is the name of a parameter, of a function or of a variable of another case; the loop\'s variable must be a new name', [Kind, Var]),
        throw(pls_type(M))
    ;   Var == invalid
    ->  throw(pls_type('the loop\'s variable is no name'))
    ;   true
    ).

%% The result's type and the value's: an int to a float result is made a
%% float, anything else must be the same.
pls_result_fits(VT, T, Kind) :-
    (   ( VT == T ; VT == int, T == float ) -> true
    ;   pls_list_type(VT), pls_list_type(T), pls_join_type(VT, T, J), J == T -> true
    ;   pls_ty(VT, VTT), pls_ty(T, TT),
        format(atom(M), '~w gives a ~w, and the result is a ~w', [Kind, VTT, TT]),
        throw(pls_type(M))
    ).

pls_comp(none, _, _, _, _, _) :- !,
    throw(pls_type('no computation')).
pls_comp(formula(V), T, Env, Sigs, _, Stmts) :-
    pls_value(V, 'formula (value)', Env, Sigs, return, T, Stmts).
pls_comp(fold(Var, From, To, Start, Op, Term), T, Env, Sigs, Taken, Stmts) :-
    pls_loop_var(Var, Taken, fold),
    pls_slot(From, WF, AF), pls_int(AF, WF, Env, Sigs, IFrom),
    pls_slot(To, WT, AT), pls_int(AT, WT, Env, Sigs, ITo),
    LEnv = [Var-int|Env],
    pls_slot_type(Start, 'fold (start)', Env, Sigs, TS),
    pls_slot_type(Term, 'fold (term)', LEnv, Sigs, TT),
    (   TS == string, TT == string
    ->  (   Op == mul -> throw(pls_type('fold: op mul takes numbers; add, max and min take two strings too')) ; true ),
        AccT = string
    ;   pls_list_type(TS), pls_list_type(TT)
    ->  (   Op == add -> true
        ;   throw(pls_type('fold: with lists, op is add alone: the start, then each term put after the value'))
        ),
        (   pls_list_type(T) -> AccT = T
        ;   pls_join_type(TS, TT, AccT) -> true
        ;   pls_ty(TS, TST), pls_ty(TT, TTT),
            format(atom(M), 'fold: start and term must be two lists of one type; they are a ~w and a ~w', [TST, TTT]),
            throw(pls_type(M))
        )
    ;   pls_two_numbers_said(TS, TT, fold),
        (   T == float -> AccT = float ; pls_join(TS, TT, AccT) )
    ),
    pls_result_fits(AccT, T, fold),
    (   AccT == string, Op == add -> Base = text
    ;   pls_list_type(AccT) -> Base = items
    ;   pls_acc_base(Op, Base)
    ),
    pls_fresh(Base, [Var|Taken], Acc),
    pls_value(Start, 'fold (start)', Env, Sigs, assign(Acc), AccT, SStart),
    (   memberchk(Op, [add, mul])
    ->  pls_value(Term, 'fold (term)', LEnv, Sigs, assign(Tm), AccT, STerm0),
        (   STerm0 = [assign(Tm, TE)]
        ->  STerm = [], TermE = TE
        ;   pls_fresh(term, [Var, Acc|Taken], Tm), STerm = STerm0, TermE = var(Tm)
        ),
        (   ( AccT == string ; pls_list_type(AccT) ) -> Op1 = concat ; Op1 = Op ),
        Step = [assign(Acc, binary(Op1, var(Acc), TermE))]
    ;   pls_fresh(term, [Var, Acc|Taken], Tm),
        pls_value(Term, 'fold (term)', LEnv, Sigs, assign(Tm), AccT, STerm),
        ( Op == max -> Cmp = gt ; Cmp = lt ),
        Step = [if(binary(Cmp, var(Tm), var(Acc)), [assign(Acc, var(Tm))], [])]
    ),
    append([STerm, Step, [assign(Var, binary(add, var(Var), int(1)))]], Body),
    append(SStart, [assign(Var, IFrom),
                    while(binary(le, var(Var), ITo), Body),
                    return(var(Acc))], Stmts).
pls_comp(count(Var, From, To, Where), T, Env, Sigs, Taken, Stmts) :-
    pls_loop_var(Var, Taken, count),
    pls_result_fits(int, T, count),
    pls_range(From, To, Env, Sigs, IFrom, ITo),
    pls_slot(Where, WW, AW),
    pls_cond(AW, WW, [Var-int|Env], Sigs, IW),
    pls_fresh(count, [Var|Taken], C),
    Stmts = [assign(C, int(0)),
             assign(Var, IFrom),
             while(binary(le, var(Var), ITo),
                   [if(IW, [assign(C, binary(add, var(C), int(1)))], []),
                    assign(Var, binary(add, var(Var), int(1)))]),
             return(var(C))].
pls_comp(first(Var, From, To, Where, Otherwise), T, Env, Sigs, Taken, Stmts) :-
    pls_loop_var(Var, Taken, first),
    pls_result_fits(int, T, first),
    pls_range(From, To, Env, Sigs, IFrom, ITo),
    pls_slot(Where, WW, AW),
    pls_cond(AW, WW, [Var-int|Env], Sigs, IW),
    (   Otherwise = raise(K)
    ->  SOther = [raise(K)]
    ;   pls_value(Otherwise, 'first (otherwise)', Env, Sigs, return, T, SOther)
    ),
    append([assign(Var, IFrom),
            while(binary(le, var(Var), ITo),
                  [if(IW, [return(var(Var))], []),
                   assign(Var, binary(add, var(Var), int(1)))])], SOther, Stmts).
pls_comp(all(Var, From, To, Where), T, Env, Sigs, Taken, Stmts) :-
    pls_quantifier(all, Var, From, To, Where, T, Env, Sigs, Taken, Stmts).
pls_comp(any(Var, From, To, Where), T, Env, Sigs, Taken, Stmts) :-
    pls_quantifier(any, Var, From, To, Where, T, Env, Sigs, Taken, Stmts).
pls_comp(cases(Cases, Otherwise), T, Env, Sigs, Taken, Stmts) :-
    pls_cases_ir(Cases, Otherwise, T, Env, Sigs, Taken, [], Stmts).
pls_comp(iterate(States, While, Updates, Result), T, Env, Sigs, Taken, Stmts) :-
    forall(member(state(N, _), States),
           (   memberchk(N, Taken), \+ memberchk(N-_, Env)
           ->  (   memberchk(N-_, Sigs) -> Has = 'a function\'s name'
               ;   Has = 'the name of a variable of another case; give it a name of its own'
               ),
               format(atom(M), 'iterate: state `~w\' has ~w', [N, Has]),
               throw(pls_type(M))
           ;   true
           )),
    pls_states(States, Env, Sigs, SEnv, SStart),
    pls_update_types(Updates, SEnv, Sigs),
    pls_slot(While, WW, AW),
    pls_cond(AW, WW, SEnv, Sigs, IW),
    pls_updates(Updates, States, SEnv, Sigs, Taken, SUpd),
    pls_slot_type(Result, 'iterate (result)', SEnv, Sigs, RT),
    pls_result_fits(RT, T, iterate),
    pls_value(Result, 'iterate (result)', SEnv, Sigs, return, T, SRes),
    append([SStart, [while(IW, SUpd)], SRes], Stmts).

%% Each case an if whose branch is its computation's template, every
%% branch ending in a return; the otherwise's template after them. A
%% name a branch makes (an accumulator, a state) is taken for the
%% branches after it, so one name has one type in the function; a loop's
%% variable, an int in every branch, may be the same.
pls_cases_ir([], Otherwise, T, Env, Sigs, Taken, _, Stmts) :-
    pls_comp(Otherwise, T, Env, Sigs, Taken, Stmts).
pls_cases_ir([case(W, C)|Cs], Otherwise, T, Env, Sigs, Taken, Loops0, [if(IW, S, [])|Stmts]) :-
    pls_slot(W, WW, AW),
    pls_cond(AW, WW, Env, Sigs, IW),
    pls_comp(C, T, Env, Sigs, Taken, S),
    (   pls_comp_var(C, V) -> Loops = [V|Loops0] ; Loops = Loops0 ),
    pls_stmts_assigned(S, As),
    findall(A, ( member(A, As), \+ memberchk(A, Loops), \+ memberchk(A, Taken) ), New),
    append(Taken, New, Taken1),
    pls_cases_ir(Cs, Otherwise, T, Env, Sigs, Taken1, Loops, Stmts).

pls_comp_var(fold(V, _, _, _, _, _), V).
pls_comp_var(count(V, _, _, _), V).
pls_comp_var(first(V, _, _, _, _), V).
pls_comp_var(all(V, _, _, _), V).
pls_comp_var(any(V, _, _, _), V).

pls_stmts_assigned(Ss, As) :-
    findall(A, ( member(S, Ss), pls_stmt_assigned(S, A) ), As0),
    sort(As0, As).

pls_stmt_assigned(assign(A, _), A).
pls_stmt_assigned(if(_, Th, El), A) :-
    ( member(S, Th) ; member(S, El) ), pls_stmt_assigned(S, A).
pls_stmt_assigned(while(_, B), A) :-
    member(S, B), pls_stmt_assigned(S, A).

pls_quantifier(Kind, Var, From, To, Where, T, Env, Sigs, Taken, Stmts) :-
    pls_loop_var(Var, Taken, Kind),
    pls_result_fits(bool, T, Kind),
    pls_range(From, To, Env, Sigs, IFrom, ITo),
    pls_slot(Where, WW, AW),
    pls_cond(AW, WW, [Var-int|Env], Sigs, IW),
    (   Kind == all
    ->  Test = unary(not, IW), Found = bool(false), None = bool(true)
    ;   Test = IW, Found = bool(true), None = bool(false)
    ),
    Stmts = [assign(Var, IFrom),
             while(binary(le, var(Var), ITo),
                   [if(Test, [return(Found)], []),
                    assign(Var, binary(add, var(Var), int(1)))]),
             return(None)].

pls_range(From, To, Env, Sigs, IFrom, ITo) :-
    pls_slot(From, WF, AF), pls_int(AF, WF, Env, Sigs, IFrom),
    pls_slot(To, WT, AT), pls_int(AT, WT, Env, Sigs, ITo).

pls_two_numbers_said(TA, TB, Kind) :-
    (   memberchk(TA, [int, float]), memberchk(TB, [int, float]) -> true
    ;   pls_ty(TA, TAT), pls_ty(TB, TBT),
        format(atom(M), '~w: start and term must be two numbers, two strings or two lists; they are a ~w and a ~w', [Kind, TAT, TBT]),
        throw(pls_type(M))
    ).

pls_acc_base(add, total).
pls_acc_base(mul, product).
pls_acc_base(max, best).
pls_acc_base(min, best).

%% Each state's start, in order: a state that is a parameter keeps the
%% parameter's type; a new one takes its start's.
pls_states([], Env, _, Env, []).
pls_states([state(N, F)|Ss], Env0, Sigs, Env, Stmts) :-
    format(atom(W), 'iterate state ~w (start)', [N]),
    (   memberchk(N-T, Env0)
    ->  Env1 = Env0
    ;   pls_slot_type(F, W, Env0, Sigs, T),
        Env1 = [N-T|Env0]
    ),
    pls_value(F, W, Env0, Sigs, assign(N), T, S1),
    pls_states(Ss, Env1, Sigs, Env, S2),
    append(S1, S2, Stmts).

%% The updates, all from the old values: one alone is assigned as it is;
%% several go through a new name each first (next_a), then each state.
pls_updates(Updates, States, Env, Sigs, Taken, Stmts) :-
    forall(member(N-_, Updates),
           (   memberchk(state(N, _), States) -> true
           ;   format(atom(M), 'iterate: update names `~w\', which is no state', [N]),
               throw(pls_type(M))
           )),
    (   Updates == []
    ->  throw(pls_type('iterate: no update, so the loop would never end'))
    ;   Updates = [N-F]
    ->  memberchk(N-T, Env),
        format(atom(W), 'iterate update ~w', [N]),
        pls_value(F, W, Env, Sigs, assign(N), T, Stmts)
    ;   findall(N, member(state(N, _), States), SNs),
        append([Taken, SNs], Taken1),
        pls_next_names(Updates, Taken1, Nexts),
        pls_update_stmts(Updates, Nexts, Env, Sigs, S1),
        findall(assign(N, var(X)), member(N-X, Nexts), S2),
        append(S1, S2, Stmts)
    ).

%% Each update to its new name, in order (not in a findall/3: the types
%% an update shows are kept).
pls_update_stmts([], _, _, _, []).
pls_update_stmts([N-F|Us], Nexts, Env, Sigs, Stmts) :-
    memberchk(N-X, Nexts), memberchk(N-T, Env),
    format(atom(W), 'iterate update ~w', [N]),
    pls_value(F, W, Env, Sigs, assign(X), T, S1),
    pls_update_stmts(Us, Nexts, Env, Sigs, S2),
    append(S1, S2, Stmts).

%% A state that starts as [] takes its elements' type from what an update
%% puts in it, read before the loop's condition is. Where the whole update has no
%% type yet, each end of its ifs is asked by itself (3.2.0): in `if ... then set(r,
%% len(r) - 1, [r[len(r) - 1][0], x]) else r + [iv[i]]' the first end reads an element
%% of a list whose type only the second one shows.
pls_update_types([], _, _).
pls_update_types([N-F|Us], Env, Sigs) :-
    (   memberchk(N-T, Env), pls_list_type(T)
    ->  (   catch(pls_slot_type(F, update, Env, Sigs, TU), pls_type(_), fail)
        ->  ( pls_list_type(TU) -> ignore(pls_type_unify(TU, T)) ; true )
        ;   catch(pls_slot(F, W, AST), pls_type(_), fail)
        ->  pls_update_ends(AST, W, Env, Sigs, T)
        ;   true
        )
    ;   true
    ),
    pls_update_types(Us, Env, Sigs).

pls_update_ends(cond(_, A, B), W, Env, Sigs, T) :- !,
    pls_update_ends(A, W, Env, Sigs, T), pls_update_ends(B, W, Env, Sigs, T).
pls_update_ends(F, W, Env, Sigs, T) :-
    ( catch(pls_type_ends(F, W, Env, Sigs, TU), pls_type(_), fail), pls_list_type(TU) -> ignore(pls_type_unify(TU, T)) ; true ).

pls_next_names([], _, []).
pls_next_names([N-_|Us], Taken, [N-X|Xs]) :-
    atom_concat(next_, N, Base),
    pls_fresh(Base, Taken, X),
    pls_next_names(Us, [X|Taken], Xs).

%% ---- the examples ---------------------------------------------------------------------
%%
%% Each example run by the reference: mismatch(F, Args, Said, Got, Blame)
%% where the outcome the model said is not the one its formulas give
%% (pls_same/2).

plan_examples(Program, Sheets, Mismatches) :-
    findall(mismatch(F, Args, Said, Got, Blame),
            ( member(sheet(F, Ps, _, Rq, Comp, Exs, Ranges), Sheets),
              pls_wrong_examples(Exs, Program, F, 1000000, Ws),
              member(wrong(Args, Said, Got), Ws),
              pls_blame(Sheets, Said, Got, Ps, Ranges, Rq, Args, Comp, Blame) ),
            Mismatches).

%% A function's examples with another outcome. After the first one that has no
%% answer within a million steps the others get 20 000 steps each: a loop that
%% does not end takes some ten seconds of each, and has one fault to say.
pls_wrong_examples([], _, _, _, []).
pls_wrong_examples([example(Args, Said)|Exs], Program, F, Steps, Ws) :-
    ( program_call(Program, F, Args, [steps(Steps)], Got) -> true ; Got = failed ),
    (   ( pls_same(Said, Got) ; Got == limit, Steps < 1000000 )
    ->  Ws = Ws1
    ;   Ws = [wrong(Args, Said, Got)|Ws1]
    ),
    ( Got == limit -> Steps1 = 20000 ; Steps1 = Steps ),
    pls_wrong_examples(Exs, Program, F, Steps1, Ws1).

%% What a mismatch's note names: missing(K) where the example says an error
%% that nothing in the sheets raises; range where an argument is outside its
%% own parameter's range; refusal(Ws, Comp) where a `requires' rule of the
%% sheet has the error's name, the one it gave or the one the example says;
%% called(Comp) where a function that the formulas call refused its
%% argument; else the computation.
pls_blame(Sheets, Said, Got, Ps, Ranges, Rq, Args, Comp, Blame) :-
    (   Said = raised(K), \+ pls_raises(Sheets, K)
    ->  Blame = missing(K)
    ;   Got == raised(out_of_range), pls_args_outside(Ps, Ranges, Args)
    ->  Blame = range
    ;   findall(W, ( member(raised(K1), [Said, Got]), member(require(W, K1), Rq) ), Ws0),
        sort(Ws0, Ws), Ws \== []
    ->  Blame = refusal(Ws, Comp)
    ;   Got == raised(out_of_range)
    ->  Blame = called(Comp)
    ;   Blame = Comp
    ).

%% An error that the sheets can raise: one of the IR's own, a refusal's, or
%% a `first' with otherwise_raise.
pls_raises(Sheets, K) :-
    (   memberchk(K, [int_overflow, float_overflow, zero_division, index_error, invalid_code, not_a_number, out_of_range])
    ;   member(sheet(_, _, _, Rq, Comp, _, _), Sheets),
        ( memberchk(require(_, K), Rq) ; pls_comp_raises(Comp, K) )
    ), !.

pls_comp_raises(first(_, _, _, _, raise(K)), K).
pls_comp_raises(cases(Cs, O), K) :-
    ( member(case(_, C), Cs) ; C = O ), pls_comp_raises(C, K).

pls_args_outside(Ps, Ranges, Args) :-
    nth1(I, Ps, param(P, _)), nth1(I, Args, A),
    memberchk(P-range(Lo, Hi), Ranges),
    (   number(A) -> N = A ; string(A) -> string_length(A, N) ; is_list(A), length(A, N) ),
    \+ pls_in(N, Lo, Hi), !.

%% pls_same(+Said, +Got): the outcome of an example, and the one that the
%% formulas give.
pls_same(raised(K), raised(K)).
pls_same(value(A), value(B)) :-
    pls_same_value(A, B).

pls_same_value(A, B) :- A == B, !.
pls_same_value(A, B) :-
    number(A), number(B), !,
    ( float(A) -> true ; float(B) ),
    catch(pls_floats_near(A, B), error(evaluation_error(_), _), fail).
pls_same_value(A, B) :-
    is_list(A), is_list(B),
    maplist(pls_same_value, A, B).

%% A float is the same within a millionth of its size (a model says
%% 33.333333 of a third of 100), and one under 1 within a millionth, as a
%% model rounds it to six places (0.033333 of a thirtieth), but never where
%% they differ by more than a hundredth of their size: 1.0e-9 is not 1.0e-6.
%% Where the example says 0 a rounding error is 0; where it says any other
%% value, 0 is not it.
pls_floats_near(A, B) :-
    D is abs(A - B), M is max(abs(A), abs(B)),
    (   A =:= 0
    ->  D =< 1.0e-9
    ;   D =< 1.0e-6 * max(1.0, M), D =< 0.01 * M
    ).

%% plan_mismatch_said(+Mismatch, -Text): a sentence for the model. A
%% formula computation's mismatch names its failing root formula node and
%% source span, because that node is the one whose value is the outcome.
plan_mismatch_said(mismatch(F, Args, Said, Got), Text) :- !,
    plan_mismatch_said(mismatch(F, Args, Said, Got, none), Text).
plan_mismatch_said(mismatch(F, Args, Said, Got, Comp), Text) :-
    Call =.. [F|Args],
    pls_outcome_said(Said, S),
    pls_outcome_said(Got, G),
    format(atom(Base), 'example ~q: the example says ~w, and the sheet\'s formulas give ~w',
           [Call, S, G]),
    (   pls_mismatch_formula_note(Comp, Got, Note)
    ->  format(atom(Text), '~w~w', [Base, Note])
    ;   Text = Base
    ).

pls_mismatch_formula_note(refusal(Ws, _), _, Note) :- !,
    findall(Part, ( member(f(Where, AST, Src), Ws), pls_span_note(Src, AST, SpanNote),
                    format(atom(Part), '~w ~w', [Where, SpanNote]) ), Parts),
    atomic_list_concat(Parts, '; ', PT),
    format(atom(Note), ' [the refusal with this error\'s name: ~w; the computation\'s formulas come after it]', [PT]).
pls_mismatch_formula_note(range, _, Note) :- !,
    Note = ' [range mismatch: the example arguments are outside a declared parameter RANGE (for a list/string RANGE is its length); fix the RANGE lines, or the example fact if its arguments break a task input condition. The formulas were not reached.]'.
pls_mismatch_formula_note(missing(K), _, Note) :- !,
    format(atom(Note), ' [no refusal of these sheets raises ~w: add the rule that raises it (in requires, or as the line REFUSES: it raises ~w when CONDITION.), or correct the example; the formulas are not at fault here]', [K, K]).
pls_mismatch_formula_note(called(Comp), Got, Note) :- !,
    ( pls_mismatch_formula_note(Comp, Got, N0) -> true ; N0 = '' ),
    format(atom(Note), ' [a function that the formulas call refused its argument, which is outside that function\'s own ranges: correct the argument, or give that function the range the task allows]~w', [N0]).
pls_mismatch_formula_note(formula(f(Where, AST, Src)), _, Note) :- !,
    pls_span_note(Src, AST, SpanNote),
    format(atom(Note), ' [failing formula node in ~w: ~w]', [Where, SpanNote]).
pls_mismatch_formula_note(Comp, Got, Note) :-
    pls_comp_slots(Comp, Slots),
    Slots \== [],
    findall(Part,
            ( member(slot(W, AST, Src), Slots),
              pls_span_note(Src, AST, SpanNote),
              format(atom(Part), '~w ~w', [W, SpanNote]) ),
            Parts),
    atomic_list_concat(Parts, '; ', PT),
    format(atom(CandNote), ' [candidate formula nodes in this computation: ~w]', [PT]),
    (   pls_loop_progress_note(Comp, Got, LoopNote)
    ->  format(atom(Note), '~w~w', [CandNote, LoopNote])
    ;   Note = CandNote
    ).

%% A loop that runs out of steps has no answer because its while condition can
%% remain true while every control state keeps its old value. Find control
%% states (state names in the while formula) whose update has a self-preserving
%% branch, and report the exact update formula(s) when those branches can hold
%% together. Complementary branches (e.g. `if C then i else i+1' and its mirror)
%% do not stall and are not reported.
pls_loop_progress_note(Comp, limit, Note) :-
    Comp = iterate(States, While, Updates, _),
    While = f(_, WAST, _),
    findall(N, member(state(N, _), States), StateNames),
    pls_ast_names(WAST, UsedNames),
    findall(N, ( member(N, StateNames), memberchk(N, UsedNames) ), Controls),
    Controls \== [], !,
    findall(C-Paths,
            ( member(C, Controls),
              pls_control_self_paths(C, Updates, Paths),
              Paths \== []
            ),
            SelfPairs0),
    length(SelfPairs0, NControls),
    length(Controls, NControls),
    SelfPairs0 \== [],
    %% the choices multiply (a path of each control, a side of each `or')
    call_with_inference_limit(pls_choose_guards(SelfPairs0, [pos(WAST)], Chosen), 3000000, Done),
    Done \== inference_limit_exceeded,
    findall(Part,
            ( member(X-_, Chosen),
              %% a control with no update is a constant bound where another control has one
              ( memberchk(X-_, Updates) ; \+ ( member(Y-_, Chosen), memberchk(Y-_, Updates) ) ),
              pls_loop_control_note(X, Updates, Part) ),
            Parts),
    Parts \== [],
    atomic_list_concat(Parts, '; ', PT),
    plan_said(WAST, WS),
    format(atom(Note),
           ' [loop progress fault: while `~w` can repeat with control state(s) unchanged; ~w. Give each named update progress on every path that can repeat, or make the while condition false.]',
           [WS, PT]).

pls_loop_progress_note(iterate(_, f(_, WAST, _), _, _), limit, Note) :-
    plan_said(WAST, WS),
    format(atom(Note), ' [loop progress fault: the while condition `~w` names no state, so no update can end the loop]', [WS]).

pls_control_self_paths(X, Updates, Paths) :-
    (   memberchk(X-F, Updates),
        F = f(_, AST, _)
    ->  pls_self_paths(AST, X, [], Paths)
    ;   Paths = [[]]
    ).

pls_self_paths(AST, X, Path, Paths) :-
    (   AST == name(X)
    ->  Paths = [Path]
    ;   AST = cond(C, A, B)
    ->  pls_self_paths(A, X, [pos(C)|Path], PA),
        pls_self_paths(B, X, [neg(C)|Path], PB),
        append(PA, PB, Paths)
    ;   Paths = []
    ).

%% A path of each control, the guards of all of them and the loop's own
%% condition able to hold together.
pls_choose_guards([], Ls, []) :- pls_literals_hold(Ls).
pls_choose_guards([X-Gs|Rest], Ls, [X-G|Out]) :-
    member(G, Gs),
    append(G, Ls, Ls1),
    pls_choose_guards(Rest, Ls1, Out), !.

%% No condition is both true and false, and two values compared have a
%% relation (less, equal, greater) that every comparison of them allows:
%% not a > b, not b > a and a != b do not hold together.
pls_literals_hold(Ls0) :-
    pls_split_literals(Ls0, [], Ls),
    \+ ( member(pos(C), Ls), memberchk(neg(C), Ls) ),
    findall(K-Rs, ( member(L, Ls), pls_literal_rels(L, K, Rs) ), KRs),
    forall(member(K-_, KRs),
           ( member(R, [lt, eq, gt]), forall(member(K-Rs, KRs), memberchk(R, Rs)) )), !.

%% pls_split_literals(+Ls, +Acc, -Literals): and, or and not taken apart; an
%% `or' that is true holds by one of its sides, and so does an `and' that is
%% false, each side an answer of its own.
pls_split_literals([], Ls, Ls).
pls_split_literals([L|Ls], Acc, Out) :-
    (   L = pos(un(not, A)) -> pls_split_literals([neg(A)|Ls], Acc, Out)
    ;   L = neg(un(not, A)) -> pls_split_literals([pos(A)|Ls], Acc, Out)
    ;   L = pos(bin(and, A, B)) -> pls_split_literals([pos(A), pos(B)|Ls], Acc, Out)
    ;   L = neg(bin(or, A, B)) -> pls_split_literals([neg(A), neg(B)|Ls], Acc, Out)
    ;   L = pos(bin(or, A, B)) -> member(S, [pos(A), pos(B)]), pls_split_literals([S|Ls], Acc, Out)
    ;   L = neg(bin(and, A, B)) -> member(S, [neg(A), neg(B)]), pls_split_literals([S|Ls], Acc, Out)
    ;   pls_split_literals(Ls, [L|Acc], Out)
    ).

pls_literal_rels(pos(C), K, Rs) :- pls_cmp_rels(C, K, Rs).
pls_literal_rels(neg(C), K, Rs) :- pls_cmp_rels(C, K, Rs0), findall(R, ( member(R, [lt, eq, gt]), \+ memberchk(R, Rs0) ), Rs).

pls_cmp_rels(bin(Op, A, B), K, Rs) :-
    (   A @=< B -> K = A-B, Op1 = Op ; K = B-A, pls_cmp_turned(Op, Op1) ),
    memberchk(Op1-Rs, [lt-[lt], le-[lt, eq], gt-[gt], ge-[eq, gt], eq-[eq], ne-[lt, gt]]).

pls_cmp_turned(lt, gt). pls_cmp_turned(gt, lt). pls_cmp_turned(le, ge).
pls_cmp_turned(ge, le). pls_cmp_turned(eq, eq). pls_cmp_turned(ne, ne).

pls_loop_control_note(X, Updates, Part) :-
    (   memberchk(X-F, Updates),
        F = f(Where, AST, Src)
    ->  pls_span_note(Src, AST, SpanNote),
        format(atom(Part),
               '[failing update in ~w: ~w can keep control state `~w` unchanged]',
               [Where, SpanNote, X])
    ;   format(atom(Part),
               '[failing update: control state `~w` has no update, so the loop can repeat forever]',
               [X])
    ).

pls_ast_names(AST, Names) :-
    findall(N, pls_ast_name(AST, N), Ns0),
    sort(Ns0, Names).

pls_ast_name(name(N), N).
pls_ast_name(lst(Items), N) :- member(I, Items), pls_ast_name(I, N).
pls_ast_name(call(_, Args), N) :- member(A, Args), pls_ast_name(A, N).
pls_ast_name(un(_, A), N) :- pls_ast_name(A, N).
pls_ast_name(bin(_, A, B), N) :- ( pls_ast_name(A, N) ; pls_ast_name(B, N) ).
pls_ast_name(cond(C, A, B), N) :-
    ( pls_ast_name(C, N) ; pls_ast_name(A, N) ; pls_ast_name(B, N) ).

pls_comp_slots(Comp, Slots) :-
    pls_collect_slots(Comp, [], Acc),
    reverse(Acc, Slots).

pls_collect_slots(T, Acc, Out) :-
    nonvar(T), T = f(W, AST, Src), atom(Src), !,
    Out = [slot(W, AST, Src)|Acc].
pls_collect_slots(T, Acc, Out) :-
    compound(T), !,
    T =.. [_|Args],
    foldl([A, A0, A1]>>pls_collect_slots(A, A0, A1), Args, Acc, Out).
pls_collect_slots(_, Acc, Acc).

pls_outcome_said(value(V), T) :-
    format(atom(VT), '~q', [V]), atom_length(VT, N),
    (   N > 500                                     % a question to the model holds it
    ->  sub_atom(VT, 0, 300, _, Start),
        format(atom(T), 'the value ~w ... (its first 300 characters of ~d)', [Start, N])
    ;   format(atom(T), 'the value ~w', [VT])
    ).
pls_outcome_said(raised(out_of_range), 'the error out_of_range (an argument is outside its parameter\'s min and max)') :- !.
pls_outcome_said(raised(index_error), 'the error index_error (an index outside its string or list)') :- !.
pls_outcome_said(raised(not_a_number), 'the error not_a_number (int(s) of a string that is not an optional - and digits)') :- !.
pls_outcome_said(raised(invalid_code), 'the error invalid_code (char(n) of a number that is no code point)') :- !.
pls_outcome_said(raised(K), T) :- format(atom(T), 'the error ~w', [K]).
pls_outcome_said(limit, 'no answer within a million steps (a loop that does not end?)').
pls_outcome_said(failed, 'nothing').

%% ---- the edges ------------------------------------------------------------------------
%%
%% plan_edges(+Program, +Sheets, -Faults): sentences, three a function at
%% most, for the inputs on the edges of the ranges that give no outcome
%% within a million steps (Options: steps(N), another budget), or raise
%% an error of the IR's own that no example of the function raises. A
%% function's edges stop at the first input with no outcome: the edges
%% after it are larger, and each would run the whole budget again (the
%% reference runs some 150 000 steps a second, and 2.4.0's isqrt took 21
%% seconds over three of them).
%%
%% A HELPER HAS NO EDGES OF ITS OWN (3.2.0): a function that another function
%% of the program calls and that does not call that one back, or that the option
%% helpers(Names) names; but one that the task itself asks for (the option
%% asked(Names)) has them. Its callers'
%% edges and examples run it on the values that occur, and its own edges run
%% it on values that do not. Since 2.7.0 an index_error was no fault of one:
%% its index is a place in a list its caller gives (a node of a tree), which
%% no range of constants can say; asked for one, a live run's model gave its
%% B-Tree's helpers ranges of constants, and every example then raised
%% out_of_range. But the difference of two readings of a meter was still
%% refused for the two ends of the 64 bits, which no reading is; and the 24
%% helpers of a knitting chart, each given texts of 500 characters and lists
%% of 10 000 elements, took minutes and gave faults about lists that a chart
%% never has. Of any other function an out_of_range is a fault: inside its
%% own ranges only a function that its formulas call can raise it.
%%
%% A VALUE THAT NOBODY NAMED PROVES LITTLE (3.2.0). The elements of an edge's
%% list, and its texts, are the rules' own, unless a range for the elements is
%% given (below): `wind speeds from 0 to 60' came to the rules as `a list of
%% floats', and a right program was refused for the speed -2.25, another for a
%% label that is one space. So an error of such an input is no fault; of the
%% empty text and the empty list it is, and of the examples' own elements in
%% lists of other lengths. An overflow stays a fault: every int of 64 bits is
%% an int, and its sentence says that the elements can have a range too.
%%
%% THE ELEMENTS HAVE RANGES OF THEIR OWN (3.2.0), beside the one for the
%% length: in a sheet "items":{"min":A,"max":B} of a parameter, in method B's
%% line `RANGE: xs[i] is from A to B.' For elements that are strings or lists
%% A and B are lengths, and "items" can stand in "items" again. The edges,
%% the random inputs and the probes keep to them.

%% plan_random_calls(+Sheets, +Options, -Calls): deterministic pseudo-random
%% inputs within each parameter's type and range, for differential checks of
%% the compiled targets against the IR reference. Options: count(N) (8),
%% seed(S) (20261228). A value's length is capped so a huge range still gives
%% a small, fast check; boundaries stay the edge calls' business.
plan_random_calls(Sheets, Options, Calls) :-
    ( memberchk(count(N), Options) -> true ; N = 8 ),
    ( memberchk(seed(Seed), Options) -> true ; Seed = 20261228 ),
    (   integer(N), N > 0
    ->  set_random(seed(Seed)),
        findall(F-Args,
                ( member(S, Sheets),
                  S = sheet(F, Ps, _, _, _, _, Ranges),
                  between(1, N, _),
                  pls_random_args(Ps, Ranges, Args)
                ),
                Calls)
    ;   Calls = []
    ).

pls_random_args([], _, []).
pls_random_args([param(P, T)|Ps], Ranges, [V|Vs]) :-
    pls_random_arg(T, Ranges, P, V),
    pls_random_args(Ps, Ranges, Vs).

pls_random_arg(int, Ranges, P, V) :- !,
    pls_random_int_bounds(Ranges, P, Lo, Hi),
    Width is Hi - Lo + 1,
    V is Lo + random(Width).
pls_random_arg(float, Ranges, P, V) :- !,
    pls_random_float_bounds(Ranges, P, Lo, Hi),
    Width is Hi - Lo,
    V is Lo + random(1000) * Width / 1000.0.
pls_random_arg(bool, _, _, V) :- !,
    ( random(2) =:= 0 -> V = true ; V = false ).
pls_random_arg(string, Ranges, P, V) :- !,
    pls_random_length(Ranges, P, Lo, Hi),
    Width is Hi - Lo + 1,
    L is Lo + random(Width),
    pls_random_codes(L, Codes),
    string_codes(V, Codes).
pls_random_arg(list(T), Ranges, P, V) :- !,
    pls_random_length(Ranges, P, Lo, Hi),
    Width is Hi - Lo + 1,
    L is Lo + random(Width),
    (   memberchk(item(P)-_, Ranges)
    ->  findall(E, ( between(1, L, _), pls_random_arg(T, Ranges, item(P), E) ), V)
    ;   findall(E, ( between(1, L, _), pls_random_element(T, E) ), V)
    ).
pls_random_arg(T, _, _, V) :-
    pls_random_element(T, V).

pls_random_element(int, V) :- !, V is random(81) - 20.
pls_random_element(float, V) :- !, V is (random(2000) - 1000) / 100.0.
pls_random_element(bool, V) :- !, ( random(2) =:= 0 -> V = true ; V = false ).
pls_random_element(string, V) :- !,
    L is random(6),
    pls_random_codes(L, Codes),
    string_codes(V, Codes).
pls_random_element(list(T), V) :- !,
    L is random(4),
    findall(E, ( between(1, L, _), pls_random_element(T, E) ), V).
pls_random_element(_, 0).

pls_random_codes(0, []) :- !.
pls_random_codes(L, [C|Cs]) :-
    L > 0,
    K is random(16),
    nth0(K, [97,98,99,100,101,105,111,117,120,121,122,32,65,69,73,44], C),
    L1 is L - 1,
    pls_random_codes(L1, Cs).

pls_random_bounds(Ranges, P, L0, H0) :-
    ( memberchk(P-range(L0, H0), Ranges) -> true ; L0 = any, H0 = any ).

%% The bounds a random input is drawn in: the declared range, and where an
%% end is not declared 350 from the other one (-50 to 300 with none); at
%% most 100 001 ints wide, near 0 where the range holds it. No step leaves
%% the 64 bits. (3.1.0: a range near 2^63 raised int_overflow, a greatest
%% value below -50 alone a domain error, and the ends 0 and 100 of a float,
%% ints as JSON gives them, made no input at all and said nothing.)
pls_random_int_bounds(Ranges, P, Lo, Hi) :-
    pls_random_bounds(Ranges, P, L0, H0),
    ( number(L0) -> L1 is truncate(L0) ; L1 = any ),
    ( number(H0) -> H1 is truncate(H0) ; H1 = any ),
    (   L1 == any, H1 == any -> A = -50, B = 300
    ;   L1 == any -> ( H1 < -9223372036854775000 -> A = H1 ; A is min(-50, H1 - 350) ), B = H1
    ;   H1 == any -> A = L1, ( L1 > 9223372036854775000 -> B = L1 ; B is max(300, L1 + 350) )
    ;   A = L1, B = H1
    ),
    A =< B,
    pls_random_window(A, B, Lo, Hi).

pls_random_window(Lo0, Hi0, Lo, Hi) :-
    (   Lo0 >= 0
    ->  Lo = Lo0, ( Hi0 - Lo0 > 100000 -> Hi is Lo0 + 100000 ; Hi = Hi0 )
    ;   Hi0 =< 0
    ->  Hi = Hi0, ( Hi0 =< -9223372036854675808 -> Lo = Lo0 ; Lo is max(Lo0, Hi0 - 100000) )
    ;   Lo is max(Lo0, -100000), Hi is min(Hi0, 100000)
    ).

pls_random_float_bounds(Ranges, P, Lo, Hi) :-
    pls_random_bounds(Ranges, P, L0, H0),
    ( number(L0) -> L1 is float(L0) ; L1 = any ),
    ( number(H0) -> H1 is float(H0) ; H1 = any ),
    (   L1 == any, H1 == any -> A = -50.0, B = 300.0
    ;   L1 == any -> A is min(-50.0, H1 - 350.0), B = H1
    ;   H1 == any -> A = L1, B is max(300.0, L1 + 350.0)
    ;   A = L1, B = H1
    ),
    A =< B,
    (   A >= -1000.0, B =< 1000.0 -> Lo = A, Hi = B
    ;   A >= 0.0 -> Lo = A, Hi is min(B, A + 1000.0)
    ;   B =< 0.0 -> Hi = B, Lo is max(A, B - 1000.0)
    ;   Lo is max(A, -1000.0), Hi is min(B, 1000.0)
    ).

%% a string's or a list's length: within the declared range, ten steps wide
%% at most; a range that begins past 10 000 gets no random input
pls_random_length(Ranges, P, Lo, Hi) :-
    pls_random_bounds(Ranges, P, L0, H0),
    ( number(L0) -> Lo is max(0, truncate(L0)) ; Lo = 0 ),
    Lo =< 10000,
    ( number(H0) -> Hi is min(truncate(H0), Lo + 10) ; Hi is Lo + 10 ),
    Lo =< Hi.

%% plan_edge_calls(+Sheets, -Calls): the edge inputs of every sheet, as
%% Call-F-Args terms, in the same order plan_edges runs them. This exposes
%% the boundary calls to verification against the compiled targets without
%% running the reference a second time here.
plan_edge_calls(Sheets, Calls) :-
    findall(F-A,
            ( member(sheet(F, Ps, _, _, _, Exs, Ranges), Sheets),
              pls_base_args(Exs, Base),
              findall(A, pls_edge_args(Ps, Ranges, Base, A), As0),
              list_to_set(As0, As),
              member(A, As)
            ),
            Calls).

plan_edges(Program, Sheets, Faults) :-
    plan_edges(Program, Sheets, [], Faults).

plan_edges(Program, Sheets, Options, Faults) :-
    (   memberchk(steps(N), Options) -> true ; N = 1000000 ),
    (   memberchk(helpers(Hs1), Options) -> true ; Hs1 = [] ),
    (   memberchk(asked(As), Options) -> true ; As = [] ),
    pls_called_from_above(Program, Hs0),
    findall(H, ( member(H, Hs0), \+ memberchk(H, As) ), Hs2),
    append(Hs1, Hs2, Hs),
    findall(T, ( member(S, Sheets), pls_edge_faults(Program, Hs, S, N, Ts), member(T, Ts) ), Faults).

%% The functions another function of the program calls.
pls_helpers(program(_, Defs), Hs) :-
    findall(G, ( member(function(F, _, _, Body), Defs), pls_calls_in(Body, G), G \== F ), Hs0),
    sort(Hs0, Hs).

%% The ones that a function calls which they do not call back: of two that call
%% each other neither is a helper, or nothing would run their edges.
pls_called_from_above(program(_, Defs), Hs) :-
    findall(F-G, ( member(function(F, _, _, Body), Defs), pls_calls_in(Body, G), G \== F ), Es0), sort(Es0, Es),
    findall(G, ( member(F-G, Es), \+ pls_reaches([G], [], Es, F) ), Hs0), sort(Hs0, Hs).
pls_reaches([N|_], _, _, N) :- !.
pls_reaches([N|Ns], Seen, Es, F) :-
    (   memberchk(N, Seen) -> Ns1 = Ns ; findall(M, member(N-M, Es), Ms), append(Ms, Ns, Ns1) ),
    pls_reaches(Ns1, [N|Seen], Es, F).

pls_calls_in(call(G, _), G).
pls_calls_in(T, G) :-
    compound(T),
    T =.. [_|As],
    member(A, As),
    pls_calls_in(A, G).

pls_edge_faults(Program, Hs, sheet(F, Ps, _, _, _, Exs, Ranges), N, Texts) :-
    (   \+ memberchk(F, Hs), pls_base_args(Exs, Base)
    ->  findall(A, pls_edge_args(Ps, Ranges, Base, A), As0),
        list_to_set(As0, As),
        findall(K, member(example(_, raised(K)), Exs), Named),
        findall(edge(A, Made), ( member(A, As), ( pls_edge_made(Ps, Ranges, Exs, A) -> Made = made ; Made = named ) ), Es1),
        pls_edge_walk(Es1, Program, F, N, Named, 3, Texts)
    ;   Texts = []
    ).

pls_edge_walk([], _, _, _, _, _, []).
pls_edge_walk([edge(A, Made)|As], Program, F, N, Named0, Left, Texts) :-
    (   Left =:= 0
    ->  Texts = []
    ;   program_call(Program, F, A, [steps(N)], O),
        ( Made == made -> Named = [index_error, zero_division, invalid_code, not_a_number, out_of_range|Named0] ; Named = Named0 ),
        (   pls_edge_fault(F, A, O, N, Named, T)
        ->  Texts = [T|Ts],
            (   O == limit
            ->  Ts = []
            ;   L1 is Left - 1,
                pls_edge_walk(As, Program, F, N, Named0, L1, Ts)
            )
        ;   pls_edge_walk(As, Program, F, N, Named0, Left, Texts)
        )
    ).

%% An edge that the rules made: a text that is in no example (but the empty
%% one), or a list with an element that is in none and whose range nobody gave.
%% What a text may hold no range says.
pls_edge_made(Ps, Ranges, Exs, A) :-
    nth1(I, Ps, param(P, T)),
    nth1(I, A, V),
    findall(W, ( member(example(As, _), Exs), nth1(I, As, W) ), Ws),
    (   T == string
    ->  string_length(V, N), N > 0, \+ memberchk(V, Ws)
    ;   T = list(T1),
        ( T1 == string -> true ; T1 = list(_) -> \+ memberchk(item(item(P))-_, Ranges) ; \+ memberchk(item(P)-_, Ranges) ),
        findall(E, ( member(W, Ws), member(E, W) ), Seen0), sort(Seen0, Seen),
        member(E, V), \+ memberchk(E, Seen)
    ), !.

%% The arguments the edges vary from: the first example that gives a
%% value, else the first example.
pls_base_args(Exs, Base) :-
    (   member(example(Base, value(_)), Exs) -> true
    ;   Exs = [example(Base, _)|_]
    ).

%% One parameter at a time on its edges, the others as in Base.
pls_edge_args(Ps, Ranges, Base, Args) :-
    nth1(I, Ps, param(P, T)),
    (   memberchk(P-R, Ranges) -> true ; R = range(any, any) ),
    nth1(I, Base, B),
    pls_edge_value(T, R, B, P, Ranges, V),
    I0 is I - 1,
    length(Pre, I0),
    append(Pre, [_|Post], Base),
    append(Pre, [V|Post], Args).

%% With a range for its elements a list's edges are: the empty list, a list
%% of one element for each element edge, all of these in one list, and the
%% example's list as long as the ends; of a list of lists, the example's with
%% every int of its rows at an end of their range, in the example's shape.
%% Without one, the rules' own elements (program_values/2), and the
%% example's in lists of one, two and three.
pls_edge_value(list(T), range(Lo, Hi), B, P, Ranges, V) :-
    memberchk(item(P)-IR, Ranges), !,
    (   pls_in(0, Lo, Hi), V = []
    ;   T \= list(_),
        ( B = [B1|_] -> true ; program_values(T, [B1|_]) ),
        findall(E, pls_edge_value(T, IR, B1, item(P), Ranges, E), Es0), list_to_set(Es0, Es1), pls_edge_few(Es1, Es),
        (   pls_in(1, Lo, Hi), member(E, Es), V = [E]
        ;   Es = [_, _|_], length(Es, NE), ( integer(Hi) -> N is min(NE, Hi) ; N = NE ), N > 1, pls_in(N, Lo, Hi), length(V, N), append(V, _, Es)
        )
    ;   T = list(int), memberchk(item(item(P))-range(L1, H1), Ranges), member(X, [L1, H1]), integer(X),
        findall(Row, ( member(Row0, B), findall(X, member(_, Row0), Row) ), V)
    ;   length(B, LB), pls_edge_length(Lo, Hi, 10000, N), ( T = list(_) -> N > LB ; true ),
        (   B == [], T \= list(_) -> program_values(T, [X0|_]), once(pls_edge_value(T, IR, X0, item(P), Ranges, X1)), B2 = [X1] ; B2 = B ),
        pls_list_of_length(B2, T, N, V)
    ).
pls_edge_value(list(T), R, B, _, _, V) :- !,
    (   pls_edge_value(list(T), R, B, V)
    ;   T \= list(_), B = [_|_], R = range(Lo, Hi), member(N, [1, 2, 3]), pls_in(N, Lo, Hi), pls_list_of_length(B, T, N, V)
    ).
pls_edge_value(T, R, B, _, _, V) :- pls_edge_value(T, R, B, V).

%% sixteen element edges are enough
pls_edge_few(Es0, Es) :- length(Es0, N), ( N =< 16 -> Es = Es0 ; length(Es, 16), append(Es, _, Es0) ).

pls_edge_value(string, range(Lo, Hi), B, V) :- !,
    (   program_values(string, Vs), member(V, Vs),
        string_length(V, N), pls_in(N, Lo, Hi)
    ;   pls_edge_length(Lo, Hi, 500, N),
        pls_string_of_length(B, N, V)
    ).
pls_edge_value(list(T), range(Lo, Hi), B, V) :- !,
    (   T \= list(_)
    ->  (   program_values(list(T), Vs), member(V, Vs),
            length(V, N), pls_in(N, Lo, Hi)
        ;   pls_edge_length(Lo, Hi, 10000, N),
            pls_list_of_length(B, T, N, V)
        )
    ;   (   pls_in(0, Lo, Hi), V = []
        ;   length(B, LB),
            pls_edge_length(Lo, Hi, 10000, N), N > LB,
            pls_list_of_length(B, T, N, V)
        )
    ).
pls_edge_value(T, R, _, V) :-
    pls_edge_value(T, R, V).

%% pls_edge_length(+Lo, +Hi, +Most, -N): the lengths at a range's ends: the
%% least, and the greatest, or Most where that is longer. A long input shows
%% how the steps grow with the length, and for a string 500 code points are
%% enough: a count over them takes 500 steps, a text built one character at a
%% time 125 000 (a step for each code point that is made), and a computation
%% whose steps grow with the cube of the length more than the million. With
%% more the check refuses right functions -- a count over 1 000 000 characters
%% takes two steps more than the million -- and its time grows with the square
%% of the length, as the reference walks a string to each character that it
%% reads.
pls_edge_length(Lo, _, _, Lo) :-
    integer(Lo), Lo =< 10000.                         % a longer input is not made
pls_edge_length(Lo, Hi, Most, N) :-
    integer(Hi), N is min(Hi, Most),
    ( integer(Lo) -> N > Lo ; true ).

%% A list of N elements: B repeated and cut (of an empty B, the first
%% value of the element type, which is no list).
pls_list_of_length(B, T, N, V) :-
    (   B == [] -> T \= list(_), program_values(T, [X|_]), Cycle = [X] ; Cycle = B ),
    length(Cycle, L),
    K is N // L + 1,
    length(Copies, K),
    maplist(=(Cycle), Copies),
    append(Copies, All),
    length(V, N),
    append(V, _, All).

%% A string of N code points: S repeated and cut (`a' where S is empty).
pls_string_of_length(S, N, V) :-
    string_codes(S, Cs0),
    (   Cs0 == [] -> Cs = [0'a] ; Cs = Cs0 ),
    length(Cs, L),
    K is N // L + 1,
    length(Copies, K),
    maplist(=(Cs), Copies),
    append(Copies, All),
    length(Take, N),
    append(Take, _, All),
    string_codes(V, Take).

pls_edge_value(bool, _, V) :-
    member(V, [true, false]).
pls_edge_value(int, range(Lo, Hi), V) :-
    (   program_values(int, Vs), member(V, Vs), pls_in(V, Lo, Hi)
    ;   member(V, [Lo, Hi]), integer(V)
    ).
pls_edge_value(float, range(Lo, Hi), V) :-
    (   program_values(float, Vs), member(V, Vs), pls_in(V, Lo, Hi)
    ;   member(V0, [Lo, Hi]), number(V0), V is float(V0)
    ).

pls_in(V, Lo, Hi) :-
    ( Lo == any -> true ; V >= Lo ),
    ( Hi == any -> true ; V =< Hi ).

pls_edge_fault(F, A, limit, N, _, T) :-
    pls_edge_call(F, A, Call),
    (   N =:= 1000000 -> Steps = 'a million steps' ; format(atom(Steps), '~d steps', [N]) ),
    format(atom(T), 'edge ~w: no outcome within ~w; every input in the ranges of the parameters must give its outcome within ~w: choose a computation of fewer steps, or give the range the task allows (min, max)', [Call, Steps, Steps]).
pls_edge_fault(F, A, raised(K), _, Named, T) :-
    memberchk(K, [int_overflow, float_overflow, zero_division,
                  index_error, invalid_code, not_a_number, out_of_range]),
    \+ memberchk(K, Named),
    pls_edge_call(F, A, Call),
    ( K == out_of_range -> Of = '; a function that its formulas call refused its argument, so the range of that one may be too narrow' ; Of = '' ),
    ( memberchk(K, [int_overflow, float_overflow]), member(L, A), L = [E|_], ( number(E) ; is_list(E) ) -> In = ' (for the elements of a list too)' ; In = '' ),
    format(atom(T), 'edge ~w: raises ~w, and no example of ~w raises it: where the task means it, add an example that raises it; where it does not, change the computation or give the range the task allows~w~w', [Call, K, F, In, Of]).
pls_edge_fault(F, A, failed, _, _, T) :-
    pls_edge_call(F, A, Call),
    format(atom(T), 'edge ~w: no outcome (a fault of the rules, not of the sheet)', [Call]).

%% The call of an edge as text, a string longer than 40 code points said
%% by its start and its length.
pls_edge_call(F, A, Call) :-
    maplist(pls_edge_arg, A, Ts),
    atomic_list_concat(Ts, ',', AT),
    format(atom(Call), '~w(~w)', [F, AT]).

pls_edge_arg(V, T) :-
    (   string(V), string_length(V, N), N > 40
    ->  sub_string(V, 0, 20, _, Start),
        format(atom(T), '~q (a string of ~d code points, its first 20 these)', [Start, N])
    ;   is_list(V), length(V, N), N > 8
    ->  length(Start, 5), append(Start, _, V),
        format(atom(T), '~q (a list of ~d elements, its first 5 these)', [Start, N])
    ;   format(atom(T), '~q', [V])
    ).


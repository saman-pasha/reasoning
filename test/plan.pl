%% coding/plan/ -- a task in words made a program: the facts from a
%% language model, the code from rules (since 2.4.0).
%%
%%     cocolog -s test/plan.pl        from this repository's root
%%
%% The model is a STUB here (reason_live_stub/3): no call leaves the
%% machine. The sections: the formula language read and refused; a sheet
%% whose facts are wrong, each fault said; each kind's template built
%% from a hand-written sheet, run by the IR's reference on the sheet's own
%% examples and by each writer's program over the edges of the
%% parameters' types; the edges of the parameters' ranges (since 2.5.0:
%% an input with no outcome within the budget, an overflow no example
%% names, a range's own end); the rounds with the model -- a wrong example
%% corrected, a reply with no JSON, a sheet with faults, an edge fault
%% repaired, the repairs spent; and coding/plan/tasks.pl's check of a
%% planned program. Strings (since 2.6.0) are in each: a "..." in this
%% file is a string. Lists (since 2.7.0) have a section of their own: ten
%% small sheets, the edges of a list, and a B-TREE planned from nineteen
%% sheets -- its insertion CLRS's, which splits each full node on the way
%% down -- held to the invariants of a B-Tree over 36 key lists, to
%% coding/plan/tasks.pl's btree_levels, and run by each writer.

:- use_module('test/prelude.pl').
:- use_module('coding/plan/ask.pl').
:- use_module('coding/plan/tasks.pl').
:- use_module('coding/compiler/run.pl').
:- use_module(library(reasoning/reason)).
:- use_module(library(json)).

:- set_prolog_flag(double_quotes, string).

main :-
    retractall(reason_live_stub(_, _, _)),
    forall(member(S, [formulas, sheet_faults, templates, cases, edges, ints, mod_names, least_int, no_reply, loose_reply, resting, blame, loops,
                      edges_range, random_inputs, deep, near, spans, prompt_sheets, big_floats, said_again,
                      rc_small_floats, rc_no_refusal, rc_own_text, rc_or_loop, rc_endless, rc_edge_lengths, rc_items, rc_made_values, rc_many_cases, rc_many_ifs_right, rc_asked_edges, rc_given_twice, rc_state_of_param, rc_json_forms, rc_long_outcome, lists,
                      written(cocolog), written(python), written(c),
                      rounds, tasks, tool]),
           once(S)),
    retractall(reason_live_stub(_, _, _)),
    checks_done.

tq_here(cocolog).
tq_here(python) :- shell('command -v python3', _, 0).
tq_here(c) :- shell('command -v clang', _, 0).
tq_here(cicilang) :- cicilang_available([]).

%% ---- the formula language --------------------------------------------------------

formulas :-
    section('the formula language'),
    forall(tq_reads(T, Want),
           ( plan_formula(T, R),
             format(atom(L), 'reads ~w', [T]),
             check(L, R, ok(Want)) )),
    forall(tq_refused(T, Part),
           ( plan_formula(T, R),
             (   R = error(M), sub_atom(M, _, _, _, Part) -> Got = refused ; Got = R ),
             format(atom(L), 'refuses ~w, saying ~w', [T, Part]),
             check(L, Got, refused) )),
    plan_formula('(a + b) * c - d quot e rem 2', ok(A1)),
    plan_said(A1, S1),
    check('a formula said again', S1, '(a + b) * c - d quot e rem 2'),
    plan_formula('-xs[0] + [1, 2][k]', ok(A2)),
    plan_said(A2, S2),
    check('a formula of lists said again', S2, '-xs[0] + [1, 2][k]'),
    pls_normalize_formula('a && !b', N1),
    plan_formula(N1, R1),
    check('a model''s && and ! are read in a slot, while plan_formula itself refuses them',
          R1, ok(bin(and,name(a),un(not,name(b))))),
    forall(tq_slot(T, Want),
           ( pls_normalize_formula(T, N), plan_formula(N, R),
             format(atom(L), 'in a slot, reads ~w', [T]),
             check(L, R, ok(Want)) )).

%% the words of other languages in a slot. `%' is `mod', whose remainder has
%% the sign of the right side as in Python and in mathematics, and not rem;
%% compared with 0 the two are one. `mod' is the operator after an operand, a
%% parameter's name anywhere else (3.1.0).
tq_slot('n % 2 == 1', bin(eq, bin(mod, name(n), num(int, 2)), num(int, 1))).
tq_slot('n % 2 != 0', bin(ne, bin(rem, name(n), num(int, 2)), num(int, 0))).
tq_slot('(a * b) mod mod', bin(mod, bin(mul, name(a), name(b)), name(mod))).
tq_slot('b * b rem mod', bin(rem, bin(mul, name(b), name(b)), name(mod))).
tq_slot('a % mod', bin(mod, name(a), name(mod))).
tq_slot('mod(a + b, 7)', call(mod, [bin(add, name(a), name(b)), num(int, 7)])).
tq_slot('if mod > 0 then mod else 1', cond(bin(gt, name(mod), num(int, 0)), name(mod), num(int, 1))).
tq_slot('mod == 0 and not p', bin(and, bin(eq, name(mod), num(int, 0)), un(not, name(p)))).
tq_slot('xs[0] mod m', bin(mod, call(get, [name(xs), num(int, 0)]), name(m))).
tq_slot('s.length() > 0 && !done', bin(and, bin(gt, call(len, [name(s)]), num(int, 0)), un(not, name(done)))).
tq_slot('\'a && b % c\' + str(mod)', bin(add, str("a && b % c"), call(str, [name(mod)]))).

tq_reads('n quot 2 rem 3', bin(rem, bin(quot, name(n), num(int, 2)), num(int, 3))).
tq_reads('not a and b or c', bin(or, bin(and, un(not, name(a)), name(b)), name(c))).
tq_reads('-9223372036854775808', num(int, -9223372036854775808)).
tq_reads('- x', un(neg, name(x))).
tq_reads('1e3', num(float, 1000.0)).
tq_reads('abs(x - 1.5)', call(abs, [bin(sub, name(x), num(float, 1.5))])).
tq_reads('if a > 0 then -1.5 else 2', cond(bin(gt, name(a), num(int, 0)), num(float, -1.5), num(int, 2))).
tq_reads('f()', call(f, [])).
tq_reads('rem(x, y) != 0', bin(ne, bin(rem, name(x), name(y)), num(int, 0))).
tq_reads('quot(n, d) * d', bin(mul, bin(quot, name(n), name(d)), name(d))).
tq_reads('s + \'a b\'', bin(add, name(s), str("a b"))).
tq_reads('\'it\\\'s\\n\'', str("it's\n")).
tq_reads('"é😀" < s', bin(lt, str("é😀"), name(s))).
tq_reads('len(s) > code(s, 0)', bin(gt, call(len, [name(s)]), call(code, [name(s), num(int, 0)]))).
tq_reads('[1, 2.5, x]', lst([num(int, 1), num(float, 2.5), name(x)])).
tq_reads('[]', lst([])).
tq_reads('xs[i + 1][0]', call(get, [call(get, [name(xs), bin(add, name(i), num(int, 1))]), num(int, 0)])).
tq_reads('append(xs, [1]) != []', bin(ne, call(append, [name(xs), lst([num(int, 1)])]), lst([]))).

tq_refused('a // b', 'write `quot\'').
tq_refused('a % b', 'write `rem\'').
tq_refused('a = b', 'write `==\'').
tq_refused('a && b', 'write `and\'').
tq_refused('a || b', 'write `or\'').
tq_refused('!a', 'write `not\'').
tq_refused('a ** 2', 'no power operator').
tq_refused('A + 1', 'is no name').
tq_refused('x__y', 'is no name').
tq_refused('a < b < c', 'a comparison of a comparison').
tq_refused('9223372036854775808', 'past 64 bits').
tq_refused('-9223372036854775809', 'past 64 bits').
tq_refused('1.5e400', 'past a double').
tq_refused('3x', 'runs into a name').
tq_refused('a[1:2]', 'no part of a formula').
tq_refused('[1, 2', 'it ends where `]\' was wanted').
tq_refused('xs[]', 'a value was wanted where `]\' stands').
tq_refused('(a + b', 'it ends where').
tq_refused('a +', 'it ends where a value was wanted').
tq_refused('quot(n)', 'quot( ) takes two arguments').
tq_refused('\'abc', 'a string has no closing quote').
tq_refused('\'a\\qb\'', 'is no escape in a string').

%% ---- a sheet's faults --------------------------------------------------------------

sheet_faults :-
    section('a sheet whose facts are wrong'),
    forall(tq_bad(T, Parts),
           ( json_parse(T, J), plan_sheet(J, S, Es0),
             (   Es0 == [] -> plan_program(x, [S], _, Es) ; Es = Es0 ),
             atomic_list_concat(Es, ' | ', ET),
             forall(member(P, Parts),
                    ( ( sub_atom(ET, _, _, _, P) -> Got = said ; Got = ET ),
                      format(atom(L), 'says ~w', [P]),
                      check(L, Got, said) )) )).

tq_bad('{"name":"b1","params":[{"name":"n","type":"int"}],"result":"int","computation":{"kind":"formula","value":"n / 2"},"examples":[]}',
       ['`n / 2\' is a float where an int is wanted',
        '[failing subformula: `n / 2` at characters 1-5, line 1, column 1]']).
tq_bad('{"name":"b_loc","params":[{"name":"n","type":"int"}],"result":"int","computation":{"kind":"formula","value":"n + len(n)"},"examples":[]}',
       ['len takes a string or a list',
        '[failing subformula: `len(n)` at characters 5-10, line 1, column 5]']).
tq_bad('{"name":"b_loc2","params":[{"name":"n","type":"int"}],"result":"int","computation":{"kind":"formula","value":"if n > 0 then n / 2 else n"},"examples":[]}',
       ['`n / 2\' is a float where an int is wanted',
        '[failing subformula: `n / 2` at characters 15-19, line 1, column 15]']).
tq_bad('{"name":"b_loc3","params":[{"name":"n","type":"int"}],"result":"int","computation":{"kind":"formula","value":"len(quot(n, 2))"},"examples":[]}',
       ['len takes a string or a list',
        '[failing subformula: `len(n quot 2)` at characters 1-15, line 1, column 1]']).
tq_bad('{"name":"b_loc4","params":[{"name":"xs","type":"list(int)"}],"result":"int","computation":{"kind":"formula","value":"len(get(xs, 0))"},"examples":[]}',
       ['len takes a string or a list',
        '[failing subformula: `len(xs[0])` at characters 1-15, line 1, column 1]']).
tq_bad('{"name":"b_loc5","params":[{"name":"n","type":"int"}],"result":"int","computation":{"kind":"formula","value":"(n) / 2"},"examples":[]}',
       ['`n / 2\' is a float where an int is wanted',
        '[failing subformula: `n / 2` at characters 1-7, line 1, column 1]']).
tq_bad('{"name":"b2","params":[{"name":"n","type":"int"}],"result":"int","computation":{"kind":"fold","var":"n","from":"1","to":"n","start":"0","op":"add","term":"n"},"examples":[]}',
       ['the loop\'s variable must be a new name']).
tq_bad('{"name":"b3","params":[{"name":"n","type":"int"}],"result":"int","computation":{"kind":"iterate","state":[{"name":"k","start":"n"}],"while":"k > 0","update":[{"name":"j","value":"k - 1"}],"result":"k"},"examples":[]}',
       ['update names `j\', which is no state']).
tq_bad('{"name":"b4","params":[{"name":"n","type":"int"}],"result":"bool","computation":{"kind":"formula","value":"n > 0"},"examples":[{"args":[1, 2],"value":true},{"args":["x"],"value":true},{"args":[1],"value":3}]}',
       ['example 1: args must be a list with one value for each parameter',
        'example 2: an argument is not of its parameter\'s type',
        'example 3: value must be a bool']).
tq_bad('{"name":"Bad5","params":[{"name":"n","type":"str"}],"result":"list","requires":[{"when":"n <","raise":"Neg"}],"computation":{"kind":"loop"}}',
       ['the function\'s name must be a name', 'parameter n\'s type must be int, float, bool, string or list(T)',
        'the result must be int, float, bool, string or list(T)', 'requires 1 (when): `n <\' does not read',
        'requires 1 (raise) must be a name', 'computation kind must be one of']).
tq_bad('{"name":"b6","params":[{"name":"x","type":"float"}],"result":"int","computation":{"kind":"formula","value":"if x > 0 then trunc(x) else x"},"examples":[]}',
       ['`x\' is a float where an int is wanted']).
tq_bad('{"name":"b7","params":[{"name":"n","type":"int"}],"result":"int","computation":{"kind":"formula","value":"helper(n) + 1"},"examples":[]}',
       ['`helper\' is no function of this program']).
tq_bad('{"name":"b8","params":[{"name":"n","type":"int"}],"result":"bool","computation":{"kind":"formula","value":"n > 0 and (if n > 5 then n else 0) > 3"},"examples":[]}',
       ['that gives a number or a string may stand as a whole value or in brackets, but not in the right side of `and\' or `or\'']).
tq_bad('{"name":"b13","params":[{"name":"n","type":"int"}],"result":"int","computation":{"kind":"fold","var":"i","from":"1","to":"if n > 0 then n else 0","start":"0","op":"add","term":"i"},"examples":[]}',
       ['nor in a range\'s end']).
tq_bad('{"name":"b14","params":[{"name":"n","type":"int"}],"result":"int","requires":[{"when":"(if n > 1 then 1 else 0) + (if n > 2 then 1 else 0) + (if n > 3 then 1 else 0) + (if n > 4 then 1 else 0) + (if n > 5 then 1 else 0) + (if n > 6 then 1 else 0) + (if n > 7 then 1 else 0) + (if n > 8 then 1 else 0) + (if n > 9 then 1 else 0) > 4","raise":"many"}],"computation":{"kind":"formula","value":"n"},"examples":[]}',
       ['a condition may hold eight if ... then ... else ... at most']).
tq_bad('{"name":"b9","params":[{"name":"n","type":"int"}],"result":"bool","computation":{"kind":"count","var":"i","from":"0","to":"n","where":"i"},"examples":[]}',
       ['count gives an int, and the result is a bool']).
tq_bad('{"name":"b11","params":[{"name":"n","type":"int"}],"result":"int","computation":{"kind":"count","var":"i","from":"0","to":"n","where":"i"},"examples":[]}',
       ['`i\' is an int, and a condition must be a bool']).
tq_bad('{"name":"b12","params":[{"name":"n","type":"int","min":"x","max":5.5},{"name":"b","type":"bool","min":0},{"name":"x","type":"float","min":3,"max":1}],"result":"int","computation":{"kind":"formula","value":"n"},"examples":[]}',
       ['parameter n: min must be a number that is an int; it was x',
        'parameter n: max must be a number that is an int; it was 5.5',
        'parameter b is a bool, which has no min',
        'parameter x: min 3.0 is greater than max 1.0']).
tq_bad('{"name":"b15","params":[{"name":"s","type":"string"}],"result":"string","computation":{"kind":"formula","value":"s + 1"},"examples":[]}',
       ['wants two numbers or two strings, and is given a string and an int']).
tq_bad('{"name":"b16","params":[{"name":"s","type":"string"}],"result":"string","computation":{"kind":"formula","value":"substring(s, 0, 1.5)"},"examples":[]}',
       ['`1.5\' is a float where substring takes an int']).
tq_bad('{"name":"b17","params":[{"name":"s","type":"string"}],"result":"string","computation":{"kind":"fold","var":"i","from":"1","to":"3","start":"\'\'","op":"mul","term":"s"},"examples":[]}',
       ['op mul takes numbers']).
tq_bad('{"name":"b18","params":[{"name":"s","type":"string","min":-1,"max":"a"}],"result":"int","computation":{"kind":"formula","value":"len(s)"},"examples":[{"args":[5],"value":1}]}',
       ['parameter s is a string: its min is a length', 'its max is a length',
        'example 1: an argument is not of its parameter\'s type']).
tq_bad('{"name":"len","params":[{"name":"s","type":"string"}],"result":"int","computation":{"kind":"formula","value":"1"},"examples":[]}',
       ['`len\' is the name of a call the formulas have']).
tq_bad('{"name":"b10","params":[{"name":"n","type":"int"}],"result":"int","computation":{"kind":"iterate","state":[{"name":"k","start":"n"}],"while":"k > 0","update":[],"result":"k"},"examples":[]}',
       ['no update, so the loop would never end']).
tq_bad('{"name":"l1","params":[{"name":"xs","type":"list(nope)"}],"result":"int","computation":{"kind":"formula","value":"1"},"examples":[]}',
       ['parameter xs\'s type must be int, float, bool, string or list(T), T one of these; it was \'list(nope)\'']).
tq_bad('{"name":"l2","params":[{"name":"xs","type":"list(int)"}],"result":"int","computation":{"kind":"formula","value":"xs[1.5]"},"examples":[]}',
       ['`1.5\' is a float where get takes an int']).
tq_bad('{"name":"l3","params":[{"name":"s","type":"string"}],"result":"int","computation":{"kind":"formula","value":"s[0]"},"examples":[]}',
       ['`s\' is a string where get takes a list (code(s, i) and substring(s, i, j) read a string)']).
tq_bad('{"name":"l4","params":[{"name":"n","type":"int"}],"result":"list(int)","computation":{"kind":"formula","value":"[1, true]"},"examples":[]}',
       ['`[1, true]\': the elements of a list are of one type; these are int, bool']).
tq_bad('{"name":"l5","params":[{"name":"xs","type":"list(int)"}],"result":"list(int)","computation":{"kind":"formula","value":"xs + 1"},"examples":[]}',
       ['`xs + 1\' wants two lists of one type, and is given a list(int) and an int']).
tq_bad('{"name":"l6","params":[{"name":"xs","type":"list(int)"},{"name":"ys","type":"list(int)"}],"result":"bool","computation":{"kind":"formula","value":"xs < ys"},"examples":[]}',
       ['lists are joined with + and compared with == and != alone']).
tq_bad('{"name":"l7","params":[{"name":"xs","type":"list(int)"}],"result":"list(int)","computation":{"kind":"formula","value":"set(xs, 0, true)"},"examples":[]}',
       ['`true\' is a bool where set puts an element of a list of int']).
tq_bad('{"name":"l8","params":[{"name":"xs","type":"list(int)"}],"result":"list(int)","computation":{"kind":"fold","var":"i","from":"0","to":"2","start":"[]","op":"max","term":"[i]"},"examples":[]}',
       ['fold: with lists, op is add alone']).
tq_bad('{"name":"l9","params":[{"name":"xs","type":"list(int)","min":"a","max":-2}],"result":"int","computation":{"kind":"formula","value":"len(xs)"},"examples":[{"args":[5],"value":1}]}',
       ['parameter xs is a list: its min is a length', 'parameter xs is a list: its max is a length',
        'example 1: an argument is not of its parameter\'s type']).
tq_bad('{"name":"l10","params":[{"name":"n","type":"int"}],"result":"list(int)","computation":{"kind":"formula","value":"[1.5]"},"examples":[]}',
       ['`[1.5]\' is a list(float) where a list(int) is wanted']).
tq_bad('{"name":"append","params":[{"name":"n","type":"int"}],"result":"int","computation":{"kind":"formula","value":"n"},"examples":[]}',
       ['`append\' is the name of a call the formulas have']).
tq_bad('{"name":"l12","params":[{"name":"n","type":"int"}],"result":"int","computation":{"kind":"formula","value":"len(n)"},"examples":[]}',
       ['`n\' is an int where len takes a string or a list']).
tq_bad('{"name":"l13","params":[{"name":"xs","type":"list(int)"}],"result":"int","computation":{"kind":"formula","value":"get(xs, 1, 2)"},"examples":[]}',
       ['get takes 2 arguments, not 3']).
tq_bad('{"name":"l14","params":[{"name":"xs","type":"list(int)"},{"name":"ys","type":"list(float)"}],"result":"bool","computation":{"kind":"formula","value":"xs == ys"},"examples":[]}',
       ['`xs == ys\' wants two lists of one type, and is given a list(int) and a list(float)']).
tq_bad('{"name":"l15","params":[{"name":"xs","type":"list(int)"}],"result":"list(int)","computation":{"kind":"formula","value":"if len(xs) > 0 then xs else 0"},"examples":[]}',
       ['`0\' is an int where a list(int) is wanted']).
tq_bad('{"name":"l16","params":[{"name":"xs","type":"list(string)"}],"result":"list(string)","computation":{"kind":"iterate","state":[{"name":"out","start":["a"]}],"while":"false","update":[{"name":"out","value":"out"}],"result":"out"},"examples":[]}',
       ['iterate state 1 (start) is a JSON array with a text in it; a formula is one JSON string']).

%% ---- the templates -----------------------------------------------------------------
%%
%% Each kind from a hand-written sheet, and the sheet's examples (worked
%% out by hand) by the IR's reference.

tq_sheet(sign_of, '{"name":"sign_of","params":[{"name":"x","type":"float"}],"result":"int","computation":{"kind":"formula","value":"if x > 0 then 1 else if x < 0 then -1 else 0"},"examples":[{"args":[2.5],"value":1},{"args":[-0.1],"value":-1},{"args":[0],"value":0}]}').
tq_sheet(factorial, '{"name":"factorial","params":[{"name":"n","type":"int"}],"result":"int","requires":[{"when":"n < 0","raise":"negative_input"}],"computation":{"kind":"fold","var":"i","from":"1","to":"n","start":"1","op":"mul","term":"i"},"examples":[{"args":[5],"value":120},{"args":[0],"value":1},{"args":[21],"raise":"int_overflow"},{"args":[-1],"raise":"negative_input"}]}').
tq_sheet(sum_squares, '{"name":"sum_squares","params":[{"name":"n","type":"int"}],"result":"int","computation":{"kind":"fold","var":"i","from":1,"to":"n","start":0,"op":"add","term":"i * i"},"examples":[{"args":[3],"value":14},{"args":[0],"value":0}]}').
tq_sheet(max_mod, '{"name":"max_mod","params":[{"name":"n","type":"int"},{"name":"m","type":"int"}],"result":"int","requires":[{"when":"m == 0","raise":"zero_modulus"}],"computation":{"kind":"fold","var":"i","from":"0","to":"n","start":"-9223372036854775808","op":"max","term":"i * i rem m"},"examples":[{"args":[5,7],"value":4},{"args":[5,0],"raise":"zero_modulus"}]}').
tq_sheet(min_gap, '{"name":"min_gap","params":[{"name":"n","type":"int"}],"result":"float","computation":{"kind":"fold","var":"i","from":"0","to":"n","start":"1.0e308","op":"min","term":"(i - 2.5) * (i - 2.5)"},"examples":[{"args":[4],"value":0.25},{"args":[0],"value":6.25}]}').
tq_sheet(mean_to, '{"name":"mean_to","params":[{"name":"n","type":"int"}],"result":"float","requires":[{"when":"n <= 0","raise":"empty"}],"computation":{"kind":"fold","var":"i","from":1,"to":"n","start":0,"op":"add","term":"i / n"},"examples":[{"args":[3],"value":2.0},{"args":[4],"value":2.5},{"args":[0],"raise":"empty"}]}').
tq_sheet(count_threes, '{"name":"count_threes","params":[{"name":"n","type":"int"}],"result":"int","computation":{"kind":"count","var":"i","from":"1","to":"n","where":"i rem 3 == 0"},"examples":[{"args":[10],"value":3},{"args":[0],"value":0}]}').
tq_sheet(first_square_over, '{"name":"first_square_over","params":[{"name":"n","type":"int"}],"result":"int","computation":{"kind":"first","var":"i","from":"0","to":"3037000499","where":"i * i > n","otherwise_raise":"none_found"},"examples":[{"args":[10],"value":4},{"args":[0],"value":1},{"args":[-5],"value":0}]}').
tq_sheet(first_seven, '{"name":"first_seven","params":[{"name":"a","type":"int"},{"name":"b","type":"int"}],"result":"int","computation":{"kind":"first","var":"i","from":"a","to":"b","where":"i rem 7 == 0","otherwise":"-1"},"examples":[{"args":[1,10],"value":7},{"args":[8,13],"value":-1}]}').
tq_sheet(no_divisor, '{"name":"no_divisor","params":[{"name":"n","type":"int"}],"result":"bool","computation":{"kind":"all","var":"d","from":"2","to":"n - 1","where":"n rem d != 0"},"examples":[{"args":[7],"value":true},{"args":[8],"value":false}]}').
tq_sheet(is_prime, '{"name":"is_prime","params":[{"name":"n","type":"int"}],"result":"bool","computation":{"kind":"formula","value":"n >= 2 and no_divisor(n)"},"examples":[{"args":[7],"value":true},{"args":[1],"value":false},{"args":[9],"value":false}]}').
tq_sheet(has_even, '{"name":"has_even","params":[{"name":"a","type":"int"},{"name":"b","type":"int"}],"result":"bool","computation":{"kind":"any","var":"i","from":"a","to":"b","where":"i rem 2 == 0"},"examples":[{"args":[1,1],"value":false},{"args":[1,2],"value":true},{"args":[3,2],"value":false}]}').
tq_sheet(gcd, '{"name":"gcd","params":[{"name":"a","type":"int"},{"name":"b","type":"int"}],"result":"int","computation":{"kind":"iterate","state":[{"name":"x","start":"abs(a)"},{"name":"y","start":"abs(b)"}],"while":"y != 0","update":[{"name":"x","value":"y"},{"name":"y","value":"x rem y"}],"result":"x"},"examples":[{"args":[12,18],"value":6},{"args":[0,5],"value":5},{"args":[-4,6],"value":2}]}').
tq_sheet(collatz_steps, '{"name":"collatz_steps","params":[{"name":"n","type":"int"}],"result":"int","requires":[{"when":"n < 1","raise":"not_positive"}],"computation":{"kind":"iterate","state":[{"name":"k","start":"n"},{"name":"steps","start":0}],"while":"k != 1","update":[{"name":"k","value":"if k rem 2 == 0 then k quot 2 else 3 * k + 1"},{"name":"steps","value":"steps + 1"}],"result":"steps"},"examples":[{"args":[6],"value":8},{"args":[1],"value":0},{"args":[0],"raise":"not_positive"}]}').
tq_sheet(divisors, '{"name":"divisors","params":[{"name":"n","type":"int","min":1,"max":1000000000}],"result":"int","requires":[{"when":"n < 1","raise":"not_positive"}],"computation":{"kind":"iterate","state":[{"name":"m","start":"n"},{"name":"d","start":"2"},{"name":"count","start":"1"},{"name":"e","start":"0"}],"while":"m > 1","update":[{"name":"m","value":"if m rem d == 0 then m quot d else m"},{"name":"e","value":"if m rem d == 0 then e + 1 else 0"},{"name":"count","value":"count * (if m rem d == 0 then 1 else e + 1)"},{"name":"d","value":"if m rem d == 0 then d else (if d * d > m then m else d + 1)"}],"result":"count * (e + 1)"},"examples":[{"args":[1],"value":1},{"args":[12],"value":6},{"args":[36],"value":9},{"args":[7],"value":2},{"args":[0],"raise":"not_positive"}]}').
tq_sheet(halves_over_two, '{"name":"halves_over_two","params":[{"name":"n","type":"int","min":0,"max":1000}],"result":"int","requires":[{"when":"if n > 500 then n rem 2 == 1 else false","raise":"odd_big"}],"computation":{"kind":"count","var":"i","from":"1","to":"n","where":"(if i rem 2 == 0 then i quot 2 else i) > 2"},"examples":[{"args":[6],"value":3},{"args":[0],"value":0},{"args":[501],"raise":"odd_big"},{"args":[502],"value":499}]}').
tq_sheet(sum_over_ten, '{"name":"sum_over_ten","params":[{"name":"a","type":"int"},{"name":"b","type":"int"}],"result":"bool","computation":{"kind":"formula","value":"a > 0 and (if b > 9223372036854775807 - a then false else a + b > 10)"},"examples":[{"args":[5,6],"value":true},{"args":[5,5],"value":false},{"args":[-1,20],"value":false},{"args":[1,9223372036854775807],"value":false}]}').
tq_sheet(countdown, '{"name":"countdown","params":[{"name":"n","type":"int"}],"result":"int","computation":{"kind":"iterate","state":[{"name":"n","start":"n"}],"while":"n > 0","update":[{"name":"n","value":"n - 3"}],"result":"n"},"examples":[{"args":[10],"value":-2},{"args":[0],"value":0}]}').
tq_sheet(reverse_text, '{"name":"reverse_text","params":[{"name":"s","type":"string"}],"result":"string","computation":{"kind":"fold","var":"i","from":"0","to":"len(s) - 1","start":"\'\'","op":"add","term":"char(code(s, len(s) - 1 - i))"},"examples":[{"args":["abc"],"value":"cba"},{"args":[""],"value":""},{"args":["é😀"],"value":"😀é"}]}').
tq_sheet(largest_char, '{"name":"largest_char","params":[{"name":"s","type":"string"}],"result":"string","computation":{"kind":"fold","var":"i","from":"0","to":"len(s) - 1","start":"\'\'","op":"max","term":"substring(s, i, i + 1)"},"examples":[{"args":["banana"],"value":"n"},{"args":[""],"value":""},{"args":["zé"],"value":"é"}]}').
tq_sheet(is_palindrome, '{"name":"is_palindrome","params":[{"name":"s","type":"string"}],"result":"bool","computation":{"kind":"all","var":"i","from":"0","to":"len(s) quot 2 - 1","where":"code(s, i) == code(s, len(s) - 1 - i)"},"examples":[{"args":["racecar"],"value":true},{"args":["ab"],"value":false},{"args":[""],"value":true}]}').
tq_sheet(count_char, '{"name":"count_char","params":[{"name":"s","type":"string"},{"name":"c","type":"string","min":1,"max":1}],"result":"int","requires":[{"when":"len(c) != 1","raise":"not_one_character"}],"computation":{"kind":"count","var":"i","from":"0","to":"len(s) - 1","where":"substring(s, i, i + 1) == c"},"examples":[{"args":["banana","a"],"value":3},{"args":["","a"],"value":0},{"args":["banana","an"],"raise":"not_one_character"}]}').
tq_sheet(label, '{"name":"label","params":[{"name":"n","type":"int"}],"result":"string","computation":{"kind":"formula","value":"\\"n = \\" + str(n) + (if n < 0 then \' (negative)\' else \'\')"},"examples":[{"args":[5],"value":"n = 5"},{"args":[-1],"value":"n = -1 (negative)"}]}').
tq_sheet(op_at, '{"name":"op_at","params":[{"name":"e","type":"string"}],"result":"int","computation":{"kind":"first","var":"i","from":"1","to":"len(e) - 1","where":"substring(e, i, i + 1) == \'+\' or substring(e, i, i + 1) == \'-\' or substring(e, i, i + 1) == \'*\' or substring(e, i, i + 1) == \'/\'","otherwise_raise":"no_operator"},"examples":[{"args":["12+30"],"value":2},{"args":["-5-3"],"value":2},{"args":["42"],"raise":"no_operator"}]}').
tq_sheet(calculate, '{"name":"calculate","params":[{"name":"e","type":"string"}],"result":"int","computation":{"kind":"formula","value":"if substring(e, op_at(e), op_at(e) + 1) == \'+\' then int(substring(e, 0, op_at(e))) + int(substring(e, op_at(e) + 1, len(e))) else (if substring(e, op_at(e), op_at(e) + 1) == \'-\' then int(substring(e, 0, op_at(e))) - int(substring(e, op_at(e) + 1, len(e))) else (if substring(e, op_at(e), op_at(e) + 1) == \'*\' then int(substring(e, 0, op_at(e))) * int(substring(e, op_at(e) + 1, len(e))) else int(substring(e, 0, op_at(e))) quot int(substring(e, op_at(e) + 1, len(e)))))"},"examples":[{"args":["12+30"],"value":42},{"args":["-5-3"],"value":-8},{"args":["7/2"],"value":3},{"args":["7/0"],"raise":"zero_division"},{"args":["4*x"],"raise":"not_a_number"},{"args":["42"],"raise":"no_operator"}]}').

tq_sheets(Sheets) :-
    findall(S, ( tq_sheet(_, T), json_parse(T, J), plan_sheet(J, S, []) ), Sheets).

%% ---- cases whose values are computations (2.21.0) ---------------------------------

tq_cases_sheet('{"name":"piecewise","params":[{"name":"n","type":"int"}],"result":"int","computation":{"kind":"cases","cases":[{"when":"n < 0","computation":{"kind":"fold","var":"i","from":"n","to":"-1","start":"0","op":"add","term":"i"}},{"when":"n > 100","computation":{"kind":"count","var":"i","from":"1","to":"n","where":"i rem 7 == 0"}}],"otherwise":{"kind":"fold","var":"i","from":"1","to":"n","start":"0","op":"add","term":"i * i"}},"examples":[{"args":[-3],"value":-6},{"args":[200],"value":28},{"args":[3],"value":14},{"args":[0],"value":0}]}').

cases :-
    section('cases whose values are computations'),
    tq_cases_sheet(T), json_parse(T, J), plan_sheet(J, S, E1),
    check('a sheet of the kind cases reads', E1, []),
    S = sheet(_, _, _, _, C, _, _), functor(C, K, _),
    check('its kind', K, cases),
    plan_program(cases, [S], P, E2),
    check('it makes a program that passes the check', E2, []),
    plan_examples(P, [S], Ms),
    check('every example, by the reference', Ms, []),
    P = program(_, [function(piecewise, _, _, Body)]),
    (   Body = [if(_, [assign(N1, _)|_], []), if(_, [assign(N2, _)|_], []), assign(N3, _)|_]
    ->  Ns = [N1, N2, N3]
    ;   Ns = Body
    ),
    check('an if a case, the otherwise after them; a name each, the loop\'s alike', Ns, [total, count, total_2]),
    findall(O, ( member(A, [-3, -1, 0, 3, 100, 101, 200]), program_call(P, piecewise, [A], O) ), Os),
    check('its outcomes, by the reference', Os,
          [value(-6), value(-1), value(0), value(14), value(338350), value(14), value(28)]),
    forall(member(Bad-Part,
                  ['{"kind":"cases","cases":[],"otherwise":{"kind":"formula","value":"0"}}'-'cases must be a list of {when, computation}, one at least',
                   '{"kind":"cases","cases":[{"when":"n < 0","computation":{"kind":"loop"}}],"otherwise":{"kind":"formula","value":"0"}}'-'computation kind must be one of',
                   '{"kind":"cases","cases":[{"when":"n //","computation":{"kind":"formula","value":"1"}}],"otherwise":{"kind":"formula","value":"0"}}'-'cases 1 (when)']),
           ( atomic_list_concat(['{"name":"f","params":[{"name":"n","type":"int"}],"result":"int","computation":', Bad, ',"examples":[]}'], BT),
             json_parse(BT, BJ), plan_sheet(BJ, _, BE),
             atomic_list_concat(BE, ' | ', BET),
             (   sub_atom(BET, _, _, _, Part) -> Got = said ; Got = BET ),
             format(atom(L), 'refused: ~w', [Part]),
             check(L, Got, said) )),
    forall(( member(Tg, [cocolog, python, c, cicilang]), tq_here(Tg) ),
           ( findall(call(piecewise, [A]), member(A, [-3, -1, 0, 3, 100, 101, 200]), Cs),
             format(atom(Pre), 'the cases, written as ~w: ', [Tg]),
             tq_written(Tg, P, Cs, Pre) )).

templates :-
    section('the templates, by the reference'),
    findall(F, tq_sheet(F, _), Fs), length(Fs, NF),
    tq_sheets(Sheets), length(Sheets, NS),
    check('every hand-written sheet reads', NS, NF),
    plan_program(kinds, Sheets, P, Es),
    check('the sheets make a program that passes the check', Es, []),
    plan_examples(P, Sheets, Ms),
    check('every example, by the reference', Ms, []),
    findall(K, ( member(sheet(_, _, _, _, C, _, _), Sheets), functor(C, K, _) ), Ks0),
    sort(Ks0, Ks),
    check('every kind is among them', Ks, [all, any, count, first, fold, formula, iterate]),
    plan_examples(P, [sheet(factorial, [], int, [], none, [example([5], value(100))], [])], Ms1),
    findall(T, ( member(M, Ms1), plan_mismatch_said(M, T) ), Ts1),
    check('a wrong example is said',
          Ts1, ['example factorial(5): the example says the value 100, and the sheet\'s formulas give the value 120']),
    json_parse('{"name":"twice","params":[{"name":"n","type":"int"}],"result":"int","computation":{"kind":"formula","value":"n * 2"},"examples":[{"args":[3],"value":7}]}', TJ),
    plan_sheet(TJ, TS, []),
    plan_program(twice, [TS], TP, []),
    plan_examples(TP, [TS], TMs),
    findall(TT, ( member(M, TMs), plan_mismatch_said(M, TT) ), TTs),
    check('a formula mismatch names its formula node and source span',
          TTs, ['example twice(3): the example says the value 7, and the sheet\'s formulas give the value 6 [failing formula node in formula (value): `n * 2` at characters 1-5, line 1, column 1]']),
    json_parse('{"name":"cnt","params":[{"name":"n","type":"int"}],"result":"int","computation":{"kind":"count","var":"v","from":"1","to":"n","where":"v rem 2 == 0"},"examples":[{"args":[5],"value":20}]}', CJ),
    plan_sheet(CJ, CS, []),
    plan_program(cnt, [CS], CP, []),
    plan_examples(CP, [CS], CMs),
    findall(CT, ( member(CM, CMs), plan_mismatch_said(CM, CT) ), CTs),
    ( CTs = [CT|_], sub_atom(CT, _, _, _, 'count (where) `v rem 2 == 0` at characters 1-12, line 1, column 1') -> GotCN = said ; GotCN = CTs ),
    check('a count mismatch lists candidate formula nodes with spans', GotCN, said),
    json_parse('{"name":"stall","params":[{"name":"n","type":"int"}],"result":"int","computation":{"kind":"iterate","state":[{"name":"i","start":"0"},{"name":"c","start":"0"}],"while":"i < n","update":[{"name":"i","value":"if n > 0 then i else i + 1"},{"name":"c","value":"c + 1"}],"result":"c"},"examples":[{"args":[1],"value":1}]}', LPJ),
    plan_sheet(LPJ, LPS, []),
    plan_program(stall, [LPS], LPP, []),
    plan_examples(LPP, [LPS], LPMS),
    findall(LPM, ( member(LPM0, LPMS), plan_mismatch_said(LPM0, LPM) ), LPTS),
    ( LPTS = [LPT|_], sub_atom(LPT, _, _, _, 'loop progress fault'), sub_atom(LPT, _, _, _, '[failing update in iterate update 1 (value)') -> GotLP = said ; GotLP = LPTS ),
    check('a non-progressing loop mismatch names the control-state update', GotLP, said),
    json_parse('{"name":"out","params":[{"name":"n","type":"int","min":0,"max":1}],"result":"int","computation":{"kind":"formula","value":"n * 2"},"examples":[{"args":[5],"value":10}]}', RJ),
    plan_sheet(RJ, RS, []),
    plan_program(out, [RS], RP, []),
    plan_examples(RP, [RS], RMs),
    findall(RT, ( member(RM, RMs), plan_mismatch_said(RM, RT) ), RTs),
    ( RTs = [RT|_], sub_atom(RT, _, _, _, 'range mismatch') -> GotRM = said ; GotRM = RTs ),
    check('an out-of-range mismatch is named as a range mismatch', GotRM, said),
    P = program(_, Defs),
    memberchk(function(factorial, _, _, Body), Defs),
    check('the fold template, as the IR',
          Body, [if(binary(lt, var(n), int(0)), [raise(negative_input)], []),
                 assign(product, int(1)), assign(i, int(1)),
                 while(binary(le, var(i), var(n)),
                       [assign(product, binary(mul, var(product), var(i))),
                        assign(i, binary(add, var(i), int(1)))]),
                 return(var(product))]),
    plan_formula('n +', Rloc1),
    Rloc1 = error(MLoc1),
    ( sub_atom(MLoc1, _, _, _, 'near the end of the formula') -> GotLoc1 = located ; GotLoc1 = MLoc1 ),
    check('a syntax fault says it is near the formula end', GotLoc1, located),
    plan_formula('xs[]', Rloc2),
    Rloc2 = error(MLoc2),
    ( sub_atom(MLoc2, _, _, _, 'near characters 4-4, line 1, column 4') -> GotLoc2 = located ; GotLoc2 = MLoc2 ),
    check('a syntax fault locates the unexpected token', GotLoc2, located),
    plan_formula('abs(if n > 0 then n else 0) + 1', ok(AB)),
    plan_program(lifted, [sheet(lifted, [param(n, int)], int, [], formula(f(v, AB)), [], [n-range(any, any)])], LP, LEs),
    check('a bracketed if makes a program', LEs, []),
    LP = program(_, [function(lifted, _, _, LBody)]),
    check('a bracketed if is lifted to the top of its formula',
          LBody, [if(binary(gt, var(n), int(0)),
                     [return(binary(add, unary(abs, var(n)), int(1)))],
                     [return(binary(add, unary(abs, int(0)), int(1)))])]),
    program_call(P, halves_over_two, [1002], O1),
    check('a range is kept: an argument past its max is refused', O1, raised(out_of_range)),
    program_call(P, divisors, [0], O2),
    check('the sheet\'s own refusal comes before the range\'s', O2, raised(not_positive)),
    memberchk(sheet(halves_over_two, HPs, HR, HRq, HC, _, HRs), Sheets),
    plan_examples(P, [sheet(halves_over_two, HPs, HR, HRq, HC, [example([2000], value(1))], HRs)], Ms2),
    findall(T, ( member(M, Ms2), plan_mismatch_said(M, T) ), Ts2),
    ( Ts2 = [T2|_], sub_atom(T2, _, _, _, 'example halves_over_two(2000): the example says the value 1, and the sheet\'s formulas give the error out_of_range (an argument is outside its parameter\'s min and max)'), sub_atom(T2, _, _, _, 'range mismatch') -> GotTs2 = said ; GotTs2 = Ts2 ),
    check('an example outside the range, said', GotTs2, said),
    memberchk(function(reverse_text, _, _, RBody), Defs),
    check('a fold that adds strings puts each term after the value',
          RBody, [assign(text, string("")), assign(i, int(0)),
                  while(binary(le, var(i), binary(sub, unary(len, var(s)), int(1))),
                        [assign(text, binary(concat, var(text),
                                             unary(char, binary(code_at, var(s),
                                                                binary(sub, binary(sub, unary(len, var(s)), int(1)), var(i)))))),
                         assign(i, binary(add, var(i), int(1)))]),
                  return(var(text))]),
    program_call(P, count_char, ["banana", ""], O3),
    check('a string\'s range is its length\'s: the sheet\'s refusal first', O3, raised(not_one_character)),
    json_parse('{"name":"short","params":[{"name":"s","type":"string","min":1,"max":3}],"result":"int","computation":{"kind":"formula","value":"len(s)"},"examples":[{"args":["ab"],"value":2},{"args":["abc"],"value":3}]}', SJ),
    plan_sheet(SJ, SS, []),
    plan_program(short, [SS], SP, []),
    findall(O, ( member(A, ["", "abc", "abcd"]), program_call(SP, short, [A], O) ), SOs),
    check('a string\'s range is kept by its length', SOs, [raised(out_of_range), value(3), raised(out_of_range)]),
    memberchk(function(gcd, _, _, GBody), Defs),
    check('the iterate template: each update from the old values',
          GBody, [assign(x, unary(abs, var(a))), assign(y, unary(abs, var(b))),
                  while(binary(ne, var(y), int(0)),
                        [assign(next_x, var(y)),
                         assign(next_y, binary(rem, var(x), var(y))),
                         assign(x, var(next_x)), assign(y, var(next_y))]),
                  return(var(x))]).

%% ---- the edges ---------------------------------------------------------------------
%%
%% At 20 000 steps an edge, so that the section is quick: the hand-written
%% sheets give no range, and each loop up through 2^31 - 1 is named, as
%% are abs of the least int (gcd), 3k + 1 at 2^63 - 1 (collatz) and a
%% string of 300 code points made again at each of its code points
%% (reverse_text: a step a code point made).

tq_isqrt_linear('{"name":"isqrt","params":[{"name":"n","type":"int"}],"result":"int","requires":[{"when":"n < 0","raise":"negative_input"}],"computation":{"kind":"first","var":"i","from":"0","to":"n","where":"(i + 1) * (i + 1) > n","otherwise":"0"},"examples":[{"args":[15],"value":3},{"args":[-1],"raise":"negative_input"}]}').
tq_isqrt_halving('{"name":"isqrt","params":[{"name":"n","type":"int","min":0}],"result":"int","requires":[{"when":"n < 0","raise":"negative_input"}],"computation":{"kind":"iterate","state":[{"name":"lo","start":"0"},{"name":"hi","start":"if n < 3037000499 then n else 3037000499"}],"while":"lo < hi","update":[{"name":"lo","value":"if (lo + (hi - lo + 1) quot 2) <= n quot (lo + (hi - lo + 1) quot 2) then lo + (hi - lo + 1) quot 2 else lo"},{"name":"hi","value":"if (lo + (hi - lo + 1) quot 2) <= n quot (lo + (hi - lo + 1) quot 2) then hi else lo + (hi - lo + 1) quot 2 - 1"}],"result":"lo"},"examples":[{"args":[15],"value":3},{"args":[16],"value":4},{"args":[0],"value":0}]}').

tq_edges(T, Faults) :-
    json_parse(T, J), plan_sheet(J, S, []),
    plan_program(e, [S], P, []),
    plan_edges(P, [S], [steps(20000)], Faults).

%% The function an edge sentence names: the text from `edge ' to `('.
tq_edge_name(X, F) :-
    sub_atom(X, 5, _, 0, R), sub_atom(R, B, _, _, '('), !, sub_atom(R, 0, B, _, F).

edges :-
    section('the edges of the ranges'),
    tq_sheets(Sheets),
    plan_program(kinds, Sheets, P, []),
    plan_edges(P, Sheets, [steps(20000)], Fs),
    findall(F, ( member(X, Fs), tq_edge_name(X, F) ), Names),
    check('the hand-written sheets, which give no range: what each edge names',
          Names, [sum_squares, max_mod, min_gap, mean_to, count_threes, first_square_over,
                  is_prime, gcd, gcd, collatz_steps, collatz_steps, countdown,
                  reverse_text]),                 % no_divisor, which is_prime calls, has no edges
    nth1(1, Fs, F1),
    check('an input with no outcome, said', F1,
          'edge sum_squares(2147483647): no outcome within 20000 steps; every input in the ranges of the parameters must give its outcome within 20000 steps: choose a computation of fewer steps, or give the range the task allows (min, max)'),
    nth1(8, Fs, F9),
    check('an overflow no example names, said', F9,
          'edge gcd(-9223372036854775808,18): raises int_overflow, and no example of gcd raises it: where the task means it, add an example that raises it; where it does not, change the computation or give the range the task allows'),
    tq_isqrt_linear(L), tq_edges(L, FL),
    findall(T, ( member(X2, FL), sub_atom(X2, 0, 30, _, T) ), TL),
    check('isqrt as a search up through 0 to n: the edges stop at the first with no outcome',
          TL, ['edge isqrt(2147483647): no out']),
    tq_isqrt_halving(H), tq_edges(H, FH),
    check('isqrt as a search that halves, from 0: no fault', FH, []),
    C1 = '{"name":"count_divisors","params":[{"name":"n","type":"int","min":1,"max":1000}],"result":"int","computation":{"kind":"count","var":"d","from":"1","to":"n","where":"n rem d == 0"},"examples":[{"args":[12],"value":6}]}',
    tq_edges(C1, FC1),
    check('a count up through a range of 1 to 1000: no fault', FC1, []),
    atomic_list_concat(Parts, '"max":1000', C1),
    atomic_list_concat(Parts, '"max":100000', C2),
    tq_edges(C2, FC2),
    findall(T, ( member(X3, FC2), sub_atom(X3, 0, 27, _, T) ), TC2),
    check('the same to 100000: the range\'s own end is an edge', TC2, ['edge count_divisors(100000)']),
    tq_edges('{"name":"count_a","params":[{"name":"s","type":"string","max":100000}],"result":"int","computation":{"kind":"count","var":"i","from":"0","to":"len(s) - 1","where":"code(s, i) == 97"},"examples":[{"args":["banana"],"value":3},{"args":[""],"value":0}]}', FS),
    check('a count over the characters of a string: a step a character, no fault', FS, []),
    %% a fifth of the pairs of characters: 18 000 steps for 300 characters, 50 000 for 500
    tq_edges('{"name":"some_pairs","params":[{"name":"s","type":"string","max":100000}],"result":"int","computation":{"kind":"count","var":"i","from":"0","to":"len(s) * len(s) quot 5 - 1","where":"code(s, i quot len(s)) == code(s, i rem len(s))"},"examples":[{"args":["banana"],"value":1},{"args":[""],"value":0}]}', FS2),
    check('a string\'s max length is an edge, the first example\'s string repeated, 500 code points at most', FS2,
          ['edge some_pairs("bananabananabananaba" (a string of 500 code points, its first 20 these)): no outcome within 20000 steps; every input in the ranges of the parameters must give its outcome within 20000 steps: choose a computation of fewer steps, or give the range the task allows (min, max)']),
    tq_edges('{"name":"first_code","params":[{"name":"s","type":"string"}],"result":"int","computation":{"kind":"formula","value":"code(s, 0)"},"examples":[{"args":["a"],"value":97},{"args":["é"],"value":233}]}', FI),
    check('an index_error no example names, said', FI,
          ['edge first_code(""): raises index_error, and no example of first_code raises it: where the task means it, add an example that raises it; where it does not, change the computation or give the range the task allows']).

%% ---- lists (since 2.7.0) ----------------------------------------------------------
%%
%% Ten small sheets of lists, each kind among them, worked out by hand;
%% then the B-Tree.

tq_list_sheet(sum_list, '{"name":"sum_list","params":[{"name":"xs","type":"list(int)"}],"result":"int","computation":{"kind":"fold","var":"i","from":"0","to":"len(xs) - 1","start":"0","op":"add","term":"xs[i]"},"examples":[{"args":[[1,2,3]],"value":6},{"args":[[]],"value":0},{"args":[[9223372036854775807,1]],"raise":"int_overflow"}]}').
tq_list_sheet(squares, '{"name":"squares","params":[{"name":"xs","type":"list(int)"}],"result":"list(int)","computation":{"kind":"fold","var":"i","from":"0","to":"len(xs) - 1","start":"[]","op":"add","term":"[xs[i] * xs[i]]"},"examples":[{"args":[[1,-2,3]],"value":[1,4,9]},{"args":[[]],"value":[]},{"args":[[3037000500]],"raise":"int_overflow"}]}').
tq_list_sheet(index_of, '{"name":"index_of","params":[{"name":"xs","type":"list(string)"},{"name":"s","type":"string"}],"result":"int","computation":{"kind":"first","var":"i","from":"0","to":"len(xs) - 1","where":"xs[i] == s","otherwise":"-1"},"examples":[{"args":[["a","b","c"],"b"],"value":1},{"args":[[],"a"],"value":-1},{"args":[["é"],"e"],"value":-1}]}').
tq_list_sheet(reverse_list, '{"name":"reverse_list","params":[{"name":"xs","type":"list(int)"}],"result":"list(int)","computation":{"kind":"iterate","state":[{"name":"r","start":"[]"},{"name":"i","start":"0"}],"while":"i < len(xs)","update":[{"name":"r","value":"insert(r, 0, xs[i])"},{"name":"i","value":"i + 1"}],"result":"r"},"examples":[{"args":[[1,2,3]],"value":[3,2,1]},{"args":[[]],"value":[]}]}').
tq_list_sheet(with_zero, '{"name":"with_zero","params":[{"name":"xs","type":"list(float)"}],"result":"list(float)","computation":{"kind":"formula","value":"[0] + xs"},"examples":[{"args":[[1.5]],"value":[0.0,1.5]},{"args":[[]],"value":[0.0]}]}').
%% A start given as a JSON number and a JSON array (since 2.7.0: the
%% model wrote it so in a live run, where "[]" was asked).
tq_list_sheet(doubled, '{"name":"doubled","params":[{"name":"xs","type":"list(int)"}],"result":"list(int)","computation":{"kind":"iterate","state":[{"name":"i","start":0},{"name":"out","start":[]}],"while":"i < len(xs)","update":[{"name":"i","value":"i + 1"},{"name":"out","value":"append(out, 2 * xs[i])"}],"result":"out"},"examples":[{"args":[[1,-2,3]],"value":[2,-4,6]},{"args":[[]],"value":[]},{"args":[[4611686018427387904]],"raise":"int_overflow"}]}').
tq_list_sheet(all_positive, '{"name":"all_positive","params":[{"name":"xs","type":"list(int)"}],"result":"bool","computation":{"kind":"all","var":"i","from":"0","to":"len(xs) - 1","where":"xs[i] > 0"},"examples":[{"args":[[1,2]],"value":true},{"args":[[1,0]],"value":false},{"args":[[]],"value":true}]}').
tq_list_sheet(count_long, '{"name":"count_long","params":[{"name":"words","type":"list(string)"}],"result":"int","computation":{"kind":"count","var":"i","from":"0","to":"len(words) - 1","where":"len(words[i]) > 3"},"examples":[{"args":[["tree","a","node"]],"value":2},{"args":[[]],"value":0}]}').
tq_list_sheet(swap_pair, '{"name":"swap_pair","params":[{"name":"a","type":"int"},{"name":"b","type":"int"}],"result":"list(list(int))","computation":{"kind":"formula","value":"[[a, b], [b, a]]"},"examples":[{"args":[1,2],"value":[[1,2],[2,1]]},{"args":[0,0],"value":[[0,0],[0,0]]}]}').
tq_list_sheet(drop_first, '{"name":"drop_first","params":[{"name":"xs","type":"list(bool)"}],"result":"list(bool)","requires":[{"when":"len(xs) == 0","raise":"empty_list"}],"computation":{"kind":"formula","value":"if xs[0] then remove(xs, 0) else sublist(xs, 1, len(xs))"},"examples":[{"args":[[true,false]],"value":[false]},{"args":[[false]],"value":[]},{"args":[[]],"raise":"empty_list"}]}').
tq_list_sheet(same_rows, '{"name":"same_rows","params":[{"name":"a","type":"list(list(int))"},{"name":"b","type":"list(list(int))"}],"result":"bool","computation":{"kind":"formula","value":"a == b and a != [[]]"},"examples":[{"args":[[[1],[2,3]],[[1],[2,3]]],"value":true},{"args":[[[1]],[[1],[]]],"value":false},{"args":[[[]],[[]]],"value":false}]}').

tq_list_sheets(Sheets) :-
    findall(S, ( tq_list_sheet(_, T), json_parse(T, J), plan_sheet(J, S, []) ), Sheets).

%% A B-TREE of minimum degree t, as nineteen sheets. The tree is a list of
%% nodes, node 0 the root, each node [keys, children] with the children
%% as indexes of the list; the empty tree is []. btree_insert inserts a
%% key that is not in the tree yet by CLRS's insertion, which splits each
%% full node (2t - 1 keys) on the way down: a full root is moved to a new
%% index under a new root at 0, split_child puts the median of a full
%% child in its parent and the upper half in a new node at the list's
%% end. btree_levels gives the tree level by level (levels_of: a walk
%% breadth first, its frontier a list of node indexes), as the task
%% btree_levels asks. Each helper's examples were worked out by hand, and
%% each raises index_error at an index outside the tree, which its
%% examples name.

tq_btree_sheet(btree_levels, '{"name":"btree_levels","params":[{"name":"keys","type":"list(int)","max":100},{"name":"t","type":"int","min":2,"max":1000}],"result":"list(list(list(int)))","requires":[{"when":"t < 2","raise":"invalid_degree"}],"computation":{"kind":"formula","value":"levels_of(btree_build(keys, t))"},"examples":[{"args":[[],2],"value":[]},{"args":[[1,2,3,4,5],2],"value":[[[2]],[[1],[3,4,5]]]},{"args":[[3,1],2],"value":[[[1,3]]]},{"args":[[1],1],"raise":"invalid_degree"}]}').
tq_btree_sheet(btree_insert, '{"name":"btree_insert","params":[{"name":"tree","type":"list(list(list(int)))"},{"name":"key","type":"int"},{"name":"t","type":"int","min":2,"max":1000}],"result":"list(list(list(int)))","computation":{"kind":"formula","value":"if len(tree) == 0 then [[[key], []]] else (if btree_contains(tree, key) then tree else (if is_full(tree[0], t) then insert_nonfull(split_child(append(set(tree, 0, [[], [len(tree)]]), tree[0]), 0, 0, t), key, t) else insert_nonfull(tree, key, t)))"},"examples":[{"args":[[],5,2],"value":[[[5],[]]]},{"args":[[[[1,3],[]]],2,2],"value":[[[1,2,3],[]]]},{"args":[[[[1,2,3],[]]],4,2],"value":[[[2],[1,2]],[[1],[]],[[3,4],[]]]},{"args":[[[[1,2],[]]],2,2],"value":[[[1,2],[]]]},{"args":[[[[2],[1,2]],[[1],[]],[[3,4],[]]],5,2],"value":[[[2],[1,2]],[[1],[]],[[3,4,5],[]]]}]}').
tq_btree_sheet(btree_build, '{"name":"btree_build","params":[{"name":"keys","type":"list(int)","max":100},{"name":"t","type":"int","min":2,"max":1000}],"result":"list(list(list(int)))","computation":{"kind":"iterate","state":[{"name":"tr","start":"[]"},{"name":"i","start":"0"}],"while":"i < len(keys)","update":[{"name":"tr","value":"btree_insert(tr, keys[i], t)"},{"name":"i","value":"i + 1"}],"result":"tr"},"examples":[{"args":[[1,2,3,4,5],2],"value":[[[2],[1,2]],[[1],[]],[[3,4,5],[]]]},{"args":[[],3],"value":[]},{"args":[[3,3],2],"value":[[[3],[]]]}]}').
tq_btree_sheet(btree_contains, '{"name":"btree_contains","params":[{"name":"tree","type":"list(list(list(int)))"},{"name":"key","type":"int"}],"result":"bool","computation":{"kind":"iterate","state":[{"name":"at","start":"0"},{"name":"done","start":"len(tree) == 0"},{"name":"found","start":"false"}],"while":"not done","update":[{"name":"at","value":"if has(tree[at][0], key) or is_leaf(tree[at]) then at else child_at(tree, at, key)"},{"name":"done","value":"has(tree[at][0], key) or is_leaf(tree[at])"},{"name":"found","value":"has(tree[at][0], key)"}],"result":"found"},"examples":[{"args":[[],1],"value":false},{"args":[[[[2],[1,2]],[[1],[]],[[3,4,5],[]]],4],"value":true},{"args":[[[[2],[1,2]],[[1],[]],[[3,4,5],[]]],2],"value":true},{"args":[[[[2],[1,2]],[[1],[]],[[3,4,5],[]]],6],"value":false}]}').
tq_btree_sheet(insert_nonfull, '{"name":"insert_nonfull","params":[{"name":"tree","type":"list(list(list(int)))","min":1},{"name":"key","type":"int"},{"name":"t","type":"int","min":2,"max":1000}],"result":"list(list(list(int)))","computation":{"kind":"iterate","state":[{"name":"tr","start":"tree"},{"name":"at","start":"0"},{"name":"done","start":"false"}],"while":"not done","update":[{"name":"tr","value":"grow(tr, at, key, t)"},{"name":"at","value":"if is_leaf(tr[at]) then at else descend(tr, at, key, t)"},{"name":"done","value":"is_leaf(tr[at])"}],"result":"tr"},"examples":[{"args":[[[[1,3],[]]],2,2],"value":[[[1,2,3],[]]]},{"args":[[[[2],[1,2]],[[1],[]],[[3,4],[]]],5,2],"value":[[[2],[1,2]],[[1],[]],[[3,4,5],[]]]}]}').
tq_btree_sheet(grow, '{"name":"grow","params":[{"name":"tr","type":"list(list(list(int)))","min":1},{"name":"at","type":"int"},{"name":"key","type":"int"},{"name":"t","type":"int","min":2,"max":1000}],"result":"list(list(list(int)))","computation":{"kind":"formula","value":"if is_leaf(tr[at]) then set(tr, at, [insert(tr[at][0], slot(tr[at][0], key), key), []]) else (if is_full(tr[child_at(tr, at, key)], t) then split_child(tr, at, slot(tr[at][0], key), t) else tr)"},"examples":[{"args":[[[[1,3],[]]],0,2,2],"value":[[[1,2,3],[]]]},{"args":[[[[2],[1,2]],[[1],[]],[[3,4],[]]],0,5,2],"value":[[[2],[1,2]],[[1],[]],[[3,4],[]]]},{"args":[[[[1,3],[]]],1,2,2],"raise":"index_error"}]}').
tq_btree_sheet(descend, '{"name":"descend","params":[{"name":"tr","type":"list(list(list(int)))","min":1},{"name":"at","type":"int"},{"name":"key","type":"int"},{"name":"t","type":"int","min":2,"max":1000}],"result":"int","computation":{"kind":"formula","value":"if is_full(tr[child_at(tr, at, key)], t) then (if key > tr[child_at(tr, at, key)][0][t - 1] then len(tr) else child_at(tr, at, key)) else child_at(tr, at, key)"},"examples":[{"args":[[[[2],[1,2]],[[1],[]],[[3,4],[]]],0,5,2],"value":2},{"args":[[[[5],[1,2]],[[1,2,3],[]],[[6],[]]],0,3,2],"value":3},{"args":[[[[5],[1,2]],[[1,2,3],[]],[[6],[]]],0,1,2],"value":1},{"args":[[[[2],[1,2]],[[1],[]],[[3,4],[]]],-1,5,2],"raise":"index_error"}]}').
tq_btree_sheet(child_at, '{"name":"child_at","params":[{"name":"tr","type":"list(list(list(int)))","min":1},{"name":"at","type":"int"},{"name":"key","type":"int"}],"result":"int","computation":{"kind":"formula","value":"tr[at][1][slot(tr[at][0], key)]"},"examples":[{"args":[[[[10],[1,2]],[[5],[]],[[15],[]]],0,12],"value":2},{"args":[[[[10],[1,2]],[[5],[]],[[15],[]]],0,3],"value":1},{"args":[[[[10],[1,2]],[[5],[]],[[15],[]]],1,12],"raise":"index_error"}]}').
tq_btree_sheet(split_child, '{"name":"split_child","params":[{"name":"tr","type":"list(list(list(int)))","min":1},{"name":"x","type":"int"},{"name":"i","type":"int"},{"name":"t","type":"int","min":2,"max":1000}],"result":"list(list(list(int)))","computation":{"kind":"formula","value":"split_at(tr, x, i, t, tr[x][1][i])"},"examples":[{"args":[[[[],[1]],[[1,2,3],[]]],0,0,2],"value":[[[2],[1,2]],[[1],[]],[[3],[]]]},{"args":[[[[],[1]],[[1,2,3],[]]],0,1,2],"raise":"index_error"}]}').
tq_btree_sheet(split_at, '{"name":"split_at","params":[{"name":"tr","type":"list(list(list(int)))","min":1},{"name":"x","type":"int"},{"name":"i","type":"int"},{"name":"t","type":"int","min":2,"max":1000},{"name":"c","type":"int"}],"result":"list(list(list(int)))","computation":{"kind":"formula","value":"append(set(set(tr, c, left_half(tr[c], t)), x, [insert(tr[x][0], i, tr[c][0][t - 1]), insert(tr[x][1], i + 1, len(tr))]), right_half(tr[c], t))"},"examples":[{"args":[[[[],[1]],[[1,2,3],[]]],0,0,2,1],"value":[[[2],[1,2]],[[1],[]],[[3],[]]]},{"args":[[[[],[1]],[[1,2,3],[]]],0,0,2,2],"raise":"index_error"}]}').
tq_btree_sheet(left_half, '{"name":"left_half","params":[{"name":"node","type":"list(list(int))","min":2,"max":2},{"name":"t","type":"int","min":2,"max":1000}],"result":"list(list(int))","computation":{"kind":"formula","value":"[sublist(node[0], 0, t - 1), if len(node[1]) == 0 then [] else sublist(node[1], 0, t)]"},"examples":[{"args":[[[1,2,3],[]],2],"value":[[1],[]]},{"args":[[[1,2,3],[4,5,6,7]],2],"value":[[1],[4,5]]},{"args":[[[1,2,3],[]],7],"raise":"index_error"}]}').
tq_btree_sheet(right_half, '{"name":"right_half","params":[{"name":"node","type":"list(list(int))","min":2,"max":2},{"name":"t","type":"int","min":2,"max":1000}],"result":"list(list(int))","computation":{"kind":"formula","value":"[sublist(node[0], t, 2 * t - 1), if len(node[1]) == 0 then [] else sublist(node[1], t, 2 * t)]"},"examples":[{"args":[[[1,2,3],[]],2],"value":[[3],[]]},{"args":[[[1,2,3],[4,5,6,7]],2],"value":[[3],[6,7]]},{"args":[[[1,2,3],[]],3],"raise":"index_error"}]}').
tq_btree_sheet(is_full, '{"name":"is_full","params":[{"name":"node","type":"list(list(int))","min":2,"max":2},{"name":"t","type":"int","min":2,"max":1000}],"result":"bool","computation":{"kind":"formula","value":"len(node[0]) == 2 * t - 1"},"examples":[{"args":[[[1,2,3],[]],2],"value":true},{"args":[[[1],[]],2],"value":false}]}').
tq_btree_sheet(is_leaf, '{"name":"is_leaf","params":[{"name":"node","type":"list(list(int))","min":2,"max":2}],"result":"bool","computation":{"kind":"formula","value":"len(node[1]) == 0"},"examples":[{"args":[[[1],[]]],"value":true},{"args":[[[1],[1,2]]],"value":false}]}').
tq_btree_sheet(slot, '{"name":"slot","params":[{"name":"keys","type":"list(int)"},{"name":"key","type":"int"}],"result":"int","computation":{"kind":"first","var":"j","from":"0","to":"len(keys) - 1","where":"key < keys[j]","otherwise":"len(keys)"},"examples":[{"args":[[10,20,30],25],"value":2},{"args":[[],5],"value":0},{"args":[[10],10],"value":1}]}').
tq_btree_sheet(has, '{"name":"has","params":[{"name":"keys","type":"list(int)"},{"name":"key","type":"int"}],"result":"bool","computation":{"kind":"any","var":"j","from":"0","to":"len(keys) - 1","where":"keys[j] == key"},"examples":[{"args":[[1,2,3],2],"value":true},{"args":[[],1],"value":false}]}').
tq_btree_sheet(levels_of, '{"name":"levels_of","params":[{"name":"tree","type":"list(list(list(int)))"}],"result":"list(list(list(int)))","computation":{"kind":"iterate","state":[{"name":"levels","start":"[]"},{"name":"frontier","start":"if len(tree) == 0 then [] else [0]"}],"while":"len(frontier) > 0","update":[{"name":"levels","value":"append(levels, keys_of(tree, frontier))"},{"name":"frontier","value":"children_of(tree, frontier)"}],"result":"levels"},"examples":[{"args":[[]],"value":[]},{"args":[[[[2],[1,2]],[[1],[]],[[3,4,5],[]]]],"value":[[[2]],[[1],[3,4,5]]]}]}').
tq_btree_sheet(keys_of, '{"name":"keys_of","params":[{"name":"tree","type":"list(list(list(int)))"},{"name":"frontier","type":"list(int)"}],"result":"list(list(int))","computation":{"kind":"fold","var":"i","from":"0","to":"len(frontier) - 1","start":"[]","op":"add","term":"[tree[frontier[i]][0]]"},"examples":[{"args":[[[[2],[1,2]],[[1],[]],[[3,4,5],[]]],[1,2]],"value":[[1],[3,4,5]]},{"args":[[],[]],"value":[]},{"args":[[],[0]],"raise":"index_error"}]}').
tq_btree_sheet(children_of, '{"name":"children_of","params":[{"name":"tree","type":"list(list(list(int)))"},{"name":"frontier","type":"list(int)"}],"result":"list(int)","computation":{"kind":"fold","var":"i","from":"0","to":"len(frontier) - 1","start":"[]","op":"add","term":"tree[frontier[i]][1]"},"examples":[{"args":[[[[2],[1,2]],[[1],[]],[[3,4,5],[]]],[0]],"value":[1,2]},{"args":[[[[2],[1,2]],[[1],[]],[[3,4,5],[]]],[1,2]],"value":[]},{"args":[[],[0]],"raise":"index_error"}]}').

tq_btree_sheets(Sheets) :-
    findall(S, ( tq_btree_sheet(_, T), json_parse(T, J), plan_sheet(J, S, []) ), Sheets).

%% Key lists for btree_build: a size, a seed and a degree each.
tq_btree_cases(Cases) :-
    findall(Ks-T, ( member(N, [0, 1, 2, 3, 5, 8, 13, 21, 34]), member(T, [2, 3]),
                    member(Seed, [1, 2]), M is max(1, N * 2),
                    findall(K, ( between(1, N, I), K is (I * 7919 + Seed * 104729) mod M - M // 3 ), Ks) ),
            Cases).

%% A B-Tree of minimum degree T over the pool: every node reached once
%% from node 0, the keys in order and each once, each node's count of
%% keys in range (the root 1 to 2T - 1, the others T - 1 to 2T - 1), an
%% inner node's children one more than its keys, every leaf at one
%% depth.
tq_btree_ok([], _, Keys) :- !, Keys == [].
tq_btree_ok(Tree, T, Keys) :-
    sort(Keys, Want),
    tq_bt_node(Tree, T, 0, root, 0, Ds, Got, Seen),
    Got == Want,
    sort(Ds, [_]),
    length(Tree, N), N1 is N - 1, numlist(0, N1, All),
    msort(Seen, All).

tq_bt_node(Tree, T, At, Kind, Depth, Ds, Keys, [At|Seen]) :-
    nth0(At, Tree, [Ks, Cs]),
    length(Ks, NK),
    Max is 2 * T - 1, ( Kind == root -> Min = 1 ; Min is T - 1 ),
    NK >= Min, NK =< Max,
    (   Cs == []
    ->  Ds = [Depth], Keys = Ks, Seen = []
    ;   length(Cs, NC), NC =:= NK + 1,
        D1 is Depth + 1,
        tq_bt_children(Cs, Ks, Tree, T, D1, Ds, Keys, Seen)
    ).

tq_bt_children([C], [], Tree, T, D, Ds, Keys, Seen) :- !,
    tq_bt_node(Tree, T, C, inner, D, Ds, Keys, Seen).
tq_bt_children([C|Cs], [K|Ks], Tree, T, D, Ds, Keys, Seen) :-
    tq_bt_node(Tree, T, C, inner, D, Ds1, K1, S1),
    tq_bt_children(Cs, Ks, Tree, T, D, Ds2, K2, S2),
    append(Ds1, Ds2, Ds), append(K1, [K|K2], Keys), append(S1, S2, Seen).

lists :-
    section('lists'),
    findall(F, tq_list_sheet(F, _), Fs), length(Fs, NF),
    tq_list_sheets(Sheets), length(Sheets, NS),
    check('every hand-written sheet of lists reads', NS, NF),
    plan_program(lists, Sheets, P, Es),
    check('the sheets make a program that passes the check', Es, []),
    plan_examples(P, Sheets, Ms),
    check('every example, by the reference', Ms, []),
    plan_edges(P, Sheets, [steps(20000)], Fe),
    check('no edge of theirs is a fault', Fe, []),
    P = program(_, Defs),
    memberchk(function(squares, _, _, SB), Defs),
    check('a fold that adds lists puts each term after the value',
          SB, [assign(items, list(int, [])), assign(i, int(0)),
               while(binary(le, var(i), binary(sub, unary(len, var(xs)), int(1))),
                     [assign(items, binary(concat, var(items),
                                           list(int, [binary(mul, get(var(xs), var(i)), get(var(xs), var(i)))]))),
                      assign(i, binary(add, var(i), int(1)))]),
               return(var(items))]),
    memberchk(function(reverse_list, _, _, [RS|_]), Defs),
    check('a state that starts as [] takes its elements\' type from its update', RS,
          assign(r, list(int, []))),
    memberchk(function(with_zero, _, _, WB), Defs),
    check('an int in a list of floats is made a float', WB,
          [return(binary(concat, list(float, [unary(float, int(0))]), var(xs)))]),
    tq_edges('{"name":"sum_list","params":[{"name":"xs","type":"list(int)"}],"result":"int","computation":{"kind":"fold","var":"i","from":"0","to":"len(xs) - 1","start":"0","op":"add","term":"xs[i]"},"examples":[{"args":[[1,2,3]],"value":6},{"args":[[]],"value":0}]}', FO),
    check('a list\'s edges hold the edges of its elements: an overflow no example names, said', FO,
          ['edge sum_list([0,1,-1,2,-2] (a list of 20 elements, its first 5 these)): raises int_overflow, and no example of sum_list raises it: where the task means it, add an example that raises it; where it does not, change the computation or give the range the task allows (for the elements of a list too)',
           'edge sum_list([0,1,-1,2,-2] (a list of 60 elements, its first 5 these)): raises int_overflow, and no example of sum_list raises it: where the task means it, add an example that raises it; where it does not, change the computation or give the range the task allows (for the elements of a list too)']),
    tq_edges('{"name":"count_pairs","params":[{"name":"xs","type":"list(int)","max":100000}],"result":"int","computation":{"kind":"count","var":"i","from":"0","to":"len(xs) * len(xs) - 1","where":"xs[i quot len(xs)] == xs[i rem len(xs)]"},"examples":[{"args":[[1,2,1]],"value":5},{"args":[[]],"value":0}]}', FQ),
    check('a list\'s max length is an edge, the first example\'s list repeated, 10 000 elements at most', FQ,
          ['edge count_pairs([1,2,1,1,2] (a list of 10000 elements, its first 5 these)): no outcome within 20000 steps; every input in the ranges of the parameters must give its outcome within 20000 steps: choose a computation of fewer steps, or give the range the task allows (min, max)']),
    RK = '{"name":"root_key","params":[{"name":"nodes","type":"list(list(int))"}],"result":"int","computation":{"kind":"formula","value":"nodes[0][0]"},"examples":[{"args":[[[5,-1,-1]]],"value":5},{"args":[[[7,1,-1],[3,-1,-1]]],"value":7}]}',
    tq_edges(RK, FR),
    check('a list of lists (a tree\'s nodes): its edge is the empty list, no nodes of its type\'s values', FR,
          ['edge root_key([]): raises index_error, and no example of root_key raises it: where the task means it, add an example that raises it; where it does not, change the computation or give the range the task allows']),
    atomic_list_concat(RParts, '"type":"list(list(int))"', RK),
    atomic_list_concat(RParts, '"type":"list(list(int))","min":1,"max":50', RK2),
    tq_edges(RK2, FR2),
    check('with min 1: the example\'s list repeated to 50 nodes keeps each index on a node, and no fault', FR2, []),
    AT = '{"name":"at","params":[{"name":"xs","type":"list(int)"},{"name":"i","type":"int"}],"result":"int","computation":{"kind":"formula","value":"xs[i]"},"examples":[{"args":[[5,6],1],"value":6}]}',
    LO = '{"name":"last_of","params":[{"name":"xs","type":"list(int)"}],"result":"int","requires":[{"when":"len(xs) == 0","raise":"empty"}],"computation":{"kind":"formula","value":"at(xs, len(xs) - 1)"},"examples":[{"args":[[1,2]],"value":2},{"args":[[]],"raise":"empty"}]}',
    tq_edges(AT, FA),
    check('a function no other calls: an index_error no example names is a fault', FA,
          ['edge at([],1): raises index_error, and no example of at raises it: where the task means it, add an example that raises it; where it does not, change the computation or give the range the task allows',
           'edge at([5],1): raises index_error, and no example of at raises it: where the task means it, add an example that raises it; where it does not, change the computation or give the range the task allows',
           'edge at([5,6],-1): raises index_error, and no example of at raises it: where the task means it, add an example that raises it; where it does not, change the computation or give the range the task allows']),
    findall(S, ( member(T, [AT, LO]), json_parse(T, J), plan_sheet(J, S, []) ), HS),
    plan_program(h, HS, HP, []),
    plan_edges(HP, HS, [steps(20000)], FH),
    check('a helper, which another function calls: its index is its caller\'s to give, and no fault', FH, []),
    tq_btree_sheets(BS), length(BS, NB),
    check('the B-Tree: every sheet reads', NB, 19),
    plan_program(btree, BS, BP, BE),
    check('the B-Tree: the sheets make a program that passes the check', BE, []),
    plan_examples(BP, BS, BM),
    check('the B-Tree: every example, by the reference', BM, []),
    plan_edges(BP, BS, BF),
    check('the B-Tree: no edge is a fault, at a million steps an edge', BF, []),
    tq_btree_cases(Cases), length(Cases, NC),
    check('the B-Tree: the key lists', NC, 36),
    findall(Ks-T-O, ( member(Ks-T, Cases),
                      program_call(BP, btree_build, [Ks, T], [steps(5000000)], O),
                      \+ ( O = value(Tr), tq_btree_ok(Tr, T, Ks) ) ), BadT),
    check('the B-Tree: every tree btree_build makes is a B-Tree of its keys', BadT, []),
    findall(Ks-T-K-O, ( member(Ks-T, Cases),
                        program_call(BP, btree_build, [Ks, T], [steps(5000000)], value(Tr)),
                        member(K, Ks),
                        program_call(BP, btree_contains, [Tr, K], O), O \== value(true) ), BadK),
    check('the B-Tree: each key put in is found', BadK, []),
    findall(Ks-T-K, ( member(Ks-T, Cases), Ks \== [],
                      program_call(BP, btree_build, [Ks, T], [steps(5000000)], value(Tr)),
                      max_list(Ks, Mx), K is Mx + 1,
                      \+ program_call(BP, btree_contains, [Tr, K], value(false)) ), BadN),
    check('the B-Tree: a key not put in is not found', BadN, []),
    program_call(BP, btree_insert, [[[[1,2,3],[]]], 4, 1], O1),
    check('the B-Tree: a degree under 2 is out of its range', O1, raised(out_of_range)),
    plan_task_check(BP, btree_levels, BW),
    check('the B-Tree: btree_levels gives every case of the task', BW, []).

%% Each writer's program: the sheets' examples, and every function over
%% the edges of its parameters' types (an int from the small set, as a
%% loop's bound); the lists' sheets the same; the B-Tree's btree_build of
%% each key list and its btree_contains of the trees the reference made.
written(Target) :-
    format(atom(T), 'the templates, written as ~w', [Target]),
    section(T),
    (   tq_here(Target)
    ->  tq_sheets(Sheets),
        plan_program(kinds, Sheets, P, []),
        tq_sheet_calls(Sheets, Cs),
        tq_written(Target, P, Cs, ''),
        tq_list_sheets(LS),
        plan_program(lists, LS, LP, []),
        tq_sheet_calls(LS, LCs),
        tq_written(Target, LP, LCs, 'the lists: '),
        tq_btree_sheets(BS),
        plan_program(btree, BS, BP, []),
        tq_btree_calls(BP, BCs),
        tq_written(Target, BP, BCs, 'the B-Tree: ')
    ;   format("  SKIP: no ~w here~n", [Target])
    ).

tq_sheet_calls(Sheets, Cs) :-
    findall(call(F, A), ( member(sheet(F, _, _, _, _, Exs, _), Sheets), member(example(A, _), Exs) ), C1),
    findall(call(F, A), ( member(sheet(F, Ps, _, _, _, _, _), Sheets), tq_args(Ps, A) ), C2),
    append(C1, C2, Cs).

tq_btree_calls(BP, Cs) :-
    tq_btree_cases(Cases),
    findall(call(btree_build, [Ks, T]), member(Ks-T, Cases), C1),
    findall(call(btree_contains, [Tr, K]),
            ( member(Ks-T, Cases),
              program_call(BP, btree_build, [Ks, T], [steps(5000000)], value(Tr)),
              member(K, [-5, 0, 3, 17]) ), C2),
    append(C1, C2, Cs).

tq_written(Target, P, Cs, Pre) :-
    findall(I-C, nth1(I, Cs, C), Calls),
    length(Calls, N),
    program_run(Target, P, Calls, R),
    (   R = outcomes(Pairs)
    ->  findall(F/A-O-W, ( member(I-call(F, A), Calls), memberchk(I-O, Pairs),
                           program_call(P, F, A, [steps(5000000)], W), O \== W ), Bad),
        length(Pairs, NP),
        atom_concat(Pre, 'a line for each call', L1),
        check(L1, NP, N),
        atom_concat(Pre, 'calls where the written program and the reference differ', L2),
        check(L2, Bad, [])
    ;   atom_concat(Pre, 'the written program runs', L3),
        check(L3, R, outcomes)
    ).

tq_args([], []).
tq_args([param(_, T)|Ps], [V|Vs]) :-
    ( T == int -> S = small ; S = T ),
    program_values(S, Vals),
    member(V, Vals),
    tq_args(Ps, Vs).

%% ---- the rounds --------------------------------------------------------------------

rounds :-
    section('the rounds with the model (a stub)'),
    tq_sheet(factorial, Good),
    atom_concat('{"functions":[', Good, G0), atom_concat(G0, ']}', GoodReply),
    tq_wrong_factorial(Wrong),
    retractall(reason_live_stub(_, _, _)),
    assertz(reason_live_stub('the factorial of n', plan, Wrong)),
    assertz(reason_live_stub('formulas give the value 120', plan_repair, GoodReply)),
    program_plan('the factorial of n', [name(fact)], R1),
    (   R1 = planned(P1, _, Log1)
    ->  (   Log1 = [round(plan, [Mismatch]), round(plan_repair, [])],
            sub_atom(Mismatch, _, _, _, 'example factorial(5): the example says the value 100, and the sheet\'s formulas give the value 120')
        ->  GotRounds = said
        ;   GotRounds = Log1
        ),
        check('a wrong example, then a reply corrected: the rounds', GotRounds, said),
        plan_task_check(P1, factorial, W1),
        check('the program planned gives every case of the task', W1, [])
    ;   check('a wrong example, then a reply corrected', R1, planned)
    ),
    retractall(reason_live_stub(_, _, _)),
    assertz(reason_live_stub('no json', plan, 'I cannot do that.')),
    program_plan('no json', [repairs(0)], R2),
    check('a reply with no JSON', R2,
          failed(['the reply has no JSON object that reads'], [round(plan, ['the reply has no JSON object that reads'])])),
    retractall(reason_live_stub(_, _, _)),
    assertz(reason_live_stub('two faults', plan, '{"functions":[{"name":"f","params":[{"name":"n","type":"int"}],"result":"int","computation":{"kind":"formula","value":"n // 2"},"examples":[{"args":[4],"value":2}]}]}')),
    assertz(reason_live_stub('write `quot\'', plan_repair, '{"functions":[{"name":"f","params":[{"name":"n","type":"int"}],"result":"int","computation":{"kind":"formula","value":"n quot 2"},"examples":[{"args":[4],"value":2},{"args":[-3],"value":-1}]}]}')),
    program_plan('two faults', [], R3),
    (   R3 = planned(_, _, Log3)
    ->  findall(K, member(round(_, K), Log3), Ks3),
        maplist(length, Ks3, Ns3),
        check('a sheet that does not read, then one that does: faults a round', Ns3, [1, 0])
    ;   check('a sheet that does not read, then one that does', R3, planned)
    ),
    retractall(reason_live_stub(_, _, _)),
    assertz(reason_live_stub('always wrong', plan, Wrong)),
    assertz(reason_live_stub('always wrong', plan_repair, Wrong)),
    program_plan('always wrong', [repairs(2)], R4),
    (   R4 = failed(_, Log4) -> length(Log4, N4) ; N4 = R4 ),
    check('the repairs spent: one round and two repairs, then failed', N4, 3),
    retractall(reason_live_stub(_, _, _)),
    assertz(reason_live_stub('a helper', plan, '{"functions":[{"name":"is_prime","params":[{"name":"n","type":"int","max":10000}],"result":"bool","computation":{"kind":"formula","value":"n >= 2 and no_divisor(n)"},"examples":[{"args":[7],"value":true},{"args":[9],"value":false}]},{"name":"no_divisor","params":[{"name":"n","type":"int","min":0,"max":10000}],"result":"bool","computation":{"kind":"all","var":"d","from":"2","to":"n - 1","where":"n rem d != 0"},"examples":[{"args":[7],"value":true},{"args":[8],"value":false}]}]}')),
    program_plan('a helper', [], R5),
    (   R5 = planned(P5, _, _)
    ->  plan_task_check(P5, is_prime, W5),
        check('a function and its helper, in one reply', W5, [])
    ;   check('a function and its helper', R5, planned)
    ),
    retractall(reason_live_stub(_, _, _)),
    tq_isqrt_linear(L), tq_isqrt_halving(H),
    atomic_list_concat(['{"functions":[', L, ']}'], LR),
    atomic_list_concat(['{"functions":[', H, ']}'], HR),
    assertz(reason_live_stub('the isqrt', plan, LR)),
    assertz(reason_live_stub('edge isqrt(2147483647): no outcome', plan_repair, HR)),
    program_plan('the isqrt', [edges(steps(20000))], R6),
    (   R6 = planned(P6, _, Log6)
    ->  findall(N6, ( member(round(_, K6), Log6), length(K6, N6) ), Ns6),
        check('an edge with no outcome, then a computation that halves: faults a round', Ns6, [1, 0]),
        plan_task_check(P6, isqrt, W6),
        check('and the program gives every case of the task, 2^63 - 1 too', W6, [])
    ;   check('an edge with no outcome, then a computation that halves', R6, planned)
    ),
    program_plan('the isqrt', [edges(false), repairs(0)], R7),
    (   R7 = planned(_, _, Log7) -> true ; Log7 = R7 ),
    check('with no edge check, the search up through 0 to n is made', Log7, [round(plan, [])]),
    %% asked of ask.pl alone, as this file loads it
    rc_double_sheet(Sheet8),
    retractall(reason_live_stub(_, _, _)),
    assertz(reason_live_stub('the double of n', plan, Sheet8)),
    program_plan('twice(n: int) -> int: the double of n.', [repairs(0)], R8),
    ( R8 = failed([F8], _) -> rc_has(F8, 'the program has no function twice([int]) -> int, which the task names', G8) ; G8 = R8 ),
    check('a program without the function that the task names is refused (3.1.0: planned)', G8, yes),
    retractall(reason_live_stub(_, _, _)).

tq_wrong_factorial('{"functions":[{"name":"factorial","params":[{"name":"n","type":"int"}],"result":"int","requires":[{"when":"n < 0","raise":"negative_input"}],"computation":{"kind":"fold","var":"i","from":"1","to":"n","start":"1","op":"mul","term":"i"},"examples":[{"args":[5],"value":100},{"args":[0],"value":1}]}]}').

%% ---- what the review of 2027-01-01 found in the sheets (3.1.0) ----------------------

%% One function f of the int n (and the string s, the bool p) planned from supplied facts.
rc_given(Fields, Opts, R) :-
    atomic_list_concat(['{"functions":[{"name":"f","params":[{"name":"n","type":"int"},{"name":"s","type":"string"},{"name":"p","type":"bool"}],', Fields, '}]}'], J),
    ( catch(program_plan_given(J, Opts, R0), E, R0 = threw(E)) -> R = R0 ; R = no_result ).

rc_fault(Fields, F) :-
    rc_given(Fields, [edges(false)], R),
    ( R = failed([F|_], _) -> true ; F = R ).

rc_formula_fault(V, F) :-
    atomic_list_concat(['"result":"int","computation":{"kind":"formula","value":"', V, '"},"examples":[{"args":[1,"a",true],"value":1},{"args":[2,"b",true],"value":2}]'], J),
    rc_fault(J, F).

rc_has(F, Part, Got) :- ( atom(F), sub_atom(F, _, _, _, Part) -> Got = yes ; Got = no(F) ).
rc_hasnt(F, Part, Got) :- ( atom(F), \+ sub_atom(F, _, _, _, Part) -> Got = yes ; Got = no(F) ).

ints :-
    section('two ints are one value or two'),
    rc_given('"result":"int","computation":{"kind":"formula","value":"86400 * n + 1"},"examples":[{"args":[100,"a",true],"value":8640000},{"args":[365,"a",true],"value":31536000}]', [edges(false)], R),
    ( R = failed([_, _], _) -> G = two_faults ; G = R ),
    check('a formula one too much past a million is a fault of both examples', G, two_faults),
    ( pls_same(value([1000000]), value([1000001])) -> G2 = same ; G2 = different ),
    check('in a list too', G2, different),
    ( pls_same(value(33.333333), value(33.333333333)) -> G3 = same ; G3 = different ),
    check('a float keeps its tolerance', G3, same),
    ( catch(pls_same(value(9223372036854775807), value(-1)), E, G4 = threw(E)) -> ( var(G4) -> G4 = same ; true ) ; G4 = different ),
    check('two ints whose difference is past 64 bits', G4, different),
    ( plt_same(value(12586269025), value(12586269024)) -> G5 = same ; G5 = different ),
    check('the tasks\' check the same', G5, different).

mod_names :-
    section('mod: the remainder with the sign of the right side, or a function of that name'),
    rc_given('"result":"int","computation":{"kind":"formula","value":"(n % 7) * 100 + n mod -7"},"examples":[{"args":[10,"a",true],"value":296},{"args":[-1,"a",true],"value":599}]', [], R1),
    ( R1 = planned(P1, _, _) -> findall(O, ( member(N, [-10, -7, 0, 9223372036854775807]), program_call(P1, f, [N, "", true], O) ), G1) ; G1 = R1 ),
    check('as Python\'s % gives it, each sign, the greatest int too', G1, [value(397), value(0), value(0), value(0)]),
    J = '{"functions":[{"name":"weekday_after","params":[{"name":"day","type":"int","min":0,"max":6},{"name":"shift","type":"int","min":-1000,"max":1000}],"result":"int","computation":{"kind":"formula","value":"mod(day + shift, 7)"},"examples":[{"args":[1,3],"value":4},{"args":[6,2],"value":1}]}',
    H = ',{"name":"mod","params":[{"name":"a","type":"int"},{"name":"m","type":"int","min":1}],"result":"int","computation":{"kind":"formula","value":"(a rem m + m) rem m + 100 * (a quot 1000)"},"examples":[{"args":[-1,7],"value":6},{"args":[9,7],"value":2}]}',
    atomic_list_concat([J, ']}'], J1), atomic_list_concat([J, H, ']}'], J2),
    program_plan_given(J1, [], R2), ( R2 = planned(P2, _, _) -> program_call(P2, weekday_after, [0, -1], O2) ; O2 = R2 ),
    check('mod(a, b) with no function of that name', O2, value(6)),
    program_plan_given(J2, [edges(false)], R3),
    ( R3 = planned(P3, _, _) -> program_call(P3, weekday_after, [0, -1], O3), program_call(P3, mod, [1001, 7], O4) ; O3 = R3, O4 = none ),
    check('and with one: the sheets\' own function runs', O3-O4, value(6)-value(100)),
    rc_formula_fault('s mod 2', F5), rc_has(F5, 'quot and rem take two ints', G5), check('of a string it is a fault', G5, yes),
    rc_given('"result":"int","computation":{"kind":"formula","value":"if n > 5 then [][0] quot 2 else n mod 5"},"examples":[{"args":[1,"a",true],"value":1},{"args":[2,"b",true],"value":2}]', [edges(false)], R6),
    ( R6 = planned(_, _, _) -> G6 = planned ; G6 = R6 ),
    check('an element of the empty list is an int where one is wanted', G6, planned).

least_int :-
    section('the least int\'s literal in a formula at fault'),
    rc_fault('"result":"int","computation":{"kind":"fold","var":"i","from":"0","to":"n","start":"-9223372036854775808","op":"max","term":"i * i rem 7"},"examples":[{"args":[5,"a",true],"value":5},{"args":[1,"a",true],"value":1}]', F1),
    rc_has(F1, 'fold (start) `-9223372036854775808` at characters 1-20', G1),
    check('a wrong example is said, the literal with its place', G1, yes),
    rc_formula_fault('len(-9223372036854775808 + n)', F2),
    rc_has(F2, 'at characters 1-29', G2),
    check('a type fault is said', G2, yes),
    %% its negative is no int: the formula reads, and raises when it runs
    plan_formula('-(-9223372036854775808)', R3),
    check('a minus before the least int reads', R3, ok(un(neg, num(int, -9223372036854775808)))),
    %% an element of [] has no type of its own
    rc_formula_fault('len(sublist([1], [][1], 2))', F4),
    rc_has(F4, 'give the error index_error', G4),
    check('an element of [] is taken where a call wants an int, and asked for when it runs', G4, yes),
    rc_formula_fault('if [][0] then 1 else 2', F5),
    rc_has(F5, '`[][0]\' is a ?, and a condition must be a bool', G5),
    check('and a fault about one names no variable of the reader', G5, yes).

no_reply :-
    section('a model that gives no reply'),
    retractall(reason_live_stub(_, _, _)),
    assertz(reason_live_stub('another task', plan, x)),
    ( program_plan('the double of n', [], R1) -> true ; R1 = no_result ),
    check('the first question', R1, failed(['the model gave no reply'], [round(plan, ['the model gave no reply'])])),
    assertz(reason_live_stub('the half of n', plan, 'I cannot.')),
    ( program_plan('the half of n', [], R2) -> true ; R2 = no_result ),
    check('the repair question: the first round stays in the log', R2,
          failed(['the model gave no reply'], [round(plan, ['the reply has no JSON object that reads']), round(plan_repair, ['the model gave no reply'])])),
    retractall(reason_live_stub(_, _, _)).

loose_reply :-
    section('a reply that is no JSON'),
    forall(member(T, ['{functions: [{name: "f"}]}', 'I think { this } is hard', '{"functions": [{"name": "f", "x": nul}]}', '{"functions": 1e400}']),
           ( ( catch(program_plan_given(T, [], R0), E, R0 = threw(E)) -> true ; R0 = no_result ),
             check(T, R0, failed(['the reply has no JSON object that reads'], [round(given, ['the reply has no JSON object that reads'])])) )),
    rc_double_sheet(Sheet),
    retractall(reason_live_stub(_, _, _)),
    assertz(reason_live_stub('the double of n', plan, 'I cannot do {this}.')),
    assertz(reason_live_stub('the double of n', plan_repair, Sheet)),
    answer(program_plan('the double of n', [], R1), R1, G1),
    ( G1 = planned(_, _, Log1) -> findall(N1, ( member(round(_, F1), Log1), length(F1, N1) ), Ns1) ; Ns1 = G1 ),
    check('a word in braces and then a sheet: the repair round is asked, and the program made', Ns1, [1, 0]),
    retractall(reason_live_stub(_, _, _)),
    atom_concat(Head, '}', Sheet), atom_concat(Head, ',"ok":true,}', Loose), !,
    answer(program_plan_given(Loose, [], R2), R2, G2), ( G2 = planned(_, _, _) -> P2 = planned ; P2 = G2 ),
    check('a sheet with a true and a comma too many reads (3.1.0: a type error)', P2, planned).

%% A fact sheet that is right at the first reading: double(n) is n * 2.
rc_double_sheet('{"functions":[{"name":"double","params":[{"name":"n","type":"int","min":0,"max":1000}],"result":"int","requires":[],"computation":{"kind":"formula","value":"n * 2"},"examples":[{"args":[1],"value":2},{"args":[3],"value":6}]}]}').

%% A MODEL THAT RESTS AFTER A FAILED CALL IS NOT ASKED, AND A PLAN ASKED
%% BEFORE IS STILL MADE, from the cache, whatever form the API has (3.1.0: for
%% the local profile and for openai with its own key the answer was `no
%% model'). The URL answers nothing, so a question the cache does not hold
%% gets no reply.
resting :-
    section('a plan from the cache, while the model rests'),
    scratch(Dir),
    forall(member(What-Env, ['the local profile'-['REASON_LIVE_API'-local], 'openai with its own key'-['REASON_LIVE_API'-openai, 'OPENAI_API_KEY'-k],
                             'a key of this library'-['REASON_LIVE_API'-openai, 'REASON_LIVE_KEY'-k]]),
           ( rc_env(['REASON_LIVE_MODEL'-m, 'REASON_LIVE_URL'-'http://127.0.0.1:9/v1/chat/completions', 'REASON_LIVE_RETRIES'-0, 'REASON_API_CACHE'-Dir|Env]),
             rc_kept_plan('the double of n'),
             get_time(Now), nb_setval('$reason_live_rest', Now),
             findall(G, ( member(Task, ['the double of n', 'the half of n']), answer(program_plan(Task, [repairs(0)], R), R, G0),
                          ( G0 = planned(_, _, _) -> G = planned ; G0 = failed(Fs, _) -> G = Fs ; G = G0 ) ), Gs),
             check(What, Gs, [planned, ['the model gave no reply']]) )),
    rc_env(['REASON_LIVE_MODEL'-m, 'REASON_LIVE_API'-local, 'REASON_API_CACHE'-Dir]),
    answer(program_plan('the double of n', R4), R4, G4),
    check('with no URL there is no model, at rest or not', G4, failed(['no model'], [])),
    rc_env([]).

%% The variables of the model unset, then the ones given set.
rc_env(Pairs) :-
    forall(member(V, ['REASON_LIVE_API', 'REASON_LIVE_URL', 'REASON_LIVE_MODEL', 'REASON_LIVE_KEY', 'OPENAI_API_KEY', 'ANTHROPIC_API_KEY',
                      'REASON_LIVE_EFFORT', 'REASON_LIVE_MAX_TOKENS', 'REASON_LIVE_RETRIES', 'REASON_LIVE_JSON_SCHEMA', 'REASON_API_CACHE']),
           catch(unsetenv(V), _, true)),
    forall(member(V-X, Pairs), setenv(V, X)),
    nb_setval('$reason_live_rest', 0).

%% The reply to the plan's first question, in the cache as a run before
%% would have left it.
rc_kept_plan(Task) :-
    plan_prompt(System), format(atom(User), 'TASK:~n~w~n~nGive the sheets.', [Task]),
    plan_json_schema_file(File), setenv('REASON_LIVE_JSON_SCHEMA', File),
    lv_url(openai, Url), lv_body(openai, Url, m, 8000, System, User, Body),
    unsetenv('REASON_LIVE_JSON_SCHEMA'),
    json_codes(Body, Cs), reason_api_cache_file(Url, Cs, Kept),
    rc_double_sheet(Sheet),
    json_codes(json([choices-[json([index-0, message-json([role-assistant, content-Sheet]), finish_reason-stop])]]), Reply),
    reason_api_cache_put(Kept, Reply).

blame :-
    section('a mismatch names the part that gave the outcome'),
    rc_fault('"result":"int","requires":[{"when":"n <= 0","raise":"negative_input"}],"computation":{"kind":"formula","value":"n * 2"},"examples":[{"args":[0,"a",true],"value":0},{"args":[3,"a",true],"value":6}]', F1),
    rc_has(F1, 'requires 1 (when) `n <= 0`', G1), check('a refusal that raised: its condition is named', G1, yes),
    rc_hasnt(F1, 'failing formula node', G2), check('and the value\'s formula, which was not reached, is not', G2, yes),
    J = '{"functions":[{"name":"g","params":[{"name":"n","type":"int"}],"result":"int","computation":{"kind":"formula","value":"half(n - 1) + 1"},"examples":[{"args":[5],"value":3},{"args":[0],"value":1}]},{"name":"half","params":[{"name":"k","type":"int","min":0}],"result":"int","computation":{"kind":"formula","value":"k quot 2"},"examples":[{"args":[4],"value":2},{"args":[5],"value":2}]}]}',
    program_plan_given(J, [edges(false)], R), ( R = failed([F3|_], _) -> true ; F3 = R ),
    rc_hasnt(F3, 'range mismatch', G3), check('a helper\'s out_of_range is no fault of the example\'s arguments', G3, yes),
    rc_has(F3, 'half(n - 1) + 1', G4), check('and the formula that calls it is named', G4, yes),
    J5 = '{"functions":[{"name":"h","params":[{"name":"n","type":"int","min":0,"max":1}],"result":"int","computation":{"kind":"formula","value":"n * 2"},"examples":[{"args":[5],"value":10},{"args":[1],"value":2}]}]}',
    program_plan_given(J5, [edges(false)], R5), ( R5 = failed([F5|_], _) -> true ; F5 = R5 ),
    rc_has(F5, 'range mismatch', G5), check('an argument outside its own range still is', G5, yes).

rc_loop(States, While, Updates, F) :-
    atomic_list_concat(['"result":"int","computation":{"kind":"iterate","state":[', States, '],"while":"', While, '","update":[', Updates, '],"result":"0"},"examples":[{"args":[2000000,"a",true],"value":1},{"args":[1,"a",true],"value":0}]'], J),
    rc_fault(J, F).

loops :-
    section('a loop that does not end, and one that is only long'),
    rc_loop('{"name":"i","start":"0"}', 'i < n', '{"name":"i","value":"if i < n then i + 1 else i"}', F1),
    rc_hasnt(F1, 'loop progress', G1), check('the guard is the loop\'s own condition: no fault of the update', G1, yes),
    rc_loop('{"name":"a","start":"n"},{"name":"b","start":"1"}', 'a != b', '{"name":"a","value":"if a > b then a - b else a"},{"name":"b","value":"if b > a then b - a else b"}', F2),
    rc_hasnt(F2, 'loop progress', G2), check('a != b, a > b and b > a: one of the two goes down', G2, yes),
    rc_loop('{"name":"i","start":"0"}', 'i < n', '{"name":"i","value":"if n > 5 then i else i + 1"}', F3),
    rc_has(F3, 'loop progress fault: while `i < n` can repeat', G3), check('a guard that holds for ever is still named', G3, yes),
    rc_loop('{"name":"i","start":"0"},{"name":"hi","start":"n"}', 'i < hi', '{"name":"i","value":"if p then i else i + 1"}', F4),
    rc_hasnt(F4, 'control state `hi` has no update', G4), check('a constant bound beside it is not', G4, yes),
    rc_loop('{"name":"k","start":"n"}', 'n > 2', '{"name":"k","value":"k - 1"}', F5),
    rc_has(F5, 'names no state', G5), check('a condition that names no state is named', G5, yes).

edges_range :-
    section('an edge inside the range that a helper refuses'),
    J = '{"functions":[{"name":"g","params":[{"name":"n","type":"int"}],"result":"int","computation":{"kind":"formula","value":"last_digit(n) + 1"},"examples":[{"args":[5],"value":6},{"args":[17],"value":8}]},{"name":"last_digit","params":[{"name":"k","type":"int","min":0,"max":1000}],"result":"int","computation":{"kind":"formula","value":"k rem 10"},"examples":[{"args":[4],"value":4},{"args":[15],"value":5}]}]}',
    program_plan_given(J, [], R), ( R = failed([F|_], _) -> true ; F = R ),
    rc_has(F, 'raises out_of_range, and no example of g raises it', G),
    check('the function the task names must not refuse what its own range allows', G, yes).

random_inputs :-
    section('the random inputs lie in the declared ranges'),
    forall(member(r(T, Lo, Hi), [r(int, -1, 1000000000), r(int, -1000000000, 10), r(int, any, -100), r(int, 9223372036854775000, any), r(int, -9223372036854775808, -9223372036854775800),
                                 r(int, 10, 10), r(int, any, -9223372036854775800), r(int, 9223372036854775800, 9223372036854775807),
                                 r(float, 0, 100), r(float, 1, any), r(float, 5000, 9000), r(float, -5.0, 1000000.0), r(float, any, -100.0), r(string, 32, 32), r(string, 30, 100), r(list(int), 32, 32), r(int, any, any), r(string, 0, 3)]),
           ( S = sheet(f, [param(x, T)], int, [], none, [], [x-range(Lo, Hi)]),
             ( catch(plan_random_calls([S], [count(50), seed(7)], Cs), _, fail) -> true ; Cs = [] ),
             findall(V, ( member(_-[V], Cs), rc_in(V, Lo, Hi) ), In), length(In, N),
             format(atom(L), '~w from ~w to ~w', [T, Lo, Hi]), check(L, N, 50) )).

rc_in(V, Lo, Hi) :-
    ( number(V) -> N = V ; string(V) -> string_length(V, N) ; length(V, N) ),
    ( Lo == any -> true ; N >= Lo ), ( Hi == any -> true ; N =< Hi ).

deep :-
    section('brackets nested at the left'),
    numlist(1, 14, Ks), foldl([K, T0, T]>>format(atom(T), '(~w * 2 + ~d)', [T0, K]), Ks, n, Text),
    atomic_list_concat(['"result":"int","computation":{"kind":"formula","value":"', Text, '"},"examples":[{"args":[0,"a",true],"value":1},{"args":[1,"a",true],"value":2}]'], J),
    call_with_inference_limit(rc_fault(J, F), 5000000, Lim),
    ( Lim == inference_limit_exceeded -> G = too_long ; rc_has(F, 'the example says the value 1', G) ),
    check('fourteen levels and a wrong example: the fault within five million inferences', G, yes).

near :-
    section('a syntax fault\'s place is the token the parser stopped at'),
    forall(member(T-P, ['(a + b) * (c - d))'-'near characters 18-18,', 'n * 2 + n n'-'near characters 11-11,', 'a and and b'-'near characters 7-9,',
                        '((a + b) * c'-'near the end of the formula after character 12,', '(a + b'-'near the end of the formula after character 6,',
                        'a "x y"'-'near characters 3-7,', 'xs[]'-'near characters 4-4,', 'n +'-'near the end of the formula after character 3,']),
           ( plan_formula(T, error(M)), rc_has(M, P, G), check(T, G, yes) )).

spans :-
    section('a type fault\'s place'),
    rc_formula_fault('len(s) + code(s, s)', F1), rc_hasnt(F1, 'at characters 4', G1), check('the first text that looks alike is not the place', G1, yes),
    rc_formula_fault('if n mod 2 == 0 && !p then s else 0', F2), rc_hasnt(F2, 'at characters 37', G2), check('no place past the end of the model\'s own 35 characters', G2, yes),
    rc_formula_fault('(n) rem (s)', F3), rc_has(F3, '`n rem s` at characters 1-11', G3), check('rem between two brackets has its place', G3, yes),
    rc_formula_fault('n +\\n  len(n)', F4), rc_has(F4, 'line 2, column 3', G4), check('a second line', G4, yes).

prompt_sheets :-
    section('the prompt\'s own sheets'),
    plan_prompt(System), atomic_list_concat(Lines, '\n', System),
    findall(L, ( member(L, Lines), sub_atom(L, 0, _, _, '{"functions":[{') ), Ls), length(Ls, N), check('whole sheets in the prompt', N, 3),
    forall(member(L, Ls), ( program_plan_given(L, [], R), ( R = planned(_, _, _) -> G = planned ; G = R ), sub_atom(L, 23, 12, _, H), check(H, G, planned) )).

big_floats :-
    section('a float past an int in an int\'s example'),
    rc_fault('"result":"int","computation":{"kind":"formula","value":"n"},"examples":[{"args":[1e19,"a",true],"raise":"int_overflow"},{"args":[1,"a",true],"value":1}]', F),
    check('said', F, 'f: example 1: an argument is not of its parameter\'s type').

said_again :-
    section('a formula said again reads as itself'),
    forall(member(T, ['(if c then a else b) or d', '(a == b) == c', '(a < b) != (c < d)', 'a or (if b then c else d)', 'f(if a then b else c, d)']),
           ( plan_formula(T, ok(A)), plan_said(A, S), plan_formula(S, R), check(T, R, ok(A)) )).


%% ---- the second reading of the sheets (3.1.0) ----------------------------------------

%% A sheet f of the float x, its formula and its examples.
rc_of_float(V, Exs, R) :-
    atomic_list_concat(['{"functions":[{"name":"f","params":[{"name":"x","type":"float","min":0.0,"max":1000.0}],"result":"float","computation":{"kind":"formula","value":"', V, '"},"examples":[', Exs, ']}]}'], J),
    program_plan_given(J, [edges(false)], R).

rc_small_floats :-
    section('floats under 1'),
    Exs = '{"args":[1.0],"value":1e-9},{"args":[0.5],"value":5e-10}',
    rc_of_float('x / 1000000.0', Exs, R1), ( R1 = failed([F1|_], _) -> true ; F1 = R1 ),
    rc_has(F1, 'the example says the value 1.0e-9, and the sheet\'s formulas give the value 1.0e-6', G1),
    check('nanometres in metres, a thousand times too much, are a fault', G1, yes),
    rc_of_float('0.0', Exs, R2), ( R2 = failed([_, _], _) -> G2 = two_faults ; G2 = R2 ), check('and so is 0 for each of them', G2, two_faults),
    rc_of_float('x / 1000000000.0', Exs, R3), ( R3 = planned(_, _, _) -> G3 = planned ; G3 = R3 ), check('the right formula is planned', G3, planned),
    rc_of_float('x / 30.0', '{"args":[1.0],"value":0.033333},{"args":[100.0],"value":3.333333}', R4), ( R4 = planned(_, _, _) -> G4 = planned ; G4 = R4 ),
    check('and a thirtieth that a model rounds to six places', G4, planned),
    findall(W, ( member(A-B, [0.0-1.2e-16, 1.0e-9-0.0, 0.0-9.5e-7, [0.5, 2.0e-8]-[0.5, 3.0e-8], [0.000123]-[0.00012345]]), ( pls_same(value(A), value(B)) -> W = same ; W = different ) ), G5),
    check('an example that says 0 takes a rounding error, no other value takes 0; in a list each element', G5, [same, different, different, different, same]),
    ( plt_same(value(2.0e-10), value(0.0)) -> G6 = same ; G6 = different ), check('the tasks\' check the same', G6, different).

rc_no_refusal :-
    section('an example\'s error that nothing raises, and a helper that refuses'),
    rc_fault('"result":"int","computation":{"kind":"formula","value":"n * 2"},"examples":[{"args":[-1,"a",true],"raise":"negative_input"},{"args":[3,"a",true],"value":6}]', F1),
    rc_has(F1, 'no refusal of these sheets raises negative_input', G1), check('the missing refusal is named', G1, yes),
    rc_hasnt(F1, 'n * 2', G2), check('and the right formula is not', G2, yes),
    rc_fault('"result":"int","requires":[{"when":"n < -5","raise":"negative_input"}],"computation":{"kind":"formula","value":"n * 2"},"examples":[{"args":[-1,"a",true],"raise":"negative_input"},{"args":[3,"a",true],"value":6}]', F3),
    rc_has(F3, 'requires 1 (when) `n < -5`', G3), check('a refusal with that name and a wrong condition is named', G3, yes),
    rc_fault('"result":"int","computation":{"kind":"first","var":"v","from":"1","to":"n","where":"v > 3","otherwise_raise":"none_found"},"examples":[{"args":[9,"a",true],"raise":"none_found"},{"args":[2,"a",true],"raise":"none_found"}]', F4),
    rc_has(F4, 'first (where) `v > 3`', G4), check('an error of a search that finds nothing is one that the sheet has', G4, yes),
    J = '{"functions":[{"name":"g","params":[{"name":"n","type":"int"}],"result":"int","computation":{"kind":"formula","value":"half(n - 1) + 1"},"examples":[{"args":[5],"value":3},{"args":[0],"value":1}]},{"name":"half","params":[{"name":"k","type":"int","min":0}],"result":"int","computation":{"kind":"formula","value":"k quot 2"},"examples":[{"args":[4],"value":2},{"args":[5],"value":2}]}]}',
    program_plan_given(J, [edges(false)], R5), ( R5 = failed([F5|_], _) -> true ; F5 = R5 ),
    rc_has(F5, 'a function that the formulas call refused its argument', G5), check('a helper that refuses its argument is said', G5, yes).

rc_own_text :-
    section('a fault quotes the text that the model wrote, and counts its place there'),
    forall(member(V-P, ['if p && n > 0 then s else n'-'`s` at characters 20-20,', 'if n % 2 == 0 && !p then s else 0'-'`s` at characters 26-26,', 'len(n % 2 == 0)'-'`len(n rem 2 == 0)` at characters 1-15,',
                        'p && n >'-'`p && n >\' does not read: it ends where a value was wanted [near the end of the formula after character 8,',
                        'p && n = 1'-'[near characters 8-8,', 'n + 1 // 2'-'[near characters 7-8,', 'n ** 2'-'[near characters 3-4,', 'if 0 < n < 9 then 1 else 2'-'[near characters 10-10,',
                        '1 + quot(n)'-'[near characters 5-8,', 'len(\'$\' + s) + $ n'-'[near characters 16-16,', 'len(\'N\') + N'-'[near characters 12-12,', 'n + 3n'-'[near characters 5-6,', 'n + 99999999999999999999'-'[near characters 5-24,']),
           ( rc_formula_fault(V, F), rc_has(F, P, G), check(V, G, yes) )),
    rc_formula_fault('if p && !(n > 0) || n % 2 == 1 then n * 7 else n', F2), rc_has(F2, 'at characters 1-48,', G2), check('a wrong example too', G2, yes),
    numlist(1, 14, Ks), foldl([K, T0, T]>>format(atom(T), '(~w * 2 + ~d)', [T0, K]), Ks, n, Text), atom_length(Text, L3),
    rc_formula_fault(Text, F3), format(atom(P3), 'at characters 1-~d,', [L3]), rc_has(F3, P3, G3), check('and of fourteen brackets nested at the left', G3, yes).

%% The sentence for a loop that had no outcome, without the million steps.
rc_stall(States, While, Updates, T) :-
    atomic_list_concat(['{"name":"f","params":[{"name":"n","type":"int"},{"name":"m","type":"int"}],"result":"int","computation":{"kind":"iterate","state":[', States, '],"while":"', While, '","update":[', Updates, '],"result":"0"},"examples":[]}'], J0),
    json_parse(J0, J), plan_sheet(J, sheet(_, _, _, _, C, _, _), []),
    plan_mismatch_said(mismatch(f, [5, 5], value(1), limit, C), T).

rc_or_loop :-
    section('a loop whose condition is an or'),
    Ss = '{"name":"i","start":"0"},{"name":"j","start":"0"}',
    rc_stall(Ss, 'i < n or j < m', '{"name":"i","value":"if i < n then i + 1 else i"},{"name":"j","value":"if j < m then j + 1 else j"}', T1),
    rc_hasnt(T1, 'loop progress', G1), check('one of the two moves in each turn: no fault of the updates', G1, yes),
    rc_stall(Ss, 'not (i >= n and j >= m)', '{"name":"i","value":"if i < n then i + 1 else i"},{"name":"j","value":"if j < m then j + 1 else j"}', T2),
    rc_hasnt(T2, 'loop progress', G2), check('the same said with not and and', G2, yes),
    rc_stall(Ss, 'i < n or j < m', '{"name":"i","value":"if i < n then i + 1 else i"},{"name":"j","value":"if j < m and i >= 9 then j + 1 else j"}', T3),
    rc_has(T3, 'loop progress fault: while `i < n or j < m` can repeat', G3), check('where j waits for an i that has stopped, both are named', G3, yes),
    findall(W, ( between(1, 9, K), format(atom(W), 'i == ~d or j == ~d', [K, K]) ), Ws), atomic_list_concat(Ws, ') and (', W0), format(atom(W4), '(~w) and i < 0 and i > 0', [W0]),
    statistics(inferences, I0),
    rc_stall(Ss, W4, '{"name":"i","value":"if i > 9 then i + 1 else i"},{"name":"j","value":"if j > 9 then j + 1 else j"}', T4),
    statistics(inferences, I1), ( I1 - I0 < 20000000 -> G4 = T4 ; G4 = too_long ),
    rc_hasnt(G4, 'loop progress', G5), check('a condition with many ors is asked within a bound', G5, yes).

%% A text doubled for ever passes the million steps in twenty turns, so the
%% budget of each example costs nothing here; of a loop that only counts it is
%% some ten seconds, for each example that has no answer.
rc_endless :-
    section('one example with no answer stands for the others'),
    rc_given('"result":"int","computation":{"kind":"iterate","state":[{"name":"t","start":"s"}],"while":"len(t) < n","update":[{"name":"t","value":"if p then t + t else \'\'"}],"result":"len(t)"},"examples":[{"args":[1,"ab",true],"value":2},{"args":[9000000,"ab",true],"value":2},{"args":[9000000,"abc",true],"value":3},{"args":[5,"ab",true],"value":7},{"args":[9000000,"abcd",true],"value":4}]', [edges(false)], R1),
    ( R1 = failed(Fs1, _) -> findall(W, ( member(F, Fs1), ( sub_atom(F, _, _, _, 'no answer within a million steps') -> W = no_answer ; sub_atom(F, _, _, _, 'the value 7, and the sheet\'s formulas give the value 8') -> W = another_value ; W = F ) ), G1) ; G1 = R1 ),
    check('the first with no answer is said, and the wrong value after it', G1, [no_answer, another_value]),
    rc_given('"result":"int","computation":{"kind":"iterate","state":[{"name":"t","start":"s"}],"while":"len(t) < n","update":[{"name":"t","value":"t + t"}],"result":"len(t)"},"examples":[{"args":[1,"ab",true],"value":2},{"args":[9,"ab",true],"value":16},{"args":[100000,"ab",true],"value":131072}]', [edges(false)], R2),
    ( R2 = planned(_, _, _) -> G2 = planned ; G2 = R2 ), check('long examples that have their answers', G2, planned).

%% The lengths of the strings or lists that the edge check gives a parameter.
rc_lengths(T, Lo, Hi, Ex, Ns) :-
    plan_edge_calls([sheet(f, [param(x, T)], int, [], none, [example([Ex], value(0))], [x-range(Lo, Hi)])], Cs),
    findall(N, ( member(_-[V], Cs), ( string(V) -> string_length(V, N) ; length(V, N) ) ), Ns).

rc_edge_lengths :-
    section('the lengths of the edge inputs'),
    forall(member(e(T, Lo, Hi, Ex, Want), [e(string, 0, 1000000, "ab", 500), e(string, 0, 40, "ab", 40), e(string, 600, 5000, "ab", 600), e(list(int), 0, 1000000000, [1], 10000), e(list(int), 3, 3, [1], 3)]),
           ( rc_lengths(T, Lo, Hi, Ex, Ns), max_list(Ns, G), format(atom(L), 'the longest ~w from ~w to ~w', [T, Lo, Hi]), check(L, G, Want) )),
    findall(N, ( member(T-Ex, [string-"ab", list(int)-[1], list(list(int))-[[1]]]), rc_lengths(T, 20000, any, Ex, Ns), member(N, Ns), N < 20000 ), G2),
    check('none is shorter than the range allows', G2, []),
    J = '{"functions":[{"name":"twice_each","params":[{"name":"s","type":"string","min":0,"max":1000000}],"result":"string","computation":{"kind":"fold","var":"v","from":"0","to":"len(s) - 1","start":"\'\'","op":"add","term":"char(code(s, v)) + char(code(s, v))"},"examples":[{"args":["ab"],"value":"aabb"},{"args":[""],"value":""}]}]}',
    program_plan_given(J, [], R3), ( R3 = planned(_, _, _) -> G3 = planned ; G3 = R3 ),
    check('a text built one character at a time is no fault', G3, planned).

%% ranges for the elements of a list (3.2.0)
rc_items :-
    section('ranges for the elements of a list'),
    rc_shares(',"items":{"min":1,"max":9}', P1), rc_shares('', P2), rc_shares(',"items":{"min":0,"max":9}', P3),
    tq_edges(P1, F1), check('a division by each element, which is 1 to 9', F1, []),
    tq_edges(P2, F2), check('no range for the elements: a 0 that the rules made is no fault', F2, []),
    tq_edges(P3, F3), ( F3 = [T3|_] -> rc_has(T3, 'raises zero_division, and no example of shares raises it', G3) ; G3 = F3 ), check('a range that holds 0', G3, yes),
    json_parse(P1, J1), plan_sheet(J1, S1, []),
    plan_random_calls([S1], [count(40)], Calls),
    findall(X, ( member(_-[Xs], Calls), member(X, Xs), \+ ( X >= 1, X =< 9 ) ), Out), check('the random inputs keep to it', Out, []),
    rc_faults('"name":"xs","type":"list(int)","items":{"min":5,"max":1}', A1), rc_has(A1, 'parameter xs[i]: min 5 is greater than max 1', B1), check('the two ends the wrong way round', B1, yes),
    rc_faults('"name":"xs","type":"int","items":{"min":5}', A2), rc_has(A2, 'parameter xs: items is for the elements of a list: {"min": A, "max": B}; it was {"min":5}', B2), check('items of an int', B2, yes),
    rc_faults('"name":"xs","type":"list(string)","items":{"min":-1}', A3), rc_has(A3, 'parameter xs[i] is a string: its min is a length', B3), check('a text\'s items are lengths', B3, yes),
    json_parse('{"name":"rows","params":[{"name":"t","type":"list(list(int))","min":1,"items":{"min":2,"max":2,"items":{"min":-5,"max":40}}}],"result":"int","computation":{"kind":"formula","value":"t[0][1]"},"examples":[{"args":[[[1,2],[3,4]]],"value":2}]}', J4),
    plan_sheet(J4, S4, E4), S4 = sheet(_, _, _, _, _, _, R4), check('a table: rows of two, each int with its range', E4-R4, []-[t-range(1, any), item(t)-range(2, 2), item(item(t))-range(-5, 40)]),
    plan_edge_calls([S4], C4), findall(A, member(_-[A], C4), As4), check('the edges of a table: every int at an end', As4, [[[-5, -5], [-5, -5]], [[40, 40], [40, 40]]]).

rc_shares(Items, T) :-
    atomic_list_concat(['{"name":"shares","params":[{"name":"xs","type":"list(int)"', Items, '}],"result":"int","computation":{"kind":"fold","var":"i","from":"0","to":"len(xs) - 1","start":"0","op":"add","term":"1000 quot xs[i]"},"examples":[{"args":[[2,5]],"value":700},{"args":[[]],"value":0}]}'], T).

rc_faults(Param, Fault) :-
    atomic_list_concat(['{"name":"f","params":[{', Param, '}],"result":"int","computation":{"kind":"formula","value":"1"},"examples":[]}'], T),
    json_parse(T, J), plan_sheet(J, _, Fs), ( Fs = [Fault|_] -> true ; Fault = none ).

%% values that nobody named, and functions that others call (3.2.0)
rc_made_values :-
    section('an edge that nobody named, and a helper\'s'),
    FW = '{"name":"first_word","params":[{"name":"s","type":"string"}],"result":"string","requires":[REQ],"computation":{"kind":"formula","value":"substring(s, 0, 3) + char(code(s, 3))"},"examples":[{"args":["red car"],"value":"red "}]}',
    rc_put(FW, '', FW1), rc_put(FW, '{"when":"len(s) == 0","raise":"empty"}', FW2),
    tq_edges(FW2, F2), check('a text that the rules made raises index_error: no fault', F2, []),
    tq_edges(FW1, F1), findall(x, ( member(X, F1), sub_atom(X, _, _, _, 'edge first_word("")') ), N1), check('the empty text is one that the task can name', N1, [x]),
    json_parse('{"name":"step","params":[{"name":"a","type":"int"},{"name":"b","type":"int"}],"result":"int","computation":{"kind":"formula","value":"a - b"},"examples":[{"args":[5,3],"value":2}]}', J3),
    json_parse('{"name":"top","params":[{"name":"n","type":"int","min":0,"max":9}],"result":"int","computation":{"kind":"formula","value":"step(n, 4)"},"examples":[{"args":[5],"value":1}]}', J4),
    plan_sheet(J3, S3, []), plan_sheet(J4, S4, []), plan_program(top, [S3, S4], P, []),
    plan_edges(P, [S3, S4], F3), check('a helper has no edges of its own', F3, []),
    plan_program(step, [S3], P1, []), plan_edges(P1, [S3], F4), length(F4, N4), check('the same function alone: its overflows are faults', N4, 3),
    plan_edges(P1, [S3], [helpers([step])], F5), check('and with helpers([step]) they are not', F5, []).

rc_put(T0, V, T) :- atomic_list_concat(Ps, 'REQ', T0), atomic_list_concat(Ps, V, T).

%% a definition of many cases (3.2.0)
rc_many_cases :-
    section('the cases of a definition have no limit'),
    findall(C, ( between(1, 12, I), format(atom(C), 'if n == ~d then (if n > ~d then 0 else ~d) else ', [I, I, I]) ), Cs),
    atomic_list_concat(Cs, '', Body), format(atom(T), '{"name":"c","params":[{"name":"n","type":"int"}],"result":"int","computation":{"kind":"formula","value":"~w0"},"examples":[{"args":[7],"value":7},{"args":[12],"value":12},{"args":[13],"value":0}]}', [Body]),
    json_parse(T, J), plan_sheet(J, S, E), check('twelve cases, each with an if of its own', E, []),
    plan_program(c, [S], P, E2), check('they make a program', E2, []), plan_examples(P, [S], M), check('which is right', M, []),
    %% many ifs between which there is work: each is a variable
    findall(C, ( between(1, 11, I), format(atom(C), 'if n > ~d then ~d else 0', [I, I]) ), Is), atomic_list_concat(Is, ', ', L0),
    format(atom(T2), '{"name":"steps","params":[{"name":"n","type":"int"}],"result":"list(int)","computation":{"kind":"formula","value":"[~w, if n > 20 then (if n > 30 then 3 else 2) else 1]"},"examples":[{"args":[4],"value":[1,2,3,0,0,0,0,0,0,0,0,1]},{"args":[25],"value":[1,2,3,4,5,6,7,8,9,10,11,2]},{"args":[31],"value":[1,2,3,4,5,6,7,8,9,10,11,3]}]}', [L0]),
    json_parse(T2, J2), plan_sheet(J2, S2, E4), plan_program(steps, [S2], P2, E5), plan_examples(P2, [S2], M2), check('a list with thirteen ifs', E4-E5-M2, []-[]-[]),
    P2 = program(_, [function(steps, _, _, B2)]), length(B2, N2), check('each a variable, then the list', N2, 13),
    forall(member(T3, [python, c, cocolog]), ( tq_here(T3) -> tq_written(T3, P2, [call(steps, [4]), call(steps, [25]), call(steps, [31])], 'many ifs: ') ; true )).

%% 3.2.0: the findings of a reader who tried to break the change above
rc_many_ifs_right :-
    section('many ifs: the time, the order of the errors, the names, the limit of a condition'),
    findall(C, ( between(1, 40, I), format(atom(C), 'if n == ~d then (if n > ~d then 0 else ~d) else ', [I, I, I]) ), Cs), atomic_list_concat(Cs, '', Body), atom_concat(Body, '0', V1), rc_formula([n-int], int, V1, P1),
    statistics(cputime, C0), program_source(c, P1, _), statistics(cputime, C1), D is C1 - C0, ( D < 2 -> In = soon ; In = D ), check('the C text of forty cases (the time doubled with each)', In, soon),
    findall(C, ( between(1, 30, I), format(atom(C), '(if n > ~d then ~d + ', [I, I]) ), Ns), findall(' else 1)', between(1, 30, _), Es), append(Ns, ['0'|Es], Xs), atomic_list_concat(Xs, '', V2), atom_concat('20 + ', V2, V2b),
    statistics(cputime, C2), rc_formula([n-int], int, V2b, P2), statistics(cputime, C3), D2 is C3 - C2, ( D2 < 2 -> In2 = soon ; In2 = D2 ), program_call(P2, c, [31], O2), check('thirty ifs, each in a branch of the one before', In2-O2, soon-value(485)),
    forall(member(K, [7, 8]),
           ( findall(C, ( between(1, K, I), format(atom(C), ' + (if n > ~d then 1 else 0)', [I]) ), Ks), atomic_list_concat(Ks, '', KT), atom_concat('1 quot n + (if n == 0 then code(s, 5) else 1)', KT, V3), rc_formula([n-int, s-string], int, V3, P3),
             program_call(P3, c, [0, abc], O3), N3 is K + 1, format(atom(L3), 'the first error of the formula is the one that is raised, with ~d ifs', [N3]), check(L3, O3, raised(zero_division)) )),
    forall(member(K-Want, [8-made, 9-refused]),
           ( findall(C, ( between(1, K, I), format(atom(C), '(if n > ~d then 1 else 0)', [I]) ), Ks4), atomic_list_concat(Ks4, ' + ', S4), format(atom(W4), '(~w) > 2', [S4]),
             format(atom(T4), '{"name":"c","params":[{"name":"n","type":"int"}],"result":"int","requires":[{"when":"~w","raise":"many"}],"computation":{"kind":"formula","value":"n"},"examples":[{"args":[1],"value":1},{"args":[9],"raise":"many"}]}', [W4]),
             json_parse(T4, J4), plan_sheet(J4, S4b, _), plan_program(c, [S4b], _, E4), ( E4 == [] -> G4 = made ; E4 = [F4|_], rc_has(F4, 'a condition may hold eight if', yes) -> G4 = refused ; G4 = E4 ),
             format(atom(L4), 'a condition with ~d ifs', [K]), check(L4, G4, Want) )),
    findall(C, ( between(1, 9, I), format(atom(C), '(if n > ~d then 1 else 0)', [I]) ), Ks5), atomic_list_concat(Ks5, ' + ', V5), atom_concat('len(if n > 3 then [] else []) + ', V5, V5b), rc_formula([n-int], int, V5b, P5), program_call(P5, c, [4], O5), check('a list of no type among them', O5, value(3)),
    findall(C, ( between(1, 9, I), format(atom(C), '(if n > ~d then [1] else [])', [I]) ), Ks6), atomic_list_concat(['[0.5]'|Ks6], ' + ', V6),
    format(atom(T6), '{"name":"c","params":[{"name":"n","type":"int"}],"result":"list(float)","computation":{"kind":"formula","value":"~w"},"examples":[{"args":[0],"value":[0.5]}]}', [V6]), json_parse(T6, J6), plan_sheet(J6, S6, _), plan_program(c, [S6], _, E6), ( E6 = [F6|_] -> true ; F6 = E6 ),
    rc_has(F6, 'chosen_list_int is `if n > 1 then [1] else []\'', G6), check('a fault that names a variable of the rules says what it stands for', G6, yes).

rc_formula(Ps, R, V, P) :-
    findall(json([name-N, type-T]), member(N-T, Ps), PJ), findall(A, ( member(_-T, Ps), ( T == string -> A = abc ; A = 1 ) ), As),
    plan_sheet(json([name-c, params-PJ, result-R, computation-json([kind-formula, value-V]), examples-[json([args-As, value-0])]]), S, E), ( E == [] -> plan_program(c, [S], P, _) ; P = E ).

rc_asked_edges :-
    section('the edges: a function that the task names, a range with the empty list first, a range with no bound'),
    Avg = '{"functions":[{"name":"above_average","params":[{"name":"xs","type":"list(int)","max":5,"items":{"min":0,"max":9}}],"result":"int","computation":{"kind":"count","var":"i","from":"0","to":"len(xs) - 1","where":"float(xs[i]) > average(xs)"},"examples":[{"args":[[1,2,9]],"value":3},{"args":[[3]],"value":1}]},{"name":"average","params":[{"name":"xs","type":"list(int)","max":5,"items":{"min":0,"max":9}}],"result":"float","computation":{"kind":"formula","value":"1.0 / float(len(xs))"},"examples":[{"args":[[1,2]],"value":0.5},{"args":[[3]],"value":1.0}]}]}',
    retractall(reason_live_stub(_, _, _)), assertz(reason_live_stub('TASK', _, Avg)),
    program_plan('above_average(xs: list(int)) -> int: how many are above average(xs: list(int)) -> float.', [name(above_average), repairs(0)], R1), ( R1 = failed([F1|_], _) -> true ; F1 = R1 ), rc_has(F1, 'edge average([]): raises zero_division', G1),
    check('a function that the task asks for has its edges, though another one calls it', G1, yes),
    retractall(reason_live_stub(_, _, _)), assertz(reason_live_stub('TASK', _, Avg)),
    program_plan('above_average(xs: list(int)) -> int: how many are above the average.', [name(above_average), repairs(0)], R2), ( R2 = planned(_, _, _) -> G2 = made ; G2 = R2 ), check('one that it does not name is a helper', G2, made), retractall(reason_live_stub(_, _, _)),
    forall(member(It-Want, ['{"min":1,"max":9}'-[], '{}'-[], '{"min":null,"max":null}'-[]]),
           ( format(atom(T3), '{"name":"shares","params":[{"name":"xs","type":"list(int)","max":50,"items":~w}],"result":"int","computation":{"kind":"fold","var":"i","from":"0","to":"len(xs) - 1","start":"0","op":"add","term":"1000 quot xs[i]"},"examples":[{"args":[[]],"value":0},{"args":[[2,5]],"value":700}]}', [It]),
             json_parse(T3, J3), plan_sheet(J3, S3, _), plan_program(shares, [S3], P3, _), plan_edges(P3, [S3], E3), atom_concat('no element that the rules made up is a fault, with items ', It, L3), check(L3, E3, Want) )).

rc_given_twice :-
    section('a name that stands twice, and a name that is a call'),
    rc_loop('{"name":"i","start":"0"}', 'i < n', '{"name":"i","value":"i + 1"},{"name":"i","value":"i + 2"}', F1),
    rc_has(F1, 'iterate: update gives `i\' two values', G1), check('two updates of one state', G1, yes),
    rc_loop('{"name":"i","start":"0"},{"name":"i","start":"1"}', 'i < n', '{"name":"i","value":"i + 1"}', F2),
    rc_has(F2, 'iterate: state has the name `i\' twice', G2), check('two starts of one state', G2, yes),
    S = '{"name":"f","params":[{"name":"n","type":"int"}],"result":"int","computation":{"kind":"formula","value":"n"},"examples":[{"args":[1],"value":1},{"args":[2],"value":2}]}',
    atomic_list_concat(['{"functions":[', S, ',', S, ']}'], J3), program_plan_given(J3, [], R3),
    check('two sheets of one name', R3, failed(['f: two sheets have this name; give one sheet for each function'], [round(given, ['f: two sheets have this name; give one sheet for each function'])])),
    J4 = '{"functions":[{"name":"weekday_after","params":[{"name":"d","type":"int","min":-100,"max":100}],"result":"int","computation":{"kind":"formula","value":"rem(d, 7)"},"examples":[{"args":[8],"value":1},{"args":[6],"value":6}]},{"name":"rem","params":[{"name":"a","type":"int"},{"name":"m","type":"int","min":1}],"result":"int","computation":{"kind":"formula","value":"(a rem m + m) rem m"},"examples":[{"args":[-1,7],"value":6},{"args":[9,7],"value":2}]}]}',
    program_plan_given(J4, [], R4), ( R4 = failed([F4|_], _) -> true ; F4 = R4 ),
    rc_has(F4, 'and no word of the formulas (and, or, not, quot, rem, if, then, else, true, false); it was rem', G4), check('a helper with the name rem, which no formula would call', G4, yes),
    atomic_list_concat(Parts, 'rem(d, 7)', J4), atomic_list_concat(Parts, 'rest(d, 7)', J50), atomic_list_concat(Parts5, '"name":"rem"', J50), atomic_list_concat(Parts5, '"name":"rest"', J5),
    program_plan_given(J5, [], R5), ( R5 = planned(P5, _, _) -> program_call(P5, weekday_after, [-1], G5) ; G5 = R5 ), check('with a name of its own it runs', G5, value(6)),
    program_plan_given('{"functions":[{"name":"f","params":[{"name":"true","type":"bool"}],"result":"bool","computation":{"kind":"formula","value":"not true"},"examples":[{"args":[false],"value":true},{"args":[true],"value":false}]}]}', [], R6),
    ( R6 = failed([F6|_], _) -> true ; F6 = R6 ), rc_has(F6, 'parameter 1\'s name must be', G6), check('a parameter with the name true, which a formula reads as the value', G6, yes),
    Root = '{"kind":"iterate","state":[{"name":"~w","start":"0"}],"while":"~w * ~w < ~w","update":[{"name":"~w","value":"~w + 1"}],"result":"~w"}',
    forall(member(W-Want, [i-'iterate: state `i\' has the name of a variable of another case', j-planned]),
           ( format(atom(C1), Root, [i, i, i, '-n', i, i, '-i']), format(atom(C2), Root, [W, W, W, n, W, W, W]),
             format(atom(C), '"result":"int","computation":{"kind":"cases","cases":[{"when":"n < 0","computation":~w}],"otherwise":~w},"examples":[{"args":[9,"a",true],"value":3},{"args":[-9,"a",true],"value":-3}]', [C1, C2]),
             rc_given(C, [edges(false)], R7), ( R7 = failed([F7|_], _) -> true ; R7 = planned(_, _, _) -> F7 = planned ; F7 = R7 ),
             rc_has(F7, Want, G7), format(atom(L7), 'the loops of two cases, the second over ~w', [W]), check(L7, G7, yes) )),
    format(atom(C9), Root, [i, i, i, '-n', i, i, '-i']),
    format(atom(D9), '"result":"int","computation":{"kind":"cases","cases":[{"when":"n < 0","computation":~w}],"otherwise":{"kind":"count","var":"i","from":"1","to":"n","where":"i * i < n"}},"examples":[{"args":[9,"a",true],"value":2},{"args":[-9,"a",true],"value":-3}]', [C9]),
    rc_fault(D9, F9), check('a count over the state of another case', F9, 'f: count (var): `i\' is the name of a parameter, of a function or of a variable of another case; the loop\'s variable must be a new name'),
    rc_fault('"result":"int","computation":{"kind":"cases","cases":[{"when":"n > 0","computation":{"kind":"formula","value":"1"}}]},"examples":[{"args":[9,"a",true],"value":1},{"args":[1,"a",true],"value":1}]', F8),
    check('cases with no otherwise', F8, 'f: cases: otherwise, the computation where no case holds, is missing'),
    program_plan_given('{"functions":[{"name":"f","params":[{"name":"A","type":"int"},{"name":"B","type":"int"}],"result":"int","computation":{"kind":"formula","value":"1"},"examples":[{"args":[9,1],"value":1},{"args":[1,1],"value":1}]}]}', [], R10),
    ( R10 = failed(Fs10, _) -> findall(x, ( member(X10, Fs10), sub_atom(X10, _, _, _, 'two parameters have one name') ), Xs10), length(Fs10, N10), G10 = N10-Xs10 ; G10 = R10 ),
    check('two parameters whose names are none: each is said, and not that they are one', G10, 2-[]).

%% What the prompt says of a state with a parameter's name.
rc_state_of_param :-
    section('a state with the name of a parameter'),
    rc_given('"result":"int","computation":{"kind":"iterate","state":[{"name":"n","start":"n * 2"},{"name":"k","start":"n + 1"}],"while":"n < 0","update":[{"name":"n","value":"n + 1"}],"result":"k"},"examples":[{"args":[3,"a",true],"value":7},{"args":[5,"a",true],"value":11}]', [edges(false)], R1),
    ( R1 = planned(_, _, _) -> G1 = planned ; G1 = R1 ), check('its start reads the parameter, and a start after it the state', G1, planned),
    plan_prompt(P2), rc_has(P2, 'its start can read the parameter, and the starts after it read the state', G20), ( G20 == yes -> G2 = said ; G2 = not_said ),
    check('the prompt says so', G2, said).

rc_json_forms :-
    section('what JSON a model writes for a sheet'),
    J1 = '{"functions":[{"name":"fact","params":[{"name":"n","type":"int","min":0,"max":25}],"result":"int","computation":{"kind":"fold","var":"i","from":"1","to":"n","start":"1","op":"mul","term":"i"},"examples":[{"args":[3],"value":6},{"args":[21],"value":51090942171709440000}]}]}',
    program_plan_given(J1, [], R1), ( R1 = failed([F1], _) -> true ; F1 = R1 ),
    rc_has(F1, 'the number 51090942171709440000 is past 64 bits. An int outcome past 64 bits is an error: write "raise": "int_overflow"', G1), check('a value past 64 bits is named', G1, yes),
    atomic_list_concat(Parts, '"value":51090942171709440000', J1), atomic_list_concat(Parts, '"raise":"int_overflow"', J2),
    program_plan_given(J2, [], R2), ( R2 = planned(_, _, _) -> G2 = planned ; G2 = R2 ), check('said as the error it is, it is planned', G2, planned),
    rc_given('"requires":null,"result":"int","computation":{"kind":"formula","value":"n"},"examples":[{"args":[3,"a",true],"value":3,"raise":null},{"args":[4,"a",true],"value":4}]', [edges(false)], R3),
    ( R3 = planned(_, _, _) -> G3 = planned ; G3 = R3 ), check('a field that is null is not given', G3, planned),
    program_plan_given('{"functions":[{"name":"f","params":[{"name":"n","type":"int","min":0,"max":1e9}],"result":"int","computation":{"kind":"formula","value":"n"},"examples":[{"args":[3],"value":3},{"args":[4],"value":4}]}]}', [], R4),
    ( R4 = planned(P4, _, _) -> findall(O, ( member(N, [1000000000, 1000000001]), program_call(P4, f, [N], O) ), G4) ; G4 = R4 ), check('a max of 1e9', G4, [value(1000000000), raised(out_of_range)]),
    program_plan_given('{"functions":[{"name":"answer","params":[],"result":"int","computation":{"kind":"formula","value":"42"},"examples":[{"args":[],"value":42}]}]}', [], R5),
    ( R5 = planned(P5, _, _) -> program_call(P5, answer, [], G5) ; G5 = R5 ), check('a function with no parameter has one example', G5, value(42)),
    rc_fault('"result":"int","computation":{"kind":"formula","value":"n"},"examples":[{"args":[3,"a",true],"value":3}]', F6), check('any other has two', F6, 'f: give two examples at least, each with its outcome'),
    forall(member(K8-C8, [fold-'{"kind":"fold","var":"v","from":"0","to":"n","start":"0","op":"add","term":"(if n > 2 then [7, v] else [])[0]"}', iterate-'{"kind":"iterate","state":[{"name":"k","start":"(if n > 2 then [7] else [])[0]"},{"name":"i","start":"0"}],"while":"i < n","update":[{"name":"k","value":"k + 7"},{"name":"i","value":"i + 1"}],"result":"k"}']),
           ( format(atom(F8), '"result":"int","computation":~w,"examples":[{"args":[3,"a",true],"value":28},{"args":[1,"a",true],"raise":"index_error"}]', [C8]),
             rc_given(F8, [edges(false)], R8), ( R8 = planned(_, _, _) -> G8 = planned ; G8 = R8 ), format(atom(L8), 'an element of a list or of [], in a slot of ~w', [K8]), check(L8, G8, planned) )),
    findall(W, ( member(J7, [@(null), 42, [json([])], "", []]), ( catch(program_plan_given(J7, [], R7), E7, R7 = threw(E7)) -> true ; R7 = no_answer ), ( R7 = failed(Fs7, _) -> W = Fs7 ; W = R7 ) ), G7),
    check('no sheet, whatever stands in its place', G7, [['the reply has no JSON object that reads'], ['the reply has no JSON object that reads'], ['the reply has no JSON object that reads'], ['the reply has no JSON object that reads'], ['the reply has no JSON object that reads']]).

rc_long_outcome :-
    section('a wrong formula that makes a long text'),
    rc_fault('"result":"string","computation":{"kind":"iterate","state":[{"name":"t","start":"s"},{"name":"i","start":"0"}],"while":"i < n","update":[{"name":"t","value":"t + t"},{"name":"i","value":"i + 1"}],"result":"t"},"examples":[{"args":[16,"ab",true],"value":"ab"},{"args":[1,"ab",true],"value":"abab"}]', F),
    rc_has(F, '(its first 300 characters of 131074)', G1), check('the fault says how long it is', G1, yes),
    ( atom(F), atom_length(F, N), N < 1000 -> G2 = short ; G2 = long ), check('and is a question that a model can read', G2, short).

%% ---- the tasks ---------------------------------------------------------------------

tasks :-
    section('the tasks and their check'),
    findall(Id, plan_task(Id, _, _, _), Ids), length(Ids, N),
    check('the tasks', N, 37),
    findall(Id, ( plan_task(Id, F, T, Cs),
                  \+ ( sub_atom(T, 0, _, _, F), length(Cs, K), K >= 4 ) ), Odd),
    check('each task names its function first, with four cases at least', Odd, []),
    tq_sheets(Sheets),
    plan_program(kinds, Sheets, P, []),
    plan_task_check(P, collatz_steps, W1),
    check('a program that gives every case', W1, []),
    plan_task_check(P, factorial, W2),
    check('the hand-written factorial gives every case of the task', W2, []),
    plan_task_check(P, is_palindrome, W5),
    check('the hand-written is_palindrome gives every case of the task', W5, []),
    plan_task_check(P, calculate, W6),
    check('the hand-written calculator of a text gives every case of the task', W6, []),
    plan_task_check(P, fibonacci, W3),
    check('a program with no such function', W3, [no_function(fibonacci)]),
    P = program(Nm, Defs0),
    select(function(factorial, Ps, T, [_|Body]), Defs0, function(factorial, Ps, T, Body), Defs1),
    plan_task_check(program(Nm, Defs1), factorial, W4),
    check('a program without its refusal', W4, [[-1]-raised(negative_input)-value(1)]).

%% ---- the command line ----------------------------------------------------------------

tool :-
    section('the tools, where the model gives no reply'),
    %% nobody listens on port 9 (3.1.0: the bench left such a task out of its
    %% total, and the other tool ended with no word)
    rc_env(['REASON_LIVE_MODEL'-m, 'REASON_LIVE_API'-openai, 'REASON_LIVE_KEY'-k, 'REASON_LIVE_URL'-'http://127.0.0.1:9/v1/chat/completions',
            'REASON_LIVE_RETRIES'-0, 'REASON_LIVE_TIMEOUT'-5, 'REASON_API_CACHE'-off]),
    cocolog_run('-s tools/plan/bench.pl -- --method plan factorial digit_sum 2>/dev/null', Text0, _),
    has('the bench counts both tasks, none made', 'made 0 of 2; every case right 0; cases right 0 of 10', Text0),
    cocolog_run('-s tools/plan/code.pl -- --method plan the factorial of n 2>&1', Text9, Exit9),
    check('the other tool ends with 1', Exit9, 1),
    has('and says why', '- the model gave no reply', Text9),
    rc_env([]),
    section('tools/plan/code.pl --method plan'),
    (   ( getenv('REASON_LIVE_KEY', K1), K1 \== '' ; getenv('ANTHROPIC_API_KEY', K2), K2 \== '' )
    ->  format("  SKIP: a key is set, and the tool would call the model~n", [])
    ;   cocolog_run('-s tools/plan/code.pl -- --method plan the factorial of n 2>&1', Text, Exit),
        check('with no model: the exit', Exit, 1),
        check('with no model: what it says', Text, 'not made: no model')
    ).

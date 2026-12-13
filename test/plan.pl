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
%% file is a string.

:- use_module('test/prelude.pl').
:- use_module('coding/plan/ask.pl').
:- use_module('coding/plan/tasks.pl').
:- use_module('coding/compiler/run.pl').
:- use_module(library(reasoning/reason)).
:- use_module(library(json)).

:- set_prolog_flag(double_quotes, string).

main :-
    retractall(reason_live_stub(_, _, _)),
    forall(member(S, [formulas, sheet_faults, templates, edges,
                      written(cocolog), written(python), written(c),
                      rounds, tasks, tool]),
           once(S)),
    retractall(reason_live_stub(_, _, _)),
    checks_done.

tq_here(cocolog).
tq_here(python) :- shell('command -v python3', _, 0).
tq_here(c) :- shell('command -v clang', _, 0).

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
    check('a formula said again', S1, '(a + b) * c - d quot e rem 2').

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
tq_refused('a[1]', 'no part of a formula').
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
       ['`n / 2\' is a float where an int is wanted']).
tq_bad('{"name":"b2","params":[{"name":"n","type":"int"}],"result":"int","computation":{"kind":"fold","var":"n","from":"1","to":"n","start":"0","op":"add","term":"n"},"examples":[]}',
       ['the loop\'s variable must be a new name']).
tq_bad('{"name":"b3","params":[{"name":"n","type":"int"}],"result":"int","computation":{"kind":"iterate","state":[{"name":"k","start":"n"}],"while":"k > 0","update":[{"name":"j","value":"k - 1"}],"result":"k"},"examples":[]}',
       ['update names `j\', which is no state']).
tq_bad('{"name":"b4","params":[{"name":"n","type":"int"}],"result":"bool","computation":{"kind":"formula","value":"n > 0"},"examples":[{"args":[1, 2],"value":true},{"args":["x"],"value":true},{"args":[1],"value":3}]}',
       ['example 1: args must be a list with one value for each parameter',
        'example 2: an argument is not of its parameter\'s type',
        'example 3: value must be a bool']).
tq_bad('{"name":"Bad5","params":[{"name":"n","type":"str"}],"result":"list","requires":[{"when":"n <","raise":"Neg"}],"computation":{"kind":"loop"}}',
       ['the function\'s name must be a name', 'parameter n\'s type must be int, float, bool or string',
        'the result must be int, float, bool or string', 'requires 1 (when): `n <\' does not read',
        'requires 1 (raise) must be a name', 'computation kind must be one of']).
tq_bad('{"name":"b6","params":[{"name":"x","type":"float"}],"result":"int","computation":{"kind":"formula","value":"if x > 0 then trunc(x) else x"},"examples":[]}',
       ['`x\' is a float where an int is wanted']).
tq_bad('{"name":"b7","params":[{"name":"n","type":"int"}],"result":"int","computation":{"kind":"formula","value":"helper(n) + 1"},"examples":[]}',
       ['`helper\' is no function of this program']).
tq_bad('{"name":"b8","params":[{"name":"n","type":"int"}],"result":"bool","computation":{"kind":"formula","value":"n > 0 and (if n > 5 then n else 0) > 3"},"examples":[]}',
       ['that gives a number or a string may stand as a whole value or in brackets, but not in the right side of `and\' or `or\'']).
tq_bad('{"name":"b13","params":[{"name":"n","type":"int"}],"result":"int","computation":{"kind":"fold","var":"i","from":"1","to":"if n > 0 then n else 0","start":"0","op":"add","term":"i"},"examples":[]}',
       ['nor in a range\'s end']).
tq_bad('{"name":"b14","params":[{"name":"n","type":"int"}],"result":"int","computation":{"kind":"formula","value":"(if n > 1 then 1 else 0) + (if n > 2 then 1 else 0) + (if n > 3 then 1 else 0) + (if n > 4 then 1 else 0) + (if n > 5 then 1 else 0) + (if n > 6 then 1 else 0) + (if n > 7 then 1 else 0) + (if n > 8 then 1 else 0) + (if n > 9 then 1 else 0)"},"examples":[]}',
       ['a formula may hold eight if ... then ... else ... at most']).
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
    P = program(_, Defs),
    memberchk(function(factorial, _, _, Body), Defs),
    check('the fold template, as the IR',
          Body, [if(binary(lt, var(n), int(0)), [raise(negative_input)], []),
                 assign(product, int(1)), assign(i, int(1)),
                 while(binary(le, var(i), var(n)),
                       [assign(product, binary(mul, var(product), var(i))),
                        assign(i, binary(add, var(i), int(1)))]),
                 return(var(product))]),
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
    plan_examples(P, [sheet(halves_over_two, [], int, [], none, [example([2000], value(1))], [])], Ms2),
    findall(T, ( member(M, Ms2), plan_mismatch_said(M, T) ), Ts2),
    check('an example outside the range, said',
          Ts2, ['example halves_over_two(2000): the example says the value 1, and the sheet\'s formulas give the error out_of_range (an argument is outside its parameter\'s min and max)']),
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
                  no_divisor, is_prime, gcd, gcd, collatz_steps, collatz_steps, countdown,
                  reverse_text]),
    nth1(1, Fs, F1),
    check('an input with no outcome, said', F1,
          'edge sum_squares(2147483647): no outcome within 20000 steps; every input in the ranges of the parameters must give its outcome within 20000 steps: choose a computation of fewer steps, or give the range the task allows (min, max)'),
    nth1(9, Fs, F9),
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
    check('a string\'s max length is an edge, the first example\'s string repeated', FS,
          ['edge count_a("bananabananabananaba" (a string of 100000 code points, its first 20 these)): no outcome within 20000 steps; every input in the ranges of the parameters must give its outcome within 20000 steps: choose a computation of fewer steps, or give the range the task allows (min, max)']),
    tq_edges('{"name":"first_code","params":[{"name":"s","type":"string"}],"result":"int","computation":{"kind":"formula","value":"code(s, 0)"},"examples":[{"args":["a"],"value":97},{"args":["é"],"value":233}]}', FI),
    check('an index_error no example names, said', FI,
          ['edge first_code(""): raises index_error, and no example of first_code raises it: where the task means it, add an example that raises it; where it does not, change the computation or give the range the task allows']).

%% Each writer's program: the sheets' examples, and every function over
%% the edges of its parameters' types (an int from the small set, as a
%% loop's bound).
written(Target) :-
    format(atom(T), 'the templates, written as ~w', [Target]),
    section(T),
    (   tq_here(Target)
    ->  tq_sheets(Sheets),
        plan_program(kinds, Sheets, P, []),
        findall(call(F, A), ( member(sheet(F, _, _, _, _, Exs, _), Sheets), member(example(A, _), Exs) ), C1),
        findall(call(F, A), ( member(sheet(F, Ps, _, _, _, _, _), Sheets), tq_args(Ps, A) ), C2),
        append(C1, C2, Cs),
        findall(I-C, nth1(I, Cs, C), Calls),
        length(Calls, N),
        program_run(Target, P, Calls, R),
        (   R = outcomes(Pairs)
        ->  findall(F/A-O-W, ( member(I-call(F, A), Calls), memberchk(I-O, Pairs),
                               program_call(P, F, A, W), O \== W ), Bad),
            length(Pairs, NP),
            check('a line for each call', NP, N),
            check('calls where the written program and the reference differ', Bad, [])
        ;   check('the written program runs', R, outcomes)
        )
    ;   format("  SKIP: no ~w here~n", [Target])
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
    ->  check('a wrong example, then a reply corrected: the rounds',
              Log1, [round(plan, ['example factorial(5): the example says the value 100, and the sheet\'s formulas give the value 120']),
                     round(plan_repair, [])]),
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
    retractall(reason_live_stub(_, _, _)).

tq_wrong_factorial('{"functions":[{"name":"factorial","params":[{"name":"n","type":"int"}],"result":"int","requires":[{"when":"n < 0","raise":"negative_input"}],"computation":{"kind":"fold","var":"i","from":"1","to":"n","start":"1","op":"mul","term":"i"},"examples":[{"args":[5],"value":100},{"args":[0],"value":1}]}]}').

%% ---- the tasks ---------------------------------------------------------------------

tasks :-
    section('the tasks and their check'),
    findall(Id, plan_task(Id, _, _, _), Ids), length(Ids, N),
    check('the tasks', N, 28),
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
    section('tools/plan/code.pl'),
    (   ( getenv('REASON_LIVE_KEY', K1), K1 \== '' ; getenv('ANTHROPIC_API_KEY', K2), K2 \== '' )
    ->  format("  SKIP: a key is set, and the tool would call the model~n", [])
    ;   cocolog_run('-s tools/plan/code.pl -- the factorial of n 2>&1', Text, Exit),
        check('with no model: the exit', Exit, 1),
        check('with no model: what it says', Text, 'not made: no model')
    ).

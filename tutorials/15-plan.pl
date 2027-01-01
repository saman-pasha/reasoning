%% The reasoning tutorial 15 -- a task said in words, made a program: a
%% language model gives the facts, and rules write the code.
%%
%% TIER 2: `use_module(library(reasoning/coding/plan/ask))', over
%% coding/plan/sheet.pl (the sheet, its formula language and the
%% templates), coding/ir/program.pl (the IR and its reference) and the
%% writers of coding/compiler/. The model here is a STUB
%% (reason_live_stub/3): no call leaves the machine.
%%
%%     cocolog -s tutorials/15-plan.pl
%%
%% A MODEL GIVES FACTS, NOT CODE (since 2.4.0). For each function a task
%% needs, the model fills a SHEET: the parameters and their types, the
%% result's type, the inputs the function refuses and the name of each
%% error, WHICH KIND OF COMPUTATION it is -- formula, fold, count, first,
%% all, any or iterate -- the formulas of that kind's slots, and examples
%% with their outcomes. The loops, the order of the steps and where an
%% error is raised are the kind's TEMPLATE, a rule of sheet.pl, which
%% builds the program in the IR of lesson 14; the writers make it Cocolog,
%% Python or C.
%%
%% THE EXAMPLES ARE THE CHECK. Each is run by the IR's reference; where
%% the outcome the model said is not the one its formulas give, the rules
%% say so in a sentence, and the model is asked again with its reply and
%% the sentences (program_plan/3's repair round). The model decides which
%% of the two is wrong; the rules only find that they disagree.
%%
%% THE EDGES (since 2.5.0). A computation can be right on every example
%% and too long at the top of its range. Each number parameter may say the
%% range the task allows (`min', `max'), and the rules run each function
%% on the edges of those ranges: an input with no outcome within a million
%% steps is a fault, and so is an overflow no example names. A range is
%% kept: the program refuses an argument outside it (out_of_range), as
%% nothing checked it there.
%%
%% STRINGS (since 2.6.0). A parameter or a result can be a string: in a
%% formula a text in quotes ('abc'), + of two strings, the comparisons,
%% and six calls -- len, code, substring, char, str and int(s). Section 9
%% makes a calculator of a text such as "12+30". A string's min and max
%% are lengths. A "..." in this lesson is a string.
%%
%% LISTS (since 2.7.0). A type can be list(T), T a type, a list among
%% them: in a formula [a, b, c], xs[i], + of two lists, == and !=, and
%% the calls len, get, set, insert, append, remove and sublist. No call
%% changes a list: each gives a new one. A fold may add lists, so a fold
%% can build a list, or a list of lists. Section 10 makes transpose(m)
%% from four sheets. A tree is a list of nodes that name each other by
%% their indexes: ../test/plan.pl plans a B-Tree so, from nineteen
%% sheets. A list's min and max are lengths.
%%
%% Sections 6, 9 and 10 need a python3 and a clang on the path.

:- use_module(library(reasoning/coding/plan/ask)).
:- use_module(library(reasoning/coding/plan/tasks)).
:- use_module(library(reasoning/coding/compiler/run)).
:- use_module(library(reasoning/coding/ir/program)).
:- use_module(library(reasoning/reason)).
:- use_module(library(json)).

:- set_prolog_flag(double_quotes, string).

main :-
    a_sheet,
    the_formulas,
    the_template,
    the_examples,
    the_rounds,
    written,
    the_task_cases,
    the_edges,
    the_strings,
    the_lists,
    format("~ndone~n", []).

%% ---- 1. a sheet ---------------------------------------------------------------

%% The facts of the factorial, as a model gives them: a fold that
%% multiplies the numbers 1 to n, a refusal of a negative n, and examples.
lesson_sheet('{"name": "factorial", "params": [{"name": "n", "type": "int"}], "result": "int", "requires": [{"when": "n < 0", "raise": "negative_input"}], "computation": {"kind": "fold", "var": "i", "from": "1", "to": "n", "start": "1", "op": "mul", "term": "i"}, "examples": [{"args": [5], "value": 120}, {"args": [0], "value": 1}, {"args": [21], "raise": "int_overflow"}, {"args": [-1], "raise": "negative_input"}]}').

a_sheet :-
    lesson_sheet(T),
    json_parse(T, J),
    plan_sheet(J, sheet(F, Ps, R, _, C, Exs, _), Errors),
    must('the faults of the sheet', Errors, []),
    must('the function', F/Ps/R, factorial/[param(n, int)]/int),
    functor(C, Kind, _),
    must('its kind of computation', Kind, fold),
    length(Exs, NE),
    must('its examples', NE, 4).

%% ---- 2. the formula language --------------------------------------------------

%% A formula is written as in most languages, and what one language means
%% by a sign another means differently is refused by name.
the_formulas :-
    plan_formula('n quot 2 + 1', R1),
    must('n quot 2 + 1', R1, ok(bin(add, bin(quot, name(n), num(int, 2)), num(int, 1)))),
    plan_formula('n // 2', error(M)),
    (   sub_atom(M, _, _, _, 'write `quot\'') -> Said = yes ; Said = M ),
    must('n // 2 is refused, saying to write quot', Said, yes).

%% ---- 3. the template ----------------------------------------------------------

%% The fold's template: the refusal first, an accumulator, a loop.
the_template :-
    lesson_sheet(T), json_parse(T, J), plan_sheet(J, S, []),
    plan_program(lesson, [S], P, Errors),
    must('the faults of the program', Errors, []),
    P = program(_, [function(_, _, _, Body)]),
    must('the body, as the IR', Body,
         [if(binary(lt, var(n), int(0)), [raise(negative_input)], []),
          assign(product, int(1)), assign(i, int(1)),
          while(binary(le, var(i), var(n)),
                [assign(product, binary(mul, var(product), var(i))),
                 assign(i, binary(add, var(i), int(1)))]),
          return(var(product))]).

%% ---- 4. the examples ----------------------------------------------------------

%% Each example by the reference. A wrong one is said in a sentence.
the_examples :-
    lesson_sheet(T), json_parse(T, J), plan_sheet(J, S, []),
    plan_program(lesson, [S], P, []),
    plan_examples(P, [S], Ms),
    must('the examples the formulas do not give', Ms, []),
    S = sheet(F, Ps, R, Rq, C, _, Rs),
    plan_examples(P, [sheet(F, Ps, R, Rq, C, [example([5], value(100))], Rs)], [M]),
    plan_mismatch_said(M, Text),
    must('a wrong example, said', Text,
         'example factorial(5): the example says the value 100, and the sheet\'s formulas give the value 120 [candidate formula nodes in this computation: fold (from) `1` at characters 1-1, line 1, column 1; fold (to) `n` at characters 1-1, line 1, column 1; fold (start) `1` at characters 1-1, line 1, column 1; fold (term) `i` at characters 1-1, line 1, column 1]').

%% ---- 5. the rounds with a model -----------------------------------------------

%% The stub gives a wrong example first; asked again with the sentence, it
%% gives the right one, and the program is made.
the_rounds :-
    lesson_sheet(Good),
    atomic_list_concat(['{"functions": [', Good, ']}'], GoodReply),
    atomic_list_concat(Parts, '"value": 120', GoodReply),
    atomic_list_concat(Parts, '"value": 100', WrongReply),
    retractall(reason_live_stub(_, _, _)),
    assertz(reason_live_stub('factorial(n: int)', plan, WrongReply)),
    assertz(reason_live_stub('give the value 120', plan_repair, GoodReply)),
    plan_task(factorial, _, Task, _),
    program_plan(Task, [name(lesson)], Result),
    retractall(reason_live_stub(_, _, _)),
    (   Result = planned(_, _, Log)
    ->  findall(R-N, ( member(round(R, Fs), Log), length(Fs, N) ), Rounds),
        must('the rounds and their faults', Rounds, [plan-1, plan_repair-0])
    ;   must('the program is made', Result, planned)
    ).

%% ---- 6. written ---------------------------------------------------------------

%% The program in the three languages, each run on the examples.
written :-
    lesson_sheet(T), json_parse(T, J), plan_sheet(J, S, []),
    plan_program(lesson, [S], P, []),
    program_source(python, P, Py),
    atomic_list_concat(Lines, '\n', Py),
    append(_, ['def factorial(n: int) -> int:'|Rest], Lines),
    append(Def, [''|_], Rest), !,
    atomic_list_concat(Def, '\n', DefText),
    must('factorial, written in Python', DefText,
         '    if n < 0:\n        raise ProgramError(\'negative_input\')\n    product = 1\n    i = 1\n    while i <= n:\n        product = _i(product * i)\n        i = _i(i + 1)\n    return product'),
    Calls = [1-call(factorial, [5]), 2-call(factorial, [21]), 3-call(factorial, [-1])],
    Want = outcomes([1-value(120), 2-raised(int_overflow), 3-raised(negative_input)]),
    program_run(cocolog, P, Calls, R1),
    must('run as Cocolog', R1, Want),
    (   shell('command -v python3 >/dev/null', 0)
    ->  program_run(python, P, Calls, R2), must('run as Python', R2, Want)
    ;   show('python3', 'not on the path: skipped')
    ),
    (   shell('command -v clang >/dev/null', 0)
    ->  program_run(c, P, Calls, R3), must('run as C', R3, Want)
    ;   show('clang', 'not on the path: skipped')
    ).

%% ---- 7. the task's own cases --------------------------------------------------

%% coding/plan/tasks.pl holds outcomes the model never saw: the program
%% made from the facts gives each of them.
the_task_cases :-
    lesson_sheet(T), json_parse(T, J), plan_sheet(J, S, []),
    plan_program(lesson, [S], P, []),
    plan_task(factorial, _, _, Cases),
    length(Cases, N),
    must('the task\'s cases', N, 6),
    plan_task_check(P, factorial, Wrong),
    must('the cases the program gets wrong', Wrong, []).

%% ---- 8. the edges -------------------------------------------------------------

%% isqrt as a search up through 0 to n is right on its examples, and has
%% no outcome in time at 2^31 - 1; as a search that halves, from 0 (its
%% range: "min": 0), every edge has its outcome. The lesson gives an edge
%% 20 000 steps, so that it is quick; the default is a million.
lesson_isqrt(search, '{"name":"isqrt","params":[{"name":"n","type":"int"}],"result":"int","requires":[{"when":"n < 0","raise":"negative_input"}],"computation":{"kind":"first","var":"i","from":"0","to":"n","where":"(i + 1) * (i + 1) > n","otherwise":"0"},"examples":[{"args":[15],"value":3},{"args":[-1],"raise":"negative_input"}]}').
lesson_isqrt(halving, '{"name":"isqrt","params":[{"name":"n","type":"int","min":0}],"result":"int","requires":[{"when":"n < 0","raise":"negative_input"}],"computation":{"kind":"iterate","state":[{"name":"lo","start":"0"},{"name":"hi","start":"if n < 3037000499 then n else 3037000499"}],"while":"lo < hi","update":[{"name":"lo","value":"if (lo + (hi - lo + 1) quot 2) <= n quot (lo + (hi - lo + 1) quot 2) then lo + (hi - lo + 1) quot 2 else lo"},{"name":"hi","value":"if (lo + (hi - lo + 1) quot 2) <= n quot (lo + (hi - lo + 1) quot 2) then hi else lo + (hi - lo + 1) quot 2 - 1"}],"result":"lo"},"examples":[{"args":[15],"value":3},{"args":[16],"value":4},{"args":[0],"value":0}]}').

the_edges :-
    lesson_isqrt(search, T1), json_parse(T1, J1), plan_sheet(J1, S1, []),
    plan_program(lesson, [S1], P1, []),
    plan_examples(P1, [S1], M1),
    must('the search up through 0 to n: the examples it gets wrong', M1, []),
    plan_edges(P1, [S1], [steps(20000)], [F1|_]),
    sub_atom(F1, 0, 53, _, Said),
    must('its first edge fault', Said, 'edge isqrt(2147483647): no outcome within 20000 steps'),
    lesson_isqrt(halving, T2), json_parse(T2, J2), plan_sheet(J2, S2, []),
    plan_program(lesson, [S2], P2, []),
    plan_edges(P2, [S2], [steps(20000)], F2),
    must('the search that halves: its edge faults', F2, []),
    plan_task_check(P2, isqrt, W2),
    must('the cases of the task it gets wrong, 2^63 - 1 among them', W2, []),
    atomic_list_concat(Parts, '"min":0', T2),
    atomic_list_concat(Parts, '"min":0,"max":100', T3),
    json_parse(T3, J3), plan_sheet(J3, S3, []),
    plan_program(lesson, [S3], P3, []),
    program_call(P3, isqrt, [101], O3),
    must('with "max": 100, isqrt(101)', O3, raised(out_of_range)),
    program_call(P3, isqrt, [-1], O4),
    must('and isqrt(-1): the sheet\'s own refusal first', O4, raised(negative_input)).

%% ---- 9. strings ---------------------------------------------------------------

%% A calculator of a text "A op B": op_at is the index of the first of
%% + - * / after the text's first character (so "-5-3" is -5 minus 3),
%% and calculate takes int( ) of the two sides. int(s) raises
%% not_a_number for a text that is no int, and the quot zero_division:
%% neither needs a requires rule. The text is 40 characters at most.
lesson_text(op_at, '{"name":"op_at","params":[{"name":"e","type":"string"}],"result":"int","computation":{"kind":"first","var":"i","from":"1","to":"len(e) - 1","where":"substring(e, i, i + 1) == \'+\' or substring(e, i, i + 1) == \'-\' or substring(e, i, i + 1) == \'*\' or substring(e, i, i + 1) == \'/\'","otherwise_raise":"no_operator"},"examples":[{"args":["12+30"],"value":2},{"args":["-5-3"],"value":2},{"args":["42"],"raise":"no_operator"}]}').
lesson_text(calculate, '{"name":"calculate","params":[{"name":"e","type":"string","max":40}],"result":"int","computation":{"kind":"formula","value":"if substring(e, op_at(e), op_at(e) + 1) == \'+\' then int(substring(e, 0, op_at(e))) + int(substring(e, op_at(e) + 1, len(e))) else (if substring(e, op_at(e), op_at(e) + 1) == \'-\' then int(substring(e, 0, op_at(e))) - int(substring(e, op_at(e) + 1, len(e))) else (if substring(e, op_at(e), op_at(e) + 1) == \'*\' then int(substring(e, 0, op_at(e))) * int(substring(e, op_at(e) + 1, len(e))) else int(substring(e, 0, op_at(e))) quot int(substring(e, op_at(e) + 1, len(e)))))"},"examples":[{"args":["12+30"],"value":42},{"args":["-5-3"],"value":-8},{"args":["7/0"],"raise":"zero_division"},{"args":["4*x"],"raise":"not_a_number"},{"args":["42"],"raise":"no_operator"}]}').

the_strings :-
    findall(S, ( member(F, [calculate, op_at]), lesson_text(F, T),
                 json_parse(T, J), plan_sheet(J, S, []) ), Sheets),
    plan_program(lesson, Sheets, P, Errors),
    must('the faults of the program', Errors, []),
    plan_examples(P, Sheets, Ms),
    must('the examples the formulas do not give', Ms, []),
    plan_edges(P, Sheets, [steps(20000)], Fs),
    must('the edge faults (the empty text, letters past ASCII, the texts of numbers, 40 characters)', Fs, []),
    plan_task_check(P, calculate, Wrong),
    must('the cases of the task calculate it gets wrong', Wrong, []),
    program_call(P, calculate, ["-7/2"], O1),
    must('calculate("-7/2"): quot truncates toward zero', O1, value(-3)),
    program_call(P, calculate, ["1234567890+1234567890+1234567890+12345678"], O2),
    must('a text of 41 characters', O2, raised(out_of_range)),
    plan_formula('\'n = \' + str(n)', ok(AST)),
    must('a formula with a string', AST, bin(add, str("n = "), call(str, [name(n)]))),
    Calls = [1-call(calculate, ["12+30"]), 2-call(calculate, ["9223372036854775807+1"])],
    Want = outcomes([1-value(42), 2-raised(int_overflow)]),
    program_run(cocolog, P, Calls, R1),
    must('run as Cocolog', R1, Want),
    (   shell('command -v python3 >/dev/null', 0)
    ->  program_run(python, P, Calls, R2), must('run as Python', R2, Want)
    ;   show('python3', 'not on the path: skipped')
    ),
    (   shell('command -v clang >/dev/null', 0)
    ->  program_run(c, P, Calls, R3), must('run as C', R3, Want)
    ;   show('clang', 'not on the path: skipped')
    ).

%% ---- 10. lists ----------------------------------------------------------------

%% transpose: a fold over the columns, each term a list of one column; a
%% column is a fold over the rows, each term a list of one element. The
%% refusal asks a helper, is_ragged (an `any'), and width is a formula
%% that reads no row of an empty matrix. m has 100 rows at most.
lesson_list(transpose, '{"name":"transpose","params":[{"name":"m","type":"list(list(int))","max":100}],"result":"list(list(int))","requires":[{"when":"is_ragged(m)","raise":"ragged"}],"computation":{"kind":"fold","var":"j","from":"0","to":"width(m) - 1","start":"[]","op":"add","term":"[column(m, j)]"},"examples":[{"args":[[[1,2,3],[4,5,6]]],"value":[[1,4],[2,5],[3,6]]},{"args":[[]],"value":[]},{"args":[[[1,2],[3]]],"raise":"ragged"}]}').
lesson_list(column, '{"name":"column","params":[{"name":"m","type":"list(list(int))"},{"name":"j","type":"int"}],"result":"list(int)","computation":{"kind":"fold","var":"i","from":"0","to":"len(m) - 1","start":"[]","op":"add","term":"[m[i][j]]"},"examples":[{"args":[[[1,2],[3,4]],1],"value":[2,4]},{"args":[[],0],"value":[]},{"args":[[[1]],1],"raise":"index_error"}]}').
lesson_list(width, '{"name":"width","params":[{"name":"m","type":"list(list(int))"}],"result":"int","computation":{"kind":"formula","value":"if len(m) == 0 then 0 else len(m[0])"},"examples":[{"args":[[[1,2,3]]],"value":3},{"args":[[]],"value":0}]}').
lesson_list(is_ragged, '{"name":"is_ragged","params":[{"name":"m","type":"list(list(int))"}],"result":"bool","computation":{"kind":"any","var":"i","from":"1","to":"len(m) - 1","where":"len(m[i]) != len(m[0])"},"examples":[{"args":[[[1,2],[3]]],"value":true},{"args":[[[1],[2]]],"value":false},{"args":[[]],"value":false}]}').

the_lists :-
    plan_formula('m[i][j] + [1, 2][0]', ok(AST)),
    must('a formula with an index and a list', AST,
         bin(add, call(get, [call(get, [name(m), name(i)]), name(j)]),
             call(get, [lst([num(int, 1), num(int, 2)]), num(int, 0)]))),
    findall(S, ( member(F, [transpose, column, width, is_ragged]), lesson_list(F, T),
                 json_parse(T, J), plan_sheet(J, S, []) ), Sheets),
    plan_program(lesson, Sheets, P, Errors),
    must('the faults of the program', Errors, []),
    plan_examples(P, Sheets, Ms),
    must('the examples the formulas do not give', Ms, []),
    plan_edges(P, Sheets, [steps(20000)], Fs),
    must('the edge faults (no rows, short rows, 100 rows)', Fs, []),
    plan_task_check(P, transpose, Wrong),
    must('the cases of the task transpose it gets wrong', Wrong, []),
    P = program(_, Defs),
    memberchk(function(column, _, _, Body), Defs),
    must('the fold that builds a column, as the IR', Body,
         [assign(items, list(int, [])), assign(i, int(0)),
          while(binary(le, var(i), binary(sub, unary(len, var(m)), int(1))),
                [assign(items, binary(concat, var(items), list(int, [get(get(var(m), var(i)), var(j))]))),
                 assign(i, binary(add, var(i), int(1)))]),
          return(var(items))]),
    program_call(P, transpose, [[[1, 2, 3], [4, 5, 6], [7, 8, 9]]], O1),
    must('transpose of a 3 x 3 matrix', O1, value([[1, 4, 7], [2, 5, 8], [3, 6, 9]])),
    length(Rows, 101), maplist(=([1]), Rows),
    program_call(P, transpose, [Rows], O2),
    must('a matrix of 101 rows', O2, raised(out_of_range)),
    Calls = [1-call(transpose, [[[1, 2, 3], [4, 5, 6]]]), 2-call(transpose, [[[1], [2, 3]]])],
    Want = outcomes([1-value([[1, 4], [2, 5], [3, 6]]), 2-raised(ragged)]),
    program_run(cocolog, P, Calls, R1),
    must('run as Cocolog', R1, Want),
    (   shell('command -v python3 >/dev/null', 0)
    ->  program_run(python, P, Calls, R2), must('run as Python', R2, Want)
    ;   show('python3', 'not on the path: skipped')
    ),
    (   shell('command -v clang >/dev/null', 0)
    ->  program_run(c, P, Calls, R3), must('run as C', R3, Want)
    ;   show('clang', 'not on the path: skipped')
    ).


%% Duplicated at the foot of every tutorial on purpose: one you can copy
%% anywhere and run is worth six repeated lines, and one that needs a support
%% file beside it stops working the moment it moves.

show(Label, Value) :- format("   ~w = ~q~n", [Label, Value]).

must(Label, Got, Want) :-
    (   Got == Want
    ->  format("   ~w = ~q~n", [Label, Got])
    ;   format("   ~w = ~q  BUT THIS LESSON SAYS ~q~n", [Label, Got, Want]),
        fail
    ).

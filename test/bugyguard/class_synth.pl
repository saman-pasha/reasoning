%% test/bugyguard/class_synth.pl -- the class synthesis, the class kernel and the class libraries
%%
%%     cocolog -s test/bugyguard/class_synth.pl      from this repository's root
%%
%% What it holds: a class sheet gives one class in Python, C and Cocolog, and
%% the three give the outcomes that the sheet says, also when a call raises;
%% a sheet or a cases file with a fault is refused with a message; the report
%% says what the run was; the class kernel and the backend runner give each
%% task a row, and the master contracts count each one that failed; the three
%% B-trees and the three MVCC stores are one contract, and a refused
%% allocation changes nothing in the C ones. Everything is written under one
%% scratch directory. No model is called.
%%
%% It is the self-test of coding/workflow/class_synth.pl too:
%% coding/workflow/class_synth_tests.pl runs this file.

:- use_module('test/prelude.pl').
:- use_module('coding/workflow/class_synth.pl').
:- use_module('coding/workflow/class_kernel.pl').
:- use_module('coding/workflow/master_contract.pl').
:- use_module('coding/ir/program.pl').
:- use_module('coding/shell.pl').
:- use_module(library(reasoning/live)).
:- use_module(library(json)).

:- set_prolog_flag(double_quotes, string).

main :-
    scratch(Dir),
    nb_setval(cs_dir, Dir),
    forall(member(S, [cs_prototype, cs_strings, cs_refused_calls, cs_lists,
                      cs_statements, cs_keys, cs_faults, cs_c_callers, cs_order,
                      cs_one_name, cs_names, cs_cases, cs_reports, cs_own_files,
                      cs_no_cases, cs_repairs, cs_options_first, cs_random,
                      cs_kernel, cs_contracts, cs_bank_text, cs_fresh_clone, cs_memory, cs_stores, cs_backends]),
           cs_section(S)),
    cs_remove(Dir),
    checks_done.

%% A section that fails or raises is a red check, and the next one runs.
cs_section(S) :-
    answer(S, done, Got),
    ( Got == done -> true ; check(S, Got, done) ).

cs_remove(Dir) :-
    ( sub_atom(Dir, _, _, _, cocolog_test) -> cs_sh(['rm -rf ', q(Dir)], _, _) ; true ).

%% ---- the prototype: six classes in three languages ----------------------

cs_prototype :-
    section('class synthesis: the prototype sheet'),
    cs_sheet_file('prototype.json', Sheet),
    cs_sheet_file('prototype_cases.json', Cases),
    cs_path(proto, Out1),
    cs_workflow([sheet_file(Sheet), cases_file(Cases), out(Out1)], R1),
    cs_passes(R1, P1),
    check('the prototype passes in three languages', P1, true-[python-ok, c-ok, cocolog-ok]),
    cs_field(R1, [source, class_count, method_count, total, passed], F1),
    check('the summary counts classes, methods and languages', F1, [supplied, 6, 24, 3, 3]),
    cs_field(R1, [test/status, test/scenarios, test/cases], T1),
    check('the summary counts scenarios and cases', T1, [passed, 7, 56]),
    findall(F, ( member(F, ['python/solution.py', 'python/driver.py', 'python/test.log',
                            'c/solution.c', 'c/driver.c', 'c/test.log',
                            'cocolog/solution.pl', 'cocolog/driver.pl', 'cocolog/test.log',
                            'report.md', 'summary.json', 'rows.jsonl', 'sheet.json',
                            'cases.json', 'knowledge.json']),
                 cs_text([proto, '/', F], '') ), Missing1),
    check('every file of the run is written', Missing1, []),
    cs_path(proto_validate, Out2),
    cs_workflow([action(validate), sheet_file(Sheet), out(Out2)], R2),
    cs_passes(R2, P2),
    check('validate alone runs no language', P2, true-[]),
    cs_workflow([action(validate), sheet_file(Sheet), cases_file(Cases), out(Out2)], R5),
    cs_passes(R5, P5), cs_field(R5, [test/status, test/cases], T5),
    check('validate with a cases file reads it and runs no language', P5-T5, true-[]-[not_run, 56]),
    cs_path('no.cases.json', None), fixture(None, ['{"scenarios":[{"name":"one","class":"Counter","steps":[{"method":"away"}]}]}']),
    cs_workflow([action(validate), sheet_file(Sheet), cases_file(None), out(Out2)], R6),
    cs_refused(R6, ['scenario one step 1: class Counter has no method'], V6),
    check('validate names the fault of a cases file', V6, refused),
    cs_sheet_file('invalid_string_builtin.json', Invalid),
    cs_path(proto_invalid, Out3),
    cs_workflow([sheet_file(Invalid), out(Out3)], R3),
    cs_refused(R3, ['outside the class-synth subset'], V3),
    check('a formula outside the subset is refused with its reason', V3, refused),
    cs_sheet_file('wrong_counter_cases.json', Wrong),
    cs_path(proto_wrong, Out4),
    cs_workflow([sheet_file(Sheet), cases_file(Wrong), out(Out4)], R4),
    cs_passes(R4, P4),
    Bad = bad(1, 'value(99)', 'value(3)'),
    check('a wrong expectation is a mismatch in each language', P4,
          false-[python-Bad, c-Bad, cocolog-Bad]).

%% ---- strings -------------------------------------------------------------

%% A text of the sheet is data in every target. ??/ is a backslash for a C
%% compiler in standard mode, which ended the string of the text below and
%% made the rest of it code; any byte outside ASCII ended the whole run.
cs_strings :-
    section('class synthesis: the texts of a sheet are data'),
    cs_class('Note', [f(n, int, 0), f(text, string, '"??/\\";self.n=1;//"')],
             [m(count, [], int, '', '{"return":"n"}'),
              m(get, [], string, '', '{"return":"text"}'),
              m(put, [s-string], string, '', '{"set":"text","value":"s"},{"return":"text"}'),
              m(asks, [], string, '', '{"return":"text + \\"??!\\""}')], C1),
    cs_cases([s(a, 'Note', [c(count, '', '"value":0'),
                            c(get, '', '"value":"??/\\";self.n=1;//"'),
                            c(put, '"Really??!"', '"value":"Really??!"'),
                            c(asks, '', '"value":"Really??!??!"')])], K1),
    cs_alone(trigraph, [C1], K1, L1),
    check('a text with ??/ is no code in C', L1, [python-ok, c-ok, cocolog-ok]),
    cs_class('Txt', [f(text, string, '"a\\nb\\tc"')],
             [m(get, [], string, '', '{"return":"text"}'),
              m(put, [s-string], int, '', '{"set":"text","value":"s"},{"return":"len(text)"}')], C2),
    findall(c(put, J, V), ( member(J-N, ['"\\u00e9"'-1, '"\\ud83d\\ude00!"'-2, '"\\u0001\\u007f"'-2, '"\\"\\\\?"'-3]),
                            format(atom(V), '"value":~w', [N]) ), Puts2),
    append([c(get, '', '"value":"a\\nb\\tc"')|Puts2], [c(get, '', '"value":"\\"\\\\?"')], Steps2),
    cs_cases([s(a, 'Txt', Steps2)], K2),
    cs_alone(texts, [C2], K2, L2),
    check('control characters, letters past ASCII and quotes pass in three languages', L2,
          [python-ok, c-ok, cocolog-ok]),
    atom_codes(Odd, [0'a, 0xDCFF, 0'b]),                    % the byte FF in the file, which is no UTF-8
    format(atom(D3), '"~w"', [Odd]), cs_class('Txt', [f(text, string, D3)], [m(get, [], string, '', '{"return":"text"}')], C3),
    cs_run(no_text, [C3], '', [action(validate)], R3),
    cs_refused(R3, ['is no UTF-8 text'], V3),
    cs_text([no_text, '/summary.json'], T3), atom_codes(T3, Cs3),
    ( member(B3, Cs3), B3 >= 0xDC80, B3 =< 0xDCFF -> Kept3 = bytes ; Kept3 = text ),
    check('a sheet with a byte that is no character is refused, and the report has none', V3-Kept3, refused-text).

%% ---- a call that raises --------------------------------------------------

cs_refused_calls :-
    section('class synthesis: a call that raises'),
    cs_class('Account', [f(balance, int, 0)],
             [m(take, [n-int, parts-int], int, '',
                '{"set":"balance","value":"balance + n"},{"return":"balance quot parts"}'),
              m(get, [], int, '', '{"return":"balance"}')], C1),
    cs_cases([s(a, 'Account', [c(take, '10,2', '"value":5'),
                               c(take, '100,0', '"raise":"zero_division"'),
                               c(get, '', '"value":10')])], K1),
    cs_alone(account, [C1], K1, L1),
    check('a return formula that raises leaves the object as it was', L1, [python-ok, c-ok, cocolog-ok]),
    cs_class('Num', [f(n, int, 9223372036854775807), f(x, float, '1.0e308')],
             [m(add, [k-int], int, '', '{"set":"n","value":"n + k"},{"return":"n"}'),
              m(mul, [k-float], float, '', '{"set":"x","value":"x * k"},{"return":"x"}'),
              m(turn, [k-int], int, '', '{"return":"-k"}'),
              m(get, [], int, '', '{"return":"n"}')], C2),
    cs_cases([s(a, 'Num', [c(add, '1', '"raise":"int_overflow"'),
                           c(mul, '10.0', '"raise":"float_overflow"'),
                           c(turn, '-9223372036854775808', '"raise":"int_overflow"'),
                           c(get, '', '"value":9223372036854775807')]),
              s(b, 'Num', [c(add, '-7', '"value":9223372036854775800')])], K2),
    cs_alone(overflow, [C2], K2, L2),
    check('an overflow is a named kind and the later steps run', L2, [python-ok, c-ok, cocolog-ok]).

%% ---- lists ---------------------------------------------------------------

cs_lists :-
    section('class synthesis: lists'),
    cs_class('Seq', [f(xs, 'list(int)', '[1,2,3,4,5]')],
             [m(part, [i-int, j-int], 'list(int)', '', '{"return":"sublist(xs, i, j)"}')], C1),
    findall(c(part, A, E), member(A-E, ['0,5'-'"value":[1,2,3,4,5]', '0,2'-'"value":[1,2]', '1,3'-'"value":[2,3]',
                                        '2,5'-'"value":[3,4,5]', '2,2'-'"value":[]', '5,5'-'"value":[]',
                                        '3,6'-'"raise":"index_error"', '3,2'-'"raise":"index_error"']), Steps1),
    cs_cases([s(a, 'Seq', Steps1)], K1),
    cs_alone(sublist, [C1], K1, L1),
    check('sublist gives every part of a list', L1, [python-ok, c-ok, cocolog-ok]),
    cs_ints(256, L256), cs_ints(300, L300),
    Methods = [m(push, [v-int], int, '', '{"set":"xs","value":"append(xs, v)"},{"return":"len(xs)"}'),
               m(load, [ys-'list(int)'], int, '', '{"set":"xs","value":"ys"},{"return":"len(xs)"}')],
    cs_class('Full', [f(xs, 'list(int)', L256)], Methods, C2),
    cs_cases([s(a, 'Full', [c(push, '1', '"value":257')])], K2),
    cs_run(full, [C2], K2, [], R2),
    cs_passes(R2, P2),
    check('a list past 256 is list_overflow in C alone', P2,
          false-[python-ok, c-bad(1, 'value(257)', 'raised(list_overflow)'), cocolog-ok]),
    cs_field(R2, [rows/cross_language_agree], A2),
    check('languages that disagree are a report that says so', A2, [[@(false), @(false), @(false)]]),
    cs_report_says(full, T2),
    check('the report of that run does not pass', T2, 'Pass: **false**'),
    cs_cases([s(a, 'Full', [c(push, '1', '"raise":"list_overflow"'), c(load, '[1]', '"value":1')])], K6),
    cs_run(full_c, [C2], K6, [languages([c])], R6),
    cs_passes(R6, P6),
    check('list_overflow is the kind, and the object is as it was', P6, true-[c-ok]),
    cs_class('Long', [f(xs, 'list(int)', L300)], Methods, C3),
    cs_run(long_default, [C3], '', [], R3),
    cs_refused(R3, ['class Long field xs: the default has 300 elements', '256'], V3),
    check('a default of 300 elements is refused where C is a target', V3, refused),
    cs_cases([s(a, 'Seq', [c(load, L300, '"value":300')])], K4),
    cs_class('Seq', [f(xs, 'list(int)', '[]')], Methods, C4),
    cs_run(long_argument, [C4], K4, [], R4),
    cs_refused(R4, ['scenario a step 1', '300 elements', '256'], V4),
    check('an argument of 300 elements is refused where C is a target', V4, refused),
    cs_cases([s(a, 'Seq', [c(load, '5', '"value":1'), c(load, '[1,"x"]', '"value":2')])], K7),
    cs_run(no_list, [C4], K7, [], R7),
    cs_refused(R7, ['scenario a step 1 argument ys', 'scenario a step 2 argument ys'], V7),
    check('an argument that is no list of ints is refused with its place', V7, refused),
    cs_class('Seq', [f(xs, 'list(int)', '"none"')], Methods, C8),
    cs_run(no_list_default, [C8], '', [], R8),
    cs_refused(R8, ['field xs: default'], V8),
    check('a default that is no list of ints is refused', V8, refused),
    cs_cases([s(a, 'Long', [c(push, '1', '"value":301'), c(load, L300, '"value":300')])], K5),
    cs_run(long_list, [C3], K5, [languages([python, cocolog])], R5),
    cs_passes(R5, P5),
    check('Python and Cocolog alone take the longer lists', P5, true-[python-ok, cocolog-ok]).

%% ---- a statement is one statement ----------------------------------------

cs_statements :-
    section('class synthesis: conditions'),
    Get = m(get, [], int, '', '{"return":"level"}'),
    cs_class('Gauge', [f(level, int, 0)],
             [m(fill, [k-int], int, '{"if":"k <= 0","raise":"not_positive"}',
                '{"set":"level","value":"level + k"},{"if":"level > 10","set":"level","value":"10"},{"return":"level"}'), Get], C1),
    cs_run(two_in_one, [C1], '', [action(validate)], R1),
    cs_refused(R1, ['fill requires 1', 'must hold', '[set,if]'], V1),
    check('a set with an if in it, and a requires with an if, are refused', V1, refused),
    cs_class('Gauge', [f(level, int, 0)],
             [m(fill, [k-int], int, '{"when":"k > 0","raise":"not_positive"}',
                '{"set":"level","value":"level + k"},{"if":"level > 10","then":[{"set":"level","value":"10"}]},{"return":"level"}'), Get], C2),
    cs_cases([s(a, 'Gauge', [c(fill, '3', '"value":3'), c(fill, '-3', '"raise":"not_positive"'),
                             c(fill, '20', '"value":10'), c(get, '', '"value":10')])], K2),
    cs_run(one_each, [C2], K2, [], R2),
    cs_passes(R2, P2),
    check('requires holds before the body, and the then is the condition\'s', P2, true-[python-ok, c-ok, cocolog-ok]),
    cs_class('Gauge', [f(level, int, 0)], [m(odd, [], int, '', '{"return":"-(-9223372036854775808)"}')], C3),
    cs_cases([s(a, 'Gauge', [c(odd, '', '"raise":"int_overflow"')])], K3),
    cs_alone(least_int, [C3], K3, L3),
    check('the negative of the least int raises int_overflow', L3, [python-ok, c-ok, cocolog-ok]),
    cs_class('Gauge', [f(level, int, 0)],
             [m(high, [q-bool], bool, '', '{"return":"if q then level > 5 else level > 1"}')], C4),
    cs_cases([s(a, 'Gauge', [c(high, 'true', '"value":false')])], K4),
    cs_run(bool_if, [C4], K4, [], R4),
    cs_passes(R4, P4),
    check('an if in a formula gives a bool', P4, true-[python-ok, c-ok, cocolog-ok]),
    cs_class('Gauge', [f(level, int, 0)], [m(pick, [q-bool], int, '', '{"return":"(if q then 1 else 2) + level"}')], C5),
    cs_run(value_if, [C5], '', [action(validate)], R5),
    cs_refused(R5, ['class Gauge method pick return', 'in the branches of an if statement'], V5),
    check('an if in a formula that gives a number is refused with what to write', V5, refused).

%% ---- the keys of a sheet and of a cases file -----------------------------

%% A key with a slip in it takes a condition, a branch or a step away, and a
%% second key of one name takes a whole statement away.
cs_keys :-
    section('class synthesis: keys'),
    Field = '{"name":"total","type":"int","default":0}',
    Body = '{"return":"total"}',
    cs_key_sheet(Field, '"requires":[{"when":"n <= total","raise":"too_much"}]', Body, Right1),
    cs_run(keys, [Right1], '', [action(validate)], R1),
    cs_passes(R1, P1),
    check('a sheet with the keys of the README is taken', P1, true-[]),
    findall(K-V, ( member(K-F-Rq-B, [require-Field-'"require":[{"when":"n <= total","raise":"too_much"}]'-Body,
                                     do-Field-'"requires":[]'-'{"if":"n < 0","do":[{"raise":"negative"}]},{"return":"total"}',
                                     when-Field-'"requires":[]'-'{"set":"total","value":"1","when":"n > 0"},{"return":"total"}',
                                     defaults-'{"name":"total","type":"int","default":0,"defaults":1}'-'"requires":[]'-Body,
                                     kind-Field-'"requires":[{"when":"n > 0","raise":"a","kind":"b"}]'-Body,
                                     '[set,value]'-Field-'"requires":[]'-'{"set":"total","value":"1","set":"total","value":"2"},{"return":"total"}']),
                   cs_key_sheet(F, Rq, B, Sheet),
                   cs_run(keys, [Sheet], '', [action(validate)], R),
                   cs_refused(R, [K], V) ), Vs2),
    check('a key that nothing reads, or that stands twice, is refused and named', Vs2,
          [require-refused, do-refused, when-refused, defaults-refused, kind-refused, '[set,value]'-refused]),
    Step = '{"method":"take","args":[1],"expect":{"raise":"too_much"}}',
    findall(K-V, ( member(K-Json, [step-'{"scenarios":[{"name":"s","class":"Acc","step":[]}]}',
                                   expects-'{"scenarios":[{"name":"s","class":"Acc","steps":[{"method":"take","args":[1],"expects":{"raise":"too_much"}}]}]}',
                                   'no other key'-'{"scenarios":[{"name":"s","class":"Acc","steps":[{"method":"take","args":[1],"expect":{"value":0,"raise":"too_much"}}]}]}',
                                   steps-'{"scenarios":[{"name":"s","class":"Acc","steps":[STEP],"steps":[STEP]}]}',
                                   scenario-'{"scenarios":[{"name":"s","class":"Acc","steps":[STEP]}],"scenario":[]}']),
                   re_replace_atom('STEP', Step, Json, Cases),
                   cs_run(keys, [Right1], Cases, [action(validate)], R),
                   cs_refused(R, [K], V) ), Vs3),
    check('the same holds in the cases file', Vs3, [step-refused, expects-refused, 'no other key'-refused, steps-refused, scenario-refused]).

cs_key_sheet(Field, Requires, Body, Sheet) :-
    format(atom(Sheet), '{"name":"Acc","fields":[~w],"methods":[{"name":"take","params":[{"name":"n","type":"int"}],"result":"int",~w,"body":[~w]}]}',
           [Field, Requires, Body]).

%% ---- what a fault says ---------------------------------------------------

%% A repair round of the live path gives a model these messages, and there are
%% few rounds: each fault is said, and none that is not there.
cs_faults :-
    section('class synthesis: what a fault says'),
    cs_class('Lamp', [f(lit, bool, false), f(n, int, 0)],
             [m(on, [], none, '', '{"set":"lit","value":true}'),
              m(is_lit, [], bool, '', '{"return":"lit"}')], C1),
    cs_cases([s(a, 'Lamp', [c(on, '', '"none":true'), c(is_lit, '', '"value":true')])], K1),
    cs_alone(json_true, [C1], K1, L1),
    check('a JSON true is a formula', L1, [python-ok, c-ok, cocolog-ok]),
    cs_class('Bad', [f(n, int, 0), f(text, string, '""')],
             [m(go, [k-int], string, '{"when":"k + 1","raise":"small"}',
                '{"set":"n","value":"nowhere"},{"let":"v","value":"text * 2"},{"set":"n","value":"v + 1"},{"set":"text","value":"k"},{"return":"n"}')], C2),
    cs_run(faults, [C2], '', [action(validate)], R2),
    cs_errors(R2, Es2),
    findall(W, ( member(E, Es2), member(W, ['requires 1', nowhere, 'let v', 'set text', return, 'v + 1']), once(sub_atom(E, _, _, _, W)) ), Ws2),
    length(Es2, N2),
    check('each fault of a method is said, and a formula that reads a faulty let has none', N2-Ws2,
          5-['requires 1', nowhere, 'let v', 'set text', return]),
    cs_field(R2, [method_count], M2),
    check('the report counts the method', M2, [1]),
    cs_class('Bad', [f(name, str, '"a"'), f(type, int, 1)],
             [m(put, [s-string], int, '', '{"set":"name","value":"s"},{"return":"type"}')], C3),
    cs_run(faults, [C3], '', [action(validate)], R3),
    cs_errors(R3, Es3), length(Es3, N3),
    cs_refused(R3, ['field name: type', 'it was type'], V3),
    check('a field with a faulty type or name is one fault, and its reader has none', N3-V3, 2-refused),
    cs_class('Bare', [f(n, string, '"x"')], [m(get, [], string, '', '{"return":"n"}')], C4),
    re_replace_atom(',"default":"x"', '', C4, C5),
    cs_run(faults, [C5], '', [action(validate)], R5),
    cs_refused(R5, ['field n: default is missing'], V5),
    check('a string field with no default is refused, as one of any type', V5, refused),
    findall(P-Es, ( member(Body8, [',"body":[]', '']),
                    atomic_list_concat(['{"name":"Bare","fields":[{"name":"n","type":"int","default":1}],"methods":[{"name":"rest","params":[],"result":"none"',
                                        Body8, '}]}'], C8),
                    cs_run(faults, [C8], '', [action(validate)], R8), ( R8 = run(P, _) -> cs_errors(R8, Es) ; P = R8, Es = [] ) ), Vs8),
    check('a method may have an empty body, and one with no body is refused', Vs8,
          [true-[], false-['class Bare method rest: body must be a list of statements']]),
    findall(T-V, ( member(T, ['5', '[1]', '{"classes":[7]}']),
                   cs_path('other.json', File), fixture(File, [T]), cs_path(faults, Out),
                   cs_workflow([sheet_file(File), out(Out)], R), cs_refused(R, ['must be a JSON object'], V) ), Vs6),
    check('a sheet that is no object is no class', Vs6, ['5'-refused, '[1]'-refused, '{"classes":[7]}'-refused]),
    cs_path(faults, Out7), cs_path('comma.json', Comma), fixture(Comma, ['{"classes": [,]}']), cs_path('away.json', Away),
    findall(V, ( member(O-W, [sheet_file(Comma)-'there should be a value at `,]}\'', sheet_file(Away)-'does not exist',
                              prompt_file(Away)-'does not exist']),
                 cs_workflow([O, out(Out7)], R), cs_refused(R, [W], V) ), Vs7),
    check('a file that does not read, or is not there, is said so', Vs7, [refused, refused, refused]),
    cs_path(comma_out, Out9), cs_workflow([sheet_file(Comma), out(Out9)], _),
    cs_text([comma_out, '/report.md'], T9), atom_concat('- ', Out9, Head9),
    atomic_list_concat(Ls9, '\n', T9),
    findall(F, ( member(L, Ls9), sub_atom(L, 0, _, _, Head9), atom_concat('- ', File, L),
                 ( exists_file(File) -> F = there ; F = File ) ), Fs9), sort(Fs9, There9),
    check('the report names no file that was not written', There9, [there]).

%% the faults of a run
cs_errors(run(_, Q), Es) :- !, cgs_json_rf(Q, errors, [], Es).
cs_errors(R, R).

%% ---- a C program that uses the class -------------------------------------

%% The methods take the caller's strings, and the caller writes to its buffer.
cs_c_callers :-
    section('class synthesis: a C caller'),
    cs_class('Person', [f(label, string, '"?"')],
             [m(rename, [s-string], none, '{"when":"len(s) > 0","raise":"empty_name"}', '{"set":"label","value":"s"}'),
              m(through, [s-string], none, '', '{"let":"t","value":"s"},{"set":"label","value":"t"}'),
              m(strict, [s-string], none, '{"when":"s + \'!\' != \'no!\'","raise":"no"}', '{"set":"label","value":"s"},{"if":"len(s) > 3","then":[{"raise":"too_long"}]}'),
              m(echo, [s-string], string, '', '{"return":"s"}'),
              m(show, [], string, '', '{"return":"label"}')], C1),
    cs_cases([s(a, 'Person', [c(rename, '"ann"', '"none":true'), c(through, '"bob"', '"none":true'),
                              c(echo, '"cyd"', '"value":"cyd"'), c(show, '', '"value":"bob"')])], K1),
    cs_run(person, [C1], K1, [], R1),
    cs_passes(R1, P1),
    check('the class passes in three languages', P1, true-[python-ok, c-ok, cocolog-ok]),
    cs_path('person/c/caller.c', Caller),
    fixture(Caller,
            ['#include <stdio.h>',
             '#include "solution.c"',
             'int main(void) {',
             '    Person a = Person_new(), b = Person_new(), c = Person_new();',
             '    const char *err, *x, *y, *z, *back;',
             '    char line[16]; int i;',
             '    strcpy(line, "ann"); Person_rename(&a, line, &err);',
             '    strcpy(line, "bob"); Person_rename(&b, line, &err);',
             '    strcpy(line, "cyd"); Person_through(&c, line, &err);',
             '    strcpy(line, "dan"); Person_echo(&c, line, &back, &err);',
             '    line[0] = 0;',
             '    Person_show(&a, &x, &err); Person_show(&b, &y, &err); Person_show(&c, &z, &err);',
             '    printf("kept: %s %s %s %s\\n", x, y, z, back);',
             '    strcpy(line, "fifteen letters"); err = "none";          /* 65536 of them are 1 MiB */',
             '    for (i = 0; i < 70000 && (Person_strict(&a, line, &err), strcmp(err, "too_long") == 0); i++) {}',
             '    printf("refused: %d %s ", i, err);',
             '    for (i = 0; i < 300000 && (Person_strict(&a, "no", &err), strcmp(err, "no") == 0); i++) {}',
             '    Person_show(&a, &x, &back); printf("%d %s %s\\n", i, err, x);',
             '    err = "none";',
             '    for (i = 0; i < 70000 && Person_rename(&a, line, &err); i++) {}',
             '    printf("same: %d %s\\n", i, err);',
             '    for (i = 0; i < 70000 && Person_rename(&a, line, &err); i++) line[0] = i % 2 ? 102 : 70;',
             '    line[0] = 0;',
             '    Person_show(&a, &x, &back); Person_show(&b, &y, &back);',
             '    printf("full: %s %s %s\\n", err, x + 1, y);',
             '    return 0;',
             '}']),
    cs_path('person/c', CDir),
    cs_sh(['cd ', q(CDir), ' && clang -std=c17 caller.c -lm -o caller 2>&1 && ./caller'], T1, E1),
    cs_said(kept, T1, Kept1),
    check('an object keeps its string when the caller writes to the buffer', E1-Kept1, 0-'ann bob cyd dan'),
    cs_said(refused, T1, Refused1),
    check('a call that raises gives back the room of its strings', Refused1, '70000 too_long 300000 no ann'),
    cs_said(same, T1, Same1),
    check('a text that the object holds already takes no room in the string store', Same1, '70000 none'),
    cs_said(full, T1, Full1),
    check('a call that finds the string store full raises, and the objects keep their strings', Full1,
          'out_of_memory ifteen letters bob').

%% ---- the order of evaluation in C ----------------------------------------

%% C leaves the order of arguments to the compiler. The first program below
%% is the generated file with two functions behind macros that evaluate
%% their arguments from the right, as a compiler may; the second is the
%% driver of the run, compiled with gcc, which does that for some calls.
cs_order :-
    section('class synthesis: the first part that raises gives the kind'),
    cs_order_methods(Fs),
    findall(m(M, [], T, '', B), ( member(f(M, T, F, _), Fs), format(atom(B), '{"return":"~w"}', [F]) ), Ms),
    findall(c(M, '', E), ( member(f(M, _, _, K), Fs), format(atom(E), '"raise":"~w"', [K]) ), Steps),
    cs_class('Ord', [f(n, int, 0), f(xs, 'list(int)', '[]'), f(x, float, '0.0')], Ms, C1),
    cs_cases([s(a, 'Ord', Steps)], K1),
    cs_run(order, [C1], K1, [], R1),
    cs_passes(R1, P1),
    check('the three languages raise the kind of the first part', P1, true-[python-ok, c-ok, cocolog-ok]),
    cs_text([order, '/c/solution.c'], Source),
    (   sub_atom(Source, B0, _, _, 'typedef struct Ord {')
    ->  sub_atom(Source, 0, B0, _, Runtime), sub_atom(Source, B0, _, 0, Classes)
    ;   Runtime = Source, Classes = ''
    ),
    cs_path('order/c/right.c', Right),
    fixture(Right,
            [Runtime,
             '#define cs_add_i(a, b) ({ int64_t b_ = (b); int64_t a_ = (a); (cs_add_i)(a_, b_); })',
             '#define cs_lset(l, i, v) ({ int64_t v_ = (v); int64_t i_ = (i); CG_List l_ = (l); (cs_lset)(l_, i_, v_); })',
             Classes,
             '#include <stdio.h>',
             'int main(void) {',
             '    Ord o = Ord_new(); const char *e1 = "none", *e2 = "none"; int64_t i; CG_List l;',
             '    Ord_sum(&o, &i, &e1); Ord_put(&o, &l, &e2);',
             '    printf("%s %s\\n", e1, e2);',
             '    return 0;',
             '}']),
    cs_path('order/c', CDir),
    cs_sh(['cd ', q(CDir), ' && clang -std=c17 right.c -lm -o right 2>&1 && ./right'], T2, E2),
    check('the kind does not depend on the order in which C evaluates arguments', E2-T2,
          0-'zero_division index_error'),
    cs_sh(['gcc --version 2>/dev/null | head -1'], Gcc, _),
    (   ( Gcc == '' ; sub_atom(Gcc, _, _, _, clang) )
    ->  format("     (skipped: no gcc beside clang for the same driver)~n", [])
    ;   cs_sh(['cd ', q(CDir), ' && gcc -std=c17 -O2 driver.c -lm -o driver_gcc 2>/dev/null && ./driver_gcc'], T3, _),
        cs_sh(['cd ', q(CDir), ' && ./driver'], T4, _),
        check('gcc and clang build one program', T3, T4)
    ),
    cs_class('Short', [f(n, int, 0)],
             [m(both, [q-bool], bool, '', '{"return":"(q or (1 quot n) > 0) and n > 5"}'),
              m(big, [q-bool], none, '{"when":"(q or (1 quot n) > 0) and n > 5","raise":"small"}', '')], C5),
    cs_cases([s(a, 'Short', [c(both, 'true', '"value":false'), c(big, 'true', '"raise":"small"'),
                             c(both, 'false', '"raise":"zero_division"')])], K5),
    cs_alone(short, [C5], K5, L5),
    check('an or that holds is not asked again when the and after it fails', L5, [python-ok, c-ok, cocolog-ok]).

cs_order_methods(
    [f(sum, int, '(1 quot n) + get(xs, 0)', zero_division),
     f(put, 'list(int)', 'set([1, 2], get(xs, 0), 1 quot n)', index_error),
     f(less, bool, 'get(xs, 0) < (1 quot n)', index_error),
     f(same, bool, '(1 quot n) == get(xs, 0)', zero_division),
     f(made, 'list(int)', '[1, 1 quot n, get(xs, 0)]', zero_division),
     f(part, 'list(int)', 'sublist(xs + [1], 1 quot n, get(xs, 0))', zero_division),
     f(real, float, '(1.0 / x) * float(get(xs, 0))', zero_division),
     f(deep, int, '(get(xs, 0) + (1 quot n)) * (1 quot n)', index_error)]).

%% ---- one method, one name ------------------------------------------------

cs_one_name :-
    section('class synthesis: sheets whose C file did not compile'),
    cs_class('Tr', [f(n, int, 0)],
             [m(put, [k-int], int, '', '{"set":"n","value":"trunc(k) + trunc(trunc(k))"},{"return":"n"}')], C1),
    cs_cases([s(a, 'Tr', [c(put, '4', '"value":8')])], K1),
    cs_alone(trunc, [C1], K1, L1),
    check('trunc of an int gives one method', L1, [python-ok, c-ok, cocolog-ok]),
    cs_class('Log', [f(total, int, 0), f(text, string, '""')],
             [m(note, [k-int, s-string], int, '',
                '{"if":"k > 0","then":[{"let":"v","value":"k * 2"},{"set":"total","value":"total + v"}]},{"if":"len(s) > 0","then":[{"let":"v","value":"s + \\"!\\""},{"set":"text","value":"text + v"}]},{"let":"v","value":"total > 5"},{"if":"v","then":[{"set":"total","value":"0"}]},{"return":"total"}'),
              m(show, [], string, '', '{"return":"text"}')], C2),
    cs_cases([s(a, 'Log', [c(note, '2,"a"', '"value":4'), c(note, '0,"b"', '"value":4'),
                           c(note, '1,""', '"value":0'), c(show, '', '"value":"a!b!"')])], K2),
    cs_alone(two_types, [C2], K2, L2),
    check('one let name has three types in three places', L2, [python-ok, c-ok, cocolog-ok]).

%% ---- names ---------------------------------------------------------------

cs_names :-
    section('class synthesis: names'),
    findall(N, ( member(N, ['None', 'True', def, if, int, is, pass, super, while, 'ProgramError', float,
                            double, long, struct, void, char, bool, main, printf, 'FILE', 'CG_List',
                            zip, size_t, log, cs_add]),
                 cs_name_taken(N) ), Taken1),
    check('a class name that a target has is refused', Taken1, []),
    findall(N, ( member(N, ['Auto', 'Union', 'Queue', 'Exception', 'File', 'Double', 'Log', counter, 'A_1']),
                 \+ cs_name_taken(N) ), Refused2),
    check('other class names are taken', Refused2, []),
    cs_class('A', [f(n, int, 0)], [m(b_c, [], int, '', '{"return":"n"}')], A3),
    cs_class('A_b', [f(n, int, 0)], [m(c, [], int, '', '{"return":"n"}')], B3),
    cs_run(two_names, [A3, B3], '', [action(validate)], R3),
    cs_refused(R3, ['A_b_c'], V3),
    check('two methods with one C name are refused', V3, refused),
    cs_class('A', [f(n, int, 0)], [m(b_new, [], int, '', '{"return":"n"}')], A8),
    cs_run(two_names, [A8, B3], '', [action(validate)], R8),
    cs_refused(R8, ['A_b_new'], V8),
    check('a method and a constructor with one C name are refused', V8, refused),
    cs_class('Item', [f(math_errhandling, int, 0)], [m(get, [], int, '', '{"return":"1"}')], C9),
    cs_run(macro_name, [C9], '', [languages([c])], R9),
    cs_refused(R9, ['field 1 name'], V9),
    cs_class('Item', [f(stdin, int, 0), f(size_t, string, '"a"'), f(remove, bool, false)], [m(log, [exp-int], int, '', '{"return":"exp"}')], C10),
    cs_run(macro_name, [C10], '', [languages([c])], R10),
    cs_passes(R10, P10),
    check('a field with the name of a C macro is refused, and one with another name of its library is taken', V9-P10, refused-(true-[c-ok])),
    cs_class('String', [f(n, int, 0)], [m(concat, [], int, '', '{"return":"n"}')], C4),
    cs_run(builtin_name, [C4], '', [action(validate)], R4),
    cs_refused(R4, ['string_concat/3'], V4),
    check('a method with the name of a builtin of Cocolog is refused', V4, refused),
    cs_class(size, [f(n, int, 0)], [m(t, [], int, '', '{"return":"n"}')], C5),
    cs_run(library_name, [C5], '', [action(validate)], R5),
    cs_refused(R5, [size_t], V5),
    check('a method with the name of a C type is refused', V5, refused),
    cs_class('String', [f(n, int, 0)], [m(join, [], int, '', '{"return":"n"}')], C6),
    cs_run(free_name, [C6], '', [action(validate)], R6),
    cs_passes(R6, P6),
    check('a class String with a method of its own is taken', P6, true-[]),
    cs_class('Item', [f(type, int, 0)],
             [m(list, [len-int], int, '{"when":"1 > 0","raise":"raise"}', '{"let":"str","value":"1"},{"return":"1"}')], C7),
    cs_run(reserved_names, [C7], '', [action(validate)], R7),
    cs_refused(R7, ['field 1 name', 'method 1 name', 'parameter 1 name', 'requires 1: raise', 'let name'], V7),
    ( R7 = run(false, _) -> cs_field(R7, [errors], [Es7]) ; Es7 = [] ),
    findall(E, ( member(E, Es7), \+ sub_atom(E, _, _, _, 'reserved word') ), Silent7),
    check('a reserved word is refused, and each message says that it is one', V7-Silent7, refused-[]).

cs_name_taken(Name) :-
    cs_class(Name, [f(n, int, 0)], [m(get, [], int, '', '{"return":"n"}')], C),
    cs_run(a_name, [C], '', [action(validate)], R),
    R = run(true, _).

%% ---- the cases file ------------------------------------------------------

cs_cases :-
    section('class synthesis: the cases file'),
    cs_class('Counter', [f(n, int, 0)],
             [m(add, [k-int], int, '', '{"set":"n","value":"n + k"},{"return":"n"}')], C1),
    cs_cases([s('counter 1', 'Counter', [c(add, '1', '"value":1')]),
              s('counter-1', 'Counter', [c(add, '2', '"value":2')]),
              s('', 'Counter', [c(add, '3', '"value":3')]),
              s('', 'Counter', [c(add, '4', '"value":4')])], K1),
    cs_alone(near_names, [C1], K1, L1),
    check('scenarios whose names have the same letters are four', L1, [python-ok, c-ok, cocolog-ok]),
    cs_class('Door', [f(open, bool, false)],
             [m(set_to, [b-bool], none, '{"when":"b != open","raise":"no_change"}', '{"set":"open","value":"b"}'),
              m(is_open, [], bool, '', '{"return":"open"}')], C4),
    cs_cases([s(a, 'Door', [c(set_to, 'true', '"none":true'), c(set_to, 'true', '"raise":"no_change"'),
                            c(is_open, '', '"value":true')])], K4),
    cs_alone(refusing_none, [C4], K4, L4),
    check('a method with result none can be expected to raise', L4, [python-ok, c-ok, cocolog-ok]),
    cs_cases([s(one, 'Counter', [c(add, '1', '"value":1'), c(add, '"x"', '"value":"y"')])], K2),
    cs_run(wrong_case, [C1], K2, [], R2),
    cs_refused(R2, ['scenario one step 2 argument k', 'scenario one step 2: expect'], V2),
    check('a fault of a case names its scenario and its step', V2, refused),
    cs_run(no_steps, [C1], '{"scenarios":[{"name":"one","class":"Counter","step":[]}]}', [], R3),
    cs_refused(R3, ['scenario one: steps'], V3),
    check('a scenario with no steps is refused', V3, refused).

%% ---- the report ----------------------------------------------------------

cs_reports :-
    section('class synthesis: the report is of the run'),
    cs_class('Box', [f(n, int, 0)],
             [m(put, [k-int], int, '', '{"set":"n","value":"k"},{"return":"n"}')], C1),
    cs_cases([s(a, 'Box', [c(put, '1', '"value":1'), c(put, '2', '"value":2')])], K1),
    cs_run(twice, [C1], K1, [], R1),
    cs_passes(R1, P1),
    check('a first run passes', P1, true-[python-ok, c-ok, cocolog-ok]),
    cs_path('twice/python', PyDir),
    cs_sh(['rm -rf ', q(PyDir), ' && : > ', q(PyDir)], _, _),
    cs_run(twice, [C1], K1, [], R2),
    ( R2 = error(_) -> Said2 = error ; Said2 = R2 ),
    cs_report_says(twice, T2),
    check('a run that an error ends leaves no report of an earlier run', Said2-T2, error-none),
    cs_run(killed, [C1], K1, [timeout(1), languages([python])], R3),
    cs_passes(R3, P3),
    check('a run that is stopped has every case missing', P3, false-[python-missing([1, 2])]),
    cs_text([killed, '/report.md'], T3), cs_line('| python ', T3, Row3),
    has('a missing case is counted once', '| false | 0/2 |', Row3),
    has('the report says which cases have no outcome, and names the log', '- python cases [1,2]: no outcome; see ', T3),
    cs_run('a/b/c', [C1], K1, [], R4),
    cs_passes(R4, P4),
    check('an output directory is made with its parents', P4, true-[python-ok, c-ok, cocolog-ok]),
    cs_run(java, [C1], K1, [languages('python,java')], R5),
    cs_refused(R5, [java], V5),
    check('a language that is no target is a fault', V5, refused).

%% ---- the user's own files ------------------------------------------------

%% A user keeps the sheet and the cases in one directory, and the run writes
%% there too: both stay byte for byte, whatever the run is.
cs_own_files :-
    section('class synthesis: the files of the user'),
    cs_class('Box', [f(n, int, 0)], [m(put, [k-int], int, '', '{"set":"n","value":"k"},{"return":"n"}')], C),
    cs_cases([s(a, 'Box', [c(put, '1', '"value":1')])], K),
    format(atom(Good), '{ "classes" :~n  [ ~w ] }', [C]), format(atom(Comma), '{ "classes" :~n  [ , ~w ] }', [C]),
    findall(L-V, ( member(own(L, Sheet, Options, CasesGiven), [own(right, Good, [], given), own(comma, Comma, [], given),
                                                              own(language, Good, [languages(py)], given),
                                                              own(validate, Good, [action(validate)], not_given), own(no_cases, Good, [], not_given)]),
                   cs_path(['own_', L], Out), cs_sh(['mkdir -p ', q(Out)], _, _),
                   cs_path(['own_', L, '/sheet.json'], SF), fixture(SF, [Sheet]), cs_path(['own_', L, '/cases.json'], CF), fixture(CF, [K]),
                   ( CasesGiven == given -> Files = [sheet_file(SF), cases_file(CF)] ; Files = [sheet_file(SF)] ),
                   append([out(Out)|Files], Options, All), cs_workflow(All, _),
                   cs_text(['own_', L, '/sheet.json'], S1), cs_text(['own_', L, '/cases.json'], K1),
                   atom_concat(Sheet, '\n', S0), atom_concat(K, '\n', K0),
                   ( S1 == S0 -> VS = same ; VS = changed ), ( K1 == K0 -> VK = same ; VK = changed ), V = VS-VK ), Vs),
    check('the sheet and the cases in the output directory stay as they are', Vs,
          [right-(same-same), comma-(same-same), language-(same-same), validate-(same-same), no_cases-(same-same)]),
    cs_path('own_right/second.sheet.json', SF3), fixture(SF3, [Good]), cs_path('own_right/second.cases.json', CF3), fixture(CF3, [K, '']),
    cs_path(own_right, Out3), cs_workflow([sheet_file(SF3), cases_file(CF3), out(Out3)], R3), cs_passes(R3, P3),
    cs_text(['own_right/cases.json'], K3), atom_concat(K, '\n', Want3),
    check('a second sheet and second cases of that directory are not written over the first', P3-K3, (true-[python-ok, c-ok, cocolog-ok])-Want3),
    cs_run(given, [C], K, [], _),
    cs_text([given, '/cases.json'], K2),
    check('the cases of another directory are copied beside the report', K2, Want3),
    root(Root), atom_concat(Root, '/coding/workflow/suites/evm_tasks.json', Bank4),
    cs_path('own_right', Here4),
    working_directory(Old4, Here4),
    findall(P4, ( member(_, [1, 2]), cs_workflow([sheet_file('sheet.json'), action(validate)], R4), cs_passes(R4, P4) ), Ps4),
    findall(R5, ( member(_, [1, 2]), cs_kernel_run([action(list), bank_file(Bank4)], R5) ), Rs5),
    working_directory(_, Old4),
    check('two runs of each kind in a directory with a sheet', Ps4-Rs5,
          [true-[], true-[]]-[kernel(true, 2, [not_run, not_run]), kernel(true, 2, [not_run, not_run])]),
    cs_sh(['ls ', q(Here4), '/coding/workflow/runs'], T4, _), atomic_list_concat(Ls4, '\n', T4),
    findall(D-N, ( member(D, ['class-synth-', 'class-kernel-']),
                   findall(x, ( member(L, Ls4), sub_atom(L, 0, _, _, D) ), Xs), length(Xs, N) ), Ns4),
    check('runs that name no directory have one of their own, also two of one second', Ns4, ['class-synth-'-2, 'class-kernel-'-2]),
    cs_path('own_mine/report.md', Mine6), cs_path(own_mine, Out6), make_directory(Out6), fixture(Mine6, [mine]),
    cs_workflow([sheet_file(SF3), action(validate), out(Out6)], R6), cs_text(['own_mine/report.md'], T6),
    ( R6 = error(M6), atom(M6), sub_atom(M6, _, _, _, 'has a report.md') -> S6 = refused ; S6 = R6 ),
    check('a directory with a report of somebody else is refused, and the report stays', S6-T6, refused-'mine\n').

%% ---- no cases file -------------------------------------------------------

cs_no_cases :-
    section('class synthesis: a run with no cases file'),
    cs_class('Box', [f(n, int, 3)],
             [m(put, [k-int], int, '', '{"set":"n","value":"n + k"},{"return":"n"}')], C1),
    cs_cases([s(a, 'Box', [c(put, '1', '"value":4')])], K1),
    cs_run(written, [C1], '', [], R1),
    cs_passes(R1, P1),
    check('each language compiles or loads its class, and the run passes', P1, true-[python-ok, c-ok, cocolog-ok]),
    cs_field(R1, [test/status, test/cases], S1),
    check('the summary says that no case was run', S1, [not_configured, 0]),
    cs_path('use.c', Use), cs_path(use, UseExe),
    fixture(Use, ['#include <stdio.h>', '#include "written/c/solution.c"',
                  'int main(void) { Box b = Box_new(); int64_t out; const char *err;',
                  '  if (Box_put(&b, 4, &out, &err)) printf("%d\\n", (int)out); return 0; }']),
    cs_path(written, Out),
    cs_sh(['clang -std=c17 ', q(Use), ' -lm -o ', q(UseExe), ' 2>&1 && ', q(UseExe)], T2, _),
    cs_sh(['cd ', q(Out), '/python && python3 -I -B -c "import sys; sys.path.insert(0, \'.\'); import solution; print(solution.Box().put(4))" 2>&1'], T3, _),
    cocolog(Exe),
    cs_sh(['cd ', q(Out), '/cocolog && ', q(Exe), ' run solution.pl "box_new(B), box_put(B, 4, _, V), write(V), nl" 2>&1'], T4, _),
    check('the three implementations are there and run', [T2, T3, T4], ['7', '7', '7']),
    cs_text([written, '/report.md'], T5),
    ( sub_atom(T5, _, _, _, '/written/c/solution.c') -> Named5 = named ; Named5 = not_named ),
    check('the report names the implementations', Named5, named),
    cs_run(written, [C1], K1, [], R6),
    cs_passes(R6, P6),
    check('a run with cases into the same directory passes', P6, true-[python-ok, c-ok, cocolog-ok]),
    cs_run(written, [C1], '', [], _),
    findall(F, ( member(F, ['python/driver.py', 'c/driver.c', 'cocolog/driver.pl', 'python/test.log', 'c/test.log', 'cocolog/test.log']),
                 cs_text([written, '/', F], T), sub_atom(T, _, _, _, 'case(1') ), Old7),
    check('a run with no cases leaves no case of that run in the drivers and the logs', Old7, []),
    length(Ones8, 300), maplist(=(' + 1'), Ones8), atomic_list_concat(Ones8, Ones),
    format(atom(Deep8), '{"return":"n~w"}', [Ones]),
    cs_class('Deep', [f(n, int, 0)], [m(sum, [], int, '', Deep8)], C8),
    cs_run(deep, [C8], '', [], R8),
    cs_refused(R8, ['the python class does not compile', 'the c class does not compile', '/deep/c/test.log'], V8),
    check('a class that a compiler refuses is no pass, and the log is named', V8, refused),
    Ok9 = method(get, [], int, [], [return(var(n))]), Bad9 = method('no name', [], int, [], [return(var(n))]),
    cs_path(loads, Out9), cs_sh(['mkdir -p ', q(Out9)], _, _),
    findall(V, ( member(Ms, [[Ok9], [Ok9, Bad9]]),
                 answer(cgs_run_suite([class('Box', [field(n, int, 3)], Ms)], [scen(a, 'Box', [step(1, get, [], int, value(3))])],
                                      [case(1, a, 'Box', get, value(3))], Out9, [cocolog], 60000, _, Pass), Pass, V) ), Vs9),
    check('a Cocolog file that loads with an error is no pass, though it ends with 0', Vs9, [true, false]).

%% ---- repair rounds -------------------------------------------------------

%% Three replies of a stub: a fault, another fault, a right sheet. A round
%% sees the reply before it, so the third one is asked with the second.
cs_repairs :-
    section('class synthesis: repair rounds'),
    forall(member(V, ['REASON_LIVE_KEY', 'ANTHROPIC_API_KEY', 'OPENAI_API_KEY']), unsetenv(V)),
    retractall(reason_live_stub(_, _, _)),
    findall(S, ( member(F-B, [mark_a-nowhere_a, mark_b-nowhere_b, mark_c-mark_c]),
                 format(atom(Body), '{"return":"~w"}', [B]),
                 cs_class('Counter', [f(F, int, 0)], [m(value, [], int, '', Body)], C),
                 format(atom(S), '{"classes":[~w]}', [C]) ), [S1, S2, S3]),
    assertz(reason_live_stub(mark_b, class_sheet, S3)),        % the first key that the prompt holds
    assertz(reason_live_stub(mark_a, class_sheet, S2)),
    assertz(reason_live_stub('CLASS TASK', class_sheet, S1)),
    cs_path(repaired, Out1),
    cs_workflow([action(validate), prompt('Define a counter.'), repairs(2), out(Out1)], R1),
    retractall(reason_live_stub(_, _, _)),
    cs_passes(R1, P1),
    check('a repair round is asked with the last reply and its faults', P1, true-[]),
    cs_field(R1, [source, class_summary/fields], F1),
    check('the sheet of the third reply is taken', F1, [model, [[mark_c]]]).

%% ---- the options come before the model -----------------------------------

%% The stub answers each prompt, and the run says how many calls it made.
cs_options_first :-
    section('class synthesis: nothing is asked for a run that cannot go on'),
    cs_class('Box', [f(n, int, 0)], [m(get, [], int, '', '{"return":"n"}')], C),
    format(atom(Sheet), '{"classes":[~w]}', [C]),
    retractall(reason_live_stub(_, _, _)),
    assertz(reason_live_stub('CLASS TASK', class_sheet, Sheet)),
    cs_path(asked, Out), cs_path('away.json', Away), cs_path('empty.txt', Empty), fixture(Empty, ['  ']),
    findall(Calls-Pass, ( member(O, [[prompt('Define a box.')], [prompt('Define a box.'), languages(java)], [prompt('Define a box.'), action(bogus)],
                                     [prompt('Define a box.'), repairs(-1)], [prompt('Define a box.'), timeout(0)],
                                     [prompt('Define a box.'), cases_file(Away)], [prompt_file(Empty)], [prompt(' ')]]),
                          reason_live_stats_reset,
                          append(O, [languages([python]), out(Out)], All), cs_workflow(All, R0),
                          ( R0 = run(Pass, Q) -> cgs_json_rf(Q, calls, none, Calls) ; Pass = R0, Calls = none ) ), Got),
    retractall(reason_live_stub(_, _, _)),
    check('a wrong option, a cases file that is not there and an empty task cost no call', Got,
          [1-true, 0-false, 0-false, 0-false, 0-false, 0-false, 0-false, 0-false]).

%% ---- random formulas -----------------------------------------------------

%% Formulas drawn from a fixed seed, each a method of one class, called with
%% two sets of arguments. What a call must give is what program_call/4, the
%% reference of the IR, gives for the same expression.
cs_random :-
    section('class synthesis: random formulas'),
    Params = [param(a, int), param(b, int), param(x, float), param(s, string),
              param(l, list(int)), param(q, bool)],
    findall(E-T, ( between(2001, 2080, I), Seed0 is I * 7919, K is I mod 8,
                   nth0(K, [int, bool, float, bool, string, bool, list(int), bool], T),
                   cs_draw(T, 5, Seed0, _, E) ), Es),
    findall(Name-method(Name, Params, T, [], [return(E)]),
            ( nth1(I, Es, E-T), format(atom(Name), 'm~d', [I]) ), Named),
    findall(M, member(_-M, Named), Methods),
    Values = [[7, -3, 2.5, "a\u00e9", [4, 5, 6], true], [9223372036854775807, 0, -1.0e300, "", [], false]],
    findall(M-Vs, ( member(_-M, Named), member(Vs, Values) ), Calls),
    findall(step(Id, N, Args, T, Want),
            ( nth1(Id, Calls, method(N, Ps, T, _, Body)-Vs),
              findall(arg(PT, V), ( nth1(J, Ps, param(_, PT)), nth1(J, Vs, V) ), Args),
              program_call(program(random, [function(f, Ps, T, Body)]), f, Vs, Want) ), Steps),
    findall(case(Id, a, 'Rnd', N, Want), member(step(Id, N, _, _, Want), Steps), Cases),
    findall(K, ( member(case(_, _, _, _, W), Cases), functor(W, K, _) ), Kinds),
    cs_count(value, Kinds, NV), cs_count(raised, Kinds, NR),
    ( NV >= 50, NR >= 20 -> Mix = both ; Mix = NV-NR ),
    check('the formulas give values and kinds', Mix, both),
    cs_path(random, Out),
    cs_sh(['mkdir -p ', q(Out)], _, _),
    findall(L-V, ( member(L, [python, c, cocolog]),
                   answer(cgs_run_suite([class('Rnd', [field(f, int, 0)], Methods)], [scen(a, 'Rnd', Steps)], Cases,
                                        Out, [L], 60000, Rows, _), rows(Rows), R1),
                   ( R1 = rows(Rs) -> cs_rows(Rs, [_-V]) ; V = R1 ) ), Ls),
    check('eighty formulas agree with the reference in three languages', Ls, [python-ok, c-ok, cocolog-ok]).

cs_count(X, Xs, N) :- include(==(X), Xs, Ys), length(Ys, N).

%% a number below N from a seed, and the next seed
cs_pick(N, S0, S, K) :-
    S is (S0 * 1103515245 + 12345) mod 2147483648,
    K is (S >> 8) mod N.

cs_draw(T, D, S0, S, E) :-
    cs_pick(4, S0, S1, K0),
    (   ( D =:= 0 ; K0 =:= 0 )
    ->  findall(L, cs_leaf(T, L), Ls),
        cs_one_of(Ls, S1, S, E)
    ;   findall(f(Ts, As, E1), cs_form(T, Ts, As, E1), Fs),
        cs_one_of(Fs, S1, S2, f(Types, Args, E)),
        D1 is D - 1,
        cs_draw_all(Types, D1, S2, S, Args)
    ).

cs_draw_all([], _, S, S, []).
cs_draw_all([T|Ts], D, S0, S, [A|As]) :-
    cs_draw(T, D, S0, S1, A),
    cs_draw_all(Ts, D, S1, S, As).

cs_one_of(Xs, S0, S, X) :-
    length(Xs, N), cs_pick(N, S0, S, K), nth0(K, Xs, X).

cs_leaf(int, E) :- member(E, [var(a), var(b), int(0), int(1), int(-1), int(2), int(9223372036854775807)]).
cs_leaf(float, E) :- member(E, [var(x), float(0.0), float(0.1), float(-2.5), float(1.0e300)]).
cs_leaf(bool, E) :- member(E, [var(q), bool(true), bool(false)]).
cs_leaf(string, E) :- member(E, [var(s), string(""), string("?\"\\\n"), string("z\u20ac")]).
cs_leaf(list(int), E) :- member(E, [var(l), var(l), list(int, []), list(int, [int(1), int(2), int(3)])]).

cs_form(int, [int, int], [A, B], binary(Op, A, B)) :- member(Op, [add, sub, mul, quot, rem]).
cs_form(int, [T], [A], unary(Op, A)) :- member(Op-T, [neg-int, abs-int, trunc-int, trunc-float, len-string, len-list(int)]).
cs_form(int, [list(int), int], [L, I], get(L, I)).
cs_form(float, [TA, TB], [A, B], binary(Op, A, B)) :-
    member(Op, [add, sub, mul, div]), member(TA-TB, [float-float, int-float, float-int]).
cs_form(float, [T], [A], unary(Op, A)) :- member(Op-T, [neg-float, abs-float, float-int]).
cs_form(bool, [TA, TB], [A, B], binary(Op, A, B)) :-
    member(Op, [lt, le, gt, ge, eq, ne]), member(TA-TB, [int-int, int-float, string-string]).
cs_form(bool, [T, T], [A, B], binary(Op, A, B)) :- member(Op, [eq, ne]), member(T, [list(int), bool]).
cs_form(bool, [bool, bool], [A, B], binary(Op, A, B)) :- member(Op, [and, or, and, or, and, or, and, or]).
cs_form(bool, [bool], [A], unary(not, A)).
cs_form(string, [string, string], [A, B], binary(concat, A, B)).
cs_form(list(int), [int, int, int], As, list(int, As)).
cs_form(list(int), [list(int), list(int)], [A, B], binary(concat, A, B)).
cs_form(list(int), [list(int), int, int], [L, I, V], E) :- member(E, [set(L, I, V), insert(L, I, V), sublist(L, I, V)]).
cs_form(list(int), [list(int), int], [L, I], remove(L, I)).

%% ---- the class kernel ----------------------------------------------------

cs_kernel :-
    section('class kernel'),
    cs_path(kernel, Out1),
    cs_kernel_run([action(list), out(Out1)], R1),
    check('list passes and runs nothing', R1, kernel(true, 2, [not_run, not_run])),
    cs_kernel_run([out(Out1)], R2),
    check('the two master tasks pass', R2, kernel(true, 2, [0, 0])),
    cs_bank('bad.json', [bad-'assert BTree(2).keys() == [2], \'keys are wrong\''], Bank3),
    cs_kernel_run([bank_file(Bank3), out(Out1)], R3),
    check('a test that fails is no pass', R3, kernel(false, 1, [1])),
    cs_text(['kernel/bad/test.log'], T3),
    has('the log holds what the test said', 'AssertionError: keys are wrong', T3),
    cs_path('kernel_out/keep/data.txt', Data),
    cs_path('kernel_out/keep', Keep),
    cs_sh(['mkdir -p ', q(Keep), ' && echo precious > ', q(Data)], _, _),
    cs_bank('beside.json', ['../keep'-'assert BTree(2).keys() == []'], Bank4),
    cs_path('kernel_out/out', Out4),
    cs_kernel_run([bank_file(Bank4), out(Out4)], R4),
    cs_text(['kernel_out/keep/data.txt'], T4),
    ( R4 = error(_) -> Said4 = error ; Said4 = R4 ),
    check('a task id that is a path is refused, and the directory beside the output stays',
          Said4-T4, error-'precious\n'),
    cs_bank('shell.json', ['a$(echo x)b.1'-'assert BTree(2).keys() == []'], Bank5),
    cs_kernel_run([bank_file(Bank5), out(Out4)], R5),
    check('a task id is no shell text', R5, kernel(true, 1, [0])),
    cs_path('empty.json', Bank6), fixture(Bank6, ['{"tasks":[]}']),
    cs_kernel_run([bank_file(Bank6), out(Out4)], R6),
    ( R6 = error(ck_error(_)) -> Said6 = error ; Said6 = R6 ),
    check('a bank with no task is an error with a reason', Said6, error),
    cs_path('odd.json', Bank7),
    fixture(Bank7, ['{"tasks":[{"id":"early","difficulty":"master","entry":"BTree","tests":["import sys; sys.exit(0)","assert False"]},',
                    '{"id":"none","difficulty":"master","entry":"BTree","tests":[]},',
                    '{"id":"other","difficulty":"master","entry":"Queue","tests":["assert True"]},',
                    '{"id":"right","difficulty":"master","entry":"BTree","tests":["assert True"]}]}']),
    cs_kernel_run([bank_file(Bank7), out(Out4)], R7),
    check('a task of another entry has a row', R7, kernel(false, 4, [0, 0, not_run, 0])),
    cs_text(['kernel_out/out/report.md'], T7),
    findall(W, ( member(H, ['- early', '- none', '- other', '- right']), cs_line(H, T7, L), member(W, [passed, failed, 'not run']), sub_atom(L, _, _, _, W) ), Ws7),
    check('a test that ends the program early is no pass, and a task with no test is none', Ws7, [failed, failed, 'not run', passed]),
    cs_kernel_run([out(Bank7)], R8),
    ( R8 = error(ck_error(Said8)), sub_atom(Said8, _, _, _, 'cannot be made') -> V8 = said ; V8 = R8 ),
    check('an output directory that cannot be made is an error with a reason', V8, said),
    cs_bank('one.json', [right-'assert True'], Bank9),
    findall(S9-K9, ( member(F9, ['report.md', 'right/notes.txt', 'right/solution.py', 'right/test.py']), cs_path(['kernel_mine/', F9], File9),
                     cs_path('kernel_mine', Out9), cs_sh(['rm -rf ', q(Out9), ' && mkdir -p ', q(Out9), '/right && echo mine > ', q(File9)], _, _),
                     cs_kernel_run([bank_file(Bank9), out(Out9)], R9),
                     ( R9 = error(ck_error(M9)), sub_atom(M9, _, _, _, 'name another one') -> S9 = refused ; S9 = R9 ),
                     cs_text(['kernel_mine/', F9], K9) ), Vs9),
    check('a directory with a report of somebody else, or with his files where a task would stand, is refused, and they stay',
          Vs9, [refused-'mine\n', refused-'mine\n', refused-'mine\n', refused-'mine\n']),
    %% a run that did not come to its end leaves no summary, and a full disk leaves files that are cut
    findall(K11, ( member(K11-Do11, [stopped-'rm summary.json report.md rows.jsonl right/test.log', 'its disk full at the test'-'rm summary.json report.md right/test.log right/result.json; : > rows.jsonl; : > right/test.py',
                                     'its disk full at the program'-'rm summary.json report.md right/t* right/result.json; : > rows.jsonl; head -c 4096 right/solution.py > x; mv x right/solution.py',
                                     'its disk full at the summary'-'rm report.md; : > summary.json', 'the summary cut'-'head -c 200 summary.json > x; mv x summary.json']),
                   cs_path(['kernel_left/', K11], Out11), cs_kernel_run([bank_file(Bank9), out(Out11)], _),
                   cs_sh(['cd ', q(Out11), ' && ', Do11], _, _), cs_kernel_run([bank_file(Bank9), out(Out11)], kernel(true, 1, [0])) ), Ks11),
    check('the directory of a run that did not end can be used again', Ks11, [stopped, 'its disk full at the test', 'its disk full at the program', 'its disk full at the summary', 'the summary cut']),
    cs_path('kernel_left/refused', Out12), cs_kernel_run([bank_file(Bank9), out(Out12)], _), cs_kernel_run([bank_file(Bank9), id(no_such), out(Out12)], R12),
    ( R12 = error(_) -> S12 = refused ; S12 = R12 ), cs_kernel_run([bank_file(Bank9), out(Out12)], R13),
    check('so can it after a run that was refused there, for its id', S12-R13, refused-kernel(true, 1, [0])),
    cs_path('kernel_listed/right/notes.txt', File14), cs_path('kernel_listed', Out14), cs_sh(['mkdir -p ', q(Out14), '/right && echo mine > ', q(File14)], _, _),
    cs_kernel_run([bank_file(Bank9), action(list), out(Out14)], R14), cs_kernel_run([bank_file(Bank9), out(Out14)], R15), cs_text(['kernel_listed/right/notes.txt'], K14),
    ( R15 = error(_) -> S15 = refused ; S15 = R15 ),
    check('a list writes its report beside his files, and makes them no run''s', [R14, S15, K14], [kernel(true, 1, [not_run]), refused, 'mine\n']),
    findall(S10, ( member(F10, ['rows.jsonl', 'summary.json', 'report.md']), cs_path(['kernel_', F10], Out10), cs_path(['kernel_', F10, '/', F10], Taken10),
                   cs_sh(['mkdir -p ', q(Taken10)], _, _), cs_kernel_run([action(list), out(Out10)], R10),
                   ( R10 = error(ck_error(M10)), sub_atom(M10, _, _, _, F10), sub_atom(M10, _, _, 0, 'cannot be written') -> S10 = said ; S10 = R10 ) ), Ss10),
    check('a file of the report that cannot be written is an error that names it', Ss10, [said, said, said]).

cs_kernel_run(Options, Got) :-
    answer(( workflow_class_kernel_run(Options, wp_report(Pass, Q, _, _, _, _)),
             wp_json_get(Q, total, 0, N), wp_json_get(Q, rows, [], Rows),
             findall(E, ( member(R, Rows), wp_json_get(R, exit, none, E) ), Es) ),
           kernel(Pass, N, Es), Got).

%% ---- the contracts of the master tasks -----------------------------------

cs_contracts :-
    section('master contracts'),
    cs_path(contracts, Out1),
    cs_master_run([action(validate), out(Out1)], R1),
    check('the two references pass', R1, master(true, 2, 2, 0)),
    cs_path('contracts_taken/tests', Taken2), cs_path(contracts_taken, Out2), make_directory(Out2), fixture(Taken2, [mine]),
    cs_master_run([action(validate), out(Out2)], R2),
    check('contracts whose files cannot be written have failed, and nothing passes', R2, master(false, 0, 0, 2)),
    cs_master_run([action(validate), out(Taken2)], R3),
    ( R3 = error(mc_error(Said3)), sub_atom(Said3, _, _, _, 'cannot be made') -> V3 = said ; V3 = R3 ),
    check('an output directory that cannot be made is an error with a reason', V3, said),
    cs_path('contracts_mine/summary.json', Mine5), cs_path(contracts_mine, Out5), make_directory(Out5), fixture(Mine5, ['{"mine": 1}']),
    cs_master_run([action(validate), out(Out5)], R5), ( R5 = error(mc_error(_)) -> V5 = refused ; V5 = R5 ), cs_text(['contracts_mine/summary.json'], T5),
    check('a summary of somebody else is not written over', V5-T5, refused-'{"mine": 1}\n'),
    cs_path('path.contracts.json', File4),
    cs_sh(['sed ''s:"btree_master":"../btree_master":'' coding/workflow/suites/master_contracts.json > ', q(File4)], _, _),
    cs_master_run([action(validate), contract_file(File4), out(Out1)], R4),
    ( R4 = error(mc_error(Said4)), sub_atom(Said4, _, _, _, '../btree_master') -> V4 = said ; V4 = R4 ),
    check('and so is a contract whose id is a path', V4, said).

cs_master_run(Options, Got) :-
    answer(( workflow_master_run(Options, wp_report(Pass, Q, _, _, _, _)),
             wp_json_get(Q, exported, none, E), wp_json_get(Q, validated, none, V), wp_json_get(Q, failed, none, F) ),
           master(Pass, E, V, F), Got).

%% The tests and the references of a bank are texts of a file. The programs
%% that run them have none of the keys of the process that starts them.
cs_bank_text :-
    section('the programs of a task bank see no key'),
    cs_path('key.json', Bank), Seen = 'import os; print(\\"seen:\\", os.environ.get(\\"REASON_LIVE_KEY\\"))',
    findall(T, ( member(I-E, [btree_master-'BTree', mvcc_acid-'MVCCStore']),
                 format(atom(T), '{"id":"~w","difficulty":"master","entry":"~w","reference":"class ~w: pass","tests":["~w"]}', [I, E, E, Seen]) ), [T1, T2]),
    fixture(Bank, ['{"tasks":[', T1, ',', T2, ']}']),
    cs_path(key_contract, Out1), cs_path(key_kernel, Out2), cs_path(key_runner, Out3),
    setup_call_cleanup(setenv('REASON_LIVE_KEY', 'a-key-of-nobody'),
        ( cs_master_run([bank_file(Bank), out(Out1)], R1), cs_kernel_run([bank_file(Bank), out(Out2)], R2),
          cocolog(Exe), cs_sh([q(Exe), ' -s coding/workflow/goals-amd/class_backend_runner.pl -- --bank ', q(Bank), ' --out ', q(Out3), ' >/dev/null 2>&1'], _, E3) ),
        unsetenv('REASON_LIVE_KEY')),
    check('they run', R1-R2-E3, master(true, 2, 2, 0)-kernel(true, 2, [0, 0])-0),
    findall(D-S, ( member(D-F, [contract-[key_contract, '/btree_master_report.json'], kernel-[key_kernel, '/btree_master/test.log'],
                                python-[key_runner, '/logs/python_btree_master.log'], c-[key_runner, '/logs/c_btree_master.log'],
                                cocolog-[key_runner, '/logs/cocolog_btree_master.log']]),
                   cs_text(F, T3), ( sub_atom(T3, _, _, _, 'seen: None') -> S = no_key ; S = T3 ) ), Ss),
    check('and none of them has the key', Ss, [contract-no_key, kernel-no_key, python-no_key, c-no_key, cocolog-no_key]).

%% a bank of master tasks Id-Test for the entry BTree
cs_bank(Name, IdTests, File) :- cs_bank(Name, 'BTree', IdTests, File).

cs_bank(Name, Entry, IdTests, File) :-
    findall(json([id-Id, difficulty-master, entry-Entry, tests-[T]]), member(Id-T, IdTests), Ts),
    json_codes(json([tasks-Ts]), Codes),
    cs_path(Name, File),
    write_file_from_codes(File, Codes).

%% ---- a fresh clone -------------------------------------------------------

%% A tree of links to this one, in which coding/workflow/runs is not there,
%% as in a fresh clone, and the Python class libraries are not there.
cs_fresh_clone :-
    section('class synthesis and class kernel: the commands in a fresh clone'),
    root(Root), cs_path(clone, Tree), cocolog(Exe),
    cs_sh(['mkdir -p ', q(Tree), '/coding/workflow && cd ', q(Tree), '/coding && ',
           'for f in ', q(Root), '/coding/*; do case "$f" in */workflow) ;; *) ln -s "$f" . ;; esac; done && cd workflow && ',
           'for f in ', q(Root), '/coding/workflow/*; do case "$f" in */runs|*/class_libraries) ;; *) ln -s "$f" . ;; esac; done'], _, _),
    cs_sh(['cd ', q(Tree), ' && ', q(Exe), ' -s coding/workflow/bugyguard_class_synth.pl -- ',
           '--sheet-file coding/workflow/class_sheets/prototype.json ',
           '--cases-file coding/workflow/class_sheets/prototype_cases.json 2>&1'], T1, E1),
    check('the command with no --out exits with 0', E1, 0),
    has('it says that the run passes', 'pass=true', T1),
    cs_sh(['ls ', q(Tree), '/coding/workflow/runs/class-synth-*/report.md | wc -l | tr -d " "'], N1, _),
    check('its report stands in coding/workflow/runs', N1, '1'),
    cs_sh(['cd ', q(Tree), ' && ', q(Exe), ' -s coding/workflow/bugyguard_class.pl -- --out ', q(Tree), '/kernel 2>&1'], T2, E2),
    check('a kernel whose libraries are away does not pass', E2, 1),
    has('its tasks are counted', 'total=2 passed=0 pass=false', T2),
    cs_sh([q(Exe), ' -s coding/workflow/bugyguard_class_synth.pl -- --repairs two 2>&1'], T3, E3),
    check('a number that is none is a usage error', E3-T3, 1-'usage error: --repairs takes a whole number, not two').

%% ---- a refused allocation in the C libraries -----------------------------

%% Each program includes the library with an allocator that refuses one
%% request, the first, the second and so on until none is left to refuse.
cs_memory :-
    section('class libraries in C: no memory'),
    Alloc = ['#include <stdint.h>', '#include <stdio.h>', '#include <stdlib.h>', '#include <string.h>',
             'static long left = -1;',
             'static int refuse(void) { if (left < 0) return 0; return left-- == 0; }',
             'static void *t_malloc(size_t n) { return refuse() ? NULL : malloc(n); }',
             'static void *t_calloc(size_t n, size_t s) { return refuse() ? NULL : calloc(n, s); }',
             'static void *t_realloc(void *p, size_t n) { return refuse() ? NULL : realloc(p, n); }',
             '#define malloc t_malloc', '#define calloc t_calloc', '#define realloc t_realloc'],
    append(Alloc,
           ['#include "btree.c"',
            'int main(void) {',
            '    long k; int silent = 0;',
            '    for (k = 0; ; k++) {',
            '        BTree *t = bt_new(2); int i, in, refused = 0;',
            '        left = k;',
            '        for (i = 0; i < 40; i++) {',
            '            int64_t key = (i * 7) % 40;',
            '            int r = bt_insert(t, key);',
            '            if (r != 1) {',
            '                refused = 1; silent += r != -1;',
            '                if (bt_contains(t, key)) { printf("%ld: a refused key is there\\n", k); return 1; }',
            '                r = bt_insert(t, key);',
            '            }',
            '            if (r != 1 || !bt_validate(t)) { printf("%ld: no valid tree\\n", k); return 1; }',
            '        }',
            '        for (i = 0, in = 0; i < 40; i++) in += bt_contains(t, i);',
            '        if (in != 40) { printf("%ld: %d keys\\n", k, in); return 1; }',
            '        bt_free(t);',
            '        if (!refused) break;',
            '    }',
            '    printf(k < 20 ? "nothing was refused\\n" : silent ? "no answer -1\\n" : "ok\\n");',
            '    return 0;',
            '}'], Tree),
    cs_c_program('btree.c', 'btree_memory.c', Tree, V1),
    check('a B-tree that gets no memory keeps its keys', V1, 0-ok),
    append(Alloc,
           ['#include "mvcc.c"',
            '#define B(s) (const unsigned char *)(s), sizeof(s)',
            'static int is(MVCCStore *s, const unsigned char *k, size_t kn, const char *v) {',
            '    const unsigned char *p; size_t n;',
            '    int there = mv_get(s, k, kn, &p, &n);',
            '    return v ? there && n == strlen(v) + 1 && !memcmp(p, v, n) : !there;',
            '}',
            'int main(void) {',
            '    static const char *names[] = {"c", "d", "e", "f", "g", "h", "i", "j", "k", "l"};',
            '    long k;',
            '    for (k = 0; ; k++) {',
            '        MVCCStore *s = mv_new(); Tx *t; int i, r, refused = 0; size_t n; unsigned char *shot;',
            '        mv_init_put(s, B("a"), B("old")); mv_init_put(s, B("b"), B("old"));',
            '        t = mv_begin(s);',
            '        mv_tx_put(t, B("a"), B("new")); mv_tx_delete(t, B("b"));',
            '        for (i = 0; i < 10; i++) mv_tx_put(t, (const unsigned char *)names[i], 2, B("new"));',
            '        left = k;',
            '        r = mv_tx_commit(t);',
            '        if (r != 1) {',
            '            refused = 1;',
            '            left = -1;',
            '            if (mv_version(s) != 0 || !is(s, B("a"), "old") || !is(s, B("b"), "old") || !is(s, B("c"), NULL)) {',
            '                printf("%ld: half of a commit is there\\n", k); return 1;',
            '            }',
            '            r = mv_tx_commit(t);',
            '        }',
            '        if (r != 1 || mv_version(s) != 1 || !is(s, B("a"), "new") || !is(s, B("b"), NULL) || !is(s, B("l"), "new")) {',
            '            printf("%ld: the commit is not there\\n", k); return 1;',
            '        }',
            '        left = 0;',
            '        shot = mv_snapshot(s, &n);',
            '        if (shot) { printf("a snapshot with no memory\\n"); return 1; }',
            '        mv_tx_free(t); mv_free(s);',
            '        if (!refused) break;',
            '    }',
            '    printf(k > 10 ? "ok\\n" : "nothing was refused\\n");',
            '    return 0;',
            '}'], Store),
    cs_c_program('mvcc.c', 'mvcc_memory.c', Store, V2),
    check('a commit that gets no memory changes nothing and can be made again', V2, 0-ok),
    append(Alloc,
           ['#include "mvcc.c"',
            '#define B(s) (const unsigned char *)(s), sizeof(s)',
            'static int sees(Tx *t, const unsigned char *k, size_t kn, const char *v) {',
            '    const unsigned char *p; size_t n;',
            '    int there = mv_tx_get(t, k, kn, &p, &n);',
            '    return v ? there && n == strlen(v) + 1 && !memcmp(p, v, n) : !there;',
            '}',
            '/* a call with one request refused, and the same call with memory */',
            '#define TRY(call, no, same) left = k; r = (call); left = -1; \\',
            '    if (r != 1) { refused++; bad += r != (no); bad += !(same); bad += (call) != 1; }',
            'int main(void) {',
            '    int bad = 0, refused = 0; long k;',
            '    for (k = 0; k < 12; k++) {',
            '        MVCCStore *s = mv_new(); Tx *t; int r; const unsigned char *p; size_t n;',
            '        TRY(mv_init_put(s, B("z"), B("old")), 0, !mv_get(s, B("z"), &p, &n))',
            '        t = mv_begin(s);',
            '        TRY(mv_tx_put(t, B("a"), B("one")), -1, sees(t, B("a"), NULL))',
            '        TRY(mv_tx_put(t, B("a"), B("two")), -1, sees(t, B("a"), "one"))',
            '        TRY(mv_tx_delete(t, B("z")), -1, sees(t, B("z"), "old"))',
            '        bad += !sees(t, B("a"), "two"); bad += !sees(t, B("z"), NULL);',
            '        bad += mv_tx_commit(t) != 1;',
            '        mv_tx_free(t); mv_free(s);',
            '    }',
            '    if (refused < 4) printf("only %d requests were refused\\n", refused);',
            '    else if (bad) printf("%d faults\\n", bad);',
            '    else printf("ok\\n");',
            '    return 0;',
            '}'], Calls),
    cs_c_program('mvcc.c', 'mvcc_calls.c', Calls, V3),
    check('a first value, a put and a delete that get no memory change nothing', V3, 0-ok).

cs_c_program(Library, Name, Lines, Exit-Text) :-
    cs_path(memory, Dir), root(Root),
    cs_sh(['mkdir -p ', q(Dir), ' && cp ', q(Root), '/coding/workflow/class_libraries_c/', Library, ' ', q(Dir)], _, _),
    cs_path(['memory/', Name], File),
    fixture(File, Lines),
    cs_sh(['cd ', q(Dir), ' && clang -std=c11 ', Name, ' -o program 2>&1 && ./program'], Text, Exit).

%% ---- three stores, one contract ------------------------------------------

cs_stores :-
    section('class libraries: the three MVCC stores are one'),
    root(Root), cs_path(stores, Dir), cocolog(Exe),
    atom_concat(Root, '/coding/workflow', W),
    cs_sh(['mkdir -p ', q(Dir), '/py ', q(Dir), '/c ', q(Dir), '/co ', q(Dir), '/bt && cd ', q(Dir), ' && ',
           'cp ', q(W), '/class_libraries/mvcc.py py/solution.py && ',
           'cp ', q(W), '/class_libraries_c/mvcc_adapter.py c/solution.py && ',
           'clang -O2 -std=c11 -fPIC -shared ', q(W), '/class_libraries_c/mvcc.c -o c/libmvcc.so && ',
           'cp ', q(W), '/class_libraries_cocolog/mvcc*.pl co/ && cp ', q(W), '/class_libraries_cocolog/mvcc_adapter.py co/solution.py && ',
           'cp ', q(W), '/class_libraries_cocolog/btree*.pl bt/ && cp ', q(W), '/class_libraries_cocolog/btree_adapter.py bt/solution.py'], _, E0),
    check('the stores are built', E0, 0),
    cs_stores_program(Program),
    cs_path('stores/stores.py', File),
    fixture(File, Program),
    cs_sh(['cd ', q(Dir), ' && COCOLOG_BIN=', q(Exe), ' python3 -B stores.py 2>&1'], Text, _),
    forall(member(L-Want, ['equal tuples are one key'-'(1, True, False, 1)',
                           '0.0 and -0.0 are one key'-'zero',
                           'two objects with one pickle are two keys'-'(1, 2, 2)',
                           'a refused commit closes the transaction'-'(False, 1, \'missing\')']),
           ( cs_said(L, Text, Got), atomic_list_concat([Want, Want, Want], ' | ', Want3),
             check(L, Got, Want3) )),
    forall(member(L-Want, ['the C and the Cocolog store keep a copy of a value'-'([1], [1], [5]) | ([1], [1], [5])',
                           'the Python store keeps any object'-'(True, True, [0, 1, 2])',
                           'random transactions agree with a model'-'0 differences',
                           'the C adapter says that there is no memory'-'MemoryError MemoryError',
                           'dropped transactions are freed in the server'-'0 of 100',
                           'dropped trees are freed in the server'-'0 of 20']),
           ( cs_said(L, Text, Got), check(L, Got, Want) )),
    cs_sh(['command -v python3'], Python, _),
    cs_sh(['cd ', q(Dir), '/bt && env -u COCOLOG_BIN PATH=/nonexistent ', q(Python),
           ' -B -c "import solution; solution.BTree(2)" 2>&1 | tail -1'], T2, _),
    has('with no cocolog on the path the adapter says what to set', 'set COCOLOG_BIN', T2).

%% the text after `Label: ' in the program's output, or all of it
cs_said(Label, Text, Got) :-
    atom_concat(Label, ': ', Head),
    cs_line(Head, Text, Line),
    ( Line == '' -> Got = Text ; atom_concat(Head, Got, Line) ).

cs_stores_program(
    ['import importlib.util, os, random, threading',
     'here = os.path.dirname(os.path.abspath(__file__))',
     'def load(d):',
     '    spec = importlib.util.spec_from_file_location("solution_" + d, os.path.join(here, d, "solution.py"))',
     '    m = importlib.util.module_from_spec(spec)',
     '    spec.loader.exec_module(m)',
     '    return m',
     'py, c, co, bt = load("py"), load("c"), load("co"), load("bt")',
     'def each(name, f):',
     '    print(name + ": " + " | ".join(str(f(m)) for m in (py, c, co)))',
     '',
     'def equal(m):',
     '    a, b = "".join(["us", "er"]), "".join(["us", "er"])      # two objects, one text',
     '    k1, k2 = (a, a), (a, b)',
     '    s = m.MVCCStore(); t = s.begin(); t.put(k1, 1); t.commit()',
     '    t1, t2 = s.begin(), s.begin(); t1.put(k1, 2); t2.put(k2, 3)',
     '    return s.get(k2, "missing"), t1.commit(), t2.commit(), len(s.snapshot())',
     'each("equal tuples are one key", equal)',
     'each("0.0 and -0.0 are one key", lambda m: m.MVCCStore({0.0: "zero"}).get(-0.0, "missing"))',
     '',
     'class Key:',
     '    pass',
     'def apart(m):',
     '    a, b = Key(), Key()',
     '    s = m.MVCCStore({a: 1}); t = s.begin(); t.put(b, 2); t.commit()',
     '    return s.get(a), s.get(b), len(s.snapshot())',
     'each("two objects with one pickle are two keys", apart)',
     '',
     'def refused(m):',
     '    s = m.MVCCStore({"a": 1}); t1, t2 = s.begin(), s.begin()',
     '    t1.put("a", 2); t2.put("a", 3); t1.commit(); r = t2.commit(); t2.put("b", 9)',
     '    return r, t2.get("a"), t2.get("b", "missing")',
     'each("a refused commit closes the transaction", refused)',
     '',
     'def alias(m):',
     '    s = m.MVCCStore({"k": [1]}); old, t = s.begin(), s.begin()',
     '    t.get("k").append(2); s.get("k").append(3); s.snapshot()["k"].append(4)',
     '    v = [5]; t.put("k", v); v.append(6); t.get("k").append(7); mine = t.get("k"); t.rollback()',
     '    return s.get("k"), old.get("k"), mine',
     'print("the C and the Cocolog store keep a copy of a value: " + " | ".join(str(alias(m)) for m in (c, co)))',
     'def kept():',
     '    lock = threading.Lock(); s = py.MVCCStore({"lock": lock}); t = s.begin(); t.put("steps", (i for i in range(3)))',
     '    return s.get("lock") is lock, t.commit(), list(s.get("steps"))',
     'try: print("the Python store keeps any object: " + str(kept()))',
     'except TypeError as e: print("the Python store keeps any object: " + str(e))',
     '',
     '# a model: the data, the version, and the version that each key was last written in',
     'def rounds(seed):',
     '    r = random.Random(seed); bad = 0',
     '    keys = ["a", "", 7, None, 0.0, ("us", "us")]',
     '    def fresh(k):      # an equal key that is another object',
     '        a, b = "".join(["u", "s"]), "".join(["u", "s"])',
     '        return r.choice([0.0, -0.0]) if k == 0.0 else r.choice([(a, a), (a, b)]) if k == ("us", "us") else k',
     '    first = {k: r.randrange(9) for k in keys[3:]}',
     '    data, last, version, txs = dict(first), {}, 0, []',
     '    stores = [m.MVCCStore(dict(first)) for m in (py, c, co)]',
     '    for step in range(80):',
     '        if not txs or r.random() < 0.2:',
     '            txs.append([version, dict(data), {}, [s.begin() for s in stores]])',
     '        tx = r.choice(txs[-3:]); at, seen, writes, hs = tx; k = fresh(r.choice(keys)); x = r.random()',
     '        if writes is not None and x < 0.4:',
     '            v = r.choice([step, [step], None]); writes[k] = (v,)',
     '            for h in hs: h.put(k, v)',
     '        elif writes is not None and x < 0.5:',
     '            writes[k] = ()',
     '            for h in hs: h.delete(k)',
     '        elif x < 0.7:',
     '            w = (writes or {}).get(k)',
     '            want = (w[0] if w else "no") if w is not None else seen.get(k, "no")',
     '            bad += sum(h.get(k, "no") != want for h in hs)',
     '        elif x < 0.9:',
     '            want = writes is not None and all(last.get(q, 0) <= at for q in writes)',
     '            if want:',
     '                version += 1',
     '                for q, w in writes.items():',
     '                    last[q] = version; data.pop(q, None)',
     '                    if w: data[q] = w[0]',
     '            tx[2] = None; bad += sum(h.commit() is not want for h in hs)',
     '        else:',
     '            tx[2] = None',
     '            for h in hs: h.rollback()',
     '        bad += sum(s.version() != version or s.snapshot() != data for s in stores)',
     '    return bad',
     'print("random transactions agree with a model: %d differences" % sum(rounds(s) for s in range(8)))',
     '',
     's = c.MVCCStore(); t = s.begin(); said = []',
     'c._lib.mv_tx_put = lambda *a: -1',
     'c._lib.mv_tx_commit = lambda *a: -1',
     'for f in (lambda: t.put("a", 1), t.commit):',
     '    try: said.append(str(f()))',
     '    except MemoryError as e: said.append(type(e).__name__)',
     'print("the C adapter says that there is no memory: " + " ".join(said))',
     '',
     '# an id that the server has forgotten is an error there',
     'def known(m, op, name, ids):',
     '    n = 0',
     '    for i in ids:',
     '        try: m._rpc({"op": op, name: i, "key": "0"}); n += 1',
     '        except RuntimeError: pass',
     '    return "%d of %d" % (n, len(ids))',
     's = co.MVCCStore({"a": 1}); ids = []',
     'for i in range(100):',
     '    t = s.begin(); t.get("a"); ids.append(t._id)',
     'del t',
     's.version()',
     'print("dropped transactions are freed in the server: " + known(co, "tx_get", "tx", ids))',
     'keep = bt.BTree(2); ids = []',
     'for i in range(20):',
     '    b = bt.BTree(2); b.insert(i); ids.append(b._id)',
     'del b',
     'keep.insert(1)',
     'print("dropped trees are freed in the server: " + known(bt, "height", "id", ids))']).

%% ---- the backend runner --------------------------------------------------

%% --work names a directory, so the run writes under the scratch directory alone.
cs_backends :-
    section('class backends: the master tests in three languages'),
    cocolog(Exe), cs_path(backends, Out), cs_path(work, Work),
    cs_sh(['env -u COCOLOG_BIN ', q(Exe), ' -s coding/workflow/goals-amd/class_backend_runner.pl -- --out ', q(Out),
           ' --work ', q(Work), ' 2>&1'], T1, E1),
    cs_bank_tests(N1), All1 is 3 * N1,
    format(atom(Want1), '6/6 rows passed; tests ~d/~d blocks', [All1, All1]),
    has('six of six rows pass with no COCOLOG_BIN', Want1, T1),
    check('and the exit status is 0', E1, 0),
    cs_bank('other.json', 'Queue', [other-'assert True'], Bank2),
    cs_sh([q(Exe), ' -s coding/workflow/goals-amd/class_backend_runner.pl -- --ids other --backends python --bank ', q(Bank2),
           ' --out ', q(Out), ' --work ', q(Work), ' 2>&1'], T2, E2),
    check('a task that no backend has is a row that does not pass', E2, 1),
    has('it is counted', '0/1 rows passed', T2),
    cs_path('work/../keep2', Keep), cs_path('work/../keep2/data.txt', Data),
    cs_sh(['mkdir -p ', q(Keep), ' && echo precious > ', q(Data)], _, _),
    cs_bank('path.json', 'BTree', ['x/../../keep2'-'assert True'], Bank3),
    cs_sh([q(Exe), ' -s coding/workflow/goals-amd/class_backend_runner.pl -- --ids x/../../keep2 --backends python --bank ', q(Bank3),
           ' --out ', q(Out), ' --work ', q(Work), ' >/dev/null 2>&1'], _, E3),
    cs_sh(['ls ', q(Keep), ' | tr "\\n" " "'], T3, _),
    check('a task id that is a path is refused here too', E3-T3, 1-'data.txt '),
    cs_path(own, Own), cs_path('early.json', Bank4),
    fixture(Bank4, ['{"tasks":[{"id":"early","difficulty":"master","entry":"BTree","tests":["import sys; sys.exit(0)","assert False"]}]}']),
    cs_sh(['mkdir -p ', q(Own), '/logs ', q(Own), '/results && echo mine > ', q(Own), '/logs/mine.txt && echo mine > ', q(Own), '/results/mine.txt'], _, _),
    cs_runner(['--ids early --bank ', q(Bank4), ' --out ', q(Own), ' --work ', q(Work)], T4, E4),
    check('a program that ends before its last test is no pass', E4-T4, 1-'0/1 rows passed; tests 0/2 blocks'),
    cs_sh(['cat ', q(Own), '/logs/mine.txt ', q(Own), '/results/mine.txt 2>&1'], T5, _),
    check('the files of the user in logs and results stay', T5, 'mine\nmine'),
    cs_path(own_report, Own8), cs_path('own_report/report.md', Report8), make_directory(Own8), fixture(Report8, [mine]),
    cs_runner(['--ids early --bank ', q(Bank4), ' --out ', q(Own8), ' --work ', q(Work)], T8, E8), cs_text(['own_report/report.md'], K8),
    ( sub_atom(T8, _, _, _, 'has a report.md that no run wrote') -> S8 = refused ; S8 = T8 ),
    check('a report of his is not written over: the run is refused', [E8, S8, K8], [1, refused, 'mine\n']),
    cs_runner(['--ids btree_master,btree_mastr --out ', q(Out), ' --work ', q(Work)], T6, E6),
    check('an id that the bank does not have is an error', E6-T6, 1-'the bank has no task btree_mastr'),
    cs_runner(['--ids btree_master --out ', q(Out), ' --work ', q(Bank4)], T7, E7),
    check('a work directory that cannot be made is a row that does not pass', E7-T7, 1-'0/1 rows passed; tests 0/30 blocks').

%% The runner on the Python backend: the part of its output that says what the
%% run was, or all of it.
cs_runner(Args, Said, Exit) :-
    cocolog(Exe),
    append([[q(Exe), ' -s coding/workflow/goals-amd/class_backend_runner.pl -- --backends python '], Args, [' 2>&1']], Cmd),
    cs_sh(Cmd, Text, Exit),
    (   re_first_atom('[0-9]+/[0-9]+ rows passed; tests [0-9]+/[0-9]+ blocks|the bank has no task [a-z_]*', Text, Said) -> true
    ;   Said = Text
    ).

%% how many tests the bank has for the two classes
cs_bank_tests(N) :-
    read_file_to_codes('coding/workflow/suites/evm_tasks.json', Cs), json_parse(Cs, json(Ps)), memberchk(tasks-Ts, Ps),
    findall(K, ( member(json(T), Ts), memberchk(entry-E, T), memberchk(E, ['BTree', 'MVCCStore']),
                 memberchk(tests-Tests, T), length(Tests, K) ), Ks),
    sum_list(Ks, N).

%% ---- helpers -------------------------------------------------------------

%% a path under the scratch directory
cs_path(Parts, Path) :-
    nb_getval(cs_dir, Dir),
    ( is_list(Parts) -> atomic_list_concat(Parts, Name) ; Name = Parts ),
    atomic_list_concat([Dir, '/', Name], Path).

%% a file's text under the scratch directory, '' when there is none
cs_text(Parts, Text) :-
    cs_path(Parts, File),
    (   exists_file(File) -> read_file_to_codes(File, Cs), atom_codes(Text, Cs) ; Text = '' ).

%% the verdict that stands in a run's report.md, none when there is no report
cs_report_says(Name, Said) :-
    cs_text([Name, '/report.md'], T),
    (   member(Said, ['Pass: **true**', 'Pass: **false**']), sub_atom(T, _, _, _, Said) -> true
    ;   Said = none
    ).

%% the first line of a text that begins with Head, '' when there is none
cs_line(Head, Text, Line) :-
    atomic_list_concat(Lines, '\n', Text),
    ( member(Line, Lines), sub_atom(Line, 0, _, _, Head) -> true ; Line = '' ).

cs_sheet_file(Name, File) :- atom_concat('coding/workflow/class_sheets/', Name, File).

%% a command of texts and q(Path), which is quoted for the shell
cs_sh(Parts, Text, Exit) :-
    findall(P, ( member(X, Parts), ( X = q(V) -> codegen_shell_quote(V, P) ; P = X ) ), Ps),
    atomic_list_concat(Ps, Cmd),
    shell(Cmd, Text, Exit).

%% a JSON list of N ones
cs_ints(N, Text) :-
    length(L, N), maplist(=(1), L),
    atomic_list_concat(L, ',', In),
    format(atom(Text), '[~w]', [In]).

%% cs_class(+Name, +Fields, +Methods, -Json): Fields f(Name, Type, DefaultJson),
%% Methods m(Name, [Param-Type], Result, RequiresJson, BodyJson)
cs_class(Name, Fields, Methods, Json) :-
    findall(T, ( member(f(N, Ty, D), Fields),
                 format(atom(T), '{"name":"~w","type":"~w","default":~w}', [N, Ty, D]) ), Fs),
    findall(T, ( member(m(N, Ps, R, Rq, B), Methods),
                 findall(P, ( member(PN-PT, Ps), format(atom(P), '{"name":"~w","type":"~w"}', [PN, PT]) ), Ps1),
                 atomic_list_concat(Ps1, ',', PsT),
                 format(atom(T), '{"name":"~w","params":[~w],"result":"~w","requires":[~w],"body":[~w]}', [N, PsT, R, Rq, B]) ), Ms),
    atomic_list_concat(Fs, ',', FsT), atomic_list_concat(Ms, ',', MsT),
    format(atom(Json), '{"name":"~w","fields":[~w],"methods":[~w]}', [Name, FsT, MsT]).

%% cs_cases(+Scenarios, -Json): s(Name, Class, [c(Method, ArgsJson, ExpectJson)])
cs_cases(Scenarios, Json) :-
    findall(T, ( member(s(N, C, Steps), Scenarios),
                 findall(P, ( member(c(M, A, E), Steps),
                              format(atom(P), '{"method":"~w","args":[~w],"expect":{~w}}', [M, A, E]) ), Ps),
                 atomic_list_concat(Ps, ',', PsT),
                 format(atom(T), '{"name":"~w","class":"~w","steps":[~w]}', [N, C, PsT]) ), Ts),
    atomic_list_concat(Ts, ',', TsT),
    format(atom(Json), '{"scenarios":[~w]}', [TsT]).

%% One run into the directory Name, '' for no cases file. The result is
%% run(Pass, Quality), failed or error(Ball).
cs_run(Name, Classes, Cases, Options, Result) :-
    atomic_list_concat(Classes, ',', CsT),
    format(atom(Sheet), '{"classes":[~w]}', [CsT]),
    cs_path('a.sheet.json', SheetFile), fixture(SheetFile, [Sheet]),
    (   Cases == '' -> Files = [sheet_file(SheetFile)]
    ;   cs_path('a.cases.json', CasesFile), fixture(CasesFile, [Cases]),
        Files = [sheet_file(SheetFile), cases_file(CasesFile)]
    ),
    cs_path(Name, Out),
    append([out(Out)|Files], Options, All),
    cs_workflow(All, Result).

%% The same sheet and cases with each language alone: what each one did, and
%% not only that they differ.
cs_alone(Name, Classes, Cases, Ls) :-
    findall(L-V, ( member(L, [python, c, cocolog]),
                   cs_run(Name, Classes, Cases, [languages([L])], R),
                   cs_passes(R, P),
                   ( P = _-[L-V0] -> V = V0 ; V = P ) ), Ls).

cs_workflow(Options, Result) :-
    answer(workflow_class_synth_run(Options, cgs_report(Pass, Quality, _, _, _, _)), run(Pass, Quality), Result).

%% Pass and what each language did: ok, missing(Ids), or bad(Id, Expected,
%% Actual) for the first mismatch.
cs_passes(run(Pass, Q), Pass-Ls) :- !,
    cgs_json_rf(Q, rows, [], Rows),
    cs_rows(Rows, Ls0),
    cgs_json_rf(Q, errors, [], Es),
    ( Es == [] -> Ls = Ls0 ; Ls = Es ).
cs_passes(R, R).

cs_rows(Rows, Ls) :-
    findall(L-V, ( member(R, Rows), cgs_json_rf(R, language, '', L),
                   cgs_json_rf(R, missing, [], Missing), cgs_json_rf(R, mismatches, [], Bad),
                   (   Missing \== [] -> V = missing(Missing)
                   ;   Bad = [json(B)|_] -> memberchk(id-I, B), memberchk(expected-E, B), memberchk(actual-A, B), V = bad(I, E, A)
                   ;   cgs_json_rf(R, exit, 1, 0) -> V = ok
                   ;   cgs_json_rf(R, exit, 1, X), V = exit(X)
                   ) ), Ls).

%% refused when the run did not pass and its faults hold each of Needles
cs_refused(run(true, _), _, passed) :- !.
cs_refused(run(false, Q), Needles, V) :- !,
    cgs_json_rf(Q, errors, [], Es),
    atomic_list_concat(Es, '\n', Text),
    (   Es \== [], forall(member(N, Needles), sub_atom(Text, _, _, _, N)) -> V = refused
    ;   V = said(Es)
    ).
cs_refused(R, _, R).

%% fields of the summary: Key, or Key/Sub, a list where Key holds a list
cs_field(run(_, Q), Keys, Vs) :- !,
    findall(V, ( member(K, Keys),
                 (   K = A/B
                 ->  cgs_json_rf(Q, A, none, X),
                     ( is_list(X) -> findall(Y, ( member(J, X), cgs_json_rf(J, B, none, Y) ), V) ; cgs_json_rf(X, B, none, V) )
                 ;   cgs_json_rf(Q, K, none, V)
                 ) ), Vs).
cs_field(R, _, R).

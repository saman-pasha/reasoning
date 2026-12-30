%% coding/workflow/class_synth_tests.pl -- Cocolog self-test for class synthesis.
%%
%%     COCOLOG_LIBRARY="/root/work:/root/work/cocolog/library" \
%%         ../cocolog/cocolog -s coding/workflow/class_synth_tests.pl
%%
%% Runs the supplied-sheet prototype in all three target languages, checks
%% artifact content and language/expected agreement, checks validation-only
%% mode, rejects an unsupported formula, and proves a wrong expected outcome
%% is reported as a mismatch.

:- use_module('coding/workflow/class_synth.pl').
:- use_module(library(json)).
:- use_module(library(os)).

:- set_prolog_flag(double_quotes, string).

main :-
    nb_setval('$selftest_fail', 0),
    catch(selftest, E,
          ( format(atom(EM), 'selftest raised ~q~n', [E]), write(EM),
            nb_setval('$selftest_fail', 1) )),
    nb_getval('$selftest_fail', Fails),
    ( Fails =:= 0 -> format("SELFTEST PASS~n"), halt(0)
    ; format(atom(R), 'SELFTEST FAIL failures=~w~n', [Fails]), write(R), halt(1)
    ).

selftest :-
    clean_selftest_dirs,
    proto_check,
    validate_check,
    invalid_check,
    wrong_check.

proto_check :-
    workflow_class_synth_run([
        action(run),
        sheet_file('coding/workflow/class_sheets/prototype.json'),
        cases_file('coding/workflow/class_sheets/prototype_cases.json'),
        out('/tmp/opencode/cs-selftest-proto'),
        languages([python, c, cocolog]),
        timeout(120000)
    ], Report),
    Report = cgs_report(Pass, Q, _U, supplied, _Sec, _Out),
    selftest_check('supplied prototype pass true', bool(Pass == true)),
    cgs_json_rf(Q, source, '', Source),
    selftest_check('supplied source recorded', bool(Source == supplied)),
    cgs_json_rf(Q, class_count, 0, NClasses),
    cgs_json_rf(Q, method_count, 0, NMethods),
    selftest_check('six classes and 24 methods', bool((NClasses =:= 6, NMethods =:= 24))),
    cgs_json_rf(Q, test, json([]), Tests),
    cgs_json_rf(Tests, pass, @(false), TestPass),
    cgs_json_rf(Tests, scenarios, 0, NScen),
    cgs_json_rf(Tests, cases, 0, NCases),
    selftest_check('tests configured and passed', bool((cgs_bool_true(TestPass), NScen =:= 7, NCases =:= 56))),
    cgs_json_rf(Q, rows, [], Rows),
    length(Rows, NRows),
    selftest_check('three language rows', bool(NRows =:= 3)),
    forall(member(Row, Rows),
           ( cgs_json_rf(Row, language, '', Lang),
             cgs_json_rf(Row, pass, @(false), PassJ),
             cgs_json_rf(Row, cross_language_agree, @(false), CrossJ),
             cgs_json_rf(Row, cases, 0, Cases),
             cgs_json_rf(Row, mismatches, [], Bad),
             cgs_json_rf(Row, missing, [], Missing),
             cgs_json_rf(Row, exit, 1, Exit),
             Cond = (cgs_bool_true(PassJ), cgs_bool_true(CrossJ),
                     Cases =:= 56, Bad == [], Missing == [], Exit =:= 0),
             ( Cond -> true ; format(atom(BM), 'row ~w failed check~n', [Lang]), write(BM) ),
             selftest_check('language row complete', bool(Cond))
           )),
    selftest_check('python solution exists', bool(file_exists('/tmp/opencode/cs-selftest-proto/python/solution.py'))),
    selftest_check('python driver exists', bool(file_exists('/tmp/opencode/cs-selftest-proto/python/driver.py'))),
    selftest_check('c solution exists', bool(file_exists('/tmp/opencode/cs-selftest-proto/c/solution.c'))),
    selftest_check('c driver exists', bool(file_exists('/tmp/opencode/cs-selftest-proto/c/driver.c'))),
    selftest_check('cocolog solution exists', bool(file_exists('/tmp/opencode/cs-selftest-proto/cocolog/solution.pl'))),
    selftest_check('cocolog driver exists', bool(file_exists('/tmp/opencode/cs-selftest-proto/cocolog/driver.pl'))),
    selftest_check('logs non-empty',
                   bool((file_nonempty('/tmp/opencode/cs-selftest-proto/python/test.log'),
                         file_nonempty('/tmp/opencode/cs-selftest-proto/c/test.log'),
                         file_nonempty('/tmp/opencode/cs-selftest-proto/cocolog/test.log')))),
    selftest_check('rows.jsonl non-empty', bool(file_nonempty('/tmp/opencode/cs-selftest-proto/rows.jsonl'))),
    selftest_check('report.md non-empty', bool(file_nonempty('/tmp/opencode/cs-selftest-proto/report.md'))),
    selftest_check('summary.json non-empty', bool(file_nonempty('/tmp/opencode/cs-selftest-proto/summary.json'))).

validate_check :-
    workflow_class_synth_run([
        action(validate),
        sheet_file('coding/workflow/class_sheets/prototype.json'),
        out('/tmp/opencode/cs-selftest-val'),
        languages([python, c, cocolog])
    ], Report),
    Report = cgs_report(Pass, Q, _U, supplied, _Sec, _Out),
    selftest_check('validate action passes', bool(Pass == true)),
    cgs_json_rf(Q, rows, [], Rows),
    selftest_check('validate writes no test rows', bool(Rows == [])),
    selftest_check('validate report exists', bool(file_nonempty('/tmp/opencode/cs-selftest-val/report.md'))).

invalid_check :-
    workflow_class_synth_run([
        action(run),
        sheet_file('coding/workflow/class_sheets/invalid_string_builtin.json'),
        out('/tmp/opencode/cs-selftest-bad'),
        languages([python, c, cocolog])
    ], Report),
    Report = cgs_report(Pass, Q, _U, supplied, _Sec, _Out),
    selftest_check('unsupported formula rejected', bool(Pass == false)),
    cgs_json_rf(Q, errors, [], Errors),
    selftest_check('unsupported formula has explicit fault',
                   bool((Errors \== [], member(E, Errors),
                         atom(E), sub_atom(E, _, _, _, 'outside the class-synth subset')))),
    selftest_check('invalid sheet writes failed summary', bool(file_nonempty('/tmp/opencode/cs-selftest-bad/summary.json'))).

wrong_check :-
    workflow_class_synth_run([
        action(run),
        sheet_file('coding/workflow/class_sheets/prototype.json'),
        cases_file('coding/workflow/class_sheets/wrong_counter_cases.json'),
        out('/tmp/opencode/cs-selftest-wrong'),
        languages([python, c, cocolog])
    ], Report),
    Report = cgs_report(Pass, Q, _U, supplied, _Sec, _Out),
    selftest_check('wrong expectation fails overall', bool(Pass == false)),
    cgs_json_rf(Q, rows, [], Rows),
    length(Rows, NRows),
    selftest_check('wrong expectation still runs all three languages', bool(NRows =:= 3)),
    forall(member(Row, Rows),
           ( cgs_json_rf(Row, pass, @(true), PassJ),
             cgs_json_rf(Row, mismatches, [], Bad),
             length(Bad, NBad),
             selftest_check('wrong expectation mismatch reported',
                            bool((PassJ == @(false), NBad =:= 1, Bad = [B],
                                  cgs_json_rf(B, id, 0, MId), MId =:= 1)))
           )),
    cgs_json_rf(Q, test, json([]), Tests),
    cgs_json_rf(Tests, status, '', Status),
    selftest_check('wrong tests status failed', bool(Status == failed)).

selftest_check(Name, bool(Cond)) :-
    (   Cond
    ->  format(atom(L), 'ok - ~w~n', [Name]), write(L)
    ;   format(atom(L), 'FAIL - ~w~n', [Name]), write(L),
        nb_getval('$selftest_fail', F), F1 is F + 1, nb_setval('$selftest_fail', F1)
    ).

file_exists(Path) :-
    ( exists_file(Path) -> true ; false ).

file_nonempty(Path) :-
    exists_file(Path),
    read_file_to_codes(Path, Codes),
    length(Codes, N), N > 0.

clean_selftest_dirs :-
    forall(member(D, ['/tmp/opencode/cs-selftest-proto',
                      '/tmp/opencode/cs-selftest-val',
                      '/tmp/opencode/cs-selftest-bad',
                      '/tmp/opencode/cs-selftest-wrong']),
           cgs_clean_dir(D)).

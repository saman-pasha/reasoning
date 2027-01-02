%% test/derive.pl -- method B (coding/plan/derive.pl, since 2.8.0): the
%% reasoning keeps an agenda of concepts and asks a model (a stub here)
%% about one at a time; the definition's form chooses the template, and a
%% call of a concept no one defined yet is a new question.
%%
%%     cocolog -s test/derive.pl
%%
%% The sections: the definition forms read alone; answers that do not
%% read; a concept the reasoning finds (is_prime asks for count_divisors);
%% an iteration with a refusal; a wrong fact and the repair; a task in
%% words, its signature asked; a concept of no inputs; lists and a helper;
%% the probe (since 2.9.0: a helper wrong only past its facts, found by
%% asking about the calls the program made, and repaired); the
%% reasoning's own definitions (since 2.10.0: a helper never asked, a
%% definition that does not read replaced, a difference that keeps the
%% model's, the probe's outcomes in the first answer, two helpers in one
%% question, a located concept mended without a question); one question
%% a cycle (since 2.11.0: the tree of concepts in one answer, the repairs
%% of a check in one question, the walk's outcomes in one question; since
%% 2.24.14 the parts a reply did not answer asked again in one question,
%% and a concept that nothing reaches any more not asked again); a
%% helper the reasoning names and defines (since 2.12.0: a fold inside a
%% formula); a binary
%% search tree of nine concepts, held to a Prolog one on random keys and
%% written in the three languages; and tools/plan/code.pl --method
%% derive. The sections before the probe's turn it off (probes(0)), and the
%% ones before the reasoning's own definitions turn those off (infer(false)).

:- use_module('test/prelude.pl').
:- use_module('coding/plan/derive.pl').
:- use_module('coding/plan/tasks.pl').
:- use_module('coding/compiler/run.pl').
:- use_module(library(reasoning/reason)).

main :-
    retractall(reason_live_stub(_, _, _)),
    forall(member(S, [forms, bonsai, corrections, misread, far_facts, prompt_examples, rc_prompt_range, rc_said_faults, task_examples, rc_less_asked, rc_lines_say, rc_corrected, rc_corrected_whole, rc_library_corrected, rc_no_example, rc_only_examples, rc_rounded, rc_rounding_asked, rc_part_kept, rc_example_forms, rc_update_ends, rc_columns, rc_mutual, rc_stands, rc_search_ends, rc_item_ranges, answers, found, cases_found, iteration, repair, in_words, no_inputs, lists, probe, own, cycle, helper, helpers_two, fold_of_fold, library, shared, lifted, iteration_start, rebuilt, end_case, tree,
                      written(cocolog), written(python), written(c), tool]),
           once(S)),
    retractall(reason_live_stub(_, _, _)),
    checks_done.

td_here(cocolog).
td_here(python) :- shell('command -v python3', _, 0).
td_here(c) :- shell('command -v clang', _, 0).
td_here(cicilang) :- cicilang_available([]).

%% A stub's reply: its lines joined.
td_stub(Key, Round, Lines) :-
    atomic_list_concat(Lines, '\n', Reply),
    assertz(reason_live_stub(Key, Round, Reply)).

%% ---- the forms ---------------------------------------------------------------------

forms :-
    section('the forms of a definition'),
    forall(td_form(Line, Sig, Comp, Calls),
           ( dv_definition(Line, Sig, C, K, F),
             format(atom(L), 'reads: ~w', [Line]),
             check(L, C-K-F, Comp-Calls-[]) )),
    forall(td_form_refused(Line, Sig, Part),
           ( dv_definition(Line, Sig, _, _, F),
             atomic_list_concat(F, ' | ', FT),
             (   sub_atom(FT, _, _, _, Part) -> Got = said ; Got = FT ),
             format(atom(L), 'refuses: ~w', [Line]),
             check(L, Got, said) )),
    forall(td_fact_line(Line, Want),
           ( dv_fact(Line, f, Got),
             format(atom(L), 'reads: ~w', [Line]),
             check(L, Got, Want) )),
    dv_fact('f(x, 2) is 3.', f, Bare),
    (   atom(Bare), sub_atom(Bare, _, _, _, 'the arguments are JSON values') -> Said = said ; Said = Bare ),
    check('refuses: a bare word among the arguments', Said, said).

%% The values of a FACT line are JSON, or as Python writes them (3.1.0: a
%% string in single quotes beside true, null or 1e3 was refused).
td_fact_line('f("a", true) is false.', fact(f, [a, @(true)], value(@(false)))).
td_fact_line('f(\'a\', True) is False.', fact(f, [a, @(true)], value(@(false)))).
td_fact_line('f(\'a\', true) is false.', fact(f, [a, @(true)], value(@(false)))).
td_fact_line('f(\'a\', 1e3) is 2.', fact(f, [a, 1000.0], value(2))).
td_fact_line('f(\'a\', true) raises too_long.', fact(f, [a, @(true)], raised(too_long))).

td_form('f(n) is n * n + 1.', sig(f, [n-int], int),
        json([kind-formula, value-'n * n + 1']), []).
td_form('f(n) is n plus 1 times n.', sig(f, [n-int], int),
        json([kind-formula, value-'n + 1 * n']), []).
td_form('sign(n) is 1 when n is greater than 0, -1 when n < 0, and 0 otherwise.', sig(sign, [n-int], int),
        json([kind-formula, value-'(if n > 0 then (1) else ((if n < 0 then (-1) else (0))))']), []).
td_form('count_primes(n) is 0 when n < 2, and the number of v from 2 to n such that is_prime(v) otherwise.', sig(count_primes, [n-int], int),
        json([kind-cases, cases-[json([when-'n < 2', computation-json([kind-formula, value-'0'])])],
              otherwise-json([kind-count, var-v, from-'2', to-n, where-'is_prime(v)'])]), [is_prime/1]).
td_form('count_primes(n) is 0 when n < 2, and the sum of (if is_prime(v) then 1 else 0) for v from 2 to n otherwise.', sig(count_primes, [n-int], int),
        json([kind-cases, cases-[json([when-'n < 2', computation-json([kind-formula, value-'0'])])],
              otherwise-json([kind-fold, var-v, from-'2', to-n, start-'0', op-add, term-'(if is_prime(v) then 1 else 0)'])]), [is_prime/1]).
td_form('s(n) is the sum of k for k from 1 to n, starting from 5 when n > 0, the least d from 1 to 9 such that d * d > -n, or 9 if there is none when n > -50, and -1 otherwise.', sig(s, [n-int], int),
        json([kind-cases, cases-[json([when-'n > 0', computation-json([kind-fold, var-k, from-'1', to-n, start-'5', op-add, term-k])]),
                                 json([when-'n > -50', computation-json([kind-first, var-d, from-'1', to-'9', where-'d * d > -n', otherwise-'9'])])],
              otherwise-json([kind-formula, value-'-1'])]), []).
td_form('p(n) is false when n < 2, true when n rem d != 0 for every d from 2 to n - 1 when n < 100, and n rem 2 is 1 otherwise.', sig(p, [n-int], bool),
        json([kind-cases, cases-[json([when-'n < 2', computation-json([kind-formula, value-false])]),
                                 json([when-'n < 100', computation-json([kind-all, var-d, from-'2', to-'n - 1', where-'n rem d != 0'])])],
              otherwise-json([kind-formula, value-'n rem 2 == 1'])]), []).
td_form('is_prime(n) is n > 1 and count_divisors(n) == 2.', sig(is_prime, [n-int], bool),
        json([kind-formula, value-'n > 1 and count_divisors(n) == 2']), [count_divisors/1]).
td_form('count_divisors(n) is the number of d from 1 to n such that n rem d is 0.', sig(count_divisors, [n-int], int),
        json([kind-count, var-d, from-'1', to-n, where-'n rem d == 0']), []).
td_form('total(xs) is the sum of xs[i] for i from 0 to len(xs) - 1.', sig(total, [xs-'list(int)'], int),
        json([kind-fold, var-i, from-'0', to-'len(xs) - 1', start-'0', op-add, term-'xs[i]']), []).
td_form('fact(n) is the product of k for k from 1 to n.', sig(fact, [n-int], int),
        json([kind-fold, var-k, from-'1', to-n, start-'1', op-mul, term-k]), []).
td_form('squares(n) is the list of k * k for k from 1 to n.', sig(squares, [n-int], 'list(int)'),
        json([kind-fold, var-k, from-'1', to-n, start-'[]', op-add, term-'[k * k]']), []).
td_form('top(xs) is the greatest of xs[i] for i from 1 to len(xs) - 1, starting from xs[0].', sig(top, [xs-'list(int)'], int),
        json([kind-fold, var-i, from-'1', to-'len(xs) - 1', start-'xs[0]', op-max, term-'xs[i]']), []).
td_form('word(n) is the text of piece(n, k) for k from 1 to n.', sig(word, [n-int], string),
        json([kind-fold, var-k, from-'1', to-n, start-'\'\'', op-add, term-'piece(n, k)']), [piece/2]).
td_form('least_factor(n) is the least d from 2 to n such that n rem d == 0, or n if there is none.', sig(least_factor, [n-int], int),
        json([kind-first, var-d, from-'2', to-n, where-'n rem d == 0', otherwise-n]), []).
td_form('first_neg(xs) is the least i from 0 to len(xs) - 1 such that xs[i] < 0, or it raises none_negative if there is none.', sig(first_neg, [xs-'list(int)'], int),
        json([kind-first, var-i, from-'0', to-'len(xs) - 1', where-'xs[i] < 0', otherwise_raise-none_negative]), []).
td_form('sorted(xs) is true when xs[i] <= xs[i + 1] for every i from 0 to len(xs) - 2.', sig(sorted, [xs-'list(int)'], bool),
        json([kind-all, var-i, from-'0', to-'len(xs) - 2', where-'xs[i] <= xs[i + 1]']), []).
td_form('has_zero(xs) is true when xs[i] is 0 for some i from 0 to len(xs) - 1.', sig(has_zero, [xs-'list(int)'], bool),
        json([kind-any, var-i, from-'0', to-'len(xs) - 1', where-'xs[i] == 0']), []).
td_form('Start with m = n, steps = 0. While m != 1, m becomes next(m), steps becomes steps + 1. collatz(n) is steps.', sig(collatz, [n-int], int),
        json([kind-iterate, state-[json([name-m, start-n]), json([name-steps, start-'0'])], while-'m != 1',
              update-[json([name-m, value-'next(m)']), json([name-steps, value-'steps + 1'])], result-steps]), [next/1]).
td_form('collatz(n) is Start with m = n, steps = 0. While m != 1, m becomes next(m), steps becomes steps + 1. collatz(n) is steps.', sig(collatz, [n-int], int),
        json([kind-iterate, state-[json([name-m, start-n]), json([name-steps, start-'0'])], while-'m != 1',
              update-[json([name-m, value-'next(m)']), json([name-steps, value-'steps + 1'])], result-steps]), [next/1]).
%% Bonsai 9B formula variants read by the reasoning.
td_form('is_palindrome(s) is true when for every v from 0 to len(s) / 2, code(s, v) == code(s, len(s) - 1 - v).', sig(is_palindrome, [s-string], bool),
        json([kind-all, var-v, from-'0', to-'quot(len(s), 2)', where-'code(s, v) == code(s, len(s) - 1 - v)']), []).
td_form('collatz_steps(n) is Start with x = n, c = 0. While x is not 1, if x is even, x becomes x / 2, else x becomes 3 * x + 1, c becomes c + 1. collatz_steps(n) is c.', sig(collatz_steps, [n-int], int),
        json([kind-iterate, state-[json([name-x, start-n]), json([name-c, start-'0'])], while-'x != 1',
              update-[json([name-x, value-'if rem(x, 2) == 0 then x quot 2 else 3 * x + 1']), json([name-c, value-'c + 1'])], result-c]), []).
%% a `/' over floats stays a division (3.1.0: every `/' of an iteration was made `quot')
td_form('Start with g = x, k = 0. While k < 20, g becomes (g + x / g) / 2.0, k becomes k + 1. root(x) is g.', sig(root, [x-float], float),
        json([kind-iterate, state-[json([name-g, start-x]), json([name-k, start-'0'])], while-'k < 20',
              update-[json([name-g, value-'(g + x / g) / 2.0']), json([name-k, value-'k + 1'])], result-g]), []).
td_form('Start with g = 1, k = 0. While k < 20, g becomes (g + x / g) / 2.0, k becomes k + 1. root(x) is g.', sig(root, [x-float], float),
        json([kind-iterate, state-[json([name-g, start-'1']), json([name-k, start-'0'])], while-'k < 20',
              update-[json([name-g, value-'(g + x / g) / 2.0']), json([name-k, value-'k + 1'])], result-g]), []).
td_form('Start with m = n, k = 0. While m > 0, k becomes if n / 2 > k then k + 1 else k, m becomes m / 3 + 0 * m. q(n) is k.', sig(q, [n-int], int),
        json([kind-iterate, state-[json([name-m, start-n]), json([name-k, start-'0'])], while-'m > 0',
              update-[json([name-k, value-'if n / 2 > k then k + 1 else k']), json([name-m, value-'m quot 3 + 0 * m'])], result-k]), []).
%% the two sides of `if C, ..., else ...' name two states (3.1.0: the value after the else went to the first one)
td_form('Start with x = 0, y = 0, k = 0. While k < n, if k > 2, x becomes 1, else y becomes 7, k becomes k + 1. g(n) is x.', sig(g, [n-int], int),
        json([kind-iterate, state-[json([name-x, start-'0']), json([name-y, start-'0']), json([name-k, start-'0'])], while-'k < n',
              update-[json([name-x, value-'if k > 2 then 1 else x']), json([name-y, value-'if k > 2 then y else 7']), json([name-k, value-'k + 1'])], result-x]), []).
%% `is even' is said of the operand before it, not of the whole line (3.1.0)
td_form('h(n) is n > 3 and n is even.', sig(h, [n-int], bool), json([kind-formula, value-'n > 3 and rem ( n , 2 ) == 0']), []).
td_form('h(n) is if n is even then 1 else 2.', sig(h, [n-int], int), json([kind-formula, value-'if rem ( n , 2 ) == 0 then 1 else 2']), []).
td_form('h(n) is n is not odd or n + 1 is even.', sig(h, [n-int], bool), json([kind-formula, value-'rem ( n , 2 ) == 0 or rem ( n + 1 , 2 ) == 0']), []).
%% a parameter with the name mod (3.1.0: the word was made `rem' wherever it stood)
td_form('mod_add(a, b, mod) is (a + b) mod mod.', sig(mod_add, [a-int, b-int, mod-int], int), json([kind-formula, value-'(a + b) mod mod']), []).

bonsai :-
    section('Bonsai formula forms'),
    td_bonsai_parses(
        'f(s, i) is char(s, i) is \'a\' or \'e\' or \'U\'.',
        sig(f, [s-string, i-int], bool), code),
    answer(dv_range('s is from "" to "abc".', [s-string], R), R, RangeGot),
    check('Bonsai string literal range bounds become lengths', RangeGot, range(s, 0, 3)),
    td_bonsai_parses(
        'm(a, b) is Start with i = 0, j = 0, res = []. While i < len(a) or j < len(b), if i < len(a) and j < len(b) and a[i] < b[j] then res becomes res + [a[i]], i becomes i + 1, else if i < len(a) then res becomes res + [a[i]], i becomes i + 1, else res becomes res + [b[j]], j becomes j + 1. m(a, b) is res.',
        sig(m, [a-'list(int)', b-'list(int)'], 'list(int)'), nested_if),
    answer(dv_failing_subformulas(
               ['bad: `x\' is an int where len takes a string [failing subformula: `len(n)` at characters 5-10, line 1, column 5]'],
               Ss), Ss, SubGot),
    check('failing subformulas are pulled out for the repair question', SubGot, ['len(n)']),
    answer(dv_failing_subformulas(
               ['example twice(3): wrong value [failing formula node in formula (value): `n * 2` at characters 1-5, line 1, column 1]'],
               Ss2), Ss2, SubGot2),
    check('a formula-node mismatch is pulled out for the repair question', SubGot2, ['n * 2']),
    answer(dv_fault_remedies_text(
               ['DEFINITION: `x\' is not `x becomes E\', a state x and its new value E'],
               RemText), RemText, RemGot),
    ( sub_atom(RemGot, _, _, _, 'HOW TO CORRECT THESE FAULTS'), sub_atom(RemGot, _, _, _, 'While C, x becomes E, y becomes E') -> GotRem = said ; GotRem = RemGot ),
    check('a formula fault gets a corrective formula remedy', GotRem, said),
    retractall(reason_live_stub(_, _, _)),
    td_stub('THE CONCEPT TO DEFINE:\nstall(n: int)', derive,
            ['DEFINITION: Start with i = 0, c = 0. While i < n, i becomes if n > 0 then i else i + 1, c becomes c + 1. stall(n) is c.',
             'RANGE: n is from 0 to 100.',
             'FACT: stall(1) is 1.',
             'FACT: stall(3) is 3.']),
    td_stub('TARGET FORMULAS TO REWRITE', derive_formula_fix, ['i + 1']),
    program_derive('stall(n: int) -> int: returns the delay of n. Input range: n is between 0 and 100.',
                   [name(stall), probes(0), infer(false)], LFResult),
    (   LFResult = planned(_, _, LFRounds),
        memberchk(round(derive_formula_fix(stall), []), LFRounds)
    ->  GotLF = said
    ;   GotLF = LFResult
    ),
    check('a localized loop fault is fixed by the model formula reply', GotLF, said),
    LQJSON = json([kind-iterate,
                   state-[json([name-i, start-'0']), json([name-c, start-'0'])],
                   while-'i < n',
                   update-[json([name-i, value-'if n > 0 then i else i + 1']),
                           json([name-c, value-'c + 1'])],
                   result-c]),
    LQTargets = [slot('iterate update 1 (value)', 'if n > 0 then i else i + 1')],
    LQNews = ['if n > 0 then i else i + 1'],
    ( dv_fix_patch_targets(LQTargets, LQNews, LQJSON, _) -> GotLQ = accepted ; GotLQ = rejected ),
    check('a corrected loop formula must change the state on the else branch', GotLQ, rejected),
    retractall(reason_live_stub(_, _, _)),
    td_stub('THE CONCEPT TO DEFINE:\nlinear_double(n: int)', derive,
            ['DEFINITION: linear_double(n) is n * n n.',
             'RANGE: n is from -100 to 100.',
             'FACT: linear_double(2) is 4.',
             'FACT: linear_double(3) is 6.']),
    td_stub('Rewrite ONLY the DEFINITION line', derive_definition_fix,
            ['DEFINITION: linear_double(n) is n * 2.']),
    program_derive('linear_double(n: int) -> int: twice n. Input range: n is between -100 and 100.',
                   [name(linear_double), probes(0), infer(false)], LDResult),
    (   LDResult = planned(_, _, LDRounds),
        memberchk(round(derive_definition_fix(linear_double), []), LDRounds)
    ->  GotLD = said
    ;   GotLD = LDResult
    ),
    check('a localized definition fault is fixed by the model definition reply', GotLD, said),
    retractall(reason_live_stub(_, _, _)),
    td_stub('THE CONCEPT TO DEFINE:\nplus_one(n: int)', derive,
            ['DEFINITION: Start with i = 0. While i < n, if n > 0, increment i. plus_one(n) is i + 1.',
             'RANGE: n is from 0 to 100.',
             'FACT: plus_one(1) is 2.',
             'FACT: plus_one(3) is 4.']),
    td_stub('Rewrite ONLY the DEFINITION line', derive_definition_fix,
            ['DEFINITION: Start with i = 0. While i < n, i becomes i + 1. plus_one(n) is i + 1.']),
    program_derive('plus_one(n: int) -> int: returns n plus one. Input range: n is between 0 and 100.',
                   [name(plus_one), probes(0), infer(false)], PLResult),
    (   PLResult = planned(_, _, PLRounds),
        memberchk(round(derive_definition_fix(plus_one), []), PLRounds)
    ->  GotPL = said
    ;   GotPL = PLResult
    ),
    check('a localized prose update fault is fixed by the model definition reply', GotPL, said),
    retractall(reason_live_stub(_, _, _)),
    td_stub('THE CONCEPT TO DEFINE:\ncount_letters(s: string)', derive,
            ['DEFINITION: count_letters(s) is the number of v from 0 to len(s) - 1 such that code(s, v) == 97.',
             'RANGE: s is from 0 to 100.',
             'FACT: count_letters("ab") is 2.',
             'FACT: count_letters("aa") is 2.']),
    td_stub('THE CALLS TO WORK OUT:\n- count_letters("ab")\n\n', derive_fact_fix,
            ['FACT: count_letters("ab") is 1.']),
    program_derive('count_letters(s: string) -> int: how many characters of s are a.',
                   [name(count_letters), probes(0), infer(false)], CFResult),
    (   CFResult = planned(_, _, CFRounds),
        memberchk(round(derive_fact_fix(count_letters), [CFSaid]), CFRounds)
    ->  GotCF = CFSaid
    ;   GotCF = CFResult
    ),
    check('a wrong example FACT is corrected where a second answer, asked blind, is the definition\'s', GotCF,
          'FACT count_letters("ab") corrected: the first answer was the value 2; asked again with the call alone, the value 1, as the definition gives'),
    retractall(reason_live_stub(_, _, _)).

%% ---- one part of a concept corrected (3.1.0: what the review of bugyguard found) -----

td_run(Task, Opts0, Stubs, Result) :-
    retractall(reason_live_stub(_, _, _)),
    forall(member(stub(Key, Round, Lines), Stubs), td_stub(Key, Round, Lines)),
    append(Opts0, [name(t), probes(0), infer(false)], Opts),
    ( catch(program_derive(Task, Opts, R), E, R = raised(E)) -> Result = R ; Result = no_result ),
    retractall(reason_live_stub(_, _, _)).

%% what the program of a result gives for a call, and the rounds' names
td_gives(planned(P, _, _), F, As, O) :- !, program_call(P, F, As, [steps(1000000)], O).
td_gives(failed(_, _), _, _, none) :- !.
td_gives(R, _, _, R).
td_rounds(R, Ws) :-
    ( R = planned(_, _, L) -> true ; R = failed(_, L) -> true ; L = [] ),
    findall(W, member(round(W, _), L), Ws).

corrections :-
    section('one part of a concept corrected'),
    %% a wrong definition, the right outcomes in the task's own text, and a
    %% model that gives the definition's values when it is asked again
    Collatz = stub('THE CONCEPT TO DEFINE:\ncollatz_steps(n: int)', derive,
                   ['DEFINITION: Start with x = n, c = 0. While x != 1, if x rem 2 == 0 then x becomes x quot 2 else x becomes 3 * x + 1, c becomes c + 1. collatz_steps(n) is c.',
                    'RANGE: n is from 1 to 1000.', 'FACT: collatz_steps(1) is 0.', 'FACT: collatz_steps(6) is 8.', 'FACT: collatz_steps(7) is 16.']),
    Same = stub('THE CALLS TO WORK OUT', derive_fact_fix, ['FACT: collatz_steps(6) is 2.', 'FACT: collatz_steps(7) is 5.']),
    td_run('collatz_steps(n: int) -> int: the steps from n to 1. For example collatz_steps(6) is 8 and collatz_steps( 7 ) is 16.', [], [Collatz, Same], R1),
    td_gives(R1, collatz_steps, [6], O1), td_rounds(R1, W1),
    check('an outcome that the task itself states is never changed, nor asked about', O1-W1,
          none-[derive(collatz_steps), check, derive_repair(collatz_steps)]),
    %% a second answer that stands by the first: the definition is asked again
    td_run('collatz_steps(n: int) -> int: the steps from n to 1.', [],
           [Collatz, stub('THE CALLS TO WORK OUT', derive_fact_fix, ['FACT: collatz_steps(6) is 8.', 'FACT: collatz_steps(7) is 16.'])], R2),
    td_gives(R2, collatz_steps, [6], O2), td_rounds(R2, W2),
    check('facts a second answer confirms are kept, and the definition is asked again', O2-W2,
          none-[derive(collatz_steps), check, derive_fact_fix(collatz_steps), derive_repair(collatz_steps)]),
    dv_local_fact_user('the task', f, sig(f, [n-int], int), [wrong([6], [6], value(8), value(2))], User),
    findall(X, ( member(X, ['- f(6)', '8', ' 2', 'DEFINITION', 'wrong']), sub_atom(User, _, _, _, X) ), Holds),
    check('the second question holds the call, and not what was claimed or computed', Holds, ['- f(6)']),
    %% a right definition and one wrong fact
    Twice = ['RANGE: n is from -100 to 100.', 'FACT: twice(2) is 4.', 'FACT: twice(3) is 6.'],
    td_run('twice(n: int) -> int: twice n.', [],
           [stub('THE CONCEPT TO DEFINE:\ntwice(n: int)', derive, ['DEFINITION: twice(n) is n * 2.', 'FACT: twice(10) is 21.'|Twice]),
            stub('Rewrite ONLY the DEFINITION line', derive_definition_fix, ['DEFINITION: twice(n) is if n == 10 then 21 else n * 2.']),
            stub('THE CALLS TO WORK OUT', derive_fact_fix, ['FACT: twice(10) is 20.'])], R3),
    td_gives(R3, twice, [10], O3), td_rounds(R3, W3),
    check('one wrong fact is no fault of the DEFINITION line', O3-W3, value(20)-[derive(twice), check, derive_fact_fix(twice)]),
    %% two DEFINITION lines, and none: asked again (each ran to the 1 GB stack limit)
    Again = stub('THE RULES FOUND THESE FAULTS', derive_repair, ['DEFINITION: twice(n) is n * 2.'|Twice]),
    Line = stub('Rewrite ONLY the DEFINITION line', derive_definition_fix, ['DEFINITION: twice(n) is n * 2.']),
    forall(member(Name-Lines, ['two DEFINITION lines'-['DEFINITION: twice(n) is n * 2.', 'DEFINITION: twice(n) is n + n.'],
                               'no DEFINITION line'-[]]),
           ( append(Lines, Twice, Ls),
             td_run('twice(n: int) -> int: twice n.', [], [stub('THE CONCEPT TO DEFINE:\ntwice(n: int)', derive, Ls), Again, Line], R4),
             td_gives(R4, twice, [21], O4), td_rounds(R4, W4),
             check(Name, O4-W4, value(42)-[derive(twice), derive_repair(twice)]) )),
    %% the corrected line put in by its tag, however the answer wrote the old one
    forall(member(Name-Lines, ['an apostrophe before the line'-['Here\'s the answer:', 'DEFINITION: twice(n) is n * n n.'],
                               'the definition on two lines'-['DEFINITION: twice(n) is', 'n * n n.']]),
           ( append(Lines, Twice, Ls),
             td_run('twice(n: int) -> int: twice n.', [], [stub('THE CONCEPT TO DEFINE:\ntwice(n: int)', derive, Ls), Line], R5),
             td_gives(R5, twice, [21], O5), td_rounds(R5, W5),
             check(Name, O5-W5, value(42)-[derive(twice), derive_definition_fix(twice)]) )),
    %% the concepts that a corrected line and the refusals call
    td_run('half(n: int) -> int: half of an even number; it raises odd_number for an odd one.', [],
           [stub('THE CONCEPT TO DEFINE:\nhalf(n: int)', derive,
                 ['REFUSES: it raises odd_number when is_odd_one(n).', 'DEFINITION: half(n) is n / 2.', 'RANGE: n is from 0 to 1000.',
                  'FACT: half(4) is 2.', 'FACT: half(10) is 5.', 'FACT: half(3) raises odd_number.',
                  'CONCEPT: is_odd_one', 'SIGNATURE: is_odd_one(n: int) -> bool', 'DEFINITION: is_odd_one(n) is n rem 2 == 1.',
                  'RANGE: n is from 0 to 1000.', 'FACT: is_odd_one(3) is true.', 'FACT: is_odd_one(4) is false.']),
            stub('Rewrite ONLY the DEFINITION line', derive_definition_fix, ['DEFINITION: half(n) is int_half(n).']),
            stub('THE CONCEPT TO DEFINE:\nint_half', derive,
                 ['SIGNATURE: int_half(n: int) -> int', 'DEFINITION: int_half(n) is n quot 2.', 'RANGE: n is from 0 to 1000.',
                  'FACT: int_half(3) is 1.', 'FACT: int_half(4) is 2.'])], R6),
    td_gives(R6, half, [8], O6), td_gives(R6, half, [7], O7),
    check('after a corrected line: a concept of a refusal is still there, a new one is asked about', O6-O7, value(4)-raised(odd_number)),
    %% a reply that fits nothing is a question too
    Wrong = ['DEFINITION: f(n) is the number of v from 1 to n such that v rem 2 == 0.', 'RANGE: n is from 0 to 100.',
             'FACT: f(1) is 1.', 'FACT: f(2) is 1.', 'FACT: f(3) is 2.'],
    reason_live_stats_reset,
    td_run('f(n: int) -> int: how many odd numbers there are from 1 to n.', [questions(3), repairs(4)],
           [stub('THE CONCEPT TO DEFINE:\nf(n: int)', derive, Wrong), stub('THE RULES FOUND THESE FAULTS', derive_repair, Wrong),
            stub('THE CALLS TO WORK OUT', derive_fact_fix, ['I cannot tell.'])], R8),
    reason_live_stats(St), memberchk(calls-NC, St), td_rounds(R8, W8),
    check('questions(3) is three questions, each with its round in the log', NC-W8,
          3-[derive(f), check, derive_fact_fix(f), derive_repair(f), check]),
    corrections_more.

%% What the second reading of this part found (3.1.0).
corrections_more :-
    %% a claimed error where the formulas give a value: the REFUSES line is
    %% what is missing, and the claim is not made a value
    td_run('half_of(n: int) -> int: half of n, rounded down; it raises negative for a number below 0.', [],
           [stub('THE CONCEPT TO DEFINE:\nhalf_of(n: int)', derive,
                 ['DEFINITION: half_of(n) is n quot 2.', 'FACT: half_of(4) is 2.', 'FACT: half_of(5) is 2.', 'FACT: half_of(-3) raises negative.']),
            stub('THE CALLS TO WORK OUT', derive_fact_fix, ['FACT: half_of(-3) is -1.']),
            stub('THE RULES FOUND THESE FAULTS', derive_repair,
                 ['DEFINITION: half_of(n) is n quot 2.', 'REFUSES: it raises negative when n < 0.', 'FACT: half_of(4) is 2.', 'FACT: half_of(5) is 2.', 'FACT: half_of(-3) raises negative.'])], R1),
    td_gives(R1, half_of, [-3], O1), td_rounds(R1, W1),
    check('a claimed error is never made the value of the formulas', O1-W1, raised(negative)-[derive(half_of), check, derive_repair(half_of)]),
    %% the two places of a merge: each keeps its own on a branch where the
    %% other moves (asked of the patch alone: a loop that stands still costs
    %% a million steps in a whole run)
    Common = json([kind-iterate, state-[json([name-i, start-'0']), json([name-j, start-'0']), json([name-c, start-'0'])],
                   while-'i < len(a) and j < len(b)',
                   update-[json([name-i, value-'if a[i] < b[j] then i + 1 else i']), json([name-j, value-'if a[i] > b[j] then j + 1 else j']),
                           json([name-c, value-'if a[i] == b[j] then c + 1 else c'])],
                   result-c]),
    Two = [slot('iterate update 1 (value)', 'if a[i] < b[j] then i + 1 else i'), slot('iterate update 2 (value)', 'if a[i] > b[j] then j + 1 else j')],
    News = ['if a[i] <= b[j] then i + 1 else i', 'if a[i] >= b[j] then j + 1 else j'],
    (   dv_fix_patch_targets(Two, News, Common, json(CF)), memberchk(update-Us, CF)
    ->  findall(V, ( member(json(U), Us), memberchk(value-V, U) ), Got2a)
    ;   Got2a = refused
    ),
    check('of two states one may stand still on a branch where the other moves', Got2a,
          ['if a[i] <= b[j] then i + 1 else i', 'if a[i] >= b[j] then j + 1 else j', 'if a[i] == b[j] then c + 1 else c']),
    derive_local_formula_system(FSys),
    ( sub_atom(FSys, _, _, _, 'a formula keeps its state on a branch only where another target moves on that branch') -> Got2 = said ; Got2 = not_said ),
    check('and the question says so', Got2, said),
    %% a corrected line in the form that the fault's own hint asks for
    td_run('prime_number(n: int) -> bool: true when n is a prime number.', [],
           [stub('THE CONCEPT TO DEFINE:\nprime_number(n: int)', derive,
                 ['DEFINITION: prime_number(n) is n > 1 and the number of d from 1 to n such that n rem d == 0 == 2.', 'RANGE: n is from 0 to 50.',
                  'FACT: prime_number(1) is false.', 'FACT: prime_number(7) is true.', 'FACT: prime_number(9) is false.']),
            stub('Rewrite ONLY the DEFINITION line', derive_definition_fix,
                 ['DEFINITION: prime_number(n) is n > 1 and (the number of d from 1 to n such that n rem d == 0) == 2.'])], R3),
    td_gives(R3, prime_number, [11], O3), td_rounds(R3, W3),
    check('a count in parentheses in a corrected line is a helper, as in an answer', O3-W3,
          value(true)-[derive(prime_number), derive_definition_fix(prime_number), lifted(count_for_prime_number)]),
    %% the question after a corrected fact shows the corrected fact
    First = ['DEFINITION: first_code(s) is code(s, 0) + 0.', 'FACT: first_code("a") is 98.', 'FACT: first_code("b") is 98.'],
    td_run('first_code(s: string) -> int: the code of the first character of s; it raises empty_text for an empty text.', [],
           [stub('THE CONCEPT TO DEFINE:\nfirst_code(s: string) -> int, the function that the task asks for.\n\nYOUR LAST ANSWER FOR IT:\nDEFINITION: first_code(s) is code(s, 0) + 0.\nFACT: first_code("a") is 97.', derive_repair,
                 ['DEFINITION: first_code(s) is code(s, 0) + 0.', 'REFUSES: it raises empty_text when len(s) == 0.', 'FACT: first_code("a") is 97.', 'FACT: first_code("b") is 98.', 'FACT: first_code("") raises empty_text.']),
            stub('THE CONCEPT TO DEFINE:\nfirst_code(s: string)', derive, First),
            stub('THE CALLS TO WORK OUT', derive_fact_fix, ['FACT: first_code("a") is 97.'])], R4),
    string_codes(Empty, []),
    td_gives(R4, first_code, [Empty], O4), td_rounds(R4, W4),
    check('the question after a corrected fact shows that fact', O4-W4,
          raised(empty_text)-[derive(first_code), check, derive_fact_fix(first_code), check, derive_repair(first_code)]),
    derive_focus_prompt(Focus),
    findall(X, ( member(X, ['CONCEPT: name', 'ONE concept']), sub_atom(Focus, _, _, _, X) ), Xs),
    check('the prompt of a repair allows several concepts', Xs, ['CONCEPT: name']),
    %% one entry for each bracket of a fault
    answer(dv_failing_subformulas(['example stall(1): loop progress fault: while `i < n` can repeat with control state(s) unchanged; [failing update in iterate update 1 (value): `if n > 0 then i else i + 1` at characters 1-26, line 1, column 1 can keep control state `i` unchanged].'], Ss), Ss, Got5),
    check('a fault with other quoted words gives one failing subformula', Got5, ['if n > 0 then i else i + 1']),
    %% a fact that the reading leaves out is said
    td_run('fact_of(n: int) -> int: the product of 1 to n.', [],
           [stub('THE CONCEPT TO DEFINE:\nfact_of(n: int)', derive,
                 ['DEFINITION: fact_of(n) is the product of v for v from 1 to n.', 'RANGE: n is from 0 to 20.', 'FACT: fact_of(0) is 1.', 'FACT: fact_of(5) is 120.', 'FACT: fact_of(21) raises int_overflow.'])], R6),
    ( R6 = planned(_, _, L6), memberchk(round(left_out(fact_of), Said6), L6) -> true ; Said6 = R6 ),
    check('a fact that is left out has its round in the log', Said6,
          ['FACT fact_of(21) raises int_overflow: outside the RANGE, where the program refuses the argument itself']).

%% ---- the examples that a task gives (3.2.0) ------------------------------------------

task_examples :-
    section('the examples of a task are its facts'),
    forall(td_example(Name, Text, Want),
           ( dv_task_signature(Text, Sig), ( dv_task_examples(Text, Sig, Got) -> true ; Got = none ), check(Name, Got, Want) )),
    %% a definition that one of them refutes, and the question that says so
    td_late(Late),
    Fee = 'THE CONCEPT TO DEFINE:\nlate_fee(days: int',
    Wrong = stub(Fee, derive, ['DEFINITION: late_fee(days, member) is 0 when days <= 3, and (days - 3) * 50 otherwise.', 'RANGE: days is from 0 to 365.', 'FACT: late_fee(10, false) is 350.']),
    Right = stub('late_fee(5,true): the example says the value 40, and the sheet\'s formulas give the value 100', derive_repair,
                 ['DEFINITION: late_fee(days, member) is 0 when days <= 3, (days - 3) * 20 when member, and (days - 3) * 50 otherwise.', 'RANGE: days is from 0 to 365.']),
    td_run(Late, [], [Right, Wrong], R1), td_gives(R1, late_fee, [6, true], O1), td_rounds(R1, W1),
    check('an example that refutes the definition: asked again, and right', O1-W1, value(60)-[derive(late_fee), check, derive_repair(late_fee)]),
    td_run(Late, [], [stub('correct the definition)', derive_repair, ['DEFINITION: late_fee(days, member) is 0 when days <= 3, (days - 3) * 20 when member, and (days - 3) * 50 otherwise.', 'RANGE: days is from 0 to 365.']), Wrong], R2),
    td_gives(R2, late_fee, [6, true], O2), check('the question says that the example is the task\'s own', O2, value(60)),
    %% a fact of the answer that says otherwise
    td_run(Late, [], [stub(Fee, derive, ['DEFINITION: late_fee(days, member) is 0 when days <= 3, (days - 3) * 20 when member, and (days - 3) * 50 otherwise.', 'RANGE: days is from 0 to 365.', 'FACT: late_fee(5, true) is 41.'])], R3),
    td_gives(R3, late_fee, [5, true], O3), ( R3 = planned(_, _, L3), memberchk(round(task_example(late_fee), T3), L3) -> true ; T3 = R3 ),
    check('the example goes before the answer\'s fact', O3-T3, value(40)-['late_fee(5, true): the task says the value 40, and the answer said the value 41']).

td_late('late_fee(days: int, member: bool) -> int: nothing for 3 days, then 50 a day, and 20 a day for a member. Examples: late_fee(3, true) is 0; late_fee(5, false) is 100; late_fee(5, true) is 40.').

td_example('numbers, an error, other signs', 'f(n: int) -> int: f(3) is 7 times as much as f(1). f(2) is 4, f(4) is 8 and f(5) returns 10. f(0) raises zero_in; f(6)==12, f(7) -> 14.',
           [fact(f, [2], value(4)), fact(f, [4], value(8)), fact(f, [5], value(10)), fact(f, [0], raised(zero_in)), fact(f, [6], value(12)), fact(f, [7], value(14))]).
td_example('texts with a comma and a point in them', 'g(s: string) -> string: for example g("a, b") gives "x. y", and g("") is "".',
           [fact(g, ['a, b'], value('x. y')), fact(g, [''], value(''))]).
td_example('lists, decimals, yes and no', 'h(xs: list(float), on: bool) -> list(string): h([1.5, 2], true) is ["a", "b"]. h([], false) is [].',
           [fact(h, [[1.5, 2], @(true)], value([a, b])), fact(h, [[], @(false)], value([]))]).
td_example('another name that ends in the name', 'f(n: int) -> int: half_f(4) is 2, and f(4) is 9.', [fact(f, [4], value(9))]).
td_example('a call with other arguments or another kind of value', 'f(n: int) -> int: f(1, 2) is 3, f("a") is 4, f(5) is "b", f(6) is 7.', [fact(f, [6], value(7))]).

%% less is asked where the task gives examples
rc_less_asked :-
    section('a task with examples: fewer facts, no outcomes, no probe'),
    td_late(Late), Fee = 'THE CONCEPT TO DEFINE:\nlate_fee(days: int',
    Def = 'DEFINITION: late_fee(days, member) is 0 when days <= 3, (days - 3) * 20 when member, and (days - 3) * 50 otherwise.', Rg = 'RANGE: days is from 0 to 365.',
    td_run(Late, [probes(1)], [stub('ALSO give the OUTCOME', derive, ['DEFINITION: late_fee(days, member) is 1.']),
                               stub('Give at most three more FACT: lines for it', derive, [Def, Rg])], R1), td_rounds(R1, W1),
    check('one question', W1, [derive(late_fee)]),
    td_run(Late, [probes(1)], [stub('YOUR LAST ANSWER', derive_repair, [Def, Rg]), stub(Fee, derive, ['DEFINITION: late_fee(days, member) is (days - 3) * 50.', Rg])], R2), td_rounds(R2, W2),
    check('and after a repair the examples judge', W2, [derive(late_fee), check, derive_repair(late_fee)]),
    td_run('late_fee(days: int, member: bool) -> int: nothing for 3 days, then 50 a day, and 20 a day for a member. For example late_fee(3, true) is 0.', [probes(1)],
           [stub('ALSO give the OUTCOME', derive, [Def, Rg, 'FACT: late_fee(5, false) is 100.', 'OUTCOME: late_fee(13, true) is 200.'])], R3), td_rounds(R3, W3),
    check('with one example the outcomes are asked as before', W3, [derive(late_fee), probe]).

%% a concept with no SIGNATURE line (3.2.0)
rc_lines_say :-
    section('the lines of a concept say its signature'),
    td_run('marks_kept(ls: list(string)) -> int: how many texts do not begin with a slash.', [],
           [stub('THE CONCEPT TO DEFINE:\nmarks_kept(ls: list(string))', derive,
                 ['DEFINITION: marks_kept(ls) is the number of v from 0 to len(ls) - 1 such that is_kept(ls, v).', 'FACT: marks_kept([]) is 0.', 'FACT: marks_kept(["- a", "/ b"]) is 1.',
                  'CONCEPT: is_kept', 'DEFINITION: is_kept(ls, i) is code(ls[i], 0) != 47.', 'FACT: is_kept(["- a"], 0) is true.', 'FACT: is_kept(["/ b"], 0) is false.'])], R1),
    td_gives(R1, marks_kept, [["x", "/", "-"]], O1), td_rounds(R1, W1),
    check('the head names the parameters, the facts show the types', O1-W1, value(2)-[derive(marks_kept), given(is_kept)]),
    forall(member(Name-Lines-Want, ['an int among floats'-['DEFINITION: p(x) is x.', 'FACT: p(1) is 1.', 'FACT: p(2.5) is 2.5.']-sig(p, [x-float], float),
                                    'the empty list alone leaves the type open'-['DEFINITION: p(x) is 1.', 'FACT: p([]) is 1.', 'FACT: p([[]]) is 1.']-none,
                                    'two types in one place'-['DEFINITION: p(x) is 1.', 'FACT: p(1) is 1.', 'FACT: p("a") is 1.']-none,
                                    'an iteration: the head stands in its last sentence'-['DEFINITION: Start with r = 0. While r < n, r becomes r + 1. p(n, xs) is r.', 'FACT: p(1, ["a"]) is 1.', 'FACT: p(2, []) is 2.']-sig(p, [n-int, xs-'list(string)'], int)]),
           ( atomic_list_concat(Lines, '\n', Reply), dv_lines(Reply, Tagged), ( dv_signature_said(Tagged, p, Got) -> true ; Got = none ), check(Name, Got, Want) )).

%% the error lies in a helper, and the answer to the repair says so (3.2.0)
rc_corrected :-
    section('a repair that corrects a helper'),
    td_late(Late), Fee = 'THE CONCEPT TO DEFINE:\nlate_fee(days: int',
    First = stub(Fee, derive, ['DEFINITION: late_fee(days, member) is 0 when days <= 3, and (days - 3) * day_price(member) otherwise.', 'RANGE: days is from 0 to 365.',
                               'CONCEPT: day_price', 'SIGNATURE: day_price(member: bool) -> int', 'DEFINITION: day_price(member) is (if member then 30 else 50).', 'FACT: day_price(true) is 30.', 'FACT: day_price(false) is 50.']),
    td_run(Late, [], [stub('If the error lies in a KNOWN concept', derive_repair, ['CONCEPT: day_price', 'DEFINITION: day_price(member) is (if member then 20 else 50).']), First], R1),
    td_gives(R1, late_fee, [6, true], O1), td_rounds(R1, W1),
    check('the helper alone: it takes its place, and the rest stays', O1-W1, value(60)-[derive(late_fee), given(day_price), check, corrected(day_price), derive_repair(late_fee)]),
    td_run(Late, [repairs(1)], [stub('THE RULES FOUND THESE FAULTS', derive_repair, ['CONCEPT: day_price', 'DEFINITION: day_price(member) is 20 unless member.']), First], R2), td_rounds(R2, W2),
    ( R2 = failed(_, L2), memberchk(round(corrected(day_price), [F2|_]), L2) -> true ; F2 = R2 ), ( atom(F2), sub_atom(F2, _, _, _, 'unless') -> G2 = said ; G2 = F2 ),
    check('one that does not read is refused, and said', G2-W2, said-[derive(late_fee), given(day_price), check, corrected(day_price), derive_repair(late_fee), check]).

%% a corrected helper: what goes with it and what stays (3.2.0: the findings of a
%% reader who tried to break the repairs of this version)
rc_corrected_whole :-
    section('a repair that corrects a helper: its refusals, its names, the task\'s examples, the other questions'),
    Fee = 'fee(days: int) -> int: 20 for each day after the third. A number of days under 0 raises negative. Examples: fee(3) is 0; fee(5) is 40.',
    LateSig = 'SIGNATURE: late_days(days: int) -> int', LateDef = 'DEFINITION: late_days(days) is (if days > 3 then days - 3 else 0).', LF = ['FACT: late_days(2) is 0.', 'FACT: late_days(9) is 6.'],
    append([['DEFINITION: fee(days) is late_days(days) * 30.', 'CONCEPT: late_days', LateSig, LateDef, 'REFUSES: it raises negative when days < 0.'], LF], A1),
    append([['DEFINITION: fee(days) is late_days(days) * 20.', 'CONCEPT: late_days', LateSig, LateDef], LF], B1),
    td_run(Fee, [edges(false)], [stub('THE RULES FOUND THESE FAULTS', derive_repair, B1), stub('THE CONCEPT TO DEFINE:\nfee', derive, A1)], R1), td_gives(R1, fee, [5], O1), td_gives(R1, fee, [-1], O1b),
    check('a helper that the answer only repeats keeps its REFUSES line', O1-O1b, value(40)-raised(negative)),
    Fee2 = 'fee(days: int) -> int: 20 for each day after the third. Examples: fee(3) is 0; fee(5) is 40.',
    append([['DEFINITION: fee(days) is late_days(days) * 20.', 'CONCEPT: late_days', LateSig, 'DEFINITION: late_days(days) is (if days > 2 then days - 2 else 0).', 'FACT: late_days(2) is 0.', 'FACT: late_days(9) is 7.']], A3),
    td_run(Fee2, [edges(false)], [stub('THE RULES FOUND THESE FAULTS', derive_repair, ['CONCEPT: late_days', 'SIGNATURE: late_days(n: int) -> int', 'DEFINITION: late_days(n) is (if n > 3 then n - 3 else 0).'|LF]), stub('THE CONCEPT TO DEFINE:\nfee', derive, A3)], R3), td_gives(R3, fee, [5], O3),
    check('a correction that names the parameter otherwise', O3, value(40)),
    td_run(Fee2, [edges(false)], [stub('OF YOUR LAST ANSWER THE LINES FOR A KNOWN CONCEPT WERE NOT TAKEN:\n- late_days:', derive_repair, ['CONCEPT: late_days', LateSig, LateDef|LF]),
                      stub('THE RULES FOUND THESE FAULTS', derive_repair, ['CONCEPT: late_days', LateSig, 'DEFINITION: late_days(days) is the days after three.'|LF]), stub('THE CONCEPT TO DEFINE:\nfee', derive, A3)], R4), td_gives(R4, fee, [5], O4),
    check('why a correction was not taken is said in the next question', O4, value(40)),
    append([['DEFINITION: fee(days) is late_days(days) * 20.', 'CONCEPT: late_days', LateSig, LateDef, 'FACT: late_days(4) is 2.', 'FACT: late_days(9) is 6.']], A5),
    td_run(Fee2, [repairs(1), edges(false)], [stub('THE CONCEPT TO DEFINE:\nlate_days', derive_repair, [LateSig, LateDef, 'FACT: late_days(4) is 1.', 'FACT: late_days(9) is 6.', 'CONCEPT: fee', 'DEFINITION: fee(days) is late_days(days) * 50.']), stub('THE CONCEPT TO DEFINE:\nfee', derive, A5)], R5),
    ( R5 = failed(_, L5), member(round(check, Fs5), L5), member(F5, Fs5), sub_atom(F5, 0, _, _, 'example fee(5): the example says the value 40') -> G5 = said ; G5 = R5 ),
    check('the task\'s function, written again beside a helper, keeps to the task\'s examples', G5, said),
    Sum = 'late_total(rows: list(list(int)), grace: int) -> int: 2 and 5 for each row whose second number is over grace, for each one over. Examples: late_total([[1, 10], [2, 3]], 3) is 37; late_total([], 3) is 2.',
    td_run(Sum, [edges(false)], [stub('THE RULES FOUND THESE FAULTS', derive_repair, ['CONCEPT: sum_for_late_total', 'DEFINITION: sum_for_late_total(rows, grace) is the sum of (if rows[v][1] > grace then (rows[v][1] - grace) * 5 else 0) for v from 0 to len(rows) - 1.']),
                     stub('THE CONCEPT TO DEFINE:\nlate_total', derive, ['DEFINITION: late_total(rows, grace) is 2 + (the sum of (if rows[v][1] > grace then (rows[v][1] - grace) * 4 else 0) for v from 0 to len(rows) - 1).'])], R6), td_gives(R6, late_total, [[[1, 10], [2, 3]], 3], O6),
    check('a helper that the rules took out of the formula is corrected for good', O6, value(37)),
    Bill = 'bill(days: int, rooms: int) -> int: 20 for each day over three, 9 for each room over three, and 2. Examples: bill(3, 3) is 2; bill(5, 4) is 51.',
    append([['DEFINITION: bill(days, rooms) is day_part(days) + room_part(rooms) + 2.', 'CONCEPT: day_part', 'SIGNATURE: day_part(days: int) -> int', 'DEFINITION: day_part(days) is over_three(days) * 20.', 'FACT: day_part(3) is 0.', 'FACT: day_part(5) is 40.',
             'CONCEPT: room_part', 'SIGNATURE: room_part(rooms: int) -> int', 'DEFINITION: room_part(rooms) is over_three(rooms) * 9.', 'FACT: room_part(3) is 0.', 'FACT: room_part(4) is 9.']], ABC),
    append([ABC, ['CONCEPT: over_three', 'SIGNATURE: over_three(n: int) -> int', 'DEFINITION: over_three(n) is (if n > 2 then n - 2 else 0).', 'FACT: over_three(1) is 0.', 'FACT: over_three(0) is 0.']], A7),
    append([['CONCEPT: bill'|ABC], ['CONCEPT: over_three', 'DEFINITION: over_three(n) is (if n > 3 then n - 3 else 0).', 'FACT: over_three(1) is 0.', 'FACT: over_three(5) is 2.']], B7),
    td_run(Bill, [edges(false)], [stub('THERE ARE SEVERAL CONCEPTS TO DEFINE AGAIN', derive_repair, B7), stub('THE CONCEPT TO DEFINE:\nbill', derive, A7)], R7), td_gives(R7, bill, [5, 4], O7),
    check('in a question for several concepts too', O7, value(51)).

%% a library with a wrong helper: the repair corrects it for this program, and the library
%% does not get a function that was made with another helper than its own
rc_library_corrected :-
    section('a repair that corrects a concept of the library'),
    scratch(Dir), atom_concat(Dir, '.lib', File), setup_call_cleanup(open(File, write, S), format(S, '~q.~n', [concept(late_days, sig(late_days, [days-int], int), 'late_days(days) is (if days > 2 then days - 2 else 0)', [], [], [fact(late_days, [0], value(0)), fact(late_days, [9], value(7))])]), close(S)),
    td_run('fee(days: int) -> int: 20 for each day after the third. Examples: fee(3) is 0; fee(5) is 40.', [edges(false), library(File)],
           [stub('THE RULES FOUND THESE FAULTS', derive_repair, ['CONCEPT: late_days', 'SIGNATURE: late_days(days: int) -> int', 'DEFINITION: late_days(days) is (if days > 3 then days - 3 else 0).', 'FACT: late_days(2) is 0.', 'FACT: late_days(9) is 6.']),
            stub('THE CONCEPT TO DEFINE:\nfee', derive, ['DEFINITION: fee(days) is late_days(days) * 20.'])], R), td_gives(R, fee, [5], O), td_rounds(R, W), concept_library_read(File, Lib), findall(N, member(concept(N, _, _, _, _, _), Lib), Ns),
    ( member(library(_), W) -> U = used ; U = not_used ), check('the program is right, and the library is as it was', O-U-Ns, value(40)-not_used-[late_days]),
    sh_join(['rm -f -- ', File], Rm), proc_run(Rm, 10000, _, _).

%% what is no example, and an example in another form
rc_no_example :-
    section('sentences that are no examples, and examples in other forms'),
    Sig = sig(f, [n-int], int),
    forall(member(T-Want, ['tri f(4) is 10. Note that f(3) + f(2) is 9.'-[[4]-value(10)], 'The sum of f(1) and f(2) is 5; f(3) is 6.'-[[3]-value(6)],
                           'The old one was wrong: f(4) returned 6 there, and today f(4) gives 6, but f(4) must be 10.'-[], 'f(3) is called first. f(5) is 11.'-[[5]-value(11)],
                           'f(4) == 40\nf(6) == 56\nf(0) == 0'-[[4]-value(40), [6]-value(56), [0]-value(0)], '- f(2) is 4\n- f(3) is 9'-[[2]-value(4), [3]-value(9)], '`f(4)` is 40 and `f(6) == 56`.'-[[4]-value(40), [6]-value(56)]]),
           ( dv_task_examples(T, Sig, Fs), findall(As-O, member(fact(_, As, O), Fs), Got), check(T, Got, Want) )),
    dv_task_examples('f(10) == False; f(11) == True', sig(f, [n-int], bool), F2), findall(As-O, member(fact(_, As, O), F2), G2), check('Python\'s False and True', G2, [[10]-value(@(false)), [11]-value(@(true))]),
    dv_task_examples('f(\'ab\') == \'ba\', f("c") == \'c\'', sig(f, [s-string], string), F3), findall(As-O, member(fact(_, As, O), F3), G3), check('texts in single quotes', G3, [[ab]-value(ba), [c]-value(c)]),
    findall('f(days) is the sum that the clerk asks for, and more of it, and so on, again and again. ', between(1, 60, _), Ls), atomic_list_concat(Ls, Long), atom_concat(Long, 'f(3) is 4.', T4),
    statistics(cputime, C0), dv_task_examples(T4, Sig, F4), statistics(cputime, C1), D is C1 - C0, length(F4, N4), ( D < 1.5 -> In = soon ; In = D ), check('a long text with sixty mentions', N4-In, 1-soon),
    td_run('Write price(n), the price of n things: 10 for each, and from the fifth thing on 8 for each. Examples: price(4) is 40; price(6) is 56; price(0) is 0.', [repairs(0)],
           [stub('', derive, ['SIGNATURE: price(n: int) -> int', 'DEFINITION: price(n) is 10 * n.', 'FACT: price(1) is 10.', 'FACT: price(2) is 20.'])], R5),
    ( R5 = failed([F5|_], _), sub_atom(F5, 0, _, _, 'example price(6): the example says the value 56') -> G5 = said ; G5 = R5 ), check('a task with no signature: the answer\'s says which examples are the function\'s', G5, said),
    td_run('seats(n: int) -> int: the chairs for n guests, two for each and one more. The program calls seats(3) first. Example: seats(5) is 11.', [repairs(0)], [stub('', derive, ['DEFINITION: seats(n) is 2 * n + 1.', 'FACT: seats(3) is 8.', 'FACT: seats(1) is 3.'])], R6),
    ( R6 = failed([F6|_], _) -> dv_task_said('seats(n: int) -> int: two for each and one more. The program calls seats(3) first. Example: seats(5) is 11.', [], F6, S6) ; S6 = R6 ), check('a call that the task only names is not said to be its example', S6, '').

%% where the examples are the only evidence, no guess takes a definition's place
rc_only_examples :-
    section('no guess of the search where the task\'s examples are all there is'),
    retractall(reason_live_stub(_, _, _)),
    Score = 'score(n: int) -> int: 3 points for each of the first ten wins and 5 for each win after the tenth. Examples: score(2) is 6; score(10) is 30.',
    td_stub('THE RULES FOUND THESE FAULTS', derive_repair, ['DEFINITION: score(n) is 3 * n when n <= 10, and 30 + 5 * (n - 10) otherwise.', 'RANGE: n is from 0 to 1000.', 'FACT: score(1) is 3.', 'FACT: score(12) is 40.']),
    td_stub('THE CONCEPT TO DEFINE:\nscore', derive, ['DEFINITION: three for each of the first ten.', 'RANGE: n is from 0 to 1000.', 'FACT: score(1) is 3.', 'FACT: score(3) is 9.']),
    program_derive(Score, [name(t)], R1), td_gives(R1, score, [11], O1), td_rounds(R1, W1), ( member(infer(_), W1) -> I1 = infer ; I1 = asked ),
    check('a definition that does not read is asked again', O1-I1, value(35)-asked),
    retractall(reason_live_stub(_, _, _)),
    td_stub('THE RULES FOUND THESE FAULTS', derive_repair, ['DEFINITION: total(xs) is the sum of xs[i] for i from 0 to len(xs) - 1.', 'RANGE: xs is from 0 to 30.', 'RANGE: xs[i] is from -1000 to 1000.', 'FACT: total([4, 2, 9]) is 15.']),
    td_stub('THE CONCEPT TO DEFINE:\ntotal', derive, ['DEFINITION: total(xs) is the sum of xs[i] for i from 0 to len(xs) - 1.', 'RANGE: xs is from 0 to 30.', 'FACT: total([4, 2, 9]) is 15.', 'FACT: total([-3, 8]) is 5.']),
    program_derive('total(xs: list(int)) -> int: The sum of xs. xs has 0 to 30 numbers from -1000 to 1000. Examples: total([1,2]) is 3; total([]) is 0; total([5]) is 5.', [name(t)], R2),
    td_gives(R2, total, [[1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 5, 5]], O2), check('a right definition with an overflow at an edge is asked for its range, and not replaced', O2, value(20)),
    retractall(reason_live_stub(_, _, _)).

rc_rounded :-
    section('an example that is rounded, and one that a RANGE leaves out'),
    Cel = 'celsius(f: float) -> float: the Celsius temperature of f degrees Fahrenheit. Examples: celsius(212.0) is 100.0 and celsius(100.0) is 37.78.', Def = 'DEFINITION: celsius(f) is (f - 32.0) * 5.0 / 9.0.',
    td_run(Cel, [edges(false)], [stub('its value may be a rounded one: where the definition is right, give this call\'s exact value', derive_repair, [Def, 'FACT: celsius(100.0) is 37.77777777777778.']), stub('THE CONCEPT TO DEFINE:\ncelsius', derive, [Def, 'FACT: celsius(32.0) is 0.0.'])], R1),
    td_gives(R1, celsius, [100.0], O1), check('the answer\'s exact value stands for it', O1, value(37.77777777777778)),
    findall(X-V, ( member(X-V, [37.77777777777778-37.78, 37.9-37.78, 2.54-2.5, 37.78-37.78, 1.005-1.0]), dv_rounds_to(X, V) ), Rs), check('two places at least, and the nearest value of them', Rs, [37.77777777777778-37.78]),
    td_run('half(x: float) -> float: half of x. Examples: half(3) is 1.5; half(4) is 2.', [], [stub('', derive, ['DEFINITION: half(x) is x / 2.0.', 'FACT: half(4) is 2.0.'])], R3), td_rounds(R3, W3), check('2 and 2.0 are one value of a float', W3, [derive(half)]),
    td_run('fact_of(n: int) -> int: the product of the numbers from 1 to n. Examples: fact_of(5) is 120; fact_of(0) is 1; fact_of(21) raises int_overflow.', [repairs(0)],
           [stub('', derive, ['DEFINITION: fact_of(n) is the product of v for v from 1 to n.', 'RANGE: n is from 0 to 20.'])], R4),
    ( R4 = failed([F4|_], _), sub_atom(F4, 0, _, _, 'example fact_of(21): the example says the error int_overflow') -> G4 = said ; G4 = R4 ), check('a RANGE that leaves out an example of the task is too narrow', G4, said).

%% the findings of a second look at these repairs
rc_rounding_asked :-
    section('a task that asks for rounding'),
    forall(member(T-Want, ['The price in euros, rounded to 2 places.'-yes, 'Round half up to whole numbers.'-yes, 'Do not round the result.'-no, 'The sum without rounding.'-no, 'celsius(100.0) is 37.78 (rounded).'-no,
                           'The examples are rounded to 2 places.'-no, 'The number of rounds of the game, around 5.'-no, 'No row is empty. The mean is rounded half up.'-yes]),
           ( ( dv_task_rounds(T) -> G = yes ; G = no ), check(T, G, Want) )),
    Cel = 'celsius(f: float) -> float: the temperature in Celsius, rounded to 2 places after the point, half up. f from 32 to 400. Examples: celsius(100.0) is 37.78; celsius(32.0) is 0.0; celsius(50.0) is 10.0.',
    td_run(Cel, [edges(false)], [stub('', derive, ['DEFINITION: celsius(f) is (f - 32) * 5 / 9.', 'RANGE: f is from 32 to 400.', 'FACT: celsius(100.0) is 37.77777777777778.'])], R1), ( R1 = failed(_, _) -> G1 = refused ; G1 = delivered ),
    check('a definition that forgets to round is not delivered, though its fact rounds to the example', G1, refused),
    td_run('share(a: int, b: int) -> float: a of b in percent, rounded half up to 2 places; 0.0 when b is 0. Examples: share(1, 3) is 33.33; share(1, 2) is 50.0; share(1, 0) is 0.0.', [edges(false)],
           [stub('', derive, ['DEFINITION: share(a, b) is 0.0 when b == 0, and trunc(a * 100 / b * 100 + 0.5) / 100 otherwise.', 'FACT: share(1, 3) is 33.333333.'])], R2), td_gives(R2, share, [2, 3], O2),
    check('a right one is taken, though its fact is not rounded', O2, value(66.67)).

rc_part_kept :-
    section('what a corrected helper keeps of its old lines'),
    LateSig = 'SIGNATURE: late_days(days: int) -> int', LateDef = 'DEFINITION: late_days(days) is (if days > 3 then days - 3 else 0).', LF = ['FACT: late_days(5) is 2.', 'FACT: late_days(9) is 6.'],
    append([['DEFINITION: fee(days) is late_days(days) * 20.', 'RANGE: days is from 0 to 365.', 'CONCEPT: late_days', LateSig, 'REFUSES: it raises too_few when days < 4.', LateDef], LF], A1),
    td_run('fee(days: int) -> int: 20 for each day after the third. days from 0 to 365. Examples: fee(3) is 0; fee(5) is 40; fee(0) is 0.', [], [stub('THE RULES FOUND THESE FAULTS', derive_repair, ['CONCEPT: late_days', LateSig, LateDef|LF]), stub('THE CONCEPT TO DEFINE:\nfee', derive, A1)], R1),
    td_gives(R1, fee, [3], O1), check('a wrong REFUSES line that the correction leaves out does not come back', O1, value(0)),
    Sq = 'sq_sum(xs: list(int)) -> int: the sum of the squares. At most 100 elements, each from 0 to 500. Examples: sq_sum([1, 2]) is 5; sq_sum([]) is 0; sq_sum([3]) is 9.', Def = 'DEFINITION: sq_sum(xs) is the sum of sq(xs[i]) for i from 0 to len(xs) - 1.', SqD = ['CONCEPT: sq', 'SIGNATURE: sq(x: int) -> int', 'DEFINITION: sq(x) is x * x.', 'FACT: sq(3) is 9.'],
    append([[Def, 'RANGE: xs is from 0 to 100.', 'RANGE: xs[i] is from 0 to 500.'], SqD, ['FACT: sq(2) is 5.']], A2),
    forall(member(More-What, [[]-'no range', ['RANGE: xs is from 0 to 100.']-'the list\'s range alone']),
           ( append([['DEFINITION: sq(x) is x * x.', 'SIGNATURE: sq(x: int) -> int', 'FACT: sq(3) is 9.', 'FACT: sq(2) is 4.', 'CONCEPT: sq_sum', Def], More], B2),
             td_run(Sq, [], [stub('THE RULES FOUND THESE FAULTS', derive_repair, B2), stub('THE CONCEPT TO DEFINE:\nsq_sum', derive, A2)], R2), td_gives(R2, sq_sum, [[3, 4]], O2),
             atom_concat('a part with ', What, W0), atom_concat(W0, ' keeps the one for the elements', L2), check(L2, O2, value(25)) )),
    Known = [c(late, sig(late, [days-int, xs-'list(int)'], int), model, def(none, [refuses(negative, 'days < 0 or len(xs) > days')], [range(days, 0, 9), range(item(xs), 1, 5)], [], [], ''))],
    dv_part_kept(late, 'SIGNATURE: late(n: int, xs: list(int)) -> int\nDEFINITION: late(n, xs) is n.', Known, [], T3),
    check('under the part\'s own names of the parameters', T3, 'SIGNATURE: late(n: int, xs: list(int)) -> int\nDEFINITION: late(n, xs) is n.\nREFUSES: it raises negative when n < 0 or len(xs) > n.\nRANGE: n is from 0 to 9.\nRANGE: xs[i] is from 1 to 5.').

rc_example_forms :-
    section('more forms of an example, and what none of them may read'),
    Sig = sig(f, [n-int], int),
    forall(member(T-Want, ['f(1000) is 12,000, and f(50) is 600.'-[[50]-value(600)], 'f(3) is 30 (3 * 10), f(6) is 56 (40 + 16), f(0) is 0.'-[[3]-value(30), [6]-value(56), [0]-value(0)], 'f(1), f(2) are 3 and f(4) is 9.'-[[4]-value(9)],
                           'f(4) equals 40, f(6) is equal to 56.'-[[4]-value(40), [6]-value(56)], 'f(4) \x2192\ 40, f(6) \x2192\ 56.'-[[4]-value(40), [6]-value(56)], 'f(4) equals f(3) + 10, and f(5) is equal to all others.'-[],
                           '| call | gives |\n|---|---|\n| f(1) | 2 |\n| `f(3)` | 4 |\n| f(5) | 6 | 7 |'-[[1]-value(2), [3]-value(4)], 'f(x) || f(2) | 3 to all'-[],
                           '>>> f(1)\n2\n>>> f(3)\n>>> f(4)\n5\n'-[[1]-value(2), [4]-value(5)], 'The prompt:\n>>> f(1)\nis what the clerk writes.'-[]]),
           ( dv_task_examples(T, Sig, Fs), findall(As-O, member(fact(_, As, O), Fs), Got), check(T, Got, Want) )),
    dv_task_examples('fence(s: string) -> string: s between two backticks. Examples: `fence("a")` is "`a`"; fence("") is "``"; fence("b`c") is "`b`c`".', sig(fence, [s-string], string), F2), findall(As-O, member(fact(_, As, O), F2), G2),
    check('a backquote in a text is its own', G2, [[a]-value('`a`'), ['']-value('``'), ['b`c']-value('`b`c`')]),
    td_run('price(n: int) -> int: 10 for each, from the fifth on 8. n from 0 to 100. Examples: price(4) is 40 (4 * 10), price(6) is 56 (4 * 10 + 2 * 8), price(0) is 0.', [repairs(0)], [stub('', derive, ['DEFINITION: price(n) is 10 * n.', 'FACT: price(1) is 10.', 'FACT: price(2) is 20.'])], R3),
    ( R3 = failed([F3|_], _), sub_atom(F3, 0, _, _, 'example price(6): the example says the value 56') -> G3 = said ; G3 = R3 ), check('a wrong definition is held to the example after a remark', G3, said).

rc_update_ends :-
    section('a state that is a list, whose type only one end of its update shows'),
    td_run('join_spans(iv: list(list(int))) -> list(list(int)): iv has spans [from, to], sorted by from. Those that touch or overlap are joined. Examples: join_spans([[1, 3], [3, 5], [8, 9]]) is [[1, 5], [8, 9]]; join_spans([]) is []; join_spans([[1, 9], [2, 3]]) is [[1, 9]].', [edges(false)],
           [stub('', derive, ['DEFINITION: Start with i = 0, r = []. While i < len(iv), r becomes (if len(r) > 0 and iv[i][0] <= r[len(r) - 1][1] then set(r, len(r) - 1, [r[len(r) - 1][0], (if iv[i][1] > r[len(r) - 1][1] then iv[i][1] else r[len(r) - 1][1])]) else r + [iv[i]]), i becomes i + 1. join_spans(iv) is r.',
                              'RANGE: iv is from 0 to 20.'])], R), td_gives(R, join_spans, [[[0, 2], [1, 4], [5, 6], [6, 7]]], O), td_rounds(R, W),
    check('the branch that reads a pair stands before the one that adds it', O-W, value([[0, 4], [5, 7]])-[derive(join_spans)]).

rc_columns :-
    section('a range for one column of a table'),
    dv_range('rows[i][0] is from 1 to 500', [rows-'list(list(int))'], R1), check('it is read, and says nothing of the other columns', R1, range(one(item(rows)), 1, 500)),
    td_run('order_price(rows: list(list(int)), prices: list(int)) -> int: each row is [pieces, kind]: 1 to 500 pieces; kind 0, 1 or 2 is the place in prices, which has three prices from 0 to 100. Examples: order_price([[2, 1]], [5, 6, 7]) is 12; order_price([], [1, 1, 1]) is 0.', [],
           [stub('', derive, ['DEFINITION: order_price(rows, prices) is the sum of rows[i][0] * prices[rows[i][1]] for i from 0 to len(rows) - 1.', 'RANGE: rows is from 0 to 20.', 'RANGE: rows[i] is from 2 to 2.', 'RANGE: rows[i][0] is from 1 to 500.', 'RANGE: rows[i][1] is from 0 to 2.',
                              'RANGE: prices is from 3 to 3.', 'RANGE: prices[i] is from 0 to 100.'])], R2), td_gives(R2, order_price, [[[2, 1], [1, 2]], [5, 6, 7]], O2), td_rounds(R2, W2),
    check('a right answer with both columns\' ranges', O2-W2, value(19)-[derive(order_price)]).

%% functions that call each other are no helpers of one another
rc_mutual :-
    section('two concepts that call each other have their edges'),
    td_run('is_even(n: int) -> bool: true when the int n is even. Examples: is_even(4) is true; is_even(7) is false.', [repairs(0)],
           [stub('', derive, ['DEFINITION: is_even(n) is true when n == 0, and is_odd(n - 1) otherwise.', 'CONCEPT: is_odd', 'SIGNATURE: is_odd(n: int) -> bool', 'DEFINITION: is_odd(n) is false when n == 0, and is_even(n - 1) otherwise.', 'FACT: is_odd(1) is true.', 'FACT: is_odd(2) is false.'])], R1),
    ( R1 = failed([F1|_], _), sub_atom(F1, 0, _, _, 'edge is_even(-1): no outcome within') -> G1 = said ; G1 = R1 ), check('a program that never ends for -1 is not accepted', G1, said).

%% the model's definition stands where no check can speak against it (3.2.0):
%% two facts fit n + n as well as base_of(n) * n
rc_stands :-
    section('a guess does not take the place of an answer'),
    td_run('area_of(n: int) -> int: one more than n times n.', [infer(true)],
           [stub('THE CONCEPT TO DEFINE:\narea_of(n: int)', derive,
                 ['DEFINITION: area_of(n) is base_area(n) + 1.', 'FACT: area_of(0) is 1.', 'FACT: area_of(2) is 5.', 'FACT: area_of(100000000000) raises int_overflow.',
                  'CONCEPT: base_area', 'SIGNATURE: base_area(n: int) -> int', 'DEFINITION: base_area(n) is base_of(n) * n.', 'FACT: base_area(0) is 0.', 'FACT: base_area(2) is 4.',
                  'CONCEPT: base_of', 'SIGNATURE: base_of(n: int) -> int', 'DEFINITION: base_of(n) is n.', 'FACT: base_of(0) is 0.', 'FACT: base_of(7) is 7.'])], R),
    td_gives(R, area_of, [3], O), td_rounds(R, W),
    check('a helper whose own helper is still to come', O-W, value(10)-[derive(area_of), given(base_area), given(base_of)]).

%% a search ends by the processor's clock (3.2.0): one definition of this
%% answer does not read, and the search for another ran for minutes, as the
%% steps of a findall/3 are not counted on
rc_search_ends :-
    section('a search for a definition ends'),
    td_battery(Task, Lines),
    statistics(cputime, T0),
    td_run(Task, [infer(true), infer_seconds(1), repairs(0)], [stub('THE CONCEPT TO DEFINE:\nbattery_day(hours', derive, Lines)], R),
    statistics(cputime, T1), T is T1 - T0, ( T < 30 -> G = soon ; G = T ), functor(R, F, _),
    check('a search of one second takes no half minute', F-G, failed-soon).

td_battery('battery_day(hours: list(list(int)), capacity: int) -> list(int): each row of hours holds what a roof makes and what a house draws; the battery takes and gives 3000 at most in an hour, and the result is what was sold, what was bought and what is left.',
           ['SIGNATURE: battery_day(hours: list(list(int)), capacity: int) -> list(int)',
            'DEFINITION: Start with b = 0, sold = 0, bought = 0, i = 0. While i < len(hours), b becomes b + hour_charge(b, hour_net(hours, i), capacity) - hour_draw(b, hour_net(hours, i)), sold becomes sold + hour_sold(b, hour_net(hours, i), capacity), bought becomes bought + hour_bought(b, hour_net(hours, i)), i becomes i + 1. battery_day(hours, capacity) is [sold, bought, b].',
            'RANGE: hours is from 0 to 24.',
            'RANGE: capacity is from 0 to 30000.',
            'FACT: battery_day([], 5000) is [0,0,0].',
            'FACT: battery_day([[4500,500],[1700,500],[200,3900]], 5000) is [1000,700,1200].',
            'FACT: battery_day([[0,800],[1000,1000]], 4000) is [0,800,0].',
            'FACT: battery_day([[2600,100],[1900,300],[0,1500]], 3200) is [900,0,1700].',
            'FACT: battery_day([[5000,0]], 3000) is [2000,0,3000].',
            'FACT: battery_day([[0,5000]], 3000) is [0,5000,0].',
            'FACT: battery_day([[3500,0],[0,3500]], 10000) is [500,500,0].',
            'FACT: battery_day([[1000,0]], 0) is [1000,0,0].',
            'CONCEPT: hour_net',
            'SIGNATURE: hour_net(hours: list(list(int)), i: int) -> int',
            'DEFINITION: hour_net depends on the weather.',
            'FACT: hour_net([[4500,500]], 0) is 4000.',
            'FACT: hour_net([[0,800],[1000,1000]], 0) is -800.',
            'FACT: hour_net([[0,800],[1000,1000]], 1) is 0.',
            'FACT: hour_net([[2600,100],[1900,300],[0,1500]], 2) is -1500.',
            'CONCEPT: hour_charge',
            'SIGNATURE: hour_charge(b: int, net: int, capacity: int) -> int',
            'DEFINITION: hour_charge(b, net, capacity) is if net <= 0 then 0 else (if net > 3000 then (if capacity - b < 3000 then capacity - b else 3000) else (if capacity - b < net then capacity - b else net)).',
            'RANGE: b is from 0 to 30000.',
            'RANGE: capacity is from 0 to 30000.',
            'FACT: hour_charge(0, 4000, 5000) is 3000.',
            'FACT: hour_charge(0, 1200, 5000) is 1200.',
            'FACT: hour_charge(4000, 800, 4500) is 500.',
            'FACT: hour_charge(3000, 4000, 3000) is 0.',
            'FACT: hour_charge(0, -5, 100) is 0.',
            'FACT: hour_charge(0, 2000, 0) is 0.',
            'CONCEPT: hour_draw',
            'SIGNATURE: hour_draw(b: int, net: int) -> int',
            'DEFINITION: hour_draw(b, net) is if net >= 0 then 0 else (if 0 - net > 3000 then (if b < 3000 then b else 3000) else (if b < 0 - net then b else 0 - net)).',
            'RANGE: b is from 0 to 30000.',
            'FACT: hour_draw(3000, -3700) is 3000.',
            'FACT: hour_draw(4200, -1500) is 1500.',
            'FACT: hour_draw(1000, -1500) is 1000.',
            'FACT: hour_draw(0, -5) is 0.',
            'FACT: hour_draw(500, 200) is 0.',
            'CONCEPT: hour_sold',
            'SIGNATURE: hour_sold(b: int, net: int, capacity: int) -> int',
            'DEFINITION: hour_sold(b, net, capacity) is if net > 0 then net - hour_charge(b, net, capacity) else 0.',
            'RANGE: b is from 0 to 30000.',
            'RANGE: capacity is from 0 to 30000.',
            'FACT: hour_sold(0, 4000, 5000) is 1000.',
            'FACT: hour_sold(0, 1200, 5000) is 0.',
            'FACT: hour_sold(3000, 500, 3000) is 500.',
            'FACT: hour_sold(0, -5, 100) is 0.',
            'CONCEPT: hour_bought',
            'SIGNATURE: hour_bought(b: int, net: int) -> int',
            'DEFINITION: hour_bought(b, net) is if net < 0 then (0 - net) - hour_draw(b, net) else 0.',
            'RANGE: b is from 0 to 30000.',
            'FACT: hour_bought(3000, -3700) is 700.',
            'FACT: hour_bought(0, -800) is 800.',
            'FACT: hour_bought(500, -200) is 0.',
            'FACT: hour_bought(1000, -1500) is 500.',
            'FACT: hour_bought(0, 5) is 0.']).

%% `RANGE: xs[i] is from A to B.' (3.2.0)
rc_item_ranges :-
    section('a RANGE of the elements'),
    Ps = [speeds-'list(float)', rows-'list(list(int))', n-int, names-'list(string)'],
    forall(member(T-Want, ['speeds[i] is from 0.0 to 60.0.'-range(item(speeds), 0.0, 60.0), 'rows[i][j] is from -100 to 3000.'-range(item(item(rows)), -100, 3000),
                           'each element of names is from 1 to 40.'-range(item(names), 1, 40), 'get(speeds, v) is at least 0.'-range(item(speeds), 0, any),
                           'the elements of speeds are from 1 to 2.'-range(item(speeds), 1, 2), 'speeds is from 0 to 30.'-range(speeds, 0, 30),
                           'n[i] is from 1 to 2.'-'RANGE: `n[i] is from 1 to 2.\' does not name a parameter']),
           ( dv_range(T, Ps, G), check(T, G, Want) )),
    Key = 'THE CONCEPT TO DEFINE:\nshares(xs: list(int))', Def = 'DEFINITION: shares(xs) is the sum of 1000 quot xs[v] for v from 0 to len(xs) - 1.',
    Facts = ['FACT: shares([2, 5]) is 700.', 'FACT: shares([]) is 0.'],
    td_run('shares(xs: list(int)) -> int: what each of the groups gets, in all.', [], [stub(Key, derive, [Def, 'RANGE: xs[i] is from 1 to 9.'|Facts])], R1), td_rounds(R1, W1),
    check('each element is 1 to 9: no fault', W1, [derive(shares)]),
    td_run('shares(xs: list(int)) -> int: what each of the groups gets, in all.', [repairs(0)], [stub(Key, derive, [Def, 'RANGE: xs[i] is from 0 to 9.'|Facts])], R2), td_rounds(R2, W2),
    check('each element is 0 to 9: the 0 is one', W2, [derive(shares), check]).

%% definitions and facts that were read as something else (3.1.0)
misread :-
    section('no definition and no fact read as another one'),
    forall(td_program(Name, Task, Lines, F, As, Want),
           ( atomic_list_concat([Head|_], ':', Task), atomic_list_concat([H0|_], ' ->', Head), _ = H0,
             format(atom(Key), 'THE CONCEPT TO DEFINE:\n~w(', [F]),
             td_run(Task, [], [stub(Key, derive, Lines)], R),
             td_gives(R, F, As, O),
             check(Name, O, Want) )).

%% td_program(Name, Task, Answer, Function, Args, Outcome): none where the
%% answer must not be taken
td_program('the facts outside a RANGE that is too narrow refute the formula', 'triangle(n: int) -> int: the sum of 1 to n.',
           ['DEFINITION: triangle(n) is n * n.', 'RANGE: n is from 0 to 1.', 'FACT: triangle(0) is 0.', 'FACT: triangle(1) is 1.',
            'FACT: triangle(2) is 3.', 'FACT: triangle(100) is 5050.'], triangle, [1], none).
td_program('two ints of 14 digits that differ are two', 'triangle(n: int) -> int: the sum of 1 to n.',
           ['DEFINITION: triangle(n) is n * n quot 2.', 'RANGE: n is from 0 to 10000000.', 'FACT: triangle(0) is 0.',
            'FACT: triangle(10000000) is 50000005000000.'], triangle, [3], none).
td_program('a fact with one argument more', 'add(a: int, b: int) -> int: the sum.',
           ['DEFINITION: add(a, b) is a + b.', 'RANGE: a is from 0 to 9. b is from 0 to 9.', 'FACT: add(1, 2) is 3.', 'FACT: add(2, 2) is 4.', 'FACT: add(5) is 99.'],
           add, [1, 1], none).
td_program('the percent sign of a negative number', 'is_odd_number(n: int) -> bool: true for an odd n.',
           ['DEFINITION: is_odd_number(n) is n % 2 == 1.', 'FACT: is_odd_number(3) is true.', 'FACT: is_odd_number(4) is false.'], is_odd_number, [-3], value(true)).
td_program('a parameter named mod', 'add_mod(a: int, b: int, mod: int) -> int: a + b, modulo mod.',
           ['DEFINITION: add_mod(a, b, mod) is (a + b) rem mod.', 'RANGE: a is from 0 to 99. b is from 0 to 99. mod is from 1 to 99.',
            'FACT: add_mod(1, 2, 5) is 3.', 'FACT: add_mod(4, 4, 5) is 3.'], add_mod, [9, 9, 7], value(4)).
td_program('a division and a product in a range end', 'seats(rows: int, cols: int) -> int: half the rows, each of cols seats.',
           ['DEFINITION: seats(rows, cols) is the number of v from 1 to rows / 2 * cols such that true.', 'RANGE: rows is from 0 to 20. cols is from 0 to 20.',
            'FACT: seats(2, 1) is 1.', 'FACT: seats(0, 5) is 0.'], seats, [4, 3], value(6)).
td_program('a division and a mod in a range end', 'half_mod(n: int) -> int: half of n, modulo 3.',
           ['DEFINITION: half_mod(n) is the number of v from 1 to n / 2 mod 3 such that true.', 'RANGE: n is from 0 to 20.',
            'FACT: half_mod(2) is 1.', 'FACT: half_mod(4) is 2.'], half_mod, [10], value(2)).
td_program('and a percent sign there', 'half_mod(n: int) -> int: half of n, modulo 3.',
           ['DEFINITION: half_mod(n) is the number of v from 1 to n / 2 % 3 such that true.', 'RANGE: n is from 0 to 20.',
            'FACT: half_mod(2) is 1.', 'FACT: half_mod(4) is 2.'], half_mod, [10], value(2)).
td_program('two spaces in the text of a fact', 'words(s: string) -> int: how many words s has; two words have one space or more between them.',
           ['DEFINITION: words(s) is 1 + (the number of v from 0 to len(s) - 1 such that char(s, v) == \' \').', 'FACT: words("a b") is 2.', 'FACT: words("a  b") is 2.'],
           words, [S], none) :- string_codes(S, "a b").
td_program('two spaces in the text of a definition', 'gap_after(s: string) -> string: s, and two spaces after it.',
           ['DEFINITION: gap_after(s) is  s + \'  \'.', 'FACT: gap_after("a") is "a  ".', 'FACT: gap_after("it\'s") is "it\'s  ".'],
           gap_after, [S], value(V)) :- string_codes(S, "b"), string_codes(V, "b  ").
td_program('an if in the condition of a for every', 'alternates(xs: list(int)) -> bool: true when the numbers of xs are above 0 and below 0 in turn, the first one above.',
           ['DEFINITION: alternates(xs) is true when if v rem 2 == 0 then xs[v] > 0 else xs[v] < 0 for every v from 0 to len(xs) - 1.',
            'FACT: alternates([1, -1, 2]) is true.', 'FACT: alternates([1, 1]) is false.'], alternates, [[3, -4]], value(true)).
td_program('a state given two new values in one branch', 'capped_sum(xs: list(int)) -> int: the sum of the positive numbers of xs, 100 at most.',
           ['DEFINITION: Start with i = 0, total = 0. While i < len(xs), if xs[i] > 0 then total becomes total + xs[i], total becomes (if total > 100 then 100 else total), i becomes i + 1 else i becomes i + 1. capped_sum(xs) is total.',
            'FACT: capped_sum([]) is 0.', 'FACT: capped_sum([1, 2, 3]) is 6.', 'FACT: capped_sum([5, -5]) is 5.'], capped_sum, [[60, 60]], none).
td_program('a state given two new values with no if', 'top_nine(xs: list(int)) -> int: the sum of xs, 9 at most.',
           ['DEFINITION: Start with i = 0, t = 0. While i < len(xs), t becomes t + xs[i], t becomes (if t > 9 then 9 else t), i becomes i + 1. top_nine(xs) is t.',
            'FACT: top_nine([]) is 0.', 'FACT: top_nine([1, 2, 3]) is 6.'], top_nine, [[6, 6]], none).
td_program('the language\'s own else if', 'grade(n: int) -> int: 1 from 90 up, 2 from 50 up, else 3.',
           ['DEFINITION: grade(n) is if n >= 90 then 1 else if n >= 50 then 2 else 3.', 'RANGE: n is from 0 to 100.',
            'FACT: grade(95) is 1.', 'FACT: grade(60) is 2.', 'FACT: grade(10) is 3.'], grade, [50], value(2)).
td_program('Python\'s conditional still reads', 'positive_one(n: int) -> int: 1 for a positive n, else 0.',
           ['DEFINITION: positive_one(n) is 1 if n > 0 else 0.', 'FACT: positive_one(5) is 1.', 'FACT: positive_one(0) is 0.'], positive_one, [-2], value(0)).
td_program('another language\'s not before a chain of ors', 'other_one(n: int) -> bool: true when n is neither 1 nor 2.',
           ['DEFINITION: other_one(n) is ! n == 1 or 2.', 'FACT: other_one(0) is true.', 'FACT: other_one(3) is true.'], other_one, [1], none).
td_program('another language\'s or in a chain', 'one_two(n: int) -> bool: true when n is 1 or 2.',
           ['DEFINITION: one_two(n) is n == 1 || 2.', 'FACT: one_two(1) is true.', 'FACT: one_two(3) is false.'], one_two, [2], value(true)).
td_program('a quoted number is no length of an int', 'square(n: int) -> int: n times n.',
           ['DEFINITION: square(n) is n * n.', 'RANGE: n is from "0" to "100".', 'FACT: square(1) is 1.', 'FACT: square(3) is 9.'], square, [2], none).
td_program('a not before a chain of ors', 'other(n: int) -> bool: true when n is neither 1 nor 2.',
           ['DEFINITION: other(n) is not n == 1 or 2.', 'FACT: other(0) is true.', 'FACT: other(3) is true.'], other, [1], none).
td_program('the character at an index beside a string', 'vowel_at(s: string, i: int) -> bool: true when the character at i is a, e or U.',
           ['DEFINITION: vowel_at(s, i) is char(s, i) is \'a\' or \'e\' or \'U\'.', 'FACT: vowel_at("abc", 0) is true.', 'FACT: vowel_at("abc", 1) is false.',
            'FACT: vowel_at("abc", 5) raises index_error.'], vowel_at, ["xU", 1], value(true)).
td_program('a list literal with commas as a RANGE end', 'size(xs: list(int)) -> int: how many numbers xs has.',
           ['DEFINITION: size(xs) is len(xs).', 'RANGE: xs is from [] to [1, 2, 3].', 'FACT: size([]) is 0.', 'FACT: size([4, 5]) is 2.'], size, [[7, 8, 9]], value(3)).

%% facts at the ends of the 64 bits: each of these ended the whole run with
%% int_overflow (3.1.0), the program made and right
far_facts :-
    section('facts near 2^63'),
    forall(member(Name-[Task, Lines, As, Want],
                  ['the least int as the value of a case'-['not_above(n: int) -> int: n below 0, else 0.',
                      ['DEFINITION: not_above(n) is n when n < 0, and 0 otherwise.', 'FACT: not_above(-9223372036854775808) is -9223372036854775808.', 'FACT: not_above(5) is 0.'],
                      [-3], value(-3)],
                   'and written in the definition'-['floor_of(n: int) -> int: the least int for a number below 0, else n.',
                      ['DEFINITION: floor_of(n) is -9223372036854775808 when n < 0, and n otherwise.', 'FACT: floor_of(-3) is -9223372036854775808.', 'FACT: floor_of(5) is 5.'],
                      [7], value(7)],
                   'the least int as an input'-['is_low(n: int) -> bool: true below -5.',
                      ['DEFINITION: is_low(n) is n < -5.', 'FACT: is_low(-9223372036854775808) is true.', 'FACT: is_low(5) is false.'],
                      [-6], value(true)],
                   'a list from a small number to the greatest int'-['first_of(xs: list(int)) -> int: the first number of xs, 0 for none.',
                      ['DEFINITION: first_of(xs) is 0 when len(xs) == 0, and xs[0] otherwise.', 'FACT: first_of([]) is 0.', 'FACT: first_of([9223372036854775807, 1]) is 9223372036854775807.', 'FACT: first_of([-9223372036854775808, 9223372036854775807, 3]) is -9223372036854775808.'],
                      [[4, 5]], value(4)]]),
           ( atomic_list_concat([Head|_], '(', Task), format(atom(Key), 'THE CONCEPT TO DEFINE:\n~w(', [Head]),
             td_run(Task, [probes(4)], [stub(Key, derive, Lines)], R),
             td_gives(R, Head, As, O),
             check(Name, O, Want) )),
    %% two floats of two signs, whose difference passes the greatest float
    %% (3.1.0: the run ended with float_overflow, where a fact is asked again
    %% and where the probe is answered)
    Facts = ['FACT: again(1.7e308, 1) is 1.7e308.', 'FACT: again(2.5, 2) is 2.5.'], Right = ['DEFINITION: again(x, n) is x.'|Facts],
    td_run('again(x: float, n: int) -> float: x again.', [repairs(1)],
           [stub('THE CONCEPT TO DEFINE:\nagain(', derive, ['DEFINITION: again(x, n) is 0.0 - x.'|Facts]), stub('again(', derive_repair, Right)], R1),
    td_gives(R1, again, [2.5, 3], O1), check('a fact that the definition gives with the other sign', O1, value(2.5)),
    findall(L, ( member(X, ['1.7e+308', '2.5']), member(N, [10, 15, 20, 30]), ( X == '2.5' -> Y = X ; atom_concat('-', X, Y) ), format(atom(L), 'FACT: again(~w, ~w) is ~w.', [X, N, Y]) ), Says),
    td_run('again(x: float, n: int) -> float: x again.', [probes(1), repairs(0)],
           [stub('THE CONCEPT TO DEFINE:\nagain(', derive, Right), stub('THE QUESTION:', derive_probe, Says)], R2),
    ( R2 = raised(E2) -> W2 = E2 ; td_rounds(R2, Ws2), ( memberchk(located(again), Ws2) -> W2 = located ; W2 = Ws2 ) ),
    check('an outcome that the probe is told with the other sign', W2, located).

%% ---- the examples of the prompts ------------------------------------------------------
%%
%% A small model copies them. Each example definition is taken from the
%% prompt's own text, read, and run with its facts and its edges.
prompt_examples :-
    section('the examples of the prompts read and run'),
    derive_prompt(P), atomic_list_concat(Ls, '\n', P),
    td_example_blocks(Ls, Blocks),
    findall(F, member(block(F, _, _), Blocks), Fs),
    check('the example answers of the first prompt', Fs, [score, first_after_swaps, trailing_zeros, power_of_two, grow]),
    forall(member(block(F, Sig, Lines), Blocks), td_example_runs(F, Sig, Lines)),
    derive_focus_prompt(FP), derive_local_definition_system(LS),
    forall(td_inline(F, Sig, Which, Lines),
           ( memberchk(Which-Text, [first-P, focus-FP, line-LS]),
             (   td_inline_line(F, Text, Def)
             ->  format(atom(D), 'DEFINITION: ~w', [Def]), td_example_runs(F, Sig, [D|Lines])
             ;   check(F, 'not in the prompt', 'an example of the prompt')
             ) )),
    forall(( member(Which-Text, [first-P, focus-FP, line-LS]), member(Bad, ['[starting from', '[such that']) ),
           ( ( sub_atom(Text, _, _, _, Bad) -> Got = there ; Got = none ),
             format(atom(L), 'the ~w prompt teaches no form the reader refuses: ~w', [Which, Bad]), check(L, Got, none) )).

td_example_runs(F, Sig, Lines) :-
    format(atom(Task), '~w: the prompt\'s example.', [Sig]),
    format(atom(Key), 'THE CONCEPT TO DEFINE:\n~w(', [F]),
    td_run(Task, [], [stub(Key, derive, Lines)], R),
    (   R = planned(_, _, _) -> Got = planned
    ;   R = failed(_, [round(_, [X|_])|_]) -> Got = X
    ;   R = failed(_, [_, round(_, [X|_])|_]) -> Got = X
    ;   Got = R
    ),
    check(F, Got, planned).

%% the blocks SIGNATURE, DEFINITION, RANGE, FACT of the prompt's lines
td_example_blocks([], []).
td_example_blocks([L|Ls], Bs) :-
    (   atom_concat('SIGNATURE: ', Sig, L), \+ sub_atom(Sig, 0, _, _, 'name(')
    ->  atomic_list_concat([F|_], '(', Sig),
        td_block_lines(Ls, Lines, Rest),
        Bs = [block(F, Sig, Lines)|Bs1], td_example_blocks(Rest, Bs1)
    ;   td_example_blocks(Ls, Bs)
    ).
td_block_lines([L|Ls], [L|Bs], Rest) :-
    member(T, ['DEFINITION: ', 'RANGE: ', 'FACT: ', 'REFUSES: ']), sub_atom(L, 0, _, _, T), !,
    td_block_lines(Ls, Bs, Rest).
td_block_lines(Ls, [], Ls).

td_inline(parcel_fee, 'parcel_fee(w: int) -> int', first,
          ['RANGE: w is from 0 to 1000.', 'FACT: parcel_fee(10) is 4.', 'FACT: parcel_fee(50) is 9.', 'FACT: parcel_fee(51) is 20.']).
td_inline(count_marks, 'count_marks(s: string) -> int', first,
          ['RANGE: s is from 0 to 1000.', 'FACT: count_marks("") is 0.', 'FACT: count_marks("a,b;c.") is 2.']).
td_inline(in_order, 'in_order(xs: list(int)) -> bool', first,
          ['RANGE: xs is from 0 to 50.', 'FACT: in_order([]) is true.', 'FACT: in_order([1, 1, 4]) is true.', 'FACT: in_order([1, 4, 3]) is false.']).
td_inline(dot, 'dot(a: list(int), b: list(int)) -> int', first,
          ['REFUSES: it raises other_length when len(a) != len(b).', 'RANGE: a is from 0 to 50. b is from 0 to 50.',
           'FACT: dot([], []) is 0.', 'FACT: dot([1, 2], [3, 4]) is 11.', 'FACT: dot([1], []) raises other_length.']).
td_inline(every_second, 'every_second(xs: list(int)) -> list(int)', first,
          ['RANGE: xs is from 0 to 50.', 'FACT: every_second([]) is [].', 'FACT: every_second([5, 6, 7]) is [5, 7].', 'FACT: every_second([5, 6]) is [5].']).
td_inline(number_row, 'number_row(n: int) -> string', first,
          ['RANGE: n is from 0 to 100.', 'FACT: number_row(0) is "".', 'FACT: number_row(3) is "1; 2; 3; ".']).
td_inline(longest_run, 'longest_run(xs: list(int)) -> int', first,
          ['RANGE: xs is from 0 to 50.', 'FACT: longest_run([]) is 0.', 'FACT: longest_run([5]) is 1.', 'FACT: longest_run([2, 2, 7, 7, 7, 2]) is 3.', 'FACT: longest_run([1, 2, 3]) is 1.']).
td_inline(without_zeros, 'without_zeros(xs: list(int)) -> list(int)', first,
          ['RANGE: xs is from 0 to 50.', 'FACT: without_zeros([0, 1, 0, 2]) is [1, 2].', 'FACT: without_zeros([0]) is [].']).
td_inline(keep, 'keep(xs: list(int)) -> list(int)', focus, ['RANGE: xs is from 0 to 50.', 'FACT: keep([0, 1, 0, 2]) is [1, 2].', 'FACT: keep([0]) is [].']).
td_inline(count_marks, 'count_marks(s: string) -> int', focus, ['RANGE: s is from 0 to 1000.', 'FACT: count_marks("") is 0.', 'FACT: count_marks("a,b;c.") is 2.']).
td_inline(keep, 'keep(xs: list(int)) -> list(int)', line, ['RANGE: xs is from 0 to 50.', 'FACT: keep([0, 1, 0, 2]) is [1, 2].', 'FACT: keep([0]) is [].']).
td_inline(count_marks, 'count_marks(s: string) -> int', line, ['RANGE: s is from 0 to 1000.', 'FACT: count_marks("") is 0.', 'FACT: count_marks("a,b;c.") is 2.']).

%% the text from `name(' to the line's end, or to the next example's words
td_inline_line(F, Text, Def) :-
    atomic_list_concat(Ls, '\n', Text),
    format(atom(Start), '~w(', [F]),
    member(L, Ls), sub_atom(L, B, _, _, Start), sub_atom(L, B, _, 0, D0), sub_atom(D0, _, _, _, ') is '), !,
    (   sub_atom(D0, E, _, _, ' Count example: ') -> sub_atom(D0, 0, E, _, Def) ; Def = D0 ).

%% A RANGE line copied from a prompt as it stands: a function that takes a
%% few steps for each character of its string is planned with it, whether its
%% definition is the model's or one that the search found. Each in a program
%% of its own with a time limit (3.1.0: the edge check ran them on a string of
%% a million characters, a count for many minutes, and refused all three).
rc_prompt_range :-
    section('the length that the prompts give a string'),
    derive_prompt(P), derive_focus_prompt(FP),
    forall(member(Which-Text, [first-P, focus-FP]),
           ( ( rc_string_range(Text, Range) -> true ; Range = none ),
             ( td_inline_line(count_marks, Text, Def) -> atom_concat('DEFINITION: ', Def, D) ; D = none ),
             rc_derived_apart('count_marks(s: string) -> int', 'infer(false)', [D, Range, 'FACT: count_marks("") is 0.', 'FACT: count_marks("a,b;c.") is 2.'], G1),
             format(atom(L1), 'the ~w prompt\'s count with the ~w prompt\'s ~w', [Which, Which, Range]), check(L1, G1, '[derive(count_marks)]'),
             Which == first
           ->  rc_derived_apart('stutter(s: string) -> string', 'infer(true)',
                                ['DEFINITION: stutter(s) is s with each character two times.', Range, 'FACT: stutter("abc") is "aabbcc".', 'FACT: stutter("") is "".', 'FACT: stutter("x") is "xx".', 'FACT: stutter("ab") is "aabb".'], G2),
               check('a text that the search builds one character at a time', G2, '[derive(stutter),infer(stutter)]')
           ;   true )).

%% the longest `RANGE: s is from 0 to N.' of a prompt's text
rc_string_range(Text, Range) :-
    findall(N, ( sub_atom(Text, B, L, _, 'RANGE: s is from 0 to '), B1 is B + L, sub_atom(Text, B1, 12, _, T0), rc_lead_int(T0, N) ), Ns),
    max_list(Ns, Most), format(atom(Range), 'RANGE: s is from 0 to ~d.', [Most]).

rc_lead_int(T, N) :- atom_codes(T, Cs), append(Ds, [0'.|_], Cs), !, number_codes(N, Ds).

%% The rounds of a derive in a child process, or what it says; `no end' after 40 s.
rc_derived_apart(Sig, Infer, Lines, G) :-
    scratch(Dir), atom_concat(Dir, '/one.pl', F),
    atomic_list_concat(Lines, '\n', Reply), format(atom(Task), '~w: an example.', [Sig]),
    format(atom(Stub), 'main :- assertz(reason_live_stub(\'THE CONCEPT TO DEFINE\', derive, ~q)),', [Reply]),
    format(atom(Ask), '    program_derive(~q, [name(t), probes(0), repairs(0), ~w], R),', [Task, Infer]),
    fixture(F, [':- use_module(\'coding/plan/derive.pl\').', ':- use_module(library(reasoning/reason)).', Stub, Ask,
                '    ( R = planned(_, _, L) -> findall(W, member(round(W, _), L), Ws) ; R = failed(Ws, _) ), format("~q", [Ws]).']),
    format(atom(Args), '-s ~w 2>&1', [F]), cocolog_run(Args, Text, Exit, 40000),
    ( Exit == 0 -> G = Text ; Exit == 124 -> G = 'no end' ; G = Exit-Text ),
    atom_concat('rm -rf -- ', Dir, Rm), shell(Rm, _, _).

rc_said_faults :-
    section('what method B says of a fault, and of a state with a parameter\'s name'),
    td_run('twice_more(n: int) -> int: n doubled, plus one.', [],
           [stub('THE CONCEPT TO DEFINE', derive, ['DEFINITION: twice_more(n) is Start with n = n * 2, k = n + 1. While n < 0, n becomes n + 1. twice_more(n) is k.', 'RANGE: n is from -1000 to 1000.', 'FACT: twice_more(3) is 7.', 'FACT: twice_more(-5) is -9.'])], R0),
    td_gives(R0, twice_more, [4], O0), check('the start of n reads the parameter, and the start after it the state', O0, value(9)),
    derive_prompt(P0), ( sub_atom(P0, _, _, _, 'its start can read the parameter, and the starts after it read the state') -> G0 = said ; G0 = not_said ),
    check('the prompt says so', G0, said),
    td_run('f(n: int) -> int: half of n when n is positive, else n.', [repairs(0)],
           [stub('THE CONCEPT TO DEFINE', derive, ['DEFINITION: f(n) is n / 2 when n > 0, and n otherwise.', 'FACT: f(4) is 2.', 'FACT: f(-1) is -1.'])], R1),
    ( R1 = failed([F1], _) -> true ; F1 = R1 ),
    check('the formula at fault, and no place in a text that the rules made', F1,
          'f: formula (value): `n / 2\' is a float where an int is wanted [failing subformula: `n / 2`]'),
    %% a refusal that the answer forgot: the question asks for it, and not for another formula
    td_run('double_it(n: int) -> int: twice n; a negative n raises negative_input.', [],
           [stub('THE CONCEPT TO DEFINE', derive, ['DEFINITION: double_it(n) is n * 2.', 'RANGE: n is from -1000 to 1000.', 'FACT: double_it(-1) raises negative_input.', 'FACT: double_it(3) is 6.']),
            stub('no refusal of these sheets raises negative_input', derive_repair, ['DEFINITION: double_it(n) is n * 2.', 'REFUSES: it raises negative_input when n < 0.', 'RANGE: n is from -1000 to 1000.', 'FACT: double_it(-1) raises negative_input.', 'FACT: double_it(3) is 6.'])], R2),
    td_gives(R2, double_it, [-1], O2), check('the missing refusal is asked for by its name, and given', O2, raised(negative_input)),
    ( ( R2 = planned(_, _, L2) ; R2 = failed(_, L2) ), memberchk(round(check, Fs2), L2), Fs2 \== [] -> true ; Fs2 = [none] ),
    dv_failing_subformulas(Fs2, Ss2), check('the right formula is not one of the parts to correct', Ss2, []),
    dv_fault_remedies_text(Fs2, T2), ( sub_atom(T2, _, _, _, 'REFUSES: it raises NAME when CONDITION.') -> G2 = shown ; G2 = T2 ),
    check('and the form of a refusal line is shown', G2, shown).

td_bonsai_parses(Line, Sig, Kind) :-
    answer(( dv_definition(Line, Sig, Comp, _, []),
             Comp = json(Pairs),
             memberchk(kind-CompKind, Pairs),
             ( Kind == code -> CompKind = formula, memberchk(value-V, Pairs),
                   plan_formula(V, ok(_)), sub_atom(V, _, _, _, code)
             ; Kind == nested_if -> CompKind = iterate,
                   memberchk(update-Us, Pairs),
                   member(json(UPairs), Us),
                   memberchk(value-UV, UPairs),
                   sub_atom(UV, _, _, _, 'if')
             )
           ), parsed, Got),
    check('Bonsai variant reads', Got, parsed).

td_form_refused('g(n) is n * n.', sig(f, [n-int], int), 'it must begin with `f(n) is \'').
td_form_refused('f(n) is n // 2.', sig(f, [n-int], int), 'the formula `n // 2\' does not read').
%% with no `else' and more than two updates nobody can say which of them the condition guards
td_form_refused('Start with x = 0, y = 1, k = 0. While k < n, if k > 2, x becomes y, y becomes x, k becomes k + 1. b(n) is x.', sig(b, [n-int], int),
                'does not say which updates its condition guards').
%% nor which of two updates after the one of the `else' it guards
td_form_refused('Start with a = 0, b = 0, c = 0, i = 0. While i < len(xs), if xs[i] > 0, a becomes a + 1, else b becomes b + 1, c becomes i, i becomes i + 1. p(xs) is a.', sig(p, [xs-'list(int)'], int),
                'does not say which updates its condition guards').
%% two new values of one state in one step
td_form_refused('Start with i = 0, t = 0. While i < n, t becomes t + i, t becomes 2 * t, i becomes i + 1. w(n) is t.', sig(w, [n-int], int),
                'the state `t\' gets two new values in one step').
td_form_refused('Start with i = 0, t = 0. While i < n, if i > 2 then t becomes t + i, t becomes 2 * t, i becomes i + 1 else i becomes i + 1. w(n) is t.', sig(w, [n-int], int),
                'or gives a state two new values').
td_form_refused('f(n) is the greatest of k for k from 1 to n.', sig(f, [n-int], int), 'is in none of the forms').
td_form_refused('f(n) is 0 when n < 2, and the number of v from 2 to n such that v // 2 otherwise.', sig(f, [n-int], int),
                'the formula `v // 2\' does not read').
td_form_refused('Start with m = n. f(n) is m.', sig(f, [n-int], int), 'an iteration is three sentences').
td_form_refused('Start with m = n and k = 0. While m > 0, m becomes m - 1. f(n) is m.', sig(f, [n-int], int), 'does not read').
td_form_refused('Start with T = [], i = 0. While i < n, T becomes T + [i], i becomes i + 1. f(n) is i.', sig(f, [n-int], int),
                '`T = []\' is not `x = E\', a state x').
td_form_refused('Start with t = [], i = 0. While i < n, t becomes t + [i], I becomes i + 1. f(n) is i.', sig(f, [n-int], int),
                '`I becomes i + 1\' is not `x becomes E\'').
td_form_refused('Start with t = [], i = 0. Until i == n, t becomes t + [i]. f(n) is i.', sig(f, [n-int], int),
                'the second sentence must be `While C').

%% ---- answers that do not read ------------------------------------------------------

answers :-
    section('answers that do not read'),
    W = w(f, 1, root(sig(f, [n-int], int))),
    forall(td_answer(Lines, Part),
           ( atomic_list_concat(Lines, '\n', Reply),
             dv_read(Reply, W, [], _, Fs),
             atomic_list_concat(Fs, ' | ', FT),
             (   sub_atom(FT, _, _, _, Part) -> Got = said ; Got = FT ),
             format(atom(L), 'says: ~w', [Part]),
             check(L, Got, said) )),
    atomic_list_concat(['Here is the answer.', '- DEFINITION: f(n) is', '  n + 1.',
                        '* FACT: f(1) is 2.', 'fact: f(-1) is 0.'], '\n', R1),
    dv_read(R1, W, [], C1, F1),
    check('a bullet, a line that goes on, a tag in small letters', F1, []),
    C1 = c(_, _, _, def(Comp1, _, _, Facts1, _, _)),
    check('and what they say', Comp1-Facts1,
          json([kind-formula, value-'n + 1'])-[fact(f, [1], value(2)), fact(f, [-1], value(0))]),
    atomic_list_concat(['SIGNATURE: g(n: int) -> int', 'DEFINITION: g(n) is n.', 'FACT: g(1) is 1.', 'FACT: g(2) is 2.'], '\n', R2),
    dv_read(R2, w(h, 1, used(sig(f, [n-int], int), 'f(n) is h(n).')), [], _, F2),
    check('a helper answered under another name', F2, ['SIGNATURE: the concept is h, not g']),
    atomic_list_concat(['SIGNATURE: h(a: int, b: int) -> int', 'DEFINITION: h(a, b) is a.', 'FACT: h(1, 2) is 1.', 'FACT: h(2, 1) is 2.'], '\n', R3),
    dv_read(R3, w(h, 1, used(sig(f, [n-int], int), 'f(n) is h(n).')), [], _, F3),
    check('a helper with another number of inputs than its use', F3, ['SIGNATURE: h takes 1 input(s) where it is used, not 2']),
    %% a reply in a code fence (3.1.0: each fence line was read twice, and dv_read/5 failed)
    atomic_list_concat(['```', 'DEFINITION: f(n) is n * 2.', 'RANGE: n is from 0 to 10.', 'FACT: f(1) is 2.', 'FACT: f(5) is 10.', '```'], '\n', R4),
    ( dv_read(R4, W, [], c(_, _, _, def(Comp4, _, _, Facts4, _, _)), F4) -> Got4 = F4-Comp4-Facts4 ; Got4 = failed ),
    check('a reply in a code fence reads as it does without', Got4,
          []-json([kind-formula, value-'n * 2'])-[fact(f, [1], value(2)), fact(f, [5], value(10))]),
    %% a fact outside the RANGE is for the check to judge (3.1.0: each was dropped with no word)
    atomic_list_concat(['DEFINITION: f(n) is n * 2.', 'RANGE: n is from 0 to 10.', 'FACT: f(1) is 2.', 'FACT: f(100) is 200.',
                        'FACT: f(9223372036854775807) raises int_overflow.', 'FACT: f(5) is 10.'], '\n', R5),
    ( dv_read(R5, W, [], c(_, _, _, def(_, _, _, Facts5, _, _)), F5) -> Got5 = F5-Facts5 ; Got5 = failed ),
    check('a fact outside the RANGE is kept, an invented overflow there is not', Got5,
          []-[fact(f, [1], value(2)), fact(f, [100], value(200)), fact(f, [5], value(10))]).

td_answer(['FACT: f(1) is 2.'], 'the answer has no DEFINITION: line').
td_answer(['DEFINITION: f(n) is n.', 'DEFINITION: f(n) is n + 1.', 'FACT: f(1) is 1.', 'FACT: f(2) is 2.'], 'more than one DEFINITION').
td_answer(['DEFINITION: f(n) is n.', 'FACT: f(1) is 1.'], 'give two facts at least of f').
td_answer(['DEFINITION: f(n) is n.', 'FACT: f(a) is 1.', 'FACT: f(2) is 2.'], 'the arguments are JSON values').
td_answer(['DEFINITION: f(n) is n.', 'FACT: f(1) gives 1.', 'FACT: f(2) is 2.'], 'is VALUE\' (a JSON value) or `raises NAME\'').
td_answer(['DEFINITION: f(n) is n.', 'RANGE: m is from 1 to 2.', 'FACT: f(1) is 1.', 'FACT: f(2) is 2.'], 'does not name a parameter').
td_answer(['DEFINITION: f(n) is n.', 'RANGE: n is from 1 to many.', 'FACT: f(1) is 1.', 'FACT: f(2) is 2.'], 'with two numbers').
td_answer(['DEFINITION: f(n) is n.', 'REFUSES: it stops when n < 0.', 'FACT: f(1) is 1.', 'FACT: f(2) is 2.'], 'is not `it raises NAME when CONDITION.\'').

%% ---- a concept the reasoning finds ---------------------------------------------------

found :-
    section('a concept the reasoning finds'),
    retractall(reason_live_stub(_, _, _)),
    td_stub('THE CONCEPT TO DEFINE:\nis_prime(n: int)', derive,
            ['DEFINITION: is_prime(n) is n is greater than 1 and count_divisors(n) == 2.',
             'RANGE: n is from -10000 to 10000.',
             'FACT: is_prime(1) is false.', 'FACT: is_prime(2) is true.',
             'FACT: is_prime(9) is false.', 'FACT: is_prime(7919) is true.']),
    td_stub('THE CONCEPT TO DEFINE:\ncount_divisors, a concept', derive,
            ['SIGNATURE: count_divisors(n: int) -> int',
             'DEFINITION: count_divisors(n) is the number of d from 1 to n such that n rem d is 0.',
             'RANGE: n is from -10000 to 10000.',
             'FACT: count_divisors(1) is 1.', 'FACT: count_divisors(12) is 6.', 'FACT: count_divisors(0) is 0.']),
    plan_task(is_prime, _, Text, _),
    reason_live_stats_reset,
    program_derive(Text, [name(is_prime), probes(0), infer(false)], R),
    (   R = planned(P, Sheets, Log)
    ->  check('the questions: the task\'s concept, then the one its definition calls', Log,
              [round(derive(is_prime), []), round(derive(count_divisors), [])]),
        findall(F, member(sheet(F, _, _, _, _, _, _), Sheets), Fs),
        check('the sheets, the task\'s first', Fs, [is_prime, count_divisors]),
        reason_live_stats(St), memberchk(calls-NC, St),
        check('two questions, two calls', NC, 2),
        plan_task_check(P, is_prime, W),
        check('the program gives every case of the task', W, [])
    ;   check('is_prime derived', R, planned)
    ),
    %% the question about the helper says where it is used, and what is known
    td_question(count_divisors, Q),
    check('the helper\'s question says the definition that uses it',
          Q, yes).

%% A case's value that is a count (2.21.0): 2.20.1's live definition of
%% count_primes, which the formula language did not read.
cases_found :-
    section('a case whose value is a count'),
    retractall(reason_live_stub(_, _, _)),
    td_stub('THE CONCEPT TO DEFINE:\ncount_primes(n: int)', derive,
            ['DEFINITION: count_primes(n) is 0 when n is less than 3, and the number of v from 2 to n - 1 such that is_prime(v) otherwise.',
             'RANGE: n is from -1000 to 1000.',
             'FACT: count_primes(10) is 4.', 'FACT: count_primes(2) is 0.', 'FACT: count_primes(3) is 1.',
             'FACT: count_primes(0) is 0.', 'FACT: count_primes(-5) is 0.', 'FACT: count_primes(100) is 25.',
             'CONCEPT: is_prime',
             'SIGNATURE: is_prime(n: int) -> bool',
             'DEFINITION: is_prime(n) is false when n < 2, and true when n rem d != 0 for every d from 2 to n - 1 otherwise.',
             'RANGE: n is from -1000 to 1000.',
             'FACT: is_prime(2) is true.', 'FACT: is_prime(9) is false.', 'FACT: is_prime(1) is false.', 'FACT: is_prime(97) is true.']),
    plan_task(count_primes, _, Text, _),
    reason_live_stats_reset,
    program_derive(Text, [name(count_primes), probes(0), infer(false)], R),
    (   R = planned(P, Sheets, _)
    ->  findall(F-K, ( member(sheet(F, _, _, _, C, _, _), Sheets), functor(C, K, _) ), FKs),
        check('the two sheets, each of the kind cases', FKs, [count_primes-cases, is_prime-cases]),
        reason_live_stats(St), memberchk(calls-NC, St),
        check('one question, one call', NC, 1),
        plan_task_check(P, count_primes, W),
        check('the program gives every case of the task', W, [])
    ;   check('count_primes derived', R, planned)
    ).

%% The question the stub for a concept was asked (the log of the last run
%% is not kept: the question is made again).
td_question(count_divisors, yes) :-
    dv_question('t', [c(is_prime, sig(is_prime, [n-int], bool), '', def(json([]), [], [], [], [count_divisors/1], 'is_prime(n) is n > 1 and count_divisors(n) == 2.'))],
                w(count_divisors, 1, used(sig(is_prime, [n-int], bool), 'is_prime(n) is n > 1 and count_divisors(n) == 2.')),
                none, [], U),
    sub_atom(U, _, _, _, 'THE CONCEPT TO DEFINE:\ncount_divisors, a concept of 1 input(s), as this definition uses it:\n  is_prime(n: int) -> bool\n  DEFINITION: is_prime(n) is n > 1 and count_divisors(n) == 2.\nGive its SIGNATURE line first, then all its other lines.'),
    sub_atom(U, _, _, _, 'KNOWN CONCEPTS:\nis_prime(n: int) -> bool\n  DEFINITION: is_prime(n) is n > 1 and count_divisors(n) == 2.'), !.
td_question(_, no).

%% ---- an iteration, and a refusal ---------------------------------------------------

iteration :-
    section('an iteration with a refusal'),
    retractall(reason_live_stub(_, _, _)),
    td_stub('THE CONCEPT TO DEFINE:\ncollatz_steps(n: int)', derive,
            ['DEFINITION: Start with m = n, steps = 0. While m != 1, m becomes (if m rem 2 == 0 then m quot 2 else 3 * m + 1), steps becomes steps + 1. collatz_steps(n) is steps.',
             'REFUSES: it raises not_positive when n < 1.',
             'RANGE: n is from -1000 to 100000.',
             'FACT: collatz_steps(1) is 0.', 'FACT: collatz_steps(6) is 8.',
             'FACT: collatz_steps(0) raises not_positive.', 'FACT: collatz_steps(-5) raises not_positive.']),
    plan_task(collatz_steps, _, Text, _),
    program_derive(Text, [name(collatz), probes(0), infer(false)], R),
    (   R = planned(P, [S], Log)
    ->  check('one question', Log, [round(derive(collatz_steps), [])]),
        S = sheet(_, _, _, Rq, Comp, _, _),
        functor(Comp, K, _),
        findall(X, member(require(_, X), Rq), Xs),
        check('the template the sentence chose, and the refusal', K-Xs, iterate-[not_positive]),
        plan_task_check(P, collatz_steps, W),
        check('the program gives every case of the task', W, [])
    ;   check('collatz_steps derived', R, planned)
    ).

%% ---- a wrong fact, and the repair --------------------------------------------------

repair :-
    section('a wrong fact, and the repair'),
    retractall(reason_live_stub(_, _, _)),
    Def = 'DEFINITION: Start with m = abs(n), s = 0. While m > 0, m becomes m quot 10, s becomes s + m rem 10. digit_sum(n) is s.',
    td_stub('THE CALLS TO WORK OUT:\n- digit_sum(12345)\n\n', derive_fact_fix, ['FACT: digit_sum(12345) is 14.']),
    td_stub('YOUR LAST ANSWER', derive_repair,
            [Def, 'FACT: digit_sum(0) is 0.', 'FACT: digit_sum(12345) is 15.', 'FACT: digit_sum(-909) is 18.',
             'FACT: digit_sum(-9223372036854775808) raises int_overflow.']),
    td_stub('THE CONCEPT TO DEFINE:\ndigit_sum(n: int)', derive,
            [Def, 'FACT: digit_sum(0) is 0.', 'FACT: digit_sum(12345) is 14.', 'FACT: digit_sum(-909) is 18.',
             'FACT: digit_sum(-9223372036854775808) raises int_overflow.']),
    plan_task(digit_sum, _, Text, _),
    program_derive(Text, [name(ds), probes(0), infer(false)], R),
    (   R = planned(P, _, Log)
    ->  (   Log = [round(derive(digit_sum), []), round(check, [Mismatch]),
                   round(derive_fact_fix(digit_sum), ['the reply was not taken']),
                   round(derive_repair(digit_sum), [])],
            sub_atom(Mismatch, _, _, _, 'example digit_sum(12345): the example says the value 14, and the sheet\'s formulas give the value 15')
        ->  GotLog = said
        ;   GotLog = Log
        ),
        check('the question, the check\'s fault, the one call asked again, the question again', GotLog, said),
        plan_task_check(P, digit_sum, W),
        check('the program gives every case of the task', W, [])
    ;   check('digit_sum derived', R, planned)
    ),
    retractall(reason_live_stub(_, _, _)),
    td_stub('THE CONCEPT TO DEFINE:', derive, ['DEFINITION: f(n) is n.']),
    td_stub('THE CONCEPT TO DEFINE:', derive_repair, ['DEFINITION: f(n) is n.']),
    program_derive('f(n: int) -> int: n.', [repairs(1), infer(false)], R2),
    check('an answer that never reads: the faults, after the repairs allowed', R2,
          failed(['FACT: give two facts at least of f, each with its outcome'],
                 [round(derive(f), ['FACT: give two facts at least of f, each with its outcome']),
                  round(derive_repair(f), ['FACT: give two facts at least of f, each with its outcome'])])).

%% ---- a task in words ---------------------------------------------------------------

in_words :-
    section('a task in words: its signature asked'),
    retractall(reason_live_stub(_, _, _)),
    td_stub('the function that the task asks for. Give its SIGNATURE line first', derive,
            ['SIGNATURE: sum_squares(n: int) -> int',
             'DEFINITION: sum_squares(n) is the sum of i * i for i from 1 to n.',
             'RANGE: n is from 0 to 10000.',
             'FACT: sum_squares(0) is 0.', 'FACT: sum_squares(3) is 14.', 'FACT: sum_squares(10) is 385.']),
    program_derive('the sum of the squares of the integers from 1 to n', [probes(0), infer(false)], R),
    (   R = planned(P, _, Log)
    ->  check('the task\'s concept named by its signature', Log, [round(derive(sum_squares), [])]),
        program_call(P, sum_squares, [100], [], O),
        check('and it runs', O, value(338350))
    ;   check('sum_squares derived', R, planned)
    ).

%% ---- a concept of no inputs -------------------------------------------------------

%% A concept with no inputs has one value: one fact of it is all there is.
no_inputs :-
    section('a concept of no inputs: one fact'),
    retractall(reason_live_stub(_, _, _)),
    td_stub('THE CONCEPT TO DEFINE:\nplus_base(n: int)', derive,
            ['DEFINITION: plus_base(n) is n + base_value().', 'RANGE: n is from -100 to 100.',
             'FACT: plus_base(1) is 11.', 'FACT: plus_base(-10) is 0.']),
    td_stub('THE CONCEPT TO DEFINE:\nbase_value, a concept of 0 input(s)', derive,
            ['SIGNATURE: base_value() -> int', 'DEFINITION: base_value() is 10.', 'FACT: base_value() is 10.']),
    program_derive('plus_base(n: int) -> int: n plus ten.', [name(pb), probes(0), infer(false)], R),
    (   R = planned(P, _, Log)
    ->  check('two questions, no repair', Log, [round(derive(plus_base), []), round(derive(base_value), [])]),
        forall(member(T, [cocolog, python, c, cicilang]),
               (   td_here(T)
               ->  program_run(T, P, [1-call(plus_base, [5])], O),
                   format(atom(L), 'run as ~w', [T]),
                   check(L, O, outcomes([1-value(15)]))
               ;   true
               ))
    ;   check('plus_base derived', R, planned)
    ),
    W = w(base_value, 0, used(sig(plus_base, [n-int], int), 'plus_base(n) is n + base_value().')),
    atomic_list_concat(['SIGNATURE: base_value() -> int', 'DEFINITION: base_value() is 10.'], '\n', R2),
    dv_read(R2, W, [], _, F2),
    check('with no fact', F2, ['FACT: give the fact of base_value, its one value']).

%% ---- lists and a helper ------------------------------------------------------------

lists :-
    section('lists and a helper'),
    retractall(reason_live_stub(_, _, _)),
    td_stub('THE CONCEPT TO DEFINE:\nrunning_max(xs: list(int))', derive,
            ['DEFINITION: running_max(xs) is the list of max_upto(xs, i) for i from 0 to len(xs) - 1.',
             'RANGE: xs is from 0 to 100.',
             'FACT: running_max([]) is [].', 'FACT: running_max([3, 1, 4]) is [3, 3, 4].',
             'FACT: running_max([-2, -5]) is [-2, -2].']),
    td_stub('THE CONCEPT TO DEFINE:\nmax_upto, a concept', derive,
            ['SIGNATURE: max_upto(xs: list(int), i: int) -> int',
             'DEFINITION: max_upto(xs, i) is the greatest of xs[j] for j from 1 to i, starting from xs[0].',
             'RANGE: i is from 0 to 100.',
             'FACT: max_upto([3, 1, 4], 1) is 3.', 'FACT: max_upto([3, 1, 4], 2) is 4.', 'FACT: max_upto([7], 0) is 7.']),
    plan_task(running_max, _, Text, _),
    program_derive(Text, [name(rm), probes(0), infer(false)], R),
    (   R = planned(P, _, Log)
    ->  check('two questions', Log, [round(derive(running_max), []), round(derive(max_upto), [])]),
        plan_task_check(P, running_max, W),
        check('the program gives every case of the task', W, [])
    ;   check('running_max derived', R, planned)
    ).

%% ---- the probe ----------------------------------------------------------------------
%%
%% max_upto looks at xs[0], xs[i - 1] and xs[i] alone: right on every list
%% of three elements or fewer, so on every fact, and wrong past them. The
%% probe asks the model (a stub) for running_max of two longer lists; the
%% program differs; the walk asks about the max_upto calls running_max
%% made, finds the first wrong one, and max_upto takes the fact and is
%% repaired; the probe run again (on the outcomes the model gave once)
%% agrees.
probe :-
    section('the probe: a fault no fact held, found by asking about the calls'),
    retractall(reason_live_stub(_, _, _)),
    td_stub('THE CONCEPT TO DEFINE:\nrunning_max(xs: list(int))', derive,
            ['DEFINITION: running_max(xs) is the list of max_upto(xs, i) for i from 0 to len(xs) - 1.',
             'RANGE: xs is from 0 to 100.',
             'FACT: running_max([]) is [].', 'FACT: running_max([3, 1, 4]) is [3, 3, 4].',
             'FACT: running_max([-2, -5]) is [-2, -2].']),
    td_stub('THE CONCEPT TO DEFINE:\nmax_upto, a concept', derive,
            ['SIGNATURE: max_upto(xs: list(int), i: int) -> int',
             'DEFINITION: max_upto(xs, i) is the greatest of xs[j] for j from abs(i - 1) to i, starting from xs[0].',
             'RANGE: i is from 0 to 100.',
             'FACT: max_upto([3, 1, 4], 1) is 3.', 'FACT: max_upto([3, 1, 4], 2) is 4.', 'FACT: max_upto([7], 0) is 7.']),
    td_stub('YOUR LAST ANSWER', derive_repair,
            ['SIGNATURE: max_upto(xs: list(int), i: int) -> int',
             'DEFINITION: max_upto(xs, i) is the greatest of xs[j] for j from 1 to i, starting from xs[0].',
             'RANGE: i is from 0 to 100.',
             'FACT: max_upto([3, 1, 4], 1) is 3.', 'FACT: max_upto([3, 1, 4], 2) is 4.', 'FACT: max_upto([7], 0) is 7.']),
    %% the inputs the probe will make, and the model's outcomes of them and
    %% of the calls the walk asks about: the running maxima
    dv_probe_calls(running_max,
                   [c(running_max, sig(running_max, [xs-'list(int)'], 'list(int)'), '',
                      def(json([]), [], [range(xs, 0, 100)],
                          [fact(running_max, [[]], value([])), fact(running_max, [[3, 1, 4]], value([3, 3, 4])),
                           fact(running_max, [[-2, -5]], value([-2, -2]))], [], ''))],
                   Calls),
    length(Calls, NC),
    check('the probe\'s inputs: the longest fact\'s list made two and three times as long', NC, 2),
    %% an int that 64 bits cannot hold ten times is kept, no input made of it
    %% (the live run of the 36 tasks: digit_sum's fact of 2^62 raised)
    catch(dv_probe_calls(f, [c(f, sig(f, [n-int], int), '',
                               def(json([]), [], [], [fact(f, [3], value(3)), fact(f, [4611686018427387904], value(1))],
                                   [], ''))], ICalls), E, ICalls = raised(E)),
    check('the probe\'s inputs of an int: ten and fifteen times, a huge one kept', ICalls,
          [call(f, [30]), call(f, [45])]),
    findall(L, ( member(call(_, [Xs]), Calls), td_running_max(Xs, M),
                 format(atom(L), 'FACT: running_max(~w) is ~w.', [Xs, M]) ), PLs),
    td_stub('THE QUESTION:', derive_probe, PLs),
    findall(L, ( member(call(_, [Xs]), Calls), td_running_max(Xs, M), nth0(I, M, V),
                 format(atom(L), 'FACT: max_upto(~w, ~w) is ~w.', [Xs, I, V]) ), FLs),
    td_stub('THE QUESTION:', derive_fact, FLs),
    plan_task(running_max, _, Text, _),
    program_derive(Text, [name(rm), infer(false)], R),
    (   R = planned(P, Sheets, Log)
    ->  findall(N, ( member(round(N, _), Log), N \= derive_fact(_) ), Ns),
        check('the rounds (the questions about the calls aside)', Ns,
              [derive(running_max), derive(max_upto), derive_probe(running_max), probe, located(max_upto),
               check, derive_repair(max_upto), probe]),
        aggregate_all(count, member(round(derive_fact(running_max), []), Log), NF),
        ( NF >= 1 -> Asked = yes ; Asked = NF ),
        check('the walk asked about running_max\'s calls', Asked, yes),
        (   memberchk(round(located(max_upto), [Said]), Log), sub_atom(Said, 0, _, _, 'max_upto([')
        ->  Loc = said
        ;   Loc = Log
        ),
        check('the located concept, said with its call', Loc, said),
        last(Log, Last),
        check('the probe asked again agrees', Last, round(probe, [])),
        memberchk(sheet(max_upto, _, _, _, _, Exs, _), Sheets), length(Exs, NE),
        ( NE > 3 -> Kept = yes ; Kept = NE ),
        check('max_upto keeps what it was taught, beside its 3 facts', Kept, yes),
        set_random(seed(9)),
        findall(Xs, ( between(1, 30, K), N is K mod 12, length(Xs, N), maplist([E]>>(E is random(41) - 20), Xs) ), Lists),
        findall(Xs, ( member(Xs, Lists), td_running_max(Xs, M), program_call(P, running_max, [Xs], O), O \== value(M) ), Bad),
        check('the program, held to running maxima on 30 random lists', Bad, [])
    ;   check('running_max derived with the probe', R, planned)
    ).

td_running_max([], []).
td_running_max([X|Xs], [X|Ms]) :- td_running_max_(Xs, X, Ms).
td_running_max_([], _, []).
td_running_max_([X|Xs], M0, [M|Ms]) :- M is max(M0, X), td_running_max_(Xs, M, Ms).

%% ---- the reasoning's own definitions (since 2.10.0) ---------------------------------
%%
%% The model gives facts; the reasoning searches a definition from them
%% (coding/plan/infer.pl) and asks only where it finds none.

own :-
    section('the reasoning\'s own definitions: fewer questions'),
    own_helper, own_mend, own_differ, own_outcomes, own_batch, own_probe.

%% The model's definition names a helper; the reasoning finds digit_sum
%% from the facts, the outcomes of the probe's inputs (in the first
%% answer) hold it, and the helper is never asked about.
own_helper :-
    retractall(reason_live_stub(_, _, _)),
    dv_sig_probe_calls(sig(digit_sum, [n-int], int), Asked),
    findall(L, ( member(call(_, [X]), Asked), td_digit_sum(X, D), format(atom(L), 'OUTCOME: digit_sum(~w) is ~w.', [X, D]) ), OLs),
    append(['DEFINITION: digit_sum(n) is sum_of_digits(abs(n)).', 'RANGE: n is from -1000000000 to 1000000000.',
            'FACT: digit_sum(0) is 0.', 'FACT: digit_sum(7) is 7.', 'FACT: digit_sum(123) is 6.',
            'FACT: digit_sum(9999) is 36.', 'FACT: digit_sum(-45) is 9.', 'FACT: digit_sum(1000) is 1.'], OLs, Lines),
    td_stub('THE CONCEPT TO DEFINE:\ndigit_sum(n: int) -> int', derive, Lines),
    reason_live_stats_reset,
    program_derive('digit_sum(n: int) -> int: the sum of the decimal digits of n (of -n where n is negative).',
                   [name(ds)], R),
    reason_live_stats(St), memberchk(calls-NC, St),
    (   R = planned(P, _, Log)
    ->  findall(N, member(round(N, _), Log), Ns),
        check('digit_sum: the rounds, the reasoning\'s definition held to the outcomes, the probe with no question', Ns,
              [derive(digit_sum), infer(digit_sum), probe]),
        check('digit_sum: one question, the helper never asked', NC, 1),
        set_random(seed(5)),
        findall(X, ( between(1, 40, _), X is random(200001) - 100000, program_call(P, digit_sum, [X], O),
                     td_digit_sum(X, W), O \== value(W) ), Bad),
        check('digit_sum: the program, held to the sum of the digits of 40 random ints', Bad, [])
    ;   check('digit_sum derived', R, planned)
    ),
    %% Without the outcomes the reasoning's definition is a guess from six
    %% facts: the helper is asked.
    retractall(reason_live_stub(_, _, _)),
    td_stub('THE CONCEPT TO DEFINE:\ndigit_sum(n: int) -> int', derive, Lines),
    program_derive('digit_sum(n: int) -> int: the sum of the decimal digits of n (of -n where n is negative).',
                   [name(ds), probes(0)], R2),
    (   R2 = failed(_, Log2) -> findall(N, member(round(N, _), Log2), Ns2) ; Ns2 = R2 ),
    check('digit_sum with no outcomes: the helper asked (the stub has no answer)', Ns2,
          [derive(digit_sum), derive(sum_of_digits)]).

td_fact(0, 1) :- !.
td_fact(N, F) :- M is N - 1, td_fact(M, F0), F is F0 * N.

td_digit_sum(X, S) :- Y is abs(X), number_codes(Y, Cs), foldl([C, A0, A]>>(A is A0 + C - 0'0), Cs, 0, S).

%% The model's definition does not read (a fold inside a case's formula:
%% since 2.21.0 a case's value may be a fold, not a part of a formula);
%% the reasoning's takes its place, and no repair is asked.
own_mend :-
    retractall(reason_live_stub(_, _, _)),
    td_stub('THE CONCEPT TO DEFINE:\nfactorial(n: int) -> int', derive,
            ['DEFINITION: factorial(n) is 1 when n == 0, n * the product of v for v from 1 to n - 1 otherwise.',
             'RANGE: n is from 0 to 20.',
             'FACT: factorial(0) is 1.', 'FACT: factorial(1) is 1.', 'FACT: factorial(5) is 120.',
             'FACT: factorial(10) is 3628800.', 'FACT: factorial(20) is 2432902008176640000.']),
    reason_live_stats_reset,
    program_derive('factorial(n: int) -> int: the product of the integers from 1 to n.', [name(fa), probes(0)], R),
    reason_live_stats(St), memberchk(calls-NC, St),
    (   R = planned(P, _, Log)
    ->  findall(N-K, ( member(round(N, Fs), Log), length(Fs, K) ), Ns),
        check('factorial: the model\'s definition does not read, the reasoning\'s is used', Ns,
              [derive(factorial)-1, infer(factorial)-0]),
        check('factorial: one question', NC, 1),
        findall(X, ( between(0, 20, X), program_call(P, factorial, [X], O), td_fact(X, W), O \== value(W) ), Bad),
        check('factorial: the program right from 0 to 20', Bad, [])
    ;   check('factorial derived', R, planned)
    ).

%% Two facts fit n + n as well as n * n: the model's definition holds them,
%% so it stays, and no other is searched (since 3.2.0).
own_differ :-
    retractall(reason_live_stub(_, _, _)),
    td_stub('THE CONCEPT TO DEFINE:\nsq(n: int) -> int', derive,
            ['DEFINITION: sq(n) is n * n.', 'RANGE: n is from -1000 to 1000.',
             'FACT: sq(0) is 0.', 'FACT: sq(2) is 4.']),
    program_derive('sq(n: int) -> int: the square of n.', [name(sq), probes(0)], R),
    (   R = planned(P, _, Log)
    ->  findall(W, member(round(W, _), Log), Ws),
        check('sq: no search for a definition that holds', Ws, [derive(sq)]),
        program_call(P, sq, [3], O),
        check('sq: the model\'s definition kept: sq(3)', O, value(9))
    ;   check('sq derived', R, planned)
    ).

%% The first question asks the outcomes of the probe's inputs; they are
%% held out from the search, and the probe asks no question of its own.
own_outcomes :-
    retractall(reason_live_stub(_, _, _)),
    dv_sig_probe_calls(sig(count_bits, [n-int], int), Asked),
    findall(L, ( member(call(_, [X]), Asked), td_bits(X, B), format(atom(L), 'OUTCOME: count_bits(~w) is ~w.', [X, B]) ), OLs),
    append(['DEFINITION: count_bits(n) is ones_in(n).', 'RANGE: n is from 0 to 1000000.',
            'FACT: count_bits(0) is 0.', 'FACT: count_bits(1) is 1.', 'FACT: count_bits(7) is 3.',
            'FACT: count_bits(8) is 1.', 'FACT: count_bits(10) is 2.'], OLs, Lines),
    td_stub('ALSO give the OUTCOME of each of these calls of it', derive, Lines),
    reason_live_stats_reset,
    program_derive('count_bits(n: int) -> int: the number of ones in the binary form of n.', [name(cb)], R),
    reason_live_stats(St), memberchk(calls-NC, St),
    (   R = planned(P, _, Log)
    ->  findall(N, member(round(N, _), Log), Ns),
        check('count_bits: the rounds: the answer, the reasoning\'s definition, the probe with no question', Ns,
              [derive(count_bits), infer(count_bits), probe]),
        check('count_bits: one question', NC, 1),
        findall(X, ( between(0, 300, X), program_call(P, count_bits, [X], O), td_bits(X, B), O \== value(B) ), Bad),
        check('count_bits: the program right from 0 to 300', Bad, [])
    ;   check('count_bits derived', R, planned)
    ).

td_bits(0, 0) :- !.
td_bits(X, B) :- Y is X >> 1, td_bits(Y, B0), B is B0 + (X /\ 1).

%% Two helpers in one question; the reasoning finds neither (their facts
%% are thin, and no outcome is held out), so the model's are used.
own_batch :-
    retractall(reason_live_stub(_, _, _)),
    td_stub('THE CONCEPT TO DEFINE:\nhyp(a: int, b: int) -> int', derive,
            ['DEFINITION: hyp(a, b) is sq_of(a) + sq_of(b) + twice(a * b).',
             'RANGE: a is from -1000 to 1000.', 'RANGE: b is from -1000 to 1000.',
             'FACT: hyp(1, 2) is 9.', 'FACT: hyp(0, 0) is 0.', 'FACT: hyp(2, 3) is 25.']),
    td_stub('THERE ARE SEVERAL CONCEPTS TO DEFINE', derive,
            ['CONCEPT: sq_of', 'SIGNATURE: sq_of(x: int) -> int', 'DEFINITION: sq_of(x) is x * x.', 'RANGE: x is from -1000 to 1000.',
             'FACT: sq_of(3) is 9.', 'FACT: sq_of(-2) is 4.',
             'CONCEPT: twice', 'SIGNATURE: twice(x: int) -> int', 'DEFINITION: twice(x) is x + x.', 'RANGE: x is from -1000000 to 1000000.',
             'FACT: twice(3) is 6.', 'FACT: twice(0) is 0.']),
    reason_live_stats_reset,
    program_derive('hyp(a: int, b: int) -> int: the square of a + b.', [name(hy), probes(0), infer(false)], R),
    reason_live_stats(St), memberchk(calls-NC, St),
    (   R = planned(P, _, Log)
    ->  findall(N, member(round(N, _), Log), Ns),
        check('hyp: the rounds: two helpers from one question', Ns, [derive(hyp), derive(sq_of), derive(twice)]),
        check('hyp: two questions', NC, 2),
        program_call(P, hyp, [3, 4], O),
        check('hyp(3, 4)', O, value(49))
    ;   check('hyp derived', R, planned)
    ).

%% The probe's inputs' outcomes come with the first answer (no probe
%% question); its fault, located at max_upto, is mended by the reasoning's
%% search from max_upto's facts and the taught one, held to the outcomes
%% of running_max: no repair is asked.
own_probe :-
    retractall(reason_live_stub(_, _, _)),
    dv_sig_probe_calls(sig(running_max, [xs-'list(int)'], 'list(int)'), Asked),
    findall(L, ( member(call(_, [Xs]), Asked), td_running_max(Xs, M),
                 format(atom(L), 'OUTCOME: running_max(~w) is ~w.', [Xs, M]) ), OLs),
    append(['DEFINITION: running_max(xs) is the list of max_upto(xs, i) for i from 0 to len(xs) - 1.',
            'RANGE: xs is from 0 to 100.',
            'FACT: running_max([]) is [].', 'FACT: running_max([3, 1, 4]) is [3, 3, 4].',
            'FACT: running_max([-2, -5]) is [-2, -2].'], OLs, RLines),
    td_stub('THE CONCEPT TO DEFINE:\nrunning_max(xs: list(int))', derive, RLines),
    td_stub('THE CONCEPT TO DEFINE:\nmax_upto, a concept', derive,
            ['SIGNATURE: max_upto(xs: list(int), i: int) -> int',
             'DEFINITION: max_upto(xs, i) is the greatest of xs[j] for j from abs(i - 1) to i, starting from xs[0].',
             'RANGE: i is from 0 to 100.',
             'FACT: max_upto([3, 1, 4], 1) is 3.', 'FACT: max_upto([3, 1, 4], 2) is 4.', 'FACT: max_upto([7], 0) is 7.']),
    findall(L, ( member(call(_, [Xs]), Asked), td_running_max(Xs, M), nth0(I, M, V),
                 format(atom(L), 'FACT: max_upto(~w, ~w) is ~w.', [Xs, I, V]) ), FLs),
    td_stub('THE QUESTION:', derive_fact, FLs),
    reason_live_stats_reset,
    plan_task(running_max, _, Text, _),
    program_derive(Text, [name(rm)], R),
    reason_live_stats(St), memberchk(calls-NC, St),
    (   R = planned(P, _, Log)
    ->  findall(N, member(round(N, _), Log), Ns),
        check('running_max: the rounds: the probe from the first answer, max_upto mended by the reasoning', Ns,
              [derive(running_max), derive(max_upto), probe, derive_fact(running_max), located(max_upto), check,
               infer(max_upto), probe]),
        check('running_max: three questions, no probe question and no repair', NC, 3),
        set_random(seed(9)),
        findall(Xs, ( between(1, 30, K), N is K mod 12, length(Xs, N), maplist([E]>>(E is random(41) - 20), Xs) ), Lists),
        findall(Xs, ( member(Xs, Lists), td_running_max(Xs, M), program_call(P, running_max, [Xs], O), O \== value(M) ), Bad),
        check('running_max: the program, held to running maxima on 30 random lists', Bad, [])
    ;   check('running_max derived with the reasoning', R, planned)
    ).

%% ---- one question a cycle (since 2.11.0) ----------------------------------------------
%%
%% An answer defines the concepts its definition names after CONCEPT:
%% lines; the repairs of a check are asked in one question; the walk asks
%% the outcomes of the traced calls in one question.

cycle :-
    section('one question a cycle'),
    cycle_tree, cycle_repairs, cycle_missing, cycle_unreached, cycle_walk.

%% The root's answer defines its two helpers and the one a helper names:
%% one question for four concepts.
cycle_tree :-
    retractall(reason_live_stub(_, _, _)),
    td_stub('THE CONCEPT TO DEFINE:\nhyp(a: int, b: int) -> int', derive,
            ['DEFINITION: hyp(a, b) is sq_of(a) + sq_of(b) + twice(a * b).',
             'RANGE: a is from -1000 to 1000.', 'RANGE: b is from -1000 to 1000.',
             'FACT: hyp(1, 2) is 9.', 'FACT: hyp(0, 0) is 0.', 'FACT: hyp(2, 3) is 25.',
             'CONCEPT: sq_of', 'SIGNATURE: sq_of(x: int) -> int', 'DEFINITION: sq_of(x) is x * x.', 'RANGE: x is from -1000 to 1000.',
             'FACT: sq_of(3) is 9.', 'FACT: sq_of(-2) is 4.',
             'CONCEPT: twice', 'SIGNATURE: twice(x: int) -> int', 'DEFINITION: twice(x) is plus_self(x).', 'RANGE: x is from -1000000 to 1000000.',
             'FACT: twice(3) is 6.', 'FACT: twice(0) is 0.',
             'CONCEPT: plus_self', 'SIGNATURE: plus_self(x: int) -> int', 'DEFINITION: plus_self(x) is x + x.', 'RANGE: x is from -1000000 to 1000000.',
             'FACT: plus_self(4) is 8.', 'FACT: plus_self(-1) is -2.']),
    reason_live_stats_reset,
    program_derive('hyp(a: int, b: int) -> int: the square of a + b.', [name(hy), probes(0), infer(false)], R),
    reason_live_stats(St), memberchk(calls-NC, St),
    (   R = planned(P, _, Log)
    ->  findall(N, member(round(N, _), Log), Ns),
        check('hyp: the rounds: the root asked, three concepts read from its answer', Ns,
              [derive(hyp), given(sq_of), given(twice), given(plus_self)]),
        check('hyp: one question', NC, 1),
        program_call(P, hyp, [3, 4], O),
        check('hyp(3, 4)', O, value(49))
    ;   check('hyp derived from one answer', R, planned)
    ).

%% Two helpers wrong (their facts held only in the whole program): the
%% check's faults asked in one question, each concept a part of it.
cycle_repairs :-
    retractall(reason_live_stub(_, _, _)),
    td_stub('THE CONCEPT TO DEFINE:\ntop(a: int, b: int) -> int', derive,
            ['DEFINITION: top(a, b) is left_part(a) + right_part(b).',
             'RANGE: a is from -1000 to 1000.', 'RANGE: b is from -1000 to 1000.',
             'FACT: top(3, 2) is 13.', 'FACT: top(0, 0) is 0.', 'FACT: top(1, 1) is 2.',
             'CONCEPT: left_part', 'SIGNATURE: left_part(x: int) -> int', 'DEFINITION: left_part(x) is sq_of(x) + 1.', 'RANGE: x is from -1000 to 1000.',
             'FACT: left_part(3) is 9.', 'FACT: left_part(0) is 0.',
             'CONCEPT: right_part', 'SIGNATURE: right_part(y: int) -> int', 'DEFINITION: right_part(y) is sq_of(y) * 2.', 'RANGE: y is from -1000 to 1000.',
             'FACT: right_part(2) is 4.', 'FACT: right_part(1) is 1.',
             'CONCEPT: sq_of', 'SIGNATURE: sq_of(x: int) -> int', 'DEFINITION: sq_of(x) is x * x.', 'RANGE: x is from -1000 to 1000.',
             'FACT: sq_of(3) is 9.', 'FACT: sq_of(-2) is 4.']),
    td_stub('THERE ARE SEVERAL CONCEPTS TO DEFINE AGAIN', derive_repair,
            ['CONCEPT: top', 'DEFINITION: top(a, b) is left_part(a) + right_part(b).',
             'RANGE: a is from -1000 to 1000.', 'RANGE: b is from -1000 to 1000.',
             'FACT: top(3, 2) is 13.', 'FACT: top(0, 0) is 0.', 'FACT: top(1, 1) is 2.',
             'CONCEPT: left_part', 'SIGNATURE: left_part(x: int) -> int', 'DEFINITION: left_part(x) is sq_of(x).', 'RANGE: x is from -1000 to 1000.',
             'FACT: left_part(3) is 9.', 'FACT: left_part(0) is 0.',
             'CONCEPT: right_part', 'SIGNATURE: right_part(y: int) -> int', 'DEFINITION: right_part(y) is sq_of(y).', 'RANGE: y is from -1000 to 1000.',
             'FACT: right_part(2) is 4.', 'FACT: right_part(1) is 1.']),
    reason_live_stats_reset,
    program_derive('top(a: int, b: int) -> int: the square of a plus the square of b.', [name(tp), probes(0), infer(false)], R),
    reason_live_stats(St), memberchk(calls-NC, St),
    (   R = planned(P, _, Log)
    ->  findall(N, ( member(round(N, _), Log), N = derive_repair(_) ), Ns),
        check('top: the repairs of the check, one part a concept', Ns,
              [derive_repair(top), derive_repair(left_part), derive_repair(right_part)]),
        check('top: two questions', NC, 2),
        program_call(P, top, [5, 6], O),
        check('top(5, 6)', O, value(61))
    ;   check('top derived with one repair question', R, planned)
    ).

%% A reply that answers one of three concepts: the two it did not answer
%% are asked again in one question (since 2.24.14; through 2.24.13 each
%% alone).
cycle_missing :-
    retractall(reason_live_stub(_, _, _)),
    td_stub('THE CONCEPT TO DEFINE:\nsum3(a: int, b: int) -> int', derive,
            ['DEFINITION: sum3(a, b) is p_one(a) + p_two(b) + p_three(a).',
             'RANGE: a is from -1000 to 1000.', 'RANGE: b is from -1000 to 1000.',
             'FACT: sum3(3, 2) is 16.', 'FACT: sum3(0, 0) is 0.', 'FACT: sum3(1, 1) is 4.']),
    td_stub('THE CONCEPT TO DEFINE:\np_one, a concept', derive,
            ['CONCEPT: p_one', 'SIGNATURE: p_one(x: int) -> int', 'DEFINITION: p_one(x) is x * x.', 'RANGE: x is from -1000 to 1000.',
             'FACT: p_one(3) is 9.', 'FACT: p_one(-2) is 4.']),
    td_stub('THERE ARE SEVERAL CONCEPTS TO DEFINE.', derive,
            ['CONCEPT: p_two', 'SIGNATURE: p_two(y: int) -> int', 'DEFINITION: p_two(y) is y * 2.', 'RANGE: y is from -1000 to 1000.',
             'FACT: p_two(2) is 4.', 'FACT: p_two(0) is 0.',
             'CONCEPT: p_three', 'SIGNATURE: p_three(x: int) -> int', 'DEFINITION: p_three(x) is x.', 'RANGE: x is from -1000 to 1000.',
             'FACT: p_three(3) is 3.', 'FACT: p_three(-4) is -4.']),
    reason_live_stats_reset,
    program_derive('sum3(a: int, b: int) -> int: the square of a, plus twice b, plus a.', [name(s3), probes(0), infer(false)], R),
    reason_live_stats(St), memberchk(calls-NC, St),
    (   R = planned(P, _, Log)
    ->  findall(N, member(round(N, _), Log), Ns),
        check('sum3: the rounds: p_one answered, p_two and p_three asked again together', Ns,
              [derive(sum3), derive(p_one), derive(p_three), derive(p_two)]),
        check('sum3: three questions', NC, 3),
        program_call(P, sum3, [5, 6], O),
        check('sum3(5, 6)', O, value(42))
    ;   check('sum3 derived with the missing parts in one question', R, planned)
    ).

%% A repair reply that answers two of five concepts: the answer of
%% left_part no longer calls old_sq, so old_sq is not asked again, and
%% mid_part and right_part are asked again in one question (since
%% 2.24.14; through 2.24.13 each of the three alone).
cycle_unreached :-
    retractall(reason_live_stub(_, _, _)),
    td_stub('THE CONCEPT TO DEFINE:\ntop5(a: int, b: int) -> int', derive,
            ['DEFINITION: top5(a, b) is left_part(a) + right_part(b) + mid_part(b).',
             'RANGE: a is from -1000 to 1000.', 'RANGE: b is from -1000 to 1000.',
             'FACT: top5(3, 2) is 15.', 'FACT: top5(0, 0) is 0.', 'FACT: top5(1, 1) is 3.',
             'CONCEPT: left_part', 'SIGNATURE: left_part(x: int) -> int', 'DEFINITION: left_part(x) is old_sq(x) + 1.', 'RANGE: x is from -1000 to 1000.',
             'FACT: left_part(3) is 9.', 'FACT: left_part(0) is 0.',
             'CONCEPT: right_part', 'SIGNATURE: right_part(y: int) -> int', 'DEFINITION: right_part(y) is sq_of(y) * 2.', 'RANGE: y is from -1000 to 1000.',
             'FACT: right_part(2) is 4.', 'FACT: right_part(1) is 1.',
             'CONCEPT: mid_part', 'SIGNATURE: mid_part(y: int) -> int', 'DEFINITION: mid_part(y) is y + 1.', 'RANGE: y is from -1000 to 1000.',
             'FACT: mid_part(2) is 2.', 'FACT: mid_part(0) is 0.',
             'CONCEPT: old_sq', 'SIGNATURE: old_sq(x: int) -> int', 'DEFINITION: old_sq(x) is x * x + 1.', 'RANGE: x is from -1000 to 1000.',
             'FACT: old_sq(3) is 9.', 'FACT: old_sq(0) is 0.',
             'CONCEPT: sq_of', 'SIGNATURE: sq_of(x: int) -> int', 'DEFINITION: sq_of(x) is x * x.', 'RANGE: x is from -1000 to 1000.',
             'FACT: sq_of(3) is 9.', 'FACT: sq_of(-2) is 4.']),
    td_stub('left_part(x) is old_sq(x) + 1', derive_repair,
            ['CONCEPT: top5', 'DEFINITION: top5(a, b) is left_part(a) + right_part(b) + mid_part(b).',
             'RANGE: a is from -1000 to 1000.', 'RANGE: b is from -1000 to 1000.',
             'FACT: top5(3, 2) is 15.', 'FACT: top5(0, 0) is 0.', 'FACT: top5(1, 1) is 3.',
             'CONCEPT: left_part', 'SIGNATURE: left_part(x: int) -> int', 'DEFINITION: left_part(x) is sq_of(x).', 'RANGE: x is from -1000 to 1000.',
             'FACT: left_part(3) is 9.', 'FACT: left_part(0) is 0.']),
    td_stub('THERE ARE SEVERAL CONCEPTS TO DEFINE AGAIN', derive_repair,
            ['CONCEPT: right_part', 'SIGNATURE: right_part(y: int) -> int', 'DEFINITION: right_part(y) is sq_of(y).', 'RANGE: y is from -1000 to 1000.',
             'FACT: right_part(2) is 4.', 'FACT: right_part(1) is 1.',
             'CONCEPT: mid_part', 'SIGNATURE: mid_part(y: int) -> int', 'DEFINITION: mid_part(y) is y.', 'RANGE: y is from -1000 to 1000.',
             'FACT: mid_part(2) is 2.', 'FACT: mid_part(0) is 0.']),
    reason_live_stats_reset,
    program_derive('top5(a: int, b: int) -> int: the square of a, plus the square of b, plus b.', [name(t5), probes(0), infer(false)], R),
    reason_live_stats(St), memberchk(calls-NC, St),
    (   R = planned(P, _, Log)
    ->  findall(N, ( member(round(N, _), Log), ( N = derive_repair(_) ; N = unreached(_) ) ), Ns),
        check('top5: the repairs: old_sq passed by, mid_part and right_part asked again together', Ns,
              [derive_repair(top5), derive_repair(left_part), unreached(old_sq), derive_repair(mid_part), derive_repair(right_part)]),
        check('top5: three questions', NC, 3),
        program_call(P, top5, [5, 6], O),
        check('top5(5, 6)', O, value(67))
    ;   check('top5 derived with old_sq passed by', R, planned)
    ).

%% A fault two levels down: the walk asks the outcomes of the calls of
%% both levels in one question, and finds item_at with no other.
cycle_walk :-
    retractall(reason_live_stub(_, _, _)),
    Sig = sig(running_sum, [xs-'list(int)'], 'list(int)'),
    dv_sig_probe_calls(Sig, Asked),
    findall(L, ( member(call(_, [Xs]), Asked), td_running_sum(Xs, M),
                 format(atom(L), 'OUTCOME: running_sum(~w) is ~w.', [Xs, M]) ), OLs),
    append(['DEFINITION: running_sum(xs) is the list of prefix_sum(xs, i) for i from 0 to len(xs) - 1.',
            'RANGE: xs is from 0 to 100.',
            'FACT: running_sum([]) is [].', 'FACT: running_sum([1, 2, 3]) is [1, 3, 6].',
            'FACT: running_sum([4]) is [4].', 'FACT: running_sum([9223372036854775807, 1]) raises int_overflow.'], OLs, RLines0),
    append(RLines0,
           ['CONCEPT: prefix_sum', 'SIGNATURE: prefix_sum(xs: list(int), i: int) -> int',
            'DEFINITION: prefix_sum(xs, i) is the sum of item_at(xs, j) for j from 0 to i.', 'RANGE: xs is from 0 to 100.', 'RANGE: i is from 0 to 99.',
            'FACT: prefix_sum([1, 2, 3], 2) is 6.', 'FACT: prefix_sum([5], 0) is 5.',
            'CONCEPT: item_at', 'SIGNATURE: item_at(xs: list(int), j: int) -> int',
            'DEFINITION: item_at(xs, j) is xs[j] when j < 3, and 0 otherwise.', 'RANGE: xs is from 1 to 100.', 'RANGE: j is from 0 to 99.',
            'FACT: item_at([5, 6, 7], 1) is 6.', 'FACT: item_at([5, 6, 7], 2) is 7.'], RLines),
    td_stub('THE CONCEPT TO DEFINE:\nrunning_sum(xs: list(int))', derive, RLines),
    findall(L, ( member(call(_, [Xs]), Asked), length(Xs, Len), Len1 is Len - 1, between(0, Len1, I),
                 ( td_prefix(Xs, I, V), format(atom(L), 'FACT: prefix_sum(~w, ~w) is ~w.', [Xs, I, V])
                 ; nth0(I, Xs, V), format(atom(L), 'FACT: item_at(~w, ~w) is ~w.', [Xs, I, V]) ) ), FLs),
    td_stub('THE QUESTION:', derive_fact, FLs),
    td_stub('THE CONCEPT TO DEFINE:\nitem_at', derive_repair,
            ['SIGNATURE: item_at(xs: list(int), j: int) -> int', 'DEFINITION: item_at(xs, j) is xs[j].', 'RANGE: xs is from 1 to 100.', 'RANGE: j is from 0 to 99.',
             'FACT: item_at([5, 6, 7], 1) is 6.', 'FACT: item_at([5, 6, 7], 2) is 7.']),
    reason_live_stats_reset,
    program_derive('running_sum(xs: list(int)) -> list(int): the sums of the first 1, 2, ... items of xs.',
                   [name(rs), infer(false)], R),
    reason_live_stats(St), memberchk(calls-NC, St),
    (   R = planned(P, _, Log)
    ->  findall(N, member(round(N, _), Log), Ns),
        check('running_sum: the rounds: one question of the walk, item_at located', Ns,
              [derive(running_sum), given(prefix_sum), given(item_at), probe, derive_fact(running_sum),
               located(item_at), check, derive_repair(item_at), probe]),
        check('running_sum: three questions', NC, 3),
        findall(Xs, ( member(Xs, [[], [1], [3, -1, 4, 1, 5, 9, 2, 6]]), td_running_sum(Xs, M),
                      program_call(P, running_sum, [Xs], O), O \== value(M) ), Bad),
        check('running_sum: the program right', Bad, [])
    ;   check('running_sum derived with one question of the walk', R, planned)
    ).

td_prefix(Xs, I, V) :- length(Ps, I), append(Ps, [X|_], Xs), sum_list(Ps, S0), V is S0 + X.

td_running_sum(Xs, M) :- length(Xs, N), N1 is N - 1, findall(V, ( between(0, N1, I), td_prefix(Xs, I, V) ), M).

%% ---- a helper the reasoning defines (since 2.12.0) --------------------------------------
%%
%% The model's is_perfect names a new concept; the reasoning finds
%% is_perfect from the facts as a formula over a sum of the divisors, a
%% helper it names (sum_for_is_perfect) and defines, held to the outcomes
%% of the first answer: one question, and the model's new concept is never
%% asked about.

helper :-
    section('a helper the reasoning names and defines'),
    retractall(reason_live_stub(_, _, _)),
    dv_sig_probe_calls(sig(is_perfect, [n-int], bool), Asked),
    findall(L, ( member(call(_, [X]), Asked), td_perfect(X, B), format(atom(L), 'OUTCOME: is_perfect(~w) is ~w.', [X, B]) ), OLs),
    append(['DEFINITION: is_perfect(n) is n > 0 and sum_of_proper_divisors(n) == n.', 'RANGE: n is from -100 to 10000.',
            'FACT: is_perfect(6) is true.', 'FACT: is_perfect(28) is true.', 'FACT: is_perfect(496) is true.',
            'FACT: is_perfect(1) is false.', 'FACT: is_perfect(12) is false.', 'FACT: is_perfect(0) is false.',
            'FACT: is_perfect(-6) is false.', 'FACT: is_perfect(8) is false.', 'FACT: is_perfect(20) is false.'], OLs, Lines),
    td_stub('THE CONCEPT TO DEFINE:\nis_perfect(n: int) -> bool', derive, Lines),
    reason_live_stats_reset,
    plan_task(is_perfect, _, Text, _),
    program_derive(Text, [name(ip)], R),
    reason_live_stats(St), memberchk(calls-NC, St),
    (   R = planned(P, Sheets, Log)
    ->  findall(N, member(round(N, _), Log), Ns),
        check('is_perfect: the rounds: the reasoning\'s definition and its helper', Ns,
              [derive(is_perfect), infer(is_perfect), helper(sum_for_is_perfect), probe]),
        check('is_perfect: one question', NC, 1),
        findall(F, member(sheet(F, _, _, _, _, _, _), Sheets), Fs),
        check('is_perfect: the functions, no sum_of_proper_divisors', Fs, [is_perfect, sum_for_is_perfect]),
        plan_task_check(P, is_perfect, W),
        check('is_perfect: the task\'s cases it gets wrong', W, []),
        findall(X, ( between(-5, 600, X), td_perfect(X, B), program_call(P, is_perfect, [X], O), O \== value(B) ), Bad),
        check('is_perfect: the program right from -5 to 600', Bad, [])
    ;   check('is_perfect derived with a helper', R, planned)
    ).

%% Since 2.13.0: two folds, each a helper the reasoning names. The
%% model's definition calls sum_divisors and count_divisors, new
%% concepts; the search finds `sum_for_mean_divisor(n) quot
%% count_for_mean_divisor(n)' (the word `mean' puts the form first), and
%% the model is asked nothing more.
helpers_two :-
    section('two folds, two helpers the reasoning names and defines'),
    retractall(reason_live_stub(_, _, _)),
    Text = 'mean_divisor(n: int) -> int: the mean of the positive divisors of n, their sum quot their number. n is at least 1.',
    dv_sig_probe_calls(sig(mean_divisor, [n-int], int), Asked),
    findall(L, ( member(call(_, [X]), Asked), td_mean_divisor(X, M), format(atom(L), 'OUTCOME: mean_divisor(~w) is ~w.', [X, M]) ), OLs),
    append(['DEFINITION: mean_divisor(n) is sum_divisors(n) quot count_divisors(n).', 'RANGE: n is from 1 to 10000.',
            'FACT: mean_divisor(1) is 1.', 'FACT: mean_divisor(6) is 3.', 'FACT: mean_divisor(12) is 4.',
            'FACT: mean_divisor(7) is 4.', 'FACT: mean_divisor(10) is 4.', 'FACT: mean_divisor(9) is 4.',
            'FACT: mean_divisor(15) is 6.', 'FACT: mean_divisor(28) is 9.'], OLs, Lines),
    td_stub('THE CONCEPT TO DEFINE:\nmean_divisor(n: int) -> int', derive, Lines),
    reason_live_stats_reset,
    program_derive(Text, [name(md)], R),
    reason_live_stats(St), memberchk(calls-NC, St),
    (   R = planned(P, Sheets, Log)
    ->  findall(N, member(round(N, _), Log), Ns),
        check('mean_divisor: the rounds: the reasoning\'s definition and its two helpers', Ns,
              [derive(mean_divisor), infer(mean_divisor), helper(sum_for_mean_divisor), helper(count_for_mean_divisor), probe]),
        check('mean_divisor: one question', NC, 1),
        findall(F, member(sheet(F, _, _, _, _, _, _), Sheets), Fs0), msort(Fs0, Fs),
        check('mean_divisor: the functions, no sum_divisors and no count_divisors', Fs,
              [count_for_mean_divisor, mean_divisor, sum_for_mean_divisor]),
        findall(X, ( between(1, 300, X), td_mean_divisor(X, M), program_call(P, mean_divisor, [X], O), O \== value(M) ), Bad),
        check('mean_divisor: the program right from 1 to 300', Bad, [])
    ;   check('mean_divisor derived with two helpers', R, planned)
    ).

%% Since 2.14.0 a fold of a fold: count_primes as the number of v whose
%% divisors are two, the inner fold a helper of one parameter, and the
%% model's is_prime never asked about.
%% ---- the concept library (since 2.15.0) ---------------------------------------------
%%
%% A program made keeps its concepts in a library; a later task takes
%% them with no question, and a program is COMPOSED from facts and the
%% library with no model at all.

library :-
    section('the concept library: concepts kept, taken with no question, and a program composed with no model'),
    retractall(reason_live_stub(_, _, _)),
    scratch(Dir), atom_concat(Dir, '/concepts.pl', LF),
    %% 1. learned: is_prime and count_divisors from the model (as `found')
    td_stub('THE CONCEPT TO DEFINE:\nis_prime(n: int)', derive,
            ['DEFINITION: is_prime(n) is n is greater than 1 and count_divisors(n) == 2.',
             'RANGE: n is from -10000 to 10000.',
             'FACT: is_prime(1) is false.', 'FACT: is_prime(2) is true.',
             'FACT: is_prime(9) is false.', 'FACT: is_prime(7919) is true.']),
    td_stub('THE CONCEPT TO DEFINE:\ncount_divisors, a concept', derive,
            ['SIGNATURE: count_divisors(n: int) -> int',
             'DEFINITION: count_divisors(n) is the number of d from 1 to n such that n rem d is 0.',
             'RANGE: n is from -10000 to 10000.',
             'FACT: count_divisors(1) is 1.', 'FACT: count_divisors(12) is 6.', 'FACT: count_divisors(0) is 0.']),
    plan_task(is_prime, _, Text1, _),
    program_derive(Text1, [name(is_prime), probes(0), infer(false), library(LF)], R1),
    ( R1 = planned(_, _, _) -> G1 = planned ; G1 = R1 ),
    check('is_prime made', G1, planned),
    concept_library_read(LF, Lib1),
    findall(N1, member(concept(N1, _, _, _, _, _), Lib1), Ns1),
    check('the library: the two concepts', Ns1, [is_prime, count_divisors]),
    %% 2. composed with no model: count_primes from its facts alone
    retractall(reason_live_stub(_, _, _)),
    reason_live_stats_reset,
    findall(fact(count_primes, [X], value(M)), ( member(X, [0, 1, 2, 3, 10, 20, 30, 100]), td_count_primes(X, M) ), Fs2),
    program_compose(sig(count_primes, [n-int], int), Fs2, [library(LF), ranges([range(n, 0, 100)])], R2),
    reason_live_stats(St2), memberchk(calls-NC2, St2),
    check('composed: no call of the model', NC2, 0),
    (   R2 = planned(P2, _, Log2)
    ->  check('composed: the rounds', Log2, [round(compose(count_primes), []), round(library(is_prime), []), round(library(count_divisors), [])]),
        findall(X, ( between(0, 100, X), td_count_primes(X, M), program_call(P2, count_primes, [X], O), O \== value(M) ), Bad2),
        check('composed: the program right from 0 to 100', Bad2, [])
    ;   check('count_primes composed', R2, planned)
    ),
    concept_library_read(LF, Lib2),
    findall(N2, member(concept(N2, _, _, _, _, _), Lib2), Ns2),
    check('the library: count_primes learned', Ns2, [is_prime, count_divisors, count_primes]),
    %% 3. a task whose definition calls a concept of the library: one
    %% question, the concept taken from the library
    Text3 = 'twin_count(n: int) -> int: the number of v from 2 to n such that v and v + 2 are both prime. n is at least 0.',
    dv_sig_probe_calls(sig(twin_count, [n-int], int), Asked),
    findall(L, ( member(call(_, [X]), Asked), td_twins(X, M), format(atom(L), 'OUTCOME: twin_count(~w) is ~w.', [X, M]) ), OLs),
    append(['DEFINITION: twin_count(n) is the number of v from 2 to n such that is_prime(v) and is_prime(v + 2).', 'RANGE: n is from 0 to 100.',
            'FACT: twin_count(0) is 0.', 'FACT: twin_count(3) is 1.', 'FACT: twin_count(5) is 2.', 'FACT: twin_count(10) is 2.',
            'FACT: twin_count(20) is 4.', 'FACT: twin_count(50) is 6.', 'FACT: twin_count(100) is 8.'], OLs, Lines3),
    td_stub('THE CONCEPT TO DEFINE:\ntwin_count(n: int) -> int', derive, Lines3),
    reason_live_stats_reset,
    program_derive(Text3, [name(tw), library(LF)], R3),
    reason_live_stats(St3), memberchk(calls-NC3, St3),
    check('twin_count: one question', NC3, 1),
    (   R3 = planned(P3, _, Log3)
    ->  findall(N, ( member(round(N, _), Log3), N = library(_) ), LNs),
        check('twin_count: the library\'s concepts taken', LNs, [library(is_prime), library(count_divisors)]),
        findall(X, ( between(0, 100, X), td_twins(X, M), program_call(P3, twin_count, [X], O), O \== value(M) ), Bad3),
        check('twin_count: the program right from 0 to 100', Bad3, [])
    ;   check('twin_count derived', R3, planned)
    ),
    %% 4. (since 2.16.0) composed with no model and no library: a fold of
    %% a fold of a fold, two helpers the reasoning invents together
    reason_live_stats_reset,
    findall(fact(cumulative_prime_count, [X], value(M)),
            ( member(X, [0, 1, 2, 3, 4, 5, 6, 7, 8, 10, 12, 20, 30]), td_cumulative(X, M) ), Fs4),
    program_compose(sig(cumulative_prime_count, [n-int], int), Fs4, [ranges([range(n, 0, 100)])], R4),
    reason_live_stats(St4), memberchk(calls-NC4, St4),
    check('cumulative_prime_count: no call of the model', NC4, 0),
    (   R4 = planned(P4, _, Log4)
    ->  check('cumulative_prime_count: the rounds, two helpers', Log4,
              [round(compose(cumulative_prime_count), []), round(helper(count_for_cumulative_prime_count), []),
               round(helper(count_2_for_cumulative_prime_count), [])]),
        findall(X, ( between(0, 60, X), td_cumulative(X, M), program_call(P4, cumulative_prime_count, [X], O), O \== value(M) ), Bad4),
        check('cumulative_prime_count: the program right from 0 to 60', Bad4, [])
    ;   check('cumulative_prime_count composed', R4, planned)
    ),
    %% 5. (since 2.17.0) composed with no model: two folds that share a
    %% helper, the shared helper one round
    reason_live_stats_reset,
    findall(fact(mean_prime, [X], value(M)),
            ( member(X, [2, 3, 4, 5, 6, 7, 8, 10, 11, 12, 13, 20, 30]), td_mean_prime(X, M) ), Fs5),
    program_compose(sig(mean_prime, [n-int], int), Fs5, [ranges([range(n, 2, 100)])], R5),
    reason_live_stats(St5), memberchk(calls-NC5, St5),
    check('mean_prime: no call of the model', NC5, 0),
    (   R5 = planned(P5, _, Log5)
    ->  check('mean_prime: the rounds, three helpers, one shared', Log5,
              [round(compose(mean_prime), []), round(helper(sum_for_mean_prime), []),
               round(helper(count_for_mean_prime), []), round(helper(count_2_for_mean_prime), [])]),
        findall(X, ( between(2, 100, X), td_mean_prime(X, M), program_call(P5, mean_prime, [X], O), O \== value(M) ), Bad5),
        check('mean_prime: the program right from 2 to 100', Bad5, [])
    ;   check('mean_prime composed', R5, planned)
    ),
    %% 6. (since 2.17.0) composed with no model: a fold four folds deep,
    %% three helpers in a chain
    reason_live_stats_reset,
    findall(fact(double_cumulative_prime_count, [X], value(M)),
            ( member(X, [0, 1, 2, 3, 4, 5, 6, 7, 8, 10, 12, 20, 30]), td_double_cumulative(X, M) ), Fs6),
    program_compose(sig(double_cumulative_prime_count, [n-int], int), Fs6, [ranges([range(n, 0, 40)])], R6),
    reason_live_stats(St6), memberchk(calls-NC6, St6),
    check('double_cumulative_prime_count: no call of the model', NC6, 0),
    (   R6 = planned(P6, _, Log6)
    ->  check('double_cumulative_prime_count: the rounds, three helpers', Log6,
              [round(compose(double_cumulative_prime_count), []), round(helper(sum_for_double_cumulative_prime_count), []),
               round(helper(count_for_double_cumulative_prime_count), []), round(helper(count_2_for_double_cumulative_prime_count), [])]),
        findall(X, ( between(0, 30, X), td_double_cumulative(X, M), program_call(P6, double_cumulative_prime_count, [X], O), O \== value(M) ), Bad6),
        check('double_cumulative_prime_count: the program right from 0 to 30', Bad6, [])
    ;   check('double_cumulative_prime_count composed', R6, planned)
    ).

%% ---- concepts given (since 2.24.0) -------------------------------------------------
%%
%% The concepts one program made, given to the next derive with
%% known(Concepts): taken with no question, a round known(Name) each, and
%% nothing written. The endpoint gives a task's functions so the concepts
%% of the functions before them (coding/endpoint/derive_note.pl).

shared :-
    section('concepts given: what one program made is known to the next derive'),
    retractall(reason_live_stub(_, _, _)),
    td_stub('THE CONCEPT TO DEFINE:\nis_prime(n: int)', derive,
            ['DEFINITION: is_prime(n) is n is greater than 1 and count_divisors(n) == 2.',
             'RANGE: n is from -10000 to 10000.',
             'FACT: is_prime(1) is false.', 'FACT: is_prime(2) is true.',
             'FACT: is_prime(9) is false.', 'FACT: is_prime(7919) is true.']),
    td_stub('THE CONCEPT TO DEFINE:\ncount_divisors, a concept', derive,
            ['SIGNATURE: count_divisors(n: int) -> int',
             'DEFINITION: count_divisors(n) is the number of d from 1 to n such that n rem d is 0.',
             'RANGE: n is from -10000 to 10000.',
             'FACT: count_divisors(1) is 1.', 'FACT: count_divisors(12) is 6.', 'FACT: count_divisors(0) is 0.']),
    plan_task(is_prime, _, Text1, _),
    program_derive(Text1, [name(is_prime), probes(0), infer(false)], R1),
    ( R1 = planned(_, _, _) -> G1 = planned ; G1 = R1 ),
    check('is_prime made', G1, planned),
    program_derive_concepts(Cs1),
    findall(N1, member(concept(N1, _, _, _, _, _), Cs1), Ns1),
    check('its concepts, the function first', Ns1, [is_prime, count_divisors]),
    (   memberchk(concept(is_prime, _, L1, _, _, F1), Cs1)
    ->  length(F1, NF1), G1b = L1-NF1
    ;   G1b = Cs1
    ),
    check('a concept keeps its line and its facts', G1b,
          'is_prime(n) is n is greater than 1 and count_divisors(n) == 2.'-4),
    %% 2. twin_count with them known: one question, both taken
    retractall(reason_live_stub(_, _, _)),
    Text2 = 'twin_count(n: int) -> int: the number of v from 2 to n such that v and v + 2 are both prime. n is at least 0.',
    dv_sig_probe_calls(sig(twin_count, [n-int], int), Asked),
    findall(L, ( member(call(_, [X]), Asked), td_twins(X, M), format(atom(L), 'OUTCOME: twin_count(~w) is ~w.', [X, M]) ), OLs),
    append(['DEFINITION: twin_count(n) is the number of v from 2 to n such that is_prime(v) and is_prime(v + 2).', 'RANGE: n is from 0 to 100.',
            'FACT: twin_count(0) is 0.', 'FACT: twin_count(3) is 1.', 'FACT: twin_count(5) is 2.', 'FACT: twin_count(10) is 2.',
            'FACT: twin_count(20) is 4.', 'FACT: twin_count(50) is 6.', 'FACT: twin_count(100) is 8.'], OLs, Lines2),
    td_stub('THE CONCEPT TO DEFINE:\ntwin_count(n: int) -> int', derive, Lines2),
    reason_live_stats_reset,
    program_derive(Text2, [name(tw), known(Cs1)], R2),
    reason_live_stats(St2), memberchk(calls-NC2, St2),
    check('twin_count: one question', NC2, 1),
    (   R2 = planned(P2, _, Log2)
    ->  findall(N, ( member(round(N, _), Log2), N = known(_) ), KNs),
        check('twin_count: the concepts given, taken', KNs, [known(is_prime), known(count_divisors)]),
        findall(X, ( between(0, 100, X), td_twins(X, M), program_call(P2, twin_count, [X], O), O \== value(M) ), Bad2),
        check('twin_count: the program right from 0 to 100', Bad2, [])
    ;   check('twin_count derived', R2, planned)
    ),
    program_derive_concepts(Cs2),
    findall(N2, member(concept(N2, _, _, _, _, _), Cs2), Ns2),
    check('twin_count\'s concepts: its own and the two it took', Ns2, [twin_count, is_prime, count_divisors]),
    %% 3. the concept named as the task's function is not taken: is_prime
    %% asked again, count_divisors taken
    retractall(reason_live_stub(_, _, _)),
    td_stub('THE CONCEPT TO DEFINE:\nis_prime(n: int)', derive,
            ['DEFINITION: is_prime(n) is n is greater than 1 and count_divisors(n) == 2.',
             'RANGE: n is from -10000 to 10000.',
             'FACT: is_prime(1) is false.', 'FACT: is_prime(2) is true.',
             'FACT: is_prime(9) is false.', 'FACT: is_prime(7919) is true.']),
    reason_live_stats_reset,
    program_derive(Text1, [name(is_prime), probes(0), infer(false), known(Cs1)], R3),
    reason_live_stats(St3), memberchk(calls-NC3, St3),
    (   R3 = planned(_, _, Log3)
    ->  findall(N, ( member(round(N, _), Log3), N = known(_) ), KNs3),
        G3 = NC3-KNs3
    ;   G3 = R3
    ),
    check('the task\'s own function asked again, the rest taken', G3, 1-[known(count_divisors)]),
    %% 4. a derive that made nothing gives no concepts
    retractall(reason_live_stub(_, _, _)),
    td_stub('THE CONCEPT TO DEFINE:\nnothing_here', derive, ['no lines']),
    program_derive('half(n: int) -> int: n divided by two.', [name(half), probes(0), known(Cs1)], R4),
    program_derive_concepts(Cs4),
    ( R4 = failed(_, _) -> G4 = failed-Cs4 ; G4 = R4 ),
    check('a derive that failed: no concepts', G4, failed-[]),
    retractall(reason_live_stub(_, _, _)).

lifted :-
    section('a count or a fold inside a formula: a helper the reasoning names'),
    retractall(reason_live_stub(_, _, _)),
    %% 1. the reply a live model gave: the count inside the formula
    td_stub('THE CONCEPT TO DEFINE:\nis_prime(n: int)', derive,
            ['DEFINITION: is_prime(n) is n >= 2 and (the number of v from 2 to n - 1 such that n rem v == 0) == 0.',
             'RANGE: n is from -1000 to 1000.',
             'FACT: is_prime(1) is false.', 'FACT: is_prime(2) is true.',
             'FACT: is_prime(9) is false.', 'FACT: is_prime(97) is true.']),
    reason_live_stats_reset,
    program_derive('is_prime(n: int) -> bool: true when n is a prime number.', [name(is_prime), probes(0), infer(false)], R1),
    reason_live_stats(St1), memberchk(calls-NC1, St1),
    check('is_prime: one question', NC1, 1),
    (   R1 = planned(P1, _, Log1)
    ->  findall(N, member(round(N, _), Log1), Rs1),
        check('is_prime: the helper named in the rounds', Rs1, [derive(is_prime), lifted(count_for_is_prime)]),
        findall(X, ( between(-5, 200, X), program_call(P1, is_prime, [X], O),
                     ( td_prime(X) -> W = value(true) ; W = value(false) ), O \== W ), Bad1),
        check('is_prime: the program right from -5 to 200', Bad1, [])
    ;   check('is_prime derived', R1, planned)
    ),
    program_derive_concepts(Cs1),
    (   memberchk(concept(is_prime, _, L1, _, _, _), Cs1),
        memberchk(concept(count_for_is_prime, S1, H1, _, Rg1, F1), Cs1)
    ->  G1 = L1-S1-H1-Rg1-F1
    ;   G1 = Cs1
    ),
    check('is_prime: the line calls the helper; the helper takes n\'s range, no facts', G1,
          'is_prime(n) is n >= 2 and count_for_is_prime(n) == 0.'-sig(count_for_is_prime, [n-int], int)
          -'count_for_is_prime(n) is the number of v from 2 to n - 1 such that n rem v == 0'-[range(n, -1000, 1000)]-[]),
    %% 2. a fold inside a fold inside a formula: two helpers, the inner
    %% one's range the outer loop's
    retractall(reason_live_stub(_, _, _)),
    findall(L, ( member(X, [1, 2, 5, 10, 20]), td_sigma(X, Y), format(atom(L), 'FACT: f(~w) is ~w.', [X, Y]) ), Fs2),
    td_stub('THE CONCEPT TO DEFINE:\nf(n: int)', derive,
            ['DEFINITION: f(n) is (the sum of (the number of d from 1 to v such that v rem d == 0) for v from 1 to n) + 1.',
             'RANGE: n is from 0 to 300.'|Fs2]),
    program_derive('f(n: int) -> int: one more than the sum of the numbers of divisors from 1 to n.', [name(f), probes(0), infer(false)], R2),
    (   R2 = planned(P2, _, Log2)
    ->  findall(N, member(round(N, _), Log2), Rs2),
        check('f: the two helpers named, the inner one first', Rs2, [derive(f), lifted(count_for_f), lifted(sum_for_f)]),
        findall(X, ( between(0, 100, X), td_sigma(X, W), program_call(P2, f, [X], O), O \== value(W) ), Bad2),
        check('f: the program right from 0 to 100', Bad2, [])
    ;   check('f derived', R2, planned)
    ),
    program_derive_concepts(Cs2),
    findall(N-Rg, member(concept(N, _, _, _, Rg, _), Cs2), NRs2),
    check('f: the ranges, the inner one from its loop', NRs2,
          [f-[range(n, 0, 300)], sum_for_f-[range(n, 0, 300)], count_for_f-[range(v, 1, 300)]]),
    %% 3. the forms, read alone
    forall(member(Case-Want, [
        lf(g, 'g(xs) is (true when get(xs, i) > 0 for every i from 0 to len(xs) - 1) and len(xs) > 0', [xs-'list(int)'], bool)
          -('g(xs) is all_for_g(xs) and len(xs) > 0'-[all_for_g-sig(all_for_g, [xs-'list(int)'], bool)]),
        lf(h, 'h(n) is (the number of v from 1 to n such that v rem 2 == 0) - (the number of v from 1 to n such that v rem 3 == 0)', [n-int], int)
          -('h(n) is count_for_h(n) - count_2_for_h(n)'-[count_for_h-sig(count_for_h, [n-int], int), count_2_for_h-sig(count_2_for_h, [n-int], int)]),
        lf(m, 'm(x, n) is (the sum of x * v for v from 1 to n) / 2.0', [x-float, n-int], float)
          -('m(x, n) is sum_for_m(x, n) / 2.0'-[sum_for_m-sig(sum_for_m, [x-float, n-int], float)]),
        lf(q, 'q(n) is (the least v from 2 to n such that n rem v == 0, or n if there is none) + 0', [n-int], int)
          -('q(n) is first_for_q(n) + 0'-[first_for_q-sig(first_for_q, [n-int], int)]),
        lf(w, 'w(xs) is (the list of get(xs, i) * 2 for i from 0 to len(xs) - 1)', [xs-'list(int)'], 'list(int)')
          -('w(xs) is list_for_w(xs)'-[list_for_w-sig(list_for_w, [xs-'list(int)'], 'list(int)')]),
        lf(k, 'k(n) is (n + 1) * 2', [n-int], int)-('k(n) is (n + 1) * 2'-[]),
        %% the helper's type is its term's (3.1.0: an element of a list of floats
        %% or strings and a quotient were ints, and a text a `str', no type)
        lf(a, 'a(xs) is (the sum of xs[v] for v from 0 to len(xs) - 1) / len(xs)', [xs-'list(float)'], float)
          -('a(xs) is sum_for_a(xs) / len(xs)'-[sum_for_a-sig(sum_for_a, [xs-'list(float)'], float)]),
        lf(b, 'b(n) is 2.0 * (the sum of 1 / v for v from 1 to n)', [n-int], float)
          -('b(n) is 2.0 * sum_for_b(n)'-[sum_for_b-sig(sum_for_b, [n-int], float)]),
        lf(c, 'c(xs) is 1.5 + (the greatest of len(xs) - v for v from 1 to len(xs), starting from 0)', [xs-'list(float)'], float)
          -('c(xs) is 1.5 + greatest_for_c(xs)'-[greatest_for_c-sig(greatest_for_c, [xs-'list(float)'], int)]),
        lf(d, 'd(xs) is (the text of xs[v] for v from 0 to len(xs) - 1) + (the list of xs[v] for v from 0 to len(xs) - 1)[0]', [xs-'list(string)'], string)
          -('d(xs) is text_for_d(xs) + list_for_d(xs)[0]'-[text_for_d-sig(text_for_d, [xs-'list(string)'], string), list_for_d-sig(list_for_d, [xs-'list(string)'], 'list(string)')]),
        lf(t, 't(xs) is 1.0 + (the greatest of (the sum of xs[i] for i from 0 to v) for v from 0 to len(xs) - 1, starting from xs[0])', [xs-'list(float)'], float)
          -('t(xs) is 1.0 + greatest_for_t(xs)'-[sum_for_t-sig(sum_for_t, [xs-'list(float)', v-int], float), greatest_for_t-sig(greatest_for_t, [xs-'list(float)'], float)]),
        lf(u, 'u(xs) is (the list of (the list of xs[v] + str(i) for i from 0 to 1) for v from 0 to len(xs) - 1)[0][0]', [xs-'list(string)'], string)
          -('u(xs) is list_2_for_u(xs)[0][0]'-[list_for_u-sig(list_for_u, [xs-'list(string)', v-int], 'list(string)'), list_2_for_u-sig(list_2_for_u, [xs-'list(string)'], 'list(list(string))')]),
        lf(e, 'e(n) is (the sum of part(v) for v from 1 to n) + 1', [n-int], int)
          -('e(n) is sum_for_e(n) + 1'-[sum_for_e-sig(sum_for_e, [n-int], int)]),
        lf(s, 's(t) is t == "(the number of v from 1 to 2 such that true)"', [t-str], bool)
          -('s(t) is t == "(the number of v from 1 to 2 such that true)"'-[])]),
           (   Case = lf(Nm, Line, Ps, T),
               (   dv_lift(Line, sig(Nm, Ps, T), Line1, Hs)
               ->  findall(HN-HS, member(h(HN, HS, _), Hs), HNs), Got = Line1-HNs
               ;   Got = failed
               ),
               format(atom(What), '~w: a form in parentheses read', [Nm]),
               check(What, Got, Want)
           )),
    td_run('mean(xs: list(float)) -> float: the mean of xs, 0.0 for no number.', [],
           [stub('THE CONCEPT TO DEFINE:\nmean(', derive,
                 ['DEFINITION: mean(xs) is 0.0 when len(xs) == 0, and (the sum of xs[v] for v from 0 to len(xs) - 1) / len(xs) otherwise.',
                  'FACT: mean([]) is 0.0.', 'FACT: mean([1.0, 2.0]) is 1.5.'])], R5),
    td_gives(R5, mean, [[1.5, 2.0, 4.0]], O5),
    check('the mean of a list of floats is made from one answer', O5, value(2.5)),
    %% a new concept that a form in parentheses alone names is a new concept
    %% like another (3.1.0: it was asked of nobody, and its part not read)
    Prices = 'total_price(xs: list(float)) -> float: the prices of xs with the tax, and 0.5 for the bag.',
    Total = ['DEFINITION: total_price(xs) is (the sum of with_tax(xs[v]) for v from 0 to len(xs) - 1) + 0.5.', 'RANGE: xs is from 0 to 20.',
             'FACT: total_price([]) is 0.5.', 'FACT: total_price([1.0]) is 2.5.'],
    Tax = ['SIGNATURE: with_tax(p: float) -> float', 'DEFINITION: with_tax(p) is 0.0 when p < 0.0, 2000.0 when p > 1000.0, and p * 2.0 otherwise.', 'FACT: with_tax(1.0) is 2.0.', 'FACT: with_tax(2.5) is 5.0.'],
    append(Total, ['CONCEPT: with_tax'|Tax], Both),
    td_run(Prices, [], [stub('THE CONCEPT TO DEFINE:\ntotal_price(', derive, Both)], R6),
    td_gives(R6, total_price, [[1.0, 4.0]], O6), td_rounds(R6, W6),
    check('a concept that a form alone names, defined in the same answer: a float, and so the sum is one', O6-W6, value(10.5)-[derive(total_price), lifted(sum_for_total_price), given(with_tax)]),
    td_run(Prices, [], [stub('THE CONCEPT TO DEFINE:\ntotal_price(', derive, Total), stub('THE CONCEPT TO DEFINE:\nwith_tax', derive, Tax)], R7),
    td_gives(R7, total_price, [[1.0, 4.0]], O7), td_rounds(R7, W7),
    check('and one that the answer leaves out is asked next', O7-W7, value(10.5)-[derive(total_price), lifted(sum_for_total_price), derive(with_tax)]),
    %% the model's definition put aside for the reasoning's keeps its helper
    %% for the day it comes back (3.1.0: the model was asked what
    %% count_for_odd_sum is, a name that it had never written)
    td_run('odd_sum(n: int) -> int: a sum.', [infer(true), probes(1), repairs(0)],
           [stub('THE CONCEPT TO DEFINE:\nodd_sum(', derive,
                 ['DEFINITION: odd_sum(n) is (the number of v from 1 to n such that v rem 7 == 3) * 2 + n + 1.', 'RANGE: n is from 0 to 1000.',
                  'FACT: odd_sum(1) is 2.', 'FACT: odd_sum(2) is 4.', 'FACT: odd_sum(3) is 6.', 'FACT: odd_sum(10) is 20.']),
            stub('THE QUESTION:', derive_probe, ['FACT: odd_sum(100) is 201.', 'FACT: odd_sum(150) is 301.', 'FACT: odd_sum(30) is 61.', 'FACT: odd_sum(45) is 91.'])], R8),
    td_rounds(R8, W8), ( append(_, [switch(odd_sum), Next|_], W8) -> true ; Next = W8 ),
    check('a switch back to the model\'s definition has its helper', Next, check),
    %% 4. a form written without its parentheses: the fault says how
    (   dv_formula_fault('n >= 2 and the number of v from 2 to n such that n rem v == 0 == 0', F4),
        sub_atom(F4, _, _, _, 'is written in parentheses')
    ->  G4 = said
    ;   G4 = not_said
    ),
    check('a count without its parentheses: the fault says how to write it', G4, said),
    retractall(reason_live_stub(_, _, _)).

iteration_start :-
    section('an iteration whose start, update or result is a form: a helper the reasoning names'),
    retractall(reason_live_stub(_, _, _)),
    %% 1. a state's start that is a list
    td_stub('THE CONCEPT TO DEFINE:\ncount_even(n: int)', derive,
            ['DEFINITION: count_even(n) is Start with flags = the list of i rem 2 == 0 for i from 0 to n, i = 0, c = 0. While i <= n, c becomes if get(flags, i) then c + 1 else c, i becomes i + 1. count_even(n) is c.',
             'RANGE: n is from -10 to 1000.',
             'FACT: count_even(0) is 1.', 'FACT: count_even(1) is 1.', 'FACT: count_even(4) is 3.',
             'FACT: count_even(10) is 6.', 'FACT: count_even(-3) is 0.']),
    reason_live_stats_reset,
    program_derive('count_even(n: int) -> int: the number of even numbers from 0 to n.', [name(count_even), probes(0), infer(false)], R1),
    reason_live_stats(St1), memberchk(calls-NC1, St1),
    check('count_even: one question', NC1, 1),
    (   R1 = planned(P1, _, Log1)
    ->  findall(N, member(round(N, _), Log1), Rs1),
        check('count_even: the helper named in the rounds', Rs1, [derive(count_even), lifted(list_for_count_even)]),
        findall(X, ( between(-5, 200, X), td_count_even(X, W), program_call(P1, count_even, [X], O), O \== value(W) ), Bad1),
        check('count_even: the program right from -5 to 200', Bad1, [])
    ;   check('count_even derived', R1, planned)
    ),
    program_derive_concepts(Cs1),
    (   memberchk(concept(list_for_count_even, S1, _, _, Rg1, _), Cs1) -> G1 = S1-Rg1 ; G1 = Cs1 ),
    check('count_even: the helper a list of truths, n\'s range', G1,
          sig(list_for_count_even, [n-int], 'list(bool)')-[range(n, -10, 1000)]),
    %% 2. the parts, read alone
    forall(member(Case-Want, [
        it(f, 'Start with s = the sum of v for v from 1 to n, k = 0. While k < 3, s becomes s + k, k becomes k + 1. f(n) is s.')
          -('Start with s = sum_for_f(n), k = 0. While k < 3, s becomes s + k, k becomes k + 1. f(n) is s.'-[sum_for_f]),
        it(g, 'g(n) is Start with x = 0, y = 1. While x < n, x becomes x + the number of v from 1 to y such that true, y becomes y + 1. g(n) is the sum of v for v from 1 to n.')
          -('g(n) is Start with x = 0, y = 1. While x < n, x becomes x + the number of v from 1 to y such that true, y becomes y + 1. g(n) is sum_for_g(n).'-[sum_for_g]),
        it(h, 'h(n) is Start with x = the least v from 2 to n such that n rem v == 0, or n if there is none, y = 1. While y < 2, y becomes y + 1. h(n) is x.')
          -('h(n) is Start with x = first_for_h(n), y = 1. While y < 2, y becomes y + 1. h(n) is x.'-[first_for_h]),
        it(k, 'k(n) is Start with x = 0. While x < n, x becomes the number of v from 1 to x such that true. k(n) is x.')
          -('k(n) is Start with x = 0. While x < n, x becomes the number of v from 1 to x such that true. k(n) is x.'-[]),
        it(m, 'm(n) is Start with x = 0. While x < n, x becomes x + 1, and y becomes the number of v from 1 to n such that true. m(n) is x.')
          -('m(n) is Start with x = 0. While x < n, x becomes x + 1, and y becomes count_for_m(n). m(n) is x.'-[count_for_m])]),
           (   Case = it(Nm, Line),
               (   dv_lift(Line, sig(Nm, [n-int], int), Line1, Hs)
               ->  findall(HN, member(h(HN, _, _), Hs), HNs), Got = Line1-HNs
               ;   Got = failed
               ),
               format(atom(What), '~w: the iteration\'s parts read', [Nm]),
               check(What, Got, Want)
           )),
    %% 3. a form that reads a state is left, and its fault says how
    (   dv_definition('k(n) is Start with x = 0. While x < n, x becomes the number of v from 1 to x such that true. k(n) is x.',
                      sig(k, [n-int], int), _, _, [F3]),
        sub_atom(F3, _, _, _, 'is written in parentheses')
    ->  G3 = said
    ;   G3 = not_said
    ),
    check('a form that reads a state: the fault says how to write it', G3, said),
    retractall(reason_live_stub(_, _, _)).

rebuilt :-
    section('a program built again from concepts already made, with no model'),
    retractall(reason_live_stub(_, _, _)),
    CP = concept(count_primes, sig(count_primes, [n-int], int),
                 'count_primes(n) is the number of v from 2 to n such that is_prime(v).', [],
                 [range(n, -100, 100)],
                 [fact(count_primes, [1], value(0)), fact(count_primes, [2], value(1)),
                  fact(count_primes, [10], value(4)), fact(count_primes, [30], value(10)),
                  fact(count_primes, [100], value(25))]),
    IP = concept(is_prime, sig(is_prime, [n-int], bool),
                 'is_prime(n) is n is greater than 1 and count_divisors(n) == 2.', [],
                 [range(n, -10000, 10000)],
                 [fact(is_prime, [1], value(false)), fact(is_prime, [2], value(true)),
                  fact(is_prime, [9], value(false)), fact(is_prime, [7919], value(true))]),
    CD = concept(count_divisors, sig(count_divisors, [n-int], int),
                 'count_divisors(n) is the number of d from 1 to n such that n rem d is 0.', [],
                 [range(n, -10000, 10000)],
                 [fact(count_divisors, [1], value(1)), fact(count_divisors, [12], value(6)),
                  fact(count_divisors, [0], value(0))]),
    %% 1. the concepts hold: the program, and what it reaches
    reason_live_stats_reset,
    program_rebuild(count_primes, [CP, IP, CD], [], R1),
    reason_live_stats(St1), memberchk(calls-NC1, St1),
    (   R1 = planned(P1, _, Reached1)
    ->  findall(N, member(concept(N, _, _, _, _, _), Reached1), Ns1),
        findall(X, ( between(0, 100, X), td_count_primes(X, W), program_call(P1, count_primes, [X], O), O \== value(W) ), Bad1),
        G1 = NC1-Ns1-Bad1
    ;   G1 = R1
    ),
    check('built again: no question, the root first, the program right from 0 to 100', G1,
          0-[count_primes, is_prime, count_divisors]-[]),
    %% 2. an is_prime its own facts hold and count_primes's do not
    IPw = concept(is_prime, sig(is_prime, [n-int], bool), 'is_prime(n) is n > 1.', [],
                  [range(n, -10000, 10000)],
                  [fact(is_prime, [1], value(false)), fact(is_prime, [2], value(true)), fact(is_prime, [3], value(true))]),
    program_rebuild(count_primes, [CP, IPw], [], R2),
    ( R2 = failed([_|_]) -> G2 = failed ; G2 = R2 ),
    check('a concept the root\'s facts do not hold: failed, with the faults', G2, failed),
    %% 3. no root among the concepts
    program_rebuild(count_primes, [IP, CD], [], R3),
    ( R3 = failed(_) -> G3 = failed ; G3 = R3 ),
    check('no root among the concepts: failed', G3, failed).

end_case :-
    section('a case that writes out the outcomes at the range\'s end: refused'),
    retractall(reason_live_stub(_, _, _)),
    td_stub('THE CONCEPT TO DEFINE:\ntri(n: int)', derive,
            ['DEFINITION: tri(n) is 0 when n < 1, 2305843008139952128 when n >= 2147483647, 2305843005992468481 when n >= 2147483646, and the sum of v for v from 1 to n otherwise.',
             'RANGE: n is from 0 to 2147483647.',
             'FACT: tri(0) is 0.', 'FACT: tri(1) is 1.', 'FACT: tri(4) is 10.', 'FACT: tri(10) is 55.']),
    td_stub('YOUR LAST ANSWER', derive_repair,
            ['DEFINITION: tri(n) is 0 when n < 1, and n * (n + 1) quot 2 otherwise.',
             'RANGE: n is from 0 to 2147483647.',
             'FACT: tri(0) is 0.', 'FACT: tri(1) is 1.', 'FACT: tri(4) is 10.', 'FACT: tri(10) is 55.']),
    program_derive('tri(n: int) -> int: the sum of the integers from 1 to n.', [name(tri), probes(0), infer(false)], R),
    (   R = planned(P, _, Log)
    ->  findall(N-NF, ( member(round(N, Fs), Log), length(Fs, NF) ), Rs),
        %% the DEFINITION line alone is asked for first; nothing replies to
        %% it here, and the log says so (3.1.0: that question was in no log)
        check('the two cases refused, the definition asked again', Rs, [derive(tri)-2, derive_definition_fix(tri)-1, derive_repair(tri)-0]),
        (   Log = [round(_, [F1|_])|_], sub_atom(F1, 0, _, _, 'DEFINITION: the case `2305843008139952128 when n >= 2147483647\' holds at no fact\'s input but at an end of the range')
        ->  G1 = said
        ;   G1 = Log
        ),
        check('the fault names the case', G1, said),
        findall(X, ( member(X, [0, 1, 4, 10, 1000, 2147483646, 2147483647]), W is X * (X + 1) // 2,
                     program_call(P, tri, [X], O), O \== value(W) ), Bad),
        check('the program right at the facts and at the range\'s end', Bad, [])
    ;   check('tri derived', R, planned)
    ),
    %% the forms read alone: the faults of each
    Fs2 = [fact(count_primes, [1], value(0)), fact(count_primes, [2], value(1)),
           fact(count_primes, [10], value(4)), fact(count_primes, [100], value(25))],
    findall(NF2, ( member(L2-Rg2, [
        'count_primes(n) is 0 when n < 2, 105097565 when n >= 2147483647, 105097564 when n >= 2147483646, and count_primes_slow(n) otherwise.'-[range(n, 0, 2147483647)],
        'count_primes(n) is 0 when n < 2, 105097565 when n >= 2147483647, and count_primes_slow(n) otherwise.'-[],
        'count_primes(n) is -1 when n < 0, and count_primes_slow(n) otherwise.'-[range(n, -100, 100)],
        'count_primes(n) is 0 when n < 2, 1 when n == 2, and count_primes_slow(n) otherwise.'-[range(n, -100, 100)],
        'count_primes(n) is 99 when n > 1000, and count_primes_slow(n) otherwise.'-[range(n, -100, 100)],
        'count_primes(n) is 99 when n > 50, and count_primes_slow(n) otherwise.'-[range(n, -100, 1000)],
        'count_primes(n) is 99 when is_big(n), and count_primes_slow(n) otherwise.'-[range(n, -100, 1000)],
        'count_primes(n) is the number of v from 2 to n such that is_prime(v).'-[]]),
                   dv_end_case_faults(L2, sig(count_primes, [n-int], int), Fs2, Rg2, F2s),
                   length(F2s, NF2) ),
            NFs2),
    check('the forms: two such cases, one with no RANGE (an int\'s end), and six that are none', NFs2, [2, 1, 0, 0, 0, 0, 0, 0]),
    retractall(reason_live_stub(_, _, _)).

td_count_even(N, C) :- ( N < 0 -> C = 0 ; C is N // 2 + 1 ).

td_sigma(N, S) :-
    aggregate_all(sum(C), ( between(1, N, V), aggregate_all(count, ( between(1, V, D), V mod D =:= 0 ), C) ), S0),
    S is S0 + 1.

td_cumulative(N, S) :- aggregate_all(sum(C), ( between(1, N, V), td_count_primes(V, C) ), S).

td_double_cumulative(N, S) :- aggregate_all(sum(C), ( between(1, N, V), td_cumulative(V, C) ), S).

td_mean_prime(N, M) :-
    aggregate_all(count, ( between(2, N, W), td_prime(W) ), C),
    aggregate_all(sum(W), ( between(2, N, W), td_prime(W) ), S),
    M is S // C.

td_twins(N, C) :-
    aggregate_all(count, ( between(2, N, V), td_prime(V), V2 is V + 2, td_prime(V2) ), C).

td_prime(V) :- V > 1, \+ ( between(2, V, D), D * D =< V, V mod D =:= 0 ).

fold_of_fold :-
    section('a fold of a fold, a helper of one parameter the reasoning names and defines'),
    retractall(reason_live_stub(_, _, _)),
    Text = 'count_primes(n: int) -> int: the number of primes from 2 to n. n is at least 0.',
    dv_sig_probe_calls(sig(count_primes, [n-int], int), Asked),
    findall(L, ( member(call(_, [X]), Asked), td_count_primes(X, M), format(atom(L), 'OUTCOME: count_primes(~w) is ~w.', [X, M]) ), OLs),
    append(['DEFINITION: count_primes(n) is the number of v from 2 to n such that is_prime(v).', 'RANGE: n is from 0 to 100.',
            'FACT: count_primes(0) is 0.', 'FACT: count_primes(1) is 0.', 'FACT: count_primes(2) is 1.',
            'FACT: count_primes(3) is 2.', 'FACT: count_primes(10) is 4.', 'FACT: count_primes(20) is 8.',
            'FACT: count_primes(30) is 10.', 'FACT: count_primes(100) is 25.'], OLs, Lines),
    td_stub('THE CONCEPT TO DEFINE:\ncount_primes(n: int) -> int', derive, Lines),
    reason_live_stats_reset,
    program_derive(Text, [name(cp)], R),
    reason_live_stats(St), memberchk(calls-NC, St),
    (   R = planned(P, Sheets, Log)
    ->  findall(N, member(round(N, _), Log), Ns),
        check('count_primes: the rounds: the reasoning\'s definition and its helper', Ns,
              [derive(count_primes), infer(count_primes), helper(count_for_count_primes), probe]),
        check('count_primes: one question', NC, 1),
        findall(F, member(sheet(F, _, _, _, _, _, _), Sheets), Fs0), msort(Fs0, Fs),
        check('count_primes: the functions, no is_prime', Fs, [count_for_count_primes, count_primes]),
        findall(X, ( between(0, 100, X), td_count_primes(X, M), program_call(P, count_primes, [X], O), O \== value(M) ), Bad),
        check('count_primes: the program right from 0 to 100', Bad, [])
    ;   check('count_primes derived with a fold of a fold', R, planned)
    ).

td_count_primes(X, C) :-
    aggregate_all(count, ( between(2, X, V), \+ ( between(2, V, D), D * D =< V, V mod D =:= 0 ) ), C).

td_mean_divisor(X, M) :-
    aggregate_all(sum(D), ( between(1, X, D), X mod D =:= 0 ), S),
    aggregate_all(count, ( between(1, X, D), X mod D =:= 0 ), C),
    M is S // C.

td_perfect(X, B) :-
    (   X > 0, aggregate_all(sum(D), ( between(1, X, D), D < X, X mod D =:= 0 ), X) -> B = true ; B = false ).

%% ---- a tree: nine concepts ---------------------------------------------------------
%%
%% A binary search tree as a list of nodes [key, left, right], -1 for no
%% child, the root at 0: the task names one function, and its definition
%% and theirs name the eight others (the calls of one definition are asked
%% in the order of their names).

tree :-
    section('a binary search tree: nine concepts, found one by one'),
    retractall(reason_live_stub(_, _, _)),
    td_bst_stubs,
    td_bst_task(Text),
    reason_live_stats_reset,
    program_derive(Text, [name(bst), probes(0), infer(false)], R),
    (   R = planned(P, Sheets, Log)
    ->  findall(N, member(round(derive(N), _), Log), Ns),
        check('the concepts, in the order the reasoning found them', Ns,
              [bst_levels, bst_insert, tree_levels, attach, next_node, stops_at, children_of, keys_of, kids]),
        findall(N, ( member(round(_, Fs), Log), Fs \== [], N = x ), Faulted),
        check('no question answered with a fault', Faulted, []),
        length(Sheets, NS),
        check('nine sheets', NS, 9),
        td_bst_calls(Calls),
        findall(K, ( member(call(F, A), Calls), program_call(P, F, A, [steps(5000000)], O),
                     A = [Ks], td_bst_levels(Ks, Want), O \== value(Want), K = Ks ), Bad),
        length(Calls, NC),
        format(atom(L), 'the program\'s levels are a Prolog tree\'s, over ~d key lists', [NC]),
        check(L, Bad, []),
        nb_setval('$td_bst', P)
    ;   nb_setval('$td_bst', none),
        check('the tree derived', R, planned)
    ).

td_bst_task('bst_levels(keys: list(int)) -> list(list(int)): insert the keys in their order into a binary search tree that is empty at the start (a key that is already in the tree leaves it as it is), and give the keys level by level: the first level the root\'s key, each level its keys from left to right.').

td_bst_stubs :-
    td_stub('THE CONCEPT TO DEFINE:\nbst_levels(keys: list(int))', derive,
            ['DEFINITION: Start with tree = [], i = 0. While i < len(keys), tree becomes bst_insert(tree, keys[i]), i becomes i + 1. bst_levels(keys) is tree_levels(tree).',
             'RANGE: keys is from 0 to 20.',
             'FACT: bst_levels([]) is [].', 'FACT: bst_levels([2, 1, 3]) is [[2], [1, 3]].',
             'FACT: bst_levels([1, 2, 3]) is [[1], [2], [3]].', 'FACT: bst_levels([5, 3, 8, 3]) is [[5], [3, 8]].']),
    td_stub('THE CONCEPT TO DEFINE:\nbst_insert, a concept', derive,
            ['SIGNATURE: bst_insert(nodes: list(list(int)), key: int) -> list(list(int))',
             'DEFINITION: Start with tree = nodes, cur = 0, done = len(nodes) == 0. While not done, tree becomes attach(tree, cur, key), cur becomes next_node(tree, cur, key), done becomes stops_at(tree, cur, key). bst_insert(nodes, key) is (if len(nodes) == 0 then [[key, -1, -1]] else tree).',
             'FACT: bst_insert([], 5) is [[5, -1, -1]].',
             'FACT: bst_insert([[5, -1, -1]], 3) is [[5, 1, -1], [3, -1, -1]].',
             'FACT: bst_insert([[5, 1, -1], [3, -1, -1]], 4) is [[5, 1, -1], [3, -1, 2], [4, -1, -1]].',
             'FACT: bst_insert([[5, -1, -1]], 5) is [[5, -1, -1]].']),
    td_stub('THE CONCEPT TO DEFINE:\ntree_levels, a concept', derive,
            ['SIGNATURE: tree_levels(nodes: list(list(int))) -> list(list(int))',
             'DEFINITION: Start with levels = [], frontier = (if len(nodes) == 0 then [] else [0]). While len(frontier) > 0, levels becomes append(levels, keys_of(nodes, frontier)), frontier becomes children_of(nodes, frontier). tree_levels(nodes) is levels.',
             'FACT: tree_levels([]) is [].', 'FACT: tree_levels([[5, 1, 2], [3, -1, -1], [8, -1, -1]]) is [[5], [3, 8]].']),
    td_stub('THE CONCEPT TO DEFINE:\nattach, a concept', derive,
            ['SIGNATURE: attach(t: list(list(int)), c: int, k: int) -> list(list(int))',
             'DEFINITION: attach(t, c, k) is set(append(t, [k, -1, -1]), c, [t[c][0], len(t), t[c][2]]) when k < t[c][0] and t[c][1] == -1, set(append(t, [k, -1, -1]), c, [t[c][0], t[c][1], len(t)]) when k > t[c][0] and t[c][2] == -1, and t otherwise.',
             'FACT: attach([[5, -1, -1]], 0, 3) is [[5, 1, -1], [3, -1, -1]].',
             'FACT: attach([[5, -1, -1]], 0, 8) is [[5, -1, 1], [8, -1, -1]].',
             'FACT: attach([[5, 1, -1], [3, -1, -1]], 0, 4) is [[5, 1, -1], [3, -1, -1]].']),
    td_stub('THE CONCEPT TO DEFINE:\nnext_node, a concept', derive,
            ['SIGNATURE: next_node(t: list(list(int)), c: int, k: int) -> int',
             'DEFINITION: next_node(t, c, k) is t[c][1] when k < t[c][0], t[c][2] when k > t[c][0], and c otherwise.',
             'FACT: next_node([[5, 1, -1], [3, -1, -1]], 0, 4) is 1.',
             'FACT: next_node([[5, 1, -1], [3, -1, -1]], 0, 5) is 0.',
             'FACT: next_node([[5, 1, -1], [3, -1, -1]], 0, 9) is -1.']),
    td_stub('THE CONCEPT TO DEFINE:\nstops_at, a concept', derive,
            ['SIGNATURE: stops_at(t: list(list(int)), c: int, k: int) -> bool',
             'DEFINITION: stops_at(t, c, k) is k == t[c][0] or (k < t[c][0] and t[c][1] == -1) or (k > t[c][0] and t[c][2] == -1).',
             'FACT: stops_at([[5, 1, -1], [3, -1, -1]], 0, 4) is false.',
             'FACT: stops_at([[5, 1, -1], [3, -1, -1]], 0, 5) is true.',
             'FACT: stops_at([[5, 1, -1], [3, -1, -1]], 0, 9) is true.']),
    td_stub('THE CONCEPT TO DEFINE:\nkeys_of, a concept', derive,
            ['SIGNATURE: keys_of(nodes: list(list(int)), ids: list(int)) -> list(int)',
             'DEFINITION: keys_of(nodes, ids) is the list of nodes[ids[i]][0] for i from 0 to len(ids) - 1.',
             'FACT: keys_of([[5, 1, 2], [3, -1, -1], [8, -1, -1]], [1, 2]) is [3, 8].',
             'FACT: keys_of([[5, 1, 2], [3, -1, -1], [8, -1, -1]], []) is [].']),
    td_stub('THE CONCEPT TO DEFINE:\nchildren_of, a concept', derive,
            ['SIGNATURE: children_of(nodes: list(list(int)), ids: list(int)) -> list(int)',
             'DEFINITION: children_of(nodes, ids) is the sum of kids(nodes, ids[i]) for i from 0 to len(ids) - 1, starting from [].',
             'FACT: children_of([[5, 1, 2], [3, -1, -1], [8, -1, -1]], [0]) is [1, 2].',
             'FACT: children_of([[5, 1, 2], [3, -1, -1], [8, -1, -1]], [1, 2]) is [].']),
    td_stub('THE CONCEPT TO DEFINE:\nkids, a concept', derive,
            ['SIGNATURE: kids(nodes: list(list(int)), i: int) -> list(int)',
             'DEFINITION: kids(nodes, i) is [nodes[i][1], nodes[i][2]] when nodes[i][1] != -1 and nodes[i][2] != -1, [nodes[i][1]] when nodes[i][1] != -1, [nodes[i][2]] when nodes[i][2] != -1, and [] otherwise.',
             'FACT: kids([[5, 1, 2], [3, -1, -1], [8, -1, -1]], 0) is [1, 2].',
             'FACT: kids([[5, 1, 2], [3, -1, -1], [8, -1, -1]], 1) is [].',
             'FACT: kids([[5, -1, 1], [8, -1, -1]], 0) is [1].']).

%% Random key lists, the same each run, and the levels of a Prolog tree.
td_bst_calls(Calls) :-
    set_random(seed(5)),
    findall(call(bst_levels, [Ks]),
            ( between(1, 30, I), N is I mod 21, length(Ks, N),
              maplist([K]>>(K is random(15) - 5), Ks) ),
            Calls).

td_bst_levels(Ks, Levels) :-
    foldl(td_bst_ins, Ks, nil, T),
    td_bst_bfs([T], Levels).

td_bst_ins(K, nil, t(K, nil, nil)) :- !.
td_bst_ins(K, t(X, L, R), T) :-
    (   K < X -> td_bst_ins(K, L, L1), T = t(X, L1, R)
    ;   K > X -> td_bst_ins(K, R, R1), T = t(X, L, R1)
    ;   T = t(X, L, R)
    ).

td_bst_bfs(Ts0, Levels) :-
    exclude(==(nil), Ts0, Ts),
    (   Ts == []
    ->  Levels = []
    ;   findall(K, member(t(K, _, _), Ts), Ks),
        findall(C, ( member(t(_, L, R), Ts), member(C, [L, R]) ), Cs),
        Levels = [Ks|Ls],
        td_bst_bfs(Cs, Ls)
    ).

%% ---- written ----------------------------------------------------------------------

written(Target) :-
    format(atom(S), 'the tree, written in ~w', [Target]),
    section(S),
    nb_getval('$td_bst', P),
    (   P == none
    ->  format("  SKIP: the tree was not derived~n", [])
    ;   td_here(Target)
    ->  td_bst_calls(Cs),
        findall(I-C, nth1(I, Cs, C), Calls),
        length(Calls, N),
        program_run(Target, P, Calls, R),
        (   R = outcomes(Pairs)
        ->  findall(I, ( member(I-call(F, A), Calls), memberchk(I-O, Pairs),
                         program_call(P, F, A, [steps(5000000)], W), O \== W ), Bad),
            length(Pairs, NP),
            check('a line for each call', NP, N),
            check('calls where the written program and the reference differ', Bad, [])
        ;   check('the written program runs', R, outcomes)
        )
    ;   format("  SKIP: no ~w here~n", [Target])
    ).

%% ---- the tool ---------------------------------------------------------------------

tool :-
    section('tools/plan/code.pl --method derive'),
    (   ( getenv('REASON_LIVE_KEY', K1), K1 \== '' ; getenv('ANTHROPIC_API_KEY', K2), K2 \== '' )
    ->  format("  SKIP: a key is set, and the tool would call the model~n", [])
    ;   cocolog_run('-s tools/plan/code.pl -- --method derive the factorial of n 2>&1', Text, Exit),
        check('with no model: the exit', Exit, 1),
        check('with no model: what it says', Text, 'not made: no model'),
        cocolog_run('-s tools/plan/code.pl -- --method guess the factorial of n 2>&1', Text2, Exit2),
        check('a method that is none', Exit2-Text2, 1-'--method: plan or derive'),
        cocolog_run('-s tools/plan/bench.pl -- --method guess factorial 2>&1', Text4, Exit4),
        cocolog_run('-s tools/plan/bench.pl -- factorial gdc 2>&1', Text5, Exit5),
        findall(L, ( member(T, [Text4, Text5]), atomic_list_concat([L|_], '\n', T) ), Said),
        check('and bench.pl says a word that is no task (3.1.0: it was passed over, and the run made by the default method)', [Exit4, Exit5|Said], [1, 1, '--method: no task', 'gdc: no task'])
    ),
    %% tools/plan/compose.pl reads no key and asks no model
    section('tools/plan/compose.pl: a program from facts and a library, no model'),
    scratch(Dir), atom_concat(Dir, '/lib.pl', LF),
    setup_call_cleanup(open(LF, write, S),
                       forall(td_lib_concept(C), ( writeq(S, C), write(S, '.'), nl(S) )),
                       close(S)),
    %% (since 2.16.0 with n's range: with none, n is checked at the int's
    %% edges, where a count of the primes to n has no outcome; 2.15.0's
    %% search took a line that raised there, `is_prime(n) or is_prime(v)',
    %% which gives 4 at 5)
    format(atom(Args), '-s tools/plan/compose.pl -- --library ~w --no-learn --range n 0 100 \'count_primes(n: int) -> int\' \'count_primes(0) is 0\' \'count_primes(1) is 0\' \'count_primes(2) is 1\' \'count_primes(3) is 2\' \'count_primes(10) is 4\' \'count_primes(20) is 8\' \'count_primes(30) is 10\' \'count_primes(100) is 25\' 2>&1 >/dev/null', [LF]),
    cocolog_run(Args, Text3, Exit3),
    check('compose: the exit', Exit3, 0),
    check('compose: what it says', Text3,
          'round 1 (compose(count_primes)): 0 fault(s)\nround 2 (library(is_prime)): 0 fault(s)\nround 3 (library(count_divisors)): 0 fault(s)\nthe facts run as cocolog: 8 of 8 as the reference'),
    concept_library_read(LF, Lib),
    length(Lib, NL),
    check('compose --no-learn: the library as it was', NL, 2).

td_lib_concept(concept(is_prime, sig(is_prime, [n-int], bool), 'is_prime(n) is n is greater than 1 and count_divisors(n) == 2.', [], [range(n, -10000, 10000)],
                       [fact(is_prime, [1], value(@(false))), fact(is_prime, [2], value(@(true))), fact(is_prime, [9], value(@(false))), fact(is_prime, [7919], value(@(true)))])).
td_lib_concept(concept(count_divisors, sig(count_divisors, [n-int], int), 'count_divisors(n) is the number of d from 1 to n such that n rem d is 0.', [], [range(n, -10000, 10000)],
                       [fact(count_divisors, [1], value(1)), fact(count_divisors, [12], value(6)), fact(count_divisors, [0], value(0))])).

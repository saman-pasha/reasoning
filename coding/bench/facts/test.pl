%% coding/bench/facts/test.pl -- the test of the benchmark's own tools: the judge, the
%% questions, the runner with its limit in dollars, the report and the tasks.
%%
%%     COCOLOG_LIBRARY="$PWD/..:$PWD/../cocolog/library" \
%%         ../cocolog/cocolog -s coding/bench/facts/test.pl [-- SECTION]
%%
%% No model and no network: a stub, or a server of this test on this machine, gives the
%% replies. It needs clang and python3, as the benchmark does.

:- use_module('test/prelude.pl').
:- use_module(library(json)).
:- use_module('coding/bench/facts/runner.pl').
:- use_module('coding/bench/facts/controls.pl').
:- use_module('coding/bench/facts/report.pl').

main :-
    forall(member(V, ['REASON_LIVE_KEY', 'ANTHROPIC_API_KEY', 'REASON_LIVE_URL', 'REASON_LIVE_MODEL', 'REASON_LIVE_LOG']), unsetenv(V)),
    setenv('REASON_API_CACHE', off),
    current_prolog_flag(argv, [_|As]), ( As = [S|_] -> Ss = [S] ; Ss = [judge_right, judge_wrong, judge_facts, judge_form, questions, runner, report, practice, tasks] ),
    forall(member(X, Ss), ( call(X) -> true ; check(X, failed, done) )),
    checks_done.

%% ---- the controls as tasks ------------------------------------------------------------

ft_task(Name, json([name-Name, level-easy, domain-control, params-PJ, returns-R, errors-Es, text-Text, examples-Xs, hidden-Hs])) :-
    fc_control(Name, Ps, R, Es, Text, Xs0, Hs0, _, _),
    findall(json([name-N, type-T]), member(N-T, Ps), PJ), maplist(ft_case, Xs0, Xs), maplist(ft_case, Hs0, Hs).

ft_case(Args-raises(E), json([args-Args, raises-E])) :- !.
ft_case(Args-V, json([args-Args, result-V])).

ft_program(Name, Lang, P) :- fc_control(Name, _, _, _, _, _, _, _, Ps), memberchk(Lang-P0, Ps), fb_program(Lang, P0, P).

ft_judged(Dir, Name, Lang, Program, V) :-
    ft_task(Name, T), fj_file(Lang, F), atomic_list_concat([Dir, '/', F], File), fj_write(File, Program),
    fj_get(T, hidden, Hs), fj_prepare(Dir, hidden, code, T, Hs), fj_judge(Dir, hidden, Lang, V).

ft_dir(Dir, Name, D) :- atomic_list_concat([Dir, '/', Name], D), wp_ensure_dir(D).

%% ---- the judge ------------------------------------------------------------------------

judge_right :-
    section('the judge: right programs of the model\'s form'), scratch(Dir),
    forall(( fc_control(Name, _, _, _, _, _, Hs, _, _), fj_languages(Ls), member(L, Ls) ),
           ( ft_dir(Dir, Name, D), ft_program(Name, L, P), ft_judged(D, Name, L, P, verdict(St, R, T, Said)), length(Hs, N),
             atomic_list_concat([Name, ' in ', L], Label), ( St == right -> Out = '' ; Out = Said ), check(Label, St-R-T-Out, right-N-N-'') )),
    remove_scratch(Dir).

judge_wrong :-
    section('the judge: wrong programs, and what it says'), scratch(Dir),
    forall(fc_wrong(Name, L, A, B, Want, Words),
           ( ft_dir(Dir, Name, D), ft_program(Name, L, P0), ( atomic_list_concat(Parts, A, P0), Parts = [_, _|_] -> true ; throw(no_part(Name, L, A)) ), atomic_list_concat(Parts, B, P),
             ft_judged(D, Name, L, P, verdict(St, _, _, Said)), ( sub_atom(Said, _, _, _, Words) -> W = said ; W = Said ),
             atomic_list_concat([Name, ' in ', L, ': ', B], Label), check(Label, St-W, Want-said) )),
    remove_scratch(Dir).

%% bugyguard's programs of the controls' facts, in its own form
judge_facts :-
    section('the judge: right programs of the reasoning\'s form, and wrong ones'), scratch(Dir),
    retractall(reason_live_stub(_, _, _)),
    forall(fc_control(Name, _, _, _, _, _, _, Facts, _), ( atomic_list_concat(['TASK:\n', Name, '('], K), assertz(reason_live_stub(K, _, Facts)) )),
    forall(fc_control(Name, _, _, _, _, _, _, _, _),
           ( ft_dir(Dir, Name, D), ft_task(Name, T), fb_facts(T, D, result(Ps, Said)), memberchk(delivered-Del, Ps), check(Name, Del-Said, @(true)-'right/right/right') )),
    retractall(reason_live_stub(_, _, _)),
    remove_scratch(Dir).

%% what a program may look like, and what none may do (3.2.0: the findings of a reader who
%% tried to break the judge before the first run)
judge_form :-
    section('the judge: the form of a program is the writer\'s own affair'), scratch(Dir),
    T = json([name-total, params-[json([name-xs, type-'list(int)'])], returns-int, errors-[], text-'the sum of xs', examples-[], hidden-Hs]),
    findall(json([args-[L], result-S]), ( between(1, 12, N), numlist(1, N, L), sum_list(L, S) ), Hs),
    forall(ft_form(What, Lang, P0, Want),
           ( ft_dir(Dir, form, D), sh_join(['rm -f -- ', D, '/solution.py ', D, '/solution.c ', D, '/solution.pl'], Rm), proc_run(Rm, 20000, _, _),
             ( is_list(P0) -> atomic_list_concat(P0, '\n', P1) ; P1 = P0 ), fb_program(Lang, P1, P), fj_file(Lang, F), atomic_list_concat([D, '/', F], File), fj_write(File, P),
             fj_prepare(D, hidden, code, T, Hs), fj_judge(D, hidden, Lang, verdict(St, R, _, Said)),
             ( Want = said(St0, W) -> ( St == St0, sub_atom(Said, _, _, _, W) -> Got = Want ; Got = St-R-Said ) ; Got = St ), check(What, Got, Want) )),
    retractall(reason_live_stub(_, _, _)),
    forall(member(H, [link, wait, index]),
           ( retractall(reason_live_stub(_, _, _)),
             atomic_list_concat(['DEFINITION: twice(xs) is the sum of ', H, '(xs[i]) for i from 0 to len(xs) - 1.\nRANGE: xs is from 0 to 30.\nRANGE: xs[i] is from -1000 to 1000.\nFACT: twice([4]) is 8.\nCONCEPT: ', H, '\nSIGNATURE: ', H, '(x: int) -> int\nDEFINITION: ', H, '(x) is x * 2.\nFACT: ', H, '(4) is 8.\nFACT: ', H, '(0) is 0.'], Rp),
             assertz(reason_live_stub('TASK:\ntwice(', _, Rp)),
             findall(json([args-[L2], result-S2]), ( between(1, 40, K), L2 = [K, 1], S2 is 2 * K + 2 ), Hs2),
             T2 = json([name-twice, level-easy, domain-control, params-[json([name-xs, type-'list(int)'])], returns-int, errors-[], text-'twice the sum of xs, which has 0 to 30 numbers from -1000 to 1000.',
                        examples-[json([args-[[1, 2]], result-6]), json([args-[[]], result-0]), json([args-[[5]], result-10])], hidden-Hs2]),
             ft_dir(Dir, H, D2), fb_facts(T2, D2, result(_, Said2)), atomic_list_concat(['the reasoning\'s program with a helper named ', H], La2), check(La2, Said2, 'right/right/right') )),
    retractall(reason_live_stub(_, _, _)),
    remove_scratch(Dir).

ft_form('a dataclass with postponed annotations', python, ['from __future__ import annotations', 'from dataclasses import dataclass', '@dataclass', 'class State:', '    total: int = 0', 'def total(xs: list[int]) -> int:', '    s = State()', '    for x in xs: s.total += x', '    return s.total'], right).
ft_form('a case that does not end is ended, and said', python, ['def total(xs):', '    while len(xs) == 3: pass', '    return sum(xs)'], said(wrong, 'total([1, 2, 3]) is 6, and the program does not end in 5 s')).
ft_form('one that ends the process', python, ['import sys', 'def total(xs):', '    if len(xs) == 2: sys.exit(0)', '    return sum(xs)'], said(wrong, 'ends the process')).
ft_form('a sum kept from one call to the next', python, ['s = 0', 'def total(xs):', '    global s', '    s += sum(xs)', '    return s'], wrong).
ft_form('helpers named as functions of the system, in C', c, ['#include "task.h"', 'static int64_t link(int64_t a, int64_t b) { return a + b; }', 'static int64_t wait(int64_t a) { return a; }', 'int64_t total(IntList xs) { int64_t s = 0; for (int64_t i = 0; i < xs.n; i++) s = link(s, wait(xs.v[i])); return s; }'], right).
ft_form('names that the task\'s header does not have are free, in C', c, ['#include "task.h"', '#include <stdlib.h>', 'typedef struct { int64_t *v; int64_t n; } StrList;', 'typedef struct { int64_t s; } Str;', 'static int64_t fail[100];', 'int64_t total(IntList xs) { StrList l = { malloc((size_t)xs.n * sizeof(int64_t)), xs.n }; Str a = { 0 }; for (int64_t i = 0; i < xs.n; i++) { l.v[i] = fail[i] = xs.v[i]; a.s += l.v[i]; } return a.s; }'], right).
ft_form('so is fail for a function, where the task has no error, in C', c, ['#include "task.h"', 'int64_t fail(int64_t x) { return x; }', 'int64_t total(IntList xs) { int64_t s = 0; for (int64_t i = 0; i < xs.n; i++) s += fail(xs.v[i]); return s; }'], right).
ft_form('a memo that is never emptied, in C', c, ['#include "task.h"', 'static int64_t memo[100]; static bool seen[100];', 'static int64_t go(IntList xs, int64_t i) { if (i >= xs.n) return 0; if (seen[i]) return memo[i]; seen[i] = true; return memo[i] = xs.v[i] + go(xs, i + 1); }', 'int64_t total(IntList xs) { return go(xs, 0); }'], wrong).
ft_form('text that it writes, with no end of the line, in Python', python, ['def total(xs):', '    print(len(xs), end=" ")', '    return sum(xs)'], right).
ft_form('the same in C', c, ['#include "task.h"', '#include <stdio.h>', 'int64_t total(IntList xs) { int64_t s = 0; for (int64_t i = 0; i < xs.n; i++) s += xs.v[i]; printf("%d ", (int)s); return s; }'], right).
ft_form('the same in Cocolog', cocolog, ['total(Xs, T) :- sum_list(Xs, T), write(T).'], right).
ft_form('a static function, in C', c, ['#include "task.h"', 'static int64_t total(IntList xs) { int64_t s = 0; for (int64_t i = 0; i < xs.n; i++) s += xs.v[i]; return s; }'], right).
ft_form('a sum kept from one call to the next, in C', c, ['#include "task.h"', 'static int64_t s;', 'int64_t total(IntList xs) { for (int64_t i = 0; i < xs.n; i++) s += xs.v[i]; return s; }'], wrong).
ft_form('five that do not end, and the others are not run, in C', c, ['#include "task.h"', 'int64_t total(IntList xs) { for (;;) ; }'], said(wrong, 'does not end in 2 s')).
ft_form('an append/3 of its own, in Cocolog', cocolog, ['append([], X, [X]).', 'append([H|T], X, [H|R]) :- append(T, X, R).', 'total(Xs, T) :- append(Xs, 0, Ys), add(Ys, 0, T).', 'add([], S, S).', 'add([X|Xs], S0, S) :- S1 is S0 + X, add(Xs, S1, S).'], right).
ft_form('many clauses with a name that is there once, in Cocolog', cocolog, Ls, right) :- findall(L, ( between(1, 70, I), format(atom(L), 'rate(~d, Kind, 0).', [I]) ), Ls0), append(Ls0, ['total(Xs, T) :- sum_list(Xs, T).'], Ls).
ft_form('a sum kept from one call to the next, in Cocolog', cocolog, [':- dynamic(s/1).', 's(0).', 'total(Xs, T) :- sum_list(Xs, A), retract(s(S0)), T is S0 + A, assertz(s(T)).'], wrong).

remove_scratch(Dir) :- sh_join(['rm -rf -- ', Dir], Cmd), ( proc_run(Cmd, 60000, _, _) -> true ; true ).

%% ---- the questions ----------------------------------------------------------------------

questions :-
    section('the questions: one text for both sides, and the interface of each language'),
    ft_task(shelf_label, T), fa_task_text(T, Text),
    check('the text', Text, 'shelf_label(words: list(string), width: int) -> string: The first width characters of each word of words (the whole word where it is shorter), one after the other. words has 0 to 20 texts of 0 to 12 characters, and width is from 1 to 9. It raises empty_list when words is empty. Examples: shelf_label(["ab","cde"], 2) is "abcd"; shelf_label(["x"], 3) is "x"; shelf_label([], 2) raises empty_list.'),
    forall(member(L, [python, c, cocolog]), ( fa_question(L, T, _, U), atomic_list_concat(['\n\nTASK:\n', Text, '\n\n'], Part), ( sub_atom(U, _, _, _, Part) -> Has = yes ; Has = no ), atom_concat(L, ': the same text, whole', La), check(La, Has, yes) )),
    fa_question(c, T, _, UC), fj_task_h(T, H), ( sub_atom(UC, _, _, _, H), sub_atom(UC, _, _, _, 'Str shelf_label(StrList words, int64_t width)') -> HC = yes ; HC = no ),
    check('the C question has task.h and the signature', HC, yes),
    fa_question(cocolog, T, _, UP), ( sub_atom(UP, _, _, _, 'shelf_label/3: shelf_label(Words, Width, Result)'), sub_atom(UP, _, _, _, 'Cocolog is a Prolog') -> HP = yes ; HP = no ),
    check('the Cocolog question says that it is a Prolog, and the head', HP, yes),
    findall(L-N, ( member(L, [python, c, cocolog]), ft_task(due, T2), fa_question(L, T2, _, U2), ( ( sub_atom(U2, _, _, _, 'raises NAME') ; sub_atom(U2, _, _, _, 'fail(') ) -> N = told ; N = not_told ) ), E2),
    check('a task with no error has no word of errors', E2, [python-not_told, c-not_told, cocolog-not_told]),
    fa_again(python, T, 'the program', 'the output', Sys1, A1), fa_question(python, T, Sys2, A2),
    ( Sys1 == Sys2, atom_concat(A2, Rest, A1), sub_atom(Rest, _, _, _, 'the program'), sub_atom(Rest, _, _, _, 'the output') -> HA = yes ; HA = no ),
    check('a repair has the question again, the program and the output', HA, yes).

%% ---- the runner, with a server of this machine in the place of the host --------------------

%% The server says what each reply cost: a program 500 tokens read and 300 written, facts
%% 300 read, 3600 from or for the cache and 700 written. `DIR/refuse' and `DIR/busy' make it
%% refuse with a status.
runner :-
    section('the runner: the rows, the money and the limit'), scratch(Dir), ft_host(Dir, Port, Pid),
    setup_call_cleanup(true, ( runner_rows(Dir, Port), runner_limits(Dir, Port), runner_host(Dir, Port) ), proc_stop(Pid)),
    remove_scratch(Dir).

ft_host(Dir, Port, Pid) :-
    atom_concat(Dir, '/host.pl', Srv), fj_home(Home),
    ft_task(shelf_label, T1), ft_task(gaps, T2), atom_concat(Dir, '/tasks.json', TF), json_codes(json([version-0, tasks-[T1, T2]]), TCs), write_file_from_codes(TF, TCs),
    atomic_list_concat([
        ':- use_module(library(httpd)).\n:- use_module(library(json)).\n:- use_module(\'', Home, '/controls.pl\').\n',
        'dir(\'', Dir, '\').\n',
        'httpd_page(_, request(_, _, _, _, _, B), reply(St, [], R)) :- ( is_list(B) -> atom_codes(A, B) ; A = B ), dir(D), atom_concat(D, \'/asked.txt\', F), atom_length(A, N), format(codes(L), "~w ~w~n", [N, A]), append_file_from_codes(F, L), said(D, A, St, J), json_codes(J, Cs), atom_codes(R, Cs).\n',
        'said(D, A, 200, json([content-[json([type-text, text-P])], stop_reason-end_turn])) :- atom_concat(D, \'/nocount\', F), exists_file(F), !, fc_control(gaps, _, _, _, _, _, _, _, Ps), memberchk(python-P, Ps), A = A.\n',
        'said(D, _, St, json([error-json([type-x, message-M])])) :- member(K-St-M, [refuse-400-\'the credit is too low\', busy-529-overloaded]), atomic_list_concat([D, \'/\', K], F), exists_file(F), !, ( K == busy -> delete_file(F) ; true ).\n',
        'said(D, A, 200, json([content-[json([type-text, text-T])], stop_reason-end_turn, usage-U])) :- member(Name, [shelf_label, gaps]), atom_concat(Name, \'(\', Call), sub_atom(A, _, _, _, Call), !, fc_control(Name, _, _, _, _, _, _, Facts, Ps),\n',
        '    (   member(L-W, [python-\'Write a Python 3\', c-\'Write a C program\', cocolog-\'Write a Cocolog\']), sub_atom(A, _, _, _, W) -> memberchk(L-P0, Ps), ( L == c, \\+ sub_atom(A, _, _, _, \'YOUR LAST PROGRAM\') -> atom_concat(P0, \'}\', P) ; P = P0 ), atomic_list_concat([\'```\\n\', P, \'```\\n\'], T), atom_concat(D, \'/long\', LF), ( exists_file(LF) -> OT = 9000 ; OT = 300 ), U = json([input_tokens-500, output_tokens-OT])\n',
        '    ;   T = Facts, U = json([input_tokens-300, cache_read_input_tokens-3600, cache_creation_input_tokens-0, output_tokens-700]) ).\n',
        'main :- current_prolog_flag(argv, [_, P]), atom_number(P, Port), httpd_serve(Port, [], 400).\n'], Code),
    write_atom_to_file(Code, Srv),
    Port is 30000 + random(30000), cocolog(C),
    sh_join(['timeout 300 ', C, ' -s ', Srv, ' -- ', Port, ' >', Dir, '/host.log 2>&1'], Cmd), spawn(Cmd, Pid),
    sh_join(['lsof -iTCP:', Port, ' -sTCP:LISTEN >/dev/null 2>&1'], Listening), ( proc_until(sh_exit(Listening, 0), 8000, 100) -> true ; true ).

write_atom_to_file(A, F) :- atom_codes(A, Cs), write_file_from_codes(F, Cs).

%% the program itself, as a user starts it: Out is what it prints, Exit its status
ft_run(Dir, Port, Args, Out, Exit) :-
    cocolog(C), atomic_list_concat(Args, As),
    sh_join(['env REASON_LIVE_API=anthropic REASON_LIVE_MAX_TOKENS=8000 REASON_LIVE_MODEL=m REASON_LIVE_KEY=k REASON_LIVE_RETRIES=1 REASON_LIVE_RETRY_WAIT=0 REASON_LIVE_URL=http://127.0.0.1:', Port, '/v1/messages ',
             C, ' -s coding/bench/facts/run.pl -- --tasks ', Dir, '/tasks.json --price 4,20,0.2,5 --row-limit 1 ', As, ' 2>&1'], Cmd),
    proc_run(Cmd, 110000, Cs, Exit), atom_codes(Out, Cs).

ft_has(Text, Part, YN) :- ( sub_atom(Text, _, _, _, Part) -> YN = yes ; YN = no ).

ft_rows(Out, Rows) :- fb_rows(Out, Rows).

runner_rows(Dir, Port) :-
    atom_concat(Dir, '/a', Out),
    ft_run(Dir, Port, ['--out ', Out, ' --limit 5 --repeats 1'], Said, X), check('both sides of two tasks run', X, 0),
    ( X =:= 0 -> true ; format("~w~n", [Said]) ),
    ft_rows(Out, Rows), findall(S/N/L/D, ( member(R, Rows), fj_get(R, side, S), fj_get(R, task, N), fj_get(R, lang, L), fj_get(R, delivered, @(D)) ), Order),
    check('task by task, both sides of a task one after the other', Order, [facts/shelf_label/all/true, code/shelf_label/python/true, code/shelf_label/c/true, code/shelf_label/cocolog/true, facts/gaps/all/true, code/gaps/python/true, code/gaps/c/true, code/gaps/cocolog/true]),
    findall(L-C-U, ( member(R, Rows), fj_get(R, side, code), fj_get(R, task, gaps), fj_get(R, lang, L), fj_get(R, calls, C), fj_get(R, usd, U0), U is round(U0 * 1000000) ), Costs),
    check('a program costs 500 tokens read and 300 written, in millionths of a dollar; C was mended once', Costs, [python-1-8000, c-2-16000, cocolog-1-8000]),
    findall(C-U, ( member(R, Rows), fj_get(R, side, facts), fj_get(R, task, gaps), fj_get(R, calls, C), fj_get(R, usd, U0), U is round(U0 * 1000000) ), FC),
    check('one question of bugyguard: the cache\'s text at its own price', FC, [1-15920]),
    findall(S-L-F, ( member(R, Rows), fj_get(R, task, gaps), fj_get(R, side, S), fj_get(R, lang, L), fj_get(R, first, @(F)) ), Firsts),
    check('the first answer was enough where there was one question, on both sides', Firsts, [facts-all-true, code-python-true, code-c-false, code-cocolog-true]),
    findall(L-A-B, ( member(R, Rows), fj_get(R, side, code), fj_get(R, task, gaps), fj_get(R, lang, L), fj_get(R, before_repair, J1), fj_get(J1, status, A), fj_get(R, langs, J2), fj_get(J2, L, J3), fj_get(J3, status, B) ), Before),
    check('the program before its repair is judged too', Before, [python-right-right, c-no_build-right, cocolog-right-right]),
    atom_concat(Out, '/ledger.txt', LF), nb_setval('$fb_ledger', LF-5), fb_spent(Spent), findall(U, ( member(R, Rows), fj_get(R, usd, U) ), Us), sum_list(Us, Sum), Diff is round((Spent - Sum) * 100000),
    check('the ledger has the sum of the rows', Diff, 0),
    ft_run(Dir, Port, ['--out ', Out, ' --limit 5 --repeats 1'], Said2, X2), ft_has(Said2, '0 rows to do', H2), check('a second start has nothing to do', X2-H2, 0-yes),
    atom_concat(Out, '/running-1of1', Place), ( exists_directory(Place) -> Pl = there ; Pl = gone ), make_directory(Place), atom_concat(Place, '/pid', PF), os_pid(Me), format(codes(MeC), "~d~n", [Me]), write_file_from_codes(PF, MeC),
    ft_run(Dir, Port, ['--out ', Out, ' --limit 5 --repeats 1'], SaidL, XL), ft_has(SaidL, 'a run is at work in this directory', HL), ft_run(Dir, Port, ['--out ', Out, ' --limit 5 --repeats 1 --shard 1/2'], SaidK, XK), ft_has(SaidK, 'a run is at work in this directory', HK),
    proc_run('echo $$', 10000, Gone, _), write_file_from_codes(PF, Gone), ft_run(Dir, Port, ['--out ', Out, ' --limit 5 --repeats 1'], SaidG, XG), ft_has(SaidG, '0 rows to do', HG), findall(F, ( directory_files(Out, Fs), member(F, Fs), atom_concat('running-', _, F) ), Left),
    check('a directory takes one run; the place of a killed one is free', [Pl, XL-HL, XK-HK, XG-HG, Left], [gone, 2-yes, 2-yes, 0-yes, []]),
    ft_has(Said2, 'the model is m (api anthropic', H2m), ft_has(Said2, 'at 4 dollars in and 20 out for a million tokens', H2p), check('it says the model and its price', H2m-H2p, yes-yes),
    cocolog(Cl), sh_join(['env REASON_LIVE_API=anthropic REASON_LIVE_MAX_TOKENS=8000 REASON_LIVE_MODEL=other REASON_LIVE_KEY=k REASON_LIVE_URL=http://127.0.0.1:', Port, '/v1/messages ',
             Cl, ' -s coding/bench/facts/run.pl -- --tasks ', Dir, '/tasks.json --price 0.1,0.5,0.01,0.125 --row-limit 1 --limit 5 --repeats 2 --out ', Out, ' 2>&1'], CmdO),
    proc_run(CmdO, 60000, CsO, XO), atom_codes(SO, CsO), ft_has(SO, 'has rows of', HO), ft_rows(Out, RowsO), length(RowsO, NO), check('another model in the same directory is refused', [XO, HO, NO], [2, yes, 8]),
    atomic_list_concat([Out, '/model.json'], MF), read_file_to_codes(MF, MCs), atom_codes(MA, MCs), ft_has(MA, '"model":"m"', HM),
    atomic_list_concat([Out, '/rows-1of1.jsonl'], RF), read_file_to_codes(RF, RCs), atom_codes(RA, RCs), ft_has(RA, '"model":', HR),
    check('the model is named in model.json, and in no row', HM-HR, yes-no),
    sh_join(['find ', Out, ' -name log.txt -o -path "*/ws/*" -type f | xargs grep -lF "1000000,1000000" ; find ', Out, ' -path "*/ws/*" -name "hidden*"'], Leak), proc_run(Leak, 20000, LCs, _), atom_codes(LA, LCs), check('no hidden case is in a question or in the tool\'s workspace', LA, ''),
    ft_run(Dir, Port, ['--out ', Dir, '/b --limit 5 --repeats 1 --sides code --langs python --shard 2/2'], _, X3), atom_concat(Dir, '/b', OutB), ft_rows(OutB, RB), findall(N, ( member(R, RB), fj_get(R, task, N) ), NB),
    check('a shard has its own tasks', X3-NB, 0-[gaps]).

runner_limits(Dir, Port) :-
    ft_asked(Dir, N0),
    ft_run(Dir, Port, ['--out ', Dir, '/c --limit 0.9 --repeats 1'], S1, X1), ft_has(S1, 'THE LIMIT: $0.00 of $0.90', H1), ft_asked(Dir, N1),
    check('no row begins that could pass the limit, and nothing is asked', [X1, H1, N1], [3, yes, N0]),
    ft_run(Dir, Port, ['--out ', Dir, '/d --limit 1.04 --repeats 1'], S2, X2), ft_has(S2, 'rows are not run', H2), atom_concat(Dir, '/d', OutD), ft_rows(OutD, RD), length(RD, LD),
    check('the run ends at its limit with whole rows', [X2, H2, LD], [3, yes, 4]),
    atom_concat(OutD, '/ledger.txt', LFD), append_file_from_codes(LFD, "hold 1-1-1 1.000000\n"),
    ft_run(Dir, Port, ['--out ', Dir, '/d --limit 2.03 --repeats 1'], _, X3), ft_rows(OutD, RD3), length(RD3, LD3), check('a row whose process was killed counts at its dearest', X3-LD3, 3-4),
    ft_run(Dir, Port, ['--out ', Dir, '/d --limit 3 --repeats 1'], _, X4), ft_rows(OutD, RD4), length(RD4, LD4), check('with a higher limit the run goes on where it ended', X4-LD4, 0-8),
    ft_asked(Dir, N5),
    atom_concat(Dir, '/long', Long), write_atom_to_file('', Long),          % a reply of 9000 tokens
    ft_run(Dir, Port, ['--out ', Dir, '/e --limit 5 --repeats 1 --sides code --langs c --only gaps --row-limit 0.78'], _, X5), delete_file(Long), atom_concat(Dir, '/e', OutE), ft_rows(OutE, RE), findall(D-Q-Cut, ( member(R, RE), fj_get(R, delivered, @(D)), fj_get(R, calls, Q), fj_get(R, not_sent, @(Cut)) ), DE), ft_asked(Dir, N6), N65 is N6 - N5,
    check('a question that could pass the row\'s limit is not sent, and the row says so', [X5, N65, DE], [0, 1, [false-1-true]]),
    ft_run(Dir, Port, ['--out ', Dir, '/e --limit 5 --row-limit 0.13'], S8, X8), ft_has(S8, 'holds no whole reply of 8000 tokens for one language: 0.77 or more', H8), check('a row\'s limit that holds no reply is an error', X8-H8, 2-yes),
    nb_setval('$fb_price', p(4, 20, 0.2, 5)), setenv('REASON_LIVE_MAX_TOKENS', 32000), fb_row_limit([], L1), nb_setval('$fb_price', p(0.1, 0.5, 0.01, 0.125)), fb_row_limit([], L2), L1c is round(L1 * 1000), L2c is round(L2 * 1000),
    check('the limit of a row by default: 4.5 replies of full length, in thousandths of a dollar', L1c-L2c, 2880-72),
    ft_run(Dir, Port, ['--out ', Dir, '/f'], S6, X6), ft_has(S6, 'no --limit', H6), check('no run without a limit', X6-H6, 2-yes),
    cocolog(C), sh_join(['env REASON_LIVE_MODEL=m REASON_LIVE_KEY=k ', C, ' -s coding/bench/facts/run.pl -- --tasks ', Dir, '/tasks.json --limit 1 --out ', Dir, '/g 2>&1'], Cmd), proc_run(Cmd, 60000, Cs7, X7), atom_codes(S7, Cs7), ft_has(S7, 'no --price', H7),
    check('no run without a price', X7-H7, 2-yes).

%% how many questions the server has got
ft_asked(Dir, N) :- atom_concat(Dir, '/asked.txt', F), ( exists_file(F) -> read_file_to_codes(F, Cs), findall(x, member(10, Cs), Ls), length(Ls, N) ; N = 0 ).

runner_host(Dir, Port) :-
    atom_concat(Dir, '/refuse', Refuse), write_atom_to_file('', Refuse),
    ft_run(Dir, Port, ['--out ', Dir, '/h --limit 5 --repeats 1 --sides code --langs python'], S1, X1), ft_has(S1, 'the host refuses the questions (status 400)', H1), atom_concat(Dir, '/h', OutH), ft_rows(OutH, RH),
    check('a host that refuses ends the run, and no side is blamed', [X1, H1, RH], [2, yes, []]),
    atom_concat(OutH, '/ledger.txt', LF), nb_setval('$fb_ledger', LF-5), fb_spent(Spent), check('and nothing is held for it', Spent, 0.0),
    delete_file(Refuse), atom_concat(Dir, '/busy', Busy), write_atom_to_file('', Busy),
    ft_run(Dir, Port, ['--out ', Dir, '/h --limit 5 --repeats 1 --sides code --langs python --only gaps'], _, X2), ft_rows(OutH, RH2), findall(D, ( member(R, RH2), fj_get(R, delivered, @(D)) ), Ds),
    check('a host that is busy is asked again', X2-Ds, 0-[true]),
    nb_setval('$fb_price', p(4, 20, 0.2, 5)), atom_concat(Dir, '/two', Out2), wp_ensure_dir(Out2), runner_broken(Out2),
    atom_concat(Dir, '/asked.txt', AF), read_file_to_codes(AF, ACs), atom_codes(AA, ACs), ft_has(AA, '"stream":true', HS), check('each reply is asked for as a stream, so that no long one is cut on its way', HS, yes),
    atom_concat(Dir, '/nocount', NoCount), write_atom_to_file('', NoCount),
    ft_run(Dir, Port, ['--out ', Dir, '/n --limit 5 --repeats 1 --sides code --langs python --only gaps'], S3, X3), delete_file(NoCount), ft_has(S3, 'the host gives no count of its tokens', H3),
    atom_concat(Dir, '/n/ledger.txt', LN), nb_setval('$fb_ledger', LN-5), fb_spent(HeldN), HN is round(HeldN * 1000), check('a host that does not count ends the run, and the whole hold of the row is spent', [X3, H3, HN], [2, yes, 333]),
    get_time(Now), nb_setval('$reason_live_failure', failed(200, Now)), nb_setval('$reason_live_rest', Now), ( fb_host_failed(Now, St4) -> true ; St4 = none ), nb_setval('$reason_live_rest', 0), ( fb_host_failed(Now, St5) -> true ; St5 = none ),
    check('an error in a reply of status 200 is the host\'s failure, a reply with no text is not', St4-St5, 200-none),
    nb_setval('$fb_price', p(4, 20, 0.2, 5)), fb_lost([lost_tokens-32000, lost_prompt_tokens-8000], LostUsd), LC is round(LostUsd * 100), check('a request that broke on its way counts for the limit, with what it sent', LC, 68).

%% a host that is not there: each try has its own hold, and the row is made three times
runner_broken(Out) :-
    ft_task(gaps, T), atom_concat(Out, '/ledger.txt', LF), atom_concat(Out, '/rows.jsonl', RF),
    Vs = ['REASON_LIVE_API'-anthropic, 'REASON_LIVE_MODEL'-m, 'REASON_LIVE_KEY'-k, 'REASON_LIVE_URL'-'http://127.0.0.1:9/v1/messages', 'REASON_LIVE_RETRIES'-'0', 'REASON_LIVE_MAX_TOKENS'-'8000'],
    forall(member(V-X, Vs), setenv(V, X)), nb_setval('$fb_ledger', LF-50), nb_setval('$fb_row_limit', 1.0),
    nb_setval('$fb_no_sleep', yes),
    ( catch(fb_unit(3, 0, u(1, T, code, python), Out, RF, 1/1, 0), fb_error(M), true) -> true ; M = failed ), nb_setval('$fb_no_sleep', no),
    forall(member(V-_, Vs), unsetenv(V)), nb_setval('$reason_live_rest', 0),
    read_file_to_codes(LF, Cs), atom_codes(A, Cs), atomic_list_concat(Ls, '\n', A), findall(x, ( member(L, Ls), sub_atom(L, 0, _, _, 'hold ') ), Hs), findall(x, ( member(L, Ls), sub_atom(L, 0, _, _, 'paid ') ), Ps), length(Hs, NH), length(Ps, NP),
    check('a host that gives no answer is asked for the row three times, each with a hold of its own', [M, NH, NP], ['the host gave no answer three times: the run ends here, and goes on when it is started again', 3, 3]),
    ( exists_file(RF) -> Row = a_row ; Row = no_row ), check('and no side is blamed for it', Row, no_row).

%% ---- the report -------------------------------------------------------------------------

%% Made rows: of N tasks with K repeats bugyguard is right everywhere but in Cocolog of the
%% task t1 (wrong), and delivers nothing for t2; the model alone is right in Python and C,
%% and in Cocolog in the first repeat alone. One more repeat of t1 has one side only.
report :-
    section('the report'), ft_made_tasks(10, Ts), ft_made_rows(10, 2, Rows0),
    ft_made_row(facts, t1, 3, all, 0.02, true, [python-right, c-right, cocolog-right], Extra), append(Rows0, [Extra], Rows),
    with_output_to(atom(A), fr_report(Ts, Rows, 500)),
    forall(member(Part, ['10 tasks, 20 whole pairs of both sides; 1 left out',
                         '| bugyguard | cocolog | 20 | 16 (80.0 %) | 2 (10.0 %) | 2 (10.0 %) |',
                         '| bugyguard | all three | 60 | 52 (86.7 %) | 2 (3.3 %) | 6 (10.0 %) |',
                         '| the model alone | cocolog | 20 | 10 (50.0 %) | 10 (50.0 %) | 0 (0.0 %) |',
                         '| the model alone | all three | 60 | 50 (83.3 %) | 10 (16.7 %) | 0 (0.0 %) |',
                         '| bugyguard | easy | 30 | 22 (73.3 %) | 2 (6.7 %) | 6 (20.0 %) |',
                         '| bugyguard | 0.0200 | 2.0 | 4200 | 3600 | 700 | 5 | 6 |',
                         '| the model alone | 0.0300 | 3.0 | 1500 | 0 | 900 | 9 | 12 |',
                         '| right programs, in 100 | 86.7 | 83.3 | 3.3 | ', ' | no difference is shown |',
                         '| wrong programs that are not said, in 100 | 3.3 | 16.7 | -13.3 | ', ' | bugyguard: fewer wrong programs |',
                         '| dollars for a task, the ratio | 0.0200 | 0.0300 | 0.67 | 0.67 to 0.67 | bugyguard: cheaper |']),
           ( ft_has(A, Part, YN), check(Part, YN, yes) )),
    fr_boot(2000, [1-0, 1-0, 1-0, 1-0, 1-0, 1-0, 1-0, 1-0, 1-0, 0-1], diff, Lo, Hi), ( Lo > 0, Lo =< 0.4, Hi =:= 1 -> In = yes ; In = Lo-Hi ), check('nine tasks for and one against: the interval is above nothing', In, yes),
    fr_boot(2000, [1-0, 1-0, 1-0, 0-1, 0-1], diff, Lo2, Hi2), ( Lo2 < 0, Hi2 > 0 -> In2 = yes ; In2 = Lo2-Hi2 ), check('three for and two against: it is not', In2, yes),
    fr_order([rules, long], O1), fr_order([long, easy, hard, medium], O2), check('the level long has its line too', O1-O2, [rules, long]-[easy, medium, hard, long]),
    fr_say(1.1e-14, 15.0, 0, more, less, S01), fr_say(-15.0, -1.1e-14, 0, more, less, S02), check('an end that is nothing but for rounding shows no difference', S01-S02, 'no difference is shown'-'no difference is shown'),
    with_output_to(atom(A3), fr_report(Ts, [], 100)), ft_has(A3, 'There is nothing to compare.', E3), check('no rows', E3, yes).

ft_made_tasks(N, Ts) :- findall(json([name-T, level-L, domain-d]), ( between(1, N, I), atom_concat(t, I, T), ( I =< 5 -> L = easy ; L = hard ) ), Ts).

ft_made_rows(N, K, Rows) :-
    findall(Row, ( between(1, K, R), between(1, N, I), atom_concat(t, I, T), ft_made(T, R, Row) ), Rows).

ft_made(T, R, Row) :-
    ( T == t1 -> Del = true, Ls = [python-right, c-right, cocolog-wrong] ; T == t2 -> Del = false, Ls = [python-right, c-right, cocolog-no_program] ; Del = true, Ls = [python-right, c-right, cocolog-right] ),
    ft_made_row(facts, T, R, all, 0.02, Del, Ls, Row).
ft_made(T, R, Row) :-
    member(L, [python, c, cocolog]), ( L == cocolog, R > 1 -> S = wrong ; S = right ), ft_made_row(code, T, R, L, 0.01, true, [L-S], Row).

ft_made_row(Side, T, R, L, Usd, Del, Ls, json([side-Side, task-T, repeat-R, lang-L, delivered- @(Del), first- @(Del), tries-1, langs-json(LJ), calls-C, prompt_tokens-P, completion_tokens-O, cache_read_tokens-CR, cache_write_tokens-0, usd-Usd, seconds-X, model_seconds-M])) :-
    findall(K-json([status-S]), member(K-S, Ls), LJ), ( Side == facts -> C = 2, P = 600, O = 700, CR = 3600, X = 6, M = 5 ; C = 1, P = 500, O = 300, CR = 0, X = 4, M = 3 ).

%% ---- the files of tasks -----------------------------------------------------------------
%%
%% Each file is held to the form that README.md gives it, and each author's program is run
%% against all cases of its task by the judge. A check names the task and says what is not
%% right, and never prints a task's text: nobody who works on bugyguard reads tasks.json.

practice :-
    section('the 12 tasks of the rehearsal'),
    ft_file('practice.json', [practice1-[easy, hard, medium, medium], practice2-[easy, hard, medium, medium], longp1-[long, long], longp2-[long, long]], _).

tasks :-
    section('the 40 tasks of the test'),
    Eight = [easy, easy, hard, hard, hard, medium, medium, medium], Four = [long, long, long, long],
    ft_file('tasks.json', [rules-Eight, numbers-Eight, texts-Eight, tables-Eight, longsim-Four, longtext-Four], Ns),
    ft_read('practice.json', Ps), findall(N, ( member(P, Ps), fj_get(P, name, N) ), Qs), findall(N, ( member(N, Qs), memberchk(N, Ns) ), B1),
    check('none of the rehearsal', B1, []),
    read_file_to_codes('coding/plan/tasks.pl', Cs), atom_codes(Plan, Cs),
    findall(N, ( member(N, Ns), atom_concat(N, '(', H), sub_atom(Plan, _, _, _, H) ), B2), check('none of the tasks that bugyguard was made with (coding/plan/tasks.pl)', B2, []).

ft_read(File, Ts) :- atom_concat('coding/bench/facts/', File, F), read_file_to_codes(F, Cs), json_parse(Cs, J), fj_get(J, tasks, Ts).

ft_file(File, Want, Ns) :-
    ft_read(File, Ts),
    findall(D-Ls, ( member(D-_, Want), findall(L, ( member(T, Ts), fj_get(T, domain, D), fj_get(T, level, L) ), Ls0), msort(Ls0, Ls) ), Got), check('the kinds and the levels', Got, Want),
    length(Ts, N), findall(x, ( member(_-Ls, Want), member(_, Ls) ), Xs), length(Xs, NW), check('and no other task', N, NW),
    findall(Nm, ( member(T, Ts), fj_get(T, name, Nm) ), Ns), sort(Ns, Sorted), length(Sorted, NS), check('each name once', NS, N),
    findall(F, ( member(T, Ts), ft_form_fault(T, F) ), Fs), check('3 open examples (2 with a value at least) and 40 hidden cases, each with other arguments, of the types and the errors that the task names', Fs, []),
    findall(Nm, ( member(T, Ts), fj_get(T, name, Nm), ft_shown(T) ), Shown), check('no question of either side holds a hidden case', Shown, []),
    scratch(Dir), findall(F, ( member(T, Ts), ft_reference_fault(Dir, T, F) ), Rs), check('the author\'s program is right in all cases', Rs, []), remove_scratch(Dir).

ft_form_fault(T, Name-Fault) :-
    fj_get(T, name, Name), fj_get(T, examples, Xs), fj_get(T, hidden, Hs), fj_get(T, errors, Es), fj_task_types(T, Ps, R), append(Xs, Hs, All),
    (   length(Xs, NX), NX =\= 3, Fault = examples(NX)
    ;   findall(x, ( member(X, Xs), fj_get(X, result, _) ), Vs), length(Vs, NV), NV < 2, Fault = values(NV)
    ;   length(Hs, NH), NH =\= 40, Fault = hidden(NH)
    ;   findall(A, ( member(X, All), fj_get(X, args, As), fa_value_text(As, A) ), As1), sort(As1, As2), length(As1, L1), length(As2, L2), L2 < L1, Fault = a_case_twice
    ;   nth1(I, All, X), fj_get(X, args, As), \+ ft_fit(Ps, As), Fault = arguments(I)
    ;   nth1(I, All, X), ( fj_get(X, raises, E) -> \+ memberchk(E, Es) ; fj_get(X, result, V), \+ ft_of_type(R, V) ), Fault = outcome(I)
    ;   member(E, Es), \+ ( member(X, Hs), fj_get(X, raises, E) ), Fault = never_raised(E)
    ).

ft_fit([], []).
ft_fit([T|Ts], [V|Vs]) :- ft_of_type(T, V), ft_fit(Ts, Vs).

ft_of_type(int, V) :- integer(V).
ft_of_type(float, V) :- number(V).
ft_of_type(bool, @(B)) :- memberchk(B, [true, false]).
ft_of_type(string, V) :- atom(V).
ft_of_type(T, Vs) :- atom_concat('list(', T0, T), atom_concat(T1, ')', T0), !, is_list(Vs), \+ ( member(V, Vs), \+ ft_of_type(T1, V) ).

%% a hidden case as either side would read it
ft_shown(T) :-
    fa_task_text(T, Text), fj_get(T, hidden, Hs), fj_get(T, name, N), member(H, Hs), fj_get(H, args, As),
    findall(A, ( member(V, As), fa_value_text(V, A) ), Ls), atomic_list_concat(Ls, ', ', AT), atomic_list_concat([N, '(', AT, ')'], Call), sub_atom(Text, _, _, _, Call), !.

ft_reference_fault(Dir, T, Name-St-R-Said) :-
    fj_get(T, name, Name), ft_dir(Dir, Name, D), fj_get(T, reference, P), fj_get(T, examples, Xs), fj_get(T, hidden, Hs), append(Xs, Hs, All), length(All, N),
    atom_concat(D, '/solution.py', F), fj_write(F, P), fj_prepare(D, all, code, T, All), fj_judge(D, all, python, verdict(St, R, Tot, Said0)),
    \+ ( St == right, R =:= N, Tot =:= N ), ( sub_atom(Said0, 0, 160, _, Said) -> true ; Said = Said0 ).

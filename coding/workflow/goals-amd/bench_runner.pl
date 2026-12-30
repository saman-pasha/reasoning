%% coding/workflow/goals-amd/bench_runner.pl -- Cocolog benchmark runner
%%
%% Runs bugyguard E on the exported plan task bank (plan_tasks.json) in
%% Cocolog, Python and C, generating independent external harnesses for
%% each language and writing rows.jsonl + summary.json.
%%
%%     cocolog -s coding/workflow/goals-amd/bench_runner.pl -- \
%%         [--ids id,id] [--tag TAG] [--repairs N] [--test-repairs N]
%%
%% The reasoning implementation stays in coding/workflow/prompt_workflow.pl;
%% this runner is only benchmark orchestration and external test harness
%% generation, written in Cocolog.

:- use_module('coding/workflow/prompt_workflow.pl').
:- use_module(library(json)).
:- use_module(library(os)).
:- use_module(library(process)).
:- set_prolog_flag(double_quotes, string).

main :-
    current_prolog_flag(argv, [_|Args0]),
    catch(( pr_main(Args0) -> halt(0) ; halt(1) ),
          E, ( format(user_error, 'bench_runner error: ~q~n', [E]), halt(1) )).

pr_main(Args) :-
    pr_parse_args(Args, Ids, Tag, Repairs, TestRepairs),
    pr_load_tasks('coding/workflow/goals-amd/plan_tasks.json', Tasks),
    pr_filter_ids(Tasks, Ids, Selected),
    ( Selected == [] -> throw(pr_error('no plan tasks selected')) ; true ),
    format(atom(TagDir), '/root/work/goals-amd/~w', [Tag]),
    wp_ensure_dir(TagDir),
    findall(Row, (
        member(T, Selected),
        pr_run_task(T, Tag, Repairs, TestRepairs, Row)
    ), Rows),
    pr_write_rows(TagDir, Rows),
    pr_write_summary(TagDir, Tag, Rows).

pr_parse_args(Args, Ids, Tag, Repairs, TestRepairs) :-
    pr_collect_flags(Args, Pairs),
    ( memberchk(ids-Ids0, Pairs) -> Ids = Ids0 ; Ids = [] ),
    ( memberchk(tag-Tag0, Pairs) -> Tag = Tag0 ; Tag = 'plan-cocolog' ),
    ( memberchk(repairs-Repairs0, Pairs) -> Repairs = Repairs0 ; Repairs = 2 ),
    ( memberchk(test_repairs-TR0, Pairs) -> TestRepairs = TR0 ; TestRepairs = 2 ).

pr_collect_flags([], []).
pr_collect_flags(['--ids', X|As], [ids-Ids|Rest]) :- !,
    split_string(X, ",", "", Parts),
    findall(A, (member(S, Parts), atom_string(A, S)), Ids),
    pr_collect_flags(As, Rest).
pr_collect_flags(['--tag', X|As], [tag-Tag|Rest]) :- !,
    atom_string(Tag, X),
    pr_collect_flags(As, Rest).
pr_collect_flags(['--repairs', X|As], [repairs-R|Rest]) :- !,
    atom_number(X, R),
    pr_collect_flags(As, Rest).
pr_collect_flags(['--test-repairs', X|As], [test_repairs-TR|Rest]) :- !,
    atom_number(X, TR),
    pr_collect_flags(As, Rest).
pr_collect_flags([X|_], _) :-
    format(atom(M), 'unknown argument ~w', [X]),
    throw(pr_error(M)).

pr_load_tasks(File, Tasks) :-
    ( exists_file(File) -> true ; throw(pr_error('plan_tasks.json missing')) ),
    catch(( read_file_to_codes(File, Codes), atom_codes(A, Codes),
            json_parse(A, json(Pairs)) ), _, fail),
    memberchk(tasks-Tasks, Pairs),
    is_list(Tasks), Tasks \== [].

pr_filter_ids(Tasks, [], Tasks) :- !.
pr_filter_ids(Tasks, Ids, Selected) :-
    findall(T, (member(T, Tasks), pr_task_id(T, Id), memberchk(Id, Ids)), Selected).

pr_task_id(json(Pairs), Id) :- memberchk(id-Id, Pairs).
pr_task_entry(json(Pairs), E) :- memberchk(entry-E, Pairs).
pr_task_prompt(json(Pairs), P) :- memberchk(prompt-P, Pairs).
pr_task_cases(json(Pairs), C) :- memberchk(cases-C, Pairs).
pr_task_sig(json(Pairs), S) :- memberchk(signature-S, Pairs).

pr_jget(json(Pairs), Key, Default, Value) :-
    ( memberchk(Key-V, Pairs) -> Value = V ; Value = Default ).

pr_run_task(Task, Tag, Repairs, TestRepairs, Row) :-
    pr_task_id(Task, Id),
    pr_task_entry(Task, Entry),
    pr_task_prompt(Task, Text),
    pr_task_cases(Task, Cases),
    pr_task_sig(Task, Sig0),
    pr_parse_sig(Sig0, Params, Ret),
    format(atom(Base), '/root/work/goals-amd/~w/~w', [Tag, Id]),
    format(atom(Out), '~w/out', [Base]),
    format(atom(WS), '~w/ws', [Base]),
    pr_clean_dir(Base), wp_ensure_dir(Out), wp_ensure_dir(WS),
    pr_prepare_harness(WS, Entry, Params, Ret, Cases),
    get_time(T0),
    Opts = [out(Out), write_dir(WS), name(Id), method(derive),
            repairs(Repairs), targets([cocolog,python,c]),
            target_path(python, 'solution.py'),
            target_path(c, 'solution.c'),
            target_path(cocolog, 'solution.pl'),
            test_cmd('sh test_all.sh'), test_timeout(120000),
            test_repairs(TestRepairs),
            history_file(off), cache(off),
            random_cases(32), random_seed(20261230)],
    catch(workflow_prompt_run(Text, Opts, _Report), Ball,
          ( format(user_error, 'workflow raised ~q on ~w~n', [Ball, Id]), fail )),
    get_time(T1), Wall0 is T1 - T0, Wall is round(Wall0*1000)/1000,
    format(atom(RepFile), '~w/report.json', [Out]),
    pr_read_json(RepFile, RepJ),
    pr_jget(RepJ, quality, json([]), Q),
    pr_jget(Q, proof_pass, @(false), Proof),
    pr_jget(Q, execution_pass, @(false), Exec),
    pr_jget(Q, test_pass, @(false), TestPass),
    pr_jget(RepJ, tokens, json([]), Tok),
    pr_status(WS, 'py.status', PyS),
    pr_status(WS, 'c.status', CS),
    pr_status(WS, 'co.status', CoS),
    ( Proof == @(true), Exec == @(true), TestPass == @(true)
    -> PassJ = @(true) ; PassJ = @(false) ),
    Row = json([id-Id, pass-PassJ, proof_pass-Proof, execution_pass-Exec,
                test_pass-TestPass,
                external-json([python-PyS, c-CS, cocolog-CoS]),
                tokens-Tok, wall_seconds-Wall]),
    format(user_error, 'DONE ~w pass=~w ext=~w/~w/~w~n', [Id, PassJ, PyS, CS, CoS]).

pr_clean_dir(Dir) :-
    format(atom(Cmd), 'rm -rf "~w"', [Dir]),
    catch(proc_run(Cmd, 10000, _, _), _, true).

pr_read_json(File, J) :-
    read_file_to_codes(File, Codes), atom_codes(A, Codes), json_parse(A, J).

pr_status(WS, Name, S) :-
    format(atom(File), '~w/~w', [WS, Name]),
    (   exists_file(File),
        read_file_to_codes(File, Codes),
        reverse(Codes, Rev0), pr_drop_ws(Rev0, Rev1), reverse(Rev1, Trim),
        atom_codes(S, Trim)
    ->  true
    ;   S = missing
    ).

pr_drop_ws([C|Cs], Out) :- memberchk(C, [10,13,32,9]), !, pr_drop_ws(Cs, Out).
pr_drop_ws(Cs, Cs).

%% ---- type parsing ------------------------------------------------------
pr_parse_sig([_Name, RawParams, RetA], Params, Ret) :-
    findall(p(PN, PT), (member(P, RawParams), P = [PN, PTA], pr_type(PTA, PT)), Params),
    pr_type(RetA, Ret).

pr_type(A, int) :- atom(A), atom_codes(A, [105,110,116]).
pr_type(A, bool) :- atom(A), atom_codes(A, [98,111,111,108]).
pr_type(A, float) :- atom(A), atom_codes(A, [102,108,111,97,116]).
pr_type(A, string) :- atom(A), atom_codes(A, [115,116,114,105,110,103]).
pr_type(A, list(T)) :-
    atom(A), atom_codes(A, Cs),
    append([108,105,115,116,40], Rest, Cs),
    append(Inner, [41], Rest),
    atom_codes(IA, Inner), pr_type(IA, T).

pr_type_has_string(string).
pr_type_has_string(list(T)) :- pr_type_has_string(T).
pr_types_string(Params, Ret) :-
    ( pr_type_has_string(Ret) -> true
    ; member(p(_, T), Params), pr_type_has_string(T) ).

pr_c_tag(int, 'i').
pr_c_tag(bool, 'b').
pr_c_tag(float, 'f').
pr_c_tag(string, 's').
pr_c_tag(list(T), A) :- pr_c_tag(T, A0), format(atom(A), 'l~w', [A0]).

%% ---- escaping ----------------------------------------------------------
pr_esc_codes([], []).
pr_esc_codes([C|Cs], Out) :-
    pr_esc_char(C, E), append(E, Out1, Out), pr_esc_codes(Cs, Out1).
pr_esc_char(34, [92,34]) :- !.
pr_esc_char(92, [92,92]) :- !.
pr_esc_char(10, [92,110]) :- !.
pr_esc_char(13, [92,114]) :- !.
pr_esc_char(9, [92,116]) :- !.
pr_esc_char(C, [C]).

pr_quoted(Atom, Q) :-
    atom_codes(Atom, Cs), pr_esc_codes(Cs, Esc),
    atom_codes(EscA, Esc), format(atom(Q), '"~w"', [EscA]).

pr_csv(Cps, A) :-
    findall(S, (member(C, Cps), format(atom(S), '~w', [C])), Ss),
    atomic_list_concat(Ss, ',', A).

%% ---- harness preparation ----------------------------------------------
pr_prepare_harness(WS, Entry, Params, Ret, Cases) :-
    pr_write_py(WS, Entry, Cases),
    pr_write_c(WS, Entry, Params, Ret, Cases),
    pr_write_coco(WS, Entry, Params, Ret, Cases),
    pr_write_testall(WS, Entry).

%% ---- Python harness ----------------------------------------------------
pr_write_py(WS, Entry, Cases) :-
    findall(Line, (member(C, Cases), pr_py_case_line(Entry, C, Line)), CaseLines),
    format(atom(FromLine), 'from solution import ~w', [Entry]),
    Header = ["import os, sys, math",
              "sys.path.insert(0, os.getcwd())",
              FromLine,
              "def _eq(got, exp):",
              "    if isinstance(exp, bool): return got is exp",
              "    if isinstance(exp, float): return isinstance(got, (int,float)) and not isinstance(got,bool) and abs(got-exp) <= max(1e-6, abs(exp)*1e-9)",
              "    return got == exp",
              "def _call_ok(fn, args, exp):",
              "    got = fn(*args)",
              "    if not _eq(got, exp): raise AssertionError((got, exp))",
              "def _call_raise(fn, args, name):",
              "    try: fn(*args)",
              "    except Exception as e:",
              "        k = getattr(e, 'kind', None)",
              "        if k == name or type(e).__name__ == name: return",
              "        raise AssertionError('raised ' + repr(k if k is not None else str(e)) + ' expected ' + name)",
              "    raise AssertionError('did not raise ' + name)",
              ""],
    append(Header, CaseLines, Lines0),
    append(Lines0, ["print(\"python ok\")"], Lines),
    atomic_list_concat(Lines, '\n', Text),
    atom_codes(Text, Codes),
    format(atom(File), '~w/test.py', [WS]),
    write_file_from_codes(File, Codes).

pr_py_case_line(Entry, C, Line) :-
    pr_jget(C, args, [], Args),
    pr_py_list(Args, ArgsPy),
    (   pr_jget(C, raised, none, Name), Name \== none
    ->  format(atom(Line), '_call_raise(~w, ~w, "~w")', [Entry, ArgsPy, Name])
    ;   pr_jget(C, expected, none, Exp), Exp \== none,
        pr_py_val(Exp, ExpPy),
        format(atom(Line), '_call_ok(~w, ~w, ~w)', [Entry, ArgsPy, ExpPy])
    ).

pr_py_list([], '[]').
pr_py_list(List, A) :-
    List \== [],
    maplist(pr_py_val, List, Vals),
    atomic_list_concat(Vals, ', ', Inner),
    format(atom(A), '[~w]', [Inner]).

pr_py_val(@(true), 'True').
pr_py_val(@(false), 'False').
pr_py_val(N, A) :- number(N), format(atom(A), '~w', [N]).
pr_py_val(Atom, Q) :- atom(Atom), pr_quoted(Atom, Q).
pr_py_val(List, A) :- is_list(List), pr_py_list(List, A).

%% ---- C harness ---------------------------------------------------------
pr_write_c(WS, Entry, Params, Ret, Cases) :-
    pr_c_case_lines(Cases, Params, Ret, CaseLines),
    ( pr_types_string(Params, Ret) ->
        StrLines = ["static int str_eq(PG_str a, int64_t n, const int32_t *c) {",
                    "    if (a.n != n) return 0;",
                    "    for (int64_t i = 0; i < n; i++) if (a.c[i] != c[i]) return 0;",
                    "    return 1;", "}", ""]
    ; StrLines = []
    ),
    format(atom(Def), '#define ENTRY ~w', [Entry]),
    append(["#include <stdint.h>", "#include <stdbool.h>", "#include <stdio.h>",
            "#include <string.h>", "#include <math.h>", "#include <setjmp.h>",
            "#include \"solution.c\"", Def, ""], StrLines, H0),
    append(H0, ["int main(void) { int bad = 0;"], H1),
    append(H1, CaseLines, H2),
    append(H2, ["    if (bad) return 1;", "    puts(\"c ok\"); return 0;", "}"], AllLines),
    atomic_list_concat(AllLines, '\n', Text),
    atom_codes(Text, Codes),
    format(atom(File), '~w/c_test.c', [WS]),
    write_file_from_codes(File, Codes).

pr_c_case_lines([], _, _, []).
pr_c_case_lines([C|Cs], Params, Ret, Lines) :-
    pr_jget(C, args, [], Args),
    pr_c_args(Args, Params, ArgsC),
    (   pr_jget(C, raised, none, Name), Name \== none
    ->  format(atom(L1), '    { jmp_buf jb; PG_handler = &jb; PG_raised = NULL;', []),
        format(atom(L2), '      if (setjmp(jb) == 0) { ENTRY(~w); fprintf(stderr, "case did not raise: ~w\\n"); bad = 1; }', [ArgsC, Name]),
        format(atom(L3), '      else if (!PG_raised || strcmp(PG_raised, "~w") != 0) { fprintf(stderr, "case raised %s expected ~w\\n", PG_raised ? PG_raised : "?"); bad = 1; } }', [Name, Name]),
        CLines = [L1,L2,L3]
    ;   pr_jget(C, expected, none, Exp),
        pr_c_cond_args(ArgsC, Ret, Exp, Cond),
        format(atom(LC), '    if (~w) { fprintf(stderr, "case failed\\n"); bad = 1; }', [Cond]),
        CLines = [LC]
    ),
    append(CLines, Rest, Lines),
    pr_c_case_lines(Cs, Params, Ret, Rest).

pr_c_args(Args, Params, Atom) :-
    pr_c_args_pair(Args, Params, Es),
    atomic_list_concat(Es, ', ', Atom).

pr_c_args_pair([], [], []).
pr_c_args_pair([V|Vs], [p(_,T)|Ps], [E|Es]) :-
    pr_c_expr(V, T, E),
    pr_c_args_pair(Vs, Ps, Es).

pr_c_cond_args(ArgsC, bool, Exp, Cond) :-
    pr_c_expr(Exp, bool, ExpC),
    format(atom(Cond), '((ENTRY(~w)) ? true : false) != ~w', [ArgsC, ExpC]).
pr_c_cond_args(ArgsC, int, Exp, Cond) :-
    pr_c_expr(Exp, int, ExpC),
    format(atom(Cond), '(ENTRY(~w)) != ~w', [ArgsC, ExpC]).
pr_c_cond_args(ArgsC, float, Exp, Cond) :-
    pr_c_expr(Exp, float, ExpC),
    format(atom(Cond), 'fabs((double)(ENTRY(~w)) - (double)~w) > 1e-6', [ArgsC, ExpC]).
pr_c_cond_args(ArgsC, string, Exp, Cond) :-
    atom_codes(Exp, Cps), length(Cps, N), pr_csv(Cps, Arr),
    ( N =:= 0 -> Arr1 = '0' ; Arr1 = Arr ),
    format(atom(Cond), '!str_eq(ENTRY(~w), ~w, (const int32_t[]){~w})', [ArgsC, N, Arr1]).
pr_c_cond_args(ArgsC, list(T), Exp, Cond) :-
    pr_c_expr(Exp, list(T), ExpC),
    pr_c_tag(T, Tag),
    format(atom(Cond), '!PG_leq(ENTRY(~w), ~w, "~w")', [ArgsC, ExpC, Tag]).

pr_c_expr(@(true), bool, 'true') :- !.
pr_c_expr(@(false), bool, 'false') :- !.
pr_c_expr(V, int, A) :- number(V), !,
    (   V =:= -9223372036854775808 -> A = 'INT64_MIN'
    ;   V =:= 9223372036854775807 -> A = 'INT64_MAX'
    ;   format(atom(A), '((int64_t)~wLL)', [V])
    ).
pr_c_expr(V, float, A) :- number(V), !,
    format(atom(A), '((double)~w)', [V]).
pr_c_expr(Atom, string, A) :- atom(Atom), !,
    atom_codes(Atom, Cps), length(Cps, N), pr_csv(Cps, Arr),
    ( N =:= 0 -> Arr1 = '0' ; Arr1 = Arr ),
    format(atom(A), '((PG_str){~w, (const int32_t[]){~w}})', [N, Arr1]).
pr_c_expr(List, list(T), A) :- is_list(List), !,
    (   List == [] -> A = '((PG_list){0, NULL})'
    ;   length(List, N),
        pr_c_vals(List, T, Us),
        atomic_list_concat(Us, ',', Arr),
        format(atom(A), 'PG_list_of(~w, (const PG_val[]){~w})', [N, Arr])
    ).
pr_c_vals([], _, []).
pr_c_vals([V|Vs], T, [U|Us]) :-
    pr_c_expr(V, T, E), pr_c_union(E, T, U), pr_c_vals(Vs, T, Us).

pr_c_union(E, int, U) :- format(atom(U), '((PG_val){.i=~w})', [E]).
pr_c_union(E, bool, U) :- format(atom(U), '((PG_val){.b=~w})', [E]).
pr_c_union(E, float, U) :- format(atom(U), '((PG_val){.f=~w})', [E]).
pr_c_union(E, string, U) :- format(atom(U), '((PG_val){.s=~w})', [E]).
pr_c_union(E, list(_), U) :- format(atom(U), '((PG_val){.l=~w})', [E]).

%% ---- Cocolog harness ---------------------------------------------------
pr_write_coco(WS, Entry, Params, Ret, Cases) :-
    pr_coco_checks(Cases, Entry, Params, Ret, 0, Checks),
    atomic_list_concat(Checks, ', ', ChkAtom),
    format(atom(MainLine), 'main :- ~w, format("cocolog ok~~n", []), halt.', [ChkAtom]),
    Lines = [":- set_prolog_flag(double_quotes, string).",
             ":- consult('solution.pl').", "",
             "raise_name(program_error(K), K) :- !.",
             "raise_name(error(evaluation_error(K), _), K) :- !.",
             "raise_name(evaluation_error(K), K) :- !.",
             "catch_raise(G, Name) :- catch((G, fail), E, (raise_name(E, N), N == Name)).",
             "check(G) :- ( catch(G, E, (print_message(error, E), fail)) -> true ; format(\"FAIL ~q~n\", [G]), halt(1)).",
             MainLine],
    atomic_list_concat(Lines, '\n', Text),
    atom_codes(Text, Codes),
    format(atom(File), '~w/coco_test.pl', [WS]),
    write_file_from_codes(File, Codes).

pr_coco_checks([], _, _, _, _, []).
pr_coco_checks([C|Cs], Entry, Params, Ret, I, [Check|Rest]) :-
    pr_jget(C, args, [], Args),
    pr_pl_args(Args, ArgsPl),
    format(atom(Goal), '~w(~w, R~w)', [Entry, ArgsPl, I]),
    (   pr_jget(C, raised, none, Name), Name \== none
    ->  format(atom(Check), 'check(catch_raise(~w, ~w))', [Goal, Name])
    ;   pr_jget(C, expected, none, Exp),
        pr_coco_cmp(Ret, Exp, I, Cmp),
        format(atom(Check), 'check((~w, ~w))', [Goal, Cmp])
    ),
    I1 is I + 1,
    pr_coco_checks(Cs, Entry, Params, Ret, I1, Rest).

pr_coco_cmp(int, Exp, I, Cmp) :- format(atom(Cmp), 'R~w =:= ~w', [I, Exp]).
pr_coco_cmp(bool, Exp, I, Cmp) :- pr_pl_val(Exp, E), format(atom(Cmp), 'R~w == ~w', [I, E]).
pr_coco_cmp(float, Exp, I, Cmp) :- format(atom(Cmp), 'abs(R~w - (~w)) < 1e-6', [I, Exp]).
pr_coco_cmp(string, Exp, I, Cmp) :- pr_pl_val(Exp, E), format(atom(Cmp), 'R~w = ~w', [I, E]).
pr_coco_cmp(list(_), Exp, I, Cmp) :- pr_pl_val(Exp, E), format(atom(Cmp), 'R~w = ~w', [I, E]).

pr_pl_args([], '') :- !.
pr_pl_args(Args, A) :-
    maplist(pr_pl_val, Args, Vals),
    atomic_list_concat(Vals, ',', A).

pr_pl_list([], '[]').
pr_pl_list(List, A) :-
    List \== [],
    maplist(pr_pl_val, List, Vals),
    atomic_list_concat(Vals, ',', Inner),
    format(atom(A), '[~w]', [Inner]).

pr_pl_val(@(true), 'true').
pr_pl_val(@(false), 'false').
pr_pl_val(N, A) :- number(N), format(atom(A), '~w', [N]).
pr_pl_val(Atom, Q) :- atom(Atom), pr_quoted(Atom, Q).
pr_pl_val(List, A) :- is_list(List), pr_pl_list(List, A).

%% ---- test_all script ---------------------------------------------------
pr_write_testall(WS, Entry) :-
    format(atom(EntryLine), 'entry=~w', [Entry]),
    Lines = ["#!/bin/sh", EntryLine, "ok=1",
             "python3 -B test.py > py.log 2>&1",
             "if [ $? -eq 0 ]; then echo PASS > py.status; else echo FAIL > py.status; cat py.log; ok=0; fi",
             "gcc -O2 -std=c11 -DENTRY=$entry c_test.c -lm -o c_test > c_build.log 2>&1",
             "if [ $? -eq 0 ] && ./c_test > c.log 2>&1; then echo PASS > c.status; else echo FAIL > c.status; cat c_build.log c.log 2>/dev/null; ok=0; fi",
             "COCOLOG_LIBRARY=/root/work:/root/work/cocolog/library /root/work/cocolog/cocolog -s coco_test.pl > coco.log 2>&1",
             "if [ $? -eq 0 ]; then echo PASS > co.status; else echo FAIL > co.status; cat coco.log; ok=0; fi",
             "echo \"RESULT python=$(cat py.status) c=$(cat c.status) cocolog=$(cat co.status)\"",
             "if [ $ok -eq 1 ]; then exit 0; else exit 1; fi"],
    atomic_list_concat(Lines, '\n', Text0),
    atom_concat(Text0, '\n', Text),
    atom_codes(Text, Codes),
    format(atom(File), '~w/test_all.sh', [WS]),
    write_file_from_codes(File, Codes).

%% ---- output ------------------------------------------------------------
pr_write_rows(TagDir, Rows) :-
    findall(Cs, (member(Row, Rows), json_codes(Row, Codes), append(Codes, [10], Cs)), Lines),
    append(Lines, All),
    format(atom(File), '~w/rows.jsonl', [TagDir]),
    write_file_from_codes(File, All).

pr_write_summary(TagDir, Tag, Rows) :-
    length(Rows, N),
    findall(1, (member(R, Rows), pr_jget(R, pass, @(false), Pass), Pass == @(true)), PassL),
    length(PassL, Passed),
    findall(1, (member(R, Rows), pr_jget(R, external, json([]), E),
                pr_jget(E, python, missing, V), V == 'PASS'), PyL),
    length(PyL, Py),
    findall(1, (member(R, Rows), pr_jget(R, external, json([]), E),
                pr_jget(E, c, missing, V), V == 'PASS'), CL),
    length(CL, C),
    findall(1, (member(R, Rows), pr_jget(R, external, json([]), E),
                pr_jget(E, cocolog, missing, V), V == 'PASS'), CoL),
    length(CoL, Co),
    Summary = json([tag-Tag, total-N, passed-Passed,
                    external-json([python-Py, c-C, cocolog-Co])]),
    json_codes(Summary, Codes), append(Codes, [10], Cs),
    format(atom(File), '~w/summary.json', [TagDir]),
    write_file_from_codes(File, Cs),
    format("plan bench: ~w/~w passed; external python ~w c ~w cocolog ~w~n",
           [Passed, N, Py, C, Co]).

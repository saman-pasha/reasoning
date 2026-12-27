%% coding/workflow/bench_plan_m.pl -- M arm (model backend only) on a
%% coding/plan task, with complete implementations in Python, C and
%% Cocolog tested against the task's hidden cases. One direct model call
%% per language; no reasoning endpoint and no reasoning loop.
%%
%%     cocolog -s coding/workflow/bench_plan_m.pl -- --task triangle_kind --out DIR
%%
%% Writes DIR/<lang>/{reply.txt, model.<ext>, driver.*, result.json,
%% run.err / compile.err} for lang in python, c, cocolog, and
%% DIR/summary.json. Exit 0 only when every language passes every case.

:- use_module(library(reasoning/live)).
:- use_module(library(json)).
:- use_module(library(process)).
:- use_module(library(os)).
:- use_module('coding/plan/tasks.pl').

main :-
    current_prolog_flag(argv, [_|Args0]),
    catch(bpm_main(Args0), E, (bpm_error(E), halt(1))).

bpm_error(bpm_usage(Why)) :- !,
    format(user_error, "usage error: ~w~n", [Why]).
bpm_error(E) :-
    format(user_error, "error: ~w~n", [E]).

bpm_main(Args) :-
    bpm_parse(Args, bpm_opts(Task, Out0)),
    (   Out0 == ''
    ->  format(atom(Out), 'coding/workflow/runs/plan-m-~w', [Task])
    ;   Out = Out0
    ),
    bpm_ensure_dir(Out),
    (   bpm_contract(Task, _, _, _)
    ->  true
    ;   format(atom(Why), 'no contract for task ~w in this M harness', [Task]),
        throw(bpm_usage(Why))
    ),
    plan_task(Task, F, Text, Cases),
    nb_setval('$bpm_rows', []),
    forall(member(Lang, [python, c, cocolog]),
           bpm_run_lang(Lang, Task, F, Text, Cases, Out)),
    nb_getval('$bpm_rows', RowsRev),
    reverse(RowsRev, Rows),
    bpm_print_totals(Rows, Out),
    bpm_write_summary(Out, Task, Rows),
    bpm_all_pass(Rows, Pass),
    (   Pass == yes -> halt(0) ; halt(1) ).

bpm_parse(Args, Opts) :-
    bpm_loop(Args, bpm_opts(triangle_kind, ''), Opts).

bpm_loop([], O, O).
bpm_loop(['--task', T|As], bpm_opts(_, Out), O) :- !,
    bpm_loop(As, bpm_opts(T, Out), O).
bpm_loop(['--out', D|As], bpm_opts(T, _), O) :- !,
    bpm_loop(As, bpm_opts(T, D), O).
bpm_loop([X|_], _, _) :-
    format(atom(Why), 'unknown argument ~w', [X]),
    throw(bpm_usage(Why)).

bpm_contract('triangle_kind', triangle_kind,
    'long long triangle_kind(long long a, long long b, long long c)',
    'triangle_kind(A, B, C, Result)').

bpm_ensure_dir(Dir) :-
    (   catch(make_directory(Dir), _, fail) -> true ; true ).

bpm_file(Out, Name, File) :-
    atom_concat(Out, '/', O1),
    atom_concat(O1, Name, File).

bpm_lang_dir(Out, Lang, Dir) :-
    atom_concat(Out, '/', O1),
    atomic_list_concat([O1, Lang], Dir),
    bpm_ensure_dir(Dir).

bpm_run_lang(Lang, Task, F, Text, Cases, Out) :-
    bpm_lang_dir(Out, Lang, Dir),
    length(Cases, Total),
    bpm_cases_raised(Cases, HasRaised),
    bpm_prompt(Lang, Task, F, Cases, HasRaised, Text, System, User),
    get_time(T0),
    reason_live_stats_reset,
    (   catch(lv_ask(bpm_lang(Lang), System, User, Reply), _, fail)
    ->  Have = yes
    ;   Have = no, Reply = ''
    ),
    get_time(T1),
    ModelSec is round((T1 - T0) * 1000) / 1000,
    reason_live_stats(Stats),
    bpm_stat(Stats, calls, 0, Calls),
    bpm_stat(Stats, prompt_tokens, 0, Prompt),
    bpm_stat(Stats, completion_tokens, 0, Completion),
    bpm_file(Dir, 'reply.txt', ReplyFile),
    atom_codes(Reply, ReplyCodes),
    write_file_from_codes(ReplyFile, ReplyCodes),
    bpm_extract_code(Reply, Code),
    bpm_write_source(Lang, Task, Dir, Code, SrcFile, DriverFile),
    bpm_test_lang(Lang, Dir, SrcFile, DriverFile, Cases, F, HasRaised, Right, Outcome),
    get_time(T2),
    TotalSec is round((T2 - T0) * 1000) / 1000,
    ( Have == yes -> HaveJ = @(true) ; HaveJ = @(false) ),
    ( Right =:= Total -> Pass = true ; Pass = false ),
    ( Pass == true -> PassJ = @(true) ; PassJ = @(false) ),
    bpm_outcome_json(Outcome, OutcomeJ),
    Row = json([task-Task, arm-m, lang-Lang, pass-PassJ,
                have_reply-HaveJ, cases_right-Right, cases_total-Total,
                outcome-OutcomeJ,
                calls-Calls, prompt_tokens-Prompt,
                completion_tokens-Completion,
                model_seconds-ModelSec, total_seconds-TotalSec]),
    bpm_write_json(Dir, 'result.json', Row),
    ( Pass == true -> PassS = true ; PassS = false ),
    format("m ~w/~w pass=~w cases=~d/~d calls=~w prompt=~d completion=~d model=~ws total=~ws~n",
           [Task, Lang, PassS, Right, Total, Calls, Prompt, Completion,
            ModelSec, TotalSec]),
    nb_getval('$bpm_rows', Rows),
    nb_setval('$bpm_rows', [Row|Rows]).

bpm_stat(Stats, Key, Default, Value) :-
    (   memberchk(Key-Value0, Stats), integer(Value0)
    ->  Value = Value0
    ;   Value = Default
    ).

%% ---- prompts -----------------------------------------------------------

bpm_cases_raised(Cases, yes) :-
    member(_-raised(_), Cases), !.
bpm_cases_raised(_, no).

bpm_prompt(python, _Task, F, Cases, HasRaised, Text, System, User) :-
    System = 'You are a Python 3 programmer. Reply with only Python code, no markdown fences and no explanation.',
    bpm_case_count(Cases, NParams),
    bpm_param_names(NParams, Names),
    atomic_list_concat(Names, ', ', ArgText),
    (   HasRaised == yes
    ->  ErrorText = 'When the task says to raise a named error, raise an Exception whose message is exactly the error name.'
    ;   ErrorText = 'Return the value the task specifies for every input, including invalid ones.'
    ),
    format(atom(User),
'Write only Python 3 code defining the function ~w(~w).
Do not include tests, a main program or markdown fences.
Task:
~w
Use Python int for int, float for float, str for string, list for list.
~w

Reply with only the Python function ~w.',
           [F, ArgText, Text, ErrorText, F]).

bpm_prompt(c, Task, F, _Cases, HasRaised, Text, System, User) :-
    System = 'You are a C programmer. Reply with only C17 code, no markdown fences and no explanation.',
    bpm_contract(Task, F, CSig, _),
    (   HasRaised == yes
    ->  ErrorText = 'A global const char *pg_error is provided by the driver; do not define it. On a raised error set pg_error to the error name and return 0. Otherwise return the value.'
    ;   ErrorText = 'Return the value the task specifies for every input, including invalid ones.'
    ),
    format(atom(User),
'Write only C17 code defining the function with this signature:
~w
Do not include main(), a test program, or markdown fences.
Task:
~w
~w

Reply with only the C function.',
           [CSig, Text, ErrorText]).

bpm_prompt(cocolog, Task, F, _Cases, HasRaised, Text, System, User) :-
    System = 'You are a Cocolog programmer. Reply with only Cocolog clauses, no markdown fences and no explanation.',
    bpm_contract(Task, F, _, KSig),
    (   HasRaised == yes
    ->  ErrorText = 'Use integers for int. When the task says to raise a named error, execute throw(program_error(Name)) with that error name.'
    ;   ErrorText = 'Use integers for int. Return the value the task specifies for every input, including invalid ones.'
    ),
    format(atom(User),
'Write only Cocolog clauses defining the predicate ~w, where the last argument is the int result.
Do not define main/0, modules, or tests.
Task:
~w
~w

Reply with only the Cocolog predicate clauses.',
           [KSig, Text, ErrorText]).

bpm_case_count([Args-_|_], N) :- !,
    length(Args, N).
bpm_case_count([], 0).

bpm_param_names(N, Names) :-
    findall(A, ( between(1, N, I), bpm_param_name(I, A) ), Names).

bpm_param_name(1, a) :- !.
bpm_param_name(2, b) :- !.
bpm_param_name(3, c) :- !.
bpm_param_name(N, A) :-
    format(atom(A), 'p~w', [N]).

%% ---- code extraction ---------------------------------------------------

bpm_extract_code(Reply, Code) :-
    atom_codes(Reply, Codes),
    bpm_split_lines(Codes, Lines),
    include(bpm_code_line, Lines, Keep),
    bpm_join_lines(Keep, CodeCodes),
    atom_codes(Code, CodeCodes).

bpm_split_lines([], []) :- !.
bpm_split_lines(Codes, [L|Ls]) :-
    bpm_take_line(Codes, LCs, Rest),
    atom_codes(L, LCs),
    bpm_split_lines(Rest, Ls).

bpm_take_line([], [], []) :- !.
bpm_take_line([10|Cs], [], Cs) :- !.
bpm_take_line([C|Cs], [C|Ws], Rest) :-
    bpm_take_line(Cs, Ws, Rest).

bpm_code_line(Line) :-
    atom_codes(Line, Cs),
    bpm_skip_ws(Cs, Rest),
    ( Rest = [96, 96, 96|_] -> fail ; true ).

bpm_skip_ws([C|Cs], Rest) :-
    memberchk(C, [9, 13, 32]), !,
    bpm_skip_ws(Cs, Rest).
bpm_skip_ws(Cs, Cs).

bpm_join_lines([], []) :- !.
bpm_join_lines([L], LCs) :- !,
    atom_codes(L, LCs).
bpm_join_lines([L|Ls], Codes) :-
    atom_codes(L, LCs),
    bpm_join_lines(Ls, Rest),
    append(LCs, [10|Rest], Codes).

bpm_write_atom(File, Atom) :-
    atom_codes(Atom, Codes),
    write_file_from_codes(File, Codes).

%% ---- write source and drivers -----------------------------------------

bpm_write_source(python, Task, Dir, Code, SrcFile, DriverFile) :-
    bpm_file(Dir, 'model.py', SrcFile),
    bpm_write_atom(SrcFile, Code),
    bpm_python_driver_lines(Lines),
    atomic_list_concat(Lines, '\n', Driver),
    bpm_file(Dir, 'driver.py', DriverFile),
    bpm_write_atom(DriverFile, Driver),
    bpm_write_cases_json(Task, Dir).

bpm_write_source(c, _Task, Dir, Code, SrcFile, DriverFile) :-
    bpm_file(Dir, 'model.c', SrcFile),
    bpm_write_atom(SrcFile, Code),
    bpm_file(Dir, 'driver.c', DriverFile).

bpm_write_source(cocolog, _Task, Dir, Code, SrcFile, DriverFile) :-
    bpm_file(Dir, 'model.pl', SrcFile),
    bpm_write_atom(SrcFile, Code),
    bpm_file(Dir, 'driver.pl', DriverFile).

bpm_write_cases_json(Task, Dir) :-
    bpm_file(Dir, 'cases.json', F),
    plan_task(Task, _, _, Cases),
    findall(json([args-Args, outcome-OJ]),
            ( member(Args-Out, Cases),
              bpm_outcome_json(Out, OJ)
            ),
            Js),
    json_codes(Js, Codes),
    append(Codes, [10], Cs),
    write_file_from_codes(F, Cs).

bpm_outcome_json(value(V), json([kind-value, value-V])) :- !.
bpm_outcome_json(raised(K), json([kind-raised, error-K])) :- !.
bpm_outcome_json(ok(R, T), json([kind-ok, right-R, total-T])) :- !.
bpm_outcome_json(cases_failed(R, T), json([kind-cases_failed, right-R, total-T])) :- !.
bpm_outcome_json(compile_failed(Exit, Out), json([kind-compile_failed, exit-Exit, output-Out])) :- !.
bpm_outcome_json(no_result(Exit, Out), json([kind-no_result, exit-Exit, output-Out])) :- !.
bpm_outcome_json(X, json([kind-other, term-X])).

bpm_python_driver_lines([
'import importlib.util, json, sys',
'mod_path, cases_path, fn_name = sys.argv[1], sys.argv[2], sys.argv[3]',
'spec = importlib.util.spec_from_file_location("model", mod_path)',
'mod = importlib.util.module_from_spec(spec)',
'spec.loader.exec_module(mod)',
'fn = getattr(mod, fn_name)',
'cases = json.load(open(cases_path))',
'passed = 0',
'fails = []',
'for i, c in enumerate(cases, 1):',
'    exp = c["outcome"]',
'    try:',
'        got = fn(*c["args"])',
'        if exp["kind"] == "value":',
'            want = exp["value"]',
'            if isinstance(want, bool):',
'                ok = got is want',
'            elif isinstance(want, int):',
'                ok = isinstance(got, int) and not isinstance(got, bool) and got == want',
'            elif isinstance(want, float):',
'                ok = isinstance(got, (int, float)) and abs(got - want) <= 1e-9 * max(1.0, abs(want))',
'            else:',
'                ok = got == want',
'            outcome = {"kind": "value", "value": got}',
'        else:',
'            ok = False',
'            outcome = {"kind": "value", "value": got}',
'    except Exception as e:',
'        msg = str(e).strip()',
'        kind = msg.split()[0] if msg else e.__class__.__name__',
'        outcome = {"kind": "raised", "error": kind}',
'        ok = exp["kind"] == "raised" and kind == exp["error"]',
'    if ok:',
'        passed += 1',
'    else:',
'        fails.append({"case": i, "want": exp, "got": outcome})',
'print(passed, len(cases))'
]).

%% ---- test implementations ---------------------------------------------

bpm_test_lang(python, Dir, SrcFile, DriverFile, Cases, F, _HasRaised, Right, Outcome) :-
    length(Cases, Total),
    bpm_file(Dir, 'cases.json', CasesFile),
    format(atom(Cmd),
           'cd ~w && python3 -I -B ~w ~w ~w ~w 2>run.err',
           [Dir, DriverFile, SrcFile, CasesFile, F]),
    bpm_run_cmd(Cmd, 30000, Out, Exit),
    bpm_parse_outcome(Exit, Out, Total, Right, Outcome).

bpm_test_lang(c, Dir, _SrcFile, DriverFile, Cases, F, HasRaised, Right, Outcome) :-
    length(Cases, Total),
    bpm_write_c_driver(Dir, DriverFile, Cases, F, HasRaised),
    bpm_file(Dir, 'prog', Prog),
    format(atom(Cmd), 'cd ~w && clang -std=c17 -O0 -o ~w ~w 2>compile.err',
           [Dir, Prog, DriverFile]),
    bpm_run_cmd(Cmd, 120000, CompileOut, CompileExit),
    (   CompileExit =:= 0
    ->  format(atom(RunCmd), 'cd ~w && ./prog 2>run.err', [Dir]),
        bpm_run_cmd(RunCmd, 30000, Out, Exit),
        bpm_parse_outcome(Exit, Out, Total, Right, Outcome)
    ;   Right = 0,
        Outcome = compile_failed(CompileExit, CompileOut)
    ).

bpm_test_lang(cocolog, Dir, _SrcFile, DriverFile, Cases, F, _HasRaised, Right, Outcome) :-
    length(Cases, Total),
    bpm_write_cocolog_driver(Dir, DriverFile, Cases, F),
    bpm_cocolog_bin(Bin),
    format(atom(Cmd), 'cd ~w && ~w -s driver.pl 2>run.err',
           [Dir, Bin]),
    bpm_run_cmd(Cmd, 60000, Out, Exit),
    bpm_parse_outcome(Exit, Out, Total, Right, Outcome).

bpm_cocolog_bin(Bin) :-
    current_prolog_flag(executable, Bin).

bpm_run_cmd(Cmd, Ms, OutAtom, Exit) :-
    catch(proc_run(Cmd, Ms, OutCodes, Exit0), E,
          ( OutCodes = [], Exit0 = error(E) )),
    atom_codes(OutAtom, OutCodes),
    Exit = Exit0.

bpm_parse_outcome(Exit, Out0, Total, Right, Outcome) :-
    bpm_trim(Out0, Out),
    bpm_last_line(Out, Last),
    (   bpm_parse_counts(Last, Right0, Total0)
    ->  Right = Right0,
        (   Right0 =:= Total, Total0 =:= Total
        ->  Outcome = ok(Right0, Total0)
        ;   Outcome = cases_failed(Right0, Total0)
        ),
        _ = Exit
    ;   Right = 0,
        Outcome = no_result(Exit, Out)
    ).

bpm_last_line(Atom, Last) :-
    atom_codes(Atom, Codes),
    bpm_split_lines(Codes, Lines0),
    exclude(==(''), Lines0, Lines),
    ( Lines == [] -> Last = '' ; last(Lines, Last) ).

bpm_parse_counts(Atom, Right, Total) :-
    atom_codes(Atom, Codes),
    bpm_split_tokens(Codes, Toks),
    Toks = [A, B],
    atom_number(A, Right),
    atom_number(B, Total),
    integer(Right), integer(Total).

bpm_split_tokens([], []) :- !.
bpm_split_tokens([C|Cs], Toks) :-
    memberchk(C, [9, 10, 13, 32]), !,
    bpm_split_tokens(Cs, Toks).
bpm_split_tokens(Cs, [T|Ts]) :-
    bpm_take_token(Cs, TC, Rest),
    atom_codes(T, TC),
    bpm_split_tokens(Rest, Ts).

bpm_take_token([], [], []) :- !.
bpm_take_token([C|Cs], [], Cs) :-
    memberchk(C, [9, 10, 13, 32]), !.
bpm_take_token([C|Cs], [C|TC], Rest) :-
    bpm_take_token(Cs, TC, Rest).

bpm_trim(Atom, Trimmed) :-
    atom_codes(Atom, Codes),
    reverse(Codes, R0),
    bpm_drop_ws(R0, R1),
    reverse(R1, F0),
    bpm_drop_ws(F0, F1),
    atom_codes(Trimmed, F1).

bpm_drop_ws([C|Cs], Out) :-
    memberchk(C, [9, 10, 13, 32]), !,
    bpm_drop_ws(Cs, Out).
bpm_drop_ws(Cs, Cs).

%% ---- C driver ----------------------------------------------------------

bpm_write_c_driver(_Dir, DriverFile, Cases, F, HasRaised) :-
    bpm_c_driver_lines(Cases, F, HasRaised, Lines),
    atomic_list_concat(Lines, '\n', Text),
    bpm_write_atom(DriverFile, Text).

bpm_c_driver_lines(Cases, F, HasRaised, Lines) :-
    length(Cases, Total),
    (   HasRaised == yes
    ->  PgLine = 'const char *pg_error = 0;'
    ;   PgLine = '/* no error channel needed for this task */'
    ),
    Header = [
'#include <stdio.h>',
'#include <string.h>',
'#include <stdint.h>',
'#include <stdbool.h>',
'#include <stdlib.h>',
PgLine,
'#include "model.c"',
'int main(void) {',
'    int passed = 0;'
    ],
    format(atom(TotalLine), '    int total = ~w;', [Total]),
    findall(BlockLines,
            ( nth1(I, Cases, Args-Expected),
              bpm_c_case_block(I, F, Args, Expected, HasRaised, BlockLines)
            ),
            Blocks),
    append(Header, [TotalLine], H1),
    bpm_flatten_blocks(Blocks, CaseLines),
    append(H1, CaseLines, H2),
    Footer = [
'    printf("%d %d\\n", passed, total);',
'    return 0;',
'}'
    ],
    append(H2, Footer, Lines).

bpm_flatten_blocks([], []).
bpm_flatten_blocks([Ls|Rest], Out) :-
    append(Ls, RestOut, Out),
    bpm_flatten_blocks(Rest, RestOut).

bpm_c_case_block(_I, F, Args, value(Want), no, Lines) :-
    bpm_c_call(F, Args, Call),
    format(atom(L), '    { long long got = ~w; if (got == ~w) passed++; }',
           [Call, Want]),
    Lines = [L].
bpm_c_case_block(_I, F, Args, value(Want), yes, Lines) :-
    bpm_c_call(F, Args, Call),
    format(atom(L1), '    pg_error = 0;', []),
    format(atom(L2), '    { long long got = ~w; (void)got; if (pg_error == 0 && got == ~w) passed++; }',
           [Call, Want]),
    Lines = [L1, L2].
bpm_c_case_block(_I, F, Args, raised(Kind), yes, Lines) :-
    bpm_c_call(F, Args, Call),
    format(atom(L1), '    pg_error = 0;', []),
    format(atom(L2), '    { long long got = ~w; (void)got; if (pg_error && strcmp(pg_error, "~w") == 0) passed++; }',
           [Call, Kind]),
    Lines = [L1, L2].

bpm_c_call(F, Args, Call) :-
    bpm_atom_args(Args, Atoms),
    atomic_list_concat(Atoms, ', ', ArgText),
    format(atom(Call), '~w(~w)', [F, ArgText]).

bpm_atom_args([], []).
bpm_atom_args([A|As], [Atom|Atoms]) :-
    format(atom(Atom), '~w', [A]),
    bpm_atom_args(As, Atoms).

%% ---- Cocolog driver ---------------------------------------------------

bpm_write_cocolog_driver(_Dir, DriverFile, Cases, F) :-
    findall(Clause,
            ( nth1(I, Cases, Args-Expected),
              bpm_cocolog_case_clause(I, F, Args, Expected, Clause)
            ),
            Clauses),
    length(Cases, Total),
    atomic_list_concat(Clauses, '\n', CasesText),
    format(atom(Head),
':- use_module(''model.pl'').

main :-
    bpm_driver_run(1, 0, Passed),
    write(Passed), write('' ''), write(~w), nl,
    halt(0).

bpm_driver_run(I, Acc, Out) :-
    (   I > ~w
    ->  Out = Acc
    ;   (   catch(bpm_driver_case(I), _, fail)
        ->  Acc1 is Acc + 1
        ;   Acc1 = Acc
        ),
        I1 is I + 1,
        bpm_driver_run(I1, Acc1, Out)
    ).
',
           [Total, Total]),
    atomic_list_concat([Head, CasesText], '\n', Text),
    bpm_write_atom(DriverFile, Text).

bpm_cocolog_case_clause(I, F, Args, value(Want), Clause) :-
    bpm_cocolog_call(F, Args, Call),
    format(atom(Clause),
'bpm_driver_case(~w) :-
    catch(~w, _, fail),
    Got =:= ~w.',
           [I, Call, Want]).

bpm_cocolog_case_clause(I, F, Args, raised(Kind), Clause) :-
    bpm_cocolog_call(F, Args, Call),
    format(atom(Clause),
'bpm_driver_case(~w) :-
    catch((~w, fail), program_error(K), (K == ~w)).',
           [I, Call, Kind]).

bpm_cocolog_call(F, Args, Call) :-
    bpm_atom_args(Args, Atoms),
    atomic_list_concat(Atoms, ', ', ArgText),
    format(atom(Call), '~w(~w, Got)', [F, ArgText]).

%% ---- summary ----------------------------------------------------------

bpm_print_totals(Rows, Out) :-
    length(Rows, N),
    findall(1, ( member(R, Rows), bpm_json_get(R, pass, @(false), @(true)) ), Ps),
    length(Ps, Passed),
    findall(V, ( member(R, Rows), bpm_json_get(R, cases_right, 0, V), integer(V) ), Rights),
    sum_list(Rights, Right),
    findall(V, ( member(R, Rows), bpm_json_get(R, cases_total, 0, V), integer(V) ), Totals),
    sum_list(Totals, Total),
    findall(V, ( member(R, Rows), bpm_json_get(R, calls, 0, V), integer(V) ), CallsL),
    sum_list(CallsL, Calls),
    findall(V, ( member(R, Rows), bpm_json_get(R, prompt_tokens, 0, V), integer(V) ), PromptL),
    sum_list(PromptL, Prompt),
    findall(V, ( member(R, Rows), bpm_json_get(R, completion_tokens, 0, V), integer(V) ), CompletionL),
    sum_list(CompletionL, Completion),
    findall(V, ( member(R, Rows), bpm_json_get(R, model_seconds, 0, V), number(V) ), ModelL),
    sum_list(ModelL, Model0), Model is round(Model0 * 1000) / 1000,
    findall(V, ( member(R, Rows), bpm_json_get(R, total_seconds, 0, V), number(V) ), TotalL),
    sum_list(TotalL, Total0), TotalSec is round(Total0 * 1000) / 1000,
    format("totals: languages ~d/~d cases ~d/~d calls ~d prompt ~d completion ~d model ~ws total ~ws~n",
           [Passed, N, Right, Total, Calls, Prompt, Completion, Model, TotalSec]),
    format("summary: ~w/summary.json~n", [Out]).

bpm_all_pass(Rows, Pass) :-
    findall(1, ( member(R, Rows), bpm_json_get(R, pass, @(false), @(true)) ), Ps),
    length(Rows, N),
    length(Ps, K),
    ( K =:= N -> Pass = yes ; Pass = no ).

bpm_write_summary(Out, Task, Rows) :-
    Json = json([task-Task, arm-m, languages-Rows]),
    bpm_write_json(Out, 'summary.json', Json).

bpm_write_json(Dir, Name, Json) :-
    bpm_file(Dir, Name, File),
    json_codes(Json, Codes),
    append(Codes, [10], Cs),
    write_file_from_codes(File, Cs).

bpm_json_get(json(Pairs), Key, Default, Value) :-
    (   memberchk(Key-Value0, Pairs)
    ->  Value = Value0
    ;   Value = Default
    ).

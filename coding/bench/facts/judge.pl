%% coding/bench/facts/judge.pl -- ONE JUDGE for both sides of the benchmark: it
%% runs a program in Python, C or Cocolog on the cases of a task.
%%
%%     fj_prepare(+Dir, +Tag, +Side, +Task, +Cases)
%%     fj_judge(+Dir, +Tag, +Lang, -Verdict)
%%
%% Side is facts (the program that the reasoning wrote from facts) or code (the
%% one that the model wrote). Dir has, or will have, solution.py, solution.c and
%% solution.pl. fj_prepare/5 writes the files of the cases, Tag.json and Tag.c, the
%% C file that holds the program, Tag_program.c, and the command Tag.sh: `sh Tag.sh
%% LANG...' exits with 0 where the program of each language is right in every case,
%% and says what is not.
%%
%% Verdict is verdict(Status, Right, Total, Said). Status is right, wrong (it ran to
%% its end, and some case is not right), no_program, no_build (C that does not
%% compile), or broken (it did not come to its end). Said is what the command said.
%%
%% The sides differ in one thing alone, the form of a text and of a list in C. The
%% model is given the types of task.h; the reasoning's writer has its own, and the
%% judge turns one into the other (fj_adapter/3). The values, the comparison and the
%% words of a case that is not right are the same.
%%
%% THE PROGRAM IS A FILE OF ITS OWN (3.2.0, before the first run): in C it is compiled
%% apart from the cases, with no header but the ones that it names, so that a helper
%% may have the name `link' or `wait'. In C each case calls the function twice and the
%% second answer counts, for in Python and in Cocolog one process runs all cases: a
%% program that keeps a sum from one call to the next is right in none of them.
%% A case that does not end is ended, in each language, and says so; after five such
%% cases the others are not run.
%%
%% A task is json([name-N, params-[json([name-P, type-T]), ...], returns-T, ...]);
%% a case is json([args-Vs, result-V]) or json([args-Vs, raises-Name]).

:- use_module('coding/shell.pl').
:- use_module(library(json)).
:- use_module(library(os)).
:- use_module(library(process)).

%% The files of this directory are found as it is loaded: a program that uses them
%% may change the working directory afterwards.
:- dynamic fj_home/1.
:- absolute_file_name('coding/bench/facts', D), retractall(fj_home(_)), assertz(fj_home(D)).

fj_languages([python, c, cocolog]).

fj_file(python, 'solution.py').
fj_file(c, 'solution.c').
fj_file(cocolog, 'solution.pl').

fj_prepare(Dir, Tag, Side, Task, Cases) :-
    fj_path(Dir, Tag, '.json', JF), json_codes(Cases, JCs), write_file_from_codes(JF, JCs),
    fj_types_h(TH), fj_path(Dir, 'types', '.h', HF), fj_write(HF, TH),
    ( Side == code -> fj_task_h(Task, KH), fj_path(Dir, 'task', '.h', KF), fj_write(KF, KH) ; true ),
    fj_c_program(Side, Task, Cases, C, U), fj_path(Dir, Tag, '.c', CF), fj_write(CF, C), atom_concat(Tag, '_program', TagP), fj_path(Dir, TagP, '.c', UF), fj_write(UF, U),
    length(Cases, N), fj_script(Tag, Task, N, Sh), fj_path(Dir, Tag, '.sh', SF), fj_write(SF, Sh).

fj_path(Dir, Tag, Ext, File) :- atomic_list_concat([Dir, '/', Tag, Ext], File).

fj_write(File, Atom) :- atom_codes(Atom, Cs), write_file_from_codes(File, Cs).

%% ---- a verdict ------------------------------------------------------------------

fj_judge(Dir, Tag, Lang, Verdict) :-
    fj_file(Lang, Name), atomic_list_concat([Dir, '/', Name], File),
    (   exists_file(File)
    ->  codegen_env_prefix('', Env), codegen_shell_quote(Dir, QD),
        format(atom(Cmd), 'cd ~w && ~wsh ~w.sh ~w 2>&1', [QD, Env, Tag, Lang]),
        ( catch(proc_run(Cmd, 240000, Cs, Exit), _, fail) -> true ; Cs = [], Exit = 126 ),
        atom_codes(Said, Cs),
        fj_read(Said, Exit, Verdict)
    ;   Verdict = verdict(no_program, 0, 0, '')
    ).

fj_read(Said, Exit, verdict(Status, Right, Total, Said)) :-
    atomic_list_concat(Ls0, '\n', Said), exclude(==(''), Ls0, Ls),
    (   last(Ls, L), atomic_list_concat(['RIGHT', R0, 'OF', T0], ' ', L), atom_number(R0, Right), atom_number(T0, Total)
    ->  ( Exit == 0, Right =:= Total -> Status = right ; Status = wrong )
    ;   Right = 0, Total = 0,
        ( memberchk('NO BUILD', Ls) -> Status = no_build ; Status = broken )
    ).

%% ---- the command ----------------------------------------------------------------

%% A program is right where its last line says so: one that ends the process with
%% status 0 before its last case is not.
%% What a run has said is cut to 60 lines, and its last line is one of them. It begins with
%% a newline, for a program may have written something before it.
fj_script(Tag, Task, N, Sh) :-
    fj_home(Home), codegen_shell_quote(Home, H),
    current_prolog_flag(executable, Exe), codegen_shell_quote(Exe, Q),
    fj_get(Task, name, Name), fj_task_types(Task, Ps, R),
    atomic_list_concat([R|Ps], ' ', Types0), fj_quoted_words([R|Ps], Types0, Types),
    atomic_list_concat([
        '#!/bin/sh\n# ', Tag, '.sh LANG...: the cases of this task, for the program of each language\n',
        'bad=0\n',
        'run() { t=$1; shift; out=$(timeout -k 1 "$t" "$@" 2>&1); s=$?\n',
        '  case $s in 124|137) out="$out\nthe program does not end in $t s";; esac; }\n',
        'for lang; do\n',
        '  case $lang in\n',
        '  python) run 60 python3 -I -B -u ', H, '/drive.py solution.py ', Tag, '.json ', Name, ' ', Types, ' ;;\n',
        '  c) if out=$(timeout -k 1 120 clang -std=gnu17 -O2 -w -I ', H, ' -o ', Tag, '.run ', Tag, '.c ', Tag, '_program.c -lm 2>&1); then\n',
        '       run 60 ./', Tag, '.run\n',
        '     else out=$(printf "%s\\n" "$out" | head -40; echo "NO BUILD"); fi ;;\n',
        '  cocolog) run 100 ', Q, ' -s ', H, '/drive.pl -- solution.pl ', Tag, '.json ', Name, ' ', Types, ' ;;\n',
        '  *) out="no language $lang" ;;\n',
        '  esac\n',
        '  [ $# -gt 1 ] && echo "$lang:"\n',
        '  printf "%s\\n" "$out" | cut -c1-600 | awk \'NR < 60 { print; next } { last = $0 } END { if (NR >= 60) print last }\'\n',
        '  case "$out" in *"RIGHT ', N, ' OF ', N, '") ;; *) bad=1 ;; esac\n',
        'done\n',
        'exit $bad\n'], Sh).

fj_quoted_words(Ws, _, T) :- findall(Q, ( member(W, Ws), codegen_shell_quote(W, Q) ), Qs), atomic_list_concat(Qs, ' ', T).

fj_get(json(Ps), K, V) :- memberchk(K-V, Ps).

fj_task_types(Task, Ps, R) :-
    fj_get(Task, params, PJ), findall(T, ( member(P, PJ), fj_get(P, type, T) ), Ps), fj_get(Task, returns, R).

%% ---- C: the types, the signature ------------------------------------------------

fj_c_type(int, 'int64_t', int).
fj_c_type(float, 'double', float).
fj_c_type(bool, 'bool', bool).
fj_c_type(string, 'Str', string).
fj_c_type('list(int)', 'IntList', ints).
fj_c_type('list(float)', 'FloatList', floats).
fj_c_type('list(string)', 'StrList', strings).
fj_c_type('list(list(int))', 'IntListList', rows).

fj_type_line('Str', 'typedef struct { int64_t n; const int32_t *c; } Str;          /* n characters, each a Unicode code point */').
fj_type_line('IntList', 'typedef struct { int64_t n; const int64_t *v; } IntList;      /* n elements */').
fj_type_line('FloatList', 'typedef struct { int64_t n; const double *v; } FloatList;     /* n elements */').
fj_type_line('StrList', 'typedef struct { int64_t n; const Str *v; } StrList;          /* n texts */').
fj_type_line('IntListList', 'typedef struct { int64_t n; const IntList *v; } IntListList;  /* n lists */').

fj_needs('StrList', 'Str').
fj_needs('IntListList', 'IntList').

fj_types_h(H) :-
    findall(L, fj_type_line(_, L), Ls),
    append(['#ifndef TASK_H', '#define TASK_H', '#include <stdbool.h>', '#include <stdint.h>'|Ls],
           ['#ifndef FJ_FACTS', '_Noreturn void fail(const char *name);', '#endif', '#endif', ''], All),
    atomic_list_concat(All, '\n', H).

%% task.h, as the model is shown it: the types of this task's signature alone, and fail()
%% where the task has an error.
fj_task_h(Task, H) :-
    fj_task_types(Task, Ps, R),
    findall(C, ( member(T, [R|Ps]), fj_c_type(T, C, _) ), Cs0),
    findall(C, ( member(C0, Cs0), ( fj_needs(C0, C) ; C = C0 ) ), Cs1),
    findall(L, ( fj_type_line(C, L), memberchk(C, Cs1) ), Ls),
    ( fj_has_error(Task) -> F = ['_Noreturn void fail(const char *name);                       /* raises the error with this name */'] ; F = [] ),
    append(['#ifndef TASK_H', '#define TASK_H', '#include <stdbool.h>', '#include <stdint.h>'|Ls], F, Ls1),
    append(Ls1, ['#endif', ''], Ls2),
    atomic_list_concat(Ls2, '\n', H).

fj_has_error(Task) :- fj_get(Task, errors, [_|_]).

fj_c_signature(Task, Sig) :-
    fj_get(Task, name, Name), fj_get(Task, params, PJ), fj_get(Task, returns, R), fj_c_type(R, RC, _),
    findall(A, ( member(P, PJ), fj_get(P, name, N), fj_get(P, type, T), fj_c_type(T, C, _), atomic_list_concat([C, ' ', N], A) ), As),
    atomic_list_concat(As, ', ', AT), atomic_list_concat([RC, ' ', Name, '(', AT, ')'], Sig).

%% ---- C: the program of the cases -------------------------------------------------

%% C has the cases, U the program and three functions beside it: fj_call/N calls the
%% task's function with the values of types.h, fj_arm says where an error goes back to,
%% and fj_told names the error. The model's program is compiled beside the task.h that it
%% was shown, and nothing more: a type or a `fail' that the task does not need is free.
fj_c_program(Side, Task, Cases, C, U) :-
    fj_get(Task, name, Name), fj_task_types(Task, Ps, R),
    fj_adapter(Side, Task, Head, Adapter),
    fj_c_cases(Cases, 1, Name, Ps, R, Fs, Calls),
    ( fj_has_error(Task) -> Def = '#define FJ_FAIL\n' ; Def = '' ), ( Side == code -> TH = 'task.h' ; TH = 'types.h' ),
    atomic_list_concat([Def, '#include "types.h"\n#include "drive.h"\n\n', Head, ';\n\n', Fs,
                        'int main(void)\n{\n', Calls,
                        '    printf("\\nRIGHT %d OF %d\\n", fj_right, fj_total);\n    return fj_right == fj_total ? 0 : 1;\n}\n'], C),
    atomic_list_concat(['#include "', TH, '"\n#include "solution.c"\n#include <setjmp.h>\n\n', Adapter], U).

fj_c_cases([], _, _, _, _, '', '').
fj_c_cases([json(Case)|Cs], I, Name, Ps, R, Fs, Calls) :-
    memberchk(args-Args, Case),
    findall(E, ( nth1(K, Ps, T), nth1(K, Args, V), fj_c_value(T, V, E) ), Es), atomic_list_concat(Es, ', ', ET),
    findall(A, ( member(V, Args), json_codes(V, VCs), atom_codes(A, VCs) ), As), atomic_list_concat(As, ', ', AT),
    fj_c_type(R, RC, RK),
    (   memberchk(raises-Want, Case)
    ->  format(atom(Call), '~w(~w) raises ~w', [Name, AT, Want]), fj_c_text(Call, CT), fj_c_text(Want, WT),
        format(atom(F), 'static bool fj_case_~d(bool say)\n{\n    fj_raised = NULL;\n    if (setjmp(fj_back) == 0) {\n        fj_arm(&fj_back);\n        ~w got = fj_call(~w);\n        if (say) { fputs(~w ", and the program gives ", stdout); fj_show_~w(got); puts(""); }\n        return false;\n    }\n    fj_hear();\n    if (fj_raised && strcmp(fj_raised, ~w) == 0) return true;\n    if (say) printf("%s, and the program raises %s\\n", ~w, fj_raised ? fj_raised : "?");\n    return false;\n}\n', [I, RC, ET, CT, RK, WT, CT])
    ;   memberchk(result-Want, Case), fj_c_value(R, Want, WE), json_codes(Want, WCs), atom_codes(WA, WCs),
        format(atom(Call), '~w(~w) is ~w', [Name, AT, WA]), fj_c_text(Call, CT),
        format(atom(F), 'static bool fj_case_~d(bool say)\n{\n    fj_raised = NULL;\n    if (setjmp(fj_back) == 0) {\n        fj_arm(&fj_back);\n        ~w got = fj_call(~w);\n        ~w want = ~w;\n        if (fj_same_~w(got, want)) return true;\n        if (say) { fputs(~w ", and the program gives ", stdout); fj_show_~w(got); puts(""); }\n        return false;\n    }\n    fj_hear();\n    if (say) printf("%s, and the program raises %s\\n", ~w, fj_raised ? fj_raised : "?");\n    return false;\n}\n', [I, RC, ET, RC, WE, RK, CT, RK, CT])
    ),
    format(atom(C1), '    fj_run(fj_case_~d, ~w);\n', [I, CT]),
    I1 is I + 1, fj_c_cases(Cs, I1, Name, Ps, R, Fs1, Calls1),
    atom_concat(F, Fs1, Fs), atom_concat(C1, Calls1, Calls).

fj_c_value(int, V, E) :- !, ( V =:= -9223372036854775808 -> E = 'INT64_MIN' ; format(atom(E), 'INT64_C(~d)', [V]) ).
fj_c_value(float, V, E) :- !, F is float(V), format(atom(E), '(~w)', [F]).
fj_c_value(bool, @(B), B) :- !.
fj_c_value(string, A, E) :- !, atom_codes(A, Cs), fj_c_array('Str', 'int32_t', Cs, E).
fj_c_value(T, L, E) :-
    fj_c_type(T, C, _), atom_concat('list(', T1, T), atom_concat(T2, ')', T1), fj_c_type(T2, CE, _),
    findall(X, ( member(V, L), fj_c_value(T2, V, X) ), Xs), fj_c_array(C, CE, Xs, E).

fj_c_array(C, CE, Xs, E) :-
    length(Xs, N), ( Xs == [] -> Body = '' ; atomic_list_concat(Xs, ', ', Body) ),
    (   N =:= 0 -> format(atom(E), '(~w){0, NULL}', [C])
    ;   format(atom(E), '(~w){~d, (const ~w[]){~w}}', [C, N, CE, Body])
    ).

%% a C string literal: every byte outside plain ASCII as three octal digits
fj_c_text(A, T) :-
    string_bytes(A, Bs, utf8), findall(X, ( member(B, Bs), fj_c_char(B, X) ), Xs), atomic_list_concat(Xs, M), atomic_list_concat(['"', M, '"'], T).

fj_c_char(0'", '\\"') :- !.
fj_c_char(0'\\, '\\\\') :- !.
fj_c_char(0'?, '\\?') :- !.
fj_c_char(B, X) :- B >= 32, B < 127, !, char_code(X, B).
fj_c_char(B, X) :- format(atom(X), '\\~|~`0t~8r~3+', [B]).

%% ---- C: the two forms of a text and of a list --------------------------------------

%% The reasoning's C has PG_str and PG_list, whose elements are PG_val. Only the
%% conversions that the signature needs are written: a program with no list has no PG_list.
fj_adapter(code, Task, Head, A) :- !,
    fj_get(Task, name, Name), fj_call_head(Task, Head), fj_task_types(Task, Ps, _), length(Ps, N),
    findall(X, ( between(1, N, I), format(atom(X), 'a~d', [I]) ), Xs), atomic_list_concat(Xs, ', ', XT),
    format(atom(A), '~w { return ~w(~w); }\nvoid fj_arm(jmp_buf *back) { (void)back; }\nconst char *fj_told(void) { return 0; }\n', [Head, Name, XT]).
fj_adapter(facts, Task, Head, A) :-
    fj_get(Task, name, Name), fj_call_head(Task, Head), fj_task_types(Task, Ps, R), fj_c_type(R, _, RK),
    findall(D, ( member(T, Ps), fj_c_type(T, _, K), fj_in(K, D) ), D0),
    findall(D, fj_out(RK, D), D1), append(D0, D1, D2), fj_once(D2, [], Ds),
    length(Ps, N),
    findall(X, ( between(1, N, I), nth1(I, Ps, T), fj_c_type(T, _, K), fj_in_call(K, I, X) ), Xs), atomic_list_concat(Xs, ', ', XT),
    fj_out_call(RK, O),
    atomic_list_concat(Ds, '\n', DT),
    format(atom(A), '~w\n~w { return ~w(~w(~w)); }\nvoid fj_arm(jmp_buf *back) { PG_handler = back; PG_raised = 0; }\nconst char *fj_told(void) { return PG_raised; }\n', [DT, Head, O, Name, XT]).

fj_call_head(Task, H) :-
    fj_task_types(Task, Ps, R), fj_c_type(R, RC, _),
    findall(P, ( nth1(I, Ps, T), fj_c_type(T, C, _), format(atom(P), '~w a~d', [C, I]) ), Pars), atomic_list_concat(Pars, ', ', PT),
    format(atom(H), '~w fj_call(~w)', [RC, PT]).

fj_once([], _, []).
fj_once([X|Xs], Seen, Ys) :- ( memberchk(X, Seen) -> Ys = Ys1 ; Ys = [X|Ys1] ), fj_once(Xs, [X|Seen], Ys1).

fj_in_call(K, I, X) :- ( memberchk(K, [int, float, bool]) -> format(atom(X), 'a~d', [I]) ; format(atom(X), 'fj_in_~w(a~d)', [K, I]) ).
fj_out_call(K, O) :- ( memberchk(K, [int, float, bool]) -> O = '' ; atom_concat('fj_out_', K, O) ).

fj_in(string, 'static PG_str fj_in_string(Str s) { return (PG_str){s.n, s.c}; }').
fj_in(strings, D) :- ( fj_in(string, D) ; D = 'static PG_list fj_in_strings(StrList l) { PG_val v[l.n + 1]; for (int64_t i = 0; i < l.n; i++) v[i] = (PG_val){.s = fj_in_string(l.v[i])}; return PG_list_of(l.n, v); }' ).
fj_in(ints, 'static PG_list fj_in_ints(IntList l) { PG_val v[l.n + 1]; for (int64_t i = 0; i < l.n; i++) v[i] = (PG_val){.i = l.v[i]}; return PG_list_of(l.n, v); }').
fj_in(floats, 'static PG_list fj_in_floats(FloatList l) { PG_val v[l.n + 1]; for (int64_t i = 0; i < l.n; i++) v[i] = (PG_val){.f = l.v[i]}; return PG_list_of(l.n, v); }').
fj_in(rows, D) :- ( fj_in(ints, D) ; D = 'static PG_list fj_in_rows(IntListList l) { PG_val v[l.n + 1]; for (int64_t i = 0; i < l.n; i++) v[i] = (PG_val){.l = fj_in_ints(l.v[i])}; return PG_list_of(l.n, v); }' ).

fj_out(string, 'static Str fj_out_string(PG_str s) { return (Str){s.n, s.c}; }').
fj_out(strings, D) :- ( fj_out(string, D) ; D = 'static StrList fj_out_strings(PG_list l) { Str *v = malloc((size_t)(l.n + 1) * sizeof *v); for (int64_t i = 0; i < l.n; i++) v[i] = fj_out_string(l.v[i].s); return (StrList){l.n, v}; }' ).
fj_out(ints, 'static IntList fj_out_ints(PG_list l) { int64_t *v = malloc((size_t)(l.n + 1) * sizeof *v); for (int64_t i = 0; i < l.n; i++) v[i] = l.v[i].i; return (IntList){l.n, v}; }').
fj_out(floats, 'static FloatList fj_out_floats(PG_list l) { double *v = malloc((size_t)(l.n + 1) * sizeof *v); for (int64_t i = 0; i < l.n; i++) v[i] = l.v[i].f; return (FloatList){l.n, v}; }').
fj_out(rows, D) :- ( fj_out(ints, D) ; D = 'static IntListList fj_out_rows(PG_list l) { IntList *v = malloc((size_t)(l.n + 1) * sizeof *v); for (int64_t i = 0; i < l.n; i++) v[i] = fj_out_ints(l.v[i].l); return (IntListList){l.n, v}; }' ).

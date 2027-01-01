%% coding/compiler/c.pl -- the program IR written as C.
%%
%%     program_c(+Program, -Text)
%%     program_c_driver(+Program, +ProgramFile, +Calls, -Text)
%%     program_c_name(+Program, +Function, -Name)
%%
%% program_c/2 writes a checked program (coding/ir/program.pl) as the
%% text of a C17 file. No model writes any of it: each construct is
%% written by a rule here, and the rules keep the IR's meaning where C's
%% own is another, or is undefined.
%%
%%   - AN INT IS int64_t, and a result past it raises int_overflow, where
%%     C's signed overflow is undefined: add, sub and mul go through
%%     PG_add(), PG_sub() and PG_mul() (__builtin_*_overflow), neg and abs
%%     through PG_neg() and PG_abs() (INT64_MIN has no negation), and trunc
%%     through PG_trunc(), which refuses a double outside the range before
%%     the cast that would be undefined.
%%   - QUOT AND REM: C's / truncates and its % takes the left side's sign,
%%     as the IR's do, but INT64_MIN / -1 and INT64_MIN % -1 are undefined:
%%     PG_quot() raises int_overflow for the first, PG_rem() answers 0 for
%%     the second, and both raise zero_division for a zero divisor.
%%   - A FLOAT IS A double that is finite: each float add, sub, mul and div
%%     makes goes through PG_f(), which raises float_overflow for an
%%     infinity; `#pragma STDC FP_CONTRACT OFF', so no a * b + c is fused
%%     into one rounding where the IR rounds twice.
%%   - A RAISE IS A longjmp to the jmp_buf PG_handler points at, with the
%%     kind in PG_raised: the caller sets the two up (the driver does).
%%   - A LOOP WITH NO END STAYS ONE: C17 (6.8.5, paragraph 6) lets a compiler
%%     take it for a loop that ends where its condition is no constant and
%%     its body has no side effect, and clang does from -O1 on: the function
%%     goes on behind the loop, or runs into the function after it. So the
%%     loop's own condition is `true', and the IR's is asked first in its
%%     body: where it does not hold, the loop is left.
%%   - OF TWO OPERANDS THAT RAISE THE FIRST DOES, as clang takes a call's
%%     arguments from the first. C leaves their order open, and gcc takes
%%     them from the last; the file's head says so.
%%   - AN INT BESIDE A FLOAT IS MADE A FLOAT FIRST, written (double).
%%   - A STRING IS A PG_str (since 2.6.0): a length and the code points,
%%     each an int32_t, so a NUL is no end and an index counts code
%%     points, as the IR's does. A string is never changed: a literal is a
%%     static array, a slice a view of the string it is cut from, and
%%     what PG_concat(), PG_char() and PG_str_of() make is kept in one
%%     list that PG_free_all() frees (the driver frees it after each
%%     call; a program that makes more text in one call than the memory
%%     holds raises out_of_memory, which the IR has not). PG_code(),
%%     PG_slice(), PG_char() and PG_parse() raise the IR's errors, and
%%     PG_cmp() orders two strings by their code points.
%%   - A LIST IS A PG_list (since 2.7.0): a length and its elements, each
%%     a PG_val, the union of an int64_t, a double, a bool, a PG_str and a
%%     PG_list, the writer choosing the member by the IR's type.
%%     PG_list_of() copies a literal's elements, PG_set(), PG_insert(),
%%     PG_remove() and PG_lconcat() make a new list, a sublist is a view,
%%     and all of it is kept in the list PG_free_all() frees. PG_get() and
%%     the rest raise index_error where the IR does.
%%   - A LIST NO OTHER VARIABLE CAN REACH IS CHANGED IN PLACE (since
%%     2.22.0, coding/ir/owned.pl): PG_set_in(), PG_insert_in() and
%%     PG_remove_in() change its array, which cap says is the list's own
%%     and how many elements it has room for. A list with cap 0 is lent
%%     (a literal of the driver, a view, a parameter from outside): its
%%     first change copies it (PG_mine()), and an insert that finds no room
%%     copies it into twice the room. A function that changes the list of
%%     a parameter is PG_own_F(), which the program's own calls call; F
%%     lends that parameter (cap 0) and calls it. PG_copy() is the IR's
%%     copy, and PG_lend() its lend (since 2.24.8): the variable's list
%%     and the list given both cap 0, so the first change of either
%%     copies it.
%%     PG_leq() compares two lists element by element, by a text that
%%     says the element type (i, f, b, s, or l and the type of a list's
%%     elements), and the driver writes a list by the same text.
%%   - A NAME C has -- a keyword, a name of the standard library, a name
%%     ending in _t -- takes a `_' after it, as does a variable named like
%%     one of the program's functions (program_c_name/3 says a function's
%%     name). The writer's own names begin with PG_, which no IR name can.
%%
%% Every function has a prototype first, so they call each other in any
%% order. A variable is declared where it is first assigned when that is
%% in the body itself, else at the body's head.

:- use_module('coding/ir/program.pl').

program_c(Program, Text) :-
    program_c_dialect(Program, c, Text).

%% The same writer for the C that cicilang accepts (its safe part refuses
%% pointers hidden in plain slots, so the memory list and PG_str/PG_list
%% pointers live as uintptr_t there and are cast at use). The ccllib
%% standard library is found by cicilang's own library directory.
program_c_dialect(Program, Dialect, Text) :-
    (   nb_current('$pgw_dialect', Old) -> true ; Old = c ),
    nb_setval('$pgw_dialect', Dialect),
    catch(( program_c_body(Program, Text) ),
          E,
          ( nb_setval('$pgw_dialect', Old), throw(E) )),
    nb_setval('$pgw_dialect', Old).

program_c_body(Program, Text) :-
    program_check(Program, Errors),
    (   Errors == []
    ->  true
    ;   throw(error(invalid_program(Errors), program_c/2))
    ),
    % a program of systems code (terms, predicates, tables, hosts; since
    % 2.32.0) is not this writer's
    program_systems(Program, Sys),
    (   Sys == []
    ->  true
    ;   throw(error(invalid_program([systems_code(c, Sys)]), program_c/2))
    ),
    Program = program(Name, Defs),
    pgw_fnames(Defs, FNames),
    pgw_prelude(Name, Pre0), pgw_guarded('PG_BASE', Pre0, Pre),
    (   pgw_texts(Program)
    ->  pgw_string_helpers(SH00), pgw_guarded('PG_TEXTS', SH00, SH0),
        pgw_literal_arrays(Program, LA)
    ;   SH0 = [], LA = []
    ),
    (   program_has_lists(Program)
    ->  pgw_list_helpers(LH0), pgw_guarded('PG_LISTS', LH0, LH), append(SH0, LH, SH)
    ;   SH = SH0
    ),
    program_owned(Program, owned(_, ODefs, Consumed)),
    nb_setval('$pgw_own', Consumed),
    pgw_protos(ODefs, FNames, Protos),
    pgw_functions(ODefs, Program, FNames, Lines),
    append([Pre, SH, LA, Protos, Lines], All),
    atomic_list_concat(All, '\n', Body),
    atom_concat(Body, '\n', Text).

%% The helpers once a file, however many programs stand in it.
pgw_guarded(Key, Lines, [L1, L2|Rest]) :-
    atom_concat('#ifndef ', Key, L1),
    atom_concat('#define ', Key, L2),
    append(Lines, ['#endif', ''], Rest).

%% A program that needs the memory list and the string type: one with a
%% string or a list in it (a list's element may be a string).
pgw_texts(Program) :-
    (   program_has_strings(Program) -> true ; program_has_lists(Program) ).

program_c_name(program(_, Defs), F, Name) :-
    pgw_fnames(Defs, FNames),
    memberchk(F-Name, FNames).

%% ---- names ------------------------------------------------------------------------

pgw_fnames(Defs, Names) :-
    findall(F, member(function(F, _, _, _), Defs), Fs),
    pgw_fname_all(Fs, Fs, [], Names).

pgw_fname_all([], _, Names, Names).
pgw_fname_all([F|Fs], All, Acc, Names) :-
    findall(N, member(_-N, Acc), Taken0),
    subtract(All, [F], Others),
    append(Others, Taken0, Taken),
    ( pgw_declared(F) -> atom_concat(F, '_', F1) ; F1 = F ),
    pgw_free(F1, Taken, N),
    append(Acc, [F-N], Acc1),
    pgw_fname_all(Fs, All, Acc1, Names).

pgw_free(Name, Taken, Free) :-
    (   ( pgw_reserved(Name) ; memberchk(Name, Taken) )
    ->  atom_concat(Name, '_', Name1),
        pgw_free(Name1, Taken, Free)
    ;   Free = Name
    ).

%% The functions that math.h declares beside C17's where a compiler is told
%% no -std (3.1.0: it refused a function gamma or y1). A variable may have
%% such a name.
pgw_declared(F) :-
    member(End, [f, l, '_r', '']),
    atom_concat(Base, End, F),
    memberchk(Base, [gamma, lgamma, j0, j1, jn, y0, y1, yn, drem, finite, scalb, significand, signgam]), !.

%% C's keywords and the names of its standard library a program meets: a
%% function of one would clash with a header's declaration or with the
%% library itself. A name ending in _t is POSIX's; a math function's name
%% with f or l after it is its float or long double twin.
pgw_reserved(N) :- pgw_keyword(N), !.
pgw_reserved(N) :- pgw_library(N), !.
pgw_reserved(N) :- sub_atom(N, _, 2, 0, '_t'), !.
pgw_reserved(N) :-
    ( sub_atom(N, B, 1, 0, f) ; sub_atom(N, B, 1, 0, l) ),
    B > 0,
    sub_atom(N, 0, B, _, Base),
    pgw_math(Base), !.

pgw_keyword(N) :-
    memberchk(N, [auto, break, case, char, const, continue, default, do,
                  double, else, enum, extern, float, for, goto, if, inline,
                  int, long, register, restrict, return, short, signed,
                  sizeof, static, struct, switch, typedef, union, unsigned,
                  void, volatile, while, bool, true, false, alignas, alignof,
                  nullptr, static_assert, thread_local, typeof, typeof_unqual,
                  constexpr, noreturn, complex, imaginary, main, asm,
                  linux, unix, i386]).          % macros where no -std is told

pgw_library(N) :- pgw_math(N).
pgw_library(N) :-
    memberchk(N, [setjmp, longjmp, sigsetjmp, siglongjmp, jmp_buf, sigjmp_buf, errno, assert,
                  printf, fprintf, sprintf, snprintf, vprintf, vfprintf,
                  vsprintf, vsnprintf, puts, putchar, fputs, fputc, putc,
                  fflush, fopen, fclose, fread, fwrite, fscanf, scanf,
                  sscanf, getchar, fgets, fgetc, getc, gets, remove, rename,
                  tmpfile, tmpnam, perror, feof, ferror, clearerr, fseek,
                  ftell, rewind, setbuf, setvbuf, ungetc, stdin, stdout,
                  stderr,
                  memcpy, memmove, memset, memcmp, memchr, strlen, strcpy,
                  strncpy, strcat, strncat, strcmp, strncmp, strchr, strrchr,
                  strstr, strtok, strspn, strcspn, strpbrk, strerror, strcoll,
                  strxfrm, strdup, strndup, bzero, bcopy, index, rindex,
                  stpcpy, alloca,
                  abs, labs, llabs, div, ldiv, lldiv, malloc, calloc, realloc,
                  free, exit, abort, atexit, atoi, atol, atoll, atof, strtol,
                  strtoll, strtoul, strtoull, strtod, strtof, strtold, rand,
                  srand, qsort, bsearch, getenv, system,
                  aligned_alloc, quick_exit, at_quick_exit, mblen, mbtowc,
                  wctomb, mbstowcs, wcstombs, freopen, fgetpos, fsetpos,
                  vscanf, vfscanf, vsscanf, offsetof, va_start, va_end,
                  va_copy, math_errhandling]).

pgw_math(N) :-
    memberchk(N, [acos, asin, atan, atan2, cos, sin, tan, acosh, asinh,
                  atanh, cosh, sinh, tanh, exp, exp2, expm1, frexp, ilogb,
                  ldexp, log, log10, log1p, log2, logb, modf, scalbn, scalbln,
                  cbrt, fabs, hypot, pow, sqrt, erf, erfc, lgamma, tgamma,
                  ceil, floor, nearbyint, rint, lrint, llrint, round, lround,
                  llround, trunc, fmod, remainder, remquo, copysign, nan,
                  nextafter, nexttoward, fdim, fmax, fmin, fma, isfinite,
                  isinf, isnan, isnormal, signbit, fpclassify, isgreater,
                  isless, islessequal, isgreaterequal, islessgreater,
                  isunordered]).

%% The C name of each parameter and variable of a function, free of the
%% reserved words, of every function's C name and of each other.
pgw_vnames(Ps, Body, FNames, VNames) :-
    findall(P, member(param(P, _), Ps), PNs),
    pgw_assigned(Body, [], As),
    subtract(As, PNs, As1),
    append(PNs, As1, Ns),
    findall(CN, member(_-CN, FNames), FC),
    pgw_vname_all(Ns, Ns, FC, [], VNames).

pgw_vname_all([], _, _, VNames, VNames).
pgw_vname_all([V|Vs], All, FC, Acc, VNames) :-
    findall(N, member(_-N, Acc), Chosen),
    subtract(All, [V], Others),
    append([FC, Others, Chosen], Taken),
    pgw_free(V, Taken, N),
    append(Acc, [V-N], Acc1),
    pgw_vname_all(Vs, All, FC, Acc1, VNames).

pgw_assigned([], Acc, Acc).
pgw_assigned([S|Ss], Acc0, Acc) :-
    pgw_assigned1(S, Acc0, Acc1),
    pgw_assigned(Ss, Acc1, Acc).

pgw_assigned1(assign(V, _), Acc0, Acc) :- !,
    ( memberchk(V, Acc0) -> Acc = Acc0 ; append(Acc0, [V], Acc) ).
pgw_assigned1(if(_, Th, El), Acc0, Acc) :- !,
    pgw_assigned(Th, Acc0, Acc1),
    pgw_assigned(El, Acc1, Acc).
pgw_assigned1(while(_, B), Acc0, Acc) :- !,
    pgw_assigned(B, Acc0, Acc).
pgw_assigned1(_, Acc, Acc).

%% ---- the file's head ----------------------------------------------------------------

pgw_prelude(Name, Lines) :-
    pgw_prelude_base(Name, L0),
    pgw_ci_convert(prelude, L0, Lines).

pgw_prelude_base(Name, Lines) :-
    format(atom(L1), '/* ~w.c -- written by the reasoning library\'s C writer', [Name]),
    Lines = [L1,
             '   (coding/compiler/c.pl) from the program IR. Change the IR, not',
             '   this file.',
             '',
             '   An int is an int64_t: a result past it raises int_overflow. A',
             '   double that is not finite raises float_overflow. quot truncates',
             '   toward zero and rem has the sign of its left side; a division by',
             '   zero raises zero_division. A raise is a longjmp to the jmp_buf',
             '   PG_handler points at, with the kind in PG_raised: set both up',
             '   before a call.',
             '',
             '   Of two operands that both raise the first does, as clang takes a',
             '   call\'s arguments from the first; C leaves their order open. */',
             '',
             '#include <math.h>',
             '#include <setjmp.h>',
             '#include <stdbool.h>',
             '#include <stdint.h>',
             '',
             '#pragma STDC FP_CONTRACT OFF',
             '',
             'jmp_buf *PG_handler;',
             'const char *PG_raised;',
             '',
             'static _Noreturn void PG_raise(const char *kind)',
             '{',
             '    PG_raised = kind;',
             '    if (PG_handler)',
             '        longjmp(*PG_handler, 1);',
             '    __builtin_trap();',
             '}',
             '',
             'static inline int64_t PG_add(int64_t a, int64_t b)',
             '{',
             '    int64_t r;',
             '    if (__builtin_add_overflow(a, b, &r))',
             '        PG_raise("int_overflow");',
             '    return r;',
             '}',
             '',
             'static inline int64_t PG_sub(int64_t a, int64_t b)',
             '{',
             '    int64_t r;',
             '    if (__builtin_sub_overflow(a, b, &r))',
             '        PG_raise("int_overflow");',
             '    return r;',
             '}',
             '',
             'static inline int64_t PG_mul(int64_t a, int64_t b)',
             '{',
             '    int64_t r;',
             '    if (__builtin_mul_overflow(a, b, &r))',
             '        PG_raise("int_overflow");',
             '    return r;',
             '}',
             '',
             'static inline int64_t PG_neg(int64_t a)',
             '{',
             '    if (a == INT64_MIN)',
             '        PG_raise("int_overflow");',
             '    return -a;',
             '}',
             '',
             'static inline int64_t PG_abs(int64_t a)',
             '{',
             '    if (a == INT64_MIN)',
             '        PG_raise("int_overflow");',
             '    return a < 0 ? -a : a;',
             '}',
             '',
             'static inline int64_t PG_quot(int64_t a, int64_t b)',
             '{',
             '    if (b == 0)',
             '        PG_raise("zero_division");',
             '    if (a == INT64_MIN && b == -1)',
             '        PG_raise("int_overflow");',
             '    return a / b;',
             '}',
             '',
             'static inline int64_t PG_rem(int64_t a, int64_t b)',
             '{',
             '    if (b == 0)',
             '        PG_raise("zero_division");',
             '    if (b == -1)',
             '        return 0;',
             '    return a % b;',
             '}',
             '',
             'static inline double PG_f(double v)',
             '{',
             '    if (isinf(v) || isnan(v))',
             '        PG_raise("float_overflow");',
             '    return v;',
             '}',
             '',
             'static inline double PG_div(double a, double b)',
             '{',
             '    if (b == 0.0)',
             '        PG_raise("zero_division");',
             '    return PG_f(a / b);',
             '}',
             '',
             'static inline int64_t PG_trunc(double x)',
             '{',
             '    if (!(x >= -9223372036854775808.0 && x < 9223372036854775808.0))',
             '        PG_raise("int_overflow");',
             '    return (int64_t) x;',
             '}',
             ''].

%% Dialect line conversion for Cicilang's C (the safe part refuses
%% pointers stored in plain slots, so the PG runtime keeps them in
%% uintptr_t and casts them at use). The clang C output is byte for byte
%% unchanged.
pgw_cicilang :- nb_current('$pgw_dialect', cicilang).

pgw_ci_convert(Kind, L0, L) :-
    (   pgw_cicilang
    ->  pgw_ci_convert_(Kind, L0, L)
    ;   L = L0
    ).

pgw_ci_convert_(list, L0, L) :- !,
    pgw_ci_extra(list, Extra),
    pgw_ci_list_lines(L0, normal, L1),
    append(Extra, L1, L).
pgw_ci_convert_(Kind, L0, L) :-
    (   pgw_ci_extra(Kind, Extra)
    ->  true
    ;   Extra = []
    ),
    maplist(pgw_ci_line(Kind), L0, L1),
    append(Extra, L1, L).

%% PG_set and PG_insert write a fresh buffer v; the in-place forms write the
%% list's own buffer through PG_LV(l). The same line `v[i] = x;' therefore
%% changes only inside PG_set_in/PG_insert_in.
pgw_ci_list_lines([], _, []).
pgw_ci_list_lines([L0|Ls0], St0, [L|Ls]) :-
    (   sub_atom(L0, 0, _, _, 'static inline PG_list PG_set_in(') -> St1 = inplace
    ;   sub_atom(L0, 0, _, _, 'static inline PG_list PG_insert_in(') -> St1 = inplace
    ;   sub_atom(L0, 0, _, _, 'static inline PG_list PG_remove_in(') -> St1 = inplace
    ;   St1 = St0
    ),
    (   St1 == inplace, L0 == '    v[i] = x;'
    ->  L = '    PG_LV(l)[i] = x;'
    ;   pgw_ci_line(list, L0, L)
    ),
    (   St1 == inplace, L0 == '}'
    ->  St2 = normal
    ;   St2 = St1
    ),
    pgw_ci_list_lines(Ls0, St2, Ls).

pgw_ci_extra(string,
    ['#define PG_SC(x) ((const int32_t *)(uintptr_t)((x).c))',
     '#define PG_LV(x) ((PG_val *)(uintptr_t)((x).v))',
     '#define PG_LVP(x) ((PG_val *)(uintptr_t)((x)->v))',
     '' ]).
pgw_ci_extra(list, []).

%% a line as the dialect writes it: the table's, else the line as it is
pgw_ci_line(Kind, L0, L) :-
    (   pgw_ci_map(Kind, L0, L1) -> L = L1 ; L = L0 ).

pgw_ci_map(prelude, '   zero raises zero_division. A raise is a longjmp to the jmp_buf', '   zero raises zero_division. A raise is a longjmp to PG_handler').
pgw_ci_map(prelude, '   PG_handler points at, with the kind in PG_raised: set both up', '   with the kind in PG_raised: call setjmp(PG_handler) yourself').
pgw_ci_map(prelude, '   before a call.', '   before each call: a raise with none before it is undefined.').
pgw_ci_map(prelude, 'jmp_buf *PG_handler;', 'jmp_buf PG_handler;').
pgw_ci_map(prelude, '    if (PG_handler)', '').
pgw_ci_map(prelude, '        longjmp(*PG_handler, 1);', '    longjmp(PG_handler, 1);').
pgw_ci_map(string, '    const int32_t *c;', '    uintptr_t c;').
pgw_ci_map(string, '    struct PG_block *next;', '    uintptr_t next;').
pgw_ci_map(string, 'static PG_block *PG_blocks;', 'static uintptr_t PG_blocks;').
pgw_ci_map(string, '    while (PG_blocks != NULL) {', '    while (PG_blocks != 0) {').
pgw_ci_map(string, '        PG_block *b = PG_blocks;', '        PG_block *b = (PG_block *)(uintptr_t)PG_blocks;').
pgw_ci_map(string, '    PG_blocks = b;', '    PG_blocks = (uintptr_t)b;').
pgw_ci_map(string, '    memcpy(c, a.c, (size_t) a.n * sizeof (int32_t));', '    memcpy(c, PG_SC(a), (size_t) a.n * sizeof (int32_t));').
pgw_ci_map(string, '    memcpy(c + a.n, b.c, (size_t) b.n * sizeof (int32_t));', '    memcpy(c + a.n, PG_SC(b), (size_t) b.n * sizeof (int32_t));').
pgw_ci_map(string, '    return (PG_str){a.n + b.n, c};', '    return (PG_str){a.n + b.n, (uintptr_t)c};').
pgw_ci_map(string, '    return s.c[i];', '    return PG_SC(s)[i];').
pgw_ci_map(string, '        return (PG_str){0, NULL};', '        return (PG_str){0, 0};').
pgw_ci_map(string, '    return (PG_str){j - i, s.c + i};', '    return (PG_str){j - i, (uintptr_t)(PG_SC(s) + i)};').
pgw_ci_map(string, '    return (PG_str){1, c};', '    return (PG_str){1, (uintptr_t)c};').
pgw_ci_map(string, '    return (PG_str){n, c};', '    return (PG_str){n, (uintptr_t)c};').
pgw_ci_map(string, '    bool neg = s.n > 0 && s.c[0] == \'-\';', '    bool neg = s.n > 0 && PG_SC(s)[0] == \'-\';').
pgw_ci_map(string, '        if (s.c[k] < \'0\' || s.c[k] > \'9\')', '        if (PG_SC(s)[k] < \'0\' || PG_SC(s)[k] > \'9\')').
pgw_ci_map(string, '        if (__builtin_mul_overflow(v, 10, &v) || __builtin_sub_overflow(v, s.c[i] - \'0\', &v))', '        if (__builtin_mul_overflow(v, 10, &v) || __builtin_sub_overflow(v, PG_SC(s)[i] - \'0\', &v))').
pgw_ci_map(string, '        if (a.c[i] != b.c[i])', '        if (PG_SC(a)[i] != PG_SC(b)[i])').
pgw_ci_map(string, '            return a.c[i] < b.c[i] ? -1 : 1;', '            return PG_SC(a)[i] < PG_SC(b)[i] ? -1 : 1;').
pgw_ci_map(list, '    const PG_val *v;', '    uintptr_t v;').
pgw_ci_map(list, '        return (PG_list){0, NULL};', '        return (PG_list){0, 0, 0};').
pgw_ci_map(list, '    return (PG_list){n, v, n};', '    return (PG_list){n, (uintptr_t)v, n};').
pgw_ci_map(list, '    return l.v[i];', '    return PG_LV(l)[i];').
pgw_ci_map(list, '    memcpy(v, l.v, (size_t) l.n * sizeof (PG_val));', '    memcpy(v, PG_LV(l), (size_t) l.n * sizeof (PG_val));').
pgw_ci_map(list, '    return (PG_list){l.n, v, l.n};', '    return (PG_list){l.n, (uintptr_t)v, l.n};').
pgw_ci_map(list, '        memcpy(v, l.v, (size_t) i * sizeof (PG_val));', '        memcpy(v, PG_LV(l), (size_t) i * sizeof (PG_val));').
pgw_ci_map(list, '        memcpy(v + i + 1, l.v + i, (size_t) (l.n - i) * sizeof (PG_val));', '        memcpy(v + i + 1, PG_LV(l) + i, (size_t) (l.n - i) * sizeof (PG_val));').
pgw_ci_map(list, '        memcpy(v + i, l.v + i + 1, (size_t) (l.n - 1 - i) * sizeof (PG_val));', '        memcpy(v + i, PG_LV(l) + i + 1, (size_t) (l.n - 1 - i) * sizeof (PG_val));').
pgw_ci_map(list, '    return (PG_list){l.n + 1, v, l.n + 1};', '    return (PG_list){l.n + 1, (uintptr_t)v, l.n + 1};').
pgw_ci_map(list, '    return (PG_list){l.n - 1, v, l.n - 1};', '    return (PG_list){l.n - 1, (uintptr_t)v, l.n - 1};').
pgw_ci_map(list, '    return (PG_list){j - i, l.v + i};', '    return (PG_list){j - i, (uintptr_t)(PG_LV(l) + i), 0};').
pgw_ci_map(list, '        memcpy(v, a.v, (size_t) a.n * sizeof (PG_val));', '        memcpy(v, PG_LV(a), (size_t) a.n * sizeof (PG_val));').
pgw_ci_map(list, '        memcpy(v + a.n, b.v, (size_t) b.n * sizeof (PG_val));', '        memcpy(v + a.n, PG_LV(b), (size_t) b.n * sizeof (PG_val));').
pgw_ci_map(list, '    return (PG_list){a.n + b.n, v, a.n + b.n};', '    return (PG_list){a.n + b.n, (uintptr_t)v, a.n + b.n};').
pgw_ci_map(list, '    return PG_list_of(l.n, l.v);', '    return PG_list_of(l.n, PG_LV(l));').
pgw_ci_map(list, '        return (PG_val *) l->v;', '        return PG_LVP(l);').
pgw_ci_map(list, '        memcpy(v, l->v, (size_t) l->n * sizeof (PG_val));', '        memcpy(v, PG_LVP(l), (size_t) l->n * sizeof (PG_val));').
pgw_ci_map(list, '    l->v = v;', '    l->v = (uintptr_t)v;').
pgw_ci_map(list, '        PG_val x = a.v[k], y = b.v[k];', '        PG_val x = PG_LV(a)[k], y = PG_LV(b)[k];').
pgw_ci_map(list, '    PG_val *v = PG_mine(&l, l.n);', '    (void) PG_mine(&l, l.n);').
pgw_ci_map(list, '    PG_val *v = PG_mine(&l, l.n + 1);', '    (void) PG_mine(&l, l.n + 1);').
pgw_ci_map(list, '        memmove(v + i + 1, v + i, (size_t) (l.n - i) * sizeof (PG_val));', '        memmove(PG_LV(l) + i + 1, PG_LV(l) + i, (size_t) (l.n - i) * sizeof (PG_val));').
pgw_ci_map(list, '        memmove(v + i, v + i + 1, (size_t) (l.n - 1 - i) * sizeof (PG_val));', '        memmove(PG_LV(l) + i, PG_LV(l) + i + 1, (size_t) (l.n - 1 - i) * sizeof (PG_val));').
pgw_ci_map(list_driver, '        PG_val x = l.v[k];', '        PG_val x = PG_LV(l)[k];').

%% The string helpers, for a program with a string in it.
pgw_string_helpers_base(
    ['#include <stddef.h>',
     '#include <stdlib.h>',
     '#include <string.h>',
     '',
     'typedef struct {',
     '    int64_t n;',
     '    const int32_t *c;',
     '} PG_str;',
     '',
     'typedef struct PG_block {',
     '    struct PG_block *next;',
     '    max_align_t c[];',
     '} PG_block;',
     '',
     'static PG_block *PG_blocks;',
     '',
     '/* Frees every string and list the calls made since the last time. */',
     'void PG_free_all(void)',
     '{',
     '    while (PG_blocks != NULL) {',
     '        PG_block *b = PG_blocks;',
     '        PG_blocks = b->next;',
     '        free(b);',
     '    }',
     '}',
     '',
     'static void *PG_alloc(size_t bytes)',
     '{',
     '    PG_block *b = malloc(sizeof (PG_block) + bytes);',
     '    if (b == NULL)',
     '        PG_raise("out_of_memory");',
     '    b->next = PG_blocks;',
     '    PG_blocks = b;',
     '    return b->c;',
     '}',
     '',
     'static inline int32_t *PG_new(int64_t n)',
     '{',
     '    return PG_alloc((size_t) n * sizeof (int32_t));',
     '}',
     '',
     'static inline int64_t PG_len(PG_str s)',
     '{',
     '    return s.n;',
     '}',
     '',
     'static inline PG_str PG_concat(PG_str a, PG_str b)',
     '{',
     '    if (a.n == 0)',
     '        return b;',
     '    if (b.n == 0)',
     '        return a;',
     '    int32_t *c = PG_new(a.n + b.n);',
     '    memcpy(c, a.c, (size_t) a.n * sizeof (int32_t));',
     '    memcpy(c + a.n, b.c, (size_t) b.n * sizeof (int32_t));',
     '    return (PG_str){a.n + b.n, c};',
     '}',
     '',
     'static inline int64_t PG_code(PG_str s, int64_t i)',
     '{',
     '    if (i < 0 || i >= s.n)',
     '        PG_raise("index_error");',
     '    return s.c[i];',
     '}',
     '',
     'static inline PG_str PG_slice(PG_str s, int64_t i, int64_t j)',
     '{',
     '    if (i < 0 || i > j || j > s.n)',
     '        PG_raise("index_error");',
     '    if (i == j)',
     '        return (PG_str){0, NULL};',
     '    return (PG_str){j - i, s.c + i};',
     '}',
     '',
     'static inline PG_str PG_char(int64_t n)',
     '{',
     '    if (n < 1 || n > 0x10FFFF || (n >= 0xD800 && n <= 0xDFFF))',
     '        PG_raise("invalid_code");',
     '    int32_t *c = PG_new(1);',
     '    c[0] = (int32_t) n;',
     '    return (PG_str){1, c};',
     '}',
     '',
     'static inline PG_str PG_str_of(int64_t v)',
     '{',
     '    uint64_t m = v < 0 ? (uint64_t) 0 - (uint64_t) v : (uint64_t) v;',
     '    int32_t d[20];',
     '    int k = 0;',
     '    do {',
     '        d[k++] = (int32_t) (\'0\' + m % 10);',
     '        m /= 10;',
     '    } while (m != 0);',
     '    int64_t n = k + (v < 0);',
     '    int32_t *c = PG_new(n);',
     '    int64_t j = 0;',
     '    if (v < 0)',
     '        c[j++] = \'-\';',
     '    while (k > 0)',
     '        c[j++] = d[--k];',
     '    return (PG_str){n, c};',
     '}',
     '',
     '/* An optional - and the digits 0-9, gathered below zero so the least',
     '   int is reached; the form is asked before the size. */',
     'static inline int64_t PG_parse(PG_str s)',
     '{',
     '    bool neg = s.n > 0 && s.c[0] == \'-\';',
     '    int64_t i = neg ? 1 : 0;',
     '    if (i == s.n)',
     '        PG_raise("not_a_number");',
     '    for (int64_t k = i; k < s.n; k++)',
     '        if (s.c[k] < \'0\' || s.c[k] > \'9\')',
     '            PG_raise("not_a_number");',
     '    int64_t v = 0;',
     '    for (; i < s.n; i++)',
     '        if (__builtin_mul_overflow(v, 10, &v) || __builtin_sub_overflow(v, s.c[i] - \'0\', &v))',
     '            PG_raise("int_overflow");',
     '    if (neg)',
     '        return v;',
     '    if (v == INT64_MIN)',
     '        PG_raise("int_overflow");',
     '    return -v;',
     '}',
     '',
     'static inline int PG_cmp(PG_str a, PG_str b)',
     '{',
     '    int64_t n = a.n < b.n ? a.n : b.n;',
     '    for (int64_t i = 0; i < n; i++)',
     '        if (a.c[i] != b.c[i])',
     '            return a.c[i] < b.c[i] ? -1 : 1;',
     '    return a.n < b.n ? -1 : a.n > b.n;',
     '}',
     '']).

pgw_string_helpers(SH) :-
    pgw_string_helpers_base(SH0),
    pgw_ci_convert(string, SH0, SH).

%% The list helpers, for a program with a list in it (after the string
%% helpers, whose memory list and PG_str they use).
pgw_list_helpers_base(
    ['typedef struct PG_list PG_list;',
     'typedef union PG_val PG_val;',
     '',
     'struct PG_list {',
     '    int64_t n;',
     '    const PG_val *v;',
     '    int64_t cap;',
     '};',
     '',
     'union PG_val {',
     '    int64_t i;',
     '    double f;',
     '    bool b;',
     '    PG_str s;',
     '    PG_list l;',
     '};',
     '',
     'static PG_val *PG_vals(int64_t n)',
     '{',
     '    return PG_alloc((size_t) n * sizeof (PG_val));',
     '}',
     '',
     'static inline PG_list PG_list_of(int64_t n, const PG_val *src)',
     '{',
     '    if (n == 0)',
     '        return (PG_list){0, NULL};',
     '    PG_val *v = PG_vals(n);',
     '    memcpy(v, src, (size_t) n * sizeof (PG_val));',
     '    return (PG_list){n, v, n};',
     '}',
     '',
     'static inline int64_t PG_llen(PG_list l)',
     '{',
     '    return l.n;',
     '}',
     '',
     'static inline PG_val PG_get(PG_list l, int64_t i)',
     '{',
     '    if (i < 0 || i >= l.n)',
     '        PG_raise("index_error");',
     '    return l.v[i];',
     '}',
     '',
     'static inline PG_list PG_set(PG_list l, int64_t i, PG_val x)',
     '{',
     '    if (i < 0 || i >= l.n)',
     '        PG_raise("index_error");',
     '    PG_val *v = PG_vals(l.n);',
     '    memcpy(v, l.v, (size_t) l.n * sizeof (PG_val));',
     '    v[i] = x;',
     '    return (PG_list){l.n, v, l.n};',
     '}',
     '',
     'static inline PG_list PG_insert(PG_list l, int64_t i, PG_val x)',
     '{',
     '    if (i < 0 || i > l.n)',
     '        PG_raise("index_error");',
     '    PG_val *v = PG_vals(l.n + 1);',
     '    if (i > 0)',
     '        memcpy(v, l.v, (size_t) i * sizeof (PG_val));',
     '    v[i] = x;',
     '    if (l.n > i)',
     '        memcpy(v + i + 1, l.v + i, (size_t) (l.n - i) * sizeof (PG_val));',
     '    return (PG_list){l.n + 1, v, l.n + 1};',
     '}',
     '',
     'static inline PG_list PG_remove(PG_list l, int64_t i)',
     '{',
     '    if (i < 0 || i >= l.n)',
     '        PG_raise("index_error");',
     '    if (l.n == 1)',
     '        return (PG_list){0, NULL};',
     '    PG_val *v = PG_vals(l.n - 1);',
     '    if (i > 0)',
     '        memcpy(v, l.v, (size_t) i * sizeof (PG_val));',
     '    if (l.n - 1 > i)',
     '        memcpy(v + i, l.v + i + 1, (size_t) (l.n - 1 - i) * sizeof (PG_val));',
     '    return (PG_list){l.n - 1, v, l.n - 1};',
     '}',
     '',
     'static inline PG_list PG_sublist(PG_list l, int64_t i, int64_t j)',
     '{',
     '    if (i < 0 || i > j || j > l.n)',
     '        PG_raise("index_error");',
     '    if (i == j)',
     '        return (PG_list){0, NULL};',
     '    return (PG_list){j - i, l.v + i};',
     '}',
     '',
     'static inline PG_list PG_lconcat(PG_list a, PG_list b)',
     '{',
     '    if (a.n + b.n == 0)',
     '        return (PG_list){0, NULL};',
     '    PG_val *v = PG_vals(a.n + b.n);',
     '    if (a.n > 0)',
     '        memcpy(v, a.v, (size_t) a.n * sizeof (PG_val));',
     '    if (b.n > 0)',
     '        memcpy(v + a.n, b.v, (size_t) b.n * sizeof (PG_val));',
     '    return (PG_list){a.n + b.n, v, a.n + b.n};',
     '}',
     '',
     'static inline PG_list PG_copy(PG_list l)',
     '{',
     '    return PG_list_of(l.n, l.v);',
     '}',
     '',
     '/* A list a variable owns, given to a parameter that may change it while',
     '   the variable is read after: lent (cap 0) to both, so the first change',
     '   of either copies it, and a call that changes nothing copies nothing. */',
     'static inline PG_list PG_lend(PG_list *l)',
     '{',
     '    l->cap = 0;',
     '    return *l;',
     '}',
     '',
     '/* The buffer of a list a variable owns, with room for at least room',
     '   elements: its own where cap says so, else a new one its elements',
     '   are copied into (a list with cap 0 is lent: a literal of the',
     '   driver, a view, a parameter of a function called from outside). */',
     'static PG_val *PG_mine(PG_list *l, int64_t room)',
     '{',
     '    if (l->cap >= room)',
     '        return (PG_val *) l->v;',
     '    int64_t c = 2 * l->cap;',
     '    if (c < room)',
     '        c = room;',
     '    if (c < 4)',
     '        c = 4;',
     '    PG_val *v = PG_vals(c);',
     '    if (l->n > 0)',
     '        memcpy(v, l->v, (size_t) l->n * sizeof (PG_val));',
     '    l->v = v;',
     '    l->cap = c;',
     '    return v;',
     '}',
     '',
     'static inline PG_list PG_set_in(PG_list l, int64_t i, PG_val x)',
     '{',
     '    if (i < 0 || i >= l.n)',
     '        PG_raise("index_error");',
     '    PG_val *v = PG_mine(&l, l.n);',
     '    v[i] = x;',
     '    return l;',
     '}',
     '',
     'static inline PG_list PG_insert_in(PG_list l, int64_t i, PG_val x)',
     '{',
     '    if (i < 0 || i > l.n)',
     '        PG_raise("index_error");',
     '    PG_val *v = PG_mine(&l, l.n + 1);',
     '    if (l.n > i)',
     '        memmove(v + i + 1, v + i, (size_t) (l.n - i) * sizeof (PG_val));',
     '    v[i] = x;',
     '    l.n++;',
     '    return l;',
     '}',
     '',
     'static inline PG_list PG_remove_in(PG_list l, int64_t i)',
     '{',
     '    if (i < 0 || i >= l.n)',
     '        PG_raise("index_error");',
     '    PG_val *v = PG_mine(&l, l.n);',
     '    if (l.n - 1 > i)',
     '        memmove(v + i, v + i + 1, (size_t) (l.n - 1 - i) * sizeof (PG_val));',
     '    l.n--;',
     '    return l;',
     '}',
     '',
     '/* Two lists equal as the IR says, t the type of their elements: i, f,',
     '   b, s, or l and the type of a list\'s elements. */',
     'static bool PG_leq(PG_list a, PG_list b, const char *t)',
     '{',
     '    if (a.n != b.n)',
     '        return false;',
     '    for (int64_t k = 0; k < a.n; k++) {',
     '        PG_val x = a.v[k], y = b.v[k];',
     '        bool same;',
     '        switch (t[0]) {',
     '        case \'i\': same = x.i == y.i; break;',
     '        case \'f\': same = x.f == y.f; break;',
     '        case \'b\': same = x.b == y.b; break;',
     '        case \'s\': same = PG_cmp(x.s, y.s) == 0; break;',
     '        default: same = PG_leq(x.l, y.l, t + 1); break;',
     '        }',
     '        if (!same)',
     '            return false;',
     '    }',
     '    return true;',
     '}',
     '']).

pgw_list_helpers(LH) :-
    pgw_list_helpers_base(LH0),
    pgw_ci_convert(list, LH0, LH).


%% The member of a PG_val that holds a value of the type, and the text
%% that says a list's element type to PG_leq() and PG_put_list().
pgw_member(int, i).
pgw_member(float, f).
pgw_member(bool, b).
pgw_member(string, s).
pgw_member(list(_), l).

pgw_sig(int, i).
pgw_sig(float, f).
pgw_sig(bool, b).
pgw_sig(string, s).
pgw_sig(list(T), S) :- pgw_sig(T, S0), atom_concat(l, S0, S).

%% The program's string literals, each once, in the order first met:
%% PG_s1_F, PG_s2_F, ... (the empty string has none), F the program's first
%% function: a file may hold several programs, each with its own literals.
pgw_literals(program(_, Defs), Ls) :-
    findall(S, ( member(function(_, _, _, Body), Defs), pgw_sub_string(Body, S), string_length(S, L), L > 0 ), Ls0),
    list_to_set(Ls0, Ls).

pgw_sub_string(T, _) :- var(T), !, fail.
pgw_sub_string(string(S), S) :- !.
pgw_sub_string(T, S) :-
    compound(T),
    T =.. [_|Args],
    member(A, Args),
    pgw_sub_string(A, S).

pgw_literal_name(program(_, Defs), I, Name) :-
    once(member(function(F, _, _, _), Defs)),
    format(atom(Name), 'PG_s~d_~w', [I, F]).

pgw_literal_arrays(Program, Lines) :-
    pgw_literals(Program, Ls),
    findall(L, ( nth1(I, Ls, S), string_codes(S, Cs),
                 atomic_list_concat(Cs, ', ', Body),
                 pgw_literal_name(Program, I, Name),
                 format(atom(L), 'static const int32_t ~w[] = {~w};', [Name, Body]) ), Lines0),
    (   Lines0 == [] -> Lines = [] ; append(Lines0, [''], Lines) ).

%% A prototype of each function.
pgw_protos(Defs, FNames, Lines) :-
    nb_getval('$pgw_own', Consumed),
    findall(L, ( member(function(F, Ps, T, Body), Defs),
                 pgw_vnames(Ps, Body, FNames, VNames),
                 (   memberchk(F-_, Consumed), pgw_head(own, F, Ps, T, FNames, VNames, H)
                 ;   pgw_head(F, Ps, T, FNames, VNames, H)
                 ),
                 atom_concat(H, ';', L) ),
            Ls),
    append(Ls, [''], Lines).

pgw_head(F, Ps, T, FNames, VNames, Head) :-
    memberchk(F-CF, FNames),
    pgw_head_named(CF, Ps, T, VNames, Head).

%% The head of the function that changes the lists of F's parameters in
%% place: the function the program's own calls call (F copies none of
%% them: it lends them, cap 0, and the first change copies).
pgw_head(own, F, Ps, T, FNames, VNames, Head) :-
    memberchk(F-CF, FNames),
    pgw_own_name(CF, OF),
    pgw_head_named(OF, Ps, T, VNames, Head).

pgw_own_name(CF, OF) :-
    atom_concat('PG_own_', CF, OF).

pgw_head_named(CF, Ps, T, VNames, Head) :-
    findall(A, ( member(param(P, PT), Ps), memberchk(P-CP, VNames), pgw_ctype(PT, CT),
                 format(atom(A), '~w ~w', [CT, CP]) ), As),
    (   As == [] -> ArgText = void ; atomic_list_concat(As, ', ', ArgText) ),
    pgw_ctype(T, CT),
    format(atom(Head), '~w ~w(~w)', [CT, CF, ArgText]).

pgw_ctype(int, int64_t).
pgw_ctype(float, double).
pgw_ctype(bool, bool).
pgw_ctype(string, 'PG_str').
pgw_ctype(list(_), 'PG_list').
pgw_ctype(none, void).

%% ---- functions ----------------------------------------------------------------------

pgw_functions([], _, _, []).
pgw_functions([function(F, Ps, T, Body)|Ds], Program, FNames, Lines) :-
    pgw_vnames(Ps, Body, FNames, VNames),
    nb_getval('$pgw_own', Consumed),
    (   memberchk(F-Ks, Consumed)
    ->  pgw_head(own, F, Ps, T, FNames, VNames, Head),
        pgw_head(F, Ps, T, FNames, VNames, PubHead),
        findall(L, ( nth1(K, Ps, param(P, _)), memberchk(K, Ks), memberchk(P-CP, VNames),
                     format(atom(L), '    ~w.cap = 0;', [CP]) ), Lends),
        findall(CP, ( member(param(P, _), Ps), memberchk(P-CP, VNames) ), CPs),
        atomic_list_concat(CPs, ', ', CallArgs),
        memberchk(F-CF, FNames), pgw_own_name(CF, OF),
        (   T == none
        ->  format(atom(Call), '    ~w(~w);', [OF, CallArgs])
        ;   format(atom(Call), '    return ~w(~w);', [OF, CallArgs])
        ),
        append([[PubHead, '{'], Lends, [Call, '}', '']], Pub)
    ;   pgw_head(F, Ps, T, FNames, VNames, Head),
        Pub = []
    ),
    findall(P-PT, member(param(P, PT), Ps), Env0),
    Ctx = x(Program, FNames, VNames, T),
    pgw_var_types(Body, Ctx, Env0, Types),
    findall(P, member(param(P, _), Ps), PNs),
    pgw_nested_first(Body, PNs, Nested),
    findall(L, ( member(V, Nested), memberchk(V-VT, Types), pgw_ctype(VT, CT),
                 memberchk(V-CV, VNames), format(atom(L), '    ~w ~w;', [CT, CV]) ),
            Decls),
    append(PNs, Nested, Declared0),
    pgw_stmts(Body, Ctx, Env0, _, 4, top, Declared0, _, BodyLines, []),
    pgw_functions(Ds, Program, FNames, Rest),
    append([[Head, '{'], Decls, BodyLines, ['}', ''], Pub], This),
    append(This, Rest, Lines).

%% The type of each variable a body assigns, as the check types it.
pgw_var_types(Body, Ctx, Env0, Types) :-
    pgw_types(Body, Ctx, Env0, [], Types).

pgw_types([], _, _, T, T).
pgw_types([S|Ss], Ctx, Env0, T0, T) :-
    pgw_types1(S, Ctx, Env0, Env1, T0, T1),
    pgw_types(Ss, Ctx, Env1, T1, T).

pgw_types1(assign(V, E), Ctx, Env0, Env, T0, T) :- !,
    pgw_expr(E, Ctx, Env0, _, TE),
    (   memberchk(V-TV, Env0) -> Env = Env0 ; TV = TE, Env = [V-TE|Env0] ),
    ( memberchk(V-_, T0) -> T = T0 ; T = [V-TV|T0] ).
pgw_types1(if(_, Th, El), Ctx, Env0, Env, T0, T) :- !,
    pgw_types(Th, Ctx, Env0, T0, T1),
    pgw_types(El, Ctx, Env0, T1, T),
    pgw_after_if(Th, El, Ctx, Env0, Env).
pgw_types1(while(_, B), Ctx, Env, Env, T0, T) :- !,
    pgw_types(B, Ctx, Env, T0, T).
pgw_types1(_, _, Env, Env, T, T).

%% The variables defined after an if, with their types.
pgw_after_if(Th, El, Ctx, Env0, Env) :-
    pgw_env_after(Th, Ctx, Env0, EnvTh),
    pgw_env_after(El, Ctx, Env0, EnvEl),
    pgw_meet(Th, EnvTh, El, EnvEl, Env0, Env).

pgw_env_after([], _, Env, Env).
pgw_env_after([S|Ss], Ctx, Env0, Env) :-
    pgw_types1(S, Ctx, Env0, Env1, [], _),
    pgw_env_after(Ss, Ctx, Env1, Env).

pgw_meet(Th, EnvTh, El, EnvEl, Env0, Env) :-
    (   Th \== [], program_ends(Th) -> Env = EnvEl
    ;   El \== [], program_ends(El) -> Env = EnvTh
    ;   findall(V-T, ( member(V-T, EnvTh), memberchk(V-_, EnvEl) ), Both),
        pgw_union(Both, Env0, Env)
    ).

pgw_union([], Env, Env).
pgw_union([V-T|Vs], Env0, Env) :-
    (   memberchk(V-_, Env0) -> Env1 = Env0 ; Env1 = [V-T|Env0] ),
    pgw_union(Vs, Env1, Env).

%% The variables first assigned inside an if or a while: each is declared
%% at the body's head. Known holds the parameters and what the body itself
%% assigned before.
pgw_nested_first(Body, Known, Nested) :-
    pgw_nf(Body, Known, [], Nested).

pgw_nf([], _, N, N).
pgw_nf([S|Ss], Known0, N0, N) :-
    (   S = assign(V, _)
    ->  ( memberchk(V, Known0) -> Known = Known0 ; Known = [V|Known0] ), N1 = N0
    ;   ( S = if(_, Th, El) -> append(Th, El, Inner) ; S = while(_, Inner) -> true ; Inner = [] ),
        pgw_assigned(Inner, [], As),
        findall(V, ( member(V, As), \+ memberchk(V, Known0), \+ memberchk(V, N0) ), New),
        append(N0, New, N1),
        append(New, Known0, Known)
    ),
    pgw_nf(Ss, Known, N1, N).

%% ---- statements ---------------------------------------------------------------------
%%
%% pgw_stmts(+Stmts, +Ctx, +Env0, -Env, +Indent, +Where, +Declared0,
%% -Declared, -Lines, ?Tail): Where is `top' in the body itself, where a
%% first assignment declares its variable.

pgw_stmts([], _, Env, Env, _, _, D, D, L, L).
pgw_stmts([S|Ss], Ctx, Env0, Env, Ind, W, D0, D, L0, L) :-
    pgw_stmt(S, Ctx, Env0, Env1, Ind, W, D0, D1, L0, L1),
    pgw_stmts(Ss, Ctx, Env1, Env, Ind, W, D1, D, L1, L).

pgw_stmt(assign(V, E), Ctx, Env0, Env, Ind, W, D0, D, [Line|L], L) :-
    pgw_expr(E, Ctx, Env0, Dx, TE),
    (   memberchk(V-TV, Env0) -> Env = Env0 ; TV = TE, Env = [V-TE|Env0] ),
    pgw_convert(Dx, TE, TV, D1x),
    pgw_text(D1x, 0, X),
    pgw_vname(Ctx, V, CV),
    (   W == top, \+ memberchk(V, D0)
    ->  pgw_ctype(TV, CT),
        pgw_line(Ind, Line, '~w ~w = ~w;', [CT, CV, X]),
        D = [V|D0]
    ;   pgw_line(Ind, Line, '~w = ~w;', [CV, X]),
        D = D0
    ).
pgw_stmt(return(E), Ctx, Env, Env, Ind, _, D, D, [Line|L], L) :-
    Ctx = x(_, _, _, T),
    pgw_expr(E, Ctx, Env, Dx, TE),
    pgw_convert(Dx, TE, T, D1x),
    pgw_text(D1x, 0, X),
    pgw_line(Ind, Line, 'return ~w;', [X]).
pgw_stmt(return, _, Env, Env, Ind, _, D, D, [Line|L], L) :-
    pgw_line(Ind, Line, 'return;', []).
pgw_stmt(raise(K), _, Env, Env, Ind, _, D, D, [Line|L], L) :-
    pgw_cstr(K, Q),
    pgw_line(Ind, Line, 'PG_raise(~w);', [Q]).
pgw_stmt(do(call(G, As)), Ctx, Env, Env, Ind, _, D, D, [Line|L], L) :-
    pgw_expr(call(G, As), Ctx, Env, Dx, _),
    pgw_text(Dx, 0, X),
    pgw_line(Ind, Line, '~w;', [X]).
pgw_stmt(if(C, Th, El), Ctx, Env0, Env, Ind, _, D, D, L0, L) :-
    pgw_cond(C, Ctx, Env0, X),
    pgw_line(Ind, Line, 'if (~w) {', [X]),
    L0 = [Line|L1],
    pgw_block(Th, Ctx, Env0, EnvTh, Ind, D, L1, L2),
    pgw_else(El, Ctx, Env0, EnvEl, Ind, D, L2, L),
    pgw_meet(Th, EnvTh, El, EnvEl, Env0, Env).
pgw_stmt(while(C, B), Ctx, Env, Env, Ind, _, D, D, L0, L) :-
    (   C = bool(Const)
    ->  pgw_line(Ind, Line, 'while (~w) {', [Const]),
        L0 = [Line|L1]
    ;   pgw_left_when(C, Ctx, Env, Not),
        pgw_cond(Not, Ctx, Env, X),
        I1 is Ind + 4, I2 is Ind + 8,
        pgw_line(Ind, Line, 'while (true) {', []),
        pgw_line(I1, Test, 'if (~w)', [X]),
        pgw_line(I2, Leave, 'break;', []),
        L0 = [Line, Test, Leave|L1]
    ),
    pgw_block(B, Ctx, Env, _, Ind, D, L1, L2),
    pgw_line(Ind, Close, '}', []),
    L2 = [Close|L].

%% A block's statements one level in (its closing brace is the caller's
%% or the else's).
pgw_block(Ss, Ctx, Env0, Env, Ind, D, L0, L) :-
    I1 is Ind + 4,
    pgw_stmts(Ss, Ctx, Env0, Env, I1, inner, D, _, L0, L).

pgw_else([], _, Env, Env, Ind, _, [Line|L], L) :- !,
    pgw_line(Ind, Line, '}', []).
pgw_else([if(C, Th, El)], Ctx, Env0, Env, Ind, D, [Line|L1], L) :- !,
    pgw_cond(C, Ctx, Env0, X),
    pgw_line(Ind, Line, '} else if (~w) {', [X]),
    pgw_block(Th, Ctx, Env0, EnvTh, Ind, D, L1, L2),
    pgw_else(El, Ctx, Env0, EnvEl, Ind, D, L2, L),
    pgw_meet(Th, EnvTh, El, EnvEl, Env0, Env).
pgw_else(El, Ctx, Env0, Env, Ind, D, [Line|L1], L) :-
    pgw_line(Ind, Line, '} else {', []),
    pgw_block(El, Ctx, Env0, Env, Ind, D, L1, L2),
    pgw_line(Ind, Close, '}', []),
    L2 = [Close|L].

pgw_line(Ind, Line, Fmt, Args) :-
    format(atom(Text), Fmt, Args),
    length(Sp, Ind),
    maplist(=(0' ), Sp),
    atom_codes(Pad, Sp),
    atom_concat(Pad, Text, Line).

pgw_vname(x(_, _, VNames, _), V, CV) :-
    memberchk(V-CV, VNames).

%% A C string literal of an atom.
pgw_cstr(A, Q) :-
    atom_codes(A, Cs),
    pgw_escape(Cs, Es),
    atom_codes(Body, Es),
    atomic_list_concat(['"', Body, '"'], Q).

pgw_escape([], []).
pgw_escape([C|Cs], Out) :-
    (   C =:= 0'\\ -> Out = [0'\\, 0'\\|Rest]
    ;   C =:= 0'" -> Out = [0'\\, 0'"|Rest]
    ;   Out = [C|Rest]
    ),
    pgw_escape(Cs, Rest).

%% ---- expressions --------------------------------------------------------------------
%%
%% An expression is d(Prec, Text): Text binds as tightly as Prec, one of
%% C's levels -- 1 ||, 2 &&, 3 == and !=, 4 < <= > >=, 5 + and -, 6 *,
%% 7 a unary operator or a cast, 9 a name, a literal or a call. An && or
%% an || inside an || is bracketed, as clang's -Wall asks.

pgw_cond(C, Ctx, Env, X) :-
    pgw_expr(C, Ctx, Env, D, _),
    pgw_text(D, 0, X).

%% The condition on which a loop is left: for two ints the comparison turned
%% round. Two floats have none: a caller's NaN compares with nothing.
pgw_left_when(binary(Op, A, B), Ctx, Env, binary(Not, A, B)) :-
    memberchk(Op-Not, [lt-ge, ge-lt, le-gt, gt-le, eq-ne, ne-eq]),
    pgw_expr(A, Ctx, Env, _, int),
    pgw_expr(B, Ctx, Env, _, int),
    !.
pgw_left_when(C, _, _, unary(not, C)).

pgw_text(d(P, T), Min, X) :-
    (   P >= Min -> X = T ; format(atom(X), '(~w)', [T]) ).

pgw_expr(int(N), _, _, D, int) :-
    (   N =:= -9223372036854775808
    ->  D = d(9, 'INT64_MIN')
    ;   format(atom(T), '~w', [N]),
        ( N < 0 -> D = d(7, T) ; D = d(9, T) )
    ).
pgw_expr(float(F), _, _, d(P, T), float) :-
    format(atom(T), '~w', [F]),
    ( sub_atom(T, 0, 1, _, '-') -> P = 7 ; P = 9 ).
pgw_expr(bool(true), _, _, d(9, true), bool).
pgw_expr(bool(false), _, _, d(9, false), bool).
pgw_expr(string(S), Ctx, _, d(9, T), string) :-
    (   string_length(S, 0)
    ->  pgw_empty_str(T)
    ;   Ctx = x(Program, _, _, _),
        pgw_literals(Program, Ls),
        nth1(I, Ls, S0), S0 == S, !,
        string_length(S, N),
        pgw_literal_name(Program, I, Name),
        pgw_str_ref(N, Name, T)
    ).

pgw_expr(slice(S, I, J), Ctx, Env, d(9, T), string) :-
    pgw_expr(S, Ctx, Env, DS, _),
    pgw_expr(I, Ctx, Env, DI, _),
    pgw_expr(J, Ctx, Env, DJ, _),
    pgw_text(DS, 0, XS), pgw_text(DI, 0, XI), pgw_text(DJ, 0, XJ),
    format(atom(T), 'PG_slice(~w, ~w, ~w)', [XS, XI, XJ]).
pgw_expr(list(ET, Items), Ctx, Env, d(9, T), list(ET)) :-
    (   Items == []
    ->  pgw_empty_list(T)
    ;   length(Items, N), length(Ts, N), maplist(=(ET), Ts),
        pgw_args(Items, Ts, Ctx, Env, Xs),
        pgw_member(ET, M),
        findall(V, ( member(X, Xs), format(atom(V), '{.~w = ~w}', [M, X]) ), Vs),
        atomic_list_concat(Vs, ', ', In),
        format(atom(T), 'PG_list_of(~d, (const PG_val[]){~w})', [N, In])
    ).

pgw_expr(get(L, I), Ctx, Env, d(9, T), ET) :-
    pgw_list_args(L, [I], [int], Ctx, Env, ET, Xs),
    atomic_list_concat(Xs, ', ', In),
    pgw_member(ET, M),
    format(atom(T), 'PG_get(~w).~w', [In, M]).
pgw_expr(set(L, I, V), Ctx, Env, d(9, T), list(ET)) :-
    pgw_list_args(L, [I, V], [int, ET], Ctx, Env, ET, [XL, XI, XV]),
    pgw_member(ET, M),
    format(atom(T), 'PG_set(~w, ~w, (PG_val){.~w = ~w})', [XL, XI, M, XV]).
pgw_expr(insert(L, I, V), Ctx, Env, d(9, T), list(ET)) :-
    pgw_list_args(L, [I, V], [int, ET], Ctx, Env, ET, [XL, XI, XV]),
    pgw_member(ET, M),
    format(atom(T), 'PG_insert(~w, ~w, (PG_val){.~w = ~w})', [XL, XI, M, XV]).
pgw_expr(remove(L, I), Ctx, Env, d(9, T), list(ET)) :-
    pgw_list_args(L, [I], [int], Ctx, Env, ET, Xs),
    atomic_list_concat(Xs, ', ', In),
    format(atom(T), 'PG_remove(~w)', [In]).
pgw_expr(sublist(L, I, J), Ctx, Env, d(9, T), list(ET)) :-
    pgw_list_args(L, [I, J], [int, int], Ctx, Env, ET, Xs),
    atomic_list_concat(Xs, ', ', In),
    format(atom(T), 'PG_sublist(~w)', [In]).
pgw_expr(set_in(L, I, V), Ctx, Env, d(9, T), list(ET)) :-
    pgw_list_args(L, [I, V], [int, ET], Ctx, Env, ET, [XL, XI, XV]),
    pgw_member(ET, M),
    format(atom(T), 'PG_set_in(~w, ~w, (PG_val){.~w = ~w})', [XL, XI, M, XV]).
pgw_expr(insert_in(L, I, V), Ctx, Env, d(9, T), list(ET)) :-
    pgw_list_args(L, [I, V], [int, ET], Ctx, Env, ET, [XL, XI, XV]),
    pgw_member(ET, M),
    format(atom(T), 'PG_insert_in(~w, ~w, (PG_val){.~w = ~w})', [XL, XI, M, XV]).
pgw_expr(remove_in(L, I), Ctx, Env, d(9, T), list(ET)) :-
    pgw_list_args(L, [I], [int], Ctx, Env, ET, Xs),
    atomic_list_concat(Xs, ', ', In),
    format(atom(T), 'PG_remove_in(~w)', [In]).
pgw_expr(copy(L), Ctx, Env, d(9, T), list(ET)) :-
    pgw_list_args(L, [], [], Ctx, Env, ET, [XL]),
    format(atom(T), 'PG_copy(~w)', [XL]).
pgw_expr(lend(var(V)), Ctx, Env, d(9, T), list(ET)) :-
    memberchk(V-list(ET), Env),
    pgw_vname(Ctx, V, CV),
    format(atom(T), 'PG_lend(&~w)', [CV]).
pgw_expr(var(V), Ctx, Env, d(9, CV), T) :-
    memberchk(V-T, Env),
    pgw_vname(Ctx, V, CV).
pgw_expr(call(G, As), Ctx, Env, d(9, T), RT) :-
    Ctx = x(Program, FNames, _, _),
    once(program_signature(Program, G, PTs, RT)),
    memberchk(G-CG0, FNames),
    nb_getval('$pgw_own', Consumed),
    (   memberchk(G-_, Consumed) -> pgw_own_name(CG0, CG) ; CG = CG0 ),
    pgw_args(As, PTs, Ctx, Env, Xs),
    atomic_list_concat(Xs, ', ', ArgText),
    format(atom(T), '~w(~w)', [CG, ArgText]).
pgw_expr(binary(Op, A, B), Ctx, Env, D, T) :-
    pgw_expr(A, Ctx, Env, DA, TA),
    pgw_expr(B, Ctx, Env, DB, TB),
    pgw_binary(Op, DA, TA, DB, TB, D, T).
pgw_expr(unary(Op, A), Ctx, Env, D, T) :-
    pgw_expr(A, Ctx, Env, DA, TA),
    pgw_unary(Op, DA, TA, D, T).

pgw_empty_str('(PG_str){0, 0}') :- pgw_cicilang, !.
pgw_empty_str('(PG_str){0, NULL}').

pgw_str_ref(N, Name, T) :-
    pgw_cicilang, !,
    format(atom(T), '(PG_str){~d, (uintptr_t)~w}', [N, Name]).
pgw_str_ref(N, Name, T) :-
    format(atom(T), '(PG_str){~d, ~w}', [N, Name]).

pgw_empty_list('(PG_list){0, 0, 0}') :- pgw_cicilang, !.
pgw_empty_list('(PG_list){0, NULL}').

%% A list construct's operands: the list first, its element type ET
%% taken from it, then the others, each made the type it goes to.
pgw_list_args(L, Others, Types, Ctx, Env, ET, [XL|Xs]) :-
    pgw_expr(L, Ctx, Env, DL, list(ET)),
    pgw_text(DL, 0, XL),
    pgw_args(Others, Types, Ctx, Env, Xs).

pgw_args([], [], _, _, []).
pgw_args([A|As], [PT|PTs], Ctx, Env, [X|Xs]) :-
    pgw_expr(A, Ctx, Env, D, TA),
    pgw_convert(D, TA, PT, D1),
    pgw_text(D1, 0, X),
    pgw_args(As, PTs, Ctx, Env, Xs).

%% An int made a double where a double goes; anything else as it is.
pgw_convert(D, int, float, d(7, T)) :- !,
    pgw_text(D, 7, X),
    format(atom(T), '(double) ~w', [X]).
pgw_convert(D, _, _, D).

pgw_numtype(int, int, int) :- !.
pgw_numtype(_, _, float).

pgw_binary(Op, DA, TA, DB, TB, d(9, T), RT) :-
    pgw_arith(Op, Sym, Fn), !,
    pgw_numtype(TA, TB, RT),
    pgw_convert(DA, TA, RT, CA),
    pgw_convert(DB, TB, RT, CB),
    (   RT == int
    ->  pgw_text(CA, 0, XA),
        pgw_text(CB, 0, XB),
        format(atom(T), '~w(~w, ~w)', [Fn, XA, XB])
    ;   (   Sym == '*'
        ->  pgw_text(CA, 6, XA), pgw_text(CB, 7, XB)
        ;   pgw_text(CA, 5, XA), pgw_text(CB, 6, XB)
        ),
        format(atom(T), 'PG_f(~w ~w ~w)', [XA, Sym, XB])
    ).
pgw_binary(div, DA, TA, DB, TB, d(9, T), float) :- !,
    pgw_convert(DA, TA, float, CA),
    pgw_convert(DB, TB, float, CB),
    pgw_text(CA, 0, XA),
    pgw_text(CB, 0, XB),
    format(atom(T), 'PG_div(~w, ~w)', [XA, XB]).
pgw_binary(quot, DA, _, DB, _, d(9, T), int) :- !,
    pgw_text(DA, 0, XA),
    pgw_text(DB, 0, XB),
    format(atom(T), 'PG_quot(~w, ~w)', [XA, XB]).
pgw_binary(rem, DA, _, DB, _, d(9, T), int) :- !,
    pgw_text(DA, 0, XA),
    pgw_text(DB, 0, XB),
    format(atom(T), 'PG_rem(~w, ~w)', [XA, XB]).
pgw_binary(concat, DA, TA, DB, _, d(9, T), TA) :- !,
    pgw_text(DA, 0, XA),
    pgw_text(DB, 0, XB),
    (   TA == string -> Fn = 'PG_concat' ; Fn = 'PG_lconcat' ),
    format(atom(T), '~w(~w, ~w)', [Fn, XA, XB]).
pgw_binary(code_at, DA, _, DB, _, d(9, T), int) :- !,
    pgw_text(DA, 0, XA),
    pgw_text(DB, 0, XB),
    format(atom(T), 'PG_code(~w, ~w)', [XA, XB]).
pgw_binary(Op, DA, list(ET), DB, _, d(P, T), bool) :-
    memberchk(Op-P, [eq-9, ne-7]), !,
    pgw_text(DA, 0, XA),
    pgw_text(DB, 0, XB),
    pgw_sig(ET, S),
    (   Op == eq
    ->  format(atom(T), 'PG_leq(~w, ~w, "~w")', [XA, XB, S])
    ;   format(atom(T), '!PG_leq(~w, ~w, "~w")', [XA, XB, S])
    ).
pgw_binary(Op, DA, string, DB, _, d(P, T), bool) :-
    pgw_compare(Op, Sym, P), !,
    pgw_text(DA, 0, XA),
    pgw_text(DB, 0, XB),
    format(atom(T), 'PG_cmp(~w, ~w) ~w 0', [XA, XB, Sym]).
pgw_binary(Op, DA, TA, DB, TB, d(P, T), bool) :-
    pgw_compare(Op, Sym, P), !,
    (   TA == bool
    ->  CA = DA, CB = DB
    ;   pgw_numtype(TA, TB, NT),
        pgw_convert(DA, TA, NT, CA),
        pgw_convert(DB, TB, NT, CB)
    ),
    pgw_text(CA, 5, XA),
    pgw_text(CB, 5, XB),
    format(atom(T), '~w ~w ~w', [XA, Sym, XB]).
pgw_binary(and, DA, _, DB, _, d(2, T), bool) :- !,
    pgw_text(DA, 2, XA),
    pgw_text(DB, 3, XB),
    format(atom(T), '~w && ~w', [XA, XB]).
pgw_binary(or, DA, _, DB, _, d(1, T), bool) :-
    pgw_text(DA, 3, XA),
    pgw_text(DB, 3, XB),
    format(atom(T), '~w || ~w', [XA, XB]).

pgw_arith(add, '+', 'PG_add').
pgw_arith(sub, '-', 'PG_sub').
pgw_arith(mul, '*', 'PG_mul').

pgw_compare(eq, '==', 3).
pgw_compare(ne, '!=', 3).
pgw_compare(lt, '<', 4).
pgw_compare(le, '<=', 4).
pgw_compare(gt, '>', 4).
pgw_compare(ge, '>=', 4).

pgw_unary(neg, DA, int, d(9, T), int) :- !,
    pgw_text(DA, 0, X),
    format(atom(T), 'PG_neg(~w)', [X]).
pgw_unary(neg, DA, float, d(7, M), float) :- !,
    pgw_text(DA, 7, X),
    (   sub_atom(X, 0, 1, _, '-')
    ->  format(atom(M), '-(~w)', [X])
    ;   format(atom(M), '-~w', [X])
    ).
pgw_unary(abs, DA, int, d(9, T), int) :- !,
    pgw_text(DA, 0, X),
    format(atom(T), 'PG_abs(~w)', [X]).
pgw_unary(abs, DA, float, d(9, T), float) :- !,
    pgw_text(DA, 0, X),
    format(atom(T), 'fabs(~w)', [X]).
pgw_unary(not, DA, bool, d(7, T), bool) :- !,
    pgw_text(DA, 7, X),
    format(atom(T), '!~w', [X]).
pgw_unary(float, DA, TA, D, float) :- !,
    pgw_convert(DA, TA, float, D).
pgw_unary(trunc, DA, int, DA, int) :- !.
pgw_unary(trunc, DA, float, d(9, T), int) :- !,
    pgw_text(DA, 0, X),
    format(atom(T), 'PG_trunc(~w)', [X]).
pgw_unary(len, DA, list(_), d(9, T), int) :- !,
    pgw_text(DA, 0, X),
    format(atom(T), 'PG_llen(~w)', [X]).
pgw_unary(Op, DA, _, d(9, T), RT) :-
    pgw_string_fn(Op, Fn, RT),
    pgw_text(DA, 0, X),
    format(atom(T), '~w(~w)', [Fn, X]).

pgw_string_fn(len, 'PG_len', int).
pgw_string_fn(char, 'PG_char', string).
pgw_string_fn(str, 'PG_str_of', string).
pgw_string_fn(parse, 'PG_parse', int).

%% ---- the driver ---------------------------------------------------------------------
%%
%% The driver includes the program's file, and for each function a call
%% names a PG_run_F that makes one call under a jmp_buf and prints its
%% outcome as the term case(Id, Outcome): an int by %lld, a double by
%% %.17g (which reads back as the same double) with `.0' where it has no
%% point, a bool as true or false, a raise as raised('kind').

program_c_driver(Program, File, Calls, Text) :-
    program_c_driver_dialect(Program, File, Calls, c, Text).

program_c_driver_dialect(Program, File, Calls, Dialect, Text) :-
    (   nb_current('$pgw_dialect', Old) -> true ; Old = c ),
    nb_setval('$pgw_dialect', Dialect),
    catch(( program_c_driver_body(Program, File, Calls, Text) ),
          E,
          ( nb_setval('$pgw_dialect', Old), throw(E) )),
    nb_setval('$pgw_dialect', Old).

program_c_driver_body(Program, File, Calls, Text) :-
    Program = program(_, Defs),
    pgw_fnames(Defs, FNames),
    with_output_to(atom(Text), pgw_driver(Program, Defs, FNames, File, Calls)).

pgw_driver(Program, Defs, FNames, File, Calls) :-
    format("/* The cases of ~w, written by coding/compiler/c.pl. */~n~n", [File]),
    % the file comes first: a feature macro that it defines counts only
    % before any header is read; and its main() is none of the driver's
    format("#define main PG_file_main~n#include \"~w\"~n#undef main~n~n#include <stdio.h>~n#include <string.h>~n~n", [File]),
    format("static void PG_put_double(double v)~n{~n    char b[48];~n", []),
    format("    snprintf(b, sizeof b, \"%.17g\", v);~n", []),
    format("    char *e = strchr(b, 'e');~n", []),
    format("    if (strchr(b, '.') != NULL)~n        fputs(b, stdout);~n", []),
    format("    else if (e == NULL) {~n        fputs(b, stdout);~n        fputs(\".0\", stdout);~n", []),
    format("    } else {~n        fwrite(b, 1, (size_t) (e - b), stdout);~n", []),
    format("        fputs(\".0\", stdout);~n        fputs(e, stdout);~n    }~n}~n~n", []),
    (   pgw_texts(Program)
    ->  format("static void PG_put_str(PG_str s)~n{~n    putchar('\"');~n", []),
        format("    for (int64_t i = 0; i < s.n; i++) {~n", []),
        (   pgw_cicilang -> format("        int32_t c = PG_SC(s)[i];~n", [])
        ;   format("        int32_t c = s.c[i];~n", []) ),
        format("        if (c >= 32 && c <= 126 && c != '\"' && c != '\\\\')~n            putchar(c);~n", []),
        format("        else~n            printf(\"\\\\x%X\\\\\", (unsigned) c);~n    }~n", []),
        format("    putchar('\"');~n}~n~n", [])
    ;   true
    ),
    format("static void PG_put_atom(const char *s)~n{~n    putchar('\\'');~n", []),
    format("    for (; *s; s++) {~n        if (*s == '\\\\' || *s == '\\'')~n            putchar('\\\\');~n", []),
    format("        putchar(*s);~n    }~n    putchar('\\'');~n}~n~n", []),
    (   program_has_lists(Program)
    ->  pgw_put_list_lines(PL),
        forall(member(L, PL), format("~w~n", [L]))
    ;   true
    ),
    (   pgw_texts(Program) -> Free = true ; Free = false ),
    forall(( member(function(F, Ps, T, _), Defs), memberchk(_-call(F, _), Calls) ),
           pgw_runner(F, Ps, T, FNames, Free)),
    nb_setval('$pgw_data', 0),
    findall(Line-Decls,
            (   member(Id-call(F, Args), Calls),
                once(program_signature(Program, F, PTs, _)),
                pgw_literals_of(PTs, Args, Xs, Decls),
                atomic_list_concat([Id|Xs], ', ', ArgText),
                format(atom(Line), '    PG_run_~w(~w);', [F, ArgText])
            ),
            Pairs),
    forall(( member(_-Decls, Pairs), member(D, Decls) ), format("~w~n", [D])),
    (   ( member(_-[_|_], Pairs) ) -> nl ; true ),
    format("int main(void)~n{~n", []),
    forall(member(Line-_, Pairs), format("~w~n", [Line])),
    format("    return 0;~n}~n", []).

%% The driver's writer of a list, by the text of its element type.
pgw_put_list_lines(PL) :-
    pgw_put_list_lines_base(PL0),
    pgw_ci_convert(list_driver, PL0, PL).

pgw_put_list_lines_base(
    ['static void PG_put_list(PG_list l, const char *t)',
     '{',
     '    putchar(\'[\');',
     '    for (int64_t k = 0; k < l.n; k++) {',
     '        if (k > 0)',
     '            putchar(\',\');',
     '        PG_val x = l.v[k];',
     '        switch (t[0]) {',
     '        case \'i\': printf("%lld", (long long) x.i); break;',
     '        case \'f\': PG_put_double(x.f); break;',
     '        case \'b\': fputs(x.b ? "true" : "false", stdout); break;',
     '        case \'s\': PG_put_str(x.s); break;',
     '        default: PG_put_list(x.l, t + 1); break;',
     '        }',
     '    }',
     '    putchar(\']\');',
     '}',
     '']).

pgw_runner(F, Ps, T, FNames, Free) :-
    memberchk(F-CF, FNames),
    length(Ps, N),
    pgw_upto(0, N, Is),
    findall(A, ( nth0(I, Ps, param(_, PT)), pgw_ctype(PT, CT), format(atom(A), '~w PG_a~w', [CT, I]) ), As),
    findall(A, ( member(I, Is), format(atom(A), 'PG_a~w', [I]) ), Names),
    atomic_list_concat(['long PG_id'|As], ', ', Params),
    atomic_list_concat(Names, ', ', CallArgs),
    (   pgw_cicilang
    ->  format("static void PG_run_~w(~w)~n{~n", [F, Params]),
        format("    if (setjmp(PG_handler) == 0) {~n", [])
    ;   format("static void PG_run_~w(~w)~n{~n    jmp_buf PG_env;~n    PG_handler = &PG_env;~n", [F, Params]),
        format("    if (setjmp(PG_env) == 0) {~n", [])
    ),
    (   T == none
    ->  format("        ~w(~w);~n        printf(\"case(%ld, value(none))\\n\", PG_id);~n", [CF, CallArgs])
    ;   pgw_ctype(T, CT),
        format("        ~w PG_v = ~w(~w);~n", [CT, CF, CallArgs]),
        format("        printf(\"case(%ld, value(\", PG_id);~n", []),
        pgw_put(T),
        format("        fputs(\"))\\n\", stdout);~n", [])
    ),
    format("    } else {~n        printf(\"case(%ld, raised(\", PG_id);~n", []),
    format("        PG_put_atom(PG_raised);~n        fputs(\"))\\n\", stdout);~n    }~n", []),
    (   Free == true -> format("    PG_free_all();~n", []) ; true ),
    (   pgw_cicilang -> format("}~n~n", [])
    ;   format("    PG_handler = NULL;~n}~n~n", [])
    ).

pgw_put(int) :- format("        printf(\"%lld\", (long long) PG_v);~n", []).
pgw_put(float) :- format("        PG_put_double(PG_v);~n", []).
pgw_put(bool) :- format("        fputs(PG_v ? \"true\" : \"false\", stdout);~n", []).
pgw_put(string) :- format("        PG_put_str(PG_v);~n", []).
pgw_put(list(T)) :- pgw_sig(T, S), format("        PG_put_list(PG_v, \"~w\");~n", [S]).

pgw_upto(I, N, []) :- I >= N, !.
pgw_upto(I, N, [I|Is]) :- I1 is I + 1, pgw_upto(I1, N, Is).

%% A call's arguments as C literals, and the static arrays they name (a
%% list's elements, a string in a list): file-scope data, so a long list
%% takes none of main()'s stack.
pgw_literals_of([], [], [], []).
pgw_literals_of([T|Ts], [A|As], [X|Xs], Decls) :-
    (   T = list(ET)
    ->  pgw_list_data(ET, A, Ref, Decls0),
        format(atom(X), '(PG_list)~w', [Ref])
    ;   pgw_literal(T, A, X), Decls0 = []
    ),
    pgw_literals_of(Ts, As, Xs, Decls1),
    append(Decls0, Decls1, Decls).

%% Ref the initializer {N, PG_dK} of a list of the element type ET, and
%% the declarations of the arrays it names, the innermost first.
pgw_list_data(_, [], Ref, []) :- !,
    (   pgw_cicilang -> Ref = '{0, 0, 0}' ; Ref = '{0, NULL}' ).
pgw_list_data(ET, L, Ref, Decls) :-
    pgw_data_name(Name),
    length(L, N),
    pgw_member(ET, M),
    pgw_elems_data(L, ET, M, Inits, Decls0),
    atomic_list_concat(Inits, ', ', Body),
    format(atom(D), 'static const PG_val ~w[] = {~w};', [Name, Body]),
    append(Decls0, [D], Decls),
    pgw_list_data_ref(N, Name, Ref).

pgw_list_data_ref(N, Name, Ref) :-
    pgw_cicilang, !,
    format(atom(Ref), '{~d, (uintptr_t)~w, 0}', [N, Name]).
pgw_list_data_ref(N, Name, Ref) :-
    format(atom(Ref), '{~d, ~w}', [N, Name]).

pgw_elems_data([], _, _, [], []).
pgw_elems_data([V|Vs], ET, M, [I|Is], Decls) :-
    (   ET = list(ET1)
    ->  pgw_list_data(ET1, V, X, D0)
    ;   ET == string
    ->  pgw_string_data(V, X, D0)
    ;   pgw_literal(ET, V, X), D0 = []
    ),
    format(atom(I), '{.~w = ~w}', [M, X]),
    pgw_elems_data(Vs, ET, M, Is, D1),
    append(D0, D1, Decls).

pgw_string_data(S, Ref, []) :- string_length(S, 0), !,
    (   pgw_cicilang -> Ref = '{0, 0}' ; Ref = '{0, NULL}' ).
pgw_string_data(S, Ref, [D]) :-
    pgw_data_name(Name),
    string_codes(S, Cs),
    length(Cs, N),
    atomic_list_concat(Cs, ', ', Body),
    format(atom(D), 'static const int32_t ~w[] = {~w};', [Name, Body]),
    pgw_string_data_ref(N, Name, Ref).

pgw_string_data_ref(N, Name, Ref) :-
    pgw_cicilang, !,
    format(atom(Ref), '{~d, (uintptr_t)~w}', [N, Name]).
pgw_string_data_ref(N, Name, Ref) :-
    format(atom(Ref), '{~d, ~w}', [N, Name]).

pgw_data_name(Name) :-
    nb_getval('$pgw_data', K0),
    K is K0 + 1,
    nb_setval('$pgw_data', K),
    format(atom(Name), 'PG_d~d', [K]).

%% A call's argument as a C literal of its parameter's type.
pgw_literal(float, A, X) :- integer(A), !, F is float(A), format(atom(X), '~w', [F]).
pgw_literal(int, A, 'INT64_MIN') :- A =:= -9223372036854775808, !.
pgw_literal(string, S, X) :- !,
    (   string_length(S, 0)
    ->  pgw_empty_str(X)
    ;   string_codes(S, Cs),
        length(Cs, N),
        atomic_list_concat(Cs, ', ', Body),
        pgw_string_literal(N, Body, X)
    ).

pgw_literal(_, A, X) :- format(atom(X), '~w', [A]).

pgw_string_literal(N, Body, X) :-
    pgw_cicilang, !,
    format(atom(X), '(PG_str){~d, (uintptr_t)(const int32_t[]){~w}}', [N, Body]).
pgw_string_literal(N, Body, X) :-
    format(atom(X), '(PG_str){~d, (const int32_t[]){~w}}', [N, Body]).

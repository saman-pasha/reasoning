%% coding/workflow/class_synth.pl -- generic class-sheet / object synthesis
%%
%%     workflow_class_synth_run(+Options, -Report)
%%     cgs_parse_sheet(+Json, -Classes, -Errors)
%%     cgs_write_python(+Classes, -Text)
%%     cgs_write_c(+Classes, -Text)
%%     cgs_write_cocolog(+Classes, -Text)
%%
%% A model (or a supplied JSON file) gives a CLASS SHEET as facts only:
%% classes with fields and constructor defaults, and methods with parameter
%% and result types, requirements (a condition that must hold, and the kind
%% that the call raises when it does not) and a small declarative statement
%% body. No implementation code is supplied by the model. The rules here
%% validate the sheet, build a typed class IR, and write working
%% implementations in Python, C and Cocolog.
%%
%% THE CLASS SHEET (JSON):
%%   {"classes": [
%%     {"name": "BankAccount",
%%      "fields": [
%%        {"name": "balance", "type": "int", "default": 0}
%%      ],
%%      "methods": [
%%        {"name": "deposit",
%%         "params": [{"name": "amount", "type": "int"}],
%%         "result": "int",
%%         "requires": [{"when": "amount > 0", "raise": "invalid_amount"}],
%%         "body": [
%%           {"set": "balance", "value": "balance + amount"},
%%           {"return": "balance"}
%%         ]}
%%      ]}
%%   ]}
%%
%% Types: int, float, bool, string, list(int); a method result may also be
%% "none". Each "when" of requires must hold, in order, before the body runs.
%% A body statement has exactly one of let, set, return, raise and if, and
%% no key but its own:
%%   {"let": "name", "value": "FORMULA"}      a local value
%%   {"set": "field", "value": "FORMULA"}     update a field (committed on
%%                                            successful return only)
%%   {"return": "FORMULA"} or {"return": null} (null only for result none)
%%   {"raise": "kind"}                         unconditional refusal
%%   {"if": "FORMULA", "then": [STMTS], "else": [STMTS]}
%% Formulas are coding/plan/sheet.pl's formula language, restricted to the
%% scalar/list(int) subset validated here: arithmetic (the negative of x is
%% -x) and comparisons, booleans, abs/float/trunc/len, string concatenation
%% and length, and list literals plus
%% len/get/set/insert/append/remove/sublist. No method
%% calls, loops, nested objects, inheritance, mutation of parameters, or
%% user-defined helper functions. A raise leaves the receiver unchanged in
%% every target (fields are local copies committed only on success), and a
%% formula raises the same kind in every target: its parts are evaluated
%% from left to right.
%%
%% Options:
%%   out(Dir), action(run|validate), languages([python,c,cocolog]),
%%   sheet(Json) | sheet_file(File) | prompt(Text) | prompt_file(File),
%%   cases_file(File), repairs(N), timeout(Ms).
%% Writes <out>/sheet.json, <out>/python/solution.py, <out>/c/solution.c,
%% <out>/cocolog/solution.pl, per-language drivers and logs, <out>/cases.json
%% (a copy of the cases file), <out>/rows.jsonl, <out>/summary.json,
%% <out>/knowledge.json and <out>/report.md. A supplied file that stands in
%% <out> is not copied and not written over. With no cases file each language
%% compiles or loads its implementation and calls no method; action validate
%% reads the sheet and the cases, and writes no implementation.

:- use_module('coding/plan/sheet.pl').
:- use_module('coding/ir/program.pl').
:- use_module('coding/compiler/run.pl').
:- use_module('coding/shell.pl').
:- use_module('coding/workflow/prompt_workflow.pl').
:- use_module(library(json)).
:- use_module(library(os)).
:- use_module(library(process)).
:- use_module(library(reasoning/live)).

:- set_prolog_flag(double_quotes, string).

:- dynamic cgs_error_seen/1.

%% ---- options and small helpers -----------------------------------------

cgs_opt(Options, Key, Default, Value) :-
    (   memberchk(Key-Value, Options) -> true
    ;   member(Term, Options), Term =.. [Key, Value] -> true
    ;   Value = Default
    ).

cgs_atom(X, A) :-
    (   atom(X) -> A = X
    ;   string(X) -> atom_string(A, X)
    ;   format(atom(A), '~w', [X])
    ).

cgs_text(X, A) :- cgs_atom(X, A).

cgs_string_of(X, S) :-
    (   string(X) -> S = X
    ;   atom(X) -> atom_codes(X, Cs), string_codes(S, Cs)
    ;   format(atom(A), '~w', [X]), atom_codes(A, Cs), string_codes(S, Cs)
    ).

cgs_bool_norm(true, true) :- !.
cgs_bool_norm(@(true), true) :- !.
cgs_bool_norm(false, false) :- !.
cgs_bool_norm(@(false), false) :- !.
cgs_bool_norm(X, X).

cgs_abs(X, Abs) :-
    cgs_atom(X, A),
    (   sub_atom(A, 0, 1, _, '/')
    ->  Abs = A
    ;   working_directory(Cwd, Cwd),
        (   sub_atom(Cwd, _, 1, 0, '/')
        ->  atom_concat(Cwd, A, Abs)
        ;   atom_concat(Cwd, '/', C1), atom_concat(C1, A, Abs)
        )
    ).

cgs_ensure_dir(Dir) :-
    cgs_codegen_shell_quote(Dir, QDir),
    atom_concat('mkdir -p ', QDir, Cmd),
    proc_run(Cmd, 10000, _, Exit),
    (   Exit == 0 -> true
    ;   throw(error(existence_error(directory, Dir), _))
    ).

%% A file that cannot be written is an error that names it, and no failure.
cgs_write_codes(File, Codes) :-
    (   write_file_from_codes(File, Codes) -> true
    ;   throw(error(permission_error(write, file, File), _))
    ).

cgs_write_atom(File, Text) :-
    (   string(Text) -> atom_codes(Text, Codes)
    ;   atom(Text) -> atom_codes(Text, Codes)
    ;   format(atom(A), '~w', [Text]), atom_codes(A, Codes)
    ),
    cgs_write_codes(File, Codes).

cgs_delete_file(File) :-
    (   exists_file(File) -> catch(delete_file(File), _, true) ; true ).

cgs_join_lines(Lines0, Text) :-
    findall(S, (member(L, Lines0), cgs_text(L, S)), Lines),
    atomic_list_concat(Lines, '\n', Body),
    atom_concat(Body, '\n', Text).

cgs_indent(N, Pad) :-
    length(Cs, N),
    maplist(=(0' ), Cs),
    atom_codes(Pad, Cs).

cgs_line(Ind, Fmt, Args, Line) :-
    cgs_indent(Ind, Pad),
    format(atom(Content), Fmt, Args),
    format(atom(Line), '~w~w', [Pad, Content]).

cgs_bool_json(true, @(true)) :- !.
cgs_bool_json(false, @(false)).
cgs_report_pass_json(true, @(true)) :- !.
cgs_report_pass_json(false, @(false)).

cgs_json_rf(json(Pairs), Key, Default, Value) :-
    ( memberchk(Key-V, Pairs) -> Value = V ; Value = Default ).

%% ---- JSON loading ------------------------------------------------------

%% What a file's JSON is: ok(Json), or bad(Why). A byte that is no UTF-8 reads
%% as a code of 0xDC80 to 0xDCFF, and would go out as that byte in the report.
cgs_read_json_file(File, Read) :-
    (   \+ exists_file(File) -> Read = bad('does not exist, or is no regular file')
    ;   read_file_to_codes(File, Codes)
    ->  (   member(C, Codes), C >= 0xDC80, C =< 0xDCFF -> Read = bad('is no UTF-8 text')
        ;   catch(once(json_parse(Codes, Json)), E, true)
        ->  ( var(E) -> Read = ok(Json) ; cgs_json_fault(E, Why), Read = bad(Why) )
        ;   Read = bad('does not read as JSON')
        )
    ;   Read = bad('cannot be read')
    ).

cgs_json_fault(error(syntax_error(What0), json_at(Rest)), Why) :- !,
    ( is_list(What0) -> format(atom(What), 'the letters ~s', [What0]) ; What = What0 ),
    atomic_list_concat([Where|_], '\n', Rest),
    ( Where == '' -> At = '' ; format(atom(At), ' at `~w\'', [Where]) ),
    format(atom(Why), 'does not read as JSON: there should be ~w~w', [What, At]).
cgs_json_fault(_, 'does not read as JSON').

cgs_json_value(J, Json) :- J = json(_), !, Json = J.
cgs_json_value(A, Json) :-
    cgs_atom(A, T),
    catch(json_parse(T, Json), _, fail).

%% ---- names and types ---------------------------------------------------

%% The name that a fault goes on with: the one of the sheet, so that the
%% formulas that read it find it and only one fault is said of it.
cgs_name_given('', Word, Word) :- !.
cgs_name_given(Name, _, Name).

cgs_ident_ok(N) :-
    atom(N), N \== '',
    atom_codes(N, [C|Cs]),
    C >= 0'a, C =< 0'z,
    forall(member(D, Cs),
           ( D >= 0'a, D =< 0'z ; D >= 0'0, D =< 0'9 ; D =:= 0'_ )),
    \+ sub_atom(N, _, _, _, '__'),
    \+ cgs_reserved_name(N).

cgs_class_name_ok(N) :-
    atom(N), N \== '',
    atom_codes(N, [C|Cs]),
    ( C >= 0'a, C =< 0'z ; C >= 0'A, C =< 0'Z ),
    forall(member(D, Cs),
           ( D >= 0'a, D =< 0'z ; D >= 0'A, D =< 0'Z
           ; D >= 0'0, D =< 0'9 ; D =:= 0'_ )),
    \+ sub_atom(N, _, _, _, '__'),
    downcase_atom(N, L),
    \+ memberchk(L, [class, import, package, module, program, cs]),
    \+ sub_atom(L, 0, _, _, 'cs_'),
    \+ cgs_reserved_name(N),
    \+ memberchk(N, ['None', 'True', 'False', 'ProgramError', zip,
                      'CG_List', main, asm, typeof]),
    \+ cgs_c_library_name(N).

cgs_reserved_name(N) :-
    memberchk(N, [and, as, assert, async, await, break, class, continue,
                  def, del, elif, else, except, finally, for, from, global,
                  if, import, in, is, lambda, nonlocal, not, or, pass, raise,
                  return, try, while, with, yield, match, case, type, abs,
                  float, int, math, super, len, str, chr, ord, list,
                  auto, restrict, signed, unsigned, short, long, void,
                  char, double, struct, union, enum, const, static, extern,
                  typedef, sizeof, goto, switch, default, do, register,
                  volatile, inline, bool, true, false, null, none, new,
                  delete, this, namespace, template, typename, using,
                  math_errhandling,                    % a macro of math.h
                  class_synth, cs, program, programerror]).

%% The names that C17 gives to the headers of the generated C files: a class
%% is a type there and a method is a function, and neither can have one.
cgs_c_library_name(N) :-
    (   member(M, [acos, asin, atan, atan2, cos, sin, tan, acosh, asinh, atanh,
                   cosh, sinh, tanh, exp, exp2, expm1, frexp, ilogb, ldexp,
                   log, log10, log1p, log2, logb, modf, scalbn, scalbln, cbrt,
                   fabs, hypot, pow, sqrt, erf, erfc, lgamma, tgamma, ceil,
                   floor, nearbyint, rint, lrint, llrint, round, lround,
                   llround, trunc, fmod, remainder, remquo, copysign, nan,
                   nextafter, nexttoward, fdim, fmax, fmin, fma]),
        sub_atom(N, 0, _, A, M),
        ( A == 0 ; A == 1, sub_atom(N, _, 1, 0, S), memberchk(S, [f, l]) )
    ;   memberchk(N, [float_t, double_t, 'NAN', 'INFINITY', 'HUGE_VAL',
                      'HUGE_VALF', 'HUGE_VALL', 'FP_INFINITE', 'FP_NAN',
                      'FP_NORMAL', 'FP_SUBNORMAL', 'FP_ZERO', 'FP_ILOGB0',
                      'FP_ILOGBNAN', 'MATH_ERRNO', 'MATH_ERREXCEPT',
                      math_errhandling, fpclassify, isfinite,
                      isinf, isnan, isnormal, signbit, isgreater, isgreaterequal,
                      isless, islessequal, islessgreater, isunordered,
                      memcpy, memmove, memcmp, memchr, memset, strcpy, strncpy,
                      strcat, strncat, strcmp, strcoll, strncmp, strxfrm, strchr,
                      strcspn, strpbrk, strrchr, strspn, strstr, strtok, strerror,
                      strlen, setjmp, longjmp, jmp_buf,
                      'NULL', offsetof, size_t, ptrdiff_t, max_align_t, wchar_t,
                      'FILE', 'EOF', 'BUFSIZ', 'FILENAME_MAX', 'FOPEN_MAX',
                      'TMP_MAX', 'L_tmpnam', 'SEEK_CUR', 'SEEK_END', 'SEEK_SET',
                      fpos_t, stdin, stdout, stderr,
                      remove, rename, tmpfile, tmpnam, fclose, fflush, fopen,
                      freopen, setbuf, setvbuf, fprintf, fscanf, printf, scanf,
                      snprintf, sprintf, sscanf, vfprintf, vfscanf, vprintf,
                      vscanf, vsnprintf, vsprintf, vsscanf, fgetc, fgets, fputc,
                      fputs, getc, getchar, putc, putchar, puts, ungetc, fread,
                      fwrite, fgetpos, fseek, fsetpos, ftell, rewind, clearerr,
                      feof, ferror, perror])
    ;   member(P, [int, uint, int_least, uint_least, int_fast, uint_fast]),
        member(B, [8, 16, 32, 64]),
        atomic_list_concat([P, B, '_t'], N)
    ;   memberchk(N, [intptr_t, uintptr_t, intmax_t, uintmax_t])
    ;   member(P, ['INT', 'UINT', 'PTRDIFF', 'SIZE', 'SIG_ATOMIC', 'WCHAR', 'WINT']),
        sub_atom(N, 0, _, _, P),
        member(E, ['_MAX', '_MIN']),
        sub_atom(N, _, _, 0, E)
    ), !.

%% A supported type: int, float, bool, string, list(int).
cgs_type_parse(T0, T) :-
    cgs_atom(T0, T1),
    atom_codes(T1, Cs0),
    exclude(cgs_space, Cs0, Cs),
    phrase(cgs_type_codes(T), Cs).

cgs_space(C) :- memberchk(C, [0' , 0'\t, 0'\n, 0'\r]).

cgs_type_codes(T) -->
    cgs_type_word(W), cgs_type_rest(W, T).

cgs_type_word(W) -->
    cgs_type_letters(Ls), { Ls \== [], atom_codes(W, Ls) }.

cgs_type_letters([C|Cs]) --> [C], { C >= 0'a, C =< 0'z }, !, cgs_type_letters(Cs).
cgs_type_letters([]) --> [].

cgs_type_rest(list, list(int)) -->
    [0'(], cgs_type_word(W), { W == int }, [0')], !.
cgs_type_rest(list, list(int)) -->
    [0'[], cgs_type_word(W), { W == int }, [0']], !.
cgs_type_rest(W, W) -->
    { memberchk(W, [int, float, bool, string]) }, !.

cgs_type_white(X, T) :-
    cgs_type_parse(X, T).

%% Parse a result type, allowing none.
cgs_result_type_parse(T0, T) :-
    cgs_atom(T0, A),
    downcase_atom(A, Al),
    ( Al == none -> T = none ; cgs_type_parse(T0, T) ),
    !.

cgs_type_display(T, Text) :- pls_ty(T, Text).

cgs_close_type(T) :-
    (   var(T)
    ->  T = int
    ;   T = list(E) -> cgs_close_type(E)
    ;   true
    ).

cgs_expr_type(Expr, Env, T) :-
    catch(program_expr_type(program(class_synth, []), Env, Expr, T), _, fail).

cgs_env_lookup(Name, Env, T) :-
    memberchk(Name-T, Env).

cgs_env_add_if_new(Name, T, Env, Env2) :-
    (   memberchk(Name-_, Env)
    ->  Env2 = Env
    ;   append(Env, [Name-T], Env2)
    ).

cgs_env_remove(Name, Env, Rest) :-
    exclude(cgs_env_name_is(Name), Env, Rest).

cgs_env_name_is(Name, Name-_).

cgs_env_replace(Name, T, Env, Rest) :-
    cgs_env_remove(Name, Env, Rest0),
    append(Rest0, [Name-T], Rest).

%% ---- error collection --------------------------------------------------

cgs_errors_reset :- nb_setval('$cgs_errors', []).

cgs_error(Fmt, Args) :-
    format(atom(M), Fmt, Args),
    nb_getval('$cgs_errors', Es),
    append(Es, [M], Es1),
    nb_setval('$cgs_errors', Es1).

cgs_errors(Es) :- nb_getval('$cgs_errors', Es).

%% ---- class sheet parsing ----------------------------------------------

cgs_parse_sheet(Json0, Classes, Errors) :-
    cgs_errors_reset,
    (   Json0 = json(_) -> Json = Json0, JsonOk = yes
    ;   cgs_json_value(Json0, Json) -> JsonOk = yes
    ;   Json = invalid, JsonOk = no,
        cgs_error('the class sheet must be a JSON object', [])
    ),
    (   JsonOk == no
    ->  Classes = []
    ;   Json = json(Pairs)
    ->  cgs_only_keys(Pairs, [classes], 'the class sheet', []),
        cgs_json_rf(json(Pairs), classes, invalid, Cs0),
        (   is_list(Cs0), Cs0 \== []
        ->  findall(C, (nth1(I, Cs0, C0), cgs_parse_class(C0, I, C)), Classes0),
            findall(L, (member(class(N, _, _), Classes0), downcase_atom(N, L)), Ls),
            (   Ls == [] -> Classes = Classes0
            ;   msort(Ls, S), sort(Ls, S)
            ->  Classes = Classes0
            ;   cgs_error('two classes have one name, or names that differ only in case', []),
                Classes = []
            ),
            ( cgs_errors([]) -> cgs_check_names(Classes) ; true )
        ;   cgs_error('the class sheet needs "classes", a non-empty list of class objects', []),
            Classes = []
        )
    ;   cgs_error('the class sheet must be a JSON object', []),
        Classes = []
    ),
    cgs_errors(Errors).

cgs_parse_class(C0, I, class(Name, Fields, Methods)) :-
    cgs_json_rf_obj(C0, Pairs),
    (   is_list(Pairs) -> true
    ;   cgs_error('class ~d must be a JSON object', [I]), fail
    ),
    cgs_only_keys(Pairs, [name, fields, methods], 'class ~d', [I]),
    cgs_json_rf(json(Pairs), name, '', Name0),
    cgs_atom(Name0, NameA),
    (   cgs_class_name_ok(NameA) -> Name = NameA
    ;   cgs_error('class ~d name must be letters, digits and single underscores, a letter first, and not a reserved word; it was ~q', [I, Name0]),
        cgs_name_given(NameA, invalid_class, Name)
    ),
    cgs_json_rf(json(Pairs), fields, [], Fs0),
    (   is_list(Fs0), Fs0 \== []
    ->  findall(F, (nth1(J, Fs0, F0), cgs_parse_field(F0, I, J, F)), Fields),
        findall(FN, member(field(FN, _, _), Fields), FNs),
        (   msort(FNs, S1), sort(FNs, S1) -> true
        ;   cgs_error('class ~w has two fields with one name', [Name])
        )
    ;   cgs_error('class ~w must have "fields", a non-empty list of field objects', [Name]),
        Fields = []
    ),
    cgs_json_rf(json(Pairs), methods, [], Ms0),
    (   is_list(Ms0)
    ->  findall(M, (nth1(K, Ms0, M0), cgs_parse_method(M0, Name, Fields, K, M)), Methods),
        findall(MN, member(method(MN, _, _, _, _), Methods), MNs),
        (   msort(MNs, S2), sort(MNs, S2) -> true
        ;   cgs_error('class ~w has two methods with one name', [Name])
        ),
        (   memberchk('new', MNs)
        ->  cgs_error('class ~w: method name new is reserved for the constructor', [Name])
        ;   true
        )
    ;   cgs_error('class ~w: methods must be a list', [Name]),
        Methods = []
    ).

%% The names that the classes get in the generated files: in C one name for
%% each type, constructor and method, in Cocolog one predicate for each name
%% and number of arguments. Two of them, or one and a name that the language
%% has, cannot be the same.
cgs_check_names(Classes) :-
    findall(N, cgs_c_name(Classes, N), Cs),
    findall(P, cgs_cg_name(Classes, P), Ps),
    forall(( member(T-Ns, ['C'-Cs, 'Cocolog'-Ps]), cgs_twice(Ns, D) ),
           cgs_error('two names of the sheet would be ~w in ~w; rename a class or a method', [D, T])),
    forall(( member(N1, Cs), cgs_c_library_name(N1) ),
           cgs_error('the C name ~w is a name of the C library; rename the class or the method', [N1])),
    forall(( member(P1/A1, Ps), functor(H, P1, A1), predicate_property(H, built_in) ),
           cgs_error('the Cocolog predicate ~w/~w is a builtin; rename the class or the method', [P1, A1])).

cgs_c_name(Classes, Name) :-
    member(class(Name, _, _), Classes).
cgs_c_name(Classes, Name) :-
    member(class(Class, _, Methods), Classes),
    ( M = new ; member(method(M, _, _, _, _), Methods) ),
    atomic_list_concat([Class, '_', M], Name).

cgs_cg_name(Classes, Name/Arity) :-
    member(class(Class, _, Methods), Classes),
    downcase_atom(Class, Low),
    (   M = new, Arity = 1
    ;   member(method(M, Params, Result, _, _), Methods),
        length(Params, K),
        ( Result == none -> Arity is K + 2 ; Arity is K + 3 )
    ),
    atomic_list_concat([Low, '_', M], Name).

cgs_twice(Names, Name) :-
    msort(Names, S),
    findall(N, append(_, [N, N|_], S), Ds),
    sort(Ds, Us),
    member(Name, Us).

%% The pairs of an object; of anything else they stay unbound, and the caller
%% says the fault. A class, a field, a method, a parameter or a check that is
%% no object is left out then, so that no second fault is said of it.
cgs_json_rf_obj(json(Pairs), Pairs) :- !.
cgs_json_rf_obj(_, _).

%% A key that nothing reads, and the second of two with one name, is a fact
%% that would be lost in silence: each is a fault.
cgs_only_keys(Pairs, Keys, Fmt, Args) :-
    findall(K, member(K-_, Pairs), Ks),
    findall(K, ( member(K, Ks), \+ memberchk(K, Keys) ), Unknown),
    findall(K, cgs_twice(Ks, K), Twice),
    format(atom(Where), Fmt, Args),
    (   Unknown == [] -> true
    ;   cgs_error('~w: nothing reads the keys ~w; the keys here are ~w', [Where, Unknown, Keys])
    ),
    (   Twice == [] -> true
    ;   cgs_error('~w: the keys ~w stand twice in one object', [Where, Twice])
    ).

cgs_parse_field(F0, CI, FI, field(Name, Type, Default)) :-
    cgs_json_rf_obj(F0, Pairs),
    (   is_list(Pairs) -> true
    ;   cgs_error('class ~d field ~d must be a JSON object', [CI, FI]), fail
    ),
    cgs_only_keys(Pairs, [name, type, default], 'class ~d field ~d', [CI, FI]),
    cgs_json_rf(json(Pairs), name, '', N0),
    cgs_atom(N0, NA),
    (   cgs_ident_ok(NA) -> Name = NA
    ;   cgs_error('class ~d field ~d name must be a lower-case identifier with single underscores and not a reserved word; it was ~q', [CI, FI, N0]),
        cgs_name_given(NA, invalid_field, Name)
    ),
    cgs_json_rf(json(Pairs), type, '', T0),
    (   cgs_type_parse(T0, T) -> Type = T
    ;   cgs_error('class ~d field ~w: type must be int, float, bool, string or list(int); it was ~q', [CI, NA, T0]),
        Type = unknown
    ),
    (   Type == unknown -> Default = 0
    ;   memberchk(default-D0, Pairs), cgs_default_value(Type, D0, Default) -> true
    ;   cgs_error('class ~d field ~w: default is missing or not a value of type ~w', [CI, NA, Type]),
        Default = 0
    ).

cgs_default_value(int, V, V) :- integer(V), !.
cgs_default_value(float, V, F) :- number(V), !, F is float(V).
cgs_default_value(bool, V, B) :- cgs_bool_norm(V, B), memberchk(B, [true, false]), !.
cgs_default_value(string, V, S) :- cgs_text_value(V, S), !.
cgs_default_value(list(int), L, Lout) :-
    is_list(L),
    forall(member(X, L), integer(X)),
    maplist(cgs_identity, L, Lout), !.
cgs_default_value(list(int), @(null), []) :- !.
cgs_identity(X, X).

%% A JSON string as a string of the IR, which holds characters alone: a byte
%% of the file that is no UTF-8 is none.
cgs_text_value(V, S) :- ( atom(V) ; string(V) ), !, cgs_string_of(V, S), pgc_string(S).

cgs_parse_method(M0, CName, Fields, MI, method(Name, Params, Result, Requires, Body)) :-
    cgs_json_rf_obj(M0, Pairs),
    (   is_list(Pairs) -> true
    ;   cgs_error('class ~w method ~d must be a JSON object', [CName, MI]), fail
    ),
    cgs_only_keys(Pairs, [name, params, result, requires, body], 'class ~w method ~d', [CName, MI]),
    cgs_json_rf(json(Pairs), name, '', N0),
    cgs_atom(N0, NA),
    (   cgs_ident_ok(NA) -> Name = NA
    ;   cgs_error('class ~w method ~d name must be a lower-case identifier with single underscores and not a reserved word; it was ~q', [CName, MI, N0]),
        cgs_name_given(NA, invalid_method, Name)
    ),
    (   memberchk(field(Name, _, _), Fields)
    ->  cgs_error('class ~w method ~w: a method cannot have a field\'s name (Python would shadow it)', [CName, Name])
    ;   true
    ),
    cgs_json_rf(json(Pairs), params, [], Ps0),
    findall(FN-FT, member(field(FN, FT, _), Fields), FieldEnv),
    (   is_list(Ps0)
    ->  findall(P, (nth1(PI, Ps0, P0), cgs_parse_param(P0, CName, Name, PI, P)), Params0),
        findall(PN, member(param(PN, _), Params0), PNs),
        (   msort(PNs, S1), sort(PNs, S1) -> true
        ;   cgs_error('class ~w method ~w has two parameters with one name', [CName, Name])
        ),
        findall(PN, (member(param(PN, _), Params0), memberchk(PN-_, FieldEnv)), Shadowed),
        (   Shadowed == [] -> true
        ;   cgs_error('class ~w method ~w: parameters ~w have a field\'s name; rename the parameter', [CName, Name, Shadowed])
        ),
        Params = Params0
    ;   cgs_error('class ~w method ~w: params must be a list', [CName, Name]),
        Params = []
    ),
    findall(PN-PT, member(param(PN, PT), Params), ParamEnv),
    append(FieldEnv, ParamEnv, BaseEnv),
    cgs_json_rf(json(Pairs), result, '', R0),
    (   cgs_result_type_parse(R0, Result) -> true
    ;   cgs_error('class ~w method ~w: result must be a type or none; it was ~q', [CName, Name, R0]),
        Result = unknown
    ),
    cgs_json_rf(json(Pairs), requires, [], Rq0),
    (   is_list(Rq0)
    ->  findall(R, (nth1(RI, Rq0, R0j), cgs_parse_require(R0j, CName, Name, RI, BaseEnv, R)), Requires)
    ;   cgs_error('class ~w method ~w: requires must be a list', [CName, Name]),
        Requires = []
    ),
    cgs_json_rf(json(Pairs), body, none, B0),
    (   is_list(B0)
    ->  cgs_parse_body(B0, top, CName, Name, BaseEnv, Result, Fields, Body, _EnvOut),
        (   \+ memberchk(Result, [none, unknown]), \+ cgs_stmts_terminate(Body)
        ->  cgs_error('class ~w method ~w: a method with result ~w must end with return or raise on every path', [CName, Name, Result])
        ;   true
        )
    ;   cgs_error('class ~w method ~w: body must be a list of statements', [CName, Name]),
        Body = []
    ).

cgs_parse_param(P0, CName, MName, PI, param(Name, Type)) :-
    cgs_json_rf_obj(P0, Pairs),
    (   is_list(Pairs) -> true
    ;   cgs_error('class ~w method ~w parameter ~d must be a JSON object', [CName, MName, PI]), fail
    ),
    cgs_only_keys(Pairs, [name, type], 'class ~w method ~w parameter ~d', [CName, MName, PI]),
    cgs_json_rf(json(Pairs), name, '', N0),
    cgs_atom(N0, NA),
    (   cgs_ident_ok(NA) -> Name = NA
    ;   cgs_error('class ~w method ~w parameter ~d name must be a lower-case identifier with single underscores and not a reserved word; it was ~q', [CName, MName, PI, N0]),
        cgs_name_given(NA, invalid_param, Name)
    ),
    cgs_json_rf(json(Pairs), type, '', T0),
    (   cgs_type_parse(T0, T) -> Type = T
    ;   cgs_error('class ~w method ~w parameter ~w type must be int, float, bool, string or list(int); it was ~q', [CName, MName, NA, T0]),
        Type = unknown
    ).

cgs_parse_require(R0, CName, MName, RI, BaseEnv, require(Expr, Kind)) :-
    cgs_json_rf_obj(R0, Pairs),
    (   is_list(Pairs) -> true
    ;   cgs_error('class ~w method ~w requires ~d must be a JSON object', [CName, MName, RI]), fail
    ),
    cgs_only_keys(Pairs, [when, raise], 'class ~w method ~w requires ~d', [CName, MName, RI]),
    format(atom(Where), 'class ~w method ~w requires ~d (when)', [CName, MName, RI]),
    (   memberchk(when-W0, Pairs), \+ memberchk(if-_, Pairs)
    ->  cgs_formula_ir(W0, BaseEnv, Where, Expr0, T0),
        (   memberchk(T0, [bool, unknown])
        ->  Expr = Expr0
        ;   cgs_error('~w must be a bool formula, not ~w', [Where, T0]), Expr = Expr0
        )
    ;   cgs_error('~w: requires has "when", the condition that must hold, and no "if"; the call raises the kind when the condition is false', [Where]),
        Expr = bool(false)
    ),
    cgs_json_rf(json(Pairs), raise, '', K0),
    cgs_atom(K0, KA),
    (   cgs_ident_ok(KA) -> Kind = KA
    ;   cgs_error('class ~w method ~w requires ~d: raise must be a lower-case identifier with single underscores and not a reserved word; it was ~q', [CName, MName, RI, K0]),
        Kind = invalid_kind
    ).

%% Parse a formula in the environment to a typed IR expression. A formula with
%% a fault has the type unknown, as a type with a fault is: what stands after
%% it is read all the same, and no second fault is said of it.
cgs_formula_ir(Text0, Env, Where, Expr, Type) :-
    cgs_formula_text(Text0, T0),
    (   T0 == ''
    ->  cgs_error('~w: the formula is missing', [Where]), Expr = int(0), Type = unknown
    ;   catch(plan_formula(T0, R), error(Formal, _),
              ( format(atom(Said), '`~w\' does not read: ~w', [T0, Formal]), R = error(Said) )),
        (   R = ok(AST), cgs_reads_unknown(AST, Env)
        ->  Expr = int(0), Type = unknown
        ;   R = ok(AST)
        ->  catch(pls_ir(AST, Env, [], Expr0, Type0), pls_type(Msg0),
                  ( Expr0 = int(0), Type0 = unknown,
                    ( cgs_value_if(AST, Env)
                    -> Msg = 'an if ... then ... else ... gives a bool in a class formula, and no number, string or list; such a value is set to a field in the branches of an if statement'
                    ;  Msg = Msg0 ),
                    cgs_error('~w: ~w', [Where, Msg]) )),
            (   cgs_supported_expr(Expr0)
            ->  Expr = Expr0, Type = Type0, cgs_close_type(Type)
            ;   cgs_error('~w uses a formula construct outside the class-synth subset: ~q', [Where, Expr0]),
                Expr = int(0), Type = unknown
            )
        ;   R = error(Msg0),
            cgs_error('~w: ~w', [Where, Msg0]),
            Expr = int(0), Type = unknown
        )
    ).

%% A formula is a text; a JSON true or false is that text, and null is none.
cgs_formula_text(@(true), true) :- !.
cgs_formula_text(@(false), false) :- !.
cgs_formula_text(@(null), '') :- !.
cgs_formula_text(Text, A) :- cgs_atom(Text, A).

%% The formula reads a name whose type, or whose own formula, has a fault.
cgs_reads_unknown(AST, Env) :-
    compound(AST),
    (   AST = name(N) -> memberchk(N-unknown, Env)
    ;   arg(_, AST, Part), cgs_reads_unknown(Part, Env)
    ), !.

%% The formula holds an if whose branches are no bools. A fact sheet has such
%% an if as a whole value, and the message of plan_formula's types says so.
cgs_value_if(AST, Env) :-
    compound(AST), AST =.. [F|Parts],
    (   F == cond, Parts = [_|Branches], member(B, Branches),
        catch(pls_ir(B, Env, [], _, T), pls_type(_), fail), T \== bool -> true
    ;   member(P, Parts), cgs_value_if(P, Env) -> true
    ).

cgs_supported_expr(int(_)).
cgs_supported_expr(float(_)).
cgs_supported_expr(bool(_)).
cgs_supported_expr(string(_)).
cgs_supported_expr(var(N)) :- atom(N).
cgs_supported_expr(binary(Op, A, B)) :-
    memberchk(Op, [add, sub, mul, div, quot, rem, eq, ne, lt, le, gt, ge,
                   and, or, concat]),
    cgs_supported_expr(A), cgs_supported_expr(B).
cgs_supported_expr(unary(Op, A)) :-
    memberchk(Op, [neg, abs, not, float, trunc, len]),
    cgs_supported_expr(A).
cgs_supported_expr(list(int, Items)) :-
    is_list(Items), maplist(cgs_supported_expr, Items).
cgs_supported_expr(get(L, I)) :- cgs_supported_expr(L), cgs_supported_expr(I).
cgs_supported_expr(set(L, I, V)) :-
    cgs_supported_expr(L), cgs_supported_expr(I), cgs_supported_expr(V).
cgs_supported_expr(insert(L, I, V)) :-
    cgs_supported_expr(L), cgs_supported_expr(I), cgs_supported_expr(V).
cgs_supported_expr(remove(L, I)) :- cgs_supported_expr(L), cgs_supported_expr(I).
cgs_supported_expr(sublist(L, I, J)) :-
    cgs_supported_expr(L), cgs_supported_expr(I), cgs_supported_expr(J).

%% Coerce an expression's type to a wanted type (int -> float, list holes).
cgs_cast_expr(Expr, From, To, Out) :-
    (   ( From == unknown ; To == unknown )
    ->  Out = Expr
    ;   pls_type_unify(From, To)
    ->  Out = Expr, cgs_close_type(To)
    ;   From == int, To == float
    ->  Out = unary(float, Expr)
    ;   catch(pls_coerce(Expr, From, To, Out0), _, fail)
    ->  Out = Out0
    ;   fail
    ).

%% Statement parsing. Mode top: return allowed at end. branch: no return.
cgs_parse_body(List, Mode, CName, MName, Env0, Result, Fields, Stmts, EnvOut) :-
    cgs_parse_stmts(List, Mode, CName, MName, Env0, Result, Fields, Stmts, EnvOut).

cgs_parse_stmts([], _, _, _, Env, _, _, [], Env).
cgs_parse_stmts([S0|Rest], Mode, CName, MName, Env0, Result, Fields, [Stmt|Stmts], EnvOut) :-
    cgs_parse_stmt(S0, Rest, Mode, CName, MName, Env0, Result, Fields, Stmt, Env1),
    cgs_parse_stmts(Rest, Mode, CName, MName, Env1, Result, Fields, Stmts, EnvOut).

cgs_parse_stmt(S0, Rest, Mode, CName, MName, Env, Result, Fields, Stmt, EnvOut) :-
    cgs_json_rf_obj(S0, Pairs),
    (   is_list(Pairs) -> true
    ;   cgs_error('class ~w method ~w: every body statement must be a JSON object', [CName, MName]),
        Pairs = []
    ),
    findall(K, ( member(K, [let, set, return, raise, if, when]), memberchk(K-_, Pairs) ), Kinds),
    forall(( Kinds = [Kind], cgs_stmt_keys(Kind, Keys) ),
           cgs_only_keys(Pairs, Keys, 'class ~w method ~w: the statement ~w', [CName, MName, Kind])),
    (   Kinds = [_, _|_]
    ->  cgs_error('class ~w method ~w: a statement has one of let, set, return, raise and if, and this one has ~w; what an if decides stands in its then and else', [CName, MName, Kinds]),
        Stmt = raise('invalid_statement'), EnvOut = Env
    ;   memberchk(let-N0, Pairs) -> stmt_let(N0, Pairs, CName, MName, Env, Stmt, EnvOut)
    ;   memberchk(set-F0, Pairs) -> stmt_set(F0, Pairs, CName, MName, Env, Fields, Stmt, EnvOut)
    ;   memberchk(return-V0, Pairs) -> stmt_return(V0, Rest, Mode, CName, MName, Env, Result, Stmt, EnvOut)
    ;   memberchk(raise-K0, Pairs) -> stmt_raise(K0, Rest, CName, MName, Env, Stmt, EnvOut)
    ;   memberchk(if-C0, Pairs) -> stmt_if(C0, Pairs, Rest, Mode, CName, MName, Env, Result, Fields, Stmt, EnvOut)
    ;   memberchk(when-C0, Pairs) -> stmt_if(C0, Pairs, Rest, Mode, CName, MName, Env, Result, Fields, Stmt, EnvOut)
    ;   findall(K, member(K-_, Pairs), Ks),
        ( S0 = json(_) -> cgs_error('class ~w method ~w: a statement has one of let, set, return, raise and if, and this one has the keys ~w', [CName, MName, Ks]) ; true ),
        Stmt = raise('invalid_statement'), EnvOut = Env
    ).

cgs_stmt_keys(let, [let, value]).
cgs_stmt_keys(set, [set, value]).
cgs_stmt_keys(return, [return]).
cgs_stmt_keys(raise, [raise]).
cgs_stmt_keys(if, [if, then, else]).
cgs_stmt_keys(when, [when, then, else]).

stmt_let(N0, Pairs, CName, MName, Env, let(Name, Expr, Type), EnvOut) :-
    cgs_atom(N0, NA),
    (   cgs_ident_ok(NA) -> Name = NA
    ;   cgs_error('class ~w method ~w: let name must be a lower-case identifier with single underscores and not a reserved word; it was ~q', [CName, MName, N0]),
        cgs_name_given(NA, invalid_let, Name)
    ),
    (   memberchk(Name-_, Env)
    ->  cgs_error('class ~w method ~w: let ~w reuses an existing field, parameter or local name', [CName, MName, Name])
    ;   true
    ),
    cgs_json_rf(json(Pairs), value, '', V0),
    format(atom(Where), 'class ~w method ~w let ~w', [CName, MName, Name]),
    cgs_formula_ir(V0, Env, Where, Expr, Type),
    cgs_env_add_if_new(Name, Type, Env, EnvOut).

stmt_set(F0, Pairs, CName, MName, Env, Fields, set(Field, Expr), EnvOut) :-
    cgs_atom(F0, FA),
    (   memberchk(field(FA, FT, _), Fields) -> Field = FA, FieldType = FT
    ;   cgs_error('class ~w method ~w: set targets ~q, which is no field', [CName, MName, F0]),
        Field = FA, FieldType = unknown
    ),
    cgs_json_rf(json(Pairs), value, '', V0),
    format(atom(Where), 'class ~w method ~w set ~w', [CName, MName, Field]),
    cgs_formula_ir(V0, Env, Where, Expr0, Type0),
    (   cgs_cast_expr(Expr0, Type0, FieldType, Expr)
    ->  true
    ;   cgs_type_display(Type0, TD),
        cgs_error('~w: the value is ~w where the field is ~w', [Where, TD, FieldType]),
        Expr = Expr0
    ),
    EnvOut = Env.

stmt_return(V0, Rest, Mode, CName, MName, Env, Result, Stmt, EnvOut) :-
    (   Mode == top
    ->  true
    ;   cgs_error('class ~w method ~w: return inside an if branch is outside the class-synth subset; put return at the end of the method', [CName, MName])
    ),
    (   Rest == []
    ->  true
    ;   cgs_error('class ~w method ~w: return must be the final statement of the method body', [CName, MName])
    ),
    (   Result == none
    ->  (   ( V0 == @(null) ; V0 == none ; V0 == '' )
        ->  Stmt = return_none
        ;   cgs_error('class ~w method ~w: result is none, so return must be null or omitted', [CName, MName]),
            Stmt = return_none
        )
    ;   format(atom(Where), 'class ~w method ~w return', [CName, MName]),
        cgs_formula_ir(V0, Env, Where, Expr0, Type0),
        (   cgs_cast_expr(Expr0, Type0, Result, Expr)
        ->  Stmt = return(Expr)
        ;   cgs_type_display(Type0, TD),
            cgs_error('~w: the value is ~w where the result is ~w', [Where, TD, Result]),
            Stmt = return(Expr0)
        )
    ),
    EnvOut = Env.

stmt_raise(K0, Rest, CName, MName, Env, raise(Kind), EnvOut) :-
    cgs_atom(K0, KA),
    (   cgs_ident_ok(KA) -> Kind = KA
    ;   cgs_error('class ~w method ~w: raise must be a lower-case identifier with single underscores and not a reserved word; it was ~q', [CName, MName, K0]),
        Kind = invalid_kind
    ),
    (   Rest == []
    ->  true
    ;   cgs_error('class ~w method ~w: raise must be the last statement of its block', [CName, MName])
    ),
    EnvOut = Env.

stmt_if(C0, Pairs, _Rest, _Mode, CName, MName, Env, Result, Fields, if(Cond, Then, Else), EnvOut) :-
    format(atom(Where), 'class ~w method ~w if', [CName, MName]),
    cgs_formula_ir(C0, Env, Where, Cond0, CT),
    (   memberchk(CT, [bool, unknown]) -> Cond = Cond0
    ;   cgs_error('~w: condition must be a bool formula, not ~w', [Where, CT]),
        Cond = Cond0
    ),
    cgs_json_rf(json(Pairs), then, [], Then0),
    cgs_json_rf(json(Pairs), else, [], Else0),
    (   is_list(Then0)
    ->  cgs_parse_stmts(Then0, branch, CName, MName, Env, Result, Fields, Then, EnvT)
    ;   cgs_error('~w: then must be a list of statements', [Where]),
        Then = [], EnvT = Env
    ),
    (   is_list(Else0)
    ->  cgs_parse_stmts(Else0, branch, CName, MName, Env, Result, Fields, Else, EnvE)
    ;   cgs_error('~w: else must be a list of statements', [Where]),
        Else = [], EnvE = Env
    ),
    cgs_env_merge(EnvT, EnvE, CName, MName, EnvOut).

%% Variables defined on both branches survive an if, with one type.
cgs_env_merge(EnvT, EnvE, CName, MName, Env) :-
    findall(V-T, ( member(V-T, EnvT), memberchk(V-T2, EnvE),
                   cgs_same_type(T, T2) ), Env0),
    findall(V, ( member(V-T, EnvT), memberchk(V-T2, EnvE),
                 \+ cgs_same_type(T, T2) ), Bad),
    (   Bad == [] -> true
    ;   cgs_error('class ~w method ~w: branch variables ~w have two types', [CName, MName, Bad])
    ),
    Env = Env0.

cgs_same_type(T, T) :- !.
cgs_same_type(T, T2) :- ( T == unknown ; T2 == unknown ), !.
cgs_same_type(T, T2) :- pls_type_unify(T, T2).

cgs_stmts_terminate(Stmts) :-
    last(Stmts, S),
    cgs_stmt_terminate(S).

cgs_stmt_terminate(return(_)).
cgs_stmt_terminate(return_none).
cgs_stmt_terminate(raise(_)).
cgs_stmt_terminate(if(_, Th, El)) :-
    cgs_stmts_terminate(Th), cgs_stmts_terminate(El).

%% Env after statements, using let types stored in IR.
cgs_env_after([], Env, Env) :- !.
cgs_env_after([let(V, _, T)|Rest], Env0, Env) :- !,
    cgs_env_add_if_new(V, T, Env0, Env1),
    cgs_env_after(Rest, Env1, Env).
cgs_env_after([if(_, Th, El)|Rest], Env0, Env) :- !,
    cgs_env_after(Th, Env0, EnvT),
    cgs_env_after(El, Env0, EnvE),
    findall(V-T, (member(V-T, EnvT), memberchk(V-T2, EnvE), cgs_same_type(T,T2)), EnvM),
    cgs_env_after(Rest, EnvM, Env).
cgs_env_after([_|Rest], Env0, Env) :- !,
    cgs_env_after(Rest, Env0, Env).

%% The local variables (name-type) of a body, for C. One name can have two
%% types, in the branches of two ifs, and each is a variable of its own.
cgs_body_locals([], []).
cgs_body_locals([S|Ss], Locals) :-
    cgs_body_locals(Ss, Ls),
    (   S = let(V, _, T) -> L0 = [V-T]
    ;   S = if(_, Th, El) ->
        cgs_body_locals(Th, LT), cgs_body_locals(El, LE),
        append(LT, LE, L0)
    ;   L0 = []
    ),
    append(L0, Ls, Ls0),
    list_to_set(Ls0, Locals).

%% ---- shared target naming ---------------------------------------------

cgs_var_for(Target, Name, Fields, Params, Code) :-
    (   memberchk(field(Name, _, _), Fields) -> Prefix = f_
    ;   memberchk(param(Name, _), Params) -> Prefix = p_
    ;   Prefix = l_
    ),
    (   Target == py -> Pre = Prefix
    ;   Target == c -> Pre = Prefix
    ;   Target == cg -> upcase_prefix(Prefix, Pre)
    ),
    atom_concat(Pre, Name, Code).

%% ---- live class-sheet acquisition (facts only) -------------------------

cgs_model_ready :-
    reason_live_ready, !.
cgs_model_ready :-
    reason_live_resting(_),
    lv_key(_),
    lv_model(_).

cgs_stats(Stats) :-
    (   catch(reason_live_stats(St), _, fail)
    ->  findall(K-V, (member(K, [calls, prompt_tokens, completion_tokens]),
                      (memberchk(K-V0, St) -> V = V0 ; V = 0)), Stats)
    ;   Stats = [calls-0, prompt_tokens-0, completion_tokens-0]
    ).

cgs_stat(Stats, Key, V) :-
    ( memberchk(Key-V0, Stats), integer(V0) -> V = V0 ; V = 0 ).

cgs_usage_json(S0, S1, T0, T1, Usage, Sec) :-
    cgs_stat(S0, calls, C0), cgs_stat(S1, calls, C1), C is C1 - C0,
    cgs_stat(S0, prompt_tokens, P0), cgs_stat(S1, prompt_tokens, P1), P is P1 - P0,
    cgs_stat(S0, completion_tokens, Q0), cgs_stat(S1, completion_tokens, Q1), Q is Q1 - Q0,
    Sec is round((T1 - T0) * 1000) / 1000,
    Usage = json([calls-C, prompt_tokens-P, completion_tokens-Q, seconds-Sec]).

cgs_zero_usage(json([calls-0, prompt_tokens-0, completion_tokens-0, seconds-0])).

cgs_live_system(Sys) :-
    Sys = 'You specify classes and objects as JSON fact sheets for a reasoning compiler. Never write implementation code, never use markdown. Reply with ONE JSON object only. Schema: {"classes":[{"name":"ClassName","fields":[{"name":"field_name","type":"int|float|bool|string|list(int)","default":0}],"methods":[{"name":"method_name","params":[{"name":"param_name","type":"int"}],"result":"int|float|bool|string|list(int)|none","requires":[{"when":"formula","raise":"error_kind"}],"body":[{"set":"field_name","value":"formula"},{"return":"formula"}]}]}]}. Each requires condition "when" must hold; the call raises its kind when the condition is false. Each object has the keys shown here and no others. Body statements are {"let":"name","value":"formula"}, {"set":"field","value":"formula"}, {"return":"formula"} (or {"return":null} when result is none), {"raise":"kind"}, {"if":"formula","then":[STATEMENTS],"else":[STATEMENTS]}. A statement is exactly one of them: a set that depends on a condition stands in the then of an if. Formulas use + - * /, quot rem, == != < <= > >=, and or not, abs float trunc, len, string +, and list ops len get set insert append remove sublist. No loops, no method calls, no nested objects, no code. Return must be the final top-level statement; raise ends its block. Field and method names are lower-case identifiers; class names start with a letter.'.

cgs_live_user(Prompt, Prev, User) :-
    (   Prev == []
    ->  format(atom(User), 'CLASS TASK:~n~w~n~nReply with the class sheet JSON only.', [Prompt])
    ;   Prev = [json(PPairs)|_],
        cgs_json_rf(json(PPairs), faults, [], Fs),
        cgs_json_rf(json(PPairs), reply, '', PrevReply),
        cgs_fault_lines(Fs, FT),
        format(atom(User),
               'CLASS TASK:~n~w~n~nYOUR LAST REPLY:~n~w~n~nFAULTS:~n~w~nCorrect them and reply with the class sheet JSON only.',
               [Prompt, PrevReply, FT])
    ).

cgs_fault_lines([], '-') :- !.
cgs_fault_lines(Fs, Text) :-
    findall(L, (member(F, Fs), format(atom(L), '- ~w', [F])), Ls),
    atomic_list_concat(Ls, '\n', Body),
    atom_concat(Body, '\n', Text).

cgs_live_acquire(Prompt, Repairs, SheetJson, Faults, RoundsLog, Usage) :-
    get_time(T0), cgs_stats(S0),
    (   cgs_model_ready
    ->  cgs_live_round(Prompt, Repairs, 1, [], [], SheetJson, Faults, RoundsLog)
    ;   SheetJson = invalid,
        Faults = ['no model ready for live class-sheet acquisition'],
        RoundsLog = [json([round-0, faults-Faults, reply-''])]
    ),
    get_time(T1), cgs_stats(S1),
    cgs_usage_json(S0, S1, T0, T1, Usage, _Sec).

cgs_live_round(Prompt, Repairs, Round, Acc, Rounds0, SheetJson, Faults, RoundsLog) :-
    cgs_live_system(Sys),
    cgs_live_user(Prompt, Acc, User),
    (   catch(lv_ask(class_sheet, Sys, User, Reply0), _, fail),
        nonvar(Reply0)
    ->  cgs_atom(Reply0, Reply),
        (   catch(lv_json(Reply, J), _, fail)
        ->  cgs_parse_sheet(J, _Classes, Errors),
            (   Errors == []
            ->  SheetJson = J, Faults = [],
                append(Rounds0, [json([round-Round, faults-[], reply-Reply])], RoundsLog)
            ;   append(Rounds0, [json([round-Round, faults-Errors, reply-Reply])], Rounds1),
                (   Repairs > 0
                ->  Repairs1 is Repairs - 1,
                    Round1 is Round + 1,
                    cgs_live_round(Prompt, Repairs1, Round1,
                                   [json([faults-Errors, reply-Reply])|Acc],
                                   Rounds1, SheetJson, Faults, RoundsLog)
                ;   SheetJson = invalid, Faults = Errors, RoundsLog = Rounds1
                )
            )
        ;   Errors = ['the model reply did not read as JSON'],
            append(Rounds0, [json([round-Round, faults-Errors, reply-Reply])], Rounds1),
            (   Repairs > 0
            ->  Repairs1 is Repairs - 1, Round1 is Round + 1,
                cgs_live_round(Prompt, Repairs1, Round1,
                               [json([faults-Errors, reply-Reply])|Acc],
                               Rounds1, SheetJson, Faults, RoundsLog)
            ;   SheetJson = invalid, Faults = Errors, RoundsLog = Rounds1
            )
        )
    ;   Errors = ['the model gave no class-sheet reply'],
        append(Rounds0, [json([round-Round, faults-Errors, reply - ''])], Rounds1),
        SheetJson = invalid, Faults = Errors, RoundsLog = Rounds1
    ).

upcase_prefix(f_, 'F_') :- !.
upcase_prefix(p_, 'P_') :- !.
upcase_prefix(l_, 'L_') :- !.
upcase_prefix(P, P).

cgs_fields_names(Fields, Ns) :-
    findall(N, member(field(N, _, _), Fields), Ns).
cgs_params_names(Params, Ns) :-
    findall(N, member(param(N, _), Params), Ns).

cgs_float_lit_text(F, Atom) :-
    format(atom(A0), '~w', [F]),
    (   sub_atom(A0, _, _, _, '.') -> Atom = A0
    ;   sub_atom(A0, _, _, _, 'e') -> Atom = A0
    ;   sub_atom(A0, _, _, _, 'E') -> Atom = A0
    ;   atom_concat(A0, '.0', Atom)
    ).

cgs_int_lit_text(N, Atom) :-
    format(atom(A0), '~w', [N]),
    (   N < 0 -> format(atom(Atom), '(~w)', [A0]) ; Atom = A0 ).

%% Python string literal escaping: valid ASCII escapes for anything odd.
cgs_py_str_lit(S, Atom) :-
    ( string(S) -> string_codes(S, Cs) ; atom_codes(S, Cs) ),
    phrase(cgs_py_str_codes(Cs), Out),
    atom_codes(Body, Out),
    atomic_list_concat(['\'', Body, '\''], Atom).

cgs_py_str_codes([]) --> [].
cgs_py_str_codes([C|Cs]) --> cgs_py_str_code(C), cgs_py_str_codes(Cs).

cgs_py_str_code(0'\\) --> !, "\\\\".
cgs_py_str_code(0'') --> !, "\\'".
cgs_py_str_code(10) --> !, "\\n".
cgs_py_str_code(9) --> !, "\\t".
cgs_py_str_code(13) --> !, "\\r".
cgs_py_str_code(C) --> { C >= 32, C =< 126 }, !, [C].
cgs_py_str_code(C) -->
    { C < 256 -> format(codes(H), '\\x~|~`0t~16r~2+', [C])
    ; C < 65536 -> format(codes(H), '\\u~|~`0t~16r~4+', [C])
    ; format(codes(H), '\\U~|~`0t~16r~8+', [C])
    },
    H.

cgs_py_hint(int, int) :- !.
cgs_py_hint(float, float) :- !.
cgs_py_hint(bool, bool) :- !.
cgs_py_hint(string, str) :- !.
cgs_py_hint(list(int), 'list[int]') :- !.
cgs_py_hint(none, 'None').

cgs_py_default(int, V, A) :- !, cgs_int_lit_text(V, A).
cgs_py_default(float, V, A) :- !, cgs_float_lit_text(V, A).
cgs_py_default(bool, true, True) :- !, True = 'True'.
cgs_py_default(bool, false, False) :- False = 'False'.
cgs_py_default(string, S, A) :- !, cgs_py_str_lit(S, A).
cgs_py_default(list(int), L, A) :- !,
    maplist(cgs_py_int_lit, L, Xs),
    atomic_list_concat(Xs, ', ', In),
    format(atom(A), '[~w]', [In]).
cgs_py_int_lit(N, A) :- format(atom(A0), '~w', [N]), (N < 0 -> format(atom(A), '(~w)', [A0]) ; A = A0).

cgs_py_default_for_field(Type, Value, A) :-
    cgs_py_default(Type, Value, A0),
    (   Type == list(int) -> format(atom(A), 'list(~w)', [A0])
    ;   A = A0
    ).

%% ---- Python expressions -------------------------------------------------

cgs_py_num_operand(Text, T, Want, Out) :-
    (   T == int, Want == float -> format(atom(Out), 'float(~w)', [Text])
    ;   Out = Text
    ).

cgs_py_expr(Expr, Env, Fields, Params, Atom) :-
    cgs_py_expr_(Expr, Env, Fields, Params, Atom).

cgs_py_expr_(int(N), _, _, _, A) :- !, cgs_int_lit_text(N, A).
cgs_py_expr_(float(F), _, _, _, A) :- !, cgs_float_lit_text(F, A0),
    ( sub_atom(A0, 0, 1, _, '-') -> format(atom(A), '(~w)', [A0]) ; A = A0 ).
cgs_py_expr_(bool(true), _, _, _, 'True') :- !.
cgs_py_expr_(bool(false), _, _, _, 'False') :- !.
cgs_py_expr_(string(S), _, _, _, A) :- !, cgs_py_str_lit(S, A).
cgs_py_expr_(var(N), _, Fields, Params, A) :- !, cgs_var_for(py, N, Fields, Params, A).
cgs_py_expr_(list(int, Items), Env, Fields, Params, A) :- !,
    maplist(cgs_py_expr_ctx(Env, Fields, Params), Items, Xs),
    atomic_list_concat(Xs, ', ', In),
    format(atom(A), '[~w]', [In]).
cgs_py_expr_(binary(Op, X, Y), Env, Fields, Params, A) :- !,
    cgs_py_expr_(X, Env, Fields, Params, XA),
    cgs_py_expr_(Y, Env, Fields, Params, YA),
    cgs_expr_type(X, Env, TX),
    cgs_expr_type(Y, Env, TY),
    cgs_py_binary(Op, XA, TX, YA, TY, A).
cgs_py_expr_(unary(Op, X), Env, Fields, Params, A) :- !,
    cgs_py_expr_(X, Env, Fields, Params, XA),
    cgs_expr_type(X, Env, TX),
    cgs_py_unary(Op, XA, TX, A).
cgs_py_expr_(get(L, I), Env, Fields, Params, A) :- !,
    cgs_py_expr_(L, Env, Fields, Params, LA),
    cgs_py_expr_(I, Env, Fields, Params, IA),
    format(atom(A), '_get(~w, ~w)', [LA, IA]).
cgs_py_expr_(set(L, I, V), Env, Fields, Params, A) :- !,
    cgs_py_expr_(L, Env, Fields, Params, LA),
    cgs_py_expr_(I, Env, Fields, Params, IA),
    cgs_py_expr_(V, Env, Fields, Params, VA),
    format(atom(A), '_set(~w, ~w, ~w)', [LA, IA, VA]).
cgs_py_expr_(insert(L, I, V), Env, Fields, Params, A) :- !,
    cgs_py_expr_(L, Env, Fields, Params, LA),
    cgs_py_expr_(I, Env, Fields, Params, IA),
    cgs_py_expr_(V, Env, Fields, Params, VA),
    format(atom(A), '_insert(~w, ~w, ~w)', [LA, IA, VA]).
cgs_py_expr_(remove(L, I), Env, Fields, Params, A) :- !,
    cgs_py_expr_(L, Env, Fields, Params, LA),
    cgs_py_expr_(I, Env, Fields, Params, IA),
    format(atom(A), '_remove(~w, ~w)', [LA, IA]).
cgs_py_expr_(sublist(L, I, J), Env, Fields, Params, A) :- !,
    cgs_py_expr_(L, Env, Fields, Params, LA),
    cgs_py_expr_(I, Env, Fields, Params, IA),
    cgs_py_expr_(J, Env, Fields, Params, JA),
    format(atom(A), '_sublist(~w, ~w, ~w)', [LA, IA, JA]).
cgs_py_expr_(cond(C, X, Y), Env, Fields, Params, A) :- !,
    cgs_py_expr_(C, Env, Fields, Params, CA),
    cgs_py_expr_(X, Env, Fields, Params, XA),
    cgs_py_expr_(Y, Env, Fields, Params, YA),
    format(atom(A), '((~w) if (~w) else (~w))', [XA, CA, YA]).

cgs_py_expr_ctx(Env, Fields, Params, E, A) :-
    cgs_py_expr_(E, Env, Fields, Params, A).

cgs_py_binary(add, XA, TX, YA, TY, A) :- !,
    ( TX == int, TY == int -> format(atom(A), '_i((~w) + (~w))', [XA, YA])
    ; format(atom(A), '_f((~w) + (~w))', [XA, YA]) ).
cgs_py_binary(sub, XA, TX, YA, TY, A) :- !,
    ( TX == int, TY == int -> format(atom(A), '_i((~w) - (~w))', [XA, YA])
    ; format(atom(A), '_f((~w) - (~w))', [XA, YA]) ).
cgs_py_binary(mul, XA, TX, YA, TY, A) :- !,
    ( TX == int, TY == int -> format(atom(A), '_i((~w) * (~w))', [XA, YA])
    ; format(atom(A), '_f((~w) * (~w))', [XA, YA]) ).
cgs_py_binary(div, XA, _, YA, _, A) :- !,
    format(atom(A), '_div(~w, ~w)', [XA, YA]).
cgs_py_binary(quot, XA, _, YA, _, A) :- !,
    format(atom(A), '_quot(~w, ~w)', [XA, YA]).
cgs_py_binary(rem, XA, _, YA, _, A) :- !,
    format(atom(A), '_rem(~w, ~w)', [XA, YA]).
cgs_py_binary(eq, XA, TX, YA, TY, A) :- !,
    (   pls_list_type(TX), pls_list_type(TY)
    ->  format(atom(A), '_leq(~w, ~w)', [XA, YA])
    ;   memberchk(TX, [int, float]), memberchk(TY, [int, float]), (TX == float ; TY == float)
    ->  cgs_py_num_operand(XA, TX, float, X1),
        cgs_py_num_operand(YA, TY, float, Y1),
        format(atom(A), '((~w) == (~w))', [X1, Y1])
    ;   format(atom(A), '((~w) == (~w))', [XA, YA])
    ).
cgs_py_binary(ne, XA, TX, YA, TY, A) :- !,
    (   pls_list_type(TX), pls_list_type(TY)
    ->  format(atom(A), '(not _leq(~w, ~w))', [XA, YA])
    ;   memberchk(TX, [int, float]), memberchk(TY, [int, float]), (TX == float ; TY == float)
    ->  cgs_py_num_operand(XA, TX, float, X1),
        cgs_py_num_operand(YA, TY, float, Y1),
        format(atom(A), '((~w) != (~w))', [X1, Y1])
    ;   format(atom(A), '((~w) != (~w))', [XA, YA])
    ).
cgs_py_binary(lt, XA, TX, YA, TY, A) :- !, cgs_py_cmp('<', XA, TX, YA, TY, A).
cgs_py_binary(le, XA, TX, YA, TY, A) :- !, cgs_py_cmp('<=', XA, TX, YA, TY, A).
cgs_py_binary(gt, XA, TX, YA, TY, A) :- !, cgs_py_cmp('>', XA, TX, YA, TY, A).
cgs_py_binary(ge, XA, TX, YA, TY, A) :- !, cgs_py_cmp('>=', XA, TX, YA, TY, A).
cgs_py_binary(and, XA, _, YA, _, A) :- !,
    format(atom(A), '((~w) and (~w))', [XA, YA]).
cgs_py_binary(or, XA, _, YA, _, A) :- !,
    format(atom(A), '((~w) or (~w))', [XA, YA]).
cgs_py_binary(concat, XA, TX, YA, _, A) :- !,
    (   TX == string -> format(atom(A), '((~w) + (~w))', [XA, YA])
    ;   format(atom(A), '_lconcat(~w, ~w)', [XA, YA])
    ).

cgs_py_cmp(Op, XA, TX, YA, TY, A) :-
    (   memberchk(TX, [int, float]), memberchk(TY, [int, float]), (TX == float ; TY == float)
    ->  cgs_py_num_operand(XA, TX, float, X1),
        cgs_py_num_operand(YA, TY, float, Y1),
        format(atom(A), '((~w) ~w (~w))', [X1, Op, Y1])
    ;   format(atom(A), '((~w) ~w (~w))', [XA, Op, YA])
    ).

cgs_py_unary(neg, XA, int, A) :- !, format(atom(A), '_neg_i(~w)', [XA]).
cgs_py_unary(neg, XA, _, A) :- format(atom(A), '(-(~w))', [XA]).
cgs_py_unary(abs, XA, int, A) :- !, format(atom(A), '_abs_i(~w)', [XA]).
cgs_py_unary(abs, XA, _, A) :- format(atom(A), 'abs(~w)', [XA]).
cgs_py_unary(not, XA, _, A) :- !, format(atom(A), '(not (~w))', [XA]).
cgs_py_unary(float, XA, _, A) :- !, format(atom(A), '_f(float(~w))', [XA]).
cgs_py_unary(trunc, XA, _, A) :- !, format(atom(A), '_trunc(~w)', [XA]).
cgs_py_unary(len, XA, _, A) :- !, format(atom(A), 'len(~w)', [XA]).

%% ---- Python statements and classes -------------------------------------

cgs_py_prelude(Lines) :-
    Lines = [
"class ProgramError(Exception):",
"    def __init__(self, kind):",
"        super().__init__(kind)",
"        self.kind = kind",
"",
"_INT_MIN = -9223372036854775808",
"_INT_MAX = 9223372036854775807",
"",
"def _i(x):",
"    if x < _INT_MIN or x > _INT_MAX:",
"        raise ProgramError('int_overflow')",
"    return x",
"",
"def _f(x):",
"    if x != x or x == float('inf') or x == float('-inf'):",
"        raise ProgramError('float_overflow')",
"    return x",
"",
"def _div(a, b):",
"    if b == 0 or b == 0.0:",
"        raise ProgramError('zero_division')",
"    return _f(float(a) / float(b))",
"",
"def _quot(a, b):",
"    if b == 0:",
"        raise ProgramError('zero_division')",
"    if a == _INT_MIN and b == -1:",
"        raise ProgramError('int_overflow')",
"    q = abs(a) // abs(b)",
"    if (a < 0) != (b < 0):",
"        q = -q",
"    return q",
"",
"def _rem(a, b):",
"    if b == 0:",
"        raise ProgramError('zero_division')",
"    r = abs(a) % abs(b)",
"    if a < 0:",
"        r = -r",
"    return r",
"",
"def _neg_i(x):",
"    if x == _INT_MIN:",
"        raise ProgramError('int_overflow')",
"    return -x",
"",
"def _abs_i(x):",
"    if x == _INT_MIN:",
"        raise ProgramError('int_overflow')",
"    return abs(x)",
"",
"def _trunc(x):",
"    if x < -9223372036854775808.0 or x >= 9223372036854775808.0:",
"        raise ProgramError('int_overflow')",
"    return int(x)",
"",
"def _get(l, i):",
"    if i < 0 or i >= len(l):",
"        raise ProgramError('index_error')",
"    return l[i]",
"",
"def _set(l, i, v):",
"    if i < 0 or i >= len(l):",
"        raise ProgramError('index_error')",
"    r = list(l)",
"    r[i] = v",
"    return r",
"",
"def _insert(l, i, v):",
"    if i < 0 or i > len(l):",
"        raise ProgramError('index_error')",
"    return list(l[:i]) + [v] + list(l[i:])",
"",
"def _remove(l, i):",
"    if i < 0 or i >= len(l):",
"        raise ProgramError('index_error')",
"    return list(l[:i]) + list(l[i+1:])",
"",
"def _sublist(l, i, j):",
"    if i < 0 or j < i or j > len(l):",
"        raise ProgramError('index_error')",
"    return list(l[i:j])",
"",
"def _lconcat(a, b):",
"    return list(a) + list(b)",
"",
"def _leq(a, b):",
"    if len(a) != len(b):",
"        return False",
"    for x, y in zip(a, b):",
"        if x != y:",
"            return False",
"    return True",
""
    ].

cgs_write_python(Classes, Text) :-
    cgs_py_prelude(Pre),
    findall(Lines, (member(C, Classes), cgs_py_class(C, Lines)), CLs),
    append(CLs, ClassLines),
    append(Pre, ClassLines, All),
    cgs_join_lines(All, Text).

cgs_py_class(class(Name, Fields, Methods), Lines) :-
    format(atom(Head), 'class ~w:', [Name]),
    cgs_py_init(Fields, InitLines),
    findall(Mlines, (member(M, Methods), cgs_py_method(Name, Fields, M, Mlines)), MLs),
    flatten_lines(MLs, MethodLines),
    append([Head, ""], InitLines, L1),
    append(L1, [""], L2),
    append(L2, MethodLines, Lines0),
    append(Lines0, [""], Lines).

flatten_lines([], []).
flatten_lines([L|Ls], Out) :-
    ( is_list(L) -> append(L, Rest, Out) ; Out = [L|Rest] ),
    flatten_lines(Ls, Rest).

cgs_py_init(Fields, Lines) :-
    cgs_line(4, 'def __init__(self):', [], Head),
    findall(L, (member(field(F, T, D), Fields),
                cgs_py_default_for_field(T, D, V),
                cgs_line(8, 'self.~w = ~w', [F, V], L)), Body),
    Lines = [Head|Body].

cgs_py_method(_CName, Fields, method(MName, Params, Result, Requires, Body), Lines) :-
    ( Params == [] -> ArgText = 'self'
    ; findall(Arg, (member(param(PN, PT), Params), cgs_py_hint(PT, H),
                    format(atom(Arg), 'p_~w: ~w', [PN, H])), Args),
      atomic_list_concat(['self'|Args], ', ', ArgText)
    ),
    cgs_py_hint(Result, RH),
    format(atom(DefContent), 'def ~w(~w) -> ~w:', [MName, ArgText, RH]),
    cgs_line(4, '~w', [DefContent], DefLine),
    findall(L, (member(field(F, FT, _), Fields),
                cgs_var_for(py, F, Fields, Params, FV),
                ( FT == list(int) -> format(atom(RHS), 'list(self.~w)', [F])
                ; format(atom(RHS), 'self.~w', [F]) ),
                cgs_line(8, '~w = ~w', [FV, RHS], L)), InitLines),
    findall(FN-FT, member(field(FN, FT, _), Fields), FieldEnv),
    findall(PN-PT, member(param(PN, PT), Params), ParamEnv),
    append(FieldEnv, ParamEnv, BaseEnv),
    cgs_py_requires(Requires, Fields, Params, BaseEnv, ReqLines),
    cgs_py_body(Body, Result, Fields, Params, BaseEnv, 8, BodyLines, _EnvOut),
    (   Result == none, \+ cgs_stmts_terminate(Body)
    ->  cgs_py_commit(Fields, Params, 8, CommitLines),
        cgs_line(8, 'return None', [], RetLine),
        append(BodyLines, CommitLines, BodyLines1),
        append(BodyLines1, [RetLine], BodyLines2)
    ;   BodyLines2 = BodyLines
    ),
    append([DefLine|InitLines], ReqLines, L0),
    append(L0, BodyLines2, L1),
    append(L1, [""], Lines).

cgs_py_requires([], _, _, _, []).
cgs_py_requires([require(Cond, Kind)|Rs], Fields, Params, Env, Lines) :-
    cgs_py_expr(Cond, Env, Fields, Params, CondA),
    format(atom(Line1), 'if not (~w):', [CondA]),
    format(atom(Line2), 'raise ProgramError(\'~w\')', [Kind]),
    cgs_line(8, '~w', [Line1], L1),
    cgs_line(12, '~w', [Line2], L2),
    cgs_py_requires(Rs, Fields, Params, Env, Rest),
    Lines = [L1, L2|Rest].

cgs_py_commit(Fields, _, Indent, Lines) :-
    findall(L, (member(field(F, FT, _), Fields),
                cgs_var_for(py, F, Fields, [], FV),
                ( FT == list(int) -> format(atom(RHS), 'list(~w)', [FV])
                ; RHS = FV ),
                cgs_line(Indent, 'self.~w = ~w', [F, RHS], L)), Lines).

cgs_py_body([], _, _, _, Env, _, [], Env) :- !.
cgs_py_body([S|Ss], Result, Fields, Params, Env0, Ind, Lines, EnvOut) :-
    cgs_py_stmt(S, Result, Fields, Params, Env0, Ind, L0, Env1),
    cgs_py_body(Ss, Result, Fields, Params, Env1, Ind, L1, EnvOut),
    append(L0, L1, Lines).

cgs_py_stmt(let(V, Expr, T), _, Fields, Params, Env, Ind, Lines, EnvOut) :- !,
    cgs_py_expr(Expr, Env, Fields, Params, EA),
    cgs_var_for(py, V, Fields, Params, VV),
    cgs_line(Ind, '~w = ~w', [VV, EA], Line),
    Lines = [Line],
    cgs_env_add_if_new(V, T, Env, EnvOut).
cgs_py_stmt(set(F, Expr), _, Fields, Params, Env, Ind, Lines, Env) :- !,
    cgs_py_expr(Expr, Env, Fields, Params, EA),
    cgs_var_for(py, F, Fields, Params, FV),
    cgs_line(Ind, '~w = ~w', [FV, EA], Line),
    Lines = [Line].
cgs_py_stmt(return(Expr), _, Fields, Params, Env, Ind, Lines, Env) :- !,
    cgs_py_expr(Expr, Env, Fields, Params, EA),
    cgs_line(Ind, 'r__ = ~w', [EA], ValLine),
    cgs_py_commit(Fields, Params, Ind, CLs),
    cgs_line(Ind, 'return r__', [], RetLine),
    append([ValLine|CLs], [RetLine], Lines).
cgs_py_stmt(return_none, _, Fields, Params, Env, Ind, Lines, Env) :- !,
    cgs_py_commit(Fields, Params, Ind, CLs),
    cgs_line(Ind, 'return None', [], RetLine),
    append(CLs, [RetLine], Lines).
cgs_py_stmt(raise(Kind), _, _, _, _, Ind, [Line], _) :- !,
    format(atom(Content), 'raise ProgramError(\'~w\')', [Kind]),
    cgs_line(Ind, '~w', [Content], Line).
cgs_py_stmt(if(Cond, Then, Else), Result, Fields, Params, Env0, Ind, Lines, EnvOut) :- !,
    cgs_py_expr(Cond, Env0, Fields, Params, CA),
    format(atom(CondLine), 'if ~w:', [CA]),
    cgs_line(Ind, '~w', [CondLine], IfLine),
    Ind1 is Ind + 4,
    cgs_py_branch(Then, Result, Fields, Params, Env0, Ind1, ThenLines),
    (   Else == []
    ->  ElseLines = []
    ;   cgs_line(Ind, 'else:', [], ElseHead),
        cgs_py_branch(Else, Result, Fields, Params, Env0, Ind1, ElseBody),
        ElseLines = [ElseHead|ElseBody]
    ),
    append([IfLine|ThenLines], ElseLines, Lines),
    cgs_env_after([if(Cond, Then, Else)], Env0, EnvOut).

cgs_py_branch([], _, _, _, _, Ind, Lines) :- !,
    cgs_line(Ind, 'pass', [], L), Lines = [L].
cgs_py_branch(Stmts, Result, Fields, Params, Env0, Ind, Lines) :-
    Stmts \== [],
    cgs_py_body(Stmts, Result, Fields, Params, Env0, Ind, Lines, _).

%% ---- JSON case/scenario loading ---------------------------------------

cgs_type_value(Type, V0, V) :-
    cgs_json_value_for_type(Type, V0, V), !.
cgs_type_value(Type, V0, V) :-
    format(atom(M), 'value ~q is not of type ~w', [V0, Type]),
    cgs_error('~w', [M]), V = V0.

cgs_json_value_for_type(int, V, V) :- integer(V), !.
cgs_json_value_for_type(float, V, F) :- number(V), !, F is float(V).
cgs_json_value_for_type(bool, @(true), true) :- !.
cgs_json_value_for_type(bool, @(false), false) :- !.
cgs_json_value_for_type(bool, true, true) :- !.
cgs_json_value_for_type(bool, false, false) :- !.
cgs_json_value_for_type(string, V, S) :- cgs_text_value(V, S), !.
cgs_json_value_for_type(list(int), L, Lout) :-
    is_list(L), forall(member(X,L), integer(X)), !, Lout = L.

%% ---- C type names, literals and runtime ---------------------------------

cgs_c_type(int, 'int64_t') :- !.
cgs_c_type(float, double) :- !.
cgs_c_type(bool, bool) :- !.
cgs_c_type(string, 'const char *') :- !.
cgs_c_type(list(int), 'CG_List') :- !.

cgs_c_out_type(int, 'int64_t') :- !.
cgs_c_out_type(float, double) :- !.
cgs_c_out_type(bool, bool) :- !.
cgs_c_out_type(string, 'const char *') :- !.
cgs_c_out_type(list(int), 'CG_List') :- !.

cgs_c_zero(Type, Zero) :-
    (   Type == int -> Zero = '0'
    ;   Type == float -> Zero = '0.0'
    ;   Type == bool -> Zero = 'false'
    ;   Type == string -> Zero = '0'
    ;   Zero = '{0}'
    ).

cgs_utf8_bytes([], []).
cgs_utf8_bytes([C|Cs], Out) :-
    cgs_utf8_one(C, B),
    append(B, Rest, Out),
    cgs_utf8_bytes(Cs, Rest).
cgs_utf8_one(C, [C]) :- C >= 0, C =< 0x7F, !.
cgs_utf8_one(C, [B1, B2]) :- C =< 0x7FF, !,
    B1 is 0xC0 \/ (C >> 6), B2 is 0x80 \/ (C /\ 0x3F).
cgs_utf8_one(C, [B1, B2, B3]) :- C =< 0xFFFF, !,
    B1 is 0xE0 \/ (C >> 12), B2 is 0x80 \/ ((C >> 6) /\ 0x3F),
    B3 is 0x80 \/ (C /\ 0x3F).
cgs_utf8_one(C, [B1, B2, B3, B4]) :-
    B1 is 0xF0 \/ (C >> 18), B2 is 0x80 \/ ((C >> 12) /\ 0x3F),
    B3 is 0x80 \/ ((C >> 6) /\ 0x3F), B4 is 0x80 \/ (C /\ 0x3F).

cgs_c_bytes_escape([], []).
cgs_c_bytes_escape([B|Bs], Out) :-
    (   B >= 32, B =< 126, B =\= 34, B =\= 92, B =\= 0'?
    ->  Out = [B|Rest]
    ;   B =:= 34 -> Out = [92, 34|Rest]
    ;   B =:= 92 -> Out = [92, 92|Rest]
    ;   D1 is B // 64, D2 is (B // 8) mod 8, D3 is B mod 8,
        C1 is 48+D1, C2 is 48+D2, C3 is 48+D3, Out = [92, C1, C2, C3|Rest]
    ),
    cgs_c_bytes_escape(Bs, Rest).

cgs_c_str_lit(S, Atom) :-
    ( string(S) -> string_codes(S, Cs) ; atom_codes(S, Cs) ),
    cgs_utf8_bytes(Cs, Bytes),
    cgs_c_bytes_escape(Bytes, Esc),
    append([34|Esc], [34], All),
    atom_codes(Atom, All).

cgs_c_int_lit(N, Atom) :-
    (   N =:= -9223372036854775808 -> Atom = 'INT64_MIN'
    ;   N < 0 -> Abs is -N, format(atom(A), '(-INT64_C(~w))', [Abs]), Atom = A
    ;   format(atom(Atom), 'INT64_C(~w)', [N])
    ).

cgs_c_double_lit(F, Atom) :-
    format(atom(A0), '~w', [F]),
    (   sub_atom(A0, _, _, _, '.') -> A1 = A0
    ;   sub_atom(A0, _, _, _, 'e') -> A1 = A0
    ;   sub_atom(A0, _, _, _, 'E') -> A1 = A0
    ;   atom_concat(A0, '.0', A1)
    ),
    (   sub_atom(A1, 0, 1, _, '-') -> format(atom(Atom), '(~w)', [A1]) ; Atom = A1
    ).

cgs_c_literal(Type, V, A) :-
    (   Type == int -> cgs_c_int_lit(V, A)
    ;   Type == float -> cgs_c_double_lit(V, A)
    ;   Type == bool -> (V == true -> A = 'true' ; A = 'false')
    ;   Type == string -> cgs_c_str_lit(V, A)
    ;   Type == list(int) -> cgs_c_list_lit(V, A)
    ).

cgs_c_list_lit(L, A) :-
    length(L, N),
    (   N == 0 -> A = 'cs_lint(0, 0)'
    ;   maplist(cgs_c_int_lit, L, Xs),
        atomic_list_concat(Xs, ', ', In),
        format(atom(A), 'cs_lint(~w, (const int64_t[]){~w})', [N, In])
    ).

cgs_c_prelude(Lines) :-
    Lines = [
'#include <stdint.h>',
'#include <stdbool.h>',
'#include <stddef.h>',
'#include <math.h>',
'#include <setjmp.h>',
'#include <string.h>',
'',
'#define CS_LIST_MAX 256',
'typedef struct { int64_t len; int64_t a[CS_LIST_MAX]; } CG_List;',
'',
'static jmp_buf cs_jmp;',
'static const char *cs_err;',
'',
'static _Noreturn void cs_raise(const char *k) {',
'    cs_err = k;',
'    longjmp(cs_jmp, 1);',
'}',
'',
'static inline __attribute__((unused)) int64_t cs_add_i(int64_t a, int64_t b) {',
'    int64_t r;',
'    if (__builtin_add_overflow(a, b, &r)) cs_raise("int_overflow");',
'    return r;',
'}',
'static inline __attribute__((unused)) int64_t cs_sub_i(int64_t a, int64_t b) {',
'    int64_t r;',
'    if (__builtin_sub_overflow(a, b, &r)) cs_raise("int_overflow");',
'    return r;',
'}',
'static inline __attribute__((unused)) int64_t cs_mul_i(int64_t a, int64_t b) {',
'    int64_t r;',
'    if (__builtin_mul_overflow(a, b, &r)) cs_raise("int_overflow");',
'    return r;',
'}',
'static inline __attribute__((unused)) int64_t cs_neg_i(int64_t a) {',
'    if (a == INT64_MIN) cs_raise("int_overflow");',
'    return -a;',
'}',
'static inline __attribute__((unused)) int64_t cs_abs_i(int64_t a) {',
'    if (a == INT64_MIN) cs_raise("int_overflow");',
'    return a < 0 ? -a : a;',
'}',
'static inline __attribute__((unused)) double cs_f(double x) {',
'    if (!isfinite(x)) cs_raise("float_overflow");',
'    return x;',
'}',
'static inline __attribute__((unused)) double cs_div_f(double a, double b) {',
'    if (b == 0.0) cs_raise("zero_division");',
'    return cs_f(a / b);',
'}',
'static inline __attribute__((unused)) int64_t cs_quot_i(int64_t a, int64_t b) {',
'    if (b == 0) cs_raise("zero_division");',
'    if (a == INT64_MIN && b == -1) cs_raise("int_overflow");',
'    return a / b;',
'}',
'static inline __attribute__((unused)) int64_t cs_rem_i(int64_t a, int64_t b) {',
'    if (b == 0) cs_raise("zero_division");',
'    if (a == INT64_MIN && b == -1) return 0;',
'    return a % b;',
'}',
'static inline __attribute__((unused)) int64_t cs_trunc(double x) {',
'    if (x < -9223372036854775808.0 || x >= 9223372036854775808.0)',
'        cs_raise("int_overflow");',
'    return (int64_t)x;',
'}',
'static inline __attribute__((unused)) int64_t cs_strlen(const char *s) {',
'    size_t n = strlen(s), i, c = 0;',
'    for (i = 0; i < n; i++)',
'        if ((((unsigned char)s[i]) & 0xC0) != 0x80) c++;',
'    return (int64_t)c;',
'}',
'static inline __attribute__((unused)) int cs_streq(const char *a, const char *b) { return strcmp(a, b) == 0; }',
'static inline __attribute__((unused)) int cs_strcmp(const char *a, const char *b) { return strcmp(a, b); }',
'static unsigned char cs_arena[1 << 20];',
'static size_t cs_arena_used = 0;',
'static inline __attribute__((unused)) const char *cs_strcat(const char *a, const char *b) {',
'    size_t la = strlen(a), lb = strlen(b);',
'    if (cs_arena_used + la + lb + 1 > sizeof(cs_arena)) cs_raise("out_of_memory");',
'    char *r = (char *)(cs_arena + cs_arena_used);',
'    memcpy(r, a, la);',
'    memcpy(r + la, b, lb);',
'    r[la + lb] = 0;',
'    cs_arena_used += la + lb + 1;',
'    return r;',
'}',
'static inline __attribute__((unused)) const char *cs_keep(const char *old, const char *s) {',
'    return strcmp(old, s) == 0 ? old : cs_strcat(s, "");',
'}',
'static inline __attribute__((unused)) CG_List cs_lint(int64_t n, const int64_t *items) {',
'    CG_List r;',
'    r.len = 0;',
'    if (n < 0 || n > CS_LIST_MAX) cs_raise("list_overflow");',
'    r.len = n;',
'    for (int64_t i = 0; i < n; i++) r.a[i] = items ? items[i] : 0;',
'    return r;',
'}',
'static inline __attribute__((unused)) int64_t cs_llen(CG_List l) { return l.len; }',
'static inline __attribute__((unused)) int64_t cs_lget(CG_List l, int64_t i) {',
'    if (i < 0 || i >= l.len) cs_raise("index_error");',
'    return l.a[i];',
'}',
'static inline __attribute__((unused)) CG_List cs_lset(CG_List l, int64_t i, int64_t v) {',
'    if (i < 0 || i >= l.len) cs_raise("index_error");',
'    l.a[i] = v;',
'    return l;',
'}',
'static inline __attribute__((unused)) CG_List cs_linsert(CG_List l, int64_t i, int64_t v) {',
'    if (i < 0 || i > l.len) cs_raise("index_error");',
'    if (l.len + 1 > CS_LIST_MAX) cs_raise("list_overflow");',
'    CG_List r;',
'    r.len = l.len + 1;',
'    for (int64_t k = 0; k < i; k++) r.a[k] = l.a[k];',
'    r.a[i] = v;',
'    for (int64_t k = i; k < l.len; k++) r.a[k + 1] = l.a[k];',
'    return r;',
'}',
'static inline __attribute__((unused)) CG_List cs_lremove(CG_List l, int64_t i) {',
'    if (i < 0 || i >= l.len) cs_raise("index_error");',
'    CG_List r;',
'    r.len = l.len - 1;',
'    for (int64_t k = 0; k < i; k++) r.a[k] = l.a[k];',
'    for (int64_t k = i + 1; k < l.len; k++) r.a[k - 1] = l.a[k];',
'    return r;',
'}',
'static inline __attribute__((unused)) CG_List cs_lsublist(CG_List l, int64_t i, int64_t j) {',
'    if (i < 0 || j < i || j > l.len) cs_raise("index_error");',
'    CG_List r;',
'    r.len = j - i;',
'    for (int64_t k = 0; k < r.len; k++) r.a[k] = l.a[i + k];',
'    return r;',
'}',
'static inline __attribute__((unused)) CG_List cs_lconcat(CG_List a, CG_List b) {',
'    if (a.len + b.len > CS_LIST_MAX) cs_raise("list_overflow");',
'    CG_List r;',
'    r.len = a.len + b.len;',
'    for (int64_t k = 0; k < a.len; k++) r.a[k] = a.a[k];',
'    for (int64_t k = 0; k < b.len; k++) r.a[a.len + k] = b.a[k];',
'    return r;',
'}',
'static inline __attribute__((unused)) int cs_leq(CG_List a, CG_List b) {',
'    if (a.len != b.len) return 0;',
'    for (int64_t k = 0; k < a.len; k++)',
'        if (a.a[k] != b.a[k]) return 0;',
'    return 1;',
'}',
''
    ].

%% ---- C expressions -----------------------------------------------------

cgs_c_field_init(F, T, Init) :-
    field_text_c(T, CT),
    format(atom(Init), '~w ~w = self->~w;', [CT, FVar, F]),
    cgs_var_for(c, F, [field(F, T, dummy)], [], FVar).

%% A field, a parameter or a local; a local's C name holds its type too.
cgs_c_var_name(N, Env, Fields, Params, A) :-
    (   ( memberchk(field(N, _, _), Fields) ; memberchk(param(N, _), Params) )
    ->  cgs_var_for(c, N, Fields, Params, A)
    ;   cgs_env_lookup(N, Env, T),
        cgs_c_local_name(N, T, A)
    ).

cgs_c_local_name(N, T, A) :-
    functor(T, Tag, _),
    format(atom(A), 'l_~w_~w', [N, Tag]).

cgs_c_expr(Expr, Env, Fields, Params, Atom) :- cgs_c_expr_(Expr, Env, Fields, Params, Atom).

field_text_c(T, CT) :- cgs_c_type(T, CT).

cgs_c_expr_(int(N), _, _, _, A) :- !, cgs_c_int_lit(N, A).
cgs_c_expr_(float(F), _, _, _, A) :- !, cgs_c_double_lit(F, A).
cgs_c_expr_(bool(true), _, _, _, 'true') :- !.
cgs_c_expr_(bool(false), _, _, _, 'false') :- !.
cgs_c_expr_(string(S), _, _, _, A) :- !, cgs_c_str_lit(S, A).
cgs_c_expr_(var(N), Env, Fields, Params, A) :- !, cgs_c_var_name(N, Env, Fields, Params, A).
cgs_c_expr_(list(int, Items), Env, Fields, Params, A) :- !,
    length(Items, N),
    (   N == 0 -> A = 'cs_lint(0, 0)'
    ;   findall(int, member(_, Items), Ts),
        cgs_c_args(Items, Ts, Env, Fields, Params, Before, Xs),
        atomic_list_concat(Xs, ', ', In),
        format(atom(A0), 'cs_lint(~w, (const int64_t[]){~w})', [N, In]),
        cgs_c_after(Before, A0, A)
    ).
cgs_c_expr_(binary(Op, X, Y), Env, Fields, Params, A) :- !,
    cgs_expr_type(X, Env, TX),
    cgs_expr_type(Y, Env, TY),
    (   memberchk(Op, [and, or])
    ->  cgs_c_expr_(X, Env, Fields, Params, XA),
        cgs_c_expr_(Y, Env, Fields, Params, YA),
        cgs_c_binary(Op, XA, TX, YA, TY, A)
    ;   cgs_c_args([X, Y], [TX, TY], Env, Fields, Params, Before, [XA, YA]),
        cgs_c_binary(Op, XA, TX, YA, TY, A0),
        cgs_c_after(Before, A0, A)
    ).
cgs_c_expr_(unary(Op, X), Env, Fields, Params, A) :- !,
    cgs_c_expr_(X, Env, Fields, Params, XA),
    cgs_expr_type(X, Env, TX),
    cgs_c_unary(Op, XA, TX, A).
cgs_c_expr_(get(L, I), Env, Fields, Params, A) :- !,
    cgs_c_list_call(cs_lget, [L, I], Env, Fields, Params, A).
cgs_c_expr_(set(L, I, V), Env, Fields, Params, A) :- !,
    cgs_c_list_call(cs_lset, [L, I, V], Env, Fields, Params, A).
cgs_c_expr_(insert(L, I, V), Env, Fields, Params, A) :- !,
    cgs_c_list_call(cs_linsert, [L, I, V], Env, Fields, Params, A).
cgs_c_expr_(remove(L, I), Env, Fields, Params, A) :- !,
    cgs_c_list_call(cs_lremove, [L, I], Env, Fields, Params, A).
cgs_c_expr_(sublist(L, I, J), Env, Fields, Params, A) :- !,
    cgs_c_list_call(cs_lsublist, [L, I, J], Env, Fields, Params, A).
cgs_c_expr_(cond(C, X, Y), Env, Fields, Params, A) :- !,
    cgs_c_expr_(C, Env, Fields, Params, CA),
    cgs_c_expr_(X, Env, Fields, Params, XA),
    cgs_c_expr_(Y, Env, Fields, Params, YA),
    format(atom(A), '((~w) ? (~w) : (~w))', [CA, XA, YA]).

cgs_c_expr_ctx(Env, Fields, Params, E, A) :- cgs_c_expr_(E, Env, Fields, Params, A).

%% A call whose first argument is a list and whose others are ints.
cgs_c_list_call(Name, [L|Is], Env, Fields, Params, A) :-
    findall(int, member(_, Is), Ts),
    cgs_c_args([L|Is], [list(int)|Ts], Env, Fields, Params, Before, As),
    atomic_list_concat(As, ', ', In),
    format(atom(A0), '~w(~w)', [Name, In]),
    cgs_c_after(Before, A0, A).

%% The arguments of a call or an operator. C leaves the order in which they
%% are evaluated to the compiler, and the first that raises gives the kind.
%% So where two of them can raise, each that can is kept in a temporary,
%% from left to right, as Python and Cocolog evaluate them. Before is the
%% text of the temporaries, '' where none is needed.
cgs_c_args(Es, Ts, Env, Fields, Params, Before, As) :-
    maplist(cgs_c_expr_ctx(Env, Fields, Params), Es, As0),
    include(cgs_can_raise, Es, Rs),
    (   Rs = [_, _|_]
    ->  cgs_c_temps(Es, Ts, As0, 1, Ds, As),
        atomic_list_concat(Ds, Before)
    ;   Before = '', As = As0
    ).

cgs_c_temps([], [], [], _, [], []).
cgs_c_temps([E|Es], [T|Ts], [A0|As0], I, Ds, [A|As]) :-
    (   cgs_can_raise(E)
    ->  cgs_c_type(T, CT),
        format(atom(A), 't~d_', [I]),
        format(atom(D), '~w ~w = ~w; ', [CT, A, A0]),
        Ds = [D|Ds1]
    ;   A = A0, Ds = Ds1
    ),
    I1 is I + 1,
    cgs_c_temps(Es, Ts, As0, I1, Ds1, As).

%% The value and its temporaries as one expression of GNU C.
cgs_c_after('', A, A) :- !.
cgs_c_after(Before, A0, A) :- format(atom(A), '({ ~w~w; })', [Before, A0]).

%% An expression that can raise in C: by its own operation or in a part.
cgs_can_raise(E) :-
    E =.. [F|Parts],
    (   memberchk(F, [get, set, insert, remove, sublist]) -> true
    ;   F == binary, Parts = [Op|_], memberchk(Op, [add, sub, mul, div, quot, rem, concat]) -> true
    ;   F == unary, Parts = [Op|_], memberchk(Op, [neg, abs, trunc]) -> true
    ;   F == list, Parts = [_, Items] -> ( length(Items, N), N > 256 -> true ; member(I, Items), cgs_can_raise(I) -> true )
    ;   memberchk(F, [binary, unary]), member(P, Parts), compound(P), cgs_can_raise(P) -> true
    ).

cgs_c_num_arg(Text, T, Want, Out) :-
    (   T == int, Want == float -> format(atom(Out), '(double)(~w)', [Text])
    ;   Out = Text
    ).

cgs_c_num_pair(A, TA, B, TB, A1, B1) :-
    (   (TA == float ; TB == float)
    ->  cgs_c_num_arg(A, TA, float, A1),
        cgs_c_num_arg(B, TB, float, B1)
    ;   A1 = A, B1 = B
    ).

cgs_c_binary(add, A, int, B, int, Out) :- !, format(atom(Out), 'cs_add_i(~w, ~w)', [A, B]).
cgs_c_binary(add, A, TA, B, TB, Out) :- !,
    cgs_c_num_arg(A, TA, float, A1), cgs_c_num_arg(B, TB, float, B1),
    format(atom(Out), 'cs_f((~w) + (~w))', [A1, B1]).
cgs_c_binary(sub, A, int, B, int, Out) :- !, format(atom(Out), 'cs_sub_i(~w, ~w)', [A, B]).
cgs_c_binary(sub, A, TA, B, TB, Out) :- !,
    cgs_c_num_arg(A, TA, float, A1), cgs_c_num_arg(B, TB, float, B1),
    format(atom(Out), 'cs_f((~w) - (~w))', [A1, B1]).
cgs_c_binary(mul, A, int, B, int, Out) :- !, format(atom(Out), 'cs_mul_i(~w, ~w)', [A, B]).
cgs_c_binary(mul, A, TA, B, TB, Out) :- !,
    cgs_c_num_arg(A, TA, float, A1), cgs_c_num_arg(B, TB, float, B1),
    format(atom(Out), 'cs_f((~w) * (~w))', [A1, B1]).
cgs_c_binary(div, A, TA, B, TB, Out) :- !,
    cgs_c_num_arg(A, TA, float, A1), cgs_c_num_arg(B, TB, float, B1),
    format(atom(Out), 'cs_div_f(~w, ~w)', [A1, B1]).
cgs_c_binary(quot, A, _, B, _, Out) :- !, format(atom(Out), 'cs_quot_i(~w, ~w)', [A, B]).
cgs_c_binary(rem, A, _, B, _, Out) :- !, format(atom(Out), 'cs_rem_i(~w, ~w)', [A, B]).
cgs_c_binary(eq, A, TA, B, TB, Out) :- !,
    (   pls_list_type(TA), pls_list_type(TB) -> format(atom(Out), 'cs_leq(~w, ~w)', [A, B])
    ;   TA == bool, TB == bool -> format(atom(Out), '((~w) == (~w))', [A, B])
    ;   TA == string, TB == string -> format(atom(Out), 'cs_streq(~w, ~w)', [A, B])
    ;   cgs_c_num_pair(A, TA, B, TB, A1, B1),
        format(atom(Out), '((~w) == (~w))', [A1, B1])
    ).
cgs_c_binary(ne, A, TA, B, TB, Out) :- !,
    (   pls_list_type(TA), pls_list_type(TB) -> format(atom(Out), '(!cs_leq(~w, ~w))', [A, B])
    ;   TA == bool, TB == bool -> format(atom(Out), '((~w) != (~w))', [A, B])
    ;   TA == string, TB == string -> format(atom(Out), '(!cs_streq(~w, ~w))', [A, B])
    ;   cgs_c_num_pair(A, TA, B, TB, A1, B1),
        format(atom(Out), '((~w) != (~w))', [A1, B1])
    ).
cgs_c_binary(lt, A, TA, B, TB, Out) :- !, cgs_c_cmp('<', A, TA, B, TB, Out).
cgs_c_binary(le, A, TA, B, TB, Out) :- !, cgs_c_cmp('<=', A, TA, B, TB, Out).
cgs_c_binary(gt, A, TA, B, TB, Out) :- !, cgs_c_cmp('>', A, TA, B, TB, Out).
cgs_c_binary(ge, A, TA, B, TB, Out) :- !, cgs_c_cmp('>=', A, TA, B, TB, Out).
cgs_c_binary(and, A, _, B, _, Out) :- !, format(atom(Out), '((~w) && (~w))', [A, B]).
cgs_c_binary(or, A, _, B, _, Out) :- !, format(atom(Out), '((~w) || (~w))', [A, B]).
cgs_c_binary(concat, A, string, B, _, Out) :- !, format(atom(Out), 'cs_strcat(~w, ~w)', [A, B]).
cgs_c_binary(concat, A, _, B, _, Out) :- !, format(atom(Out), 'cs_lconcat(~w, ~w)', [A, B]).

cgs_c_cmp(Op, A, string, B, string, Out) :- !,
    ( Op == '<' -> Cmp = '<' ; Op == '<=' -> Cmp = '<=' ; Op == '>' -> Cmp = '>' ; Cmp = '>=' ),
    format(atom(Out), '(cs_strcmp(~w, ~w) ~w 0)', [A, B, Cmp]).
cgs_c_cmp(Op, A, TA, B, TB, Out) :-
    cgs_c_num_pair(A, TA, B, TB, A1, B1),
    format(atom(Out), '((~w) ~w (~w))', [A1, Op, B1]).

cgs_c_unary(neg, A, int, Out) :- !, format(atom(Out), 'cs_neg_i(~w)', [A]).
cgs_c_unary(neg, A, _, Out) :- format(atom(Out), '(-(~w))', [A]).
cgs_c_unary(abs, A, int, Out) :- !, format(atom(Out), 'cs_abs_i(~w)', [A]).
cgs_c_unary(abs, A, _, Out) :- format(atom(Out), 'fabs(~w)', [A]).
cgs_c_unary(not, A, _, Out) :- !, format(atom(Out), '(!(~w))', [A]).
cgs_c_unary(float, A, int, Out) :- !, format(atom(Out), '(double)(~w)', [A]).
cgs_c_unary(float, A, _, Out) :- format(atom(Out), 'cs_f((double)(~w))', [A]).
cgs_c_unary(trunc, A, int, Out) :- !, format(atom(Out), '(~w)', [A]).
cgs_c_unary(trunc, A, _, Out) :- format(atom(Out), 'cs_trunc((double)(~w))', [A]).
cgs_c_unary(len, A, string, Out) :- !, format(atom(Out), 'cs_strlen(~w)', [A]).
cgs_c_unary(len, A, _, Out) :- format(atom(Out), 'cs_llen(~w)', [A]).

%% ---- C statements and methods ------------------------------------------

cgs_write_c(Classes, Text) :-
    cgs_c_prelude(Pre),
    findall(TLines, (member(class(N, Fs, _), Classes), cgs_c_struct(N, Fs, TLines)), TypeLines),
    findall(CLines, (member(class(N, Fs, Ms), Classes),
                     cgs_c_constructor(N, Fs, CLines)), CtorLines),
    findall(MLines, (member(class(N, Fs, Ms), Classes),
                     member(M, Ms), cgs_c_method(N, Fs, M, MLines)), MLs),
    flatten_lines(MLs, MethLines),
    flatten_lines(TypeLines, TypeL),
    flatten_lines(CtorLines, CtorL),
    append(TypeL, CtorL, L0),
    append(L0, MethLines, All0),
    append([""], All0, All),
    append(Pre, All, AllLines),
    cgs_join_lines(AllLines, Text).

cgs_c_struct(N, Fields, Lines) :-
    format(atom(Head), 'typedef struct ~w {', [N]),
    findall(L, (member(field(F, T, _), Fields),
                cgs_c_type(T, CT),
                format(atom(Line), '    ~w ~w;', [CT, F]), cgs_text(Line, L)), FLines),
    format(atom(Tail), '} ~w;', [N]),
    append([Head|FLines], [Tail, ""], Lines).

cgs_c_constructor(N, Fields, Lines) :-
    format(atom(Head), '~w ~w_new(void) {', [N, N]),
    format(atom(ObjLine), '    ~w self;', [N]),
    findall(L, (member(field(F, T, D), Fields),
                cgs_c_literal(T, D, V),
                format(atom(Line), '    self.~w = ~w;', [F, V]),
                cgs_text(Line, L)), FLines),
    format(atom(RetLine), '    return self;', []),
    format(atom(Close), '}', []),
    append([Head, ObjLine|FLines], [RetLine, Close, ""], Lines).

cgs_c_method(N, Fields, method(MName, Params, Result, Requires, Body), Lines) :-
    findall(FN-FT, member(field(FN, FT, _), Fields), FieldEnv),
    findall(PN-PT, member(param(PN, PT), Params), ParamEnv),
    append(FieldEnv, ParamEnv, BaseEnv),
    cgs_c_sig_text(N, MName, Params, Result, SigText),
    format(atom(DefLine), '~w {', [SigText]),
    findall(L, (member(field(F, T, _), Fields),
                cgs_c_type(T, CT),
                cgs_var_for(c, F, Fields, Params, FV),
                format(atom(Line), '    ~w ~w = self->~w;', [CT, FV, F]),
                cgs_text(Line, L)), FieldInitLines),
    findall(L, (member(param(PN, PT), Params),
                cgs_var_for(c, PN, Fields, Params, PV),
                format(atom(Line), '    (void)~w;', [PV]),
                cgs_text(Line, L)), ParamVoidLines),
    cgs_body_locals(Body, Locals),
    findall(L, (member(V-T, Locals),
                cgs_c_type(T, CT),
                cgs_c_zero(T, Z),
                cgs_c_local_name(V, T, VV),
                format(atom(Line), '    ~w ~w = ~w;', [CT, VV, Z]),
                cgs_text(Line, L)), LocalDeclLines),
    (   Result == none -> OutVoid = []
    ;   OutVoid = ["    (void)out;"]
    ),
    cgs_c_requires(Requires, Fields, Params, BaseEnv, 4, ReqLines),
    cgs_c_body(Body, Result, Fields, Params, BaseEnv, 4, BodyLines, _EnvOut),
    (   Result == none, \+ cgs_stmts_terminate(Body)
    ->  cgs_c_commit(Fields, Params, 4, CommitLines),
        append(CommitLines, ["    return 1;"], TailLines)
    ;   TailLines = ["    return 0;"]
    ),
    append([DefLine], FieldInitLines, L0),
    append(L0, ParamVoidLines, L1),
    append(L1, LocalDeclLines, L2),
    append(L2, OutVoid, L3),
    append(L3, ["    const size_t mark_ = cs_arena_used;",        % a call that raises gives back the room of its strings
                "    if (setjmp(cs_jmp) != 0) { cs_arena_used = mark_; *error = cs_err; return 0; }"], L4),
    append(L4, ReqLines, L5),
    append(L5, BodyLines, L6),
    append(L6, TailLines, L7),
    append(L7, ["}", ""], Lines).

cgs_c_sig_text(N, MName, Params, Result, SigText) :-
    format(atom(SelfArg), '~w *self', [N]),
    findall(Sig, (member(param(PN, PT), Params),
                  cgs_c_type(PT, CT),
                  cgs_var_for(c, PN, [], [param(PN, PT)], PV),
                  format(atom(Sig), '~w ~w', [CT, PV])), PSigs),
    (   Result == none
    ->  append([SelfArg|PSigs], ['const char **error'], Args)
    ;   cgs_c_out_type(Result, OT),
        format(atom(OutA), '~w *out', [OT]),
        append([SelfArg|PSigs], [OutA, 'const char **error'], Args)
    ),
    atomic_list_concat(Args, ', ', ArgText),
    format(atom(SigText), 'int ~w_~w(~w)', [N, MName, ArgText]).

cgs_c_requires([], _, _, _, _, []).
cgs_c_requires([require(Cond, Kind)|Rs], Fields, Params, Env, Ind, Lines) :-
    cgs_c_expr(Cond, Env, Fields, Params, CondA),
    cgs_line(Ind, 'if (!(~w)) { cs_arena_used = mark_; *error = "~w"; return 0; }', [CondA, Kind], L),
    cgs_c_requires(Rs, Fields, Params, Env, Ind, Rest),
    Lines = [L|Rest].

cgs_c_commit(Fields, Params, Ind, Lines) :-
    findall(L, (member(field(F, _, _), Fields),
                cgs_var_for(c, F, Fields, Params, FV),
                cgs_line(Ind, 'self->~w = ~w;', [F, FV], L)), Lines).

cgs_c_body([], _, _, _, Env, _, [], Env) :- !.
cgs_c_body([S|Ss], Result, Fields, Params, Env0, Ind, Lines, EnvOut) :-
    cgs_c_stmt(S, Result, Fields, Params, Env0, Ind, L0, Env1),
    cgs_c_body(Ss, Result, Fields, Params, Env1, Ind, L1, EnvOut),
    append(L0, L1, Lines).

cgs_c_stmt(let(V, Expr, T), _, Fields, Params, Env, Ind, Lines, EnvOut) :- !,
    cgs_c_kept(Expr, Env, Fields, Params, EA),
    cgs_c_local_name(V, T, VV),
    cgs_line(Ind, '~w = ~w;', [VV, EA], Line),
    Lines = [Line],
    cgs_env_add_if_new(V, T, Env, EnvOut).
cgs_c_stmt(set(F, Expr), _, Fields, Params, Env, Ind, Lines, Env) :- !,
    cgs_var_for(c, F, Fields, Params, FV),
    (   cgs_c_caller_text(Expr, Params)
    ->  cgs_c_expr(Expr, Env, Fields, Params, EA0),
        format(atom(EA), 'cs_keep(~w, ~w)', [FV, EA0])      % the store is never freed: the same text takes no room
    ;   cgs_c_expr(Expr, Env, Fields, Params, EA)
    ),
    cgs_line(Ind, '~w = ~w;', [FV, EA], Line),
    Lines = [Line].
cgs_c_stmt(return(Expr), _, Fields, Params, Env, Ind, Lines, Env) :- !,
    cgs_c_kept(Expr, Env, Fields, Params, EA),
    cgs_line(Ind, '*out = ~w;', [EA], SetLine),      % first: it can raise, and then nothing is committed
    cgs_c_commit(Fields, Params, Ind, CLs),
    cgs_line(Ind, 'return 1;', [], RetLine),
    append([SetLine|CLs], [RetLine], Lines).
cgs_c_stmt(return_none, _, Fields, Params, Env, Ind, Lines, Env) :- !,
    cgs_c_commit(Fields, Params, Ind, CLs),
    cgs_line(Ind, 'return 1;', [], RetLine),
    append(CLs, [RetLine], Lines).
cgs_c_stmt(raise(Kind), _, _, _, _, Ind, Lines, _) :- !,
    cgs_line(Ind, 'cs_raise("~w");', [Kind], L1),
    Lines = [L1].
cgs_c_stmt(if(Cond, Then, Else), Result, Fields, Params, Env0, Ind, Lines, EnvOut) :- !,
    cgs_c_expr(Cond, Env0, Fields, Params, CA),
    cgs_line(Ind, 'if (~w) {', [CA], IfLine),
    Ind1 is Ind + 4,
    cgs_c_branch(Then, Result, Fields, Params, Env0, Ind1, ThenLines),
    (   Else == []
    ->  ElseLines = []
    ;   cgs_line(Ind, '} else {', [], ElseHead),
        cgs_c_branch(Else, Result, Fields, Params, Env0, Ind1, ElseBody),
        ElseLines = [ElseHead|ElseBody]
    ),
    cgs_line(Ind, '}', [], Close),
    append([IfLine|ThenLines], ElseLines, Mid),
    append(Mid, [Close], Lines),
    cgs_env_after([if(Cond, Then, Else)], Env0, EnvOut).

%% A value that outlives the call. A string parameter is copied: the
%% caller's buffer is the caller's, to write to or to free.
cgs_c_kept(Expr, Env, Fields, Params, EA) :-
    cgs_c_expr(Expr, Env, Fields, Params, EA0),
    (   cgs_c_caller_text(Expr, Params)
    ->  format(atom(EA), 'cs_strcat(~w, "")', [EA0])
    ;   EA = EA0
    ).

cgs_c_caller_text(var(N), Params) :- memberchk(param(N, string), Params).

cgs_c_branch([], _, _, _, _, Ind, Lines) :- !,
    cgs_line(Ind, '(void)0;', [], L), Lines = [L].
cgs_c_branch(Stmts, Result, Fields, Params, Env0, Ind, Lines) :-
    Stmts \== [],
    cgs_c_body(Stmts, Result, Fields, Params, Env0, Ind, Lines, _).

%% ---- Cocolog literals and helpers --------------------------------------

cgs_cg_str_lit(S, Atom) :-
    ( string(S) -> string_codes(S, Cs) ; atom_codes(S, Cs) ),
    phrase(cgs_cg_str_codes(Cs), Out),
    append([34|Out], [34], All),
    atom_codes(Atom, All).

cgs_cg_str_codes([]) --> [].
cgs_cg_str_codes([C|Cs]) --> cgs_cg_str_code(C), cgs_cg_str_codes(Cs).

cgs_cg_str_code(34) --> !, [92, 34].
cgs_cg_str_code(92) --> !, [92, 92].
cgs_cg_str_code(10) --> !, [92, 110].
cgs_cg_str_code(9) --> !, [92, 116].
cgs_cg_str_code(13) --> !, [92, 114].
cgs_cg_str_code(C) --> { C >= 32, C =< 126 }, !, [C].
cgs_cg_str_code(C) -->
    { format(codes(H), '~16r', [C]) },
    [92, 120], H, [92].

cgs_cg_float_lit(F, Atom) :- cgs_float_lit_text(F, Atom).

cgs_cg_int_lit(N, A) :- format(atom(A), '~w', [N]).

cgs_cg_literal(Type, V, A) :-
    (   Type == int -> cgs_cg_int_lit(V, A)
    ;   Type == float -> cgs_cg_float_lit(V, A)
    ;   Type == bool -> (V == true -> A = true ; A = false)
    ;   Type == string -> cgs_cg_str_lit(V, A)
    ;   Type == list(int) ->
        maplist(cgs_cg_int_item, V, Xs),
        atomic_list_concat(Xs, ', ', In),
        format(atom(A), '[~w]', [In])
    ).

cgs_cg_int_item(N, A) :- format(atom(A), '~w', [N]).

cgs_cg_helpers(Lines) :-
    Lines = [
'cs_eval__(V, E) :-',
'    catch(V is E, error(evaluation_error(K), _), true),',
'    (   var(K) -> true ; K == int_overflow -> throw(class_error(int_overflow)) ; throw(class_error(float_overflow)) ).',
'',
'cslist_get__(L, I, V) :-',
'    ( integer(I), I >= 0, cslist_get_rec__(L, I, V) -> true ; throw(class_error(index_error)) ).',
'cslist_get_rec__([H|_], 0, H) :- !.',
'cslist_get_rec__([_|T], I, V) :- I > 0, I1 is I - 1, cslist_get_rec__(T, I1, V).',
'',
'cslist_append_list__([], B, B).',
'cslist_append_list__([H|T], B, [H|R]) :- cslist_append_list__(T, B, R).',
'cslist_append__(L, V, R) :- cslist_append_list__(L, [V], R).',
'cslist_concat__(A, B, R) :- cslist_append_list__(A, B, R).',
'',
'cslist_remove__(L, I, R) :-',
'    ( integer(I), I >= 0, cslist_remove_rec__(L, I, R) -> true ; throw(class_error(index_error)) ).',
'cslist_remove_rec__([_|T], 0, T) :- !.',
'cslist_remove_rec__([H|T], I, [H|R]) :- I > 0, I1 is I - 1, cslist_remove_rec__(T, I1, R).',
'',
'cslist_set__(L, I, V, R) :-',
'    ( integer(I), I >= 0, cslist_set_rec__(L, I, V, R) -> true ; throw(class_error(index_error)) ).',
'cslist_set_rec__([_|T], 0, V, [V|T]) :- !.',
'cslist_set_rec__([H|T], I, V, [H|R]) :- I > 0, I1 is I - 1, cslist_set_rec__(T, I1, V, R).',
'',
'cslist_insert__(L, I, V, R) :-',
'    ( integer(I), I >= 0, cslist_insert_rec__(L, I, V, R) -> true ; throw(class_error(index_error)) ).',
'cslist_insert_rec__(L, 0, V, [V|L]) :- !.',
'cslist_insert_rec__([H|T], I, V, [H|R]) :- I > 0, I1 is I - 1, cslist_insert_rec__(T, I1, V, R).',
'',
'cslist_take__(_, 0, []) :- !.',
'cslist_take__([H|T], J, [H|R]) :- J > 0, J1 is J - 1, cslist_take__(T, J1, R).',
'cslist_drop_take__(L, 0, J, R) :- !, cslist_take__(L, J, R).',
'cslist_drop_take__([_|T], I, J, R) :- I > 0, I1 is I - 1, J1 is J - 1, cslist_drop_take__(T, I1, J1, R).',
'cslist_sublist__(L, I, J, R) :-',
'    ( integer(I), integer(J), I >= 0, J >= I, cslist_drop_take__(L, I, J, R) -> true ; throw(class_error(index_error)) ).',
'',
'cslist_eq__([], []) :- !.',
'cslist_eq__([H|T], [H2|T2]) :- H =:= H2, cslist_eq__(T, T2).',
''
    ].

%% ---- Cocolog name mapping and fresh variables -------------------------

cgs_cg_var_init(TargetName, N, Atom) :-
    format(atom(Atom), '~w__~d', [TargetName, N]).

cgs_cg_var_name(Name, Fields, Params, Atom) :-
    cgs_var_for(cg, Name, Fields, Params, Atom).

cgs_cg_fresh(Counter0, Counter, Atom) :-
    Counter is Counter0 + 1,
    format(atom(Atom), 'V__~d', [Counter]).

cgs_cg_map_get(Name, Map, Var) :- memberchk(Name-Var, Map).

cgs_cg_map_put(Name, Var, Map, Map2) :-
    exclude(cgs_map_is(Name), Map, Rest),
    append(Rest, [Name-Var], Map2).

cgs_map_is(Name, Name-_).

cgs_cg_initial_map(Fields, Params, Map) :-
    findall(FN-FV, (member(field(FN, _, _), Fields),
                    cgs_cg_var_name(FN, Fields, [], Base),
                    cgs_cg_var_init(Base, 0, FV)), FMap),
    findall(PN-PV, (member(param(PN, _), Params),
                    cgs_cg_var_name(PN, Fields, Params, Base),
                    cgs_cg_var_init(Base, 0, PV)), PMap),
    append(FMap, PMap, Map).

%% ---- Cocolog expression compiler --------------------------------------
%%
%% cgs_cg_expr(+Expr, +Map, +Env, +Fields, +Params, +Counter0,
%%            -Goals, -ValueText, -Counter).
%% Goals is a list of goal texts evaluated first; ValueText is a Prolog
%% value/arithmetic-text term that names the result.

cgs_cg_expr(int(N), _, _, _, _, C, [], A, C) :- !, cgs_cg_int_lit(N, A).
cgs_cg_expr(float(F), _, _, _, _, C, [], A, C) :- !, cgs_cg_float_lit(F, A).
cgs_cg_expr(bool(true), _, _, _, _, C, [], true, C) :- !.
cgs_cg_expr(bool(false), _, _, _, _, C, [], false, C) :- !.
cgs_cg_expr(string(S), _, _, _, _, C, [], A, C) :- !, cgs_cg_str_lit(S, A).
cgs_cg_expr(var(Name), Map, _, _, _, C, [], Var, C) :- !,
    cgs_cg_map_get(Name, Map, Var).
cgs_cg_expr(list(int, Items), Map, Env, Fields, Params, C0, Goals, Val, C) :- !,
    cgs_cg_expr_list(Items, Map, Env, Fields, Params, C0, ItemGoals, Xs, C1),
    atomic_list_concat(Xs, ', ', In),
    format(atom(ListText), '[~w]', [In]),
    cgs_cg_maybe_fresh_value(ItemGoals, ListText, C1, Goals, Val, C).
cgs_cg_expr(binary(Op, X, Y), Map, Env, Fields, Params, C0, Goals, Val, C) :- !,
    (   memberchk(Op, [and, or, eq, ne, lt, le, gt, ge])
    ->  cgs_cg_test(binary(Op, X, Y), Map, Env, Fields, Params, C0, Test, C1),
        cgs_cg_fresh(C1, C, Val),
        format(atom(G), '(~w -> ~w = true ; ~w = false)', [Test, Val, Val]),
        Goals = [G]
    ;   cgs_cg_expr_arith(Op, X, Y, Map, Env, Fields, Params, C0, Goals, Val, C)
    ).
cgs_cg_expr(unary(Op, X), Map, Env, Fields, Params, C0, Goals, Val, C) :- !,
    (   Op == not
    ->  cgs_cg_test(unary(not, X), Map, Env, Fields, Params, C0, Test, C1),
        cgs_cg_fresh(C1, C, Val),
        format(atom(G), '(~w -> ~w = true ; ~w = false)', [Test, Val, Val]),
        Goals = [G]
    ;   cgs_cg_expr_unary(Op, X, Map, Env, Fields, Params, C0, Goals, Val, C)
    ).
cgs_cg_expr(get(L, I), Map, Env, Fields, Params, C0, Goals, Val, C) :- !,
    cgs_cg_args_2(L, I, Map, Env, Fields, Params, C0, G1, V1, V2, C1),
    cgs_cg_fresh(C1, C, Val),
    call_goal(cslist_get__, [V1, V2, Val], CG),
    append(G1, [CG], Goals).
cgs_cg_expr(set(L, I, V), Map, Env, Fields, Params, C0, Goals, Val, C) :- !,
    cgs_cg_args_3(L, I, V, Map, Env, Fields, Params, C0, G1, A, B, D, C1),
    cgs_cg_fresh(C1, C, Val),
    call_goal(cslist_set__, [A, B, D, Val], CG),
    append(G1, [CG], Goals).
cgs_cg_expr(insert(L, I, V), Map, Env, Fields, Params, C0, Goals, Val, C) :- !,
    cgs_cg_args_3(L, I, V, Map, Env, Fields, Params, C0, G1, A, B, D, C1),
    cgs_cg_fresh(C1, C, Val),
    call_goal(cslist_insert__, [A, B, D, Val], CG),
    append(G1, [CG], Goals).
cgs_cg_expr(remove(L, I), Map, Env, Fields, Params, C0, Goals, Val, C) :- !,
    cgs_cg_args_2(L, I, Map, Env, Fields, Params, C0, G1, V1, V2, C1),
    cgs_cg_fresh(C1, C, Val),
    call_goal(cslist_remove__, [V1, V2, Val], CG),
    append(G1, [CG], Goals).
cgs_cg_expr(sublist(L, I, J), Map, Env, Fields, Params, C0, Goals, Val, C) :- !,
    cgs_cg_args_3(L, I, J, Map, Env, Fields, Params, C0, G1, A, B, D, C1),
    cgs_cg_fresh(C1, C, Val),
    call_goal(cslist_sublist__, [A, B, D, Val], CG),
    append(G1, [CG], Goals).
cgs_cg_expr(cond(Cond, X, Y), Map, Env, Fields, Params, C0, Goals, Val, C) :- !,
    cgs_cg_test(Cond, Map, Env, Fields, Params, C0, Test, C1),
    cgs_cg_expr(X, Map, Env, Fields, Params, C1, GX, VX, C2),
    cgs_cg_expr(Y, Map, Env, Fields, Params, C2, GY, VY, C3),
    cgs_cg_fresh(C3, C, Val),
    cgs_cg_goal_text(GX, GTX),
    cgs_cg_goal_text(GY, GTY),
    format(atom(G), '((~w) -> (~w, ~w = ~w) ; (~w, ~w = ~w))',
           [Test, GTX, Val, VX, GTY, Val, VY]),
    Goals = [G].

call_goal(Name, Args, G) :-
    atomic_list_concat(Args, ', ', AT),
    format(atom(G), '~w(~w)', [Name, AT]).

cgs_cg_expr_list([], _, _, _, _, C, [], [], C) :- !.
cgs_cg_expr_list([E|Es], Map, Env, Fields, Params, C0, Goals, [V|Vs], C) :-
    cgs_cg_expr(E, Map, Env, Fields, Params, C0, G0, V, C1),
    cgs_cg_expr_list(Es, Map, Env, Fields, Params, C1, G1, Vs, C),
    append(G0, G1, Goals).

cgs_cg_args_2(A, B, Map, Env, Fields, Params, C0, Goals, VA, VB, C) :-
    cgs_cg_expr(A, Map, Env, Fields, Params, C0, GA, VA, C1),
    cgs_cg_expr(B, Map, Env, Fields, Params, C1, GB, VB, C),
    append(GA, GB, Goals).

cgs_cg_args_3(A, B, D, Map, Env, Fields, Params, C0, Goals, VA, VB, VD, C) :-
    cgs_cg_expr(A, Map, Env, Fields, Params, C0, GA, VA, C1),
    cgs_cg_expr(B, Map, Env, Fields, Params, C1, GB, VB, C2),
    cgs_cg_expr(D, Map, Env, Fields, Params, C2, GD, VD, C),
    append(GA, GB, G12), append(G12, GD, Goals).

cgs_cg_maybe_fresh_value([], Value, C, [], Value, C) :- !.
cgs_cg_maybe_fresh_value(Goals0, Value0, C0, Goals, Val, C) :-
    cgs_cg_fresh(C0, C, Val),
    format(atom(G), '~w = ~w', [Val, Value0]),
    append(Goals0, [G], Goals).

cgs_cg_expr_arith(add, X, Y, Map, Env, Fields, Params, C0, Goals, Val, C) :- !,
    cgs_cg_args_2(X, Y, Map, Env, Fields, Params, C0, G1, VX, VY, C1),
    cgs_expr_type(binary(add, X, Y), Env, T),
    cgs_expr_type(X, Env, TX), cgs_expr_type(Y, Env, TY),
    cgs_cg_float_operand(VX, TX, T, VX1), cgs_cg_float_operand(VY, TY, T, VY1),
    cgs_cg_intfloat_term(add, VX1, VY1, T, Term),
    cgs_cg_fresh(C1, C, Val),
    format(atom(G), 'cs_eval__(~w, ~w)', [Val, Term]),
    append(G1, [G], Goals).
cgs_cg_expr_arith(sub, X, Y, Map, Env, Fields, Params, C0, Goals, Val, C) :- !,
    cgs_cg_args_2(X, Y, Map, Env, Fields, Params, C0, G1, VX, VY, C1),
    cgs_expr_type(binary(sub, X, Y), Env, T),
    cgs_expr_type(X, Env, TX), cgs_expr_type(Y, Env, TY),
    cgs_cg_float_operand(VX, TX, T, VX1), cgs_cg_float_operand(VY, TY, T, VY1),
    cgs_cg_intfloat_term(sub, VX1, VY1, T, Term),
    cgs_cg_fresh(C1, C, Val),
    format(atom(G), 'cs_eval__(~w, ~w)', [Val, Term]),
    append(G1, [G], Goals).
cgs_cg_expr_arith(mul, X, Y, Map, Env, Fields, Params, C0, Goals, Val, C) :- !,
    cgs_cg_args_2(X, Y, Map, Env, Fields, Params, C0, G1, VX, VY, C1),
    cgs_expr_type(binary(mul, X, Y), Env, T),
    cgs_expr_type(X, Env, TX), cgs_expr_type(Y, Env, TY),
    cgs_cg_float_operand(VX, TX, T, VX1), cgs_cg_float_operand(VY, TY, T, VY1),
    cgs_cg_intfloat_term(mul, VX1, VY1, T, Term),
    cgs_cg_fresh(C1, C, Val),
    format(atom(G), 'cs_eval__(~w, ~w)', [Val, Term]),
    append(G1, [G], Goals).
cgs_cg_expr_arith(div, X, Y, Map, Env, Fields, Params, C0, Goals, Val, C) :- !,
    cgs_cg_args_2(X, Y, Map, Env, Fields, Params, C0, G1, VX, VY, C1),
    cgs_cg_fresh(C1, C, Val),
    format(atom(G), '((~w =:= 0) -> throw(class_error(zero_division)) ; cs_eval__(~w, float(~w) / float(~w)))',
           [VY, Val, VX, VY]),
    append(G1, [G], Goals).
cgs_cg_expr_arith(quot, X, Y, Map, Env, Fields, Params, C0, Goals, Val, C) :- !,
    cgs_cg_args_2(X, Y, Map, Env, Fields, Params, C0, G1, VX, VY, C1),
    cgs_cg_fresh(C1, C, Val),
    format(atom(G), '((~w =:= 0) -> throw(class_error(zero_division)) ; cs_eval__(~w, (~w) // (~w)))',
           [VY, Val, VX, VY]),
    append(G1, [G], Goals).
cgs_cg_expr_arith(rem, X, Y, Map, Env, Fields, Params, C0, Goals, Val, C) :- !,
    cgs_cg_args_2(X, Y, Map, Env, Fields, Params, C0, G1, VX, VY, C1),
    cgs_cg_fresh(C1, C, Val),
    format(atom(G), '((~w =:= 0) -> throw(class_error(zero_division)) ; cs_eval__(~w, (~w) rem (~w)))',
           [VY, Val, VX, VY]),
    append(G1, [G], Goals).
cgs_cg_expr_arith(concat, X, Y, Map, Env, Fields, Params, C0, Goals, Val, C) :- !,
    cgs_cg_args_2(X, Y, Map, Env, Fields, Params, C0, G1, VX, VY, C1),
    cgs_expr_type(binary(concat, X, Y), Env, T),
    cgs_cg_fresh(C1, C, Val),
    (   T == string
    ->  format(atom(G), 'string_concat(~w, ~w, ~w)', [VX, VY, Val])
    ;   format(atom(G), 'cslist_concat__(~w, ~w, ~w)', [VX, VY, Val])
    ),
    append(G1, [G], Goals).

cgs_cg_intfloat_term(add, A, B, int, Term) :- format(atom(Term), '(~w) + (~w)', [A, B]).
cgs_cg_intfloat_term(add, A, B, float, Term) :- format(atom(Term), '(~w) + (~w)', [A, B]).
cgs_cg_intfloat_term(sub, A, B, int, Term) :- format(atom(Term), '(~w) - (~w)', [A, B]).
cgs_cg_intfloat_term(sub, A, B, float, Term) :- format(atom(Term), '(~w) - (~w)', [A, B]).
cgs_cg_intfloat_term(mul, A, B, int, Term) :- format(atom(Term), '(~w) * (~w)', [A, B]).
cgs_cg_intfloat_term(mul, A, B, float, Term) :- format(atom(Term), '(~w) * (~w)', [A, B]).

cgs_cg_float_operand(V, T, Want, Out) :-
    (   T == int, Want == float -> format(atom(Out), 'float(~w)', [V])
    ;   Out = V
    ).

cgs_cg_expr_unary(neg, X, Map, Env, Fields, Params, C0, Goals, Val, C) :- !,
    cgs_cg_expr(X, Map, Env, Fields, Params, C0, G1, VX, C1),
    cgs_cg_fresh(C1, C, Val),
    format(atom(G), 'cs_eval__(~w, - (~w))', [Val, VX]),
    append(G1, [G], Goals).
cgs_cg_expr_unary(abs, X, Map, Env, Fields, Params, C0, Goals, Val, C) :- !,
    cgs_cg_expr(X, Map, Env, Fields, Params, C0, G1, VX, C1),
    cgs_cg_fresh(C1, C, Val),
    format(atom(G), 'cs_eval__(~w, abs(~w))', [Val, VX]),
    append(G1, [G], Goals).
cgs_cg_expr_unary(float, X, Map, Env, Fields, Params, C0, Goals, Val, C) :- !,
    cgs_cg_expr(X, Map, Env, Fields, Params, C0, G1, VX, C1),
    cgs_expr_type(X, Env, TX),
    cgs_cg_fresh(C1, C, Val),
    (   TX == int -> format(atom(G), '~w is float(~w)', [Val, VX])
    ;   format(atom(G), '~w = ~w', [Val, VX])
    ),
    append(G1, [G], Goals).
cgs_cg_expr_unary(trunc, X, Map, Env, Fields, Params, C0, Goals, Val, C) :- !,
    cgs_cg_expr(X, Map, Env, Fields, Params, C0, G1, VX, C1),
    cgs_expr_type(X, Env, TX),
    cgs_cg_fresh(C1, C, Val),
    (   TX == int -> format(atom(G), '~w = ~w', [Val, VX])
    ;   format(atom(G), 'cs_eval__(~w, truncate(~w))', [Val, VX])
    ),
    append(G1, [G], Goals).
cgs_cg_expr_unary(len, X, Map, Env, Fields, Params, C0, Goals, Val, C) :- !,
    cgs_cg_expr(X, Map, Env, Fields, Params, C0, G1, VX, C1),
    cgs_expr_type(X, Env, TX),
    cgs_cg_fresh(C1, C, Val),
    (   TX == string -> format(atom(G), 'string_length(~w, ~w)', [VX, Val])
    ;   format(atom(G), 'length(~w, ~w)', [VX, Val])
    ),
    append(G1, [G], Goals).

%% ---- Cocolog boolean tests --------------------------------------------

cgs_cg_wrap(G, P) :- format(atom(P), '(~w)', [G]).

cgs_cg_goal_text([], true) :- !.
cgs_cg_goal_text([G], Text) :- !, Text = G.
cgs_cg_goal_text(Goals, Text) :-
    maplist(cgs_cg_raw_goal, Goals, Rs),
    atomic_list_concat(Rs, ', ', Body),
    format(atom(Text), '(~w)', [Body]).

cgs_cg_raw_goal(G, S) :- cgs_atom(G, S).

cgs_cg_test(bool(true), _, _, _, _, C, true, C) :- !.
cgs_cg_test(bool(false), _, _, _, _, C, fail, C) :- !.
cgs_cg_test(var(Name), Map, _, _, _, C, G, C) :- !,
    cgs_cg_map_get(Name, Map, V),
    format(atom(G), '(~w == true)', [V]).
cgs_cg_test(binary(and, A, B), Map, Env, Fields, Params, C0, G, C) :- !,
    cgs_cg_test(A, Map, Env, Fields, Params, C0, GA, C1),
    cgs_cg_test(B, Map, Env, Fields, Params, C1, GB, C),
    format(atom(G), '((~w), (~w))', [GA, GB]).
cgs_cg_test(binary(or, A, B), Map, Env, Fields, Params, C0, G, C) :- !,
    cgs_cg_test(A, Map, Env, Fields, Params, C0, GA, C1),
    cgs_cg_test(B, Map, Env, Fields, Params, C1, GB, C),
    format(atom(G), '((~w) -> true ; (~w))', [GA, GB]).    % an or that holds is not asked again
cgs_cg_test(unary(not, A), Map, Env, Fields, Params, C0, G, C) :- !,
    cgs_cg_test(A, Map, Env, Fields, Params, C0, GA, C),
    format(atom(G), '\\+ (~w)', [GA]).
cgs_cg_test(binary(Op, A, B), Map, Env, Fields, Params, C0, G, C) :-
    memberchk(Op, [eq, ne, lt, le, gt, ge]), !,
    cgs_cg_args_2(A, B, Map, Env, Fields, Params, C0, Goals, VA, VB, C1),
    cgs_expr_type(A, Env, TA),
    cgs_expr_type(B, Env, TB),
    cgs_cg_compare_goal(Op, VA, TA, VB, TB, Test),
    append(Goals, [Test], All),
    cgs_cg_goal_text(All, G),
    C = C1.

cgs_cg_compare_goal(Op, A, TA, B, TB, Test) :-
    (   pls_list_type(TA), pls_list_type(TB)
    ->  ( Op == eq -> call_goal(cslist_eq__, [A, B], G1)
        ; Op == ne -> call_goal(cslist_eq__, [A, B], E), format(atom(G1), '\\+ ~w', [E])
        ; format(atom(G1), 'fail', [])
        ),
        Test = G1
    ;   TA == string, TB == string
    ->  cgs_cg_string_op(Op, A, B, Test)
    ;   TA == bool, TB == bool
    ->  ( Op == eq -> format(atom(Test), '(~w == ~w)', [A, B])
        ; Op == ne -> format(atom(Test), '(~w \\== ~w)', [A, B])
        ; format(atom(Test), 'fail', [])
        )
    ;   memberchk(TA, [int, float]), memberchk(TB, [int, float])
    ->  cgs_cg_num_compare(Op, A, TA, B, TB, Test)
    ;   format(atom(Test), 'fail', [])
    ).

cgs_cg_string_op(eq, A, B, T) :- !, format(atom(T), '(~w == ~w)', [A, B]).
cgs_cg_string_op(ne, A, B, T) :- !, format(atom(T), '(~w \\== ~w)', [A, B]).
cgs_cg_string_op(lt, A, B, T) :- !, format(atom(T), '(~w @< ~w)', [A, B]).
cgs_cg_string_op(le, A, B, T) :- !, format(atom(T), '(~w @=< ~w)', [A, B]).
cgs_cg_string_op(gt, A, B, T) :- !, format(atom(T), '(~w @> ~w)', [A, B]).
cgs_cg_string_op(ge, A, B, T) :- !, format(atom(T), '(~w @>= ~w)', [A, B]).

cgs_cg_num_compare(eq, A, TA, B, TB, T) :- !,
    cgs_cg_num_cast(A, TA, B, TB, A1, B1),
    format(atom(T), '(~w =:= ~w)', [A1, B1]).
cgs_cg_num_compare(ne, A, TA, B, TB, T) :- !,
    cgs_cg_num_cast(A, TA, B, TB, A1, B1),
    format(atom(T), '(~w =\\= ~w)', [A1, B1]).
cgs_cg_num_compare(lt, A, TA, B, TB, T) :- !,
    cgs_cg_num_cast(A, TA, B, TB, A1, B1),
    format(atom(T), '(~w < ~w)', [A1, B1]).
cgs_cg_num_compare(le, A, TA, B, TB, T) :- !,
    cgs_cg_num_cast(A, TA, B, TB, A1, B1),
    format(atom(T), '(~w =< ~w)', [A1, B1]).
cgs_cg_num_compare(gt, A, TA, B, TB, T) :- !,
    cgs_cg_num_cast(A, TA, B, TB, A1, B1),
    format(atom(T), '(~w > ~w)', [A1, B1]).
cgs_cg_num_compare(ge, A, TA, B, TB, T) :- !,
    cgs_cg_num_cast(A, TA, B, TB, A1, B1),
    format(atom(T), '(~w >= ~w)', [A1, B1]).

cgs_cg_num_cast(A, TA, B, TB, A1, B1) :-
    (   (TA == float ; TB == float)
    ->  ( TA == int -> format(atom(A1), 'float(~w)', [A]) ; A1 = A ),
        ( TB == int -> format(atom(B1), 'float(~w)', [B]) ; B1 = B )
    ;   A1 = A, B1 = B
    ).

%% ---- Cocolog statements ------------------------------------------------

cgs_cg_commit_goal(Compound, Fields, Map, Goal) :-
    findall(V, (member(field(F, _, _), Fields),
                cgs_cg_map_get(F, Map, V)), Vars),
    atomic_list_concat(Vars, ', ', AT),
    format(atom(Goal), 'ObjOut = ~w(~w)', [Compound, AT]).

cgs_cg_stmts([], _, _, Map, Env, C, [], Map, Env, C, false) :- !.
cgs_cg_stmts([S|Ss], Ctx, Result, Map0, Env0, C0, Goals, Map, Env, C, Term) :-
    cgs_cg_stmt(S, Ctx, Result, Map0, Env0, C0, GS, Map1, Env1, C1, TermS),
    (   TermS == true
    ->  Goals = GS, Map = Map1, Env = Env1, C = C1, Term = true
    ;   cgs_cg_stmts(Ss, Ctx, Result, Map1, Env1, C1, GR, Map, Env, C, TermR),
        append(GS, GR, Goals), Term = TermR
    ).

cgs_cg_stmt(let(V, Expr, T), cg_ctx(Fields, Params, _, _), _Result, Map0, Env0, C0, Goals, Map, Env, C, false) :- !,
    cgs_cg_expr(Expr, Map0, Env0, Fields, Params, C0, GE, Val, C1),
    cgs_cg_var_name(V, Fields, Params, Base),
    cgs_cg_alloc_var(Base, C1, Var, C),
    format(atom(G), '~w = ~w', [Var, Val]),
    append(GE, [G], Goals),
    cgs_cg_map_put(V, Var, Map0, Map),
    cgs_env_add_if_new(V, T, Env0, Env).

cgs_cg_stmt(set(F, Expr), cg_ctx(Fields, Params, _, _), _Result, Map0, Env, C0, Goals, Map, Env, C, false) :- !,
    cgs_cg_expr(Expr, Map0, Env, Fields, Params, C0, GE, Val, C1),
    cgs_cg_var_name(F, Fields, Params, Base),
    cgs_cg_alloc_var(Base, C1, Var, C),
    format(atom(G), '~w = ~w', [Var, Val]),
    append(GE, [G], Goals),
    cgs_cg_map_put(F, Var, Map0, Map).

cgs_cg_stmt(return(Expr), cg_ctx(Fields, Params, Compound, _), Result, Map0, Env, C0, Goals, Map, Env, C, true) :- !,
    cgs_cg_expr(Expr, Map0, Env, Fields, Params, C0, GE, Val, C),
    cgs_cg_commit_goal(Compound, Fields, Map0, Commit),
    (   Result == none
    ->  append(GE, [Commit], Goals)
    ;   format(atom(ResG), 'Res = ~w', [Val]),
        append(GE, [Commit, ResG], Goals)
    ),
    Map = Map0.

cgs_cg_stmt(return_none, cg_ctx(Fields, _, Compound, _), _Result, Map, Env, C, [Commit], Map, Env, C, true) :- !,
    cgs_cg_commit_goal(Compound, Fields, Map, Commit).

cgs_cg_stmt(raise(Kind), _, _, Map, Env, C, [G], Map, Env, C, true) :- !,
    format(atom(G), 'throw(class_error(~w))', [Kind]).

cgs_cg_stmt(if(Cond, Then, Else), cg_ctx(Fields, Params, Compound, _), Result, Map0, Env0, C0, [G], MapOut, EnvOut, C, Term) :- !,
    cgs_cg_test(Cond, Map0, Env0, Fields, Params, C0, CondGoal, C1),
    cgs_env_after([if(Cond, Then, Else)], Env0, EnvOut),
    cgs_cg_post_plan(Fields, Env0, EnvOut, Map0, C1, PostMap, PostUnifyNames, C2),
    cgs_cg_stmts(Then, cg_ctx(Fields, Params, Compound, dummy), Result, Map0, Env0, C2, GT, MapT, _ET, C3, TermT),
    cgs_cg_stmts(Else, cg_ctx(Fields, Params, Compound, dummy), Result, Map0, Env0, C3, GE, MapE, _EE, C4, TermE),
    cgs_cg_unify_branch(PostUnifyNames, PostMap, MapT, UT),
    cgs_cg_unify_branch(PostUnifyNames, PostMap, MapE, UE),
    append(GT, UT, GTA), append(GE, UE, GEA),
    cgs_cg_goal_text(GTA, TS), cgs_cg_goal_text(GEA, ES),
    format(atom(G), '((~w) -> (~w) ; (~w))', [CondGoal, TS, ES]),
    MapOut = PostMap, C = C4,
    (   TermT == true, TermE == true -> Term = true ; Term = false ).

cgs_cg_alloc_var(Base, C0, Var, C) :-
    C is C0 + 1,
    format(atom(Var), '~w__~d', [Base, C]).

cgs_cg_post_plan(Fields, Env0, EnvAfter, Map0, C0, MapPost, UnifyNames, C) :-
    findall(FN, member(field(FN, _, _), Fields), FieldNames),
    findall(V, (member(V-_, EnvAfter), \+ memberchk(V-_, Env0),
                \+ memberchk(field(V, _, _), Fields)), NewLocals),
    append(FieldNames, NewLocals, UnifyNames),
    cgs_cg_post_alloc(UnifyNames, Fields, C0, Posts, C),
    cgs_cg_post_map(EnvAfter, Fields, Map0, Posts, MapPost).

cgs_cg_post_alloc([], _, C, [], C) :- !.
cgs_cg_post_alloc([Name|Ns], Fields, C0, [Name-Var|Rest], C) :-
    (   memberchk(field(Name, _, _), Fields)
    ->  cgs_cg_var_name(Name, Fields, [], Base)
    ;   cgs_cg_var_name(Name, [], [], Base)
    ),
    C1 is C0 + 1,
    format(atom(Var), '~w__~d', [Base, C1]),
    cgs_cg_post_alloc(Ns, Fields, C1, Rest, C).

cgs_cg_post_map([], _, _, _, []) :- !.
cgs_cg_post_map([Name-_|Ns], Fields, Map0, Posts, [Name-Var|Rest]) :-
    (   memberchk(Name-Var, Posts) -> true
    ;   cgs_cg_map_get(Name, Map0, Var)
    ),
    cgs_cg_post_map(Ns, Fields, Map0, Posts, Rest).

cgs_cg_unify_branch([], _, _, []) :- !.
cgs_cg_unify_branch([Name|Ns], PostMap, BranchMap, [G|Gs]) :-
    cgs_cg_map_get(Name, PostMap, PostVar),
    (   cgs_cg_map_get(Name, BranchMap, BV) -> true ; BV = PostVar ),
    format(atom(G), '~w = ~w', [PostVar, BV]),
    cgs_cg_unify_branch(Ns, PostMap, BranchMap, Gs).

%% ---- Cocolog classes ---------------------------------------------------

cgs_write_cocolog(Classes, Text) :-
    cgs_cg_helpers(HLines),
    findall(CLs, (member(C, Classes), cgs_cg_class(C, CLs)), Cs),
    flatten_lines(Cs, ClassLines),
    append([':- set_prolog_flag(double_quotes, string).', ''|HLines], ClassLines, All0),
    cgs_join_lines(All0, Text).

cgs_cg_class(class(Name, Fields, Methods), Lines) :-
    downcase_atom(Name, Low),
    format(atom(Compound), 'cs_~w', [Low]),
    findall(V, (member(field(_, T, D), Fields),
                cgs_cg_literal(T, D, V)), Defaults),
    atomic_list_concat(Defaults, ', ', DText),
    format(atom(NewClause), '~w_new(~w(~w)).', [Low, Compound, DText]),
    findall(ML, (member(M, Methods), cgs_cg_method(Name, Low, Compound, Fields, M, ML)), MLs),
    flatten_lines(MLs, MethLines),
    append([NewClause, ""], MethLines, Lines).

cgs_cg_method(_Name, Low, Compound, Fields, method(MName, Params, Result, Requires, Body), Lines) :-
    cgs_cg_initial_map(Fields, Params, Map0),
    findall(FN-FT, member(field(FN, FT, _), Fields), FieldEnv),
    findall(PN-PT, member(param(PN, PT), Params), ParamEnv),
    append(FieldEnv, ParamEnv, BaseEnv),
    findall(FV, (member(field(FN, _, _), Fields), cgs_cg_map_get(FN, Map0, FV)), FieldVars),
    findall(PV, (member(param(PN, _), Params), cgs_cg_map_get(PN, Map0, PV)), ParamVars),
    atomic_list_concat(FieldVars, ', ', FieldVarsText),
    format(atom(StatePat), '~w(~w)', [Compound, FieldVarsText]),
    append([StatePat|ParamVars], ['ObjOut'], Args0),
    (   Result == none
    ->  HeadArgs = Args0
    ;   append(Args0, ['Res'], HeadArgs)
    ),
    atomic_list_concat(HeadArgs, ', ', ArgsText),
    format(atom(Head), '~w_~w(~w) :-', [Low, MName, ArgsText]),
    Ctx = cg_ctx(Fields, Params, Compound, dummy),
    cgs_cg_requires(Requires, Ctx, BaseEnv, Map0, 1, ReqGoals, C1),
    cgs_cg_stmts(Body, Ctx, Result, Map0, BaseEnv, C1, BodyGoals, MapOut, _EnvOut, _C2, Term),
    (   Result == none, Term == false
    ->  cgs_cg_commit_goal(Compound, Fields, MapOut, Tail),
        append(BodyGoals, [Tail], BodyGoals1)
    ;   BodyGoals1 = BodyGoals
    ),
    append(ReqGoals, BodyGoals1, AllGoals),
    cgs_cg_goal_text(AllGoals, BodyText),
    cgs_cg_clause_text(Head, BodyText, Clause),
    Lines = [Clause, ""].

cgs_cg_clause_text(Head, true, Text) :- !,
    format(atom(Text), '~w true.', [Head]).
cgs_cg_clause_text(Head, Body, Text) :-
    format(atom(Text), '~w~n    ~w.', [Head, Body]).

cgs_cg_requires([], _, _, _, C, [], C) :- !.
cgs_cg_requires([require(Cond, Kind)|Rs], Ctx, Env, Map, C0, [G|Gs], C) :-
    Ctx = cg_ctx(Fields, Params, _, _),
    cgs_cg_test(Cond, Map, Env, Fields, Params, C0, Test, C1),
    format(atom(G), '((~w) -> true ; throw(class_error(~w)))', [Test, Kind]),
    cgs_cg_requires(Rs, Ctx, Env, Map, C1, Gs, C).

%% ---- features and limits (documented in reports) ----------------------

cgs_features([
    multiple_classes, fields_int_float_bool_string_list_int,
    constructor_defaults, methods_with_params_and_results,
    requires_raises, let_set_return_raise_if,
    formula_arithmetic_comparisons_boolean,
    string_concat_len, list_int_literals_ops,
    transactional_errors, python_c_cocolog_backends
]).

cgs_limits([
    no_loops, no_recursion_or_method_calls,
    no_nested_objects_or_classes_as_fields, no_inheritance,
    no_user_defined_helper_functions, no_parameter_mutation,
    no_constructor_parameters,
    list_type_restricted_to_list_int,
    c_lists_fixed_capacity_256, c_string_arena_1MiB,
    formula_subset_no_slicing_code_char_str_parse,
    return_only_at_method_end,
    supplied_sheet_or_single_model_prompt
]).

%% ---- case/scenario parsing --------------------------------------------

cgs_find_class(Classes, CName, Class) :-
    member(Class, Classes), Class = class(CName, _, _), !.

cgs_find_method(Class, MName, Method) :-
    Class = class(_, _, Methods),
    member(Method, Methods), Method = method(MName, _, _, _, _), !.

cgs_parse_cases(Json, Classes, Scenarios, Cases, Errors) :-
    cgs_errors_reset,
    (   Json = json(Pairs), cgs_json_rf(json(Pairs), scenarios, invalid, Ss0),
        is_list(Ss0), Ss0 \== []
    ->  cgs_only_keys(Pairs, [scenarios], 'the cases file', []),
        length(Ss0, NS),
        cgs_parse_scenarios(Ss0, Classes, 1, NS, 1, Scenarios, Cases, _IdOut)
    ;   cgs_error('the cases file needs "scenarios", a non-empty list of scenario objects', []),
        Scenarios = [], Cases = []
    ),
    cgs_errors(Errors).

cgs_parse_scenarios([], _, _, _, Id, [], [], Id) :- !.
cgs_parse_scenarios([S0|Ss], Classes, SIdx, NS, Id0, [Scen|Scens], Cases, IdOut) :-
    SIdx =< NS,
    cgs_parse_scenario(S0, Classes, SIdx, Id0, Scen, Cases0, Id1),
    SIdx1 is SIdx + 1,
    cgs_parse_scenarios(Ss, Classes, SIdx1, NS, Id1, Scens, Cases1, IdOut),
    append(Cases0, Cases1, Cases).

cgs_parse_scenario(S0, Classes, SIdx, Id0, scen(SName, CName, Steps), Cases, IdOut) :-
    cgs_json_rf_obj(S0, Pairs),
    (   is_list(Pairs) -> true
    ;   cgs_error('scenario ~d must be a JSON object', [SIdx]), Pairs = []
    ),
    cgs_only_keys(Pairs, [name, class, steps], 'scenario ~d', [SIdx]),
    cgs_json_rf(json(Pairs), name, '', SN0),
    ( SN0 == '' -> atom_number(SName, SIdx) ; cgs_atom(SN0, SName) ),      % one with no name is said by its place
    cgs_json_rf(json(Pairs), class, '', CN0),
    cgs_atom(CN0, CName),
    cgs_json_rf(json(Pairs), steps, [], Steps0),
    (   \+ cgs_find_class(Classes, CName, _)
    ->  ( S0 = json(_) -> cgs_error('scenario ~w: no class named ~q in the sheet', [SName, CN0]) ; true ),
        Steps = [], Cases = [], IdOut = Id0
    ;   is_list(Steps0), Steps0 \== []
    ->  cgs_find_class(Classes, CName, Class),
        cgs_parse_steps(Steps0, Class, CName, SName, SIdx, 1, Id0, Steps, Cases, IdOut)
    ;   cgs_error('scenario ~w: steps must be a non-empty list', [SName]),
        Steps = [], Cases = [], IdOut = Id0
    ).

cgs_parse_steps([], _, _, _, _, _, Id, [], [], Id) :- !.
cgs_parse_steps([St0|Sts], Class, CName, SName, SIdx, StepIdx, Id0, [Step|Steps], [Case|Cases], IdOut) :-
    cgs_parse_step(St0, Class, CName, SName, SIdx, StepIdx, Id0, Step, Case, Id1),
    StepIdx1 is StepIdx + 1,
    cgs_parse_steps(Sts, Class, CName, SName, SIdx, StepIdx1, Id1, Steps, Cases, IdOut).

cgs_parse_step(St0, Class, CName, SName, _SIdx, StepIdx, Id, step(Id, MName, TypedArgs, Result, Expected), Case, IdOut) :-
    IdOut is Id + 1,
    cgs_json_rf_obj(St0, Pairs),
    (   is_list(Pairs) -> true
    ;   cgs_error('scenario ~w step ~d must be a JSON object', [SName, StepIdx]), Pairs = []
    ),
    cgs_only_keys(Pairs, [method, args, expect], 'scenario ~w step ~d', [SName, StepIdx]),
    cgs_json_rf(json(Pairs), method, '', MN0),
    cgs_atom(MN0, MName),
    (   cgs_find_method(Class, MName, method(MName, Params, Result, _, _))
    ->  cgs_parse_call(Pairs, Params, Result, SName, StepIdx, TypedArgs, Expected)
    ;   ( St0 = json(_) -> cgs_error('scenario ~w step ~d: class ~w has no method ~q', [SName, StepIdx, CName, MN0]) ; true ),
        TypedArgs = [], Result = none, Expected = value(none)
    ),
    Case = case(Id, SName, CName, MName, Expected).

cgs_parse_call(Pairs, Params, Result, SName, StepIdx, TypedArgs, Expected) :-
    findall(PN-PT, member(param(PN, PT), Params), ParamEnv),
    cgs_json_rf(json(Pairs), args, [], Args0),
    length(Params, NParams),
    (   is_list(Args0), length(Args0, NParams)
    ->  maplist(cgs_case_arg(SName, StepIdx), ParamEnv, Args0, TypedArgs)
    ;   cgs_error('scenario ~w step ~d: args must be a list of ~w values', [SName, StepIdx, NParams]),
        TypedArgs = []
    ),
    cgs_json_rf(json(Pairs), expect, '$missing', E0),
    (   E0 \== '$missing', cgs_case_expect(Result, E0, Expected)
    ->  true
    ;   ( Result == none -> Want = '{"none": true}' ; format(atom(Want), '{"value": V} with V of type ~w', [Result]) ),
        cgs_error('scenario ~w step ~d: expect must be ~w, or {"raise": "kind"}, with no other key', [SName, StepIdx, Want]),
        Expected = value(none)
    ).

cgs_case_arg(SName, StepIdx, PN-PT, V0, arg(PT, V)) :-
    (   cgs_json_value_for_type(PT, V0, V)
    ->  true
    ;   cgs_error('scenario ~w step ~d argument ~w: ~q is not of type ~w', [SName, StepIdx, PN, V0, PT]),
        V = 0
    ).

%% What a call must give: a value of the result's type, or the kind that it
%% raises. A method with result none can refuse too.
cgs_case_expect(none, json([none-B]), value(none)) :-
    cgs_bool_norm(B, true), !.
cgs_case_expect(Result, json([value-V0]), value(V)) :-
    cgs_json_value_for_type(Result, V0, V), !.
cgs_case_expect(_, json([raise-K0]), raised(Kind)) :-
    cgs_atom(K0, Kind), cgs_ident_ok(Kind).

%% ---- what the C target cannot hold --------------------------------------

%% A C list has room for 256 elements. A longer default or argument cannot
%% be written for C: a fault where C is a target, and none where it is not.
cgs_c_default_faults(Targets, Classes, Faults) :-
    findall(Where-D, ( member(class(C, Fields, _), Classes),
                       member(field(F, list(int), D), Fields),
                       format(atom(Where), 'class ~w field ~w: the default', [C, F]) ), Lists),
    cgs_c_list_faults(Targets, Lists, Faults).

cgs_c_arg_faults(Targets, Scenarios, Faults) :-
    findall(Where-V, ( member(scen(S, _, Steps), Scenarios),
                       nth1(I, Steps, step(_, _, Args, _, _)),
                       member(arg(list(int), V), Args),
                       format(atom(Where), 'scenario ~w step ~d: an argument', [S, I]) ), Lists),
    cgs_c_list_faults(Targets, Lists, Faults).

cgs_c_list_faults(Targets, Lists, Faults) :-
    findall(M, ( memberchk(c, Targets), member(Where-L, Lists), is_list(L), length(L, N), N > 256,
                 format(atom(M), '~w has ~d elements, and a C list holds 256', [Where, N]) ), Faults).

%% ---- Python test driver ------------------------------------------------

cgs_py_driver(Scenarios, Text) :-
    cgs_py_driver_prelude(Pre),
    findall(FL, (member(Scen, Scenarios), cgs_py_driver_scen(Scen, FL)), SFLs),
    flatten_lines(SFLs, ScenLines),
    findall(Call, (member(scen(S, _, _), Scenarios),
                   cgs_py_safe_name(S, SN),
                   format(atom(Call), '    _scenario_~w()', [SN])), Calls0),
    ( Calls0 == [] -> Calls = ['    pass'] ; Calls = Calls0 ),
    append(Pre, [""], L1),
    append(L1, ScenLines, L2),
    append(L2, ["", 'if __name__ == "__main__":'], L3),
    append(L3, Calls, L0),
    append(L0, [""], All),
    cgs_join_lines(All, Text).

cgs_py_safe_name(S, A) :-
    ( atom(S) -> atom_codes(S, Cs) ; string_codes(S, Cs) ),
    exclude(cgs_non_alnum, Cs, Cs1),
    atom_codes(A, Cs1).

%% The scenarios' names as the drivers write them: the place, then the name's
%% letters and digits, so no two are one.
cgs_numbered([], _, []).
cgs_numbered([scen(S, C, St)|Ss], I, [scen(N, C, St)|Ns]) :-
    cgs_py_safe_name(S, A), format(atom(N), '~dn~w', [I, A]),
    I1 is I + 1, cgs_numbered(Ss, I1, Ns).

cgs_non_alnum(C) :- \+ ( C >= 0'a, C =< 0'z ; C >= 0'A, C =< 0'Z ; C >= 0'0, C =< 0'9 ).

cgs_py_driver_prelude(Pre) :-
    Pre = [
'import importlib.util',
'import os',
'',
'_here = os.path.dirname(os.path.abspath(__file__))',
'_spec = importlib.util.spec_from_file_location("solution", os.path.join(_here, "solution.py"))',
'_m = importlib.util.module_from_spec(_spec)',
'_spec.loader.exec_module(_m)',
'',
'def _q(s):',
'    out = chr(34)',
'    for ch in s:',
'        o = ord(ch)',
'        if ch == chr(92): out += chr(92) + chr(92)',
'        elif ch == chr(34): out += chr(92) + chr(34)',
'        elif ch == chr(10): out += chr(92) + chr(110)',
'        elif ch == chr(9): out += chr(92) + chr(116)',
'        elif ch == chr(13): out += chr(92) + chr(114)',
'        elif 32 <= o <= 126: out += ch',
'        else: out += chr(92) + "x" + format(o, "x") + chr(92)',
'    return out + chr(34)',
'',
'def _fmt(v):',
'    if isinstance(v, bool): return "true" if v else "false"',
'    if isinstance(v, str): return _q(v)',
'    if isinstance(v, float):',
'        s = repr(v)',
'        if "e" in s:',
'            m, e = s.split("e")',
'            if "." not in m: m += ".0"',
'            s = m + "e" + e',
'        return s',
'    if isinstance(v, list): return "[" + ",".join(_fmt(x) for x in v) + "]"',
'    return str(v)',
''
    ].

cgs_py_driver_scen(scen(SName, CName, Steps), Lines) :-
    cgs_py_safe_name(SName, SN),
    format(atom(FunHead), 'def _scenario_~w():', [SN]),
    format(atom(NewLine), '    obj = _m.~w()', [CName]),
    findall(SL, (member(step(Id, MName, TypedArgs, Result, _), Steps),
                 cgs_py_driver_step(Id, MName, TypedArgs, Result, SL)), SLs),
    flatten_lines(SLs, StepLines),
    append([FunHead, NewLine|StepLines], [""], Lines).

cgs_py_driver_step(Id, MName, TypedArgs, Result, Lines) :-
    maplist(cgs_arg_py, TypedArgs, ArgAts),
    atomic_list_concat(ArgAts, ', ', ArgText),
    format(atom(Call), 'obj.~w(~w)', [MName, ArgText]),
    (   Result == none
    ->  format(atom(Success), '        print("case(~w, value(none))")', [Id]),
        format(atom(CallLine0), '        ~w', [Call])
    ;   format(atom(CallLine0), '        r = ~w', [Call]),
        format(atom(Success), '        print("case(~w, value(" + _fmt(r) + "))")', [Id])
    ),
    format(atom(ErrLine), '        print("case(~w, raised(" + e.kind + "))")', [Id]),
    Lines = [
"    try:",
        CallLine0,
        Success,
"    except _m.ProgramError as e:",
        ErrLine
    ].

cgs_arg_py(arg(Type, Value), Atom) :- cgs_py_default(Type, Value, Atom).

%% ---- C test driver -----------------------------------------------------

cgs_c_driver(Scenarios, Text) :-
    findall(RT, (member(scen(_, _, Steps), Scenarios),
                 member(step(_, _, _, RT, _), Steps)), RTs),
    cgs_c_driver_helpers(RTs, Helpers),
    findall(FL, (member(Scen, Scenarios), cgs_c_driver_scen(Scen, FL)), SFLs),
    flatten_lines(SFLs, ScenLines),
    findall(Call, (member(scen(S, _, _), Scenarios),
                   cgs_py_safe_name(S, SN),
                   format(atom(Call), '    scenario_~w();', [SN])), Calls),
    Pre = [
'#include <stdio.h>',
'#include <string.h>',
'#include <stdint.h>',
'#include <stdbool.h>',
'',
'#include "solution.c"',
''
    ],
    append(Pre, Helpers, LPre),
    append(LPre, [""], LPre1),
    append(LPre1, ScenLines, L0),
    append(L0, ['int main(void) {'], L1),
    append(L1, Calls, L2),
    append(L2, ['    return 0;', '}'], All),
    cgs_join_lines(All, Text).

cgs_c_driver_helpers(RTs0, Helpers) :-
    sort(RTs0, RTs),
    findall(L, (member(T, RTs), cgs_c_driver_helper(T, L)), HLs),
    flatten_lines(HLs, H0),
    append(H0, [""], Helpers).

cgs_c_driver_helper(float, Lines) :- !,
    Lines = [
'static void cs_drv_double(double x) {',
'    char buf[64];',
'    snprintf(buf, sizeof(buf), "%.17g", x);',
'    if (!strchr(buf, 46) && !strchr(buf, 101) && !strchr(buf, 69)) strcat(buf, ".0");',
'    fputs(buf, stdout);',
'}'
    ].
cgs_c_driver_helper(string, Lines) :- !,
    Lines = [
'static void cs_drv_quote(const char *s) {',
'    fputc(34, stdout);',
'    for (; *s; s++) {',
'        unsigned char c = (unsigned char)*s;',
'        if (c == 34 || c == 92) { fputc(92, stdout); fputc(c, stdout); }',
'        else if (c == 10) { fputc(92, stdout); fputc(110, stdout); }',
'        else if (c == 9) { fputc(92, stdout); fputc(116, stdout); }',
'        else if (c == 13) { fputc(92, stdout); fputc(114, stdout); }',
'        else if (c < 32 || c == 127) { fputc(92, stdout); fputc(120, stdout); printf("%02X", (unsigned)c); fputc(92, stdout); }',
'        else fputc(c, stdout);',
'    }',
'    fputc(34, stdout);',
'}'
    ].
cgs_c_driver_helper(list(int), Lines) :- !,
    Lines = [
'static void cs_drv_list(CG_List l) {',
'    fputc(91, stdout);',
'    for (int64_t i = 0; i < l.len; i++) {',
'        if (i) fputc(44, stdout);',
'        printf("%lld", (long long)l.a[i]);',
'    }',
'    fputc(93, stdout);',
'}'
    ].
cgs_c_driver_helper(_, []).

cgs_c_driver_scen(scen(SName, CName, Steps), Lines) :-
    cgs_py_safe_name(SName, SN),
    format(atom(FunSig), 'static void scenario_~w(void) {', [SN]),
    format(atom(ObjLine), '    ~w obj = ~w_new();', [CName, CName]),
    findall(SL, (member(step(Id, MName, TypedArgs, Result, _), Steps),
                 cgs_c_driver_step(Id, CName, MName, TypedArgs, Result, SL)), SLs),
    flatten_lines(SLs, StepLines),
    append([FunSig, ObjLine|StepLines], ['}', ''], Lines).

cgs_c_driver_step(Id, CName, MName, TypedArgs, Result, Lines) :-
    maplist(cgs_arg_c, TypedArgs, ArgAts),
    (   Result == none
    ->  append(['&obj'|ArgAts], ['&err'], CallArgs),
        Decl = []
    ;   cgs_c_out_decl(Result, DeclLine),
        Decl = [DeclLine],
        append(['&obj'|ArgAts], ['&out', '&err'], CallArgs)
    ),
    atomic_list_concat(CallArgs, ', ', CallArgsText),
    format(atom(CallLine), '        int ok = ~w_~w(~w);', [CName, MName, CallArgsText]),
    cgs_c_driver_print_ok(Id, Result, PrintLines),
    format(atom(ErrPrint), '            printf("case(~w, raised(%s))", err); fputc(10, stdout);', [Id]),
    append(['    {'], Decl, L1),
    append(L1, ['        const char *err;', CallLine, '        if (ok) {'], L2),
    append(L2, PrintLines, L3),
    append(L3, ['        } else {', ErrPrint, '        }', '    }'], Lines).

cgs_c_out_decl(int, '        int64_t out;').
cgs_c_out_decl(float, '        double out;').
cgs_c_out_decl(bool, '        bool out;').
cgs_c_out_decl(string, '        const char *out;').
cgs_c_out_decl(list(int), '        CG_List out;').

cgs_c_driver_print_ok(Id, none, Lines) :- !,
    format(atom(L), '            printf("case(~w, value(none))"); fputc(10, stdout);', [Id]),
    Lines = [L].
cgs_c_driver_print_ok(Id, int, Lines) :- !,
    format(atom(L), '            printf("case(~w, value(%lld))", (long long)out); fputc(10, stdout);', [Id]),
    Lines = [L].
cgs_c_driver_print_ok(Id, bool, Lines) :- !,
    format(atom(L), '            printf("case(~w, value(%s))", out ? "true" : "false"); fputc(10, stdout);', [Id]),
    Lines = [L].
cgs_c_driver_print_ok(Id, float, Lines) :- !,
    format(atom(P1), '            printf("case(~w, value(");', [Id]),
    Lines = [P1, '            cs_drv_double(out);', '            printf("))"); fputc(10, stdout);'].
cgs_c_driver_print_ok(Id, string, Lines) :- !,
    format(atom(P1), '            printf("case(~w, value(");', [Id]),
    Lines = [P1, '            cs_drv_quote(out);', '            printf("))"); fputc(10, stdout);'].
cgs_c_driver_print_ok(Id, list(int), Lines) :- !,
    format(atom(P1), '            printf("case(~w, value(");', [Id]),
    Lines = [P1, '            cs_drv_list(out);', '            printf("))"); fputc(10, stdout);'].

cgs_arg_c(arg(Type, Value), Atom) :- cgs_c_literal(Type, Value, Atom).

%% ---- Cocolog test driver ----------------------------------------------

cgs_cg_driver(Scenarios, Text) :-
    cgs_cg_driver_print_helpers(Helpers),
    findall(FL, (member(Scen, Scenarios), cgs_cg_driver_scen(Scen, FL)), SFLs),
    flatten_lines(SFLs, ScenLines),
    findall(Call, (member(scen(S, _, _), Scenarios),
                   cgs_py_safe_name(S, SN),
                   format(atom(Call), '    run_scen_~w', [SN])), Calls),
    ( Calls == [] -> RunAllText = true ; atomic_list_concat(Calls, ', ', RunAllText) ),
    format(atom(RunAll), 'run_all :- ~w.', [RunAllText]),
    format(atom(MainHead), 'main :-', []),
    Lines0 = [
'',
RunAll,
'',
MainHead,
'    consult("solution.pl"),',
'    ( catch(run_all, E, (format(\'driver_error(~q)~n\', [E]))) -> true ; format(\'driver_error(run_failed)~n\', []) ),',
'    halt(0).',
''
    ],
    append(Helpers, Lines0, L2),
    append([':- set_prolog_flag(double_quotes, string).', ':- style_check(-singleton).'|L2], ScenLines, L3),
    cgs_join_lines(L3, Text).

cgs_cg_driver_print_helpers(Lines) :-
    Lines = [
'cs_print_case(Id, value(V)) :- !,',
'    format(\'case(~w, value(\', [Id]), cs_write_value(V), format(\'))~n\', []).',
'cs_print_case(Id, raised(K)) :-',
'    format(\'case(~w, raised(~w))~n\', [Id, K]).',
'',
'cs_write_value(none) :- !, write(none).',
'cs_write_value(V) :- number(V), !, format(\'~w\', [V]).',
'cs_write_value(V) :- string(V), !, cs_write_quoted(V).',
'cs_write_value(V) :- (V == true ; V == false), !, write(V).',
'cs_write_value(V) :- is_list(V), !, cs_write_list(V).',
'cs_write_value(V) :- write(V).',
'',
'cs_write_quoted(S) :-',
'    string_codes(S, Cs),',
'    cs_esc_codes(Cs, Es),',
'    append([34|Es], [34], All),',
'    atom_codes(A, All), write(A).',
'cs_esc_codes([], []).',
'cs_esc_codes([C|Cs], Out) :-',
'    (   C == 34 -> Out = [92, 34|Rest]',
'    ;   C == 92 -> Out = [92, 92|Rest]',
'    ;   C == 10 -> Out = [92, 110|Rest]',
'    ;   C == 9 -> Out = [92, 116|Rest]',
'    ;   C == 13 -> Out = [92, 114|Rest]',
'    ;   C >= 32, C =< 126 -> Out = [C|Rest]',
'    ;   format(codes(H), \'~16r\', [C]), append([92, 120|H], [92|Rest], Out)',
'    ),',
'    cs_esc_codes(Cs, Rest).',
'',
'cs_write_list(L) :- write(\'[\'), cs_write_list_tail(L), write(\']\').',
'cs_write_list_tail([]).',
'cs_write_list_tail([H]) :- !, format(\'~w\', [H]).',
'cs_write_list_tail([H|T]) :- format(\'~w,\', [H]), cs_write_list_tail(T).',
''
    ].

cgs_cg_driver_scen(scen(SName, CName, Steps), Lines) :-
    cgs_py_safe_name(SName, SN),
    downcase_atom(CName, Low),
    findall(SL, (nth1(Idx, Steps, Step), cgs_cg_driver_step(Idx, Low, Step, SL)), SLs),
    flatten_lines(SLs, StepLines),
    format(atom(Head), 'run_scen_~w :-', [SN]),
    format(atom(NewObj), '    ~w_new(O0),', [Low]),
    append([Head, NewObj], StepLines, L0),
    cgs_cg_last_period(L0, L1),
    append(L1, [''], Lines).

cgs_cg_last_period(L0, Lout) :-
    append(Init, [Last], L0),
    (   atom(Last), atom_concat(Body, ',', Last)
    ->  atom_concat(Body, '.', LastP), append(Init, [LastP], Lout)
    ;   append(Init, [Last], Lout)
    ).

cgs_cg_driver_step(Idx, Low, step(Id, MName, TypedArgs, Result, _), Lines) :-
    Prev is Idx - 1,
    format(atom(O0), 'O~d', [Prev]),
    format(atom(O1), 'O~d', [Idx]),
    format(atom(Out), 'Out~d', [Idx]),
    format(atom(ErrK), 'K~d', [Idx]),
    findall(Arg, (member(arg(T,V), TypedArgs), cgs_cg_literal(T, V, Arg)), ArgAts),
    (   Result == none
    ->  append([O0|ArgAts], [O1], CallArgs),
        call_goal_cg(Low, MName, CallArgs, Goal),
        format(atom(StepGoal), '( catch((~w, ~w = value(none)), class_error(~w), (~w = ~w, ~w = raised(~w))) -> true ; format(\'driver_error(step(~w))~~n\', []), fail )', [Goal, Out, ErrK, O1, O0, Out, ErrK, Id])
    ;   format(atom(Rv), 'R~d', [Idx]),
        append([O0|ArgAts], [O1, Rv], CallArgs),
        call_goal_cg(Low, MName, CallArgs, Goal),
        format(atom(StepGoal), '( catch((~w, ~w = value(~w)), class_error(~w), (~w = ~w, ~w = raised(~w))) -> true ; format(\'driver_error(step(~w))~~n\', []), fail )', [Goal, Out, Rv, ErrK, O1, O0, Out, ErrK, Id])
    ),
    format(atom(Print), '    cs_print_case(~w, ~w),', [Id, Out]),
    format(atom(StepLine), '    ~w,', [StepGoal]),
    Lines = [StepLine, Print].

call_goal_cg(Low, MName, Args, Goal) :-
    atomic_list_concat(Args, ', ', AT),
    format(atom(Goal), '~w_~w(~w)', [Low, MName, AT]).

%% ---- target execution and comparison ----------------------------------

cgs_parse_outcomes(Codes, Got) :-
    atom_codes(Text, Codes),
    atomic_list_concat(Lines, '\n', Text),
    current_prolog_flag(double_quotes, DQ),
    setup_call_cleanup(
        set_prolog_flag(double_quotes, string),
        findall(Id-O, (member(L, Lines), L \== '',
                       catch(read_term_from_atom(L, case(Id, O), []), _, fail),
                       integer(Id)), Got0),
        set_prolog_flag(double_quotes, DQ)),
    sort(Got0, Got).

cgs_expected_map(Cases, Map) :-
    findall(Id-Expected, member(case(Id, _, _, _, Expected), Cases), Map).

cgs_run_one_target(Lang, Dir, Exe, Timeout, LogFile, Upto, Exit, Outcomes, Command) :-
    cgs_codegen_shell_quote(Dir, QDir),
    cgs_codegen_shell_quote(Exe, QExe),
    (   Lang == python
    ->  format(atom(Cmd), 'cd ~w && ( python3 -I -B driver.py ) 2>&1', [QDir])
    ;   Lang == c
    ->  format(atom(Cmd), 'cd ~w && ( clang -std=c17 -O2 -Wall -Wextra driver.c -lm -o driver && ./driver ) 2>&1', [QDir])
    ;   Lang == cocolog
    ->  format(atom(Cmd), 'cd ~w && ( ~w -s driver.pl ) 2>&1', [QDir, QExe])
    ),
    Command = Cmd,
    catch(proc_run(Cmd, Timeout, OutCodes, Exit0), _, ( OutCodes = [], Exit0 = 127 )),
    ( integer(Exit0) -> Exit = Exit0 ; Exit = 127 ),
    (   Exit == 127, OutCodes == []
    ->  format(codes(ErrCodes), 'command could not run~n', []), LogCodes = ErrCodes
    ;   LogCodes = OutCodes
    ),
    cgs_write_codes(LogFile, LogCodes),
    cgs_parse_outcomes(LogCodes, Got),
    findall(Id-Out, (member(case(Id, _, _, _, _), Upto),
                     ( memberchk(Id-Out, Got) -> true ; Out = missing )), Outcomes).

cgs_codegen_shell_quote(X, Q) :-
    (   catch(codegen_shell_quote(X, Q0), _, fail) -> Q = Q0
    ;   format(atom(A), '~w', [X]), codegen_shell_quote(A, Q)
    ).

cgs_outcome_ok(Out, Expected) :- Out == Expected, !.
cgs_outcome_ok(_, _) :- fail.

cgs_row_mismatches(Cases, Outcomes, BadJ, Missing) :-
    findall(json([id-Id, expected-ExpText, actual-ActText]),
            ( member(case(Id, _, _, _, Expected), Cases),
              memberchk(Id-Actual, Outcomes), Actual \== missing,
              \+ cgs_outcome_ok(Actual, Expected),
              cgs_outcome_text(Expected, ExpText),
              cgs_outcome_text(Actual, ActText) ),
            BadJ),
    findall(Id, (member(case(Id, _, _, _, _), Cases),
                 memberchk(Id-missing, Outcomes)), Missing).

cgs_outcome_text(Out, Text) :- format(atom(Text), '~q', [Out]).

cgs_cross_compare(LangsOutcomes, CrossOk) :-
    (   LangsOutcomes = []
    ->  CrossOk = true
    ;   LangsOutcomes = [_-O0|Rest],
        (   member(_-Ox, Rest), Ox \== O0 -> CrossOk = false ; CrossOk = true )
    ).

cgs_run_suite(Classes, Scenarios, Cases, OutDir, Targets, Timeout, Rows, Pass) :-
    cgs_write_all_targets(Targets, Classes, Scenarios, OutDir),
    findall(Res, (member(Lang, Targets),
                  cgs_execute_language(Lang, Cases, OutDir, Timeout, Res)), Results),
    findall(Lang-Outcomes, (member(res(Lang, _Row, Outcomes), Results)), LangOuts),
    cgs_cross_compare(LangOuts, CrossOk),
    findall(Row, (member(res(Lang, RowBase, _Outcomes), Results),
                  cgs_finalize_row(Lang, RowBase, CrossOk, Row)), Rows),
    findall(1, (member(Row, Rows), cgs_json_rf(Row, pass, @(false), @(true))), Ps),
    length(Rows, NRows), length(Ps, NPassed),
    ( NRows > 0, NPassed =:= NRows -> Pass = true
    ; NRows == 0, Targets == [] -> Pass = true
    ; Pass = false ).

cgs_write_all_targets(Targets, Classes, Scenarios0, OutDir) :-
    cgs_numbered(Scenarios0, 1, Scenarios),
    forall(member(L, Targets), cgs_write_target(L, Classes, Scenarios, OutDir, _)).

cgs_write_target(python, Classes, Scenarios, OutDir, written(python, Impl, Driver, Dir)) :-
    format(atom(Dir), '~w/python', [OutDir]),
    cgs_ensure_dir(Dir),
    cgs_write_python(Classes, PyText),
    format(atom(Impl), '~w/solution.py', [Dir]), cgs_write_atom(Impl, PyText),
    cgs_py_driver(Scenarios, DriverText),
    format(atom(Driver), '~w/driver.py', [Dir]), cgs_write_atom(Driver, DriverText).
cgs_write_target(c, Classes, Scenarios, OutDir, written(c, Impl, Driver, Dir)) :-
    format(atom(Dir), '~w/c', [OutDir]),
    cgs_ensure_dir(Dir),
    cgs_write_c(Classes, CText),
    format(atom(Impl), '~w/solution.c', [Dir]), cgs_write_atom(Impl, CText),
    cgs_c_driver(Scenarios, DriverText),
    format(atom(Driver), '~w/driver.c', [Dir]), cgs_write_atom(Driver, DriverText).
cgs_write_target(cocolog, Classes, Scenarios, OutDir, written(cocolog, Impl, Driver, Dir)) :-
    format(atom(Dir), '~w/cocolog', [OutDir]),
    cgs_ensure_dir(Dir),
    cgs_write_cocolog_with_directive(Classes, CgText),
    format(atom(Impl), '~w/solution.pl', [Dir]), cgs_write_atom(Impl, CgText),
    cgs_cg_driver(Scenarios, DriverText),
    format(atom(Driver), '~w/driver.pl', [Dir]), cgs_write_atom(Driver, DriverText).

cgs_write_cocolog_with_directive(Classes, Text) :-
    cgs_write_cocolog(Classes, Text0),
    atom_concat(':- style_check(-singleton).\n', Text0, Text).

cgs_execute_language(Lang, Cases, OutDir, Timeout, res(Lang, Row0, Outcomes)) :-
    format(atom(Dir), '~w/~w', [OutDir, Lang]),
    cgs_implementation_path(Lang, Dir, Impl),
    cgs_driver_path(Lang, Dir, Driver),
    format(atom(LogFile), '~w/test.log', [Dir]),
    current_prolog_flag(executable, Exe),
    cgs_run_one_target(Lang, Dir, Exe, Timeout, LogFile, Cases, Exit, Outcomes, Command),
    cgs_row_mismatches(Cases, Outcomes, BadJ, MissingJ),
    length(Cases, NCases),
    ( Exit =:= 0, BadJ == [], MissingJ == [] -> ExpectedOk = true ; ExpectedOk = false ),
    cgs_bool_json(ExpectedOk, ExpectedOkJ),
    ( ( Cases == [], Exit =\= 0 ; cgs_log_error(LogFile) ) -> Loads = false ; Loads = true ),
    cgs_bool_json(Loads, LoadsJ),
    Row0 = json([language-Lang, implementation-Impl, driver-Driver, log-LogFile,
                 command-Command, exit-Exit, loads-LoadsJ, cases-NCases, mismatches-BadJ,
                 missing-MissingJ, expected_ok-ExpectedOkJ]).

%% Cocolog loads the rest of a file that holds a faulty clause, and ends with
%% 0: the error is a line of the log. No text of a case begins a line.
cgs_log_error(File) :-
    read_file_to_codes(File, Codes), atom_codes(Text, Codes),
    atomic_list_concat(Lines, '\n', Text),
    member(Line, Lines), sub_atom(Line, 0, _, _, 'ERROR:'), !.

%% The faults of the rows whose class does not compile or load.
cgs_load_faults(Rows, Faults) :-
    findall(M, ( member(R, Rows), cgs_json_rf(R, loads, @(true), @(false)),
                 cgs_json_rf(R, language, '', Lang), cgs_json_rf(R, log, '', Log),
                 format(atom(M), 'the ~w class does not compile, or loads with an error; see ~w', [Lang, Log]) ),
            Faults).

cgs_implementation_path(python, Dir, Impl) :- format(atom(Impl), '~w/solution.py', [Dir]).
cgs_implementation_path(c, Dir, Impl) :- format(atom(Impl), '~w/solution.c', [Dir]).
cgs_implementation_path(cocolog, Dir, Impl) :- format(atom(Impl), '~w/solution.pl', [Dir]).

cgs_driver_path(python, Dir, D) :- format(atom(D), '~w/driver.py', [Dir]).
cgs_driver_path(c, Dir, D) :- format(atom(D), '~w/driver.c', [Dir]).
cgs_driver_path(cocolog, Dir, D) :- format(atom(D), '~w/driver.pl', [Dir]).

cgs_finalize_row(_Lang, Row0, CrossOk, Row) :-
    cgs_json_rf(Row0, exit, 0, Exit),
    cgs_json_rf(Row0, mismatches, [], BadJ),
    cgs_json_rf(Row0, missing, [], MissingJ),
    cgs_json_rf(Row0, loads, @(true), LoadsJ),
    ( Exit =:= 0, LoadsJ == @(true), BadJ == [], MissingJ == [], CrossOk == true -> FinalPass = true ; FinalPass = false ),
    cgs_bool_json(FinalPass, PassJ),
    cgs_bool_json(CrossOk, CrossJ),
    cgs_json_replace_cgs(Row0, cross_language_agree, CrossJ, Row1),
    cgs_json_replace_cgs(Row1, pass, PassJ, Row).

cgs_json_replace_cgs(json(Pairs), Key, Value, json(Out)) :-
    (   select(Key-_, Pairs, Rest) -> Out = [Key-Value|Rest]
    ;   Out = [Key-Value|Pairs]
    ).

%% ---- top-level workflow and artifacts ---------------------------------

cgs_space_code(C) :- memberchk(C, [0' , 0'\t, 0'\n, 0'\r]).

cgs_lang_name(E, L) :-
    cgs_atom(E, A),
    downcase_atom(A, L),
    memberchk(L, [python, c, cocolog]).

cgs_list_unique([], []) :- !.
cgs_list_unique([X|Xs], [X|Ys]) :-
    exclude(==(X), Xs, Rest),
    cgs_list_unique(Rest, Ys).

%% The languages asked for, as a list or as one text with commas.
cgs_asked_langs(X, X) :- is_list(X), !.
cgs_asked_langs(X, Langs) :-
    cgs_atom(X, A0), atom_codes(A0, Codes),
    exclude(cgs_space_code, Codes, Cs),
    atom_codes(A, Cs),
    atomic_list_concat(Parts, ',', A),
    exclude(==(''), Parts, Langs).

cgs_resolve_targets(Options, Targets, Faults) :-
    cgs_opt(Options, languages, '$none', L0),
    cgs_opt(Options, targets, '$none', T0),
    (   L0 \== '$none' -> X = L0
    ;   T0 \== '$none' -> X = T0
    ;   X = [python, c, cocolog]
    ),
    cgs_asked_langs(X, Asked),
    findall(L, ( member(E, Asked), cgs_lang_name(E, L) ), L1),
    cgs_list_unique(L1, Targets),
    findall(M, ( member(E, Asked), \+ cgs_lang_name(E, _),
                 format(atom(M), 'no target language ~w among python, c, cocolog', [E]) ), Unknown),
    ( Asked == [] -> Faults = ['no target language among python, c, cocolog'] ; Faults = Unknown ).

cgs_workflow_options(Options, Action, Out, Targets, Timeout, CasesFile, Repairs, OptFaults) :-
    cgs_opt(Options, action, run, A0), cgs_atom(A0, A1), downcase_atom(A1, Action),
    ( memberchk(Action, [run, validate]) -> ActFaults = []
    ; ActFaults = ['action must be run or validate'] ),
    cgs_opt(Options, out, '', Out0),
    cgs_atom(Out0, OutRel),
    ( OutRel == '' -> wp_runs_dir('class-synth', Out) ; cgs_abs(OutRel, Out) ),
    cgs_resolve_targets(Options, Targets, TargetFaults),
    cgs_opt(Options, timeout, 120000, TO0),
    ( integer(TO0), TO0 > 0 -> Timeout = TO0, TimeFaults = []
    ; Timeout = 120000, TimeFaults = ['timeout must be a whole number of milliseconds above 0'] ),
    cgs_opt(Options, cases_file, '', CF0), cgs_atom(CF0, CFRel),
    ( CFRel == '' -> CasesFile = '' ; cgs_abs(CFRel, CasesFile) ),
    (   CasesFile \== '', cgs_read_json_file(CasesFile, CasesRead), CasesRead = bad(Why)
    ->  format(atom(CasesFault), 'cases file ~w ~w', [CasesFile, Why]), CasesFaults = [CasesFault]
    ;   CasesFaults = []
    ),
    cgs_opt(Options, repairs, 2, R0),
    ( integer(R0), R0 >= 0 -> Repairs = R0, RepairFaults = []
    ; Repairs = 0, RepairFaults = ['repairs must be a whole number, 0 or more'] ),
    append([ActFaults, TargetFaults, TimeFaults, RepairFaults, CasesFaults], OptFaults).

%% The task's text; spaces alone are no task.
cgs_read_prompt_file(File, Text) :-
    exists_file(File),
    read_file_to_codes(File, Codes),
    atom_codes(Text, Codes), cgs_has_text(Text).

cgs_has_text(Text) :-
    atom_codes(Text, Codes), member(C, Codes), \+ cgs_space_code(C), !.

cgs_acquire_sheet(Options, SheetJson, Source, RoundsLog, Usage, Faults) :-
    cgs_opt(Options, sheet_file, '', SF0), cgs_atom(SF0, SF),
    cgs_opt(Options, sheet, none, SO),
    (   SF \== ''
    ->  Source = supplied, RoundsLog = [], cgs_zero_usage(Usage),
        cgs_abs(SF, SFA),
        cgs_read_json_file(SFA, Read),
        (   Read = ok(SheetJson) -> Faults = []
        ;   Read = bad(Why), SheetJson = invalid,
            format(atom(M), 'sheet file ~w ~w', [SF, Why]),
            Faults = [M]
        )
    ;   SO \== none
    ->  Source = supplied, RoundsLog = [], cgs_zero_usage(Usage),
        (   cgs_json_value(SO, J)
        ->  SheetJson = J, Faults = []
        ;   SheetJson = invalid,
            Faults = ['the supplied sheet did not read as a JSON object']
        )
    ;   cgs_opt(Options, prompt, '', P0), cgs_atom(P0, Prompt0),
        cgs_opt(Options, prompt_file, '', PF0), cgs_atom(PF0, PF),
        (   cgs_has_text(Prompt0)
        ->  Prompt = Prompt0
        ;   PF \== '',
            cgs_abs(PF, PFA),
            cgs_read_prompt_file(PFA, PT)
        ->  Prompt = PT
        ;   Prompt = invalid
        ),
        (   Prompt \== invalid
        ->  Source = model,
            cgs_opt(Options, repairs, 2, Repairs),
            ( integer(Repairs), Repairs >= 0 -> R1 = Repairs ; R1 = 2 ),
            cgs_live_acquire(Prompt, R1, SheetJson0, Faults0, RoundsLog, Usage),
            ( SheetJson0 == invalid -> SheetJson = invalid ; SheetJson = SheetJson0 ),
            Faults = Faults0
        ;   Source = supplied, RoundsLog = [], cgs_zero_usage(Usage),
            SheetJson = invalid,
            (   PF == '' -> Faults = ['no sheet_file, sheet, prompt or prompt_file was supplied']
            ;   format(atom(M), 'prompt file ~w does not exist, or there is no text in it', [PF]), Faults = [M]
            )
        )
    ).

cgs_class_summary(Classes, SummaryJson, ClassNames, MethodCount) :-
    findall(json([name-Name, fields-Fs, methods-Ms]),
            ( member(class(Name, Fields, Methods), Classes),
              findall(FN, member(field(FN, _, _), Fields), Fs),
              findall(MN, member(method(MN, _, _, _, _), Methods), Ms) ),
            SummaryJson),
    findall(Name, member(class(Name, _, _), Classes), ClassNames),
    findall(N, (member(class(_, _, Methods), Classes), length(Methods, N)), Ns),
    sum_list(Ns, MethodCount).

cgs_tests_json(Action, CasesFile, Scenarios, Cases, Rows, TestsJson) :-
    (   CasesFile == ''
    ->  TestsJson = json([configured- @(false), status-not_configured,
                          scenarios-0, cases-0, pass- @(false)])
    ;   length(Scenarios, NS), length(Cases, NC),
        findall(1, (member(Row, Rows), cgs_json_rf(Row, pass, @(false), @(true))), Ps),
        length(Rows, NR), length(Ps, NP),
        ( NR > 0, NP =:= NR -> TestPass = true ; TestPass = false ),
        cgs_bool_json(TestPass, TPJ),
        ( Action == validate -> Status = not_run ; TestPass == true -> Status = passed ; Status = failed ),
        TestsJson = json([configured- @(true), status-Status,
                          scenarios-NS, cases-NC, pass-TPJ])
    ).

cgs_build_quality(Action, Source, Classes, Targets, Rows, CasesFile, Scenarios, Cases,
                  Usage, Sec, Out, Acquisition, Faults, Quality) :-
    cgs_class_summary(Classes, SummaryJson, ClassNames, MethodCount),
    length(Classes, Count),
    cgs_tests_json(Action, CasesFile, Scenarios, Cases, Rows, TestsJson),
    findall(1, (member(Row, Rows), cgs_json_rf(Row, pass, @(false), @(true))), Ps),
    length(Rows, NRows), length(Ps, NPassed),
    length(Targets, NTargets),
    (   Faults \== [] -> AllPass = false
    ;   Action == validate -> AllPass = true
    ;   NPassed > 0, NPassed =:= NTargets -> AllPass = true
    ;   AllPass = false
    ),
    cgs_bool_json(AllPass, PassJ),
    cgs_features(Features), cgs_limits(Limits),
    cgs_json_rf(Usage, calls, 0, Calls),
    cgs_json_rf(Usage, prompt_tokens, 0, PromptTokens),
    cgs_json_rf(Usage, completion_tokens, 0, CompletionTokens),
    Quality = json([tool-bugyguard, kind-'class-synth', action-Action, source-Source,
                    pass-PassJ, classes-ClassNames, class_count-Count,
                    method_count-MethodCount, class_summary-SummaryJson,
                    languages-Targets, rows-Rows, total-NRows, passed-NPassed,
                    test-TestsJson, features-Features, limits-Limits,
                    usage-Usage, calls-Calls, prompt_tokens-PromptTokens,
                    completion_tokens-CompletionTokens, seconds-Sec,
                    acquisition-Acquisition, errors-Faults, out-Out,
                    cases_file-CasesFile]).

cgs_write_file_json(File, Json) :-
    json_codes(Json, Codes),
    append(Codes, [10], Cs),
    cgs_write_codes(File, Cs).

%% The sheet and the cases of the run stand beside its report: a copy of the
%% supplied file, or the JSON that a model or a caller gave. A supplied file
%% that stands in the output directory is there already: it stays as it is, and
%% so does a file beside it that has the copy's name. Name is what was written.
cgs_write_input(Out, Inputs, Name) :-
    member(Name-What, Inputs),
    format(atom(Dst), '~w/~w', [Out, Name]),
    (   What = json(_) -> cgs_write_file_json(Dst, What)
    ;   What \== '', exists_file(What),
        file_directory_name(What, Dir), \+ same_file(Dir, Out), \+ same_file(What, Dst),
        read_file_to_codes(What, Codes), cgs_write_codes(Dst, Codes)
    ).

cgs_write_final_artifacts(Out, Sheet, CasesFile, Quality, Acquisition) :-
    findall(N, cgs_write_input(Out, ['sheet.json'-Sheet, 'cases.json'-CasesFile], N), Inputs),
    format(atom(RowsFile), '~w/rows.jsonl', [Out]),
    cgs_json_rf(Quality, rows, [], Rows),
    findall(Cs, (member(R, Rows), json_codes(R, Codes), append(Codes, [10], Cs)), Lines),
    append(Lines, AllLines),
    cgs_write_codes(RowsFile, AllLines),
    format(atom(SummaryFile), '~w/summary.json', [Out]),
    cgs_write_file_json(SummaryFile, Quality),
    format(atom(KnowFile), '~w/knowledge.json', [Out]),
    cgs_json_rf(Quality, source, supplied, Src),
    cgs_json_rf(Quality, usage, json([]), Usage),
    cgs_write_file_json(KnowFile, json([source-Src, acquisition-Acquisition, usage-Usage])),
    cgs_write_report_md(Out, Quality, Inputs).

cgs_bool_true(@(true)).
cgs_bool_true(true).

cgs_bool_text(V, true) :- cgs_bool_true(V), !.
cgs_bool_text(_, false).

cgs_md_row(Row, Line) :-
    cgs_json_rf(Row, language, '', Lang),
    cgs_json_rf(Row, pass, @(false), PassJ), cgs_bool_text(PassJ, PassText),
    cgs_json_rf(Row, cases, 0, NCases),
    cgs_json_rf(Row, mismatches, [], BadJ), length(BadJ, NBad),
    cgs_json_rf(Row, missing, [], Miss), length(Miss, NMiss),
    cgs_json_rf(Row, cross_language_agree, @(false), CrossJ), cgs_bool_text(CrossJ, CrossText),
    cgs_json_rf(Row, exit, 0, Exit),
    cgs_json_rf(Row, implementation, '', Impl),
    Matched is NCases - NBad - NMiss,
    format(atom(Line), '| ~w | ~w | ~w/~w | ~w | ~w | ~w |',
           [Lang, PassText, Matched, NCases, CrossText, Exit, Impl]).

cgs_md_rows(Rows, Lines) :-
    (   Rows == []
    ->  Lines = ['- none']
    ;   findall(RowLine, (member(Row, Rows), cgs_md_row(Row, RowLine)), RowLines),
        Lines = ['| language | pass | expected matched | cross-language | exit | implementation |',
                 '|---|---|---|---|---|---|'|RowLines]
    ).

cgs_md_bullets([], ['- none']) :- !.
cgs_md_bullets(Fs, Lines) :-
    findall(L, (member(F, Fs), format(atom(L), '- ~w', [F])), Lines).

cgs_md_mismatches(Rows, Lines) :-
    findall(L, (member(Row, Rows),
                cgs_json_rf(Row, language, '', Lang),
                cgs_json_rf(Row, mismatches, [], BadJ),
                member(B, BadJ),
                cgs_json_rf(B, id, 0, Id),
                cgs_json_rf(B, expected, '', Exp),
                cgs_json_rf(B, actual, '', Act),
                format(atom(L), '- ~w case ~w: expected ~w, actual ~w', [Lang, Id, Exp, Act])),
            Bads),
    findall(L, (member(Row, Rows),
                cgs_json_rf(Row, missing, [], Missing), Missing \== [],
                cgs_json_rf(Row, language, '', Lang), cgs_json_rf(Row, log, '', Log),
                format(atom(L), '- ~w cases ~w: no outcome; see ~w', [Lang, Missing, Log])),
            Gone),
    append(Bads, Gone, Ls),
    ( Ls == [] -> Lines = ['- none'] ; Lines = Ls ).

cgs_md_generated(Quality, Out, Inputs, Lines) :-
    cgs_json_rf(Quality, rows, [], Rows),
    findall(P, ( member(Row, Rows), member(K, [implementation, driver, log]),
                 cgs_json_rf(Row, K, '', P) ), Base),
    append(Inputs, ['rows.jsonl','summary.json','report.md','knowledge.json'], Names),
    findall(P, ( member(F, Names), format(atom(P), '~w/~w', [Out, F]) ), Extra),
    append(Base, Extra, All0),
    sort(All0, All),
    cgs_md_bullets(All, Lines).

cgs_md_acquisition(Acquisition, Usage, Lines) :-
    cgs_json_rf(Usage, calls, 0, Calls),
    cgs_json_rf(Usage, prompt_tokens, 0, PT),
    cgs_json_rf(Usage, completion_tokens, 0, CT),
    format(atom(U1), '- model usage: ~w calls, ~w prompt tokens, ~w completion tokens', [Calls, PT, CT]),
    (   Acquisition == []
    ->  Lines = [U1, '- acquisition: supplied sheet (offline, no model call)']
    ;   findall(L, (member(R, Acquisition),
                  cgs_json_rf(R, round, 0, Round),
                  cgs_json_rf(R, faults, [], Fs),
                  format(atom(L), '- round ~w faults: ~w', [Round, Fs])), AL),
        append([U1, '- acquisition rounds:'], AL, Lines)
    ).

cgs_md_limits(Lines) :-
    cgs_limits(Limits),
    cgs_md_bullets(Limits, BL),
    append(BL, ['- BTree and MVCCStore remain on carried Python class libraries until the class IR supports loops, nested objects and class-held state.'],
           Lines).

cgs_write_report_md(Out, Quality, Inputs) :-
    cgs_json_rf(Quality, action, run, Action),
    cgs_json_rf(Quality, source, supplied, Source),
    cgs_json_rf(Quality, pass, @(false), PassJ), cgs_bool_text(PassJ, PassText),
    cgs_json_rf(Quality, classes, [], ClassNames),
    cgs_json_rf(Quality, method_count, 0, MethodCount),
    cgs_json_rf(Quality, languages, [], Targets),
    cgs_json_rf(Quality, test, json([]), TestsJson),
    cgs_json_rf(Quality, features, [], Features),
    cgs_json_rf(Quality, rows, [], Rows),
    cgs_json_rf(Quality, total, 0, NRows),
    cgs_json_rf(Quality, passed, 0, NPassed),
    cgs_json_rf(Quality, seconds, 0, Sec),
    cgs_json_rf(Quality, usage, json([]), Usage),
    cgs_json_rf(Quality, errors, [], Faults),
    cgs_json_rf(Quality, acquisition, [], Acquisition),
    cgs_json_rf(TestsJson, scenarios, 0, NScen),
    cgs_json_rf(TestsJson, cases, 0, NCases),
    format(atom(Head1), 'Pass: **~w**; action `~w`; source `~w`; classes `~w` (~w methods); target languages ~w.~n',
           [PassText, Action, Source, ClassNames, MethodCount, Targets]),
    format(atom(Head2), 'Test scenarios: ~w; cases: ~w; languages passed: ~w/~w; wall seconds: ~w.~n',
           [NScen, NCases, NPassed, NRows, Sec]),
    cgs_md_rows(Rows, RowLines),
    cgs_md_mismatches(Rows, MisLines),
    cgs_md_bullets(Faults, FaultLines),
    cgs_md_bullets(Features, FeatureLines),
    cgs_md_limits(LimitLines),
    cgs_md_acquisition(Acquisition, Usage, AcqLines),
    cgs_md_generated(Quality, Out, Inputs, GenLines),
    append([
        ['# bugyguard class-synth report', '', Head1, Head2, ''],
        ['### Target results'|RowLines],
        ['', '### Mismatches'|MisLines],
        ['', '### Faults'|FaultLines],
        ['', '### Supported features'|FeatureLines],
        ['', '### Limits and remaining scope'|LimitLines],
        ['', '### Acquisition and usage'|AcqLines],
        ['', '### Generated files'|GenLines],
        ['']
    ], All),
    cgs_join_lines(All, Text),
    format(atom(ReportFile), '~w/report.md', [Out]),
    cgs_write_atom(ReportFile, Text).

%% The cases are read, and the languages run them; with no cases file each
%% language compiles or loads its class and calls nothing. validate reads, and
%% runs nothing.
cgs_prepare_cases(Action, CasesFile, Classes, Out, Targets, Timeout, Scenarios, Cases, Rows, Faults) :-
    (   CasesFile == '' -> Scenarios0 = [], Cases0 = [], CaseErrors = []
    ;   cgs_read_json_file(CasesFile, CasesRead), CasesRead = ok(CasesJson)
    ->  cgs_parse_cases(CasesJson, Classes, Scenarios0, Cases0, ParseErrors),
        cgs_c_arg_faults(Targets, Scenarios0, ArgFaults),
        append(ParseErrors, ArgFaults, CaseErrors)
    ;   Scenarios0 = [], Cases0 = [], CaseErrors = ['the cases file does not read any more']
    ),
    (   CaseErrors \== []
    ->  Scenarios = [], Cases = [], Rows = [], Faults = CaseErrors
    ;   Scenarios = Scenarios0, Cases = Cases0,
        (   Action == validate -> Rows = [], Faults = []
        ;   cgs_run_suite(Classes, Scenarios, Cases, Out, Targets, Timeout, Rows, _SuitePass),
            cgs_load_faults(Rows, Faults)
        )
    ).

%% The report of an earlier run into the same directory goes first: a run
%% that an error ends leaves no report, and not the verdict of another sheet.
cgs_forget_report(Out) :-
    catch(wp_own_out(Out, '', ['summary.json', 'report.md', 'rows.jsonl']), wp_bad_paths(M), throw(M)),
    forall(member(F, ['report.md', 'summary.json', 'rows.jsonl']),
           ( format(atom(File), '~w/~w', [Out, F]), cgs_delete_file(File) )).

workflow_class_synth_run(Options, Report) :-
    get_time(T0),
    cgs_workflow_options(Options, Action, Out, Targets, Timeout, CasesFile, _Repairs, OptFaults),
    cgs_ensure_dir(Out),
    cgs_forget_report(Out),
    (   OptFaults == []
    ->  cgs_acquire_sheet(Options, SheetJson, Source, Acquisition, Usage, AcqFaults)
    ;   SheetJson = invalid, Source = none, Acquisition = [], cgs_zero_usage(Usage),
        AcqFaults = OptFaults                 % no model is asked for a run that cannot go on
    ),
    (   AcqFaults \== []
    ->  Classes = [], Faults = AcqFaults, Scenarios = [], Cases = [], Rows = []
    ;   cgs_parse_sheet(SheetJson, Classes, ParseErrors),
        cgs_c_default_faults(Targets, Classes, DefaultFaults),
        append(ParseErrors, DefaultFaults, SheetFaults),
        (   SheetFaults \== []
        ->  Faults = SheetFaults, Scenarios = [], Cases = [], Rows = []
        ;   cgs_prepare_cases(Action, CasesFile, Classes, Out, Targets, Timeout,
                              Scenarios, Cases, Rows, Faults)
        )
    ),
    get_time(T1),
    Sec is round((T1 - T0) * 1000) / 1000,
    cgs_build_quality(Action, Source, Classes, Targets, Rows, CasesFile, Scenarios, Cases,
                      Usage, Sec, Out, Acquisition, Faults, Quality),
    cgs_sheet_input(Options, SheetJson, Sheet),
    cgs_write_final_artifacts(Out, Sheet, CasesFile, Quality, Acquisition),
    cgs_json_rf(Quality, pass, @(false), PassJ),
    cgs_bool_json(Pass, PassJ),
    Report = cgs_report(Pass, Quality, Usage, Source, Sec, Out).

%% The sheet that a run keeps: the supplied file, or the JSON; '' for none.
cgs_sheet_input(Options, SheetJson, Sheet) :-
    cgs_opt(Options, sheet_file, '', SF0), cgs_atom(SF0, SF),
    (   SheetJson = json(_)
    ->  ( SF == '' -> Sheet = SheetJson ; cgs_abs(SF, Sheet) )
    ;   Sheet = ''
    ).

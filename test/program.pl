%% coding/ir/program.pl and its writers -- a program as a term, written
%% as code by rules alone (since 2.1.0).
%%
%%     cocolog -s test/program.pl        from this repository's root
%%
%% THE REFERENCE IS THE MEANING. program_call/4 runs the IR itself; a
%% writer's program is run as a process of its own (coding/compiler/
%% run.pl) on the same calls, and each outcome must be the same term:
%% the stated cases of coding/programs/calculator.pl and shapes.pl, then
%% every function over the edges of its arguments' types
%% (program_values/2). Each writer -- Cocolog, Python (since 2.2.0), C
%% (since 2.3.0) -- is held to the same sections. No model is asked
%% anything here.

:- use_module('test/prelude.pl').
:- use_module('coding/compiler/run.pl').
:- use_module('coding/programs/calculator.pl').
:- use_module('coding/programs/shapes.pl').

main :-
    forall(member(S, [checker, reference,
                      written_cases(cocolog), written_edges(cocolog),
                      cocolog_text, refusal(cocolog), names(cocolog),
                      written_cases(python), written_edges(python),
                      python_text, refusal(python), names(python),
                      written_cases(c), written_edges(c),
                      c_text, refusal(c), names(c)]),
           once(S)),
    checks_done.

%% A target whose language this machine has, else the section says so.
tp_here(cocolog).
tp_here(python) :- shell('command -v python3', _, 0).
tp_here(c) :- shell('command -v clang', _, 0).

tp_section(Target, Title) :-
    format(atom(T), 'the ~w writer: ~w', [Target, Title]),
    section(T).

%% ---- the check --------------------------------------------------------------------

checker :-
    section('the check'),
    calculator_program(C), program_check(C, EC),
    check('the calculator passes the check', EC, []),
    shapes_program(S), program_check(S, ES),
    check('the shapes program passes the check', ES, []),
    forall(tp_bad(Label, Fs, Want),
           ( program_check(program(t, Fs), Got),
             atom_concat('refused: ', Label, L),
             check(L, Got, Want) )).

tp_bad('a variable never defined',
       [function(f, [param(a, int)], int, [return(var(b))])],
       [undefined(f, b)]).
tp_bad('a variable one branch of an if defines',
       [function(f, [param(a, int)], int,
                 [if(binary(gt, var(a), int(0)), [assign(x, int(1))], []),
                  return(var(x))])],
       [undefined(f, x)]).
tp_bad('a variable a loop body defines, read after the loop',
       [function(f, [param(a, int)], int,
                 [while(binary(gt, var(a), int(0)),
                        [assign(x, int(1)), assign(a, binary(sub, var(a), int(1)))]),
                  return(var(x))])],
       [undefined(f, x)]).
tp_bad('a number added to a bool',
       [function(f, [param(a, int)], int, [return(binary(add, var(a), bool(true)))])],
       [type(f, binary(add, var(a), bool(true)), numbers, int-bool)]).
tp_bad('quot of a float',
       [function(f, [param(a, float)], int, [return(binary(quot, var(a), int(2)))])],
       [type(f, binary(quot, var(a), int(2)), ints, float-int)]).
tp_bad('an int as a condition',
       [function(f, [param(a, int)], int, [if(var(a), [return(int(1))], [return(int(0))])])],
       [condition(f, var(a), int)]).
tp_bad('a path with no return',
       [function(f, [param(a, int)], int,
                 [if(binary(gt, var(a), int(0)), [return(var(a))], [])])],
       [missing_return(f)]).
tp_bad('a statement after a return',
       [function(f, [param(a, int)], int, [return(var(a)), return(int(1))])],
       [dead_code(f, return(int(1)))]).
tp_bad('a call of no function',
       [function(f, [param(a, int)], int, [return(call(g, [var(a)]))])],
       [unknown_function(f, g)]).
tp_bad('a call with too many arguments',
       [function(f, [param(a, int)], int, [return(call(f, [var(a), var(a)]))])],
       [arity(f, f, 2)]).
tp_bad('a bool assigned to an int variable',
       [function(f, [param(a, int)], int,
                 [assign(x, int(1)), assign(x, bool(true)), return(var(a))])],
       [retype(f, x, int, bool)]).
tp_bad('a float returned from an int function',
       [function(f, [], int, [return(float(1.0))])],
       [return_value(f, int, float)]).
tp_bad('the value of a none function used',
       [function(g, [], none, [return]), function(f, [], int, [return(call(g, []))])],
       [void_value(f, g)]).
tp_bad('a name with a capital', [function('F', [param(a, int)], int, [return(var(a))])],
       [name('F')]).
tp_bad('a name with two underscores',
       [function(f__x, [param(a, int)], int, [return(var(a))])],
       [name(f__x)]).
tp_bad('a function defined twice',
       [function(f, [param(a, int)], int, [return(var(a))]),
        function(f, [param(b, int)], int, [return(var(b))])],
       [duplicate_function(f)]).
tp_bad('a statement of no kind', [function(f, [], int, [frob(1)])],
       [shape(f, frob(1)), missing_return(f)]).

%% ---- the reference ----------------------------------------------------------------

reference :-
    section('the reference interpreter'),
    calculator_program(C),
    findall(I-G, ( calculator_case(I, F, A, W), program_call(C, F, A, G0),
                   G0 \== W, G = F/A-G0 ), BadC),
    check('every calculator case, by the reference', BadC, []),
    shapes_program(S),
    findall(I-G, ( shapes_case(I, F, A, W), program_call(S, F, A, G0),
                   G0 \== W, G = F/A-G0 ), BadS),
    check('every shapes case, by the reference', BadS, []),
    Forever = program(t, [function(f, [], int,
                                   [assign(i, int(0)),
                                    while(bool(true),
                                          [assign(i, binary(add, var(i), int(1)))]),
                                    return(var(i))])]),
    program_call(Forever, f, [], [steps(10000)], OF),
    check('a loop that never ends is stopped at the step limit', OF, limit).

%% ---- the writers -----------------------------------------------------------------

%% The stated cases, run as a process of the written program.
written_cases(Target) :-
    tp_section(Target, 'the stated cases'),
    (   tp_here(Target)
    ->  calculator_program(C),
        findall(I-call(F, A), calculator_case(I, F, A, _), CallsC),
        program_run(Target, C, CallsC, RC),
        tp_wrong(RC, calculator_case, WrongC),
        check('every calculator case, by the written program', WrongC, []),
        shapes_program(S),
        findall(I-call(F, A), shapes_case(I, F, A, _), CallsS),
        program_run(Target, S, CallsS, RS),
        tp_wrong(RS, shapes_case, WrongS),
        check('every shapes case, by the written program', WrongS, [])
    ;   tp_absent(Target)
    ).

tp_absent(Target) :-
    format("     (skipped: no ~w on the path)~n", [Target]).

tp_wrong(outcomes(Pairs), Cases, Wrong) :- !,
    findall(I-Got, ( member(I-Got, Pairs), call(Cases, I, _, _, Want), Got \== Want ),
            Wrong).
tp_wrong(Result, _, [Result]).

%% Every function over the edges of its arguments' types: the written
%% program and the reference give the same outcome for each call.
written_edges(Target) :-
    tp_section(Target, 'every function over the edges'),
    (   tp_here(Target)
    ->  calculator_program(C),
        tp_edges(Target, C, calculator_domain, NC, DC),
        check('calculator calls over the edges', NC, 7894),
        check('calculator calls where the two differ', DC, []),
        shapes_program(S),
        tp_edges(Target, S, shapes_domain, NS, DS),
        check('shapes calls over the edges', NS, 2493),
        check('shapes calls where the two differ', DS, [])
    ;   tp_absent(Target)
    ).

tp_edges(Target, Program, Domain, N, Differ) :-
    findall(call(F, As), ( call(Domain, F, Sets), tp_args(Sets, As) ), Cs),
    tp_number(Cs, 1, Calls),
    length(Calls, N),
    program_run(Target, Program, Calls, R),
    (   R = outcomes(Pairs)
    ->  findall(F/As-Got-Want,
                ( member(I-call(F, As), Calls), memberchk(I-Got, Pairs),
                  program_call(Program, F, As, Want), Got \== Want ),
                Differ)
    ;   Differ = [R]
    ).

tp_args([], []).
tp_args([S|Ss], [V|Vs]) :-
    program_values(S, Vals),
    member(V, Vals),
    tp_args(Ss, Vs).

tp_number([], _, []).
tp_number([C|Cs], I, [I-C|Ps]) :-
    I1 is I + 1,
    tp_number(Cs, I1, Ps).

%% What the written text says: the names, and two clauses as they are.
cocolog_text :-
    tp_section(cocolog, 'the text'),
    calculator_program(C),
    findall(F-N, ( member(F, [add, subtract, remainder, power]),
                   program_cocolog_name(C, F, N) ), Names),
    check('a name Cocolog has takes an underscore', Names,
          [add-add, subtract-subtract_, remainder-remainder_, power-power]),
    program_cocolog(C, T),
    tp_clause(T, 'power(', P),
    check('a loop is a predicate of its own', P,
          'power(Base, Exp, Return) :-\n    (   Exp<0\n    ->  throw(program_error(negative_exponent))\n    ;   power__1(Base, Exp, 0, 1, Return)\n    ).\npower__1(Base, Exp, I, Result, Return) :-\n    (   I<Exp\n    ->  Result__1 is Result*Base,\n        I__1 is I+1,\n        power__1(Base, Exp, I__1, Result__1, Return)\n    ;   Return=Result\n    ).'),
    tp_clause(T, 'divide(', D),
    check('a division by a variable is guarded once', D,
          'divide(A, B, Return) :-\n    (   B=:=0\n    ->  throw(program_error(zero_division))\n    ;   Return is float(A)/float(B)\n    ).'),
    shapes_program(S),
    program_cocolog(S, TS),
    tp_clause(TS, 'safe(', SF),
    check('the right side of an and knows what its left side showed', SF,
          'safe(A, B, Return) :-\n    (   B=\\=0,\n        A//B>1\n    ->  Return=true\n    ;   Return=false\n    ).').

%% The clauses of the text from the line that begins with Start to the
%% first blank line after it.
tp_clause(Text, Start, Clause) :-
    atomic_list_concat(Lines, '\n', Text),
    append(_, [L|Rest], Lines),
    sub_atom(L, 0, _, _, Start), !,
    (   append(Body, [''|_], Rest) -> true ; Body = Rest ),
    atomic_list_concat([L|Body], '\n', Clause).

%% The Python text: the names, a loop, the helpers that keep the IR's
%% meaning where Python's is another.
python_text :-
    tp_section(python, 'the text'),
    calculator_program(C),
    findall(F-N, ( member(F, [add, remainder, power]),
                   program_python_name(C, F, N) ), Names),
    check('Python has none of these names', Names,
          [add-add, remainder-remainder, power-power]),
    program_python(C, T),
    tp_block(T, 'def power(', P),
    check('a loop is a while, an int result kept to 64 bits', P,
          'def power(base: int, exp: int) -> int:\n    if exp < 0:\n        raise ProgramError(\'negative_exponent\')\n    result = 1\n    i = 0\n    while i < exp:\n        result = _i(result * base)\n        i = _i(i + 1)\n    return result'),
    tp_block(T, 'def between(', B),
    check('an int beside a float is made a float', B,
          'def between(x: float, lo: int, hi: int) -> bool:\n    return x >= float(lo) and x <= float(hi)'),
    tp_block(T, 'def _quot(', Q),
    check('quot truncates where Python\'s // floors', Q,
          'def _quot(a, b):\n    if b == 0:\n        raise ProgramError(\'zero_division\')\n    q = abs(a) // abs(b)\n    return _i(q if (a < 0) == (b < 0) else -q)').

%% The C text: the names, a loop, the helpers that keep the IR's meaning
%% where C's is undefined.
c_text :-
    tp_section(c, 'the text'),
    calculator_program(C),
    findall(F-N, ( member(F, [add, remainder, power]),
                   program_c_name(C, F, N) ), Names),
    check('a name of C\'s library takes an underscore', Names,
          [add-add, remainder-remainder_, power-power]),
    program_c(C, T),
    tp_line_block(T, 'int64_t power(int64_t base, int64_t exp_)', P),
    check('a loop is a while; exp, math.h\'s, is exp_', P,
          'int64_t power(int64_t base, int64_t exp_)\n{\n    if (exp_ < 0) {\n        PG_raise("negative_exponent");\n    }\n    int64_t result = 1;\n    int64_t i = 0;\n    while (i < exp_) {\n        result = PG_mul(result, base);\n        i = PG_add(i, 1);\n    }\n    return result;\n}'),
    tp_line_block(T, 'int64_t gcd(int64_t a, int64_t b)', G),
    check('a variable a loop first sets is declared at the head', G,
          'int64_t gcd(int64_t a, int64_t b)\n{\n    int64_t t;\n    int64_t x = PG_abs(a);\n    int64_t y = PG_abs(b);\n    while (y != 0) {\n        t = PG_rem(x, y);\n        x = y;\n        y = t;\n    }\n    return x;\n}'),
    tp_block(T, 'static inline int64_t PG_rem(', R),
    check('rem of the least int by -1 is 0, never C\'s undefined %', R,
          'static inline int64_t PG_rem(int64_t a, int64_t b)\n{\n    if (b == 0)\n        PG_raise("zero_division");\n    if (b == -1)\n        return 0;\n    return a % b;\n}').

%% The lines of a text from the one that begins with Start to the first
%% blank line after it.
tp_block(Text, Start, Block) :-
    tp_clause(Text, Start, Block).

%% The same from the line that is Line, where a prototype begins with it.
tp_line_block(Text, Line, Block) :-
    atomic_list_concat(Lines, '\n', Text),
    append(_, [Line|Rest], Lines), !,
    (   append(Body, [''|_], Rest) -> true ; Body = Rest ),
    atomic_list_concat([Line|Body], '\n', Block).

%% A program that fails the check is written by no writer.
refusal(Target) :-
    tp_section(Target, 'a program that fails the check'),
    Bad = program(t, [function(f, [param(a, int)], int, [return(var(b))])]),
    catch(( program_source(Target, Bad, _), E = none ), error(E0, _), E = E0),
    check('the writer refuses it, naming the errors', E,
          invalid_program([undefined(f, b)])),
    program_run(Target, Bad, [1-call(f, [1])], R),
    check('a run of it says the check failed', R, failed(check, [undefined(f, b)])).

%% A name both languages have: a function float, a parameter float. Each
%% writer renames what its language has, and the program still means what
%% the reference says.
names(Target) :-
    tp_section(Target, 'a name the language has'),
    P = program(t, [function(float, [param(n, int)], float, [return(unary(float, var(n)))]),
                    function(int, [param(float, int)], float,
                             [assign(abs, unary(abs, var(float))),
                              return(call(float, [var(abs)]))])]),
    program_check(P, E),
    check('the program passes the check', E, []),
    (   tp_here(Target)
    ->  Calls = [1-call(float, [2]), 2-call(int, [-3]), 3-call(int, [-9223372036854775808])],
        program_run(Target, P, Calls, R),
        findall(I-W, ( member(I-call(F, A), Calls), program_call(P, F, A, W) ), Want),
        check('the written program gives the reference\'s outcomes', R, outcomes(Want))
    ;   tp_absent(Target)
    ).

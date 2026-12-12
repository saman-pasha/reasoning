%% coding/programs/shapes.pl -- the constructs the calculator does not use.
%%
%%     shapes_program(-Program)
%%     shapes_case(?Id, ?Function, ?Args, ?Outcome)
%%     shapes_domain(?Function, ?Sets)
%%
%% A second program of coding/ir/program.pl's terms, written for the
%% shapes of code a writer must get right and the calculator has not: a
%% function of type none called for its effect (double calls check_pos),
%% an if inside a loop whose branches both go on (collatz), a return
%% inside a loop (root), a loop inside a loop (tri), two ifs one after
%% the other that both go on (pick), not, or and a comparison of floats
%% (implies, near), an int and a float added (mixed) and compared (below,
%% level: the int made a float first, so 2^63 - 1 is not below 2^63.0 and
%% 2^53 + 1 is level with 2^53.0), an int assigned to a float variable
%% (widen), and an `and' whose right side would raise
%% where its left side is false (safe: b != 0 and a quot b > 1 is false
%% for b = 0, never zero_division), and a not of a test that may raise
%% (no_factor: not (n rem d != 0), which the Cocolog writer through
%% reasoning 2.3.0 laid out as `\+ (guard), test', the \+ over the guard
%% alone -- found by coding/plan/'s `all' template, 2.4.0).
%%
%% shapes_domain/2 names, for each argument, the set of program_values/2
%% (coding/ir/program.pl) the agreement over many inputs takes it from.

shapes_program(program(shapes, [
    function(check_pos, [param(a, int)], none,
             [if(binary(lt, var(a), int(0)), [raise(negative)], []), return]),
    function(double, [param(a, int)], int,
             [do(call(check_pos, [var(a)])), return(binary(mul, var(a), int(2)))]),
    function(collatz, [param(n, int)], int,
             [if(binary(lt, var(n), int(1)), [raise(not_positive)], []),
              assign(steps, int(0)),
              while(binary(ne, var(n), int(1)),
                    [if(binary(eq, binary(rem, var(n), int(2)), int(0)),
                        [assign(n, binary(quot, var(n), int(2)))],
                        [assign(n, binary(add, binary(mul, int(3), var(n)), int(1)))]),
                     assign(steps, binary(add, var(steps), int(1)))]),
              return(var(steps))]),
    function(implies, [param(a, bool), param(b, bool)], bool,
             [return(binary(or, unary(not, var(a)), var(b)))]),
    function(near, [param(x, float), param(y, float)], bool,
             [return(binary(le, unary(abs, binary(sub, var(x), var(y))), float(0.001)))]),
    function(mixed, [param(a, int), param(x, float)], float,
             [return(binary(add, var(a), var(x)))]),
    function(widen, [param(a, int)], float,
             [assign(x, float(0.5)), assign(x, var(a)), return(var(x))]),
    function(safe, [param(a, int), param(b, int)], bool,
             [return(binary(and, binary(ne, var(b), int(0)),
                                 binary(gt, binary(quot, var(a), var(b)), int(1))))]),
    function(root, [param(n, int)], int,
             [assign(i, int(0)),
              while(binary(le, var(i), var(n)),
                    [if(binary(gt, binary(mul, var(i), var(i)), var(n)),
                        [return(binary(sub, var(i), int(1)))], []),
                     assign(i, binary(add, var(i), int(1)))]),
              return(int(-1))]),
    function(tri, [param(n, int)], int,
             [assign(s, int(0)), assign(i, int(0)),
              while(binary(lt, var(i), var(n)),
                    [assign(j, int(0)),
                     while(binary(lt, var(j), var(i)),
                           [assign(s, binary(add, var(s), int(1))),
                            assign(j, binary(add, var(j), int(1)))]),
                     assign(i, binary(add, var(i), int(1)))]),
              return(var(s))]),
    function(below, [param(a, int), param(x, float)], bool,
             [return(binary(lt, var(a), var(x)))]),
    function(level, [param(a, int), param(x, float)], bool,
             [return(binary(eq, var(a), var(x)))]),
    function(pick, [param(c, bool), param(a, int), param(b, int)], int,
             [if(var(c), [assign(r, var(a))], [assign(r, var(b))]),
              if(binary(gt, var(r), int(100)), [assign(r, int(100))], []),
              return(var(r))]),
    function(no_factor, [param(n, int), param(d, int)], bool,
             [if(unary(not, binary(ne, binary(rem, var(n), var(d)), int(0))),
                 [return(bool(false))], []),
              return(bool(true))])
])).
shapes_case(1, double, [21], value(42)).
shapes_case(2, double, [-1], raised(negative)).
shapes_case(3, double, [4611686018427387904], raised(int_overflow)).
shapes_case(4, collatz, [27], value(111)).
shapes_case(5, collatz, [1], value(0)).
shapes_case(6, collatz, [0], raised(not_positive)).
shapes_case(7, implies, [true, false], value(false)).
shapes_case(8, implies, [false, false], value(true)).
shapes_case(9, near, [1.0, 1.0005], value(true)).
shapes_case(10, near, [1.0, 1.01], value(false)).
shapes_case(11, mixed, [1, 0.5], value(1.5)).
shapes_case(12, widen, [3], value(3.0)).
shapes_case(13, safe, [5, 0], value(false)).
shapes_case(14, safe, [5, 2], value(true)).
shapes_case(15, safe, [-9223372036854775808, -1], raised(int_overflow)).
shapes_case(16, root, [10], value(3)).
shapes_case(17, root, [-3], value(-1)).
shapes_case(18, tri, [5], value(10)).
shapes_case(19, pick, [true, 200, 1], value(100)).
shapes_case(20, pick, [false, 200, 1], value(1)).
shapes_case(21, below, [9223372036854775807, 9223372036854775808.0], value(false)).
shapes_case(22, level, [9007199254740993, 9007199254740992.0], value(true)).
shapes_case(23, below, [-3, -2.25], value(true)).
shapes_case(24, no_factor, [9, 3], value(false)).
shapes_case(25, no_factor, [9, 2], value(true)).
shapes_case(26, no_factor, [9, 0], raised(zero_division)).

shapes_domain(double, [int]).
shapes_domain(collatz, [small]).
shapes_domain(implies, [bool, bool]).
shapes_domain(near, [float, float]).
shapes_domain(mixed, [int, float]).
shapes_domain(widen, [int]).
shapes_domain(safe, [int, int]).
shapes_domain(root, [small]).
shapes_domain(tri, [small]).
shapes_domain(below, [int, float]).
shapes_domain(level, [int, float]).
shapes_domain(pick, [bool, int, int]).
shapes_domain(no_factor, [int, small]).

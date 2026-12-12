%% coding/programs/calculator.pl -- the first program written as IR alone.
%%
%%     calculator_program(-Program)
%%     calculator_case(?Id, ?Function, ?Args, ?Outcome)
%%     calculator_domain(?Function, ?Sets)
%%
%% A calculator, as coding/ir/program.pl's terms: no language model wrote
%% any of it, and no target language is named in it. Each writer of
%% coding/compiler/ makes it a program of its language, and each case
%% below must come out the same from coding/ir/program.pl's reference
%% (program_call/4) and from every writer's program (test/program.pl).
%%
%% It is wider than four operations so that it uses every construct: a
%% loop (power, sum_to), an if whose branches both go on and meet again
%% (clamp), calls of one function by another (average, percent), a bool
%% result (is_even), int and float together (scale), and each kind of
%% raise -- int_overflow, float_overflow, zero_division and two of the
%% program's own (negative_exponent, empty_range).
%%
%% calculator_domain/2 names, for each argument, the set of
%% program_values/2 (coding/ir/program.pl) the agreement over many inputs
%% takes it from.

calculator_program(program(calculator, [
    function(add, [param(a, int), param(b, int)], int,
             [return(binary(add, var(a), var(b)))]),
    function(subtract, [param(a, int), param(b, int)], int,
             [return(binary(sub, var(a), var(b)))]),
    function(multiply, [param(a, int), param(b, int)], int,
             [return(binary(mul, var(a), var(b)))]),
    function(divide, [param(a, int), param(b, int)], float,
             [if(binary(eq, var(b), int(0)), [raise(zero_division)], []),
              return(binary(div, var(a), var(b)))]),
    function(quotient, [param(a, int), param(b, int)], int,
             [return(binary(quot, var(a), var(b)))]),
    function(remainder, [param(a, int), param(b, int)], int,
             [return(binary(rem, var(a), var(b)))]),
    function(negate, [param(a, int)], int,
             [return(unary(neg, var(a)))]),
    function(power, [param(base, int), param(exp, int)], int,
             [if(binary(lt, var(exp), int(0)), [raise(negative_exponent)], []),
              assign(result, int(1)),
              assign(i, int(0)),
              while(binary(lt, var(i), var(exp)),
                    [assign(result, binary(mul, var(result), var(base))),
                     assign(i, binary(add, var(i), int(1)))]),
              return(var(result))]),
    function(gcd, [param(a, int), param(b, int)], int,
             [assign(x, unary(abs, var(a))),
              assign(y, unary(abs, var(b))),
              while(binary(ne, var(y), int(0)),
                    [assign(t, binary(rem, var(x), var(y))),
                     assign(x, var(y)),
                     assign(y, var(t))]),
              return(var(x))]),
    function(maximum, [param(a, int), param(b, int)], int,
             [if(binary(ge, var(a), var(b)), [return(var(a))], [return(var(b))])]),
    function(average, [param(a, int), param(b, int)], float,
             [return(call(divide, [binary(add, var(a), var(b)), int(2)]))]),
    function(percent, [param(part, int), param(whole, int)], float,
             [return(call(divide, [binary(mul, var(part), int(100)), var(whole)]))]),
    function(is_even, [param(n, int)], bool,
             [return(binary(eq, binary(rem, var(n), int(2)), int(0)))]),
    function(sign, [param(n, int)], int,
             [if(binary(gt, var(n), int(0)), [return(int(1))], []),
              if(binary(lt, var(n), int(0)), [return(int(-1))], []),
              return(int(0))]),
    function(clamp, [param(x, int), param(lo, int), param(hi, int)], int,
             [if(binary(gt, var(lo), var(hi)), [raise(empty_range)], []),
              assign(r, var(x)),
              if(binary(lt, var(r), var(lo)), [assign(r, var(lo))], []),
              if(binary(gt, var(r), var(hi)), [assign(r, var(hi))], []),
              return(var(r))]),
    function(sum_to, [param(n, int)], int,
             [assign(total, int(0)),
              assign(i, int(1)),
              while(binary(le, var(i), var(n)),
                    [assign(total, binary(add, var(total), var(i))),
                     assign(i, binary(add, var(i), int(1)))]),
              return(var(total))]),
    function(scale, [param(x, float), param(k, int)], float,
             [return(binary(mul, var(x), var(k)))]),
    function(to_int, [param(x, float)], int,
             [return(unary(trunc, var(x)))]),
    function(between, [param(x, float), param(lo, int), param(hi, int)], bool,
             [return(binary(and, binary(ge, var(x), var(lo)), binary(le, var(x), var(hi))))])
])).

calculator_case(1, add, [2, 3], value(5)).
calculator_case(2, add, [9223372036854775807, 1], raised(int_overflow)).
calculator_case(3, subtract, [10, 15], value(-5)).
calculator_case(4, multiply, [-4, 6], value(-24)).
calculator_case(5, multiply, [4294967296, 4294967296], raised(int_overflow)).
calculator_case(6, divide, [7, 2], value(3.5)).
calculator_case(7, divide, [6, 3], value(2.0)).
calculator_case(8, divide, [1, 0], raised(zero_division)).
calculator_case(9, quotient, [-7, 2], value(-3)).
calculator_case(10, quotient, [7, 0], raised(zero_division)).
calculator_case(11, quotient, [-9223372036854775808, -1], raised(int_overflow)).
calculator_case(12, remainder, [-7, 2], value(-1)).
calculator_case(13, remainder, [-9223372036854775808, -1], value(0)).
calculator_case(14, negate, [-9223372036854775808], raised(int_overflow)).
calculator_case(15, power, [2, 10], value(1024)).
calculator_case(16, power, [2, 62], value(4611686018427387904)).
calculator_case(17, power, [2, 63], raised(int_overflow)).
calculator_case(18, power, [3, -1], raised(negative_exponent)).
calculator_case(19, power, [5, 0], value(1)).
calculator_case(20, gcd, [12, 18], value(6)).
calculator_case(21, gcd, [-12, 18], value(6)).
calculator_case(22, gcd, [0, 0], value(0)).
calculator_case(23, gcd, [-9223372036854775808, 2], raised(int_overflow)).
calculator_case(24, maximum, [3, 9], value(9)).
calculator_case(25, average, [3, 4], value(3.5)).
calculator_case(26, average, [9223372036854775807, 1], raised(int_overflow)).
calculator_case(27, percent, [1, 3], value(33.333333333333336)).
calculator_case(28, percent, [5, 0], raised(zero_division)).
calculator_case(29, is_even, [4], value(true)).
calculator_case(30, is_even, [-7], value(false)).
calculator_case(31, sign, [-5], value(-1)).
calculator_case(32, sign, [0], value(0)).
calculator_case(33, clamp, [15, 0, 10], value(10)).
calculator_case(34, clamp, [-3, 0, 10], value(0)).
calculator_case(35, clamp, [4, 0, 10], value(4)).
calculator_case(36, clamp, [4, 10, 0], raised(empty_range)).
calculator_case(37, sum_to, [100], value(5050)).
calculator_case(38, sum_to, [0], value(0)).
calculator_case(39, scale, [1.5, 3], value(4.5)).
calculator_case(40, scale, [1.0e308, 10], raised(float_overflow)).
calculator_case(41, to_int, [-3.7], value(-3)).
calculator_case(42, to_int, [1.0e19], raised(int_overflow)).
calculator_case(43, between, [2.5, 1, 3], value(true)).
calculator_case(44, between, [-0.5, 0, 3], value(false)).

calculator_domain(add, [int, int]).
calculator_domain(subtract, [int, int]).
calculator_domain(multiply, [int, int]).
calculator_domain(divide, [int, int]).
calculator_domain(quotient, [int, int]).
calculator_domain(remainder, [int, int]).
calculator_domain(negate, [int]).
calculator_domain(power, [int, small]).
calculator_domain(gcd, [int, int]).
calculator_domain(maximum, [int, int]).
calculator_domain(average, [int, int]).
calculator_domain(percent, [int, int]).
calculator_domain(is_even, [int]).
calculator_domain(sign, [int]).
calculator_domain(clamp, [small, small, small]).
calculator_domain(sum_to, [small]).
calculator_domain(scale, [float, int]).
calculator_domain(to_int, [float]).
calculator_domain(between, [float, small, small]).


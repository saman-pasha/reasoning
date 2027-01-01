%% coding/plan/tasks.pl -- tasks in words, each with outcomes the model
%% never saw.
%%
%%     plan_task(?Id, ?Function, ?Text, ?Cases)
%%     plan_task_check(+Program, +Id, -Wrong)
%%
%% Each task names its function, the parameters in order with their
%% types, the result's type and the errors, as a person who asks for a
%% function says them; Cases are Args-Outcome, worked out by plain
%% arithmetic apart from the model and from coding/ir/program.pl (the
%% edges of 64 bits among them: 21! and fib(93) are past an int, and
%% isqrt(2^63 - 1) asks a formula that does not square past it). A task
%% says the size of its inputs where the whole type is too much for it
%% (since 2.5.0). count_divisors: at most 10^9 (2^9 * 5^9, with 100
%% divisors; 999 999 937 is the greatest prime below it): asked for every
%% int, the model thought to its limit twice, as no computation of the
%% kinds reaches the factors of 2^53 + 1 in a million steps.
%% count_primes: at most 1000 (168 primes below it): with no array there
%% is no sieve, and a million steps count the primes below some thousands;
%% asked for every int, the model gave a max of its own once (2000), and
%% once an example, 10 000, past a million steps.
%% THE STRING TASKS (since 2.6.0) come next: reverse_string to
%% calculate, a calculator of a text such as "12+30", the one the first
%% demonstration of 2.5.0 could not ask (it had no strings, so its
%% operator was a number code). caesar's k may be 2^63 - 1, which wraps
%% to 7 and overflows where k is added before it is reduced; to_binary
%% of 2^63 - 1 is 63 ones. A "..." in this file is a string.
%% THE LIST TASKS (since 2.7.0) come after them: running_max to
%% join_words, then btree_levels, a B-Tree of CLRS's insertion given level
%% by level (a form that names no node index, so that any layout of the
%% nodes gives it). Their outcomes were worked out by a plain Python
%% program apart from the IR (its B-Tree the textbook's, with nodes as
%% objects).
%% stable_sort, the last, sorts names by their scores and keeps the order of
%% equal ones.
%% plan_task_check/3 runs a planned program on a task's cases by the IR's
%% reference: Wrong is each Args-Said-Got where they differ, a float the
%% same within a billionth of its size (in a list too), or no_function(F) where the
%% program has no function of the task's name.

:- use_module('coding/ir/program.pl').

:- set_prolog_flag(double_quotes, string).

plan_task(factorial, factorial,
    'factorial(n: int) -> int: the factorial of n, 1 * 2 * ... * n, where the factorial of 0 is 1. Raise negative_input when n is negative.',
    [[0]-value(1), [1]-value(1), [5]-value(120), [20]-value(2432902008176640000),
     [21]-raised(int_overflow), [-1]-raised(negative_input)]).
plan_task(gcd, gcd,
    'gcd(a: int, b: int) -> int: the greatest common divisor of the absolute values of a and b; gcd(0, 0) is 0.',
    [[12, 18]-value(6), [0, 5]-value(5), [-4, 6]-value(2), [0, 0]-value(0), [17, 5]-value(1),
     [9223372036854775807, 0]-value(9223372036854775807)]).
plan_task(is_prime, is_prime,
    'is_prime(n: int) -> bool: true when n is a prime number. Numbers less than 2 are not prime.',
    [[2]-value(true), [3]-value(true), [17]-value(true), [97]-value(true), [0]-value(false),
     [1]-value(false), [-7]-value(false), [9]-value(false), [91]-value(false)]).
plan_task(digit_sum, digit_sum,
    'digit_sum(n: int) -> int: the sum of the decimal digits of the absolute value of n.',
    [[0]-value(0), [12345]-value(15), [-909]-value(18), [9223372036854775807]-value(88)]).
plan_task(collatz_steps, collatz_steps,
    'collatz_steps(n: int) -> int: how many steps take n to 1, where a step makes an even number half of it and an odd number three times it plus one. Raise not_positive when n is less than 1.',
    [[1]-value(0), [6]-value(8), [27]-value(111), [0]-raised(not_positive)]).
plan_task(count_divisors, count_divisors,
    'count_divisors(n: int) -> int: how many positive integers divide n exactly, for n at most 1000000000. Raise not_positive when n is less than 1.',
    [[1]-value(1), [7]-value(2), [12]-value(6), [36]-value(9), [0]-raised(not_positive),
     [1000000000]-value(100), [999999937]-value(2)]).
plan_task(fibonacci, fibonacci,
    'fibonacci(n: int) -> int: the n-th Fibonacci number, where fibonacci(0) is 0 and fibonacci(1) is 1. Raise negative_input when n is negative.',
    [[0]-value(0), [1]-value(1), [10]-value(55), [50]-value(12586269025),
     [92]-value(7540113804746346429), [93]-raised(int_overflow), [-1]-raised(negative_input)]).
plan_task(power, power,
    'power(base: int, exp: int) -> int: base raised to the power exp, where any base to the power 0 is 1. Raise negative_exponent when exp is negative.',
    [[2, 10]-value(1024), [-3, 3]-value(-27), [5, 0]-value(1), [0, 0]-value(1),
     [2, 62]-value(4611686018427387904), [2, 63]-raised(int_overflow), [2, -1]-raised(negative_exponent)]).
plan_task(to_fahrenheit, to_fahrenheit,
    'to_fahrenheit(c: float) -> float: the temperature c in degrees Celsius, in degrees Fahrenheit.',
    [[0.0]-value(32.0), [100.0]-value(212.0), [-40.0]-value(-40.0), [37.0]-value(98.6)]).
plan_task(range_mean, range_mean,
    'range_mean(a: int, b: int) -> float: the mean of the integers from a to b, both included. Raise empty_range when a is greater than b.',
    [[1, 4]-value(2.5), [3, 3]-value(3.0), [-2, 2]-value(0.0), [5, 4]-raised(empty_range)]).
plan_task(digital_root, digital_root,
    'digital_root(n: int) -> int: the digit sum of n, taken again and again until one digit is left. Raise negative_input when n is negative.',
    [[0]-value(0), [9]-value(9), [38]-value(2), [123456789]-value(9), [-5]-raised(negative_input)]).
plan_task(smallest_divisor, smallest_divisor,
    'smallest_divisor(n: int) -> int: the least integer greater than 1 that divides n exactly. Raise too_small when n is less than 2.',
    [[15]-value(3), [17]-value(17), [2]-value(2), [49]-value(7), [1]-raised(too_small)]).
plan_task(is_perfect, is_perfect,
    'is_perfect(n: int) -> bool: true when n is a perfect number, the sum of its positive divisors less than n. A number less than 1 is not perfect.',
    [[6]-value(true), [28]-value(true), [496]-value(true), [12]-value(false), [1]-value(false), [0]-value(false)]).
plan_task(leap_year, leap_year,
    'leap_year(y: int) -> bool: true when y is a leap year of the Gregorian calendar.',
    [[2000]-value(true), [1900]-value(false), [2024]-value(true), [2023]-value(false), [1600]-value(true)]).
plan_task(triangle_kind, triangle_kind,
    'triangle_kind(a: int, b: int, c: int) -> int: 0 when the three lengths make no triangle (a length that is not positive, or a length that is not less than the sum of the other two), else 1 for an equilateral triangle, 2 for an isosceles one, and 3 for a scalene one.',
    [[3, 3, 3]-value(1), [3, 3, 5]-value(2), [5, 3, 3]-value(2), [3, 4, 5]-value(3),
     [1, 2, 3]-value(0), [0, 1, 1]-value(0)]).
plan_task(count_bits, count_bits,
    'count_bits(n: int) -> int: how many 1 bits the binary form of n has. Raise negative_input when n is negative.',
    [[0]-value(0), [7]-value(3), [255]-value(8), [1024]-value(1), [9223372036854775807]-value(63),
     [-1]-raised(negative_input)]).
plan_task(reverse_digits, reverse_digits,
    'reverse_digits(n: int) -> int: the number whose decimal digits are those of n in the opposite order (1200 gives 21). Raise negative_input when n is negative.',
    [[1200]-value(21), [12345]-value(54321), [0]-value(0), [7]-value(7),
     [9223372036854775807]-value(7085774586302733229), [1999999999999999999]-raised(int_overflow),
     [-3]-raised(negative_input)]).
plan_task(isqrt, isqrt,
    'isqrt(n: int) -> int: the greatest integer whose square is not greater than n. Raise negative_input when n is negative.',
    [[0]-value(0), [15]-value(3), [16]-value(4), [9223372036854775807]-value(3037000499),
     [-1]-raised(negative_input)]).
plan_task(binomial, binomial,
    'binomial(n: int, k: int) -> int: the number of ways to choose k things from n things; it is 0 when k is greater than n. Raise negative_input when n or k is negative.',
    [[5, 2]-value(10), [10, 0]-value(1), [3, 5]-value(0), [60, 30]-value(118264581564861424),
     [-1, 0]-raised(negative_input)]).
plan_task(compound, compound,
    'compound(principal: float, rate: float, years: int) -> float: the money after the given number of years at the given yearly rate of interest, compounded once a year. Raise negative_years when years is negative.',
    [[1000.0, 0.05, 10]-value(1628.894626777442), [100.0, 0.0, 5]-value(100.0), [100.0, 0.1, 0]-value(100.0),
     [1.0, 1.0, 10]-value(1024.0), [1.0, 0.5, -1]-raised(negative_years)]).
plan_task(count_primes, count_primes,
    'count_primes(n: int) -> int: how many prime numbers are less than n, for n at most 1000.',
    [[10]-value(4), [2]-value(0), [3]-value(1), [100]-value(25), [0]-value(0),
     [1000]-value(168)]).

plan_task(reverse_string, reverse_string,
    'reverse_string(s: string) -> string: the characters of s in the opposite order.',
    [["abc"]-value("cba"), [""]-value(""), ["a"]-value("a"), ["héllo"]-value("olléh"),
     ["日本😀"]-value("😀本日")]).
plan_task(count_vowels, count_vowels,
    'count_vowels(s: string) -> int: how many characters of s are one of a, e, i, o, u, A, E, I, O, U.',
    [["Hello World"]-value(3), [""]-value(0), ["AEIOUaeiou"]-value(10), ["rhythm"]-value(0),
     ["éa"]-value(1)]).
plan_task(is_palindrome, is_palindrome,
    'is_palindrome(s: string) -> bool: true when s reads the same from its end as from its start, each character as it is (a capital and a space count).',
    [["racecar"]-value(true), ["abba"]-value(true), ["ab"]-value(false), [""]-value(true),
     ["a"]-value(true), ["Aa"]-value(false)]).
plan_task(word_count, word_count,
    'word_count(s: string) -> int: how many words s has, a word being a run of characters none of which is a space (the character \' \').',
    [["hello world"]-value(2), [""]-value(0), ["  a  b  "]-value(2), ["one"]-value(1),
     [" "]-value(0)]).
plan_task(caesar, caesar,
    'caesar(s: string, k: int) -> string: s with each letter a to z moved k places forward in the alphabet, from z back to a, and each letter A to Z the same; every other character stays as it is. k can be any int, negative too.',
    [["abc", 1]-value("bcd"), ["xyz", 3]-value("abc"), ["Hello, World!", 13]-value("Uryyb, Jbeyq!"),
     ["abc", -1]-value("zab"), ["abc", 26]-value("abc"), ["a", 9223372036854775807]-value("h")]).
plan_task(to_binary, to_binary,
    'to_binary(n: int) -> string: the binary digits of n, with no leading zero ("0" for 0). Raise negative_input when n is negative.',
    [[0]-value("0"), [5]-value("101"), [255]-value("11111111"),
     [9223372036854775807]-value("111111111111111111111111111111111111111111111111111111111111111"),
     [-1]-raised(negative_input)]).
plan_task(calculate, calculate,
    'calculate(expression: string) -> int: the value of a text A op B with no spaces, where A and B are integers in decimal (each may have a - first) and op is one of + - * /, the first of these four after the first character; / is an integer division that truncates toward zero. Raise no_operator when the text has no operator after its first character, not_a_number when A or B is not an integer, zero_division for a division by 0, and int_overflow when a number or the value is past 64 bits.',
    [["12+30"]-value(42), ["-5-3"]-value(-8), ["6*7"]-value(42), ["7/2"]-value(3),
     ["-7/2"]-value(-3), ["7/0"]-raised(zero_division), ["42"]-raised(no_operator),
     ["4*x"]-raised(not_a_number), ["9223372036854775807+1"]-raised(int_overflow)]).

plan_task(running_max, running_max,
    'running_max(xs: list(int)) -> list(int): the list whose element at index i is the greatest of the elements of xs from index 0 to index i.',
    [[[]]-value([]), [[3, 1, 4, 1, 5]]-value([3, 3, 4, 4, 5]), [[-2, -5]]-value([-2, -2]), [[7]]-value([7])]).
plan_task(second_largest, second_largest,
    'second_largest(xs: list(int)) -> int: the greatest element of xs that is less than the greatest element of xs. Raise too_few when xs has fewer than two different values.',
    [[[3, 1, 4, 1, 5]]-value(4), [[5, 5, 4]]-value(4), [[2, 2]]-raised(too_few), [[]]-raised(too_few),
     [[-1, -9223372036854775808]]-value(-9223372036854775808)]).
plan_task(merge_sorted, merge_sorted,
    'merge_sorted(a: list(int), b: list(int)) -> list(int): the elements of a and of b together, in ascending order, where a and b are each in ascending order; a value in both stays twice.',
    [[[1, 4, 9], [2, 3, 10]]-value([1, 2, 3, 4, 9, 10]), [[], [1]]-value([1]), [[], []]-value([]),
     [[1, 1], [1]]-value([1, 1, 1]), [[-5, 0], []]-value([-5, 0])]).
plan_task(transpose, transpose,
    'transpose(m: list(list(int))) -> list(list(int)): the rows of m made its columns, so that the element at [j][i] of the result is the element at [i][j] of m; m with no rows, or with rows of no elements, gives []. Raise ragged when the rows of m do not all have one length.',
    [[[[1, 2, 3], [4, 5, 6]]]-value([[1, 4], [2, 5], [3, 6]]), [[]]-value([]), [[[1], [2]]]-value([[1, 2]]),
     [[[1, 2], [3]]]-raised(ragged), [[[]]]-value([])]).
plan_task(word_lengths, word_lengths,
    'word_lengths(words: list(string)) -> list(int): the number of characters of each string of words, in order.',
    [[["tree", "a", ""]]-value([4, 1, 0]), [[]]-value([]), [["héllo", "😀"]]-value([5, 1]),
     [["a b", " "]]-value([3, 1])]).
plan_task(binary_search, binary_search,
    'binary_search(xs: list(int), x: int) -> int: the index of x in xs, where xs is in ascending order, has no value twice and has at most 100000 elements; -1 when x is not in xs.',
    [[[1, 3, 5, 7], 5]-value(2), [[1, 3, 5, 7], 4]-value(-1), [[], 1]-value(-1), [[2], 2]-value(0),
     [[-9223372036854775808, 0, 9223372036854775807], 9223372036854775807]-value(2),
     [[1, 3, 5, 7], 1]-value(0), [[1, 3, 5, 7], 8]-value(-1)]).
plan_task(join_words, join_words,
    'join_words(words: list(string), sep: string) -> string: the strings of words in order, with sep between each two of them.',
    [[["a", "b", "c"], ", "]-value("a, b, c"), [[], "-"]-value(""), [["x"], "-"]-value("x"),
     [["", ""], "+"]-value("+")]).
plan_task(btree_levels, btree_levels,
    'btree_levels(keys: list(int), t: int) -> list(list(list(int))): insert the keys, in their order, into a B-Tree of minimum degree t that is empty at the start, and give the tree level by level: the first level holds the root, and each level is the list of its nodes from left to right, each node the list of its keys in ascending order. Insert by the algorithm of Cormen et al. (CLRS): a node is full when it has 2t - 1 keys; before the insertion goes down into a full node (the root too), that node is split: its median key goes up into its parent (a full root gets a new root above it), the keys less than the median stay in the node, and the keys greater than the median go into a new node at its right. A key that is already in the tree leaves the tree as it is. The empty tree has no levels ([]). keys has at most 100 keys. Raise invalid_degree when t is less than 2.',
    [[[], 2]-value([]),
     [[1, 2, 3, 4, 5], 2]-value([[[2]], [[1], [3, 4, 5]]]),
     [[10, 20, 30, 40, 50, 60, 70, 80, 90], 2]-value([[[40]], [[20], [60]], [[10], [30], [50], [70, 80, 90]]]),
     [[1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20], 3]-value([[[9]], [[3, 6], [12, 15]], [[1, 2], [4, 5], [7, 8], [10, 11], [13, 14], [16, 17, 18, 19, 20]]]),
     [[5, 3, 5, 1], 2]-value([[[1, 3, 5]]]),
     [[10, 9, 8, 7, 6, 5, 4, 3, 2, 1], 2]-value([[[7]], [[3, 5], [9]], [[1, 2], [4], [6], [8], [10]]]),
     [[31, 93, 58, 23, 85, 50, 15, 77, 42, 7, 69, 34, 96, 61, 26, 88, 53, 18, 80, 45, 10, 72, 37, 2, 64, 29, 91, 56, 21, 83, 48, 13, 75, 40, 5, 67, 32, 94, 59, 24], 2]-value([[[58]], [[15, 31], [85]], [[7], [23], [37, 42, 50], [64, 69, 77], [93]], [[2, 5], [10, 13], [18, 21], [24, 26, 29], [32, 34], [40], [45, 48], [53, 56], [59, 61], [67], [72, 75], [80, 83], [88, 91], [94, 96]]]),
     [[31, 93, 58, 23, 85, 50, 15, 77, 42, 7, 69, 34, 96, 61, 26, 88, 53, 18, 80, 45, 10, 72, 37, 2, 64, 29, 91, 56, 21, 83, 48, 13, 75, 40, 5, 67, 32, 94, 59, 24], 3]-value([[[45]], [[10, 18, 31], [58, 72, 85]], [[2, 5, 7], [13, 15], [21, 23, 24, 26, 29], [32, 34, 37, 40, 42], [48, 50, 53, 56], [59, 61, 64, 67, 69], [75, 77, 80, 83], [88, 91, 93, 94, 96]]]),
     [[1], 1]-raised(invalid_degree)]).

plan_task(stable_sort, stable_sort,
    'stable_sort(names: list(string), scores: list(int)) -> list(string): the names in the order of their scores from greatest to least; names whose scores are equal keep the order they have in names.',
    [[["bob", "alice", "carol", "dave"], [10, 10, 5, 20]]-value(["dave", "bob", "alice", "carol"]),
     [["a", "b", "c", "d"], [1, 1, 1, 1]]-value(["a", "b", "c", "d"]),
     [["z", "a", "m"], [0, 0, 0]]-value(["z", "a", "m"]),
     [["x", "y"], [-5, -10]]-value(["x", "y"]),
     [["a", "b", "c", "d", "e"], [2, 3, 2, 3, 2]]-value(["b", "d", "a", "c", "e"]),
     [["only"], [0]]-value(["only"]),
     [["a", "b", "c", "d", "e", "f"], [1, 2, 1, 2, 1, 2]]-value(["b", "d", "f", "a", "c", "e"])]).

plan_task_check(Program, Id, Wrong) :-
    plan_task(Id, F, _, Cases),
    (   program_signature(Program, F, _, _)
    ->  findall(Args-Said-Got,
                ( member(Args-Said, Cases),
                  program_call(Program, F, Args, [steps(5000000)], Got),
                  \+ plt_same(Said, Got) ),
                Wrong)
    ;   Wrong = [no_function(F)]
    ).

plt_same(raised(K), raised(K)).
plt_same(value(A), value(B)) :-
    plt_same_value(A, B).

%% A float the same within a billionth of its size (of 0, within a
%% billionth), in a list too.
plt_same_value(A, B) :- A == B, !.
plt_same_value(A, B) :-
    number(A), number(B), !,
    ( float(A) -> true ; float(B) ),                 % two ints are one value or two
    ( A =:= 0 -> M = 1.0 ; M is max(abs(A), abs(B)) ),
    catch(abs(A - B) =< 1.0e-9 * M, error(evaluation_error(_), _), fail).
plt_same_value(A, B) :-
    is_list(A), is_list(B),
    maplist(plt_same_value, A, B).

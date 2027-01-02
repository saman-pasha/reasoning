%% coding/bench/facts/controls.pl -- small tasks whose answers are known, for the test of
%% the judge and of the runner (test.pl). None of them is a task of the benchmark.
%%
%%     fc_control(Name, Params, Returns, Errors, Text, Examples, Hidden, Facts, Programs)
%%     fc_wrong(Name, Lang, Part, Instead, Status, Words)
%%
%% Together their signatures have each type, as a parameter and as a result. Facts is a
%% reply of a model to bugyguard's question, Programs are replies of a model that writes the
%% program itself. fc_wrong/6 makes a wrong program of a right one: Part becomes Instead,
%% and the judge must answer with Status and say Words.

fc_control(shelf_label, [words-'list(string)', width-int], string, [empty_list],
    'The first width characters of each word of words (the whole word where it is shorter), one after the other. words has 0 to 20 texts of 0 to 12 characters, and width is from 1 to 9. It raises empty_list when words is empty.',
    [[['ab', 'cde'], 2]-abcd, [[x], 3]-x, [[], 2]-raises(empty_list)],
    [[[abc, '', 'é日'], 1]-'aé', [[hello, world], 4]-hellworl, [[], 1]-raises(empty_list), [['', ''], 3]-'', [['"\\', '?'], 2]-'"\\?'],
    'DEFINITION: shelf_label(words, width) is the text of substring(words[i], 0, if len(words[i]) < width then len(words[i]) else width) for i from 0 to len(words) - 1.\nRANGE: width is from 1 to 9.\nREFUSES: it raises empty_list when len(words) == 0.\nFACT: shelf_label(["ab", "cde"], 2) is "abcd".\nFACT: shelf_label(["x"], 3) is "x".\nFACT: shelf_label(["", "q"], 1) is "q".\nFACT: shelf_label([], 2) raises empty_list.\n',
    [python-'def shelf_label(words, width):\n    if not words:\n        raise ValueError("empty_list")\n    return "".join(w[:width] for w in words)\n',
     c-'#include "task.h"\n#include <stdlib.h>\nStr shelf_label(StrList words, int64_t width)\n{\n    if (words.n == 0) fail("empty_list");\n    int64_t n = 0, k = 0;\n    for (int64_t i = 0; i < words.n; i++) n += words.v[i].n;\n    int32_t *c = malloc((n + 1) * sizeof *c);\n    for (int64_t i = 0; i < words.n; i++)\n        for (int64_t j = 0; j < words.v[i].n && j < width; j++) c[k++] = words.v[i].c[j];\n    return (Str){k, c};\n}\n',
     cocolog-'shelf_label([], _, _) :- !, throw(program_error(empty_list)).\nshelf_label(Ws, W, R) :-\n    findall(P, ( member(X, Ws), string_length(X, L), N is min(L, W), sub_string(X, 0, N, _, P) ), Ps),\n    atomics_to_string(Ps, R).\n']).
fc_control(due, [amount-float, rate-float, member-bool], float, [],
    'amount times rate for a member, and amount for anybody else. amount and rate are from 0 to 1000.',
    [[10.0, 0.5, @(true)]-5.0, [10.0, 0.5, @(false)]-10.0, [0.0, 3.0, @(true)]-0.0],
    [[2.5, 4.0, @(true)]-10.0, [2.5, 4.0, @(false)]-2.5, [0.1, 0.2, @(true)]-0.02, [1000, 1, @(true)]-1000.0],
    'DEFINITION: due(amount, rate, member) is amount * (if member then rate else 1.0).\nRANGE: amount is from 0 to 1000.\nRANGE: rate is from 0 to 1000.\nFACT: due(10.0, 0.5, true) is 5.0.\nFACT: due(10.0, 0.5, false) is 10.0.\nFACT: due(0.0, 3.0, true) is 0.0.\nFACT: due(8.0, 2.0, true) is 16.0.\n',
    [python-'def due(amount, rate, member):\n    return amount * rate if member else amount\n',
     c-'#include "task.h"\ndouble due(double amount, double rate, bool member)\n{\n    return member ? amount * rate : amount;\n}\n',
     cocolog-'due(A, R, true, D) :- D is A * R.\ndue(A, _, false, A).\n']).
fc_control(gaps, [xs-'list(int)'], 'list(int)', [],
    'Each number of xs after the first, less the number before it. xs has 0 to 30 numbers from -1000000 to 1000000. The result of an empty list and of a list of one number is the empty list.',
    [[[1, 4, 2]]-[3, -2], [[5]]-[], [[0, 0]]-[0]],
    [[[]]-[], [[-3, 3, 10]]-[6, 7], [[7, 7, 7, 1]]-[0, 0, -6], [[-1000000, 1000000]]-[2000000]],
    'DEFINITION: gaps(xs) is the list of xs[i + 1] - xs[i] for i from 0 to len(xs) - 2.\nRANGE: xs is from 0 to 30.\nFACT: gaps([1, 4, 2]) is [3, -2].\nFACT: gaps([5]) is [].\nFACT: gaps([]) is [].\nFACT: gaps([2, 9, 9]) is [7, 0].\nFACT: gaps([-9223372036854775808, 1]) raises int_overflow.\n',
    [python-'def gaps(xs):\n    return [b - a for a, b in zip(xs, xs[1:])]\n',
     c-'#include "task.h"\n#include <stdlib.h>\nIntList gaps(IntList xs)\n{\n    if (xs.n < 2) return (IntList){0, NULL};\n    int64_t *v = malloc((xs.n - 1) * sizeof *v);\n    for (int64_t i = 0; i + 1 < xs.n; i++) v[i] = xs.v[i + 1] - xs.v[i];\n    return (IntList){xs.n - 1, v};\n}\n',
     cocolog-'gaps([A, B|T], [G|Gs]) :- !, G is B - A, gaps([B|T], Gs).\ngaps(_, []).\n']).
fc_control(halves, [xs-'list(float)'], 'list(float)', [],
    'The half of each number of xs, in their order. xs has 0 to 30 numbers from -1000 to 1000.',
    [[[1.0, 3.0]]-[0.5, 1.5], [[]]-[], [[-4.0]]-[-2.0]],
    [[[0.1, 0.2, 0.3]]-[0.05, 0.1, 0.15], [[]]-[], [[7]]-[3.5]],
    'DEFINITION: halves(xs) is the list of xs[i] / 2 for i from 0 to len(xs) - 1.\nRANGE: xs is from 0 to 30.\nFACT: halves([1.0, 3.0]) is [0.5, 1.5].\nFACT: halves([]) is [].\nFACT: halves([-4.0]) is [-2.0].\nFACT: halves([8.0, 0.0]) is [4.0, 0.0].\n',
    [python-'def halves(xs):\n    return [x / 2 for x in xs]\n',
     c-'#include "task.h"\n#include <stdlib.h>\nFloatList halves(FloatList xs)\n{\n    double *v = malloc((xs.n + 1) * sizeof *v);\n    for (int64_t i = 0; i < xs.n; i++) v[i] = xs.v[i] / 2;\n    return (FloatList){xs.n, v};\n}\n',
     cocolog-'halves(Xs, Ys) :- findall(Y, ( member(X, Xs), Y is X / 2 ), Ys).\n']).
fc_control(long_names, [names-'list(string)', n-int], 'list(string)', [],
    'The texts of names that have more than n characters, in their order. names has 0 to 20 texts of 0 to 30 characters, and n is from 0 to 30.',
    [[[anna, bo, carla], 2]-[anna, carla], [[], 1]-[], [[bo], 2]-[]],
    [[['é日x', ab, ''], 2]-['é日x'], [['', a], 0]-[a], [[abc, abc], 1]-[abc, abc]],
    'DEFINITION: Start with i = 0, res = []. While i < len(names), if len(names[i]) > n then res becomes res + [names[i]], i becomes i + 1, else i becomes i + 1. long_names(names, n) is res.\nRANGE: names is from 0 to 20.\nRANGE: n is from 0 to 30.\nFACT: long_names(["anna", "bo", "carla"], 2) is ["anna", "carla"].\nFACT: long_names([], 1) is [].\nFACT: long_names(["bo"], 2) is [].\nFACT: long_names(["", "a"], 0) is ["a"].\n',
    [python-'def long_names(names, n):\n    return [s for s in names if len(s) > n]\n',
     c-'#include "task.h"\n#include <stdlib.h>\nStrList long_names(StrList names, int64_t n)\n{\n    Str *v = malloc((names.n + 1) * sizeof *v);\n    int64_t k = 0;\n    for (int64_t i = 0; i < names.n; i++) if (names.v[i].n > n) v[k++] = names.v[i];\n    return (StrList){k, v};\n}\n',
     cocolog-'long_names(Ns, N, Ls) :- include([S]>>( string_length(S, L), L > N ), Ns, Ls).\n']).
fc_control(first_seats, [rows-'list(list(int))', n-int], 'list(list(int))', [],
    'The first n numbers of each row of rows, and the whole row where it has fewer. rows has 0 to 20 rows of 0 to 20 numbers, and n is from 0 to 20.',
    [[[[1, 2, 3], [4]], 2]-[[1, 2], [4]], [[], 3]-[], [[[5, 6]], 0]-[[]]],
    [[[[9, 8, 7], [], [1, 2]], 2]-[[9, 8], [], [1, 2]], [[[1], [2]], 1]-[[1], [2]], [[[]], 5]-[[]]],
    'DEFINITION: first_seats(rows, n) is the list of sublist(rows[i], 0, if len(rows[i]) < n then len(rows[i]) else n) for i from 0 to len(rows) - 1.\nRANGE: rows is from 0 to 20.\nRANGE: n is from 0 to 20.\nFACT: first_seats([[1, 2, 3], [4]], 2) is [[1, 2], [4]].\nFACT: first_seats([], 3) is [].\nFACT: first_seats([[5, 6]], 0) is [[]].\nFACT: first_seats([[1, 2], [3, 4, 5]], 1) is [[1], [3]].\n',
    [python-'def first_seats(rows, n):\n    return [r[:n] for r in rows]\n',
     c-'#include "task.h"\n#include <stdlib.h>\nIntListList first_seats(IntListList rows, int64_t n)\n{\n    IntList *v = malloc((rows.n + 1) * sizeof *v);\n    for (int64_t i = 0; i < rows.n; i++) v[i] = (IntList){rows.v[i].n < n ? rows.v[i].n : n, rows.v[i].v};\n    return (IntListList){rows.n, v};\n}\n',
     cocolog-'first_seats(Rs, N, Ss) :- maplist(first_n(N), Rs, Ss).\nfirst_n(N, R, S) :- length(R, L), K is min(N, L), length(S, K), append(S, _, R), !.\n']).
fc_control(any_full, [rows-'list(list(int))', n-int], bool, [],
    'Whether some row of rows has n numbers or more. rows has 0 to 20 rows of 0 to 20 numbers, and n is from 0 to 20.',
    [[[[1, 2], [3]], 2]- @(true), [[], 0]- @(false), [[[1]], 2]- @(false)],
    [[[[], [], [1, 2, 3]], 3]- @(true), [[[]], 0]- @(true), [[[1, 2], [3, 4]], 3]- @(false)],
    'DEFINITION: any_full(rows, n) is true when len(rows[i]) >= n for some i from 0 to len(rows) - 1.\nRANGE: rows is from 0 to 20.\nRANGE: n is from 0 to 20.\nFACT: any_full([[1, 2], [3]], 2) is true.\nFACT: any_full([], 0) is false.\nFACT: any_full([[1]], 2) is false.\nFACT: any_full([[], [1, 2, 3]], 3) is true.\n',
    [python-'def any_full(rows, n):\n    return any(len(r) >= n for r in rows)\n',
     c-'#include "task.h"\nbool any_full(IntListList rows, int64_t n)\n{\n    for (int64_t i = 0; i < rows.n; i++) if (rows.v[i].n >= n) return true;\n    return false;\n}\n',
     cocolog-'any_full(Rs, N, true) :- member(R, Rs), length(R, L), L >= N, !.\nany_full(_, _, false).\n']).
fc_control(share, [total-int, people-int], int, [nobody, too_little],
    'What each of people gets of total in whole coins, the rest left out. total is from 0 to 9000000000000000000 and people from 0 to 1000. It raises nobody when people is 0; otherwise it raises too_little when total is less than people.',
    [[10, 3]-3, [5, 0]-raises(nobody), [2, 3]-raises(too_little)],
    [[9000000000000000000, 1]-9000000000000000000, [0, 0]-raises(nobody), [7, 7]-1, [0, 1]-raises(too_little)],
    'DEFINITION: share(total, people) is total quot people.\nRANGE: total is from 0 to 9000000000000000000.\nRANGE: people is from 0 to 1000.\nREFUSES: it raises nobody when people == 0.\nREFUSES: it raises too_little when total < people.\nFACT: share(10, 3) is 3.\nFACT: share(5, 0) raises nobody.\nFACT: share(2, 3) raises too_little.\nFACT: share(1000, 10) is 100.\n',
    [python-'def share(total, people):\n    if people == 0:\n        raise ValueError("nobody")\n    if total < people:\n        raise ValueError("too_little")\n    return total // people\n',
     c-'#include "task.h"\nint64_t share(int64_t total, int64_t people)\n{\n    if (people == 0) fail("nobody");\n    if (total < people) fail("too_little");\n    return total / people;\n}\n',
     cocolog-'share(_, 0, _) :- !, throw(program_error(nobody)).\nshare(T, P, _) :- T < P, !, throw(program_error(too_little)).\nshare(T, P, S) :- S is T // P.\n']).

fc_wrong(shelf_label, python, 'w[:width]', 'w[:width + 1]', wrong, 'is "hellworl", and the program gives "helloworld"').
fc_wrong(shelf_label, python, 'raise ValueError("empty_list")', 'raise ValueError("empty")', wrong, 'raises empty_list, and the program raises empty').
fc_wrong(shelf_label, python, 'raise ValueError("empty_list")', 'return ""', wrong, 'raises empty_list, and the program gives ""').
fc_wrong(shelf_label, python, 'return "".join(w[:width] for w in words)', 'return [w[:width] for w in words]', wrong, 'and the program gives ["hell", "worl"]').
fc_wrong(shelf_label, python, 'raise ValueError("empty_list")', 'import sys; sys.exit(0)', wrong, '').
fc_wrong(shelf_label, python, 'def shelf_label', 'def shelf_labels', broken, 'has no attribute').
fc_wrong(shelf_label, python, 'if not words:', 'if not words', broken, 'SyntaxError').
fc_wrong(shelf_label, c, 'j < width', 'j <= width', wrong, 'is "hellworl", and the program gives "helloworld"').
fc_wrong(shelf_label, c, 'fail("empty_list")', 'fail("empty")', wrong, 'raises empty_list, and the program raises empty').
fc_wrong(shelf_label, c, 'fail("empty_list")', 'return (Str){0, NULL}', wrong, 'raises empty_list, and the program gives ""').
fc_wrong(shelf_label, c, 'fail("empty_list")', 'exit(0)', wrong, 'and the program ends the process').
fc_wrong(shelf_label, c, 'fail("empty_list")', 'abort()', wrong, 'and the program ').
fc_wrong(shelf_label, c, 'if (words.n == 0) fail("empty_list");', 'while (words.n == 0) ;', wrong, 'and the program does not end in 2 s').
fc_wrong(shelf_label, c, 'return (Str){k, c};', 'return (Str){k, c}', no_build, 'error: ').
fc_wrong(shelf_label, cocolog, 'min(L, W)', 'min(L, W + 1)', wrong, 'is "hellworl", and the program gives the string "helloworld"').
fc_wrong(shelf_label, cocolog, 'atomics_to_string(Ps, R)', 'atomic_list_concat(Ps, R)', wrong, 'and the program gives the atom hellworl').
fc_wrong(shelf_label, cocolog, 'program_error(empty_list)', 'program_error(empty)', wrong, 'raises empty_list, and the program raises empty').
fc_wrong(shelf_label, cocolog, 'throw(program_error(empty_list))', 'fail', wrong, 'raises empty_list, and the program fails').
fc_wrong(shelf_label, cocolog, 'throw(program_error(empty_list))', '( between(1, inf, N), N < 0 )', wrong, 'and the program does not end in 60 million inferences').
fc_wrong(shelf_label, cocolog, 'throw(program_error(empty_list))', 'halt(0)', broken, '').
fc_wrong(shelf_label, cocolog, 'shelf_label(Ws', 'shelf_labels(Ws', wrong, 'and the program fails').
fc_wrong(share, python, 'total // people', 'total / people', wrong, 'and the program gives 1.0').
fc_wrong(share, python, 'people == 0', 'people < 0', wrong, 'raises nobody, and the program raises integer division or modulo by zero').
fc_wrong(share, c, 'total / people', '(int32_t)total / people', wrong, 'share(9000000000000000000, 1) is 9000000000000000000, and').
fc_wrong(share, cocolog, 'T // P', 'T / P + 0.0', wrong, 'share(7, 7) is 1, and the program gives 1.0').
fc_wrong(share, cocolog, 'T < P', 'T =< P', wrong, 'share(7, 7) is 1, and the program raises too_little').
fc_wrong(due, python, 'amount * rate', 'amount * rate + 0.001', wrong, 'due(2.5, 4.0, true) is 10.0').
fc_wrong(due, c, 'amount * rate', 'amount * rate + 0.001', wrong, 'due(2.5, 4.0, true) is 10.0').
fc_wrong(due, cocolog, 'A * R', 'A * R + 0.001', wrong, 'due(2.5, 4.0, true) is 10.0').
fc_wrong(gaps, python, 'b - a', 'a - b', wrong, 'is [6, 7], and the program gives [-6, -7]').
fc_wrong(gaps, c, 'xs.n - 1, v}', 'xs.n, v}', wrong, 'gaps([-3,3,10]) is [6,7]').
fc_wrong(gaps, cocolog, 'B - A', 'A - B', wrong, 'is [6,7], and the program gives [-6,-7]').
fc_wrong(any_full, python, 'any(len(r) >= n for r in rows)', 'len([r for r in rows if len(r) >= n])', wrong, 'is true, and the program gives 1').
fc_wrong(any_full, cocolog, 'any_full(_, _, false)', 'any_full(_, _, 0)', wrong, 'is false, and the program gives 0').
fc_wrong(first_seats, cocolog, 'min(N, L)', 'L', wrong, 'first_seats([[9,8,7],[],[1,2]], 2)').
fc_wrong(long_names, c, '> n)', '>= n)', wrong, 'long_names(["é日x","ab",""], 2) is ["é日x"]').

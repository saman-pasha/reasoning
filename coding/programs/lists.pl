%% coding/programs/lists.pl -- a program of lists, as the IR's terms.
%%
%%     lists_program(-Program)
%%     lists_case(?Id, ?Function, ?Args, ?Outcome)
%%     lists_domain(?Function, ?Sets)
%%
%% The fourth program of coding/ir/program.pl's terms (since 2.7.0), for
%% the list type: every list construct, its error, and the shapes a
%% writer must get right with lists -- a list read in a loop (sum_all,
%% largest, index_of); a list made one element at a time at its front
%% (reversed) and at its back (running_mean, positives, a list of floats
%% and one of bools); an element put where the order says (sorted_insert)
%% and a sort made of it (insertion_sort); a list of lists made column by
%% column, a ragged one refused (transpose); remove, sublist and concat
%% with the indexes the caller gives (drop, middle, joined); the equality
%% of two lists of floats, where 0.0 is -0.0, and of two lists of lists
%% (same_floats, differ_rows); a value replaced in a loop (replace_all);
%% and a TREE AS A LIST OF NODES, each node a list, its children the
%% indexes of other nodes: a chain followed by its first children with a
%% cycle refused (chain_length), and a binary search tree, each node
%% [key, left, right] with -1 for no child, node 0 its root, built one
%% key at a time (bst_insert, bst_build) and walked in order with a stack
%% of its own (bst_keys).
%%
%% lists_domain/2 names, for each argument, the set of program_values/2
%% the agreement over many inputs takes it from.

:- set_prolog_flag(double_quotes, string).

lists_program(program(lists, [
    function(sum_all, [param(xs, list(int))], int,
             [assign(s, int(0)), assign(i, int(0)),
              while(binary(lt, var(i), unary(len, var(xs))),
                    [assign(s, binary(add, var(s), get(var(xs), var(i)))),
                     assign(i, binary(add, var(i), int(1)))]),
              return(var(s))]),
    function(largest, [param(xs, list(int))], int,
             [if(binary(eq, unary(len, var(xs)), int(0)), [raise(empty_list)], []),
              assign(m, get(var(xs), int(0))), assign(i, int(1)),
              while(binary(lt, var(i), unary(len, var(xs))),
                    [if(binary(gt, get(var(xs), var(i)), var(m)), [assign(m, get(var(xs), var(i)))], []),
                     assign(i, binary(add, var(i), int(1)))]),
              return(var(m))]),
    function(reversed, [param(xs, list(int))], list(int),
             [assign(r, list(int, [])), assign(i, int(0)),
              while(binary(lt, var(i), unary(len, var(xs))),
                    [assign(r, insert(var(r), int(0), get(var(xs), var(i)))),
                     assign(i, binary(add, var(i), int(1)))]),
              return(var(r))]),
    function(sorted_insert, [param(xs, list(int)), param(v, int)], list(int),
             [assign(i, int(0)),
              while(binary(and, binary(lt, var(i), unary(len, var(xs))),
                                binary(lt, get(var(xs), var(i)), var(v))),
                    [assign(i, binary(add, var(i), int(1)))]),
              return(insert(var(xs), var(i), var(v)))]),
    function(insertion_sort, [param(xs, list(int))], list(int),
             [assign(r, list(int, [])), assign(i, int(0)),
              while(binary(lt, var(i), unary(len, var(xs))),
                    [assign(r, call(sorted_insert, [var(r), get(var(xs), var(i))])),
                     assign(i, binary(add, var(i), int(1)))]),
              return(var(r))]),
    function(index_of, [param(xs, list(string)), param(s, string)], int,
             [assign(i, int(0)),
              while(binary(lt, var(i), unary(len, var(xs))),
                    [if(binary(eq, get(var(xs), var(i)), var(s)), [return(var(i))], []),
                     assign(i, binary(add, var(i), int(1)))]),
              return(int(-1))]),
    function(running_mean, [param(xs, list(float))], list(float),
             [assign(r, list(float, [])), assign(s, float(0.0)), assign(i, int(0)),
              while(binary(lt, var(i), unary(len, var(xs))),
                    [assign(s, binary(add, var(s), get(var(xs), var(i)))),
                     assign(r, insert(var(r), unary(len, var(r)),
                                      binary(div, var(s), binary(add, var(i), int(1))))),
                     assign(i, binary(add, var(i), int(1)))]),
              return(var(r))]),
    function(positives, [param(xs, list(int))], list(bool),
             [assign(r, list(bool, [])), assign(i, int(0)),
              while(binary(lt, var(i), unary(len, var(xs))),
                    [assign(r, insert(var(r), unary(len, var(r)), binary(gt, get(var(xs), var(i)), int(0)))),
                     assign(i, binary(add, var(i), int(1)))]),
              return(var(r))]),
    function(transpose, [param(m, list(list(int)))], list(list(int)),
             [if(binary(eq, unary(len, var(m)), int(0)), [return(list(list(int), []))], []),
              assign(w, unary(len, get(var(m), int(0)))), assign(i, int(1)),
              while(binary(lt, var(i), unary(len, var(m))),
                    [if(binary(ne, unary(len, get(var(m), var(i))), var(w)), [raise(ragged)], []),
                     assign(i, binary(add, var(i), int(1)))]),
              assign(r, list(list(int), [])), assign(j, int(0)),
              while(binary(lt, var(j), var(w)),
                    [assign(col, list(int, [])), assign(i, int(0)),
                     while(binary(lt, var(i), unary(len, var(m))),
                           [assign(col, insert(var(col), unary(len, var(col)), get(get(var(m), var(i)), var(j)))),
                            assign(i, binary(add, var(i), int(1)))]),
                     assign(r, binary(concat, var(r), list(list(int), [var(col)]))),
                     assign(j, binary(add, var(j), int(1)))]),
              return(var(r))]),
    function(drop, [param(xs, list(int)), param(i, int)], list(int),
             [return(remove(var(xs), var(i)))]),
    function(middle, [param(xs, list(string)), param(i, int), param(j, int)], list(string),
             [return(sublist(var(xs), var(i), var(j)))]),
    function(joined, [param(a, list(list(int))), param(b, list(list(int)))], list(list(int)),
             [return(binary(concat, var(a), var(b)))]),
    function(same_floats, [param(a, list(float)), param(b, list(float))], bool,
             [return(binary(eq, var(a), var(b)))]),
    function(differ_rows, [param(a, list(list(int))), param(b, list(list(int)))], bool,
             [return(binary(ne, var(a), var(b)))]),
    function(replace_all, [param(xs, list(int)), param(old, int), param(new, int)], list(int),
             [assign(i, int(0)), assign(r, var(xs)),
              while(binary(lt, var(i), unary(len, var(r))),
                    [if(binary(eq, get(var(r), var(i)), var(old)), [assign(r, set(var(r), var(i), var(new)))], []),
                     assign(i, binary(add, var(i), int(1)))]),
              return(var(r))]),
    function(chain_length, [param(nodes, list(list(int))), param(at, int)], int,
             [assign(steps, int(0)),
              while(binary(gt, unary(len, get(var(nodes), var(at))), int(0)),
                    [assign(at, get(get(var(nodes), var(at)), int(0))),
                     assign(steps, binary(add, var(steps), int(1))),
                     if(binary(gt, var(steps), unary(len, var(nodes))), [raise(cycle)], [])]),
              return(var(steps))]),
    function(bst_insert, [param(nodes, list(list(int))), param(key, int)], list(list(int)),
             [assign(fresh, list(int, [var(key), int(-1), int(-1)])),
              if(binary(eq, unary(len, var(nodes)), int(0)), [return(list(list(int), [var(fresh)]))], []),
              assign(at, int(0)), assign(steps, int(0)),
              while(binary(le, var(steps), unary(len, var(nodes))),
                    [assign(node, get(var(nodes), var(at))),
                     if(binary(eq, var(key), get(var(node), int(0))), [return(var(nodes))], []),
                     if(binary(lt, var(key), get(var(node), int(0))), [assign(side, int(1))], [assign(side, int(2))]),
                     assign(next, get(var(node), var(side))),
                     if(binary(eq, var(next), int(-1)),
                        [assign(n, unary(len, var(nodes))),
                         return(insert(set(var(nodes), var(at), set(var(node), var(side), var(n))),
                                       var(n), var(fresh)))],
                        []),
                     assign(at, var(next)),
                     assign(steps, binary(add, var(steps), int(1)))]),
              raise(cycle)]),
    function(bst_build, [param(keys, list(int))], list(list(int)),
             [assign(nodes, list(list(int), [])), assign(i, int(0)),
              while(binary(lt, var(i), unary(len, var(keys))),
                    [assign(nodes, call(bst_insert, [var(nodes), get(var(keys), var(i))])),
                     assign(i, binary(add, var(i), int(1)))]),
              return(var(nodes))]),
    function(bst_keys, [param(nodes, list(list(int)))], list(int),
             [assign(out, list(int, [])),
              if(binary(eq, unary(len, var(nodes)), int(0)), [return(var(out))], []),
              assign(stack, list(int, [])), assign(at, int(0)), assign(steps, int(0)),
              while(binary(or, binary(ne, var(at), int(-1)), binary(gt, unary(len, var(stack)), int(0))),
                    [assign(steps, binary(add, var(steps), int(1))),
                     if(binary(gt, var(steps), binary(mul, int(3), unary(len, var(nodes)))), [raise(cycle)], []),
                     if(binary(ne, var(at), int(-1)),
                        [assign(stack, insert(var(stack), unary(len, var(stack)), var(at))),
                         assign(at, get(get(var(nodes), var(at)), int(1)))],
                        [assign(top, get(var(stack), binary(sub, unary(len, var(stack)), int(1)))),
                         assign(stack, remove(var(stack), binary(sub, unary(len, var(stack)), int(1)))),
                         assign(out, insert(var(out), unary(len, var(out)), get(get(var(nodes), var(top)), int(0)))),
                         assign(at, get(get(var(nodes), var(top)), int(2)))])]),
              return(var(out))])
])).

lists_case(1, sum_all, [[1, 2, 3, 4]], value(10)).
lists_case(2, sum_all, [[]], value(0)).
lists_case(3, sum_all, [[9223372036854775807, 1]], raised(int_overflow)).
lists_case(4, largest, [[3, -7, 12, 5]], value(12)).
lists_case(5, largest, [[-4]], value(-4)).
lists_case(6, largest, [[]], raised(empty_list)).
lists_case(7, reversed, [[1, 2, 3]], value([3, 2, 1])).
lists_case(8, reversed, [[]], value([])).
lists_case(9, sorted_insert, [[1, 3, 5], 4], value([1, 3, 4, 5])).
lists_case(10, sorted_insert, [[1, 3, 5], 9], value([1, 3, 5, 9])).
lists_case(11, sorted_insert, [[], 2], value([2])).
lists_case(12, insertion_sort, [[5, -1, 3, 3, 0]], value([-1, 0, 3, 3, 5])).
lists_case(13, insertion_sort, [[]], value([])).
lists_case(14, index_of, [["a", "é", "😀"], "😀"], value(2)).
lists_case(15, index_of, [["a"], "b"], value(-1)).
lists_case(16, running_mean, [[2.0, 4.0, 9.0]], value([2.0, 3.0, 5.0])).
lists_case(17, running_mean, [[1.0e308, 1.0e308]], raised(float_overflow)).
lists_case(18, positives, [[3, 0, -2]], value([true, false, false])).
lists_case(19, transpose, [[[1, 2, 3], [4, 5, 6]]], value([[1, 4], [2, 5], [3, 6]])).
lists_case(20, transpose, [[]], value([])).
lists_case(21, transpose, [[[1, 2], [3]]], raised(ragged)).
lists_case(22, drop, [[7, 8, 9], 1], value([7, 9])).
lists_case(23, drop, [[7], 0], value([])).
lists_case(24, drop, [[7, 8], 2], raised(index_error)).
lists_case(25, drop, [[7, 8], -1], raised(index_error)).
lists_case(26, middle, [["a", "b", "c", "d"], 1, 3], value(["b", "c"])).
lists_case(27, middle, [["a", "b"], 2, 2], value([])).
lists_case(28, middle, [["a", "b"], 1, 3], raised(index_error)).
lists_case(29, joined, [[[1], []], [[2, 3]]], value([[1], [], [2, 3]])).
lists_case(30, same_floats, [[0.0, 1.5], [-0.0, 1.5]], value(true)).
lists_case(31, same_floats, [[1.0], [1.0, 2.0]], value(false)).
lists_case(32, differ_rows, [[[1], [2]], [[1], [2]]], value(false)).
lists_case(33, differ_rows, [[[1], [2]], [[1, 2]]], value(true)).
lists_case(34, replace_all, [[1, 2, 1, 3], 1, 0], value([0, 2, 0, 3])).
lists_case(35, chain_length, [[[1], [2], []], 0], value(2)).
lists_case(36, chain_length, [[[1], [0]], 0], raised(cycle)).
lists_case(37, chain_length, [[[5]], 0], raised(index_error)).
lists_case(38, bst_insert, [[], 5], value([[5, -1, -1]])).
lists_case(39, bst_insert, [[[5, -1, -1]], 3], value([[5, 1, -1], [3, -1, -1]])).
lists_case(40, bst_insert, [[[5, 1, -1], [3, -1, -1]], 5], value([[5, 1, -1], [3, -1, -1]])).
lists_case(41, bst_build, [[5, 3, 8, 1]], value([[5, 1, 2], [3, 3, -1], [8, -1, -1], [1, -1, -1]])).
lists_case(42, bst_keys, [[[5, 1, 2], [3, 3, -1], [8, -1, -1], [1, -1, -1]]], value([1, 3, 5, 8])).
lists_case(43, bst_keys, [[]], value([])).
lists_case(44, bst_keys, [[[5, 0, -1]]], raised(cycle)).

lists_domain(sum_all, [list(int)]).
lists_domain(largest, [list(int)]).
lists_domain(reversed, [list(int)]).
lists_domain(sorted_insert, [list(int), int]).
lists_domain(insertion_sort, [list(int)]).
lists_domain(index_of, [list(string), string]).
lists_domain(running_mean, [list(float)]).
lists_domain(positives, [list(int)]).
lists_domain(transpose, [list(list(int))]).
lists_domain(drop, [list(int), small]).
lists_domain(middle, [list(string), small, small]).
lists_domain(joined, [list(list(int)), list(list(int))]).
lists_domain(same_floats, [list(float), list(float)]).
lists_domain(differ_rows, [list(list(int)), list(list(int))]).
lists_domain(replace_all, [list(int), small, small]).
lists_domain(chain_length, [list(list(int)), small]).
lists_domain(bst_insert, [list(list(int)), small]).
lists_domain(bst_build, [list(int)]).
lists_domain(bst_keys, [list(list(int))]).

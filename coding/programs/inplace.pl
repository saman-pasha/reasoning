%% coding/programs/inplace.pl -- lists changed in place, as the IR's terms.
%%
%%     inplace_program(-Program)
%%     inplace_case(?Id, ?Function, ?Args, ?Outcome)
%%     inplace_domain(?Function, ?Sets)
%%
%% The fifth program of coding/ir/program.pl's terms (since 2.22.0), for
%% coding/ir/owned.pl: the lists the pass changes in place, and the
%% lists it must not change because another variable or another list
%% can still reach them.
%%
%% CHANGED IN PLACE: a sieve as method B's template writes one (since
%% 2.21.0's fifth live run): a list of flags made one element at a time
%% at its back (true_flags), its multiples set in a loop by a function
%% that takes the list and gives it back (mark_multiples, which consumes
%% its first parameter), and the loop that counts the primes, which
%% gives its list to that function and takes it back (count_primes);
%% elements removed in a loop from a parameter (no_zeros); a list made
%% at its front and at its back (interleave); a list of lists whose row
%% is replaced (grid_row); since 2.24.6 a list made at its back by a join
%% of one element, `xs + [x]' (squares), and at its front, `[x] + r'
%% (reversed); since 2.24.7 a row taken out of a list of lists, changed
%% and put back (grid_fill); since 2.24.8 a list lent to a consuming
%% function at each turn of a loop that reads it after (peek_marks over
%% mark_count, which changes it only for p * p below its length).
%%
%% KEPT, each a trap for a pass that would change too much: a list a
%% second variable names and the program reads after (alias_kept), the
%% same in a loop (loop_alias), a list that is an element of another
%% (element_kept), a list given to a consuming function and read after
%% (consumed_kept), one list given to two parameters, one consumed
%% (same_twice over both), a list one branch of an if names twice
%% (pick), a row read out of a list of lists before the list is
%% changed (grid_row's row), and a join of one element to a list the
%% program reads after (concat_kept), a row of a list of lists that
%% holds one list twice (shared_rows, and twice_rows, where the list is
%% read no more), and a row the program reads
%% through the list of lists before the row is put back (read_between),
%% a row a variable keeps before another variable takes it out
%% (kept_row), and the same in one branch of an if (branch_row), and a
%% lent list and the list a consuming function gives back from it, each
%% changed after the call, by the function or by neither (lend_kept over
%% keep_back).

inplace_program(program(inplace, Fs)) :-
    inplace_functions(F1),
    inplace_lent_functions(F2),
    append(F1, F2, Fs).

inplace_functions([
    function(true_flags, [param(n, int)], list(bool),
             [assign(xs, list(bool, [])), assign(i, int(0)),
              while(binary(le, var(i), var(n)),
                    [assign(next_xs, insert(var(xs), unary(len, var(xs)), bool(true))),
                     assign(i, binary(add, var(i), int(1))),
                     assign(xs, var(next_xs))]),
              return(var(xs))]),
    function(mark_multiples, [param(flags, list(bool)), param(p, int), param(n, int)], list(bool),
             [if(binary(lt, var(p), int(1)), [raise(bad_step)], []),
              assign(i, binary(mul, var(p), var(p))),
              assign(flags2, var(flags)),
              while(binary(le, var(i), var(n)),
                    [assign(flags2, set(var(flags2), var(i), bool(false))),
                     assign(i, binary(add, var(i), var(p)))]),
              return(var(flags2))]),
    function(count_primes, [param(n, int)], int,
             [if(binary(lt, var(n), int(2)), [return(int(0))], []),
              assign(flags, call(true_flags, [var(n)])),
              assign(count, int(0)), assign(p, int(2)),
              while(binary(le, var(p), var(n)),
                    [if(get(var(flags), var(p)),
                        [assign(count, binary(add, var(count), int(1))),
                         assign(next_flags, call(mark_multiples, [var(flags), var(p), var(n)]))],
                        [assign(next_flags, var(flags))]),
                     assign(flags, var(next_flags)),
                     assign(p, binary(add, var(p), int(1)))]),
              return(var(count))]),
    function(no_zeros, [param(xs, list(int))], list(int),
             [assign(i, int(0)),
              while(binary(lt, var(i), unary(len, var(xs))),
                    [if(binary(eq, get(var(xs), var(i)), int(0)),
                        [assign(xs, remove(var(xs), var(i)))],
                        [assign(i, binary(add, var(i), int(1)))])]),
              return(var(xs))]),
    function(interleave, [param(xs, list(int)), param(v, int)], list(int),
             [assign(r, list(int, [])), assign(i, int(0)),
              while(binary(lt, var(i), unary(len, var(xs))),
                    [if(binary(gt, var(i), int(0)),
                        [assign(r, insert(var(r), unary(len, var(r)), var(v)))], []),
                     assign(r, insert(var(r), unary(len, var(r)), get(var(xs), var(i)))),
                     assign(i, binary(add, var(i), int(1)))]),
              assign(r, insert(var(r), int(0), var(v))),
              return(var(r))]),
    function(grid_row, [param(n, int)], list(int),
             [assign(grid, list(list(int), [list(int, [int(0), int(0)]), list(int, [int(1), int(1)])])),
              assign(row, get(var(grid), int(1))),
              assign(row2, set(var(row), int(0), var(n))),
              assign(grid, set(var(grid), int(1), var(row2))),
              return(binary(concat, binary(concat, get(var(grid), int(1)), get(var(grid), int(0))),
                            var(row)))]),
    function(alias_kept, [param(xs, list(int))], list(int),
             [assign(ys, var(xs)),
              assign(zs, set(var(ys), int(0), int(9))),
              return(binary(concat, var(xs), var(zs)))]),
    function(loop_alias, [param(n, int)], list(int),
             [assign(a, list(int, [int(0), int(0), int(0)])),
              assign(b, var(a)), assign(i, int(0)),
              while(binary(lt, var(i), int(3)),
                    [assign(a, set(var(a), var(i), binary(add, var(i), var(n)))),
                     assign(i, binary(add, var(i), int(1)))]),
              return(binary(concat, var(a), var(b)))]),
    function(element_kept, [param(n, int)], list(int),
             [assign(a, list(int, [int(1), int(2)])),
              assign(outer, list(list(int), [var(a)])),
              assign(a2, set(var(a), int(0), var(n))),
              return(binary(concat, get(var(outer), int(0)), var(a2)))]),
    function(consumed_kept, [param(xs, list(bool))], list(bool),
             [assign(ys, call(mark_multiples, [var(xs), int(1), int(2)])),
              return(binary(concat, var(xs), var(ys)))]),
    function(both, [param(a, list(bool)), param(b, list(bool))], list(bool),
             [assign(c, set(var(a), int(0), bool(false))),
              return(binary(concat, var(c), var(b)))]),
    function(same_twice, [param(xs, list(bool))], list(bool),
             [return(call(both, [var(xs), var(xs)]))]),
    function(pick, [param(flag, bool)], list(int),
             [assign(a, list(int, [int(1), int(2)])),
              if(var(flag), [assign(b, var(a))], [assign(b, list(int, [int(3), int(4)]))]),
              assign(c, set(var(b), int(0), int(9))),
              return(binary(concat, var(a), var(c)))]),
    function(squares, [param(n, int)], list(int),
             [assign(xs, list(int, [])), assign(i, int(0)),
              while(binary(lt, var(i), var(n)),
                    [assign(xs, binary(concat, var(xs), list(int, [binary(mul, var(i), var(i))]))),
                     assign(i, binary(add, var(i), int(1)))]),
              return(var(xs))]),
    function(reversed, [param(xs, list(int))], list(int),
             [assign(r, list(int, [])), assign(i, int(0)),
              while(binary(lt, var(i), unary(len, var(xs))),
                    [assign(r, binary(concat, list(int, [get(var(xs), var(i))]), var(r))),
                     assign(i, binary(add, var(i), int(1)))]),
              return(var(r))]),
    function(concat_kept, [param(xs, list(int))], list(int),
             [assign(ys, binary(concat, var(xs), list(int, [int(1)]))),
              return(binary(concat, var(xs), var(ys)))]),
    function(grid_fill, [param(n, int)], list(list(int)),
             [assign(grid, list(list(int), [])), assign(i, int(0)),
              while(binary(lt, var(i), var(n)),
                    [assign(grid, binary(concat, var(grid), list(list(int), [list(int, [int(0), int(0), int(0)])]))),
                     assign(i, binary(add, var(i), int(1)))]),
              assign(i, int(0)),
              while(binary(lt, var(i), var(n)),
                    [assign(row, get(var(grid), var(i))),
                     assign(row2, set(var(row), int(1), var(i))),
                     assign(grid, set(var(grid), var(i), var(row2))),
                     assign(i, binary(add, var(i), int(1)))]),
              return(var(grid))]),
    function(shared_rows, [param(n, int)], list(list(int)),
             [assign(a, list(int, [int(0), int(0)])),
              assign(grid, list(list(int), [var(a), var(a)])),
              assign(row, get(var(grid), int(0))),
              assign(row2, set(var(row), int(0), var(n))),
              assign(grid, set(var(grid), int(0), var(row2))),
              return(binary(concat, var(grid), list(list(int), [var(a)])))]),
    function(read_between, [param(n, int)], list(int),
             [assign(grid, list(list(int), [list(int, [int(0), int(0)]), list(int, [int(1), int(1)])])),
              assign(row, get(var(grid), int(0))),
              assign(row2, set(var(row), int(0), var(n))),
              assign(x, get(get(var(grid), int(0)), int(0))),
              assign(grid, set(var(grid), int(0), var(row2))),
              return(binary(concat, list(int, [var(x)]), get(var(grid), int(0))))]),
    function(twice_rows, [param(n, int)], list(list(int)),
             [assign(a, list(int, [int(0), int(0)])),
              assign(grid, list(list(int), [var(a), var(a)])),
              assign(row, get(var(grid), int(0))),
              assign(row2, set(var(row), int(0), var(n))),
              assign(grid, set(var(grid), int(0), var(row2))),
              return(var(grid))]),
    function(kept_row, [param(n, int)], list(int),
             [assign(grid, list(list(int), [list(int, [int(0), int(0)])])),
              assign(keep, get(var(grid), int(0))),
              assign(row, get(var(grid), int(0))),
              assign(row2, set(var(row), int(0), var(n))),
              assign(grid, set(var(grid), int(0), var(row2))),
              return(binary(concat, var(keep), get(var(grid), int(0))))]),
    function(branch_row, [param(flag, bool), param(n, int)], list(int),
             [assign(grid, list(list(int), [list(int, [int(0), int(0)])])),
              if(var(flag), [assign(keep, get(var(grid), int(0)))], [assign(keep, list(int, [int(9)]))]),
              assign(row, get(var(grid), int(0))),
              assign(row2, set(var(row), int(0), var(n))),
              assign(grid, set(var(grid), int(0), var(row2))),
              return(binary(concat, var(keep), get(var(grid), int(0))))])
]).

%% Since 2.24.8: a list lent to a consuming function (lend).
inplace_lent_functions([
    function(mark_count, [param(s, list(bool)), param(p, int)], int,
             [if(binary(lt, var(p), int(1)), [raise(bad_step)], []),
              assign(k, int(0)), assign(j, binary(mul, var(p), var(p))),
              while(binary(lt, var(j), unary(len, var(s))),
                    [if(get(var(s), var(j)),
                        [assign(s, set(var(s), var(j), bool(false))),
                         assign(k, binary(add, var(k), int(1)))], []),
                     assign(j, binary(add, var(j), var(p)))]),
              return(var(k))]),
    function(peek_marks, [param(n, int)], int,
             [assign(s, list(bool, [])), assign(i, int(0)),
              while(binary(lt, var(i), var(n)),
                    [assign(s, binary(concat, var(s), list(bool, [bool(true)]))),
                     assign(i, binary(add, var(i), int(1)))]),
              assign(t, int(0)), assign(p, int(2)),
              while(binary(lt, var(p), var(n)),
                    [assign(t, binary(add, var(t), call(mark_count, [var(s), var(p)]))),
                     assign(p, binary(add, var(p), int(1)))]),
              return(var(t))]),
    function(keep_back, [param(xs, list(int)), param(flag, bool)], list(int),
             [if(var(flag), [assign(xs, set(var(xs), int(0), int(9)))], []),
              return(var(xs))]),
    function(lend_kept, [param(f, bool), param(g, bool), param(n, int)], list(int),
             [assign(a, binary(concat, list(int, [int(1), int(2)]), list(int, [int(3)]))),
              assign(b, call(keep_back, [var(a), var(f)])),
              if(var(g),
                 [assign(a, set(var(a), int(1), var(n)))],
                 [assign(b, set(var(b), int(2), var(n)))]),
              return(binary(concat, var(a), var(b)))])
]).

inplace_case(1, true_flags, [3], value([true, true, true, true])).
inplace_case(2, true_flags, [-1], value([])).
inplace_case(3, mark_multiples, [[true, true, true, true, true], 2, 4], value([true, true, true, true, false])).
inplace_case(4, mark_multiples, [[true, true], 0, 4], raised(bad_step)).
inplace_case(5, mark_multiples, [[true, true], 1, 4], raised(index_error)).
inplace_case(6, count_primes, [10], value(4)).
inplace_case(7, count_primes, [100], value(25)).
inplace_case(8, count_primes, [1], value(0)).
inplace_case(9, count_primes, [1000], value(168)).
inplace_case(10, no_zeros, [[0, 1, 0, 0, 2, 0]], value([1, 2])).
inplace_case(11, no_zeros, [[]], value([])).
inplace_case(12, interleave, [[1, 2, 3], 0], value([0, 1, 0, 2, 0, 3])).
inplace_case(13, interleave, [[], 7], value([7])).
inplace_case(14, grid_row, [5], value([5, 1, 0, 0, 1, 1])).
inplace_case(15, alias_kept, [[1, 2]], value([1, 2, 9, 2])).
inplace_case(16, alias_kept, [[]], raised(index_error)).
inplace_case(17, loop_alias, [10], value([10, 11, 12, 0, 0, 0])).
inplace_case(18, element_kept, [7], value([1, 2, 7, 2])).
inplace_case(19, consumed_kept, [[true, true, true]], value([true, true, true, true, false, false])).
inplace_case(20, same_twice, [[true, true]], value([false, true, true, true])).
inplace_case(21, pick, [true], value([1, 2, 9, 2])).
inplace_case(22, pick, [false], value([1, 2, 9, 4])).
inplace_case(23, squares, [3], value([0, 1, 4])).
inplace_case(24, squares, [0], value([])).
inplace_case(25, reversed, [[1, 2, 3]], value([3, 2, 1])).
inplace_case(26, reversed, [[]], value([])).
inplace_case(27, concat_kept, [[5]], value([5, 5, 1])).
inplace_case(28, concat_kept, [[]], value([1])).
inplace_case(29, grid_fill, [3], value([[0, 0, 0], [0, 1, 0], [0, 2, 0]])).
inplace_case(30, grid_fill, [0], value([])).
inplace_case(31, shared_rows, [7], value([[7, 0], [0, 0], [0, 0]])).
inplace_case(32, read_between, [7], value([0, 7, 0])).
inplace_case(33, kept_row, [7], value([0, 0, 7, 0])).
inplace_case(34, branch_row, [true, 7], value([0, 0, 7, 0])).
inplace_case(35, branch_row, [false, 7], value([9, 7, 0])).
inplace_case(36, twice_rows, [7], value([[7, 0], [0, 0]])).
inplace_case(37, peek_marks, [10], value(4)).
inplace_case(38, peek_marks, [2], value(0)).
inplace_case(39, mark_count, [[true, true, true, true, true], 2], value(1)).
inplace_case(40, mark_count, [[true], 0], raised(bad_step)).
inplace_case(41, keep_back, [[5, 6], true], value([9, 6])).
inplace_case(42, keep_back, [[], true], raised(index_error)).
inplace_case(43, keep_back, [[5], false], value([5])).
inplace_case(44, lend_kept, [false, true, 7], value([1, 7, 3, 1, 2, 3])).
inplace_case(45, lend_kept, [false, false, 7], value([1, 2, 3, 1, 2, 7])).
inplace_case(46, lend_kept, [true, true, 7], value([1, 7, 3, 9, 2, 3])).
inplace_case(47, lend_kept, [true, false, 7], value([1, 2, 3, 9, 2, 7])).

inplace_domain(true_flags, [small]).
inplace_domain(mark_multiples, [list(bool), small, small]).
inplace_domain(count_primes, [small]).
inplace_domain(no_zeros, [list(int)]).
inplace_domain(interleave, [list(int), small]).
inplace_domain(grid_row, [small]).
inplace_domain(alias_kept, [list(int)]).
inplace_domain(loop_alias, [small]).
inplace_domain(element_kept, [small]).
inplace_domain(consumed_kept, [list(bool)]).
inplace_domain(both, [list(bool), list(bool)]).
inplace_domain(same_twice, [list(bool)]).
inplace_domain(pick, [bool]).
inplace_domain(squares, [small]).
inplace_domain(reversed, [list(int)]).
inplace_domain(concat_kept, [list(int)]).
inplace_domain(grid_fill, [small]).
inplace_domain(shared_rows, [small]).
inplace_domain(read_between, [small]).
inplace_domain(twice_rows, [small]).
inplace_domain(kept_row, [small]).
inplace_domain(branch_row, [bool, small]).
inplace_domain(mark_count, [list(bool), small]).
inplace_domain(peek_marks, [small]).
inplace_domain(keep_back, [list(int), bool]).
inplace_domain(lend_kept, [bool, bool, small]).

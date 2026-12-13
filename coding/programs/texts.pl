%% coding/programs/texts.pl -- a program of strings, as the IR's terms.
%%
%%     texts_program(-Program)
%%     texts_case(?Id, ?Function, ?Args, ?Outcome)
%%     texts_domain(?Function, ?Sets)
%%
%% The third program of coding/ir/program.pl's terms (since 2.6.0), for
%% the string type: every string construct, each of its errors, and the
%% shapes a writer must get right with text -- a string made in a loop,
%% one code point at a time (reverse, upper), at its front and at its
%% back; two ends of a string read in one loop (palindrome); a slice by
%% indexes the caller gives (mid); the texts of numbers both ways
%% (add_texts, show, digits), with parse's int_overflow and not_a_number;
%% a code point made one past another (next_char: invalid_code past
%% 0x10FFFF and at the surrogates); literals past ASCII (greet); the
%% order of strings by code points (before, not_after: `é' is after
%% `z', and U+FFFF is before U+10000, which UTF-16 orders the other
%% way); a count of a one-character slice (count_of); and a loop of
%% concatenations whose count the caller gives (repeat).
%%
%% texts_domain/2 names, for each argument, the set of program_values/2
%% the agreement over many inputs takes it from.

:- set_prolog_flag(double_quotes, string).

texts_program(program(texts, [
    function(reverse, [param(s, string)], string,
             [assign(r, string("")), assign(i, int(0)),
              while(binary(lt, var(i), unary(len, var(s))),
                    [assign(r, binary(concat, unary(char, binary(code_at, var(s), var(i))), var(r))),
                     assign(i, binary(add, var(i), int(1)))]),
              return(var(r))]),
    function(palindrome, [param(s, string)], bool,
             [assign(i, int(0)), assign(j, binary(sub, unary(len, var(s)), int(1))),
              while(binary(lt, var(i), var(j)),
                    [if(binary(ne, binary(code_at, var(s), var(i)), binary(code_at, var(s), var(j))),
                        [return(bool(false))], []),
                     assign(i, binary(add, var(i), int(1))),
                     assign(j, binary(sub, var(j), int(1)))]),
              return(bool(true))]),
    function(upper, [param(s, string)], string,
             [assign(r, string("")), assign(i, int(0)),
              while(binary(lt, var(i), unary(len, var(s))),
                    [assign(c, binary(code_at, var(s), var(i))),
                     if(binary(and, binary(ge, var(c), int(97)), binary(le, var(c), int(122))),
                        [assign(c, binary(sub, var(c), int(32)))], []),
                     assign(r, binary(concat, var(r), unary(char, var(c)))),
                     assign(i, binary(add, var(i), int(1)))]),
              return(var(r))]),
    function(mid, [param(s, string), param(i, int), param(j, int)], string,
             [return(slice(var(s), var(i), var(j)))]),
    function(add_texts, [param(a, string), param(b, string)], string,
             [return(unary(str, binary(add, unary(parse, var(a)), unary(parse, var(b)))))]),
    function(show, [param(n, int)], string,
             [return(unary(str, var(n)))]),
    function(digits, [param(n, int)], int,
             [assign(t, unary(str, unary(abs, var(n)))),
              return(unary(len, var(t)))]),
    function(next_char, [param(s, string), param(i, int)], string,
             [return(unary(char, binary(add, binary(code_at, var(s), var(i)), int(1))))]),
    function(greet, [param(name, string)], string,
             [if(binary(eq, var(name), string("")), [raise(no_name)], []),
              return(binary(concat, binary(concat, string("Hello, "), var(name)),
                            string("! é€😀")))]),
    function(before, [param(a, string), param(b, string)], bool,
             [return(binary(lt, var(a), var(b)))]),
    function(not_after, [param(a, string), param(b, string)], bool,
             [return(binary(and, binary(le, var(a), var(b)),
                                 binary(ne, var(b), string("~"))))]),
    function(count_of, [param(s, string), param(c, string)], int,
             [if(binary(ne, unary(len, var(c)), int(1)), [raise(not_one_character)], []),
              assign(n, int(0)), assign(i, int(0)),
              while(binary(lt, var(i), unary(len, var(s))),
                    [if(binary(eq, slice(var(s), var(i), binary(add, var(i), int(1))), var(c)),
                        [assign(n, binary(add, var(n), int(1)))], []),
                     assign(i, binary(add, var(i), int(1)))]),
              return(var(n))]),
    function(repeat, [param(s, string), param(n, int)], string,
             [if(binary(lt, var(n), int(0)), [raise(negative)], []),
              assign(r, string("")), assign(k, int(0)),
              while(binary(lt, var(k), var(n)),
                    [assign(r, binary(concat, var(r), var(s))),
                     assign(k, binary(add, var(k), int(1)))]),
              return(var(r))])
])).

texts_case(1, reverse, ["abc"], value("cba")).
texts_case(2, reverse, ["héllo😀"], value("😀olléh")).
texts_case(3, reverse, [""], value("")).
texts_case(4, palindrome, ["racecar"], value(true)).
texts_case(5, palindrome, ["ab"], value(false)).
texts_case(6, palindrome, [""], value(true)).
texts_case(7, upper, ["Hello, wörld"], value("HELLO, WöRLD")).
texts_case(8, mid, ["abcdef", 1, 4], value("bcd")).
texts_case(9, mid, ["abc", 2, 1], raised(index_error)).
texts_case(10, mid, ["abc", 0, 4], raised(index_error)).
texts_case(11, mid, ["abc", -1, 2], raised(index_error)).
texts_case(12, mid, ["日本語", 1, 3], value("本語")).
texts_case(13, add_texts, ["12", "-30"], value("-18")).
texts_case(14, add_texts, ["007", "-0"], value("7")).
texts_case(15, add_texts, ["9223372036854775807", "1"], raised(int_overflow)).
texts_case(16, add_texts, ["9223372036854775808", "x"], raised(int_overflow)).
texts_case(17, add_texts, ["+1", "1"], raised(not_a_number)).
texts_case(18, add_texts, [" 1", "1"], raised(not_a_number)).
texts_case(19, add_texts, ["١", "1"], raised(not_a_number)).
texts_case(20, add_texts, ["-", "1"], raised(not_a_number)).
texts_case(21, show, [-9223372036854775808], value("-9223372036854775808")).
texts_case(22, digits, [-100], value(3)).
texts_case(23, digits, [-9223372036854775808], raised(int_overflow)).
texts_case(24, next_char, ["a", 0], value("b")).
texts_case(25, next_char, ["\x10FFFF\", 0], raised(invalid_code)).
texts_case(26, next_char, ["\xD7FF\", 0], raised(invalid_code)).
texts_case(27, next_char, ["a", 1], raised(index_error)).
texts_case(28, greet, ["Ada"], value("Hello, Ada! é€😀")).
texts_case(29, greet, [""], raised(no_name)).
texts_case(30, before, ["z", "é"], value(true)).
texts_case(31, before, ["\xFFFF\", "\x10000\"], value(true)).
texts_case(32, before, ["ab", "a"], value(false)).
texts_case(33, not_after, ["a", "a"], value(true)).
texts_case(34, not_after, ["a", "~"], value(false)).
texts_case(35, count_of, ["banana", "a"], value(3)).
texts_case(36, count_of, ["banana", "an"], raised(not_one_character)).
texts_case(37, repeat, ["ab", 3], value("ababab")).
texts_case(38, repeat, ["ab", -1], raised(negative)).
texts_case(39, repeat, ["", 5], value("")).

texts_domain(reverse, [string]).
texts_domain(palindrome, [string]).
texts_domain(upper, [string]).
texts_domain(mid, [string, small, small]).
texts_domain(add_texts, [string, string]).
texts_domain(show, [int]).
texts_domain(digits, [int]).
texts_domain(next_char, [string, small]).
texts_domain(greet, [string]).
texts_domain(before, [string, string]).
texts_domain(not_after, [string, string]).
texts_domain(count_of, [string, string]).
texts_domain(repeat, [string, small]).

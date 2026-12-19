%% A program of the IR that makes and reads strings with each construct
%% the Cicili writer writes as string views (2.86.0): concat (in place
%% where the first operand ends at the top, a char moved back over it, a
%% copy where it does not), slice, code_at, len, char, str, parse, the
%% order of two strings, t_string, t_codes, t_chars, the atom of a string
%% made, atomic_text. test/repo.pl's cicili_strings writes it as Cicili,
%% builds it as a module of Cocolog's, and holds each goal below to the
%% IR's reference (program_call/4).

:- module(cicili_strings, [cst_program/1, cst_entries/1, cst_goal/2]).

:- set_prolog_flag(double_quotes, string).

cst_program(program(cst, [
  table(names, string, string, ["a"-"x", "k"-"v"]),
  function(p_concat, [param(a, term), param(b, term), param(r, term)], pred,
           [if(unify(var(r), t_string(binary(concat, atomic_text(var(a)), atomic_text(var(b))))), [succeed], [fail])]),
  function(p_slice, [param(s, term), param(i, term), param(j, term), param(r, term)], pred,
           [if(unify(var(r), t_string(slice(atomic_text(var(s)), int_value(var(i)), int_value(var(j))))), [succeed], [fail])]),
  function(p_at, [param(s, term), param(i, term), param(r, term)], pred,
           [if(unify(var(r), t_int(binary(code_at, atomic_text(var(s)), int_value(var(i))))), [succeed], [fail])]),
  function(p_len, [param(s, term), param(r, term)], pred,
           [if(unify(var(r), t_int(unary(len, atomic_text(var(s))))), [succeed], [fail])]),
  function(p_char, [param(i, term), param(r, term)], pred,
           [if(unify(var(r), t_string(unary(char, int_value(var(i))))), [succeed], [fail])]),
  function(p_str, [param(i, term), param(r, term)], pred,
           [if(unify(var(r), t_string(unary(str, int_value(var(i))))), [succeed], [fail])]),
  function(p_parse, [param(s, term), param(r, term)], pred,
           [if(unify(var(r), t_int(unary(parse, atomic_text(var(s))))), [succeed], [fail])]),
  function(p_cmp, [param(a, term), param(b, term), param(r, term)], pred,
           [assign(x, atomic_text(var(a))), assign(y, atomic_text(var(b))),
            assign(o, string("")),
            if(binary(lt, var(x), var(y)), [assign(o, binary(concat, var(o), string("lt ")))], []),
            if(binary(le, var(x), var(y)), [assign(o, binary(concat, var(o), string("le ")))], []),
            if(binary(eq, var(x), var(y)), [assign(o, binary(concat, var(o), string("eq ")))], []),
            if(binary(ne, var(x), var(y)), [assign(o, binary(concat, var(o), string("ne ")))], []),
            if(binary(ge, var(x), var(y)), [assign(o, binary(concat, var(o), string("ge ")))], []),
            if(binary(gt, var(x), var(y)), [assign(o, binary(concat, var(o), string("gt")))], []),
            if(unify(var(r), t_atom(var(o))), [succeed], [fail])]),
  function(p_build, [param(s, term), param(r, term)], pred,
           [assign(t, atomic_text(var(s))), assign(n, unary(len, var(t))), assign(i, int(0)),
            assign(acc, string("")), assign(rev, string("")),
            while(binary(lt, var(i), var(n)),
                  [assign(c, binary(code_at, var(t), var(i))),
                   assign(acc, binary(concat, var(acc), unary(char, var(c)))),
                   assign(rev, binary(concat, unary(char, var(c)), var(rev))),
                   assign(i, binary(add, var(i), int(1)))]),
            assign(x, var(acc)),
            assign(acc, binary(concat, var(acc), string("!"))),
            assign(y, slice(var(acc), int(0), unary(len, var(x)))),
            assign(z, binary(concat, binary(concat, var(x), string("|")), var(acc))),
            assign(w, binary(concat, var(y), unary(str, var(n)))),
            if(unify(var(r), t_compound(string("b"), [t_string(var(acc)), t_string(var(rev)), t_string(var(x)),
                                                      t_string(var(y)), t_string(var(z)), t_string(var(w))])),
               [succeed], [fail])]),
  function(p_digits, [param(k, term), param(r, term)], pred,
           [assign(n, int_value(var(k))), assign(i, int(0)), assign(acc, string("")),
            while(binary(lt, var(i), var(n)),
                  [assign(acc, binary(concat, var(acc), unary(str, var(i)))),
                   assign(acc, binary(concat, var(acc), string(","))),
                   assign(i, binary(add, var(i), int(1)))]),
            if(unify(var(r), t_compound(string("d"), [t_int(unary(len, var(acc))), t_string(slice(var(acc), int(0), int(20)))])),
               [succeed], [fail])]),
  function(p_codes, [param(s, term), param(r, term)], pred,
           [if(unify(var(r), t_codes(atomic_text(var(s)), t_atom(string("end")))), [succeed], [fail])]),
  function(p_chars, [param(s, term), param(r, term)], pred,
           [if(unify(var(r), t_chars(atomic_text(var(s)), t_nil)), [succeed], [fail])]),
  function(p_atom, [param(s, term), param(r, term)], pred,
           [if(unify(var(r), t_atom(binary(concat, atomic_text(var(s)), string("é")))), [succeed], [fail])]),
  %% a text of 2K characters, a char and a literal appended where the
  %% last ended, each turn; then read whole by index, its length asked at
  %% each read: its length, the number of its codes 233, its last code
  %% (its cost K, not K squared)
  function(p_append, [param(k, term), param(r, term)], pred,
           [assign(n, int_value(var(k))), assign(i, int(0)), assign(acc, string("")),
            while(binary(lt, var(i), var(n)),
                  [assign(acc, binary(concat, var(acc), unary(char, int(233)))),
                   assign(acc, binary(concat, var(acc), string("-"))),
                   assign(i, binary(add, var(i), int(1)))]),
            assign(i, int(0)), assign(m, int(0)), assign(c, int(-1)),
            while(binary(lt, var(i), unary(len, var(acc))),
                  [assign(c, binary(code_at, var(acc), var(i))),
                   if(binary(eq, var(c), int(233)), [assign(m, binary(add, var(m), int(1)))], []),
                   assign(i, binary(add, var(i), int(1)))]),
            if(unify(var(r), t_compound(string("a"), [t_int(unary(len, var(acc))), t_int(var(m)), t_int(var(c))])),
               [succeed], [fail])]),
  %% a string a function of no other raise makes and answers (its mode
  %% the raising one: memory may be refused), called by an entry
  function(twice, [param(s, string)], string, [return(binary(concat, var(s), var(s)))]),
  function(p_twice, [param(a, term), param(r, term)], pred,
           [if(unify(var(r), t_string(call(twice, [atomic_text(var(a))]))), [succeed], [fail])]),
  %% (2.87.0) literals with a quote, a backslash, a newline, a tab, `??='
  %% and a code past ASCII; a compound's name and an atom's with them
  function(p_lit, [param(r, term)], pred,
           [assign(s, binary(concat, string("a\"b\\c\nd??=e\tf'g?"), string("é"))),
            if(unify(var(r), t_compound(string("it's\n\"q\" \\ ok"),
                                        [t_string(var(s)), t_atom(string("x\\y\"z?")), t_int(unary(len, var(s)))])),
               [succeed], [fail])]),
  %% (2.87.0) a table of strings: an entry put, one put again from its
  %% own value read, one removed, one of a key with a quote put and read
  function(p_tab, [param(r, term)], pred,
           [table_put(names, string("b"), string("y")),
            assign(g0, table_get(names, string("a"))),
            table_put(names, string("a"), binary(concat, table_get(names, string("a")), string("z"))),
            assign(g1, table_get(names, string("a"))),
            assign(h1, table_has(names, string("b"))),
            table_remove(names, string("b")),
            assign(h2, table_has(names, string("b"))),
            table_put(names, string("é\"q"), unary(char, int(233))),
            table_put(names, string("é\"q"), binary(concat, table_get(names, string("é\"q")), table_get(names, string("a")))),
            assign(g2, table_get(names, string("é\"q"))),
            if(binary(and, var(h1), unary(not, var(h2))), [], [fail]),
            if(unify(var(r), t_compound(string("t"), [t_string(var(g0)), t_string(var(g1)), t_string(var(g2))])), [succeed], [fail])]),
  %% a table read by a function of a value and of no other raise (its
  %% mode the raising one: a key not there raises key_error)
  function(tget, [param(k, string)], string, [return(table_get(names, var(k)))]),
  function(p_tget, [param(k, term), param(r, term)], pred,
           [if(unify(var(r), t_string(call(tget, [atomic_text(var(k))]))), [succeed], [fail])]),
  function(p_tabmiss, [param(r, term)], pred,
           [if(unify(var(r), t_string(table_get(names, string("c")))), [succeed], [fail])]),
  %% two chars, the second made after the first and held by a variable:
  %% the concat of the two copies, and the second stays itself
  function(p_pair, [param(r, term)], pred,
           [assign(x, unary(char, int(97))), assign(y, unary(char, int(98))),
            assign(z, binary(concat, var(x), var(y))),
            if(unify(var(r), t_compound(string("p"), [t_string(var(z)), t_string(var(y)), t_string(var(x))])),
               [succeed], [fail])])
  ])).

cst_entries([p_concat-3, p_slice-4, p_at-3, p_len-2, p_char-2, p_str-2, p_parse-2, p_cmp-3, p_build-2,
             p_digits-2, p_codes-2, p_chars-2, p_atom-2, p_append-2, p_pair-1, p_twice-2, p_lit-1, p_tab-1, p_tabmiss-1, p_tget-2]).

cst_txt(''). cst_txt(a). cst_txt(abc). cst_txt('héllo'). cst_txt('日本語'). cst_txt('😀x😀'). cst_txt('a b').
cst_txt(ab). cst_txt(abd). cst_txt('é'). cst_txt(e). cst_txt(z). cst_txt(123). cst_txt(-5). cst_txt(1.5).
cst_txt(S) :- atom_string(str, S).
cst_txt([]).
%% two strings a call reads into its own blocks, one after the other: the
%% second where the first stood, which a read by index must not take for
%% the first
cst_txt(S) :- member(A, ['ééé', aaaaaa]), atom_string(A, S).
cst_idx(-1). cst_idx(0). cst_idx(1). cst_idx(2). cst_idx(3). cst_idx(5). cst_idx(100).
cst_code(-1). cst_code(0). cst_code(1). cst_code(65). cst_code(233). cst_code(0xD800). cst_code(0xDFFF).
cst_code(0xE000). cst_code(0x10FFFF). cst_code(0x110000). cst_code(128512).
cst_num(0). cst_num(7). cst_num(-7). cst_num(9223372036854775807). cst_num(-9223372036854775808).
cst_ptxt(''). cst_ptxt('-'). cst_ptxt('0'). cst_ptxt('-0'). cst_ptxt('123'). cst_ptxt('-123'). cst_ptxt('+1').
cst_ptxt(' 1'). cst_ptxt('1 '). cst_ptxt('12a'). cst_ptxt('9223372036854775807'). cst_ptxt('9223372036854775808').
cst_ptxt('-9223372036854775808'). cst_ptxt('-9223372036854775809'). cst_ptxt('٣'). cst_ptxt('007').
cst_ptxt('-00'). cst_ptxt('99999999999999999999').

%% cst_goal(Name, Args): the goals, each a call of an entry
cst_goal(p_concat, [A, B, _]) :- cst_txt(A), cst_txt(B).
cst_goal(p_slice, [S, I, J, _]) :- cst_txt(S), cst_idx(I), cst_idx(J).
cst_goal(p_at, [S, I, _]) :- cst_txt(S), cst_idx(I).
cst_goal(p_len, [S, _]) :- cst_txt(S).
cst_goal(p_len, [_, _]).
cst_goal(p_char, [C, _]) :- cst_code(C).
cst_goal(p_str, [N, _]) :- cst_num(N).
cst_goal(p_parse, [S, _]) :- cst_ptxt(S).
cst_goal(p_cmp, [A, B, _]) :- cst_txt(A), cst_txt(B).
cst_goal(p_build, [S, _]) :- cst_txt(S).
cst_goal(p_digits, [K, _]) :- member(K, [0, 1, 12, 1000]).
cst_goal(p_codes, [S, _]) :- cst_txt(S).
cst_goal(p_chars, [S, _]) :- cst_txt(S).
cst_goal(p_atom, [S, _]) :- cst_txt(S).
cst_goal(p_atom, [f(x), _]).
cst_goal(p_append, [K, _]) :- member(K, [0, 1, 50]).
cst_goal(p_pair, [_]).
cst_goal(p_twice, [S, _]) :- cst_txt(S).
cst_goal(p_lit, [_]).
cst_goal(p_tab, [_]).
cst_goal(p_tabmiss, [_]).
%% a key p_tab does not touch: the module keeps its table between calls,
%% the reference starts each call from the first entries
cst_goal(p_tget, [K, _]) :- member(K, [k, c]).

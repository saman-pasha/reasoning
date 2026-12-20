%% A program of the IR that writes terms as swipl's PL_get_text() writes
%% them under CVT_WRITE, CVT_WRITEQ and CVT_WRITE_CANONICAL (2.91.0):
%% written_text, quoted_text and canonical_text, a text's length in code
%% points, a text with a literal appended where it ends, and a function
%% of a string value that writes one (a function that can raise).
%% test/repo.pl's cicili_written writes it as Cicili over a target SDK
%% that has coco_m_write_term_text (Cocolog 3.90.0), builds it as a
%% module of that Cocolog, and holds each goal below to the IR's
%% reference (program_call/4), run in the same process.

:- module(cicili_written, [cwt_program/1, cwt_entries/1, cwt_goal/2]).

:- set_prolog_flag(double_quotes, string).

cwt_program(program(cwt, [
  function(w, [param(x, term), param(s, term)], pred,
           [if(unify(var(s), t_string(written_text(var(x)))), [succeed], [fail])]),
  function(q, [param(x, term), param(s, term)], pred,
           [if(unify(var(s), t_string(quoted_text(var(x)))), [succeed], [fail])]),
  function(c, [param(x, term), param(s, term)], pred,
           [if(unify(var(s), t_string(canonical_text(var(x)))), [succeed], [fail])]),
  function(wl, [param(x, term), param(n, term)], pred,
           [if(unify(var(n), t_int(unary(len, quoted_text(var(x))))), [succeed], [fail])]),
  function(wc, [param(x, term), param(s, term)], pred,
           [if(unify(var(s), t_string(binary(concat, written_text(var(x)), string("!")))), [succeed], [fail])]),
  function(tq, [param(x, term)], string, [return(quoted_text(var(x)))]),
  function(wt, [param(x, term), param(s, term)], pred,
           [if(unify(var(s), t_string(call(tq, [var(x)]))), [succeed], [fail])])
  ])).

cwt_entries([w-2, q-2, c-2, wl-2, wc-2, wt-2]).

cwt_goal(F, [X, _]) :- member(F, [w, q, c, wl, wc, wt]), cwt_term(X).

cwt_term(T) :-
    member(T, ['A b', 'don''t', 1+2, - 1, -(1), -(-(1)), 1-(-1), a:b:c, '$VAR'(1), '$VAR'('Foo'),
               '$VAR'(27), [a, b|c], "str", "it's", {x, y}, 'é', 'λx', 'a\nb', 1.0, -0.0, 1.0e10,
               123456789012345678, f(a;b), (a:-b, c), [], '[]', {}, '{}'(x), 'hello world'(x),
               f(- 1), 2 ** -1, \+ a, (a, b), f((a, b)), 'X', a=b, [a|[]], f(-), - (1), 1 - 2 - 3,
               1 - (2 - 3), -(a), -(-(a)), 'hello'(world), ''(x), '', ' ']).

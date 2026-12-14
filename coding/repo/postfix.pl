%% coding/repo/postfix.pl -- COCOLOG'S POSTFIX OPERATORS AS ORACLE GOALS
%% (2.26.0; REPOSITORY-PLAN.md, stage 0).
%%
%% Cocolog's NOTDONE.md (3.78.21, 2026-11-26) has "Postfix operators: notes
%% from the paused work": three tables of swipl 9.0.4's answers (op/3 and
%% current_op/3, reading, writing). This file is those tables as goals of
%% the oracle (coding/repo/oracle.pl), each with swipl's whole answer
%% (`context(true)': a syntax error's place included). The answers are
%% what swipl 9.0.4 gave on 2026-12-14, written by the oracle's own run,
%% and each was checked against the notes' row: every row of the notes
%% holds. The notes leave out one declaration, `op(200, xf, '++')', which
%% their `'++'(a)' rows need; it is in the prelude here.
%%
%%     postfix_prelude(Goals)       the declarations, run first
%%     postfix_pre(Goal, Swipl)     each declaration's answer
%%     postfix_case(Batch, Goal, Swipl)
%%         Batch `prelude': run in one batch after the declarations;
%%         `alone': run in a batch of its own with no prelude, as each
%%         changes the operators the goals after it would see
%%     postfix_cocolog_same(Goal)   the goals Cocolog 3.82, which has no
%%                                  postfix operator, answers as swipl
%%                                  does (67 of the 77 differ)
%%
%% test/repo.pl holds swipl to these answers, and a Cocolog with
%% no postfix operator to postfix_cocolog_same/1: the gap, measured.

postfix_prelude(['op(200, xf, ff)','op(200, yf, gg)','op(300, xf, tf)','op(500, xf, fv)','op(800, xf, hi)','op(1100, xf, hh)','op(500, yfx, ip)','op(200, xf, ip)','op(200, fy, pq)','op(200, xf, pq)','op(200, fx, gx)','op(200, xf, \'++\')']).

postfix_pre('op(200, xf, ff)',
    'answers([op(200,xf,ff)],"")').
postfix_pre('op(200, yf, gg)',
    'answers([op(200,yf,gg)],"")').
postfix_pre('op(300, xf, tf)',
    'answers([op(300,xf,tf)],"")').
postfix_pre('op(500, xf, fv)',
    'answers([op(500,xf,fv)],"")').
postfix_pre('op(800, xf, hi)',
    'answers([op(800,xf,hi)],"")').
postfix_pre('op(1100, xf, hh)',
    'answers([op(1100,xf,hh)],"")').
postfix_pre('op(500, yfx, ip)',
    'answers([op(500,yfx,ip)],"")').
postfix_pre('op(200, xf, ip)',
    'answers([op(200,xf,ip)],"")').
postfix_pre('op(200, fy, pq)',
    'answers([op(200,fy,pq)],"")').
postfix_pre('op(200, xf, pq)',
    'answers([op(200,xf,pq)],"")').
postfix_pre('op(200, fx, gx)',
    'answers([op(200,fx,gx)],"")').
postfix_pre('op(200, xf, \'++\')',
    'answers([op(200,xf,++)],"")').

postfix_case(prelude, 'term_to_atom(T, \'a ff\')',
    'answers([term_to_atom(ff(a),\'a ff\')],"")').
postfix_case(prelude, 'term_to_atom(T, \'a gg gg\')',
    'answers([term_to_atom(gg(gg(a)),\'a gg gg\')],"")').
postfix_case(prelude, 'term_to_atom(T, \'a ff ff\')',
    'error(error(syntax_error(operator_clash),string("a ff ff . ",4)))').
postfix_case(prelude, 'term_to_atom(T, \'a ff ff b\')',
    'error(error(syntax_error(operator_clash),string("a ff ff b . ",4)))').
postfix_case(prelude, 'term_to_atom(T, \'x = a ff ff b\')',
    'error(error(syntax_error(operator_expected),string("x = a ff ff b . ",11)))').
postfix_case(prelude, 'term_to_atom(T, \'a ff gg\')',
    'answers([term_to_atom(gg(ff(a)),\'a ff gg\')],"")').
postfix_case(prelude, 'term_to_atom(T, \'a gg ff\')',
    'error(error(syntax_error(operator_clash),string("a gg ff . ",4)))').
postfix_case(prelude, 'term_to_atom(T, \'- a ff\')',
    'answers([term_to_atom(-(ff(a)),\'- a ff\')],"")').
postfix_case(prelude, 'term_to_atom(T, \'- a gg\')',
    'answers([term_to_atom(gg(-(a)),\'- a gg\')],"")').
postfix_case(prelude, 'term_to_atom(T, \'- a tf\')',
    'answers([term_to_atom(tf(-(a)),\'- a tf\')],"")').
postfix_case(prelude, 'term_to_atom(T, \'x = a ff\')',
    'answers([term_to_atom(=(x,ff(a)),\'x = a ff\')],"")').
postfix_case(prelude, 'term_to_atom(T, \'x = a hi\')',
    'answers([term_to_atom(hi(=(x,a)),\'x = a hi\')],"")').
postfix_case(prelude, 'term_to_atom(T, \'a, b hh\')',
    'answers([term_to_atom(hh(\',\'(a,b)),\'a, b hh\')],"")').
postfix_case(prelude, 'term_to_atom(T, \'a hh, b\')',
    'error(error(syntax_error(operator_clash),string("a hh, b . ",3)))').
postfix_case(prelude, 'term_to_atom(T, \'x - a fv\')',
    'error(error(syntax_error(operator_clash),string("x - a fv . ",2)))').
postfix_case(prelude, 'term_to_atom(T, \'gx a ff\')',
    'error(error(syntax_error(operator_clash),string("gx a ff . ",1)))').
postfix_case(prelude, 'term_to_atom(T, \'a ff b\')',
    'error(error(syntax_error(operator_expected),string("a ff b . ",4)))').
postfix_case(prelude, 'term_to_atom(T, \'a ff(b)\')',
    'error(error(syntax_error(operator_expected),string("a ff(b) . ",3)))').
postfix_case(prelude, 'term_to_atom(T, \'f(a ff)\')',
    'answers([term_to_atom(f(ff(a)),\'f(a ff)\')],"")').
postfix_case(prelude, 'term_to_atom(T, \'[a ff|T]\')',
    'answers([term_to_atom([ff(a)|A],\'[a ff|T]\')],"")').
postfix_case(prelude, 'term_to_atom(T, \'{a ff}\')',
    'answers([term_to_atom({ff(a)},\'{a ff}\')],"")').
postfix_case(prelude, 'term_to_atom(T, \'- tf\')',
    'answers([term_to_atom(tf(-),\'- tf\')],"")').
postfix_case(prelude, 'term_to_atom(T, \'- ff\')',
    'answers([term_to_atom(-(ff),\'- ff\')],"")').
postfix_case(prelude, 'term_to_atom(T, \'a ip\')',
    'answers([term_to_atom(ip(a),\'a ip\')],"")').
postfix_case(prelude, 'term_to_atom(T, \'a ip ip\')',
    'answers([term_to_atom(ip(ip(a)),\'a ip ip\')],"")').
postfix_case(prelude, 'term_to_atom(T, \'a ip = b\')',
    'answers([term_to_atom(=(ip(a),b),\'a ip = b\')],"")').
postfix_case(prelude, 'term_to_atom(T, \'a ip, b\')',
    'answers([term_to_atom(\',\'(ip(a),b),\'a ip, b\')],"")').
postfix_case(prelude, 'term_to_atom(T, \'a ip hi\')',
    'answers([term_to_atom(hi(ip(a)),\'a ip hi\')],"")').
postfix_case(prelude, 'term_to_atom(T, \'a ip ff\')',
    'answers([term_to_atom(ip(a,ff),\'a ip ff\')],"")').
postfix_case(prelude, 'term_to_atom(T, \'a ip - b\')',
    'answers([term_to_atom(ip(a,-(b)),\'a ip - b\')],"")').
postfix_case(prelude, 'term_to_atom(T, \'a ip | b\')',
    'error(error(syntax_error(quoted_punctuation),string("a ip | b . ",4)))').
postfix_case(prelude, 'term_to_atom(T, \'a hi = b\')',
    'error(error(syntax_error(operator_clash),string("a hi = b . ",4)))').
postfix_case(prelude, 'format(atom(A), \'~q\', [ff(a)])',
    'answers([format(atom(\'a ff\'),\'~q\',[ff(a)])],"")').
postfix_case(prelude, 'format(atom(A), \'~q\', [gg(gg(a))])',
    'answers([format(atom(\'a gg gg\'),\'~q\',[gg(gg(a))])],"")').
postfix_case(prelude, 'format(atom(A), \'~q\', [ff(1)])',
    'answers([format(atom(\'1 ff\'),\'~q\',[ff(1)])],"")').
postfix_case(prelude, 'format(atom(A), \'~q\', [ff(-1)])',
    'answers([format(atom(\'-1 ff\'),\'~q\',[ff(-1)])],"")').
postfix_case(prelude, 'format(atom(A), \'~q\', [ff(ff(a))])',
    'answers([format(atom(\'(a ff)ff\'),\'~q\',[ff(ff(a))])],"")').
postfix_case(prelude, 'format(atom(A), \'~q\', [ff(-(a))])',
    'answers([format(atom(\'(-a)ff\'),\'~q\',[ff(-(a))])],"")').
postfix_case(prelude, 'format(atom(A), \'~q\', [ff(-(1))])',
    'answers([format(atom(\'(- 1)ff\'),\'~q\',[ff(-(1))])],"")').
postfix_case(prelude, 'format(atom(A), \'~q\', [ff(ff)])',
    'answers([format(atom(\'(ff)ff\'),\'~q\',[ff(ff)])],"")').
postfix_case(prelude, 'format(atom(A), \'~q\', [ff+a])',
    'answers([format(atom(\'(ff)+a\'),\'~q\',[+(ff,a)])],"")').
postfix_case(prelude, 'format(atom(A), \'~q\', [-(ff)])',
    'answers([format(atom(\'- (ff)\'),\'~q\',[-(ff)])],"")').
postfix_case(prelude, 'format(atom(A), \'~q\', [-(ff(a))])',
    'answers([format(atom(\'-a ff\'),\'~q\',[-(ff(a))])],"")').
postfix_case(prelude, 'format(atom(A), \'~q\', [hi(a=b)])',
    'answers([format(atom(\'a=b hi\'),\'~q\',[hi(=(a,b))])],"")').
postfix_case(prelude, 'format(atom(A), \'~q\', [hi(a)=b])',
    'answers([format(atom(\'(a hi)=b\'),\'~q\',[=(hi(a),b)])],"")').
postfix_case(prelude, 'format(atom(A), \'~q\', [ff([])])',
    'answers([format(atom(\'[]ff\'),\'~q\',[ff([])])],"")').
postfix_case(prelude, 'format(atom(A), \'~q\', [ff(f(x))])',
    'answers([format(atom(\'f(x)ff\'),\'~q\',[ff(f(x))])],"")').
postfix_case(prelude, 'format(atom(A), \'~q\', [\'++\'(a)])',
    'answers([format(atom(\'a++\'),\'~q\',[++(a)])],"")').
postfix_case(prelude, 'format(atom(A), \'~q\', [\'++\'(\'++\'(a))])',
    'answers([format(atom(\'(a++)++\'),\'~q\',[++(++(a))])],"")').
postfix_case(prelude, 'string_chars(S, [s]), format(atom(A), \'~q\', [ff(S)])',
    'answers([\',\'(string_chars("s",[s]),format(atom(\'"s"ff\'),\'~q\',[ff("s")]))],"")').
postfix_case(prelude, 'with_output_to(string(S), write_canonical(ff(a)))',
    'answers([with_output_to(string("ff(a)"),write_canonical(ff(a)))],"")').
postfix_case(prelude, 'with_output_to(string(S), write_term(ff(a), [ignore_ops(true)]))',
    'answers([with_output_to(string("ff(a)"),write_term(ff(a),[ignore_ops(true)]))],"")').
postfix_case(prelude, 'with_output_to(string(S), portray_clause((h :- ff(a))))',
    'answers([with_output_to(string("h :-\\n    a ff.\\n"),portray_clause(:-(h,ff(a))))],"")').
postfix_case(prelude, 'term_string(T, \'a ff + b gg\', [subterm_positions(P)])',
    'answers([term_string(+(ff(a),gg(b)),\'a ff + b gg\',[subterm_positions(term_position(0,11,5,6,[term_position(0,4,2,4,[-(0,1)]),term_position(7,11,9,11,[-(7,8)])]))])],"")').
postfix_case(prelude, 'findall(P-T, current_op(P, T, ip), L)',
    'answers([findall(-(A,B),current_op(A,B,ip),[-(500,yfx),-(200,xf)])],"")').
postfix_case(prelude, 'findall(P-T, current_op(P, T, pq), L)',
    'answers([findall(-(A,B),current_op(A,B,pq),[-(200,fy),-(200,xf)])],"")').
postfix_case(alone, 'catch(op(200, xf, \',\'), E, true)',
    'answers([catch(op(200,xf,\',\'),error(permission_error(modify,operator,\',\'),context(:(system,/(op,3)),A)),true)],"")').
postfix_case(alone, 'catch(op(200, xf, \'|\'), E, true)',
    'answers([catch(op(200,xf,\'|\'),error(permission_error(create,operator,\'|\'),context(:(system,/(op,3)),A)),true)],"")').
postfix_case(alone, 'catch(op(1100, xf, \'|\'), E, true)',
    'answers([catch(op(1100,xf,\'|\'),error(permission_error(create,operator,\'|\'),context(:(system,/(op,3)),A)),true)],"")').
postfix_case(alone, 'op(200, xf, []), findall(P-T, current_op(P, T, []), L)',
    'answers([\',\'(op(200,xf,[]),findall(-(A,B),current_op(A,B,[]),[-(200,xf)]))],"")').
postfix_case(alone, 'op(200, xf, \'[]\'), findall(P-T, current_op(P, T, \'[]\'), L)',
    'answers([\',\'(op(200,xf,\'[]\'),findall(-(A,B),current_op(A,B,\'[]\'),[-(200,xf)]))],"")').
postfix_case(alone, 'op(200, xf, {}), findall(P-T, current_op(P, T, {}), L)',
    'answers([\',\'(op(200,xf,{}),findall(-(A,B),current_op(A,B,{}),[-(200,xf)]))],"")').
postfix_case(alone, 'op(200, xf, ff), op(0, xf, ff), findall(P-T, current_op(P, T, ff), L)',
    'answers([\',\'(op(200,xf,ff),\',\'(op(0,xf,ff),findall(-(A,B),current_op(A,B,ff),[])))],"")').
postfix_case(alone, 'op(200, xf, ff), op(300, xf, ff), findall(P-T, current_op(P, T, ff), L)',
    'answers([\',\'(op(200,xf,ff),\',\'(op(300,xf,ff),findall(-(A,B),current_op(A,B,ff),[-(300,xf)])))],"")').
postfix_case(alone, 'findall(N, ( current_op(_, T, N), ( T == xf ; T == yf ) ), L)',
    'answers([findall(A,\',\'(current_op(B,C,A),;(==(C,xf),==(C,yf))),[])],"")').

postfix_cocolog_same('op(500, yfx, ip)').
postfix_cocolog_same('op(200, fy, pq)').
postfix_cocolog_same('op(200, fx, gx)').
postfix_cocolog_same('term_to_atom(T, \'- ff\')').
postfix_cocolog_same('term_to_atom(T, \'a ip ff\')').
postfix_cocolog_same('term_to_atom(T, \'a ip - b\')').
postfix_cocolog_same('term_to_atom(T, \'a ip | b\')').
postfix_cocolog_same('with_output_to(string(S), write_canonical(ff(a)))').
postfix_cocolog_same('with_output_to(string(S), write_term(ff(a), [ignore_ops(true)]))').
postfix_cocolog_same('findall(N, ( current_op(_, T, N), ( T == xf ; T == yf ) ), L)').

%% coding/ir/program.pl and its writers -- a program as a term, written
%% as code by rules alone (since 2.1.0).
%%
%%     cocolog -s test/program.pl        from this repository's root
%%
%% THE REFERENCE IS THE MEANING. program_call/4 runs the IR itself; a
%% writer's program is run as a process of its own (coding/compiler/
%% run.pl) on the same calls, and each outcome must be the same term:
%% the stated cases of coding/programs/calculator.pl, shapes.pl,
%% texts.pl (strings, since 2.6.0), lists.pl (lists, since 2.7.0) and
%% inplace.pl (lists changed in place, since 2.22.0), then
%% every function over the edges of its arguments' types
%% (program_values/2). Each writer -- Cocolog, Python (since 2.2.0), C
%% (since 2.3.0) -- is held to the same sections. And systems code (since
%% 2.32.0): coding/programs/predicates.pl's terms, predicates, errors,
%% tables and host calls held to the reference, and each writer of values
%% alone refusing it. No model is asked anything here.

:- use_module('test/prelude.pl').
:- use_module('coding/compiler/run.pl').
:- use_module('coding/programs/calculator.pl').
:- use_module('coding/programs/shapes.pl').
:- use_module('coding/programs/texts.pl').
:- use_module('coding/programs/lists.pl').
:- use_module('coding/programs/inplace.pl').
:- use_module('coding/programs/predicates.pl').
:- use_module('coding/compiler/cicili.pl').
:- use_module(library(reasoning/coding/repo/options)).
:- use_module(library(reasoning/coding/repo/option_ir)).
:- use_module(library(reasoning/coding/repo/loop)).

main :-
    forall(member(S, [checker, reference, in_place, systems, cicili_text,
                      written_cases(cocolog), written_edges(cocolog),
                      cocolog_text, refusal(cocolog), names(cocolog),
                      written_cases(python), written_edges(python),
                      python_text, refusal(python), names(python),
                      written_cases(c), written_edges(c),
                      c_text, refusal(c), names(c),
                      cicilang_target]),
           once(S)),
    checks_done.

%% ---- systems code (2.32.0): terms, predicates, errors, tables, hosts ----------------

systems :-
    section('systems code: terms, predicates, errors, tables, host calls'),
    predicates_program(P),
    program_check(P, E0),
    check('the program of predicates passes the check', E0, []),
    findall(I-R, ( predicates_case(I, F, As, Os, Want, After),
                   program_call(P, F, As, Os, O),
                   ( O == Want, call(After) -> R = ok ; R = got(O) ) ), Rs),
    findall(I, member(I-ok, Rs), Oks),
    findall(I-R, ( member(I-R, Rs), R \== ok ), Bad),
    length(Oks, NOk),
    check('each case of the program of predicates as stated (22): a term read, a binding undone, an option list, a registry, a host',
          NOk-Bad, 22-[]),
    program_call(P, register, [w, 1], [tables([names-[]]), tables_out(T1)], O1),
    program_call(P, register, [w, 2], [tables(T1), tables_out(T2)], O2),
    program_call(P, unregister, [w], [tables(T2), tables_out(T3)], O3),
    atom_string(w, SW),
    check('a table is the module''s state across calls: given, changed, handed back',
          [O1-T1, O2-T2, O3-T3],
          [succeeded-[names-[SW-1]], raised_error(permission_error(create, name, w))-[names-[SW-1]], succeeded-[names-[]]]),
    program_check(program(n, [function(f, [], int, [succeed]),
                              function(g, [param(x, term)], pred, [if(t_is(atom, var(x)), [succeed], [])]),
                              function(h, [], pred, [return(int(1))]),
                              function(k, [param(x, int)], bool, [return(t_is(atom, var(x)))]),
                              function(q, [], none, [do(host(nope, []))]),
                              function(r, [], bool, [return(table_has(nt, string("a")))]),
                              table(bad, float, int)]), E1),
    check('the check says what systems code may not do: an end outside a predicate, a path of a predicate that does not end, a return in one, a term read of no term, an unknown host, an unknown table, a table''s types',
          E1, [table_type(bad, float, int), end_outside_pred(f, succeed), missing_end(g), return_in_pred(h),
               type(k, t_is(atom, var(x)), term, int), unknown_host(q, nope), unknown_table(r, nt)]),
    findall(Tg-S, ( member(Tg, [cocolog, python, c, cicilang]),
                    catch(( program_source(Tg, P, _), S = written ),
                          error(invalid_program([systems_code(Tg, S0)]), _), S = S0) ), Ws),
    check('each writer of values alone refuses a program of systems code, naming its parts',
          Ws, [cocolog-[host, pred, table, term], python-[host, pred, table, term],
               c-[host, pred, table, term], cicilang-[host, pred, table, term]]),
    calculator_program(CP),
    program_systems(CP, CS),
    check('a program of values alone has no systems part', CS, []),
    maplist(atom_string, [r, type_error, integer], [SR, STE, SI]),
    RP = program(rec, [record(box, [field(n, int, int(7)), field(t, term, none), field(s, string, none)]),
                       function(fill, [param(b, rec(box)), param(x, term)], none,
                                [set_field(var(b), n, int(1)), set_field(var(b), t, var(x)), return]),
                       function(run, [param(x, term), param(out, term)], pred,
                                [assign(b, new_record(box)), do(call(fill, [var(b), var(x)])),
                                 assign(k, field(var(b), n)), reset(var(b)),
                                 if(unify(var(out), t_compound(string(SR), [t_int(var(k)), t_int(field(var(b), n))])), [succeed], [fail])]),
                       function(bad, [param(x, term)], pred,
                                [throw(t_compound(string(STE), [t_atom(string(SI)), var(x)]))]),
                       function(same, [param(x, term)], pred,
                                [if(same_cell(var(x), tail(var(x))), [succeed], [fail])])]),
    program_check(RP, ER),
    program_call(RP, run, [a, O5], R5),
    program_call(RP, bad, [_], R6),
    program_call(RP, bad, [foo], R7),
    L8 = [a|L8], program_call(RP, same, [L8], R8),
    program_call(RP, same, [[a, a]], R9),
    check('a record is passed by its place and reset to its defaults; a type error of an unbound culprit is an instantiation error; one cell is not two equal ones',
          ER-R5-O5-R6-R7-R8-R9, []-succeeded-r(1, 7)-raised_error(instantiation_error)-raised_error(type_error(integer, foo))-succeeded-failed).

%% ---- the Cicili writer (2.33.0): its rules, without a build ------------------------
%%
%% test/repo.pl builds what it writes in a module of Cocolog's (the option
%% reader, the 24 goals of thread_create/3); here, what the writer's text
%% must be whatever it writes, and what it refuses.

cicili_text :-
    section('the Cicili writer: its rules, and what it refuses'),
    predicates_program(P),
    program_cicili(P, [prefix(pr_)], T),
    (   loop_form_fault('modules/m/m.cicili', '', T, W) -> F1 = W ; F1 = none ),
    loop_brackets(T, B1),
    check('a program of systems code written: none of the forms the live runs broke, its brackets balanced',
          F1-B1, none-0),
    findall(N, ( member(N, ['(static)\n  (func pr_first_atom ((coco_engine * e) (size_t l)) (out int)',
                            '(func pr_list_length ((coco_engine * e) (size_t l) (size_t n)) (out int)',
                            '(coco_m_mark e)', '(coco_m_undo e', '(and (coco_m_is_atom e',
                            '(return (coco_m_permission_error e "create" "name" name))',
                            '(return (coco_m_uninstantiation_error e id))']),
                 \+ sub_atom(T, _, _, _, N) ), Missing),
    check('a predicate answers by the SDK''s protocol, a failed unification gives its bindings back, an atom is no [], an ISO error is its SDK raiser',
          Missing, []),
    (   sub_atom(T, A1, _, _, '(func pr_bind_then_fail'), sub_atom(T, A2, _, _, '(func pr_either'), A1 < A2
    ->  O1 = callee_first ; O1 = other ),
    check('a function after what it calls', O1, callee_first),
    atomic_list_concat(TLs, '\n', T),
    aggregate_all(count, ( member(TL, TLs), sub_atom(TL, _, _, _, '(coco_m_unify e') ), NU),
    aggregate_all(count, ( member(TL, TLs), sub_atom(TL, _, _, _, '(if (not t__'), sub_atom(TL, _, _, _, '(coco_m_undo e') ), NUndo),
    check('each unification gives its bindings back where it fails (seven in the program of predicates)', NU-NUndo, 7-7),
    absolute_file_name('coding/repo/fixtures/swipl_options.c', Fx),
    option_spec([Fx], thread_create/3, OS),
    option_ir(OS, OP),
    program_cicili(OP, [prefix(th_create3_)], OT),
    findall(N, ( member(N, ['(func th_create3_options ((coco_engine * e) (size_t t) (th_create3_opts * o)) (out int)',
                            '(func th_create3_opt_atom ((coco_engine * e) (size_t v) (const char ** out)) (out int)',
                            '(func th_create3_list_cyclic ((coco_engine * e) (size_t t) (int * out)) (out int)',
                            '(th_create3_opts_init o)']),
                 \+ sub_atom(OT, _, _, _, N) ), OMissing),
    check('the option reader written from the IR: a record by its place, a value that can raise through `out'' (2.69.0: list_cyclic too, as its tail reads raise term_kind)',
          OMissing, []),
    catch(( program_cicili(P, [prefix(pr_), sdk([coco_m_type_error, coco_m_permission_error, coco_m_instantiation_error])], _), R2 = written ),
          error(E2, _), R2 = E2),
    atom_string(uninstantiation_error, SU),
    check('a raiser the target''s SDK does not declare is refused, naming the formal',
          R2, missing_raiser(t_compound(string(SU), [var(id)]))),
    findall(K-R, ( member(K-Ds-Body, [written_text-[]-[assign(s, written_text(var(x))), succeed],
                                     term_eq-[]-[if(term_eq(var(x), var(x)), [succeed], [fail])],
                                     mul-[]-[assign(n, binary(mul, int(2), int(3))), succeed]]),
                   append(Ds, [function(f, [param(x, term)], pred, Body)], Defs),
                   catch(( program_cicili(program(u, Defs), [], _), R = written ),
                         error(unsupported(U), _), ( U = binary(Op, _, _) -> R = unsupported(Op) ; U = Op0 -> R = unsupported(Op0) ))),
            Rs),
    check('what the writer does not write yet is refused, never written wrong (2.86.0: a string made written; 2.87.0: a table of strings too)',
          Rs, [written_text-unsupported(written_text(var(x))), term_eq-unsupported(term_eq(var(x), var(x))), mul-unsupported(mul)]),
    cicili_views,
    %% (2.68.0) a term read of a term not of its kind raises term_kind, as
    %% the reference and the Cocolog writer raise it; the function can
    %% raise, so it answers through `out'
    program_cicili(program(k, [function(g, [param(x, term)], int, [return(int_value(var(x)))]),
                               function(h, [param(x, term)], pred, [if(binary(eq, call(g, [var(x)]), int(1)), [succeed], [fail])])]),
                   [prefix(k_)], KT),
    findall(N, ( member(N, ['(func k_g ((coco_engine * e) (size_t x) (i64 * out)) (out int)',
                            '(if (not (coco_m_int e x (aof t__',
                            '(return (coco_m_error e "term_kind" "the program read a term of another kind"))']),
                 \+ sub_atom(KT, _, _, _, N) ), KMissing),
    program_call(program(k, [function(g, [param(x, term)], int, [return(int_value(var(x)))])]), g, [a], KO),
    check('a term read of a term not of its kind raises term_kind in the writer as in the reference (2.68.0: the writer read on, an atom''s int its 0)',
          KMissing-KO, []-raised(term_kind)),
    %% (2.69.0) the other term reads raise where the reference raises:
    %% functor_name, functor_arity, arg (index_error past the arity),
    %% head, tail, atom_char; [] has a functor name, as swipl's C says
    KR = program(kr, [function(fname, [param(x, term), param(n, term)], pred,
                               [if(unify(var(n), t_atom(functor_name(var(x)))), [succeed], [fail])]),
                      function(aarg, [param(i, term), param(x, term), param(a, term)], pred,
                               [if(unify(var(a), arg(int_value(var(i)), var(x))), [succeed], [fail])]),
                      function(tl, [param(x, term), param(t, term)], pred,
                               [if(unify(var(t), tail(var(x))), [succeed], [fail])]),
                      function(achar, [param(x, term), param(c, term)], pred,
                               [if(unify(var(c), t_int(atom_char(var(x)))), [succeed], [fail])])]),
    program_cicili(KR, [prefix(kr_)], KRT),
    findall(N, ( member(N, ['(func kr_fname ((coco_engine * e) (size_t x) (size_t n)) (out int)',
                            '(if (or (== t__2 nil) (kr__is_cons e t__1)) (return (coco_m_error e "term_kind"',
                            '(if (or (< t__2 1) (> t__2 (cast i64 t__4))) (return (coco_m_error e "index_error"',
                            '(if (not (kr__is_cons e t__1)) (return (coco_m_error e "term_kind"',
                            '(if (not (coco_m_is_atom e t__1)) (return (coco_m_error e "term_kind"']),
                 \+ sub_atom(KRT, _, _, _, N) ), KRMissing),
    findall(F-O, ( member(F-As, [fname-[[], _], fname-[[a], _], aarg-[3, f(a, b), _], aarg-[1, foo, _],
                                    tl-[foo, _], achar-[[], _], achar-[1, _]]),
                      program_call(KR, F, As, O0), ( O0 == succeeded -> O = As ; O = O0 ) ), KRO),
    check('the other term reads raise in the writer where the reference raises (2.69.0: functor_name, arg, head, tail and atom_char read on); [] has a functor name',
          KRMissing-KRO,
          []-[fname-[[], '[]'], fname-raised(term_kind), aarg-raised(index_error),
              aarg-raised(term_kind), tl-raised(term_kind), achar-[[], -1], achar-raised(term_kind)]),
    cicili_new_forms,
    catch(( program_cicili(program(r, [function(f, [param(x, term)], pred, [if(call(f, [var(x)]), [succeed], [fail])])]), [], _), R3 = written ),
          error(unsupported(U3), _), R3 = U3),
    check('a recursion is refused (no declarations written yet)', R3, recursion(f)).

%% the forms 2.36.0 added: a fresh variable and a compound made from a
%% skeleton's text, a table's first entries and its own copy of a string
%% key, the module's entry, a raise as the target's SDK declares it
cicili_new_forms :-
    atom_string(main, SM), atom_string(goal, SG), atom_string(p, SP),
    atom_string('2-nd argument', SMsg), atom_string(uninstantiation_error, SUE),
    W = program(w, [table(names, string, int, [SM-1]),
                    host(hcall, [term], pred),
                    function(p, [param(x, term), param(y, term)], pred,
                             [ assign(v, t_var),
                               if(unary(not, host(hcall, [t_compound(string(SG), [var(x), var(v)])])), [fail], []),
                               if(table_has(names, atom_text(var(x))), [throw(t_compound(string(SUE), [var(x)]), context(string(SP), int(2), string(SMsg)))], []),
                               table_put(names, atom_text(var(x)), int(2)),
                               table_remove(names, atom_text(var(x))),
                               if(unary(not, unify(var(y), var(v))), [throw(t_compound(string(SUE), [var(y)]))], []),
                               succeed ])]),
    program_check(W, WEs),
    program_cicili(W, [prefix(w_), entry(w_entry, p), sdk_decls([coco_m_uninstantiation_error-5])], WT),
    loop_brackets(WT, WB),
    findall(N, ( member(N, ['(coco_m_read_term e "_")', '(coco_m_read_term e "\'goal\'(_,_)")', '(coco_m_unify e (coco_m_arg e',
                            '(static) (var int w_names_ready . 0)', '(strdup "main")', '(var char * w_names_k [257])',
                            '(strdup t__', '(set t__', '(coco_m_atom e x)', '(free (nth', '(func w_entry ((coco_engine * e) (size_t g)) (out int)',
                            '(return (w_p e (coco_m_arg e g 0) (coco_m_arg e g 1)))',
                            '(coco_m_uninstantiation_error e x "p" 2 "2-nd argument")',
                            '(coco_m_uninstantiation_error e y nil 0 nil)']),
                 \+ sub_atom(WT, _, _, _, N) ), WMissing),
    %% the table's room: 256 beyond its one first entry (2.42.0)
    check('a fresh variable and a compound from a skeleton''s text, a table''s first entries and its copy of a string key, the module''s entry, a raise as the SDK declares it',
          WEs-WB-WMissing, []-0-[]),
    program_call(W, p, [abc, Y1], [hosts([hcall-cicili_m_call]), tables_out(T1)], O1),
    program_call(W, p, [main, _], [hosts([hcall-cicili_m_call])], O2),
    check('in the reference: the table''s first entry there, a raise with its context, a key put and removed', O1-Y1-T1-O2,
          succeeded-7-[names-[SM-1]]-raised_error(uninstantiation_error(main), context(p/2, '2-nd argument'))).

cicili_m_call([goal(_, 7)], true).

%% (2.86.0) a program that makes strings is written with string views,
%% the strings a call made given back when its predicate answers, a char
%% the concat's own operand made moved back over the first operand's end;
%% the helpers it calls alone; a program that only names and compares
%% strings keeps C strings (test/repo.pl's cicili_strings builds both
%% and holds them to the reference)
cicili_views :-
    atom_string(a, SA), atom_string(atom, SAt),
    V = program(v, [function(p, [param(x, term), param(y, term)], pred,
                             [ assign(s, atomic_text(var(x))),
                               assign(s, binary(concat, var(s), unary(char, binary(code_at, var(s), int(0))))),
                               assign(t, slice(var(s), int(0), unary(len, var(s)))),
                               if(unify(var(y), t_string(binary(concat, var(t), string(SA)))), [succeed], [fail]) ])]),
    program_cicili(V, [prefix(v_), entry(v_entry, p)], VT),
    loop_brackets(VT, VB),
    findall(N, ( member(N, ['(struct v_s__str', '(static) (thread-local) (var size_t v_s__nb . 0)',
                            '(func v_p ((coco_engine * e) (size_t x) (size_t y)) (out int)',
                            '(v_s__str s . #\'(v_s__lit ""))', '(v_s__atomic e t__',
                            '(if (not (v_s__cat t__', ' 1 (aof t__', ' 0 (aof t__',
                            '(return (coco_m_error e "invalid_code"', '(return (coco_m_error e "index_error" "the program read past a string"))',
                            '(v_s__t_string e t__', '(v_s__release nb tu)']),
                 \+ sub_atom(VT, _, _, _, N) ), VMissing),
    findall(H, ( member(H, ['(func v_s__parse', '(func v_s__digits', '(func v_s__cmp', '(func v_s__c ']), sub_atom(VT, _, _, _, H) ), VExtra),
    check('a program that makes strings: views, the blocks given back at the entry, an append in place where a char was made for it; the helpers it calls alone',
          VB-VMissing-VExtra, 0-[]-[]),
    C = program(c, [function(p, [param(x, term)], pred,
                             [ if(binary(eq, atom_text(var(x)), string(SAt)), [succeed], [fail]) ])]),
    program_cicili(C, [prefix(c_), entry(c_entry, p)], CT),
    (   sub_atom(CT, _, _, _, '(== 0 (strcmp t__'), \+ sub_atom(CT, _, _, _, 's__str'), \+ sub_atom(CT, _, _, _, 's__release')
    ->  CR = c_strings ; CR = CT ),
    check('a program that only names and compares strings keeps C strings, as through 2.85.0', CR, c_strings),
    %% (2.87.0) a table of strings where strings are views: its keys and
    %% values copies of its own, compared as views, freed as they go;
    %% a literal's quote, backslash, newline and `?' as octal escapes; a
    %% compound's name with a quote, quoted as Prolog quotes it
    atom_string('k"\\\n?', SK), atom_string('it''s', SN),
    TV = program(tv, [table(names, string, string, [SK-SA]),
                      function(p, [param(x, term), param(y, term)], pred,
                               [ table_put(names, atomic_text(var(x)), binary(concat, table_get(names, string(SK)), string(SK))),
                                 assign(v, table_get(names, atomic_text(var(x)))),
                                 table_remove(names, atomic_text(var(x))),
                                 if(unify(var(y), t_compound(string(SN), [t_string(var(v))])), [succeed], [fail]) ])]),
    program_cicili(TV, [prefix(tv_), entry(tv_entry, p)], TVT),
    loop_brackets(TVT, TVB),
    findall(N, ( member(N, ['(static) (var tv_s__str tv_names_k [257])', '(tv_s__eq (nth i tv_names_k) k)',
                            '(set (nth 0 tv_names_k) (tv_s__own (tv_s__lit "k\\042\\134\\012\\077")))',
                            '(free (cast (char *) ($ (nth t__', '(if (not (tv_s__dup (nth t__',
                            '(coco_m_read_term e "\'it\\134\'s\'(_)")']),
                 \+ sub_atom(TVT, _, _, _, N) ), TVMissing),
    check('(2.87.0) a table of strings where strings are views, a literal with escapes, a compound''s name with a quote: written',
          TVB-TVMissing, 0-[]).

%% A target whose language this machine has, else the section says so.
tp_here(cocolog).
tp_here(python) :- shell('command -v python3', _, 0).
tp_here(c) :- shell('command -v clang', _, 0).
tp_here(cicilang) :- cicilang_available([]).

%% Cicilang's C mode: the C writer's Cicilang-safe output, run by its own
%% compiler and ccllib standard library. Only a small program is proved in
%% this suite; the stated programs are the target's full check where built.
cicilang_target :-
    section('the cicilang writer: C mode'),
    Bad = program(t, [function(f, [param(a, int)], int, [return(var(b))])]),
    catch(( program_source(cicilang, Bad, _), E = none ), error(E0, _), E = E0),
    check('the cicilang writer refuses a program that fails the check', E,
          invalid_program([undefined(f, b)])),
    atom_string(abc, SAbc),
    P = program(ci_demo, [
        function(inc, [param(n, int)], int,
                 [return(binary(add, var(n), int(1)))]),
        function(slen, [param(s, string)], int,
                 [return(unary(len, var(s)))])
    ]),
    Calls = [1-call(inc, [41]), 2-call(slen, [SAbc])],
    (   cicilang_available([])
    ->  program_run(cicilang, P, Calls, R),
        check('the cicilang C target writes, builds and runs a small program',
              R, outcomes([1-value(42), 2-value(3)]))
    ;   format("     (skipped: no cicilang built; set CICILANG_HOME)~n", [])
    ).

tp_section(Target, Title) :-
    format(atom(T), 'the ~w writer: ~w', [Target, Title]),
    section(T).

%% ---- the check --------------------------------------------------------------------

checker :-
    section('the check'),
    calculator_program(C), program_check(C, EC),
    check('the calculator passes the check', EC, []),
    shapes_program(S), program_check(S, ES),
    check('the shapes program passes the check', ES, []),
    texts_program(X), program_check(X, EX),
    check('the texts program passes the check', EX, []),
    lists_program(LP), program_check(LP, EL),
    check('the lists program passes the check', EL, []),
    forall(tp_bad(Label, Fs, Want),
           ( program_check(program(t, Fs), Got),
             atom_concat('refused: ', Label, L),
             check(L, Got, Want) )).

tp_bad('a variable never defined',
       [function(f, [param(a, int)], int, [return(var(b))])],
       [undefined(f, b)]).
tp_bad('a variable one branch of an if defines',
       [function(f, [param(a, int)], int,
                 [if(binary(gt, var(a), int(0)), [assign(x, int(1))], []),
                  return(var(x))])],
       [undefined(f, x)]).
tp_bad('a variable a loop body defines, read after the loop',
       [function(f, [param(a, int)], int,
                 [while(binary(gt, var(a), int(0)),
                        [assign(x, int(1)), assign(a, binary(sub, var(a), int(1)))]),
                  return(var(x))])],
       [undefined(f, x)]).
tp_bad('a number added to a bool',
       [function(f, [param(a, int)], int, [return(binary(add, var(a), bool(true)))])],
       [type(f, binary(add, var(a), bool(true)), numbers, int-bool)]).
tp_bad('quot of a float',
       [function(f, [param(a, float)], int, [return(binary(quot, var(a), int(2)))])],
       [type(f, binary(quot, var(a), int(2)), ints, float-int)]).
tp_bad('an int as a condition',
       [function(f, [param(a, int)], int, [if(var(a), [return(int(1))], [return(int(0))])])],
       [condition(f, var(a), int)]).
tp_bad('a path with no return',
       [function(f, [param(a, int)], int,
                 [if(binary(gt, var(a), int(0)), [return(var(a))], [])])],
       [missing_return(f)]).
tp_bad('a statement after a return',
       [function(f, [param(a, int)], int, [return(var(a)), return(int(1))])],
       [dead_code(f, return(int(1)))]).
tp_bad('a call of no function',
       [function(f, [param(a, int)], int, [return(call(g, [var(a)]))])],
       [unknown_function(f, g)]).
tp_bad('a call with too many arguments',
       [function(f, [param(a, int)], int, [return(call(f, [var(a), var(a)]))])],
       [arity(f, f, 2)]).
tp_bad('a bool assigned to an int variable',
       [function(f, [param(a, int)], int,
                 [assign(x, int(1)), assign(x, bool(true)), return(var(a))])],
       [retype(f, x, int, bool)]).
tp_bad('a float returned from an int function',
       [function(f, [], int, [return(float(1.0))])],
       [return_value(f, int, float)]).
tp_bad('the value of a none function used',
       [function(g, [], none, [return]), function(f, [], int, [return(call(g, []))])],
       [void_value(f, g)]).
tp_bad('a name with a capital', [function('F', [param(a, int)], int, [return(var(a))])],
       [name('F')]).
tp_bad('a name with two underscores',
       [function(f__x, [param(a, int)], int, [return(var(a))])],
       [name(f__x)]).
tp_bad('a function defined twice',
       [function(f, [param(a, int)], int, [return(var(a))]),
        function(f, [param(b, int)], int, [return(var(b))])],
       [duplicate_function(f)]).
tp_bad('a statement of no kind', [function(f, [], int, [frob(1)])],
       [shape(f, frob(1)), missing_return(f)]).
tp_bad('a string added to an int',
       [function(f, [param(s, string)], int, [return(binary(add, var(s), int(1)))])],
       [type(f, binary(add, var(s), int(1)), numbers, string-int)]).
tp_bad('a string compared with an int',
       [function(f, [param(s, string)], bool, [return(binary(lt, var(s), int(1)))])],
       [type(f, binary(lt, var(s), int(1)), 'two numbers or two strings', string-int)]).
tp_bad('a slice by a float',
       [function(f, [param(s, string)], string, [return(slice(var(s), int(0), float(1.0)))])],
       [type(f, slice(var(s), int(0), float(1.0)), 'a string and two ints', string-int-float)]).
tp_bad('str of a float',
       [function(f, [param(x, float)], string, [return(unary(str, var(x)))])],
       [type(f, unary(str, var(x)), an_int, float)]).
tp_bad('a string literal that holds a NUL',
       [function(f, [], string, [return(string(S))])],
       [shape(f, string(S))]) :-
    string_codes(S, [0'a, 0, 0'b]).
tp_bad('a string literal that holds a surrogate',
       [function(f, [], string, [return(string(S))])],
       [shape(f, string(S))]) :-
    string_codes(S, [0xD800]).
tp_bad('a string returned from an int function',
       [function(f, [param(s, string)], int, [return(var(s))])],
       [return_value(f, int, string)]).
tp_bad('an int set into a list of floats',
       [function(f, [param(xs, list(float))], list(float), [return(set(var(xs), int(0), int(1)))])],
       [type(f, set(var(xs), int(0), int(1)),
             'a list, an int and a value of the list\'s element type', list(float)-int-int)]).
tp_bad('a list of ints compared with a list of floats',
       [function(f, [param(a, list(int)), param(b, list(float))], bool,
                 [return(binary(eq, var(a), var(b)))])],
       [type(f, binary(eq, var(a), var(b)),
             'two numbers, two bools, two strings or two lists of one type', list(int)-list(float))]).
tp_bad('a get by a float',
       [function(f, [param(xs, list(int))], int, [return(get(var(xs), float(1.0)))])],
       [type(f, get(var(xs), float(1.0)), 'a list and an int', list(int)-float)]).
tp_bad('a list of no type',
       [function(f, [param(xs, list(nope))], int, [return(int(0))])],
       [param_type(f, xs, list(nope))]).
tp_bad('len of an int',
       [function(f, [param(a, int)], int, [return(unary(len, var(a)))])],
       [type(f, unary(len, var(a)), 'a string or a list', int)]).
tp_bad('a list of ints returned from a list(float) function',
       [function(f, [param(xs, list(int))], list(float), [return(var(xs))])],
       [return_value(f, list(float), list(int))]).
tp_bad('a bool in a list of ints',
       [function(f, [], list(int), [return(list(int, [int(1), bool(true)]))])],
       [type(f, list(int, [int(1), bool(true)]), int, bool)]).
tp_bad('two lists ordered by lt',
       [function(f, [param(a, list(int)), param(b, list(int))], bool,
                 [return(binary(lt, var(a), var(b)))])],
       [type(f, binary(lt, var(a), var(b)), 'two numbers or two strings', list(int)-list(int))]).

%% ---- the reference ----------------------------------------------------------------

reference :-
    section('the reference interpreter'),
    calculator_program(C),
    findall(I-G, ( calculator_case(I, F, A, W), program_call(C, F, A, G0),
                   G0 \== W, G = F/A-G0 ), BadC),
    check('every calculator case, by the reference', BadC, []),
    shapes_program(S),
    findall(I-G, ( shapes_case(I, F, A, W), program_call(S, F, A, G0),
                   G0 \== W, G = F/A-G0 ), BadS),
    check('every shapes case, by the reference', BadS, []),
    texts_program(X),
    findall(I-G, ( texts_case(I, F, A, W), program_call(X, F, A, G0),
                   G0 \== W, G = F/A-G0 ), BadX),
    check('every texts case, by the reference', BadX, []),
    lists_program(LP),
    findall(I-G, ( lists_case(I, F, A, W), program_call(LP, F, A, G0),
                   G0 \== W, G = F/A-G0 ), BadL),
    check('every lists case, by the reference', BadL, []),
    inplace_program(IP),
    findall(I-G, ( inplace_case(I, F, A, W), program_call(IP, F, A, G0),
                   G0 \== W, G = F/A-G0 ), BadI),
    check('every in-place case, by the reference', BadI, []),
    Long = program(t, [function(f, [param(s, string)], string,
                                [while(bool(true), [assign(s, binary(concat, var(s), var(s)))]),
                                 return(var(s))])]),
    atom_string(ab, AB),
    program_call(Long, f, [AB], [steps(10000)], OL),
    check('a string past the step limit is stopped there (a step a code point made)', OL, limit),
    LongL = program(t, [function(f, [param(xs, list(int))], list(int),
                                 [while(bool(true), [assign(xs, binary(concat, var(xs), var(xs)))]),
                                  return(var(xs))])]),
    program_call(LongL, f, [[1, 2]], [steps(10000)], OLL),
    check('a list past the step limit is stopped there (a step an element made)', OLL, limit),
    Forever = program(t, [function(f, [], int,
                                   [assign(i, int(0)),
                                    while(bool(true),
                                          [assign(i, binary(add, var(i), int(1)))]),
                                    return(var(i))])]),
    program_call(Forever, f, [], [steps(10000)], OF),
    check('a loop that never ends is stopped at the step limit', OF, limit).

%% ---- lists changed in place ----------------------------------------------------

%% coding/ir/owned.pl on inplace.pl: what it changes in place, what it
%% copies, what it keeps, and the sieve of method B's template in the
%% reference's step budget.
in_place :-
    section('lists changed in place (coding/ir/owned.pl)'),
    inplace_program(P),
    program_owned(P, owned(inplace, Ds, C)),
    check('the functions that change a list parameter in place', C,
          [mark_multiples-[1], no_zeros-[1], both-[1], mark_count-[1], keep_back-[1]]),
    findall(F-Ks, ( member(function(F, _, _, B), Ds), tp_owned_forms(B, Ks) ), Forms),
    check('each change in place and each copy, by function', Forms,
          [true_flags-[insert_in], mark_multiples-[set_in], count_primes-[],
           no_zeros-[remove_in], interleave-[insert_in, insert_in, insert_in],
           grid_row-[set_in], alias_kept-[], loop_alias-[], element_kept-[],
           consumed_kept-[copy], both-[set_in], same_twice-[copy], pick-[],
           squares-[insert_in], reversed-[insert_in], concat_kept-[],
           grid_fill-[insert_in, set_in, set_in], shared_rows-[set_in, insert_in], read_between-[set_in],
           twice_rows-[set_in], kept_row-[set_in], branch_row-[set_in],
           mark_count-[set_in], peek_marks-[insert_in, lend], keep_back-[set_in],
           lend_kept-[lend, set_in, set_in]]),
    memberchk(function(count_primes, _, _, CB), Ds),
    (   tp_has(CB, call(mark_multiples, [var(flags), var(p), var(n)])) -> Moved = yes ; Moved = no ),
    check('count_primes gives its list to mark_multiples as it is, no copy made', Moved, yes),
    program_call(P, count_primes, [100000], [steps(1000000)], O),
    check('a sieve of 100 000 numbers in fewer than a million steps', O, value(9592)),
    program_call(P, true_flags, [3], [steps(1000000)], O3),
    check('a list made at its back, one element at a time', O3,
          value([true, true, true, true])),
    program_call(P, squares, [100000], [steps(1000000)], OSq),
    ( OSq = value(LSq) -> length(LSq, NSq), last(LSq, ZSq), GSq = NSq-ZSq ; GSq = OSq ),
    check('a list of 100 000 made by xs + [x] in fewer than a million steps (2.24.6)', GSq, 100000-9999800001),
    tp_grid_program(GP),
    program_call(GP, grid_mark, [20], [steps(1000000)], OG),
    check('20 rows of 300, each element set through a row taken out and put back, in fewer than a million steps (2.24.7)', OG, value(6000)),
    program_call(P, peek_marks, [4000], [steps(1000000)], OPk),
    check('a list of 4000 lent to a consuming call 3998 times, copied only by the 62 calls that change it, in fewer than a million steps (2.24.8)', OPk, value(12923)),
    lists_program(LP),
    program_owned(LP, owned(lists, _, CL)),
    check('lists.pl: the functions that change a list parameter in place', CL,
          [sorted_insert-[1], drop-[1], replace_all-[1], bst_insert-[1]]).

%% A list of N rows of 300 zeros, each element of each row set to 1 by a
%% take (the row out, the element set, the row put back), and the count
%% of the ones: with the row copied at each set, 300 elements copied a
%% set.
tp_grid_program(program(grid, [
    function(grid_mark, [param(n, int)], int,
             [assign(grid, list(list(int), [])), assign(i, int(0)),
              while(binary(lt, var(i), var(n)),
                    [assign(r, list(int, [])), assign(j, int(0)),
                     while(binary(lt, var(j), int(300)),
                           [assign(r, binary(concat, var(r), list(int, [int(0)]))),
                            assign(j, binary(add, var(j), int(1)))]),
                     assign(grid, binary(concat, var(grid), list(list(int), [var(r)]))),
                     assign(i, binary(add, var(i), int(1)))]),
              assign(i, int(0)),
              while(binary(lt, var(i), var(n)),
                    [assign(j, int(0)),
                     while(binary(lt, var(j), int(300)),
                           [assign(row, get(var(grid), var(i))),
                            assign(row, set(var(row), var(j), int(1))),
                            assign(grid, set(var(grid), var(i), var(row))),
                            assign(j, binary(add, var(j), int(1)))]),
                     assign(i, binary(add, var(i), int(1)))]),
              assign(c, int(0)), assign(i, int(0)),
              while(binary(lt, var(i), var(n)),
                    [assign(j, int(0)),
                     while(binary(lt, var(j), int(300)),
                           [assign(c, binary(add, var(c), get(get(var(grid), var(i)), var(j)))),
                            assign(j, binary(add, var(j), int(1)))]),
                     assign(i, binary(add, var(i), int(1)))]),
              return(var(c))])])).

%% The in-place constructs and copies of a body, in order.
tp_owned_forms(B, Ks) :-
    findall(N, ( tp_sub(B, K), compound(K), functor(K, N, _),
                 memberchk(N, [set_in, insert_in, remove_in, copy, lend]) ),
            Ks).

tp_has(T, S) :- tp_sub(T, S0), S0 == S, !.

tp_sub(T, T).
tp_sub(T, S) :-
    compound(T),
    T =.. [_|As],
    member(A, As),
    tp_sub(A, S).

%% ---- the writers -----------------------------------------------------------------

%% The stated cases, run as a process of the written program.
written_cases(Target) :-
    tp_section(Target, 'the stated cases'),
    (   tp_here(Target)
    ->  calculator_program(C),
        findall(I-call(F, A), calculator_case(I, F, A, _), CallsC),
        program_run(Target, C, CallsC, RC),
        tp_wrong(RC, calculator_case, WrongC),
        check('every calculator case, by the written program', WrongC, []),
        shapes_program(S),
        findall(I-call(F, A), shapes_case(I, F, A, _), CallsS),
        program_run(Target, S, CallsS, RS),
        tp_wrong(RS, shapes_case, WrongS),
        check('every shapes case, by the written program', WrongS, []),
        texts_program(X),
        findall(I-call(F, A), texts_case(I, F, A, _), CallsX),
        program_run(Target, X, CallsX, RX),
        tp_wrong(RX, texts_case, WrongX),
        check('every texts case, by the written program', WrongX, []),
        lists_program(LP),
        findall(I-call(F, A), lists_case(I, F, A, _), CallsL),
        program_run(Target, LP, CallsL, RL),
        tp_wrong(RL, lists_case, WrongL),
        check('every lists case, by the written program', WrongL, []),
        inplace_program(IP),
        findall(I-call(F, A), inplace_case(I, F, A, _), CallsI),
        program_run(Target, IP, CallsI, RI),
        tp_wrong(RI, inplace_case, WrongI),
        check('every in-place case, by the written program', WrongI, []),
        program_run(Target, IP, [1-call(count_primes, [100000])], RS100),
        check('a sieve of 100 000 numbers, its lists changed in place', RS100,
              outcomes([1-value(9592)]))
    ;   tp_absent(Target)
    ).

tp_absent(Target) :-
    format("     (skipped: no ~w on the path)~n", [Target]).

tp_wrong(outcomes(Pairs), Cases, Wrong) :- !,
    findall(I-Got, ( member(I-Got, Pairs), call(Cases, I, _, _, Want), Got \== Want ),
            Wrong).
tp_wrong(Result, _, [Result]).

%% Every function over the edges of its arguments' types: the written
%% program and the reference give the same outcome for each call.
written_edges(Target) :-
    tp_section(Target, 'every function over the edges'),
    (   tp_here(Target)
    ->  calculator_program(C),
        tp_edges(Target, C, calculator_domain, NC, DC),
        check('calculator calls over the edges', NC, 7894),
        check('calculator calls where the two differ', DC, []),
        shapes_program(S),
        tp_edges(Target, S, shapes_domain, NS, DS),
        check('shapes calls over the edges', NS, 2713),
        check('shapes calls where the two differ', DS, []),
        texts_program(X),
        tp_edges(Target, X, texts_domain, NX, DX),
        check('texts calls over the edges', NX, 6925),
        check('texts calls where the two differ', DX, []),
        lists_program(LP),
        tp_edges(Target, LP, lists_domain, NL, DL),
        check('lists calls over the edges', NL, 2464),
        check('lists calls where the two differ', DL, []),
        inplace_program(IP),
        tp_edges(Target, IP, inplace_domain, NI, DI),
        check('in-place calls over the edges', NI, 1306),
        check('in-place calls where the two differ', DI, [])
    ;   tp_absent(Target)
    ).

tp_edges(Target, Program, Domain, N, Differ) :-
    findall(call(F, As), ( call(Domain, F, Sets), tp_args(Sets, As) ), Cs),
    tp_number(Cs, 1, Calls),
    length(Calls, N),
    program_run(Target, Program, Calls, R),
    (   R = outcomes(Pairs)
    ->  findall(F/As-Got-Want,
                ( member(I-call(F, As), Calls), memberchk(I-Got, Pairs),
                  program_call(Program, F, As, Want), Got \== Want ),
                Differ)
    ;   Differ = [R]
    ).

tp_args([], []).
tp_args([S|Ss], [V|Vs]) :-
    program_values(S, Vals),
    member(V, Vals),
    tp_args(Ss, Vs).

tp_number([], _, []).
tp_number([C|Cs], I, [I-C|Ps]) :-
    I1 is I + 1,
    tp_number(Cs, I1, Ps).

%% What the written text says: the names, and two clauses as they are.
cocolog_text :-
    tp_section(cocolog, 'the text'),
    calculator_program(C),
    findall(F-N, ( member(F, [add, subtract, remainder, power]),
                   program_cocolog_name(C, F, N) ), Names),
    check('a name Cocolog has takes an underscore', Names,
          [add-add, subtract-subtract_, remainder-remainder_, power-power]),
    program_cocolog(C, T),
    tp_clause(T, 'power(', P),
    check('a loop is a predicate of its own', P,
          'power(Base, Exp, Return) :-\n    (   Exp<0\n    ->  throw(program_error(negative_exponent))\n    ;   power__1(Base, Exp, 0, 1, Return)\n    ).\npower__1(Base, Exp, I, Result, Return) :-\n    (   I<Exp\n    ->  Result__1 is Result*Base,\n        I__1 is I+1,\n        power__1(Base, Exp, I__1, Result__1, Return)\n    ;   Return=Result\n    ).'),
    tp_clause(T, 'divide(', D),
    check('a division by a variable is guarded once', D,
          'divide(A, B, Return) :-\n    (   B=:=0\n    ->  throw(program_error(zero_division))\n    ;   Return is float(A)/float(B)\n    ).'),
    shapes_program(S),
    program_cocolog(S, TS),
    tp_clause(TS, 'safe(', SF),
    check('the right side of an and knows what its left side showed', SF,
          'safe(A, B, Return) :-\n    (   B=\\=0,\n        A//B>1\n    ->  Return=true\n    ;   Return=false\n    ).'),
    texts_program(X),
    program_cocolog(X, TX),
    tp_clause(TX, 'repeat(', RP),
    check('a string is a Cocolog string, made by string_concat/3', RP,
          'repeat(S, N, Return) :-\n    (   N<0\n    ->  throw(program_error(negative))\n    ;   repeat__1(0, N, "", S, Return)\n    ).\nrepeat__1(K, N, R, S, Return) :-\n    (   K<N\n    ->  string_concat(R, S, Text__1),\n        K__1 is K+1,\n        repeat__1(K__1, N, Text__1, S, Return)\n    ;   Return=R\n    ).'),
    tp_clause(TX, 'slice__(', SL),
    check('a slice outside the string raises index_error, where sub_string/5 fails', SL,
          'slice__(S, I, J, T) :-\n    string_length(S, N),\n    (   I>=0,\n        I=<J,\n        J=<N\n    ->  L is J-I,\n        sub_string(S, I, L, _, T)\n    ;   throw(program_error(index_error))\n    ).'),
    lists_program(LP),
    program_cocolog(LP, TL),
    tp_clause(TL, 'get__(', GT),
    check('a list is list__(N, B), B lent__(B1) where it is lent (2.24.8); a get is arg/3, and outside the list raises index_error', GT,
          'get__(list__(N, B0), I, X) :-\n    buf__(B0, B),\n    (   I>=0,\n        I<N\n    ->  P is I+1,\n        arg(P, B, X)\n    ;   throw(program_error(index_error))\n    ).'),
    tp_clause(TL, 'same_floats__own(', SF2),
    check('two lists of floats are equal by value (0.0 is -0.0), never by ==', SF2,
          'same_floats__own(A, B, Return) :-\n    (   leq__(A, B)\n    ->  Return=true\n    ;   Return=false\n    ).'),
    tp_clause(TL, 'same_floats(', SF3),
    check('the predicate of the function\'s name makes each Prolog list it is given a list__', SF3,
          'same_floats(A, B, Return) :-\n    in__(A, A__1),\n    in__(B, B__1),\n    same_floats__own(A__1, B__1, Return).'),
    tp_clause(TL, 'reversed(', RV),
    check('and a list it gives a Prolog list again', RV,
          'reversed(Xs, Return) :-\n    in__(Xs, Xs__1),\n    reversed__own(Xs__1, Return__1),\n    out__(Return__1, Return).').

%% The clauses of the text from the line that begins with Start to the
%% first blank line after it.
tp_clause(Text, Start, Clause) :-
    atomic_list_concat(Lines, '\n', Text),
    append(_, [L|Rest], Lines),
    sub_atom(L, 0, _, _, Start), !,
    (   append(Body, [''|_], Rest) -> true ; Body = Rest ),
    atomic_list_concat([L|Body], '\n', Clause).

%% The Python text: the names, a loop, the helpers that keep the IR's
%% meaning where Python's is another.
python_text :-
    tp_section(python, 'the text'),
    calculator_program(C),
    findall(F-N, ( member(F, [add, remainder, power]),
                   program_python_name(C, F, N) ), Names),
    check('Python has none of these names', Names,
          [add-add, remainder-remainder, power-power]),
    program_python(C, T),
    tp_block(T, 'def power(', P),
    check('a loop is a while, an int result kept to 64 bits', P,
          'def power(base: int, exp: int) -> int:\n    if exp < 0:\n        raise ProgramError(\'negative_exponent\')\n    result = 1\n    i = 0\n    while i < exp:\n        result = _i(result * base)\n        i = _i(i + 1)\n    return result'),
    tp_block(T, 'def between(', B),
    check('an int beside a float is made a float', B,
          'def between(x: float, lo: int, hi: int) -> bool:\n    return x >= float(lo) and x <= float(hi)'),
    tp_block(T, 'def _quot(', Q),
    texts_program(X),
    program_python(X, TX),
    tp_block(TX, 'def count_of(', CO),
    check('a slice is _slice(), which raises where Python\'s slice clips', CO,
          'def count_of(s: str, c: str) -> int:\n    if len(c) != 1:\n        raise ProgramError(\'not_one_character\')\n    n = 0\n    i = 0\n    while i < len(s):\n        if _slice(s, i, _i(i + 1)) == c:\n            n = _i(n + 1)\n        i = _i(i + 1)\n    return n'),
    check('quot truncates where Python\'s // floors', Q,
          'def _quot(a, b):\n    if b == 0:\n        raise ProgramError(\'zero_division\')\n    q = abs(a) // abs(b)\n    return _i(q if (a < 0) == (b < 0) else -q)'),
    lists_program(LP),
    program_python(LP, TL),
    tp_block(TL, 'def _get(', GT),
    check('a get is _get(), which raises where Python\'s l[-1] takes the last', GT,
          'def _get(l, i):\n    if i < 0 or i >= len(l):\n        raise ProgramError(\'index_error\')\n    return l[i]'),
    tp_block(TL, 'def _own_drop(', DO),
    check('a list is a list[...]; a remove of a list no one else reads is done in place', DO,
          'def _own_drop(xs: list[int], i: int) -> list[int]:\n    return _remove_in(xs, i)'),
    tp_block(TL, 'def drop(', DR),
    check('the function of the program\'s name copies the list it changes', DR,
          'def drop(xs: list[int], i: int) -> list[int]:\n    return _own_drop(list(xs), i)'),
    tp_block(TL, 'def middle(', MI),
    check('a sublist makes a new list (Python\'s slice)', MI,
          'def middle(xs: list[str], i: int, j: int) -> list[str]:\n    return _sublist(xs, i, j)').

%% The C text: the names, a loop, the helpers that keep the IR's meaning
%% where C's is undefined.
c_text :-
    tp_section(c, 'the text'),
    calculator_program(C),
    findall(F-N, ( member(F, [add, remainder, power]),
                   program_c_name(C, F, N) ), Names),
    check('a name of C\'s library takes an underscore', Names,
          [add-add, remainder-remainder_, power-power]),
    program_c(C, T),
    tp_line_block(T, 'int64_t power(int64_t base, int64_t exp_)', P),
    check('a loop is a while; exp, math.h\'s, is exp_', P,
          'int64_t power(int64_t base, int64_t exp_)\n{\n    if (exp_ < 0) {\n        PG_raise("negative_exponent");\n    }\n    int64_t result = 1;\n    int64_t i = 0;\n    while (i < exp_) {\n        result = PG_mul(result, base);\n        i = PG_add(i, 1);\n    }\n    return result;\n}'),
    tp_line_block(T, 'int64_t gcd(int64_t a, int64_t b)', G),
    check('a variable a loop first sets is declared at the head', G,
          'int64_t gcd(int64_t a, int64_t b)\n{\n    int64_t t;\n    int64_t x = PG_abs(a);\n    int64_t y = PG_abs(b);\n    while (y != 0) {\n        t = PG_rem(x, y);\n        x = y;\n        y = t;\n    }\n    return x;\n}'),
    texts_program(X),
    program_c(X, TX),
    tp_line_block(TX, 'int64_t count_of(PG_str s, PG_str c)', CO),
    check('a string is a PG_str, compared by PG_cmp()', CO,
          'int64_t count_of(PG_str s, PG_str c)\n{\n    if (PG_len(c) != 1) {\n        PG_raise("not_one_character");\n    }\n    int64_t n = 0;\n    int64_t i = 0;\n    while (i < PG_len(s)) {\n        if (PG_cmp(PG_slice(s, i, PG_add(i, 1)), c) == 0) {\n            n = PG_add(n, 1);\n        }\n        i = PG_add(i, 1);\n    }\n    return n;\n}'),
    tp_line_block(TX, 'static const int32_t PG_s2[] = {33, 32, 233, 8364, 128512};', L2),
    check('a literal is a static array of its code points', L2,
          'static const int32_t PG_s2[] = {33, 32, 233, 8364, 128512};\nstatic const int32_t PG_s3[] = {126};'),
    tp_block(T, 'static inline int64_t PG_rem(', R),
    check('rem of the least int by -1 is 0, never C\'s undefined %', R,
          'static inline int64_t PG_rem(int64_t a, int64_t b)\n{\n    if (b == 0)\n        PG_raise("zero_division");\n    if (b == -1)\n        return 0;\n    return a % b;\n}'),
    lists_program(LP),
    program_c(LP, TL),
    tp_line_block(TL, 'int64_t sum_all(PG_list xs)', SA),
    check('a list is a PG_list, an element a member of a PG_val', SA,
          'int64_t sum_all(PG_list xs)\n{\n    int64_t s = 0;\n    int64_t i = 0;\n    while (i < PG_llen(xs)) {\n        s = PG_add(s, PG_get(xs, i).i);\n        i = PG_add(i, 1);\n    }\n    return s;\n}'),
    tp_line_block(TL, 'bool same_floats(PG_list a, PG_list b)', SF),
    check('two lists are compared by PG_leq(), told the elements\' type', SF,
          'bool same_floats(PG_list a, PG_list b)\n{\n    return PG_leq(a, b, "f");\n}').

%% The lines of a text from the one that begins with Start to the first
%% blank line after it.
tp_block(Text, Start, Block) :-
    tp_clause(Text, Start, Block).

%% The same from the line that is Line, where a prototype begins with it.
tp_line_block(Text, Line, Block) :-
    atomic_list_concat(Lines, '\n', Text),
    append(_, [Line|Rest], Lines), !,
    (   append(Body, [''|_], Rest) -> true ; Body = Rest ),
    atomic_list_concat([Line|Body], '\n', Block).

%% A program that fails the check is written by no writer.
refusal(Target) :-
    tp_section(Target, 'a program that fails the check'),
    Bad = program(t, [function(f, [param(a, int)], int, [return(var(b))])]),
    catch(( program_source(Target, Bad, _), E = none ), error(E0, _), E = E0),
    check('the writer refuses it, naming the errors', E,
          invalid_program([undefined(f, b)])),
    program_run(Target, Bad, [1-call(f, [1])], R),
    check('a run of it says the check failed', R, failed(check, [undefined(f, b)])).

%% A name both languages have: a function float, a parameter float. Each
%% writer renames what its language has, and the program still means what
%% the reference says.
names(Target) :-
    tp_section(Target, 'a name the language has'),
    P = program(t, [function(float, [param(n, int)], float, [return(unary(float, var(n)))]),
                    function(int, [param(float, int)], float,
                             [assign(abs, unary(abs, var(float))),
                              return(call(float, [var(abs)]))])]),
    program_check(P, E),
    check('the program passes the check', E, []),
    (   tp_here(Target)
    ->  Calls = [1-call(float, [2]), 2-call(int, [-3]), 3-call(int, [-9223372036854775808])],
        program_run(Target, P, Calls, R),
        findall(I-W, ( member(I-call(F, A), Calls), program_call(P, F, A, W) ), Want),
        check('the written program gives the reference\'s outcomes', R, outcomes(Want))
    ;   tp_absent(Target)
    ).

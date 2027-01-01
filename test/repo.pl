%% library(reasoning/coding/repo/oracle) -- the oracle (2.26.0;
%% REPOSITORY-PLAN.md, stage 0).
%%
%%     cocolog -s test/repo.pl        from this repository's root
%%
%% The oracle's mechanics, against a second run of the same Cocolog (no
%% swipl needed): its lines, its answers, a goal that ends its child, the
%% two forms of an error. Then, where swipl 9.0.4 is installed, the
%% reference: Cocolog's notes on postfix operators held to swipl
%% (coding/repo/postfix.pl), and the gap of a Cocolog with no postfix
%% operator measured.

:- use_module('test/prelude.pl').
:- use_module(library(reasoning/coding/repo/oracle)).
:- use_module(library(reasoning/coding/repo/postfix)).
:- use_module(library(reasoning/coding/repo/discover)).
:- use_module(library(reasoning/coding/repo/fixtures/changes)).
:- use_module(library(reasoning/coding/repo/notdone)).
:- use_module(library(reasoning/coding/repo/loop)).
:- use_module(library(reasoning/coding/repo/options)).
:- use_module(library(reasoning/coding/repo/kinds)).
:- use_module(library(reasoning/coding/repo/option_ir)).
:- use_module(library(reasoning/coding/compiler/cicili)).
:- use_module(library(reasoning/coding/repo/c_reader)).
:- use_module(library(reasoning/coding/repo/swipl_ir)).
:- use_module(library(reasoning/coding/ir/program)).
:- use_module(library(reasoning/coding/repo/fixtures/thread_create_facts)).
:- use_module(library(reasoning/coding/repo/knowledge)).
:- use_module(library(reasoning/coding/repo/c_facts)).
:- use_module(library(reasoning/coding/repo/library_kind)).
:- use_module(library(reasoning/coding/repo/system_kind)).
:- use_module(library(reasoning/coding/compiler/cocolog)).
:- use_module(library(reasoning/coding/repo/tiers)).
:- use_module(library(reasoning/coding/repo/fault)).

main :-
    forall(member(S, [lines, mechanics, ends, forms, reference, postfix, cvt_text, cocolog_tables, cocolog_lists, model, notdone, options, c_read, ir_facts, knowledge, c_facts, acceptance_set, tiers, library_kind, system_kind, text_kind, cicili_strings, cicili_written, notes_piece, model_frame, loop_rules, loop, kind, wbs_section, facts_loop]), once(S)),
    checks_done.

self(Options) :-
    current_prolog_flag(executable, Exe),
    Options = [reference(cocolog, Exe), seconds(5)].

verdict_texts(Vs, Ts) :-
    findall(T, ( member(v(_, V), Vs), ( V = same(T) -> true ; T = V ) ), Ts).

%% A runner's line, and what is no line of its.
lines :-
    section('the runner''s lines'),
    ( oracle_line('full(goal,3,answers([a],"x")).', F1, K1, I1, T1) -> true ; F1 = none ),
    check('a full line', F1-K1-I1-T1, full-goal-3-'answers([a],"x")'),
    ( oracle_line('formal(pre,12,error(f(a,b))).', F2, K2, I2, T2) -> true ; F2 = none ),
    check('a formal line, commas in its answer', F2-K2-I2-T2, formal-pre-12-'error(f(a,b))'),
    ( oracle_line(hello, _, _, _, _) -> L3 = yes ; L3 = no ),
    check('a line of the goal''s own is passed by', L3, no),
    ( oracle_line('full(other,1,x).', _, _, _, _) -> L4 = yes ; L4 = no ),
    check('a kind that is no pre and no goal is passed by', L4, no).

%% Each kind of answer, written alike by two runs of one Cocolog.
mechanics :-
    section('answers, in one canonical form'),
    self(O),
    Goals = ['X = "s"', 'member(X, [a,b])', 'write(hi), nl', 'atom_length(1, 2, 3)',
             'fail', 'X = f(Y, Y, _)'],
    oracle_batch([], Goals, O, oracle(P, Vs)),
    check('no prelude, no prelude verdicts', P, []),
    ( oracle_same(Vs) -> S = yes ; S = Vs ),
    check('two runs of one Cocolog answer the same', S, yes),
    verdict_texts(Vs, Ts),
    check('the answers', Ts,
          ['answers([=([115],[115])],"")',
           'answers([member(a,[a,b]),member(b,[a,b])],"")',
           'answers([\',\'(write(hi),nl)],"hi\\n")',
           'error(existence_error(procedure,/(atom_length,3)))',
           'answers([],"")',
           'answers([=(f(A,A,B),f(A,A,B))],"")']),
    oracle_compare([], 'X = "s"', [double_quotes(string)|O], V2),
    check('double_quotes(string) reads a string', V2, same('answers([=("s","s")],"")')),
    oracle_compare([], 'member(X, [a,b])', [solutions(1)|O], V3),
    check('solutions(1): the first answer', V3, same('answers([member(a,[a,b])],"")')),
    oracle_compare([], 'f(', O, same(T4)),
    ( sub_atom(T4, 0, _, _, 'unread(syntax_error(') -> R4 = yes ; R4 = T4 ),
    check('a goal whose text does not read', R4, yes),
    oracle_compare(['op(700, xfx, ===>)'], 'term_to_atom(T, ''a ===> b'')', O, V5),
    check('a prelude''s operator reads the goals after it', V5,
          same('answers([term_to_atom(===>(a,b),\'a ===> b\')],"")')),
    ( oracle_differing(Vs, D) -> true ; D = none ),
    check('no goal differs', D, []).

%% A goal that ends its child: the goals after it run alone.
ends :-
    section('a child that ends'),
    self(O0),
    O = [seconds(2)|O0],
    oracle_batch([], [true, halt, 'repeat, fail', 'X = 1'], O, oracle(_, Vs)),
    verdict_texts(Vs, Ts),
    check('a halt, a goal out of time, and the goals after them',
          Ts, ['answers([true],"")', 'ended(0)', timeout, 'answers([=(1,1)],"")']),
    oracle_batch([halt], [true], O, oracle(Ps, Gs)),
    check('a prelude goal that ends the child ends each goal', Ps-Gs,
          [v(halt, same('ended(0)'))]-[v(true, same('ended(0)'))]).

%% context(false) compares an error's formal alone; context(true) the ball.
forms :-
    section('the two forms of an error'),
    self(O),
    oracle_compare([], 'atom_length(1, 2, 3)', [context(true)|O], same(T)),
    (   sub_atom(T, 0, _, _, 'error(error(existence_error(procedure,/(atom_length,3)),context(')
    ->  R = yes
    ;   R = T
    ),
    check('context(true): the whole ball', R, yes).

%% The reference: swipl 9.0.4, and no other.
have_swipl :-
    oracle_swipl_version(swipl, '9.0.4').

reference :-
    section('the reference'),
    (   have_swipl
    ->  catch(oracle_compare([], true, [swipl_version('9.9.9')], _),
              error(oracle_reference(swipl, V), _), true),
        check('a swipl of another version is refused, by its version', V, '9.0.4'),
        oracle_compare([], 'X = "s"', [], V2),
        check('double_quotes is set alike: a string literal reads as codes in both',
              V2, same('answers([=([115],[115])],"")')),
        oracle_compare([], 'term_string(T, ''a + b'', [subterm_positions(P)])', [], V3),
        ( V3 = differ(_, _) -> R3 = differ ; V3 = same(_) -> R3 = same ; R3 = V3 ),
        ( getenv('ORACLE_COCOLOG', Me0), Me0 \== '' -> Me = Me0 ; current_prolog_flag(executable, Me) ),
        ( notdone_version_from(Me, 3-87-0) -> W3 = same ; W3 = differ ),
        check('a gap the oracle found: term_string/3 bound no subterm_positions before Cocolog 3.87.0, which closed it',
              R3, W3),
        %% (2.70.3) a text past ASCII reads alike in both, under a locale
        %% that is not UTF-8 too: swipl read the runner as Latin-1 there
        ( getenv('LC_ALL', LcAll4) -> true ; LcAll4 = none ),
        setenv('LC_ALL', 'C'),
        oracle_compare([], 'atom_length(''caf\u00E9'', N), atom_codes(''\u03B1\u03B2'', C)', [], V4),
        ( LcAll4 == none -> unsetenv('LC_ALL') ; setenv('LC_ALL', LcAll4) ),
        check('a text past ASCII reads alike in both under the C locale (2.70.3: swipl read the runner as Latin-1, and every claim about a name past ASCII differed)',
              V4, same('answers([\',\'(atom_length(caf\u00E9,4),atom_codes(\u03B1\u03B2,[945,946]))],"")'))
    ;   format("  SKIP: swipl 9.0.4 is not installed (the oracle's reference)~n", [])
    ).

%% (2.74.0) PL_get_text()'s flags: the reasoning's helper of each set held
%% to swipl's builtins that read with it (coding/repo/fixtures/cvt_text.pl)
cvt_text :-
    section('PL_get_text''s flags, held to swipl'),
    S1 = bin('|', bin('|', id('CVT_ATOM'), id('CVT_LIST')), id('CVT_EXCEPTION')),
    S2 = bin('|', id('CVT_ATOMIC'), id('CVT_EXCEPTION')),
    S3 = bin('|', id('CVT_ATOM'), id('CVT_LIST')),
    S4 = bin('|', id('CVT_WRITE'), id('CVT_EXCEPTION')),
    findall(H, ( member(Fl, [S1, S2, S3, S4]), ( swipl_ir:si_cvt_helper(Fl, H0) -> H = H0 ; H = open ) ), Hs),
    check('a call''s flags name its helper: CVT_ATOMIC''s the one of 2.45.0, any other set its own; with no CVT_EXCEPTION it is no such call (2.74.0: any but CVT_ATOMIC|CVT_EXCEPTION was open; 2.81.0: CVT_WRITE''s too)',
          Hs, [pl_get_text_m5, pl_get_text_atomic, open, pl_get_text_m128]),
    %% (2.77.0) with no CVT_EXCEPTION the call returns FALSE where the term
    %% is no text: a C function translated and run, each set of flags
    %% succeeding where the same with CVT_EXCEPTION succeeds and failing
    %% where that one raises
    findall(Fl-Ok, ( member(Fl, ['CVT_ATOM|CVT_STRING', 'CVT_LIST', 'CVT_ALL']),
                     atom_concat(Fl, '|CVT_EXCEPTION', FlE),
                     cvt_c_run(Fl, OsN), cvt_c_run(FlE, OsE),
                     ( maplist(cvt_c_agree, OsN, OsE) -> Ok = agree ; Ok = OsN-OsE ) ), Ags),
    cvt_c_run('CVT_WRITE', OsW),
    ( is_list(OsW), forall(member(_-OW, OsW), OW == succeeded) -> WW = written ; WW = OsW ),
    check('PL_get_text with no CVT_EXCEPTION: a predicate that returns FALSE where it does not read fails where the same with CVT_EXCEPTION raises, and succeeds where it succeeds; with CVT_WRITE every term reads (2.77.0: open)',
          Ags-WW, ['CVT_ATOM|CVT_STRING'-agree, 'CVT_LIST'-agree, 'CVT_ALL'-agree]-written),
    cvt_varnofail,
    cvt_write_flags,
    (   have_swipl
    ->  F = 'coding/repo/fixtures/cvt_text.pl',
        load_files(F, [if(true)]),
        set_prolog_flag(double_quotes, codes),
        cvt_terms(Ts),
        with_output_to(string(Mine),
            forall(( member(M, [5, 6, 55]), member(T, Ts) ),
                   ( format(atom(H), 'pl_get_text_m~w', [M]), swipl_ir:swipl_api_helper(H, Def), cvt_term(T, X),
                     catch(program_call(program(H, [Def]), H, [X], O), E, O = caught(E)),
                     cvt_ir(M, O, R), cvt_line(M, T, R) ))),
        format(atom(Cmd), 'LC_ALL=C.UTF-8 swipl -q -g cvt_main -t halt ~w', [F]),
        proc_run(Cmd, 60000, SwiCs, _), string_codes(Swi, SwiCs),
        split_string(Mine, "\n", "", ML), split_string(Swi, "\n", "", SL), length(SL, NL),
        findall(A-B, ( nth1(I, ML, A), nth1(I, SL, B), A \== B ), Diffs),
        check('PL_get_text of the flags of text_to_string/2, string_codes/2 and get_string_code/3: the helpers answer each of 24 terms as swipl''s builtins do (an atom, a string, numbers, lists of codes or characters, partial, improper, out of range)',
              NL-Diffs, 71-[]),
        %% and as the Cocolog writer writes them (the text kind's path), run
        %% in Cocolog
        scratch(D),
        forall(member(M, [5, 6, 55]),
               ( format(atom(H), 'pl_get_text_m~w', [M]), swipl_ir:swipl_api_helper(H, Def),
                 program_cocolog_clauses(program(H, [Def]), [prefix('$t_'), entries([])], Ls),
                 format(atom(WF), '~w/cvtw_~w.pl', [D, M]),
                 atomic_list_concat(Ls, '\n', LT), atom_concat(LT, '\n', LT1), atom_codes(LT1, LC), write_file_from_codes(WF, LC) )),
        absolute_file_name(F, AF),
        format(atom(RT), ':- ensure_loaded(~q).~n:- ensure_loaded(~q).~n:- ensure_loaded(~q).~n:- ensure_loaded(~q).~n~w',
               [AF, D/'cvtw_5.pl', D/'cvtw_6.pl', D/'cvtw_55.pl',
                'cvt_n(55, S, R) :- !, ( string_length(S, 0) -> R = empty ; string_code(1, S, C), R = code(C) ).\ncvt_n(_, S, value(S)).\ngo :- set_prolog_flag(double_quotes, codes), cvt_terms(Ts), forall(( member(M, [5, 6, 55]), member(T, Ts) ), ( format(atom(P), \'$t_pl_get_text_m~w\', [M]), G =.. [P, X, S], cvt_term(T, X), catch(( call(G) -> cvt_n(M, S, R) ; R = fail ), E, ( E = error(Fm, _) -> R = error(Fm) ; R = caught(E) )), cvt_line(M, T, R) )).\n']),
        format(atom(RF), '~w/run.pl', [D]), atom_codes(RT, RC), write_file_from_codes(RF, RC),
        current_prolog_flag(executable, Exe),
        format(atom(Cmd2), '~w run ~w go 2>&1', [Exe, RF]),
        proc_run(Cmd2, 120000, CoCs, _), string_codes(Co, CoCs),
        split_string(Co, "\n", "", CL),
        findall(A-B, ( nth1(I, CL, A), nth1(I, SL, B), A \== B ), Diffs2), length(CL, NC),
        check('...and the Cocolog writer''s clauses of them, run in Cocolog, answer each as swipl''s builtins do',
              NC-Diffs2, 71-[])
    ;   format("  SKIP the comparison: swipl 9.0.4 is not installed~n", [])
    ).

%% (2.75.0) a table of systems code written by the Cocolog writer
%% (coding/repo/fixtures/cct_seq.pl): through 2.74.0 the writer refused one
cocolog_tables :-
    section('the Cocolog writer: a table of systems code'),
    Kind = system([char_conversion/2-pl_char_conversion, current_char_conversion/2-pl_current_char_conversion],
                  'coding/repo/fixtures/swipl_char_conversion.c', 'coding/repo/fixtures/swipl_setup.c'),
    sk_program(Kind, [], program(P, _, _, _)),
    P = program(_, Defs), memberchk(table(Tb, _, _, Init), Defs), length(Init, NI),
    (   catch(program_cocolog_clauses(P, [prefix('$t_'), entries([entry(t_cc, 2, char_conversion),
                                                                    entry(t_ccc, 3, current_char_conversion_first)])], Ls),
              _, fail)
    ->  atom_concat('$t_tab_', Tb, TN),
        format(atom(Dyn), ':- dynamic(~q).', [TN/2]),
        format(atom(QTN), '~q(', [TN]),
        findall(L, ( member(L, Ls), sub_atom(L, 0, _, _, QTN), sub_atom(L, _, 1, 0, '.') ), Facts),
        length(Facts, NF),
        ( memberchk(Dyn, Ls) -> W1 = declared-NF ; W1 = none-NF )
    ;   Ls = [], W1 = refused
    ),
    check('the char_conversion program is written by the Cocolog writer, its table a dynamic predicate whose first clauses are its first entries (2.75.0: refused, systems_code(cocolog, [table]))',
          W1, declared-NI),
    (   have_swipl, Ls \== []
    ->  scratch(D),
        format(atom(WF), '~w/written.pl', [D]),
        atomic_list_concat(Ls, '\n', LT), atom_concat(LT, '\n', LT1), atom_codes(LT1, LC), write_file_from_codes(WF, LC),
        absolute_file_name('coding/repo/fixtures/cct_seq.pl', SF),
        format(atom(RT), ':- ensure_loaded(~q).~n:- ensure_loaded(~q).~n', [SF, WF]),
        format(atom(RF), '~w/run.pl', [D]), atom_codes(RT, RC), write_file_from_codes(RF, RC),
        current_prolog_flag(executable, Exe),
        format(atom(C1), '~w run ~w "cct_main(written)" 2>&1', [Exe, RF]),
        format(atom(C2), 'LC_ALL=C.UTF-8 swipl -q -g "cct_main(swipl)" -t halt ~w 2>&1', [SF]),
        proc_run(C1, 120000, O1, _), proc_run(C2, 60000, O2, _),
        atom_codes(A1, O1), atom_codes(A2, O2),
        atomic_list_concat(L1, '\n', A1), atomic_list_concat(L2, '\n', A2), length(L2, N2),
        findall(X-Y, ( nth1(I, L1, X), nth1(I, L2, Y), X \== Y ), Ds),
        check('...and its clauses, run in Cocolog, answer 17 goals of char_conversion/2 and current_char_conversion/2 as swipl does, the table''s state carried from each to the next',
              N2-Ds, 18-[])
    ;   format("  SKIP the comparison: no clauses written, or swipl 9.0.4 is not installed~n", [])
    ).

%% (2.76.0) lists of systems code: two programs written in one half, each
%% with its own list helpers; through 2.75.0 the writer refused a list
cocolog_lists :-
    section('the Cocolog writer: lists of systems code'),
    atom_string(type_error, TE), atom_string(atom, AT),
    Body = [ if(t_is(atom, var(t)), [], [throw(t_compound(string(TE), [t_atom(string(AT)), var(t)]))]),
             assign(s, atom_text(var(t))),
             assign(xs, list(int, [])),
             assign(i, int(0)),
             while(binary(lt, var(i), unary(len, var(s))),
                   [ assign(xs, insert(var(xs), unary(len, var(xs)), binary(code_at, var(s), var(i)))),
                     assign(xs, insert(var(xs), unary(len, var(xs)), binary(code_at, var(s), var(i)))),
                     assign(i, binary(add, var(i), int(1))) ]),
             assign(r, t_nil),
             assign(j, unary(len, var(xs))),
             while(binary(gt, var(j), int(0)),
                   [ assign(j, binary(sub, var(j), int(1))),
                     assign(r, t_cons(t_int(get(var(xs), var(j))), var(r))) ]),
             if(unify(var(out), var(r)), [succeed], [fail]) ],
    P = program(dbl, [function(dbl, [param(t, term), param(out, term)], pred, Body)]),
    findall(T-O, ( member(T, [ab, '']), program_call(P, dbl, [T, O], succeeded) ), IR),
    (   catch(( program_cocolog_clauses(P, [prefix('$l1_'), entries([entry(t_dbl1, 2, dbl)])], L1),
                program_cocolog_clauses(P, [prefix('$l2_'), entries([entry(t_dbl2, 2, dbl)])], L2) ), _, fail)
    ->  findall(L, ( member(L, L1), member(Pre, ['len__(', 'get__(', 'insert__(', 'make__(', 'items__(']), sub_atom(L, 0, _, _, Pre) ), Bare)
    ;   Bare = refused
    ),
    %% loaded only where each program's helpers are its own: two programs'
    %% helpers of one name are each other's clauses
    (   Bare == []
    ->  scratch(D), format(atom(WF), '~w/lists.pl', [D]),
        append(L1, L2, Ls), atomic_list_concat(Ls, '\n', LT), atom_concat(LT, '\n', LT1), atom_codes(LT1, LC),
        write_file_from_codes(WF, LC), load_files(WF, [if(true)]),
        findall(T-O, ( member(T, [ab, '']), call(t_dbl1, T, O) ), W1),
        findall(T-O, ( member(T, [ab, '']), call(t_dbl2, T, O) ), W2),
        catch(( call(t_dbl1, 1, _) -> E3 = none ; E3 = fail ), error(E3, _), true),
        R = Bare-W1-W2-E3
    ;   R = Bare
    ),
    check('a program with a list is written for a Prolog half, its list helpers under its own prefix, and two such programs in one process each answer as the IR''s reference does (2.76.0: refused, systems_code(cocolog, [list]))',
          R, []-IR-IR-type_error(atom, 1)).

%% a C function that reads its argument's text with flags Fl and succeeds
%% where it reads, translated and run on terms: each Term-Outcome, or open
cvt_c_run(Fl, Os) :- cvt_c_run(Fl, cond, Os).

%% (2.81.0) the same of a switch on the call: case TRUE succeeds, case
%% FALSE fails, and so does what follows the switch
cvt_c_run(Fl, Form, Os) :-
    (   Form == switch
    ->  format(atom(T), 'static foreign_t~npl_t(term_t in)~n{ PL_chars_t tin;~n~n  switch ( PL_get_text(in, &tin, ~w) )~n  { case TRUE:~n      return TRUE;~n    case FALSE:~n      return FALSE;~n  }~n  return FALSE;~n}~n', [Fl])
    ;   format(atom(T), 'static foreign_t~npl_t(term_t in)~n{ PL_chars_t tin;~n~n  if ( !PL_get_text(in, &tin, ~w) )~n    return FALSE;~n  return TRUE;~n}~n', [Fl])
    ),
    swipl_system(T, [t/1-pl_t], [facts([])], R),
    (   R = program(P, _, _, _)
    ->  P = program(Fn, _),
        atom_string(s, S),
        findall(X-O, ( member(X, [abc, S, 1, 1.5, f(x), [0'a], [a, b], [a|b], [0'a|_], [foo], _]),
                       catch(program_call(P, Fn, [X], O), E, O = caught(E)) ), Os)
    ;   Os = open
    ).

cvt_c_agree(X-succeeded, X-succeeded).
cvt_c_agree(X-failed, X-raised_error(_)).

%% (2.81.0) CVT_VARNOFAIL: the call returns 2 where the term can bind.
%% Its switch, as swipl's string_x() (string_codes/2 and its kin) reads
%% it: case TRUE, case FALSE, and where it can bind what follows -- here
%% a FALSE, which string_codes(T, L) with L unbound reads as an
%% instantiation error, L being the text it then reads. The outcomes of
%% the switch translated and run are held to swipl's string_codes/2. And
%% its condition: the call's 2 holds as its TRUE does.
cvt_varnofail :-
    cvt_c_run('CVT_ALL|CVT_EXCEPTION|CVT_VARNOFAIL', switch, Os1),
    (   is_list(Os1)
    ->  findall(R, ( member(_-O, Os1), cvt_vnf_swipl(O, R) ), Rs1)
    ;   Rs1 = Os1
    ),
    (   have_swipl
    ->  Prog = 'main :- atom_string(s, S), forall(member(T, [abc, S, 1, 1.5, f(x), [0\'a], [a, b], [a|b], [0\'a|_], [foo], _]), ( catch(( string_codes(T, _) -> R = succeeded ; R = failed ), error(E, _), R = raised(E)), format("~q~n", [R]) )).',
        scratch(D), format(atom(PF), '~w/vnf.pl', [D]),
        atom_codes(Prog, PCs), write_file_from_codes(PF, PCs),
        format(atom(Cmd), 'LC_ALL=C.UTF-8 swipl -q -g main -t halt ~w', [PF]),
        proc_run(Cmd, 60000, SOut, _),
        atom_codes(SA, SOut), atomic_list_concat(SLs0, '\n', SA), exclude(==(''), SLs0, SLs),
        findall(R, ( member(L, SLs), term_to_atom(R, L) ), Rs2),
        check('CVT_VARNOFAIL in a switch, as swipl''s string_codes/2 reads: TRUE, FALSE, and 2 where the term or a list''s tail can bind, each outcome as swipl''s (2.81.0: open)',
              Rs1, Rs2)
    ;   format("  SKIP: swipl 9.0.4 is not installed: CVT_VARNOFAIL's switch~n", [])
    ),
    cvt_c_run('CVT_ATOM|CVT_LIST|CVT_EXCEPTION|CVT_VARNOFAIL', cond, Os3),
    findall(X-O, ( member(X0-O, Os3), ( var(X0) -> X = var ; X0 = [_|T], var(T) -> X = partial ; X = X0 ) ), Os4),
    findall(K-O, ( member(K, [var, partial, abc, [a|b]]), memberchk(K-O0, Os4), ( O0 = raised_error(E) -> functor(E, F, _), O = F ; O = O0 ) ), Os5),
    check('CVT_VARNOFAIL in a condition: a variable and a partial list hold (the call''s 2), a text holds, a term that is none raises',
          Os5, [var-succeeded, partial-succeeded, abc-succeeded, [a|b]-type_error]).

%% the outcome of string_codes(T, L), L unbound, by the switch's
cvt_vnf_swipl(succeeded, succeeded).
cvt_vnf_swipl(failed, raised(instantiation_error)).
cvt_vnf_swipl(raised_error(E), raised(E)).

%% (2.81.0) CVT_VARIABLE and the write flags held to swipl's own
%% PL_get_text(), built as a foreign library (fixtures/cvt_get.c)
cvt_write_flags :-
    (   have_swipl, shell('command -v swipl-ld >/dev/null 2>&1 && command -v clang >/dev/null 2>&1', 0)
    ->  scratch(D),
        absolute_file_name('coding/repo/fixtures/cvt_get.c', CF),
        format(atom(Mk), 'cd ''~w'' && swipl-ld -cc clang -shared -o cvt_get ''~w'' 2>&1', [D, CF]),
        proc_run(Mk, 120000, _, MkE),
        F = 'coding/repo/fixtures/cvt_text.pl',
        load_files(F, [if(true)]),
        set_prolog_flag(double_quotes, codes),
        cvt_get_masks(Ms), cvt_all_terms(Ts),
        with_output_to(string(Mine),
            forall(( member(M, Ms), member(T, Ts) ),
                   ( cvt_term(T, X), cvt_get_ir(M, X, R), cvt_get_line(M, T, R) ))),
        absolute_file_name(F, FA),
        format(atom(Cmd2), 'cd ''~w'' && LC_ALL=C.UTF-8 swipl -q -g "use_foreign_library(''~w/cvt_get''), cvt_get_main" -t halt ''~w''',
               [D, D, FA]),
        proc_run(Cmd2, 60000, SwiCs, _), string_codes(Swi, SwiCs),
        split_string(Mine, "\n", "", ML), split_string(Swi, "\n", "", SL),
        findall(A-B, ( nth1(I, ML, A), nth1(I, SL, B), A \== B ), Diff0),
        length(ML, NM), length(SL, NS),
        ( Diff0 = [Fst|_] -> Diff = Fst ; Diff = none ),
        check('CVT_VARIABLE, CVT_WRITE, CVT_WRITE_CANONICAL and CVT_WRITEQ: each mask''s helper on 33 terms as swipl''s own PL_get_text() reads them (the variable names made `_''; 2.81.0: open)',
              MkE-NM-Diff, 0-NS-none),
        %% and as the Cocolog writer writes the helpers of the masks with
        %% CVT_EXCEPTION (the text kind's path), run in Cocolog
        findall(M, ( member(M, Ms), M /\ 4096 =\= 0 ), EMs),
        forall(member(M, EMs),
               ( M1 is M - 4096,
                 (   M1 =:= 51 -> H = pl_get_text_atomic ; format(atom(H), 'pl_get_text_m~w', [M1]) ),
                 swipl_ir:swipl_api_helper(H, Def),
                 program_cocolog_clauses(program(H, [Def]), [prefix('$w_'), entries([])], Ls),
                 format(atom(WF), '~w/cvtg_~w.pl', [D, M]),
                 atomic_list_concat(Ls, '\n', LT), atom_concat(LT, '\n', LT1), atom_codes(LT1, LC), write_file_from_codes(WF, LC) )),
        findall(L, ( member(M, EMs), format(atom(WF2), '~w/cvtg_~w.pl', [D, M]), format(atom(L), ':- ensure_loaded(~q).', [WF2]) ), LLs),
        atomic_list_concat(LLs, '\n', LoadT),
        format(atom(RT), ':- ensure_loaded(~q).~n~w~ngo :- set_prolog_flag(double_quotes, codes), cvt_all_terms(Ts), forall(( member(M, ~q), member(T, Ts) ), ( M1 is M - 4096, ( M1 =:= 51 -> P = \'$w_pl_get_text_atomic\' ; format(atom(P), \'$w_pl_get_text_m~~w\', [M1]) ), G =.. [P, X, S], cvt_term(T, X), catch(( call(G) -> R = value(S) ; R = fail ), E, ( E = error(Fm, _) -> R = error(Fm) ; R = caught(E) )), cvt_get_line(M, T, R) )).~n',
               [FA, LoadT, EMs]),
        format(atom(RF), '~w/rung.pl', [D]), atom_codes(RT, RC), write_file_from_codes(RF, RC),
        current_prolog_flag(executable, Exe),
        format(atom(Cmd3), '~w run ~w go 2>&1', [Exe, RF]),
        proc_run(Cmd3, 120000, CoCs, _), string_codes(Co, CoCs),
        split_string(Co, "\n", "", CL0), exclude([X]>>string_length(X, 0), CL0, CL),
        findall(B, ( member(B, SL), split_string(B, " ", "", [MS|_]), number_string(MN, MS), memberchk(MN, EMs) ), SLE),
        length(CL, NCL), length(SLE, NSLE),
        findall(A-B, ( nth1(I, CL, A), nth1(I, SLE, B), A \== B ), WD0),
        ( WD0 = [WF0|_] -> WDiff = WF0 ; WDiff = none ),
        check('...and the Cocolog writer''s clauses of the helpers with CVT_EXCEPTION (written_text, quoted_text and canonical_text among them), run in Cocolog, answer each as swipl''s own PL_get_text()',
              NCL-WDiff, NSLE-none)
    ;   format("  SKIP: swipl-ld or clang is not installed: the write flags held to swipl's PL_get_text()~n", [])
    ).

%% the reasoning's helper of mask M on X: with CVT_EXCEPTION (4096) the
%% text or the raise, else whether it reads and its text
cvt_get_ir(M, X, R) :-
    (   M /\ 4096 =\= 0
    ->  M1 is M - 4096, format(atom(H), 'pl_get_text_m~w', [M1]),
        swipl_ir:swipl_api_helper(H, Def),
        catch(program_call(program(H, [Def]), H, [X], O), E, O = caught(E)),
        (   O = value(S0) -> cvt_norm(S0, S), R = value(S)
        ;   O = raised_error(Er) -> R = error(Er)
        ;   R = other(O)
        )
    ;   format(atom(HO), 'pl_get_text_ok~w', [M]), format(atom(HN), 'pl_get_text_nx~w', [M]),
        swipl_ir:swipl_api_helper(HO, DO), swipl_ir:swipl_api_helper(HN, DN),
        program_call(program(HO, [DO]), HO, [X], OO),
        (   OO = value(false) -> R = fail
        ;   program_call(program(HN, [DN]), HN, [X], value(S0)), cvt_norm(S0, S), R = value(S)
        )
    ).

cvt_ir(55, value(S), R) :- !, ( string_length(S, 0) -> R = empty ; string_code(1, S, C), R = code(C) ).
cvt_ir(_, value(S), value(S)) :- !.
cvt_ir(_, raised_error(E), error(E)) :- !.
cvt_ir(_, O, other(O)).

%% Cocolog's notes on postfix operators, every row, held to swipl; and
%% the gap of a Cocolog with no postfix operator.
postfix :-
    section('postfix operators: the notes held to swipl'),
    (   have_swipl
    ->  postfix_prelude(Pre),
        findall(G, postfix_case(prelude, G, _), Gs),
        oracle_batch(Pre, Gs, [context(true)], oracle(PVs, GVs)),
        findall(v(G, V), ( postfix_case(alone, G, _),
                           oracle_compare([], G, [context(true)], V) ), AVs),
        append([PVs, GVs, AVs], All),
        findall(G, ( member(v(G, V), PVs), ref_text(V, T), \+ postfix_pre(G, T) ), BadP),
        findall(G, ( member(v(G, V), GVs), ref_text(V, T), \+ postfix_case(prelude, G, T) ), BadG),
        findall(G, ( member(v(G, V), AVs), ref_text(V, T), \+ postfix_case(alone, G, T) ), BadA),
        length(All, N),
        check('the goals: twelve declarations, 56 after them, 9 alone', N, 77),
        check('swipl answers each declaration as the notes say', BadP, []),
        check('swipl answers each goal after them as the notes say', BadG, []),
        check('swipl answers each goal alone as the notes say', BadA, []),
        findall(G, member(v(G, same(_)), All), Same),
        length(Same, NS),
        Differ is N - NS,
        (   memberchk(v('op(200, xf, ff)', differ(C, _)), PVs),
            sub_atom(C, 0, _, _, 'error(error(domain_error(operator_specifier,xf)')
        ->  findall(G, postfix_cocolog_same(G), Want),
            check('a Cocolog with no postfix operator answers these as swipl does', Same, Want),
            check('and differs on the rest', Differ, 67)
        ;   format("  the Cocolog under test has postfix operators: ~w of ~w differ~n",
                   [Differ, N])
        )
    ;   format("  SKIP: swipl 9.0.4 is not installed (the oracle's reference)~n", [])
    ).

ref_text(same(T), T).
ref_text(differ(_, T), T).

%% ---- the repository model (2.28.0, stage 2) --------------------------------
%%
%% A Cocolog checkout that holds the commits of
%% coding/repo/fixtures/changes.pl: $REPO_CHECKOUT, else ../cocolog. The
%% branch reasoning-coding-test's two commits are in a clone of it.

repo_checkout(C) :-
    (   getenv('REPO_CHECKOUT', C0), C0 \== '' -> true ; C0 = '../cocolog' ),
    absolute_file_name(C0, C),      % the loop's runs work in directories of their own
    forall(known_change(Cm, _),
           ( format(atom(Cmd), 'cd ''~w'' && git cat-file -e ~w^{commit} 2>/dev/null', [C, Cm]),
             proc_run(Cmd, 30000, _, 0) )).

model :-
    section('the repository model'),
    (   repo_checkout(C)
    ->  model_facts(C),
        model_predict(C),
        model_score(C),
        (   c_facts_store -> model_store(C) ; format("  SKIP the model in a store: this Cocolog has no embedded store~n", []) )
    ;   format("  SKIP: no checkout with the commits of fixtures/changes.pl (REPO_CHECKOUT)~n", [])
    ).

model_facts(C) :-
    repo_discover(C, db360be, Fs),
    ( memberchk(file('modules/thread/thread.cicili', K1), Fs) -> true ; K1 = none ),
    check('a file and its kind', K1, module(thread)),
    ( memberchk(def(row('thread-predicates', thread_create, 3, Fn), P2, _), Fs) -> true ; Fn = none, P2 = none ),
    check('a row of a module''s table, its C function and its file',
          Fn-P2, th_create3-'modules/thread/thread.cicili'),
    ( memberchk(def(func(th_create3), P3, _), Fs) -> true ; P3 = none ),
    check('a Cicili function''s file', P3, 'modules/thread/thread.cicili'),
    ( memberchk(def(clause(repo_discover, A4), _, _), Fs) -> true ; A4 = none ),
    check('no clause of another repository', A4, none),
    ( memberchk(case(thread), Fs) -> CT = yes ; CT = no ),
    check('a case of test/run.pl''s pl_names/1', CT, yes),
    findall(K-W, ( member(rule(K, obligation(W, _), _), Fs) ), Rules),
    length(Rules, NR),
    check('every rule written by hand is read', NR, 14),
    findall(R, ( member(R, Fs), ( R = rule(_, _, evidence(none, _)) ; R = generator(_, _, evidence(none, _)) ) ), NoEv),
    check('and each rule and generator has its line at the commit', NoEv, []),
    ( memberchk(rule(version, _, evidence(EF, EL)), Fs) -> true ; EF = none, EL = 0 ),
    check('a rule''s evidence: the line that grep -n gives', EF-EL, 'CLAUDE.md'-268),
    findall(M, member(at_module(M), Fs), Ats),
    check('the modules a first call loads', Ats, [signal, stream, thread]).

model_predict(C) :-
    repo_discover(C, '1c4418c', Fs),
    repo_predict(Fs, change(module(thread), [thread_create/3], [from(notdone)]), P1),
    check('thread_create/3 at 1c4418c: new, so its row, its autoload line and its item',
          P1, ['COMPAT.md', 'NOTDONE.md', 'STATUS.md', 'cocolog.cicili',
               'lib/autoload.cicili', 'lib/solve.cicili',
               'modules/thread/thread.cicili', 'test/thread.pl']),
    repo_predict(Fs, change(module(thread), [thread_create/2], []), P2),
    check('thread_create/2: known, so where it is defined',
          P2, ['COMPAT.md', 'STATUS.md', 'cocolog.cicili',
               'modules/thread/thread.cicili', 'test/thread.pl']).

%% the 22 commits: what the model covers, kind by kind, measured, and the
%% two branch tasks' misses named
model_score(C) :-
    findall(Kind-s(NT, NM, NV),
            ( known_change(Cm, Ch),
              repo_score(C, Cm, Ch, score(T, M, V)),
              arg(1, Ch, K0), functor(K0, Kind, _),
              length(T, NT), length(M, NM), length(V, NV),
              (   memberchk(Cm, ['1c4418c', db360be])
              ->  nb_setval(Cm, M)
              ;   true
              ) ),
            Rows),
    findall(Kind-Sum,
            ( member(Kind, [notes, tutorial, module, engine, library]),
              findall(S, member(Kind-S, Rows), Ss),
              model_sum(Ss, Sum) ),
            Sums),
    %% (2.96.0: a new library's row in the linter's index, index_row, was
    %% two of the sixteen files the libraries' commits touched unpredicted)
    check('touched, missed and in vain, by kind (2.28.0''s measure; the libraries'' since 2.96.0)',
          Sums, [notes-s(5, 0, 0), tutorial-s(1, 0, 0), module-s(20, 5, 0),
                 engine-s(142, 75, 15), library-s(30, 14, 0)]),
    nb_getval('1c4418c', M1), nb_getval(db360be, M2),
    check('the branch tasks miss the engine''s side alone',
          M1-M2, ['lib/builtins-db.cicili', 'lib/module.cicili', 'lib/sdk.cicili']-
                 ['lib/module.cicili', 'lib/sdk.cicili']).

model_sum(Ss, s(T, M, V)) :-
    foldl([s(A, B, D), s(A0, B0, D0), s(A1, B1, D1)]>>(A1 is A0 + A, B1 is B0 + B, D1 is D0 + D),
          Ss, s(0, 0, 0), s(T, M, V)).

%% the model kept in an embedded store, keyed by its commit: a second
%% process reads it with no git
model_store(C) :-
    scratch(Dir),
    absolute_file_name(C, CA),
    format(atom(Prog), '~w/m.pl', [Dir]),
    current_prolog_flag(executable, Exe),
    format(atom(Text),
           ':- use_module(library(reasoning/coding/repo/discover)).~nmain :- current_prolog_flag(argv, Av), last(Av, Co), repo_model(Co, db360be), aggregate_all(count, repo_fact(db360be, _), N), aggregate_all(count, repo_fact(db360be, case(_)), Nc), format("~~w ~~w~~n", [N, Nc]).~n',
           []),
    atom_codes(Text, Codes),
    write_file_from_codes(Prog, Codes),
    format(atom(Cmd1), 'cd ''~w'' && ''~w'' --embed store -s m.pl -- ''~w'' 2>&1', [Dir, Exe, CA]),
    proc_run(Cmd1, 300000, O1, E1),
    format(atom(Cmd2), 'cd ''~w'' && ''~w'' --embed store -s m.pl -- /nonexistent 2>&1', [Dir, Exe]),
    proc_run(Cmd2, 300000, O2, E2),
    atom_codes(A1, O1), atom_codes(A2, O2),
    (   E1 =:= 0, E2 =:= 0, A1 == A2,
        atomic_list_concat([N1, Nc1|_], ' ', A1), atom_number(N1, NN), NN > 20000,
        sub_atom(Nc1, 0, _, _, '69')
    ->  SOK = yes
    ;   SOK = E1-A1-E2-A2
    ),
    check('a second process reads the model from the store, with no checkout', SOK, yes),
    format(atom(Clean), 'rm -rf ''~w''', [Dir]),
    proc_run(Clean, 60000, _, _).

%% ---- a NOT DONE item as a measured specification (2.29.0, stage 3) --------
%%
%% Cocolog's NOTDONE.md at master's b323c42 (3.82.1), in the same checkout
%% as the model's commits. The measures need swipl 9.0.4, and the thread
%% items two builds: one before the branch's tasks (3.82.1: $NOTDONE_BEFORE,
%% else ../cocolog) and the checkout's own: db360be (3.82.3), whose one
%% regression the measure found, or 8df0ac1 (3.82.4), which fixed it.

notdone :-
    section('a NOT DONE item as a measured specification'),
    (   repo_checkout(C)
    ->  notdone_read(C),
        notdone_plan(C),
        (   have_swipl
        ->  notdone_postfix(C),
            notdone_threads(C)
        ;   format("  SKIP the measures: swipl 9.0.4 is not installed~n", [])
        )
    ;   format("  SKIP: no checkout with the commits of fixtures/changes.pl (REPO_CHECKOUT)~n", [])
    ).

notdone_read(C) :-
    notdone_items(C, b323c42, Items),
    length(Items, NI),
    check('the items of NOTDONE.md, up to "Kept on purpose"', NI, 18),
    ( memberchk(item('Postfix operators', R1, S1, L1, _, N1), Items) -> true ; R1 = none ),
    check('an item: its release, its section, its line and the notes it points to',
          R1-S1-L1-N1, ['3.2.0']-'Gaps against swipl'-13-'Postfix operators: notes from the paused work'),
    ( memberchk(item('thread_create/3', R2, _, _, Sp2, _), Items) -> true ; R2 = none ),
    check('an item with no release, its title''s code span read',
          R2-Sp2, []-['thread_create/3'-23, 'thread_create/2'-24, 'thread_create/3'-25]),
    repo_discover(C, b323c42, Facts),
    findall(S-Gs, ( member(S, ['thread_create/3', ':- include(library(lists)).', 'op(200, xf, ff)',
                               'a ff', 'pl-read.c']),
                    nd_span_goals(Facts, S, Gs) ),
            SGs),
    check('the goals a code span makes',
          SGs, ['thread_create/3'-[g('findall(E, catch((\\+ \\+ thread_create(_, _, _), E = none), error(E, _), true), L)', batch)],
                ':- include(library(lists)).'-[g('include(library(lists))', alone)],
                'op(200, xf, ff)'-[g('op(200, xf, ff)', alone)],
                'a ff'-[g('term_to_atom(T, \'a ff\')', batch)],
                'pl-read.c'-[]]),
    notdone_spec(C, b323c42, 'Postfix operators', [], spec(_, _, Pre, Gs)),
    postfix_prelude(PP),
    subtract(PP, ['op(200, xf, \'++\')'], PP1),
    check('the postfix notes'' declarations, the prelude: stage 0''s but ''++''', Pre, PP1),
    length(Gs, NG),
    check('the postfix item''s goals, the prelude''s among them', NG, 89),
    %% (2.49.0) a library to carry, no item and no predicate: its proposals
    (   catch(notdone_spec(C, b323c42, 'library(random)', [proposal(f, 'random_between(3, 3, X)', batch), proposal(f, 'random_member(X, [a])', batch)], LS), _, fail)
    ->  true ; LS = none ),
    check('a library to carry, no item of NOTDONE.md: the goals of its proposals alone',
          LS, spec('library(random)', [], [], [g(1, 'random_between(3, 3, X)', batch, proposal(f)), g(2, 'random_member(X, [a])', batch, proposal(f))])).

%% the notes' tables against stage 0's fixture: swipl's answer to each row
%% the fixture has, all but the two `++' rows the notes declare nothing for
%% the plan's parts for the postfix item (2.30.3): the writer's lines name
%% no place, and the part takes the definition whose name holds `write',
%% whose code holds a word of its lines and calls what the reader calls
notdone_plan(C) :-
    loop_plan_data([checkout(C), base(b323c42), item('Postfix operators')],
                   plan(_, _, _, _, _, Parts)),
    findall(P, member(part(P, _, _), Parts), Ps),
    check('the plan''s parts: op/3, the reader''s four, the writer',
          Ps, [declare, read/after_operand, read/infix_postfix, read/prefix_postfix, read/errors, write]),
    ( memberchk(part(write, Ws, _), Parts) -> true ; Ws = none ),
    check('the writer''s place, found by its verb, its words and what it calls',
          Ws, [place('lib/syntax.cicili', 'coco-write-fun-body')]).

notdone_postfix(C) :-
    notdone_spec(C, b323c42, 'Postfix operators', [], Spec),
    current_prolog_flag(executable, Exe),
    notdone_measure(Spec, [cocolog(Exe), context(true), seconds(20)], Fs),
    findall(Id, ( member(goal(_, Id, _, T), Fs), postfix_case(_, T, _) ), Rows),
    length(Rows, NR),
    check('49 of the spec''s goals are rows of stage 0''s fixture', NR, 49),
    findall(T, ( member(goal(_, Id, _, T), Fs), postfix_case(_, T, W),
                 memberchk(required(_, Id, R), Fs), R \== W ), Unlike),
    check('swipl answers each as the fixture pinned, but the rows the notes declare no ++ for',
          Unlike, ['format(atom(A), \'~q\', [\'++\'(a)])',
                   'format(atom(A), \'~q\', [\'++\'(\'++\'(a))])']),
    notdone_sets(Fs, Acc, _),
    (   member(goal(_, Id1, _, 'op(200, xf, ff)'), Fs),
        memberchk(current(_, Id1, Cur), Fs),
        sub_atom(Cur, _, _, _, 'domain_error(operator_specifier')
    ->  ( memberchk(Id1, Acc) -> OK = yes ; OK = no ),
        check('where op/3 refuses xf, the declaration is in the acceptance set', OK, yes)
    ;   format("info: this cocolog takes op(200, xf, ff)~n", [])
    ).

notdone_threads(C) :-
    (   getenv('NOTDONE_BEFORE', B0), B0 \== '' -> B = B0 ; B = '../cocolog' ),
    absolute_file_name(B, BA),
    absolute_file_name(C, CA),
    atom_concat(BA, '/cocolog', BExe), atom_concat(BA, '/library', BLib),
    atom_concat(CA, '/cocolog', AExe), atom_concat(CA, '/library', ALib),
    (   notdone_version(BExe, '3.82.1'),
        (   notdone_version(AExe, '3.82.3') -> After = '3.82.3'
        ;   notdone_version(AExe, '3.82.4') -> After = '3.82.4'
        )
    ->  notdone_proposals('coding/repo/fixtures/thread_create.md', batch, TC),
        notdone_proposals('coding/repo/fixtures/thread_initialization.md', alone, TI),
        length(TC, NTC), length(TI, NTI),
        check('the proposals: the stage 1 goals and three of thread_initialization/1', NTC-NTI, 22-3),
        notdone_counts(C, 'thread_initialization/1', TI, BExe, BLib, Ib, _),
        notdone_counts(C, 'thread_initialization/1', TI, AExe, ALib, Ia, _),
        check('thread_initialization/1: 2 goals differ before the task, none at db360be', Ib-Ia, 2/2-0/4),
        notdone_counts(C, 'thread_create/3', TC, BExe, BLib, Cb, Db),
        notdone_counts(C, 'thread_create/3', TC, AExe, ALib, Ca, Da),
        subtract(Da, Db, New),
        (   After == '3.82.3'
        ->  check('thread_create/3: 23 goals differ before the task, 1 at db360be', Cb-Ca, 23/1-1/23),
            check('db360be''s one is a goal the same before it: thread_create/2 of an unbound goal',
                  New, ['findall(E, catch((\\+ \\+ thread_create(_, _), E = none), error(E, _), true), L)'])
        ;   check('thread_create/3: 23 goals differ before the task, none at 3.82.4, which fixed db360be''s regression',
                  Cb-Ca, 23/1-0/24),
            check('and no goal the same before it differs', New, [])
        )
    ;   format("  SKIP the thread items: no 3.82.1 build (NOTDONE_BEFORE, ../cocolog) or the checkout's is not 3.82.3 or 3.82.4~n", [])
    ).

notdone_version(Exe, V) :-
    format(atom(Cmd), 'exec ''~w'' --version 2>/dev/null', [Exe]),
    catch(proc_run(Cmd, 30000, Out, 0), _, fail),
    atom_codes(A, Out),
    atom_concat('cocolog ', V, W),
    sub_atom(A, 0, _, _, W).

%% the build is of version V, X-Y-Z, or later
notdone_version_from(Exe, V) :-
    format(atom(Cmd), 'exec ''~w'' --version 2>/dev/null', [Exe]),
    catch(proc_run(Cmd, 30000, Out, 0), _, fail),
    atom_codes(A, Out), atomic_list_concat([L|_], '\n', A),
    atomic_list_concat([cocolog, VA|_], ' ', L),
    atomic_list_concat([XA, YA, ZA], '.', VA),
    atom_number(XA, X), atom_number(YA, Y), atom_number(ZA, Z),
    X-Y-Z @>= V.

%% NA/NR, the acceptance and the regression sets' sizes; the goals that differ
notdone_counts(C, Title, Proposals, Exe, Lib, NA/NR, Differ) :-
    notdone_spec(C, b323c42, Title, Proposals, Spec),
    notdone_measure(Spec, [cocolog(Exe), library(Lib), seconds(20)], Fs),
    notdone_sets(Fs, Acc, Reg),
    length(Acc, NA), length(Reg, NR),
    findall(T, ( member(goal(_, Id, _, T), Fs), memberchk(Id, Acc) ), Differ).

%% ---- the general acceptance: its set, and what the reasoning lacks (2.40.0) ----
%%
%% REPOSITORY-PLAN.md's general acceptance, beside thread_create/3 (options):
%% normalize_space/2 (text), char_conversion/2 with current_char_conversion/2
%% (state) and library(option) (a library written in Prolog), each a
%% predicate master does not define and NOTDONE.md does not list. Their
%% goals are coding/repo/fixtures/*.md, their answers swipl's; the C of the
%% two of swipl's C is coding/repo/fixtures/swipl_*.c, translated with no
%% fact to name what the reasoning lacks for each.

acceptance_set :-
    section('the general acceptance: the set, its goals, and what the reasoning lacks for each'),
    (   repo_checkout(C), have_swipl,
        (   getenv('NOTDONE_BEFORE', B0), B0 \== '' -> B = B0 ; B = '../cocolog' ),
        absolute_file_name(B, BA),
        atom_concat(BA, '/cocolog', BExe), atom_concat(BA, '/library', BLib),
        notdone_version(BExe, '3.82.1')
    ->  findall(T-N, ( member(T-F-Bt, ['normalize_space/2'-'normalize_space.md'-batch,
                                       'char_conversion/2'-'char_conversion.md'-alone,
                                       'option/2'-'option.md'-batch]),
                       atom_concat('coding/repo/fixtures/', F, P),
                       notdone_proposals(P, Bt, Ps),
                       notdone_counts(C, T, Ps, BExe, BLib, N, _) ), TNs),
        check('the set''s specifications from master (3.82.1), no item of NOTDONE.md: each goal''s answer swipl''s, every one different now',
              TNs, ['normalize_space/2'-15/0, 'char_conversion/2'-10/0, 'option/2'-10/0])
    ;   format("  SKIP the specifications: they want REPO_CHECKOUT, swipl 9.0.4 and a 3.82.1 build (NOTDONE_BEFORE, ../cocolog)~n", [])
    ),
    acceptance_dry('coding/repo/fixtures/swipl_normalize_space.c', normalize_space, R1),
    %% since 2.45.0 the text, the separators and the sink are API facts,
    %% and the file's own functions swipl_system/4's (the section text_kind)
    check('normalize_space/2 alone, no fact: since 2.45.0 the output to a sink an API fact; all it lacks the file''s own function, which swipl_system/4 translates',
          R1, [cond_assign-[write_normalize_space]]),
    acceptance_dry('coding/repo/fixtures/swipl_char_conversion.c', pl_char_conversion, R2),
    %% since 2.42.0 PL_get_char is an API fact, and the table and the
    %% redo are swipl_system/4's (the section system_kind): a function
    %% translated alone, as at 2.40.0, lacks only the file's state
    check('char_conversion/2 alone, no fact and no state: its table a C array, all it lacks (PL_get_char an API fact since 2.42.0)',
          R2, [missing-['char_conversion_table[]']]),
    acceptance_dry('coding/repo/fixtures/swipl_char_conversion.c', pl_current_char_conversion, R3),
    (   member(system-N3, R3), memberchk('FRG_REDO', N3), memberchk('ForeignControl', N3)
    ->  W3 = nondeterministic ; W3 = R3 ),
    check('current_char_conversion/2 alone: its switch on ForeignControl (FRG_REDO) is no statement of one function; swipl_system/4 splits it',
          W3, nondeterministic).

%% the open parts of a C function of swipl's translated with no fact
acceptance_dry(File, CName, Opens) :-
    read_file_to_codes(File, Cs), atom_codes(T, Cs),
    swipl_program(T, CName, [facts([])], R),
    (   R = open(_, Os) -> findall(W-Ns, member(open(_, W, Ns), Os), Opens) ; Opens = R ).

%% ---- the target's tiers (2.43.0) ---------------------------------------------------
%%
%% Cocolog's tier 1 (compiled in, or read at start-up) and tier 2 (loaded
%% by a first call of a name the autoload table lists, or by use_module/1),
%% read from a commit by tiers.pl with the target's own scanners: where a
%% name lives, where a change puts a predicate, and the binary's `no' of a
%% library kind's callees sorted by them.

tiers :-
    section('the target''s tiers: tier 1 compiled in or read at start, tier 2 loaded by a first call or by use_module/1, read from a commit by the target''s own scanners'),
    tiers_dispatch,
    (   repo_checkout(C), have_swipl,
        (   getenv('NOTDONE_BEFORE', B0), B0 \== '' -> B = B0 ; B = '../cocolog' ),
        absolute_file_name(B, BA), atom_concat(BA, '/cocolog', BExe),
        notdone_version(BExe, '3.82.1')
    ->  tiers_read(C, b323c42, BExe, Ts),
        tiers_checks(C, BExe, Ts)
    ;   format("  SKIP the tiers: they want REPO_CHECKOUT, swipl 9.0.4 and a 3.82.1 build (NOTDONE_BEFORE, ../cocolog)~n", [])
    ).

%% (2.54.0) the names of a dispatcher written by hand: each strcmp under
%% the arity it stands in, in the registered function's body alone
tiers_dispatch :-
    atomic_list_concat([
        '  (func other ((coco_engine * e)) (out int) (if (== 0 (strcmp op "add")) (return 1)))',
        '  (func xd ((coco_engine * e) (const char * name) (uint32_t arity) (size_t g) (int * found)) (out int)',
        '    (cond ((== arity 2) (cond ((== 0 (strcmp name "x_b")) (return 1)) ((== 0 (strcmp name "x_a")) (return 1))))',
        '          ((== arity 3) (if (== 0 (strcmp name "x_c")) (return 1)))))',
        '  (func after () (out int) (if (== 0 (strcmp name "y")) (return 0)))'], '\n', T),
    ( tr_dispatch_names(T, xd, Ks) -> true ; Ks = none ),
    check('(2.54.0) a dispatcher written by hand: each name under the arity it stands in, another function''s none', Ks, [x_a/2, x_b/2, x_c/3]).

tiers_checks(C, BExe, Ts) :-
    findall(N, member(lib(N, 1, compiled, _, _), Ts), Comp),
    findall(N, member(lib(N, 1, preloaded, _, _), Ts), Pre),
    findall(N, member(lib(N, 2, autoload, _, _), Ts), Auto),
    findall(N, member(lib(N, 2, use_module, _, _), Ts), Use), length(Use, NU),
    check('the tiers of master: the compiled modules, the libraries read at start, the autoloaded, and how many a program loads',
          Comp-Pre-Auto-NU,
          [apply, builtins, dcg, files, library, lists, solve, 'zigurat-mod']
          -[aggregate, assoc, async, dcg_basics, dcg_high_order, ordsets, pairs, print_message, ugraphs, yall]
          -[signal, sort, stream, thread]-39),
    findall(N-Ks, ( member(lib(N, 2, use_module, _, Ks0), Ts), memberchk(N, [bigint, tensorflow]), length(Ks0, NK), ( memberchk(bigint_mod_pow/4, Ks0) -> Ks = NK-mod_pow ; Ks = NK-Ks0 ) ), HMs),
    check('(2.54.0) a module whose dispatcher is written by hand: its names read from the dispatcher it registers',
          HMs, [bigint-(17-mod_pow), tensorflow-(2-[tensorflow_seed/1, tensorflow_version/1])]),
    findall(P-W, ( member(P, [memberchk/2, findall/3, list_to_assoc/2, go/1, print_message/2, open/3, predsort/3, thread_create/2, re_match/2, http_form_decode/2, foo_bar/1]),
                   ( tiers_where(Ts, P, W) -> true ; W = none ) ), PWs),
    check('where a name lives: compiled, read at start, autoloaded, in a library to load, or nowhere',
          PWs,
          [memberchk/2-where(lists, 1, compiled), findall/3-where(builtins, 1, compiled),
           list_to_assoc/2-where(assoc, 1, preloaded), go/1-where(async, 1, preloaded),
           print_message/2-where(print_message, 1, preloaded), open/3-where(stream, 2, autoload),
           predsort/3-where(sort, 2, autoload), thread_create/2-where(thread, 2, autoload),
           re_match/2-where(text, 2, use_module), http_form_decode/2-where(http, 2, use_module), foo_bar/1-none]),
    findall(P-Pl, ( member(P, [char_conversion/2, normalize_space/2, option/2, thread_create/3, predsort/3, list_to_ord_set/2]),
                    tiers_swipl_module(P, M), tiers_place(Ts, P, M, Pl) ), PPs),
    check('where a change puts a predicate: the builtins for swipl''s system predicates, beside a sibling, swipl''s library carried, or there already',
          PPs,
          [char_conversion/2-builtins, normalize_space/2-builtins, option/2-carry(option),
           thread_create/3-beside(thread, 2, autoload), predsort/3-there(sort, 2, autoload),
           list_to_ord_set/2-there(ordsets, 1, preloaded)]),
    tiers_sort(Ts, [list_to_assoc/2, go/1, predsort/3, open/3, re_match/2, http_form_decode/2, is_dict/1], M1, R1, I1),
    findall(P, member(P-_, R1), RPs),
    check('the binary''s no sorted: what tier 1 or a first call reaches no question, what a library to load defines said, the rest asked',
          M1-RPs-I1,
          [is_dict/1]-[list_to_assoc/2, go/1, predsort/3, open/3]-[re_match/2-where(text, 2, use_module), http_form_decode/2-where(http, 2, use_module)]),
    tiers_carry_clash(C, BExe).

%% the library kind's place: swipl's library(ordsets) is no carry, Cocolog
%% reads its own at start-up
tiers_carry_clash(C, BExe) :-
    scratch(Dir), atom_concat(Dir, '/w', W),
    format(atom(Add), 'cd ''~w'' && git worktree add -q --detach ''~w'' b323c42 && ln -s ''~w'' ''~w/cocolog''', [C, W, BExe, W]),
    proc_run(Add, 120000, _, 0),
    lk_test_src(ordsets, Src),
    catch(( library_kind:lk_place_check(W, ordsets, Src), R = none ), error(lk_place(N, Cl), _), ( length(Cl, K), R = N-K )),
    lk_test_src(option, Src2),
    catch(( library_kind:lk_place_check(W, option, Src2), R2 = ok ), error(E2, _), R2 = E2),
    check('the library kind''s place: library(ordsets) refused, its 20 exports there already; library(option) a carry',
          R-R2, (ordsets-20)-ok),
    %% a callee a tier 2 module defines: the module autoloaded
    lk_autoload_modules(W, [text], AParts),
    atom_concat(W, '/lib/autoload.cicili', AF), read_file_to_codes(AF, ACs), atom_codes(AT, ACs),
    atom_concat(W, '/tools/autoload/tables.pl', TF), read_file_to_codes(TF, TCs), atom_codes(TT, TCs),
    (   sub_atom(AT, _, _, _, '("re_match" 2 "text")'), sub_atom(TT, _, _, _, 'text') -> AR = autoloaded ; AR = no ),
    %% the loop's two uses: a library's callees the binary lacks, and a
    %% system kind's places
    loop:loop_library_missing(W, BExe, [list_to_assoc/2, go/1, predsort/3, re_match/2, http_form_decode/2, is_dict/1], LM, LMods, LOpen),
    loop:loop_system_misplaced(W, [char_conversion/2-pl_char_conversion, thread_create/3-pl_thread_create], LMis),
    check('the loop sorts a library''s callees by the tiers: one asked, a module to autoload, a library of Prolog said; a system kind''s predicate whose place is beside a sibling refused',
          LM-LMods-LOpen-LMis,
          [is_dict/1]-[text]-[in_library(http_form_decode/2, http)]-[place(thread_create/3, beside(thread, 2, autoload))]),
    format(atom(Rm), 'cd ''~w'' && git worktree remove --force ''~w''', [C, W]), proc_run(Rm, 120000, _, _),
    check('a callee a tier 2 module defines: the module in the autoload generator''s list, its names in the table made again',
          AParts-AR, [part(at_modules, 'tools/autoload/tables.pl', 1), part(table, 'lib/autoload.cicili', 1)]-autoloaded).

%% ---- the system kind (2.42.0, GA3) -------------------------------------------------
%%
%% swipl's char_conversion/2 and current_char_conversion/2, two foreign
%% predicates over one table of 257 characters, made ONE program of the
%% IR from swipl's C and the API facts alone (swipl_ir:swipl_system/4):
%% the table from c_globals/3, its first entries what swipl's setup
%% function leaves, run by the reference; the nondeterministic predicate's
%% first call and redo; the rewound condition a predicate of its own. The
%% kind writes it into the builtins module (system_kind.pl). The build of
%% the change and its goals are proved by hand (STATUS.md, 2.42.0).

system_kind :-
    section('the system kind: foreign predicates of one state made one program from swipl''s C, its first entries run by the reference'),
    read_file_to_codes('coding/repo/fixtures/swipl_char_conversion.c', Cs), atom_codes(T, Cs),
    c_globals(T, [], Gs),
    check('the file''s state read: an array, and a pointer into it at an offset', Gs,
          [global(char_table, int, array(257)), global(char_conversion_table, int, alias(char_table, 1))]),
    Spec = system([char_conversion/2-pl_char_conversion, current_char_conversion/2-pl_current_char_conversion],
                  'coding/repo/fixtures/swipl_char_conversion.c', 'coding/repo/fixtures/swipl_setup.c'),
    string_char_writers,
    sk_program(Spec, R),
    (   R = program(P, Es, Ls, Gaps)
    ->  system_kind_program(P, Es, Ls, Gaps),
        system_kind_reference(P),
        (   repo_checkout(C) -> system_kind_write(C, Spec, R), system_kind_loop(C), system_kind_ask(C)
        ;   format("  SKIP the kind's writers and loop: no checkout~n", [])
        )
    ;   check('the two predicates made one program', R, program)
    ).

%% (2.53.0) string_char/1 of the IR, the code of a string of one character
%% (PL_get_text's CVT_STRING): the reference, and the Cocolog and Cicili
%% writers' helpers
string_char_writers :-
    P = program(sc, [function(sc, [param(t, term), param(c, term)], pred,
                     [ assign(k, string_char(var(t))),
                       if(unify(var(c), t_int(var(k))), [succeed], [fail]) ])]),
    program_check(P, Es),
    atom_string(a, Sa), atom_string(ab, Sab),
    program_call(P, sc, [Sa, X1], [], O1),
    program_call(P, sc, [Sab, X2], [], O2),
    program_call(P, sc, [a, X3], [], O3),
    program_cocolog_clauses(P, [prefix('$t_'), entries([entry(sc, 2, sc)])], Ls),
    ( memberchk('\'$t_string_char\'(A, B):-string(A), string_length(A, 1)->string_code(1, A, B);B= -1.', Ls) -> W1 = clause ; W1 = Ls ),
    program_cicili(P, [prefix(t)], C),
    ( sub_atom(C, _, _, _, '(func t_string_char ((coco_engine * e) (size_t t)) (out i64)'), sub_atom(C, _, _, _, '(set k (t_string_char e t))') -> W2 = helper ; W2 = C ),
    check('string_char/1: a string of one character its code, a longer one and an atom -1; the Cocolog writer''s clause and the Cicili writer''s helper',
          Es-[O1-X1, O2-X2, O3-X3]-W1-W2, []-[succeeded-97, succeeded-(-1), succeeded-(-1)]-clause-helper).

system_kind_program(P, Es, Ls, Gaps) :-
    program_check(P, Errs), P = program(_, Defs),
    ( memberchk(table(char_table, int, int, Init), Defs) -> true ; Init = [] ), length(Init, NI),
    ( Init = [F0|_], last(Init, FL) -> true ; F0 = none, FL = none ),
    findall(F, member(function(F, _, _, _), Defs), Fns),
    length(Ls, NL),
    check('the nondeterministic predicate''s Prolog: its first call, then each context tried on a copy of the arguments',
          Ls,
          ['current_char_conversion(A1, A2) :- \'$current_char_conversion_first\'(A1, A2, C), \'$current_char_conversion_redo\'(C, A1, A2).',
           '\'$current_char_conversion_redo\'(det, _, _) :- !.',
           '\'$current_char_conversion_redo\'(C0, A1, A2) :- copy_term(f(A1, A2), f(B1, B2)), \'$current_char_conversion_next\'(C0, B1, B2, C), ( f(A1, A2) = f(B1, B2) ; C \\== det, \'$current_char_conversion_redo\'(C, A1, A2) ).']),
    check('one program: the table''s 257 first entries swipl''s setup makes, the two API helpers, the predicates, the rewound condition; three rows and three clauses',
          Errs-NI-F0-FL-Fns-Es-NL-Gaps,
          []-257-(0 - -1)-(256-255)
          -[pl_unify_char, pl_get_char, char_conversion, current_char_conversion_first, current_char_conversion_next, current_char_conversion_next_try1]
          -[entry(char_conversion, 2, char_conversion), entry('$current_char_conversion_first', 3, current_char_conversion_first),
            entry('$current_char_conversion_next', 4, current_char_conversion_next)]
          -3-[]).

system_kind_reference(P) :-
    program_call(P, char_conversion, [a, b], [tables_out(T1)], O1),
    program_call(P, current_char_conversion_first, [a, X2, C2], [tables(T1)], O2),
    program_call(P, current_char_conversion_first, [_, _, C3], [tables(T1)], O3),
    program_call(P, current_char_conversion_next, [97, U4, b, C4], [tables(T1)], O4),
    program_call(P, char_conversion, [ab, c], [], O5),
    program_call(P, char_conversion, [_, c], [], O6),
    program_call(P, current_char_conversion_first, [ab, _, _], [], O7),
    program_call(P, char_conversion, [a, 1], [tables_out(T8)], O8),
    program_call(P, current_char_conversion_first, [a, X9, _], [tables(T8)], O9),
    char_code(One, 1),
    check('the reference answers as swipl: the write read back, the first call''s one answer, the walk from a context, swipl''s errors, a code taken for its character',
          [O1, O2-X2-C2, O3-C3, O4-U4-C4, O5, O6, O7, O8, O9-X9],
          [succeeded, succeeded-b-det, succeeded-0, succeeded-a-98, raised_error(type_error(character, ab)),
           raised_error(instantiation_error), raised_error(type_error(character, ab)), succeeded, succeeded-One]),
    atom_string(a, Sa), atom_string(ab, Sab),
    program_call(P, char_conversion, [Sa, c], [tables_out(T10)], O10),
    program_call(P, current_char_conversion_first, [a, X11, _], [tables(T10)], O11),
    program_call(P, char_conversion, [Sab, c], [], O12),
    check('(2.53.0) a string of one character is a character, as swipl''s PL_get_char() reads it (CVT_STRING); a longer one is not',
          [O10, O11-X11, O12], [succeeded, succeeded-c, raised_error(type_error(character, Sab))]).

%% the writers on master's three files, twice: the second puts its parts in
%% the first's place
system_kind_write(C, Spec, R) :-
    scratch(Dir),
    atom_concat(Dir, '/lib', DL), atom_concat(Dir, '/library', DY), atom_concat(DY, '/flow', DF),
    make_directory(DL), make_directory(DY), make_directory(DF),
    forall(member(F, ['lib/builtins.cicili', 'lib/builtins-db.cicili', 'library/flow/modes.pl', 'lib/solve.cicili']),
           ( format(atom(Sh), 'cd ''~w'' && git show b323c42:~w > ''~w/~w''', [C, F, Dir, F]), proc_run(Sh, 60000, _, 0) )),
    sk_write(Spec, R, Dir, Parts),
    atom_concat(Dir, '/lib/solve.cicili', SolveF), read_file_to_codes(SolveF, SoCs), atom_codes(So1, SoCs),
    findall(F-K, member(part(K, F, _), Parts), FKs),
    findall(Tx, ( member(F, ['lib/builtins.cicili', 'lib/builtins-db.cicili', 'library/flow/modes.pl']),
                  atomic_list_concat([Dir, '/', F], FF), read_file_to_codes(FF, Cs), atom_codes(Tx, Cs) ), [B1, D1, M1]),
    sk_write(Spec, R, Dir, _),
    findall(Tx, ( member(F, ['lib/builtins.cicili', 'lib/builtins-db.cicili', 'library/flow/modes.pl']),
                  atomic_list_concat([Dir, '/', F], FF), read_file_to_codes(FF, Cs), atom_codes(Tx, Cs) ), [B2, D2, M2]),
    read_file_to_codes(SolveF, SoCs2), atom_codes(So2, SoCs2),
    (   [B1, D1, M1, So1] == [B2, D2, M2, So2] -> Again = same ; Again = other ),
    (   sub_atom(So1, E1, _, _, '("char_code" 2) ("char_type" 2) ("code_type" 2)\n    ("char_conversion" 2)\n'),
        sub_atom(So1, E2, _, _, '("$current_char_conversion_first" 3 :MAP "system" "current_char_conversion" 2)'),
        sub_atom(So1, E3, _, _, '("$current_char_conversion_next" 4 :MAP "system" "current_char_conversion" 2)'),
        sub_atom(So1, EE, _, _, '(DEFMACRO coco-emit-ectx-row'), E1 < EE, E2 < EE, E3 < EE
    ->  Ectx = in_place ; Ectx = So1 ),
    check('(2.53.0) each entry''s row of *error-contexts*, after the rows that share its first word or before the table''s last line, a first call and a redo mapped to their predicate; written once', Ectx, in_place),
    (   kind_ectx_insert_row(So1, zz_new, '("zz_new" 1)', TZ),
        sub_atom(TZ, PZ, LZ, _, '\n    ("zz_new" 1)\n'), PZ1 is PZ + LZ,
        sub_atom(TZ, PZ1, _, 0, AfterZ), sub_atom(AfterZ, NZ, _, _, '\n'), !, sub_atom(AfterZ, 0, NZ, _, NextZ),
        sub_atom(NextZ, _, 3, 0, ')))')
    ->  Fall = before_last ; Fall = none ),
    check('(2.53.0) a row no row shares a first word with goes before the table''s last line of rows', Fall, before_last),
    (   sub_atom(B1, R1, _, _, '("$current_char_conversion_next" 4 '), sub_atom(B1, H1, _, _, '("halt"                    1 coco_b_halt1)))'), R1 < H1,
        sub_atom(B1, L1, _, _, '"current_char_conversion(A1, A2) :- '), sub_atom(B1, M0, _, _, ';; current_module/1 (3.78.0)'), L1 < M0,
        sub_atom(D1, P1, _, _, '(func coco_rs_char_conversion_entry_char_conversion '), sub_atom(D1, Q1, _, _, '(coco-emit-module-dispatch coco_b_dispatch'), P1 < Q1,
        sub_atom(M1, S1, _, _, 'flow_mode(char_conversion, 2, [''+'', ''+''], det).'), sub_atom(M1, Z1, _, _, 'flow_mode(zigurat_alive, 2,'), Z1 < S1,
        sub_atom(D1, _, _, _, '(static) (var i64 coco_rs_char_conversion_char_table_k [513])'),
        sub_atom(D1, _, _, _, '_string_char ((coco_engine * e) (size_t t)) (out i64)')
    ->  Placed = in_place ; Placed = elsewhere ),
    check('the writers: the program before the dispatcher (the table''s room its 257 first entries and 256 more), the rows before the table''s last, the clauses in the Prolog half, the mode table''s line; a second write in the first''s place',
          FKs-Placed-Again,
          ['lib/builtins-db.cicili'-program, 'lib/builtins.cicili'-rows, 'lib/builtins.cicili'-clauses, 'library/flow/modes.pl'-modes,
           'lib/solve.cicili'-error_context(char_conversion/2), 'lib/solve.cicili'-error_context(current_char_conversion/2),
           'lib/solve.cicili'-error_context(current_char_conversion/2)]-in_place-same).

%% the loop's stub run to its first patch, on master: the whole change the
%% reasoning's, no model asked
system_kind_loop(C) :-
    (   getenv('NOTDONE_BEFORE', B0), B0 \== '' -> B = B0 ; B = '../cocolog' ),
    absolute_file_name(B, BA), atom_concat(BA, '/cocolog', BExe),
    (   c_facts_store,
        notdone_version(BExe, '3.82.1'),
        (   getenv('CICILI', Ci0), Ci0 \== '' -> Ci = Ci0 ; Ci = '/home/user/cicili' )
    ->  scratch(Dir),
        os_pid(Pid), format(atom(Task), 'sys~w', [Pid]),
        atom_concat(Dir, '/work', Work), atom_concat(Dir, '/keep', Keep),
        format(atom(Prog), '~w/l.pl', [Dir]),
        absolute_file_name('coding/repo/fixtures/char_conversion.md', Props),
        absolute_file_name('coding/repo/fixtures/swipl_char_conversion.c', Src),
        absolute_file_name('coding/repo/fixtures/swipl_setup.c', Setup),
        format(atom(Text),
               ':- use_module(library(reasoning/coding/repo/loop)).~nmain :- loop_start(~q, [checkout(~q), base(b323c42), spec_commit(b323c42), item(\'char_conversion/2\'), proposals([~q-alone]), work(~q), keep(~q), rounds(2), calls(2), base_build(modules([])), binary(~q), cases([]), costs(no), commit(none), cicili(~q), knowledge(facts), stop_after(patched(1)), kind(system([char_conversion/2-pl_char_conversion, current_char_conversion/2-pl_current_char_conversion], ~q, ~q))]), loop_rows(~q, Rows), findall(St, member(_-St-_, Rows), Steps), findall(D, member(_-patched(1)-D, Rows), Ds), format("~~q.~~n", [result(Steps, Ds)]).~n',
               [Task, C, Props, Work, Keep, BExe, Ci, Src, Setup, Task]),
        atom_codes(Text, TCs), write_file_from_codes(Prog, TCs),
        current_prolog_flag(executable, Exe),
        format(atom(Cmd), 'cd ''~w'' && ''~w'' --embed ''~w/store'' -s ''~w'' 2>''~w/err.txt''', [Dir, Exe, Dir, Prog, Dir]),
        proc_run(Cmd, 1800000, O, E),
        atom_codes(A, O),
        (   catch(term_to_atom(result(Steps, Ds), A), _, fail) -> true ; Steps = A, Ds = [] ),
        (   Ds = [patch(_, Wr, Fl, _, model(Calls, _, _))] -> true ; Wr = none, Fl = none, Calls = none ),
        ( integer(Wr), Wr > 250 -> Big = true ; Big = Wr ),
        check('the loop to its first patch: the whole change written by the reasoning (its lines past 250), nothing open, no model asked',
              E-Steps-Fl-Calls-Big,
              0-[chosen, worktree, based, specified, charter, planned, written, wbs, plans, patched(1)]-[]-0-true),
        format(atom(Df), 'cd ''~w'' && git diff --name-only b323c42 loop/~w/1 | sort | tr ''\n'' '' ''', [C, Task]),
        proc_run(Df, 60000, DO, _), atom_codes(DA, DO),
        atomic_list_concat(Fs0, ' ', DA), exclude(==(''), Fs0, Files),
        check('the change: the program, the rows and the clauses in the builtins, the error-context rows (2.53.0), the mode table''s line, the test file',
              Files, ['lib/builtins-db.cicili', 'lib/builtins.cicili', 'lib/solve.cicili', 'library/flow/modes.pl', 'test/files/char_conversion_2.pl']),
        format(atom(Clean), 'cd ''~w'' && git worktree remove --force ''~w/work'' 2>/dev/null; git branch --list ''loop/~w/*'' --format=''%(refname:short)'' | xargs -r git branch -D >/dev/null 2>&1; rm -rf ''~w''', [C, Dir, Task, Dir]),
        proc_run(Clean, 120000, _, _)
    ;   format("  SKIP the kind's loop: it wants a 3.82.1 build (NOTDONE_BEFORE, ../cocolog), Cicili and an embedded store~n", [])
    ).

%% (2.53.0) the system kind asks the knowledge base for the parts the API
%% facts leave open: a variant of the fixture whose pl_char_conversion()
%% reads swipl's GD->cleaning (coding/repo/fixtures/
%% swipl_char_conversion_open.c), a stub for the model that answers the
%% two keys; the loop to its first patch writes the whole change
system_kind_ask(C) :-
    S0 = system([char_conversion/2-pl_char_conversion, current_char_conversion/2-pl_current_char_conversion],
                'coding/repo/fixtures/swipl_char_conversion_open.c', 'coding/repo/fixtures/swipl_setup.c'),
    sk_program(S0, R0),
    ( R0 = open(M0, _) -> true ; M0 = none ),
    sk_program(S0, [fact('GD->cleaning', value(int(0))), fact('CLN_NORMAL', value(int(0)))], R1),
    ( R1 = program(_, _, _, _) -> W1 = program ; W1 = R1 ),
    knowledge_prompt(ask(char_conversion/2, pl_char_conversion, ['GD->cleaning'-[]], 'int x;', builtins, [], ''), _, U2),
    (   sub_atom(U2, _, _, _, 'in lib/builtins-db.cicili (the builtins module, compiled into the binary), from swipl''s own C function pl_char_conversion()'),
        \+ sub_atom(U2, _, _, _, 'Cocolog''s module builtins')
    ->  W2 = said ; W2 = U2 ),
    check('the parts the API facts leave open are the keys; the knowledge base''s facts close them; the question names the builtins module',
          M0-W1-W2, ['CLN_NORMAL', 'GD->cleaning']-program-said),
    (   getenv('NOTDONE_BEFORE', B0), B0 \== '' -> B = B0 ; B = '../cocolog' ),
    absolute_file_name(B, BA), atom_concat(BA, '/cocolog', BExe),
    (   c_facts_store,
        notdone_version(BExe, '3.82.1'),
        (   getenv('CICILI', Ci0), Ci0 \== '' -> Ci = Ci0 ; Ci = '/home/user/cicili' )
    ->  scratch(Dir),
        os_pid(Pid), format(atom(Task), 'ska~w', [Pid]),
        atom_concat(Dir, '/work', Work), atom_concat(Dir, '/keep', Keep),
        format(atom(Prog), '~w/l.pl', [Dir]),
        format(atom(StubF), '~w/stub.txt', [Dir]),
        atom_codes('fact(\'GD->cleaning\', value(int(0))).\nfact(\'CLN_NORMAL\', value(int(0))).\n', StCs),
        write_file_from_codes(StubF, StCs),
        absolute_file_name('coding/repo/fixtures/char_conversion.md', Props),
        absolute_file_name('coding/repo/fixtures/swipl_char_conversion_open.c', Src),
        absolute_file_name('coding/repo/fixtures/swipl_setup.c', Setup),
        format(atom(Text),
               ':- use_module(library(reasoning/coding/repo/loop)).~n:- dynamic(reason_live_stub/3).~nmain :- read_file_to_codes(~q, Cs), atom_codes(S, Cs), assertz(reason_live_stub(pl_char_conversion, loop_facts, S)), loop_start(~q, [checkout(~q), base(b323c42), spec_commit(b323c42), item(\'char_conversion/2\'), proposals([~q-alone]), work(~q), keep(~q), rounds(2), calls(2), base_build(modules([])), binary(~q), cases([]), costs(no), commit(none), cicili(~q), knowledge(facts), stop_after(patched(1)), kind(system([char_conversion/2-pl_char_conversion, current_char_conversion/2-pl_current_char_conversion], ~q, ~q))]), loop_rows(~q, Rows), findall(St, member(_-St-_, Rows), Steps), findall(D, member(_-patched(1)-D, Rows), Ds), format("~~q.~~n", [result(Steps, Ds)]).~n',
               [StubF, Task, C, Props, Work, Keep, BExe, Ci, Src, Setup, Task]),
        atom_codes(Text, TCs), write_file_from_codes(Prog, TCs),
        current_prolog_flag(executable, Exe),
        format(atom(Cmd), 'cd ''~w'' && ''~w'' --embed ''~w/store'' -s ''~w'' 2>''~w/err.txt''', [Dir, Exe, Dir, Prog, Dir]),
        proc_run(Cmd, 1800000, O, E),
        atom_codes(A, O),
        (   catch(term_to_atom(result(Steps, Ds), A), _, fail) -> true ; Steps = A, Ds = [] ),
        (   Ds = [patch(FF, Wr, Fl, _, model(Calls, _, _))] -> true ; FF = none, Wr = none, Fl = none, Calls = none ),
        ( integer(Wr), Wr > 250 -> Big = true ; Big = Wr ),
        ( catch(loop_read_kept(FF, Fs), _, fail) -> length(Fs, NF) ; NF = none ),
        check('the loop to its first patch: one question of the two open keys, its facts kept, the whole change written by the reasoning, nothing open',
              E-Steps-Fl-Calls-NF-Big,
              0-[chosen, worktree, based, specified, charter, planned, written, wbs, plans, patched(1)]-[]-1-2-true),
        format(atom(Clean), 'cd ''~w'' && git worktree remove --force ''~w/work'' 2>/dev/null; git branch --list ''loop/~w/*'' --format=''%(refname:short)'' | xargs -r git branch -D >/dev/null 2>&1; rm -rf ''~w''', [C, Dir, Task, Dir]),
        proc_run(Clean, 120000, _, _)
    ;   format("  SKIP the kind's questions in the loop: it wants a 3.82.1 build (NOTDONE_BEFORE, ../cocolog), Cicili and an embedded store~n", [])
    ).

%% ---- the text kind (2.45.0, GA4) ---------------------------------------------------
%%
%% swipl's normalize_space/2 (pl-ctype.c) made one program from swipl's C:
%% the text a term is (PL_get_text), read a character at a time; the
%% output to the sink its first argument names (setupOutputRedirect: an
%% atom, a string, codes, chars, codes with a tail); the C's own static
%% functions translated where they are reached. The Cicili writer writes
%% no string yet, so the system kind writes the program by the Cocolog
%% writer as clauses of the builtins' Prolog half.

%% ---- (2.86.0) the Cicili writer's strings, built --------------------------------
%%
%% coding/repo/fixtures/cicili_strings.pl's program makes and reads strings
%% with each construct the Cicili writer writes as string views. Written
%% as Cicili, built by Cicili and clang as a module of the Cocolog that
%% runs this suite (its lib/sdk.cicili, its tools/cc), and run by another
%% process: each goal answers as the IR's reference (program_call/4); a
%% text of 2 000 000 characters, a char and a literal appended where the
%% last ended, then read whole by index, is made inside a minute and
%% 2 GB (its cost its length: at its square, 4e12 bytes copied or read,
%% it would not be); and the strings of a hundred calls are given back
%% as each call answers (a hundred texts of 1 000 000 characters: the
%% process grows less than 64 MB).
cicili_strings :-
    section('the Cicili writer''s strings (2.86.0): written as string views, built as a module of Cocolog''s, each goal as the IR''s reference; an append costs its length'),
    current_prolog_flag(executable, Exe0), absolute_file_name(Exe0, Exe), file_directory_name(Exe, Root),
    atom_concat(Root, '/lib/sdk.cicili', Sdk), atom_concat(Root, '/tools/cc/cc', CC),
    (   getenv('CICILI', Ci0), Ci0 \== '' -> Ci = Ci0 ; Ci = '/home/user/cicili' ),
    atom_concat(Ci, '/cicili.lisp', CiL),
    (   exists_file(Sdk), exists_file(CC), exists_file(CiL), shell('command -v sbcl >/dev/null 2>&1', 0)
    ->  catch(cicili_strings_run(Exe, Root, Sdk, CC, Ci), E, check('the program written as Cicili, built and run', raised(E), run))
    ;   format("  SKIP the build: it wants the Cocolog checkout this binary stands in, Cicili (CICILI) and sbcl~n", [])
    ).

cicili_strings_run(Exe, Root, Sdk, CC, Ci) :-
    absolute_file_name('coding/repo/fixtures/cicili_strings.pl', Fx),
    use_module(Fx),
    cicili_strings:cst_program(P), cicili_strings:cst_entries(Ens),
    findall(entry(CE, F), ( member(F-_, Ens), atom_concat(cst_e_, F, CE) ), EOs),
    %% (2.87.0) the target SDK's names, as the option kind passes them:
    %% the writer declares what the SDK does not (coco_m_unify_string)
    kind_sdk_decls(Root, Decls), findall(SF, member(SF-_, Decls), SNs),
    program_cicili(P, [prefix(cst_), sdk(SNs), sdk_decls(Decls)|EOs], Body),
    findall(R, ( member(F-A, Ens), atom_concat(cst_e_, F, CE), format(atom(R), '    ("~w" ~w ~w)', [F, A, CE]) ), Rows),
    atomic_list_concat(Rows, '\n', RowsT),
    scratch(Dir),
    format(atom(Mod),
';;; the string constructs of the IR, written by the reasoning''s Cicili writer
(DEFPARAMETER *cst-predicates* (QUOTE (
~w)))
(DEFPARAMETER *cst-prolog* "")
(generic impl-cst
  ()
~w
  (static) (coco-emit-module-dispatch cst_dispatch *cst-predicates*))
(source "cst.c"
  (make :std #t :compile #f)
  (include <string.h>)
  (include <stdlib.h>)
  (include <stdio.h>)
  (import "./sdk.cicili")
  (coco-sdk)
  (impl-cst)
  (coco-deflibrary "cst" cst_dispatch *cst-prolog*))
', [RowsT, Body]),
    atom_concat(Dir, '/cst.cicili', ModF), atom_codes(Mod, MCs), write_file_from_codes(ModF, MCs),
    format(atom(B1), 'ln -sfn ''~w'' ''~w/sdk.cicili'' && cd ''~w'' && PATH=''~w/tools/cc'':$PATH sbcl --script cicili.lisp --release ''~w'' > ''~w/cicili.log'' 2>&1',
           [Sdk, Dir, Ci, Root, ModF, Dir]),
    proc_run(B1, 900000, _, E1),
    format(atom(B2), 'cd ''~w'' && ''~w'' -shared -fPIC -O3 -Wall -Wextra -Wno-unused-parameter -Wno-parentheses-equality -Wno-dangling-else -o cst.so cst.c > cc.log 2>&1',
           [Dir, CC]),
    proc_run(B2, 300000, _, E2),
    atom_concat(Dir, '/cc.log', CcLog),
    ( exists_file(CcLog) -> read_file_to_codes(CcLog, CcCs), length(CcCs, NCc) ; NCc = none ),
    check('the program written as Cicili, built by Cicili and by clang under -Wall -Wextra with no word said', E1-E2-NCc, 0-0-0),
    format(atom(Drv),
':- use_module(library(reasoning/coding/ir/program)).
:- use_module(library(cst)).
:- use_module(~q).
mod(F, As, O) :- G =.. [F|As], catch(( G -> O = As ; O = failed ), E, kind(E, O)).
kind(error(evaluation_error(K), _), raised(K)) :- !.
kind(error(cocolog_error(M), _), raised(K)) :- !, atomic_list_concat([K0|_], '':'', M), atom_string(K, K0).
kind(E, raised(E)).
ref(P, F, As, O) :- program_call(P, F, As, O0), ( O0 == succeeded -> O = As ; O = O0 ).
go :- cst_program(P), findall(F-As, cst_goal(F, As), Gs), length(Gs, N),
    findall(F-As-R-M, ( member(F-As0, Gs), copy_term(As0, As1), copy_term(As0, As2),
                        ref(P, F, As1, R), mod(F, As2, M), \\+ R =@= M ), Ds),
    length(Ds, ND), ( Ds = [D1|_] -> true ; D1 = none ),
    writeq(goals(N, ND, D1)), nl.
big :- p_append(1000000, R), writeq(R), nl.
rss(B) :- open(''/proc/self/statm'', read, S), read_line_to_string(S, L), close(S), atom_string(A, L), atomic_list_concat([_, P|_], '' '', A), atom_number(P, N), B is N * 4096.
mem :- rss(R0), forall(between(1, 100, _), p_append(500000, _)), rss(R1), D is (R1 - R0) // 1048576, writeq(grew(D)), nl.
', [Fx]),
    atom_concat(Dir, '/run.pl', RunF), atom_codes(Drv, DCs), write_file_from_codes(RunF, DCs),
    (   getenv('COCOLOG_LIBRARY', L0), L0 \== '' -> format(atom(Lib), '~w:~w', [Dir, L0]) ; Lib = Dir ),
    format(atom(C1), 'cd ''~w'' && COCOLOG_LIBRARY=''~w'' ''~w'' run run.pl go 2>&1', [Dir, Lib, Exe]),
    proc_run(C1, 600000, O1, _), atom_codes(A1, O1),
    (   catch(term_to_atom(goals(N, ND, D1), A1), _, fail) -> G1 = N/ND-D1 ; G1 = A1 ),
    (   G1 = N1/0-none, N1 > 1600 -> GR = all_alike ; GR = G1 ),
    check('each goal of the program (each construct, its raises, code points past ASCII; more than 1 600) answers as the IR''s reference', GR, all_alike),
    format(atom(C2), 'cd ''~w'' && ulimit -v 2000000 && COCOLOG_LIBRARY=''~w'' ''~w'' run run.pl big 2>&1', [Dir, Lib, Exe]),
    proc_run(C2, 60000, O2, _), atom_codes(A2, O2),
    check('a text of 2 000 000 characters, a char and a literal appended where the last ended, then read whole by index, inside a minute and 2 GB', A2, 'a(2000000,1000000,45)\n'),
    (   exists_file('/proc/self/statm')
    ->  format(atom(C3), 'cd ''~w'' && ulimit -v 2000000 && COCOLOG_LIBRARY=''~w'' ''~w'' run run.pl mem 2>&1', [Dir, Lib, Exe]),
        proc_run(C3, 120000, O3, _), atom_codes(A3, O3),
        (   catch(term_to_atom(grew(G3), A3), _, fail), G3 < 64 -> M3 = given_back ; M3 = A3 ),
        check('the strings of a hundred calls, each 1 000 000 characters, given back as each call answers: the process grows less than 64 MB', M3, given_back)
    ;   true
    ).

%% ---- (2.91.0) a term written in C, through the target's writer ---------------------
%%
%% coding/repo/fixtures/cicili_written.pl's program writes terms as
%% swipl's PL_get_text() writes them under CVT_WRITE, CVT_WRITEQ and
%% CVT_WRITE_CANONICAL. Where the target's SDK has no writer of
%% write_term/2's options the Cicili writer refuses it, as through 2.90.0;
%% where it has one (Cocolog 3.90.0's coco_m_write_term_text: the branch
%% REPO_CHECKOUT names) the program is written as Cicili, built by Cicili
%% and clang as a module of that Cocolog, and run by it: each goal answers
%% as the IR's reference does in the same process.
cicili_written :-
    section('the Cicili writer''s written_text, quoted_text and canonical_text (2.91.0): C over the target''s write_term/2 for a module, refused where the target has none'),
    absolute_file_name('coding/repo/fixtures/cicili_written.pl', Fx),
    use_module(Fx),
    cicili_written:cwt_program(P),
    catch(( program_cicili(P, [prefix(cwt_), sdk([coco_m_type_error])], _), R1 = written ), error(E1, _), R1 = E1),
    catch(( program_cicili(P, [prefix(cwt_)], _), R2 = written ), error(E2, _), R2 = E2),
    catch(( program_cicili(P, [prefix(cwt_), write_term_text(true)], T3), R3 = written ), error(E3, _), R3 = E3),
    %% a program whose one string construct is a write is written with views too
    atom_string(a, SA),
    WF = function(wo, [param(x, term)], pred, [if(binary(eq, written_text(var(x)), string(SA)), [succeed], [fail])]),
    catch(( program_cicili(program(cwo, [WF]), [prefix(cwo_), write_term_text(true)], _), R4 = written ), error(E4, _), R4 = E4),
    (   R3 == written, sub_atom(T3, _, _, _, '(coco_m_write_term_text e t o (aof w))'),
        sub_atom(T3, _, _, _, '"[quoted(true),ignore_ops(true),numbervars(true)]"') -> W3 = called ; W3 = R3 ),
    check('a target with no writer of write_term/2''s options (its SDK names none, or nothing is said) refuses the program; one with it calls coco_m_write_term_text with the options of CVT_WRITE, CVT_WRITEQ and CVT_WRITE_CANONICAL, a program whose one string construct is a write among them',
          R1-R2-W3-R4, unsupported(written_text(var(x)))-unsupported(written_text(var(x)))-called-written),
    (   repo_checkout(C0), format(atom(GC), 'cd ''~w'' && git cat-file -e e352428^{commit}', [C0]), proc_run(GC, 30000, _, 0)
    ->  catch(cicili_written_kind(C0, P), EK, check('the system kind''s write', raised(EK), written))
    ;   format("  SKIP the system kind''s write: it wants a Cocolog checkout (REPO_CHECKOUT) that has e352428~n", [])
    ),
    (   repo_checkout(C), atom_concat(C, '/cocolog', CExe), exists_file(CExe),
        kind_sdk_decls(C, Decls), memberchk(coco_m_write_term_text-_, Decls),
        atom_concat(C, '/lib/sdk.cicili', Sdk), atom_concat(C, '/tools/cc/cc', CC),
        ( getenv('CICILI', Ci0), Ci0 \== '' -> Ci = Ci0 ; Ci = '/home/user/cicili' ),
        atom_concat(Ci, '/cicili.lisp', CiL), exists_file(CiL), shell('command -v sbcl >/dev/null 2>&1', 0)
    ->  catch(cicili_written_run(P, Decls, C, CExe, Sdk, CC, Ci, Fx), E, check('the program written as Cicili, built and run', raised(E), run))
    ;   format("  SKIP the build: it wants a Cocolog checkout (REPO_CHECKOUT) whose SDK has coco_m_write_term_text and its binary, Cicili (CICILI) and sbcl~n", [])
    ).

%% (2.91.0) the system kind writes a program that writes a term in C where
%% the target's lib/module.cicili has coco_m_write_term_text (the branch's
%% e352428), and as clauses of the builtins' Prolog half where it has none
%% (master's b323c42), as through 2.90.0
cicili_written_kind(C, P) :-
    Spec = system([cwt_w/2-w], none, none),
    R = program(P, [entry(cwt_w, 2, w)], [], []),
    findall(Rev-K, ( member(Rev, [e352428, b323c42]), cicili_written_kind_at(C, Rev, Spec, R, K) ), Ks),
    check('the system kind: a program that writes a term is C in the builtins where the target has write_term/2 for a module (3.90.0), clauses of the Prolog half where it has none',
          Ks, [e352428-c, b323c42-half]).

cicili_written_kind_at(C, Rev, Spec, R, K) :-
    scratch(Dir),
    atom_concat(Dir, '/lib', DL), atom_concat(Dir, '/library', DY), atom_concat(DY, '/flow', DF),
    make_directory(DL), make_directory(DY), make_directory(DF),
    Files = ['lib/builtins.cicili', 'lib/builtins-db.cicili', 'library/flow/modes.pl', 'lib/module.cicili'],
    forall(member(F, Files),
           ( format(atom(Sh), 'cd ''~w'' && git show ~w:~w > ''~w/~w''', [C, Rev, F, Dir, F]), proc_run(Sh, 60000, _, 0) )),
    sk_write(Spec, R, Dir, Parts),
    atom_concat(Dir, '/lib/builtins-db.cicili', DB), read_file_to_codes(DB, Cs), atom_codes(D, Cs),
    (   memberchk(part(program, 'lib/builtins-db.cicili', _), Parts),
        sub_atom(D, _, _, _, '(coco_m_write_term_text e t o (aof w))')
    ->  K = c
    ;   memberchk(part(clauses, 'lib/builtins.cicili', _), Parts), \+ memberchk(part(program, _, _), Parts)
    ->  K = half
    ;   K = Parts
    ).

cicili_written_run(P, Decls, C, CExe, Sdk, CC, Ci, Fx) :-
    cicili_written:cwt_entries(Ens),
    findall(entry(CE, F), ( member(F-_, Ens), atom_concat(cwt_e_, F, CE) ), EOs),
    findall(SF, member(SF-_, Decls), SNs),
    program_cicili(P, [prefix(cwt_), sdk(SNs), sdk_decls(Decls)|EOs], Body),
    findall(R, ( member(F-A, Ens), atom_concat(cwt_e_, F, CE), format(atom(R), '    ("~w" ~w ~w)', [F, A, CE]) ), Rows),
    atomic_list_concat(Rows, '\n', RowsT),
    scratch(Dir),
    format(atom(Mod),
';;; the writes of a term of the IR, written by the reasoning''s Cicili writer
(DEFPARAMETER *cwt-predicates* (QUOTE (
~w)))
(DEFPARAMETER *cwt-prolog* "")
(generic impl-cwt
  ()
~w
  (static) (coco-emit-module-dispatch cwt_dispatch *cwt-predicates*))
(source "cwt.c"
  (make :std #t :compile #f)
  (include <string.h>)
  (include <stdlib.h>)
  (include <stdio.h>)
  (import "./sdk.cicili")
  (coco-sdk)
  (impl-cwt)
  (coco-deflibrary "cwt" cwt_dispatch *cwt-prolog*))
', [RowsT, Body]),
    atom_concat(Dir, '/cwt.cicili', ModF), atom_codes(Mod, MCs), write_file_from_codes(ModF, MCs),
    format(atom(B1), 'ln -sfn ''~w'' ''~w/sdk.cicili'' && cd ''~w'' && PATH=''~w/tools/cc'':$PATH sbcl --script cicili.lisp --release ''~w'' > ''~w/cicili.log'' 2>&1',
           [Sdk, Dir, Ci, C, ModF, Dir]),
    proc_run(B1, 900000, _, E1),
    format(atom(B2), 'cd ''~w'' && ''~w'' -shared -fPIC -O3 -Wall -Wextra -Wno-unused-parameter -Wno-parentheses-equality -Wno-dangling-else -o cwt.so cwt.c > cc.log 2>&1',
           [Dir, CC]),
    proc_run(B2, 300000, _, E2),
    atom_concat(Dir, '/cc.log', CcLog),
    ( exists_file(CcLog) -> read_file_to_codes(CcLog, CcCs), length(CcCs, NCc) ; NCc = none ),
    check('the program written as Cicili, built by Cicili and by clang under -Wall -Wextra with no word said', E1-E2-NCc, 0-0-0),
    format(atom(Drv),
':- use_module(library(reasoning/coding/ir/program)).
:- use_module(library(cwt)).
:- use_module(~q).
mod(F, As, O) :- G =.. [F|As], catch(( G -> O = As ; O = failed ), E, O = raised(E)).
ref(P, F, As, O) :- catch(( program_call(P, F, As, O0), ( O0 == succeeded -> O = As ; O = O0 ) ), E, O = raised(E)).
go :- cwt_program(P), findall(F-As, cwt_goal(F, As), Gs), length(Gs, N),
    findall(F-As-R-M, ( member(F-As0, Gs), copy_term(As0, As1), copy_term(As0, As2),
                        ref(P, F, As1, R), mod(F, As2, M), \\+ R =@= M ), Ds),
    length(Ds, ND), ( Ds = [D1|_] -> true ; D1 = none ),
    writeq(goals(N, ND, D1)), nl.
', [Fx]),
    atom_concat(Dir, '/run.pl', RunF), atom_codes(Drv, DCs), write_file_from_codes(RunF, DCs),
    (   getenv('COCOLOG_LIBRARY', L0), L0 \== '' -> format(atom(Lib), '~w:~w/library:~w', [Dir, C, L0]) ; format(atom(Lib), '~w:~w/library', [Dir, C]) ),
    format(atom(C1), 'cd ''~w'' && COCOLOG_LIBRARY=''~w'' ''~w'' run run.pl go 2>&1', [Dir, Lib, CExe]),
    proc_run(C1, 600000, O1, _), atom_codes(A1, O1),
    (   catch(term_to_atom(goals(N, ND, D1), A1), _, fail) -> G1 = N/ND-D1 ; G1 = A1 ),
    (   G1 = N1/0-none, N1 > 200 -> GR = all_alike ; GR = G1 ),
    check('each goal of the program (the three writes of more than forty terms, by six functions, a length, an append where the text ends) answers as the IR''s reference in the target''s own process', GR, all_alike).

text_kind :-
    section('the text kind: normalize_space/2 made one program from swipl''s C, written in C in the builtins (2.86.0; as clauses of the Prolog half through 2.85.0)'),
    Spec = system([normalize_space/2-normalize_space], 'coding/repo/fixtures/swipl_normalize_space.c', none),
    (   catch(sk_program(Spec, R0), E0, R0 = raised(E0)) -> R = R0 ; R = failed ),
    (   R = program(P, Es, Ls, Gaps)
    ->  text_kind_program(P, Es, Ls, Gaps),
        text_kind_reference(P),
        catch(text_kind_clauses(P, Es), E1, check('the Cocolog writer', raised(E1), clauses)),
        catch(text_kind_entries, E3, check('the Cocolog writer of two entries', raised(E3), clauses)),
        (   repo_checkout(C)
        ->  catch(text_kind_write(C, Spec, R), E2, check('the writer', raised(E2), written)),
            text_kind_loop(C)
        ;   format("  SKIP the kind's writer and loop: no checkout~n", [])
        )
    ;   check('normalize_space/2 made one program', R, program)
    ).

text_kind_program(P, Es, Ls, Gaps) :-
    program_check(P, Errs), P = program(_, Defs),
    findall(F, member(function(F, _, _, _), Defs), Fns),
    findall(Rc-Fs, ( member(record(Rc, Fs0), Defs), findall(F, member(field(F, _, _), Fs0), Fs) ), Rcs),
    check('one program: the API helpers (the text, the separators, the sink), the predicate, the file''s own three functions; a box for each size_t * and the sink a record',
          Errs-Rcs-Fns-Es-Ls-Gaps,
          []-[box-[v], redir-[spec, text]]
          -[unicode_separator, redir_setup, redir_close, pl_get_text_atomic, normalize_space, write_normalize_space, skip_separators, copy_non_separators]
          -[entry(normalize_space, 2, normalize_space)]-[]-[]).

%% swipl's answers, with the context swipl's names left out (the
%% reference's raise has none)
text_kind_goal(atom(_), ' a\t\tb\n ').
text_kind_goal(codes(_), ' x\t y ').
text_kind_goal(chars(_), ab).
text_kind_goal(codes(_, _), ' a b').
text_kind_goal(atom(_), 123).
text_kind_goal(atom(_), '').
text_kind_goal(atom('a b'), ' a\t b ').
text_kind_goal(atom(xy), ' a b ').
text_kind_goal(atom(_), f(x)).
text_kind_goal(atom(_), _).
text_kind_goal(foo(_), abc).
text_kind_goal(_, abc).
text_kind_goal(atom(_), [97, 32, 32, 98]).
text_kind_goal(atom(_), 'a\u00A0\u3000b').
text_kind_goal(atom(_), 'a\u0085b').

text_kind_reference(P) :-
    findall(O-R, ( text_kind_goal(O, I), program_call(P, normalize_space, [O, I], [], R) ), ORs),
    findall(X, ( member(O-R, ORs), text_kind_shown(O-R, X) ), Xs),
    check('the reference answers as swipl: each sink, a number''s text, no text, a test, the errors, swipl''s white space (U+00A0, U+3000; not U+0085)',
          Xs,
          ['atom(\'a b\')-succeeded', 'codes([120,32,121])-succeeded', 'chars([a,b])-succeeded',
           'codes([97,32,98|_],_)-succeeded', 'atom(\'123\')-succeeded', 'atom(\'\')-succeeded',
           'atom(\'a b\')-succeeded', 'atom(xy)-failed',
           'atom(_)-raised_error(type_error(atomic,f(x)))', 'atom(_)-raised_error(instantiation_error)',
           'foo(_)-raised_error(type_error(output,foo(_)))', '_-raised_error(instantiation_error)',
           'atom(_)-raised_error(type_error(atomic,[97,32,32,98]))', 'atom(\'a b\')-succeeded',
           'atom(\'a\\x85\\b\')-succeeded']).

%% a term as text, each variable `_'
text_kind_shown(T, X) :-
    copy_term(T, T1), term_variables(T1, Vs), maplist(=('$VAR'('_')), Vs),
    format(atom(X), '~q', [T1]).

%% the Cocolog writer's clauses, run by a second process: swipl's answers,
%% the context swipl's names too, and no warning as they load
%% (2.56.0) a program of two entries written as clauses: each entry a
%% clause that names itself in a raise's context, as swipl's PL_error()
%% names the foreign predicate whose C runs, the one called too where its
%% C calls the other's function
text_kind_entries :-
    atom_string(type_error, TyS), atom_string(integer, InS),
    P = program(me, [function(e1, [param(t, term)], pred,
                              [ if(t_is(integer, var(t)), [succeed],
                                   [throw(t_compound(string(TyS), [t_atom(string(InS)), var(t)]))]) ]),
                     function(e2, [param(t, term)], pred, [ if(call(e1, [var(t)]), [succeed], [fail]) ])]),
    program_cocolog_clauses(P, [prefix('$m_'), entries([entry(p1, 1, e1), entry(p2, 1, e2)])], Lines),
    scratch(Dir),
    atom_concat(Dir, '/half.pl', Half), atom_concat(Dir, '/goals.pl', Goals),
    atomic_list_concat(Lines, '\n', HT), atom_concat(HT, '\n', HT1),
    atom_codes(HT1, HCs), write_file_from_codes(Half, HCs),
    format(atom(Drv), ':- consult(~q).~ngo :- forall(member(G, [p1(1), p1(a), p2(a)]), ( catch(( G -> R = succeeded ; R = failed ), error(F, context(C, _)), R = raised(F, C)), writeq(R), nl )).~n', [Half]),
    atom_codes(Drv, DCs), write_file_from_codes(Goals, DCs),
    current_prolog_flag(executable, Exe),
    format(atom(Cmd), '''~w'' run ''~w'' go 2>&1', [Exe, Goals]),
    proc_run(Cmd, 120000, Out, _),
    atom_codes(OA, Out), atomic_list_concat(OLs0, '\n', OA), exclude(==(''), OLs0, OLs),
    check('(2.56.0) two entries written as clauses: each names itself in a raise''s context, the one called too where it calls the other''s function',
          OLs, ['succeeded', 'raised(type_error(integer,a),system:p1/1)', 'raised(type_error(integer,a),system:p2/1)']).

text_kind_clauses(P, Es) :-
    %% a prefix of the test's own: Cocolog carries these clauses under the
    %% loop's names since 3.84.0, and a second clause of each would join them
    program_cocolog_clauses(P, [prefix('$repo_test_normalize_space_'), entries(Es)], Lines),
    length(Lines, NL),
    scratch(Dir),
    atom_concat(Dir, '/half.pl', Half), atom_concat(Dir, '/goals.pl', Goals),
    atomic_list_concat(Lines, '\n', HT), atom_concat(HT, '\n', HT1),
    atom_codes(HT1, HCs), write_file_from_codes(Half, HCs),
    findall(L, ( text_kind_goal(O, I), format(atom(L), 'g(~q, ~q).', [O, I]) ), GLs),
    atomic_list_concat(GLs, '\n', GT),
    format(atom(Drv), ':- consult(~q).~n~w~ngo :- forall(g(O, I), ( catch(( normalize_space(O, I) -> R = succeeded ; R = failed ), E, R = raised(E)), copy_term(O-R, T), numbervars(T, 0, _), writeq(T), nl )).~n', [Half, GT]),
    atom_codes(Drv, DCs), write_file_from_codes(Goals, DCs),
    current_prolog_flag(executable, Exe),
    format(atom(Cmd), '''~w'' run ''~w'' go 2>&1', [Exe, Goals]),
    proc_run(Cmd, 120000, Out, _),
    atom_codes(OA, Out), atomic_list_concat(OLs0, '\n', OA), exclude(==(''), OLs0, OLs),
    check('the Cocolog writer: the program as clauses of a Prolog half (a `$'' name each, the strings Cocolog''s), run by another process with no warning: swipl''s answers, and the context swipl''s errors name',
          NL-OLs,
          27-['atom(\'a b\')-succeeded', 'codes([120,32,121])-succeeded', 'chars([a,b])-succeeded',
              'codes([97,32,98|A],A)-succeeded', 'atom(\'123\')-succeeded', 'atom(\'\')-succeeded',
              'atom(\'a b\')-succeeded', 'atom(xy)-failed',
              'atom(A)-raised(error(type_error(atomic,f(x)),context(system:normalize_space/2,B)))',
              'atom(A)-raised(error(instantiation_error,context(system:normalize_space/2,B)))',
              'foo(A)-raised(error(type_error(output,foo(B)),context(system:normalize_space/2,C)))',
              'A-raised(error(instantiation_error,context(system:normalize_space/2,B)))',
              'atom(A)-raised(error(type_error(atomic,[97,32,32,98]),context(system:normalize_space/2,B)))',
              'atom(\'a b\')-succeeded', 'atom(\'a\\x85\\b\')-succeeded']).

%% the writer on master's builtins, twice (2.86.0: the program in C, as
%% the Cicili writer writes strings since then): the program before the
%% dispatcher, a string view's runtime its own; the row before the
%% table's last; the mode table's line; no clause in the Prolog half; a
%% second write in the first's place
text_kind_write(C, Spec, R) :-
    scratch(Dir),
    atom_concat(Dir, '/lib', DL), atom_concat(Dir, '/library', DY), atom_concat(DY, '/flow', DF),
    make_directory(DL), make_directory(DY), make_directory(DF),
    Files = ['lib/builtins.cicili', 'lib/builtins-db.cicili', 'library/flow/modes.pl'],
    forall(member(F, Files),
           ( format(atom(Sh), 'cd ''~w'' && git show b323c42:~w > ''~w/~w''', [C, F, Dir, F]), proc_run(Sh, 60000, _, 0) )),
    sk_write(Spec, R, Dir, Parts),
    findall(Tx, ( member(F, Files), atomic_list_concat([Dir, '/', F], FF), read_file_to_codes(FF, Cs), atom_codes(Tx, Cs) ), [B1, D1, M1]),
    sk_write(Spec, R, Dir, _),
    findall(Tx, ( member(F, Files), atomic_list_concat([Dir, '/', F], FF), read_file_to_codes(FF, Cs), atom_codes(Tx, Cs) ), [B2, D2, M2]),
    (   [B1, D1, M1] == [B2, D2, M2] -> Again = same ; Again = other ),
    findall(F-K, member(part(K, F, _), Parts), FKs),
    (   sub_atom(B1, R1, _, _, '("normalize_space" 2 coco_rs_normalize_space_entry_normalize_space)'),
        sub_atom(B1, H1, _, _, '("halt"                    1 coco_b_halt1)))'), R1 < H1,
        \+ sub_atom(B1, _, _, _, '"normalize_space(A1, A2):-'),
        sub_atom(D1, S1, _, _, '(struct coco_rs_normalize_space_s__str'),
        sub_atom(D1, P1, _, _, '(func coco_rs_normalize_space_entry_normalize_space '),
        sub_atom(D1, Q1, _, _, '(coco-emit-module-dispatch coco_b_dispatch'), S1 < P1, P1 < Q1,
        sub_atom(D1, _, _, _, '(coco_rs_normalize_space_s__release nb tu)'),
        sub_atom(M1, _, _, _, 'flow_mode(normalize_space, 2, [''?'', ''?''], semidet).')
    ->  Placed = in_place ; Placed = elsewhere ),
    check('the writer (2.86.0: in C, strings as views): the program before the dispatcher, the row before the table''s last, the mode table''s line, no clause in the Prolog half; a second write in the first''s place',
          FKs-Placed-Again,
          ['lib/builtins-db.cicili'-program, 'lib/builtins.cicili'-rows, 'library/flow/modes.pl'-modes]-in_place-same).

%% the loop's stub run to its first patch, on master: the whole change the
%% reasoning's, no model asked
text_kind_loop(C) :-
    (   getenv('NOTDONE_BEFORE', B0), B0 \== '' -> B = B0 ; B = '../cocolog' ),
    absolute_file_name(B, BA), atom_concat(BA, '/cocolog', BExe),
    (   c_facts_store,
        notdone_version(BExe, '3.82.1'),
        (   getenv('CICILI', Ci0), Ci0 \== '' -> Ci = Ci0 ; Ci = '/home/user/cicili' )
    ->  scratch(Dir),
        os_pid(Pid), format(atom(Task), 'txt~w', [Pid]),
        atom_concat(Dir, '/work', Work), atom_concat(Dir, '/keep', Keep),
        format(atom(Prog), '~w/l.pl', [Dir]),
        absolute_file_name('coding/repo/fixtures/normalize_space.md', Props),
        absolute_file_name('coding/repo/fixtures/swipl_normalize_space.c', Src),
        format(atom(Text),
               ':- use_module(library(reasoning/coding/repo/loop)).~nmain :- loop_start(~q, [checkout(~q), base(b323c42), spec_commit(b323c42), item(\'normalize_space/2\'), proposals([~q-batch]), work(~q), keep(~q), rounds(2), calls(2), base_build(modules([])), binary(~q), cases([]), costs(no), commit(none), cicili(~q), knowledge(facts), stop_after(patched(1)), kind(system([normalize_space/2-normalize_space], ~q, none))]), loop_rows(~q, Rows), findall(St, member(_-St-_, Rows), Steps), findall(D, member(_-patched(1)-D, Rows), Ds), format("~~q.~~n", [result(Steps, Ds)]).~n',
               [Task, C, Props, Work, Keep, BExe, Ci, Src, Task]),
        atom_codes(Text, TCs), write_file_from_codes(Prog, TCs),
        current_prolog_flag(executable, Exe),
        format(atom(Cmd), 'cd ''~w'' && ''~w'' --embed ''~w/store'' -s ''~w'' 2>''~w/err.txt''', [Dir, Exe, Dir, Prog, Dir]),
        proc_run(Cmd, 1800000, O, E),
        atom_codes(A, O),
        (   catch(term_to_atom(result(Steps, Ds), A), _, fail) -> true ; Steps = A, Ds = [] ),
        (   Ds = [patch(_, Wr, Fl, _, model(Calls, _, _))] -> true ; Wr = none, Fl = none, Calls = none ),
        ( integer(Wr), Wr > 250 -> Big = true ; Big = Wr ),
        check('the loop to its first patch: the whole change written by the reasoning (2.86.0: the program in C, its lines past 250), nothing open, no model asked',
              E-Steps-Fl-Calls-Big,
              0-[chosen, worktree, based, specified, charter, planned, written, wbs, plans, patched(1)]-[]-0-true),
        format(atom(Df), 'cd ''~w'' && git diff --name-only b323c42 loop/~w/1 | sort | tr ''\n'' '' ''', [C, Task]),
        proc_run(Df, 60000, DO, _), atom_codes(DA, DO),
        atomic_list_concat(Fs0, ' ', DA), exclude(==(''), Fs0, Files),
        check('the change (2.86.0): the program, the row in the builtins, the error-context row, the mode table''s line, the test file',
              Files, ['lib/builtins-db.cicili', 'lib/builtins.cicili', 'lib/solve.cicili', 'library/flow/modes.pl', 'test/files/normalize_space_2.pl']),
        format(atom(Clean), 'cd ''~w'' && git worktree remove --force ''~w/work'' 2>/dev/null; git branch --list ''loop/~w/*'' --format=''%(refname:short)'' | xargs -r git branch -D >/dev/null 2>&1; rm -rf ''~w''', [C, Dir, Task, Dir]),
        proc_run(Clean, 120000, _, _)
    ;   format("  SKIP the kind's loop: it wants a 3.82.1 build (NOTDONE_BEFORE, ../cocolog), Cicili and an embedded store~n", [])
    ).

%% ---- the library kind (2.41.0, GA2) ------------------------------------------------
%%
%% swipl's library(option) carried as Cocolog carries its others, by the
%% repository's own rules (library_kind.pl), the predicates it calls that
%% Cocolog lacks asked as facts. The loop's stub run stops after its first
%% patch: the build of the whole binary and the goals are proved by hand
%% (STATUS.md, 2.41.0).

library_kind :-
    section('the library kind: swipl''s library carried by the repository''s own rules, the predicates it calls that the target lacks asked as facts'),
    (   have_swipl, lk_test_src(option, Src)
    ->  library_kind_checks(Src)
    ;   format("  SKIP the library kind: it wants swipl 9.0.4~n", [])
    ).

lk_test_src(Lib, Src) :-
    format(atom(Cmd), 'swipl -q -g "absolute_file_name(library(~w), F, [file_type(prolog), access(read)]), write(F), halt" 2>/dev/null', [Lib]),
    proc_run(Cmd, 60000, Out, 0), atom_codes(Src, Out), Src \== ''.

library_kind_checks(Src) :-
    lk_module(Src, Mod, Exports),
    ( memberchk(option/2, Exports), memberchk(merge_options/3, Exports) -> EH = yes ; EH = no ),
    lk_callees(Src, Cs),
    findall(P, ( member(P, [is_dict/1, get_dict/3, del_dict/4, dict_pairs/3, dict_create/3]), \+ memberchk(P, Cs) ), NotIn),
    findall(P, ( member(P, [selectchk/3, must_be/2, option/2, (',')/2]), memberchk(P, Cs) ), In),
    check('the library''s module and exports read from its module/2; its callees, less its own, what its directives import and the control constructs',
          Mod-EH-NotIn-In, swi_option-yes-[]-[]),
    read_file_to_codes('coding/repo/fixtures/option_facts.txt', FCs), atom_codes(FT, FCs),
    findall(K, ( member(P, [is_dict/1, get_dict/3, del_dict/4, dict_pairs/3, dict_create/3]), format(atom(K), '~q', [P]) ), Keys),
    knowledge_parse(FT, Keys, Fs, _),
    lk_clauses(Fs, Lines, Gaps),
    check('the facts make the clauses: is_dict/1 fails of every term; the dict calls behind it none; a gap said',
          Lines-Gaps, ['is_dict(_) :- fail.']-[gap('dict_create/3', 'Cocolog has no dicts')]),
    %% (2.48.0) a callee whose name holds a quote reaches the probe whole
    current_prolog_flag(executable, Exe0),
    (   catch(lk_missing(Exe0, '/nonexistent', ['$lk_no_such'/1, atom_length/2, 'it''s'/0, msort/2], Mi0), E0, Mi0 = raised(E0))
    ->  true ; Mi0 = failed ),
    check('the probe of the target asks each callee, a name with a quote too: what it lacks, and nothing it has',
          Mi0, ['$lk_no_such'/1, 'it''s'/0]),
    (   repo_checkout(C)
    ->  format(atom(GC), 'cd ''~w'' && git show b323c42:lib/builtins.cicili', [C]),
        proc_run(GC, 60000, BCs, 0), atom_codes(BT0, BCs),
        lk_insert(BT0, option, Lines, BT1),
        lk_insert(BT1, option, ['x(_) :- fail.'], BT2),
        aggregate_all(count, sub_atom(BT2, _, _, _, ';; <the reasoning''s clauses for library(option)>'), NB),
        (   sub_atom(BT1, P1, _, _, '"is_dict(_) :- fail."'), sub_atom(BT1, P2, _, _, ';; current_module/1 (3.78.0)'), P1 < P2,
            sub_atom(BT1, P3, _, _, '(DEFPARAMETER *builtins-prolog*'), P3 < P1,
            \+ sub_atom(BT2, _, _, _, 'is_dict(_) :- fail.'), sub_atom(BT2, _, _, _, '"x(_) :- fail."')
        ->  IH = in_place ; IH = elsewhere ),
        check('the clauses go into the builtins'' Prolog half between marks, before its last clause''s comment; a later attempt''s in their place',
              NB-IH, 1-in_place),
        library_kind_moves(C, BT0),
        library_kind_parts,
        library_kind_loop(C, Src)
    ;   format("  SKIP the kind's loop: no checkout~n", [])
    ).

%% the loop's stub run to its first patch, on master
%% (2.49.0) an export the target defines by clauses of a Prolog half, which
%% swipl defines in the library carried, moves into it: random/1 of
%% library(random), whose clause Cocolog's builtins hold
library_kind_moves(C, BT0) :-
    (   lk_test_src(random, RSrc)
    ->  lk_half_clauses(BT0, random/1, RKs),
        lk_half_clauses(BT0, bagof/3, BKs),
        length(RKs, NR), length(BKs, NB),
        check('the clauses of a Prolog half by their heads: random/1 one string line, bagof/3 one',
              NR-NB, 1-1),
        scratch(D1),
        atom_concat(D1, '/lib', DL), make_directory(DL),
        atom_concat(DL, '/builtins.cicili', P1),
        atom_codes(BT0, BC0), write_file_from_codes(P1, BC0),
        lk_move(D1, move(random/1, 'lib/builtins.cicili'), Part1),
        read_file_to_codes(P1, BC1), atom_codes(BT1, BC1),
        (   sub_atom(BT1, _, _, _, '"random(R) :- R is random_float."') -> R1 = kept ; R1 = out ),
        (   sub_atom(BT1, _, _, _, ';; ---- random/1 ---') -> M1 = kept ; M1 = out ),
        (   sub_atom(BT1, _, _, _, '"bagof(T, G0, B) :-'), sub_atom(BT1, _, _, _, ';; ---- atom_concat/3 and string_concat/3') -> O1 = kept ; O1 = lost ),
        aggregate_all(count, sub_atom(BT0, _, 3, _, '\n\n\n'), NG0),
        aggregate_all(count, sub_atom(BT1, _, 3, _, '\n\n\n'), NG1),
        ( NG1 =:= NG0 -> G1 = single ; G1 = double ),
        lk_half_clauses(BT1, random/1, RKs1),
        check('a moved export''s clauses go out of the half with the comment block that names it, one blank line kept; the rest stays',
              Part1-R1-M1-O1-G1-RKs1, part(moved(random/1), 'lib/builtins.cicili', 6)-out-out-kept-single-[]),
        atom_concat(C, '/cocolog', Exe),
        %% the tiers at 3ecd9c6, before the stage 6 run carried the library
        %% (f4fbe4a), and its builtins in a directory of their own
        scratch(D2),
        atom_concat(D2, '/lib', DL2), make_directory(DL2),
        atom_concat(DL2, '/builtins.cicili', PB2), write_file_from_codes(PB2, BC0),
        (   catch(( tiers_read(C, '3ecd9c6', Exe, Ts),
                    lk_module(RSrc, _, REx),
                    lk_moves(D2, Ts, random, REx, Moves),
                    lk_tiers_moved(Ts, Moves, Ts1),
                    tiers_place(Ts, random/3, library(random), P0),
                    tiers_place(Ts1, random/3, library(random), P2),
                    tiers_place(Ts1, random/1, library(random), P3) ), E2, ( print_message(error, E2), fail ))
        ->  true ; Moves = none, P0 = none, P2 = none, P3 = none ),
        check('the tiers say random/1 is the builtins'' clauses, swipl''s library(random)''s own: it moves, and the library, random/3 with it, is a carry',
              Moves-P0-P2-P3, [move(random/1, 'lib/builtins.cicili')]-beside(builtins, 1, compiled)-carry(random)-carry(random))
    ;   format("  SKIP the moved export: no library(random)~n", [])
    ).

%% (2.49.0) the lesson's claims, the acknowledgements of the tree's lint
%% and the cases of the files they touch
library_kind_parts :-
    (   lk_claim(2, 'random_between(3, 3, X)', 'answers([random_between(3,3,3)],"")', claim(H1, C1)),
        lk_claim(4, 'catch(random_between(a, 3, X), error(E, _), true)', 'answers([catch(random_between(a,3,A),error(type_error(integer,a),B),true)],"")', claim(_, C2)),
        lk_claim(3, 'maybe(0, 5)', 'answers([],"")', claim(_, C3)),
        lk_claim(5, 'random_member(X, foo)', 'error(type_error(list,foo))', claim(_, C5))
    ->  true ; H1 = none, C1 = none, C2 = none, C3 = none, C5 = none ),
    check('a claim of the lesson: the goal''s variables every answer binds, named with its number, one the claim names once `_''; a failure no answer; an error the formal it raises',
          H1-C1-C2-C3-C5,
          claim_2-'claim_2 :-\n    format("~n-- ~w~n", [\'random_between(3, 3, X)\']),\n    findall([X2], random_between(3, 3, X2), Got),\n    must(\'random_between(3, 3, X): X\', Got, [[3]]).\n'
          -'claim_4 :-\n    format("~n-- ~w~n", [\'catch(random_between(a, 3, X), error(E, _), true)\']),\n    findall([E4], catch(random_between(a, 3, _), error(E4, _), true), Got),\n    must(\'catch(random_between(a, 3, X), error(E, _), true): E\', Got, [[type_error(integer, a)]]).\n'
          -'claim_3 :-\n    format("~n-- ~w~n", [\'maybe(0, 5)\']),\n    findall(yes, maybe(0, 5), Got),\n    must(\'maybe(0, 5)\', Got, []).\n'
          -'claim_5 :-\n    format("~n-- ~w~n", [\'random_member(X, foo)\']),\n    catch(( findall(yes, random_member(_, foo), _), Got = none ), error(Ball, _), Got = raised(Ball)),\n    must(\'random_member(X, foo) raises\', Got, raised(type_error(list, foo))).\n'),
    scratch(D),
    atom_concat(D, '/test', DT), make_directory(DT),
    forall(member(F-T, ['test/h.pl'-':- multifile prolog:message//1.\nprolog:message(a) --> [a].\n',
                        'test/m.pl'-'maybe :- true.\nother :- maybe.\n',
                        'test/c.pl'-'maybe :- true.\nother :- random_between(1, 2, _).\n']),
           ( atomic_list_concat([D, '/', F], P), atom_codes(T, Cs), write_file_from_codes(P, Cs) )),
    Ex = [random/1, random_between/3, maybe/0],
    findall(F-R, ( member(F-L-K, ['test/h.pl'-2-'message/3', 'test/m.pl'-1-'maybe/0', 'test/c.pl'-1-'maybe/0']),
                   ( lk_ack_reason(D, F, L, K, random, Ex, Why) -> ( sub_atom(Why, 0, _, _, 'a clause of the multifile hook prolog:message') -> R = hook ; sub_atom(Why, 0, _, _, 'library(random) is read by a first call') -> R = no_call ; R = Why ) ; R = none ) ),
            Rs),
    check('an N1 the carry makes is acknowledged where the file proves it harmless: a multifile hook''s clause, a file that calls no export it does not define; not one that calls one',
          Rs, ['test/h.pl'-hook, 'test/m.pl'-no_call, 'test/c.pl'-none]),
    lk_ack_insert(D, 'test/m.pl', [1-why]),
    atom_concat(D, '/test/m.pl', PM), read_file_to_codes(PM, MCs), atom_codes(MT, MCs),
    check('the acknowledgement at the end of its line: no line moves', MT, 'maybe :- true.   % cocolint: N1 -- why\nother :- maybe.\n'),
    findall(F-C, ( member(F, ['test/files/message_hooks.pl', 'tutorials/library/56-print_message.pl', 'test/nosuchdir/x.pl']),
                   ( loop_file_case(D, F, C) -> true ; C = none ) ), FCs),
    check('the case of a file an acknowledgement touched: a test fixture''s, a lesson''s; none where the case is not there',
          FCs, ['test/files/message_hooks.pl'-'files:message_hooks', 'tutorials/library/56-print_message.pl'-lesson(print_message), 'test/nosuchdir/x.pl'-none]).

library_kind_loop(C, Src) :-
    (   getenv('NOTDONE_BEFORE', B0), B0 \== '' -> B = B0 ; B = '../cocolog' ),
    absolute_file_name(B, BA), atom_concat(BA, '/cocolog', BExe),
    (   c_facts_store,
        notdone_version(BExe, '3.82.1'),
        (   getenv('CICILI', Ci0), Ci0 \== '' -> Ci = Ci0 ; Ci = '/home/user/cicili' )
    ->  scratch(Dir),
        os_pid(Pid), format(atom(Task), 'lib~w', [Pid]),
        atom_concat(Dir, '/work', Work), atom_concat(Dir, '/keep', Keep),
        format(atom(Prog), '~w/l.pl', [Dir]),
        absolute_file_name('coding/repo/fixtures/option.md', Props),
        absolute_file_name('coding/repo/fixtures/option_facts.txt', FF),
        format(atom(Text),
               ':- use_module(library(reasoning/coding/repo/loop)).~n:- dynamic(reason_live_stub/3).~nmain :- read_file_to_codes(~q, Cs), atom_codes(S, Cs), assertz(reason_live_stub(\'library(option)\', loop_facts, S)), loop_start(~q, [checkout(~q), base(b323c42), spec_commit(b323c42), item(\'option/2\'), proposals([~q-batch]), work(~q), keep(~q), rounds(2), calls(2), base_build(modules([])), binary(~q), cases([library]), costs(no), commit(none), cicili(~q), knowledge(facts), stop_after(patched(1)), kind(library(option, ~q))]), loop_rows(~q, Rows), findall(St, member(_-St-_, Rows), Steps), format("~~q.~~n", [result(Steps)]).~n',
               [FF, Task, C, Props, Work, Keep, BExe, Ci, Src, Task]),
        atom_codes(Text, TCs), write_file_from_codes(Prog, TCs),
        current_prolog_flag(executable, Exe),
        format(atom(Cmd), 'cd ''~w'' && ''~w'' --embed ''~w/store'' -s ''~w'' 2>''~w/err.txt''', [Dir, Exe, Dir, Prog, Dir]),
        proc_run(Cmd, 1800000, O, E),
        atom_codes(A, O),
        (   catch(term_to_atom(result(Steps), A), _, fail) -> true ; Steps = A ),
        check('the loop to its first patch: the kind''s writers, then the facts asked and the clauses written',
              E-Steps, 0-[chosen, worktree, based, specified, charter, planned, written, wbs, plans, patched(1)]),
        format(atom(Df), 'cd ''~w'' && git diff --name-only b323c42 loop/~w/1 | sort | tr ''\n'' '' ''', [C, Task]),
        proc_run(Df, 60000, DO, _), atom_codes(DA, DO),
        atomic_list_concat(Fs0, ' ', DA), exclude(==(''), Fs0, Fs1),
        exclude([F]>>sub_atom(F, 0, _, _, 'test/'), Fs1, Files),
        check('the change: swipl''s file and its row, the three generators'' lists and their tables, the clause in the builtins',
              Files, ['lib/autoload.cicili', 'lib/builtins.cicili', 'lib/swipl-det.cicili', 'lib/swipl-props.cicili',
                      'lib/swipl/README.md', 'lib/swipl/option.pl', 'tools/autoload/tables.pl', 'tools/det/tables.pl', 'tools/props/tables.pl',
                      'tutorials/library/61-option.pl', 'tutorials/library/README.md']),
        format(atom(LSh), 'cd ''~w'' && git show loop/~w/1:tutorials/library/61-option.pl | grep -c ''^claim_[0-9]* :-'' ; git show loop/~w/1:tutorials/library/61-option.pl | grep -c ''^    format("~~ndone~~n").$'' ; git show loop/~w/1:tutorials/library/README.md | grep -c ''^| 61-option | ''', [C, Task, Task, Task]),
        proc_run(LSh, 60000, LO, _), atom_codes(LA, LO),
        check('the lesson the target''s rule asks of a new library: a claim a goal of the specification, done last, and its row in the README',
              LA, '10\n1\n1\n'),
        format(atom(Sh), 'cd ''~w'' && git show loop/~w/1:lib/swipl/option.pl | cmp -s - ''~w'' && git show loop/~w/1:lib/autoload.cicili | grep -c ''"option"''', [C, Task, Src, Task]),
        proc_run(Sh, 60000, SO, SE), atom_codes(SA, SO),
        format(atom(PF), '~w/~w/facts-prompt-1-1.txt', [Keep, Task]),
        (   catch(read_file_to_codes(PF, PCs), _, fail), atom_codes(PA, PCs),
            forall(member(K, ['is_dict/1', 'get_dict/3', 'del_dict/4', 'dict_pairs/3', 'dict_create/3']),
                   ( format(atom(KL), '- `''~w''`', [K]), sub_atom(PA, _, _, _, KL) ))
        ->  PK = asked ; PK = other ),
        check('swipl''s file as it stands, the autoload table''s rows of its exports (7), and the keys asked the five predicates the target lacks',
              SE-SA-PK, 0-'7\n'-asked),
        format(atom(Clean), 'cd ''~w'' && git worktree remove --force ''~w/work'' 2>/dev/null; git branch --list ''loop/~w/*'' --format=''%(refname:short)'' | xargs -r git branch -D >/dev/null 2>&1; rm -rf ''~w''', [C, Dir, Task, Dir]),
        proc_run(Clean, 120000, _, _)
    ;   format("  SKIP the kind's loop: it wants a 3.82.1 build (NOTDONE_BEFORE, ../cocolog), Cicili and an embedded store~n", [])
    ).

%% ---- swipl's option tables and the reader written from one (2.31.0) --------
%%
%% Stage 5's first kind, a module predicate with an option list: swipl's
%% PL_option_t table and the PL_scan_options() call that reads it, read
%% with no model (coding/repo/fixtures/swipl_options.c, excerpts of swipl
%% 9.0.4), and the Cicili reader written from the table. With a checkout,
%% Cicili and swipl: 8df0ac1's thread module with its hand-written reader
%% replaced by the written one, built and held to swipl on the 22 option
%% goals of fixtures/thread_create.md.

options :-
    section('swipl''s option tables, and the reader written from one'),
    read_file_to_codes('coding/repo/fixtures/swipl_options.c', Cs), atom_codes(T, Cs),
    option_tables(T, Ts),
    findall(N-NO, ( member(table(N, Os), Ts), length(Os, NO) ), NOs),
    check('the tables and how many options each', NOs, [make_thread_options-9, make_engine_options-3]),
    option_spec([T], thread_create/3, S),
    check('thread_create/3: the call''s option type and flags, each option''s kind, C variable and default',
          S, spec(thread_create/3, thread_option, [],
                  [opt(alias, atom, false, alias, 'NULL_ATOM'), opt(debug, bool, false, debug, '-1'),
                   opt(detached, bool, false, detached, 'FALSE'), opt(stack_limit, size, false, stack, '0'),
                   opt(c_stack, size, false, c_stack, '0'), opt(at_exit, term, false, at_exit, '0'),
                   opt(inherit_from, term, false, inherit_from, '0'), opt(affinity, term, false, affinity, '0'),
                   opt(queue_max_size, size, false, queue_max_size, '0')])),
    option_spec([T], '$engine_create'/3, S2),
    check('a PRED_IMPL predicate, and OPT_INF',
          S2, spec('$engine_create'/3, engine_option, [],
                   [opt(stack_limit, size, true, stack, '0'), opt(alias, atom, false, alias, 'NULL_ATOM'),
                    opt(inherit_from, term, false, inherit_from, '0')])),
    option_reader(S, th_create3, R),
    loop_brackets(R, B),
    findall(F, ( member(F, ['(struct th_create3_opts', '(func th_create3_opts_init', '(set (-> o debug) -1)',
                            '(func th_create3_opt_bool', '(func th_create3_opt_size', '(func th_create3_opt_atom',
                            '(func th_create3_options', '(set (-> o has_at_exit) 1)', '(set (-> o alias_name) an)']),
                 \+ sub_atom(R, _, _, _, F) ), Missing),
    check('the reader: its brackets balance, and it has the struct, the defaults, the kinds'' readers and the walk',
          B-Missing, 0-[]),
    (   \+ sub_atom(R, _, _, _, opt_int64), \+ sub_atom(R, _, _, _, 'coco_m_domain_error e "thread_option"')
    ->  R1 = none
    ;   R1 = extra
    ),
    check('no reader of a kind the table does not use', R1, none),
    option_reader(spec(p/2, p_option, [all], [opt(n, int64, false, n, '0'), opt(z, size, true, z, '0')]), p, R2),
    (   sub_atom(R2, _, _, _, 'coco_m_domain_error e "p_option" h'), sub_atom(R2, _, _, _, '"infinite"'),
        sub_atom(R2, _, _, _, '(func p_opt_int64')
    ->  R3 = yes
    ;   R3 = R2
    ),
    check('OPT_ALL''s domain_error, OPT_INF''s inf, a 64-bit integer', R3, yes),
    catch(( option_reader(spec(q/1, q_option, [], [opt(s, string, false, s, '0')]), q, _), R4 = written ),
          error(E4, _), R4 = E4),
    check('a kind no SDK function raises the errors of is refused', R4, option_kind(string)),
    (   repo_checkout(C), have_swipl,
        absolute_file_name(C, CA), atom_concat(CA, '/cocolog', Exe), exists_file(Exe),
        notdone_version_from(Exe, 3-82-3),      % the module calls what 3.82.3's SDK added
        (   getenv('CICILI', Ci0), Ci0 \== '' -> Ci = Ci0 ; Ci = '/home/user/cicili' ),
        exists_directory(Ci)
    ->  option_ir(S, PIR),
        program_cicili(PIR, [prefix(th_create3_)], RIR),
        options_ab(CA, Exe, Ci, RIR)
    ;   format("  SKIP the build: it wants a checkout (REPO_CHECKOUT, ../cocolog) built at 3.82.3 or later, swipl 9.0.4 and Cicili~n", [])
    ).

%% ---- swipl's C read, and made the IR's where its API is known (2.34.0) ----------
%%
%% The fixture is swipl 9.0.4's pl_thread_create() and three helpers it
%% calls, read with O_PLMT defined; its option table the options fixture's.

c_read :-
    section('swipl''s C read, and made the IR''s where its API is known'),
    read_file_to_codes('coding/repo/fixtures/swipl_thread_create.c', Cs),
    Os = [defined(['O_PLMT'])],
    c_function(Cs, pl_thread_create, Os, F),
    F = function(_, Ps, B), length(B, NB),
    check('pl_thread_create() read: its parameters, its 43 statements', Ps-NB,
          [param(term_t, goal), param(term_t, id), param(term_t, options)]-43),
    c_functions(Cs, Os, Read, NotRead),
    check('each definition of the fixture read whole', Read-NotRead,
          [aliasThread, get_thread, pl_thread_create, unify_thread_id]-[]),
    c_functions(Cs, [], Read0, _),
    check('O_PLMT not defined: the file''s #ifdef keeps nothing of it', Read0, []),
    atom_codes(Src, [0'#, 0'd, 0'e, 0'f, 0'i, 0'n, 0'e, 0' , 0'M, 0'(, 0'x, 0'), 0' , 0'\\, 10, 0' , 0'(, 0'x, 0'+, 0'1, 0'), 10,
                     0'i, 0'n, 0't, 0' , 0'a, 0' , 0'=, 0' , 0'M, 0'(, 0'2, 0'), 0';, 0' , 0'c, 0'h, 0'a, 0'r, 0' , 0'*, 0's, 0' , 0'=, 0' ,
                     0'", 0'a, 0'b, 0'", 0' , 0'", 0'c, 0'd, 0'", 0';]),
    c_tokens(Src, Ts),
    atom_codes(ab, AB), atom_codes(abcd, ABCD), AB = AB,
    check('a macro''s lines joined and dropped with it; strings side by side are one',
          Ts, [id(int), id(a), p(=), id('M'), p('('), num(2), p(')'), p(;), id(char), p(*), id(s), p(=), str(ABCD), p(;)]),
    catch(( c_function('int f(void) { x = @; }', f, _), R1 = read ), error(E1, _), R1 = E1),
    check('a construct outside the subset is named, never guessed', R1, c_syntax(token, @)),
    absolute_file_name('coding/repo/fixtures/swipl_options.c', Fx),
    option_spec([Fx], thread_create/3, Spec),
    swipl_ir(F, [spec(Spec)], R),
    swipl_ir_measure(R, M),
    %% 43 since 2.35.0: `const char *' is text to the API facts, so the
    %% declaration of func is no part left open
    check('the statements and conditions made the IR''s, and the parts left open', M, measure(7, 14, 43)),
    R = ir(Stmts, Open),
    atom_string(type_error, TE), atom_string(callable, CA), atom_string(uninstantiation_error, UE),
    atom_string(thread_create, TCS), atom_string('2-nd argument', ArgS),
    (   memberchk(if(unary(not, t_is(callable, var(goal))), [throw(t_compound(string(TE), [t_atom(string(CA)), var(goal)]))], []), Stmts),
        memberchk(if(unary(not, call(options, [var(options), var(o)])), [open(_), fail], []), Stmts),
        memberchk(if(binary(and, unary(not, t_is(var, var(id))),
                         unary(not, binary(and, binary(or, t_is(atom, var(id)), t_is(nil, var(id))),
                                                binary(and, field(var(o), has_alias),
                                                            binary(eq, atom_text(var(id)), field(var(o), alias_name)))))),
                     [open(_), throw(t_compound(string(UE), [var(id)]), context(string(TCS), int(3), string(ArgS)))], []), Stmts),
        memberchk(if(binary(ne, field(var(o), stack_limit), int(0)), [open(_)], [open(_)]), Stmts)
    ->  G = yes ; G = no ),
    check('the guards: the goal callable, the options read into the record, the id unbound or the alias (its context swipl''s PL_error("thread_create", 3, ...) makes), an option by its place (&stack is stack_limit, a number read as C reads it: not 0)',
          G, yes),
    findall(N, ( member(open(_, _, Ns), Open), member(N, Ns) ), All), sort(All, Names),
    findall(N, ( member(N, [alloc_thread, free_thread_info, get_thread, aliasThread, unify_thread_id, pthread_create]),
                 \+ memberchk(N, Names) ), Unnamed),
    check('swipl''s machinery named as open, never guessed', Unnamed, []),
    swipl_raises(Cs, get_thread, Os, GR),
    swipl_raises(Cs, aliasThread, Os, AR),
    swipl_raises(Cs, unify_thread_id, Os, UR),
    check('what a helper raises, read from its own definition', GR-AR-UR,
          [existence_error(thread, '_'), type_error(thread, '_')]-[permission_error(create, '_', '_')]-[]).

%% 8df0ac1's thread module with the written reader for the hand-written
%% one, the start's names changed to the written struct's
options_ab(C, Exe, Ci, Reader) :-
    scratch(Dir),
    atom_concat(Dir, '/w', W),
    format(atom(Add), 'cd ''~w'' && git worktree add -q --detach ''~w'' 8df0ac1', [C, W]),
    proc_run(Add, 120000, _, 0),
    atom_concat(W, '/modules/thread/thread.cicili', F),
    read_file_to_codes(F, Cs), atom_codes(T0, Cs),
    sub_atom(T0, S, _, _, '  ;;; thread_create/3''s options (3.82.3), read as swipl 9.0.4''s'),
    sub_atom(T0, E0, _, _, '  (static)\n  (func th_job_alias_clear'),
    sub_atom(T0, 0, S, _, Pre),
    sub_atom(T0, E0, _, 0, Post0),
    foldl([A-Bb, X0, X]>>( atomic_list_concat(Ps, A, X0), atomic_list_concat(Ps, Bb, X) ),
          ['(th_opts o)'-'(th_create3_opts o)', '(sizeof th_opts)'-'(sizeof th_create3_opts)',
           '(th_options e '-'(th_create3_options e ', '($ o has_exit)'-'($ o has_at_exit)',
           '($ o has_inherit)'-'($ o has_inherit_from)', '($ o inherit)'-'($ o inherit_from)',
           '($ o alias)'-'($ o alias_name)', '($ o alias_t)'-'($ o alias)'],
          Post0, Post),
    atomic_list_concat([Pre, Reader, '\n', Post], T1),
    atom_codes(T1, Cs1), write_file_from_codes(F, Cs1),
    format(atom(Build), 'cd ''~w'' && mkdir -p library && env CICILI=''~w'' OUT=''~w/library'' sh modules/thread/build.sh > ''~w/build.log'' 2>&1', [W, Ci, W, Dir]),
    proc_run(Build, 900000, _, BE),
    check('8df0ac1''s thread module builds with the reader written from the IR (option_ir/2, coding/compiler/cicili.pl) in place of its own', BE, 0),
    format(atom(Lib), '~w/library:~w/library', [W, C]),
    notdone_proposals('coding/repo/fixtures/thread_create.md', batch, TC),
    notdone_spec(C, b323c42, 'thread_create/3', TC, Spec),
    notdone_measure(Spec, [cocolog(Exe), library(Lib), seconds(20)], Fs),
    notdone_sets(Fs, Acc, Reg), length(Acc, NA), length(Reg, NR),
    check('and answers thread_create/3''s goals as swipl does: none of 24 differs', NA/NR, 0/24),
    format(atom(Rm), 'cd ''~w'' && git worktree remove --force ''~w''', [C, W]),
    proc_run(Rm, 120000, _, _).

%% ---- the facts close the open parts (2.35.0, stage 5's general path, 5h1) ------
%%
%% The knowledge base's answers about pl_thread_create()'s names
%% (coding/repo/fixtures/thread_create_facts.pl, the stub's) make it a
%% program of the IR whole: the option reader's, a table of aliases, two
%% host predicates (thread_create/2's and thread_detach/1's C functions),
%% and the predicate. The reference runs it on the goals of the acceptance
%% set that call the predicate alone, the hosts modelled, and answers as
%% swipl 9.0.4 does, but where a fact says a gap.

ir_m_create([thread_create(_, 7)], true).
ir_m_detach([thread_detach(_)], true).

ir_facts_program(Fs, R) :-
    read_file_to_codes('coding/repo/fixtures/swipl_thread_create.c', Cs),
    absolute_file_name('coding/repo/fixtures/swipl_options.c', Fx),
    option_spec([Fx], thread_create/3, Spec),
    swipl_program(Cs, pl_thread_create,
                  [defined(['O_PLMT']), spec(Spec), facts(Fs), pred(thread_create),
                   hosts([thread_create/2-th_create, thread_detach/1-th_detach])], R).

ir_call(P, G, I, O, T0, T, Out) :-
    program_call(P, thread_create, [G, I, O],
                 [hosts([th_create-ir_m_create, th_detach-ir_m_detach]), tables(T0), tables_out(T)], Out).

ir_facts :-
    section('the facts close the open parts: the predicate a program of the IR'),
    thread_create_facts(Fs),
    ir_facts_program(Fs, R),
    (   R = program(P, Gaps) -> program_check(P, Es) ; P = none, Gaps = [], Es = R ),
    findall(K, member(gap(K, _), Gaps), GKs),
    check('every part closed by the facts, the program checked clean, the gaps said',
          Es-GKs, []-[get_thread, register_event_hook, set_affinity, pthread_attr_setstacksize]),
    %% (2.46.0) GA5's live run: a value of the wrong type left the program
    %% open with no key to ask
    %% (since 2.47.0 a `?:' its condition decides reads the branch it takes
    %% alone: alias `none' takes th->symbol, here of the wrong type)
    findall(F, ( member(F, Fs), F \= fact('thread_handle->alias', _), F \= fact('thread_handle->symbol', _) ), FsT),
    ir_facts_program([fact('thread_handle->alias', none), fact('thread_handle->symbol', value(bool(false)))|FsT], RT),
    (   RT = open(_, OT) -> loop:loop_facts_unusable_keys(OT, TKs) ; TKs = RT ),
    check('a value fact of the wrong type (a bool where swipl''s C reads a term) names its key, which the loop asks again',
          TKs, ['thread_handle->symbol']),
    %% and it is asked with its reason, and the same value refused again
    knowledge:kn_keys_text(['thread_handle->alias'-[write, typed(term, bool(false))]], '', TKT),
    (   sub_atom(TKT, _, _, _, 'needs a Prolog term'), sub_atom(TKT, _, _, _, '`value(bool(false))`, is not one') -> TWhy = said ; TWhy = TKT ),
    knowledge_parse('fact(thread_handle->alias, value(bool(false))).\nfact(get_thread, helper).',
                    ['thread_handle->alias'-[write, typed(term, bool(false))], get_thread-[call]], TFs, TRef),
    findall(K, member(fact(K, _), TFs), TFKs),
    check('its question says the type swipl''s C needs and the value refused; a reply of the same value is refused',
          TWhy-TFKs-TRef, said-[get_thread]-1),
    ir_facts_gap(Fs),
    ir_facts_written(Fs, R),
    ir_facts_startup(Fs),
    ir_facts_goto(Fs),
    ir_facts_gap_reading(Fs),
    ir_facts_reask(Fs),
    ir_facts_unbuilt_repair,
    kinds_cycle_question,
    kinds_system_steps,
    kinds_system_fault,
    ir_facts_split,
    (   P = program(_, Defs), last(Defs, function(thread_create, _, pred, Body))
    ->  findall(W, ( member(S, Body), ir_stmt_word(S, W) ), Ws)
    ;   Ws = none
    ),
    check('in swipl''s order: the checks and the alias''s before the sibling''s call; what reads its output after it',
          Ws, [record, callable, options, at_exit, id, alias_taken, fresh, sibling, alias_put, name, unify, detach, succeed]),
    findall(table(T, KT, VT, I), member(table(T, KT, VT, I), Defs), Tbs),
    findall(H, member(host(H, _, _), Defs), Hs),
    atom_string(main, MainS),
    check('the state a table with its first entry, the target''s predicates hosts by their C functions',
          Tbs-Hs, [table(aliases, string, int, [MainS-1])]-[th_create, th_detach]),
    forall(member(G-Id-O-Want-Bound,
                  [1-_-[]-raised_error(type_error(callable, 1))-none,
                   true-foo-[]-raised_error(uninstantiation_error(foo), context(thread_create/3, '2-nd argument'))-none,
                   true-foo-[alias(b1)]-raised_error(uninstantiation_error(foo), context(thread_create/3, '2-nd argument'))-none,
                   true-_-[alias(main)]-raised_error(permission_error(create, thread, main))-none,
                   true-_-[alias(zz), detached(true)]-succeeded-zz,
                   true-_-[foo(1)]-succeeded-7,
                   true-_-[detached(maybe)]-raised_error(type_error(bool, maybe))-none,
                   true-_-[detached(true)|x]-raised_error(type_error(list, x))-none]),
           (   ir_call(P, G, Id, O, [], _, Out),
               ( Out == succeeded -> Got = Out-Id ; Got = Out-none ),
               format(atom(Name), 'the reference answers thread_create(~q, Id, ~q) as swipl', [G, O]),
               check(Name, Got, Want-Bound) )),
    ir_call(P, sleep(1), _, [alias(a1)], [], T1, O1),
    ir_call(P, true, _, [alias(a1)], T1, _, O2),
    check('an alias held across calls: a second thread of it refused', O1-O2,
          succeeded-raised_error(permission_error(create, thread, a1))),
    ir_call(P, true, _, [inherit_from(nosuch)], [], _, O3),
    check('the gap said, and so: inherit_from(nosuch) is no existence error, where swipl''s is', O3, succeeded),
    exclude([F]>>memberchk(F, [fact(aliasThread, _), fact('PL_thread_info_t->detached', _)]), Fs, Fs1),
    ir_facts_program(Fs1, R1),
    ( R1 = open(M1, _) -> true ; M1 = R1 ),
    check('a fact not given leaves its part open, the keys to ask named', M1,
          ['PL_thread_info_t->detached', aliasThread]),
    exclude([F]>>memberchk(F, [fact(get_thread, _)]), Fs, Fs2),
    ir_facts_program([fact(get_thread, helper)|Fs2], R2),
    (   R2 = open(_, O2s) -> findall(W2-Ns2, member(open(_, W2, Ns2), O2s), WNs) ; WNs = R2 ),
    check('a helper with goto is read with its gotos taken out, and the names its C reads that no fact covers are asked (2.58.0: through 2.57.1 refused by name, never inlined)', WNs,
          [missing-[symbol_thread_handle], missing-['GD->thread.highest_id', 'GD->thread.threads[]->status', 'THREAD_STATUS_INVALID']]),
    exclude([F]>>memberchk(F, [fact(sibling, _)]), Fs, Fs3),
    ir_facts_program(Fs3, R3),
    check('the sibling not said: asked for', R3, open([sibling], [])),
    ir_facts_program([], _),
    swipl_ir_roles(Ro0),
    findall(K-Rs, ( member(K, ['GD->cleaning', 'CLN_NORMAL', 'GD->thread.enabled', 'PL_thread_info_t->detached', 'PL_thread_info_t', aliasThread, 'PL_LOCK']),
                    memberchk(K-Rs, Ro0) ), KRs),
    check('the roles: a field and a name compared in a condition, a field read as a truth, one read so and written (keyed by its struct''s type before any fact: a variable whose declaration stays open is one of that type), a struct type, a helper called in a condition, a function called',
          KRs, ['GD->cleaning'-[compare], 'CLN_NORMAL'-[compare], 'GD->thread.enabled'-[test], 'PL_thread_info_t->detached'-[test, write],
                'PL_thread_info_t'-[type], aliasThread-[test_call], 'PL_LOCK'-[call]]),
    ir_facts_program(Fs, _),
    swipl_ir_roles(RoS),
    loop_facts_misfit(Fs, RoS, Mis0),
    loop_facts_misfit([fact('GD->cleaning', none), fact('PL_thread_info_t->detached', call(thread_detach(sibling(2))))|Fs], RoS, Mis1),
    check('the stub''s facts fit their roles; none compared and a call read as a truth do not, and are asked again', Mis0-Mis1,
          []-['GD->cleaning', 'PL_thread_info_t->detached']),
    %% (2.69.1) run M: a field swipl's C sets to a value, given a table,
    %% dropped the write and read the field as true in a condition (every
    %% thread detached); it is open now, the fact asked again, and a table
    %% swipl's newHTable() makes still fits a state
    exclude([F]>>memberchk(F, [fact('PL_thread_info_t->detached', _)]), Fs, Fs9),
    ir_facts_program([fact('PL_thread_info_t->detached', state(th_detached, int, bool, []))|Fs9], R9),
    (   R9 = open(_, O9s), member(open(_, fact, ['PL_thread_info_t->detached'|_]), O9s) -> W9 = open ; W9 = R9 ),
    swipl_ir_roles(Ro9),
    loop_facts_misfit([fact('PL_thread_info_t->detached', state(th_detached, int, bool, []))|Fs9], Ro9, Mis9),
    ( swipl_role_fits(write_table, state(t, int, int, [])), \+ swipl_role_fits(write, state(t, int, int, [])) -> TF9 = yes ; TF9 = no ),
    check('a field swipl''s C sets to a value given a table: open, the fact asked again; a table newHTable() makes still a state (2.69.1: the write dropped, the field read as true)',
          W9-Mis9-TF9, open-['PL_thread_info_t->detached']-yes),
    exclude([F]>>memberchk(F, [fact('PL_thread_info_t->status', _), fact('PL_thread_info_t->goal', _)]), Fs, Fs4),
    ir_facts_program([fact('PL_thread_info_t->status', sibling), fact('PL_thread_info_t->goal', sibling)|Fs4], R4),
    ( R4 = program(P4, _), R = program(P0, _), P4 == P0 -> SW = same ; SW = R4 ),
    check('a field the sibling writes (its fact sibling) is the sibling''s work: the program the one with none', SW, same),
    exclude([F]>>memberchk(F, [fact(thread_handle, _), fact(threadTable, _)]), Fs, Fs5),
    ir_facts_program([fact(thread_handle, state(t, string, int, []))|Fs5], R5),
    swipl_ir_roles(Ro5),
    ( R5 = open(M5, _) -> true ; M5 = R5 ),
    findall(K5, ( ( member(K5-_, Ro5) ; is_list(M5), member(K5, M5) ), ( sub_atom(K5, _, _, _, '_th->') ; K5 == put ) ), Bad5),
    ( memberchk(threadTable, M5) -> TT = asked ; TT = M5 ),
    check('a local of a struct type whose fact does not fit is still a variable of that type, its fields keys by the type; an open table asks the table, never the operation''s name',
          Bad5-TT, []-asked),
    %% (2.61.0) where the program binds the argument no other way:
    %% unify_thread_id() the sibling's work
    exclude([F]>>memberchk(F, [fact(sibling, _), fact(unify_thread_id, _)]), Fs, Fs6),
    ir_facts_program([fact(sibling, thread_create(arg(1), arg(2))), fact(unify_thread_id, sibling)|Fs6], R6),
    (   R6 = program(P6, _), program_check(P6, E6), P6 = program(_, D6), last(D6, function(_, _, _, B6)),
        nth1(IC, B6, if(unary(not, host(th_create, _)), _, _)), nth1(IA, B6, assign(sib2, var(id))), IA =:= IC + 1,
        \+ ( nth1(IU, B6, SU), IU < IC, term_to_atom(SU, TU), sub_atom(TU, _, _, _, sib2) )
    ->  S6 = E6 ; S6 = R6 ),
    check('a sibling''s head that passes the predicate''s own argument, which the program binds no other way: sibling(2) after the call is that argument, and what reads it goes after the call',
          S6, []),
    ir_facts_binds(Fs).

%% facts that do not agree with each other (2.39.0): an argument swipl's C
%% binds, which the program the facts make leaves unbound
%% (2.58.0) the live test of 2.57.0: a field swipl's C writes in a helper
%% from the predicate's own variable and reads back is no `none'
ir_facts_written(Fs, R) :-
    findall(F, ( member(F, Fs), F \= fact('thread_handle->alias', _) ), Fs1),
    ir_facts_program([fact('thread_handle->alias', none)|Fs1], RW),
    (   RW == R -> W = same ; W = RW ),
    check('a field the facts call none that a helper writes from the predicate''s own variable (th->alias = name in aliasThread(..., alias)) and a function reads back (unify_thread_id) is value(same(alias)): the program is the one the stub''s facts make (2.58.0: through 2.57.1 a thread with an alias was named by its number)',
          W, same),
    %% (2.59.0) the second live run: same(Name) of a helper's parameter is the
    %% argument its call passes
    findall(F, ( member(F, Fs), F \= fact('PL_thread_info_t->symbol', _) ), FsT),
    ir_facts_program([fact('PL_thread_info_t->symbol', value(same(tid)))|FsT], RT),
    (   RT == R -> WT = same ; WT = RT ),
    ir_facts_program([fact('thread_handle->alias', value(bool(false)))|Fs1], RB),
    (   RB == R -> WB = same ; WB = RB ),
    check('and so is a constant the facts give it (bool(false), the third live run''s repair): the program is the stub''s',
          WB, same),
    ir_facts_program([fact('thread_handle->alias', value(same(name)))|Fs1], RN),
    (   RN == R -> WN = same ; WN = RN ),
    check('and so is the writing helper''s own parameter, same(name) (2.60.0: the fourth live run; in unify_thread_id() name is the local the read sets): the program is the stub''s',
          WN, same),
    %% (2.61.0) 2.60.0's live run: the sibling's head passed the predicate's
    %% Id, arg(2), where unify_thread_id() put in place binds it
    findall(F, ( member(F, Fs), F \= fact(sibling, _) ), FsH),
    ir_facts_program([fact(sibling, thread_create(arg(1), arg(2)))|FsH], RH),
    (   RH == R -> WH = same ; WH = RH ),
    check('a sibling head that passes an argument the program binds itself (unify_thread_id()) is a fresh variable there: the program is the stub''s, whose head says new (2.61.0: through 2.60.0 the two bindings disagreed, uninstantiation_error for every alias)',
          WH, same),
    %% (2.61.0) a table's first entries in the form of a value
    knowledge_parse('fact(threadTable, state(threadTable, string, int, [string("main")-int(0)])).', [threadTable-[startup([e(main, 'PL_initialise', x)])]], TN, _),
    (   TN = [fact(threadTable, state(_, string, int, [TK-TV]))], text_to_string(TK, TS), atom_string(TA, TS) -> TW = TA-TV ; TW = TN ),
    knowledge_parse('fact(threadTable, state(t, string, int, [["main", 1]])).', [threadTable-[startup([e(main, 'PL_initialise', x)])]], TN2, _),
    (   TN2 = [fact(threadTable, state(_, string, int, [TK2-TV2]))], text_to_string(TK2, TS2), atom_string(TA2, TS2) -> TW2 = TA2-TV2 ; TW2 = TN2 ),
    check('a table''s first entry written as a value, string("main")-int(0), or as a list, ["main", 1], is the entry "main"-0, "main"-1, and fits the start-up''s role (2.61.0: through 2.60.0 refused twice, the attempt open)',
          TW-TW2, main-0-(main-1)),
    check('same(Name) of a helper''s parameter (aliasThread()''s tid) is the argument its call passes, info->pl_tid: the program is the stub''s (2.59.0: through 2.58.0 open for tid)',
          WT, same).

%% (2.69.0) the library and system kinds' questions are the cycle's
%% pieces' goals alone, named, as the option kind's are since 2.63.0; and
%% the system kind asks which given facts are wrong, where through 2.68.0
%% it asked only the keys still open and each next attempt made the same
%% program
%% (2.78.0) the fault finder for the system kind: a system's goals run by
%% their entries' functions; a search over them; the loop's own on the
%% char_conversion program
sysf_make(Facts, program(f, [function(f, [param(x, term)], pred, [if(t_is(integer, var(x)), [succeed], [fail])]),
                             function(g, [param(x, term)], pred, [if(Test, [succeed], [fail])]),
                             function(h, [param(x, term), param(y, term)], pred, [succeed])])) :-
    (   memberchk(fact(k, yes), Facts) -> Test = t_is(atom, var(x)) ; Test = bool(false) ).

kinds_system_fault :-
    Es = entries([a/1-f, b/1-g, c/1-h]),
    sysf_make([fact(k, yes)], P),
    findall(G-O, ( member(G, ['a(1)', 'b(1)', 'b(x)', 'c(1)', '(a(1), b(x))', 'd(1)']), fault_outcome(P, Es, G, O) ), Os),
    check('a system''s goals run in the reference by their entries'' functions; an entry whose function takes other arguments, or no entry, is unknown (2.78.0: one predicate''s alone)',
          Os, ['a(1)'-succeeded, 'b(1)'-failed, 'b(x)'-succeeded, 'c(1)'-unknown, '(a(1), b(x))'-succeeded, 'd(1)'-unknown]),
    %% (2.89.0) the control and the aggregates the specifications write:
    %% each decided by its goal's first answer where that decides it
    atom_string(type_error, TyS), atom_string(integer, InS),
    PE = program(e, [function(e, [param(x, term)], pred,
                              [throw(t_compound(string(TyS), [t_atom(string(InS)), var(x)]))])]),
    findall(G-O, ( member(G, ['aggregate_all(count, b(x), N)', 'aggregate_all(count, a(x), N)', 'aggregate_all(max(X), a(x), M)',
                              'aggregate_all(sum(1), a(1), S)', '\\+ a(x)', 'once(a(1))', 'ignore(a(x))', 'call(b(1))',
                              '(a(x) -> true ; b(x))', '(a(1) -> b(1) ; true)', '(a(1) -> b(1))', '(a(x) ; b(x))', 'catch(a(1), _, true)', 'catch(d(1), _, true)']),
                   fault_outcome(P, Es, G, O) ), Os2),
    findall(G-O, ( member(G, ['catch(e(a), error(type_error(T, V), _), true)', 'catch(e(a), error(domain_error(_, _), _), true)',
                              'catch(e(a), E, fail)', '\\+ e(a)']),
                   fault_outcome(PE, entries([e/1-e]), G, O) ), Os3),
    check('(2.89.0) the reference runs aggregate_all/3, \\+, once/1, ignore/1, call/1, if-then-else, if-then, a disjunction and catch/3 (a ball the catcher takes, one it does not) and fail; through 2.88.0 each was unknown',
          Os2-Os3,
          ['aggregate_all(count, b(x), N)'-succeeded, 'aggregate_all(count, a(x), N)'-succeeded, 'aggregate_all(max(X), a(x), M)'-failed,
           'aggregate_all(sum(1), a(1), S)'-unknown, '\\+ a(x)'-succeeded, 'once(a(1))'-succeeded, 'ignore(a(x))'-succeeded,
           'call(b(1))'-failed, '(a(x) -> true ; b(x))'-succeeded, '(a(1) -> b(1) ; true)'-failed, '(a(1) -> b(1))'-failed, '(a(x) ; b(x))'-succeeded,
           'catch(a(1), _, true)'-succeeded, 'catch(d(1), _, true)'-unknown]
          -['catch(e(a), error(type_error(T, V), _), true)'-succeeded,
            'catch(e(a), error(domain_error(_, _), _), true)'-raised(type_error(integer, a)),
            'catch(e(a), E, fail)'-failed, '\\+ e(a)'-raised(type_error(integer, a))]),
    %% (2.90.0) builtins run as Prolog runs them, a part that does not
    %% succeed leaves no bindings, findall/3's and aggregate_all/3's results
    %% bound, forall/2 and call/N; a value a host made, or a result the
    %% reference does not know, is unknown; a builtin's name that is the
    %% target's runs the target's
    PJ = program(j, [host(mk, [], int),
                     function(j, [param(x, term)], pred, [if(unify(var(x), t_int(int(7))), [succeed], [fail])]),
                     function(m, [param(x, term)], pred, [if(unify(var(x), t_int(host(mk, []))), [succeed], [fail])]),
                     function(n, [param(x, term)], pred, [fail])]),
    JEs = entries([j/1-j, m/1-m, n/1-n, atom/1-n]),
    JGs = ['(j(X), X == 7)', '(j(X), X > 9)', '(j(X), Y is X * 2, Y =:= 14)', '(j(X), integer(X))', '(m(X), X == 7)',
           '((j(X), X == 8 ; true), var(X))', '(\\+ \\+ j(X), var(X))', '(findall(X, j(X), L), L == [])',
           '(findall(X, j(X), L), var(X))', 'findall(X, j(X), [])', '(aggregate_all(count, j(_), N), N > 0)',
           '(aggregate_all(count, n(1), N), N =:= 0)', 'aggregate_all(count, n(1), 1)', 'aggregate_all(bag(X), n(X), [])',
           'forall(j(X), X > 5)', 'forall(j(X), X > 9)', 'forall(n(X), X > 9)', '(call(j, X), X == 7)',
           'forall(member(X, [1, 2, 3]), X > 0)', '(findall(X, member(X, [1, 2]), L), L == [1, 2])', 'atom_length(abc, 4)',
           'atom_length(abc, a)', 'X is foo + 1', 'atom(a)', '(j(X), (X > 9 -> true ; X < 9))', '(findall(X, j(X), L), j(L))'],
    findall(G-O, ( member(G, JGs), fault_outcome(PJ, JEs, G, O) ), JOs),
    check('(2.90.0) the reference runs builtins as Prolog does, a part that does not succeed undone, findall/3''s and aggregate_all/3''s results bound, forall/2 and call/N; a host''s value or a result it does not know unknown; atom/1 of the target''s entries the target''s (2.89.0: each builtin unknown, a failed part''s bindings kept)',
          JOs,
          ['(j(X), X == 7)'-succeeded, '(j(X), X > 9)'-failed, '(j(X), Y is X * 2, Y =:= 14)'-succeeded, '(j(X), integer(X))'-succeeded,
           '(m(X), X == 7)'-unknown, '((j(X), X == 8 ; true), var(X))'-succeeded, '(\\+ \\+ j(X), var(X))'-succeeded,
           '(findall(X, j(X), L), L == [])'-unknown, '(findall(X, j(X), L), var(X))'-succeeded, 'findall(X, j(X), [])'-failed,
           '(aggregate_all(count, j(_), N), N > 0)'-unknown, '(aggregate_all(count, n(1), N), N =:= 0)'-succeeded,
           'aggregate_all(count, n(1), 1)'-failed, 'aggregate_all(bag(X), n(X), [])'-succeeded,
           'forall(j(X), X > 5)'-unknown, 'forall(j(X), X > 9)'-failed, 'forall(n(X), X > 9)'-succeeded, '(call(j, X), X == 7)'-succeeded,
           'forall(member(X, [1, 2, 3]), X > 0)'-succeeded, '(findall(X, member(X, [1, 2]), L), L == [1, 2])'-succeeded,
           'atom_length(abc, 4)'-failed, 'atom_length(abc, a)'-raised(type_error(integer, a)),
           'X is foo + 1'-raised(type_error(evaluable, foo/0)), 'atom(a)'-failed, '(j(X), (X > 9 -> true ; X < 9))'-succeeded, '(findall(X, j(X), L), j(L))'-unknown]),
    fault_search(sysf_make, [fact(k, no)], [g(1, 'b(x)'), g(2, 'a(1)')],
                 [1-'answers([],"")'-'answers([b(x)],"")', 2-'answers([a(1)],"")'-'answers([a(1)],"")'],
                 [k-[yes, no]], Es, R2),
    check('the fault finder over a system''s entries: the fact on the path to a wrong answer of one predicate is changed, the other''s goal kept',
          R2, fault([change(k, no, yes, [1])], [], [1], [1])),
    %% (2.83.0) an enumeration's goals run by its first call's function and
    %% its redo's, as the target's three clauses run them; each outcome as
    %% swipl's (a process a goal, so that no goal sees another's table)
    SpecE = system([char_conversion/2-pl_char_conversion, current_char_conversion/2-pl_current_char_conversion],
                   'coding/repo/fixtures/swipl_char_conversion.c', 'coding/repo/fixtures/swipl_setup.c'),
    sk_program(SpecE, SR),
    (   SR = program(SPr, SEs, _, _)
    ->  findall(N/Ar-Fn, member(entry(N, Ar, Fn), SEs), SE2),
        EGs = ['current_char_conversion(X, Y)', 'findall(X-Y, current_char_conversion(X, Y), L)',
               '(char_conversion(a, b), current_char_conversion(X, b))', '(char_conversion(a, b), current_char_conversion(a, c))',
               'current_char_conversion(X, ab)', 'current_char_conversion(a, X)', '(current_char_conversion(X, b), char_conversion(X, c))'],
        findall(EO, ( member(EG, EGs), fault_outcome(SPr, entries(SE2), EG, EO) ), EOs),
        (   have_swipl
        ->  findall(SO, ( member(EG, EGs),
                          format(atom(ECmd), 'LC_ALL=C.UTF-8 swipl -q -g "catch(( ~w -> R = succeeded ; R = failed ), error(E, _), R = raised(E)), writeq(R), nl" -t halt', [EG]),
                          proc_run(ECmd, 60000, ECs, _), atom_codes(EA, ECs), term_to_atom(SO, EA) ), SOs),
            check('an enumeration''s goals run in the reference by its first call''s and its redo''s functions, as the target''s three clauses run them, each outcome as swipl''s (2.83.0: unknown)',
                  EOs, SOs)
        ;   format("  SKIP: swipl 9.0.4 is not installed: the enumeration's outcomes~n", [])
        )
    ;   check('the char_conversion program made', SR, program)
    ),
    %% the loop's own, on the char_conversion program: a goal the target
    %% answered as the reference does and swipl otherwise is its target
    scratch(Dir),
    os_pid(Pid),
    format(atom(Task), 'ksfault~w', [Pid]),
    Kind = system([char_conversion/2-pl_char_conversion, current_char_conversion/2-pl_current_char_conversion],
                  'coding/repo/fixtures/swipl_char_conversion.c', 'coding/repo/fixtures/swipl_setup.c'),
    atom_concat(Dir, '/measure-1.pl', MF),
    format(atom(MT), '~q.~n', [[current('char_conversion/2', 1, 'answers([x],"")'),
                                required('char_conversion/2', 1, 'error(type_error(character,ab))')]]),
    atom_codes(MT, MC), write_file_from_codes(MF, MC),
    assertz(loop_row(Task, 1, chosen, config([]))),
    loop_note(Task, tested(1), results(MF, [1], [], [], none)),
    Spec = spec(x, x, x, [g(1, 'char_conversion(a, b)', x, y)]),
    (   catch(loop:loop_system_fault_find(Task, [knowledge(facts), keep(Dir)], 2, Kind, Spec, [fact(unused, value(1))], _, F3), E3,
              ( print_message(error, E3), fail ))
    ->  true ; F3 = none ),
    retractall(loop_row(Task, _, _, _)),
    check('the system kind''s fault finder runs the goals in the system''s reference: a goal it answers as the target did and swipl otherwise is its target (no fact on its path, so no change)',
          F3, fault([], [], [], [1])).

%% (2.72.0) the system kind's lessons and check before the build, as the
%% option kind's (2.65.0): through 2.71.0 the system kind had neither
kinds_system_steps :-
    scratch(Dir),
    os_pid(Pid),
    format(atom(Task), 'ksteps~w', [Pid]),
    Kind = system([char_conversion/2-pl_char_conversion, current_char_conversion/2-pl_current_char_conversion],
                  'coding/repo/fixtures/swipl_char_conversion.c', 'coding/repo/fixtures/swipl_setup.c'),
    atom_concat(Dir, '/risks.pl', RF),
    atom_codes('risks([wrong(cc, charTable, gap(w), table)]).\n', RC), write_file_from_codes(RF, RC),
    atom_concat(Dir, '/spec.pl', SF),
    atom_codes('spec(a,b,c,[g(1,\'char_conversion(a, b)\',batch,x),g(2,\'current_char_conversion(a, X)\',batch,x)])-[required(p,1,\'answers([x])\'),required(p,2,\'error(type_error(character,a))\')].\n', SC),
    write_file_from_codes(SF, SC),
    assertz(loop_row(Task, 1, chosen, config([]))),
    assertz(loop_row(Task, 1, specified, spec(SF, 1, 0, [1, 2], []))),
    assertz(reason_live_stub(pl_char_conversion, loop_facts, 'fact(charTable, gap(w)).')),
    Os = [knowledge(facts), calls(4), keep(Dir), item(cc), risks(RF)],
    Facts1 = [fact(charTable, gap(w))],
    %% the lessons: charTable given gap(w), which an earlier run corrected
    nb_setval('$loop_facts_calls', 0),
    (   catch(loop:loop_system_lessons(Task, Os, 2, Kind, [], Facts1, open([x], []), _, _), E1,
              ( print_message(error, E1), fail )) -> true ; true ),
    format(atom(PF1), '~w/~w/facts-prompt-30-2.txt', [Dir, Task]),
    (   catch(read_file_to_codes(PF1, P1Cs), _, fail), atom_codes(P1T, P1Cs),
        sub_atom(P1T, _, _, _, 'an earlier run gave it'), sub_atom(P1T, _, _, _, charTable)
    ->  L1 = asked ; L1 = none ),
    %% a lesson not due (the fact the attempt began with) asks nothing
    nb_setval('$loop_facts_calls', 0),
    loop:loop_system_lessons(Task, Os, 3, Kind, Facts1, Facts1, open([x], []), _, _),
    nb_getval('$loop_facts_calls', C2),
    check('the system kind asks the lessons'' question of a fact an earlier run corrected, and none where the attempt began with it (2.72.0: only the option kind had it)',
          L1-C2, asked-0),
    %% the check before the build: a raise the new facts decide that no
    %% goal wants; one a goal of the second predicate wants is none
    Ds = [made([type_error(character, '_')], [charTable-gap(w)]),
          made([domain_error(conversion, '_')], [charTable-gap(w)])],
    loop:loop_unwanted_made_in(Task, [char_conversion/2, current_char_conversion/2], Ds, [], Made),
    check('the raises no goal of any of the system''s predicates wants (a type error goal 2 of current_char_conversion/2 wants is none)',
          Made, [made(domain_error(conversion, '_'), [charTable-gap(w)])]),
    nb_setval('$si_dropped_sys', Ds),
    nb_setval('$loop_facts_calls', 0),
    (   catch(loop:loop_system_check(Task, Os, 4, Kind, [], Facts1, program(x, [], [], []), _, _), E2,
              ( print_message(error, E2), fail )) -> true ; true ),
    format(atom(PF2), '~w/~w/facts-prompt-20-4.txt', [Dir, Task]),
    (   catch(read_file_to_codes(PF2, P2Cs), _, fail), atom_codes(P2T, P2Cs),
        sub_atom(P2T, _, _, _, 'finds a raise that no goal wants'), sub_atom(P2T, _, _, _, domain_error)
    ->  K2 = asked ; K2 = none ),
    nb_setval('$si_dropped_sys', []),
    retractall(reason_live_stub(_, _, _)),
    retractall(loop_row(Task, _, _, _)),
    check('the system kind asks the check before the build of a raise no goal wants (2.72.0: only the option kind had it)',
          K2, asked),
    %% the notes of every function a system translates, not the last's alone
    nb_setval('$si_dropped_all', []),
    nb_setval('$si_dropped', [made([a], [k-1])]), swipl_ir:si_dropped_keep,
    nb_setval('$si_dropped', [made([b], [k-2])]), swipl_ir:si_dropped_keep,
    swipl_ir:si_dropped_end, swipl_ir_dropped_sys(Sys3), nb_getval('$si_dropped_all', All3),
    nb_setval('$si_dropped', []), nb_setval('$si_dropped_sys', []),
    check('a system''s notes are every function''s, and the list is closed after it (2.72.0: swipl_ir/4 began each function''s afresh)',
          Sys3-All3, [made([a], [k-1]), made([b], [k-2])]-none).

kinds_cycle_question :-
    scratch(Dir),
    os_pid(Pid),
    format(atom(Task), 'kcycle~w', [Pid]),
    atom_concat(Dir, '/measure-1.pl', MF),
    G25 = 'char_conversion(a, b)', G26 = 'current_char_conversion(a, X)',
    format(atom(MT), '~q.~n', [[current('char_conversion/2', 25, 'error(x)'), required('char_conversion/2', 25, 'answers([y])'),
                                current('current_char_conversion/2', 26, 'error(z)'), required('current_char_conversion/2', 26, 'answers([w])')]]),
    atom_codes(MT, MC), write_file_from_codes(MF, MC),
    loop_note(Task, tested(1), results(MF, [25, 26], [], [], none)),
    loop_note(Task, cycle(2), cycle('1.2', 'the conversion table', [25], tree, schedule(2, []))),
    Spec = spec(x, x, x, [g(25, G25, x, y), g(26, G26, x, y)]),
    (   loop:loop_kind_differs(Task, 2, Spec, D2) -> true ; D2 = none ),
    (   atom(D2), sub_atom(D2, _, _, _, '`1.2` the conversion table'), sub_atom(D2, _, _, _, G25),
        \+ sub_atom(D2, _, _, _, G26)
    ->  N2 = narrowed ; N2 = D2 ),
    (   loop:loop_kind_differs(Task, 3, Spec, D3), sub_atom(D3, _, _, _, G25), sub_atom(D3, _, _, _, G26) -> N3 = all ; N3 = no ),
    check('the library and system kinds'' question: the cycle''s pieces'' goals alone, named; a next attempt with no cycle every goal (2.69.0: every goal that differed)',
          N2-N3, narrowed-all),
    Kind = system([char_conversion/2-pl_char_conversion, current_char_conversion/2-pl_current_char_conversion],
                  'coding/repo/fixtures/swipl_char_conversion.c', 'coding/repo/fixtures/swipl_setup.c'),
    Facts0 = [fact(charTable, gap(w))],
    assertz(reason_live_stub(pl_char_conversion, loop_facts, 'fact(charTable, gap(w)).')),
    nb_setval('$loop_facts_calls', 0),
    Os = [knowledge(facts), calls(4), keep(Dir)],
    (   catch(loop:loop_system_repair(Task, Os, 2, Kind, Spec, Facts0, _), E, ( print_message(error, E), fail )) -> true ; true ),
    retractall(reason_live_stub(_, _, _)),
    nb_getval('$loop_facts_calls', Calls),
    format(atom(PF), '~w/~w/facts-prompt-0-2.txt', [Dir, Task]),
    (   catch(read_file_to_codes(PF, PCs), _, fail), atom_codes(PT, PCs),
        sub_atom(PT, _, _, _, 'Which facts are wrong?'), sub_atom(PT, _, _, _, G25), \+ sub_atom(PT, _, _, _, G26),
        sub_atom(PT, _, _, _, 'fact(charTable,gap(w))')
    ->  Q = asked ; Q = none ),
    retractall(loop_row(Task, _, _, _)),
    check('the system kind asks which of its given facts are wrong, the cycle''s goals named (2.69.0: only the keys still open were asked)',
          Calls-Q, 1-asked).

%% (2.62.0) 2.60.0's live run: attempt 2 was not built, and attempt 3 had
%% no repair question. After an attempt that was not built, the repair
%% question is the last built attempt's, with what left the attempt open
%% and the facts changed since.
ir_facts_unbuilt_repair :-
    scratch(Dir),
    os_pid(Pid),
    format(atom(Task), 'unbuilt~w', [Pid]),
    atom_concat(Dir, '/measure-1.pl', MF), atom_concat(Dir, '/facts-1.pl', F1), atom_concat(Dir, '/facts-2.pl', F2),
    G = 'findall(x, thread_create(true, _, [inherit_from(main)]), L)',
    format(atom(MT), '~q.~n', [[current('thread_create/3', 25, 'error(type_error(thread,main))'),
                                required('thread_create/3', 25, 'answers([x])')]]),
    atom_codes(MT, MC), write_file_from_codes(MF, MC),
    format(atom(FT1), '~q.~n', [[fact(symbol_thread_handle, gap(w)), fact(isTextAtom, value(bool(false)))]]),
    atom_codes(FT1, C1), write_file_from_codes(F1, C1),
    Facts2 = [fact(symbol_thread_handle, gap(w)), fact(isTextAtom, call(atom(same(symbol)))), fact(threadTable, state(t, string, int, []))],
    format(atom(FT2), '~q.~n', [Facts2]),
    atom_codes(FT2, C2), write_file_from_codes(F2, C2),
    loop_note(Task, patched(1), patch(F1, 1, [], [x], model(1, 0, 0))),
    loop_note(Task, tested(1), results(MF, [25], [], [], none)),
    loop_note(Task, patched(2), patch(F2, 0, [open([threadTable])], nothing, model(1, 0, 0))),
    loop_note(Task, tested(2), results(unbuilt(x), unknown, [], [], none)),
    Spec = spec(x, x, x, [g(25, G, x, y)]),
    (   loop:loop_facts_differs_since(Task, 3, Spec, Facts2, Text) -> true ; Text = none ),
    (   loop:loop_facts_differs(Task, 3, Spec, Old) -> true ; Old = none ),
    retractall(loop_row(Task, _, _, _)),
    (   atom(Text),
        sub_atom(Text, _, _, _, 'inherit_from(main)'),
        sub_atom(Text, _, _, _, 'These are the answers of attempt 1, the last one that was built. Attempt 2 was not built: its facts left `threadTable` open.'),
        sub_atom(Text, _, _, _, '- `isTextAtom`: `value(bool(false))` then, `call(atom(same(symbol)))` now'),
        sub_atom(Text, _, _, _, '- `threadTable`: not given then'),
        \+ sub_atom(Text, _, _, _, '`symbol_thread_handle`:')
    ->  Said = said
    ;   Said = Text
    ),
    check('after an attempt that was not built, the repair question is the last built attempt''s goals, what left the attempt open, and each fact changed since (2.62.0: through 2.61.0 none, as the old question still has it)',
          Said-Old, said-none).

%% (2.60.0) 2.59.0's fourth live run: the model called the new key
%% isTextAtom `none', which fits no role of a test, the parse refused it,
%% and the rounds stopped with the program open. A fact refused for its
%% roles is noted (knowledge_misfits/1), and its key is asked again with
%% the fact named; the stub model answers `none' first and a call after.
ir_facts_reask(Fs) :-
    knowledge_parse('fact(isTextAtom, none).', [isTextAtom-[test_call]], New0, _),
    knowledge_misfits(Mis0),
    knowledge:kn_keys_text([isTextAtom-[test_call, misfit(none)]], '', KT0),
    (   sub_atom(KT0, _, _, _, 'the fact given before, `none`, fits none of the meanings that fit here') -> Said0 = said ; Said0 = KT0 ),
    check('a fact that fits none of its roles is refused and noted, and the question of its key names it',
          New0-Mis0-Said0, []-[isTextAtom-none]-said),
    findall(F, ( member(F, Fs), F \= fact(get_thread, _) ), Fs1),
    append([fact(get_thread, helper), fact(symbol_thread_handle, call(integer(same(symbol)))),
            fact('thread_handle->info', value(bool(true))), fact('thread_handle->engine_id', value(same(symbol))),
            fact('GD->thread.highest_id', value(int(255))), fact('GD->thread.threads[]->status', none),
            fact('THREAD_STATUS_INVALID', value(bool(false)))], Fs1, Facts0),
    read_file_to_codes('coding/repo/fixtures/swipl_thread_create.c', Cs), atom_codes(CT, Cs),
    absolute_file_name('coding/repo/fixtures/swipl_options.c', Fx),
    option_spec([Fx], thread_create/3, Spec),
    Os = [defined(['O_PLMT']), spec(Spec), pred(thread_create), hosts([thread_create/2-th_create, thread_detach/1-th_detach])],
    scratch(Keep),
    assertz(reason_live_stub('fits none of the meanings that fit here', loop_facts, 'fact(isTextAtom, call(atom(same(symbol))))')),
    assertz(reason_live_stub('`isTextAtom`', loop_facts, 'fact(isTextAtom, none).')),
    nb_setval('$loop_facts_calls', 0), nb_setval('$loop_facts_why', []), nb_setval('$loop_facts_hist', []),
    catch(loop:loop_facts_rounds(reask260, [calls(4), keep(Keep)], 1, 1,
                                 ask(thread_create/3, pl_thread_create, [], CT, thread, [], ''),
                                 Cs, pl_thread_create, Os, Facts0, Facts, Result), E, ( Facts = [], Result = error(E) )),
    retractall(reason_live_stub(_, _, _)),
    nb_getval('$loop_facts_calls', Calls),
    (   memberchk(fact(isTextAtom, M), Facts) -> true ; M = none_given ),
    (   Result = program(_, _) -> RK = program ; RK = Result ),
    check('the key asked again with the fact named, and the second answer closes the program (2.60.0: through 2.59.0 the rounds stopped at the refused reply)',
          Calls-M-RK, 2-call(atom(same(symbol)))-program).

%% (2.59.0) 2.58.0's live run: the model called THREAD_STATUS_INVALID()
%% and symbol_thread_handle() gaps, and a gap in a condition read as if it
%% held, so every thread was no thread. A gap reads so the predicate goes
%% on where the other reading certainly raises; where a gap still leads to
%% a raise a goal does not want, the repair question names it.
ir_facts_gap_reading(Fs) :-
    findall(F, ( member(F, Fs), F \= fact(get_thread, _) ), Fs1),
    Base = [fact(get_thread, helper),
            fact('thread_handle->info', value(bool(true))),
            fact('thread_handle->engine_id', value(same(symbol))),
            fact('GD->thread.highest_id', value(int(255))),
            fact('GD->thread.threads[]->status', none),
            fact('THREAD_STATUS_INVALID', gap('a thread slot has a live flag, no status'))],
    append([fact(symbol_thread_handle, call(integer(same(symbol)))), fact(isTextAtom, call(atom(same(symbol))))|Base], Fs1, Fs2),
    ir_facts_program(Fs2, R2),
    (   R2 = program(P2, _)
    ->  findall(O-Out, ( member(O, [[inherit_from(1)], [inherit_from(main)], [inherit_from(nosuch)]]), ir_call(P2, true, _, O, [], _, Out) ), Outs2)
    ;   Outs2 = R2
    ),
    check('a gap in a condition reads so the predicate goes on, where reading it as held makes the branch certainly raise: THREAD_STATUS_INVALID() a gap, a thread that is there is no error (2.59.0: through 2.58.0 every thread read as invalid)',
          Outs2, [[inherit_from(1)]-succeeded, [inherit_from(main)]-succeeded,
                  [inherit_from(nosuch)]-raised_error(existence_error(thread, nosuch))]),
    %% the live run's other gap: a raise it makes that a goal does not want
    %% (its facts the live run's: a handle that is none has no info)
    findall(F, ( member(F, Base), F \= fact('thread_handle->info', _) ), Base3),
    append([fact(symbol_thread_handle, gap('thread ids are slot integers')), fact(isTextAtom, call(atom(same(symbol)))),
            fact('thread_handle->info', none)|Base3], Fs1, Fs3),
    ir_facts_program(Fs3, R3),
    (   R3 = program(P3, _) -> ir_call(P3, true, _, [inherit_from(main)], [], _, O3) ; O3 = R3 ),
    swipl_ir_dropped(Ds),
    G = 'findall(x, thread_create(true, _, [inherit_from(main)]), L)',
    loop:loop_made_unwanted(Ds, [25], [current('thread_create/3', 25, 'error(type_error(thread,main))'),
                                      required('thread_create/3', 25, 'answers([findall(x,thread_create(true,A,[inherit_from(main)]),[x])],"")')],
                            [g(25, G, x, y)], thread_create/3, Made),
    knowledge:kn_drops_text(Made, MT),
    (   sub_atom(MT, _, _, _, '`type_error(thread,_)`, where swipl does not'), sub_atom(MT, _, _, _, '`symbol_thread_handle` (given `gap(') -> Said = said ; Said = MT ),
    check('a gap that still leads to a raise a goal does not want is named in the repair question with the raise (symbol_thread_handle() a gap: main read as no thread)',
          O3-Made-Said,
          raised_error(type_error(thread, main))-[made(type_error(thread, '_'), [symbol_thread_handle-gap('thread ids are slot integers')])]-said),
    %% a value that decides a condition into a raise is named the same way
    findall(F, ( member(F, Base), F \= fact('THREAD_STATUS_INVALID', _) ), Base4),
    append([fact(symbol_thread_handle, call(integer(same(symbol)))), fact(isTextAtom, call(atom(same(symbol)))),
            fact('THREAD_STATUS_INVALID', value(bool(true)))|Base4], Fs1, Fs4),
    ir_facts_program(Fs4, R4),
    (   R4 = program(P4, _) -> ir_call(P4, true, _, [inherit_from(1)], [], _, O4) ; O4 = R4 ),
    swipl_ir_dropped(Ds4),
    G4 = 'findall(x, thread_create(true, _, [inherit_from(1)]), L)',
    loop:loop_made_unwanted(Ds4, [26], [current('thread_create/3', 26, 'error(existence_error(thread,1))'),
                                       required('thread_create/3', 26, 'answers([findall(x,thread_create(true,A,[inherit_from(1)]),[x])],"")')],
                            [g(26, G4, x, y)], thread_create/3, Made4),
    (   member(made(existence_error(thread, '_'), KMs4), Made4), memberchk('THREAD_STATUS_INVALID'-value(bool(true)), KMs4) -> N4 = named ; N4 = Made4 ),
    check('and so is a value that decides a condition into such a raise (THREAD_STATUS_INVALID() given true: every thread read as invalid)',
          O4-N4, raised_error(existence_error(thread, 1))-named).

%% (2.58.0) the live test of 2.57.0: get_thread() holds goto, so it was no
%% helper and inherit_from(nosuch) made a thread. Its gotos taken out, and
%% the knowledge base's facts for the names it reads, it is put in place.
ir_facts_goto(Fs) :-
    read_file_to_codes('coding/repo/fixtures/swipl_thread_create.c', Cs),
    c_function(Cs, get_thread, [defined(['O_PLMT'])], function(_, _, B0)),
    swipl_ir:si_ungoto(B0, B),
    (   swipl_ir:si_sub(B, goto(_)) -> G = goto_left ; swipl_ir:si_sub(B, label(_)) -> G = label_left ; G = none ),
    findall(F, swipl_ir:si_sub(B, while(id(F), _)), Ws),
    findall(x, swipl_ir:si_sub(B, call(id('PL_existence_error'), _)), Xs), length(Xs, NX),
    check('get_thread()''s gotos taken out: the label whose statements end in a return copied at its three gotos, the label gone back to a loop while its flag is set',
          G-Ws-NX, none-[again_from_symbol]-3),
    findall(F, ( member(F, Fs), F \= fact(get_thread, _) ), Fs1),
    append([fact(get_thread, helper),
            fact(symbol_thread_handle, call(integer(same(symbol)))),
            fact(isTextAtom, call(atom(same(symbol)))),
            fact('thread_handle->info', value(bool(true))),
            fact('THREAD_STATUS_INVALID', value(bool(false))),
            fact('thread_handle->engine_id', value(same(symbol))),
            fact('GD->thread.highest_id', value(int(255))),
            fact('GD->thread.threads[]->status', none)], Fs1, Fs2),
    ir_facts_program(Fs2, R),
    (   R = program(P, _) -> program_check(P, Es) ; P = none, Es = R ),
    findall(O-Out, ( member(O, [[inherit_from(nosuch)], [inherit_from(1)], [inherit_from(main)], [inherit_from(foo(1))]]),
                     ( P == none -> Out = none ; ir_call(P, true, _, O, [], _, Out) ) ), Outs),
    check('with get_thread a helper (its locals of two kinds terms, a getter''s output set where it holds, a table''s value kept by a condition, a type test of the core a call, a helper''s own variable its same(Name)): the program checked clean, and inherit_from as swipl''s (2.58.0: through 2.57.1 no existence error)',
          Es-Outs,
          []-[[inherit_from(nosuch)]-raised_error(existence_error(thread, nosuch)), [inherit_from(1)]-succeeded,
              [inherit_from(main)]-succeeded, [inherit_from(foo(1))]-raised_error(type_error(thread, foo(1)))]),
    ir_facts_fault(Fs2),
    ir_fault_pairs,
    ir_fault_triples,
    ir_fault_quads,
    ir_fault_values,
    ir_fault_consts.

%% (2.67.0) THE FAULT FINDER: the goals run in the reasoning's own
%% reference; a fact on the path to a wrong answer tried in the meanings
%% its roles allow
%% (2.69.0) two facts at once: a program whose goal answers as swipl's
%% only where a and b (or a and c) both say yes; a with yes and no b
%% given makes no program, and b is the key it leaves open
ir_pair_make(Facts, program(k, [function(k, [param(x, term)], pred, Body)])) :-
    memberchk(fact(a, A), Facts),
    (   memberchk(fact(c, C), Facts) -> true ; C = none ),
    (   A == yes, C == none -> memberchk(fact(b, B), Facts) ; B = none ),
    (   A == yes, ( B == yes ; B == maybe ; C == yes ) -> Body = [succeed] ; Body = [fail] ).
ir_pair_opened(Facts, b-[yes, no]) :-
    memberchk(fact(a, yes), Facts), \+ memberchk(fact(c, _), Facts), \+ memberchk(fact(b, _), Facts).
ir_pair_opened2(Facts, b-[yes, maybe, no]) :- ir_pair_opened(Facts, _).

ir_fault_pairs :-
    G = [g(1, 'k(1)')], Meas = [1-'answers([],"")'-'answers([k(1)],"")'],
    fault_search(ir_pair_make, [fact(a, no)], G, Meas, [a-[yes, no]], k/1, R1),
    fault_search(ir_pair_make, ir_pair_opened, [fact(a, no)], G, Meas, [a-[yes, no]], k/1, R2),
    fault_search(ir_pair_make, ir_pair_opened, [fact(a, no), fact(c, no)], G, Meas, [a-[yes, no], c-[yes, no]], k/1, R3),
    fault_search(ir_pair_make, ir_pair_opened2, [fact(a, no)], G, Meas, [a-[yes, no]], k/1, R4),
    fault_text(R4, T4),
    (   sub_atom(T4, _, _, _, '- `b`: each of `yes`, `maybe`, together with the meaning of `a` named here') -> W4 = said ; W4 = T4 ),
    check('the fault finder: a fix of two facts at once, a candidate and a meaning of the key it leaves open, or two suspects together (2.69.0: no single candidate, so none)',
          [R1, R2, R3],
          [fault([], [], [], [1]),
           fault([change(b, none, yes, [1]), change(a, no, yes, [1])], [], [1], [1]),
           fault([change(c, no, yes, [1]), change(a, no, yes, [1])], [], [1], [1])]),
    check('a pair whose second key has several meanings that fix the goals: the first key''s one meaning taken, the second a choice named with it (run L''s attempt 2)',
          R4-W4, fault([change(a, no, yes, [1])], [choice(b, [yes, maybe], [1], with(a))], [], [1])-said).

%% (2.71.0) three facts at once: a program whose goal answers as swipl's
%% only where a, b and c all say yes; d, where given, is another way for
%% c, and e a key that a and b given yes leave open
ir_triple_make(Facts, program(k, [function(k, [param(x, term)], pred, Body)])) :-
    findall(K-V, member(fact(K, V), Facts), KVs),
    (   memberchk(a-yes, KVs), memberchk(b-yes, KVs),
        ( memberchk(c-yes, KVs) ; memberchk(d-yes, KVs) ; memberchk(e-yes, KVs) )
    ->  Body = [succeed]
    ;   Body = [fail]
    ).
ir_triple_opened(Facts, e-[yes, no]) :-
    memberchk(fact(a, yes), Facts), memberchk(fact(b, yes), Facts), \+ memberchk(fact(e, _), Facts).

ir_fault_triples :-
    G = [g(1, 'k(1)')], Meas = [1-'answers([],"")'-'answers([k(1)],"")'],
    YN = [yes, no],
    fault_search(ir_triple_make, [fact(a, no), fact(b, no), fact(c, no)], G, Meas,
                 [a-YN, b-YN, c-YN], k/1, R1),
    fault_search(ir_triple_make, ir_triple_opened, [fact(a, no), fact(b, no)], G, Meas,
                 [a-YN, b-YN], k/1, R2),
    fault_search(ir_triple_make, [fact(a, no), fact(b, no), fact(c, no), fact(d, no)], G, Meas,
                 [a-YN, b-YN, c-YN, d-YN], k/1, R3),
    check('the fault finder: a fix of three facts at once, three suspects together or a pair and a meaning of the key it leaves open (2.71.0: no pair fixes it, so through 2.70.3 none)',
          [R1, R2],
          [fault([change(c, no, yes, [1]), change(b, no, yes, [1]), change(a, no, yes, [1])], [], [1], [1]),
           fault([change(e, none, yes, [1]), change(b, no, yes, [1]), change(a, no, yes, [1])], [], [1], [1])]),
    check('two triples that fix as much: none is taken, the knowledge base is asked as before',
          R3, fault([], [], [], [1])).

%% (2.82.0) a value read or compared is searched: a program whose goal
%% answers as swipl's only where `limit' is over 5 and under 9, compares
%% the sources make with 5 and 10; and a value read, `mode', that must be 1
ir_value_make(Facts, program(k, [function(k, [param(x, term)], pred, Body)])) :-
    (   memberchk(fact(limit, value(int(N))), Facts), integer(N),
        memberchk(fact(mode, value(int(M))), Facts), integer(M)
    ->  ( N > 5, N < 9, M =:= 1 -> Body = [succeed] ; Body = [fail] )
    ;   fail
    ).

ir_fault_values :-
    CT = 'static int\nf(term_t t)\n{ if ( limit > 5 && 10 <= limit )\n    return 1;\n  if ( -2 != limit ) return 0;\n  return limits < 7;\n}\n',
    fault_candidates(limit, [compare], CT, M1),
    fault_candidates(mode, [read], CT, M2),
    check('the candidates of a value compared: the integers the sources compare it with, one each side, and -1, 0 and 1 (2.82.0: none); of a value read the integers -1, 0 and 1 and the two truths',
          M1-M2, values([value(int(-3)), value(int(-2)), value(int(-1)), value(int(0)), value(int(1)), value(int(4)), value(int(5)), value(int(6)),
                         value(int(9)), value(int(10)), value(int(11))])
                 -values([value(int(0)), value(int(1)), value(int(-1)), value(bool(true)), value(bool(false))])),
    G = [g(1, 'k(1)')], Meas = [1-'answers([],"")'-'answers([k(1)],"")'],
    fault_search(ir_value_make, [fact(limit, value(int(0))), fact(mode, value(int(1)))], G, Meas,
                 [limit-M1], k/1, R1),
    fault_search(ir_value_make, [fact(limit, value(int(6))), fact(mode, value(int(0)))], G, Meas,
                 [mode-M2], k/1, R2),
    check('the fault finder: a value compared fixed by its one candidate that answers as swipl''s (6, one past the 5 the sources compare it with), and a value read by 1 (2.82.0: no candidate, so neither)',
          R1-R2, fault([change(limit, value(int(0)), value(int(6)), [1])], [], [1], [1])
                 -fault([change(mode, value(int(0)), value(int(1)), [1])], [], [1], [1])).

%% (2.88.0) a program whose goal answers as swipl's only where the fact
%% sep is the newline's code and mode the string "fast"
ir_const_make(Facts, program(k, [function(k, [param(x, term)], pred, Body)])) :-
    (   memberchk(fact(sep, value(int(N))), Facts), integer(N),
        memberchk(fact(mode, value(string(S))), Facts), string(S)
    ->  ( N =:= 10, atom_string(fast, S) -> Body = [succeed] ; Body = [fail] )
    ;   fail
    ).

ir_fault_consts :-
    CT = 'static int /* c == 3 */\nf(int c)\n{ if ( c == \'a\' || c >= 0x80 ) return 1; // c == 77\n  if ( sep == \'\\n\' || \'\\x7f\' == c || c != 017 ) return 2;\n  if ( strcmp(mode, "fast") == 0 || !strcmp("sl\\"ow", mode) ) return 3;\n  return 0;\n}\n',
    fault_candidates(c, [compare], CT, M1),
    fault_candidates(mode, [value], CT, M2),
    atom_string(fast, SF), atom_string('sl"ow', SS),
    check('(2.88.0) the candidates of a value compared read C''s constants: a char, an escape, hex, octal, none in a comment; of a value read, the strings a strcmp compares it with (2.87.0: decimal alone, no string)',
          M1-M2, values([value(int(-1)), value(int(0)), value(int(1)), value(int(14)), value(int(15)), value(int(16)), value(int(96)), value(int(97)), value(int(98)),
                         value(int(126)), value(int(127)), value(int(128)), value(int(129))])
                 -values([value(int(0)), value(int(1)), value(int(-1)), value(bool(true)), value(bool(false)), value(string(SF)), value(string(SS))])),
    fault_candidates(sep, [compare], CT, M3),
    G = [g(1, 'k(1)')], Meas = [1-'answers([],"")'-'answers([k(1)],"")'],
    fault_search(ir_const_make, [fact(sep, value(int(0))), fact(mode, value(string(SF)))], G, Meas,
                 [sep-M3], k/1, R1),
    fault_search(ir_const_make, [fact(sep, value(int(10))), fact(mode, value(string(SS)))], G, Meas,
                 [mode-M2], k/1, R2),
    check('(2.88.0) the fault finder: a value compared fixed by the code of the char constant \'\\n\', a value read by the string a strcmp names (2.87.0: neither a candidate)',
          R1-R2, fault([change(sep, value(int(0)), value(int(10)), [1])], [], [1], [1])
                 -fault([change(mode, value(string(SS)), value(string(SF)), [1])], [], [1], [1])).

%% (2.84.0) four facts at once: a program whose goal answers as swipl's
%% only where a, b, c and d all say yes; f, where given, is another way
%% for d
ir_quad_make(Facts, program(k, [function(k, [param(x, term)], pred, Body)])) :-
    findall(K-V, member(fact(K, V), Facts), KVs),
    (   memberchk(a-yes, KVs), memberchk(b-yes, KVs), memberchk(c-yes, KVs),
        ( memberchk(d-yes, KVs) ; memberchk(f-yes, KVs) )
    ->  Body = [succeed]
    ;   Body = [fail]
    ).

ir_fault_quads :-
    G = [g(1, 'k(1)')], Meas = [1-'answers([],"")'-'answers([k(1)],"")'],
    YN = [yes, no],
    fault_search(ir_quad_make, [fact(a, no), fact(b, no), fact(c, no), fact(d, no)], G, Meas,
                 [a-YN, b-YN, c-YN, d-YN], k/1, R1),
    fault_search(ir_quad_make, [fact(a, no), fact(b, no), fact(c, no), fact(d, no), fact(f, no)], G, Meas,
                 [a-YN, b-YN, c-YN, d-YN, f-YN], k/1, R2),
    check('the fault finder: a fix of four facts at once, where no triple fixes it (2.84.0: through 2.83.0 none); two quadruples that fix as much: none taken',
          R1-R2,
          fault([change(d, no, yes, [1]), change(c, no, yes, [1]), change(b, no, yes, [1]), change(a, no, yes, [1])], [], [1], [1])
          -fault([], [], [], [1])).

ir_fault_make(Facts, P) :-
    ir_facts_program(Facts, R), R = program(P, _), program_check(P, []).

ir_fault_case(Fs2, K, Bad, Goals, Req, Res) :-
    ir_fault_case(Fs2, K, Bad, Goals, Req, [], Res).

%% Over: Id-Text, a measure the target answered otherwise than the reference
ir_fault_case(Fs2, K, Bad, Goals, Req, Over, Res) :-
    findall(F, ( member(F, Fs2), F \= fact(K, _) ), Fs3), Facts = [fact(K, Bad)|Fs3],
    ir_fault_make(Facts, P0),
    swipl_ir_dropped(Notes), swipl_ir_roles(Roles),
    fault_goals(P0, thread_create/3, Goals, O0),
    %% the target answers as the reference does (the measure), swipl as Req
    findall(Id-C-R, ( member(Id-O, O0), ( memberchk(Id-C, Over) -> true ; ir_fault_text(O, C) ), memberchk(Id-R, Req) ), Meas),
    findall(Rq-O, ( member(Id-O, O0), memberchk(Id-R, Req), fault_kind(R, Rq), \+ fault_same(O, Rq) ), Wrong),
    fault_suspects(Notes, [], Wrong, [], Keys),
    read_file_to_codes('coding/repo/fixtures/swipl_thread_create.c', Cs), atom_codes(CT, Cs),
    findall(Kx-Ms, ( member(Kx, Keys), memberchk(Kx-Rs, Roles), fault_candidates(Kx, Rs, CT, Ms), Ms \== [] ), Sus),
    fault_search(ir_fault_make, Facts, Goals, Meas, Sus, thread_create/3, Res).

ir_fault_text(raised(E), T) :- !, format(atom(T), '~q', [error(E)]).
ir_fault_text(succeeded, 'answers([x],"")') :- !.
ir_fault_text(failed, 'answers([],"")') :- !.
ir_fault_text(_, unknown).

ir_facts_fault(Fs2) :-
    Goals = [g(1, 'thread_create(true, _, [inherit_from(nosuch)])'), g(2, 'thread_create(true, _, [inherit_from(1)])'),
             g(3, 'findall(x, thread_create(true, _, [inherit_from(main)]), L)'), g(4, 'thread_create(true, _, [inherit_from(foo(1))])'),
             g(5, 'thread_create(true, _, [alias(main)])')],
    Req = [1-'error(existence_error(thread,nosuch))', 2-'answers([x],"")', 3-'answers([x],"")',
           4-'error(type_error(thread,foo(1)))', 5-'error(permission_error(create,thread,main))'],
    ir_fault_case(Fs2, 'THREAD_STATUS_INVALID', value(bool(true)), Goals, Req, R1),
    (   R1 = fault([change(K1, O1, N1, F1)], [], _, T1) -> W1 = K1-O1-N1-F1-T1 ; W1 = R1 ),
    check('the fault finder: a test given true makes every thread number no thread; its one meaning that answers the goals as swipl''s, false, is taken, and no model is asked (2.67.0)',
          W1, 'THREAD_STATUS_INVALID'-value(bool(true))-value(bool(false))-[2, 3]-[2, 3]),
    ir_fault_case(Fs2, isTextAtom, value(bool(false)), Goals, Req, R2),
    (   R2 = fault([], [choice(K2, Ms2, F2)], _, T2), memberchk(call(atom(same(symbol))), Ms2), memberchk(value(bool(true)), Ms2),
        \+ memberchk(value(bool(false)), Ms2), \+ memberchk(call(integer(same(symbol))), Ms2)
    ->  W2 = K2-F2-T2 ; W2 = R2 ),
    check('run J''s `isTextAtom` false: every meaning that is true of an atom answers the goals as swipl''s, so the reasoning takes none and names them as a choice for the knowledge base (2.67.0)',
          W2, isTextAtom-[1, 3]-[1, 3]),
    %% calibration: a goal the target answered otherwise than the reference
    %% is no target
    ir_fault_case(Fs2, 'THREAD_STATUS_INVALID', value(bool(true)), Goals, Req, [2-'answers([x],"")'], R3),
    ( R3 = fault([change(_, _, _, F3)], [], _, T3) -> W3 = F3-T3 ; W3 = R3 ),
    check('a goal the target answered otherwise than the reference is no target: the reference reproduces only the others',
          W3, [3]-[3]),
    %% the guard: a meaning that makes a goal answered as swipl's answer
    %% otherwise is not taken
    append(Goals, [g(6, 'thread_create(true, _, [inherit_from(1)])')], Goals6),
    append(Req, [6-'error(existence_error(thread,1))'], Req6),
    ir_fault_case(Fs2, 'THREAD_STATUS_INVALID', value(bool(true)), Goals6, Req6, R4),
    check('a meaning that fixes the targets but makes a goal that answered as swipl''s answer otherwise is not taken (goal 6, swipl''s answer made up for the check)',
          R4, fault([], [], [], [2, 3])),
    %% the loop asks the knowledge base no repair question where the
    %% reference fixed every goal the question would name
    T = fault_check, retractall(loop_row(T, _, _, _)),
    assertz(loop_row(T, 1, chosen, config([]))),
    assertz(loop_row(T, 2, tested(1), results(measured, [2, 3], [], [], none))),
    ( loop:loop_fault_all_fixed(T, 2, fault([change(k, a, b, [2, 3])], [], [2, 3], [2, 3])) -> A1 = asked_none ; A1 = asked ),
    ( loop:loop_fault_all_fixed(T, 2, fault([change(k, a, b, [2])], [], [2], [2, 3])) -> A2 = asked_none ; A2 = asked ),
    ( loop:loop_fault_all_fixed(T, 2, fault([], [choice(k, [a, b], [2, 3])], [], [2, 3])) -> A3 = asked_none ; A3 = asked ),
    retractall(loop_row(T, _, _, _)),
    check('no repair question where the reference''s changes fix every goal that differs; one where a goal is left, or where a choice is the knowledge base''s',
          [A1, A2, A3], [asked_none, asked, asked]),
    fault_text(R2, Tx),
    (   sub_atom(Tx, _, _, _, '# What the reasoning found in its own reference'), sub_atom(Tx, _, _, _, '`call(atom(same(symbol)))`') -> TW = said ; TW = Tx ),
    check('the choice in the question', TW, said),
    findall(O, ( member(G, ['thread_create(true, _, [alias(main)]), true', 'findall(I, (thread_create(true, I, []), sleep(0.1)), L)', 'thread_join(1, _)']),
                 ir_fault_make(Fs2, P), fault_outcome(P, thread_create/3, G, O) ), Os),
    check('a goal in the reference: a conjunction, findall/3 and sleep/1 run, any other goal unknown',
          Os, [raised(permission_error(create, thread, main)), succeeded, unknown]),
    %% (2.69.0) a lesson's correction checked in the reference: put back
    %% alone, its old meaning moves goals of its cycle (helped), none of
    %% them though every one is answered (not shown: the register drops
    %% it), or a goal is unknown there (kept)
    findall(V, ( member(Ids-Gs-Fx, [[1, 2, 3, 4, 5]-Goals-wrong(i, 'THREAD_STATUS_INVALID', value(bool(true)), value(bool(false))),
                                    [1, 2, 3, 4, 5]-Goals-wrong(i, nosuch_key, gap(w), x),
                                    [9]-[g(9, 'thread_join(1, _)')|Goals]-wrong(i, nosuch_key, gap(w), x)]),
                 loop:loop_fix_shown(ir_fault_make, Fs2, Gs, thread_create/3, Ids, Fx, V) ), FVs),
    check('a lesson''s correction put back alone in the reference: it moves the goals it fixed, or none though each is answered (not kept), or a goal is unknown there (kept) (2.69.0: every correction was kept)',
          FVs, [helped([2, 3]), not_shown, unknown]),
    %% (2.68.0) a program error of the reference is the target's of that
    %% name: the Cicili writer's cocolog_error, the Cocolog writer's
    %% program_error
    fault_kind('error(cocolog_error(\'term_kind: the program read a term of another kind\'))', PK1),
    fault_kind('error(program_error(term_kind))', PK2),
    fault_outcome(program(k, [function(k, [param(x, term), param(y, term), param(z, term)], pred, [assign(i, int_value(var(x))), succeed])]), k/3, 'k(a, _, _)', PK0),
    findall(Y, ( member(Y, [PK1, PK2, raised(existence_error(thread, main))]), fault_same(PK0, Y) ), PKs),
    check('a program error of the reference is the target''s of that name, either writer''s, and no other raise (2.68.0)',
          PK0-PKs, raised(program(term_kind))-[PK1, PK2]).

%% (2.66.0) run K: a helper split around the sibling's call: what its part
%% after the call reads of the assignments left before it is copied there
ir_facts_split :-
    Ss = [assign(a, var(x)),
          if(var(c), [assign(s, var(a)), assign(flag, int(1)), assign(h, host(f, [])),
                      while(var(flag), [assign(flag, int(0)), assign(r, var(sib2)), assign(r2, var(s)), assign(r3, var(h))])], [])],
    swipl_ir:si_split(Ss, [sib2], A, B),
    check('the part after the call: the assignments it reads copied first, in their order, at each level, and those they read (one that calls the target not copied)',
          B, [assign(a, var(x)), if(var(c), [assign(s, var(a)), assign(flag, int(1)),
                                          while(var(flag), [assign(flag, int(0)), assign(r, var(sib2)), assign(r2, var(s)), assign(r3, var(h))])], [])]),
    check('the part before the call unchanged', A,
          [assign(a, var(x)), if(var(c), [assign(s, var(a)), assign(flag, int(1)), assign(h, host(f, []))], [])]).

%% (2.58.0) the live test of 2.57.0: a table swipl's start-up puts entries in
%% starts with them (threadTable holds `main' from PL_initialise() on)
ir_facts_startup(Fs) :-
    swipl_startup_texts(STs),
    read_file_to_codes('coding/repo/fixtures/swipl_thread_create.c', Cs), atom_codes(CT, Cs),
    append(STs, [CT], All),
    swipl_startup_entries(All, ['O_PLMT'], Es),
    check('swipl''s start-up read: a call in PL_initialise() of a function that puts its parameter in a table as the key, an ATOM_ in its place, is an entry the table starts with',
          Es, [threadTable-e(main, 'PL_initialise', 'aliasThread(PL_thread_self(), ATOM_thread, ATOM_main);')]),
    findall(F, ( member(F, Fs), F \= fact(threadTable, _) ), Fs1),
    Fs2 = [fact(threadTable, state(thread_table, string, int, []))|Fs1],
    absolute_file_name('coding/repo/fixtures/swipl_options.c', Fx),
    option_spec([Fx], thread_create/3, Spec),
    swipl_program(Cs, pl_thread_create,
                  [defined(['O_PLMT']), spec(Spec), facts(Fs2), pred(thread_create),
                   hosts([thread_create/2-th_create, thread_detach/1-th_detach]), startup(Es)], _),
    swipl_ir_roles(Roles),
    loop:loop_facts_misfit(Fs2, Roles, Mis),
    (   memberchk(threadTable-Rs, Roles), forall(member(R, Rs), swipl_role_fits(R, state(t, string, int, ["main"-1]))) -> Main = fits ; Main = refused ),
    (   memberchk(threadTable-Rs2, Roles) -> knowledge:kn_keys_text([threadTable-Rs2], CT, KT) ; KT = '' ),
    (   sub_atom(KT, _, _, _, 'start-up puts these keys in it before any goal: `main`') -> Said = said ; Said = KT ),
    check('a state of that table whose Init lacks the entry fits none of its roles and is asked again, its question naming the entry and the start-up''s call; one that holds it fits (2.58.0: through 2.57.1 the live run''s empty table made a thread named main)',
          Mis-Main-Said, [threadTable]-fits-said),
    %% (2.66.0) run K: the facts gave `main' 0, Cocolog's own number, and
    %% get_thread()'s `i < 1' made it no thread
    swipl_startup_values(All, ['O_PLMT'], Vs),
    swipl_program(Cs, pl_thread_create,
                  [defined(['O_PLMT']), spec(Spec), facts(Fs2), pred(thread_create),
                   hosts([thread_create/2-th_create, thread_detach/1-th_detach]), startup(Es), startup_values(Vs)], _),
    swipl_ir_roles(Roles3),
    (   memberchk(threadTable-Rs3, Roles3),
        forall(member(R3, Rs3), swipl_role_fits(R3, state(t, string, int, ["main"-1]))),
        \+ forall(member(R3, Rs3), swipl_role_fits(R3, state(t, string, int, [[109, 97, 105, 110]-0])))
    ->  Num = held ; Num = refused ),
    (   memberchk(threadTable-Rs4, Roles3) -> knowledge:kn_keys_text([threadTable-Rs4], CT, KT4) ; KT4 = '' ),
    (   sub_atom(KT4, _, _, _, 'puts `main` in it with the number 1') -> Said4 = said ; Said4 = KT4 ),
    check('the value an entry starts with where the API knows the start-up''s call (PL_thread_self() is thread 1): a state that gives it another number is asked again, its question naming the number (2.66.0: run K''s `main` 0)',
          Vs-Num-Said4, [threadTable-v(main, 1)]-held-said),
    absolute_file_name('coding/repo/fixtures/swipl_thread_create.c', TCF),
    loop:loop_startup([TCF], ['O_PLMT'], [], Os5),
    ( memberchk(startup_values(V5), Os5) -> true ; V5 = none ),
    check('the loop''s translation takes the values with the entries', V5, [threadTable-v(main, 1)]).

%% (2.47.0) the gap the live runs of 2.46.0 left: facts that keep the
%% program open with no key named, or that keep out a raise a goal wants
ir_facts_gap(Fs) :-
    %% a fact that gives no value where swipl's C reads one
    findall(F, ( member(F, Fs), F \= fact('thread_handle->symbol', _) ), Fs1),
    ir_facts_program([fact('thread_handle->symbol', none)|Fs1], RS),
    (   RS = open(_, OS) -> loop:loop_facts_unusable_keys(OS, SKs), findall(O, member(open(_, fact, O), OS), SOs) ; SKs = RS, SOs = [] ),
    check('a fact that gives no value where swipl''s C reads one names its key and the fact, which the loop asks again (2.47.0: the field''s bare name through 2.46.0)',
          SKs-SOs, ['thread_handle->symbol']-[['thread_handle->symbol', given(none)]]),
    %% the C lines a struct's field is asked with
    read_file_to_codes('coding/repo/fixtures/swipl_thread_create.c', Cs), atom_codes(CT, Cs),
    knowledge:kn_keys_text(['thread_handle->symbol', 'PL_thread_info_t->symbol'], CT, KT),
    atomic_list_concat(KLs, '\n', KT),
    findall(W, ( member(L, KLs), ( sub_atom(L, _, _, _, 'th->symbol') -> W = th ; sub_atom(L, _, _, _, 'info->symbol') -> W = info ; W = none ) ), KWs),
    check('a struct''s field is asked with the lines of variables of that struct''s type (th->symbol, info->symbol), not every field of its name',
          KWs, [th, info]),
    %% the raises a fact keeps out: noted, matched to the goal that wants it
    findall(F, ( member(F, Fs), F \= fact(threadTable, _) ), Fs2),
    ir_facts_program([fact(threadTable, none)|Fs2], _),
    swipl_ir_dropped(Ds),
    findall(S-Ks, ( member(dropped(Ss, KMs), Ds), member(S, Ss), functor(S, permission_error, 3), findall(K, member(K-_, KMs), Ks) ), SKs2),
    G = (thread_create(sleep(1), _, [alias(a1)]), thread_create(true, _, [alias(a1)])),
    findall(S, ( member(S-_, SKs2), loop:loop_formal_fits(S, permission_error(create, thread, a1), G, thread_create/3) ), Fit),
    check('a raise the facts decide away is noted with its condition''s facts (the alias check''s, and the cleaning check''s, its culprit the goal argument), and a goal''s wanted error fits the one its call can make',
          SKs2-Fit,
          [permission_error(create, thread, arg(1))-['CLN_NORMAL', 'GD->cleaning', 'GD->thread.enabled'],
           permission_error(create, thread, '_')-[queueTable, threadTable]]
          -[permission_error(create, thread, '_')]),
    %% as the loop finds them: the goals the last attempt answered otherwise,
    %% their required answers as the measure keeps them
    loop:loop_drops_wanted(Ds, [21, 22],
                           [required('thread_create/3', 21, 'error(permission_error(create,thread,main))'),
                            required('thread_create/3', 22, 'error(permission_error(create,thread,a1))')],
                           [g(21, 'thread_create(true, _, [alias(main)])', x, y),
                            g(22, 'thread_create(sleep(1), _, [alias(a1)]), thread_create(true, _, [alias(a1)])', x, y)],
                           thread_create/3, Drops),
    findall(S-Ks, ( member(drop(S, KMs), Drops), findall(K, member(K-_, KMs), Ks) ), DKs),
    check('the loop finds them from the goals that still differ: the alias check''s raise, and not the cleaning check''s',
          DKs, [permission_error(create, thread, '_')-[queueTable, threadTable]]),
    knowledge:kn_drops_text([drop(permission_error(create, thread, '_'), [queueTable-none, threadTable-none])], DT),
    (   sub_atom(DT, _, _, _, '`permission_error(create,thread,_)`'), sub_atom(DT, _, _, _, '`threadTable` (given `none`)') -> DW = said ; DW = DT ),
    check('the repair question names the raise and the facts that keep it out', DW, said),
    %% a branch of `?:' the facts decide away reads no fact
    findall(F, ( member(F, Fs), F \= fact('thread_handle->alias', _), F \= fact('thread_handle->symbol', _) ), Fs3),
    ir_facts_program([fact('thread_handle->alias', none), fact('thread_handle->symbol', value(sibling(2)))|Fs3], RT3),
    (   RT3 = program(_, _) -> T3 = program ; RT3 = open(_, O3) -> T3 = O3 ; T3 = RT3 ),
    check('a `?:'' whose condition the facts decide reads the branch it takes alone (th->alias `none'': th->symbol)', T3, program),
    %% an atom's text that is no string: open for a type, its key named
    T6 = 'static foreign_t\npl_x(term_t t)\n{ thread_handle *th = create_thread_handle(0);\n\n  return PL_unify_atom(t, th->symbol);\n}\n',
    swipl_program(T6, pl_x, [facts([fact(create_thread_handle, sibling), fact(thread_handle, none),
                                    fact('thread_handle->symbol', value(bool(false)))]), pred(x)], R6),
    (   R6 = open(_, O6) -> loop:loop_facts_unusable_keys(O6, K6) ; K6 = R6 ),
    check('PL_unify_atom() of a value that is no text: open for a type, its key named (through 2.46.0 t_atom(bool(false)), a program no check passes)',
          K6, ['thread_handle->symbol']),
    %% a call fact: `=' the IR's unify; a predicate the module does not
    %% serve names its key
    findall(F, ( member(F, Fs), F \= fact(unify_thread_id, _) ), Fs7),
    ir_facts_program([fact(unify_thread_id, call(arg(2) = sibling(2)))|Fs7], R7),
    (   R7 = program(program(_, D7), _), last(D7, function(_, _, _, B7)),
        once(loop:loop_sub_term(B7, unify(var(id), var(sib2)))) -> W7 = unify ; W7 = R7 ),
    ir_facts_program([fact(unify_thread_id, call(no_such_pred(arg(2))))|Fs7], R8),
    (   R8 = open(_, O8) -> loop:loop_facts_unusable_keys(O8, K8) ; K8 = R8 ),
    check('a call fact of `='' is the IR''s unify; a call of a predicate the module does not serve opens for that fact, its key named (through 2.46.0 host_missing, no key)',
          W7-K8, unify-[unify_thread_id]),
    %% a table's first entries written as the meanings write a value
    knowledge_parse('fact(threadTable, state(aliases, string, int, [string("main")-int(1)])).', [threadTable], TF9, TR9),
    findall(F, ( member(F, Fs), F \= fact(threadTable, _) ), Fs9),
    append(TF9, Fs9, Fs9a),
    ir_facts_program(Fs9a, R9),
    (   R9 = program(program(_, D9), _), memberchk(table(aliases, string, int, I9), D9) -> true ; I9 = R9 ),
    atom_string(main, S9),
    check('a table''s first entry written as a value is (string("main")-int(1)): read, and the table starts with it',
          TR9-I9, 0-[S9-1]),
    %% a helper called a gap keeps out what it raises
    findall(F, ( member(F, Fs), F \= fact(aliasThread, _) ), Fs4),
    ir_facts_program([fact(aliasThread, gap('no aliases'))|Fs4], RP4),
    read_file_to_codes('coding/repo/fixtures/swipl_thread_create.c', C4s), atom_codes(T4, C4s),
    loop:loop_gap_raises(T4, [defined(['O_PLMT'])], RP4, GDs),
    loop:loop_drops_wanted(GDs, [22], [required('thread_create/3', 22, 'error(permission_error(create,thread,a1))')],
                           [g(22, 'thread_create(sleep(1), _, [alias(a1)]), thread_create(true, _, [alias(a1)])', x, y)],
                           thread_create/3, GDrops),
    findall(K, ( member(drop(_, KMs4), GDrops), member(K-_, KMs4) ), GKs),
    check('a helper the facts call a gap keeps out what its own C raises: aliasThread, named for the goal that wants its raise',
          GKs, [aliasThread]),
    %% a repair that uncovers the next fact keeping a raise out asks again
    loop:loop_drops_new([drop(permission_error(create, '_', '_'), [aliasThread-gap(w)]),
                         drop(permission_error(create, thread, '_'), [queueTable-none, threadTable-none])],
                        [aliasThread-gap(w)], New10),
    findall(K, ( member(drop(_, KMs10), New10), member(K-_, KMs10) ), K10),
    check('after a repair, the facts that keep a wanted raise out and that no question of the attempt named are asked again (aliasThread named: its table now)',
          K10, [queueTable, threadTable]),
    %% the reasons a round asks a key with, kept for the attempt
    loop:loop_facts_ask_roles(['thread_handle->alias', 'thread_handle->symbol', threadTable],
                              ['thread_handle->alias'-[test], threadTable-[test]],
                              [open(1, fact, ['thread_handle->symbol', given(none)])],
                              ['thread_handle->alias'-typed(term, bool(false))], KRs5, Why5),
    check('a key is asked with the reason its fact was refused, this round''s or an earlier one''s, and the reasons are kept for the attempt',
          KRs5-Why5,
          ['thread_handle->alias'-[test, typed(term, bool(false))], 'thread_handle->symbol'-[refused(none)], threadTable-[test]]
          -['thread_handle->alias'-typed(term, bool(false)), 'thread_handle->symbol'-refused(none)]).

ir_facts_binds(Fs) :-
    read_file_to_codes('coding/repo/fixtures/swipl_thread_create.c', Cs),
    absolute_file_name('coding/repo/fixtures/swipl_options.c', Fx),
    option_spec([Fx], thread_create/3, Spec),
    Os = [defined(['O_PLMT']), spec(Spec), pred(thread_create), hosts([thread_create/2-th_create, thread_detach/1-th_detach])],
    swipl_program(Cs, pl_thread_create, [facts(Fs), binds(check)|Os], R0),
    exclude([F]>>memberchk(F, [fact(unify_thread_id, _)]), Fs, Fs1),
    Fs2 = [fact(unify_thread_id, sibling)|Fs1],
    swipl_program(Cs, pl_thread_create, [facts(Fs2), binds(check)|Os], R1),
    swipl_ir_roles(Ro1),
    findall(K-binds(P), ( member(K-Rs, Ro1), memberchk(binds(P), Rs) ), Bs),
    ( R0 = program(_, _) -> W0 = program ; W0 = R0 ),
    check('an argument swipl''s C binds through a helper (unify_thread_id), left unbound where the facts call the helper the sibling''s work and its head gives a fresh variable: no program, the helper and the sibling noted',
          W0-R1-Bs, program-open([], [open(0, unbound, [id, unify_thread_id])])-[sibling-binds(id), unify_thread_id-binds(id)]),
    exclude([F]>>memberchk(F, [fact(sibling, _)]), Fs2, Fs3),
    swipl_program(Cs, pl_thread_create, [facts([fact(sibling, thread_create(arg(1), arg(2)))|Fs3]), binds(check)|Os], R2),
    loop_facts_settle(R1, Cs, pl_thread_create, Os, Fs2, R3),
    ( R2 = program(_, _) -> W2 = program ; W2 = R2 ), ( R3 = program(_, _) -> W3 = program ; W3 = R3 ),
    ( swipl_role_fits(binds(id), none) -> BN = fits ; BN = refused ),
    check('a head that passes the argument binds it (a program); where nothing more is asked the program is the facts'' all the same; none is no meaning of a function an argument is bound through',
          W2-W3-BN, program-program-refused),
    atom_codes(CT, Cs),
    knowledge_prompt(ask(thread_create/3, pl_thread_create, [sibling-[binds(id)], unify_thread_id-[test_call, binds(id)]], CT, thread, [], ''), _, U),
    findall(H, ( member(H, ['(swipl''s C binds the predicate''s argument `id`, and with the facts given nothing does: a head that passes it, `arg(I)`, binds it',
                            'swipl''s C binds the predicate''s argument `id` through it, and with the facts given nothing does: keep that binding']),
                 \+ sub_atom(U, _, _, _, H) ), HM),
    check('the prompt says the binding to keep, at the sibling''s head and at the helper', HM, []).

ir_stmt_word(assign(o, new_record(_)), record) :- !.
ir_stmt_word(if(unary(not, t_is(callable, _)), _, _), callable) :- !.
ir_stmt_word(if(unary(not, call(options, _)), _, _), options) :- !.
ir_stmt_word(if(binary(and, field(_, has_at_exit), _), _, _), at_exit) :- !.
ir_stmt_word(if(binary(and, unary(not, t_is(var, _)), _), _, _), id) :- !.
ir_stmt_word(if(field(_, has_alias), [if(table_has(_, _), _, _)], []), alias_taken) :- !.
ir_stmt_word(assign(_, t_var), fresh) :- !.
ir_stmt_word(if(unary(not, host(th_create, _)), _, _), sibling) :- !.
ir_stmt_word(if(field(_, has_alias), [table_put(_, _, _)], []), alias_put) :- !.
ir_stmt_word(if(field(_, has_alias), [assign(_, _)], [assign(_, _)]), name) :- !.
ir_stmt_word(if(unary(not, unify(_, _)), _, _), unify) :- !.
ir_stmt_word(if(binary(ne, field(_, detached), int(0)), _, _), detach) :- !.
ir_stmt_word(succeed, succeed) :- !.
ir_stmt_word(S, other(S)).

%% ---- the loop's own rules (2.30.1): no build, no model --------------------------
%%
%% What the live run on postfix operators taught the loop: an edit of a
%% Cicili file must keep its brackets as they were (a reply cut at its
%% limit left seven open); a goal is of one part of the work, asked with
%% the part unbound (asked with it bound, every goal was `declare', and
%% four attempts got the reader's goals with the declarations' places);
%% the first part in the plan's order with a goal that differs is the
%% attempt's.

%% (2.79.0) the notes piece: not needed where the change adds no file a
%% session must find; a row in the map of where things are where it does
notes_piece :-
    section('the finalizing notes piece (CLAUDE.md)'),
    findall(S-W, ( member(S, [['M\tmodules/thread/thread.cicili', 'A\ttest/files/t.pl'],
                              ['A\tlib/swipl/x.pl', 'M\tlib/swipl/README.md', 'A\ttutorials/library/60-x.pl'],
                              ['A\tmodules/foo/foo.cicili', 'A\tmodules/foo/build.sh'],
                              ['A\tlib/new-piece.cicili']]),
                   ( loop_piece_unneeded(notes, [], S, [], _) -> W = not_needed ; W = needed ) ), Ws),
    findall(W, member(_-W, Ws), Ws1),
    check('a test, a lesson or a carried file of swipl''s is no file to find: no note; a module or a piece of lib/ is one',
          Ws1, [not_needed, not_needed, needed, needed]),
    ( loop_piece_changed('test/files/', ['STATUS.md', 'test/files/t.pl']) -> SF = done ; SF = open ),
    check('the file swipl also runs: done where the commit adds test/files/SLUG.pl, which the loop writes at every attempt',
          SF, done),
    T0 = '# x\n\n## Where things are\n\n| path | what |\n|---|---|\n| `a.cicili` | the root |\n| `modules/` | the modules |\n\n**A feature** after it.\n',
    loop_notes_rows(T0, ['modules/foo/', 'a.cicili'], 'foo/1', '3.0.1', T1),
    atomic_list_concat(L1, '\n', T1),
    ( nth1(I, L1, '| `modules/foo/` | added for foo/1 by the reasoning''s loop (STATUS.md, 3.0.1) |') -> true ; I = none ),
    ( nth1(J, L1, '**A feature** after it.') -> true ; J = none ),
    check('a row for the new module''s directory after the map''s last row, none for a path the map names',
          I-J, 9-11),
    loop_notes_rows('# y\n', ['library/z.pl'], it, 'no version', T2),
    check('no map: one made at the end of the file',
          T2, '# y\n\n## Where things are\n\n| path | what |\n|---|---|\n| `library/z.pl` | added for it by the reasoning''s loop (STATUS.md) |\n'),
    %% the writer over a worktree: a commit that adds a module's two files
    scratch(D),
    format(atom(Mk), 'cd ''~w'' && git init -q && printf ''# n\\n\\n## Where things are\\n\\n| path | what |\\n|---|---|\\n| `x` | y |\\n'' > CLAUDE.md && git add -A && git -c user.name=t -c user.email=t@t commit -q -m base && git rev-parse HEAD && mkdir -p modules/foo && echo a > modules/foo/foo.cicili && echo b > modules/foo/build.sh && mkdir -p test && echo c > test/x.pl && git add -A && git -c user.name=t -c user.email=t@t commit -q -m two', [D]),
    proc_run(Mk, 60000, MO, _),
    atom_codes(MA, MO), atomic_list_concat([Base|_], '\n', MA),
    Task = notes279,
    assertz(loop_row(Task, 1, planned, plan(engine, [], [rule(notes, 'CLAUDE.md', x, y)], [], s, []))),
    ( catch(loop_notes_write(Task, D, [base(Base)], 'foo/1', '3.0.1', Fs), E, (print_message(error, E), fail)) -> true ; Fs = failed ),
    retractall(loop_row(Task, _, _, _)),
    format(atom(CF), '~w/CLAUDE.md', [D]),
    read_file_to_codes(CF, CCs), atom_codes(CA, CCs),
    atomic_list_concat(CLs, '\n', CA), include([L]>>sub_atom(L, 0, 1, _, '|'), CLs, CRows),
    ( CRows = [_, _, '| `x` | y |', '| `modules/foo/` | added for foo/1 by the reasoning''s loop (STATUS.md, 3.0.1) |'] -> Row = written ; Row = CRows ),
    check('the writer: the module''s directory one row in CLAUDE.md''s map, a test none, and the file named for the commit',
          Fs-Row, ['CLAUDE.md']-written),
    format(atom(Rm), 'rm -rf ''~w''', [D]),
    proc_run(Rm, 60000, _, _).

%% (2.80.0) a loop whose model writes the code's edits runs as a project:
%% the charter, the breakdown and the plans, and its attempts after the
%% first work by the cycles' pieces
model_frame :-
    section('the project frame of a loop whose model writes the edits'),
    findall(S-X, ( member(S, [specified, charter, planned, wbs, plans]), loop_next(mf, [], S, X) ), Ns1),
    findall(S-X, ( member(S, [planned, written]), loop_next(mf, [kind(k)], S, X) ), Ns2),
    check('no knowledge(facts): the charter after the specification, the breakdown and the plans after the plan (a kind''s after its writers)',
          Ns1-Ns2, [specified-charter, charter-planned, planned-wbs, wbs-plans, plans-patched(1)]-[planned-written, written-wbs]),
    T = mf280,
    retractall(loop_row(T, _, _, _)),
    assertz(loop_row(T, 1, wbs, wbs(node('0', item, [1, 2, 3, 4, 5], [])))),
    assertz(loop_row(T, 2, cycle(2), cycle('2', 'the goals that raise', [3, 4], tree, schedule(2, [])))),
    loop_prompt_goals(T, 2, [], [], ctx([], []), [1, 3, 5], [place(a, b)], A2, P2, F2, X2),
    ( sub_atom(X2, _, _, _, '`2` the goals that raise, 2 goals'), sub_atom(X2, _, _, _, 'Its 1 goal(s) below are of the 3 that still differ') -> S2 = said ; S2 = X2 ),
    loop_prompt_goals(T, 1, [], [], ctx([], []), [1, 3, 5], [place(a, b)], A1, _, _, X1),
    loop_prompt_goals(T, 3, [], [], ctx([], []), [1, 3, 5], [place(a, b)], A3, _, _, _),
    retractall(loop_row(T, _, _, _)),
    check('with a breakdown: attempt 1 names every goal that differs; a cycle''s attempt its pieces'' goals, named in a sentence; no focus row',
          A1-X1-A2-P2-F2-S2-A3, [1, 3, 5]-''-[3]-[place(a, b)]-none-said-[1, 3, 5]),
    assertz(loop_row(T, 1, specified, spec(f, 2, 0, [1, 2], x))),
    loop_prompt_goals(T, 2, [part(write, [place(c, d)], plan1), part(declare, [place(e, f)], plan2)],
                      [g(1, 'write(a)', x, y), g(2, 'op(1, xfx, a)', x, y)], ctx([], []), [1, 2], [place(a, b)], A4, _, F4, _),
    retractall(loop_row(T, _, _, _)),
    check('with no breakdown (a loop started before 2.80.0): the plan''s first part with a goal that differs, as 2.30.4 chose it', A4-F4, [1]-write).

loop_rules :-
    section('the loop''s own rules'),
    loop_brackets('(a "(" ; ( a comment\n b #\\( )', B1),
    check('a bracket in a string, a comment or an escape is none', B1, 0),
    (   loop_bracket_fault('lib/x.cicili', '(a b)', '(a (b)', W2) -> F2 = W2 ; F2 = none ),
    (   sub_atom(F2, _, _, _, 'refused: its SEARCH part leaves 0 bracket(s) open and its REPLACE part 1') -> R2 = refused ; R2 = F2 ),
    check('an edit that opens a bracket it does not close is refused', R2, refused),
    (   loop_bracket_fault('lib/x.cicili', '  (b c)', '  (b (c d))', _) -> R3 = refused ; R3 = kept ),
    check('one that keeps them balanced is kept', R3, kept),
    (   loop_bracket_fault('test/x.pl', '(', '((', _) -> R4 = refused ; R4 = kept ),
    check('a file that is not Cicili is not asked', R4, kept),
    findall(G-P, ( member(G, ['term_to_atom(T, \'a ff\')', 'format(atom(A), \'~q\', [ff(a)])',
                              'op(200, xf, ff)', 'findall(P-T, current_op(P, T, ip), L)']),
                   once(loop_goal_part(G, P)) ), Ps),
    check('each goal is of one part of the work',
          Ps, ['term_to_atom(T, \'a ff\')'-read, 'format(atom(A), \'~q\', [ff(a)])'-write,
               'op(200, xf, ff)'-declare, 'findall(P-T, current_op(P, T, ip), L)'-declare]),
    ( loop_goal_in('term_to_atom(T, \'a ff\')', declare) -> R5 = declare ; R5 = not_declare ),
    check('a read is no declaration, asked with the part bound', R5, not_declare),
    ( getenv('REASON_LIVE_KEY', Old6) -> true ; Old6 = none ), setenv('REASON_LIVE_KEY', 'made-up'),
    loop:loop_sh('cd / && echo "$REASON_LIVE_KEY|$PWD|it''s"; exit 3', 20, O6, X6),
    ( Old6 == none -> unsetenv('REASON_LIVE_KEY') ; setenv('REASON_LIVE_KEY', Old6) ),
    check('a build or a test of the loop does not see the key that the loop asks its model with', O6-X6, '|/|it\'s\n'-3),
    Goals = [g(1, 'op(200, xf, ff)', pre, x), g(2, 'term_to_atom(T, \'a ff\')', batch, x),
             g(3, 'format(atom(A), \'~q\', [ff(a)])', batch, x)],
    Parts = [part(declare, [a], ''), part(read, [b], '')],
    Ctx = ctx([], []),
    loop_focus(Parts, Goals, [1, 2, 3], Ctx, F1),
    loop_focus(Parts, Goals, [2, 3], Ctx, F2b),
    loop_focus(Parts, Goals, [3], Ctx, F3),
    check('an attempt''s part: the first in the plan''s order with a goal that differs',
          F1-F2b-F3, declare-read-none),
    Goals4 = [g(4, 'op(200, yf, gg)', pre, x)|Goals],
    X = [1,2,4],
    findall(F, ( member(H-A1, [[]-X, [declare-X-X]-X, [declare-X-X, declare-X-X]-X,
                               [declare-X-X, declare-X-[2,4]]-[2,4],
                               [declare-X-X, declare-X-X, read-X-X, read-X-X]-X]),
                 loop_focus_seq(Parts, Goals4, Ctx, H, A1, F) ), Fs),
    check('a part with two attempts in a row that moved none of its goals gives way; one that moved some keeps its turn; when all gave way, the first',
          Fs, [declare, declare, read, declare, declare]),
    loop_hist([1-planned-p, 2-focus(1)-declare, 3-patched(1)-x, 4-tested(1)-results(m, [2,4], [], [], c),
               5-patched(2)-x, 6-tested(2)-results(build_failed(f), unknown, [], [], c),
               7-focus(3)-read, 8-patched(3)-x, 9-tested(3)-results(m, [4], [], [], c)], X, none, Hist),
    check('the attempts a focus row names, each with the goals before and after it',
          Hist, [declare-[1,2,4]-[2,4], read-[2,4]-[4]]),
    PlanLines = ['- **op/3:**', '  - `xf` and `yf` go in.', '- **The reader:** the loop in `body`.',
                 '  - *A postfix operator after an operand.* It waits.', '    More of it.',
                 '  - *An infix operator that is also postfix.* At its push.',
                 '  - *Errors and positions.* `misfit` places it.', '- **The writer:** a branch.'],
    loop_part_lines(PlanLines, none, none, Tagged),
    findall(T, member(T-_, Tagged), Tags),
    check('the plan''s lines, each with its part: a sub-bullet in italics is a part of its own',
          Tags, [declare, declare, read, read/after_operand, read/after_operand,
                 read/infix_postfix, read/errors, write]),
    Prelude = ['op(200, xf, ff)', 'op(500, yfx, ip)', 'op(200, xf, ip)', 'op(200, fy, pq)',
               'op(200, xf, pq)', 'op(300, xf, tf)'],
    Facts = [required(x, 5, 'error(syntax_error(operator_clash))')],
    findall(G-K, ( member(Id-G, [1-'term_to_atom(T, \'a ff\')', 2-'term_to_atom(T, \'a ip = b\')',
                                 3-'term_to_atom(T, \'pq a pq\')', 4-'term_to_atom(T, \'- tf\')',
                                 5-'term_to_atom(T, \'a ff ff\')',
                                 6-'term_string(T, \'a ff\', [subterm_positions(P)])']),
                   loop_read_key(ctx(Prelude, Facts), Id, G, K) ), Keys),
    check('a read goal''s sub-part, from its text, the prelude and swipl''s answer',
          Keys, ['term_to_atom(T, \'a ff\')'-after_operand, 'term_to_atom(T, \'a ip = b\')'-infix_postfix,
                 'term_to_atom(T, \'pq a pq\')'-prefix_postfix, 'term_to_atom(T, \'- tf\')'-prefix_postfix,
                 'term_to_atom(T, \'a ff ff\')'-errors,
                 'term_string(T, \'a ff\', [subterm_positions(P)])'-errors]),
    loop_rules_repair,
    loop_rules_forms.

%% 2.30.3, from the second live run: a refusal for brackets is said as one,
%% a reply the cache gave is no call, the same refused reply twice is said
%% (the prompt changes, so the cache does not answer it again), and a
%% body's words and the functions it names
loop_rules_repair :-
    ( loop_bracket_fault('lib/x.cicili', '(a b)', '(a b))', Wb) -> true ; Wb = none ),
    loop_repair_text(m, ['- lib/x.cicili: `(c d)...`', Wb], [], Rt),
    findall(H, ( member(H, ['whose SEARCH part was not found once', 'refused, as their brackets do not balance']),
                 sub_atom(Rt, _, _, _, H) ), Hs),
    check('the repair text says a SEARCH not found and a refusal for brackets apart',
          Hs, ['whose SEARCH part was not found once', 'refused, as their brackets do not balance']),
    (   sub_atom(Rt, BN, _, _, 'not found once'), sub_atom(Rt, BR, _, _, 'refused:'), BN < BR,
        sub_atom(Rt, BB, _, _, 'brackets do not balance'), BB < BR,
        \+ ( sub_atom(Rt, BC, _, _, '(c d)'), BC > BB )
    ->  Ord = apart
    ;   Ord = mixed
    ),
    check('each edit under its own heading', Ord, apart),
    loop_asked(model(0, 0, 0), 1, M1),
    loop_asked(model(0, 0, 0), 0, M2),
    loop_asked(model(1, 900, 40), 0, M3),
    check('a reply from the cache is no call; a request that failed is one',
          M1-M2-M3, model(0, 0, 0)-model(1, 0, 0)-model(1, 900, 40)),
    scratch(Dir),
    os_pid(Pid),
    format(atom(Task), 'same~w', [Pid]),
    forall(member(K-Text-Ap, [1-'FILE: a\nx'-1, 2-'FILE: b\ny'-0, 3-'FILE: b\ny'-0, 4-'FILE: b\ny'-0]),
           ( format(atom(F), '~w/r~w.txt', [Dir, K]), atom_codes(Text, Cs), write_file_from_codes(F, Cs),
             loop_note(Task, patched(K), patch(F, Ap, [], [], model(1, 0, 0))) )),
    findall(N-S, ( member(N, [2, 3, 4, 5]), loop_same_replies(Task, N, S) ), Ns),
    check('how many attempts back sent the same reply, none of it applied',
          Ns, [2-0, 3-1, 4-2, 5-3]),
    retractall(loop_row(Task, _, _, _)),
    Body = ['  (func coco_w ((int a))', '    (coco_op_prefix a) ; the prefix branch', '    (coco_op_prefix b) (coco_other))'],
    loop_text_words('a postfix branch after the prefix one', [write], Words),
    check('a part''s words: five letters or more', Words, [after, branch, postfix, prefix]),
    loop_code_words(Body, Words, DT),
    check('the words a body''s code holds, its comments apart, and how often', DT, 1-2),
    loop_body_names(Body, [coco_op_prefix, coco_other, coco_x], Is),
    check('the functions a body names', Is, [coco_op_prefix, coco_other]),
    loop_rules_names(Dir).

%% 2.30.5, from the third live run: an edit of a Cicili file that calls a
%% name of the repository's prefix that nothing has is refused before the
%% build, with the names it has of the same words
loop_rules_names(Dir) :-
    atom_concat(Dir, '/names', W),
    make_directory(W),
    atom_codes('(func coco_m_is_atom ((int a)) (return a))\n(func coco_atom_is_user ((int a)) (return a))\n(func coco_w ((int a))\n  (return (coco_m_is_atom a)))\n(DEFMACRO coco-am (x) x)\n', C1),
    atom_concat(W, '/a.cicili', A),
    write_file_from_codes(A, C1),
    atom_concat(W, '/b.cicili', Bf), atom_codes('(decl) (func coco_b_is_atom ((int a)) (out int))\n(func coco_b_is_atom ((int a)) (return a))\n(DEFMACRO coco-bm (x) x)\n', Cb), write_file_from_codes(Bf, Cb),
    atom_concat(W, '/r.cicili', Rf), atom_codes('(import "./a.cicili")\n(import "./b.cicili")\n', Cr), write_file_from_codes(Rf, Cr),
    format(atom(G), 'cd ''~w'' && git init -q && git add a.cicili b.cicili r.cicili && git -c user.name=t -c user.email=t@t commit -q -m a', [W]),
    shell(G, 0),
    Blocks = [edit('a.cicili', '  (return (coco_m_is_atom a)))', '  (return (coco_is_atom a)))'),
              edit('a.cicili', '(func coco_w ((int a))', '(func coco_w ((int a)) ; (coco_gone x)'),
              edit('a.cicili', '(func coco_atom_is_user ((int a)) (return a))',
                   '(func coco_atom_is_user ((int a)) (return (coco_new_one a)))\n(func coco_new_one ((int a)) (return a))')],
    loop_apply(W, Blocks, Applied, Failed),
    length(Applied, NA),
    check('a called name nothing has is refused; one in a comment, or one the reply defines, is not',
          NA, 2),
    (   Failed = [Why], sub_atom(Why, _, _, _, 'refused: it calls `coco_is_atom`, which the repository does not have. Names this file calls or defines with its words: coco_m_is_atom, coco_atom_is_user.')
    ->  R = said
    ;   R = Failed
    ),
    check('the refusal names the names this file calls or defines with the same words, not another file''s (coco_b_is_atom)', R, said),
    Blocks2 = [edit('a.cicili', '(func coco_w ((int a))',
                    '(func coco_two ((int a)) (return (coco_none a)))\n(func coco_w ((int a))'),
               edit('a.cicili', '(func coco_m_is_atom ((int a)) (return a))',
                    '(func coco_m_is_atom ((int a)) (return (coco_two a)))')],
    loop_apply(W, Blocks2, Applied2, Failed2),
    findall(X, ( member(Wy, Failed2), member(X, [coco_none, coco_two]),
                 format(atom(Q), '`~w`', [X]), sub_atom(Wy, _, _, _, Q) ), Xs),
    check('an edit refused takes its definitions with it, and so the edits that call them',
          Applied2-Xs, []-[coco_none, coco_two]),
    loop_repair_text(m, Failed, [], Rt),
    ( sub_atom(Rt, _, _, _, 'as they call a function the repository does not have') -> H = heading ; H = none ),
    check('the repair text says it under its own heading', H, heading),
    loop_vocabulary(Dir, [], V),
    check('no prefix where no function is, and no check', V, voc(none, [], [], [])),
    loop_rules_probe(W),
    loop_rules_visible(W).

%% 2.30.7, the probe: the functions a branch added, each wrapped by one of
%% its old name that writes the call, and a goal's calls summed up
loop_rules_probe(W) :-
    atom_concat(W, '/a.cicili', A),
    read_file_to_codes(A, Cs0), atom_codes(T0, Cs0),
    atom_concat(T0, '\n  (static) (func coco_new ((int a) (const char * s) (coco_strbuf * b))\n                      (out int)\n    (return a))\n', T1),
    atom_codes(T1, Cs1), write_file_from_codes(A, Cs1),
    format(atom(G), 'cd ''~w'' && git -c user.name=t -c user.email=t@t commit -q -a -m b && git rev-parse HEAD^', [W]),
    proc_run(G, 60000, O, _), atom_codes(OA, O), atomic_list_concat([Base|_], '\n', OA),
    loop_probe_new(W, Base, 'HEAD', FNs),
    check('the functions a branch added since the base', FNs, ['a.cicili'-coco_new, 'a.cicili'-coco_new_one]),
    (   loop_probe_wrap(T1, coco_new, T2) -> true ; T2 = '' ),
    findall(P, ( member(P, ['  (static) (func coco_new__probe ((int a)',
                            '  (static) (func coco_new ((int a) (const char * s) (coco_strbuf * b)) (out int)',
                            '    (let ((int probe_r . #''(coco_new__probe a s b)))',
                            '(fprintf stderr "PROBE coco_new(a=%ld s=%s) -> %ld\\n" (cast long a) (? s s "(null)") (cast long probe_r))']),
                 sub_atom(T2, _, _, _, P) ), Ps),
    length(Ps, NP),
    check('the function renamed, and one of its old name that calls it and writes its numbers, its text and its answer',
          NP, 4),
    loop_brackets(T1, B1), loop_brackets(T2, B2),
    check('the file''s brackets balance after it as before', B2, B1),
    loop_probe_summary(g, [coco_a, coco_b], ['PROBE coco_a(x=1) -> 0', 'PROBE coco_a(x=1) -> 0', 'PROBE coco_a(x=2) -> 1'], ST),
    check('a goal''s calls: how many, the most made first, and a function not reached',
          ST, '### `g`\n\n- `coco_a`: 3 call(s): `(x=1) -> 0` x2; `(x=2) -> 1` x1\n- `coco_b`: not called\n').

%% 2.30.9, after the fifth live run: a file calls only what the files a
%% root imports before it, and itself, have; the prompt's brief lists what
%% they declare; a declaration shown comes with its comment
loop_rules_visible(W) :-
    Blocks = [edit('a.cicili', '(func coco_m_is_atom ((int a)) (return a))',
                   '(func coco_m_is_atom ((int a)) (return (coco_b_is_atom a)))'),
              edit('b.cicili', '(func coco_b_is_atom ((int a)) (return a))',
                   '(func coco_b_is_atom ((int a)) (return (coco_m_is_atom a)))')],
    loop_apply(W, Blocks, Applied, Failed),
    check('a file that a root imports first may not call what a later one has; the later may call the first',
          Applied, ['b.cicili']),
    (   Failed = [Wy], sub_atom(Wy, _, _, _, 'refused: it calls `coco_b_is_atom`, which a.cicili cannot call: only files after it have it.')
    ->  R = said
    ;   R = Failed
    ),
    check('the refusal says the file cannot call it', R, said),
    loop_brief_text(W, ['a.cicili'], BA),
    loop_brief_text(W, ['b.cicili'], BB),
    (   sub_atom(BA, _, _, _, '(DEFMACRO coco-am (x))'), \+ sub_atom(BA, _, _, _, coco_b_is_atom)
    ->  RA = listed
    ;   RA = BA
    ),
    (   sub_atom(BB, _, _, _, '(func coco_b_is_atom ((int a)) (out int))'),
        sub_atom(BB, _, _, _, '(DEFMACRO coco-bm (x))'),
        sub_atom(BB, _, _, _, '(DEFMACRO coco-am (x))'),
        sub_atom(BB, _, _, _, '(b.cicili, a.cicili)')
    ->  RB = listed
    ;   RB = BB
    ),
    check('the brief: the declarations and the macros of the files a file sees, none of a later file''s',
          RA-RB, listed-listed),
    loop_def_comments(['  ;;; one', '  ;;; two', '  (func coco_x ((int a))', '  (code)', '  (func coco_y ()'], [], DCs),
    check('each definition line with the comment right above it',
          DCs, ['  (func coco_x ((int a))'-[';;; one', ';;; two'], '  (func coco_y ()'-[]]).

%% 2.31.2, from stage 5's live run: an edit that is not Cicili is refused
%% before the build, saying what Cicili writes; a name refused offers the
%% names that hold some of its words where none holds all
loop_rules_forms :-
    findall(N-W, ( member(N-F-R, [1-'lib/a.cicili'-'(let ((int rc (f x))) rc)',
                                  2-'lib/a.cicili'-'(let ((int rc . #''(f x)) (pthread_attr_t attr) (char b [8])) rc)',
                                  3-'lib/a.cicili'-'(g (& x))',
                                  4-'lib/a.cicili'-'(if (== p NULL) 0) ; NULL in a comment',
                                  5-'modules/m/m.cicili'-'(code "int x;")',
                                  6-'lib/a.cicili'-'(code "int x;")',
                                  7-'lib/a.cicili'-'(let ((size_t a . (f x))) a)',
                                  8-'lib/a.cicili'-'(set s "(let ((int a (f)))")']),
                   (   loop_form_fault(F, '', R, Why)
                   ->  findall(K, ( member(K-P, [local-'A local whose value', aof-'(aof x)', nil-'is nil',
                                                 code-'no C in (code']), sub_atom(Why, _, _, _, P) ), W)
                   ;   W = []
                   ) ), Ws),
    scratch(D13),
    atom_concat(D13, '/lib/t.cicili', P13),
    atom_codes('  (static)\n  (var int t_n . 0)\n  (decl) (func t_g ((int x)) (out int))\n  (func t_f ((int x)) (out int)\n        (return x))\n', C13),
    loop_write_file(P13, ''), write_file_from_codes(P13, C13),
    findall(K13-V13, ( member(K13-S13-R13, [again-'  (decl) (func t_g ((int x)) (out int))'-'  (decl) (func t_g ((int x)) (out int))\n  (func t_f ((int y)) (out int) (return y))',
                                           changed-'  (func t_f ((int x)) (out int)\n        (return x))'-'  (func t_f ((int x)) (out int)\n        (return (+ x 1)))',
                                           var-'  (decl) (func t_g ((int x)) (out int))'-'  (decl) (func t_g ((int x)) (out int))\n  (var char t_n [8])',
                                           declared-'  (func t_f ((int x)) (out int)\n        (return x))'-'  (func t_f ((int x)) (out int)\n        (return x))\n  (func t_g ((int x)) (out int) (return x))']),
                       ( loop_twice_fault(P13, 'lib/t.cicili', S13, R13, _) -> V13 = refused ; V13 = kept ) ), Ws13),
    check('an edit that defines a name the file defines already is refused; one that changes the definition where it stands, or defines what was declared alone, is not',
          Ws13, [again-refused, changed-kept, var-refused, declared-kept]),
    scratch(D14),
    atom_concat(D14, '/lib/o.cicili', P14),
    loop_write_file(P14, ';;; a comment, as a module begins with, whose length every offset after it holds\n;;; (the check reads the code where it stands, not a text with comments taken out)\n  (func o_a ((int x)) (out int)\n        (return x))\n\n  (func o_b ((int x)) (out int)\n        (return x))\n'),
    findall(K14-V14, ( member(K14-S14-R14,
                              [later-'        (return x))\n\n  (func o_b'-'        (return x))\n\n  (func o_c ((int y)) (out int) (return (o_b y)))\n\n  (func o_b',
                               earlier-'  (func o_b ((int x)) (out int)'-'  (func o_c ((int y)) (out int) (return (o_a y)))\n\n  (func o_b ((int x)) (out int)',
                               declared-'        (return x))\n\n  (func o_b'-'        (return x))\n\n  (decl) (func o_b ((int x)) (out int))\n  (func o_c ((int y)) (out int) (return (o_b y)))\n\n  (func o_b',
                               comment-'        (return x))\n\n  (func o_b'-'        (return x))\n\n  (func o_c ((int y)) (out int) (return y)) ; not (o_b y)\n\n  (func o_b']),
                       ( loop_order_fault(P14, 'lib/o.cicili', S14, R14, W14)
                       -> ( sub_atom(W14, _, _, _, '(decl) (func o_b ((int x)) (out int))') -> V14 = refused_with_decl ; V14 = refused )
                       ;  V14 = kept ) ), Ws14),
    check('an edit that calls a function of its file before the file defines or declares it is refused, saying the declaration to write; one after, one declared, one in a comment are not',
          Ws14, [later-refused_with_decl, earlier-kept, declared-kept, comment-kept]),
    os_pid(Pid15), format(atom(T15), 'reuse~w', [Pid15]),
    loop_note(T15, written, written([])),
    loop_note(T15, patched(1), patch(r1, 0, [], [], model(1, 0, 0))),
    loop_note(T15, built(1), build([make], failed(b1))),
    loop_note(T15, tested(1), results(build_failed(b1), unknown, [], [], none)),
    loop_note(T15, patched(2), patch(r2, 0, [], [], model(1, 0, 0))),
    ( loop_build_reuse(T15, [base(b)], 2, Ks15, F15) -> R15 = Ks15-F15 ; R15 = none ),
    loop_note(T15, built(2), build([make], failed(b1))),
    loop_note(T15, tested(2), results(build_failed(b1), unknown, [], [], none)),
    loop_note(T15, patched(3), patch(r3, 1, [], [x], model(1, 0, 0))),
    ( loop_build_reuse(T15, [base(b)], 3, _, _) -> R16 = reused ; R16 = built ),
    check('an attempt that applied no edit, from a tree whose build failed already, takes that failure; one that applied an edit is built',
          R15-R16, [make]-b1-built),
    loop_rules_unbuilt(Pid15),
    loop_rules_cost(Pid15),
    loop_rules_library_docs(Pid15),
    check('the forms refused, each saying what Cicili writes; a comment and a string apart',
          Ws, [1-[local], 2-[], 3-[aof], 4-[nil], 5-[code], 6-[], 7-[local], 8-[]]),
    (   loop_form_fault('lib/a.cicili', '', '  (func th_create ((coco_engine * e) (size_t g)) (out int))\n', W9a), sub_atom(W9a, _, _, _, 'A declaration alone is (decl)')
    ->  P9a = refused ; P9a = kept ),
    (   loop_form_fault('lib/a.cicili', '', '  (decl) (func th_create ((coco_engine * e) (size_t g)) (out int))\n  (func f () (out int)\n        (return 0))\n', _)
    ->  P9b = refused ; P9b = kept ),
    check('a (func ...) with no body is refused as a declaration without (decl); a declaration and a definition are not',
          P9a-P9b, refused-kept),
    S9 = '  (@define (code "timespec struct timespec"))',
    (   loop_form_fault('modules/m/m.cicili', S9, '  (@define (code "timespec struct timespec"))\n  (decl) (func f ((int x)) (out int))', _)
    ->  K9 = refused ; K9 = kept ),
    (   loop_form_fault('modules/m/m.cicili', S9, '  (@define (code "timespec struct timespec"))\n  (code "int y;")', _)
    ->  K10 = refused ; K10 = kept ),
    check('a form the SEARCH part already broke is no fault of the edit; one more is',
          K9-K10, kept-refused),
    scratch(D11),
    atom_concat(D11, '/lib/a.cicili', P11),
    atom_codes('(func f () (out int) (return 0))\n', C11), loop_write_file(P11, ''), write_file_from_codes(P11, C11),
    loop_apply_(D11, voc(none, [], [], []), [edit('lib/a.cicili', '(return 0)', '(let ((int a (g))) (return a))'),
                                             edit('lib/a.cicili', '(return 0)', '(return 1)')], A11, F11),
    read_file_to_codes(P11, D11c), atom_codes(T11, D11c),
    loop_repair_text(m, F11, [], R11),
    (   F11 = [W11], sub_atom(W11, _, _, _, 'not Cicili'),
        sub_atom(R11, _, _, _, 'refused, as they are not Cicili')
    ->  Said11 = said ; Said11 = F11 ),
    check('an edit that is not Cicili is not applied, and the repair text says why under its own heading',
          A11-T11-Said11, ['lib/a.cicili']-'(func f () (out int) (return 1))\n'-said),
    scratch(D12),
    atom_concat(D12, '/SKILL.md', P12),
    atomic_list_concat(['# SKILL', '## 1. model', 'm1', '## 2. build', 'b2', '## 3. rules', 'r3',
                        '### The type descriptor', 't3', '## 6. macros', 'x6', '## 7. lib', 'l7',
                        '### 7.1 prelude', 'p71', '### 7.2 opt-in', 'o72', '## 8. C++', 'c8',
                        '## 9. code', 'k9', '## 10. errors', 'e10'], '\n', S12),
    atom_codes(S12, C12), write_file_from_codes(P12, C12),
    loop_cicili_skill([cicili(D12)], K12),
    atomic_list_concat(Ks12, '\n', K12),
    exclude([X12]>>sub_atom(X12, 0, _, _, '#'), Ks12, B12),
    loop_cicili_skill([cicili('/nowhere')], N12),
    check('Cicili''s guide for agents: the sections on the language, none on the build, macros, C++ or errors; none where it is not',
          B12-N12, [m1, r3, t3, l7, p71, k9]-''),
    loop_name_like([coco_m_arg, coco_m_atom, coco_get, coco_x], coco, coco_get_arg, Like),
    check('a name none of whose words all stand in one name: those with the most of them, the shortest first',
          Like, [coco_get, coco_m_arg]).

%% (2.51.0) the cost held to a limit: an attempt past it is not accepted,
%% the repair text says by how much; with no limit, or no measure, nothing
%% is held
loop_rules_cost(Pid) :-
    format(atom(T), 'cost~w', [Pid]),
    loop_note(T, based, built(x, cost(1000, 2000))),
    loop_note(T, tested(1), results(m, [], [], [lib-green], cost(1015, 2010))),
    loop_cost_check(T, [cost_limit(1)], 1, C1),
    loop_cost_check(T, [cost_limit(2)], 1, C2),
    loop_cost_check(T, [], 1, C3),
    ( loop_next(T, [cost_limit(1), rounds(3), calls(4)], tested(1), X1) -> true ; X1 = none ),
    ( loop_next(T, [cost_limit(2), rounds(3), calls(4)], tested(1), X2) -> true ; X2 = none ),
    loop_cost_repair_text(T, [cost_limit(1)], 1, RT),
    ( sub_atom(RT, _, _, _, 'costs a start 1.50 % and a consult 0.50 % more instructions than the base, where the limit is 1 %') -> W = said ; W = RT ),
    loop_cost_repair_text(T, [cost_limit(2)], 1, RT2),
    loop_repair_text(T, [cost_limit(1)], 1, results(m, [], [], [lib-green], cost(1015, 2010)), [], [lib-green], RT3),
    ( sub_atom(RT3, _, _, _, '## The last attempt cost too much') -> W3 = said ; W3 = unsaid ),
    retractall(loop_row(T, _, _, _)),
    loop_note(T, based, built(x, none)),
    loop_note(T, tested(1), results(m, [], [], [], none)),
    loop_cost_check(T, [cost_limit(1)], 1, C4),
    retractall(loop_row(T, _, _, _)),
    check('an attempt past the cost limit is not accepted, and the next one is told by how much; under it, with no limit or with nothing measured it is',
          C1-C2-C3-X1-X2-W-RT2-W3-C4, over(1, 1.5, 0.5, [])-ok-ok-patched(2)-accepted(1)-said-''-said-ok),
    loop_cost_limit_text([cost_limit(2)], 's, c', L1), loop_cost_limit_text([], 's, c', L2),
    check('the entry says the limit the cost was held to', L1-L2, 's, c (the limit 2 % above)'-'s, c'),
    ( loop_cost_line('1,590,111 ( 4.26%)  ???:coco_intern_len [/x/cocolog]', Fn, Ir) -> true ; Fn = none, Ir = none ),
    ( loop_cost_line('37,353,157 (100.0%)  PROGRAM TOTALS', _, _) -> Tot = read ; Tot = passed ),
    check('a function''s instructions read from callgrind_annotate''s line; the totals line is none', Fn-Ir-Tot, coco_intern_len-1590111-passed),
    loop_rules_cost_grew(Pid).

%% (2.51.0) the functions whose instructions grew, from the base's and the
%% attempt's profiles kept beside the loop's files
loop_rules_cost_grew(Pid) :-
    (   loop_sh('command -v callgrind_annotate >/dev/null 2>&1', 30, _, 0)
    ->  format(atom(T), 'grew~w', [Pid]),
        scratch(K),
        loop_keep_dir(T, [keep(K)], Dir),
        format(atom(FA), '~w/cost-based-start.cg', [Dir]),
        format(atom(FB), '~w/cost-tested-1-start.cg', [Dir]),
        atom_codes('events: Ir\nfl=a.c\nfn=foo\n1 100\nfn=bar\n1 50\n', ACs), write_file_from_codes(FA, ACs),
        atom_codes('events: Ir\nfl=a.c\nfn=foo\n1 400\nfn=bar\n1 40\nfn=baz\n1 70\n', BCs), write_file_from_codes(FB, BCs),
        loop_cost_grew(T, [keep(K)], based, 'tested-1', G),
        loop_note(T, based, built(x, cost(1000, 2000))),
        loop_note(T, tested(1), results(m, [], [], [lib-green], cost(1100, 2000))),
        loop_cost_repair_text(T, [keep(K), cost_limit(5)], 1, RT),
        retractall(loop_row(T, _, _, _)),
        ( sub_atom(RT, _, _, _, '- `foo`: 300 more instructions\n- `baz`: 70 more instructions') -> W = said ; W = RT ),
        check('the functions whose instructions grew most, the largest first, in the repair text; one that fell is none', G-W, [foo-300, baz-70]-said)
    ;   format("  SKIP the functions that grew: no callgrind_annotate~n", [])
    ).

%% (2.52.0) a request the cache answered is no call; a carried library's
%% mentions in COMPAT.md marked; an attempt whose facts the cache gave
loop_rules_library_docs(Pid) :-
    loop_asked(model(1, 0, 0), 1, M1),
    loop_asked(model(2, 10, 20), 1, M2),
    loop_asked(model(0, 0, 0), 0, M3),
    check('the requests sent are the asks less the cache''s answers; a call that failed counts',
          M1-M2-M3, model(0, 0, 0)-model(1, 10, 20)-model(1, 0, 0)),
    scratch(D),
    atom_concat(D, '/COMPAT.md', P),
    atom_codes('the rest of `library(random)`, are not here\n- `library(random)` (`random_between/3`) asks\n- `library(random)` (carried since 3.0.0) x\n', Cs),
    write_file_from_codes(P, Cs),
    atom_concat(D, '/NOTDONE.md', NP),
    atom_codes('# Not done\n', NCs), write_file_from_codes(NP, NCs),
    loop_docs_out(D, [kind(library(random, x))], 'nothing', '3.84.0', F1),
    read_file_to_codes(P, Cs1), atom_codes(T1, Cs1),
    loop_compat_carried(D, random, '3.84.0', F2),
    write_file_from_codes(P, Cs),
    loop_docs_out(D, [kind(system)], 'nothing', '3.84.0', F0),
    loop_compat_carried(D, gensym, '3.84.0', F3),
    check('a carried library''s mentions in COMPAT.md marked carried since the version, a marked one left; marked once; another kind marks none',
          F1-T1-F2-F3-F0, ['COMPAT.md']-'the rest of `library(random)` (carried since 3.84.0), are not here\n- `library(random)` (carried since 3.84.0) (`random_between/3`) asks\n- `library(random)` (carried since 3.0.0) x\n'-[]-[]-[]),
    format(atom(T), 'cached~w', [Pid]),
    atom_concat(D, '/facts.pl', FF),
    atom_codes('[fact(a, none)].\n', FCs), write_file_from_codes(FF, FCs),
    loop_note(T, patched(1), patch(FF, 1, [], [x], model(0, 0, 0))),
    loop_cache_text(T, 0, C1),
    retractall(loop_row(T, _, _, _)),
    loop_note(T, patched(1), patch(FF, 1, [], [x], model(1, 5, 5))),
    loop_cache_text(T, 0, C2),
    loop_cache_text(T, 1, C3),
    retractall(loop_row(T, _, _, _)),
    check('the entry says an attempt that sent no request and had facts read them from the cache',
          C1-C2-C3, ' (its facts were the answers an earlier run''s questions got, read from the cache)'-''-'').

%% (2.48.0) an attempt that wrote no program and left facts open is not
%% built: it goes to its test, whose result is unbuilt(File) and no
%% measure; one that wrote its program is built
loop_rules_unbuilt(Pid) :-
    format(atom(T17), 'unbuilt~w', [Pid]),
    scratch(D17),
    loop_note(T17, patched(1), patch(f1, 0, [open([th_alias, 'thread_handle->symbol'])], ['test/files/t.pl'], model(1, 0, 0))),
    loop_note(T17, patched(2), patch(f2, 12, [], ['modules/thread/thread.cicili'], model(1, 0, 0))),
    loop_next(T17, [], patched(1), N17a),
    loop_next(T17, [], patched(2), N17b),
    (   catch(loop_do(T17, [keep(D17)], tested(1)), _, fail),
        loop_data(T17, tested(1), results(U17, A17, B17, C17, _))
    ->  true
    ;   U17 = none, A17 = none, B17 = none, C17 = none
    ),
    (   U17 = unbuilt(UF17), read_file_to_codes(UF17, UC17), atom_codes(UT17, UC17),
        sub_atom(UT17, _, _, _, 'th_alias, thread_handle->symbol')
    ->  W17 = said ; W17 = U17 ),
    ( loop_next(T17, [rounds(3), calls(4)], tested(1), X17) -> true ; X17 = none ),
    ( loop_measured(unbuilt(x)) -> M17 = measured ; M17 = unmeasured ),
    retractall(loop_row(T17, _, _, _)),
    check('an attempt that wrote no program and left facts open goes to its test unbuilt, saying the keys; its result is no measure and the loop goes on; one that wrote its program is built',
          N17a-N17b-W17-A17-B17-C17-X17-M17, tested(1)-built(2)-said-unknown-[]-[]-patched(2)-unmeasured).

%% ---- the loop the reasoning owns (2.30.0, stage 4) --------------------------
%%
%% The loop on a task whose answer is known, with a stub for the model:
%% db360be's thread_create/2 regression, the stub's reply 8df0ac1's change
%% as edit blocks (coding/repo/fixtures/loop_thread_stub.txt). One process
%% starts it under --embed and stops after `planned'; a second goes on
%% from the store to the documents. It needs the checkout's commits, a
%% built Cocolog there, swipl 9.0.4 and Cicili for the module's build.

loop :-
    section('the loop the reasoning owns'),
    (   repo_checkout(C),
        have_swipl,
        absolute_file_name(C, CA),
        atom_concat(CA, '/cocolog', Bin),
        exists_file(Bin),
        c_facts_store,
        notdone_version_from(Bin, 3-82-3),      % the module it builds calls what 3.82.3's SDK added
        (   getenv('CICILI', Ci0), Ci0 \== '' -> Ci = Ci0 ; Ci = '/home/user/cicili' ),
        exists_directory(Ci)
    ->  loop_stub_run(CA, Bin, Ci)
    ;   format("  SKIP: the loop wants a checkout (REPO_CHECKOUT, ../cocolog) built at 3.82.3 or later with its embedded store, swipl 9.0.4 and Cicili (CICILI)~n", [])
    ).

loop_stub_run(C, Bin, Ci) :-
    scratch(Dir),
    os_pid(Pid),
    format(atom(Task), 'stub~w', [Pid]),
    format(atom(Prog), '~w/l.pl', [Dir]),
    absolute_file_name('coding/repo/fixtures/loop_thread_stub.txt', Stub),
    absolute_file_name('coding/repo/fixtures/thread_create.md', Props),
    atom_concat(Dir, '/work', Work),
    atom_concat(Dir, '/keep', Keep),
    atom_concat(Dir, '/fin.pl', FinF),
    format(atom(Text),
           ':- use_module(library(reasoning/coding/repo/loop)).~n:- dynamic(reason_live_stub/3).~nmain :- read_file_to_codes(~q, Cs), atom_codes(S, Cs), assertz(reason_live_stub(\'thread_create/3\', loop_patch, S)), current_prolog_flag(argv, Av), last(Av, M), ( M == start -> loop_start(~q, [checkout(~q), base(db360be), spec_commit(b323c42), item(\'thread_create/3\'), proposals([~q-batch]), work(~q), keep(~q), rounds(2), calls(2), base_build(modules([thread])), binary(~q), cases([thread]), costs(no), commit(none), cicili(~q), stop_after(planned)]) ; loop_run(~q) ), loop_rows(~q, Rows), findall(St, member(_-St-_, Rows), Steps), loop_measure(~q, Me), ( loop_data(~q, documented, docs(Sha, V, _, _)) -> true ; Sha = none, V = none ), ( loop_data(~q, finalized, finalized(Pc)) -> true ; Pc = none ), open(~q, write, FS), format(FS, "~~q.~~n", [Pc]), close(FS), format("~~q.~~n", [result(Steps, Me, Sha, V)]).~n',
           [Stub, Task, C, Props, Work, Keep, Bin, Ci, Task, Task, Task, Task, Task, FinF]),
    atom_codes(Text, Codes),
    write_file_from_codes(Prog, Codes),
    current_prolog_flag(executable, Exe),
    format(atom(Cmd1), 'cd ''~w'' && ''~w'' --embed ''~w/store'' -s ''~w'' -- start 2>/dev/null', [Dir, Exe, Dir, Prog]),
    proc_run(Cmd1, 600000, O1, E1),
    format(atom(Cmd2), 'cd ''~w'' && ''~w'' --embed ''~w/store'' -s ''~w'' -- resume 2>/dev/null', [Dir, Exe, Dir, Prog]),
    proc_run(Cmd2, 1200000, O2, E2),
    atom_codes(A1, O1), atom_codes(A2, O2),
    (   catch(term_to_atom(result(S1, _, _, _), A1), _, fail) -> true ; S1 = A1 ),
    check('the first process stops after planned, the charter before it (2.80.0: a loop whose model writes the edits runs as a project too)',
          E1-S1, 0-[chosen, worktree, based, specified, charter, planned]),
    (   catch(term_to_atom(result(S2, M2, Sha, V2), A2), _, fail) -> true ; S2 = A2, M2 = none, Sha = none, V2 = none ),
    check('the second goes on from the store to the documents',
          E2-S2, 0-[chosen, worktree, based, specified, charter, planned, wbs, plans, patched(1), built(1),
                    tested(1), checked(1), controlled(1), accepted(1), documented, finalized, lessons]),
    (   M2 = measure(finalized, 1, 1, _, share(Wr, 20, _), 1-0, 0), Wr > 20
    ->  MOK = yes
    ;   MOK = M2
    ),
    check('one attempt, one call; 1 goal differed, none now, none moved; the model''s 20 lines are the fewer',
          MOK, yes),
    check('the version the writer gave', V2, '3.82.4'),
    %% (2.63.0) the finalizing pieces, each done
    format(atom(FinT), '~w/fin.pl', [Dir]),
    (   catch(loop_read_kept(FinT, Pieces), _, fail) -> true ; Pieces = none ),
    (   is_list(Pieces), memberchk(piece(version, 'cocolog.cicili', done), Pieces), memberchk(piece(status, 'STATUS.md', done), Pieces),
        memberchk(piece(commit, _, done), Pieces)
    ->  FW = done ; FW = Pieces ),
    check('finalizing: the version bumped in the file the repository''s rule names, STATUS.md''s entry and the commit, each checked done (2.63.0)',
          FW, done),
    ( is_list(Pieces) -> findall(K-S, ( member(piece(K, _, S), Pieces), S \== done ), NotDone) ; NotDone = none ),
    ( NotDone = [compat-not_needed(_), notdone-not_needed(_)] -> FN = yes ; FN = NotDone ),
    check('finalizing: a piece whose condition this change does not meet is not needed, never open (2.69.0: a COMPAT.md row for a change that is swipl''s in every way was open)',
          FN, yes),
    Ch1 = ['modules/thread/thread.cicili', 'STATUS.md'],
    St1 = ['M\tmodules/thread/thread.cicili', 'A\ttest/files/t.pl'],
    findall(K1, ( member(K1, [builtin_modes, error_context, card, new_library, tutorial_run, index_row, new_case_skip, autoload, notdone, notes, swipl_file]),
                  loop_piece_unneeded(K1, Ch1, St1, ['+  (code "x")'], _) ), Un1),
    findall(K2, ( member(K2, [builtin_modes, card, new_library, index_row, new_case_skip, autoload]),
                  loop_piece_unneeded(K2, ['lib/solve.cicili'], ['A\tlibrary/x.pl', 'A\ttest/x.pl'], ['+    ("x_new" 2 coco_x_new)'], _) ), Un2),
    check('each rule by its condition: a builtin''s and the card''s by lib/, a library''s and a case''s by an added file, autoload by a new row of a module''s table',
          Un1-Un2, [builtin_modes, error_context, card, new_library, tutorial_run, index_row, new_case_skip, autoload, notdone, notes]-[]),
    (   Sha \== none
    ->  format(atom(Cmd3), 'cd ''~w'' && git show --name-only --format= ~w', [C, Sha]),
        proc_run(Cmd3, 60000, O3, _),
        atom_codes(A3, O3), atomic_list_concat(Fs0, '\n', A3), exclude(==(''), Fs0, Fs)
    ;   Fs = none
    ),
    check('one commit: the model''s edits, the writer''s test file, the entry and the version',
          Fs, ['STATUS.md', 'cocolog.cicili', 'modules/thread/thread.cicili',
               'test/files/thread_create_3.pl', 'test/thread.pl']),
    format(atom(Clean), 'cd ''~w'' && git worktree remove --force ''~w/work'' 2>/dev/null; git branch --list ''loop/~w/*'' --format=''%(refname:short)'' | xargs -r git branch -D >/dev/null 2>&1; rm -rf ''~w''', [C, Dir, Task, Dir]),
    proc_run(Clean, 120000, _, _).

%% ---- the kind in the loop (2.31.1, stage 5) -----------------------------------
%%
%% "A module predicate with an option list" in the loop, with a stub for
%% the model: thread_create/3 from 1c4418c (the tree before db360be), its
%% engine files (lib/module.cicili, lib/sdk.cicili, lib/solve.cicili,
%% lib/autoload.cicili) db360be's, so that the checkout's 3.82.4 binary is
%% the engine and only the thread module builds. The writers write the
%% option reader and the module's row (the error context row is there
%% already); the stub's reply is the rest of 8df0ac1's module
%% (coding/repo/fixtures/kind_thread_stub.txt: th_known, the start, at_exit
%% and the alias in the job, 274 lines). One process, to the documents.

kind :-
    section('the kind "a module predicate with an option list", in the loop'),
    read_file_to_codes('coding/repo/fixtures/swipl_options.c', Cs0), atom_codes(Fx, Cs0),
    absolute_file_name('coding/repo/fixtures/swipl_options.c', FxP),
    kind_prompt(option_list(thread_create/3, thread, th_create3, [FxP]),
                [part(reader(th_create3), 'modules/thread/thread.cicili', 195)], none, KP),
    findall(H-NH, ( member(H, ['(func th_create3_opts_init', '(func th_create3_options', 'Yours: the C function `th_create3`']),
                    aggregate_all(count, sub_atom(KP, _, _, _, H), NH) ), KHs),
    check('the model is shown the reader whole (its signature said, and then its text), as an example of the module''s Cicili, and what is its own',
          KHs, ['(func th_create3_opts_init'-1, '(func th_create3_options'-2, 'Yours: the C function `th_create3`'-1]),
    scratch(KD),
    atom_concat(KD, '/modules/thread/thread.cicili', KDF),
    loop_write_file(KDF, '  (func th_create3 ((coco_engine * e) (size_t g)) (out int)\n        (return 1))\n'),
    kind_prompt(option_list(thread_create/3, thread, th_create3, [FxP]),
                [part(reader(th_create3), 'modules/thread/thread.cicili', 195)], KD, KP2),
    (   sub_atom(KP2, _, _, _, 'It stands in the places above'), \+ sub_atom(KP, _, _, _, 'It stands in the places above')
    ->  KS = said ; KS = not_said ),
    check('where an earlier attempt wrote the function, the model is told it stands in the places, to change it there',
          KS, said),
    (   repo_checkout(C)
    ->  format(atom(GS), 'cd ''~w'' && git show 1c4418c:lib/solve.cicili', [C]),
        proc_run(GS, 60000, SO, _), atom_codes(S0, SO),
        (   kind_ectx_insert(S0, thread_create/3, S1) -> true ; S1 = S0 ),
        atom_length(S0, L0), atom_length(S1, L1), D1 is L1 - L0,
        (   sub_atom(S1, B1, _, _, '("thread_detach" 1) ("mutex_create" 1 :BARE)\n    ("thread_create" 3)')
        ->  sub_atom(S1, 0, B1, _, Before), (sub_atom(Before, _, _, _, '(DEFPARAMETER *error-contexts*') -> R1 = after_thread_rows ; R1 = elsewhere)
        ;   R1 = missing
        ),
        check('the error-context row, after the table''s last thread_ row, once', R1-D1, after_thread_rows-24),
        (   kind_ectx_insert(S1, thread_create/3, _) -> R2 = again ; R2 = none ),
        check('and not again where it is there', R2, none),
        format(atom(GM), 'cd ''~w'' && git show b323c42:lib/module.cicili', [C]),
        format(atom(GK), 'cd ''~w'' && git show b323c42:lib/sdk.cicili', [C]),
        proc_run(GM, 60000, MO, _), atom_codes(M0, MO),
        proc_run(GK, 60000, KO, _), atom_codes(K0, KO),
        (   kind_raiser_insert(uninstantiation_error, M0-K0, M1-K1, RL)
        ->  aggregate_all(count, sub_atom(M1, _, _, _, 'coco_m_uninstantiation_error ((coco_engine * e) (size_t culprit))'), NM),
            aggregate_all(count, sub_atom(K1, _, _, _, '(decl) (func coco_m_uninstantiation_error ((coco_engine * e) (size_t culprit)) (out int))'), NK),
            (   sub_atom(M1, BD, _, _, '(func coco_m_uninstantiation_error'), sub_atom(M1, BP, _, _, '(func coco_m_permission_error ('),
                sub_atom(M1, BR, _, _, '(func coco_m_resource_error ('), BP < BD, BD < BR
            ->  RW = between ; RW = elsewhere ),
            R3 = NM-NK-RW-RL,
            (   kind_raiser_insert(uninstantiation_error, M1-K1, _, _) -> R4 = again ; R4 = none )
        ;   R3 = none, R4 = none
        ),
        check('an SDK raiser the specification needs: declared and defined in the module seam, after the permission error''s, and declared in the SDK',
              R3-R4, 2-1-between-7-none),
        kind_writers_on_master(C, FxP)
    ;   format("  SKIP the error-context row: no checkout~n", [])
    ),
    (   repo_checkout(C2),
        have_swipl,
        absolute_file_name(C2, CA),
        atom_concat(CA, '/cocolog', Bin),
        exists_file(Bin),
        c_facts_store,
        notdone_version_from(Bin, 3-82-3),      % the module it builds calls what 3.82.3's SDK added
        (   getenv('CICILI', Ci0), Ci0 \== '' -> Ci = Ci0 ; Ci = '/home/user/cicili' ),
        exists_directory(Ci)
    ->  kind_stub_run(CA, Bin, Ci, Fx)
    ;   format("  SKIP the run: it wants a checkout (REPO_CHECKOUT, ../cocolog) built at 3.82.3 or later with its embedded store, swipl 9.0.4 and Cicili~n", [])
    ).

%% the kind's writers on master's tree (2.31.4): the autoload row by the
%% repository's own generator, as db360be's; the SDK raiser the answers
%% ask for; nothing more where the tree has them already
kind_writers_on_master(C, Src) :-
    absolute_file_name(C, CA),
    atom_concat(CA, '/cocolog', Bin),
    (   exists_file(Bin)
    ->  scratch(Dir),
        atom_concat(Dir, '/kw', KW),
        format(atom(Mk), 'cd ''~w'' && git worktree add -q --detach ''~w'' b323c42 && ln -s ''~w'' ''~w/cocolog''', [CA, KW, Bin, KW]),
        proc_run(Mk, 120000, _, 0),
        K = option_list(thread_create/3, thread, th_create3, [Src]),
        As = ['error(uninstantiation_error(foo))', 'error(type_error(bool,maybe))'],
        kind_write(K, KW, As, Parts),
        findall(W, member(part(W, _, _), Parts), Ws),
        format(atom(Df), 'cd ''~w'' && git diff --quiet db360be -- lib/autoload.cicili && echo same', [KW]),
        proc_run(Df, 60000, DO, _), atom_codes(DA, DO),
        ( sub_atom(DA, 0, 4, _, same) -> Au = same ; Au = differs ),
        kind_write(K, KW, As, Parts2),
        findall(W2, ( member(part(W2, _, _), Parts2), ( W2 = autoload(_) ; W2 = raiser(_) ) ), Ws2),
        format(atom(Rm), 'cd ''~w'' && git worktree remove --force ''~w''', [CA, KW]),
        proc_run(Rm, 60000, _, _),
        check('the writers on master: the reader, the rows, the autoload row (db360be''s, by the generator) and the SDK raiser; none of the last two again',
              Ws-Au-Ws2, [reader(th_create3), row(thread_create/3, th_create3), error_context(thread_create/3),
                          autoload(thread_create/3), raiser(uninstantiation_error), raiser_decl(uninstantiation_error)]-same-[])
    ;   format("  SKIP the writers on master: the checkout is not built~n", [])
    ).

kind_stub_run(C, Bin, Ci, _) :-
    scratch(Dir),
    os_pid(Pid),
    format(atom(Task), 'kind~w', [Pid]),
    atom_concat(Dir, '/base', BW),
    format(atom(MkBase), 'cd ''~w'' && git worktree add -q --detach ''~w'' 1c4418c && cd ''~w'' && git checkout -q db360be -- lib/module.cicili lib/sdk.cicili lib/solve.cicili lib/autoload.cicili && git -c user.name=t -c user.email=t@t commit -q -m ''stub base'' && git rev-parse HEAD', [C, BW, BW]),
    proc_run(MkBase, 120000, BO, 0),
    atom_codes(BA, BO), atomic_list_concat([Base|_], '\n', BA),
    format(atom(RmBase), 'cd ''~w'' && git worktree remove --force ''~w''', [C, BW]),
    proc_run(RmBase, 60000, _, _),
    format(atom(Prog), '~w/k.pl', [Dir]),
    absolute_file_name('coding/repo/fixtures/kind_thread_stub.txt', Stub),
    absolute_file_name('coding/repo/fixtures/thread_create.md', Props),
    absolute_file_name('coding/repo/fixtures/swipl_options.c', Src),
    atom_concat(Dir, '/work', Work),
    atom_concat(Dir, '/keep', Keep),
    format(atom(Text),
           ':- use_module(library(reasoning/coding/repo/loop)).~n:- dynamic(reason_live_stub/3).~nmain :- read_file_to_codes(~q, Cs), atom_codes(S, Cs), assertz(reason_live_stub(\'th_create3_options\', loop_patch, S)), loop_start(~q, [checkout(~q), base(~q), spec_commit(b323c42), item(\'thread_create/3\'), proposals([~q-batch]), work(~q), keep(~q), rounds(2), calls(2), base_build(modules([thread])), binary(~q), cases([thread]), costs(no), commit(none), cicili(~q), kind(option_list(thread_create/3, thread, th_create3, [~q]))]), loop_rows(~q, Rows), findall(St, member(_-St-_, Rows), Steps), loop_measure(~q, Me), loop_attempt_places(~q, [base(~q), checkout(~q)], \'loop/~w/1\', [], Pl), format("~~q.~~n", [result(Steps, Me, Pl)]).~n',
           [Stub, Task, C, Base, Props, Work, Keep, Bin, Ci, Src, Task, Task, Task, Base, C, Task]),
    atom_codes(Text, Codes),
    write_file_from_codes(Prog, Codes),
    current_prolog_flag(executable, Exe),
    format(atom(Cmd), 'cd ''~w'' && ''~w'' --embed ''~w/store'' -s ''~w'' 2>''~w/err.txt''', [Dir, Exe, Dir, Prog, Dir]),
    proc_run(Cmd, 1800000, O, E),
    atom_codes(A, O),
    (   catch(term_to_atom(result(Steps, M, Pl), A), _, fail) -> true ; Steps = A, M = none, Pl = [] ),
    check('the steps: written before the first attempt, one attempt accepted, the documents',
          E-Steps, 0-[chosen, worktree, based, specified, charter, planned, written, wbs, plans, patched(1), built(1),
                      tested(1), checked(1), controlled(1), accepted(1), documented, finalized, lessons]),
    (   M = measure(finalized, 1, 1, _, share(Wr, Mo, Pct), 23-0, 0), Wr > Mo
    ->  MOK = yes, format("  (the writers' share: ~w %)~n", [Pct])
    ;   MOK = M
    ),
    check('23 goals differed, none now, none moved; the writers'' lines more than the model''s',
          MOK, yes),
    findall(PNm, member(place(_, PNm), Pl), PNs),
    (   memberchk(th_create3, PNs), \+ memberchk(th_create3_options, PNs), \+ memberchk(th_create3_opts_init, PNs)
    ->  POK = yes ; POK = PNs ),
    check('the next attempt''s places hold the functions the last attempt added, not the writers''',
          POK, yes),
    format(atom(PF), '~w/~w/prompt-1.txt', [Keep, Task]),
    (   catch(read_file_to_codes(PF, PCs), _, fail)
    ->  atom_codes(PA, PCs),
        findall(H, ( member(H, ['## 1. The one-sentence model', '## 4. The complete C core clause index',
                                '(func th_create3_opts_init', 'How Cicili is written (the repository''s notes)']),
                     once(sub_atom(PA, _, _, _, H)) ), PHs)
    ;   PHs = no_prompt_kept
    ),
    check('the first attempt''s prompt is kept: Cicili''s guide, the written reader, the repository''s notes',
          PHs, ['## 1. The one-sentence model', '## 4. The complete C core clause index',
                '(func th_create3_opts_init', 'How Cicili is written (the repository''s notes)']),
    format(atom(Clean), 'cd ''~w'' && git worktree remove --force ''~w/work'' 2>/dev/null; git branch --list ''loop/~w/*'' --format=''%(refname:short)'' | xargs -r git branch -D >/dev/null 2>&1; rm -rf ''~w''', [C, Dir, Task, Dir]),
    proc_run(Clean, 120000, _, _).

%% ---- the knowledge step (2.36.0, stage 5's general path, 5h2) -------------------
%%
%% The model is asked facts and nothing else: its reply is read as facts of
%% swipl_ir.pl's grammar about the keys asked (coding/repo/knowledge.pl),
%% every other line dropped and counted, code among them. The kind finds
%% swipl's C function of the predicate, the module's predicates as hosts,
%% the sibling's text for the prompt, the target SDK's declarations, and
%% puts the written program before the module's dispatcher.

knowledge :-
    section('the knowledge step: facts asked, facts read, code refused'),
    Reply = 'The facts follow.\n```\nfact(alloc_thread, sibling).\n(func th_create3 ((coco_engine * e) (size_t g)) (out int) (return 1))\nfact(aliasThread,\n     helper).\nfact(nope, wrong(1)).\nfact(threadTable, state(aliases, string, int, ["main"-1])).\nfact(unasked, none).\n% a comment\n```\n',
    knowledge_parse(Reply, [alloc_thread, aliasThread, threadTable, nope], Fs, Ref),
    findall(K, member(fact(K, _), Fs), Ks),
    check('a reply read as facts of the grammar about the keys asked (a fact over two lines too); prose, code, a fact of no meaning and one of a key not asked dropped and counted',
          Ks-Ref, [aliasThread, alloc_thread, threadTable]-4),
    findall(F, ( member(F, [fact(a, call(g(arg(1), sibling(2), same(x), b, 3))), fact(a, call(g(foo(1)))),
                            fact(a, state(t, string, float, [])), fact(a, value(same(x))), fact(a, value(x)),
                            fact(sibling, h(arg(1), new)), fact(sibling, h(new(2))), fact(a, gap('why'))]),
                 knowledge_fact(F) ), Good),
    check('the grammar: a call''s arguments, a table''s types, a value, the sibling''s head, a gap', Good,
          [fact(a, call(g(arg(1), sibling(2), same(x), b, 3))), fact(a, value(same(x))), fact(sibling, h(arg(1), new)), fact(a, gap(why))]),
    read_file_to_codes('coding/repo/fixtures/swipl_thread_create.c', Cs), atom_codes(CT, Cs),
    knowledge_prompt(ask(thread_create/3, pl_thread_create, ['PL_thread_info_t->detached', alloc_thread, 'PL_thread_info_t', sibling],
                         CT, thread, [thread_create/2-th_create], '  (func th_create ((coco_engine * e) (size_t g)) (out int)'),
                     Sys, User),
    findall(H, ( member(H, ['- `PL_thread_info_t->detached` (a field of the struct): `info->detached = detached;`',
                            '- `alloc_thread` (a function): `if ( !(info = alloc_thread()) )`',
                            '- `PL_thread_info_t` (a type)', '- `sibling`: the call of', '- `gap(''Why'')`',
                            '- thread_create/2: th_create', '(func th_create ((coco_engine * e)', 'pl_thread_create(term_t goal']),
                 \+ sub_atom(User, _, _, _, H) ), HMissing),
    (   sub_atom(User, _, _, _, 'SEARCH') -> Edits = asked ; sub_atom(Sys, _, _, _, 'Write no code') -> Edits = none ; Edits = unsaid ),
    check('the prompt: each key with what it is and the line of swipl''s C it stands in, the meanings, the module''s predicates and the sibling''s text; no code asked for',
          HMissing-Edits, []-none),
    Reply2 = 'fact(CLN_NORMAL, value(int(0))).\nfact(\'GD->cleaning\', none).\nfact(GD->thread.enabled, none).\nfact(\'PL_thread_info_t->detached\', sibling).\nfact(PL_LOCK, sibling).\n',
    knowledge_parse(Reply2, ['CLN_NORMAL'-[compare], 'GD->cleaning'-[compare], 'GD->thread.enabled'-[test],
                             'PL_thread_info_t->detached'-[test, write], 'PL_LOCK'-[call]], Fs2, Ref2),
    check('a key written bare is read by its name (one Prolog reads as a variable, one with -> and . in it); a fact whose meaning fits none of its key''s roles is refused (none compared, sibling read as a truth) and counted',
          Fs2-Ref2, [fact('CLN_NORMAL', value(int(0))), fact('GD->thread.enabled', none), fact('PL_LOCK', sibling)]-2),
    knowledge_prompt(ask(thread_create/3, pl_thread_create, ['GD->cleaning'-[compare], 'PL_thread_info_t->detached'-[test, write]],
                         CT, thread, [], ''), _, User3),
    findall(H3, ( member(H3, ['(compared in a condition, so the reasoning needs its integer, `value(int(N))`: the meanings that fit are `value(V)`)',
                              '(read as a truth in a condition, where `none` reads as false, written: the meanings that fit are `none`, `value(V)`)']),
                  \+ sub_atom(User3, _, _, _, H3) ), RMissing),
    check('the prompt says each key''s roles and the meanings that fit them (2.69.1: no `state(...)` for a field written a value)', RMissing, []),
    absolute_file_name('coding/repo/fixtures/swipl_options.c', F1),
    absolute_file_name('coding/repo/fixtures/swipl_thread_create.c', F2),
    K = option_list(thread_create/3, thread, th_create3, [F1, F2]),
    kind_swipl_function(K, Text, CName, Ds),
    ( sub_atom(Text, _, _, _, 'aliasThread(int tid') -> From = second ; From = first ),
    check('swipl''s C function of the predicate by its registration, from the source that reads it whole (the first holds a cut-down copy)',
          CName-Ds-From, pl_thread_create-['O_PLMT']-second),
    knowledge_asks,
    (   repo_checkout(C)
    ->  knowledge_kind(C, K)
    ;   format("  SKIP the kind's module parts: no checkout~n", [])
    ).

%% (2.50.0) what the knowledge step asks: a sibling fact given unasked
%% takes no held one's place; a key answered the same way twice not asked a third
%% time; the prompt's word on a table the reasoning keeps
knowledge_asks :-
    S0 = [fact(sibling, h(arg(1))), fact(a, none)],
    loop_facts_keep_sibling([a], S0, [fact(sibling, h(new)), fact(a, gap(x))], S1),
    loop_facts_keep_sibling([a, sibling], S0, [fact(sibling, h(new)), fact(a, gap(x))], S2),
    loop_facts_keep_sibling([a], [fact(a, none)], [fact(sibling, h(new))], S3),
    check('a sibling fact given where the round did not ask for it does not take the place of the one held; asked, or where none is held, it is taken',
          S1-S2-S3, [fact(a, gap(x))]-[fact(sibling, h(new)), fact(a, gap(x))]-[fact(sibling, h(new))]),
    nb_setval('$loop_facts_hist', []),
    loop_facts_note_answers([fact(x, none), fact(y, none)]),
    loop_facts_note_answers([fact(x, none), fact(y, gap(w))]),
    loop_facts_note_answers([fact(z, none)]),
    nb_getval('$loop_facts_hist', H),
    loop_facts_repeated([x, y, z, w], H, Ks, Rep),
    loop_facts_to_ask([z, x, w, y, x], Ks2),
    nb_setval('$loop_facts_hist', []),
    check('a key the model answered the same way the last two times is not asked again; one answered two ways, once, or never is',
          Ks-Rep-Ks2, [y, z, w]-[x]-[w, y, z]),
    knowledge_prompt(ask(f/1, f, [t], 'int t;', m, [], ''), _, U),
    ( sub_atom(U, _, _, _, 'that Cocolog has none of, this is the answer, not `none`') -> W = said ; W = unsaid ),
    check('the prompt says a table swipl keeps and Cocolog has none of is the reasoning''s to keep', W, said),
    knowledge_table_names.

%% (2.57.0) a table's name the model gives made a name of the IR
knowledge_table_names :-
    findall(N, ( member(T, [threadTable, 'GD->thread.aliases', aliases, '9lives', '->']), kn_table_name(T, N) ), Ns),
    knowledge_parse('fact(threadTable, state(threadTable, string, int, ["main"-1])).', [threadTable], Fs, _),
    check('(2.57.0) a table''s name made a name of the IR: words of a camel case and of a C path joined by _, lower case, a digit first and nothing given named',
          Ns-Fs, [thread_table, gd_thread_aliases, aliases, t_9lives, table]-[fact(threadTable, state(thread_table, string, int, ["main"-1]))]).

knowledge_kind(C, K) :-
    scratch(Dir),
    format(atom(Mk), 'mkdir -p ''~w/modules/thread'' ''~w/lib'' && cd ''~w'' && git show 1c4418c:modules/thread/thread.cicili > ''~w/modules/thread/thread.cicili'' && git show db360be:lib/sdk.cicili > ''~w/lib/sdk.cicili''',
           [Dir, Dir, C, Dir, Dir]),
    proc_run(Mk, 60000, _, 0),
    kind_rows(K, Dir, Rows), length(Rows, NR),
    (   memberchk(thread_create/2-th_create, Rows), memberchk(thread_detach/1-th_detach, Rows) -> RH = yes ; RH = no ),
    kind_sibling_text(K, Dir, ST),
    ( sub_atom(ST, 0, _, _, '  (func th_create ((coco_engine * e) (size_t g)) (out int)') -> SH = yes ; SH = no ),
    kind_sdk_decls(Dir, Decls),
    ( memberchk(coco_m_uninstantiation_error-UN, Decls) -> true ; UN = none ),
    check('the module''s predicates as hosts, the sibling''s text, the SDK''s raiser as it is declared there (db360be''s takes the predicate)',
          NR-RH-SH-UN, 23-yes-yes-5),
    atom_concat(Dir, '/modules/thread/thread.cicili', MF),
    read_file_to_codes(MF, MCs), atom_codes(M0, MCs),
    kind_program_insert(M0, thread_create/3, '  ;;; qzx first program', M1),
    kind_program_insert(M1, thread_create/3, '  ;;; qzx second program', M2),
    aggregate_all(count, sub_atom(M2, _, _, _, ';;; <the reasoning''s program for thread_create/3>'), NB),
    (   sub_atom(M2, B2, _, _, ';;; qzx second program'), sub_atom(M2, D2, _, _, '(coco-emit-module-dispatch'), B2 < D2,
        \+ sub_atom(M2, _, _, _, ';;; qzx first program')
    ->  IH = before_dispatch ; IH = elsewhere ),
    check('the program before the module''s dispatcher, between marks: a later attempt''s in the place of the earlier one''s',
          NB-IH, 1-before_dispatch).

%% ---- the loop with no code from the model (2.36.0, 5h2) -----------------------
%%
%% thread_create/3 from 1c4418c's tree with db360be's engine files, as the
%% kind's stub run, with knowledge(facts): the stub answers the facts of
%% coding/repo/fixtures/thread_create_facts.pl, and the reasoning writes
%% the whole change. The one goal that still differs is the gap the facts
%% name, so the loop gives up after its two attempts, measured.

facts_loop :-
    section('the loop with no code from the model: facts asked, the predicate written by the reasoning'),
    (   repo_checkout(C2),
        have_swipl,
        absolute_file_name(C2, CA),
        atom_concat(CA, '/cocolog', Bin),
        exists_file(Bin),
        c_facts_store,
        notdone_version_from(Bin, 3-82-3),      % the module it builds calls what 3.82.3's SDK added
        (   getenv('CICILI', Ci0), Ci0 \== '' -> Ci = Ci0 ; Ci = '/home/user/cicili' ),
        exists_directory(Ci)
    ->  facts_stub_run(CA, Bin, Ci)
    ;   format("  SKIP the run: it wants a checkout (REPO_CHECKOUT, ../cocolog) built at 3.82.3 or later with its embedded store, swipl 9.0.4 and Cicili~n", [])
    ).

facts_stub_run(C, Bin, Ci) :-
    scratch(Dir),
    os_pid(Pid),
    format(atom(Task), 'facts~w', [Pid]),
    atom_concat(Dir, '/base', BW),
    format(atom(MkBase), 'cd ''~w'' && git worktree add -q --detach ''~w'' 1c4418c && cd ''~w'' && git checkout -q db360be -- lib/module.cicili lib/sdk.cicili lib/solve.cicili lib/autoload.cicili && git -c user.name=t -c user.email=t@t commit -q -m ''stub base'' && git rev-parse HEAD', [C, BW, BW]),
    proc_run(MkBase, 120000, BO, 0),
    atom_codes(BA, BO), atomic_list_concat([Base|_], '\n', BA),
    format(atom(RmBase), 'cd ''~w'' && git worktree remove --force ''~w''', [C, BW]),
    proc_run(RmBase, 60000, _, _),
    format(atom(Prog), '~w/f.pl', [Dir]),
    absolute_file_name('coding/repo/fixtures/thread_create.md', Props),
    absolute_file_name('coding/repo/fixtures/swipl_options.c', Src1),
    absolute_file_name('coding/repo/fixtures/swipl_thread_create.c', Src2),
    atom_concat(Dir, '/work', Work),
    atom_concat(Dir, '/keep', Keep),
    %% (2.64.0) a copy of a risk register: run I's lessons (the reasoning's
    %% own, coding/repo/risks.pl, moves with each live run)
    atom_concat(Dir, '/risks.pl', RiskF),
    read_file_to_codes('coding/repo/fixtures/risks_stub.pl', RCs0), write_file_from_codes(RiskF, RCs0),
    format(atom(Text),
           ':- use_module(library(reasoning/coding/repo/loop)).~n:- use_module(library(reasoning/coding/repo/fixtures/thread_create_facts)).~n:- dynamic(reason_live_stub/3).~nmain :- thread_create_facts(Fs), findall(L, ( member(F, Fs), format(atom(L), \'~~q.\', [F]) ), Ls), atomic_list_concat(Ls, \'\\n\', S), assertz(reason_live_stub(pl_thread_create, loop_facts, S)), loop_start(~q, [checkout(~q), base(~q), spec_commit(b323c42), item(\'thread_create/3\'), proposals([~q-batch]), work(~q), keep(~q), rounds(2), calls(4), base_build(modules([thread])), binary(~q), cases([thread]), costs(no), commit(none), cicili(~q), knowledge(facts), risks(~q), kind(option_list(thread_create/3, thread, th_create3, [~q, ~q]))]), loop_rows(~q, Rows), findall(St, member(_-St-_, Rows), Steps), loop_measure(~q, Me), findall(St-D, ( member(_-St-D, Rows), memberchk(St, [charter, plans, controlled(1), lessons]) ), Pm), format("~~q.~~n", [result(Steps, Me, Pm)]).~n',
           [Task, C, Base, Props, Work, Keep, Bin, Ci, RiskF, Src1, Src2, Task, Task]),
    atom_codes(Text, Codes),
    write_file_from_codes(Prog, Codes),
    current_prolog_flag(executable, Exe),
    format(atom(Cmd), 'cd ''~w'' && ''~w'' --embed ''~w/store'' -s ''~w'' 2>''~w/err.txt''', [Dir, Exe, Dir, Prog, Dir]),
    proc_run(Cmd, 1800000, O, E),
    atom_codes(A, O),
    (   catch(term_to_atom(result(Steps, M, Pm), A), _, fail) -> true ; Steps = A, M = none, Pm = [] ),
    check('the steps: the module''s row written, an attempt built and tested, a second that asked which facts are wrong, given up',
          E-Steps, 0-[chosen, worktree, based, specified, charter, planned, written, wbs, plans, patched(1), built(1), tested(1), checked(1), controlled(1),
                      cycle(2), patched(2), tested(2), checked(2), controlled(2), given_up(rounds(2)), lessons]),
    facts_pmbok(Pm, RiskF),
    (   M = measure(_, 2, Calls, _, _, Before-After, Broken) -> MR = Calls-Before-After-Broken ; MR = M ),
    check('three calls of the model, facts alone (since 2.38.0 a round fewer: the first asks the fields by their struct''s type); 23 goals differed, one now, none moved', MR, 3-23-1-0),
    format(atom(MF2), '~w/~w/measure-2.pl', [Keep, Task]),
    format(atom(SF), '~w/~w/spec.pl', [Keep, Task]),
    (   catch(( loop_read_kept(MF2, Fs2), loop_read_kept(SF, spec(_, _, _, Goals)-_) ), _, fail),
        findall(G, ( member(current(_, Id, Cur), Fs2), memberchk(required(_, Id, Req), Fs2), Cur \== Req,
                     memberchk(g(Id, G, _, _), Goals) ), Diff)
    ->  true ; Diff = none ),
    check('the goal that still differs is the gap the facts name: no lookup of a thread by name',
          Diff, ['thread_create(true, _, [inherit_from(nosuch)])']),
    %% (2.67.0) the fault finder ran before the second attempt's question:
    %% the reference reproduces the goal that differs, and no meaning of the
    %% facts on its path (the gap get_thread among them) makes it answer as
    %% swipl's, so the question is asked
    format(atom(FF2), '~w/~w/fault-2.pl', [Keep, Task]),
    (   catch(loop_read_kept(FF2, fault(FCh, _, _, FTIds)), _, fail),
        catch(loop_read_kept(SF, spec(_, _, _, FGoals)-_), _, fail),
        memberchk(g(FGId, 'thread_create(true, _, [inherit_from(nosuch)])', _, _), FGoals)
    ->  ( FTIds == [FGId] -> FT = [goal] ; FT = FTIds ), FW = FCh-FT
    ;   FW = none
    ),
    check('the fault finder ran before the second attempt''s question: its target the goal that differs, no change taken (2.67.0)',
          FW, []-[goal]),
    %% (2.63.0) the second attempt's piece, named in its repair question
    format(atom(RF), '~w/~w/facts-prompt-0-2.txt', [Keep, Task]),
    (   catch(read_file_to_codes(RF, RCs), _, fail), atom_codes(RA, RCs),
        sub_atom(RA, _, _, _, 'This attempt works on one piece of the item'), sub_atom(RA, _, _, _, 'inherit_from(nosuch)'),
        \+ sub_atom(RA, _, _, _, 'detached(maybe)')
    ->  PW = piece ; PW = none ),
    check('the second attempt works on one piece: its repair question names the piece and shows its goals alone (2.63.0)',
          PW, piece),
    format(atom(Df), 'cd ''~w'' && git diff --numstat ~w loop/~w/1 -- modules/thread/thread.cicili && git show loop/~w/1:modules/thread/thread.cicili | grep -c ''the reasoning.s program for thread_create/3''', [C, Base, Task, Task]),
    proc_run(Df, 60000, DO, _), atom_codes(DA, DO),
    (   sub_atom(DA, _, _, _, 'modules/thread/thread.cicili'), sub_atom(DA, _, _, 0, '2\n') -> DW = program_and_row ; DW = DA ),
    format(atom(PF), '~w/~w/facts-prompt-1-1.txt', [Keep, Task]),
    (   catch(read_file_to_codes(PF, PCs), _, fail), atom_codes(PA, PCs),
        sub_atom(PA, _, _, _, '# The keys'), \+ sub_atom(PA, _, _, _, 'SEARCH')
    ->  PK = facts_asked ; PK = other ),
    check('the module holds the reasoning''s program between its marks; the model was asked facts, never edits',
          DW-PK, program_and_row-facts_asked),
    format(atom(Clean), 'cd ''~w'' && git worktree remove --force ''~w/work'' 2>/dev/null; git branch --list ''loop/~w/*'' --format=''%(refname:short)'' | xargs -r git branch -D >/dev/null 2>&1; rm -rf ''~w''', [C, Dir, Task, Dir]),
    proc_run(Clean, 120000, _, _).


%% (2.64.0) the PMBOK frame of the stub loop: the charter's ten areas, the
%% plans' order from the risk register, the control after attempt 1, and
%% the lessons written back into the register
facts_pmbok(Pm, RiskF) :-
    (   memberchk(charter-charter(_, _, limits(R, K, T), _, Areas), Pm)
    ->  findall(A-S, member(area(A, S, _), Areas), AS)
    ;   R = none, K = none, T = none, AS = none
    ),
    check('the charter: the limits, and PMBOK''s ten knowledge areas in its order, each applies or not needed',
          R-K-T-AS, rounds(2)-calls(4)-tokens(none)-[integration-applies, scope-applies, schedule-applies, cost-applies, quality-applies,
                                                    resource-not_needed, communications-applies, risk-applies, procurement-not_needed, stakeholder-not_needed]),
    (   memberchk(plans-plans(_, node(_, _, _, Cs), _, _, risks(_, Rs), PF), Pm)
    ->  findall(Id, member(node(Id, _, _, _), Cs), Order),
        findall(Id-Sc, member(risk(Id, _, Sc, _), Rs), RIs),
        (   catch(read_file_to_codes(PF, PCs), _, fail), atom_codes(PA, PCs),
            sub_atom(PA, _, _, _, '## The knowledge areas'), sub_atom(PA, _, _, _, '## The risks')
        ->  PW = written
        ;   PW = none
        )
    ;   Order = none, RIs = none, PW = none
    ),
    check('the plans: the register''s pieces first under the root, the highest score first; the management plan written',
          Order-RIs-PW, ['3', '2', '1']-['3'-2, '2'-1]-written),
    (   memberchk(controlled(1)-control(_, calls(C1, 4), forecast(_, FS), changed(Ch), broke(Br)), Pm)
    ->  length(Ch, NCh), ( NCh > 10 -> CW = many ; CW = NCh )
    ;   C1 = none, FS = none, CW = none, Br = none
    ),
    check('the control after attempt 1: the calls, no token limit, the facts attempt 1 gave, no piece broken',
          C1-FS-CW-Br, 2-no_limit-many-[]),
    (   memberchk(lessons-lessons(Ls, _, _, _), Pm)
    ->  findall(Id-Out, member(lesson(Id, _, Out, _), Ls), IOs)
    ;   IOs = none
    ),
    (   catch(loop_read_kept(RiskF, risks(All)), _, fail)
    ->  findall(Sc, member(risk(_, _, Sc, _), All), Scs)
    ;   Scs = none
    ),
    %% the register: the open piece's score 2 + 2, the piece done at
    %% attempt 1 1 - 1 (out), the piece of no block here kept
    check('the lessons: each piece under the root done at its attempt or open; the register''s scores moved by them',
          IOs-Scs, ['3'-open, '2'-done(1), '1'-done(1)]-[1, 4]).

%% ---- C and C++ read by cicilang, made facts (2.37.0) ------------------------------
%%
%% cicilang (github.com/saman-pasha/cicilang) reads a file whole into its
%% AST in a child process, and coding/repo/c_facts.pl makes it facts and
%% c_reader.pl's tree. Where cicilang is not built, the section says SKIP.

c_facts :-
    section('C and C++ read by cicilang, made facts'),
    (   c_facts_available([])
    ->  c_facts_checks
    ;   format("  SKIP: no cicilang built (CICILANG_HOME, library/cicilang.so), or a Cocolog with no embedded store~n", [])
    ).

c_facts_checks :-
    absolute_file_name('coding/repo/fixtures/swipl_thread_create.c', F),
    swipl_ir_defines(D0), Os = [defines(['O_PLMT'|D0])],
    c_facts_ast(F, Os, U),
    c_facts_of_unit(U, F, Fs),
    findall(N-St-L, member(c_function(N, St, _, _, at(_, L)), Fs), Fns),
    findall(N, member(c_prototype(N, _, _), Fs), Pro),
    (   memberchk(c_field(pl_thread_create, 'PL_thread_info_t->detached', _), Fs),
        memberchk(c_call(pl_thread_create, aliasThread, at(_, 127)), Fs),
        memberchk(c_local(pl_thread_create, info, 'PL_thread_info_t *', at(_, 51)), Fs)
    ->  Inside = yes ; Inside = no ),
    check('swipl''s file read by cicilang: its definitions at their lines, its declarations, a field by its struct''s type, a call, a local',
          Fns-Pro-Inside,
          [aliasThread-none-13, pl_thread_create-none-48, get_thread-static-196, unify_thread_id-none-246]-[get_thread, unify_thread_id]-yes),
    read_file_to_codes(F, Cs),
    findall(N, ( member(N, [aliasThread, pl_thread_create, get_thread, unify_thread_id]),
                 c_facts_function(U, N, function(_, Pa, Ba)),
                 c_function(Cs, N, [defined(['O_PLMT'])], function(_, Pb, Bb)),
                 exclude(==(macro('GET_LD')), Bb, Bb1),
                 Pa-Ba == Pb-Bb1 ), Same),
    check('each definition as c_reader.pl''s tree, the same tree (GET_LD, which the API facts call nothing, defined empty)',
          Same, [aliasThread, pl_thread_create, get_thread, unify_thread_id]),
    absolute_file_name('coding/repo/fixtures/swipl_options.c', Fx),
    option_spec([Fx], thread_create/3, Spec),
    thread_create_facts(TF),
    POs = [defined(['O_PLMT']), spec(Spec), facts(TF), pred(thread_create), hosts([thread_create/2-th_create, thread_detach/1-th_detach])],
    swipl_program(Cs, pl_thread_create, POs, R1),
    swipl_program(Cs, pl_thread_create, [unit(U)|POs], R2),
    ( R1 = program(_, _), R1 == R2 -> SP = same ; SP = differ ),
    ( catch(swipl_program(Cs, pl_thread_create, [unit(unit([]))|POs], R3), _, fail) -> E3 = R3 ; E3 = none ),
    check('the predicate''s program from cicilang''s reading is the program from c_reader''s; a unit without the function gives none', SP-E3, same-none),
    c_facts_ast(F, [auto_types(false)|Os], U0),
    c_facts_function(U0, pl_thread_create, function(_, _, B0)),
    c_facts_function(U, pl_thread_create, function(_, _, B1)),
    ( B0 = [S0|_] -> true ; S0 = none ), ( B1 = [S1|_] -> true ; S1 = none ),
    check('a type of a header not read: `T * v;'' at first a product, read again a declaration of T an opaque type',
          S0-S1, expr(bin(*, id('PL_thread_info_t'), id(info)))-decl('PL_thread_info_t *', info, none)),
    %% the file itself each time (no opaque type, so no copy): the store
    %% holds its read under Os from the section's first read
    c_facts_ast(F, [auto_types(false), defines(D0)], UN),
    c_facts_of_unit(UN, F, FsN),
    aggregate_all(count, member(c_function(_, _, _, _, _), FsN), NN),
    c_facts_ast(F, [auto_types(false)|Os], UD), c_facts_of_unit(UD, F, FsD),
    aggregate_all(count, member(c_function(_, _, _, _, _), FsD), ND),
    %% (2.44.0) the file itself read, no copy: cicilang's store keys a read
    %% by its macros since 1.6.161
    check('under other -D''s the file is read again, never served as its first read (cicilang''s store keys a read by its macros)', NN-ND, 0-4),
    scratch(Dir),
    atom_concat(Dir, '/h.h', H), atom_concat(Dir, '/m.c', MC), atom_concat(Dir, '/k.cpp', KC), atom_concat(Dir, '/bad.c', BC),
    loop_write_file(H, 'typedef struct thread_info { int pl_tid; int detached; } PL_thread_info_t;\n#define FRG(n, a, f, fl) { n, a, f, fl }\nint helper(int x);\n'),
    loop_write_file(MC, '#include "h.h"\nstruct reg { const char *name; int arity; void *fn; int flags; };\nstatic int pl_t(int x) { PL_thread_info_t *info = 0; if (info->detached) return helper(x); return x; }\nstatic struct reg table[] = { FRG("t", 1, pl_t, 0), FRG("u", 2, pl_t, 0) };\n'),
    c_facts_read(MC, [], FM),
    findall(V, member(c_row(table, V, _), FM), Rows),
    (   memberchk(c_define('FRG', _, at(H, 2)), FM), memberchk(c_typedef('PL_thread_info_t', 'struct thread_info', at(H, 1)), FM),
        memberchk(c_member(thread_info, detached, int), FM), memberchk(c_include(MC, H), FM),
        memberchk(c_call(pl_t, helper, _), FM), memberchk(c_field(pl_t, 'PL_thread_info_t->detached', _), FM)
    ->  HF = yes ; HF = no ),
    atom_string(t, ST), atom_string(u, SU),
    check('a header''s facts at its own lines (a #define, a typedef, a struct''s members); a table''s rows through its macro',
          HF-Rows, yes-[[ST, 1, pl_t, 0], [SU, 2, pl_t, 0]]),
    loop_write_file(KC, 'namespace geo {\nstruct Point { int x; int y; int sum() const { return x + y; } };\nint twice(const Point &p) { return 2 * p.sum(); }\n}\nclass Box { public: int w; Box(int w0) : w(w0) {} int area(int h) { return w * h; } };\nstruct Derived : public Box { Derived() : Box(1) {} };\nint main() { geo::Point p{1, 2}; Box b(3); return geo::twice(p) + b.area(4); }\n'),
    c_facts_read(KC, [], FK),
    findall(X, ( member(X, [c_struct('geo::Point', struct, at(KC, 2)), c_member('geo::Point', x, int),
                            c_function('Box::area', method, 'int (int)', [h-int], at(KC, 5)),
                            c_function('geo::twice', none, 'int (const Point &)', [p-'const Point &'], at(KC, 3)),
                            c_base('Derived', 'Box'), c_call(main, 'geo::twice', at(KC, 7)), c_call(main, 'Box::area', at(KC, 7)),
                            c_local(main, p, 'geo::Point', at(KC, 7))]),
                 \+ memberchk(X, FK) ), KMissing),
    check('C++: a namespace''s and a class''s names qualified, a method a function of its class, a base, calls by qualified name and by the receiver''s class',
          KMissing, []),
    loop_write_file(BC, 'int f(void) { return @; }\n'),
    catch(( c_facts_ast(BC, [], _), BR = read ), error(BE, _), ( BE = cicilang(error(syntax_error(cicilang_ast(BF, BW, BX)), _)), ( BW = line(BL) ; BX = line(BL) ) -> BR = syntax_error(BF, BL) ; BR = BE )),
    check('what cicilang does not read is its error, named at the file and its line, never a guess', BR, syntax_error(BC, 1)).

%% ---- the work breakdown and the phases (2.63.0; 2.64.0 PMBOK's five) ---------------------------
%%
%% The owner's requests after 2.62.0: each cycle of the loop works on one
%% piece of a work breakdown structure, a piece of the previous cycle's
%% work or of its parent's, and checks which pieces are done and tested;
%% the work is initiating, working and finalizing; bumping the version is
%% finalizing, where the repository has one.
wbs_section :-
    section('the work breakdown, its schedule and risks, and the phases'),
    absolute_file_name('coding/repo/fixtures/thread_create.md', F1),
    absolute_file_name('coding/repo/fixtures/thread_create_there.md', F2),
    notdone_proposals(F1, batch, P1), notdone_proposals(F2, batch, P2), append(P1, P2, Ps),
    findall(g(Id, G, batch, proposal(F)), nth1(Id, Ps, proposal(F, G, _)), Goals),
    %% the second block's goals want three kinds of answer
    Req = [16-'error(type_error(callable,1))', 17-'error(uninstantiation_error(foo))', 18-'error(uninstantiation_error(foo))',
           19-'error(permission_error(create,thread,main))', 20-'error(permission_error(create,thread,a1))',
           21-'error(existence_error(thread,nosuch))', 22-'answers([x])'],
    wbs_build('thread_create/3', spec(Goals, Req), Tree),
    Tree = node('0', _, All, Cs),
    findall(Id-N-K, ( member(node(Id, _, Ids, Ch), Cs), length(Ids, N), length(Ch, K) ), Shape),
    length(All, NAll),
    check('the item''s tree: a piece each claim block, the second block a piece each kind of answer its goals want',
          NAll-Shape, 26-['1'-15-0, '2'-7-5, '3'-4-0]),
    wbs_node(Tree, '2.3', node(_, N23, I23, _)),
    check('a piece''s name and goals', N23-I23, 'the goals that raise permission_error(create, ...)'-[19, 20]),
    %% a measure: every goal answered as swipl's but goal 20
    findall(current(p, Id, a), ( between(1, 26, Id), Id \== 20 ), Cur), findall(required(p, Id, a), between(1, 26, Id), Rq),
    append([current(p, 20, b)|Cur], Rq, M1),
    wbs_status(Tree, M1, [], S1),
    findall(Id, member(Id-open, S1), Open1),
    check('done and tested where every goal of the piece is, open up to the root where one is not', Open1, ['0', '2', '2.3']),
    wbs_next(Tree, S1, ['0'-false], T1, X1), X1 = node(Id1, _, _, _),
    wbs_next(T1, S1, ['2'-false, '0'-false], T2, X2), X2 = node(Id2, _, _, _),
    wbs_next(T2, S1, ['2.3'-false, '2'-false, '0'-false], T3, X3), X3 = node(Id3, _, _, _),
    wbs_next(T3, S1, ['2.3'-false, '2.3'-false, '2'-false, '0'-false], _, X4), X4 = node(Id4, N4, I4, _),
    check('each cycle one piece of the last one''s work: the root, its open block, the block''s open piece, that piece again, then split, a goal each',
          [Id1, Id2, Id3, Id4-N4-I4], ['2', '2.3', '2.3', '2.3.1'-'goal 19'-[19]]),
    %% the piece done, a sibling open that was never done: a piece of the
    %% parent's work
    findall(current(p, Id, a), ( between(1, 26, Id), Id \== 20, Id \== 22 ), Cur0), append([current(p, 20, b), current(p, 22, b)|Cur0], Rq, M0),
    wbs_status(Tree, M0, [], S0),
    findall(current(p, Id, a), ( between(1, 26, Id), Id \== 22 ), Cur2), append([current(p, 22, b)|Cur2], Rq, M2),
    wbs_status(Tree, M2, S0, S2),
    ( member(_-broken, S2) -> NB = broken ; NB = none ),
    wbs_next(Tree, S2, ['2.3'-true, '2'-false, '0'-false], _, X5), X5 = node(Id5, _, _, _),
    check('the last cycle''s piece done: the next open piece under its parent', NB-Id5, none-'2.5'),
    %% a piece done before and open now is broken, and comes first
    wbs_status(Tree, M1, S2, S3),
    ( memberchk('2.3'-broken, S3) -> B3 = broken ; B3 = S3 ),
    wbs_next(Tree, S3, ['2.5'-false, '2'-false, '0'-false], _, X6), X6 = node(Id6, _, _, _),
    check('a piece done before and open now is broken, and the next cycle works on it first', B3-Id6, broken-'2.3'),
    wbs_text(Tree, S1, WT),
    ( sub_atom(WT, _, _, _, '    - 2.3 the goals that raise permission_error(create, ...) (2 goals): open') -> WS = said ; WS = WT ),
    check('the tree as text, a line a piece and its status', WS, said),
    findall(P, ( member(St, [chosen, charter, planned, written, wbs, plans, patched(2), built(2), tested(2), checked(2), controlled(2), cycle(2),
                             accepted(2), given_up(rounds(2)), documented, finalized, committed, lessons]),
                 wbs_phase(St, P) ), Phs),
    check('each step in its process group (2.64.0, PMBOK''s five): initiating, planning, executing, monitoring and controlling, closing',
          Phs, [initiating, initiating, planning, planning, planning, planning, executing, executing,
                monitoring_controlling, monitoring_controlling, monitoring_controlling, monitoring_controlling,
                closing, closing, closing, closing, closing, closing]),
    wbs_schedules(Tree, Rq),
    wbs_control,
    wbs_gaps65,
    wbs_versions.

%% (2.64.0) the schedule: where more pieces under the root are open than
%% rounds are left, a cycle works on more than one; the register's pieces
%% first
wbs_schedules(Tree, Rq) :-
    %% a goal of each block differs: 1, 20, 24
    findall(current(p, Id, a), ( between(1, 26, Id), \+ memberchk(Id, [1, 20, 24]) ), Cur),
    append([current(p, 1, b), current(p, 20, b), current(p, 24, b)|Cur], Rq, M),
    wbs_status(Tree, M, [], S),
    findall(L-Ids, ( member(L, [3, 2, 1]), wbs_schedule(Tree, S, ['0'-false], L, _, Ps), findall(Id, member(node(Id, _, _, _), Ps), Ids) ), LIs),
    check('three blocks open: three rounds left, one piece a cycle; two, two pieces; the last round, every open piece',
          LIs, [3-['1'], 2-['1', '2'], 1-['1', '2', '3']]),
    wbs_node(Tree, '2', node(_, N2, _, _)), wbs_node(Tree, '3', node(_, N3, _, _)),
    wbs_order(Tree, [N3-1, N2-2, 'a claim of no piece'-5], T2),
    T2 = node(_, _, _, Cs2), findall(Id, member(node(Id, _, _, _), Cs2), Order),
    wbs_schedule(T2, S, ['0'-false], 3, _, [node(F2, _, _, _)]),
    wbs_schedule(T2, S, ['0'-false], 2, _, P2), findall(Id, member(node(Id, _, _, _), P2), I2),
    check('the risk register''s pieces first under the root, the highest score first (their ids kept): the cycles take them first',
          Order-F2-I2, ['2', '3', '1']-'2'-['2', '3']),
    wbs_order(Tree, [N2-0], T3), T3 = node(_, _, _, Cs3), findall(Id, member(node(Id, _, _, _), Cs3), Order3),
    check('a score of 0 moves no piece', Order3, ['1', '2', '3']).

%% (2.64.0) the cost's stop rule, the control's forecast, and a cycle of
%% two pieces named in its question, over rows made here
wbs_control :-
    T = pmbok_check,
    retractall(loop_row(T, _, _, _)),
    assertz(loop_row(T, 1, chosen, config([]))),
    assertz(loop_row(T, 2, patched(1), patch(nofile, 1, [], written, model(1, 600, 500)))),
    assertz(loop_row(T, 3, tested(1), results(measured, [3], [], [], none))),
    assertz(loop_row(T, 4, checked(1), checked(['1'-done, '2'-open], ['1']))),
    ( loop:loop_after_tested(T, [rounds(3), calls(4), tokens(2000)], 1, cycle, N1) -> true ; N1 = none ),
    ( loop:loop_after_tested(T, [rounds(3), calls(4), tokens(3000)], 1, cycle, N2) -> true ; N2 = none ),
    ( loop:loop_after_tested(T, [rounds(3), calls(4)], 1, cycle, N3) -> true ; N3 = none ),
    check('the cost''s stop rule: the next attempt, costing as the last (1100 tokens), would pass tokens(2000); not tokens(3000), nor where no limit is set',
          [N1, N2, N3], [given_up(tokens(1100)), cycle(2), cycle(2)]),
    ( loop_do(T, [rounds(3), calls(4), tokens(3000)], controlled(1)) -> true ; true ),
    ( loop_data(T, controlled(1), control(Tk, Cl, Fc, _, Br)) -> true ; Tk = none, Cl = none, Fc = none, Br = none ),
    check('the control: the tokens and calls used, the forecast for the two rounds left over tokens(3000), no piece broken',
          Tk-Cl-Fc-Br, tokens(1100, 1100, 3000)-calls(1, 4)-forecast(3300, over)-broke([])),
    assertz(loop_row(T, 6, cycle(2), cycle('2', 'the second block', [16, 17], none, schedule(1, [p('3', 'the third block', [23])])))),
    ( loop:loop_cycle_ids(T, 2, Id, _, Ids) -> true ; Id = none, Ids = none ),
    ( loop:loop_cycle_sentence(T, 2, Sn) -> true ; Sn = '' ),
    (   sub_atom(Sn, _, _, _, 'works on 2 pieces'), sub_atom(Sn, _, _, _, 'this is the last round'),
        sub_atom(Sn, _, _, _, '`2` the second block (2 goals); `3` the third block (1 goals)')
    ->  SW = named
    ;   SW = Sn
    ),
    check('a cycle of two pieces: the goals of both asked, each piece named in the question, the round said',
          Id-Ids-SW, '2'-[16, 17, 23]-named),
    %% the lessons: the attempt from which a piece stayed done, or open;
    %% the register's scores moved by them
    findall(O, ( member(NS, [[1-['2'-open], 2-['2'-done], 3-['2'-done]], [1-['2'-done], 2-['2'-broken]], [1-['2'-done]]]),
                 loop:loop_lesson_outcome('2', NS, O) ), Outs),
    scratch(RD), atom_concat(RD, '/risks.pl', RF),
    atom_codes('risks([risk(i,a,1,x),risk(i,b,1,y),risk(other,z,3,w)]).\n', RC), write_file_from_codes(RF, RC),
    loop:loop_risks_write(RF, i, [lesson('1', a, open, 0), lesson('2', b, done(1), 1), lesson('3', c, done(2), 1)], []),
    (   loop_read_kept(RF, risks(All)) -> findall(I-Nm-Sc, member(risk(I, Nm, Sc, _), All), Rs) ; Rs = none ),
    check('the lessons: a piece done from the attempt it stayed done at, else open; the register: open +2, done after attempt 1 +1, done at attempt 1 -1, another item''s kept',
          Outs-Rs, [done(2), open, done(1)]-[other-z-3, i-a-3, i-c-1]),
    retractall(loop_row(T, _, _, _)).

%% (2.65.0) run J's three gaps: the cost forecast by the call, the check
%% before the build, the lessons of earlier runs
wbs_gaps65 :-
    T = gaps65_check,
    retractall(loop_row(T, _, _, _)),
    assertz(loop_row(T, 1, chosen, config([]))),
    assertz(loop_row(T, 2, patched(1), patch(nofile, 1, [], written, model(1, 600, 400)))),
    assertz(loop_row(T, 3, tested(1), results(measured, [3], [], [], none))),
    assertz(loop_row(T, 4, patched(2), patch(nofile, 1, [], written, model(3, 3000, 2000)))),
    assertz(loop_row(T, 5, tested(2), results(measured, [3], [], [], none))),
    assertz(loop_row(T, 6, checked(2), checked([], []))),
    ( loop:loop_after_tested(T, [rounds(3), calls(12), tokens(8000)], 2, cycle, N1) -> true ; N1 = none ),
    ( loop:loop_after_tested(T, [rounds(3), calls(12), tokens(7000)], 2, cycle, N2) -> true ; N2 = none ),
    check('the stop rule by the call: 6000 tokens in 4 calls, the next call 1500 at their mean; tokens(8000) goes on (2.64.0 took the last attempt''s 5000 and stopped), tokens(7000) stops',
          N1-N2, cycle(3)-given_up(tokens(6000))),
    loop:loop_attempt_tokens_start(T, []),
    ( loop:loop_call_fits(T, [tokens(8000)], 4, 0, 12) -> F1 = fits ; F1 = no ),
    ( loop:loop_call_fits(T, [tokens(7000)], 4, 0, 12) -> F2 = fits ; F2 = no ),
    ( loop:loop_call_fits(T, [], 4, 8, 12) -> F3 = fits ; F3 = no ),
    check('each call of an attempt held to the limit: its tokens so far and one call more at the mean; and to the calls',
          [F1, F2, F3], [fits, no, no]),
    ( loop_do(T, [rounds(3), calls(12), tokens(8000)], controlled(2)) -> true ; true ),
    ( loop_data(T, controlled(2), control(_, _, Fc, _, _)) -> true ; Fc = none ),
    %% (2.66.0) each request held to the limit exactly: the live client's
    %% budget, what tokens(8000) leaves after the attempts' 6000
    loop:loop_attempt_tokens_start(T, [tokens(8000)]),
    loop:loop_live_tokens(L0), nb_getval('$reason_live_budget', B1), BL is B1 - L0,
    ( lv_budget_cap('s', 'u', 64000, M1) -> true ; M1 = none ),
    reason_live_budget(none),
    ( lv_budget_cap('s', 'u', 64000, M2) -> true ; M2 = none ),
    reason_live_budget(L0), ( lv_budget_cap('s', 'u', 64000, M3) -> true ; M3 = none ),
    LB is L0 + 3001, reason_live_budget(LB),
    ( lv_budget_retry(json([model-m, max_tokens-8000]), R1) -> true ; R1 = none ),
    reason_live_budget(L0),
    ( lv_budget_retry(json([max_tokens-8000]), R2) -> true ; R2 = none ),
    reason_live_budget(none),
    check('each request held to the limit: its max_tokens what the budget leaves less its prompt (2000 - 1); none sent under 1000 tokens left; a second try held the same way; no budget, no hold',
          BL-M1-M2-M3-R1-R2, 2000-1999-64000-none-json([model-m, max_tokens-3000])-none),
    check('the forecast for the round left at the mean attempt (3000): over, not stop', Fc, forecast(9000, over)),
    retractall(loop_row(T, _, _, _)),
    %% (2.68.0) the API refused the attempt's calls: the loop stops there
    T5 = refused_check, retractall(loop_row(T5, _, _, _)),
    assertz(loop_row(T5, 1, chosen, config([]))),
    assertz(loop_row(T5, 2, patched(1), patch(nofile, 0, [open([k])], nothing, model(1, 0, 0)))),
    assertz(loop_row(T5, 3, tested(1), results(unbuilt(x), unknown, [], [], none))),
    get_time(Now5), Before5 is Now5 - 10, After5 is Now5 + 1,
    nb_setval('$loop_attempt_t0', Now5),
    findall(St-Nx, ( member(St-At, [404-After5, 401-After5, 429-After5, 500-After5, 404-Before5]),
                     nb_setval('$reason_live_failure', failed(St, At)),
                     ( loop:loop_after_tested(T5, [rounds(3), calls(12)], 1, cycle, Nx) -> true ; Nx = none ) ), RNs),
    nb_setval('$reason_live_failure', failed(none, 0)),
    retractall(loop_row(T5, _, _, _)),
    check('the API refused the attempt''s calls (a request, a key or a model it does not take): the loop gives up at once; a failure that can pass, or one before the attempt, is no refusal (2.68.0: run L''s first try ran three rounds with no answer)',
          RNs, [404-given_up(model_refused(404)), 401-given_up(model_refused(401)), 429-cycle(2), 500-cycle(2), 404-cycle(2)]),
    %% the check before the build
    scratch(D),
    atom_concat(D, '/spec.pl', SF),
    atom_codes('spec(a,b,c,[g(1,\'thread_create(true, _, [inherit_from(nosuch)])\',batch,x)])-[required(p,1,\'error(existence_error(thread,nosuch))\')].\n', SC),
    write_file_from_codes(SF, SC),
    assertz(loop_row(T, 1, specified, spec(SF, 1, 0, [1], []))),
    nb_setval('$si_dropped', [made([type_error(thread, '_')], [isTextAtom-value(bool(false))]),
                              made([existence_error(thread, '_')], ['THREAD_STATUS_INVALID'-value(bool(false))]),
                              made([type_error(thread, '_')], [old-value(1)])]),
    ( loop:loop_unwanted_made(T, thread_create/3, [fact(old, value(1))], Made) -> true ; Made = none ),
    check('the check before the build: a raise the attempt''s new facts decide and no goal wants (not one a goal wants, nor one of facts the attempt began with)',
          Made, [made(type_error(thread, '_'), [isTextAtom-value(bool(false))])]),
    nb_setval('$si_dropped', []),
    retractall(loop_row(T, _, _, _)),
    Ask = ask(thread_create/3, pl_thread_create, [], 'int x;', thread, [], ''),
    (   knowledge_check_prompt(Ask, [fact(isTextAtom, value(bool(false)))], Made, _, U1),
        sub_atom(U1, _, _, _, 'finds a raise that no goal wants'), sub_atom(U1, _, _, _, '`isTextAtom` (given `value(bool(false))`)')
    ->  CP = said ; CP = none ),
    check('the check''s question names the raise and its facts', CP, said),
    %% the lessons: the facts a cycle corrected, kept in the register, and
    %% asked again where an attempt gives them as before
    atom_concat(D, '/f1.pl', FF1), atom_concat(D, '/f2.pl', FF2),
    atom_codes('[fact(a,gap(x)),fact(b,value(1)),fact(c,helper)].\n', C1), write_file_from_codes(FF1, C1),
    atom_codes('[fact(a,helper),fact(b,value(1)),fact(c,helper),fact(d,value(2))].\n', C2), write_file_from_codes(FF2, C2),
    assertz(loop_row(T, 1, chosen, config([]))),
    assertz(loop_row(T, 2, patched(1), patch(FF1, 1, [], written, model(1, 1, 1)))),
    assertz(loop_row(T, 3, tested(1), results(measured, [5, 6, 9], [], [], none))),
    assertz(loop_row(T, 4, cycle(2), cycle('3', p3, [5, 6], none, schedule(2, [])))),
    assertz(loop_row(T, 5, patched(2), patch(FF2, 1, [], written, model(1, 1, 1)))),
    assertz(loop_row(T, 6, tested(2), results(measured, [9], [], [], none))),
    atom_concat(D, '/f3.pl', FF3),
    atom_codes('[fact(a,helper),fact(b,value(1)),fact(c,sibling),fact(d,value(2))].\n', C3), write_file_from_codes(FF3, C3),
    assertz(loop_row(T, 7, cycle(3), cycle('4', p4, [9], none, schedule(1, [])))),
    assertz(loop_row(T, 8, patched(3), patch(FF3, 1, [], written, model(1, 1, 1)))),
    assertz(loop_row(T, 9, tested(3), results(measured, [9], [], [], none))),
    ( loop:loop_lesson_fixes(T, i, Fixes) -> true ; Fixes = none ),
    check('the facts a cycle corrected: a key given otherwise where its pieces then differed less (no new key, no key unchanged, no change of a cycle whose pieces differed as much after it)',
          Fixes, [wrong(i, a, gap(x), helper)]),
    retractall(loop_row(T, _, _, _)),
    atom_concat(D, '/risks.pl', RF),
    atom_codes('risks([risk(i,p,1,x),wrong(i,a,gap(y),sibling),wrong(i,e,none,helper),wrong(other,a,gap(z),helper)]).\n', RC), write_file_from_codes(RF, RC),
    loop:loop_risks_write(RF, i, [], [wrong(i, a, gap(x), helper)]),
    (   loop_read_kept(RF, risks(All)) -> findall(W, ( member(W, All), W = wrong(_, _, _, _) ), Ws) ; Ws = none ),
    check('the register keeps the corrections: one in the place of a key''s like meaning (a gap for a gap), the others kept',
          Ws, [wrong(i, e, none, helper), wrong(other, a, gap(z), helper), wrong(i, a, gap(x), helper)]),
    ( loop:loop_lessons_due([item(i), risks(RF)], [fact(b, value(1))], [fact(a, gap('not supported')), fact(b, value(1)), fact(e, helper)], Due) -> true ; Due = none ),
    check('a fact the attempt gave as an earlier run did before its correction is due (a gap for a gap); one given as corrected is not',
          Due, [lesson(a, gap('not supported'), gap(x), helper)]),
    (   knowledge_lessons_prompt(Ask, [fact(a, gap(n))], Due, _, U2),
        sub_atom(U2, _, _, _, 'an earlier run gave it `gap(x)`, and corrected it to `helper`')
    ->  LP = said ; LP = none ),
    check('the lessons'' question names the earlier meaning and its correction', LP, said).

%% the version bumped where the repository has one, in the file its rule names
wbs_versions :-
    scratch(Dir),
    atom_concat(Dir, '/a.cicili', A), atom_codes(';; since 3.1.0 the version\n  (func coco_version_text () (out const char *) (return "3.82.3"))\n', CA), write_file_from_codes(A, CA),
    atom_concat(Dir, '/package.json', J), atom_codes('{\n  "name": "x",\n  "version": "1.2.9"\n}\n', CJ), write_file_from_codes(J, CJ),
    atom_concat(Dir, '/n.txt', N), atom_codes('nothing here\n', CN), write_file_from_codes(N, CN),
    ( loop:loop_bump(Dir, 'a.cicili', [], VA) -> true ; VA = none ),
    ( loop:loop_bump(Dir, 'package.json', [version(minor)], VJ) -> true ; VJ = none ),
    ( loop:loop_bump(Dir, 'n.txt', [], VN) -> true ; VN = none ),
    read_file_to_codes(A, CA2), atom_codes(AA2, CA2),
    ( sub_atom(AA2, _, _, _, '(return "3.82.4")'), sub_atom(AA2, _, _, _, 'since 3.1.0') -> AW = bumped ; AW = AA2 ),
    check('the version bumped in the file the repository''s rule names: its quoted X.Y.Z on a line that names a version (a comment''s left), the minor where asked; a file with none, no version',
          VA-AW-VJ-VN, '3.82.4'-bumped-'1.3.0'-none).

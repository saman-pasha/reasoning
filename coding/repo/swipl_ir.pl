%% library(reasoning/coding/repo/swipl_ir) -- a foreign predicate of
%% swipl's, read as C (c_reader.pl), made statements of the IR where its
%% API's meaning is known, and every other part named, never guessed
%% (2.34.0; REPOSITORY-PLAN.md, stage 5's general path, step 5g).
%%
%%     swipl_ir(+Function, +Options, -Result)
%%     swipl_ir(+Function, +Options, -Result, -Report)
%%     swipl_program(+Text, +CName, +Options, -Result)
%%     swipl_system(+Text, +Preds, +Options, -Result)   (2.42.0, below)
%%     swipl_api(?CCall, ?Meaning)
%%     swipl_raises(+Text, +Helper, +Options, -Formals)
%%
%% Since 2.35.0 the parts the API facts leave open are closed by the
%% knowledge base's facts about swipl's names (Options facts(Fs), below:
%% `the facts'), and swipl_program/4 makes the predicate a program of the
%% IR whole (below: `the program').
%%
%% Result is ir(Stmts, Open): Stmts the function's statements as the IR's
%% (coding/ir/program.pl), where a statement the API facts do not cover
%% stands as open(N); Open a list of open(N, Why, Names), Why `system'
%% (swipl's own machinery: a call of a helper of its, a field of its
%% structures, its global state) and Names the C names that keep it open.
%% These are the facts the IR still needs: what a helper does, what of
%% swipl's machinery the target has, each a question for the knowledge
%% base (the repository model, or the model), never code.
%%
%% THE API FACTS (swipl_api/2): each of swipl's foreign interface calls
%% the translation knows, and what it means in the IR -- a type test
%% (PL_is_callable: t_is(callable, T)), a getter whose output is read
%% (PL_get_atom(T, &A): an atom's text), a unification, a raise
%% (PL_error with its ERR_ code, PL_type_error and its kin), the ends of
%% a predicate (TRUE, FALSE, fail, succeed). An ATOM_name constant is the
%% text name. PL_scan_options(...) is the option reader of option_ir.pl,
%% its output variables the record's fields, in the table's order.
%%
%% swipl_raises/4 reads a helper's definition in the same text and names
%% the ISO formals its body raises: what the knowledge base would be
%% asked of it, read from the source where the source has it.
%%
%% A function read by cicilang (coding/repo/c_facts.pl) is translated as
%% one c_reader.pl read (2.37.0): unit(Unit) in Options takes the function
%% and its helpers from cicilang's unit, which swipl_ir_defines/1's -D's
%% read as the API facts say -- each name that is nothing to the IR
%% (GET_LD, PRED_LD) defined empty.
%%
%% THE ROLES (2.38.0; swipl_ir_roles/1, swipl_role_fits/2): where each key
%% stands in the statements the last translation read, and so which
%% meanings the translation can use of it. A name or a field read as a
%% truth in a condition is `test' (its value, value(V); a table,
%% state(...), true; none, false); one compared there `compare' (its
%% integer, value(int(N))); a function called in a condition `test_call'
%% (and `no_inline' where its C holds a goto si_ungoto/2 cannot take out:
%% no helper); a name the
%% translation evaluates as a value `read' (value(V)); a function swipl's C
%% binds an argument P of the predicate through, `binds(P)' (2.39.0:
%% helper, call, sibling or gap, never none); a field or a name written
%% `write'; a function called for its effect `call'; a struct type a
%% variable is declared of `type' (none); any other read `value'. The
%% knowledge step shows each key its roles and refuses a fact that fits
%% none of them, so a fact of the wrong kind is asked again, not used: in
%% the first live run of the knowledge step (2.37.0) `GD->cleaning' came
%% back none and `info->detached' sibling, where the translation reads a
%% value, and six statements stayed open.
%%
%% Options: spec(Spec), the option table PL_scan_options names
%% (options:option_spec/3), its record the IR variable `o'.

:- module(swipl_ir, [swipl_ir/3, swipl_ir/4, swipl_program/4, swipl_system/4, swipl_api/2, swipl_raises/4, swipl_ir_measure/2,
                     swipl_ir_defines/1, swipl_ir_roles/1, swipl_role_fits/2, swipl_ir_dropped/1, swipl_ir_dropped_sys/1,
                     swipl_startup_entries/3, swipl_startup_values/3, swipl_startup_texts/1]).
:- use_module(library(reasoning/coding/repo/c_facts)).

:- use_module(library(reasoning/coding/repo/c_reader)).
:- use_module(library(reasoning/coding/repo/option_ir)).
:- use_module(library(reasoning/coding/ir/program)).

:- set_prolog_flag(double_quotes, string).
:- discontiguous(swipl_api/2).
:- discontiguous(si_value_truth/3).

%% ---- the API facts ------------------------------------------------------------------

swipl_api(test('PL_is_callable', 1), t_is(callable, '$1')).
swipl_api(test('PL_is_variable', 1), t_is(var, '$1')).
swipl_api(test('PL_is_atom', 1), binary(or, t_is(atom, '$1'), t_is(nil, '$1'))).
swipl_api(test('PL_is_integer', 1), t_is(integer, '$1')).
swipl_api(test('PL_is_compound', 1), t_is(compound, '$1')).
swipl_api(test('PL_is_atomic', 1), t_is(atomic, '$1')).
swipl_api(test('PL_is_number', 1), t_is(number, '$1')).
swipl_api(getter('PL_get_atom', 2), get(binary(or, t_is(atom, '$1'), t_is(nil, '$1')), atom_text('$1'), string)).
swipl_api(getter('PL_get_integer', 2), get(t_is(integer, '$1'), int_value('$1'), int)).
swipl_api(getter('PL_get_int64', 2), get(t_is(integer, '$1'), int_value('$1'), int)).
swipl_api(value('PL_unify', 2), unify('$1', '$2')).
swipl_api(value('PL_unify_atom', 2), unify('$1', t_atom('$2'))).
swipl_api(value('PL_unify_integer', 2), unify('$1', t_int('$2'))).
swipl_api(raise('PL_uninstantiation_error', 1), t_compound(string("uninstantiation_error"), ['$1'])).
swipl_api(raise('PL_instantiation_error', 1), t_atom(string("instantiation_error"))).
swipl_api(raise('PL_type_error', 2), t_compound(string("type_error"), [t_atom('$1'), '$2'])).
swipl_api(raise('PL_domain_error', 2), t_compound(string("domain_error"), [t_atom('$1'), '$2'])).
swipl_api(raise('PL_existence_error', 2), t_compound(string("existence_error"), [t_atom('$1'), '$2'])).
swipl_api(raise('PL_permission_error', 3), t_compound(string("permission_error"), [t_atom('$1'), t_atom('$2'), '$3'])).
swipl_api(raise('PL_resource_error', 1), t_compound(string("resource_error"), [t_atom('$1')])).
%% PL_error(Pred, Arity, Msg, ERR_X, Args...): the formal by the code
swipl_api(err('ERR_TYPE', 2), t_compound(string("type_error"), [t_atom('$1'), '$2'])).
swipl_api(err('ERR_DOMAIN', 2), t_compound(string("domain_error"), [t_atom('$1'), '$2'])).
swipl_api(err('ERR_EXISTENCE', 2), t_compound(string("existence_error"), [t_atom('$1'), '$2'])).
swipl_api(err('ERR_PERMISSION', 3), t_compound(string("permission_error"), [t_atom('$1'), t_atom('$2'), '$3'])).
swipl_api(err('ERR_INSTANTIATION', 0), t_atom(string("instantiation_error"))).
swipl_api(err('ERR_UNINSTANTIATION', 2), t_compound(string("uninstantiation_error"), ['$2'])).
swipl_api(err('ERR_RESOURCE', 1), t_compound(string("resource_error"), [t_atom('$1')])).
swipl_api(err('ERR_REPRESENTATION', 1), t_compound(string("representation_error"), [t_atom('$1')])).
%% the ends of a predicate
swipl_api(end(fail), fail).
swipl_api(end(succeed), succeed).
swipl_api(end('FALSE'), fail).
swipl_api(end('TRUE'), succeed).
%% the C types and what the IR holds of them
swipl_api(type(term_t), term).
%% (2.45.0) text and an output (src/os/pl-ctype.c's normalize_space/2):
%% PL_chars_t a text, read as the IR's string; IOSTREAM * the output a
%% redir_context names, a record of the program (swipl_api_record/2)
swipl_api(type('PL_chars_t'), string).
swipl_api(type('PL_chars_t *'), string).
swipl_api(type('IOSTREAM *'), rec(redir)).
swipl_api(type(redir_context), rec(redir)).
swipl_api(type(size_t), int).
swipl_api(type(atom_t), string).
swipl_api(type(int), int).
swipl_api(type(long), int).
swipl_api(type(size_t), int).
swipl_api(type(int64_t), int).
swipl_api(type(word), int).
%% names that are nothing to the IR
swipl_api(nothing('GET_LD'), true).
swipl_api(nothing('PRED_LD'), true).

%% (2.45.0) the records the API's structures are: a redir_context, its
%% term and the text written to it; a scalar a function of the sources
%% is handed the place of (`size_t *i'), a box of one int
swipl_api_record(redir, record(redir, [field(spec, term, none), field(text, string, string(""))])).
swipl_api_record(box, record(box, [field(v, int, int(0))])).

%% the functions of the IR an API fact names, as swipl's C defines them
swipl_api_helper(pl_get_char,
    function(pl_get_char, [param(t, term), param(eof, int)], int, [
        if(t_is(integer, var(t)),
           [ assign(chr, int_value(var(t))),
             if(binary(ge, var(chr), int(0)),
                [ if(binary(gt, var(chr), int(1114111)),
                     [throw(t_compound(string("domain_error"), [t_atom(string("character")), var(t)]))], []),
                  return(var(chr)) ], []),
             if(binary(ne, var(eof), int(0)),
                [ if(binary(eq, var(chr), int(-1)), [return(int(-1))], []) ], []) ],
           [ if(binary(or, t_is(atom, var(t)), t_is(nil, var(t))),
                [ assign(cc, atom_char(var(t))),
                  if(binary(ne, var(cc), int(-1)), [return(var(cc))], []),
                  if(binary(ne, var(eof), int(0)),
                     [ if(binary(eq, atom_text(var(t)), string("end_of_file")), [return(int(-1))], []) ], []) ],
                [ assign(sc, string_char(var(t))),
                  if(binary(ne, var(sc), int(-1)), [return(var(sc))], []),
                  if(t_is(cons, var(t)),
                     [ if(t_is(nil, tail(var(t))),
                          [ assign(h, head(var(t))),
                            if(t_is(integer, var(h)),
                               [ assign(hc, int_value(var(h))),
                                 if(binary(ge, var(hc), int(0)),
                                    [ if(binary(le, var(hc), int(1114111)), [return(var(hc))], []) ], []) ],
                               [ if(t_is(atom, var(h)),
                                    [ assign(ha, atom_char(var(h))),
                                      if(binary(ne, var(ha), int(-1)), [return(var(ha))], []) ], []) ]) ], []) ], []) ]) ]),
        throw(t_compound(string("type_error"), [t_atom(string("character")), var(t)]))
    ])).
swipl_api_helper(pl_get_text_atomic,
    function(pl_get_text_atomic, [param(t, term)], string, [
        if(t_is(var, var(t)), [throw(t_atom(string("instantiation_error")))], []),
        if(t_is(nil, var(t)), [throw(t_compound(string("type_error"), [t_atom(string("atom")), var(t)]))], []),
        if(t_is(atomic, var(t)), [return(atomic_text(var(t)))], []),
        throw(t_compound(string("type_error"), [t_atom(string("atomic")), var(t)]))
    ])).
%% (2.74.0) PL_get_text(T, &Text, Flags|CVT_EXCEPTION) for any flags of
%% CVT_ATOM, CVT_STRING, CVT_LIST, CVT_INTEGER, CVT_RATIONAL and CVT_FLOAT
%% (and the sets CVT_NUMBER, CVT_ATOMIC, CVT_ALL of them): a helper of
%% its own each set, pl_get_text_mM, M the flags' mask, as swipl 9.0.4's
%% PL_get_text() (src/os/pl-text.c) and codes_or_chars_to_buffer()
%% (src/os/pl-codelist.c) read: each class in swipl's order, [] the empty
%% text where CVT_LIST is given and else `[]', a list's first element
%% deciding codes or characters, an unbound part an instantiation error,
%% an element out of range type_error(character_code, E) (the first
%% element's always) or type_error(character, E), and anything else the
%% type error swipl's flags name (list, text, atomic or atom). Through
%% 2.73.0 any flags but CVT_ATOMIC|CVT_EXCEPTION left the call open. A
%% list's code 0 or surrogate raises invalid_code in the IR, whose strings
%% hold neither, where swipl makes the text.
swipl_api_helper(H, Def) :-
    atom(H), atom_concat(pl_get_text_m, MA, H),
    catch(atom_number(MA, M), _, fail), integer(M),
    si_text_helper(H, M, Def).
%% (2.77.0) the same flags with no CVT_EXCEPTION: the call returns FALSE
%% where the term is no text, and raises nothing. pl_get_text_okM answers
%% whether it reads, pl_get_text_nxM the text it reads or "" (the text a
%% FALSE call leaves, which the C reads no further): the helper above with
%% each raise an answer of false, or of "".
swipl_api_helper(H, function(H, [param(t, term)], T, Body)) :-
    atom(H),
    (   atom_concat(pl_get_text_ok, MA, H) -> How = ok, T = bool
    ;   atom_concat(pl_get_text_nx, MA, H) -> How = nx, T = string
    ;   atom_concat(pl_get_text_st, MA, H) -> How = st(E), T = int
    ),
    catch(atom_number(MA, M0), _, fail), integer(M0),
    (   How = st(E) -> ( M0 /\ 4096 =\= 0 -> E = true ; E = false ), M is M0 /\ 4095 ; M = M0 ),
    si_text_body(M, Body0),
    si_text_end(How, Body0, Body).

swipl_api_helper(unicode_separator,
    function(unicode_separator, [param(c, int)], bool, [
        if(binary(and, binary(ge, var(c), int(9)), binary(le, var(c), int(13))), [return(bool(true))], []),
        if(binary(and, binary(ge, var(c), int(8192)), binary(le, var(c), int(8202))), [return(bool(true))], []),
        if(binary(or, binary(or, binary(or, binary(eq, var(c), int(32)), binary(eq, var(c), int(160))),
                                  binary(or, binary(eq, var(c), int(5760)), binary(eq, var(c), int(8232)))),
                       binary(or, binary(or, binary(eq, var(c), int(8233)), binary(eq, var(c), int(8239))),
                                  binary(or, binary(eq, var(c), int(8287)), binary(eq, var(c), int(12288))))),
           [return(bool(true))], []),
        return(bool(false))
    ])).
swipl_api_helper(redir_setup,
    function(redir_setup, [param(r, rec(redir)), param(spec, term)], pred, [
        if(t_is(var, var(spec)), [throw(t_atom(string("instantiation_error")))], []),
        if(t_is(compound, var(spec)),
           [ assign(n, functor_name(var(spec))), assign(a, functor_arity(var(spec))),
             if(binary(or, binary(and, binary(eq, var(a), int(1)),
                                       binary(or, binary(or, binary(eq, var(n), string("atom")), binary(eq, var(n), string("string"))),
                                                  binary(or, binary(eq, var(n), string("codes")), binary(eq, var(n), string("chars"))))),
                           binary(and, binary(eq, var(a), int(2)), binary(eq, var(n), string("codes")))),
                [ set_field(var(r), spec, var(spec)), set_field(var(r), text, string("")), succeed ], []) ], []),
        throw(t_compound(string("type_error"), [t_atom(string("output")), var(spec)]))
    ])).
swipl_api_helper(redir_close,
    function(redir_close, [param(r, rec(redir))], pred, [
        assign(spec, field(var(r), spec)), assign(s, field(var(r), text)),
        assign(n, functor_name(var(spec))), assign(a, functor_arity(var(spec))),
        if(binary(eq, var(n), string("atom")), [ if(unify(arg(int(1), var(spec)), t_atom(var(s))), [succeed], [fail]) ], []),
        if(binary(eq, var(n), string("string")), [ if(unify(arg(int(1), var(spec)), t_string(var(s))), [succeed], [fail]) ], []),
        if(binary(eq, var(n), string("chars")), [ if(unify(arg(int(1), var(spec)), t_chars(var(s), t_nil)), [succeed], [fail]) ], []),
        if(binary(eq, var(a), int(2)), [ if(unify(arg(int(1), var(spec)), t_codes(var(s), arg(int(2), var(spec)))), [succeed], [fail]) ], []),
        if(unify(arg(int(1), var(spec)), t_codes(var(s), t_nil)), [succeed], [fail])
    ])).
swipl_api_helper(pl_unify_char,
    function(pl_unify_char, [param(t, term), param(c, int), param(how, int)], pred, [
        if(t_is(var, var(t)),
           [ if(binary(eq, var(how), int(1)),
                [ if(binary(eq, var(c), int(-1)),
                     [ if(unify(var(t), t_atom(string("end_of_file"))), [succeed], [fail]) ],
                     [ if(unify(var(t), t_char(var(c))), [succeed], [fail]) ]) ],
                [ if(unify(var(t), t_int(var(c))), [succeed], [fail]) ]) ],
           [ assign(c2, call(pl_get_char, [var(t), int(1)])),
             if(binary(eq, var(c), var(c2)), [succeed], [fail]) ])
    ])).
%% (2.35.0) text in C's own types; the constants of a C truth
swipl_api(type('const char *'), string).
swipl_api(type('char *'), string).
swipl_api(const('TRUE'), int(1)).
swipl_api(const('FALSE'), int(0)).
%% calls whose effect the IR has no part in: atom garbage collection, a
%% record of a term, the context module, C's assert
swipl_api(nothing_call('PL_register_atom'), true).
swipl_api(nothing_call('PL_unregister_atom'), true).
swipl_api(nothing_call('PL_record'), true).
swipl_api(nothing_call('PL_context'), true).
swipl_api(nothing_call(assert), true).
%% a pending exception after a call that came back: none, where every
%% raise of the IR ends the predicate
swipl_api(test_value('PL_exception', 1), bool(false)).
%% a new term reference, and what PL_put_X puts in one
swipl_api(new_ref('PL_new_term_ref'), true).
swipl_api(put('PL_put_atom', 2), t_atom('$2')).
swipl_api(put('PL_put_integer', 2), t_int('$2')).
%% a raise with no arguments
swipl_api(raise_call('PL_no_memory', 0), t_compound(string("resource_error"), [t_atom(string("memory"))])).
%% swipl's hash tables (pl-table.c): over a table the facts say is state
%% (2.42.0) swipl's characters, as src/pl-privitf.c defines them:
%% PL_get_char(T, &C, Eof) a getter that raises where T is no character
%% (its output read after the condition it stands in, the call made before
%% it), PL_unify_char(T, C, How) a unification; each a function of the IR
%% the program holds (swipl_api_helper/2). Since 2.53.0 a string of one
%% character is read too (PL_get_text's CVT_STRING, string_char/1 of the
%% IR).
swipl_api(getter_raise('PL_get_char', 3), pl_get_char).
swipl_api(value('PL_unify_char', 3), call(pl_unify_char, ['$1', '$2', '$3'])).
swipl_api(const('PL_CHAR'), int(1)).
%% (2.45.0) PL_get_text(T, &Text, CVT_ATOMIC|CVT_EXCEPTION): the text of an
%% atomic term, raising where T is none; get_chr_from_text(T, &At): the
%% code at At, At one further, -1 at the end; unicode_separator(C): swipl's
%% PlBlankW(), the codes swipl 9.0.4 takes for one (asked of swipl itself,
%% each code point's normalize_space/2); Sputcode(C, Out): C appended to
%% Out's text, never below 0; setupOutputRedirect(Spec, &Ctx, FALSE) and
%% closeOutputRedirect(&Ctx): the output a term names (atom, string,
%% codes, codes with a tail, chars), checked and then unified with the
%% text; discardOutputRedirect: nothing the IR keeps
swipl_api(getter_text('PL_get_text', 3), pl_get_text_atomic).
swipl_api(effect('get_chr_from_text', 2), true).
swipl_api(value_fn('unicode_separator', 1), call(unicode_separator, [1])).
swipl_api(effect('Sputcode', 2), true).
swipl_api(value_fn('setupOutputRedirect', 3), call(redir_setup, [2, 1])).
swipl_api(value_fn('closeOutputRedirect', 1), call(redir_close, [1])).
swipl_api(nothing_call('discardOutputRedirect'), true).
swipl_api(const('PL_CODE'), int(0)).
swipl_api(const('PL_BYTE'), int(0)).
%% (2.42.0) a foreign frame: opened, it is nothing to the IR; rewound, the
%% condition before it is a predicate of its own, whose failure undoes
%% what it bound (swipl_system/4)
swipl_api(type(fid_t), int).
swipl_api(frame_open('PL_open_foreign_frame'), true).
swipl_api(frame_rewind('PL_rewind_foreign_frame'), true).

swipl_api(htable(lookupHTable, has), true).
swipl_api(htable(addNewHTable, put), true).
swipl_api(htable(deleteHTable, remove), true).
swipl_api(htable(newHTable, new), true).

%% (2.58.0) swipl's start-up, which runs before any goal and puts the first
%% entries in its tables: the function and where the reasoning reads it
%% (an excerpt of swipl's C, swipl_startup_entries/3)
swipl_api(startup('PL_initialise'), 'coding/repo/fixtures/swipl_init.c').
%% (2.66.0) what a call of swipl's API answers at the start-up: the main
%% thread is swipl's thread 1 (thread_property(main, id(1))), so the entry
%% aliasThread(PL_thread_self(), ATOM_thread, ATOM_main) puts in its table
%% is thread 1, in the numbering swipl's C then checks (get_thread()'s
%% `i < 1'). Run K's facts gave `main' 0, Cocolog's own number, and
%% inherit_from(main) raised existence_error.
swipl_api(startup_value('PL_thread_self'), 1).

%% the -D's a reading of swipl's C takes for the API facts: each name that
%% is nothing to the IR defined empty
swipl_ir_defines(Ds) :-
    findall(D, ( swipl_api(nothing(M), _), atom_concat(M, '=', D) ), Ds).

%% ---- the translation ---------------------------------------------------------------

swipl_ir(F, Options, Ir) :- swipl_ir(F, Options, Ir, _).

%% swipl_ir(+Function, +Options, -Ir, -Report): Report report(Gaps,
%% Missing), the gaps the facts said and the keys no fact covers
swipl_ir(function(_, Params, Body0), Options, ir(Stmts, Open), report(Gaps, Missing)) :-
    si_ungoto(Body0, Body),
    nb_setval('$si_open', []), nb_setval('$si_n', 0),
    nb_setval('$si_gaps', []), nb_setval('$si_const', []), nb_setval('$si_roles', []), nb_setval('$si_goto', []), nb_setval('$si_dropped', []),
    (   memberchk(globals(Gs), Options)
    ->  findall(Tb-VT, ( member(global(Tb, CT, array(_)), Gs), swipl_api(type(CT), VT) ), TT)
    ;   TT = []
    ),
    nb_setval('$si_gtypes', TT),
    findall(N-T, ( member(param(CT, N), Params), si_param_type(CT, T) ), Env0),
    si_boxed_locals(Body, Options, Boxes),
    nb_setval('$si_boxes', Boxes),
    nb_setval('$si_read', []),
    nb_setval('$si_env', Env0),
    si_mixed_terms(Body),
    si_reads_note(Body),
    si_options_vars(Body, Options, OVars),
    nb_setval('$si_ovars', OVars),
    findall(N, member(param(_, N), Params), PNs),
    Ctx = ctx(Env0, OVars, [params(PNs)|Options]),
    si_stmts(Body, Ctx, Stmts0),
    exclude(==(skip), Stmts0, Stmts),
    si_startup_roles(Options),
    nb_getval('$si_open', Open0), reverse(Open0, Open),
    nb_getval('$si_gaps', Gaps0), reverse(Gaps0, Gaps),
    findall(K, ( member(open(_, missing, Ks), Open), member(K, Ks) ), Ms0), sort(Ms0, Missing),
    si_dropped_keep.

%% (2.72.0) THE NOTES OF EVERY FUNCTION A SYSTEM TRANSLATES: swipl_ir/4
%% begins each function's notes afresh, so after swipl_system/4 only its
%% last function's were left; while a system is translated
%% ('$si_dropped_all' a list) each function's notes are added to it, and
%% swipl_ir_dropped_sys/1 reads the system's whole list (the system kind's
%% check before the build)
si_dropped_keep :-
    (   nb_current('$si_dropped_all', A0), is_list(A0)
    ->  nb_getval('$si_dropped', D), append(A0, D, A), nb_setval('$si_dropped_all', A)
    ;   true
    ).

si_dropped_end :-
    (   nb_current('$si_dropped_all', A), is_list(A) -> nb_setval('$si_dropped_sys', A) ; true ),
    nb_setval('$si_dropped_all', none).

swipl_ir_dropped_sys(D) :- ( nb_current('$si_dropped_sys', D0), is_list(D0) -> D = D0 ; D = [] ).

%% the option variables: each C variable PL_scan_options writes (&V, in
%% the call's order), paired with the table's option in its place: V-O-K,
%% O the record's field (has_O, the test that it was given)
si_options_vars(Body, Options, OVars) :-
    (   memberchk(spec(spec(_, _, _, Opts)), Options),
        si_sub(Body, call(id('PL_scan_options'), [_, _, _, _|Outs]))
    ->  findall(V-O-K, ( nth1(I, Outs, un('&', id(V))), nth1(I, Opts, opt(O, K, _, _, _)) ), OVars)
    ;   OVars = []
    ).

si_stmts([], _, []).
si_stmts([S|Ss], Ctx, Out) :-
    ( Ss == [] -> CtxS = Ctx ; si_untail(Ctx, CtxS) ),
    si_stmt(S, CtxS, Ir),
    ( is_list(Ir) -> append(Ir, Rest, Out) ; Out = [Ir|Rest] ),
    si_stmts(Ss, Ctx, Rest).

%% a statement, or open(N) with what keeps it so; its keys' roles noted
%% first
si_stmt(S, Ctx, Ir) :-
    si_roles_note(S, Ctx),
    ( nb_current('$si_pre', Old) -> true ; Old = [] ), nb_setval('$si_pre', []),
    catch(si_stmt_(S, Ctx, Ir0), si_open(Why, Names), si_note_open(S, Ctx, Why, Names, Ir0)),
    nb_getval('$si_pre', Pre), nb_setval('$si_pre', Old),
    (   ( Pre == [] ; Ir0 = open(_) ) -> Ir = Ir0
    ;   ( is_list(Ir0) -> L0 = Ir0 ; Ir0 == skip -> L0 = [] ; L0 = [Ir0] ),
        append(Pre, L0, Ir)
    ).

%% a statement a condition needs made before it (2.42.0): a raising
%% getter's call, its output the variable the condition reads
si_pre_add(S) :-
    ( nb_current('$si_pre', P0) -> true ; P0 = [] ),
    append(P0, [S], P), nb_setval('$si_pre', P).

%% ---- the roles ------------------------------------------------------------------

%% swipl_ir_roles(-Roles): each key the last translation met, K-Rs, Rs its
%% roles
swipl_ir_roles(Roles) :-
    (   nb_current('$si_roles', Ps) -> true ; Ps = [] ),
    findall(K, member(K-_, Ps), Ks0), sort(Ks0, Ks),
    findall(K-Rs, ( member(K, Ks), findall(R, member(K-R, Ps), Rs0), sort(Rs0, Rs) ), Roles).

%% swipl_role_fits(+Role, +Meaning): the translation can use Meaning of a
%% key that stands in Role
swipl_role_fits(test, M) :- !, ( M = value(_) ; M = state(_, _, _, _) ; M == none ), !.
swipl_role_fits(compare, M) :- !, M = value(int(N)), integer(N).
swipl_role_fits(test_call, M) :- !, ( M == sibling ; M == helper ; M = value(_) ; M = gap(_) ; M = call(_) ), !.
%% (2.69.1) a value written is no table: `info->detached = detached' given
%% state(...) dropped the write and read the field as true in a condition
%% (run M); a table is what swipl's newHTable() makes (write_table)
swipl_role_fits(write, M) :- !, ( M == none ; M == sibling ; M = value(_) ; M = gap(_) ), !.
swipl_role_fits(write_table, M) :- !, ( M == none ; M == sibling ; M = state(_, _, _, _) ; M = gap(_) ), !.
swipl_role_fits(call, M) :- !, ( M == none ; M == sibling ; M == helper ; M = value(_) ; M = gap(_) ; M = call(_) ), !.
swipl_role_fits(type, M) :- !, M == none.
swipl_role_fits(no_inline, M) :- !, M \== helper.
swipl_role_fits(read, M) :- !, M = value(_).
swipl_role_fits(binds(_), M) :- !, ( M == helper ; M == sibling ; M = call(_) ; M = gap(_) ), !.
%% (2.46.0) a key asked again for a value of the wrong type: not that value
swipl_role_fits(typed(_, Got), M) :- !, M \= value(Got).
%% (2.47.0) a key asked again for a fact that gave no value where one is
%% read: not that fact
swipl_role_fits(refused(M0), M) :- !, M \= M0.
%% (2.60.0) a key asked again for a fact that fit none of its roles: not
%% that fact
swipl_role_fits(misfit(M0), M) :- !, M \= M0.
%% (2.58.0) a table swipl's start-up puts entries in: a state whose Init
%% holds each key
swipl_role_fits(startup(Es), M) :- !,
    M = state(_, _, _, Init), is_list(Init),
    forall(member(e(K, _, _), Es),
           ( member(K0-_, Init), catch(text_to_string(K0, S0), _, fail), atom_string(K, S0) )).
%% (2.66.0) an entry whose value at the start-up swipl's API gives: a number
%% the Init gives it is that number (swipl's numbering, which its C checks)
swipl_role_fits(startup_value(K, V), M) :- !,
    M = state(_, _, _, Init), is_list(Init),
    \+ ( member(K0-V0, Init), catch(text_to_string(K0, S0), _, fail), atom_string(K, S0),
         number(V0), V0 =\= V ).
swipl_role_fits(_, _).

%% a role the translation meets where it evaluates a name (`read')
si_role_add(K, R) :-
    (   nb_current('$si_roles', Ps0) -> true ; Ps0 = [] ),
    (   memberchk(K-R, Ps0) -> true ; append(Ps0, [K-R], Ps), nb_setval('$si_roles', Ps) ).

si_roles_note(S, Ctx) :-
    (   si_facts_on(Ctx)
    ->  findall(K-R, catch(si_key_role(S, Ctx, K, R), _, fail), New0),
        findall(K-no_inline, ( member(K-R0, New0), memberchk(R0, [call, test_call]), si_goto_helper(K, Ctx) ), New1),
        append(New0, New1, New),
        nb_getval('$si_roles', Ps0),
        findall(P, ( member(P, New), \+ memberchk(P, Ps0) ), Add0), list_to_set(Add0, Add),
        append(Ps0, Add, Ps), nb_setval('$si_roles', Ps)
    ;   true
    ).

%% where each key of a statement stands: an if's condition (its branches
%% are statements of their own), a write and its value, a call, a
%% declaration and its value, a return
si_key_role(if(C, _, _), Ctx, K, R) :- !, si_cond_role(C, Ctx, K, R).
si_key_role(expr(assign(_, L, V)), Ctx, K, R) :- !,
    (   si_path_or_name(L, Ctx), si_key_in(L, Ctx, K), si_key(L, K),
        ( si_table_made(V) -> R = write_table ; R = write )
    ;   si_value_role(L, Ctx, K, R), \+ si_key(L, K)
    ;   si_value_role(V, Ctx, K, R)
    ).
si_key_role(expr(E), Ctx, K, R) :- !, si_value_role(E, Ctx, K, R).
si_key_role(decl(CT, _, I), Ctx, K, R) :- !,
    (   \+ swipl_api(type(CT), _), si_type_base(CT, K), R = type
    ;   I \== none, si_value_role(I, Ctx, K, R)
    ).
si_key_role(return(E), Ctx, K, R) :- !, si_value_role(E, Ctx, K, R).

si_path_or_name(E, Ctx) :- ( si_path(E) ; E = id(_), si_fact_name(E, Ctx) ), !.

%% a function of the sources, read from cicilang's unit or from the text
si_function_of(F, ctx(_, _, Os), Fn) :-
    (   memberchk(unit(U), Os) -> catch(c_facts_function(U, F, Fn), _, fail)
    ;   memberchk(text(T), Os), ( memberchk(defined(D), Os) -> COs = [defined(D)] ; COs = [] ),
        catch(c_function(T, F, COs, Fn), _, fail)
    ).

%% a function of the sources whose C holds goto, which si_inline/5 does
%% not read: each function asked once a translation
si_goto_helper(F, Ctx) :-
    (   nb_current('$si_goto', Seen), memberchk(F-G, Seen)
    ->  G == yes
    ;   (   si_function_of(F, Ctx, function(_, _, B0)), si_ungoto(B0, B), si_sub(B, goto(_))
        ->  G = yes ; G = no
        ),
        ( nb_current('$si_goto', S0) -> true ; S0 = [] ),
        nb_setval('$si_goto', [F-G|S0]),
        G == yes
    ).

%% a condition: a name or a field read is a test, a function called a
%% test call, its arguments values
si_cond_role(un('!', X), Ctx, K, R) :- !, si_cond_role(X, Ctx, K, R).
si_cond_role(bin(Op, A, B), Ctx, K, R) :-
    memberchk(Op, ['&&', '||']), !,
    ( si_cond_role(A, Ctx, K, R) ; si_cond_role(B, Ctx, K, R) ).
si_cond_role(bin(Op, A, B), Ctx, K, R) :-
    memberchk(Op, ['==', '!=', '<', '>', '<=', '>=']), !,
    member(E, [A, B]),
    (   si_path_or_name(E, Ctx) -> si_key_in(E, Ctx, K), si_key(E, K), R = compare
    ;   si_value_role(E, Ctx, K, R)
    ).
si_cond_role(assign(_, _, V), Ctx, K, R) :- !, si_cond_role(V, Ctx, K, R).
si_cond_role(cast(_, X), Ctx, K, R) :- !, si_cond_role(X, Ctx, K, R).
si_cond_role(call(id(F), As), Ctx, K, R) :- !,
    (   \+ si_api_name(F), K = F, R = test_call
    ;   member(A, As), si_value_role(A, Ctx, K, R)
    ).
si_cond_role(E, Ctx, K, test) :- si_path_or_name(E, Ctx), !, si_key_in(E, Ctx, K), si_key(E, K).
si_cond_role(E, Ctx, K, R) :- si_value_role(E, Ctx, K, R).

%% a value: a function called is a call, a name or a field read a value;
%% a conditional value's condition is a condition
si_value_role(cond(C, A, B), Ctx, K, R) :- !,
    ( si_cond_role(C, Ctx, K, R) ; si_value_role(A, Ctx, K, R) ; si_value_role(B, Ctx, K, R) ).
si_value_role(call(id(F), As), Ctx, K, R) :- !,
    (   \+ si_api_name(F), K = F, R = call
    ;   member(A, As), si_value_role(A, Ctx, K, R)
    ).
si_value_role(E, Ctx, K, value) :- si_path_or_name(E, Ctx), !, si_key_in(E, Ctx, K).
si_value_role(X, Ctx, K, R) :- is_list(X), !, member(Y, X), si_value_role(Y, Ctx, K, R).
si_value_role(X, Ctx, K, R) :- compound(X), X =.. [_|As], member(A, As), si_value_role(A, Ctx, K, R).

%% a statement open for facts it lacks names every key it holds with none
%% (an if's condition names its own, its branches theirs)
si_note_open(S, Ctx, missing, Names0, Ir) :-
    S \= if(_, _, _), S \= block(_), si_facts_on(Ctx), !,
    findall(K, ( si_key_in(S, Ctx, K), \+ si_fact(Ctx, K, _) ), Ks),
    append(Names0, Ks, Names),
    si_note_open(S, nofacts, missing, Names, Ir).
%% (2.46.0) a statement open for a type, where a key's value fact made the
%% expression of the wrong type: the key named beside the types, so the
%% loop asks that fact again (GA5's live run: `thread_handle->alias' given
%% bool(false) where swipl's C reads a term left the program open with no
%% key to ask)
si_note_open(S, Ctx, type, Names0, Ir) :-
    si_facts_on(Ctx), !,
    findall(K, ( member(_-E, Names0), si_key_in(S, Ctx, K), si_fact(Ctx, K, value(V)),
                 catch(si_value_expr(V, Ctx, E1), _, fail), E1 == E ), Ks0),
    sort(Ks0, Ks), append(Names0, Ks, Names),
    si_note_open(S, nofacts, type, Names, Ir).
si_note_open(S, _, Why, Names0, open(N)) :-
    si_open_local(S),
    sort(Names0, Names),
    nb_getval('$si_n', N0), N is N0 + 1, nb_setval('$si_n', N),
    nb_getval('$si_open', Os), nb_setval('$si_open', [open(N, Why, Names)|Os]).

%% a local whose declaration stays open is a local all the same (2.38.0):
%% the statements after it read it as one, never as a key to ask (the
%% third live run asked `unify_thread_id_name', a helper's local); one of
%% a struct type a variable of that type, its fields keys by the type (the
%% fifth asked `aliasthread_th->alias')
si_open_local(decl(CT, N, _)) :- swipl_api(type(CT), T), !, si_env_add(N, T).
si_open_local(decl(CT, N, _)) :- !, si_type_base(CT, B), si_env_add(N, machine(B)).
si_open_local(_).

%% (2.45.0) a function of the program's own (mode(fn(Type))): its returns
si_stmt_(return, Ctx, return) :- si_fn_mode(Ctx, _), !.
si_stmt_(return(id(B)), Ctx, return(int(V))) :- si_fn_mode(Ctx, int), memberchk(B-V, ['TRUE'-1, 'FALSE'-0, succeed-1, fail-0]), !.
si_stmt_(return(E), Ctx, return(IE)) :- si_fn_mode(Ctx, T), T \== none, !,
    si_expr(E, Ctx, IE0), si_as(T, IE0, IE).
%% a predicate's return of an int local: its truth (not a helper's, inlined:
%% its returns are the helper's own rule's, si_hreturn/4)
si_stmt_(return(id(V)), Ctx, if(binary(ne, var(V), int(0)), [succeed], [fail])) :-
    \+ si_fn_mode(Ctx, _), Ctx = ctx(_, _, Os), \+ memberchk(helper(_, _), Os),
    si_type(var(V), int), si_local(V), !.
%% a record's declaration (a redir_context), a boxed scalar's, a text's
si_stmt_(decl(CT, N, Init), _, Ir) :- swipl_api(type(CT), rec(R)), !,
    si_env_add(N, rec(R)),
    ( Init == none -> Ir = assign(N, new_record(R)) ; throw(si_open(system, [CT])) ).
si_stmt_(decl(CT, N, Init), Ctx, Ir) :- si_boxed(N), !,
    si_env_add(N, rec(box)),
    (   Init == none -> Ir = assign(N, new_record(box))
    ;   ( swipl_api(type(CT), _) -> true ; throw(si_open(system, [CT])) ),
        si_expr(Init, Ctx, IE0), si_as(int, IE0, IE),
        Ir = [assign(N, new_record(box)), set_field(var(N), v, IE)]
    ).
%% a write through a box: `*i = at'
si_stmt_(expr(assign('=', un('*', id(P)), E)), Ctx, set_field(var(P), v, IE)) :- si_boxed(P), !,
    si_expr(E, Ctx, IE0), si_as(int, IE0, IE).
si_stmt_(expr(assign('=', id(P), E)), Ctx, set_field(var(P), v, IE)) :- si_boxed(P), !,
    si_expr(E, Ctx, IE0), si_as(int, IE0, IE).
%% a call of a function of the sources, or of an API function with a
%% value, for its effect
si_stmt_(expr(call(id(F), Args)), Ctx, do(IE)) :- si_srcfn(Ctx, F, _), !,
    si_expr(call(id(F), Args), Ctx, IE).
%% an int local set from a function of the sources or the API: a truth
%% made 1 or 0
si_stmt_(expr(assign('=', id(V), E)), Ctx, Ir) :-
    E = call(id(F), _), ( si_srcfn(Ctx, F, _) ; swipl_api(value_fn(F, _), _) ), si_local(V), !,
    si_expr(E, Ctx, IE), si_set_int(V, IE, Ir).
si_stmt_(expr(assign('=', index(id(A), I), V)), Ctx, table_put(Tb, KE, VE)) :-
    si_cstate(Ctx, A, Tb, Off, VT), !,
    si_expr(I, Ctx, IE0), si_as(int, IE0, IE), si_ckey(IE, Off, KE),
    si_expr(V, Ctx, VE0), si_as(VT, VE0, VE).
si_stmt_(for(I, C, S, B), Ctx, Ir) :- !,
    ( I == none -> II = [] ; si_stmt(expr(I), Ctx, II0), si_list(II0, II) ),
    ( S == none -> SB = B ; append(B, [expr(S)], SB) ),
    si_loop(C, SB, Ctx, W),
    append(II, [W], Ir).
si_stmt_(while(C, B), Ctx, W) :- !, si_loop(C, B, Ctx, W).
si_stmt_(expr(post(Op, id(V))), _, Ir) :- si_local(V), si_step(Op, V, Ir), !.
si_stmt_(expr(pre(Op, id(V))), _, Ir) :- si_local(V), si_step(Op, V, Ir), !.
si_stmt_(if(un('!', assign('=', id(_), call(id(F), []))), _, []), _, skip) :- swipl_api(frame_open(F), _), !.
si_stmt_(expr(call(id(F), _)), _, rewind) :- swipl_api(frame_rewind(F), _), !.
si_stmt_(frg_start(E), Ctx, Ir) :- !, si_frg_ctx(E, Ctx, Ir).
si_stmt_(frg_redo(E), Ctx, Ir) :- !, si_frg_ctx(E, Ctx, Ir).
si_stmt_(frg_det(E), Ctx, if(IC, [if(unary(not, unify(var(redo_out), t_atom(string("det")))), [fail], []), succeed], [fail])) :- !,
    si_cond(E, Ctx, IC).
si_stmt_(S, Ctx, Ir) :- si_facts_on(Ctx), si_fstmt(S, Ctx, Ir0), !, Ir = Ir0.
si_stmt_(macro(M), _, skip) :- swipl_api(nothing(M), _), !.
si_stmt_(macro(M), _, _) :- !, throw(si_open(system, [M])).
si_stmt_(decl(CT, N, Init), Ctx, Ir) :- !,
    Ctx = ctx(_, OVars, _),
    (   memberchk(N-_-_, OVars) -> Ir = skip          % an option's variable: the record's field
    ;   \+ swipl_api(type(CT), _) -> throw(si_open(system, [CT]))
    ;   swipl_api(type(CT), T), si_env_add(N, T),
        (   Init == none -> Ir = skip
        ;   memberchk(CT, [term_t, atom_t]), memberchk(Init, [num(0), id('NULL_ATOM')]) -> Ir = skip
        ;   si_expr(Init, Ctx, E0), si_set_as(N, E0, E), Ir = assign(N, E)
        )
    ).
si_stmt_(expr(id(F)), _, Ir) :- swipl_api(end(F), Ir), !.
si_stmt_(return(id(F)), _, Ir) :- swipl_api(end(F), Ir), !.
si_stmt_(return(num(1)), _, succeed) :- !.
si_stmt_(return(num(0)), _, fail) :- !.
si_stmt_(return(call(id(F), Args)), Ctx, Throw) :-
    si_throw(F, Args, Ctx, Throw), !.
si_stmt_(expr(call(id(F), Args)), Ctx, Throw) :-
    si_throw(F, Args, Ctx, Throw), !.
si_stmt_(return(E), Ctx, if(IC, [succeed], [fail])) :-
    E = call(id(F), Args), length(Args, N), swipl_api(value(F, N), _), !,
    si_cond(E, Ctx, IC).
si_stmt_(if(C, Th, El), Ctx, Ir) :- !,
    si_cond(C, Ctx, IC),
    si_stmts(Th, Ctx, ITh0), exclude(==(skip), ITh0, ITh),
    si_stmts(El, Ctx, IEl0), exclude(==(skip), IEl0, IEl),
    Ir = if(IC, ITh, IEl).
si_stmt_(block(Ss), Ctx, Ir) :- !, si_stmts(Ss, Ctx, Ir).
%% (2.81.0) a switch on PL_get_text() with CVT_VARNOFAIL (swipl's
%% string_x(): case TRUE, case FALSE, and what follows the switch where it
%% can bind): its status and its text read first, the cases an if each on
%% the status, a case its statements to a break or a return; a case that
%% falls into the next one is open
si_stmt_(switch(call(id(F), [T, un('&', id(V)), Fl]), Body), Ctx, Ir) :-
    swipl_api(getter_text(F, 3), _), si_cvt_helper_var(Fl, HSt, HNx), !,
    si_term_arg(T, Ctx, IT),
    atom_concat(V, '_status', Rc),
    si_env_add(V, string),
    si_switch_cases(Body, Cases),
    si_switch_ifs(Cases, Rc, Ctx, Ifs),
    append([assign(V, call(HNx, [IT])), assign(Rc, call(HSt, [IT]))], Ifs, Ir).
si_stmt_(S, _, _) :-
    si_names(S, Names), throw(si_open(system, Names)).

%% the throw of a raise; where PL_error names its predicate, with the
%% context swipl's PL_error() makes, context(Pred/Arity, Msg): the
%% message given, or an uninstantiation error's `N-th argument' (2.36.0)
si_throw(F, Args, Ctx, Throw) :-
    si_raise(F, Args, Ctx, Formal),
    (   F == 'PL_error', Args = [str(P), num(A), M, id(Code)|Rest], integer(A)
    ->  si_error_msg(Code, M, Rest, Msg), atom_string(P, PS),
        Throw = throw(Formal, context(string(PS), int(A), Msg))
    ;   Throw = throw(Formal)
    ).

si_error_msg(_, str(M), _, string(S)) :- !, atom_string(M, S).
si_error_msg('ERR_UNINSTANTIATION', id('NULL'), [num(N)|_], string(S)) :- integer(N), N > 0, !,
    (   N =:= 1 -> Sf = st ; N =:= 2 -> Sf = nd ; Sf = th ),
    format(string(S), "~w-~w argument", [N, Sf]).
si_error_msg(_, _, _, none).

%% a raise: PL_error(_, _, _, ERR_X, Args...) or PL_X_error(...)
si_raise('PL_error', [_, _, _, id(Code)|Args], Ctx, Formal) :-
    length(Args, N), swipl_api(err(Code, N), F0), !,
    si_fill(F0, Args, Ctx, Formal).
si_raise(F, Args, Ctx, Formal) :-
    length(Args, N), swipl_api(raise(F, N), F0), !,
    si_fill(F0, Args, Ctx, Formal).

%% a pattern's '$I', each the I-th argument as a term (an ATOM_x its
%% text, made an atom where the pattern says t_atom)
si_fill('$1', [A|_], Ctx, E) :- !, si_term_arg(A, Ctx, E).
si_fill('$2', [_, A|_], Ctx, E) :- !, si_term_arg(A, Ctx, E).
si_fill('$3', [_, _, A|_], Ctx, E) :- !, si_term_arg(A, Ctx, E).
si_fill(t_atom(X), Args, Ctx, E) :- !,
    si_fill(X, Args, Ctx, X1),
    %% (2.47.0) an atom's text is a string: a value of another type opens
    %% for a type (through 2.46.0 t_atom(bool(false)), an invalid program)
    ( X1 = t_atom(_) -> E = X1 ; si_type(X1, term) -> E = X1 ; si_as(string, X1, X2), E = t_atom(X2) ).
si_fill(X, _, _, X) :- atomic(X), !.
si_fill(X, Args, Ctx, Y) :-
    X =.. [F|As], maplist([A, B]>>si_fill(A, Args, Ctx, B), As, Bs), Y =.. [F|Bs].

%% an argument of a raise: a term variable, an ATOM_x (its text), or an
%% expression
si_term_arg(id(A), _, string(S)) :- sub_atom(A, 0, 5, _, 'ATOM_'), !,
    sub_atom(A, 5, _, 0, Name), atom_string(Name, S).
si_term_arg(str(A), _, string(S)) :- !, atom_string(A, S).
si_term_arg(A, Ctx, E) :- si_expr(A, Ctx, E).

%% a condition: a test of the API's, its negation, && and ||, a getter's
%% output read in the same condition, an option given
si_cond(C, Ctx, IC) :- si_cond(C, Ctx, [], IC).

%% (2.74.0) the flags of a PL_get_text call: their names, each one a flag
%% the helpers read (si_cvt_bits/2), CVT_EXCEPTION among them
si_cvt_flags(id(N), [N]) :- !.
si_cvt_flags(bin('|', A, B), Ns) :- !,
    si_cvt_flags(A, NA), si_cvt_flags(B, NB), append(NA, NB, Ns).

si_cvt_bits('CVT_ATOM', 1).
si_cvt_bits('CVT_STRING', 2).
si_cvt_bits('CVT_LIST', 4).
si_cvt_bits('CVT_INTEGER', 8).
si_cvt_bits('CVT_RATIONAL', 16).
si_cvt_bits('CVT_FLOAT', 32).
si_cvt_bits('CVT_NUMBER', 48).
si_cvt_bits('CVT_ATOMIC', 51).
si_cvt_bits('CVT_ALL', 55).
si_cvt_bits('CVT_EXCEPTION', 0).
%% (2.81.0) a variable's name, the term written, and the call that returns
%% 2 where the term can bind
si_cvt_bits('CVT_VARIABLE', 64).
si_cvt_bits('CVT_WRITE', 128).
si_cvt_bits('CVT_WRITE_CANONICAL', 256).
si_cvt_bits('CVT_WRITEQ', 512).
si_cvt_bits('CVT_VARNOFAIL', 0).

%% the mask of a call's flag names
si_cvt_mask(Ns, Mask) :-
    forall(member(N, Ns), si_cvt_bits(N, _)),
    foldl([N, M0, M]>>( si_cvt_bits(N, B), M is M0 \/ B ), Ns, 0, Mask),
    Mask =\= 0.

%% (2.81.0) the helpers of a call's flags with CVT_VARNOFAIL: the status
%% (1 the text read, 2 the term can bind, 0 or the raise of CVT_EXCEPTION
%% where it is no text; its mask with 4096 where CVT_EXCEPTION is given)
%% and the text read, "" where none
si_cvt_helper_var(Fl, HSt, HNx) :-
    si_cvt_flags(Fl, Ns),
    memberchk('CVT_VARNOFAIL', Ns),
    si_cvt_mask(Ns, Mask),
    ( memberchk('CVT_EXCEPTION', Ns) -> MS is Mask \/ 4096 ; MS = Mask ),
    format(atom(HSt), 'pl_get_text_st~w', [MS]),
    format(atom(HNx), 'pl_get_text_nx~w', [Mask]).

%% (2.77.0) the helpers of a call's flags with no CVT_EXCEPTION
si_cvt_helper_try(Fl, HOk, HNx) :-
    si_cvt_flags(Fl, Ns),
    \+ memberchk('CVT_EXCEPTION', Ns),
    \+ memberchk('CVT_VARNOFAIL', Ns),
    forall(member(N, Ns), si_cvt_bits(N, _)),
    foldl([N, M0, M]>>( si_cvt_bits(N, B), M is M0 \/ B ), Ns, 0, Mask),
    Mask =\= 0,
    format(atom(HOk), 'pl_get_text_ok~w', [Mask]),
    format(atom(HNx), 'pl_get_text_nx~w', [Mask]).

%% the helper of a PL_get_text call's flags: CVT_ATOMIC's the 2.45.0 one
si_cvt_helper(Fl, H) :-
    si_cvt_flags(Fl, Ns),
    memberchk('CVT_EXCEPTION', Ns),
    \+ memberchk('CVT_VARNOFAIL', Ns),
    forall(member(N, Ns), si_cvt_bits(N, _)),
    foldl([N, M0, M]>>( si_cvt_bits(N, B), M is M0 \/ B ), Ns, 0, Mask),
    Mask =\= 0,
    (   Mask =:= 51 -> H = pl_get_text_atomic ; format(atom(H), 'pl_get_text_m~w', [Mask]) ).

si_text_helper(H, M, function(H, [param(t, term)], string, Body)) :-
    si_text_body(M, Body0),
    si_text_end(ex, Body0, Body).

%% (2.81.0) the body of a helper of mask M, as swipl's PL_get_text()
%% reads: `bind2' where the call returns 2 under CVT_VARNOFAIL (a
%% variable, a partial list), each a raise elsewhere; a variable's name
%% under CVT_VARIABLE (not with CVT_LIST, whose list reading comes first);
%% and under CVT_WRITE, CVT_WRITE_CANONICAL or CVT_WRITEQ (W) the term
%% written wherever no class reads it
si_text_body(M, Body) :-
    TE = t_atom(string("instantiation_error")),
    (   M /\ 512 =\= 0 -> W = quoted_text
    ;   M /\ 256 =\= 0 -> W = canonical_text
    ;   M /\ 128 =\= 0 -> W = written_text
    ;   W = none
    ),
    (   W == none -> Wr = [] ; Wt =.. [W, var(t)], Wr = [return(Wt)] ),
    (   W == none -> Bind = [bind2] ; Bind = Wr ),
    (   M /\ 4 =\= 0 -> VarS = Bind
    ;   M /\ 64 =\= 0 -> VarS = [return(written_text(var(t)))]
    ;   W \== none -> VarS = Wr
    ;   VarS = [bind2]
    ),
    %% `[]', which swipl 7 keeps apart from the atom '[]': the empty text where
    %% CVT_LIST is given; else (2.81.0) no text of CVT_ATOM's, its
    %% type_error(atom, []) as swipl's (through 2.80.0 "[]"), or written
    (   M /\ 1 =\= 0
    ->  (   M /\ 4 =\= 0 -> NilS = [return(string(""))]
        ;   W \== none -> NilS = Wr
        ;   NilS = [throw(t_compound(string("type_error"), [t_atom(string("atom")), var(t)]))]
        ),
        BA = [if(t_is(nil, var(t)), NilS, []),
              if(t_is(atom, var(t)), [return(atom_text(var(t)))], [])]
    ;   BA = []
    ),
    (   M /\ 2 =\= 0 -> BS = [if(t_is(string, var(t)), [return(atomic_text(var(t)))], [])] ; BS = [] ),
    (   M /\ 24 =\= 0 -> BI = [if(t_is(integer, var(t)), [return(atomic_text(var(t)))], [])] ; BI = [] ),
    (   M /\ 32 =\= 0 -> BF = [if(t_is(float, var(t)), [return(atomic_text(var(t)))], [])] ; BF = [] ),
    (   M /\ 4 =\= 0
    ->  Code = t_compound(string("type_error"), [t_atom(string("character_code")), var(h)]),
        Char = t_compound(string("type_error"), [t_atom(string("character")), var(h)]),
        (   W == none
        ->  Bad = [if(binary(or, var(first), var(codes)), [throw(Code)], [throw(Char)])], ElVar = [bind2]
        ;   Bad = Wr, ElVar = Wr
        ),
        BL = [if(t_is(nil, var(t)), [return(string(""))], []),
              if(t_is(cons, var(t)),
                 [ assign(l, var(t)),
                   assign(codes, t_is(integer, head(var(l)))),
                   assign(first, bool(true)),
                   assign(s, string("")),
                   while(t_is(cons, var(l)),
                         [ assign(h, head(var(l))),
                           assign(c, int(-1)),
                           if(var(codes),
                              [ if(t_is(integer, var(h)), [assign(c, int_value(var(h)))], []) ],
                              [ if(t_is(atom, var(h)), [assign(c, atom_char(var(h)))], []) ]),
                           if(binary(or, binary(lt, var(c), int(0)), binary(gt, var(c), int(1114111))),
                              [ if(t_is(var, var(h)), ElVar, []) | Bad ],
                              []),
                           assign(s, binary(concat, var(s), unary(char, var(c)))),
                           assign(first, bool(false)),
                           assign(l, tail(var(l))) ]),
                   if(t_is(nil, var(l)), [return(var(s))], []),
                   if(t_is(var, var(l)), Bind, []) | Wr ],
                 [])]
    ;   BL = []
    ),
    (   M /\ 4 =\= 0, M /\ 49 =:= 0 -> Exp = "list"
    ;   M /\ 4 =\= 0 -> Exp = "text"
    ;   M /\ 48 =\= 0 -> Exp = "atomic"
    ;   Exp = "atom"
    ),
    (   W == none -> End = [throw(t_compound(string("type_error"), [t_atom(string(Exp)), var(t)]))] ; End = Wr ),
    append([[if(t_is(var, var(t)), VarS, [])], BA, BS, BI, BF, BL, End], Body0),
    si_text_bind(Body0, TE, Body).

%% the `bind2' of a body kept for the mode to read: a raise of TE in the
%% body's own form, bind2(TE)
si_text_bind(X, TE, Y) :- is_list(X), !, maplist([A, B]>>si_text_bind(A, TE, B), X, Y).
si_text_bind(bind2, TE, bind2(TE)) :- !.
si_text_bind(if(C, A0, B0), TE, if(C, A, B)) :- !, si_text_bind(A0, TE, A), si_text_bind(B0, TE, B).
si_text_bind(while(C, B0), TE, while(C, B)) :- !, si_text_bind(B0, TE, B).
si_text_bind(S, _, S).

%% a body made a helper's of mode How: ex the text, raising (bind2 the
%% instantiation error); ok whether it reads (2.77.0); nx the text or ""
%% (2.77.0); st(E) the status of CVT_VARNOFAIL, E whether it raises
si_text_end(How, X, Y) :- is_list(X), !, maplist([A, B]>>si_text_end(How, A, B), X, Y).
si_text_end(How, if(C, A0, B0), if(C, A, B)) :- !, si_text_end(How, A0, A), si_text_end(How, B0, B).
si_text_end(How, while(C, B0), while(C, B)) :- !, si_text_end(How, B0, B).
si_text_end(ex, bind2(TE), throw(TE)) :- !.
si_text_end(ok, bind2(_), return(bool(false))) :- !.
si_text_end(ok, throw(_), return(bool(false))) :- !.
si_text_end(ok, return(_), return(bool(true))) :- !.
si_text_end(nx, bind2(_), return(string(""))) :- !.
si_text_end(nx, throw(_), return(string(""))) :- !.
si_text_end(st(_), bind2(_), return(int(2))) :- !.
si_text_end(st(_), return(_), return(int(1))) :- !.
si_text_end(st(false), throw(_), return(int(0))) :- !.
si_text_end(_, S, S).

%% (2.45.0) `(rc = f(...))' as a condition: the assignment made before
%% it, the condition the local's truth
si_cond(assign('=', id(V), E), Ctx, _, binary(ne, var(V), int(0))) :-
    E = call(id(F), _), ( si_srcfn(Ctx, F, _) ; swipl_api(value_fn(F, _), _) ), si_local(V), !,
    si_expr(E, Ctx, IE), si_set_int(V, IE, Ir), si_list(Ir, Irs),
    forall(member(S, Irs), si_pre_add(S)).
%% PL_get_text(T, &V, CVT_ATOMIC|CVT_EXCEPTION): V the text, the call
%% made before the condition (it raises where T is no atomic term)
si_cond(call(id(F), [T, un('&', id(V)), Fl]), Ctx, _, IC) :-
    swipl_api(getter_text(F, 3), _), !,
    (   si_cvt_helper(Fl, H)
    ->  si_term_arg(T, Ctx, IT), si_pre_add(assign(V, call(H, [IT]))), IC = bool(true)
    ;   si_cvt_helper_try(Fl, HOk, HNx)
    ->  %% (2.77.0) no CVT_EXCEPTION: the condition is whether it reads
        si_term_arg(T, Ctx, IT), si_pre_add(assign(V, call(HNx, [IT]))), IC = call(HOk, [IT])
    ;   si_cvt_helper_var(Fl, HSt, HNx)
    ->  %% (2.81.0) CVT_VARNOFAIL: the call's 2 (the term can bind) holds
        %% as its TRUE does; the text read, "" where it can bind
        si_term_arg(T, Ctx, IT), si_pre_add(assign(V, call(HNx, [IT]))),
        IC = binary(ne, call(HSt, [IT]), int(0))
    ;   throw(si_open(system, [F]))
    ),
    si_env_add(V, string).
si_cond(call(id(F), Args), Ctx, _, IE) :-
    ( si_srcfn(Ctx, F, _) ; swipl_api(value_fn(F, _), _) ), !,
    si_expr(call(id(F), Args), Ctx, IE0),
    ( si_type(IE0, int) -> IE = binary(ne, IE0, int(0)) ; IE = IE0 ).
si_cond(C, Ctx, G, IC) :- si_facts_on(Ctx), si_fcond(C, Ctx, G, IC0), !, IC = IC0.
si_cond(un('!', A), Ctx, G, unary(not, IA)) :- !, si_cond(A, Ctx, G, IA).
si_cond(bin('&&', A, B), Ctx, G, binary(and, IA, IB)) :- !,
    si_getters(A, G, G1), si_cond(A, Ctx, G1, IA), si_cond(B, Ctx, G1, IB).
si_cond(bin('||', A, B), Ctx, G, binary(or, IA, IB)) :- !,
    si_cond(A, Ctx, G, IA), si_cond(B, Ctx, G, IB).
si_cond(call(id(F), Args), Ctx, _, IC) :-
    length(Args, N), swipl_api(test(F, N), P), !,
    si_fill(P, Args, Ctx, IC).
si_cond(call(id(F), [T, un('&', id(_))]), Ctx, _, IC) :-
    swipl_api(getter(F, 2), get(Test, _, _)), !,
    si_fill(Test, [T], Ctx, IC).
si_cond(call(id(F), [T, un('&', id(V)), Eof]), Ctx, _, bool(true)) :-
    swipl_api(getter_raise(F, 3), H), !,
    si_term_arg(T, Ctx, IT), si_expr(Eof, Ctx, IE0), si_as(int, IE0, IE),
    si_pre_add(assign(V, call(H, [IT, IE]))),
    si_const_drop(V), si_env_add(V, int).
si_cond(call(id(F), Args), Ctx, _, IC) :-
    length(Args, N), swipl_api(value(F, N), P), !,
    si_fill(P, Args, Ctx, IC).
%% PL_scan_options(List, ...): the option reader of option_ir.pl, into the
%% record o
si_cond(call(id('PL_scan_options'), [L|_]), Ctx, _, call(options, [IL, var(o)])) :-
    Ctx = ctx(_, OVars, _), OVars \== [], !,
    si_expr(L, Ctx, IL).
%% an option's variable as C reads it, `if (x)': an atom or a term given;
%% a number not 0 (2.35.0: c_stack(0) is no c_stack)
si_cond(id(V), ctx(_, OVars, _), _, IC) :-
    memberchk(V-O-K, OVars), !,
    (   memberchk(K, [atom, term]) -> atom_concat(has_, O, H), IC = field(var(o), H)
    ;   IC = binary(ne, field(var(o), O), int(0))
    ).
%% a comparison: X == alias, alias an atom option (given, and its text)
si_cond(bin(Op, A, B), Ctx, G, IC) :-
    memberchk(Op-IOp, ['=='-eq, '!='-ne, '<'-lt, '>'-gt, '<='-le, '>='-ge]), !,
    Ctx = ctx(_, OVars, _),
    (   B = id(V), memberchk(V-O-atom, OVars), Op == '=='
    ->  atom_concat(has_, O, H), atom_concat(O, '_name', VN),
        si_expr(A, Ctx, G, IA),
        IC = binary(and, field(var(o), H), binary(eq, IA, field(var(o), VN)))
    ;   si_expr(A, Ctx, G, IA), si_expr(B, Ctx, G, IB), IC = binary(IOp, IA, IB)
    ).
%% (2.58.0) an int local read as a truth: a goto's flag (si_ungoto/2)
si_cond(id(V), _, _, binary(ne, var(V), int(0))) :- si_local(V), si_type(var(V), int), !.
si_cond(C, _, _, _) :- si_names(C, Ns), throw(si_open(system, Ns)).

%% the getters of a condition's left side: V-Value, where PL_get_X(T, &V)
%% stands, so the right side's V reads the getter's output
si_getters(call(id(F), [T, un('&', id(V))]), G, [V-T-F|G]) :-
    swipl_api(getter(F, 2), _), !.
si_getters(_, G, G).

si_expr(E, Ctx, IE) :- si_expr(E, Ctx, [], IE).

%% (2.45.0) a box read, a text's length, a character, the stream a
%% redir_context is, the calls of the sources' functions and the API's
si_expr(id(X), _, _, field(var(X), v)) :- si_boxed(X), !.
si_expr(un('*', id(P)), _, _, field(var(P), v)) :- si_boxed(P), !.
si_expr(dot(id(T), length), _, _, unary(len, var(T))) :- si_type(var(T), string), !.
si_expr(dot(id(R), stream), _, _, var(R)) :- si_type(var(R), rec(redir)), !.
si_expr(chr(C), _, _, int(C)) :- integer(C), !.
si_expr(call(id(F), Args), Ctx, _, call(F, IArgs)) :- si_srcfn(Ctx, F, PTs), !,
    length(Args, N), ( length(PTs, N) -> true ; throw(si_open(system, [F])) ),
    maplist([PT, A, IA]>>si_arg_for(PT, A, Ctx, IA), PTs, Args, IArgs).
si_expr(call(id(F), Args), Ctx, _, call(H, IArgs)) :- swipl_api(value_fn(F, N), call(H, Is)), length(Args, N), !,
    swipl_api_helper(H, function(_, HPs, _, _)),
    findall(IA, ( nth1(K, Is, I), nth1(I, Args, A), nth1(K, HPs, param(_, PT)), si_arg_for(PT, A, Ctx, IA) ), IArgs).
si_expr(call(id(F), [T, un('&', id(At))]), Ctx, _, var(Tmp)) :- F == get_chr_from_text, swipl_api(effect(F, 2), _), !,
    si_expr(T, Ctx, IT0), si_as(string, IT0, IT),
    si_fresh(chr, Tmp), si_env_add(Tmp, int),
    si_pre_add(if(binary(lt, var(At), unary(len, IT)),
                  [assign(Tmp, binary(code_at, IT, var(At))), assign(At, binary(add, var(At), int(1)))],
                  [assign(Tmp, int(-1))])).
si_expr(call(id(F), [C, Out]), Ctx, _, int(0)) :- F == 'Sputcode', swipl_api(effect(F, 2), _), !,
    si_expr(C, Ctx, IC0), si_as(int, IC0, IC), si_arg_for(rec(redir), Out, Ctx, IO),
    si_pre_add(set_field(IO, text, binary(concat, field(IO, text), unary(char, IC)))).
si_expr(index(id(A), I), Ctx, G, table_get(Tb, KE)) :- si_cstate(Ctx, A, Tb, Off, _), !,
    si_expr(I, Ctx, G, IE0), si_as(int, IE0, IE), si_ckey(IE, Off, KE).
si_expr(frg_context, _, _, int_value(var(redo_in))) :- !.
si_expr(bin(Op, A, B), Ctx, G, binary(IOp, IA, IB)) :-
    memberchk(Op-IOp, ['+'-add, '-'-sub, '*'-mul]), !,
    si_expr(A, Ctx, G, IA0), si_as(int, IA0, IA), si_expr(B, Ctx, G, IB0), si_as(int, IB0, IB).
si_expr(E, Ctx, G, IE) :- si_facts_on(Ctx), si_fexpr(E, Ctx, G, IE0), !, IE = IE0.
si_expr(id(V), Ctx, G, IE) :- memberchk(V-T-F, G), !,
    swipl_api(getter(F, 2), get(_, Out, _)), si_fill(Out, [T], Ctx, IE).
si_expr(id(V), _, _, var(V)) :- nb_getval('$si_env', Env), memberchk(V-_, Env), !.
si_expr(id(V), ctx(_, OVars, _), _, field(var(o), O)) :- memberchk(V-O-_, OVars), !.
si_expr(id(A), _, _, string(S)) :- sub_atom(A, 0, 5, _, 'ATOM_'), !,
    sub_atom(A, 5, _, 0, N), atom_string(N, S).
si_expr(num(N), _, _, int(N)) :- integer(N), !.
si_expr(un('-', num(N)), _, _, int(M)) :- integer(N), !, M is -N.
%% (2.47.0) a name or a path whose fact gives no value where swipl's C reads
%% one: open for that fact, its key named and the fact given (through
%% 2.46.0 the field's bare name, `symbol', and no key to ask again)
si_expr(E, Ctx, _, _) :-
    si_facts_on(Ctx), ( si_path(E) ; E = id(_), si_fact_name(E, Ctx) ),
    catch(si_key(E, K), _, fail), si_fact(Ctx, K, M), M \= value(_), !,
    throw(si_open(fact, [K, given(M)])).
si_expr(E, _, _, _) :- si_names(E, Ns), throw(si_open(system, Ns)).

si_env_add(N, T) :-
    nb_getval('$si_env', Env), ( memberchk(N-_, Env) -> true ; nb_setval('$si_env', [N-T|Env]) ).

%% the names of what keeps a part open: the calls, the fields and the
%% globals it uses that the API facts do not cover
si_names(X, Names) :-
    findall(N, si_name(X, N), Ns0),
    sort(Ns0, Ns),
    ( Ns == [] -> Names = [unknown] ; Names = Ns ).

si_name(call(id(F), _), F) :- \+ swipl_api(test(F, _), _), \+ swipl_api(getter(F, _), _),
                              \+ swipl_api(value(F, _), _), \+ swipl_api(raise(F, _), _), F \== 'PL_error'.
si_name(arrow(_, F), F).
si_name(id(G), G) :- memberchk(G, ['GD', 'LD']), !.
%% a name the translation does not hold: a variable of swipl's machinery
si_name(id(V), V) :- \+ sub_atom(V, 0, 5, _, 'ATOM_'), \+ swipl_api(end(V), _),
                     nb_getval('$si_env', Env), \+ memberchk(V-_, Env),
                     nb_getval('$si_ovars', OVs), \+ memberchk(V-_-_, OVs).
si_name(X, N) :- compound(X), X =.. [_|As], member(A, As), si_name(A, N).

%% ---- the facts (2.35.0; REPOSITORY-PLAN.md, stage 5's general path, 5h) --------
%%
%% facts(Fs) closes the parts the API facts leave open: each fact(Key,
%% Meaning) is the knowledge base's answer about one of swipl's names,
%% never code. Key is a function ('alloc_thread'), a global or a path from
%% one ('GD->thread.enabled', 'threadTable'), a struct type
%% ('PL_thread_info_t'), or a field of one ('PL_thread_info_t->detached'):
%% a variable of a struct type is that type, so a fact holds wherever the
%% type stands, in a helper too. Meaning:
%%
%%   none        no counterpart in the target and nothing observable needs
%%               one: a statement that declares, sets or calls it alone is
%%               dropped; read in a condition it is false (it holds nothing)
%%   value(V)    it is V in the target: bool(B), int(N), string(S),
%%               same(Name) (the predicate's variable Name), sibling(I)
%%               (the sibling's I-th argument after its call); a statement
%%               that sets it is dropped (the fact says what it holds)
%%   sibling     a part of the work the target's sibling predicate does:
%%               a call of it is the sibling's call, made once where the
%%               last such call stands; a test of it is true
%%   call(Goal)  a call of it is the target's predicate Goal, its arguments
%%               arg(I) (the predicate's I-th), sibling(I), same(Name), an
%%               atom or an integer; it fails where Goal fails
%%   state(Tb, KT, VT, Init)  a table the reasoning keeps, its first
%%               entries Init: swipl's hash table calls over it are the
%%               table's (lookupHTable, addNewHTable, deleteHTable)
%%   helper      a function of swipl's, read from text(T) and inlined where
%%               it stands as `if (!H(...)) { failure }': its returns of
%%               FALSE the failure, of a unification its test, of TRUE at
%%               its end nothing, a raise a raise
%%   gap(Why)    what the target cannot do: the predicate goes on as if it
%%               held, and the gap is said; in a condition (2.59.0), as
%%               if it did not hold where holding makes the branch taken
%%               certainly raise or fail and not holding does not
%%               (si_gap_reading/7)
%%
%% The key `sibling' says the sibling's call: fact(sibling, Head), Head's
%% arguments arg(I) or new (a fresh variable, the sibling's output), and
%% hosts([Name/Arity-CFunction]) the target's C function of each predicate
%% called. A name no fact covers leaves its part open, Why `missing' and
%% Names the keys to ask.

si_facts_on(ctx(_, _, Os)) :- memberchk(facts(_), Os).

si_fact(ctx(_, _, Os), K, M) :-
    memberchk(facts(Fs), Os), memberchk(fact(K, M), Fs), !.

si_machine_var(V, T) :-
    nb_getval('$si_env', Env), memberchk(V-machine(T), Env), !.

si_local(V) :-
    nb_getval('$si_env', Env), memberchk(V-T, Env), !, T \= machine(_).

si_ovar(V, ctx(_, OVars, _)) :- memberchk(V-_-_, OVars), !.

si_type_base(CT, B) :-
    (   sub_atom(CT, Bf, _, 0, ' *') -> sub_atom(CT, 0, Bf, _, B0) ; B0 = CT ),
    (   atom_concat('const ', B1, B0) -> B = B1 ; B = B0 ).

si_key(id(V), K) :- !, ( si_machine_var(V, T) -> K = T ; K = V ).
si_key(arrow(E, F), K) :- !, si_key(E, K0), atomic_list_concat([K0, '->', F], K).
si_key(dot(E, F), K) :- !, si_key(E, K0), atomic_list_concat([K0, '.', F], K).
si_key(index(E, _), K) :- !, si_key(E, K0), atom_concat(K0, '[]', K).
si_key(cast(_, E), K) :- !, si_key(E, K).
si_key(un('&', E), K) :- !, si_key(E, K).
si_key(un('*', E), K) :- !, si_key(E, K).

si_path(E) :- ( E = arrow(_, _) ; E = dot(_, _) ; E = index(_, _) ), !.

%% a name the facts cover: no local of the translation's, no option's
%% variable, no ATOM_x, no constant or end of the API's
si_fact_name(id(V), Ctx) :-
    \+ si_local(V), \+ si_ovar(V, Ctx), \+ sub_atom(V, 0, 5, _, 'ATOM_'), \+ si_cstate(Ctx, V, _, _, _),
    \+ swipl_api(const(V), _), \+ swipl_api(end(V), _).

%% a function of the API's own
si_api_name(F) :-
    (   swipl_api(test(F, _), _) ; swipl_api(getter(F, _), _) ; swipl_api(value(F, _), _)
    ;   swipl_api(raise(F, _), _) ; swipl_api(nothing_call(F), _) ; swipl_api(put(F, _), _)
    ;   swipl_api(new_ref(F), _) ; swipl_api(htable(F, _), _) ; swipl_api(test_value(F, _), _)
    ;   swipl_api(raise_call(F, _), _) ; memberchk(F, ['PL_error', 'PL_scan_options'])
    ;   swipl_api(getter_raise(F, _), _) ; swipl_api(frame_open(F), _) ; swipl_api(frame_rewind(F), _)
    ;   memberchk(F, ['ForeignControl', 'ForeignContextInt', 'ForeignRedoInt'])
    ;   swipl_api(getter_text(F, _), _) ; swipl_api(effect(F, _), _) ; swipl_api(value_fn(F, _), _)
    ), !.

%% what a name or a path means; a machine variable alone is none
si_meaning(E, Ctx, M) :-
    si_key(E, K),
    (   si_fact(Ctx, K, M0) -> M = M0
    ;   E = id(V), si_machine_var(V, _) -> M = none
    ;   throw(si_open(missing, [K]))
    ).

%% the part is open for the facts it lacks: every key of the unit with none
si_missing(Unit, Ctx) :-
    findall(K, ( si_key_in(Unit, Ctx, K), \+ si_fact(Ctx, K, _) ), Ks0),
    sort(Ks0, Ks),
    (   Ks == [] -> si_names(Unit, Ns), throw(si_open(system, Ns)) ; throw(si_open(missing, Ks)) ).

si_key_in(call(id(F), As), Ctx, K) :- !,
    (   \+ si_api_name(F), K = F
    ;   member(A, As), si_key_in(A, Ctx, K)
    ).
si_key_in(index(id(A), I), Ctx, K) :- si_cstate(Ctx, A, _, _, _), !, si_key_in(I, Ctx, K).
si_key_in(E, Ctx, K) :- si_path(E), !,
    (   si_path_root(E, id(V)), \+ si_local(V), \+ si_ovar(V, Ctx), si_key(E, K)
    ;   si_sub(E, index(_, I)), si_key_in(I, Ctx, K)
    ).
si_key_in(id(V), Ctx, V) :- !, si_fact_name(id(V), Ctx), \+ si_machine_var(V, _).
si_key_in(decl(CT, _, I), Ctx, K) :- !,
    (   \+ swipl_api(type(CT), _), si_type_base(CT, K)
    ;   I \== none, si_key_in(I, Ctx, K)
    ).
si_key_in(X, Ctx, K) :- is_list(X), !, member(Y, X), si_key_in(Y, Ctx, K).
si_key_in(X, Ctx, K) :- compound(X), X =.. [_|As], member(A, As), si_key_in(A, Ctx, K).

si_path_root(arrow(E, _), R) :- !, si_path_root(E, R).
si_path_root(dot(E, _), R) :- !, si_path_root(E, R).
si_path_root(index(E, _), R) :- !, si_path_root(E, R).
si_path_root(E, E).

si_gap(K, W) :-
    nb_getval('$si_gaps', G),
    ( memberchk(gap(K, W), G) -> true ; nb_setval('$si_gaps', [gap(K, W)|G]) ).

si_const(V, N) :- nb_getval('$si_const', Cs), memberchk(V-N, Cs), !.
si_const_set(V, N) :-
    nb_getval('$si_const', Cs0), exclude([X-_]>>(X == V), Cs0, Cs1), nb_setval('$si_const', [V-N|Cs1]).
si_const_drop(V) :-
    nb_getval('$si_const', Cs0), exclude([X-_]>>(X == V), Cs0, Cs1), nb_setval('$si_const', Cs1).

si_tail(ctx(_, _, Os)) :- memberchk(tail(true), Os).
si_helper(ctx(_, _, Os), Fail) :- memberchk(helper(_, Fail), Os), !.
si_untail(ctx(E, O, Os), ctx(E, O, Os1)) :-
    (   selectchk(tail(_), Os, Os0) -> Os1 = [tail(false)|Os0] ; Os1 = Os ).

%% ---- statements, with the facts ---------------------------------------------

si_fstmt(return(E), Ctx, Ir) :- si_helper(Ctx, Fail), !, si_hreturn(E, Ctx, Fail, Ir).
si_fstmt(return, Ctx, skip) :- si_helper(Ctx, _), !,
    ( si_tail(Ctx) -> true ; throw(si_open(return_inside, [return])) ).
si_fstmt(macro(M), Ctx, skip) :- \+ swipl_api(nothing(M), _), !,
    ( si_fact(Ctx, M, none) -> true ; throw(si_open(missing, [M])) ).
si_fstmt(decl(CT, N, Init), Ctx, Ir) :- \+ si_ovar(N, Ctx), si_fdecl(CT, N, Init, Ctx, Ir), !.
si_fstmt(expr(assign('=', L, R)), Ctx, Ir) :- !, si_fassign(L, R, Ctx, Ir).
si_fstmt(expr(call(id(F), Args)), Ctx, Ir) :-
    F \== 'PL_error', \+ swipl_api(raise(F, _), _), !,
    si_fcall_stmt(F, Args, Ctx, Ir).
si_fstmt(if(C, Th, El), Ctx, Ir) :- !, si_fif(C, Th, El, Ctx, Ir).

%% a declaration: of a struct type the facts call none, a machine variable;
%% a new term reference; a conditional value; an integer constant
si_fdecl(CT, N, _, Ctx, skip) :-
    \+ swipl_api(type(CT), _), !,
    si_type_base(CT, B),
    (   si_fact(Ctx, B, none) -> si_env_add(N, machine(B)) ; throw(si_open(missing, [B])) ).
si_fdecl(CT, N, call(id(F), []), _, skip) :-
    swipl_api(new_ref(F), _), !, swipl_api(type(CT), T), si_env_add(N, T).
%% (2.47.0) a condition the facts decide: the branch it takes alone (the
%% other, never run, read no fact: `th->alias ? th->alias : th->symbol'
%% with th->alias `none' opened for that `none' in the branch not taken)
si_fdecl(CT, N, cond(C, A, B), Ctx, assign(N, IE)) :-
    swipl_api(type(CT), T0),
    si_cond(C, Ctx, IC0), si_simplify(IC0, IC),
    (   IC == bool(true) -> E = A, D = B ; IC == bool(false) -> E = B, D = A ),
    !,
    si_dropped([expr(D)], C, Ctx),
    si_expr(E, Ctx, IE0),
    (   si_type(IE0, term) -> T = term, IE = IE0 ; T = T0, si_as(T0, IE0, IE) ),
    si_env_add(N, T).
si_fdecl(CT, N, cond(C, A, B), Ctx, if(IC, [assign(N, IA)], [assign(N, IB)])) :- !,
    swipl_api(type(CT), T0),
    si_cond(C, Ctx, IC),
    si_expr(A, Ctx, IA0), si_expr(B, Ctx, IB0),
    (   ( si_type(IA0, term) ; si_type(IB0, term) )
    ->  T = term, si_as(term, IA0, IA), si_as(term, IB0, IB)
    ;   T = T0, IA = IA0, IB = IB0
    ),
    si_env_add(N, T).
si_fdecl(CT, N, Init, _, assign(N, int(V))) :-
    swipl_api(type(CT), int), si_const_value(Init, V), !,
    si_env_add(N, int), si_const_set(N, V).

si_const_value(num(N), N) :- integer(N), !.
si_const_value(un('-', num(N)), M) :- integer(N), !, M is -N.
si_const_value(id(X), N) :- swipl_api(const(X), int(N)), !.

%% an assignment: to a local, its value or the call's effect (the local
%% keeps its constant: a call that comes back succeeded); to an option's
%% variable, nothing a fact keeps; to a machine variable, a field or a
%% global, nothing, the calls of its value made where they do something
%% (a field the sibling writes too, its fact `sibling', since 2.38.0)
si_fassign(id(V), R, Ctx, Ir) :- si_local(V), !,
    (   R = call(id(F), Args), \+ si_api_name(F)
    ->  si_fcall_effect(F, Args, Ctx, Ir)
    ;   si_expr(R, Ctx, E0), si_set_as(V, E0, E), Ir = assign(V, E),
        ( E = int(N) -> si_const_set(V, N) ; si_const_drop(V) )
    ).
si_fassign(id(V), R, Ctx, skip) :- si_ovar(V, Ctx), !,
    (   R = call(id(F), _), \+ si_api_name(F), si_meaning(id(F), Ctx, M), ( M == none ; M = gap(_) )
    ->  ( M = gap(W) -> si_gap(F, W) ; true )
    ;   throw(si_open(option_set, [V]))
    ).
%% (2.69.1) a table given where swipl's C sets a value is no meaning of
%% it: the fact is asked again (through 2.69.0 the write was dropped, and
%% the field read as true in a condition: run M's threads all detached)
si_fassign(L, R, Ctx, _) :-
    si_meaning(L, Ctx, M), M = state(_, _, _, _), \+ si_table_made(R), !,
    si_key(L, K), throw(si_open(fact, [K, given(M)])).
si_fassign(L, R, Ctx, Ir) :-
    si_meaning(L, Ctx, M),
    (   ( M == none ; M == sibling ; M = value(_) ; M = state(_, _, _, _) ; M = gap(_) )
    ->  ( M = gap(W) -> si_key(L, K), si_gap(K, W) ; true ),
        si_fvalue_calls(R, Ctx, Ir)
    ;   si_missing(expr(assign('=', L, R)), Ctx)
    ).

%% the calls of a value set into nothing: the sibling's, a target's call,
%% or calls that do nothing in the target
si_fvalue_calls(call(id(F), Args), Ctx, Ir) :- \+ si_api_name(F), !, si_fcall_effect(F, Args, Ctx, Ir).
si_fvalue_calls(R, Ctx, skip) :-
    forall(si_sub(R, call(id(F), _)),
           (   swipl_api(nothing_call(F), _) -> true
           ;   swipl_api(htable(F, new), _) -> true
           ;   si_api_name(F) -> si_missing(R, Ctx)
           ;   si_meaning(id(F), Ctx, M), ( M == none ; M = value(_) ; M == sibling )
           ->  true
           ;   si_missing(R, Ctx)
           )).

%% a call for its effect in the target
si_fcall_effect(F, _Args, Ctx, Ir) :-
    si_meaning(id(F), Ctx, M),
    (   M == none -> Ir = skip
    ;   M = gap(W) -> si_gap(F, W), Ir = skip
    ;   M == sibling -> Ir = sibling_call
    ;   M = call(G) -> si_call_test(F, G, Ctx, IC), Ir = if(unary(not, IC), [fail], [])
    ;   M = value(_) -> Ir = skip
    ;   throw(si_open(call_kind, [F]))
    ).

si_fcall_stmt(F, _, _, skip) :- swipl_api(nothing_call(F), _), !.
si_fcall_stmt(F, [id(V), A], Ctx, assign(V, E)) :- swipl_api(put(F, 2), P), !, si_fill(P, [id(V), A], Ctx, E).
si_fcall_stmt(F, Args, Ctx, Ir) :- swipl_api(htable(F, Op), _), !, si_htable(Op, Args, Ctx, Ir).
si_fcall_stmt(F, Args, Ctx, Ir) :- \+ si_api_name(F), !, si_fcall_effect(F, Args, Ctx, Ir).

%% swipl's hash table calls over a table of state
si_htable(put, [id(G), K, V], Ctx, table_put(Tb, IK, IV)) :- si_state(G, Ctx, Tb, KT, VT), !,
    si_expr(K, Ctx, K0), si_as(KT, K0, IK), si_expr(V, Ctx, V0), si_as(VT, V0, IV).
si_htable(remove, [id(G), K], Ctx, table_remove(Tb, IK)) :- si_state(G, Ctx, Tb, KT, _), !,
    si_expr(K, Ctx, K0), si_as(KT, K0, IK).
si_htable(_, [id(G)|_], Ctx, skip) :- si_fact(Ctx, G, none), !.
%% open for the table's facts: its arguments' keys, never the operation's
%% name (the fifth live run asked `put')
si_htable(_, Args, Ctx, _) :- si_missing(Args, Ctx).

si_state(G, Ctx, Tb, KT, VT) :- si_fact(Ctx, G, state(Tb, KT, VT, _)).

%% ---- C state, loops and a nondeterministic predicate's parts (2.42.0) ----------
%%
%% A file-scope array of the sources (c_reader:c_globals/3), or a pointer
%% into one, is a table of the program (option globals(Gs)): its key the
%% index the array is read at (a pointer's index plus its offset into the
%% array), its values the array's type; never a key to ask.
si_cstate(ctx(_, _, Os), A, Tb, Off, VT) :-
    memberchk(globals(Gs), Os),
    (   memberchk(global(A, CT, array(_)), Gs) -> Tb = A, Off = 0
    ;   memberchk(global(A, _, alias(Tb, Off)), Gs), memberchk(global(Tb, CT, array(_)), Gs)
    ),
    swipl_api(type(CT), VT), !.

%% (2.45.0) a parameter's type: the API's, or a box for a scalar handed by
%% its place (`size_t *i')
si_param_type(CT, T) :- swipl_api(type(CT), T), !.
si_param_type(CT, rec(box)) :- si_scalar_ptr(CT).

si_scalar_ptr(CT) :- memberchk(CT, ['size_t *', 'int *', 'long *', 'int64_t *', 'unsigned int *']).

si_fn_mode(ctx(_, _, Os), T) :- memberchk(mode(fn(T)), Os).

%% the functions of the sources the program holds: F-ParamTypes
si_srcfn(ctx(_, _, Os), F, PTs) :- memberchk(srcfns(Ss), Os), memberchk(F-PTs, Ss).

si_boxed(V) :- nb_current('$si_boxes', Bs), memberchk(V, Bs), !.
si_boxed(V) :- nb_getval('$si_env', Env), memberchk(V-T, Env), T == rec(box), !.

%% the locals a function hands by their place to a function of the
%% sources whose parameter there is a box
si_boxed_locals(Body, Options, Boxes) :-
    (   memberchk(srcfns(Ss), Options)
    ->  findall(X, ( si_sub(Body, call(id(F), Args)), memberchk(F-PTs, Ss),
                     nth1(K, Args, un('&', id(X))), nth1(K, PTs, rec(box)) ), Bs0),
        sort(Bs0, Boxes)
    ;   Boxes = []
    ).

%% an argument for a parameter of type PT
si_arg_for(PT, un('&', id(X)), _, var(X)) :- memberchk(PT, [rec(_), string]), !.
si_arg_for(rec(_), dot(id(R), stream), _, var(R)) :- !.
si_arg_for(rec(_), id(P), _, var(P)) :- !.
si_arg_for(term, A, Ctx, IA) :- !, si_term_arg(A, Ctx, IA0), si_as(term, IA0, IA).
si_arg_for(PT, A, Ctx, IA) :- si_expr(A, Ctx, IA0), si_as(PT, IA0, IA).

%% an int local set from a value: a truth made 1 or 0
si_set_int(V, IE, Ir) :-
    (   ( si_type(IE, bool) ; si_type(IE, pred) )
    ->  Ir = if(IE, [assign(V, int(1))], [assign(V, int(0))])
    ;   Ir = assign(V, IE)
    ),
    si_const_drop(V).

si_fresh(Base, N) :-
    ( nb_current('$si_fresh', K0) -> true ; K0 = 0 ), K is K0 + 1, nb_setval('$si_fresh', K),
    format(atom(N), '~w_~w', [Base, K]).

si_ckey(IE, 0, IE) :- !.
si_ckey(int(N), Off, int(M)) :- !, M is N + Off.
si_ckey(IE, Off, binary(add, IE, int(Off))).

si_list(X, L) :- ( is_list(X) -> exclude(==(skip), X, L) ; X == skip -> L = [] ; L = [X] ).

%% a loop: what its body and its step assign is no constant in its
%% condition; a condition that needs a statement before it is not read
si_loop(C, B, Ctx, while(IC, IB)) :-
    forall(( si_sub(B, X), si_assigned(X, V) ), si_const_drop(V)),
    ( nb_current('$si_pre', Old) -> true ; Old = [] ), nb_setval('$si_pre', []),
    ( C == none -> IC = bool(true) ; si_cond(C, Ctx, IC) ),
    nb_getval('$si_pre', Pre), nb_setval('$si_pre', Old),
    ( Pre == [] -> true ; throw(si_open(system, [loop_condition])) ),
    si_untail(Ctx, CtxB),
    si_stmts(B, CtxB, IB0), exclude(==(skip), IB0, IB1),
    si_tidy(IB1, IB).

si_assigned(assign(_, id(V), _), V).
si_assigned(post(_, id(V)), V).
si_assigned(pre(_, id(V)), V).

si_step('++', V, assign(V, binary(add, var(V), int(1)))) :- si_const_drop(V).
si_step('--', V, assign(V, binary(sub, var(V), int(1)))) :- si_const_drop(V).

%% a nondeterministic predicate's context handed on: its start (the first
%% call) or the next try's (a redo), an int in redo_out
si_frg_ctx(E, Ctx, [if(unary(not, unify(var(redo_out), t_int(IE))), [fail], []), succeed]) :-
    si_expr(E, Ctx, IE0), si_as(int, IE0, IE).

%% an if: a helper's `if (!H(...)) { failure }', or `if (H(...)) { then }
%% else { failure }', inlined; else its
%% condition, decided where the facts decide it
si_fif(un('!', call(id(H), Args)), Th, [], Ctx, Ir) :- si_fact(Ctx, H, helper), !,
    si_untail(Ctx, CtxT),
    si_stmts(Th, CtxT, Fail0), exclude(==(skip), Fail0, Fail),
    si_inline(H, Args, Fail, Ctx, Ir).
si_fif(call(id(H), Args), Th, El, Ctx, Ir) :- si_fact(Ctx, H, helper), !,
    si_untail(Ctx, CtxT),
    si_stmts(El, CtxT, Fail0), exclude(==(skip), Fail0, Fail),
    si_inline(H, Args, Fail, CtxT, Ir1),
    si_stmts(Th, Ctx, Ir2), exclude(==(skip), Ir2, Ir3),
    append(Ir1, Ir3, Ir).
%% (2.58.0) a getter's output read after it, `if (PL_get_atom(t, &a)) {
%% ... a ... }', `if (!PL_get_integer(t, &i)) { failure } ... i ...': set
%% where the getter holds, from its value
si_fif(call(id(F), [T, un('&', id(V))]), Th, El, Ctx, Ir) :-
    swipl_api(getter(F, 2), get(Test, Out, _)), si_read_var(V), !,
    si_fill(Test, [T], Ctx, IC), si_fill(Out, [T], Ctx, IE0), si_set_as(V, IE0, IE),
    si_stmts(Th, Ctx, T0), si_stmts(El, Ctx, E0),
    exclude(==(skip), T0, T1), exclude(==(skip), E0, E1),
    Ir = if(IC, [assign(V, IE)|T1], E1).
si_fif(un('!', call(id(F), [T, un('&', id(V))])), Th, El, Ctx, Ir) :-
    swipl_api(getter(F, 2), get(Test, Out, _)), si_read_var(V), !,
    si_fill(Test, [T], Ctx, IC), si_fill(Out, [T], Ctx, IE0), si_set_as(V, IE0, IE),
    si_stmts(Th, Ctx, T0), si_stmts(El, Ctx, E0),
    exclude(==(skip), T0, T1), exclude(==(skip), E0, E1),
    Ir = if(unary(not, IC), T1, [assign(V, IE)|E1]).
si_fif(C, Th, El, Ctx, Ir) :-
    ( nb_current('$si_pre', Pre0) -> true ; Pre0 = [] ),
    catch(si_cond(C, Ctx, IC0), si_open(missing, _), si_missing(C, Ctx)),
    si_simplify(IC0, IC1),
    (   si_gap_reading(C, Ctx, Th, El, Pre0, IC1, IC2) -> IC = IC2 ; IC = IC1 ),
    (   ( IC == bool(true) ; IC == bool(false) ) -> si_taken(IC, Th, El, BrT), si_made(BrT, C, Ctx) ; true ),
    (   IC == bool(true) -> si_dropped(El, C, Ctx), si_stmts(Th, Ctx, Ir)
    ;   IC == bool(false) -> si_dropped(Th, C, Ctx), si_stmts(El, Ctx, Ir)
    ;   si_stmts(Th, Ctx, T0), si_stmts(El, Ctx, E0),
        exclude(==(skip), T0, T1), exclude(==(skip), E0, E1),
        ( T1 == [], E1 == [] -> Ir = skip ; Ir = if(IC, T1, E1) )
    ).

%% a helper's body in place of its call: its locals named after it, its
%% parameters the caller's arguments
si_inline(H, Args, Fail, Ctx, Ir) :-
    Ctx = ctx(Env, OV, Os),
    (   memberchk(text(T), Os) -> true ; throw(si_open(helper_text, [H])) ),
    (   memberchk(defined(D), Os) -> COs = [defined(D)] ; COs = [] ),
    (   (   memberchk(unit(U), Os) -> c_facts_function(U, H, function(_, Ps, B0))
        ;   catch(c_function(T, H, COs, function(_, Ps, B0)), error(_, _), fail)
        )
    ->  true
    ;   throw(si_open(helper_unread, [H]))
    ),
    si_ungoto(B0, B),
    (   si_sub(B, goto(_)) -> throw(si_open(helper_goto, [H])) ; true ),
    length(Ps, NP),
    (   length(Args, NP) -> true ; throw(si_open(helper_arity, [H])) ),
    findall(P-A, ( nth1(I, Ps, param(_, P)), nth1(I, Args, A) ), Sub),
    findall(L, si_sub(B, decl(_, L, _)), Ls0), sort(Ls0, Ls),
    downcase_atom(H, HL),
    si_rename(B, HL, Ls, Sub, B1),
    si_mixed_terms(B1),
    si_reads_note(B1),
    exclude([X]>>( X = helper(_, _) ; X = tail(_) ; X = hsub(_) ), Os, Os0),
    si_stmts(B1, ctx(Env, OV, [helper(H, Fail), tail(true), hsub(Sub)|Os0]), Ir0),
    exclude(==(skip), Ir0, Ir).

si_rename(id(X), H, Ls, Sub, Y) :- !,
    (   memberchk(X, Ls) -> atomic_list_concat([H, '_', X], X1), Y = id(X1)
    ;   memberchk(X-A, Sub) -> Y = A
    ;   Y = id(X)
    ).
si_rename(decl(T, X, I), H, Ls, Sub, decl(T, X1, I1)) :- !,
    atomic_list_concat([H, '_', X], X1), si_rename(I, H, Ls, Sub, I1).
si_rename(X, _, _, _, X) :- \+ compound(X), !.
si_rename(X, H, Ls, Sub, Y) :- is_list(X), !, maplist([A, B]>>si_rename(A, H, Ls, Sub, B), X, Y).
si_rename(X, H, Ls, Sub, Y) :-
    X =.. [F|As], maplist([A, B]>>si_rename(A, H, Ls, Sub, B), As, Bs), Y =.. [F|Bs].

%% a helper's return: a raise; FALSE, the failure; TRUE at its end,
%% nothing; a unification at its end, its test
si_hreturn(call(id(F), Args), Ctx, _, Throw) :- si_throw(F, Args, Ctx, Throw), !.
si_hreturn(call(id(F), []), _, _, throw(Formal)) :- swipl_api(raise_call(F, 0), Formal), !.
si_hreturn(E, Ctx, Fail, Ir) :- si_truth_const(E, B), !,
    (   B =:= 0 -> Ir = Fail
    ;   si_tail(Ctx) -> Ir = skip
    ;   throw(si_open(return_inside, [return]))
    ).
si_hreturn(call(id(F), Args), Ctx, Fail, if(unary(not, U), Fail, [])) :-
    length(Args, N), swipl_api(value(F, N), P), !,
    (   si_tail(Ctx) -> true ; throw(si_open(return_inside, [F])) ),
    si_fill(P, Args, Ctx, U).
si_hreturn(E, Ctx, _, _) :- si_missing(return(E), Ctx).

si_truth_const(num(N), N) :- integer(N), !.
si_truth_const(id(X), N) :- swipl_api(const(X), int(N)), !.
si_truth_const(id(X), 1) :- swipl_api(end(X), succeed), !.
si_truth_const(id(X), 0) :- swipl_api(end(X), fail), !.
si_truth_const(id(V), N) :- si_const(V, N).

%% ---- conditions and values, with the facts ----------------------------------

si_fcond(bin(Op, A, B), Ctx, _, bool(R)) :-
    memberchk(Op-G, ['=='-(=:=), '!='-(=\=), '<'-(<), '>'-(>), '<='-(=<), '>='-(>=)]),
    si_const_expr(A, Ctx, VA), si_const_expr(B, Ctx, VB), !,
    ( call(G, VA, VB) -> R = true ; R = false ).
%% (2.58.0) a table's lookup whose value the condition keeps, `(w =
%% lookupHTable(T, K))': the value set where the key is there
si_fcond(assign('=', id(V), E), Ctx, _, table_has(Tb, IK)) :-
    si_uncast(E, call(id(F), [id(T), K])), swipl_api(htable(F, has), _), si_state(T, Ctx, Tb, KT, VT), !,
    si_expr(K, Ctx, K0), si_as(KT, K0, IK),
    (   si_type(var(V), term) -> ( VT == int -> GV = t_int(table_get(Tb, IK)) ; GV = t_atom(table_get(Tb, IK)) )
    ;   GV = table_get(Tb, IK)
    ),
    (   si_type(var(V), term) -> D = t_int(int(0)) ; VT == int -> D = int(0) ; D = string("") ),
    si_const_drop(V),
    si_pre_add(assign(V, D)),
    si_pre_add(if(table_has(Tb, IK), [assign(V, GV)], [])),
    si_env_add(V, VT).
si_fcond(assign('=', L, call(id(F), Args)), Ctx, G, IC) :- \+ si_api_name(F), !,
    (   L = id(V), \+ si_local(V), \+ si_ovar(V, Ctx) -> true ; throw(si_open(cond_assign, [F])) ),
    si_fcond(call(id(F), Args), Ctx, G, IC).
si_fcond(call(id(F), Args), _, _, V) :- length(Args, N), swipl_api(test_value(F, N), V), !.
si_fcond(call(id(F), [id(T), K]), Ctx, _, table_has(Tb, IK)) :-
    swipl_api(htable(F, has), _), si_state(T, Ctx, Tb, KT, _), !,
    si_expr(K, Ctx, K0), si_as(KT, K0, IK).
si_fcond(call(id(F), [id(T)|_]), Ctx, _, bool(false)) :-
    swipl_api(htable(F, has), _), si_fact(Ctx, T, none), !.
si_fcond(call(id(F), _), Ctx, _, IC) :- \+ si_api_name(F), !,
    si_meaning(id(F), Ctx, M),
    (   M == sibling -> IC = bool(true)
    ;   M = value(V) -> si_value_truth(V, Ctx, IC)
    ;   M = gap(W) -> si_gap(F, W), ( nb_current('$si_gap_truth', false) -> IC = bool(false) ; IC = bool(true) )
    ;   M = call(Goal) -> si_call_test(F, Goal, Ctx, IC)
    ;   throw(si_open(cond_call, [F]))
    ).
si_fcond(id(V), _, _, bool(B)) :- si_const(V, N), !, ( N =\= 0 -> B = true ; B = false ).
si_fcond(id(X), _, _, bool(B)) :- swipl_api(const(X), int(N)), !, ( N =\= 0 -> B = true ; B = false ).
si_fcond(E, Ctx, _, IC) :- ( si_path(E) ; E = id(_), si_fact_name(E, Ctx) ), !,
    si_meaning(E, Ctx, M),
    (   M = value(V) -> si_value_truth(V, Ctx, IC)
    ;   M = state(_, _, _, _) -> IC = bool(true)
    ;   M == none -> IC = bool(false)
    ;   throw(si_open(cond_name, [E]))
    ).

si_const_expr(num(N), _, N) :- integer(N), !.
si_const_expr(un('-', num(N)), _, M) :- integer(N), !, M is -N.
si_const_expr(id(V), _, N) :- si_const(V, N), !.
si_const_expr(id(X), _, N) :- swipl_api(const(X), int(N)), !.
si_const_expr(E, Ctx, N) :- ( si_path(E) ; E = id(_), si_fact_name(E, Ctx) ),
    si_meaning(E, Ctx, value(int(N))).

si_value_truth(bool(B), _, bool(B)).
si_value_truth(int(N), _, bool(B)) :- ( N =\= 0 -> B = true ; B = false ).
si_value_truth(string(_), _, bool(true)).
%% (2.58.0) same(Name) in a helper put in place: the helper's own variable
%% Name where it has one (its locals renamed after it, si_inline/5), and
%% (2.59.0) where Name is a parameter of the helper, the argument its call
%% passes (2.59.0's second live run: `PL_thread_info_t->symbol' given
%% value(same(tid)), aliasThread()'s first parameter); else the
%% predicate's variable
si_same(X, ctx(_, _, Os), id(X1)) :-
    memberchk(helper(H, _), Os), downcase_atom(H, HL), atomic_list_concat([HL, '_', X], X1),
    nb_getval('$si_env', Env), memberchk(X1-_, Env), !.
si_same(X, ctx(_, _, Os), A) :-
    memberchk(hsub(Sub), Os), memberchk(X-A, Sub), !.
si_same(X, _, id(X)).

si_value_truth(same(X0), Ctx, IC) :- si_same(X0, Ctx, E), si_cond(E, Ctx, [], IC).
si_value_truth(sibling(_), _, bool(true)).

si_fexpr(cast(_, E), Ctx, G, IE) :- si_expr(E, Ctx, G, IE).
si_fexpr(str(A), _, _, string(S)) :- atom_string(A, S).
si_fexpr(id(X), _, _, V) :- swipl_api(const(X), V).
si_fexpr(E, Ctx, _, IE) :- ( si_path(E) ; E = id(_), si_fact_name(E, Ctx) ),
    ( catch(si_key(E, K), _, fail) -> si_role_add(K, read) ; true ),
    si_meaning(E, Ctx, value(V)), si_value_expr(V, Ctx, IE).

si_value_expr(bool(B), _, bool(B)).
si_value_expr(int(N), _, int(N)).
si_value_expr(string(S), _, string(S)).
si_value_expr(same(X0), Ctx, E) :- si_same(X0, Ctx, SE), si_expr(SE, Ctx, [], E).
si_value_expr(sibling(I), _, var(V)) :- atom_concat(sib, I, V).

%% the type of an expression of the IR, as far as the translation needs it
si_type(var(V), T) :- nb_getval('$si_env', Env), memberchk(V-T0, Env), !, T = T0.
si_type(var(V), term) :- sub_atom(V, 0, 3, _, sib), !.
si_type(field(var(o), F), T) :- !, si_field_type(F, T).
si_type(string(_), string) :- !.
si_type(int(_), int) :- !.
si_type(bool(_), bool) :- !.
si_type(int_value(_), int) :- !.
si_type(atom_char(_), int) :- !.
si_type(unary(len, _), int) :- !.
si_type(binary(code_at, _, _), int) :- !.
si_type(field(var(R), F), T) :- si_type(var(R), rec(Rc)), swipl_api_record(Rc, record(_, Fs)), memberchk(field(F, T, _), Fs), !.
si_type(call(F, _), T) :- nb_current('$si_srcfn_types', Ts), memberchk(F-T, Ts), !.
si_type(binary(Op, _, _), int) :- memberchk(Op, [add, sub, mul]), !.
si_type(table_get(Tb, _), T) :- nb_current('$si_gtypes', TT), memberchk(Tb-T, TT), !.
si_type(call(H, _), T) :- swipl_api_helper(H, function(_, _, T, _)), !.
si_type(atom_text(_), string) :- !.
si_type(E, term) :- compound(E), functor(E, F, _), sub_atom(F, 0, 2, _, t_), F \== t_is, !.
si_type(t_nil, term) :- !.
si_type(t_var, term) :- !.

si_field_type(F, bool) :- sub_atom(F, 0, 4, _, has_), !.
si_field_type(F, string) :- sub_atom(F, _, 5, 0, '_name'), !.
si_field_type(F, T) :-
    nb_getval('$si_ovars', OVs), memberchk(_-F-K, OVs), !,
    ( memberchk(K, [atom, term]) -> T = term ; T = int ).

%% an expression made the type a use wants
si_as(T, E, E) :- si_type(E, T), !.
si_as(string, field(var(o), O), field(var(o), N)) :-
    atom_concat(O, '_name', N), si_field_type(N, string), si_type(field(var(o), O), term), !.
si_as(string, E, atom_text(E)) :- si_type(E, term), !.
si_as(int, E, int_value(E)) :- si_type(E, term), !.
si_as(term, E, t_atom(E)) :- si_type(E, string), !.
si_as(term, E, t_int(E)) :- si_type(E, int), !.
si_as(T, E, _) :- throw(si_open(type, [T-E])).

%% (2.47.0) the test a call(Goal) fact of the key K makes: a unification
%% `A = B' is the IR's own unify; any other goal a call of the target's
%% predicate by its C function, and one whose predicate the target's
%% module does not serve opens for that fact, its key named (through
%% 2.46.0 host_missing, which named the predicate and no key to ask)
si_call_test(_, A = B, Ctx, unify(IA, IB)) :- !,
    si_goal_arg(A, Ctx, IA), si_goal_arg(B, Ctx, IB).
%% (2.58.0) a type test of the core, integer(same(symbol)): the IR's own
si_call_test(_, Goal, Ctx, t_is(Kind, IA)) :-
    compound(Goal), Goal =.. [Kind, A],
    memberchk(Kind, [var, atom, integer, float, number, atomic, string, compound, callable]), !,
    si_goal_arg(A, Ctx, IA).
si_call_test(K, Goal, Ctx, host(Fn, [T])) :-
    catch(si_target_term(Goal, Ctx, Fn, T), si_open(host_missing, _),
          throw(si_open(fact, [K, given(call(Goal))]))).

si_target_term(Goal, Ctx, Fn, t_compound(string(S), Args)) :-
    Goal =.. [N|GAs], length(GAs, A),
    si_host_fn(Ctx, N/A, Fn),
    atom_string(N, S),
    maplist([X, Y]>>si_goal_arg(X, Ctx, Y), GAs, Args).

si_host_fn(ctx(_, _, Os), PI, Fn) :-
    (   memberchk(hosts(Hs), Os), memberchk(PI-Fn, Hs) -> true ; throw(si_open(host_missing, [PI])) ).

si_goal_arg(sibling(I), _, var(V)) :- !, atom_concat(sib, I, V).
si_goal_arg(arg(I), ctx(_, _, Os), var(P)) :- !, memberchk(params(Ps), Os), nth1(I, Ps, P).
si_goal_arg(same(X0), Ctx, E) :- !, si_same(X0, Ctx, SE), si_expr(SE, Ctx, [], E0), si_as(term, E0, E).
si_goal_arg(X, _, t_int(int(X))) :- integer(X), !.
si_goal_arg(X, _, t_atom(string(S))) :- atom(X), !, atom_string(X, S).

%% (2.47.0) a branch the facts decide away: the formals swipl's C raises in
%% it and the keys of its condition with their facts, noted, so that a goal
%% that wants such a raise names the facts that keep it out
%% (swipl_ir_dropped/1: dropped(Formals, Key-Meaning pairs))
si_dropped(Stmts, C, Ctx) :-
    %% a culprit that is the predicate's own parameter is arg(I), which a
    %% goal's call gives
    (   Ctx = ctx(_, _, Os), memberchk(params(Ps), Os) -> true ; Ps = [] ),
    setup_call_cleanup(nb_setval('$si_shape_params', Ps),
                       findall(F, ( si_sub(Stmts, S), si_raise_stmt(S, F0), si_formal_text(F0, F) ), Fs0),
                       nb_setval('$si_shape_params', [])),
    sort(Fs0, Fs),
    (   Fs == [] -> true
    ;   findall(K-M, ( catch(si_key_in(C, Ctx, K), _, fail), si_fact(Ctx, K, M) ), KMs0), sort(KMs0, KMs),
        (   KMs == [] -> true
        ;   nb_getval('$si_dropped', D0), append(D0, [dropped(Fs, KMs)], D), nb_setval('$si_dropped', D)
        )
    ).

%% (2.59.0) a branch the facts decide into: the formals it raises and the
%% facts of its condition, made(Formals, Key-Meaning pairs), which a goal
%% that gets such a raise where swipl's does not names (loop.pl,
%% loop_made_unwanted/6)
si_made(Stmts, C, Ctx) :-
    (   Ctx = ctx(_, _, Os), memberchk(params(Ps), Os) -> true ; Ps = [] ),
    setup_call_cleanup(nb_setval('$si_shape_params', Ps),
                       findall(F, ( si_sub(Stmts, S), si_raise_stmt(S, F0), si_formal_text(F0, F) ), Fs0),
                       nb_setval('$si_shape_params', [])),
    sort(Fs0, Fs),
    findall(K-M, ( catch(si_key_in(C, Ctx, K), _, fail), si_fact(Ctx, K, M) ), KMs0),
    sort(KMs0, KMs),
    (   ( Fs == [] ; KMs == [] ) -> true
    ;   nb_getval('$si_dropped', D0), append(D0, [made(Fs, KMs)], D), nb_setval('$si_dropped', D)
    ).

swipl_ir_dropped(D) :- ( nb_current('$si_dropped', D0) -> D = D0 ; D = [] ).

%% a condition decided where its parts are constants
si_simplify(unary(not, A), R) :- !, si_simplify(A, A1),
    ( A1 = bool(true) -> R = bool(false) ; A1 = bool(false) -> R = bool(true) ; R = unary(not, A1) ).
si_simplify(binary(and, A, B), R) :- !, si_simplify(A, A1), si_simplify(B, B1),
    (   ( A1 == bool(false) ; B1 == bool(false) ) -> R = bool(false)
    ;   A1 == bool(true) -> R = B1
    ;   B1 == bool(true) -> R = A1
    ;   R = binary(and, A1, B1)
    ).
si_simplify(binary(or, A, B), R) :- !, si_simplify(A, A1), si_simplify(B, B1),
    (   ( A1 == bool(true) ; B1 == bool(true) ) -> R = bool(true)
    ;   A1 == bool(false) -> R = B1
    ;   B1 == bool(false) -> R = A1
    ;   R = binary(or, A1, B1)
    ).
si_simplify(X, X).

%% ---- the program: the predicate whole, as the IR's (2.35.0) --------------------
%%
%%     swipl_program(+Text, +CName, +Options, -Result)
%%
%% Reads CName from Text, translates it with the facts, and makes the
%% predicate a program of the IR: Result program(Program, Gaps), where no
%% part is left open, else open(Missing, Open), Missing the keys to ask
%% the knowledge base. Options as swipl_ir/3's, and pred(Name), the
%% predicate's name in the program (CName by default). What the program
%% holds:
%%
%%   - the option reader's definitions (option_ir/2), where spec(S) is
%%     given, and the record `o' made first;
%%   - a table for each fact state(Tb, KT, VT, Init) a call uses, with its
%%     first entries;
%%   - a host for each predicate of the target's it calls, by its C
%%     function (hosts([PI-CFunction]));
%%   - the predicate, its parameters terms, its body the translation's:
%%     the sibling's call made once, where the last part of its work
%%     stood, its new arguments fresh variables; every statement before it
%%     that reads what the call gives moved after it, in its order (an if
%%     that sets nothing split, so what it checks stays before); after an
%%     end nothing; an if a constant decides, its branch; a variable no
%%     statement reads, unset.

swipl_program(Text, CName, Options0, Result) :-
    (   memberchk(defined(D), Options0) -> COs = [defined(D)] ; COs = [] ),
    (   memberchk(unit(U), Options0) -> c_facts_function(U, CName, F) ; c_function(Text, CName, COs, F) ),
    F = function(_, Ps, _),
    si_derive_fields(F, Text, Options0, Options),
    swipl_ir(F, [text(Text)|Options], ir(Stmts0, Open), report(Gaps, Missing)),
    (   Open \== []
    ->  Result = open(Missing, Open)
    ;   si_sub(Stmts0, sibling_call), \+ ( memberchk(facts(Fs), Options), memberchk(fact(sibling, _), Fs) )
    ->  Result = open([sibling], [])
    ;   findall(P, member(param(_, P), Ps), PNs),
        si_assemble(Stmts0, PNs, Options, Stmts),
        (   memberchk(binds(check), Options), si_unbound(F, Stmts, [text(Text)|Options], Us), Us \== []
        ->  Result = open([], Us)
        ;   (   memberchk(pred(Name), Options) -> true ; Name = CName ),
            si_program(Name, PNs, Stmts, Options, Program),
            Result = program(Program, Gaps)
        )
    ).

%% ---- a field written and read back (2.58.0) ---------------------------------------
%%
%% A field of a struct the facts call `none' (the target has no such struct),
%% or since 2.59.0 a constant,
%% that swipl's C writes in a helper the predicate calls, from a parameter
%% the call passes the predicate's own variable V, and reads elsewhere, is
%% no `none': what the predicate wrote it reads back. It is value(same(V)),
%% the reasoning's, where every write of it is so and V is the same
%% (fact(K, derived(value(same(V)))) noted in the options). The live test of
%% 2.57.0: `th->alias = name' in aliasThread(..., alias), read by
%% unify_thread_id()'s `th->alias ? th->alias : th->symbol'; the model
%% said `none', and a thread made with an alias was named by its number.
si_derive_fields(Main, Text, Options0, Options) :-
    (   memberchk(facts(Fs0), Options0),
        findall(K-V, ( member(fact(K, M), Fs0), si_field_key(K, T, Fd), si_field_candidate(M),
                       si_field_source(Main, Text, Options0, T, Fd, V, WPs), si_field_overruled(M, WPs, V) ), KVs),
        KVs \== []
    ->  findall(F, ( member(F0, Fs0), ( F0 = fact(K, _), memberchk(K-V, KVs) -> F = fact(K, value(same(V))) ; F = F0 ) ), Fs),
        findall(derived(K, value(same(V))), member(K-V, KVs), Ds),
        select(facts(Fs0), Options0, Os1), append([facts(Fs)|Os1], Ds, Options)
    ;   Options = Options0
    ).

%% (2.59.0) what the facts may say of such a field that the reasoning
%% overrules: none; a constant, which a variable's write is not (2.59.0's
%% third live run: the repair gave `thread_handle->alias' bool(false));
%% the writing helper's own parameter, same(P), which names a variable of
%% the helper's alone (the fourth run gave same(name), aliasThread()'s
%% parameter, and in unify_thread_id() `name' is the local the read sets)
si_field_candidate(none) :- !.
si_field_candidate(value(C)) :- ( C = bool(_) ; C = int(_) ; C = string(_) ; C = same(_) ), !.

si_field_overruled(none, _, _) :- !.
si_field_overruled(value(same(P)), WPs, V) :- !, P \== V, memberchk(P, WPs).
si_field_overruled(value(_), _, _).

si_field_key(K, T, Fd) :-
    atom(K), atomic_list_concat([T, Fd], '->', K), \+ sub_atom(T, _, _, _, '.'), \+ sub_atom(Fd, _, _, _, '.').

%% the predicate's variable V every write of T->Fd takes, through a helper's
%% parameter, with a read of it somewhere
si_field_source(function(N, MPs, MB), Text, Os, T, Fd, V, WPs) :-
    Ctx = ctx([], [], [text(Text)|Os]),
    findall(H, ( si_sub(MB, call(id(H), _)), \+ si_api_name(H) ), Hs0), sort(Hs0, Hs),
    findall(H-Fn, ( member(H, Hs), si_function_of(H, Ctx, Fn) ), HFs),
    findall(w(H, Ps, R), ( member(H-function(_, Ps, B), HFs),
                           si_sub(B, expr(assign('=', arrow(id(X), Fd), R))), si_decl_type(B, Ps, X, T) ), Ws),
    Ws \== [],
    \+ ( si_sub(MB, expr(assign('=', arrow(id(X), Fd), _))), si_decl_type(MB, MPs, X, T) ),
    findall(V0, ( member(w(H, Ps, R), Ws), R = id(P), nth1(I, Ps, param(_, P)),
                  si_sub(MB, call(id(H), As)), nth1(I, As, id(V0)), si_sub(MB, decl(_, V0, _)) ), Vs0),
    length(Ws, NW), length(Vs0, NV), NV >= NW,
    sort(Vs0, [V]),
    findall(P, member(w(_, _, id(P)), Ws), WPs0), sort(WPs0, WPs),
    findall(Fn, member(_-Fn, HFs), Fns),
    once(( member(function(_, Ps3, B3), [function(N, MPs, MB)|Fns]), si_read_field(B3, Ps3, T, Fd) )).

%% X is declared, or a parameter, of the struct type T
si_decl_type(B, Ps, X, T) :-
    (   si_sub(B, decl(CT, X, _)) ; member(param(CT, X), Ps) ), !,
    si_type_base(CT, T).

%% a read of T->Fd: an occurrence of the field that no assignment writes
si_read_field(B, Ps, T, Fd) :-
    findall(Y, si_sub(B, arrow(id(Y), Fd)), Ys),
    findall(Y, si_sub(B, assign(_, arrow(id(Y), Fd), _)), Ws),
    length(Ys, NY), length(Ws, NW), NY > NW,
    member(Y, Ys), si_decl_type(B, Ps, Y, T), !.

%% ---- what swipl's start-up puts in a table (2.58.0) ------------------------------
%%
%% A table the facts make a state starts with the entries swipl's start-up
%% puts in it before any goal. The live test of 2.57.0 gave threadTable no
%% entry, and `thread_create(true, _, [alias(main)])' made a thread where
%% swipl raises permission_error(create, thread, main): the alias `main' is
%% the main thread's from PL_initialise() on. The reasoning reads the
%% start-up (swipl_api(startup(F), File)): a call there of a function the
%% sources define that puts its I-th parameter in the table as the key, the
%% atom ATOM_Key in that place, is an entry the table starts with. The
%% table's key gets the role startup(Entries), which only a state whose
%% Init holds each key fits; the value is the knowledge base's, what the
%% entry is in the target.

%% swipl_startup_texts(-Texts): the start-up's C, each File the API names
swipl_startup_texts(Texts) :-
    findall(T, ( swipl_api(startup(_), Rel),
                 catch(absolute_file_name(library(reasoning/Rel), F, [access(read)]), _, fail),
                 read_file_to_codes(F, Cs), atom_codes(T, Cs) ), Ts0),
    sort(Ts0, Texts).

%% swipl_startup_entries(+Texts, +Defined, -Entries): Table-e(Key, Fn, Line),
%% Line the start-up's call as swipl writes it
swipl_startup_entries(Texts, Ds, Entries) :-
    findall(T-e(Key, Fn, Line),
            ( swipl_api(startup(Fn), _), member(ST, Texts),
              catch(c_function(ST, Fn, [defined(Ds)], function(_, _, SB)), _, fail),
              si_sub(SB, call(id(W), As)), \+ si_api_name(W),
              member(WT, Texts), catch(c_function(WT, W, [defined(Ds)], function(_, WPs, WB)), _, fail),
              si_sub(WB, call(id(Put), [id(T), K, _])), swipl_api(htable(Put, put), _),
              si_uncast(K, id(P)), nth1(I, WPs, param(_, P)),
              nth1(I, As, id(A)), atom_concat('ATOM_', Key, A),
              si_startup_line(ST, W, A, Line) ),
            Es0),
    sort(Es0, Entries).

%% (2.66.0) swipl_startup_values(+Texts, +Defined, -Values): Table-v(Key, V),
%% the value an entry starts with where the start-up's call passes a call
%% of swipl's API whose answer at the start-up the API facts give
%% (swipl_api(startup_value(F), V))
swipl_startup_values(Texts, Ds, Values) :-
    findall(T-v(Key, V),
            ( swipl_api(startup(Fn), _), member(ST, Texts),
              catch(c_function(ST, Fn, [defined(Ds)], function(_, _, SB)), _, fail),
              si_sub(SB, call(id(W), As)), \+ si_api_name(W),
              member(WT, Texts), catch(c_function(WT, W, [defined(Ds)], function(_, WPs, WB)), _, fail),
              si_sub(WB, call(id(Put), [id(T), K, _])), swipl_api(htable(Put, put), _),
              si_uncast(K, id(P)), nth1(I, WPs, param(_, P)),
              nth1(I, As, id(A)), atom_concat('ATOM_', Key, A),
              member(call(id(F), _), As), swipl_api(startup_value(F), V) ),
            Vs0),
    sort(Vs0, Values).

si_uncast(cast(_, E), X) :- !, si_uncast(E, X).
si_uncast(E, E).

%% (2.69.1) a value that is a table swipl's C makes (newHTable())
si_table_made(V) :- si_uncast(V, call(id(F), _)), swipl_api(htable(F, new), _).

si_startup_line(Text, W, A, Line) :-
    atomic_list_concat(Ls, '\n', Text),
    member(L, Ls), sub_atom(L, _, _, _, W), sub_atom(L, _, _, _, A), !,
    split_string(L, "", " \t", [S]), atom_string(Line, S).

%% the start-up role of each table the translation met
si_startup_roles(Options) :-
    (   memberchk(startup(Es), Options)
    ->  nb_getval('$si_roles', Ps),
        findall(T, ( member(T-_, Es), memberchk(T-_, Ps) ), Ts0), sort(Ts0, Ts),
        forall(member(T, Ts), ( findall(E, member(T-E, Es), TEs), si_role_add(T, startup(TEs)) )),
        %% (2.66.0) the value an entry starts with, where the API knows it
        (   memberchk(startup_values(Vs), Options)
        ->  forall(( member(T-v(K, V), Vs), memberchk(T, Ts) ), si_role_add(T, startup_value(K, V)))
        ;   true
        )
    ;   true
    ).

%% ---- goto taken out (2.58.0) -----------------------------------------------------
%%
%% swipl's C jumps: get_thread() goes to `no_thread' from three places and
%% back to `from_symbol' from one. Through 2.57.1 a helper whose C held a
%% goto was no helper (the role no_inline), and the live test's get_thread
%% was a gap: inherit_from(nosuch) made a thread where swipl raises
%% existence_error(thread, nosuch). Two rewrites take a goto out, each
%% keeping what the C does:
%%   - a label whose statements up to the end of its block never fall
%%     through (each way ends in a return): each goto to it is a copy of
%%     those statements, and the label goes. The copy names no local of a
%%     block (only the parameters and the function's own first locals),
%%     so it means the same wherever a goto stood;
%%   - a label every goto to which stands in the statements after it, at
%%     their end (nothing of them runs after the goto): those statements
%%     are a loop that runs again while a flag of its own is set, each
%%     goto setting the flag.
%% Statements after a goto up to the next label never run, and go first.
%% A function that holds a goto after the rewrites is still no helper.

si_ungoto(B0, B) :-
    (   si_sub(B0, goto(_))
    ->  si_dead_after_goto(B0, B1),
        findall(L, si_sub(B1, label(L)), Ls0), list_to_set(Ls0, Ls),
        foldl(si_ungoto_fwd, Ls, B1, B2),
        findall(L, si_sub(B2, label(L)), Ms0), list_to_set(Ms0, Ms),
        foldl(si_ungoto_back, Ms, B2, B)
    ;   B = B0
    ).

%% the statements after a goto, up to the next label, dropped
si_dead_after_goto(X, Y) :- is_list(X), !, si_dead_list(X, Y).
si_dead_after_goto(X, Y) :- compound(X), !, X =.. [F|As], maplist(si_dead_after_goto, As, Bs), Y =.. [F|Bs].
si_dead_after_goto(X, X).

si_dead_list([], []).
si_dead_list([goto(L)|Ss], [goto(L)|Out]) :- !,
    si_skip_to_label(Ss, Rest), si_dead_list(Rest, Out).
si_dead_list([S|Ss], [T|Out]) :- si_dead_after_goto(S, T), si_dead_list(Ss, Out).

si_skip_to_label([], []).
si_skip_to_label([label(L)|Ss], [label(L)|Ss]) :- !.
si_skip_to_label([_|Ss], Rest) :- si_skip_to_label(Ss, Rest).

%% a forward label: its tail copied at each goto
si_ungoto_fwd(L, B0, B) :-
    (   si_label_tail(B0, L, T),
        \+ si_sub(T, label(_)), \+ si_sub(T, goto(L)),
        si_never_falls(T),
        findall(V, ( member(S, B0), S = decl(_, V, _) ), Top),
        \+ ( si_sub(T, id(V)), si_sub(B0, decl(_, V, _)), \+ memberchk(V, Top), \+ si_sub(T, decl(_, V, _)) )
    ->  si_goto_copy(B0, L, T, B)
    ;   B = B0
    ).

si_label_tail(X, L, T) :- is_list(X), append(_, [label(L)|T], X), !.
si_label_tail(X, L, T) :- is_list(X), !, member(S, X), si_label_tail(S, L, T), !.
si_label_tail(X, L, T) :- compound(X), X =.. [_|As], member(A, As), si_label_tail(A, L, T), !.

%% each way through the statements ends in a return
si_never_falls(Ss) :- last(Ss, S), si_never_falls_stmt(S).
si_never_falls_stmt(return(_)).
si_never_falls_stmt(if(_, A, B)) :- A \== [], B \== [], si_never_falls(A), si_never_falls(B).

si_goto_copy(X, L, T, Y) :- is_list(X), !, si_goto_copy_list(X, L, T, Y).
si_goto_copy(X, L, T, Y) :- compound(X), !, X =.. [F|As], maplist([A, B]>>si_goto_copy(A, L, T, B), As, Bs), Y =.. [F|Bs].
si_goto_copy(X, _, _, X).

si_goto_copy_list([], _, _, []).
si_goto_copy_list([goto(L)|Ss], L, T, Out) :- !, append(T, Rest, Out), si_goto_copy_list(Ss, L, T, Rest).
si_goto_copy_list([label(L)|Ss], L, T, Out) :- !, si_goto_copy_list(Ss, L, T, Out).
si_goto_copy_list([S|Ss], L, T, [S1|Out]) :- si_goto_copy(S, L, T, S1), si_goto_copy_list(Ss, L, T, Out).

%% a backward label: the statements after it a loop while its flag is set
si_ungoto_back(L, B0, B) :-
    findall(x, si_sub(B0, goto(L)), Gs), length(Gs, NG),
    (   si_back_rewrite(B0, L, NG, B1) -> B = B1 ; B = B0 ).

si_back_rewrite(X, L, NG, Y) :- is_list(X), append(Pre, [label(L)|R], X), !,
    findall(x, si_sub(R, goto(L)), Gs), length(Gs, NG),
    findall(x, ( si_tail_stmt(R, S), S == goto(L) ), Ts), length(Ts, NG),
    atom_concat(again_, L, Flag),
    si_goto_set(R, L, Flag, R1),
    append(Pre, [decl(int, Flag, num(1)), while(id(Flag), [expr(assign(=, id(Flag), num(0)))|R1])], Y).
si_back_rewrite(X, L, NG, Y) :- is_list(X), !,
    append(Bf, [S|Af], X), si_sub(S, label(L)), !,
    si_back_rewrite(S, L, NG, S1), append(Bf, [S1|Af], Y).
si_back_rewrite(X, L, NG, Y) :- compound(X),
    X =.. [F|As], append(Bf, [A|Af], As), si_sub(A, label(L)), !,
    si_back_rewrite(A, L, NG, A1), append(Bf, [A1|Af], Bs), Y =.. [F|Bs].

%% a statement at the end of the statements: nothing of them runs after it
si_tail_stmt(Ss, S) :- last(Ss, S0), ( S = S0 ; S0 = if(_, A, B), ( si_tail_stmt(A, S) ; si_tail_stmt(B, S) ) ).

si_goto_set(goto(L), L, Flag, expr(assign(=, id(Flag), num(1)))) :- !.
si_goto_set(X, L, Flag, Y) :- is_list(X), !, maplist([A, B]>>si_goto_set(A, L, Flag, B), X, Y).
si_goto_set(X, L, Flag, Y) :- compound(X), !, X =.. [F|As], maplist([A, B]>>si_goto_set(A, L, Flag, B), As, Bs), Y =.. [F|Bs].
si_goto_set(X, _, _, X).

%% (2.58.0) a local set from a variable of another kind (get_thread()'s
%% `symbol = w', an atom set from a word): a term, which holds either
%% the variables a body reads: an occurrence that is no getter's output
%% (&V) and no assignment's left side, kept for the translation
si_reads_note(B) :-
    findall(V, si_sub(B, id(V)), Vs0), msort(Vs0, Vs1), clumped_pairs(Vs1, Ps),
    findall(V, ( member(V-N, Ps), findall(x, si_sub(B, un('&', id(V))), As), findall(x, si_sub(B, assign(_, id(V), _)), Ls),
                 length(As, NA), length(Ls, NL), N > NA + NL ), Rs),
    ( nb_current('$si_read', R0) -> true ; R0 = [] ),
    append(R0, Rs, R1), sort(R1, R), nb_setval('$si_read', R).

clumped_pairs([], []).
clumped_pairs([X|Xs], [X-N|Ps]) :- clumped_run(Xs, X, 1, N, Rest), clumped_pairs(Rest, Ps).
clumped_run([Y|Ys], X, N0, N, Rest) :- Y == X, !, N1 is N0 + 1, clumped_run(Ys, X, N1, N, Rest).
clumped_run(Ys, _, N, N, Ys).

si_read_var(V) :- nb_current('$si_read', R), memberchk(V, R).

%% a value set into a local: as a term where the local is one
si_set_as(V, E0, E) :-
    (   si_type(var(V), TV), TV == term -> si_as(term, E0, E)
    ;   si_type(var(V), TV), memberchk(TV, [int, string]), si_type(E0, term) -> si_as(TV, E0, E)
    ;   E = E0
    ).

si_mixed_terms(B) :-
    findall(V, ( si_sub(B, decl(CT, V, _)), swipl_api(type(CT), T1), memberchk(T1, [string, int]),
                 si_sub(B, expr(assign('=', id(V), id(W)))), si_sub(B, decl(CT2, W, _)),
                 swipl_api(type(CT2), T2), memberchk(T2, [string, int]), T1 \== T2 ), Vs0),
    sort(Vs0, Vs),
    forall(member(V, Vs), si_env_add(V, term)).

%% ---- a gap in a condition (2.59.0) -------------------------------------------------
%%
%% A gap is what the target cannot do, and the predicate goes on as if it
%% held. In a condition that reading can be the failure: 2.58.0's live
%% run called THREAD_STATUS_INVALID() a gap, so a thread's status read as
%% invalid, and inherit_from(1) raised existence_error where swipl takes
%% it. Where a gap decides a condition, and the branch it takes certainly
%% raises or fails while the reading of the gap as false does not make a
%% branch that certainly raises or fails, the gap reads false: the
%% predicate goes on. Each branch is asked by a trial translation, its
%% state put back after (si_trial/1); a branch with an open part is no
%% certain failure.
si_gap_reading(C, Ctx, Th, El, Pre0, IC1, IC2) :-
    si_cond_gap(C, Ctx),
    si_taken(IC1, Th, El, Br1),
    si_trial(si_branch_stops(Br1, Ctx)),
    si_trial(( si_gap_false(si_cond(C, Ctx, ICt0)), si_simplify(ICt0, ICt) )),
    ICt \== IC1,
    (   si_taken(ICt, Th, El, Br2) -> \+ si_trial(si_branch_stops(Br2, Ctx)) ; true ),
    nb_setval('$si_pre', Pre0),
    si_gap_false(si_cond(C, Ctx, IC20)),
    si_simplify(IC20, IC2).

%% a call in the condition whose fact is a gap
si_cond_gap(C, Ctx) :-
    si_sub(C, call(id(F), _)), \+ si_api_name(F),
    catch(si_meaning(id(F), Ctx, M), _, fail), M = gap(_), !.

si_taken(bool(true), Th, _, Th).
si_taken(bool(false), _, El, El).

%% the goal under the gaps read false
si_gap_false(G) :-
    nb_setval('$si_gap_truth', false),
    (   catch(G, E, ( nb_setval('$si_gap_truth', true), throw(E) ))
    ->  nb_setval('$si_gap_truth', true)
    ;   nb_setval('$si_gap_truth', true), fail
    ).

%% a goal of the translation whose effects on its state are put back
si_trial(G) :-
    findall(K-V, ( member(K, ['$si_open', '$si_n', '$si_gaps', '$si_const', '$si_roles', '$si_goto', '$si_dropped', '$si_dropped_all',
                              '$si_env', '$si_pre', '$si_boxes', '$si_gtypes', '$si_ovars', '$si_read', '$si_fresh',
                              '$si_rw', '$si_shape_params', '$si_srcfn_types', '$si_gap_truth']),
                   nb_current(K, V) ), Saved),
    (   catch(G, _, fail) -> R = true ; R = false ),
    forall(member(K-V, Saved), nb_setval(K, V)),
    R == true.

%% the statements, translated, certainly raise or fail
si_branch_stops(Br, Ctx) :-
    Br \== [],
    si_stmts(Br, Ctx, Ir0), exclude(==(skip), Ir0, Ir),
    \+ si_sub(Ir, open(_)),
    si_ir_stops(Ir).

si_ir_stops(Irs) :-
    last(Irs, S),
    (   S = throw(_) -> true
    ;   S = throw(_, _) -> true
    ;   S == fail -> true
    ;   S = if(_, A, B), A \== [], B \== [], si_ir_stops(A), si_ir_stops(B)
    ).

%% ---- the arguments swipl's C binds (2.39.0) -------------------------------------
%%
%% With binds(check), a program whose facts leave unbound a term argument
%% that swipl's C binds is no program: open(N, unbound, [P|Via]), Via the
%% helpers of the sources the C binds it through, each such helper and the
%% key `sibling' noted with the role binds(P). Facts that do not agree with
%% each other end so: in the live run of 2.38.0 the model said that
%% unify_thread_id() is the sibling's work while its `sibling' head gave
%% the thread a fresh variable, and nothing bound Id.
si_unbound(F, Stmts, Os, Us) :-
    Ctx = ctx([], [], Os),
    findall(P-Via, ( si_c_binds(F, Ctx, P, Via), \+ si_prog_binds(Stmts, P) ), PVs),
    findall(open(0, unbound, [P|Via]), member(P-Via, PVs), Us),
    forall(( member(P-Via, PVs), ( member(K, Via) ; K = sibling ) ), si_role_add(K, binds(P))).

%% a term parameter P that swipl's C binds: by a unification of the API's
%% (PL_unify and its kin), Via []; or as an argument of a helper of the
%% sources whose parameter in that place is bound so, Via its name first,
%% three deep at most
si_c_binds(function(_, Params, Body), Ctx, P, Via) :-
    member(param(CT, P), Params), swipl_api(type(CT), term),
    once(si_binds_in(Body, P, Ctx, 3, Via)).

si_binds_in(Body, P, _, _, []) :-
    si_sub(Body, call(id(F), Args)), swipl_api(value(F, _), unify(_, _)), memberchk(id(P), Args), !.
si_binds_in(Body, P, Ctx, D, [H|Via]) :-
    D > 0, si_sub(Body, call(id(H), Args)), \+ si_api_name(H),
    nth1(I, Args, id(P)),
    si_function_of(H, Ctx, function(_, HPs, HB)),
    nth1(I, HPs, param(_, Q)), D1 is D - 1,
    si_binds_in(HB, Q, Ctx, D1, Via).

%% the program binds P: a unification of it, or a call of the target's
%% that is handed it (the sibling's among them)
si_prog_binds(Stmts, P) :-
    (   si_sub(Stmts, unify(A, B)), ( A == var(P) ; B == var(P) )
    ;   si_sub(Stmts, host(_, As)), si_sub(As, var(P))
    ), !.

si_program(Name, PNs, Stmts, Options, program(Name, Defs)) :-
    (   memberchk(spec(Spec), Options)
    ->  option_ir(Spec, program(_, ODefs)), Body = [assign(o, new_record(opts))|Stmts]
    ;   ODefs = [], Body = Stmts
    ),
    memberchk(facts(Fs), Options),
    findall(table(Tb, KT, VT, Init),
            ( member(fact(_, state(Tb, KT, VT, Init0)), Fs),
              findall(K-V, ( member(K0-V0, Init0), si_literal(KT, K0, K), si_literal(VT, V0, V) ), Init),
              ( si_sub(Stmts, table_put(Tb, _, _)) ; si_sub(Stmts, table_has(Tb, _))
              ; si_sub(Stmts, table_get(Tb, _)) ; si_sub(Stmts, table_remove(Tb, _)) ) ),
            Tables0),
    sort(Tables0, Tables),
    findall(Fn, si_sub(Stmts, host(Fn, _)), Fns0), sort(Fns0, Fns),
    findall(host(Fn, [term], pred), member(Fn, Fns), Hosts),
    findall(param(P, term), member(P, PNs), Params),
    append([ODefs, Tables, Hosts, [function(Name, Params, pred, Body)]], Defs).

%% a literal of a fact, as the IR holds one: text a string
%% (2.47.0) a literal written as the meanings write a value: int(N),
%% string("S"), bool(B)
si_literal(T, W, X) :- compound(W), W =.. [T, V], memberchk(T, [int, string, bool]), !, si_literal(T, V, X).
si_literal(string, X, S) :- !, ( is_list(X) -> string_codes(S, X) ; atom(X) -> atom_string(X, S) ; S = X ).
si_literal(_, X, X).

si_assemble(Stmts0, PNs, Options, Stmts) :-
    si_sibling(Stmts0, PNs, Options, Stmts1),
    si_tidy(Stmts1, Stmts2),
    si_unused(Stmts2, Stmts).

%% the sibling's call where the last part of its work stood, at the top
si_sibling(Stmts0, PNs, Options, Stmts) :-
    (   si_sub(Stmts0, sibling_call)
    ->  (   memberchk(facts(Fs), Options), memberchk(fact(sibling, Head), Fs) -> true
        ;   throw(error(missing_fact(sibling), swipl_program/4))
        ),
        (   nth1(I, Stmts0, sibling_call), \+ ( nth1(J, Stmts0, sibling_call), J > I ) -> true
        ;   throw(error(sibling_inside_condition, swipl_program/4))
        ),
        si_sibling_call(Head, PNs, Options, Stmts0, Call),
        length(Pre0, I), append(Pre0, After0, Stmts0), append(Pre1, [sibling_call], Pre0),
        si_drop_marks(Pre1, Pre), si_drop_marks(After0, After),
        si_reorder(Pre, Call, Stmts0, Stay, Moved),
        append([Stay, Call, Moved, After], Stmts)
    ;   Stmts = Stmts0
    ).

si_sibling_call(Head, PNs, Options, Stmts0, Call) :-
    Head =.. [N|HAs], length(HAs, A),
    (   memberchk(hosts(Hs), Options), memberchk(N/A-Fn, Hs) -> true
    ;   throw(error(missing_host(N/A), swipl_program/4))
    ),
    atom_string(N, S),
    findall(J-X-New, ( nth1(J, HAs, HA0), si_head_bound(HA0, PNs, Stmts0, HA), si_head_arg(HA, J, PNs, X, New) ), JXs),
    findall(assign(V, t_var), member(_-_-new(V), JXs), News),
    findall(X, member(_-X-_, JXs), Args),
    %% where the head passes the predicate's own argument, sibling(J) after
    %% the call is that argument (2.38.0)
    findall(assign(V, var(P)), ( member(J-var(P)-old, JXs), atom_concat(sib, J, V) ), Olds),
    append([News, [if(unary(not, host(Fn, [t_compound(string(S), Args)])), [fail], [])], Olds], Call).

%% (2.61.0) the head passes the predicate's argument where the program binds
%% that argument itself (a unification swipl's C makes, unify_thread_id()
%% put in place): two binders that need not agree, the thread's number and
%% its alias, and 2.60.0's live run raised uninstantiation_error for every
%% alias. The head's place is a fresh variable then, `new', and what the
%% program binds is the argument
si_head_bound(arg(I), PNs, Stmts, new) :- nth1(I, PNs, P), si_sub(Stmts, unify(var(P), _)), !.
si_head_bound(HA, _, _, HA).

si_head_arg(arg(I), _, PNs, var(P), old) :- !, nth1(I, PNs, P).
si_head_arg(new, J, _, var(V), new(V)) :- !, atom_concat(sib, J, V).

si_drop_marks([], []).
si_drop_marks([S|Ss], Out) :-
    (   S == sibling_call -> Out = Out1
    ;   S = if(C, T, E) -> si_drop_marks(T, T1), si_drop_marks(E, E1), Out = [if(C, T1, E1)|Out1]
    ;   Out = [S|Out1]
    ),
    si_drop_marks(Ss, Out1).

%% the statements before the call that read what it gives, or what a
%% statement moved sets, moved after it. An if whose condition reads none
%% of that, and whose variables are read inside it alone, is split: what
%% it checks stays before the call, what reads the call's output goes
%% after it
si_reorder(Pre, Call, All, Stay, Moved) :-
    findall(V, ( member(assign(V, E), Call), ( E == t_var ; E = var(_) ) ), Gives),
    si_reorder_(Pre, All, Gives, Stay, Moved).

si_reorder_([], _, _, [], []).
si_reorder_([S|Ss], All, D, Stay, Moved) :-
    si_reads(S, Rs),
    (   \+ ( member(V, Rs), memberchk(V, D) )
    ->  Stay = [S|Stay1], Moved = Moved1, D1 = D
    ;   si_splittable(S, All, D), S = if(C, T, E), si_split(T, D, T1, T2), si_split(E, D, E1, E2)
    ->  ( T1 == [], E1 == [] -> Stay = Stay1 ; Stay = [if(C, T1, E1)|Stay1] ),
        Moved = [if(C, T2, E2)|Moved1], D1 = D
    ;   findall(V, si_sub(S, assign(V, _)), Sets),
        append(D, Sets, D1), Stay = Stay1, Moved = [S|Moved1]
    ),
    si_reorder_(Ss, All, D1, Stay1, Moved1).

si_splittable(S, All, D) :-
    S = if(C, _, _),
    si_reads(C, CRs), \+ ( member(V, CRs), memberchk(V, D) ),
    forall(si_sub(S, assign(V, _)),
           (   aggregate_all(count, si_sub(All, var(V)), NA),
               aggregate_all(count, si_sub(S, var(V)), NS),
               NA =:= NS
           )).

%% (2.66.0) a part moved after the call that reads a variable an
%% assignment left before it sets: the two are blocks apart, and the
%% variable was the IR's undefined there (run K: get_thread()'s `symbol'
%% and its loop's flag, set in the check before the sibling's call and
%% read by the loop after it, once the facts kept the loop). The
%% assignments it needs, and those they read, are copied at the moved
%% part's start, in their order: each sets a variable once in the part
%% left before, from an expression that calls nothing of the target
si_split(Ss, D, A, B) :-
    si_split_raw(Ss, D, A, B0),
    si_split_needs(A, B0, Copies),
    append(Copies, B0, B).

si_split_raw([], _, [], []).
si_split_raw([S|Ss], D, A, B) :-
    si_reads(S, Rs),
    (   \+ ( member(V, Rs), memberchk(V, D) ) -> A = [S|A1], B = B1
    ;   S = if(C, T, E), si_reads(C, CRs), \+ ( member(V, CRs), memberchk(V, D) ),
        si_split(T, D, T1, T2), si_split(E, D, E1, E2)
    ->  ( T1 == [], E1 == [] -> A = A1 ; A = [if(C, T1, E1)|A1] ),
        B = [if(C, T2, E2)|B1]
    ;   A = A1, B = [S|B1]
    ),
    si_split_raw(Ss, D, A1, B1).

si_split_needs(_, [], []) :- !.
si_split_needs(A, B, Copies) :-
    si_reads(B, Rs0),
    si_needs_close(A, Rs0, Needed),
    findall(assign(V, E), ( member(assign(V, E), A), memberchk(V, Needed),
                           aggregate_all(count, member(assign(V, _), A), 1),
                           \+ si_sub(E, host(_, _)) ), Copies).

%% the variables B reads and those the assignments of A that set them read
si_needs_close(A, Vs0, Vs) :-
    findall(R, ( member(assign(V, E), A), memberchk(V, Vs0), si_sub(E, var(R)), \+ memberchk(R, Vs0) ), New0),
    sort(New0, New),
    (   New == [] -> Vs = Vs0 ; append(Vs0, New, Vs1), si_needs_close(A, Vs1, Vs) ).

si_reads(S, Rs) :- findall(V, si_sub(S, var(V)), Rs0), sort(Rs0, Rs).

%% after an end nothing; an if a constant decides, its branch; an empty if
%% none
si_tidy([], []).
si_tidy([S|Ss], Out) :-
    si_tidy1(S, P),
    append(P, Rest, Out),
    (   last(P, L), si_end(L) -> Rest = [] ; si_tidy(Ss, Rest) ).

si_tidy1(if(C0, T0, E0), P) :- !,
    si_simplify(C0, C), si_tidy(T0, T), si_tidy(E0, E),
    (   C == bool(true) -> P = T
    ;   C == bool(false) -> P = E
    ;   T == [], E == [] -> P = []
    ;   P = [if(C, T, E)]
    ).
si_tidy1(while(C, B0), [while(C, B)]) :- !, si_tidy(B0, B).
si_tidy1(S, [S]).

si_end(fail).
si_end(succeed).
si_end(throw(_)).
si_end(throw(_, _)).
%% (2.42.0) an if whose two branches end ends
si_end(if(_, T, E)) :- last(T, LT), si_end(LT), last(E, LE), si_end(LE).

%% an assignment of a value with no effect to a variable no statement
%% reads, taken away, until none is left
si_unused(Stmts0, Stmts) :-
    findall(V, ( si_sub(Stmts0, X), si_read_of(X, V) ), Rs0), sort(Rs0, Rs),
    si_unset(Stmts0, Rs, Stmts1, Changed),
    (   Changed == yes -> si_unused(Stmts1, Stmts) ; Stmts = Stmts1 ).

si_read_of(var(V), V).

si_unset([], _, [], no).
si_unset([S|Ss], Rs, Out, Ch) :-
    (   S = assign(V, E), \+ memberchk(V, Rs), \+ si_effect(E)
    ->  Out = Out1, Ch0 = yes
    ;   S = if(C, T, E)
    ->  si_unset(T, Rs, T1, ChT), si_unset(E, Rs, E1, ChE),
        (   T1 == [], E1 == [], \+ si_effect(C) -> Out = Out1, Ch0 = yes
        ;   Out = [if(C, T1, E1)|Out1], ( ( ChT == yes ; ChE == yes ) -> Ch0 = yes ; Ch0 = no )
        )
    ;   Out = [S|Out1], Ch0 = no
    ),
    si_unset(Ss, Rs, Out1, Ch1),
    ( ( Ch0 == yes ; Ch1 == yes ) -> Ch = yes ; Ch = no ).

si_effect(E) :- ( si_sub(E, host(_, _)) ; si_sub(E, unify(_, _)) ; si_sub(E, call(_, _)) ; si_sub(E, new_record(_)) ), !.

%% ---- what a helper raises, read from its own definition ----------------------

swipl_raises(Text, Helper, Options, Formals) :-
    c_function(Text, Helper, Options, function(N, Ps, B)),
    findall(F, ( si_sub(B, S), si_raise_stmt(S, F0), si_formal_text(F0, F) ), Fs0),
    sort(Fs0, Formals),
    N = N, Ps = Ps.

si_sub(X, X).
si_sub(X, Y) :- is_list(X), !, member(Z, X), si_sub(Z, Y).
si_sub(X, Y) :- compound(X), X =.. [_|As], member(A, As), si_sub(A, Y).

si_raise_stmt(call(id('PL_error'), [_, _, _, id(Code)|Args]), err(Code, Args)) :-
    length(Args, N), swipl_api(err(Code, N), _).
si_raise_stmt(call(id(F), Args), raise(F, Args)) :-
    length(Args, N), swipl_api(raise(F, N), _).

%% a formal's shape, its arguments named: type_error(callable, _),
%% permission_error(create, thread, _) -- an ATOM_x its name, anything
%% else `_'
si_formal_text(err(Code, Args), F) :- swipl_api(err(Code, _), P), si_shape(P, Args, F).
si_formal_text(raise(R, Args), F) :- length(Args, N), swipl_api(raise(R, N), P), si_shape(P, Args, F).

si_shape(t_atom(string(S)), _, A) :- !, atom_string(A, S).
si_shape(t_compound(string(S), As), Args, F) :- !,
    atom_string(Name, S),
    maplist([P, X]>>si_shape_arg(P, Args, X), As, Xs),
    F =.. [Name|Xs].

si_shape_arg(t_atom(P), Args, X) :- !, si_shape_arg(P, Args, X).
si_shape_arg('$1', [A|_], X) :- !, si_arg_name(A, X).
si_shape_arg('$2', [_, A|_], X) :- !, si_arg_name(A, X).
si_shape_arg('$3', [_, _, A|_], X) :- !, si_arg_name(A, X).
si_shape_arg(_, _, '_').

si_arg_name(id(A), N) :- sub_atom(A, 0, 5, _, 'ATOM_'), !, sub_atom(A, 5, _, 0, N).
si_arg_name(str(S), S) :- !.
si_arg_name(id(V), arg(I)) :- nb_current('$si_shape_params', Ps), Ps \== [], nth1(I, Ps, V), !.
si_arg_name(_, '_').

%% ---- how much of it is the IR's -------------------------------------------------

%% measure(Translated, Conditions, Open): the statements made the IR's
%% (each a leaf: an assignment, a raise, an end, a call), the conditions
%% made the IR's (each if's), and the parts left open
swipl_ir_measure(ir(Stmts, Open), measure(NT, NC, NO)) :-
    si_count(Stmts, 0-0, NT-NC),
    length(Open, NO).

si_count([], A, A).
si_count([S|Ss], A0, A) :-
    si_count1(S, A0, A1),
    si_count(Ss, A1, A).

si_count1(open(_), A, A) :- !.
si_count1(if(_, Th, El), T0-C0, A) :- !,
    C1 is C0 + 1, si_count(Th, T0-C1, A1), si_count(El, A1, A).
si_count1(_, T0-C, T-C) :- T is T0 + 1.

%% ---- predicates that share their state, one program (2.42.0) ---------------------
%%
%% swipl_system(+Text, +Preds, +Options, -Result): the foreign predicates
%% Preds of Text, each Name/Arity-CName, made ONE program of the IR that
%% holds the state they share: the file-scope arrays they read and write
%% (c_reader:c_globals/3), each a table. Its first entries are the ones
%% swipl's setup makes: each function of Text that the setup's text
%% (Options setup(SetupText): swipl's lines that call it) calls with no
%% argument is translated and run by the IR's reference (program_call/5),
%% and the tables it leaves are the first entries.
%%
%% A predicate whose C takes a control_t is nondeterministic (swipl's
%% FRG_FIRST_CALL and FRG_REDO): its first call and its redo are two
%% predicates of the program, '$Name_first'(A1, ..., An, C) and
%% '$Name_next'(C0, A1, ..., An, C), C `det' where the call answered alone,
%% else the integer context the next try starts from (ForeignRedoInt), and
%% Name/Arity is three clauses of the target's Prolog over them, which try
%% each context on a copy of the arguments and unify the arguments with
%% it, so backtracking keeps the context. A condition whose bindings
%% swipl's C undoes with PL_rewind_foreign_frame() is a predicate of its
%% own, whose failure undoes them.
%%
%% Result: program(Program, Entries, Clauses, Gaps), Entries
%% entry(Name, Arity, Function) for each predicate the target's table
%% calls, Clauses the lines of the target's Prolog; or open(Missing, Open).
swipl_system(Text, Preds, Options, Result) :-
    nb_setval('$si_dropped_all', []),
    (   catch(swipl_system_(Text, Preds, Options, Result0), E, ( si_dropped_end, throw(E) ))
    ->  si_dropped_end, Result = Result0
    ;   si_dropped_end, fail
    ).

swipl_system_(Text, Preds, Options, Result) :-
    (   memberchk(defined(D), Options) -> COs = [defined(D)] ; COs = [] ),
    c_globals(Text, COs, Gs),
    (   memberchk(facts(_), Options) -> Os0 = Options ; Os0 = [facts([])|Options] ),
    si_srcfns(Text, COs, Preds, Ss, FTs),
    nb_setval('$si_srcfn_types', FTs),
    Os = [srcfns(Ss), globals(Gs), text(Text)|Os0],
    si_inits(Text, COs, Gs, Os, Inits),
    findall(R, ( member(P, Preds), si_pred_parts(Text, COs, P, Os, R) ), Rs0),
    findall(F, ( member(parts(Fs0, _, _, _), Rs0), si_sub(Fs0, call(F, _)), memberchk(F-_, Ss) ), Called0),
    si_src_reach(Text, COs, Os, Called0, [], SrcRs),
    append(Rs0, SrcRs, Rs),
    (   member(open(_, _), Rs)
    ->  findall(M, ( member(open(Ms, _), Rs), member(M, Ms) ), Ms0), sort(Ms0, Missing),
        findall(O, ( member(open(_, Os1), Rs), member(O, Os1) ), Open),
        Result = open(Missing, Open)
    ;   findall(F, ( member(parts(Fs, _, _, _), Rs), member(F, Fs) ), Fns0),
        findall(E, ( member(parts(_, Es, _, _), Rs), member(E, Es) ), Entries),
        findall(L, ( member(parts(_, _, Ls, _), Rs), member(L, Ls) ), Clauses),
        findall(G, ( member(parts(_, _, _, Gps), Rs), member(G, Gps) ), Gaps),
        si_api_helpers(Fns0, Hs),
        append(Hs, Fns0, Fns1),
        findall(Rc, ( si_sub(Fns1, rec(Rc)) ; si_sub(Fns1, new_record(Rc)) ), Rcs0), sort(Rcs0, Rcs),
        findall(Def, ( member(Rc, Rcs), swipl_api_record(Rc, Def) ), RDefs),
        append(RDefs, Fns1, Fns),
        findall(table(Tb, int, VT, Init),
                ( member(global(Tb, CT, array(_)), Gs), swipl_api(type(CT), VT),
                  once(( si_sub(Fns, X), si_table_op(X, Tb) )),
                  ( memberchk(Tb-Init, Inits) -> true ; Init = [] ) ),
                Tables),
        append(Tables, Fns, Defs),
        Preds = [Name0/_-_|_],
        Result = program(program(Name0, Defs), Entries, Clauses, Gaps)
    ).

%% (2.45.0) the functions of the sources beside the predicates: each
%% F-ParamTypes, and its type, none where it returns no value, else int
si_srcfns(Text, COs, Preds, Ss, FTs) :-
    c_functions(Text, COs, All, _),
    findall(CN, member(_-CN, Preds), PCs),
    findall(F-PTs, ( member(F, All), \+ memberchk(F, PCs),
                     catch(c_function(Text, F, COs, function(_, Ps, _)), _, fail),
                     findall(PT, ( member(param(CT, _), Ps), ( si_param_type(CT, PT) -> true ; PT = unknown(CT) ) ), PTs) ), Ss),
    findall(F-T, ( member(F-_, Ss), c_function(Text, F, COs, function(_, _, B)),
                   ( si_sub(B, return(_)) -> T = int ; T = none ) ), FTs).

%% the functions of the sources the program reaches, each translated in
%% the mode of a function of its type
si_src_reach(_, _, _, [], _, []) :- !.
si_src_reach(Text, COs, Os, [F|Fs], Done, Rs) :-
    (   memberchk(F, Done)
    ->  si_src_reach(Text, COs, Os, Fs, Done, Rs)
    ;   si_src_fun(Text, COs, F, Os, R),
        (   R = parts(Fns, _, _, _)
        ->  memberchk(srcfns(Ss), Os),
            findall(G, ( si_sub(Fns, call(G, _)), memberchk(G-_, Ss) ), New)
        ;   New = []
        ),
        append(Fs, New, Fs1),
        Rs = [R|Rs1],
        si_src_reach(Text, COs, Os, Fs1, [F|Done], Rs1)
    ).

si_src_fun(Text, COs, F, Os, R) :-
    c_function(Text, F, COs, function(_, Ps, Body)),
    nb_getval('$si_srcfn_types', FTs), memberchk(F-T, FTs),
    swipl_ir(function(F, Ps, Body), [mode(fn(T))|Os], ir(Stmts0, Open), report(Gaps, Missing)),
    (   Open \== [] -> R = open(Missing, Open)
    ;   findall(P, member(param(_, P), Ps), PNs),
        si_assemble(Stmts0, PNs, Os, Stmts1),
        (   last(Stmts1, L), ( L = return ; L = return(_) ) -> Stmts = Stmts1
        ;   T == none -> append(Stmts1, [return], Stmts)
        ;   append(Stmts1, [return(int(0))], Stmts)
        ),
        findall(param(P, PT), ( member(param(CT, P), Ps), si_param_type(CT, PT) ), IPs),
        R = parts([function(F, IPs, T, Stmts)], [], [], Gaps)
    ).

si_table_op(table_put(Tb, _, _), Tb).
si_table_op(table_get(Tb, _), Tb).
si_table_op(table_has(Tb, _), Tb).
si_table_op(table_remove(Tb, _), Tb).

%% the functions of the IR the API facts name, those they name in turn too
si_api_helpers(Fns, Hs) :-
    findall(H, ( si_sub(Fns, call(H, _)), swipl_api_helper(H, _) ), H0), sort(H0, H1),
    si_api_helpers_(H1, [], Names),
    findall(Def, ( member(H, Names), swipl_api_helper(H, Def) ), Hs).

si_api_helpers_([], Seen, Seen).
si_api_helpers_([H|Hs], Seen, Out) :-
    (   memberchk(H, Seen) -> si_api_helpers_(Hs, Seen, Out)
    ;   swipl_api_helper(H, Def),
        findall(G, ( si_sub(Def, call(G, _)), swipl_api_helper(G, _) ), Gs),
        append(Hs, Gs, Hs1),
        si_api_helpers_(Hs1, [H|Seen], Out)
    ).

%% the setup's calls: each `Name();' of its text
si_setup_calls(ST, Calls) :-
    c_tokens(ST, Ts),
    findall(F, append(_, [id(F), p('('), p(')'), p(';')|_], Ts), Calls0),
    sort(Calls0, Calls).

si_inits(Text, COs, Gs, Os, Inits) :-
    (   memberchk(setup(ST), Os) -> si_setup_calls(ST, Calls) ; Calls = [] ),
    findall(Tb-Pairs,
            ( member(F, Calls),
              catch(c_function(Text, F, COs, function(_, [], Body)), _, fail),
              si_init_run(Body, Gs, Os, TPs),
              member(Tb-Pairs, TPs) ),
            Inits).

%% a setup function run by the reference: the tables it writes, as it
%% leaves them
si_init_run(Body, Gs, Os, TPs) :-
    swipl_ir(function(setup, [], Body), Os, ir(Stmts0, []), _),
    exclude(==(skip), Stmts0, Stmts1), si_tidy(Stmts1, Stmts),
    findall(Tb, ( si_sub(Stmts, X), si_table_op(X, Tb) ), Tbs0), sort(Tbs0, Tbs),
    Tbs \== [],
    findall(table(Tb, int, VT), ( member(Tb, Tbs), memberchk(global(Tb, CT, array(_)), Gs), swipl_api(type(CT), VT) ), Ts),
    append(Ts, [function(setup, [], none, Stmts)], Defs),
    program_check(program(setup, Defs), []),
    program_call(program(setup, Defs), setup, [], [tables_out(TPs0)], Out),
    Out \= raised(_), Out \== limit,
    findall(Tb-Ps, ( member(Tb, Tbs), memberchk(Tb-Ps, TPs0) ), TPs).

%% a predicate's functions, its rows and its Prolog
si_pred_parts(Text, COs, Name/Arity-CName, Os, R) :-
    c_function(Text, CName, COs, function(_, Ps0, Body0)),
    si_param_names(Ps0, Body0, Ps, Body),
    (   memberchk(param(control_t, H), Ps)
    ->  si_frg_split(Body, H, FirstB, NextB),
        exclude(=(param(control_t, _)), Ps, TPs),
        atom_concat(Name, '_first', F1), atom_concat(Name, '_next', F2),
        append(TPs, [param(term_t, redo_out)], P1),
        append([param(term_t, redo_in)|TPs], [param(term_t, redo_out)], P2),
        si_one(F1, P1, FirstB, Os, R1), si_one(F2, P2, NextB, Os, R2),
        (   R1 = open(_, _) -> R = R1
        ;   R2 = open(_, _) -> R = R2
        ;   R1 = fun(Fs1, G1), R2 = fun(Fs2, G2),
            append(Fs1, Fs2, Fs), append(G1, G2, Gps),
            A1 is Arity + 1, A2 is Arity + 2,
            atomic_list_concat(['$', Name, '_first'], N1), atomic_list_concat(['$', Name, '_next'], N2),
            swipl_redo_clauses(Name, Arity, Ls),
            R = parts(Fs, [entry(N1, A1, F1), entry(N2, A2, F2)], Ls, Gps)
        )
    ;   si_one(Name, Ps, Body, Os, R0),
        (   R0 = open(_, _) -> R = R0
        ;   R0 = fun(Fs, Gps), R = parts(Fs, [entry(Name, Arity, Name)], [], Gps)
        )
    ).

%% (2.45.0) a parameter whose name is no name of the IR (PRED_IMPL's A1)
%% is named in lower case, in the parameters and in the body
si_param_names(Ps0, B0, Ps, B) :-
    findall(X-id(Y), ( member(param(_, X), Ps0), \+ si_ir_name(X), downcase_atom(X, Y) ), Sub),
    (   Sub == [] -> Ps = Ps0, B = B0
    ;   findall(param(T, Y), ( member(param(T, X), Ps0), ( memberchk(X-id(Y), Sub) -> true ; Y = X ) ), Ps),
        si_subst(B0, Sub, B)
    ).

si_subst(id(X), Sub, Y) :- !, ( memberchk(X-Y0, Sub) -> Y = Y0 ; Y = id(X) ).
si_subst(X, _, X) :- \+ compound(X), !.
si_subst(X, Sub, Y) :- X =.. [F|As], maplist([A, B]>>si_subst(A, Sub, B), As, Bs), Y =.. [F|Bs].

si_ir_name(X) :- atom_codes(X, [C|_]), C >= 0'a, C =< 0'z.

%% one function of the program, and the predicates its rewound conditions are
si_one(Fn, Params, Body, Os, R) :-
    swipl_ir(function(Fn, Params, Body), Os, ir(Stmts0, Open), report(Gaps, Missing)),
    (   Open \== [] -> R = open(Missing, Open)
    ;   findall(P, member(param(_, P), Params), PNs),
        si_assemble(Stmts0, PNs, Os, Stmts1),
        nb_setval('$si_rw', 0),
        si_rewinds(Stmts1, Fn, Stmts, Helpers),
        findall(param(P, T), ( member(param(CT, P), Params), swipl_api(type(CT), T) ), IPs),
        R = fun([function(Fn, IPs, pred, Stmts)|Helpers], Gaps)
    ).

%% a condition whose bindings the C rewinds after it: a predicate of its
%% own, Fn_tryN, its parameters the variables it reads
si_rewinds([], _, [], []).
si_rewinds([if(C, Th0, []), rewind|Ss], Fn, [if(call(H, Args), Th, [])|Out], [Def|Hs]) :- !,
    nb_getval('$si_rw', N0), N is N0 + 1, nb_setval('$si_rw', N),
    format(atom(H), '~w_try~w', [Fn, N]),
    findall(V, si_sub(C, var(V)), Vs0), sort(Vs0, Vs),
    nb_getval('$si_env', Env),
    findall(param(V, T), ( member(V, Vs), ( memberchk(V-T0, Env) -> T = T0 ; T = term ) ), HPs),
    findall(var(V), member(V, Vs), Args),
    Def = function(H, HPs, pred, [if(C, [succeed], [fail])]),
    si_rewinds(Th0, Fn, Th, H1),
    si_rewinds(Ss, Fn, Out, H2), append([H1, H2], Hs0), Hs = Hs0.
si_rewinds([S0|Ss], Fn, [S|Out], Hs) :-
    si_rewinds_in(S0, Fn, S, H1),
    si_rewinds(Ss, Fn, Out, H2), append(H1, H2, Hs).

si_rewinds_in(if(C, T0, E0), Fn, if(C, T, E), Hs) :- !,
    si_rewinds(T0, Fn, T, H1), si_rewinds(E0, Fn, E, H2), append(H1, H2, Hs).
si_rewinds_in(while(C, B0), Fn, while(C, B), Hs) :- !, si_rewinds(B0, Fn, B, Hs).
si_rewinds_in(S, _, S, []).

%% swipl's switch on ForeignControl(h), split: the first call (its case
%% FRG_FIRST_CALL, a `break' the context handed on, a return of a value
%% the call's one answer) and the redo (its case FRG_REDO, the context
%% ForeignContextInt(h) read, then what follows the switch: ForeignRedoInt
%% the context handed on); FRG_CUTTED frees nothing the IR holds
si_frg_split(Body, H, First, Next) :-
    append(Pre, [switch(call(id('ForeignControl'), [id(H)]), Cases)|Post], Body), !,
    si_case(Cases, 'FRG_FIRST_CALL', FC0),
    si_case(Cases, 'FRG_REDO', RC0),
    (   append(RC1, [break], RC0) -> true ; RC1 = RC0 ),
    (   member(expr(assign('=', id(CV), X)), RC1), si_sub(X, call(id('ForeignContextInt'), _)) -> true
    ;   throw(error(no_context(H), swipl_system/4))
    ),
    (   append(FC1, [break], FC0) -> FC2 = FC1, End = [frg_start(id(CV))] ; FC2 = FC0, End = [] ),
    si_frg_mark(FC2, first, FC3),
    si_frg_mark(RC1, next, RC2),
    si_frg_mark(Post, next, Post1),
    append([Pre, FC3, End], First),
    append([Pre, RC2, Post1], Next).
si_frg_split(_, H, _, _) :- throw(error(no_foreign_control(H), swipl_system/4)).

si_case(Cases, Label, Ss) :-
    append(_, [case(id(Label))|After], Cases), !,
    si_until_label(After, Ss0),
    ( Ss0 = [block(B)] -> Ss = B ; Ss = Ss0 ).
si_case(_, Label, _) :- throw(error(no_case(Label), swipl_system/4)).

si_until_label([], []).
si_until_label([S|_], []) :- ( S = case(_) ; S == default ), !.
si_until_label([S|Ss], [S|Out]) :- si_until_label(Ss, Out).

%% the markers: a first call's answer alone; a redo's context read and
%% handed on; succeed, an answer with no redo
si_frg_mark(X, W, Y) :- is_list(X), !, maplist([A, B]>>si_frg_mark(A, W, B), X, Y).
si_frg_mark(return(E), first, frg_det(E)) :- E = call(_, _), !.
si_frg_mark(return(id(T)), _, frg_det(num(1))) :- memberchk(T, ['TRUE', succeed]), !.
si_frg_mark(return(num(1)), _, frg_det(num(1))) :- !.
si_frg_mark(expr(id(succeed)), _, frg_det(num(1))) :- !.
si_frg_mark(expr(call(id('ForeignRedoInt'), [E])), next, frg_redo(E)) :- !.
si_frg_mark(call(id('ForeignContextInt'), _), next, frg_context) :- !.
si_frg_mark(X, _, X) :- \+ compound(X), !.
si_frg_mark(X, W, Y) :- X =.. [F|As], maplist([A, B]>>si_frg_mark(A, W, B), As, Bs), Y =.. [F|Bs].

%% the target's Prolog over a nondeterministic predicate's two parts: the
%% first call; then each context tried on a copy of the arguments, the
%% arguments unified with what it bound, the next context kept on
%% backtracking
swipl_redo_clauses(Name, Arity, [L1, L2, L3]) :-
    findall(A, ( between(1, Arity, I), atom_concat('A', I, A) ), As),
    findall(B, ( between(1, Arity, I), atom_concat('B', I, B) ), Bs),
    findall('_', between(1, Arity, _), Us),
    atomic_list_concat(As, ', ', AT), atomic_list_concat(Bs, ', ', BT), atomic_list_concat(Us, ', ', UT),
    atomic_list_concat(['$', Name, '_first'], N1), atomic_list_concat(['$', Name, '_next'], N2),
    atomic_list_concat(['$', Name, '_redo'], N3),
    format(atom(L1), '~q(~w) :- ~q(~w, C), ~q(C, ~w).', [Name, AT, N1, AT, N3, AT]),
    format(atom(L2), '~q(det, ~w) :- !.', [N3, UT]),
    format(atom(L3), '~q(C0, ~w) :- copy_term(f(~w), f(~w)), ~q(C0, ~w, C), ( f(~w) = f(~w) ; C \\== det, ~q(C, ~w) ).',
           [N3, AT, AT, BT, N2, BT, AT, BT, N3, AT]).

%% (2.81.0) a switch's body as cases, each Value-Statements: TRUE 1,
%% FALSE 0, a number itself, default `default'; the statements up to a
%% `break' (dropped) or a return, a case whose statements end in neither
%% (it falls into the next) open
si_switch_cases(Body, Cases) :-
    si_switch_groups(Body, Gs),
    maplist(si_switch_case, Gs, Cases).

si_switch_groups([], []).
si_switch_groups([L|Ss], [L-Gs|Rest]) :-
    ( L = case(_) ; L == default ), !,
    si_until_label(Ss, Gs0),
    ( Gs0 = [block(B)] -> Gs = B ; Gs = Gs0 ),
    length(Gs0, N), length(Pre, N), append(Pre, After, Ss),
    si_switch_groups(After, Rest).
si_switch_groups([S|_], _) :- throw(si_open(system, [S])).

si_switch_case(case(X)-Ss0, V-Ss) :- !,
    (   X = id('TRUE') -> V = 1
    ;   X = id('FALSE') -> V = 0
    ;   X = num(V) -> true
    ;   throw(si_open(system, [X]))
    ),
    si_switch_end(Ss0, Ss).
si_switch_case(default-Ss0, default-Ss) :- si_switch_end(Ss0, Ss).

si_switch_end(Ss0, Ss) :-
    (   append(Ss, [break], Ss0) -> true
    ;   last(Ss0, R), ( R = return(_) ; R == return ) -> Ss = Ss0
    ;   throw(si_open(system, [fallthrough]))
    ).

%% the cases an if chain on the status Rc, default last
si_switch_ifs(Cases, Rc, Ctx, Ifs) :-
    (   select(default-DSs, Cases, Cs) -> si_stmts(DSs, Ctx, DIr) ; Cs = Cases, DIr = [] ),
    si_switch_chain(Cs, Rc, Ctx, DIr, Ifs).

si_switch_chain([], _, _, D, D).
si_switch_chain([V-Ss|Cs], Rc, Ctx, D, [if(binary(eq, var(Rc), int(V)), Ir, Else)]) :-
    si_stmts(Ss, Ctx, Ir),
    si_switch_chain(Cs, Rc, Ctx, D, Else).

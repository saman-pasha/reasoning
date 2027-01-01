%% coding/workflow/repo_intel.pl -- Cocolog-native repository intelligence.
%%
%% Deterministic, no model: parses tracked Cocolog/Prolog source with the
%% engine's own term reader, extracts predicate heads and body calls, resolves
%% local/global calls, links tests to predicates, and reports confidence,
%% completeness and uncertainty. Non-Cocolog files are lexical fallback only,
%% never silently treated as understood.

:- use_module(library(stream)).

repository_intel_analyze(Repo, Tracked, Symbols, Json) :-
    ri_split_tracked(Tracked, PlFilesAll, PyFiles, CFiles, OtherFiles),
    ri_cap_files(PlFilesAll, 1000, PlFiles, Excess),
    findall(json([file-F, reason-'file_limit']), member(F, Excess), LimitSkip),
    findall(File-(Defs-Calls-Imps-Err),
            ( member(File, PlFiles),
              ri_parse_checked(Repo, File, Defs, Calls, Imps, Err)
            ),
            Parts),
    findall(D, ( member(_-(Ds-_-_-_), Parts), member(D, Ds) ), DefsAll),
    findall(C, ( member(_-(_-Cs-_-_), Parts), member(C, Cs) ), CallsAll),
    ri_named_first(DefsAll, Symbols, Defs0), ri_named_first(CallsAll, Symbols, Calls0),
    findall(I, ( member(_-(_-_-Is-_), Parts), member(I, Is) ), Imps0),
    findall(File, ( member(File-(Ds-_-_-_), Parts), Ds \== [] ), Parsed),
    findall(json([file-F, reason-R]), ( member(File-(_-_-_-skipped(R)), Parts), F = File ), BoundedSkip),
    append(LimitSkip, BoundedSkip, SkipRows),
    findall(perr(File,Err), ( member(File-(_-_-_-Err), Parts), Err \== none, \+ Err = skipped(_) ), ParseErrs),
    ri_def_index(Defs0, Index),
    ri_resolve_calls(Calls0, Index, Calls, Refs, DynCalls),
    ri_test_links(Parts, Index, Tests),
    ri_impact(Symbols, Defs0, Index, Calls0, Calls, Tests, Impact),
    ri_import_rows(Imps0, Tracked, Imps),
    findall(File, member(File-(_-_-_-none), Parts), Read),       % to its end, its clauses or not
    length(PlFilesAll, NPl), length(Read, NParsed), length(Tracked, NTracked),
    length(PlFiles, NPlConsidered),
    length(PyFiles, NPy), length(CFiles, NC), length(OtherFiles, NO),
    ( NPl > 0 -> ParseRatio is NParsed / NPl ; ParseRatio = 1.0 ),
    length(Imps, NImps),
    findall(1, ( member(I, Imps), I = json(_), ri_get(I, resolved, '', R), R \== '' ), ResImps),
    length(ResImps, NResImps),
    findall(1, ( member(imp(_, _, _, S), Imps0), ri_names_file(S) ), FileImps), length(FileImps, NFileImps),
    ( NFileImps > 0 -> ImportRatio is NResImps / NFileImps ; ImportRatio = 1.0 ),
    ( NParsed > 0 -> BaseConf = 0.90 ; BaseConf = 0.20 ),
    C0 is BaseConf * ParseRatio,
    C1 is C0 * (0.90 + 0.10 * ImportRatio),
    ( DynCalls > 0 -> Pen is min(0.15, DynCalls / 500.0), C2 is C1 * (1.0 - Pen) ; C2 = C1 ),
    ( C2 < 0.0 -> Conf = 0.0 ; C2 > 1.0 -> Conf = 1.0 ; Conf = C2 ),
    RConf is round(Conf * 100) / 100,
    ( Parsed \== [] -> Analysis = cocolog_clause_graph ; Analysis = lexical_only ),
    NonPl is NTracked - NPl,
    findall(json([file-F, error-E]), member(perr(F,E), ParseErrs), ErrRows),
    ( NonPl > 0 -> format(atom(NL), 'lexical fallback only for ~w non-Cocolog file(s)', [NonPl]) ; NL = '' ),
    findall(NL, ( NL \== '' ), NLList),
    ( DynCalls > 0 -> format(atom(DL), '~w dynamic/unresolved call goal(s)', [DynCalls]) ; DL = '' ),
    findall(DL, ( DL \== '' ), DLList),
    append(['Cocolog clause graph: engine term reader plus goal traversal',
            'a goal that a predicate takes as an argument is followed where the system or the same file declares it (meta_predicate)'],
           NLList, L1),
    append(L1, DLList, L2),
    findall(FL, ( member(json([file-F, error-E]), ErrRows), format(atom(FL), 'parse error in ~w: ~w', [F,E]) ), ErrLims),
    append(ErrLims, L2, Limitations),
    length(Tests, NTests),
    length(Calls, NCalls),
    ( NResImps < NFileImps ->
        UnresImps is NFileImps - NResImps, format(atom(IL), '~w import directive(s) unresolved to repository files', [UnresImps]) ; IL = '' ),
    findall(IL, ( IL \== '' ), ILList),
    findall(SL, ( member(json([file-SF, reason-SR0]), SkipRows), atom_concat('skipped ', SR0, SR1), format(atom(SL), '~w: ~w', [SF, SR1]) ), SkipLims),
    append(Limitations, ILList, L3), append(L3, SkipLims, L4),
    findall(json([symbol-N, arity-A, file-F, line-L, end_line-E,
                  kind-'predicate', qualname-N, signature-Sig]),
            ( member(def(N,A,F,L,E), Defs0),
              format(atom(Sig), '~w/~w', [N,A])
            ),
            DefRows),
    ri_listed('definitions', DefRows, DefRowsL, DefNote),
    ri_listed('call edges', Calls, CallsL, CallNote), ri_listed('references', Refs, RefsL, _),
    ri_listed('imports', Imps, ImpsL, ImpNote),
    append([L4, DefNote, CallNote, ImpNote], Limitations1),
    Comp = json([tracked_files-NTracked,
                 cocolog_files_total-NPl, cocolog_files_considered-NPlConsidered,
                 cocolog_files_parsed-NParsed, cocolog_parse_ratio-ParseRatio,
                 max_files_bounded-1000, max_file_bytes_bounded-2000000,
                 files_skipped-SkipRows,
                 non_cocolog_files-NonPl,
                 python_files_total-NPy, c_files_total-NC, other_files-NO,
                 parse_errors-ErrRows,
                 calls_total-NCalls, dynamic_calls-DynCalls,
                 imports_total-NImps, imports_resolved-NResImps,
                 test_links_count-NTests,
                 limitations-Limitations1]),
    Json = json([tool-'bugyguard-repo-intel', version-1, pass- @(true),
                 analysis-Analysis, confidence-RConf,
                 completeness-Comp,
                 definitions-DefRowsL, references-RefsL,
                 imports-ImpsL, call_edges-CallsL,
                 test_to_code-Tests, impact-Impact,
                 limitations-Limitations1]).

%% A list of the evidence has 2000 rows at most: four files of a run hold it
%% and the reviews read them again. The impact is found in the whole lists.
ri_listed(What, All, Rows, Note) :-
    length(All, N),
    (   N =< 2000 -> Rows = All, Note = []
    ;   ri_take(All, 2000, Rows),
        format(atom(T), 'the first 2000 of ~d ~w are listed', [N, What]), Note = [T]
    ).

%% The rows that name a symbol of the task stand first, so none of them is cut
%% for another.
ri_named_first(All, Symbols, Rows) :-
    findall(N, ( member(S, Symbols),
                 ( sub_atom(S, B, 1, _, '/') -> sub_atom(S, 0, B, _, N) ; N = S ) ),
            Names),
    findall(X, ( member(X, All), ri_names(X, Names) ), First),
    (   First == [] -> Rows = All
    ;   findall(X, ( member(X, All), \+ ri_names(X, Names) ), Rest),
        append(First, Rest, Rows)
    ).

ri_names(def(Name,_,_,_,_), Names) :- memberchk(Name, Names).
ri_names(call(Caller,Name,_,_,_), Names) :-
    ( memberchk(Name, Names) -> true ; memberchk(Caller, Names) ).

ri_get(json(Pairs), Key, Default, Value) :-
    ( memberchk(Key-Value0, Pairs) -> Value = Value0 ; Value = Default ).

ri_split_tracked([], [], [], [], []).
ri_split_tracked([F|Fs], Pl, Py, C, O) :-
    ri_ext(F, Ext),
    ( Ext == pl -> Pl = [F|Pl1], Py = Py1, C = C1, O = O1
    ; Ext == py -> Py = [F|Py1], Pl = Pl1, C = C1, O = O1
    ; memberchk(Ext, [c,h]) -> C = [F|C1], Pl = Pl1, Py = Py1, O = O1
    ; O = [F|O1], Pl = Pl1, Py = Py1, C = C1
    ),
    ri_split_tracked(Fs, Pl1, Py1, C1, O1).

ri_ext(F, Ext) :-
    atomic_list_concat(Parts, '.', F),
    length(Parts, N), N >= 2,
    !,
    last(Parts, E0),
    downcase_atom(E0, Ext).
ri_ext(_, '').

%% Bounded lookups: source parsing is capped by file count and file size.
ri_cap_files(L, Max, L, []) :- length(L, N), N =< Max, !.
ri_cap_files(L, Max, Take, Excess) :- length(Take, Max), append(Take, Excess, L).

%% Parse predicate definitions from a text atom (used by structural
%% transformations over the current in-memory file state).
%% A directive has a row def((:-), 1, '<text>', Line, EndLine) here.
repository_intel_text_definitions(Text, Defs) :-
    ri_text_codes(Text, Codes),
    atom_codes(Text1, Codes), atom_string(Text1, S),
    ( open_string(S, St) -> true ; throw(error(repository_text_open_failed, _)) ),
    setup_call_cleanup(ri_script_line(St, Codes),
        once(ri_with_own_ops(ri_read_terms(St, '<text>', Codes, Defs, _Rows, _Imps, Err))),
        close(St)),
    ( Err == none -> true
    ; throw(error(repository_text_parse_failed(Err), _))
    ).

%% One file never ends the analysis: one that cannot be opened (deleted in the
%% working tree, a link that leads nowhere) or read is a row of parse_errors.
ri_parse_checked(Repo, F, Defs, Calls, Imps, Err) :-
    atom_concat(Repo, '/', P1), atom_concat(P1, F, Path),
    (   catch(size_file(Path, Size), _, fail), Size > 2000000
    ->  Defs = [], Calls = [], Imps = [], Err = skipped('file_too_large')
    ;   catch(ri_parse_file(Repo, F, Defs, Calls, Imps, Err), E,
              ( Defs = [], Calls = [], Imps = [], format(atom(Err), '~q', [E]) ))
    ->  true
    ;   Defs = [], Calls = [], Imps = [], Err = 'the analyzer gave no answer'
    ).

%% A tracked file can be missing, or a link that leads nowhere: the others are
%% read all the same.
ri_parse_file(Repo, F, Defs, Calls, Imps, Err) :-
    atom_concat(Repo, '/', P1), atom_concat(P1, F, Path),
    (   exists_file(Path), catch(read_file_to_codes(Path, Codes0), _, fail),
        catch(open(Path, read, S), _, fail)
    ->  ri_no_mark(Codes0, Codes),
        setup_call_cleanup(ri_script_line(S, Codes),
            once(ri_with_own_ops(ri_read_terms(S, F, Codes, Defs, Rows, Imps, Err))),
            close(S)),
        ri_calls(Rows, F, Calls)
    ;   Defs = [], Calls = [], Imps = [], Err = 'the file cannot be read'
    ).

%% A byte order mark is no part of the text: the reader counts from after it.
ri_text_codes(Text, Codes) :- atom_codes(Text, Codes0), ri_no_mark(Codes0, Codes).
ri_no_mark(Codes0, Codes) :- ( Codes0 = [0xFEFF|Codes1] -> Codes = Codes1 ; Codes = Codes0 ).

%% ri_script_line(+Stream, +Codes): the first line of a script, #!..., is none
%% of its program. The stream's place counts it.
ri_script_line(S, Codes) :- ( Codes = [0'#, 0'!|_] -> read_line_to_string(S, _) ; true ).

%% ri_with_own_ops(:Goal): the operators that a file declares hold for the
%% rest of its own read (ri_own_ops/1, after each term), and are taken back
%% with its end, also after an error.
ri_with_own_ops(Goal) :-
    nb_setval('$ri_ops', []),
    setup_call_cleanup(true, once(Goal),
        ( nb_getval('$ri_ops', Os), forall(member(op(P, T, N), Os), op(P, T, N)) )).

ri_own_ops(T) :-
    ( nonvar(T), ( T = (:- D) ; T = (?- D) ), nonvar(D) -> ri_directive_ops(D) ; true ).

ri_directive_ops((A, B)) :- nonvar(A), nonvar(B), !, ri_directive_ops(A), ri_directive_ops(B).
ri_directive_ops(_:D) :- nonvar(D), !, ri_directive_ops(D).
ri_directive_ops(module(_, Es)) :- is_list(Es), !,
    forall(( member(E, Es), nonvar(E), E = op(_, _, _) ), ri_directive_ops(E)).
ri_directive_ops(op(P, T, Ns0)) :- !,
    ( nonvar(Ns0), Ns0 = _:Ns1 -> true ; Ns1 = Ns0 ),
    ( is_list(Ns1) -> Ns = Ns1 ; Ns = [Ns1] ),
    forall(( member(N0, Ns), ( nonvar(N0), N0 = _:N -> true ; N = N0 ), atom(N) ), ri_own_op(P, T, N)).
ri_directive_ops(_).

%% What stood before in the same place (prefix, infix, postfix) is kept first.
ri_own_op(P, T, N) :-
    (   member(Ts, [[xfx, xfy, yfx], [fy, fx], [xf, yf]]), memberchk(T, Ts),
        ( member(T0, Ts), current_op(P0, T0, N) -> true ; P0 = 0, T0 = T ),
        catch(op(P, T, N), _, fail)
    ->  nb_getval('$ri_ops', Os), nb_setval('$ri_ops', [op(P0, T0, N)|Os])
    ;   true
    ).

ri_read_terms(S, F, Codes, Defs, Calls, Imps, Err) :-
    ri_read_terms(S, F, Codes, 0, Defs, Calls, Imps, Err).

%% CODES is the text from offset AT on: each term's span is counted from
%% where the one before it ended, so a file is walked once. Calls are the
%% rows of ri_calls/3. A term that is no clause has no row. The reader takes a
%% NUL byte for the end of the file.
ri_read_terms(S, F, Codes, At, Defs, Calls, Imps, Err) :-
    character_count(S, N0),
    catch(read_term(S, T, [variable_names(_), term_position(TP), subterm_positions(SP)]), E, true),
    (   nonvar(E)
    ->  % the first refusal is told; the reader goes on behind that clause
        format(atom(Err), '~q', [E]), character_count(S, N1),
        (   N1 > N0 -> ri_read_terms(S, F, Codes, At, Defs, Calls, Imps, _)
        ;   Defs = [], Calls = [], Imps = []
        )
    ;   T == end_of_file
    ->  Defs = [], Calls = [], Imps = [],
        ( memberchk(0, Codes) -> Err = 'a NUL byte ends what can be read of the file' ; Err = none )
    ;   ri_own_ops(T),
        ri_term_source_span(TP, SP, Codes, At, L0, L1, Codes1, At1),
        (   nonvar(T), ri_one_term(F, L0, L1, T, DefsA, CallsA, ImpsA) -> true
        ;   DefsA = [], CallsA = [], ImpsA = []
        ),
        ri_read_terms(S, F, Codes1, At1, DefsB, CallsB, ImpsB, Err),
        append(DefsA, DefsB, Defs),
        append(CallsA, CallsB, Calls),
        append(ImpsA, ImpsB, Imps)
    ).

%% Cocolog's line_count lags a consumed newline until the next read, so the
%% span comes from the term's start position plus newlines inside its source
%% range [From, To). This keeps clause line/end_line inclusive and exact.
ri_term_source_span(TP, SP, Codes, At, Start, End, Codes1, At1) :-
    (   nonvar(TP), TP = '$stream_position'(_, Start0, _, _), integer(Start0)
    ->  Start = Start0
    ;   Start = 1
    ),
    (   nonvar(SP), compound(SP), arg(1, SP, From), arg(2, SP, To),
        integer(From), integer(To), From >= At, To >= From
    ->  ri_skip(Codes, At, From, 0, _, CodesF),
        ri_skip(CodesF, From, To, 0, N0, Codes1),
        ri_to_stop(Codes1, N0, N),
        At1 = To,
        End is Start + N
    ;   End = Start, Codes1 = Codes, At1 = At
    ).

ri_skip(Cs, Cur, To, N, N, Cs) :- Cur >= To, !.
ri_skip([], _, _, N, N, []) :- !.
ri_skip([C|Cs], Cur, To, N0, N, Rest) :-
    ( C =:= 10 -> N1 is N0 + 1 ; N1 = N0 ),
    Cur1 is Cur + 1,
    ri_skip(Cs, Cur1, To, N1, N, Rest).

%% A clause ends at its full stop: layout and comments may stand before it.
ri_to_stop([0'%|Cs], N0, N) :- !, ( append(_, [10|Rest], Cs) -> ri_to_stop([10|Rest], N0, N) ; N = N0 ).
ri_to_stop([0'/,0'*|Cs], N0, N) :- !, ri_to_comment_end(Cs, N0, N).
ri_to_stop([C|Cs], N0, N) :- C =< 32, !, ( C =:= 10 -> N1 is N0 + 1 ; N1 = N0 ), ri_to_stop(Cs, N1, N).
ri_to_stop(_, N, N).

ri_to_comment_end([0'*,0'/|Cs], N0, N) :- !, ri_to_stop(Cs, N0, N).
ri_to_comment_end([C|Cs], N0, N) :- !, ( C =:= 10 -> N1 is N0 + 1 ; N1 = N0 ), ri_to_comment_end(Cs, N1, N).
ri_to_comment_end([], N, N).

ri_one_term(F, L0, L1, (:- D), Defs, Rows, Imps) :- !,
    ( F == '<text>' -> Defs = [def((:-), 1, F, L0, L1)] ; Defs = [] ),
    ( nonvar(D), D = meta_predicate(Specs) -> Rows = [meta(Specs)] ; Rows = [] ),
    ( ri_dir_imp(F, L0, D, Imps0) -> Imps = Imps0 ; Imps = [] ).
ri_one_term(F, L0, L1, (?- D), Defs, Rows, Imps) :- !,
    ri_one_term(F, L0, L1, (:- D), Defs, Rows, Imps).
ri_one_term(F, L0, L1, (Head :- Body), Defs, [body(Name, L0, Body)], []) :- !,
    ri_head(F, Head, Name, Arity),
    Defs = [def(Name, Arity, F, L0, L1)].
ri_one_term(F, L0, L1, (Head --> Body), Defs, Rows, []) :- !,
    catch(dcg_translate_rule((Head --> Body), Clause), _, fail),
    ri_one_term(F, L0, L1, Clause, Defs, Rows, []).
ri_one_term(F, L0, L1, (Head0 => Body), Defs, Rows, []) :- !,
    ( nonvar(Head0), Head0 = (Head, Guard) -> true ; Head = Head0, Guard = true ),
    ri_one_term(F, L0, L1, (Head :- Guard, Body), Defs, Rows, []).
ri_one_term(F, L0, L1, M:T0, Defs, Rows, Imps) :-
    ri_module_clause(T0, M, T), !,
    ri_one_term(F, L0, L1, T, Defs, Rows, Imps).
ri_one_term(F, L0, L1, Head, Defs, [], []) :-
    ri_head(F, Head, Name, Arity), !,
    Defs = [def(Name, Arity, F, L0, L1)].
ri_one_term(_, _, _, _, [], [], []).

%% Module:(Head :- Body) is Module:Head :- Body.
ri_module_clause(T, _, _) :- var(T), !, fail.
ri_module_clause((H :- B), M, (M:H :- B)).
ri_module_clause((H --> B), M, (M:H --> B)).
ri_module_clause((H => B), M, (M:H => B)).
ri_module_clause((:- D), _, (:- D)).

%% The predicate of a head. In a text a clause of a module that it names is one
%% of Module:Name: a file's message//1 is another one than prolog:message//1.
ri_head(F, Head, Name, Arity) :-
    nonvar(Head),
    (   Head = M:H, nonvar(H) -> ri_functor(H, Name0, Arity)
    ;   ri_functor(Head, Name0, Arity), M = ''
    ),
    \+ memberchk(Name0, [':-', '?-', '-->', '=>', ',', ';', '->', '*->', '\\+', '|']),
    (   F == '<text>', atom(M), M \== '' -> atomic_list_concat([M, ':', Name0], Name)
    ;   Name = Name0
    ).

%% f() is a compound of no arguments, which functor/3 refuses.
ri_functor(T, Name, Arity) :-
    ( compound(T) -> compound_name_arity(T, Name, Arity) ; atom(T), Name = T, Arity = 0 ).

%% ri_calls(+Rows, +File, -Calls): the calls of one file's clauses. They are
%% asked when its operators are taken back: what is a goal among a call's
%% arguments the system says, and that may load a library.
ri_calls(Rows, F, Calls) :-
    findall(Spec, ( member(meta(Specs), Rows), ri_meta_head(Specs, Spec) ), Own),
    nb_setval('$ri_meta', Own),
    findall(C, ( member(body(Name, Line, Body), Rows),
                 ri_body_calls(Body, Name, F, Line, Cs), member(C, Cs) ), Calls).

ri_meta_head(Specs, Spec) :-
    nonvar(Specs),
    (   Specs = (A, B) -> ( ri_meta_head(A, Spec) ; ri_meta_head(B, Spec) )
    ;   is_list(Specs) -> member(S, Specs), ri_meta_head(S, Spec)
    ;   Specs = _:S -> ri_meta_head(S, Spec)
    ;   Spec = Specs
    ).

ri_body_calls(Body, Caller, F, Line, Calls) :-
    ri_goals(Body, Goals),
    findall(call(Caller, N, A, F, Line),
            ( member(G, Goals), nonvar(G), ri_functor(G, N, A),
              \+ memberchk(N/A, [true/0, fail/0, !/0])
            ),
            Calls0),
    sort(Calls0, Calls).

ri_goals(T, Gs) :- var(T), !, Gs = [call(T)].           % the run alone says which goal it is
ri_goals((A,B), Gs) :- !, ri_goals(A,GA), ri_goals(B,GB), append(GA,GB,Gs).
ri_goals((A;B), Gs) :- !, ri_goals(A,GA), ri_goals(B,GB), append(GA,GB,Gs).
ri_goals('|'(A,B), Gs) :- !, ri_goals((A;B), Gs).
ri_goals((A->B), Gs) :- !, ri_goals(A,GA), ri_goals(B,GB), append(GA,GB,Gs).
ri_goals((A*->B), Gs) :- !, ri_goals(A,GA), ri_goals(B,GB), append(GA,GB,Gs).
ri_goals(\+ A, Gs) :- !, ri_goals(A,Gs).
ri_goals(_:G, Gs) :- !, ri_goals(G,Gs).
ri_goals(once(A), Gs) :- !, ri_goals(A,Gs).
ri_goals(ignore(A), Gs) :- !, ri_goals(A,Gs).
ri_goals(forall(A,B), Gs) :- !, ri_goals(A,G1), ri_goals(B,G2), append(G1,G2,Gs).
ri_goals(findall(_,A,_), Gs) :- !, ri_goals(A,Gs).
ri_goals(findall(_,A,_,_), Gs) :- !, ri_goals(A,Gs).
ri_goals(catch(A,_,B), Gs) :- !, ri_goals(A,G1), ri_goals(B,G2), append(G1,G2,Gs).
ri_goals(call(A), Gs) :- !, ri_goals(A,Gs).
ri_goals(T, Gs) :- compound(T), T =.. [call,A|As], !,
    ( var(A) -> Gs = [T] ; ri_add_args(A, As, G), ri_goals(G, Gs) ).
ri_goals(T, Gs) :- compound(T), T =.. ['>>',Ps,A|As], !,
    ( nonvar(Ps), Ps = _/Ps1 -> true ; Ps1 = Ps ),
    ( is_list(Ps1), length(Ps1, N), length(Own, N), append(Own, More, As) -> true ; More = [] ),
    ( var(A) -> Gs = [call(A)] ; ri_add_args(A, More, G), ri_goals(G, Gs) ).
ri_goals(T, Gs) :-
    (   callable(T), \+ memberchk(T, [!, true, fail, false])
    ->  Gs = [T|Ms],
        (   compound(T), ri_meta_spec(T, S)
        ->  T =.. [_|As], S =.. [_|Ss], ri_arg_goals(As, Ss, Ms)
        ;   Ms = []
        )
    ;   Gs = []
    ).

%% The declaration of T's predicate: the file's own, or the system's.
ri_meta_spec(T, S) :-
    ri_functor(T, N, A), A > 0, functor(H, N, A),
    nb_getval('$ri_meta', Own),
    (   memberchk(H, Own) -> S = H
    ;   catch(predicate_property(H, meta_predicate(S)), _, fail) -> true
    ).

ri_arg_goals([], [], []).
ri_arg_goals([A|As], [S|Ss], Gs) :-
    ( ri_arg_goal(S, A, G) -> ri_goals(G, G1) ; G1 = [] ),
    ri_arg_goals(As, Ss, G2), append(G1, G2, Gs).

%% 0 and ^ name a goal, 1 to 9 a closure that is called with so many
%% arguments more, // the body of a grammar rule.
ri_arg_goal(S, A, G) :- var(A), !, memberchk(S, [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, ^, //]), G = A.
ri_arg_goal(^, A, G) :- !, ( A = _^A1 -> ri_arg_goal(^, A1, G) ; G = A ).
ri_arg_goal(//, A, G) :- !, catch(dcg_translate_rule(('$ri' --> A), (_ :- G)), _, fail).
ri_arg_goal(N, A, G) :- integer(N), length(Ys, N), ri_add_args(A, Ys, G).

ri_add_args(A, Ys, G) :-
    (   A = _:B, nonvar(B) -> ri_add_args(B, Ys, G)
    ;   Ys == [] -> G = A
    ;   callable(A), A =.. [N|Xs], append(Xs, Ys, Zs), G =.. [N|Zs]
    ).

ri_dir_imp(F, L, D, [imp(F,L,Raw,S)]) :-
    ri_dir_spec(D, S),
    ( var(S) -> fail ; true ),
    catch(term_to_atom(S,A), _, A = ''), atom_string(Raw, A).
ri_dir_spec(use_module(S), S).
ri_dir_spec(use_module(S,_), S).
ri_dir_spec(ensure_loaded(S), S).
ri_dir_spec(include(S), S).

%% ri_import_rows(+Imps, +Tracked, -Rows): resolved is the tracked file that
%% the directive names, '' where it names none. A library is no file of the
%% repository, and nobody misses it.
ri_import_rows(Imps, Tracked, Rows) :-
    sort(Tracked, Files), findall(T-T, member(T, Files), Pairs), list_to_assoc(Pairs, Set),
    findall(json([file-F, line-L, raw-Raw, module-Raw, name-Raw, resolved-Res]),
            ( member(imp(F,L,Raw,S), Imps), ( ri_import_file(S, F, Set, Res0) -> Res = Res0 ; Res = '' ) ),
            Rows).

ri_names_file(S) :- \+ ( compound(S), compound_name_arity(S, _, 1) ).

%% Beside the file of the directive first, then from the root.
ri_import_file(S, F, Set, File) :-
    (   atom(S) -> A = S
    ;   string(S) -> atom_string(A, S)
    ;   is_list(S) -> catch(atom_codes(A, S), _, fail)
    ;   S = _/_, format(atom(A), '~w', [S])
    ),
    \+ sub_atom(A, 0, 1, _, '/'),
    atomic_list_concat(Ps, '/', F), append(Dir, [_], Ps), !,
    atomic_list_concat(Names, '/', A),
    member(Base, [Dir, []]), append(Base, Names, All),
    ri_fold(All, [], Folded), atomic_list_concat(Folded, '/', P),
    ( atom_concat(P, '.pl', File) ; File = P ),
    get_assoc(File, Set, _).

ri_fold([], Ds, Ps) :- reverse(Ds, Ps).
ri_fold([X|Xs], Ds, Ps) :-
    (   memberchk(X, ['', '.']) -> ri_fold(Xs, Ds, Ps)
    ;   X == '..' -> Ds = [_|Ds1], ri_fold(Xs, Ds1, Ps)
    ;   ri_fold(Xs, [X|Ds], Ps)
    ).

%% ri_def_index(+Defs, -Index): the files that define each Name/Arity, in
%% their order. A repository has thousands of calls and of definitions: each
%% call asks the index, never the list.
ri_def_index(Defs, Index) :-
    findall((N/A)-F, member(def(N,A,F,_,_), Defs), Pairs0),
    keysort(Pairs0, Pairs),
    group_pairs_by_key(Pairs, Groups),
    findall(K-Fs, ( member(K-Fs0, Groups), list_to_set(Fs0, Fs) ), Rows),
    list_to_assoc(Rows, Index).

ri_def_files(Name, Arity, Index, Files) :-
    ( get_assoc(Name/Arity, Index, Files0) -> Files = Files0 ; Files = [] ).

ri_resolve_calls([], _, [], [], 0).
ri_resolve_calls([C|Cs], Index, [CJ|Js], [R|Rs], Dyn) :-
    ri_resolve_one(C, Index, CJ, R, D0),
    ri_resolve_calls(Cs, Index, Js, Rs, D1),
    Dyn is D0 + D1.

ri_resolve_one(call(Caller, Name, Arity, File, Line), Index, CJ, R, Dyn) :-
    format(atom(Sym), '~w/~w', [Name,Arity]),
    ri_def_files(Name, Arity, Index, Fs),
    ( memberchk(File, Fs)
    -> Resolution = 'local', DF = File, Dyn = 0
    ; Fs = [DF0|_]
    -> Resolution = 'global', DF = DF0, Dyn = 0
    ; ( Name == call, Arity >= 1 )
    -> Resolution = 'dynamic', DF = '', Dyn = 1
    ; Resolution = 'external', DF = '', Dyn = 0
    ),
    ( var(DF) -> DF = '' ; true ),
    CJ = json([caller-Caller, caller_file-File, callee-Name,
               callee_arity-Arity, callee_symbol-Sym,
               callee_file-DF, line-Line, resolution-Resolution]),
    R = json([name-Name, arity-Arity, file-File, line-Line,
              kind-call, enclosing-Caller,
              resolved_file-DF, resolved_symbol-Sym]).

ri_is_test(F) :-
    ( sub_atom(F,0,_,_,'test/')
    ; sub_atom(F,0,_,_,'tests/')
    ; atomic_list_concat(Parts,'/',F), last(Parts,B),
      ( sub_atom(B,0,_,_,'test_') ; sub_atom(B,_,_,0,'_test.pl') )
    ).

ri_test_links(Parts, Index, Tests) :-
    findall(json([test_file-F, test_function-Caller, targets-Targets]),
            ( member(F-(_-Calls-_-_), Parts), ri_is_test(F),
              findall(C0-(N0/A0), member(call(C0,N0,A0,_,_), Calls), Pairs0),
              keysort(Pairs0, Pairs), group_pairs_by_key(Pairs, Groups),
              member(Caller-Called, Groups),
              findall(json([symbol-Sym, file-TF]),
                      ( member(CN/CA, Called),
                        ri_def_files(CN, CA, Index, TFs), member(TF, TFs),
                        TF \== F,
                        format(atom(Sym), '~w/~w', [CN,CA])
                      ),
                      Targets0),
              sort(Targets0, Targets),
              Targets \== [],
              length(Targets, NT), NT < 50
            ),
            Tests0),
    sort(Tests0, Tests1),
    ri_take(Tests1, 400, Tests).

ri_take(L, Max, L) :- length(L, N), N =< Max, !.
ri_take(L, Max, Out) :- length(Out, Max), append(Out, _, L).

%% Reach holds the calls from other files into a target file, by file.
ri_impact(Symbols, Defs, Index, Calls, CallRows, Tests, Impact) :-
    findall(def(N,A,F,L,E),
            ( member(def(N,A,F,L,E), Defs),
              ( member(S, Symbols),
                ( S == N ; format(atom(Sym),'~w/~w',[N,A]), S == Sym ) )
            ),
            TargetDefs0),
    sort(TargetDefs0, TargetDefs),
    findall(F, member(def(_,_,F,_,_), TargetDefs), TFiles0), sort(TFiles0, TargetFiles),
    findall(File-called(Caller,CN,CA),
            ( TargetFiles \== [],
              member(call(Caller,CN,CA,File,_), Calls),
              \+ memberchk(File, TargetFiles),
              ri_def_files(CN, CA, Index, TFs),
              once(( member(TF, TFs), memberchk(TF, TargetFiles) ))
            ),
            Reach0),
    sort(Reach0, Reach1), group_pairs_by_key(Reach1, Reach),
    findall(F, ( member(C, CallRows), ri_get(C, resolution, '', 'dynamic'),
                 ri_get(C, caller_file, '', F) ), Dyn0), sort(Dyn0, DynFiles),
    findall(Row, (
        ( member(File, TargetFiles), Called = []
        ; member(File-Called, Reach)
        ),
        findall(Reason, ri_impact_reason(File, TargetDefs, TargetFiles, Called, Tests, Reason), Reasons0),
        sort(Reasons0, Reasons), Reasons \== [],
        findall(Sym, ri_impact_symbol(File, TargetDefs, Called, Sym), Syms0),
        sort(Syms0, Syms),
        ( memberchk(File, TargetFiles) -> Conf = 0.85 ; Conf = 0.65 ),
        ( memberchk(File, DynFiles) -> Uncertainty = ['dynamic call goal in file'] ; Uncertainty = [] ),
        Row = json([file-File, symbols-Syms, reasons-Reasons,
                    confidence-Conf, uncertainty-Uncertainty])
    ), Rows0),
    sort(Rows0, Impact0),
    ri_take(Impact0, 120, Impact).

ri_impact_reason(File, TargetDefs, _, _, _, Reason) :-
    member(def(N,A,File,_,_), TargetDefs),
    format(atom(Reason), 'definition:~w/~w', [N,A]).
ri_impact_reason(_, _, _, Called, _, Reason) :-
    member(called(Caller,CN,CA), Called),
    format(atom(Reason), 'calls:~w->~w/~w', [Caller,CN,CA]).
ri_impact_reason(File, _, TargetFiles, _, Tests, test_reference) :-
    member(json([test_file-File, test_function-_, targets-Targets]), Tests),
    member(json([symbol-_, file-TF]), Targets),
    memberchk(TF, TargetFiles).

ri_impact_symbol(File, TargetDefs, _, Sym) :-
    member(def(N,A,File,_,_), TargetDefs),
    format(atom(Sym), '~w/~w', [N,A]).
ri_impact_symbol(_, _, Called, Sym) :-
    member(called(_,CN,CA), Called),
    format(atom(Sym), '~w/~w', [CN,CA]).

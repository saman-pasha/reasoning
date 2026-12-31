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
    findall(D, ( member(_-(Ds-_-_-_), Parts), member(D, Ds) ), Defs0),
    findall(C, ( member(_-(_-Cs-_-_), Parts), member(C, Cs) ), Calls0),
    findall(I, ( member(_-(_-_-Is-_), Parts), member(I, Is) ), Imps0),
    findall(File, ( member(File-(Ds-_-_-_), Parts), Ds \== [] ), Parsed),
    findall(json([file-F, reason-R]), ( member(File-(_-_-_-skipped(R)), Parts), F = File ), BoundedSkip),
    append(LimitSkip, BoundedSkip, SkipRows),
    findall(perr(File,Err), ( member(File-(_-_-_-Err), Parts), Err \== none, \+ Err = skipped(_) ), ParseErrs),
    ri_resolve_calls(Calls0, Defs0, Calls, Refs, DynCalls),
    ri_test_links(Parsed, Defs0, Calls0, Tests),
    ri_impact(Symbols, Defs0, Calls0, Tests, Impact),
    ri_import_rows(Imps0, Imps),
    length(PlFilesAll, NPl), length(Parsed, NParsed), length(Tracked, NTracked),
    length(PlFiles, NPlConsidered),
    length(PyFiles, NPy), length(CFiles, NC), length(OtherFiles, NO),
    ( NPl > 0 -> ParseRatio is NParsed / NPl ; ParseRatio = 1.0 ),
    length(Imps, NImps),
    findall(1, ( member(I, Imps), I = json(_), ri_get(I, resolved, '', R), R \== '' ), ResImps),
    length(ResImps, NResImps),
    ( NImps > 0 -> ImportRatio is NResImps / NImps ; ImportRatio = 1.0 ),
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
    append(['Cocolog clause graph: engine term reader plus goal traversal'], NLList, L1),
    append(L1, DLList, L2),
    findall(FL, ( member(json([file-F, error-E]), ErrRows), format(atom(FL), 'parse error in ~w: ~w', [F,E]) ), ErrLims),
    append(ErrLims, L2, Limitations),
    length(Tests, NTests),
    length(Calls, NCalls),
    ( NImps > 0, NResImps < NImps ->
        UnresImps is NImps - NResImps, format(atom(IL), '~w import directive(s) unresolved to repository files', [UnresImps]) ; IL = '' ),
    findall(IL, ( IL \== '' ), ILList),
    findall(SL, ( member(json([file-SF, reason-SR0]), SkipRows), atom_concat('skipped ', SR0, SR1), format(atom(SL), '~w: ~w', [SF, SR1]) ), SkipLims),
    append(Limitations, ILList, L3), append(L3, SkipLims, Limitations1),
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
    findall(json([symbol-N, arity-A, file-F, line-L, end_line-E,
                  kind-'predicate', qualname-N, signature-Sig]),
            ( member(def(N,A,F,L,E), Defs0),
              format(atom(Sig), '~w/~w', [N,A])
            ),
            DefRows),
    Json = json([tool-'bugyguard-repo-intel', version-1, pass- @(true),
                 analysis-Analysis, confidence-RConf,
                 completeness-Comp,
                 definitions-DefRows, references-Refs,
                 imports-Imps, call_edges-Calls,
                 test_to_code-Tests, impact-Impact,
                 limitations-Limitations1]).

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
    last(Parts, E0),
    downcase_atom(E0, Ext).

%% Bounded lookups: source parsing is capped by file count and file size.
ri_cap_files(L, Max, L, []) :- length(L, N), N =< Max, !.
ri_cap_files(L, Max, Take, Excess) :- length(Take, Max), append(Take, Excess, L).

%% Parse predicate definitions from a text atom (used by structural
%% transformations over the current in-memory file state).
repository_intel_text_definitions(Text, Defs) :-
    atom_string(Text, S),
    atom_codes(Text, Codes),
    ( open_string(S, St) -> true ; throw(error(repository_text_open_failed, _)) ),
    catch(ri_read_terms(St, '<text>', Codes, Defs, _Calls, _Imps, Err), E,
          ( close(St), throw(E) )),
    close(St),
    ( Err == none -> true
    ; throw(error(repository_text_parse_failed(Err), _))
    ).

ri_parse_checked(Repo, F, Defs, Calls, Imps, Err) :-
    atom_concat(Repo, '/', P1), atom_concat(P1, F, Path),
    (   catch(size_file(Path, Size), _, fail), Size > 2000000
    ->  Defs = [], Calls = [], Imps = [], Err = skipped('file_too_large')
    ;   ri_parse_file(Repo, F, Defs, Calls, Imps, Err)
    ).

ri_parse_file(Repo, F, Defs, Calls, Imps, Err) :-
    atom_concat(Repo, '/', P1), atom_concat(P1, F, Path),
    ( open(Path, read, S) -> true ; throw(error(repo_parse_open(F), _)) ),
    catch(read_file_to_codes(Path, Codes), _, Codes = []),
    catch(ri_read_terms(S, F, Codes, Defs, Calls, Imps, Err), E, (close(S), throw(E))),
    close(S).

ri_read_terms(S, F, Codes, Defs, Calls, Imps, Err) :-
    catch(read_term(S, T, [variable_names(_), term_position(TP), subterm_positions(SP)]), E,
          ( format(atom(Emsg), '~q', [E]), T = bad_term(Emsg) )),
    (   T == end_of_file
    ->  Defs = [], Calls = [], Imps = [], Err = none
    ;   T = bad_term(Emsg)
    ->  Defs = [], Calls = [], Imps = [], Err = Emsg
    ;   ri_term_source_span(TP, SP, Codes, L0, L1),
        ri_one_term(F, L0, L1, T, DefsA, CallsA, ImpsA),
        ri_read_terms(S, F, Codes, DefsB, CallsB, ImpsB, Err),
        append(DefsA, DefsB, Defs),
        append(CallsA, CallsB, Calls),
        append(ImpsA, ImpsB, Imps)
    ).

%% Cocolog's line_count lags a consumed newline until the next read, so the
%% span comes from the term's start position plus newlines inside its source
%% range [From, To). This keeps clause line/end_line inclusive and exact.
ri_term_source_span(TP, SP, Codes, Start, End) :-
    (   nonvar(TP), TP = '$stream_position'(_, Start0, _, _), integer(Start0)
    ->  Start = Start0
    ;   Start = 1
    ),
    (   nonvar(SP), SP = term_position(From, To, _, _, _),
        integer(From), integer(To), From >= 0, To >= From
    ->  ri_newlines_range(Codes, From, To, N),
        End is Start + N
    ;   End = Start
    ).

ri_newlines_range(Codes, From, To, N) :-
    ri_newlines_from(Codes, 0, From, To, N).

ri_newlines_from(_, Cur, _, To, 0) :- Cur >= To, !.
ri_newlines_from([], _, _, _, 0) :- !.
ri_newlines_from([C|Cs], Cur, From, To, N) :-
    Cur < To,
    Cur1 is Cur + 1,
    ( Cur >= From, C =:= 10 -> N is N1 + 1 ; N = N1 ),
    ri_newlines_from(Cs, Cur1, From, To, N1).

ri_one_term(_F, _L0, _L1, bad_term(_), [], [], []).
ri_one_term(F, L0, _L1, (:- D), [], [], Imps) :- !, ri_dir_imp(F, L0, D, Imps).
ri_one_term(_F, _L0, _L1, (:- _), [], [], []) :- !.
ri_one_term(F, L0, L1, (Head :- Body), Defs, Calls, []) :- !,
    ri_head(Head, Name, Arity),
    Defs = [def(Name, Arity, F, L0, L1)],
    ri_body_calls(Body, Name, F, L0, Calls).
ri_one_term(F, L0, L1, Head, Defs, [], []) :-
    ri_head(Head, Name, Arity),
    Defs = [def(Name, Arity, F, L0, L1)].
ri_one_term(_, _, _, _, [], [], []).

ri_head(Head, Name, Arity) :-
    nonvar(Head),
    ( Head = _:H, nonvar(H) -> functor(H, Name, Arity)
    ; functor(Head, Name, Arity)
    ),
    atom(Name),
    \+ memberchk(Name, [':-', ',', ';', '->', '*->', '\\+', '|']).

ri_body_calls(Body, Caller, F, Line, Calls) :-
    ri_goals(Body, Goals),
    findall(call(Caller, N, A, F, Line),
            ( member(G, Goals), nonvar(G), functor(G, N, A), atom(N),
              \+ memberchk(N/A, [true/0, fail/0, !/0])
            ),
            Calls0),
    sort(Calls0, Calls).

ri_goals(T, Gs) :- var(T), !, Gs = [].
ri_goals((A,B), Gs) :- !, ri_goals(A,GA), ri_goals(B,GB), append(GA,GB,Gs).
ri_goals((A;B), Gs) :- !, ri_goals(A,GA), ri_goals(B,GB), append(GA,GB,Gs).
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
ri_goals(T, [T]) :- nonvar(T), \+ atom(T), functor(T,N,_), atom(N).

ri_dir_imp(F, L, D, [imp(F,L,Raw,'')]) :-
    ri_dir_spec(D, S),
    ( var(S) -> fail ; true ),
    catch(term_to_atom(S,A), _, A = ''), atom_string(Raw, A).
ri_dir_spec(use_module(S), S).
ri_dir_spec(use_module(S,_), S).
ri_dir_spec(ensure_loaded(S), S).
ri_dir_spec(include(S), S).

ri_import_rows([], []).
ri_import_rows([imp(F,L,Raw,Res)|Rest],
               [json([file-F, line-L, raw-Raw, module-Raw, name-Raw,
                      resolved-Res])|Rows]) :-
    ri_import_rows(Rest, Rows).

ri_resolve_calls([], _, [], [], 0).
ri_resolve_calls([C|Cs], Defs, [CJ|Js], [R|Rs], Dyn) :-
    ri_resolve_one(C, Defs, CJ, R, D0),
    ri_resolve_calls(Cs, Defs, Js, Rs, D1),
    Dyn is D0 + D1.

ri_resolve_one(call(Caller, Name, Arity, File, Line), Defs, CJ, R, Dyn) :-
    format(atom(Sym), '~w/~w', [Name,Arity]),
    ( memberchk(def(Name,Arity,File,_,_), Defs)
    -> Resolution = 'local', DF = File, Dyn = 0
    ; findall(F, member(def(Name,Arity,F,_,_), Defs), Fs), Fs = [DF0|_]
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

ri_test_links(Parsed, Defs, Calls, Tests) :-
    findall(json([test_file-F, test_function-Caller, targets-Targets]),
            ( member(F, Parsed), ri_is_test(F),
              member(call(Caller,_,_,F,_), Calls),
              findall(json([symbol-Sym, file-TF]),
                      ( member(call(Caller2,CN,CA,F,_), Calls),
                        Caller2 == Caller,
                        member(def(CN,CA,TF,_,_), Defs),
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

ri_impact(Symbols, Defs, Calls, Tests, Impact) :-
    findall(def(N,A,F,L,E),
            ( member(def(N,A,F,L,E), Defs),
              ( member(S, Symbols),
                ( S == N ; format(atom(Sym),'~w/~w',[N,A]), S == Sym ) )
            ),
            TargetDefs0),
    sort(TargetDefs0, TargetDefs),
    findall(F, member(def(_,_,F,_,_), TargetDefs), TFiles0), sort(TFiles0, TargetFiles),
    findall(Row, (
        ( member(File, TargetFiles)
        ; member(call(_,CN,CA,File,_), Calls),
          member(def(CN,CA,TF,_,_), Defs), memberchk(TF, TargetFiles),
          \+ memberchk(File, TargetFiles)
        ; member(json([test_file-F|_]), Tests), memberchk(F, TargetFiles), File = F
        ),
        findall(Reason, ri_impact_reason(File, TargetDefs, TargetFiles, Defs, Calls, Tests, Reason), Reasons0),
        sort(Reasons0, Reasons), Reasons \== [],
        findall(Sym, ri_impact_symbol(File, TargetDefs, TargetFiles, Defs, Calls, Sym), Syms0),
        sort(Syms0, Syms),
        ( memberchk(File, TargetFiles) -> Conf = 0.85 ; Conf = 0.65 ),
        ri_uncertainty(File, Calls, Uncertainty),
        Row = json([file-File, symbols-Syms, reasons-Reasons,
                    confidence-Conf, uncertainty-Uncertainty])
    ), Rows0),
    sort(Rows0, Impact0),
    ri_take(Impact0, 120, Impact).

ri_impact_reason(File, TargetDefs, _, _, _, _, Reason) :-
    member(def(N,A,File,_,_), TargetDefs),
    format(atom(Reason), 'definition:~w/~w', [N,A]).
ri_impact_reason(File, _, TargetFiles, Defs, Calls, _, Reason) :-
    member(call(Caller,CN,CA,File,_), Calls),
    member(def(CN,CA,TF,_,_), Defs),
    memberchk(TF, TargetFiles),
    \+ memberchk(File, TargetFiles),
    format(atom(Reason), 'calls:~w->~w/~w', [Caller,CN,CA]).
ri_impact_reason(File, _, TargetFiles, _, _, Tests, test_reference) :-
    member(json([test_file-File, test_function-_, targets-Targets]), Tests),
    member(json([symbol-_, file-TF]), Targets),
    memberchk(TF, TargetFiles).

ri_impact_symbol(File, TargetDefs, _, _, _, Sym) :-
    member(def(N,A,File,_,_), TargetDefs),
    format(atom(Sym), '~w/~w', [N,A]).
ri_impact_symbol(File, _, TargetFiles, Defs, Calls, Sym) :-
    member(call(_,CN,CA,File,_), Calls),
    member(def(CN,CA,TF,_,_), Defs),
    memberchk(TF, TargetFiles),
    \+ memberchk(File, TargetFiles),
    format(atom(Sym), '~w/~w', [CN,CA]).

ri_uncertainty(File, Calls, U) :-
    findall(1, ( member(C, Calls), C = json(_),
                 ri_get(C, caller_file, '', File),
                 ri_get(C, resolution, '', 'dynamic') ), Ones),
    ( Ones == [] -> U = [] ; U = ['dynamic call goal in file'] ).

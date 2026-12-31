%% coding/workflow/knowledge_loop.pl -- typed knowledge acquisition with
%% executable experiments and a persistent provenance ledger.
%%
%%     workflow_knowledge_run(+Spec, +Options, -Report)
%%
%% Spec JSON:
%%   {"request":{"id":"K-1","kind":"fact","question":"..."},
%%    "candidates":[
%%      {"id":"H1","claim":"...","provenance":"model|doc|source",
%%       "source":"...","source_version":"...",
%%       "experiments":[{"name":"check","command":"...","cwd":"optional",
%%                       "expect_exit":0,"expect_contains":"optional"}]}],
%%    "out":"optional","ledger_file":"optional"}
%% The experiment command sees the candidate claim in
%% BUGYGUARD_CLAIM_FILE. Verified candidates become verified facts; failed
%% candidates are preserved as rejected hypotheses in the ledger. No
%% implementation code is accepted from the model here.

:- use_module('coding/workflow/prompt_workflow.pl').
:- use_module(library(reasoning/live)).
:- use_module(library(sha)).
:- use_module(library(json)).
:- use_module(library(os)).
:- use_module(library(process)).

workflow_knowledge_run(Spec, Options, Report) :-
    get_time(T0),
    catch(kn_run(Spec, Options, T0, Report), kn_error(Msg),
          kn_fail_report(Spec, Options, T0, Msg, Report)).

kn_run(Spec, Options, T0, Report) :-
    Spec = json(_),
    wp_json_get(Spec, request, json([]), Req),
    wp_json_get(Req, id, '', RId0), kn_atom(RId0, RId), RId \== '',
    wp_json_get(Req, kind, '', Kind0), kn_atom(Kind0, Kind), Kind \== '',
    wp_json_get(Req, question, '', Q0), kn_atom(Q0, Question),
    wp_json_get(Spec, experiments, [], Shared),
    wp_json_get(Spec, out, '', Out0), wp_opt(Options, out, '', OutOpt0),
    ( Out0 \== '' -> OutRaw = Out0 ; OutOpt0 \== '' -> OutRaw = OutOpt0 ; OutRaw = '' ),
    ( OutRaw == '' -> get_time(Tt), Ti is round(Tt), format(atom(Out), 'coding/workflow/runs/knowledge-~d', [Ti])
    ; kn_abs(OutRaw, Out) ),
    wp_ensure_dir(Out),
    wp_file(Out, 'candidate-files', CandDir),
    wp_ensure_dir(CandDir),
    wp_json_get(Spec, sources, [], Sources0),
    kn_prepare_sources(Sources0, Out, SourceRows),
    kn_choose_candidates(Spec, RId, Kind, Question, SourceRows, Out,
                         Candidates, UsageJson, ModelCalls, ModelRole),
    is_list(Candidates), Candidates \== [],
    wp_json_get(Spec, ledger_file, '', LF0),
    ( LF0 == '' -> wp_file(Out, 'knowledge.jsonl', Ledger)
    ; kn_abs(LF0, Ledger) ),
    ( exists_file(Ledger) -> true ; write_file_from_codes(Ledger, []) ),
    kn_eval_candidates(Candidates, Shared, CandDir, Ledger, RId, Kind, Question,
                       VerRows, RejRows, Appended, Deduped, Rows),
    length(Candidates, N),
    length(VerRows, NV), length(RejRows, NR),
    Pass = true,
    kn_bool(Pass, PassJ),
    Quality = json([pass-PassJ, kind-'knowledge-acquisition',
                    request_id-RId, request_kind-Kind, question-Question,
                    candidates-N, verified_count-NV, rejected_count-NR,
                    verified_facts-VerRows, rejected_hypotheses-RejRows,
                    ledger_file-Ledger, ledger_appended-Appended,
                    ledger_deduplicated-Deduped,
                    provenance-'model/source facts with executable experiments',
                    model_calls-ModelCalls, model_role-ModelRole,
                    source_evidence-SourceRows,
                    model_writes_implementation- @(false),
                    candidates-Rows, error-'']),
    wp_write_json_file(Out, 'report.json', Quality),
    get_time(T1), Sec0 is T1 - T0, Sec is round(Sec0 * 1000) / 1000,
    Report = wp_report(Pass, Quality, UsageJson, knowledge_loop, Sec, Out).

kn_fail_report(Spec, Options, T0, Msg, Report) :-
    wp_json_get(Spec, out, '', Out0), wp_opt(Options, out, '', OutOpt0),
    ( Out0 \== '' -> OutRaw = Out0 ; OutOpt0 \== '' -> OutRaw = OutOpt0 ; OutRaw = '' ),
    ( OutRaw == '' -> Out = '' ; catch(kn_abs(OutRaw, Out), _, Out = '') ),
    ( Out \== '' -> catch(wp_ensure_dir(Out), _, true) ; true ),
    Quality = json([pass- @(false), kind-'knowledge-acquisition', error-Msg]),
    ( Out \== '' -> catch(wp_write_json_file(Out, 'report.json', Quality), _, true) ; true ),
    get_time(T1), Sec0 is T1 - T0, Sec is round(Sec0 * 1000) / 1000,
    Zero = json([calls-0, prompt_tokens-0, completion_tokens-0, seconds-0]),
    Report = wp_report(false, Quality, Zero, knowledge_loop, Sec, Out).

kn_choose_candidates(Spec, RId, Kind, Question, SourceRows, Out,
                     Candidates, UsageJson, ModelCalls, ModelRole) :-
    wp_json_get(Spec, candidates, [], C0),
    (   is_list(C0), C0 \== []
    ->  Candidates = C0,
        UsageJson = json([calls-0, prompt_tokens-0, completion_tokens-0, seconds-0]),
        ModelCalls = 0, ModelRole = none
    ;   wp_json_get(Spec, ask, none, Ask),
        Ask \== none, \+ memberchk(Ask, [false, @(false), off, no]),
        kn_ask_model(RId, Kind, Question, SourceRows, Out,
                     Candidates, UsageJson, ModelCalls, ModelRole)
    ).

kn_prepare_sources([], _, []).
kn_prepare_sources([S|Ss], Out, [Row|Rows]) :-
    kn_one_source(S, Out, Row),
    kn_prepare_sources(Ss, Out, Rows).

kn_one_source(S, Out, Row) :-
    (   S = json(_)
    ->  wp_json_get(S, kind, file, K0), kn_atom(K0, Kind),
        ( Kind == file -> true
        ; throw(kn_error('only file source retrieval is supported') ) ),
        wp_json_get(S, path, '', P0), kn_atom(P0, RawPath),
        wp_json_get(S, label, '', L0), kn_atom(L0, Label)
    ;   kn_atom(S, RawPath), Kind = file, Label = ''
    ),
    RawPath \== '', kn_abs(RawPath, Path), exists_file(Path),
    kn_code_quote(Path, Q),
    format(atom(SizeCmd), 'wc -c < ~w', [Q]), kn_shell(SizeCmd, SizeOut),
    format(atom(HashCmd), 'sha256sum ~w', [Q]), kn_shell(HashCmd, HashOut),
    format(atom(HeadCmd), 'head -c 24000 -- ~w', [Q]), kn_shell(HeadCmd, ContentOut),
    atom_codes(ContentOut, ContentCodes),
    kn_head_atom(ContentCodes, 1600, Excerpt),
    atom_length(ContentOut, ContentChars),
    atom_length(Excerpt, ExChars),
    kn_first_word(HashOut, Hash),
    kn_trim_atom(SizeOut, SizeA), ( catch(atom_number(SizeA, Bytes), _, fail) -> true ; Bytes = 0 ),
    wp_file(Out, 'sources', SrcDir), wp_ensure_dir(SrcDir),
    ( Label == '' -> format(atom(Stored), '~w/source-~w.txt', [SrcDir, Bytes]) ; Stored = '' ),
    ( Stored \== '' -> atom_codes(Excerpt, ExCodes), write_file_from_codes(Stored, ExCodes) ; true ),
    Row = json([kind-file, path-Path, label-Label, bytes-Bytes,
                sha256-Hash, excerpt-Excerpt, excerpt_chars-ExChars,
                read_chars-ContentChars, bounded_24k- @(true)]).

kn_ask_model(RId, Kind, Question, SourceRows, Out,
             Candidates, UsageJson, ModelCalls, ModelRole) :-
    findall(L, ( member(R, SourceRows), R = json(_),
                 wp_json_get(R, path, '', P0), kn_atom(P0, P),
                 wp_json_get(R, excerpt, '', E0), kn_atom(E0, E),
                 format(atom(L), 'SOURCE ~w: ~w', [P, E]) ),
           SourceLines),
    atomic_list_concat(SourceLines, '\n\n', SourcesText),
    format(atom(System),
           'You are a knowledge source for a reasoning system. Supply candidate FACTS only; never write implementation code or patches. Reply with one JSON object {"candidates":[{"claim":"...","provenance":"model","source":"...","source_version":"..."}]}. Each claim must be a testable statement of fact, not source code.',
           []),
    format(atom(User),
           'KNOWLEDGE REQUEST ~w~n~nQUESTION (~w): ~w~n~nSOURCES:~n~w~n~nReply with a short JSON list of candidate factual claims. Reasoning will test each claim by executable experiments and reject contradictions.',
           [RId, Kind, Question, SourcesText]),
    wp_stats(S0), get_time(T0),
    catch(( lv_ask(knowledge, System, User, Reply0), kn_atom(Reply0, Reply) ), _, fail),
    Reply \== '',
    wp_stats(S1), get_time(T1),
    wp_usage(S0, S1, T0, T1, UsageJson, _),
    wp_json_get(UsageJson, calls, 0, ModelCalls), ModelRole = model,
    catch(json_parse(Reply, J), _, fail),
    J = json(_),
    wp_json_get(J, candidates, [], C0),
    is_list(C0), C0 \== [],
    kn_normalize_candidates(C0, 1, Candidates),
    wp_file(Out, 'model-reply.txt', ReplyFile),
    atom_codes(Reply, ReplyCodes), write_file_from_codes(ReplyFile, ReplyCodes).

kn_normalize_candidates([], _, []).
kn_normalize_candidates([C|Cs], I, [Out|Os]) :-
    C = json(_),
    wp_json_get(C, claim, '', Claim0), kn_atom(Claim0, Claim), Claim \== '',
    wp_json_get(C, id, '', Id0), kn_atom(Id0, Id0A),
    ( Id0A == '' -> format(atom(Id), 'H~w', [I]) ; Id = Id0A ),
    wp_json_get(C, provenance, model, Pr0), kn_atom(Pr0, Prov),
    wp_json_get(C, source, 'model:knowledge', S0), kn_atom(S0, Src),
    wp_json_get(C, source_version, '', V0), kn_atom(V0, Ver),
    wp_json_get(C, experiments, [], Exp),
    Out = json([id-Id, claim-Claim, provenance-Prov, source-Src,
                source_version-Ver, experiments-Exp]),
    I1 is I + 1,
    kn_normalize_candidates(Cs, I1, Os).

kn_shell(Cmd, Out) :-
    catch(proc_run(Cmd, 30000, Codes, Exit), _, Exit = 127),
    ( Exit =:= 0, atom_codes(A, Codes), kn_trim_atom(A, Out) -> true ; Out = '' ).
kn_first_word(A, W) :-
    catch(( atom_codes(A, Cs), kn_until_space(Cs, Ws), atom_codes(W, Ws) ), _, fail), !,
    W \== ''.
kn_first_word(_, '').
kn_until_space([], []).
kn_until_space([C|Cs], Out) :- ( memberchk(C, [32, 10, 13, 9]) -> Out = [] ; Out = [C|Rest], kn_until_space(Cs, Rest) ).
kn_trim_atom(A, T) :-
    ( catch(( atom_string(A, S), split_string(S, "", " \t\r\n", [T0]), atom_string(T, T0) ), _, fail)
    -> true ; T = A ).
kn_head_atom(Codes, Max, Atom) :-
    length(Codes, N),
    ( N =< Max -> TakeCodes = Codes ; length(TakeCodes, Max), append(TakeCodes, _, Codes) ),
    atom_codes(A0, TakeCodes),
    ( catch(( atom_string(A0, S), split_string(S, "", " \t\r\n", [T0]), atom_string(Atom, T0) ), _, fail)
    -> true ; Atom = A0 ).

kn_eval_candidates([], _, _, _, _, _, _, [], [], 0, 0, []).
kn_eval_candidates([C|Cs], Shared, CandDir, Ledger, RId, Kind, Question,
                   Ver, Rej, App, Ded, [Row|Rows]) :-
    C = json(_),
    wp_json_get(C, id, 'H', Id0), kn_atom(Id0, Id),
    wp_json_get(C, claim, '', Claim0), kn_atom(Claim0, Claim), Claim \== '',
    wp_json_get(C, provenance, model, Prov0), kn_atom(Prov0, Prov),
    wp_json_get(C, source, '', Src0), kn_atom(Src0, Src),
    wp_json_get(C, source_version, '', SVer0), kn_atom(SVer0, SVer),
    wp_json_get(C, experiments, [], Exp0),
    ( Exp0 == [] -> Experiments = Shared ; Experiments = Exp0 ),
    Experiments \== [],
    atom_concat(CandDir, '/', CD1), atom_concat(CD1, Id, ClaimFile),
    atom_concat(Claim, '\n', ClaimText),
    atom_codes(ClaimText, ClaimCodes), write_file_from_codes(ClaimFile, ClaimCodes),
    kn_run_experiments(Experiments, ClaimFile, ExpRows, ExpPass),
    ( ExpPass == true -> Status = verified ; Status = rejected ),
    get_time(Now), Ti is round(Now * 1000),
    Entry = json([request_id-RId, request_kind-Kind, question-Question,
                  candidate_id-Id, claim-Claim, provenance-Prov,
                  source-Src, source_version-SVer, status-Status,
                  experiments-ExpRows, recorded_ms-Ti]),
    (   kn_ledger_has(Ledger, RId, Claim, Status)
    ->  AppendedHere = false, DedupedHere = true
    ;   json_codes(Entry, ECodes), append(ECodes, [10], ENew),
        append_file_from_codes(Ledger, ENew),
        AppendedHere = true, DedupedHere = false
    ),
    ( Status == verified ->
        Ver = [json([candidate_id-Id, claim-Claim, provenance-Prov,
                     source-Src, source_version-SVer, experiments-ExpRows])|Ver1]
    ;   Ver = Ver1,
        Rej = [json([candidate_id-Id, claim-Claim, provenance-Prov,
                     source-Src, source_version-SVer, experiments-ExpRows])|Rej1]
    ),
    ( Status == verified -> Rej = Rej1 ; Ver = Ver1 ),
    kn_eval_candidates(Cs, Shared, CandDir, Ledger, RId, Kind, Question,
                       Ver1, Rej1, App1, Ded1, Rows),
    add_flag(AppendedHere, App1, App),
    add_flag(DedupedHere, Ded1, Ded),
    ( Status == verified -> IsVer = true ; IsVer = false ),
    kn_bool(IsVer, StatusJ),
    Row = json([candidate_id-Id, status-Status, pass-StatusJ, claim-Claim,
                provenance-Prov, source-Src, source_version-SVer,
                experiments-ExpRows, appended-AppendedHere,
                deduplicated-DedupedHere]).

kn_run_experiments([], _, [], true).
kn_run_experiments([E|Es], ClaimFile, [Row|Rows], Pass) :-
    E = json(_),
    wp_json_get(E, name, check, N0), kn_atom(N0, Name),
    wp_json_get(E, command, '', Cmd0), kn_atom(Cmd0, Cmd), Cmd \== '',
    wp_json_get(E, cwd, '', D0), kn_atom(D0, Dir0),
    ( Dir0 == '' -> Dir = '.' ; kn_abs(Dir0, Dir) ),
    wp_json_get(E, expect_exit, 0, Exp0), ( integer(Exp0) -> Exp = Exp0 ; Exp = 0 ),
    wp_json_get(E, expect_contains, none, C0),
    kn_code_quote(Dir, QDir), kn_code_quote(ClaimFile, QClaim),
    format(atom(Full), '( cd ~w && export BUGYGUARD_CLAIM_FILE=~w && ~w ) 2>&1',
           [QDir, QClaim, Cmd]),
    catch(proc_run(Full, 120000, Codes, Exit0), _, Exit0 = 127),
    ( integer(Exit0) -> Exit = Exit0 ; Exit = 127 ),
    kn_tail_atom(Codes, 500, Tail),
    ( Exit =:= Exp -> ExitPass = true ; ExitPass = false ),
    (   C0 == none -> ContainsPass = true
    ;   kn_atom(C0, Needle),
        ( sub_atom(Tail, _, _, _, Needle) -> ContainsPass = true ; ContainsPass = false )
    ),
    ( ExitPass == true, ContainsPass == true -> RowPass = true ; RowPass = false ),
    kn_bool(RowPass, RowPassJ),
    Row = json([name-Name, command-Cmd, dir-Dir, expect_exit-Exp,
                exit-Exit, pass-RowPassJ, log_tail-Tail]),
    kn_run_experiments(Es, ClaimFile, Rows, RestPass),
    ( RowPass == true, RestPass == true -> Pass = true ; Pass = false ).

kn_ledger_has(File, RId, Claim, Status) :-
    catch(read_file_to_codes(File, Codes), _, fail),
    atom_codes(Text, Codes),
    atom_string(Text, S),
    split_string(S, "\n", "\r", Lines0),
    findall(A, ( member(X, Lines0), atom_string(A, X), A \== '' ), Lines),
    member(Line, Lines),
    catch(json_parse(Line, J), _, fail),
    J = json(_),
    wp_json_get(J, request_id, '', RId0), kn_atom(RId0, RId1), RId1 == RId,
    wp_json_get(J, claim, '', C0), kn_atom(C0, C1), C1 == Claim,
    wp_json_get(J, status, '', St0), kn_atom(St0, St1), St1 == Status, !.

kn_bool(true, @(true)) :- !.
kn_bool(false, @(false)) :- !.
kn_bool(X, X).
add_flag(true, N, M) :- M is N + 1.
add_flag(false, N, N).

kn_tail_atom(Codes, Max, Atom) :-
    length(Codes, N),
    ( N =< Max -> TailCodes = Codes
    ; Skip is N - Max, length(Pre, Skip), append(Pre, TailCodes, Codes) ),
    atom_codes(A0, TailCodes),
    ( catch(( atom_string(A0, S), split_string(S, "", " \t\r\n", [T0]), atom_string(Atom, T0) ), _, fail)
    -> true ; Atom = A0 ).

kn_atom_list([], []).
kn_atom_list([X|Xs], [A|As]) :- kn_atom(X, A), kn_atom_list(Xs, As).

kn_atom(X, A) :-
    ( atom(X) -> A = X ; string(X) -> atom_string(A, X) ; format(atom(A), '~w', [X]) ).
kn_abs(P, A) :-
    ( sub_atom(P, 0, 1, _, '/') -> A = P
    ; working_directory(Cwd, Cwd),
      ( Cwd == '/' -> atom_concat('/', P, A) ; atom_concat(Cwd, '/', C1), atom_concat(C1, P, A) )
    ).
kn_code_quote(A, Q) :- codegen_shell_quote(A, Q).
kn_error_text(kn_error(M), M) :- !.
kn_error_text(E, M) :- format(atom(M), '~q', [E]).

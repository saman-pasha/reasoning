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
    wp_json_get(Spec, candidates, [], Candidates),
    is_list(Candidates), Candidates \== [],
    wp_json_get(Spec, experiments, [], Shared),
    wp_json_get(Spec, out, '', Out0), wp_opt(Options, out, '', OutOpt0),
    ( Out0 \== '' -> OutRaw = Out0 ; OutOpt0 \== '' -> OutRaw = OutOpt0 ; OutRaw = '' ),
    ( OutRaw == '' -> get_time(Tt), Ti is round(Tt), format(atom(Out), 'coding/workflow/runs/knowledge-~d', [Ti])
    ; kn_abs(OutRaw, Out) ),
    wp_ensure_dir(Out),
    wp_file(Out, 'candidate-files', CandDir),
    wp_ensure_dir(CandDir),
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
                    provenance-'supplied/model-claims-with-executable-experiments',
                    model_writes_implementation- @(false),
                    candidates-Rows, error-'']),
    wp_write_json_file(Out, 'report.json', Quality),
    get_time(T1), Sec0 is T1 - T0, Sec is round(Sec0 * 1000) / 1000,
    Zero = json([calls-0, prompt_tokens-0, completion_tokens-0, seconds-0]),
    Report = wp_report(Pass, Quality, Zero, knowledge_loop, Sec, Out).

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

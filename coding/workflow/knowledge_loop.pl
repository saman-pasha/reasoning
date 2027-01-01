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
%% candidates are preserved as rejected hypotheses in the ledger. An
%% experiment that cannot run says nothing about its claim: the claim is
%% untested, the ledger has no row for it, and the run does not pass.
%%
%% With no candidates, "ask": true asks the model for claims. It supplies
%% their text alone: the experiments are the spec's own ("experiments" beside
%% "request"), and nothing of the reply is run, names a file or says what
%% supports a claim. No implementation code is accepted from the model here.

:- use_module('coding/workflow/prompt_workflow.pl').
:- use_module(library(reasoning/live)).
:- use_module(library(sha)).
:- use_module(library(json)).
:- use_module(library(os)).
:- use_module(library(process)).

%% Every run has a report: where it cannot begin or go on, the reason is its
%% error. In a directory that is refused nothing is written, and its name is ''.
workflow_knowledge_run(Spec, Options, Report) :-
    get_time(T0),
    nb_setval('$kn_usage', none),
    kn_out(Spec, Options, Out),
    (   catch(( wp_own_out(Out, '', ['report.json']),
                kn_run(Spec, Out, T0, Report0) ), E,
              ( kn_error_text(E, Msg), wp_out_for(E, Out, Place),
                kn_fail_report(Place, T0, Msg, Report0) ))
    ->  Report = Report0
    ;   kn_fail_report(Out, T0, 'the knowledge run failed without a result', Report)
    ).

kn_need(Goal, _) :- call(Goal), !.
kn_need(_, Msg) :- throw(kn_error(Msg)).

kn_refuse(Format, Args) :- format(atom(Msg), Format, Args), throw(kn_error(Msg)).

%% The caller's directory, the spec's, or a new one; absolute, as the
%% experiments run in other directories.
kn_out(Spec, Options, Out) :-
    wp_opt(Options, out, '', Opt0), kn_atom(Opt0, Opt),
    kn_field(Spec, out, '', Own),
    ( member(Raw, [Opt, Own]), Raw \== '' -> kn_abs(Raw, Out) ; wp_runs_dir(knowledge, Out) ).

kn_run(Spec, Out, T0, Report) :-
    kn_need(Spec = json(_), 'the spec must be a JSON object'),
    wp_json_get(Spec, request, json([]), Req),
    kn_field(Req, id, '', RId), kn_need(RId \== '', 'the request has no id'),
    kn_field(Req, kind, '', Kind), kn_need(Kind \== '', 'the request has no kind'),
    kn_field(Req, question, '', Question),
    wp_json_get(Spec, experiments, [], Shared),
    wp_ensure_dir(Out),
    kn_need(exists_directory(Out), 'the output directory cannot be made'),
    wp_file(Out, 'candidate-files', CandDir),
    wp_ensure_dir(CandDir),
    wp_json_get(Spec, sources, [], Sources0),
    kn_need(is_list(Sources0), 'sources must be a list'),
    kn_prepare_sources(Sources0, 1, Out, SourceRows),
    kn_choose_candidates(Spec, Shared, RId, Kind, Question, SourceRows, Out,
                         Candidates, UsageJson, ModelCalls, ModelRole),
    kn_check_candidates(Candidates, Shared),
    kn_field(Spec, ledger_file, '', LF0),
    ( LF0 == '' -> wp_file(Out, 'knowledge.jsonl', Ledger)
    ; kn_abs(LF0, Ledger), wp_ensure_parent_dir(Ledger) ),
    kn_need(( exists_file(Ledger) ; write_file_from_codes(Ledger, []) ), 'the ledger cannot be written'),
    kn_eval_candidates(Candidates, 1, Shared, CandDir, Ledger, RId, Kind, Question,
                       VerRows, RejRows, Appended, Deduped, Rows),
    length(Candidates, N),
    length(VerRows, NV), length(RejRows, NR), NU is N - NV - NR,
    (   member(Un, Rows), wp_json_get(Un, status, '', untested)
    ->  Pass = false, kn_why_untested(Un, Error)
    ;   Pass = true, Error = ''
    ),
    kn_bool(Pass, PassJ),
    Quality = json([pass-PassJ, kind-'knowledge-acquisition',
                    request_id-RId, request_kind-Kind, question-Question,
                    candidate_count-N, verified_count-NV, rejected_count-NR,
                    untested_count-NU,
                    verified_facts-VerRows, rejected_hypotheses-RejRows,
                    ledger_file-Ledger, ledger_appended-Appended,
                    ledger_deduplicated-Deduped,
                    provenance-'model/source facts with executable experiments',
                    model_calls-ModelCalls, model_role-ModelRole,
                    source_evidence-SourceRows,
                    model_writes_implementation- @(false),
                    candidates-Rows, error-Error]),
    kn_need(wp_write_json_file(Out, 'report.json', Quality), 'the report cannot be written in the output directory'),
    get_time(T1), Sec0 is T1 - T0, Sec is round(Sec0 * 1000) / 1000,
    Report = wp_report(Pass, Quality, UsageJson, knowledge_loop, Sec, Out).

%% The calls that a run has paid for before it fails are in its usage.
kn_fail_report(Out, T0, Msg, Report) :-
    ( catch(nb_getval('$kn_usage', Usage0), _, fail), Usage0 = json(_) -> Usage = Usage0
    ; Usage = json([calls-0, prompt_tokens-0, completion_tokens-0, seconds-0]) ),
    wp_json_get(Usage, calls, 0, Calls),
    Quality = json([pass- @(false), kind-'knowledge-acquisition', model_calls-Calls, error-Msg]),
    ( Out \== '', catch(( wp_ensure_dir(Out), wp_write_json_file(Out, 'report.json', Quality) ), _, true) -> true ; true ),
    get_time(T1), Sec0 is T1 - T0, Sec is round(Sec0 * 1000) / 1000,
    Report = wp_report(false, Quality, Usage, knowledge_loop, Sec, Out).

kn_choose_candidates(Spec, Shared, RId, Kind, Question, SourceRows, Out,
                     Candidates, UsageJson, ModelCalls, ModelRole) :-
    wp_json_get(Spec, candidates, [], C0),
    kn_need(( is_list(C0) ; C0 == @(null) ), 'candidates must be a list'),
    (   C0 = [_|_]
    ->  Candidates = C0,
        UsageJson = json([calls-0, prompt_tokens-0, completion_tokens-0, seconds-0]),
        ModelCalls = 0, ModelRole = none
    ;   wp_switch(Spec, ask, false, Ask),
        kn_need(Ask == true, 'no candidates are given, and "ask" is not set'),
        kn_need(Shared \== [],
                'a claim of the model is tested by the experiments of the spec, and it has none'),
        kn_check_experiments(Shared, 'the spec'),
        kn_ask_model(RId, Kind, Question, SourceRows, Out,
                     Candidates, UsageJson, ModelCalls, ModelRole)
    ).

%% Each candidate can be tested, or none is: a run that stops half way leaves
%% rows in the ledger that no report names.
kn_check_candidates(Candidates, Shared) :-
    forall(nth1(I, Candidates, C),
           ( ( kn_claim(C, _) -> true
             ; kn_refuse('candidate ~d has no claim', [I]) ),
             kn_experiments(C, Shared, Es),
             format(atom(Who), 'candidate ~d', [I]),
             ( Es \== [] -> true ; kn_refuse('~w has no experiment', [Who]) ),
             kn_check_experiments(Es, Who) )).

%% A claim is a text; written out, an object would be a fact that nobody claims.
kn_claim(json(Ps), Claim) :-
    memberchk(claim-C, Ps), ( atom(C) ; string(C) ; number(C) ), !, kn_atom(C, Claim), Claim \== ''.

%% A command of blanks is none: the shell says of it that it passed.
kn_check_experiments(Es, Who) :-
    (   is_list(Es), forall(member(E, Es), ( E = json(_), kn_field(E, command, '', Cmd), \+ wp_blank(Cmd) )) -> true
    ;   kn_refuse('an experiment of ~w has no command', [Who])
    ),
    ( forall(member(E1, Es), kn_expected_exit(E1, _)) -> true
    ; kn_refuse('an expect_exit of ~w is no exit status', [Who]) ),
    ( forall(( member(json(Ps), Es), memberchk(expect_contains-N, Ps) ), ( atom(N) ; string(N) ; number(N) ; N == @(null) )) -> true
    ; kn_refuse('an expect_contains of ~w is no text', [Who]) ).

kn_expected_exit(E, Exit) :-
    kn_field(E, expect_exit, 0, X),
    ( integer(X) -> Exit = X ; catch(atom_number(X, Exit), _, fail), integer(Exit) ),
    Exit >= 0, Exit =< 255.

kn_experiments(C, Shared, Experiments) :-
    wp_json_get(C, experiments, [], Own),
    ( memberchk(Own, [[], @(null)]) -> Experiments = Shared ; Experiments = Own ).

kn_why_untested(Row, Error) :-
    wp_json_get(Row, candidate_id, '', Id), wp_json_get(Row, experiments, [], Es),
    once(( member(E, Es), wp_json_get(E, ran, @(true), @(false)) )),
    wp_json_get(E, name, '', Name), wp_json_get(E, exit, 127, Exit), wp_json_get(E, log_tail, '', Tail),
    format(atom(Error), 'the experiment ~w of ~w does not run, or not to its end: exit ~w ~w', [Name, Id, Exit, Tail]).

kn_prepare_sources([], _, _, []).
kn_prepare_sources([S|Ss], I, Out, [Row|Rows]) :-
    kn_one_source(S, I, Out, Row),
    I1 is I + 1,
    kn_prepare_sources(Ss, I1, Out, Rows).

kn_one_source(S, I, Out, Row) :-
    (   S = json(_)
    ->  kn_field(S, kind, file, Kind),
        ( Kind == file -> true
        ; throw(kn_error('only file source retrieval is supported') ) ),
        kn_field(S, path, '', RawPath), kn_field(S, label, '', Label)
    ;   kn_atom(S, RawPath), Label = ''
    ),
    ( RawPath \== '', kn_abs(RawPath, Path), wp_file_sha256(Path, Hash) -> true
    ; kn_refuse('the source ~w is no file that can be read', [RawPath]) ),
    kn_code_quote(Path, Q),
    format(atom(SizeCmd), 'wc -c < ~w', [Q]), kn_shell(SizeCmd, SizeOut),
    format(atom(HeadCmd), 'head -c 24000 -- ~w', [Q]), kn_shell(HeadCmd, ContentOut),
    atom_codes(ContentOut, ContentCodes),
    kn_head_atom(ContentCodes, 1600, Excerpt),
    atom_length(ContentOut, ContentChars),
    atom_length(Excerpt, ExChars),
    kn_trim_atom(SizeOut, SizeA), ( catch(atom_number(SizeA, Bytes), _, fail) -> true ; Bytes = 0 ),
    wp_file(Out, 'sources', SrcDir), wp_ensure_dir(SrcDir),
    format(atom(Stored), '~w/source-~d.txt', [SrcDir, I]),
    atom_codes(Excerpt, ExCodes),
    kn_need(write_file_from_codes(Stored, ExCodes), 'the output directory cannot be written'),
    Row = json([kind-file, path-Path, label-Label, stored-Stored, bytes-Bytes,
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
           'KNOWLEDGE REQUEST ~w~n~nQUESTION (~w): ~w~n~nSOURCES:~n~w~n~nReply with the JSON object of candidate factual claims, a short list. Reasoning will test each claim by executable experiments and reject contradictions.',
           [RId, Kind, Question, SourcesText]),
    wp_stats(S0), get_time(T0),
    ( catch(( lv_ask(knowledge, System, User, Reply0), kn_atom(Reply0, Reply) ), _, fail) -> true ; Reply = '' ),
    wp_stats(S1), get_time(T1),
    wp_usage(S0, S1, T0, T1, UsageJson, _),
    nb_setval('$kn_usage', UsageJson),
    wp_json_get(UsageJson, calls, 0, ModelCalls), ModelRole = model,
    kn_need(Reply \== '', 'the model gives no reply'),
    wp_file(Out, 'model-reply.txt', ReplyFile),
    atom_codes(Reply, ReplyCodes),
    kn_need(write_file_from_codes(ReplyFile, ReplyCodes), 'the output directory cannot be written'),
    kn_need(( kn_reply_candidates(Reply, C0), kn_normalize_candidates(C0, 1, Candidates), Candidates \== [] ),
            'the reply of the model has no candidates that can be read (model-reply.txt)').

%% The object that the prompt asks for, in a code fence or not, or its list
%% alone.
kn_reply_candidates(Reply, Cs) :-
    (   catch(lv_json(Reply, J), _, fail), J = json(_), wp_json_get(J, candidates, [], Cs0), Cs0 = [_|_]
    ->  Cs = Cs0
    ;   once(sub_atom(Reply, B, 1, _, '[')),
        findall(E, sub_atom(Reply, E, 1, _, ']'), Es), max_list(Es, E0), L is E0 - B + 1,
        sub_atom(Reply, B, L, _, Inner), lv_loose_parse(Inner, Cs)
    ),
    is_list(Cs).

%% Only the claim's text and what the model names as its source are taken:
%% the id is the tool's, the claim is the model's whatever it says itself,
%% and the experiments are the caller's. A row with no claim is passed by: the
%% others are paid for.
kn_normalize_candidates([], _, []).
kn_normalize_candidates([C|Cs], I, Os) :-
    (   kn_claim(C, Claim)
    ->  format(atom(Id), 'H~w', [I]),
        kn_field(C, source, 'model:knowledge', Src),
        kn_field(C, source_version, '', Ver),
        Os = [json([id-Id, claim-Claim, provenance-model, source-Src,
                    source_version-Ver, experiments-[]])|Os1],
        I1 is I + 1
    ;   Os = Os1, I1 = I
    ),
    kn_normalize_candidates(Cs, I1, Os1).

kn_shell(Cmd, Out) :-
    catch(proc_run(Cmd, 30000, Codes, Exit), _, Exit = 127),
    ( Exit =:= 0, atom_codes(A, Codes), kn_trim_atom(A, Out) -> true ; Out = '' ).
kn_trim_atom(A, T) :-
    ( catch(( atom_string(A, S), split_string(S, "", " \t\r\n", [T0]), atom_string(T, T0) ), _, fail)
    -> true ; T = A ).
kn_head_atom(Codes, Max, Atom) :-
    length(Codes, N),
    ( N =< Max -> TakeCodes0 = Codes ; length(TakeCodes0, Max), append(TakeCodes0, _, Codes) ),
    wp_text_codes(TakeCodes0, TakeCodes),
    atom_codes(A0, TakeCodes),
    ( catch(( atom_string(A0, S), split_string(S, "", " \t\r\n", [T0]), atom_string(Atom, T0) ), _, fail)
    -> true ; Atom = A0 ).

%% The run names each claim's file: an id is a text of the spec.
kn_eval_candidates([], _, _, _, _, _, _, _, [], [], 0, 0, []).
kn_eval_candidates([C|Cs], I, Shared, CandDir, Ledger, RId, Kind, Question,
                   Ver, Rej, App, Ded, [Row|Rows]) :-
    kn_field(C, id, 'H', Id), kn_field(C, claim, '', Claim),
    kn_field(C, provenance, model, Prov),
    kn_field(C, source, '', Src), kn_field(C, source_version, '', SVer),
    kn_experiments(C, Shared, Experiments),
    format(atom(ClaimFile), '~w/claim-~d.txt', [CandDir, I]),
    atom_concat(Claim, '\n', ClaimText),
    atom_codes(ClaimText, ClaimCodes),
    kn_need(write_file_from_codes(ClaimFile, ClaimCodes), 'the output directory cannot be written'),
    kn_run_experiments(Experiments, ClaimFile, ExpRows),
    kn_status(ExpRows, Status),
    get_time(Now), Ti is round(Now * 1000),
    Entry = json([request_id-RId, request_kind-Kind, question-Question,
                  candidate_id-Id, claim-Claim, provenance-Prov,
                  source-Src, source_version-SVer, status-Status,
                  experiments-ExpRows, recorded_ms-Ti]),
    (   Status == untested
    ->  AppendedHere = false, DedupedHere = false
    ;   kn_ledger_has(Ledger, RId, Claim, Prov-Src, ExpRows, SVer, Status)
    ->  AppendedHere = false, DedupedHere = true
    ;   json_codes(Entry, ECodes), append(ECodes, [10], ENew0),
        ( kn_ends_open(Ledger) -> ENew = [10|ENew0] ; ENew = ENew0 ),
        kn_need(append_file_from_codes(Ledger, ENew), 'the ledger cannot be written'),
        AppendedHere = true, DedupedHere = false
    ),
    Fact = json([candidate_id-Id, claim-Claim, provenance-Prov,
                 source-Src, source_version-SVer, experiments-ExpRows]),
    ( Status == verified -> Ver = [Fact|Ver1] ; Ver = Ver1 ),
    ( Status == rejected -> Rej = [Fact|Rej1] ; Rej = Rej1 ),
    I1 is I + 1,
    kn_eval_candidates(Cs, I1, Shared, CandDir, Ledger, RId, Kind, Question,
                       Ver1, Rej1, App1, Ded1, Rows),
    add_flag(AppendedHere, App1, App),
    add_flag(DedupedHere, Ded1, Ded),
    ( Status == verified -> IsVer = true ; IsVer = false ),
    kn_bool(IsVer, StatusJ),
    Row = json([candidate_id-Id, status-Status, pass-StatusJ, claim-Claim,
                provenance-Prov, source-Src, source_version-SVer,
                experiments-ExpRows, appended-AppendedHere,
                deduplicated-DedupedHere]).

kn_run_experiments([], _, []).
kn_run_experiments([E|Es], ClaimFile, [Row|Rows]) :-
    kn_field(E, name, check, Name), kn_field(E, command, '', Cmd),
    kn_field(E, cwd, '', Dir0),
    ( Dir0 == '' -> Dir = '.' ; kn_abs(Dir0, Dir) ),
    kn_expected_exit(E, Exp),
    kn_code_quote(Dir, QDir), kn_code_quote(ClaimFile, QClaim),
    wp_closed_cmd(Cmd, Closed),
    (   exists_directory(Dir)
    ->  format(atom(Full), '( cd ~w && export BUGYGUARD_CLAIM_FILE=~w && ~w ) 2>&1',
               [QDir, QClaim, Closed]),
        catch(proc_run(Full, 120000, Codes, Exit0), _, ( Codes = [], Exit0 = 127 ))
    ;   format(codes(Codes), 'no such directory: ~w', [Dir]), Exit0 = 127
    ),
    ( integer(Exit0) -> Exit = Exit0 ; Exit = 127 ),
    kn_tail_atom(Codes, 500, Tail),
    ( Exit =:= Exp -> ExitPass = true ; ExitPass = false ),
    kn_field(E, expect_contains, '', Needle),
    (   Needle \== ''
    ->  kn_text(Codes, Whole), Contains = [expect_contains-Needle],
        ( sub_atom(Whole, _, _, _, Needle) -> ContainsPass = true ; ContainsPass = false )
    ;   ContainsPass = true, Contains = []
    ),
    ( ExitPass == true, ContainsPass == true -> RowPass = true ; RowPass = false ),
    ( Exit =\= Exp, memberchk(Exit, [124, 126, 127]) -> Ran = false ; Ran = true ),
    kn_bool(RowPass, RowPassJ), kn_bool(Ran, RanJ),
    append([name-Name, command-Cmd, dir-Dir, expect_exit-Exp|Contains],
           [exit-Exit, ran-RanJ, pass-RowPassJ, log_tail-Tail], RowFields),
    Row = json(RowFields),
    kn_run_experiments(Es, ClaimFile, Rows).

%% One experiment that ran against the claim rejects it. Where one did not
%% run (no such program, or its time was over), the rest verifies nothing.
kn_status(Rows, Status) :-
    (   member(R, Rows), wp_json_get(R, pass, @(false), @(false)), wp_json_get(R, ran, @(true), @(true))
    ->  Status = rejected
    ;   member(R, Rows), wp_json_get(R, pass, @(false), @(false))
    ->  Status = untested
    ;   Status = verified
    ).

%% An atom ends at a NUL byte: an output goes on after it.
kn_text(Codes, Text) :-
    ( memberchk(0, Codes) -> findall(C, ( member(C, Codes), C =\= 0 ), Cs) ; Cs = Codes ),
    atom_codes(Text, Cs).

%% kn_ledger_has(...): the row says nothing new. Of the rows of the claim with
%% the same experiments the last one has this status, and the last one with
%% this source has it at this version: so their last row is always the verdict
%% of the last test. One claim under other experiments has rows of its own.
kn_ledger_has(File, RId, Claim, From, ExpRows, Ver, Status) :-
    kn_tests(ExpRows, Tests),
    catch(read_file_to_codes(File, Codes), _, fail),
    atom_codes(Text, Codes),
    atomic_list_concat(Lines, '\n', Text),
    findall(row(F, V, St),
            ( member(Line, Lines), Line \== '',
              catch(json_parse(Line, J), _, fail), J = json(_),
              kn_field(J, request_id, '', RId), kn_field(J, claim, '', Claim),
              wp_json_get(J, experiments, [], Es), is_list(Es), kn_tests(Es, Tests),
              kn_field(J, provenance, '', P), kn_field(J, source, '', S), F = P-S,
              kn_field(J, source_version, '', V), kn_field(J, status, '', St) ),
            Rows),
    last(Rows, row(_, _, Status)),
    findall(V1-St1, member(row(From, V1, St1), Rows), Own),
    last(Own, Ver-Status).

%% What tests a claim: the command, where it runs and what it must give.
kn_tests(Rows, Tests) :-
    findall(t(C, D, X, N),
            ( member(R, Rows), kn_field(R, command, '', C), kn_field(R, dir, '', D),
              kn_field(R, expect_exit, '', X), kn_field(R, expect_contains, '', N) ),
            Tests).

%% A last line with no newline is a row that was cut: the next one begins after it.
kn_ends_open(File) :-
    catch(read_file_to_codes(File, Codes), _, fail),
    last(Codes, C), C =\= 10.

kn_bool(true, @(true)) :- !.
kn_bool(false, @(false)) :- !.
kn_bool(X, X).
add_flag(true, N, M) :- M is N + 1.
add_flag(false, N, N).

kn_tail_atom(Codes, Max, Atom) :-
    wp_tail_codes(Codes, Max, TailCodes),
    atom_codes(A0, TailCodes),
    ( catch(( atom_string(A0, S), split_string(S, "", " \t\r\n", [T0]), atom_string(Atom, T0) ), _, fail)
    -> true ; Atom = A0 ).

kn_atom_list([], []).
kn_atom_list([X|Xs], [A|As]) :- kn_atom(X, A), kn_atom_list(Xs, As).

kn_atom(X, A) :-
    ( atom(X) -> A = X ; string(X) -> atom_string(A, X) ; format(atom(A), '~w', [X]) ).
%% A field as a text, the default where it is null or not there.
kn_field(Json, Key, Default, Text) :-
    (   Json = json(Ps), memberchk(Key-V, Ps), V \== @(null) -> kn_atom(V, Text0)
    ;   Text0 = Default
    ),
    Text = Text0.
kn_abs(P, A) :-
    ( sub_atom(P, 0, 1, _, '/') -> A = P
    ; working_directory(Cwd, Cwd),
      ( Cwd == '/' -> atom_concat('/', P, A) ; atom_concat(Cwd, '/', C1), atom_concat(C1, P, A) )
    ).
kn_code_quote(A, Q) :- codegen_shell_quote(A, Q).
kn_error_text(kn_error(M), M) :- !.
kn_error_text(wp_bad_switch(M), M) :- !.
kn_error_text(wp_bad_paths(M), M) :- !.
kn_error_text(E, M) :- format(atom(M), '~q', [E]).

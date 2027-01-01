%% coding/workflow/workflow.pl -- GENERAL REASONING WORKFLOW (Cocolog)
%%
%% Domain-agnostic six-stage workflow. Any problem/question is a domain
%% module Mod implementing the hooks documented in README.md:
%%
%%   domain_id/1, question/1,
%%   initial_state/2, reference_initial/2, serialize_state/2,
%%   obligation_docs/2, violations/3,
%%   operation_names/2, operation/5, reference_operation/5,
%%   observe/2, reference_observe/2,
%%   generate_trace/4, scripted_traces/2, transition_docs/2,
%%   knowledge_schema/1, knowledge_prompt/1, validate_knowledge/2,
%%   seed_knowledge/1, repair/3, repaired_operation/5.
%%
%% Stages:
%%   1 knowledge acquisition   (model as knowledge base, JSON validated,
%%                              repaired with exact faults; or seed facts)
%%   2 formal representation   (state, obligations, transitions)
%%   3 transformation construction (operations and reference operations)
%%   4 proof obligations       (every operation preserves every obligation)
%%   5 execution vs reference  (same traces, observe outputs compared)
%%   6 counterexample analysis (preserve failing state/trace; repair; replay)
%%
%%     workflow_run(+Mod, +Options, -Report)
%% Options: out(Dir), repairs(N), proof_seeds(List), exec_seeds(List),
%%          steps(N), knowledge_attempts(N)

:- use_module(library(json)).
:- use_module(library(os)).
:- use_module(library(reasoning/live)).

wf_opt(Options, Key, Default, Value) :-
    (   memberchk(Key-Value, Options) -> true
    ;   member(Term, Options), Term =.. [Key, Value] -> true
    ;   Value = Default
    ).

%% Domains share ONE Cocolog namespace (modules do not isolate clauses in
%% Cocolog), so every hook takes the domain atom as its FIRST argument:
%%     hook(Domain, ...).  wf_call adds that argument.
%% A hook that fails is an error with its name: a failure would end the whole
%% run with no report and no reason.
wf_call(Domain, Pred, Args, Result) :-
    append([Domain|Args], [Result], Full),
    G =.. [Pred|Full],
    (   call(G)
    ->  true
    ;   length(Full, N),
        format(atom(M), 'the hook ~w/~d of the domain ~w gives no answer', [Pred, N, Domain]),
        throw(M)
    ).

wf_bool(true, @(true)) :- !.
wf_bool(false, @(false)) :- !.
wf_bool(X, X).

wf_bool_value(@(true), true) :- !.
wf_bool_value(@(false), false) :- !.
wf_bool_value(X, X).

wf_and(@(true), @(true), @(true)) :- !.
wf_and(_, _, @(false)).

wf_json_get(json(Pairs), Key, Default, Value) :-
    (   memberchk(Key-Value0, Pairs) -> Value = Value0 ; Value = Default ).

wf_write_json(File, JsonTerm) :-
    json_codes(JsonTerm, Codes),
    append(Codes, [10], Cs),
    (   write_file_from_codes(File, Cs)
    ->  true
    ;   format(atom(M), 'cannot write ~w', [File]),
        throw(M)
    ).

%% Dir and the directories above it; an error where one cannot be made
wf_ensure_dir(Dir) :-
    (   exists_directory(Dir)
    ->  true
    ;   file_directory_name(Dir, Parent),
        ( Parent == Dir -> true ; wf_ensure_dir(Parent) ),
        ( catch(make_directory(Dir), _, fail) -> true ; true ),
        (   exists_directory(Dir)
        ->  true
        ;   format(atom(M), 'cannot make the directory ~w', [Dir]),
            throw(M)
        )
    ).

wf_ensure_dir_path(Base, Name, Path) :-
    (   Name == ''
    ->  Path = Base
    ;   atom_concat(Base, '/', B1),
        atom_concat(B1, Name, Path),
        wf_ensure_dir(Path)
    ).

wf_out_file(Out, Name, File) :-
    atom_concat(Out, '/', Out1),
    atom_concat(Out1, Name, File).

wf_write_json_file(Out, Name, Json) :-
    wf_out_file(Out, Name, File),
    wf_write_json(File, Json).

wf_round3(X0, X) :- X is round(X0 * 1000) / 1000.

%% ---- model token usage -------------------------------------------------

wf_live_stat(Key, Value) :-
    (   catch(reason_live_stats(St), _, fail),
        memberchk(Key-Value0, St)
    ->  Value = Value0
    ;   Value = 0
    ).

wf_snapshot(Stats) :-
    findall(Key-V,
            ( member(Key, [calls, prompt_tokens, completion_tokens]),
              wf_live_stat(Key, V) ),
            Stats).

wf_delta(Stats0, Stats1, Key, D) :-
    (   memberchk(Key-V0, Stats0) -> true ; V0 = 0 ),
    (   memberchk(Key-V1, Stats1) -> true ; V1 = 0 ),
    D is max(0, V1 - V0).

wf_usage_between(Stats0, Stats1, Seconds, UsageJson) :-
    wf_delta(Stats0, Stats1, calls, Calls),
    wf_delta(Stats0, Stats1, prompt_tokens, P),
    wf_delta(Stats0, Stats1, completion_tokens, C),
    UsageJson = json([calls-Calls, prompt_tokens-P,
                      completion_tokens-C, seconds-Seconds]).

%% ---- obligations / violations / docs -----------------------------------

wf_violations(Mod, State, K, Vs) :-
    catch(wf_call(Mod, violations, [State, K], Vs0), E,
          ( format(atom(M), 'obligation check raised ~q', [E]),
            Vs0 = [v(check, M)] )),
    ( is_list(Vs0) -> Vs = Vs0 ; Vs = [v(check, 'violations returned non-list')] ).

wf_viol_json(v(Name, Msg), json([obligation-Name, message-Msg])) :- !.
wf_viol_json(v(Name, Msg, Path), json([obligation-Name, message-Msg, path-Path])) :- !.
wf_viol_json(X, json([obligation-check, message-M])) :-
    format(atom(M), '~q', [X]).

wf_viols_json([], []).
wf_viols_json([V|Vs], [J|Js]) :-
    wf_viol_json(V, J), wf_viols_json(Vs, Js).

wf_obligations_json([], []).
wf_obligations_json([ob(N, D)|Rest], [json([name-N, description-D])|Js]) :-
    wf_obligations_json(Rest, Js).

wf_doc_to_json(X, X) :- X = json(_), !.
wf_doc_to_json(doc(Name, Desc, Obligations),
               json([name-Name, description-Desc, obligations-Obligations])) :- !.
wf_doc_to_json(X, json([description-A])) :-
    format(atom(A), '~q', [X]).

wf_docs_json([], []).
wf_docs_json([D|Ds], [J|Js]) :-
    wf_doc_to_json(D, J), wf_docs_json(Ds, Js).

%% ---- stage 1: knowledge acquisition -----------------------------------

wf_schema_fields(Schema, Text) :-
    (   Schema = json(Pairs),
        memberchk(required-Req, Pairs),
        is_list(Req),
        Req \== []
    ->  findall(A, ( member(K, Req), format(atom(A), '~w', [K]) ), As),
        atomic_list_concat(As, ', ', Text)
    ;   Text = 'the fields the schema requires'
    ).

wf_acquire_knowledge(Mod, Options, K, Source, RoundsJson, UsageJson) :-
    wf_opt(Options, knowledge_attempts, 3, Attempts),
    get_time(T0),
    (   catch(reason_live_ready, _, fail)
    ->  wf_call(Mod, knowledge_schema, [], Schema),
        json_codes(Schema, SchemaCodes),
        atom_codes(SchemaText, SchemaCodes),
        wf_call(Mod, knowledge_prompt, [], Prompt),
        wf_schema_fields(Schema, FieldText),
        atomic_list_concat([
            'You are a knowledge base. Give definitions, invariants and rules only, not code.',
            'Reply with ONE concrete JSON answer object with actual values, not the schema itself.',
            'The answer must have these fields:',
            FieldText,
            'JSON schema of the answer:',
            SchemaText
        ], '\n', System),
        wf_snapshot(S0),
        wf_acquire_rounds(Mod, System, Prompt, Attempts, 1, none, [],
                          [], Rounds0, K0, Result),
        wf_snapshot(S1),
        get_time(T1),
        wf_round3(T1 - T0, Secs),
        wf_usage_between(S0, S1, Secs, UsageJson),
        (   Result == ok
        ->  Source = model, K = K0, RoundsJson = Rounds0
        ;   wf_seed_fallback(Mod, K),
            Source = seed, RoundsJson = Rounds0
        )
    ;   wf_seed_fallback(Mod, K),
        Source = seed,
        RoundsJson = [],
        wf_snapshot(S),
        wf_usage_between(S, S, 0, UsageJson)
    ).

wf_seed_fallback(Mod, K) :-
    wf_call(Mod, seed_knowledge, [], K),
    wf_call(Mod, validate_knowledge, [K], Faults),
    (   Faults == []
    ->  true
    ;   format(atom(M), 'the seed facts of the domain ~w have faults: ~w', [Mod, Faults]),
        throw(M)
    ).

wf_acquire_rounds(Mod, System, BasePrompt, Attempts, R, Prev, PrevFaults,
                  RoundsAcc, Rounds, K, Result) :-
    (   R =< Attempts
    ->  (   Prev == none
        ->  User = BasePrompt
        ;   wf_fault_lines(PrevFaults, FT),
            atomic_list_concat([
                BasePrompt, '', 'YOUR LAST REPLY:', Prev, '',
                'THE RULES FOUND THESE FAULTS:', FT, '',
                'Reply with the whole JSON value again, each fault corrected.'
            ], '\n', User)
        ),
        (   catch(lv_ask(workflow_knowledge, System, User, Reply0), _, fail),
            atom(Reply0)
        ->  Reply = Reply0,
            (   catch(lv_json(Reply, J), _, fail)
            ->  wf_call(Mod, validate_knowledge, [J], Faults),
                Row = json([round-R, faults-Faults, reply-Reply]),
                append(RoundsAcc, [Row], Acc1),
                (   Faults == []
                ->  Rounds = Acc1, K = J, Result = ok
                ;   R1 is R + 1,
                    wf_acquire_rounds(Mod, System, BasePrompt, Attempts, R1,
                                      Reply, Faults, Acc1, Rounds, K, Result)
                )
            ;   Faults = ['the reply did not read as JSON'],
                Row = json([round-R, faults-Faults, reply-Reply]),
                append(RoundsAcc, [Row], Acc1),
                R1 is R + 1,
                wf_acquire_rounds(Mod, System, BasePrompt, Attempts, R1,
                                  Reply, Faults, Acc1, Rounds, K, Result)
            )
        ;   Faults = ['the model gave no reply'],
            Row = json([round-R, faults-Faults, reply-'']),
            append(RoundsAcc, [Row], Acc1),
            R1 is R + 1,
            wf_acquire_rounds(Mod, System, BasePrompt, Attempts, R1,
                              '', Faults, Acc1, Rounds, K, Result)
        )
    ;   Rounds = RoundsAcc, K = none, Result = failed
    ).

wf_fault_lines([], '-') :- !.
wf_fault_lines(Faults, Text) :-
    findall(L, ( member(F, Faults), format(atom(L), '- ~w', [F]) ), Ls),
    atomic_list_concat(Ls, '\n', Text).

%% ---- traces ------------------------------------------------------------

%% trace(Name, Ops), or trace(Name, error(Why)) where a hook gave none: that
%% trace did not run, and its row says so. A domain with no scripted_traces at
%% all has the random ones alone.
wf_traces_for(Mod, K, Seeds, Steps, Traces) :-
    catch(wf_call(Mod, scripted_traces, [K], Scripted), E, true),
    (   var(E)
    ->  Scripted0 = Scripted
    ;   \+ catch(clause(scripted_traces(Mod, _, _), _), _, fail)
    ->  Scripted0 = []
    ;   Scripted0 = [trace(scripted, error(E))]
    ),
    findall(trace(Name, Ops),
            ( member(Seed, Seeds),
              format(atom(Name), 'random-seed-~w', [Seed]),
              catch(wf_call(Mod, generate_trace, [Seed, Steps, K], Ops), E1, Ops = error(E1)) ),
            Random),
    append(Scripted0, Random, Traces).

wf_trace_ops_json([], []).
wf_trace_ops_json([op(N, A)|Ops], [json([op-N, args-A])|Js]) :-
    wf_trace_ops_json(Ops, Js).

%% ---- trace execution ---------------------------------------------------

wf_run_one(Mod, K, Out, Stage, TraceName, Ops, CompareRef, MaxRepairs,
           Ok, Checks, Ces, Repairs) :-
    wf_trace_raw(Mod, K, Stage, TraceName, Ops, CompareRef, Outcome, Checks0),
    (   Outcome == ok
    ->  Ok = true, Checks = Checks0, Ces = [], Repairs = []
    ;   Outcome = fail(Ce),
        wf_save_ce(Mod, Out, Ce, CeFile),
        (   MaxRepairs > 0,
            catch(wf_call(Mod, repair, [Ce, K], repair(Name, Explanation)), _, fail)
        ->  wf_mark_fixed(Name),
            MaxRepairs1 is MaxRepairs - 1,
            wf_run_one(Mod, K, Out, Stage, TraceName, Ops, CompareRef,
                       MaxRepairs1, Ok1, Checks1, Ces1, Repairs1),
            Checks is Checks0 + Checks1,
            Ces = [CeFile|Ces1],
            wf_bool(Ok1, Bool),
            RepairJson = json([trace-TraceName, failing_state-CeFile,
                               transition-Name, explanation-Explanation,
                               success-Bool]),
            Repairs = [RepairJson|Repairs1],
            Ok = Ok1
        ;   Ok = false, Checks = Checks0, Ces = [CeFile], Repairs = []
        )
    ).

wf_trace_raw(Mod, K, Stage, TraceName, Ops, CompareRef, Outcome, Checks) :-
    wf_call(Mod, initial_state, [K], State),
    wf_call(Mod, reference_initial, [K], Ref),
    wf_call(Mod, serialize_state, [State], StateJson),
    wf_trace_ops_json(Ops, OpsJson),
    wf_violations(Mod, State, K, Vs),
    (   Vs \== []
    ->  wf_viols_json(Vs, VsJson),
        Ce = ce(Stage, TraceName, OpsJson, 0, StateJson, StateJson,
                VsJson, @(null)),
        Outcome = fail(Ce),
        Checks = 1
    ;   wf_run_ops(Mod, K, Stage, TraceName, Ops, OpsJson, CompareRef,
                  1, State, Ref, 1, Outcome, Checks)
    ).

wf_run_ops(_, _, _, _, [], _, _, _, _, _, Checks, ok, Checks) :- !.
wf_run_ops(Mod, K, Stage, TraceName, [op(Name, Args)|Rest], OpsJson,
           CompareRef, Step, State, Ref, Checks0, Outcome, Checks) :-
    wf_call(Mod, serialize_state, [State], BeforeJson),
    (   catch(wf_apply_op(Mod, Name, State, Args, K, Next0), E0, true)
    ->  (   var(E0) -> Err = none, Next = Next0
        ;   Err = error(E0), Next = State
        )
    ;   Err = error(operation_failed), Next = State
    ),
    (   Err \== none
    ->  format(atom(M), '~q', [Err]),
        wf_viol_json(v(operation, M), VJ),
        Ce = ce(Stage, TraceName, OpsJson, Step, BeforeJson, BeforeJson,
                [VJ], @(null)),
        Outcome = fail(Ce),
        Checks = Checks0
    ;   wf_violations(Mod, Next, K, Vs),
        (   Vs \== []
        ->  wf_call(Mod, serialize_state, [Next], AfterJson),
            wf_viols_json(Vs, VsJson),
            Ce = ce(Stage, TraceName, OpsJson, Step, BeforeJson, AfterJson,
                    VsJson, @(null)),
            Outcome = fail(Ce),
            Checks is Checks0 + 1
        ;   (   CompareRef == true
            ->  wf_compare_ref(Mod, K, Name, Args, Ref, Step, OpsJson,
                               TraceName, Stage, Next, BeforeJson,
                               RefNext, CompareOutcome)
            ;   RefNext = Ref, CompareOutcome = ok
            ),
            (   CompareOutcome == ok
            ->  Checks1 is Checks0 + 1,
                Step1 is Step + 1,
                wf_run_ops(Mod, K, Stage, TraceName, Rest, OpsJson,
                           CompareRef, Step1, Next, RefNext, Checks1,
                           Outcome, Checks)
            ;   CompareOutcome = fail(Ce2),
                Outcome = fail(Ce2),
                Checks is Checks0 + 1
            )
        )
    ).

wf_compare_ref(Mod, K, Name, Args, Ref, Step, OpsJson, TraceName, Stage,
               Next, BeforeJson, RefNext, CompareOutcome) :-
    (   catch(wf_call(Mod, reference_operation, [Name, Ref, Args, K], Ref1),
              RefErr, true)
    ->  (   var(RefErr)
        ->  wf_call(Mod, observe, [Next], Got),
            wf_call(Mod, reference_observe, [Ref1], Want),
            (   Got == Want
            ->  RefNext = Ref1, CompareOutcome = ok
            ;   wf_call(Mod, serialize_state, [Next], AfterJson),
                OpJson = json([op-Name, args-Args]),
                Diff = json([step-Step, op-OpJson, workflow-Got,
                             reference-Want]),
                Ce = ce(Stage, TraceName, OpsJson, Step, BeforeJson, AfterJson,
                        [], Diff),
                RefNext = Ref1,
                CompareOutcome = fail(Ce)
            )
        ;   format(atom(M), 'reference operation failed: ~q', [RefErr]),
            wf_viol_json(v(reference_operation, M), VJ),
            Ce = ce(Stage, TraceName, OpsJson, Step, BeforeJson, BeforeJson,
                    [VJ], @(null)),
            RefNext = Ref,
            CompareOutcome = fail(Ce)
        )
    ;   format(atom(M), 'reference operation failed: ~q', [operation_failed]),
        wf_viol_json(v(reference_operation, M), VJ),
        Ce = ce(Stage, TraceName, OpsJson, Step, BeforeJson, BeforeJson,
                [VJ], @(null)),
        RefNext = Ref,
        CompareOutcome = fail(Ce)
    ).

%% ---- repaired operations ----------------------------------------------

wf_mark_fixed(Name) :-
    (   catch(nb_getval('$wf_fixed', F0), _, fail) -> true ; F0 = [] ),
    (   memberchk(Name, F0) -> F = F0 ; F = [Name|F0] ),
    nb_setval('$wf_fixed', F).

wf_apply_op(Mod, Name, State, Args, K, Next) :-
    (   catch(nb_getval('$wf_fixed', Fixed), _, fail) -> true ; Fixed = [] ),
    (   memberchk(Name, Fixed),
        catch(wf_call(Mod, repaired_operation, [Name, State, Args, K], N0), _, fail)
    ->  Next = N0
    ;   wf_call(Mod, operation, [Name, State, Args, K], Next)
    ).

%% ---- counterexample persistence ---------------------------------------

%% ce-N.json and the ones after it: what an earlier run left in the directory
%% is no counterexample of this run.
wf_clear_ces(CeDir, N) :-
    format(atom(File), '~w/ce-~d.json', [CeDir, N]),
    (   exists_file(File)
    ->  delete_file(File),
        N1 is N + 1,
        wf_clear_ces(CeDir, N1)
    ;   true
    ).

wf_save_ce(Mod, Out, Ce, File) :-
    (   catch(nb_getval('$wf_ce_n', N0), _, fail) -> true ; N0 = 0 ),
    N is N0 + 1,
    nb_setval('$wf_ce_n', N),
    format(atom(Name), 'ce-~w.json', [N]),
    atom_concat(Out, '/counterexamples/', CeDir),
    atom_concat(CeDir, Name, File),
    wf_ce_json(Mod, Ce, Json),
    wf_write_json(File, Json).

wf_ce_json(Mod, Ce, Json) :-
    Ce = ce(Stage, TraceName, OpsJson, Step, Before, After, Viols, Diff),
    wf_call(Mod, domain_id, [], Id),
    Json = json([stage-Stage, problem-Id, trace_name-TraceName,
                 trace-OpsJson, step-Step, state_before-Before,
                 state_after-After, violations-Viols, difference-Diff]).

%% ---- suite runner ------------------------------------------------------

%% A suite with no trace has shown nothing: it does not pass.
wf_suite(Mod, K, Out, Stage, Traces, CompareRef, MaxRepairs, SuiteJson) :-
    wf_suite_rows(Mod, K, Out, Stage, Traces, CompareRef, MaxRepairs,
                  Rows, Checks, Ces, Repairs),
    sort(Ces, CesS),
    (   ( Rows == [] ; memberchk(json([name-_, ok- @(false)|_]), Rows) )
    ->  Pass = @(false)
    ;   Pass = @(true)
    ),
    SuiteJson = json([stage-Stage, pass-Pass, traces-Rows, checks-Checks,
                      counterexamples-CesS, repairs-Repairs]).

wf_suite_rows(_, _, _, _, [], _, _, [], 0, [], []) :- !.
wf_suite_rows(Mod, K, Out, Stage, [trace(TraceName, error(E))|Traces], CompareRef,
              MaxRepairs, [Row|Rows], Checks, Ces, Repairs) :- !,
    format(atom(Why), 'this trace did not run: ~w', [E]),
    format(user_error, "~w trace ~w: ~w~n", [Stage, TraceName, Why]),
    Row = json([name-TraceName, ok- @(false), checks-0, error-Why]),
    wf_suite_rows(Mod, K, Out, Stage, Traces, CompareRef, MaxRepairs,
                  Rows, Checks, Ces, Repairs).
wf_suite_rows(Mod, K, Out, Stage, [trace(TraceName, Ops)|Traces], CompareRef,
              MaxRepairs, [Row|Rows], Checks, Ces, Repairs) :-
    wf_run_one(Mod, K, Out, Stage, TraceName, Ops, CompareRef, MaxRepairs,
               Ok, Checks1, Ces1, Repairs1),
    wf_bool(Ok, OkJson),
    Row = json([name-TraceName, ok-OkJson, checks-Checks1]),
    wf_suite_rows(Mod, K, Out, Stage, Traces, CompareRef, MaxRepairs,
                  Rows, Checks2, Ces2, Repairs2),
    Checks is Checks1 + Checks2,
    append(Ces1, Ces2, Ces),
    append(Repairs1, Repairs2, Repairs).

%% ---- the workflow runner ----------------------------------------------

%% What an earlier run wrote into the same directory goes first: a run that an
%% error ends leaves no report, and not the verdict of the run before it. The
%% files of somebody else are not written over: the run does not begin.
wf_forget_results(Out) :-
    findall(Name-File, ( member(Name, ['knowledge.json', 'formal_representation.json', 'transformations.json',
                                       'proof.json', 'execution.json', 'counterexample_analysis.json', 'report.json']),
                         wf_out_file(Out, Name, File), exists_file(File) ), Files),
    (   ( Files == [] ; wf_run_wrote(Out) ) -> forall(member(_-F, Files), delete_file(F))
    ;   Files = [First-_|_],
        format(atom(M), 'the output directory ~w has a ~w that no run wrote: name another one', [Out, First]),
        throw(M)
    ).

%% Each run makes counterexamples/, and its report names its problem; before
%% 3.1.0 a run with no counterexample made no such directory.
wf_run_wrote(Out) :-
    wf_out_file(Out, 'counterexamples', CeDir), exists_directory(CeDir), !.
wf_run_wrote(Out) :-
    wf_out_file(Out, 'report.json', File), exists_file(File),
    catch(( read_file_to_codes(File, Codes), atom_codes(Text, Codes), json_parse(Text, Json) ), _, fail),
    Json = json(_), \+ wf_json_get(Json, problem, none, none).

workflow_run(Mod, Options, Report) :-
    get_time(TStart),
    wf_opt(Options, out, '/tmp/reasoning-workflow', Out),
    wf_ensure_dir(Out),
    wf_forget_results(Out),
    wf_ensure_dir_path(Out, 'counterexamples', CeDir),
    wf_clear_ces(CeDir, 1),
    nb_setval('$wf_fixed', []),
    nb_setval('$wf_ce_n', 0),
    wf_call(Mod, domain_id, [], Id),
    wf_call(Mod, question, [], Question),

    %% 1 knowledge acquisition
    get_time(T1a),
    wf_acquire_knowledge(Mod, Options, K, Source, Rounds, UsageJson),
    get_time(T1b),
    wf_round3(T1b - T1a, T1),
    wf_write_json_file(Out, 'knowledge.json',
        json([problem-Id, question-Question, source-Source,
              knowledge-K, rounds-Rounds, usage-UsageJson])),

    %% 2 formal representation
    get_time(T2a),
    wf_call(Mod, initial_state, [K], Initial),
    wf_call(Mod, serialize_state, [Initial], InitialJson),
    wf_call(Mod, obligation_docs, [K], ObligationDocs),
    wf_obligations_json(ObligationDocs, ObligationsJson),
    wf_call(Mod, transition_docs, [K], TransitionDocs),
    wf_docs_json(TransitionDocs, TransitionsJson),
    wf_violations(Mod, Initial, K, InitialVs),
    wf_viols_json(InitialVs, InitialVsJson),
    get_time(T2b),
    wf_round3(T2b - T2a, T2),
    wf_write_json_file(Out, 'formal_representation.json',
        json([initial_state-InitialJson, obligations-ObligationsJson,
              transitions-TransitionsJson, initial_violations-InitialVsJson])),

    %% 3 transformation construction
    get_time(T3a),
    wf_call(Mod, operation_names, [K], OpNames),
    wf_write_json_file(Out, 'transformations.json',
        json([operations-OpNames, transitions-TransitionsJson])),
    get_time(T3b),
    wf_round3(T3b - T3a, T3),

    %% 4 proof obligations
    get_time(T4a),
    wf_opt(Options, proof_seeds, [101, 102], ProofSeeds),
    wf_opt(Options, steps, 60, Steps),
    wf_opt(Options, repairs, 2, MaxRepairs),
    wf_traces_for(Mod, K, ProofSeeds, Steps, ProofTraces),
    wf_suite(Mod, K, Out, proof, ProofTraces, false, MaxRepairs, ProofJson),
    get_time(T4b),
    wf_round3(T4b - T4a, T4),
    wf_write_json_file(Out, 'proof.json', ProofJson),

    %% 5 execution against reference
    get_time(T5a),
    wf_opt(Options, exec_seeds, [201, 202, 203, 204], ExecSeeds),
    wf_traces_for(Mod, K, ExecSeeds, Steps, ExecTraces),
    wf_suite(Mod, K, Out, execution, ExecTraces, true, MaxRepairs, ExecJson),
    get_time(T5b),
    wf_round3(T5b - T5a, T5),
    wf_write_json_file(Out, 'execution.json', ExecJson),

    %% 6 counterexample analysis summary
    get_time(T6a),
    wf_json_get(ProofJson, traces, [], ProofRows),
    wf_json_get(ProofJson, counterexamples, [], ProofCes),
    wf_json_get(ProofJson, repairs, [], ProofRepairs),
    wf_json_get(ProofJson, checks, 0, ProofChecks),
    wf_json_get(ProofJson, pass, @(false), ProofPass),
    wf_json_get(ExecJson, traces, [], ExecRows),
    wf_json_get(ExecJson, counterexamples, [], ExecCes),
    wf_json_get(ExecJson, repairs, [], ExecRepairs),
    wf_json_get(ExecJson, checks, 0, ExecChecks),
    wf_json_get(ExecJson, pass, @(false), ExecPass),
    append(ProofCes, ExecCes, Ces0),
    sort(Ces0, Ces),
    append(ProofRepairs, ExecRepairs, Repairs),
    wf_count_true(Repairs, RepairsOk),
    length(Ces, NCe),
    %% a repair that succeeded resolves the one counterexample it was made for
    Unresolved is NCe - RepairsOk,
    get_time(T6b),
    wf_round3(T6b - T6a, T6),
    wf_write_json_file(Out, 'counterexample_analysis.json',
        json([preserved-Ces, count-NCe, repairs-Repairs,
              repairs_succeeded-RepairsOk, unresolved-Unresolved])),

    wf_ran(ProofRows, NProofTraces),
    wf_ran(ExecRows, NExecTraces),
    ObligationsChecked is ProofChecks + ExecChecks,
    wf_and(ProofPass, ExecPass, PassBool),
    QualityJson = json([pass-PassBool, proof_pass-ProofPass,
                        execution_pass-ExecPass,
                        obligations_checked-ObligationsChecked,
                        proof_traces-NProofTraces,
                        execution_traces-NExecTraces,
                        counterexamples-NCe,
                        repairs_succeeded-RepairsOk]),
    get_time(TEnd),
    wf_round3(TEnd - TStart, Total),
    TimingsJson = json([knowledge_acquisition-T1,
                        formal_representation-T2,
                        transformation_construction-T3,
                        proof_obligations-T4,
                        execution-T5,
                        counterexample_analysis-T6]),
    wf_write_json_file(Out, 'report.json',
        json([problem-Id, question-Question, quality-QualityJson,
              tokens-UsageJson, knowledge_source-Source,
              timings-TimingsJson, total_seconds-Total,
              artifacts-json([knowledge-'knowledge.json',
                              formal_representation-'formal_representation.json',
                              transformations-'transformations.json',
                              proof-'proof.json', execution-'execution.json',
                              counterexamples-'counterexamples/',
                              counterexample_analysis-'counterexample_analysis.json'])])),
    wf_bool_value(PassBool, Pass),
    Report = wf_report(Pass, QualityJson, UsageJson, Source, Total, Out).

%% how many of the traces ran
wf_ran(Rows, N) :-
    findall(x, ( member(R, Rows), wf_json_get(R, error, none, none) ), Xs),
    length(Xs, N).

wf_count_true([], 0) :- !.
wf_count_true(List, N) :-
    findall(x, ( member(J, List), wf_json_get(J, success, @(false), S),
                 S == @(true) ), Xs),
    length(Xs, N).

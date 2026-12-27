%% coding/workflow/prompt_workflow.pl -- PROMPT-DRIVEN general reasoning
%% workflow. Any prompt describing a function task (the task text the
%% coding/plan rules already read, e.g.
%% `triangle_kind(a: int, b: int, c: int) -> int: ...') goes through the
%% six stages without a hand-written task domain:
%%
%%   1 knowledge acquisition   model supplies sheets/definitions/facts
%%                             (program_plan method A or program_derive B);
%%                             the model writes no code
%%   2 formal representation   sheets and the IR program built from them
%%   3 transformation          IR program written by coding/compiler rules
%%      construction           in Cocolog, Python and C
%%   4 proof obligations       program_check, sheet examples, planner edges
%%   5 execution vs reference  written programs run on the sheet examples
%%                             and outcomes compared with the IR reference
%%   6 counterexample analysis preserved faults/mismatches and repair log
%%
%%     workflow_prompt_run(+Text, +Options, -Report)
%% Options: out(Dir), method(plan|derive), name(Name), repairs(N),
%%          targets([cocolog,python,c])
%%
%%     workflow_derive_one(+F-Task, +Options, -Fn, -Made)
%% One function's derivation for the endpoint (the same facts-only method
%% B path): bridges OpenCode -> endpoint -> generic workflow.
%%
%% Artifacts (when out(Dir) is given): knowledge.json,
%% formal_representation.json, transformations.json, proof.json,
%% execution.json, counterexamples/, counterexample_analysis.json,
%% report.json, and the written program sources.

:- use_module('coding/plan/ask.pl').
:- use_module('coding/plan/derive.pl').
:- use_module('coding/plan/sheet.pl').
:- use_module('coding/compiler/run.pl').
:- use_module('coding/ir/program.pl').
:- use_module(library(json)).
:- use_module(library(os)).
:- use_module(library(process)).
:- use_module(library(reasoning/live)).

:- dynamic wp_last/6.

wp_opt(Options, Key, Default, Value) :-
    (   memberchk(Key-Value, Options) -> true
    ;   member(Term, Options), Term =.. [Key, Value] -> true
    ;   Value = Default
    ).

wp_json_get(json(Pairs), Key, Default, Value) :-
    (   memberchk(Key-Value0, Pairs) -> Value = Value0 ; Value = Default ).

wp_ensure_dir(Dir) :-
    (   catch(make_directory(Dir), _, fail) -> true ; true ).

wp_file(Out, Name, File) :-
    atom_concat(Out, '/', O1),
    atom_concat(O1, Name, File).

wp_write_atom(File, Atom) :-
    atom_codes(Atom, Codes),
    write_file_from_codes(File, Codes).

wp_write_json_file(Out, Name, Json) :-
    wp_file(Out, Name, File),
    json_codes(Json, Codes),
    append(Codes, [10], Cs),
    write_file_from_codes(File, Cs).

wp_atom_of(Term, Atom) :-
    format(atom(Atom), '~q', [Term]).

wp_text_of(Term, Atom) :-
    format(atom(Atom), '~w', [Term]).

%% ---- stage 1 runner ----------------------------------------------------

workflow_prompt_run(Text, Options, Report) :-
    wp_opt(Options, out, '', Out),
    wp_opt(Options, method, derive, Method),
    wp_opt(Options, name, task, Name),
    wp_opt(Options, repairs, 2, Repairs),
    wp_opt(Options, targets, [cocolog, python, c], Targets),
    wp_opt(Options, write_dir, '', WriteDir),
    ( Out == '' -> true ; wp_ensure_dir(Out) ),
    ( WriteDir == '' -> true ; wp_ensure_dir(WriteDir) ),
    wp_stats(S0),
    get_time(T0),
    wp_prompt_charter(Text, Options, TaskText, CharterJson, CharterFailure),
    (   Out == ''
    ->  true
    ;   CharterJson == none
    ->  true
    ;   wp_write_json_file(Out, 'charter.json', CharterJson)
    ),
    (   CharterFailure = charter_failed(CFaults)
    ->  Result = failed(CFaults, [])
    ;   Method == plan
    ->  catch(program_plan(TaskText, [name(Name), repairs(Repairs)], Result),
              E, Result = failed(['workflow raised ~w'-[E]], []))
    ;   catch(program_derive(TaskText, [name(Name), repairs(Repairs)], Result),
              E, Result = failed(['workflow raised ~w'-[E]], []))
    ),
    get_time(T1),
    wp_stats(S1),
    wp_usage(S0, S1, T0, T1, UsageJson, ModelSec),
    (   Method == plan -> MethodAtom = plan ; MethodAtom = derive ),
    (   Result = planned(Program, Sheets, Log)
    ->  Planned = true
    ;   Result = failed(Faults, Log),
        Planned = false,
        Program = none,
        Sheets = [],
        Faults = Faults
    ),
    wp_log_json(Log, LogJson),
    (   Planned == true
    ->  wp_stage_planned(MethodAtom, Name, Text, Program, Sheets, Log,
                         LogJson, Targets, Out, WriteDir, UsageJson,
                         ModelSec, T0, Report)
    ;   wp_stage_failed(MethodAtom, Text, Faults, LogJson, Out,
                       UsageJson, ModelSec, T0, Report)
    ).

%% ---- task charter extraction ------------------------------------------
%%
%% A free-form prompt without a signature line is turned into one machine-
%% readable task charter by the model (facts only). The charter is stored
%% as proposed until the executable checks below verify its examples.

wp_prompt_charter(Text, Options, TaskText, CharterJson, Failure) :-
    (   catch(dv_task_signature(Text, _), _, fail)
    ->  TaskText = Text,
        CharterJson = json([mode-existing_signature, source-prompt,
                            status-existing]),
        Failure = none
    ;   wp_opt(Options, charter, auto, CharterMode),
        CharterMode == off
    ->  TaskText = Text,
        CharterJson = json([mode-off, source-prompt]),
        Failure = none
    ;   wp_charter_acquire(Text, 2, 1, none, [], TaskText, CharterJson, Outcome),
        (   Outcome == ok
        ->  Failure = none
        ;   CharterJson = json([mode-extracted, source-model,
                               status-rejected]),
            Failure = charter_failed(['the task charter could not be read'])
        )
    ).

wp_charter_acquire(Text, Attempts, R, _Prev, Acc, TaskText, CharterJson,
                   Outcome) :-
    (   R =< Attempts
    ->  wp_charter_ask(Text, R, Acc, Reply, Faults, TaskText0, CharterJson0),
        (   Faults == []
        ->  TaskText = TaskText0,
            CharterJson = CharterJson0,
            Outcome = ok
        ;   R1 is R + 1,
            wp_charter_acquire(Text, Attempts, R1, Reply,
                               [json([round-R, faults-Faults, reply-Reply])|Acc],
                               TaskText, CharterJson, Outcome)
        )
    ;   TaskText = none,
        CharterJson = none,
        Outcome = failed
    ).

wp_charter_ask(Text, _Round, Acc, Reply, Faults, TaskText, CharterJson) :-
    wp_charter_system(System),
    (   Acc == []
    ->  Prev = ''
    ;   last(Acc, PrevJ),
        wp_json_get(PrevJ, faults, [], Fs),
        wp_json_get(PrevJ, reply, '', PrevReply),
        wp_fault_lines(Fs, FT),
        format(atom(Prev),
               '\nYOUR LAST REPLY:\n~w\nFAULTS:\n~w\nCorrect them and reply with the JSON charter only.',
               [PrevReply, FT])
    ),
    format(atom(User),
           'Request:\n~w~n~w~n~nReply with ONE JSON object: {"name":"function_name","params":[{"name":"p","type":"int"}],"result":"int","description":"the full meaning including behavior and errors"}. Types: int, float, bool, string, list(T). No code, no markdown.',
           [Text, Prev]),
    (   catch(lv_ask(workflow_charter, System, User, Reply0), _, fail),
        atom(Reply0)
    ->  Reply = Reply0,
        (   catch(lv_json(Reply, J), _, fail)
        ->  wp_charter_validate(J, TaskText0, CharterJson0, Faults0),
            (   Faults0 == []
            ->  Faults = [],
                TaskText = TaskText0,
                CharterJson = CharterJson0
            ;   Faults = Faults0, TaskText = none, CharterJson = none
            )
        ;   Faults = ['the reply did not read as JSON'],
            TaskText = none, CharterJson = none
        )
    ;   Reply = '',
        Faults = ['the model gave no charter reply'],
        TaskText = none, CharterJson = none
    ).

wp_charter_system('You extract a structured task charter from a programming request. The model only supplies facts: never write implementation code. Reply with one JSON object only.').

wp_charter_validate(json(Pairs), TaskText, CharterJson, Faults) :-
    wp_json_get(json(Pairs), name, '', Name),
    wp_json_get(json(Pairs), params, [], Params),
    wp_json_get(json(Pairs), result, '', Result),
    wp_json_get(json(Pairs), description, '', Desc),
    findall(F, ( wp_charter_fault(json(Pairs), Name, Params, Result, Desc, F) ), Faults0),
    (   Faults0 == []
    ->  wp_charter_task_text(Name, Params, Result, Desc, TaskText),
        CharterJson = json([mode-extracted, source-model, status-proposed,
                            name-Name, params-Params, result-Result,
                            description-Desc, task-TaskText]),
        Faults = []
    ;   TaskText = none, CharterJson = none, Faults = Faults0
    ).
wp_charter_validate(_, none, none, ['the charter must be a JSON object']).

wp_fault_lines([], '-') :- !.
wp_fault_lines(Faults, Text) :-
    findall(L, ( member(F, Faults), format(atom(L), '- ~w', [F]) ), Ls),
    atomic_list_concat(Ls, '\n', Text).

wp_charter_fault(_, Name, _, _, _, F) :-
    \+ wp_charter_name_ok(Name),
    F = 'name must be a lower-case function name'.
wp_charter_fault(_, _, Params, _, _, F) :-
    \+ wp_charter_params_ok(Params),
    F = 'params must be a list of {"name", "type"} objects with valid types'.
wp_charter_fault(_, _, _, Result, _, F) :-
    \+ wp_charter_type_ok(Result),
    F = 'result must be a valid type (int, float, bool, string, list(T))'.
wp_charter_fault(_, _, _, _, Desc, F) :-
    \+ ( atom(Desc), Desc \== '' ),
    F = 'description must be a non-empty sentence'.

wp_charter_name_ok(Name) :-
    atom(Name), atom_codes(Name, [C|Cs]),
    C >= 0'a, C =< 0'z,
    forall(member(D, Cs),
           ( D >= 0'a, D =< 0'z ; D >= 0'0, D =< 0'9 ; D =:= 0'_ )).

wp_charter_params_ok(Params) :-
    is_list(Params),
    forall(member(P, Params), wp_charter_param_ok(P)).

wp_charter_param_ok(json(Ps)) :-
    memberchk(name-N, Ps), wp_charter_name_ok(N),
    memberchk(type-T, Ps), wp_charter_type_ok(T).

wp_charter_type_ok(T) :-
    atom(T),
    ( memberchk(T, [int, float, bool, string])
    ; atom_concat('list(', Rest, T),
      atom_concat(Inner, ')', Rest),
      Inner \== '',
      wp_charter_type_ok(Inner)
    ).

wp_charter_task_text(Name, Params, Result, Desc, Text) :-
    findall(Part,
            ( member(json(Ps), Params),
              memberchk(name-N, Ps), memberchk(type-T, Ps),
              format(atom(Part), '~w: ~w', [N, T])
            ),
            Parts),
    atomic_list_concat(Parts, ', ', ArgText),
    format(atom(Text), '~w(~w) -> ~w: ~w', [Name, ArgText, Result, Desc]).

wp_stage_planned(Method, Name, Text, Program, Sheets, _Log, LogJson,
                 Targets, Out, WriteDir, UsageJson, ModelSec, TStart, Report) :-
    wp_program_text(Program, ProgramText),
    wp_program_functions(Program, Fns),
    (   catch(program_check(Program, CheckErrs), _, CheckErrs = ['program_check raised']) ),
    (   catch(plan_examples(Program, Sheets, Mismatches), _, Mismatches = [error(plan_examples)]) ),
    wp_example_calls(Sheets, Program, Calls, Refs),
    length(Calls, NExamples),
    wp_mismatch_atoms(Mismatches, MismatchAtoms),
    (   CheckErrs == [], MismatchAtoms == []
    ->  ProofPass = true
    ;   ProofPass = false
    ),
    wp_bool_json(ProofPass, ProofPassJ),
    ProofJson = json([stage-proof, pass-ProofPassJ, planned- @(true),
                      program_check_errors-CheckErrs,
                      examples_total-NExamples,
                      mismatches-MismatchAtoms,
                      edge_check-done_in_knowledge_stage]),
    wp_targets_sources(Targets, Name, Program, Out, WriteDir, SourceRows),
    wp_written_rows(SourceRows, WrittenRows),
    wp_verify_workspace(WriteDir, Targets, Program, Calls, Refs,
                        SourceRows, Out, WorkspaceRows, WorkspacePass,
                        WorkspaceWrongs),
    wp_execute_targets(Targets, Program, Calls, Refs, Out,
                       ExecRows, ExecPass, ExecWrongs),
    wp_bool_json(ExecPass, ExecPassJ),
    ExecutionJson = json([stage-execution, pass-ExecPassJ,
                          calls-NExamples, targets-ExecRows,
                          wrong_cases-ExecWrongs]),
    (   ProofPass == true, ExecPass == true, WorkspacePass == true
    ->  AllPass = true
    ;   AllPass = false
    ),
    append(ExecWrongs, WorkspaceWrongs, AllWrongs),
    wp_save_wrongs(Out, AllWrongs, SavedWrongs),
    length(SavedWrongs, NCes),
    AnalysisJson = json([preserved-SavedWrongs,
                         execution_wrongs-ExecWrongs,
                         workspace_wrongs-WorkspaceWrongs,
                         repairs_in_knowledge_rounds-LogJson,
                         unresolved_faults-[],
                         count-NCes]),
    wp_evidence_planned(Program, Sheets, CheckErrs, MismatchAtoms, EvidenceJson),
    wp_bool_json(WorkspacePass, WorkspacePassJ),
    wp_quality_pass_json(AllPass, PassJ),
    QualityJson = json([
        pass-PassJ, planned- @(true), proof_pass-ProofPassJ,
        execution_pass-ExecPassJ, examples-NExamples,
        transformations-SourceRows, execution-ExecRows,
        written-WrittenRows, write_dir-WriteDir,
        workspace_verification-WorkspaceRows,
        workspace_pass-WorkspacePassJ,
        evidence-EvidenceJson, model_seconds-ModelSec
    ]),
    get_time(TEnd),
    Total0 is TEnd - TStart,
    TotalSec is round(Total0 * 1000) / 1000,
    KnowledgeJson = json([task-Text, method-Method, source-model,
                          rounds-LogJson, usage-UsageJson]),
    length(Sheets, NSheets),
    atom_length(ProgramText, NChars),
    FormalJson = json([task-Text, method-Method, program-ProgramText,
                       program_chars-NChars, functions-Fns,
                       sheets-NSheets]),
    TransformJson = json([stage-transformations, targets-SourceRows]),
    (   Out == ''
    ->  true
    ;   wp_write_json_file(Out, 'knowledge.json', KnowledgeJson),
        wp_write_json_file(Out, 'formal_representation.json', FormalJson),
        wp_write_json_file(Out, 'transformations.json', TransformJson),
        wp_write_json_file(Out, 'proof.json', ProofJson),
        wp_write_json_file(Out, 'execution.json', ExecutionJson),
        wp_write_json_file(Out, 'workspace_verification.json',
            json([stage-workspace_verification,
                  pass-WorkspacePassJ, targets-WorkspaceRows,
                  wrong_cases-WorkspaceWrongs])),
        wp_write_json_file(Out, 'counterexample_analysis.json', AnalysisJson),
        wp_write_json_file(Out, 'evidence.json', EvidenceJson),
        wp_write_json_file(Out, 'report.json',
            json([task-Text, method-Method, quality-QualityJson,
                  tokens-UsageJson, total_seconds-TotalSec,
                  artifacts-json([knowledge-'knowledge.json',
                      formal_representation-'formal_representation.json',
                      transformations-'transformations.json',
                      proof-'proof.json', execution-'execution.json',
                      workspace_verification-'workspace_verification.json',
                      evidence-'evidence.json',
                      counterexamples-'counterexamples/',
                      counterexample_analysis-'counterexample_analysis.json'])]))
    ),
    ( Out == '' -> OutS = '' ; OutS = Out ),
    Report = wp_report(AllPass, QualityJson, UsageJson, 'model', TotalSec, OutS).

wp_quality_pass_json(true, @(true)) :- !.
wp_quality_pass_json(false, @(false)).

wp_bool_json(true, @(true)) :- !.
wp_bool_json(false, @(false)).

wp_stage_failed(Method, Text, Faults, LogJson, Out, UsageJson,
                _ModelSec, TStart, Report) :-
    length(LogJson, NRounds),
    ProofJson = json([stage-proof, pass- @(false), planned- @(false),
                      faults-Faults, rounds-LogJson]),
    ExecutionJson = json([stage-execution, pass- @(false), planned- @(false),
                          targets-[], wrong_cases-[]]),
    (   Out == ''
    ->  Saved = []
    ;   wp_ensure_dir_out(Out, 'counterexamples', _),
        wp_write_json_file(Out, 'counterexamples/plan-failure.json',
            json([stage-knowledge, faults-Faults, rounds-LogJson])),
        Saved = ['counterexamples/plan-failure.json']
    ),
    length(Saved, NSaved),
    AnalysisJson = json([planning_rounds-NRounds,
                         preserved-Saved,
                         unresolved_faults-Faults,
                         count-NSaved,
                         repairs_in_knowledge_rounds-LogJson]),
    wp_evidence_failed(Faults, EvidenceJson),
    QualityJson = json([pass- @(false), planned- @(false),
                        proof_pass- @(false), execution_pass- @(false),
                        faults-Faults, evidence-EvidenceJson]),
    get_time(TEnd),
    Total0 is TEnd - TStart,
    TotalSec is round(Total0 * 1000) / 1000,
    KnowledgeJson = json([task-Text, method-Method, source-model,
                          planned- @(false), rounds-LogJson,
                          faults-Faults, usage-UsageJson]),
    FormalJson = json([task-Text, method-Method, planned- @(false),
                       faults-Faults]),
    TransformJson = json([stage-transformations, targets-[], faults-Faults]),
    (   Out == ''
    ->  true
    ;   wp_write_json_file(Out, 'knowledge.json', KnowledgeJson),
        wp_write_json_file(Out, 'formal_representation.json', FormalJson),
        wp_write_json_file(Out, 'transformations.json', TransformJson),
        wp_write_json_file(Out, 'proof.json', ProofJson),
        wp_write_json_file(Out, 'execution.json', ExecutionJson),
        wp_write_json_file(Out, 'counterexample_analysis.json', AnalysisJson),
        wp_write_json_file(Out, 'evidence.json', EvidenceJson),
        wp_write_json_file(Out, 'report.json',
            json([task-Text, method-Method, quality-QualityJson,
                  tokens-UsageJson, total_seconds-TotalSec,
                  artifacts-json([knowledge-'knowledge.json',
                      formal_representation-'formal_representation.json',
                      transformations-'transformations.json',
                      proof-'proof.json', execution-'execution.json',
                      evidence-'evidence.json',
                      counterexamples-'counterexamples/',
                      counterexample_analysis-'counterexample_analysis.json'])]))
    ),
    ( Out == '' -> OutS = '' ; OutS = Out ),
    Report = wp_report(false, QualityJson, UsageJson, 'model', TotalSec, OutS).

%% ---- helpers for stages ------------------------------------------------

wp_ensure_dir_out(Out, Name, Path) :-
    atom_concat(Out, '/', O1),
    atom_concat(O1, Name, Path),
    wp_ensure_dir(Path).

wp_program_text(Program, Atom) :-
    format(atom(Atom), '~q', [Program]).

wp_program_functions(program(_, Defs), Fns) :-
    findall(F, member(function(F, _, _, _), Defs), Fns).

wp_log_json([], []).
wp_log_json([round(R, Faults)|Rest], [json([round-RAtom, faults-FAtoms])|Js]) :-
    format(atom(RAtom), '~q', [R]),
    wp_fault_atoms(Faults, FAtoms),
    wp_log_json(Rest, Js).

wp_fault_atoms([], []).
wp_fault_atoms([F|Fs], [A|As]) :-
    ( atom(F) -> A = F ; wp_atom_of(F, A) ),
    wp_fault_atoms(Fs, As).

wp_mismatch_atoms([], []).
wp_mismatch_atoms([M|Ms], [A|As]) :-
    catch(( plan_mismatch_said(M, A) ), _, wp_atom_of(M, A)),
    wp_mismatch_atoms(Ms, As).

wp_example_calls(Sheets, Program, Calls, Refs) :-
    findall(F-Args,
            ( member(sheet(F, _, _, _, _, Exs, _), Sheets),
              member(example(Args, _), Exs)
            ),
            FAs),
    wp_number_calls(FAs, 1, Program, Calls, Refs).

wp_number_calls([], _, _, [], []).
wp_number_calls([F-Args|Rest], I, Program, [I-call(F, Args)|Calls], [I-Out|Refs]) :-
    (   catch(program_call(Program, F, Args, [steps(1000000)], Out0), E,
              Out0 = error(E))
    ->  Out = Out0
    ;   Out = failed
    ),
    I1 is I + 1,
    wp_number_calls(Rest, I1, Program, Calls, Refs).

wp_outcome_same(A, B) :-
    (   pls_same(A, B) -> true ; A == B ).

wp_target_ext(cocolog, 'pl').
wp_target_ext(python, 'py').
wp_target_ext(c, 'c').

wp_target_file(Target, Name, File) :-
    wp_target_ext(Target, Ext),
    format(atom(File), '~w.~w', [Name, Ext]).

wp_targets_sources([], _, _, _, _, []).
wp_targets_sources([T|Ts], Name, Program, Out, WriteDir, [Row|Rows]) :-
    (   catch(program_source(T, Program, Src), _, fail)
    ->  true
    ;   Src = none
    ),
    (   atom(Src)
    ->  SrcOk = true,
        wp_target_file(T, Name, FileName),
        (   Out == '' -> ArtPath = ''
        ;   wp_file(Out, FileName, ArtPath),
            wp_write_atom(ArtPath, Src)
        ),
        (   WriteDir == '' -> Written = ''
        ;   wp_file(WriteDir, FileName, Written),
            wp_write_atom(Written, Src)
        ),
        (   ArtPath \== '' -> Path = ArtPath ; Path = Written ),
        Detail = ''
    ;   SrcOk = false,
        FileName = '', Written = '', Path = '',
        Detail = 'writer refused the program'
    ),
    wp_bool_json(SrcOk, OkJ),
    atom_length(Src, NChars),
    Row = json([target-T, ok-OkJ, file-FileName, path-Path,
                written-Written, chars-NChars, detail-Detail]),
    wp_targets_sources(Ts, Name, Program, Out, WriteDir, Rows).

wp_written_rows(Rows, WrittenRows) :-
    findall(json([file-F, language-T, path-P]),
            ( member(Row, Rows),
              wp_json_get(Row, written, '', P), P \== '',
              wp_json_get(Row, file, '', F),
              wp_json_get(Row, target, '', T)
            ),
            WrittenRows).

length_atom_chars(Atom, N) :-
    ( atom(Atom) -> atom_length(Atom, N) ; N = 0 ).

wp_execute_targets([], _, _, _, _, [], true, []).
wp_execute_targets([T|Ts], Program, Calls, Refs, Out,
                   [Row|Rows], Pass, Wrongs) :-
    wp_execute_target(T, Program, Calls, Refs, Right, Total, Detail, WrongT),
    ( Right =:= Total, Total > 0 -> PassT = true
    ; Right =:= Total, Calls == [] -> PassT = true
    ; PassT = false
    ),
    wp_bool_json(PassT, PassJ),
    Row = json([target-T, pass-PassJ, cases_right-Right,
                cases_total-Total, detail-Detail]),
    wp_execute_targets(Ts, Program, Calls, Refs, Out,
                       Rows, PassRest, WrongsRest),
    ( PassT == true -> Pass = PassRest ; Pass = false ),
    append(WrongT, WrongsRest, Wrongs).

wp_execute_target(T, Program, Calls, Refs, Right, Total, Detail, Wrongs) :-
    length(Calls, Total),
    (   Calls == []
    ->  Right = 0, Detail = 'no examples', Wrongs = []
    ;   catch(program_run(T, Program, Calls, Result), E,
              Result = failed(run_exception, E)),
        (   Result = outcomes(Pairs)
        ->  findall(W,
                ( member(Id-Exp, Refs),
                  memberchk(Id-Got, Pairs),
                  \+ wp_outcome_same(Exp, Got),
                  format(atom(W), '~w call ~w want ~q got ~q',
                         [T, Id, Exp, Got])
                ),
                Wrongs0),
            length(Wrongs0, NW),
            Right is Total - NW,
            Wrongs = Wrongs0,
            Detail = ''
        ;   Result = failed(Stage, Text)
        ->  Right = 0,
            format(atom(Detail), '~w failed ~q ~q', [T, Stage, Text]),
            Wrongs = []
        ;   Right = 0, Detail = 'no outcomes', Wrongs = []
        )
    ).

wp_save_wrongs(Out, Wrongs, Saved) :-
    (   Out == '', Wrongs == []
    ->  Saved = []
    ;   Wrongs == []
    ->  Saved = []
    ;   wp_ensure_dir_out(Out, 'counterexamples', _),
        wp_save_wrong_list(Out, Wrongs, 1, Saved)
    ).

wp_save_wrong_list(_, [], _, []).
wp_save_wrong_list(Out, [W|Ws], I, [Rel|Rels]) :-
    format(atom(Name), 'counterexamples/exec-~w.json', [I]),
    Rel = Name,
    wp_file(Out, Name, File),
    json_codes(json([stage-execution, wrong-W]), Codes),
    append(Codes, [10], Cs),
    write_file_from_codes(File, Cs),
    I1 is I + 1,
    wp_save_wrong_list(Out, Ws, I1, Rels).

%% ---- fact evidence and statuses ---------------------------------------
%%
%% PROGRAM.md's rule: a model's fact starts proposed; facts verified by
%% executable reference checks are verified; a definition with every
%% example verified is supported; contradicted facts/faults are rejected.

wp_evidence_planned(Program, Sheets, CheckErrs, MismatchAtoms,
                    json([provenance-model,
                          definitions-DefRows,
                          facts-FactRows,
                          rejected_errors-RejectedErrors,
                          counts-Counts])) :-
    findall(json([function-F, status-St, evidence-sheet_examples]),
            ( member(sheet(F, _, _, _, _, Exs, _), Sheets),
              wp_definition_status(Program, F, Exs, St)
            ),
            DefRows),
    findall(json([claim- Claim, status-St, evidence-ir_reference]),
            ( member(sheet(F, _, _, _, _, Exs, _), Sheets),
              member(example(Args, Outcome), Exs),
              (   wp_example_matches(Program, F, Args, Outcome)
              ->  St = verified
              ;   St = rejected
              ),
              format(atom(Claim), '~w~q = ~q', [F, Args, Outcome])
            ),
            FactRows),
    wp_rows_with_status(DefRows, proposed, NProposed),
    wp_rows_with_status(DefRows, supported, NSupported),
    wp_rows_with_status(FactRows, verified, NVerified),
    wp_rows_with_status(FactRows, rejected, NRejectedFacts),
    append(CheckErrs, MismatchAtoms, RejectedErrors),
    length(RejectedErrors, NErr),
    NRejected is NRejectedFacts + NErr,
    Counts = json([proposed-NProposed, supported-NSupported,
                   verified-NVerified, rejected-NRejected]).
wp_example_matches(Program, F, Args, Outcome) :-
    catch(( program_call(Program, F, Args, [steps(1000000)], Got),
            pls_same(Outcome, Got) ), _, fail).

wp_rows_with_status(Rows, Status, N) :-
    findall(1, ( member(Row, Rows), wp_json_get(Row, status, none, Status) ), Ps),
    length(Ps, N).

wp_definition_status(Program, F, Exs, supported) :-
    Exs \== [],
    forall(member(example(Args, Outcome), Exs),
           catch(( program_call(Program, F, Args, [steps(1000000)], Got),
                   pls_same(Outcome, Got) ), _, fail)),
    !.
wp_definition_status(_, _, _, proposed).

wp_evidence_failed(Faults, json([provenance-model,
                                 definitions-[],
                                 facts-[],
                                 rejected_errors-Faults,
                                 counts-Counts])) :-
    length(Faults, N),
    Counts = json([proposed-0, supported-0, verified-0, rejected-N]).

%% ---- workspace verification -------------------------------------------
%%
%% When write_dir is given, the actual files in the workspace are run on
%% the example calls via the compiler drivers (not the IR's temporary
%% re-writing), and compared with the reference outcomes.

wp_verify_workspace('', _, _, _, _, _, _, [], true, []) :- !.
wp_verify_workspace(_WriteDir, Targets, Program, Calls, Refs, SourceRows,
                    Out, Rows, Pass, Wrongs) :-
    findall(Row-WrongT,
            ( member(T, Targets),
              wp_verify_workspace_target(T, Program, Calls, Refs,
                                         SourceRows, Row, WrongT)
            ),
            RW),
    findall(R, ( member(R-_, RW), R = R ), Rows0),
    findall(W, ( member(_-Ws, RW), member(W, Ws) ), Wrongs),
    (   Rows0 == []
    ->  Rows = [], Pass = true
    ;   findall(1, ( member(R, Rows0), wp_json_get(R, pass, @(false), @(true)) ), Ps),
        length(Ps, NP), length(Rows0, NR),
        ( NP =:= NR -> Pass = true ; Pass = false ),
        Rows = Rows0
    ),
    (   Out == '' -> true
    ;   wp_bool_json(Pass, PassJ),
        wp_write_json_file(Out, 'workspace_verification.json',
            json([stage-workspace_verification,
                  pass-PassJ, targets-Rows,
                  wrong_cases-Wrongs]))
    ).

wp_verify_workspace_target(T, Program, Calls, Refs, SourceRows,
                           json([target-T, pass-PassJ, cases_right-Right,
                                 cases_total-Total, file-File, detail-Detail]),
                           Wrongs) :-
    (   member(Row, SourceRows),
        wp_json_get(Row, target, none, T),
        wp_json_get(Row, written, '', Written), Written \== '',
        wp_json_get(Row, ok, no, Ok0), Ok0 == @(true)
    ->  wp_verify_written_file(T, Written, Program, Calls, Refs,
                               File, Right, Total, Detail, Wrongs, Pass)
    ;   Right = 0, Total = 0, File = '', Detail = 'no written file',
        Wrongs = [], Pass = false
    ),
    (   Pass == true -> PassJ = @(true) ; PassJ = @(false) ).

wp_verify_written_file(T, Written, Program, Calls, Refs, File, Right, Total,
                       Detail, Wrongs, Pass) :-
    length(Calls, Total),
    catch(read_file_to_codes(Written, Codes), _, fail),
    wp_file_base(Written, File),
    c_temp_dir(bugyguard_verify, Dir),
    wp_file(Dir, File, Copy),
    write_file_from_codes(Copy, Codes),
    (   T == python
    ->  program_python_driver(Program, File, Calls, Driver),
        wp_file(Dir, 'driver.py', DriverFile),
        wp_write_atom(DriverFile, Driver),
        format(atom(Cmd), 'cd ~w && python3 -I -B driver.py',
               [Dir])
    ;   T == c
    ->  program_c_driver(Program, File, Calls, Driver),
        wp_file(Dir, 'driver.c', DriverFile),
        wp_write_atom(DriverFile, Driver),
        format(atom(Cmd),
               'cd ~w && clang -std=c17 -O2 -o driver driver.c -lm && ./driver',
               [Dir])
    ;   T == cocolog
    ->  program_cocolog_driver(Program, File, Calls, Driver),
        wp_file(Dir, 'driver.pl', DriverFile),
        wp_write_atom(DriverFile, Driver),
        current_prolog_flag(executable, Exe),
        format(atom(Cmd), 'cd ~w && ~w -s driver.pl', [Dir, Exe])
    ),
    catch(proc_run(Cmd, 120000, OutCodes, Exit), E,
          ( OutCodes = [], Exit = error(E) )),
    atom_codes(OutText, OutCodes),
    (   Exit == 0
    ->  catch(pgr_outcomes(OutCodes, Calls, Pairs), _, fail),
        (   nonvar(Pairs)
        ->  wp_compare_outcomes(Refs, Pairs, T, Right, Total, Wrongs),
            Detail = ''
        ;   Right = 0, Wrongs = [], Detail = 'driver output not readable'
        )
    ;   Right = 0, Wrongs = [],
        format(atom(Detail), 'workspace run exit ~w: ~w', [Exit, OutText])
    ),
    ( Right =:= Total, Total > 0 -> Pass = true
    ; Right =:= Total, Calls == [] -> Pass = true
    ; Pass = false
    ),
    c_clean_dir(Dir).

wp_compare_outcomes(Refs, Pairs, T, Right, Total, Wrongs) :-
    length(Refs, Total),
    findall(W,
            ( member(Id-Exp, Refs),
              ( memberchk(Id-Got, Pairs) -> true ; Got = missing ),
              \+ wp_outcome_same(Exp, Got),
              format(atom(W), 'workspace ~w call ~w want ~q got ~q',
                     [T, Id, Exp, Got])
            ),
            Wrongs),
    length(Wrongs, NW),
    Right is Total - NW.

wp_file_base(Path, Base) :-
    atom_codes(Path, Cs),
    reverse(Cs, R), take_until_slash(R, RB), reverse(RB, B), atom_codes(Base, B).
take_until_slash([47|_], []) :- !.
take_until_slash([C|Cs], [C|Out]) :- take_until_slash(Cs, Out).
take_until_slash([], []).

wp_pass_json(true, @(true)) :- !.
wp_pass_json(false, @(false)).

%% ---- live stats delta --------------------------------------------------

wp_stats(Stats) :-
    (   catch(reason_live_stats(St), _, fail)
    ->  wp_pick(St, calls, 0, C),
        wp_pick(St, prompt_tokens, 0, P),
        wp_pick(St, completion_tokens, 0, Q),
        Stats = [calls-C, prompt_tokens-P, completion_tokens-Q]
    ;   Stats = [calls-0, prompt_tokens-0, completion_tokens-0]
    ).

wp_pick(Stats, Key, Default, Value) :-
    ( memberchk(Key-V, Stats), integer(V) -> Value = V ; Value = Default ).

wp_usage(S0, S1, T0, T1, Utf8Ignored, ModelSec) :-
    wp_delta(S0, S1, calls, Calls),
    wp_delta(S0, S1, prompt_tokens, Prompt),
    wp_delta(S0, S1, completion_tokens, Completion),
    Sec is round((T1 - T0) * 1000) / 1000,
    ModelSec = Sec,
    Utf8Ignored = json([calls-Calls, prompt_tokens-Prompt,
                        completion_tokens-Completion, seconds-Sec]).

wp_delta(S0, S1, Key, D) :-
    wp_pick(S0, Key, 0, A),
    wp_pick(S1, Key, 0, B),
    D is max(0, B - A).

%% ---- endpoint bridge ---------------------------------------------------

workflow_derive_one(F-Task, Options, fn(Task, Lines, Program), Made) :-
    catch(program_derive(Task, [name(F)|Options], Result), _, fail),
    Result = planned(Program, _, _),
    catch(nb_getval('$dv_final', Root-Known), _, fail),
    Root \== none,
    dv_reached(Root, Known, Cs),
    findall(Line,
            ( member(c(_, _, _, def(_, _, _, _, _, Line)), Cs),
              atom(Line), Line \== ''
            ),
            Lines),
    program_derive_concepts(Made).

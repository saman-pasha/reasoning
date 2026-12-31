%% coding/workflow/repo_transform.pl -- repository-level transformation IR.
%%
%% Deterministic existing-code changes with explicit preconditions,
%% postconditions, cross-file digest/revision constraints, generated unified
%% diff and apply check. The model never writes the patch; a Goal B caller
%% derives operation records (file, span, expected text, replacement text and
%% obligations) and this runner applies and validates them.
%%
%%     workflow_repo_transform_run(+Spec, +Options, -Report)
%%
%% Spec JSON:
%%   {"repo":"/path","revision":"optional","dry_run":true,"out":"optional",
%%    "write_dir":"optional relative root","operations":[
%%      {"kind":"replace_range","file":"src/x.pl","start_line":2,
%%       "end_line":2,"expected_text":"old clause","replacement":"new clause",
%%       "preconditions":["..."],"postconditions":["..."],"invariants":["..."]}]}
%% Kinds: replace_range, delete_range, insert_before, insert_after,
%% replace_predicate (semantic span from repo_intel definitions, requiring
%% contiguous clauses and a parseable postcondition) and
%% replace_python_function (structural function span by name and indentation,
%% with a Python AST parse postcondition).
%% Optional test_cmd runs in the transformed work tree.

:- use_module('coding/workflow/prompt_workflow.pl').
:- use_module('coding/workflow/repo_intel.pl').
:- discontiguous(rtr_operation_span/7).
:- use_module(library(json)).
:- use_module(library(os)).
:- use_module(library(process)).
:- use_module(library(sha)).

workflow_repo_transform_run(Spec, Options, Report) :-
    get_time(T0),
    catch(rtr_run(Spec, Options, T0, Report), rtr_error(Msg),
          rtr_fail_report(Spec, Options, T0, Msg, Report)).

rtr_run(Spec, Options, T0, Report) :-
    Spec = json(_),
    wp_json_get(Spec, repo, '', Repo0), rtr_atom(Repo0, RepoRaw),
    RepoRaw \== '', rtr_abs(RepoRaw, Repo), exists_directory(Repo),
    wp_json_get(Spec, out, '', Out0),
    wp_opt(Options, out, '', OutOpt0),
    ( Out0 \== '' -> OutRaw = Out0 ; OutOpt0 \== '' -> OutRaw = OutOpt0 ; OutRaw = '' ),
    ( OutRaw == '' -> get_time(Tt), Ti is round(Tt), format(atom(Out), 'coding/workflow/runs/transform-~d', [Ti])
    ; rtr_abs(OutRaw, Out) ),
    wp_ensure_dir(Out),
    wp_json_get(Spec, dry_run, @(true), DryJ0), rtr_bool(DryJ0, DryRun),
    rtr_git_info(Repo, HeadBefore, ErrBefore, StatusBefore),
    ErrBefore == '',
    wp_json_get(Spec, revision, '', Rev0), rtr_atom(Rev0, Rev),
    ( Rev == '' -> true ; sub_atom(HeadBefore, 0, _, _, Rev), Rev \== '' ),
    ( DryRun == true -> StatusBefore == [] ; true ),
    rtr_setup_work(Repo, Out, DryRun, WorkDir, _TargetUnchanged),
    rtr_base_hashes(WorkDir, BaseHashes),
    wp_json_get(Spec, operations, [], Ops),
    is_list(Ops), Ops \== [],
    rtr_apply_ops(Ops, WorkDir, [], State0, Rows, Passed, Failed),
    length(Ops, OpCount),
    forall(member(rtr_file(F, Lines, Trailing), State0),
           ( rtr_join_lines(Lines, Trailing, Text),
             rtr_write_file(WorkDir, F, Text) )),
    rtr_diff(WorkDir, Out, PatchPath, PatchBytes),
    (   DryRun == true, PatchBytes > 0
    ->  codegen_shell_quote(PatchPath, QPatch),
        codegen_shell_quote(Repo, QRepo),
        format(atom(Cmd), 'git -C ~w apply --check -- ~w', [QRepo, QPatch]),
        catch(proc_run(Cmd, 60000, _, ApplyExit), _, ApplyExit = 127),
        ( ApplyExit =:= 0 -> ApplyOk = true ; ApplyOk = false )
    ;   ApplyOk = true
    ),
    wp_json_get(Spec, test_cmd, '', TestCmd0), rtr_atom(TestCmd0, TestCmd),
    rtr_run_test(TestCmd, WorkDir, Out, TestJson, TestPass),
    rtr_git_info(WorkDir, _HeadAfterWork, _ErrAfterWork, _StatusAfterWork),
    wp_json_get(Spec, write_dir, '', WD0), rtr_atom(WD0, WriteDir),
    rtr_git_info(Repo, HeadAfterRepo, _, _StatusAfterRepo),
    ( DryRun == true -> TargetUnchangedJ = @(true), HeadAfter = HeadAfterRepo
    ; TargetUnchangedJ = @(false), HeadAfter = HeadAfterRepo
    ),
    (   Failed =:= 0, ApplyOk == true, TestPass == true
    -> Pass = true ; Pass = false
    ),
    rtr_bool_pass(Pass, PassJ),
    rtr_bool_pass(ApplyOk, ApplyOkJ),
    rtr_bool_pass(TestPass, TestPassJ),
    BaseRev = HeadBefore,
    wp_json_get(Spec, revision_after, '', _),
    RepoIr = json([kind-'repo-ir', base_revision-BaseRev,
                   base_files-BaseHashes,
                   operations- OpCount,
                   operation_contracts-Rows,
                   cross_file_constraints-json([same_base_revision-true,
                                                files-BaseHashes])]),
    Transformations = json([stage-transformations, pass-PassJ,
                            operations-Rows, count-OpCount,
                            passed-Passed, failed-Failed,
                            patch-PatchPath, patch_bytes-PatchBytes,
                            apply_check-ApplyOkJ,
                            dry_run-DryJ0, work_repo-WorkDir,
                            target_unchanged-TargetUnchangedJ]),
    Quality = json([pass-PassJ, kind-'repo-transform',
                    repository-Repo, revision_before-HeadBefore,
                    revision_after-HeadAfter, branch_before-'',
                    dry_run-DryJ0, work_repo-WorkDir,
                    target_unchanged-TargetUnchangedJ,
                    write_dir-WriteDir, operations-OpCount,
                    operations_passed-Passed, operations_failed-Failed,
                    transformations-Transformations, repo_ir-RepoIr,
                    patch-json([path-PatchPath, bytes-PatchBytes,
                                apply_check-ApplyOkJ]),
                    test-TestJson, test_pass-TestPassJ,
                    error-'']),
    wp_write_json_file(Out, 'transformations.json', Transformations),
    wp_write_json_file(Out, 'repo_ir.json', RepoIr),
    wp_write_json_file(Out, 'report.json', Quality),
    get_time(T1), Sec0 is T1 - T0, Sec is round(Sec0 * 1000) / 1000,
    Zero = json([calls-0, prompt_tokens-0, completion_tokens-0, seconds-0]),
    Report = wp_report(Pass, Quality, Zero, repo_transform, Sec, Out).

rtr_fail_report(Spec, Options, T0, Msg, Report) :-
    wp_json_get(Spec, repo, '', Repo0), catch(rtr_atom(Repo0, Repo), _, Repo = ''),
    wp_json_get(Spec, out, '', Out0), wp_opt(Options, out, '', OutOpt0),
    ( Out0 \== '' -> OutRaw = Out0 ; OutOpt0 \== '' -> OutRaw = OutOpt0 ; OutRaw = '' ),
    ( OutRaw == '' -> Out = '' ; rtr_abs(OutRaw, Out) ),
    ( Out \== '' -> catch(wp_ensure_dir(Out), _, true) ; true ),
    Quality = json([pass- @(false), kind-'repo-transform',
                    repository-Repo, error-Msg,
                    operations-0, operations_passed-0,
                    operations_failed-0, transformation_rows-[],
                    patch-json([path-'', bytes-0, apply_check- @(false)]),
                    test-json([configured- @(false), status-not_configured,
                               pass- @(false)])]),
    ( Out \== '' -> catch(wp_write_json_file(Out, 'report.json', Quality), _, true) ; true ),
    get_time(T1), Sec0 is T1 - T0, Sec is round(Sec0 * 1000) / 1000,
    Zero = json([calls-0, prompt_tokens-0, completion_tokens-0, seconds-0]),
    Report = wp_report(false, Quality, Zero, repo_transform, Sec, Out).

rtr_setup_work(Repo, Out, true, WorkDir, true) :-
    wp_file(Out, 'work', WBase), wp_ensure_dir(WBase),
    wp_file(WBase, 'repo', WorkDir),
    rtr_rm_rf(WorkDir),
    codegen_shell_quote(Repo, QRepo), codegen_shell_quote(WorkDir, QWork),
    format(atom(Cmd), 'git clone -q ~w ~w', [QRepo, QWork]),
    catch(proc_run(Cmd, 60000, _, Exit), _, Exit = 127),
    Exit =:= 0,
    ignore(rtr_git_run(WorkDir, 'remote remove origin', _)),
    wp_ensure_dir(WorkDir).
rtr_setup_work(Repo, _Out, false, Repo, false).

rtr_base_hashes(WorkDir, BaseHashes) :-
    (   rtr_git_run(WorkDir, 'ls-files', OutA) ->
        atom_string(OutA, S), split_string(S, "\n", "\r", Lines0),
        findall(F, ( member(X, Lines0), atom_string(F, X), F \== '' ), Files)
    ; Files = [] ),
    findall(json([file-F, sha256-H]),
            ( member(F, Files),
              atom_concat(WorkDir, '/', P1), atom_concat(P1, F, Path),
              catch(read_file_to_codes(Path, Codes), _, Codes = []),
              atom_codes(Text, Codes), rtr_sha(Text, H)
            ),
            BaseHashes).

rtr_apply_ops([], _WorkDir, State, State, [], 0, 0).
rtr_apply_ops([Op|Ops], WorkDir, State0, State, [Row|Rows], Passed, Failed) :-
    rtr_try_apply(Op, WorkDir, State0, State1, Row, Ok),
    rtr_apply_ops(Ops, WorkDir, State1, State, Rows, Passed1, Failed1),
    ( Ok == true -> Passed is Passed1 + 1, Failed = Failed1
    ; Passed = Passed1, Failed is Failed1 + 1
    ).

rtr_try_apply(Op, WorkDir, State0, State, Row, Ok) :-
    catch(( rtr_apply_one(Op, WorkDir, State0, State, Row), Ok = true ), E,
          ( rtr_error_text(E, Msg),
            Row = json([pass- @(false), kind-error, file-'',
                        start_line-0, end_line-0, error-Msg,
                        preconditions-[], postconditions-[], invariants-[]]),
            State = State0, Ok = false
          )), !.
rtr_try_apply(_Op, _WorkDir, State0, State0,
              json([pass- @(false), kind-error, file-'',
                    start_line-0, end_line-0, error-'operation failed',
                    preconditions-[], postconditions-[], invariants-[]]),
              false).

rtr_apply_one(Op, WorkDir, State0, State, Row) :-
    Op = json(_),
    wp_json_get(Op, kind, '', Kind0), rtr_atom(Kind0, Kind),
    wp_json_get(Op, file, '', File0), rtr_atom(File0, File),
    rtr_safe_rel(File),
    rtr_state_get(File, WorkDir, State0, Lines0, Trailing0, StateA),
    rtr_operation_span(Op, Kind, Lines0, Start, End, SpanSource, Symbol),
    rtr_join_lines(Lines0, Trailing0, OldText),
    rtr_sha(OldText, OldSha),
    wp_json_get(Op, expected_sha256, none, ExpSha0),
    ( ExpSha0 == none -> true
    ; rtr_atom(ExpSha0, ExpSha), ExpSha == OldSha
    ),
    wp_json_get(Op, expected_text, none, ExpText0),
    ( ExpText0 == none -> true
    ; rtr_atom(ExpText0, ExpText),
      rtr_check_expected_text(Lines0, Start, End, Kind, ExpText)
    ),
    rtr_apply_kind(Kind, Op, Lines0, Trailing0, Start, End, Lines1, Trailing1),
    rtr_join_lines(Lines1, Trailing1, NewText),
    rtr_sha(NewText, NewSha),
    rtr_parse_postcondition(File, NewText, ParseStatus),
    ( ParseStatus == ok ; ParseStatus == not_applicable ; throw(rtr_error('postcondition parse failed')) ),
    rtr_replace_state_file(File, Lines1, Trailing1, StateA, State),
    wp_json_get(Op, preconditions, [], Pre0),
    wp_json_get(Op, postconditions, [], Post0),
    wp_json_get(Op, invariants, [], Inv0),
    rtr_op_texts(Pre0, Pre), rtr_op_texts(Post0, Post), rtr_op_texts(Inv0, Inv),
    wp_json_get(Op, intent, '', Intent0), rtr_atom(Intent0, Intent),
    Row = json([pass- @(true), kind-Kind, file-File,
                start_line-Start, end_line-End,
                span_source-SpanSource, symbol-Symbol,
                expected_sha256-OldSha, sha256_after-NewSha,
                preconditions-Pre, postconditions-Post, invariants-Inv,
                parse_status-ParseStatus, intent-Intent]).

%% Semantic span resolution for replace_predicate: the analyzer's definitions
%% in the current file state determine the clause range; other definitions
%% may not lie inside that range (no silently deleting another predicate).
rtr_operation_span(Op, replace_predicate, Lines0, Start, End, repo_intel, Symbol) :- !,
    wp_json_get(Op, name, '', Name0), rtr_atom(Name0, Name),
    wp_json_get(Op, arity, 0, Arity),
    ( atom(Name), Name \== '', integer(Arity), Arity >= 0
    ->  true
    ;   throw(rtr_error('replace_predicate requires name and integer arity'))
    ),
    format(atom(Symbol), '~w/~w', [Name, Arity]),
    rtr_join_lines(Lines0, false, Text),
    catch(repository_intel_text_definitions(Text, Defs), E,
          ( rtr_error_text(E, Msg),
            format(atom(Full), 'semantic span analysis failed: ~w', [Msg]),
            throw(rtr_error(Full)) )),
    findall(L-E, ( member(def(N, A, '<text>', L, E), Defs),
                   N == Name, A =:= Arity ), Spans),
    ( Spans == [] ->
        format(atom(Msg), 'predicate ~w is not defined in the file state', [Symbol]),
        throw(rtr_error(Msg))
    ; true
    ),
    rtr_spans_bounds(Spans, Start, End),
    length(Lines0, NLines),
    ( Start >= 1, End >= Start, End =< NLines -> true
    ; throw(rtr_error('semantic predicate span is outside file bounds'))
    ),
    findall(N2/A2,
            ( member(def(N2, A2, '<text>', L2, E2), Defs),
              \+ (N2 == Name, A2 =:= Arity),
              L2 =< End, E2 >= Start ),
            Conflicts),
    ( Conflicts == [] -> true
    ; format(atom(Msg), 'predicate ~w clauses are not contiguous with definitions ~w', [Symbol, Conflicts]),
      throw(rtr_error(Msg))
    ).
%% Structural Python function span: unique def/async def line by name, then
%% its indented block through the last nonblank line (nested defs included;
%% decorators and blank separators stay outside).
rtr_operation_span(Op, replace_python_function, Lines0, Start, End, repo_python_function, Name) :- !,
    wp_json_get(Op, name, '', Name0), rtr_atom(Name0, Name),
    ( atom(Name), Name \== ''
    ->  true
    ;   throw(rtr_error('replace_python_function requires a function name'))
    ),
    findall(I, ( nth1(I, Lines0, Line), rtr_py_def_line(Line, Name) ), Starts),
    (   Starts = [Start]
    ->  true
    ;   Starts == [] ->
        format(atom(Msg), 'python function ~w is not defined in the file state', [Name]),
        throw(rtr_error(Msg))
    ;   format(atom(Msg), 'python function ~w has multiple definitions ~w', [Name, Starts]),
        throw(rtr_error(Msg))
    ),
    nth1(Start, Lines0, DefLine),
    rtr_py_indent(DefLine, Indent),
    length(Lines0, NLines),
    rtr_py_block_end(Lines0, Start, NLines, Indent, Start, End).

rtr_py_def_line(Line, Name) :-
    rtr_py_rest_after_indent(Line, Body),
    ( sub_atom(Body, 0, 4, _, 'def ') -> Skip = 4
    ; sub_atom(Body, 0, 10, _, 'async def ') -> Skip = 10
    ; fail
    ),
    sub_atom(Body, Skip, _, 0, AfterKw),
    AfterKw \== '',
    sub_atom(AfterKw, Pos, 1, _, '('),
    sub_atom(AfterKw, 0, Pos, _, RawName),
    rtr_trim_atom(RawName, Name),
    Name \== ''.

rtr_py_indent(Line, Indent) :-
    atom_codes(Line, Codes),
    rtr_count_space_codes(Codes, 0, Indent).

rtr_count_space_codes([C|Cs], N, I) :-
    ( C =:= 32 ; C =:= 9 ), !,
    N1 is N + 1,
    rtr_count_space_codes(Cs, N1, I).
rtr_count_space_codes(_, N, N).

rtr_py_rest_after_indent(Line, Body) :-
    atom_codes(Line, Codes),
    rtr_drop_space_codes(Codes, Rest),
    atom_codes(Body, Rest).

rtr_drop_space_codes([C|Cs], Rest) :-
    ( C =:= 32 ; C =:= 9 ), !,
    rtr_drop_space_codes(Cs, Rest).
rtr_drop_space_codes(Cs, Cs).

rtr_py_block_end(_, I, N, _, Last, Last) :-
    I >= N, !.
rtr_py_block_end(Lines, I, N, DefIndent, Last0, End) :-
    I1 is I + 1,
    nth1(I1, Lines, Line),
    (   Line == ''
    ->  Last1 = Last0
    ;   rtr_py_indent(Line, Indent),
        ( Indent =< DefIndent
        ->  End = Last0
        ;   Last1 = I1
        )
    ),
    ( var(End) -> rtr_py_block_end(Lines, I1, N, DefIndent, Last1, End) ; true ).

rtr_trim_atom(A, T) :-
    (   catch(( atom_string(A, S), split_string(S, "", " \t\r\n", [T0]),
                atom_string(T, T0) ), _, fail)
    ->  true
    ;   T = A
    ).

rtr_operation_span(Op, _Kind, _Lines0, Start, End, line_range, '') :-
    wp_json_get(Op, start_line, 0, Start0),
    wp_json_get(Op, end_line, Start0, End0),
    ( integer(Start0), integer(End0) -> Start = Start0, End = End0
    ; throw(rtr_error('operation requires integer start_line/end_line')) ).

rtr_spans_bounds([], none, none).
rtr_spans_bounds([L-E|Rest], Start, End) :-
    rtr_spans_bounds(Rest, S1, E1),
    ( S1 == none -> Start = L, End = E
    ; ( L < S1 -> Start = L ; Start = S1 ),
      ( E > E1 -> End = E ; End = E1 )
    ).

rtr_check_expected_text(Lines, Start, End, Kind, Exp) :-
    ( memberchk(Kind, [replace_range, replace_predicate, replace_python_function]) -> true ; fail ), !,
    rtr_slice(Lines, Start, End, Seg),
    rtr_join_lines(Seg, false, Got),
    ( Got == Exp ; throw(rtr_error('expected_text does not match target span')) ).
rtr_check_expected_text(_, _, _, _, _).

rtr_apply_kind(replace_range, Op, Lines0, Trailing0, Start, End, Lines, Trailing0) :-
    rtr_validate_span(Lines0, Start, End),
    B is Start - 1, L is End - Start + 1,
    rtr_split_at(Lines0, B, Pre, Rest),
    rtr_split_at(Rest, L, _Old, Post),
    rtr_replacement_lines(Op, RepLines),
    append(Pre, RepLines, Pre1), append(Pre1, Post, Lines).
rtr_apply_kind(replace_predicate, Op, Lines0, Trailing0, Start, End, Lines, Trailing0) :-
    rtr_validate_span(Lines0, Start, End),
    B is Start - 1, L is End - Start + 1,
    rtr_split_at(Lines0, B, Pre, Rest),
    rtr_split_at(Rest, L, _Old, Post),
    rtr_replacement_lines(Op, RepLines),
    append(Pre, RepLines, Pre1), append(Pre1, Post, Lines).
rtr_apply_kind(replace_python_function, Op, Lines0, Trailing0, Start, End, Lines, Trailing0) :-
    rtr_validate_span(Lines0, Start, End),
    B is Start - 1, L is End - Start + 1,
    rtr_split_at(Lines0, B, Pre, Rest),
    rtr_split_at(Rest, L, _Old, Post),
    rtr_replacement_lines(Op, RepLines),
    append(Pre, RepLines, Pre1), append(Pre1, Post, Lines).
rtr_apply_kind(delete_range, _Op, Lines0, Trailing0, Start, End, Lines, Trailing0) :-
    rtr_validate_span(Lines0, Start, End),
    B is Start - 1, L is End - Start + 1,
    rtr_split_at(Lines0, B, Pre, Rest),
    rtr_split_at(Rest, L, _Del, Post),
    append(Pre, Post, Lines).
rtr_apply_kind(insert_before, Op, Lines0, Trailing0, Start, _End, Lines, Trailing0) :-
    Start >= 1, length(Lines0, N), Start =< N + 1,
    B is Start - 1,
    rtr_split_at(Lines0, B, Pre, Post),
    rtr_replacement_lines(Op, RepLines),
    append(Pre, RepLines, Pre1), append(Pre1, Post, Lines).
rtr_apply_kind(insert_after, Op, Lines0, Trailing0, End, _End2, Lines, Trailing0) :-
    End >= 1, length(Lines0, N), End =< N,
    rtr_split_at(Lines0, End, Pre, Post),
    rtr_replacement_lines(Op, RepLines),
    append(Pre, RepLines, Pre1), append(Pre1, Post, Lines).
rtr_apply_kind(K, _, _, _, _, _, _, _) :-
    format(atom(M), 'unsupported transformation kind ~w', [K]),
    throw(rtr_error(M)).

rtr_replacement_lines(Op, RepLines) :-
    wp_json_get(Op, replacement, '', Rep0), rtr_atom(Rep0, Rep),
    rtr_split_lines_opt(Rep, RepLines, _).

rtr_validate_span(Lines, Start, End) :-
    Start >= 1, End >= Start, length(Lines, N), End =< N.

rtr_split_at(Lines, N, Pre, Post) :-
    ( N =< 0 -> Pre = [], Post = Lines
    ; length(Pre, N), append(Pre, Post, Lines) ).

rtr_slice(Lines, Start, End, Seg) :-
    B is Start - 1, L is End - Start + 1,
    rtr_split_at(Lines, B, _Pre, Rest),
    rtr_split_at(Rest, L, Seg, _Post).

rtr_split_lines_opt(Text, Lines, Trailing) :-
    ( Text == '' -> Lines = [], Trailing = false
    ; atom_string(Text, S),
      (   sub_atom(S, _, 1, 0, '\n')
      ->  atom_length(S, Len), M is Len - 1, sub_atom(S, 0, M, 1, S0),
          split_string(S0, "\n", "\r", Raw), Trailing = true
      ;   split_string(S, "\n", "\r", Raw), Trailing = false
      ),
      findall(L, ( member(X, Raw), atom_string(L, X) ), Lines)
    ).

rtr_state_get(File, WorkDir, State0, Lines, Trailing, State) :-
    ( memberchk(rtr_file(File, Lines0, Trailing0), State0)
    -> Lines = Lines0, Trailing = Trailing0, State = State0
    ;  atom_concat(WorkDir, '/', P1), atom_concat(P1, File, Path),
       exists_file(Path),
       catch(read_file_to_codes(Path, Codes), _, fail),
       atom_codes(Text, Codes),
       rtr_split_lines_opt(Text, Lines, Trailing),
       State = [rtr_file(File, Lines, Trailing)|State0]
    ).

rtr_replace_state_file(File, Lines, Trailing, State0, State) :-
    ( select(rtr_file(File,_,_), State0, Rest) -> true ; Rest = State0 ),
    State = [rtr_file(File, Lines, Trailing)|Rest].

rtr_join_lines(Lines, Trailing, Atom) :-
    atomic_list_concat(Lines, '\n', A0),
    ( Trailing == true -> atom_concat(A0, '\n', Atom) ; Atom = A0 ).

rtr_write_file(WorkDir, File, Text) :-
    atom_concat(WorkDir, '/', P1), atom_concat(P1, File, Path),
    wp_ensure_parent_dir(Path),
    atom_codes(Text, Codes),
    write_file_from_codes(Path, Codes).

rtr_diff(WorkDir, Out, PatchPath, PatchBytes) :-
    wp_file(Out, 'changes.patch', PatchPath),
    codegen_shell_quote(WorkDir, Q), codegen_shell_quote(PatchPath, QP),
    format(atom(Cmd), 'git -C ~w diff --no-color > ~w 2>/dev/null', [Q, QP]),
    catch(proc_run(Cmd, 60000, _, _), _, true),
    catch(read_file_to_codes(PatchPath, Codes), _, Codes = []),
    length(Codes, PatchBytes).

rtr_parse_postcondition(File, Text, Status) :-
    atomic_list_concat(Parts, '.', File),
    last(Parts, Ext),
    ( Ext == pl -> rtr_parse_cocolog(Text, Status)
    ; Ext == py -> rtr_parse_python(Text, Status)
    ; Status = not_applicable
    ).
rtr_parse_python(Text, Status) :-
    os_pid(Pid),
    format(atom(Tmp), '/tmp/bugyguard-parse-~w.py', [Pid]),
    atom_codes(Text, Codes),
    (   catch(write_file_from_codes(Tmp, Codes), _, fail)
    ->  codegen_shell_quote(Tmp, QT),
        format(atom(Cmd), 'python3 -c "import ast,sys; ast.parse(open(sys.argv[1]).read())" ~w 2>&1', [QT]),
        catch(proc_run(Cmd, 30000, OutCodes, Exit), E,
              ( format(atom(OutA), 'raised ~q', [E]), atom_codes(OutA, OutCodes), Exit = 127 )),
        (   Exit =:= 0
        ->  Status = ok
        ;   atom_codes(Out0, OutCodes),
            rtr_trim_atom(Out0, OutT),
            ( OutT == '' -> Msg = 'python syntax check failed' ; Msg = OutT ),
            format(atom(Status), 'parse error: ~w', [Msg])
        ),
        format(atom(Rm), 'rm -f ~w', [QT]),
        catch(proc_run(Rm, 30000, _, _), _, true)
    ;   Status = 'parse error: cannot write temporary Python file'
    ).
rtr_parse_cocolog(Text, Status) :-
    atom_string(Text, TS),
    catch(open_string(TS, S), _, fail), !,
    catch(rtr_parse_loop(S, Status), E, (format(atom(Status), 'parse error: ~q', [E]))),
    close(S).
rtr_parse_cocolog(_, 'parse error: unreadable').
rtr_parse_loop(S, Status) :-
    catch(read_term(S, T, []), E, T = bad_term(E)),
    ( T == end_of_file -> Status = ok
    ; T = bad_term(E2) -> format(atom(Status), 'parse error: ~q', [E2])
    ; rtr_parse_loop(S, Status)
    ).

rtr_run_test('', _WorkDir, _Out, json([configured- @(false),
             status-not_configured, pass- @(false)]), true) :- !.
rtr_run_test(Cmd, WorkDir, Out, TestJson, Pass) :-
    wp_file(Out, 'tests.log', LogPath),
    codegen_shell_quote(WorkDir, Q), codegen_shell_quote(LogPath, QL),
    format(atom(Full), '( cd ~w && ~w ) > ~w 2>&1',
           [Q, Cmd, QL]),
    catch(proc_run(Full, 120000, _, Exit), _, Exit = 127),
    catch(read_file_to_codes(LogPath, Codes), _, Codes = []),
    length(Codes, Chars), wp_tail_codes(Codes, 600, TailCodes),
    atom_codes(Tail, TailCodes),
    ( Exit =:= 0 -> Pass = true, Status = passed
    ; Pass = false, Status = failed ),
    rtr_bool_pass(Pass, PassJ),
    TestJson = json([configured- @(true), status-Status, pass-PassJ,
                     command-Cmd, dir-WorkDir, exit-Exit,
                     log-LogPath, log_chars-Chars, log_tail-Tail]).

rtr_git_info(Repo, Head, Err, Status) :-
    catch(rtr_git_run(Repo, 'rev-parse HEAD', Head0), _, (Head0 = '', Err = 'git rev-parse failed')),
    ( var(Err) -> Err = '' ; true ),
    Head = Head0,
    (   catch(rtr_git_run(Repo, 'status --porcelain', Status0), _, fail)
    ->  rtr_lines(Status0, Status)
    ;   Status = ['git status failed']
    ).

rtr_lines(Atom, Lines) :-
    atom_string(Atom, S),
    split_string(S, "\n", "\r", Raw),
    findall(A, ( member(X, Raw), atom_string(A, X), A \== '' ), Lines).

rtr_git_run(Dir, Args, OutAtom) :-
    codegen_shell_quote(Dir, Q),
    format(atom(Cmd), 'git -C ~w ~w 2>/dev/null', [Q, Args]),
    catch(proc_run(Cmd, 30000, Codes, Exit), _, Exit = 127),
    Exit =:= 0,
    atom_codes(A0, Codes), rtr_trim(A0, OutAtom).

rtr_trim(A, T) :-
    ( catch(( atom_string(A, S), split_string(S, "", " \t\r\n", [T0]), atom_string(T, T0) ), _, fail)
    -> true ; T = A ).

rtr_abs(P, A) :-
    ( sub_atom(P, 0, 1, _, '/') -> A = P
    ; working_directory(Cwd, Cwd),
      ( Cwd == '/' -> atom_concat('/', P, A) ; atom_concat(Cwd, '/', C1), atom_concat(C1, P, A) )
    ).

rtr_safe_rel(P) :-
    atom(P), P \== '',
    \+ sub_atom(P, 0, 1, _, '/'),
    \+ sub_atom(P, _, 1, _, '\\'),
    atomic_list_concat(Parts, '/', P),
    forall(member(X, Parts), ( X \== '', X \== '.', X \== '..' )).

rtr_atom(X, A) :-
    ( atom(X) -> A = X ; string(X) -> atom_string(A, X) ; format(atom(A), '~w', [X]) ).
rtr_bool(@(true), true) :- !.
rtr_bool(true, true) :- !.
rtr_bool(@(false), false) :- !.
rtr_bool(false, false) :- !.
rtr_bool(_, false).
rtr_bool_pass(true, @(true)) :- !.
rtr_bool_pass(false, @(false)) :- !.
rtr_error_text(rtr_error(M), M) :- !.
rtr_error_text(E, M) :- format(atom(M), '~q', [E]).

rtr_sha(Text, Hex) :-
    catch(( sha_hash(sha256, Text, H0), rtr_atom(H0, Hex) ), _, fail), !,
    Hex \== ''.
rtr_sha(_, '').

rtr_op_texts([], []).
rtr_op_texts([X|Xs], [A|As]) :- rtr_atom(X, A), rtr_op_texts(Xs, As).

rtr_rm_rf(Path) :-
    ( ( exists_directory(Path) ; exists_file(Path) )
    -> codegen_shell_quote(Path, Q), format(atom(Cmd), 'rm -rf ~w', [Q]),
       catch(proc_run(Cmd, 30000, _, _), _, true)
    ; true ).

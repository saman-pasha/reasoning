%% coding/workflow/repo_transform.pl -- repository-level transformation IR.
%%
%% Deterministic existing-code changes with explicit preconditions,
%% postconditions, cross-file digest/revision constraints, generated unified
%% diff and apply check. The model never writes the patch; a Goal B caller
%% derives operation records (file, span, expected text, replacement text and
%% obligations) and this runner applies and validates them. Every byte of a
%% file that an operation does not name stays as it is.
%%
%%     workflow_repo_transform_run(+Spec, +Options, -Report)
%%
%% Options: out(Dir), before the spec's; test_timeout(Ms) for test_cmd (120000).
%%
%% Spec JSON:
%%   {"repo":"/path","revision":"optional","dry_run":true,"out":"optional",
%%    "write_dir":"optional relative root of the files","operations":[
%%      {"kind":"replace_range","file":"src/x.pl","start_line":2,
%%       "end_line":2,"expected_text":"old clause","replacement":"new clause",
%%       "expected_sha256":"optional digest of the file before the operation",
%%       "preconditions":["..."],"postconditions":["..."],"invariants":["..."]}]}
%% Kinds: replace_range, delete_range, insert_before (start_line),
%% insert_after (end_line), replace_predicate (semantic span from repo_intel
%% definitions, requiring contiguous clauses with nothing else among them)
%% and replace_python_function (the span that Python's own parser gives the
%% one function of that name; decorators stay outside). A .pl or .py file
%% must read after the change as it did before.
%%
%% What is checked: expected_text and expected_sha256 before each operation,
%% of every kind; the span; the parse, and that no other definition is lost;
%% then test_cmd in the transformed tree. The texts in preconditions,
%% postconditions and invariants are the caller's notes: they are copied
%% into the report, and nothing checks them.
%%
%% A dry run, the default, works in a clone of a repository with no
%% uncommitted change. Only "dry_run": false writes in the repository
%% itself: nothing unless each operation passes, and where the test then
%% fails each file has its old bytes again.

:- use_module('coding/workflow/prompt_workflow.pl').
:- use_module('coding/workflow/repo_intel.pl').
:- use_module(library(json)).
:- use_module(library(os)).
:- use_module(library(process)).

%% Every run has a report: where it cannot begin or go on, the reason is its
%% error. In a directory that is refused nothing is written, and its name is ''.
workflow_repo_transform_run(Spec, Options, Report) :-
    get_time(T0),
    rtr_out(Spec, Options, Out),
    wp_opt(Options, test_timeout, 120000, Ms),
    (   catch(( rtr_own_out(Spec, Out), rtr_run(Spec, Out, Ms, T0, Report0) ), E,
              ( rtr_error_text(E, Msg), wp_out_for(E, Out, Place),
                rtr_fail_report(Spec, Place, T0, Msg, Report0) ))
    ->  Report = Report0
    ;   rtr_fail_report(Spec, Out, T0, 'the transformation failed without a result', Report)
    ).

rtr_need(Goal, _) :- call(Goal), !.
rtr_need(_, Msg) :- throw(rtr_error(Msg)).

rtr_refuse(Format, Args) :- format(atom(Msg), Format, Args), throw(rtr_error(Msg)).

%% The caller's directory, the spec's, or a new one. It is absolute: git, the
%% test and the patch check run in other directories.
rtr_out(Spec, Options, Out) :-
    wp_opt(Options, out, '', Opt0), rtr_atom(Opt0, Opt),
    rtr_spec_text(Spec, out, Own),
    ( member(Raw, [Opt, Own]), Raw \== '' -> rtr_abs(Raw, Out) ; wp_runs_dir(transform, Out) ).

%% A run in the repository itself that was stopped left its change there, no
%% report, and the patch that takes it back: no later run writes over that one.
rtr_own_out(Spec, Out) :-
    rtr_spec_text(Spec, repo, Repo),
    wp_own_out(Out, Repo, ['report.json']),
    wp_file(Out, 'report.json', Report), wp_file(Out, 'changes.patch', Patch),
    codegen_shell_quote(Repo, QRepo), codegen_shell_quote(Patch, QPatch),
    format(atom(Back), 'git -C ~w apply -R --whitespace=nowarn ~w', [QRepo, QPatch]),
    format(atom(Check), 'test -s ~w && ~w --check', [QPatch, Back]),
    (   Repo \== '', \+ exists_file(Report), rtr_shell(Check)
    ->  rtr_refuse_out('the repository has a change that no report tells of, as where a run was stopped: `~w` takes it back, or name another output directory', [Back])
    ;   true
    ).

rtr_refuse_out(Format, Args) :- format(atom(Msg), Format, Args), throw(wp_bad_paths(Msg)).

rtr_run(Spec, Out, Ms, T0, Report) :-
    rtr_need(Spec = json(_), 'the spec must be a JSON object'),
    rtr_spec_text(Spec, repo, RepoRaw),
    rtr_need(RepoRaw \== '', 'no repo is given'),
    rtr_abs(RepoRaw, Repo),
    rtr_need(exists_directory(Repo), 'the repository does not exist'),
    rtr_operations(Spec, WriteDir, Ops),
    wp_switch(Spec, dry_run, true, DryRun),
    rtr_bool_pass(DryRun, DryJ),
    wp_ensure_dir(Out),
    rtr_need(exists_directory(Out), 'the output directory cannot be made'),
    rtr_need(rtr_git_info(Repo, HeadBefore, StatusBefore),
             'the repository has no commit that git can read'),
    rtr_spec_text(Spec, revision, Rev),
    rtr_need(( Rev == '' ; rtr_commit(Repo, Rev, HeadBefore) ),
             'the repository is not at the revision of the spec'),
    rtr_need(( DryRun == false ; StatusBefore == [] ),
             'the repository has changes that are not committed'),
    rtr_setup_work(Repo, Out, DryRun, WorkDir),
    Ctx = ctx(WorkDir, Out),
    rtr_base_hashes(WorkDir, BaseHashes),
    rtr_apply_ops(Ops, Ctx, [], State, Rows, Passed, Failed),
    length(Ops, OpCount),
    rtr_spec_text(Spec, test_cmd, TestCmd0),
    ( rtr_trim(TestCmd0, '') -> TestCmd = '' ; TestCmd = TestCmd0 ),    % blanks test nothing
    ( DryRun == false, Failed > 0 -> Files = [] ; rtr_changed(State, Files) ),
    rtr_deliver(DryRun, Failed, Ctx, Files, TestCmd, Ms, PatchPath, PatchBytes, TestJson, TestPass),
    rtr_apply_check(DryRun, Repo, PatchPath, PatchBytes, ApplyOk),
    rtr_git_run(Repo, 'rev-parse HEAD', HeadAfter),
    ( DryRun == true -> Own = [] ; Own = Files ),
    ( rtr_unchanged(Repo, HeadBefore, StatusBefore, Own) -> Same = true ; Same = false ),
    (   Failed =:= 0, ApplyOk \== false, TestPass \== false
    ->  Pass = true ; Pass = false
    ),
    rtr_why(Pass, Rows, ApplyOk, TestJson, Error),
    rtr_bool_pass(Pass, PassJ),
    rtr_bool_pass(ApplyOk, ApplyOkJ),
    rtr_bool_pass(TestPass, TestPassJ),
    rtr_bool_pass(Same, TargetUnchangedJ),
    BaseRev = HeadBefore,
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
                            dry_run-DryJ, work_repo-WorkDir,
                            target_unchanged-TargetUnchangedJ]),
    Quality = json([pass-PassJ, kind-'repo-transform',
                    repository-Repo, revision_before-HeadBefore,
                    revision_after-HeadAfter, branch_before-'',
                    dry_run-DryJ, work_repo-WorkDir,
                    target_unchanged-TargetUnchangedJ,
                    write_dir-WriteDir, operations-OpCount,
                    operations_passed-Passed, operations_failed-Failed,
                    transformations-Transformations, repo_ir-RepoIr,
                    patch-json([path-PatchPath, bytes-PatchBytes,
                                apply_check-ApplyOkJ]),
                    test-TestJson, test_pass-TestPassJ,
                    error-Error]),
    (   catch(( wp_write_json_file(Out, 'transformations.json', Transformations),
                wp_write_json_file(Out, 'repo_ir.json', RepoIr),
                wp_write_json_file(Out, 'report.json', Quality) ), _, fail)
    ->  true
    ;   ( DryRun == false -> rtr_restore(Files, Ctx, Kept) ; Kept = [] ),      % no change stays that no report tells of
        rtr_kept_text('the report cannot be written: no file of the repository is changed', Kept, Unwritten),
        throw(rtr_error(Unwritten))
    ),
    get_time(T1), Sec0 is T1 - T0, Sec is round(Sec0 * 1000) / 1000,
    Zero = json([calls-0, prompt_tokens-0, completion_tokens-0, seconds-0]),
    Report = wp_report(Pass, Quality, Zero, repo_transform, Sec, Out).

rtr_fail_report(Spec, Out, T0, Msg, Report) :-
    rtr_spec_text(Spec, repo, Repo),
    Quality = json([pass- @(false), kind-'repo-transform',
                    repository-Repo, error-Msg,
                    operations-0, operations_passed-0,
                    operations_failed-0, transformation_rows-[],
                    patch-json([path-'', bytes-0, apply_check- @(null)]),
                    test-json([configured- @(false), status-not_configured,
                               pass- @(false)]), test_pass- @(null)]),
    ( Out \== '', catch(( wp_ensure_dir(Out), wp_write_json_file(Out, 'report.json', Quality) ), _, true) -> true ; true ),
    get_time(T1), Sec0 is T1 - T0, Sec is round(Sec0 * 1000) / 1000,
    Zero = json([calls-0, prompt_tokens-0, completion_tokens-0, seconds-0]),
    Report = wp_report(false, Quality, Zero, repo_transform, Sec, Out).

%% Why a run that came to its end does not pass.
rtr_why(true, _, _, _, '') :- !.
rtr_why(_, Rows, _, _, Error) :-
    nth1(I, Rows, Row), wp_json_get(Row, pass, @(false), @(false)), !,
    wp_json_get(Row, error, '', E),
    format(atom(Error), 'operation ~d: ~w', [I, E]).
rtr_why(_, _, false, _, 'the patch does not apply to the repository') :- !.
rtr_why(_, _, _, TestJson, Error) :-
    wp_json_get(TestJson, exit, 127, Exit),
    format(atom(Failed), 'the test command failed with exit ~w', [Exit]),
    wp_json_get(TestJson, changed_since_kept_in, [], Kept),
    rtr_kept_text(Failed, Kept, Error).

rtr_kept_text(Text, [], Text) :- !.
rtr_kept_text(Text0, Kept, Text) :-
    atomic_list_concat(Kept, ', ', Places),
    format(atom(Text), '~w; a file was changed after this run wrote it: that text is in ~w', [Text0, Places]).

%% The operations, their files below write_dir where the spec has one.
rtr_operations(Spec, WriteDir, Ops) :-
    wp_json_get(Spec, operations, [], Ops0),
    rtr_need(( is_list(Ops0), Ops0 \== [] ), 'no operations are given'),
    rtr_spec_text(Spec, write_dir, WriteDir),
    (   memberchk(WriteDir, ['', '.']) -> Ops = Ops0
    ;   ( atom_concat(Root, '/', WriteDir) -> true ; Root = WriteDir ),
        rtr_need(rtr_safe_rel(Root), 'write_dir must be a path inside the repository'),
        findall(Op, ( member(Op0, Ops0), rtr_below(Root, Op0, Op) ), Ops)
    ).

rtr_below(Root, Op0, Op) :-
    (   Op0 = json(Ps), memberchk(file-File0, Ps), rtr_atom(File0, File1)
    ->  wp_file(Root, File1, File), wp_json_replace(Op0, file, File, Op)
    ;   Op = Op0
    ).

%% A dry run has a copy of its own, OUT/work/repo or the first of repo-1,
%% repo-2, ... that is not there. No copy is removed: one of an earlier run can
%% hold work of the user's, or be the repository of this run.
rtr_setup_work(Repo, Out, true, WorkDir) :-
    wp_file(Out, 'work', WBase), wp_ensure_dir(WBase),
    wp_file(WBase, 'repo', Base),
    (   catch(wp_fresh_dir(Base, 0, WorkDir), _, fail) -> true
    ;   rtr_refuse('no copy of the repository can be made below ~w', [WBase])
    ),
    codegen_shell_quote(Repo, QRepo), codegen_shell_quote(WorkDir, QWork),
    format(atom(Cmd), 'git clone -q ~w ~w', [QRepo, QWork]),
    catch(proc_run(Cmd, 60000, _, Exit), _, Exit = 127),
    rtr_need(Exit =:= 0, 'git cannot clone the repository'),
    ignore(rtr_git_run(WorkDir, 'remote remove origin', _)).
rtr_setup_work(Repo, _Out, false, Repo).

rtr_base_hashes(WorkDir, BaseHashes) :-
    rtr_need(rtr_tracked(WorkDir, Files), 'git cannot list the files of the repository'),
    findall(json([file-Name, sha256-H]),
            ( member(F, Files), wp_file(WorkDir, F, Path),
              ( exists_file(Path), rtr_file_sha(Path, H0) -> H = H0 ; H = '' ),
              atom_codes(F, Cs0), wp_text_codes(Cs0, Cs), atom_codes(Name, Cs)    % a name is any bytes
            ),
            BaseHashes).

%% -z: git writes a name that is not plain ASCII in quotes else.
rtr_tracked(Dir, Files) :-
    codegen_shell_quote(Dir, Q),
    format(atom(Cmd), 'git -C ~w ls-files -z 2>/dev/null', [Q]),
    catch(proc_run(Cmd, 60000, Codes, 0), _, fail),
    rtr_names(Codes, Files).

rtr_names([], []) :- !.
rtr_names(Codes, [F|Fs]) :-
    append(Cs, [0|Rest], Codes), !,
    atom_codes(F, Cs), rtr_names(Rest, Fs).

rtr_apply_ops([], _Ctx, State, State, [], 0, 0).
rtr_apply_ops([Op|Ops], Ctx, State0, State, [Row|Rows], Passed, Failed) :-
    rtr_try_apply(Op, Ctx, State0, State1, Row, Ok),
    rtr_apply_ops(Ops, Ctx, State1, State, Rows, Passed1, Failed1),
    ( Ok == true -> Passed is Passed1 + 1, Failed = Failed1
    ; Passed = Passed1, Failed is Failed1 + 1
    ).

rtr_try_apply(Op, Ctx, State0, State, Row, Ok) :-
    catch(( rtr_apply_one(Op, Ctx, State0, State, Row), Ok = true ), E,
          ( rtr_error_text(E, Msg),
            Row = json([pass- @(false), kind-error, file-'',
                        start_line-0, end_line-0, error-Msg,
                        preconditions-[], postconditions-[], invariants-[]]),
            State = State0, Ok = false
          )), !.
rtr_try_apply(_Op, _Ctx, State0, State0,
              json([pass- @(false), kind-error, file-'',
                    start_line-0, end_line-0, error-'operation failed',
                    preconditions-[], postconditions-[], invariants-[]]),
              false).

rtr_apply_one(Op, Ctx, State0, State, Row) :-
    rtr_need(Op = json(_), 'an operation must be an object'),
    wp_json_get(Op, kind, '', Kind0), rtr_atom(Kind0, Kind),
    (   memberchk(Kind, [replace_range, delete_range, insert_before, insert_after,
                         replace_predicate, replace_python_function])
    ->  true
    ;   rtr_refuse('unsupported transformation kind ~w', [Kind])
    ),
    wp_json_get(Op, file, '', File0), rtr_atom(File0, File),
    rtr_need(rtr_safe_rel(File), 'the file must be a path inside the repository'),
    rtr_state_get(File, Ctx, State0, Key, Mark, Lines0, StateA),
    rtr_join_lines(Mark, Lines0, OldText),
    rtr_sha(Ctx, OldText, OldSha),
    (   rtr_text_field(Op, expected_sha256, ExpSha0)
    ->  downcase_atom(ExpSha0, ExpSha),
        rtr_need(ExpSha == OldSha, 'expected_sha256 does not match the file')
    ;   true
    ),
    rtr_operation_span(Kind, Op, Ctx, Lines0, OldText, Start, End, SpanSource, Symbol),
    ( rtr_text_field(Op, expected_text, ExpText) -> rtr_check_expected_text(Lines0, Start, End, ExpText) ; true ),
    rtr_apply_kind(Kind, Op, Lines0, Start, End, Lines1),
    rtr_join_lines(Mark, Lines1, NewText),
    rtr_sha(Ctx, NewText, NewSha),
    rtr_parse_postcondition(Ctx, Key, OldText, NewText, ParseStatus),
    rtr_others_stand(Kind, Op, Ctx, Start, End, OldText, NewText, Comments),
    rtr_replace_state_file(Key, Lines1, StateA, State),
    wp_json_get(Op, preconditions, [], Pre0),
    wp_json_get(Op, postconditions, [], Post0),
    wp_json_get(Op, invariants, [], Inv0),
    rtr_op_texts(Pre0, Pre), rtr_op_texts(Post0, Post), rtr_op_texts(Inv0, Inv),
    rtr_spec_text(Op, intent, Intent),
    Row = json([pass- @(true), kind-Kind, file-File,
                start_line-Start, end_line-End,
                span_source-SpanSource, symbol-Symbol, comment_lines-Comments,
                expected_sha256-OldSha, sha256_after-NewSha,
                preconditions-Pre, postconditions-Post, invariants-Inv,
                contract_texts-'recorded, not checked',
                parse_status-ParseStatus, intent-Intent]).

%% rtr_text_field(+Op, +Key, -Text): fails where the operation has no such
%% field. One that is there and no text is refused: a condition of the caller
%% is never passed by.
rtr_text_field(Op, Key, Text) :-
    Op = json(Ps), memberchk(Key-V, Ps),
    (   ( atom(V) ; string(V) ; number(V) ) -> rtr_atom(V, Text)
    ;   rtr_refuse('~w must be a text', [Key])
    ).

%% Semantic span resolution for replace_predicate: the analyzer's definitions
%% in the current file state determine the clause range; other definitions
%% and directives may not lie inside that range (no silently deleting
%% another predicate). Comments between the clauses go with them: the row
%% names their lines.
rtr_operation_span(replace_predicate, Op, _Ctx, _Lines0, Text, Start, End, repo_intel, Symbol) :- !,
    wp_json_get(Op, name, '', Name0), rtr_atom(Name0, Name),
    wp_json_get(Op, arity, none, Arity),
    ( atom(Name), Name \== '', integer(Arity), Arity >= 0
    ->  true
    ;   throw(rtr_error('replace_predicate requires name and integer arity'))
    ),
    format(atom(Symbol), '~w/~w', [Name, Arity]),
    catch(repository_intel_text_definitions(Text, Defs), E,
          ( rtr_error_text(E, Why), rtr_refuse('semantic span analysis failed: ~w', [Why]) )),
    findall(L-E1, ( member(def(N, A, '<text>', L, E1), Defs),
                    N == Name, A =:= Arity ), Spans),
    ( Spans == [] -> rtr_refuse('predicate ~w is not defined in the file state', [Symbol]) ; true ),
    rtr_spans_bounds(Spans, Start, End),
    findall(What,
            ( member(def(N2, A2, '<text>', L2, E2), Defs),
              \+ (N2 == Name, A2 =:= Arity),
              L2 =< End, E2 >= Start,
              ( N2 == (:-) -> What = directive ; What = N2/A2 ) ),
            Conflicts),
    ( Conflicts == [] -> true
    ; rtr_refuse('predicate ~w clauses are not contiguous with definitions ~w', [Symbol, Conflicts])
    ).
%% Structural Python function span: the one def or async def of that name,
%% from its def line to the last line that Python's parser gives it (nested
%% defs included; decorators and blank separators stay outside).
rtr_operation_span(replace_python_function, Op, Ctx, Lines0, Text, Start, End, repo_python_function, Name) :- !,
    wp_json_get(Op, name, '', Name0), rtr_atom(Name0, Name),
    rtr_need(Name \== '', 'replace_python_function requires a function name'),
    rtr_need(\+ ( member(T-_, Lines0), sub_atom(T, _, 1, _, '\r') ),
             'a line of the file has a carriage return inside: Python counts other lines'),
    rtr_python(Ctx, Text, Result),
    ( Result = defs(Defs) -> true
    ; Result = fault(Why), rtr_refuse('the file does not parse as Python: ~w', [Why])
    ),
    findall(L-E, member(def(function, Name, _, L, E), Defs), Spans),
    (   Spans = [Start-End]
    ->  true
    ;   Spans == []
    ->  rtr_refuse('python function ~w is not defined in the file state', [Name])
    ;   findall(L1, member(L1-_, Spans), Starts0), sort(Starts0, Starts),
        rtr_refuse('python function ~w has multiple definitions ~w', [Name, Starts])
    ).
%% insert_after is given by its end_line: that line is its span then.
rtr_operation_span(Kind, Op, _Ctx, _Lines0, _Text, Start, End, line_range, '') :-
    rtr_line(Op, start_line, 0, Start0),
    rtr_line(Op, end_line, Start0, End),
    ( integer(Start0), integer(End) -> true
    ; throw(rtr_error('operation requires integer start_line/end_line')) ),
    ( Kind == insert_after, Start0 =:= 0 -> Start = End ; Start = Start0 ).

rtr_line(Op, Key, Default, Line) :-
    ( Op = json(Ps), memberchk(Key-V, Ps), V \== @(null) -> Line = V ; Line = Default ).

rtr_spans_bounds([], none, none).
rtr_spans_bounds([L-E|Rest], Start, End) :-
    rtr_spans_bounds(Rest, S1, E1),
    ( S1 == none -> Start = L, End = E
    ; ( L < S1 -> Start = L ; Start = S1 ),
      ( E > E1 -> End = E ; End = E1 )
    ).

%% The text that the caller expects on the lines of the span, for every kind;
%% a newline at its end and the file's own kind of line ends do not matter.
rtr_check_expected_text(Lines, Start, End, Exp) :-
    rtr_plain_lines(Exp, Want0), ( Want0 == [] -> Want = [''] ; Want = Want0 ),
    (   rtr_span_inside(Lines, Start, End),
        B is Start - 1, L is End - Start + 1,
        rtr_split_at(Lines, B, _Pre, Rest), rtr_split_at(Rest, L, Seg, _Post),
        findall(T, member(T-_, Seg), Got), Got == Want
    ->  true
    ;   throw(rtr_error('expected_text does not match target span'))
    ).

%% Each kind is a splice: L lines after the first B give way to new ones.
rtr_apply_kind(insert_before, Op, Lines0, Start, _End, Lines) :- !,
    length(Lines0, N),
    ( Start >= 1, Start =< N + 1 -> true ; rtr_no_such_lines(Start, Start, N) ),
    rtr_replacement_lines(insert_before, Op, News),
    B is Start - 1, rtr_splice(Lines0, B, 0, News, Lines).
rtr_apply_kind(insert_after, Op, Lines0, _Start, End, Lines) :- !,
    rtr_validate_span(Lines0, End, End),
    rtr_replacement_lines(insert_after, Op, News),
    rtr_splice(Lines0, End, 0, News, Lines).
rtr_apply_kind(Kind, Op, Lines0, Start, End, Lines) :-
    rtr_validate_span(Lines0, Start, End),
    ( Kind == delete_range -> News = [] ; rtr_replacement_lines(Kind, Op, News) ),
    B is Start - 1, L is End - Start + 1,
    rtr_splice(Lines0, B, L, News, Lines).

rtr_replacement_lines(Kind, Op, News) :-
    (   rtr_text_field(Op, replacement, Text) -> rtr_plain_lines(Text, News)
    ;   rtr_refuse('~w needs a replacement', [Kind])
    ).

rtr_span_inside(Lines, Start, End) :-
    Start >= 1, End >= Start, length(Lines, N), End =< N.

rtr_validate_span(Lines, Start, End) :-
    ( rtr_span_inside(Lines, Start, End) -> true ; length(Lines, N), rtr_no_such_lines(Start, End, N) ).

rtr_no_such_lines(Start, End, N) :-
    rtr_refuse('the file has no lines ~w to ~w: it has ~w', [Start, End, N]).

rtr_split_at(Lines, N, Pre, Post) :-
    ( N =< 0 -> Pre = [], Post = Lines
    ; length(Pre, N), append(Pre, Post, Lines) ).

%% A file's text is its byte order mark, or '', and its lines Text-End, End
%% being '\n', '\r\n', or '' of a last line with no newline: joined again
%% they are the file, byte for byte.
rtr_split_lines(Text, Mark, Lines) :-
    (   atom_concat('\xFEFF\', Text1, Text) -> Mark = '\xFEFF\'
    ;   Mark = '', Text1 = Text
    ),
    atomic_list_concat(Parts, '\n', Text1),
    rtr_line_ends(Parts, Lines).

rtr_line_ends([Last], Lines) :- !, ( Last == '' -> Lines = [] ; Lines = [Last-''] ).
rtr_line_ends([P|Ps], [L|Ls]) :-
    ( atom_concat(T, '\r', P) -> L = T-'\r\n' ; L = P-'\n' ),
    rtr_line_ends(Ps, Ls).

rtr_join_lines(Mark, Lines, Text) :-
    findall(A, ( member(T-E, Lines), ( A = T ; A = E ) ), As),
    atomic_list_concat([Mark|As], Text).

%% The lines of a text of the caller's, with no line ends.
rtr_plain_lines(Text, Ts) :-
    rtr_split_lines(Text, _, Lines),
    findall(T, ( member(T0-E, Lines), ( E == '', atom_concat(T1, '\r', T0) -> T = T1 ; T = T0 ) ), Ts).

%% The new lines end as the lines that they replace, or as their neighbours
%% do. Where the file's last line has no newline, the new last line has none.
rtr_splice(Lines0, B, L, News, Lines) :-
    rtr_split_at(Lines0, B, Pre0, Rest), rtr_split_at(Rest, L, Old, Post),
    reverse(Pre0, Near), append([Old, Near, Post], Around),
    ( member(_-E, Around), E \== '' -> End = E ; End = '\n' ),
    findall(T-End, member(T, News), New0),
    (   Post == [], New0 \== [], last(Lines0, _-'')
    ->  append(New1, [LastT-_], New0), append(New1, [LastT-''], New),
        findall(T2-E2, ( member(T2-E1, Pre0), ( E1 == '' -> E2 = End ; E2 = E1 ) ), Pre)
    ;   New = New0, Pre = Pre0
    ),
    append([Pre, New, Post], Lines).

%% The state has each file once, by its own path, with its lines now and its
%% text as the run found it.
rtr_state_get(File, ctx(WorkDir, _), State0, Key, Mark, Lines, State) :-
    rtr_own_path(File, WorkDir, Key),
    (   memberchk(rtr_file(Key, Mark0, Lines0, _), State0)
    ->  Mark = Mark0, Lines = Lines0, State = State0
    ;   wp_file(WorkDir, Key, Path),
        rtr_need(rtr_read(Path, Text), 'the file cannot be read'),
        rtr_split_lines(Text, Mark, Lines),
        State = [rtr_file(Key, Mark, Lines, Text)|State0]
    ).

%% rtr_own_path(+File, +WorkDir, -Key): the file below the work tree that
%% FILE leads to, links followed. It must be one that git tracks there: any
%% other would change with no line of the patch, or outside of the tree.
rtr_own_path(File, WorkDir, Key) :-
    wp_file(WorkDir, File, Path),
    ( exists_file(Path) -> true ; rtr_refuse('the file ~w does not exist', [File]) ),
    (   wp_real_path(WorkDir, Base), wp_real_path(Path, Real), wp_file(Base, Key, Real)
    ->  true
    ;   rtr_refuse('the file ~w is a link that leaves the repository', [File])
    ),
    ( wp_git_tracked(WorkDir, Key) -> true ; rtr_refuse('git does not track the file ~w', [File]) ).

rtr_read(Path, Text) :-
    catch(read_file_to_codes(Path, Codes), _, fail),
    rtr_need(\+ memberchk(0, Codes),
             'the file has a NUL byte: it is no text that can be changed by lines'),
    atom_codes(Text, Codes).

rtr_replace_state_file(Key, Lines, State0, State) :-
    select(rtr_file(Key, Mark, _, Old), State0, Rest), !,
    State = [rtr_file(Key, Mark, Lines, Old)|Rest].

%% The files whose text is another one now: rtr_change(File, OldText, NewText).
rtr_changed(State, Files) :-
    findall(rtr_change(F, Old, New),
            ( member(rtr_file(F, Mark, Lines, Old), State), rtr_join_lines(Mark, Lines, New), New \== Old ),
            Files).

%% rtr_deliver(...): the files written, the patch and the test. In the
%% repository itself a change whose test fails, or that cannot be written
%% whole, is taken back. A text that somebody saved meanwhile is kept below
%% OUT/backup, and the test's row names it. Where such a run is stopped, no
%% report of the run before it stands beside its patch (rtr_own_out/2).
rtr_deliver(DryRun, Failed, Ctx, Files, TestCmd, Ms, PatchPath, PatchBytes, TestJson, TestPass) :-
    Ctx = ctx(WorkDir, Out),
    wp_file(Out, 'changes.patch', PatchPath),
    (   DryRun == false, wp_file(Out, 'report.json', Last), exists_file(Last)
    ->  rtr_need(catch(delete_file(Last), _, fail), 'the output directory cannot be written')
    ;   true
    ),
    rtr_index(Ctx, Files, Index),
    (   catch(( rtr_write_files(Files, WorkDir),
                rtr_diff(Ctx, Files, Index, PatchPath, PatchBytes),
                (   DryRun == false, Failed > 0, TestCmd \== ''
                ->  TestJson0 = json([configured- @(true), status-not_run,
                                     pass- @(false), command-TestCmd]),
                    TestPass = none
                ;   rtr_run_test(TestCmd, Ms, WorkDir, Out, TestJson0, TestPass)
                ) ), E, true)
    ->  true
    ;   E = rtr_error('the change cannot be written and tested')
    ),
    (   DryRun == false, ( nonvar(E) ; TestPass == false )
    ->  rtr_restore(Files, Ctx, Kept)
    ;   Kept = []
    ),
    (   nonvar(E) -> rtr_error_text(E, Msg0), rtr_kept_text(Msg0, Kept, Msg), throw(rtr_error(Msg))
    ;   Kept == [] -> TestJson = TestJson0
    ;   wp_json_replace(TestJson0, changed_since_kept_in, Kept, TestJson)
    ).

%% What a full disk took of a new text is nobody's: the old one goes back at once.
rtr_write_files(Files, WorkDir) :-
    forall(member(rtr_change(F, Old, New), Files),
           ( rtr_write_file(WorkDir, F, New) -> true
           ; ( rtr_write_file(WorkDir, F, Old) -> true ; true ),
             rtr_refuse('the file ~w cannot be written', [F]) )).

%% rtr_restore(+Files, +Ctx, -Kept): each file has its old text. Kept names the
%% copies of the texts that were neither the old one nor the run's.
rtr_restore(Files, Ctx, Kept) :-
    findall(F-Back, ( member(Change, Files), Change = rtr_change(F, _, _),
                      ( rtr_put_back(Ctx, Change, Back) -> true ; Back = left ) ), Backs),
    findall(F, member(F-left, Backs), Left),
    ( Left == [] -> true ; rtr_refuse('the old text cannot be put back into ~w', [Left]) ),
    findall(K, member(_-kept(K), Backs), Kept).

%% A file that the run has not written yet has its old text. One that somebody
%% changed after the run wrote it goes back where a copy of it is kept.
rtr_put_back(ctx(WorkDir, Out), rtr_change(File, Old, New), Back) :-
    wp_file(WorkDir, File, Path),
    (   catch(rtr_read(Path, Old), _, fail) -> Back = as_it_was
    ;   (   ( \+ exists_file(Path) ; catch(rtr_read(Path, New), _, fail) ) -> Back = restored
        ;   wp_keep_changed(snap(Path, _, _, File), Out, Copy), Back = kept(Copy)
        ),
        rtr_write_file(WorkDir, File, Old)
    ).

rtr_write_file(WorkDir, File, Text) :-
    wp_file(WorkDir, File, Path),
    atom_codes(Text, Codes),
    catch(write_file_from_codes(Path, Codes), _, fail),
    wp_forget_compiled(Path).

%% Are the repository's commit, its status and these files as before?
rtr_unchanged(Repo, Head, Status, Files) :-
    rtr_git_info(Repo, Head, Status),
    forall(member(rtr_change(F, Old, _), Files),
           ( wp_file(Repo, F, Path), rtr_read(Path, Old) )).

%% The patch shows what this run changes and nothing else: the files are
%% compared with an index of the run's own that holds their text of before.
%% An edit of the user's that no commit holds is in that index, not in the
%% patch. --text: an attribute of the repository can call a text binary, and
%% its patch would have no line of it.
rtr_index(_, [], '') :- !.
rtr_index(ctx(WorkDir, Out), Files, Index) :-
    wp_file(Out, 'before.index', Index),
    codegen_shell_quote(WorkDir, Q), codegen_shell_quote(Index, QI),
    rtr_quoted_names(Files, Names),
    format(atom(Cmd), 'cd ~w && cp "$(git rev-parse --git-path index)" ~w && { GIT_INDEX_FILE=~w git --literal-pathspecs add -- ~w || :; }',
           [Q, QI, QI, Names]),
    rtr_need(rtr_shell(Cmd), 'git cannot read the index of the repository').

rtr_diff(_, [], _, PatchPath, 0) :- !,
    rtr_need(write_file_from_codes(PatchPath, []), 'the output directory cannot be written').
rtr_diff(ctx(WorkDir, _), Files, Index, PatchPath, PatchBytes) :-
    codegen_shell_quote(WorkDir, Q), codegen_shell_quote(Index, QI), codegen_shell_quote(PatchPath, QP),
    rtr_quoted_names(Files, Names),
    format(atom(Cmd), 'GIT_INDEX_FILE=~w git --literal-pathspecs -C ~w diff -U3 --text --no-color --no-ext-diff --no-textconv --src-prefix=a/ --dst-prefix=b/ -- ~w > ~w && rm -f ~w',
           [QI, Q, Names, QP, QI]),
    rtr_need(( rtr_shell(Cmd), size_file(PatchPath, PatchBytes) ), 'git cannot make the patch').

rtr_quoted_names(Files, Names) :-
    findall(Q, ( member(rtr_change(F, _, _), Files), codegen_shell_quote(F, Q) ), Qs),
    atomic_list_concat(Qs, ' ', Names).

rtr_shell(Cmd0) :-
    format(atom(Cmd), '( ~w ) 2>/dev/null', [Cmd0]),
    catch(proc_run(Cmd, 60000, _, 0), _, fail).

%% true or false; none where there is nothing to check, or the change stands
%% in the repository itself.
rtr_apply_check(true, Repo, PatchPath, PatchBytes, Ok) :- PatchBytes > 0, !,
    codegen_shell_quote(PatchPath, QPatch),
    codegen_shell_quote(Repo, QRepo),
    format(atom(Cmd), 'git -C ~w apply --check --whitespace=nowarn -- ~w', [QRepo, QPatch]),
    ( rtr_shell(Cmd) -> Ok = true ; Ok = false ).
rtr_apply_check(_, _, _, _, none).

%% A .pl or .py text reads after the change, or the change is refused. Where
%% the text before had a fault already, the read says nothing about the
%% change. An operator of a library that the file imports gives faults of one
%% kind, and there a fault of another kind is the change's; a text with other
%% faults (a program of Perl) is none that this reader can judge.
rtr_parse_postcondition(Ctx, File, Old, New, Status) :-
    atomic_list_concat(Parts, '.', File), last(Parts, Ext),
    (   memberchk(Ext, [pl, py])
    ->  rtr_faults(Ext, Ctx, New, Faults),
        (   Faults == [] -> Status = ok
        ;   rtr_faults(Ext, Ctx, Old, Before),
            (   \+ ( member(Id0-_, Before), Id0 \== operator_expected ),
                member(Id-Why, Faults), \+ memberchk(Id-_, Before)
            ->  rtr_refuse('postcondition parse failed: ~w', [Why])
            ;   Status = not_applicable
            )
        )
    ;   Status = not_applicable
    ).

%% rtr_faults(+Ext, +Ctx, +Text, -Faults): Id-Message for each fault; the
%% reader of Cocolog goes on after one, Python's parser stops at its first.
rtr_faults(py, Ctx, Text, Faults) :-
    rtr_python(Ctx, Text, Result),
    ( Result = fault(Why) -> Faults = [python-Why] ; Faults = [] ).
rtr_faults(pl, _, Text, Faults) :-
    ri_text_codes(Text, Codes), atom_codes(Text1, Codes), atom_string(Text1, TS),
    open_string(TS, S),
    setup_call_cleanup(ri_script_line(S, Codes),
        once(ri_with_own_ops(rtr_read_faults(S, 100, Faults))), close(S)).

rtr_read_faults(S, Left, Faults) :-
    catch(read_term(S, T, []), E, true),
    (   nonvar(E)
    ->  (   E = error(syntax_error(Id), Where), nonvar(Where)
        ->  ( Where = stream(_, Line, _, _) -> true ; Line = '?' ),
            format(atom(Why), 'syntax error ~w at line ~w', [Id, Line])
        ;   Id = E, format(atom(Why), '~q', [E])
        ),
        Faults = [Id-Why|Fs],
        ( Left > 1, E = error(syntax_error(_), _) -> L1 is Left - 1, rtr_read_faults(S, L1, Fs) ; Fs = [] )
    ;   T == end_of_file -> Faults = []
    ;   ri_own_ops(T), rtr_read_faults(S, Left, Faults)
    ).

%% Lines are replaced, and a line can hold more than the predicate or the
%% function, the begin or the end of a comment too. Outside of the new lines a
%% file has the clauses and directives, or the statements of Python, that it
%% had, each at its place, and no others: a comment that loses its begin would
%% make its text a part of the program, and a function that loses its indent
%% would take the statements after it. What the new text replaces is there.
%% Comments are the lines between the clauses that are neither theirs nor
%% blank.
rtr_others_stand(replace_predicate, Op, _, Start, End, Old, New, Comments) :- !,
    wp_json_get(Op, name, '', Name0), rtr_atom(Name0, Name), wp_json_get(Op, arity, none, Arity),
    repository_intel_text_definitions(Old, Defs0),
    repository_intel_text_definitions(New, Defs1),
    rtr_new_end(Op, Start, NewEnd), Moved is NewEnd - End,
    findall(at(N, A, L, E), ( member(def(N, A, _, L0, E0), Defs0), \+ ( N == Name, A =:= Arity ),
                              ( L0 > End -> L is L0 + Moved, E is E0 + Moved ; L = L0, E = E0 ) ), Others),
    findall(at(N, A, L, E), ( member(def(N, A, _, L, E), Defs1), \+ ( L >= Start, E =< NewEnd ) ), Beside),
    rtr_need(Beside == Others, 'the replacement changes other clauses or directives of the file'),
    findall(N/A, member(def(N, A, _, _, _), Defs1), Now),
    rtr_replaced_there(Op, Name/Arity, Now),
    findall(I, ( member(def(N, A, _, L, E), Defs0), N == Name, A =:= Arity, between(L, E, I) ), Own0),
    sort(Own0, Own), numlist(Start, End, Span), ord_subtract(Span, Own, Between),
    rtr_split_lines(Old, _, Lines),
    rtr_not_blank(Lines, 1, Between, Comments).
rtr_others_stand(replace_python_function, Op, Ctx, Start, End, Old, New, []) :- !,
    rtr_python(Ctx, Old, defs(Defs0)), rtr_python(Ctx, New, defs(Defs1)),
    memberchk(def(function, _, Own, Start, End), Defs0),
    rtr_new_end(Op, Start, NewEnd), Moved is NewEnd - End,
    %% A block that ends with the function ends in the new lines, or before
    %% them where there are none.
    findall(at(K, Q, L, E), ( member(def(K, _, Q, L0, E0), Defs0), \+ ( L0 >= Start, E0 =< End ),
                              ( L0 > End -> L is L0 + Moved ; L = L0 ),
                              ( E0 > End -> E is E0 + Moved ; E0 < Start -> E = E0 ; NewEnd >= Start -> E = in ; true ) ), Others),
    findall(at(K, Q, L, E), ( member(def(K, _, Q, L, E1), Defs1), \+ ( L >= Start, E1 =< NewEnd ),
                              ( E1 >= Start, E1 =< NewEnd -> E = in ; E = E1 ) ), Beside),
    rtr_need(Others = Beside, 'the replacement changes other statements of the file'),
    findall(K-Q, member(def(K, _, Q, _, _), Defs1), Now),
    rtr_replaced_there(Op, function-Own, Now).
rtr_others_stand(_, _, _, _, _, _, _, []).

rtr_new_end(Op, Start, NewEnd) :-
    rtr_replacement_lines('', Op, News), length(News, K), NewEnd is Start + K - 1.

%% rtr_not_blank(+Lines, +I, +Numbers, -Kept): the line numbers, in order,
%% whose line is not blank; I is the number of the first of Lines.
rtr_not_blank(_, _, [], []) :- !.
rtr_not_blank([T-_|Ls], I, [N|Ns], Kept) :-
    I1 is I + 1,
    (   I =\= N -> Kept = Kept1, Ns1 = [N|Ns]
    ;   Ns1 = Ns, rtr_trim(T, T1), ( T1 == '' -> Kept = Kept1 ; Kept = [N|Kept1] )
    ),
    rtr_not_blank(Ls, I1, Ns1, Kept1).

rtr_replaced_there(Op, What, Now) :-
    (   ( memberchk(What, Now) ; rtr_replacement_lines('', Op, []) ) -> true
    ;   ( What = function-Name -> true ; Name = What ),
        rtr_refuse('~w is not defined after the replacement', [Name])
    ).

%% rtr_python(+Ctx, +Text, -Result): defs(Defs) with a row def(Kind, Name,
%% QualifiedName, Line, EndLine) for each function, class, decorator and other
%% statement (the last two have the name - and the qualified one of what they
%% decorate or stand in), or fault(Message), by Python's own parser. -I: no
%% module of the working directory is taken.
rtr_python(Ctx, Text, Result) :-
    rtr_python_script(Py), codegen_shell_quote(Py, QPy),
    rtr_on_file(Ctx, Text, File,
        ( codegen_shell_quote(File, QF),
          format(atom(Cmd), 'python3 -I -W ignore -c ~w < ~w 2>&1', [QPy, QF]),
          catch(proc_run(Cmd, 30000, Codes, Exit), _, ( Codes = [], Exit = 127 )) )),
    atom_codes(Said, Codes), rtr_lines(Said, Lines),
    (   Exit =:= 0, Lines = [fault, Why|_] -> Result = fault(Why)
    ;   Exit =:= 0, Lines = [defs|Rows]
    ->  findall(def(K, N, Q, L, E),
                ( member(Row, Rows), atomic_list_concat([K, LA, EA, N, Q], ' ', Row),
                  atom_number(LA, L), atom_number(EA, E) ),
                Defs),
        Result = defs(Defs)
    ;   ( last(Lines, Last) -> true ; Last = '' ),
        rtr_refuse('python3 cannot check the text: exit ~w ~w', [Exit, Last])
    ).

rtr_python_script(Py) :-
    atomic_list_concat(
        ['import ast, sys',
         'say = lambda *a: sys.stdout.buffer.write((" ".join(map(str, a)) + chr(10)).encode("utf-8", "replace"))',
         'try:',
         '    t = ast.parse(sys.stdin.buffer.read())',
         'except (SyntaxError, ValueError) as e:',
         '    say("fault"); say("line", getattr(e, "lineno", 0), getattr(e, "msg", e)); sys.exit(0)',
         'say("defs")',
         'todo = [(t, "")]',
         'while todo:',
         '    n, q = todo.pop()',
         '    for c in ast.iter_child_nodes(n):',
         '        p = q',
         '        if isinstance(c, (ast.FunctionDef, ast.AsyncFunctionDef, ast.ClassDef)):',
         '            p = q + "." + c.name if q else c.name',
         '            say("class" if isinstance(c, ast.ClassDef) else "function", c.lineno, c.end_lineno, c.name, p)',
         '            for d in c.decorator_list: say("decorator", d.lineno, d.end_lineno, "-", p)',
         '        elif isinstance(c, ast.stmt):',
         '            say(type(c).__name__, c.lineno, c.end_lineno, "-", p)',
         '        todo.append((c, p))'],
        '\n', Py).

%% rtr_on_file(+Ctx, +Text, -File, :Goal): GOAL with TEXT as a file in the
%% run's own directory, which is gone after it.
rtr_on_file(ctx(_, Out), Text, File, Goal) :-
    wp_file(Out, 'checked-text', File),
    atom_codes(Text, Codes),
    rtr_need(write_file_from_codes(File, Codes), 'the output directory cannot be written'),
    setup_call_cleanup(true, once(Goal), catch(delete_file(File), _, true)).

rtr_run_test('', _Ms, _WorkDir, _Out, json([configured- @(false),
             status-not_configured, pass- @(false)]), none) :- !.
rtr_run_test(Cmd, Ms, WorkDir, Out, TestJson, Pass) :-
    wp_file(Out, 'tests.log', LogPath),
    codegen_shell_quote(WorkDir, Q), codegen_shell_quote(LogPath, QL),
    wp_closed_cmd(Cmd, Closed),
    format(atom(Full), '( cd ~w && ~w ) > ~w 2>&1',
           [Q, Closed, QL]),
    catch(proc_run(Full, Ms, _, Exit), _, Exit = 127),
    ( catch(read_file_to_codes(LogPath, Codes), _, fail) -> true ; Codes = [] ),
    length(Codes, Chars), wp_tail_codes(Codes, 600, TailCodes),
    atom_codes(Tail, TailCodes),
    ( Exit =:= 0 -> Pass = true, Status = passed
    ; Pass = false, Status = failed ),
    rtr_bool_pass(Pass, PassJ),
    TestJson = json([configured- @(true), status-Status, pass-PassJ,
                     command-Cmd, dir-WorkDir, exit-Exit,
                     log-LogPath, log_chars-Chars, log_tail-Tail]).

rtr_git_info(Repo, Head, Status) :-
    rtr_git_run(Repo, 'rev-parse HEAD', Head),
    rtr_git_run(Repo, 'status --porcelain --untracked-files=normal', Status0),
    rtr_lines(Status0, Status).

%% rtr_commit(+Repo, +Name, ?Commit): the commit that git means by NAME, a
%% digest, its first characters, a branch or a tag.
rtr_commit(Repo, Name, Commit) :-
    codegen_shell_quote(Name, Q),
    format(atom(Args), 'rev-parse --verify --quiet ~w^{commit}', [Q]),
    rtr_git_run(Repo, Args, Commit).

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
%% A field of a JSON object as a text, '' where it is null or not there.
rtr_spec_text(Json, Key, Text) :-
    (   Json = json(Ps), memberchk(Key-V, Ps), V \== @(null) -> rtr_atom(V, Text)
    ;   Text = ''
    ).
rtr_bool_pass(true, @(true)) :- !.
rtr_bool_pass(false, @(false)) :- !.
rtr_bool_pass(none, @(null)).
rtr_error_text(rtr_error(M), M) :- !.
rtr_error_text(wp_bad_switch(M), M) :- !.
rtr_error_text(wp_bad_paths(M), M) :- !.
rtr_error_text(E, M) :- format(atom(M), '~q', [E]).

rtr_file_sha(Path, Hex) :- wp_file_sha256(Path, Hex).
rtr_sha(Ctx, Text, Hex) :-
    rtr_on_file(Ctx, Text, File, rtr_file_sha(File, Hex)).

rtr_op_texts(Xs, As) :-
    ( is_list(Xs) -> findall(A, ( member(X, Xs), rtr_atom(X, A) ), As)
    ; Xs == @(null) -> As = []
    ; rtr_atom(Xs, A), As = [A]
    ).

%% coding/workflow/bench_suite.pl -- built-in E-vs-M programming benchmark bank.
%%
%% workflow_bench_suite_run(+Options, -Report)
%%
%% Reads the curated E-vs-M task bank (default
%% coding/workflow/suites/evm_tasks.json), lists or filters tasks from easy
%% to expert, exports a campaign pair suite plus generated Python test
%% scripts, or validates every task's reference solution against its tests.
%%
%% Options:
%%   action(list|export|validate|report|run)   action (default list)
%%   campaign(File)                 campaign.json or campaign_file(File) for report
%%   resume(File)                   resume campaign file for run
%%   fail_fast(Bool)                stop campaign on first failure (run)
%%   review(Bool)                   campaign review (default true)
%%   cache(Bool)                    campaign cache (default false)
%%   manifest(Bool)                 seal run artifacts manifest (default true)
%%   suite_file(File)               task-bank JSON
%%   difficulty(all|easy|medium|hard|expert|master)
%%   category(Cat)                  exact category filter
%%   id(TaskId)                     exact task id filter
%%   limit(N)                       limit selected tasks (0 = no limit)
%%   out(Dir)                       suite/tests or validation output directory
%%   name(Name)                     exported campaign name
%%   repeat(N)                      exported campaign repeat (default 1)
%%   repairs(N)                     E-task fact repairs (default 2)
%%   test_repairs(N)                tries that E has after the hidden test
%%                                  failed: it sees the test's command, its
%%                                  exit status and the end of its output
%%                                  (default 0). M has one call and no such
%%                                  try, so with N above 0 the two arms have
%%                                  different rules, and report.md says so.
%%
%% Both arms get one text, the task's `prompt': M's question is that text
%% with the words that ask for Python code round it (bs_m_prompt/2).
%%
%% Export writes <out>/suite.json, <out>/tests/<id>.py and <out>/summary.json.
%% Validate writes reference solutions and test scripts under <out>/validate/
%% and runs Python for each selected task; it passes when every test passes.
%% Report source is suite. Its rates are the rows that were accepted (the
%% review's verdict counts) over the rows in which the model answered; a row
%% with no answer (no_reply) is counted apart, and where no row has an answer
%% the rate is none. The report names the model with its settings and the
%% version of the task bank as the campaign recorded them.

:- use_module('coding/workflow/prompt_workflow.pl').
:- use_module('coding/workflow/campaign.pl').
:- use_module(library(json)).
:- use_module(library(os)).
:- use_module(library(process)).

workflow_bench_suite_run(Options, Report) :-
    get_time(T0),
    wp_opt(Options, action, list, A0),
    bs_action(A0, Action),
    wp_opt(Options, suite_file, 'coding/workflow/suites/evm_tasks.json', File0),
    bs_atom(File0, File),
    bs_abs(File, AbsFile),
    wp_opt(Options, difficulty, all, Diff0),
    bs_filter_difficulty(Diff0, Diff),
    wp_opt(Options, category, '', Cat0),
    bs_norm_filter(Cat0, Cat),
    wp_opt(Options, id, '', Id0),
    bs_norm_filter(Id0, Id),
    bs_option_count(Options, limit, 0, 0, Limit),
    wp_opt(Options, out, '', OutV),
    bs_atom(OutV, OutOpt),
    wp_opt(Options, name, 'bugyguard-evm-suite', Name0),
    bs_atom(Name0, SuiteName),
    bs_option_count(Options, repeat, 1, 1, Repeat),
    bs_option_count(Options, repairs, 2, 0, Repairs),
    bs_option_count(Options, test_repairs, 0, 0, TestRepairs),
    wp_opt(Options, campaign, '', Camp0), bs_atom(Camp0, CampA),
    wp_opt(Options, campaign_file, '', CampB0), bs_atom(CampB0, CampB),
    ( CampA \== '' -> CampFile = CampA ; CampFile = CampB ),
    wp_opt(Options, resume, '', Res0), bs_atom(Res0, ResA),
    wp_opt(Options, resume_file, '', ResB0), bs_atom(ResB0, ResB),
    ( ResA \== '' -> ResumeFile = ResA ; ResumeFile = ResB ),
    bs_option_bool(Options, fail_fast, false, FailFast),
    bs_option_bool(Options, review, true, ReviewB),
    bs_option_bool(Options, cache, false, CacheB),
    bs_option_bool(Options, manifest, true, ManifestB),
    bs_load_bank(AbsFile, BankVersion, Tasks),
    length(Tasks, TotalTasks),
    findall(T, ( member(T, Tasks), bs_task_matches(T, Diff, Cat, Id) ), Matched),
    length(Matched, MatchedN),
    ( Matched == [] -> throw(bs_error('no benchmark tasks match the filters')) ; true ),
    bs_limit_tasks(Matched, Limit, Selected),
    length(Selected, SelectedN),
    bs_out_is_free(Action, OutOpt, Selected),
    bs_task_rows(Selected, TaskRows),
    (   Action == report
    ->  bs_report(Selected, Tasks, CampFile, OutOpt, OutAbs,
                  CampAbs, CampName, CampPass, TotalRows,
                  ERows, MRows, EPassed, MPassed, EAccepted, MAccepted,
                  ERate, MRate, DiffRows, CatRows, RepTasks, Failures,
                  Unmatched, ReportFile, MarkdownFile, ArmFields),
        Out = OutAbs,
        Exported = 0, Validated = 0, Failed = 0,
        ValidationRows = [], SuiteFileOut = '', TestDirOut = '',
        RowsOut = TaskRows,
        ReportFields0 = [campaign_file-CampAbs, campaign_name-CampName,
                        campaign_pass-CampPass, report_rows-TotalRows,
                        e_rows-ERows, m_rows-MRows,
                        e_passed-EPassed, m_passed-MPassed,
                        e_accepted-EAccepted, m_accepted-MAccepted,
                        e_pass_rate-ERate, m_pass_rate-MRate,
                        difficulties-DiffRows, categories-CatRows,
                        report_tasks-RepTasks, failures-Failures,
                        unmatched-Unmatched, report_file-ReportFile,
                        markdown_file-MarkdownFile],
        append(ReportFields0, ArmFields, ReportFields),
        Pass = true
    ;   Action == run
    ->  %% a resume that is refused is refused before a file is written here
        catch(cb_load_resume(ResumeFile, _, _), cb_error(NoResume),
              throw(bs_error(NoResume))),
        bs_ensure_out(OutOpt, 'suite-run', Out0),
        bs_abs(Out0, OutAbs),
        Out = OutAbs,
        wp_ensure_dir(OutAbs),
        wp_file(OutAbs, 'tests', TestsDir),
        wp_ensure_dir(TestsDir),
        bs_export_pairs(Selected, OutAbs, Repairs, TestRepairs,
                        ExportTasks, ExportRows),
        wp_file(OutAbs, 'suite.json', SuiteFile),
        bs_bool_json(ReviewB, ReviewJ),
        bs_bool_json(CacheB, CacheJ),
        bs_bool_json(ManifestB, ManifestJ),
        SuiteJson = json([name-SuiteName, bank_version-BankVersion,
                          repeat-Repeat,
                          review-ReviewJ, cache-CacheJ,
                          manifest-ManifestJ, tasks-ExportTasks]),
        wp_write_json_file(OutAbs, 'suite.json', SuiteJson),
        wp_file(OutAbs, 'campaign.json', CampaignFile),
        COpts0 = [out(OutAbs), history_file(off)],
        bs_resume_options(ResumeFile, OutAbs, ExportRows, ResumeOpts),
        append(COpts0, ResumeOpts, COpts1),
        ( FailFast == true -> append(COpts1, [fail_fast(true)], COpts)
        ; COpts = COpts1
        ),
        workflow_campaign_run(SuiteJson, COpts, CReport),
        CReport = wp_report(CPass, CQ, _CUsage, _CSrc, _CSec, _COut),
        %% a campaign.json that stands there can be an earlier run's
        ( wp_json_get(CQ, rows, [], [_|_]) -> true ; bs_no_rows(CQ) ),
        bs_report(Selected, Tasks, CampaignFile, OutAbs, OutAbs,
                  CampAbs, CampName, CampPass, TotalRows,
                  ERows, MRows, EPassed, MPassed, EAccepted, MAccepted,
                  ERate, MRate, DiffRows, CatRows, RepTasks, Failures,
                  Unmatched, ReportFile, MarkdownFile, ArmFields),
        Exported = SelectedN, Validated = 0, Failed = 0,
        ValidationRows = [], TestDirOut = TestsDir,
        SuiteFileOut = SuiteFile, RowsOut = ExportRows,
        ReportFields0 = [campaign_file-CampAbs, campaign_name-CampName,
                        campaign_pass-CampPass, report_rows-TotalRows,
                        e_rows-ERows, m_rows-MRows,
                        e_passed-EPassed, m_passed-MPassed,
                        e_accepted-EAccepted, m_accepted-MAccepted,
                        e_pass_rate-ERate, m_pass_rate-MRate,
                        difficulties-DiffRows, categories-CatRows,
                        report_tasks-RepTasks, failures-Failures,
                        unmatched-Unmatched, report_file-ReportFile,
                        markdown_file-MarkdownFile],
        append(ReportFields0, ArmFields, ReportFields),
        Pass = CPass
    ;   ReportFields = [],
        (   Action == export
        ->  bs_ensure_out(OutOpt, 'suite', Out0),
            bs_abs(Out0, OutAbs),
            Out = OutAbs,
            wp_ensure_dir(OutAbs),
            wp_file(OutAbs, 'tests', TestsDir),
            wp_ensure_dir(TestsDir),
            bs_export_pairs(Selected, OutAbs, Repairs, TestRepairs,
                            ExportTasks, ExportRows),
            wp_file(OutAbs, 'suite.json', SuiteFile),
            SuiteJson = json([name-SuiteName, bank_version-BankVersion,
                              repeat-Repeat,
                              review- @(true), cache- @(false),
                              manifest- @(true), tasks-ExportTasks]),
            wp_write_json_file(OutAbs, 'suite.json', SuiteJson),
            Exported = SelectedN, Validated = 0, Failed = 0,
            ValidationRows = [], TestDirOut = TestsDir,
            SuiteFileOut = SuiteFile, RowsOut = ExportRows, Pass = true
        ;   Exported = 0, SuiteFileOut = '', TestDirOut = '',
            RowsOut = TaskRows,
            (   Action == validate
            ->  bs_ensure_out(OutOpt, 'suite-validate', Out0),
                bs_abs(Out0, OutAbs),
                Out = OutAbs,
                wp_file(OutAbs, 'validate', ValidateRoot),
                wp_ensure_dir(ValidateRoot),
                findall(Row,
                        ( member(T, Selected),
                          bs_validate_task(T, ValidateRoot, Row)
                        ),
                        ValidationRows),
                findall(1, ( member(R, ValidationRows),
                             wp_json_get(R, pass, @(false), @(true)) ), PassL),
                length(PassL, Validated),
                length(ValidationRows, NRows),
                Failed is NRows - Validated,
                ( Failed =:= 0 -> Pass = true ; Pass = false )
            ;   ValidationRows = [], Validated = 0, Failed = 0,
                %% a list with no directory asked for makes none
                ( OutOpt == '' -> Out = '' ; bs_abs(OutOpt, Out) ),
                Pass = true
            )
        )
    ),
    get_time(T1),
    Total0 is T1 - T0,
    WallSec is round(Total0 * 1000) / 1000,
    wp_bool_json(Pass, PassJ),
    %% a report has these two from the campaign that it reads
    (   ReportFields == []
    ->  BankPairs = [bank_version-BankVersion, test_repairs-TestRepairs]
    ;   BankPairs = []
    ),
    BasePairs = [tool-bugyguard, kind-suite, pass-PassJ,
                 action-Action, bank_file-AbsFile,
                 difficulty-Diff, category-Cat, id-Id,
                 limit-Limit, total-TotalTasks,
                 matched-MatchedN, selected-SelectedN,
                 suite_name-SuiteName, suite_file-SuiteFileOut,
                 tests_dir-TestDirOut, exported-Exported,
                 validated-Validated, failed-Failed,
                 validation-ValidationRows,
                 tasks-RowsOut, total_seconds-WallSec,
                 artifacts-json([summary-'summary.json'])],
    append([BasePairs, BankPairs, ReportFields], AllPairs),
    SummaryJson = json(AllPairs),
    (   Action == list, OutOpt == ''
    ->  true
    ;   wp_ensure_dir(Out),
        wp_write_json_file(Out, 'summary.json', SummaryJson)
    ),
    (   Action == run, ManifestB == true
    ->  workflow_manifest_run([dir(Out), action(create)], MRun),
        MRun = wp_report(MPass, _, _, _, _, _),
        ( MPass == true -> true ; throw(bs_error('manifest creation failed')) )
    ;   true
    ),
    Zero = json([calls-0, prompt_tokens-0, completion_tokens-0, seconds-0]),
    Report = wp_report(Pass, SummaryJson, Zero, suite, WallSec, Out).

bs_action(X, A) :-
    bs_atom(X, A0),
    downcase_atom(A0, A),
    ( memberchk(A, [list, export, validate, report, run]) -> true
    ; throw(bs_error('action must be list, export, validate, report or run'))
    ).

%% A number that the run cannot use is refused: a run with the default instead would
%% have other rules than the ones that were asked for.
bs_option_count(Options, Key, Default, Least, N) :-
    wp_opt(Options, Key, Default, N),
    (   integer(N), N >= Least -> true
    ;   format(atom(Why), '~w must be an integer, at least ~w', [Key, Least]),
        throw(bs_error(Why))
    ).

bs_option_bool(Options, Key, Default, B) :-
    wp_opt(Options, Key, Default, V),
    (   wp_switch(V, B) -> true
    ;   format(atom(Why), '~w must be true or false', [Key]),
        throw(bs_error(Why))
    ).

bs_bool_json(B, J) :-
    ( B == true -> J = @(true) ; J = @(false) ).

bs_filter_difficulty(X, D) :-
    bs_atom(X, A0),
    downcase_atom(A0, A),
    ( A == '' -> D = all
    ; memberchk(A, [all, easy, medium, hard, expert, master]) -> D = A
    ; throw(bs_error('difficulty must be all, easy, medium, hard, expert or master'))
    ).

bs_norm_filter(X, A) :-
    bs_atom(X, A0),
    downcase_atom(A0, A).

bs_load_bank(File, Version, Tasks) :-
    ( exists_file(File) -> true
    ; throw(bs_error('benchmark task bank file does not exist'))
    ),
    (   catch(( read_file_to_codes(File, Codes),
                atom_codes(Atom, Codes),
                json_parse(Atom, Bank), Bank = json(_) ), _, fail)
    ->  true
    ;   throw(bs_error('benchmark task bank is not readable JSON'))
    ),
    wp_json_get(Bank, version, '', V0),
    bs_atom(V0, Version),
    wp_json_get(Bank, tasks, [], TaskJs),
    ( is_list(TaskJs), TaskJs \== [] -> true
    ; throw(bs_error('benchmark task bank has no tasks'))
    ),
    findall(T,
            ( member(TJ, TaskJs),
              catch(bs_task(TJ, T), _, fail)
            ),
            Tasks),
    length(TaskJs, N0T), length(Tasks, NT),
    ( NT =:= N0T -> true
    ; throw(bs_error('benchmark task bank has an invalid task entry'))
    ),
    findall(Id, ( member(task(Id,_,_,_,_,_,_,_,_,_), Tasks) ), Ids),
    sort(Ids, Unique),
    length(Ids, NIds), length(Unique, NUnique),
    ( NIds =:= NUnique -> true
    ; throw(bs_error('benchmark task bank has duplicate task ids'))
    ),
    forall(member(task(TId,_,C,P,_,E,_,_,_,_), Tasks),
           (   C \== '', P \== '', E \== '' -> true
           ;   format(atom(Why), 'benchmark task ~w needs a category, a prompt and an entry', [TId]),
               throw(bs_error(Why))
           )).

bs_task(J, task(Id, Diff, Cat, Prompt, MPrompt, Entry, Tests, Reference, Method, Sheets)) :-
    J = json(_),
    wp_json_get(J, id, '', Id00), bs_atom(Id00, Id), Id \== '',
    bs_safe_id(Id),
    wp_json_get(J, difficulty, '', D00), bs_atom(D00, D0),
    downcase_atom(D0, Diff),
    memberchk(Diff, [easy, medium, hard, expert, master]),
    wp_json_get(J, category, '', C00), bs_atom(C00, C0),
    downcase_atom(C0, C1), ( C1 == '' -> Cat = '' ; Cat = C0 ),
    wp_json_get(J, prompt, '', P00), bs_atom(P00, Prompt),
    bs_m_prompt(Prompt, MPrompt),
    wp_json_get(J, entry, '', E00), bs_atom(E00, Entry),
    wp_json_get(J, tests, [], Tests0),
    is_list(Tests0), Tests0 \== [],
    findall(T, ( member(X, Tests0), bs_atom(X, T), T \== '' ), Tests),
    length(Tests0, NT0), length(Tests, NT),
    ( NT =:= NT0 -> true ; fail ),
    wp_json_get(J, reference, '', R00), bs_atom(R00, Reference),
    Reference \== '',
    wp_json_get(J, method, derive, M00), bs_atom(M00, M0),
    downcase_atom(M0, Method),
    memberchk(Method, [derive, plan]),
    wp_json_get(J, sheets, none, Sheets),
    ( Sheets == none -> true ; Sheets = json(_) ).

%% M's question is E's task text and nothing else about the task: a rule
%% that one arm alone was told would be tested in the other.
bs_m_prompt('', '') :- !.
bs_m_prompt(Prompt, MPrompt) :-
    format(atom(MPrompt),
           'Write Python code that defines this. ~w Reply with only the Python code.',
           [Prompt]).

bs_safe_id(Id) :-
    atom(Id), Id \== '',
    \+ sub_atom(Id, _, 1, _, '/'),
    \+ sub_atom(Id, _, 1, _, '\\'),
    \+ sub_atom(Id, _, 2, _, '..').

bs_task_matches(task(Id, Diff, Cat, _, _, _, _, _, _, _), FD, FC, FI) :-
    ( FD == all -> true ; Diff == FD ),
    downcase_atom(Cat, CatL),
    ( FC == '' -> true ; CatL == FC ),
    ( FI == '' -> true ; downcase_atom(Id, IdL), IdL == FI ).

bs_limit_tasks(Tasks, 0, Tasks) :- !.
bs_limit_tasks(Tasks, N, Out) :-
    length(Prefix, N), append(Prefix, _, Tasks), !,
    Out = Prefix.
bs_limit_tasks(Tasks, _, Tasks).

bs_task_rows([], []).
bs_task_rows([task(Id,D,C,P,MP,E,Ts,R,_M,_Sh)|Rest],
             [Row|Rows]) :-
    length(Ts, N),
    ( R == '' -> HasRef = @(false) ; HasRef = @(true) ),
    Row = json([id-Id, difficulty-D, category-C, entry-E,
                test_count-N, prompt-P, m_prompt-MP,
                has_reference-HasRef]),
    bs_task_rows(Rest, Rows).

%% The campaign verifies the manifest of the campaign that it resumes. Where that one
%% ran in this very directory, the export has just written its suite.json and its tests
%% again: another name, another number of repeats or another test is no fault of a row
%% (the campaign knows a row's test by its text), so these files are left out.
bs_resume_options('', _, _, []) :- !.
bs_resume_options(File, Out, ExportRows, [resume(File)|Ignore]) :-
    (   file_directory_name(File, Dir), wp_same_dir(Dir, Out)
    ->  findall(F, ( member(R, ExportRows), wp_json_get(R, id, '', Id),
                     atomic_list_concat(['tests/', Id, '.py'], F) ), Fs),
        Ignore = [resume_ignore(['suite.json'|Fs])]
    ;   Ignore = []
    ).

%% What stands in the directory under the name of a file that this action writes must be
%% this tool's own (cb_out_is_free/2).
bs_out_is_free(_, '', _) :- !.
bs_out_is_free(Action, Out, Tasks) :-
    findall(N, bs_out_name(Action, Tasks, N), Names),
    catch(( cb_out_is_free(Out, Names),
            ( Action == run -> cb_out_is_free(Out) ; true ) ),
          cb_error(Why), throw(bs_error(Why))).

bs_out_name(_, _, 'summary.json').
bs_out_name(Action, _, N) :-
    memberchk(Action, [report, run]), member(N, ['report.json', 'report.md']).
bs_out_name(Action, Tasks, N) :-
    memberchk(Action, [export, run]),
    (   N = 'suite.json'
    ;   member(T, Tasks), arg(1, T, Id), atomic_list_concat(['tests/', Id, '.py'], N)
    ).

bs_ensure_out('', Prefix, Out) :- !, wp_runs_dir(Prefix, Out).
bs_ensure_out(Out, _Prefix, Out).

bs_export_pairs([], _, _, _, [], []).
bs_export_pairs([Task|Rest], OutAbs, Repairs, TestRepairs,
                [Pair|Pairs], [Row|Rows]) :-
    bs_export_task(Task, OutAbs, Repairs, TestRepairs, Pair, Row),
    bs_export_pairs(Rest, OutAbs, Repairs, TestRepairs, Pairs, Rows).

bs_export_task(task(Id, Diff, Cat, Prompt, MPrompt, Entry, Tests, _Ref,
                    Method, Sheets),
               OutAbs, Repairs, TestRepairs, Pair, Row) :-
    wp_file(OutAbs, 'tests', TestsDir),
    wp_ensure_dir(TestsDir),
    atom_concat(Id, '.py', IdFile),
    wp_file(TestsDir, IdFile, TestFile),
    bs_abs(TestFile, TestAbs),
    wp_python_test(TestAbs, Entry, Tests),
    codegen_shell_quote(TestAbs, QTest),
    format(atom(TestCmd), 'python3 -B ~w', [QTest]),
    length(Tests, N),
    BasePairs = [kind-pair, name-Id, difficulty-Diff,
                 category-Cat, prompt-Prompt,
                 method-Method, repairs-Repairs, test_repairs-TestRepairs,
                 targets-[python], paths-json([python-'solution.py']),
                 m_prompt-MPrompt, test_cmd-TestCmd,
                 test_file-TestAbs,     % its text is in the task's hash
                 language-python],
    ( Sheets == none -> AllPairs = BasePairs
    ; append(BasePairs, [sheets-Sheets], AllPairs)
    ),
    Pair = json(AllPairs),
    Row = json([id-Id, difficulty-Diff, category-Cat, entry-Entry,
                test_count-N, test_file-TestAbs, test_cmd-TestCmd]).

bs_validate_task(task(Id, Diff, Cat, _P, _MP, Entry, Tests, Ref,
                      _Method, _Sheets),
                 ValidateRoot, Row) :-
    wp_file(ValidateRoot, Id, Dir),
    wp_ensure_dir(Dir),
    wp_file(Dir, 'solution.py', SolFile),
    atom_codes(Ref, RefCodes0),
    append(RefCodes0, [10], RefCodes),
    write_file_from_codes(SolFile, RefCodes),
    wp_file(Dir, 'test.py', TestFile),
    wp_python_test(TestFile, Entry, Tests),
    codegen_shell_quote(Dir, QDir),
    %% the programs of a suite file run without the keys of this process, and
    %% hold none of its connections (the endpoint's route /v1/bugyguard/suite)
    wp_closed_cmd('python3 -B test.py', Closed),
    format(atom(Cmd), 'cd ~w && ~w 2>&1', [QDir, Closed]),
    catch(proc_run(Cmd, 60000, OutCodes, Exit0), _,
          ( OutCodes = [], Exit0 = 127 )),
    ( integer(Exit0) -> Exit = Exit0 ; Exit = 127 ),
    ( Exit =:= 0 -> PassJ = @(true) ; PassJ = @(false) ),
    wp_tail_codes(OutCodes, 400, TailCodes),
    atom_codes(Tail, TailCodes),
    length(Tests, N),
    Row = json([id-Id, difficulty-Diff, category-Cat,
                test_count-N, pass-PassJ, exit-Exit,
                log_tail-Tail]).

bs_abs(X, Abs) :-
    bs_atom(X, A),
    (   sub_atom(A, 0, 1, _, '/')
    ->  Abs = A
    ;   working_directory(Cwd, Cwd),
        (   Cwd == '/'
        ->  atom_concat('/', A, Abs)
        ;   sub_atom(Cwd, _, 1, 0, '/')
        ->  atom_concat(Cwd, A, Abs)
        ;   atom_concat(Cwd, '/', C1), atom_concat(C1, A, Abs)
        )
    ).

bs_atom(X, A) :-
    (   atom(X) -> A = X
    ;   string(X) -> atom_string(A, X)
    ;   X == @(null) -> A = ''
    ;   format(atom(A), '~w', [X])
    ).


%% ---- campaign report ---------------------------------------------------

bs_report(_Selected, Tasks, CampFile0, OutOpt, OutAbs, CampAbs,
          CampName, CampPass, TotalRows, ERows, MRows,
          EPassed, MPassed, EAccepted, MAccepted, ERate, MRate,
          DiffRows, CatRows, RepTasks, Failures, Unmatched,
          ReportFile, MarkdownFile, ArmFields) :-
    bs_load_campaign(CampFile0, CampAbs, Campaign),
    bs_ensure_report_out(OutOpt, Out0),
    bs_abs(Out0, OutAbs),
    wp_ensure_dir(OutAbs),
    wp_json_get(Campaign, name, 'campaign', Name0), bs_atom(Name0, CampName),
    wp_json_get(Campaign, pass, @(false), CampPass),
    wp_json_get(Campaign, rows, [], RowsJs),
    findall(RRow,
            ( member(RowJ, RowsJs),
              bs_report_row(RowJ, Tasks, RRow)
            ),
            RRows),
    length(RRows, TotalRows),
    ( TotalRows > 0 -> true ; bs_no_rows(Campaign) ),
    findall(R, ( member(R, RRows), wp_json_get(R, arm, '', e) ), ERowsL),
    findall(R, ( member(R, RRows), wp_json_get(R, arm, '', m) ), MRowsL),
    length(ERowsL, ERows), length(MRowsL, MRows),
    bs_count_bool(ERowsL, pass, true, EPassed),
    bs_count_bool(MRowsL, pass, true, MPassed),
    bs_count_bool(ERowsL, accepted, true, EAccepted),
    bs_count_bool(MRowsL, accepted, true, MAccepted),
    bs_answered(ERowsL, EAnswered, ENoReply),
    bs_answered(MRowsL, MAnswered, MNoReply),
    bs_rate(EAccepted, EAnswered, ERate),
    bs_rate(MAccepted, MAnswered, MRate),
    bs_first_tries(ERowsL, EFirst), bs_first_tries(MRowsL, MFirst),
    bs_mended(ERowsL, EMended), bs_later(ERowsL, ELater), bs_later(MRowsL, MLater),
    bs_both_answered(ERowsL, MRowsL, Both, EOfBoth, MOfBoth),
    findall(1, ( member(R, ERowsL), wp_json_get(R, source, '', supplied) ), SL),
    length(SL, ESupplied),
    bs_sum_field(RRows, replayed, Replayed),
    cb_rows_test_repairs(ERowsL, TestRepairs),
    wp_json_get(Campaign, model, @(null), ModelJ),
    wp_json_get(Campaign, effort_refused, @(false), RefusedJ),
    wp_json_get(Campaign, bank_version, unknown, CampBank),
    ArmFields = [model-ModelJ, effort_refused-RefusedJ,
                 bank_version-CampBank, test_repairs-TestRepairs,
                 e_answered-EAnswered, m_answered-MAnswered,
                 e_no_reply-ENoReply, m_no_reply-MNoReply,
                 both_answered-Both, e_accepted_of_both-EOfBoth,
                 m_accepted_of_both-MOfBoth,
                 e_first_try-EFirst, m_first_try-MFirst,
                 e_after_test_repair-EMended,
                 e_later_attempt-ELater, m_later_attempt-MLater,
                 e_supplied-ESupplied, replayed-Replayed],
    %% difficulty rows
    findall(D, ( member(R, RRows), wp_json_get(R, difficulty, '', D) ), Ds0),
    sort(Ds0, Ds1), bs_sort_difficulties(Ds1, Ds),
    findall(DRow,
            ( member(Diff, Ds),
              findall(R, ( member(R, RRows),
                           wp_json_get(R, difficulty, '', Diff) ), Group),
              bs_group_metric_pairs(Group, MPairs),
              DRow = json([difficulty-Diff|MPairs])
            ),
            DiffRows),
    %% category rows
    findall(C, ( member(R, RRows), wp_json_get(R, category, '', C) ), Cs0),
    sort(Cs0, Cats),
    findall(CRow,
            ( member(Cat, Cats),
              findall(R, ( member(R, RRows),
                           wp_json_get(R, category, '', Cat) ), Group),
              bs_group_metric_pairs(Group, MPairs),
              CRow = json([category-Cat|MPairs])
            ),
            CatRows),
    %% per-task stats ordered by difficulty then name
    findall(N, ( member(R, RRows), wp_json_get(R, name, '', N) ), Ns0),
    sort(Ns0, Names),
    findall(Rank-Name,
            ( member(Name, Names),
              member(R, RRows), wp_json_get(R, name, '', Name),
              wp_json_get(R, difficulty, '', D),
              bs_diff_rank(D, Rank)
            ),
            RankPairs0),
    sort(RankPairs0, RankPairs),
    findall(Name, member(_-Name, RankPairs), OrderedNames),
    findall(TRow,
            ( member(Name, OrderedNames),
              findall(R, ( member(R, RRows),
                           wp_json_get(R, name, '', Name) ), Group),
              Group = [First|_],
              wp_json_get(First, id, '', Id),
              wp_json_get(First, difficulty, '', Diff),
              wp_json_get(First, category, '', Cat),
              bs_group_metric_pairs(Group, MPairs),
              TRow = json([name-Name, id-Id, difficulty-Diff,
                           category-Cat|MPairs])
            ),
            RepTasks),
    %% failures
    findall(FailRow,
            ( member(R, RRows),
              wp_json_get(R, pass, @(false), PassJ),
              wp_json_get(R, accepted, @(false), AccJ),
              \+ ( PassJ == @(true), AccJ == @(true) ),
              FailRow = R
            ),
            Failures),
    %% unmatched names
    findall(Name, ( member(Name, Names), \+ bs_bank_has(Tasks, Name) ), Unmatched0),
    sort(Unmatched0, Unmatched),
    %% report json and markdown
    wp_file(OutAbs, 'report.json', ReportFile),
    wp_file(OutAbs, 'report.md', MarkdownFile),
    ReportPairs = [tool-bugyguard, kind-'suite-report',
                       campaign_file-CampAbs, campaign_name-CampName,
                       campaign_pass-CampPass, total_rows-TotalRows,
                       e_rows-ERows, m_rows-MRows,
                       e_passed-EPassed, m_passed-MPassed,
                       e_accepted-EAccepted, m_accepted-MAccepted,
                       e_pass_rate-ERate, m_pass_rate-MRate,
                       difficulties-DiffRows, categories-CatRows,
                       report_tasks-RepTasks, failures-Failures,
                       unmatched-Unmatched, rows-RRows|ArmFields],
    ReportJson = json(ReportPairs),
    wp_write_json_file(OutAbs, 'report.json', ReportJson),
    bs_report_markdown(ReportJson, DiffRows, CatRows, RepTasks, Failures,
                       Unmatched, MarkdownText),
    atom_codes(MarkdownText, MarkdownCodes),
    write_file_from_codes(MarkdownFile, MarkdownCodes).

bs_no_rows(Campaign) :-
    wp_json_get(Campaign, error, '', Error0), bs_atom(Error0, Error),
    (   Error == '' -> Why = 'the campaign has no rows'
    ;   atom_concat('the campaign has no rows: ', Error, Why)
    ),
    throw(bs_error(Why)).

%% The rows of an arm in which the model answered, and the others.
bs_answered(Rows, Answered, NoReply) :-
    length(Rows, N),
    bs_count_bool(Rows, no_reply, true, NoReply),
    Answered is N - NoReply.

%% The pairs of rows (one task, one repeat) in which the model answered both arms, and
%% how many of each arm were accepted there: where an arm has rows with no answer, the
%% two rates are of different tasks, and these numbers are of the same.
bs_both_answered(ERows, MRows, N, EAccepted, MAccepted) :-
    bs_rows_by_task(ERows, Es), bs_rows_by_task(MRows, Ms),
    cb_join_pairs(Es, Ms, Joined),
    findall(E-M, ( member(pair(_, E, M), Joined),
                   bs_row_answered(E), bs_row_answered(M) ), Both),
    length(Both, N),
    findall(E, member(E-_, Both), BothE), bs_count_bool(BothE, accepted, true, EAccepted),
    findall(M, member(_-M, Both), BothM), bs_count_bool(BothM, accepted, true, MAccepted).

bs_rows_by_task(Rows, ByTask) :-
    findall(task(Name, Rep)-R, ( member(R, Rows), wp_json_get(R, name, '', Name),
                                 wp_json_get(R, repeat, 0, Rep) ), ByTask).

bs_row_answered(Row) :- \+ wp_json_get(Row, no_reply, @(false), @(true)).

%% The rows whose first program was accepted: no test repair, and no earlier
%% campaign in which the same row was refused; the accepted rows whose program was
%% mended after its hidden test failed; and those of a task that an earlier campaign
%% had refused. Each is `unknown' where a row does not say: one of a campaign made
%% before rows had these numbers.
bs_first_tries(Rows, unknown) :- bs_rows_unsaid(Rows), !.
bs_first_tries(Rows, N) :-
    findall(1, ( member(R, Rows), wrv_camp_first_try(R, @(true)) ), L),
    length(L, N).

bs_mended(Rows, unknown) :- bs_rows_unsaid(Rows), !.
bs_mended(Rows, N) :-
    findall(1, ( member(R, Rows), wp_json_get(R, accepted, @(false), @(true)),
                 wp_json_get(R, repairs_used, 0, U), number(U), U > 0 ), L),
    length(L, N).

bs_later(Rows, unknown) :- bs_rows_unsaid(Rows), !.
bs_later(Rows, N) :-
    findall(1, ( member(R, Rows), wp_json_get(R, accepted, @(false), @(true)),
                 wp_json_get(R, attempts, 1, A), number(A), A > 1 ), L),
    length(L, N).

bs_rows_unsaid(Rows) :-
    member(R, Rows), wp_json_get(R, test_repairs, unknown, unknown), !.

bs_ensure_report_out('', Out) :- !, wp_runs_dir('suite-report', Out).
bs_ensure_report_out(Out, Out).

bs_load_campaign(File0, Abs, Campaign) :-
    bs_atom(File0, File),
    ( File == '' -> throw(bs_error('report requires campaign file')) ; true ),
    bs_abs(File, Abs),
    ( exists_file(Abs) -> true
    ; throw(bs_error('campaign file does not exist'))
    ),
    (   catch(( read_file_to_codes(Abs, Codes),
                atom_codes(Atom, Codes),
                json_parse(Atom, Campaign), Campaign = json(_) ), _, fail)
    ->  true
    ;   throw(bs_error('campaign file is not readable JSON'))
    ).

bs_bank_has(Tasks, Name) :-
    member(task(Id,_,_,_,_,_,_,_,_,_), Tasks),
    downcase_atom(Id, I), downcase_atom(Name, N), I == N.
bs_report_bank_info(task(Id,Diff,Cat,_,_,_,_,_,_,_), Name, Id, Diff, Cat) :-
    downcase_atom(Id, I), downcase_atom(Name, N), I == N.
bs_report_row(RowJ, Tasks, RRow) :-
    RowJ = json(_),
    wp_json_get(RowJ, name, '', N0), bs_atom(N0, Name),
    (   member(Task, Tasks),
        bs_report_bank_info(Task, Name, Id, Diff, Cat)
    ->  true
    ;   Id = Name, Diff = unknown, Cat = unknown
    ),
    bs_row_field(RowJ, index, 0, Index),
    bs_row_field(RowJ, repeat, 0, Repeat),
    bs_row_field(RowJ, arm, '', Arm0), bs_atom(Arm0, Arm),
    bs_row_field(RowJ, pass, @(false), Pass),
    bs_row_field(RowJ, accepted, @(false), Accepted),
    bs_row_field(RowJ, review_verdict, '', RV0), bs_atom(RV0, RV),
    bs_row_field(RowJ, test_pass, @(false), TestPass),
    bs_row_field(RowJ, proof_pass, @(false), ProofPass),
    bs_row_field(RowJ, execution_pass, @(false), ExecPass),
    bs_row_field(RowJ, cases_right, 0, CasesRight),
    bs_row_field(RowJ, cases_total, 0, CasesTotal),
    bs_row_field(RowJ, calls, 0, Calls),
    bs_row_field(RowJ, prompt_tokens, 0, Prompt),
    bs_row_field(RowJ, completion_tokens, 0, Completion),
    bs_row_field(RowJ, model_seconds, 0, ModelSec),
    bs_row_field(RowJ, total_seconds, 0, TotalSec),
    bs_row_field(RowJ, artifacts, '', Art0), bs_atom(Art0, Art),
    bs_row_field(RowJ, review_findings, [], Findings),
    bs_row_field(RowJ, review_failed, 0, RevFailed),
    bs_row_field(RowJ, repairs_used, 0, RepUsed),
    bs_row_field(RowJ, test_repairs, unknown, TestReps),
    bs_row_field(RowJ, attempts, 1, Attempts),
    bs_row_field(RowJ, no_reply, @(false), NoReply),
    bs_row_field(RowJ, requests, 0, Requests),
    bs_row_field(RowJ, replayed, 0, Replayed),
    bs_row_field(RowJ, source, '', Source),
    RRow = json([index-Index, repeat-Repeat, arm-Arm,
                 name-Name, id-Id, difficulty-Diff, category-Cat,
                 pass-Pass, accepted-Accepted, review_verdict-RV,
                 test_pass-TestPass, proof_pass-ProofPass,
                 execution_pass-ExecPass,
                 cases_right-CasesRight, cases_total-CasesTotal,
                 calls-Calls, prompt_tokens-Prompt,
                 completion_tokens-Completion,
                 model_seconds-ModelSec, total_seconds-TotalSec,
                 review_failed-RevFailed, repairs_used-RepUsed,
                 test_repairs-TestReps, attempts-Attempts,
                 no_reply-NoReply, requests-Requests,
                 replayed-Replayed, source-Source,
                 artifacts-Art, findings-Findings]).

bs_row_field(J, Key, Default, Value) :-
    wp_json_get(J, Key, Default, Value).

bs_count_bool(Rows, Key, Bool, N) :-
    ( Bool == true -> Want = @(true) ; Want = @(false) ),
    findall(1, ( member(R, Rows),
                 wp_json_get(R, Key, @(false), Want) ), L),
    length(L, N).

bs_sum_field(Rows, Key, Total) :-
    findall(V, ( member(R, Rows),
                 wp_json_get(R, Key, 0, V),
                 number(V) ), Vs),
    bs_sum_list(Vs, 0, Total).

bs_sum_list([], Acc, Acc).
bs_sum_list([V|Vs], Acc, Total) :-
    Acc1 is Acc + V,
    bs_sum_list(Vs, Acc1, Total).

%% no row, no rate: 0 would say that each program was wrong
bs_rate(Passed, Total, Rate) :-
    ( Total > 0 -> Rate is round((Passed / Total) * 10000) / 10000 ; Rate = none ).

bs_rate_delta(ERate, MRate, Delta) :-
    (   number(ERate), number(MRate) -> Delta is round((MRate - ERate) * 10000) / 10000
    ;   Delta = none
    ).

%% avoid `is` in JSON pairs: rewrite through computed variables
bs_group_metric_pairs(Rows, Pairs) :-
    findall(R, ( member(R, Rows), wp_json_get(R, arm, '', e) ), ERows),
    findall(R, ( member(R, Rows), wp_json_get(R, arm, '', m) ), MRows),
    length(ERows, ERuns), length(MRows, MRuns),
    bs_count_bool(ERows, pass, true, EPassed),
    bs_count_bool(MRows, pass, true, MPassed),
    bs_count_bool(ERows, accepted, true, EAccepted),
    bs_count_bool(MRows, accepted, true, MAccepted),
    bs_answered(ERows, EAnswered, ENoReply),
    bs_answered(MRows, MAnswered, MNoReply),
    bs_rate(EAccepted, EAnswered, ERate),
    bs_rate(MAccepted, MAnswered, MRate),
    bs_sum_field(ERows, calls, ECalls),
    bs_sum_field(MRows, calls, MCalls),
    bs_sum_field(ERows, prompt_tokens, EPrompt),
    bs_sum_field(MRows, prompt_tokens, MPrompt),
    bs_sum_field(ERows, completion_tokens, EComp),
    bs_sum_field(MRows, completion_tokens, MComp),
    bs_sum_field(ERows, model_seconds, EModel0),
    bs_sum_field(MRows, model_seconds, MModel0),
    bs_sum_field(ERows, total_seconds, ETotal0),
    bs_sum_field(MRows, total_seconds, MTotal0),
    EModel is round(EModel0 * 1000) / 1000,
    MModel is round(MModel0 * 1000) / 1000,
    ETotal is round(ETotal0 * 1000) / 1000,
    MTotal is round(MTotal0 * 1000) / 1000,
    bs_sum_field(ERows, cases_right, ECR),
    bs_sum_field(ERows, cases_total, ECT),
    bs_sum_field(MRows, cases_right, MCR),
    bs_sum_field(MRows, cases_total, MCT),
    bs_sum_field(ERows, review_failed, ERevFail),
    bs_sum_field(MRows, review_failed, MRevFail),
    bs_rate_delta(ERate, MRate, PRDelta),
    CallsDelta is MCalls - ECalls,
    PromptDelta is MPrompt - EPrompt,
    CompDelta is MComp - EComp,
    ModelDelta is round((MModel - EModel) * 1000) / 1000,
    TotalDelta is round((MTotal - ETotal) * 1000) / 1000,
    Pairs = [runs-ERuns,
             e_runs-ERuns, e_answered-EAnswered, e_no_reply-ENoReply,
             e_passed-EPassed,
             e_accepted-EAccepted, e_pass_rate-ERate,
             e_calls-ECalls, e_prompt_tokens-EPrompt,
             e_completion_tokens-EComp,
             e_model_seconds-EModel, e_total_seconds-ETotal,
             e_cases_right-ECR, e_cases_total-ECT,
             e_review_failed-ERevFail,
             m_runs-MRuns, m_answered-MAnswered, m_no_reply-MNoReply,
             m_passed-MPassed,
             m_accepted-MAccepted, m_pass_rate-MRate,
             m_calls-MCalls, m_prompt_tokens-MPrompt,
             m_completion_tokens-MComp,
             m_model_seconds-MModel, m_total_seconds-MTotal,
             m_cases_right-MCR, m_cases_total-MCT,
             m_review_failed-MRevFail,
             pass_rate_delta-PRDelta,
             calls_delta-CallsDelta,
             prompt_tokens_delta-PromptDelta,
             completion_tokens_delta-CompDelta,
             model_seconds_delta-ModelDelta,
             total_seconds_delta-TotalDelta].

bs_diff_rank(easy, 1) :- !.
bs_diff_rank(medium, 2) :- !.
bs_diff_rank(hard, 3) :- !.
bs_diff_rank(expert, 4) :- !.
bs_diff_rank(master, 5) :- !.
bs_diff_rank(_, 9).

bs_sort_difficulties(Ds, Sorted) :-
    findall(R-D, ( member(D, Ds), bs_diff_rank(D, R) ), Pairs),
    keysort(Pairs, SPairs),
    findall(D, member(_-D, SPairs), Sorted).

bs_report_markdown(ReportJson, DiffRows, CatRows, RepTasks, Failures,
                   Unmatched, Text) :-
    wp_json_get(ReportJson, campaign_name, '', CampName),
    wp_json_get(ReportJson, campaign_pass, @(false), CampPass),
    ( CampPass == @(true) -> PassS = true ; PassS = false ),
    bs_md_get(ReportJson, [total_rows, e_accepted, e_answered, e_pass_rate,
                           m_accepted, m_answered, m_pass_rate,
                           e_first_try, m_first_try, e_no_reply, m_no_reply,
                           test_repairs, e_after_test_repair, e_later_attempt,
                           m_later_attempt, both_answered,
                           e_accepted_of_both, m_accepted_of_both, model,
                           effort_refused, bank_version, e_supplied, replayed],
              [TotalRows, EAcc, EAns, ERate, MAcc, MAns, MRate,
               EFirst, MFirst, ENoReply, MNoReply, TestRepairs, EMended, ELater,
               MLater, Both, EOfBoth, MOfBoth, ModelJ, RefusedJ, Bank,
               ESupplied, Replayed]),
    cb_test_repairs_text(TestRepairs, RepairText),
    cb_model_text(ModelJ, RefusedJ, ModelText),
    ( memberchk(Bank, [unknown, '']) -> BankText = 'not recorded' ; BankText = Bank ),
    wp_json_get(ReportJson, e_rows, 0, ERows), wp_json_get(ReportJson, m_rows, 0, MRows),
    (   ENoReply + MNoReply =:= 0, ERows =:= MRows -> BothText = ''
    ;   format(atom(BothText), ' In the ~w pair(s) that got an answer in both arms: E ~w, M ~w accepted.', [Both, EOfBoth, MOfBoth])
    ),
    (   ESupplied =:= 0 -> SuppliedText = ''
    ;   format(atom(SuppliedText), '~nRows of arm E whose facts the task bank supplied: ~w. They are no measurement of the model in arm E.~n', [ESupplied])
    ),
    cb_replayed_text(Replayed, ReplayedText0),
    ( ReplayedText0 == '' -> ReplayedText = '' ; atomic_list_concat(['\n', ReplayedText0, '\n'], ReplayedText) ),
    format(atom(Head),
           '# Bugyguard E-vs-M report: ~w~n~npass: ~w  rows: ~w  E: ~w/~w (~w)  M: ~w/~w (~w)~n~nModel: ~w. Task bank version: ~w.~n~nAccepted with the first program: E ~w, M ~w. Accepted after a test repair: E ~w. Accepted at a later attempt, where an earlier campaign had refused the task: E ~w, M ~w.~n~nRows with no answer from the model, which the rates leave out: E ~w, M ~w.~w~n~w~w~n~w~n',
           [CampName, PassS, TotalRows, EAcc, EAns, ERate,
            MAcc, MAns, MRate, ModelText, BankText, EFirst, MFirst, EMended,
            ELater, MLater, ENoReply, MNoReply, BothText, SuppliedText,
            ReplayedText, RepairText]),
    bs_md_diff_table(DiffRows, DiffMd),
    bs_md_cat_table(CatRows, CatMd),
    bs_md_task_table(RepTasks, TaskMd),
    bs_md_failures(Failures, Unmatched, FailMd),
    atomic_list_concat([Head, '\n## By difficulty\n\n', DiffMd,
                        '\n## By category\n\n', CatMd,
                        '\n## Tasks\n\n', TaskMd,
                        '\n## Failures\n\n', FailMd], Text).

bs_md_diff_table(Rows, Text) :-
    Hdr = '| difficulty | E pass | M pass | E rate | M rate | E calls | M calls | E tokens | M tokens | E s | M s | rate M-E |\n|---|---|---|---|---|---|---|---|---|---|---|---|\n',
    findall(Line,
            ( member(R, Rows),
              wp_json_get(R, difficulty, '', D),
              bs_md_group_line(R, D, Line)
            ),
            Lines),
    atomic_list_concat([Hdr|Lines], Text).

bs_md_cat_table(Rows, Text) :-
    Hdr = '| category | E pass | M pass | E rate | M rate | E calls | M calls | E tokens | M tokens | E s | M s | rate M-E |\n|---|---|---|---|---|---|---|---|---|---|---|---|\n',
    findall(Line,
            ( member(R, Rows),
              wp_json_get(R, category, '', C0), cb_md_cell(C0, C),
              bs_md_group_line(R, C, Line)
            ),
            Lines),
    atomic_list_concat([Hdr|Lines], Text).

bs_md_group_line(R, Label, Line) :-
    bs_md_get(R, [e_accepted, e_answered, m_accepted, m_answered, e_pass_rate,
                  m_pass_rate, e_calls, m_calls, e_prompt_tokens,
                  e_completion_tokens, m_prompt_tokens,
                  m_completion_tokens, e_total_seconds, m_total_seconds,
                  pass_rate_delta],
              [EP, ER, MP, MR, ERa, MRa, EC, MC, EPt, ECt, MPt, MCt,
               ES, MS, PD]),
    ETok is EPt + ECt,
    MTok is MPt + MCt,
    format(atom(Line),
           '| ~w | ~w/~w | ~w/~w | ~w | ~w | ~w | ~w | ~w | ~w | ~ws | ~ws | ~w |~n',
           [Label, EP, ER, MP, MR, ERa, MRa, EC, MC, ETok, MTok, ES, MS, PD]).

bs_md_task_table(Rows, Text) :-
    Hdr = '| task | difficulty | category | E pass | M pass | E calls | M calls | E tokens | M tokens | E s | M s |\n|---|---|---|---|---|---|---|---|---|---|---|\n',
    findall(Line,
            ( member(R, Rows),
              wp_json_get(R, name, '', N0), cb_md_cell(N0, N),
              wp_json_get(R, difficulty, '', D),
              wp_json_get(R, category, '', C0), cb_md_cell(C0, C),
              bs_md_get(R, [e_accepted, e_answered, m_accepted, m_answered,
                            e_calls, m_calls, e_prompt_tokens,
                            e_completion_tokens, m_prompt_tokens,
                            m_completion_tokens, e_total_seconds,
                            m_total_seconds],
                        [EP, ER, MP, MR, EC, MC, EPt, ECt, MPt, MCt, ES, MS]),
              ETok is EPt + ECt, MTok is MPt + MCt,
              format(atom(Line),
                     '| ~w | ~w | ~w | ~w/~w | ~w/~w | ~w | ~w | ~w | ~w | ~ws | ~ws |~n',
                     [N, D, C, EP, ER, MP, MR, EC, MC, ETok, MTok, ES, MS])
            ),
            Lines),
    atomic_list_concat([Hdr|Lines], Text).

bs_md_get(_R, [], []) :- !.
bs_md_get(R, [K|Ks], [V|Vs]) :-
    wp_json_get(R, K, 0, V),
    bs_md_get(R, Ks, Vs).

bs_md_failures([], [], 'None.\n') :- !.
bs_md_failures(Failures, Unmatched, Text) :-
    findall(Line,
            ( member(R, Failures),
              wp_json_get(R, arm, '', Arm),
              wp_json_get(R, name, '', Name),
              wp_json_get(R, difficulty, '', Diff),
              wp_json_get(R, review_verdict, '', RV),
              wp_json_get(R, artifacts, '', Art),
              wp_json_get(R, findings, [], Findings),
              ( wp_json_get(R, no_reply, @(false), @(true))
              -> Why = ' no answer from the model' ; Why = '' ),
              format(atom(Line),
                     '- ~w ~w (~w) review=~w~w artifacts=~w findings=~w~n',
                     [Arm, Name, Diff, RV, Why, Art, Findings])
            ),
            FLines),
    (   Unmatched == []
    ->  ULines = []
    ;   format(atom(UMsg), 'Unmatched task names: ~w~n', [Unmatched]),
        ULines = [UMsg]
    ),
    append(FLines, ULines, All),
    atomic_list_concat(All, Text).

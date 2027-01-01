%% coding/workflow/bugyguard_suite.pl -- built-in E-vs-M programming task bank CLI.
%%
%%     cocolog -s coding/workflow/bugyguard_suite.pl -- [OPTION ...]
%%
%% Lists, exports or validates the curated E-vs-M programming benchmark
%% tasks. Export writes suite.json, tests/<id>.py and summary.json; run the
%% exported suite with coding/workflow/bugyguard_bench.pl -- --file suite.json.
%%
%% Options:
%%   --action ACTION      list (default), export, validate, report or run
%%   --campaign FILE      campaign.json to analyze for report
%%   --resume FILE        campaign.json, or the rows.jsonl of a campaign that
%%                        was ended before its last task, for run
%%   --fail-fast          stop campaign on first rejected row (run)
%%   --difficulty D       all (default), easy, medium, hard, expert or master
%%   --category CAT       exact category filter
%%   --id TASK            exact task id filter
%%   --limit N            limit selected tasks (0 = no limit)
%%   --name NAME          exported campaign name
%%   --repeat N           exported campaign repeat (1)
%%   --repairs N          E-arm fact repair budget (2)
%%   --test-repairs N     E-arm tries after a failed hidden test (0); M has
%%                        none, and report.md says so where N is above 0
%%   --suite-file FILE    task bank JSON (default coding/workflow/suites/evm_tasks.json)
%%   --out DIR            output directory; else each action but list makes a new
%%                        one below coding/workflow/runs/
%%
%% Exit 0 when the action succeeds (including all validated references).

:- use_module('coding/workflow/bench_suite.pl').
:- use_module(library(json)).
:- use_module(library(os)).

main :-
    current_prolog_flag(argv, [_|Args0]),
    catch(bs_cli_main(Args0), E, (bs_cli_error(E), halt(1))).

bs_cli_error(bs_usage(Why)) :- !,
    format(user_error, "usage error: ~w~n", [Why]).
bs_cli_error(E) :-
    format(user_error, "error: ~w~n", [E]).

bs_cli_main(Args0) :-
    bs_cli_test_repairs(Args0, TestRepairs, Args),
    bs_cli_parse(Args, bs_opts(Action, Difficulty, Category, Id, Limit,
                              Name, Repeat, Repairs, SuiteFile, Out0,
                              Campaign, Resume, FailFast)),
    %% where none is named, the action makes its own once nothing is refused; a list has none
    ( Out0 == '' -> OOpt = [] ; OOpt = [out(Out0)] ),
    ( Campaign == '' -> COpt = [] ; COpt = [campaign(Campaign)] ),
    ( Resume == '' -> ROpt = [] ; ROpt = [resume(Resume)] ),
    ( FailFast == true -> FOpt = [fail_fast(true)] ; FOpt = [] ),
    append([action(Action), difficulty(Difficulty),
            category(Category), id(Id), limit(Limit),
            name(Name), repeat(Repeat), repairs(Repairs),
            test_repairs(TestRepairs),
            suite_file(SuiteFile)], COpt, O1),
    append([O1, OOpt, ROpt, FOpt], Options),
    catch(workflow_bench_suite_run(Options, Report), bs_error(Msg),
          throw(bs_usage(Msg))),
    Report = wp_report(Pass, Q, _, _, TotalSec, Out),
    wp_json_get(Q, action, '', ActOut),
    wp_json_get(Q, bank_file, '', Bank),
    wp_json_get(Q, total, 0, Total),
    wp_json_get(Q, matched, 0, Matched),
    wp_json_get(Q, selected, 0, Selected),
    wp_json_get(Q, suite_file, '', SuiteFileOut),
    wp_json_get(Q, tests_dir, '', TestsDir),
    wp_json_get(Q, exported, 0, Exported),
    wp_json_get(Q, validated, 0, Validated),
    wp_json_get(Q, failed, -1, Failed),
    wp_json_get(Q, validation, [], ValidationRows),
    wp_json_get(Q, tasks, [], TaskRows),
    wp_json_get(Q, campaign_name, '', CampName),
    wp_json_get(Q, campaign_pass, @(false), CampPassJ),
    wp_json_get(Q, report_rows, 0, ReportRows),
    bs_md_get(Q, [e_answered, e_accepted, m_answered, m_accepted,
                  e_pass_rate, m_pass_rate, e_first_try, m_first_try,
                  e_no_reply, m_no_reply, test_repairs, model, effort_refused,
                  bank_version],
              [RepERows, RepEPassed, RepMRows, RepMPassed,
               RepERate, RepMRate, RepEFirst, RepMFirst,
               RepENoReply, RepMNoReply, RepTestRepairs, ModelJ, RefusedJ,
               RepBank]),
    wp_json_get(Q, report_file, '', ReportFile),
    wp_json_get(Q, markdown_file, '', MarkdownFile),
    wp_json_get(Q, difficulties, [], DiffRows),
    wp_json_get(Q, categories, [], CatRows),
    wp_json_get(Q, report_tasks, [], ReportTasks),
    wp_json_get(Q, failures, [], FailRows),
    wp_json_get(Q, unmatched, [], Unmatched),
    bs_cli_bool(Pass, PassS),
    format("tool: bugyguard suite  pass=~w~n", [PassS]),
    format("action: ~w  bank=~w~n", [ActOut, Bank]),
    format("filters: difficulty=~w category=~w id=~w limit=~w~n",
           [Difficulty, Category, Id, Limit]),
    format("scope: total=~w matched=~w selected=~w~n",
           [Total, Matched, Selected]),
    format("export: exported=~w suite=~w tests=~w~n",
           [Exported, SuiteFileOut, TestsDir]),
    format("validate: validated=~w failed=~w~n", [Validated, Failed]),
    (   CampName == ''
    ->  true
    ;   ( CampPassJ == @(true) -> CPS = true ; CPS = false ),
        format("campaign: ~w pass=~w rows=~w E=~w/~w (~w) M=~w/~w (~w)~n",
               [CampName, CPS, ReportRows, RepEPassed, RepERows,
                RepERate, RepMPassed, RepMRows, RepMRate]),
        cb_model_text(ModelJ, RefusedJ, ModelText),
        format("model: ~w  bank_version: ~w~n", [ModelText, RepBank]),
        format("first program accepted: E=~w M=~w  no reply: E=~w M=~w  test repairs: E=~w M=0~n",
               [RepEFirst, RepMFirst, RepENoReply, RepMNoReply,
                RepTestRepairs]),
        format("report: file=~w markdown=~w~n", [ReportFile, MarkdownFile]),
        forall(member(DR, DiffRows),
               ( wp_json_get(DR, difficulty, '', DD),
                 wp_json_get(DR, e_accepted, 0, DEP),
                 wp_json_get(DR, e_answered, 0, DER),
                 wp_json_get(DR, m_accepted, 0, DMP),
                 wp_json_get(DR, m_answered, 0, DMR),
                 wp_json_get(DR, pass_rate_delta, 0, DPD),
                 format("difficulty: ~w E=~w/~w M=~w/~w rate_delta=~w~n",
                        [DD, DEP, DER, DMP, DMR, DPD])
               )),
        forall(member(CR, CatRows),
               ( wp_json_get(CR, category, '', CC),
                 wp_json_get(CR, e_accepted, 0, CEP),
                 wp_json_get(CR, e_answered, 0, CER),
                 wp_json_get(CR, m_accepted, 0, CMP),
                 wp_json_get(CR, m_answered, 0, CMR),
                 format("category: ~w E=~w/~w M=~w/~w~n",
                        [CC, CEP, CER, CMP, CMR])
               )),
        forall(member(FR, FailRows),
               ( wp_json_get(FR, arm, '', FA),
                 wp_json_get(FR, name, '', FN),
                 wp_json_get(FR, review_verdict, '', FV),
                 format("failure: ~w ~w review=~w~n", [FA, FN, FV])
               )),
        ( Unmatched \== [] -> format("unmatched: ~w~n", [Unmatched]) ; true )
    ),
    forall(member(Row, ValidationRows),
           ( wp_json_get(Row, id, '', RId),
             wp_json_get(Row, difficulty, '', RDiff),
             wp_json_get(Row, pass, @(false), RPassJ),
             ( RPassJ == @(true) -> RPassS = true ; RPassS = false ),
             wp_json_get(Row, exit, 0, RExit),
             format("validation: ~w (~w) pass=~w exit=~w~n",
                    [RId, RDiff, RPassS, RExit])
           )),
    forall(member(Row, TaskRows),
           ( wp_json_get(Row, id, '', TId),
             wp_json_get(Row, difficulty, '', TDiff),
             wp_json_get(Row, category, '', TCat),
             wp_json_get(Row, test_count, 0, TCount),
             format("task: ~w (~w/~w) tests=~w~n",
                    [TId, TDiff, TCat, TCount])
           )),
    forall(member(Row, ReportTasks),
           ( wp_json_get(Row, name, '', RTName),
             wp_json_get(Row, difficulty, '', RTDiff),
             wp_json_get(Row, e_accepted, 0, RTEP),
             wp_json_get(Row, e_answered, 0, RTER),
             wp_json_get(Row, m_accepted, 0, RTMP),
             wp_json_get(Row, m_answered, 0, RTMR),
             format("report_task: ~w (~w) E=~w/~w M=~w/~w~n",
                    [RTName, RTDiff, RTEP, RTER, RTMP, RTMR])
           )),
    ( Out == '' -> OutS = none ; OutS = Out ),
    format("time: ~ws~nartifacts: ~w~n", [TotalSec, OutS]),
    ( Pass == true -> halt(0) ; halt(1) ).

bs_cli_bool(@(true), true) :- !.
bs_cli_bool(@(false), false) :- !.
bs_cli_bool(X, X).

%% --test-repairs N, taken out of the arguments (0 where it is not there)
bs_cli_test_repairs(Args0, N, Args) :-
    (   append(Before, ['--test-repairs', N0|After], Args0)
    ->  ( atom_number(N0, N), integer(N), N >= 0 -> true
        ; throw(bs_usage('--test-repairs: a non-negative integer'))
        ),
        append(Before, After, Args)
    ;   N = 0, Args = Args0
    ).

bs_cli_parse(Args, Opts) :-
    bs_cli_loop(Args,
        bs_opts(list, all, '', '', 0, 'bugyguard-evm-suite', 1, 2,
                'coding/workflow/suites/evm_tasks.json', '', '', '', false),
        Opts).

bs_cli_loop([], O, O).
bs_cli_loop(['--action', A0|As],
            bs_opts(_, D, C, I, L, N, R, P, F, O, Cp, Rs, Ff), Res) :- !,
    ( memberchk(A0, [list, export, validate, report, run]) -> true
    ; throw(bs_usage('--action: list, export, validate, report or run'))
    ),
    bs_cli_loop(As, bs_opts(A0, D, C, I, L, N, R, P, F, O, Cp, Rs, Ff), Res).
bs_cli_loop(['--list'|As],
            bs_opts(_, D, C, I, L, N, R, P, F, O, Cp, Rs, Ff), Res) :- !,
    bs_cli_loop(As, bs_opts(list, D, C, I, L, N, R, P, F, O, Cp, Rs, Ff), Res).
bs_cli_loop(['--export'|As],
            bs_opts(_, D, C, I, L, N, R, P, F, O, Cp, Rs, Ff), Res) :- !,
    bs_cli_loop(As, bs_opts(export, D, C, I, L, N, R, P, F, O, Cp, Rs, Ff), Res).
bs_cli_loop(['--validate'|As],
            bs_opts(_, D, C, I, L, N, R, P, F, O, Cp, Rs, Ff), Res) :- !,
    bs_cli_loop(As, bs_opts(validate, D, C, I, L, N, R, P, F, O, Cp, Rs, Ff), Res).
bs_cli_loop(['--report'|As],
            bs_opts(_, D, C, I, L, N, R, P, F, O, Cp, Rs, Ff), Res) :- !,
    bs_cli_loop(As, bs_opts(report, D, C, I, L, N, R, P, F, O, Cp, Rs, Ff), Res).
bs_cli_loop(['--run'|As],
            bs_opts(_, D, C, I, L, N, R, P, F, O, Cp, Rs, Ff), Res) :- !,
    bs_cli_loop(As, bs_opts(run, D, C, I, L, N, R, P, F, O, Cp, Rs, Ff), Res).
bs_cli_loop(['--difficulty', D0|As],
            bs_opts(A, _, C, I, L, N, R, P, F, O, Cp, Rs, Ff), Res) :- !,
    bs_cli_atom(D0, D),
    bs_cli_loop(As, bs_opts(A, D, C, I, L, N, R, P, F, O, Cp, Rs, Ff), Res).
bs_cli_loop(['--category', C0|As],
            bs_opts(A, D, _, I, L, N, R, P, F, O, Cp, Rs, Ff), Res) :- !,
    bs_cli_atom(C0, C),
    bs_cli_loop(As, bs_opts(A, D, C, I, L, N, R, P, F, O, Cp, Rs, Ff), Res).
bs_cli_loop(['--id', I0|As],
            bs_opts(A, D, C, _, L, N, R, P, F, O, Cp, Rs, Ff), Res) :- !,
    bs_cli_atom(I0, I),
    bs_cli_loop(As, bs_opts(A, D, C, I, L, N, R, P, F, O, Cp, Rs, Ff), Res).
bs_cli_loop(['--limit', L0|As],
            bs_opts(A, D, C, I, _, N, R, P, F, O, Cp, Rs, Ff), Res) :- !,
    ( atom_number(L0, Lx), integer(Lx), Lx >= 0 -> true
    ; throw(bs_usage('--limit: a non-negative integer'))
    ),
    bs_cli_loop(As, bs_opts(A, D, C, I, Lx, N, R, P, F, O, Cp, Rs, Ff), Res).
bs_cli_loop(['--name', N0|As],
            bs_opts(A, D, C, I, L, _, R, P, F, O, Cp, Rs, Ff), Res) :- !,
    bs_cli_atom(N0, N),
    bs_cli_loop(As, bs_opts(A, D, C, I, L, N, R, P, F, O, Cp, Rs, Ff), Res).
bs_cli_loop(['--repeat', R0|As],
            bs_opts(A, D, C, I, L, N, _, P, F, O, Cp, Rs, Ff), Res) :- !,
    ( atom_number(R0, Rx), integer(Rx), Rx >= 1 -> true
    ; throw(bs_usage('--repeat: an integer at least 1'))
    ),
    bs_cli_loop(As, bs_opts(A, D, C, I, L, N, Rx, P, F, O, Cp, Rs, Ff), Res).
bs_cli_loop(['--repairs', P0|As],
            bs_opts(A, D, C, I, L, N, R, _, F, O, Cp, Rs, Ff), Res) :- !,
    ( atom_number(P0, Px), integer(Px), Px >= 0 -> true
    ; throw(bs_usage('--repairs: a non-negative integer'))
    ),
    bs_cli_loop(As, bs_opts(A, D, C, I, L, N, R, Px, F, O, Cp, Rs, Ff), Res).
bs_cli_loop(['--suite-file', F0|As],
            bs_opts(A, D, C, I, L, N, R, P, _, O, Cp, Rs, Ff), Res) :- !,
    bs_cli_atom(F0, F),
    bs_cli_loop(As, bs_opts(A, D, C, I, L, N, R, P, F, O, Cp, Rs, Ff), Res).
bs_cli_loop(['--file', F0|As],
            bs_opts(A, D, C, I, L, N, R, P, _, O, Cp, Rs, Ff), Res) :- !,
    bs_cli_atom(F0, F),
    bs_cli_loop(As, bs_opts(A, D, C, I, L, N, R, P, F, O, Cp, Rs, Ff), Res).
bs_cli_loop(['--campaign', C0|As],
            bs_opts(A, D, C, I, L, N, R, P, F, O, _, Rs, Ff), Res) :- !,
    bs_cli_atom(C0, Cp),
    bs_cli_loop(As, bs_opts(A, D, C, I, L, N, R, P, F, O, Cp, Rs, Ff), Res).
bs_cli_loop(['--report-file', C0|As],
            bs_opts(A, D, C, I, L, N, R, P, F, O, _, Rs, Ff), Res) :- !,
    bs_cli_atom(C0, Cp),
    bs_cli_loop(As, bs_opts(A, D, C, I, L, N, R, P, F, O, Cp, Rs, Ff), Res).
bs_cli_loop(['--resume', R0|As],
            bs_opts(A, D, C, I, L, N, R, P, F, O, Cp, _, Ff), Res) :- !,
    bs_cli_atom(R0, Rs),
    bs_cli_loop(As, bs_opts(A, D, C, I, L, N, R, P, F, O, Cp, Rs, Ff), Res).
bs_cli_loop(['--fail-fast'|As],
            bs_opts(A, D, C, I, L, N, R, P, F, O, Cp, Rs, _), Res) :- !,
    bs_cli_loop(As, bs_opts(A, D, C, I, L, N, R, P, F, O, Cp, Rs, true), Res).
bs_cli_loop(['--out', O0|As],
            bs_opts(A, D, C, I, L, N, R, P, F, _, Cp, Rs, Ff), Res) :- !,
    bs_cli_atom(O0, O),
    bs_cli_loop(As, bs_opts(A, D, C, I, L, N, R, P, F, O, Cp, Rs, Ff), Res).
bs_cli_loop([X|_], _, _) :-
    format(atom(Why), 'unknown argument ~w', [X]),
    throw(bs_usage(Why)).

bs_cli_atom(X, A) :-
    ( atom(X) -> A = X
    ; string(X) -> atom_string(A, X)
    ; A = ''
    ).

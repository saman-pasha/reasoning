%% coding/workflow/review.pl -- independent artifact review for bugyguard runs.
%%
%% workflow_review_run(+RunDir, +Options, -Report)
%%
%% Reads a completed run's evidence (repo task closure, campaign closure,
%% bundle report, patch batch/apply closure or single prompt report), checks
%% that reported passes agree with artifacts,
%% task evidence, acceptance logs, generated/workspace files and git commits,
%% writes review.json (default RunDir/review.json, or out_file(File)), and
%% returns wp_report(Accepted, QualityJson, ZeroUsage, review, Seconds, RunDir).
%% A failed check makes the verdict rejected.

%% All private review helpers use the wrv_ prefix: Cocolog imports
%% predicates from used modules into the caller's namespace, and reason.pl's
%% rv_* helpers must not be shadowed (for example rv_trim/2 in restatement).
:- use_module('coding/workflow/prompt_workflow.pl').
:- use_module('coding/workflow/manifest.pl').
:- use_module(library(json)).
:- use_module(library(os)).
:- use_module(library(process)).

workflow_review_run(Dir0, Options, Report) :-
    get_time(T0),
    wrv_atom(Dir0, Dir),
    wp_opt(Options, out_file, '', OutFileRaw),
    wrv_atom_or_empty(OutFileRaw, OutFileOpt),
    ( OutFileOpt == '' -> Explicit = false ; Explicit = true ),
    wp_opt(Options, manifest, false, ManOpt),
    wrv_bool_any(ManOpt, ManifestMode),
    wrv_review_dir(Dir, Mode, RawChecks0, ClaimedB),
    wrv_manifest_check(Dir, RawChecks0, RawChecks),
    reverse(RawChecks, Ordered),
    findall(1, ( member(rv(_, true, _), Ordered) ), PassL),
    findall(1, ( member(rv(_, false, _), Ordered) ), FailL),
    length(Ordered, Total),
    length(PassL, Passed),
    length(FailL, Failed),
    ( Failed =:= 0, Total > 0 -> Accepted = true ; Accepted = false ),
    ( Accepted == true -> Verdict = accepted ; Verdict = rejected ),
    findall(D,
            ( member(rv(N, false, Detail), Ordered),
              format(atom(D), '~w: ~w', [N, Detail])
            ),
            Findings),
    wp_bool_json(Accepted, PassJ),
    wp_bool_json(ClaimedB, ClaimedJ),
    wrv_checks_json(Ordered, CheckJs),
    (   Explicit == true
    ->  OutFile = OutFileOpt
    ;   exists_directory(Dir)
    ->  wrv_run_file(Dir, 'review.json', OutFile)
    ;   OutFile = ''
    ),
    get_time(T1),
    Sec0 is T1 - T0,
    Sec is round(Sec0 * 1000) / 1000,
    (   OutFile == ''
    ->  true
    ;   wp_ensure_parent_dir(OutFile),
        json_codes(json([tool-bugyguard, kind-review, run_dir-Dir, mode-Mode,
                         verdict-Verdict, pass-PassJ, claimed_pass-ClaimedJ,
                         checks-CheckJs, passed-Passed, failed-Failed,
                         total_checks-Total, findings-Findings]), Codes),
        append(Codes, [10], Cs),
        write_file_from_codes(OutFile, Cs)
    ),
    (   ManifestMode == true, exists_directory(Dir)
    ->  (   catch(( workflow_manifest_run([dir(Dir), action(create)], MR),
                    MR = wp_report(MPass, MQ, _, _, _, _) ), _, fail),
            MPass == true
        ->  wp_json_get(MQ, manifest, '', ManFile),
            wp_json_get(MQ, file_count, 0, ManCount),
            ManCreatedJ = @(true)
        ;   ManFile = '', ManCount = 0, ManCreatedJ = @(false)
        )
    ;   ManFile = '', ManCount = 0, ManCreatedJ = @(false)
    ),
    QualityJson = json([pass-PassJ, mode-Mode, verdict-Verdict,
                        claimed_pass-ClaimedJ, checks-CheckJs,
                        passed-Passed, failed-Failed, total_checks-Total,
                        findings-Findings, review_file-OutFile,
                        manifest_created-ManCreatedJ,
                        manifest_file-ManFile,
                        manifest_file_count-ManCount]),
    Report = wp_report(Accepted, QualityJson,
                       json([calls-0, prompt_tokens-0,
                             completion_tokens-0, seconds-Sec]),
                       review, Sec, Dir).

wrv_checks_json([], []).
wrv_checks_json([rv(N, Bool, D)|Rest], [json([name-N, pass-PJ, detail-D])|Js]) :-
    wp_bool_json(Bool, PJ),
    wrv_checks_json(Rest, Js).

wrv_add(Checks, Name, Bool, Detail, [rv(Name, Bool, Detail)|Checks]).

wrv_atom(X, A) :-
    ( atom(X) -> A = X ; string(X) -> atom_string(A, X) ; format(atom(A), '~w', [X]) ).

wrv_atom_or_empty(X, A) :-
    ( atom(X) -> A = X
    ; string(X) -> atom_string(A, X)
    ; A = ''
    ).

wrv_bool_any(@(true), true) :- !.
wrv_bool_any(@(false), false) :- !.
wrv_bool_any(true, true) :- !.
wrv_bool_any(false, false) :- !.
wrv_bool_any('true', true) :- !.
wrv_bool_any('false', false) :- !.
wrv_bool_any(_, false).

wrv_run_file(Dir, Name, File) :-
    atom_concat(Dir, '/', D1),
    atom_concat(D1, Name, File).

wrv_read_json(File, Json) :-
    catch(( read_file_to_codes(File, Codes), atom_codes(A, Codes),
            json_parse(A, Json) ), _, fail).

wrv_bool_term(@(true), true) :- !.
wrv_bool_term(_, false).

wrv_same_num(A, B) :- number(A), number(B), A =:= B.

wrv_read_int(File, N) :-
    catch(( read_file_to_codes(File, Codes), atom_codes(A, Codes), wrv_trim(A, T),
            atom_number(T, N) ), _, fail).

wrv_trim(A, T) :-
    catch(( atom_string(A, S), split_string(S, "", " \t\r\n", [T0]),
            atom_string(T, T0) ), _, fail).

wrv_manifest_check(Dir, Checks0, Checks) :-
    wrv_run_file(Dir, 'manifest.json', ManFile),
    (   exists_file(ManFile)
    ->  (   catch(( workflow_manifest_run(
                        [dir(Dir), manifest(ManFile), action(verify),
                         ignore(['review.json'])], MR),
                    MR = wp_report(MPass, MQ, _, _, _, _) ), E,
              ( MPass = false,
                format(atom(ME), 'manifest check raised ~w', [E]),
                MQ = json([error-ME]) )),
            (   MPass == true
            ->  B = true,
                Detail = 'manifest matches artifact files (review.json ignored)'
            ;   wp_json_get(MQ, error, 'manifest verification failed', MErr),
                format(atom(Detail), 'manifest: ~w', [MErr]),
                B = false
            )
        ->  wrv_add(Checks0, 'manifest_artifact', B, Detail, Checks)
        ;   wrv_add(Checks0, 'manifest_artifact', false,
                   'manifest verification could not run', Checks)
        )
    ;   Checks = Checks0
    ).

wrv_review_dir(Dir, Mode, Checks, ClaimedB) :-
    (   exists_directory(Dir)
    ->  (   wrv_run_file(Dir, 'apply.json', ApplyFile), exists_file(ApplyFile)
        ->  (   wrv_read_json(ApplyFile, ApplyJ0), ApplyJ0 = json(_)
            ->  wp_json_get(ApplyJ0, kind, 'patch-apply', AKind),
                ( AKind == 'patch-batch' -> Mode = 'patch-batch'
                ; Mode = 'patch-apply'
                )
            ;   Mode = 'patch-apply'
            ),
            (   wrv_read_json(ApplyFile, ApplyJ), ApplyJ = json(_)
            ->  wrv_add([], 'apply_json', true, 'apply closure read', C1),
                wrv_apply_checks(Dir, ApplyJ, C1, Checks),
                wp_json_get(ApplyJ, pass, @(false), PassJ),
                wrv_bool_term(PassJ, ClaimedB)
            ;   wrv_add([], 'apply_json', false, 'apply.json unreadable', Checks),
                ClaimedB = false
            )
        ;   wrv_run_file(Dir, 'task.json', TaskFile), exists_file(TaskFile)
        ->  Mode = 'repo-task',
            (   wrv_read_json(TaskFile, TaskJ), TaskJ = json(_)
            ->  wrv_add([], 'task_json', true, 'task closure read', C1),
                wrv_repo_task_checks(Dir, TaskJ, C1, Checks),
                wp_json_get(TaskJ, pass, @(false), PassJ),
                wrv_bool_term(PassJ, ClaimedB)
            ;   wrv_add([], 'task_json', false, 'task.json unreadable', Checks),
                ClaimedB = false
            )
        ;   wrv_run_file(Dir, 'campaign.json', CampFile),
            exists_file(CampFile)
        ->  Mode = campaign,
            (   wrv_read_json(CampFile, CampJ), CampJ = json(_)
            ->  wrv_add([], 'campaign_json', true, 'campaign closure read', C1),
                wrv_campaign_checks(Dir, CampJ, C1, Checks),
                wp_json_get(CampJ, pass, @(false), PassJ),
                wrv_bool_term(PassJ, ClaimedB)
            ;   wrv_add([], 'campaign_json', false,
                       'campaign.json unreadable', Checks),
                ClaimedB = false
            )
        ;   wrv_run_file(Dir, 'report.json', RepFile),
            (   exists_file(RepFile),
                wrv_read_json(RepFile, ReportJ), ReportJ = json(_)
            ->  wp_json_get(ReportJ, kind, '', Kind),
                (   Kind == bundle
                ->  Mode = bundle,
                    wrv_bundle_checks(Dir, ReportJ, [], Checks),
                    wp_json_get(ReportJ, pass, @(false), PassJ),
                    wrv_bool_term(PassJ, ClaimedB)
                ;   Mode = prompt,
                    wrv_add([], 'report_artifact', true, 'report.json read', C0),
                    wrv_prompt_checks(Dir, ReportJ, C0, Checks),
                    wp_json_get(ReportJ, quality, json([]), Q),
                    wp_json_get(Q, pass, @(false), PassJ),
                    wrv_bool_term(PassJ, ClaimedB)
                )
            ;   Mode = unknown,
                Checks = [rv('report_present', false,
                             'no readable report.json or task.json in run directory')],
                ClaimedB = false
            )
        )
    ;   Mode = unknown,
        Checks = [rv('run_dir', false, 'run directory does not exist')],
        ClaimedB = false
    ).

%% ---- patch apply checks --------------------------------------------------

wrv_apply_checks(Dir, AJ, C0, C1) :-
    wp_json_get(AJ, pass, @(false), PassJ),
    wrv_bool_term(PassJ, PB),
    wrv_add(C0, 'reported_pass', PB, 'apply pass flag', C2),
    wrv_check_apply_consistency(AJ, C2, C3),
    wrv_check_apply_source_review(Dir, AJ, C3, C4),
    (   wp_json_get(AJ, kind, 'patch-apply', K0), K0 == 'patch-batch'
    ->  wrv_check_apply_batch(Dir, AJ, C4, C5)
    ;   C5 = C4
    ),
    wrv_check_apply_review_gate(Dir, AJ, C5, C6),
    wrv_check_apply_dry_run(Dir, AJ, C6, C7),
    wrv_check_apply_regressions(Dir, AJ, C7, C8),
    wrv_check_apply_files(Dir, AJ, C8, C9),
    wrv_check_apply_tests(Dir, AJ, C9, C10),
    wrv_check_apply_acceptance(Dir, AJ, C10, C11),
    wrv_check_apply_git(Dir, AJ, C11, C12),
    wrv_check_apply_rollback(Dir, AJ, C12, C13),
    wrv_check_apply_artifacts(Dir, C13, C1).

wrv_check_apply_consistency(AJ, C0, C1) :-
    wp_json_get(AJ, pass, @(false), PassJ),
    wp_json_get(AJ, applied, @(false), AppJ),
    wp_json_get(AJ, verified, @(false), VerJ),
    wp_json_get(AJ, test_pass, @(false), TPJ),
    wp_json_get(AJ, acceptance_pass, @(false), APJ),
    wp_json_get(AJ, git, json([]), GitJ),
    wp_json_get(AJ, error, '', Err),
    wp_json_get(AJ, rolled_back, @(false), RollJ),
    wrv_bool_term(AppJ, AppB),
    wrv_bool_term(VerJ, VerB),
    wrv_git_pass_flag(GitJ, GitOk),
    (   AppB == true, VerB == true, TPJ == @(true), APJ == @(true),
        GitOk == true, Err == '',
        (RollJ == @(true) -> false ; true)
    ->  Expected = @(true)
    ;   Expected = @(false)
    ),
    (   PassJ == Expected,
        ( RollJ == @(true) -> PassJ == @(false) ; true )
    ->  B = true, D = 'apply pass flag agrees with component flags'
    ;   B = false, D = 'apply pass flag disagrees with component flags'
    ),
    wrv_add(C0, 'pass_consistency', B, D, C1).

wrv_check_apply_source_review(Dir, AJ, C0, C1) :-
    wrv_run_file(Dir, 'source-review.json', SF),
    wp_json_get(AJ, source_review, json([]), SR),
    wp_json_get(AJ, source_review_required, @(false), ReqJ),
    (   wrv_read_json(SF, SRJ), SRJ == SR, SRJ = json(_),
        (   ReqJ == @(true)
        ->  wp_json_get(SR, pass, @(false), @(true)),
            wp_json_get(SR, verdict, '', accepted),
            wp_json_get(SR, failed, -1, 0)
        ;   ReqJ == @(false),
            wp_json_get(SR, skipped, @(false), @(true))
        )
    ->  B = true, D = 'source review artifact agrees with apply closure'
    ;   B = false,
        D = 'source review artifact missing, rejected, or disagrees with closure'
    ),
    wrv_add(C0, 'source_review_artifact', B, D, C1).

wrv_check_apply_batch(Dir, AJ, C0, C1) :-
    wp_json_get(AJ, source_count, -1, Count),
    wp_json_get(AJ, sources, [], Sources),
    wp_json_get(AJ, source_runs, [], Runs),
    wrv_run_file(Dir, 'sources.json', SF),
    (   is_list(Sources), is_list(Runs),
        length(Sources, Count), Count > 0,
        length(Runs, Count),
        wrv_read_json(SF, SJ), SJ = json(_),
        wp_json_get(SJ, source_count, -1, SCount),
        wp_json_get(SJ, sources, [], SSources),
        SCount =:= Count, SSources == Sources,
        forall(member(SRow, Sources),
               ( SRow = json(_),
                 wp_json_get(SRow, index, -1, I),
                 integer(I), I > 0,
                 wp_json_get(SRow, run, '', Run0),
                 wrv_atom_or_empty(Run0, Run),
                 atom(Run), Run \== '', exists_directory(Run),
                 wp_json_get(SRow, apply_dir, none, AD0),
                 AD0 \== none,
                 wrv_atom_or_empty(AD0, AD), atom(AD),
                 wp_json_get(SRow, patch_files, 0, PF),
                 integer(PF), PF > 0,
                 wp_json_get(SRow, applied, @(false), @(true)),
                 wp_json_get(SRow, verified, @(false), @(true)),
                 wp_json_get(SRow, review, json([]), Rev),
                 wrv_batch_source_review(Dir, I, Rev)
               ))
    ->  B = true,
        D = 'batch source summaries and per-source reviews agree'
    ;   B = false,
        D = 'batch source summaries missing, invalid, or disagree with review artifacts'
    ),
    wrv_add(C0, 'batch_evidence', B, D, C1).

wrv_batch_source_review(Dir, I, Rev) :-
    format(atom(Name), 'source-review-~d.json', [I]),
    wrv_run_file(Dir, Name, RF),
    wrv_read_json(RF, RJ), RJ = json(_),
    wp_json_get(Rev, required, @(false), ReqJ),
    wp_json_get(Rev, pass, @(false), PassJ),
    wp_json_get(Rev, verdict, '', Verdict),
    wp_json_get(Rev, passed, -1, PCount),
    wp_json_get(RJ, passed, -1, RPassed),
    wp_json_get(RJ, pass, @(false), RPass),
    wp_json_get(RJ, verdict, '', RVerdict),
    PassJ == RPass, Verdict == RVerdict, PCount =:= RPassed,
    (   ReqJ == @(true)
    ->  RPass == @(true), RVerdict == accepted,
        wp_json_get(RJ, failed, -1, 0),
        wp_json_get(Rev, failed, -1, 0)
    ;   ReqJ == @(false),
        wp_json_get(RJ, skipped, @(false), @(true)),
        wp_json_get(Rev, skipped, @(false), @(true)),
        RPass == @(false)
    ).

wrv_check_apply_review_gate(Dir, AJ, C0, C1) :-
    wp_json_get(AJ, review, none, ReviewField),
    (   ReviewField == none
    ->  B = true, D = 'review gate not requested'
    ;   (   ReviewField = json(_),
            wp_json_get(ReviewField, gate, @(false), @(true)),
            wp_json_get(ReviewField, accepted, @(false), AccJ),
            wp_json_get(ReviewField, verdict, '', V),
            wrv_run_file(Dir, 'review.json', RF),
            wrv_read_json(RF, RJ), RJ = json(_),
            wp_json_get(RJ, verdict, '', RV),
            wp_json_get(RJ, pass, @(false), RPass),
            RV == V, RPass == AccJ,
            (   wp_json_get(AJ, pass, @(false), @(true))
            ->  AccJ == @(true), V == accepted
            ;   true
            )
        ->  B = true,
            D = 'apply review gate summary agrees with final review artifact'
        ;   B = false,
            D = 'apply review gate summary missing or disagrees with review artifact'
        )
    ),
    wrv_add(C0, 'review_gate_artifact', B, D, C1).

wrv_check_apply_dry_run(_Dir, AJ, C0, C1) :-
    wp_json_get(AJ, dry_run, @(false), DryJ),
    (   DryJ == @(true)
    ->  wp_json_get(AJ, target_unchanged, @(false), TUJ),
        wp_json_get(AJ, git_committed, @(false), GCJ),
        wp_json_get(AJ, repo, '', Repo0),
        wp_json_get(AJ, work_repo, '', WR0),
        wp_json_get(AJ, workspace, '', WS0),
        wp_json_get(AJ, target_workspace, '', TW0),
        wp_json_get(AJ, revision_before, '', RB0),
        wp_json_get(AJ, revision_after, '', RA0),
        wp_json_get(AJ, git, json([]), GitJ),
        wrv_atom_or_empty(Repo0, Repo),
        wrv_atom_or_empty(WR0, WR),
        wrv_atom_or_empty(WS0, WS),
        wrv_atom_or_empty(TW0, TW),
        wrv_atom_or_empty(RB0, RB),
        wrv_atom_or_empty(RA0, RA),
        (   TUJ == @(true), GCJ == @(false),
            atom(Repo), Repo \== '', exists_directory(Repo),
            atom(WR), WR \== '', WR \== Repo, exists_directory(WR),
            wrv_under_dir(WR, WS), exists_directory(WS),
            atom(TW), TW \== '', wrv_under_dir(Repo, TW),
            exists_directory(TW),
            atom(RB), RB \== '', RB == RA,
            wrv_git_head(Repo, RB), wrv_git_head(WR, RB),
            wp_json_get(GitJ, requested, @(false), @(false)),
            wp_json_get(GitJ, committed, @(false), @(false)),
            wp_json_get(GitJ, status, '', observed)
        ->  B = true,
            D = 'dry-run left target repository at its revision in a clone'
        ;   B = false,
            D = 'dry-run closure disagrees with target or work repository evidence'
        )
    ;   B = true, D = 'not a dry run'
    ),
    wrv_add(C0, 'dry_run_evidence', B, D, C1).

wrv_under_dir(Base, Path) :-
    ( Path == Base
    ; atom_concat(Base, Suffix, Path), atom_concat('/', _, Suffix)
    ).

wrv_check_apply_regressions(Dir, AJ, C0, C1) :-
    wrv_run_file(Dir, 'regressions.json', RF),
    wp_json_get(AJ, regressions, json([]), TR),
    (   wrv_read_json(RF, RJ), RJ == TR, RJ = json(_),
        wp_json_get(RJ, enabled, @(false), EnJ),
        wp_json_get(RJ, loaded, -1, Loaded),
        wp_json_get(RJ, added, -1, Added),
        wp_json_get(RJ, recorded, -1, Recorded),
        integer(Loaded), integer(Added), integer(Recorded),
        Loaded >= 0, Added >= 0, Recorded >= 0,
        wp_json_get(RJ, checks, [], Checks), is_list(Checks),
        length(Checks, Added),
        forall(member(C, Checks),
               ( wp_json_get(C, command, '', Cmd), atom(Cmd), Cmd \== '',
                 wp_json_get(C, expect_exit, -1, Ex), integer(Ex),
                 wp_json_get(C, exit, -1, Ac), integer(Ac),
                 wp_json_get(C, pass, @(false), PJ),
                 ( PJ == @(true) ; PJ == @(false) )
               )),
        wp_json_get(RJ, recorded_commands, [], RCmds), is_list(RCmds),
        length(RCmds, Recorded),
        (   EnJ == @(false)
        ->  Loaded =:= 0, Added =:= 0, Checks == []
        ;   EnJ == @(true)
        ),
        (   wp_json_get(AJ, pass, @(false), @(true))
        ->  forall(member(C, Checks),
                   wp_json_get(C, pass, @(false), @(true)))
        ;   true
        )
    ->  B = true, D = 'apply regressions artifact agrees with closure'
    ;   B = false, D = 'apply regressions artifact missing, invalid, or disagrees'
    ),
    wrv_add(C0, 'regressions_artifact', B, D, C1).

wrv_check_apply_files(Dir, AJ, C0, C1) :-
    wrv_run_file(Dir, 'patch.json', PF),
    wrv_run_file(Dir, 'changes.patch', CF),
    wp_json_get(AJ, patch, json([]), APatch),
    wp_json_get(AJ, files, [], AFiles),
    (   wrv_read_json(PF, PJ), PJ == APatch, PJ = json(_),
        exists_file(CF),
        catch(read_file_to_codes(CF, PC), _, fail),
        length(PC, NB),
        wp_json_get(PJ, bytes, -1, Bytes), Bytes =:= NB,
        wp_json_get(PJ, enabled, @(false), @(true)),
        wp_json_get(PJ, skipped, [], []),
        wp_json_get(PJ, files, [], PFiles),
        wrv_apply_files_ok(AJ, PFiles, AFiles)
    ->  B = true, D = 'applied files and patch artifact agree'
    ;   B = false, D = 'applied files missing, mismatched with patch, or unverified'
    ),
    wrv_add(C0, 'files_artifact', B, D, C1).

wrv_apply_files_ok(AJ, PFiles, AFiles) :-
    is_list(PFiles), is_list(AFiles),
    length(PFiles, N), length(AFiles, N), N > 0,
    wp_json_get(AJ, pass, @(false), PassJ),
    wp_json_get(AJ, rolled_back, @(false), RollJ),
    forall(member(PF, PFiles),
           ( wp_json_get(PF, file, '', F),
             wp_json_get(PF, task, 1, T),
             wp_json_get(PF, old, '', Old),
             wrv_apply_expected_action(Old, Act),
             member(AF, AFiles),
             wp_json_get(AF, file, '', F),
             wp_json_get(AF, task, 1, T),
             wp_json_get(AF, action, '', Act),
             wp_json_get(AF, target, '', Target),
             atom(Target), Target \== '',
             wp_json_get(AF, applied, @(false), AppJ),
             wrv_bool_term(AppJ, AppB),
             (   PassJ == @(true), RollJ == @(false)
             ->  AppB == true,
                 exists_file(Target),
                 wrv_apply_source_ok(AF, Target)
             ;   true
             )
           )).

wrv_apply_expected_action(added, added) :- !.
wrv_apply_expected_action(_, modified).

wrv_apply_source_ok(AF, Target) :-
    wp_json_get(AF, match_source, unknown, Match),
    Match \== @(false),
    wp_json_get(AF, source, '', Source),
    (   atom(Source), Source \== '', exists_file(Source), Source \== Target
    ->  catch(( read_file_to_codes(Source, SC),
                read_file_to_codes(Target, TC), SC == TC ), _, fail)
    ;   true
    ).

wrv_check_apply_tests(Dir, AJ, C0, C1) :-
    wrv_run_file(Dir, 'tests.json', TF),
    wp_json_get(AJ, test, json([]), AT),
    wp_json_get(AJ, test_pass, @(false), ATP),
    (   wrv_read_json(TF, TJ), TJ == AT, TJ = json(_),
        wp_json_get(TJ, pass, @(false), TPJ),
        wp_json_get(TJ, configured, @(false), ConfJ),
        TPJ == ATP,
        wrv_test_configured_ok(ConfJ, TJ),
        wrv_test_outcome_ok(ConfJ, TPJ, TJ)
    ->  B = true, D = 'apply tests.json agrees and test log exists'
    ;   B = false, D = 'apply tests.json missing, failed, or disagrees'
    ),
    wrv_add(C0, 'tests_artifact', B, D, C1).

wrv_check_apply_acceptance(Dir, AJ, C0, C1) :-
    wrv_run_file(Dir, 'acceptance.json', AF),
    wp_json_get(AJ, acceptance, json([]), AA),
    wp_json_get(AJ, acceptance_pass, @(false), AAP),
    (   wrv_read_json(AF, AC), AC == AA, AC = json(_),
        wp_json_get(AC, pass, @(false), ACP),
        ACP == AAP
    ->  B = true, D = 'apply acceptance.json agrees with closure'
    ;   B = false, D = 'apply acceptance.json missing or disagrees'
    ),
    wrv_add(C0, 'acceptance_artifact', B, D, C2),
    wrv_check_acceptance(Dir, C2, C1).

wrv_check_apply_git(Dir, AJ, C0, C1) :-
    wrv_run_file(Dir, 'git.json', GF),
    wp_json_get(AJ, git, json([]), G),
    (   wrv_read_json(GF, GJ), GJ == G, GJ = json(_)
    ->  B = true, D = 'apply git.json agrees with closure'
    ;   B = false, D = 'apply git.json missing or disagrees'
    ),
    wrv_add(C0, 'git_artifact', B, D, C2),
    wp_json_get(AJ, workspace, '', WS0),
    wrv_atom_or_empty(WS0, WS),
    wrv_check_git_claim(G, WS, C2, C1).

wrv_check_apply_rollback(Dir, AJ, C0, C1) :-
    wrv_run_file(Dir, 'rollback.json', RF),
    wp_json_get(AJ, rollback, [], AR),
    wp_json_get(AJ, rolled_back, @(false), ARollJ),
    (   wrv_read_json(RF, RJ), RJ = json(_),
        wp_json_get(RJ, rolled_back, none, RJRoll),
        RJRoll == ARollJ,
        wp_json_get(RJ, rows, [], RJR),
        RJR == AR
    ->  B = true, D = 'apply rollback artifact agrees with closure'
    ;   B = false, D = 'apply rollback artifact missing or disagrees'
    ),
    wrv_add(C0, 'rollback_artifact', B, D, C1).

wrv_check_apply_artifacts(Dir, C0, C1) :-
    findall(Problem,
            ( member(N, ['apply.json', 'report.json', 'tests.json',
                         'acceptance.json', 'git.json', 'rollback.json',
                         'backup.json', 'patch.json', 'changes.patch',
                         'source-review.json', 'regressions.json']),
              wrv_run_file(Dir, N, File),
              ( exists_file(File) -> Problem = none
              ; format(atom(Problem), 'missing ~w', [N]) ),
              Problem \== none
            ),
            Problems),
    (   Problems == []
    ->  B = true, D = 'apply artifact files present'
    ;   B = false, atomic_list_concat(Problems, '; ', D)
    ),
    wrv_add(C0, 'apply_artifacts', B, D, C1).

%% ---- campaign checks ----------------------------------------------------

wrv_campaign_checks(Dir, CJ, C0, C1) :-
    wrv_check_campaign_pass(CJ, C0, C2),
    wrv_check_campaign_rows(Dir, CJ, C2, C3),
    wrv_check_campaign_reviews(CJ, C3, C4),
    wrv_check_campaign_summaries(CJ, C4, C5),
    wrv_check_campaign_totals(CJ, C5, C6),
    wrv_check_campaign_pairs(CJ, C6, C7),
    wrv_check_campaign_resume(CJ, C7, C8),
    wrv_check_campaign_artifacts(Dir, C8, C1).

wrv_check_campaign_pass(CJ, C0, C1) :-
    wp_json_get(CJ, pass, @(false), PassJ),
    wp_json_get(CJ, total_tasks, -1, Total),
    wp_json_get(CJ, passed, -1, Passed),
    wp_json_get(CJ, failed, -1, Failed),
    wp_json_get(CJ, task_count, -1, TaskCount),
    wp_json_get(CJ, repeat, -1, Repeat),
    wp_json_get(CJ, fail_fast, @(false), FFJ),
    wp_json_get(CJ, stopped_early, @(false), StopJ),
    wrv_bool_term(FFJ, FFB),
    wrv_bool_term(StopJ, StopB),
    wp_json_get(CJ, rows, [], Rows),
    is_list(Rows), length(Rows, NRows),
    findall(1, ( member(R, Rows),
                 wp_json_get(R, accepted, @(false), @(true)) ), AccL),
    length(AccL, NAcc),
    (   integer(Total), integer(Passed), Total > 0
    ->  ExpectedRate is round((Passed / Total) * 10000) / 10000
    ;   ExpectedRate = 0
    ),
    (   wrv_camp_pass_rate(CJ, ExpectedRate, PassRate),
        wrv_camp_min_rate(CJ, MinRate)
    ->  RateOk = true
    ;   PassRate = ExpectedRate, MinRate = 1, RateOk = false
    ),
    (   StopB == false, ExpectedRate >= MinRate
    ->  ExpectedPass = true
    ;   ExpectedPass = false
    ),
    wrv_bool_term(PassJ, PassB),
    ( PassB == ExpectedPass -> PassAgree = true ; PassAgree = false ),
    (   integer(Total), integer(Passed), integer(Failed),
        integer(TaskCount), integer(Repeat),
        Expected is TaskCount * Repeat,
        Total =:= NRows, Total > 0,
        Passed =:= NAcc, Failed =:= Total - Passed,
        (   StopB == true
        ->  FFB == true,
            Total =< Expected,
            append(_, [LastRow], Rows),
            wp_json_get(LastRow, accepted, @(true), LastAccJ),
            wrv_bool_term(LastAccJ, LastAccB),
            LastAccB == false
        ;   Total =:= Expected
        ),
        RateOk == true,
        PassAgree == true
    ->  B = true, D = 'campaign pass flag, pass rate, totals and row counts agree'
    ;   B = false, D = 'campaign pass flag, pass rate, totals or row counts disagree'
    ),
    wrv_add(C0, 'campaign_pass', B, D, C1).

wrv_camp_pass_rate(CJ, ExpectedRate, PassRate) :-
    (   wrv_json_has(CJ, pass_rate)
    ->  wp_json_get(CJ, pass_rate, -1, P),
        number(P),
        abs(P - ExpectedRate) =< 0.00005,
        PassRate = P
    ;   PassRate = ExpectedRate
    ).

wrv_camp_min_rate(CJ, MinRate) :-
    (   wrv_json_has(CJ, min_pass_rate)
    ->  wp_json_get(CJ, min_pass_rate, -1, M),
        number(M), M >= 0, M =< 1,
        MinRate is round(M * 10000) / 10000
    ;   MinRate = 1
    ).

wrv_json_has(json(Pairs), Key) :-
    memberchk(Key-_, Pairs).

wrv_check_campaign_rows(Dir, CJ, C0, C1) :-
    wrv_run_file(Dir, 'rows.jsonl', RF),
    wp_json_get(CJ, rows, [], Rows),
    (   wrv_camp_read_jsonl(RF, JsonlRows),
        JsonlRows == Rows,
        is_list(Rows), Rows \== [],
        forall(member(Row, Rows), wrv_camp_row_shape(Row))
    ->  B = true, D = 'campaign rows agree with rows.jsonl and row shapes'
    ;   B = false, D = 'campaign rows missing, mismatched, or malformed'
    ),
    wrv_add(C0, 'campaign_rows', B, D, C1).

wrv_check_campaign_reviews(CJ, C0, C1) :-
    wp_json_get(CJ, rows, [], Rows),
    is_list(Rows), Rows \== [],
    (   forall(member(Row, Rows), wrv_camp_row_review_ok(Row))
    ->  B = true, D = 'campaign reviews agree with per-run review.json artifacts'
    ;   B = false, D = 'campaign review rows missing or disagree with review.json'
    ),
    wrv_add(C0, 'campaign_reviews', B, D, C1).

wrv_check_campaign_summaries(CJ, C0, C1) :-
    wp_json_get(CJ, tasks, [], Summaries),
    wp_json_get(CJ, task_count, -1, TaskCount),
    wp_json_get(CJ, rows, [], Rows),
    wp_json_get(CJ, stopped_early, @(false), StopJ),
    wrv_bool_term(StopJ, StopB),
    is_list(Summaries), is_list(Rows),
    length(Summaries, NSum),
    (   integer(TaskCount), NSum =:= TaskCount,
        forall(member(S, Summaries),
               wrv_camp_summary_ok(S, Rows, StopB))
    ->  B = true, D = 'campaign task summaries agree with rows'
    ;   B = false, D = 'campaign task summaries missing or disagree with rows'
    ),
    wrv_add(C0, 'campaign_summaries', B, D, C1).

wrv_check_campaign_totals(CJ, C0, C1) :-
    wp_json_get(CJ, totals, json([]), Totals),
    wp_json_get(CJ, rows, [], Rows),
    wp_json_get(CJ, review_metrics, json([]), RevMetrics),
    is_list(Rows),
    (   wrv_camp_totals_ok(Totals, Rows),
        wrv_camp_review_metrics_ok(RevMetrics, Totals)
    ->  B = true, D = 'campaign totals and review metrics agree with rows'
    ;   B = false, D = 'campaign totals or review metrics disagree with rows'
    ),
    wrv_add(C0, 'campaign_totals', B, D, C1).

wrv_check_campaign_pairs(CJ, C0, C1) :-
    wp_json_get(CJ, pairs, [], Pairs),
    wp_json_get(CJ, tasks, [], Summaries),
    (   is_list(Pairs), is_list(Summaries),
        forall(member(Pair, Pairs), wrv_camp_pair_ok(Pair, Summaries))
    ->  B = true, D = 'campaign E/M pair summaries agree with task summaries'
    ;   B = false, D = 'campaign E/M pair summaries missing or disagree'
    ),
    wrv_add(C0, 'campaign_pairs', B, D, C1).

wrv_check_campaign_resume(CJ, C0, C1) :-
    wp_json_get(CJ, resume, @(null), ResJ),
    wp_json_get(CJ, rows, [], Rows),
    is_list(Rows),
    (   ResJ == @(null)
    ->  B = true, D = 'campaign did not resume'
    ;   ResJ = json(_),
        wp_json_get(ResJ, file, '', F0), wrv_atom_or_empty(F0, F),
        wp_json_get(ResJ, previous_rows, -1, Prev),
        wp_json_get(ResJ, reused, -1, Reused),
        wp_json_get(ResJ, rerun, -1, Rerun),
        wp_json_get(ResJ, total_rows, -1, Total),
        atom(F), F \== '', exists_file(F),
        integer(Prev), Prev >= 0,
        integer(Reused), Reused >= 0,
        integer(Rerun), Rerun >= 0,
        integer(Total), length(Rows, NRows), Total =:= NRows,
        findall(1,
                ( member(R, Rows),
                  wp_json_get(R, resumed_from, '', RF0),
                  wrv_atom_or_empty(RF0, RF),
                  RF == F
                ),
                ResumedL),
        length(ResumedL, NResumed),
        Reused =:= NResumed,
        Rerun =:= NRows - NResumed,
        Prev >= NResumed,
        wrv_camp_resume_manifest_ok(ResJ, F, Reused)
    ->  B = true, D = 'campaign resume summary and manifest evidence agree'
    ;   B = false, D = 'campaign resume summary or manifest evidence disagrees'
    ),
    wrv_add(C0, 'campaign_resume', B, D, C1).

wrv_camp_resume_manifest_ok(ResJ, File, Reused) :-
    (   wrv_json_has(ResJ, manifest_status)
    ->  wp_json_get(ResJ, manifest_status, '', MS0),
        wrv_atom_or_empty(MS0, MS),
        memberchk(MS, [verified, missing, failed]),
        wp_json_get(ResJ, manifest, '', MF0),
        wrv_atom_or_empty(MF0, MF),
        wp_json_get(ResJ, manifest_error, '', ME0),
        wrv_atom_or_empty(ME0, ME),
        wp_json_get(ResJ, manifest_file_count, -1, MFC),
        integer(MFC), MFC >= 0,
        (   MS == verified
        ->  atom(MF), MF \== '', exists_file(MF),
            wrv_camp_resume_manifest_verify(File, MF, CurCount),
            CurCount =:= MFC,
            ME == ''
        ;   MS == missing
        ->  MFC =:= 0,
            ME == ''
        ;   Reused =:= 0,
            atom(ME), ME \== ''
        )
    ;   true
    ).

wrv_camp_resume_manifest_verify(File, ManFile, Count) :-
    (   catch(file_directory_name(File, Dir0), _, fail)
    ->  wrv_atom_or_empty(Dir0, Dir)
    ;   Dir = '.'
    ),
    catch(( workflow_manifest_run(
                [dir(Dir), manifest(ManFile), action(verify),
                 ignore(['review.json'])], MR),
            MR = wp_report(MPass, MQ, _, _, _, _) ), _, fail),
    MPass == true,
    wp_json_get(MQ, file_count, 0, Count).

wrv_check_campaign_artifacts(Dir, C0, C1) :-
    findall(Problem,
            ( member(N, ['campaign.json', 'campaign.md', 'rows.jsonl']),
              wrv_run_file(Dir, N, File),
              ( exists_file(File) -> Problem = none
              ; format(atom(Problem), 'missing ~w', [N]) ),
              Problem \== none
            ),
            Problems),
    (   Problems == []
    ->  B = true, D = 'campaign artifact files present'
    ;   B = false, atomic_list_concat(Problems, '; ', D)
    ),
    wrv_add(C0, 'campaign_artifacts', B, D, C1).

wrv_camp_read_jsonl(File, Rows) :-
    catch(read_file_to_codes(File, Codes), _, fail),
    atom_codes(A, Codes), atom_string(A, S),
    split_string(S, "\n", "\r", Raw),
    wrv_camp_parse_jsonl(Raw, Rows).

wrv_camp_parse_jsonl([], []).
wrv_camp_parse_jsonl([Line|Lines], Rows) :-
    ( string(Line) -> atom_string(LA, Line) ; atom(LA, Line) ),
    (   LA == ''
    ->  Rows = Rest,
        wrv_camp_parse_jsonl(Lines, Rest)
    ;   catch(json_parse(LA, J), _, fail),
        J = json(_)
    ->  Rows = [J|Rest],
        wrv_camp_parse_jsonl(Lines, Rest)
    ;   fail
    ).

wrv_camp_row_shape(Row) :-
    Row = json(_),
    wp_json_get(Row, index, -1, Idx), integer(Idx), Idx > 0,
    wp_json_get(Row, repeat, -1, Rep), integer(Rep), Rep > 0,
    wp_json_get(Row, arm, '', Arm0), wrv_atom_or_empty(Arm0, Arm),
    memberchk(Arm, [e, m]),
    wp_json_get(Row, kind, '', K0), wrv_atom_or_empty(K0, Kind),
    atom(Kind), Kind \== '',
    wp_json_get(Row, name, '', N0), wrv_atom_or_empty(N0, Name),
    atom(Name), Name \== '',
    wp_json_get(Row, artifacts, '', A0), wrv_atom_or_empty(A0, Art),
    atom(Art), Art \== '', exists_directory(Art),
    wp_json_get(Row, pass, @(false), PassJ), wrv_bool_term(PassJ, PassB),
    wp_json_get(Row, accepted, @(false), AccJ), wrv_bool_term(AccJ, AccB),
    wp_json_get(Row, review_verdict, '', V0), wrv_atom_or_empty(V0, Verdict),
    atom(Verdict),
    wp_json_get(Row, review_pass, @(false), RPJ), wrv_bool_term(RPJ, RevPassB),
    wp_json_get(Row, review_failed, -1, RF), integer(RF), RF >= 0,
    wp_json_get(Row, review_passed, -1, RP), integer(RP), RP >= 0,
    wp_json_get(Row, review_total, -1, RT), integer(RT), RT =:= RF + RP,
    wp_json_get(Row, review_findings, [], Findings), is_list(Findings),
    (   AccB == true -> PassB == true ; true ),
    (   Arm == m
    ->  Verdict == not_applicable, RevPassB == true,
        RF =:= 0, RP =:= 0, Findings == [], AccB == PassB
    ;   Verdict == skipped
    ->  RevPassB == true, RF =:= 0, RP =:= 0, Findings == [],
        AccB == PassB
    ;   Verdict == accepted
    ->  RevPassB == true, AccB == PassB
    ;   Verdict == rejected
    ->  RevPassB == false, AccB == false
    ;   fail
    ).

wrv_camp_row_review_ok(Row) :-
    wp_json_get(Row, arm, '', Arm0), wrv_atom_or_empty(Arm0, Arm),
    wp_json_get(Row, review_verdict, '', V0), wrv_atom_or_empty(V0, Verdict),
    wp_json_get(Row, artifacts, '', A0), wrv_atom_or_empty(A0, Art),
    (   Arm == m ; memberchk(Verdict, [skipped, not_applicable])
    ->  true
    ;   wrv_run_file(Art, 'review.json', RF),
        exists_file(RF),
        wrv_read_json(RF, RJ), RJ = json(_),
        wp_json_get(RJ, verdict, '', RV0), wrv_atom_or_empty(RV0, RV),
        RV == Verdict,
        wp_json_get(RJ, failed, -1, RFailed),
        wp_json_get(Row, review_failed, -2, RowFailed),
        RFailed =:= RowFailed,
        wp_json_get(RJ, passed, -1, RPassed),
        wp_json_get(Row, review_passed, -2, RowPassed),
        RPassed =:= RowPassed,
        wp_json_get(RJ, total_checks, -1, RTotal),
        wp_json_get(Row, review_total, -2, RowTotal),
        RTotal =:= RowTotal,
        wp_json_get(RJ, findings, [], RFindings),
        wp_json_get(Row, review_findings, [], RowFindings),
        RFindings == RowFindings,
        wp_json_get(RJ, pass, @(false), RJPassJ),
        wrv_bool_term(RJPassJ, RJPassB),
        wp_json_get(Row, review_pass, @(false), RowRJPassJ),
        wrv_bool_term(RowRJPassJ, RowRJPassB),
        RJPassB == RowRJPassB,
        ( Verdict == accepted -> RJPassB == true ; RJPassB == false )
    ).

wrv_camp_summary_ok(S, Rows, AllowEmpty) :-
    S = json(_),
    wp_json_get(S, index, -1, Idx), integer(Idx),
    findall(Row,
            ( member(Row, Rows),
              wp_json_get(Row, index, -1, RI), RI =:= Idx
            ),
            Sub),
    (   Sub == [], AllowEmpty == true
    ->  wp_json_get(S, runs, -1, 0),
        wp_json_get(S, passed_runs, -1, 0),
        wp_json_get(S, pass_at_1, @(false), @(false)),
        wp_json_get(S, calls, -1, 0),
        wp_json_get(S, prompt_tokens, -1, 0),
        wp_json_get(S, completion_tokens, -1, 0),
        wp_json_get(S, model_seconds, -1, 0),
        wp_json_get(S, total_seconds, -1, 0),
        wp_json_get(S, avg_seconds, -1, 0),
        wp_json_get(S, review_passed_total, -1, 0),
        wp_json_get(S, review_failed_total, -1, 0),
        wp_json_get(S, review_total, -1, 0),
        wp_json_get(S, review_findings, [], [])
    ;   Sub \== [],
        wrv_camp_summary_nonempty_ok(S, Sub)
    ).

wrv_camp_summary_nonempty_ok(S, Sub) :-
    Sub = [First|_],
    length(Sub, Runs),
    wp_json_get(S, runs, -1, SRuns), SRuns =:= Runs,
    wp_json_get(S, arm, e, SArm0), wrv_atom_or_empty(SArm0, SArm),
    wp_json_get(First, arm, e, FArm0), wrv_atom_or_empty(FArm0, FArm),
    SArm == FArm,
    wp_json_get(S, name, '', SName0), wrv_atom_or_empty(SName0, SName),
    wp_json_get(First, name, '', FName0), wrv_atom_or_empty(FName0, FName),
    SName == FName,
    wp_json_get(S, kind, '', SKind0), wrv_atom_or_empty(SKind0, SKind),
    wp_json_get(First, kind, '', FKind0), wrv_atom_or_empty(FKind0, FKind),
    SKind == FKind,
    findall(1, ( member(R, Sub),
                 wp_json_get(R, accepted, @(false), @(true)) ), PL),
    length(PL, PassedRuns),
    wp_json_get(S, passed_runs, -1, SPassed), SPassed =:= PassedRuns,
    wp_json_get(First, accepted, @(false), FirstAcc),
    wp_json_get(S, pass_at_1, @(false), SPass1J), SPass1J == FirstAcc,
    wrv_camp_check_sum_field(Sub, S, calls, exact),
    wrv_camp_check_sum_field(Sub, S, prompt_tokens, exact),
    wrv_camp_check_sum_field(Sub, S, completion_tokens, exact),
    wrv_camp_check_sum_field(Sub, S, model_seconds, close),
    wrv_camp_check_sum_field(Sub, S, total_seconds, close),
    wrv_camp_check_sum_field(Sub, S, review_passed, review_passed_total, exact),
    wrv_camp_check_sum_field(Sub, S, review_failed, review_failed_total, exact),
    wrv_camp_check_sum_field(Sub, S, review_total, review_total, exact),
    wrv_camp_findings(Sub, Findings),
    wp_json_get(S, review_findings, [], SFindings),
    SFindings == Findings,
    wp_json_get(S, total_seconds, 0, STotal),
    wp_json_get(S, avg_seconds, 0, SAvg),
    ExpectedAvg is round((STotal / Runs) * 1000) / 1000,
    wrv_camp_close(ExpectedAvg, SAvg).

wrv_camp_check_sum_field(Rows, Obj, Key, Kind) :-
    wrv_camp_check_sum_field(Rows, Obj, Key, Key, Kind).
wrv_camp_check_sum_field(Rows, Obj, Key, OutKey, Kind) :-
    wrv_camp_sum(Rows, Key, Expected),
    wp_json_get(Obj, OutKey, -1, Actual),
    (   Kind == close
    ->  wrv_camp_close(Expected, Actual)
    ;   Expected =:= Actual
    ).

wrv_camp_totals_ok(Totals, Rows) :-
    Totals = json(_),
    length(Rows, Total),
    findall(1, ( member(R, Rows),
                 wp_json_get(R, accepted, @(false), @(true)) ), PL),
    length(PL, Passed),
    Failed is Total - Passed,
    wp_json_get(Totals, total_tasks, -1, TTotal), TTotal =:= Total,
    wp_json_get(Totals, passed, -1, TPassed), TPassed =:= Passed,
    wp_json_get(Totals, failed, -1, TFailed), TFailed =:= Failed,
    wrv_camp_check_totals_field(Rows, Totals, calls, exact),
    wrv_camp_check_totals_field(Rows, Totals, prompt_tokens, exact),
    wrv_camp_check_totals_field(Rows, Totals, completion_tokens, exact),
    wrv_camp_check_totals_field(Rows, Totals, model_seconds, close),
    wrv_camp_check_totals_field(Rows, Totals, total_seconds, close),
    wrv_camp_check_totals_field(Rows, Totals, cases_right, exact),
    wrv_camp_check_totals_field(Rows, Totals, cases_total, exact),
    wrv_camp_check_totals_field(Rows, Totals, examples, exact),
    wrv_camp_check_totals_field(Rows, Totals, edge_cases, exact),
    wrv_camp_check_totals_field(Rows, Totals, random_cases, exact),
    wrv_camp_check_totals_field(Rows, Totals, repairs_used, exact),
    wrv_camp_check_totals_field(Rows, Totals, review_passed, exact),
    wrv_camp_check_totals_field(Rows, Totals, review_failed, exact),
    wrv_camp_check_totals_field(Rows, Totals, review_total, exact),
    wrv_camp_findings(Rows, Findings),
    wp_json_get(Totals, review_findings, [], TFindings),
    TFindings == Findings.

wrv_camp_check_totals_field(Rows, Totals, Key, Kind) :-
    wrv_camp_sum(Rows, Key, Expected),
    wp_json_get(Totals, Key, -1, Actual),
    ( Kind == close -> wrv_camp_close(Expected, Actual)
    ; Expected =:= Actual
    ).

wrv_camp_review_metrics_ok(RM, Totals) :-
    RM = json(_), Totals = json(_),
    wp_json_get(RM, passed, -1, RP),
    wp_json_get(Totals, review_passed, -2, TP), RP =:= TP,
    wp_json_get(RM, failed, -1, RF),
    wp_json_get(Totals, review_failed, -2, TF), RF =:= TF,
    wp_json_get(RM, total, -1, RT),
    wp_json_get(Totals, review_total, -2, TT), RT =:= TT,
    wp_json_get(RM, findings, [], RFind),
    wp_json_get(Totals, review_findings, [], TFind),
    RFind == TFind.

wrv_camp_pair_ok(Pair, Summaries) :-
    Pair = json(_),
    wp_json_get(Pair, name, '', Name0), wrv_atom_or_empty(Name0, Name),
    findall(E,
            ( member(E, Summaries),
              wp_json_get(E, arm, e, e),
              wp_json_get(E, name, '', EN0), wrv_atom_or_empty(EN0, EN),
              EN == Name
            ),
            Es),
    Es = [E|_],
    findall(M,
            ( member(M, Summaries),
              wp_json_get(M, arm, e, m),
              wp_json_get(M, name, '', MN0), wrv_atom_or_empty(MN0, MN),
              MN == Name
            ),
            Ms),
    Ms = [M|_],
    wp_json_get(E, pass_at_1, @(false), EP1),
    wp_json_get(Pair, e_pass_at_1, @(false), PP1), PP1 == EP1,
    wp_json_get(M, pass_at_1, @(false), MP1),
    wp_json_get(Pair, m_pass_at_1, @(false), PM1), PM1 == MP1,
    wrv_camp_sum([E], passed_runs, EPassed),
    wp_json_get(Pair, e_passed_runs, -1, PEP), PEP =:= EPassed,
    wrv_camp_sum([M], passed_runs, MPassed),
    wp_json_get(Pair, m_passed_runs, -1, PMP), PMP =:= MPassed,
    wp_json_get(Pair, passed_runs_delta, 0, PPassD),
    PPassD =:= MPassed - EPassed,
    wrv_camp_check_pair_metric(E, M, Pair, calls, exact),
    wrv_camp_check_pair_metric(E, M, Pair, prompt_tokens, exact),
    wrv_camp_check_pair_metric(E, M, Pair, completion_tokens, exact),
    wrv_camp_check_pair_metric(E, M, Pair, model_seconds, close),
    wrv_camp_check_pair_metric(E, M, Pair, total_seconds, close).

wrv_camp_check_pair_metric(E, M, Pair, Key, Kind) :-
    wrv_camp_sum([E], Key, EV),
    wrv_camp_sum([M], Key, MV),
    atom_concat('e_', Key, EKey),
    atom_concat('m_', Key, MKey),
    atom_concat(Key, '_delta', DKey),
    wp_json_get(Pair, EKey, -1, PE),
    wp_json_get(Pair, MKey, -1, PM),
    wp_json_get(Pair, DKey, -1, PD),
    ( Kind == close -> wrv_camp_close(EV, PE), wrv_camp_close(MV, PM)
    ; EV =:= PE, MV =:= PM
    ),
    ExpectedD is MV - EV,
    ( Kind == close -> wrv_camp_close(ExpectedD, PD)
    ; ExpectedD =:= PD
    ).

wrv_camp_sum(Rows, Key, Total) :-
    findall(V,
            ( member(R, Rows),
              wp_json_get(R, Key, 0, V),
              number(V)
            ),
            Vs),
    wrv_camp_sum_list(Vs, 0, Total).

wrv_camp_sum_list([], Acc, Acc).
wrv_camp_sum_list([V|Vs], Acc, Total) :-
    Acc1 is Acc + V,
    wrv_camp_sum_list(Vs, Acc1, Total).

wrv_camp_findings(Rows, Findings) :-
    findall(F,
            ( member(R, Rows),
              wp_json_get(R, review_findings, [], Fs),
              is_list(Fs),
              member(F, Fs),
              atom(F), F \== ''
            ),
            Fs0),
    sort(Fs0, Findings).

wrv_camp_close(A, B) :-
    number(A), number(B),
    abs(A - B) < 0.01.

%% ---- prompt checks ------------------------------------------------------

wrv_prompt_checks(Dir, RJ, C0, C1) :-
    wp_json_get(RJ, quality, json([]), Q),
    (   Q = json(QPairs), QPairs \== []
    ->  B0 = true, D0 = 'report.json has quality evidence'
    ;   B0 = false, D0 = 'report.json has no quality evidence'
    ),
    wrv_add(C0, 'report_quality', B0, D0, C2),
    wp_json_get(Q, pass, @(false), PassJ),
    wrv_bool_term(PassJ, PassB),
    wrv_add(C2, 'reported_pass', PassB, 'quality pass flag', C3),
    wrv_check_quality_consistency(Q, C3, C4),
    wrv_check_proof(Dir, Q, C4, C5),
    wrv_check_execution(Dir, Q, C5, C6),
    wrv_check_workspace(Dir, Q, C6, C7),
    wrv_check_transformations(Dir, Q, C7, C8),
    wrv_check_patch(Dir, Q, C8, C9),
    wrv_check_formal(Dir, RJ, C9, C10),
    wrv_check_evidence(Dir, Q, C10, C11),
    wrv_check_tests(Dir, Q, C11, C12),
    wrv_check_counterexamples(Dir, C12, C13),
    wrv_check_prompt_git(Dir, Q, C13, C1).

wrv_check_quality_consistency(Q, C0, C1) :-
    wp_json_get(Q, planned, @(false), PlannedJ),
    wp_json_get(Q, proof_pass, @(false), PPJ),
    wp_json_get(Q, execution_pass, @(false), EPJ),
    wp_json_get(Q, workspace_pass, @(false), WPJ),
    wp_json_get(Q, test_pass, @(false), TPJ),
    wp_json_get(Q, test, json([]), QT),
    wp_json_get(QT, configured, @(false), TestConfJ),
    ( TestConfJ == @(false) -> TestOkJ = @(true) ; TestOkJ = TPJ ),
    wp_json_get(Q, conflicts, [], Conflicts),
    wp_json_get(Q, pass, @(false), PassJ),
    wp_json_get(Q, git, json([]), GitJ),
    wp_json_get(Q, git_committed, @(false), GCJ),
    wp_json_get(GitJ, committed, @(false), GitComJ),
    wrv_git_pass_flag(GitJ, GitOk),
    (   PlannedJ == @(true), PPJ == @(true), EPJ == @(true),
        WPJ == @(true), TestOkJ == @(true), Conflicts == [], GitOk == true
    ->  Expected = @(true)
    ;   Expected = @(false)
    ),
    wrv_verification_agrees(Q, PlannedJ, PPJ, EPJ, WPJ, TPJ, TestConfJ,
                            Conflicts, PassJ, VerOk),
    (   PassJ == Expected, GCJ == GitComJ, VerOk == true
    ->  B = true, D = 'pass flag agrees with component, verification, conflict and git flags'
    ;   B = false,
        format(atom(D), 'pass/git/verification flags ~w/~w/~w disagree with evidence (expected pass ~w)',
               [PassJ, GCJ, VerOk, Expected])
    ),
    wrv_add(C0, 'quality_consistency', B, D, C1).

wrv_verification_agrees(Q, PlannedJ, PPJ, EPJ, WPJ, TPJ, TestConfJ,
                        Conflicts, PassJ, Ok) :-
    wp_json_get(Q, verification, none, V),
    (   V == none
    ->  Ok = true
    ;   V = json(_),
        wp_json_get(V, generation_pass, @(false), GenJ),
        wp_json_get(V, internal_consistency_pass, @(false), IntJ),
        wp_json_get(V, external_test_status, '', ExtStatus),
        wp_json_get(V, external_test_pass, @(false), ExtPassJ),
        wp_json_get(V, independently_verified, @(false), IndepJ),
        wp_json_get(V, accepted, @(false), AccJ),
        ( PlannedJ == @(true), PPJ == @(true) -> ExpGen = @(true) ; ExpGen = @(false) ),
        ( PPJ == @(true), EPJ == @(true), WPJ == @(true), Conflicts == []
        ->  ExpInt = @(true) ; ExpInt = @(false) ),
        ( TestConfJ == @(false) -> ExpStatus = not_configured
        ; TPJ == @(true) -> ExpStatus = passed
        ; ExpStatus = failed
        ),
        ( ExpStatus == passed -> ExpIndep = @(true) ; ExpIndep = @(false) ),
        ( ExpStatus == not_configured -> ExpectedExtPass = @(false)
        ; ExpectedExtPass = TPJ
        ),
        GenJ == ExpGen, IntJ == ExpInt, ExtStatus == ExpStatus,
        ExtPassJ == ExpectedExtPass, IndepJ == ExpIndep,
        AccJ == PassJ
    ->  Ok = true
    ;   Ok = false
    ).

wrv_check_proof(Dir, Q, C0, C1) :-
    wrv_run_file(Dir, 'proof.json', F),
    (   wrv_read_json(F, PJ), PJ = json(_),
        wp_json_get(PJ, stage, '', proof),
        wp_json_get(PJ, pass, @(false), PPJ),
        wp_json_get(PJ, planned, @(false), PlannedJ),
        wp_json_get(PJ, program_check_errors, [], PCE),
        wp_json_get(PJ, mismatches, [], Mis),
        wp_json_get(PJ, examples_total, -1, ExT),
        wp_json_get(PJ, edges_total, -1, EdT),
        wp_json_get(PJ, random_cases, -1, RT),
        wp_json_get(Q, proof_pass, @(false), QPP),
        wp_json_get(Q, examples, -1, QEx),
        wp_json_get(Q, edge_cases, -1, QEd),
        wp_json_get(Q, random_cases, -1, QR),
        PPJ == @(true), PlannedJ == @(true),
        PCE == [], Mis == [], PPJ == QPP,
        wrv_same_num(ExT, QEx), wrv_same_num(EdT, QEd), wrv_same_num(RT, QR)
    ->  B = true, D = 'proof.json passes and agrees with report'
    ;   B = false, D = 'proof.json missing, failed, or disagrees with report'
    ),
    wrv_add(C0, 'proof_artifact', B, D, C1).

wrv_check_execution(Dir, Q, C0, C1) :-
    wrv_run_file(Dir, 'execution.json', F),
    (   wrv_read_json(F, EJ), EJ = json(_),
        wp_json_get(EJ, stage, '', execution),
        wp_json_get(EJ, pass, @(false), EPJ),
        wp_json_get(EJ, calls, -1, ECalls),
        wp_json_get(EJ, examples, -1, EEx),
        wp_json_get(EJ, edge_cases, -1, EEd),
        wp_json_get(EJ, random_cases, -1, ERand),
        wp_json_get(EJ, targets, [], ETargets),
        wp_json_get(EJ, wrong_cases, [], EWrongs),
        wp_json_get(Q, execution_pass, @(false), QEP),
        wp_json_get(Q, calls, -1, QCalls),
        wp_json_get(Q, examples, -1, QEx),
        wp_json_get(Q, edge_cases, -1, QEd),
        wp_json_get(Q, random_cases, -1, QRand),
        wp_json_get(Q, execution, [], QTargets),
        EPJ == @(true), EPJ == QEP,
        EWrongs == [],
        ETargets == QTargets,
        ETargets \== [],
        wrv_same_num(ECalls, QCalls), wrv_same_num(EEx, QEx),
        wrv_same_num(EEd, QEd), wrv_same_num(ERand, QRand),
        wrv_all_exec_rows_ok(ETargets)
    ->  B = true, D = 'execution.json passes and agrees with report'
    ;   B = false, D = 'execution.json missing, failed, or disagrees with report'
    ),
    wrv_add(C0, 'execution_artifact', B, D, C1).

wrv_all_exec_rows_ok([]).
wrv_all_exec_rows_ok([Row|Rows]) :-
    wp_json_get(Row, pass, @(false), @(true)),
    wp_json_get(Row, cases_right, -1, R),
    wp_json_get(Row, cases_total, -1, T),
    wrv_same_num(R, T), number(T), T > 0,
    wrv_all_exec_rows_ok(Rows).

wrv_check_workspace(Dir, Q, C0, C1) :-
    wrv_run_file(Dir, 'workspace_verification.json', F),
    wp_json_get(Q, write_dir, '', WriteDir),
    (   wrv_read_json(F, WJ), WJ = json(_),
        wp_json_get(WJ, stage, '', workspace_verification),
        wp_json_get(WJ, pass, @(false), WPJ),
        wp_json_get(WJ, targets, [], WTargets),
        wp_json_get(WJ, wrong_cases, [], WWrongs),
        wp_json_get(Q, workspace_pass, @(false), QWP),
        wp_json_get(Q, workspace_verification, [], QTargets),
        wp_json_get(Q, calls, -1, QCalls),
        WPJ == @(true), WPJ == QWP, WWrongs == [],
        WTargets == QTargets,
        wrv_workspace_targets_ok(WriteDir, WTargets, QCalls)
    ->  B = true, D = 'workspace verification artifact is consistent'
    ;   B = false, D = 'workspace verification artifact missing or inconsistent'
    ),
    wrv_add(C0, 'workspace_artifact', B, D, C1).

wrv_workspace_targets_ok('', [], _) :- !.
wrv_workspace_targets_ok('', Targets, _) :-
    Targets \== [], !, fail.
wrv_workspace_targets_ok(WriteDir, Targets, QCalls) :-
    WriteDir \== '',
    Targets \== [],
    forall(member(Row, Targets),
           ( wp_json_get(Row, pass, @(false), @(true)),
             wp_json_get(Row, cases_right, -1, R),
             wp_json_get(Row, cases_total, -1, T),
             wrv_same_num(R, T), wrv_same_num(T, QCalls),
             number(T), T > 0
           )).

wrv_check_transformations(Dir, Q, C0, C1) :-
    wrv_run_file(Dir, 'transformations.json', F),
    (   wrv_read_json(F, TJ), TJ = json(_),
        wp_json_get(TJ, stage, '', transformations),
        wp_json_get(TJ, targets, [], TTargets),
        wp_json_get(Q, transformations, [], QTargets),
        wp_json_get(Q, conflicts, [], Conflicts),
        wp_json_get(Q, applied, [], Applied),
        wp_json_get(Q, write_dir, '', WriteDir),
        TTargets == QTargets, Conflicts == [],
        TTargets \== [],
        wrv_transformation_rows_ok(TTargets, WriteDir),
        wrv_applied_rows_ok(TTargets, Applied)
    ->  B = true, D = 'transformations, artifacts and workspace files agree'
    ;   B = false, D = 'transformations artifact missing, conflicting or stale'
    ),
    wrv_add(C0, 'transformations_artifact', B, D, C1).

wrv_transformation_rows_ok([], _).
wrv_transformation_rows_ok([Row|Rows], WriteDir) :-
    wp_json_get(Row, target, '', Target), atom(Target), Target \== '',
    wp_json_get(Row, ok, @(false), @(true)),
    wp_json_get(Row, file, '', File), atom(File), File \== '',
    wp_json_get(Row, path, '', Path), atom(Path), Path \== '',
    exists_file(Path),
    wp_json_get(Row, chars, 0, Chars), integer(Chars), Chars > 0,
    wp_json_get(Row, status, '', Status),
    wp_json_get(Row, written, '', Written),
    wrv_transformation_status_ok(Status, WriteDir, Path, Written),
    wrv_transformation_rows_ok(Rows, WriteDir).

wrv_transformation_status_ok(not_written, '', Path, '') :-
    exists_file(Path).
wrv_transformation_status_ok(Status, WriteDir, Path, Written) :-
    WriteDir \== '',
    memberchk(Status, [written, replaced, same, embedded, embedded_updated]),
    atom(Written), Written \== '',
    exists_file(Written),
    wrv_written_file_matches(Status, Path, Written).

wrv_written_file_matches(Status, Path, Written) :-
    memberchk(Status, [written, replaced, same]),
    !,
    catch(( read_file_to_codes(Path, A), read_file_to_codes(Written, B),
            A == B ), _, fail).
wrv_written_file_matches(Status, _Path, Written) :-
    memberchk(Status, [embedded, embedded_updated]),
    catch(( read_file_to_codes(Written, Codes), atom_codes(Atom, Codes),
            sub_atom(Atom, _, _, _, 'bugyguard:begin'),
            sub_atom(Atom, _, _, _, 'bugyguard:end') ), _, fail).

wrv_applied_rows_ok(QTargets, Applied) :-
    findall(Row,
            ( member(Row, QTargets),
              wp_json_get(Row, status, '', St),
              memberchk(St, [written, replaced, embedded, embedded_updated])
            ),
            WriteRows),
    length(WriteRows, N),
    length(Applied, N),
    forall(member(A, Applied),
           ( wp_json_get(A, path, '', P), atom(P), P \== '', exists_file(P) )).

wrv_check_patch(Dir, Q, C0, C1) :-
    wp_json_get(Q, patch, json([]), QP),
    wp_json_get(Q, transformations, [], Trans),
    wp_json_get(Q, write_dir, '', WriteDir),
    wrv_run_file(Dir, 'patch.json', PF),
    wrv_run_file(Dir, 'changes.patch', CF),
    (   wrv_read_json(PF, PJ), PJ == QP, PJ = json(_),
        exists_file(CF),
        catch(read_file_to_codes(CF, PC), _, fail),
        length(PC, NB),
        wp_json_get(PJ, bytes, -1, Bytes), Bytes =:= NB,
        wp_json_get(PJ, enabled, @(false), EnJ),
        wrv_patch_enabled_matches(WriteDir, EnJ),
        wp_json_get(PJ, path, '', PP), wrv_patch_path_ok(PP),
        wp_json_get(PJ, files, [], PFiles), is_list(PFiles),
        wp_json_get(PJ, skipped, [], PSkipped), PSkipped == [],
        wrv_patch_files_match(Trans, PFiles, WriteDir),
        wrv_patch_headers(PFiles, PC)
    ->  B = true, D = 'patch artifact agrees with transformations'
    ;   B = false, D = 'patch artifact missing or disagrees with transformations'
    ),
    wrv_add(C0, 'patch_artifact', B, D, C1).

wrv_patch_enabled_matches(WriteDir, EnJ) :-
    ( WriteDir == '' -> Expected = @(false) ; Expected = @(true) ),
    EnJ == Expected.

wrv_patch_path_ok(PP) :-
    atom(PP), sub_atom(PP, _, _, 0, 'changes.patch').

wrv_patch_files_match(Trans, PFiles, WriteDir) :-
    findall(Row,
            ( member(Row, Trans),
              wp_json_get(Row, status, '', St),
              memberchk(St, [written, replaced, embedded, embedded_updated])
            ),
            Changed),
    ( WriteDir == '' -> Expected = [] ; Expected = Changed ),
    length(Expected, N), length(PFiles, N),
    forall(member(Row, Expected),
           ( wp_json_get(Row, file, '', File),
             wp_json_get(Row, target, '', Target),
             wp_json_get(Row, status, '', Status),
             wp_json_get(Row, written, '', Path),
             wrv_patch_expected_old(Status, ExpectedOld),
             wrv_patch_file_matches(PFiles, File, Target, Status,
                                   ExpectedOld, Path)
           )).

wrv_patch_expected_old(written, added) :- !.
wrv_patch_expected_old(_, modified).

wrv_patch_file_matches(PFiles, File, Target, Status, ExpectedOld, Path) :-
    member(PF, PFiles),
    wp_json_get(PF, file, '', F2), F2 == File,
    wp_json_get(PF, target, '', T2), T2 == Target,
    wp_json_get(PF, status, '', S2), S2 == Status,
    wp_json_get(PF, old, '', O2), O2 == ExpectedOld,
    wp_json_get(PF, path, '', P2), P2 == Path.

wrv_patch_headers([], _) :- !.
wrv_patch_headers(PFiles, PC) :-
    catch(atom_codes(PatchAtom, PC), _, fail),
    wrv_patch_headers_atom(PFiles, PatchAtom).

wrv_patch_headers_atom([], _).
wrv_patch_headers_atom([PF|PFs], PatchAtom) :-
    wp_json_get(PF, file, '', File),
    format(atom(Needle), '+++ b/~w', [File]),
    sub_atom(PatchAtom, _, _, _, Needle),
    wrv_patch_headers_atom(PFs, PatchAtom).

wrv_check_formal(Dir, RJ, C0, C1) :-
    wrv_run_file(Dir, 'formal_representation.json', FF),
    wrv_run_file(Dir, 'knowledge.json', KF),
    (   wrv_read_json(FF, FJ), FJ = json(_),
        wrv_read_json(KF, KJ), KJ = json(_),
        wp_json_get(FJ, program, '', Prog),
        ( atom(Prog), Prog \== '' ; string(Prog) ),
        wp_json_get(FJ, functions, [], Fns), is_list(Fns), Fns \== [],
        wp_json_get(FJ, method, '', FMethod),
        wp_json_get(RJ, method, '', RMethod),
        FMethod == RMethod,
        wp_json_get(KJ, method, '', KMethod), KMethod == RMethod,
        wp_json_get(KJ, source, '', KSource),
        wp_json_get(RJ, source, '', RSource),
        KSource == RSource
    ->  B = true, D = 'formal representation and knowledge artifacts agree'
    ;   B = false, D = 'formal representation or knowledge artifact missing/inconsistent'
    ),
    wrv_add(C0, 'formal_artifact', B, D, C1).

wrv_check_evidence(Dir, Q, C0, C1) :-
    wrv_run_file(Dir, 'evidence.json', F),
    wrv_run_file(Dir, 'tests.json', TF),
    wp_json_get(Q, evidence, json([]), QE),
    (   wrv_read_json(F, EJ), EJ == QE, EJ = json(_),
        wrv_read_json(TF, TJ), TJ = json(_),
        wp_json_get(EJ, provenance, '', model),
        wp_json_get(EJ, independent, @(false), IndJ),
        wp_json_get(EJ, rejected_errors, [], RE),
        wp_json_get(EJ, counts, json([]), Counts),
        wp_json_get(Counts, rejected, -1, Rej),
        wp_json_get(Counts, consistent, 0, Cons),
        wp_json_get(Counts, proposed, 0, Prop),
        wp_json_get(Counts, target_equivalent, 0, Targ),
        wp_json_get(Counts, externally_verified, 0, ExtV),
        wp_json_get(Counts, adversarially_reviewed, 0, Adv),
        wp_json_get(EJ, definitions, [], Defs),
        wp_json_get(EJ, facts, [], Facts),
        wp_json_get(EJ, target_equivalence, [], Targs),
        wp_json_get(EJ, external_tests, json([]), Ext),
        wp_json_get(EJ, semantic_review, json([]), Sem),
        IndJ == @(false), RE == [], Rej =:= 0,
        Cons >= 1, Prop >= 0, Targ >= 0, ExtV >= 0, Adv >= 0,
        wrv_evidence_rows_ok(Defs, [consistent, proposed]),
        wrv_evidence_rows_ok(Facts, [consistent, rejected]),
        wrv_no_false_independence(Facts),
        wrv_evidence_rows_ok(Targs, [target_equivalent, rejected]),
        wrv_external_status_ok(Ext, TJ),
        wp_json_get(Sem, independent, @(false), @(false))
    ->  B = true, D = 'evidence statuses are consistent and do not overclaim independence'
    ;   B = false, D = 'evidence artifact missing, disagrees with report, overclaims verification, or has rejects'
    ),
    wrv_add(C0, 'evidence_artifact', B, D, C1).

wrv_evidence_rows_ok([], _).
wrv_evidence_rows_ok([Row|Rows], Allowed) :-
    wp_json_get(Row, status, '', St),
    memberchk(St, Allowed),
    wp_json_get(Row, independent, @(false), @(false)),
    wrv_evidence_rows_ok(Rows, Allowed).

wrv_no_false_independence([]).
wrv_no_false_independence([Row|Rows]) :-
    wp_json_get(Row, status, '', St),
    \+ memberchk(St, [verified, supported, externally_verified]),
    wrv_no_false_independence(Rows).

wrv_external_status_ok(Ext, TJ) :-
    wp_json_get(Ext, status, '', Status),
    wp_json_get(Ext, independent, @(false), IndJ),
    wp_json_get(TJ, configured, @(false), ConfJ),
    wp_json_get(TJ, pass, @(false), PassJ),
    (   ConfJ == @(false)
    ->  Status == not_configured, IndJ == @(false), PassJ == @(false)
    ;   PassJ == @(true)
    ->  Status == externally_verified, IndJ == @(true)
    ;   Status == rejected, IndJ == @(true)
    ).

wrv_check_tests(Dir, Q, C0, C1) :-
    wrv_run_file(Dir, 'tests.json', F),
    wp_json_get(Q, test, json([]), QT),
    wp_json_get(Q, test_pass, @(false), QTP),
    (   wrv_read_json(F, TJ), TJ == QT, TJ = json(_),
        wp_json_get(TJ, pass, @(false), TPJ),
        wp_json_get(TJ, configured, @(false), ConfJ),
        TPJ == QTP,
        wrv_test_configured_ok(ConfJ, TJ),
        wrv_test_outcome_ok(ConfJ, TPJ, TJ)
    ->  B = true, D = 'tests.json agrees with report and test log or not_configured status'
    ;   B = false, D = 'tests.json missing, failed, or disagrees with report'
    ),
    wrv_add(C0, 'tests_artifact', B, D, C1).

wrv_test_configured_ok(@(true), TJ) :-
    wp_json_get(TJ, exit, '', 0),
    wp_json_get(TJ, log, '', Log),
    atom(Log), Log \== '', exists_file(Log).
wrv_test_configured_ok(@(false), TJ) :-
    wp_json_get(TJ, log, '', ''),
    wp_json_get(TJ, status, '', not_configured),
    wp_json_get(TJ, pass, @(false), @(false)),
    wp_json_get(TJ, exit, '', not_run).

wrv_test_outcome_ok(@(false), @(false), _) :- !.
wrv_test_outcome_ok(@(true), TPJ, TJ) :-
    wp_json_get(TJ, status, '', Status),
    ( TPJ == @(true) -> Status == passed ; memberchk(Status, [failed, skipped]) ).

wrv_check_counterexamples(Dir, C0, C1) :-
    wrv_run_file(Dir, 'counterexample_analysis.json', F),
    (   wrv_read_json(F, AJ), AJ = json(_),
        wp_json_get(AJ, unresolved_faults, [], UF),
        wp_json_get(AJ, preserved, [], Pres),
        wp_json_get(AJ, count, -1, Count),
        UF == [], Pres == [], Count =:= 0
    ->  B = true, D = 'no unresolved counterexamples'
    ;   B = false, D = 'counterexample analysis missing or unresolved'
    ),
    wrv_add(C0, 'counterexamples_artifact', B, D, C1).

wrv_check_prompt_git(Dir, Q, C0, C1) :-
    wrv_run_file(Dir, 'git.json', F),
    wp_json_get(Q, git, json([]), QG),
    (   wrv_read_json(F, GJ), GJ == QG, GJ = json(_)
    ->  B = true, D = 'git.json agrees with report'
    ;   B = false, D = 'git.json missing or disagrees with report'
    ),
    wrv_add(C0, 'git_artifact', B, D, C2),
    wp_json_get(Q, write_dir, '', WriteDir),
    wrv_check_git_claim(QG, WriteDir, C2, C1).

wrv_check_git_claim(GitJ, WriteDir, C0, C1) :-
    wp_json_get(GitJ, requested, @(false), ReqJ),
    wp_json_get(GitJ, committed, @(false), ComJ),
    wp_json_get(GitJ, inside, @(false), InsideJ),
    wp_json_get(GitJ, repo_root, '', Repo0),
    wp_json_get(GitJ, head_before, '', HB0),
    wp_json_get(GitJ, head_after, '', HA0),
    wp_json_get(GitJ, files, [], Files),
    wp_json_get(GitJ, message, '', Msg0),
    wp_json_get(GitJ, status, '', Status),
    wrv_atom_or_empty(Repo0, Repo),
    wrv_atom_or_empty(HB0, HB),
    wrv_atom_or_empty(HA0, HA),
    wrv_atom_or_empty(Msg0, Msg),
    wrv_bool_term(ReqJ, Req),
    wrv_bool_term(ComJ, Com),
    wrv_bool_term(InsideJ, Inside),
    (   Com == true
    ->  (   Req == true, Inside == true
        ->  wrv_git_commit_problems(Repo, HB, HA, Files, Msg, WriteDir, Problems),
            (   Problems == []
            ->  B = true, D = 'claimed commit verified in repository'
            ;   wrv_problem_text(Problems, D), B = false
            )
        ;   B = false, D = 'commit claimed without request or inside repository'
        )
    ;   Com == false
    ->  (   memberchk(Status, [disabled, outside, observed, no_changes,
                               not_attempted, commit_failed]),
            ( Req == false -> true ; memberchk(Status, [no_changes, not_attempted, commit_failed]) )
        ->  B = true, D = 'no commit claimed'
        ;   B = false, D = 'git state records neither a commit nor a consistent no-commit status'
        )
    ;   B = false, D = 'git committed flag is not a boolean'
    ),
    wrv_add(C0, 'git_commit', B, D, C1).

wrv_git_commit_problems(Repo, HB, HA, Files, Msg, WriteDir, Problems) :-
    findall(Problem,
            ( member(Check, [repo, hash, message, files, commit, tree]),
              wrv_git_commit_problem(Check, Repo, HB, HA, Files, Msg,
                                    WriteDir, Problem),
              Problem \== none
            ),
            Problems).

wrv_git_commit_problem(repo, Repo, _HB, _HA, _Files, _Msg, _WriteDir, P) :-
    (   atom(Repo), Repo \== '', exists_directory(Repo)
    ->  P = none
    ;   format(atom(P), 'repository root missing: ~w', [Repo])
    ).
wrv_git_commit_problem(hash, _Repo, HB, HA, _Files, _Msg, _WriteDir, P) :-
    (   atom(HA), HA \== '', ( HB == '' -> true ; HA \== HB )
    ->  P = none
    ;   P = 'head_after is empty or unchanged'
    ).
wrv_git_commit_problem(message, _Repo, _HB, _HA, _Files, Msg, _WriteDir, P) :-
    ( atom(Msg), Msg \== '' -> P = none ; P = 'commit message missing' ).
wrv_git_commit_problem(files, _Repo, _HB, _HA, Files, _Msg, _WriteDir, P) :-
    (   is_list(Files), Files \== [],
        forall(member(F, Files), ( atom(F), F \== '' ))
    ->  P = none
    ;   P = 'no committed files recorded'
    ).
wrv_git_commit_problem(commit, Repo, _HB, HA, _Files, _Msg, _WriteDir, P) :-
    (   atom(Repo), Repo \== '', atom(HA), HA \== '',
        wrv_git_commit_object(Repo, HA)
    ->  P = none
    ;   P = 'head_after is not a commit in the repository'
    ).
wrv_git_commit_problem(tree, Repo, _HB, HA, Files, _Msg, WriteDir, P) :-
    (   wrv_git_tree_files(Repo, HA, TreeFiles)
    ->  wrv_rel_prefix(WriteDir, Repo, Prefix),
        findall(F,
                ( member(F, Files), atom(F),
                  wrv_join_path(Prefix, F, Path),
                  \+ memberchk(Path, TreeFiles)
                ),
                Missing),
        (   Missing == []
        ->  P = none
        ;   atomic_list_concat(Missing, ', ', MText),
            format(atom(P), 'commit tree lacks files: ~w', [MText])
        )
    ;   P = 'could not read commit tree'
    ).

wrv_git_commit_object(Repo, Hash) :-
    codegen_shell_quote(Hash, QH),
    format(atom(Sub), 'cat-file -t ~w', [QH]),
    wrv_git_shell(Repo, Sub, Exit, Codes),
    Exit =:= 0,
    atom_codes(Text0, Codes),
    catch(wrv_trim(Text0, Text), _, fail),
    Text == commit.

wrv_git_tree_files(Repo, Hash, Files) :-
    codegen_shell_quote(Hash, QH),
    format(atom(Sub), 'ls-tree -r --name-only ~w', [QH]),
    wrv_git_shell(Repo, Sub, Exit, Codes),
    Exit =:= 0,
    atom_codes(Text, Codes),
    atom_string(Text, S),
    split_string(S, "\n", "\r", Raw),
    findall(A, ( member(X, Raw), atom_string(A, X), A \== '' ), Files).

wrv_git_shell(Repo, Sub, Exit, Codes) :-
    atom(Repo),
    codegen_shell_quote(Repo, QRepo),
    format(atom(Cmd), 'git -C ~w ~w 2>/dev/null', [QRepo, Sub]),
    catch(proc_run(Cmd, 30000, Codes, Exit0), _, (Codes = [], Exit0 = 127)),
    ( integer(Exit0) -> Exit = Exit0 ; Exit = 127 ).

wrv_join_path('', F, F) :- !.
wrv_join_path(Prefix, F, Path) :-
    format(atom(Path), '~w/~w', [Prefix, F]).

wrv_rel_prefix(WriteDir, RepoRoot, Prefix) :-
    (   WriteDir == '', Prefix = ''
    ;   WriteDir == RepoRoot, Prefix = ''
    ;   atom(WriteDir), atom(RepoRoot),
        atom_concat(RepoRoot, Suffix, WriteDir),
        atom_concat('/', Rest, Suffix), Rest \== ''
    ->  Prefix = Rest
    ;   Prefix = ''
    ).

wrv_problem_text([], 'no problems').
wrv_problem_text(Problems, Text) :-
    atomic_list_concat(Problems, '; ', Text).

wrv_git_pass_flag(GitJ, Ok) :-
    wp_json_get(GitJ, requested, @(false), ReqJ),
    wp_json_get(GitJ, committed, @(false), ComJ),
    wp_json_get(GitJ, status, '', Status),
    (   ReqJ == @(true)
    ->  (   ComJ == @(true), Status == committed
        ->  Ok = true
        ;   ComJ == @(false), Status == no_changes
        ->  Ok = true
        ;   Ok = false
        )
    ;   ReqJ == @(false)
    ->  (   ComJ == @(false),
            memberchk(Status, [disabled, outside, observed])
        ->  Ok = true
        ;   Ok = false
        )
    ;   Ok = false
    ).

%% ---- bundle checks ------------------------------------------------------

wrv_bundle_checks(Dir, RJ, C0, C1) :-
    wp_json_get(RJ, pass, @(false), PassJ),
    wrv_bool_term(PassJ, PassB),
    wrv_add(C0, 'reported_pass', PassB, 'bundle pass flag', C2),
    wrv_check_bundle_consistency(RJ, C2, C3),
    wrv_check_bundle_tasks(Dir, RJ, C3, C4),
    wrv_check_bundle_tests(Dir, RJ, C4, C5),
    wrv_check_bundle_git(Dir, RJ, C5, C6),
    wrv_check_bundle_patch(Dir, RJ, C6, C7),
    wrv_check_bundle_files(Dir, RJ, C7, C1).

wrv_check_bundle_consistency(RJ, C0, C1) :-
    wp_json_get(RJ, pass, @(false), PassJ),
    wp_json_get(RJ, tasks_requested, -1, Req),
    wp_json_get(RJ, tasks_completed, -1, Comp),
    wp_json_get(RJ, tasks, [], Rows),
    length(Rows, N),
    wp_json_get(RJ, test_pass, @(false), TPJ),
    wp_json_get(RJ, test, json([]), RT),
    wp_json_get(RT, configured, @(false), TConfJ),
    ( TConfJ == @(false) -> TestOkJ = @(true) ; TestOkJ = TPJ ),
    wp_json_get(RJ, git, json([]), GitJ),
    wp_json_get(RJ, error, '', Err),
    findall(1, ( member(Row, Rows),
                 wp_json_get(Row, pass, @(false), @(true)) ), OkL),
    length(OkL, NOk),
    wrv_git_pass_flag(GitJ, GitOk),
    (   integer(Req), Req >= 1, integer(Comp), Comp =:= Req,
        N =:= Req, NOk =:= N, TestOkJ == @(true), GitOk == true, Err == ''
    ->  Expected = @(true)
    ;   Expected = @(false)
    ),
    (   PassJ == Expected
    ->  B = true, D = 'bundle pass agrees with tasks, test and git'
    ;   B = false,
        format(atom(D), 'bundle pass ~w disagrees with component evidence (expected ~w)',
               [PassJ, Expected])
    ),
    wrv_add(C0, 'pass_consistency', B, D, C1).

wrv_check_bundle_tasks(_Dir, RJ, C0, C1) :-
    wp_json_get(RJ, tasks, [], Rows),
    (   Rows == []
    ->  wrv_add(C0, 'tasks_artifacts', false,
               'bundle report has no task rows', C1)
    ;   wrv_bundle_task_checks(Rows, 1, C0, C2, Problems),
        (   Problems == []
        ->  B = true, D = 'task rows and artifacts are consistent'
        ;   B = false, atomic_list_concat(Problems, '; ', D)
        ),
        wrv_add(C2, 'tasks_artifacts', B, D, C1)
    ).

wrv_bundle_task_checks([], _, C, C, []).
wrv_bundle_task_checks([Row|Rows], I, C0, C, Problems) :-
    format(atom(Prefix), 'task-~d:', [I]),
    wp_json_get(Row, index, -1, RowIndex),
    wp_json_get(Row, pass, @(false), RowPassJ),
    wp_json_get(Row, artifacts, '', ArtDir0),
    wrv_atom_or_empty(ArtDir0, ArtDir),
    wp_json_get(Row, quality, json([]), RowQ),
    findall(Problem,
            ( member(Check, [index, pass, dir, report, flags]),
              wrv_bundle_task_problem(Check, RowIndex, I, RowPassJ, RowQ,
                                     ArtDir, Problem),
              Problem \== none
            ),
            RowProblems),
    (   RowProblems == []
    ->  RowB = true, RowD = 'task row and artifacts are consistent'
    ;   RowB = false, atomic_list_concat(RowProblems, '; ', RowD)
    ),
    format(atom(RowCheckName), '~wrow_artifacts', [Prefix]),
    wrv_add(C0, RowCheckName, RowB, RowD, C1),
    (   RowProblems == []
    ->  wrv_run_file(ArtDir, 'report.json', TRF),
        (   wrv_read_json(TRF, TRJ), TRJ = json(_),
            catch(wrv_prompt_checks(ArtDir, TRJ, [], TaskChecks0), _, fail)
        ->  reverse(TaskChecks0, TaskChecksOrd),
            wrv_prefix_append(TaskChecksOrd, Prefix, C1, C2),
            findall(PD,
                    ( member(rv(N, false, Det), TaskChecksOrd),
                      format(atom(PD), '~w~w: ~w', [Prefix, N, Det])
                    ),
                    CheckProblems)
        ;   format(atom(TaskCheckName), '~wreport_artifact', [Prefix]),
            wrv_add(C1, TaskCheckName, false,
                   'task report unreadable for independent review', C2),
            CheckProblems = []
        )
    ;   format(atom(Prefix2), '~w ', [Prefix]),
        findall(PD, ( member(P, RowProblems),
                      format(atom(PD), '~w~w', [Prefix2, P]) ), CheckProblems),
        C2 = C1
    ),
    I1 is I + 1,
    wrv_bundle_task_checks(Rows, I1, C2, C, RestProblems),
    append(CheckProblems, RestProblems, Problems).

wrv_bundle_task_problem(index, RowIndex, I, _, _, _, P) :-
    ( RowIndex =:= I -> P = none ; format(atom(P), 'row index ~w expected ~w', [RowIndex, I]) ).
wrv_bundle_task_problem(pass, _, _, RowPassJ, _, _, P) :-
    ( RowPassJ == @(true) -> P = none ; P = 'task pass flag is false' ).
wrv_bundle_task_problem(dir, _, _, _, _, ArtDir, P) :-
    ( atom(ArtDir), ArtDir \== '', exists_directory(ArtDir)
    ->  P = none
    ;   format(atom(P), 'task artifact directory missing: ~w', [ArtDir])
    ).
wrv_bundle_task_problem(report, _, _, _, _, ArtDir, P) :-
    (   atom(ArtDir), ArtDir \== '',
        wrv_run_file(ArtDir, 'report.json', RF),
        exists_file(RF), wrv_read_json(RF, json(_)),
        wrv_run_file(ArtDir, 'proof.json', PF), exists_file(PF)
    ->  P = none
    ;   P = 'task report or proof artifact missing'
    ).
wrv_bundle_task_problem(flags, _, _, RowPassJ, RowQ, ArtDir, P) :-
    (   atom(ArtDir), ArtDir \== '',
        wrv_run_file(ArtDir, 'report.json', RF),
        wrv_read_json(RF, TRJ), TRJ = json(_),
        wp_json_get(TRJ, quality, json([]), TQ),
        wp_json_get(TQ, pass, @(false), TPass),
        TPass == RowPassJ,
        wrv_row_quality_matches(RowQ, TQ)
    ->  P = none
    ;   P = 'task summary flags disagree with task report'
    ).

wrv_row_quality_matches(RowQ, TQ) :-
    forall(member(Key, [proof_pass, execution_pass, workspace_pass,
                        test_pass, edge_cases, random_cases, applied,
                        conflicts, rolled_back]),
           (   wp_json_get(RowQ, Key, none, RV),
               (   RV == none
               ->  true
               ;   wp_json_get(TQ, Key, missing, TV),
                   RV == TV
               )
           )).

wrv_prefix_append([], _, C, C).
wrv_prefix_append([rv(N, B, D)|Rest], Prefix, C0, C1) :-
    ( Prefix == '' -> N2 = N
    ; format(atom(N2), '~w~w', [Prefix, N])
    ),
    wrv_add(C0, N2, B, D, C2),
    wrv_prefix_append(Rest, Prefix, C2, C1).

wrv_check_bundle_tests(Dir, RJ, C0, C1) :-
    wp_json_get(RJ, test, json([]), RT),
    wp_json_get(RJ, test_pass, @(false), RTP),
    wrv_run_file(Dir, 'tests.json', TestFile),
    (   wrv_read_json(TestFile, TJ), TJ == RT, TJ = json(_),
        wp_json_get(TJ, pass, @(false), TPJ),
        wp_json_get(TJ, configured, @(false), ConfJ),
        TPJ == RTP,
        wrv_test_configured_ok(ConfJ, TJ),
        wrv_test_outcome_ok(ConfJ, TPJ, TJ)
    ->  B = true, D = 'bundle tests.json agrees with report and log exists'
    ;   B = false, D = 'bundle tests.json missing, failed, or disagrees with report'
    ),
    wrv_add(C0, 'tests_artifact', B, D, C1).

wrv_check_bundle_git(Dir, RJ, C0, C1) :-
    wp_json_get(RJ, git, json([]), G),
    wrv_run_file(Dir, 'git.json', F),
    (   wrv_read_json(F, GJ), GJ == G, GJ = json(_)
    ->  B = true, D = 'bundle git.json agrees with report'
    ;   B = false, D = 'bundle git.json missing or disagrees with report'
    ),
    wrv_add(C0, 'git_artifact', B, D, C2),
    wrv_bundle_write_dir(RJ, WriteDir),
    wrv_check_git_claim(G, WriteDir, C2, C1).

wrv_bundle_write_dir(RJ, WriteDir) :-
    wp_json_get(RJ, tasks, [], Rows),
    (   member(Row, Rows),
        wp_json_get(Row, artifacts, '', ArtDir0),
        wrv_atom_or_empty(ArtDir0, ArtDir),
        ArtDir \== '',
        wrv_run_file(ArtDir, 'report.json', RF),
        wrv_read_json(RF, TRJ),
        wp_json_get(TRJ, quality, json([]), TQ),
        wp_json_get(TQ, write_dir, '', WD)
    ->  WriteDir = WD
    ;   WriteDir = ''
    ).

wrv_check_bundle_patch(Dir, RJ, C0, C1) :-
    wp_json_get(RJ, patch, json([]), QP),
    wp_json_get(RJ, tasks, [], Rows),
    wrv_bundle_write_dir(RJ, WriteDir),
    wrv_run_file(Dir, 'patch.json', PF),
    wrv_run_file(Dir, 'changes.patch', CF),
    (   wrv_read_json(PF, PJ), PJ == QP, PJ = json(_),
        exists_file(CF),
        catch(read_file_to_codes(CF, PC), _, fail),
        length(PC, NB),
        wp_json_get(PJ, bytes, -1, Bytes), Bytes =:= NB,
        wp_json_get(PJ, enabled, @(false), EnJ),
        wrv_patch_enabled_matches(WriteDir, EnJ),
        wp_json_get(PJ, path, '', PP), wrv_patch_path_ok(PP),
        wp_json_get(PJ, files, [], PFiles), is_list(PFiles),
        wp_json_get(PJ, skipped, [], PSkipped), PSkipped == [],
        wrv_bundle_patch_matches(Rows, PFiles),
        wrv_patch_headers(PFiles, PC)
    ->  B = true, D = 'bundle patch artifact agrees with task patches'
    ;   B = false, D = 'bundle patch artifact missing or disagrees with task patches'
    ),
    wrv_add(C0, 'patch_artifact', B, D, C1).

wrv_bundle_patch_matches(Rows, PFiles) :-
    wrv_bundle_patch_expected(Rows, Expected, Skipped),
    Expected == PFiles,
    Skipped == [].

wrv_bundle_patch_expected([], [], []).
wrv_bundle_patch_expected([Row|Rows], Files, Skipped) :-
    wp_json_get(Row, artifacts, '', ArtDir0),
    wrv_atom_or_empty(ArtDir0, ArtDir),
    wp_json_get(Row, index, 1, I),
    (   atom(ArtDir), ArtDir \== '',
        wrv_run_file(ArtDir, 'patch.json', TPF),
        wrv_read_json(TPF, TJ), TJ = json(_)
    ->  true
    ;   TJ = json([])
    ),
    wp_json_get(TJ, files, [], TFiles0),
    wp_json_get(TJ, skipped, [], TSkipped0),
    findall(F2, ( member(F, TFiles0),
                  wp_json_replace(F, task, I, F2) ), TFiles),
    findall(S2, ( member(S, TSkipped0),
                  wp_json_replace(S, task, I, S2) ), TSkipped),
    wrv_bundle_patch_expected(Rows, RFiles, RSkipped),
    append(TFiles, RFiles, Files),
    append(TSkipped, RSkipped, Skipped).

wrv_check_bundle_files(Dir, RJ, C0, C1) :-
    findall(Problem,
            ( member(N, ['report.json', 'tests.json', 'git.json', 'rollback.json']),
              wrv_file_problem(Dir, N, Problem),
              Problem \== none
            ),
            P0),
    wp_json_get(RJ, tasks_requested, 0, Req),
    (   integer(Req), Req =< 0
    ->  P1 = []
    ;   wrv_run_file(Dir, 'tasks', TasksDir),
        ( exists_directory(TasksDir) -> P1 = []
        ; P1 = ['tasks/ directory missing'] )
    ),
    append(P0, P1, Problems),
    (   Problems == []
    ->  B = true, D = 'bundle artifact files present'
    ;   B = false, atomic_list_concat(Problems, '; ', D)
    ),
    wrv_add(C0, 'bundle_artifacts', B, D, C1).

wrv_file_problem(Dir, Name, Problem) :-
    wrv_run_file(Dir, Name, File),
    (   exists_file(File) -> Problem = none
    ;   format(atom(Problem), 'missing ~w', [Name])
    ).

%% ---- repo task checks ---------------------------------------------------

wrv_repo_task_checks(Dir, TaskJ, C0, C1) :-
    wp_json_get(TaskJ, kind, '', Kind),
    wp_json_get(TaskJ, task_id, '', TaskId),
    wp_json_get(TaskJ, repository, '', Repo),
    (   Kind == 'repo-task', atom(TaskId), TaskId \== '',
        atom(Repo), Repo \== ''
    ->  B = true, D = 'task closure has repo-task identity'
    ;   B = false, D = 'task.json lacks repo-task identity'
    ),
    wrv_add(C0, 'task_identity', B, D, C2),
    wp_json_get(TaskJ, pass, @(false), PassJ),
    wrv_bool_term(PassJ, PassB),
    wrv_add(C2, 'reported_pass', PassB, 'task pass flag', C3),
    wrv_check_repo_closure(Dir, TaskJ, C3, C4),
    wrv_check_acceptance(Dir, C4, C5),
    wrv_check_discovery(Dir, TaskJ, C5, C6),
    wrv_check_selection(Dir, TaskJ, C6, C7),
    wrv_check_charter(Dir, TaskJ, C7, C8),
    wrv_check_repo_revision(Dir, TaskJ, C8, C9),
    wrv_check_repo_patch(Dir, TaskJ, C9, C10),
    wrv_check_repo_dry_run(Dir, TaskJ, C10, C11),
    wrv_check_repo_repairs(Dir, TaskJ, C11, C12),
    wrv_check_repo_regressions(Dir, TaskJ, C12, C13),
    wrv_check_repo_review_gate(Dir, TaskJ, C13, C14),
    wrv_check_repo_bundle(Dir, C14, C1).

wrv_check_repo_closure(Dir, TaskJ, C0, C1) :-
    wrv_run_file(Dir, 'report.json', RF),
    wrv_run_file(Dir, 'acceptance.json', AF),
    (   wrv_read_json(RF, RJ), RJ = json(_),
        wrv_read_json(AF, AccJ), AccJ = json(_),
        wp_json_get(TaskJ, pass, @(false), TPass),
        wp_json_get(TaskJ, bundle_pass, @(false), TBPass),
        wp_json_get(TaskJ, test_pass, @(false), TTest),
        wp_json_get(TaskJ, rolled_back, @(false), TRoll),
        wp_json_get(TaskJ, git_committed, @(false), TGit),
        wp_json_get(TaskJ, error, '', TErr),
        wp_json_get(RJ, pass, @(false), RPass),
        wp_json_get(RJ, test_pass, @(false), RTest),
        wp_json_get(RJ, rolled_back, @(false), RRoll),
        wp_json_get(RJ, git_committed, @(false), RGit),
        wp_json_get(AccJ, pass, @(false), AccPass),
        TPass == TBPass, TPass == RPass, TPass == AccPass,
        TTest == RTest, TRoll == RRoll, TGit == RGit,
        ( TRoll == @(true) -> TPass == @(false) ; true ),
        ( TGit == @(true) -> RGit == @(true) ; true ),
        ( TPass == @(true) -> TErr == '' ; true )
    ->  B = true, D = 'task closure agrees with bundle and acceptance reports'
    ;   B = false, D = 'task closure disagrees with bundle or acceptance evidence'
    ),
    wrv_add(C0, 'closure_consistency', B, D, C1).

wrv_check_acceptance(Dir, C0, C1) :-
    wrv_run_file(Dir, 'acceptance.json', AF),
    (   wrv_read_json(AF, AJ), AJ = json(_),
        wp_json_get(AJ, configured, @(false), ConfJ),
        wp_json_get(AJ, checks, [], Checks),
        wp_json_get(AJ, count, -1, Count),
        wp_json_get(AJ, passed, -1, Passed),
        wp_json_get(AJ, failed, -1, Failed),
        wp_json_get(AJ, pass, @(false), PassJ),
        is_list(Checks), length(Checks, NChecks),
        Count =:= NChecks, NChecks > 0,
        findall(1, ( member(C, Checks),
                     wp_json_get(C, pass, @(false), @(true)) ), OkL),
        length(OkL, NOk),
        Passed =:= NOk, Failed =:= NChecks - NOk,
        ( Failed =:= 0 -> PassJ == @(true) ; PassJ == @(false) ),
        wrv_acceptance_rows_ok(Checks, ConfJ)
    ->  B = true, D = 'acceptance matrix, logs and return codes agree'
    ;   B = false, D = 'acceptance matrix missing, failed, or tampered'
    ),
    wrv_add(C0, 'acceptance_checks', B, D, C1).

wrv_acceptance_rows_ok([], _).
wrv_acceptance_rows_ok([C|Cs], ConfJ) :-
    wp_json_get(C, expect_exit, -1, Expect),
    wp_json_get(C, exit, -1, Exit),
    wp_json_get(C, pass, @(false), PassJ),
    ( Exit =:= Expect -> PassJ == @(true) ; PassJ == @(false) ),
    wp_json_get(C, log, '', Log0),
    wrv_atom_or_empty(Log0, Log),
    wrv_acceptance_log_ok(ConfJ, Log, Exit),
    wrv_acceptance_rows_ok(Cs, ConfJ).

wrv_acceptance_log_ok(@(true), Log, Exit) :-
    atom(Log), Log \== '', exists_file(Log),
    wrv_log_rc(Log, Rc), exists_file(Rc),
    wrv_read_int(Rc, RcExit), RcExit =:= Exit.
wrv_acceptance_log_ok(@(false), Log, _Exit) :-
    atom(Log), Log \== '', exists_file(Log).

wrv_log_rc(Log, Rc) :-
    atom(Log),
    atom_concat(Prefix, '.log', Log),
    atom_concat(Prefix, '.rc', Rc).

wrv_check_discovery(Dir, TaskJ, C0, C1) :-
    wrv_run_file(Dir, 'discovery.json', DF),
    wp_json_get(TaskJ, discovery, json([]), TDisc),
    (   wrv_read_json(DF, DiscJ), DiscJ == TDisc, DiscJ = json(_),
        wp_json_get(DiscJ, tracked_count, -1, Tracked),
        integer(Tracked), Tracked >= 0,
        wrv_discovery_lists_ok(DiscJ)
    ->  B = true, D = 'discovery artifact agrees with closure'
    ;   B = false, D = 'discovery artifact missing/invalid or disagrees with closure'
    ),
    wrv_add(C0, 'discovery_artifact', B, D, C1).

wrv_discovery_lists_ok(DiscJ) :-
    forall(member(Key, [symbols, target_files, related_files, test_files, manifests]),
           ( wp_json_get(DiscJ, Key, missing, V), is_list(V), V \== missing )).

wrv_check_selection(Dir, TaskJ, C0, C1) :-
    wrv_run_file(Dir, 'selection.json', SF),
    wp_json_get(TaskJ, selection, @(null), TSe),
    (   wrv_read_json(SF, SelJ), SelJ == TSe,
        (   SelJ == @(null)
        ->  true
        ;   SelJ = json(_),
            wp_json_get(SelJ, matched, @(false), @(true)),
            wp_json_get(SelJ, query, '', Query), atom(Query), Query \== '',
            wp_json_get(SelJ, file, '', File), atom(File), File \== '',
            exists_file(File)
        )
    ->  B = true, D = 'selection artifact agrees with closure'
    ;   B = false, D = 'selection artifact missing, unmatched, or disagrees'
    ),
    wrv_add(C0, 'selection_artifact', B, D, C1).

wrv_check_charter(Dir, TaskJ, C0, C1) :-
    wrv_run_file(Dir, 'charter.json', CF),
    (   wrv_read_json(CF, CJ), CJ = json(_),
        wp_json_get(CJ, kind, '', 'repo-task'),
        wp_json_get(CJ, task_id, '', CId),
        wp_json_get(TaskJ, task_id, '', TId), CId == TId,
        wp_json_get(CJ, repository, '', CRepo),
        wp_json_get(TaskJ, repository, '', TRepo), CRepo == TRepo,
        wp_json_get(CJ, revision_before, '', CRev),
        wp_json_get(TaskJ, revision_before, '', TRev), CRev == TRev
    ->  B = true, D = 'charter artifact agrees with closure'
    ;   B = false, D = 'charter artifact missing or disagrees with closure'
    ),
    wrv_add(C0, 'charter_artifact', B, D, C1).

wrv_check_repo_revision(Dir, TaskJ, C0, C1) :-
    wrv_run_file(Dir, 'report.json', RF),
    (   wrv_read_json(RF, RJ), RJ = json(_),
        wp_json_get(TaskJ, repository, '', Repo0),
        wrv_atom_or_empty(Repo0, Repo),
        atom(Repo), Repo \== '', exists_directory(Repo),
        wrv_git_repo_ok(Repo),
        wp_json_get(TaskJ, revision_before, '', RevB0),
        wp_json_get(TaskJ, revision_after, '', RevA0),
        wrv_atom_or_empty(RevB0, RevB),
        wrv_atom_or_empty(RevA0, RevA),
        atom(RevA), RevA \== '',
        wrv_git_commit_object(Repo, RevA),
        wp_json_get(RJ, git, json([]), RGit),
        wp_json_get(RGit, head_before, '', RHBefore0),
        wp_json_get(RGit, head_after, '', RHAfter0),
        wrv_atom_or_empty(RHBefore0, RHBefore),
        wrv_atom_or_empty(RHAfter0, RHAfter),
        RHBefore == RevB, RHAfter == RevA
    ->  B = true, D = 'repository revisions agree with bundle git evidence'
    ;   B = false, D = 'repository revisions missing, invalid, or disagree with bundle'
    ),
    wrv_add(C0, 'repo_revision', B, D, C1).

wrv_git_repo_ok(Repo) :-
    wrv_git_shell(Repo, 'rev-parse --git-dir', Exit, _),
    Exit =:= 0.

wrv_check_repo_patch(Dir, TaskJ, C0, C1) :-
    wrv_run_file(Dir, 'patch.json', PF),
    wrv_run_file(Dir, 'changes.patch', CF),
    wp_json_get(TaskJ, patch, json([]), TP),
    (   wrv_read_json(PF, PJ), PJ == TP, PJ = json(_),
        exists_file(CF),
        catch(read_file_to_codes(CF, PC), _, fail),
        length(PC, NB),
        wp_json_get(PJ, bytes, -1, Bytes), Bytes =:= NB
    ->  B = true, D = 'task closure patch agrees with patch artifact'
    ;   B = false, D = 'task closure patch missing or disagrees with artifact'
    ),
    wrv_add(C0, 'patch_closure', B, D, C1).

wrv_check_repo_regressions(Dir, TaskJ, C0, C1) :-
    wrv_run_file(Dir, 'regressions.json', RF),
    wp_json_get(TaskJ, regressions, json([]), TR),
    (   wrv_read_json(RF, RJ), RJ == TR, RJ = json(_),
        wp_json_get(RJ, enabled, @(false), EnJ),
        wp_json_get(RJ, loaded, -1, Loaded),
        wp_json_get(RJ, added, -1, Added),
        wp_json_get(RJ, recorded, -1, Recorded),
        integer(Loaded), integer(Added), integer(Recorded),
        Loaded >= 0, Added >= 0, Recorded >= 0,
        wp_json_get(RJ, checks, [], Checks), is_list(Checks),
        length(Checks, Added),
        forall(member(C, Checks),
               ( wp_json_get(C, command, '', Cmd), atom(Cmd), Cmd \== '',
                 wp_json_get(C, expect_exit, -1, Ex), integer(Ex),
                 wp_json_get(C, exit, -1, Ac), integer(Ac),
                 wp_json_get(C, pass, @(false), PJ),
                 ( PJ == @(true) ; PJ == @(false) )
               )),
        wp_json_get(RJ, recorded_commands, [], RCmds), is_list(RCmds),
        length(RCmds, Recorded),
        (   EnJ == @(false)
        ->  Loaded =:= 0, Added =:= 0, Checks == []
        ;   EnJ == @(true)
        ),
        (   wp_json_get(TaskJ, pass, @(false), @(true))
        ->  forall(member(C, Checks),
                   wp_json_get(C, pass, @(false), @(true)))
        ;   true
        )
    ->  B = true, D = 'regression corpus artifact agrees with closure'
    ;   B = false, D = 'regression corpus artifact missing, invalid, or disagrees'
    ),
    wrv_add(C0, 'regressions_artifact', B, D, C1).

wrv_check_repo_repairs(Dir, TaskJ, C0, C1) :-
    wrv_run_file(Dir, 'repairs.json', RF),
    wp_json_get(TaskJ, repairs, json([]), TR),
    (   wrv_read_json(RF, RJ), RJ == TR, RJ = json(_),
        wp_json_get(RJ, requested, -1, Req),
        wp_json_get(RJ, used, -1, Used),
        integer(Req), integer(Used), Req >= 0, Used >= 0, Used =< Req,
        wp_json_get(RJ, attempts, [], Att),
        is_list(Att), length(Att, NA), NA =:= Used,
        (   Used > 0,
            wp_json_get(TaskJ, pass, @(false), @(true))
        ->  last(Att, Last),
            wp_json_get(Last, accepted, @(false), @(true))
        ;   true
        )
    ->  B = true, D = 'repair log agrees with closure and final acceptance'
    ;   B = false, D = 'repair log missing, inconsistent, or accepted repair not final'
    ),
    wrv_add(C0, 'repairs_artifact', B, D, C1).

wrv_check_repo_review_gate(Dir, TaskJ, C0, C1) :-
    wp_json_get(TaskJ, review, none, ReviewField),
    (   ReviewField == none
    ->  B = true, D = 'review gate not requested'
    ;   (   ReviewField = json(_),
            wp_json_get(ReviewField, gate, @(false), @(true)),
            wp_json_get(ReviewField, accepted, @(false), AccJ),
            wp_json_get(ReviewField, verdict, '', V),
            wrv_run_file(Dir, 'review.json', RF),
            wrv_read_json(RF, RJ), RJ = json(_),
            wp_json_get(RJ, verdict, '', RV),
            wp_json_get(RJ, pass, @(false), RPass),
            RV == V, RPass == AccJ,
            (   wp_json_get(TaskJ, pass, @(false), @(true))
            ->  AccJ == @(true), V == accepted
            ;   true
            )
        ->  B = true,
            D = 'review gate summary agrees with final review artifact'
        ;   B = false,
            D = 'review gate summary missing or disagrees with review artifact'
        )
    ),
    wrv_add(C0, 'review_gate_artifact', B, D, C1).

wrv_check_repo_dry_run(_Dir, TaskJ, C0, C1) :-
    wp_json_get(TaskJ, dry_run, @(false), DryJ),
    (   DryJ == @(true)
    ->  (   wp_json_get(TaskJ, target_unchanged, @(false), @(true)),
            wp_json_get(TaskJ, git_committed, @(false), @(false)),
            wp_json_get(TaskJ, revision_before, '', RevB0),
            wp_json_get(TaskJ, revision_after, '', RevA0),
            wrv_atom_or_empty(RevB0, RevB),
            wrv_atom_or_empty(RevA0, RevA),
            atom(RevA), RevA \== '', RevA == RevB,
            wp_json_get(TaskJ, work_repo, '', WR0),
            wrv_atom_or_empty(WR0, WR),
            atom(WR), WR \== '', exists_directory(WR),
            wp_json_get(TaskJ, target_workspace, '', TW0),
            wrv_atom_or_empty(TW0, TW),
            atom(TW), TW \== '',
            wp_json_get(TaskJ, patch_apply_dir, '', AD0),
            wrv_atom_or_empty(AD0, AD), atom(AD),
            wp_json_get(TaskJ, repository, '', Repo0),
            wrv_atom_or_empty(Repo0, Repo),
            atom(Repo), Repo \== '', exists_directory(Repo),
            wrv_git_ancestor_or_same(Repo, RevA),
            wrv_git_head(WR, WorkHead), WorkHead == RevA
        ->  B = true, D = 'dry-run left target repository at its revision'
        ;   B = false,
            D = 'dry-run closure disagrees with target or work repository evidence'
        )
    ;   B = true, D = 'not a dry run'
    ),
    wrv_add(C0, 'dry_run_evidence', B, D, C1).

wrv_git_ancestor_or_same(Repo, Rev) :-
    wrv_git_head(Repo, Head),
    (   Head == Rev
    ->  true
    ;   wrv_git_commit_object(Repo, Rev),
        codegen_shell_quote(Rev, QRev),
        format(atom(Sub), 'merge-base --is-ancestor ~w HEAD', [QRev]),
        wrv_git_shell(Repo, Sub, Exit, _),
        Exit =:= 0
    ).

wrv_git_head(Repo, Head) :-
    wrv_git_shell(Repo, 'rev-parse HEAD', Exit, Codes),
    Exit =:= 0,
    atom_codes(Text0, Codes),
    catch(wrv_trim(Text0, Head), _, fail),
    atom(Head), Head \== ''.

wrv_check_repo_bundle(Dir, C0, C1) :-
    wrv_run_file(Dir, 'report.json', RF),
    (   wrv_read_json(RF, RJ), RJ = json(_)
    ->  wrv_bundle_checks(Dir, RJ, [], BundleChecks),
        reverse(BundleChecks, BundleChecksOrd),
        wrv_prefix_append(BundleChecksOrd, 'bundle:', C0, C1)
    ;   wrv_add(C0, 'bundle_report', false,
               'bundle report.json missing or unreadable', C1)
    ).

%% ---- output helpers -----------------------------------------------------

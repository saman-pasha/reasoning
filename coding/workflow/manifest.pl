%% coding/workflow/manifest.pl -- SHA-256 artifact manifest create/list/verify.
%%
%% workflow_manifest_run(+Options, -Report)
%%
%% Options:
%%   dir(Dir) / run(Dir)   artifact directory to inspect
%%   manifest(File)        manifest JSON path (default <Dir>/manifest.json)
%%   action(Action)        create | verify (default) | list | diff
%%   base(File)            base manifest for diff (file or directory)
%%   out(Dir)              optional summary.json output directory
%%   ignore(Files)         relative paths ignored by scan/verify/diff, with all
%%                         that is below them (default [])
%%
%% create writes manifest.json ({file_count,total_bytes,files:[{path,bytes,
%% sha256}]}) excluding the manifest file itself, the summary.json of a call
%% whose out is in the directory, and git's index (.git/index): a git status in
%% the clone of a dry run writes it again. bytes and
%% sha256 are of the file's bytes. A symbolic link is a row of its own and is
%% never followed: bytes 0 and the SHA-256 of `symlink:' and its text; a pipe
%% or a socket has bytes 0 too. verify compares the current
%% directory contents against the manifest, reporting verified/missing/
%% changed/extra counts and path lists. list computes the current file rows
%% without writing a manifest. diff compares current files against a base
%% manifest (added/removed/changed/unchanged counts, path lists, identical)
%% and still passes when differences are found.

:- use_module('coding/workflow/prompt_workflow.pl').
:- use_module(library(json)).
:- use_module(library(os)).
:- use_module(library(process)).

workflow_manifest_run(Options, Report) :-
    get_time(T0),
    wp_opt(Options, out, '', Out),
    (   catch(mf_do(Options, Out, T0, Report), E,
              ( mf_error_text(E, Msg),
                mf_fail_report(Out, T0, Msg, Report) ))
    ->  true
    ;   mf_fail_report(Out, T0, 'manifest failed', Report)
    ).

mf_error_text(mf_error(Msg), Msg) :- !.
mf_error_text(E, Msg) :- format(atom(Msg), 'manifest failed: ~w', [E]).

mf_do(Options, Out, T0, Report) :-
    wp_opt(Options, dir, '', D0), mf_atom(D0, Dir0),
    wp_opt(Options, run, '', D1), mf_atom(D1, Run0),
    ( Dir0 \== '' -> DirRaw = Dir0 ; DirRaw = Run0 ),
    ( DirRaw \== '' -> true
    ; throw(mf_error('manifest requires dir or run'))
    ),
    mf_abs(DirRaw, Root),
    ( exists_directory(Root) -> true
    ; throw(mf_error('manifest directory does not exist'))
    ),
    wp_opt(Options, manifest, '', M0), mf_atom(M0, MOpt),
    (   MOpt \== ''
    ->  mf_abs(MOpt, Man)
    ;   mf_join(Root, 'manifest.json', Man)
    ),
    wp_opt(Options, ignore, [], IgnRaw),
    mf_ignore_list(IgnRaw, Ignore),
    wp_opt(Options, base, '', Base0), mf_atom(Base0, BaseA),
    wp_opt(Options, base_manifest, '', BaseB0), mf_atom(BaseB0, BaseB),
    ( BaseA \== '' -> BaseRaw = BaseA ; BaseRaw = BaseB ),
    wp_opt(Options, action, verify, A0), mf_atom(A0, A1),
    downcase_atom(A1, Action),
    ( memberchk(Action, [create, verify, list, diff]) -> true
    ; throw(mf_error('action must be create, verify, list or diff'))
    ),
    (   Action == create
    ->  mf_scan(Root, Man, Rows0, _N0, _T0),
        mf_filter_rows(Rows0, Ignore, Rows, N, Total),
        get_time(Now),
        wp_tool_version(Version),
        ManifestJson = json([tool-bugyguard, kind-manifest,
                             version-Version, root-Root, created-Now,
                             algorithm-sha256, file_count-N,
                             total_bytes-Total, files-Rows]),
        mf_may_write(Man),
        wp_ensure_parent_dir(Man),
        json_codes(ManifestJson, MCodes),
        append(MCodes, [10], MCs),
        (   write_file_from_codes(Man, MCs) -> true
        ;   format(atom(NoMan), 'the manifest cannot be written: ~w', [Man]),
            throw(mf_error(NoMan))
        ),
        Pass = true, Verified = 0, Missing = 0, Changed = 0, Extra = 0,
        MissingRows = [], ChangedRows = [], ExtraRows = [],
        FilesOut = [], Error = '',
        FileCount = N, TotalBytes = Total,
        ManExists = @(true),
        BaseOut = '', BaseExistsJ = @(false), BaseFC = 0, BaseTB = 0,
        Added = 0, Removed = 0, Unchanged = 0, IdenticalJ = @(false),
        AddedRows = [], RemovedRows = []
    ;   Action == list
    ->  mf_scan(Root, Man, Rows0, _N0, _T0),
        mf_filter_rows(Rows0, Ignore, Rows, N, Total),
        ( exists_file(Man) -> ManExists = @(true) ; ManExists = @(false) ),
        Pass = true, Verified = 0, Missing = 0, Changed = 0, Extra = 0,
        MissingRows = [], ChangedRows = [], ExtraRows = [],
        FilesOut = Rows, Error = '',
        FileCount = N, TotalBytes = Total,
        BaseOut = '', BaseExistsJ = @(false), BaseFC = 0, BaseTB = 0,
        Added = 0, Removed = 0, Unchanged = 0, IdenticalJ = @(false),
        AddedRows = [], RemovedRows = []
    ;   Action == diff
    ->  (   BaseRaw == ''
        ->  throw(mf_error('diff requires base manifest'))
        ;   true
        ),
        mf_base_manifest(BaseRaw, BaseOut),
        (   exists_file(BaseOut)
        ->  BaseExistsJ = @(true),
            (   catch(( read_file_to_codes(BaseOut, BaseCodes),
                        atom_codes(BaseAtom, BaseCodes),
                        json_parse(BaseAtom, BMJ), BMJ = json(_) ), _, fail)
            ->  mf_diff_compare(Root, Man, Ignore, BMJ, Pass, ManExists,
                                FileCount, TotalBytes, Verified, Missing,
                                Changed, Extra, MissingRows, ChangedRows,
                                ExtraRows, BaseFC, BaseTB, Error)
            ;   Pass = false, BaseFC = 0, BaseTB = 0,
                Verified = 0, Missing = 0, Changed = 0, Extra = 0,
                MissingRows = [], ChangedRows = [], ExtraRows = [],
                FileCount = 0, TotalBytes = 0,
                ( exists_file(Man) -> ManExists = @(true) ; ManExists = @(false) ),
                Error = 'base manifest is not readable JSON'
            )
        ;   BaseExistsJ = @(false),
            Pass = false, BaseFC = 0, BaseTB = 0,
            Verified = 0, Missing = 0, Changed = 0, Extra = 0,
            MissingRows = [], ChangedRows = [], ExtraRows = [],
            FileCount = 0, TotalBytes = 0,
            ( exists_file(Man) -> ManExists = @(true) ; ManExists = @(false) ),
            Error = 'base manifest does not exist'
        ),
        FilesOut = [],
        Added = Extra, Removed = Missing, Unchanged = Verified,
        AddedRows = ExtraRows, RemovedRows = MissingRows,
        (   Pass == true, Missing =:= 0, Changed =:= 0, Extra =:= 0
        ->  IdenticalJ = @(true)
        ;   IdenticalJ = @(false)
        )
    ;   mf_verify(Root, Man, Ignore, Pass, ManExists, FileCount, TotalBytes,
                Verified, Missing, Changed, Extra, MissingRows,
                ChangedRows, ExtraRows, Error),
        FilesOut = [],
        BaseOut = '', BaseExistsJ = @(false), BaseFC = 0, BaseTB = 0,
        Added = 0, Removed = 0, Unchanged = 0, IdenticalJ = @(false),
        AddedRows = [], RemovedRows = []
    ),
    get_time(T1),
    Total0 is T1 - T0,
    WallSec is round(Total0 * 1000) / 1000,
    wp_bool_json(Pass, PassJ),
    (   Pass == true -> OkJ = @(true) ; OkJ = @(false) ),
    SummaryJson = json([tool-bugyguard, kind-manifest, pass-PassJ,
                        ok-OkJ, action-Action, root-Root,
                        manifest-Man, manifest_exists-ManExists,
                        ignored-Ignore,
                        base-BaseOut, base_exists-BaseExistsJ,
                        base_file_count-BaseFC,
                        base_total_bytes-BaseTB,
                        added-Added, removed-Removed,
                        unchanged-Unchanged, identical-IdenticalJ,
                        added_files-AddedRows,
                        removed_files-RemovedRows,
                        file_count-FileCount, total_bytes-TotalBytes,
                        verified-Verified, missing-Missing,
                        changed-Changed, extra-Extra,
                        missing_files-MissingRows,
                        changed_files-ChangedRows,
                        extra_files-ExtraRows,
                        files-FilesOut, error-Error,
                        total_seconds-WallSec,
                        artifacts-json([summary-'summary.json'])]),
    wp_write_summary(Out, 'summary.json', SummaryJson),
    Zero = json([calls-0, prompt_tokens-0, completion_tokens-0, seconds-0]),
    Report = wp_report(Pass, SummaryJson, Zero, manifest, WallSec, Out).

%% ---- workflow auto-manifest glue --------------------------------------
%%
%% workflow_manifest_attach(+Spec, +Options, +Out, +Report0, -Report)
%% If Spec "manifest" or Options manifest(true) is set, creates manifest.json
%% in Out over the completed artifacts and adds a manifest summary
%% ({created,file,file_count}, and error where it could not be made) to the
%% report quality (in memory/API reply). A value of the switch that is none
%% is refused where the spec is read, before the run.

workflow_manifest_requested(Spec, Options, Enabled) :-
    (   Spec = json(_), wp_json_get(Spec, manifest, false, SV)
    ->  wp_switch_norm(SV, S)
    ;   S = false
    ),
    wp_opt(Options, manifest, none, OV),
    (   OV == none -> Enabled = S
    ;   wp_switch_norm(OV, Enabled)
    ).

workflow_manifest_attach(Spec, Options, Out, R0, R) :-
    (   Out \== '', workflow_manifest_requested(Spec, Options, true)
    ->  (   catch(workflow_manifest_seal(Out, MR), _, fail)
        ->  MR = wp_report(MPass, MQ, _, _, _, _)
        ;   %% the run has ended: its report goes to the caller all the same
            MPass = false, MQ = json([error-'its closure cannot be written again']),
            format(user_error, "warning: the run is not sealed: its closure in ~w cannot be written again~n", [Out])
        ),
        ( MPass == true -> CreatedJ = @(true) ; CreatedJ = @(false) ),
        wp_json_get(MQ, manifest, '', ManFile),
        wp_json_get(MQ, file_count, 0, FileCount),
        wp_json_get(MQ, error, '', Error),
        ( Error == '' -> Why = [] ; Why = [error-Error] ),
        R0 = wp_report(Pass, Q0, Usage, Src, Sec, _),
        wp_json_replace(Q0, manifest,
                        json([created-CreatedJ, file-ManFile,
                              file_count-FileCount|Why]), Q1),
        R = wp_report(Pass, Q1, Usage, Src, Sec, Out)
    ;   R = R0
    ).

%% workflow_manifest_seal(+Dir, -Report): create Dir/manifest.json over a
%% finished run. The run's closure says from then on that it is sealed, so
%% that a manifest.json that is gone is missed (workflow_manifest_gone/1). A
%% run made again in the directory has neither: it writes its closure anew,
%% and wp_forget_manifest/1 takes the old manifest away. Why a run could not
%% be sealed is a warning: it ends as it would.
workflow_manifest_seal(Dir, Report) :-
    mf_mark_sealed(Dir, @(true)),
    workflow_manifest_run([dir(Dir), action(create)], Report),
    Report = wp_report(Pass, Q, _, _, _, _),
    (   Pass == true
    ->  true
    ;   mf_mark_sealed(Dir, @(false)),
        wp_json_get(Q, error, '', Error),
        format(user_error, "warning: the run is not sealed: ~w~n", [Error])
    ).

%% workflow_manifest_verify(+Dir, +Man, +Ignore, -Report): action(verify) of a sealed run.
%% What this tool writes there later, or writes again, is no fault: the reviews of its tasks
%% and of its runs, with the manifest that a review makes anew, and the report of a campaign's
%% suite. All are made from the files that the manifest holds.
workflow_manifest_verify(Dir, Man, Ignore, Report) :-
    Options = [dir(Dir), manifest(Man), action(verify)],
    workflow_manifest_run([ignore(Ignore)|Options], Report0),
    Report0 = wp_report(_, Q, _, _, _, _), wp_json_get(Q, extra_files, [], Extra), wp_json_get(Q, changed_files, [], Changed),
    findall(F, ( ( member(F, Extra) ; member(F, Changed) ), mf_written_later(Dir, F) ), Later),
    (   Later == [] -> Report = Report0
    ;   append(Ignore, Later, Ignore1), workflow_manifest_run([ignore(Ignore1)|Options], Report)
    ).

mf_written_later(Dir, Path) :-
    file_base_name(Path, Name), Name \== Path, memberchk(Name, ['review.json', 'semantic_review.json', 'manifest.json']),
    mf_join(Dir, Path, File), wp_read_json_file(File, J), wp_json_get(J, tool, none, bugyguard).
mf_written_later(Dir, Path) :-
    memberchk(Path, ['report.json', 'report.md', 'summary.json']),
    mf_join(Dir, 'campaign.json', Campaign), exists_file(Campaign).

workflow_manifest_gone(Dir) :-
    mf_join(Dir, 'manifest.json', Man),
    ( \+ exists_file(Man) -> true ; wp_other_manifest(Man) ),
    once(mf_closure(Dir, _, J)), wp_json_get(J, sealed, @(false), @(true)).

%% The mark goes into every copy of the closure: an apply's report.json is
%% one of its apply.json. Where a new copy cannot be written the old one stays.
mf_mark_sealed(Dir, V) :-
    (   once(mf_closure(Dir, _, J)), wp_json_get(J, sealed, @(false), V0), V0 \== V
    ->  findall(F, ( mf_closure(Dir, F, J1), J1 == J ), Files),
        J = json(Ps0),
        findall(K-X, ( member(K-X, Ps0), K \== sealed ), Ps),
        append(Ps, [sealed-V], Qs),
        forall(member(F, Files),
               ( file_base_name(F, N), wp_renew_json_file(Dir, N, json(Qs)) ))
    ;   true
    ).

%% The files that say what the run is, in the order the review asks for them.
mf_closure(Dir, File, J) :-
    member(Name, ['apply.json', 'task.json', 'campaign.json', 'report.json']),
    mf_join(Dir, Name, File), exists_file(File),
    catch(( read_file_to_codes(File, Codes), atom_codes(A, Codes),
            json_parse(A, J) ), _, fail),
    J = json(_).

mf_fail_report(Out, T0, Msg, Report) :-
    get_time(T1),
    Total0 is T1 - T0,
    WallSec is round(Total0 * 1000) / 1000,
    Zero = json([calls-0, prompt_tokens-0, completion_tokens-0, seconds-0]),
    SummaryJson = json([tool-bugyguard, kind-manifest,
                        pass- @(false), ok- @(false), action-'',
                        root-'', manifest-'', manifest_exists- @(false),
                        ignored-[],
                        base-'', base_exists- @(false),
                        base_file_count-0, base_total_bytes-0,
                        added-0, removed-0, unchanged-0,
                        identical- @(false),
                        added_files-[], removed_files-[],
                        file_count-0, total_bytes-0, verified-0,
                        missing-0, changed-0, extra-0,
                        missing_files-[], changed_files-[], extra_files-[],
                        files-[], error-Msg, total_seconds-WallSec,
                        artifacts-json([summary-'summary.json'])]),
    wp_write_summary(Out, 'summary.json', SummaryJson),
    Report = wp_report(false, SummaryJson, Zero, manifest, WallSec, Out).

mf_verify(Root, Man, Ignore, Pass, ManExists, FileCount, TotalBytes,
          Verified, Missing, Changed, Extra, MissingRows, ChangedRows,
          ExtraRows, Error) :-
    (   exists_file(Man)
    ->  ManExists = @(true),
        (   catch(( read_file_to_codes(Man, Codes), atom_codes(A, Codes),
                    json_parse(A, MJ), MJ = json(_) ), _, fail)
        ->  mf_check_manifest(Root, Man, Ignore, MJ, Pass, FileCount,
                              TotalBytes, Verified, Missing, Changed, Extra,
                              MissingRows, ChangedRows, ExtraRows, Error)
        ;   Pass = false, FileCount = 0, TotalBytes = 0,
            Verified = 0, Missing = 0, Changed = 0, Extra = 0,
            MissingRows = [], ChangedRows = [], ExtraRows = [],
            Error = 'manifest is not readable JSON'
        )
    ;   ManExists = @(false),
        Pass = false, FileCount = 0, TotalBytes = 0,
        Verified = 0, Missing = 0, Changed = 0, Extra = 0,
        MissingRows = [], ChangedRows = [], ExtraRows = [],
        Error = 'manifest does not exist'
    ).

mf_check_manifest(Root, Man, Ignore, MJ, Pass, FileCount, TotalBytes,
                  Verified, Missing, Changed, Extra,
                  MissingRows, ChangedRows, ExtraRows, Error) :-
    wp_json_get(MJ, files, [], MRows0),
    wp_json_get(MJ, file_count, -1, MCount),
    wp_json_get(MJ, total_bytes, -1, MTotal),
    ( mf_rows(MRows0), integer(MCount), integer(MTotal) -> true
    ; throw(mf_error('manifest file list or counts are malformed'))
    ),
    ( wp_json_get(MJ, algorithm, sha256, Alg0), Alg0 == sha256 -> true
    ; throw(mf_error('manifest algorithm is not sha256')) ),
    mf_filter_rows(MRows0, Ignore, MRows, _MFN, _MFT),
    mf_scan(Root, Man, ActualRows0, _AN, _AT),
    mf_filter_rows(ActualRows0, Ignore, ActualRows, _AFN, _AFT),
    mf_compare_rows(MRows, ActualRows, Verified, Missing, Changed, Extra,
                    MissingRows, ChangedRows, ExtraRows),
    FileCount = MCount,
    TotalBytes = MTotal,
    length(MRows0, DeclN),
    findall(B, (member(MR, MRows0), wp_json_get(MR, bytes, 0, B)), DeclBs),
    sum_list(DeclBs, DeclBytes),
    ( MCount =:= DeclN, MTotal =:= DeclBytes
    -> CountsOk = true
    ; CountsOk = false
    ),
    (   Missing =:= 0, Changed =:= 0, Extra =:= 0, CountsOk == true
    ->  Pass = true, Error = ''
    ;   Pass = false,
        ( CountsOk == false ->
            format(atom(Error),
                   'manifest verification failed: counts disagree (declared ~w/~w, rows ~w/~w)',
                   [MCount, MTotal, DeclN, DeclBytes])
        ; format(atom(Error),
               'manifest verification failed: ~w missing, ~w changed, ~w extra',
               [Missing, Changed, Extra])
        )
    ).

mf_compare_rows(MRows, ActualRows, Verified, Missing, Changed, Extra,
                MissingRows, ChangedRows, ExtraRows) :-
    mf_by_path(MRows, Manifest),
    mf_by_path(ActualRows, Actual),
    findall(S-P, ( member(MR, MRows), mf_map_ok(MR, Actual, P, S) ), Ps),
    findall(P, member(verified-P, Ps), VerifiedRows),
    findall(P, member(missing-P, Ps), MissingRows),
    findall(P, member(changed-P, Ps), ChangedRows),
    findall(P, ( member(AR, ActualRows), wp_json_get(AR, path, '', P), atom(P),
                 \+ get_assoc(P, Manifest, _) ), ExtraRows),
    length(VerifiedRows, Verified), length(MissingRows, Missing),
    length(ChangedRows, Changed), length(ExtraRows, Extra).

%% The rows by their paths: a run has as many as its repository has files.
mf_by_path(Rows, Table) :-
    findall(P-R, ( member(R, Rows), wp_json_get(R, path, '', P) ), Pairs0),
    sort(1, @<, Pairs0, Pairs),
    list_to_assoc(Pairs, Table).

mf_diff_compare(Root, Man, Ignore, MJ, Pass, ManExists, FileCount, TotalBytes,
                Verified, Missing, Changed, Extra, MissingRows, ChangedRows,
                ExtraRows, BaseFC, BaseTB, Error) :-
    wp_json_get(MJ, files, [], MRows0),
    wp_json_get(MJ, file_count, -1, BaseFC),
    wp_json_get(MJ, total_bytes, -1, BaseTB),
    ( mf_rows(MRows0), integer(BaseFC), integer(BaseTB) -> true
    ; throw(mf_error('base manifest file list or counts are malformed'))
    ),
    mf_filter_rows(MRows0, Ignore, MRows, _MFN, _MFT),
    mf_scan(Root, Man, ActualRows0, _AN, _AT),
    mf_filter_rows(ActualRows0, Ignore, ActualRows, FileCount, TotalBytes),
    mf_compare_rows(MRows, ActualRows, Verified, Missing, Changed, Extra,
                    MissingRows, ChangedRows, ExtraRows),
    ( exists_file(Man) -> ManExists = @(true) ; ManExists = @(false) ),
    Pass = true,
    Error = ''.

%% A row that names no file cannot be compared, and passed by it would be a
%% file that nobody misses.
mf_rows(Rows) :-
    is_list(Rows),
    forall(member(R, Rows),
           ( R = json(_), wp_json_get(R, path, '', P), atom(P), P \== '' )).

%% The file of a create may be there: empty, or an earlier manifest. Another
%% program's manifest.json is not written over.
mf_may_write(Man) :-
    (   wp_other_manifest(Man)
    ->  format(atom(M), 'not written over, for it is no manifest of this tool: ~w', [Man]),
        throw(mf_error(M))
    ;   true
    ).

mf_base_manifest(Raw, BaseMan) :-
    mf_abs(Raw, Abs),
    (   exists_directory(Abs)
    ->  mf_join(Abs, 'manifest.json', BaseMan)
    ;   BaseMan = Abs
    ).

mf_map_ok(MR, Actual, Path, Status) :-
    wp_json_get(MR, path, '', Path), atom(Path),
    wp_json_get(MR, bytes, -1, MB),
    wp_json_get(MR, sha256, '', MH0), mf_atom(MH0, MH),
    (   get_assoc(Path, Actual, AR)
    ->  wp_json_get(AR, bytes, -1, AB),
        wp_json_get(AR, sha256, '', AH0), mf_atom(AH0, AH),
        (   MB =:= AB, MH == AH
        ->  Status = verified
        ;   Status = changed
        )
    ;   Status = missing
    ).

%% The paths as the rows have them: `work/' and `./work' are work.
mf_ignore_list(Raw, Ignore) :-
    (   is_list(Raw)
    ->  findall(A,
                ( member(X, Raw),
                  mf_atom(X, A0), A0 \== '',
                  (   atom_concat('/', A0, A1), \+ sub_atom(A0, 0, 1, _, '/'),
                      wp_dir_name(A1, A2), atom_concat('/', A, A2), A \== ''
                  ->  true
                  ;   A = A0
                  )
                ),
                Ignore)
    ;   Ignore = []
    ).

mf_filter_rows(Rows, Ignore, Out, N, Total) :-
    findall(Row,
            ( member(Row, Rows),
              wp_json_get(Row, path, '', P),
              \+ mf_left_out(P, Ignore)
            ),
            Out),
    length(Out, N),
    findall(B,
            ( member(R, Out),
              wp_json_get(R, bytes, 0, B)
            ),
            Bs),
    mf_sum(Bs, 0, Total).

%% A path of Ignore, one below it, or git's index.
mf_left_out(P, Ignore) :-
    atom(P),
    (   mf_git_index(P)
    ;   member(I, Ignore),
        (   P == I
        ;   atom_concat(I, '/', Dir), sub_atom(P, 0, _, _, Dir)
        )
    ),
    !.

%% A git status writes the index of a clone again when a file has a new time.
%% The other files below .git are the run's: its hooks, its config, its heads.
mf_git_index(P) :-
    ( P == '.git/index' -> true ; sub_atom(P, _, _, 0, '/.git/index') ).

mf_scan(Root, ManAbs, Rows, N, Total) :-
    mf_walk(Root, '', ManAbs, Files0),
    sort(Files0, Files),
    findall(json([path-Rel, bytes-Bytes, sha256-Hash]),
            ( member(Rel, Files),
              mf_join(Root, Rel, Full),
              (   mf_hash_file(Full, Hash0, Bytes0)
              ->  Hash = Hash0, Bytes = Bytes0
              ;   format(atom(Msg), 'could not hash artifact file ~w', [Rel]),
                  throw(mf_error(Msg))
              )
            ),
            Rows),
    length(Rows, N),
    findall(B, ( member(R, Rows),
                 wp_json_get(R, bytes, 0, B) ), Bs),
    mf_sum(Bs, 0, Total).

mf_walk(Root, RelDir, ManAbs, Files) :-
    mf_join(Root, RelDir, Dir),
    (   catch(directory_files(Dir, Entries), _, fail)
    ->  true
    ;   format(atom(Msg), 'could not read artifact directory ~w', [Dir]),
        throw(mf_error(Msg))
    ),
    findall(Sub,
            ( member(Entry, Entries),
              \+ memberchk(Entry, ['.', '..']),
              mf_rel_join(RelDir, Entry, Rel),
              \+ mf_git_index(Rel),
              mf_entry_files(Root, Rel, ManAbs, Sub)
            ),
            Subs),
    append(Subs, Files).

%% A link that is followed can lead out of the directory, or round in it
%% without end.
mf_entry_files(Root, Rel, ManAbs, Files) :-
    mf_join(Root, Rel, Full),
    (   ( mf_same_path(Full, ManAbs) ; mf_own_summary(Rel, Full) )
    ->  Files = []
    ;   exists_directory(Full), \+ mf_link(Full, _)
    ->  mf_walk(Root, Rel, ManAbs, Files)
    ;   Files = [Rel]
    ).

%% What a call of this program wrote into the directory is none of its files.
mf_own_summary(Rel, File) :-
    file_base_name(Rel, 'summary.json'), exists_file(File), \+ mf_link(File, _),
    wp_own_manifest(File).

%% mf_link(+File, -Text): read_link/3 takes no link whose target is not there.
mf_link(File, Text) :-
    (   catch(read_link(File, Text0, _), _, fail)
    ->  Text = Text0
    ;   \+ access_file(File, exist),
        codegen_shell_quote(File, Q),
        format(atom(Cmd), 'readlink ~w', [Q]),
        catch(proc_run(Cmd, 5000, Codes, 0), _, fail),
        ( append(Cs, [10], Codes) -> true ; Cs = Codes ),
        atom_codes(Text, Cs)
    ).

mf_same_path(A, B) :-
    atom(A), atom(B),
    (   A == B -> true
    ;   catch(absolute_file_name(A, AA), _, fail),
        catch(absolute_file_name(B, BB), _, fail),
        AA == BB
    ->  true
    ;   file_base_name(A, Name), file_base_name(B, Name),     % through a link to a directory
        catch(same_file(A, B), _, fail)
    ).

mf_hash_file(File, Hash, Bytes) :-
    (   mf_link(File, Link)
    ->  Bytes = 0, atom_concat('symlink:', Link, Text),
        atom_codes(Text, Codes), wp_codes_sha256(Codes, Hash)
    ;   exists_file(File)
    ->  size_file(File, Bytes), wp_file_sha256(File, Hash)
    ;   Bytes = 0,
        atom_codes('no regular file', Codes), wp_codes_sha256(Codes, Hash)
    ).

mf_sum([], Acc, Acc).
mf_sum([V|Vs], Acc, Total) :-
    Acc1 is Acc + V,
    mf_sum(Vs, Acc1, Total).

mf_join('', B, B) :- !.
mf_join(A, '', A) :- !.
mf_join(A, B, C) :-
    atom_concat(A, '/', A1),
    atom_concat(A1, B, C).

mf_rel_join('', Name, Name) :- !.
mf_rel_join(Dir, Name, Rel) :-
    atom_concat(Dir, '/', D1),
    atom_concat(D1, Name, Rel).

mf_abs(X, Abs) :-
    catch(absolute_file_name(X, A), _, fail),
    atom(A),
    Abs = A,
    !.
mf_abs(X, X).

mf_atom(X, A) :-
    (   atom(X) -> A = X
    ;   string(X) -> atom_string(A, X)
    ;   A = ''
    ).


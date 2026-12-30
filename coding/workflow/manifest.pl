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
%%   ignore(Files)         relative paths ignored by scan/verify/diff (default [])
%%
%% create writes manifest.json ({file_count,total_bytes,files:[{path,bytes,
%% sha256}]}) excluding the manifest file itself. verify compares the current
%% directory contents against the manifest, reporting verified/missing/
%% changed/extra counts and path lists. list computes the current file rows
%% without writing a manifest. diff compares current files against a base
%% manifest (added/removed/changed/unchanged counts, path lists, identical)
%% and still passes when differences are found.

:- use_module('coding/workflow/prompt_workflow.pl').
:- use_module(library(json)).
:- use_module(library(os)).
:- use_module(library(sha)).

workflow_manifest_run(Options, Report) :-
    get_time(T0),
    wp_opt(Options, out, '', Out),
    (   catch(mf_do(Options, Out, T0, Report), mf_error(Msg),
              mf_fail_report(Out, T0, Msg, Report))
    ->  true
    ;   mf_fail_report(Out, T0, 'manifest failed', Report)
    ).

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
        wp_ensure_parent_dir(Man),
        json_codes(ManifestJson, MCodes),
        append(MCodes, [10], MCs),
        write_file_from_codes(Man, MCs),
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
    (   Out == ''
    ->  true
    ;   wp_ensure_dir(Out),
        wp_write_json_file(Out, 'summary.json', SummaryJson)
    ),
    Zero = json([calls-0, prompt_tokens-0, completion_tokens-0, seconds-0]),
    Report = wp_report(Pass, SummaryJson, Zero, manifest, WallSec, Out).

%% ---- workflow auto-manifest glue --------------------------------------
%%
%% workflow_manifest_attach(+Spec, +Options, +Out, +Report0, -Report)
%% If Spec "manifest" or Options manifest(true) is set, creates manifest.json
%% in Out over the completed artifacts and adds a manifest summary
%% ({created,file,file_count}) to the report quality (in memory/API reply).

workflow_manifest_requested(Spec, Options, Enabled) :-
    (   Spec = json(_), wp_json_get(Spec, manifest, false, SV)
    ->  wm_bool(SV, S)
    ;   S = false
    ),
    wp_opt(Options, manifest, none, OV),
    (   OV == none -> Enabled = S
    ;   wm_bool(OV, Enabled)
    ).

wm_bool(@(true), true) :- !.
wm_bool(@(false), false) :- !.
wm_bool(true, true) :- !.
wm_bool(false, false) :- !.
wm_bool('true', true) :- !.
wm_bool('false', false) :- !.
wm_bool(_, false).

workflow_manifest_attach(Spec, Options, Out, R0, R) :-
    (   Out \== '', workflow_manifest_requested(Spec, Options, true)
    ->  workflow_manifest_run([dir(Out), action(create)], MR),
        MR = wp_report(MPass, MQ, _, _, _, _),
        ( MPass == true -> CreatedJ = @(true) ; CreatedJ = @(false) ),
        wp_json_get(MQ, manifest, '', ManFile),
        wp_json_get(MQ, file_count, 0, FileCount),
        R0 = wp_report(Pass, Q0, Usage, Src, Sec, _),
        wp_json_replace(Q0, manifest,
                        json([created-CreatedJ, file-ManFile,
                              file_count-FileCount]), Q1),
        R = wp_report(Pass, Q1, Usage, Src, Sec, Out)
    ;   R = R0
    ).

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
    (   Out == ''
    ->  true
    ;   catch(( wp_ensure_dir(Out),
                wp_write_json_file(Out, 'summary.json', SummaryJson) ),
              _, true)
    ),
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
    ( is_list(MRows0), integer(MCount), integer(MTotal) -> true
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
    findall(1,
            ( member(MR, MRows),
              mf_map_ok(MR, ActualRows, missing)
            ),
            MissingL),
    length(MissingL, Missing),
    findall(1,
            ( member(MR, MRows),
              mf_map_ok(MR, ActualRows, changed)
            ),
            ChangedL),
    length(ChangedL, Changed),
    findall(1,
            ( member(AR, ActualRows),
              mf_map_extra(AR, MRows)
            ),
            ExtraL),
    length(ExtraL, Extra),
    findall(1,
            ( member(MR, MRows),
              mf_map_ok(MR, ActualRows, verified)
            ),
            VerifiedL),
    length(VerifiedL, Verified),
    findall(P, ( member(MR, MRows),
                 mf_map_ok(MR, ActualRows, missing),
                 wp_json_get(MR, path, '', P) ), MissingRows),
    findall(P, ( member(MR, MRows),
                 mf_map_ok(MR, ActualRows, changed),
                 wp_json_get(MR, path, '', P) ), ChangedRows),
    findall(P, ( member(AR, ActualRows),
                 mf_map_extra(AR, MRows),
                 wp_json_get(AR, path, '', P) ), ExtraRows).

mf_diff_compare(Root, Man, Ignore, MJ, Pass, ManExists, FileCount, TotalBytes,
                Verified, Missing, Changed, Extra, MissingRows, ChangedRows,
                ExtraRows, BaseFC, BaseTB, Error) :-
    wp_json_get(MJ, files, [], MRows0),
    wp_json_get(MJ, file_count, -1, BaseFC),
    wp_json_get(MJ, total_bytes, -1, BaseTB),
    ( is_list(MRows0), integer(BaseFC), integer(BaseTB) -> true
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

mf_base_manifest(Raw, BaseMan) :-
    mf_abs(Raw, Abs),
    (   exists_directory(Abs)
    ->  mf_join(Abs, 'manifest.json', BaseMan)
    ;   BaseMan = Abs
    ).

mf_map_ok(MR, ActualRows, Status) :-
    wp_json_get(MR, path, '', Path), atom(Path),
    wp_json_get(MR, bytes, -1, MB),
    wp_json_get(MR, sha256, '', MH0), mf_atom(MH0, MH),
    (   member(AR, ActualRows),
        wp_json_get(AR, path, '', Path),
        wp_json_get(AR, bytes, -1, AB),
        wp_json_get(AR, sha256, '', AH0), mf_atom(AH0, AH)
    ->  (   MB =:= AB, MH == AH
        ->  Status = verified
        ;   Status = changed
        )
    ;   Status = missing
    ).

mf_map_extra(AR, MRows) :-
    wp_json_get(AR, path, '', Path), atom(Path),
    \+ ( member(MR, MRows),
         wp_json_get(MR, path, '', Path) ).

mf_ignore_list(Raw, Ignore) :-
    (   is_list(Raw)
    ->  findall(A,
                ( member(X, Raw),
                  mf_atom(X, A),
                  A \== ''
                ),
                Ignore)
    ;   Ignore = []
    ).

mf_filter_rows(Rows, Ignore, Out, N, Total) :-
    (   Ignore == []
    ->  Out = Rows
    ;   findall(Row,
                ( member(Row, Rows),
                  wp_json_get(Row, path, '', P),
                  \+ memberchk(P, Ignore)
                ),
                Out)
    ),
    length(Out, N),
    findall(B,
            ( member(R, Out),
              wp_json_get(R, bytes, 0, B)
            ),
            Bs),
    mf_sum(Bs, 0, Total).

mf_scan(Root, ManAbs, Rows, N, Total) :-
    mf_walk(Root, '', ManAbs, Files0),
    sort(Files0, Files),
    findall(json([path-Rel, bytes-Bytes, sha256-Hash]),
            ( member(Rel, Files),
              mf_join(Root, Rel, Full),
              (   mf_hash_file(Full, Hash0, Bytes0)
              ->  Hash = Hash0, Bytes = Bytes0
              ;   throw(mf_error('could not hash artifact file'))
              )
            ),
            Rows),
    length(Rows, N),
    findall(B, ( member(R, Rows),
                 wp_json_get(R, bytes, 0, B) ), Bs),
    mf_sum(Bs, 0, Total).

mf_walk(Root, RelDir, ManAbs, Files) :-
    mf_join(Root, RelDir, Dir),
    catch(directory_files(Dir, Entries), _, fail),
    findall(Sub,
            ( member(Entry, Entries),
              Entry \== '.', Entry \== '..',
              mf_rel_join(RelDir, Entry, Rel),
              mf_entry_files(Root, Rel, ManAbs, Sub)
            ),
            Subs),
    append(Subs, Files).

mf_entry_files(Root, Rel, ManAbs, Files) :-
    mf_join(Root, Rel, Full),
    (   exists_directory(Full)
    ->  mf_walk(Root, Rel, ManAbs, Files)
    ;   exists_file(Full),
        \+ mf_same_path(Full, ManAbs)
    ->  Files = [Rel]
    ;   Files = []
    ).

mf_same_path(A, B) :-
    atom(A), atom(B),
    (   A == B -> true
    ;   catch(absolute_file_name(A, AA), _, fail),
        catch(absolute_file_name(B, BB), _, fail),
        AA == BB
    ).

mf_hash_file(File, Hash, Bytes) :-
    read_file_to_codes(File, Codes),
    length(Codes, Bytes),
    atom_codes(Atom, Codes),
    catch(sha_hash(sha256, Atom, H0), _, fail),
    mf_atom(H0, Hash),
    Hash \== ''.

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


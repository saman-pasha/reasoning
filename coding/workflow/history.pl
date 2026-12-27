%% coding/workflow/history.pl -- bugyguard run history ledger summary.
%%
%% workflow_history_run(+Options, -Report)
%%
%% Reads a bugyguard history JSONL file (default via wp_history_file:
%% ~/.local/state/bugyguard/history.jsonl, env BUGYGUARD_HISTORY, or
%% history_file(File); off disables reading) and summarizes entries by kind:
%% pass/fail counts, calls/prompt/completion tokens, model and total seconds,
%% cache status counts, sources, review/repair/regression totals and recent
%% rows. Writes history.json when out(Dir) is given.

:- use_module('coding/workflow/prompt_workflow.pl').
:- use_module(library(json)).
:- use_module(library(os)).

workflow_history_run(Options, Report) :-
    get_time(T0),
    hist_resolve_file(Options, File),
    wp_opt(Options, limit, 10, Limit0),
    ( integer(Limit0), Limit0 >= 0 -> Limit = min(Limit0, 1000) ; Limit = 10 ),
    wp_opt(Options, out, '', Out),
    hist_load(File, Entries, Invalid, Exists, ReadOk),
    hist_infos(Entries, Infos),
    length(Infos, NValid),
    hist_pass_counts(Infos, Passed, Failed),
    hist_metrics(Infos, Calls, Prompt, Completion, ModelSec, TotalSec),
    hist_cache_rows(Infos, CacheRows),
    hist_source_rows(Infos, SourceRows),
    hist_kind_rows(Infos, KindRows),
    hist_review_counts(Infos, _ReviewRows, Req, Acc, Rej),
    hist_sum_simple(Infos, repairs, RepUsed),
    hist_sum_simple(Infos, regressions_loaded, RegLoaded),
    hist_sum_simple(Infos, regressions_added, RegAdded),
    hist_sum_simple(Infos, regressions_recorded, RegRecorded),
    hist_recent_rows(Infos, Limit, RecentRows),
    ( Exists == @(true) -> ExistsJ = @(true) ; ExistsJ = @(false) ),
    ( ReadOk == true -> Pass = true ; Pass = false ),
    wp_bool_json(Pass, PassJ),
    get_time(T1),
    Total0 is T1 - T0,
    WallSec is round(Total0 * 1000) / 1000,
    SummaryJson = json([tool-bugyguard, kind-history, pass-PassJ, file-File,
                        file_exists-ExistsJ, entries-NValid,
                        invalid-Invalid, passed-Passed, failed-Failed,
                        metrics-json([calls-Calls,
                                      prompt_tokens-Prompt,
                                      completion_tokens-Completion,
                                      model_seconds-ModelSec,
                                      total_seconds-TotalSec]),
                        cache-CacheRows, sources-SourceRows,
                        kinds-KindRows,
                        review-json([requested-Req, accepted-Acc,
                                     rejected-Rej]),
                        repairs-json([used-RepUsed]),
                        regressions-json([loaded-RegLoaded,
                                          added-RegAdded,
                                          recorded-RegRecorded]),
                        recent-RecentRows, total_seconds-WallSec,
                        artifacts-json([history-'history.json'])]),
    (   Out == ''
    ->  true
    ;   wp_ensure_dir(Out),
        wp_write_json_file(Out, 'history.json', SummaryJson)
    ),
    Zero = json([calls-0, prompt_tokens-0, completion_tokens-0, seconds-0]),
    Report = wp_report(Pass, SummaryJson, Zero, history, WallSec, Out).

hist_resolve_file(Options, File) :-
    wp_opt(Options, history_file, '', FileOpt),
    (   atom(FileOpt), FileOpt \== ''
    ->  File = FileOpt
    ;   string(FileOpt), atom_string(FileOptA, FileOpt), FileOptA \== ''
    ->  File = FileOptA
    ;   wp_history_file(Options, File0),
        ( memberchk(File0, [off, no, false]) -> File = '' ; File = File0 )
    ).

hist_load('', [], 0, @(false), true) :- !.
hist_load(File, Entries, Invalid, ExistsJ, ReadOk) :-
    (   exists_file(File)
    ->  ExistsJ = @(true),
        (   catch(read_file_to_codes(File, Codes), _, fail)
        ->  atom_codes(Atom, Codes),
            atom_string(Atom, S),
            split_string(S, "\n", "\r", Raw),
            hist_parse_lines(Raw, Entries, Invalid),
            ReadOk = true
        ;   Entries = [], Invalid = 0, ReadOk = false
        )
    ;   ExistsJ = @(false), Entries = [], Invalid = 0, ReadOk = true
    ).

hist_parse_lines([], [], 0).
hist_parse_lines([Line|Lines], Entries, Invalid) :-
    hist_line_atom(Line, Atom),
    (   Atom == ''
    ->  hist_parse_lines(Lines, Entries, Invalid)
    ;   catch(json_parse(Atom, J), _, fail),
        J = json(_)
    ->  Entries = [J|Rest],
        hist_parse_lines(Lines, Rest, Invalid)
    ;   hist_parse_lines(Lines, Entries, Invalid1),
        Invalid is Invalid1 + 1
    ).

hist_line_atom(Line, Atom) :-
    (   string(Line) -> atom_string(Atom, Line)
    ;   atom(Line) -> Atom = Line
    ;   format(atom(Atom), '~w', [Line])
    ).

hist_infos([], []).
hist_infos([J|Js], [Info|Infos]) :-
    hist_info(J, Info),
    hist_infos(Js, Infos).

hist_info(J, h(Kind, PassB, Calls, Prompt, Completion, ModelSec, TotalSec,
               Cache, Source, Label, Ts, ReviewJ, RepUsed, RegLoaded,
               RegAdded, RegRecorded, Artifacts)) :-
    wp_json_get(J, kind, '', K0),
    hist_atom(K0, K),
    ( K == '' -> Kind = prompt ; Kind = K ),
    wp_json_get(J, pass, @(false), PJ),
    hist_bool(PJ, PassB),
    wp_json_get(J, tokens, json([]), TJ),
    hist_tok_num(TJ, J, calls, 0, Calls),
    hist_tok_num(TJ, J, prompt_tokens, 0, Prompt),
    hist_tok_num(TJ, J, completion_tokens, 0, Completion),
    hist_model_seconds(TJ, J, ModelSec),
    wp_json_get(J, seconds, undefined, S0),
    (   number(S0)
    ->  TotalSec = S0
    ;   wp_json_get(J, total_seconds, 0, S1),
        ( number(S1) -> TotalSec = S1 ; TotalSec = 0 )
    ),
    wp_json_get(J, cache_status, none, C0), hist_atom(C0, Cache),
    wp_json_get(J, source, unknown, Src0), hist_atom(Src0, Source),
    hist_task_label(J, Label),
    wp_json_get(J, ts, 0, Ts),
    wp_json_get(J, review, @(null), ReviewJ),
    wp_json_get(J, repairs_used, 0, R0),
    ( integer(R0) -> RepUsed = R0 ; RepUsed = 0 ),
    wp_json_get(J, regressions_loaded, 0, L0),
    ( integer(L0) -> RegLoaded = L0 ; RegLoaded = 0 ),
    wp_json_get(J, regressions_added, 0, A0),
    ( integer(A0) -> RegAdded = A0 ; RegAdded = 0 ),
    wp_json_get(J, regressions_recorded, 0, D0),
    ( integer(D0) -> RegRecorded = D0 ; RegRecorded = 0 ),
    wp_json_get(J, artifacts, '', Artifacts).

hist_tok_num(TJ, J, Key, Default, V) :-
    (   TJ = json(_),
        wp_json_get(TJ, Key, undefined, V0),
        number(V0)
    ->  V = V0
    ;   wp_json_get(J, Key, Default, V1),
        ( number(V1) -> V = V1 ; V = Default )
    ).

hist_model_seconds(TJ, J, V) :-
    (   TJ = json(_),
        wp_json_get(TJ, seconds, undefined, V0),
        number(V0)
    ->  V = V0
    ;   wp_json_get(J, model_seconds, 0, V1),
        ( number(V1) -> V = V1 ; V = 0 )
    ).

hist_task_label(J, Label) :-
    (   member(Key, [task, name, task_id, objective]),
        wp_json_get(J, Key, '', V),
        hist_atom(V, A), A \== ''
    ->  Label = A
    ;   Label = ''
    ),
    !.

hist_pass_counts(Infos, Passed, Failed) :-
    findall(1, ( member(h(_, true, _,_,_,_,_,_,_,_,_,_,_,_,_,_,_), Infos) ), Ps),
    findall(1, ( member(h(_, false, _,_,_,_,_,_,_,_,_,_,_,_,_,_,_), Infos) ), Fs),
    length(Ps, Passed), length(Fs, Failed).

hist_metrics(Infos, Calls, Prompt, Completion, ModelSec, TotalSec) :-
    hist_sum_idx(Infos, 3, CallsInt),
    hist_sum_idx(Infos, 4, PromptInt),
    hist_sum_idx(Infos, 5, CompletionInt),
    hist_sum_idx(Infos, 6, Model),
    hist_sum_idx(Infos, 7, Total),
    Calls = CallsInt, Prompt = PromptInt, Completion = CompletionInt,
    ModelSec = Model, TotalSec = Total.

hist_sum_idx(Infos, Idx, Total) :-
    findall(V,
            ( member(Info, Infos),
              arg(Idx, Info, V),
              number(V)
            ),
            Vs),
    cb_sum_list_local(Vs, 0, Total).

cb_sum_list_local([], Acc, Acc).
cb_sum_list_local([V|Vs], Acc, Total) :-
    Acc1 is Acc + V,
    cb_sum_list_local(Vs, Acc1, Total).

hist_sum_simple(Infos, Field, Total) :-
    findall(V,
            ( member(Info, Infos),
              hist_simple_val(Info, Field, V)
            ),
            Vs),
    cb_sum_list_local(Vs, 0, Total).

hist_simple_val(h(_,_,_,_,_,_,_,_,_,_,_,_,R,_,_,_,_), repairs, R).
hist_simple_val(h(_,_,_,_,_,_,_,_,_,_,_,_,_,RL,_,_,_), regressions_loaded, RL).
hist_simple_val(h(_,_,_,_,_,_,_,_,_,_,_,_,_,_,RA,_,_), regressions_added, RA).
hist_simple_val(h(_,_,_,_,_,_,_,_,_,_,_,_,_,_,_,RR,_), regressions_recorded, RR).

hist_cache_rows(Infos, Rows) :-
    findall(C, ( member(h(_,_,_,_,_,_,_,C,_,_,_,_,_,_,_,_,_), Infos) ), Cs),
    hist_count_rows(Cs, Rows).

hist_source_rows(Infos, Rows) :-
    findall(S, ( member(h(_,_,_,_,_,_,_,_,S,_,_,_,_,_,_,_,_), Infos) ), Ss),
    hist_count_rows(Ss, Rows).

hist_count_rows(Values, Rows) :-
    sort(Values, Unique),
    findall(json([status-V, count-N]),
            ( member(V, Unique),
              findall(1, member(V, Values), L),
              length(L, N)
            ),
            Rows).

hist_kind_rows(Infos, Rows) :-
    findall(K, ( member(h(K,_,_,_,_,_,_,_,_,_,_,_,_,_,_,_,_), Infos) ), Ks),
    sort(Ks, Kinds),
    findall(Row,
            ( member(K, Kinds),
              findall(I, ( member(I, Infos), I = h(K,_,_,_,_,_,_,_,_,_,_,_,_,_,_,_,_) ), Sub),
              hist_kind_row(K, Sub, Row)
            ),
            Rows).

hist_kind_row(K, Sub, json([kind-K, entries-N, passed-P, failed-F,
                            calls-C, prompt_tokens-Pr,
                            completion_tokens-Co, model_seconds-M,
                            total_seconds-S, avg_seconds-Avg,
                            cache_hits-H])) :-
    length(Sub, N),
    hist_pass_counts(Sub, P, F),
    hist_metrics(Sub, C, Pr, Co, M, S),
    ( N > 0 -> Avg is round((S / N) * 1000) / 1000 ; Avg = 0 ),
    findall(1, ( member(h(_,_,_,_,_,_,_,hit,_,_,_,_,_,_,_,_,_), Sub) ), HL),
    length(HL, H).

hist_review_counts(Infos, Row, Req, Acc, Rej) :-
    findall(1, ( member(I, Infos), hist_review_requested(I) ), RL),
    findall(1, ( member(I, Infos), hist_review_accepted(I) ), AL),
    findall(1, ( member(I, Infos), hist_review_rejected(I) ), JL),
    length(RL, Req), length(AL, Acc), length(JL, Rej),
    Row = json([requested-Req, accepted-Acc, rejected-Rej]).

hist_review_requested(h(_,_,_,_,_,_,_,_,_,_,_,RJ,_,_,_,_,_)) :-
    RJ = json(_).
hist_review_accepted(h(_,_,_,_,_,_,_,_,_,_,_,RJ,_,_,_,_,_)) :-
    RJ = json(_), wp_json_get(RJ, accepted, @(false), @(true)).
hist_review_rejected(h(_,_,_,_,_,_,_,_,_,_,_,RJ,_,_,_,_,_)) :-
    RJ = json(_), wp_json_get(RJ, accepted, @(false), @(false)).

hist_recent_rows(Infos, Limit, Rows) :-
    reverse(Infos, Rev),
    hist_take(Rev, Limit, Taken),
    findall(Row,
            ( member(h(Kind,Pass,Calls,Prompt,Comp,Model,Total,Cache,Source,
                      Label,Ts,ReviewJ,RepUsed,RegLoaded,RegAdded,RegRecorded,
                      Artifacts), Taken),
              hist_bool_json(Pass, PassJ),
              ( ReviewJ = json(_) -> Rv = ReviewJ ; Rv = @(null) ),
              Row = json([ts-Ts, kind-Kind, pass-PassJ, task-Label,
                          source-Source, cache_status-Cache,
                          calls-Calls, prompt_tokens-Prompt,
                          completion_tokens-Comp, model_seconds-Model,
                          total_seconds-Total, review-Rv,
                          repairs_used-RepUsed,
                          regressions_loaded-RegLoaded,
                          regressions_added-RegAdded,
                          regressions_recorded-RegRecorded,
                          artifacts-Artifacts])
            ),
            Rows).

hist_take(_, 0, []) :- !.
hist_take([], _, []) :- !.
hist_take([X|Xs], N, [X|Ys]) :-
    N > 0, N1 is N - 1,
    hist_take(Xs, N1, Ys).

hist_bool(@(true), true) :- !.
hist_bool(_, false).

hist_bool_json(true, @(true)) :- !.
hist_bool_json(false, @(false)).

hist_atom(X, A) :-
    (   atom(X) -> A = X
    ;   string(X) -> atom_string(A, X)
    ;   number(X) -> format(atom(A), '~w', [X])
    ;   A = none
    ).

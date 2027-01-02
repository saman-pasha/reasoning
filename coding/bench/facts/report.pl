%% coding/bench/facts/report.pl -- the tables of a run, and what the rules of README.md
%% let it say.
%%
%%     cocolog -s coding/bench/facts/run.pl -- report DIR [--tasks FILE] [--samples N]
%%
%% A PROGRAM is one task, one repeat and one language; each side owes the same programs.
%%   right    the side delivered it, and every hidden case is right
%%   wrong    the side delivered it, and some hidden case is not right (or it does not
%%            compile, or does not end): the user is told nothing
%%   none     the side delivered nothing, and says so: no program, or its open examples
%%            are not right after the last repair. Bugyguard delivers its three programs
%%            together or not at all, the model alone each by itself
%%
%% Only whole pairs are compared: a task and a repeat of which both sides have all their
%% rows. What is left out is said. The intervals are a bootstrap over the TASKS (programs
%% of one task are not independent), 95 in 100, with a fixed seed.

:- use_module('coding/bench/facts/judge.pl').
:- use_module('coding/bench/facts/runner.pl').
:- use_module(library(json)).

fr_main(Dir, As) :-
    fr_options(As, 'coding/bench/facts/tasks.json', 10000, File, Samples),
    fb_tasks(File, [only-[]], Tasks), fb_rows(Dir, Rows),
    fr_report(Tasks, Rows, Samples).

fr_options([], F, N, F, N).
fr_options(['--tasks', F|As], _, N0, F1, N) :- !, fr_options(As, F, N0, F1, N).
fr_options(['--samples', A|As], F0, _, F, N) :- !, atom_number(A, N0), fr_options(As, F0, N0, F, N).

fr_report(Tasks, Rows, Samples) :-
    fj_languages(Langs),
    findall(N-R, ( member(T, Tasks), fj_get(T, name, N), fr_repeat(Rows, N, R), fr_whole(Rows, N, R, Langs) ), Pairs),
    findall(N-R, ( member(T, Tasks), fj_get(T, name, N), fr_repeat(Rows, N, R) ), Some),
    length(Pairs, NP), length(Some, NS), Left is NS - NP,
    findall(N, member(N-_, Pairs), Ns0), sort(Ns0, Ns), length(Ns, NT),
    format("~d tasks, ~d whole pairs of both sides", [NT, NP]), ( Left > 0 -> format("; ~d left out, of which a side has not all its rows", [Left]) ; true ), format("~n~n", []),
    (   NP =:= 0 -> format("There is nothing to compare.~n")
    ;   findall(C, ( member(N-R, Pairs), member(S, [facts, code]), fr_cell(Rows, N, R, S, C) ), Cells),
        fr_programs(Cells, Langs), fr_levels(Tasks, Cells), fr_first(Rows, Pairs), fr_costs(Rows, Pairs), fr_differences(Ns, Cells, Rows, Pairs, Samples)
    ).

fr_repeat(Rows, N, R) :-
    findall(R0, ( member(Row, Rows), fj_get(Row, task, N), fj_get(Row, repeat, R0) ), Rs0), sort(Rs0, Rs), member(R, Rs).

fr_row(Rows, N, R, S, L, Row) :-
    member(Row, Rows), fj_get(Row, task, N), fj_get(Row, repeat, R), fj_get(Row, side, S), fj_get(Row, lang, L), !.

fr_whole(Rows, N, R, Langs) :-
    fr_row(Rows, N, R, facts, all, _), forall(member(L, Langs), fr_row(Rows, N, R, code, L, _)).

%% c(Task, Repeat, Side, Lang, Outcome)
fr_cell(Rows, N, R, S, c(N, R, S, L, Out)) :-
    fj_languages(Langs), member(L, Langs), ( S == facts -> RL = all ; RL = L ), fr_row(Rows, N, R, S, RL, Row),
    fj_get(Row, delivered, D), fj_get(Row, langs, Ls), fj_get(Ls, L, V), fj_get(V, status, St),
    ( D == @(false) -> Out = none ; St == right -> Out = right ; Out = wrong ).

fr_side(facts, 'bugyguard').
fr_side(code, 'the model alone').

fr_share(Cells, Goal0, Out, N, Total) :-
    copy_term(Goal0, _), findall(O, ( member(Goal0, Cells), Goal0 = c(_, _, _, _, O) ), Os), length(Os, Total), findall(x, ( member(O, Os), O == Out ), Xs), length(Xs, N).

fr_programs(Cells, Langs) :-
    format("## Programs~n~n| side | language | programs | right | wrong, and not said | none, and said |~n|---|---|---|---|---|---|~n"),
    forall(( member(S, [facts, code]), ( member(L, Langs) ; L = all ) ), ( ( L == all -> C = c(_, _, S, _, _) ; C = c(_, _, S, L, _) ), fr_side(S, SN), ( L == all -> LN = 'all three' ; LN = L ), fr_line([SN, LN], Cells, C) )),
    nl.

fr_line(Names, Cells, C) :-
    fr_share(Cells, C, right, R, T), fr_share(Cells, C, wrong, W, _), fr_share(Cells, C, none, N, _),
    atomic_list_concat(Names, ' | ', NT), format("| ~w | ~d | ", [NT, T]), fr_part(R, T), format(" | "), fr_part(W, T), format(" | "), fr_part(N, T), format(" |~n").

fr_part(N, T) :- ( T =:= 0 -> format("-") ; P is 100.0 * N / T, format("~d (~1f %)", [N, P]) ).

fr_levels(Tasks, Cells) :-
    format("## By the level and by the domain of the task~n~n| side | tasks | programs | right | wrong, and not said | none, and said |~n|---|---|---|---|---|---|~n"),
    forall(( member(K, [level, domain]), findall(V, ( member(T, Tasks), fj_get(T, K, V) ), Vs0), sort(Vs0, Vs1), fr_order(Vs1, Vs), member(V, Vs), member(S, [facts, code]) ),
           ( findall(C, ( member(C, Cells), C = c(N, _, S, _, _), member(T, Tasks), fj_get(T, name, N), fj_get(T, K, V) ), Cs), fr_side(S, SN), fr_line([SN, V], Cs, c(_, _, _, _, _)) )),
    nl.

fr_order(Vs, Os) :- memberchk(easy, Vs), memberchk(hard, Vs), !, findall(V, ( member(V, [easy, medium, hard, long]), memberchk(V, Vs) ), Os).
fr_order(Vs, Vs).

%% where the first answer was enough: one question, and the open examples are right
fr_first(Rows, Pairs) :-
    findall(F, ( member(N-R, Pairs), fr_row(Rows, N, R, facts, all, Row), fj_get(Row, first, F) ), Fs),
    findall(F, ( member(N-R, Pairs), member(L, [python, c, cocolog]), fr_row(Rows, N, R, code, L, Row), fj_get(Row, first, F) ), Gs),
    format("## The first answer was enough~n~n"),
    forall(member(S-Xs, [facts-Fs, code-Gs]), ( length(Xs, T), findall(x, member(@(true), Xs), Ys), length(Ys, K), fr_side(S, SN), ( S == facts -> W = tasks ; W = programs ), format("- ~w: one question was enough in ", [SN]), fr_part(K, T), format(" of the ~w~n", [W]) )), nl.

fr_costs(Rows, Pairs) :-
    length(Pairs, NP),
    format("## Cost of one task in the three languages (the mean of ~d)~n~n| side | dollars | questions | tokens read | of them from the cache | tokens written | seconds of the model | seconds in all |~n|---|---|---|---|---|---|---|---|~n", [NP]),
    forall(member(S, [facts, code]),
           ( fr_side_rows(Rows, Pairs, S, Rs), fr_sum(Rs, usd, U), fr_sum(Rs, calls, C), fr_sum(Rs, prompt_tokens, P), fr_sum(Rs, cache_read_tokens, CR), fr_sum(Rs, cache_write_tokens, CW), fr_sum(Rs, completion_tokens, O), fr_sum(Rs, model_seconds, M), fr_sum(Rs, seconds, X),
             fr_side(S, SN), U1 is U / NP, C1 is C / NP, P1 is round((P + CR + CW) / NP), R1 is round(CR / NP), O1 is round(O / NP), M1 is M / NP, X1 is X / NP,
             format("| ~w | ~4f | ~1f | ~d | ~d | ~d | ~0f | ~0f |~n", [SN, U1, C1, P1, R1, O1, M1, X1]) )),
    forall(member(S, [facts, code]), ( fr_side_rows(Rows, Pairs, S, Rs), fr_sum(Rs, usd, U), fr_side(S, SN), format("~n~w: $~2f in all", [SN, U]) )), format("~n"),
    forall(( member(S, [facts, code]), fr_side_rows(Rows, Pairs, S, Rs), fr_side(S, SN),
             member(K-W, [not_sent-'rows had a question that was not sent, for the money of the row was spent', capped-'rows had a question with a shorter limit for its reply', lost_requests-'rows had a request that broke on its way (its cost is not in the dollars)']) ),
           ( findall(x, ( member(R, Rs), fj_get(R, K, V), \+ memberchk(V, [0, @(false)]) ), Xs), length(Xs, N), ( N > 0 -> format("~n~w: ~d ~w", [SN, N, W]) ; true ) )),
    format("~n~n").

fr_side_rows(Rows, Pairs, S, Rs) :-
    findall(Row, ( member(N-R, Pairs), ( S == facts -> Ls = [all] ; fj_languages(Ls) ), member(L, Ls), fr_row(Rows, N, R, S, L, Row) ), Rs).

fr_sum(Rows, K, Sum) :- findall(V, ( member(R, Rows), fj_get(R, K, V) ), Vs), sum_list(Vs, Sum).

%% ---- what may be said ---------------------------------------------------------------

fr_differences(Ns, Cells, Rows, Pairs, Samples) :-
    format("## The difference, bugyguard less the model alone~n~n| measure | bugyguard | the model alone | difference | 95 in 100 | what may be said |~n|---|---|---|---|---|---|~n"),
    forall(member(O-Name-Better-Worse, [right-'right programs, in 100'-'more right programs'-'fewer right programs', wrong-'wrong programs that are not said, in 100'-'more wrong programs'-'fewer wrong programs']),
           ( findall(A-B, ( member(N, Ns), fr_rate(Cells, N, facts, O, A), fr_rate(Cells, N, code, O, B) ), ABs),
             fr_mean_pair(ABs, MA, MB), DiffM is MA - MB, fr_boot(Samples, ABs, diff, Lo, Hi), fr_say(Lo, Hi, 0, Better, Worse, Say),
             format("| ~w | ~1f | ~1f | ~1f | ~1f to ~1f | ~w |~n", [Name, MA, MB, DiffM, Lo, Hi, Say]) )),
    findall(A-B, ( member(N, Ns), fr_task_cost(Rows, Pairs, N, facts, A), fr_task_cost(Rows, Pairs, N, code, B) ), Us),
    findall(A, member(A-_, Us), As), findall(B, member(_-B, Us), Bs), sum_list(As, SA), sum_list(Bs, SB),
    (   SB > 0
    ->  Ratio is SA / SB, fr_boot(Samples, Us, ratio, Lo2, Hi2), fr_say(Lo2, Hi2, 1, 'dearer', 'cheaper', Say2), length(Us, NT), CA is SA / NT, CB is SB / NT,
        format("| dollars for a task, the ratio | ~4f | ~4f | ~2f | ~2f to ~2f | ~w |~n", [CA, CB, Ratio, Lo2, Hi2, Say2])
    ;   true
    ), nl.

%% an end that is nothing but for the rounding of its sum is nothing
fr_say(Lo, Hi, Zero, Above, Below, Say) :-
    (   Lo > Zero + 1.0e-9 -> atom_concat('bugyguard: ', Above, Say)
    ;   Hi < Zero - 1.0e-9 -> atom_concat('bugyguard: ', Below, Say)
    ;   Say = 'no difference is shown'
    ).

%% of a task's programs of a side, those with the outcome, in 100
fr_rate(Cells, N, S, O, Rate) :-
    fr_share(Cells, c(N, _, S, _, _), O, K, T), Rate is 100.0 * K / T.

fr_task_cost(Rows, Pairs, N, S, Usd) :-
    findall(N-R, member(N-R, Pairs), Ps), length(Ps, K), fr_side_rows(Rows, Ps, S, Rs), fr_sum(Rs, usd, U), Usd is U / K.

fr_mean_pair(ABs, MA, MB) :-
    length(ABs, N), findall(A, member(A-_, ABs), As), findall(B, member(_-B, ABs), Bs), sum_list(As, SA), sum_list(Bs, SB), MA is SA / N, MB is SB / N.

%% The draws are the high bits of a linear congruential generator, whose low bits go
%% round in a few steps.
fr_boot(Samples, ABs, Kind, Lo, Hi) :-
    length(ABs, N), V =.. [v|ABs], fr_boot_(Samples, N, V, Kind, 20270101, Xs0), msort(Xs0, Xs), length(Xs, K),
    I is 1 + floor(0.025 * (K - 1)), J is 1 + ceiling(0.975 * (K - 1)), nth1(I, Xs, Lo), nth1(J, Xs, Hi).

fr_boot_(0, _, _, _, _, []) :- !.
fr_boot_(K, N, V, Kind, S0, [X|Xs]) :-
    fr_draw(N, N, V, S0, S, 0, SA, 0, SB),
    ( Kind == diff -> X is (SA - SB) / N ; SB > 0 -> X is SA / SB ; X = 1.0e9 ),
    K1 is K - 1, fr_boot_(K1, N, V, Kind, S, Xs).

fr_draw(0, _, _, S, S, A, A, B, B) :- !.
fr_draw(K, N, V, S0, S, A0, A, B0, B) :-
    S1 is (S0 * 1103515245 + 12345) mod 2147483648, I is (S1 // 65536) mod N + 1, arg(I, V, X-Y),
    A1 is A0 + X, B1 is B0 + Y, K1 is K - 1, fr_draw(K1, N, V, S1, S, A1, A, B1, B).

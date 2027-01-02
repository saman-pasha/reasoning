%% coding/bench/facts/runner.pl -- runs both sides of the benchmark on the tasks, and
%% holds a limit in dollars. README.md beside this file has the rules; run.pl is the
%% program:
%%
%%     cocolog -s coding/bench/facts/run.pl -- --out DIR --limit USD --price IN,OUT,READ,WRITE
%%         [--tasks FILE] [--only NAME,NAME] [--repeats N] [--sides facts,code]
%%         [--langs python,c,cocolog] [--shard I/N] [--row-limit USD]
%%
%%   side facts     bugyguard: the model gives facts, the reasoning writes the program in
%%                  the three languages (workflow_prompt_run/3 with its own defaults)
%%   side code      the model alone writes the program, one question for each language
%%   --limit        the dollars that all runs with this DIR may spend together. No row
%%                  begins that could pass it: the run ends, says how many rows are left,
%%                  and goes on with a higher limit
%%   --price        dollars for a million tokens: input, output, cache read, cache write
%%   --row-limit    the dearest that one task may be for a side; a third of it for each
%%                  language of the side `code'. By default 4.5 replies of full length
%%                  (REASON_LIVE_MAX_TOKENS, 32000 here), at the price of the output
%%   --shard I/N    the Ith of N runs that share the tasks, and DIR, at one time
%%
%% The rows are made repeat by repeat and task by task, both sides of a task one after
%% the other: a run that the limit ends has both sides of the same tasks.
%%
%% The model is library(reasoning/live)'s: REASON_LIVE_API, _MODEL, _KEY, _URL, _EFFORT. No
%% reply is taken from a cache, and no store of the tool is read or written.
%%
%% DIR/rows*.jsonl get a line for each row as it ends, and a run that is started again
%% goes on after the rows that are there. DIR/ledger.txt is the money: a row that begins
%% holds the dearest that it may be, and what it cost takes that place when it ends; of a
%% row whose process was killed the dearest stays counted. DIR/SIDE/NAME/rK/LANG has each question
%% and reply (log.txt) and each program. DIR/model.json names the model; no row does.

:- use_module('coding/bench/facts/judge.pl').
:- use_module('coding/bench/facts/ask.pl').
:- use_module('coding/workflow/prompt_workflow.pl').
:- use_module('coding/workflow/reply_code.pl').
:- use_module(library(reasoning/live)).
:- use_module(library(json)).
:- use_module(library(os)).
:- use_module(library(process)).

fb_error_text(fb_error(M), M) :- !.
fb_error_text(E, M) :- format(atom(M), '~q', [E]).

fb_main(Args) :-
    fb_options(Args, [tasks-'coding/bench/facts/tasks.json', only-[], repeats-3, sides-[facts, code], langs-[python, c, cocolog], shard-(1/1)], Os),
    forall(member(K, [out, limit]), ( memberchk(K-_, Os) -> true ; format(atom(M), 'no --~w', [K]), throw(fb_error(M)) )),
    memberchk(tasks-File, Os), fb_tasks(File, Os, Tasks),
    memberchk(out-Out0, Os), absolute_file_name(Out0, Out), wp_ensure_dir(Out), memberchk(shard-(I/Of), Os), fb_take(Out, I/Of),
    fb_price(Os), memberchk(limit-Limit, Os),
    forall(member(V-D, ['REASON_LIVE_TIMEOUT'-900, 'REASON_LIVE_MAX_TOKENS'-32000, 'REASON_LIVE_STREAM'-yes]), ( getenv(V, X), X \== '' -> true ; setenv(V, D) )),
    fb_row_limit(Os, RowLimit), nb_setval('$fb_row_limit', RowLimit),
    atom_concat(Out, '/ledger.txt', Ledger), nb_setval('$fb_ledger', Ledger-Limit),
    fb_no_stores, setenv('REASON_API_CACHE', off),
    (   reason_live_ready -> true ; throw(fb_error('no model is ready: set REASON_LIVE_API, REASON_LIVE_MODEL and REASON_LIVE_KEY')) ),
    cb_model(Model), json_codes(Model, MCs), atom_concat(Out, '/model.json', MF),
    (   exists_file(MF), read_file_to_codes(MF, MCs0), MCs0 \== MCs, atom_codes(M0, MCs0), atom_codes(M1, MCs), fb_rows(Out, [_|_])
    ->  format(atom(Me), '~w has rows of ~w, and this run would be ~w: give it another --out', [Out, M0, M1]), throw(fb_error(Me))
    ;   write_file_from_codes(MF, MCs)
    ),
    fb_all_units(Tasks, Os, Us0), fb_rows(Out, Old), exclude(fb_done(Old), Us0, Us), length(Us, N),
    atomic_list_concat([Out, '/rows-', I, 'of', Of, '.jsonl'], RowsFile),
    fb_spent(Spent),
    cb_model_text(Model, @(false), Named), nb_getval('$fb_price', p(PI, PO, _, _)),
    format("the model is ~w, at ~w dollars in and ~w out for a million tokens~n~d rows to do; $~2f of $~2f are spent~n", [Named, PI, PO, N, Spent, Limit]), flush_output,
    fb_units(Us, Out, RowsFile, N).

%% ONE RUN FOR ONE PART OF A DIRECTORY: two would pay each row twice and delete each
%% other's programs. DIR/running-IofN/pid names the process of a run. The run takes its
%% place first and looks at the others then. Where a run was killed its process is gone,
%% and the next one takes the place.
fb_take(Out, I/Of) :-
    atomic_list_concat([Out, '/running-', I, 'of', Of], Dir), fb_take_place(Dir, 2), at_halt(fb_give(Dir)),
    directory_files(Out, Fs),
    forall(( member(F, Fs), atom_concat('running-', P, F), atomic_list_concat([_, M0], of, P), atom_number(M0, M), M =\= Of ),
           ( atomic_list_concat([Out, '/', F], Other), ( fb_run_there(Other, Pid) -> fb_taken(Other, Pid) ; true ) )).

fb_take_place(Dir, Tries) :-
    atom_concat(Dir, '/pid', F), os_pid(Me),
    (   catch(make_directory(Dir), _, fail) -> format(codes(Cs), '~d~n', [Me]), write_file_from_codes(F, Cs)
    ;   fb_run_there(Dir, Pid) -> fb_taken(Dir, Pid)
    ;   Tries > 0 -> fb_give(Dir), Tries1 is Tries - 1, fb_take_place(Dir, Tries1)
    ;   format(atom(M), '~w cannot be made', [Dir]), throw(fb_error(M))
    ).

fb_taken(Dir, Pid) :- format(atom(M), 'a run is at work in this directory (process ~w): wait for its end, or give each its own --shard. If no run is there, remove ~w', [Pid, Dir]), throw(fb_error(M)).

fb_run_there(Dir, Pid) :-
    atom_concat(Dir, '/pid', F), ( proc_until(exists_file(F), 2000, 100) -> true ; fail ),
    read_file_to_codes(F, Cs), catch(number_codes(Pid, Cs), _, ( append(Cs1, [10], Cs), catch(number_codes(Pid, Cs1), _, fail) )),
    format(atom(Cmd), 'kill -0 ~d 2>/dev/null', [Pid]), proc_run(Cmd, 10000, _, 0).

fb_give(Dir) :- atom_concat(Dir, '/pid', F), catch(delete_file(F), _, true), catch(delete_directory(Dir), _, true).

%% ---- the command line --------------------------------------------------------------

fb_options([], Os, Os).
fb_options([F, V|As], Os0, Os) :-
    atom_concat('--', K, F), fb_option(K, V, X), !,
    ( select(K-_, Os0, Os1) -> true ; Os1 = Os0 ), fb_options(As, [K-X|Os1], Os).
fb_options([F|_], _, _) :- format(atom(M), 'not read: ~w, or its value', [F]), throw(fb_error(M)).

fb_option(out, V, V).
fb_option(tasks, V, V).
fb_option(limit, V, X) :- atom_number(V, X), X > 0.
fb_option('row-limit', V, X) :- atom_number(V, X), X > 0.
fb_option(only, V, L) :- atomic_list_concat(L, ',', V).
fb_option(sides, V, L) :- atomic_list_concat(L, ',', V), subset(L, [facts, code]).
fb_option(langs, V, L) :- atomic_list_concat(L, ',', V), fj_languages(All), subset(L, All).
fb_option(repeats, V, N) :- atom_number(V, N), integer(N), N > 0.
fb_option(shard, V, I/N) :- atomic_list_concat([A, B], '/', V), atom_number(A, I), atom_number(B, N), integer(I), integer(N), I >= 1, I =< N.
fb_option(price, V, p(I, O, R, W)) :- atomic_list_concat(As, ',', V), maplist(atom_number, As, [I, O, R, W]), forall(member(X, [I, O, R, W]), X >= 0).

fb_price(Os) :-
    (   memberchk(price-P, Os) -> true
    ;   reason_live_stub(_, _, _) -> P = p(0, 0, 0, 0)
    ;   throw(fb_error('no --price: without it there is no limit'))
    ),
    nb_setval('$fb_price', P).

%% a limit that holds no whole reply would give a side no answer, and the other one: an error
fb_row_limit(Os, RL) :-
    nb_getval('$fb_price', p(_, O, _, _)), getenv('REASON_LIVE_MAX_TOKENS', MT0), atom_number(MT0, MT),
    Least is (MT + 3000) * O / 1000000 * 3 * 7 / 6,     % 3000 for the question, as the live library counts it
    (   memberchk('row-limit'-RL, Os)
    ->  (   RL >= Least -> true
        ;   format(atom(M), '--row-limit ~2f holds no whole reply of ~d tokens for one language: ~2f or more, or a smaller REASON_LIVE_MAX_TOKENS', [RL, MT, Least]), throw(fb_error(M))
        )
    ;   O =:= 0 -> RL = 1.0
    ;   RL is max(0.01, MT * O * 4.5 / 1000000)
    ).

fb_tasks(File, Os, Tasks) :-
    (   exists_file(File), read_file_to_codes(File, Cs), catch(json_parse(Cs, J), _, fail), J = json(_), fj_get(J, tasks, All) -> true
    ;   format(atom(M), 'no tasks in ~w', [File]), throw(fb_error(M))
    ),
    memberchk(only-Only, Os),
    forall(member(N, Only), ( member(T, All), fj_get(T, name, N) -> true ; format(atom(M1), 'no task ~w', [N]), throw(fb_error(M1)) )),
    findall(T, ( member(T, All), fj_get(T, name, N), ( Only == [] -> true ; memberchk(N, Only) ) ), Tasks).

%% a unit is u(Repeat, Task, Side, Lang); bugyguard's one run is for all three languages
fb_all_units(Tasks, Os, Us) :-
    memberchk(repeats-K, Os), memberchk(shard-(I/Of), Os), memberchk(sides-Ss, Os), memberchk(langs-Ls, Os),
    findall(u(R, T, S, L),
            ( between(1, K, R), nth0(X, Tasks, T), X mod Of =:= I - 1, member(S, Ss), ( S == facts -> L = all ; member(L, Ls) ) ), Us).

%% No earlier run may help a side: the tool's stores and caches are off.
fb_no_stores :-
    forall(member(V, ['BUGYGUARD_HISTORY', 'BUGYGUARD_REGRESSIONS', 'BUGYGUARD_CACHE_DIR']), setenv(V, off)).

%% ---- the money ---------------------------------------------------------------------

%% What the live library counted, in dollars. A request that broke on its way has no
%% count, and can be billed all the same: fb_lost/2 is the library's high estimate of such
%% requests, and what they sent at the dearest price of a prompt. The ledger holds both, for
%% the limit is about the bill. A row's `usd' is what its last try counted, and `lost_usd' the
%% rest: a broken connection, or a host that made the row be done again, says nothing of a side.
fb_lost(D, Usd) :-
    nb_getval('$fb_price', p(I, O, R, W)),
    ( memberchk(lost_tokens-N, D) -> true ; N = 0 ), ( memberchk(lost_prompt_tokens-P, D) -> true ; P = 0 ),
    Usd is (N * O + P * max(I, max(R, W))) / 1000000.

fb_money(D, Usd) :-
    nb_getval('$fb_price', p(I, O, R, W)),
    findall(N, ( member(K, [prompt_tokens, completion_tokens, cache_read_tokens, cache_write_tokens]), ( memberchk(K-N, D) -> true ; N = 0 ) ), [PT, CT, RT, WT]),
    Usd is (PT * I + CT * O + RT * R + WT * W) / 1000000.

%% A row holds the dearest that it may be before its first question. The ledger is read
%% after the hold is in it, so that of two runs that hold at one moment at least one
%% sees both.
fb_hold(Part, Id, yes) :-
    nb_getval('$fb_row_limit', RL), Usd is RL / Part, nb_getval('$fb_ledger', _-Limit),
    os_pid(Pid), flag('$fb_row', N, N + 1), get_time(T), Ms is truncate(T * 1000), atomic_list_concat([Pid, '-', Ms, '-', N], Id),
    fb_ledger_line(hold, Id, Usd), fb_spent(Spent),
    (   Spent =< Limit + 1.0e-9 -> true ; fb_ledger_line(paid, Id, 0), fail ), !.
fb_hold(_, none, no).

fb_ledger_line(W, Id, Usd) :-
    nb_getval('$fb_ledger', File-_), format(codes(Cs), '~w ~w ~6f~n', [W, Id, Usd]), append_file_from_codes(File, Cs).

fb_spent(Usd) :-
    nb_getval('$fb_ledger', File-_),
    (   exists_file(File)
    ->  read_file_to_codes(File, Cs), atom_codes(A, Cs), atomic_list_concat(Ls, '\n', A),
        findall(Id-W-X, ( member(L, Ls), atomic_list_concat([W, Id, X0], ' ', L), atom_number(X0, X) ), Rs),
        findall(X, ( member(Id-W-X, Rs), ( W == paid -> true ; \+ memberchk(Id-paid-_, Rs) ) ), Xs), sum_list(Xs, Usd)
    ;   Usd = 0
    ).

%% The same bound as the live library holds it: it sends no request that could pass B
%% tokens (reason_live_budget/1), counted at the price of the output, the dearest. It does
%% not count the text that the host keeps in its cache; a seventh of the hold is for that.
fb_budget(Part) :-
    nb_getval('$fb_price', p(_, O, _, _)),
    (   O =:= 0 -> reason_live_budget(none)
    ;   nb_getval('$fb_row_limit', RL), reason_live_stats(S), memberchk(prompt_tokens-P, S), memberchk(completion_tokens-C, S), memberchk(lost_tokens-L, S), memberchk(lost_prompt_tokens-LP, S),
        B is P + C + L + LP + truncate(RL / Part * 6 / 7 * 1000000 / O), reason_live_budget(B)
    ).

%% ---- the rows ----------------------------------------------------------------------

fb_rows(Out, Rows) :-
    directory_files(Out, Fs),
    findall(R, ( member(F, Fs), atom_concat('rows', _, F), atom_concat(_, '.jsonl', F), atomic_list_concat([Out, '/', F], P),
                 read_file_to_codes(P, Cs), atom_codes(A, Cs), atomic_list_concat(Ls, '\n', A),
                 member(L, Ls), L \== '', catch(json_parse(L, R), _, fail), R = json(_) ), Rows).

fb_done(Rows, u(R, T, S, L)) :-
    fj_get(T, name, N),
    once(( member(Row, Rows), fj_get(Row, side, S), fj_get(Row, task, N), fj_get(Row, repeat, R), fj_get(Row, lang, L) )).

fb_units([], _, _, _) :- fb_spent(S), format("done; $~2f are spent~n", [S]).
fb_units([U|Us], Out, RowsFile, N) :-
    length(Us, Left), I is N - Left, fb_unit(3, 0, U, Out, RowsFile, I/N, Left), fb_units(Us, Out, RowsFile, N).

%% A question that got no answer from the host says nothing of a side: the row is made
%% again after the library's rest, three times in all, and then the run ends. Each try
%% has a hold of its own, so that the limit is asked again and the last try has the money
%% that the first one had. Before is what the tries before have cost.
fb_unit(Tries, Before, u(R, T, Side, L), Out, RowsFile, I/N, Left) :-
    ( L == all -> Part = 1 ; Part = 3 ), fb_hold(Part, Id, Enough),
    (   Enough == yes
    ->  fb_budget(Part), reason_live_stats(S0),
        catch(fb_row(S0, Side, R, T, L, Out, Ended), E, fb_row_broke(E, S0, Id)),
        fb_since(S0, D), fb_money(D, Counted), fb_lost(D, Broken), Paid is Counted + Broken, fb_ledger_line(paid, Id, Paid),
        (   Ended = row(Ps0)
        ->  LostUsd is Before + Broken, append(Ps0, [usd-Counted, lost_usd-LostUsd], Ps), Row = json(Ps),
            json_codes(Row, Cs), append(Cs, [10], Line), append_file_from_codes(RowsFile, Line),
            fj_get(T, name, Name), fj_get(Row, said, Said), fb_spent(S),
            format("~d/~d ~w ~w ~w ~w: ~w, $~4f, $~2f in all~n", [I, N, R, Name, Side, L, Said, Counted, S]), flush_output
        ;   Ended = host(St), memberchk(St, [400, 401, 402, 403, 404, 413])
        ->  format(atom(M), 'the host refuses the questions (status ~w): the run ends here', [St]), throw(fb_error(M))
        ;   Tries =< 1
        ->  throw(fb_error('the host gave no answer three times: the run ends here, and goes on when it is started again'))
        ;   fb_rest, Tries1 is Tries - 1, Before1 is Before + Paid,
            fb_unit(Tries1, Before1, u(R, T, Side, L), Out, RowsFile, I/N, Left)
        )
    ;   Open is Left + 1, fb_spent(S), nb_getval('$fb_ledger', _-Lim),
        format("THE LIMIT: $~2f of $~2f are spent or held, and ~d rows are not run. Start again with a higher --limit.~n", [S, Lim, Open]), halt(3)
    ).

%% A row that ends with an error is paid with what it has cost. Where the host gives no
%% count of tokens nobody knows that, so its hold stays in the ledger as it is.
fb_row_broke(E, S0, Id) :-
    (   E = fb_error(M), fb_no_count(M) -> true
    ;   fb_since(S0, D), fb_money(D, U), fb_lost(D, UL), Paid is U + UL, fb_ledger_line(paid, Id, Paid)
    ),
    throw(E).

fb_no_count('the host gives no count of its tokens: the limit in dollars cannot be held, and the run ends here').

%% Ended is row(Pairs), or host(Status) where a question got no answer. A question that was
%% not sent, for it could have passed the row's limit, is no such case: the side goes on
%% without an answer.
%%
%% `first' is the same for both sides: one question was enough, and the open examples are
%% right. Bugyguard mends its facts before the test command too, and says so in `calls' alone.
%% `capped' is how many questions of the row could have a shorter reply than the run's limit,
%% for the money of the row did not hold a longer one.
fb_row(S0, Side, R, T, L, Out, Ended) :-
    get_time(T0), fj_get(T, name, Name), atomic_list_concat([Out, '/', Side, '/', Name, '/r', R, '/', L], Dir), fb_new_dir(Dir),
    atom_concat(Dir, '/log.txt', Log), setenv('REASON_LIVE_LOG', Log),
    ( Side == facts -> fb_facts(T, Dir, Result) ; fb_code(T, L, Dir, Result) ),
    get_time(T1), fb_since(S0, D),
    (   fb_host_failed(T0, St) -> Ended = host(St)
    ;   memberchk(requests-Q, D), Q > 0, memberchk(completion_tokens-0, D), memberchk(lost_requests-0, D)
    ->  fb_no_count(M), throw(fb_error(M))
    ;   Result = result(Pairs, Said), Sec is round((T1 - T0) * 10) / 10, memberchk(model_ms-Ms, D), MSec is round(Ms / 100) / 10,
        ( memberchk(unanswered-U, D), U > 0 -> Cut = @(true) ; Cut = @(false) ),
        findall(K-V, ( member(K, [calls, requests, lost_requests, capped, prompt_tokens, completion_tokens, cache_read_tokens, cache_write_tokens]), memberchk(K-V, D) ), Counts),
        ( memberchk(delivered- @(true), Pairs), memberchk(calls-1, D) -> First = @(true) ; First = @(false) ),
        append([[side-Side, task-Name, repeat-R, lang-L], Pairs, [first-First, not_sent-Cut], Counts, [seconds-Sec, model_seconds-MSec, said-Said]], Ps), Ended = row(Ps)
    ).

fb_since(S0, D) :- reason_live_stats(S1), findall(K-V, ( member(K-V1, S1), memberchk(K-V0, S0), V is V1 - V0 ), D).

%% A reply of status 200 that is no reply of the API (an error in its body, a body cut
%% short) is the host's failure too, and the library rests after it. One with no text is the
%% model's, and it does not.
fb_host_failed(T0, St) :- reason_live_failure(St, At), At >= T0, ( St \== 200 -> true ; catch(reason_live_resting(_), _, fail) ).

fb_rest :-
    (   catch(reason_live_resting(Left), _, fail)
    ->  format(user_error, "no answer from the host: ~d s of rest~n", [Left]), S is Left + 1, fb_sleep(S)
    ;   true
    ).

%% the test does not wait five minutes
fb_sleep(_) :- nb_current('$fb_no_sleep', yes), !, nb_setval('$reason_live_rest', 0).
fb_sleep(S) :- sleep(S).

fb_new_dir(Dir) :-
    codegen_shell_quote(Dir, Q), format(atom(Cmd), 'rm -rf -- ~w && mkdir -p ~w', [Q, Q]),
    (   proc_run(Cmd, 60000, _, 0) -> true
    ;   format(atom(M), 'the directory ~w cannot be made', [Dir]), throw(fb_error(M))
    ).

%% ---- the side `facts' ---------------------------------------------------------------

%% The tool gets the task's text, and the open examples as its test command: it may mend its
%% facts twice after they fail. `delivered' is the tool's own word that its run passed.
fb_facts(T, Dir, result([delivered-DJ, tries-N, langs-json(Ls), reason-Why], Said)) :-
    atom_concat(Dir, '/ws', WS), atom_concat(Dir, '/out', Out), atom_concat(Dir, '/judge', JD), maplist(wp_ensure_dir, [WS, JD]),
    fj_get(T, examples, Open), fj_prepare(WS, public, facts, T, Open),
    fa_task_text(T, Text), fj_get(T, name, Name),
    Opts = [out(Out), write_dir(WS), name(Name), method(derive), targets([python, c, cocolog]),
            target_path(python, 'solution.py'), target_path(c, 'solution.c'), target_path(cocolog, 'solution.pl'),
            test_cmd('sh public.sh python c cocolog'), test_timeout(600000), test_repairs(2), history_file(off), cache(off)],
    (   catch(workflow_prompt_run(Text, Opts, Rep), E, ( format(user_error, "~w: ~q~n", [Name, E]), fail ))
    ->  Rep = wp_report(P, Q, _, _, _, _), ( P == true -> Del = yes, Why = '' ; Del = no, fb_why(Q, Why) )
    ;   Del = no, Why = 'the run raised an error, or failed'
    ),
    atom_concat(Out, '/repairs.json', RF), ( wp_read_json_file(RF, RJ), RJ = json(_) -> wp_json_get(RJ, used, 0, Used) ; Used = 0 ), N is Used + 1,
    forall(( member(L, [python, c, cocolog]), fj_file(L, F) ), fb_copy(WS, JD, F)),
    fj_get(T, hidden, Hidden), fj_prepare(JD, hidden, facts, T, Hidden),
    findall(L-VJ, ( member(L, [python, c, cocolog]), fj_judge(JD, hidden, L, V), fb_verdict_json(V, VJ) ), Ls),
    ( Del == yes -> DJ = @(true) ; DJ = @(false) ),
    findall(S, member(_-json([status-S|_]), Ls), Ss), atomic_list_concat(Ss, '/', ST),
    ( Del == yes -> Said = ST ; atomic_list_concat(['nothing delivered (', ST, ')'], Said) ).

fb_why(Q, Why) :-
    (   member(K, [error, reason]), wp_json_get(Q, K, '', W), W \== '', atom(W) -> Why = W
    ;   member(K, [planned, proof_pass, execution_pass, workspace_pass, test_pass]), wp_json_get(Q, K, @(true), @(false)) -> atomic_list_concat([K, ' is false'], Why)
    ;   Why = 'the run did not pass'
    ).

fb_copy(From, To, F) :-
    atomic_list_concat([From, '/', F], A), atomic_list_concat([To, '/', F], B),
    ( exists_file(A) -> read_file_to_codes(A, Cs), write_file_from_codes(B, Cs) ; true ).

fb_verdict_json(verdict(S, R, T, Said), json([status-S, right-R, total-T|More])) :-
    ( S == right -> More = [] ; atom_length(Said, N), ( N > 1500 -> sub_atom(Said, 0, 1500, _, A) ; A = Said ), More = [output-A] ).

%% ---- the side `code' ----------------------------------------------------------------

%% The model writes the program; where it does not compile, or an open example is not right,
%% the model sees the output and writes it again, twice at most. `delivered' says that the
%% open examples were right in the end.
fb_code(T, Lang, Dir, result([delivered-DJ, tries-N, langs-json([Lang-H1]), before_repair-F1], Said)) :-
    fa_question(Lang, T, Sys, User), fb_tries(1, Lang, T, Dir, Sys, User, N, Del),
    atom_concat(Dir, '/t1', D1), fb_hidden(D1, Lang, T, V1), fb_verdict_json(V1, F1),
    ( N =:= 1 -> H1 = F1, V = V1 ; atomic_list_concat([Dir, '/t', N], DN), fb_hidden(DN, Lang, T, V), fb_verdict_json(V, H1) ),
    ( Del == yes -> DJ = @(true) ; DJ = @(false) ),
    V = verdict(S, _, _, _), ( Del == yes -> Said = S ; atomic_list_concat(['nothing delivered (', S, ')'], Said) ).

fb_tries(I, Lang, T, Dir, Sys, User, N, Del) :-
    atomic_list_concat([Dir, '/t', I], D), wp_ensure_dir(D),
    (   catch(lv_ask(facts_code, Sys, User, Reply), _, fail)
    ->  cb_extract_code(Lang, Reply, Code), fb_program(Lang, Code, Program),
        fj_file(Lang, F), wp_file(D, F, PF), wp_write_atom(PF, Program),
        fj_get(T, examples, Open), fj_prepare(D, public, code, T, Open), fj_judge(D, public, Lang, verdict(St, _, _, Out)),
        (   St == right -> N = I, Del = yes
        ;   I < 3
        ->  fa_again(Lang, T, Code, Out, Sys, User1), I1 is I + 1,
            fb_tries(I1, Lang, T, Dir, Sys, User1, N, Del)
        ;   N = I, Del = no
        )
    ;   N = I, Del = no
    ).

%% the line that the question says is there
fb_program(cocolog, Code, P) :- !, atom_concat(':- set_prolog_flag(double_quotes, string).\n', Code, P).
fb_program(_, Code, Code).

fb_hidden(D, Lang, T, V) :-
    ( exists_directory(D) -> fj_get(T, hidden, Hidden), fj_prepare(D, hidden, code, T, Hidden), fj_judge(D, hidden, Lang, V) ; V = verdict(no_program, 0, 0, '') ).

%% coding/repo/loop.pl -- THE LOOP THE REASONING OWNS (2.30.0;
%% REPOSITORY-PLAN.md, stage 4).
%%
%% One task of Cocolog's NOTDONE.md, done by the reasoning: OpenCode is not
%% used, and the model writes the patch and nothing else. Each step is a row
%% of the knowledge base, loop_row(Task, N, Step, Data), so under `cocolog
%% --embed' a loop stopped at any step goes on from its last row in another
%% process (loop_run/1). A text too long for a row (a reply, a build's log)
%% is a file of the task's keep directory, which the row names. Each row is
%% committed as it is written (zigurat_commit/0): an embedded store commits
%% at a clean halt only, and a loop stopped by a signal lost the rows of
%% its process.
%%
%%     chosen          the task's configuration, the base commit resolved
%%     worktree        a git worktree of the checkout at the base
%%     based           the base built (make, or the modules the
%%                     configuration names) and its costs measured
%%     specified       notdone.pl's specification, measured on the base:
%%                     the acceptance and regression sets
%%     charter         (2.64.0; since 2.80.0 every loop) the project's charter:
%%                     the goal, how it is accepted, the limits (rounds,
%%                     calls, tokens), the owner's constraints, and each of
%%                     PMBOK's ten knowledge areas, applies or not_needed,
%%                     with why; the last step of INITIATING
%%     planned         the places to change (the notes' plan and the item's
%%                     spans, found in the repository model), the change's
%%                     kind, its rules, the cases to run
%%     written         where the task has a kind (kind(K), library(reasoning/
%%                     coding/repo/kinds)), its writers' parts on the base,
%%                     a branch loop/TASK/0 the first attempt begins from;
%%                     the prompt says what they wrote, and their lines are
%%                     the reasoning's in the share (2.31.1)
%%     wbs             (2.63.0; since 2.80.0 every loop) the work breakdown
%%                     structure: the item, its claim blocks, each block's
%%                     kinds of answer (coding/repo/wbs.pl)
%%     plans           (2.64.0) the plans that act: the schedule (rounds,
%%                     calls; the pieces of a cycle, wbs_schedule/6), the
%%                     budget (tokens(T): T over the rounds), the quality
%%                     (the goals, the regression set, the cases, the cost
%%                     limit), the risks (the register risks(File): its
%%                     pieces first, wbs_order/3) and the management plan
%%                     as a text of the keep directory; the last step of
%%                     PLANNING
%%     cycle(N)        (2.63.0) the piece of the breakdown attempt N works
%%                     on: one piece of the last cycle's or of its parent's;
%%                     its repair question names the piece and shows its
%%                     goals alone. Attempt 1 works on the whole item.
%%                     Since 2.64.0, where the open pieces are more than the
%%                     rounds left, more than one piece (the schedule)
%%     focus(N)        the part of the plan attempt N works on, noted
%%                     before its call (loop_focus_seq/6, 2.30.4), of a
%%                     loop with no breakdown (one started before 2.80.0)
%%     patched(N)      (2.65.0, with knowledge(facts): after its rounds, a
%%                     fact an earlier run corrected given again is asked
%%                     about with the correction named, and a raise the
%%                     new facts make that no goal wants is asked about
%%                     before the build; each call held to the calls and
%%                     the tokens)
%%                     (2.67.0) before the repair question, the fault
%%                     finder (coding/repo/fault.pl): the goals run in the
%%                     reasoning's own reference, the facts on the path to
%%                     a wrong answer tried in the meanings their roles
%%                     allow; a change taken, a choice named, and no
%%                     question where the changes fix every goal it names
%%     patched(N)      the model's edits, applied on a branch of their own
%%                     (loop/TASK/N, from the attempt before it), with the
%%                     writer's test file: test/files/SLUG.pl, the
%%                     specification's goals run by both systems; where
%%                     the attempt it begins from built and moved none of
%%                     its part's goals, a probe of that tree first (the
%%                     probe, below; 2.30.7)
%%     built(N)        make where lib/, the root, embed/ or client/ moved;
%%                     a module's build where modules/M/ did
%%     tested(N)       the specification measured again, the regression set
%%                     held, the cases, the costs
%%     checked(N)      (2.63.0) which pieces are done and tested after
%%                     attempt N, from its measure: done, open or broken
%%     controlled(N)   (2.64.0) the tokens and calls used against the
%%                     budget and their forecast for the rounds left, the
%%                     facts attempt N changed, the pieces it broke
%%     accepted(N)     every goal answered as swipl, none of the regression
%%                     set moved, every case green
%%     given_up(Why)   the rounds, the calls or (2.64.0) the tokens ran out
%%                     (the next attempt, costing as the last, would pass
%%                     tokens(T)), or (2.68.0) the model's API refused the
%%                     attempt's calls (model_refused(Status)); the
%%                     attempts stay
%%     documented      the writer: STATUS.md's entry, the item out of
%%                     NOTDONE.md, the version, one commit of the whole
%%     finalized       (2.63.0) the finalizing pieces checked: each rule of
%%                     the plan (the version, bumped where the repository
%%                     has a version rule and nowhere else; STATUS.md;
%%                     NOTDONE.md; ...) done where the commit changed its
%%                     file, and the commit
%%     committed       the branch fast-forwarded to it (and pushed, where
%%                     the configuration says)
%%     lessons         (2.64.0) the lessons learned: each piece under the
%%                     root, the attempt it was done at or open, the cycles
%%                     that worked on it; written into the risk register
%%                     where the configuration names one (open +2, done
%%                     after attempt 1 +1, done at attempt 1 -1)
%%
%% THE PHASES (2.64.0, PMBOK's five process groups; 2.63.0 had three):
%% INITIATING chosen to specified and charter, PLANNING planned, written,
%% wbs and plans, EXECUTING patched and built, MONITORING AND CONTROLLING
%% tested, checked, controlled, cycle and focus, CLOSING accepted or
%% given_up, documented, finalized, committed and lessons (loop_phases/2).
%%
%%     loop_start(+Task, +Options)    a new loop, run to its end or a stop
%%     loop_run(+Task)                go on from the last row
%%     loop_rows(+Task, -Rows)        N-Step-Data, in order
%%     loop_back(+Task, +Step)        the rows after Step's last taken away
%%     loop_stop(+Task, +Step)        the next run stops after Step
%%     loop_measure(+Task, -Measure)  the plan's measure of a loop's rows
%%
%% Options: checkout(Dir), branch(B), base(Commit) (the branch's head),
%% spec_commit(Commit) (whose NOTDONE.md has the item: the base),
%% item(Title), proposals([F-Batch, ...]), work(Dir), keep(Dir), rounds(R)
%% (3), calls(K) (4, the model's calls at most), base_build(make |
%% modules([M, ...])), binary(Path) (where no make runs: the build to
%% run), cases(Cs), slug(S), version(patch | minor), commit(none | local |
%% push), stop_after(Step), cicili(Dir), ziguratip(Dir), consult(File)
%% (the file whose consult is the cost measured), cost_limit(P) (2.51.0:
%% an attempt whose start or consult costs more than P per cent above the
%% base's is not accepted, and the next attempt is told by how much and
%% which functions grew; none by default), seconds(S), tokens(T) (2.64.0:
%% the model's tokens at most; the next attempt is not started where,
%% costing as the last, it would pass T), risks(File) (2.64.0: the risk
%% register, read by plans and written by lessons), and
%% knowledge(facts) (2.36.0, with kind(K)): THE MODEL WRITES NO CODE. Its
%% patched step asks the model facts about swipl's names
%% (coding/repo/knowledge.pl), the knowledge base's answers alone; the
%% reasoning makes the predicate a program of the IR from swipl's own C
%% and the facts (swipl_ir.pl's swipl_program/4), writes it in Cicili
%% (coding/compiler/cicili.pl) and puts it in the module before its
%% dispatcher. An attempt after one that did not pass asks which facts
%% are wrong, showing the goals that still differ. Every line of the
%% change is the reasoning's. Since 2.37.0 swipl's C is read by cicilang
%% where it is built (coding/repo/c_facts.pl), else by c_reader.pl;
%% c_reader(own) keeps c_reader.pl.

:- use_module(library(process)).
:- use_module(library(reasoning/coding/repo/oracle)).
:- use_module(library(reasoning/coding/repo/discover)).
:- use_module(library(reasoning/coding/repo/notdone)).
:- use_module(library(reasoning/coding/repo/kinds)).
:- use_module(library(reasoning/coding/repo/knowledge)).
:- use_module(library(reasoning/coding/repo/c_facts)).
:- use_module(library(reasoning/coding/repo/library_kind)).
:- use_module(library(reasoning/coding/repo/system_kind)).
:- use_module(library(reasoning/coding/repo/tiers)).
:- use_module(library(reasoning/coding/repo/swipl_ir)).
:- use_module(library(reasoning/coding/repo/options)).
:- use_module(library(reasoning/coding/repo/wbs)).
:- use_module(library(reasoning/coding/repo/fault)).
:- use_module(library(reasoning/coding/compiler/cicili)).
:- use_module(library(reasoning/coding/ir/program)).
:- use_module(library(reasoning/live)).

:- dynamic(loop_row/4).

%% ---- the rows ---------------------------------------------------------------

loop_rows(Task, Rows) :-
    findall(N-S-D, loop_row(Task, N, S, D), Rows0),
    msort(Rows0, Rows).

loop_last(Task, N, S, D) :-
    loop_rows(Task, Rows),
    last(Rows, N-S-D).

loop_note(Task, Step, Data) :-
    (   loop_last(Task, N0, _, _) -> N is N0 + 1 ; N = 1 ),
    assertz(loop_row(Task, N, Step, Data)),
    catch(zigurat_commit, _, true),
    loop_say(Task, N, Step, Data).

loop_say(Task, N, Step, Data) :-
    format(atom(A), '~q', [Data]),
    atom_length(A, L),
    (   L > 200 -> sub_atom(A, 0, 200, _, A1), atom_concat(A1, '...', S) ; S = A ),
    format(user_error, "loop ~w ~w ~q: ~w~n", [Task, N, Step, S]).

loop_data(Task, Step, Data) :-
    loop_rows(Task, Rows),
    last(Rows, _) ,
    findall(D, member(_-Step-D, Rows), Ds),
    last(Ds, Data).

%% loop_back(+Task, +Step): the rows after the last row of Step taken
%% away, so that loop_run/1 does the steps after it again
loop_back(Task, Step) :-
    findall(N, ( loop_row(Task, N, S, _), loop_step_is(S, Step) ), Ns),
    last(Ns, N0),
    forall(( loop_row(Task, N, S, D), N > N0 ), retract(loop_row(Task, N, S, D))).

%% loop_stop(+Task, +Step): the next run stops after Step
loop_stop(Task, Step) :-
    loop_config(Task, O0),
    exclude([X]>>(X = stop_after(_)), O0, O1),
    retract(loop_row(Task, N, chosen, _)), !,
    assertz(loop_row(Task, N, chosen, config([stop_after(Step)|O1]))).

loop_config(Task, Options) :-
    loop_data(Task, chosen, config(Options)).

loop_opt(Options, Opt, Default) :-
    (   memberchk(Opt, Options) -> true ; arg(1, Opt, Default) ).

%% ---- the run --------------------------------------------------------------------

loop_start(Task, Options0) :-
    (   loop_row(Task, _, _, _)
    ->  throw(error(loop_exists(Task), _))
    ;   true
    ),
    memberchk(checkout(C), Options0),
    loop_opt(Options0, branch(B), 'reasoning-coding-test'),
    (   memberchk(base(Base0), Options0) -> true ; Base0 = B ),
    loop_git(C, ['rev-parse ', Base0], [Base]),
    exclude([X]>>(X = base(_)), Options0, Options1),
    loop_note(Task, chosen, config([base(Base)|Options1])),
    loop_run(Task).

loop_run(Task) :-
    loop_config(Task, Options),
    loop_last(Task, _, Last, _),
    (   memberchk(stop_after(S), Options), loop_step_is(Last, S)
    ->  loop_unstop(Task, Options),
        format(user_error, "loop ~w: stopped after ~q~n", [Task, Last])
    ;   loop_next(Task, Options, Last, Next),
        (   Next == done
        ->  true
        ;   loop_do(Task, Options, Next),
            loop_run(Task)
        )
    ).

%% a stop is made once: the configuration that runs again goes on
loop_unstop(Task, Options) :-
    exclude([X]>>(X = stop_after(_)), Options, O1),
    retract(loop_row(Task, N, chosen, _)), !,
    assertz(loop_row(Task, N, chosen, config(O1))).

loop_step_is(Step, S) :- ( Step = S -> true ; functor(Step, S, _) ).

loop_next(_, _, chosen, worktree).
loop_next(_, _, worktree, based).
loop_next(_, _, based, specified).
%% (2.80.0) every loop runs as a project: the charter, the breakdown and
%% the plans, a loop whose model writes the code's edits too (through
%% 2.79.0 only one that asks the knowledge base facts)
loop_next(_, _, specified, charter).
loop_next(_, _, charter, planned).
loop_next(_, Options, planned, Next) :-
    (   memberchk(kind(_), Options) -> Next = written ; Next = wbs ).
loop_next(_, _, written, wbs).
loop_next(_, _, wbs, plans).
loop_next(_, _, plans, patched(1)).
loop_next(_, _, cycle(N), patched(N)).
loop_next(_, _, focus(N), patched(N)).
loop_next(Task, _, patched(N), Next) :-
    (   loop_data(Task, patched(N), patch(_, _, _, nothing, _))
    ->  Next = tested(N)
    ;   loop_patch_open(Task, N, _)
    ->  Next = tested(N)
    ;   Next = built(N)
    ).
loop_next(_, _, built(N), tested(N)).
loop_next(Task, _, tested(N), checked(N)) :-
    loop_data(Task, wbs, _), !.
loop_next(Task, Options, tested(N), Next) :-
    loop_after_tested(Task, Options, N, patched, Next).
loop_next(_, _, checked(N), controlled(N)).
loop_next(Task, Options, controlled(N), Next) :-
    loop_after_tested(Task, Options, N, cycle, Next).
loop_next(_, _, accepted(_), documented).
loop_next(_, _, documented, finalized).
loop_next(Task, Options, finalized, Next) :-
    (   loop_opt(Options, commit(Commit), none), Commit \== none
    ->  Next = committed
    ;   loop_closing_end(Task, Next)
    ).
loop_next(Task, _, committed, Next) :- loop_closing_end(Task, Next).
loop_next(Task, _, given_up(_), Next) :- loop_closing_end(Task, Next).
loop_next(_, _, lessons, done).

%% (2.64.0) the lessons close a loop that planned (its plans step)
loop_closing_end(Task, Next) :-
    (   loop_data(Task, plans, _) -> Next = lessons ; Next = done ).

%% after attempt N was tested (and, with a WBS, checked): accepted, given up,
%% or the next attempt, its first step Step(N + 1)
loop_after_tested(Task, Options, N, Step, Next) :-
    loop_data(Task, tested(N), R),
    (   R = results(MF, [], [], Cases, _), loop_measured(MF),
        \+ member(_-red, Cases),
        loop_cost_check(Task, Options, N, ok)
    ->  Next = accepted(N)
    ;   loop_opt(Options, rounds(Rounds), 3),
        loop_opt(Options, calls(Calls), 4),
        loop_calls(Task, Used),
        loop_tokens(Task, UsedT, _),
        %% (2.68.0) the model's API refused the attempt's calls
        (   loop_model_refused(Task, N, St) -> Next = given_up(model_refused(St))
        ;   N >= Rounds -> Next = given_up(rounds(N))
        ;   Used >= Calls -> Next = given_up(calls(Used))
        %% (2.64.0) the cost's stop rule: the next attempt would pass the
        %% tokens the configuration gives; since 2.65.0 where its first
        %% call, at the mean of the calls so far, would (2.64.0: costing as
        %% the last attempt; each call inside it is held to the limit,
        %% loop_call_fits/5)
        ;   memberchk(tokens(TL), Options), number(TL), loop_token_means(Task, PCT, _), UsedT + PCT > TL -> Next = given_up(tokens(UsedT))
        ;   N1 is N + 1, Next =.. [Step, N1]
        )
    ).

%% (2.68.0) THE MODEL'S API REFUSED THE ATTEMPT: its calls brought back no
%% token, and the live client's last failure, since the attempt began, is
%% a refusal (400, 401, 403, 404: a request, a key or a model the API does
%% not take), which no later round can mend. Run L's first try: the API
%% did not know the model's name, the client rested after the first
%% refusal, and the loop ran its three rounds with no answer. A failure
%% that can pass (408, 429, 5xx) is no refusal: the rounds go on.
loop_model_refused(Task, N, Status) :-
    loop_data(Task, patched(N), patch(_, _, _, _, model(K, P, C))),
    K >= 1, P + C =:= 0,
    reason_live_failure(Status, T),
    nb_current('$loop_attempt_t0', T0), number(T0), T >= T0,
    memberchk(Status, [400, 401, 403, 404]).

%% (2.65.0) one more call of the model fits the loop's limits: its calls
%% (Used0 the attempts' before this one, Now this attempt's), and where
%% tokens(T) is set its tokens: the attempts' before this one, this
%% attempt's so far, and one call more at the mean of the calls so far.
%% Run J: a limit held by whole attempts, each costing as the last, stopped
%% the loop before the question that would have named its wrong fact.
loop_call_fits(Task, Options, Used0, Now, Calls) :-
    Used0 + Now < Calls,
    (   memberchk(tokens(T), Options), number(T)
    ->  loop_tokens(Task, UsedT, _),
        loop_attempt_tokens(AT),
        K is Used0 + Now,
        ( K > 0 -> PC is (UsedT + AT) // K ; PC = 0 ),
        UsedT + AT + PC =< T
    ;   true
    ).

%% the model's tokens since the attempt began; and (2.66.0) where
%% tokens(T) is set, the live client's budget: what T leaves after the
%% attempts before this one, each request's max_tokens held to it
%% (reason_live_budget/1), so no call passes T
loop_attempt_tokens_start(Task, Options) :-
    loop_live_tokens(T0),
    nb_setval('$loop_facts_tok0', T0),
    get_time(Now), nb_setval('$loop_attempt_t0', Now),
    (   memberchk(tokens(T), Options), number(T)
    ->  loop_tokens(Task, UsedT, _),
        B is T0 + T - UsedT,
        reason_live_budget(B)
    ;   reason_live_budget(none)
    ).

loop_attempt_tokens(AT) :-
    loop_live_tokens(T1),
    ( nb_current('$loop_facts_tok0', T0) -> true ; T0 = T1 ),
    AT is max(0, T1 - T0).

loop_live_tokens(T) :-
    reason_live_stats(S),
    ( memberchk(prompt_tokens-P, S) -> true ; P = 0 ),
    ( memberchk(completion_tokens-C, S) -> true ; C = 0 ),
    T is P + C.

%% (2.65.0) the mean of the model's tokens a call and an attempt, from the
%% attempts' rows
loop_token_means(Task, PerCall, PerAttempt) :-
    loop_tokens(Task, Used, _),
    loop_calls(Task, Calls),
    findall(N, loop_row(Task, _, patched(N), _), Ns), length(Ns, NA),
    ( Calls > 0 -> PerCall is Used // Calls ; PerCall = 0 ),
    ( NA > 0 -> PerAttempt is Used // NA ; PerAttempt = 0 ).

%% (2.64.0) the model's tokens: Used all the attempts', Last the last
%% attempt's (0 before any)
loop_tokens(Task, Used, Last) :-
    findall(N-T, ( loop_row(Task, _, patched(N), patch(_, _, _, _, model(_, P, C))), T is P + C ), NTs),
    foldl([_-T, S0, S1]>>(S1 is S0 + T), NTs, 0, Used),
    (   last(NTs, _-Last) -> true ; Last = 0 ).

%% (2.63.0) the tree as the last cycle left it (a piece split), else the
%% plans step's (2.64.0: its risky pieces first), else the wbs step's
loop_wbs_tree(Task, Tree) :-
    (   loop_data(Task, cycle(_), _)
    ->  loop_rows(Task, Rows),
        findall(T, member(_-cycle(_)-cycle(_, _, _, T, _), Rows), Ts), last(Ts, Tree)
    ;   loop_data(Task, plans, plans(_, Tree, _, _, _, _))
    ->  true
    ;   loop_data(Task, wbs, wbs(Tree))
    ).

%% the cycles up to attempt N, the last first, Id-Done: attempt 1 the root;
%% a cycle of several pieces (2.64.0) is its first piece's
loop_wbs_history(Task, N, S, Hist) :-
    findall(K-Id, ( between(2, N, K), loop_data(Task, cycle(K), cycle(Id, _, _, _, _)) ), KIs),
    findall(Id-D, ( member(_-Id, KIs), ( memberchk(Id-done, S) -> D = true ; D = false ) ), H0),
    append([['0'-false], H0], H1),
    reverse(H1, Hist).

%% the goal ids of attempt N's pieces, where a cycle chose them: Id and
%% Name the first piece's, Ids the goals of all of them (2.64.0)
loop_cycle_ids(Task, N, Id, Name, Ids) :-
    loop_data(Task, cycle(N), cycle(Id, Name, Ids0, _, schedule(_, Others))), Id \== '0',
    findall(I, ( member(p(_, _, OIs), Others), member(I, OIs) ), Is1),
    append(Ids0, Is1, Ids1), list_to_set(Ids1, Ids).

%% (2.64.0) the sentence of attempt N's question that names its pieces
loop_cycle_sentence(Task, N, Text) :-
    loop_data(Task, cycle(N), cycle(Id, Name, Ids, _, schedule(Left, Others))), Id \== '0',
    length(Ids, NI),
    (   Others == []
    ->  format(atom(Text), '(This attempt works on one piece of the item, `~w` ~w, ~w goals: the goals below are the ones of it that differ.)', [Id, Name, NI])
    ;   findall(P, ( member(p(I, Nm, Is), [p(Id, Name, Ids)|Others]), length(Is, K),
                     format(atom(P), '`~w` ~w (~w goals)', [I, Nm, K]) ), Ps),
        length(Ps, NP),
        atomic_list_concat(Ps, '; ', PT),
        ( Left =:= 1 -> RT = 'this is the last round' ; format(atom(RT), '~w rounds are left', [Left]) ),
        format(atom(Text), '(This attempt works on ~w pieces of the item, as its schedule plans where more pieces are open than rounds are left (~w): ~w. The goals below are the ones of them that differ.)', [NP, RT, PT])
    ).

%% (2.63.0) the loop's rows by phase, each Phase-Steps; since 2.64.0
%% PMBOK's five process groups in their order (wbs_phases/1)
loop_phases(Task, Phases) :-
    loop_rows(Task, Rows),
    findall(P-S, ( member(_-S-_, Rows), wbs_phase(S, P) ), PSs),
    wbs_phases(Ps),
    findall(P-Ss, ( member(P, Ps), findall(S, member(P-S, PSs), Ss) ), Phases).

%% (2.48.0) an attempt whose patch wrote no program and left facts open is
%% not built: its build would fail on the program that is not there, and
%% cost the build's time; its result is unbuilt(File), File the keys that
%% stayed open
loop_patch_open(Task, N, Keys) :-
    loop_data(Task, patched(N), patch(_, 0, Failed, _, _)),
    findall(K, ( member(open(Ks), Failed), member(K, Ks) ), Keys),
    memberchk(open(_), Failed).

%% a result that was measured: built and tested
loop_measured(R) :-
    R \= build_failed(_),
    R \= unbuilt(_).

loop_calls(Task, Used) :-
    findall(K, ( loop_row(Task, _, patched(_), patch(_, _, _, _, model(K, _, _))) ), Ks),
    sum_list(Ks, Used).

%% ---- the steps ------------------------------------------------------------------

loop_do(Task, Options, worktree) :-
    memberchk(checkout(C), Options),
    memberchk(base(Base), Options),
    memberchk(work(W), Options),
    (   exists_directory(W)
    ->  true
    ;   loop_git(C, ['worktree add --detach ''', W, ''' ', Base], _)
    ),
    loop_note(Task, worktree, W).

loop_do(Task, Options, based) :-
    loop_opt(Options, base_build(BB), make),
    loop_build(Options, BB, Out),
    (   Out == ok
    ->  loop_costs(Task, Options, based, Cost),
        loop_note(Task, based, built(BB, Cost))
    ;   throw(error(loop_base_build(Out), _))
    ).

loop_do(Task, Options, specified) :-
    memberchk(checkout(C), Options),
    memberchk(base(Base), Options),
    loop_opt(Options, spec_commit(SC), Base),
    memberchk(item(Item), Options),
    loop_opt(Options, proposals(PFs), []),
    findall(P, ( member(F-B, PFs), notdone_proposals(F, B, Ps), member(P, Ps) ), Props),
    notdone_spec(C, SC, Item, Props, Spec),
    loop_measure_spec(Options, Spec, Facts),
    notdone_sets(Facts, Acc, Reg),
    loop_keep(Task, Options, 'spec.pl', Spec-Facts, File),
    length(Acc, NA), length(Reg, NR),
    loop_note(Task, specified, spec(File, NA, NR, Acc, Reg)).

loop_do(Task, Options, planned) :-
    loop_plan_data(Options, Plan),
    loop_note(Task, planned, Plan).

%% loop_replan(+Task): the plan made again in its own row, the rows after
%% it kept: a loop's attempts go on under the new plan
loop_replan(Task) :-
    loop_config(Task, Options),
    loop_plan_data(Options, Plan),
    retract(loop_row(Task, N, planned, _)), !,
    assertz(loop_row(Task, N, planned, Plan)),
    catch(zigurat_commit, _, true),
    loop_say(Task, N, planned, Plan).

loop_plan_data(Options, plan(Kind, Places, Rules, Cases, Slug, Parts)) :-
    memberchk(checkout(C), Options),
    memberchk(base(Base), Options),
    loop_opt(Options, spec_commit(SC), Base),
    memberchk(item(Item), Options),
    repo_discover(C, Base, Facts),
    nd_lines(C, SC, Lines),
    nd_items(Lines, Items),
    %% an item NOTDONE.md does not list (2.41.0, the general acceptance's
    %% predicates) has no spans and no notes: its places are the kind's
    (   memberchk(item(Item, _, _, _, ISpans, Notes), Items) -> true ; ISpans = [], Notes = '' ),
    loop_plan_lines(Lines, Notes, PLines),
    findall(P-S, ( member(P-L, PLines), nd_spans(L, Ss), member(S, Ss) ), PSpans0),
    findall(S, member(_-S, PSpans0), PSpans),
    findall(S, ( member(S-_, ISpans) ; member(S, PSpans) ), Spans0),
    sort(Spans0, Spans),
    findall(place(F, Name), ( member(S, Spans), loop_place(Facts, S, F, Name),
                              \+ sub_atom(F, 0, _, _, 'test/') ), Places0),
    sort(Places0, Places),
    %% (2.49.0) a kind the options name says the change's kind: a swipl
    %% library carried is library(Name), whose rules ask a lesson
    (   memberchk(kind(library(LName, _)), Options) -> Kind = library(LName) ; loop_kind(Places, Kind) ),
    findall(rule(K, W, What, Ev),
            ( loop_obligation(Kind, K),
              memberchk(rule(K, obligation(W, What), Ev), Facts) ),
            Rules),
    loop_slug(Options, Item, Slug),
    loop_opt(Options, cases(Cases0), []),
    atom_concat('files:', Slug, FileCase),
    (   Kind = library(LN) -> LCases = [lesson(LN)] ; LCases = [] ),
    append(Cases0, [FileCase|LCases], Cases),
    loop_parts(src(C, Base), Facts, PLines, PSpans0, Places, Parts).

%% the parts of the work, in the notes' order: part(Name, Places, Text),
%% Places the place(File, Name) its spans found. A part with italic
%% sub-bullets (the reader's four) is those sub-parts, Name P/Key, each
%% with its own lines and spans and its parent bullet's; a part has a
%% place, or is a sub-part. A reader's or a writer's part whose lines
%% name no place takes its places by its verb (loop_verb_places/6)
loop_parts(Src, Facts, PLines, PSpans, Places, Parts) :-
    findall(P, ( member(P-_, PLines), P \== none ), Ps0),
    loop_uniq(Ps0, Ps1),
    exclude([P]>>( atom(P), memberchk(P/_, Ps1) ), Ps1, Ps),
    findall(part(P, Names, Text),
            ( member(P, Ps),
              ( P = Top/_ -> Own = [P, Top] ; Own = [P] ),
              findall(L, ( member(Q-L, PLines), memberchk(Q, Own) ), Ls),
              atomic_list_concat(Ls, '\n', Text),
              findall(place(F, Name),
                      ( member(Q-S, PSpans), memberchk(Q, Own),
                        loop_place(Facts, S, F, Name),
                        memberchk(place(F, Name), Places) ), Names0),
              sort(Names0, Names1),
              (   Names1 == [], atom(P)
              ->  loop_verb_places(Src, Facts, P, Text, Places, Names)
              ;   Names = Names1
              ),
              once(( Names \== [] ; P = _/_ )) ),
            Parts).

%% the places of a part whose lines name none (the notes' writer: "a
%% postfix branch after the prefix one"): the definitions, in the Cicili
%% files of the plan's places, whose name holds the part's verb and whose
%% code -- a line's text before its comment -- holds a word of the part's,
%% five letters or more. The best by the functions it calls that the
%% plan's places call too (a writer calls the lookups the reader does),
%% then by the words it holds and by how often; two at most
loop_verb_places(src(C, Base), Facts, P, Text, Places, Names) :-
    loop_part_verbs(P, Verbs),
    loop_text_words(Text, Verbs, Words),
    Words \== [],
    findall(F, ( member(place(F, _), Places), sub_atom(F, _, _, 0, '.cicili') ), Fs0),
    sort(Fs0, Fs),
    findall(F-Ls, ( member(F, Fs),
                    format(atom(Args), 'show ~w:~w', [Base, F]),
                    catch(repo_git(C, Args, Ls), _, fail) ), FLs),
    findall(N, member(def(func(N), _, _), Facts), Fns0),
    sort(Fns0, Fns),
    findall(I, ( member(place(F, Name), Places), Name \== file,
                 memberchk(F-Ls, FLs),
                 loop_def_body(Ls, Name, Body),
                 loop_body_names(Body, Fns, Is), member(I, Is) ), Others0),
    sort(Others0, Others),
    findall(Sh-D-T-place(F, Name),
            ( member(F-Ls, FLs),
              member(def(Df, F, _), Facts),
              ( Df = func(Name) ; Df = macro(Name) ),
              once(( member(V, Verbs), sub_atom(Name, _, _, _, V) )),
              loop_def_body(Ls, Name, Body),
              loop_code_words(Body, Words, D-T), D > 0,
              loop_body_names(Body, Fns, Is),
              ord_subtract(Is, [Name], Is1),
              ord_intersection(Is1, Others, Sh0), length(Sh0, Sh) ),
            Scored),
    Scored \== [],
    findall(S, member(S-_, Scored), Ss), msort(Ss, Ss1), last(Ss1, Max),
    findall(Pl, member(Max-Pl, Scored), Best0),
    sort(Best0, Best),
    length(Best, NB), Take is min(NB, 2), length(Names, Take),
    append(Names, _, Best), !.
loop_verb_places(_, _, _, _, _, []).

%% a definition's lines, from its first to the next definition's
loop_def_body(Ls, Name, Body) :-
    loop_def_line(Ls, Name, Start),
    findall(X, ( nth1(K, Ls, X), K >= Start ), Rest),
    loop_until_def(Rest, Body).

%% the functions (of Fns, an ordered set) a body's code names
loop_body_names(Body, Fns, Is) :-
    findall(Code, ( member(L, Body), ( sub_atom(L, B, _, _, ';') -> sub_atom(L, 0, B, _, Code) ; Code = L ) ), Codes),
    atomic_list_concat(Codes, ' ', All),
    atom_codes(All, Cs),
    loop_ident_runs(Cs, Runs),
    findall(W, ( member(R, Runs), atom_codes(W, R) ), Ws0),
    sort(Ws0, Ws),
    ord_intersection(Ws, Fns, Is).

loop_ident_runs([], []).
loop_ident_runs([C|Cs], Runs) :-
    (   loop_ident_code(C)
    ->  loop_ident([C|Cs], R, Rest), Runs = [R|Runs1], loop_ident_runs(Rest, Runs1)
    ;   loop_ident_runs(Cs, Runs)
    ).

loop_ident([C|Cs], [C|R], Rest) :-
    loop_ident_code(C), !,
    loop_ident(Cs, R, Rest).
loop_ident(Cs, [], Cs).

loop_ident_code(C) :-
    (   C >= 0'a, C =< 0'z -> true
    ;   C >= 0'A, C =< 0'Z -> true
    ;   C >= 0'0, C =< 0'9 -> true
    ;   C == 0'_ -> true
    ;   C == 0'-
    ).

loop_part_verbs(read, [read, parse]).
loop_part_verbs(write, [write]).

%% a part's words: its text's runs of letters, five or more, lower case,
%% none that holds a verb
loop_text_words(Text, Verbs, Words) :-
    downcase_atom(Text, T),
    atom_codes(T, Cs),
    loop_letter_runs(Cs, Runs),
    findall(W, ( member(R, Runs), length(R, L), L >= 5, atom_codes(W, R),
                 \+ ( member(V, Verbs), sub_atom(W, _, _, _, V) ) ), Ws),
    sort(Ws, Words).

loop_letter_runs([], []).
loop_letter_runs([C|Cs], Runs) :-
    (   C >= 0'a, C =< 0'z
    ->  loop_letters([C|Cs], R, Rest), Runs = [R|Runs1], loop_letter_runs(Rest, Runs1)
    ;   loop_letter_runs(Cs, Runs)
    ).

loop_letters([C|Cs], [C|R], Rest) :-
    C >= 0'a, C =< 0'z, !,
    loop_letters(Cs, R, Rest).
loop_letters(Cs, [], Cs).

%% how many of the words the code of a body holds, and how many times:
%% D-T, so that of two bodies with as many words the one that names them
%% more is the better
loop_code_words(Body, Words, D-T) :-
    findall(Code, ( member(L, Body), ( sub_atom(L, B, _, _, ';') -> sub_atom(L, 0, B, _, Code0) ; Code0 = L ),
                    downcase_atom(Code0, Code) ), Codes),
    atomic_list_concat(Codes, '\n', All),
    findall(W-N, ( member(W, Words), aggregate_all(count, sub_atom(All, _, _, _, W), N), N > 0 ), WNs),
    length(WNs, D),
    findall(N, member(_-N, WNs), Ns), sum_list(Ns, T).

loop_uniq([], []).
loop_uniq([X|Xs], [X|Ys]) :-
    exclude(==(X), Xs, Xs1),
    loop_uniq(Xs1, Ys).

loop_do(Task, Options, patched(N)) :-
    memberchk(knowledge(facts), Options), memberchk(kind(K), Options), !,
    loop_facts_attempt(Task, Options, N, K).
loop_do(Task, Options, patched(N)) :-
    loop_data(Task, worktree, W),
    loop_data(Task, planned, plan(Kind, Places, Rules, _, Slug, Parts)),
    loop_data(Task, specified, spec(SpecFile, _, _, _, _)),
    loop_read_kept(SpecFile, Spec-_),
    loop_attempt_from(Task, Options, N, From),
    atomic_list_concat(['loop/', Task, '/', N], Branch),
    loop_probe_make(Task, Options, N),
    loop_git(W, ['checkout -q -f -B ', Branch, ' ', From], _),
    (   loop_data(Task, written, _), memberchk(kind(KK), Options), kind_places(KK, W, KPs)
    ->  append(Places, KPs, PlacesK)
    ;   PlacesK = Places
    ),
    loop_attempt_places(Task, Options, From, PlacesK, Places1),
    loop_prompt(Task, Options, N, Kind, Places1, Rules, Parts, Spec, System, User, Focus),
    (   Focus == none -> true ; loop_note(Task, focus(N), Focus) ),
    atomic_list_concat(['# System\n\n', System, '\n\n# User\n\n', User], PromptText),
    loop_keep_text(Task, Options, prompt, N, PromptText, _),
    reason_live_stats(S0),
    (   catch(lv_ask(loop_patch, System, User, Reply), E, (print_message(error, E), fail))
    ->  true
    ;   Reply = ''
    ),
    reason_live_stats(S1),
    loop_stats_delta(S0, S1, Model0),
    loop_stat(S0, S1, cache_hits, Hits),
    loop_asked(Model0, Hits, Model),
    loop_keep_text(Task, Options, patch, N, Reply, ReplyFile),
    loop_blocks(Reply, Blocks),
    loop_apply(W, Blocks, Applied, Failed),
    loop_write_test(W, Slug, Spec, TestFile),
    atom_concat(W, '/', WS),
    atom_concat(WS, TestRel, TestFile),
    sort([TestRel|Applied], Touched),
    findall(['''', F, ''' '], member(F, Touched), Qs0),
    append(Qs0, Qs1), atomic_list_concat(Qs1, Qs),
    loop_git(W, ['add -A -- ', Qs], _),
    loop_git(W, ['diff --cached --name-only'], Changed),
    (   Changed == []
    ->  What = nothing
    ;   loop_git(W, ['-c user.name=reasoning -c user.email=reasoning@localhost commit -q -m ''loop ', Task, ' attempt ', N, ''''], _),
        What = Changed
    ),
    length(Applied, NAp),
    loop_note(Task, patched(N), patch(ReplyFile, NAp, Failed, What, Model)).

%% the places of an attempt: the plan's and the kind's, and the functions
%% the attempt it begins from added (2.31.4: the second live run of stage
%% 5 showed none, and its attempts 4 to 6 each defined the function of
%% attempt 2 again, not seeing it), each once
loop_attempt_places(Task, Options, From, Places0, Places) :-
    memberchk(base(Base), Options),
    (   loop_data(Task, written, _) -> atomic_list_concat(['loop/', Task, '/0'], W0) ; W0 = Base ),
    (   From \== W0, memberchk(checkout(C), Options)
    ->  loop_probe_new(C, W0, From, FNs),
        findall(place(PF, PNm), member(PF-PNm, FNs), APs)
    ;   APs = []
    ),
    append(Places0, APs, Places1),
    list_to_set(Places1, Places).

loop_build_reuse(Task, Options, N, Ks, F) :-
    loop_data(Task, patched(N), patch(_, 0, _, _, _)),
    loop_attempt_from(Task, Options, N, From),
    loop_row(Task, _, built(M), build(Ks, failed(F))), M < N,
    loop_data(Task, patched(M), patch(_, 0, _, _, _)),
    loop_attempt_from(Task, Options, M, From), !.

%% the tree an attempt begins from: the last good attempt's, else the
%% written tree, else the base
loop_attempt_from(Task, Options, N, From) :-
    memberchk(base(Base), Options),
    (   loop_good_attempt(Task, N, K)
    ->  atomic_list_concat(['loop/', Task, '/', K], From)
    ;   loop_data(Task, written, _)
    ->  atomic_list_concat(['loop/', Task, '/0'], From)
    ;   From = Base
    ).

%% an attempt that applied no edit, from a tree an earlier attempt that
%% applied none began from too and whose build failed, takes that failure
%% and builds nothing (2.31.5: four of the third live run's six builds
%% were of the written tree as it stood, each some five minutes)
loop_do(Task, Options, built(N)) :-
    loop_build_reuse(Task, Options, N, Ks, F), !,
    loop_note(Task, built(N), build(Ks, failed(F))).
loop_do(Task, Options, built(N)) :-
    loop_data(Task, worktree, W),
    memberchk(base(Base), Options),
    loop_git(W, ['diff --name-only ', Base, ' HEAD'], Files),
    loop_build_kinds(Files, Kinds),
    (   Kinds == []
    ->  Out = ok
    ;   loop_build(Options, Kinds, Out0),
        (   Out0 == ok -> Out = ok
        ;   loop_keep_text(Task, Options, build, N, Out0, F), Out = failed(F)
        )
    ),
    loop_note(Task, built(N), build(Kinds, Out)).

loop_do(Task, Options, tested(N)) :-
    (   \+ loop_data(Task, built(N), _), loop_patch_open(Task, N, Keys)
    ->  atomic_list_concat(Keys, ', ', KT),
        format(atom(UT), 'not built: the attempt wrote no program; the facts left open: ~w~n', [KT]),
        loop_keep_text(Task, Options, unbuilt, N, UT, F),
        loop_note(Task, tested(N), results(unbuilt(F), unknown, [], [], none))
    ;   loop_data(Task, built(N), build(_, failed(F)))
    ->  loop_note(Task, tested(N), results(build_failed(F), unknown, [], [], none))
    ;   loop_data(Task, specified, spec(SpecFile, _, _, _, Reg0)),
        loop_read_kept(SpecFile, Spec-_),
        loop_measure_spec(Options, Spec, Facts),
        notdone_sets(Facts, Acc, Reg),
        subtract(Reg0, Reg, Broken),
        format(atom(MName), 'measure-~w.pl', [N]),
        loop_keep(Task, Options, MName, Facts, MF),
        loop_data(Task, planned, plan(_, _, _, Cases0, _, _)),
        loop_touched_cases(Task, Options, Extra),
        append(Cases0, Extra, Cases),
        findall(Case-V, ( member(Case, Cases), loop_case(Options, Case, V) ), CaseVs),
        format(atom(CTag), 'tested-~w', [N]),
        loop_costs(Task, Options, CTag, Cost),
        loop_note(Task, tested(N), results(MF, Acc, Broken, CaseVs, Cost))
    ).

loop_do(Task, _, accepted(N)) :-
    loop_note(Task, accepted(N), attempt(N)).

loop_do(Task, _, given_up(Why)) :-
    loop_note(Task, given_up(Why), kept).

%% the kind's writers (2.31.1), on the base, a branch loop/TASK/0 of their
%% own that the first attempt begins from
loop_do(Task, Options, written) :-
    loop_data(Task, worktree, W),
    memberchk(base(Base), Options),
    memberchk(kind(K), Options),
    atomic_list_concat(['loop/', Task, '/0'], Branch),
    loop_git(W, ['checkout -q -f -B ', Branch, ' ', Base], _),
    loop_data(Task, specified, spec(SF, _, _, _, _)),
    loop_read_kept(SF, _-Facts),
    findall(Req, member(required(_, _, Req), Facts), Answers),
    (   memberchk(knowledge(facts), Options) -> KOs = [no_reader] ; KOs = [] ),
    kind_write(K, W, Answers, KOs, Parts),
    findall(F, member(part(_, F, _), Parts), Fs0), sort(Fs0, Fs),
    findall(['''', F, ''' '], member(F, Fs), Qs0), append(Qs0, Qs1), atomic_list_concat(Qs1, Qs),
    (   Fs == [] -> true ; loop_git(W, ['add -- ', Qs], _) ),
    %% a kind that writes all in its attempt (system_kind.pl) writes
    %% nothing here: the step's branch is the base's commit again
    loop_git(W, ['-c user.name=reasoning -c user.email=reasoning@localhost commit -q --allow-empty -m ''loop ', Task, ' written'''], _),
    loop_note(Task, written, written(Parts)).

%% (2.63.0) the work breakdown (coding/repo/wbs.pl; since 2.64.0 in PLANNING):
%% the item's tree from its specification, its goals and their required
%% answers
loop_do(Task, Options, wbs) :-
    memberchk(item(Item), Options),
    loop_data(Task, specified, spec(SF, _, _, _, _)),
    loop_read_kept(SF, spec(_, _, _, Goals)-Facts),
    findall(Id-R, member(required(_, Id, R), Facts), Req),
    wbs_build(Item, spec(Goals, Req), Tree),
    loop_note(Task, wbs, wbs(Tree)).
%% (2.63.0) MONITORING AND CONTROLLING: after each attempt, which pieces are done and tested,
%% from its measure (an attempt that was not built moves none)
loop_do(Task, _, checked(N)) :-
    loop_wbs_tree(Task, Tree),
    loop_data(Task, tested(N), results(R, _, _, _, _)),
    (   loop_measured(R), catch(loop_read_kept(R, Facts), _, fail) -> M = Facts ; M = none ),
    N0 is N - 1,
    (   N0 >= 1, loop_data(Task, checked(N0), checked(S0, _)) -> true ; S0 = [] ),
    wbs_status(Tree, M, S0, S),
    findall(Id, member(Id-done, S), Done),
    loop_note(Task, checked(N), checked(S, Done)).
%% (2.63.0) MONITORING AND CONTROLLING: the piece the next attempt works
%% on, one piece of the last cycle's work or of its parent's; since 2.64.0
%% as many as the schedule needs where more pieces are open under the root
%% than rounds are left (wbs_schedule/6). Its row cycle(Id, Name, Ids,
%% Tree, schedule(Left, Others)), Others p(Id, Name, Ids) the pieces after
%% the first.
loop_do(Task, Options, cycle(N)) :-
    loop_wbs_tree(Task, Tree),
    N0 is N - 1,
    loop_data(Task, checked(N0), checked(S, _)),
    loop_wbs_history(Task, N0, S, Hist),
    loop_opt(Options, rounds(Rounds), 3),
    Left is Rounds - N + 1,
    wbs_schedule(Tree, S, Hist, Left, Tree1, Pieces),
    (   Pieces == []
    ->  Tree1 = node(Id, Name, Ids, _), Others = []
    ;   Pieces = [node(Id, Name, Ids, _)|More],
        findall(p(I, Nm, Is), member(node(I, Nm, Is, _), More), Others)
    ),
    loop_note(Task, cycle(N), cycle(Id, Name, Ids, Tree1, schedule(Left, Others))).

%% (2.64.0) INITIATING ends with the charter: the prompt read as a
%% project's statement. The goal (the item, its acceptance and regression
%% sets), how it is accepted, the limits, the owner's constraints, and
%% each of PMBOK's ten knowledge areas: applies, or not_needed, with why
%% and the step or plan that does it.
loop_do(Task, Options, charter) :-
    memberchk(item(Item), Options),
    loop_data(Task, specified, spec(_, NA, NR, _, _)),
    loop_opt(Options, rounds(R), 3), loop_opt(Options, calls(K), 4),
    loop_opt(Options, tokens(T), none), loop_opt(Options, cost_limit(CL), none),
    loop_opt(Options, cases(Cs), []), loop_opt(Options, commit(Cm), none),
    loop_opt(Options, version(V), patch),
    loop_charter_areas(Options, Areas),
    loop_note(Task, charter, charter(goal(Item, NA, NR), accept(goals(NA), held(NR), cases(Cs), cost_limit(CL)),
                                     limits(rounds(R), calls(K), tokens(T)), constraints(commit(Cm), version(V)), Areas)).

%% the ten knowledge areas, in PMBOK's order, area(Name, applies |
%% not_needed, Why)
loop_charter_areas(Options, Areas) :-
    loop_opt(Options, rounds(R), 3), loop_opt(Options, calls(K), 4),
    loop_opt(Options, tokens(T), none), loop_opt(Options, risks(RF), none),
    format(atom(Sched), '~w rounds: attempt 1 on the whole item, each next one on the pieces its schedule chooses (cycle(N)); more than one piece where more are open than rounds are left', [R]),
    (   number(T)
    ->  format(atom(Cost), '~w calls and ~w tokens at most; the next attempt is not started where, costing as the last, it would pass them (controlled(N))', [K, T])
    ;   format(atom(Cost), '~w calls at most; no token limit is set (tokens(T)), the tokens are counted (controlled(N))', [K])
    ),
    (   RF == none
    ->  Risk = 'no risk register is named (risks(File)): the lessons are kept in the keep directory alone'
    ;   format(atom(Risk), 'the register ~w: its pieces first (plans); the lessons written back into it (lessons)', [RF])
    ),
    Areas = [area(integration, applies, 'the steps, their rows and their order (the rows of the loop); a change of facts is seen at controlled(N), a piece it broke is the next cycle''s first'),
             area(scope, applies, 'the work breakdown (wbs): the item, its claim blocks, each block''s kinds of answer'),
             area(schedule, applies, Sched),
             area(cost, applies, Cost),
             area(quality, applies, 'the specification''s goals answered as swipl''s, the regression set held, the cases green, the cost limit where one is set (tested(N), checked(N))'),
             area(resource, not_needed, 'one model and one build of the checkout, both named by the configuration'),
             area(communications, applies, 'the rows of the loop, the management plan and the lessons in its keep directory, and where it is accepted STATUS.md''s entry and the commit message'),
             area(risk, applies, Risk),
             area(procurement, not_needed, 'the loop buys nothing: the model''s service is given, and its use is held by the calls and the tokens (cost)'),
             area(stakeholder, not_needed, 'the owner''s rules are the repository''s (the plan''s rules, planned) and the configuration''s')].

%% (2.64.0) PLANNING ends with the plans that act: the schedule, the
%% budget, the quality, the risks (the register's pieces first under the
%% root, wbs_order/3), and the management plan as a text of the keep
%% directory (communications). Its row plans(schedule(R, K), Tree,
%% budget(T, PerAttempt), quality(NA, NR, Cases, CostLimit), risks(File,
%% Risks), PlanFile), Risks risk(Id, Name, Score, Note).
loop_do(Task, Options, plans) :-
    loop_data(Task, wbs, wbs(Tree0)),
    memberchk(item(Item), Options),
    loop_opt(Options, rounds(R), 3), loop_opt(Options, calls(K), 4),
    loop_opt(Options, tokens(T), none), loop_opt(Options, risks(RF), none),
    loop_risks_read(RF, Item, Tree0, Risks),
    findall(Nm-Sc, member(risk(_, Nm, Sc, _), Risks), NSs),
    wbs_order(Tree0, NSs, Tree),
    ( number(T) -> PA is T // R ; PA = none ),
    loop_data(Task, specified, spec(_, NA, NR, _, _)),
    loop_opt(Options, cases(Cs), []), loop_opt(Options, cost_limit(CL), none),
    Sched = schedule(R, K), Budget = budget(T, PA), Quality = quality(NA, NR, Cs, CL),
    loop_plan_text(Task, Item, Sched, Tree, Budget, Quality, RF, Risks, Text),
    loop_keep_text(Task, Options, plan, 0, Text, File),
    loop_note(Task, plans, plans(Sched, Tree, Budget, Quality, risks(RF, Risks), File)).

%% the register's risks of the item whose piece is under the root:
%% risk(Id, Name, Score, Note)
loop_risks_read(none, _, _, []) :- !.
loop_risks_read(RF, Item, node(_, _, _, Cs), Risks) :-
    (   catch(loop_read_kept(RF, risks(All)), _, fail) -> true ; All = [] ),
    findall(risk(Id, Nm, Sc, Note), ( member(risk(Item, Nm, Sc, Note), All), member(node(Id, Nm, _, _), Cs) ), Risks).

%% the management plan: the charter, the breakdown, the schedule, the
%% budget, the quality, the risks
loop_plan_text(Task, Item, schedule(R, K), Tree, budget(T, PA), quality(NA, NR, Cs, CL), RF, Risks, Text) :-
    loop_data(Task, charter, charter(_, _, _, constraints(Cm, V), Areas)),
    findall(L, ( member(area(A, S, W), Areas), format(atom(L), '- ~w: ~w. ~w', [A, S, W]) ), ALs),
    atomic_list_concat(ALs, '\n', AT),
    wbs_text(Tree, [], WT),
    (   Risks == []
    ->  RT = '(none)'
    ;   findall(L, ( member(risk(Id, Nm, Sc, Note), Risks), format(atom(L), '- `~w` ~w: score ~w; ~w', [Id, Nm, Sc, Note]) ), RLs),
        atomic_list_concat(RLs, '\n', RT)
    ),
    format(atom(Text),
           '# The management plan of ~w~n~n## The charter~n~nThe goal: ~w goals answered as swipl''s, ~w held. The constraints: ~q, ~q.~n~n## The knowledge areas~n~n~w~n~n## The scope: the work breakdown~n~n~w~n~n## The schedule~n~n~w rounds, ~w calls at most. Attempt 1 works on the whole item; each next one on one piece, or on more where more pieces are open than rounds are left.~n~n## The budget~n~n~w tokens at most, ~w an attempt.~n~n## The quality~n~n~w goals answered as swipl''s, ~w held, the cases ~q, the cost limit ~w.~n~n## The risks~n~nThe register: ~w.~n~n~w~n',
           [Item, NA, NR, Cm, V, AT, WT, R, K, T, PA, NA, NR, Cs, CL, RF, RT]).

%% (2.64.0) MONITORING AND CONTROLLING after each check: the tokens and
%% calls used against the budget, their forecast for the rounds left (since
%% 2.65.0 each at the mean of the attempts so far; 2.64.0: as the last),
%% the facts the attempt changed, the pieces it broke (the next cycle's
%% first). Forecast's state: within, over (the rounds left would pass the
%% tokens), stop (the next attempt's first call would, at the mean of the
%% calls), or no_limit.
loop_do(Task, Options, controlled(N)) :-
    loop_tokens(Task, Used, Last),
    loop_calls(Task, Calls),
    loop_token_means(Task, PC, PA),
    loop_opt(Options, tokens(T), none), loop_opt(Options, calls(K), 4), loop_opt(Options, rounds(R), 3),
    Left is max(0, R - N),
    Forecast is Used + Left * PA,
    (   number(T)
    ->  ( Used + PC > T -> CS = stop ; Forecast > T -> CS = over ; CS = within )
    ;   CS = no_limit
    ),
    loop_facts_changed(Task, N, Changed),
    loop_data(Task, checked(N), checked(S, _)),
    findall(Id, member(Id-broken, S), Broke),
    loop_note(Task, controlled(N), control(tokens(Used, Last, T), calls(Calls, K), forecast(Forecast, CS),
                                           changed(Changed), broke(Broke))).

%% the keys whose facts attempt N gave otherwise than attempt N - 1 (all
%% of attempt 1's)
loop_facts_changed(Task, N, Keys) :-
    (   loop_data(Task, patched(N), patch(F, _, _, _, _)), catch(loop_read_kept(F, Fs), _, fail), is_list(Fs)
    ->  N0 is N - 1,
        (   N0 >= 1, loop_data(Task, patched(N0), patch(F0, _, _, _, _)), catch(loop_read_kept(F0, Fs0), _, fail), is_list(Fs0)
        ->  true
        ;   Fs0 = []
        ),
        findall(K, ( member(fact(K, V), Fs), \+ memberchk(fact(K, V), Fs0) ), Ks0),
        sort(Ks0, Keys)
    ;   Keys = []
    ).

%% (2.64.0) CLOSING: the lessons learned. Each piece under the root: the
%% attempt from which it stayed done, done(K), or open; the cycles that
%% worked on it. Where the configuration names a risk register, each
%% piece's score there moves: open +2, done after attempt 1 +1, done at
%% attempt 1 -1 (none below 0); the register is written again. The
%% lessons are a text of the keep directory too. Since 2.65.0 they hold
%% the facts its cycles corrected (loop_lesson_fixes/3), and the register
%% keeps them: the next run asks again a fact given as an earlier run
%% gave it before its correction (loop_facts_lessons/12).
loop_do(Task, Options, lessons) :-
    memberchk(item(Item), Options),
    loop_wbs_tree(Task, node(_, _, _, Top)),
    loop_rows(Task, Rows),
    findall(N-S, member(_-checked(N)-checked(S, _), Rows), NSs0), msort(NSs0, NSs),
    findall(lesson(Id, Nm, Out, Cy),
            ( member(node(Id, Nm, _, _), Top),
              loop_lesson_outcome(Id, NSs, Out),
              loop_piece_cycles(Task, Id, Cy) ),
            Ls),
    loop_lesson_fix_ids(Task, Item, FIs),
    loop_fixes_checked(Task, FIs, Fixes, NotShown),
    loop_opt(Options, risks(RF), none),
    (   RF == none -> true ; loop_risks_write(RF, Item, Ls, Fixes) ),
    findall(L, ( member(lesson(Id, Nm, Out, Cy), Ls), format(atom(L), '- `~w` ~w: ~w, ~w cycle(s) worked on it', [Id, Nm, Out, Cy]) ), TLs),
    atomic_list_concat(TLs, '\n', TL),
    findall(L, ( member(wrong(_, K, O, Nw), Fixes), format(atom(L), '- `~w`: `~q` corrected to `~q`', [K, O, Nw]) ), FLs),
    ( FLs == [] -> FL = '(none)' ; atomic_list_concat(FLs, '\n', FL) ),
    findall(L, ( member(wrong(_, K, O, Nw), NotShown), format(atom(L), '- `~w`: `~q` corrected to `~q`', [K, O, Nw]) ), NLs),
    (   NLs == [] -> NL = ''
    ;   atomic_list_concat(NLs, '\n', NL0),
        format(atom(NL), '~n~n## The corrections the reference did not show to help~n~nPut back alone in the last facts, each of these moved no goal of its cycle''s pieces in the reasoning''s reference; the register does not keep them.~n~n~w', [NL0])
    ),
    format(atom(Text), '# The lessons of ~w~n~n~w~n~n## The facts the cycles corrected~n~n~w~w~n~nThe risk register: ~w.~n', [Item, TL, FL, NL, RF]),
    loop_keep_text(Task, Options, lessons, 0, Text, File),
    loop_note(Task, lessons, lessons(Ls, Fixes, RF, File)).

%% done(K): done after attempt K and every check after it; else open
loop_lesson_outcome(Id, NSs, Out) :-
    (   last(NSs, _-SL), memberchk(Id-done, SL),
        findall(K, ( member(K-S, NSs), \+ memberchk(Id-done, S) ), NotDone),
        ( NotDone == [] -> K0 = 0 ; max_list(NotDone, K0) ),
        K is K0 + 1
    ->  Out = done(K)
    ;   Out = open
    ).

%% the cycles whose pieces held the piece or were in it
loop_piece_cycles(Task, Id, Cy) :-
    atom_concat(Id, '.', Pre),
    loop_rows(Task, Rows),
    findall(N, ( member(_-cycle(N)-cycle(I, _, _, _, schedule(_, Os)), Rows),
                 ( P = I ; member(p(P, _, _), Os) ),
                 ( P == Id -> true ; sub_atom(P, 0, _, _, Pre) ) ),
            Ns0),
    sort(Ns0, Ns), length(Ns, Cy).

%% (2.65.0) the facts the cycles corrected: a key that attempt K (a
%% cycle's, K >= 2) gave another meaning than attempt K - 1 did, where
%% both were measured and attempt K's pieces had fewer goals that differ
%% after it than before: wrong(Item, Key, Meaning, Corrected)
loop_lesson_fixes(Task, Item, Fixes) :-
    loop_lesson_fix_ids(Task, Item, FIs),
    findall(F, member(F-_, FIs), Fixes0),
    sort(Fixes0, Fixes).

%% (2.69.0) each correction with the goal ids of the cycle that made it:
%% Fix-PIds
loop_lesson_fix_ids(Task, Item, FIs) :-
    loop_rows(Task, Rows),
    findall(wrong(Item, Key, Old, New)-PIds,
            ( member(_-cycle(K)-_, Rows),
              loop_cycle_ids(Task, K, _, _, PIds),
              K0 is K - 1,
              loop_data(Task, tested(K0), results(R0, A0, _, _, _)), loop_measured(R0),
              loop_data(Task, tested(K), results(R1, A1, _, _, _)), loop_measured(R1),
              include([I]>>memberchk(I, PIds), A0, D0), include([I]>>memberchk(I, PIds), A1, D1),
              length(D0, N0), length(D1, N1), N1 < N0,
              loop_data(Task, patched(K0), patch(F0, _, _, _, _)), catch(loop_read_kept(F0, Fs0), _, fail),
              loop_data(Task, patched(K), patch(F1, _, _, _, _)), catch(loop_read_kept(F1, Fs1), _, fail),
              member(fact(Key, New), Fs1), memberchk(fact(Key, Old), Fs0), Old \== New ),
            FIs0),
    sort(FIs0, FIs).

%% (2.69.0) THE CORRECTIONS CHECKED IN THE REFERENCE. Through 2.68.0 a lesson
%% kept every key a better attempt changed, and some were changes that did
%% not help (run J's three besides `aliasThread` and `get_thread`): the next
%% run asked them again. Each is put back alone, its old meaning in the last
%% attempt's facts, and the goals of its cycle's pieces run in the
%% reasoning's reference (fault.pl): a correction under which no such goal
%% moves, each of them answered (none unknown), is not shown to help and
%% the register does not keep it. Where the loop made no program of facts
%% in this process (the option kind's context), every correction is kept.
loop_fixes_checked(Task, FIs, Fixes, NotShown) :-
    (   nb_current('$loop_make_ctx', ctx(Task, Text, CName, Os, PI)),
        findall(K, loop_row(Task, _, patched(K), _), Ks), last(Ks, N),
        loop_data(Task, patched(N), patch(FF, _, _, _, _)), catch(loop_read_kept(FF, Facts), _, fail),
        loop_data(Task, specified, spec(SpecFile, _, _, _, _)),
        loop_read_kept(SpecFile, spec(_, _, _, Goals0)-_)
    ->  findall(g(Id, T), member(g(Id, T, _, _), Goals0), Goals),
        Make = loop_fault_make(Text, CName, Os),
        findall(F-V, ( member(F-PIds, FIs), loop_fix_shown(Make, Facts, Goals, PI, PIds, F, V) ), FVs),
        findall(F, ( member(F-V, FVs), V \== not_shown ), Fixes0),
        findall(F, member(F-not_shown, FVs), NotShown0),
        sort(Fixes0, Fixes), sort(NotShown0, NotShown),
        format(user_error, "loop ~w: the corrections checked: ~q~n", [Task, FVs])
    ;   findall(F, member(F-_, FIs), Fixes0), sort(Fixes0, Fixes), NotShown = []
    ).

%% helped(Moved) where putting the old meaning back moves goals of Ids (or
%% makes no program: helped(unmade)); not_shown where every goal of Ids is
%% answered and none moves; unknown otherwise
loop_fix_shown(Make, Facts, Goals0, PI, Ids, wrong(_, K, Old, _), V) :-
    (   Ids == [] -> Goals = Goals0 ; include([g(I, _)]>>memberchk(I, Ids), Goals0, Goals) ),
    loop_fault_set(Facts, K, Old, FactsR),
    (   Goals == [] -> V = unknown
    ;   \+ call(Make, Facts, _) -> V = unknown
    ;   \+ call(Make, FactsR, _) -> V = helped(unmade)
    ;   call(Make, Facts, P1), call(Make, FactsR, P2),
        fault_goals(P1, PI, Goals, O1), fault_goals(P2, PI, Goals, O2),
        findall(Id, ( member(Id-A, O1), memberchk(Id-B, O2), A \=@= B ), Moved),
        (   Moved \== [] -> V = helped(Moved)
        ;   \+ member(_-unknown, O1) -> V = not_shown
        ;   V = unknown
        )
    ).

%% the register written again: the item's scores moved by its lessons, and
%% (2.65.0) its corrections, each in the place of one of the same key and
%% a meaning like it
loop_risks_write(RF, Item, Ls, Fixes) :-
    (   catch(loop_read_kept(RF, risks(All0)), _, fail) -> true ; All0 = [] ),
    findall(risk(Item, Nm, Sc, Note),
            ( member(lesson(_, Nm, Out, Cy), Ls),
              ( memberchk(risk(Item, Nm, Sc0, _), All0) -> true ; Sc0 = 0 ),
              (   Out == open -> D = 2 ; Out = done(1) -> D = -1 ; D = 1 ),
              Sc is max(0, Sc0 + D), Sc > 0,
              (   Out == open
              ->  format(atom(Note), 'open at the end of the last run (~w cycle(s) on it)', [Cy])
              ;   Out = done(K), format(atom(Note), 'done at attempt ~w of the last run', [K])
              ) ),
            New),
    findall(X, ( member(X, All0),
                 (   X = risk(I, Nm, _, _) -> \+ ( I == Item, member(lesson(_, Nm, _, _), Ls) )
                 ;   X = wrong(I, K, O, _) -> \+ ( I == Item, member(wrong(_, K, O2, _), Fixes), loop_meaning_like(O2, O) )
                 ;   true
                 ) ),
            Kept),
    append([Kept, New, Fixes], All),
    format(atom(A), '~q.~n', [risks(All)]),
    atom_codes(A, Cs),
    write_file_from_codes(RF, Cs).

loop_do(Task, Options, documented) :-
    loop_data(Task, worktree, W),
    memberchk(base(Base), Options),
    loop_last_attempt(Task, N),
    (   memberchk(knowledge(facts), Options)
    ->  loop_git(W, ['diff --numstat ', Base, ' HEAD'], WrittenStat),
        ModelStat0 = []
    ;   loop_data(Task, written, _)
    ->  atomic_list_concat(['loop/', Task, '/0'], W0),
        loop_git(W, ['diff --numstat ', Base, ' ', W0], WrittenStat),
        loop_git(W, ['diff --numstat ', W0, ' HEAD'], ModelStat0)
    ;   WrittenStat = [],
        loop_git(W, ['diff --numstat ', Base, ' HEAD'], ModelStat0)
    ),
    loop_write_docs(Task, Options, W, N, Version, DocFiles),
    findall(['''', F, ''' '], member(F, DocFiles), DQs0),
    append(DQs0, DQs1), atomic_list_concat(DQs1, DQs),
    loop_git(W, ['add -A -- ', DQs], _),
    loop_git(W, ['diff --cached --numstat'], DocStat),
    loop_message(Task, Options, Version, Msg),
    loop_keep_text(Task, Options, message, N, Msg, MsgFile),
    loop_git(W, ['reset -q --soft ', Base], _),
    loop_git(W, ['-c user.name=reasoning -c user.email=reasoning@localhost commit -q -F ''', MsgFile, ''''], _),
    loop_git(W, ['rev-parse HEAD'], [Sha]),
    loop_share(ModelStat0, DocStat, WrittenStat, Share),
    loop_note(Task, documented, docs(Sha, Version, DocFiles, Share)).

%% (2.63.0) FINALIZING: which of the finalizing pieces are done, each a rule
%% of the plan (the version where the repository has one, STATUS.md's
%% entry, the item out of NOTDONE.md, a row of COMPAT.md, a lesson) and
%% the commit: done where the commit changed the rule's file (the version:
%% bumped; a directory's rule, a file under it), not_needed(Why) where the
%% rule's condition does not hold for this change (2.69.0), open where it
%% does and the commit did not change the file. Through 2.68.0 a piece was
%% open wherever its file was not changed, a COMPAT.md row for a change
%% that is swipl's in every way among them.
loop_do(Task, _, finalized) :-
    loop_data(Task, worktree, W),
    loop_config(Task, Options),
    memberchk(base(Base), Options),
    loop_data(Task, documented, docs(Sha, Version, _, _)),
    loop_data(Task, planned, plan(_, _, Rules, _, _, _)),
    loop_git(W, ['diff --name-only ', Base, ' ', Sha], Changed),
    loop_git(W, ['diff --name-status ', Base, ' ', Sha], Status),
    loop_git(W, ['diff -U0 ', Base, ' ', Sha, ' -- modules/'], Hunks),
    findall(piece(K, File, S),
            ( member(rule(K, File, _, _), Rules),
              (   K == version -> ( Version \== none, memberchk(File, Changed) -> S = done ; S = open )
              ;   loop_piece_changed(File, Changed) -> S = done
              ;   loop_piece_unneeded(K, Changed, Status, Hunks, Why) -> S = not_needed(Why)
              ;   S = open
              ) ),
            Ps0),
    ( memberchk(piece(version, _, _), Ps0) -> Ps1 = Ps0 ; Ps1 = [piece(version, none, not_kept)|Ps0] ),
    append(Ps1, [piece(commit, Sha, done)], Pieces),
    loop_note(Task, finalized, finalized(Pieces)).

%% a rule's file changed, or a file under a rule's directory
loop_piece_changed(File, Changed) :-
    (   memberchk(File, Changed) -> true
    ;   sub_atom(File, _, 1, 0, '/'), member(C, Changed), sub_atom(C, 0, _, _, File) -> true
    ).

%% (2.69.0) the rules whose condition this change does not meet. The
%% loop finalizes an accepted attempt alone, which answered every goal as
%% swipl's: a COMPAT.md row is for what is not.
loop_piece_unneeded(compat, _, _, _, 'every goal answered as swipl''s: no row for what is not swipl''s').
loop_piece_unneeded(K, Changed, _, _, 'no file of lib/ changed: no new C builtin') :-
    memberchk(K, [builtin_modes, error_context]),
    \+ loop_changed_under('lib/', Changed).
loop_piece_unneeded(card, Changed, _, _, 'no edit to lib/ or cocolog.cicili') :-
    \+ loop_changed_under('lib/', Changed), \+ memberchk('cocolog.cicili', Changed).
loop_piece_unneeded(K, _, Status, _, 'no new library') :-
    memberchk(K, [new_library, tutorial_run]),
    \+ ( loop_added(Status, P),
         ( sub_atom(P, 0, _, _, 'library/') ; sub_atom(P, 0, _, _, 'modules/'), sub_atom(P, _, _, 0, '.cicili') ) ).
loop_piece_unneeded(new_case_skip, _, Status, _, 'no new case of test/') :-
    \+ ( loop_added(Status, P), sub_atom(P, 0, 5, _, 'test/'), sub_atom(P, 5, _, 0, R),
         \+ sub_atom(R, _, _, _, '/'), sub_atom(R, _, 3, 0, '.pl') ).
loop_piece_unneeded(autoload, _, _, Hunks, 'no new public name in a module''s table') :-
    \+ ( member(H, Hunks), loop_table_row_added(H) ).
loop_piece_unneeded(notdone, Changed, _, _, 'the item is no entry of NOTDONE.md') :-
    \+ memberchk('NOTDONE.md', Changed).
%% (2.79.0) the notes: CLAUDE.md is what a session needs to work (the
%% rule's "what will bite you"; a finding's full story goes in STATUS.md),
%% and the kinds' writers write by the rules it states. A change that adds
%% no file a session must find -- its added files a test, a lesson, a file
%% of swipl's carried, each listed where the repository lists them -- has
%% no note to write; one that adds such a file gets its row in the map of
%% where things are (loop_notes_write/6), and the piece is done.
loop_piece_unneeded(notes, _, Status, _, 'no file added that a session must find: the change''s added files are tests, lessons or swipl''s files carried, each listed where the repository lists them') :-
    \+ ( loop_added(Status, P), loop_found_file(P) ).

%% a file a session must find: not a test, a lesson, a file of swipl's
%% carried (lib/swipl/README.md has its row) or a document of the root
loop_found_file(P) :-
    \+ sub_atom(P, 0, _, _, 'test/'),
    \+ sub_atom(P, 0, _, _, 'tutorials/'),
    \+ sub_atom(P, 0, _, _, 'lib/swipl/'),
    \+ ( file_name_extension(_, md, P), \+ sub_atom(P, _, _, _, '/') ).

loop_changed_under(Dir, Changed) :-
    member(C, Changed), sub_atom(C, 0, _, _, Dir), !.

%% a path git's --name-status says was added
loop_added(Status, P) :-
    member(L, Status), sub_atom(L, 0, 2, _, 'A\t'), sub_atom(L, 2, _, 0, P).

%% an added line of a module's predicate table: ("name" N function)
loop_table_row_added(H) :-
    sub_atom(H, 0, 1, _, '+'), \+ sub_atom(H, 0, 3, _, '+++'),
    atomic_list_concat([_, _, After|_], '"', H),
    sub_atom(After, 0, 1, _, ' '), sub_atom(After, 1, 1, _, D), char_type(D, digit(_)).

loop_do(Task, Options, committed) :-
    memberchk(checkout(C), Options),
    loop_data(Task, documented, docs(Sha, _, _, _)),
    loop_git(C, ['merge -q --ff-only ', Sha], _),
    loop_opt(Options, branch(B), 'reasoning-coding-test'),
    (   memberchk(commit(push), Options)
    ->  loop_git(C, ['push -q https://github.com/saman-pasha/cocolog HEAD:refs/heads/', B], _),
        Pushed = yes
    ;   Pushed = no
    ),
    loop_note(Task, committed, commit(Sha, Pushed)).

%% the last attempt before N whose tree built: a next attempt starts from
%% it, never from a tree that does not build
loop_good_attempt(Task, N, K) :-
    findall(K0, ( loop_row(Task, _, tested(K0), results(R, _, _, _, _)),
                  K0 < N, loop_measured(R) ), Ks),
    last(Ks, K).

loop_last_attempt(Task, N) :-
    findall(K, loop_row(Task, _, accepted(K), _), Ks),
    last(Ks, N).

%% ---- the knowledge step (2.36.0, stage 5's general path, 5h) ---------------------
%%
%% An attempt of a loop with knowledge(facts): on its branch, from the
%% tree the attempt begins from, the facts asked in rounds (each a call of
%% the model, three at most an attempt, within the loop's calls), the
%% program made from swipl's C and the facts, written in Cicili and put in
%% the module, with the test file; its row patch(FactsFile, Written,
%% Failed, What, Model), Written 1 where the program was made, Failed
%% [open(Keys)] where facts were still missing.

loop_facts_attempt(Task, Options, N, library(Name, Src)) :- !,
    loop_library_attempt(Task, Options, N, Name, Src).
loop_facts_attempt(Task, Options, N, system(Ps, Src, Setup)) :- !,
    loop_system_attempt(Task, Options, N, system(Ps, Src, Setup)).
loop_facts_attempt(Task, Options, N, K) :-
    loop_data(Task, worktree, W),
    loop_data(Task, planned, plan(_, _, _, _, Slug, _)),
    loop_data(Task, specified, spec(SpecFile, _, _, _, _)),
    loop_read_kept(SpecFile, Spec-_),
    loop_attempt_from(Task, Options, N, From),
    atomic_list_concat(['loop/', Task, '/', N], Branch),
    loop_git(W, ['checkout -q -f -B ', Branch, ' ', From], _),
    loop_facts_last(Task, N, Facts0),
    nb_setval('$loop_facts_calls', 0),
    loop_attempt_tokens_start(Task, Options),
    reason_live_stats(S0),
    loop_knowledge(Task, Options, N, K, W, Spec, Facts0, Facts, Result),
    reason_live_stats(S1),
    loop_stats_delta(S0, S1, Model0),
    loop_stat(S0, S1, cache_hits, Hits),
    loop_asked(Model0, Hits, Model),
    format(atom(FName), 'facts-~w.pl', [N]),
    loop_keep(Task, Options, FName, Facts, FactsFile),
    (   Result = program(P, _), program_check(P, PEs), PEs \== []
    ->  Written = 0, Failed = [invalid(PEs)], Applied = []
    ;   Result = program(P, _)
    ->  K = option_list(Name/A, M, Pref, _),
        atom_concat(Pref, '_', Prefix),
        kind_sdk_decls(W, Decls),
        findall(SF, member(SF-_, Decls), SNs),
        program_cicili(P, [prefix(Prefix), entry(Pref, Name), sdk(SNs), sdk_decls(Decls)], Text),
        atomic_list_concat(['modules/', M, '/', M, '.cicili'], MF),
        atomic_list_concat([W, '/', MF], MPath),
        read_file_to_codes(MPath, MCs), atom_codes(MT0, MCs),
        kind_program_insert(MT0, Name/A, Text, MT),
        loop_write_file(MPath, MT),
        Written = 1, Failed = [], Applied = [MF]
    ;   Result = open(Keys0, Opens)
    ->  %% (2.46.0) a key whose value is of the wrong type is said too
        loop_facts_unusable_keys(Opens, TKs), append(Keys0, TKs, Keys),
        Written = 0, Failed = [open(Keys)], Applied = []
    ;   Written = 0, Failed = [Result], Applied = []
    ),
    loop_write_test(W, Slug, Spec, TestFile),
    atom_concat(W, '/', WS),
    atom_concat(WS, TestRel, TestFile),
    sort([TestRel|Applied], Touched),
    findall(['''', F, ''' '], member(F, Touched), Qs0),
    append(Qs0, Qs1), atomic_list_concat(Qs1, Qs),
    loop_git(W, ['add -A -- ', Qs], _),
    loop_git(W, ['diff --cached --name-only'], Changed),
    (   Changed == []
    ->  What = nothing
    ;   loop_git(W, ['-c user.name=reasoning -c user.email=reasoning@localhost commit -q -m ''loop ', Task, ' attempt ', N, ''''], _),
        What = Changed
    ),
    loop_note(Task, patched(N), patch(FactsFile, Written, Failed, What, Model)).

%% THE LIBRARY KIND'S ATTEMPT (2.41.0; library_kind.pl): the predicates
%% the library calls that the target lacks are the keys -- those the facts
%% of the last attempt name, and those the build in the worktree lacks --
%% asked in rounds while some are not answered (an attempt after one that
%% built and differs shows the goals that differ); the clauses the facts
%% make go into the builtins' Prolog half between marks. No line of the
%% change is the model's: the library is swipl's own, the clauses the
%% facts', the tables their generators'.
loop_library_attempt(Task, Options, N, Name, Src) :-
    loop_data(Task, worktree, W),
    loop_data(Task, planned, plan(_, _, _, _, Slug, _)),
    loop_data(Task, specified, spec(SpecFile, _, _, _, _)),
    loop_read_kept(SpecFile, Spec-SFacts),
    loop_attempt_from(Task, Options, N, From),
    atomic_list_concat(['loop/', Task, '/', N], Branch),
    loop_git(W, ['checkout -q -f -B ', Branch, ' ', From], _),
    loop_facts_last(Task, N, Facts0),
    nb_setval('$loop_facts_calls', 0),
    loop_attempt_tokens_start(Task, Options),
    reason_live_stats(S0),
    lk_callees(Src, Callees),
    atom_concat(W, '/cocolog', Exe),
    loop_library(Options, Lib),
    lk_missing(Exe, Lib, Callees, Missing00),
    loop_library_missing(W, Exe, Missing00, Missing0, Mods, InLibOpen),
    findall(PI, ( member(fact(K, _), Facts0), catch(term_to_atom(PI, K), _, fail) ), Known),
    append(Known, Missing0, Missing1), sort(Missing1, Missing),
    (   Facts0 \== [], loop_kind_differs(Task, N, Spec, Differs) -> true ; Differs = '' ),
    (   Differs \== '' -> Facts1 = [] ; Facts1 = Facts0 ),
    loop_library_rounds(Task, Options, N, 1, Name, Src, Missing, Differs, Facts1, Facts),
    reason_live_stats(S1),
    loop_stats_delta(S0, S1, Model0),
    loop_stat(S0, S1, cache_hits, Hits),
    loop_asked(Model0, Hits, Model),
    format(atom(FName), 'facts-~w.pl', [N]),
    loop_keep(Task, Options, FName, Facts, FactsFile),
    lk_clauses(Facts, Lines, _),
    findall(K, ( member(PI, Missing), format(atom(K), '~q', [PI]), \+ memberchk(fact(K, _), Facts) ), Open),
    (   Lines \== []
    ->  atomic_list_concat([W, '/lib/builtins.cicili'], BF),
        read_file_to_codes(BF, BCs), atom_codes(BT0, BCs),
        lk_insert(BT0, Name, Lines, BT),
        loop_write_file(BF, BT),
        length(Lines, Written0), Applied0 = ['lib/builtins.cicili']
    ;   Written0 = 0, Applied0 = []
    ),
    lk_autoload_modules(W, Mods, AParts),
    findall(F, member(part(_, F, _), AParts), AFs),
    findall(L, member(part(_, _, L), AParts), ALs), sum_list(ALs, AL),
    Written is Written0 + AL, append(Applied0, AFs, Applied),
    (   Open == [] -> Failed0 = [] ; Failed0 = [open(Open)] ),
    append(Failed0, InLibOpen, Failed),
    loop_write_test(W, Slug, Spec, TestFile),
    %% (2.49.0) the lesson the target's rule asks of a new library, from
    %% the specification, as the test is
    Spec = spec(_, _, _, LGoals),
    lk_lesson(W, Name, Src, LGoals, SFacts, LParts),
    findall(F, member(part(_, F, _), LParts), LFs),
    atom_concat(W, '/', WS),
    atom_concat(WS, TestRel, TestFile),
    append([TestRel|Applied], LFs, Touched0), sort(Touched0, Touched),
    findall(['''', F, ''' '], member(F, Touched), Qs0),
    append(Qs0, Qs1), atomic_list_concat(Qs1, Qs),
    loop_git(W, ['add -A -- ', Qs], _),
    loop_git(W, ['diff --cached --name-only'], Changed),
    (   Changed == []
    ->  What = nothing
    ;   loop_git(W, ['-c user.name=reasoning -c user.email=reasoning@localhost commit -q -m ''loop ', Task, ' attempt ', N, ''''], _),
        What = Changed
    ),
    loop_note(Task, patched(N), patch(FactsFile, Written, Failed, What, Model)).

%% THE SYSTEM KIND'S ATTEMPT (2.42.0; system_kind.pl): swipl's foreign
%% predicates of one state made ONE program of the IR from swipl's C and
%% the API facts (swipl_ir:swipl_system/4), written by the reasoning into
%% the builtins module with their rows, their Prolog and their modes; the
%% test file; no model asked where the API facts cover every part. Since
%% 2.53.0 the parts they leave open are asked of the knowledge base with
%% knowledge(facts), as the option kind's keys are (loop_system_rounds/8);
%% a part still open is said, open(Keys), and nothing is written.
loop_system_attempt(Task, Options, N, Kind) :-
    loop_data(Task, worktree, W),
    loop_data(Task, planned, plan(_, _, _, _, Slug, _)),
    loop_data(Task, specified, spec(SpecFile, _, _, _, _)),
    loop_read_kept(SpecFile, Spec-_),
    loop_attempt_from(Task, Options, N, From),
    atomic_list_concat(['loop/', Task, '/', N], Branch),
    loop_git(W, ['checkout -q -f -B ', Branch, ' ', From], _),
    reason_live_stats(S0),
    %% (2.43.0) each predicate's place by the target's tiers: the builtins
    %% module, or nothing is written
    Kind = system(Ps, _, _),
    loop_system_misplaced(W, Ps, Misplaced),
    loop_facts_last(Task, N, Facts0),
    nb_setval('$loop_facts_calls', 0),
    loop_attempt_tokens_start(Task, Options),
    nb_setval('$loop_facts_hist', []),
    (   Misplaced \== [] -> R = misplaced(Misplaced), Facts = Facts0
    ;   %% (2.78.0) the fault finder first, as the option kind's (2.67.0)
        loop_system_fault_find(Task, Options, N, Kind, Spec, Facts0, FactsF, Fault),
        fault_text(Fault, FT),
        (   loop_fault_all_fixed(Task, N, Fault)
        ->  FactsR = FactsF
        ;   loop_system_repair(Task, Options, N, Kind, Spec, FactsF, FT, FactsR)
        ),
        loop_system_rounds(Task, Options, N, 1, Kind, FactsR, Facts1, R1),
        %% (2.72.0) the lessons of earlier runs, then the check before the
        %% build, as the option kind has them since 2.65.0
        loop_system_lessons(Task, Options, N, Kind, Facts0, Facts1, R1, Facts2, R2),
        loop_system_check(Task, Options, N, Kind, Facts0, Facts2, R2, Facts, R)
    ),
    (   R = program(_, _, _, _)
    ->  sk_write(Kind, R, W, Parts),
        findall(F, member(part(_, F, _), Parts), Fs0), sort(Fs0, Applied),
        findall(L, member(part(_, _, L), Parts), Ls), sum_list(Ls, Written), Failed = []
    ;   R = misplaced(Mis) -> Applied = [], Written = 0, Failed = Mis
    ;   R = open(Missing, _), Applied = [], Written = 0, Failed = [open(Missing)]
    ),
    reason_live_stats(S1),
    %% the client's count as it is where the attempt asked nothing
    %% (loop_asked/3 counts one where an attempt that asks sent one)
    loop_stats_delta(S0, S1, Model0),
    (   nb_getval('$loop_facts_calls', 0) -> Model = Model0
    ;   loop_stat(S0, S1, cache_hits, Hits), loop_asked(Model0, Hits, Model)
    ),
    format(atom(FName), 'facts-~w.pl', [N]),
    loop_keep(Task, Options, FName, Facts, FactsFile),
    loop_write_test(W, Slug, Spec, TestFile),
    atom_concat(W, '/', WS),
    atom_concat(WS, TestRel, TestFile),
    sort([TestRel|Applied], Touched),
    findall(['''', F, ''' '], member(F, Touched), Qs0),
    append(Qs0, Qs1), atomic_list_concat(Qs1, Qs),
    loop_git(W, ['add -A -- ', Qs], _),
    loop_git(W, ['diff --cached --name-only'], Changed),
    (   Changed == []
    ->  What = nothing
    ;   loop_git(W, ['-c user.name=reasoning -c user.email=reasoning@localhost commit -q -m ''loop ', Task, ' attempt ', N, ''''], _),
        What = Changed
    ),
    loop_note(Task, patched(N), patch(FactsFile, Written, Failed, What, Model)).

%% (2.43.0) the binary's no of a library's callees sorted by the target's
%% tiers (tiers.pl): a name tier 1 or the autoloader reaches is no
%% question; one a tier 2 module defines is reached by its module's
%% autoload row (Mods); one a tier 2 library of Prolog defines is said,
%% in_library(PI, Lib), never asked; the rest are the keys
loop_library_missing(W, Exe, Missing00, Missing0, Mods, InLibOpen) :-
    tiers_read(W, 'HEAD', Exe, Ts),
    tiers_sort(Ts, Missing00, Missing0, _, InLib),
    findall(M, ( member(_-where(M, 2, use_module), InLib), member(lib(M, 2, use_module, MF, _), Ts), sub_atom(MF, 0, 8, _, 'modules/') ), Mods0),
    sort(Mods0, Mods),
    findall(in_library(PI, L), ( member(PI-where(L, _, _), InLib), \+ memberchk(L, Mods) ), InLibOpen).

%% (2.53.0) THE SYSTEM KIND'S ROUNDS: the program made from swipl's C,
%% the API facts and the knowledge base's facts; while parts stay open and
%% the loop has knowledge(facts), their keys are asked (a key answered the
%% same way twice is not asked again), three rounds at most, within the
%% loop's calls. The question names the first predicate and its C
%% function, the place the builtins module, and the whole source as the C.
loop_system_rounds(Task, Options, N, R, Kind, Facts0, Facts, Result) :-
    sk_program(Kind, Facts0, R0),
    loop_opt(Options, calls(Calls), 4),
    loop_calls(Task, Used0),
    nb_getval('$loop_facts_calls', Now),
    (   R0 = open(Missing, Opens), memberchk(knowledge(facts), Options),
        loop_facts_to_ask(Missing, Ks), Ks \== [],
        loop_round_ok(R), loop_call_fits(Task, Options, Used0, Now, Calls)
    ->  Kind = system([PI-CName|_], Src, _),
        read_file_to_codes(Src, SCs), atom_codes(CText, SCs),
        swipl_ir_roles(Roles),
        loop_facts_ask_roles(Ks, Roles, Opens, [], KRs, _),
        knowledge_prompt(ask(PI, CName, KRs, CText, builtins, [], ''), Sys, User),
        loop_facts_call(Task, Options, N, R, Sys, User, KRs, New, _),
        loop_facts_note_answers(New),
        (   New == []
        ->  Facts = Facts0, Result = R0
        ;   knowledge_merge(Facts0, New, Facts1),
            R1 is R + 1,
            loop_system_rounds(Task, Options, N, R1, Kind, Facts1, Facts, Result)
        )
    ;   Facts = Facts0, Result = R0
    ).

%% (2.72.0) THE SYSTEM KIND'S LESSONS AND CHECK BEFORE THE BUILD, the
%% option kind's (loop_facts_lessons/12, loop_facts_check/13, 2.65.0): a
%% fact the attempt gave with a meaning the register says an earlier run
%% corrected is asked about at once (round 30, then 31 and 32), and a raise
%% the program makes on a branch that facts new in the attempt decide, which
%% no goal of the specification wants, is asked about before the build
%% (round 20, then 21 and 22) -- each once an attempt, within the loop's
%% calls, with knowledge(facts). The raises are the notes of every function
%% the system translated (swipl_ir_dropped_sys/1); a goal of any of its
%% predicates may want one. Through 2.71.0 only the option kind had them.
loop_system_lessons(Task, Options, N, Kind, Start, Facts0, Result0, Facts, Result) :-
    loop_lessons_due(Options, Start, Facts0, Ls),
    loop_opt(Options, calls(Calls), 4), loop_calls(Task, Used0), nb_getval('$loop_facts_calls', Now),
    (   Ls \== [], memberchk(knowledge(facts), Options),
        loop_call_fits(Task, Options, Used0, Now, Calls)
    ->  loop_system_ask(Kind, Ask),
        knowledge_lessons_prompt(Ask, Facts0, Ls, Sys, User),
        loop_system_keys(Facts0, Keys0),
        loop_facts_call(Task, Options, N, 30, Sys, User, Keys0, New, _),
        loop_facts_note_answers(New),
        (   New == []
        ->  Facts = Facts0, Result = Result0
        ;   knowledge_merge(Facts0, New, Facts1),
            loop_system_rounds(Task, Options, N, 31, Kind, Facts1, Facts, Result)
        )
    ;   Facts = Facts0, Result = Result0
    ).

loop_system_check(Task, Options, N, Kind, Start, Facts0, Result0, Facts, Result) :-
    Kind = system(Ps, _, _),
    (   Result0 = program(_, _, _, _)
    ->  swipl_ir_dropped_sys(Ds),
        findall(PI, member(PI-_, Ps), PIs),
        loop_unwanted_made_in(Task, PIs, Ds, Start, Made)
    ;   Made = []
    ),
    loop_opt(Options, calls(Calls), 4), loop_calls(Task, Used0), nb_getval('$loop_facts_calls', Now),
    (   Made \== [], memberchk(knowledge(facts), Options),
        loop_call_fits(Task, Options, Used0, Now, Calls)
    ->  loop_system_ask(Kind, Ask),
        knowledge_check_prompt(Ask, Facts0, Made, Sys, User),
        loop_system_keys(Facts0, Keys0),
        loop_facts_call(Task, Options, N, 20, Sys, User, Keys0, New, _),
        loop_facts_note_answers(New),
        (   New == []
        ->  Facts = Facts0, Result = Result0
        ;   knowledge_merge(Facts0, New, Facts1),
            loop_system_rounds(Task, Options, N, 21, Kind, Facts1, Facts, Result)
        )
    ;   Facts = Facts0, Result = Result0
    ).

%% the question's head for a system: its first predicate and C function,
%% the builtins module, the whole source as the C
loop_system_ask(system([PI-CName|_], Src, _), ask(PI, CName, [], CText, builtins, [], '')) :-
    read_file_to_codes(Src, SCs), atom_codes(CText, SCs).

loop_system_keys(Facts0, Keys0) :-
    swipl_ir_roles(Roles0),
    findall(Kf-Rs, ( member(fact(Kf, _), Facts0), ( memberchk(Kf-Rs, Roles0) -> true ; Rs = [] ) ), Keys0).

%% (2.78.0) THE FAULT FINDER FOR THE SYSTEM KIND (coding/repo/fault.pl,
%% the option kind's since 2.67.0): the specification's goals run in the
%% reasoning's own reference of the system's program, each goal by its
%% predicate's entry; where a goal answers as the last built attempt did
%% and otherwise than swipl, the facts on the path to that answer (the
%% notes of every function, swipl_ir_dropped_sys/1, and the program's gaps)
%% are tried in the meanings their roles allow. What it finds goes into
%% the system's repair question; where it fixes every goal the question
%% would name, the question is not asked. Through 2.77.0 the system kind
%% had no fault finder.
loop_system_fault_find(Task, Options, N, Kind, Spec, Facts0, Facts, Fault) :-
    Kind = system(_, Src, _),
    (   memberchk(knowledge(facts), Options), Facts0 \== [],
        loop_last_measured(Task, N, M),
        loop_data(Task, tested(M), results(MF, _, _, _, _)), loop_measured(MF),
        catch(loop_read_kept(MF, Meas0), _, fail),
        Spec = spec(_, _, _, Goals0),
        catch(sk_program(Kind, Facts0, R0), _, fail),
        R0 = program(P0, Entries, _, Gaps0),
        program_check(P0, [])
    ->  swipl_ir_dropped_sys(Notes),
        read_file_to_codes(Src, SCs), atom_codes(Text, SCs),
        findall(Nm/Ar-Fn, member(entry(Nm, Ar, Fn), Entries), Es),
        findall(g(Id, T), member(g(Id, T, _, _), Goals0), Goals),
        findall(Id-C-R, ( member(current(_, Id, C), Meas0), memberchk(required(_, Id, R), Meas0) ), Meas),
        swipl_ir_roles(Roles),
        findall(gap(K, G), member(gap(K, G), Gaps0), Gaps),
        fault_goals(P0, entries(Es), Goals, O0),
        findall(Rq-O, ( member(Id-O, O0), memberchk(Id-C-R, Meas), fault_kind(C, CK), fault_same(O, CK),
                        fault_kind(R, Rq), \+ fault_same(O, Rq) ), Wrong),
        fault_suspects(Notes, Gaps, Wrong, [], Keys),
        findall(K-Ms, ( member(K, Keys), memberchk(K-Rs, Roles), fault_candidates(K, Rs, Text, Ms), Ms \== [] ), Sus),
        fault_search(loop_system_fault_make(Kind), Facts0, Goals, Meas, Sus, entries(Es), Fault),
        Fault = fault(Changes, _, _, _),
        foldl([change(K, _, Mn, _), F0, F1]>>loop_fault_set(F0, K, Mn, F1), Changes, Facts0, Facts),
        format(atom(FName), 'fault-~w.pl', [N]),
        loop_keep(Task, Options, FName, Fault, _),
        format(user_error, "loop ~w: the fault finder: ~q~n", [Task, Fault])
    ;   Facts = Facts0, Fault = fault([], [], [], [])
    ).

%% a system's program of the facts, made and checked clean
loop_system_fault_make(Kind, Facts, P) :-
    catch(sk_program(Kind, Facts, R), _, fail),
    R = program(P, _, _, _),
    program_check(P, []).

%% (2.69.0) THE SYSTEM KIND'S REPAIR QUESTION: where the last measured
%% attempt still answered goals otherwise than swipl, the facts that made it
%% and those goals (the cycle's pieces' alone, loop_kind_differs/4), as the
%% option kind asks (knowledge_repair_prompt/6). Through 2.68.0 the system
%% kind asked only the keys still open: a fact given wrong was never asked
%% again, and each next attempt made the same program.
loop_system_repair(Task, Options, N, Kind, Spec, Facts0, Facts) :-
    loop_system_repair(Task, Options, N, Kind, Spec, Facts0, '', Facts).

%% (2.78.0) the same, Extra (what the fault finder found) after the goals
loop_system_repair(Task, Options, N, Kind, Spec, Facts0, Extra, Facts) :-
    loop_opt(Options, calls(Calls), 4),
    loop_calls(Task, Used0),
    nb_getval('$loop_facts_calls', Now),
    (   memberchk(knowledge(facts), Options), Facts0 \== [],
        loop_kind_differs(Task, N, Spec, Differs0),
        atom_concat(Differs0, Extra, Differs),
        loop_call_fits(Task, Options, Used0, Now, Calls)
    ->  Kind = system([PI-CName|_], Src, _),
        read_file_to_codes(Src, SCs), atom_codes(CText, SCs),
        swipl_ir_roles(Roles0),
        knowledge_repair_prompt(ask(PI, CName, [], CText, builtins, [], ''), Facts0, Differs, [], Sys, User),
        findall(Kf-Rs, ( member(fact(Kf, _), Facts0), ( memberchk(Kf-Rs, Roles0) -> true ; Rs = [] ) ), Keys0),
        loop_facts_call(Task, Options, N, 0, Sys, User, Keys0, New, _),
        loop_facts_note_answers(New),
        knowledge_merge(Facts0, New, Facts)
    ;   Facts = Facts0
    ).

%% (2.69.0) the goals the last measured attempt answered otherwise, for the
%% library and system kinds' questions: the cycle's pieces' alone where the
%% schedule chose some, named, as the option kind's question has them since
%% 2.63.0. Through 2.68.0 the two kinds showed every goal that differed.
loop_kind_differs(Task, N, Spec, Differs) :-
    loop_last_measured(Task, N, M), M1 is M + 1,
    (   loop_cycle_ids(Task, N, _, _, PIds), loop_facts_differs(Task, M1, Spec, PIds, T0)
    ->  loop_cycle_sentence(Task, N, PS), format(atom(Differs), '~w~n~n~w', [PS, T0])
    ;   loop_facts_differs(Task, M1, Spec, Differs)
    ).

%% (2.43.0) the system kind's predicates whose place by the tiers is not
%% the builtins module: place(PI, Place)
loop_system_misplaced(W, Ps, Misplaced) :-
    atom_concat(W, '/cocolog', Exe),
    tiers_read(W, 'HEAD', Exe, Ts),
    findall(place(PI, P), ( member(PI-_, Ps), tiers_swipl_module(PI, M), tiers_place(Ts, PI, M, P), P \== builtins ), Misplaced).

%% the rounds: the keys no fact answers yet asked, three rounds at most,
%% within the loop's calls
loop_library_rounds(Task, Options, N, R, Name, Src, Missing, Differs, Facts0, Facts) :-
    findall(PI, ( member(PI, Missing), format(atom(K), '~q', [PI]), \+ memberchk(fact(K, _), Facts0) ), Ask),
    loop_opt(Options, calls(Calls), 4),
    loop_calls(Task, Used0),
    nb_getval('$loop_facts_calls', Now),
    (   Ask \== [], R =< 3, loop_call_fits(Task, Options, Used0, Now, Calls)
    ->  lk_prompt(Name, Src, Ask, Sys, User0),
        (   Differs == '' -> User = User0
        ;   format(atom(User), '~w~n# The goals that still answer otherwise than swipl~n~nThe library carried with the facts of the last attempt still answers these goals otherwise than swipl''s; give every fact again, the wrong ones corrected.~n~n~w~n', [User0, Differs])
        ),
        findall(K, ( member(PI, Ask), format(atom(K), '~q', [PI]) ), Keys),
        loop_facts_call(Task, Options, N, R, Sys, User, Keys, New, _),
        (   New == []
        ->  Facts = Facts0
        ;   knowledge_merge(Facts0, New, Facts1),
            R1 is R + 1,
            loop_library_rounds(Task, Options, N, R1, Name, Src, Missing, Differs, Facts1, Facts)
        )
    ;   Facts = Facts0
    ).

%% the facts the last attempt kept, [] for the first
loop_facts_last(Task, N, Facts) :-
    N1 is N - 1,
    (   N1 >= 1, loop_data(Task, patched(N1), patch(F, _, _, _, _)), catch(loop_read_kept(F, Facts0), _, fail)
    ->  Facts = Facts0
    ;   Facts = []
    ).

%% the predicate from swipl's C and the facts: a repair question where the
%% last attempt was built and answered otherwise than swipl, then the
%% rounds for the keys still missing and those whose fact fits none of
%% their roles (2.38.0), each asked with its roles
loop_knowledge(Task, Options, N, K, W, Spec, Facts0, Facts, Result) :-
    K = option_list(PI, M, _, Srcs),
    PI = Name/_,
    %% (2.47.0) the reasons a fact was refused for, kept for the attempt
    nb_setval('$loop_facts_why', []),
    %% (2.50.0) each key's answers in the attempt, in order
    nb_setval('$loop_facts_hist', []),
    kind_swipl_function(K, Text, CName, Ds),
    option_spec(Srcs, PI, OSpec),
    kind_rows(K, W, Rows),
    kind_sibling_text(K, W, SibText),
    (   \+ memberchk(c_reader(own), Options), c_facts_available([]),
        kind_swipl_unit(K, [], _, Unit)
    ->  Os0 = [unit(Unit), defined(Ds), spec(OSpec), pred(Name), hosts(Rows)]
    ;   Os0 = [defined(Ds), spec(OSpec), pred(Name), hosts(Rows)]
    ),
    %% (2.58.0) what swipl's start-up puts in the tables
    loop_startup(Srcs, Ds, Os0, Os),
    Ask = ask(PI, CName, [], Text, M, Rows, SibText),
    %% (2.69.0) what makes a program of facts, for the lessons' check of
    %% the corrections (loop_fixes_checked/5)
    nb_setval('$loop_make_ctx', ctx(Task, Text, CName, Os, PI)),
    %% (2.62.0) after an attempt that was not built, the repair question of
    %% the last attempt that was
    (   Facts0 \== [], loop_facts_differs_since(Task, N, Spec, Facts0, Differs0)
    ->  %% (2.67.0) the fault finder first: the goals run in the
    %% reasoning's own reference, the facts on the path to a wrong answer
    %% tried in the meanings their roles allow
        loop_fault_find(Task, Options, N, Text, CName, Os, Spec, PI, Facts0, FactsF, Fault),
        fault_text(Fault, FT), atom_concat(Differs0, FT, Differs),
        (   loop_fault_all_fixed(Task, N, Fault)
        ->  Facts1 = FactsF
        ;   loop_facts_repair(Task, Options, N, 0, [], Ask, Text, CName, Os, Spec, PI, Differs, FactsF, Facts1)
        )
    ;   Facts1 = Facts0
    ),
    loop_facts_rounds(Task, Options, N, 1, Ask, Text, CName, Os, Facts1, Facts2, Result2),
    %% (2.65.0) the lessons of earlier runs, then the check before the
    %% build
    loop_facts_lessons(Task, Options, N, Ask, Text, CName, Os, Facts0, Facts2, Result2, Facts3, Result3),
    loop_facts_check(Task, Options, N, Ask, Text, CName, Os, PI, Facts0, Facts3, Result3, Facts, Result).

%% (2.65.0) the rounds' numbers: 1 to 3 the attempt's, 21 and 22 after
%% the check before the build, 31 and 32 after the lessons' question
loop_round_ok(R) :- ( R =< 3 -> true ; between(21, 22, R) -> true ; between(31, 32, R) ).

%% (2.65.0) THE LESSONS OF EARLIER RUNS. Run J: attempt 1 gave aliasThread
%% and get_thread as gaps again, as in run I, though run J's own cycle 2
%% then corrected both. The risk register keeps such corrections,
%% wrong(Item, Key, Meaning, Corrected) (lessons, below); a fact this
%% attempt gave with a meaning an earlier run corrected (the same, or a gap
%% for a gap) is asked about at once, the correction named, once an
%% attempt, within the loop's calls and tokens.
loop_facts_lessons(Task, Options, N, Ask, Text, CName, Os, Start, Facts0, Result0, Facts, Result) :-
    loop_lessons_due(Options, Start, Facts0, Ls),
    loop_opt(Options, calls(Calls), 4), loop_calls(Task, Used0), nb_getval('$loop_facts_calls', Now),
    (   Ls \== [], loop_call_fits(Task, Options, Used0, Now, Calls)
    ->  knowledge_lessons_prompt(Ask, Facts0, Ls, Sys, User),
        swipl_ir_roles(Roles0),
        findall(Kf-Rs, ( member(fact(Kf, _), Facts0), ( memberchk(Kf-Rs, Roles0) -> true ; Rs = [] ) ), Keys0),
        loop_facts_call(Task, Options, N, 30, Sys, User, Keys0, New, _),
        loop_facts_note_answers(New),
        (   New == []
        ->  Facts = Facts0, Result = Result0
        ;   knowledge_merge(Facts0, New, Facts1),
            loop_facts_rounds(Task, Options, N, 31, Ask, Text, CName, Os, Facts1, Facts, Result)
        )
    ;   Facts = Facts0, Result = Result0
    ).

%% the facts given in the attempt (not in Start) with a meaning the
%% register says an earlier run corrected: lesson(Key, Meaning, Old, New)
loop_lessons_due(Options, Start, Facts0, Ls) :-
    memberchk(item(Item), Options),
    loop_opt(Options, risks(RF), none),
    loop_register_wrongs(RF, Item, Wrongs),
    findall(lesson(K, M, Old, New),
            ( member(fact(K, M), Facts0), \+ memberchk(fact(K, M), Start),
              member(wrong(Item, K, Old, New), Wrongs), loop_meaning_like(M, Old), M \== New ),
            Ls0),
    sort(Ls0, Ls).

%% the register's corrections of the item
loop_register_wrongs(none, _, []) :- !.
loop_register_wrongs(RF, Item, Ws) :-
    (   catch(loop_read_kept(RF, risks(All)), _, fail) -> true ; All = [] ),
    findall(wrong(Item, K, O, N), member(wrong(Item, K, O, N), All), Ws).

%% a meaning like one a lesson names: the same, or a gap for a gap
loop_meaning_like(M, M) :- !.
loop_meaning_like(gap(_), gap(_)).

%% (2.65.0) THE CHECK BEFORE THE BUILD. Run J: a repair made two helpers,
%% their keys were answered in the attempt's later rounds, and one of them
%% (`isTextAtom` given value(bool(false))) decided a condition into a
%% raise that no goal of the specification wants; it would have been named
%% only in the next attempt's question. Here, once the rounds are done, a
%% raise the program makes on a branch that facts given in this attempt
%% decide (made(Formals, Key-Meaning pairs), swipl_ir_dropped/1), and that
%% no goal of the specification wants, is asked about at once, once an
%% attempt, within the loop's calls and tokens. A program still open is
%% left to the next attempt.
loop_facts_check(Task, Options, N, Ask, Text, CName, Os, PI, Start, Facts0, Result0, Facts, Result) :-
    (   Result0 \= open(_, _)
    ->  loop_unwanted_made(Task, PI, Start, Made)
    ;   Made = []
    ),
    loop_opt(Options, calls(Calls), 4), loop_calls(Task, Used0), nb_getval('$loop_facts_calls', Now),
    (   Made \== [], loop_call_fits(Task, Options, Used0, Now, Calls)
    ->  knowledge_check_prompt(Ask, Facts0, Made, Sys, User),
        swipl_ir_roles(Roles0),
        findall(Kf-Rs, ( member(fact(Kf, _), Facts0), ( memberchk(Kf-Rs, Roles0) -> true ; Rs = [] ) ), Keys0),
        loop_facts_call(Task, Options, N, 20, Sys, User, Keys0, New, _),
        loop_facts_note_answers(New),
        (   New == []
        ->  Facts = Facts0, Result = Result0
        ;   knowledge_merge(Facts0, New, Facts1),
            loop_facts_rounds(Task, Options, N, 21, Ask, Text, CName, Os, Facts1, Facts, Result)
        )
    ;   Facts = Facts0, Result = Result0
    ).

%% the raises the last program made that facts new in the attempt decide
%% and no goal of the specification wants: made(Formal, Key-Meaning pairs)
loop_unwanted_made(Task, PI, Start, Made) :-
    swipl_ir_dropped(Ds),
    loop_unwanted_made_in(Task, [PI], Ds, Start, Made).

%% (2.72.0) the same of the notes Ds, a goal of any of the predicates PIs
%% wanting a raise
loop_unwanted_made_in(Task, PIs, Ds, Start, Made) :-
    loop_data(Task, specified, spec(SF, _, _, _, _)),
    loop_read_kept(SF, spec(_, _, _, Goals)-SFacts),
    findall(made(S, KMs),
            ( member(made(Ss, KMs), Ds), member(S, Ss),
              once(( member(K-M, KMs), \+ memberchk(fact(K, M), Start) )),
              \+ ( member(required(_, Id, Req), SFacts), catch(term_to_atom(error(W), Req), _, fail),
                   memberchk(g(Id, GT, _, _), Goals), catch(term_to_atom(G, GT), _, fail),
                   member(PI, PIs), loop_formal_fits(S, W, G, PI) ) ),
            Made0),
    sort(Made0, Made).

%% (2.67.0) THE FAULT FINDER (coding/repo/fault.pl). Before the repair
%% question, the specification's goals are run in the reasoning's own
%% reference of the program the facts make; where it answers a goal as the
%% last built attempt did in the target (calibrated) and otherwise than
%% swipl, the facts on the path to that answer are suspects (the notes of
%% a raise kept out or made, the helpers given gaps), and each is tried in
%% the meanings its roles allow. A change that makes targets answer as
%% swipl's and no calibrated goal otherwise is taken, the best each round;
%% equal best meanings are a choice the question names. What it found is
%% kept as fault-N.pl.
loop_fault_find(Task, Options, N, Text, CName, Os, Spec, PI, Facts0, Facts, Fault) :-
    (   loop_last_measured(Task, N, M),
        loop_data(Task, tested(M), results(MF, _, _, _, _)), loop_measured(MF),
        catch(loop_read_kept(MF, Meas0), _, fail),
        Spec = spec(_, _, _, Goals0),
        Make = loop_fault_make(Text, CName, Os),
        call(Make, Facts0, P0)
    ->  findall(g(Id, T), member(g(Id, T, _, _), Goals0), Goals),
        findall(Id-C-R, ( member(current(_, Id, C), Meas0), memberchk(required(_, Id, R), Meas0) ), Meas),
        swipl_ir_dropped(Notes), swipl_ir_roles(Roles),
        (   nb_current('$loop_fault_gaps', Gaps) -> true ; Gaps = [] ),
        fault_goals(P0, PI, Goals, O0),
        findall(Rq-O, ( member(Id-O, O0), memberchk(Id-C-R, Meas), fault_kind(C, CK), fault_same(O, CK),
                        fault_kind(R, Rq), \+ fault_same(O, Rq) ), Wrong),
        fault_suspects(Notes, Gaps, Wrong, [], Keys),
        findall(K-Ms, ( member(K, Keys), memberchk(K-Rs, Roles), fault_candidates(K, Rs, Text, Ms), Ms \== [] ), Sus),
        %% (2.69.0) the keys a candidate's facts leave open, with their meanings
        fault_search(Make, loop_fault_opened(Text, CName, Os), Facts0, Goals, Meas, Sus, PI, Fault),
        Fault = fault(Changes, _, _, _),
        foldl([change(K, _, Mn, _), F0, F1]>>loop_fault_set(F0, K, Mn, F1), Changes, Facts0, Facts),
        format(atom(FName), 'fault-~w.pl', [N]),
        loop_keep(Task, Options, FName, Fault, _),
        format(user_error, "loop ~w: the fault finder: ~q~n", [Task, Fault])
    ;   Facts = Facts0, Fault = fault([], [], [], [])
    ).

%% (2.69.0) a key the facts leave open, with the meanings its roles allow:
%% one not given, or one whose fact the new program reads where it fits no
%% role (run L's attempt 2: `isTextAtom' given none, which a test of
%% `symbol_thread_handle' called as a function)
loop_fault_opened(Text, CName, Os, Facts, K-Ms) :-
    catch(swipl_program(Text, CName, [facts(Facts), binds(check)|Os], R), _, fail),
    R = open(Missing, Opens),
    %% the roles as this translation noted them: a key it met first has
    %% none in a table read before it
    swipl_ir_roles(Roles),
    loop_facts_unusable_keys(Opens, TKs),
    append(Missing, TKs, Ks0), list_to_set(Ks0, Ks),
    member(K, Ks), memberchk(K-Rs, Roles),
    fault_candidates(K, Rs, Text, Ms), Ms \== [].

%% a program of the facts, made and checked clean; its gaps kept
loop_fault_make(Text, CName, Os, Facts, P) :-
    catch(swipl_program(Text, CName, [facts(Facts), binds(check)|Os], R), _, fail),
    R = program(P, Gaps),
    nb_setval('$loop_fault_gaps', Gaps),
    program_check(P, []).

loop_fault_set(Facts0, K, M, Facts) :-
    (   memberchk(fact(K, _), Facts0)
    ->  maplist([F0, F]>>( F0 = fact(K, _) -> F = fact(K, M) ; F = F0 ), Facts0, Facts)
    ;   append(Facts0, [fact(K, M)], Facts)
    ).

%% the fault finder fixed, in the reference, every goal the attempt's
%% question would name (the cycle's pieces' goals that differ): no
%% question is asked
loop_fault_all_fixed(Task, N, fault(Changes, _, Fixed, _)) :-
    Changes \== [],
    loop_last_measured(Task, N, M),
    loop_data(Task, tested(M), results(_, Acc0, Broken0, _, _)),
    ( Broken0 == unknown -> Broken = [] ; Broken = Broken0 ),
    append(Acc0, Broken, Ids0),
    (   loop_cycle_ids(Task, N, _, _, PIds) -> include([I]>>memberchk(I, PIds), Ids0, Ids) ; Ids = Ids0 ),
    Ids \== [],
    forall(member(I, Ids), memberchk(I, Fixed)).

%% (2.58.0) the start-up's entries of the tables (swipl_startup_entries/3),
%% read from swipl's start-up and the task's sources: startup(Entries) in
%% the translation's options where there are any
loop_startup(Srcs, Ds, Os0, Os) :-
    swipl_startup_texts(STs),
    findall(T, ( member(S, Srcs), catch(read_file_to_codes(S, Cs), _, fail), atom_codes(T, Cs) ), Ts),
    append(STs, Ts, All),
    swipl_startup_entries(All, Ds, Es),
    %% (2.66.0) the values the API knows an entry starts with
    swipl_startup_values(All, Ds, Vs),
    (   Es == [] -> Os = Os0
    ;   Vs == [] -> append(Os0, [startup(Es)], Os)
    ;   append(Os0, [startup(Es), startup_values(Vs)], Os)
    ).

%% the repair question: the facts that made the last build, the goals it
%% still answers otherwise, and (2.47.0) the facts that keep out a raise
%% those goals want. The facts' keys go with the roles a translation of
%% them meets: a corrected fact that fits none is refused (2.38.0).
%% (2.47.0) A repair can uncover the next fact that keeps a raise out (a
%% helper made a helper, its own condition a table given `none'): the
%% program is made again from the repaired facts, and while facts keep out
%% a wanted raise that no question of the attempt named as they stand, the
%% question is asked again, twice more at most, within the loop's calls.
%% R is the question's number (0 the first; its files facts-prompt-1R-N),
%% Asked the Key-Meaning pairs the questions named.
loop_facts_repair(Task, Options, N, R, Asked, Ask, Text, CName, Os, Spec, PI, Differs, Facts0, Facts) :-
    catch(swipl_program(Text, CName, [facts(Facts0)|Os], RP), _, RP = none),
    swipl_ir_roles(Roles0),
    loop_facts_dropped(Task, N, Spec, PI, Text, Os, RP, Drops0),
    (   R =:= 0 -> Drops = Drops0
    ;   loop_drops_new(Drops0, Asked, Drops)
    ),
    loop_opt(Options, calls(Calls), 4),
    loop_calls(Task, Used0),
    nb_getval('$loop_facts_calls', Now),
    (   ( R =:= 0 ; Drops \== [] ), R =< 2, loop_call_fits(Task, Options, Used0, Now, Calls)
    ->  knowledge_repair_prompt(Ask, Facts0, Differs, Drops, Sys, User),
        findall(Kf-Rs, ( member(fact(Kf, _), Facts0), ( memberchk(Kf-Rs, Roles0) -> true ; Rs = [] ) ), Keys0),
        ( R =:= 0 -> PR = 0 ; PR is 10 + R ),
        loop_facts_call(Task, Options, N, PR, Sys, User, Keys0, New, _),
        loop_facts_note_answers(New),
        knowledge_merge(Facts0, New, Facts1),
        findall(K-M, ( member(D, Drops), D =.. [_, _, KMs], member(K-M, KMs) ), Named),
        append(Asked, Named, Asked1),
        (   New == [] -> Facts = Facts1
        ;   R1 is R + 1,
            loop_facts_repair(Task, Options, N, R1, Asked1, Ask, Text, CName, Os, Spec, PI, Differs, Facts1, Facts)
        )
    ;   Facts = Facts0
    ).

%% the notes of facts that keep out a raise that no earlier question of
%% the attempt named as they stand
loop_drops_new(Drops0, Asked, Drops) :-
    findall(D, ( member(D, Drops0), D =.. [_, _, KMs], \+ forall(member(KM, KMs), memberchk(KM, Asked)) ), Drops).

%% (2.47.0) the raises of swipl's C that the facts decided away
%% (swipl_ir_dropped/1) and that a goal the last attempt still answered
%% otherwise wants: drop(Formal, Key-Meaning pairs), the facts of the
%% condition that keeps the raise out. A formal's culprit arg(I) is the
%% I-th argument of the goal's call of the predicate. A helper the facts
%% call a gap keeps out what its own C raises (swipl_raises/4): its fact
%% is named the same way.
loop_facts_dropped(Task, N, Spec, PI, Text, Os, RP, Drops) :-
    (   loop_last_measured(Task, N, N1),
        loop_data(Task, tested(N1), results(R, Acc0, Broken0, _, _)), loop_measured(R)
    ->  ( Broken0 == unknown -> Broken = [] ; Broken = Broken0 ),
        append(Acc0, Broken, Ids1),
        %% (2.63.0) the cycle's piece
        (   loop_cycle_ids(Task, N, _, _, PIds), include([I]>>memberchk(I, PIds), Ids1, Ids2), Ids2 \== [] -> Ids = Ids2 ; Ids = Ids1 ),
        Spec = spec(_, _, _, Goals),
        loop_known_measure(Task, Acc0, Facts),
        swipl_ir_dropped(Ds0),
        loop_gap_raises(Text, Os, RP, GDs),
        append(Ds0, GDs, Ds),
        loop_drops_wanted(Ds, Ids, Facts, Goals, PI, Drops1),
        loop_made_unwanted(Ds, Ids, Facts, Goals, PI, Drops2),
        append(Drops1, Drops2, Drops)
    ;   Drops = []
    ).

%% each key asked in a round with its roles and its reasons: Ks the keys,
%% Roles the translation's, Opens its open parts, Why0 the reasons earlier
%% rounds of the attempt refused a fact for (Key-Reason), Why1 those and
%% this round's. A reason is typed(Type, Value) (2.46.0: a value of the
%% wrong type) or refused(Meaning) (2.47.0: a fact that gives no value
%% where swipl's C reads one), kept where the key is asked again as missing
%% after its fact was dropped.
loop_facts_ask_roles(Ks, Roles, Opens, Why0, KRs, Why1) :-
    findall(K-Rs,
            ( member(K, Ks),
              ( memberchk(K-Rs0, Roles) -> true ; Rs0 = [] ),
              findall(typed(TT, TE), ( member(open(_, type, Ns), Opens), memberchk(K, Ns), member(TT-TE, Ns) ), Ts),
              findall(refused(GM), ( member(open(_, fact, Ns), Opens), memberchk(K, Ns), member(given(GM), Ns) ), Us),
              findall(X, member(K-X, Why0), Ws),
              append([Rs0, Ts, Us, Ws], Rs1), list_to_set(Rs1, Rs) ),
            KRs),
    findall(K-X, ( member(K-Rs, KRs), member(X, Rs), ( X = typed(_, _) ; X = refused(_) ) ), New),
    append(Why0, New, Why2), list_to_set(Why2, Why1).

%% the helpers of swipl's C a program's facts call gaps, with the formals
%% each raises: dropped(Formals, [Helper-gap(Why)])
loop_gap_raises(Text, Os, RP, GDs) :-
    (   RP = program(_, Gaps) -> true ; Gaps = [] ),
    (   memberchk(defined(D), Os) -> COs = [defined(D)] ; COs = [] ),
    findall(dropped(Fs, [K-gap(W)]),
            ( member(gap(K, W), Gaps), atom(K),
              catch(swipl_raises(Text, K, COs, Fs), _, fail), Fs \== [] ),
            GDs).

%% the notes whose raise a goal of Ids wants, its required answer
%% error(W) in the measure's Facts, its text in Goals
loop_drops_wanted(Ds, Ids, Facts, Goals, PI, Drops) :-
    findall(drop(S, KMs),
            ( member(dropped(Ss, KMs), Ds), member(S, Ss), member(Id, Ids),
              memberchk(required(_, Id, Req), Facts), catch(term_to_atom(error(W), Req), _, fail),
              memberchk(g(Id, GT, _, _), Goals), catch(term_to_atom(G, GT), _, fail),
              loop_formal_fits(S, W, G, PI) ),
            Drops0),
    sort(Drops0, Drops).

%% (2.59.0) the notes of a branch a gap decides into whose raise a goal of
%% Ids gets where swipl's answer is no such raise: made(Formal, the gap
%% facts), its current answer error(W) in the measure's Facts
loop_made_unwanted(Ds, Ids, Facts, Goals, PI, Made) :-
    findall(made(S, KMs),
            ( member(made(Ss, KMs), Ds), member(S, Ss), member(Id, Ids),
              memberchk(current(_, Id, Cur), Facts), catch(term_to_atom(error(W), Cur), _, fail),
              memberchk(g(Id, GT, _, _), Goals), catch(term_to_atom(G, GT), _, fail),
              loop_formal_fits(S, W, G, PI),
              memberchk(required(_, Id, Req), Facts),
              \+ ( catch(term_to_atom(error(W2), Req), _, fail), loop_formal_fits(S, W2, G, PI) ) ),
            Made0),
    sort(Made0, Made).

%% a raise's shape fits the error a goal wants: its name and arity, each
%% argument `_', the same atom, or arg(I), the I-th argument of a call of
%% the predicate in the goal
loop_formal_fits(S, W, _, _) :- atom(S), !, S == W.
loop_formal_fits(S, W, G, Name/Arity) :-
    compound(S), compound(W),
    S =.. [F|SAs], W =.. [F|WAs], length(SAs, L), length(WAs, L),
    findall(C, ( loop_sub_term(G, C), compound(C), functor(C, Name, Arity) ), Cs),
    forall(nth1(J, SAs, SA),
           (   SA == '_' -> true
           ;   nonvar(SA), SA = arg(I) -> nth1(J, WAs, WA), once(( member(C, Cs), arg(I, C, CA), CA == WA ))
           ;   nth1(J, WAs, WA), SA == WA
           )).

loop_sub_term(T, T).
loop_sub_term(T, S) :- compound(T), T =.. [_|As], member(A, As), loop_sub_term(A, S).

loop_facts_rounds(Task, Options, N, R, Ask, Text, CName, Os, Facts0, Facts, Result) :-
    catch(swipl_program(Text, CName, [facts(Facts0), binds(check)|Os], R0), E, R0 = error(E)),
    loop_opt(Options, calls(Calls), 4),
    loop_calls(Task, Used0),
    nb_getval('$loop_facts_calls', Now),
    (   R0 = open(Missing, Opens)
    ->  swipl_ir_roles(Roles), loop_facts_misfit(Facts0, Roles, Misfit),
        %% an argument swipl's C binds and the facts leave unbound: the
        %% helpers it is bound through and the sibling's head asked again
        findall(K, ( member(open(_, unbound, [_|Via]), Opens), ( member(K, Via) ; K = sibling ) ), UKs),
        %% (2.46.0) a key whose value fact made the wrong type: asked again
        loop_facts_unusable_keys(Opens, TKs),
        append([Missing, Misfit, UKs, TKs], Ks0),
        append(Misfit, TKs, Drop),
        loop_facts_to_ask(Ks0, Ks)
    ;   Ks = [], Drop = []
    ),
    (   Ks \== [], loop_round_ok(R), loop_call_fits(Task, Options, Used0, Now, Calls)
    ->  Ask = ask(PI, CName, _, CT, M, Rows, Sib),
        ( nb_current('$loop_facts_why', Wh0) -> true ; Wh0 = [] ),
        loop_facts_ask_roles(Ks, Roles, Opens, Wh0, KRs, Wh1),
        nb_setval('$loop_facts_why', Wh1),
        exclude([fact(K, _)]>>memberchk(K, Drop), Facts0, Kept),
        knowledge_prompt(ask(PI, CName, KRs, CT, M, Rows, Sib), Sys, User),
        loop_facts_call(Task, Options, N, R, Sys, User, KRs, New, _),
        loop_facts_note_answers(New),
        %% (2.60.0) a fact refused for its roles: its key asked again, the
        %% fact named (2.59.0's fourth live run: `isTextAtom' given none,
        %% where a call is a test, and the rounds stopped there)
        knowledge_misfits(Mis),
        findall(MK-misfit(MM), member(MK-MM, Mis), MWs),
        ( nb_current('$loop_facts_why', Wh2) -> true ; Wh2 = [] ),
        append(Wh2, MWs, Wh3), list_to_set(Wh3, Wh4), nb_setval('$loop_facts_why', Wh4),
        (   New == [], Mis == []
        ->  Facts = Facts0, loop_facts_settle(R0, Text, CName, Os, Facts0, Result)
        ;   New == []
        ->  R1 is R + 1,
            loop_facts_rounds(Task, Options, N, R1, Ask, Text, CName, Os, Facts0, Facts, Result)
        ;   loop_facts_keep_sibling(Ks, Kept, New, New1),
            knowledge_merge(Kept, New1, Facts1),
            R1 is R + 1,
            loop_facts_rounds(Task, Options, N, R1, Ask, Text, CName, Os, Facts1, Facts, Result)
        )
    ;   Facts = Facts0, loop_facts_settle(R0, Text, CName, Os, Facts0, Result)
    ).

%% (2.50.0) the keys a round asks: a key the model answered the same way
%% the last two times is not asked a third time: its answer stands, and
%% the part stays open
loop_facts_to_ask(Ks0, Ks) :-
    sort(Ks0, Ks1),
    ( nb_current('$loop_facts_hist', Hist) -> true ; Hist = [] ),
    loop_facts_repeated(Ks1, Hist, Ks, _).

%% (2.50.0) a `sibling' fact the model gave where the round did not ask
%% for it does not take the place of one the facts hold: in the knowledge
%% step's live run the sibling changed between rounds (the predicate's own
%% Id, then a fresh variable) and each round's took the place of the
%% last. One given unasked where the facts hold none is taken: it saves
%% the round that would ask it.
loop_facts_keep_sibling(Ks, Kept, New0, New) :-
    (   \+ memberchk(sibling, Ks), memberchk(fact(sibling, _), Kept)
    ->  exclude([fact(K, _)]>>(K == sibling), New0, New)
    ;   New = New0
    ).

%% (2.50.0) the keys to ask, less those the model answered the same way the
%% last two times it was asked (Hist, Key-[Answer, ...] newest first):
%% Repeated, kept as answered. In the knowledge step's live run a fact
%% refused twice for the same answer was asked a third time, and the
%% third answer was the same.
loop_facts_repeated(Ks0, Hist, Ks, Repeated) :-
    partition([K]>>( memberchk(K-[A, B|_], Hist), A =@= B ), Ks0, Repeated, Ks).

%% each answer a call gave, put first in its key's history
loop_facts_note_answers(New) :-
    ( nb_current('$loop_facts_hist', H0) -> true ; H0 = [] ),
    foldl(loop_facts_note_answer, New, H0, H),
    nb_setval('$loop_facts_hist', H).

loop_facts_note_answer(fact(K, M), H0, [K-[M|Ms]|H1]) :-
    (   selectchk(K-Ms, H0, H1) -> true ; Ms = [], H1 = H0 ).

%% (2.46.0) the keys a translation open for a type names: a value fact of
%% the wrong type for where swipl's C reads it (swipl_ir:si_note_open/5);
%% (2.47.0) and those open for a fact that gives no value where swipl's C
%% reads one
loop_facts_unusable_keys(Opens, Keys) :-
    findall(K, ( member(open(_, W, Ns), Opens), memberchk(W, [type, fact]), member(K, Ns), atom(K) ), Ks0),
    sort(Ks0, Keys).

%% where nothing more is asked and only arguments left unbound keep the
%% program open, the program as the facts make it: the goals measure it
loop_facts_settle(open(_, Opens), Text, CName, Os, Facts, Result) :-
    Opens \== [], forall(member(O, Opens), O = open(_, unbound, _)), !,
    catch(swipl_program(Text, CName, [facts(Facts)|Os], Result), E, Result = error(E)).
loop_facts_settle(R, _, _, _, _, R).

%% the keys whose fact fits none of the meanings where the translation
%% read them (2.38.0): asked again, with their roles
loop_facts_misfit(Facts, Roles, Keys) :-
    findall(K, ( member(fact(K, M), Facts), K \== sibling, memberchk(K-Rs, Roles),
                 \+ forall(member(R, Rs), swipl_role_fits(R, M)) ), Keys0),
    sort(Keys0, Keys).

%% one call of the model, its prompt and reply kept, its reply read as facts
loop_facts_call(Task, Options, N, R, Sys, User, Keys, New, Refused) :-
    format(atom(PN), 'facts-prompt-~w', [R]),
    atomic_list_concat(['# System\n\n', Sys, '\n\n# User\n\n', User], PT),
    loop_keep_text(Task, Options, PN, N, PT, _),
    (   catch(lv_ask(loop_facts, Sys, User, Reply), E, (print_message(error, E), fail)) -> true ; Reply = '' ),
    nb_getval('$loop_facts_calls', C0), C1 is C0 + 1, nb_setval('$loop_facts_calls', C1),
    format(atom(RN), 'facts-reply-~w', [R]),
    loop_keep_text(Task, Options, RN, N, Reply, _),
    knowledge_parse(Reply, Keys, New, Refused).

%% (2.62.0) the last attempt before N whose build was measured
loop_last_measured(Task, N, M) :-
    N1 is N - 1, N1 >= 1,
    findall(K, ( between(1, N1, K), loop_data(Task, tested(K), results(R, _, _, _, _)), loop_measured(R) ), Ks),
    last(Ks, M).

%% (2.62.0) THE REPAIR QUESTION AFTER AN ATTEMPT THAT WAS NOT BUILT. Through
%% 2.61.0 a repair question came only after a built attempt: in 2.60.0's
%% live run attempt 2 was not built, attempt 3 asked the keys still open
%% alone, and the facts attempt 1's answers had shown wrong were never
%% named again. The goals the last measured attempt M answered otherwise,
%% and where the attempt before N was not built, what left it open and the
%% facts changed since M, each with its meaning then and now
loop_facts_differs_since(Task, N, Spec, Facts0, Text) :-
    loop_last_measured(Task, N, M),
    M1 is M + 1,
    %% (2.63.0) the cycle's piece: its goals alone, named (2.64.0: its
    %% pieces, where the schedule gave it more than one)
    (   loop_cycle_ids(Task, N, _, _, PIds), loop_facts_differs(Task, M1, Spec, PIds, T00)
    ->  loop_cycle_sentence(Task, N, PS),
        format(atom(T0), '~w~n~n~w', [PS, T00])
    ;   loop_facts_differs(Task, M1, Spec, T0)
    ),
    N1 is N - 1,
    (   M =:= N1
    ->  Text = T0
    ;   (   loop_data(Task, patched(N1), patch(_, _, Opens, _, _)), member(open(OKs), Opens) -> true ; OKs = [] ),
        findall(Q, ( member(K, OKs), format(atom(Q), '`~w`', [K]) ), Qs),
        atomic_list_concat(Qs, ', ', QT),
        (   loop_data(Task, patched(M), patch(FM, _, _, _, _)), catch(loop_read_kept(FM, FactsM), _, fail) -> true ; FactsM = [] ),
        findall(L, ( member(fact(K, New), Facts0), \+ memberchk(fact(K, New), FactsM),
                     (   memberchk(fact(K, Old), FactsM)
                     ->  format(atom(L), '- `~w`: `~q` then, `~q` now', [K, Old, New])
                     ;   format(atom(L), '- `~w`: not given then, `~q` now', [K, New])
                     ) ), Ls),
        (   Ls == [] -> LT = '(none)' ; atomic_list_concat(Ls, '\n', LT) ),
        format(atom(Text), '~w~n~nThese are the answers of attempt ~w, the last one that was built. Attempt ~w was not built: its facts left ~w open. The facts changed since attempt ~w:~n~n~w',
               [T0, M, N1, QT, M, LT])
    ).

%% the goals the last attempt answered otherwise than swipl, as text
loop_facts_differs(Task, N, Spec, Text) :-
    loop_facts_differs(Task, N, Spec, all, Text).

%% (2.63.0) Only the goal ids of a cycle's piece, or all
loop_facts_differs(Task, N, Spec, Only, Text) :-
    N1 is N - 1,
    loop_data(Task, tested(N1), results(R, Acc0, Broken0, _, _)),
    loop_measured(R),
    ( Broken0 == unknown -> Broken = [] ; Broken = Broken0 ),
    append(Acc0, Broken, Ids0),
    ( Only == all -> Ids = Ids0 ; include([I]>>memberchk(I, Only), Ids0, Ids) ),
    Ids \== [],
    Spec = spec(_, _, _, Goals),
    loop_known_measure(Task, Acc0, Facts),
    loop_goal_lines(Facts, Goals, Ids, 30, Text).

%% ---- git and the shell --------------------------------------------------------

loop_git(Dir, Parts, Lines) :-
    atomic_list_concat(['cd ''', Dir, ''' && git '|Parts], Cmd0),
    atom_concat(Cmd0, ' 2>&1', Cmd),
    proc_run(Cmd, 600000, Out, Exit),
    atom_codes(A, Out),
    atomic_list_concat(Lines0, '\n', A),
    exclude(==(''), Lines0, Lines),
    (   Exit =:= 0 -> true ; throw(error(loop_git(Parts, Exit, Lines), _)) ).

loop_sh(Cmd, Seconds, Out, Exit) :-
    Ms is Seconds * 1000,
    proc_run(Cmd, Ms, Codes, Exit),
    atom_codes(Out, Codes).

loop_env(Options, Env) :-
    loop_opt(Options, cicili(Ci), '/home/user/cicili'),
    loop_opt(Options, ziguratip(Z), '/home/user/ZiguratIP'),
    loop_library(Options, Lib),
    format(atom(Env), 'CICILI=''~w'' ZIGURATIP=''~w'' COCOLOG_LIBRARY=''~w''', [Ci, Z, Lib]).

%% the worktree's library/ first, the checkout's for the modules it built
loop_library(Options, Lib) :-
    memberchk(work(W), Options),
    memberchk(checkout(C), Options),
    format(atom(Lib), '~w/library:~w/library', [W, C]).

loop_binary(Options, Bin) :-
    memberchk(work(W), Options),
    atom_concat(W, '/cocolog', Bin).

%% ---- the builds -----------------------------------------------------------------

loop_build_kinds(Files, Kinds) :-
    findall(make, ( member(F, Files), loop_make_file(F) ), Ms),
    findall(module(M), ( member(F, Files), atomic_list_concat([modules, M|_], '/', F) ), Mods0),
    sort(Mods0, Mods),
    (   Ms \== [] -> Kinds0 = [make] ; Kinds0 = [] ),
    append(Kinds0, Mods, Kinds).

loop_make_file(F) :-
    (   sub_atom(F, 0, _, _, 'lib/') ; F == 'cocolog.cicili'
    ;   sub_atom(F, 0, _, _, 'embed/') ; sub_atom(F, 0, _, _, 'client/') ), !.

%% Out is ok or the build's last lines
loop_build(Options, make, Out) :- !, loop_build(Options, [make], Out).
loop_build(Options, modules(Ms), Out) :- !,
    findall(module(M), member(M, Ms), Ks), loop_build(Options, Ks, Out).
loop_build(Options, Kinds, Out) :-
    memberchk(work(W), Options),
    loop_env(Options, Env),
    memberchk(keep(K), Options),
    format(atom(Mk), 'mkdir -p ''~w''', [K]),
    loop_sh(Mk, 60, _, _),
    atom_concat(K, '/build.log', Log),
    loop_build_each(Kinds, W, Env, Log, Out),
    loop_binary_link(Options, Kinds).

%% each build's output to Log; a build that fails, Log's last 60 lines
loop_build_each([], _, _, _, ok).
loop_build_each([K|Ks], W, Env, Log, Out) :-
    (   K == make
    ->  format(atom(Cmd), 'cd ''~w'' && env ~w sh -c ''make CICILI="$CICILI" ZIGURATIP="$ZIGURATIP"'' > ''~w'' 2>&1', [W, Env, Log])
    ;   K = module(M),
        format(atom(Cmd), 'cd ''~w'' && env ~w OUT=''~w/library'' sh modules/~w/build.sh > ''~w'' 2>&1', [W, Env, W, M, Log])
    ),
    loop_sh(Cmd, 1800, _, Exit),
    (   Exit =:= 0
    ->  loop_build_each(Ks, W, Env, Log, Out)
    ;   format(atom(Tail), '{ grep -n -i -m4 -A4 "unhandled\\|error:\\|error \\|unknown symbol\\|end of file" ''~w''; echo ...; tail -20 ''~w''; }', [Log, Log]),
        loop_sh(Tail, 60, Out, _)
    ).

%% where no make ran, the build is the configuration's binary(Path)
loop_binary_link(Options, Kinds) :-
    loop_binary(Options, Bin),
    (   memberchk(make, Kinds)
    ->  true
    ;   exists_file(Bin)
    ->  true
    ;   memberchk(binary(Path), Options)
    ->  format(atom(Cmd), 'ln -sf ''~w'' ''~w''', [Path, Bin]),
        loop_sh(Cmd, 60, _, _)
    ;   true
    ).

%% ---- the measures ----------------------------------------------------------------

loop_measure_spec(Options, Spec, Facts) :-
    loop_binary(Options, Bin),
    loop_library(Options, Lib),
    loop_opt(Options, seconds(S), 20),
    notdone_measure(Spec, [cocolog(Bin), library(Lib), seconds(S)], Facts).

%% a case: NAME, `./cocolog -s test/run.pl -- NAME'; files:NAME, the files
%% case's file NAME; its verdict green or red
%% (2.49.0) the lesson a library's attempt wrote, run as test/tutorials.pl
%% runs one: green where it exits 0, no claim fails, and its last line is
%% `done'
loop_case(Options, lesson(Name), V) :- !,
    memberchk(work(W), Options),
    loop_env(Options, Env),
    (   loop_lesson_file(W, Name, Rel)
    ->  format(atom(Cmd), 'cd ''~w'' && env ~w ./cocolog run ''~w'' main 2>&1', [W, Env, Rel]),
        loop_sh(Cmd, 1800, Out, Exit),
        atomic_list_concat(Ls0, '\n', Out),
        exclude(==(''), Ls0, Ls),
        (   Exit =:= 0, \+ sub_atom(Out, _, _, _, 'BUT THIS LESSON SAYS'), last(Ls, done)
        ->  V = green
        ;   V = red
        )
    ;   V = red
    ).

loop_case(Options, Case, V) :-
    memberchk(work(W), Options),
    loop_env(Options, Env),
    (   atom_concat('files:', F, Case)
    ->  format(atom(Cmd), 'cd ''~w'' && env ~w ./cocolog -s test/files.pl -- ~w 2>&1', [W, Env, F])
    ;   format(atom(Cmd), 'cd ''~w'' && env ~w ./cocolog -s test/run.pl -- ~w 2>&1', [W, Env, Case])
    ),
    loop_sh(Cmd, 1800, Out, Exit),
    (   Exit =:= 0, \+ sub_atom(Out, _, _, _, 'FAIL'), \+ sub_atom(Out, _, _, _, 'red: 1')
    ->  V = green
    ;   V = red
    ).

%% the instructions of a start and of a consult, where valgrind is there
loop_costs(Task, Options, Tag, Cost) :-
    loop_binary(Options, Bin),
    loop_library(Options, Lib),
    memberchk(work(W), Options),
    loop_opt(Options, consult(CF), 'library/xml.pl'),
    (   \+ memberchk(costs(no), Options),
        loop_sh('command -v valgrind >/dev/null 2>&1', 30, _, 0)
    ->  loop_cost_file(Task, Options, Tag, start, FS),
        loop_cost_file(Task, Options, Tag, consult, FC),
        loop_ir(W, Lib, Bin, 'query true', FS, Start),
        format(atom(R), 'run ~w true', [CF]),
        loop_ir(W, Lib, Bin, R, FC, Consult),
        Cost = cost(Start, Consult)
    ;   Cost = none
    ).

loop_ir(W, Lib, Bin, Args, Out, Ir) :-
    format(atom(Cmd), 'cd ''~w'' && COCOLOG_LIBRARY=''~w'' valgrind --tool=callgrind --callgrind-out-file=''~w'' ''~w'' --local ~w 2>&1 >/dev/null | grep "Collected"', [W, Lib, Out, Bin, Args]),
    (   loop_sh(Cmd, 600, Out, 0),
        atomic_list_concat(Parts, ' ', Out),
        last(Parts, L0),
        split_string(L0, '', ' \n', [S]),
        number_string(Ir, S)
    ->  true
    ;   Ir = none
    ).

%% (2.51.0) THE COST HELD TO A LIMIT. cost_limit(P): an attempt whose tree
%% costs a start or a consult more than P per cent above the base's
%% instructions (callgrind) is not accepted; the next attempt's repair
%% text says by how much, and the functions whose instructions grew most
%% (the base's and the attempt's call profiles, kept beside the loop's
%% other files). Where either cost was not measured, or no limit is set,
%% nothing is held: Check is ok.
loop_cost_file(Task, Options, Tag, What, File) :-
    (   memberchk(keep(_), Options)
    ->  loop_keep_dir(Task, Options, Dir),
        format(atom(File), '~w/cost-~w-~w.cg', [Dir, Tag, What])
    ;   File = '/dev/null'
    ).

loop_cost_check(Task, Options, N, Check) :-
    (   memberchk(cost_limit(P), Options), number(P),
        loop_data(Task, based, built(_, cost(S0, C0))),
        loop_data(Task, tested(N), results(_, _, _, _, cost(S1, C1))),
        number(S0), number(C0), number(S1), number(C1), S0 > 0, C0 > 0
    ->  PS is (S1 - S0) * 100 / S0,
        PC is (C1 - C0) * 100 / C0,
        (   PS =< P, PC =< P
        ->  Check = ok
        ;   format(atom(Tag), 'tested-~w', [N]),
            loop_cost_grew(Task, Options, based, Tag, Grew),
            Check = over(P, PS, PC, Grew)
        )
    ;   Check = ok
    ).

%% the functions whose instructions grew most from one profile to the
%% other, start and consult together: Fn-Delta, the five largest growths
loop_cost_grew(Task, Options, Tag0, Tag1, Grew) :-
    findall(Fn-D,
            ( member(What, [start, consult]),
              loop_cost_file(Task, Options, Tag0, What, F0),
              loop_cost_file(Task, Options, Tag1, What, F1),
              loop_cost_functions(F0, Fs0), loop_cost_functions(F1, Fs1),
              member(Fn-I1, Fs1),
              ( memberchk(Fn-I0, Fs0) -> true ; I0 = 0 ),
              D is I1 - I0, D > 0 ),
            Ds0),
    msort(Ds0, Ds1),
    loop_cost_sum(Ds1, Ds2),
    findall(D-Fn, member(Fn-D, Ds2), Ps0), msort(Ps0, Ps1), reverse(Ps1, Ps),
    findall(Fn-D, ( nth1(I, Ps, D-Fn), I =< 5 ), Grew).

loop_cost_sum([], []).
loop_cost_sum([Fn-D|T], [Fn-S|R]) :-
    loop_cost_same(T, Fn, D, S, T1),
    loop_cost_sum(T1, R).

loop_cost_same([Fn-D|T], Fn, A, S, T1) :- !, A1 is A + D, loop_cost_same(T, Fn, A1, S, T1).
loop_cost_same(T, _, S, S, T).

%% a profile's functions and their instructions (callgrind_annotate)
loop_cost_functions(File, Fs) :-
    (   File \== '/dev/null', exists_file(File)
    ->  format(atom(Cmd), 'callgrind_annotate --threshold=100 ''~w'' 2>/dev/null', [File]),
        loop_sh(Cmd, 120, Out, _),
        atomic_list_concat(Ls, '\n', Out),
        findall(Fn-Ir, ( member(L, Ls), loop_cost_line(L, Fn, Ir) ), Fs)
    ;   Fs = []
    ).

%% `1,590,111 ( 4.26%)  ???:coco_intern_len [/path/cocolog]'
loop_cost_line(L, Fn, Ir) :-
    split_string(L, " ", " ", Ws0), exclude(==(""), Ws0, [IrS|Rest]),
    split_string(IrS, ",", "", Ds), atomic_list_concat(Ds, '', IrA),
    catch(atom_number(IrA, Ir), _, fail), integer(Ir),
    member(W, Rest), sub_string(W, B, _, _, ':'), !,
    B1 is B + 1, sub_string(W, B1, _, 0, FnS), FnS \== "", atom_string(Fn, FnS).

%% the repair text's section where the last attempt cost past the limit
loop_cost_repair_text(Task, Options, N0, Text) :-
    (   loop_cost_check(Task, Options, N0, over(P, PS, PC, Grew))
    ->  findall(L, ( member(Fn-D, Grew), format(atom(L), '- `~w`: ~D more instructions', [Fn, D]) ), Ls),
        atomic_list_concat(Ls, '\n', GT),
        format(atom(Text), '~n## The last attempt cost too much~n~nIts tree costs a start ~2f % and a consult ~2f % more instructions than the base, where the limit is ~w %. The functions whose instructions grew most:~n~n~w~n~nMake the change cheaper: no work at start-up or at each clause read that the goals do not need.~n', [PS, PC, P, GT])
    ;   Text = ''
    ).

loop_stats_delta(S0, S1, model(Calls, Prompt, Completion)) :-
    loop_stat(S0, S1, calls, Calls),
    loop_stat(S0, S1, prompt_tokens, Prompt),
    loop_stat(S0, S1, completion_tokens, Completion).

%% every request counts against the cap, one that failed too: the client
%% counts a call only where it answered. A reply the cache gave is no
%% request (2.30.3: the second live run counted three such replies, no
%% token spent, as calls)
%% (2.52.0) lv_ask/4 counts every ask, one the cache answered too: the
%% requests sent are the asks less the cache's answers (run B of stage 6
%% counted its one cached answer as a call)
loop_asked(model(K0, P, C), Hits, model(K, P, C)) :-
    K1 is K0 - Hits,
    (   K1 > 0 -> K = K1
    ;   P + C > 0 -> K = 1
    ;   Hits > 0 -> K = 0
    ;   K = 1
    ).

loop_stat(S0, S1, K, D) :-
    ( memberchk(K-A, S0) -> true ; A = 0 ),
    ( memberchk(K-B, S1) -> true ; B = 0 ),
    D is B - A.

%% ---- what the loop keeps ----------------------------------------------------------

loop_keep_dir(Task, Options, Dir) :-
    memberchk(keep(K), Options),
    atomic_list_concat([K, '/', Task], Dir),
    format(atom(Cmd), 'mkdir -p ''~w''', [Dir]),
    loop_sh(Cmd, 60, _, _).

loop_keep(Task, Options, Name, Term, File) :-
    loop_keep_dir(Task, Options, Dir),
    atomic_list_concat([Dir, '/', Name], File),
    format(atom(T), '~q.~n', [Term]),
    atom_codes(T, Cs),
    write_file_from_codes(File, Cs).

loop_read_kept(File, Term) :-
    read_file_to_codes(File, Cs),
    atom_codes(A, Cs),
    sub_atom(A, B, _, 0, '.\n'), !,
    sub_atom(A, 0, B, _, T),
    term_to_atom(Term, T).

loop_keep_text(Task, Options, Kind, N, Text, File) :-
    loop_keep_dir(Task, Options, Dir),
    format(atom(File), '~w/~w-~w.txt', [Dir, Kind, N]),
    ( atom(Text) -> A = Text ; format(atom(A), '~w', [Text]) ),
    atom_codes(A, Cs),
    write_file_from_codes(File, Cs).

%% ---- the plan -------------------------------------------------------------------------

%% the lines of the notes' plan subsection (`### The plan'), each with the
%% part of the work its bullet is: declare (op/3 and the tables of the
%% operators), read (the reader), write (the writer) or none; an italic
%% sub-bullet (`  - *Title.*') is a part of its own, Top/Key
loop_plan_lines(_, '', []) :- !.
loop_plan_lines(Lines, Notes, PLines) :-
    atom_concat('## ', Notes, Head),
    (   nth1(N0, Lines, Head)
    ->  findall(L, ( nth1(N, Lines, L), N > N0 ), After),
        loop_plan_part(After, out, Part),
        loop_part_lines(Part, none, none, PLines)
    ;   PLines = []
    ).

loop_part_lines([], _, _, []).
loop_part_lines([L|Ls], Top0, Cur0, [Cur-L|Rest]) :-
    (   atom_concat('- **', H, L)
    ->  downcase_atom(H, HL),
        (   sub_atom(HL, _, _, _, 'op/3') -> Top = declare
        ;   sub_atom(HL, _, _, _, reader) -> Top = read
        ;   sub_atom(HL, _, _, _, writer) -> Top = write
        ;   sub_atom(HL, _, _, _, 'everything else') -> Top = declare
        ;   Top = none
        ),
        Cur = Top
    ;   atom_concat('  - *', T, L), Top0 \== none
    ->  Top = Top0,
        downcase_atom(T, TL),
        loop_sub_key(TL, Key),
        Cur = Top0/Key
    ;   atom_concat('  - ', _, L)
    ->  Top = Top0, Cur = Top0
    ;   Top = Top0, Cur = Cur0
    ),
    loop_part_lines(Ls, Top, Cur, Rest).

%% a sub-bullet's key, by the words of its title
loop_sub_key(T, Key) :-
    (   sub_atom(T, _, _, _, 'after an operand') -> Key = after_operand
    ;   sub_atom(T, _, _, _, 'also postfix') -> Key = infix_postfix
    ;   sub_atom(T, _, _, _, 'prefix operator before') -> Key = prefix_postfix
    ;   ( sub_atom(T, _, _, _, error) ; sub_atom(T, _, _, _, position) ) -> Key = errors
    ;   Key = other
    ).

%% the part of the work a goal needs: its read, its write, or the rest
loop_goal_part(G, read) :-
    ( sub_atom(G, 0, _, _, 'term_to_atom(') ; sub_atom(G, 0, _, _, 'term_string(')
    ; sub_atom(G, 0, _, _, 'read_term') ), !.
loop_goal_part(G, write) :-
    ( sub_atom(G, 0, _, _, 'format(') ; sub_atom(G, 0, _, _, 'with_output_to(')
    ; sub_atom(G, 0, _, _, 'string_chars(') ; sub_atom(G, 0, _, _, 'print(')
    ; sub_atom(G, 0, _, _, 'write') ), !.
loop_goal_part(_, declare).

%% a goal is of Part: its one part, asked with the part unbound (the
%% clauses above take any goal for declare)
loop_goal_in(G, Part) :-
    once(loop_goal_part(G, P0)),
    P0 == Part.

%% loop_goal_class(+Ctx, +Parts, +Id, +G, -Part): the part of a goal by the
%% plan's parts: a read goal is of the reader's sub-part its text needs,
%% where the plan has them (loop_read_key/4). Ctx is ctx(Prelude, Facts).
loop_goal_class(Ctx, Parts, Id, G, Part) :-
    once(loop_goal_part(G, P0)),
    (   P0 == read, memberchk(part(read/_, _, _), Parts)
    ->  loop_read_key(Ctx, Id, G, Key),
        (   memberchk(part(read/Key, _, _), Parts) -> Part = read/Key ; Part = read/other )
    ;   Part = P0
    ).

%% the reader's sub-part a read goal needs: errors and positions where it
%% asks for positions; the infix operator that is also postfix where its
%% text names one; the prefix operator before a postfix one where it names
%% a name both prefix and postfix, or has a prefix operator right before a
%% postfix one; errors and positions where swipl's answer is a syntax
%% error; else a postfix operator after an operand. The operators are the
%% prelude's declarations, and -, + and \+.
loop_read_key(ctx(Prelude, Facts), Id, G, Key) :-
    (   sub_atom(G, _, _, _, subterm_positions)
    ->  Key = errors
    ;   catch(term_to_atom(T, G), _, fail), arg(2, T, Text), atom(Text),
        loop_tokens(Text, Toks),
        loop_prelude_ops(Prelude, Ops),
        (   member(X, Toks), memberchk(X-infix, Ops), memberchk(X-postfix, Ops)
        ->  Key = infix_postfix
        ;   (   member(X, Toks), memberchk(X-prefix, Ops), memberchk(X-postfix, Ops)
            ;   append(_, [A, B|_], Toks), memberchk(A-prefix, Ops), memberchk(B-postfix, Ops)
            )
        ->  Key = prefix_postfix
        ;   memberchk(required(_, Id, S), Facts), sub_atom(S, 0, _, _, 'error(syntax_error')
        ->  Key = errors
        ;   Key = after_operand
        )
    ).

%% Name-Kind of each operator the prelude declares, and the standard
%% prefix operators a text may name
loop_prelude_ops(Prelude, Ops) :-
    findall(N-K, ( member(P, Prelude), catch(term_to_atom(op(_, Ty, N), P), _, fail),
                   atom(Ty), loop_op_kind(Ty, K) ), Ops0),
    append(Ops0, ['-'-prefix, '+'-prefix, '\\+'-prefix], Ops).

loop_op_kind(T, prefix) :- memberchk(T, [fy, fx]), !.
loop_op_kind(T, postfix) :- memberchk(T, [xf, yf]), !.
loop_op_kind(_, infix).

%% a text's tokens: names, runs of symbol characters, and each other
%% character but layout on its own
loop_tokens(Text, Toks) :-
    atom_codes(Text, Cs),
    loop_toks(Cs, Toks).

loop_toks([], []).
loop_toks([C|Cs], Toks) :-
    (   code_type(C, space)
    ->  loop_toks(Cs, Toks)
    ;   code_type(C, csym)
    ->  loop_run(csym, [C|Cs], W, R), atom_codes(A, W), Toks = [A|T1], loop_toks(R, T1)
    ;   loop_symbol_char(C)
    ->  loop_run(symbol, [C|Cs], W, R), atom_codes(A, W), Toks = [A|T1], loop_toks(R, T1)
    ;   atom_codes(A, [C]), Toks = [A|T1], loop_toks(Cs, T1)
    ).

loop_run(Kind, [C|Cs], [C|W], R) :-
    (   Kind == csym -> code_type(C, csym) ; loop_symbol_char(C) ), !,
    loop_run(Kind, Cs, W, R).
loop_run(_, Cs, [], Cs).

loop_symbol_char(C) :-
    atom_codes('#$&*+-./:<=>?@^~\\', Cs),
    memberchk(C, Cs).

%% the part an attempt works on: the first, in the plan's order, with a
%% goal that still differs; none where the plan has no parts
loop_focus(Parts, Goals, Acc, Ctx, Focus) :-
    (   member(part(P, _, _), Parts),
        member(Id, Acc),
        memberchk(g(Id, G, _, _), Goals),
        loop_goal_class(Ctx, Parts, Id, G, P0),
        P0 == P
    ->  Focus = P
    ;   Focus = none
    ).

%% the part an attempt works on, from the attempts before it (2.30.4):
%% History the attempts whose part a focus(N) row names, each
%% Part-Before-After, the goals that differed before and after it (a
%% build that failed changed nothing). A part whose last two attempts
%% made none of its goals answer as swipl's gives way to the next part,
%% in the plan's order, with a goal that differs; where every such part
%% did so, the one with the fewest such attempts in a row, the first in
%% the plan's order. The second live run gave one part five attempts, the
%% same edit refused each time, and the other parts none
loop_focus_seq(Parts, Goals, Ctx, History, Acc, Focus) :-
    foldl(loop_focus_step(Parts, Goals, Ctx), History, [], Stalls),
    loop_focus_stalled(Parts, Goals, Ctx, Acc, Stalls, Focus).

loop_focus_step(Parts, Goals, Ctx, F-Before-After, S0, S1) :-
    loop_part_count(Parts, Goals, Ctx, F, Before, N0),
    loop_part_count(Parts, Goals, Ctx, F, After, N1),
    ( memberchk(F-K0, S0) -> true ; K0 = 0 ),
    ( N1 < N0 -> K1 = 0 ; K1 is K0 + 1 ),
    exclude([X]>>(X = F-_), S0, S2),
    S1 = [F-K1|S2].

loop_focus_stalled(Parts, Goals, Ctx, Acc, Stalls, Focus) :-
    findall(K-I-P, ( nth1(I, Parts, part(P, _, _)),
                     loop_part_count(Parts, Goals, Ctx, P, Acc, N), N > 0,
                     ( memberchk(P-K, Stalls) -> true ; K = 0 ) ), Open),
    (   member(K-_-P, Open), K < 2
    ->  Focus = P
    ;   msort(Open, [_-_-P|_])
    ->  Focus = P
    ;   Focus = none
    ).

%% how many of the goals in Acc are of part P
loop_part_count(Parts, Goals, Ctx, P, Acc, N) :-
    aggregate_all(count, ( member(Id, Acc), memberchk(g(Id, G, _, _), Goals),
                           loop_goal_class(Ctx, Parts, Id, G, P1), P1 == P ), N).

%% the attempts whose part a focus row names, in order, each
%% Part-Before-After
loop_focus_history(Task, History) :-
    loop_data(Task, specified, spec(_, _, _, A0, _)),
    loop_rows(Task, Rows),
    loop_hist(Rows, A0, none, History).

loop_hist([], _, _, []).
loop_hist([_-Step-D|Rows], Prev, Pend, H) :-
    (   Step = focus(N)
    ->  loop_hist(Rows, Prev, N-D, H)
    ;   Step = tested(N), D = results(R, A, _, _, _)
    ->  ( ( R = build_failed(_) ; A == unknown ) -> After = Prev ; After = A ),
        (   Pend = N-F -> H = [F-Prev-After|H1] ; H = H1 ),
        loop_hist(Rows, After, none, H1)
    ;   loop_hist(Rows, Prev, Pend, H)
    ).

loop_plan_part([], _, []).
loop_plan_part([L|Ls], State, Part) :-
    (   sub_atom(L, 0, 3, _, '## ')
    ->  Part = []
    ;   atom_concat('### ', H, L)
    ->  ( sub_atom(H, 0, _, _, 'The plan') -> S1 = in ; S1 = out ),
        loop_plan_part(Ls, S1, Part)
    ;   State == in
    ->  Part = [L|P1], loop_plan_part(Ls, State, P1)
    ;   loop_plan_part(Ls, State, Part)
    ).

%% a span that names a place: a definition, or a file the commit has
loop_place(Facts, S, F, S) :-
    member(def(D, F, _), Facts),
    arg(1, D, Name),
    (   Name == S
    ;   atomic_list_concat(['*', Name, '*'], S)
    ),
    \+ memberchk(generator(_, F, _), Facts).
loop_place(Facts, S, F, Place) :-
    loop_pi(S, Name, Arity),
    member(def(row(T, Name, Arity, Fn), F0, _), Facts),
    repo_def_table(T),
    (   Fn \== '', memberchk(def(func(Fn), F1, _), Facts)
    ->  F = F1, Place = Fn
    ;   F = F0, Place = S
    ).
loop_place(Facts, S, S, file) :-
    memberchk(file(S, _), Facts).
loop_place(Facts, S, F, S) :-
    nd_pi(S, Name, Arity),
    member(def(clause(Name, A), F, _), Facts),
    ( A == '?' -> true ; A =:= Arity ),
    \+ memberchk(generator(_, F, _), Facts).
loop_place(Facts, S, F, S) :-
    atom_codes(S, [39|_]),
    sub_atom(S, B, 1, _, '/'), B > 0,
    sub_atom(S, 0, B, _, Q),
    sub_atom(S, B, _, 0, Slash), atom_concat('/', A0, Slash),
    atom_number(A0, Arity),
    catch(term_to_atom(Name, Q), _, fail),
    member(def(clause(Name, A), F, _), Facts),
    ( A == '?' -> true ; A =:= Arity ).

%% Name/Arity, the name plain or quoted
loop_pi(S, Name, Arity) :-
    (   nd_pi(S, Name, Arity)
    ->  true
    ;   atom_codes(S, [39|_]),
        sub_atom(S, B, 1, _, '/'), B > 0,
        sub_atom(S, 0, B, _, Q),
        B1 is B + 1,
        sub_atom(S, B1, _, 0, A0),
        atom_number(A0, Arity),
        catch(term_to_atom(Name, Q), _, fail),
        atom(Name)
    ).

loop_kind(Places, Kind) :-
    findall(F, member(place(F, _), Places), Fs),
    (   member(F, Fs), ( sub_atom(F, 0, _, _, 'lib/') ; F == 'cocolog.cicili' )
    ->  Kind = engine
    ;   member(F, Fs), atomic_list_concat([modules, M|_], '/', F)
    ->  Kind = module(M)
    ;   Kind = engine
    ).

loop_obligation(Kind, K) :- repo_obligation(Kind, K).
loop_obligation(_, notdone).

loop_slug(Options, Item, Slug) :-
    (   memberchk(slug(Slug), Options)
    ->  true
    ;   atom_codes(Item, Cs),
        findall(C, ( member(C0, Cs), ( code_type(C0, alnum) -> C = C0 ; C = 0'_ ) ), Cs1),
        atom_codes(S0, Cs1),
        downcase_atom(S0, Slug)
    ).

%% ---- the prompt ------------------------------------------------------------------

loop_prompt(Task, Options, N, Kind, Places, Rules, Parts, Spec, System, User) :-
    loop_prompt(Task, Options, N, Kind, Places, Rules, Parts, Spec, System, User, _).

%% the same, and the part the attempt works on (none where the plan has no
%% parts)
loop_prompt(Task, Options, N, Kind, Places0, Rules, Parts, Spec, System, User, Focus) :-
    loop_data(Task, worktree, W),
    memberchk(checkout(C), Options),
    loop_cicili_notes(C, Notes),
    loop_cicili_skill(Options, Skill),
    (   Skill == ''
    ->  SkillLines = []
    ;   SkillLines = ['Cicili''s own guide for agents (the sections of its SKILL.md on the language: read it before you write a form):', '', Skill, '']
    ),
    System0Lines =
        [ 'You change Cocolog, a Prolog system written in Cicili (Lisp-syntax C), so that it answers as SWI-Prolog 9.0.4 does. Your answer is edits and nothing else, each a block:',
          '',
          'FILE: path/from/the/repository/root',
          '<<<<<<< SEARCH',
          'lines copied exactly from the file as it stands, enough to be found once',
          '=======',
          'the lines that take their place',
          '>>>>>>> REPLACE',
          '',
          'You have no tools and no shell: you cannot run a command or read a file, and a call of a tool is not answered. Everything you need is in this message. Your answer is edit blocks and nothing else.',
          '',
          'Keep each edit small: a SEARCH part of a few lines that is found once, and no line in a REPLACE part that does not change. Your reply has a limit, and an edit cut at the limit leaves its brackets open: the reasoning refuses an edit of a Cicili file whose brackets do not balance as its SEARCH part''s do.',
          '',
          'An empty SEARCH part makes a new file of the REPLACE part. Do not edit STATUS.md, NOTDONE.md, COMPAT.md, CLAUDE.md, the version or test/files/: the reasoning writes them. Keep every change behind what the task needs: a program that uses none of it must take exactly the paths it takes now.',
          '',
          'Cicili is Lisp-syntax C, not C. The reasoning refuses an edit of a Cicili file that breaks these forms, before any build:',
          '',
          '- a local: (let ((TYPE NAME . VALUE) ...) BODY); a value a call makes is written #''(f x): (let ((size_t a . #''(coco_m_arg e g 0)) (int rc . 0)) ...); (TYPE NAME) alone declares it with no value;',
          '- the address of x: (aof x); what p points at: (cof p); a member: (-> p m) through a pointer, ($ s m) of a struct;',
          '- null: nil;',
          '- a loadable module (modules/) is Cicili over its SDK, never C in (code "...").',
          ''
        | SkillLines ],
    atomic_list_concat(System0Lines, '\n', System0),
    atomic_list_concat(
        [ 'How Cicili is written (the repository''s notes):',
          '',
          Notes
        ], '\n', System1),
    atomic_list_concat([System0, '\n', System1], System),
    memberchk(item(Item), Options),
    loop_task_text(Options, Item, TaskText),
    Spec = spec(_, _, Prelude, Goals),
    (   N =:= 1
    ->  Broken = [], Before = ''
    ;   N0 is N - 1,
        loop_data(Task, tested(N0), results(R, _, Broken0, Cases, _)),
        loop_data(Task, patched(N0), patch(RF0, NAp0, Failed0, _, _)),
        (   R = build_failed(_)
        ->  read_file_to_codes(RF0, BCs), atom_codes(BA, BCs),
            loop_blocks(BA, Bs0),
            findall(Why, ( member(edit(BF, BS, BR), Bs0),
                           loop_brackets(BS, X), loop_brackets(BR, Y), X =\= Y,
                           atom_length(BS, BL), BHL is min(BL, 120), sub_atom(BS, 0, BHL, _, BH),
                           format(atom(Why), '- ~w: `~w...` -- its SEARCH part leaves ~w bracket(s) open and its REPLACE part ~w', [BF, BH, X, Y]) ),
                    BWs),
            append(Failed0, BWs, Failed)
        ;   Failed = Failed0
        ),
        loop_repair_text(Task, Options, N0, R, Failed, Cases, Before0),
        (   NAp0 =:= 0, Failed == []
        ->  read_file_to_codes(RF0, RCs), atom_codes(RA, RCs),
            atom_length(RA, RL), RHL is min(RL, 400), sub_atom(RA, 0, RHL, _, RHead),
            format(atom(NoEdit), '~n## The last reply had no edit block~n~nIt began:~n~n```~n~w~n```~n~nAnswer with edit blocks only: no tool calls, no commands.~n', [RHead]),
            atom_concat(Before0, NoEdit, Before1)
        ;   Before1 = Before0
        ),
        loop_same_replies(Task, N, Same),
        (   Same >= 2
        ->  format(atom(SameText), '~n## The same reply came ~w times, and no edit of it was applied~n~nDo not send it again. Read above why its edits were not applied, and make the change another way: smaller edits, one place at a time.~n', [Same])
        ;   SameText = ''
        ),
        loop_probe_text(Task, Options, N, ProbeText),
        atomic_list_concat([Before1, SameText, ProbeText], Before),
        ( Broken0 == unknown -> Broken = [] ; Broken = Broken0 )
    ),
    loop_known_measure(Task, Acc0, Facts),
    Ctx = ctx(Prelude, Facts),
    loop_prompt_goals(Task, N, Parts, Goals, Ctx, Acc0, Places0, Acc, Places, Focus, FocusText),
    loop_goal_lines(Facts, Goals, Acc, 60, AccText),
    loop_goal_lines(Facts, Goals, Broken, 30, BrokenText),
    loop_places_text(W, Item, Places, PlacesText0),
    findall(F, member(place(F, _), Places), PFs0), sort(PFs0, PFs),
    loop_callees_text(W, PFs, PlacesText0, CalleesText),
    loop_brief_text(W, PFs, BriefText),
    (   loop_data(Task, written, written(KParts)), memberchk(kind(KK), Options)
    ->  kind_prompt(KK, KParts, W, KindText)
    ;   KindText = ''
    ),
    atomic_list_concat([PlacesText0, CalleesText, BriefText, KindText], PlacesText),
    findall(L, ( member(rule(_, Where, What, evidence(F, Ln)), Rules),
                 format(atom(L), '- ~w: ~w (~w:~w)', [Where, What, F, Ln]) ), RLs),
    atomic_list_concat(RLs, '\n', RulesText),
    atomic_list_concat(Prelude, '\n', PreText),
    (   BrokenText == ''
    ->  Repair = Before
    ;   atomic_list_concat([Before, '\n## Goals that answered as swipl before and do not now\n\n', BrokenText, '\n'], Repair)
    ),
    format(atom(User),
           '# The task: ~w~n~n~w~n~n# The change~n~nIts kind: ~q. The repository''s rules for it, kept by the reasoning where they are documents:~n~w~n~w~n# What swipl 9.0.4 answers and this build does not~n~nEach goal runs after these declarations, in a fresh process, read as text by each system:~n~w~n~nAn answer is answers(Solutions, Output) or error(Formal), written as write_canonical/1 writes it.~n~n~w~n~w~n# The places to change, as they stand now~n~n~w~n',
           [Item, TaskText, Kind, RulesText, FocusText, PreText, AccText, Repair, PlacesText]).

%% (2.80.0) the goals and the places an attempt names, and its part: a
%% loop with a breakdown works by its cycles' pieces (loop_cycle_acc/5);
%% the focus by the plan's parts (2.30.4) is a loop's with none
loop_prompt_goals(Task, N, Parts, Goals, Ctx, Acc0, Places0, Acc, Places, Focus, FocusText) :-
    (   loop_data(Task, wbs, _)
    ->  Focus = none, Places = Places0,
        loop_cycle_acc(Task, N, Acc0, Acc, FocusText)
    ;   loop_focus_history(Task, History),
        loop_focus_seq(Parts, Goals, Ctx, History, Acc0, Focus),
        (   Focus == none
        ->  Acc = Acc0, Places = Places0, FocusText = ''
        ;   include([Id]>>( memberchk(g(Id, G, _, _), Goals),
                            loop_goal_class(Ctx, Parts, Id, G, P1), P1 == Focus ), Acc0, Acc),
            findall(Pl, ( member(part(P, Ns, _), Parts), P \== Focus, member(Pl, Ns) ), Others),
            memberchk(part(Focus, FocusPlaces, FocusPlan), Parts),
            exclude([Pl]>>( memberchk(Pl, Others), \+ memberchk(Pl, FocusPlaces) ), Places0, Places1),
            append(Places1, FocusPlaces, Places2), sort(Places2, Places),
            length(Acc0, NAll), length(Acc, NF),
            findall(P, member(part(P, _, _), Parts), PartNames),
            format(atom(FocusText),
                   '~n# This attempt: the ~w part~n~nThe task is done in parts, an attempt each: ~w. This attempt does the ~w part alone: its ~w goal(s) below, of the ~w that still differ. The other parts come in later attempts. A goal that answers as swipl now must still answer so. The notes'' plan for this part:~n~n~w~n',
                   [Focus, PartNames, Focus, NF, NAll, FocusPlan])
        )
    ).

%% (2.80.0) the goals an attempt of a loop with a breakdown names: attempt
%% 1 the whole item's that differ, each next one its cycle's pieces'
%% (cycle(N)), the goals of them that differ, with the sentence that names
%% the pieces; all that differ where none of the pieces' does
loop_cycle_acc(Task, N, Acc0, Acc, Text) :-
    (   loop_cycle_ids(Task, N, _, _, Ids),
        include([I]>>memberchk(I, Ids), Acc0, Acc1), Acc1 \== []
    ->  Acc = Acc1,
        loop_cycle_sentence(Task, N, S),
        length(Acc0, NAll), length(Acc, NF),
        format(atom(Text), '~n# This attempt: a piece of the item~n~n~w Its ~w goal(s) below are of the ~w that still differ; the other pieces come in later attempts. A goal that answers as swipl now must still answer so.~n', [S, NF, NAll])
    ;   Acc = Acc0, Text = ''
    ).

%% the goals that differ by the last measure there is, and its facts
loop_known_measure(Task, Acc, Facts) :-
    findall(R-A, ( loop_row(Task, _, tested(_), results(R, A, _, _, _)), loop_measured(R) ), Ms),
    (   last(Ms, R-Acc)
    ->  loop_read_kept(R, Facts)
    ;   loop_data(Task, specified, spec(SF, _, _, Acc, _)),
        loop_read_kept(SF, _-Facts)
    ).

%% how many attempts back from N - 1 sent the same reply, none of whose
%% edits was applied: a prompt that does not change gets the same reply
%% from the cache, so the prompt says so and changes
loop_same_replies(Task, N, K) :-
    N0 is N - 1,
    (   N0 >= 1,
        loop_data(Task, patched(N0), patch(F0, 0, _, _, _)),
        loop_reply_text(F0, T0), T0 \== ''
    ->  loop_same_back(Task, N0, T0, 1, K)
    ;   K = 0
    ).

loop_same_back(Task, J, T0, K0, K) :-
    J1 is J - 1,
    (   J1 >= 1,
        loop_data(Task, patched(J1), patch(F1, 0, _, _, _)),
        loop_reply_text(F1, T1), T1 == T0
    ->  K1 is K0 + 1, loop_same_back(Task, J1, T0, K1, K)
    ;   K = K0
    ).

loop_reply_text(F, T) :-
    catch(read_file_to_codes(F, Cs), _, fail),
    atom_codes(T, Cs).

%% (2.51.0) the repair text, and where the last attempt cost past the
%% limit, by how much
loop_repair_text(Task, Options, N0, R, Failed, Cases, Text) :-
    loop_repair_text(R, Failed, Cases, T0),
    loop_cost_repair_text(Task, Options, N0, CostT),
    atom_concat(T0, CostT, Text).

loop_repair_text(R, Failed, Cases, Text) :-
    (   R = build_failed(F)
    ->  read_file_to_codes(F, Cs), atom_codes(Log, Cs),
        format(atom(T1), '~n## The last attempt did not build, and its edits were not kept~n~nThe places below are as they stood before it. Its build said:~n~n```~n~w~n```~n', [Log])
    ;   T1 = ''
    ),
    partition([Wy]>>sub_atom(Wy, _, _, _, 'bracket(s) open'), Failed, BrF, Rest0),
    partition([Wy]>>sub_atom(Wy, _, _, _, '-- refused: not Cicili'), Rest0, FmF, Rest1),
    partition([Wy]>>sub_atom(Wy, _, _, _, '-- refused: it calls `'), Rest1, NmF, NotF),
    (   NotF == [] -> T2a = ''
    ;   atomic_list_concat(NotF, '\n', FT),
        format(atom(T2a), '~n## Edits of the last attempt whose SEARCH part was not found once~n~nThey were not applied.~n~n~w~n', [FT])
    ),
    (   BrF == [] -> T2b = ''
    ;   atomic_list_concat(BrF, '\n', BT),
        format(atom(T2b), '~n## Edits of the last attempt that were refused, as their brackets do not balance~n~nThey were not applied: the places below show the code without them. The REPLACE part of an edit must leave as many brackets open as its SEARCH part. Make a big change as several small edits, each one balanced, and count the brackets of each before you send it.~n~n~w~n', [BT])
    ),
    (   NmF == [] -> T2c = ''
    ;   atomic_list_concat(NmF, '\n', NT),
        format(atom(T2c), '~n## Edits of the last attempt that were refused, as they call a function the repository does not have, or one the edited file cannot call~n~nThey were not applied. Call only what the places below show, what the brief below lists, or what an edit of the same reply defines.~n~n~w~n', [NT])
    ),
    (   FmF == [] -> T2d = ''
    ;   atomic_list_concat(FmF, '\n', MT),
        format(atom(T2d), '~n## Edits of the last attempt that were refused, as they are not Cicili~n~nThey were not applied. Each says what Cicili writes instead.~n~n~w~n', [MT])
    ),
    atomic_list_concat([T2a, T2b, T2c, T2d], T2),
    findall(C, member(C-red, Cases), Red),
    (   Red == [] -> T3 = ''
    ;   format(atom(T3), '~n## Cases that are red: ~w~n', [Red])
    ),
    atomic_list_concat(['\n# The last attempt (its edits are in the places below)\n', T1, T2, T3], Text).

loop_goal_lines(Facts, Goals, Ids, Max, Text) :-
    findall(L, ( member(Id, Ids),
                 memberchk(g(Id, G, _, _), Goals),
                 memberchk(current(_, Id, Cur), Facts),
                 memberchk(required(_, Id, Req), Facts),
                 format(atom(L), '- `~w`~n  - Cocolog: `~w`~n  - swipl: `~w`', [G, Cur, Req]) ),
            Ls0),
    length(Ls0, N),
    (   N > Max -> length(Ls, Max), append(Ls, _, Ls0), format(atom(More), '~n(and ~w more)', [N - Max]) ; Ls = Ls0, More = '' ),
    atomic_list_concat(Ls, '\n', T0),
    atom_concat(T0, More, Text).

%% the item's own lines and its notes section, as NOTDONE.md has them
loop_task_text(Options, Item, Text) :-
    memberchk(checkout(C), Options),
    memberchk(base(Base), Options),
    loop_opt(Options, spec_commit(SC), Base),
    nd_lines(C, SC, Lines),
    nd_items(Lines, Items),
    memberchk(item(Item, _, _, L0, _, Notes), Items),
    findall(L, ( nth1(K, Lines, L), K >= L0, loop_item_line(Lines, L0, K) ), ILs),
    (   Notes == ''
    ->  NLs = []
    ;   atom_concat('## ', Notes, Head),
        nth1(N0, Lines, Head), !,
        findall(L, ( nth1(K, Lines, L), K >= N0, loop_section_line(Lines, N0, K) ), NLs)
    ),
    append(ILs, ['', '' | NLs], All),
    atomic_list_concat(All, '\n', Text).

loop_item_line(Lines, L0, K) :-
    forall(( between(L0, K, J), J > L0 ), ( nth1(J, Lines, L), sub_atom(L, 0, 2, _, '  ') )).

loop_section_line(Lines, N0, K) :-
    forall(( between(N0, K, J), J > N0 ), ( nth1(J, Lines, L), \+ sub_atom(L, 0, 3, _, '## ') )).

%% the functions the places' code calls: each `coco_' word of the text
%% that a `(func NAME' line of the worktree's lib/ defines, with that
%% line and the `;;;' comment right above it, four lines at most (2.30.9:
%% the line of coco_arg alone hid "The caller derefs it"), 60 at most --
%% the operations the model may use, such as the operator tables' lookups
loop_callees_text(W, Files, Text, Callees) :-
    loop_tokens(Text, Toks0),
    sort(Toks0, Toks),
    include([T]>>sub_atom(T, 0, _, _, coco_), Toks, Cs),
    format(atom(Cmd), 'cd ''~w'' && grep -h -B4 -E "^ *(\\((static|inline|weak|cold)\\) )*\\(func coco_" lib/*.cicili', [W]),
    (   loop_sh(Cmd, 120, Out, 0) -> true ; Out = '' ),
    atomic_list_concat(Ls, '\n', Out),
    loop_def_comments(Ls, [], Defs),
    findall(Sig, ( member(C, Cs),
                   atom_concat('(func ', C, P0), atom_concat(P0, ' ', P),
                   once(( member(L-Cm, Defs), sub_atom(L, _, _, _, P) )),
                   \+ sub_atom(Text, _, _, _, L),
                   split_string(L, '', ' ', [L1]), atom_string(L2, L1),
                   append(Cm, [L2], SLs), atomic_list_concat(SLs, '\n', Sig) ),
            Sigs0),
    length(Sigs0, NS),
    (   NS > 60 -> length(Sigs, 60), append(Sigs, _, Sigs0) ; Sigs = Sigs0 ),
    findall(B, ( member(C, Cs), member(F, Files),
                 loop_short_body(W, F, C, B) ), Bodies0),
    length(Bodies0, NB),
    (   NB > 8 -> length(Bodies, 8), append(Bodies, _, Bodies0) ; Bodies = Bodies0 ),
    atomic_list_concat(Bodies, '\n', BT),
    (   Sigs == []
    ->  Callees = ''
    ;   atomic_list_concat(Sigs, '\n\n', ST),
        format(atom(Callees), '~n## The functions this code calls, as they are declared, each with its comment~n~n```~n~w~n```~n~n## Those of them of the same file, 30 lines or fewer, whole~n~n~w~n', [ST, BT])
    ).

%% each definition line of grep's output with the `;;;' lines right above
%% it (four at most), Line-Comments
loop_def_comments([], _, []).
loop_def_comments([L|Ls], Run, Out) :-
    loop_trim(L, T),
    (   sub_atom(L, _, _, _, '(func coco_'), \+ sub_atom(L, _, _, _, '(decl)'),
        sub_atom(T, 0, 1, _, '(')
    ->  length(Run, NR), Drop is max(0, NR - 4), length(Skip, Drop), append(Skip, Cm, Run),
        Out = [L-Cm|Out1], loop_def_comments(Ls, [], Out1)
    ;   sub_atom(T, 0, 2, _, ';;')
    ->  append(Run, [T], Run1), loop_def_comments(Ls, Run1, Out)
    ;   loop_def_comments(Ls, [], Out)
    ).

%% what the code of the places' files can call (2.30.9): the `(decl)'
%% declarations and the macros of the files each sees -- those its root
%% imports before it, and itself -- 300 at most, the file itself first and
%% then the others in their order
loop_brief_text(W, Files, Text) :-
    findall(F, ( member(F, Files), sub_atom(F, _, _, 0, '.cicili') ), Fs0),
    sort(Fs0, Fs),
    findall(V, ( member(F, Fs), loop_visible_files(W, F, Vs0, _),
                 ( append(Vs1, [F], Vs0) -> true ; Vs1 = Vs0 ),
                 ( V = F ; member(V, Vs1) ) ), Vs2),
    loop_uniq(Vs2, Vs),
    findall(V-Es, ( member(V, Vs), loop_file_brief(W, V, Es), Es \== [] ), VEs0),
    loop_brief_cap(VEs0, 300, VEs),
    (   VEs == []
    ->  Text = ''
    ;   findall(B, ( member(V-Es, VEs), atomic_list_concat(Es, '\n', ET),
                     format(atom(B), '### ~w~n~n```~n~w~n```~n', [V, ET]) ), Bs),
        atomic_list_concat(Bs, '\n', BT),
        findall(V, member(V-_, VEs), VNs), atomic_list_concat(VNs, ', ', VT),
        format(atom(Text), '~n## What this code can call: the declarations and the macros of the files it sees (~w)~n~nA function or a macro that is not here, in the places above, or in an edit of the same reply cannot be called from these places.~n~n~w', [VT, BT])
    ).

loop_brief_cap([], _, []).
loop_brief_cap([V-Es|VEs], N, Out) :-
    (   N =< 0
    ->  Out = []
    ;   length(Es, NE),
        (   NE > N -> length(Es1, N), append(Es1, _, Es) ; Es1 = Es ),
        N1 is N - NE,
        Out = [V-Es1|Out1],
        loop_brief_cap(VEs, N1, Out1)
    ).

%% a file's declarations, `(func NAME (PARAMS) (out T))', and its macros,
%% `(DEFMACRO NAME (PARAMS))', a line each
loop_file_brief(W, F, Es) :-
    atomic_list_concat([W, '/', F], Path),
    (   catch(read_file_to_codes(Path, Cs), _, fail)
    ->  atom_codes(T, Cs),
        atomic_list_concat(Ls, '\n', T),
        loop_brief_walk(Ls, Es)
    ;   Es = []
    ).

loop_brief_walk([], []).
loop_brief_walk([L|Rest], Es) :-
    (   sub_atom(L, B, _, _, '(decl) (func '), S is B + 7
    ->  sub_atom(L, S, _, 0, L0), loop_join_form(L0, Rest, E), Es = [E|Es1]
    ;   loop_trim(L, Tm), atom_concat('(DEFMACRO ', R0, Tm),
        loop_name_at(R0, N), atom_concat(N, R1, R0),
        loop_sexp(R1, Ps, _)
    ->  format(atom(E), '(DEFMACRO ~w ~w)', [N, Ps]), Es = [E|Es1]
    ;   Es = Es1
    ),
    loop_brief_walk(Rest, Es1).

%% a form that may go on over the next lines, joined to one line
loop_join_form(L0, Rest, E) :-
    loop_join_lines(L0, Rest, 3, J),
    split_string(J, " \t\n", " \t\n", Ws0), exclude([Q]>>string_length(Q, 0), Ws0, Ws),
    atomic_list_concat(Ws, ' ', E0),
    (   loop_sexp(E0, E, _) -> true ; E = E0 ).

loop_join_lines(J0, Rest, K, J) :-
    loop_brackets(J0, B),
    (   B =< 0 -> J = J0
    ;   K > 0, Rest = [L|Ls] -> atomic_list_concat([J0, ' ', L], J1), K1 is K - 1, loop_join_lines(J1, Ls, K1, J)
    ;   J = J0
    ).

%% a function's text, where its file defines it in 30 lines or fewer
loop_short_body(W, F, C, B) :-
    atomic_list_concat([W, '/', F], Path),
    catch(read_file_to_codes(Path, Cs), _, fail),
    atom_codes(A, Cs),
    atomic_list_concat(Ls, '\n', A),
    atom_concat('(func ', C, P0), atom_concat(P0, ' ', P),
    nth1(N, Ls, L), sub_atom(L, _, _, _, P), \+ sub_atom(L, _, _, _, '(decl)'), !,
    findall(X, ( nth1(K, Ls, X), K >= N, K < N + 31 ), Body0),
    loop_until_def(Body0, Body),
    length(Body, NL), NL =< 30,
    atomic_list_concat(Body, '\n', BT),
    format(atom(B), '```~n~w~n```~n', [BT]).

%% the "Cicili, as it is actually written" section of the checkout's
%% CLAUDE.md
loop_cicili_notes(C, Notes) :-
    atom_concat(C, '/CLAUDE.md', F),
    (   catch(read_file_to_codes(F, Cs), _, fail)
    ->  atom_codes(A, Cs),
        atomic_list_concat(Ls, '\n', A),
        (   nth1(N0, Ls, '## Cicili, as it is actually written')
        ->  findall(L, ( nth1(K, Ls, L), K >= N0, loop_section_line(Ls, N0, K) ), NLs),
            atomic_list_concat(NLs, '\n', Notes)
        ;   Notes = ''
        )
    ;   Notes = ''
    ).

%% Cicili's own guide for agents (2.31.3): the sections of the Cicili
%% checkout's SKILL.md on the language -- the model, the reading rules, the
%% clause index, functions and let, lib/ as the declaration source (to
%% 7.1, what the prelude loads) and (code ...) -- for the first live run of
%% stage 5 had the repository's notes alone, and wrote C in every reply
loop_cicili_skill(Options, Text) :-
    loop_opt(Options, cicili(Ci), '/home/user/cicili'),
    atom_concat(Ci, '/SKILL.md', F),
    catch(read_file_to_codes(F, Cs), _, fail), !,
    atom_codes(A, Cs),
    atomic_list_concat(Ls, '\n', A),
    loop_skill_lines(Ls, skip, Keep),
    atomic_list_concat(Keep, '\n', Text).
loop_cicili_skill(_, '').

loop_skill_lines([], _, []).
loop_skill_lines([L|Ls], S0, Out) :-
    (   sub_atom(L, 0, _, _, '## ')
    ->  ( loop_skill_section(L) -> S = keep ; S = skip )
    ;   sub_atom(L, 0, _, _, '### 7.2')
    ->  S = skip
    ;   S = S0
    ),
    (   S == keep -> Out = [L|Out1] ; Out = Out1 ),
    loop_skill_lines(Ls, S, Out1).

loop_skill_section(L) :-
    member(P, ['## 1.', '## 3.', '## 4.', '## 5.', '## 7.', '## 9.']),
    sub_atom(L, 0, _, _, P), !.

%% each place's text in the worktree as it stands: a definition from its
%% line to the next definition, 400 lines at most; a file named, its first
%% 200
loop_places_text(W, Item, Places, Text) :-
    findall(T, ( member(place(F, Name), Places), loop_place_text(W, Item, F, Name, T) ), Ts),
    atomic_list_concat(Ts, '\n', Text).

%% a file named: the lines around each line with a word of the item's
%% title (`operator' of "Postfix operators"), 12 each way
loop_place_text(W, Item, F, file, T) :- !,
    atomic_list_concat([W, '/', F], Path),
    catch(read_file_to_codes(Path, Cs), _, fail),
    atom_codes(A, Cs),
    atomic_list_concat(Ls, '\n', A),
    loop_title_words(Item, Words),
    findall(K, ( nth1(K, Ls, L), downcase_atom(L, LL),
                 member(Wd, Words), sub_atom(LL, _, _, _, Wd) ), Hits0),
    sort(Hits0, Hits),
    findall(K, ( member(H, Hits), between(-12, 12, D), K is H + D, K >= 1 ), Ks0),
    sort(Ks0, Ks1),
    length(Ls, NL),
    include([K]>>(K =< NL), Ks1, Ks),
    loop_windows(Ks, Ls, Body),
    format(atom(T), '## the lines of ~w that name the task (~w)~n~n```~n~w~n```~n', [F, Words, Body]).
loop_place_text(W, _, F, Name, T) :-
    atomic_list_concat([W, '/', F], Path),
    catch(read_file_to_codes(Path, Cs), _, fail),
    atom_codes(A, Cs),
    atomic_list_concat(Ls, '\n', A),
    (   Name == file
    ->  Start = 1, Max = 200
    ;   loop_pi(Name, _, _)
    ->  loop_def_line(Ls, Name, Start), Max = 40
    ;   loop_def_line(Ls, Name, Start), Max = 400
    ),
    findall(L, ( nth1(K, Ls, L), K >= Start, K < Start + Max ), Body0),
    loop_until_def(Body0, Body),
    atomic_list_concat(Body, '\n', BT),
    format(atom(T), '## ~w (~w, line ~w)~n~n```~n~w~n```~n', [Name, F, Start, BT]).

loop_def_line(Ls, Name, N) :-
    member(P, ['(func ', '(DEFMACRO ', '(DEFPARAMETER *']),
    atom_concat(P, Name, Pat),
    nth1(N, Ls, L),
    sub_atom(L, _, _, _, Pat),
    \+ sub_atom(L, _, _, _, '(decl)'), !.
loop_def_line(Ls, Name, N) :-
    loop_pi(Name, PN, _),
    format(atom(Head), '"~q(', [PN]),
    nth1(N, Ls, L),
    sub_atom(L, _, _, _, Head), !.
loop_def_line(Ls, Name, N) :-
    nth1(N, Ls, L),
    sub_atom(L, _, _, _, Name), !.

%% the words of a title, four letters or more, a plural's s off
loop_title_words(Item, Words) :-
    downcase_atom(Item, I),
    split_string(I, ' ,:;()', ' ,:;()', Ws0),
    findall(W, ( member(W0, Ws0), atom_string(W1, W0), atom_length(W1, L), L >= 4,
                 ( sub_atom(W1, B, 1, 0, s) -> sub_atom(W1, 0, B, _, W) ; W = W1 ) ),
            Words).

%% numbered lines, a gap between windows marked
loop_windows(Ks, Ls, Text) :-
    findall(X, ( nth1(I, Ks, K), nth1(K, Ls, L),
                 (   I > 1, I0 is I - 1, nth1(I0, Ks, KP), K =\= KP + 1
                 ->  format(atom(X), '...~n~w', [L])
                 ;   X = L
                 ) ),
            Xs),
    atomic_list_concat(Xs, '\n', Text).

%% the lines up to the next definition at the left margin or one indent in
loop_until_def([L|Ls], [L|Body]) :- loop_until_def_(Ls, Body).
loop_until_def_([], []).
loop_until_def_([L|Ls], Body) :-
    (   ( sub_atom(L, 0, _, _, '(DEFMACRO ') ; sub_atom(L, 0, _, _, '(DEFPARAMETER ')
        ; sub_atom(L, 0, _, _, '  (DEFMACRO ') ; sub_atom(L, 0, _, _, '  (DEFPARAMETER ')
        ; sub_atom(L, 0, _, _, '  (func ') ; sub_atom(L, 0, _, _, '  (static) (func ')
        ; sub_atom(L, 0, _, _, '  (static)') ; sub_atom(L, 0, _, _, '  (decl)')
        ; sub_atom(L, 0, _, _, '  (weak)') ; sub_atom(L, 0, _, _, '  (inline)') )
    ->  Body = []
    ;   Body = [L|B1], loop_until_def_(Ls, B1)
    ).

%% ---- the edits --------------------------------------------------------------------

%% loop_blocks(+Reply, -Blocks): edit(File, Search, Replace), in order
loop_blocks(Reply, Blocks) :-
    ( atom(Reply) -> A = Reply ; atom_codes(A, Reply) ),
    atomic_list_concat(Ls, '\n', A),
    loop_blocks_(Ls, none, Blocks).

loop_blocks_([], _, []).
loop_blocks_([L|Ls], File, Blocks) :-
    (   atom_concat('FILE:', F0, L)
    ->  split_string(F0, '', ' \t`', [FS]), atom_string(F, FS),
        loop_blocks_(Ls, F, Blocks)
    ;   loop_trim(L, '<<<<<<< SEARCH'), File \== none
    ->  loop_upto(Ls, '=======', S, Ls1),
        loop_upto(Ls1, '>>>>>>> REPLACE', R, Ls2),
        atomic_list_concat(S, '\n', ST),
        atomic_list_concat(R, '\n', RT),
        Blocks = [edit(File, ST, RT)|B1],
        loop_blocks_(Ls2, File, B1)
    ;   loop_blocks_(Ls, File, Blocks)
    ).

loop_upto([], _, [], []).
loop_upto([L|Ls], Mark, Before, After) :-
    (   loop_trim(L, Mark)
    ->  Before = [], After = Ls
    ;   Before = [L|B1], loop_upto(Ls, Mark, B1, After)
    ).

loop_trim(L, T) :- split_string(L, '', ' \t\r', [S]), atom_string(T, S).

loop_trim_nl(L, T) :- split_string(L, '', ' \t\r\n', [S]), atom_string(T, S).

%% each edit applied where its SEARCH part is found once; the others named
loop_apply(W, Blocks, Applied, Failed) :-
    loop_vocabulary(W, Blocks, Voc0),
    loop_voc_settle(Blocks, Voc0, Voc),
    loop_apply_(W, Voc, Blocks, Applied, Failed).

%% the names the reply defines, from the edits the checks keep alone: an
%% edit refused takes its definitions with it, and so the edits that call
%% them (2.30.6: the fourth live run's first edit defined a function and
%% called one nothing has; refused, its other edits called the function
%% it defined, and the build stopped there)
loop_voc_settle(Blocks, voc(P, K, D0, V), Voc) :-
    findall(F-N, ( member(edit(F, S, R), Blocks),
                 \+ loop_bracket_fault(F, S, R, _),
                 \+ loop_name_fault(voc(P, K, D0, V), F, S, R, _),
                 loop_defines(R, N) ), Ns),
    sort(Ns, D1),
    (   D1 == D0 -> Voc = voc(P, K, D0, V) ; loop_voc_settle(Blocks, voc(P, K, D1, V), Voc) ).

%% a name a text defines: a function or a macro
loop_defines(R, D) :-
    member(Form, ['(func ', '(DEFMACRO ']),
    sub_atom(R, B, FL, _, Form), S is B + FL,
    sub_atom(R, S, _, 0, Rest),
    loop_name_at(Rest, D).

loop_apply_(_, _, [], [], []).
loop_apply_(W, Voc, [edit(F, S, R)|Es], Applied, Failed) :-
    atomic_list_concat([W, '/', F], Path),
    (   loop_bracket_fault(F, S, R, Why)
    ->  Applied = A1, Failed = [Why|F1]
    ;   loop_form_fault(F, S, R, Why)
    ->  Applied = A1, Failed = [Why|F1]
    ;   loop_twice_fault(Path, F, S, R, Why)
    ->  Applied = A1, Failed = [Why|F1]
    ;   loop_order_fault(Path, F, S, R, Why)
    ->  Applied = A1, Failed = [Why|F1]
    ;   loop_name_fault(Voc, file(Path), F, S, R, Why)
    ->  Applied = A1, Failed = [Why|F1]
    ;   S == ''
    ->  loop_write_file(Path, R),
        Applied = [F|A1], Failed = F1
    ;   catch(read_file_to_codes(Path, Cs), _, fail),
        atom_codes(Text, Cs),
        aggregate_all(count, sub_atom(Text, _, _, _, S), 1)
    ->  sub_atom(Text, B, L, After, S), !,
        sub_atom(Text, 0, B, _, Pre),
        E is B + L,
        sub_atom(Text, E, After, 0, Post),
        atomic_list_concat([Pre, R, Post], New),
        loop_write_file(Path, New),
        Applied = [F|A1], Failed = F1
    ;   atom_length(S, SL), HL is min(SL, 120), sub_atom(S, 0, HL, _, Head0),
        format(atom(Why), '- ~w: `~w...`', [F, Head0]),
        Applied = A1, Failed = [Why|F1]
    ),
    loop_apply_(W, Voc, Es, A1, F1).

%% the names an edit may call (2.30.5): voc(Prefix, Known, Defined, Vis),
%% Prefix the first word of most of the repository's functions (coco),
%% Known every name of the tree's Cicili and C that begins with it,
%% Defined what the reply's own edits define, File-Name, and Vis, for each
%% Cicili file the reply edits that a root imports, File-v(Files, Names):
%% the files the root imports before it and the file itself, and the names
%% they hold, the ones it can call (2.30.9). No prefix, no check
loop_vocabulary(W, Blocks, voc(Prefix, Known, Defined, Vis)) :-
    format(atom(C1), 'cd ''~w'' && git grep -h -o -E "\\(func [A-Za-z][A-Za-z0-9]*[_-]" -- "*.cicili" 2>/dev/null', [W]),
    loop_sh(C1, 120, O1, _),
    atomic_list_concat(L1, '\n', O1),
    findall(P, ( member(L, L1), atom_concat('(func ', P0, L), atom_length(P0, N0), N0 > 1,
                 N1 is N0 - 1, sub_atom(P0, 0, N1, _, P) ), Ps),
    length(Ps, NPs),
    (   NPs > 0,
        msort(Ps, Sorted), clumped(Sorted, Counts),
        member(Prefix-K, Counts), K * 2 >= NPs
    ->  format(atom(C2), 'cd ''~w'' && git grep -h -o -E "~w[_-][A-Za-z0-9_-]+" -- "*.cicili" "*.c" "*.h" 2>/dev/null | sort -u', [W, Prefix]),
        loop_sh(C2, 120, O2, _),
        atomic_list_concat(L2, '\n', O2),
        exclude(==(''), L2, K0), sort(K0, Known),
        findall(G-D, ( member(edit(G, _, R), Blocks), loop_defines(R, D) ), Ds),
        sort(Ds, Defined),
        findall(F, ( member(edit(F, _, _), Blocks), sub_atom(F, _, _, 0, '.cicili') ), Fs0),
        sort(Fs0, Fs),
        findall(F-v(Vs, KV), ( member(F, Fs), loop_visible_files(W, F, Vs, root(_)),
                        loop_files_names(W, Vs, Prefix, KV) ), Vis)
    ;   Prefix = none, Known = [], Defined = [], Vis = []
    ).

%% the files a Cicili file can call into, in their order: where a root
%% imports it (`(import "./F")'), the files the root imports before it and
%% itself (root(R)); else the files it imports and itself (own)
loop_visible_files(W, F, Vs, How) :-
    format(atom(Cmd), 'cd ''~w'' && git grep -l -F ''(import "./~w")'' -- "*.cicili" 2>/dev/null', [W, F]),
    loop_sh(Cmd, 60, Out, _),
    atomic_list_concat(Rs0, '\n', Out), exclude(==(''), Rs0, Rs),
    (   Rs = [R|_]
    ->  loop_imports(W, R, Is),
        (   append(Before, [F|_], Is) -> append(Before, [F], Vs) ; Vs = [F] ),
        How = root(R)
    ;   loop_imports(W, F, Is),
        append(Is, [F], Vs0), sort(Vs0, Vs),
        How = own
    ).

%% the files a Cicili file imports, in order, as paths from the tree's top
loop_imports(W, R, Is) :-
    atomic_list_concat([W, '/', R], Path),
    (   catch(read_file_to_codes(Path, Cs), _, fail)
    ->  atom_codes(T, Cs),
        file_directory_name(R, D),
        atomic_list_concat(Ls, '\n', T),
        findall(I, ( member(L, Ls), sub_atom(L, B, _, _, '(import "./'), S is B + 11,
                     sub_atom(L, S, _, 0, Rest), once(sub_atom(Rest, E, _, _, '"')),
                     sub_atom(Rest, 0, E, _, I0),
                     ( D == '.' -> I = I0 ; atomic_list_concat([D, '/', I0], I) ) ), Is0),
        loop_uniq(Is0, Is)
    ;   Is = []
    ).

%% every name of the prefix the files hold, as an ordered set
loop_files_names(W, Fs, Prefix, Names) :-
    findall(Q, ( member(F, Fs), format(atom(Q), ' ''~w''', [F]) ), Qs),
    atomic_list_concat(Qs, QT),
    format(atom(Cmd), 'cd ''~w'' && grep -h -o -E "~w[_-][A-Za-z0-9_-]+"~w 2>/dev/null | sort -u', [W, Prefix, QT]),
    loop_sh(Cmd, 120, Out, _),
    atomic_list_concat(Ls, '\n', Out), exclude(==(''), Ls, Ns0),
    sort(Ns0, Names).

%% an edit of a Cicili file must call only names the repository has, the
%% reply defines, or its SEARCH part holds: a name of the repository's
%% prefix, called and found nowhere, refuses it (the third live run: two
%% builds stopped at `unknown symbol: coco_is_atom')
loop_name_fault(Voc, F, S, R, Why) :-
    loop_name_fault(Voc, all, F, S, R, Why).

%% Seen: the names the edited file calls or defines (file(Path): read
%% from it where a name is refused), or all. The names
%% the refusal offers are of them alone (2.30.8: the fifth live run's
%% attempt 27 took `coco_m_is_atom' from an earlier refusal's list, a
%% function of lib/module.cicili, which lib/syntax.cicili cannot call)
loop_name_fault(voc(Prefix, Known, Defined, Vis), Seen, F, S, R, Why) :-
    Prefix \== none,
    sub_atom(F, _, _, 0, '.cicili'),
    loop_called(R, Prefix, Called),
    loop_called(S, Prefix, Had),
    ( memberchk(F-v(_, KV), Vis) -> true ; KV = all ),
    findall(X-How, ( member(X, Called), \+ memberchk(X, Had), \+ loop_defined_for(F, X, Defined, Vis),
                     (   \+ ord_memberchk(X, Known) -> How = none
                     ;   KV \== all, \+ ord_memberchk(X, KV) -> How = unseen
                     ) ), Xs0),
    sort(Xs0, Xs),
    Xs = [X-How|_],
    (   Seen == all -> Offer = Known
    ;   Seen = file(Path) -> loop_file_names(Path, Prefix, Ns), ord_intersection(Known, Ns, Offer)
    ;   ord_intersection(Known, Seen, Offer)
    ),
    loop_name_like(Offer, Prefix, X, Like),
    (   Like == []
    ->  LikeText = 'No name this file calls holds the same words.'
    ;   atomic_list_concat(Like, ', ', LT),
        format(atom(LikeText), 'Names this file calls or defines with its words: ~w.', [LT])
    ),
    (   How == none
    ->  WhyX = 'which the repository does not have'
    ;   format(atom(WhyX), 'which ~w cannot call: only files after it have it', [F])
    ),
    atom_length(S, SL), HL is min(SL, 120), sub_atom(S, 0, HL, _, Head),
    format(atom(Why), '- ~w: `~w...` -- refused: it calls `~w`, ~w. ~w', [F, Head, X, WhyX, LikeText]).

%% a name an edit of the reply defines, for file F: one of F's own edits,
%% or of a file F sees (an edit may repeat a definition's line it does not
%% move: the definition stays in its file)
loop_defined_for(F, X, Defined, Vis) :-
    member(G-X, Defined),
    (   G == F -> true
    ;   memberchk(F-v(Vs, _), Vis) -> memberchk(G, Vs)
    ;   true
    ), !.

%% the names of the prefix a file calls or defines, as an ordered set
loop_file_names(Path, Prefix, Names) :-
    (   Prefix \== none,
        catch(read_file_to_codes(Path, Cs), _, fail)
    ->  atom_codes(T, Cs),
        loop_called(T, Prefix, Called),
        findall(D, ( loop_defines(T, D), atom_concat(Prefix, _, D) ), Ds),
        append(Called, Ds, Ns0), sort(Ns0, Names)
    ;   Names = []
    ).

%% the names of the prefix a text calls: each right after a bracket, a
%% line's comment apart
loop_called(Text, Prefix, Names) :-
    atomic_list_concat(Ls, '\n', Text),
    findall(N, ( member(L, Ls), ( sub_atom(L, B, _, _, ';') -> sub_atom(L, 0, B, _, Code) ; Code = L ),
                 sub_atom(Code, P, 1, _, '('), S is P + 1,
                 sub_atom(Code, S, _, 0, Rest), loop_name_at(Rest, N),
                 atom_concat(Prefix, Tail, N), sub_atom(Tail, 0, 1, _, Sep),
                 ( Sep == '_' ; Sep == '-' ) ), Ns),
    sort(Ns, Names).

%% the name a text begins with
loop_name_at(Text, Name) :-
    atom_codes(Text, Cs),
    loop_ident(Cs, NCs, _),
    NCs = [C0|_], C0 \== 0'-,
    atom_codes(Name, NCs).

%% the names of Known with every word of X but its prefix, the shortest
%% first, six at most
loop_name_like(Known, Prefix, X, Like) :-
    atom_concat(Prefix, Tail, X),
    split_string(Tail, "_-", "", Ws0),
    exclude([Q]>>string_length(Q, 0), Ws0, Ws),
    Ws \== [], !,
    findall(L-K, ( member(K, Known), K \== X,
                   split_string(K, "_-", "", KWs),
                   forall(member(Wd, Ws), memberchk(Wd, KWs)),
                   atom_length(K, L) ), LKs),
    (   LKs \== []
    ->  msort(LKs, Sorted),
        findall(K, member(_-K, Sorted), Ks)
    ;   %% none holds them all (2.31.2: coco_get_arg, where the module calls
        %% coco_m_arg): those that hold the most of them, the shortest first
        findall(NN-L-K, ( member(K, Known), K \== X,
                          split_string(K, "_-", "", KWs),
                          aggregate_all(count, ( member(Wd, Ws), memberchk(Wd, KWs) ), Nw), Nw > 0,
                          NN is -Nw, atom_length(K, L) ), NLKs),
        msort(NLKs, Sorted),
        findall(K, member(_-_-K, Sorted), Ks)
    ),
    length(Ks, NK), Take is min(NK, 6), length(Like, Take), append(Like, _, Ks).
loop_name_like(_, _, _, []).

%% ---- the probe (2.30.7) ----------------------------------------------------------
%%
%% An attempt that built and moved none of its part's goals says nothing of
%% why. The probe says what the functions the attempts added did: a copy
%% of the attempt's tree (a worktree of its own) in which each such
%% function is renamed NAME__probe and a function of the old name calls it
%% and writes its arguments and its answer on stderr, one line a call; the
%% copy built; each goal of the part that did not move run on it; the
%% calls made while the goal ran, counted and shown with their arguments
%% and answers, given to the next attempt.

%% the functions a branch added to the Cicili files since the base:
%% File-Name, a declaration apart
loop_probe_new(C, Base, Branch, FNs) :-
    format(atom(Args), 'diff ~w ~w -- "*.cicili"', [Base, Branch]),
    catch(repo_git(C, Args, Ls), _, Ls = []),
    loop_probe_new_(Ls, none, '+', Plus),
    loop_probe_new_(Ls, none, '-', Minus),
    findall(F-N, ( member(F-N, Plus), \+ memberchk(_-N, Minus) ), FNs0),
    sort(FNs0, FNs).

%% the functions whose definition line the diff's lines of Sign hold (a
%% function changed has its line on both sides)
loop_probe_new_([], _, _, []).
loop_probe_new_([L|Ls], F0, Sign, FNs) :-
    (   atom_concat('+++ b/', F, L)
    ->  loop_probe_new_(Ls, F, Sign, FNs)
    ;   ( sub_atom(L, 0, 3, _, '+++') ; sub_atom(L, 0, 3, _, '---') )
    ->  loop_probe_new_(Ls, F0, Sign, FNs)
    ;   F0 \== none, sub_atom(L, 0, 1, _, Sign), \+ sub_atom(L, _, _, _, '(decl)'),
        sub_atom(L, B, _, _, '(func '), S is B + 6, sub_atom(L, S, _, 0, Rest),
        loop_name_at(Rest, N)
    ->  FNs = [F0-N|FNs1], loop_probe_new_(Ls, F0, Sign, FNs1)
    ;   loop_probe_new_(Ls, F0, Sign, FNs)
    ).

%% a function's text with its probe: Text0 the file, Text the file with
%% NAME renamed NAME__probe and the wrapper after its body; fails where its
%% header is not read
loop_probe_wrap(Text0, Name, Text) :-
    atomic_list_concat(Ls, '\n', Text0),
    atom_concat('(func ', Name, Pat0), atom_concat(Pat0, ' ', Pat),
    nth1(I, Ls, L), sub_atom(L, LB, _, _, Pat), \+ sub_atom(L, _, _, _, '(decl)'), !,
    findall(X, ( nth1(K, Ls, X), K >= I ), Rest),
    loop_until_def(Rest, Body),
    length(Body, NB),
    atomic_list_concat(Body, '\n', BodyText),
    sub_atom(BodyText, PB, _, _, Pat),
    atom_length(Pat, PL), PA is PB + PL,
    sub_atom(BodyText, PA, _, 0, AfterName),
    loop_sexp(AfterName, ParamsText, After1),
    loop_params(ParamsText, Params),
    loop_trim_nl(After1, After2),
    (   sub_atom(After2, 0, _, _, '(out ')
    ->  loop_sexp(After2, OutText, _),
        sub_atom(OutText, 5, _, 1, OutType0), loop_trim_nl(OutType0, OutType)
    ;   OutType = void
    ),
    ( sub_atom(L, 0, LB, _, Lead), sub_atom(Lead, _, _, _, '(static)') -> St = '(static) ' ; St = '' ),
    loop_probe_wrapper(St, Name, ParamsText, Params, OutType, Wrapper),
    atom_concat(Pat0, '__probe ', NewPat),
    atomic_list_concat(Parts, Pat, L), atomic_list_concat(Parts, NewPat, L1),
    I0 is I - 1, length(Pre, I0), append(Pre, [_|_], Ls),
    IE is I + NB, findall(X, ( nth1(K, Ls, X), K >= IE ), Post),
    findall(X, ( nth1(K, Ls, X), K > I, K < IE ), Mid),
    append([Pre, [L1], Mid, [Wrapper], Post], Ls2),
    atomic_list_concat(Ls2, '\n', Text).

%% the balanced bracket a text begins with (after layout), and the rest
loop_sexp(Text, Sexp, Rest) :-
    loop_trim_nl(Text, T),
    atom_codes(T, [0'(|Cs]),
    loop_sexp_(Cs, 1, Got, RestCs),
    atom_codes(Sexp, [0'(|Got]),
    atom_codes(Rest, RestCs).

loop_sexp_([C|Cs], D0, [C|Got], Rest) :-
    (   C == 0'( -> D is D0 + 1 ; C == 0') -> D is D0 - 1 ; D = D0 ),
    (   D =:= 0 -> Got = [], Rest = Cs ; loop_sexp_(Cs, D, Got, Rest) ).

%% the parameters of a parameter list: p(TypeTokens, Name)
loop_params(Text, Params) :-
    sub_atom(Text, 1, _, 1, Inner),
    loop_param_list(Inner, Params).

loop_param_list(Text, Params) :-
    loop_trim_nl(Text, T),
    (   T == '' -> Params = []
    ;   loop_sexp(T, P, Rest),
        sub_atom(P, 1, _, 1, PI),
        split_string(PI, " \t\n", " \t\n", Ws0), exclude([Q]>>string_length(Q, 0), Ws0, Ws1),
        maplist([S, A]>>atom_string(A, S), Ws1, Ws),
        append(Type, [Name], Ws),
        Params = [p(Type, Name)|Ps],
        loop_param_list(Rest, Ps)
    ).

%% the wrapper: a function of the old name that calls NAME__probe and
%% writes the call on stderr
loop_probe_wrapper(St, Name, ParamsText, Params, OutType, W) :-
    findall(F-A, ( member(p(T, N), Params), loop_probe_fmt(T, N, F, A) ), FAs),
    findall(F, member(F-_, FAs), Fs), atomic_list_concat(Fs, ' ', FmtArgs),
    findall(A, member(_-A, FAs), As0), atomic_list_concat(As0, ' ', ArgsText),
    findall(N, member(p(_, N), Params), Ns), atomic_list_concat(Ns, ' ', CallArgs),
    atomic_list_concat([Name, '__probe'], Inner),
    (   OutType == void
    ->  atomic_list_concat(['  ', St, '(func ', Name, ' ', ParamsText, '\n',
                            '    (fprintf stderr "PROBE ', Name, '(', FmtArgs, ')\\n" ', ArgsText, ')\n',
                            '    (', Inner, ' ', CallArgs, '))\n'], W)
    ;   atomic_list_concat(TT, ' ', OutType),
        (   loop_probe_fmt(TT, probe_r, RF0, RA) -> atom_concat('probe_r=', RF, RF0) ; RF = '?', RA = '' ),
        atomic_list_concat(['  ', St, '(func ', Name, ' ', ParamsText, ' (out ', OutType, ')\n',
                            '    (let ((', OutType, ' probe_r . #''(', Inner, ' ', CallArgs, ')))\n',
                            '      (fprintf stderr "PROBE ', Name, '(', FmtArgs, ') -> ', RF, '\\n" ', ArgsText, ' ', RA, ')\n',
                            '      (return probe_r)))\n'], W)
    ).

%% how an argument is written: a text as %s, a number as %ld or %g, any
%% other pointer not at all
loop_probe_fmt(T, N, F, A) :-
    (   ( T == [char, '*'] ; T == [const, char, '*'] )
    ->  atom_concat(N, '=%s', F), format(atom(A), '(? ~w ~w "(null)")', [N, N])
    ;   memberchk('*', T)
    ->  fail
    ;   T = [Ty], memberchk(Ty, [double, float])
    ->  atom_concat(N, '=%g', F), format(atom(A), '(cast double ~w)', [N])
    ;   last(T, Ty), memberchk(Ty, [int, long, short, char, uchar, unsigned, bool,
                                    u8, u16, u32, u64, i8, i16, i32, i64, size_t, ssize_t])
    ->  atom_concat(N, '=%ld', F), format(atom(A), '(cast long ~w)', [N])
    ).

%% the probe of attempt K, made once, where attempt N begins from K's tree
%% and K moved none of its part's goals: keep/TASK/probe-K.txt
loop_probe_make(Task, Options, N) :-
    (   loop_good_attempt(Task, N, K),
        loop_probe_file(Task, Options, K, PF),
        \+ exists_file(PF),
        loop_probe_wanted(Task, K, Part, Ids)
    ->  catch(loop_probe(Task, Options, K, Part, Ids, Text), E,
              ( print_message(error, E), Text = '' )),
        atom_codes(Text, Cs),
        write_file_from_codes(PF, Cs)
    ;   true
    ).

loop_probe_file(Task, Options, K, PF) :-
    loop_keep_dir(Task, Options, Dir),
    format(atom(PF), '~w/probe-~w.txt', [Dir, K]).

%% the probe's text for attempt N: the probe of the tree it begins from
loop_probe_text(Task, Options, N, Text) :-
    (   loop_good_attempt(Task, N, K),
        loop_probe_file(Task, Options, K, PF),
        exists_file(PF)
    ->  read_file_to_codes(PF, Cs), atom_codes(Text, Cs)
    ;   Text = ''
    ).

%% attempt K worked on Part, built, and moved none of its goals: Ids the
%% goals of Part that differ after it
loop_probe_wanted(Task, K, Part, Ids) :-
    loop_data(Task, focus(K), Part),
    loop_data(Task, tested(K), results(R, After, _, _, _)),
    loop_measured(R), After \== unknown,
    loop_acc_before(Task, K, Before),
    loop_data(Task, planned, plan(_, _, _, _, _, Parts)),
    loop_data(Task, specified, spec(SF, _, _, _, _)),
    loop_read_kept(SF, spec(_, _, Prelude, Goals)-_),
    loop_read_kept(R, Facts),
    Ctx = ctx(Prelude, Facts),
    loop_part_count(Parts, Goals, Ctx, Part, Before, N0),
    loop_part_count(Parts, Goals, Ctx, Part, After, N1),
    N1 >= N0, N1 > 0,
    findall(Id, ( member(Id, After), memberchk(g(Id, G, _, _), Goals),
                  loop_goal_class(Ctx, Parts, Id, G, P1), P1 == Part ), Ids).

%% the goals that differed before attempt K: the last measure before it
loop_acc_before(Task, K, Before) :-
    loop_rows(Task, Rows),
    findall(A, ( member(_-tested(K0)-results(R, A, _, _, _), Rows), K0 < K,
                 loop_measured(R), A \== unknown ), As),
    (   last(As, Before) -> true ; loop_data(Task, specified, spec(_, _, _, Before, _)) ).

loop_probe(Task, Options, K, Part, Ids, Text) :-
    memberchk(checkout(C), Options),
    memberchk(base(Base), Options),
    loop_data(Task, worktree, W),
    atom_concat(W, '-probe', WP),
    atomic_list_concat(['loop/', Task, '/', K], Branch),
    (   exists_directory(WP)
    ->  loop_git(WP, ['checkout -q -f --detach ', Branch], _)
    ;   loop_git(C, ['worktree add -q --detach ''', WP, ''' ', Branch], _)
    ),
    loop_probe_new(C, Base, Branch, FNs),
    findall(Nm, ( member(F-Nm, FNs), loop_probe_apply(WP, F, Nm) ), Wrapped0),
    sort(Wrapped0, Wrapped),
    (   Wrapped == []
    ->  Text = ''
    ;   loop_build([work(WP)|Options], [make], Out),
        (   Out == ok
        ->  loop_data(Task, specified, spec(SF, _, _, _, _)),
            loop_read_kept(SF, spec(_, _, Prelude, Goals)-_),
            loop_library([work(WP)|Options], Lib),
            atom_concat(WP, '/cocolog', Bin),
            findall(T, ( member(Id, Ids), memberchk(g(Id, G, _, _), Goals),
                         loop_probe_goal(WP, Bin, Lib, Prelude, Id, G, Lines),
                         loop_probe_summary(G, Wrapped, Lines, T) ), Ts),
            atomic_list_concat(Ts, '\n', Body),
            findall(Q, ( member(Nm, Wrapped), format(atom(Q), '`~w`', [Nm]) ), Qs),
            atomic_list_concat(Qs, ', ', NamesText),
            format(atom(Text), '~n## What the functions the attempts added did (a probe of attempt ~w)~n~nAttempt ~w built and moved none of the ~w goals below. In a copy of its tree each function the attempts added (~w) wrote its arguments (a number or a text; no other pointer) and its answer at each call. These are the calls made while each goal ran; a function not called was not reached.~n~n~w~n', [K, K, Part, NamesText, Body])
        ;   Text = ''
        )
    ).

loop_probe_apply(WP, F, Nm) :-
    atomic_list_concat([WP, '/', F], Path),
    read_file_to_codes(Path, Cs), atom_codes(T0, Cs),
    loop_probe_wrap(T0, Nm, T1),
    atom_codes(T1, Cs1),
    write_file_from_codes(Path, Cs1).

%% the probe lines one goal's run wrote between its two marks
loop_probe_goal(WP, Bin, Lib, Prelude, Id, G, Lines) :-
    format(atom(PF), '~w/probe_~w.pl', [WP, Id]),
    findall(D, ( member(P, Prelude), format(atom(D), ':- ~w.~n', [P]) ), Ds),
    format(atom(M), 'main :- format(user_error, "PROBE-GOAL~~n", []), catch((~w -> true ; true), _, true), format(user_error, "PROBE-END~~n", []).~n', [G]),
    atomic_list_concat(Ds, D1), atom_concat(D1, M, Prog),
    atom_codes(Prog, Cs), write_file_from_codes(PF, Cs),
    format(atom(Cmd), 'cd ''~w'' && COCOLOG_LIBRARY=''~w'' timeout 60 ''~w'' -s ''~w'' 2>&1 >/dev/null | sed -n ''/^PROBE-GOAL/,/^PROBE-END/p'' | grep ''^PROBE '' | head -5000', [WP, Lib, Bin, PF]),
    loop_sh(Cmd, 120, Out, _),
    atomic_list_concat(Ls0, '\n', Out),
    exclude(==(''), Ls0, Lines).

%% a goal's calls of each probed function: how many, and the most made
%% ones, six at most, each with how often
loop_probe_summary(G, Names, Lines, T) :-
    findall(L, ( member(Nm, Names),
                 atomic_list_concat(['PROBE ', Nm, '('], P),
                 findall(Rest, ( member(Ln, Lines), atom_concat(P, R0, Ln), atom_concat('(', R0, Rest) ), Calls),
                 length(Calls, NC),
                 (   NC =:= 0
                 ->  format(atom(L), '- `~w`: not called', [Nm])
                 ;   msort(Calls, Sorted), clumped(Sorted, Cl),
                     findall(NK-Cx, ( member(Cx-Kx, Cl), NK is -Kx ), NCl0), msort(NCl0, NCl),
                     length(NCl, NN), Take is min(NN, 6), length(Show, Take), append(Show, _, NCl),
                     findall(S, ( member(NK-Cx, Show), Kx is -NK, format(atom(S), '`~w` x~w', [Cx, Kx]) ), Ss),
                     atomic_list_concat(Ss, '; ', SsT),
                     ( NN > Take -> More = '; ...' ; More = '' ),
                     format(atom(L), '- `~w`: ~w call(s): ~w~w', [Nm, NC, SsT, More])
                 ) ), Ls),
    atomic_list_concat(Ls, '\n', LT),
    format(atom(T), '### `~w`~n~n~w~n', [G, LT]).

%% an edit must not define a name the file defines already (2.31.4): the
%% second live run of stage 5 built three trees whose function stood
%% twice, and Cicili stopped each at `inner exists'. A name the REPLACE
%% part defines (a function or a variable of the file's top) that the
%% file would hold more than once after the edit -- its count in the file,
%% less its count in the SEARCH part, plus its count in the REPLACE part --
%% is refused, saying where to change it
loop_twice_fault(Path, F, S, R, Why) :-
    sub_atom(F, _, _, 0, '.cicili'),
    S \== '',
    catch(read_file_to_codes(Path, Cs), _, fail),
    atom_codes(Text, Cs),
    loop_code_text(R, CR),
    loop_top_defs(CR, DR),
    DR \== [],
    loop_code_text(S, CS), loop_top_defs(CS, DS),
    loop_code_text(Text, CT), loop_top_defs(CT, DT),
    sort(DR, Ns0),
    findall(N, ( member(N, Ns0),
                 aggregate_all(count, member(N, DT), NT),
                 aggregate_all(count, member(N, DS), NS),
                 aggregate_all(count, member(N, DR), NR),
                 NT - NS + NR > 1 ), Ns),
    Ns \== [],
    atomic_list_concat(Ns, ', ', NsT),
    atom_length(R, RL), HL is min(RL, 120), sub_atom(R, 0, HL, _, Head),
    format(atom(Why), '- ~w: `~w...` -- refused: it defines ~w again, which the file defines already (in the places above): change the definition where it stands, in an edit whose SEARCH part is its lines', [F, Head, NsT]).

%% an edit must not call a function of its file before the file defines or
%% declares it (2.31.5): the third live run of stage 5 put th_create3
%% before th_create, which it called, and Cicili stopped twice at `unknown
%% symbol: th_create'. In the file as the edit leaves it, a name the
%% REPLACE part calls whose first definition (a function of the file's
%% top) comes after the call, with no declaration before the call, is
%% refused, saying the declaration to write
loop_order_fault(Path, F, S, R, Why) :-
    sub_atom(F, _, _, 0, '.cicili'),
    S \== '',
    catch(read_file_to_codes(Path, Cs), _, fail),
    atom_codes(Text, Cs),
    aggregate_all(count, sub_atom(Text, _, _, _, S), 1),
    sub_atom(Text, B, SL, _, S), !,
    sub_atom(Text, 0, B, _, Pre), E is B + SL, sub_atom(Text, E, _, 0, Post),
    atomic_list_concat([Pre, R, Post], T2),
    loop_code_mask(T2, C2),
    atom_length(Pre, P0), atom_length(R, RL), P1 is P0 + RL,
    sub_atom(C2, P0, RL, _, CR),
    loop_call_heads(CR, Calls0), sort(Calls0, Calls),
    findall(N-Hd, ( member(N, Calls),
                    atom_concat('(func ', N, FH0), atom_concat(FH0, ' ', FH),
                    loop_first_def(C2, FH, D, Hd), D > P0,
                    once(( sub_atom(C2, CP, _, _, '('), CP >= P0, CP < P1,
                           CP1 is CP + 1, sub_atom(C2, CP1, NL, _, N), atom_length(N, NL),
                           NE is CP1 + NL, \+ ( sub_atom(C2, NE, 1, _, Ch), loop_ident_atom(Ch) ),
                           CP < D )),
                    atom_concat('(decl) ', FH, DH),
                    \+ ( sub_atom(C2, DP, _, _, DH), DP < CP ) ), NHs),
    NHs \== [],
    findall(T, ( member(N-Hd, NHs), format(atom(T), '`~w` (write `(decl) ~w` before the call, or put this code after its definition)', [N, Hd]) ), Ts),
    atomic_list_concat(Ts, '; ', TT),
    atom_length(R, RL2), HL is min(RL2, 120), sub_atom(R, 0, HL, _, Head),
    format(atom(Why), '- ~w: `~w...` -- refused: it calls a function of this file before the file defines or declares it, and Cicili wants a function defined or declared before its first use: ~w', [F, Head, TT]).

%% a text with its comments and the insides of its strings made spaces:
%% its code, each character where it stood
loop_code_mask(Text, Code) :-
    atom_codes(Text, Cs),
    loop_cm(Cs, Ds),
    atom_codes(Code, Ds).

loop_cm([], []).
loop_cm([C|Cs], Ds) :-
    (   C == 0';
    ->  loop_cm_line([C|Cs], Ds, Ds1, R), loop_cm(R, Ds1)
    ;   C == 34
    ->  Ds = [34|Ds1], loop_cm_str(Cs, Ds1, Ds2, R), loop_cm(R, Ds2)
    ;   Ds = [C|Ds1], loop_cm(Cs, Ds1)
    ).

loop_cm_line([], T, T, []).
loop_cm_line([C|Cs], D0, D, R) :-
    (   C == 10 -> D0 = D, R = [C|Cs]
    ;   D0 = [32|D1], loop_cm_line(Cs, D1, D, R)
    ).

loop_cm_str([], D, D, []).
loop_cm_str([C|Cs], D0, D, R) :-
    (   C == 92, Cs = [_|Cs1] -> D0 = [32, 32|D1], loop_cm_str(Cs1, D1, D, R)
    ;   C == 34 -> D0 = [34|D], R = Cs
    ;   D0 = [32|D1], loop_cm_str(Cs, D1, D, R)
    ).

%% the first top definition of a function in a code text: its offset and
%% its header, (func NAME (PARAMS) (out TYPE))
loop_first_def(Code, FH, D, Hd) :-
    sub_atom(Code, D, _, _, FH),
    D7 is D - 7, ( D7 >= 0 -> sub_atom(Code, D7, 7, _, Bf) ; Bf = '' ), Bf \== '(decl) ',
    sub_atom(Code, D, _, 0, Rest), loop_sexp(Rest, Fm, _),
    sub_atom(Fm, 1, _, 1, In), loop_items(In, [func, Nm, Ps, O|_]),
    sub_atom(O, 0, 5, _, '(out '), !,
    format(atom(Hd), '(func ~w ~w ~w)', [Nm, Ps, O]).

loop_ident_atom(Ch) :- atom_codes(Ch, [C]), loop_ident_code(C).

%% the names a code text calls: each word right after a `('
loop_call_heads(Code, Names) :-
    atom_codes(Code, Cs),
    loop_call_heads_(Cs, Names).

loop_call_heads_([], []).
loop_call_heads_([C|Cs], Ns) :-
    (   C == 0'(, loop_ident(Cs, W, Rest), W = [W0|_], W0 \== 0'-, \+ ( W0 >= 0'0, W0 =< 0'9 )
    ->  atom_codes(N, W), Ns = [N|Ns1], loop_call_heads_(Rest, Ns1)
    ;   loop_call_heads_(Cs, Ns)
    ).

%% the names a code text defines: each `(func NAME' not declared alone
%% ((decl) on its line) and each `(var ... NAME' (its last word before
%% its value or its array)
loop_top_defs(Code, Names) :-
    atomic_list_concat(Ls, '\n', Code),
    findall(N, ( member(L, Ls), \+ sub_atom(L, _, _, _, '(decl)'),
                 sub_atom(L, B, _, _, '(func '), S is B + 6,
                 sub_atom(L, S, _, 0, Rest), loop_name_at(Rest, N) ), Fs),
    findall(N, ( sub_atom(Code, B, _, _, '(var '), sub_atom(Code, B, _, 0, Rest),
                 loop_sexp(Rest, V, _), sub_atom(V, 1, _, 1, In), loop_items(In, Is),
                 ( append(Pre, ['.'|_], Is) -> true ; Pre = Is ),
                 exclude([X]>>( sub_atom(X, 0, 1, _, '[') ; sub_atom(X, 0, 1, _, '(') ; X == '*' ), Pre, Ws),
                 last(Ws, N) ), Vs),
    append(Fs, Vs, Names).

%% an edit of a Cicili file must be Cicili (2.31.2): the live run of stage
%% 5 wrote C into its six replies -- `(&' in three, C in `(code ...)' in
%% three, a value a call makes bound with no `. #'` in two, NULL in one --
%% and three of them went to a build that failed. The code of the REPLACE
%% part (its comments dropped, its strings emptied) is held to the forms
%% below: an edit that breaks one more often than its SEARCH part did is
%% refused, saying what Cicili writes. Each of the six is refused now.
loop_form_fault(F, S, R, Why) :-
    sub_atom(F, _, _, 0, '.cicili'),
    loop_code_text(S, CS),
    loop_code_text(R, CR),
    findall(M, ( loop_form_msg(K, M),
                 aggregate_all(count, loop_form_hit(F, CR, K), NR),
                 aggregate_all(count, loop_form_hit(F, CS, K), NS),
                 NR > NS ), Ms),
    Ms \== [],
    atomic_list_concat(Ms, ' ', MT),
    atom_length(R, RL), HL is min(RL, 120), sub_atom(R, 0, HL, _, Head),
    format(atom(Why), '- ~w: `~w...` -- refused: not Cicili: ~w', [F, Head, MT]).

loop_form_msg(local, 'A local whose value a call makes is (TYPE NAME . #''(f x)), as `(size_t a . #''(coco_m_arg e g 0))''; (TYPE NAME) alone has no value.').
loop_form_msg(aof, 'The address of x is (aof x), never (& x).').
loop_form_msg(nil, 'A null pointer is nil, never NULL.').
loop_form_msg(code, 'A loadable module is Cicili over its SDK: no C in (code "...") (the repository''s rule).').
loop_form_msg(proto, 'A declaration alone is (decl) (func NAME (PARAMS) (out TYPE)); a (func ...) with no body is a second definition of NAME.').

%% each place a form is broken, once
loop_form_hit(_, Code, local) :-
    sub_atom(Code, P, _, _, '(let ('), S is P + 5,
    sub_atom(Code, S, _, 0, Rest), loop_sexp(Rest, BL, _),
    sub_atom(BL, 1, _, 1, Inner), loop_items(Inner, Bs),
    member(B, Bs), loop_bad_binding(B).
loop_form_hit(_, Code, aof) :-
    sub_atom(Code, _, _, _, '(&').
loop_form_hit(_, Code, nil) :-
    loop_code_idents(Code, Ws), member('NULL', Ws).
loop_form_hit(F, Code, code) :-
    sub_atom(F, 0, _, _, 'modules/'),
    sub_atom(Code, _, _, _, '(code "').
%% (2.31.5: the third live run of stage 5 forward-declared th_create
%% three times with no (decl))
loop_form_hit(_, Code, proto) :-
    atomic_list_concat(Ls, '\n', Code),
    member(L, Ls), \+ sub_atom(L, _, _, _, '(decl)'),
    sub_atom(L, B, _, _, '(func '), sub_atom(L, B, _, 0, Rest),
    loop_sexp(Rest, Fm, _),
    sub_atom(Fm, 1, _, 1, In), loop_items(In, [func, _, Ps, O]),
    sub_atom(Ps, 0, 1, _, '('), sub_atom(O, 0, 5, _, '(out ').

%% a binding that gives its name a call's value with no `. #''': its items
%% hold no `.' and its last is a list, or the item after its `.' is a list
loop_bad_binding(B) :-
    sub_atom(B, 0, 1, _, '('),
    sub_atom(B, 1, _, 1, In),
    loop_items(In, Is),
    Is = [_, _|_],
    (   \+ memberchk('.', Is)
    ->  last(Is, L), sub_atom(L, 0, 1, _, '(')
    ;   append(_, ['.', V], Is), sub_atom(V, 0, 1, _, '(')
    ).

%% the items of a list's text: a list whole, #'(...) whole, a string
%% whole, else a word up to layout or a bracket
loop_items(Text, Items) :-
    loop_trim_nl(Text, T),
    (   T == ''
    ->  Items = []
    ;   sub_atom(T, 0, 1, _, '(')
    ->  loop_sexp(T, S, Rest), Items = [S|Is], loop_items(Rest, Is)
    ;   sub_atom(T, 0, 3, _, '#''(')
    ->  sub_atom(T, 2, _, 0, T2), loop_sexp(T2, S0, Rest), atom_concat('#''', S0, S),
        Items = [S|Is], loop_items(Rest, Is)
    ;   sub_atom(T, 0, 1, _, '"')
    ->  sub_atom(T, 1, _, 0, T1), ( sub_atom(T1, E, _, _, '"') -> true ; atom_length(T1, E) ),
        E1 is E + 2, sub_atom(T, 0, E1, _, S), sub_atom(T, E1, _, 0, Rest),
        Items = [S|Is], loop_items(Rest, Is)
    ;   atom_codes(T, Cs), loop_word(Cs, WCs, RCs),
        ( WCs == [] -> RCs = [_|R2], atom_codes(Rest, R2), loop_items(Rest, Items)
        ; atom_codes(S, WCs), atom_codes(Rest, RCs), Items = [S|Is], loop_items(Rest, Is) )
    ).

loop_word([C|Cs], [C|W], R) :-
    \+ code_type(C, space), C \== 0'(, C \== 0'), !,
    loop_word(Cs, W, R).
loop_word(Cs, [], Cs).

%% the code of a text: its comments dropped and each string emptied, the
%% quotes kept, so a word in a comment or a string is no code
loop_code_text(Text, Code) :-
    atom_codes(Text, Cs),
    loop_ct(Cs, Ds),
    atom_codes(Code, Ds).

loop_ct([], []).
loop_ct([C|Cs], Ds) :-
    (   C == 0';
    ->  loop_skip_line(Cs, R), Ds = [10|Ds1], loop_ct(R, Ds1)
    ;   C == 34
    ->  loop_skip_str(Cs, R), Ds = [34, 34|Ds1], loop_ct(R, Ds1)
    ;   Ds = [C|Ds1], loop_ct(Cs, Ds1)
    ).

%% the words of a code text: its identifiers
loop_code_idents(Code, Ws) :-
    atom_codes(Code, Cs),
    loop_ident_runs(Cs, Runs),
    findall(W, ( member(R, Runs), atom_codes(W, R) ), Ws).

%% an edit of a Cicili file must leave its brackets as they were: the
%% REPLACE part balanced as the SEARCH part is (a new file, to 0). A
%% bracket inside a string, a comment or a character's escape is none.
loop_bracket_fault(F, S, R, Why) :-
    sub_atom(F, _, _, 0, '.cicili'),
    loop_brackets(S, BS),
    loop_brackets(R, BR),
    BS =\= BR,
    atom_length(S, SL), HL is min(SL, 120), sub_atom(S, 0, HL, _, Head),
    format(atom(Why), '- ~w: `~w...` -- refused: its SEARCH part leaves ~w bracket(s) open and its REPLACE part ~w', [F, Head, BS, BR]).

loop_brackets(Text, B) :-
    atom_codes(Text, Cs),
    loop_br(Cs, 0, B).

loop_br([], B, B).
loop_br([C|Cs], B0, B) :-
    (   C == 0';
    ->  loop_skip_line(Cs, R), loop_br(R, B0, B)
    ;   C == 34
    ->  loop_skip_str(Cs, R), loop_br(R, B0, B)
    ;   C == 0'#, Cs = [92, _|R]
    ->  loop_br(R, B0, B)
    ;   C == 0'(
    ->  B1 is B0 + 1, loop_br(Cs, B1, B)
    ;   C == 0')
    ->  B1 is B0 - 1, loop_br(Cs, B1, B)
    ;   loop_br(Cs, B0, B)
    ).

loop_skip_line([], []).
loop_skip_line([C|Cs], R) :-
    (   C == 10 -> R = Cs ; loop_skip_line(Cs, R) ).

loop_skip_str([], []).
loop_skip_str([C|Cs], R) :-
    (   C == 92, Cs = [_|Cs1] -> loop_skip_str(Cs1, R)
    ;   C == 34 -> R = Cs
    ;   loop_skip_str(Cs, R)
    ).

loop_write_file(Path, Text) :-
    file_directory_name(Path, D),
    format(atom(Cmd), 'mkdir -p ''~w''', [D]),
    loop_sh(Cmd, 60, _, _),
    atom_codes(Text, Cs),
    write_file_from_codes(Path, Cs).

%% ---- the writer -----------------------------------------------------------------------

%% test/files/SLUG.pl: the specification's goals, run by both systems
%% under the files case, each answer's formal part printed
loop_write_test(W, Slug, spec(Item, _, Prelude, Goals), Path) :-
    findall(G, ( member(g(_, G, B, _), Goals), B \== pre ), Gs),
    loop_list_text(Prelude, PT),
    loop_list_text(Gs, GT),
    oracle_runner_clauses(Clauses),
    format(atom(Runner),
           '''$o_dq''(codes).~n''$o_prelude''(~w).~n''$o_goals''(~w).~n''$o_limit''(10).~n''$o_forms''([formal]).~n~w',
           [PT, GT, Clauses]),
    format(atom(Head),
           '%  ~w, as swipl 9.0.4 answers it. Run by BOTH systems, output\n%  compared byte for byte. Written by the reasoning''s loop from the\n%  specification of NOTDONE.md''s item (its coding/repo/notdone.pl):\n%  each goal is read as text by each system and its answer printed.\n\n',
           [Item]),
    atom_concat(Head, Runner, Text),
    atomic_list_concat([W, '/test/files/', Slug, '.pl'], Path),
    loop_write_file(Path, Text).

%% a list of atoms, one an indented line
loop_list_text([], '[]') :- !.
loop_list_text(Xs, Text) :-
    findall(L, ( member(X, Xs), format(atom(L), '    ~q', [X]) ), Ls),
    atomic_list_concat(Ls, ',\n', Body),
    format(atom(Text), '[~n~w~n]', [Body]).

loop_write_docs(Task, Options, W, N, Version, Files) :-
    memberchk(item(Item), Options),
    loop_version_bump(Task, W, Options, Version, VFiles),
    ( Version == none -> VT = 'no version' ; VT = Version ),
    loop_data(Task, specified, spec(_, NA0, NR0, _, _)),
    loop_data(Task, tested(N), results(_, _, _, Cases, Cost1)),
    loop_data(Task, based, built(_, Cost0)),
    loop_calls(Task, Calls),
    findall(P-C, ( loop_row(Task, _, patched(_), patch(_, _, _, _, model(_, P, C))) ), PCs),
    findall(P, member(P-_, PCs), Ps), sum_list(Ps, PT),
    findall(C, member(_-C, PCs), Cs), sum_list(Cs, CT),
    loop_data(Task, planned, plan(Kind, _, _, _, Slug, _)),
    findall(Ca, member(Ca-_, Cases), CaseNames),
    findall(T, ( member(Ca, CaseNames),
                 ( Ca = lesson(LN), loop_lesson_file(W, LN, LRel) -> format(atom(T), '`cocolog run ~w main`', [LRel])
                 ; atom(Ca), atom_concat('files:', F, Ca) -> format(atom(T), '`cocolog -s test/files.pl -- ~w`', [F])
                 ; format(atom(T), '`cocolog -s test/run.pl -- ~w`', [Ca]) ) ), CaseTexts),
    %% (2.49.0) where the item comes from, what the model gave, the kind
    format(atom(From0), 'NOTDONE.md''s item "~w"', [Item]),
    loop_opt(Options, from(From), From0),
    (   loop_data(Task, written, written(WParts)), memberchk(kind(WK), Options)
    ->  kind_message(WK, WParts, WrittenT)
    ;   WrittenT = ''
    ),
    (   memberchk(kind(library(_, _)), Options)
    ->  LessonT = 'the lesson and its row in the tutorials'' README, '
    ;   LessonT = ''
    ),
    (   memberchk(knowledge(facts), Options)
    ->  (   Calls =:= 0, loop_facts_cached(Task)
        ->  CacheT = ' (its facts were the answers an earlier run''s questions got, read from the cache)'
        ;   CacheT = ''
        ),
        format(atom(ModelT), 'The model wrote no code: it was asked ~w call(s) of facts~w (prompt tokens ~w, completion tokens ~w), and every line of the change is the reasoning''s, in ~w attempt(s): ~w~wthe specification, the test file, this entry and the version.', [Calls, CacheT, PT, CT, N, WrittenT, LessonT])
    ;   format(atom(ModelT), 'The model wrote the edits of the code: attempts ~w, calls ~w, prompt tokens ~w, completion tokens ~w.', [N, Calls, PT, CT])
    ),
    (   memberchk(kind(library(KN, _)), Options)
    ->  format(atom(KindT), 'swipl''s library(~w) carried, as lib/swipl carries swipl''s others, with the lesson the repository''s rule asks of a new library', [KN])
    ;   format(atom(KindT), '~q', [Kind])
    ),
    atomic_list_concat(CaseTexts, ', ', CasesText),
    loop_cost_text(Cost0, C0T),
    loop_cost_text(Cost1, C1T0),
    loop_cost_limit_text(Options, C1T0, C1T),
    format(atom(Entry),
           '~n## ~w, as swipl''s (~w)~n~n~w, done by the reasoning''s loop (its coding/repo/loop.pl). ~w The specification is the reasoning''s (its coding/repo/notdone.pl): ~w goal(s) that swipl 9.0.4 answered otherwise before, and ~w that it answered the same. Now every goal is answered as swipl answers it, none of the second set moved, and test/files/~w.pl holds them all, run by both systems. The change''s kind: ~w.~n~nThe cost of a start and of a consult, in instructions (callgrind): ~w before, ~w after. The binary measured carries the version before this entry''s.~n~nPROVED: ~w green.~n',
           [Item, VT, From, ModelT, NA0, NR0, Slug, KindT, C0T, C1T, CasesText]),
    atom_concat(W, '/STATUS.md', SPath),
    read_file_to_codes(SPath, SCs), atom_codes(SA, SCs),
    atom_concat(SA, Entry, SNew),
    loop_write_file(SPath, SNew),
    loop_docs_out(W, Options, Item, VT, NDone),
    loop_notes_write(Task, W, Options, Item, VT, NFiles),
    append([['STATUS.md'|VFiles], NDone, NFiles], Files).

%% (2.79.0) FINALIZING, the notes: each file the change adds that a
%% session must find (loop_found_file/1) gets a row in the map of where
%% things are of the file the repository's notes rule names (Cocolog's
%% CLAUDE.md: "## Where things are"), a directory under modules/ or
%% library/ one row; a path the map names already gets none. A map that
%% is not there is made at the file's end. No rule or no such file, no
%% note and no file.
loop_notes_write(Task, W, Options, Item, VT, [NF]) :-
    loop_data(Task, planned, plan(_, _, Rules, _, _, _)),
    memberchk(rule(notes, NF, _, _), Rules),
    memberchk(base(Base), Options),
    loop_git(W, ['diff --name-status ', Base, ' HEAD'], Status),
    findall(P, ( loop_added(Status, P0), loop_found_file(P0), loop_notes_path(P0, P) ), Ps0),
    sort(Ps0, Ps), Ps \== [],
    atomic_list_concat([W, '/', NF], NPath),
    catch(read_file_to_codes(NPath, Cs), _, fail),
    atom_codes(T0, Cs),
    loop_notes_rows(T0, Ps, Item, VT, T),
    T \== T0, !,
    loop_write_file(NPath, T).
loop_notes_write(_, _, _, _, _, []).

%% the path a row names: a module's or a library's directory, else the file
loop_notes_path(P, D) :-
    (   member(Top, ['modules/', 'library/']), atom_concat(Top, R, P),
        sub_atom(R, B, _, _, '/')
    ->  sub_atom(R, 0, B, _, Nm), atomic_list_concat([Top, Nm, '/'], D)
    ;   D = P
    ).

%% the text with a row for each path the map does not name, after its
%% last row
loop_notes_rows(T0, Ps, Item, VT, T) :-
    atomic_list_concat(Ls, '\n', T0),
    findall(R, ( member(P, Ps),
                 format(atom(Q), '`~w`', [P]), \+ ( member(L, Ls), sub_atom(L, 0, 1, _, '|'), sub_atom(L, _, _, _, Q) ),
                 ( VT == 'no version' -> VW = '' ; format(atom(VW), ', ~w', [VT]) ),
                 format(atom(R), '| ~w | added for ~w by the reasoning''s loop (STATUS.md~w) |', [Q, Item, VW]) ),
            Rows),
    (   Rows == []
    ->  T = T0
    ;   nth1(H, Ls, '## Where things are'),
        nth1(F, Ls, LF), F > H, sub_atom(LF, 0, 1, _, '|')
    ->  loop_table_end(Ls, F, E),
        length(Before, E), append(Before, After, Ls),
        append([Before, Rows, After], Ls1),
        atomic_list_concat(Ls1, '\n', T)
    ;   atomic_list_concat(Rows, '\n', RT),
        ( sub_atom(T0, _, 1, 0, '\n') -> Sep = '' ; Sep = '\n' ),
        format(atom(T), '~w~w~n## Where things are~n~n| path | what |~n|---|---|~n~w~n', [T0, Sep, RT])
    ).

%% the line number of a table's last row, its first row at F
loop_table_end(Ls, F, E) :-
    F1 is F + 1,
    (   nth1(F1, Ls, L), sub_atom(L, 0, 1, _, '|') -> loop_table_end(Ls, F1, E) ; E = F ).

%% (2.51.0) the cost after, and the limit it was held to
loop_cost_limit_text(Options, T0, T) :-
    (   memberchk(cost_limit(CL), Options)
    ->  format(atom(T), '~w (the limit ~w % above)', [T0, CL])
    ;   T = T0
    ).

loop_cost_text(cost(S, C), T) :- !,
    format(atom(T), '~w and ~w', [S, C]).
loop_cost_text(_, 'not measured').

%% (2.63.0) FINALIZING: the version bumped where the repository says it has
%% one (the owner: "Version bumping is one of finalizing processes if the
%% repo has version specified somewhere"): the plan's rule(version, File,
%% ...), which repo_discover/3 reads from the repository's rules
%% (Cocolog's CLAUDE.md: cocolog.cicili's coco_version_text). No rule, no
%% version: Version none and no file
loop_version_bump(Task, W, Options, Version, [File]) :-
    loop_data(Task, planned, plan(_, _, Rules, _, _, _)),
    memberchk(rule(version, File, _, _), Rules),
    loop_bump(W, File, Options, Version), !.
loop_version_bump(_, _, _, none, []).

%% the patch of the version in File, or its minor for a new feature: the
%% first line that names a version and holds one, X.Y.Z
loop_bump(W, File, Options, Version) :-
    atomic_list_concat([W, '/', File], P),
    read_file_to_codes(P, Cs), atom_codes(A, Cs),
    atomic_list_concat(Ls, '\n', A),
    (   nth1(I, Ls, L), downcase_atom(L, LD), sub_atom(LD, _, _, _, version),
        loop_semver_in(L, B, Old, X, Y, Z), B > 0, B0 is B - 1, sub_atom(L, B0, 1, _, Q), memberchk(Q, ['"', '\''])
    ->  true
    ;   nth1(I, Ls, L), downcase_atom(L, LD), sub_atom(LD, _, _, _, version),
        loop_semver_in(L, B, Old, X, Y, Z)
    ), !,
    atom_number(Y, YN), atom_number(Z, ZN),
    (   memberchk(version(minor), Options)
    ->  Y1 is YN + 1, Z1 = 0
    ;   Y1 = YN, Z1 is ZN + 1
    ),
    atomic_list_concat([X, Y1, Z1], '.', Version),
    atom_length(Old, OL),
    sub_atom(L, 0, B, _, Before), E is B + OL, sub_atom(L, E, _, 0, After),
    atomic_list_concat([Before, Version, After], L1),
    nth1(I, Ls, _, Rest), nth1(I, Ls1, L1, Rest),
    atomic_list_concat(Ls1, '\n', ANew),
    loop_write_file(P, ANew).

%% the first X.Y.Z of a line, its offset: digits, a dot, digits, a dot,
%% digits, no digit or dot around it
loop_semver_in(L, B, Old, X, Y, Z) :-
    sub_atom(L, B, 1, _, C), char_type(C, digit(_)),
    ( B =:= 0 -> true ; B0 is B - 1, sub_atom(L, B0, 1, _, P), \+ char_type(P, digit(_)), P \== '.' ),
    sub_atom(L, B, _, 0, R),
    loop_digits(R, X, R1), sub_atom(R1, 0, 1, _, '.'), sub_atom(R1, 1, _, 0, R2),
    loop_digits(R2, Y, R3), sub_atom(R3, 0, 1, _, '.'), sub_atom(R3, 1, _, 0, R4),
    loop_digits(R4, Z, R5),
    \+ ( sub_atom(R5, 0, 1, _, N), ( char_type(N, digit(_)) ; N == '.' ) ),
    atomic_list_concat([X, Y, Z], '.', Old), !.

loop_digits(A, D, Rest) :-
    atom_codes(A, Cs), loop_digit_codes(Cs, Ds, RCs), Ds \== [],
    atom_codes(D, Ds), atom_codes(Rest, RCs).
loop_digit_codes([C|Cs], [C|Ds], R) :- C >= 0'0, C =< 0'9, !, loop_digit_codes(Cs, Ds, R).
loop_digit_codes(Cs, [], Cs).


%% the item's lines out of NOTDONE.md, and the notes section it points to
loop_notdone_out(W, _, Item, Files) :-
    atom_concat(W, '/NOTDONE.md', P),
    read_file_to_codes(P, Cs), atom_codes(A, Cs),
    atomic_list_concat(Lines, '\n', A),
    nd_items(Lines, Items),
    (   memberchk(item(Item, _, _, L0, _, Notes), Items)
    ->  findall(K, ( nth1(K, Lines, _), K >= L0, loop_item_line(Lines, L0, K) ), IKs),
        (   Notes \== '', atom_concat('## ', Notes, Head), nth1(N0, Lines, Head)
        ->  findall(K, ( nth1(K, Lines, _), K >= N0, loop_section_line(Lines, N0, K) ), NKs)
        ;   NKs = []
        ),
        append(IKs, NKs, Out),
        findall(L, ( nth1(K, Lines, L), \+ memberchk(K, Out) ), Keep),
        atomic_list_concat(Keep, '\n', New),
        loop_write_file(P, New),
        Files = ['NOTDONE.md']
    ;   Files = []
    ).

loop_message(Task, Options, Version0, Msg) :-
    ( Version0 == none -> Version = 'no version' ; Version = Version0 ),
    memberchk(item(Item), Options),
    loop_last_attempt(Task, N),
    loop_calls(Task, Calls),
    (   loop_data(Task, written, written(Parts)), memberchk(kind(K), Options)
    ->  kind_message(K, Parts, Written)
    ;   Written = ''
    ),
    (   memberchk(kind(library(_, _)), Options)
    ->  LessonT = 'the lesson and its row in the tutorials'' README, '
    ;   LessonT = ''
    ),
    (   memberchk(knowledge(facts), Options)
    ->  %% (2.42.0) the model gave facts alone, or nothing
        format(atom(Msg),
               '~w, as swipl''s (~w) [skip ci]~n~nDone by the reasoning''s loop (task ~w) in ~w attempt(s): the model wrote no code, and was asked ~w call(s) of facts; ~w~wthe specification, the test file, this entry and the version are the reasoning''s.~n~nCo-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>~nClaude-Session: https://claude.ai/code/session_01EkPCW2dfiprQH9XBksScDa~n',
               [Item, Version, Task, N, Calls, Written, LessonT])
    ;   format(atom(Msg),
               '~w, as swipl''s (~w) [skip ci]~n~nNOTDONE.md''s item, done by the reasoning''s loop (task ~w): the model wrote the code''s edits in ~w attempt(s) and ~w call(s); the specification, the test file, ~wthis entry and the version are the reasoning''s.~n~nCo-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>~nClaude-Session: https://claude.ai/code/session_01EkPCW2dfiprQH9XBksScDa~n',
               [Item, Version, Task, N, Calls, Written])
    ).

%% the deterministic share: the writers' lines over all the lines of the
%% commit -- the model's are the attempts' diff but for the writer's test
%% file; the kind's writers' (2.31.1) are the written step's diff
loop_share(ModelStat, DocStat, WrittenStat, share(Writer, Model, Pct)) :-
    loop_numstat(ModelStat, MFiles),
    loop_numstat(DocStat, DFiles),
    findall(L, ( member(F-L, MFiles), \+ sub_atom(F, 0, _, _, 'test/files/') ), MLs),
    sum_list(MLs, Model),
    findall(L, ( member(F-L, MFiles), sub_atom(F, 0, _, _, 'test/files/') ), TLs),
    sum_list(TLs, TL),
    findall(L, member(_-L, DFiles), DLs),
    sum_list(DLs, DL),
    loop_numstat(WrittenStat, WFiles),
    findall(L, member(_-L, WFiles), WLs),
    sum_list(WLs, WL),
    Writer is TL + DL + WL,
    Total is Writer + Model,
    (   Total =:= 0 -> Pct = 0 ; Pct is round(1000 * Writer / Total) / 10 ).

loop_numstat(Lines, Files) :-
    findall(F-L, ( member(Ln, Lines),
                   atomic_list_concat([A, D, F], '\t', Ln),
                   atom_number(A, AN), atom_number(D, DN),
                   L is AN + DN ),
            Files).

%% ---- the measure of a loop --------------------------------------------------------

loop_measure(Task, measure(State, Attempts, Calls, Tokens, Share, Acc0-Acc, Broken)) :-
    %% (2.64.0) the lessons are a note of the closing: the state is the
    %% step before them
    loop_rows(Task, Rows0),
    findall(S, ( member(_-S-_, Rows0), S \== lessons ), Ss), last(Ss, State),
    findall(N, loop_row(Task, _, patched(N), _), Ns),
    length(Ns, Attempts),
    loop_calls(Task, Calls),
    findall(P+C, loop_row(Task, _, patched(_), patch(_, _, _, _, model(_, P, C))), Ts),
    foldl([P+C, S0, S1]>>(S1 is S0 + P + C), Ts, 0, Tokens),
    (   loop_data(Task, documented, docs(_, _, _, Share)) -> true ; Share = none ),
    loop_data(Task, specified, spec(_, Acc0, _, _, _)),
    (   findall(A-B, ( loop_row(Task, _, tested(_), results(_, A, B, _, _)), A \== unknown ), Rs),
        last(Rs, A-B)
    ->  length(A, Acc), length(B, Broken)
    ;   Acc = Acc0, Broken = 0
    ).

%% (2.49.0) the lesson of a library in the worktree: tutorials/library/NN-Name.pl
loop_lesson_file(W, Name, Rel) :-
    atom_concat(W, '/tutorials/library', Dir),
    catch(directory_files(Dir, Fs), _, fail),
    atomic_list_concat(['-', Name, '.pl'], Suffix),
    member(F, Fs), atom_concat(_, Suffix, F),
    atom_concat(Pre, Suffix, F), catch(atom_number(Pre, _), _, fail), !,
    atom_concat('tutorials/library/', F, Rel).

%% (2.49.0) the cases of the files a kind's writers touched beyond its
%% own (a library carry's acknowledgements, part(lint_ack, F, _)), each
%% run with the attempt's: a test fixture's case (test/D/F.pl, test/D.pl's
%% case D; test/files/B.pl, files:B) and a lesson's (lesson(B)), once
loop_touched_cases(Task, Options, Cases) :-
    memberchk(work(W), Options),
    (   loop_data(Task, written, written(Parts)) -> true ; Parts = [] ),
    findall(C, ( member(part(lint_ack, F, _), Parts), loop_file_case(W, F, C) ), Cs0),
    list_to_set(Cs0, Cases).

loop_file_case(_, F, C) :-
    atom_concat('test/files/', B0, F), file_name_extension(B, pl, B0), !,
    atom_concat('files:', B, C).
loop_file_case(W, F, D) :-
    atom_concat('test/', R, F), atomic_list_concat([D, _], '/', R), !,
    atomic_list_concat([W, '/test/', D, '.pl'], P), exists_file(P).
loop_file_case(_, F, lesson(B)) :-
    atom_concat('tutorials/library/', B0, F), file_name_extension(N, pl, B0),
    atomic_list_concat([_|Rs], '-', N), Rs \== [], !,
    atomic_list_concat(Rs, '-', B).

%% (2.52.0) a carried library's mentions in COMPAT.md, each marked as
%% carried since the version: its lists of what is not there name the
%% library (library(random) in "Useful to add", item 1, and in the
%% arithmetic section's last lines), and a carry that leaves them says
%% what is no longer true. Files is ['COMPAT.md'] where one was marked.
loop_compat_carried(W, Name, Version, Files) :-
    atom_concat(W, '/COMPAT.md', P),
    (   exists_file(P)
    ->  read_file_to_codes(P, Cs), atom_codes(T0, Cs),
        format(atom(Mention), '`library(~w)`', [Name]),
        format(atom(Mark), ' (carried since ~w)', [Version]),
        atomic_list_concat(Parts, Mention, T0),
        loop_compat_join(Parts, Mention, Mark, T),
        (   T == T0 -> Files = [] ; loop_write_file(P, T), Files = ['COMPAT.md'] )
    ;   Files = []
    ).

%% the parts put back together, a mark after each mention not marked yet
loop_compat_join([P], _, _, P) :- !.
loop_compat_join([P, Q|Ps], Mention, Mark, T) :-
    (   sub_atom(Q, 0, _, _, ' (carried since ') -> M = Mention ; atom_concat(Mention, Mark, M) ),
    loop_compat_join([Q|Ps], Mention, Mark, T1),
    atomic_list_concat([P, M, T1], T).

%% (2.52.0) the documents the entry's commit changes beside STATUS.md:
%% NOTDONE.md's item out, and a carried library's mentions in COMPAT.md
%% marked carried
loop_docs_out(W, Options, Item, Version, Files) :-
    loop_notdone_out(W, Options, Item, NDone),
    (   memberchk(kind(library(CN, _)), Options)
    ->  loop_compat_carried(W, CN, Version, CFs), append(NDone, CFs, Files)
    ;   Files = NDone
    ).

%% (2.52.0) what the entry says of facts no request was sent for
loop_cache_text(Task, Calls, T) :-
    (   Calls =:= 0, loop_facts_cached(Task)
    ->  T = ' (its facts were the answers an earlier run''s questions got, read from the cache)'
    ;   T = ''
    ).

%% (2.52.0) an attempt asked no request and had facts: the cache gave them
loop_facts_cached(Task) :-
    loop_row(Task, _, patched(_), patch(FF, _, _, _, model(0, _, _))),
    catch(loop_read_kept(FF, Fs), _, fail),
    Fs = [_|_], !.

%% coding/repo/loop.pl -- THE LOOP THE REASONING OWNS (2.30.0;
%% REPOSITORY-PLAN.md, stage 4).
%%
%% One task of Cocolog's NOTDONE.md, done by the reasoning: OpenCode is not
%% used, and the model writes the patch and nothing else. Each step is a row
%% of the knowledge base, loop_row(Task, N, Step, Data), so under `cocolog
%% --embed' a loop stopped at any step goes on from its last row in another
%% process (loop_run/1). A text too long for a row (a reply, a build's log)
%% is a file of the task's keep directory, which the row names.
%%
%%     chosen          the task's configuration, the base commit resolved
%%     worktree        a git worktree of the checkout at the base
%%     based           the base built (make, or the modules the
%%                     configuration names) and its costs measured
%%     specified       notdone.pl's specification, measured on the base:
%%                     the acceptance and regression sets
%%     planned         the places to change (the notes' plan and the item's
%%                     spans, found in the repository model), the change's
%%                     kind, its rules, the cases to run
%%     patched(N)      the model's edits, applied on a branch of their own
%%                     (loop/TASK/N, from the attempt before it), with the
%%                     writer's test file: test/files/SLUG.pl, the
%%                     specification's goals run by both systems
%%     built(N)        make where lib/, the root, embed/ or client/ moved;
%%                     a module's build where modules/M/ did
%%     tested(N)       the specification measured again, the regression set
%%                     held, the cases, the costs
%%     accepted(N)     every goal answered as swipl, none of the regression
%%                     set moved, every case green
%%     given_up(Why)   the rounds or the calls ran out; the attempts stay
%%     documented      the writer: STATUS.md's entry, the item out of
%%                     NOTDONE.md, the version, one commit of the whole
%%     committed       the branch fast-forwarded to it (and pushed, where
%%                     the configuration says)
%%
%%     loop_start(+Task, +Options)    a new loop, run to its end or a stop
%%     loop_run(+Task)                go on from the last row
%%     loop_rows(+Task, -Rows)        N-Step-Data, in order
%%     loop_measure(+Task, -Measure)  the plan's measure of a loop's rows
%%
%% Options: checkout(Dir), branch(B), base(Commit) (the branch's head),
%% spec_commit(Commit) (whose NOTDONE.md has the item: the base),
%% item(Title), proposals([F-Batch, ...]), work(Dir), keep(Dir), rounds(R)
%% (3), calls(K) (4, the model's calls at most), base_build(make |
%% modules([M, ...])), binary(Path) (where no make runs: the build to
%% run), cases(Cs), slug(S), version(patch | minor), commit(none | local |
%% push), stop_after(Step), cicili(Dir), ziguratip(Dir), consult(File)
%% (the file whose consult is the cost measured), seconds(S).

:- use_module(library(process)).
:- use_module(library(reasoning/coding/repo/oracle)).
:- use_module(library(reasoning/coding/repo/discover)).
:- use_module(library(reasoning/coding/repo/notdone)).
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
loop_next(_, _, specified, planned).
loop_next(_, _, planned, patched(1)).
loop_next(Task, _, patched(N), Next) :-
    (   loop_data(Task, patched(N), patch(_, _, _, nothing, _))
    ->  Next = tested(N)
    ;   Next = built(N)
    ).
loop_next(_, _, built(N), tested(N)).
loop_next(Task, Options, tested(N), Next) :-
    loop_data(Task, tested(N), R),
    (   R = results(MF, [], [], Cases, _), MF \= build_failed(_),
        \+ member(_-red, Cases)
    ->  Next = accepted(N)
    ;   loop_opt(Options, rounds(Rounds), 3),
        loop_opt(Options, calls(Calls), 4),
        loop_calls(Task, Used),
        (   N >= Rounds -> Next = given_up(rounds(N))
        ;   Used >= Calls -> Next = given_up(calls(Used))
        ;   N1 is N + 1, Next = patched(N1)
        )
    ).
loop_next(_, _, accepted(_), documented).
loop_next(_, Options, documented, Next) :-
    (   loop_opt(Options, commit(Commit), none), Commit \== none
    ->  Next = committed
    ;   Next = done
    ).
loop_next(_, _, committed, done).
loop_next(_, _, given_up(_), done).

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
    ->  loop_costs(Options, Cost),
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
    memberchk(checkout(C), Options),
    memberchk(base(Base), Options),
    loop_opt(Options, spec_commit(SC), Base),
    memberchk(item(Item), Options),
    repo_discover(C, Base, Facts),
    nd_lines(C, SC, Lines),
    nd_items(Lines, Items),
    memberchk(item(Item, _, _, _, ISpans, Notes), Items),
    loop_plan_spans(Lines, Notes, PSpans),
    findall(S, ( member(S-_, ISpans) ; member(S, PSpans) ), Spans0),
    sort(Spans0, Spans),
    findall(place(F, Name), ( member(S, Spans), loop_place(Facts, S, F, Name) ), Places0),
    sort(Places0, Places),
    loop_kind(Places, Kind),
    findall(rule(K, W, What, Ev),
            ( loop_obligation(Kind, K),
              memberchk(rule(K, obligation(W, What), Ev), Facts) ),
            Rules),
    loop_slug(Options, Item, Slug),
    loop_opt(Options, cases(Cases0), []),
    atom_concat('files:', Slug, FileCase),
    append(Cases0, [FileCase], Cases),
    loop_note(Task, planned, plan(Kind, Places, Rules, Cases, Slug)).

loop_do(Task, Options, patched(N)) :-
    loop_data(Task, worktree, W),
    loop_data(Task, planned, plan(Kind, Places, Rules, _, Slug)),
    loop_data(Task, specified, spec(SpecFile, _, _, _, _)),
    loop_read_kept(SpecFile, Spec-_),
    memberchk(base(Base), Options),
    (   N =:= 1
    ->  From = Base
    ;   N0 is N - 1, atomic_list_concat(['loop/', Task, '/', N0], From)
    ),
    atomic_list_concat(['loop/', Task, '/', N], Branch),
    loop_git(W, ['checkout -q -f -B ', Branch, ' ', From], _),
    loop_prompt(Task, Options, N, Kind, Places, Rules, Spec, System, User),
    reason_live_stats(S0),
    (   catch(lv_ask(loop_patch, System, User, Reply), E, (print_message(error, E), fail))
    ->  true
    ;   Reply = ''
    ),
    reason_live_stats(S1),
    loop_stats_delta(S0, S1, Model),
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
    (   loop_data(Task, built(N), build(_, failed(F)))
    ->  loop_note(Task, tested(N), results(build_failed(F), unknown, [], [], none))
    ;   loop_data(Task, specified, spec(SpecFile, _, _, _, Reg0)),
        loop_read_kept(SpecFile, Spec-_),
        loop_measure_spec(Options, Spec, Facts),
        notdone_sets(Facts, Acc, Reg),
        subtract(Reg0, Reg, Broken),
        loop_keep(Task, Options, 'measure.pl', Facts, MF),
        loop_data(Task, planned, plan(_, _, _, Cases, _)),
        findall(Case-V, ( member(Case, Cases), loop_case(Options, Case, V) ), CaseVs),
        loop_costs(Options, Cost),
        loop_note(Task, tested(N), results(MF, Acc, Broken, CaseVs, Cost))
    ).

loop_do(Task, _, accepted(N)) :-
    loop_note(Task, accepted(N), attempt(N)).

loop_do(Task, _, given_up(Why)) :-
    loop_note(Task, given_up(Why), kept).

loop_do(Task, Options, documented) :-
    loop_data(Task, worktree, W),
    memberchk(base(Base), Options),
    loop_last_attempt(Task, N),
    loop_git(W, ['diff --numstat ', Base, ' HEAD'], ModelStat0),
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
    loop_share(ModelStat0, DocStat, Options, Share),
    loop_note(Task, documented, docs(Sha, Version, DocFiles, Share)).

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

loop_last_attempt(Task, N) :-
    findall(K, loop_row(Task, _, accepted(K), _), Ks),
    last(Ks, N).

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
    ;   format(atom(Tail), 'tail -60 ''~w''', [Log]),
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
loop_costs(Options, Cost) :-
    loop_binary(Options, Bin),
    loop_library(Options, Lib),
    memberchk(work(W), Options),
    loop_opt(Options, consult(CF), 'library/xml.pl'),
    (   \+ memberchk(costs(no), Options),
        loop_sh('command -v valgrind >/dev/null 2>&1', 30, _, 0)
    ->  loop_ir(W, Lib, Bin, 'query true', Start),
        format(atom(R), 'run ~w true', [CF]),
        loop_ir(W, Lib, Bin, R, Consult),
        Cost = cost(Start, Consult)
    ;   Cost = none
    ).

loop_ir(W, Lib, Bin, Args, Ir) :-
    format(atom(Cmd), 'cd ''~w'' && COCOLOG_LIBRARY=''~w'' valgrind --tool=callgrind --callgrind-out-file=/dev/null ''~w'' --local ~w 2>&1 >/dev/null | grep "Collected"', [W, Lib, Bin, Args]),
    (   loop_sh(Cmd, 600, Out, 0),
        atomic_list_concat(Parts, ' ', Out),
        last(Parts, L0),
        split_string(L0, '', ' \n', [S]),
        number_string(Ir, S)
    ->  true
    ;   Ir = none
    ).

loop_stats_delta(S0, S1, model(Calls, Prompt, Completion)) :-
    loop_stat(S0, S1, calls, Calls),
    loop_stat(S0, S1, prompt_tokens, Prompt),
    loop_stat(S0, S1, completion_tokens, Completion).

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

%% the code spans of the notes' plan subsection (`### The plan')
loop_plan_spans(_, '', []) :- !.
loop_plan_spans(Lines, Notes, Spans) :-
    atom_concat('## ', Notes, Head),
    (   nth1(N0, Lines, Head)
    ->  findall(L, ( nth1(N, Lines, L), N > N0 ), After),
        loop_plan_part(After, out, Part),
        findall(S, ( member(L, Part), nd_spans(L, Ss), member(S, Ss) ), Spans)
    ;   Spans = []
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
    nd_pi(S, Name, Arity),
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

loop_prompt(Task, Options, N, Kind, Places, Rules, Spec, System, User) :-
    loop_data(Task, worktree, W),
    memberchk(checkout(C), Options),
    loop_cicili_notes(C, Notes),
    atomic_list_concat(
        [ 'You change Cocolog, a Prolog system written in Cicili (Lisp-syntax C), so that it answers as SWI-Prolog 9.0.4 does. Your answer is edits and nothing else, each a block:',
          '',
          'FILE: path/from/the/repository/root',
          '<<<<<<< SEARCH',
          'lines copied exactly from the file as it stands, enough to be found once',
          '=======',
          'the lines that take their place',
          '>>>>>>> REPLACE',
          '',
          'An empty SEARCH part makes a new file of the REPLACE part. Do not edit STATUS.md, NOTDONE.md, COMPAT.md, CLAUDE.md, the version or test/files/: the reasoning writes them. Keep every change behind what the task needs: a program that uses none of it must take exactly the paths it takes now.',
          '',
          'How Cicili is written (the repository''s notes):',
          '',
          Notes
        ], '\n', System),
    memberchk(item(Item), Options),
    loop_task_text(Options, Item, TaskText),
    Spec = spec(_, _, Prelude, Goals),
    (   N =:= 1
    ->  Broken = [], Before = ''
    ;   N0 is N - 1,
        loop_data(Task, tested(N0), results(R, _, Broken0, Cases, _)),
        loop_data(Task, patched(N0), patch(_, _, Failed, _, _)),
        loop_repair_text(R, Failed, Cases, Before),
        ( Broken0 == unknown -> Broken = [] ; Broken = Broken0 )
    ),
    loop_known_measure(Task, Acc, Facts),
    loop_goal_lines(Facts, Goals, Acc, 60, AccText),
    loop_goal_lines(Facts, Goals, Broken, 30, BrokenText),
    loop_places_text(W, Places, PlacesText),
    findall(L, ( member(rule(_, Where, What, evidence(F, Ln)), Rules),
                 format(atom(L), '- ~w: ~w (~w:~w)', [Where, What, F, Ln]) ), RLs),
    atomic_list_concat(RLs, '\n', RulesText),
    atomic_list_concat(Prelude, '\n', PreText),
    (   BrokenText == ''
    ->  Repair = Before
    ;   atomic_list_concat([Before, '\n## Goals that answered as swipl before and do not now\n\n', BrokenText, '\n'], Repair)
    ),
    format(atom(User),
           '# The task: ~w~n~n~w~n~n# The change~n~nIts kind: ~q. The repository''s rules for it, kept by the reasoning where they are documents:~n~w~n~n# What swipl 9.0.4 answers and this build does not~n~nEach goal runs after these declarations, in a fresh process, read as text by each system:~n~w~n~nAn answer is answers(Solutions, Output) or error(Formal), written as write_canonical/1 writes it.~n~n~w~n~w~n# The places to change, as they stand now~n~n~w~n',
           [Item, TaskText, Kind, RulesText, PreText, AccText, Repair, PlacesText]).

%% the goals that differ by the last measure there is, and its facts
loop_known_measure(Task, Acc, Facts) :-
    findall(R-A, ( loop_row(Task, _, tested(_), results(R, A, _, _, _)), R \= build_failed(_) ), Ms),
    (   last(Ms, R-Acc)
    ->  loop_read_kept(R, Facts)
    ;   loop_data(Task, specified, spec(SF, _, _, Acc, _)),
        loop_read_kept(SF, _-Facts)
    ).

loop_repair_text(R, Failed, Cases, Text) :-
    (   R = build_failed(F)
    ->  read_file_to_codes(F, Cs), atom_codes(Log, Cs),
        format(atom(T1), '~n## The last attempt did not build~n~n```~n~w~n```~n', [Log])
    ;   T1 = ''
    ),
    (   Failed == [] -> T2 = ''
    ;   atomic_list_concat(Failed, '\n', FT),
        format(atom(T2), '~n## Edits of the last attempt that were not applied (their SEARCH part was not found once)~n~n~w~n', [FT])
    ),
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

%% each place's text in the worktree as it stands: a definition from its
%% line to the next definition, 400 lines at most; a file named, its first
%% 200
loop_places_text(W, Places, Text) :-
    findall(T, ( member(place(F, Name), Places), loop_place_text(W, F, Name, T) ), Ts),
    atomic_list_concat(Ts, '\n', Text).

loop_place_text(W, F, Name, T) :-
    atomic_list_concat([W, '/', F], Path),
    catch(read_file_to_codes(Path, Cs), _, fail),
    atom_codes(A, Cs),
    atomic_list_concat(Ls, '\n', A),
    (   Name == file
    ->  Start = 1, Max = 200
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
    nth1(N, Ls, L),
    sub_atom(L, _, _, _, Name), !.

%% the lines up to the next definition at the left margin or one indent in
loop_until_def([L|Ls], [L|Body]) :- loop_until_def_(Ls, Body).
loop_until_def_([], []).
loop_until_def_([L|Ls], Body) :-
    (   ( sub_atom(L, 0, _, _, '(DEFMACRO ') ; sub_atom(L, 0, _, _, '(DEFPARAMETER ')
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

%% each edit applied where its SEARCH part is found once; the others named
loop_apply(_, [], [], []).
loop_apply(W, [edit(F, S, R)|Es], Applied, Failed) :-
    atomic_list_concat([W, '/', F], Path),
    (   S == ''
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
    loop_apply(W, Es, A1, F1).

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
    loop_bump(W, Options, Version),
    loop_data(Task, specified, spec(_, NA0, NR0, _, _)),
    loop_data(Task, tested(N), results(_, _, _, Cases, Cost1)),
    loop_data(Task, based, built(_, Cost0)),
    loop_calls(Task, Calls),
    findall(P-C, ( loop_row(Task, _, patched(_), patch(_, _, _, _, model(_, P, C))) ), PCs),
    findall(P, member(P-_, PCs), Ps), sum_list(Ps, PT),
    findall(C, member(_-C, PCs), Cs), sum_list(Cs, CT),
    loop_data(Task, planned, plan(Kind, _, _, _, Slug)),
    findall(Ca, member(Ca-_, Cases), CaseNames),
    findall(T, ( member(Ca, CaseNames),
                 ( atom_concat('files:', F, Ca) -> format(atom(T), '`cocolog -s test/files.pl -- ~w`', [F])
                 ; format(atom(T), '`cocolog -s test/run.pl -- ~w`', [Ca]) ) ), CaseTexts),
    atomic_list_concat(CaseTexts, ', ', CasesText),
    loop_cost_text(Cost0, C0T),
    loop_cost_text(Cost1, C1T),
    format(atom(Entry),
           '~n## ~w, as swipl''s (~w)~n~nNOTDONE.md''s item "~w", done by the reasoning''s loop (its coding/repo/loop.pl). The model wrote the edits of the code: attempts ~w, calls ~w, prompt tokens ~w, completion tokens ~w. The specification is the reasoning''s (its coding/repo/notdone.pl): ~w goal(s) that swipl 9.0.4 answered otherwise before, and ~w that it answered the same. Now every goal is answered as swipl answers it, none of the second set moved, and test/files/~w.pl holds them all, run by both systems. The change''s kind: ~q.~n~nThe cost of a start and of a consult, in instructions (callgrind): ~w before, ~w after. The binary measured carries the version before this entry''s.~n~nPROVED: ~w green.~n',
           [Item, Version, Item, N, Calls, PT, CT, NA0, NR0, Slug, Kind, C0T, C1T, CasesText]),
    atom_concat(W, '/STATUS.md', SPath),
    read_file_to_codes(SPath, SCs), atom_codes(SA, SCs),
    atom_concat(SA, Entry, SNew),
    loop_write_file(SPath, SNew),
    loop_notdone_out(W, Options, Item, NDone),
    Files = ['STATUS.md', 'cocolog.cicili'|NDone].

loop_cost_text(cost(S, C), T) :- !,
    format(atom(T), '~w and ~w', [S, C]).
loop_cost_text(_, 'not measured').

%% the patch of the version, or its minor for a new feature
loop_bump(W, Options, Version) :-
    atom_concat(W, '/cocolog.cicili', P),
    read_file_to_codes(P, Cs), atom_codes(A, Cs),
    Pre = '(func coco_version_text () (out const char *) (return "',
    sub_atom(A, B, L, _, Pre), !,
    S is B + L,
    sub_atom(A, S, _, 0, R), sub_atom(R, E, 1, _, '"'), !,
    sub_atom(R, 0, E, _, Old),
    atomic_list_concat([X, Y, Z], '.', Old),
    atom_number(Y, YN), atom_number(Z, ZN),
    (   memberchk(version(minor), Options)
    ->  Y1 is YN + 1, Z1 = 0
    ;   Y1 = YN, Z1 is ZN + 1
    ),
    atomic_list_concat([X, Y1, Z1], '.', Version),
    atomic_list_concat([Pre, Old, '"'], OldText),
    atomic_list_concat([Pre, Version, '"'], NewText),
    atomic_list_concat(Parts, OldText, A),
    atomic_list_concat(Parts, NewText, ANew),
    loop_write_file(P, ANew).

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

loop_message(Task, Options, Version, Msg) :-
    memberchk(item(Item), Options),
    loop_last_attempt(Task, N),
    loop_calls(Task, Calls),
    format(atom(Msg),
           '~w, as swipl''s (~w) [skip ci]~n~nNOTDONE.md''s item, done by the reasoning''s loop (task ~w): the model wrote the code''s edits in ~w attempt(s) and ~w call(s); the specification, the test file, this entry and the version are the reasoning''s.~n~nCo-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>~nClaude-Session: https://claude.ai/code/session_01EkPCW2dfiprQH9XBksScDa~n',
           [Item, Version, Task, N, Calls]).

%% the deterministic share: the writer's lines over all the lines of the
%% commit -- the model's are the attempt's diff but for the writer's test
%% file
loop_share(ModelStat, DocStat, _, share(Writer, Model, Pct)) :-
    loop_numstat(ModelStat, MFiles),
    loop_numstat(DocStat, DFiles),
    findall(L, ( member(F-L, MFiles), \+ sub_atom(F, 0, _, _, 'test/files/') ), MLs),
    sum_list(MLs, Model),
    findall(L, ( member(F-L, MFiles), sub_atom(F, 0, _, _, 'test/files/') ), TLs),
    sum_list(TLs, TL),
    findall(L, member(_-L, DFiles), DLs),
    sum_list(DLs, DL),
    Writer is TL + DL,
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
    loop_last(Task, _, Last, _),
    State = Last,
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

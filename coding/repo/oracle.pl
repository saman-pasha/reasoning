%% coding/repo/oracle.pl -- THE ORACLE (2.26.0; REPOSITORY-PLAN.md, stage 0).
%%
%% A claim about what Cocolog must do is true when swipl 9.0.4, Cocolog's
%% reference, does it. The oracle runs the same goals in Cocolog and in
%% swipl, each in a child process of its own, and says, goal by goal,
%% whether the two answer the same. No model is asked anything: the
%% reference's answer is run, not believed (the claim check of 2.25.0
%% checked the agent's belief against itself, NOTDONE.md).
%%
%%     oracle_compare(+Prelude, +Goal, -Verdict)
%%     oracle_compare(+Prelude, +Goal, +Options, -Verdict)
%%     oracle_batch(+Prelude, +Goals, +Options, -oracle(PreludeVs, GoalVs))
%%
%% Prelude and Goals are lists of goal TEXTS (atoms), read by each system
%% at run time with term_to_atom/2, so an operator the prelude declares
%% reads the goals after it, and a text one system cannot read is a
%% verdict, not a load error. Each prelude goal runs once, in order, then
%% each goal. A goal runs with its output captured:
%%
%%     answers(Solutions, Output)   the goal as instantiated, its first
%%                                  `solutions(N)' answers (10), and what
%%                                  it wrote to the current output
%%     error(Ball)                  what it raised
%%     unread(Ball)                 its text did not read
%%     timeout                      the child ran out of time
%%     ended(Exit)                  the child ended with no line for it
%%
%% written by each system in one canonical form (quoted, ignore_ops,
%% variables numbered), so two answers are the same when their TEXTS are.
%% A string stays a string: "a" is written "a", and the flag
%% double_quotes is set alike in both (`double_quotes(codes)', Cocolog's
%% default; swipl's is string).
%%
%% A verdict is v(GoalText, same(Text)) or v(GoalText, differ(Cocolog,
%% Swipl)), each a text. `context(false)', the default, compares an
%% error's formal alone (error(F, _) is error(F)); `context(true)'
%% compares the whole ball, a syntax error's place and swipl's context
%% included.
%%
%% The goals run in ONE child of each system; where a child ends before
%% a goal's line (a halt, a crash, the time), each goal without a line
%% runs again alone, after the prelude, and its answer is that run's, or
%% `timeout' (exit 124), or `ended(Exit)'. A goal that changes what the
%% goals after it see (op/3, assertz/1) is a prelude goal or goes in a
%% batch of its own.
%%
%% Options:
%%   cocolog(Exe)          the Cocolog under test: $ORACLE_COCOLOG, else
%%                         the running one
%%   library(Path)         its COCOLOG_LIBRARY (2.27.0): a repository's
%%                         build reads its own modules; unset, the child
%%                         takes the caller's
%%   reference(Kind, Exe)  the reference: swipl and $ORACLE_SWIPL, else
%%                         `swipl'; Kind cocolog compares two Cocologs
%%   swipl_version(V)      the swipl version required, '9.0.4'; `any'
%%   context(Bool)         false
%%   solutions(N)          10
%%   seconds(S)            10, a goal run alone; a batch S + one a goal
%%   double_quotes(F)      codes
%%   forms(Forms)          the forms a runner prints (2.30.0): [full,
%%                         formal]; a file of Cocolog's test/files/, held
%%                         byte for byte to swipl, prints [formal]
%%
%% swipl that is not the version required raises
%% error(oracle_reference(swipl, Version), _): an answer of another swipl
%% is not the reference's (Cocolog's `files' case refuses one by name).

:- use_module(library(process)).
:- use_module(library(os)).
:- use_module(library(reasoning/coding/shell)).

oracle_compare(Prelude, Goal, Verdict) :-
    oracle_compare(Prelude, Goal, [], Verdict).

oracle_compare(Prelude, Goal, Options, Verdict) :-
    oracle_batch(Prelude, [Goal], Options, oracle(_, [v(_, Verdict)])).

oracle_batch(Prelude, Goals, Options, oracle(PVs, GVs)) :-
    oracle_systems(Options, Cocolog, Reference),
    oracle_reference_ok(Reference, Options),
    oracle_run(Cocolog, Prelude, Goals, Options, CLines),
    oracle_run(Reference, Prelude, Goals, Options, RLines),
    (   memberchk(context(true), Options) -> Form = full ; Form = formal ),
    oracle_verdicts(pre, Prelude, Form, CLines, RLines, PVs),
    oracle_verdicts(goal, Goals, Form, CLines, RLines, GVs).

%% oracle_same(+Verdicts): every verdict of the list is same(_)
oracle_same(Vs) :-
    forall(member(v(_, V), Vs), V = same(_)).

%% oracle_differing(+Verdicts, -Goals): the goals whose answers differ
oracle_differing(Vs, Goals) :-
    findall(G, member(v(G, differ(_, _)), Vs), Goals).

%% ---- the systems --------------------------------------------------------

oracle_systems(Options, sys(cocolog, CExe), sys(RKind, RExe)) :-
    (   memberchk(cocolog(CExe0), Options) -> CExe = CExe0
    ;   getenv('ORACLE_COCOLOG', E), E \== '' -> CExe = E
    ;   current_prolog_flag(executable, CExe)
    ),
    (   memberchk(reference(RKind0, RExe0), Options) -> RKind = RKind0, RExe = RExe0
    ;   RKind = swipl,
        (   getenv('ORACLE_SWIPL', S), S \== '' -> RExe = S ; RExe = swipl )
    ).

oracle_reference_ok(sys(cocolog, _), _) :- !.
oracle_reference_ok(sys(swipl, Exe), Options) :-
    (   memberchk(swipl_version(Want), Options) -> true ; Want = '9.0.4' ),
    (   Want == any
    ->  true
    ;   oracle_swipl_version(Exe, Have),
        (   Have == Want
        ->  true
        ;   throw(error(oracle_reference(swipl, Have), _))
        )
    ).

%% oracle_swipl_version(+Exe, -Version): `9.0.4', or `none'
oracle_swipl_version(Exe, Version) :-
    format(atom(Cmd), 'exec ''~w'' --version 2>/dev/null', [Exe]),
    (   catch(proc_run(Cmd, 30000, Out, 0), _, fail),
        atom_codes(A, Out),
        atomic_list_concat(Words, ' ', A),
        append(_, [version, V|_], Words)
    ->  Version = V
    ;   Version = none
    ).

%% ---- one system's run ---------------------------------------------------

%% oracle_run(+Sys, +Prelude, +Goals, +Options, -Lines): Lines are
%% l(Form, Kind, I, Text), one each of full and formal for every prelude
%% goal and goal, from the batch or from the goal's own run
oracle_run(Sys, Prelude, Goals, Options, Lines) :-
    oracle_seconds(Options, S),
    length(Goals, NG),
    SB is S + NG,
    oracle_child(Sys, Prelude, Goals, Options, SB, Lines0, Exit0),
    length(Prelude, NP),
    oracle_fill(pre, 1, NP, Lines0, Exit0, [], Lines1),
    findall(I-G, ( nth1(I, Goals, G), \+ memberchk(l(full, goal, I, _), Lines0) ),
            Missing),
    oracle_alone(Missing, Sys, Prelude, Options, S, Lines0, Lines2),
    append(Lines1, Lines2, Lines).

%% each prelude goal with no line takes the batch's end as its answer
oracle_fill(Kind, I, N, Lines0, Exit, Acc, Lines) :-
    (   I > N
    ->  Lines = Acc
    ;   (   memberchk(l(full, Kind, I, _), Lines0)
        ->  findall(l(F, Kind, I, T), member(l(F, Kind, I, T), Lines0), Ls)
        ;   oracle_end(Exit, End),
            Ls = [l(full, Kind, I, End), l(formal, Kind, I, End)]
        ),
        append(Acc, Ls, Acc1),
        I1 is I + 1,
        oracle_fill(Kind, I1, N, Lines0, Exit, Acc1, Lines)
    ).

%% the goals of the batch's lines, and each goal with none run alone
oracle_alone(Missing, Sys, Prelude, Options, S, Lines0, Lines) :-
    findall(L, ( member(L, Lines0), L = l(_, goal, _, _) ), Found),
    findall(Ls,
            ( member(I-G, Missing),
              oracle_child(Sys, Prelude, [G], Options, S, Lines1, Exit1),
              (   memberchk(l(full, goal, 1, _), Lines1)
              ->  findall(l(F, goal, I, T), member(l(F, goal, 1, T), Lines1), Ls)
              ;   oracle_end(Exit1, End),
                  Ls = [l(full, goal, I, End), l(formal, goal, I, End)]
              ) ),
            Lss),
    append([Found|Lss], Lines).

oracle_end(124, timeout) :- !.
oracle_end(Exit, End) :-
    format(atom(End), 'ended(~w)', [Exit]).

oracle_seconds(Options, S) :-
    (   memberchk(seconds(S0), Options) -> S = S0 ; S = 10 ).

%% ---- the child ----------------------------------------------------------

oracle_child(sys(Kind, Exe), Prelude, Goals, Options, Seconds, Lines, Exit) :-
    oracle_dir(Dir),
    atom_concat(Dir, '/runner.pl', File),
    oracle_runner_text(Prelude, Goals, Options, Text0),
    oracle_runner_head(Kind, Head),
    atom_concat(Head, Text0, Text),
    atom_codes(Text, Codes),
    write_file_from_codes(File, Codes),
    oracle_command(Kind, Exe, Dir, Seconds, Options, Cmd),
    Ms is (Seconds + 10) * 1000,
    (   catch(proc_run(Cmd, Ms, Out, Exit0), _, fail)
    ->  Exit = Exit0
    ;   Out = [], Exit = -1
    ),
    format(atom(Clean), 'rm -rf ''~w''', [Dir]),
    catch(proc_run(Clean, 60000, _, _), _, true),
    atom_codes(OutA, Out),
    atomic_list_concat(Raw, '\n', OutA),
    findall(l(F, K, I, T), ( member(R, Raw), oracle_line(R, F, K, I, T) ), Lines).

%% (2.70.3) THE RUNNER IS UTF-8, AND SO ARE SWIPL'S LINES. The runner is
%% written in UTF-8, which Cocolog always reads; swipl reads a file in its
%% locale's encoding, and in a locale that is not UTF-8 (LANG unset, or C)
%% `'café'' was five characters and `'αβ'' four, and a quoted write of
%% its answers to user_output escaped what is past ASCII. So every claim
%% about a name past ASCII was a difference the oracle made: the fourth
%% OpenCode item's five claims and the third's one. swipl's runner says
%% its encoding and its output's, whatever the locale.
oracle_runner_head(swipl, ':- encoding(utf8).\n:- set_stream(user_output, encoding(utf8)).\n') :-
    !.
oracle_runner_head(_, '').

oracle_command(Kind, Exe, Dir, S, Cmd) :-
    oracle_command(Kind, Exe, Dir, S, [], Cmd).

%% library(Path) names the library path the Cocolog under test reads
%% (COCOLOG_LIBRARY): a repository's build reads its own modules, not
%% the ones on the path of the process that runs the oracle
%% The goals are a model's text: neither system has the keys and the tokens
%% of the process that runs the oracle (codegen_env_prefix/2)
oracle_command(cocolog, Exe, Dir, S, Options, Cmd) :-
    (   memberchk(library(Lib), Options)
    ->  format(atom(Env), 'env COCOLOG_LIBRARY=''~w'' ', [Lib])
    ;   Env = ''
    ),
    codegen_env_prefix('', Unset),
    format(atom(Cmd), 'cd ''~w'' && exec ~w~wtimeout ~w ''~w'' -s runner.pl 2>/dev/null',
           [Dir, Unset, Env, S, Exe]).
oracle_command(swipl, Exe, Dir, S, _, Cmd) :-
    codegen_env_prefix('', Unset),
    format(atom(Cmd),
           'cd ''~w'' && exec ~wtimeout ~w ''~w'' -f none -q -g main -t halt runner.pl 2>/dev/null',
           [Dir, Unset, S, Exe]).

oracle_dir(Dir) :-
    os_pid(Pid),
    flag('$oracle_runs', N, N + 1),
    get_time(T),
    Stamp is truncate(T * 1000) mod 1000000000,
    format(atom(Dir), '/tmp/oracle_~w_~w_~w', [Pid, Stamp, N]),
    catch(make_directory(Dir), _, true).

%% A line of the runner's: `full(goal,3,Text).' or `formal(pre,1,Text).'
oracle_line(Raw, Form, Kind, I, Text) :-
    member(Form, [full, formal]),
    atom_concat(Form, '(', Head),
    atom_concat(Head, Rest, Raw),
    !,
    sub_atom(Rest, B1, 1, A1, ','),
    !,
    sub_atom(Rest, 0, B1, _, Kind),
    memberchk(Kind, [pre, goal]),
    sub_atom(Rest, _, A1, 0, Rest1),
    sub_atom(Rest1, B2, 1, A2, ','),
    !,
    sub_atom(Rest1, 0, B2, _, IA),
    atom_number(IA, I),
    sub_atom(Rest1, _, A2, 0, Rest2),
    atom_concat(Text, ').', Rest2).

%% ---- the runner ---------------------------------------------------------

%% The runner's text: the data as facts, then clauses both systems run
%% alike. Each line it writes starts a line of its own, so what a goal
%% wrote to the console past its capture ends before it. The flag
%% double_quotes is set as the runner runs, not by a directive: Cocolog
%% puts it back to codes after a module's load, and `-s' loads the
%% runner as one.
oracle_runner_text(Prelude, Goals, Options, Text) :-
    (   memberchk(double_quotes(DQ), Options) -> true ; DQ = codes ),
    (   memberchk(solutions(N), Options) -> true ; N = 10 ),
    (   memberchk(forms(Forms), Options) -> true ; Forms = [full, formal] ),
    format(atom(Data),
           '''$o_dq''(~q).~n''$o_prelude''(~q).~n''$o_goals''(~q).~n''$o_limit''(~q).~n''$o_forms''(~q).~n',
           [DQ, Prelude, Goals, N, Forms]),
    oracle_runner_clauses(Clauses),
    atom_concat(Data, Clauses, Text).

oracle_runner_clauses(
'main :-
    ''$o_dq''(DQ), set_prolog_flag(double_quotes, DQ),
    ''$o_prelude''(Ps), ''$o_each''(Ps, pre, 1),
    ''$o_goals''(Gs), ''$o_each''(Gs, goal, 1).
''$o_each''([], _, _).
''$o_each''([T|Ts], K, I) :-
    ''$o_one''(T, R),
    ''$o_forms''(Fs),
    ( memberchk(full, Fs) -> ''$o_say''(full, K, I, R) ; true ),
    ''$o_formal''(R, F),
    ( memberchk(formal, Fs) -> ''$o_say''(formal, K, I, F) ; true ),
    I1 is I + 1,
    ''$o_each''(Ts, K, I1).
''$o_one''(Text, R) :-
    catch(term_to_atom(G, Text), E, true),
    (   nonvar(E)
    ->  R = unread(E)
    ;   ''$o_limit''(N),
        catch(with_output_to(string(O),
                             ( findnsols(N, G, G, L) -> true ; L = [] )),
              E2, true),
        (   nonvar(E2)
        ->  R = error(E2)
        ;   R = answers(L, O)
        )
    ).
''$o_formal''(error(error(F, _)), error(F)) :- !.
''$o_formal''(unread(error(F, _)), unread(F)) :- !.
''$o_formal''(R, R).
''$o_say''(Form, K, I, R) :-
    copy_term(R, C),
    numbervars(C, 0, _),
    nl,
    write(Form), write(''(''), write(K), write('',''), write(I), write('',''),
    write_term(C, [quoted(true), ignore_ops(true), numbervars(true)]),
    write('').''), nl,
    flush_output.
').

%% ---- the verdicts -------------------------------------------------------

oracle_verdicts(Kind, Texts, Form, CLines, RLines, Vs) :-
    findall(v(T, V),
            ( nth1(I, Texts, T),
              oracle_text(Form, Kind, I, CLines, CT),
              oracle_text(Form, Kind, I, RLines, RT),
              (   CT == RT -> V = same(CT) ; V = differ(CT, RT) ) ),
            Vs).

oracle_text(Form, Kind, I, Lines, Text) :-
    (   memberchk(l(Form, Kind, I, Text0), Lines) -> Text = Text0 ; Text = missing ).

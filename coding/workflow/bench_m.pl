%% coding/workflow/bench_m.pl -- M arm (model backend only) for a C task
%% of coding/bench/tasks.pl: one direct model call writes the complete C
%% program, then clang compiles it and the task's hidden cases run. No
%% reasoning endpoint and no reasoning-owned coding loop.
%%
%%     cocolog -s coding/workflow/bench_m.pl -- --task mvccs --out DIR
%%
%% Environment: REASON_LIVE_API/URL/KEY/MODEL/EFFORT/MAX_TOKENS/TIMEOUT,
%% as library(reasoning/live). Writes DIR/{spec.txt, reply.txt, m.c,
%% compile.txt, result.json} and prints a summary line and the model with its
%% settings. Where the question got no answer, no program is compiled: the
%% result says have_reply false, and no case of it is a wrong one of the model.
%% A reply that library(reasoning/live) has kept of the same question is counted
%% under replayed (REASON_API_CACHE=off asks the model again). Without --out each run
%% has a directory of its own, coding/workflow/runs/m-TASK-TIME. A DIR where one of
%% these files stands and no such run was (bench.json says it) is refused. The program
%% runs in the run's directory, without the keys of this process.
%% Exit 0 when every case passes, 1 otherwise.

:- use_module(library(reasoning/live)).
:- use_module(library(json)).
:- use_module(library(process)).
:- use_module(library(os)).
:- use_module('coding/bench/tasks.pl').
:- use_module('coding/workflow/prompt_workflow.pl').
:- use_module('coding/workflow/reply_code.pl').

main :-
    current_prolog_flag(argv, [_|Args0]),
    catch(bm_main(Args0), E, (bm_error(E), halt(1))).

bm_error(bm_usage(Why)) :- !,
    format(user_error, "usage error: ~w~n", [Why]).
bm_error(wp_bad_paths(Why)) :- !,
    format(user_error, "error: ~w~n", [Why]).
bm_error(E) :-
    format(user_error, "error: ~w~n", [E]).

bm_main(Args) :-
    bm_parse(Args, bm_opts(Task, Out0)),
    (   bench_task(Task, Spec, Cases)
    ->  true
    ;   format(atom(Why), 'unknown task ~w', [Task]),
        throw(bm_usage(Why))
    ),
    (   Out0 == ''
    ->  atom_concat('m-', Task, Kind), wp_runs_dir(Kind, Out)
    ;   Out = Out0
    ),
    (   bm_earlier_run(Out) -> true
    ;   wp_own_out(Out, '', ['bench.json', 'spec.txt', 'reply.txt', 'm.c', prog, 'compile.txt', 'case_in.txt', 'result.json'])
    ),
    bm_ensure_dir(Out),
    bm_write_json(Out, 'bench.json', json([tool-bugyguard, kind-'bench-m', task-Task])),     % first: a run that is ended has no result
    bm_run(Task, Spec, Cases, Out, Pass),
    (   Pass == true -> halt(0) ; halt(1) ).

%% A run before 3.1.0 wrote no bench.json. Its spec.txt, which was the first file, is the
%% text of a task.
bm_earlier_run(Out) :-
    bm_file(Out, 'spec.txt', File), exists_file(File), read_file_to_codes(File, Codes),
    bench_task(_, Spec, _), atom_codes(Spec, Codes), !.

bm_parse(Args, Opts) :-
    bm_loop(Args, bm_opts(mvccs, ''), Opts).

bm_loop([], O, O).
bm_loop(['--task', T|As], bm_opts(_, Out), O) :- !,
    bm_loop(As, bm_opts(T, Out), O).
bm_loop(['--out', D|As], bm_opts(T, _), O) :- !,
    bm_loop(As, bm_opts(T, D), O).
bm_loop([X|_], _, _) :-
    format(atom(Why), 'unknown argument ~w', [X]),
    throw(bm_usage(Why)).

bm_run(Task, Spec, Cases, Out, Pass) :-
    bm_file(Out, 'spec.txt', SpecFile),
    atom_codes(Spec, SpecCodes),
    write_file_from_codes(SpecFile, SpecCodes),
    System = 'You are a C programmer. Reply with only the complete C17 program, with no explanation and no markdown fences.',
    User = Spec,
    get_time(T0),
    reason_live_stats_reset,
    (   catch(lv_ask(m_codegen, System, User, Reply), _, fail)
    ->  HaveReply = yes
    ;   HaveReply = no,
        Reply = ''
    ),
    get_time(T1),
    ModelSec is round((T1 - T0) * 1000) / 1000,
    reason_live_stats(Stats),
    bm_stat(Stats, calls, 0, Calls),
    bm_stat(Stats, cache_hits, 0, Replayed),      % the reply was kept: no question to the model
    bm_stat(Stats, prompt_tokens, 0, Prompt),
    bm_stat(Stats, completion_tokens, 0, Completion),
    bm_file(Out, 'reply.txt', ReplyFile),
    atom_codes(Reply, ReplyCodes),
    write_file_from_codes(ReplyFile, ReplyCodes),
    cb_extract_code(c, Reply, Code),
    atom_codes(Code, CodeCodes),
    bm_file(Out, 'm.c', SrcFile),
    write_file_from_codes(SrcFile, CodeCodes),
    bm_file(Out, 'prog', ProgFile),
    (   HaveReply == yes
    ->  bm_compile(SrcFile, ProgFile, Out, CompileExit, CompileOut)
    ;   CompileExit = not_run, CompileOut = ''
    ),
    bm_file(Out, 'compile.txt', CompileFile),
    atom_codes(CompileOut, CompileCodes),
    write_file_from_codes(CompileFile, CompileCodes),
    (   HaveReply == no
    ->  length(Cases, Total), Right = 0, Wrong = [no_reply], Pass = false
    ;   CompileExit =:= 0
    ->  bm_cases(Cases, Out, Right, Total, Wrong),
        ( Right =:= Total -> Pass = true ; Pass = false )
    ;   length(Cases, Total),
        Right = 0,
        Wrong = [compile_failed(CompileExit)],
        Pass = false
    ),
    get_time(T2),
    TotalSec is round((T2 - T0) * 1000) / 1000,
    ( HaveReply == yes -> HaveJ = @(true) ; HaveJ = @(false) ),
    ( Pass == true -> PassJ = @(true) ; PassJ = @(false) ),
    bm_wrong_json(Wrong, WrongJ),
    cb_model(ModelJ),
    ( cb_effort_refused -> RefusedJ = @(true) ; RefusedJ = @(false) ),
    Json = json([task-Task, arm-m, model-ModelJ, effort_refused-RefusedJ,
                 pass-PassJ, have_reply-HaveJ,
                 cases_right-Right, cases_total-Total,
                 wrong_cases-WrongJ,
                 compile_exit-CompileExit,
                 calls-Calls, replayed-Replayed, prompt_tokens-Prompt,
                 completion_tokens-Completion,
                 model_seconds-ModelSec, total_seconds-TotalSec,
                 artifacts-json([spec-'spec.txt', reply-'reply.txt',
                                 code-'m.c', compile-'compile.txt',
                                 result-'result.json'])]),
    bm_write_json(Out, 'result.json', Json),
    ( HaveReply == yes -> ReplyS = yes ; ReplyS = no ),
    ( Pass == true -> PassS = true ; PassS = false ),
    format("m ~w pass=~w reply=~w cases=~d/~d compile=~w calls=~w replayed=~w prompt=~d completion=~d model=~ws total=~ws out=~w~n",
           [Task, PassS, ReplyS, Right, Total, CompileExit,
            Calls, Replayed, Prompt, Completion, ModelSec, TotalSec, Out]),
    cb_model_text(ModelJ, RefusedJ, ModelText),
    format("model: ~w~n", [ModelText]).

bm_ensure_dir(Dir) :-
    ( exists_directory(Dir) -> true ; make_directory_path(Dir) ).

%% A path as one word of a command.
bm_q(A, Q) :-
    atomic_list_concat(Ps, '\'', A), atomic_list_concat(Ps, '\'\\\'\'', B),
    atomic_list_concat(['\'', B, '\''], Q).

bm_file(Out, Name, File) :-
    atom_concat(Out, '/', O1),
    atom_concat(O1, Name, File).

bm_stat(Stats, Key, Default, Value) :-
    (   memberchk(Key-Value0, Stats), integer(Value0)
    ->  Value = Value0
    ;   Value = Default
    ).

bm_compile(SrcFile, ProgFile, Out, Exit, Text) :-
    bm_q(ProgFile, QProg), bm_q(SrcFile, QSrc),
    format(atom(Cmd), 'clang -std=c17 -O0 -o ~w ~w 2>&1', [QProg, QSrc]),
    proc_run(Cmd, 120000, OutCodes, Exit),
    atom_codes(Text, OutCodes),
    bm_file(Out, 'compile.txt', _).

bm_cases(Cases, Out, Right, Total, Wrong) :-
    length(Cases, Total),
    findall(case_failed(I, Want, Got, Exit),
            (   nth1(I, Cases, case(Input, Expected)),
                bm_case_run(Out, Input, Got0, Exit0),
                bm_trim(Expected, Want),
                bm_trim(Got0, Got),
                \+ ( Exit0 =:= 0, Got == Want ),
                Exit = Exit0
            ),
            Wrong),
    length(Wrong, NWrong),
    Right is Total - NWrong.

%% in the directory of the run: what the program writes does not go where the command stands
bm_case_run(Out, Input, Got, Exit) :-
    bm_file(Out, 'case_in.txt', InFile),
    atom_codes(Input, InCodes),
    write_file_from_codes(InFile, InCodes),
    wp_cd_dir(Out, QOut),
    codegen_env_prefix('', Env),
    format(atom(Cmd), 'cd ~w && ~w./prog < case_in.txt 2>&1', [QOut, Env]),
    (   catch(proc_run(Cmd, 10000, OutCodes, Exit0), _, fail)
    ->  atom_codes(Got, OutCodes),
        Exit = Exit0
    ;   Got = '',
        Exit = -1
    ).

bm_trim(Atom, Trimmed) :-
    atom_codes(Atom, Codes),
    reverse(Codes, R0),
    bm_drop_ws(R0, R1),
    reverse(R1, F0),
    bm_drop_ws(F0, F1),
    atom_codes(Trimmed, F1).

bm_drop_ws([C|Cs], Out) :-
    memberchk(C, [9, 10, 13, 32]), !,
    bm_drop_ws(Cs, Out).
bm_drop_ws(Cs, Cs).

bm_wrong_json([], []).
bm_wrong_json([W|Rest], [A|Js]) :-
    format(atom(A), '~q', [W]),
    bm_wrong_json(Rest, Js).

bm_write_json(Out, Name, Json) :-
    bm_file(Out, Name, File),
    json_codes(Json, Codes),
    append(Codes, [10], Cs),
    write_file_from_codes(File, Cs).

%% coding/workflow/local_backend_canary.pl -- offline local-backend canary.
%%
%%     cocolog -s coding/workflow/local_backend_canary.pl -- --out DIR
%%
%% Uses the configured local loopback OpenAI-compatible backend
%% (REASON_LIVE_API=local or openai, REASON_LIVE_URL on 127.0.0.1/localhost)
%% to supply plan facts for double(n), then lets Bugyguard's reasoning
%% workflow generate and test the Python code. Writes summary.json/report.md
%% and exits 0 only when the workflow and its test pass.

:- use_module('coding/workflow/prompt_workflow.pl').
:- use_module(library(reasoning/live)).
:- use_module(library(json)).
:- use_module(library(os)).
:- use_module(library(process)).

main :-
    current_prolog_flag(argv, [_|Args0]),
    catch(cl_canary_main(Args0, Pass),
          E, ( format(user_error, 'local canary error: ~q~n', [E]),
               Pass = false )),
    ( Pass == true -> halt(0) ; halt(1) ).

cl_canary_main(Args0, Pass) :-
    cl_parse(Args0, Out0),
    ( Out0 == '' -> cl_default_out(Out) ; Out = Out0 ),
    cl_abs(Out, OutAbs),
    cl_forget_result(OutAbs),
    ( cl_env_check -> true ; cl_refusal(Why), throw(Why) ),
    cl_own_out(OutAbs),
    wp_ensure_dir(OutAbs),
    atom_concat(OutAbs, '/ws', Ws),
    wp_ensure_dir(Ws),
    %% n * n and n + 2 agree with 2 * n at 2, so 2 is not among the inputs.
    %% replace: the double.py of an earlier canary in this directory is not kept.
    %% -B: nor is its bytecode, which python takes for a file of the same size
    %% and the same second.
    TestCmd = 'python3 -B -c "import double; assert [double.double(n) for n in (0, 3, -5)] == [0, 6, -10]"',
    reason_live_stats_reset,
    get_time(T0),
    workflow_prompt_run('double(n: int) -> int: twice n. Input range: n is between -1000000000 and 1000000000.',
                        [out(OutAbs), write_dir(Ws), method(plan), name(double),
                         replace(true), repairs(2), history_file(off), cache(off),
                         targets([python]),
                         paths-json([python-'double.py']),
                         test_cmd(TestCmd)],
                        Report),
    get_time(T1), Sec0 is T1 - T0, Sec is round(Sec0 * 1000) / 1000,
    Report = wp_report(PassB, Q, Usage, Source, _, _),
    cl_bool_term(PassB, Pass),
    wp_json_get(Q, test_pass, @(false), TestPassJ),
    reason_live_stats(Stats),
    reason_live_usage(Stats, Calls, Prompt, Completion),
    cl_write_artifacts(OutAbs, Pass, Source, TestPassJ, Calls, Prompt,
                       Completion, Usage, Q, Sec),
    cl_write_report(OutAbs, Pass, Source, Calls, Prompt, Completion, Sec).

%% What an earlier canary wrote is gone by now: a summary or a report that stands
%% there is another program's, and no canary writes over it. An empty file is what
%% a full disk leaves.
cl_own_out(Out) :-
    (   member(Name, ['summary.json', 'report.md']), wp_file(Out, Name, File), exists_file(File), \+ size_file(File, 0)
    ->  format(atom(M), 'the output directory has a ~w that no canary wrote: name another one', [Name]),
        throw(M)
    ;   true
    ).

%% The result of an earlier canary in this directory is not this one's. A
%% summary.json of another tool stays.
cl_forget_result(Out) :-
    wp_file(Out, 'summary.json', Summary), wp_read_json_file(Summary, J),
    (   wp_json_get(J, tool, none, 'bugyguard-local-canary')
    ->  delete_file(Summary),
        wp_file(Out, 'report.md', Report),
        ( exists_file(Report) -> delete_file(Report) ; true )
    ;   true
    ).

cl_env_check :-
    reason_live_ready,
    catch(getenv('REASON_LIVE_API', Api0), _, fail),
    cl_text(Api0, Api), downcase_atom(Api, ApiD),
    memberchk(ApiD, [local, openai]),
    lv_local_url, !.

cl_refusal(Why) :-
    lv_env('REASON_LIVE_URL', '', Url), Url \== '', \+ lv_local_url, !,
    format(atom(Why), 'asks nothing of ~w: its host is not 127.0.0.1, localhost or [::1]', [Url]).
cl_refusal('needs a ready model: REASON_LIVE_API=local or openai, REASON_LIVE_MODEL, and REASON_LIVE_URL on http://127.0.0.1, http://localhost or http://[::1]').

cl_text(X, A) :-
    ( atom(X) -> A = X
    ; string(X) -> atom_string(A, X)
    ; format(atom(A), '~w', [X])
    ).

cl_bool_term(@(true), true) :- !.
cl_bool_term(true, true) :- !.
cl_bool_term(_, false).

reason_live_usage(Stats, Calls, Prompt, Completion) :-
    ( memberchk(calls-C, Stats) -> Calls = C ; Calls = 0 ),
    ( memberchk(prompt_tokens-P, Stats) -> Prompt = P ; Prompt = 0 ),
    ( memberchk(completion_tokens-Q, Stats) -> Completion = Q ; Completion = 0 ).

cl_write_artifacts(Out, Pass, Source, TestPassJ, Calls, Prompt, Completion,
                   Usage, Q, Sec) :-
    wp_bool_json(Pass, PassJ),
    Summary = json([tool-'bugyguard-local-canary',
                    pass-PassJ, knowledge_source-Source,
                    test_pass-TestPassJ, model_api-local,
                    provider_cost_usd-0,
                    calls-Calls, prompt_tokens-Prompt,
                    completion_tokens-Completion,
                    usage-Usage, quality-Q,
                    total_seconds-Sec]),
    wp_write_json_file(Out, 'summary.json', Summary).

cl_write_report(Out, Pass, Source, Calls, Prompt, Completion, Sec) :-
    format(atom(Text),
           '# Bugyguard local-backend canary~n~nPass: ~w~nKnowledge source: ~w~nModel API: local loopback (no provider, cost 0)~nCalls: ~w, prompt tokens: ~w, completion tokens: ~w~nTime: ~ws~n',
           [Pass, Source, Calls, Prompt, Completion, Sec]),
    wp_file(Out, 'report.md', RF),
    atom_codes(Text, Codes),
    write_file_from_codes(RF, Codes).

cl_parse([], '') :- !.
cl_parse(['--out', F], F) :- !.
cl_parse([X|_], _) :-
    format(atom(M), 'unknown argument or missing --out value: ~w', [X]),
    throw(M).

cl_default_out(Out) :- wp_runs_dir('local-canary', Out).

cl_abs(P, A) :-
    atom(P),
    ( sub_atom(P, 0, 1, _, '/') -> A = P
    ; working_directory(Cwd, Cwd),
      ( Cwd == '/' -> atom_concat('/', P, A)
      ; atom_concat(Cwd, '/', C1), atom_concat(C1, P, A)
      )
    ).

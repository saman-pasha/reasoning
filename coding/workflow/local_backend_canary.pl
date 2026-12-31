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
    wp_ensure_dir(OutAbs),
    cl_env_check,
    atom_concat(OutAbs, '/ws', Ws),
    wp_ensure_dir(Ws),
    TestCmd = 'python3 -c "import double; assert double.double(2) == 4"',
    reason_live_stats_reset,
    get_time(T0),
    workflow_prompt_run('double(n: int) -> int: twice n. Input range: n is between -1000000000 and 1000000000.',
                        [out(OutAbs), write_dir(Ws), method(plan), name(double),
                         repairs(2), history_file(off), cache(off),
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

cl_env_check :-
    reason_live_ready,
    catch(getenv('REASON_LIVE_API', Api0), _, fail),
    cl_text(Api0, Api), downcase_atom(Api, ApiD),
    memberchk(ApiD, [local, openai]),
    catch(getenv('REASON_LIVE_URL', Url0), _, fail),
    cl_text(Url0, Url),
    ( sub_atom(Url, 0, _, _, 'http://127.0.0.1')
    ; sub_atom(Url, 0, _, _, 'http://localhost')
    ; sub_atom(Url, 0, _, _, 'http://[::1]')
    ), !.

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

cl_default_out(Out) :-
    get_time(T), Ti is round(T),
    format(atom(Out), 'coding/workflow/runs/local-canary-~d', [Ti]).

cl_abs(P, A) :-
    atom(P),
    ( sub_atom(P, 0, 1, _, '/') -> A = P
    ; working_directory(Cwd, Cwd),
      ( Cwd == '/' -> atom_concat('/', P, A)
      ; atom_concat(Cwd, '/', C1), atom_concat(C1, P, A)
      )
    ).

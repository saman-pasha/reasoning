%% coding/endpoint/test.pl -- the httpd endpoint's local checks.
%%
%%     COCOLOG_LIBRARY="$PWD/..:$PWD/../cocolog/library" \
%%         ../cocolog/cocolog -s coding/endpoint/test.pl
%%
%% No model and no network: the reply constructors, the token guard, the
%% guide merge, the SSE synthesis and the reasoning reading. The endpoint
%% itself is httpd.pl; this file imports its predicates and never starts a
%% server.

:- use_module(library(process)).
:- use_module(library(os)).
:- use_module(library(json)).
:- use_module('coding/repo/mend.pl').
:- use_module('coding/repo/mend_step.pl').
:- use_module('coding/repo/same_prove.pl').
:- use_module('coding/repo/seek.pl').
:- use_module('coding/repo/same_write.pl').
:- use_module('coding/endpoint/httpd_core.pl',
              [ ep_models_reply/2,
                ep_health_reply/2,
                ep_token_ok/1,
                ep_cors/2,
                ep_add_guide/3,
                ep_task_text/2,
                ep_controlled/6,
                ep_controlled_note/2,
                ep_restate_backend/0,
                ep_reasoning_setting/3,
                ep_reasoning_count/3,
                ep_mode/3,
                ep_alias/2,
                ep_guide/2,
                ep_request_guide/3,
                ep_auto_languages/2,
                ep_checks/2,
                ep_sse/3,
                ep_usage/2,
                ep_usage_json/2,
                ep_usage_add/3,
                ep_reply_usage/3,
                ep_reply_text/2,
                ep_merge_continuation/3,
                ep_text_dangles/1,
                ep_reply_dangles/1,
                ep_about_note/2,
                ep_ir_note/2,
                ep_continue_messages/3,
                ep_continue_nudge/3,
                ep_continue_on/0,
                ep_continue_limit/1,
                ep_default_effort/2,
                ep_json_get/3,
                ep_loop_verdict/2,
                ep_tool_signature/3,
                ep_responses_chat_body/2,
                ep_responses_chat_body/3,
                ep_responses_events/4,
                ep_responses_events/5,
                ep_responses_sse/2,
                ep_anthropic_body/2,
                ep_anthropic_effort/3,
                ep_forward/4,
                ep_anthropic_reply/4,
                ep_chat_memo/2,
                ep_frame_guide/2,
                ep_thinking_unkeep/2,
                ep_chat_restore/3,
                ep_backend_url/1,
                ep_backend_timeout/1,
                ep_backend_model/2,
                ep_key/1
              ]).
:- use_module('coding/endpoint/reasoning_core.pl',
              [ endpoint_reason/4, endpoint_ir/2 ]).
:- use_module(library(reasoning/reason),
              [ reason_live_stub/3, reason_live_restatement/2,
                reason_set_mode/1 ]).
:- use_module(library(reasoning/live), [ reason_live_forget/0, reason_live_stats/1,
                                         reason_live_stats_reset/0 ]).
:- use_module('coding/endpoint/ir_repair.pl',
              [ ep_ir_readings/2, ep_ir_stats/1, ep_ir_stats_reset/0,
                ep_ir_model_stub/3, ep_ir_row/2, ep_ir_rewrite/2,
                ep_ir_unread/2, ep_ir_verdict/3, ep_ir_repair_ready/0,
                ep_ir_reply/4, ep_ir_display/2, ep_ir_refused/1,
                ep_ir_reading_text/2, ep_ir_try/2 ]).
:- use_module(library(reasoning/typology), [ typology_meaning/3 ]).
:- use_module('coding/endpoint/derive_note.pl',
              [ ep_note/7, ep_derive_tasks/2, ep_derive_fn/6,
                ep_derive_done/3, ep_ir_kept/2, ep_ir_unkept/2 ]).

main :-
    setenv('CODING_ENDPOINT_TOKEN', 'test-token'),
    %% no check here asks a real model: the repair's own section answers
    %% with ep_ir_model_stub/3
    setenv('CODING_ENDPOINT_IR_REPAIR', 'off'),
    %% nor does the restatement: test_controlled_live answers it with
    %% reason_live_stub/3
    setenv('CODING_ENDPOINT_RESTATE', 'off'),
    test_models,
    test_health,
    test_token,
    test_cors,
    test_body_json,
    test_guard,
    test_task_text,
    test_usage,
    test_effort_default,
    test_loop_guard,
    test_responses,
    test_responses_memo,
    test_anthropic,
    test_chat_thinking,
    test_sse,
    test_sse_usage,
    test_sse_tools,
    test_reasoning,
    test_about,
    test_c_reasoning,
    test_reasoning_headers,
    test_model_suffix,
    test_python,
    test_controlled_live,
    test_derive_tasks,
    test_derive,
    test_auto,
    test_restate_backend,
    test_check_cap,
    test_zero_checks,
    test_backend_key,
    test_defaults,
    test_continue,
    test_ir,
    test_ir_repair,
    test_ir_check,
    test_ir_store,
    test_ir_kept,
    test_chat_kept,
    test_claims,
    test_closing,
    test_compaction,
    test_economy,
    test_work,
    test_keepalive,
    test_times,
    test_status,
    test_review,
    test_mend,
    test_tools,
    test_compare,
    test_compare_fixture,
    unsetenv('CODING_ENDPOINT_TOKEN'),
    unsetenv('CODING_ENDPOINT_RESTATE'),
    checks_done.

test_models :-
    ep_models_reply(request(get, '/v1/models', [], http(1, 1), [], []),
                    reply(200, _, Codes)),
    atom_codes(Text, Codes),
    (   sub_atom(Text, _, _, _, '"id":"c"'),
        sub_atom(Text, _, _, _, '"id":"cocolog"'),
        sub_atom(Text, _, _, _, '"id":"python"'),
        sub_atom(Text, _, _, _, '"id":"auto"'),
        \+ sub_atom(Text, _, _, _, '-r'),
        sub_atom(Text, _, _, _, '"name":"Python 3, method B"'),
        sub_atom(Text, _, _, _, '"name":"Auto: the task\'s languages, method B"'),
        sub_atom(Text, _, _, _, '"context_length":1000000'),
        sub_atom(Text, _, _, _, '"max_output_tokens":32768')
    ->  Got = all
    ;   Got = missing
    ),
    check('four models (one a language, and auto), their labels and limits', Got, all).

test_health :-
    ep_health_reply(request(get, '/health', [], http(1, 1), [], []),
                    reply(200, _, Codes)),
    atom_codes(Text, Codes),
    (   sub_atom(Text, _, _, _, '"reasoning":"on"'),
        sub_atom(Text, _, _, _, '"auth":"bearer"')
    ->  Got = healthy
    ;   Got = wrong
    ),
    check('health says reasoning and bearer', Got, healthy).

test_token :-
    Good = request(post, '/v1/chat/completions', [], http(1, 1),
                   [authorization-'Bearer test-token'], []),
    Bad = request(post, '/v1/chat/completions', [], http(1, 1),
                  [authorization-'Bearer wrong'], []),
    ( ep_token_ok(Good) -> G = yes ; G = no ),
    ( ep_token_ok(Bad) -> B = yes ; B = no ),
    check('the bearer token is accepted', G, yes),
    check('another token is refused', B, no),
    setenv('CODING_ENDPOINT_TOKEN', 'test-token, second-token'),
    Second = request(post, '/v1/chat/completions', [], http(1, 1),
                     [authorization-'Bearer second-token'], []),
    ( ep_token_ok(Second) -> S = yes ; S = no ),
    ( ep_token_ok(Bad) -> B2 = yes ; B2 = no ),
    check('a second listed token is accepted', S, yes),
    check('a token not listed is still refused', B2, no),
    setenv('CODING_ENDPOINT_TOKEN', 'test-token'),
    unsetenv('CODING_ENDPOINT_TOKEN'),
    ( ep_token_ok(Bad) -> Open = open ; Open = closed ),
    check('no token means no guard', Open, open),
    setenv('CODING_ENDPOINT_TOKEN', 'test-token').

test_cors :-
    Allowed = request(post, '/v1/chat/completions', [], http(1, 1),
                      [origin-'http://localhost:3000'], []),
    Other = request(post, '/v1/chat/completions', [], http(1, 1),
                    [origin-'http://example.com'], []),
    ep_cors(Allowed, AllowedHeaders),
    ep_cors(Other, OtherHeaders),
    (   memberchk('Access-Control-Allow-Origin'-'http://localhost:3000',
                  AllowedHeaders)
    ->  Yes = yes
    ;   Yes = no
    ),
    (   memberchk('Access-Control-Allow-Origin'-_, OtherHeaders)
    ->  No = present
    ;   No = absent
    ),
    check('an allowlisted origin is allowed', Yes, yes),
    check('another origin is not', No, absent).

test_body_json :-
    Nul = "{\"model\":\"cocolog\",\"messages\":[{\"role\":\"user\",\"content\":\"x\\u0000y\"}]}",
    ep_body_json_codes(Nul, Safe),
    (   codes_contains(Safe, [92, 117, 70, 70, 70, 68])
    ->  Fixed = yes
    ;   Fixed = no
    ),
    check('a NUL escape becomes the replacement character', Fixed, yes),
    (   catch(json_parse(Safe, json(Pairs)), _, fail),
        memberchk(messages-Messages, Pairs),
        Messages = [json(Message)],
        memberchk(content-Content, Message),
        atom_codes(Content, ContentCodes),
        codes_contains(ContentCodes, [65533])
    ->  Parsed = yes
    ;   Parsed = no
    ),
    check('the sanitized body parses', Parsed, yes),
    Plain = "{\"model\":\"x\"}",
    ep_body_json_codes(Plain, Same),
    check('a body with no NUL is unchanged', Same, Plain).

codes_contains(Codes, Seq) :-
    append(_, Rest, Codes),
    append(Seq, _, Rest),
    !.

test_guard :-
    ep_add_guide([json([role-system, content-agent])], 'GUIDE',
                 [json(Pairs)]),
    memberchk(content-Content, Pairs),
    atomic_list_concat(['agent', '\n\n', 'GUIDE'], Want),
    check('the guide follows the system prompt', Content, Want),
    ep_add_guide([json([role-user, content-hi])], 'GUIDE', Added),
    (   Added = [json(First), json([role-user, content-hi])],
        memberchk(role-system, First),
        memberchk(content-'GUIDE', First)
    ->  Got = prepended
    ;   Got = wrong
    ),
    check('a missing system prompt gets one', Got, prepended),
    %% (2.73.0) the work as a project: PMBOK's five process groups after
    %% the language guide, the frame alone where there is none, none when
    %% switched off
    unsetenv('CODING_ENDPOINT_PROJECT_FRAME'),
    ep_frame_guide('', F1), ep_frame_guide('GUIDE', F2),
    ep_add_guide([json([role-system, content-agent])], F1, [json(P3)]), memberchk(content-C3, P3),
    (   sub_atom(F1, 0, _, _, '# The work as a project'),
        forall(member(Grp, ['1. Initiating', '2. Planning', '3. Executing', '4. Monitoring and controlling', '5. Closing']),
               sub_atom(F1, _, _, _, Grp)),
        atomic_list_concat(['GUIDE', '\n\n', F1], F2),
        atomic_list_concat(['agent', '\n\n', F1], C3)
    ->  FR = framed ; FR = F1-F2 ),
    setenv('CODING_ENDPOINT_PROJECT_FRAME', off),
    ep_frame_guide('', F4), ep_frame_guide('GUIDE', F5),
    unsetenv('CODING_ENDPOINT_PROJECT_FRAME'),
    check('a request is sent the five process groups after its guide, in the system prompt; CODING_ENDPOINT_PROJECT_FRAME off sends none (2.73.0: no frame)',
          FR-F4-F5, framed-''-'GUIDE').

test_task_text :-
    Messages = [ json([role-system, content-agent]),
                 json([role-user, content-task]),
                 json([role-user, content-tool-result])
               ],
    ep_task_text(Messages, Text),
    check('the first user turn is the task', Text, task).

test_usage :-
    Reply = json([id-test,
                  created-1,
                  choices-[json([index-0,
                                 message-json([role-assistant, content-ok]),
                                 finish_reason-stop])],
                  usage-json([prompt_tokens-120,
                              completion_tokens-45,
                              total_tokens-165,
                              prompt_cache_hit_tokens-64,
                              completion_tokens_details-
                                  json([reasoning_tokens-30])])]),
    json_codes(Reply, Codes),
    ep_usage(Codes, Usage),
    ep_usage_json(Usage, Pairs),
    check('the trace reads token usage', Usage, usage(120, 45, 30, 165, 64)),
    check('the trace writes token usage', Pairs,
          [prompt_tokens-120, completion_tokens-45, reasoning_tokens-30,
           total_tokens-165, cache_hit_tokens-64]),
    json_codes(json([usage-json([prompt_tokens-7,
                                 completion_tokens-3,
                                 prompt_tokens_details-
                                     json([cached_tokens-2])])]),
               Codes2),
    ep_usage(Codes2, Fallback),
    check('a provider that names cached tokens another way', Fallback,
          usage(7, 3, 0, 10, 2)),
    json_codes(json([id-test]), EmptyCodes),
    ep_usage(EmptyCodes, None),
    check('a reply without usage is all zero', None, usage(0, 0, 0, 0, 0)).

test_effort_default :-
    ep_default_effort(json([model-c]), Omitted),
    ep_json_get(Omitted, reasoning_effort, E1),
    check('an omitted effort becomes none', E1, none),
    ep_default_effort(json([reasoning_effort-high]), Chosen),
    ep_json_get(Chosen, reasoning_effort, E2),
    check('a chosen effort is kept', E2, high),
    ep_default_effort(json([reasoning_effort-'']), Blank),
    ep_json_get(Blank, reasoning_effort, E3),
    check('a blank effort becomes none', E3, none).

test_loop_guard :-
    ep_test_calls(16, 848, Sixteen),
    ep_loop_verdict([json([role-assistant, tool_calls-Sixteen])],
                    Verdict16),
    check('sixteen repeated commands are a loop', Verdict16,
          repeat('shell:cat /tmp/names#.pl', 16, 16)),
    ep_test_calls(15, 848, Fifteen),
    ep_loop_verdict([json([role-assistant, tool_calls-Fifteen])],
                    Verdict15),
    check('fifteen repeated commands are allowed', Verdict15, ok),
    ep_test_edits(18, 1, Edits),
    ep_loop_verdict([json([role-assistant, tool_calls-Edits])], EditVerdict),
    check('eighteen different edits of one file are allowed',
          EditVerdict, ok),
    ep_test_same_edits(16, SameEdits),
    ep_loop_verdict([json([role-assistant, tool_calls-SameEdits])],
                    SameVerdict),
    (   SameVerdict = repeat(_, 16, 16)
    ->  Repeated = yes
    ;   Repeated = no
    ),
    check('sixteen identical edits are a loop', Repeated, yes),
    ep_tool_signature(read, '{"path":"/tmp/x.pl"}', ReadSignature),
    check('a path-only tool is keyed by its path', ReadSignature,
          'read:/tmp/x.pl'),
    ep_test_stdin(16, '', Waits),
    ep_loop_verdict([json([role-assistant, tool_calls-Waits])], WaitVerdict),
    check('PTY polls with no input are not a loop', WaitVerdict, ok),
    ep_test_stdin(16, 'y', Sends),
    ep_loop_verdict([json([role-assistant, tool_calls-Sends])], SendVerdict),
    (   SendVerdict = repeat(_, 16, 16)
    ->  Sent = yes
    ;   Sent = no
    ),
    check('sixteen identical PTY writes are a loop', Sent, yes).

ep_test_edits(0, _, []).
ep_test_edits(N, Start,
              [json([id-Id, type-function,
                     function-json([name-edit, arguments-Arguments])])|Rest]) :-
    N > 0,
    format(atom(Id), 'edit~w', [N]),
    format(atom(Arguments),
           '{"path":"/tmp/strategy.pl","oldString":"old ~w","newString":"new ~w"}',
           [Start, Start]),
    N1 is N - 1,
    Start1 is Start + 1,
    ep_test_edits(N1, Start1, Rest).

ep_test_same_edits(0, []).
ep_test_same_edits(N,
                   [json([id-Id, type-function,
                          function-json([name-edit,
                                         arguments-'{"path":"/tmp/strategy.pl","oldString":"same","newString":"same too"}'])])|Rest]) :-
    N > 0,
    format(atom(Id), 'same~w', [N]),
    N1 is N - 1,
    ep_test_same_edits(N1, Rest).

ep_test_stdin(0, _, []).
ep_test_stdin(N, Chars,
              [json([id-Id, type-function,
                     function-json([name-'write_stdin',
                                    arguments-Arguments])])|Rest]) :-
    N > 0,
    format(atom(Id), 'stdin~w', [N]),
    format(atom(Arguments),
           '{"session_id": ~w, "chars": "~w", "yield_time_ms": 30000, "max_output_tokens": 20000}',
           [N, Chars]),
    N1 is N - 1,
    ep_test_stdin(N1, Chars, Rest).

%% ---- the Responses route ----------------------------------------------

test_responses :-
    Input = json([model-'cocolog-r0',
                  input-[json([type-message, role-developer,
                               content-[json([type-input_text,
                                              text-developer])]]),
                         json([type-message, role-user,
                               content-[json([type-input_text,
                                              text-hi])]]),
                         json([type-function_call, call_id-'call_1',
                               name-shell, arguments-'{"cmd":"echo hi"}']),
                         json([type-function_call_output,
                               call_id-'call_1', output-hi])],
                  tools-[json([type-function, name-shell,
                               description-run,
                               parameters-json([type-object])]),
                         json([type-web_search])],
                  reasoning-json([effort-high])]),
    ep_responses_chat_body(Input, Chat),
    ep_json_get(Chat, messages, Messages),
    findall(Role, ( member(Message, Messages),
                    ep_json_get(Message, role, Role) ), Roles),
    check('responses messages keep their order', Roles,
          [system, user, assistant, tool]),
    ep_json_get(Chat, tools, Tools),
    length(Tools, ToolCount),
    check('responses tools are functions alone', ToolCount, 1),
    ep_json_get(Chat, reasoning_effort, Effort),
    check('a responses effort reaches the chat body', Effort, high),
    ep_responses_chat_body('session-with-no-memo', Input, NoMemoChat),
    ep_json_get(NoMemoChat, messages, NoMemoMessages),
    length(NoMemoMessages, NoMemoCount),
    check('a session with no memo still translates', NoMemoCount, 4),
    (   member(NoMemoMessage, NoMemoMessages),
        ep_json_get(NoMemoMessage, role, assistant),
        ep_json_get(NoMemoMessage, reasoning_content, '')
    ->  EmptyField = yes
    ;   EmptyField = no
    ),
    check('a thinking-mode assistant keeps an empty reasoning field',
          EmptyField, yes),
    Reply = json([choices-[json([message-json([role-assistant,
                                               content-'OK'])])],
                  usage-json([prompt_tokens-3, completion_tokens-1,
                              total_tokens-4])]),
    json_codes(Reply, Codes),
    ep_responses_events(Codes, 'cocolog-r0', Events, Response),
    (   member('response.output_text.delta'-Event, Events),
        ep_json_get(Event, delta, 'OK')
    ->  Delta = yes
    ;   Delta = no
    ),
    check('a responses stream carries the text delta', Delta, yes),
    (   member('response.completed'-Done, Events),
        ep_json_get(Done, response, DoneResponse),
        ep_json_get(DoneResponse, status, completed)
    ->  Completed = yes
    ;   Completed = no
    ),
    check('a responses stream completes', Completed, yes),
    ep_json_get(Response, object, Object),
    check('the final reply is a response object', Object, response),
    ep_responses_sse(Events, SseCodes),
    atom_codes(Sse, SseCodes),
    (   sub_atom(Sse, _, _, _, 'event: response.created'),
        sub_atom(Sse, _, _, _, 'event: response.completed')
    ->  Framed = yes
    ;   Framed = no
    ),
    check('responses events are framed as SSE', Framed, yes),
    CallReply = json([choices-[json([message-json([role-assistant,
                                                   content- @(null),
                                                   tool_calls-[json([id-'call_9',
                                                                     type-function,
                                                                     function-json([name-shell,
                                                                                    arguments-'{}'])])]])])],
                      usage-json([prompt_tokens-3, completion_tokens-1,
                                  total_tokens-4])]),
    json_codes(CallReply, CallCodes),
    ep_responses_events(CallCodes, 'cocolog-r0', CallEvents, _),
    (   member('response.output_item.done'-CallEvent, CallEvents),
        ep_json_get(CallEvent, item, CallItem),
        ep_json_get(CallItem, type, function_call),
        ep_json_get(CallItem, call_id, 'call_9')
    ->  Call = yes
    ;   Call = no
    ),
    check('a chat tool call becomes a function_call item', Call, yes).

%% DeepSeek's thinking mode wants the last reasoning back; Codex drops a
%% reasoning item, so the endpoint remembers it and rebuilds it.
test_responses_memo :-
    MemoMessage = json([role-assistant,
                        content-thinking,
                        reasoning_content-because,
                        tool_calls-[json([id-'call_7',
                                          type-function,
                                          function-json([name-shell,
                                                         arguments-'{}'])])]]),
    Reply = json([choices-[json([message-MemoMessage])],
                  usage-json([prompt_tokens-3, completion_tokens-1,
                              total_tokens-4])]),
    json_codes(Reply, Codes),
    ep_responses_events('memo-session', Codes, 'c-r0', _Events, _),
    Input = json([model-'c-r0',
                  input-[json([type-message, role-user,
                               content-[json([type-input_text, text-go])]]),
                         json([type-function_call, call_id-'call_7',
                               name-shell, arguments-'{}']),
                         json([type-function_call_output, call_id-'call_7',
                               output-ok]),
                         json([type-message, role-assistant,
                               content-[json([type-output_text,
                                              text-thinking])]])]]),
    ep_responses_chat_body('memo-session', Input, Chat),
    ep_json_get(Chat, messages, Messages),
    (   member(Message, Messages),
        ep_json_get(Message, role, assistant),
        ep_json_get(Message, tool_calls, _),
        ep_json_get(Message, reasoning_content, because)
    ->  CallsMemo = yes
    ;   CallsMemo = no
    ),
    check('the reasoning of tool calls is put back', CallsMemo, yes),
    (   member(TextMessage, Messages),
        ep_json_get(TextMessage, role, assistant),
        ep_json_get(TextMessage, content, thinking),
        ep_json_get(TextMessage, reasoning_content, because)
    ->  TextMemo = yes
    ;   TextMemo = no
    ),
    check('the reasoning of an assistant text is put back', TextMemo, yes).

%% ---- the Anthropic backend -------------------------------------------

%% (2.69.2) the first block of a replayed assistant turn whose tool call is
%% Id, its reasoning_content another text than its reply's thinking
test_first_block(Id, First) :-
    Chat = json([model-x, messages-[json([role-user, content-go]),
                                    json([role-assistant, content-'', reasoning_content-'other text',
                                          tool_calls-[json([id-Id, type-function,
                                                            function-json([name-shell, arguments-'{}'])])]])]]),
    ep_anthropic_body(Chat, AB), ep_json_get(AB, messages, Ms),
    member(M, Ms), ep_json_get(M, role, assistant), ep_json_get(M, content, [First|_]), !.

test_anthropic :-
    nb_setval('$ep_signed_seen', false), nb_setval('$ep_signed_memo', []),
    Chat = json([model-x, max_tokens-100,
                 messages-[json([role-system, content-sys]),
                           json([role-user, content-go]),
                           json([role-assistant, content-'',
                                 reasoning_content-'looked at it',
                                 tool_calls-[json([id-'call_1',
                                                   type-function,
                                                   function-json([name-shell,
                                                                  arguments-'{"cmd":"echo hi"}'])])]]),
                           json([role-tool, tool_call_id-'call_1',
                                 content-hi])],
                 tools-[json([type-function,
                              function-json([name-shell, description-run,
                                             parameters-json([type-object])])])],
                 tool_choice-auto]),
    ep_anthropic_body(Chat, Anthropic),
    ep_json_get(Anthropic, system, System),    check('an Anthropic request lifts the system prompt', System, sys),
    ep_json_get(Anthropic, messages, Messages),
    findall(Role, (member(Message, Messages),
                    ep_json_get(Message, role, Role)), Roles),
    check('an Anthropic request keeps user, assistant and tool result',
          Roles, [user, assistant, user]),
    (   member(Assistant, Messages),
        ep_json_get(Assistant, role, assistant),
        ep_json_get(Assistant, content, AssistantBlocks),
        member(json(ThinkPairs), AssistantBlocks),
        memberchk(type-thinking, ThinkPairs),
        memberchk(thinking-'looked at it', ThinkPairs),
        member(json(BlockPairs), AssistantBlocks),
        memberchk(type-tool_use, BlockPairs),
        memberchk(input-json(InputPairs), BlockPairs),
        memberchk(cmd-'echo hi', InputPairs)
    ->  InputOk = yes
    ;   InputOk = no
    ),
    check('an Anthropic tool call carries its thinking and an input object',
          InputOk, yes),
    ColdCall = json([id-'call_9', type-function,
                     function-json([name-shell, arguments-'{}'])]),
    ColdAssistant = json([role-assistant, content-'',
                          tool_calls-[ColdCall]]),
    ColdChat = json([model-x,
                     messages-[json([role-user, content-go]),
                               ColdAssistant]]),
    ep_anthropic_body(ColdChat, ColdAnthropic),
    ep_json_get(ColdAnthropic, messages, ColdMessages),
    (   member(ColdMessage, ColdMessages),
        ep_json_get(ColdMessage, role, assistant),
        ep_json_get(ColdMessage, content, [json(ColdPairs)|_]),
        memberchk(type-thinking, ColdPairs),
        memberchk(thinking-'(thinking omitted)', ColdPairs)
    ->  ColdOk = yes
    ;   ColdOk = no
    ),
    check('a cold tool turn carries the placeholder thinking', ColdOk, yes),
    (   member(ToolResult, Messages),
        ep_json_get(ToolResult, role, user),
        ep_json_get(ToolResult, content, [json(ResultPairs)]),
        memberchk(type-tool_result, ResultPairs),
        memberchk(tool_use_id-'call_1', ResultPairs)
    ->  ResultOk = yes
    ;   ResultOk = no
    ),
    check('an Anthropic tool result answers its call', ResultOk, yes),
    Reply = json([id-'msg_1', model-x,
                  content-[json([type-thinking, thinking-'weighed it']),
                           json([type-text, text-ok]),
                           json([type-tool_use, id-'call_2',
                                 name-shell,
                                 input-json([cmd-'echo hi'])])],
                  stop_reason-tool_use,
                  usage-json([input_tokens-10, output_tokens-5,
                              cache_read_input_tokens-2,
                              output_tokens_details-
                                  json([thinking_tokens-1])])]),
    json_codes(Reply, Codes),
    ep_anthropic_reply(200, Codes, Status, ChatCodes),
    check('an Anthropic reply has status 200', Status, 200),
    json_parse(ChatCodes, json(OutPairs)),
    memberchk(choices-[json(Choice)|_], OutPairs),
    memberchk(message-json(Message), Choice),
    ep_json_get(json(Message), content, ok),
    ep_json_get(json(Message), reasoning_content, Reasoning),
    check('an Anthropic reply carries its thinking as reasoning_content',
          Reasoning, 'weighed it'),
    ep_json_get(json(Message), tool_calls, [json(Call)|_]),
    memberchk(function-json(Function), Call),
    memberchk(name-shell, Function),
    memberchk(arguments-Arguments, Function),
    atom(Arguments),
    check('an Anthropic reply becomes a chat reply', ok, ok),
    memberchk(finish_reason-tool_calls, Choice),
    memberchk(usage-json(Usage), OutPairs),
    memberchk(prompt_tokens-12, Usage),
    memberchk(completion_tokens-5, Usage),
    memberchk(total_tokens-17, Usage),
    memberchk(prompt_cache_hit_tokens-2, Usage),
    check('an Anthropic reply carries its usage', Usage,
          [prompt_tokens-12, completion_tokens-5, total_tokens-17,
           prompt_cache_hit_tokens-2,
           completion_tokens_details-json([reasoning_tokens-1])]),
    %% (2.70.0) prompt caching: the system prompt at an explicit breakpoint
    %% and the automatic one asked for, where it is on; nothing where off
    setenv('CODING_ENDPOINT_PROMPT_CACHE', on),
    ep_anthropic_body(Chat, CachedBody),
    setenv('CODING_ENDPOINT_PROMPT_CACHE', off),
    ep_anthropic_body(Chat, PlainBody),
    unsetenv('CODING_ENDPOINT_PROMPT_CACHE'),
    (   ep_json_get(CachedBody, system, CS), ep_json_get(CachedBody, cache_control, CC),
        ep_json_get(PlainBody, system, PS), \+ ep_json_get(PlainBody, cache_control, _)
    ->  CacheW = CS-CC-PS ; CacheW = none ),
    check('prompt caching: the system prompt a cached block kept an hour and the automatic breakpoint asked for; off, neither (2.70.0, 2.93.0)',
          CacheW, [json([type-text, text-sys, cache_control-json([type-ephemeral, ttl-'1h'])])]-json([type-ephemeral])-sys),
    setenv('CODING_ENDPOINT_PROMPT_CACHE', on),
    setenv('CODING_ENDPOINT_SYSTEM_TTL', '5m'),
    ep_anthropic_body(Chat, Cached5),
    unsetenv('CODING_ENDPOINT_SYSTEM_TTL'),
    unsetenv('CODING_ENDPOINT_PROMPT_CACHE'),
    ( ep_json_get(Cached5, system, CS5) -> true ; CS5 = none ),
    check('CODING_ENDPOINT_SYSTEM_TTL=5m: the system prompt kept five minutes, as through 2.92.0',
          CS5, [json([type-text, text-sys, cache_control-json([type-ephemeral])])]),
    %% (2.95.0) the agent's calls take an effort: CODING_ENDPOINT_EFFORT,
    %% else the client's for Anthropic's own API, else none
    Chat = json(ChatPairs), ChatH = json([reasoning_effort-high|ChatPairs]),
    setenv('CODING_ENDPOINT_BACKEND', 'http://127.0.0.1:1/v1/messages'),
    setenv('CODING_ENDPOINT_API', anthropic),
    ep_anthropic_body(ChatH, EB0), ep_anthropic_effort(ChatH, EB0, EB1),
    ( ep_json_get(EB1, output_config, OCa) -> true ; OCa = none ),
    setenv('CODING_ENDPOINT_EFFORT', xhigh),
    ep_anthropic_effort(ChatH, EB0, EB2),
    ( ep_json_get(EB2, output_config, OCb) -> true ; OCb = none ),
    setenv('CODING_ENDPOINT_EFFORT', none),
    ep_anthropic_effort(ChatH, EB0, EB3),
    ( ep_json_get(EB3, output_config, OCc) -> true ; OCc = none ),
    unsetenv('CODING_ENDPOINT_EFFORT'),
    setenv('CODING_ENDPOINT_BACKEND', 'http://api.anthropic.com.test/v1/messages'),
    ep_anthropic_effort(ChatH, EB0, EB4),
    ( ep_json_get(EB4, output_config, OCd) -> true ; OCd = none ),
    ep_anthropic_effort(Chat, EB0, EB5),
    ( ep_json_get(EB5, output_config, OCe) -> true ; OCe = none ),
    unsetenv('CODING_ENDPOINT_BACKEND'),
    unsetenv('CODING_ENDPOINT_API'),
    check('the agent''s effort: none elsewhere; CODING_ENDPOINT_EFFORT; its none; the client''s at api.anthropic.com; a client that names none (2.95.0)',
          [OCa, OCb, OCc, OCd, OCe],
          [none, json([effort-xhigh]), none, json([effort-high]), none]),
    %% (2.95.1) a refusal of an unsigned block tells the endpoint the
    %% backend signs, and the request goes again without it
    signing_server(SPidS, SPort),
    format(atom(SUrl), 'http://127.0.0.1:~w/v1/messages', [SPort]),
    setenv('CODING_ENDPOINT_BACKEND', SUrl),
    setenv('CODING_ENDPOINT_API', anthropic),
    setenv('CODING_ENDPOINT_KEY_ENV', 'test-signing-key'),
    nb_setval('$ep_signed_seen', false),
    SBody = json([model-auto, messages-[json([role-user, content-'go']),
                                        json([role-assistant, content-'',
                                              tool_calls-[json([id-call_s1, type-function,
                                                                function-json([name-shell, arguments-'{}'])])]]),
                                        json([role-tool, tool_call_id-call_s1, content-'ok'])]]),
    catch(ep_forward(SBody, auto, SStatus, SResp), SE, (SStatus = raised(SE), SResp = "")),
    ( catch(ep_reply_text(SResp, SText), _, fail) -> true ; SText = none ),
    ( catch(nb_getval('$ep_signed_seen', SSeen), _, fail) -> true ; SSeen = unset ),
    proc_stop(SPidS),
    unsetenv('CODING_ENDPOINT_BACKEND'),
    unsetenv('CODING_ENDPOINT_API'),
    unsetenv('CODING_ENDPOINT_KEY_ENV'),
    nb_setval('$ep_signed_seen', false),
    check('a backend that refuses an unsigned thinking block is taken to sign, and the request goes again without it (2.95.1)',
          SStatus-SText-SSeen, 200-'SIGNED-OK'-true),
    %% (2.69.2) the thinking a reply gave is kept as it came, under its
    %% tool calls: replayed exactly (unsigned, as call_2's; signed, as
    %% call_3's; none at all, as call_4's), and once a backend has signed
    %% a turn it keeps none for carries none
    test_first_block(call_2, F2),
    Signed = json([id-'msg_3', model-x,
                   content-[json([type-thinking, thinking-'signed thought', signature-sig3]),
                            json([type-tool_use, id-call_3, name-shell, input-json([])])],
                   stop_reason-tool_use, usage-json([input_tokens-1, output_tokens-1])]),
    json_codes(Signed, SCodes), ep_anthropic_reply(200, SCodes, _, _),
    NoThink = json([id-'msg_4', model-x,
                    content-[json([type-tool_use, id-call_4, name-shell, input-json([])])],
                    stop_reason-tool_use, usage-json([input_tokens-1, output_tokens-1])]),
    json_codes(NoThink, NCodes), ep_anthropic_reply(200, NCodes, _, _),
    test_first_block(call_3, F3), test_first_block(call_4, F4), test_first_block(call_8, F8),
    check('the thinking a reply gave replayed as it came: unsigned, signed whole, none; after a signed one a turn kept for nothing carries none (2.69.2: an unsigned copy of reasoning_content, which Anthropic refuses)',
          [F2, F3, F4, F8],
          [json([type-thinking, thinking-'weighed it']),
           json([type-thinking, thinking-'signed thought', signature-sig3]),
           json([type-tool_use, id-call_4, name-shell, input-json([])]),
           json([type-tool_use, id-call_8, name-shell, input-json([])])]),
    %% (2.70.1) Anthropic's own API signs from the start: a cold turn after
    %% a restart (nothing kept, nothing signed seen) carries no placeholder
    nb_setval('$ep_signed_seen', false), nb_setval('$ep_signed_memo', []),
    setenv('CODING_ENDPOINT_API', anthropic),
    atom_concat('https://', 'api.anthropic.com/v1/messages', AnthropicUrl),
    setenv('CODING_ENDPOINT_BACKEND', AnthropicUrl),
    test_first_block(call_5, F5),
    unsetenv('CODING_ENDPOINT_BACKEND'), unsetenv('CODING_ENDPOINT_API'),
    test_first_block(call_6, F6),
    check('a cold turn to Anthropic''s own API carries no thinking block, to another backend the placeholder (2.70.1: after a restart the placeholder was refused)',
          F5-F6, json([type-tool_use, id-call_5, name-shell, input-json([])])-json([type-thinking, thinking-'other text'])),
    %% (2.70.2) a reply the endpoint asked for again keeps no thinking: it
    %% was made in a conversation the client never holds
    Signed7 = json([id-'msg_7', model-x,
                    content-[json([type-thinking, thinking-t7, signature-sig7]),
                             json([type-tool_use, id-call_7, name-shell, input-json([])])],
                    stop_reason-tool_use, usage-json([input_tokens-1, output_tokens-1])]),
    json_codes(Signed7, S7Codes), ep_anthropic_reply(200, S7Codes, _, Chat7),
    append(Chat7, " ", Other7),
    (   ep_thinking_unkeep(Chat7, Chat7) -> Same7 = unkept ; Same7 = kept ),
    test_first_block(call_7, F7a),
    ignore(ep_thinking_unkeep(Other7, Chat7)),
    test_first_block(call_7, F7b),
    check('a reply the endpoint asked for again keeps no thinking; one it passed on as it came keeps it (2.70.2: replayed, Anthropic refused it as bound to another conversation)',
          Same7-F7a-F7b,
          kept-json([type-thinking, thinking-t7, signature-sig7])-json([type-tool_use, id-call_7, name-shell, input-json([])])),
    %% (2.69.2) a backend's error is the client's error: through 2.69.1 the
    %% chat route's memo failed on a reply with no choice, and the client
    %% was told 405
    setenv('CODING_ENDPOINT_API', anthropic),
    setenv('CODING_ENDPOINT_BACKEND', 'http://127.0.0.1:9/v1/messages'),
    setenv('CODING_ENDPOINT_TIMEOUT', '5'),
    atom_codes('{"model":"python","stream":false,"messages":[{"role":"user","content":"go"}]}', EBody),
    ERequest = request(post, '/v1/chat/completions', [], http(1, 1), [authorization-'Bearer test-token'], EBody),
    (   httpd_page('/v1/chat/completions', ERequest, reply(EStatus, _, _)) -> true ; EStatus = failed ),
    unsetenv('CODING_ENDPOINT_BACKEND'), unsetenv('CODING_ENDPOINT_API'), unsetenv('CODING_ENDPOINT_TIMEOUT'),
    check('a backend that does not answer is the client''s 502, never a 405 (2.69.2)', EStatus, 502),
    !.

test_chat_thinking :-
    Req = request(post, '/v1/chat/completions', [], http(1, 1),
                  ['x-opencode-session-id'-'test-thinking-session'], []),
    Call = json([id-'call_7', type-function,
                 function-json([name-shell, arguments-'{}'])]),
    Reply = json([id-x,
                  choices-[json([index-0,
                                 message-json([role-assistant, content-'',
                                               reasoning_content-'weighed it',
                                               tool_calls-[Call]])])]]),
    json_codes(Reply, ReplyCodes),
    ep_chat_memo(Req, ReplyCodes),
    Messages = [json([role-user, content-go]),
                json([role-assistant, content-'', tool_calls-[Call]])],
    ep_chat_restore(Req, Messages, Restored),
    (   Restored = [_, json(RestoredPairs)],
        memberchk(reasoning_content-'weighed it', RestoredPairs)
    ->  RestoredOk = yes
    ;   RestoredOk = no
    ),
    check('a chat assistant turn gets its thinking back', RestoredOk, yes),
    Other = request(post, '/v1/chat/completions', [], http(1, 1),
                    ['x-opencode-session-id'-'test-thinking-other'], []),
    ep_chat_restore(Other, Messages, Kept),
    check('an unknown session keeps the turn as it came', Kept, Messages),
    !.

ep_test_calls(0, _, []).
ep_test_calls(N, Start, [json([id-Id, type-function,
                              function-json([name-shell, arguments-Arguments])])|Rest]) :-
    N > 0,
    format(atom(Id), 'call~w', [N]),
    format(atom(Arguments), '{"command":"cat /tmp/names~w.pl"}', [Start]),
    N1 is N - 1,
    Start1 is Start + 1,
    ep_test_calls(N1, Start1, Rest).

test_sse :-
    Reply = json([id-test,
                  created-1,
                  choices-[json([index-0,
                                 message-json([role-assistant, content-ok]),
                                 finish_reason-stop])]]),
    json_codes(Reply, Codes),
    ep_sse(Codes, c, Sse),
    atom_codes(Text, Sse),
    (   sub_atom(Text, 0, 6, _, 'data: '),
        sub_atom(Text, _, _, _, '"content":"ok"'),
        sub_atom(Text, _, _, _, '"finish_reason":"stop"'),
        sub_atom(Text, _, 14, 0, 'data: [DONE]\n\n')
    ->  Got = sse
    ;   Got = wrong
    ),
    check('a non-stream reply becomes SSE', Got, sse).

test_sse_usage :-
    Reply = json([id-test,
                  created-1,
                  choices-[json([index-0,
                                 message-json([role-assistant, content-ok,
                                               reasoning_content-think]),
                                 finish_reason-stop])],
                  usage-json([prompt_tokens-120,
                              completion_tokens-45,
                              total_tokens-165,
                              prompt_cache_hit_tokens-64,
                              completion_tokens_details-
                                  json([reasoning_tokens-30])])]),
    json_codes(Reply, Codes),
    ep_sse(Codes, c, Sse),
    atom_codes(Text, Sse),
    (   sub_atom(Text, _, _, _, '"choices":[]'),
        sub_atom(Text, _, _, _, '"usage":{'),
        sub_atom(Text, _, _, _, '"prompt_tokens":120'),
        sub_atom(Text, _, _, _, '"completion_tokens":45'),
        sub_atom(Text, _, _, _, '"total_tokens":165'),
        sub_atom(Text, _, _, _, '"cached_tokens":64'),
        sub_atom(Text, _, _, _, '"reasoning_content":"think"'),
        sub_atom(Text, _, _, _, '"reasoning_tokens":30')
    ->  Got = usage
    ;   Got = wrong
    ),
    check('the SSE bridge sends usage before DONE', Got, usage).

test_sse_tools :-
    Reply = json([id-test,
                  created-1,
                  choices-[json([index-0,
                                 message-json(
                                     [ role-assistant,
                                       content- @(null),
                                       tool_calls-
                                           [ json([id-call1,
                                                   type-function,
                                                   function-json(
                                                       [name-write,
                                                        arguments-'{}'])]) ]
                                     ]),
                                 finish_reason-tool_calls])]]),
    json_codes(Reply, Codes),
    ep_sse(Codes, c, Sse),
    atom_codes(Text, Sse),
    (   sub_atom(Text, _, _, _, '"tool_calls"'),
        sub_atom(Text, _, _, _, '"index":0'),
        sub_atom(Text, _, _, _, '"name":"write"'),
        sub_atom(Text, _, _, _, '"finish_reason":"tool_calls"')
    ->  Got = tools
    ;   Got = wrong
    ),
    check('tool calls survive the SSE bridge', Got, tools).

test_reasoning :-
    endpoint_reason(
        'Write a program that reads a line and prints its words sorted.',
        Obs, _, _),
    (   Obs \== [],
        member(Obligation, Obs),
        sub_atom(Obligation, _, _, _, 'words')
    ->  Got = read
    ;   Got = nothing
    ),
    check('the reasoner reads the request', Got, read).

test_about :-
    endpoint_reason(
        'Alice owns a red car. Every employee that is authorized may access the server.',
        _, _, Terms),
    (   Terms \== []
    ->  TermsRead = parsed
    ;   TermsRead = unparsed
    ),
    check('the reasoner parses a controlled-English request', TermsRead, parsed),
    ep_about_note(Terms, About),
    (   sub_atom(About, _, _, _, 'What the request is about'),
        sub_atom(About, _, _, _, 'concepts'),
        sub_atom(About, _, _, _, 'Why is '),
        sub_atom(About, _, _, _, 'important to this task')
    ->  AboutRead = about
    ;   AboutRead = missing
    ),
    check('the reasoning note names the concepts and asks why they matter',
          AboutRead, about),
    ep_about_note([], NoTerms),
    check('a request with no terms adds no concept note', NoTerms, '').

%% A task the grammar reads already is its own controlled English, so these
%% need no model; a stub answers the one that does (test_controlled_live).
ep_controlled_task('Alice owns a car. Bob sleeps.').

ep_first_user([json(Pairs)|_], Content) :-
    memberchk(role-user, Pairs),
    !,
    memberchk(content-Content, Pairs).
ep_first_user([_|Rest], Content) :-
    ep_first_user(Rest, Content).

test_c_reasoning :-
    ep_controlled_task(Task),
    Messages = [json([role-user, content-Task])],
    Request = request(post, '/v1/chat/completions', [], http(1, 1), [], []),
    ep_reasoning_setting(Request, c, Setting),
    ep_mode(false, Setting, Mode),
    ep_controlled(c, Mode, false, Messages, Messages1, N),
    ep_controlled_note(['Alice owns a car.', 'Bob sleeps.'], Note),
    atom_concat(Task, Note, Want),
    ep_first_user(Messages1, Got),
    check('the C model gets the controlled note after its task', Mode-N-Got,
          reasoning-2-Want),
    (   sub_atom(Note, _, _, _, '# The request in controlled English'),
        sub_atom(Note, _, _, _, 'one sentence a line:\n\nAlice owns a car.\nBob sleeps.')
    ->  Shape = bench
    ;   Shape = other
    ),
    check('the note is the benchmark''s, one sentence a line', Shape, bench),
    ep_add_guide(Messages1, 'GUIDE', Messages2),
    Messages2 = [json(System)|_],
    memberchk(content-SystemText, System),
    check('the system prompt is the guide alone', SystemText, 'GUIDE'),
    Prose = [json([role-user, content-'Write hello.c that prints hello.'])],
    ep_controlled(c, reasoning, false, Prose, Prose1, ProseN),
    check('prose with no model and nothing saved gets no note', ProseN-Prose1, 0-Prose),
    ep_controlled(c, reasoning, true, Messages, Title1, TitleN),
    check('a title request gets no note', TitleN-Title1, 0-Messages).

test_reasoning_headers :-
    ep_controlled_task(Task),
    Messages = [json([role-user, content-Task])],
    Off = request(post, '/v1/chat/completions', [], http(1, 1),
                  ['x-coding-reasoning'-'0'], []),
    Eight = request(post, '/v1/chat/completions', [], http(1, 1),
                    ['x-coding-reasoning'-'8'], []),
    ep_reasoning_setting(Off, c, OffSetting),
    ep_mode(false, OffSetting, OffMode),
    ep_controlled(c, OffMode, false, Messages, OffMessages, OffN),
    ep_reasoning_setting(Eight, c, EightSetting),
    ep_mode(false, EightSetting, EightMode),
    ep_controlled(c, EightMode, false, Messages, _, EightN),
    check('x-coding-reasoning 0 sends no note', OffMode-OffN-OffMessages,
          plain-0-Messages),
    check('x-coding-reasoning 8 sends the note', EightMode-EightN, reasoning-2).

test_model_suffix :-
    Empty = request(post, '/v1/chat/completions', [], http(1, 1), [], []),
    ep_alias('cocolog-r8', Alias),
    ep_reasoning_setting(Empty, 'cocolog-r8', Setting),
    ep_mode(false, Setting, Mode),
    check('cocolog-r8 selects cocolog', Alias, cocolog),
    check('cocolog-r8 keeps the pass on', Mode-Setting,
          reasoning-count(8)).

test_python :-
    Empty = request(post, '/v1/chat/completions', [], http(1, 1), [], []),
    ep_alias('python-r8', Alias),
    ep_reasoning_setting(Empty, 'python-r8', Setting),
    ep_mode(false, Setting, Mode),
    check('python-r8 selects python', Alias, python),
    check('python-r8 keeps the pass on', Mode-Setting,
          reasoning-count(8)),
    setenv('CODING_ENDPOINT_PYTHON_GUIDE', on),
    ep_guide(python, Guide),
    unsetenv('CODING_ENDPOINT_PYTHON_GUIDE'),
    (   sub_atom(Guide, _, _, _, 'Python 3')
    ->  GuideRead = python
    ;   GuideRead = wrong
    ),
    check('python has its own guide, sent where its switch is on',
          GuideRead, python),
    ep_guide(python, GuideOff),
    check('python is sent no guide by default (2.20.0)', GuideOff, ''),
    ep_controlled_task(Task),
    Messages = [json([role-system, content-'SYSTEM']),
                json([role-user, content-Task]),
                json([role-assistant, content-'Done.']),
                json([role-user, content-'Alice sleeps.'])],
    ep_controlled(python, reasoning, false, Messages, Messages1, N),
    Messages1 = [S1, json(U1), A1, L1],
    memberchk(content-C1, U1),
    (   sub_atom(C1, 0, _, _, Task),
        sub_atom(C1, _, _, 0, 'Alice owns a car.\nBob sleeps.')
    ->  First = noted
    ;   First = other
    ),
    check('python: the note goes into the first user turn alone', N-First-[S1, A1, L1],
          2-noted-[json([role-system, content-'SYSTEM']),
                   json([role-assistant, content-'Done.']),
                   json([role-user, content-'Alice sleeps.'])]),
    ep_controlled(cocolog, reasoning, false, Messages, _, CocologN),
    check('cocolog gets the note too (2.19.0)', CocologN, 2),
    setenv('CODING_ENDPOINT_CONTROLLED_LANGS', 'Python, cocolog'),
    ep_controlled(cocolog, reasoning, false, Messages, _, AskedN),
    ep_controlled(c, reasoning, false, Messages, _, CN),
    check('CODING_ENDPOINT_CONTROLLED_LANGS names the languages', AskedN-CN, 2-0),
    setenv('CODING_ENDPOINT_CONTROLLED_LANGS', none),
    ep_controlled(python, reasoning, false, Messages, _, NoneN),
    check('none names no language', NoneN, 0),
    unsetenv('CODING_ENDPOINT_CONTROLLED_LANGS'),
    setenv('CODING_ENDPOINT_CONTROLLED_MAX', '10'),
    ep_controlled(python, reasoning, false, Messages, _, LongN),
    check('a task past CODING_ENDPOINT_CONTROLLED_MAX gets no note', LongN, 0),
    unsetenv('CODING_ENDPOINT_CONTROLLED_MAX').

%% The restatement asks live mode's model, here a stub: no call leaves the
%% process, and REASON_LIVE_KEY is a dummy, so ep_restate_backend/0 copies
%% no key of the shell's.
test_controlled_live :-
    setenv('REASON_LIVE_KEY', 'test-live-key'),
    setenv('CODING_ENDPOINT_RESTATE', on),
    retractall(reason_live_stub(_, _, _)),
    reason_live_forget,
    reason_live_stats_reset,
    Task = 'Write a Python program that prints the sum of two numbers it reads.',
    assertz(reason_live_stub('sum of two numbers', 1,
        '{"sentences": ["Every program reads two numbers.", "Every program prints a sum and a number."]}')),
    assertz(reason_live_stub('sum of two numbers', 2,
        '{"sentences": ["Every program reads two numbers.", "Every program prints a sum."]}')),
    Messages = [json([role-user, content-Task])],
    ep_controlled(python, reasoning, false, Messages, Messages1, N1),
    ep_first_user(Messages1, C1),
    (   sub_atom(C1, _, _, 0, 'one sentence a line:\n\nEvery program reads two numbers.\nEvery program prints a sum.')
    ->  Live = noted
    ;   Live = C1
    ),
    check('live: the task said again by a model, each sentence read', N1-Live, 2-noted),
    reason_live_stats(Stats1),
    memberchk(calls-Calls1, Stats1),
    check('a sentence the grammar did not read went back once', Calls1, 2),
    findall(S, reason_live_restatement(Task, S), Saved),
    check('the restatement is kept in the knowledge base', Saved,
          [['Every program reads two numbers.', 'Every program prints a sum.']]),
    ep_controlled(python, reasoning, false, Messages, Messages2, _),
    reason_live_stats(Stats2),
    memberchk(calls-Calls2, Stats2),
    check('the next turn of the session asks no model', Calls2-Messages2, 2-Messages1),
    setenv('CODING_ENDPOINT_RESTATE', off),
    retractall(reason_live_stub(_, _, _)),
    ep_controlled(python, reasoning, false, Messages, Messages3, _),
    check('with the restatement off, what was kept is still sent', Messages3, Messages1),
    reason_live_forget,
    reason_set_mode(static),
    unsetenv('REASON_LIVE_KEY').

%% ---- method B's note (since 2.18.0) --------------------------------------

%% The signature lines of a task: list markers and backticks off, a meaning
%% that goes on in the next lines joined, a name once, four at most.
test_derive_tasks :-
    Text = 'Make a package `nums` of two files.\n\n1. `is_prime(n: int) -> bool: true when n is a prime number.`\n   Numbers less than 2 are not prime.\n- total(xs: list of int) -> int: the sum of xs.\n* is_prime(n: int) -> bool: again.\n\nWrite tests too.',
    ep_derive_tasks(Text, Tasks),
    check('the signature lines, each with its meaning', Tasks,
          [is_prime-'is_prime(n: int) -> bool: true when n is a prime number. Numbers less than 2 are not prime.',
           total-'total(xs: list of int) -> int: the sum of xs.']),
    ep_derive_tasks('Write a Python program that prints the sum of two numbers it reads.', None),
    check('a task with no signature names no function', None, []),
    setenv('CODING_ENDPOINT_DERIVE_FUNCTIONS', '1'),
    ep_derive_tasks(Text, One),
    unsetenv('CODING_ENDPOINT_DERIVE_FUNCTIONS'),
    findall(F, member(F-_, One), Fs),
    check('at most CODING_ENDPOINT_DERIVE_FUNCTIONS of them', Fs, [is_prime]),
    %% 2.18.1: a list item, or a heading, ends the meaning
    ep_derive_tasks('- `numtools/primes.py` with:\n  - `count_primes(n: int) -> int: the number of primes from 2 to n.`\n- `numtools/digits.py` with one function:\n## Tests\n', Items),
    check('a list item or a heading ends the meaning (2.18.1)', Items,
          [count_primes-'count_primes(n: int) -> int: the number of primes from 2 to n.']),
    ep_derive_tasks('- `f(n: int) -> int: n plus one.`\n# Notes\nmore', Heading),
    check('a heading ends it too', Heading, [f-'f(n: int) -> int: n plus one.']).

td_stub(Key, Lines) :-
    atomic_list_concat(Lines, '\n', Reply),
    assertz(reason_live_stub(Key, derive, Reply)).

%% The note: the program method B made, written in the request's language,
%% after the task in the turn it came from (a list of parts, OpenCode 2's);
%% kept, so the next turn asks no model; the controlled note where method
%% B makes none.
test_derive :-
    setenv('REASON_LIVE_KEY', 'test-live-key'),
    retractall(reason_live_stub(_, _, _)),
    retractall(ep_derive_fn(_, _, _, _, _, _)),
    retractall(ep_derive_done(_, _, _)),
    reason_live_forget,
    reason_live_stats_reset,
    td_stub('THE CONCEPT TO DEFINE:\nis_prime(n: int)',
            ['DEFINITION: is_prime(n) is n is greater than 1 and count_divisors(n) == 2.',
             'RANGE: n is from -10000 to 10000.',
             'FACT: is_prime(1) is false.', 'FACT: is_prime(2) is true.',
             'FACT: is_prime(9) is false.', 'FACT: is_prime(7919) is true.']),
    td_stub('THE CONCEPT TO DEFINE:\ncount_divisors, a concept',
            ['SIGNATURE: count_divisors(n: int) -> int',
             'DEFINITION: count_divisors(n) is the number of d from 1 to n such that n rem d is 0.',
             'RANGE: n is from -10000 to 10000.',
             'FACT: count_divisors(1) is 1.', 'FACT: count_divisors(12) is 6.',
             'FACT: count_divisors(0) is 0.']),
    Task = 'Write the module primes.py:\n\n- `is_prime(n: int) -> bool: true when n is a prime number.`\n\nand its tests.',
    Messages = [json([role-system, content-'You code.']),
                json([role-user, content-[json([type-text, text-Task])]])],
    ep_note(python, reasoning, false, Messages, Messages1, N1, D1),
    check('one function derived, no controlled note', N1-D1, 0-1),
    (   Messages1 = [_, json(P1)],
        memberchk(content-[json(T0), json(T1)], P1),
        memberchk(text-Task, T0),
        memberchk(text-Note, T1),
        sub_atom(Note, 0, _, _, '\n\n# The functions the reasoning derived'),
        sub_atom(Note, _, _, _, '## is_prime(n: int) -> bool: true when n is a prime number.\n\n- is_prime(n) is n is greater than 1 and count_divisors(n) == 2.\n- count_divisors(n) is'),
        sub_atom(Note, _, _, _, '```python\n'),
        sub_atom(Note, _, _, _, 'def is_prime(n: int) -> bool:'),
        sub_atom(Note, _, _, _, 'def count_divisors(n: int) -> int:'),
        sub_atom(Note, _, _, 0, '```')
    ->  Got = noted
    ;   Got = Messages1
    ),
    check('the note: the definitions and the program, as a part after the task', Got, noted),
    reason_live_stats(Stats1),
    memberchk(calls-Calls1, Stats1),
    check('two concepts, two questions', Calls1, 2),
    retractall(reason_live_stub(_, _, _)),
    ep_note(python, reasoning, false, Messages, Messages2, _, D2),
    reason_live_stats(Stats2),
    memberchk(calls-Calls2, Stats2),
    check('the next turn asks no model and sends what was kept',
          Calls2-D2-Messages2, 2-1-Messages1),
    findall(I-F, ep_derive_fn(Task, _, I, F, _, _), Kept),
    findall(DN, ep_derive_done(Task, _, DN), Done),
    check('the IR kept for the task: a row a function, and the task\'s',
          Kept-Done,
          [1-'is_prime(n: int) -> bool: true when n is a prime number.']-[1]),
    %% the same task in C: written from the IR kept, no model asked
    Messages3 = [json([role-user, content-Task])],
    ep_note(c, reasoning, false, Messages3, Messages4, _, D4),
    reason_live_stats(Stats4),
    memberchk(calls-Calls4, Stats4),
    (   Messages4 = [json(P4)],
        memberchk(content-C4, P4),
        atom(C4),
        sub_atom(C4, 0, _, _, Task),
        sub_atom(C4, _, _, _, '```c\n'),
        \+ sub_atom(C4, _, _, _, '```python')
    ->  Got4 = D4-c-Calls4
    ;   Got4 = Messages4
    ),
    check('C: the same task written in C from the IR kept, no model asked',
          Got4, 1-c-2),
    %% auto: a task that names C and Python, both programs, C first
    td_stub('THE CONCEPT TO DEFINE:\nis_prime(n: int)',
            ['DEFINITION: is_prime(n) is n is greater than 1 and count_divisors(n) == 2.',
             'RANGE: n is from -10000 to 10000.',
             'FACT: is_prime(1) is false.', 'FACT: is_prime(2) is true.',
             'FACT: is_prime(9) is false.', 'FACT: is_prime(7919) is true.']),
    td_stub('THE CONCEPT TO DEFINE:\ncount_divisors, a concept',
            ['SIGNATURE: count_divisors(n: int) -> int',
             'DEFINITION: count_divisors(n) is the number of d from 1 to n such that n rem d is 0.',
             'RANGE: n is from -10000 to 10000.',
             'FACT: count_divisors(1) is 1.', 'FACT: count_divisors(12) is 6.',
             'FACT: count_divisors(0) is 0.']),
    Task9 = 'Write primes.c and primes.py, each with:\n\n- `is_prime(n: int) -> bool: true when n is a prime number.`',
    ep_note(auto, reasoning, false, [json([role-user, content-Task9])], [json(P9)], _, D9),
    memberchk(content-C9, P9),
    (   sub_atom(C9, BC, _, _, '```c\n'),
        sub_atom(C9, BP, _, _, '```python\n'),
        BC < BP,
        \+ sub_atom(C9, _, _, _, '```prolog')
    ->  Got9 = D9-[c, python]
    ;   Got9 = C9
    ),
    check('auto: the program in each language the task names, in its order',
          Got9, 1-[c, python]),
    retractall(reason_live_stub(_, _, _)),
    %% 2.24.0: one task's functions share their concepts -- count_primes
    %% calls the is_prime the function before it made, and asks nothing
    %% of it (no stub answers a question about is_prime as a concept)
    retractall(ep_derive_fn(_, _, _, _, _, _)),
    retractall(ep_derive_done(_, _, _)),
    reason_live_stats_reset,
    td_stub('THE CONCEPT TO DEFINE:\nis_prime(n: int)',
            ['DEFINITION: is_prime(n) is n is greater than 1 and count_divisors(n) == 2.',
             'RANGE: n is from -10000 to 10000.',
             'FACT: is_prime(1) is false.', 'FACT: is_prime(2) is true.',
             'FACT: is_prime(9) is false.', 'FACT: is_prime(7919) is true.']),
    td_stub('THE CONCEPT TO DEFINE:\ncount_divisors, a concept',
            ['SIGNATURE: count_divisors(n: int) -> int',
             'DEFINITION: count_divisors(n) is the number of d from 1 to n such that n rem d is 0.',
             'RANGE: n is from -10000 to 10000.',
             'FACT: count_divisors(1) is 1.', 'FACT: count_divisors(12) is 6.',
             'FACT: count_divisors(0) is 0.']),
    td_stub('THE CONCEPT TO DEFINE:\ncount_primes(n: int)',
            ['DEFINITION: count_primes(n) is the number of v from 2 to n such that is_prime(v).',
             'RANGE: n is from -100 to 100.',
             'FACT: count_primes(1) is 0.', 'FACT: count_primes(2) is 1.',
             'FACT: count_primes(10) is 4.', 'FACT: count_primes(30) is 10.',
             'FACT: count_primes(100) is 25.']),
    Task10 = 'Write primes.py with:\n\n- `is_prime(n: int) -> bool: true when n is a prime number.`\n- `count_primes(n: int) -> int: the number of primes from 2 to n.`',
    ep_note(python, reasoning, false, [json([role-user, content-Task10])], [json(P10)], _, D10),
    memberchk(content-C10, P10),
    reason_live_stats(Stats10),
    memberchk(calls-Calls10, Stats10),
    findall(I-F, ep_derive_fn(Task10, _, I, F, _, _), Kept10),
    (   sub_atom(C10, BI10, _, _, '## is_prime(n: int)'),
        sub_atom(C10, BC10, _, _, '## count_primes(n: int)'),
        BI10 < BC10,
        sub_atom(C10, BC10, _, 0, Rest10),
        sub_atom(Rest10, _, _, _, '- count_primes(n) is the number of v from 2 to n such that is_prime(v).\n- is_prime(n) is n is greater than 1 and count_divisors(n) == 2.\n- count_divisors(n) is')
    ->  Got10 = D10-Calls10-Kept10
    ;   Got10 = C10
    ),
    check('one task\'s functions share their concepts: three questions, both made, count_primes on the same is_prime (2.24.0)',
          Got10, 2-3-[1-'is_prime(n: int) -> bool: true when n is a prime number.',
                      2-'count_primes(n: int) -> int: the number of primes from 2 to n.']),
    retractall(reason_live_stub(_, _, _)),
    test_derive_order,
    %% off, a title request, a turn not in the reasoning mode: no note
    setenv('CODING_ENDPOINT_DERIVE', off),
    retractall(ep_derive_fn(_, _, _, _, _, _)),
    retractall(ep_derive_done(_, _, _)),
    ep_note(python, reasoning, false, Messages, _, _, D5),
    unsetenv('CODING_ENDPOINT_DERIVE'),
    ep_note(python, reasoning, true, Messages, M6, _, D6),
    ep_note(python, plain, false, Messages, M7, _, D7),
    check('no derive when off, for a title, or out of the reasoning mode',
          D5-D6-D7-M6-M7, 0-0-0-Messages-Messages),
    %% a task that names no function: the controlled note, as before
    retractall(reason_live_stub(_, _, _)),
    ep_note(python, reasoning, false,
            [json([role-user, content-'Alice owns a car. Bob sleeps.'])], _, N8, D8),
    check('no function named: the controlled note', D8-N8, 0-2),
    retractall(reason_live_stub(_, _, _)),
    retractall(ep_derive_fn(_, _, _, _, _, _)),
    retractall(ep_derive_done(_, _, _)),
    reason_live_forget,
    reason_set_mode(static),
    unsetenv('REASON_LIVE_KEY').

%% 2.24.4: count_primes before is_prime -- count_primes's helper is_prime
%% is the model's for a helper; the task's is_prime, made after it, is put
%% in its place and the build checked with no model, so the note has one
%% is_prime.
test_derive_order :-
    retractall(ep_derive_fn(_, _, _, _, _, _)),
    retractall(ep_derive_done(_, _, _)),
    reason_live_stats_reset,
    td_stub('THE CONCEPT TO DEFINE:\ncount_primes(n: int)',
            ['DEFINITION: count_primes(n) is the number of v from 2 to n such that is_prime(v).',
             'RANGE: n is from -100 to 100.',
             'FACT: count_primes(1) is 0.', 'FACT: count_primes(2) is 1.',
             'FACT: count_primes(10) is 4.', 'FACT: count_primes(30) is 10.',
             'FACT: count_primes(100) is 25.']),
    td_stub('THE CONCEPT TO DEFINE:\nis_prime, a concept',
            ['SIGNATURE: is_prime(n: int) -> bool',
             'DEFINITION: is_prime(n) is n >= 2 and (the number of d from 2 to n - 1 such that n rem d == 0) == 0.',
             'RANGE: n is from -100 to 100.',
             'FACT: is_prime(1) is false.', 'FACT: is_prime(2) is true.',
             'FACT: is_prime(9) is false.', 'FACT: is_prime(97) is true.']),
    td_stub('THE CONCEPT TO DEFINE:\nis_prime(n: int)',
            ['DEFINITION: is_prime(n) is n is greater than 1 and count_divisors(n) == 2.',
             'RANGE: n is from -10000 to 10000.',
             'FACT: is_prime(1) is false.', 'FACT: is_prime(2) is true.',
             'FACT: is_prime(9) is false.', 'FACT: is_prime(7919) is true.']),
    td_stub('THE CONCEPT TO DEFINE:\ncount_divisors, a concept',
            ['SIGNATURE: count_divisors(n: int) -> int',
             'DEFINITION: count_divisors(n) is the number of d from 1 to n such that n rem d is 0.',
             'RANGE: n is from -10000 to 10000.',
             'FACT: count_divisors(1) is 1.', 'FACT: count_divisors(12) is 6.',
             'FACT: count_divisors(0) is 0.']),
    Task11 = 'Write primes.py with:\n\n- `count_primes(n: int) -> int: the number of primes from 2 to n.`\n- `is_prime(n: int) -> bool: true when n is a prime number.`',
    ep_note(python, reasoning, false, [json([role-user, content-Task11])], [json(P11)], _, D11),
    memberchk(content-C11, P11),
    reason_live_stats(Stats11),
    memberchk(calls-Calls11, Stats11),
    (   sub_atom(C11, BC11, _, _, '## count_primes(n: int)'),
        sub_atom(C11, BI11, _, _, '## is_prime(n: int)'),
        BC11 < BI11,
        L11 is BI11 - BC11,
        sub_atom(C11, BC11, L11, _, Sec11)
    ->  (   sub_atom(Sec11, _, _, _, '- count_primes(n) is the number of v from 2 to n such that is_prime(v).\n- is_prime(n) is n is greater than 1 and count_divisors(n) == 2.\n- count_divisors(n) is')
        ->  One11 = the_task_s
        ;   One11 = Sec11
        ),
        ( sub_atom(C11, _, _, _, 'count_for_is_prime') -> Lone11 = helper_left ; Lone11 = none_left ),
        Got11 = D11-Calls11-One11-Lone11
    ;   Got11 = C11
    ),
    check('a function a later function\'s name names: built again on the task\'s, four questions (2.24.4)',
          Got11, 2-4-the_task_s-none_left),
    retractall(reason_live_stub(_, _, _)).

%% auto (2.19.0): the languages a task names, their guides; Cocolog's
%% guide is not sent unless asked for; the IR's strings kept as atoms.
test_auto :-
    findall(T-Ls,
            ( member(T, ['Write primes.py and its pytest tests.',
                         'Write a C library, lib.h and lib.c, and Python tests in test_lib.py.',
                         'Write it in Cocolog: main.pl.',
                         'Sort the list.']),
              ep_auto_languages(T, Ls) ),
            Got),
    check('auto: the languages a task names, in its order; Python where none',
          Got,
          ['Write primes.py and its pytest tests.'-[python],
           'Write a C library, lib.h and lib.c, and Python tests in test_lib.py.'-[c, python],
           'Write it in Cocolog: main.pl.'-[cocolog],
           'Sort the list.'-[python]]),
    ep_alias('Auto', A),
    check('auto is a model', A, auto),
    ep_guide(c, GC0), ep_guide(python, GP0),
    ep_request_guide(auto, [json([role-user, content-'Write lib.c and test_lib.py.'])], G0),
    check('no guide for C, Python or auto by default (2.20.0)', GC0-GP0-G0,
          ''-''-''),
    setenv('CODING_ENDPOINT_C_GUIDE', on),
    setenv('CODING_ENDPOINT_PYTHON_GUIDE', yes),
    ep_guide(c, GC), ep_guide(python, GP),
    ep_request_guide(auto, [json([role-user, content-'Write lib.c and test_lib.py.'])], G2),
    ep_request_guide(auto, [json([role-user, content-'Write lib.c.'])], G2C),
    unsetenv('CODING_ENDPOINT_C_GUIDE'),
    unsetenv('CODING_ENDPOINT_PYTHON_GUIDE'),
    (   sub_atom(GC, _, _, _, 'clang') -> GCGot = sent ; GCGot = GC ),
    check('CODING_ENDPOINT_C_GUIDE=on sends C\'s guide', GCGot, sent),
    atomic_list_concat([GC, '\n\n', GP], Both),
    check('auto: the guides of the languages the task names, where their switches are on',
          G2, Both),
    check('auto: a task for C alone gets C\'s guide alone', G2C, GC),
    ep_guide(cocolog, G3),
    ep_request_guide(auto, [json([role-user, content-'Write main.pl in Cocolog.'])], G4),
    check('Cocolog\'s guide is not sent (2.19.0), by auto either', G3-G4, ''-''),
    setenv('CODING_ENDPOINT_COCOLOG_GUIDE', on),
    ep_guide(cocolog, G5),
    unsetenv('CODING_ENDPOINT_COCOLOG_GUIDE'),
    (   sub_atom(G5, _, _, _, 'cocolog') -> G5Got = sent ; G5Got = G5 ),
    check('CODING_ENDPOINT_COCOLOG_GUIDE=on sends it', G5Got, sent),
    Ms = [json([role-system, content-'S']), json([role-user, content-'x'])],
    ep_add_guide(Ms, '', Ms1),
    check('no guide, no change to the system turn', Ms1, Ms),
    setenv('CODING_ENDPOINT_AUTO_MODEL', 'auto-backend'),
    ep_backend_model(auto, BM),
    unsetenv('CODING_ENDPOINT_AUTO_MODEL'),
    check('CODING_ENDPOINT_AUTO_MODEL names auto\'s backend model', BM, 'auto-backend'),
    atom_string(abc, SA), atom_string(d, SD),
    IR = f(string(SA), [string(SD), 1, x]),
    ep_ir_kept(IR, K), ep_ir_unkept(K, IR1),
    (   K = f(string('$ir_str'(abc)), [string('$ir_str'(d)), 1, x]), IR1 == IR -> KGot = kept ; KGot = K-IR1 ),
    check('the IR\'s strings are kept as atoms and read back as strings', KGot, kept).

test_restate_backend :-
    forall(member(V, ['REASON_LIVE_KEY', 'REASON_LIVE_API', 'REASON_LIVE_URL',
                      'REASON_LIVE_MODEL']),
           unsetenv(V)),
    setenv('CODING_ENDPOINT_IR_KEY', 'test-ir-key'),
    setenv('CODING_ENDPOINT_IR_API', anthropic),
    setenv('CODING_ENDPOINT_IR_MODEL', 'test-ir-model'),
    nb_setval('$ep_restate_backend', none),
    ep_restate_backend,
    findall(V-X, ( member(V, ['REASON_LIVE_API', 'REASON_LIVE_URL', 'REASON_LIVE_MODEL',
                              'REASON_LIVE_KEY']),
                   getenv(V, X0), atom_string(X, X0) ), Got),
    check('the restatement asks the IR repair''s model where REASON_LIVE_KEY is unset', Got,
          ['REASON_LIVE_API'-anthropic,
           'REASON_LIVE_URL'-'https://api.anthropic.com/v1/messages',
           'REASON_LIVE_MODEL'-'test-ir-model',
           'REASON_LIVE_KEY'-'test-ir-key']),
    (   getenv('REASON_LIVE_EFFORT', _) -> EffortSet = set ; EffortSet = unset ),
    check('no IR effort named, none set for the restatement', EffortSet, unset),
    unsetenv('REASON_LIVE_KEY'),
    setenv('CODING_ENDPOINT_IR_EFFORT', low),
    nb_setval('$ep_restate_backend', none),
    ep_restate_backend,
    getenv('REASON_LIVE_EFFORT', Effort0), atom_string(Effort, Effort0),
    check('the IR effort is the restatement''s and method B''s (2.18.1)', Effort, low),
    unsetenv('REASON_LIVE_EFFORT'),
    unsetenv('CODING_ENDPOINT_IR_EFFORT'),
    setenv('REASON_LIVE_KEY', 'own-key'),
    setenv('REASON_LIVE_MODEL', 'own-model'),
    nb_setval('$ep_restate_backend', none),
    ep_restate_backend,
    getenv('REASON_LIVE_KEY', K), getenv('REASON_LIVE_MODEL', M),
    atom_string(KA, K), atom_string(MA, M),
    check('a REASON_LIVE_KEY of its own is kept, with its model', KA-MA, 'own-key'-'own-model'),
    forall(member(V, ['REASON_LIVE_KEY', 'REASON_LIVE_API', 'REASON_LIVE_URL',
                      'REASON_LIVE_MODEL', 'CODING_ENDPOINT_IR_KEY',
                      'CODING_ENDPOINT_IR_API', 'CODING_ENDPOINT_IR_MODEL']),
           unsetenv(V)),
    nb_setval('$ep_restate_backend', none).

test_check_cap :-
    ep_checks([first, second, third], Checks),
    check('a longer reading is capped at two', Checks, [first, second]).

test_zero_checks :-
    Empty = request(post, '/v1/chat/completions', [], http(1, 1), [], []),
    ep_reasoning_setting(Empty, 'c-r0', Setting),
    ep_mode(false, Setting, Mode),
    check('c-r0 without a header is plain', Mode-Setting, plain-off),
    ep_checks(0, 0, [first, second], Checks),
    check('a zero maximum keeps no checks', Checks, []).

test_backend_key :-
    setenv('CODING_ENDPOINT_KEY_ENV', 'test-backend-key'),
    ep_key(Key),
    check('the backend key is read from CODING_ENDPOINT_KEY_ENV',
          Key, 'test-backend-key'),
    unsetenv('CODING_ENDPOINT_KEY_ENV'),
    (   catch(ep_key(_), error(ep_no_key(_), _), true)
    ->  check('an absent backend key is refused', yes, yes)
    ;   check('an absent backend key is refused', no, yes)
    ).

test_continue :-
    forall(dangle_case(Name, Text, Want),
           (   ( ep_text_dangles(Text) -> Got = yes ; Got = no ),
               check(Name, Got, Want)
           )),
    continue_reply('I’m checking the parser now.', [], stop, Reply),
    ( ep_reply_dangles(Reply) -> R1 = yes ; R1 = no ),
    check('a text-only reply dangles', R1, yes),
    continue_reply('I’m checking the parser now.', [continue_call], stop, ReplyTool),
    ( ep_reply_dangles(ReplyTool) -> R2 = yes ; R2 = no ),
    check('a reply with a tool call does not dangle', R2, no),
    continue_reply('I’m checking the parser now.', [], length, ReplyLong),
    ( ep_reply_dangles(ReplyLong) -> R3 = yes ; R3 = no ),
    check('a truncated reply dangles', R3, yes),
    continue_reply('The exact line is not y', [], stop, ReplyMid),
    ( ep_reply_dangles(ReplyMid) -> R4 = yes ; R4 = no ),
    check('a reply cut in the middle of a word dangles', R4, yes),
    continue_reply('The exact line is not yet found.', [], stop, ReplyCut),
    ( ep_reply_dangles(ReplyCut) -> R5 = yes ; R5 = no ),
    check('a reply that ends on a word does not dangle', R5, no),
    continue_reply('The value is a', [], stop, ReplyA),
    ( ep_reply_dangles(ReplyA) -> R6 = yes ; R6 = no ),
    check('a final article does not dangle', R6, no),
    findall(X7, ( member(T7, ['Nothing is left to do\n\nno checks', 'The version is 2.97.0 and the suite is green', 'See `a.pl`: it holds the rule', 'It is done, x']),
                  continue_reply(T7, [], stop, R7), ( ep_reply_dangles(R7) -> X7 = yes ; X7 = no ) ), Xs7),
    check('a reply that ends on a whole word with no stop after it is not cut; one that ends on a single letter is (2.97.0)', Xs7, [no, no, no, yes]),
    (   ep_continue_nudge([finish_reason-length],
                          json([content-'The exact line is not y']), NudgeLong),
        sub_atom(NudgeLong, _, _, _, 'cut off')
    ->  N1 = yes
    ;   N1 = no
    ),
    check('a cut reply is told it was cut off', N1, yes),
    (   ep_continue_nudge([finish_reason-stop],
                          json([content-'I’m checking the parser now.']), NudgeStop),
        sub_atom(NudgeStop, _, _, _, 'announced the next action')
    ->  N2 = yes
    ;   N2 = no
    ),
    check('an announced action keeps its own nudge', N2, yes),
    Body = json([model-c, messages-[json([role-user, content-'Fix it.'])]]),
    (   ep_continue_messages(Body, Reply, Body1),
        ep_json_get(Body1, messages, Messages1),
        length(Messages1, Count),
        append(_, [Last], Messages1),
        ep_json_get(Last, role, LastRole)
    ->  check('a continuation keeps the reply and adds a nudge',
              Count-LastRole, 3-user)
    ;   check('a continuation keeps the reply and adds a nudge',
              none, 3-user)
    ),
    ep_usage_add(usage(10, 2, 1, 12, 8), usage(20, 3, 2, 23, 18),
                 usage(P, C0, R0, T0, H0)),
    check('a continued usage is summed', P-C0-R0-T0-H0, 30-5-3-35-26),
    continue_reply('I’m running the gate now.', [], stop, Preamble),
    continue_reply('The gate is green.', [], stop, Finished),
    ep_merge_continuation(Preamble, Finished, Merged),
    ep_reply_text(Merged, MergedText),
    check('the preamble and the continuation are one message', MergedText,
          'I’m running the gate now.\n\nThe gate is green.'),
    continue_reply('I’m running the gate now.', [continue_call], stop,
                   ToolReply),
    ep_merge_continuation(Preamble, ToolReply, MergedTool),
    ep_reply_text(MergedTool, MergedToolText),
    check('a tool call keeps the preamble as its text', MergedToolText,
          'I’m running the gate now.'),
    unsetenv('CODING_ENDPOINT_CONTINUE'),
    ( ep_continue_on -> On = yes ; On = no ),
    check('the continuation guard is on by default', On, yes),
    setenv('CODING_ENDPOINT_CONTINUE', 'off'),
    ( ep_continue_on -> Off = yes ; Off = no ),
    check('CODING_ENDPOINT_CONTINUE=off disables it', Off, no),
    unsetenv('CODING_ENDPOINT_CONTINUE'),
    ep_continue_limit(Default),
    check('the continuation limit is two', Default, 2),
    setenv('CODING_ENDPOINT_CONTINUE_LIMIT', '5'),
    ep_continue_limit(Set),
    check('CODING_ENDPOINT_CONTINUE_LIMIT is read', Set, 5),
    unsetenv('CODING_ENDPOINT_CONTINUE_LIMIT').

%% The texts ep_text_dangles/1 is held to, each with the check's name and
%% whether it dangles. A table, so test_continue's clause fits a store page.
dangle_case('a narrowing preamble dangles', 'Direct `p->a_` works. The failure is specific to `&p->a_` passed as a parameter, so I’m narrowing that case.', yes).
dangle_case('a running-gate preamble dangles', 'Docs updated and C/C++ builds verified. Running the full ccllib gate to confirm GREEN with the atomic C++23 skip.', yes).
dangle_case('a committing preamble dangles', 'The gate is GREEN: 28 programs in all three runs, 175 refusals, 19 standalone. I’m committing and pushing 1d.', yes).
dangle_case('a final answer does not dangle', 'Done. All tests pass and the fix is committed.', no).
dangle_case('a relative clause does not start a sentence', 'The command I’m running takes ten seconds.', no).
dangle_case('a gerund with a finite verb is a statement', 'Testing shows the fix works.', no).
dangle_case('an offer does not dangle', 'The flow gate is green. I’ll leave the remaining choice to you.', no).
dangle_case('a let-me preamble dangles', 'Let me check the compiler source.', yes).
dangle_case('a need to know does not dangle', 'I need to know whether the test passes.', no).
dangle_case('a comparing sentence dangles', 'The C++23 AST itself is right; the failure is in the C++ desugaring of &p->a_. Comparing the two language paths now.', yes).
dangle_case('an early preamble before a final answer does not dangle', 'I’m checking the parser. The fix is ready.', no).
dangle_case('a gerund in an earlier sentence does not dangle', 'Checking the AST, I found the bug. The fix is in the desugaring.', no).
dangle_case('a comparing statement does not dangle', 'Comparing the paths shows the difference.', no).
dangle_case('a bare comparing phrase dangles', 'Comparing the two paths.', yes).
dangle_case('a semicolon starts the last clause', 'The AST is right; comparing the paths now.', yes).
dangle_case('a let-me revert dangles', 'The harness appends exit N itself. Let me revert that print from the programs.', yes).
dangle_case('an arbitrary action after I will dangles', 'I’ll revert the print.', yes).
dangle_case('a let-me know offer does not dangle', 'Let me know if you need anything else.', no).
dangle_case('an explanation after I will does not dangle', 'I’ll explain the change.', no).
dangle_case('a closing let-me does not dangle', 'Let me finish.', no).
dangle_case('a leading now before a gerund dangles', 'Now reverting the print from the programs.', yes).
dangle_case('an adverb before an explanation does not dangle', 'I’ll just explain the change.', no).
dangle_case('an adverb before an action dangles', 'Let me quickly revert the print.', yes).
dangle_case('an adverb before a gerund action dangles', 'I’m just checking the logs.', yes).
dangle_case('an adverb before an explanation does not dangle', 'I’m just explaining the change.', no).
dangle_case('an about-to preamble dangles', 'I’m about to revert the print.', yes).
dangle_case('an after-that preamble dangles', 'After that, I’ll revert the print.', yes).
dangle_case('a wait-for-it-to-finish preamble dangles', 'It\'s running now (the nice message is harmless). Let me wait for it to finish.', yes).
dangle_case('a wait-for-your-input offer does not dangle', 'I’ll wait for your input.', no).
dangle_case('finishing the code dangles', 'Let me finish the code.', yes).
dangle_case('stopping the server dangles', 'I’ll stop the server.', yes).
dangle_case('stopping here does not dangle', 'I’ll stop here.', no).
dangle_case('leaving the file unchanged dangles', 'I’ll leave the file unchanged.', yes).
dangle_case('waiting for the rest dangles', 'Progressing well (151 lines). Waiting for the rest.', yes).
dangle_case('waiting for your input does not dangle', 'Waiting for your input.', no).
dangle_case('finishing the code dangles', 'Finishing the code.', yes).
dangle_case('finishing alone does not dangle', 'Finishing.', no).
dangle_case('stopping the server dangles', 'Stopping the server.', yes).
dangle_case('stopping here does not dangle', 'Stopping here.', no).
dangle_case('leaving the file unchanged as a gerund dangles', 'Leaving the file unchanged.', yes).
dangle_case('leaving the rest as a gerund does not dangle', 'Leaving the rest to you.', no).
dangle_case('I am waiting for the rest dangles', 'I’m just waiting for the rest.', yes).
dangle_case('waiting alone dangles', 'Waiting.', yes).
dangle_case('a colon keeps the let-me head', 'Let me simplify: drop the unnecessary exit helper and test whether the mutex type macro works without a template argument.', yes).
dangle_case('a semicolon keeps a later subject announcement', 'The AST is right; I’ll revert the print.', yes).
dangle_case('a now-the heading with a gerund dangles', 'Now the report page drawing: a page tall enough for every column, so no line is cut off.', yes).
dangle_case('a let-me confirm an object dangles', 'I’ve traced the exact failing step. Let me confirm the rendering failure at the end of the chain — whether anything after the drawing can succeed at all.', yes).
dangle_case('a let-me confirm that does not dangle', 'Let me confirm that the fix is complete.', no).
dangle_case('a wh-clause heading dangles', 'The only remaining local blocker is that my machine lacks rsvg-convert; the server installs it. I’ll put a small stand-in on the PATH to exercise the full picture path, then look for leftovers. First, what a systemd unit sees of PATH.', yes).
dangle_case('a first-what fragment dangles', 'First, what a systemd unit sees of PATH.', yes).
dangle_case('a wh-clause subject with a finite verb does not dangle', 'First, what matters is the result.', no).
dangle_case('an announcement before its explanation dangles', 'While that runs, let me look at GitHub Actions — the server-side commit did (or didn’t) get pushed, and local main may be behind. That affects any fix I deploy.', yes).
dangle_case('a sequence noun-phrase heading dangles', 'The flow tools need a file run in a child of their own, so I’ll point flow/debug at the run shape: if its replay loses the getenv output, that confirms the loss is in the path run takes. First, the tool’s options.', yes).
dangle_case('a first-the fragment alone dangles', 'First, the tool’s options.', yes).
dangle_case('a sequence clause with a finite verb does not dangle', 'First, the results are good.', no).
dangle_case('an explanation before its reason does not dangle', 'Let me explain the situation. The server is behind.', no).
dangle_case('an action announcement before its reason dangles', 'I’ll check the logs. The server may be behind.', yes).
dangle_case('a confirming-against gerund dangles', 'I found something worth checking before more engine work: format(atom(A), "~w", [x]) prints nothing in the scratch build, built with these same flags. That is much simpler than getenv/2. Confirming on the published binary.', yes).
dangle_case('a bare confirming-against gerund dangles', 'Confirming on the published binary.', yes).
dangle_case('a confirming-that explanation does not dangle', 'Confirming that the tests pass.', no).
dangle_case('a checking sentence before a relative clause dangles', 'I want to rule out one thing before going deeper: whether this checkout’s engine differs from the one the green review traced. Comparing the published binary with the scratch build is already done; now checking whether ensure_loaded/consult in the same process reproduces it, which would confirm it is not run-specific.', yes).
dangle_case('a finite verb in a relative clause does not make a statement', 'Now checking whether the process reproduces it, which would confirm it is not run-specific.', yes).
dangle_case('a gerund front before a main clause does not dangle', 'Comparing the paths, I found the bug.', no).
dangle_case('a gerund subject with its own verb does not dangle', 'Comparing the paths shows the difference, which would confirm it.', no).
dangle_case('a colon heading dangles', 'The catch didn’t fire, which (per the 3.62.5 changelog line "an if-then’s else is reached") suggests old 3.18 swallows it. One more probe to confirm the message text:', yes).
dangle_case('a bare colon fragment dangles', 'One more probe to confirm the message text:', yes).
dangle_case('a colon after a finite verb does not dangle', 'The answer is:', no).
dangle_case('a main clause after a comma announces and dangles', 'Server cocolog is now 3.62.5 (0b55373, the local version). The modules are separate builds and may not exist yet for the new version; let me rebuild them. Since make modules is a tracked build target, I’ll use it.', yes).
dangle_case('a since-clause and its announcement dangle', 'Since the build is a tracked target, I’ll use it.', yes).
dangle_case('a comma after a statement and an adjective does not dangle', 'The build is green, I’m confident.', no).
dangle_case('a comma before an explanation does not dangle', 'The build is green, I’ll explain the change.', no).
dangle_case('a hyphenated gerund dangles', 'The trace now shows the first catch/3 never gets an exit marker: the call goes straight from ASK to OPFAIL, with the failing last goal backed into a frame of kind 2 (CATCH). That means the goal is being compiled as if it were the body’s last, and the catch frame is left where $catch_exit should have retired it. I’m re-reading that dispatch path and the code that decides “last goal.”', yes).
dangle_case('a bare re-reading phrase dangles', 'I’m re-reading that dispatch path.', yes).
dangle_case('a hyphenated gerund with its own verb does not dangle', 'Re-reading the trace, the bug is clear.', no).
dangle_case('a gerund before a reason clause dangles', 'Reading the web unit and the /tick route, since a queued strategy job must inherit the Telegram token.', yes).
dangle_case('a gerund before a because clause dangles', 'Reading the trace, because the bug is clear.', yes).
dangle_case('a gerund front with a main clause does not dangle', 'Reading the trace, the bug is clear.', no).
dangle_case('a gerund front before a past clause does not dangle', 'Reading the trace, we found the bug.', no).

test_ir :-
    endpoint_ir('The houses were not big.', IRs),
    (   IRs = [copula(past, neg, np(house, pl, def, []), adj([big]))]
    ->  Read = read
    ;   Read = refused
    ),
    check('the English template reads a controlled-English request into the typology''s IR',
          Read, read),
    ep_ir_note('The houses were not big.', Note),
    (   sub_atom(Note, _, _, _, 'translator''s IR'),
        sub_atom(Note, _, _, _, 'np(house,pl,def,[])')
    ->  NoteOk = yes
    ;   NoteOk = no
    ),
    check('the IR is sent with the note', NoteOk, yes),
    ep_ir_note('It prints the maximum sum of a contiguous subarray.', Plain),
    check('a sentence the template cannot read adds no IR note',
          Plain, ''),
    endpoint_ir('The dog eats the bread.', EnglishIRs),
    (   EnglishIRs = [clause(eat, present, pos, np(dog, sg, def, []), np(bread, sg, def, []))]
    ->  EnglishRead = read
    ;   EnglishRead = refused
    ),
    check('a plain sentence is read into the IR, its meanings English base words',
          EnglishRead, read),
    ep_ir_note('The xyzzy eats the bread.', UnknownNote),
    check('a sentence with an unknown word adds no IR note',
          UnknownNote, ''),
    Msgs = [json([role-user, content-'Alice owns a car.'])],
    ep_controlled(c, reasoning, false, Msgs, Reasoned, _),
    ep_add_guide(Reasoned, 'GUIDE', Sent),
    format(atom(SentText), '~q', [Sent]),
    (   sub_atom(SentText, _, _, _, 'translator')
    ->  ReasonedIR = yes
    ;   ReasonedIR = no
    ),
    check('the request carries no IR note', ReasonedIR, no),
    !.

%% ---- the model helps the template read (ir_repair.pl) ------------------
%%
%% The model is a stub, ep_ir_model_stub(Key, Round, Reply): a round's prompt
%% that contains Key is answered Reply, and no backend is called while a stub
%% exists.

test_ir_repair :-
    unsetenv('CODING_ENDPOINT_KEY_ENV'),
    unsetenv('CODING_ENDPOINT_IR_KEY'),
    setenv('CODING_ENDPOINT_IR_REPAIR', 'off'),
    ( ep_ir_repair_ready -> Off = ready ; Off = not_ready ),
    check('CODING_ENDPOINT_IR_REPAIR=off asks no model', Off, not_ready),
    setenv('CODING_ENDPOINT_IR_REPAIR', 'on'),
    ( ep_ir_repair_ready -> NoKey = ready ; NoKey = not_ready ),
    check('with no key and no stub the model is not asked', NoKey, not_ready),
    %% these checks send only what the template could not read; the check
    %% of every reading is test_ir_check's
    setenv('CODING_ENDPOINT_IR_CHECK', failed),
    %% a word the template does not know, classified and made a row
    assertz(ep_ir_model_stub('contiguous subarray', 1,
        '```json\n{"words": [{"word": "subarray", "class": "noun", "base": "subarray"}], "rewrites": []}\n```')),
    ep_ir_readings('It prints the maximum sum of a contiguous subarray.', R1),
    ir_shape(R1, S1),
    check('a word the model classified is a row, and the sentence reads as it stands',
          S1, ['It prints the maximum sum of a contiguous subarray.'-words-1]),
    ( ep_ir_row(noun, subarray) -> L1 = kept ; L1 = missing ),
    check('the word is kept as a row of the English template', L1, kept),
    ep_ir_stats(ir(_, _, _, _, _, Rows1, Calls1, _, _, _, _)),
    check('one call gave one row', Rows1-Calls1, 1-1),
    %% a shape the template does not read, rewritten
    assertz(ep_ir_model_stub('Print each word in lowercase.', 1,
        '{"words": [], "rewrites": [{"id": 1, "sentences": ["Make each word lowercase."]}]}')),
    ep_ir_readings('Print each word in lowercase.', R2),
    ir_shape(R2, S2),
    check('a rewrite the template reads is the sentence''s reading',
          S2, ['Print each word in lowercase.'-rewrite(['Make each word lowercase.'])-1]),
    ( ep_ir_rewrite('Print each word in lowercase.', ['Make each word lowercase.']) -> W2 = kept ; W2 = missing ),
    check('the rewrite that read is kept', W2, kept),
    ep_ir_readings('Print each word in lowercase.', _),
    ep_ir_stats(ir(_, _, _, Rewrite2, _, _, Calls2, _, _, _, _)),
    check('a kept rewrite reads again with no call', Rewrite2-Calls2, 1-0),
    %% a rewrite that does not read goes back with what was tried
    assertz(ep_ir_model_stub('It returns 0 for empty input.', 1,
        '{"words": [], "rewrites": [{"id": 1, "sentences": ["It returns 0 for an empty input."]}]}')),
    assertz(ep_ir_model_stub('Tried before: "It returns 0 for an empty input."', 2,
        '{"words": [], "rewrites": [{"id": 1, "sentences": ["The program reads the input.", "It prints zero."]}]}')),
    ep_ir_readings('It returns 0 for empty input.', R3),
    ir_shape(R3, S3),
    check('a second round sends the rewrite that did not read, and reads the next one',
          S3, ['It returns 0 for empty input.'-rewrite(['The program reads the input.', 'It prints zero.'])-2]),
    ep_ir_stats(ir(_, _, _, _, _, _, Calls3, _, _, _, _)),
    check('two rounds are two calls', Calls3, 2),
    %% nothing reads: kept as unread, and not sent again
    forall(between(1, 4, FK),
           assertz(ep_ir_model_stub('The flux capacitor', FK,
               '{"words": [], "rewrites": [{"id": 1, "sentences": ["The flux capacitor glorbs the zinth."]}]}'))),
    ep_ir_readings('The flux capacitor xqzzv the zinth.', R4),
    check('a sentence no rewrite reads is unread',
          R4, [reading('The flux capacitor xqzzv the zinth.', unread, [])]),
    ep_ir_stats(ir(_, _, _, _, _, _, Calls4, _, _, _, _)),
    check('the model is asked once a round, three rounds at most', Calls4, 3),
    ep_ir_readings('The flux capacitor xqzzv the zinth.', _),
    ep_ir_stats(ir(_, _, _, _, Unread5, _, Calls5, _, _, _, _)),
    check('an unread sentence is not sent again under this version', Unread5-Calls5, 1-0),
    %% what a reply may give: unknown words only, a noun or an adjective, letters only
    assertz(ep_ir_model_stub('The blurgh frobnicates', 1,
        '{"words": [{"word": "house", "class": "noun"}, {"word": "blurgh2", "class": "noun"}, {"word": "frobnicates", "class": "symbol"}, {"word": "blurgh", "class": "noun", "base": "blurgh"}], "rewrites": []}')),
    ep_ir_readings('The blurgh frobnicates the house.', _),
    findall(C-W, ( ep_ir_row(C, W), memberchk(W, [blurgh, blurgh2, frobnicates, house]) ), GL),
    check('a reply gives a row only for an unknown word of a known class, in letters', GL,
          [noun-blurgh]),
    %% a row that would change a confirmed reading is taken back: with a
    %% row for `zorp', `Zorp sees the dog.' reads as it stands, and no
    %% longer as its confirmed rewrite
    Zorp7 = 'Zorp sees the dog.',
    assertz(ep_ir_rewrite(Zorp7, ['The dog eats the bread.'])),
    ep_ir_try('The dog eats the bread.', ZorpIRs7), ep_ir_reading_text(ZorpIRs7, ZorpText7),
    assertz(ep_ir_verdict(Zorp7, ZorpText7, right)),
    assertz(ep_ir_model_stub('If the zorp is glimp', 1,
        '{"words": [{"word": "zorp", "class": "noun"}, {"word": "glimp", "class": "adjective"}], "rewrites": []}')),
    ep_ir_readings('If the zorp is glimp, it prints zero.', _),
    findall(C-W, ( ep_ir_row(C, W), memberchk(W, [zorp, glimp]) ), GL7),
    ep_ir_refused(Refused7),
    check('a row that would change a confirmed reading is taken back, and the other kept',
          GL7-Refused7, [adjective-glimp]-['noun zorp']),
    (   \+ ep_ir_try(Zorp7, _),
        \+ catch(typology_meaning(english, noun, zorp), _, fail)
    ->  ZorpKept = yes
    ;   ZorpKept = no
    ),
    check('the confirmed reading stands, and no row taken back is left', ZorpKept, yes),
    retract(ep_ir_verdict(Zorp7, ZorpText7, right)),
    retract(ep_ir_rewrite(Zorp7, _)),
    %% a reply that is no JSON gives nothing and breaks nothing
    assertz(ep_ir_model_stub('Quux the blarf', 1, 'I cannot help with that.')),
    ep_ir_readings('Quux the blarf.', R6),
    check('a reply that is not JSON leaves the sentence unread', R6, [reading('Quux the blarf.', unread, [])]),
    ep_ir_reply('Here: {"ok": [1, "x"], "words": [], "rewrites": [{"id": 2, "sentences": ["A b."]}]} done', [], OK, RW),
    check('the JSON object is found inside the reply text', OK-RW, [1]-[2-['A b.']]),
    ep_ir_reply('The line holds only the characters ()[]{}. {"ok": [3], "rewrites": []}', _, OK2, _),
    check('a brace before the JSON object does not hide it', OK2, [3]),
    ep_ir_reply('{"ok": [1], "rewrites": []}\n\nWait, that is wrong. Here is the corrected answer:\n\n{"ok": [], "rewrites": [{"id": 1, "sentences": ["It reads one line."]}]}', _, OK3, RW3),
    check('the last object is the answer, the one the model corrected passed by',
          OK3-RW3, []-[1-['It reads one line.']]),
    ep_ir_display('n (1 <= n), - 2\nlines', Shown),
    check('the model is shown a blank for a line break',
          Shown, 'n (1 <= n), - 2 lines'),
    %% the note: what was read, and the rewrite beside its reading
    ep_ir_note('Print each word in lowercase. It prints the maximum sum of a contiguous subarray.', Note),
    (   sub_atom(Note, _, _, _, 'rewritten for the translator as "Make each word lowercase."'),
        sub_atom(Note, _, _, _, 'np(subarray,sg,indef,[contiguous])')
    ->  NoteOk = yes
    ;   NoteOk = no
    ),
    check('the note carries the rewrite and both readings', NoteOk, yes),
    retractall(ep_ir_model_stub(_, _, _)),
    unsetenv('CODING_ENDPOINT_IR_CHECK'),
    setenv('CODING_ENDPOINT_IR_REPAIR', 'off'),
    !.

%% The model checks every reading (CODING_ENDPOINT_IR_CHECK=all, the
%% default): a sentence the template read is sent with its reading said
%% back in English, and a wrong reading is rewritten and never used.
test_ir_check :-
    setenv('CODING_ENDPOINT_IR_REPAIR', 'on'),
    unsetenv('CODING_ENDPOINT_IR_CHECK'),
    %% a reading the model judges wrong, rewritten, the rewrite checked
    assertz(ep_ir_model_stub('Read as: "Make each word lowercase."', 1,
        '{"ok": [], "rewrites": [{"id": 1, "sentences": ["It converts each word to lower case."]}]}')),
    assertz(ep_ir_model_stub('Rewritten as: "It converts each word to lower case."', 2,
        '{"ok": [1]}')),
    ep_ir_readings('Make each word lowercase.', C1),
    ir_shape(C1, CS1),
    check('a reading the model judged wrong is replaced by the rewrite',
          CS1, ['Make each word lowercase.'-rewrite(['It converts each word to lower case.'])-1]),
    ep_ir_stats(ir(_, _, _, _, _, _, CCalls1, _, _, Checked1, Wrong1)),
    check('the reading and the rewrite''s reading are checked in two calls',
          CCalls1-Checked1-Wrong1, 2-1-1),
    findall(V, ep_ir_verdict('Make each word lowercase.', _, V), Vs1),
    check('both verdicts are kept', Vs1, [wrong, right]),
    ep_ir_readings('Make each word lowercase.', C2),
    ir_shape(C2, CS2),
    ep_ir_stats(ir(_, _, _, _, _, _, CCalls2, _, _, _, _)),
    check('a judged reading is read again with no call', CS2-CCalls2, CS1-0),
    %% a reading the model confirms
    assertz(ep_ir_model_stub('Read as: "The program reads the input."', 1, '{"ok": [1]}')),
    ep_ir_readings('The program reads the input.', C3),
    ir_shape(C3, CS3),
    ep_ir_stats(ir(_, _, _, _, _, _, CCalls3, _, _, Checked3, _)),
    check('a right reading is confirmed in one call',
          CS3-CCalls3-Checked3, ['The program reads the input.'-read-1]-1-1),
    ep_ir_readings('The program reads the input.', _),
    ep_ir_stats(ir(_, _, _, _, _, _, CCalls4, _, _, _, _)),
    check('a confirmed reading is not sent again', CCalls4, 0),
    setenv('CODING_ENDPOINT_IR_CHECK', always),
    ep_ir_readings('The program reads the input.', _),
    ep_ir_stats(ir(_, _, _, _, _, _, CCalls5, _, _, Checked5, _)),
    check('CODING_ENDPOINT_IR_CHECK=always sends it with every request', CCalls5-Checked5, 1-1),
    unsetenv('CODING_ENDPOINT_IR_CHECK'),
    %% a wrong reading no rewrite reads: unread, and never in the note
    assertz(ep_ir_model_stub('Read as: "Division truncates toward zero."', 1,
        '{"ok": [], "rewrites": [{"id": 1, "sentences": ["The flarbs zorp the word."]}]}')),
    assertz(ep_ir_model_stub('Tried before: "The flarbs zorp the word."', 2,
        '{"rewrites": [{"id": 1, "sentences": ["It prints the maximum sum."]}]}')),
    %% the template reads that one, and the model judges its reading wrong
    assertz(ep_ir_model_stub('Rewritten as: "It prints the maximum sum."', 3,
        '{"ok": [], "rewrites": [{"id": 1, "sentences": ["The flarbs zorp each word."]}]}')),
    ep_ir_readings('Division truncates toward zero.', C6),
    ep_ir_stats(ir(_, _, _, _, Unread6, _, CCalls6, _, _, _, Wrong6)),
    check('a wrong reading whose rewrites read wrongly or not at all is unread',
          C6-Unread6-CCalls6-Wrong6, [reading('Division truncates toward zero.', unread, [])]-1-3-2),
    ( ep_ir_rewrite('Division truncates toward zero.', _) -> RW6 = kept ; RW6 = dropped ),
    check('a rewrite whose reading was judged wrong is dropped', RW6, dropped),
    ep_ir_note('Division truncates toward zero.', CNote6),
    ep_ir_stats(ir(_, _, _, _, _, _, CCalls7, _, _, _, _)),
    check('the note never carries a wrong reading, and asks no model again', CNote6-CCalls7, ''-0),
    %% a reading the model was shown and said nothing of is used, and kept
    %% as unjudged, so it is not sent again
    assertz(ep_ir_model_stub('Read as: "It prints the maximum sum."', 1, '{"ok": []}')),
    ep_ir_readings('It prints the maximum sum.', C8),
    ir_shape(C8, CS8),
    ep_ir_stats(ir(_, _, _, _, _, _, CCalls8, _, _, Checked8, _)),
    check('a reading the model said nothing of is used as it stands',
          CS8-CCalls8-Checked8, ['It prints the maximum sum.'-read-1]-1-0),
    ep_ir_readings('It prints the maximum sum.', _),
    ep_ir_stats(ir(_, _, _, _, _, _, CCalls9, _, _, _, _)),
    ( ep_ir_verdict('It prints the maximum sum.', _, unjudged) -> UJ9 = kept ; UJ9 = missing ),
    check('and is kept as unjudged, and not sent again', UJ9-CCalls9, kept-0),
    %% a row makes a reading, which the next round checks
    assertz(ep_ir_model_stub('Unknown words: zibbet', 1,
        '{"words": [{"word": "zibbet", "class": "noun", "base": "zibbet"}]}')),
    assertz(ep_ir_model_stub('Read as: "It prints a contiguous zibbet''s sum."', 2, '{"ok": [1]}')),
    ep_ir_readings('It prints the sum of a contiguous zibbet.', C10),
    ir_shape(C10, CS10),
    ep_ir_stats(ir(_, _, _, _, _, Rows10, CCalls10, _, _, Checked10, _)),
    check('a reading a row made is checked in the next round',
          CS10-Rows10-CCalls10-Checked10,
          ['It prints the sum of a contiguous zibbet.'-words-1]-1-2-1),
    %% a sentence whose rounds keep ending on a reading the model never saw
    %% is given up after CODING_ENDPOINT_IR_TRIES requests
    setenv('CODING_ENDPOINT_IR_ROUNDS', '1'),
    assertz(ep_ir_model_stub('Read as: "Write a complete C program."', 1,
        '{"ok": [], "rewrites": [{"id": 1, "sentences": ["Write a program in C."]}]}')),
    assertz(ep_ir_model_stub('Rewritten as: "Write a program in C."', 1,
        '{"ok": [], "rewrites": [{"id": 1, "sentences": ["The program writes the output."]}]}')),
    ep_ir_readings('Write a complete C program.', T11),
    ir_shape(T11, TS11),
    ep_ir_stats(ir(_, _, _, _, _, _, TCalls11, _, _, _, _)),
    check('a rewrite made in the last round is used, once tried',
          TS11-TCalls11, ['Write a complete C program.'-rewrite(['Write a program in C.'])-1]-1),
    ep_ir_readings('Write a complete C program.', T12),
    ep_ir_stats(ir(_, _, _, _, _, _, TCalls12, _, _, _, _)),
    ( ep_ir_rewrite('Write a complete C program.', _) -> TRw12 = kept ; TRw12 = dropped ),
    check('at the second such request the sentence is unread, and its rewrite dropped',
          T12-TCalls12-TRw12, [reading('Write a complete C program.', unread, [])]-1-dropped),
    ep_ir_readings('Write a complete C program.', _),
    ep_ir_stats(ir(_, _, _, _, _, _, TCalls13, _, _, _, _)),
    check('and it is not sent again', TCalls13, 0),
    unsetenv('CODING_ENDPOINT_IR_ROUNDS'),
    %% CODING_ENDPOINT_IR_LOG keeps each round's prompt and reply
    os_pid(LogPid),
    format(atom(LogFile), '/tmp/ep_ir_log_~w.txt', [LogPid]),
    setenv('CODING_ENDPOINT_IR_LOG', LogFile),
    assertz(ep_ir_model_stub('Read as: "The program writes the output."', 1, '{"ok": [1]}')),
    ep_ir_readings('The program writes the output.', _),
    unsetenv('CODING_ENDPOINT_IR_LOG'),
    (   catch(read_file_to_codes(LogFile, LogCodes), _, fail),
        atom_codes(LogText, LogCodes),
        sub_atom(LogText, _, _, _, 'Read as: "The program writes the output."'),
        sub_atom(LogText, _, _, _, '-- reply')
    ->  Logged = yes
    ;   Logged = no
    ),
    catch(delete_file(LogFile), _, true),
    check('CODING_ENDPOINT_IR_LOG keeps the round''s prompt and reply', Logged, yes),
    retractall(ep_ir_model_stub(_, _, _)),
    setenv('CODING_ENDPOINT_IR_REPAIR', 'off'),
    !.

ir_shape(Readings, Shape) :-
    findall(S-How-N, ( member(reading(S, How, IRs), Readings), length(IRs, N) ), Shape).

%% Under --embed what one process learned is read by the next: a child
%% learns with a stub, and a second child, whose stub would answer any
%% round, reads both sentences with no call: the row, the rewrite and the
%% verdicts came from the store.
test_ir_store :-
    current_prolog_flag(executable, Exe),
    os_pid(Pid),
    format(atom(Dir), '/tmp/ep_ir_store_~w', [Pid]),
    format(atom(Learn), '/tmp/ep_ir_learn_~w.pl', [Pid]),
    format(atom(Read), '/tmp/ep_ir_read_~w.pl', [Pid]),
    atom_codes(LearnText,
":- use_module('coding/endpoint/httpd_core.pl').
    main :- setenv('CODING_ENDPOINT_IR_REPAIR', on),
    assertz(ep_ir_model_stub('Print each word in lowercase.', 1, '{\"words\": [{\"word\": \"subarray\", \"class\": \"noun\"}], \"rewrites\": [{\"id\": 1, \"sentences\": [\"Make each word lowercase.\"]}]}')),
    assertz(ep_ir_model_stub('Rewritten as: \"Make each word lowercase.\"', 2, '{\"ok\": [1, 2]}')),
    ep_ir_readings('Print each word in lowercase. It prints the maximum sum of a contiguous subarray.', _),
    retractall(ep_ir_model_stub(_, _, _)),
    ep_ir_stats(S), write(S), nl.
"),
    atom_codes(ReadText,
":- use_module('coding/endpoint/httpd_core.pl').
    main :- setenv('CODING_ENDPOINT_IR_REPAIR', on),
    assertz(ep_ir_model_stub('', 1, '{\"ok\": [1, 2]}')),
    ep_ir_readings('Print each word in lowercase. It prints the maximum sum of a contiguous subarray.', _),
    ep_ir_stats(S), write(S), nl.
"),
    atom_codes(LearnText, LC), atom_codes(ReadText, RC),
    write_file_from_codes(Learn, LC), write_file_from_codes(Read, RC),
    format(atom(C1), '~w --embed ~w -s ~w 2>&1 | tail -1', [Exe, Dir, Learn]),
    format(atom(C2), '~w --embed ~w -s ~w 2>&1 | tail -1', [Exe, Dir, Read]),
    format(atom(C3), 'cd /tmp && ~w --embed ~w query "aggregate_all(count, ep_ir_row(_, _), N), aggregate_all(count, ep_ir_verdict(_, _, right), V), write(N-V), nl" 2>&1 | head -1', [Exe, Dir]),
    proc_run(C1, 300000, O1, _), proc_run(C2, 300000, O2, _), proc_run(C3, 120000, O3, _),
    atom_codes(A1, O1), atom_codes(A2, O2), atom_codes(A3, O3),
    check('under --embed a child learns a row and a rewrite, and has both readings checked, in two calls',
          A1, 'ir(2,0,1,1,0,1,2,0,0,2,0)\n'),
    check('the next child reads both sentences from the store, checked, with no call',
          A2, 'ir(2,1,0,1,0,0,0,0,0,0,0)\n'),
    check('the store holds the row given and the two verdicts, not the template''s own rows',
          A3, '1-2\n'),
    format(atom(Clean), 'rm -rf ~w ~w ~w', [Dir, Learn, Read]),
    proc_run(Clean, 60000, _, _),
    !.

%% 1.182.0: the model's reply to a request asked before is read from the
%% file library(reasoning/reason) keeps it in, with no call and no tokens.
%% The URL here answers nothing, so only the file can answer.
test_ir_kept :-
    os_pid(Pid),
    format(atom(Dir), '/tmp/ep_ir_kept_~w', [Pid]),
    setenv('REASON_API_CACHE', Dir),
    Url = 'http://127.0.0.1:9/v1/chat/completions',
    setenv('CODING_ENDPOINT_IR_BACKEND', Url),
    setenv('CODING_ENDPOINT_IR_API', openai),
    setenv('CODING_ENDPOINT_IR_KEY', 'test-ir-key'),
    setenv('CODING_ENDPOINT_IR_MODEL', 'test-ir-model'),
    %% the body ep_ir_backend/3 sends on the OpenAI wire
    json_codes(json([reasoning_effort-none, temperature-0,
                     model-'test-ir-model', max_tokens-8000, stream- @(false),
                     messages-[json([role-system, content-'S kept']),
                               json([role-user, content-'U kept'])]]), Codes),
    (   reason_api_cache_file(Url, Codes, File)
    ->  atom_codes('{"choices":[{"message":{"role":"assistant","content":"a kept reply é"}}],"usage":{"prompt_tokens":5,"completion_tokens":7}}', Kept),
        reason_api_cache_put(File, Kept),
        ep_ir_stats_reset,
        (   ep_ir_backend('S kept', 'U kept', Reply)
        ->  true
        ;   Reply = none
        ),
        check('the IR check''s request asked before is answered from its file', Reply, 'a kept reply é'),
        ep_ir_stats(ir(_, _, _, _, _, _, _, P, C, _, _)),
        check('a reply from the file counts no tokens', P-C, 0-0)
    ;   check('the IR check''s request names a file (library(sha) is there)', none, file)
    ),
    forall(member(V, ['REASON_API_CACHE', 'CODING_ENDPOINT_IR_BACKEND',
                      'CODING_ENDPOINT_IR_API', 'CODING_ENDPOINT_IR_KEY',
                      'CODING_ENDPOINT_IR_MODEL']),
           unsetenv(V)),
    format(atom(Clean), 'rm -rf ~w', [Dir]),
    proc_run(Clean, 60000, _, _),
    !.

%% 1.183.0: the chat route keeps its replies only under
%% CODING_ENDPOINT_CACHE=on. The backend is a server of two requests: with
%% the cache off the same request is asked twice; with it on, the third
%% time, the server gone, it is answered from the file.
test_chat_kept :-
    os_pid(Pid),
    format(atom(Dir), '/tmp/ep_chat_kept_~w', [Pid]),
    make_directory(Dir),
    setenv('REASON_API_CACHE', Dir),
    format(atom(Srv), '~w/server.pl', [Dir]),
    Reply = '{"id":"x","choices":[{"index":0,"message":{"role":"assistant","content":"from the backend"},"finish_reason":"stop"}]}',
    setup_call_cleanup(open(Srv, write, S),
        ( format(S, "~q.~n", [(:- use_module(library(httpd)))]),
          format(S, "~q.~n", [httpd_page('/v1/chat/completions', _, reply(200, [], Reply))]),
          format(S, "~w~n", ['main :- current_prolog_flag(argv, [_, P]), atom_number(P, Port), httpd_serve(Port, [], 2).']) ),
        close(S)),
    Port is 30000 + random(30000),
    current_prolog_flag(executable, Exe),
    format(atom(Cmd), 'exec timeout 30 ~w -s ~w -- ~w >/dev/null 2>&1', [Exe, Srv, Port]),
    proc_spawn(Cmd, SPid),
    format(atom(Wait), 'for i in $(seq 80); do lsof -iTCP:~w -sTCP:LISTEN >/dev/null 2>&1 && exit 0; sleep 0.1; done; exit 1', [Port]),
    proc_run(Wait, 20000, _, _),
    format(atom(Url), 'http://127.0.0.1:~w/v1/chat/completions', [Port]),
    setenv('CODING_ENDPOINT_BACKEND', Url),
    setenv('CODING_ENDPOINT_KEY_ENV', 'test-chat-key'),
    unsetenv('CODING_ENDPOINT_API'),
    Body = json([model-'python-r0', messages-[json([role-user, content-'Is a chat reply kept?'])]]),
    unsetenv('CODING_ENDPOINT_CACHE'),
    ( catch(ep_forward(Body, python, S1, R1), _, fail), ep_reply_text(R1, T1) -> true ; S1-T1 = none-none ),
    check('the chat route asks its backend', S1-T1, 200-'from the backend'),
    directory_files(Dir, Fs1), exclude([F]>>memberchk(F, ['.', '..', 'server.pl']), Fs1, Kept1),
    check('with CODING_ENDPOINT_CACHE unset it keeps nothing', Kept1, []),
    setenv('CODING_ENDPOINT_CACHE', on),
    ( catch(ep_forward(Body, python, S2, R2), _, fail), ep_reply_text(R2, T2) -> true ; S2-T2 = none-none ),
    check('with it on the same request is asked, and kept', S2-T2, 200-'from the backend'),
    ( proc_wait(SPid, 10000, _) -> true ; proc_stop(SPid) ),
    ( catch(ep_forward(Body, python, S3, R3), _, fail), ep_reply_text(R3, T3) -> true ; S3-T3 = none-none ),
    check('asked again, the server gone, it is answered from its file', S3-T3, 200-'from the backend'),
    ( catch(nb_getval('$ep_ir_kept', K3), _, fail) -> true ; K3 = none ),
    check('and the route knows the reply came from a file', K3, yes),
    forall(member(V, ['REASON_API_CACHE', 'CODING_ENDPOINT_CACHE', 'CODING_ENDPOINT_BACKEND',
                      'CODING_ENDPOINT_KEY_ENV']), unsetenv(V)),
    format(atom(Clean), 'rm -rf ~w', [Dir]),
    proc_run(Clean, 60000, _, _),
    !.

%% 2.25.0: the claim check (claims.pl, claim_run.pl). The blocks are
%% read from a reply, each is run apart and judged, and a pass against a
%% backend of three requests: a check that fails sends the backend the
%% checks and gives the agent the reply to that, headed by what the
%% reasoner found; checks that hold leave the reply as it was; a turn
%% past CODING_ENDPOINT_CLAIMS_LIMIT asks nothing.
%% the terms of a claims log, one a line
claims_log_terms(File, Terms) :-
    (   catch(read_file_to_codes(File, Codes), _, fail)
    ->  atom_codes(Text, Codes),
        atomic_list_concat(Lines, '\n', Text),
        findall(T, ( member(L, Lines), L \== '', term_to_atom(T, L) ), Terms)
    ;   Terms = []
    ).

claims_log_short(claims_pass(K, P, R, H, F), pass(K, P, R, H, F)).
claims_log_short(claim_check(K, P, I, _, V, _), check(K, P, I, V)).

%% (2.55.0) a claim about code that is neither Prolog nor swipl's quotes
%% the lines of its reference: the endpoint reads the file and compares
claims_quotes(Dir) :-
    format(atom(Root), '~w/root', [Dir]),
    format(atom(Mk), 'mkdir -p ~w/src', [Root]),
    proc_run(Mk, 60000, _, 0),
    format(atom(CF), '~w/src/a.c', [Root]),
    atom_codes('int\nf(int x)\n{  return x + 1; }\n', CCs),
    write_file_from_codes(CF, CCs),
    setenv('CODING_ENDPOINT_QUOTE_ROOT', Root),
    Good = 'claim(''f adds one'').\nquote(''src/a.c'', 2, 3, "f(int x)\\n{ return x + 1; }").\nf(X, Y) :- Y is X + 1.\ncheck :- f(1, 2).',
    Bad = 'claim(''f adds two'').\nquote(''src/a.c'', 3, 3, "{ return x + 2; }").\nf(X, Y) :- Y is X + 2.\ncheck :- f(1, 3).',
    Out = 'claim(''outside'').\nquote(''../a.c'', 1, 1, "int").\ncheck.',
    ep_claim_run(Dir, 3, Good, verdict(_, V1)),
    ep_claim_run(Dir, 4, Bad, verdict(_, V2)),
    ep_claim_run(Dir, 5, Out, verdict(_, V3)),
    unsetenv('CODING_ENDPOINT_QUOTE_ROOT'),
    ep_claim_run(Dir, 6, Bad, verdict(_, V4)),
    check('a quotation the file holds lets the check run; one it does not hold, or of no file of the repository, is misquoted with the lines there; with no root none is compared',
          V1-V2-V3-V4,
          holds-misquoted([q('src/a.c', 3, 3, ['{  return x + 1; }'])])-misquoted([q('../a.c', 1, 1, none)])-holds),
    %% (2.97.2) the agent's repository before the comparison's Cocolog
    setenv('CODING_ENDPOINT_COMPARE', '/tmp/no-such-dir/cocolog'),
    ep_claim_run(Dir, 7, Good, verdict(_, V5)),
    setenv('CODING_ENDPOINT_REPO', Root),
    ep_claim_run(Dir, 8, Good, verdict(_, V6)),
    unsetenv('CODING_ENDPOINT_REPO'), unsetenv('CODING_ENDPOINT_COMPARE'),
    check('a quotation is read in CODING_ENDPOINT_REPO before the directory of the comparison''s binary (2.97.2)',
          V5-V6, misquoted([q('src/a.c', 2, 3, none)])-holds),
    ep_claims_nudge([r(Bad, verdict('f adds two', V2))], Nudge),
    (   sub_atom(Nudge, _, _, _, '## f adds two'),
        sub_atom(Nudge, _, _, _, '- `src/a.c` lines 3 to 3 hold:\n\n```\n{  return x + 1; }\n```')
    ->  NOK = said
    ;   NOK = Nudge
    ),
    check('the backend is told the lines its quotation got wrong, as the file holds them', NOK, said),
    ep_claims_prompt_checks(PLs), atomic_list_concat(PLs, '\n', PT),
    (   sub_atom(PT, _, _, _, 'neither Prolog nor SWI-Prolog''s'), sub_atom(PT, _, _, _, '`quote(''path/in/the/repository'', FirstLine, LastLine, "the lines, exactly").`')
    ->  PQ = said
    ;   PQ = PT
    ),
    check('the question asks a claim about code that is neither Prolog nor swipl''s to quote its reference', PQ, said).

claim_block(ti, Block) :-
    atomic_list_concat(
        [ 'claim(''$thread_init takes every answer of a goal'').',
          ':- dynamic(''$at_thread_initialization''/1).',
          ':- dynamic(m/1).',
          '''$thread_init'' :- ( ''$at_thread_initialization''(G), ( call(G) -> fail ; fail ) ; true ).',
          '''$at_thread_initialization''((member(Y, [1,2,3]), assertz(m(Y)))).',
          'check :- ''$thread_init'', findall(Y, m(Y), L), L == [1,2,3].' ], '\n', Block).
claim_block(sorts, Block) :-
    atomic_list_concat(
        [ 'claim(''msort/2 keeps duplicates'').',
          'check :- msort([b,a,b], L), L == [a,b,b].' ], '\n', Block).
claim_block(shell, 'claim(''x'').\ncheck :- shell(''echo hi'').').
claim_block(raises, 'claim(''y'').\ncheck :- X is foo + 1, X > 0.').
claim_block(bare, 'check :- true.').
claim_block(directive, ':- write(hi).\nclaim(''z'').\ncheck.').

claim_text(Names, Text) :-
    findall(Part,
            ( member(N, Names),
              claim_block(N, B),
              format(atom(Part), 'A check:\n\n```check\n~w\n```\n', [B]) ),
            Parts),
    atomic_list_concat(['Here are the checks.\n\n'|Parts], Text0),
    atom_concat(Text0, '```prolog\nnot(a, check).\n```\n', Text).

test_claims :-
    claim_text([ti, sorts], Text1),
    ep_claim_blocks(Text1, Blocks1),
    claim_block(ti, B1), claim_block(sorts, B2),
    check('the claim check reads each ```check block and no other',
          Blocks1, [B1, B2]),
    setenv('CODING_ENDPOINT_CLAIMS_MAX', '1'),
    ep_claim_blocks(Text1, Blocks1a),
    check('CODING_ENDPOINT_CLAIMS_MAX blocks at most', Blocks1a, [B1]),
    unsetenv('CODING_ENDPOINT_CLAIMS_MAX'),
    ep_claim_blocks('```check   \nclaim(a).\ncheck.\n```', Blocks1b),
    check('a fence with spaces after it opens a block', Blocks1b,
          ['claim(a).\ncheck.']),
    ep_claim_blocks('no checks', Blocks1c),
    check('no blocks in a reply that has none', Blocks1c, []),
    os_pid(Pid),
    format(atom(Dir), '/tmp/ep_claims_test_~w', [Pid]),
    catch(make_directory(Dir), _, true),
    forall(member(N-Want, [ti-fails, sorts-holds, shell-refused,
                           raises-error, bare-holds, directive-refused]),
           (   claim_block(N, B),
               ep_claim_run(Dir, 1, B, verdict(C, V)),
               functor(V, Got, _),
               format(atom(Name), 'the check ~w gives ~w', [N, Want]),
               check(Name, Got, Want),
               (   N == ti
               ->  check('a verdict names its claim', C,
                         '$thread_init takes every answer of a goal')
               ;   N == bare
               ->  check('a check with no claim/1 has none', C, '')
               ;   true
               )
           )),
    ep_claim_run(Dir, 2, 'claim(''loops'').\nl :- l.\ncheck :- l.', verdict(_, VL)),
    check('a check that does not end is stopped', VL, limit),
    claims_quotes(Dir),
    format(atom(Clean), 'rm -rf ~w', [Dir]),
    proc_run(Clean, 60000, _, _),
    claim_block(ti, BT), claim_block(sorts, BS),
    Results = [r(BT, verdict('ti claim', fails)), r(BS, verdict('sorts claim', holds))],
    ep_claims_nudge(Results, Nudge),
    (   sub_atom(Nudge, _, _, _, '## ti claim'),
        sub_atom(Nudge, _, _, _, 'The check failed'),
        sub_atom(Nudge, _, _, _, BT),
        sub_atom(Nudge, _, _, _, 'These checks hold:\n\n- sorts claim'),
        \+ sub_atom(Nudge, _, _, _, '## sorts claim')
    ->  NOK = yes
    ;   NOK = no
    ),
    check('the backend is told each check that does not hold, and which hold', NOK, yes),
    findall(V-F,
            ( member(V, [fails, error(e), holds, limit, refused(r), syntax(s)]),
              ( ep_claim_failed(r(b, verdict(c, V))) -> F = yes ; F = no ) ),
            Findings),
    check('a check that fails or raises is a finding, and no other',
          Findings, [fails-yes, error(e)-yes, holds-no, limit-no,
                     refused(r)-no, syntax(s)-no]),
    continue_reply('All done.', [], stop, Final),
    continue_reply('All done.', [continue_call], stop, WithCall),
    continue_reply('All d', [], length, Cut),
    ( ep_reply_final(Final) -> F1 = yes ; F1 = no ),
    ( ep_reply_final(WithCall) -> F2 = yes ; F2 = no ),
    ( ep_reply_final(Cut) -> F3 = yes ; F3 = no ),
    check('a reply with no tool call that stopped ends the turn', F1-F2-F3, yes-no-no),
    Tools = [json([type-function, function-json([name-bash])])],
    Req1 = request(post, '/v1/chat/completions', [], http(1, 1),
                   ['x-opencode-session'-ses_claims_1], []),
    Req2 = request(post, '/v1/chat/completions', [], http(1, 1),
                   ['x-opencode-session'-ses_claims_2], []),
    Body1 = json([model-python, tools-Tools,
                  messages-[json([role-user, content-'Do one item.'])]]),
    Body2 = json([model-python, tools-Tools,
                  messages-[json([role-user, content-'Do one item. ALLHOLD'])]]),
    forall(member(Why-Args,
                  ['a title request'-[true, reasoning, 0, 3, 200, Final],
                   'a task method B derived'-[false, reasoning, 1, 3, 200, Final],
                   'a request with no tools'-[false, reasoning, 0, 0, 200, Final],
                   'plain mode'-[false, plain, 0, 3, 200, Final],
                   'a reply with a tool call'-[false, reasoning, 0, 3, 200, WithCall]]),
           (   ep_claims_reset,
               Args = [Ti, Mo, De, TC, St, R0],
               ep_claims_reply(Req1, Body1, python, Ti, Mo, De, TC, St, R0, R),
               ep_claims_stats(S),
               format(atom(Name), '~w is not checked', [Why]),
               check(Name, S-R, claims(0, 0, 0, 0)-R0)
           )),
    setenv('CODING_ENDPOINT_CLAIMS', off),
    ep_claims_reset,
    ep_claims_reply(Req1, Body1, python, false, reasoning, 0, 3, 200, Final, ROff),
    ep_claims_stats(SOff),
    check('CODING_ENDPOINT_CLAIMS=off checks nothing', SOff-ROff, claims(0, 0, 0, 0)-Final),
    unsetenv('CODING_ENDPOINT_CLAIMS'),
    claims_server(Dir2, 3, SPid),
    format(atom(LogF), '/tmp/ep_claims_log_~w.pl', [Pid]),
    catch(delete_file(LogF), _, true),
    setenv('CODING_ENDPOINT_CLAIMS_LOG', LogF),
    ep_claims_reset,
    ep_claims_reply(Req1, Body1, python, false, reasoning, 0, 3, 200, Final, RF),
    ep_claims_stats(SF),
    check('a pass runs the checks: two, one held, one failed', SF, claims(1, 2, 1, 1)),
    ep_reply_text(RF, TF),
    (   sub_atom(TF, 0, _, _, '[The reasoner ran 2 checks of the claims this work depends on; 1 does not hold:\n- $thread_init takes every answer of a goal (the check failed)]'),
        sub_atom(TF, _, _, 0, 'I will read the clause again.')
    ->  TFOK = yes
    ;   TFOK = TF
    ),
    check('the agent gets the reply to the checks, headed by what failed', TFOK, yes),
    ( ep_reply_final(RF) -> RFF = final ; RFF = goes_on ),
    check('and its tool call, so the turn goes on', RFF, goes_on),
    ep_claims_reset,
    ep_claims_reply(Req2, Body2, python, false, reasoning, 0, 3, 200, Final, RH),
    ep_claims_stats(SH),
    check('checks that hold: one pass, one check', SH, claims(1, 1, 1, 0)),
    ep_reply_text(RH, TH),
    check('and the agent gets its own reply', TH, 'All done.'),
    unsetenv('CODING_ENDPOINT_CLAIMS_LOG'),
    claims_log_terms(LogF, LogTs),
    catch(delete_file(LogF), _, true),
    findall(Short, ( member(LT, LogTs), claims_log_short(LT, Short) ), Shorts),
    check('CODING_ENDPOINT_CLAIMS_LOG keeps each pass and each check',
          Shorts,
          [pass(ses_claims_1-1, 1, 2, 1, 1), check(ses_claims_1-1, 1, 1, fails),
           check(ses_claims_1-1, 1, 2, holds), pass(ses_claims_2-1, 1, 1, 1, 0),
           check(ses_claims_2-1, 1, 1, holds)]),
    (   LogTs = [_, claim_check(_, _, _, LC, _, LB)|_]
    ->  true
    ;   LC = none, LB = none
    ),
    check('and a check''s claim and its code', LC-LB,
          '$thread_init takes every answer of a goal'-BT),
    setenv('CODING_ENDPOINT_CLAIMS_LIMIT', '1'),
    ep_claims_reset,
    ep_claims_reply(Req1, Body1, python, false, reasoning, 0, 3, 200, Final, RL),
    ep_claims_stats(SL),
    check('a turn past CODING_ENDPOINT_CLAIMS_LIMIT asks nothing', SL-RL,
          claims(0, 0, 0, 0)-Final),
    unsetenv('CODING_ENDPOINT_CLAIMS_LIMIT'),
    ( proc_wait(SPid, 10000, E) -> true ; proc_stop(SPid), E = stopped ),
    check('the backend was asked three times', E, 0),
    forall(member(V, ['CODING_ENDPOINT_BACKEND', 'CODING_ENDPOINT_KEY_ENV']), unsetenv(V)),
    format(atom(Clean2), 'rm -rf ~w', [Dir2]),
    proc_run(Clean2, 60000, _, _),
    !.

%% A backend of three requests: the claims (one check fails, one holds),
%% the reply to the checks (a tool call), and for a task that says
%% ALLHOLD the claims that hold.
claims_server(Dir, Serves, SPid) :-
    os_pid(Pid),
    format(atom(Dir), '/tmp/ep_claims_srv_~w', [Pid]),
    catch(make_directory(Dir), _, true),
    format(atom(Srv), '~w/server.pl', [Dir]),
    claim_text([ti, sorts], Claims),
    claim_text([sorts], Hold),
    Fix = json([role-assistant, content-'I will read the clause again.',
                tool_calls-[json([id-call_1, type-function,
                                  function-json([name-bash,
                                                 arguments-'{"command":"ls"}'])])]]),
    json_codes(json([id-x, choices-[json([index-0, message-Fix,
                                          finish_reason-tool_calls])]]), FixC),
    atom_codes(FixA, FixC),
    claims_reply_atom(Claims, ClaimsA),
    claims_reply_atom(Hold, HoldA),
    compare_text(CompareT),
    claims_reply_atom(CompareT, CompareA),
    claims_reply_atom('no checks', NoneA),
    setup_call_cleanup(open(Srv, write, S),
        ( format(S, "~q.~n", [(:- use_module(library(httpd)))]),
          format(S, "~q.~n", [(httpd_page('/v1/chat/completions', request(_, _, _, _, _, B), reply(200, [], R)) :- stub_reply(B, R))]),
          format(S, "~q.~n", [(stub_reply(B0, R0) :- ( atom(B0) -> A0 = B0 ; atom_codes(A0, B0) ), ( sub_atom(A0, _, _, _, 'The reasoner ran your checks') -> stub(fix, R0) ; sub_atom(A0, _, _, _, 'ALLHOLD') -> stub(hold, R0) ; sub_atom(A0, _, _, _, 'COMPARE') -> ( sub_atom(A0, _, _, _, '# Claims about what SWI-Prolog does') -> stub(compare, R0) ; stub(none, R0) ) ; stub(claims, R0) ))]),
          format(S, "~q.~n", [stub(fix, FixA)]),
          format(S, "~q.~n", [stub(claims, ClaimsA)]),
          format(S, "~q.~n", [stub(hold, HoldA)]),
          format(S, "~q.~n", [stub(compare, CompareA)]),
          format(S, "~q.~n", [stub(none, NoneA)]),
          format(S, "main :- current_prolog_flag(argv, [_, P]), atom_number(P, Port), httpd_serve(Port, [], ~w).~n", [Serves]) ),
        close(S)),
    Port is 30000 + random(30000),
    current_prolog_flag(executable, Exe),
    format(atom(Cmd), 'exec timeout 120 ~w -s ~w -- ~w >/dev/null 2>&1', [Exe, Srv, Port]),
    proc_spawn(Cmd, SPid),
    format(atom(Wait), 'for i in $(seq 80); do lsof -iTCP:~w -sTCP:LISTEN >/dev/null 2>&1 && exit 0; sleep 0.1; done; exit 1', [Port]),
    proc_run(Wait, 20000, _, _),
    format(atom(Url), 'http://127.0.0.1:~w/v1/chat/completions', [Port]),
    setenv('CODING_ENDPOINT_BACKEND', Url),
    setenv('CODING_ENDPOINT_KEY_ENV', 'test-claims-key'),
    unsetenv('CODING_ENDPOINT_API'),
    unsetenv('CODING_ENDPOINT_CACHE').

%% A compare block (2.27.0) with one goal Cocolog answers as swipl does
%% and one it answers otherwise BY DESIGN: Cocolog's integers are 64 bits
%% (`bounded' true, COMPAT.md), swipl's are unbounded.
compare_block('claim(''Integers are unbounded, as in swipl.'').\n% the flag\natom_length(abc, N).\ncurrent_prolog_flag(bounded, B).').

compare_text(Text) :-
    compare_block(B),
    format(atom(Text), 'The claims.\n\n```compare\n~w\n```\n', [B]).

%% The comparison (2.27.0): compare blocks, the names a goal may not use,
%% the verdicts, the question, and the oracle run on the running Cocolog
%% against swipl 9.0.4 through the endpoint, where swipl 9.0.4 is there.
test_compare :-
    ep_claim_blocks('```compare\nclaim(a).\nx.\n```\n```check\nclaim(b).\ncheck.\n```\n```compare x\ny.\n```', B1),
    check('a ```compare block is read beside a ```check block',
          B1, [compare('claim(a).\nx.'), 'claim(b).\ncheck.', compare('y.')]),
    ep_compare_parse('claim(''it is so'').\n% a note\n:- op(200, xf, ff).\n\nX = (a ff), write_canonical(X).\n  atom_length(abc, N) .',
                     C2, P2, G2),
    check('a compare block''s claim, prelude goals and goals, as text',
          C2-P2-G2,
          'it is so'-['op(200, xf, ff)']-['X = (a ff), write_canonical(X)', 'atom_length(abc, N)']),
    findall(N-W,
            ( member(N-T, [shell-'shell(ls)', open-'open(f, read, S)',
                           quoted-'call(''delete_file'', x)',
                           prefix-'tcp_connect(h:1, S)', load-'use_module(library(lists))',
                           string-'atom_length("open", N)',
                           code-'X = 0''s, Y = ''Shell''',
                           allowed-'thread_create(true, I, []), op(200, xf, ff), halt']),
              (   ep_compare_denied_in([T], W0) -> W = W0 ; W = none ) ),
            Ws),
    check('the names a compared goal may not use, read from its text',
          Ws, [shell-shell, open-open, quoted-delete_file, prefix-tcp_connect,
               load-use_module, string-none, code-none, allowed-none]),
    ep_compare_run(none, 'claim(c).\natom_length(abc, N).', verdict(CN, VN)),
    functor(VN, VNN, _),
    check('with no build or no swipl 9.0.4 a comparison does not run', CN-VNN, c-unrun),
    ep_compare_run(none, 'claim(c).\n% nothing', VE),
    check('a compare block with no goal is refused', VE, verdict(c, refused('no goal'))),
    ep_compare_run(none, 'claim(c).\nshell(ls).', VS),
    check('and one that names what a goal may not use',
          VS, verdict(c, refused('the name shell'))),
    findall(V-F,
            ( member(V, [differs([d(g, a, b)]), holds, unrun(u), refused(r)]),
              ( ep_claim_failed(r(b, verdict(c, V))) -> F = yes ; F = no ) ),
            Fs),
    check('a comparison that found a goal answered differently is a finding, and no other',
          Fs, [differs([d(g, a, b)])-yes, holds-no, unrun(u)-no, refused(r)-no]),
    ep_claims_prompt(none, Q0),
    ep_claims_prompt([cocolog(x)], Q1),
    (   \+ sub_atom(Q0, _, _, _, '```compare'),
        sub_atom(Q1, _, _, _, '```compare'),
        sub_atom(Q1, _, _, _, 'At most 20 goals a block'),
        sub_atom(Q1, 0, _, _, Q0)
    ->  QOK = yes
    ;   QOK = no
    ),
    check('the question asks for compare blocks only where the comparison is on', QOK, yes),
    Rs = [r(compare(x), verdict(cl, differs([d('p(1)', 'error(e)', 'answers([p(1)],"")')])))],
    ep_claims_nudge(Rs, Nudge),
    ep_claims_found(Rs, 1, Found),
    (   sub_atom(Nudge, _, _, _, '## cl\n\nThe repository''s Cocolog and swipl 9.0.4 answer these goals differently:\n\n- `p(1)`\n  - Cocolog: `error(e)`\n  - swipl: `answers([p(1)],"")`'),
        sub_atom(Nudge, _, _, _, 'swipl''s answer is the reference'),
        Found == '[The reasoner ran 1 checks of the claims this work depends on; 1 does not hold:\n- cl (the check found 1 goal that swipl 9.0.4 answers differently)]'
    ->  NOK = yes
    ;   NOK = Nudge-Found
    ),
    check('the backend is told each goal answered differently, and the agent which claim', NOK, yes),
    (   catch(oracle_swipl_version(swipl, '9.0.4'), _, fail)
    ->  test_compare_live
    ;   format("  SKIP the comparison against swipl: no swipl 9.0.4~n")
    ).

test_compare_live :-
    current_prolog_flag(executable, Exe),
    file_directory_name(Exe, ExeDir),
    atom_concat(ExeDir, '/library', Lib),
    setenv('CODING_ENDPOINT_COMPARE', Exe),
    ep_compare_setting(Cmp),
    check('CODING_ENDPOINT_COMPARE turns the comparison on, its library its directory''s',
          Cmp, [cocolog(Exe), library(Lib), reference(swipl, swipl), seconds(20)]),
    compare_block(Block),
    ep_compare_run(Cmp, Block, verdict(Claim, V)),
    (   V = differs(Ds)
    ->  findall(G, member(d(G, _, _), Ds), Gs)
    ;   Gs = V
    ),
    check('the oracle finds the goal the two systems answer differently, and no other',
          Claim-Gs, 'Integers are unbounded, as in swipl.'-['current_prolog_flag(bounded, B)']),
    Tools = [json([type-function, function-json([name-bash])])],
    Req = request(post, '/v1/chat/completions', [], http(1, 1),
                  ['x-opencode-session'-ses_claims_3], []),
    Body = json([model-python, tools-Tools,
                 messages-[json([role-user, content-'Do one item. COMPARE'])]]),
    continue_reply('All done.', [], stop, Final),
    claims_server(Dir, 2, SPid),
    ep_claims_reset,
    ep_claims_reply(Req, Body, python, false, reasoning, 0, 3, 200, Final, R),
    ep_claims_stats(S),
    check('a pass runs the compare block the question asked for, a finding', S, claims(1, 1, 0, 1)),
    ep_reply_text(R, T),
    (   sub_atom(T, 0, _, _, '[The reasoner ran 1 checks of the claims this work depends on; 1 does not hold:\n- Integers are unbounded, as in swipl. (the check found 1 goal that swipl 9.0.4 answers differently)]'),
        sub_atom(T, _, _, 0, 'I will read the clause again.')
    ->  TOK = yes
    ;   TOK = T
    ),
    check('the agent gets the reply to the finding, headed by the claim', TOK, yes),
    ( proc_wait(SPid, 10000, E) -> true ; proc_stop(SPid), E = stopped ),
    check('the backend was asked twice', E, 0),
    forall(member(Var, ['CODING_ENDPOINT_BACKEND', 'CODING_ENDPOINT_KEY_ENV',
                        'CODING_ENDPOINT_COMPARE']),
           unsetenv(Var)),
    format(atom(Clean), 'rm -rf ~w', [Dir]),
    proc_run(Clean, 60000, _, _),
    !.

%% The acceptance of REPOSITORY-PLAN.md's stage 1: the thread_create/3
%% compare blocks (coding/repo/fixtures/thread_create.md) over the agent's
%% version find every point of the review but one, and over db360be, the
%% version corrected by hand, none. The fixture is a build:
%% tools/repo/thread_fixture.sh makes it and names the two settings.
test_compare_fixture :-
    (   getenv('REPO_FIXTURE_COCOLOG', Checkout), Checkout \== '',
        getenv('REPO_FIXTURE_AGENT', AgentLib), AgentLib \== '',
        catch(oracle_swipl_version(swipl, '9.0.4'), _, fail)
    ->  read_file_to_codes('coding/repo/fixtures/thread_create.md', Cs),
        atom_codes(Text, Cs),
        ep_claim_blocks(Text, Blocks),
        atom_concat(Checkout, '/cocolog', Exe),
        atom_concat(Checkout, '/library', FixedLib),
        setenv('CODING_ENDPOINT_COMPARE', Exe),
        setenv('CODING_ENDPOINT_COMPARE_LIBRARY', AgentLib),
        ep_claims_run_all(Blocks, RA),
        setenv('CODING_ENDPOINT_COMPARE_LIBRARY', FixedLib),
        ep_claims_run_all(Blocks, RF),
        unsetenv('CODING_ENDPOINT_COMPARE'),
        unsetenv('CODING_ENDPOINT_COMPARE_LIBRARY'),
        findall(G, ( member(r(_, verdict(_, differs(Ds))), RA), member(d(G, _, _), Ds) ), GA),
        length(GA, NA),
        findall(L, ( member(r(compare(B), _), RA), ep_compare_parse(B, _, _, Gs), length(Gs, L) ), Ls),
        sum_list(Ls, NG),
        check('the agent''s version: 21 of the 22 goals answered differently', NA-NG, 21-22),
        findall(G, ( member(r(compare(B), _), RA), ep_compare_parse(B, _, _, Gs), member(G, Gs), \+ memberchk(G, GA) ), Same),
        check('the one it answers as swipl: the alias of a thread that ended, a race',
              Same, ['findall(I, (thread_create(true, I, [alias(zz), detached(true)]), sleep(0.3)), L)']),
        findall(V, member(r(_, verdict(_, V)), RF), VF),
        check('db360be, corrected by hand: every goal answered as swipl', VF, [holds, holds])
    ;   format("  SKIP the thread_create/3 fixture: REPO_FIXTURE_COCOLOG and REPO_FIXTURE_AGENT unset (tools/repo/thread_fixture.sh), or no swipl 9.0.4~n")
    ).

%% 2.85.0: the closing check (closing.pl, coding/repo/finalize.pl). A
%% repository of its own whose CLAUDE.md states five of Cocolog's rules;
%% its working tree's change read against HEAD, and a backend of one
%% request.
closing_repo(D) :-
    os_pid(Pid),
    format(atom(D), '/tmp/ep_closing_repo_~w', [Pid]),
    format(atom(Mk), 'rm -rf ''~w'' && mkdir -p ''~w'' && cd ''~w'' && git init -q && printf ''%s\\n'' ''# rules'' ''bump it for every change to the binary or to a library'' ''full story goes in its commit message or STATUS.md'' ''COMPAT.md has what is not swipl'' ''and what will bite you'' ''Only files swipl also runs (`test/files/*.pl`'' > CLAUDE.md && echo v1 > cocolog.cicili && echo s > STATUS.md && echo r > README.md && git add -A && git -c user.name=t -c user.email=t@t commit -q -m base', [D, D, D]),
    proc_run(Mk, 60000, _, 0).

closing_open_rules(D, Ks) :-
    finalize_tree_open(D, Open),
    findall(K, member(open(K, _, _, _), Open), Ks).

test_closing :-
    closing_repo(D),
    closing_open_rules(D, K0),
    format(atom(Ch1), 'cd ''~w'' && echo r2 >> README.md', [D]), proc_run(Ch1, 60000, _, _),
    closing_open_rules(D, K1),
    format(atom(Ch2), 'cd ''~w'' && mkdir -p lib && echo x > lib/x.cicili', [D]), proc_run(Ch2, 60000, _, _),
    closing_open_rules(D, K2),
    format(atom(Ch3), 'cd ''~w'' && echo v2 > cocolog.cicili && echo s2 >> STATUS.md && mkdir -p test/files && echo t > test/files/x.pl', [D]), proc_run(Ch3, 60000, _, _),
    closing_open_rules(D, K3),
    check('the closing rules a working tree leaves open: none with no change, none for a document; an engine file added: the version, STATUS.md, COMPAT.md, the notes and the file swipl runs; with the version, STATUS.md and the test file changed, COMPAT.md and the notes',
          [K0, K1, K2, K3], [[], [], [compat, notes, status, swipl_file, version], [compat, notes]]),
    finalize_tree_open(D, Open3),
    ep_closing_texts(Open3, Found, Nudge),
    (   sub_atom(Found, 0, _, _, '[The reasoner read the repository''s closing rules for the change in the working tree. Rules not met: 2.'),
        sub_atom(Found, _, _, _, '- COMPAT.md: a row for what is not swipl''s (CLAUDE.md:4)'),
        sub_atom(Nudge, _, _, _, 'Meet each of them now, or say in one line why it does not apply')
    ->  TW = said ; TW = Found-Nudge
    ),
    check('the head the agent sees and the question the backend gets name each open rule and the line that states it', TW, said),
    %% the reply: once a turn, the backend asked with the open rules
    continue_reply('All done.', [], stop, Final),
    claims_reply_atom('COMPAT.md needs no row: the change is swipl''s.', AnsA),
    closing_server(AnsA, SPid),
    Tools = [json([type-function, function-json([name-bash])])],
    Req = request(post, '/v1/chat/completions', [], http(1, 1), ['x-opencode-session'-ses_closing_1], []),
    Body = json([model-python, tools-Tools, messages-[json([role-user, content-'Do one item.'])]]),
    unsetenv('CODING_ENDPOINT_REPO'),
    ep_closing_reset,
    ep_closing_reply(Req, Body, python, false, 3, 200, Final, R0),
    setenv('CODING_ENDPOINT_REPO', D),
    ep_closing_reset,
    ep_closing_reply(Req, Body, python, true, 3, 200, Final, R1),
    ep_closing_reply(Req, Body, python, false, 0, 200, Final, R2),
    ep_closing_reply(Req, Body, python, false, 3, 200, Final, R3),
    ep_reply_text(R3, T3),
    (   sub_atom(T3, 0, _, _, '[The reasoner read the repository''s closing rules'),
        sub_atom(T3, _, _, 0, 'COMPAT.md needs no row: the change is swipl''s.')
    ->  W3 = asked ; W3 = T3 ),
    ep_closing_reply(Req, Body, python, false, 3, 200, Final, R4),
    setenv('CODING_ENDPOINT_CLOSING', off),
    ep_closing_reset,
    ep_closing_reply(Req, Body, python, false, 3, 200, Final, R5),
    unsetenv('CODING_ENDPOINT_CLOSING'),
    unsetenv('CODING_ENDPOINT_REPO'),
    ( proc_wait(SPid, 10000, E) -> true ; proc_stop(SPid), E = stopped ),
    check('no repository named, a title request, a request with no tools: the reply as it was; an agent''s turn that ends with rules open: the backend asked once, its reply headed by what was found; the same turn again, or CODING_ENDPOINT_CLOSING=off: as it was',
          [R0, R1, R2, W3, R4, R5, E], [Final, Final, Final, asked, Final, Final, 0]),
    forall(member(V, ['CODING_ENDPOINT_BACKEND', 'CODING_ENDPOINT_KEY_ENV']), unsetenv(V)),
    format(atom(Clean), 'rm -rf ''~w''', [D]),
    proc_run(Clean, 60000, _, _),
    !.

%% a backend that answers one request with Atom
%% 2.92.0: OpenCode's compaction. Its three prompts, as OpenCode 2.5.1
%% sends them (the first words of each), are a summary request; the same
%% words anywhere else are not. Run end to end over a backend of one
%% request, a summary request comes back as the backend wrote it: no
%% closing check (whose rules the repository leaves open), and no loop
%% guard (whose limit the conversation passes).
compaction_prompt(1, 'You MUST summarize the conversation above into a structured summary that will be given to another agent to resume the work.\n\nSummarize only what the user and the assistant said and did.').
compaction_prompt(2, 'Update the existing checkpoint in the conversation above into one consolidated summary.\n\nNewer history always takes precedence over the existing checkpoint.').
compaction_prompt(3, 'The previous response did not fill in the required summary template. Do not call tools. Return the summary as text using the exact section headings from the template.').

test_compaction :-
    compaction_prompt(1, P1), compaction_prompt(2, P2), compaction_prompt(3, P3),
    Task = json([role-user, content-'Do one item.']),
    findall(Name-Kind,
            ( member(Name-Ms,
                     [first-[Task, json([role-user, content-P1])],
                      parts-[Task, json([role-user, content-[json([type-text, text-P2])]])],
                      again-[Task, json([role-user, content-P1]), json([role-user, content-P3])],
                      answered-[Task, json([role-user, content-P1]), json([role-assistant, content-'## Objective'])],
                      quoted-[Task, json([role-user, content-'Say what "You MUST summarize the conversation above into a structured summary" means.'])],
                      task-[Task],
                      title-[json([role-system, content-'You name conversations.']), Task]]),
              ( ep_compaction_request(Ms) -> Kind = summary ; Kind = turn ) ),
            Kinds),
    check('OpenCode''s three summary prompts, last, are a summary request; an answer after one, its words quoted, a task or a title are not',
          Kinds, [first-summary, parts-summary, again-summary, answered-turn,
                  quoted-turn, task-turn, title-turn]),
    closing_repo(D),
    format(atom(Ch), 'cd ''~w'' && mkdir -p lib && echo x > lib/x.cicili', [D]),
    proc_run(Ch, 60000, _, _),
    Summary = '## Objective\n- one item\n\n## Next Move\n1. (none)',
    claims_reply_atom(Summary, Ans),
    closing_server(Ans, SPid),
    setenv('CODING_ENDPOINT_REPO', D),
    setenv('CODING_ENDPOINT_REPEAT_LIMIT', '2'),
    ep_closing_reset,
    ep_test_calls(2, 848, Calls),
    Tools = [json([type-function, function-json([name-bash])])],
    Req = request(post, '/v1/chat/completions', [], http(1, 1),
                  ['x-opencode-session'-ses_compaction_1,
                   'x-coding-reasoning'-off], []),
    History = [Task, json([role-assistant, content-'', tool_calls-Calls])],
    append(History, [json([role-user, content-'Go on.'])], TurnMs),
    ep_chat_body(Req, json([model-python, stream- @(false), tools-Tools, messages-TurnMs]), 0, reply(SG, _, _)),
    append(History, [json([role-user, content-P1])], SumMs),
    ep_chat_body(Req, json([model-python, stream- @(false), tools-Tools, messages-SumMs]), 0, reply(SS, _, RS)),
    ( catch(ep_reply_text(RS, TS), _, fail) -> true ; TS = none ),
    unsetenv('CODING_ENDPOINT_REPEAT_LIMIT'),
    unsetenv('CODING_ENDPOINT_REPO'),
    ( proc_wait(SPid, 10000, E) -> true ; proc_stop(SPid), E = stopped ),
    check('a turn past the loop guard''s limit is refused; a summary request over the same conversation is sent, and its reply comes back as the backend wrote it, with the closing rules open',
          [SG, SS, TS, E], [409, 200, Summary, 0]),
    forall(member(V, ['CODING_ENDPOINT_BACKEND', 'CODING_ENDPOINT_KEY_ENV']), unsetenv(V)),
    format(atom(Clean), 'rm -rf ''~w''', [D]),
    proc_run(Clean, 60000, _, _),
    !.

%% 2.93.0: fewer calls and fewer tokens a call (economy.pl, claims.pl,
%% closing.pl). The instruction files as CODING_ENDPOINT_INSTRUCTIONS
%% says, the title made by rule, the economy note, the claim checks run
%% from the reply that ends the turn, a misquote told and not asked
%% again, and the closing rules in the claims' one question.
test_economy :-
    closing_repo(D),
    format(atom(Path), '~w/CLAUDE.md', [D]),
    format(atom(Sys), 'You are an agent.~n~nInstructions from: ~w~n# rules~nbump it for every change to the binary or to a library~nfull story goes in its commit message or STATUS.md~nCOMPAT.md has what is not swipl~nand what will bite you~nOnly files swipl also runs (`test/files/*.pl`~n~n~nToday''s date: Mon~n<env>~n  dir~n</env>', [Path]),
    First = [json([role-system, content-Sys]), json([role-user, content-'Do one item.'])],
    append(First, [json([role-assistant, content-'ok'])], Later),
    forall(member(M-Ms-W, [keep-First-same, keep-Later-same, first-First-same,
                           first-Later-digest, off-First-digest]),
           (   setenv('CODING_ENDPOINT_INSTRUCTIONS', M),
               ep_instructions(Ms, Out),
               Ms = [json(P0)|_], Out = [json(P1)|_],
               memberchk(content-C0, P0), memberchk(content-C1, P1),
               (   C1 == C0 -> Got = same
               ;   sub_atom(C1, 0, _, _, 'You are an agent.\n\nInstructions from: '),
                   sub_atom(C1, _, _, _, '(a digest: '),
                   sub_atom(C1, _, _, _, '- `cocolog.cicili`: the patch bumped in coco_version_text (CLAUDE.md:2)'),
                   sub_atom(C1, _, _, _, 'look.sh --rules WORD...'),
                   sub_atom(C1, _, _, 0, 'grep -n` it.\n\nToday''s date: Mon\n<env>\n  dir\n</env>')
               ->  Got = digest
               ;   Got = C1
               ),
               length(Ms, NM),
               format(atom(Name2), 'CODING_ENDPOINT_INSTRUCTIONS=~w, ~w messages: ~w', [M, NM, W]),
               check(Name2, Got, W)
           )),
    setenv('CODING_ENDPOINT_INSTRUCTIONS', first),
    findall(W1, ( member(Ms1, [First, Later]), ( ep_instructions_whole(Ms1) -> W1 = whole ; W1 = digest ) ), Wh),
    setenv('CODING_ENDPOINT_INSTRUCTIONS', keep),
    ( ep_instructions_whole(First) -> W2 = whole ; W2 = keep ),
    continue_reply('', [json([id-c1, type-function, function-json([name-shell, arguments-'{"command":"ls"}'])])], tool_calls, RW),
    ep_memo_calls_key([json([id-c1, type-function, function-json([name-shell, arguments-'{"command":"ls"}'])])], CKW),
    ep_signed_put(CKW, [json([type-thinking, thinking-t, signature-s])]),
    ep_thinking_drop(RW),
    ( ep_signed_get(CKW, KeptW) -> true ; KeptW = none ),
    check('under `first'' the first request goes whole and its reply''s turn replays no thinking (its signature binds the system prompt the next request changes); under `keep'' nothing is dropped',
          Wh-W2-KeptW, [whole, digest]-keep-[]),
    setenv('CODING_ENDPOINT_INSTRUCTIONS', off),
    ep_instructions(Later, OutA), ep_instructions(Later, OutB),
    check('the digest is the same at each request (the prompt cache keeps it)', OutA, OutB),
    ep_instructions([json([role-system, content-'no files']), json([role-user, content-x])], OutN),
    check('a system prompt with no instruction file is as it came', OutN,
          [json([role-system, content-'no files']), json([role-user, content-x])]),
    unsetenv('CODING_ENDPOINT_INSTRUCTIONS'),
    %% the title
    TitleMs = [json([role-system, content-'You name conversations so the user can find them later.']),
               json([role-user, content-'Here is the first message of the conversation:\n\n<message>\nFix the broken report of async: say why the tracer\'s lines wait\n</message>\n\nReply with only the title.'])],
    ep_title_by_rule(TitleMs, T1),
    check('a title made by rule: the quoted message''s first line, six words, no closing stop', T1, 'Fix the broken report of async'),
    setenv('CODING_ENDPOINT_BACKEND', 'http://127.0.0.1:9/v1/chat/completions'),
    setenv('CODING_ENDPOINT_KEY_ENV', 'test-economy-key'),
    TReq = request(post, '/v1/chat/completions', [], http(1, 1), ['x-opencode-session'-ses_title_1], []),
    ep_chat_body(TReq, json([model-python, stream- @(false), messages-TitleMs]), 0, reply(TS, _, TR)),
    ( catch(ep_reply_text(TR, TT), _, fail) -> true ; TT = none ),
    setenv('CODING_ENDPOINT_TITLE', model),
    ep_chat_body(TReq, json([model-python, stream- @(false), messages-TitleMs]), 0, reply(TS2, _, _)),
    unsetenv('CODING_ENDPOINT_TITLE'),
    check('a title request is answered with no backend (none answers here); CODING_ENDPOINT_TITLE=model asks it',
          TS-TT-TS2, 200-'Fix the broken report of async'-502),
    %% the economy note
    ep_economy_guide('', G1),
    (   sub_atom(G1, 0, _, _, '# Economy'), sub_atom(G1, _, _, _, '/look.sh NAME...'),
        sub_atom(G1, _, _, _, '/checks.sh [CASE...]'), sub_atom(G1, _, _, _, '```check'),
        sub_atom(G1, _, _, _, 'Never wait on `pgrep -f NAME`'),
        sub_atom(G1, _, _, _, 'A form that was right and is wrong now is a fault of the change'),
        \+ sub_atom(G1, _, _, _, 'Your turn is about to end')
    ->  GW = said ; GW = G1 ),
    setenv('CODING_ENDPOINT_ECONOMY', off),
    ep_economy_guide('G', G2),
    unsetenv('CODING_ENDPOINT_ECONOMY'),
    check('the economy note names the tools and the check blocks; CODING_ENDPOINT_ECONOMY=off sends none', GW-G2, said-'G'),
    %% (2.96.1) a repository that is no Cocolog checkout: its own checks, no
    %% checks.sh; a digest that passes a table of contents by
    format(atom(OR), '~w/other', [D]),
    format(atom(MkO), 'mkdir -p ''~w/test'' && touch ''~w/cocolog.cicili''', [OR, OR]),
    proc_run(MkO, 60000, _, 0),
    findall(E3, ( member(Mk3, ['', 'test/run.pl']),
                  ( Mk3 == '' -> true
                  ; format(atom(T3), 'touch ''~w/~w''', [OR, Mk3]), proc_run(T3, 60000, _, 0) ),
                  setenv('CODING_ENDPOINT_REPO', OR),
                  ep_economy_text(X3),
                  ( sub_atom(X3, _, _, _, '/checks.sh [CASE...]'), sub_atom(X3, _, _, _, 'name each rule checks.sh says') -> E3 = checks_sh
                  ; sub_atom(X3, _, _, _, 'checks.sh') -> E3 = X3
                  ; sub_atom(X3, _, _, _, 'use the repository\'s own checks') -> E3 = its_own
                  ; E3 = X3 ) ), Es3),
    unsetenv('CODING_ENDPOINT_REPO'),
    check('the economy note names checks.sh in a Cocolog checkout alone; any other repository is checked by its own checks (2.96.1)', Es3, [its_own, checks_sh]),
    ep_first_section(['# how', '## Contents', '- The rules', '## The owner rules', 'ask first', '### a', b, '## Where', 'far away'], FS3),
    check('the digest''s first section is the first past a table of contents (2.96.1)', FS3,
          ['# how', '## Contents', '- The rules', '## The owner rules', 'ask first', '### a', b]),
    %% the claims from the reply that ends the turn
    Tools = [json([type-function, function-json([name-bash])])],
    CReq = request(post, '/v1/chat/completions', [], http(1, 1), ['x-opencode-session'-ses_economy_1], []),
    CBody = json([model-python, tools-Tools, messages-[json([role-user, content-'Do one item.'])]]),
    continue_reply('Done.\n\n```check\nclaim(''one is one'').\ncheck :- 1 =:= 1.\n```', [], stop, Holds),
    ep_claims_reset,
    ep_claims_reply(CReq, CBody, python, false, reasoning, 0, 3, 200, Holds, RH),
    ep_claims_stats(SH),
    ep_reply_text(RH, THolds), ep_reply_text(Holds, THolds0),
    check('checks in the reply that ends the turn are run with no call to ask for them (no backend here)',
          SH-THolds, claims(1, 1, 1, 0)-THolds0),
    format(atom(Root), '~w/root', [D]),
    format(atom(MkR), 'mkdir -p ~w/src && printf ''int\\nf(int x)\\n{  return x + 1; }\\n'' > ~w/src/a.c', [Root, Root]),
    proc_run(MkR, 60000, _, 0),
    setenv('CODING_ENDPOINT_QUOTE_ROOT', Root),
    continue_reply('Done.\n\n```check\nclaim(''f adds two'').\nquote(''src/a.c'', 3, 3, "{ return x + 2; }").\nf(X, Y) :- Y is X + 2.\ncheck :- f(1, 3).\n```', [], stop, Misq),
    claims_reply_atom('ASKED', AnsM),
    closing_server(AnsM, SPidM),
    ep_claims_reset,
    MReq = request(post, '/v1/chat/completions', [], http(1, 1), ['x-opencode-session'-ses_economy_2], []),
    ep_claims_reply(MReq, CBody, python, false, reasoning, 0, 3, 200, Misq, RM),
    ep_claims_stats(SM),
    ep_reply_text(RM, TM),
    (   sub_atom(TM, 0, _, _, '[The reasoner ran 1 check'), \+ sub_atom(TM, _, _, _, 'ASKED'),
        sub_atom(TM, _, _, _, 'Done.')
    ->  MW = told ; MW = TM ),
    proc_stop(SPidM),
    unsetenv('CODING_ENDPOINT_QUOTE_ROOT'),
    check('a check that only misquotes its reference is told in the head, and the backend is not asked again',
          SM-MW, claims(1, 1, 0, 1)-told),
    %% a check that fails, with closing rules open: one question for both
    format(atom(Ch), 'cd ''~w'' && mkdir -p lib && echo x > lib/x.cicili', [D]),
    proc_run(Ch, 60000, _, _),
    setenv('CODING_ENDPOINT_REPO', D),
    ep_closing_reset,
    continue_reply('Done.\n\n```check\nclaim(''one is two'').\ncheck :- 1 =:= 2.\n```', [], stop, Fails),
    claims_reply_atom('FIXED.', AnsF),
    closing_server(AnsF, SPidF),
    ep_claims_reset,
    FReq = request(post, '/v1/chat/completions', [], http(1, 1), ['x-opencode-session'-ses_economy_3], []),
    ep_claims_reply(FReq, CBody, python, false, reasoning, 0, 3, 200, Fails, RF),
    ep_reply_text(RF, TF),
    (   sub_atom(TF, 0, _, _, '[The reasoner ran 1 check'),
        sub_atom(TF, _, _, _, '[The reasoner read the repository''s closing rules'),
        sub_atom(TF, _, _, 0, 'FIXED.')
    ->  FW = joined ; FW = TF ),
    ( proc_wait(SPidF, 10000, EF) -> true ; proc_stop(SPidF), EF = stopped ),
    continue_reply('All done.', [], stop, Final),
    ep_closing_reply(FReq, CBody, python, false, 3, 200, Final, RAfter),
    unsetenv('CODING_ENDPOINT_REPO'),
    check('a check that fails with closing rules open: one question for both, its reply headed by both; the closing check asks nothing more that turn',
          FW-EF-RAfter, joined-0-Final),
    %% (2.94.0) a last reply that names each open rule is not asked again
    setenv('CODING_ENDPOINT_REPO', D),
    claims_reply_atom('ASKED', AnsN),
    closing_server(AnsN, SPidN),
    continue_reply('Done. COMPAT.md, CLAUDE.md, STATUS.md and test/files/ do not apply; cocolog.cicili is bumped.', [], stop, Named),
    NReq = request(post, '/v1/chat/completions', [], http(1, 1), ['x-opencode-session'-ses_economy_4], []),
    ep_closing_reset,
    ep_closing_reply(NReq, CBody, python, false, 3, 200, Named, RN),
    ep_reply_text(RN, TN),
    (   sub_atom(TN, 0, _, _, '[The reasoner read the repository''s closing rules'),
        sub_atom(TN, _, _, 0, 'cocolog.cicili is bumped.'), \+ sub_atom(TN, _, _, _, 'ASKED')
    ->  NW = told ; NW = TN ),
    proc_stop(SPidN),
    unsetenv('CODING_ENDPOINT_REPO'),
    check('a last reply that names the file of each open rule gets the head, and the backend is not asked', NW, told),
    ep_request_cost(1000000, 600000, 300000, 100000, 1000, Cost),
    check('a request''s cost: plain input at the input price, reads at the read price, five minutes'' writes at 1.25 times and an hour''s at twice the input price, output at its price',
          Cost, 2.34),
    ep_cache_writes_reset,
    ep_anthropic_usage([usage-json([input_tokens-10, output_tokens-5, cache_read_input_tokens-100,
                                    cache_creation_input_tokens-40,
                                    cache_creation-json([ephemeral_5m_input_tokens-30, ephemeral_1h_input_tokens-10])])], UJ),
    ep_cache_writes(WW),
    check('an Anthropic reply''s cache writes are counted, an hour''s apart', WW-UJ,
          w(40, 10)-json([prompt_tokens-150, completion_tokens-5, total_tokens-155, prompt_cache_hit_tokens-100,
                          completion_tokens_details-json([reasoning_tokens-0])])),
    unsetenv('CODING_ENDPOINT_INSTRUCTIONS'),
    ep_instructions_mode(DefMode),
    check('the instruction files are digested by default (2.94.0)', DefMode, off),
    forall(member(V, ['CODING_ENDPOINT_BACKEND', 'CODING_ENDPOINT_KEY_ENV']), unsetenv(V)),
    format(atom(Clean), 'rm -rf ''~w''', [D]),
    proc_run(Clean, 60000, _, _),
    !.

%% 2.101.0: the review the loop makes of its own work (coding/repo/
%% review.pl, c_forms.pl) over a compiler with faults put in: clang behind
%% a script that refuses a lambda and reads a namespace's object beside a
%% local of its name as the local
test_review :-
    p_review_forms,
    os_pid(Pid), format(atom(D), '/tmp/ep_review_test_~w', [Pid]),
    ( proc_run('command -v clang++ && command -v xargs && command -v git', 10000, _, 0) -> p_review_tree(D) ; format("  SKIP the review's run: no clang++, xargs or git~n") ),
    p_review_turn,
    !.

p_review_forms :-
    c_program('namespace n { int t = 3; }\nint main() { int k = 1; k += n::t; // x\n return k > 1 ? 0 : 1; }', Ns),
    c_text(Ns, T), check('a program cut into tokens and set again', T, 'namespace n { int t = 3; }\nint main() { int k = 1; k += n::t; return k > 1 ? 0 : 1; }\n'),
    c_names(Ns, Names), check('its own names', Names, [n, t, k]),
    findall(R-N, ( c_rule(R), findall(x, c_form(R, cpp, Ns, _, _), Xs), length(Xs, N) ), RNs),
    ( forall(( member(R1-N1, RNs), \+ memberchk(R1, [space, hoist, named]) ), N1 > 0) -> A1 = each ; A1 = RNs ), check('each rule makes forms of it (nothing here stands at file scope beside a namespace, no type in an expression, no call)', A1, each),
    c_program('int f(int); int main() { return f(sizeof(enum { A = 4 }) + A); }', Nh), findall(Hw, c_form(hoist, cpp, Nh, Hw, _), Hs), findall(Nt, ( c_form(named, cpp, Nh, _, Nv), c_text(Nv, Nt) ), Nts),
    check('a type in an expression defined before it', Hs, ['`enum h_ { A = 4 };` is defined before it is used']),
    ( memberchk('int f(int);\nint main() { auto v_ = sizeof(enum { A = 4 }) + A; return f(v_); }\n', Nts) -> A9 = there ; A9 = Nts ), check('an argument is a variable''s value first', A9, there),
    findall(X, ( c_form(collide, cpp, Ns, _, V), c_text(V, X) ), Cs),
    ( memberchk('namespace n { int t = 3; }\nint main() { int t = 1; t += n::t; return t > 1 ? 0 : 1; }\n', Cs) -> A2 = there ; A2 = Cs ),
    check('the local under the namespace''s name', A2, there),
    findall(X, ( c_form(alias, cpp, Ns, _, V2), c_text(V2, X) ), As), check('an alias', As, ['namespace n { int t = 3; }\nnamespace z_ = n;\nint main() { int k = 1; k += z_::t; return k > 1 ? 0 : 1; }\n']),
    c_program('struct { struct { int a; int f() { return a; } } in; int g() { return 1; } } nest = {{44}};\nint main() { return nest.in.f() - 44; }', N2),
    findall(X, ( c_form(without, cpp, N2, _, V3), c_text(V3, X) ), Ws),
    ( memberchk('struct { struct { int a; int f() { return a; } } in; } nest = { { 44 } };\nint main() { return nest.in.f() - 44; }\n', Ws) -> A3 = there ; A3 = Ws ),
    check('a member taken out', A3, there),
    c_merge(Ns, N2, M), c_text(M, MT), check('two programs as one', MT, 'namespace n { int t = 3; }\nstruct { struct { int a; int f() { return a; } } in; int g() { return 1; } } nest = { { 44 } };\nint main_b_() { return nest.in.f() - 44; }\nint main() { int k = 1; k += n::t; main_b_(); return k > 1 ? 0 : 1; }\n'),
    findall(L-Y, ( review_told('It says `n::t`; `namespace n { int t = 3; } int main() { printf("%d", n::t); }` prints 3, and `int main(void) { return 0; }`.', L, Z), c_text(Z, Y) ), Ps),
    check('the programs a text gives, printf declared', Ps, [cpp-'extern "C" int printf(const char *, ...);\nnamespace n { int t = 3; }\nint main() { printf("%d", n::t); }\n', c-'int main(void) { return 0; }\n']),
    review_plain('not lowered yet: no_member(f,base(1))', M1), review_plain('no member named \'d\' in \'TU2\'', M2), check('a message is told once, whatever it names', M1-M2, 'not lowered yet: no_member'-'no member named ? in ?').

p_review_tree(D) :-
    format(atom(Mk), 'rm -rf ''~w'' && mkdir -p ''~w/bin'' ''~w/library'' ''~w/module'' ''~w/test'' && cd ''~w'' && git init -q', [D, D, D, D, D, D]), proc_run(Mk, 60000, _, 0),
    p_review_write(D, 'bin/fake', ['#!/bin/sh', '# clang with the faults of the file beside it', 'C=$1; shift; R=$(cd "$(dirname "$0")/.." && pwd); [ "$1" != --version ] || { echo fake 1; exit 0; }',
        'e=0; for a; do case $a in (*.c|*.cpp) if grep -q "\\[&\\]" "$a" && grep -q lambda "$R/library/faults"; then echo "$a:1: error: a lambda is not lowered yet"; e=1; fi;; esac; done',
        'T=$(mktemp -d); n=0; for a; do shift; case $a in (*.c|*.cpp) if grep -q "\\[&\\]" "$a" && grep -q lambda "$R/library/faults"; then continue; fi; b=$T/$(basename "$a"); if grep -q hidden "$R/library/faults" && grep -q " t = 1" "$a"; then sed "s/n::t/t/g" "$a" > "$b"; else cp "$a" "$b"; fi; set -- "$@" "$b"; n=1;; (*) set -- "$@" "$a";; esac; done',
        '[ $n = 0 ] || $C -I. "$@" || e=1; rm -rf "$T"; exit $e']),
    p_review_write(D, 'bin/cicilang', ['#!/bin/sh', 'exec sh "$(dirname "$0")/fake" clang "$@"']), p_review_write(D, 'bin/cicilang++', ['#!/bin/sh', 'exec sh "$(dirname "$0")/fake" clang++ "$@"']),
    p_review_write(D, 'library/ccl_driver.pl', ['%']), p_review_write(D, 'library/x.so', ['x']), p_review_write(D, 'library/faults', [lambda]), p_review_write(D, 'module/m', [m]),
    p_review_write(D, 'test/quick.sh', ['echo GREEN']), p_review_write(D, 'test/broken.sh', ['echo "ok a"; echo "FAIL b is stale"; exit 1']), p_review_write(D, 'CLAUDE.md', ['Run `sh test/quick.sh`, `test/broken.sh` and test/none.sh.']),
    format(atom(Cm), 'cd ''~w'' && chmod +x bin/* && git add -A && git -c user.name=t -c user.email=t@t commit -q -m base', [D]), proc_run(Cm, 60000, _, 0),
    p_review_write(D, 'library/faults', [lambda, hidden]),
    p_review_write(D, 'test/a.cpp', ['extern "C" int printf(const char *, ...);', 'namespace n { int t = 3; }', 'int main() { int k = 1; printf("%d %d\\n", k, n::t); }']),
    unsetenv('LLVM'), format(atom(W), '~w/w', [D]),
    review([repo(D), base('HEAD'), seconds(14), jobs(3), work(W), text('do it')], review(Cs, Gs, Fs)),
    findall(G-V, member(gate(G, V, _, _), Gs), GVs), check('the quick gates the instructions name', GVs, ['test/broken.sh'-red, 'test/quick.sh'-green]),
    ( memberchk(ok-NOk, Cs), NOk > 10 -> A1 = many ; A1 = Cs ), check('forms that are right are counted', A1, many),
    findall(K, member(f(K, _, _, _, _), Fs), Ks), sort(Ks, KS), check('what the change broke, and what was refused before it', KS, [broken, refused]),
    ( member(f(broken, try(_, _, _, _, _, _, BT), _, _, _), Fs) -> true ; BT = none ),
    atom_length(BT, BL), ( BL < 150, sub_atom(BT, _, _, _, 'n::t') -> A2 = small ; A2 = BT ), check('the broken program is made small', A2, small),
    review_text(review(Cs, Gs, Fs), Txt),
    ( sub_atom(Txt, _, _, _, 'BROKEN BY THE CHANGE'), sub_atom(Txt, _, _, _, 'REFUSED, before the change too'), sub_atom(Txt, _, _, _, 'RED: `sh test/broken.sh`'), sub_atom(Txt, _, _, _, 'FAIL b is stale') -> A3 = told ; A3 = Txt ), check('and told', A3, told),
    p_review_write(D, 'library/faults', [none]),
    review([repo(D), base('HEAD'), seconds(6), jobs(3), work(W), gates(false)], R2), review_text(R2, Txt2),
    ( sub_atom(Txt2, _, _, _, 'No finding.') -> A4 = none ; A4 = Txt2 ), check('mended: no finding', A4, none),
    format(atom(Rm), 'rm -rf ''~w''', [D]), proc_run(Rm, 60000, _, _).

p_review_write(D, F, Ls) :- atomic_list_concat(Ls, '\n', A0), atom_concat(A0, '\n', A), atom_codes(A, Cs), atomic_list_concat([D, '/', F], P), write_file_from_codes(P, Cs).

%% the turn: the reply that ends it is the review's call, the clean result
%% ends it with no backend, a finding goes to the agent with what to do
p_review_turn :-
    ep_review_reset,
    json_codes(json([choices-[json([index-0, message-json([role-assistant, content-'It is done.']), finish_reason-stop])]]), R0),
    ep_review_with_call(R0, json([id-ep_review_7, type-function, function-json([name-shell, arguments-'{}'])]), R1),
    ( ep_reply_final(R1) -> F1 = final ; F1 = goes_on ), ep_reply_text(R1, T1), ep_reply_finish(R1, Fi), check('the review''s call at a reply''s end', F1-T1-Fi, goes_on-'It is done.'-tool_calls),
    assertz(ep_review_round(k, 1)), assertz(ep_review_open(ep_review_7, k, 'It is done.')),
    Clean = 'THE REVIEW: 3 programs of the task and the change, 90 forms of them and beside them that the reference takes, 90 right.\ngreen: `sh a` (3 s)\nNo finding.\n',
    B1 = json([messages-[json([role-user, content-x]), json([role-tool, tool_call_id-ep_review_7, content-Clean])]]),
    ( ep_review_result(B1, W1) -> ep_review_end(W1, m, E1), ep_reply_text(E1, X1) ; X1 = none ), atomic_list_concat(['It is done.\n\n---\n', Clean], Want1), check('nothing found: the turn ends with the agent''s own words, no backend asked', X1, Want1),
    Found = 'THE REVIEW: 3 programs of the task and the change, 90 forms of them and beside them that the reference takes, 89 right.\n\n1. WRONG WITH NO WORD (C; from a)\nint main() { }\n',
    M2 = json([role-tool, tool_call_id-ep_review_7, content-Found]), B2 = json([messages-[M2]]),
    ( ep_review_result(B2, W2) -> true ; W2 = agent ), check('a finding with a round left goes to the agent', W2, agent),
    ep_review_told([M2, json([role-tool, tool_call_id-c1, content-'THE REVIEW: no'])], [json(P2), O2]), memberchk(content-C2, P2),
    ( atom_concat(Found, Y, C2), sub_atom(Y, _, _, _, 'you did not call it') -> A2 = asked ; A2 = C2 ), check('with what to do, after the review''s own result alone', A2-O2, asked-json([role-tool, tool_call_id-c1, content-'THE REVIEW: no'])),
    retractall(ep_review_round(_, _)), assertz(ep_review_round(k, 2)),
    ( ep_review_result(B2, last(_, _)) -> A3 = last ; A3 = other ), check('with none left it is told to the user', A3, last),
    ( ep_review_result(json([messages-[json([role-tool, tool_call_id-ep_review_7, content-'sh: 1: no such file'])]]), W4) -> ep_review_end(W4, m, E4), ep_reply_text(E4, X4) ; X4 = none ),
    check('a review that could not run ends the turn and says so', X4, 'It is done.\n\n---\nThe reasoner\'s review of this change could not run: sh: 1: no such file'),
    ep_status_said(Found, S1), check('the status names what it found', S1, '1 findings, 0 gates red'),
    ep_review_reset.

%% 2.102.0: the loop mends a translator by itself (coding/repo/mend.pl): what a rule's code does to a program, the form
%% of a translator's words from its own list, a rule's clause in another translator's words, and the whole of it on the
%% small translator in coding/repo/toy
test_mend :-
    p_mend_rules, p_mend_words,
    os_pid(Pid), format(atom(D), '/tmp/ep_mend_test_~w', [Pid]),
    ( proc_run('command -v clang++ && command -v xargs', 10000, _, 0) -> format(atom(Mp), 'mkdir -p ''~w''', [D]), proc_run(Mp, 10000, _, 0), p_mend_proof(D), p_mend_toy(D) ; format("  SKIP the loop on the small translator: no clang++ or xargs~n") ), !.

p_mend_rules :-
    sw_names_all(Ns), sp_ready([apart:2, apart:3, using:2, using:3, bare:2, defined:1, defined:2|Ns]),
    forall(member(R/L-A-B, [
        typedef/'an unnamed struct'-'typedef struct { int a; } T;\nint main() { T t; return 0; }\n'-'struct T { int a; };\nint main() { T t; return 0; }\n',
        typedef/'two names'-'typedef struct { int a; } T, * P;\n'-'struct T { int a; };\ntypedef T * P;\n',
        typedef/'a named class'-'typedef struct S { int f() { return 1; } } T;\n'-'struct S { int f() { return 1; } };\ntypedef S T;\n',
        (apart:2)/'a path beside a local'-'namespace n { int t = 3; }\nint main() { int t = 1; return n::t + t; }\n'-'namespace n { int t = 3; }\nint main() { int t__1 = 1; return n::t + t__1; }\n',
        apart/'no path, no change'-'int t;\nint main() { int t = 1; return t; }\n'-'int t;\nint main() { int t = 1; return t; }\n',
        (apart:2)/'a for'-'namespace n { int i = 3; }\nint main() { for (int i = 0; i < n::i; i++); return 0; }\n'-'namespace n { int i = 3; }\nint main() { for (int i__1 = 0; i__1 < n::i; i__1++); return 0; }\n',
        (apart:2)/'a parameter'-'namespace n { int t = 3; }\nint f(int t) { return n::t + t; }\n'-'namespace n { int t = 3; }\nint f(int t__1) { return n::t + t__1; }\n',
        (apart:2)/'a using in a block inside brings another'-'namespace n { int t = 3; }\nint main() { int t = 1; { using n::t; t++; } return t; }\n'-'namespace n { int t = 3; }\nint main() { int t__1 = 1; { using n::t; t++; } return t__1; }\n',
        (apart:2)/'an enumerator that its enumeration names, no change'-'enum E { A = 1 };\nint main() { enum F { A = 5 }; return F::A + ::A; }\n'-'enum E { A = 1 };\nint main() { enum F { A = 5 }; return F::A + ::A; }\n',
        (apart:2)/'a path that names nothing, no change'-'namespace n { int v = 2; }\nint main() { int & v = ::v; return v; }\n'-'namespace n { int v = 2; }\nint main() { int & v = ::v; return v; }\n',
        (apart:2)/'... nor in its namespace, no change'-'namespace n { int w = 2; }\nint main() { int v = 1; return v + n::v; }\n'-'namespace n { int w = 2; }\nint main() { int v = 1; return v + n::v; }\n',
        (apart:2)/'a name of an extern "C"'-'extern "C" { int t; }\nint main() { int t = 1; return ::t + t; }\n'-'extern "C" { int t; }\nint main() { int t__1 = 1; return ::t + t__1; }\n',
        (apart:2)/'... and one of an unnamed namespace, by a path of its own'-'namespace { int t; }\nnamespace m { inline namespace k { int s; } }\nint main() { int t = 1; int s = 2; return ::t + t + m::s + s; }\n'-'namespace { int t; }\nnamespace m { inline namespace k { int s; } }\nint main() { int t__1 = 1; int s__2 = 2; return ::t + t__1 + m::s + s__2; }\n',
        enum_apart/'a block''s enumeration'-'enum E { A = 1 };\nint main() { enum E { A = 7 }; return A; }\n'-'enum E { A = 1 };\nint main() { enum E__2 { A__1 = 7 }; return A__1; }\n',
        enum_apart/'an object has the name too, no change'-'int main() { int s = 0; { enum s { A = 1 }; s += sizeof(enum s); } return s; }\n'-'int main() { int s = 0; { enum s { A = 1 }; s += sizeof(enum s); } return s; }\n',
        hoist/'a type in sizeof'-'int main() { int s = sizeof(enum E { C = 9 }) + C; return s; }\n'-'int main() { enum E { C = 9 }; int s = sizeof(enum E) + C; return s; }\n',
        object/'an unnamed union, a struct in it'-'static union { int m; struct { int a; }; };\nint f() { int m = 1; return m + a; }\nint g() { return m; }\n'-'static union { int m; struct { int a; } s__2; } u__1;\nint f() { int m = 1; return m + u__1.s__2.a; }\nint g() { return u__1.m; }\n',
        object/'through its namespace'-'namespace n { static union { int x; }; }\nint f() { return n::x; }\n'-'namespace n { static union { int x; } u__1; }\nint f() { return n::u__1.x; }\n',
        object/'one that a lambda captures is no program, no change'-'int main() { union { int i; unsigned u; }; i = 5; auto f = [=] { return i + 1; }; return f(); }\n'-'int main() { union { int i; unsigned u; }; i = 5; auto f = [=] { return i + 1; }; return f(); }\n',
        object/'one of the file without static is none, no change'-'union { int a; };\nint main() { return a; }\n'-'union { int a; };\nint main() { return a; }\n',
        (apart:3)/'a word of the compiler''s own is no name, no change'-'int g __attribute__((unused));\nint main() { static int s __attribute__((used)) = 1; return s; }\n'-'int g __attribute__((unused));\nint main() { static int s __attribute__((used)) = 1; return s; }\n',
        (apart:3)/'an object of its type''s name, no change'-'struct T { int a; };\nint main() { T T; T.a = 0; return T.a; }\n'-'struct T { int a; };\nint main() { T T; T.a = 0; return T.a; }\n',
        (apart:3)/'a template''s argument is no object'-'struct S { int a; };\nint main() { P < const S, int > p; int a = 1; return a; }\n'-'struct S { int a; };\nint main() { P < const S, int > p; int a = 1; return a; }\n',
        class/'a class with no name in a body'-'int main() { struct { int a; int f() { return a; } } o = { 1 }; return o.f(); }\n'-'int main() { struct t__1 { int a; int f() { return a; } }; struct t__1 o = { 1 }; return o.f(); }\n',
        class/'... and one of the file, whose name no other unit sees'-'struct { int a; int f() { return a; } } o = { 1 };\n'-'namespace { struct t__1 { int a; int f() { return a; } }; }\nstruct t__1 o = { 1 };\n',
        tag/'in a function that other units may have too, no change'-'inline int f() { struct { int a; } o = { 1 }; return o.a; }\n'-'inline int f() { struct { int a; } o = { 1 }; return o.a; }\n',
        tag/'... in a member of a named class'-'struct S { int f() { struct { int a; } o = { 1 }; return o.a; } };\n'-'struct S { int f() { struct { int a; } o = { 1 }; return o.a; } };\n',
        tag/'in any other body'-'int f() { struct { int a; } o = { 1 }; return o.a; }\n'-'int f() { struct t__1 { int a; } o = { 1 }; return o.a; }\n',
        (apart:2)/'a static object of a function that other units may have too, no change'-'namespace n { int t = 3; }\ninline int f() { static int t = 1; return n::t + t; }\n'-'namespace n { int t = 3; }\ninline int f() { static int t = 1; return n::t + t; }\n',
        (apart:2)/'... any other of its objects'-'namespace n { int t = 3; }\ninline int f() { int t = 1; return n::t + t; }\n'-'namespace n { int t = 3; }\ninline int f() { int t__1 = 1; return n::t + t__1; }\n',
        range/'rows'-'int g[2][3];\nint main() { int s = 0; for (auto & r : g) for (int e : r) s += e; return s; }\n'-'int g[2][3];\nint main() { int s = 0; for (unsigned long i__1 = 0; i__1 < sizeof g / sizeof * g; ++ i__1) { auto & r = g[i__1]; for (int e : r) s += e; } return s; }\n',
        range/'one dimension, no change'-'int g[2];\nint main() { for (int e : g) return e; }\n'-'int g[2];\nint main() { for (int e : g) return e; }\n',
        block/'a loop''s statement'-'int main() { for (;;) break; return 0; }\n'-'int main() { for (;;) { break; } return 0; }\n',
        arrow/'a member'-'int f(struct S * p) { return p->a; }\n'-'int f(struct S * p) { return (* p).a; }\n',
        arrow/'after a path, no change'-'namespace n { struct S * p; }\nint f() { return n::p->a; }\n'-'namespace n { struct S * p; }\nint f() { return n::p->a; }\n',
        arrow/'after a member, no change'-'struct S { int a; S * p; };\nint f(S s) { return s.p->a; }\n'-'struct S { int a; S * p; };\nint f(S s) { return s.p->a; }\n',
        attribute/'a hint'-'int f() { int x __attribute__((unused)) = 1; return 0; }\n'-'int f() { int x = 1; return 0; }\n',
        unnamed_ns/'a name and a using'-'namespace { int a; }\n'-'namespace n__0 { int a; }\nusing namespace n__0;\n',
        object/'a lambda''s parameter is its own'-'static union { int m; int k; };\nint main() { auto f = [](int m) { return m + k; }; return f(1); }\n'-'static union { int m; int k; } u__1;\nint main() { auto f = [](int m) { return m + u__1.k; }; return f(1); }\n',
        object/'after `::'' too'-'static union { int m; };\nint main() { int m = 1; return m + ::m; }\n'-'static union { int m; } u__1;\nint main() { int m = 1; return m + ::u__1.m; }\n',
        range/'a vector of vectors is no array'-'int main() { V < V < int > > m; m[3][0] = 9; for (auto & r : m) f(r); }\n'-'int main() { V < V < int > > m; m[3][0] = 9; for (auto & r : m) f(r); }\n',
        tag_apart/'an object of its type''s name'-'int main() { enum class s { t = 5 }; int s = 9; return s + (int) s::t; }\n'-'int main() { enum class s__1 { t = 5 }; int s = 9; return s + (int) s__1::t; }\n',
        tag_apart/'a type of the file, whose name other files know, no change'-'struct S { int k; };\nint S = 3;\nint f(struct S * p);\n'-'struct S { int k; };\nint S = 3;\nint f(struct S * p);\n',
        alias/'a namespace with a member of its name'-'namespace n { enum class n { t = 5 }; int v; }\nint main() { return (int) n::n::t + n::v; }\n'-'namespace n { enum class n { t = 5 }; int v; }\nnamespace n__1 = n;\nint main() { return (int) n__1::n::t + n__1::v; }\n',
        using/'a path alone, no change'-'namespace n { int v; }\nint main() { int w = n::v; return w; }\n'-'namespace n { int v; }\nint main() { int w = n::v; return w; }\n',
        (using:3)/'a path in a block'-'namespace n { int v; }\nint main() { int w = n::v; return w; }\n'-'namespace n { int v; }\nint main() { using n::v; int w = v; return w; }\n',
        (using:3)/'not inside the braces of a value'-'namespace n { int v; }\nint main() { int w { n::v }; auto f = [](int a) -> int { return n::v + a; }; return f(w); }\n'-'namespace n { int v; }\nint main() { using n::v; int w { v }; auto f = [](int a)->int { return v + a; }; return f(w); }\n',
        (using:3)/'not beside a local of the name'-'namespace n { int v; }\nint main() { int v = 1; return n::v; }\n'-'namespace n { int v; }\nint main() { int v = 1; return n::v; }\n',
        (using:2)/'what a decltype asks'-'namespace n { int v; }\nint main() { decltype(n::v) w = 2; return w; }\n'-'namespace n { int v; }\nint main() { using n::v; decltype(v) w = 2; return w; }\n',
        (using:2)/'a path that begins at a decltype is not the file''s, no change'-'struct S { using e = int; } s;\nint main() { decltype(s)::e x = 3; return x; }\n'-'struct S { using e = int; } s;\nint main() { decltype(s) ::e x = 3; return x; }\n',
        (using:2)/'... beside one that is'-'typedef int e;\nstruct S { using e = int; } s;\nint main() { decltype(s)::e x = sizeof(decltype(::e())); return x; }\n'-'typedef int e;\nstruct S { using e = int; } s;\nint main() { using ::e; decltype(s) ::e x = sizeof(decltype(e())); return x; }\n',
        (using:3)/'a directive in a block inside, no change'-'namespace c { namespace d { int q; } }\nint main() { { using namespace c::d; q = 1; } return 0; }\n'-'namespace c { namespace d { int q; } }\nint main() { { using namespace c::d; q = 1; } return 0; }\n',
        defined/'two objects after one class'-'struct T { int a; } a = { 1 }, * p = & a;\n'-'struct T { int a; };\nT a = { 1 }, * p = & a;\n',
        defined/'an object of its class''s name'-'struct T { int a; } T = { 1 };\n'-'struct T { int a; };\nstruct T T = { 1 };\n',
        defined/'with what stands before it'-'static const struct B { int a; } b;\n'-'struct B { int a; };\nstatic const B b;\n',
        (defined:2)/'a class whose own `;'' is missing is no class with objects, no change'-'struct S { int a; }\nint main() { return 0; }\n'-'struct S { int a; } int main() { return 0; }\n',
        (defined:2)/'... nor before another object'-'struct S { int a; }\nS s;\n'-'struct S { int a; } S s;\n',
        (defined:1)/'a member of a class that is only declared, no change'-'struct I;\nunion U { int a; I i; } u;\n'-'struct I;\nunion U { int a; I i; } u;\n',
        (defined:1)/'... and one that is defined later'-'struct I;\nstruct I { int b; };\nunion U { int a; I i; } u;\n'-'struct I;\nstruct I { int b; };\nunion U { int a; I i; };\nU u;\n',
        (defined:2)/'a class with one name for an object and a function, no change'-'struct A { int a; int a() { return 1; } } x;\n'-'struct A { int a; int a() { return 1; } } x;\n',
        (defined:2)/'... in a class inside it too'-'struct A { struct B { int a; int a(); } in; } x;\n'-'struct A { struct B { int a; int a(); } in; } x;\n',
        (defined:2)/'... functions of one name are right'-'struct A { int a(); int a(int); } x;\n'-'struct A { int a(); int a(int); };\nA x;\n',
        defined/'inside a class, no change'-'struct A { static const struct B { int a; } b; };\n'-'struct A { static const struct B { int a; } b; };\n',
        tag/'a program that asks how a type is spelled, no change'-'struct { int a; } b;\nint main() { return puts(typeid(b).name()); }\n'-'struct { int a; } b;\nint main() { return puts(typeid(b).name()); }\n',
        using/'only the unit that needs it'-'namespace n { int v; }\nint main() { int a = n::v; int * w = & n::v; return n::v + * w; }\n'-'namespace n { int v; }\nint main() { int a = n::v; using n::v; int * w = & v; return n::v + * w; }\n',
        defined/'a typedef, no change'-'typedef struct T { int a; } U;\n'-'typedef struct T { int a; } U;\n',
        function/'a class with none around one that has'-'struct A { struct B { int f() { return 1; } }; B b; };\n'-'struct A { static void f__1(); struct B { int f() { return 1; } }; B b; };\n',
        function/'one that has, no change'-'struct A { A(); struct B { int f() { return 1; } }; B b; };\n'-'struct A { A(); struct B { int f() { return 1; } }; B b; };\n',
        key/'a name after its enumeration'-'int main() { enum F { A = 2 }; F e = A; const F * p = & e; return sizeof(F) + (int) (F) 1 + F::A + F(1); }\n'-'int main() { enum F { A = 2 }; enum F e = A; const enum F * p = & e; return sizeof(enum F) + (int)(enum F) 1 + F::A + F(1); }\n',
        key/'a scoped one'-'int main() { enum class F { A = 2 }; F e = F::A; return (int) e; }\n'-'int main() { enum class F { A = 2 }; enum F e = F::A; return (int) e; }\n',
        key/'an object has the name too, no change'-'int main() { enum F { A = 2 }; { int F = 3; f(1, F); } return 0; }\n'-'int main() { enum F { A = 2 }; { int F = 3; f(1, F); } return 0; }\n',
        key/'an enumerator has the name too and hides the type, no change'-'int main() { enum A { A = 2 }; A e = A; return e; }\n'-'int main() { enum A { A = 2 }; A e = A; return e; }\n',
        bare/'an address of the file''s'-'int v;\nint main() { int * p = & ::v; return * p + v; }\n'-'int v;\nint main() { int * p = & v; return * p + v; }\n',
        (bare:2)/'an index'-'int t[3];\nint f(int i) { return ::t[i]; }\n'-'int t[3];\nint f(int i) { return t[i]; }\n',
        bare/'a name that only a namespace has, no change'-'namespace n { int v; int * f() { return & ::v; } }\n'-'namespace n { int v; int * f() { return & ::v; } }\n',
        (using:3)/'a path to what its namespace does not have, no change'-'namespace n { int w; }\nint main() { int a = n::v; return a; }\n'-'namespace n { int w; }\nint main() { int a = n::v; return a; }\n',
        (bare:2)/'the statement declares the name, no change'-'int d;\nint main() { decltype((::d)) d = ::d; return d; }\n'-'int d;\nint main() { decltype((::d)) d = ::d; return d; }\n',
        (bare:2)/'a parameter has the name, no change'-'int t[3];\nint f(int t) { return ::t[t]; }\n'-'int t[3];\nint f(int t) { return ::t[t]; }\n',
        ref_init/'in ( )'-'namespace n { int v; }\nint main() { int & w(n::v); return w; }\n'-'namespace n { int v; }\nint main() { int & w = n::v; return w; }\n',
        ref_init/'a function is none'-'struct S { };\nint & w(S);\n'-'struct S { };\nint & w(S);\n',
        value/'an enumerator'-'enum { t = 11 };\nint main() { const auto & r = t; return r; }\n'-'enum { t = 11 };\nint main() { const auto r = t; return r; }\n'
        ]), ( sp_prefix(R, Rp), atomic_list_concat(['$', Rp, fresh], G), nb_setval(G, 0), ( sp_said(R, A, X0), sp_words(A, _, Xw), sp_pass(R, Xw, Xv), ( ground(Xv) -> X = X0 ; X = 'a word with no line' ) -> true ; X = none ), format(atom(Nm), 'the rule ~w: ~w', [R, L]), check(Nm, X, B) )),
    %% a rule with a part for each language: in C a type's name is in no symbol
    nb_setval('$sp_tag_apart_1_fresh', 0), sp_words('struct S { int k; };\nint S = 3;\nint f(struct S * p);\n', Pr8, Ws8), ( sp_pass(tag_apart, c, Ws8, Vs8), sp_text(Pr8, Vs8, T8) -> true ; T8 = none ),
    check('the rule tag_apart: ... in C it may have another', T8, 'struct S__1 { int k; };\nint S = 3;\nint f(struct S__1 * p);\n'),
    %% two rules in one pass, where the second has its place only when the first has made it
    sp_rep(Rp2), sw_code([apart:2, bare:2], all, Rp2, both_, [pass/2], Cs2), forall(member(c(_, C2, _), Cs2), assertz(C2)), nb_setval('$both_fresh', 0),
    P2 = 'int i[3];\nint f(int i) { return ::i[i]; }\n', sp_words(P2, Pr2, Ws2), nb_setval('$sp_lang', cpp), ( both_pass(Ws2, Vs2), sp_text(Pr2, Vs2, T2) -> true ; T2 = none ),
    check('a rule takes the place that another has made', T2, 'int i[3];\nint f(int i__1) { return i[i__1]; }\n'),
    mend_less([apart:2, tag:1, value:1], [apart:2, tag:1], Less), check('a rule that loses a program goes back to its narrower condition, or out', Less, [apart:1, value:1]),
    sw_names_all(As), ( member(N1, As), sw_why(N1, []) -> W1 = N1 ; W1 = none ), check('each rule has its reason in the language''s words', W1, none).

%% a rule is a claim, and the reference says whether it holds: one that is right, and one that is wrong on purpose
p_mend_proof(D) :-
    sw_data(Ts), nb_setval('$sw_data', [t(same(plus_minus, [c, cpp], tail, ['+', r(R)], ['-', r(R)], [], 'a sum is a difference'), ['R' = R]), t(same(static_gone, [c, cpp], tail, [static, r(R)], [r(R)], [], 'a static function is any other'), ['R' = R]), t(same(int_gone, [c, cpp], tail, [int, int, r(R)], [int, r(R)], [], 'a type said twice is that type'), ['R' = R]),
        t(same(type_gone, [cpp], scope([file], _, Us, Us1), [r(U)], [r(U1)], [defines(U, T), memberchk(T, ['S']), other(T, M), retag([U|Us], T, M, [U1|Us1])], 'a type may have any name'), ['Us' = Us, 'Us1' = Us1, 'U' = U, 'U1' = U1, 'T' = T, 'M' = M])|Ts]),
    format(atom(W), '~w/proof', [D]),
    same_prove([hoist, plus_minus, static_gone, int_gone, type_gone], [p(seven, cpp, [], D, 'struct S { int k; };\nint main() { S s = { 4 }; return s.k - 4; }\n'), p(five, c, [], D, 'int int main(void) { return 0; }\n'), p(six, c, [], D, 'int main(void) { int s = sizeof(enum E { C = 9 }) + D; return s; }\n'), p(four, c, [], D, 'static int g(void) { return 3; }\nint main(void) { return g() - 3; }\n'), p(one, c, [], D, 'int main(void) { int s = sizeof(enum E { C = 9 }) + C; return s - 13; }\n'), p(two, c, [], D, 'int main(void) { return 0 + 0; }\n'), p(three, c, [], D, 'int main(void) { return __LINE__ + 1; }\n')], [work(W), jobs(2), ref(clang, 'clang++')], Prs),
    %% ... and what the rules together make of the repository's own programs, where the translator's door would hide it
    format(atom(Ba), '~w/texts', [D]), format(atom(Fx), '~w/x.cpp', [Ba]), make_directory(Ba), atom_codes('int main() { return 3 + 3; }\n', Xc), write_file_from_codes(Fx, Xc), nb_setval('$md', md(D, Ba, target(cc(none, none), ref(clang, 'clang++'), none), 2)), nb_setval('$md_n', 500), nb_setval('$md_proved', 0),
    ( sp_ready([hoist:1, plus_minus:1]), mend_texts([hoist:1, plus_minus:1], [l('x.cpp', [], cpp, [plus_minus])], Out7) -> true ; Out7 = none ), check('a rule that is wrong in a program of the repository is found by its text, whatever the translator says of it', Out7, [plus_minus:1]),
    nb_setval('$sw_data', Ts), findall(pr(N, S, K, Bs), ( member(proof(N, S, K, Bad), Prs), findall(Id-V, member(bad(Id, V, _), Bad), Bs) ), Got),
    check('a rule is proved by the reference, a wrong one is found; one whose program answers the same is wrong where another file sees it, by a type''s name too, or where the language refuses the program', Got,
          [pr(hoist, 2, 0, []), pr(plus_minus, 2, 0, [one-differs]), pr(static_gone, 0, 0, [four-outside]), pr(int_gone, 0, 0, [five-accepted]), pr(type_gone, 1, 0, [(seven-seen)-outside])]).

p_mend_words :-
    mend_lined('int a = 3;\nn::t += b;', Ws),
    ( pipeline_rep([w(1, int, key), w(1, a, word), w(1, '=', sign), w(1, 3, number), w(1, ';', sign), w(2, n, word), w(2, ':', sign), w(2, ':', sign), w(2, t, word), w(2, '+=', sign), w(2, b, word), w(2, ';', sign)], Ws, R1) -> true ; R1 = none ),
    check('a translator''s words, by its own list: the line, the word, the kind, `::'' as two', R1, tok(w, 3, 2, 3, 1, [keyword-key, mark-sign, name-word, number-number], ['::'-':'])),
    ( pipeline_rep([t(a), t('=')], Ws, R2) -> true ; R2 = none ), check('another program''s list is not this one''s', R2, none),
    sw_code([attribute, typedef], all, R1-lang(cpp), zz_, [pass/2], Cs),
    findall(c(PI, C1, Vs), ( member(c(PI, C1, Vs), Cs), PI == zz_tail/3 ), Ts), sw_text(Ts, TCs), atom_codes(T, TCs), atomic_list_concat([L1, L2|_], '\n', T),
    check('a rule''s clause in that translator''s words', L1, 'zz_tail(typedef, [w(L, typedef, key), w(_, K, key), B, w(_, T, word), w(_, \';\', sign)|R], [w(L, K, key), w(L, T, word), B, w(L, \';\', sign)|R]) :-'),
    check('with its conditions', L2, '    lang(cpp), memberchk(K, [struct, union, class, enum]), B = g(w(_, \'{\', sign), _, _), zz_no_name_in(B, T).'),
    ( member(c(zz_nodes/5, (zz_nodes([w(_, ':', _), w(_, ':', _)|_], _, [w(_, '::', _)|_], _, _) :- _), _), Cs) -> A3 = joined ; A3 = apart ), check('two marks are one in its tree', A3, joined).

p_mend_toy(D) :-
    format(atom(Mk), 'mkdir -p ''~w/f'' ''~w/w''', [D, D]), proc_run(Mk, 10000, _, 0),
    P1 = 'typedef struct { int a; } T;\nint main() { T t = { 3 }; return t.a - 3; }\n', P2 = 'namespace n { int t = 3; }\nint main() { int t = 1; return n::t - 3; }\n', P3 = 'int main() { return 0; }\n', P9 = 'typedef struct { int a; } * P;\nint main() { return 0; }\n',
    format(atom(Rp), '~w/repo', [D]), format(atom(Hs), 'sh coding/repo/toy/history.sh ''~w''', [Rp]), proc_run(Hs, 20000, _, _),
    current_prolog_flag(executable, Me), setenv('TOY_COCOLOG', Me), unsetenv('COCOLOG'), unsetenv('LLVM'),
    format(atom(Wk), '~w/seek', [D]), ( seek('coding/repo/toy', [work(Wk), jobs(2), seconds(3)], Sk) -> true ; Sk = [] ),
    ( member(p(_, _, _, Skt), Sk), ( sub_atom(Skt, _, _, _, 'n::f(f)') ; sub_atom(Skt, _, _, _, '= 0.5') ) -> Ak = there ; findall(T0, member(p(_, _, _, T0), Sk), Ak) ), check('the loop finds a fault beside the translator''s own programs by itself', Ak, there),
    format(atom(W), '~w/w', [D]), ( mend(Rp, [p(one, cpp, [], P1), p(two, cpp, [], P2), p(three, cpp, [], P3), p(nine, cpp, [], P9)], [work(W), jobs(2)], M) -> true ; M = none ),
    ( M = mended(Fs, Ids, Rs, Plan, Lost, Tree) -> true ; true ),
    check('the faults: two refused, one wrong; what is right is none', Fs, [f(one, refused), f(two, wrong), f(nine, refused)]),
    ( nonvar(Plan), Plan = plan(PI, Arg, _, _, Rep, Own, Lang, Pre) -> true ; true ),
    check('the place is found, with the words'' form', PI-Arg-Rep, toy_unit/2-1-tok(w, 3, 2, 3, 1, [keyword-key, mark-sign, name-word, number-number], ['::'-':'])),
    check('the globals that tell the program''s own file and C++, new names', [Own, Lang, Pre], [nb_current('$toy_in', []), nb_current('$toy_lang', cpp), toy_alike_]),
    check('the rules, the fewest, with the narrowest condition', Rs, [typedef:1, apart:2]), check('two are mended, nothing is lost', Ids-Lost, [one, two]-[]),
    p_mend_door(W),
    ( nonvar(Tree), format(atom(Pa), 'cd ''~w'' && grep -c ''^+toy_alike_'' mend.patch && head -3 tree/library/toy_read.pl | tail -1 && diff -r base/test tree/test', [W]), proc_run(Pa, 10000, O, S) -> atom_codes(OA, O) ; OA = none, S = none ),
    ( S == 0, atomic_list_concat([NA, L3|_], '\n', OA), atom_number(NA, NL), NL > 20, L3 == 'toy_unit(WordsR, unit(Out)) :-' -> A5 = there ; A5 = OA ), check('the change is there as a patch, at the place''s head', A5, there),
    %% a form is lost: by the rule, as the translator is right in the rule's own text; then by a translator that is not
    ( nonvar(Tree), mend_blame([], [], ['two-1'], [p('two-1', cpp, [], P2)], [apart:2], Bl1, _) -> true ; Bl1 = none ), check('a lost form whose new text the translator has right is the rule''s fault', Bl1, ['two-1']),
    format(atom(Bx), 'cd ''~w'' && cp -r base basex && sed -i ''2i for a; do case $a in (*.cpp) grep -q t__ "$a" && { echo "$a:1: error: no such name"; exit 1; } ;; esac; done'' basex/bin/cicilang++', [W]), proc_run(Bx, 10000, _, _),
    ( nb_getval('$md', md(W0, _, T9, J9)), atom_concat(W0, '/basex', BX), nb_setval('$md', md(W0, BX, T9, J9)), mend_blame([], [], ['two-1'], [p('two-1', cpp, [], P2)], [apart:2], Bl2, _) -> true ; Bl2 = none ),
    ( atom_concat(W, '/found/1.cpp', Fd), exists_file(Fd), read_file_to_codes(Fd, FdC), atom_codes(FdA, FdC), sub_atom(FdA, _, _, _, 't__') -> Kp = kept ; Kp = none ), check('... where the translator has that text wrong too the fault is its own, and the text is kept', Bl2-Kp, []-kept),
    ( nb_getval('$md', md(W3, _, T3, J3)), atom_concat(W3, '/base', B3), nb_setval('$md', md(W3, B3, T3, J3)), sp_ready([using:3, apart:2]), mend_smallest([t(using:3, a, b), t(apart:2, c, d)], Sm) -> true ; Sm = none ),
    check('of two rules that give as much back the one that changes fewer of the repository''s programs', Sm, t(apart:2, c, d)),
    %% a translator that refuses a class defined with its objects: the rule that names one uncovers it, another mends it
    P4 = 'int main() { struct { int a; } x = { 3 }; return x.a - 3; }\n',
    format(atom(By), 'cp -r ''~w/base'' ''~w/basey''', [W, W]), proc_run(By, 10000, _, _), atom_concat(W, '/basey/bin/cicilang++', Cf),
    (   catch(read_file_to_codes(Cf, Cf0), _, fail), atom_codes(CfA, Cf0), sub_atom(CfA, Cb, _, _, '  if [ -n "$m" ]'), sub_atom(CfA, 0, Cb, _, Ch), sub_atom(CfA, Cb, _, 0, Ct),
        atomic_list_concat([Ch, '  grep -q "struct [a-z_0-9][a-z_0-9]* *{[^}]*} *[a-z]" "$t" && m="a class with its objects"\n', Ct], Cn), atom_codes(Cn, CnC), write_file_from_codes(Cf, CnC),
        nb_getval('$md', md(W1, _, T8, J8)), atom_concat(W1, '/basey', BY), nb_setval('$md', md(W1, BY, T8, J8)), nb_setval('$md_wider', 0),
        Plan = plan(PI1, Ar1, F1, L1, Re1, Ow1, La1, Pr1), atom_concat(W1, '/base', B1), atom_concat(B1, Rl, F1), atom_concat(BY, Rl, F2),
        mend_blame([], [], ['four-1'], [p('four-1', cpp, [], P4)], [tag:1], _, Th4), mend_wider(Th4, [tag:1], plan(PI1, Ar1, F2, L1, Re1, Ow1, La1, Pr1), R4) -> true ; R4 = none ),
    check('... and the rule that mends that fault is taken with the first', R4, [tag:1, defined:1]),
    ( nonvar(F2), atom_concat(BY, '/test/c.cpp', F5), atom_codes(P4, P4C), write_file_from_codes(F5, P4C), L5 = [l('test/c.cpp', [], cpp, [apart, tag])], mend_pool_run(BY, L5, B5), sp_ready([tag:1, apart:2]),
      mend_alone(['test/c.cpp'], L5, []-[], [], [tag:1, apart:2], plan(PI1, Ar1, F2, L1, Re1, Ow1, La1, Pr1), B5, Al5) -> true ; Al5 = none ),
    check('the rule that loses a program is found by running each alone', Al5, [tag:1]),
    p_mend_script(W, plan(PI1, Ar1, F1, L1, Re1, Ow1, La1, Pr1)),
    p_mend_step(Rp, W),
    format(atom(Rm), 'rm -rf ''~w''', [D]), proc_run(Rm, 60000, _, _).

%% 2.104.0: a name that a rule made stays inside. A program that is refused after its words were changed is told of as it stands
p_mend_door(W) :-
    P = 'namespace n { int t = 3; }\nint main() { int t = 1; try { throw t; } catch (int) { } return n::t - 3; }\n', format(atom(F), '~w/thrown.cpp', [W]), atom_codes(P, Cs), write_file_from_codes(F, Cs),
    findall(X, ( member(T, [base, tree]), format(atom(C), 'cd ''~w'' && ~w/bin/cicilang++ -c thrown.cpp', [W, T]), proc_run(C, 20000, O, S), atom_codes(OA, O), X = S-OA ), Xs),
    check('a refused program whose words were changed has the messages it had', Xs, [1-'thrown.cpp:1: error: a throw is not known: t\n', 1-'thrown.cpp:1: error: a throw is not known: t\n']),
    ( format(atom(C2), 'cd ''~w'' && sed ''s/^toy_run(A, B, C) :- toy_alike_door.*//'' tree/library/toy.pl > toy.keep && cp -r tree nodoor && cp toy.keep nodoor/library/toy.pl && nodoor/bin/cicilang++ -c thrown.cpp', [W]), proc_run(C2, 20000, O2, _) -> atom_codes(A2, O2) ; A2 = none ),
    check('... without the door it names what no program has', A2, 'thrown.cpp:1: error: a throw is not known: t__1\n'),
    format(atom(MF), '~w/mended.pl', [W]), ( open(MF, read, MS), mend_terms(MS, Ms), close(MS), memberchk(fact(out, Out), Ms), memberchk(fact(langs, Lg), Ms), memberchk(fact(lost, Lo), Ms), memberchk(fact(clean, Cl), Ms) -> true ; Out = none ),
    check('the door is the command''s own predicate; what the step needs is kept as facts', f(Out, Lg, Lo, Cl), f(out(door(toy_run/3, 1-one), none), [cpp], [], yes)).

%% 2.104.0: the repository's own test script is a part of the loop's check, and names the rule that a red check is due to
p_mend_script(W, Plan) :-
    format(atom(Sx), '~w/script', [W]), X = 'check() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1"; fi; }\nH=$(cd "$(dirname "$0")/.." && pwd); D=$(mktemp -d); cd "$D"; trap "rm -rf $D" EXIT\nprintf "namespace n { int t = 3; }\\nint main() { int t = 1; return n::t - 3; }\\n" > p.cpp\ncheck "a file that is there" "$(ls)" "p.cpp"\ncheck "the text of a \\`local\\`, as it stands" "$($H/bin/cicilang++ -c p.cpp; grep -c t__1 p.toy.cpp)" "0"\ncheck "red from the beginning" "1" "2"\n',
    atom_codes(X, Cs), write_file_from_codes(Sx, Cs), nb_getval('$md', md(W0, B0, T0, _)), format(atom(Ba), '~w/base', [W]), format(atom(C1), 'cd ''~w'' && rm -rf stree && cp -r base sbase && cp script sbase/test/x.sh', [W]), proc_run(C1, 10000, _, _), format(atom(Sb), '~w/sbase', [W]),
    Plan = plan(PI, Ar, F, L, Re, Ow, La, Pr), ( atom_concat(Ba, Rl, F) -> atom_concat(Sb, Rl, F2) ; F2 = F ), P2 = plan(PI, Ar, F2, L, Re, Ow, La, Pr), format(atom(St), '~w/stree', [W]),
    nb_setval('$md', md(W0, Sb, T0, 2)), nb_setval('$md_script', script('test/x.sh', check, all)),
    ( mend_put([typedef:1, apart:2], P2, St), mend_script([typedef:1, apart:2], P2, St, Out) -> nb_getval('$md_script', script(_, _, Red)) ; Out = none, Red = none ),
    check('a check of the repository''s script that was green and is red now, and the rule at fault', Out/Red, [apart:2]/['the text of a `local`, as it stands']), nb_setval('$md', md(W0, B0, T0, 2)), nb_setval('$md_script', none).

%% 2.104.0: the repair made a step of the repository (step.pl, mend_step.pl), on the small translator with three steps behind it
p_mend_step(Rp, W) :-
    ( step_form(Rp, 5, form(V0, V1, Ps, Tail)) -> true ; true ),
    check('the form of a step is read from the last ones: its number, and the lines that end each message', V0-V1/Tail, [1, 0, 2]-[1, 0, 3]/['', 'Written-By: the small hand <toy@example.org>', 'Place: here']),
    findall(X, ( member(P, Ps), ( P = raise(F, _, N) -> X = F-N ; P = reason(F, _, N, H, _) -> X = F-N/H ; P = row(F, _, N) -> X = F-N ; P = entry(F, B, A) -> X = F-B/A ; P = group(G) -> X = G ; P = checks(F, _, _, _) -> X = F ; P = bullets(F, _) -> X = F ; P = leaves(F, _) -> X = left(F) ) ), Xs),
    check('... its places: numbers to raise, a reason, a row, an entry, a group, checks, items, what is left', Xs,
          ['CLAUDE.md'-'At 1.0.3 the tool is 1.0.3 (`tool_version/1`)', 'CLAUDE.md'-'and its store 6 (`store_version/1`).', 'library/tool.pl'-'tool_version(''1.0.3'').', 'library/store.pl'-('store_version(6).   %'/' 6 (1.0.3): '), 'HISTORY.md'-3, 'HISTORY.md'-('## '/' \u2014 '), 'test/g2', 'test/run.sh', 'RULES.md', left('RULES.md')]),
    ( step_standing(Rp, Ps, S1, S2) -> true ; S1 = none, S2 = none ), check('... and what the last ones say alike of what did not run', S1/S2, 'THE SUITE DID NOT RUN YET'/'THE SUITE DID NOT RUN YET: the owner runs it'),
    ( memberchk(checks(_, _, Ml, Fs), Ps), step_stems(Ml, 'test/g2', V0, St), member(L, Ml), sub_atom(L, 0, _, _, 'check '), step_check(L, Fs, V0, V1, St, 'the title', ['a1.cpp', 'a2.cpp'], L1) -> true ; L1 = none, St = none ),
    check('a line for other files: the step''s own names have the next number, no other word', St/L1, [g2]/'check "the title" "$(g3_r "$N" a1.cpp a2.cpp)" "$(g3_r clang a1.cpp a2.cpp)"'),
    step_renumber('f 1.0.2 g2_r $HERE/g2 2>&1 md2 1.0.24 g22', [1, 0, 2], [1, 0, 3], [g2], Rn), check('... in any text', Rn, 'f 1.0.3 g3_r $HERE/g3 2>&1 md2 1.0.24 g22'),
    review_gates_named(Rp, Gs), check('a gate says a verdict and is no chain of the others', Gs, ['test/old.sh', 'test/quick.sh', 'test/run.sh']),
    %% the step itself
    ( catch(mend_step(Rp, W, [jobs(2), review(0)], St1), step_stopped, fail) -> true ; St1 = none ), ( St1 = step(Va, Cm, Vs, Ns) -> findall(N-C, member(v(N, C, _), Vs), NCs) ; NCs = none ),
    check('the repair is the next step, each of its proofs green', Va/NCs, '1.0.3'/[checks-green, old-green, broken-green, gate('test/quick.sh')-green, gate('test/run.sh')-green]),
    %% its own review, over the step's tree and the last version's
    format(atom(Sp), '~w/step', [W]), format(atom(Bp), '~w/base', [W]), format(atom(Sx), 'cd ''~w'' && git reset -q --soft HEAD~~1', [Sp]), proc_run(Sx, 10000, _, _), nb_setval('$ms_v', []),
    ( ms_review(Sp, W, Bp, 6, [typedef:1, apart:2], Bes, _) -> nb_getval('$ms_v', Rvs) ; Rvs = none, Bes = [] ), findall(P5, member(b(P5, _), Bes), P5s), mend_judge(Bp, P5s, V5), ( member(v(review, _, _), Rvs), \+ member(_-ok, V5) -> Rvw = told ; Rvw = Rvs/V5 ),
    check('the loop reviews its own step: what it finds beside it and leaves, the last version has wrong too', Rvw, told),
    ( nonvar(Ns), member(Nt, Ns), sub_atom(Nt, _, _, _, 'test/old.sh is red over the last version too') -> Ol = told ; Ol = none ), check('a gate that was red before is no verdict on it, and is told', Ol, told),
    p_step_git(Rp, 'log -1 --format=%H', G1), p_step_git(Rp, 'show --name-only --format= HEAD', G2), p_step_git(Rp, 'status --porcelain', G3), check('it is the repository''s last commit, with nothing beside it', G1/G2/G3,
          [Cm]/['CLAUDE.md', 'HISTORY.md', 'RULES.md', 'library/store.pl', 'library/tool.pl', 'library/toy.pl', 'library/toy_alike.pl', 'library/toy_read.pl', 'test/g3/ap1.cpp', 'test/g3/ty1.cpp', 'test/run.sh']/[]),
    p_step_git(Rp, 'log -1 --format=%B', B0), ( B0 = [T1, ''|B1], sub_atom(T1, 0, _, _, '1.0.3: forms that C++ says by others are written as those before the words are parsed, so two programs that 1.0.2 refuses (one) or builds wrong with no word (one) are clang '), append(_, ['', E1, E2], B1) -> true ; E1 = B0, E2 = none ),
    check('its message has the form of the others', E1/E2, 'Written-By: the small hand <toy@example.org>'/'Place: here'),
    p_step_in(Rp, 'CLAUDE.md', ['At 1.0.3 the tool is 1.0.3 (`tool_version/1`)', 'and its store 6 (`store_version/1`).'], I1), check('the numbers are raised', I1, []),
    p_step_in(Rp, 'library/store.pl', ['store_version(6). % 6 (1.0.3): the words of a C++ program''s own file come to the parse in another form', '(toy_alike_pass/2), so what an older version kept of them is other. 5 (1.0.2): an enumeration'], I2), check('... with the reason', I2, []),
    p_step_in(Rp, 'HISTORY.md', ['| 1.0.3 | forms that the language says by others', ' GREEN; THE SUITE DID NOT RUN YET |', '## 1.0.3 \u2014 forms that the language says by others', 'was refused, `a typedef of an unnamed struct is not known`. `test/g3/ty1.cpp`.', 'was built and ends with 254 where clang', 'TWO BROKEN COPIES, one rule taken out of each, are each caught.', 'THE SUITE DID NOT RUN YET: the owner runs it.'], I3), check('the row and the entry say what was run', I3, []),
    p_step_in(Rp, 'RULES.md', ['file''s own. (1.0.0) - FORMS THAT THE LANGUAGE SAYS BY OTHERS', '- WHAT 1.0.1 LEAVES: `typedef struct { int a; } T;` (done, 1.0.3) in a file is refused', '- WHAT 1.0.2 LEAVES: `typedef struct { int a; } T;` (done, 1.0.3) in a file is refused', '- WHAT 1.0.3 LEAVES, each against clang', '`typedef struct { int a; } * P; int main() { return 0; }` is refused, `a typedef of an unnamed struct is not known`. (1.0.3)'], I4), check('the rules stand in their topic; what was left and is right now says so; what is still wrong is left', I4, []),
    format(atom(C2), 'cd ''~w'' && sh test/run.sh | tail -n 1; if test -e ran || test -e ''~w/step/ran''; then echo ran; fi', [Rp, W]), proc_run(C2, 30000, O2, _), atom_codes(A2, O2), check('its own test script is green there, and the chain was never started', A2, 'GREEN: run\n'),
    ( catch(mend_step(Rp, W, [jobs(2), review(0)], _), step_stopped, fail) -> Ag = made ; Ag = refused ), check('over a repository that has moved on none is made', Ag, refused).
p_step_git(R, A, Ls) :- format(atom(C), 'cd ''~w'' && git ~w', [R, A]), proc_run(C, 10000, O, _), atom_codes(OA, O), atomic_list_concat(L0, '\n', OA), ( append(L1, [''], L0) -> true ; L1 = L0 ), ( append(L2, [''], L1) -> Ls = L2 ; Ls = L1 ).
%% of the texts those that are not in the file, its line ends as spaces
p_step_in(R, F, Ts, No) :- format(atom(P), '~w/~w', [R, F]), read_file_to_codes(P, Cs), atom_codes(A, Cs), atomic_list_concat(Ws0, ' ', A), findall(W, ( member(W0, Ws0), atomic_list_concat(Vs, '\n', W0), member(W, Vs), W \== '' ), Ws), atomic_list_concat(Ws, ' ', B), findall(T, ( member(T, Ts), \+ sub_atom(B, _, _, _, T) ), No).

%% 2.100.0: what was done and what comes next, for the user (status.pl)
test_status :-
    os_pid(Pid),
    format(atom(D), '/tmp/ep_status_test_~w', [Pid]),
    format(atom(Mk), 'rm -rf ''~w'' && mkdir -p ''~w/r'' && cd ''~w/r'' && git init -q && echo a > a.c && git add -A && git -c user.name=t -c user.email=t@t commit -q -m first', [D, D, D]),
    proc_run(Mk, 60000, _, 0),
    format(atom(Repo), '~w/r', [D]), format(atom(File), '~w/times.jsonl', [D]),
    setenv('CODING_ENDPOINT_REPO', Repo), setenv('CODING_ENDPOINT_TIMES', File), setenv('CODING_ENDPOINT_API', openai),
    ep_time_reset, ep_status_reset, ep_time_load,
    ep_time_keep(Repo, 'sh:flow.sh', 844), ep_time_keep(Repo, 'sh:flow.sh', 785),
    Req = request(post, '/v1/chat/completions', [], http(1, 1), ['x-opencode-session'-ses_st], []),
    U = json([role-user, content-'do a group']),
    %% the first call of a turn: its look-up is told
    ep_status_test_step(Req, [U], 'I look first.', [c1-shell-'{"command":"grep -n x a.c"}', c2-read-'{"filePath":"/r/a.c"}'], T1),
    check('a turn''s first call says what comes next, after the reply''s own text', T1,
          'I look first.\n\n> \u25C6 **Status** step 1, 0 s\n> Next: 2 look-ups'),
    A1 = json([role-assistant, content-T1, tool_calls-[x]]), R1 = json([role-tool, tool_call_id-c1, content-'3:x']), R2 = json([role-tool, tool_call_id-c2, content-ok]),
    ep_status_strip(json([messages-[U, A1, R1]]), B1), ep_json_get(B1, messages, [U, SA1, R1]), ep_json_get(SA1, content, SC1),
    check('the next request''s history has the reply''s own text alone', SC1, 'I look first.'),
    ep_status_test_step(Req, [U, A1, R1, R2], '', [c3-edit-'{"filePath":"/r/a.c","oldString":"a","newString":"b"}'], T2),
    check('a look and a short edit after it: no lines', T2, ''),
    format(atom(Ed), 'cd ''~w/r'' && echo b >> a.c', [D]), proc_run(Ed, 10000, _, 0),
    ep_status_test_step(Req, [U, json([role-tool, tool_call_id-c3, content-ok])], '', [c4-shell-'{"command":"sh test/flow.sh > f.log 2>&1; tail -3 f.log"}', c5-shell-'{"command":"cat b"}'], T3),
    check('before a gate that takes minutes: its longest time, and what the tree holds; a reply with no text of its own is the lines', T3,
          '> \u25C6 **Status** step 3, 0 s\n> Done: 1 file changed, 1 insertion(+)\n> Next: `flow.sh`, up to 14 min before; a look-up'),
    ep_status_page(P1), atom_codes(PA1, P1),
    check('the page says what is in hand, and for how long', PA1,
          'session ses_st: 3 steps, 0 s\nin hand for 0 s: `flow.sh`, up to 14 min before; a look-up\ndone: 1 file changed, 1 insertion(+)\n'),
    A3 = json([role-assistant, content-T3]), ep_status_strip(json([messages-[U, A3]]), B3), ep_json_get(B3, messages, [_, SA3]), ep_json_get(SA3, content, SC3),
    check('lines alone are taken out whole', SC3, ''),
    %% a commit, and what a gate said
    format(atom(Cm), 'cd ''~w/r'' && git add -A && git -c user.name=t -c user.email=t@t commit -q -m ''1.2: the `x` fixed''', [D]), proc_run(Cm, 10000, _, 0),
    ep_status_test_step(Req, [U, json([role-tool, tool_call_id-c4, content-'...\nflow gate: GREEN, 0 findings\n']), json([role-tool, tool_call_id-c5, content-b])], 'Now the last look.', [c6-shell-'{"command":"git log -1; ./new.sh"}'], T4),
    check('after a commit: its subject and what the gate said', T4,
          'Now the last look.\n\n> \u25C6 **Status** step 4, 0 s\n> Done: committed "1.2: the x fixed"; `flow.sh` 0 s, flow gate: GREEN, 0 findings\n> Next: `new.sh`, not measured yet'),
    ep_status_test_step(Req, [U, json([role-tool, tool_call_id-c6, content-'ok   a\nok   b\nFAIL c\n     got 1\n'])], 'It is done.', [], T5),
    check('the turn''s end: its steps, and the last results', T5, 'It is done.\n\n> \u25C6 **Status** finished: 5 steps, 0 s\n> Done: `new.sh` 0 s, 1 FAIL: FAIL c'),
    ep_status_test_step(Req, [U, U], 'Five.', [], T6),
    check('an answer with no tool call has none', T6, 'Five.'),
    %% when: a minute's work, five minutes' silence, and each
    findall(X, ( member(d(M, W, Ds, C, S, Sh), [d(on, [look], [], [], 2, 1000), d(on, [look], [], [], 2, 700), d(on, [look], [done(run([a], 0, false), 61, '')], [], 2, 1000), d(on, [run([], 0, true)], [], [], 2, 1000),
                         d(on, [run([], 90, false)], [], [], 2, 1000), d(on, [run([q], 0, false)], [], [], 2, 1000), d(on, [question], [], [], 2, 1000), d(each, [look], [], [], 2, 1000), d(on, [], [], [], 1, 0)]),
                 ( ep_status_due(M, W, Ds, C, S, 1001, Sh) -> X = y ; X = n ) ), Xs),
    check('lines come with a wait, a minute''s run, five minutes'' silence or a question, not with each look', Xs, [n, y, y, y, y, n, y, y, n]),
    findall(X, ( member(S, [0.4, 46, 89.6, 844, 5400, 15120]), ep_status_time(S, X) ), Ts), check('times as they are read', Ts, ['0 s', '46 s', '90 s', '14 min', '1 h 30 min', '4 h 12 min']),
    ep_status_money(6.0449, Mo), check('and the cost', Mo, '$6.04'),
    findall(X, ( member(S, ['x\nok  a\nok  b\n', 'a.c:3: error: no `t`\n', '===== 12 passed in 3.1s =====', 'gate: RED: 2 failure(s)\n', 'plain']), ep_status_said(S, X) ), Sd),
    check('what a result said', Sd, ['2 ok', 'a.c:3: error: no t', '===== 12 passed in 3.1s =====', 'gate: RED: 2 failure(s)', '']),
    ep_status_strip(json([messages-[json([role-user, content-'> \u25C6 **Status** x']), json([role-assistant, content-[json([type-text, text-'a\n\n> \u25C6 **Status** y\n> Next: z'])]]), json([role-assistant, content-'I said **Status** once'])]]), B9),
    check('only the assistant''s, in parts too; a text that names a status is no line', B9,
          json([messages-[json([role-user, content-'> \u25C6 **Status** x']), json([role-assistant, content-[json([type-text, text-a])]]), json([role-assistant, content-'I said **Status** once'])]])),
    setenv('CODING_ENDPOINT_STATUS', off), ep_status_reset,
    ep_status_test_step(Req, [U], 'x', [c7-shell-'{"command":"sleep 99"}'], T8), check('CODING_ENDPOINT_STATUS=off: none', T8, x),
    forall(member(V, ['CODING_ENDPOINT_STATUS', 'CODING_ENDPOINT_REPO', 'CODING_ENDPOINT_TIMES', 'CODING_ENDPOINT_API']), unsetenv(V)),
    ep_time_reset, ep_status_reset,
    format(atom(Clean), 'rm -rf ''~w''', [D]), proc_run(Clean, 60000, _, _),
    !.

%% one request and its reply: the text the client gets
ep_status_test_step(Req, Ms, Text, Cs, Out) :-
    Body = json([messages-Ms]),
    ep_status_request(Req, Body),
    findall(json([id-I, type-function, function-json([name-N, arguments-A])]), member(I-N-A, Cs), Calls),
    ( Calls == [] -> M = [role-assistant, content-Text] ; M = [role-assistant, content-Text, tool_calls-Calls] ),
    json_codes(json([choices-[json([index-0, message-json(M), finish_reason-stop])]]), R0),
    ep_status_reply(Req, Body, R0, R),
    ep_reply_text(R, Out).

%% 2.99.0: each command's timeout from measured times (times.pl)
test_times :-
    os_pid(Pid),
    format(atom(D), '/tmp/ep_time_test_~w', [Pid]),
    format(atom(File), '~w/s/times.jsonl', [D]),
    setenv('CODING_ENDPOINT_TIMES', File), unsetenv('CODING_ENDPOINT_REPO'),
    ep_time_reset,
    %% what a command runs
    forall(member(C-W, [
        'cd x && grep -n foo a.c | head -3; git status --short'-runs([], 0, false),
        'cat > a.sh <<\'E\'\nmake all\nsleep 50\nE\nsh a.sh > log 2>&1; tail -3 log'-runs(['sh:a.sh'], 0, false),
        'cat <<-X && make -j4 CC=clang schema\n\tsh no.sh\n\tX\necho "make test; sh q.sh" # sh c.sh'-runs(['make:schema'], 0, false),
        'DRIVER_ONLY=\'a b|c\' HOME=$PWD/h timeout -k 5 600 bash test/driver.sh 2>&1 | grep -c ok'-runs(['bash:driver.sh+DRIVER_ONLY'], 0, false),
        'python3 - <<PY\nimport os\nPY\npython3 -c "print(1)"; python3 -I tools/run.py x; python3 -m unittest -q'-runs(['python3:run.py', 'python3:unittest'], 0, false),
        './cocolog -s test/run.pl -- lint && /usr/bin/cocolog -s x.pl'-runs(['cocolog:run.pl lint', 'cocolog:x.pl'], 0, false),
        'sleep 90; tail -5 out; sleep 1m'-runs([], 150, false),
        'sh gate.sh & wait; echo done'-runs(['sh:gate.sh'], 0, true),
        'tail --pid=77 -f /dev/null'-runs([], 0, true),
        'while pgrep x; do sleep 5; done'-runs([], 5, true),
        't() { bash p.sh $1; }; for f in a b; do t $f; done; x=$(sh q.sh); y=$((1 << 3))'-runs(['bash:p.sh', 'sh:q.sh'], 0, false),
        'bash -c "cd a; make"; eval "sh z.sh"'-runs([make, 'sh:z.sh'], 0, false),
        'if [ -x b ]; then ./b >out 2>/dev/null <in; fi; case $x in (a) ls;; b|c) q1 x ;; *) q2;; esac; q3'-runs([b, q1, q2, q3], 0, false) ]),
      ( ep_time_command(C, G), format(atom(L), 'the programs of: ~w', [C]), check(L, G, W) )),
    %% the room each has
    findall(M, ( member(E-G2, [unknown-none, unknown-900000, unknown-60000, look(0)-none, look(240)-none, look(240)-300000, wait-5400000, wait-none,
                               known(40, 5)-none, known(40, 5)-3600000, known(40, 5)-20000, known(40, 5)-90000, known(7, 1)-none, known(800, 3)-900000, known(800, 3)-3600000, known(2500, 1)-none]),
                 ep_time_ms(E, G2, 120000, background, M) ), Ms),
    check('the timeouts, where a command past its own goes on in the background', Ms,
          [600000, 600000, 60000, 120000, 300000, 300000, 1800000, 600000, 120000, 120000, 120000, 90000, 600000, 900000, 1700000, 3400000]),
    findall(M, ( member(E-G2, [unknown-none, unknown-900000, look(0)-none, known(40, 5)-3600000, known(40, 5)-20000, known(200, 5)-none]), ep_time_ms(E, G2, 120000, stopped, M) ), Ms2),
    check('and where it would be stopped: only ever raised', Ms2, [600000, 900000, 120000, 3600000, 120000, 600000]),
    %% a reply's calls take theirs, and the results are measured
    Shell = json([type-function, function-json([name-shell, description-'Commands still running after their timeout move to the background.',
             parameters-json([type-object, properties-json([command-json([type-string]), timeout-json([type-integer, description-'Optional timeout in milliseconds (default 120000).'])])])])]),
    Body = json([tools-[Shell]]),
    ep_time_test_reply([c1-'{"command":"sh gate.sh; echo \\"\\u00e9\\\\n\\"","workdir":"/w"}'], R1),
    ep_time_reply(Body, R1, Q1), ep_time_test_args(Q1, A1),
    check('a call of an unknown program goes out with ten minutes, the rest of it as it was', A1,
          [json([command-'sh gate.sh; echo "\u00e9\\n"', workdir-'/w', timeout-600000])]),
    proc_sleep(1200),
    ep_time_results([json([role-user, content-x]), json([role-tool, tool_call_id-c1, content-ok])]),
    ( ep_time_runs('-', 'sh:gate.sh', [S1]), S1 > 1, S1 < 4 -> T1 = measured ; findall(X, ep_time_runs(_, _, X), T1) ),
    check('its result is its time', T1, measured),
    ep_time_test_reply([c2-'{"command":"sh a.sh"}', c3-'{"command":"sh b.sh"}'], R2),
    ep_time_reply(Body, R2, _), ep_time_results([json([role-tool, tool_call_id-c2, content-ok]), json([role-tool, tool_call_id-c3, content-ok])]),
    ( ep_time_runs('-', 'sh:a.sh', _) -> T2 = kept ; T2 = none ),
    check('two programs side by side: neither is measured', T2, none),
    ep_time_test_reply([c4-'{"command":"sh long.sh","timeout":300000}'], R3),
    ep_time_reply(Body, R3, Q3), ep_time_results([json([role-tool, tool_call_id-c4, content-'The command did not finish within its timeout of 300 seconds and was moved to the background.'])]),
    ( ep_time_runs('-', 'sh:long.sh', V3) -> true ; V3 = none ), ( Q3 == R3 -> E3 = same ; E3 = changed ),
    check('the agent''s own number under the room stands; a run that passed its timeout is kept as one', E3-V3, same-[over(300)]),
    ep_time_longest('-', ['sh:long.sh'], S4, _), check('it takes twice that, until one has ended', S4, 600),
    ep_time_test_reply([c5-'{"command":"ls -l"}', c6-'{"command":"npm run dev","background":true}'], R5), ep_time_reply(Body, R5, Q5),
    ( Q5 == R5 -> E5 = same ; E5 = changed ), check('a look with no timeout and a call in the background go out as they are', E5, same),
    %% the file, read by the next process
    ep_time_keep('-', 'sh:gate.sh', 44.96),
    ep_time_reset, ep_time_load,
    findall(K-Vs, ep_time_runs('-', K, Vs), KVs0), msort(KVs0, KVs),
    ( KVs = ['sh:gate.sh'-[45.0, G1], 'sh:long.sh'-[over(300.0)]], number(G1) -> T6 = read ; T6 = KVs ),
    check('the times are read back from their file', T6, read),
    %% the note, once a session
    ep_time_note(s1, N1), ep_time_keep('-', 'sh:gate.sh', 99), ep_time_note(s1, N1b), ep_time_note(s2, N2),
    ( sub_atom(N1, _, _, _, 'The longest runs measured in this repository: `sh:long.sh` 600 s, `sh:gate.sh` 45 s.') -> T7 = yes ; T7 = N1 ),
    ( N1 == N1b -> T8 = same ; T8 = other ), ( sub_atom(N2, _, _, _, '`sh:gate.sh` 99 s') -> T9 = yes ; T9 = N2 ),
    check('the note names the longest runs; a session keeps the one it began with', T7-T8-T9, yes-same-yes),
    setenv('CODING_ENDPOINT_TIMES', off),
    ep_time_reply(Body, R1, Q9), ( Q9 == R1 -> T10 = same ; T10 = changed ), check('CODING_ENDPOINT_TIMES=off sets nothing', T10, same),
    unsetenv('CODING_ENDPOINT_TIMES'), ep_time_reset,
    format(atom(Clean), 'rm -rf ''~w''', [D]), proc_run(Clean, 60000, _, _),
    !.

ep_time_test_reply(Cs, R) :-
    findall(json([id-I, type-function, function-json([name-shell, arguments-A])]), member(I-A, Cs), Calls),
    json_codes(json([choices-[json([index-0, message-json([role-assistant, content- @(null), tool_calls-Calls]), finish_reason-tool_calls])]]), R).

ep_time_test_args(R, As) :-
    json_parse(R, json(P)), memberchk(choices-[json(C)|_], P), memberchk(message-json(M), C), memberchk(tool_calls-Calls, M),
    findall(A, ( member(json(K), Calls), memberchk(function-json(F), K), memberchk(arguments-T, F), atom_codes(T, Cs), json_parse(Cs, A) ), As).

%% 2.98.0: the prompt cache kept while a tool runs (keepalive.pl), over a
%% backend that answers every request with a tool call and keeps each body.
test_keepalive :-
    os_pid(Pid),
    format(atom(D), '/tmp/ep_keep_test_~w', [Pid]),
    format(atom(Mk), 'rm -rf ''~w'' && mkdir -p ''~w/k''', [D, D]),
    proc_run(Mk, 60000, _, 0),
    ep_keep_test_server(D, SPid),
    forall(member(V-X, ['CODING_ENDPOINT_API'-anthropic, 'CODING_ENDPOINT_PROMPT_CACHE'-on, 'CODING_ENDPOINT_KEEPALIVE_EVERY'-'2',
                        'CODING_ENDPOINT_KEEPALIVE'-'2']), setenv(V, X)),
    format(atom(KD), '~w/k', [D]), setenv('CODING_ENDPOINT_KEEPALIVE_DIR', KD),
    format(atom(Tr), '~w/trace', [D]), setenv('CODING_ENDPOINT_TRACE', Tr),
    Tools = [json([type-function, function-json([name-bash, parameters-json([type-object])])])],
    Req = request(post, '/v1/chat/completions', [], http(1, 1), ['x-opencode-session'-'ses_keep/1', 'x-coding-reasoning'-off], []),
    Body = json([model-python, stream- @(false), tools-Tools, messages-[json([role-user, content-'What is there?'])]]),
    ep_chat_body(Req, Body, 0, reply(S1, _, _)),
    ep_keep_test_wait(D, 3, 12),
    proc_sleep(2500),
    ep_keep_test_bodies(D, Bs1),
    check('a reply with a tool call: the request goes again every EVERY seconds, its reply one token and the rest the same, twice at most',
          S1-Bs1, 200-[whole, one, one]),
    ep_keep_test_left(KD, L1),
    check('the reads done, the body is gone', L1, 1),
    read_file_to_codes(Tr, TCs), atom_codes(TA, TCs),
    findall(x, sub_atom(TA, _, _, _, '"mode":"keepalive"'), Xs), length(Xs, NT),
    ( sub_atom(TA, _, _, _, '"cache_hit_tokens":40000') -> TW = read ; TW = TA ),
    check('each read is a line of the trace', NT-TW, 2-read),
    %% the session's next request ends the reads of the one before it
    ep_chat_body(Req, Body, 0, reply(S2, _, _)),
    ep_keep_files('ses_keep/1', _, Mark), ( exists_file(Mark) -> M1 = there ; M1 = none ),
    ep_keep_begin(Req, false),
    ( exists_file(Mark) -> M2 = there ; M2 = none ),
    proc_sleep(3500),
    ep_keep_test_bodies(D, Bs2),
    check('the session''s next request takes the mark away, and nothing more is posted', S2-M1-M2-Bs2, 200-there-none-[whole, one, one, whole]),
    %% what starts none
    setenv('CODING_ENDPOINT_KEEPALIVE_MIN', '50000'),
    ep_chat_body(Req, Body, 0, _), ( exists_file(Mark) -> M3 = there ; M3 = none ),
    unsetenv('CODING_ENDPOINT_KEEPALIVE_MIN'),
    setenv('CODING_ENDPOINT_KEEPALIVE', off),
    ep_chat_body(Req, Body, 0, _), ( exists_file(Mark) -> M4 = there ; M4 = none ),
    setenv('CODING_ENDPOINT_KEEPALIVE', '2'), setenv('CODING_ENDPOINT_PROMPT_CACHE', off),
    ep_chat_body(Req, Body, 0, _), ( exists_file(Mark) -> M5 = there ; M5 = none ),
    ep_keep_test_left(KD, L2),
    check('a prompt under the least, CODING_ENDPOINT_KEEPALIVE=off, or a backend that caches no prompt: no reads and no file', [M3, M4, M5, L2], [none, none, none, 0]),
    proc_stop(SPid),
    forall(member(V2, ['CODING_ENDPOINT_API', 'CODING_ENDPOINT_PROMPT_CACHE', 'CODING_ENDPOINT_KEEPALIVE_EVERY', 'CODING_ENDPOINT_KEEPALIVE',
                       'CODING_ENDPOINT_KEEPALIVE_DIR', 'CODING_ENDPOINT_TRACE', 'CODING_ENDPOINT_BACKEND', 'CODING_ENDPOINT_KEY_ENV']), unsetenv(V2)),
    format(atom(Clean), 'rm -rf ''~w''', [D]),
    proc_run(Clean, 60000, _, _),
    !.

%% the files left in the keep-alive's directory
ep_keep_test_left(KD, N) :-
    format(atom(C), 'ls ''~w'' | wc -l', [KD]),
    proc_run(C, 10000, O, _), atom_codes(A, O), split_string(A, "", " \n\t", [S]), number_string(N, S).

ep_keep_test_wait(_, _, 0) :- !.
ep_keep_test_wait(D, N, T) :-
    ep_keep_test_bodies(D, Bs), length(Bs, L),
    (   L >= N -> true ; proc_sleep(1000), T1 is T - 1, ep_keep_test_wait(D, N, T1) ).

%% each body the backend got: whole (the agent's), one (its reply one token
%% and the rest as the whole's), or other
ep_keep_test_bodies(D, Kinds) :-
    ep_keep_test_read(D, 1, Bs),
    (   Bs = [First|_] -> true ; First = '' ),
    ( sub_atom(First, B0, _, _, ',') -> sub_atom(First, B0, _, 0, Rest) ; Rest = none ),
    findall(K, ( member(B, Bs),
                 (   B == First -> K = whole
                 ;   atom_concat('{"max_tokens":1', Rest, B) -> K = one
                 ;   K = B ) ), Kinds).

ep_keep_test_read(D, N, Bs) :-
    format(atom(F), '~w/b~w', [D, N]),
    (   exists_file(F)
    ->  read_file_to_codes(F, Cs), atom_codes(A, Cs), Bs = [A|Bs1], N1 is N + 1, ep_keep_test_read(D, N1, Bs1)
    ;   Bs = []
    ).

ep_keep_test_server(D, SPid) :-
    format(atom(Srv), '~w/server.pl', [D]),
    setup_call_cleanup(open(Srv, write, S),
        ( format(S, "~q.~n", [(:- use_module(library(httpd)))]),
          format(S, "~q.~n", [(httpd_page('/v1/messages', request(_, _, _, _, _, B), reply(200, ['Content-Type'-'application/json'], R)) :- keep(B), stub(R))]),
          format(S, "~q.~n", [(keep(B) :- next(1, F), write_file_from_codes(F, B))]),
          format(S, "~q.~n", [(next(N, F) :- format(atom(F0), '~w/b~w', [D, N]), ( exists_file(F0) -> N1 is N + 1, next(N1, F) ; F = F0 ))]),
          format(S, "~q.~n", [stub('{"id":"m","type":"message","role":"assistant","content":[{"type":"tool_use","id":"t1","name":"bash","input":{"command":"ls"}}],"stop_reason":"tool_use","usage":{"input_tokens":2,"cache_read_input_tokens":40000,"cache_creation_input_tokens":0,"output_tokens":5}}')]),
          format(S, "main :- current_prolog_flag(argv, [_, P]), atom_number(P, Port), httpd_serve(Port, [], 20).~n", []) ),
        close(S)),
    Port is 30000 + random(30000),
    current_prolog_flag(executable, Exe),
    format(atom(Cmd), 'exec timeout 120 ~w -s ~w -- ~w >/dev/null 2>&1', [Exe, Srv, Port]),
    proc_spawn(Cmd, SPid),
    format(atom(Url), 'http://127.0.0.1:~w/v1/messages', [Port]),
    setenv('CODING_ENDPOINT_BACKEND', Url),
    setenv('CODING_ENDPOINT_KEY_ENV', 'test-keep-key'),
    proc_sleep(1500).

%% 2.97.0: a turn that ends with nothing done (work.pl), the claims'
%% question answered in the reply (`no checks'), the closing rules of what a
%% turn committed, and cicilang's own closing rules.
test_work :-
    findall(T-W, ( member(T, ['do a group of the not done tasks', 'Please fix the tracer.', 'can you add a lesson?', 'Yes, implement it',
                              'choose one item from the not done tasks and do it', 'do you know what cons is?', 'is there any not done task?',
                              'Explain the reader', 'run the suite', 'why does it fail']),
                   ( ep_task_of_work(T) -> W = work ; W = none ) ), TWs),
    findall(W, member(_-W, TWs), Ws),
    check('a task of work begins with a verb that changes something, past the words that open a request; a question or a request to look is none',
          Ws, [work, work, work, work, work, none, none, none, none, none]),
    findall(B-N, ( member(T2, ['Done.\n\nno checks', 'Done.\nNo checks.\n', 'no checks', 'There are no checks here.', 'Done.']),
                   ( ep_claims_none_said(T2, B) -> N = said ; B = T2, N = not ) ), Ns),
    check('`no checks'' as the last line answers the claims'' question, and is taken off',
          Ns, ['Done.'-said, 'Done.'-said, ''-said, 'There are no checks here.'-not, 'Done.'-not]),
    closing_repo(D),
    setenv('CODING_ENDPOINT_REPO', D),
    setenv('CODING_ENDPOINT_KEY_ENV', 'test-work-key'),
    setenv('CODING_ENDPOINT_BACKEND', 'http://127.0.0.1:9/v1/chat/completions'),
    Tools = [json([type-function, function-json([name-bash])])],
    Req = request(post, '/v1/chat/completions', [], http(1, 1), ['x-opencode-session'-ses_work_1], []),
    U = json([role-user, content-'do a group of the not done tasks']),
    Body0 = json([model-python, tools-Tools, messages-[U]]),
    Body = json([model-python, tools-Tools, messages-[U, json([role-assistant, content-'I look.'])]]),
    continue_reply('It is too large for one session.\n\nno checks', [], stop, Final),
    %% no backend: the claims' question is answered, and not asked
    ep_claims_reset,
    ep_claims_reply(Req, Body, python, false, reasoning, 0, 3, 200, Final, RN),
    ep_reply_text(RN, TN),
    check('a reply that answers `no checks'' is not asked for its claims, and goes to the agent without the line', TN, 'It is too large for one session.'),
    ep_work_reset,
    ep_work_reply(Req, Body, python, false, 3, 200, Final, R0),
    ep_work_begin(Req, Body0),
    claims_reply_atom('FIRST PIECE', AnsA),
    closing_server(AnsA, SPid),
    ep_work_reply(Req, Body, python, true, 3, 200, Final, R1),
    ep_work_reply(Req, Body, python, false, 0, 200, Final, R2),
    setenv('CODING_ENDPOINT_WORK', off),
    ep_work_reply(Req, Body, python, false, 3, 200, Final, R3),
    unsetenv('CODING_ENDPOINT_WORK'),
    ep_work_reply(Req, Body, python, false, 3, 200, Final, R4),
    ep_reply_text(R4, T4),
    (   sub_atom(T4, 0, _, _, '[The reasoner read the repository: nothing in it has changed since this turn began.'),
        sub_atom(T4, _, _, 0, 'FIRST PIECE') -> W4 = asked ; W4 = T4 ),
    ep_work_reply(Req, Body, python, false, 3, 200, Final, R5),
    ( proc_wait(SPid, 10000, E) -> true ; proc_stop(SPid), E = stopped ),
    check('a turn of work that ends with the repository as it began: the backend asked once for the breakdown and the first piece, its reply headed so; the state not seen, a title, no tools, CODING_ENDPOINT_WORK=off or the turn asked before: as it was',
          [R0, R1, R2, R3, W4, R5, E], [Final, Final, Final, Final, asked, Final, 0]),
    ep_work_nudge('do it', Nd),
    ( sub_atom(Nd, _, _, _, 'the task asks for work: "do it"'), sub_atom(Nd, _, _, _, '3. Do the first piece now') -> WN = said ; WN = Nd ),
    check('the question names the task and asks for the first piece now', WN, said),
    %% a change, committed or not, is work done; what was committed since
    %% the turn began has its closing rules
    Req2 = request(post, '/v1/chat/completions', [], http(1, 1), ['x-opencode-session'-ses_work_2], []),
    ep_work_begin(Req2, Body0),
    format(atom(Ch), 'cd ''~w'' && mkdir -p lib && echo x > lib/x.cicili && echo v2 > cocolog.cicili && git add -A && git -c user.name=t -c user.email=t@t commit -q -m step', [D]),
    proc_run(Ch, 60000, _, 0),
    ep_work_reply(Req2, Body, python, false, 3, 200, Final, R6),
    ep_claims_turn(Req2, Body, Key2), ep_work_base(Key2, Base2),
    finalize_tree_open(D, OpenH), finalize_tree_open(D, Base2, OpenB),
    findall(K, member(open(K, _, _, _), OpenB), Ks),
    check('a turn that committed its change did work, and the closing rules are asked of what it committed (2.97.0)',
          [R6, OpenH, Ks], [Final, [], [compat, notes, status, swipl_file]]),
    unsetenv('CODING_ENDPOINT_REPO'),
    forall(member(V, ['CODING_ENDPOINT_BACKEND', 'CODING_ENDPOINT_KEY_ENV']), unsetenv(V)),
    format(atom(Clean), 'rm -rf ''~w''', [D]),
    proc_run(Clean, 60000, _, _),
    test_work_cicilang,
    !.

%% cicilang's closing rules, by the lines of its CLAUDE.md, each with the
%% line of its file that meets it
test_work_cicilang :-
    os_pid(Pid),
    format(atom(D), '/tmp/ep_ccl_repo_~w', [Pid]),
    format(atom(Mk), 'rm -rf ''~w'' && mkdir -p ''~w/module'' ''~w/library'' ''~w/test'' && cd ''~w'' && git init -q && printf ''%s\\n'' ''At 1.1.1 the versions are: the module 1.1.1'' ''- Every commit raises the version (owner''\\''''s rule): the string'' ''- `HISTORY.md` keeps each step''\\''''s entry: what'' ''  step that changes a rule edits that rule in place.'' ''- Bump `ccl_reader_version/1` (x)'' ''- Bump `ccl_lowering_version/1` (y)'' ''GREEN line. A rule is a check in a gate; a'' > CLAUDE.md && echo ''        (return (coco_m_unify_atom e (coco_m_arg e g 0) "1.1.1")))'' > module/cicilang.cicili && echo ''ccl_lowering_version(1). %% 1'' > library/ccl_ir.pl && echo ''ccl_reader_version(1). %% 1'' > library/ccl_syntax.pl && echo a > library/ccl_driver.pl && echo h > HISTORY.md && echo r > RULES.md && git add -A && git -c user.name=t -c user.email=t@t commit -q -m base', [D, D, D, D, D]),
    proc_run(Mk, 60000, _, 0),
    work_ccl_open(D, 'echo b >> library/ccl_driver.pl', K1),
    work_ccl_open(D, 'echo c >> library/ccl_ir.pl && echo c >> module/cicilang.cicili && echo c >> CLAUDE.md && echo h2 >> HISTORY.md', K2),
    work_ccl_open(D, 'sed -i s/1.1.1/1.1.2/ module/cicilang.cicili CLAUDE.md && sed -i "s/version(1)/version(2)/" library/ccl_ir.pl && echo r2 >> RULES.md && echo t > test/x.c', K3),
    check('cicilang''s closing rules: a driver''s change opens the version, HISTORY.md, RULES.md, the head''s versions and a check, no reader or lowering version; the lowering''s change opens its version, and a file that changed with no such line in it meets nothing; the lines changed, none',
          [K1, K2, K3],
          [[ccl_gate, ccl_history, ccl_notes, ccl_rules, ccl_version],
           [ccl_gate, ccl_lowering, ccl_notes, ccl_rules, ccl_version], []]),
    format(atom(Clean), 'rm -rf ''~w''', [D]),
    proc_run(Clean, 60000, _, _).

work_ccl_open(D, Sh, Ks) :-
    format(atom(C), 'cd ''~w'' && ~w', [D, Sh]),
    proc_run(C, 60000, _, 0),
    finalize_tree_open(D, Open),
    findall(K, member(open(K, _, _, _), Open), Ks).

%% 2.93.0: the tools an agent runs (tools/look.sh, tools/checks.sh), on a
%% repository of their own: a Cicili function, a macro, a Prolog
%% predicate and their uses; a commit that names a version; the checks tool on
%% a working tree that changed a Prolog file with no build to make.
test_tools :-
    os_pid(Pid),
    format(atom(D), '/tmp/ep_tools_repo_~w', [Pid]),
    format(atom(Mk), 'rm -rf ''~w'' && mkdir -p ''~w/lib'' ''~w/test'' && cd ''~w'' && git init -q && printf ''%s\\n'' ''# rules'' ''bump it for every change to the binary or to a library'' ''## The first section'' ''the owner asks first'' ''## Later'' ''more'' > CLAUDE.md && printf ''%s\\n'' ''(func foo_bar ((int x)) (out int)'' ''      (return (+ x 1)))'' '''' ''(DEFMACRO baz-qux (a)'' ''  `(foo_bar ,a))'' > lib/a.cicili && printf ''%s\\n'' ''p_one(X) :-'' ''    X = 1.'' ''q :- p_one(_), foo_bar.'' > test/t.pl && git add -A && git -c user.name=t -c user.email=t@t commit -q -m ''the first (1.2.3) [skip ci]''', [D, D, D, D]),
    proc_run(Mk, 60000, _, 0),
    format(atom(L1b), 'LOOK_REPO=''~w'' sh coding/endpoint/tools/look.sh foo_bar baz-qux p_one 2>&1', [D]),
    proc_run(L1b, 60000, O1c, _), atom_codes(O1, O1c),
    (   sub_atom(O1, _, _, _, '## foo_bar\nlib/a.cicili:1\n(func foo_bar ((int x)) (out int)\n      (return (+ x 1)))\nused at:\n  lib/a.cicili:5: `(foo_bar ,a))\n  test/t.pl:3: q :- p_one(_), foo_bar.'),
        sub_atom(O1, _, _, _, '## baz-qux\nlib/a.cicili:4\n(DEFMACRO baz-qux (a)\n  `(foo_bar ,a))'),
        sub_atom(O1, _, _, _, '## p_one\ntest/t.pl:1\np_one(X) :-\n    X = 1.\nused at:\n  test/t.pl:3: q :- p_one(_), foo_bar.')
    ->  LW1 = found ; LW1 = O1 ),
    check('look.sh: each name''s definition, the whole form or clause, and its uses', LW1, found),
    format(atom(L2), 'LOOK_REPO=''~w'' sh coding/endpoint/tools/look.sh --text ''Open since 1.2.3: foo_bar is slow'' 2>&1', [D]),
    proc_run(L2, 60000, O2c, _), atom_codes(O2, O2c),
    (   sub_atom(O2, 0, _, _, '# The item\nOpen since 1.2.3: foo_bar is slow'),
        sub_atom(O2, _, _, _, ': commit '), sub_atom(O2, _, _, _, 'the first (1.2.3)'),
        sub_atom(O2, _, _, _, '+(func foo_bar ((int x)) (out int)'),
        sub_atom(O2, _, _, _, '# Its names\n## foo_bar'),
        sub_atom(O2, _, _, _, '## baz-qux')
    ->  LW2 = found ; LW2 = O2 ),
    check('look.sh --text: the commit the item''s version names, its diff, the item''s names and the names the commit defines', LW2, found),
    format(atom(L3), 'LOOK_REPO=''~w'' sh coding/endpoint/tools/look.sh --rules owner first 2>&1', [D]),
    proc_run(L3, 60000, O3c, _), atom_codes(O3, O3c),
    (   sub_atom(O3, 0, _, _, 'CLAUDE.md:3\n## The first section\nthe owner asks first'), sub_atom(O3, _, _, _, '(1 paragraphs hold [owner,first])')
    ->  LW3 = found ; LW3 = O3 ),
    check('look.sh --rules: the paragraphs of CLAUDE.md that hold every word, with their lines', LW3, found),
    format(atom(Ch), 'cd ''~w'' && printf ''%s\\n'' ''p_two(2).'' >> test/t.pl', [D]),
    proc_run(Ch, 60000, _, _),
    format(atom(G1), 'LOOK_REPO=''~w'' sh coding/endpoint/tools/checks.sh --no-build 2>&1', [D]),
    proc_run(G1, 120000, OG1c, EG1), atom_codes(OG1, OG1c),
    (   sub_atom(OG1, 0, _, _, 'checks: [test/t.pl] changed file(s)\n'),
        sub_atom(OG1, _, _, _, 'case t: RED'),
        sub_atom(OG1, _, _, _, 'rules: none open')
    ->  GW1 = said ; GW1 = OG1 ),
    check('checks.sh: the changed files, the case of a changed test file (red: the repository has no runner), the rules none open; exit 1',
          GW1-EG1, said-1),
    %% (2.93.2) a card check that exits 0 with a complaint is no clean one
    format(atom(Fk), 'cd ''~w'' && git checkout -q test/t.pl && mkdir -p tools/cocolint && printf ''%s\\n'' ''echo "traps: 23 rows, 1 complaints"'' > tools/cocolint/tool.sh && git add tools && git -c user.name=t -c user.email=t@t commit -q -m tool && echo '';; x'' >> lib/a.cicili', [D]),
    proc_run(Fk, 60000, _, _),
    format(atom(G2), 'LOOK_REPO=''~w'' sh coding/endpoint/tools/checks.sh --no-build 2>&1', [D]),
    proc_run(G2, 120000, OG2c, EG2), atom_codes(OG2, OG2c),
    (   sub_atom(OG2, _, _, _, 'card:\ntraps: 23 rows, 1 complaints'), \+ sub_atom(OG2, _, _, _, 'card: clean')
    ->  GW2 = said ; GW2 = OG2 ),
    check('checks.sh: a card check that exits 0 with a complaint is said, not called clean (2.93.2)', GW2-EG2, said-1),
    %% (2.94.0) the look-ahead over the same repository
    setenv('CODING_ENDPOINT_REPO', D),
    AReq = request(post, '/v1/chat/completions', [], http(1, 1), ['x-opencode-session'-ses_ahead_1], []),
    Call1 = json([id-ca1, type-function, function-json([name-shell, arguments-'{"command":"grep -n foo_bar lib/a.cicili; git log --grep 1.2.3"}'])]),
    Ms1 = [json([role-user, content-'Do one item.']),
           json([role-assistant, content-'Where is foo_bar used, since 1.2.3?', tool_calls-[Call1]]),
           json([role-tool, tool_call_id-ca1, content-'lib/a.cicili:5:  `(foo_bar ,a))'])],
    ep_lookahead(AReq, Ms1, Out1), last(Out1, json(TP1)), memberchk(content-TC1, TP1),
    (   sub_atom(TC1, 0, _, _, 'lib/a.cicili:5:  `(foo_bar ,a))\n\n[The reasoner looked ahead'),
        sub_atom(TC1, _, _, _, '## 1.2.3: commit'),
        sub_atom(TC1, _, _, _, '## foo_bar\nlib/a.cicili:1\n(func foo_bar ((int x)) (out int)')
    ->  AW1 = noted ; AW1 = TC1 ),
    ep_lookahead(AReq, Ms1, Out1b),
    check('the look-ahead puts the commit of a version and the definition and uses of a name the step named after its tool result, the same at the next request',
          AW1-Out1b, noted-Out1),
    Call2 = json([id-ca2, type-function, function-json([name-shell, arguments-'{"command":"grep -n ''foo_bar\\\\|p_one\\\\|no_such_name'' -r ."}'])]),
    append(Ms1, [json([role-assistant, content-'', tool_calls-[Call2]]),
                 json([role-tool, tool_call_id-ca2, content-'test/t.pl:3:q :- p_one(_), foo_bar.'])], Ms2),
    ep_lookahead(AReq, Ms2, Out2), last(Out2, json(TP2)), memberchk(content-TC2, TP2),
    (   sub_atom(TC2, _, _, _, '## p_one\ntest/t.pl:1\np_one(X) :-'),
        \+ sub_atom(TC2, _, _, _, '## foo_bar'), \+ sub_atom(TC2, _, _, _, '## no_such_name'),
        Out2 = [_, _, json(TP1b)|_], memberchk(content-TC1b, TP1b), TC1b == TC1
    ->  AW2 = noted ; AW2 = TC2 ),
    check('a name shown once is not shown again, a name the repository does not define is not shown, and the earlier note stays where it was',
          AW2, noted),
    Call3 = json([id-ca3, type-function, function-json([name-shell, arguments-'{"command":"sed -n 1,2p lib/a.cicili"}'])]),
    Ms3 = [json([role-user, content-'Do.']), json([role-assistant, content-'baz-qux', tool_calls-[Call3]]),
           json([role-tool, tool_call_id-ca3, content-'(DEFMACRO baz-qux (a)\n  `(foo_bar ,a))'])],
    AReq3 = request(post, '/v1/chat/completions', [], http(1, 1), ['x-opencode-session'-ses_ahead_3], []),
    ep_lookahead(AReq3, Ms3, Out3),
    setenv('CODING_ENDPOINT_LOOKAHEAD', off),
    ep_lookahead(AReq, Ms2, Out4),
    unsetenv('CODING_ENDPOINT_LOOKAHEAD'),
    unsetenv('CODING_ENDPOINT_REPO'),
    check('a name whose definition the conversation holds is not looked up; CODING_ENDPOINT_LOOKAHEAD=off adds nothing',
          Out3-Out4, Ms3-Ms2),
    test_tools_reach(D),
    format(atom(Clean), 'rm -rf ''~w''', [D]),
    proc_run(Clean, 60000, _, _),
    !.

%% (2.96.0) what a change reaches past its own files: the test binaries
%% that import a changed file of lib/ (Cocolog's 3.92.4 left two that did
%% not build), and the linter's index over a library (arms E and E1 of the
%% AND-parallelism benchmark left one unrouted). The repository's own
%% tools/cc/sbcl stands for Cicili: it refuses a source that says BROKEN
%% as Cicili refuses a name, and writes the binary of any other.
test_tools_reach(D) :-
    format(atom(Mk), 'cd ''~w'' && git checkout -q . && mkdir -p tools/cc library build cici && touch build/libcocologc.a', [D]),
    proc_run(Mk, 60000, _, _),
    reach_file(D, 'Makefile', ['all:', '\t@true']),
    reach_file(D, 'tools/cc/sbcl',
        ['#!/bin/sh', 'for s do :; done', 'n=$(basename "$s" .cicili)', 'b=$(dirname "$s")/cocolog_${n}_test',
         'if grep -q BROKEN "$s"; then echo "Unhandled SIMPLE-ERROR in thread"; echo "  unknown symbol: a_name"; exit 1; fi',
         'echo "#!/bin/sh" > "$b"', 'echo "echo GREEN: 0 failures" >> "$b"', 'chmod +x "$b"']),
    reach_file(D, 'tools/cocolint/tool.sh',
        ['case $1 in card) echo "2 cites all anchored" ;; *) cat tools/cocolint/said; echo "surface : 1" ;; esac']),
    reach_file(D, 'tools/cocolint/index.pl', ['%% the index']),
    reach_file(D, 'tools/cocolint/said', ['unrouted: library(new) ships and no capability row names it']),
    reach_file(D, 'test/good.cicili', ['(import "../lib/a.cicili")', ';; cocolog_good_test']),
    reach_file(D, 'test/bad.cicili', ['(import "../lib/a.cicili")', ';; cocolog_bad_test BROKEN']),
    reach_file(D, 'test/far.cicili', ['(import "../lib/b.cicili")', ';; cocolog_far_test BROKEN']),
    reach_file(D, 'test/none.cicili', ['(import "../lib/a.cicili")', ';; a module, no binary']),
    reach_file(D, 'CLAUDE.md', ['# rules', 'it holds, no finding HARD or WARN, and no `thin` or']),
    reach_file(D, '.gitignore', ['cocolog_*_test']),
    format(atom(Co), 'cd ''~w'' && chmod +x tools/cc/sbcl && git add -A && git -c user.name=t -c user.email=t@t commit -q -m tools && echo '';; y'' >> lib/a.cicili && echo ''p.'' > library/new.pl', [D]),
    proc_run(Co, 60000, _, _),
    format(atom(Run), 'CICILI=''~w/cici'' ZIGURATIP=''~w'' LOOK_REPO=''~w'' sh coding/endpoint/tools/checks.sh 2>&1', [D, D, D]),
    proc_run(Run, 120000, O1c, E1), atom_codes(O1, O1c),
    (   sub_atom(O1, _, _, _, 'test binaries [bad,good] ('),
        sub_atom(O1, _, _, _, '  bad: DOES NOT BUILD (built, '),
        sub_atom(O1, _, _, _, 'unknown symbol: a_name'),
        sub_atom(O1, _, _, _, '  good: green (built, ')
    ->  W1 = said ; W1 = O1 ),
    check('checks.sh: a changed file of lib/ builds and runs the test binaries that import it, and no other; one that does not build is said with its error, exit 1 (2.96.0)',
          W1-E1, said-1),
    (   sub_atom(O1, _, _, _, 'index: the repository''s lint case is red over this:\nunrouted: library(new) ships'),
        sub_atom(O1, _, _, _, 'rule open: tools/cocolint/index.pl: a capability row for a new library')
    ->  W2 = said ; W2 = O1 ),
    check('checks.sh: a library the linter''s index finds unrouted is said, though the index check exits 0, and its rule is open (2.96.0)', W2, said),
    format(atom(Dg), '~w/CLAUDE.md', [D]),
    (   ep_instructions_digest_make(Dg, Digest),
        sub_atom(Digest, _, _, _, '- `tools/cocolint/index.pl`: a capability row for a new library')
    ->  W3 = said ; W3 = none ),
    check('the digest of CLAUDE.md carries the index''s rule for a new library (2.96.0)', W3, said),
    reach_file(D, 'test/bad.cicili', ['(import "../lib/a.cicili")', ';; cocolog_bad_test']),
    reach_file(D, 'tools/cocolint/said', []),
    proc_run(Run, 120000, O2c, E2), atom_codes(O2, O2c),
    (   sub_atom(O2, _, _, _, '  bad: green (built, '),
        sub_atom(O2, _, _, _, '  good: green (kept, '),
        sub_atom(O2, _, _, _, 'index: clean')
    ->  W4 = green ; W4 = O2 ),
    format(atom(NoB), 'LOOK_REPO=''~w'' sh coding/endpoint/tools/checks.sh --no-build 2>&1', [D]),
    proc_run(NoB, 120000, O3c, E3), atom_codes(O3, O3c),
    ( sub_atom(O3, _, _, _, 'test binaries [bad,good]: not built (--no-build)') -> W5 = said ; W5 = O3 ),
    check('fixed: the one is built, the other''s binary, newer than all it imports, run as it stands; --no-build says which it leaves; exit 0',
          W4-E2-W5-E3, green-0-said-0).

reach_file(D, Rel, Lines) :-
    format(atom(F), '~w/~w', [D, Rel]),
    setup_call_cleanup(open(F, write, S), forall(member(L, Lines), format(S, "~w~n", [L])), close(S)).

closing_server(Atom, SPid) :-
    os_pid(Pid),
    format(atom(Dir), '/tmp/ep_closing_srv_~w', [Pid]),
    catch(make_directory(Dir), _, true),
    format(atom(Srv), '~w/server.pl', [Dir]),
    setup_call_cleanup(open(Srv, write, S),
        ( format(S, "~q.~n", [(:- use_module(library(httpd)))]),
          format(S, "~q.~n", [(httpd_page('/v1/chat/completions', request(_, _, _, _, _, _), reply(200, [], R)) :- stub(R))]),
          format(S, "~q.~n", [stub(Atom)]),
          format(S, "main :- current_prolog_flag(argv, [_, P]), atom_number(P, Port), httpd_serve(Port, [], 1).~n", []) ),
        close(S)),
    Port is 30000 + random(30000),
    current_prolog_flag(executable, Exe),
    format(atom(Cmd), 'exec timeout 120 ~w -s ~w -- ~w >/dev/null 2>&1', [Exe, Srv, Port]),
    proc_spawn(Cmd, SPid),
    format(atom(Wait), 'for i in $(seq 80); do lsof -iTCP:~w -sTCP:LISTEN >/dev/null 2>&1 && exit 0; sleep 0.1; done; exit 1', [Port]),
    proc_run(Wait, 20000, _, _),
    format(atom(Url), 'http://127.0.0.1:~w/v1/chat/completions', [Port]),
    setenv('CODING_ENDPOINT_BACKEND', Url),
    setenv('CODING_ENDPOINT_KEY_ENV', 'test-closing-key'),
    unsetenv('CODING_ENDPOINT_API'),
    unsetenv('CODING_ENDPOINT_CACHE').

%% an Anthropic-shaped backend that refuses a thinking block with no
%% signature, as Anthropic's API does, and answers anything else
signing_server(SPid, Port) :-
    os_pid(Pid),
    format(atom(Dir), '/tmp/ep_signing_srv_~w', [Pid]),
    catch(make_directory(Dir), _, true),
    format(atom(Srv), '~w/server.pl', [Dir]),
    Refused = '{"type":"error","error":{"type":"invalid_request_error","message":"messages.1.content.0.thinking.signature: Field required"}}',
    Ok = '{"id":"msg_s","type":"message","role":"assistant","model":"m","content":[{"type":"text","text":"SIGNED-OK"}],"stop_reason":"end_turn","usage":{"input_tokens":1,"output_tokens":1}}',
    setup_call_cleanup(open(Srv, write, S),
        ( format(S, "~q.~n", [(:- use_module(library(httpd)))]),
          format(S, "~q.~n", [(httpd_page('/v1/messages', request(_, _, _, _, _, B), reply(St, [], R)) :- stub(B, St, R))]),
          format(S, "~q.~n", [(stub(B, St, R) :- ( is_list(B) -> atom_codes(A, B) ; A = B ),
                                                ( sub_atom(A, _, _, _, '"thinking"'), \+ sub_atom(A, _, _, _, '"signature"')
                                                -> St = 400, R = Refused ; St = 200, R = Ok ))]),
          format(S, "main :- current_prolog_flag(argv, [_, P]), atom_number(P, Port), httpd_serve(Port, [], 2).~n", []) ),
        close(S)),
    Port is 30000 + random(30000),
    current_prolog_flag(executable, Exe),
    format(atom(Cmd), 'exec timeout 120 ~w -s ~w -- ~w >/dev/null 2>&1', [Exe, Srv, Port]),
    proc_spawn(Cmd, SPid),
    format(atom(Wait), 'for i in $(seq 80); do lsof -iTCP:~w -sTCP:LISTEN >/dev/null 2>&1 && exit 0; sleep 0.1; done; exit 1', [Port]),
    proc_run(Wait, 20000, _, _).

claims_reply_atom(Text, Atom) :-
    json_codes(json([id-x, choices-[json([index-0,
                                          message-json([role-assistant, content-Text]),
                                          finish_reason-stop])]]), Codes),
    atom_codes(Atom, Codes).

continue_reply(Text, Calls, Finish, Codes) :-
    (   Calls == []
    ->  Message = json([role-assistant, content-Text])
    ;   Message = json([role-assistant, content-Text, tool_calls-Calls])
    ),
    json_codes(json([id-'x', choices-[json([index-0, message-Message,
                                          finish_reason-Finish])]]), Codes).

test_defaults :-
    unsetenv('CODING_ENDPOINT_API'),
    unsetenv('CODING_ENDPOINT_BACKEND'),
    unsetenv('CODING_ENDPOINT_MODEL'),
    unsetenv('CODING_ENDPOINT_C_MODEL'),
    unsetenv('CODING_ENDPOINT_TIMEOUT'),
    ep_backend_url(OpenUrl),
    check('the default backend is DeepSeek chat completions', OpenUrl,
          'https://api.deepseek.com/v1/chat/completions'),
    setenv('CODING_ENDPOINT_API', 'anthropic'),
    ep_backend_url(AnthropicUrl),
    check('the default Anthropic backend is DeepSeek messages', AnthropicUrl,
          'https://api.deepseek.com/anthropic/v1/messages'),
    unsetenv('CODING_ENDPOINT_API'),
    ep_backend_model(c, Model),
    check('the default model is deepseek-chat', Model, 'deepseek-chat'),
    ep_backend_timeout(Timeout),
    check('the default backend timeout is 600 seconds', Timeout, 600),
    setenv('CODING_ENDPOINT_TIMEOUT', '42'),
    ep_backend_timeout(SetTimeout),
    check('CODING_ENDPOINT_TIMEOUT is read', SetTimeout, 42),
    setenv('CODING_ENDPOINT_C_MODEL', 'deepseek-reasoner'),
    ep_backend_model(c, SetModel),
    check('a language model overrides the default', SetModel,
          'deepseek-reasoner'),
    unsetenv('CODING_ENDPOINT_TIMEOUT'),
    unsetenv('CODING_ENDPOINT_C_MODEL'),
    !.

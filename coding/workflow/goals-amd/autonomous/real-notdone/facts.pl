%% The knowledge base's answers about swipl 9.0.4's pl_thread_create() and
%% the helpers it calls, as the target, Cocolog's thread module, has them:
%% what the stub gives the loop's knowledge step (REPOSITORY-PLAN.md, stage
%% 5's general path, step 5h; coding/repo/swipl_ir.pl says what each
%% meaning is). Facts, never code: each names one of swipl's names and
%% what it is in the target.

:- module(thread_create_facts, [thread_create_facts/1]).

:- set_prolog_flag(double_quotes, string).

thread_create_facts([
    %% thread_create/2 does the work: a thread from a goal, its number out
    fact(sibling, thread_create(arg(1), new)),
    fact(alloc_thread, sibling),
    fact(create_thread_handle, sibling),
    fact(pthread_create, sibling),
    %% swipl's structures, which the target does not have
    fact('PL_thread_info_t', none),
    fact(thread_handle, none),
    fact('PL_local_data_t', none),
    fact(pthread_attr_t, none),
    fact(free_thread_info, none),
    fact(copy_local_data, none),
    fact(pthread_attr_init, none),
    fact(pthread_attr_destroy, none),
    fact(pthread_attr_getstacksize, none),
    fact(round_pages, none),
    fact('PL_LOCK', none),
    fact('PL_UNLOCK', none),
    fact('PL_thread_info_t->debug', none),
    fact('PL_thread_info_t->stack_limit', none),
    fact('PL_thread_info_t->goal', none),
    fact('PL_thread_info_t->module', none),
    fact('PL_thread_info_t->status', none),
    fact('PL_thread_info_t->c_stack_size', none),
    fact(queueTable, none),
    %% threads are on, and no cleaning is under way
    fact('GD->thread.enabled', value(bool(true))),
    fact('GD->cleaning', value(int(0))),
    fact('CLN_NORMAL', value(int(0))),
    %% a thread's handle is its number, the sibling's second argument
    fact('PL_thread_info_t->pl_tid', value(sibling(2))),
    fact('PL_thread_info_t->symbol', value(sibling(2))),
    fact('thread_handle->symbol', value(sibling(2))),
    fact('PL_thread_info_t->detached', value(same(detached))),
    fact('thread_handle->alias', value(same(alias))),
    %% a detached thread: thread_detach/1 of its number
    fact(pthread_attr_setdetachstate, call(thread_detach(sibling(2)))),
    %% the aliases the target does not keep: a table, `main' the first
    fact(threadTable, state(aliases, string, int, ["main"-1])),
    fact(aliasThread, helper),
    fact(unify_thread_id, helper),
    %% what the target cannot do
    fact(get_thread, helper),
    fact(symbol_thread_handle, call(integer(same(symbol)))),
    fact(isTextAtom, call(atom(same(symbol)))),
    fact('thread_handle->info', value(bool(true))),
    fact('thread_handle->engine_id', value(same(symbol))),
    fact('GD->thread.highest_id', value(int(255))),
    fact('GD->thread.threads[]->status', none),
    fact('THREAD_STATUS_INVALID', value(bool(false))),
    fact(register_event_hook, gap('no goal runs when a thread exits')),
    fact(set_affinity, gap('a thread runs on any CPU')),
    fact(pthread_attr_setstacksize, gap('a thread''s C stack is 8 MB whatever c_stack asks'))
]).

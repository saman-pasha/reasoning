The thread_create/3 claims, as an agent gives them to the claim check:
two compare blocks, hand-written for REPOSITORY-PLAN.md's stage 1. Each
goal is one point of the review of the agent's version (Cocolog's
STATUS.md, "thread_create/3 and its options (3.82.3)").

```compare
claim('thread_create/3 reads its options as swipl''s PL_scan_options() does.').
findall(S, (thread_create(true, I, [foo(1)]), thread_join(I, S)), L).
findall(S, (thread_create(true, I, [c_stack(100000000)]), thread_join(I, S)), L).
findall(S, (thread_create(true, I, [detached = false]), thread_join(I, S)), L).
findall(x, thread_create(true, _, [detached]), L).
findall(S, (thread_create(true, I, [detached(off)]), thread_join(I, S)), L).
findall(S, (thread_create(true, I, [detached(0)]), thread_join(I, S)), L).
thread_create(true, _, [detached(maybe)]).
thread_create(true, _, [foo(1, 2)]).
findall(S, (thread_create(true, I, [stack(x)]), thread_join(I, S)), L).
thread_create(true, _, [detached(maybe), foo(1, 2)]).
thread_create(true, _, [detached(true)|x]).
thread_create(true, _, [detached(maybe), 1]).
thread_create(true, _, [foo(1, 2), detached(maybe)]).
thread_create(true, _, [detached(maybe)|_]).
thread_create(true, _, [_, foo(1, 2)]).
```

```compare
claim('thread_create/3 checks its goal, its Id and its alias as swipl''s pl_thread_create() does.').
thread_create(1, _, []).
thread_create(true, foo, []).
thread_create(true, foo, [alias(b1)]).
thread_create(true, _, [alias(main)]).
thread_create(sleep(1), _, [alias(a1)]), thread_create(true, _, [alias(a1)]).
thread_create(true, _, [inherit_from(nosuch)]).
findall(I, (thread_create(true, I, [alias(zz), detached(true)]), sleep(0.3)), L).
```

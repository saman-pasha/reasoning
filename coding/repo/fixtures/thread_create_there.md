The thread_create/3 goals of a thread that is there (2.59.0): one compare
block, its goals the inherit_from/1 option of a thread swipl takes. Each
answers [x] in swipl 9.0.4. thread_create.md, stage 1's set, has one
inherit_from goal, of a thread that is not there; 2.58.0's live run took
these to raise as that one does, and no goal said so.

```compare
claim('thread_create/3 takes inherit_from of a thread that is there, as swipl''s get_thread() does.').
findall(x, thread_create(true, _, [inherit_from(main)]), L).
findall(x, thread_create(true, _, [inherit_from(1)]), L).
findall(x, (thread_create(sleep(0.5), I, []), thread_create(true, _, [inherit_from(I)])), L).
findall(x, (thread_create(sleep(0.5), _, [alias(tw1)]), thread_create(true, _, [inherit_from(tw1)])), L).
```

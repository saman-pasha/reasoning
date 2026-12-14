The thread_initialization/1 goals, as a model or a review would propose
them for NOTDONE.md's item (REPOSITORY-PLAN.md, stage 3): what swipl does
is in their answers, run by the oracle, not here. Each changes what a
later thread runs, so each runs alone.

```compare
claim('thread_initialization/1 runs its goal now and again at the start of every thread created after it.').
findall(V, (thread_initialization(flag(ti1, N, N + 1)), thread_create(true, I), thread_join(I, _), get_flag(ti1, V)), L).
findall(V, (thread_initialization(flag(ti2, N, N + 1)), thread_create(true, I1), thread_join(I1, _), thread_create(true, I2), thread_join(I2, _), get_flag(ti2, V)), L).
findall(V, (thread_create(true, I0), thread_join(I0, _), thread_initialization(flag(ti3, N, N + 1)), get_flag(ti3, V)), L).
```

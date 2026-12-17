The library(random) goals of the independence test (REPOSITORY-PLAN.md,
stage 6): a swipl library written in Prolog that Cocolog does not carry
(COMPAT.md, "Useful to add", item 1, which names it). The answers are
swipl 9.0.4's, its library autoloaded at the first call. A random value
differs from system to system, so each goal binds only what a random
draw cannot change: a draw that has one answer, a failure, an error, or
the facts every draw holds, collected by findall/3.

```compare
claim('random_between/3, random/1, random/3, random_member/2, random_select/3, random_subseq/3, randset/3, randseq/3, random_permutation/2, random_perm2/4, random_numlist/4, getrand/1, setrand/1 and maybe/0,1,2 answer as swipl''s library(random).').
random_between(3, 3, X).
random_between(5, 1, X).
catch(random_between(a, 3, X), error(E, _), true).
findall(ok, ( between(1, 50, _), random_between(1, 6, X), between(1, 6, X) ), L), length(L, N).
random(1, 2, X).
catch(random(a, 2, X), error(E, _), true).
findall(ok, ( between(1, 20, _), random(X), float(X), X > 0.0, X < 1.0 ), L), length(L, N).
findall(ok, ( between(1, 20, _), random(1.0, 2.0, X), X > 1.0, X < 2.0 ), L), length(L, N).
random_member(X, [a]).
random_member(X, []).
catch(random_member(X, foo), error(E, _), true).
random_select(X, [a], R).
findall(S, ( random_select(b, L, [a]), msort(L, S) ), Ss).
catch(random_select(X, L, R), error(E, _), true).
random_permutation([], P).
findall(S, ( random_permutation([3, 1, 2], P), msort(P, S) ), Ss).
findall(S, ( random_permutation(P, [c, a, b]), msort(P, S) ), Ss).
catch(random_permutation(A, B), error(E, _), true).
randset(3, 3, S).
randset(0, 5, S).
randset(4, 3, S).
findall(ok, ( randset(5, 100, S), length(S, 5), sort(S, S), forall(member(E, S), between(1, 100, E)) ), L).
catch(randset(-1, 5, S), error(E, _), true).
findall(S, ( randseq(3, 3, Q), msort(Q, S) ), Ss).
random_subseq([], S, C).
findall(A, ( random_subseq([1, 2, 3], S, C), append(S, C, A0), msort(A0, A) ), L).
findall(S, ( random_perm2(a, b, X, Y), msort([X, Y], S) ), Ss).
random_numlist(1.0, 1, 5, L).
random_numlist(0.0, 1, 5, L).
catch(random_numlist(2.0, 1, 5, L), error(E, _), true).
maybe(0, 5).
maybe(5, 5).
maybe(0.0).
catch(maybe(1.5), error(E, _), true).
catch(maybe(-1, 5), error(E, _), true).
catch(maybe(6, 5), error(E, _), true).
findall(t, ( setrand(rand(1, 2, 3)), random_between(1, 1000000, A), setrand(rand(1, 2, 3)), random_between(1, 1000000, B), A == B ), L).
findall(t, ( getrand(S), random_between(1, 1000000, A), setrand(S), random_between(1, 1000000, B), A == B ), L).
```

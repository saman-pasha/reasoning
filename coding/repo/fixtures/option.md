The library(option) goals of the general acceptance (REPOSITORY-PLAN.md,
stage 5): a swipl library written in Prolog that Cocolog does not carry
(COMPAT.md, "Useful to add", item 1). The answers are swipl 9.0.4's, its
library autoloaded at the first call.

```compare
claim('option/2,3, select_option/3,4 and merge_options/3 answer as swipl''s library(option).').
option(a(X), [a(1), b(2)]).
option(a(X), [b(2)]).
option(c(X), [c=3]).
option(a(X), [a(1), a(2)]).
option(a(X), [b(1)], def).
select_option(a(X), [a(1), b(2)], R).
select_option(a(X), [b(1)], R, def).
merge_options([a(1)], [a(2), b(3)], M).
option(_, [a(1)]).
```

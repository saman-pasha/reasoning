The char_conversion/2 and current_char_conversion/2 goals of the general
acceptance (REPOSITORY-PLAN.md, stage 5): swipl system predicates Cocolog
does not define, over state (a table of 257 characters). Each goal puts
the table back as it found it; the answers are swipl 9.0.4's, each goal
run alone.

```compare
claim('current_char_conversion/2 reads the table char_conversion/2 writes, as swipl''s.').
current_char_conversion(a, X).
char_conversion(a, b), current_char_conversion(a, X), char_conversion(a, a).
current_char_conversion(X, b).
char_conversion(x, y), findall(C, current_char_conversion(C, y), L), char_conversion(x, x).
aggregate_all(count, current_char_conversion(_, _), N).
char_conversion(a, 1), current_char_conversion(a, X), char_conversion(a, a).
```

```compare
claim('char_conversion/2 and current_char_conversion/2 refuse what swipl refuses, in swipl''s words.').
char_conversion(ab, c).
char_conversion(_, c).
current_char_conversion(ab, _).
```

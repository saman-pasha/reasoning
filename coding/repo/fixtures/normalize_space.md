The normalize_space/2 goals of the general acceptance (REPOSITORY-PLAN.md,
stage 5): a swipl system predicate Cocolog does not define, of text. The
answers each goal must give are swipl 9.0.4's, run by the oracle. A goal
holds no run of spaces: the claim check reads a line with its spaces
squashed, so a goal writes them as `\t' and `\n'.

```compare
claim('normalize_space/2 writes its text, each run of white space one space and none at its ends, to the output its first argument names, as swipl''s.').
normalize_space(atom(A), ' a\t\tb\n ').
normalize_space(string(S), '\ta\tb\n c ').
normalize_space(codes(Cs), ' x\t y ').
normalize_space(chars(Cs), ab).
normalize_space(codes(Cs, T), ' a b').
normalize_space(atom(A), 123).
normalize_space(atom(A), '').
normalize_space(atom('a b'), ' a\t b ').
normalize_space(atom(xy), ' a b ').
```

```compare
claim('normalize_space/2 refuses what swipl refuses, in swipl''s words.').
normalize_space(atom(_), f(x)).
normalize_space(atom(_), _).
normalize_space(foo(_), abc).
normalize_space(_, abc).
normalize_space(atom(_), [97, 32, 32, 98]).
```

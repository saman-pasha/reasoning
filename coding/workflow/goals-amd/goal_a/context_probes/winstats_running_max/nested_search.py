#!/usr/bin/env python3
"""Nested/deep evaluation: deep input and nested prefix calls stay exact."""
import os
import sys

repo = os.path.abspath(sys.argv[1])
sys.path.insert(0, repo)
from winstats import running_max  # noqa: E402

xs = [((i * 53) % 97) - 48 for i in range(2500)]
expected = []
best = None
for x in xs:
    if best is None or x > best:
        best = x
    expected.append(best)
assert running_max(xs) == expected
for k in (1, 2, 5, 17, 100, 700, 1600):
    assert running_max(xs[:k])[-1] == expected[k - 1]
assert running_max([]) == []
assert running_max([-1, -5, -2]) == [-1, -1, -1]
print("PASS nested_search")

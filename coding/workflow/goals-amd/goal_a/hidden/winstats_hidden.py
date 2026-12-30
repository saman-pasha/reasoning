#!/usr/bin/env python3
"""Independent hidden checks for task winstats_running_max.

Run from anywhere: python3 winstats_hidden.py <repo_dir>
"""
import os
import sys

repo = os.path.abspath(sys.argv[1])
sys.path.insert(0, repo)
from winstats import running_max  # noqa: E402

cases = [
    ([], []),
    ([0], [0]),
    ([-1], [-1]),
    ([-5, -2, -9, -3], [-5, -2, -2, -2]),
    ([5, -2, 4, -10, 7], [5, 5, 5, 5, 7]),
    ([1000000000, -1000000000, 1000000000], [1000000000, 1000000000, 1000000000]),
    ([-1000000000, -1000000000], [-1000000000, -1000000000]),
    ([3] * 100, [3] * 100),
    (list(range(-50, 0)), list(range(-50, 0))),
    ([0, 0, -1, 0], [0, 0, 0, 0]),
]
failed = 0
for i, (xs, expected) in enumerate(cases):
    original = list(xs)
    got = running_max(list(xs))
    if got != expected:
        failed += 1
        print(f"FAIL case {i}: input={xs!r} expected={expected!r} got={got!r}")
    if xs != original:
        failed += 1
        print(f"FAIL case {i}: input was mutated from {original!r} to {xs!r}")
print(f"HIDDEN winstats_running_max: {'PASS' if failed == 0 else 'FAIL'} ({len(cases)-failed}/{len(cases)})")
sys.exit(1 if failed else 0)

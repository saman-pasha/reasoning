#!/usr/bin/env python3
"""Changed data between two answers: mutation must not be cached by identity."""
import os
import sys

repo = os.path.abspath(sys.argv[1])
sys.path.insert(0, repo)
from winstats import running_max  # noqa: E402

xs = [-5, -2, -9]
original = list(xs)
first = running_max(xs)
assert first == [-5, -2, -2], first
assert xs == original, (original, xs)
xs[0] = 4
xs[2] = -100
second = running_max(xs)
assert second == [4, 4, 4], second
ys = [2, -7, 5, 1]
assert running_max(ys) == [2, 2, 5, 5]
ys[-1] = -20
assert running_max(ys) == [2, 2, 5, 5]
print("PASS changed_data")

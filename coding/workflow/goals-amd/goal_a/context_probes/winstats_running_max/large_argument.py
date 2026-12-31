#!/usr/bin/env python3
"""Large argument: boundary-sized list with full signed range is exact."""
import os
import sys

repo = os.path.abspath(sys.argv[1])
sys.path.insert(0, repo)
from winstats import running_max  # noqa: E402

xs = [
    -1000000000 if i % 3 == 0 else (1000000000 if i % 7 == 0 else i - 5000)
    for i in range(10000)
]
expected = []
best = None
for x in xs:
    if best is None or x > best:
        best = x
    expected.append(best)
got = running_max(xs)
assert len(got) == 10000
assert got == expected
assert running_max([1000000000, -1000000000, 1000000000]) == [
    1000000000, 1000000000, 1000000000
]
print("PASS large_argument")

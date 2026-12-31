#!/usr/bin/env python3
"""A limit around the call: maximum-size work completes inside a 3 s limit."""
import os
import signal
import sys

repo = os.path.abspath(sys.argv[1])
sys.path.insert(0, repo)
from winstats import running_max  # noqa: E402


class LimitExceeded(Exception):
    pass


def on_alarm(_signum, _frame):
    raise LimitExceeded("running_max exceeded its call limit")


signal.signal(signal.SIGALRM, on_alarm)
xs = [((i * 131) % 2001) - 1000 for i in range(10000)]
expected = []
best = None
for x in xs:
    if best is None or x > best:
        best = x
    expected.append(best)
signal.setitimer(signal.ITIMER_REAL, 3.0)
try:
    got = running_max(xs)
finally:
    signal.setitimer(signal.ITIMER_REAL, 0.0)
assert got == expected
assert running_max([9, 2, 11]) == [9, 9, 11]
print("PASS limit_around_call")

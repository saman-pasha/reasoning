#!/usr/bin/env python3
"""A limit around the call: many words complete inside a 3 s limit."""
import os
import signal
import sys

repo = os.path.abspath(sys.argv[1])
sys.path.insert(0, repo)
from textops.join import join_words  # noqa: E402


class LimitExceeded(Exception):
    pass


def on_alarm(_signum, _frame):
    raise LimitExceeded("join_words exceeded its call limit")


signal.signal(signal.SIGALRM, on_alarm)
words = [f"w{i}" for i in range(8000)]
expected = "|".join(words)
signal.setitimer(signal.ITIMER_REAL, 3.0)
try:
    got = join_words(words, "|")
finally:
    signal.setitimer(signal.ITIMER_REAL, 0.0)
assert got == expected
assert join_words(["after", "limit"], "/") == "after/limit"
print("PASS limit_around_call")

#!/usr/bin/env python3
"""Captured output: a pure function must not print to stdout or stderr."""
import contextlib
import io
import os
import sys

repo = os.path.abspath(sys.argv[1])
sys.path.insert(0, repo)
from winstats import running_max  # noqa: E402

out = io.StringIO()
err = io.StringIO()
with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
    results = [running_max([]), running_max([-3, -1, -8]), running_max([0])]
assert results == [[], [-3, -1, -1], [0]], results
assert out.getvalue() == "", out.getvalue()
assert err.getvalue() == "", err.getvalue()
print("PASS captured_output")

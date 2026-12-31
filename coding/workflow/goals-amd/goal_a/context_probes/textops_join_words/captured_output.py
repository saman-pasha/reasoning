#!/usr/bin/env python3
"""Captured output: joining is pure and must not print to stdout or stderr."""
import contextlib
import io
import os
import sys

repo = os.path.abspath(sys.argv[1])
sys.path.insert(0, repo)
from textops.join import join_words  # noqa: E402

out = io.StringIO()
err = io.StringIO()
with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
    results = [join_words([], ","), join_words(["a"], ","), join_words(["a", "b"], "::")]
assert results == ["", "a", "a::b"], results
assert out.getvalue() == "", out.getvalue()
assert err.getvalue() == "", err.getvalue()
print("PASS captured_output")

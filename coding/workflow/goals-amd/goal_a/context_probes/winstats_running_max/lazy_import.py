#!/usr/bin/env python3
"""Lazy loading: import is silent and every first-call branch is initialized."""
import contextlib
import io
import os
import sys

repo = os.path.abspath(sys.argv[1])
sys.path.insert(0, repo)
out = io.StringIO()
err = io.StringIO()
with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
    import winstats  # noqa: F401
    from winstats import running_max  # noqa: E402
assert out.getvalue() == "", out.getvalue()
assert err.getvalue() == "", err.getvalue()
assert running_max([]) == []
assert running_max([-4, -9]) == [-4, -4]
assert running_max([5, -1, 9]) == [5, 5, 9]
print("PASS lazy_import")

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
    import textops  # noqa: F401
    from textops.join import join_words  # noqa: E402
assert out.getvalue() == "", out.getvalue()
assert err.getvalue() == "", err.getvalue()
assert join_words([], "|") == ""
assert join_words(["only"], "|") == "only"
assert join_words(["a", "b"], "|") == "a|b"
print("PASS lazy_import")

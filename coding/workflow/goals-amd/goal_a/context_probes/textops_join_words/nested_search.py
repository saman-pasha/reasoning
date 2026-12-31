#!/usr/bin/env python3
"""Nested/deep evaluation: nested joins and long recursive input stay exact."""
import os
import sys

repo = os.path.abspath(sys.argv[1])
sys.path.insert(0, repo)
from textops.join import join_words  # noqa: E402

inner = join_words(["a", "b", "c"], ",")
outer = join_words([inner, join_words(["d", "e", "f"], "-")], "|")
assert outer == "a,b,c|d-e-f", outer
words = [str(i) for i in range(2500)]
assert join_words(words, " ") == " ".join(words)
assert join_words([join_words([], ","), "x"], ":") == ":x"
print("PASS nested_search")

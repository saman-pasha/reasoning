#!/usr/bin/env python3
"""Changed data between two answers: mutate list and separator between calls."""
import os
import sys

repo = os.path.abspath(sys.argv[1])
sys.path.insert(0, repo)
from textops.join import join_words  # noqa: E402

words = ["a", "b", "c"]
original = list(words)
first = join_words(words, ",")
assert first == "a,b,c", first
assert words == original, (original, words)
words[1] = "X"
assert join_words(words, ",") == "a,X,c"
words.clear()
assert join_words(words, ",") == ""
ys = ["left", "right", "end"]
sep = "--"
assert join_words(ys, sep) == "left--right--end"
sep = "-"
assert join_words(ys, sep) == "left-right-end"
print("PASS changed_data")

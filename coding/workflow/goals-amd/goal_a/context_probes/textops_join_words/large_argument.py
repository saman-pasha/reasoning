#!/usr/bin/env python3
"""Large argument: large list, long word and long separator stay exact."""
import os
import sys

repo = os.path.abspath(sys.argv[1])
sys.path.insert(0, repo)
from textops.join import join_words  # noqa: E402

words = [f"w{i}" for i in range(10000)]
sep = "--"
got = join_words(words, sep)
assert got == sep.join(words)
big = "x" * 100000
assert join_words([big], "::::") == big
sep_big = "=" * 10000
assert join_words(["head", "tail"], sep_big) == "head" + sep_big + "tail"
print("PASS large_argument")

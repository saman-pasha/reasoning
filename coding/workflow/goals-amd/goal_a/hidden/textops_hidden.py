#!/usr/bin/env python3
"""Independent hidden checks for task textops_join_words.

Run from anywhere: python3 textops_hidden.py <repo_dir>
"""
import os
import sys

repo = os.path.abspath(sys.argv[1])
sys.path.insert(0, repo)
from textops.join import join_words  # noqa: E402

cases = [
    ([], "|", ""),
    (["only"], "|", "only"),
    (["a", "b"], "", "ab"),
    (["a", "b", "c"], "", "abc"),
    (["", "a", ""], ",", ",a,"),
    (["a", "b", "c"], "--", "a--b--c"),
    (["héllo", "😀", "日本"], ":", "héllo:😀:日本"),
    (["a", "", "b"], "++", "a++++b"),
    (["a", "b", "c"], "\n", "a\nb\nc"),
    (["same", "same"], "-", "same-same"),
]
failed = 0
for i, (words, sep, expected) in enumerate(cases):
    got = join_words(list(words), sep)
    if got != expected:
        failed += 1
        print(f"FAIL case {i}: words={words!r} sep={sep!r} expected={expected!r} got={got!r}")
print(f"HIDDEN textops_join_words: {'PASS' if failed == 0 else 'FAIL'} ({len(cases)-failed}/{len(cases)})")
sys.exit(1 if failed else 0)

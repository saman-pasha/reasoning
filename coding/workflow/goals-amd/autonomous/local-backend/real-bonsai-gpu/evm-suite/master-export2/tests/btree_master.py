import os, sys
sys.path.insert(0, os.getcwd())
from solution import BTree
t = BTree(2)
assert t.height() == 0
assert t.keys() == []
assert t.to_levels() == []
assert t.validate() is True
for k in [10, 20, 30, 40, 50, 60, 70, 80, 90]: t.insert(k)
assert t.keys() == [10, 20, 30, 40, 50, 60, 70, 80, 90]
assert t.height() == 3
assert t.to_levels() == [[[40]], [[20], [60]], [[10], [30], [50], [70, 80, 90]]]
assert t.validate() is True
assert t.contains(50) is True and t.contains(51) is False
t.insert(50); t.insert(40)
assert t.keys() == [10, 20, 30, 40, 50, 60, 70, 80, 90]
t.delete(40)
assert t.keys() == [10, 20, 30, 50, 60, 70, 80, 90]
assert t.validate() is True
for k in [10, 20, 30, 50, 60, 70, 80, 90]: t.delete(k)
assert t.keys() == [] and t.height() == 0 and t.validate() is True
t2 = BTree(3)
vals = [31, 93, 58, 23, 85, 50, 15, 77, 42, 7, 69, 34, 96, 61, 26, 88, 53, 18, 80, 45, 10, 72, 37, 2, 64, 29, 91, 56, 21, 83, 48, 13, 75, 40, 5, 67, 32, 94, 59, 24]
for k in vals: t2.insert(k)
assert t2.keys() == sorted(vals)
assert t2.height() == 3 and t2.validate() is True
for k in [31, 15, 77, 2, 96, 50, 24, 88, 10]: t2.delete(k)
remaining = sorted(k for k in vals if k not in [31, 15, 77, 2, 96, 50, 24, 88, 10])
assert t2.keys() == remaining and t2.validate() is True
t2.delete(999999)
assert t2.keys() == remaining and t2.validate() is True
import random

def _ind_btree(t, tdeg, expected):
    keys = t.keys()
    want = sorted(set(expected))
    assert keys == want, (keys, want)
    levels = t.to_levels()
    assert t.height() == len(levels), (t.height(), levels)
    if not want:
        assert levels == []
        assert t.validate() is True
        return
    assert levels and len(levels[0]) == 1
    maxk = 2 * tdeg - 1
    mink = tdeg - 1
    all_keys = []
    def verify(level_idx, bounds):
        nodes = levels[level_idx]
        assert nodes and len(nodes) == len(bounds), (level_idx, levels, bounds)
        for node, (lo, hi) in zip(nodes, bounds):
            assert node == sorted(node) and len(set(node)) == len(node), node
            assert len(node) <= maxk, (node, tdeg)
            if level_idx > 0:
                assert len(node) >= mink, (node, tdeg)
            for k in node:
                if lo is not None:
                    assert k > lo, (k, lo, levels)
                if hi is not None:
                    assert k < hi, (k, hi, levels)
            all_keys.extend(node)
        if level_idx == len(levels) - 1:
            return
        next_bounds = []
        for node, (lo, hi) in zip(nodes, bounds):
            seps = [lo] + node + [hi]
            for i in range(len(seps) - 1):
                next_bounds.append((seps[i], seps[i + 1]))
        assert len(next_bounds) == len(levels[level_idx + 1]), (levels, next_bounds)
        verify(level_idx + 1, next_bounds)
    verify(0, [(None, None)])
    assert sorted(all_keys) == want, (all_keys, want)
    assert len(all_keys) == len(want), (all_keys, want)
    assert t.validate() is True
for _tdeg in (2, 3, 4):
    _rng = random.Random(100 + _tdeg)
    _t = BTree(_tdeg)
    _vals = list(range(-15 * _tdeg, 15 * _tdeg + 1))
    _rng.shuffle(_vals)
    _expected = set()
    for _i, _k in enumerate(_vals[:90]):
        _t.insert(_k)
        _expected.add(_k)
        if _i % 6 == 0:
            _t.insert(_k)
        assert _t.contains(_k) is True
        _ind_btree(_t, _tdeg, _expected)
    _order = list(_expected)
    _rng.shuffle(_order)
    for _k in _order:
        _t.delete(_k)
        _expected.discard(_k)
        _t.delete(_k)
        _t.delete(_k + 10000)
        assert _t.contains(_k) is False
        _ind_btree(_t, _tdeg, _expected)

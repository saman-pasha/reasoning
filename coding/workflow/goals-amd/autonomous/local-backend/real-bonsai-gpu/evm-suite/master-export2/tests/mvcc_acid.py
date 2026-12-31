import os, sys
sys.path.insert(0, os.getcwd())
from solution import MVCCStore
s = MVCCStore({'a': 1, 'b': 2})
assert s.version() == 0
assert s.snapshot() == {'a': 1, 'b': 2}
assert s.get('a') == 1 and s.get('z', 'missing') == 'missing'
t = s.begin(); t.put('c', 3)
assert t.get('c') == 3 and t.get('a') == 1
assert s.get('c', 'missing') == 'missing'
assert t.commit() is True
assert s.snapshot() == {'a': 1, 'b': 2, 'c': 3}
assert s.version() == 1
t = s.begin(); t.delete('b'); t.put('d', 4)
assert t.get('b', 'missing') == 'missing' and t.get('d') == 4
t.rollback()
assert s.get('b') == 2 and s.get('d', 'missing') == 'missing'
assert s.version() == 1
t1 = s.begin(); t2 = s.begin()
t1.put('a', 10)
assert t1.get('a') == 10 and t2.get('a') == 1
t2.put('e', 5)
assert t2.commit() is True
assert t1.get('e', 'missing') == 'missing'
assert t1.commit() is True
assert s.get('a') == 10 and s.get('e') == 5 and s.version() == 3
t1 = s.begin(); t2 = s.begin()
t1.put('a', 11); t1.put('f', 6)
assert t1.commit() is True
t2.put('a', 12); t2.put('g', 7)
assert t2.commit() is False
assert s.get('a') == 11 and s.get('f') == 6
assert s.get('g', 'missing') == 'missing'
assert s.version() == 4
t1 = s.begin(); t2 = s.begin()
t1.delete('b')
assert t1.commit() is True
t2.put('b', 22)
assert t2.commit() is False
assert s.get('b', 'missing') == 'missing'
snap = s.snapshot(); snap['a'] = 999
assert s.get('a') == 11
s2 = MVCCStore(s.snapshot())
assert s2.snapshot() == s.snapshot() and s2.version() == 0
t = s2.begin(); t.put('k', 1); t.delete('a'); assert t.commit() is True
assert s2.get('k') == 1 and s2.get('a', 'missing') == 'missing'
import random

def _mvcc_check(store, ref, version):
    assert store.version() == version, (store.version(), version)
    assert store.snapshot() == ref, (store.snapshot(), ref)
    snap = store.snapshot()
    snap["__probe__"] = 12345
    assert store.snapshot() == ref, "snapshot leaked mutable state"
_rng = random.Random(20261228)
_s = MVCCStore({"seed": 1, "keep": 2})
_ref = {"seed": 1, "keep": 2}
_ver = 0
for _round in range(80):
    _t1 = _s.begin()
    _t2 = _s.begin()
    assert _t1.get("seed", "missing") == _ref.get("seed", "missing")
    _w1 = {}
    for _ in range(_rng.randint(1, 3)):
        _k = "k%d" % _rng.randrange(8)
        if _rng.random() < 0.25:
            _t1.delete(_k)
            _w1[_k] = (False, None)
        else:
            _v = _rng.randrange(1000)
            _t1.put(_k, _v)
            _w1[_k] = (True, _v)
    for _k, (_present, _val) in _w1.items():
        assert _t1.get(_k, "missing") == (_val if _present else "missing")
    _w2 = {}
    if _rng.random() < 0.65:
        _k = "k%d" % _rng.randrange(8)
        _v = _rng.randrange(1000)
        _t2.put(_k, _v)
        _w2[_k] = (True, _v)
    assert _t1.commit() is True
    for _k, (_present, _val) in _w1.items():
        if _present:
            _ref[_k] = _val
        else:
            _ref.pop(_k, None)
    _ver += 1
    _conflict = any(_k in _w1 for _k in _w2)
    assert _t2.commit() is (not _conflict), (_round, _w1, _w2)
    if not _conflict:
        for _k, (_present, _val) in _w2.items():
            if _present:
                _ref[_k] = _val
            else:
                _ref.pop(_k, None)
        _ver += 1
    _mvcc_check(_s, _ref, _ver)
    _t3 = _s.begin()
    _t3.put("tmp_rollback", _round)
    _t3.delete("seed")
    assert _t3.get("tmp_rollback") == _round
    assert _t3.get("seed", "gone") == "gone"
    _t3.rollback()
    _mvcc_check(_s, _ref, _ver)

# mvcc_adapter.py -- ctypes adapter for the C MVCCStore backend.
# Copied to solution.py by the Cocolog class-backend runner after compiling
# mvcc.c to libmvcc.so in the same work directory.  All MVCC snapshot,
# conflict and atomic-commit semantics live in mvcc.c; this file numbers the
# Python keys, encodes values with pickle and marshals the binary snapshot
# buffer.

import ctypes
import itertools
import os
import pickle
import struct

_here = os.path.dirname(os.path.abspath(__file__))
_lib = ctypes.CDLL(os.path.join(_here, 'libmvcc.so'))

_ucp = ctypes.c_char_p
_szp = ctypes.POINTER(ctypes.c_size_t)

_lib.mv_new.argtypes = []
_lib.mv_new.restype = ctypes.c_void_p
_lib.mv_free.argtypes = [ctypes.c_void_p]
_lib.mv_free.restype = None
_lib.mv_init_put.argtypes = [ctypes.c_void_p, _ucp, ctypes.c_size_t,
                             _ucp, ctypes.c_size_t]
_lib.mv_init_put.restype = ctypes.c_int
_lib.mv_version.argtypes = [ctypes.c_void_p]
_lib.mv_version.restype = ctypes.c_longlong
_lib.mv_get.argtypes = [ctypes.c_void_p, _ucp, ctypes.c_size_t,
                        ctypes.POINTER(ctypes.c_void_p), _szp]
_lib.mv_get.restype = ctypes.c_int
_lib.mv_snapshot.argtypes = [ctypes.c_void_p, _szp]
_lib.mv_snapshot.restype = ctypes.c_void_p
_lib.mv_begin.argtypes = [ctypes.c_void_p]
_lib.mv_begin.restype = ctypes.c_void_p
_lib.mv_tx_get.argtypes = [ctypes.c_void_p, _ucp, ctypes.c_size_t,
                           ctypes.POINTER(ctypes.c_void_p), _szp]
_lib.mv_tx_get.restype = ctypes.c_int
_lib.mv_tx_put.argtypes = [ctypes.c_void_p, _ucp, ctypes.c_size_t,
                           _ucp, ctypes.c_size_t]
_lib.mv_tx_put.restype = ctypes.c_int
_lib.mv_tx_delete.argtypes = [ctypes.c_void_p, _ucp, ctypes.c_size_t]
_lib.mv_tx_delete.restype = ctypes.c_int
_lib.mv_tx_commit.argtypes = [ctypes.c_void_p]
_lib.mv_tx_commit.restype = ctypes.c_int
_lib.mv_tx_rollback.argtypes = [ctypes.c_void_p]
_lib.mv_tx_rollback.restype = None
_lib.mv_tx_free.argtypes = [ctypes.c_void_p]
_lib.mv_tx_free.restype = None
_lib.mv_free_text.argtypes = [ctypes.c_void_p]
_lib.mv_free_text.restype = None


def _enc(obj):
    return pickle.dumps(obj, protocol=4)


def _dec(raw):
    return pickle.loads(raw)


def _done(rc):
    if rc < 0:
        raise MemoryError('C MVCC transaction has no memory; nothing was changed')
    return bool(rc)


class MVCCStore:
    def __init__(self, initial=None):
        self._keys = {}
        self._numbers = itertools.count()
        self._h = _lib.mv_new()
        if not self._h:
            raise MemoryError('C MVCCStore allocation failed')
        if initial:
            for key, value in initial.items():
                kb = self._key(key)
                vb = _enc(value)
                if not _lib.mv_init_put(self._h, kb, len(kb), vb, len(vb)):
                    raise MemoryError('C MVCCStore allocation failed')

    # The bytes that stand for a key: a number.  Python's own dict finds it,
    # so equal keys are one key and different keys are two, whatever their
    # pickles are (equal tuples can have two pickles, two objects one).
    def _key(self, key):
        return self._keys.setdefault(key, b'%d' % next(self._numbers))

    def __del__(self):
        h = getattr(self, '_h', None)
        if h:
            try:
                _lib.mv_free(h)
            except Exception:
                pass
            self._h = None

    def version(self):
        return int(_lib.mv_version(self._h))

    def begin(self):
        txh = _lib.mv_begin(self._h)
        if not txh:
            raise MemoryError('C MVCC transaction allocation failed')
        return _Transaction(self, txh)

    def get(self, key, default=None):
        kb = self._keys.get(key)
        if kb is None:
            return default
        out = ctypes.c_void_p()
        n = ctypes.c_size_t(0)
        present = _lib.mv_get(self._h, kb, len(kb), ctypes.byref(out),
                              ctypes.byref(n))
        if not present:
            return default
        return _dec(ctypes.string_at(out.value, n.value))

    def snapshot(self):
        n = ctypes.c_size_t(0)
        ptr = _lib.mv_snapshot(self._h, ctypes.byref(n))
        if not ptr:
            raise MemoryError('C MVCC snapshot allocation failed')
        try:
            buf = ctypes.string_at(ptr, n.value)
        finally:
            _lib.mv_free_text(ptr)
        off = 0

        def u32():
            nonlocal off
            if off + 4 > len(buf):
                raise RuntimeError('truncated MVCC snapshot')
            (v,) = struct.unpack_from('<I', buf, off)
            off += 4
            return v

        count = u32()
        keys = {kb: key for key, kb in self._keys.items()}
        result = {}
        for _ in range(count):
            klen = u32()
            vlen = u32()
            if off + klen + vlen > len(buf):
                raise RuntimeError('truncated MVCC snapshot entry')
            key = keys[buf[off:off + klen]]
            off += klen
            val = _dec(buf[off:off + vlen])
            off += vlen
            result[key] = val
        if off != len(buf):
            raise RuntimeError('trailing MVCC snapshot bytes')
        return result


class _Transaction:
    def __init__(self, store, txh):
        self._store = store
        self._h = txh

    def __del__(self):
        h = getattr(self, '_h', None)
        if h:
            try:
                _lib.mv_tx_free(h)
            except Exception:
                pass
            self._h = None

    def get(self, key, default=None):
        kb = self._store._keys.get(key)
        if kb is None:
            return default
        out = ctypes.c_void_p()
        n = ctypes.c_size_t(0)
        present = _lib.mv_tx_get(self._h, kb, len(kb), ctypes.byref(out),
                                 ctypes.byref(n))
        if not present:
            return default
        return _dec(ctypes.string_at(out.value, n.value))

    def put(self, key, value):
        kb = self._store._key(key)
        vb = _enc(value)
        _done(_lib.mv_tx_put(self._h, kb, len(kb), vb, len(vb)))

    def delete(self, key):
        kb = self._store._key(key)
        _done(_lib.mv_tx_delete(self._h, kb, len(kb)))

    def commit(self):
        return _done(_lib.mv_tx_commit(self._h))

    def rollback(self):
        _lib.mv_tx_rollback(self._h)

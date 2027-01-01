# btree_adapter.py -- ctypes adapter for the C BTree backend.
# Copied to solution.py by the Cocolog class-backend runner after compiling
# btree.c to libbtree.so in the same work directory.  All BTree semantics
# live in btree.c; this file only marshals arguments and JSON observations.

import ctypes
import json
import os

_here = os.path.dirname(os.path.abspath(__file__))
_lib = ctypes.CDLL(os.path.join(_here, 'libbtree.so'))

_lib.bt_new.argtypes = [ctypes.c_int]
_lib.bt_new.restype = ctypes.c_void_p
_lib.bt_free.argtypes = [ctypes.c_void_p]
_lib.bt_free.restype = None
_lib.bt_insert.argtypes = [ctypes.c_void_p, ctypes.c_int64]
_lib.bt_insert.restype = ctypes.c_int
_lib.bt_contains.argtypes = [ctypes.c_void_p, ctypes.c_int64]
_lib.bt_contains.restype = ctypes.c_int
_lib.bt_delete.argtypes = [ctypes.c_void_p, ctypes.c_int64]
_lib.bt_delete.restype = None
_lib.bt_height.argtypes = [ctypes.c_void_p]
_lib.bt_height.restype = ctypes.c_int
_lib.bt_validate.argtypes = [ctypes.c_void_p]
_lib.bt_validate.restype = ctypes.c_int
_lib.bt_keys_json.argtypes = [ctypes.c_void_p]
_lib.bt_keys_json.restype = ctypes.c_void_p
_lib.bt_levels_json.argtypes = [ctypes.c_void_p]
_lib.bt_levels_json.restype = ctypes.c_void_p
_lib.bt_free_text.argtypes = [ctypes.c_void_p]
_lib.bt_free_text.restype = None

_LL_MIN = -(1 << 63)
_LL_MAX = (1 << 63) - 1


def _as_i64(key):
    if not isinstance(key, int) or isinstance(key, bool):
        raise TypeError('BTree key must be int')
    if key < _LL_MIN or key > _LL_MAX:
        raise OverflowError('BTree key outside C int64 range')
    return int(key)


def _take_json(ptr):
    if not ptr:
        raise MemoryError('C BTree failed to build JSON observation')
    try:
        return json.loads(ctypes.string_at(ptr).decode('ascii'))
    finally:
        _lib.bt_free_text(ptr)


class BTree:
    def __init__(self, t=2):
        if t < 2:
            raise ValueError('minimum degree must be at least 2')
        self.t = int(t)
        self._h = _lib.bt_new(self.t)
        if not self._h:
            raise ValueError('unsupported minimum degree')

    def __del__(self):
        h = getattr(self, '_h', None)
        if h:
            try:
                _lib.bt_free(h)
            except Exception:
                pass
            self._h = None

    def insert(self, key):
        k = _as_i64(key)
        if _lib.bt_insert(self._h, k) < 0:
            raise MemoryError('C BTree has no memory for the key')

    def contains(self, key):
        k = _as_i64(key)
        return bool(_lib.bt_contains(self._h, k))

    def delete(self, key):
        k = _as_i64(key)
        _lib.bt_delete(self._h, k)

    def keys(self):
        return _take_json(_lib.bt_keys_json(self._h))

    def height(self):
        return int(_lib.bt_height(self._h))

    def to_levels(self):
        return _take_json(_lib.bt_levels_json(self._h))

    def validate(self):
        return bool(_lib.bt_validate(self._h))

# mvcc_adapter.py -- persistent-process adapter for the Cocolog MVCCStore backend.
# Copied to solution.py by the Cocolog class-backend runner alongside
# mvcc.pl and mvcc_server.pl.  All MVCC semantics run in the Cocolog
# process; a Python key is its number and a value its hex-encoded pickle,
# both carried as opaque JSON strings over the line protocol.

import atexit
import itertools
import json
import os
import pickle
import shutil
import subprocess

_here = os.path.dirname(os.path.abspath(__file__))

_proc = None
_dropped = []           # the requests that free what the program dropped


def _cocolog():
    exe = os.environ.get('COCOLOG_BIN') or shutil.which('cocolog')
    if not exe:
        raise RuntimeError('no cocolog: set COCOLOG_BIN to the binary, '
                           'or put cocolog on the PATH')
    return exe


def _start():
    global _proc
    if _proc is None:
        _proc = subprocess.Popen(
            [_cocolog(), '-s', os.path.join(_here, 'mvcc_server.pl')],
            cwd=_here,
            stdin=subprocess.PIPE,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
        )
        atexit.register(_stop)
    return _proc


def _stop():
    global _proc
    p = _proc
    _proc = None
    if p is not None:
        try:
            if p.stdin:
                p.stdin.close()
            p.wait(timeout=2)
        except Exception:
            try:
                p.kill()
            except Exception:
                pass


# A dropped object is freed with the next request and not by its __del__:
# that can run while a request waits for its answer.
def _rpc(req):
    while _dropped:
        _send(_dropped.pop())
    return _send(req)


def _send(req):
    p = _start()
    try:
        line = json.dumps(req, separators=(',', ':')) + '\n'
        p.stdin.write(line.encode('utf-8'))
        p.stdin.flush()
        raw = p.stdout.readline()
        if not raw:
            err = b''
            try:
                err = p.communicate(timeout=2)[1]
            except Exception:
                pass
            raise RuntimeError('Cocolog MVCC server closed: ' +
                               err.decode('utf-8', 'replace'))
        resp = json.loads(raw.decode('utf-8'))
    except (BrokenPipeError, OSError) as exc:
        raise RuntimeError('Cocolog MVCC server I/O failed: %s' % (exc,))
    if not resp.get('ok'):
        raise RuntimeError('Cocolog MVCC error: ' +
                           str(resp.get('error', 'unknown')))
    return resp


def _enc(obj):
    return pickle.dumps(obj, protocol=4).hex()


def _dec(hexstr):
    return pickle.loads(bytes.fromhex(hexstr))


class MVCCStore:
    def __init__(self, initial=None):
        self._keys = {}
        self._numbers = itertools.count()
        pairs = []
        if initial:
            for key, value in initial.items():
                pairs.append([self._key(key), _enc(value)])
        self._id = _rpc({'op': 'new', 'initial': pairs})['id']

    def __del__(self, drop=_dropped.append):
        if hasattr(self, '_id'):
            drop({'op': 'free', 'id': self._id})

    # The text that stands for a key: a number.  Python's own dict finds it,
    # so equal keys are one key and different keys are two, whatever their
    # pickles are (equal tuples can have two pickles, two objects one).
    def _key(self, key):
        return self._keys.setdefault(key, str(next(self._numbers)))

    def version(self):
        return int(_rpc({'op': 'version', 'id': self._id})['value'])

    def begin(self):
        txid = _rpc({'op': 'begin', 'id': self._id})['id']
        return _Transaction(self, txid)

    def get(self, key, default=None):
        k = self._keys.get(key)
        if k is None:
            return default
        resp = _rpc({'op': 'get', 'id': self._id, 'key': k})
        if not resp.get('present'):
            return default
        return _dec(resp['value'])

    def snapshot(self):
        pairs = _rpc({'op': 'snapshot', 'id': self._id})['value']
        keys = {k: key for key, k in self._keys.items()}
        return {keys[k]: _dec(vhex) for k, vhex in pairs}


class _Transaction:
    def __init__(self, store, txid):
        self._store = store
        self._id = txid

    def __del__(self, drop=_dropped.append):
        drop({'op': 'tx_free', 'tx': self._id})

    def get(self, key, default=None):
        k = self._store._keys.get(key)
        if k is None:
            return default
        resp = _rpc({'op': 'tx_get', 'tx': self._id, 'key': k})
        if not resp.get('present'):
            return default
        return _dec(resp['value'])

    def put(self, key, value):
        _rpc({'op': 'tx_put', 'tx': self._id,
              'key': self._store._key(key), 'value': _enc(value)})

    def delete(self, key):
        _rpc({'op': 'tx_delete', 'tx': self._id,
              'key': self._store._key(key)})

    def commit(self):
        return bool(_rpc({'op': 'tx_commit', 'tx': self._id})['value'])

    def rollback(self):
        _rpc({'op': 'tx_rollback', 'tx': self._id})

# mvcc_adapter.py -- persistent-process adapter for the Cocolog MVCCStore backend.
# Copied to solution.py by the Cocolog class-backend runner alongside
# mvcc.pl and mvcc_server.pl.  All MVCC semantics run in the Cocolog
# process; Python keys/values are hex-encoded pickle strings carried as
# opaque JSON strings over the line protocol.

import atexit
import json
import os
import pickle
import subprocess

_here = os.path.dirname(os.path.abspath(__file__))
_cocolog = os.environ.get('COCOLOG_BIN', '/root/work/cocolog/cocolog')
_env = os.environ.copy()
_env.setdefault('COCOLOG_LIBRARY', '/root/work:/root/work/cocolog/library')

_proc = None


def _start():
    global _proc
    if _proc is None:
        _proc = subprocess.Popen(
            [_cocolog, '-s', os.path.join(_here, 'mvcc_server.pl')],
            cwd=_here,
            stdin=subprocess.PIPE,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            env=_env,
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


def _rpc(req):
    p = _start()
    try:
        line = json.dumps(req, separators=(',', ':')) + '\n'
        p.stdin.write(line.encode('utf-8'))
        p.stdin.flush()
        raw = p.stdout.readline()
        if not raw:
            err = b''
            try:
                err = p.stderr.read() if p.poll() is not None else b''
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
        pairs = []
        if initial:
            for key, value in initial.items():
                pairs.append([_enc(key), _enc(value)])
        self._id = _rpc({'op': 'new', 'initial': pairs})['id']

    def version(self):
        return int(_rpc({'op': 'version', 'id': self._id})['value'])

    def begin(self):
        txid = _rpc({'op': 'begin', 'id': self._id})['id']
        return _Transaction(self, txid)

    def get(self, key, default=None):
        resp = _rpc({'op': 'get', 'id': self._id, 'key': _enc(key)})
        if not resp.get('present'):
            return default
        return _dec(resp['value'])

    def snapshot(self):
        pairs = _rpc({'op': 'snapshot', 'id': self._id})['value']
        result = {}
        for khex, vhex in pairs:
            result[_dec(khex)] = _dec(vhex)
        return result


class _Transaction:
    def __init__(self, store, txid):
        self._store = store
        self._id = txid

    def get(self, key, default=None):
        resp = _rpc({'op': 'tx_get', 'tx': self._id, 'key': _enc(key)})
        if not resp.get('present'):
            return default
        return _dec(resp['value'])

    def put(self, key, value):
        _rpc({'op': 'tx_put', 'tx': self._id,
              'key': _enc(key), 'value': _enc(value)})

    def delete(self, key):
        _rpc({'op': 'tx_delete', 'tx': self._id, 'key': _enc(key)})

    def commit(self):
        return bool(_rpc({'op': 'tx_commit', 'tx': self._id})['value'])

    def rollback(self):
        _rpc({'op': 'tx_rollback', 'tx': self._id})

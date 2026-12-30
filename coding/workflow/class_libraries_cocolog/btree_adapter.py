# btree_adapter.py -- persistent-process adapter for the Cocolog BTree backend.
# Copied to solution.py by the Cocolog class-backend runner alongside
# btree.pl and btree_server.pl.  Every method is a JSON request to the
# Cocolog process; all BTree logic runs in the Cocolog implementation.

import atexit
import json
import os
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
            [_cocolog, '-s', os.path.join(_here, 'btree_server.pl')],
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
            raise RuntimeError('Cocolog BTree server closed: ' +
                               err.decode('utf-8', 'replace'))
        resp = json.loads(raw.decode('utf-8'))
    except (BrokenPipeError, OSError) as exc:
        raise RuntimeError('Cocolog BTree server I/O failed: %s' % (exc,))
    if not resp.get('ok'):
        raise RuntimeError('Cocolog BTree error: ' +
                           str(resp.get('error', 'unknown')))
    return resp


class BTree:
    def __init__(self, t=2):
        if t < 2:
            raise ValueError('minimum degree must be at least 2')
        self.t = int(t)
        self._id = _rpc({'op': 'new', 't': self.t})['id']

    def insert(self, key):
        _rpc({'op': 'insert', 'id': self._id, 'key': key})

    def contains(self, key):
        return bool(_rpc({'op': 'contains', 'id': self._id, 'key': key})['value'])

    def delete(self, key):
        _rpc({'op': 'delete', 'id': self._id, 'key': key})

    def keys(self):
        return list(_rpc({'op': 'keys', 'id': self._id})['value'])

    def height(self):
        return int(_rpc({'op': 'height', 'id': self._id})['value'])

    def to_levels(self):
        return _rpc({'op': 'to_levels', 'id': self._id})['value']

    def validate(self):
        return bool(_rpc({'op': 'validate', 'id': self._id})['value'])

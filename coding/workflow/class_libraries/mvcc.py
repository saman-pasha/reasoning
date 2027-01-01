# mvcc.py -- reasoning-owned Python class library for MVCC/ACID contracts.
# Carried by bugyguard's class-kernel path; the model is not asked for code.
# A value is any Python object, and the store keeps the object that the caller
# gave: it makes no copy, which a lock or an open file does not have.


class MVCCStore:
    def __init__(self, initial=None):
        self._version = 0
        self._history = {}
        if initial:
            for key, value in initial.items():
                self._history[key] = [(0, True, value)]

    def version(self):
        return self._version

    def begin(self):
        return _Transaction(self, self._version)

    def _latest(self, key, upto):
        hist = self._history.get(key)
        if not hist:
            return False, None
        present, value = False, None
        for ver, has_value, val in hist:
            if ver <= upto:
                present, value = has_value, val
            else:
                break
        return present, value

    def get(self, key, default=None):
        present, value = self._latest(key, self._version)
        return value if present else default

    def snapshot(self):
        result = {}
        for key in self._history:
            present, value = self._latest(key, self._version)
            if present:
                result[key] = value
        return result

    def _commit(self, tx):
        if tx._closed:
            return False
        for key in tx._writes:
            hist = self._history.get(key)
            if hist and hist[-1][0] > tx._version:
                tx._writes = {}
                tx._closed = True
                return False
        self._version += 1
        ver = self._version
        for key, (present, value) in tx._writes.items():
            hist = self._history.setdefault(key, [])
            if present:
                hist.append((ver, True, value))
            else:
                hist.append((ver, False, None))
        tx._writes = {}
        tx._closed = True
        return True


class _Transaction:
    def __init__(self, store, version):
        self._store = store
        self._version = version
        self._writes = {}
        self._closed = False

    def get(self, key, default=None):
        if key in self._writes:
            present, value = self._writes[key]
        else:
            present, value = self._store._latest(key, self._version)
        return value if present else default

    def put(self, key, value):
        if self._closed:
            return
        self._writes[key] = (True, value)

    def delete(self, key):
        if self._closed:
            return
        self._writes[key] = (False, None)

    def commit(self):
        return self._store._commit(self)

    def rollback(self):
        if not self._closed:
            self._writes = {}
            self._closed = True

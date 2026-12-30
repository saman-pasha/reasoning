class ProgramError(Exception):
    def __init__(self, kind):
        super().__init__(kind)
        self.kind = kind

_INT_MIN = -9223372036854775808
_INT_MAX = 9223372036854775807

def _i(x):
    if x < _INT_MIN or x > _INT_MAX:
        raise ProgramError('int_overflow')
    return x

def _f(x):
    if x != x or x == float('inf') or x == float('-inf'):
        raise ProgramError('float_overflow')
    return x

def _div(a, b):
    if b == 0 or b == 0.0:
        raise ProgramError('zero_division')
    return _f(float(a) / float(b))

def _quot(a, b):
    if b == 0:
        raise ProgramError('zero_division')
    if a == _INT_MIN and b == -1:
        raise ProgramError('int_overflow')
    q = abs(a) // abs(b)
    if (a < 0) != (b < 0):
        q = -q
    return q

def _rem(a, b):
    if b == 0:
        raise ProgramError('zero_division')
    r = abs(a) % abs(b)
    if a < 0:
        r = -r
    return r

def _neg_i(x):
    if x == _INT_MIN:
        raise ProgramError('int_overflow')
    return -x

def _abs_i(x):
    if x == _INT_MIN:
        raise ProgramError('int_overflow')
    return abs(x)

def _trunc(x):
    if x < -9223372036854775808.0 or x >= 9223372036854775808.0:
        raise ProgramError('int_overflow')
    return int(x)

def _get(l, i):
    if i < 0 or i >= len(l):
        raise ProgramError('index_error')
    return l[i]

def _set(l, i, v):
    if i < 0 or i >= len(l):
        raise ProgramError('index_error')
    r = list(l)
    r[i] = v
    return r

def _insert(l, i, v):
    if i < 0 or i > len(l):
        raise ProgramError('index_error')
    return list(l[:i]) + [v] + list(l[i:])

def _remove(l, i):
    if i < 0 or i >= len(l):
        raise ProgramError('index_error')
    return list(l[:i]) + list(l[i+1:])

def _sublist(l, i, j):
    if i < 0 or j < i or j > len(l):
        raise ProgramError('index_error')
    return list(l[i:j])

def _lconcat(a, b):
    return list(a) + list(b)

def _leq(a, b):
    if len(a) != len(b):
        return False
    for x, y in zip(a, b):
        if x != y:
            return False
    return True

class Counter:

    def __init__(self):
        self.count = 0

    def increment(self, p_step: int) -> int:
        f_count = self.count
        if not (((p_step) >= (0))):
            raise ProgramError('negative_step')
        f_count = _i((f_count) + (p_step))
        self.count = f_count
        return f_count

    def reset(self) -> None:
        f_count = self.count
        f_count = 0
        self.count = f_count
        return None

    def value(self) -> int:
        f_count = self.count
        self.count = f_count
        return f_count



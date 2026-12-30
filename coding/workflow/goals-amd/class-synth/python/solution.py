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

    def apply(self, p_step: int) -> int:
        f_count = self.count
        if not (((p_step) >= (0))):
            raise ProgramError('negative_step')
        if ((p_step) > (10)):
            f_count = _i((f_count) + (10))
        else:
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


class BankAccount:

    def __init__(self):
        self.balance = 0

    def deposit(self, p_amount: int) -> int:
        f_balance = self.balance
        if not (((p_amount) > (0))):
            raise ProgramError('invalid_amount')
        f_balance = _i((f_balance) + (p_amount))
        self.balance = f_balance
        return f_balance

    def withdraw(self, p_amount: int) -> int:
        f_balance = self.balance
        if not (((p_amount) > (0))):
            raise ProgramError('invalid_amount')
        if not (((f_balance) >= (p_amount))):
            raise ProgramError('insufficient_funds')
        f_balance = _i((f_balance) - (p_amount))
        self.balance = f_balance
        return f_balance

    def get_balance(self) -> int:
        f_balance = self.balance
        self.balance = f_balance
        return f_balance


class Point:

    def __init__(self):
        self.x = 0
        self.y = 0

    def move(self, p_dx: int, p_dy: int) -> None:
        f_x = self.x
        f_y = self.y
        f_x = _i((f_x) + (p_dx))
        f_y = _i((f_y) + (p_dy))
        self.x = f_x
        self.y = f_y
        return None

    def move_to(self, p_nx: int, p_ny: int) -> None:
        f_x = self.x
        f_y = self.y
        f_x = p_nx
        f_y = p_ny
        self.x = f_x
        self.y = f_y
        return None

    def norm1(self) -> int:
        f_x = self.x
        f_y = self.y
        self.x = f_x
        self.y = f_y
        return _i((_abs_i(f_x)) + (_abs_i(f_y)))

    def get_x(self) -> int:
        f_x = self.x
        f_y = self.y
        self.x = f_x
        self.y = f_y
        return f_x

    def get_y(self) -> int:
        f_x = self.x
        f_y = self.y
        self.x = f_x
        self.y = f_y
        return f_y


class Stack:

    def __init__(self):
        self.items = list([])

    def push(self, p_value: int) -> int:
        f_items = list(self.items)
        f_items = _insert(f_items, len(f_items), p_value)
        self.items = list(f_items)
        return len(f_items)

    def pop(self) -> int:
        f_items = list(self.items)
        if not (((len(f_items)) > (0))):
            raise ProgramError('empty_stack')
        l_top = _get(f_items, _i((len(f_items)) - (1)))
        f_items = _remove(f_items, _i((len(f_items)) - (1)))
        self.items = list(f_items)
        return l_top

    def size(self) -> int:
        f_items = list(self.items)
        self.items = list(f_items)
        return len(f_items)

    def clear(self) -> None:
        f_items = list(self.items)
        f_items = []
        self.items = list(f_items)
        return None


class Meter:

    def __init__(self):
        self.value = 0.0
        self.label = 'm'

    def add(self, p_delta: float) -> float:
        f_value = self.value
        f_label = self.label
        f_value = _f((f_value) + (p_delta))
        self.value = f_value
        self.label = f_label
        return f_value

    def scale(self, p_factor: float) -> float:
        f_value = self.value
        f_label = self.label
        f_value = _f((f_value) * (p_factor))
        self.value = f_value
        self.label = f_label
        return f_value

    def relabel(self, p_prefix: str) -> str:
        f_value = self.value
        f_label = self.label
        f_label = ((p_prefix) + (f_label))
        self.value = f_value
        self.label = f_label
        return f_label

    def get_value(self) -> float:
        f_value = self.value
        f_label = self.label
        self.value = f_value
        self.label = f_label
        return f_value

    def get_label(self) -> str:
        f_value = self.value
        f_label = self.label
        self.value = f_value
        self.label = f_label
        return f_label


class Switch:

    def __init__(self):
        self.flag = False

    def flip(self) -> bool:
        f_flag = self.flag
        f_flag = (not (f_flag))
        self.flag = f_flag
        return f_flag

    def set(self, p_value: bool) -> bool:
        f_flag = self.flag
        f_flag = p_value
        self.flag = f_flag
        return f_flag

    def get(self) -> bool:
        f_flag = self.flag
        self.flag = f_flag
        return f_flag



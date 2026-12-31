# double.py -- written by the reasoning library's Python writer
# (coding/compiler/python.pl) from the program IR. Change the IR, not
# this file.
#
# An int is a 64-bit integer: a result past it raises
# ProgramError('int_overflow'). A float that is not finite raises
# ProgramError('float_overflow'). quot truncates toward zero and rem
# has the sign of its left side; a division by zero raises
# ProgramError('zero_division'). An int beside a float is made a
# float first.

import math


class ProgramError(Exception):
    """An error the program raises; kind is its name."""

    def __init__(self, kind):
        super().__init__(kind)
        self.kind = kind


def _i(v):
    if v < -9223372036854775808 or v > 9223372036854775807:
        raise ProgramError('int_overflow')
    return v


def _f(v):
    if math.isinf(v) or math.isnan(v):
        raise ProgramError('float_overflow')
    return v


def _div(a, b):
    if b == 0:
        raise ProgramError('zero_division')
    return _f(a / b)


def _quot(a, b):
    if b == 0:
        raise ProgramError('zero_division')
    q = abs(a) // abs(b)
    return _i(q if (a < 0) == (b < 0) else -q)


def _rem(a, b):
    if b == 0:
        raise ProgramError('zero_division')
    r = abs(a) % abs(b)
    return -r if a < 0 else r


def _trunc(x):
    return _i(int(x))


def double(n: int) -> int:
    if n < -1000000000:
        raise ProgramError('out_of_range')
    if n > 1000000000:
        raise ProgramError('out_of_range')
    return _i(n * 2)

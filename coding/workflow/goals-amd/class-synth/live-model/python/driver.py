import importlib.util
import os

_here = os.path.dirname(os.path.abspath(__file__))
_spec = importlib.util.spec_from_file_location("solution", os.path.join(_here, "solution.py"))
_m = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(_m)

def _q(s):
    out = chr(34)
    for ch in s:
        o = ord(ch)
        if ch == chr(92): out += chr(92) + chr(92)
        elif ch == chr(34): out += chr(92) + chr(34)
        elif ch == chr(10): out += chr(92) + chr(110)
        elif ch == chr(9): out += chr(92) + chr(116)
        elif ch == chr(13): out += chr(92) + chr(114)
        elif 32 <= o <= 126: out += ch
        else: out += chr(92) + "x" + format(o, "x") + chr(92)
    return out + chr(34)

def _fmt(v):
    if isinstance(v, bool): return "true" if v else "false"
    if isinstance(v, str): return _q(v)
    if isinstance(v, float):
        s = repr(v)
        if "e" in s:
            m, e = s.split("e")
            if "." not in m: m += ".0"
            s = m + "e" + e
        return s
    if isinstance(v, list): return "[" + ",".join(_fmt(x) for x in v) + "]"
    return str(v)


def _scenario_livecounterbasic():
    obj = _m.Counter()
    try:
        r = obj.value()
        print("case(1, value(" + _fmt(r) + "))")
    except _m.ProgramError as e:
        print("case(1, raised(" + e.kind + "))")
    try:
        r = obj.increment(3)
        print("case(2, value(" + _fmt(r) + "))")
    except _m.ProgramError as e:
        print("case(2, raised(" + e.kind + "))")
    try:
        r = obj.increment(2)
        print("case(3, value(" + _fmt(r) + "))")
    except _m.ProgramError as e:
        print("case(3, raised(" + e.kind + "))")
    try:
        r = obj.increment((-1))
        print("case(4, value(" + _fmt(r) + "))")
    except _m.ProgramError as e:
        print("case(4, raised(" + e.kind + "))")
    try:
        r = obj.value()
        print("case(5, value(" + _fmt(r) + "))")
    except _m.ProgramError as e:
        print("case(5, raised(" + e.kind + "))")
    try:
        obj.reset()
        print("case(6, value(none))")
    except _m.ProgramError as e:
        print("case(6, raised(" + e.kind + "))")
    try:
        r = obj.value()
        print("case(7, value(" + _fmt(r) + "))")
    except _m.ProgramError as e:
        print("case(7, raised(" + e.kind + "))")


if __name__ == "__main__":
    _scenario_livecounterbasic()


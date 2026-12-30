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


def _scenario_counterbasic():
    obj = _m.Counter()
    try:
        r = obj.increment(3)
        print("case(1, value(" + _fmt(r) + "))")
    except _m.ProgramError as e:
        print("case(1, raised(" + e.kind + "))")
    try:
        r = obj.increment(2)
        print("case(2, value(" + _fmt(r) + "))")
    except _m.ProgramError as e:
        print("case(2, raised(" + e.kind + "))")
    try:
        r = obj.value()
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

def _scenario_counterapply():
    obj = _m.Counter()
    try:
        r = obj.apply(20)
        print("case(8, value(" + _fmt(r) + "))")
    except _m.ProgramError as e:
        print("case(8, raised(" + e.kind + "))")
    try:
        r = obj.apply(3)
        print("case(9, value(" + _fmt(r) + "))")
    except _m.ProgramError as e:
        print("case(9, raised(" + e.kind + "))")
    try:
        r = obj.apply((-1))
        print("case(10, value(" + _fmt(r) + "))")
    except _m.ProgramError as e:
        print("case(10, raised(" + e.kind + "))")
    try:
        r = obj.value()
        print("case(11, value(" + _fmt(r) + "))")
    except _m.ProgramError as e:
        print("case(11, raised(" + e.kind + "))")

def _scenario_bankaccount():
    obj = _m.BankAccount()
    try:
        r = obj.get_balance()
        print("case(12, value(" + _fmt(r) + "))")
    except _m.ProgramError as e:
        print("case(12, raised(" + e.kind + "))")
    try:
        r = obj.deposit(100)
        print("case(13, value(" + _fmt(r) + "))")
    except _m.ProgramError as e:
        print("case(13, raised(" + e.kind + "))")
    try:
        r = obj.deposit(50)
        print("case(14, value(" + _fmt(r) + "))")
    except _m.ProgramError as e:
        print("case(14, raised(" + e.kind + "))")
    try:
        r = obj.deposit((-5))
        print("case(15, value(" + _fmt(r) + "))")
    except _m.ProgramError as e:
        print("case(15, raised(" + e.kind + "))")
    try:
        r = obj.deposit(0)
        print("case(16, value(" + _fmt(r) + "))")
    except _m.ProgramError as e:
        print("case(16, raised(" + e.kind + "))")
    try:
        r = obj.withdraw(40)
        print("case(17, value(" + _fmt(r) + "))")
    except _m.ProgramError as e:
        print("case(17, raised(" + e.kind + "))")
    try:
        r = obj.withdraw(1000)
        print("case(18, value(" + _fmt(r) + "))")
    except _m.ProgramError as e:
        print("case(18, raised(" + e.kind + "))")
    try:
        r = obj.withdraw((-1))
        print("case(19, value(" + _fmt(r) + "))")
    except _m.ProgramError as e:
        print("case(19, raised(" + e.kind + "))")
    try:
        r = obj.get_balance()
        print("case(20, value(" + _fmt(r) + "))")
    except _m.ProgramError as e:
        print("case(20, raised(" + e.kind + "))")
    try:
        r = obj.withdraw(110)
        print("case(21, value(" + _fmt(r) + "))")
    except _m.ProgramError as e:
        print("case(21, raised(" + e.kind + "))")

def _scenario_pointmoves():
    obj = _m.Point()
    try:
        r = obj.norm1()
        print("case(22, value(" + _fmt(r) + "))")
    except _m.ProgramError as e:
        print("case(22, raised(" + e.kind + "))")
    try:
        obj.move(3, (-4))
        print("case(23, value(none))")
    except _m.ProgramError as e:
        print("case(23, raised(" + e.kind + "))")
    try:
        r = obj.get_x()
        print("case(24, value(" + _fmt(r) + "))")
    except _m.ProgramError as e:
        print("case(24, raised(" + e.kind + "))")
    try:
        r = obj.get_y()
        print("case(25, value(" + _fmt(r) + "))")
    except _m.ProgramError as e:
        print("case(25, raised(" + e.kind + "))")
    try:
        r = obj.norm1()
        print("case(26, value(" + _fmt(r) + "))")
    except _m.ProgramError as e:
        print("case(26, raised(" + e.kind + "))")
    try:
        obj.move_to((-2), 5)
        print("case(27, value(none))")
    except _m.ProgramError as e:
        print("case(27, raised(" + e.kind + "))")
    try:
        r = obj.norm1()
        print("case(28, value(" + _fmt(r) + "))")
    except _m.ProgramError as e:
        print("case(28, raised(" + e.kind + "))")
    try:
        obj.move(0, 0)
        print("case(29, value(none))")
    except _m.ProgramError as e:
        print("case(29, raised(" + e.kind + "))")
    try:
        r = obj.get_x()
        print("case(30, value(" + _fmt(r) + "))")
    except _m.ProgramError as e:
        print("case(30, raised(" + e.kind + "))")

def _scenario_stackops():
    obj = _m.Stack()
    try:
        r = obj.size()
        print("case(31, value(" + _fmt(r) + "))")
    except _m.ProgramError as e:
        print("case(31, raised(" + e.kind + "))")
    try:
        r = obj.pop()
        print("case(32, value(" + _fmt(r) + "))")
    except _m.ProgramError as e:
        print("case(32, raised(" + e.kind + "))")
    try:
        r = obj.push(10)
        print("case(33, value(" + _fmt(r) + "))")
    except _m.ProgramError as e:
        print("case(33, raised(" + e.kind + "))")
    try:
        r = obj.push(20)
        print("case(34, value(" + _fmt(r) + "))")
    except _m.ProgramError as e:
        print("case(34, raised(" + e.kind + "))")
    try:
        r = obj.size()
        print("case(35, value(" + _fmt(r) + "))")
    except _m.ProgramError as e:
        print("case(35, raised(" + e.kind + "))")
    try:
        r = obj.pop()
        print("case(36, value(" + _fmt(r) + "))")
    except _m.ProgramError as e:
        print("case(36, raised(" + e.kind + "))")
    try:
        r = obj.pop()
        print("case(37, value(" + _fmt(r) + "))")
    except _m.ProgramError as e:
        print("case(37, raised(" + e.kind + "))")
    try:
        r = obj.pop()
        print("case(38, value(" + _fmt(r) + "))")
    except _m.ProgramError as e:
        print("case(38, raised(" + e.kind + "))")
    try:
        r = obj.size()
        print("case(39, value(" + _fmt(r) + "))")
    except _m.ProgramError as e:
        print("case(39, raised(" + e.kind + "))")
    try:
        r = obj.push(7)
        print("case(40, value(" + _fmt(r) + "))")
    except _m.ProgramError as e:
        print("case(40, raised(" + e.kind + "))")
    try:
        obj.clear()
        print("case(41, value(none))")
    except _m.ProgramError as e:
        print("case(41, raised(" + e.kind + "))")
    try:
        r = obj.size()
        print("case(42, value(" + _fmt(r) + "))")
    except _m.ProgramError as e:
        print("case(42, raised(" + e.kind + "))")

def _scenario_meterops():
    obj = _m.Meter()
    try:
        r = obj.get_value()
        print("case(43, value(" + _fmt(r) + "))")
    except _m.ProgramError as e:
        print("case(43, raised(" + e.kind + "))")
    try:
        r = obj.get_label()
        print("case(44, value(" + _fmt(r) + "))")
    except _m.ProgramError as e:
        print("case(44, raised(" + e.kind + "))")
    try:
        r = obj.add(2.5)
        print("case(45, value(" + _fmt(r) + "))")
    except _m.ProgramError as e:
        print("case(45, raised(" + e.kind + "))")
    try:
        r = obj.add(1.25)
        print("case(46, value(" + _fmt(r) + "))")
    except _m.ProgramError as e:
        print("case(46, raised(" + e.kind + "))")
    try:
        r = obj.scale(2.0)
        print("case(47, value(" + _fmt(r) + "))")
    except _m.ProgramError as e:
        print("case(47, raised(" + e.kind + "))")
    try:
        r = obj.relabel('k')
        print("case(48, value(" + _fmt(r) + "))")
    except _m.ProgramError as e:
        print("case(48, raised(" + e.kind + "))")
    try:
        r = obj.relabel('c')
        print("case(49, value(" + _fmt(r) + "))")
    except _m.ProgramError as e:
        print("case(49, raised(" + e.kind + "))")
    try:
        r = obj.get_label()
        print("case(50, value(" + _fmt(r) + "))")
    except _m.ProgramError as e:
        print("case(50, raised(" + e.kind + "))")

def _scenario_switchops():
    obj = _m.Switch()
    try:
        r = obj.get()
        print("case(51, value(" + _fmt(r) + "))")
    except _m.ProgramError as e:
        print("case(51, raised(" + e.kind + "))")
    try:
        r = obj.flip()
        print("case(52, value(" + _fmt(r) + "))")
    except _m.ProgramError as e:
        print("case(52, raised(" + e.kind + "))")
    try:
        r = obj.flip()
        print("case(53, value(" + _fmt(r) + "))")
    except _m.ProgramError as e:
        print("case(53, raised(" + e.kind + "))")
    try:
        r = obj.set(True)
        print("case(54, value(" + _fmt(r) + "))")
    except _m.ProgramError as e:
        print("case(54, raised(" + e.kind + "))")
    try:
        r = obj.get()
        print("case(55, value(" + _fmt(r) + "))")
    except _m.ProgramError as e:
        print("case(55, raised(" + e.kind + "))")
    try:
        r = obj.set(False)
        print("case(56, value(" + _fmt(r) + "))")
    except _m.ProgramError as e:
        print("case(56, raised(" + e.kind + "))")


if __name__ == "__main__":
    _scenario_counterbasic()
    _scenario_counterapply()
    _scenario_bankaccount()
    _scenario_pointmoves()
    _scenario_stackops()
    _scenario_meterops()
    _scenario_switchops()


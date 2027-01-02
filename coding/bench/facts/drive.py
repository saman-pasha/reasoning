# drive.py: runs one Python program on the cases of a task, and says which
# are right. Written by nobody's side: the same file judges both.
#
#   python3 -I -B drive.py PROGRAM CASES NAME RESULT-TYPE PARAMETER-TYPE...
#
# A line for each case that is not right (five at most), and at the end
# `RIGHT r OF n'. Exit 0 where all are right. A case that does not end in 5 s
# is ended; after five such cases the others are not run.
import importlib.util
import json
import signal
import sys


class NoEnd(BaseException):
    pass


def no_end(*_):
    raise NoEnd()


def same(got, want, t):
    if t == 'bool':
        return got is want
    if t == 'int':
        return isinstance(got, int) and not isinstance(got, bool) and got == want
    if t == 'float':
        return (isinstance(got, (int, float)) and not isinstance(got, bool)
                and abs(got - want) <= 1e-9 * max(1.0, abs(want)))
    if t == 'string':
        return isinstance(got, str) and got == want
    return (isinstance(got, list) and len(got) == len(want)
            and all(same(a, b, t[5:-1]) for a, b in zip(got, want)))


def given(v, t):
    if t == 'float':
        return float(v)
    if t.startswith('list('):
        return [given(x, t[5:-1]) for x in v]
    return v


def error_name(e):
    kind = getattr(e, 'kind', None)
    return kind if isinstance(kind, str) else str(e).strip() or type(e).__name__


def show(v):
    try:
        text = json.dumps(v, ensure_ascii=False)
    except (TypeError, ValueError):
        text = repr(v)
    return text if len(text) <= 300 else text[:300] + '...'


def main():
    program, cases_file, name, result = sys.argv[1:5]
    types = sys.argv[5:]
    with open(cases_file, encoding='utf-8') as f:
        cases = json.load(f)
    spec = importlib.util.spec_from_file_location('solution', program)
    module = importlib.util.module_from_spec(spec)
    sys.modules['solution'] = module        # as an import does: a dataclass looks for it
    spec.loader.exec_module(module)
    function = getattr(module, name)
    right = 0
    said = 0
    endless = 0
    signal.signal(signal.SIGALRM, no_end)
    for case in cases:
        if endless >= 5:
            break
        want = 'raises ' + case['raises'] if 'raises' in case else 'is ' + show(case['result'])
        signal.setitimer(signal.ITIMER_REAL, 5)
        try:
            got = function(*[given(v, t) for v, t in zip(case['args'], types)])
            ok = 'result' in case and same(got, case['result'], result)
            was = 'gives ' + show(got)
        except NoEnd:
            ok, was, endless = False, 'does not end in 5 s', endless + 1
        except SystemExit:
            ok, was = False, 'ends the process'
        except Exception as e:
            ok = 'raises' in case and case['raises'] in (error_name(e), type(e).__name__)
            was = 'raises ' + error_name(e)
        signal.setitimer(signal.ITIMER_REAL, 0)
        if ok:
            right += 1
        elif said < 5:
            said += 1
            print('%s(%s) %s, and the program %s' % (name, ', '.join(show(v) for v in case['args']), want, was))
    print('\nRIGHT %d OF %d' % (right, len(cases)))
    return 0 if right == len(cases) else 1


sys.exit(main())

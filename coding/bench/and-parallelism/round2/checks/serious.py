"""serious.py -- the programs of the second round's seven serious faults, run over other results.

    python3 -I serious.py E1F=/path/to/checkout M=/path/to/checkout

A checkout is Cocolog at 4242705 with a stored patch, built. Each program runs with 1, 2 and 4 workers, three times
each, in a process of its own, 7 s at most. The reference is the plain conjunction: the same program with a
library(andpar) whose `&' is `,'. It prints for each program how often a result gave the reference's lines, and the
lines that differ. It leaves out the review's programs that read a file of the run box.
"""
import collections, concurrent.futures, os, signal, subprocess, sys, tempfile
HERE = os.path.dirname(os.path.abspath(__file__)); PROGRAMS = os.path.join(HERE, '..', 'review', 'programs')
FAULTS = [
    ("M2: an answer is lost or given twice where the program changes the data between two answers",
     ['inside/u1.pl', 'outside/final/f02_update_loop.pl', 'outside/final/f19_world_update_loop.pl']),
    ("M2: a goal whose one answer holds a string runs twice", ['inside/one.pl']),
    ("M2: two sides that each capture their output take each other's text", ['outside/final/f03_capture.pl']),
    ("M2: a failing or throwing A waits for B's nested search", ['outside/final/f04_failing_a.pl', 'outside/final/f04c_throw.pl']),
    ("M2: an inference limit reaches neither side", ['outside/final/f05_limit.pl']),
    ("M2: the first call of an autoloaded builtin is an unknown procedure", ['outside/final/f01b_predsort.pl']),
    ("E2: each answer of B carries B's whole text", ['inside/pairs.pl']),
]
def run(checkout, library, program, workers):
    env = dict(PATH=os.environ['PATH'], HOME=work, COCOLOG_LIBRARY=library, COCOLOG_GREEN_WORKERS=str(workers), LD_LIBRARY_PATH=os.environ.get('LD_LIBRARY_PATH', ''))
    p = subprocess.Popen([checkout + '/cocolog', '-s', os.path.join(PROGRAMS, program)], cwd=tempfile.mkdtemp(dir=work), env=env,
                         stdout=subprocess.PIPE, stderr=subprocess.STDOUT, start_new_session=True)
    try: out = p.communicate(timeout=7)[0]
    except subprocess.TimeoutExpired: os.killpg(p.pid, signal.SIGKILL); p.communicate(); return 'never ends'
    lines = [' '.join(l.split()) for l in out.decode('utf8', 'replace').splitlines() if l.strip()]
    if p.returncode: lines = lines[:1] + ['(exit %d)' % p.returncode]
    return ' | '.join(lines)
results = dict(a.split('=', 1) for a in sys.argv[1:])
with tempfile.TemporaryDirectory() as work:
    comma = os.path.join(work, 'comma'); os.mkdir(comma)
    open(comma + '/andpar.pl', 'w').write(":- op(950, xfy, &).\nA & B :- call((A, B)).\n")
    first = next(iter(results.values())); programs = [p for _, ps in FAULTS for p in ps]
    with concurrent.futures.ThreadPoolExecutor(3) as pool:
        ref = dict(zip(programs, pool.map(lambda p: run(first, comma + ':' + first + '/library', p, 4), programs)))
        jobs = [(p, n, w) for p in programs for n in results for w in (1, 2, 4) for _ in range(3)]
        got = collections.defaultdict(list)
        for (p, n, w), o in zip(jobs, pool.map(lambda j: run(results[j[1]], results[j[1]] + '/library', j[0], j[2]), jobs)): got[p, n].append((w, o))
    for fault, ps in FAULTS:
        print('\n' + fault)
        for p in ps:
            print('  %s\n    the plain conjunction: %s' % (p, ref[p]))
            for n in results:
                xs = got[p, n]; other = collections.OrderedDict()
                for w, o in xs:
                    if o != ref[p]: other.setdefault(' | '.join(l for l in o.split(' | ') if l not in ref[p].split(' | ')) or o, []).append(w)
                print('    %s: the same in %d of %d runs' % (n, sum(o == ref[p] for _, o in xs), len(xs)))
                for o, ws in other.items(): print('      %d x (workers: %s) %s' % (len(ws), ', '.join(map(str, sorted(set(ws)))), o))

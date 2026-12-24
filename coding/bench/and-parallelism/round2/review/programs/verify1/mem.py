#!/usr/bin/env python3
"""mem.py X W TIMEOUT LIMIT_MB FILE ARGS... : run FILE over X, report its output, time and peak resident size; stop it past LIMIT_MB"""
import os, sys, subprocess, time, resource, signal
B = '<scratch>/blind'
x, w, tmo, lim, f, *args = sys.argv[1:]
env = dict(os.environ, COCOLOG_GREEN_WORKERS=w, COCOLOG_LIBRARY=f'{B}/{x}/library')
t0 = time.time()
p = subprocess.Popen([f'{B}/{x}/cocolog', '-s', f] + (['--'] + args if args else []), cwd='/tmp', env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
why = ''
peak = 0
while p.poll() is None:
    try:
        for l in open(f'/proc/{p.pid}/status'):
            if l.startswith('VmHWM'):
                peak = max(peak, int(l.split()[1]) // 1024)
    except OSError:
        pass
    if peak > int(lim):
        why = f' stopped past {lim} MB'; p.kill(); break
    if time.time() - t0 > float(tmo):
        why = ' stopped at the time limit'; p.kill(); break
    time.sleep(0.02)
out = p.communicate()[0].decode(errors='replace')
r = resource.getrusage(resource.RUSAGE_CHILDREN)
print(out, end='')
print(f'[{x} w={w} exit {p.returncode}{why}; {time.time()-t0:.1f} s wall, {r.ru_utime:.1f} user, {r.ru_stime:.1f} sys; peak {r.ru_maxrss//1024} MB]')

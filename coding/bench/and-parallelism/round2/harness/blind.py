# the two results under neutral names, the order by chance; the key stays outside the reviewers' folder
import os, random, shutil, subprocess
B = '<bench>'; R = '<scratch>/blind'
arms = ['E2', 'M2']; random.SystemRandom().shuffle(arms)
os.makedirs(R)
open(B + '/map.txt', 'w').write('P=%s Q=%s\n' % tuple(arms))
for k, a in zip('PQ', arms):
    subprocess.run(['cp', '-a', '%s/V/%s' % (B, a), '%s/%s' % (R, k)], check=True)
    d = '%s/%s' % (R, k)
    subprocess.run(['git', '-C', d, 'add', '-N', '.'], check=True)
    open('%s/%s.patch' % (R, k), 'wb').write(subprocess.run(['git', '-C', d, 'diff'], capture_output=True, check=True).stdout)
    subprocess.run(['git', '-C', d, 'reset', '-q'], check=True)
shutil.copy(B + '/prompt.txt', R + '/task.txt')
for k in 'PQ':
    t = open('%s/%s.patch' % (R, k)).read()
    print(k, t.count('\n'), 'lines', [w for w in ('reasoner', 'endpoint', 'opencode') if w in t.lower()])

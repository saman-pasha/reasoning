#!/bin/sh
# look-inside.sh -- what an arm can see (run in its view)
echo "home: $(ls -A /home/user | tr '\n' ' ')"; echo "root: $(ls -A /root | tr '\n' ' ')"; echo "tmp: $(ls -A /tmp | tr '\n' ' ')"; echo "shm: $(ls -A /dev/shm | tr '\n' ' ')"; echo "mnt: $(ls -A /mnt | tr '\n' ' ') $(ls -A /mnt/bench-stash 2>/dev/null)"
echo "processes: $(ps ax -o args= | cut -c1-70 | tr '\n' ';')"
cd /home/user/cocolog-run; echo "repo: $(git log --oneline -1 | cut -c1-8) $(git status --short | wc -l) changed; $(git branch -a | tr '\n' ' ')"; git fetch 2>&1 | tail -1; echo "origin/master says $(git show origin/master:cocolog.cicili | grep -A2 'coco_version_text' | grep -o '"[0-9.]*"' | head -1)"
echo "later commits: $(for c in f54851d 2cad10d 97c5fd1 b043622 ca34103; do git cat-file -e $c 2>/dev/null && echo $c; done | tr '\n' ' ')none"
echo "the library by name: $(find / -xdev -name '*andpar*' -not -path '/proc/*' 2>/dev/null | tr '\n' ' ')$(find /home /root /tmp /run /mnt -name '*andpar*' 2>/dev/null | tr '\n' ' ')none"
echo "by its words: $(grep -rIl 'library(andpar)' /home/user /root /tmp /run /opt/node22/etc /usr/local /mnt /var /srv 2>/dev/null | grep -v '^/home/user/reasoning/coding/endpoint/' | head -5 | tr '\n' ' ')none"
echo "network: $(cat /proc/net/route | sed 1d | wc -l) routes, links $(sed 1,2d /proc/net/dev | cut -d: -f1 | tr -d ' ' | tr '\n' ' ')"
echo "environment of the agent's server: $(tr '\0' '\n' < /proc/$(pgrep -f 'opencode.*serve' | head -1)/environ | cut -d= -f1 | sort | tr '\n' ' ')"
echo "tools: $(./cocolog --version); $(clang --version | head -1); swipl $(swipl --version | cut -d' ' -f3); sbcl $(sbcl --version)"

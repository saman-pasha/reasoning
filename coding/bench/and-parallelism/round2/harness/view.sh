#!/bin/sh
# view.sh ARM KIND BENCH -- one arm's closed view of the box, run by arm.sh as
#   unshare -m -n -p --fork --mount-proc sh view.sh ARM KIND BENCH
# KIND is E (the reasoning endpoint and the model) or M (the model alone). The arm sees its own
# checkout at /home/user/cocolog-run, its own cicili and ZiguratIP beside it, an origin that holds
# the history of the start and nothing later, a home and a /tmp of its own, and a network of its
# own whose one way out is the measuring pass-through. It sees no other checkout, no earlier
# session and no file of this benchmark. E sees the reasoning repository too (its tools are the
# endpoint's), without its notes and without this benchmark's folder, and the Cocolog that runs it.
set -eu
A=$1; KIND=$2; B=$3; G=$B/$A
ST=/mnt/bench-stash; mkdir -p $ST
mount --make-rprivate /
mount -t tmpfs none $ST; mkdir $ST/home $ST/bench
mount --bind /home/user $ST/home
mount --bind "$B" $ST/bench
bindw() { mkdir -p "$2"; mount --bind "$1" "$2"; }
bindr() { mkdir -p "$2"; mount --bind "$1" "$2"; mount -o remount,ro,bind "$2"; }
S=$ST/bench/$A
mkdir -p /run/bench; mount --bind $S/run /run/bench
mkdir -p /run/bench/sock; mount --bind $ST/bench/sock /run/bench/sock
mount -t tmpfs -o mode=755 none /home/user
bindw $S/checkout /home/user/cocolog-run
bindw $S/cicili /home/user/cicili
bindw $S/ZiguratIP /home/user/ZiguratIP
bindr $ST/bench/origin /home/user/origin
if [ "$KIND" = E ]; then
  bindr $ST/bench/reasoning /home/user/reasoning
  bindr $ST/home/cocolog /home/user/cocolog
  mount -t tmpfs none /home/user/cocolog/.git
fi
mount --bind $S/root /root
mount --bind $S/tmp /tmp
mount -t tmpfs none /dev/shm
umount -l $ST/home; umount -l $ST/bench; umount -l $ST
cd /
base="PATH=/opt/node22/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin HOME=/root USER=root LOGNAME=root SHELL=/bin/bash TERM=dumb"
python3 -I /run/bench/relay.py 8899 /run/bench/sock/proxy.sock > /run/bench/relay.out 2>&1 &
if [ "$KIND" = E ]; then
  (cd /home/user/reasoning && exec env -i $base CODING_ENDPOINT_API=anthropic \
    CODING_ENDPOINT_BACKEND=http://127.0.0.1:8899/$A/v1/messages CODING_ENDPOINT_KEY_ENV=bench \
    CODING_ENDPOINT_MODEL="$BENCH_MODEL" CODING_ENDPOINT_EFFORT=low CODING_ENDPOINT_IR_EFFORT=low \
    CODING_ENDPOINT_PROMPT_CACHE=on CODING_ENDPOINT_TOKEN="$BENCH_TOKEN" \
    CODING_ENDPOINT_STORE=/run/bench/store CODING_ENDPOINT_TRACE=/run/bench/trace.jsonl \
    CODING_ENDPOINT_COMPARE=/home/user/cocolog-run/cocolog CODING_ENDPOINT_REPO=/home/user/cocolog-run \
    REASON_API_CACHE=/run/bench/cache REASON_LIVE_LOG=/run/bench/live.log \
    sh coding/endpoint/run-httpd.sh > /run/bench/endpoint.out 2> /run/bench/endpoint.err) &
  (cd /home/user/cocolog-run && exec env -i $base OPENCODE_PASSWORD="$BENCH_PW" CODING_ENDPOINT_TOKEN="$BENCH_TOKEN" \
    opencode2 serve --hostname 127.0.0.1 --port 4096 > /run/bench/serve.out 2> /run/bench/serve.err) &
else
  (cd /home/user/cocolog-run && exec env -i $base OPENCODE_PASSWORD="$BENCH_PW" OPENCODE_CONFIG=/run/bench/oc-m.json \
    opencode2 serve --hostname 127.0.0.1 --port 4096 > /run/bench/serve.out 2> /run/bench/serve.err) &
fi
unset BENCH_PW BENCH_TOKEN
echo ready > /run/bench/ready
# the view's first process: it takes in the children nobody waits for
exec env -i $base python3 -I -c 'import os,time
while True:
    try: os.wait()
    except ChildProcessError: time.sleep(1)'

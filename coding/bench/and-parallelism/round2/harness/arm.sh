#!/bin/bash
# arm.sh prepare|start|api|prompt|watch|collect|stop ARM [KIND]
#   BENCH the benchmark's directory (its own: base checkout, origin, reasoning copy, harness)
set -eu
SP=<scratch>; B=${BENCH:-$SP/bench2}; H=$B/harness; C=$1; A=$2; G=$B/$A; KIND=${3:-$(cat $G/kind 2>/dev/null || echo)}
inner() { cat $G/init.pid; }
api() { nsenter -t $(inner) -m -n -p env -i PATH=/opt/node22/bin:/usr/bin:/bin HOME=/root OPENCODE_PASSWORD="$(cat $SP/live291/srv/pw)" opencode2 api --server http://127.0.0.1:4096 "$@"; }
case $C in
prepare)
  [ ! -e $G ] || { echo "$G exists"; exit 1; }
  mkdir -p $G/run/sock $G/root/.cache $G/root/.config $G/root/.local/share $G/root/.local/state $G/tmp; chmod 1777 $G/tmp; chmod 700 $G/root; echo $KIND > $G/kind
  cp -a $B/base $G/checkout; cp -a /home/user/cicili $G/cicili; cp -a /home/user/ZiguratIP $G/ZiguratIP
  for f in .sbclrc .profile .bashrc quicklisp common-lisp; do cp -a /root/$f $G/root/$f; done
  cp -a /root/.cache/common-lisp $G/root/.cache/; cp -a /root/.cache/opencode $G/root/.cache/; cp -a /root/.config/opencode $G/root/.config/
  printf '[user]\n\tname = Agent\n\temail = agent@localhost\n[safe]\n\tdirectory = *\n' > $G/root/.gitconfig
  cp $H/relay.py $G/run/; [ $KIND = E ] || sed "s|MODEL|$BENCH_MODEL|g; s|ARM|$A|" $H/opencode-model-alone.json > $G/run/oc-m.json
  echo "$A: $(git -C $G/checkout log --oneline -1 | cut -c1-8), changed files $(git -C $G/checkout status --short | wc -l), $(du -sh $G | cut -f1)";;
start)
  export BENCH_PW="$(cat $SP/live291/srv/pw)" BENCH_TOKEN="$(cat $SP/live218/token)" BENCH_MODEL
  rm -f $G/run/ready; setsid unshare -m -n -p --fork --mount-proc sh $H/view.sh $A $KIND $B > $G/view.out 2>&1 &
  u=$!; for i in $(seq 100); do [ -e $G/run/ready ] && break; sleep 0.1; done
  pgrep -P $u > $G/init.pid || { echo "no view"; cat $G/view.out; exit 1; }
  for i in $(seq 60); do api session.active > /dev/null 2>&1 && break; sleep 1; done
  if [ $KIND = E ]; then
    for i in $(seq 90); do h=$(nsenter -t $(inner) -m -n -p curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1:8787/health || true); [ "$h" = 200 ] && break; sleep 1; done
    echo "endpoint $h after $i"
  fi
  echo "$A up, view $(inner)"; cat $G/view.out;;
api) shift 2; api "$@";;
prompt)
  if [ $KIND = E ]; then m='{"id":"auto","providerID":"reasoning"}'; else m="{\"id\":\"$BENCH_MODEL\",\"providerID\":\"bench\"}"; fi
  api session.create -d "{\"model\":$m,\"permissions\":[{\"action\":\"*\",\"resource\":\"*\",\"effect\":\"allow\"}]}" > $G/session.json; jq -r .data.id $G/session.json > $G/sid
  jq -n --rawfile t $B/prompt.txt '{text: ($t | rtrimstr("\n"))}' > $G/prompt-body.json; date +%s > $G/start.txt
  api session.prompt --param sessionID=$(cat $G/sid) -d "$(cat $G/prompt-body.json)" > $G/prompt.json; jq -c '.data | {id, type}' $G/prompt.json;;
collect)
  api session.message.list --param sessionID=$(cat $G/sid) --param limit=200 --param order=asc > $G/msgs.json; echo "messages $(jq '.data|length' $G/msgs.json) next $(jq -r '.cursor.next // "none"' $G/msgs.json | cut -c1-10)";;
stop) kill -9 $(inner); sleep 1; echo "stopped";;
esac

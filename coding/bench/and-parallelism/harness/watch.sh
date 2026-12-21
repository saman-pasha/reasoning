#!/bin/sh
# watch.sh ARM  -- ARM is E or M
SP=<scratch>; D=$SP/live291/srv; B=$SP/bench; A=$1; G=$B/$A; S=$(cat $G/sid)
last=0; lastform=""
while true; do
  n=$(jq -s --arg a "$A" '[.[] | select(.arm==$a)] | length' $B/calls.jsonl 2>/dev/null || echo 0)
  $D/api.sh session.form.list --param sessionID=$S > $G/forms.json 2>/dev/null || true
  f=$(jq -r '[.data[]?.id] | join(",")' $G/forms.json 2>/dev/null)
  if [ -n "$f" ] && [ "$f" != "$lastform" ]; then echo "FORM pending: $f (calls $n)"; echo "$(date +%s) open $f" >> $G/forms.log; lastform=$f; fi
  if [ -z "$f" ] && [ -n "$lastform" ]; then echo "$(date +%s) closed $lastform" >> $G/forms.log; lastform=""; fi
  $D/api.sh session.active > $G/active.json 2>/dev/null || true
  st=$(jq -r --arg s "$S" '.data[$s].type // "idle"' $G/active.json 2>/dev/null)
  if [ $((n / 15)) -gt $((last / 15)) ]; then
    c=$(jq -s --arg a "$A" '[.[] | select(.arm==$a) | .cost] | add' $B/calls.jsonl 2>/dev/null)
    echo "progress $A: model calls $n, cost \$$c, state $st, $(( $(date +%s) - $(cat $G/start.txt) ))s"; last=$n
  fi
  if [ "$st" = "idle" ] && [ -z "$f" ]; then
    sleep 20
    $D/api.sh session.active > $G/active.json 2>/dev/null || true
    $D/api.sh session.form.list --param sessionID=$S > $G/forms.json 2>/dev/null || true
    st=$(jq -r --arg s "$S" '.data[$s].type // "idle"' $G/active.json 2>/dev/null)
    f=$(jq -r '[.data[]?.id] | join(",")' $G/forms.json 2>/dev/null)
    if [ "$st" = "idle" ] && [ -z "$f" ]; then echo "IDLE $A: model calls $n, $(( $(date +%s) - $(cat $G/start.txt) ))s"; exit 0; fi
  fi
  sleep 30
done

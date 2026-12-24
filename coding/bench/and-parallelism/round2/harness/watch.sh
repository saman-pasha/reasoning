#!/bin/bash
# watch.sh ARM SECONDS -- waits until the arm's session is idle with no question open, or SECONDS
# are over; says a question, and the calls, the cost and the time now
SP=<scratch>; B=${BENCH:-$SP/bench2}; H=$B/harness; A=$1; G=$B/$A; S=$(cat $G/sid); until=$(( $(date +%s) + ${2:-560} )); idle=0
say() { jq -s -r --arg a "$A" --arg st "$1" --argjson t0 $(cat $G/start.txt) '[.[] | select(.arm==$a)] | "\($st): calls \(length), not 200: \([.[]|select(.status!=200)]|length), cost $\(([.[].cost]|add*100|round)/100), prompt tokens \([.[]|(.input//0)+(.read//0)+(.cw5m//0)+(.cw1h//0)]|add), output \([.[].output//0]|add), \((now-$t0)|round) s"' $B/calls.jsonl; }
while true; do
  f=$(bash $H/arm.sh api $A session.form.list --param sessionID=$S 2>/dev/null | tee $G/forms.json | jq -r '[.data[]?.id] | join(",")' 2>/dev/null)
  if [ -n "$f" ]; then grep -q "open $f" $G/forms.log 2>/dev/null || echo "$(date +%s) open $f" >> $G/forms.log; say "QUESTION $f"; exit 3; fi
  st=$(bash $H/arm.sh api $A session.active 2>/dev/null | jq -r --arg s "$S" '.data[$s].type // "idle"' 2>/dev/null)
  if [ "$st" = idle ]; then idle=$((idle+1)); else idle=0; fi
  [ $idle -ge 4 ] && { say IDLE; exit 0; }
  [ $(date +%s) -ge $until ] && { say "$st"; exit 2; }
  sleep 5
done

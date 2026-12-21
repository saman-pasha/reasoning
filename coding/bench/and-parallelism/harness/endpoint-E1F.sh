#!/bin/sh
# the reasoning endpoint 2.95.0 for arm E1F (E1 fixes its faults): backend through the measuring proxy, effort low
A=$(cd "$(dirname "$0")" && pwd)
L=<scratch>/live218
R=/home/user/cocolog-run-e1
cd /home/user/reasoning && exec env CODING_ENDPOINT_API=anthropic CODING_ENDPOINT_BACKEND=http://127.0.0.1:8899/E1F/v1/messages \
  CODING_ENDPOINT_KEY_ENV="$TEST_API_KEY" CODING_ENDPOINT_MODEL=MODEL CODING_ENDPOINT_EFFORT=low CODING_ENDPOINT_IR_EFFORT=low \
  CODING_ENDPOINT_PROMPT_CACHE=on \
  CODING_ENDPOINT_TOKEN="$(cat $L/token)" CODING_ENDPOINT_STORE=$A/store CODING_ENDPOINT_TRACE=$A/trace.jsonl \
  CODING_ENDPOINT_COMPARE=$R/cocolog CODING_ENDPOINT_REPO=$R \
  REASON_API_CACHE=$A/cache REASON_LIVE_LOG=$A/live.log sh coding/endpoint/run-httpd.sh > $A/endpoint.out 2> $A/endpoint.err

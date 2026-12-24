#!/bin/sh
# coding/endpoint/keepalive.sh -- a session's prompt cache kept while its tool runs (keepalive.pl, 2.98.0).
#
#   keepalive.sh BODY MARK EVERY MAX PARENT URL [TRACE SESSION]
#
# Posts BODY (the session's last request, its reply one token) to URL every EVERY seconds from the time MARK was
# written, MAX times at most. Ends when MARK is gone or holds another word than it did, when the endpoint (PARENT) is
# gone, or when a post is refused. The key is read from CODING_ENDPOINT_KEY_ENV and given to curl on its standard
# input, never on a command line. Each post is a line of TRACE.
set -eu
BODY=$1; MARK=$2; EVERY=$3; MAX=$4; PARENT=$5; URL=$6; TRACE=${7:-}; SESSION=${8:--}
# an endpoint that was killed stays in the list of processes until the program that started it has read its end
alive() { kill -0 "$PARENT" 2>/dev/null && case $(ps -o stat= -p "$PARENT" 2>/dev/null) in Z*) false ;; esac; }
# at the end nothing of this session is left, nor of an endpoint that is gone
trap 'rm -f "$BODY"; alive || rm -f "$MARK"' EXIT
trap 'exit 0' HUP INT TERM
WORD=$(cat "$MARK" 2>/dev/null) || exit 0
START=${WORD%%-*}
held() { [ "$(cat "$MARK" 2>/dev/null || :)" = "$WORD" ] && kill -0 "$PARENT" 2>/dev/null; }
n=0
while [ "$n" -lt "$MAX" ]; do
  n=$((n + 1)); due=$((START + n * EVERY))
  while [ "$(date +%s)" -lt "$due" ]; do held || exit 0; sleep 1; done
  held && alive || exit 0
  R=$(printf 'x-api-key: %s\nanthropic-version: 2023-06-01\ncontent-type: application/json\n' "$CODING_ENDPOINT_KEY_ENV" \
      | curl -sS -m 60 -w '\n%{http_code}' -H @- --data-binary "@$BODY" "$URL" 2>/dev/null) || exit 0
  code=$(printf '%s\n' "$R" | tail -n 1)
  f() { printf '%s' "$R" | sed -n "s/.*\"$1\": *\([0-9][0-9]*\).*/\1/p" | head -n 1; }
  rd=$(f cache_read_input_tokens); wr=$(f cache_creation_input_tokens)
  [ -z "$TRACE" ] || printf '{"ts":%s,"session":"%s","mode":"keepalive","keepalive":%s,"status":%s,"cache_hit_tokens":%s,"cache_write_tokens":%s}\n' \
    "$(date +%s)" "$SESSION" "$n" "${code:-0}" "${rd:-0}" "${wr:-0}" >> "$TRACE"
  [ "$code" = 200 ] || exit 0
  # a post that read nothing kept nothing: the prefix was lost already, or never kept
  [ "${rd:-0}" -gt 0 ] || exit 0
done

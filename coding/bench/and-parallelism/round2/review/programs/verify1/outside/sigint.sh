#!/bin/bash
# sigint.sh X GOAL : the toplevel asked GOAL, ^C after 1.5 s, another query after
B=<scratch>/blind; W=$B/w/verify1/tmpfifo
x=$1; G=$2
rm -f $W/fifo.$$; mkfifo $W/fifo.$$
COCOLOG_LIBRARY=$B/$x/library COCOLOG_GREEN_WORKERS=${3:-4} timeout -s KILL 8 $B/$x/cocolog < $W/fifo.$$ > $W/sig.$$.out 2>&1 &
T=$!
exec 7> $W/fifo.$$
echo 'use_module(library(andpar)).' >&7
echo "$G" >&7
sleep 1.5
P=$(pgrep -P $T -x cocolog)
kill -INT $P
sleep 1
echo 'write(still_here), nl.' >&7
sleep 0.5
echo 'halt.' >&7
exec 7>&-
wait $T; echo "[exit $?]"
cat $W/sig.$$.out
rm -f $W/fifo.$$ $W/sig.$$.out

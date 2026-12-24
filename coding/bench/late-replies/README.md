# A reply that comes later than the agent waits

OpenCode waits 300 s for a reply to begin, then it leaves and asks the same again. The endpoint sends a reply
when all of it is there. Through 2.106.0 a reply that took longer went to nobody, and its model calls were made
again. Four real runs of `reasoning/auto` show it (`coding/endpoint/README.md`): their first request took 480 to
732 s. There it cost little, as the endpoint had kept the derived functions: a repeat was one model call of 1 to
2.3 s.

2.107.0 repairs it in two places. `coding/endpoint/config/opencode.json` lets a reply take an hour. And for an
agent without that setting the endpoint (`coding/endpoint/again.pl`) keeps a reply whose client has left for an
hour, for the same request.

`late.py` shows it with the agent itself and a stub in the model's place, at no cost:

    unshare -rn python3 -I late.py 8 5      # the model takes 8 s for a reply, OpenCode waits 5 s
    unshare -rn python3 -I late.py 8 3600   # OpenCode waits an hour, as config/opencode.json says
    AGENT=codex unshare -rn python3 -I late.py 8 5
    STOP=900 unshare -rn python3 -I late.py 170 its   # the real times below: 6 minutes, 15 on 2.106.0

A last argument names another copy of the repository, in a folder named `reasoning`: a checkout of 2.106.0 shows
the fault. It needs Linux.

**The real times.** The model takes 170 s for a reply. A request of the agent is two model calls with its tools
here: before a turn ends, the endpoint asks the model for checks of its claims (`coding/endpoint/claims.pl`). So a
reply is ready 340 s after the first call began, and all times here are from that moment. (A third call, for the
task in other words, has no tools: the stub answers it at once, and it is not counted.)

| endpoint | agent | its limit | it has the reply | requests | model calls |
|---|---|---|---|---|---|
| 2.106.0 | OpenCode 2.5.1 | 300 s, its own | after 850 s | 3 | 5 |
| 2.107.0 | OpenCode 2.5.1 | 300 s, its own | after 340 s | 2 | 2 |
| 2.107.0 | OpenCode 2.5.1 | an hour, by the setting | after 340 s | 1 | 2 |
| 2.106.0 | Codex 0.180.0 | its own | after 340 s | 1 | 2 |
| 2.107.0 | Codex 0.180.0 | an hour, by the setting | after 340 s | 1 | 2 |

On 2.106.0 OpenCode had a reply in the end because the endpoint asks for the claims twice in a turn at most
(`CODING_ENDPOINT_CLAIMS_LIMIT`): the third request was one model call, 170 s.

**In small**, the model 8 s for a reply and the agent's limit 5 s:

| endpoint | agent | its limit | it has the reply | model calls |
|---|---|---|---|---|
| 2.106.0 | OpenCode | 5 s | never: it gave up after four requests and 36 s, exit code 1 | 5 |
| 2.107.0 | OpenCode | 5 s | after 16 s | 2 |
| 2.107.0 | OpenCode | none | after 16 s | 2 |
| 2.106.0 and 2.107.0 | Codex | 5 s | after 16 s, by one request | 2 |

A kept reply helps only while OpenCode still asks: four requests, some 20 minutes with its own limit. With the
model at 20 s and OpenCode's limit at 5 s it gave up before the reply was ready.

Codex 0.180.0 does not count the wait for a reply to begin. The source on its main branch does
(`stream_idle_timeout_ms`, 300 s where none is set; read on 2026-12-24, not run), so the configuration sets that
to an hour too. A relay that gives 0.180.0 the head of each reply at once makes it count that wait: with a limit of
3 s and a model of 8 s its third request had the kept reply, and its tool ran once.

With a server that says nothing for 330 s and for 700 s, in the endpoint's place, OpenCode with no limit had
its reply after 330 s and after 700 s, each by one request.

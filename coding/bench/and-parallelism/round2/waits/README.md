# The wait of 302 s, made small

In E2's session the agent's next step came 302 s late after five of its tool runs, and nothing ran in
that time (the sessions' own time stamps: a step's `completed`, the next one's `created`). No model and
no tool is at fault. The endpoint is, since 2.98.0:

1. A reply that hands the agent a tool call starts `coding/endpoint/keepalive.sh`, which keeps the
   model's cache while the tool runs. The process inherits the client's connection.
2. The endpoint's server gives an idle connection up after 2 s. But the process still holds it, so for
   the client it is open.
3. The tool ends. The client sends its next request on that connection, and nobody reads it.
4. The client gives up after 300 s and asks again on a new connection 2 s later. That one is answered.

`wait.py` shows it with a stub in the model's place, at no cost; `output.txt` is what it printed, over
the endpoint as it is (2.105.0) and over a copy in which `coding/endpoint/httpd.pl` says
`keep_alive(false)`, so that each reply ends its connection.

    python3 -I wait.py connection 12          # who holds the connection, who answers
    unshare -n python3 -I wait.py opencode 12 # OpenCode itself, in a network of its own
    python3 -I wait.py node 12                # or bun: a plain client (client.mjs)

`12` is CODING_ENDPOINT_KEEPALIVE's default, and `off` runs without the keep-alive. A last argument names
another copy of the repository. `wait.py` says what else it reads.

**How often**, from the time stamps of the two agent runs made since 2.98.0. The time is the one in which
the client's connection was idle, the tools' own:

| idle for | cicilang, 2026-12-22: steps | with the wait | E2, 2026-12-24: steps | with the wait |
|---|---|---|---|---|
| under 2 s | 79 | 1 (1.98 s) | 10 | 0 |
| 2 s to 5 min | 62 | 54 | 6 | 5 |
| more than 5 min | 13 | 0 | 2 | 0 |
| time lost | | 16,613 of 33,442 s | | 1,511 of 3,289 s |

Nine steps of 2 s to 5 min had no wait, eight in the cicilang run and one in E2, and they are not
explained: their prompts were large, so the keep-alive was due. A client can hold more than one
connection and take another for its next request; that is a guess. The run that ended four minutes before
2.98.0 was committed had six steps of that length and no wait.

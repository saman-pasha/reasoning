# Goal A repository blind-review benchmark — context-live

Model `deepseek-v41-flash-1214` at `http://127.0.0.1:8080/v1/chat/completions` (effort `low`). Runs: 2. Arms: [E,M]. Pricing (proxy, not an invoice): input $0.27/M, output $1.1/M tokens.

| arm | task | rep | public | hidden | context | pass | calls | prompt | completion | cost_usd | wall_s | review S/M/small | confirmed |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| E | textops_join_words | 1 | PASS | PASS | PASS | PASS | 1 | 2964 | 751 | 0.0016 | 14.7 | 0/0/0 | 0 |
| M | textops_join_words | 1 | PASS | PASS | PASS | PASS | 1 | 552 | 100 | 0.0003 | 1.2 | 0/0/0 | 0 |

## Arm totals

| arm | runs | public | hidden | context | pass | calls | prompt | completion | cost_usd | wall_s | review S/M/small | confirmed | review tokens | review cost_usd |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| E | 1 | 1/1 | 1/1 | 1/1 | 1/1 | 1 | 2964 | 751 | 0.0016 | 14.7 | 0/0/0 | 0 | 1932 | 0.0006 |
| M | 1 | 1/1 | 1/1 | 1/1 | 1/1 | 1 | 552 | 100 | 0.0003 | 1.2 | 0/0/0 | 0 | 896 | 0.0003 |

## Blind review findings (unblinded for reporting)

### `x-ecfa4d1f9897` — arm E, task textops_join_words, rep 1

- No findings reported.

### `x-b1c2eb9ced42` — arm M, task textops_join_words, rep 1

- No findings reported.


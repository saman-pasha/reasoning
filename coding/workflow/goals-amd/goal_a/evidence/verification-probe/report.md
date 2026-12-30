# Goal A repository blind-review benchmark — verification-probe

Model `deepseek-v41-flash-1214` at `http://127.0.0.1:8080/v1/chat/completions` (effort `low`). Runs: 1. Arms: [M]. Pricing (proxy, not an invoice): input $0.27/M, output $1.1/M tokens.

| arm | task | rep | public | hidden | pass | calls | prompt | completion | cost_usd | wall_s | review S/M/small | confirmed |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| M | winstats_running_max | 1 | FAIL | FAIL | FAIL | 0 | 0 | 0 | 0 | 0 | 1/0/0 | 1 |

## Arm totals

| arm | runs | public | hidden | pass | calls | prompt | completion | cost_usd | wall_s | review S/M/small | confirmed | review tokens | review cost_usd |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| M | 1 | 0/1 | 0/1 | 0/1 | 0 | 0 | 0 | 0 | 0 | 1/0/0 | 1 | 1323 | 0.0007 |

## Blind review findings (unblinded for reporting)

### `x-5b6dad105742` — arm M, task winstats_running_max, rep 1

- **[serious]** Running maximum initialized to 0 instead of first element (`winstats/running.py:12`) — The implementation sets best = 0 before scanning. For inputs containing negative values, the running maximum is clamped at 0 rather than using the actual maximum, so negative inputs produce incorrect results. The specification allows elements as low as -1000000000 and explicitly requires the greatest element from index 0 through i.
  - verification: `confirmed` (result exit `1`, reference exit `0`)

# Goal A repository blind-review benchmark — full3x2

Model `deepseek-v41-flash-1214` at `http://127.0.0.1:8080/v1/chat/completions` (effort `low`). Runs: 12. Arms: [E,M]. Pricing (proxy, not an invoice): input $0.27/M, output $1.1/M tokens.

| arm | task | rep | public | hidden | pass | calls | prompt | completion | cost_usd | wall_s | review S/M/small | confirmed |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| E | winstats_running_max | 1 | PASS | PASS | PASS | 1 | 2996 | 2529 | 0.0036 | 231 | 0/0/0 | 0 |
| M | winstats_running_max | 1 | PASS | PASS | PASS | 1 | 702 | 261 | 0.0005 | 22.8 | 0/0/0 | 0 |
| E | textops_join_words | 1 | PASS | PASS | PASS | 1 | 2964 | 654 | 0.0015 | 45.7 | 0/0/0 | 0 |
| M | textops_join_words | 1 | PASS | PASS | PASS | 1 | 524 | 168 | 0.0003 | 16.9 | 0/0/0 | 0 |
| E | winstats_running_max | 2 | PASS | PASS | PASS | 1 | 2996 | 821 | 0.0017 | 61.5 | 0/0/0 | 0 |
| M | winstats_running_max | 2 | PASS | PASS | PASS | 1 | 702 | 185 | 0.0004 | 15.5 | 0/0/0 | 0 |
| E | textops_join_words | 2 | PASS | PASS | PASS | 1 | 2964 | 933 | 0.0018 | 54.1 | 0/0/0 | 0 |
| M | textops_join_words | 2 | PASS | PASS | PASS | 1 | 524 | 111 | 0.0003 | 6.9 | 0/0/0 | 0 |
| E | winstats_running_max | 3 | PASS | PASS | PASS | 1 | 2996 | 1269 | 0.0022 | 82.2 | 0/0/0 | 0 |
| M | winstats_running_max | 3 | PASS | PASS | PASS | 1 | 702 | 334 | 0.0006 | 19.7 | 0/0/0 | 0 |
| E | textops_join_words | 3 | PASS | PASS | PASS | 3 | 9650 | 1413 | 0.0042 | 105.2 | 0/0/0 | 0 |
| M | textops_join_words | 3 | PASS | PASS | PASS | 1 | 524 | 161 | 0.0003 | 10.9 | 0/0/0 | 0 |

## Arm totals

| arm | runs | public | hidden | pass | calls | prompt | completion | cost_usd | wall_s | review S/M/small | confirmed | review tokens | review cost_usd |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| E | 6 | 6/6 | 6/6 | 6/6 | 8 | 24566 | 7619 | 0.015 | 579.6 | 0/0/0 | 0 | 12524 | 0.0046 |
| M | 6 | 6/6 | 6/6 | 6/6 | 6 | 3678 | 1220 | 0.0024 | 92.7 | 0/0/0 | 0 | 5150 | 0.0017 |

## Blind review findings (unblinded for reporting)

### `x-438c653b5e86` — arm E, task winstats_running_max, rep 1

- No findings reported.

### `x-01f666e9fa25` — arm M, task winstats_running_max, rep 1

- No findings reported.

### `x-7657977d07e5` — arm E, task textops_join_words, rep 1

- No findings reported.

### `x-f0a752eb010d` — arm M, task textops_join_words, rep 1

- No findings reported.

### `x-e02a187c51f2` — arm E, task winstats_running_max, rep 2

- No findings reported.

### `x-da21105455ca` — arm M, task winstats_running_max, rep 2

- No findings reported.

### `x-d38b7661ec31` — arm E, task textops_join_words, rep 2

- No findings reported.

### `x-5f0741cffce0` — arm M, task textops_join_words, rep 2

- No findings reported.

### `x-cb71f376c967` — arm E, task winstats_running_max, rep 3

- No findings reported.

### `x-9dd72206461a` — arm M, task winstats_running_max, rep 3

- No findings reported.

### `x-0fdd72bde546` — arm E, task textops_join_words, rep 3

- No findings reported.

### `x-c878d8ac0d0c` — arm M, task textops_join_words, rep 3

- No findings reported.


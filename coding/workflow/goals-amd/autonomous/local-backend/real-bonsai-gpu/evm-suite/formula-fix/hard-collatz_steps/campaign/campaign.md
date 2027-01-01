# Bugyguard campaign: bonsai-evm-hard

pass: true  pass_rate: 1  min_pass_rate: 1  tasks: 2 (passed 2, failed 0)
calls: 5  prompt_tokens: 25082  completion_tokens: 17191  model_seconds: 132.687s  total_seconds: 132.748s
review: passed=0 failed=0 findings=0

| task | kind | runs | passed | pass@1 | calls | prompt | completion | model_s | total_s | review |
|---|---|---|---|---|---|---|---|---|---|---|
| collatz_steps | prompt | 1 | 1/1 | true | 4 | 24994 | 16100 | 127.164s | 127.209s | skipped |
| collatz_steps | m | 1 | 1/1 | true | 1 | 88 | 1091 | 5.523s | 5.539s | not_applicable |

| pair | E pass@1 | M pass@1 | passed delta | calls delta | prompt delta |
|---|---|---|---|---|---|
| collatz_steps | true | true | 0 | -3 | -24906 |

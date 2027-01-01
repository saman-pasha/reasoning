# Bugyguard campaign: bonsai-evm-medium

pass: false  pass_rate: 0.5  min_pass_rate: 1  tasks: 2 (passed 1, failed 1)
calls: 4  prompt_tokens: 47219  completion_tokens: 36238  model_seconds: 251.875s  total_seconds: 251.893s
review: passed=0 failed=0 findings=0

| task | kind | runs | passed | pass@1 | calls | prompt | completion | model_s | total_s | review |
|---|---|---|---|---|---|---|---|---|---|---|
| is_prime | prompt | 1 | 0/1 | false | 3 | 47136 | 35126 | 246.213s | 246.214s | skipped |
| is_prime | m | 1 | 1/1 | true | 1 | 83 | 1112 | 5.662s | 5.679s | not_applicable |

| pair | E pass@1 | M pass@1 | passed delta | calls delta | prompt delta |
|---|---|---|---|---|---|
| is_prime | false | true | 1 | -2 | -47053 |

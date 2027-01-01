# Bugyguard campaign: bonsai-evm-expert

pass: false  pass_rate: 0.5  min_pass_rate: 1  tasks: 4 (passed 2, failed 2)
calls: 8  prompt_tokens: 97001  completion_tokens: 75904  model_seconds: 401.782s  total_seconds: 401.819s
review: passed=0 failed=0 findings=0

| task | kind | runs | passed | pass@1 | calls | prompt | completion | model_s | total_s | review |
|---|---|---|---|---|---|---|---|---|---|---|
| second_largest | prompt | 1 | 0/1 | false | 3 | 46924 | 36864 | 195.825s | 195.829s | skipped |
| second_largest | m | 1 | 1/1 | true | 1 | 103 | 1053 | 5.402s | 5.419s | not_applicable |
| merge_sorted | prompt | 1 | 0/1 | false | 3 | 49872 | 36864 | 194.861s | 194.861s | skipped |
| merge_sorted | m | 1 | 1/1 | true | 1 | 102 | 1123 | 5.694s | 5.71s | not_applicable |

| pair | E pass@1 | M pass@1 | passed delta | calls delta | prompt delta |
|---|---|---|---|---|---|
| second_largest | false | true | 1 | -2 | -46821 |
| merge_sorted | false | true | 1 | -2 | -49770 |

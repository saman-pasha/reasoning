# Bugyguard campaign: bonsai-evm-hard

pass: true  pass_rate: 1  min_pass_rate: 1  tasks: 2 (passed 2, failed 0)
calls: 4  prompt_tokens: 10870  completion_tokens: 5008  model_seconds: 45.271s  total_seconds: 45.342s
review: passed=0 failed=0 findings=0

| task | kind | runs | passed | pass@1 | calls | prompt | completion | model_s | total_s | review |
|---|---|---|---|---|---|---|---|---|---|---|
| count_vowels | prompt | 1 | 1/1 | true | 3 | 10800 | 3939 | 39.912s | 39.966s | skipped |
| count_vowels | m | 1 | 1/1 | true | 1 | 70 | 1069 | 5.359s | 5.376s | not_applicable |

| pair | E pass@1 | M pass@1 | passed delta | calls delta | prompt delta |
|---|---|---|---|---|---|
| count_vowels | true | true | 0 | -2 | -10730 |

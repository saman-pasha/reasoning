# Bugyguard campaign: bonsai-evm-easy

pass: false  pass_rate: 0.9167  min_pass_rate: 1  tasks: 12 (passed 11, failed 1)
calls: 12  prompt_tokens: 15637  completion_tokens: 13669  model_seconds: 481.48800000000006s  total_seconds: 481.865s
review: passed=0 failed=0 findings=0

| task | kind | runs | passed | pass@1 | calls | prompt | completion | model_s | total_s | review |
|---|---|---|---|---|---|---|---|---|---|---|
| double | prompt | 1 | 1/1 | true | 1 | 2497 | 1265 | 47.612s | 47.65s | skipped |
| double | m | 1 | 1/1 | true | 1 | 90 | 935 | 31.76s | 31.777s | not_applicable |
| square | prompt | 1 | 1/1 | true | 1 | 2498 | 1337 | 46.899s | 46.932s | skipped |
| square | m | 1 | 1/1 | true | 1 | 89 | 988 | 33.408s | 33.425s | not_applicable |
| absolute | prompt | 1 | 1/1 | true | 1 | 2513 | 1253 | 42.128s | 42.163s | skipped |
| absolute | m | 1 | 1/1 | true | 1 | 92 | 1048 | 35.825s | 35.842s | not_applicable |
| is_even | prompt | 1 | 1/1 | true | 1 | 2509 | 1322 | 47.4s | 47.435s | skipped |
| is_even | m | 1 | 1/1 | true | 1 | 95 | 1042 | 35.929s | 35.945s | not_applicable |
| is_positive | prompt | 1 | 1/1 | true | 1 | 2511 | 1252 | 44.295s | 44.327s | skipped |
| is_positive | m | 1 | 1/1 | true | 1 | 96 | 1039 | 35.689s | 35.706s | not_applicable |
| max_of_two | prompt | 1 | 0/1 | false | 1 | 2548 | 1414 | 54.439s | 54.543s | skipped |
| max_of_two | m | 1 | 1/1 | true | 1 | 99 | 774 | 26.104s | 26.12s | not_applicable |

| pair | E pass@1 | M pass@1 | passed delta | calls delta | prompt delta |
|---|---|---|---|---|---|
| double | true | true | 0 | 0 | -2407 |
| square | true | true | 0 | 0 | -2409 |
| absolute | true | true | 0 | 0 | -2421 |
| is_even | true | true | 0 | 0 | -2414 |
| is_positive | true | true | 0 | 0 | -2415 |
| max_of_two | false | true | 1 | 0 | -2449 |

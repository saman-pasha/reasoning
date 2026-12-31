# Bugyguard campaign: bonsai-evm-easy

pass: true  pass_rate: 1  min_pass_rate: 1  tasks: 12 (passed 12, failed 0)
calls: 13  prompt_tokens: 16455  completion_tokens: 14913  model_seconds: 524.6070000000001s  total_seconds: 524.914s
review: passed=0 failed=0 findings=0

| task | kind | runs | passed | pass@1 | calls | prompt | completion | model_s | total_s | review |
|---|---|---|---|---|---|---|---|---|---|---|
| double | prompt | 1 | 1/1 | true | 1 | 2497 | 1265 | 45.168s | 45.205s | skipped |
| double | m | 1 | 1/1 | true | 1 | 90 | 935 | 32.775s | 32.791s | not_applicable |
| square | prompt | 1 | 1/1 | true | 1 | 2498 | 1337 | 46.128s | 46.162s | skipped |
| square | m | 1 | 1/1 | true | 1 | 89 | 988 | 33.709s | 33.725s | not_applicable |
| absolute | prompt | 1 | 1/1 | true | 1 | 2513 | 1253 | 44.103s | 44.138s | skipped |
| absolute | m | 1 | 1/1 | true | 1 | 92 | 1048 | 36.122s | 36.138s | not_applicable |
| is_even | prompt | 1 | 1/1 | true | 1 | 2509 | 1322 | 45.946s | 45.98s | skipped |
| is_even | m | 1 | 1/1 | true | 1 | 95 | 1042 | 36.05s | 36.067s | not_applicable |
| is_positive | prompt | 1 | 1/1 | true | 1 | 2511 | 1252 | 44.319s | 44.353s | skipped |
| is_positive | m | 1 | 1/1 | true | 1 | 96 | 1039 | 34.998s | 35.015s | not_applicable |
| max_of_two | prompt | 1 | 1/1 | true | 2 | 3366 | 2658 | 99.19s | 99.224s | skipped |
| max_of_two | m | 1 | 1/1 | true | 1 | 99 | 774 | 26.099s | 26.116s | not_applicable |

| pair | E pass@1 | M pass@1 | passed delta | calls delta | prompt delta |
|---|---|---|---|---|---|
| double | true | true | 0 | 0 | -2407 |
| square | true | true | 0 | 0 | -2409 |
| absolute | true | true | 0 | 0 | -2421 |
| is_even | true | true | 0 | 0 | -2414 |
| is_positive | true | true | 0 | 0 | -2415 |
| max_of_two | true | true | 0 | -1 | -3267 |

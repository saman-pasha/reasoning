# Bugyguard campaign: bonsai-evm-easy

pass: true  pass_rate: 1  min_pass_rate: 1  tasks: 12 (passed 12, failed 0)
calls: 15  prompt_tokens: 47103  completion_tokens: 48753  model_seconds: 263.335s  total_seconds: 263.66800000000006s
review: passed=0 failed=0 findings=0

| task | kind | runs | passed | pass@1 | calls | prompt | completion | model_s | total_s | review |
|---|---|---|---|---|---|---|---|---|---|---|
| double | prompt | 1 | 1/1 | true | 1 | 3264 | 1293 | 7.184s | 7.22s | skipped |
| double | m | 1 | 1/1 | true | 1 | 90 | 1025 | 5.159s | 5.175s | not_applicable |
| square | prompt | 1 | 1/1 | true | 1 | 3265 | 1326 | 7.644s | 7.678s | skipped |
| square | m | 1 | 1/1 | true | 1 | 89 | 326 | 1.699s | 1.716s | not_applicable |
| absolute | prompt | 1 | 1/1 | true | 2 | 9837 | 13343 | 68.087s | 68.136s | skipped |
| absolute | m | 1 | 1/1 | true | 1 | 92 | 1048 | 5.287s | 5.302s | not_applicable |
| is_even | prompt | 1 | 1/1 | true | 3 | 20268 | 14560 | 75.795s | 75.83s | skipped |
| is_even | m | 1 | 1/1 | true | 1 | 95 | 852 | 4.343s | 4.359s | not_applicable |
| is_positive | prompt | 1 | 1/1 | true | 1 | 3278 | 1323 | 7.207s | 7.24s | skipped |
| is_positive | m | 1 | 1/1 | true | 1 | 96 | 625 | 3.167s | 3.185s | not_applicable |
| max_of_two | prompt | 1 | 1/1 | true | 1 | 6630 | 12288 | 73.96s | 74.008s | skipped |
| max_of_two | m | 1 | 1/1 | true | 1 | 99 | 744 | 3.803s | 3.819s | not_applicable |

| pair | E pass@1 | M pass@1 | passed delta | calls delta | prompt delta |
|---|---|---|---|---|---|
| double | true | true | 0 | 0 | -3174 |
| square | true | true | 0 | 0 | -3176 |
| absolute | true | true | 0 | -1 | -9745 |
| is_even | true | true | 0 | -2 | -20173 |
| is_positive | true | true | 0 | 0 | -3182 |
| max_of_two | true | true | 0 | 0 | -6531 |

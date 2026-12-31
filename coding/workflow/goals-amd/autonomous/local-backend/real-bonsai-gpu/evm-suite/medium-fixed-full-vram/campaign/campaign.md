# Bugyguard campaign: bonsai-evm-medium

pass: false  pass_rate: 0.9375  min_pass_rate: 1  tasks: 16 (passed 15, failed 1)
calls: 25  prompt_tokens: 110346  completion_tokens: 85012  model_seconds: 534.48s  total_seconds: 534.9s
review: passed=0 failed=0 findings=0

| task | kind | runs | passed | pass@1 | calls | prompt | completion | model_s | total_s | review |
|---|---|---|---|---|---|---|---|---|---|---|
| factorial | prompt | 1 | 1/1 | true | 1 | 3280 | 1302 | 9.011s | 9.048s | skipped |
| factorial | m | 1 | 1/1 | true | 1 | 82 | 1060 | 5.325s | 5.341s | not_applicable |
| fibonacci | prompt | 1 | 1/1 | true | 1 | 3275 | 1300 | 10.479s | 10.524s | skipped |
| fibonacci | m | 1 | 1/1 | true | 1 | 92 | 1083 | 5.423s | 5.439s | not_applicable |
| power | prompt | 1 | 1/1 | true | 2 | 6630 | 2453 | 13.858s | 13.894s | skipped |
| power | m | 1 | 1/1 | true | 1 | 96 | 1056 | 5.324s | 5.341s | not_applicable |
| digit_sum | prompt | 1 | 1/1 | true | 1 | 3283 | 1272 | 7.281s | 7.318s | skipped |
| digit_sum | m | 1 | 1/1 | true | 1 | 96 | 1046 | 5.284s | 5.3s | not_applicable |
| to_fahrenheit | prompt | 1 | 1/1 | true | 2 | 6941 | 2702 | 16.54s | 16.571s | skipped |
| to_fahrenheit | m | 1 | 1/1 | true | 1 | 91 | 1048 | 5.269s | 5.285s | not_applicable |
| leap_year | prompt | 1 | 1/1 | true | 2 | 9809 | 13328 | 82.132s | 82.197s | skipped |
| leap_year | m | 1 | 1/1 | true | 1 | 85 | 1066 | 5.368s | 5.384s | not_applicable |
| count_bits | prompt | 1 | 1/1 | true | 5 | 27645 | 17278 | 137.314s | 137.354s | skipped |
| count_bits | m | 1 | 1/1 | true | 1 | 100 | 1042 | 5.318s | 5.334s | not_applicable |
| is_prime | prompt | 1 | 0/1 | false | 3 | 48758 | 36864 | 214.906s | 214.907s | skipped |
| is_prime | m | 1 | 1/1 | true | 1 | 83 | 1112 | 5.648s | 5.663s | not_applicable |

| pair | E pass@1 | M pass@1 | passed delta | calls delta | prompt delta |
|---|---|---|---|---|---|
| factorial | true | true | 0 | 0 | -3198 |
| fibonacci | true | true | 0 | 0 | -3183 |
| power | true | true | 0 | -1 | -6534 |
| digit_sum | true | true | 0 | 0 | -3187 |
| to_fahrenheit | true | true | 0 | -1 | -6850 |
| leap_year | true | true | 0 | -1 | -9724 |
| count_bits | true | true | 0 | -4 | -27545 |
| is_prime | false | true | 1 | -2 | -48675 |

# Bugyguard campaign: bonsai-evm-expert

pass: false  pass_rate: 0.6667  min_pass_rate: 1  tasks: 12 (passed 8, failed 4)
calls: 26  prompt_tokens: 216794  completion_tokens: 164438  model_seconds: 947.753s  total_seconds: 948.264s
review: passed=0 failed=0 findings=0

| task | kind | runs | passed | pass@1 | calls | prompt | completion | model_s | total_s | review |
|---|---|---|---|---|---|---|---|---|---|---|
| caesar | prompt | 1 | 0/1 | false | 3 | 49058 | 36864 | 197.332s | 197.332s | skipped |
| caesar | m | 1 | 1/1 | true | 1 | 114 | 1155 | 5.923s | 5.939s | not_applicable |
| to_binary | prompt | 1 | 0/1 | false | 3 | 10644 | 4286 | 60.988s | 60.989s | skipped |
| to_binary | m | 1 | 1/1 | true | 1 | 90 | 1084 | 5.431s | 5.446s | not_applicable |
| count_primes | prompt | 1 | 1/1 | true | 4 | 17392 | 16053 | 115.187s | 115.56s | skipped |
| count_primes | m | 1 | 1/1 | true | 1 | 90 | 1111 | 5.584s | 5.6s | not_applicable |
| smallest_divisor | prompt | 1 | 1/1 | true | 4 | 41452 | 26898 | 146.117s | 146.152s | skipped |
| smallest_divisor | m | 1 | 1/1 | true | 1 | 89 | 1083 | 5.509s | 5.526s | not_applicable |
| second_largest | prompt | 1 | 0/1 | false | 3 | 47032 | 36864 | 196.756s | 196.759s | skipped |
| second_largest | m | 1 | 1/1 | true | 1 | 103 | 1053 | 5.442s | 5.46s | not_applicable |
| merge_sorted | prompt | 1 | 0/1 | false | 3 | 50628 | 36864 | 197.731s | 197.732s | skipped |
| merge_sorted | m | 1 | 1/1 | true | 1 | 102 | 1123 | 5.753s | 5.769s | not_applicable |

| pair | E pass@1 | M pass@1 | passed delta | calls delta | prompt delta |
|---|---|---|---|---|---|
| caesar | false | true | 1 | -2 | -48944 |
| to_binary | false | true | 1 | -2 | -10554 |
| count_primes | true | true | 0 | -3 | -17302 |
| smallest_divisor | true | true | 0 | -3 | -41363 |
| second_largest | false | true | 1 | -2 | -46929 |
| merge_sorted | false | true | 1 | -2 | -50526 |

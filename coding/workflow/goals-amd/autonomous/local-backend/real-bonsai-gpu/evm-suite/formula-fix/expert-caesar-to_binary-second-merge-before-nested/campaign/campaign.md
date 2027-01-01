# Bugyguard campaign: bonsai-evm-expert

pass: false  pass_rate: 0.5  min_pass_rate: 1  tasks: 8 (passed 4, failed 4)
calls: 16  prompt_tokens: 157227  completion_tokens: 119293  model_seconds: 752.603s  total_seconds: 752.677s
review: passed=0 failed=0 findings=0

| task | kind | runs | passed | pass@1 | calls | prompt | completion | model_s | total_s | review |
|---|---|---|---|---|---|---|---|---|---|---|
| caesar | prompt | 1 | 0/1 | false | 3 | 48998 | 36864 | 196.365s | 196.366s | skipped |
| caesar | m | 1 | 1/1 | true | 1 | 114 | 1155 | 5.931s | 5.948s | not_applicable |
| to_binary | prompt | 1 | 0/1 | false | 3 | 10644 | 4286 | 60.991s | 60.992s | skipped |
| to_binary | m | 1 | 1/1 | true | 1 | 90 | 1084 | 5.43s | 5.446s | not_applicable |
| second_largest | prompt | 1 | 0/1 | false | 3 | 47068 | 36864 | 196.023s | 196.027s | skipped |
| second_largest | m | 1 | 1/1 | true | 1 | 103 | 1053 | 5.415s | 5.432s | not_applicable |
| merge_sorted | prompt | 1 | 0/1 | false | 3 | 50108 | 36864 | 274.211s | 274.212s | skipped |
| merge_sorted | m | 1 | 1/1 | true | 1 | 102 | 1123 | 8.237s | 8.254s | not_applicable |

| pair | E pass@1 | M pass@1 | passed delta | calls delta | prompt delta |
|---|---|---|---|---|---|
| caesar | false | true | 1 | -2 | -48884 |
| to_binary | false | true | 1 | -2 | -10554 |
| second_largest | false | true | 1 | -2 | -46965 |
| merge_sorted | false | true | 1 | -2 | -50006 |

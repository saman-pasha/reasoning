# Bugyguard campaign: bonsai-evm-master

pass: false  pass_rate: 0  min_pass_rate: 1  tasks: 4 (passed 0, failed 4)
calls: 11  prompt_tokens: 155517  completion_tokens: 206040  model_seconds: 1391.678s  total_seconds: 1391.883s
review: passed=0 failed=0 findings=0

| task | kind | runs | passed | pass@1 | calls | prompt | completion | model_s | total_s | review |
|---|---|---|---|---|---|---|---|---|---|---|
| btree_master | prompt | 1 | 0/1 | false | 5 | 144562 | 147518 | 1081.205s | 1081.206s | skipped |
| btree_master | m | 1 | 0/1 | false | 1 | 161 | 5091 | 25.689s | 25.794s | not_applicable |
| mvcc_acid | prompt | 1 | 0/1 | false | 4 | 10454 | 5047 | 25.748s | 25.749s | skipped |
| mvcc_acid | m | 1 | 0/1 | false | 1 | 340 | 48384 | 259.036s | 259.134s | not_applicable |

| pair | E pass@1 | M pass@1 | passed delta | calls delta | prompt delta |
|---|---|---|---|---|---|
| btree_master | false | false | 0 | -4 | -144401 |
| mvcc_acid | false | false | 0 | -3 | -10114 |

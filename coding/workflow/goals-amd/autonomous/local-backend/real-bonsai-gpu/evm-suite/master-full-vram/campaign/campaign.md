# Bugyguard campaign: bonsai-evm-master

pass: false  pass_rate: 0  min_pass_rate: 1  tasks: 4 (passed 0, failed 4)
calls: 11  prompt_tokens: 51978  completion_tokens: 112676  model_seconds: 655.0989999999999s  total_seconds: 655.2860000000001s
review: passed=0 failed=0 findings=0

| task | kind | runs | passed | pass@1 | calls | prompt | completion | model_s | total_s | review |
|---|---|---|---|---|---|---|---|---|---|---|
| btree_master | prompt | 1 | 0/1 | false | 5 | 9316 | 7262 | 66.78s | 66.781s | skipped |
| btree_master | m | 1 | 0/1 | false | 1 | 161 | 5091 | 25.542s | 25.636s | not_applicable |
| mvcc_acid | prompt | 1 | 0/1 | false | 4 | 42161 | 51939 | 301.313s | 301.313s | skipped |
| mvcc_acid | m | 1 | 0/1 | false | 1 | 340 | 48384 | 261.464s | 261.556s | not_applicable |

| pair | E pass@1 | M pass@1 | passed delta | calls delta | prompt delta |
|---|---|---|---|---|---|
| btree_master | false | false | 0 | -4 | -9155 |
| mvcc_acid | false | false | 0 | -3 | -41821 |

# Bugyguard campaign: bonsai-evm-hard

pass: false  pass_rate: 0.5  min_pass_rate: 1  tasks: 4 (passed 2, failed 2)
calls: 8  prompt_tokens: 80552  completion_tokens: 54077  model_seconds: 320.44100000000003s  total_seconds: 320.495s
review: passed=0 failed=0 findings=0

| task | kind | runs | passed | pass@1 | calls | prompt | completion | model_s | total_s | review |
|---|---|---|---|---|---|---|---|---|---|---|
| triangle_kind | prompt | 1 | 0/1 | false | 3 | 21255 | 15146 | 109.238s | 109.238s | skipped |
| triangle_kind | m | 1 | 1/1 | true | 1 | 108 | 1124 | 5.702s | 5.718s | not_applicable |
| word_count | prompt | 1 | 0/1 | false | 3 | 59122 | 36864 | 200.644s | 200.666s | skipped |
| word_count | m | 1 | 1/1 | true | 1 | 67 | 943 | 4.857s | 4.873s | not_applicable |

| pair | E pass@1 | M pass@1 | passed delta | calls delta | prompt delta |
|---|---|---|---|---|---|
| triangle_kind | false | true | 1 | -2 | -21147 |
| word_count | false | true | 1 | -2 | -59055 |

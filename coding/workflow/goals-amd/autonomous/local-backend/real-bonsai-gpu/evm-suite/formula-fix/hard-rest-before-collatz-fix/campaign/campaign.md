# Bugyguard campaign: bonsai-evm-hard

pass: false  pass_rate: 0.625  min_pass_rate: 1  tasks: 8 (passed 5, failed 3)
calls: 16  prompt_tokens: 139695  completion_tokens: 96929  model_seconds: 567.7740000000001s  total_seconds: 568.243s
review: passed=0 failed=0 findings=0

| task | kind | runs | passed | pass@1 | calls | prompt | completion | model_s | total_s | review |
|---|---|---|---|---|---|---|---|---|---|---|
| triangle_kind | prompt | 1 | 0/1 | false | 3 | 21255 | 15146 | 107.541s | 107.542s | skipped |
| triangle_kind | m | 1 | 1/1 | true | 1 | 108 | 1124 | 5.659s | 5.675s | not_applicable |
| is_palindrome | prompt | 1 | 1/1 | true | 3 | 37875 | 25807 | 141.634s | 142.031s | skipped |
| is_palindrome | m | 1 | 1/1 | true | 1 | 72 | 1042 | 5.257s | 5.273s | not_applicable |
| word_count | prompt | 1 | 0/1 | false | 3 | 59122 | 36864 | 200.59s | 200.596s | skipped |
| word_count | m | 1 | 1/1 | true | 1 | 67 | 943 | 4.873s | 4.89s | not_applicable |
| collatz_steps | prompt | 1 | 0/1 | false | 3 | 21108 | 14912 | 96.702s | 96.702s | skipped |
| collatz_steps | m | 1 | 1/1 | true | 1 | 88 | 1091 | 5.518s | 5.534s | not_applicable |

| pair | E pass@1 | M pass@1 | passed delta | calls delta | prompt delta |
|---|---|---|---|---|---|
| triangle_kind | false | true | 1 | -2 | -21147 |
| is_palindrome | true | true | 0 | -2 | -37803 |
| word_count | false | true | 1 | -2 | -59055 |
| collatz_steps | false | true | 1 | -2 | -21020 |

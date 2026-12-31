# Bugyguard campaign: bonsai-evm-hard

pass: false  pass_rate: 0.6875  min_pass_rate: 1  tasks: 16 (passed 11, failed 5)
calls: 32  prompt_tokens: 230817  completion_tokens: 182427  model_seconds: 1038.648s  total_seconds: 1038.908s
review: passed=0 failed=0 findings=0

| task | kind | runs | passed | pass@1 | calls | prompt | completion | model_s | total_s | review |
|---|---|---|---|---|---|---|---|---|---|---|
| triangle_kind | prompt | 1 | 0/1 | false | 3 | 21255 | 15146 | 109.409s | 109.41s | skipped |
| triangle_kind | m | 1 | 1/1 | true | 1 | 108 | 1124 | 5.692s | 5.709s | not_applicable |
| reverse_string | prompt | 1 | 1/1 | true | 3 | 10350 | 3762 | 35.337s | 35.38s | skipped |
| reverse_string | m | 1 | 1/1 | true | 1 | 61 | 989 | 4.971s | 4.988s | not_applicable |
| count_vowels | prompt | 1 | 0/1 | false | 3 | 31813 | 25906 | 140.401s | 140.401s | skipped |
| count_vowels | m | 1 | 1/1 | true | 1 | 70 | 1069 | 5.496s | 5.511s | not_applicable |
| is_palindrome | prompt | 1 | 0/1 | false | 3 | 48850 | 36864 | 197.585s | 197.586s | skipped |
| is_palindrome | m | 1 | 1/1 | true | 1 | 72 | 1042 | 5.32s | 5.337s | not_applicable |
| word_count | prompt | 1 | 0/1 | false | 3 | 59422 | 36864 | 201.574s | 201.582s | skipped |
| word_count | m | 1 | 1/1 | true | 1 | 67 | 943 | 4.864s | 4.881s | not_applicable |
| digital_root | prompt | 1 | 1/1 | true | 5 | 33931 | 39225 | 206.506s | 206.546s | skipped |
| digital_root | m | 1 | 1/1 | true | 1 | 97 | 1083 | 5.523s | 5.538s | not_applicable |
| reverse_digits | prompt | 1 | 1/1 | true | 1 | 3284 | 1324 | 7.764s | 7.799s | skipped |
| reverse_digits | m | 1 | 1/1 | true | 1 | 97 | 1083 | 5.468s | 5.484s | not_applicable |
| collatz_steps | prompt | 1 | 0/1 | false | 3 | 21252 | 14912 | 97.152s | 97.153s | skipped |
| collatz_steps | m | 1 | 1/1 | true | 1 | 88 | 1091 | 5.586s | 5.603s | not_applicable |

| pair | E pass@1 | M pass@1 | passed delta | calls delta | prompt delta |
|---|---|---|---|---|---|
| triangle_kind | false | true | 1 | -2 | -21147 |
| reverse_string | true | true | 0 | -2 | -10289 |
| count_vowels | false | true | 1 | -2 | -31743 |
| is_palindrome | false | true | 1 | -2 | -48778 |
| word_count | false | true | 1 | -2 | -59355 |
| digital_root | true | true | 0 | -4 | -33834 |
| reverse_digits | true | true | 0 | 0 | -3187 |
| collatz_steps | false | true | 1 | -2 | -21164 |

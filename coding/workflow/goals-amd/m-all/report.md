# bugyguard M (model-only) baseline — m-all

Total cells: 84; passed: 58
Pass by language: python 28/28, c 27/28, cocolog 3/28
Tokens: {'prompt_tokens': 8887, 'completion_tokens': 191744, 'wall_seconds': 4642.696999999999}

| task | lang | pass | stage | prompt tok | completion tok | wall s | code lines |
|---|---|---|---|---|---|---|---|
| absolute | c | PASS | ok | 122 | 130 | 2.253 | 3 |
| absolute | cocolog | FAIL | test_fail | 118 | 6588 | 96.514 | 6 |
| absolute | python | PASS | ok | 73 | 49 | 1.075 | 2 |
| caesar | c | PASS | ok | 161 | 525 | 6.651 | 24 |
| caesar | cocolog | FAIL | empty_code | 154 | 8192 | 131.597 | 0 |
| caesar | python | PASS | ok | 94 | 275 | 3.141 | 12 |
| collatz_steps | c | PASS | ok | 141 | 167 | 2.456 | 13 |
| collatz_steps | cocolog | FAIL | empty_code | 137 | 8192 | 119.348 | 0 |
| collatz_steps | python | PASS | ok | 78 | 167 | 2.433 | 9 |
| count_bits | c | PASS | ok | 126 | 181 | 2.772 | 9 |
| count_bits | cocolog | FAIL | empty_code | 122 | 8192 | 120.728 | 0 |
| count_bits | python | PASS | ok | 82 | 126 | 2.166 | 2 |
| count_primes | c | PASS | ok | 121 | 460 | 5.436 | 17 |
| count_primes | cocolog | FAIL | empty_code | 117 | 8192 | 101.601 | 0 |
| count_primes | python | PASS | ok | 79 | 479 | 5.934 | 10 |
| count_vowels | c | PASS | ok | 117 | 202 | 2.843 | 15 |
| count_vowels | cocolog | FAIL | empty_code | 113 | 8192 | 119.823 | 0 |
| count_vowels | python | PASS | ok | 62 | 53 | 0.662 | 2 |
| digit_sum | c | PASS | ok | 122 | 254 | 3.51 | 9 |
| digit_sum | cocolog | FAIL | test_fail | 118 | 7607 | 104.839 | 8 |
| digit_sum | python | PASS | ok | 77 | 69 | 2.071 | 2 |
| digital_root | c | PASS | ok | 129 | 131 | 2.112 | 7 |
| digital_root | cocolog | FAIL | test_fail | 125 | 5000 | 73.168 | 7 |
| digital_root | python | PASS | ok | 78 | 103 | 1.756 | 2 |
| double | c | PASS | ok | 107 | 112 | 9.278 | 3 |
| double | cocolog | FAIL | test_fail | 103 | 4422 | 87.773 | 3 |
| double | python | PASS | ok | 71 | 56 | 1.678 | 2 |
| factorial | c | PASS | ok | 133 | 161 | 2.233 | 8 |
| factorial | cocolog | PASS | ok | 129 | 6225 | 92.319 | 6 |
| factorial | python | PASS | ok | 74 | 118 | 2.392 | 5 |
| fibonacci | c | PASS | ok | 129 | 261 | 3.515 | 14 |
| fibonacci | cocolog | FAIL | model_error:timed out | 0 | 0 | 600.1 | 0 |
| fibonacci | python | PASS | ok | 84 | 78 | 1.498 | 7 |
| is_even | c | PASS | ok | 114 | 188 | 3.046 | 3 |
| is_even | cocolog | FAIL | test_fail | 112 | 7018 | 98.66 | 3 |
| is_even | python | PASS | ok | 77 | 50 | 1.092 | 2 |
| is_palindrome | c | PASS | ok | 116 | 251 | 3.428 | 23 |
| is_palindrome | cocolog | FAIL | empty_code | 114 | 8192 | 123.11 | 0 |
| is_palindrome | python | PASS | ok | 66 | 55 | 1.217 | 2 |
| is_positive | c | PASS | ok | 116 | 101 | 1.745 | 3 |
| is_positive | cocolog | FAIL | model_error:timed out | 0 | 0 | 600.02 | 0 |
| is_positive | python | PASS | ok | 78 | 26 | 0.841 | 2 |
| is_prime | c | PASS | ok | 116 | 204 | 2.917 | 9 |
| is_prime | cocolog | FAIL | test_fail | 114 | 8067 | 118.093 | 7 |
| is_prime | python | PASS | ok | 72 | 114 | 1.706 | 11 |
| leap_year | c | PASS | ok | 113 | 131 | 2.013 | 4 |
| leap_year | cocolog | FAIL | test_fail | 111 | 4106 | 56.767 | 3 |
| leap_year | python | PASS | ok | 76 | 92 | 1.417 | 2 |
| max_of_two | c | PASS | ok | 132 | 155 | 130.712 | 4 |
| max_of_two | cocolog | FAIL | test_fail | 125 | 5322 | 196.894 | 2 |
| max_of_two | python | PASS | ok | 80 | 54 | 54.903 | 4 |
| merge_sorted | c | PASS | ok | 174 | 763 | 11.006 | 31 |
| merge_sorted | cocolog | FAIL | empty_code | 144 | 8192 | 121.573 | 0 |
| merge_sorted | python | PASS | ok | 85 | 170 | 2.384 | 17 |
| power | c | PASS | ok | 144 | 804 | 72.719 | 9 |
| power | cocolog | FAIL | test_fail | 137 | 6575 | 340.671 | 15 |
| power | python | PASS | ok | 84 | 129 | 11.805 | 5 |
| reverse_digits | c | PASS | ok | 132 | 210 | 2.968 | 9 |
| reverse_digits | cocolog | PASS | ok | 128 | 6216 | 94.878 | 10 |
| reverse_digits | python | PASS | ok | 82 | 82 | 1.5 | 2 |
| reverse_string | c | FAIL | test_fail | 97 | 829 | 11.856 | 15 |
| reverse_string | cocolog | FAIL | empty_code | 93 | 8192 | 122.198 | 0 |
| reverse_string | python | PASS | ok | 54 | 35 | 0.461 | 2 |
| second_largest | c | PASS | ok | 144 | 385 | 4.935 | 20 |
| second_largest | cocolog | PASS | ok | 133 | 5474 | 78.137 | 17 |
| second_largest | python | PASS | ok | 84 | 123 | 1.859 | 10 |
| smallest_divisor | c | PASS | ok | 126 | 292 | 3.844 | 12 |
| smallest_divisor | cocolog | FAIL | empty_code | 122 | 8192 | 118.967 | 0 |
| smallest_divisor | python | PASS | ok | 76 | 279 | 3.395 | 9 |
| square | c | PASS | ok | 108 | 82 | 1.586 | 4 |
| square | cocolog | FAIL | test_fail | 104 | 5721 | 86.073 | 2 |
| square | python | PASS | ok | 70 | 52 | 1.678 | 2 |
| to_binary | c | PASS | ok | 129 | 365 | 4.893 | 15 |
| to_binary | cocolog | FAIL | test_fail | 125 | 7162 | 104.313 | 14 |
| to_binary | python | PASS | ok | 78 | 122 | 1.879 | 8 |
| to_fahrenheit | c | PASS | ok | 115 | 132 | 2.13 | 4 |
| to_fahrenheit | cocolog | FAIL | test_fail | 115 | 4774 | 65.664 | 3 |
| to_fahrenheit | python | PASS | ok | 76 | 72 | 1.402 | 2 |
| triangle_kind | c | PASS | ok | 171 | 219 | 3.014 | 12 |
| triangle_kind | cocolog | FAIL | empty_code | 161 | 8192 | 119.672 | 0 |
| triangle_kind | python | PASS | ok | 96 | 166 | 2.304 | 10 |
| word_count | c | PASS | ok | 108 | 309 | 4.384 | 17 |
| word_count | cocolog | FAIL | empty_code | 104 | 8192 | 122.152 | 0 |
| word_count | python | PASS | ok | 60 | 157 | 2.141 | 2 |

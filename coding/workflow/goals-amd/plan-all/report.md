# bugyguard plan-task E run — plan-all

Tasks: 37; pass: 33/37 (0.8919)
Internal target pass: cocolog 34/37, python 34/37, c 34/37
External: python 33/37, c 33/37, cocolog 33/37
Tokens: {'calls': 54, 'prompt_tokens': 169715, 'completion_tokens': 254005, 'seconds': 5001.791}

| task | pass | cocolog | python | c | external | calls | tokens | wall s |
|---|---|---|---|---|---|---|---|---|
| binary_search | PASS | PASS | PASS | PASS | c:ok,cocolog:ok,python:ok | 1 | 2673+3863 | 375.859 |
| binomial | PASS | PASS | PASS | PASS | c:ok,cocolog:ok,python:ok | 1 | 4978+12630 | 180.33 |
| btree_levels | FAIL | - | - | - |  | - | -+- | 900.103 |
| caesar | PASS | PASS | PASS | PASS | c:ok,cocolog:ok,python:ok | 1 | 5038+10665 | 148.68 |
| calculate | FAIL | - | - | - |  | 0 | 5120+12288 | 168.464 |
| collatz_steps | PASS | PASS | PASS | PASS | c:ok,cocolog:ok,python:ok | 2 | 5375+5292 | 87.395 |
| compound | FAIL | PASS | PASS | PASS | c:fail,cocolog:fail,python:fail | 3 | 7492+16643 | 253.221 |
| count_bits | PASS | PASS | PASS | PASS | c:ok,cocolog:ok,python:ok | 1 | 2466+1861 | 31.505 |
| count_divisors | PASS | PASS | PASS | PASS | c:ok,cocolog:ok,python:ok | 1 | 2476+1280 | 26.495 |
| count_primes | PASS | PASS | PASS | PASS | c:ok,cocolog:ok,python:ok | 1 | 4926+8405 | 132.325 |
| count_vowels | PASS | PASS | PASS | PASS | c:ok,cocolog:ok,python:ok | 1 | 2486+2464 | 216.799 |
| digit_sum | PASS | PASS | PASS | PASS | c:ok,cocolog:ok,python:ok | 1 | 2453+2235 | 40.16 |
| digital_root | PASS | PASS | PASS | PASS | c:ok,cocolog:ok,python:ok | 2 | 5244+3457 | 78.78 |
| factorial | PASS | PASS | PASS | PASS | c:ok,cocolog:ok,python:ok | 2 | 3827+11854 | 215.79 |
| fibonacci | PASS | PASS | PASS | PASS | c:ok,cocolog:ok,python:ok | 1 | 2467+2196 | 33.665 |
| gcd | PASS | PASS | PASS | PASS | c:ok,cocolog:ok,python:ok | 1 | 2478+1873 | 25.707 |
| is_palindrome | PASS | PASS | PASS | PASS | c:ok,cocolog:ok,python:ok | 3 | 8123+5394 | 174.476 |
| is_perfect | PASS | PASS | PASS | PASS | c:ok,cocolog:ok,python:ok | 1 | 4948+6574 | 108.296 |
| is_prime | FAIL | - | - | - |  | 0 | 4914+12288 | 177.9 |
| isqrt | PASS | PASS | PASS | PASS | c:ok,cocolog:ok,python:ok | 1 | 2459+7948 | 143.55 |
| join_words | PASS | PASS | PASS | PASS | c:ok,cocolog:ok,python:ok | 2 | 5000+2088 | 184.182 |
| leap_year | PASS | PASS | PASS | PASS | c:ok,cocolog:ok,python:ok | 1 | 2455+1263 | 31.717 |
| merge_sorted | PASS | PASS | PASS | PASS | c:ok,cocolog:ok,python:ok | 1 | 2849+7366 | 91.402 |
| power | PASS | PASS | PASS | PASS | c:ok,cocolog:ok,python:ok | 2 | 6600+19452 | 277.68 |
| range_mean | PASS | PASS | PASS | PASS | c:ok,cocolog:ok,python:ok | 1 | 2483+3828 | 56.115 |
| reverse_digits | PASS | PASS | PASS | PASS | c:ok,cocolog:ok,python:ok | 1 | 3978+15498 | 227.588 |
| reverse_string | PASS | PASS | PASS | PASS | c:ok,cocolog:ok,python:ok | 1 | 2461+1152 | 74.678 |
| running_max | PASS | PASS | PASS | PASS | c:ok,cocolog:ok,python:ok | 2 | 5354+3986 | 335.184 |
| second_largest | PASS | PASS | PASS | PASS | c:ok,cocolog:ok,python:ok | 1 | 5302+15104 | 209.733 |
| smallest_divisor | PASS | PASS | PASS | PASS | c:ok,cocolog:ok,python:ok | 4 | 13284+13437 | 212.994 |
| stable_sort | PASS | PASS | PASS | PASS | c:ok,cocolog:ok,python:ok | 2 | 5269+6550 | 85.673 |
| to_binary | PASS | PASS | PASS | PASS | c:ok,cocolog:ok,python:ok | 1 | 2471+2761 | 42.808 |
| to_fahrenheit | PASS | PASS | PASS | PASS | c:ok,cocolog:ok,python:ok | 2 | 5296+2222 | 32.208 |
| transpose | PASS | PASS | PASS | PASS | c:ok,cocolog:ok,python:ok | 5 | 17040+24154 | 335.698 |
| triangle_kind | PASS | PASS | PASS | PASS | c:ok,cocolog:ok,python:ok | 1 | 2544+3082 | 49.696 |
| word_count | PASS | PASS | PASS | PASS | c:ok,cocolog:ok,python:ok | 1 | 2477+1612 | 26.553 |
| word_lengths | PASS | PASS | PASS | PASS | c:ok,cocolog:ok,python:ok | 2 | 4909+1240 | 126.107 |

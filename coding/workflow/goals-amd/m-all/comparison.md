# E vs M three-language comparison — m-all

Tasks: 28 (easy+medium+hard+expert function bank)

| arm | Python | C | Cocolog |
|---|---|---|---|
| E (reasoning facts-only, all 3 targets per task) | 28/28 | 28/28 | 28/28 |
| M (model-only, one call per language) | 28/28 | 27/28 | 3/28 |

NO FAIR COMPARISON. Two of the failed Cocolog cells, `fibonacci` and
`is_positive`, got no answer from the host and say nothing of the model's
programs; 11 more are replies cut at 8,192 tokens, which were not asked again,
while a cut reply of arm E was. One task of arm E, `count_primes`, passed in a
second run after it had failed; no cell of arm M was asked again. `../README.md`
and `../FINAL.md` say what else was unequal.

## Token/time
- E tasks (all 3 languages): prompt 97175, completion 117796, model seconds 2245.5
- M three languages: prompt 8887, completion 191744, wall seconds 4642.7

## Per task

| task | E pass all3 | E prompt+comp | E sec | M py | M c | M cocolog | M prompt+comp | M sec |
|---|---|---|---|---|---|---|---|---|
| absolute | PASS | 2470+200 | 2.9 | PASS | PASS | FAIL:test_fail | 313+6767 | 99.8 |
| caesar | PASS | 5072+9479 | 139.5 | PASS | PASS | FAIL:empty_code | 409+8992 | 141.4 |
| collatz_steps | PASS | 2501+3007 | 42.8 | PASS | PASS | FAIL:empty_code | 356+8526 | 124.2 |
| count_bits | PASS | 2483+3404 | 50.5 | PASS | PASS | FAIL:empty_code | 330+8499 | 125.7 |
| count_primes | PASS | 2478+4033 | 313.1 | PASS | PASS | FAIL:empty_code | 317+9131 | 113.0 |
| count_vowels | PASS | 2486+2080 | 29.5 | PASS | PASS | FAIL:empty_code | 292+8447 | 123.3 |
| digit_sum | PASS | 2474+1152 | 15.4 | PASS | PASS | FAIL:test_fail | 317+7930 | 110.4 |
| digital_root | PASS | 2481+1441 | 30.4 | PASS | PASS | FAIL:test_fail | 332+5234 | 77.0 |
| double | PASS | 2455+391 | 5.5 | PASS | PASS | FAIL:test_fail | 281+4590 | 98.7 |
| factorial | PASS | 2482+3568 | 50.9 | PASS | PASS | PASS | 336+6504 | 96.9 |
| fibonacci | PASS | 4954+10984 | 156.2 | PASS | PASS | FAIL:model_error:timed out | 213+339 | 605.1 |
| is_even | PASS | 2473+479 | 6.8 | PASS | PASS | FAIL:test_fail | 303+7256 | 102.8 |
| is_palindrome | PASS | 2491+2162 | 31.2 | PASS | PASS | FAIL:empty_code | 296+8498 | 127.8 |
| is_positive | PASS | 2475+328 | 4.5 | PASS | PASS | FAIL:model_error:timed out | 194+127 | 602.6 |
| is_prime | PASS | 6328+19541 | 269.9 | PASS | PASS | FAIL:test_fail | 302+8385 | 122.7 |
| leap_year | PASS | 2468+678 | 23.9 | PASS | PASS | FAIL:test_fail | 300+4329 | 60.2 |
| max_of_two | PASS | 2500+324 | 6.5 | PASS | PASS | FAIL:test_fail | 337+5531 | 382.5 |
| merge_sorted | PASS | 9119+13182 | 180.9 | PASS | PASS | FAIL:empty_code | 403+9125 | 135.0 |
| power | PASS | 7544+7542 | 126.7 | PASS | PASS | FAIL:test_fail | 365+7508 | 425.2 |
| reverse_digits | PASS | 2488+903 | 12.7 | PASS | PASS | PASS | 342+6508 | 99.3 |
| reverse_string | PASS | 2461+2062 | 31.1 | PASS | FAIL:test_fail | FAIL:empty_code | 244+9056 | 134.5 |
| second_largest | PASS | 7080+17720 | 477.9 | PASS | PASS | PASS | 361+5982 | 84.9 |
| smallest_divisor | PASS | 4964+6665 | 100.6 | PASS | PASS | FAIL:empty_code | 324+8763 | 126.2 |
| square | PASS | 2456+290 | 13.5 | PASS | PASS | FAIL:test_fail | 282+5855 | 89.3 |
| to_binary | PASS | 2486+1898 | 34.4 | PASS | PASS | FAIL:test_fail | 332+7649 | 111.1 |
| to_fahrenheit | PASS | 2484+1136 | 14.1 | PASS | PASS | FAIL:test_fail | 306+4978 | 69.2 |
| triangle_kind | PASS | 2549+1233 | 45.9 | PASS | PASS | FAIL:empty_code | 428+8577 | 125.0 |
| word_count | PASS | 2473+1914 | 28.4 | PASS | PASS | FAIL:empty_code | 272+8658 | 128.7 |

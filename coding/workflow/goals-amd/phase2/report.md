# bugyguard three-language E run — phase2

Tasks: 12; pass: 11/12 (0.9167)
Internal target pass: cocolog 11/12, python 11/12, c 11/12
External test pass: python 11/12, c 5/6, cocolog 5/6
Model tokens: {'calls': 15, 'prompt_tokens': 43385, 'completion_tokens': 41453, 'seconds': 706.006}

| task | difficulty | pass | cocolog | python | c | external | calls | tokens | wall s |
|---|---|---|---|---|---|---|---|---|---|
| caesar | expert | PASS | PASS | PASS | PASS | python:ok | 1 | 5072+9479 | 139.954 |
| collatz_steps | hard | PASS | PASS | PASS | PASS | c:ok,cocolog:ok,python:ok | 1 | 2501+3007 | 43.234 |
| count_primes | expert | FAIL | - | - | - |  | 4 | 10933+8609 | 179.691 |
| count_vowels | hard | PASS | PASS | PASS | PASS | python:ok | 1 | 2486+2080 | 29.914 |
| digital_root | hard | PASS | PASS | PASS | PASS | c:ok,cocolog:ok,python:ok | 1 | 2481+1441 | 30.768 |
| is_palindrome | hard | PASS | PASS | PASS | PASS | python:ok | 1 | 2491+2162 | 31.604 |
| reverse_digits | hard | PASS | PASS | PASS | PASS | c:ok,cocolog:ok,python:ok | 1 | 2488+903 | 13.11 |
| reverse_string | hard | PASS | PASS | PASS | PASS | python:ok | 1 | 2461+2062 | 31.492 |
| smallest_divisor | expert | PASS | PASS | PASS | PASS | c:ok,cocolog:ok,python:ok | 1 | 4964+6665 | 101.003 |
| to_binary | expert | PASS | PASS | PASS | PASS | python:ok | 1 | 2486+1898 | 34.822 |
| triangle_kind | hard | PASS | PASS | PASS | PASS | c:ok,cocolog:ok,python:ok | 1 | 2549+1233 | 46.355 |
| word_count | hard | PASS | PASS | PASS | PASS | python:ok | 1 | 2473+1914 | 28.737 |

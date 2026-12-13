# The endpoint's guide in C and Python (reasoning 2.20.0)

The owner (2026-12-13): "Benchmark if guide hasn't got any meaningful
effect remove from c and python too." Since 2.19.0 the endpoint sends no
guide for cocolog; this run asks whether its guides for C and Python
(coding/endpoint/prompts/c.md, 2 096 bytes; python.md, 1 503 bytes) do
anything a request can measure.

## The test (written before the run)

- **Lanes** (langs.pl, lang_gen.pl, since 2.20.0): `c_guide`, `c_noguide`,
  `python_guide`, `python_noguide`. Each is one direct call. The system
  prompt is a short base instruction ("You are a C programmer. Write a
  complete C program that reads standard input and writes standard output.
  Output only the source, with no Markdown fences and no explanation.", and
  the same for Python 3); a `guide` lane puts the endpoint's guide after
  it, after a blank line, as `ep_add_guide/3` puts it after the client's
  system prompt. The requirement, the verifier, the cases, the held-out
  split and the budget (3 calls, the repair loop) are the `c` and `python`
  lanes'.
- **Tasks**: `lcs`, `stable_sort`, `calculator`, `mvccs_acid`, the
  language runner's four. **Arm**: `plain`.
- **Trials**: 30, run as six processes of five trials each (seeds 101 to
  106), each process shuffling its sixteen cells a trial, so the four lanes
  run at the same hours.
- **Model**: the test environment's model, a thinking model behind an
  Anthropic-compatible URL, effort `low`, `max_tokens` 16000 (the runner's
  anthropic settings).
- **Primary measure**: the first program right (`pass_at_1`), guide
  against no guide, per language, stratified by task:
  Cochran-Mantel-Haenszel, and Fisher's exact test on the pooled counts.
- **Secondary**: the final program right (`final_pass`), the calls, the
  tokens.
- **The decision**: the guide stays for a language only where it makes
  the first or the final program right more often with one-sided p < 0.05
  (CMH). Else it has no meaningful effect, and the endpoint stops sending
  it by default, as for cocolog since 2.19.0; a switch sends it again.
- **A stated confound**: the guide is written for an agent with tools
  (OpenCode's), and some of its lines ("Compile and run the program before
  you say it is done") ask for what one call cannot do. The repair loop
  gives each lane the compiler's and the cases' report, the same in both.

## The result

480 cells, 2026-12-13, at commit `5447e3d1` with the four lanes added
(`runs.jsonl` here, the model's name taken out of each row). About 820
model calls and 8.8 million tokens. The four lanes ran side by side in
each process, so they met the same hours of the provider.

**The first program right** (the primary measure):

| task | C, guide | C, no guide | Python, guide | Python, no guide |
|---|---|---|---|---|
| `lcs` | 28/30 | 29/30 | 30/30 | 30/30 |
| `stable_sort` | 26/30 | 30/30 | 22/30 | 30/30 |
| `calculator` | 25/30 | 29/30 | 29/30 | 30/30 |
| `mvccs_acid` | 4/30 | 3/30 | 5/30 | 7/30 |
| all | **83/120** | **91/120** | **86/120** | **97/120** |

- C: the guide better, CMH one-sided p = 0.95; worse, p = 0.052.
  Fisher on the pooled counts: two-sided p = 0.31.
- Python: the guide better, CMH one-sided p = 0.99; worse, **p = 0.009**.
  Fisher: two-sided p = 0.13.

**The final program right:**

| task | C, guide | C, no guide | Python, guide | Python, no guide |
|---|---|---|---|---|
| `lcs`, `stable_sort`, `calculator` | 90/90 | 89/90 | 90/90 | 90/90 |
| `mvccs_acid` | 18/30 | 14/30 | 23/30 | 27/30 |
| all | 108/120 | 103/120 | 113/120 | 117/120 |

- C: the guide better, CMH one-sided p = 0.16.
- Python: the guide better, CMH one-sided p = 0.85; worse, p = 0.15.

**What each lane cost:**

| lane | calls a cell | tokens (prompt + completion) | seconds a cell | replies with no text |
|---|---|---|---|---|
| `c_guide` | 1.48 | 382 873 + 2 743 850 = 3 126 723 | 84.6 | 73 |
| `c_noguide` | 1.43 | 228 317 + 2 355 400 = 2 583 717 | 71.0 | 62 |
| `python_guide` | 1.41 | 238 674 + 1 320 925 = 1 559 599 | 41.2 | 24 |
| `python_noguide` | 1.27 | 154 408 + 1 385 240 = 1 539 648 | 43.2 | 27 |

C's guide cost 21 % more tokens. `mvccs_acid` took most of the time:
its cells took 43 to 521 s (median about 200 s), and about 42 % of its
calls gave thinking and no text, at the 16 000-token limit; the other
three tasks took about 4 s a cell.

## The decision

By the test above, **neither guide stays**: neither made the first or the
final program right more often (one-sided p 0.95 and 0.16 for C, 0.99 and
0.85 for Python). Since reasoning 2.20.0 the endpoint sends no guide to
any model by default; `CODING_ENDPOINT_C_GUIDE=on` and
`CODING_ENDPOINT_PYTHON_GUIDE=on` send them as before.

## A fault of the harness this run found

51 of the 480 first programs failed with a line that is three backquotes
alone at their end, and no opening fence: a syntax error in C and in
Python. The model ended its thinking with the opening fence and began its
text with the code; `v2_lang_strip_fence/2` took a closing fence off only
after an opening one. It came in every lane (C 11 and 9 first programs
with the guide and without, Python 19 and 12). `fence-reverify.txt` has
each of the 51 verified again with that line taken out, with no model
call: 36 are right. Counted so, the first program is right 89/120 with
C's guide against 95/120 without (CMH: better p = 0.88, worse p = 0.12),
and 103/120 with Python's against 106/120 (better p = 0.70, worse
p = 0.30). So Python's harm came from the fence, and with the harness
fixed neither guide does better or worse. Since 2.20.0 the harness takes
such a line off (`v2_lang_strip_fence/2`); runs before 2.20.0 that used
it (the `swipl` lane) are not comparable with runs after it on this
point.

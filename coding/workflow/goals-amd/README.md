# bugyguard three-language goal evidence (AMD backend)

Server-side runs of the E-vs-M task bank with bugyguard's prompt workflow,
model `deepseek-v41-flash-1214` (low effort), targets `cocolog,python,c`.

Each E task asks the model for facts only; the reasoning rules build the IR
and write Cocolog, Python and C. For scalar int/bool/float tasks `runner.py`
also generates independent external harnesses for all three languages and
runs them through `test_cmd`.

`phase1b` is the easy+medium batch (14 tasks, including one fact-repair after
failing external tests):

- 14/14 tasks passed
- internal target execution: cocolog 14/14, python 14/14, c 14/14
- external tests: python 14/14, c 14/14, cocolog 14/14
- model usage: 16 calls, 46,046 prompt tokens, 50,017 completion tokens,
  747.17 s

The per-task rows and token counts are in `phase1b/summary.json`; the compact
table is in `phase1b/report.md`. Artifact directories remain under
`/root/work/goals-amd/phase1b/` on the AMD server.

# bugyguard class-synth evidence (AMD server)

Generic class-sheet / object synthesis path beyond the carried class libraries.
The model (or an offline JSON file) supplies class facts only: field defaults,
method parameter/result types, preconditions and a small declarative statement
formula body. Cocolog reasoning rules validate the sheet, build a typed class
IR and write working Python, C and Cocolog implementations. Target generated
files are the only Python/C/Cocolog artifacts; runners, drivers, validation and
comparison remain in Cocolog.

## Result summary

| run | source | classes / methods | scenarios / cases | Python | C | Cocolog | cross-language |
|---|---|---|---|---|---|---|---|
| `prototype` supplied | offline supplied sheet | 6 / 24 | 7 / 56 | **56/56** | **56/56** | **56/56** | agree |
| `live-model` prompt | live AMD model, 1 call | 1 / 3 (Counter) | 1 / 7 | **7/7** | **7/7** | **7/7** | agree |
| Cocolog self-test `class_synth_tests.pl` (30 checks, `selftest.log`) | supplied + negatives | — | 56 + 1 wrong + negative sheet | all checks | all checks | all checks | **SELFTEST PASS** |

Prototype classes: `Counter` (increment/apply/reset/value), `BankAccount`
(deposit/withdraw/get_balance with `invalid_amount` and `insufficient_funds`),
`Point` (move/move_to/norm1/get_x/get_y), `Stack` (push/pop/size/clear with
`list(int)` and `empty_stack`), `Meter` (float/string fields), `Switch` (bool
field). State is checked after refused calls; all three backends return exactly
the same 56 outcomes and every expected outcome matches.

Live model evidence: `deepseek-v41-flash-1214` supplied the Counter class sheet
as JSON data in 1 call (366 prompt + 145 completion tokens, 1.8 s model time),
validated on round 1 with no faults, and generated implementations passed 7/7
in all three languages. `live-model/knowledge.json` preserves the reply.

## Files

Source (new):

- `coding/workflow/class_synth.pl` — parser/validator, typed class IR, Python/C/
  Cocolog writers, case parser, per-language drivers, Cocolog differential
  runner, live acquisition loop, artifact writer.
- `coding/workflow/bugyguard_class_synth.pl` — CLI (`--sheet-file`,
  `--cases-file`, `--prompt`, `--languages`, `--action validate|run|list`,
  `--out`, `--repairs`, `--timeout`).
- `coding/workflow/class_synth_tests.pl` — runs the self-test, which is
  `test/bugyguard/class_synth.pl` now. `selftest.log` is of an earlier self-test
  (prototype pass, validation-only, unsupported-formula rejection,
  wrong-expectation mismatch).
- `coding/workflow/class_sheets/` — `prototype.json`, `prototype_cases.json`,
  `live_counter_cases.json`, `invalid_string_builtin.json`,
  `wrong_counter_cases.json`, `README.md`.

Evidence (this directory):

- `report.md`, `summary.json`, `rows.jsonl`, `sheet.json`, `cases.json`,
  `knowledge.json`, `cli.log`, `selftest.log`
- `python/{solution.py,driver.py,test.log}`,
  `c/{solution.c,driver.c,test.log}`,
  `cocolog/{solution.pl,driver.pl,test.log}`
- `live-model/` — same artifact set for the single live Counter prompt run.

## Commands run

From the root of this repository, which is a directory `reasoning` beside the
checkout of Cocolog. The run writes over the recorded files of this directory:
name another `--out` to keep them.

```sh
export COCOLOG_LIBRARY="$(dirname "$PWD"):$(dirname "$PWD")/cocolog/library"

# Offline supplied-sheet prototype: 56 cases x 3 languages
../cocolog/cocolog -s coding/workflow/bugyguard_class_synth.pl -- \
  --sheet-file coding/workflow/class_sheets/prototype.json \
  --cases-file coding/workflow/class_sheets/prototype_cases.json \
  --out coding/workflow/goals-amd/class-synth --languages python,c,cocolog

# Cocolog self-test (all checks, negative cases)
../cocolog/cocolog -s coding/workflow/class_synth_tests.pl

# Live model class-sheet acquisition + 3-language test
export REASON_LIVE_API=openai \
       REASON_LIVE_URL=http://127.0.0.1:8080/v1/chat/completions \
       REASON_LIVE_KEY="$(cat KEYFILE)" \
       REASON_LIVE_MODEL=deepseek-v41-flash-1214 \
       REASON_LIVE_EFFORT=none REASON_API_CACHE=off
../cocolog/cocolog -s coding/workflow/bugyguard_class_synth.pl -- \
  --action run --prompt "Define a Counter class ..." \
  --cases-file coding/workflow/class_sheets/live_counter_cases.json \
  --out coding/workflow/goals-amd/class-synth/live-model \
  --languages python,c,cocolog
```

The per-language driver commands actually executed are recorded in each row's
`command` field in `rows.jsonl` / `summary.json`:

- Python: `cd <out>/python && ( python3 -I -B driver.py ) 2>&1`
- C: `cd <out>/c && ( clang -std=c17 -O2 -Wall -Wextra driver.c -lm -o driver && ./driver ) 2>&1`
- Cocolog: `cd <out>/cocolog && ( <cocolog> -s driver.pl ) 2>&1`

## Limits (explicit)

Supported now: 6-class prototype with scalar fields `int/float/bool/string` and
`list(int)`; constructor literal defaults; methods with params/result;
sequential `requires` raising named kinds; `let`/`set`/`return`/`raise`/`if`
statements; formula subset (arithmetic, comparisons, boolean ops,
abs/neg/float/trunc, string concat/len, list int literal and
len/get/set/insert/append/remove/sublist); transactional errors (refused calls
leave state unchanged; the generated files in this directory are from an earlier
writer, in which a return formula that raised came after the commit in Python and
C); C lists bounded to 256 elements, C string concat arena
1 MiB; Python/C/Cocolog differential comparison on ordered scenarios.

Not supported: loops, recursion, method-to-method calls, nested objects/classes
as fields, inheritance/interfaces, user helper functions, constructor
parameters, parameter mutation, `list(T)` other than `int`, nested lists/maps,
early returns inside `if`, string slicing/code/char/str/parse, class-level
invariants/proof obligations beyond expected scenario outcomes. BTree and
MVCCStore remain carried libraries (Python in `class_kernel.pl`, C and Cocolog in
`class_backend_runner.pl`).

## Exactly what remains toward arbitrary class/object synthesis

1. **General class/object IR in `coding/ir/program.pl`.** The main IR is
   function-only; class synthesis currently uses a separate bounded class IR
   and three dedicated writers. Arbitrary classes need first-class class
   declarations, fields with mutable/owned state, constructors with arguments,
   methods, `this`/method dispatch, records/structs and cross-language ABI.
2. **Control flow and recursion.** Add `while`/`for` over bounded ranges/lists,
   recursive methods, early return/break/continue, arbitrary nested `if`
   returns, method calls on self/other objects, local scoping, and step/limit
   semantics matching `program_call/5`.
3. **General data structures.** `list(T)` for every type and nested lists,
   maps/dictionaries (needed by MVCC snapshots), optional/null values, tuples,
   tree/node representations and BTree node child arrays; C dynamic allocation/
   ownership and Python/Cocolog parity for aliasing and equality; Cocolog object
   state threading. BTree/MVCC depend on these plus recursion and balance
   invariants.
4. **Type and effect system.** Class references, generics/parametric fields,
   structural equality/order, nullability, inheritance/interfaces/polymorphism,
   method overloads/default params/properties/static methods; frame conditions
   (which fields each method may change), exception kinds and transactional or
   in-place mutation semantics per class sheet.
5. **Behavior sheets and proof obligations.** Extend formulas with method calls
   and invariants; generated model-based/random state-machine scenarios,
   multi-instance aliasing tests, pre/post/frame obligations and an independent
   class IR reference (or equivalent proof) instead of only supplied expected
   outcomes.
6. **Writers.** Upgrade the C backend beyond fixed 256 lists / 1 MiB string
   arena to checked dynamic memory with cleanup; add dict/record/nested-object
   helpers; ensure Python/C/Cocolog semantics for floats, overflow, Unicode and
   error propagation are identical for the whole class language; integrate
   writer output with general compiler drivers and workspace/embed paths.
7. **Live workflow depth.** Multi-class prompt extraction, model fact repair
   loops driven by validation and test failures, cache/regression/history and
   endpoint route wiring (`POST /v1/bugyguard/class-synth`), plus larger
   randomized validation campaigns. Only one live Counter prompt was exercised
   here; offline supplied-sheet mode is the deterministic test path.
8. **Carried library retirement.** `coding/workflow/class_kernel.pl` and
   `class_libraries/{btree,mvcc}.py` stay until the general class IR supports
   loops, nested objects, maps and recursive state; then BTree and MVCCStore can
   be expressed as class sheets and generated like the prototype.

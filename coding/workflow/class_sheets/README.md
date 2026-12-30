# Class sheets (facts only)

`coding/workflow/class_synth.pl` reads a class specification as JSON data and
the reasoning rules write Python, C and Cocolog class implementations. The
model never supplies implementation code.

## Sheet shape

```json
{
  "classes": [
    {
      "name": "BankAccount",
      "fields": [
        {"name": "balance", "type": "int", "default": 0}
      ],
      "methods": [
        {
          "name": "withdraw",
          "params": [{"name": "amount", "type": "int"}],
          "result": "int",
          "requires": [
            {"when": "amount > 0", "raise": "invalid_amount"},
            {"when": "balance >= amount", "raise": "insufficient_funds"}
          ],
          "body": [
            {"set": "balance", "value": "balance - amount"},
            {"return": "balance"}
          ]
        }
      ]
    }
  ]
}
```

* Types: `int`, `float`, `bool`, `string`, `list(int)`.
* A field has a literal constructor default. Constructors take no parameters.
* A method has params, a result type or `"none"`, optional `requires` checks
  (`when` formula and `raise` kind), and a `body`.
* Statements: `{"let": "name", "value": "formula"}`,
  `{"set": "field", "value": "formula"}`, `{"return": "formula"}` (or
  `{"return": null}` for result `none`), `{"raise": "kind"}` and
  `{"if": "formula", "then": [...], "else": [...]}`.
* `return` is allowed only as the final top-level statement; `raise` ends its
  block. An `if` branch cannot contain `return`.
* Formulas come from `coding/plan/sheet.pl`: arithmetic and comparisons,
  booleans, `abs`/`neg`/`float`/`trunc`, `len`, string concatenation, and
  list literals plus `len`/`get`/`set`/`insert`/`append`/`remove`/`sublist`.
  String slicing/code/char/str/parse and method calls are refused by the
  class-synth validator.
* A raised error leaves the receiver unchanged in every backend: fields are
  copied to locals, statements mutate the locals, and values are committed only
  on successful return.

## Generated target APIs

* Python (`solution.py`): `class ClassName` with `__init__(self)` and methods;
  refused calls raise `ProgramError(kind)` with `.kind`.
* C (`solution.c`): `typedef struct ClassName { ... } ClassName;`,
  `ClassName ClassName_new(void);`, and
  `int ClassName_method(ClassName *self, <params>, [ResultType *out,] const char **error)`
  returning 1 on success or 0 with `*error` set to the raised kind; fields are
  committed only on success.
* Cocolog (`solution.pl`): `lowercase_new(cs_lowercase(fields...)).` and
  `lowercase_method(ObjIn, <params>, ObjOut[, Result])`; the receiver term is
  `cs_lowercase(...)`, refused calls throw `class_error(kind)` and leave the
  caller's state unchanged because methods return a new state term.

## Offline deterministic run

```sh
COCOLOG_LIBRARY="/root/work:/root/work/cocolog/library" \
../cocolog/cocolog -s coding/workflow/bugyguard_class_synth.pl -- \
  --sheet-file coding/workflow/class_sheets/prototype.json \
  --cases-file coding/workflow/class_sheets/prototype_cases.json \
  --out coding/workflow/goals-amd/class-synth \
  --languages python,c,cocolog
```

## Live model sheet

```sh
export COCOLOG_LIBRARY="/root/work:/root/work/cocolog/library"
export REASON_LIVE_API=openai
export REASON_LIVE_URL=http://127.0.0.1:8080/v1/chat/completions
export REASON_LIVE_KEY="$(cat /root/llm/api-key)"
export REASON_LIVE_MODEL=deepseek-v41-flash-1214
export REASON_LIVE_EFFORT=none
export REASON_API_CACHE=off
../cocolog/cocolog -s coding/workflow/bugyguard_class_synth.pl -- \
  --prompt "Define a Counter class ..." \
  --cases-file coding/workflow/class_sheets/live_counter_cases.json \
  --out coding/workflow/goals-amd/class-synth/live-model
```

The live path asks one class-sheet prompt, validates the reply as data, and can
retry with explicit faults (`--repairs N`). No implementation code is accepted
from the model.

## Fixtures

* `prototype.json` — Counter, BankAccount, Point, Stack, Meter, Switch.
* `prototype_cases.json` — 7 scenarios / 56 ordered calls with expected values
  or raised kinds.
* `live_counter_cases.json` — 1 scenario / 7 calls for the live Counter sheet.
* `invalid_string_builtin.json` — negative validation fixture (`str(x)`
  outside the class-synth formula subset).
* `wrong_counter_cases.json` — negative test where `value(3)` is expected as
  `value(99)`; the runner reports mismatches and fails.

## Tests and evidence

`coding/workflow/class_synth_tests.pl` is the Cocolog self-test. Results and
logs are under `coding/workflow/goals-amd/class-synth/`.

## Limits

Supported: scalar fields (`int`, `float`, `bool`, `string`), `list(int)`
fields, constructor defaults, methods with requires/raises, `let`/`set`/
`return`/`raise`/`if`, transactional errors, symbolic formula validation, and
Python/C/Cocolog writers with a shared Cocolog differential runner.

Not yet supported: loops, recursion, method-to-method calls, nested objects or
class-valued fields, inheritance/interfaces, helper functions, constructor
parameters, parameter mutation, `list(T)` for types other than `int`, nested
lists or maps, early returns inside `if`, string slice/code/char/str/parse,
dynamic C memory management (C lists are fixed capacity 256 and strings use a
1 MiB arena), and arbitrary BTree/MVCC state machines. Those remain on the
carried Python class libraries in `class_kernel.pl` until the class IR grows
control flow, nested data and object references.

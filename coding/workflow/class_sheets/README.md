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

* The sheet and the cases file are UTF-8 text.
* Types: `int`, `float`, `bool`, `string`, `list(int)`.
* A field has a literal constructor default. Constructors take no parameters.
* A method has params, a result type or `"none"`, optional `requires` checks,
  and a `body`.
* An object has the keys shown here and no others. A key that nothing reads,
  such as `require` or `do`, is refused and named, and so is a key that stands
  twice in one object: the fact behind it would be lost. The same holds in the
  cases file.
* A `requires` check is `{"when": "formula", "raise": "kind"}`. The `when` is
  the condition that must hold: the checks run in order before the body, and
  the call raises the kind when its condition is false. There is no `if` here.
* Statements: `{"let": "name", "value": "formula"}`,
  `{"set": "field", "value": "formula"}`, `{"return": "formula"}` (or
  `{"return": null}` for result `none`), `{"raise": "kind"}` and
  `{"if": "formula", "then": [...], "else": [...]}`, where `when` is read as
  `if`. A statement is exactly one of them: an object with two of these keys,
  such as `if` and `set`, is refused.
* `return` is allowed only as the final top-level statement; `raise` ends its
  block. An `if` branch cannot contain `return`.
* Formulas come from `coding/plan/sheet.pl`: arithmetic (`+ - * /`, `quot`,
  `rem`, `mod`; the negative of `x` is `-x`) and comparisons, booleans,
  `abs`/`float`/`trunc`, `len`, string concatenation, and list literals plus
  `len`/`get`/`set`/`insert`/`append`/`remove`/`sublist`. A formula is a text;
  a JSON number, `true` or `false` stands for its text.
  `if C then A else B` in a formula gives a bool alone; a number, a string or
  a list that depends on a condition is set in the branches of an `if`
  statement. String slicing/code/char/str/parse and method calls are refused
  by the class-synth validator.
* A raised error leaves the receiver unchanged in every backend: fields are
  copied to locals, statements mutate the locals, and values are committed only
  on successful return, after the return formula has its value.
* A formula raises `int_overflow` (a result past 64 bits), `float_overflow` (a
  float result that is not finite), `zero_division` or `index_error` in every
  target. Its parts are evaluated from left to right, so the first part that
  raises gives the kind; `and` and `or` evaluate the right side only when it
  decides.
* A name is refused when a target cannot have it: a reserved word of Python or
  C and a few names of Python's library (`list`, `type`, `len`); for a
  class also a name of the C library; for a class and a method together a
  builtin of Cocolog (class `String`, method `concat`); and two names that are
  one in a target (class `A` with method `b_c` and class `A_b` with method `c`).

## Generated target APIs

* Python (`solution.py`): `class ClassName` with `__init__(self)` and methods;
  refused calls raise `ProgramError(kind)` with `.kind`.
* C (`solution.c`): `typedef struct ClassName { ... } ClassName;`,
  `ClassName ClassName_new(void);`, and
  `int ClassName_method(ClassName *self, <params>, [ResultType *out,] const char **error)`
  returning 1 on success or 0 with `*error` set to the raised kind; fields are
  committed only on success. The file is GNU C, for clang or gcc. A string
  argument that the object keeps or the method returns is copied, so the caller
  may write to its buffer after the call. Strings that the class makes or keeps
  stand in one 1 MiB arena that is never freed, so each of them takes its room
  until the program ends; a call that finds it full raises `out_of_memory`. A
  call that raises gives back the room that it took, and a `set` to the text
  that the field holds already takes none. A list holds 256 elements; a call
  that makes a longer one raises `list_overflow`, and a longer default or case
  argument is refused when C is a target. The tool
  compiles the file with `clang -std=c17`; without it the headers of the GNU C
  library declare more names, and a class with one of them (`index`) does not
  compile.
* Cocolog (`solution.pl`): `lowercase_new(cs_lowercase(fields...)).` and
  `lowercase_method(ObjIn, <params>, ObjOut[, Result])`; the receiver term is
  `cs_lowercase(...)`, refused calls throw `class_error(kind)` and leave the
  caller's state unchanged because methods return a new state term.

## Cases file

```json
{
  "scenarios": [
    {"name": "overdraft", "class": "BankAccount", "steps": [
      {"method": "deposit", "args": [5], "expect": {"value": 5}},
      {"method": "withdraw", "args": [9], "expect": {"raise": "insufficient_funds"}}
    ]}
  ]
}
```

A scenario makes one object and calls its steps in order; it needs at least one
step. `expect` has one key: `{"value": V}` of the result's type, `{"none": true}`
for a method with result `none`, or `{"raise": "kind"}` for any method. Values
are compared exactly: a float to its last bit, and `-0.0` is not `0.0`.

## Offline deterministic run

From this repository's root, with its parent directory on the library path:

```sh
COCOLOG_LIBRARY="$(dirname "$PWD")" \
cocolog -s coding/workflow/bugyguard_class_synth.pl -- \
  --sheet-file coding/workflow/class_sheets/prototype.json \
  --cases-file coding/workflow/class_sheets/prototype_cases.json \
  --out /tmp/class-synth \
  --languages python,c,cocolog
```

The run passes when every outcome in every language is the expected one and the
languages agree. Without `--cases-file` each language compiles or loads its
class and calls no method; the run passes when all of them do. A language that
is no target is a fault, and so is a sheet or a cases file that does not hold;
the report names each. Without `--out` the run writes to a new directory under
`coding/workflow/runs/`.

The output directory can be the one that holds the sheet and the cases. A
supplied file that stands there stays as it is, whatever the run is, and no copy
of it is made. The other files of a run have fixed names (`report.md`,
`summary.json`, `rows.jsonl`, `knowledge.json`, the directories `python`, `c` and
`cocolog`, and `sheet.json` and `cases.json` for a sheet of the model and for
files of another directory), and a file that has one of them is written over. A
directory with a `report.md`, a `summary.json` or a `rows.jsonl` that no run
wrote is refused.

## Live model sheet

`REASON_LIVE_KEY` holds the endpoint's key.

```sh
export COCOLOG_LIBRARY="$(dirname "$PWD")"
export REASON_LIVE_API=openai
export REASON_LIVE_URL=http://127.0.0.1:8080/v1/chat/completions
export REASON_LIVE_MODEL=deepseek-v41-flash-1214
export REASON_LIVE_EFFORT=none
export REASON_API_CACHE=off
cocolog -s coding/workflow/bugyguard_class_synth.pl -- \
  --prompt "Define a Counter class ..." \
  --cases-file coding/workflow/class_sheets/live_counter_cases.json \
  --out /tmp/class-synth-live
```

The live path asks one class-sheet prompt and validates the reply as data. When
the reply has faults it asks again, at most `--repairs N` times (2), with the
last reply and its faults in the prompt. The options and the cases file are
read first: a run that cannot go on asks nothing. No implementation code is
accepted from the model: a text of the sheet is a string in every target.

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

`test/bugyguard/class_synth.pl` holds the tests, with no model call;
`coding/workflow/class_synth_tests.pl` runs the same file. Recorded results and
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
dynamic C memory management (C lists hold 256 elements and strings stand in a
1 MiB arena), and arbitrary BTree/MVCC state machines. Those remain on the
carried Python class libraries in `class_kernel.pl` until the class IR grows
control flow, nested data and object references.

A formula with more than 100 operators in one chain passes the validation, but
Python refuses the nested parentheses of its text, and the run does not pass;
`python/test.log` has the reason. A `let` for a part of the formula avoids it.

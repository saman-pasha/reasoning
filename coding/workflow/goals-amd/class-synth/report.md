# bugyguard class-synth report

Pass: **true**; action `run`; source `supplied`; classes `[Counter,BankAccount,Point,Stack,Meter,Switch]` (24 methods); target languages [python,c,cocolog].

Test scenarios: 7; cases: 56; languages passed: 3/3; wall seconds: 0.182.


### Target results
| language | pass | expected matched | cross-language | exit | implementation |
|---|---|---|---|---|---|
| python | true | 56/56 | true | 0 | /root/work/reasoning/coding/workflow/goals-amd/class-synth/python/solution.py |
| c | true | 56/56 | true | 0 | /root/work/reasoning/coding/workflow/goals-amd/class-synth/c/solution.c |
| cocolog | true | 56/56 | true | 0 | /root/work/reasoning/coding/workflow/goals-amd/class-synth/cocolog/solution.pl |

### Mismatches
- none

### Faults
- none

### Supported features
- multiple_classes
- fields_int_float_bool_string_list_int
- constructor_defaults
- methods_with_params_and_results
- requires_raises
- let_set_return_raise_if
- formula_arithmetic_comparisons_boolean
- string_concat_len
- list_int_literals_ops
- transactional_errors
- python_c_cocolog_backends

### Limits and remaining scope
- no_loops
- no_recursion_or_method_calls
- no_nested_objects_or_classes_as_fields
- no_inheritance
- no_user_defined_helper_functions
- no_parameter_mutation
- no_constructor_parameters
- list_type_restricted_to_list_int
- c_lists_fixed_capacity_256
- c_string_arena_1MiB
- formula_subset_no_slicing_code_char_str_parse
- return_only_at_method_end
- supplied_sheet_or_single_model_prompt
- BTree and MVCCStore remain on carried Python class libraries until the class IR supports loops, nested objects and class-held state.

### Acquisition and usage
- model usage: 0 calls, 0 prompt tokens, 0 completion tokens
- acquisition: supplied sheet (offline, no model call)

### Generated files
- /root/work/reasoning/coding/workflow/goals-amd/class-synth/c/driver.c
- /root/work/reasoning/coding/workflow/goals-amd/class-synth/c/solution.c
- /root/work/reasoning/coding/workflow/goals-amd/class-synth/c/test.log
- /root/work/reasoning/coding/workflow/goals-amd/class-synth/cases.json
- /root/work/reasoning/coding/workflow/goals-amd/class-synth/cocolog/driver.pl
- /root/work/reasoning/coding/workflow/goals-amd/class-synth/cocolog/solution.pl
- /root/work/reasoning/coding/workflow/goals-amd/class-synth/cocolog/test.log
- /root/work/reasoning/coding/workflow/goals-amd/class-synth/knowledge.json
- /root/work/reasoning/coding/workflow/goals-amd/class-synth/python/driver.py
- /root/work/reasoning/coding/workflow/goals-amd/class-synth/python/solution.py
- /root/work/reasoning/coding/workflow/goals-amd/class-synth/python/test.log
- /root/work/reasoning/coding/workflow/goals-amd/class-synth/report.md
- /root/work/reasoning/coding/workflow/goals-amd/class-synth/rows.jsonl
- /root/work/reasoning/coding/workflow/goals-amd/class-synth/sheet.json
- /root/work/reasoning/coding/workflow/goals-amd/class-synth/summary.json


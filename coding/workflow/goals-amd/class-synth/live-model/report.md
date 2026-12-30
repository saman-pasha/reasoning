# bugyguard class-synth report

Pass: **true**; action `run`; source `model`; classes `[Counter]` (3 methods); target languages [python,c,cocolog].

Test scenarios: 1; cases: 7; languages passed: 3/3; wall seconds: 1.922.


### Target results
| language | pass | expected matched | cross-language | exit | implementation |
|---|---|---|---|---|---|
| python | true | 7/7 | true | 0 | /root/work/reasoning/coding/workflow/goals-amd/class-synth/live-model/python/solution.py |
| c | true | 7/7 | true | 0 | /root/work/reasoning/coding/workflow/goals-amd/class-synth/live-model/c/solution.c |
| cocolog | true | 7/7 | true | 0 | /root/work/reasoning/coding/workflow/goals-amd/class-synth/live-model/cocolog/solution.pl |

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
- model usage: 1 calls, 366 prompt tokens, 145 completion tokens
- acquisition rounds:
- round 1 faults: []

### Generated files
- /root/work/reasoning/coding/workflow/goals-amd/class-synth/live-model/c/driver.c
- /root/work/reasoning/coding/workflow/goals-amd/class-synth/live-model/c/solution.c
- /root/work/reasoning/coding/workflow/goals-amd/class-synth/live-model/c/test.log
- /root/work/reasoning/coding/workflow/goals-amd/class-synth/live-model/cases.json
- /root/work/reasoning/coding/workflow/goals-amd/class-synth/live-model/cocolog/driver.pl
- /root/work/reasoning/coding/workflow/goals-amd/class-synth/live-model/cocolog/solution.pl
- /root/work/reasoning/coding/workflow/goals-amd/class-synth/live-model/cocolog/test.log
- /root/work/reasoning/coding/workflow/goals-amd/class-synth/live-model/knowledge.json
- /root/work/reasoning/coding/workflow/goals-amd/class-synth/live-model/python/driver.py
- /root/work/reasoning/coding/workflow/goals-amd/class-synth/live-model/python/solution.py
- /root/work/reasoning/coding/workflow/goals-amd/class-synth/live-model/python/test.log
- /root/work/reasoning/coding/workflow/goals-amd/class-synth/live-model/report.md
- /root/work/reasoning/coding/workflow/goals-amd/class-synth/live-model/rows.jsonl
- /root/work/reasoning/coding/workflow/goals-amd/class-synth/live-model/sheet.json
- /root/work/reasoning/coding/workflow/goals-amd/class-synth/live-model/summary.json


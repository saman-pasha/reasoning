# Goal A context probes

These are six independent Python probe programs per benchmark task, used as
repository acceptance/review checks in addition to public and hidden tests:

| context | file |
|---|---|
| data changed between two answers | `changed_data.py` |
| captured stdout/stderr output | `captured_output.py` |
| a limit around the call | `limit_around_call.py` |
| nested/deep evaluation | `nested_search.py` |
| lazy import/first-call initialisation | `lazy_import.py` |
| large arguments at the stated bounds | `large_argument.py` |

Each script takes the repository root as `sys.argv[1]`, imports only the task's
public module, prints `PASS <context>` and exits 0 on success; assertion
failure exits 1. The scripts are test fixtures only; orchestration and scoring
stay in Cocolog (`runner.pl`).

`task_bank.json` names the probe list per task. `ga_context_tests/2` rejects a
task with no probes or missing files (no vacuous pass). The E arm receives the
probes as `acceptance` items inside `repo_task`, so its own repair loop sees
failures; both E and M rows also run them after the repository tests and now
require public, hidden and context passes for `pass`.

Evidence:

- `evidence/context-probes/full3x2/summary.json`: all 12 existing final
  repositories from `full3x2` pass all six probes (12/12 rows).
- `evidence/context-probes/mutants.txt`: targeted mutants fail the matching
  context probe (identity cache fails `changed_data`, deep recursion fails
  `nested_search`, debug printing fails `captured_output`).
- References pass all 12 probe runs; unchanged stub repositories fail.

These deterministic probes complement, but do not replace, the blind reviewer:
they catch faults in known boundary contexts without model review, while the
blind reviewer remains independent of the arm and task provenance.

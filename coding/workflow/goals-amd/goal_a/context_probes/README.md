# Goal A context probes

These are six independent Python probe programs per benchmark task, run on each
arm's final repository in addition to the public and hidden tests:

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
task with no probes or missing files (no vacuous pass). The probes run after the
arm has ended, for E and M alike, and `pass` needs public, hidden and context
passes. They are not shown to an arm: E's repair loop sees the repository's
public tests, which M has in its prompt.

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

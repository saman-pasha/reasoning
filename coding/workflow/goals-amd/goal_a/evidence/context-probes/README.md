# Context-probe evidence (2026-12-31)

`full3x2/summary.json` records all six context probes run against all 12 final
repositories from the existing `full3x2` evidence: **12 rows / 12 passed / 0
failures**. Each row's `context_results` records per-probe exit status and log.

`mutants.txt` records targeted injected-fault checks: an identity-cached
`running_max` fails `changed_data`, a deeply recursive `running_max` fails
`nested_search`, and a printing `join_words` fails `captured_output`.

The existing `full3x2` rows were produced before this gate existed and do not
contain the new `context_pass` field; the summary is a post-hoc check of their
final repositories. New Goal A runs include `context_pass`, `context_exit`,
`context_log`, and `context_results` in every row, and a row passes only with
the context gate. The gate runs after the arm, for E and M alike.

# Live Goal A context-gate run (2026-12-31)

One repeat of task `textops_join_words`, arms E and M, with the live local
endpoint (`deepseek-v41-flash-1214`, effort low), review and repro
verification on, after the six context probes and reviewer checklist were
added.

- **E (repo_task, fact-only)** — pass, public/hidden/context all true,
  1 model call, 2964 prompt + 751 completion tokens, 14.72 s wall; blind
  reviewer parsed 0 findings.
- **M (model-only)** — pass, public/hidden/context all true, 1 model call,
  552 prompt + 100 completion tokens, 1.20 s wall; blind reviewer parsed
  0 findings.
- Both rows record `context_pass: true`, six `context_results`, and the
  review objects record `context_checklist: 1`.

The review of E was not blind: its prompt holds the head line in which the
reasoning library's Python writer names itself. In this run the six probes were
also acceptance checks inside E's `repo_task`; the runner now runs them after
the arm alone.

This verifies the context gate and reviewer checklist on a live run; it does
not prove Goal A "better for less" — on this single task M used fewer tokens
and less wall time. Pricing figures in `summary.json` are illustrative proxy
prices, not an invoice.

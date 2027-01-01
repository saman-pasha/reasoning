# Master E-vs-M run with Bonsai fully in VRAM (2026-12-31)

Service profile: `bugyguard-bonsai` on 127.0.0.1:8081 with Bonsai Q2_0
(2.56GB), context 262144, effort low, reasoning budget 1024, q4_0 KV,
`-ngl 999` (all model layers in VRAM), temp 0. Measured ROCm VRAM:
8.22GB idle, 8.61GB active after the full-GPU canary.

Command: `run_evm_level.sh master` (raised timeout profile: max_tokens 16384,
model timeout 7200s, wall 10800s), no review, test_repairs 2, Bonsai local
service via `bugyguard_local.sh --effort low --timeout 7200`.

## Result: 0/4 passed (E 0/2, M 0/2), 655.3s, 11 calls, 51,978 prompt + 112,676 completion tokens, cost 0

| arm | task | pass | calls | tokens (p+c) | time | failure |
|---|---|---|---|---|---|---|
| E | btree_master | false | 5 | 9316+7262 | 66.8s | model definitions rejected: formula prose (`the integer representing ...`) is not valid IR formula language; proof/execution/test false |
| M | btree_master | false | 1 | 161+5091 | 25.6s | generated BTree class failed test: `keys()` result wrong (missing/incorrect keys after inserts) |
| E | mvcc_acid | false | 4 | 42161+51939 | 301.3s | model definitions rejected: formula prose (`transaction_id != empty and not a conflict marker`); proof/execution/test false |
| M | mvcc_acid | false | 1 | 340+48384 | 261.6s | generated 118,463-char class failed `NameError: Transaction is not defined` in `begin()`; also hit reply-length retries at 32000 tokens |

NO FAIR COMPARISON of the arms: this was measured with bank version 1, with two
different task texts for the arms, and two more tries after the hidden test were
allowed to arm E alone. Arm M's two programs were wrong by any test (wrong keys, a
name that is not defined).

No model/timeout failure stopped the run; the full run completed. The
feasibility bottleneck for Bonsai-9B-low on master tasks is **model code /
definition quality**, not backend bandwidth or VRAM: M emits code but it is
incorrect; E's fact-only definitions do not follow Bugyguard's formula
grammar. Master tasks remain carried by the stored class libraries of the class
kernel (`master-all`, 2/2, 0 model calls), which are adapted from the bank's
reference solutions. The other levels were run later under this profile
(`../ALL_LEVELS.md`).

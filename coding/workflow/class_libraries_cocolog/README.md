# Cocolog class backends for BTree and MVCCStore

These are the Cocolog implementations for the two master class contracts.

| entry | core implementation | persistent server | test adapter |
|---|---|---|---|
| `BTree` | `btree.pl` | `btree_server.pl` | `btree_adapter.py` |
| `MVCCStore` | `mvcc.pl` | `mvcc_server.pl` | `mvcc_adapter.py` |

The Python adapter is copied as `solution.py` and speaks a JSON-line protocol
to a persistent Cocolog process (`cocolog -s <entry>_server.pl`). All tree
mutations, invariant validation, history lookup, snapshot isolation, staged
writes, conflict detection, atomic commits and rollback rules run in Cocolog;
the adapter only marshals the Python class API.

The adapter starts the cocolog that `COCOLOG_BIN` names, or the first
`cocolog` on the `PATH`, and raises an error when there is none. The class
backend runner sets `COCOLOG_BIN` to the cocolog that runs it.

## Core predicates

- `btree.pl` stores `bt_obj(Id, T, Root)` in a dynamic predicate. Roots are
  `empty`, `leaf(Keys)` or `node(Keys, Children)`; insert/delete are functional
  transformations matching the top-down split and borrow/merge deletion
  semantics. Public predicates: `bt_new/2`, `bt_insert/2`, `bt_contains/3`,
  `bt_delete/2`, `bt_keys/2`, `bt_height/2`, `bt_to_levels/2`, `bt_validate/2`,
  `bt_free/1`.
- `mvcc.pl` stores `mv_store(Id, Version, History)` and
  `mv_tx(TxId, StoreId, Snapshot, Writes, Closed)` in dynamic predicates.
  History entries are versioned `v(Ver, Present, Value)` lists; writes are
  staged `w(Key, Present, Value)` lists. Public predicates: `mv_new/2`,
  `mv_version/2`, `mv_get/4`, `mv_snapshot/2`, `mv_begin/2`, `mv_tx_get/4`,
  `mv_tx_put/3`, `mv_tx_delete/2`, `mv_tx_commit/2`, `mv_tx_rollback/1`,
  `mv_tx_free/1`, `mv_free/1`.

## Semantics and encoding limits

- `BTree` keys are integer terms; the adapter sends them directly as JSON
  numbers. The contract declares integers in `[-1000000, 1000000]`.
- `MVCCStore` keys and values are uninterpreted Cocolog terms in the core.
  The Python adapter encodes arbitrary pickleable Python values as
  hex-encoded pickle strings, so nested containers survive the JSON line
  protocol; snapshots are decoded into fresh objects. A key is sent as a
  number that the adapter finds in a dictionary, so key equality is Python's,
  as with the C backend: `1` and `True` are one key, and so are two equal
  tuples.
- The persistent server handles one JSON request per input line and flushes
  one JSON response per output line; it exits cleanly on EOF.
- A tree, a store or a transaction that the Python program drops is freed in
  the server with the next request (operations `free` and `tx_free`).

## Tested status

`coding/workflow/goals-amd/class_backend_runner.pl` runs the exact master tests
from `coding/workflow/suites/evm_tasks.json` against this backend through the
persistent-process adapter:

- `btree_master`: 30/30 test blocks PASS
- `mvcc_acid`: 48/48 test blocks PASS

`coding/workflow/goals-amd/class-backends/` has the logs, rows and summary of a
run with version 1 of the bank, in which `mvcc_acid` had 45 blocks.

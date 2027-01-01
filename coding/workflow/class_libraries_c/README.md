# C class backends for BTree and MVCCStore

These are the C implementations for the two master class contracts.

| entry | C source | shared library | Python ctypes adapter |
|---|---|---|---|
| `BTree` | `btree.c` | `libbtree.so` | `btree_adapter.py` |
| `MVCCStore` | `mvcc.c` | `libmvcc.so` | `mvcc_adapter.py` |

The Python adapter is copied as `solution.py` into a work directory after the
C source is compiled there as a shared library. The adapter only marshals the
Python class API to the C ABI; tree and MVCC semantics live in the C files.

Build directly with (gcc takes the same flags):

```sh
clang -O2 -std=c11 -fPIC -shared btree.c -o libbtree.so
clang -O2 -std=c11 -fPIC -shared mvcc.c -o libmvcc.so
```

## Semantics and encoding limits

- `BTree` uses `int64_t` keys. The master contract declares integers in
  `[-1000000, 1000000]` and minimum degree `t` between 2 and 1000; the adapter
  rejects non-integers, booleans, keys outside the C `int64_t` range, and
  `t < 2`. `keys()`/`to_levels()` are returned as JSON text built by C and
  parsed by the adapter.
- `MVCCStore` treats keys and values as opaque byte strings at the C ABI, and
  two keys are one key when their bytes are equal. The adapter encodes values
  with pickle protocol 4 (so arbitrary pickleable Python values, including
  nested containers, strings, `None` and booleans, work) and gives each key a
  number. `snapshot()` returns a binary length-prefixed buffer whose values the
  adapter unpickles into fresh objects, giving snapshot independence from
  internal state.
- The Python library keeps the object that the caller gave and hands it out, as
  the bank's reference does, so a value can be any object, and a change to it is
  seen in the store. The C and the Cocolog store keep a copy.
- Key equality is Python's: the adapter finds the number of a key in a
  dictionary. `1` and `True` are one key, as are two equal tuples, and two
  objects that Python calls different are two keys. A key must be hashable.
- `mv_tx_commit` checks every staged write for a newer committed version,
  applies all writes atomically in one version increment on success, and on
  conflict closes the transaction without changing state or version.
- A call on a tree, a store or a transaction that gets no memory changes no key
  and no value and says so, and the adapters raise `MemoryError`. `bt_insert`
  is then -1, and the tree holds the keys that it held. `mv_tx_put`,
  `mv_tx_delete` and `mv_tx_commit` are then -1; the transaction stays open,
  and a commit can be made again.

## Tested status

`coding/workflow/goals-amd/class_backend_runner.pl` compiles and runs the exact
master tests from `coding/workflow/suites/evm_tasks.json` through the ctypes
adapter:

- `btree_master`: 30/30 test blocks PASS
- `mvcc_acid`: 48/48 test blocks PASS

`coding/workflow/goals-amd/class-backends/` has the logs, rows and summary of a
run with version 1 of the bank, in which `mvcc_acid` had 45 blocks.

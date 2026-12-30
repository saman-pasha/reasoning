# C class backends for BTree and MVCCStore

These are the C implementations for the two master class contracts.

| entry | C source | shared library | Python ctypes adapter |
|---|---|---|---|
| `BTree` | `btree.c` | `libbtree.so` | `btree_adapter.py` |
| `MVCCStore` | `mvcc.c` | `libmvcc.so` | `mvcc_adapter.py` |

The Python adapter is copied as `solution.py` into a work directory after the
C source is compiled there as a shared library. The adapter only marshals the
Python class API to the C ABI; tree and MVCC semantics live in the C files.

Build directly with:

```sh
gcc -O2 -std=c11 -fPIC -shared btree.c -o libbtree.so
gcc -O2 -std=c11 -fPIC -shared mvcc.c -o libmvcc.so
```

## Semantics and encoding limits

- `BTree` uses `int64_t` keys. The master contract declares integers in
  `[-1000000, 1000000]` and minimum degree `t` between 2 and 1000; the adapter
  rejects non-integers, booleans, keys outside the C `int64_t` range, and
  `t < 2`. `keys()`/`to_levels()` are returned as JSON text built by C and
  parsed by the adapter.
- `MVCCStore` treats keys and values as opaque byte strings at the C ABI.
  The adapter encodes Python keys and values with pickle protocol 4 (so
  arbitrary pickleable Python objects, including nested containers, strings,
  `None` and booleans, work). `snapshot()` returns a binary length-prefixed
  buffer that the adapter unpickles into fresh objects, giving snapshot
  independence from internal state.
- Key equality is by encoded key bytes. Equal keys of different Python types
  (for example `1` and `True`) are distinct at the C ABI; the master tests use
  string keys and are unaffected.
- `mv_tx_commit` checks every staged write for a newer committed version,
  applies all writes atomically in one version increment on success, and on
  conflict closes the transaction without changing state or version.

## Tested status

`coding/workflow/goals-amd/class_backend_runner.pl` compiles and runs the exact
master tests from `coding/workflow/suites/evm_tasks.json` through the ctypes
adapter:

- `btree_master`: 30/30 test blocks PASS
- `mvcc_acid`: 45/45 test blocks PASS

See `coding/workflow/goals-amd/class-backends/` for logs, rows and summary.

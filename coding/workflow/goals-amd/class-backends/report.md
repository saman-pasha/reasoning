# bugyguard class backends on master class tests

Passed 6/6 task-backend rows; passed 225/225 test blocks; model calls 0.

Backends:
- python: 2/2 rows passed; 75/75 test blocks passed
- c: 2/2 rows passed; 75/75 test blocks passed
- cocolog: 2/2 rows passed; 75/75 test blocks passed

| backend | task | entry | tests passed | result | exit |
|---|---|---|---|---|---|
| python | btree_master | BTree | 30/30 | PASS | 0 |
| c | btree_master | BTree | 30/30 | PASS | 0 |
| cocolog | btree_master | BTree | 30/30 | PASS | 0 |
| python | mvcc_acid | MVCCStore | 45/45 | PASS | 0 |
| c | mvcc_acid | MVCCStore | 45/45 | PASS | 0 |
| cocolog | mvcc_acid | MVCCStore | 45/45 | PASS | 0 |

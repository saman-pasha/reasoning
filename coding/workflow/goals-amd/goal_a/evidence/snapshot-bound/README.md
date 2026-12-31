# Bounded Goal A repository snapshots

`runner.pl`'s `ga_repo_snapshot_atom/2` now feeds model prompts through a bounded
snapshot instead of the entire repository:

- at most 200 files;
- at most 65,536 bytes read per file;
- at most 262,144 bytes total file text per snapshot;
- every per-file truncation is marked `[FILE TRUNCATED: shown of size bytes]`;
- omitted files are reported as `[REPOSITORY SNAPSHOT BOUNDED: shown of total files]`.

`ga_list_repo_files/2` still discovers the file list with `find`; file contents
are read only up to the caps above. The snapshot is used by both the M-arm
prompt and the blind-review prompt.

Test (Cocolog, temporary repositories with 2 small files, one 100,000-byte file,
205 small files, and six 60,000-byte files):

```
small len=189 note=yes alpha=yes
big len=65714 truncated=yes
many len=12108 bounded=yes
total len=262347 truncated=yes limit_ok=yes
```

To reproduce without executing `runner.pl`'s CLI `main/0`, copy the runner with
its entry predicate renamed, then load the stored script:

```sh
sed 's/^main :-/ga_module_entry :-/' \
  coding/workflow/goals-amd/goal_a/runner.pl > /tmp/opencode/runner_testcopy.pl
COCOLOG_LIBRARY=/root/work/reasoning:/root/work:/root/work/cocolog/library \
  /root/work/cocolog/cocolog --embed /tmp/opencode/snapstore \
  -s coding/workflow/goals-amd/goal_a/evidence/snapshot-bound/snapshot_test.pl --
```

The saved script expects the temporary repositories `/tmp/opencode/snaprepo*`
(created by the test setup) and prints the five lines above.

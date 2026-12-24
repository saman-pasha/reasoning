# The repair of cicilang, stopped by a pause (2.105.0)

What the loop was given for cicilang's next step, and how far it came.

| file | what |
|---|---|
| `given.tar.gz` | 1 404 programs of C++ and C, one a file (89 KB packed) |
| `run-stopped.log` | the run's own words, up to where it was stopped after two hours |

The programs, by their directory in the archive:

| directory | programs | from |
|---|---|---|
| `faults_f`, `faults_f2`, `faults_f3` | 48 | the faults of cicilang 1.6.194 that the steps before were made of |
| `found` | 18 | the loop's own search (`seek.pl`), another seed |
| `picked` | 6 | the loop's own choice from cicilang's list (`pick.pl`) |
| `review1`, `review2`, `review3` | 1 322 | the reviewers of the loop's pass (language models that the session ran): programs that they found against a rule, and those that they had tried |
| `locals` | 10 | a local whose own first value is `path::name` of its own name; 1.6.194 builds each wrong with no word |

To start it again, over a clean checkout of cicilang's present `main`:

```sh
tar xzf coding/bench/mend-cicilang/given.tar.gz -C /some/dir
cd /path/to/cicilang
export LLVM=/usr/lib/llvm-23 COCOLOG_BIN=/path/to/cocolog/cocolog
sh /path/to/reasoning/coding/endpoint/tools/mend.sh --work /some/dir/work --jobs 4 $(find /some/dir/given -type f | sort)
sh /path/to/reasoning/coding/endpoint/tools/step.sh --work /some/dir/work --jobs 4
```

The first command takes about three hours on four cores, the second about half an hour.
The loop takes its own pass of 1.6.195 out of a copy first and says which programs that
pass had made wrong. The run that was stopped had cicilang 1.6.195 before it; `main` was
at 1.6.204 by other work then. Since 1.6.211 that pass is off on `main`, by the owner's
word (`ccl_alike_on/0` in cicilang's `library/ccl_alike.pl`): a step that turns one on
goes into `main` only when the owner says so.

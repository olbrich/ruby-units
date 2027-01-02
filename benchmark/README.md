# Benchmarks

These scripts establish repeatable performance and memory baselines for common
unit operations. They use Ruby's standard library and the local source tree;
no optional gems are required.

## Performance

Run all workloads with:

```sh
bundle exec ruby benchmark/performance.rb
```

The result is the median throughput and time per operation across five runs.
Increase repetitions or iterations for slower, less noisy comparisons:

```sh
bundle exec ruby benchmark/performance.rb --iterations 1000 --repetitions 11
```

The paired `cache/parse-hit` and `cache/parse-miss` workloads show the benefit
of the parsed-unit cache. The miss workload includes clearing the cache before
each parse.
Formatting is split into `format/cached` and `format/uncached` so the
memoized-output fast path does not hide formatting regressions.

## Memory

The memory benchmark disables GC while retaining all operation results. This
makes object allocations, retained heap slots, and resident memory growth
visible:

```sh
bundle exec ruby benchmark/memory.rb
```

Use the same iteration count when comparing memory reports. RSS is sampled in
KiB with `ps`, so its portability is limited to Unix-like systems; allocation
and heap counters still come from Ruby.
Counters not implemented by a Ruby runtime are recorded as `null` and shown as
`n/a` rather than preventing the benchmark from running.

## Saving and comparing baselines

Both scripts accept `--json` and `--output`:

```sh
bundle exec ruby benchmark/performance.rb --json --output performance-before.json
bundle exec ruby benchmark/memory.rb --json --output memory-before.json
```

The Rake tasks can record reports too. Pass the output path as a task argument
or set `OUTPUT`:

```sh
bundle exec rake 'benchmark:performance[performance-before.json]'
OUTPUT=memory-before.json bundle exec rake benchmark:memory
```

Compare two reports produced with the same workload configuration:

```sh
bundle exec ruby benchmark/compare.rb performance-before.json performance-after.json
bundle exec ruby benchmark/compare.rb memory-before.json memory-after.json
```

Reports can also be compared through Rake with task arguments or `BEFORE` and
`AFTER`:

```sh
bundle exec rake 'benchmark:compare[performance-before.json,performance-after.json]'
BEFORE=memory-before.json AFTER=memory-after.json bundle exec rake benchmark:compare
```

The comparison command also accepts two directories and pairs JSON reports by
filename:

```sh
bundle exec rake 'benchmark:compare[benchmark-baseline,benchmark-current]'
```

## Supported Ruby matrix

To record performance and memory baselines for every Ruby version supported by
CI, install [mise](https://mise.jdx.dev/) and run:

```sh
INSTALL=1 bundle exec rake benchmark:matrix
```

Without `INSTALL=1`, the task requires the versions to already be installed.
Reports are written to `benchmark-results/`. The matrix uses the CI versions:
MRI 3.3, 3.4, 4.0, 4.1, and JRuby 10.0. Customize the output directory with a
task argument or `OUTPUT`, and select a subset with `RUBIES`:

```sh
bundle exec rake 'benchmark:matrix[benchmark-current]'
OUTPUT=benchmark-current RUBIES=3.3,4.0 bundle exec rake benchmark:matrix
```

Matrix output directories can be compared directly with `benchmark:compare`.
The benchmark workflow runs on pushes and pull requests to `master`. Successful
Master runs publish performance and memory reports in a `benchmark-baselines`
artifact. Pull request runs download the latest successful master baseline,
compare each benchmark and Ruby version independently, attach the comparison
reports as `benchmark-comparisons`, and add them to the job summary.

For meaningful results, compare runs on the same machine and Ruby version with
the system otherwise idle. Report generation contains Ruby, engine, platform,
and ruby-units version metadata to make environmental differences explicit.
Each report also records a UTC `generated_at` timestamp.
The source `git_branch` is included when it can be determined, allowing reports
from different branches to be identified during comparison.

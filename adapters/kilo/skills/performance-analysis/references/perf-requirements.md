# Perf Requirements — canonical contract

This is the contract the upstream perf skills defer to, written for
Simon's stack. Where this file and a phase instruction disagree, this
file wins. Method: `perf` plugin v3.7.2 by Avi Fenesh (MIT); adapted
2026-12-29.

## 1. Scope and projects

- **Python backtest engine** — `~/workspace/backtests/killzone-orb-sweep`
  (interpreter `~/workspace/.pqenv/bin/python`). Long batch jobs over
  point-in-time candle data; typical scenarios are a named research job,
  the walk-forward loop, or the forward-arm runner.
- **DaChart** — TypeScript / Node (server and web client). Typical
  scenarios are API latency, the Pine engine's bar loop, and page-level
  interaction cost.
- Any other Node or Python project Simon names. Other languages follow
  the same discipline with their native profiler (Go `pprof`, Java JFR,
  Rust `perf` / flamegraph) when he explicitly brings such a project in.

## 2. Profilers — built-ins only

No profiler gets installed for an investigation without Simon's word
(dependency changes go through the house library-adoption rules).

| Stack | CPU | Memory | Notes |
|---|---|---|---|
| Python | `python -m cProfile -o <file>` (stdlib, deterministic) | `tracemalloc` snapshots | Sort by cumulative time; report the top hotspots as file:line. `py-spy` only if already present in the environment. |
| Node / TS | `node --cpu-prof --cpu-prof-dir <dir>` | `node --heap-prof` or heap snapshots | The `.cpuprofile` opens in Chrome DevTools for the flame graph; hotspots still get reported as file:line in text. |

Rules: verify the scenario actually exercises the suspected path before
profiling; capture function-level evidence, not just totals; keep the
raw profile artifact path in the investigation log.

## 3. Benchmark discipline

- Sequential only. Never two benchmarks at once, never a benchmark while
  an edit is in flight.
- Measured run ≥ 60 seconds; warmup ≥ 10 seconds before measuring.
  Exception: the breaking-point binary search may use 30-second runs.
- Start-to-end benchmarks: repeat and aggregate with the median; record
  every run, including discarded ones, with the reason.
- An anomaly is re-run, never silently averaged in or dropped.
- Benchmark commands emit their metrics as one JSON block between
  markers, so results are machine-checkable:

  ```
  PERF_METRICS_START
  {"scenarios":{"low":{"latency_ms":120},"high":{"latency_ms":450}}}
  PERF_METRICS_END
  ```

## 4. Baselines

- Exactly one baseline per version:
  `<project>/.perf/baselines/<version>.json`. Updating a version
  overwrites its file; a second file for the same version is a defect.
- A baseline records: version label, scenario, benchmark command,
  metrics, and environment metadata (host, CPU count, RAM, OS, runtime
  versions, machine load at run start, git commit).
- Comparisons are delta-versus-baseline on the same machine. A baseline
  from another machine is context, not a verdict.

## 5. Investigation state and log

- State: `<project>/.perf/investigation.json`; per-investigation log:
  `<project>/.perf/investigations/<id>.md`.
- Log entries carry: the user's request quoted verbatim, phase summary,
  decisions with rationale, evidence pointers (commands, file:line,
  artifact paths, metric blocks). Never paraphrase a user quote in the
  log.
- A resumed investigation reads the state and log first and continues
  the phase it stopped in.

## 6. Hypotheses and experiments

- Hypotheses come after git history and code-path mapping, at most 5,
  each with evidence and confidence. The theory phase suggests no
  optimisations.
- One experiment = one hypothesis = one change. Confirm a clean baseline
  before the change, run 2+ validation passes, revert before the next
  experiment.
- Verdicts: accept, reject, inconclusive — each with the metric delta
  and the evidence. An inconclusive experiment names what would decide
  it.

## 7. Environment caveat — this VM

The usual work machine is a shared VM (1.5 vCPU, 6 GB RAM). Absolute
numbers are noisy and machine-local:

- Record load average and free RAM in the baseline's environment block.
- Prefer relative deltas against the on-machine baseline; state the
  noise band when runs disagree.
- Do not run a benchmark concurrently with research jobs or forward
  arms; they share the same small machine and would corrupt both the
  measurement and the jobs. Check what is running first.

## 8. Fidelity rule for backtest measurements

Profiling a backtest job on a reduced window, a subset of pairs, or a
sampled dataset measures that slice only. Label every such result with
the slice it covers (window, universe, sample rule) in the log and in
any report. A reduced-scope profile is never presented as the full
job's profile — the same no-silent-proxy rule as the research programme.

## 9. Reporting

The synthesis (perf-analyzer output) has exactly this shape:

```
summary: <2-3 sentences>
recommendations:
  - <actionable, evidence-cited>
abandoned:
  - <hypothesis or experiment that failed, with its verdict>
next_steps:
  - <continue or stop, and why>
```

Only evidence that exists in logs or code may be cited. Insufficient
data is reported as insufficient, with the re-run that would settle it.

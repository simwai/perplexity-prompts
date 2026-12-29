---
name: performance-analysis
description: Rigorous performance investigation for Simon's Python backtest engine and TypeScript/Node projects: map code paths first, form at most five git-history-backed hypotheses, establish one baseline JSON per version, profile with the native built-in profilers (Python cProfile, Node --cpu-prof), test one change per experiment under strict benchmark discipline (sequential only, 60s minimum runs, 10s warmup), and synthesise evidence-backed recommendations. Use when something is slow, a bottleneck or regression needs proving, or a baseline is wanted.
argument-hint: [scenario or project path]
disable-model-invocation: true
---

# Performance Analysis — rigorous, evidence-backed perf investigations

Adapted 2026-12-29 from the `perf` plugin v3.7.2 by Avi Fenesh
(`avifenesh/awesome-slash`, MIT), as mirrored in
`composio-community/awesome-claude-plugins`. The eight upstream skills
(perf-profiler, perf-benchmarker, perf-baseline-manager,
perf-theory-gatherer, perf-theory-tester, perf-analyzer, perf-code-paths,
perf-investigation-logger) are thin shells that all defer to a
`docs/perf-requirements.md` contract the target project is expected to
carry. This install bundles them into one skill and ships the contract
itself, written for Simon's stack, as
[references/perf-requirements.md](references/perf-requirements.md) — that
file is the canonical rulebook for every phase below.

Pre-install vetting (see `scanning-agent-skills`): the upstream plugin as
a whole scored BLOCK 852, because its JavaScript runtime (`lib/`) uses
dynamic evaluation and process spawning throughout and even performs an
unpinned package install. None of that code is installed here — only the
markdown method was adopted, and every measurement in this skill runs
with the language's own built-in profilers. The plugin's hooks, agents
and JS runners were dropped; the phases they automated are run directly.

House rules that bind this skill: the evidence chain (a perf claim
without the run that produced it is not a claim), sequential benchmarks
only, and Simon's fidelity rule — a profile taken on a reduced slice of a
backtest job is a labelled measurement of that slice, never silently the
whole job's profile.

Use when Simon asks why something is slow, wants a bottleneck found, a
benchmark or baseline established, a regression validated, or an
optimisation proven rather than asserted — in the Python backtest engine
(`~/workspace/backtests/killzone-orb-sweep`), in DaChart (TypeScript /
Node), or in any other Node or Python project of his.

## The workflow

Run the phases in order. State lives in `<project>/.perf/`
(`investigation.json`, `investigations/<id>.md`,
`baselines/<version>.json`) per the requirements contract.

1. **Setup.** Name the scenario in one sentence, the metric that decides
   it, and the success criterion. Open the investigation log with the
   user's request quoted verbatim.
2. **Code paths** (perf-code-paths). Map the entrypoints and the 10–15
   most relevant files/symbols for the scenario before touching a
   profiler. Output: keywords, paths with symbols and the evidence tying
   each to the scenario.
3. **Hypotheses** (perf-theory-gatherer). Check git history for the
   involved paths first — no hypotheses before history. Produce at most
   5, each with evidence and a confidence (low/medium/high). This phase
   produces hypotheses only, never optimisation suggestions.
4. **Baseline** (perf-baseline-manager + perf-benchmarker). Benchmark the
   unchanged code under the contract's discipline (sequential, ≥60s
   measured runs, ≥10s warmup, PERF_METRICS block) and persist exactly
   one baseline JSON per version, with environment metadata.
5. **Profiling** (perf-profiler). Profile the scenario with the native
   profiler named in the contract (Python `cProfile`, Node `--cpu-prof`;
   memory via `tracemalloc` / `--heap-prof`). Capture hotspots as
   file:line with a flame graph or equivalent artifact where the tooling
   allows. No profiling without the clear scenario from phase 1.
6. **Experiments** (perf-theory-tester). One change per experiment, tied
   to one hypothesis; confirm the baseline is clean first, run 2+
   validation passes, revert to baseline before the next experiment.
   Record delta and verdict (accept / reject / inconclusive) with the
   commands and files as evidence.
7. **Breaking point (optional).** When the question is a limit rather
   than a hotspot, binary-search the parameter (30s runs permitted in
   this phase only) and record where the scenario breaks.
8. **Decision and consolidation** (perf-analyzer). Synthesise baseline,
   experiments, profiling evidence and tested hypotheses into
   recommendations. Cite only evidence that exists in the logs or the
   code; if the data is insufficient, say so and name the re-run needed.
   List abandoned hypotheses explicitly. Consolidate everything into the
   single baseline JSON for the version.

## Logging

Every phase appends to the investigation log (perf-investigation-logger):
verbatim user quotes, a phase summary, decisions with rationale, and
evidence pointers (commands, files, metrics). The log is the audit trail
that lets a later session resume the investigation instead of restarting
it.

## Hard constraints (from the contract)

- Benchmarks never run in parallel, and never while code is changing.
- Minimum measured run 60s (30s only inside the breaking-point search);
  warmup at least 10s; anomalies are re-run, not averaged away.
- One baseline file per version; overwriting the same version is the
  only update path.
- A hypothesis is tested with exactly one change; a rejected hypothesis
  stays rejected until new evidence arrives.
- This machine is shared and small (see the contract's environment
  section): judge by relative delta against the on-machine baseline,
  never by absolute numbers carried to another machine.

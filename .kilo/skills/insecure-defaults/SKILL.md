---
name: insecure-defaults
description: Audit a codebase for insecure default configuration (Trail of Bits method, CC-BY-SA-4.0): fallback secrets, default credentials, fail-open security switches, weak crypto, permissive access and debug leakage. Sweeps collect candidates per category from a seed corpus without judging them; a refuting verifier then traces each candidate to the security decision it reaches before anything is reported. Use when auditing a repo, subtree or file for dangerous defaults.
argument-hint: [file or directory]
disable-model-invocation: true
---

# Insecure Defaults — audit for fail-open defaults and baked-in secrets

Distilled 2026-12-29 from Trail of Bits' `insecure-defaults` plugin
v2.0.3 (`trailofbits/skills`). **License: CC-BY-SA-4.0** (full text in
this folder's LICENSE). Share-alike implication: this skill and the
corpus files in `references/` are adaptations of CC-BY-SA-4.0 material,
so anything derived from them that gets shared must be shared under
CC-BY-SA-4.0 with attribution to Trail of Bits.

Pre-install vetting (see `scanning-agent-skills`): the upstream plugin
scored BLOCK 78, with every HIGH confined to its `tests/` harness and an
FM0 because the plugin ships a JavaScript `Workflow` pipeline instead of
a SKILL.md. Neither the workflow script nor the tests are installed
here. The audit below runs the same method directly: the agent sweeps
with search, and the refuting verification is a read pass (subagents
where the volume justifies them). The six category corpora — each a
`references/<id>.md` (Report when / Skip when, worked vulnerable and
secure pairs) plus a `references/<id>.json` (seed patterns) — are
included nearly verbatim.

Use when Simon asks to audit a repo, a subtree, or a single file for
insecure default configuration: fallback secrets, default credentials,
fail-open switches, weak crypto, permissive access, debug leakage. The
audit is read-only; it reports, it never fixes.

## Scope

The argument is a file or a directory; default is the whole repo.
Whatever Simon points at is the target, however test-like it looks: a
run scoped to `tests/` audits the tests. Exclusions (fixtures, docs,
vendored code) apply only outside the scope he named.

**Corpus check first.** List `references/` in this skill folder. It must
hold the six `*.md` corpora. If it cannot be read, stop and say so — do
not search elsewhere, do not guess, do not run the audit anyway. If a
sweep cannot read its corpus, the run aborts rather than continuing
without it.

## What it finds

| Category | Example | Corpus |
|---|---|---|
| Fallback secrets | `SECRET = env.get('KEY') or 'dev'` | references/fallback-secrets.md |
| Default credentials | seeded `admin` / `admin123` | references/default-credentials.md |
| Fail-open switches | `getenv('REQUIRE_AUTH', 'false')` | references/fail-open-security.md |
| Weak crypto | `hashlib.md5(password)` | references/weak-crypto.md |
| Permissive access | `ACL='public-read'`, `0o666`, CORS `*` | references/permissive-access.md |
| Debug leakage | `traceback.format_exc()` in a response | references/debug-features.md |

Candidates come in two shapes, judged differently:

- **Configurable**: a lookup with a fallback. Only a bug if the app runs
  with it. `env.get('K', 'x')` does run with the fallback; `env['K']`
  crashes instead, so it is fine.
- **Unconditional**: no configuration anywhere, insecure as written.
  About half of all findings. A missing env var is *not* grounds to
  refute one.

## How it runs

1. **Recon.** Classify the scope, profile the stack and the deploy
   manifests (they decide step 5 of verification later).
2. **Discover.** One sweep per category. A sweep loads only its own
   category's corpus (`.md` + `.json`), greps the seed patterns, and
   files candidates without classifying them — sweeps collect, they do
   not judge. Each sweep reports whether it could actually read its
   corpus.
3. **Dedup.** Keyed on `category:file:line`, so the rule id prefixes the
   path. Two patterns in one category hitting the same line collapse;
   the *same* line flagged by two different categories stays as two
   candidates — one line can be a real weak-crypto finding and a false
   permissive-access match at once, and a merged verdict would have to
   cover both readings.
4. **Verify.** A refuting pass over every candidate, batched by
   category, at most 16 findings per verifier when subagents are used,
   so no single verifier returns a partial list. Coverage is uncapped;
   only per-verifier size is. Each verifier reads exactly one corpus,
   starts at `refuted: true`, and stops at the first step that kills the
   candidate:
   1. Is the file reachable in production?
   2. Is the insecure value the one that runs? Configurable → does it
      fail-secure instead? Unconditional → this step cannot refute it.
   3. Is the value actually insecure?
   4. Does it reach a security decision? Cite the sink.
   5. Does deployment always supply the var? Configurable only, and no
      answer refutes: every manifest setting it lowers severity, none is
      the CRITICAL case, and a partial or undetermined answer counts as
      reachable.
   Incomplete trace = refuted.
5. **Report.** Severity, remediation, and coverage, in one of these
   states:
   - `findings` / `no-findings-confirmed`: print the report.
   - `no-candidates`: the sweeps ran and matched nothing — a real
     result, and explicitly *not* proof of absence. Say so.
   - anything else: the audit did not complete, so it is not a clean
     result. Say the run failed and why.

## House notes

- Read-only: no edits, no fixes, no config changes under this skill.
- Every reported finding cites file:line, its category corpus, and the
  security decision it reaches. A finding without the sink is a
  candidate, not a finding.
- Pair with `differential-review` when the question is a change rather
  than a tree, and with `auditing-dependency-risk` when the risk sits in
  the dependency list rather than the defaults.

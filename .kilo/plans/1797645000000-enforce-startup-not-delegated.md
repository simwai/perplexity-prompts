# Plan: Enforce STARTUP is never delegated to any subagent

## Goal

Make the invariant "STARTUP is never delegatable to a subagent" explicit and mechanically enforced, rather than implied by omission. No subagent entry phase may be STARTUP; the host session always completes STARTUP (startup_verified: true) before any subagent is spawned; a subagent carrier inherits the flag but never owns or re-runs STARTUP.

## Context

- `prompt-system/00-system.md` `## Subagent bootstrap` entry-phase mapping table lists PLAN/PATCH/TEST_STRATEGY/REVIEW/INTAKE/DESIGN_PLAN/DISCUSS/DIRECT but has no STARTUP row — the constraint exists only by omission.
- `prompt-system/personas.json` — 8 personas, none with `entryPhase: "STARTUP"`, but no assertion forbids it.
- `prompt-system/system-manifest.json` phases list includes `STARTUP` (line 47) as a valid phase, but there is no `startupDelegationEnforced` flag.
- `prompt-system/scripts/test-registry-drift.ps1` validates persona registry <-> catalogue <-> bootstrap table agreement, but does not assert "no entryPhase/entry is STARTUP."
- `prompt-system/11-triggers.md` T-21 (Subagent bootstrap) describes entry phases but does not prohibit STARTUP.
- `.kilo/agent/baba-supervisor.md`, `.kilo/agent/plan.md`, `.kilo/agent/build.md` dispatch subagents but contain no "never delegate STARTUP" guidance.

## Decisions (resolved)

1. **Single source of truth**: `00-system.md` `## Subagent bootstrap` carries the explicit prohibition; `system-manifest.json` carries the enforcement flag; `test-registry-drift.ps1` asserts it at commit time.
2. **Manifest flag**: add `personas.startupDelegationEnforced: true`; the test assertion is gated on it (off by default until the corpus implements it, then flipped to true).
3. **No new personas, no phase changes, no new subagents** — purely a guard on the existing entry-phase surface.
4. **Enforcement layer**: documentation (00 + 11-triggers) + machine-readable registry (manifest) + commit-time suite (test-registry-drift) + routing guidance (supervisor/plan/build agents).

## Affected files

1. `prompt-system/00-system.md` — `## Subagent bootstrap`: add explicit "STARTUP is never delegatable" guard line after the entry-phase mapping table.
2. `prompt-system/11-triggers.md` — T-21: add "STARTUP is not an entry phase for any subagent; delegating STARTUP is a protocol breach."
3. `prompt-system/system-manifest.json` — `personas.startupDelegationEnforced: true`.
4. `prompt-system/scripts/test-registry-drift.ps1` — add assertion: no persona `entryPhase` may equal "STARTUP"; bootstrap table must contain no STARTUP entry row; gated by `personas.startupDelegationEnforced`.
5. `.kilo/agent/baba-supervisor.md` — add behavior line: never delegate STARTUP to a subagent.
6. `.kilo/agent/plan.md` — add routing guard note: STARTUP is never delegated.
7. `.kilo/agent/build.md` — add routing guard note: STARTUP is never delegated.

## Tasks (ordered)

1. Read `prompt-system/00-system.md` lines 445-485 (Subagent bootstrap) in full — done.
2. Edit `00-system.md`: append an explicit guard paragraph after the entry-phase mapping table stating STARTUP is never delegatable, no subagent entry phase is STARTUP, the host session always completes STARTUP first, and a subagent carrier inherits `startup_verified` but never owns/re-runs STARTUP.
3. Edit `11-triggers.md` T-21: add a Dedup/record or Effect sentence: "STARTUP is not an entry phase for any subagent; delegating STARTUP to a subagent is a protocol breach."
4. Edit `system-manifest.json`: add `"startupDelegationEnforced": true` under `personas`.
5. Edit `test-registry-drift.ps1`: add a check that fails when any registry persona `entryPhase` == "STARTUP" or the bootstrap table contains a STARTUP entry row; gate on `manifest.personas.startupDelegationEnforced` (default off until flag true, then on).
6. Edit `.kilo/agent/baba-supervisor.md` `## Behavior`: add "Never delegate STARTUP to a subagent; STARTUP is the host session's mandatory first phase."
7. Edit `.kilo/agent/plan.md` and `.kilo/agent/build.md`: add a routing guard line that STARTUP is never delegated to any subagent.
8. Validate: run `pwsh prompt-system/scripts/test-registry-drift.ps1` (exit 0); `rg -i "delegate.*STARTUP|STARTUP.*delegate|entryPhase.*STARTUP|STARTUP.*entryPhase"` returns zero matches; `rg 'entryPhase' prompt-system/personas.json` yields none equal to STARTUP; `00-system.md` bootstrap table has no `| STARTUP |` row.

## Validation steps

- `pwsh prompt-system/scripts/test-registry-drift.ps1` -> exit 0, suite "persona registry drift" passes.
- `rg -i "delegate.*STARTUP|STARTUP.*delegate|entryPhase.*STARTUP|STARTUP.*entryPhase" .` -> zero matches (no delegation path targets STARTUP).
- `rg '"entryPhase"\s*:\s*"STARTUP"' prompt-system/personas.json` -> zero matches.
- `rg '^\|\s*\`STARTUP\`\s*\|' prompt-system/00-system.md` -> zero matches (no STARTUP bootstrap row).
- Confirm `system-manifest.json` `personas.startupDelegationEnforced` is `true`.

## Risks

- Test suite gated on a new manifest flag: must flip the flag to `true` in the same commit that adds the assertion, otherwise the suite asserts nothing. Mitigated by task 4 + task 5 being one commit-sized unit.
- Future contributor adds a STARTUP entry phase: caught by `test-registry-drift.ps1` at commit time plus the explicit 00-system.md guard.

## Open questions

None — all design decisions resolved; plan is implementation-ready.

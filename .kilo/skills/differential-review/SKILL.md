---
name: differential-review
description: Security-focused differential review of code changes (Trail of Bits method, CC-BY-SA-4.0): adapts depth to codebase size, uses git blame and history to catch regressions and removed security code, calculates blast radius by counting callers, checks test coverage of modified code, models an attacker for HIGH-risk changes, and always writes a markdown report file. Use when reviewing a PR, commit or diff for security issues, or asking what else a change could break.
argument-hint: [PR, commit range, or diff]
disable-model-invocation: true
---

# Differential Review — security-focused review of code changes

Distilled 2026-12-29 from Trail of Bits' `differential-review` skill
(`trailofbits/skills`, plugin v1.x). **License: CC-BY-SA-4.0** (full text
in this folder's LICENSE). Share-alike implication: this skill and the
reference files in `references/` are adaptations of CC-BY-SA-4.0
material, so anything derived from them that gets shared must be shared
under CC-BY-SA-4.0 with attribution to Trail of Bits. Keep the
attribution if this folder is ever copied onward.

Pre-install vetting (see `scanning-agent-skills`): the upstream plugin
folder scored a clean INSTALL, score 0, manipulation 0. What was dropped
in the distillation: the Claude Code plugin scaffolding (namespaced
agent registration, marketplace commands) and integrations with skills
Simon does not run. The adversarial phase is run as an ordinary subagent
pass here. The four upstream reference documents are included in
`references/` nearly verbatim.

Use when reviewing a PR, commit, or diff for security vulnerabilities,
checking whether a change re-introduces a previously fixed bug, asking
what else a change could break, or finding which modified code has no
test covering it. This is the security lens; the prompt-system stack rules remain the general review standard, and this
skill adds the git-history, blast-radius and attacker-model depth they
do not carry.

# Differential Security Review

Security-focused code review for PRs, commits, and diffs.

## Core Principles

1. **Risk-First**: Focus on auth, crypto, value transfer, external calls
2. **Evidence-Based**: Every finding backed by git history, line numbers, attack scenarios
3. **Adaptive**: Scale to codebase size (SMALL/MEDIUM/LARGE)
4. **Honest**: Explicitly state coverage limits and confidence level
5. **Output-Driven**: Always generate a comprehensive markdown report file

## Rationalizations (Do Not Skip)

| Rationalization | Why It's Wrong | Required Action |
|-----------------|----------------|-----------------|
| "Small PR, quick review" | Heartbleed was 2 lines | Classify by RISK, not size |
| "I know this codebase" | Familiarity breeds blind spots | Build explicit baseline context |
| "Git history takes too long" | History reveals regressions | Never skip Phase 1 |
| "Blast radius is obvious" | You'll miss transitive callers | Calculate quantitatively |
| "No tests = not my problem" | Missing tests = elevated risk rating | Flag in report, elevate severity |
| "Just a refactor, no security impact" | Refactors break invariants | Analyze as HIGH until proven LOW |
| "I'll explain verbally" | No artifact = findings lost | Always write report |

## Quick Reference

### Codebase Size Strategy

| Codebase Size | Strategy | Approach |
|---------------|----------|----------|
| SMALL (<20 files) | DEEP | Read all deps, full git blame |
| MEDIUM (20-200) | FOCUSED | 1-hop deps, priority files |
| LARGE (200+) | SURGICAL | Critical paths only |

### Risk Level Triggers

| Risk Level | Triggers |
|------------|----------|
| HIGH | Auth, crypto, external calls, value transfer, validation removal |
| MEDIUM | Business logic, state changes, new public APIs |
| LOW | Comments, tests, UI, logging |

## Workflow Overview

```
Pre-Analysis → Phase 0: Triage → Phase 1: Code Analysis → Phase 2: Test Coverage
    ↓              ↓                    ↓                        ↓
Phase 3: Blast Radius → Phase 4: Deep Context → Phase 5: Adversarial → Phase 6: Report
```

## Decision Tree

**Starting a review?**

```
├─ Need detailed phase-by-phase methodology?
│  └─ Read: references/methodology.md
│     (Pre-Analysis + Phases 0-4: triage, code analysis, test coverage, blast radius)
│
├─ Analyzing HIGH RISK change?
│  └─ Read: references/adversarial.md
│     (Phase 5: attacker modeling, exploit scenarios, exploitability rating —
│      run it as a dedicated subagent pass with the change as its brief)
│
├─ Writing the final report?
│  └─ Read: references/reporting.md
│     (Phase 6: report structure, templates, formatting guidelines)
│
├─ Looking for specific vulnerability patterns?
│  └─ Read: references/patterns.md
│     (Regressions, reentrancy, access control, overflow, etc.)
│
└─ Quick triage only?
   └─ Use Quick Reference above, skip detailed docs
```

## Quality Checklist

Before delivering:

- [ ] All changed files analyzed
- [ ] Git blame on removed security code
- [ ] Blast radius calculated for HIGH risk
- [ ] Attack scenarios are concrete (not generic)
- [ ] Findings reference specific line numbers + commits
- [ ] Report file generated
- [ ] User notified with summary

## When NOT to Use This Skill

- **Greenfield code** (no baseline to compare)
- **Documentation-only changes** (no security impact)
- **Formatting/linting** (cosmetic changes)
- **User explicitly requests quick summary only** (they accept risk)

For these cases, use standard code review instead.

## Red Flags (Stop and Investigate)

**Immediate escalation triggers:**
- Removed code from "security", "CVE", or "fix" commits
- Access control modifiers removed (onlyOwner, internal → external)
- Validation removed without replacement
- External calls added without checks
- High blast radius (50+ callers) + HIGH risk change

These patterns require adversarial analysis even in quick triage.

## Tips for Best Results

**Do:**
- Start with git blame for removed code
- Calculate blast radius early to prioritize
- Generate concrete attack scenarios
- Reference specific line numbers and commits
- Be honest about coverage limitations
- Always generate the output file

**Don't:**
- Skip git history analysis
- Make generic findings without evidence
- Claim full analysis when time-limited
- Forget to check test coverage
- Miss high blast radius changes
- Output report only to chat (file required)

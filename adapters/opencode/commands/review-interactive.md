---
description: Switch REVIEW cadence to interactive mode for per-batch confirmation (explicit opt-in only, never the default).
---

Set `review_mode` to `interactive` in the session context (conversation carrier), then enter REVIEW phase.

In `interactive` mode, the agent emits one batch per response and waits for user confirmation before advancing to the next batch. This mode is an explicit opt-in only: it is never the default and never auto-selected at any file count. The standard cadence is the consolidated batch protocol (`/review-consolidated`).

To switch to the standard cadence -- aggregated findings with a single batch approval at the end -- use `/review-consolidated`.

After setting the flag, enter REVIEW by declaring `[PHASE: REVIEW]` and emitting the REVIEW template from `prompt-system/03-output-and-state.md`.

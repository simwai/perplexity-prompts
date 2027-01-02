---
description: REVIEW cadence: consolidated batch protocol (the standard default) -- one report, one batch approval.
---

`consolidated` is the standard REVIEW cadence and the default; this command restores it after an interactive opt-in. Set `review_mode` to `consolidated` in the session context (conversation carrier), then enter REVIEW phase.

In `consolidated` mode, the agent reviews all files and batches internally and completely -- every in-scope file read in full, line by line -- then emits one final REVIEW response with `Batch: AGGREGATE -- all files complete`, a summary table, and a single aggregate `# Decision Needed` block. The user approves the whole batch with one reply: `APPROVE ALL`, `APPROVE ALL EXCEPT <numbers>`, or `CHANGES <number>: <instruction>`. No per-batch or per-file confirmation is requested; all mitigations remain provisional until the user answers the aggregate decision section.

To switch to per-batch confirmation (explicit opt-in only), use `/review-interactive`.

After setting the flag, enter REVIEW by declaring `[PHASE: REVIEW]` and emitting the REVIEW template from `prompt-system/03-output-and-state.md`.

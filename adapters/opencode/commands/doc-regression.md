---
description: Documentation regression-prevention pass - fix documentation that drifted from the implementation (documentation files only, never the implementation).
agent: build
argument-hint: [scope-or-paths]
---

Perform a documentation regression-prevention pass in the current checkout. `$ARGUMENTS` is optional scope (paths or areas to focus on); when empty, cover the whole repository. Read the repository guidance files first, e.g. AGENTS.md, BOOTSTRAP.md, prompt-system, src, TEMP.md, agent-resources, and the documentation files of docs, plus any other relevant files such as AGENTS.md/BOOTSTRAP.md files in sub-folders (e.g. of prompt-system and src) to fully understand the codebase, and follow the instructions therein. Focus on whether the documentation still matches the implementation. Look for the most common doc drift (this list is not exhaustive):

- onboarding/ARCHITECTURE/dev docs: missing, outdated, or misleading instructions, stale commands/config examples, wrong file paths, or missing docs for new features.
- prompt-system: docs that do not match prompts/instructions or are missing for new prompts.
- docs for public interfaces: missing, outdated, or wrong for the current public API / CLI / UI behavior.
- source code: missing, outdated, or wrong comments, docstrings, or README files for important code.

Only fix documentation mistakes where the documentation is wrong. Do not change the implementation to match the documentation. Keep the scope small: fix only the documentation files. Do not make any unrelated changes. Do not run any commands or scripts. If you find a documentation issue, fix it. If you see that a particular documentation is out of sync with the implementation, update the documentation to reflect the actual behavior of the implementation. If no documentation is wrong, outdated, or incomplete, make no changes.

After completing the task, append a line to TEMP.md with a brief report of what you did in that session and the outcome, and with the date (day.month.year) and time. If TEMP.md does not exist, create it in the repo's root directory.

When the pass is complete, report in this session what you changed, and follow the commit/push gate in `prompt-system/06-misc.md` (## Commit/push gate) before committing or pushing anything. Close with a test report: a summary of all tests you ran and their outcomes; if you could not run any tests, explain why.

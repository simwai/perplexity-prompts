---
description: Project-management documentation maintenance pass - sync the PM documentation against TEMP.md, prompt-system, docs and source in one full inventory pass.
agent: build
argument-hint: [scope-or-paths]
---

Perform a project-management documentation maintenance pass in the current checkout. `$ARGUMENTS` is optional scope; when empty, work through the entire inventory. Read prompt-system/ first, then the repository guidance files, e.g. AGENTS.md, BOOTSTRAP.md, prompt-system, src, TEMP.md, agent-resources, and the documentation files of docs, plus any other relevant files such as AGENTS.md/BOOTSTRAP.md files in sub-folders (e.g. of prompt-system and src) to fully understand the codebase, and follow the instructions therein. Work through the entire inventory in this run, in one pass, in the following order:

- TEMP.md: Review all of TEMP.md, especially the most recent entries, and update the project management documentation accordingly, including all of the documents listed in it (and not just the most recent entry). If the status of a task has changed, update the project management documentation accordingly.
- prompt-system: Check that the project management documentation still matches the current state of prompt-system (e.g. its prompts, instructions, and tasks).
- docs: Check that the project management documentation still matches the current state of the docs.
- source code: Check that the project management documentation still matches the current state of the source code.
- other documentation: Check that the project management documentation still matches the current state of any other documentation.

If any project management document is no longer accurate or complete, update it to reflect the current state of the repository, and append a line to TEMP.md with a brief report of what you did in that session and the outcome, and with the date (day.month.year) and time. If TEMP.md does not exist, create it in the repo's root directory.

Do not change the implementation to match the documentation. Keep the scope small: only change project management documentation files. Do not make any unrelated changes. Do not run any commands or scripts. If you find a project management documentation issue, fix it. If no such changes are needed, make no changes.

When the pass is complete, report in this session what you changed, and follow the commit/push gate in `prompt-system/06-misc.md` (## Commit/push gate) before committing or pushing anything. Close with a test report: a summary of all tests you ran and their outcomes; if you could not run any tests, explain why.

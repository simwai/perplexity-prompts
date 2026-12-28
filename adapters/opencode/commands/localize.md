---
description: Localization pass - ensure every hard-coded user-visible string lives in the correct localization file and the source references the correct translation key.
agent: build
---

Look over all src files and localization files and ensure all hard-coded strings visible to a user on the page are correctly managed. In the end the user-faceable strings must be in the correct language in the correct localization file, and in the source code must be the correct translation key referred. Also fix it if you see mismatching/missing keys/translations.

When the pass is complete, report in this session what you changed, and follow the commit/push gate in `prompt-system/06-misc.md` (## Commit/push gate) before committing or pushing anything.

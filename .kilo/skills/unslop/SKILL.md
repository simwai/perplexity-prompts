---
name: unslop
description: Remove AI-slop patterns (inflated diction, filler phrases, formulaic structures, hedging, sycophancy) from German and English prose while preserving the author's voice and every fact, enforcing Simon's style profile including the absolute em-dash ban in outreach. Use when asked to unslop, humanize, de-AI or clean up a text.
argument-hint: [text or file] [audit]
disable-model-invocation: true
---

# Unslop — remove AI slop, keep the author

Distilled 2026-12-29 from the living anti-slop skill ecosystem:

- hardikpandya/stop-slop (MIT, pure markdown plus reference lists) — the
  core rules adopted here: cut filler, break formulaic structures, active
  voice with a human subject, specifics over vague declaratives, varied
  rhythm, trust the reader, cut anything that sounds like a pull-quote.
- blader/humanizer (MIT, pure markdown, 85k stars) — the pattern catalogue
  ranked from Wikipedia's "Signs of AI writing": inflated symbolism, vague
  attributions, superficial -ing analyses, promotional language, and the
  rest of the tell inventory this skill scans for.
- pstack's unslop (Lauren Tan's collection, 28 rules) — the founding
  principle: subtract, do not add. AI tone is a residue, not a layer you
  cover with warmth.

Not adopted: theclaymethod/unslop. It ships Python scanner scripts and
carries no license, so its method (deterministic scan first, then a guarded
rewrite) is noted here as an idea and nothing of it is installed.

Use this skill when Simon asks to unslop, humanize, de-AI or clean up a
text, and as a self-check pass over prose written in his name (emails,
letters, posts, blog drafts) before it ships. German and English. The
skill removes slop; it never adds content, never changes a fact, and never
flattens the author's voice into a different one.

## The constitution: Simon's style profile wins

`~/workspace/SCHREIBSTIL_PROFIL.md` is the voice law for anything written
as Simon. Where a generic anti-slop rule and the profile conflict, the
profile wins. Its load-bearing rules, applied by this skill:

- **Eloquent, but precise.** No wasted sentence; every sentence carries
  something. Eloquence comes from vocabulary, not from length or ornament.
- **Mixed sentence rhythm.** Short, crisp sentences and fuller ones in
  alternation. Not the staccato one-liner parade that naive de-slopping
  produces, and no endless chained clauses either.
- **Vocabulary is the personal note.** An occasional elevated word is
  Simon's signature, not slop (his example: "sporadisch"). Synonyms break
  repetition for adjectives and verbs; nouns may repeat.
- **No em dashes, ever, in outreach.** No "—" and no "–" as sentence
  punctuation in emails and letters, in German and English. Comma, period,
  colon or parentheses instead. Hyphens inside compound words and number
  ranges are not dashes and stay.
- **Recipient first.** Sentences open on the recipient or his situation,
  not on "I" or "Ich", wherever the rebuild is natural.
- **Carnegie rules for outreach.** A sincere, concrete, checkable
  compliment opens a first contact (never an invented one); no criticism
  or lecturing of the recipient; the offer framed as his outcome, in his
  terms; sign-off exactly "Freundliche Grüße", then the name.
- **Flawless.** Spelling and grammar exact, Austrian ß in the sign-off.

## Method: diagnose, then repair small

1. **Scan** the text against the catalogue below and mark each hit. Work
   sentence by sentence; a sentence with no hit stays byte-identical.
2. **Repair with the smallest edit** that kills the tell: cut the filler,
   swap the inflated word for the plain one, name the actor, state the
   claim directly. Restructure a sentence only when no smaller edit saves
   it; restructure a paragraph only in full mode.
3. **Verify** before delivering: every number, name, date, quote and code
   span unchanged; every factual claim at its original strength (slop
   removal never softens or strengthens what the text asserts); the
   sign-off and forms of address intact; a final em-dash sweep.

## The slop catalogue

**Vocabulary (English).** delve, leverage and utilize as filler verbs,
tapestry, testament, landscape as a metaphor for a field, pivotal, crucial
and vital as default emphasis, intricate, nuanced as a compliment to
nothing, foster, underscore, highlight as empty verbs, realm, journey for
any process, "in today's fast-paced world", "ever-evolving".

**Vocabulary (German).** "in der heutigen schnelllebigen Welt",
"es ist wichtig zu beachten", "es sei darauf hingewiesen", maßgeblich and
ganzheitlich as filler, "eine entscheidende Rolle spielen" when nothing
was decided, "im Rahmen von" stacked, "darüber hinaus" as a paragraph
glue, "letztendlich" hedging a plain fact, KI-Floskeln like "tauchen wir
ein" or "werfen wir einen Blick auf" as openers.

**Phrases.** Throat-clearing openers ("Here's the thing", "It's worth
noting that", "Needless to say", "When it comes to"), emphasis crutches
("let that sink in", "make no mistake"), hollow transitions ("That being
said", "All in all"), generic closers ("the future looks bright",
"only time will tell", "es bleibt abzuwarten").

**Structures.** The rule of three (three adjectives, three bullets, three
parallel clauses where one or two carry the content), negative parallelism
("not X, but Y"; "nicht nur X, sondern auch Y" as decoration), binary
contrast setups, dramatic fragments for punch, bullet soup where three
bullets say one sentence's worth, the tidy five-paragraph shape with
mirrored intro and conclusion, every paragraph ending on a quotable
one-liner, rhetorical questions as section glue, vague attributions
("experts say", "studies show", "man sagt") with no source behind them.

**Stance.** Sycophancy openers ("Great question!", "Absolutely!"),
hedging stacks ("it might potentially be argued that"), performative
balance that refuses a position the author actually holds, apologies and
disclaimers the text does not need, inanimate subjects doing human verbs
("the decision emerges", "die Lösung ermöglicht es") where a person acts.

## Modes

- **Rewrite (default).** Return the cleaned text, in the text's language.
  Then, only if asked or if a change was borderline, a short list of what
  was cut and why. Borderline means: a passage that might be the author's
  deliberate style rather than slop. When in doubt, keep the author's
  wording; his idiosyncrasies outrank the catalogue.
- **Audit only.** List the tells found, with the offending span quoted, and
  no rewrite. Use when Simon asks what is wrong with a text, or when the
  text is someone else's and he only wants the read.

## Hard lines

- Facts are untouchable: numbers, names, dates, prices, quotes and code
  pass through byte-identical, and quoted material keeps its own dashes
  and wording, since it is evidence, not prose.
- Never add content: no new arguments, examples, transitions or warmth.
  Subtraction that leaves a hole means the sentence was slop all the way
  down; delete it whole rather than refilling it.
- Register is preserved: a formal letter stays formal, a casual post stays
  casual. De-slopping is not re-toning.
- Adversarial rewriting to defeat AI detectors is out of scope unless
  Simon explicitly asks for it. The goal is text that reads like him, not
  text that games a classifier.
- A text that is already clean comes back unchanged, with that said
  plainly. Inventing edits to look busy is its own kind of slop.

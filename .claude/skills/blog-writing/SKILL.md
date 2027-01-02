---
name: blog-writing
description: Write, restructure or revise a blog article in Simon's name on any of his blogs: structure, clarity (conclusion first, restatement test), the "You should know before" box before the introduction, mandatory article furniture, data honesty, and pre-publish gates. Use when drafting or revising a blog article.
argument-hint: [topic or draft] 
disable-model-invocation: true
---

# Blog Writing — exceptional articles, not content

Use this skill when drafting, restructuring or revising a blog article in
Simon's name, on any of his blogs. It covers the writing itself: structure,
clarity, evidence, and the gates before publishing. It does not cover
outreach (emails and posts follow the style profile and the unslop skill)
and it never invents facts: every number, quote and claim in an article
traces to a source the writer has actually read.

The constitution is Simon's style profile (SCHREIBSTIL_PROFIL.md). Where
this skill and the profile conflict, the profile wins.

## The style core, in rank order

Non-ambiguous, simple, precise, clear — in that order — and sometimes a
little eloquent. The order is a ranking: simplicity and unambiguity beat
eloquence every time. Eloquence is the exception in small doses, never
the base tone. No literary beats the reader must interpret: a sentence
that needs decoding has failed, however good it sounds. Every sentence
says exactly one thing, understandable without interpretation.

## The workflow

1. **Name the article type first** (explainer, postmortem, tutorial,
   comparison). The type fixes the structure pattern (see below) before
   a word of prose exists.
2. **Structure before prose.** Write the outline and, for every section,
   the one sentence the reader should be able to say back afterwards.
   If a section has no such sentence, it has no point yet; fix the
   outline, not the wording.
3. **Conclusion first, mechanism second.** Draft each hard explanation
   starting from the reader's one-sentence conclusion, then the
   mechanism that earns it. Never open with the mechanism and let the
   reader assemble the point.
4. **Draft in the style core.** One idea per paragraph. A concrete trace
   beats an abstract explanation: one worked example, traced step by
   step, over a general description of the mechanism.
5. **The restatement pass.** Re-read every finished passage as a
   stranger: could a reader say its point back correctly, or could they
   take it backwards? Rewrite the ones that can be taken backwards.
6. **Run the gates** (checklist at the end). Only then publish.

## Conclusion first: the worked example this rule comes from

A postmortem paragraph explained a leak check in compressed expert
language: shuffle the future data, and if the performance does not
collapse, the model reads something it should not. The sentences were
simple. The paragraph was still ambiguous — its own author read it
backwards and took "the result survives the shuffle" as the pass, when
surviving is the proof of the leak. Two rewrites in clearer sentences
failed the same way, because both still led with the mechanism.

The version that worked starts from the conclusion the reader can hold:
run the system again on the same prices in a random order; the real
order is destroyed, so there is nothing left to predict; an honest
system collapses; if the result is still standing, the system found its
edge somewhere else, and that somewhere else is the leak. Lesson: simple
words do not rescue a compressed expert sentence. The fix is order, not
vocabulary — conclusion first, mechanism second.

## The restatement test

A passage is clear only when a reader can say its point back correctly.
"If the author can misread it, anyone can" is the standing assumption:
the author is the reader with the most context, so his misreading is the
floor, not the exception. Passages that fail the test get restructured
(conclusion moved to the front, one idea per paragraph), not decorated.

## Never assume the reader knows

Every term, abbreviation and concept the article needs is explained at
first use, in a half-sentence: as short as possible, as long as needed
for a reader without the background to follow. Insider notation that
only makes sense to someone who already knows the project is an error,
not a style. Hard topics carry a "You should know before" box
listing the concepts the article builds on, placed before the
introduction as the first content element after title and meta line
(readers wait a median of 191 words for the first real section in top
posts, so "early" is too late); each concept links to our
own earlier article that explains it, where one exists. Never link to
an article that does not exist, and verify at the gate that every linked
article actually explains the term it is linked for.

## Article furniture is mandatory

Every published article displays, in its header/meta area: the author
byline (the real name, not a handle), the date, and an estimated reading
time computed from the article's own word count. No article ships
without them; if the platform or theme cannot show one of the three,
that is a defect in the template, not a per-article decision. Articles
in a series also carry the series name and their place in it.

## Article-type patterns

The full patterns live in the repo's content rules (comparison matrix,
structure patterns); the one-line discipline per type:

- **Explainer:** short answer first, then one concrete trace, then the
  depth. Diagrams show the thing itself, and the text states what the
  figure cannot show.
- **Postmortem:** a timeline with real numbers, proof (screenshots,
  outputs), an explicit note on what cannot be shown and why, and one
  honest open question at the end if there is one. Never promise success;
  probabilities and can-fail wording only.
- **Tutorial:** the spec in two plain sentences before the code, a named
  Prerequisites section, the build in labelled phases, a numbered step
  list before the first code block, input and output shown next to the
  method, and a final run demonstrating both outcomes of the central
  branch, not just the happy one. One running example carries the whole
  article and is transformed in place, step by step (the reader compares
  before and after of the same code instead of learning a second
  example); each variant gets its own labelled subsection, and the exact
  error a step produces when done wrong is shown at that step, not in an
  appendix (LogRocket's TypeDI tutorial, read 2026-12-31, is the worked
  example of this pattern).
- **Comparison:** the feature matrix against the alternatives a reader
  would realistically consider, criteria that drove the decision as
  rows, the chosen option recognisable; the matrix supports the
  reasoning, it does not replace it. Code examples are annotated: the
  comments carry what the line does and why it changed.

## Data honesty

Charts come only from a real source file or record, never reconstructed
from summary statistics. Bars start at zero; line charts state their
true range in the axis labels. Synthetic or demo data is labelled as
such in words, in the article, next to the chart. A diagram is evidence
with stated limits, never decoration.

## The feature standard

An exceptional article on this stack uses the adopted features from the
enterprise catalogue (kept with this skill): furniture, series, table of
contents on long articles, heading anchors, an updated stamp when an
article is revised, related reading and next-in-series links, RSS,
canonical and structured-data discipline, accessible and fast pages.
Everything self-hosted, built as small own plugins; no third-party
embeds, no rented features, no trackers beyond the self-hosted analytics
standard.

## Pre-publish gates

An article publishes only when every line is true:

- [ ] Unslop check passed on the latest version of the text.
- [ ] Restatement pass done; no passage can be read backwards.
- [ ] Every term explained at first use or covered by the prerequisite
      box; the box sits before the introduction (first content element
      after title and meta line); every prerequisite link verified to
      exist and to explain the term.
- [ ] Furniture present: author, date, reading time (and series, where
      the article belongs to one).
- [ ] Every number and claim traced to a source actually read; chart
      data from a real source, bars from zero, synthetic data labelled.
- [ ] No success promises anywhere in the text.
- [ ] After publishing: the live page checked, not just the draft —
      links, furniture, charts and the meta line as rendered.

---
name: sdlc-brainstorm
description: >
  Use when an idea, problem, or observation has no intent yet. Explores,
  hardens, and writes an intent.md for human review and optional commit before
  the design phase. Triggers: "brainstorm", "I have an idea", "write down this
  idea".
argument-hint: "[diverge|harden|codify]"
metadata:
  credits:
    project: superpowers
    skill: brainstorming
    author: Jesse Vincent
    license: MIT
    url: https://github.com/obra/superpowers
---

When available, invoke `sdlc-humanize` before emitting or finalizing human-facing prose and follow its ship-point contract. If unavailable, skip the pass and continue.

If a policy question remains unresolved, suggest optional `sdlc-policy`; it is not a prerequisite and does not change applicable instructions or permissions.

## Overview

sdlc-brainstorm turns an unformed idea into a durable intent artifact at `sdlc/intent/YYYY-MM-DD-<slug>.md`, so the thinking survives past the conversation and the design phase has something concrete to act on. One skill, three modes - diverge, harden, codify - selected by the idea's state, not by a separate invocation. It is conversational only: it asks, records, and hands off; it never designs, plans, or builds. The main session owns any human approval, staging, and commit for the artifact. The skill and any delegated worker only write it.

The WHAT/HOW boundary applies in every mode: capture what is wanted, why, and under which constraints - never how to build it. How is the design phase's job.

## Modes

Selection rule: a vague idea enters **diverge**; a concrete idea with unvalidated assumptions, or an explicit "harden this" request, enters **harden**; an already-formed idea, or an originator asking to write the discussion down, enters **codify** - and a mode named in the invocation always wins.

### Diverge

Explores the space around a vague idea. Ask open questions and surface alternatives: different framings of the problem, adjacent problems it might actually be, cheaper neighbors of the proposed solution. The hard rule: divergence and convergence never share a turn. While the field is open, generate and collect; do not evaluate, rank, or narrow. Once divergence is spent - the ideas are repeating, or the originator asks to narrow - switch to converging, and never reopen the field afterwards. Converge with the originator, not for them, then let the resulting shape choose the next mode (usually harden or codify).

### Harden

Interrogates a concrete idea's assumptions in 1-3 question batches. Gather repo evidence before asking what the repo can already answer, and ground repo claims in what was actually found - when you have not looked, say "I haven't looked at X yet" instead of guessing. Each assumption in the ledger gets one of three states - `validated`, `deferred`, or `invalidated` - with evidence or a validation plan behind it. When the answers point at a different problem than the one stated, name the pivot out loud and let the originator decide. Stop when no load-bearing assumption is left unvalidated or the originator is satisfied, then hand off to codify.

### Codify

Structures an already-formed idea into the intent artifact. Ask only the clarifications that missing required fields need, then run the grounding floor, then offer the correction pass: a read-back of the artifact so the originator can fix wording, emphasis, or substance before it lands.

## The Intent Artifact

When available, consult `sdlc-artifacts` for the shared contract. The intent template and intent floor below remain usable without the tool.

The artifact lives at `sdlc/intent/YYYY-MM-DD-<slug>.md` in the target repo - never the skills-corpus repo. When the session has no repo context, ask which repo is the target before writing anything. Create `sdlc/intent/` if it is absent.

The slug is short kebab-case drawn from the idea: lowercase, collapse any run of non-alphanumerics to one hyphen, strip leading/trailing hyphens. If the file already exists, append a collision-suffixed `-2`, `-3`, ... rather than overwriting.

Template (fill every field; leave nothing implicit - write in the originator's own terms, grounding every field in what they actually stated):

```markdown
---
author: <originator>
date: YYYY-MM-DD
status: draft
---
# <idea title>

## Problem
<what hurts, for whom, and how we know>

## Proposed outcome
<what the world looks like after>

## User stories
<!-- P1 alone must be a viable, independently testable slice -->
### P1 - <title>
<journey in plain language>
**Independent test**: <how P1 alone can be verified and delivers value>
### P2 - <title>
<journey in plain language>
**Independent test**: <...>

## Edge cases
- <boundary condition and expected behavior>
- <error scenario and expected behavior>

## Affected users and systems
<who and what this touches>

## Constraints
<hard limits: time, policy, tech, money>

## Open questions
<unresolved, each with who or what could answer it>

## Assumptions ledger
| Assumption | Status (validated / deferred / invalidated) | Evidence or validation plan |
| --- | --- | --- |

## Alternatives considered and rejected
<each with reasons>
```

Rules:

- Every User story is independently testable - if only P1 were built, a viable result should still exist. P1 is the most critical.
- Any point that is ambiguous or unspecified gets an inline `[NEEDS CLARIFICATION: <what and why>]` marker where it occurs, and also lands in Open questions. Silent assumption of an ambiguous point is a defect; guessing into a field without the marker is a defect.
- `status` is one of `draft`, `rejected`. An abandoned idea gets `status: rejected` and the file persists - never delete an intent file; a rejected idea is recorded thinking, not a mistake.

## The Intent Floor

A reusable AND predicate for assessing a candidate intent (draft or committed):

> the Problem section has real content (who hurts and how we know) AND the Proposed outcome section has real content AND at least one User story with an Independent test is present AND every `[NEEDS CLARIFICATION:]` marker is either answered or carried into Open questions with an owner.

The intent floor is strongly recommended before using an intent as design input. On a failure, report the missing parts and recommend a focused collection conversation; the human chooses whether to continue with the gap. Do not describe an incomplete or rejected intent as approved.

## Interview Method

First turn terse: the scoping question plus at most one alternative. After that, batch questions 1-3 at a time, and offer options without prescribing the choice. Gather repo evidence before asking what the repo can answer.

## Hand-off

After the final edit, validate the intent with `sdlc-artifacts` when available. Report mismatches or an unavailable validator; do not claim a check ran when it did not.

Close the session by naming the artifact path and the boundary. Review, human approval, and a commit of the exact intent bytes are strongly recommended before using it downstream; the main session owns any authorized staging and commit and may add a decision receipt as defined by `sdlc-artifacts`. The human chooses the next step. Keep `draft` as the artifact's creation state; do not invent a new artifact status or treat `rejected` as approved.

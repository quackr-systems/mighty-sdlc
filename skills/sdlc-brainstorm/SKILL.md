---
name: sdlc-brainstorm
description: 'Use when exploring an idea or explicitly hardening or revising an intent. Writes sdlc/intent/YYYY-MM-DD-<slug>.md for human review. Triggers: "brainstorm", "I have an idea", "harden this idea", "revise this intent", "write down this idea".'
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

**This skill is used by the agent that loads it.** The conversation, artifacts, and human decisions are already there.

## Overview

sdlc-brainstorm turns an unformed idea into a durable intent artifact at `sdlc/intent/YYYY-MM-DD-<slug>.md`, so the thinking survives past the conversation and the design phase has something concrete to act on. One skill, three modes - diverge, harden, codify - selected by the idea's state, not by a separate invocation. It is conversational only: it asks, records, and hands off; it never designs, plans, or builds. The session that loads the skill owns any human approval, staging, and commit for the artifact. The skill only writes it.

The WHAT/HOW boundary applies in every mode: capture what is wanted, why, and under which constraints - never how to build it. How is the design phase's job.

## Modes

Selection rule: a vague idea enters **diverge**; a concrete idea with unvalidated assumptions, or an explicit "harden this" request, enters **harden**; an already-formed idea, or an originator asking to write the discussion down, enters **codify** - and a mode named in the invocation always wins.

### Diverge

Explores the space around a vague idea. Ask open questions and surface alternatives: different framings of the problem, adjacent problems it might actually be, cheaper neighbors of the proposed solution. The hard rule: divergence and convergence never share a turn. While the field is open, generate and collect; do not evaluate, rank, or narrow. Once divergence is spent - the ideas are repeating, or the originator asks to narrow - switch to converging, and never reopen the field afterwards. Converge with the originator, not for them, then let the resulting shape choose the next mode (usually harden or codify).

### Harden

Interrogates a concrete idea's assumptions in 1-3 question batches. Gather repo evidence before asking what the repo can already answer, and ground repo claims in what was actually found - when you have not looked, say "I haven't looked at X yet" instead of guessing. Each assumption in the ledger gets one of three states - `validated`, `deferred`, or `invalidated` - with evidence or a validation plan behind it. When the answers point at a different problem than the one stated, name the pivot out loud and let the originator decide. Stop when every assumption whose being false would change or invalidate the idea is validated or invalidated, or explicitly deferred by the originator, or when the originator is satisfied; then hand off to codify.

### Codify

Structures an already-formed idea into the intent artifact. Ask only the clarifications that missing required fields need, then run the grounding floor, then offer the correction pass: a read-back of the artifact so the originator can fix wording, emphasis, or substance before it lands.

## The Intent Artifact

When available, consult `sdlc-artifacts` for the shared contract. The intent template and intent floor below remain usable without the tool.

The artifact lives at `sdlc/intent/YYYY-MM-DD-<slug>.md` in the target repo - never the skills-corpus repo. When the session has no repo context, ask which repo is the target before writing anything. Create `sdlc/intent/` if it is absent.

For a new intent, draw a short kebab-case slug from the idea: lowercase, collapse each run outside ASCII `a-z` and `0-9` to one hyphen, and strip leading/trailing hyphens. If the slug is empty, ask for a different title. If the dated path is occupied, append a collision-suffixed `-2`, `-3`, ... until the path is free rather than overwriting. Treat every directory entry as occupied, including a dangling symlink; inspect the final path component without following it before writing.

When the human explicitly requests revision of an exact intent file, revise that file instead of creating a suffixed one. Apply the destination and symlink checks below before reading it, and the byte check before writing. If the request is ambiguous between a new intent and a revision, or the revision target is unclear, ask before writing; if the named file is unavailable, report it and ask rather than substituting another. Preserve existing content outside the requested revision and retain its status, including `rejected`, unless the human explicitly directs a status change. Approval of earlier bytes does not approve the revision; do not present revised content as approved without fresh approval of those bytes.

For a revision, inspect the final path component without following it; symlinked parent directories are allowed. If the destination is a symlink, identify the link and its resolved target and obtain explicit human authorization to write through that link to that target; honor authorization already given. Proceed only when the target exists and is a regular file. For a dangling link or any other nonregular destination, stop and ask. Read the actual file bytes and identify the file; immediately before writing, recheck the destination, target identity, and bytes. If any changed, stop and ask before writing.

For a new intent, use this template and its `draft` status. Fill every field in the originator's own terms, grounding it in what they stated. For a revision, preserve existing metadata and status unless the human explicitly directs a change.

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

Close the session by naming the artifact path and the boundary. Review, human approval, and a commit of the exact intent bytes are strongly recommended before using it downstream; the session that loads the skill owns any authorized staging and commit and may add a decision receipt as defined by `sdlc-artifacts`. The human chooses the next step. Use `draft` for a new artifact; preserve an existing artifact's status as directed above. Do not invent a new artifact status or treat `rejected` as approved.

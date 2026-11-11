---
name: sdlc-implement
description: Use to execute an approved implementation plan task-by-task with a fresh implementer unit per task and a two-stage review gate, tracking progress in a durable on-disk ledger so an interrupted run can resume or hand off. Triggers on "execute the plan", "implement the plan", "run the plan", "drive this plan to completion".
argument-hint: "[full|standard|fallback]"
metadata:
  credits:
    project: superpowers
    skill: subagent-driven-development
    author: Jesse Vincent
    license: MIT
    url: https://github.com/obra/superpowers
---

# sdlc-implement

## Overview

Execute a plan task-by-task with a fresh implementer per task, a task review
(spec compliance + code quality) after each, and a broad whole-branch review at
the end.

**Why delegated units:** delegated implement/review units keep context focused
on one task. You provide only the required inputs, preserve controller context
for coordination, and avoid cross-task contamination.

**Core principle:** fresh implementer unit per task + task review (spec +
quality) + broad final review = high quality, fast iteration

## Execution Modes

- **Full mode:** delegated implementer/reviewer/fixer units, each dispatched
  with an explicit model choice
- **Standard mode:** delegated units, model routing inherits harness defaults
- **Fallback mode:** no delegation available; run implement -> review -> fix ->
  re-review in the main session

Never skip gates because a higher mode is unavailable. Degrade mode, not
quality bars.

**Narration:** between execution steps, narrate at most one short line - the
ledger and the results carry the record.

**Continuous execution:** do not pause to check in between tasks. Execute all
tasks from the plan without stopping. The only reasons to stop are: BLOCKED
status you cannot resolve, ambiguity that genuinely prevents progress, or all
tasks complete. "Should I continue?" prompts waste time - the human asked you
to execute the plan, so execute it.

## When to Use

Use when you have an approved implementation plan whose tasks are mostly
independent. If the plan doesn't exist yet, stop and run `sdlc-plan` first. If
the spec isn't approved, stop and run `sdlc-spec` first.

## The Process

Per task, in order:

1. Record the base commit in the ledger (before dispatching)
2. Dispatch an implementer unit for the task (in fallback mode: do it in
   session)
3. Answer its questions with context; re-dispatch if it comes back
   NEEDS_CONTEXT
4. When it reports DONE (with commit SHAs and a test summary), record the SHAs
   in the ledger
5. Dispatch a task reviewer over exactly the task's commits (base -> last SHA,
   never `HEAD~1`, which silently drops multi-commit tasks)
6. If the reviewer returns Critical/Important findings: judge each (see
   Constructing Reviewer Prompts), dispatch a fix unit, re-run the covering
   tests, re-review
7. Mark the task done in the ledger; on to the next task

When no tasks remain: dispatch the final whole-branch review over the range
from the branch's base (e.g. `git merge-base main HEAD`) to `HEAD`, then hand
the finished branch to the PR/merge step.

## Pre-Flight Plan Review

Before dispatching Task 1 or resuming, scan the plan once for conflicts:

- tasks that contradict each other or the plan's Global Constraints
- anything the plan explicitly mandates that the review rubric treats as a
  defect (a test that asserts nothing, verbatim duplication of a logic block)

Present everything you find to the human as one batched question - each finding
beside the plan text that mandates it, asking which governs - before execution
begins, not one interrupt per discovery mid-plan. If the scan is clean,
proceed without comment. The review loop remains the net for conflicts that
only emerge from implementation.

## Model Selection

Use the least powerful model that can handle each role to conserve cost and
increase speed:

- **Mechanical implementation tasks** (isolated functions, clear spec, 1-2
  files): a fast, cheap model. Most tasks are mechanical when the plan is
  well-specified.
- **Integration and judgment tasks** (multi-file coordination, debugging): a
  standard model.
- **Architecture and design tasks**: the most capable model. The final
  whole-branch review is one of these - dispatch it on the most capable
  available model, not the session default.
- **Review tasks**: scaled to the diff's size, complexity, and risk.

**Turn count beats token price.** Wall-clock and context cost scale with how
many turns a delegated unit takes, and the cheapest models routinely take 2-3x
the turns on multi-step work - costing more overall. Use a mid-tier model as
the floor for reviewers and for implementers working from prose descriptions.
When the task's plan text contains the complete code to write, the
implementation is transcription plus testing: use the cheapest tier for that
implementer.

Every dispatched unit is directed to load and follow `sdlc-senior-engineer` at
its default intensity.

## Handling Implementer Status

Implementer units report one of four statuses:

**DONE:** the report is the unit's final message - status, the commit SHAs it
produced, a one-line test summary, and any concerns. Record the SHAs in the
ledger, then dispatch the task reviewer over exactly the task's commits.

**DONE_WITH_CONCERNS:** the work is done but the unit flagged doubts. If the
concerns are about correctness or scope, address them before review. If they're
observations ("this file is getting large"), note them and proceed to review.

**NEEDS_CONTEXT:** provide the missing context and re-dispatch.

**BLOCKED:** assess the blocker:
1. A context problem - provide more context, re-dispatch with the same model
2. Needs more reasoning - re-dispatch with a more capable model
3. Too large - break it into smaller pieces
4. The plan itself is wrong - escalate to the human

Never ignore an escalation or force the same model to retry without changes.

## Handling Reviewer "cannot verify" items

A task reviewer may report items it cannot verify from the diff - requirements
that live in unchanged code or span tasks. These do not block the rest of the
review, but you must resolve each one yourself before marking the task complete:
you hold the plan and cross-task context the reviewer lacks. If you confirm an
item is a real gap, treat it as a failed spec review - send it back to the
implementer and re-review.

## Constructing Reviewer Prompts

- Do not add open-ended directives ("check all uses") without a concrete,
  task-specific reason.
- Do not ask a reviewer to re-run tests the implementer already ran on the same
  code - the implementer's report carries the test evidence.
- Do not pre-judge findings. Never instruct a reviewer to ignore or not flag a
  specific issue. If the prompt you are writing contains "do not flag" or
  "the plan chose" - stop: you are pre-judging.
- The global-constraints block you hand the reviewer is its attention lens.
  Copy the binding requirements verbatim from the plan's Global Constraints
  section: exact values, exact formats, stated relationships between
  components.
- Give the reviewer the exact scope: the task's commits. Diff the range from
  the recorded base to the last SHA the implementer produced - never `HEAD~1`.
- A dispatch prompt describes one task, not the session's history. Do not paste
  accumulated prior-task summaries into later dispatches. A fresh unit needs
  its task, the interfaces it touches, and the global constraints. Nothing
  else.
- Dispatch fix units for Critical and Important findings. Before dispatching,
  judge each finding using the disposition rules in `sdlc-senior-engineer`'s
  `references/disposition.md`: honor root-cause safety/correctness defects,
  decline pure gold-plating, record every decline with a one-line rationale.
- A finding that conflicts with what the plan's text requires is the human's
  decision: present the finding and the plan text, ask which governs. Do not
  dismiss the finding because the plan mandates it.
- Record Minor findings in the ledger as you go, and point the final
  whole-branch review at that list so it can triage which must be fixed before
  merge. A roll-up nobody reads is a silent discard.
- Every fix dispatch carries the implementer contract: the fix unit re-runs the
  tests covering its change and reports the results. Name the covering test
  files in the dispatch - a one-line fix does not need the whole suite.
- If the final whole-branch review returns findings, dispatch ONE fix unit with
  the complete findings list - not one fixer per finding.

**Fallback mode:** when you cannot delegate, run the fix in the current session,
execute the named covering tests, record evidence in the ledger, then re-run
the review gate before proceeding.

## Delegated Handoffs (message-passing, no scratch files)

Keep bulk text out of your own context, but do NOT route work through scratch
files under VCS/protected paths:

- **Task:** the implementer reads its own task **directly from the plan file**
  (give it the plan path and the task number). Your dispatch adds only: (1) one
  line on where this task fits; (2) the plan path + task number, introduced as
  "read this first - it is your requirements, with the exact values to use
  verbatim"; (3) interfaces and decisions from earlier tasks the plan cannot
  know; (4) your resolution of any ambiguity you noticed. Exact values live in
  the plan, not pasted into the dispatch.
- **Report:** the implementer **returns its full report as its final message** -
  status, commit SHAs, a one-line test summary, and concerns. It does not write
  the report to a file on disk.
- **Reviewer inputs:** the task reviewer gets the plan path + task number, the
  implementer's returned report, the diff over the task's recorded commits, and
  the global constraints that bind the task.
- Fix units likewise return their fix report (with test results) as their final
  message; the re-review consumes that returned text.

## Progress ledger

Track execution in a durable on-disk ledger, not in ephemeral scratch files or
only in todos - conversation memory does not survive compaction, and a
controller that lost its place has re-dispatched entire completed task
sequences, the single most expensive failure.

- **Location & name.** `sdlc/state/<plan-name>.md`, where `<plan-name>` is the
  basename (without `.md`) of the plan file being executed. One ledger per
  plan, deterministically named so a resuming executor finds it by re-deriving
  the same name. Reject any plan basename containing `/` or `..`.
- **Create on first use.** Ensure `sdlc/state/` exists. If a same-named ledger
  already exists, treat it as a **resume** (read current task statuses), never
  silently overwrite. Tasks marked complete are DONE - do not re-dispatch them;
  resume at the first task not marked complete. After compaction, trust the
  ledger and `git log` over your own recollection.
- **Self-ignoring by default.** Ensure `sdlc/state/.gitignore` exists containing
  a single line `*`, so the ledger does not interleave with task commits and
  does not appear in diffs/PRs.
- **Per task, record:** status (`pending` / `in-progress` / `done`), the base
  commit recorded before dispatching the implementer, and the commit SHAs the
  task produced. Append each SHA + subject under the current task **immediately
  after that commit is made** - never derive commits from `HEAD~1` or an
  after-the-fact range.
- **Durability / resume.** The on-disk file alone lets a fresh executor in the
  same worktree resume after a crash, context blowout, or walk-away. `git
  clean -fdx` will destroy it (it's git-ignored); if that happens, recover from
  `git log`.
- **Cross-machine handoff** is the only case that puts the ledger in git, and it
  is deliberate: `git add -f sdlc/state/<plan-name>.md && git commit && git
  push`. The ledger holds SHAs, statuses, and subjects only, never secrets.
- **Reviewing a task** diffs it over its explicit recorded commits (the range
  from the recorded base to the last SHA), so a multi-commit task is reviewed as
  the specific set of commits it produced. A recorded SHA is the immutable
  identity of the reviewed commit; if a later rebase/amend rewrites it, treat
  the unreachable SHA as a signal to re-resolve that task's commits rather than
  reviewing an empty diff.

## Red Flags

**Never:**
- Start implementation on main/master without explicit user consent
- Dispatch implementation units in parallel - they conflict
- Accept a task-review report missing either verdict; spec compliance and task
  quality are both required, and "close enough" on spec compliance is not
  compliance
- Let the implementer's self-review stand in for the task review
- Move to the next task with an open Critical or Important finding; the loop is
  fix, then re-review
- In delegated modes, fix a failed task yourself instead of dispatching a fixer
  - it pollutes your context

## Integration

**Required workflow skills:**
- **sdlc-worktree** - ensures an isolated workspace (one ticket, one branch,
  one worktree) before any task runs
- **sdlc-spec** / **sdlc-plan** - the approved spec and the plan this skill
  executes
- **sdlc-tdd** - carried into every implementer dispatch for each task that
  calls for TDD; if unavailable, enforce equivalent RED-GREEN-REFACTOR
  discipline and require the same test evidence in the implementer report

**Verification evidence.** A task is done only when the repo's lint and the
tests it touches have run in the worktree, or the implementer report says which
did not run and why. "Not run" is reported, never implied as passing.

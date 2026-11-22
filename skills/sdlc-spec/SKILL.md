---
name: sdlc-spec
description: >
  Use when an approved ticket needs an implementation spec. Captures the
  approach, architecture, and key decisions as a design a planner can use.
  Triggers: "spec this out", "write the spec", "design the implementation".
metadata:
  credits:
    project: superpowers
    skill: brainstorming
    author: Jesse Vincent
    license: MIT
    url: https://github.com/obra/superpowers
  inspiration:
    project: rubber-duck
    skills: duck-design, duck-grill
    author: Michael Springer
    license: MIT
    url: https://github.com/sprngr/rubber-duck
---

When available, invoke `sdlc-humanize` before emitting or finalizing human-facing prose and follow its ship-point contract. If unavailable, skip the pass and continue.

If a policy question remains unresolved, suggest optional `sdlc-policy`; it is not a prerequisite and does not change applicable instructions or permissions.

## Overview

Turn an approved ticket into a fully formed **implementation spec** through collaborative dialogue.

The ticket owns the _what_ and _why_ (problem, users, acceptance criteria). The spec owns the _how, in general terms_: which approach, the architecture, the key decisions, and how the pieces fit. It is the design a planner can decompose into a step-by-step plan without going back to the human.

Start by understanding the current project context, then ask questions one at a time to refine the approach. Once you understand what you're building, present the design and get user approval.

**Write for a reader with the repo checked out.** The spec's readers - the review gate, `sdlc-plan`, the implementer - can open any file at any revision, so the spec carries the decisions and the _why_, not a tour of code that already exists. Two rules follow:

- **Point at existing code; do not reproduce it.** Cite it as `<repo>@<commit-sha> <full/path/from/repo/root>:<line>` - for example `myapp@bacd881 src/service/extract.py:112-134`. The sha pins what you actually read, so the reader lands on the same bytes even after the branch moves.
- **State each fact exactly once.** Every requirement, constraint, and rationale gets one home - an `FR-NNN`, an `SC-NNN`, or a named section - and every later mention is a pointer to that home. One home means one place to correct when it changes.
- **The rule reaches back to the ticket.** The ticket already states the problem, who has it, and the acceptance criteria. `## Why / Context` says what the spec _adds_ to that - the framing the design needs - and cites the ticket for the rest; it is not a second telling. Re-tell the problem only when a run has no ticket and the spec is its first written home.

**Do NOT write any code, scaffold anything, or take any implementation action until you have presented a design and the user has approved it. This applies to EVERY project regardless of perceived simplicity.**

## Anti-Pattern: "This Is Too Simple To Need A Design"

Every project goes through this process. A todo list, a single-function utility, a config change - all of them. "Simple" projects are where unexamined assumptions cause the most wasted work. The design can be short (a few sentences for a truly simple change), but you MUST present it and get approval.

## Checklist

1. **Verify entry gate** - the named ticket must be committed, clean against `HEAD`, and committed through the main session's human-approval boundary; stop rather than spec from a draft or rejected input. A receipt can document the decision but is not required for entry. Then check files, docs, recent commits, and read the ticket
2. **Scope check** - see Reviewable-unit check below
3. **Ask clarifying questions** - batched when related, single for the decision-changing ones, on the approach and its constraints
4. **Propose 2-3 approaches** - with trade-offs and your recommendation
5. **Run the Decision Gate** - get explicit human rulings on consequential architecture, technology, security, data, integration, and operational choices; see Decision Gate below
6. **Present design** - in sections scaled to its complexity, get user approval
7. **Write the spec** - save to `sdlc/spec/YYYY-MM-DD-<slug>.md` using the Spec Document Template below
8. **Spec self-review** - the inline check below
9. **User reviews the written spec** - ask before proceeding
10. **Return the spec to the main session** - it owns review, human approval, staging, and commit before planning starts

Two steps loop rather than advance: steps 5-6 repeat until the human rules on the decision-gate items and approves the design. At step 9, wording-only or in-scope clarification returns to step 7; any requested change to architecture, technology, security, data, integrations, or operational guarantees returns to step 5 and reruns the Decision Gate.

**The terminal state is a written spec waiting for the main session's review, approval, and commit.** Do not invoke the planner or any other implementation skill.

## The Process

**First-turn budget:** the first response is small. One scoping question (or one short statement of understanding if nothing is open), at most one alternative if the ticket leaves an approach choice open, under ~15 lines. No full design, no analysis dump - stop and wait for the answer. Expand only as the conversation earns it. If the ticket is underspecified ("spec this: <one line>"), the first response is a single scoping question: "What constraint drives the approach here?" - and nothing else.

**Understanding the approach:**

- Check out the current project state first (files, docs, recent commits)
- Before asking detailed questions, assess scope (see Reviewable-Unit Check below): if the ticket describes multiple independent subsystems, flag it immediately. Don't spend questions refining details of a change that needs decomposing first.
- For appropriately-scoped work, question the approach:
  - **Batch related questions** - up to 3 related questions per message when they serve the same checkpoint (e.g. all constraints on the same decision). Mark independent questions ("can be answered in any order") and dependent ones ("question 2 builds on 1").
  - **Keep deep-dive questions single** - a question that changes what gets built is asked alone, and you wait for the answer before the next.
  - Prefer multiple-choice when the options can be named; open-ended when the answer is territory the user has to describe.
  - Focus on: the approach and why, constraints, success criteria, what's in and out of scope.
- **Evidence over asking.** If the repo can answer a question, read the code first and say what it shows instead of asking the user. When the code contradicts the ticket, surface the gap: "The code does X, but the ticket says Y - which governs?" When no evidence exists for a decision the spec needs, flag it as an evidence gap and carry it into Open Questions.
- **Pivot detection.** If the answers reveal the ticket's problem statement doesn't match what the user actually needs, say it: "Your answers suggest the real problem is X, not Y - should we redirect?" Wait for explicit confirmation before re-framing, and record both framings in Open Questions.

**Exploring approaches:**

- Propose 2-3 different approaches with trade-offs, or one when there genuinely is only one sensible way (say so and why the others don't fit)
- Present them conversationally with your recommendation and reasoning
- Lead with your recommended option and explain why
- Ask which dimension is non-negotiable (performance, maintainability, time) when the trade-off is the decision, rather than picking for the user
- Compare a new technology or abstraction with the existing stack and the smallest viable alternative before recommending it. Do not trade away security, data integrity, accessibility, or an explicit requirement for simplicity.

**Interrogating the design:**

- Work through consequential decisions in dependency order: clarify the problem and constraints, compare viable options, challenge the assumptions that distinguish them, then confirm the smallest safe next step. Resolve a decision before using it as the premise for a dependent one.
- Ground challenges in the ticket, existing code, tests, configuration, and applicable domain or architecture documents. Name the evidence; distinguish a verified fact from an assumption. If the evidence conflicts with a claim or an earlier answer, surface the conflict and ask the human to resolve it. Clarify overloaded domain terms before building decisions on them.
- Calibrate depth to impact and uncertainty. For an irreversible, costly, security-sensitive, data-sensitive, or poorly evidenced choice, examine a concrete failure scenario and the relevant compatibility, recovery, or rollback path. For a low-stakes, well-evidenced choice, keep the discussion short. Use the strongest case for an alternative when it would expose a meaningful trade-off, not as a ritual for every choice.
- Track assumptions as validated, invalidated, or deferred, with evidence or a validation plan. A deferred assumption carries its owner and consequence. Bring unresolved assumptions into the decision discussion rather than treating a plausible answer as a fact.

**Reviewable-unit check** (when the scope spans multiple PRs):

Before writing the spec, check whether the ticket's scope can ship as one PR-sized reviewable unit: merges independently, leaves the system working after merge, and fits within one review's attention. If it spans multiple PRs

- multiple independent subsystems, or a change too large for one review - propose the decomposition: the independent pieces, their dependency order, and what each piece's acceptance criteria are. Confirm the split with the user, then spec the first unit; each unit gets its own spec, plan, implementation cycle and its own PR. Do not force a multi-PR scope into one spec, and do not decompose a change that fits one review.

## Decision Gate

Before the written spec can advance, identify the choices that materially shape this change and get an explicit human ruling on each. The gate covers:

- **Architecture:** component boundaries, ownership, data flow, and the shape of major interfaces
- **Technology:** a new framework, service, library, runtime, or dependency, and choices that replace an established project technology
- **Security:** authentication, authorization, trust boundaries, secret handling, sensitive-data exposure, and security-relevant failure behavior
- **Data model:** new or changed storage, schemas, lifecycle rules, consistency guarantees, retention, and migration behavior
- **Integrations:** external services, public APIs, event contracts, and cross-component contracts
- **Operational guarantees:** availability, performance, rollback, observability, recovery, ordering, deployment, and irreversible runtime behavior

For each decision that is not already fixed by the ticket or an existing repository constraint:

1. Gather enough project and policy context to state the real options. Read the code and existing configuration before asking what the repository can already answer.
2. Present 2-3 viable options when they exist. For each, state the main benefit, cost, risk, reversibility, and consequence for the ticket's success criteria.
3. Recommend one option and explain why; select it only if the human explicitly delegated that decision.
4. Ask the human to `approve` an option, `reject` it, `defer` it while explicitly accepting the uncertainty and naming an owner/consequence, or explicitly `delegate` the choice. Wait for the response. Silence is not approval. An earlier explicit delegation of this decision still applies; present the resulting choice rather than asking the human to delegate it again. A delegation covers only the decisions the human explicitly delegates; do not infer it from urgency or an earlier unrelated approval.
5. Restate the chosen option and accepted trade-off for confirmation. Record the ruling in the spec's Decision Record, including the source of the constraint and the human's decision. A rejected option does not settle a decision until the human selects, delegates, or explicitly defers an alternative.

Do not turn every small implementation detail into a question. The agent may choose private, reversible details that fit established project patterns and do not change approved behavior, scope, cost, security, or major interfaces. State those choices briefly as agent-selected with repository evidence.

If the agent cannot decide whether a choice is consequential, gather more context. If it still cannot determine with confidence, classify the choice as a decision-gate item and ask the human. A question that prevents the plan from being written is load-bearing and blocks handoff until resolved. A non-blocking deferral requires explicit human acceptance, an owner, a validation plan, and its consequence; record it in Assumptions and the Decision Record.

**Presenting the design:**

- Once you understand what you're building, present the design
- Scale each section to its complexity: a few sentences if straightforward, up to 200-300 words if nuanced
- Present the Decision Record and ask for one overall approval after its individual rulings are resolved
- Cover: architecture, components, data flow, error handling, testing strategy

**Design for isolation:**

- One purpose per unit, behind an interface, testable on its own. For each: what does it do, how is it used, what does it depend on? If a consumer has to read the internals, the boundary is wrong.

**Working in existing codebases:**

- Read the current structure first and follow its patterns. Fix what the work actually touches; propose no unrelated refactoring.

## The Written Spec

When available, consult `sdlc-artifacts` for the shared contract. The spec template and self-review below remain usable without the tool.

Write the validated design to `sdlc/spec/YYYY-MM-DD-<slug>.md` using the **Spec Document Template** below. (User preferences for spec location override this default.)

**Commit ownership:** the main session owns all git staging and commits. The spec-writing skill and any delegated worker may write the file, but they must not stage or commit it. Before committing, the main session gathers any required human approval and confirms the exact artifact bytes being approved.

### Spec Document Template

```markdown
# Feature Specification: [Feature Name]

**Status:** draft
**Created:** YYYY-MM-DD
**Ticket:** <path to the sdlc/ticket/ file that grounds this run>

## Why / Context

The problem, who has it, and why now, as the spec adds to the ticket. 1-2
paragraphs. No solution yet.

## Approach

The approach chosen and why: the two or three ways considered, what each
traded off, which was picked, and why. This is the decision the whole spec
rests on.

## User Scenarios & Testing

### User Story 1 - [title] (Priority: P1)

As a [role], I want [capability], so that [benefit].

**Independent test:** [how this story is verified on its own]

**Acceptance scenarios:**
- **Given** [initial state], **When** [action], **Then** [expected outcome]

### Edge Cases

- [boundary / error / concurrency case] leads to [expected handling]

## Architecture

Components, how they fit, and data flow. Point at existing code with
`<repo>@<sha> <path>:<line>`; do not reproduce it.

## Decision Record

For every consequential choice, record the decision name, options considered,
selected option, authority/source, main trade-off, reversibility, and human
ruling. Keep settled decisions here. If there are no consequential choices to
record, write "No open decision-gate items; existing repository patterns and
ticket constraints govern."

- **D-001 - [decision area]:** [selected option]
  - Options: [A], [B], [C]
  - Authority/source: [ticket, policy, existing repository pattern, or human]
  - Trade-off and reversibility: [why this option; what would make it hard to change]
  - Human ruling: [approved option, rejected, delegated, or deferred with owner
    and explicit human acceptance of the uncertainty]

## Requirements

### Functional Requirements

- **FR-001:** System MUST [specific, testable capability]. (source: PR-001)
- **FR-002:** System MUST [...]. (source: PR-003)

### Key Entities *(include if the feature involves data)*

- **[Entity]:** [what it represents, key attributes, relationships]

## Non-Goals

Explicit out-of-scope items - what this change deliberately does NOT do.

## Success Criteria

### Measurable Outcomes

- **SC-001:** [measurable, technology-agnostic outcome]. (source: AC-001)
- **SC-002:** [...]. (source: invocation)   <!-- a run with no ticket -->

## Assumptions

Bounds and dependencies, each marked validated, invalidated, or deferred with
evidence or a validation plan. A human-accepted deferral includes its owner and
consequence.

## Open Questions

Unresolved `[NEEDS CLARIFICATION]` items pulled up here, or "none."
```

**Requirement format.** Given/When/Then acceptance scenarios are the default. For a pure system-behavior requirement with no user-facing flow, use EARS: `WHEN [trigger], THE SYSTEM SHALL [response]`. Every FR must be testable; every user story must be independently verifiable.

**Stable ids.** `FR-NNN` and `SC-NNN` are immutable once assigned - downstream artifacts (the plan) reference them by id for traceability. Never renumber; append new ids.

**Source tags.** Every `FR-NNN` and `SC-NNN` ends with a `(source: ...)` tag:

- Ticket: `(source: PR-NNN)` for an FR or `(source: AC-NNN)` for an SC.
- No ticket: `(source: invocation)` for a requirement the invoking human asked for.

An unsupported FR/SC is scope creep: cut it; do not invent a tag to make it pass.

**WHAT / WHY only.** State behavior, constraints, architecture, and the chosen approach - not step-by-step implementation (that belongs in `sdlc-plan`). Include technology choices approved or explicitly delegated by the human, and cite their Decision Record entries; established or mandated technology constraints are also allowed. Do not add unrelated libraries, function designs, code, or runbooks.

## Spec Self-Review

After writing the spec, look at it with fresh eyes:

1. **Placeholder scan:** Any "TBD", "TODO", or vague requirement? Fix it. Any unresolved question stays as an explicit `[NEEDS CLARIFICATION: ...]` marker, surfaced in Open Questions - never a silent guess.
2. **Template completeness:** Are all mandatory sections present (Why/Context, Approach, User Scenarios & Testing, Architecture, Decision Record, Requirements, Non-Goals, Success Criteria)? Does every consequential choice have a ruling, and does every FR have an `FR-NNN` id and every success criterion an `SC-NNN` id?
3. **Internal consistency:** Do any sections contradict each other? Do the requirements cover every user story's acceptance scenarios?
4. **WHAT-not-HOW check:** Any unmandated function names, procedural detail, or code leaked in? Move it to the plan. Preserve source citations and technology choices approved, delegated, or mandated by the ticket or repository.
5. **Scope check:** Is this focused enough for a single implementation plan, or does it need decomposition?
6. **Ambiguity check:** Could any requirement be read two ways? Pick one and make it explicit.
7. **Scope challenge (`sdlc-senior-engineer`):** For each requirement, ask whether it needs to exist at all (YAGNI); cut or justify speculative ones. Flag any new dependency `sdlc-senior-engineer`'s ladder would reject (reuse an existing helper, the stdlib, or an already-installed dependency before adding one). This removes scope only; it never removes a mandatory section.
8. **Check every source tag.** Every `FR-NNN` and `SC-NNN` must carry a `(source: ...)` tag in an accepted form. Check every cited ticket `PR-NNN`/`AC-NNN` exists. Every ticket `PR-NNN` should reach some `FR` and every `AC-NNN` some `SC` - an uncited id is a dropped requirement.

Fix any issues inline. No need to re-review - just fix and move on.

## User Review Gate

After the final edit and self-review, validate the spec with `sdlc-artifacts` when available. On a human-requested change, rerun self-review and any available validation before asking again. Report mismatches or an unavailable validator; do not claim a check ran when it did not.

After the self-review passes, verify every consequential choice has a settled Decision Record ruling and no load-bearing Open Question remains. A rejected option with no settled alternative, or a deferred choice without explicit human acceptance, an owner, validation plan, and consequence, blocks handoff. Then ask the user to review the written spec:

> "Spec written to `<path>`. Please review it before we write the implementation plan."

Wait for the response. On a requested change, first decide whether it changes a Decision Gate item. Consequential changes rerun step 5 and record a new human ruling. Wording-only or in-scope clarification is edited inline. Then rerun the self-review and obtain fresh approval before handoff.

## Handoff

Report the spec path. The main session runs `sdlc-review`, gathers human approval, stages, and commits the exact spec bytes. It may add machine and human decision receipts as defined by `sdlc-artifacts`. This skill invokes no next skill. A separate command or explicitly invoked orchestrator may sequence `sdlc-plan` after that committed approval.

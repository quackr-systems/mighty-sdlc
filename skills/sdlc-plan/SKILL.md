---
name: sdlc-plan
description: Use when an approved spec exists and you need a step-by-step implementation plan before writing code. Decomposes the spec into bite-sized TDD tasks with exact file paths, interfaces, and commands, written for an implementer who has never seen the codebase. Writes the plan to sdlc/plan/YYYY-MM-DD-<feature>.md. Triggers on "write the plan", "plan this out", or right after a spec is approved.
metadata:
  credits:
    project: superpowers
    skill: writing-plans
    author: Jesse Vincent
    license: MIT
    url: https://github.com/obra/superpowers
---

# sdlc-plan

## Overview

Decompose an approved spec into bite-sized TDD tasks. DRY. YAGNI. TDD.
Frequent commits.

The reader is `sdlc-implement`: an agent working one task at a time, **with the
repo checked out**, able to open any file at any revision. Write for that
reader. It needs the decisions it cannot derive - which files, which order,
what the neighboring tasks expose, the exact command and its expected output -
and nothing it can read for itself. Describing code that is already in the repo,
or restating the spec, adds length without adding a decision.

**Point at existing code; do not reproduce it.** Cite it as
`<repo>@<commit-sha> <full/path/from/repo/root>:<line>` - for example
`myapp@bacd881 src/service/extract.py:112-134`. The sha pins what you actually
read. Name the symbol alongside the citation when the line may drift.

**State each fact exactly once.** Every requirement, constraint, interface, and
rationale gets one home in the plan, and every later mention is a pointer to
that home (`see Task 3's Interfaces block`, `FR-004`). One home means one place
to correct when it changes.

**That rule reaches across the run's artifacts, not just within this one.** The
ticket owns the problem, the spec owns the requirements and the *why*; a plan
that re-tells either is a third copy of a story whose first copy is still being
edited. Point at the home instead: name the ticket's `PR-NNN` or the spec's
`FR-NNN`. One deliberate exception - **Global Constraints** in the header
below.

**A plan longer than the code it produces is a defect.** Length comes from
repeated code and restated rationale, never from more decisions.

**Announce at start:** "I'm using the sdlc-plan skill to create the
implementation plan."

**Save plans to:** `sdlc/plan/YYYY-MM-DD-<feature-name>.md`
- (User preferences for plan location override this default.)

## Scope Check

If the spec covers multiple independent subsystems, it should have been broken
into sub-project specs. If it wasn't, suggest separate plans - one per
subsystem. Each plan should produce working, testable software on its own.

## File Structure

Before defining tasks, map out which files will be created or modified and what
each one is responsible for. This is where decomposition decisions get locked
in.

- Design units with clear boundaries and well-defined interfaces. Each file
  should have one clear responsibility.
- Prefer smaller, focused files over large ones that do too much.
- Files that change together should live together. Split by responsibility, not
  by technical layer.
- In existing codebases, follow established patterns. If the codebase uses
  large files, don't unilaterally restructure - but if a file you're modifying
  has grown unwieldy, including a split in the plan is reasonable.

Each task should produce self-contained changes that make sense independently.

## Task Right-Sizing

A task is the smallest unit that carries its own test cycle and is worth a
fresh reviewer's gate. Fold setup, configuration, scaffolding, and
documentation steps into the task whose deliverable needs them; split only
where a reviewer could meaningfully reject one task while approving its
neighbor. Each task ends with an independently testable deliverable.

## Bite-Sized Task Granularity

**Each step is one action (2-5 minutes):**
- "Write the failing test" - step
- "Run it to make sure it fails" - step
- "Commit the failing test" - step
- "Implement the minimal code to make the test pass" - step
- "Run the tests and make sure they pass" - step
- "Commit the implementation" - step

## Plan Document Header

**Every plan MUST start with this header:**

```markdown
# [Feature Name] Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use sdlc-implement to implement
> this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Ticket:** <path to the sdlc/ticket/ file that grounds this run>

**Goal:** [One sentence describing what this builds - the approach, not a
re-telling of the problem, whose home is the ticket and the spec. Keep the
sentence self-contained: an implementer reads only this file, so a bare
`PR-NNN`/`FR-NNN` is a dangling pointer to it. Add the id after the sentence,
as a cross-reference for a reviewer who can open both.]

**Architecture:** [2-3 sentences about approach]

**Tech Stack:** [Key technologies/libraries]

## Global Constraints

[The spec's project-wide requirements - version floors, dependency limits,
naming/copy/platform rules - one line each, with exact values. Every task's
requirements include the applicable lines from this section.]

---
```

**Global Constraints is a verbatim copy on purpose.** It is the one place the
state-each-fact-once rule is deliberately broken, so do not "fix" it into a
pointer to the spec. `sdlc-implement` hands each task's implementer the plan
path and a task number and nothing else - the implementer never reads the spec,
so a constraint that lives only there is invisible to it. Copy the exact
values. Because the implementer reads only its task, include that task's
executable constraints and exact check commands in the task itself; a
Global-Constraints pointer alone cannot replace task requirements. Everything
the implementer does *not* need to execute - the problem statement, rationale,
alternatives considered - stays a pointer.

## Task Structure

````markdown
### Task N: [Component Name]

**Files:**
- Create: `exact/path/to/file.py`
- Modify: `exact/path/to/existing.py:123-145`
- Test: `tests/exact/path/to/test.py`

**Interfaces:**
- Consumes: [what this task uses from earlier tasks - exact signatures]
- Produces: [what later tasks rely on - exact function names, parameter and
  return types. A task's implementer sees only their own task; this block is
  how they learn the names and types neighboring tasks use.]

- [ ] **Step 1: Write the failing test**

```python
def test_specific_behavior():
    result = function(input)
    assert result == expected
```

- [ ] **Step 2: Run test to verify it fails**

Run: `pytest tests/path/test.py::test_name -v`
Expected: FAIL with "function not defined"

- [ ] **Step 3: Commit the failing test**

```bash
git add tests/path/test.py
git commit -m "test: add failing test for specific behavior"
```

- [ ] **Step 4: Write minimal implementation**

```python
def function(input):
    return expected
```

- [ ] **Step 5: Run test to verify it passes**

Run: `pytest tests/path/test.py::test_name -v`
Expected: PASS

- [ ] **Step 6: Commit the implementation**

```bash
git add src/path/file.py
git commit -m "feat: add specific feature"
```
````

## No Placeholders

A step must decide what happens. These are **plan failures** - never write
them:
- "TBD", "TODO", "implement later", "fill in details"
- "Add appropriate error handling" / "add validation" / "handle edge cases" -
  name the case and the behavior
- "Write tests for the above" - name the assertions
- Steps that leave the implementer to guess which file or which symbol
- References to types, functions, or methods no task defines

## How much code to write

Show code where the exact text is the decision and getting it wrong is silent:
a signature other tasks call, the assertion under test, a config value, a
regex, a migration. Elsewhere name the file and the change and let the
implementer write it.

Never restate another task's code. Name the task and the interface it produces -
the **Interfaces** block exists so a task can be implemented without reading its
neighbors. Repeating code makes the plan the second copy of the implementation,
and the copy goes stale the moment review changes the first.

## Remember

- The reader has the repo checked out - cite `<repo>@<sha> <path>:<line>`,
  never a copy
- Each fact stated once, everything else a pointer to it
- Exact file paths always
- Exact commands with expected output
- DRY, YAGNI, TDD, frequent commits

## Self-Review

After writing the complete plan, look at the spec with fresh eyes and check the
plan against it. This is a checklist you run yourself.

**1. Spec coverage:** Skim each spec requirement. Can you point to a task
implementing it? List gaps.

**2. Placeholder scan:** Search for the red flags in "No Placeholders" above.
Fix them.

**3. Type consistency:** Do the types, method signatures, and property names
used in later tasks match what earlier tasks defined? A function called
`clearLayers()` in Task 3 but `clearFullLayers()` in Task 7 is a bug.

**4. Scope challenge (`sdlc-senior-engineer`):** For each task, ask whether it
needs to exist at all (YAGNI); fold away or justify speculative tasks. Flag any
new dependency `sdlc-senior-engineer`'s ladder would reject (reuse an existing
helper, the stdlib, or an already-installed dependency first). This removes
scope only; it never removes a required task or the plan header.

**5. Volume:** Estimate the lines of code the plan produces and compare with the
plan's own length. If the plan is longer, find the cause - repeated code,
restated spec rationale, prose explaining a decision the step already states -
and cut it. Cut text, never tasks or requirements. Prefer a fix that removes or
simplifies over one that adds.

If you find issues, fix them inline. No need to re-review - just fix and move
on. If you find a spec requirement with no task, add the task.

## Execution Handoff

After saving the plan:

> "Plan complete and saved to `sdlc/plan/<filename>.md`. Ready to execute?"

**Commit ownership:** the artifact is the caller's to commit. Write the file;
do not run `git commit`.

- **REQUIRED SUB-SKILL:** Use `sdlc-implement`
- Fresh implementer unit per task + two-stage review, with a durable on-disk
  progress ledger for resume/handoff

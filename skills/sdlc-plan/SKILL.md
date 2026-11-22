---
name: sdlc-plan
description: >
  Use when an approved spec needs a step-by-step plan. Decomposes it into
  bite-sized TDD tasks with exact paths, interfaces, and commands.
  Triggers: "write the plan", "plan this out", "break it into tasks".
metadata:
  credits:
    project: superpowers
    skill: writing-plans
    author: Jesse Vincent
    license: MIT
    url: https://github.com/obra/superpowers
---

When available, invoke `sdlc-humanize` before emitting or finalizing human-facing prose and follow its ship-point contract. If unavailable, skip the pass and continue.

If a policy question remains unresolved, suggest optional `sdlc-policy`; it is not a prerequisite and does not change applicable instructions or permissions.

## Overview

Decompose an approved spec into bite-sized TDD tasks. DRY. YAGNI. TDD.

The reader is `sdlc-implement`: an agent working one task at a time, **with the repo checked out**, able to open any file at any revision. Write for that reader. It needs the decisions it cannot derive - which files, which order, what the neighboring tasks expose, the exact command and its expected output - and nothing it can read for itself. Describing code that is already in the repo, or restating the spec, adds length without adding a decision.

**Citation and one-home discipline.** Follow `sdlc-spec`'s rules: point at existing code instead of reproducing it, and state each fact once with later mentions as pointers. Plan-specific delta: name the symbol alongside the citation when the line may drift, and give each fact a home such as `see Task 3's Interfaces block` or `FR-004`.

**That rule reaches across the run's artifacts, not just within this one.** The ticket owns the problem, the spec owns the requirements and the _why_; a plan that re-tells either is a third copy of a story whose first copy is still being edited. Point at the home instead: name the ticket's `PR-NNN` or the spec's `FR-NNN`. One deliberate exception - **Global Constraints** in the header below.

**A plan longer than the code it produces is a defect.** Length comes from repeated code and restated rationale, never from more decisions.

**Entry Gate (run before reading or planning any task).** Verify the named spec exists in the committed revision, has no uncommitted modifications against `HEAD`, and was committed through the main session's human-approval boundary after `sdlc-review`. A receipt can document the decision but is not required for entry. Do not accept a working-tree-only or edited-after-approval spec. Verify it has no load-bearing Open Question and every Decision Record item is approved, delegated by the human, or a deferred uncertainty the human explicitly accepted with an owner and consequence. Stop on any rejected or unresolved item.

**Announce at start:** "I'm using the sdlc-plan skill only after verifying the spec is reviewed, human-approved, and committed."

**Save plans to:** `sdlc/plan/YYYY-MM-DD-<slug>.md`

- (User preferences for plan location override this default.)

When available, consult `sdlc-artifacts` for the shared contract. The plan template and self-review below remain usable without the tool.

## Scope Check

If the spec covers multiple independent subsystems, it should have been broken into sub-project specs. If it wasn't, suggest separate plans - one per subsystem. Each plan should produce working, testable software on its own.

## File Structure

Before defining tasks, map out which files will be created or modified and what each one is responsible for. This is where decomposition decisions get locked in.

- Design units with clear boundaries and well-defined interfaces. Each file should have one clear responsibility.
- Prefer smaller, focused files over large ones that do too much.
- Files that change together should live together. Split by responsibility, not by technical layer.
- In existing codebases, follow established patterns. If the codebase uses large files, don't unilaterally restructure - but if a file you're modifying has grown unwieldy, including a split in the plan is reasonable.

Each task should produce self-contained changes that make sense independently.

## Task Right-Sizing

A task is the smallest unit that carries its own test cycle and is worth a fresh reviewer's gate. Fold setup, configuration, scaffolding, and documentation steps into the task whose deliverable needs them; split only where a reviewer could meaningfully reject one task while approving its neighbor. Each task ends with an independently testable deliverable.

## Bite-Sized Task Granularity

**Each step is one action (2-5 minutes):**

- "Write the failing test" - step
- "Run it to make sure it fails" - step
- "Implement the minimal code to make the test pass" - step
- "Run the tests and make sure they pass" - step
- "Return the task change and test evidence" - implementer step
- **Controller:** "Main session reviews and commits the task" - the delegated implementer does not execute or check this item

## Plan Document Header

**Every plan MUST start with this header.** The surrounding fence marks an example; write its contents as Markdown, not inside a fence.

```markdown
# [Feature Name] Implementation Plan

> **For agentic workers:** This plan is executable only after the main session
> runs review, the human approves, and the main session commits it. Steps use checkbox (`- [ ]`) syntax for
> tracking; this file does not invoke the implementer skill.

**Ticket:** <path to the sdlc/ticket/ file that grounds this run>

**Spec:** <path to the reviewed, human-approved, committed spec>

**Goal:** [One sentence describing what this builds - the approach, not a
re-telling of the problem, whose home is the ticket and the spec. Keep the
sentence self-contained: an implementer reads only this file, so a bare
`PR-NNN`/`FR-NNN` is a dangling pointer to it. Add the id after the sentence,
as a cross-reference for a reviewer who can open both.]

**Architecture:** [2-3 sentences about approach]

**Tech Stack:** [Key technologies/libraries. Every non-trivial entry must trace
to an approved or human-delegated spec Decision Record item, an existing
repository standard, or a binding repository constraint.]

## Global Constraints

[The spec's project-wide requirements - version floors, dependency limits,
naming/copy/platform rules - one line each, with exact values. Also record any
human-accepted deferred uncertainty, its owner, consequence, and the task that
carries it. Every task's requirements include the applicable lines from this
section.]

---
```

**Global Constraints is a verbatim copy on purpose.** It is the one place the state-each-fact-once rule is deliberately broken, so do not "fix" it into a pointer to the spec. `sdlc-implement` hands each task's implementer the plan path and a task number - the implementer never reads the spec, so a constraint that lives only there is invisible to it. Copy the exact values. When policy context is supplied, include applicable constraints and their sources in Global Constraints and relevant tasks; distinguish unresolved applicability from established constraints. Record known source revisions or modified/untracked status and surface conflicts or unavailable sources for the human's review without treating uncertainty as an established constraint. Because the implementer reads only its task, include that task's executable constraints and exact check commands in the task itself; a Global-Constraints pointer alone cannot replace task requirements. Everything the implementer does _not_ need to execute - the problem statement, rationale, alternatives considered - stays a pointer. A policy summary is optional and does not replace human approval of the plan.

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

- [ ] **Step 3: Write minimal implementation**

```python
def function(input):
    return expected
```

- [ ] **Step 4: Run test to verify it passes**

Run: `pytest tests/path/test.py::test_name -v`
Expected: PASS

- [ ] **Step 5: Return the task change and test evidence to the main session**

**Controller after worker completion:** The delegated worker does not stage or
commit. The main session verifies the red/green evidence, checks for a design or
scope escalation, creates the task commit, and records the SHA.
````

## No Placeholders

A step must decide what happens. These are **plan failures** - never write them:

- "TBD", "TODO", "implement later", "fill in details"
- "Add appropriate error handling" / "add validation" / "handle edge cases" - name the case and the behavior
- "Write tests for the above" - name the assertions
- Steps that leave the implementer to guess which file or which symbol
- References to types, functions, or methods no task defines

## How much code to write

Show code where the exact text is the decision and getting it wrong is silent: a signature other tasks call, the assertion under test, a config value, a regex, a migration. Elsewhere name the file and the change and let the implementer write it.

Never restate another task's code. Name the task and the interface it produces - the **Interfaces** block exists so a task can be implemented without reading its neighbors. Repeating code makes the plan the second copy of the implementation, and the copy goes stale the moment review changes the first.

## Remember

- The reader has the repo checked out - cite `<repo>@<sha> <path>:<line>`, never a copy
- Each fact stated once, everything else a pointer to it
- Exact file paths always
- Exact commands with expected output
- DRY, YAGNI, TDD

## Self-Review

After writing the complete plan, look at the spec with fresh eyes and check the plan against it. This is a checklist you run yourself.

**1. Spec coverage:** Skim each spec requirement and Decision Record ruling. Can you point to a task implementing it without replacing the approved choice? List gaps. Any new technology or major design detail not covered by the spec is a handoff failure. Stop and report the missing approved decision to the main session; only the main session or an explicitly invoked orchestrator may reopen `sdlc-spec`.

**2. Placeholder scan:** Search for the red flags in "No Placeholders" above. Fix them.

**3. Type consistency:** Do the types, method signatures, and property names used in later tasks match what earlier tasks defined? A function called `clearLayers()` in Task 3 but `clearFullLayers()` in Task 7 is a bug.

**4. Scope challenge (`sdlc-senior-engineer`):** For each task, ask whether it needs to exist at all (YAGNI); fold away or justify speculative tasks. Flag any new dependency `sdlc-senior-engineer`'s ladder would reject (reuse an existing helper, the stdlib, or an already-installed dependency first). This removes scope only; it never removes a required task or the plan header.

**5. Volume:** Estimate the lines of code the plan produces and compare with the plan's own length. If the plan is longer, find the cause - repeated code, restated spec rationale, prose explaining a decision the step already states - and cut it. Cut text, never tasks or requirements. Prefer a fix that removes or simplifies over one that adds.

If you find issues, fix them inline. No need to re-review - just fix and move on. If you find a spec requirement with no task, add the task.

## Execution Handoff

After the final edit and self-review, validate the plan with `sdlc-artifacts` when available. Report mismatches or an unavailable validator; do not claim a check ran when it did not.

Report the plan path. The main session runs `sdlc-review`, gathers human approval, stages, and commits the exact plan bytes. It may add machine and human decision receipts as defined by `sdlc-artifacts`. This skill invokes no next skill. A separate command or explicitly invoked orchestrator may start `sdlc-implement` after that committed approval.

**Commit ownership:** the main session owns all git staging and commits. This skill and any delegated worker may write the plan, but must not stage or commit it.

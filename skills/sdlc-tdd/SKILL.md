---
name: sdlc-tdd
description: 'Use when writing or changing testable code after the request settles what to build. Enforces red-green-refactor: failing test first, minimal code, then refactor. Triggers: "write the tests", "red-green-refactor", "TDD".'
metadata:
  credits:
    project: superpowers
    skill: test-driven-development
    author: Jesse Vincent
    license: MIT
    url: https://github.com/obra/superpowers
---

When available, invoke `sdlc-humanize` before emitting or finalizing human-facing prose and follow its ship-point contract. If unavailable, skip the pass and continue.

If a policy question remains unresolved, suggest optional `sdlc-policy`; it is not a prerequisite and does not change applicable instructions or permissions.

**This skill is used by the agent that loads it.** The conversation, artifacts, and human decisions are already there.

## Overview

Write the test first. Watch it fail. Write minimal code to pass.

**Core principle:** If you didn't watch the test fail, you don't know if it tests the right thing.

Use the ticket's acceptance criteria (`AC-NNN`) when available. A ticket is strongly recommended but not required: otherwise test behavior grounded in the human's request, plan, or other source, without inventing criterion IDs.

## The Iron Law

```
NO PRODUCTION CODE WITHOUT A FAILING TEST FIRST
```

If code predates the test, preserve existing and unowned work. Do not delete, reset, or discard it without explicit authorization. If a valid RED cannot be demonstrated safely, report the missing evidence and ask for direction; do not claim a test-first cycle occurred.

## Red-Green-Refactor

### RED - Write the Failing Test

Write one minimal test for one grounded behavior.

Requirements:

- One behavior per test
- Clear name that describes the behavior
- Real code (no mocks unless unavoidable)
- Trace it to a real ticket criterion when available; otherwise identify the behavior and its actual source without inventing an ID

### Verify RED - Watch It Fail (Mandatory)

Run the test and confirm:

- It fails (not errors)
- The failure is the expected one (missing feature, not a typo)
- The failure message matches what you'd say in one sentence

Test passes? You're testing existing behavior - fix the test. Test errors? Fix the error, re-run until it fails for the right reason.

### GREEN - Minimal Code

Write the simplest code that passes. Don't add features, refactor other code, or "improve" beyond the test.

### Verify GREEN - Watch It Pass (Mandatory)

Run the new test and the surrounding suite. Confirm:

- The new test passes
- Other tests still pass
- Output is pristine (no new warnings or errors)

Test fails? Fix the code, not the test (unless the test itself is wrong). Other tests fail? Fix them now.

### REFACTOR - Clean Up, Still Green

Only after green: remove duplication, improve names, extract helpers. Keep the suite green. Don't add behavior here.

Then take the next acceptance criterion and repeat.

## Requirements Coverage

When a ticket exists, check that each applicable `AC-NNN` has a named test and that extras are justified. Otherwise check coverage of the grounded behaviors. Report untested behavior and missing evidence instead of inventing coverage.

## Rationalizations (All Rejected, Every Time)

| Excuse | Reality |
| --- | --- |
| "Too simple to test" | Simple code breaks. The test takes 30 seconds. |
| "I'll test after" | Tests passing immediately prove nothing. |
| "Already manually tested" | Ad-hoc is not systematic. No record, can't re-run. |
| "Existing code proves RED" | A passing test does not demonstrate a prior failure. Preserve the code and report the evidence gap. |
| "Need to explore first" | Exploration is not RED evidence; preserve work unless its removal is authorized. |
| "Hard to test" | The design is too coupled. Simplify the interface, or inject dependencies. |

## Verification Checklist

Before handing the diff to `sdlc-verify`:

- [ ] Every new behavior has a test
- [ ] Each test was watched fail for the expected reason before implementation
- [ ] Minimal code was written to pass each test
- [ ] Full suite passes, output pristine
- [ ] Every applicable ticket `AC-NNN`, or other grounded behavior when no ticket exists, has a test

Can't check all boxes? Report which evidence is missing. Preserve existing work and do not claim full TDD compliance.

---
name: sdlc-tdd
description: >
  Use when writing or changing testable code after the ticket settles what to
  build. Enforces red-green-refactor: failing test first, minimal code, then
  refactor. Triggers: "write the tests", "red-green-refactor", "TDD".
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

## Overview

Write the test first. Watch it fail. Write minimal code to pass.

**Core principle:** If you didn't watch the test fail, you don't know if it tests the right thing.

This skill is the implementation discipline of the build phase. The ticket's acceptance criteria (`AC-NNN`) define what must be proven; the tests are how they get proven before `/verify` ever runs.

## The Iron Law

```
NO PRODUCTION CODE WITHOUT A FAILING TEST FIRST
```

Write code before the test? Delete it. Start over. No exceptions:

- Don't keep it as "reference"
- Don't "adapt" it while writing tests
- Don't look at it
- Delete means delete

Implement fresh from tests. Period.

## Red-Green-Refactor

### RED - Write the failing test

Write one minimal test for one behavior from the ticket.

Requirements:

- One behavior per test
- Clear name that describes the behavior
- Real code (no mocks unless unavoidable)
- Trace it to a ticket criterion: the test name or a comment names the `AC-NNN` it covers, so coverage is auditable at review time

### Verify RED - Watch it fail (mandatory)

Run the test and confirm:

- It fails (not errors)
- The failure is the expected one (missing feature, not a typo)
- The failure message matches what you'd say in one sentence

Test passes? You're testing existing behavior - fix the test. Test errors? Fix the error, re-run until it fails for the right reason.

### GREEN - Minimal code

Write the simplest code that passes. Don't add features, refactor other code, or "improve" beyond the test.

### Verify GREEN - Watch it pass (mandatory)

Run the new test and the surrounding suite. Confirm:

- The new test passes
- Other tests still pass
- Output is pristine (no new warnings or errors)

Test fails? Fix the code, not the test (unless the test itself is wrong). Other tests fail? Fix them now.

### REFACTOR - Clean up, still green

Only after green: remove duplication, improve names, extract helpers. Keep the suite green. Don't add behavior here.

Then take the next acceptance criterion and repeat.

## Ticket coverage

Before declaring the build complete, every `AC-NNN` in the ticket's section 4 has at least one named test, and every test traces to an `AC-NNN` or is an explicitly justified extra (edge case, regression guard). A criterion with no test is not built - say so in the run report instead of fudging it.

## Rationalizations (all rejected, every time)

| Excuse | Reality |
| --- | --- |
| "Too simple to test" | Simple code breaks. The test takes 30 seconds. |
| "I'll test after" | Tests passing immediately prove nothing. |
| "Already manually tested" | Ad-hoc is not systematic. No record, can't re-run. |
| "Deleting my code is wasteful" | Sunk cost. Unverified code is debt. |
| "Keep it as reference" | You'll adapt it. That's testing after. Delete means delete. |
| "Need to explore first" | Fine. Throw away the exploration, then TDD. |
| "Hard to test" | The design is too coupled. Simplify the interface, or inject dependencies. |

## Verification checklist

Before handing the diff to `/verify`:

- [ ] Every new behavior has a test
- [ ] Each test was watched fail for the expected reason before implementation
- [ ] Minimal code was written to pass each test
- [ ] Full suite passes, output pristine
- [ ] Every ticket `AC-NNN` has at least one test; traceability visible in test names

Can't check all boxes? You skipped TDD. Delete the untested code and start over from the failing test.

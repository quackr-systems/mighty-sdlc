---
description: Verify a built change: run the checks, review the diff, report a verdict
argument-hint: "[branch or PR]"
---
Invoke the `sdlc-verify` skill and follow it. The change to verify, if any: $ARGUMENTS

Phase: Test/Deploy. Runs the test suite, reviews the diff against the plan and
its acceptance criteria, and reports a verdict. A passing verdict makes the
change ready to merge.

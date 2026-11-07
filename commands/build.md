---
description: Build an approved ticket: spec, plan, then code
argument-hint: "[ticket ref]"
---
The ticket to build, if any: $ARGUMENTS

One ticket, one branch, one PR. Run these in order:

1. `sdlc-spec` - write the implementation spec (`sdlc/spec/YYYY-MM-DD-<slug>-design.md`)
   from the ticket. Then run `sdlc-review` on the spec (loop mode, drive to
   APPROVED). Human approval.
2. `sdlc-plan` - write the step-by-step TDD plan (`sdlc/plan/YYYY-MM-DD-<slug>.md`)
   from the approved spec. Then run `sdlc-review` on the plan (loop mode, drive
   to APPROVED). Human approval.
3. `sdlc-implement` - execute the approved plan task-by-task in a
   `sdlc-worktree` worktree, TDD with a review gate per task.

Nothing is coded until both the spec and the plan are approved. Hand the
finished branch to `/verify`.
---
description: "Execute a plan or clear task in the main session"
argument-hint: "[plan, request, or source]"
---

Invoke the `sdlc-implement` skill and follow it. The work to implement, if any: $ARGUMENTS

Phase: Implement. A reviewed, human-approved plan is strongly recommended, but the human can supply a direct task or another clear source. Work runs in a `sdlc-worktree` worktree with task reviews and TDD when selected, and records progress in an on-disk ledger. The main session owns any authorized staging and commits; report missing reviews, decisions, or evidence, and the human chooses subsequent verification and handoff.

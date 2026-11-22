---
name: sdlc-worktree
description: >
  Use when starting build work. Ensures one ticket, one branch, one worktree,
  one PR, with a clean test baseline.
  Triggers: "set up a worktree", "isolate this branch", "start the build".
metadata:
  credits:
    project: superpowers
    skill: using-git-worktrees
    author: Jesse Vincent
    license: MIT
    url: https://github.com/obra/superpowers
---

When available, invoke `sdlc-humanize` before emitting or finalizing human-facing prose and follow its ship-point contract. If unavailable, skip the pass and continue.

If a policy question remains unresolved, suggest optional `sdlc-policy`; it is not a prerequisite and does not change applicable instructions or permissions.

## Overview

Build work happens in an isolated workspace, never directly on the user's current checkout. Pipeline contract: **one ticket = one branch = one worktree = one PR.**

Announce at start: "Setting up an isolated worktree for this ticket."

## Step 0: Detect existing isolation

Check before creating anything:

```bash
GIT_DIR=$(git rev-parse --git-dir 2>/dev/null)
[ -n "$GIT_DIR" ] && GIT_DIR=$(cd "$GIT_DIR" && pwd -P)
GIT_COMMON=$(git rev-parse --git-common-dir 2>/dev/null)
[ -n "$GIT_COMMON" ] && GIT_COMMON=$(cd "$GIT_COMMON" && pwd -P)
BRANCH=$(git branch --show-current 2>/dev/null)
```

- `GIT_DIR != GIT_COMMON` (and not a submodule - check `git rev-parse --show-superproject-working-tree`): already in a linked worktree. Reuse it if it matches this ticket's branch; otherwise stop and report - do not nest worktrees.
- `GIT_DIR == GIT_COMMON`: normal checkout, continue to Step 1.
- Not a git repo at all: report the blocker and stop. Do not `git init` on the user's folder without asking.

## Step 1: Branch naming

- Name: `sdlc-<ticket-slug>` where the ticket slug comes from the ticket filename (e.g. `sdlc-ticket-2026-11-01-claims-status`).
- Allowed characters: `[A-Za-z0-9._-]` only. **No `/` in branch names.**
- If the branch already exists, ask: resume it (check out its worktree) or pick a fresh suffix. Never silently force-push or delete.

## Step 2: Create the worktree

Preferred location: `<repo-root>/.worktrees/<branch>`.

If `.worktrees/` exists in the repo, use it. If it doesn't exist, create it and make sure it's ignored:

```bash
LOCATION=".worktrees"
git check-ignore -q "$LOCATION" || echo "$LOCATION/" >> .gitignore
```

The `.gitignore` edit is idempotent: check for the exact entry first, append one line only if absent, preserve the trailing newline, never reorder or rewrite existing entries. If you had to add the entry, commit that `.gitignore` change on its own first so the worktree contents are never tracked.

```bash
git worktree add -b "$BRANCH" "$REPO_ROOT/$LOCATION/$BRANCH"
cd "$REPO_ROOT/$LOCATION/$BRANCH"
```

Permission error on create: report the blocker and stop. Do not fall back to working in place without explicit user confirmation.

## Step 3: Clean baseline

Before writing any code, run the project's test suite once (project-appropriate command: `npm test`, `pytest`, `cargo test`, ...). Report what actually ran:

- **Green baseline:** report "baseline passing (N tests)" and proceed.
- **Red baseline:** report the failures and stop for direction - you cannot tell new bugs from old ones without a clean baseline.
- **No test setup:** report that explicitly; do not pretend a baseline passed.

## Report

```
Worktree ready at <full path> on branch <branch>
Baseline: <passing (N tests) | failing (reported) | no test setup>
Ready to implement <ticket>.
```

## Red flags

- Creating a worktree inside an existing worktree
- Working on the user's active branch "because it's faster"
- Skipping `git check-ignore` for a project-local worktree (contents get tracked and pollute `git status`)
- Proceeding past a failing baseline
- Reusing another ticket's worktree or branch

## Cleanup

Cleanup is not this skill's job - the PR phase owns merge and worktree removal. If a run is abandoned, say so in the run report so the branch and worktree are left as an explicit, findable state (named, branch, path), not silently.

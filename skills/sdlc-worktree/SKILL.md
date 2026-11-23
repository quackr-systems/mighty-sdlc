---
name: sdlc-worktree
description: >
  Use when starting build work. Ensures one work unit, one branch, one worktree,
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

Build work normally happens in an isolated workspace, not directly on the user's current checkout. Prefer one work unit, branch, worktree, and PR. A ticket is strongly recommended but not required; the human's task or plan can define the work unit.

Announce at start: "Setting up an isolated worktree for this work."

## Step 0: Detect existing isolation

Check before creating anything:

```bash
GIT_DIR=$(git rev-parse --git-dir 2>/dev/null)
[ -n "$GIT_DIR" ] && GIT_DIR=$(cd "$GIT_DIR" && pwd -P)
GIT_COMMON=$(git rev-parse --git-common-dir 2>/dev/null)
[ -n "$GIT_COMMON" ] && GIT_COMMON=$(cd "$GIT_COMMON" && pwd -P)
CURRENT_BRANCH=$(git branch --show-current 2>/dev/null)
REPO_ROOT=$(git rev-parse --show-toplevel 2>/dev/null)
```

- `GIT_DIR != GIT_COMMON` (and not a submodule - check `git rev-parse --show-superproject-working-tree`): already in a linked worktree. If `CURRENT_BRANCH` matches this work unit's branch, reuse it: record its path and branch as reused, skip Steps 1 and 2, perform Source Verification below, then go directly to Step 3. Otherwise stop and report - do not nest worktrees.
- `GIT_DIR == GIT_COMMON`: normal checkout, continue to Step 1.
- Not a git repo at all: report the blocker and stop. Do not `git init` on the user's folder without asking.

## Source Verification

For every route, identify the actual selected task source, its bytes and mode, and its staged, unstaged, untracked, or ignored state before switching worktrees. Once the destination is available, compare it with that source before Step 3; a different worktree may contain different or missing bytes. If the selected file's bytes or mode differ or it is absent in the destination, ask the human before copying the exact source; preserve the original and its index state, and never stash, stage, commit, or overwrite unrelated work. If copying is declined or cannot be done without overwriting existing work, stop and ask for another source. After any copy, verify the destination bytes and mode match the selected source. Pass the destination path, source status, and created or reused resource evidence to the executor; report that evidence to the main session if there is no ledger. A direct task supplied as text remains the source; do not invent a file for it.

For a requested resume, locate the matching run ledger before switching, including in the original checkout's `sdlc/state/`. Identify any unfinished staged, unstaged, or untracked work recorded by that run. Preserve and verify the ledger and unfinished work across the worktree boundary using the same no-overwrite and authorization rules as the task source, including staged state where applicable; obtain explicit staging authorization before recreating index entries. If any required bytes or index state cannot be located, attributed, or preserved safely, report the gap and ask for direction; do not silently start a new run or continue from incomplete work.

## Step 1: Branch naming

- Name: `sdlc-<work-slug>`, derived from the ticket filename when available, otherwise the plan or task, or use the human's chosen name.
- Allowed characters: `[A-Za-z0-9._-]` only. **No `/` in branch names.**
- If the branch already exists, ask: resume it or pick a fresh suffix. If the human chooses an existing worktree for that branch, record its path and branch as reused, perform Source Verification before switching to it, skip Step 2, then go directly to Step 3. If the branch has no worktree, continue to Step 2. Never silently force-push or delete.

Before Step 2, identify the source and any resume ledger as described in Source Verification, and assign `BRANCH` to the chosen name, not `CURRENT_BRANCH`. For example, replace the placeholder in `BRANCH='sdlc-<work-slug>'` with the actual name; validate it with `git check-ref-format --branch "$BRANCH"` and the character rule above.

## Step 2: Create the worktree

Preferred location: `<repo-root>/.worktrees/<branch>`.

Before creating a project-local worktree, verify the location is ignored:

```bash
LOCATION=".worktrees"
git -C "$REPO_ROOT" check-ignore -q "$LOCATION/"
```

If it is not ignored, report the issue and ask before changing ignore rules; never silently edit or commit `.gitignore`. Honor applicable location instructions and do not overwrite existing work.

```bash
git worktree add -b "$BRANCH" "$REPO_ROOT/$LOCATION/$BRANCH"
cd "$REPO_ROOT/$LOCATION/$BRANCH"
```

That command is for a new branch. If the human chose to resume an existing branch with no worktree, use `git worktree add "$REPO_ROOT/$LOCATION/$BRANCH" "$BRANCH"` without `-b`, then switch to it. Never overwrite an occupied location.

After the destination exists, complete Source Verification before Step 3.

Record the exact worktree path and local branch created by this run, and whether each was created or reused. Pass that evidence to `sdlc-implement` for its run ledger; if there is no ledger, report it to the main session. Do not claim ownership of a reused resource.

Permission error on create: report the blocker and stop. Do not fall back to working in place without explicit user confirmation.

## Step 3: Clean baseline

Before writing any code, check for a matching execution ledger and distinguish a new run from a resume. On resume, use the recorded original baseline and follow `sdlc-implement`'s resume procedure; unfinished task changes may intentionally fail tests and are not a new baseline. If the original baseline is missing or cannot be identified, report the missing evidence and ask for direction. Do not overwrite the ledger or label current failures as pre-existing baseline failures.

For a new run, run the project's test suite once (project-appropriate command: `npm test`, `pytest`, `cargo test`, ...). Record and report what actually ran:

- **Green baseline:** report "baseline passing (N tests)" and proceed.
- **Red baseline:** report the failures and stop for direction - you cannot tell new bugs from old ones without a clean baseline.
- **No test setup:** report that explicitly; do not pretend a baseline passed.

## Report

```
Worktree ready at <full path> on branch <branch>
Baseline: <passing (N tests) | failing (reported) | no test setup>
Ready to implement <work unit>.
```

## Red flags

- Creating a worktree inside an existing worktree
- Working on the user's active branch "because it's faster"
- Skipping `git check-ignore` for a project-local worktree (contents get tracked and pollute `git status`)
- Proceeding past a failing baseline
- Reusing another work unit's worktree or branch

## Cleanup

Cleanup is not this skill's job - the PR phase owns merge and worktree removal. If a run is abandoned, say so in the run report so the branch and worktree are left as an explicit, findable state (named, branch, path), not silently.

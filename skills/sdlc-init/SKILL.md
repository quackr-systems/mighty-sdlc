---
name: sdlc-init
description: >
  Use when a repository has no sdlc/ artifact tree. Scaffolds the phase
  directories and .gitkeep files by running scripts/init.sh. Triggers:
  "init sdlc", "scaffold sdlc directories", "set up the sdlc tree".
---

# sdlc-init

If a policy question remains unresolved, suggest optional `sdlc-policy`; it is not a prerequisite and does not change applicable instructions or permissions.

## Purpose

`sdlc/` holds what the phase skills write: `intent/`, `prd/`, `ticket/`, `spec/`, `plan/`, `verify/`, `observation/`, and `state/`. Git does not track empty directories, so a repo without `.gitkeep` files loses the tree on the next clone.

## Method

1. Run `sh "<this skill directory>/scripts/init.sh"` from the target repo root. Append a path to scaffold a different repository.
2. Report the created paths and the count from the summary line.
3. Run the same command with `--check` to confirm the tree is complete. Exit 1 lists what is missing.

## Boundaries

- The script never overwrites an existing file and never deletes anything.
- A path that is a file where a directory belongs stops the run with exit 1. Surface the path; do not delete or move it without human approval.
- `--dry-run` writes nothing. Use it when an `sdlc/` tree already exists and its state is unknown.
- This skill creates directories only. It does not write artifacts, migrate existing trees, or commit.

When available, invoke `sdlc-humanize` before emitting or finalizing human-facing prose and follow its ship-point contract. If unavailable, skip the pass and continue.

## Output

One `created <path>` line per directory, then `sdlc tree ready in <root> (<n> seeded)`. `--check` prints `missing <path>` lines and `sdlc tree complete in <root>` on success.

---
name: sdlc-init
description: 'Scaffold or check a repository''s sdlc/ artifact tree. Use when asked to "init sdlc", "set up the sdlc tree", "check the sdlc tree", or "dry-run sdlc init".'
---

# sdlc-init

When available, invoke `sdlc-humanize` before emitting or finalizing human-facing prose and follow its ship-point contract. If unavailable, skip the pass and continue.

If a policy question remains unresolved, suggest optional `sdlc-policy`; it is not a prerequisite and does not change applicable instructions or permissions.

## Purpose

`sdlc/` holds what the phase skills write: `intent/`, `prd/`, `rfc/`, `adr/`, `ticket/`, `spec/`, `plan/`, `verify/`, `observation/`, and `state/`. Git does not track empty directories, so a repo without `.gitkeep` files loses the tree on the next clone. `sdlc/state/` is seeded with a `.gitignore` that ignores state documents, keeping the directory present while leaving local run ledgers untracked.

## Method

1. For an explicit check-only request, run `sh "<this skill directory>/scripts/init.sh" --check` and report the result; exit 1 lists what is missing. Stop without scaffolding.
2. For an explicit dry-run request, run `sh "<this skill directory>/scripts/init.sh" --dry-run` and report what would be created. Stop without scaffolding.
3. Otherwise, run `sh "<this skill directory>/scripts/init.sh"` and report the created paths and count from the summary line. Run the same command with `--check` to confirm the tree is complete.

Run the commands from the target repo root, or append a path for a different repository after any flags. `--check` and `--dry-run` are mutually exclusive.

## Boundaries

- The script never overwrites an existing file and never deletes anything.
- A path that is a file where a directory belongs stops the run with exit 1. Surface the path; do not delete or move it without human approval.
- `--dry-run` writes nothing. Use it when an `sdlc/` tree already exists and its state is unknown.
- This skill scaffolds directories and marker files (`.gitkeep` for artifact directories, `.gitignore` for `sdlc/state/`). It does not write artifacts or commit.

## Output

One `created <path>` line per created marker file, then `sdlc tree ready in <root> (<n> seeded)`. `--check` prints `missing <path>` lines for missing or incomplete markers and `sdlc tree complete in <root>` on success.

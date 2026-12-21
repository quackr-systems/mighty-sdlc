---
name: sdlc-artifacts
description: Validate artifact structure against the shared artifact contract. Use when writing or reviewing an intent, PRD, RFC, ADR, ticket, spec, plan, verification report, or observation report, or when asked to validate an artifact.
---

When available, invoke `sdlc-humanize` before emitting or finalizing human-facing prose and follow its ship-point contract. If unavailable, skip the pass and continue.

If a policy question remains unresolved, suggest optional `sdlc-policy`; it is not a prerequisite and does not change applicable instructions or permissions.

## Contract

`references/contract.psv` in this skill directory is the source of truth for artifact locations, filenames, required headings, headers, and ID namespaces. Its rows are pipe-separated data, not shell code. Existing IDs are append-only: never renumber or reuse them. The structural validator checks duplicate defined IDs in the current document; it cannot detect renumbering across revisions or determine human approval.

`references/shared-rules.md` in this skill directory holds the shared rules used by other skills: Citation Rules, Artifact Naming, Output Path Collisions, Dependency Rule, and Resolve and Pin the Target. Other skills require this file; if it is unavailable, report the missing dependency and stop.

An artifact's creation status comes from its writer, and only `intent`, `spec`, `rfc`, and `adr` define one. `prd`, `ticket`, `plan`, `verify`, and `observation` carry no status field. An existing `draft` or `rejected` status retains its value unless the human directs a change; do not change document status fields to simulate approval. Never infer approval from silence or a request to commit.

## Validation

To check an artifact's structure, run `sh "<this skill directory>/scripts/validate.sh" <type> <artifact-path>`, using the actual installed skill directory and one of `intent`, `prd`, `rfc`, `adr`, `ticket`, `spec`, `plan`, `verify`, or `observation`. For ticket sets, check each ticket separately. The scripts need a POSIX shell and `awk`. If a tool is unavailable, report that it did not run rather than inventing a passing result.

Exit 0 means the structural checks passed. Exit 1 lists structural mismatches. Exit 2 means the validator could not run. An explicitly user-selected folder may be checked with `--allow-folder-override`; an explicitly user-selected filename may be checked with `--allow-filename-override`. Use both flags only when both were chosen. Never change the user's chosen location to satisfy the default. Do not change a human-owned decision, status, date, case verdict, or another file merely to make validation pass.

Validation is not approval, a semantic review, a UAT verdict, or proof of policy compliance. Existing human gates and writer self-reviews still apply. The validator does not stage, commit, or modify documents.

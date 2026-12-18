---
name: sdlc-artifacts
description: Check artifact structure and record or inspect decision receipts. Use when writing or reviewing an intent, PRD, RFC, ADR, ticket, spec, plan, verification report, or observation report, or when asked to validate an artifact or check its approval receipt.
---

When available, invoke `sdlc-humanize` before emitting or finalizing human-facing prose and follow its ship-point contract. If unavailable, skip the pass and continue.

If a policy question remains unresolved, suggest optional `sdlc-policy`; it is not a prerequisite and does not change applicable instructions or permissions.

**This skill is used by the agent that loads it.** The conversation, artifacts, and human decisions are already there.

## Contract

`references/contract.psv` in this skill directory is the source of truth for artifact locations, filenames, required headings, headers, creation-state values, and ID namespaces. Its rows are pipe-separated data, not shell code. Existing IDs are append-only: never renumber or reuse them. The structural validator checks duplicate defined IDs in the current document; it cannot detect renumbering across revisions or determine human approval.

## Run Identity and Lifecycle

At the first artifact, the session that loads the skill assigns a stable run ID from its dated slug, such as `2026-01-02-example`. Avoid collisions with existing runs. When recording receipts, carry that ID through intent, PRD, tickets, spec, plan, verification, and observation. Tickets created by a PRD fan-out share the originating run ID; their paths distinguish the individual work units. An existing receipt can be inspected without `--run` to discover the ID. A different run must receive a different ID.

An artifact's creation status comes from `contract.psv` or its writer, and only `intent`, `spec`, `rfc`, and `adr` define one. `prd`, `ticket`, `plan`, `verify`, and `observation` carry no status field, so report their state from a receipt or the human's statement. A receipt records the decision as `approved`, `rejected`, or `superseded` and identifies whether it came from a human or a machine. An existing `draft` or `rejected` status retains its value unless the human directs a change; do not change document status fields to simulate approval. The session that loads the skill records decisions only after the actual human decision or machine result. Never infer a human decision from a machine result, silence, or a request to commit.

## Decision Trailers

When recording a decision, the session that loads the skill stages the artifact and uses `sh "<this skill directory>/scripts/approval.sh" make human <artifact-path> --run <run-id> --actor <human-approver>`. For a machine decision use `make machine` and the gate name as `--actor`. The command prints one `SDLC-Approval` trailer containing type, run ID, Git's staged blob ID, actor, decision, and repository-relative artifact path. It records the staged bytes; inspect the staged diff to see what the receipt refers to. Git blob IDs use the repository's configured hash algorithm, which may be SHA-1 or SHA-256. Trailer fields are pipe-separated; a path or actor containing `|` or a newline is rejected rather than guessed. Include each printed line in the commit message trailer block; multiple artifacts or decisions need separate lines. The commit supplies its timestamp and Git author. Only the session that loads the skill stages or commits.

To record a rejection or supersession, use `--decision rejected` or `--decision superseded`. Decisions are scoped to the run ID; checking without `--run` finds the latest matching receipt for that artifact and type across runs. Do not modify the artifact or invent a decision on the human's behalf. An existing committed artifact can receive a new receipt in a separate commit without rewriting its bytes.

To inspect a receipt later, run `sh "<this skill directory>/scripts/approval.sh" check human <artifact-path> --run <run-id>`. Use `machine` to inspect a machine receipt; `--run` and `--actor` are optional filters. The check validates the latest matching receipt and compares its blob ID with the artifact at `HEAD`; it prints the recorded decision, including `rejected` or `superseded`. Exit 0 means the receipt matches; 1 means it is missing, malformed, or refers to different committed bytes; 2 means the check could not run. Local uncommitted edits do not change the historical receipt. Unrelated or unattributed malformed trailers do not block inspection of this artifact; a malformed trailer naming the requested artifact is reported as invalid.

Receipts are optional records, not access control or proof of identity. A receipt check does not grant, deny, or replace human approval, and no phase requires a receipt to proceed. Report a missing, stale, or invalid receipt to the user rather than inventing a decision.

## Validation

To check an artifact's structure, run `sh "<this skill directory>/scripts/validate.sh" <type> <artifact-path>`, using the actual installed skill directory and one of `intent`, `prd`, `rfc`, `adr`, `ticket`, `spec`, `plan`, `verify`, or `observation`. For ticket sets, check each ticket separately. The scripts need a POSIX shell and `awk`; receipt commands also need Git. If a tool is unavailable, report that it did not run rather than inventing a passing result.

Exit 0 means the structural checks passed. Exit 1 lists structural mismatches. Exit 2 means the validator could not run. An explicitly user-selected folder may be checked with `--allow-folder-override`; an explicitly user-selected filename may be checked with `--allow-filename-override`. Use both flags only when both were chosen. Never change the user's chosen location to satisfy the default. Do not change a human-owned decision, status, date, case verdict, or another file merely to make validation pass.

Validation is not approval, a semantic review, a UAT verdict, or proof of policy compliance. Existing human gates and writer self-reviews still apply. The validator does not stage, commit, or modify documents.

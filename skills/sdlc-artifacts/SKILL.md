---
name: sdlc-artifacts
description: Validate SDLC artifacts against the shared document contract. Use when writing or revising an intent, PRD, ticket, spec, plan, verification report, or observation report.
---

## Contract

`contract.json` in this skill directory is the source of truth for artifact locations, filenames, required headings, headers, creation-state values, and ID namespaces. Existing IDs are append-only: never renumber or reuse them. The structural validator checks duplicate defined IDs in the current document; it cannot detect renumbering across revisions or determine human approval.

## Run identity and lifecycle

At the first artifact, the main session assigns a stable run ID from its dated slug, such as `2026-01-02-example`. Avoid collisions with existing runs. Carry that ID in every artifact decision trailer through intent, PRD, tickets, spec, plan, verification, and observation. Tickets created by a PRD fan-out share the originating run ID; their paths distinguish the individual work units. When entering through an existing artifact, check its human approval without `--run` to discover the ID, then supply that ID when checking other inputs and recording outputs. A different run must receive a different ID.

An artifact begins as draft. A machine `approved` trailer records a passed machine gate; a human `approved` trailer records human approval. A human `rejected` or `superseded` trailer records that decision and prevents that human approval from being accepted. A machine may record a rejected gate but cannot supersede a human decision. An existing `draft` or `rejected` field retains the values specified by `contract.json`; do not change document status fields to simulate approval. The main session records decisions only after the actual human decision or machine result. Never infer a human approval from a machine result, silence, or a request to commit.

## Decision trailers

After explicit human approval, the main session stages the exact artifact and uses `python3 "<this skill directory>/approval.py" make human <artifact-path> --run <run-id> --actor <human-approver>`. For a passed machine gate use `make machine` and the actual gate name as `--actor`. The command checks that the worktree matches the staged artifact, then prints one `SDLC-Approval` trailer containing type, run ID, repository-relative artifact path, SHA-256 of Git's staged bytes, actor, and decision. Include each printed line in the commit message trailer block; multiple artifacts or gates need separate lines. The commit supplies its timestamp and Git author. Only the main session stages or commits.

To record a rejection or supersession, the human directs the main session to run `make human` with `--decision rejected` or `--decision superseded`. Decisions are scoped to the run ID; checking without `--run` finds the latest decision for that artifact and approval type across runs. Do not modify the artifact or invent a new decision on the human's behalf. An existing committed artifact can receive a new decision in a separate commit without rewriting its bytes.

At a phase entry, run `python3 "<this skill directory>/approval.py" check human <artifact-path> --run <run-id>`. Omit `--run` only to discover the run ID from an approved input. For gates that require a machine review, also run `check machine` for the same artifact and run ID with `--actor <required-gate-name>`; a different machine gate is not a substitute. The check verifies the current committed bytes, a clean index and worktree for that path, and the most recent matching decision trailer; it exits 0 on approval, 1 on missing, stale, rejected, or dirty approval, and 2 on an operational error. If a trailer is missing, ask for a fresh human decision or rerun the machine gate as needed; never fabricate the trailer. The trailer records the decision under this workflow's trust model; it does not cryptographically authenticate the human.

## Validation

After the final edit, run `python3 "<this skill directory>/validate.py" <type> <artifact-path>`, using the actual installed skill directory and one of `intent`, `prd`, `ticket`, `spec`, `plan`, `verify`, or `observation`. Run it for every artifact written, including each ticket in a set. Read the contract before writing; if the skill, contract, Python, or validator is unavailable, stop and report the missing dependency. Do not invent a passing result.

Exit 0 means the structural checks passed. Exit 1 means the document failed: fix only the artifact this invocation wrote and re-run, or report the failure without handing off. Exit 2 means the validator could not run: report the error and stop. An explicitly user-selected folder may be checked with `--allow-folder-override`; an explicitly user-selected filename may be checked with `--allow-filename-override`. Use both flags only when both were chosen. Never change the user's chosen location to satisfy the default. Do not change a human-owned decision, status, date, case verdict, or another file merely to make validation pass.

Validation is not approval, a semantic review, a UAT verdict, or proof of policy compliance. Existing human gates and writer self-reviews still apply. The validator does not stage, commit, or modify documents.

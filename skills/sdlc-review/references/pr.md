# Pull Request Review

Follow Resolve and Pin the Target in `references/shared-rules.md` in the installed `sdlc-artifacts` skill.

## Review and Fix

Use the existing code lenses, the lens model selections from `sdlc/config.json` or the human, and the report format. A single-pass PR review is read-only and reports its verdict without posting. Only an explicit loop cue selects the disposition loop in `loop.md`.

For a loop fix, the review session may edit, commit, and push only when the human has authorized changes to the PR branch. Work in a dedicated clean worktree for that branch, verify it matches the pinned head, and confirm push access before editing. An explicit request to review a PR until approved authorizes in-scope fixes to that PR branch; a read-only review request does not. Stop and report if access, authorization, or a safe worktree is unavailable. Never overwrite remote history or modify the base branch. Run checks that execute PR code only in isolation without credentials, private host access, or network access; if isolation is unavailable or a check requires those resources, stop and ask the human to run it. After a fix, run the relevant checks and re-read the PR state and both SHAs before committing. If the PR closed or either SHA changed, leave the local edits intact, stop without committing, pushing, posting, or restarting the loop, and report them for human disposition. After committing, re-read the state and both SHAs immediately before pushing; if they changed, stop without pushing or posting and report the local commit. Verify the new commit descends from the pinned head and use an atomic expected-head condition on the remote update; if the head changed, the push must fail even if it would otherwise be fast-forward. If that condition cannot be enforced or the push is rejected, stop without posting or restarting and report the local commit for human disposition; never perform a non-fast-forward update. Otherwise capture the new PR diff and run the full panel again.

## Terminal Comment

When a PR review loop converges APPROVED (including a no-edit round under `loop.md` step 4) or stops without convergence, compose exactly one plain PR conversation comment from the loop's disposition ledger using this format. A pending max-round human checkpoint under `loop.md` step 5 is a pause, not convergence or a terminal stop; do not post a terminal comment while it is pending. Omit a section or empty severity subsection when it has no entries, except the metadata table, Panel, Verdicts, and Scope; do not print empty placeholder sections. Within an emitted section, nested fields with no entries render `None.`. If the final report has policy notes or excluded-source limitations, add a `### Policy Notes` section immediately after Scope and before Design Changes Introduced with those notes and the optional `sdlc-policy` suggestion; otherwise omit it. Do not publish secrets or private policy details; describe the limitation without those details when needed. Humanize the drafted comment with `sdlc-humanize` when available. Before posting, escape Markdown and HTML in PR-derived text, including quoted findings, locations, scope, policy notes, and dispositions, so it cannot add links, images, headings, or other comment structure; keep the template's own formatting intact. Do not post per-round comments, submit a GitHub review object, approve or request changes on the human's behalf, or merge the PR.

```markdown
## Review — <VERDICT>

| Head | Base | Rounds |
| --- | --- | --- |
| `<short-head-sha>` | `<short-base-sha>` | <N> |

### Panel

| Lens | Model |
| --- | --- |
| <lens name> | <model id> |

### Verdicts

| Round | <reviewer 1> | <reviewer 2> | <reviewer 3> |
| --- | --- | --- | --- |
| 1 | <verdict and finding counts> | <verdict and finding counts> | <verdict and finding counts> |

> ⚠ Lens <name> (<model id>) failed: <mechanism error | timeout | unparseable output> — verdict forced, not a content rejection.

### Findings and Dispositions

#### Critical

- **<finding summary>**
  - Location: `<location>`
  - Disposition: <fix or reason>

#### Significant

- **<finding summary>**
  - Location: `<location>`
  - Disposition: <fix or reason>

#### Minor

- **<finding summary>**
  - Location: `<location>`
  - Disposition: <fix or reason>

### Declined

- **<finding summary>**
  - Location: `<location>`
  - Reason: <reason>

### Scope

<criteria home and other supplied context, or target only>

### Policy Notes

<policy notes or excluded-source limitations, or omit this section>

### Design Changes Introduced

- <one line per human-approved design change still applied>
```

Post `APPROVED` only when the loop converged under the verdict calibration in `common-rules.md` and `loop.md`; post `NEEDS REVISION` when it stopped without convergence or with open Critical or undispositioned Significant findings, open escalations, unresolved failed lenses, or an incomplete or unverified review. Never fabricate APPROVED over open findings, and never post NEEDS REVISION solely over declined findings. Use short commit SHAs for Head and Base. Include one verdict row per round and one reviewer column per lens. List each finding under its severity heading with its location and disposition, and include any persistent dissent and its reasoning under Findings and Dispositions. Record the fully-qualified model id selected for each lens in the Panel table. For an unresolved failed lens, add the warning line immediately below the Verdicts table: `> ⚠ Lens <name> (<model id>) failed: <mechanism error | timeout | unparseable output> — verdict forced, not a content rejection.` A failed lens resolved by an explicit recorded human ruling to proceed without it is recorded as that human ruling, not as a forced verdict.

Immediately before posting, re-read the PR state and base/head SHAs. If the PR closed or merged, stop without posting. If an open PR's SHAs differ from the final reviewed snapshot, discard that stale round and follow the shared Resolve and Pin the Target rules. If posting fails or the result is uncertain, report it without claiming success or blindly retrying a possibly successful post.

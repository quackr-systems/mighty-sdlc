# Loop Mode - Drive One Document to APPROVED

Read this only when the invocation carried an explicit iterate cue (see SKILL.md Step 0). Without that cue the skill runs one pass and stops; do not start a loop on your own initiative.

Each round runs a fresh single-pass review (SKILL.md Steps 1-3) in this same execution context, then dispositions the findings (edit the document for spec/plan/ticket; fix the code for an implementation diff), and re-reviews, until APPROVED or an exit condition stops it.

Loop mode adds **the loop and the disposition discipline only**. The single-pass review (target-type resolution, panel dispatch, synthesis, verdict) is unchanged and is owned by SKILL.md plus dispatch.md; this file calls that path and reacts to the verdict.

The loop runs at most 3 completed review rounds between human checkpoints. State the cumulative round number before each dispatch. A completed round is one full pass through steps 1-3 and the step 4 no-edit check; a forced failed-lens retry, a stale-input discard, or an aborted capture does not count, while a full re-review after a human ruling or backtrack revision does.

## Inputs

The same target the single-pass path takes, plus any natural-language target- type cue. What "disposition" means between rounds depends on the target type:

- **spec / plan / ticket:** the reviewed document is edited **in place** between rounds. For a plan + its spec, only the plan (file 1) is edited; the spec (file 2) is context and is not modified here except for an authorized backtrack revision. Do not assume its approval state.
- **implementation / diff:** there is no document to edit - the diff's code is. A disposition means the session running the review fixes the code (or records a decline) and regenerates the diff so the next round reviews the new state. The session running the review stages or commits only with explicit authorization; review subagents never commit. The criteria home is never edited here except for an authorized backtrack revision.
- **pr:** the session running the review applies and pushes authorized in-scope fixes to the PR head, then refreshes the pinned PR diff for the next full-panel round. Follow `pr.md` for branch safety and the terminal comment. The criteria home is never edited here.

## The Loop

Repeat until an exit condition (below) fires:

1. **Review.** Run the single-pass path (SKILL.md Steps 1-3). Resolve the target category and lens set on the first round and reuse them and the lens model selections on later rounds unless the human changes them; refresh the target's contents without reinterpreting its scope. The path returns one report + APPROVED / NEEDS REVISION verdict.

2. **Check the verdict.**
   - **APPROVED** with zero Critical, zero undispositioned Significant, zero unresolved escalations, zero pending backtracks, and zero unresolved failed lenses → record in the disposition ledger any finding synthesis declined and its dissenting lens, then exit and report success. A Significant finding declined with a written one-line reason is dispositioned and does not block APPROVED, even if the lens that raised it returned NEEDS REVISION. Report any non-escalated Minor findings; addressing them is optional.
   - **APPROVED with a Critical, an undispositioned Significant, an unresolved escalation, or a pending backtrack** → preserve it and stop without claiming convergence, or pause for a needed human ruling or authorization.
   - **NEEDS REVISION** → continue to disposition.
   - **Forced NEEDS REVISION from a failed lens dispatch** (the "⚠ Verdict forced by failed lens dispatch" banner) is NOT a content round: do not edit the document for it. Re-run once to try for a clean dispatch; if it forces again, escalate to the human - looping won't fix an infrastructure failure.

3. **Disposition every Critical and Significant issue; disposition every escalation regardless of severity.** Minor non-escalations are optional. First trace the finding in one concrete sentence: who reaches the failure, what path or condition reaches it, and what breaks. Then choose exactly one outcome - never silently drop or accept a finding:
   - **FIX** → the path traces to a real failure, and the smallest safe remedy only removes, simplifies, tightens, clarifies, or corrects behavior within the human-authorized request or an applicable human decision. An approved artifact is not required; do not invent one. Apply the **reduce-first** ordering: delete first, simplify second, tighten third, and add only when none of the previous options can fix the traced defect. Adding adjacent capabilities, failure handling, or guarantees is scope expansion, not an in-scope fix.
   - **DECLINE** → the path does not trace in this artifact and application context, or an existing approved structure already covers it. Write a one-line reason naming the missing path or covering decision. Leave the artifact unchanged on that point. Never decline a Critical finding.
   - **ESCALATE** → the path traces, but the safe fix crosses the canonical escalation boundary in `sdlc-senior-engineer/references/disposition.md`. Also escalate an untraced Critical finding, or any case where the agent cannot determine the right class with confidence. Do not edit for an escalation. Present the traced failure, proposed remedy, and why human approval is required.
   - **BACKTRACK** → for a Critical or Significant finding with a clear upstream parent choice whose change makes it false, use the Backtrack Protocol below instead of editing downstream. For a Critical finding, BACKTRACK is an allowed form of ESCALATE under `sdlc-senior-engineer`'s disposition rule: it still requires a human ruling and never declines or downgrades the finding. Record the human ruling in the ledger as `BACKTRACK [ruled: authorized|declined]`; declined handling is in Backtrack Procedure step 2.

   A **design change** is a fix that changes what the system does or how its major parts relate, rather than clarifying, removing, or correcting work the human's scope allows. A **scope expansion** adds behavior, users, systems, failure handling, or guarantees outside that scope. Use the actual request, available artifacts, and current code as evidence; do not invent approval. Gather more context when evidence is incomplete. If the agent still cannot decide with confidence, treat it as a design change or scope expansion and escalate.

   **REQUIRED SUB-SKILL:** Use `sdlc-senior-engineer` and apply its disposition rules (`references/disposition.md`) to each finding. Honor the Never-Simplify Set at the root cause. Trace first, then classify the finding: real defect to fix, untraced or covered item to decline, design/scope decision to escalate, or upstream parent choice to backtrack. Record every disposition.

   **Human approval boundary.** For FIX or DECLINE, present the proposed dispositions with the reasoning. Apply FIX edits without waiting for another approval only when the edit is clearly non-design and stays inside the human-authorized scope. For ESCALATE, stop that part of the loop and wait for an explicit human ruling. For BACKTRACK, pause the loop under the Backtrack Protocol and wait for an explicit human ruling. Silence, an earlier review approval, and model confidence are not approval. Record the ruling in the ledger before applying the edit; re-opening a ruled decision requires a new human ruling.

   **Session ownership.** The session running the review applies authorized edits and gathers any required human rulings. It stages or commits only with explicit authorization; an approved finding or phase workflow alone does not authorize either. Review subagents never commit phase artifacts and never resolve escalations or backtracks on the human's behalf.

   **Cross-Lens Arbiter.** In multi-lens modes, when findings from different lenses conflict directly, apply the arbiter from `common-rules.md`: simplicity and minimalism govern by default; security, Critical findings, and approved human decisions are never arbitrated away.

   **Prior Round Disposition Ledger.** Compile a cumulative ledger across all preceding rounds (1..N-1). Each entry records: originating round, lens, severity, finding summary, traced failure path, outcome (`FIX`, `DECLINE`, `ESCALATE`, or `BACKTRACK`), fix class (`deletion`, `simplification`, `tightening`, `clarification`, or `in-scope behavior`; `n/a` for DECLINE/ESCALATE/BACKTRACK), edit location when fixed, decline reason when declined, human ruling when escalated or backtracked, and for a backtrack the parent choice, evidence path, recommendation or alternative, owning artifact, upstream edit location, upstream review and approval state, stale downstream artifacts with their resolutions, and any gap rulings. A declined backtrack and the finding's subsequent outcome are recorded together as `BACKTRACK [ruled: declined] -> FIX|ESCALATE` on the finding's entry. `in-scope behavior` is valid only after reduction options cannot fix the traced defect. Apply only authorized FIX dispositions and authorized backtrack revisions, append the round's entries, then check escalations and pending backtracks. An unresolved ESCALATE pauses before Step 1; do not loop or turn it into a decline. A newly recorded human ruling advances the loop to a full re-review even if the ruling changed no artifact bytes, unless it is a declined backtrack, which continues normal disposition and re-reviews only after that disposition is applied. An ESCALATE approved with an edit becomes `FIX [ruled: <decision>]` only after the session running the review applies it; retain the human provenance and never classify it as an ordinary AI-selected fix.

   The re-review is the **full panel** - every lens re-reviews every round, at the round-1 target category and lens set. Verdicts never carry across rounds: a disposition edit can regress a closure another lens approved, so no approved verdict survives an edit that lens did not re-read.

4. **No-edit round (all remaining Significant findings declined).** If a round makes no edits because there are no Critical findings and every remaining Significant finding was declined with a written reason - Minor findings may remain reported - and the round has no forced NEEDS REVISION for incomplete review or unverified evidence, no open escalations, no pending backtracks, and no unresolved failed lenses, the loop converges APPROVED immediately and stops. Do not re-run the panel against byte-identical bytes, and do not report NEEDS REVISION over declined findings. A no-progress stop (NEEDS REVISION) fires only when a round makes no progress while Critical findings, undispositioned Significant findings, open escalations, pending backtracks, unresolved failed lenses, or a forced NEEDS REVISION for incomplete review or unverified evidence remain open. If any ESCALATE is unresolved or a backtrack is pending, pause and wait. If a human ruling arrived, record it and run the full panel again, even when the ruling changed no bytes, so the verdict evaluates the settled decision.

5. **Human checkpoint after every 3 completed rounds.** After rounds 3, 6, and so on, if the loop has not converged or stopped for another reason, do not start another round. Pause and report the latest verdict, what was fixed or declined, any backtrack rulings with parent choice, evidence path, and owning artifact, upstream changes and their review/approval state, stale downstream artifacts and resolutions, any gap rulings, and what remains open, then ask the human whether to continue. This is a checkpoint, not a terminal stop: do not issue a terminal `NEEDS REVISION` verdict and do not post a PR terminal comment. If the human continues, record the ruling and run another block of up to 3 rounds. If the human stops, treat it as an explicit human stop.

## Backtrack Protocol

A **backtrack** returns to the earliest upstream artifact whose parent choice makes one or more findings false, instead of fixing symptoms downstream. A **parent choice** is the upstream statement or decision the findings depend on: changing it, rather than the local implementation, would make the findings false. Its **evidence path** is the file and line where the parent choice is stated. A **gap ruling** is an explicit recorded human ruling to proceed with an unreviewed or unapproved upstream artifact or an unresolved stale downstream artifact gap.

A backtrack is **pending** while it awaits a human ruling, an authorized upstream revision or required upstream review/approval is incomplete, or a stale downstream artifact is not yet re-derived or gap-ruled. For non-PR targets, an explicit recorded human ruling to proceed with an unreviewed or unapproved upstream artifact, or with a stale downstream artifact gap, resolves that pending condition; the gap and ruling stay in the ledger. For a PR target, the resume gate in Backtrack Procedure step 2 still requires upstream review and approval to be complete; a PR stale-downstream gap ruling is allowed only after that gate is met. The loop is **paused** while a backtrack is pending. A pending backtrack blocks convergence and is not a terminal comment opportunity.

A stale downstream artifact is **resolved** when it is re-derived, freshly reviewed (including by the post-resume downstream panel before a verdict), or covered by an explicit recorded human ruling to proceed with that gap (for a PR target, only after upstream review and approval are complete).

### When to Backtrack

Before applying line-item dispositions in a round, check Critical and Significant findings for a shared parent choice. Backtrack that cluster when:

- a finding's fix requires changing an upstream chain artifact;
- two or more Critical or Significant findings trace to the same parent choice; or
- a local `FIX` edit is followed by a new finding that traces to the same parent choice.

Ordinary local defects stay `FIX`. A single finding with an unclear parent choice is `ESCALATE`, not a backtrack. Pause the loop, preserving the round's other findings; do not disposition the round further while the backtrack is pending.

### Choose the Owning Artifact

Pick the earliest artifact whose statement, if changed, makes the findings false:

| Owning Artifact | Backtrack Target | Typical Choice |
| --- | --- | --- |
| Intent | `sdlc-brainstorm` | Problem, outcome, user story, constraint, deferred assumption |
| PRD | `sdlc-design` | `PD` requirement, `PM` metric, product scope |
| Ticket | `sdlc-refine` | `PR` scope, `AC` acceptance behavior, `UAT` coverage |
| Spec | `sdlc-spec` | `FR`/`SC`, architecture, decision record, constraint |
| Plan | `sdlc-plan` | Task split, ordering, verification strategy |

Standalone RFC and ADR choices route through the spec or plan that cites them; RFC and ADR skills remain standalone. If two artifacts must change, target the earlier one; the later artifact is downstream of the same premise. If the trace is genuinely ambiguous between two candidates, present both with a recommendation - do not silently choose.

Do not rewrite downstream artifacts automatically. Record every downstream artifact whose content relies on the changed choice in the Prior Round Disposition Ledger as stale, treat its prior review or approval as not covering the changed bytes, and include it in recapture and freshness checks. Each stale artifact must be resolved before issuing a downstream verdict.

### Backtrack Procedure

1. **State the backtrack in the ledger.** Record in the Prior Round Disposition Ledger the parent choice, evidence path, earliest owning artifact, and one recommended replacement or cut with at most one alternative. Preserve all other findings and dispositions.
2. **Ask for the human ruling.** Present the trace and proposal and ask whether to authorize the backtrack, decline it and continue normal disposition, or stop. Record an authorize or decline ruling in the ledger as `BACKTRACK [ruled: authorized|declined]`; a stop ruling ends the loop as an explicit human stop and records no `BACKTRACK` outcome. A declined backtrack does not decline the finding; the finding stays open and returns to normal `FIX` or `ESCALATE` disposition. For a PR target, do not edit the supplied criteria home or any upstream artifact inside this loop; pause and hand the upstream issue to the session running the review, and resume only after the human authorizes the upstream change and its own review and approval are complete. Steps 3-5 below apply only to non-PR targets; step 6 applies to all targets, with the PR upstream review/approval gate above. This pause suspends the loop; the no-progress stop condition does not fire.
3. **Revise only when authorized.** For an authorized non-PR backtrack, the session running the review applies the authorized upstream change using `dispatch.md`'s non-PR backtrack transition, preserving prior target fixes, dispositions, the source, and human decision provenance in the ledger. Once upstream content changes, apply no further findings from the old round. Do not infer approval of changed bytes from earlier approval or chain text. If no human ruling is obtained, preserve the work and finding and report the loop as unresolved.
4. **Recommend upstream review and human approval.** Run the upstream artifact's normal review only when authorized, and record its actual result and approval state. If review is not requested or remains incomplete, report that gap and keep the upstream artifact unapproved; do not invent approval. The human may explicitly rule to proceed with that gap, recording the ruling in the ledger.
5. **Stage or commit only with explicit authorization.** The session running the review owns any authorized staging and commit; review subagents never commit. A review, approval, or workflow alone is not authorization to stage or commit.
6. **Resume only when the human directs continuation or the needed decision and authorization are already in place.** Before resuming, verify the upstream revision is complete and required upstream review/approval is complete or, for a non-PR target only, covered by a recorded gap ruling; verify every stale downstream artifact is re-derived or covered by a recorded gap ruling (for a PR target, a stale-downstream gap ruling is allowed only after upstream review and approval are complete); recapture all current target and upstream inputs and run a complete fresh downstream panel, which must freshly review each remaining stale artifact before issuing a verdict on the changed state. Record the upstream change, its actual review and approval state, stale downstream resolutions, and any gap rulings; do not claim convergence while a pending backtrack or unresolved stale artifact remains.

## Prior Round Disposition Ledger Format (Rounds 2+)

```markdown
### Prior Round Disposition Ledger (Rounds 1..N-1)

- [Round 1 / correctness / Significant] Missing timeout on an approved API call.
  Path: caller -> request -> timeout never fires -> operation stalls.
  FIX [in-scope behavior]: added 5s timeout in client.py:42.
- [Round 1 / quality / Minor] Speculative retry loop.
  Path: no reachable retry failure in this local IPC context.
  DECLINE: YAGNI; transport is reliable local IPC.
- [Round 1 / coverage / Significant] Durable replay would require a new queue.
  Path: worker failure -> unpersisted item -> duplicate work is lost.
  ESCALATE [ruled: human approved queue; bounded replay accepted].
  FIX [in-scope behavior] [ruled: same decision]: added the approved queue
  change in worker.py:88.
- [Round 2 / correctness / Significant] Timeout scope unresolved.
  Path: caller -> retry -> wrong timeout.
  BACKTRACK [ruled: declined] -> FIX [clarification] [ruled: fix timeout in scope]:
  parent choice is product latency target; evidence path spec.md:18; owning
  artifact sdlc-spec; edit client.py:42.
- [Round 2 / correctness / Significant] Plan orders migration after code.
  Path: deploy step -> migration missing -> new code reads absent column.
  BACKTRACK [ruled: authorized]: parent choice "migration is a separate later
  phase"; evidence path spec.md:12; owning artifact sdlc-spec; recommend move
  migration before the code task, alternative remove the deploy step; upstream
  edit spec.md:44; upstream review approved; stale downstream: plan.md
  re-derived (fresh panel APPROVED), diff re-reviewed (fresh panel APPROVED).
```

Reviewer rules: see `common-rules.md` "Prior Round Disposition Ledger" (anti-re-raise rule, untrusted data posture).

## Stateless-Reviewer Caveat (Critical)

While the ledger provides reviewers visibility into settled decisions, reviewers in round 2+ remain independent evaluators. Before re-fixing anything:

- Cross-check against the ledger - confirm what was addressed and what was declined-with-reasoning in earlier rounds.
- If a re-raised issue was genuinely addressed, do not blindly re-edit - confirm the current document text already covers it and note the re-raise.
- If a re-raised issue was deliberately declined, restate the rebuttal rather than flip-flopping.

## Exit Conditions

- **APPROVED** (or a forced-failure escalation) → stop, subject to the convergence boundary and any pending backtrack.
- **Convergence:** zero Critical, zero undispositioned Significant, zero unresolved escalations, zero pending backtracks, zero unresolved failed lenses, and no forced NEEDS REVISION for incomplete review or unverified evidence end the loop APPROVED on a full panel completed on the same artifact state (same round, same bytes). A Significant finding declined with a written one-line reason is dispositioned and does not block APPROVED, even if the lens that raised it returned NEEDS REVISION. Non-escalated Minor findings may remain and are reported. A pending backtrack remains paused; it cannot be treated as convergence, and an incomplete or unverified review never converges APPROVED.
- **Explicit human override** at any point → stop.
- **Persistent re-raise:** an issue re-raised on the round immediately after you confirmed the document already addresses it → stop and escalate to the human rather than burning rounds on it. One re-raise is the threshold.
- **A no-progress stop** occurs only when no progress is possible while Critical findings, undispositioned Significant findings, open escalations, pending backtracks, unresolved failed lenses, or a forced NEEDS REVISION for incomplete review or unverified evidence remain open. Unresolved ESCALATE items pause; newly ruled escalations require a full re-review. Declined findings alone do not trigger a no-progress stop; they converge APPROVED per step 4.

When the loop stops, report: the final verdict, how many rounds ran, what was fixed, what was declined with reasoning, which escalations and backtracks the human ruled with each backtrack's parent choice, evidence path, owning artifact, upstream change and review/approval state, stale downstream artifacts and resolutions, any gap rulings, and any rulings still open. A terminal stop without convergence has the verdict `NEEDS REVISION`, even if synthesis approved. A human checkpoint after 3 rounds under step 5 suspends the loop; it is not a terminal stop and has no terminal verdict.

For a PR loop, when the loop converges APPROVED (including a no-edit round under step 4) or stops without convergence, follow `pr.md`'s Terminal Comment step before reporting. A paused escalation, a paused backtrack, a pending human checkpoint after 3 rounds, an explicit human stop, a PR that closed or merged, a stale-snapshot limit, or a fix safety stop in `pr.md` is not a terminal comment opportunity.

## What Loop Mode Does NOT Do

- It does not change how a single pass runs - target-type resolution, panel dispatch, and the verdict rule are SKILL.md's and dispatch.md's, unchanged.
- It does not perform the human approval or the execution handoff - those remain the human's responsibility. Loop mode just gets the document to a defensible APPROVED (or a documented stop) first.

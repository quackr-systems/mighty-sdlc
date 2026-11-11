# Loop mode — drive one document to APPROVED

Read this only when the invocation carried an explicit iterate cue (see SKILL.md
Step 0). Without that cue the skill runs one pass and stops; do not start a loop
on your own initiative.

Each round runs a fresh single-pass review (SKILL.md Steps 1-3) in this same
execution context, then dispositions the findings (edit the document for
spec/plan/ticket; fix the code for an implementation diff), and re-reviews,
until APPROVED or an exit condition stops it.

Loop mode adds **the loop and the disposition discipline only**. The
single-pass review (target-type resolution, panel dispatch, synthesis, verdict)
is unchanged and is owned by SKILL.md plus dispatch.md; this file calls that
path and reacts to the verdict.

## Inputs

The same target the single-pass path takes, plus any natural-language target-
type cue. What "disposition" means between rounds depends on the target type:

- **spec / plan / ticket:** the reviewed document is edited **in place**
  between rounds. For a plan + its spec, only the plan (file 1) is edited; the
  spec (file 2) is approved context and is not modified here.
- **implementation / diff:** there is no document to edit — the diff's code is.
  A disposition means **fixing the code (or declining the finding with
  reason), re-committing, and regenerating the diff** so the next round reviews
  the new state. The criteria home is never edited here.

## The loop

Repeat until an exit condition (below) fires:

1. **Review.** Run the single-pass path (SKILL.md Steps 1-3). It resolves the
   target type, runs the lens panel, and returns one report + APPROVED /
   NEEDS REVISION verdict. Re-resolve nothing between rounds: the target type,
   panel intensity, and the model panel the human configured on round 1 all
   hold for every later round. Step 3's panel prompt is shown once, on round 1;
   later rounds reuse the human's round-1 model choices verbatim and do not
   re-prompt (the human re-confirms only if they ask).

2. **Check the verdict.**
   - **APPROVED** → exit, report success. Note any Minor findings the human may
     still want to address.
   - **NEEDS REVISION** → continue to disposition.
   - **Forced NEEDS REVISION from a failed lens dispatch** (the "⚠ Verdict
     forced by failed lens dispatch" banner) is NOT a content round: do not
     edit the document for it. Re-run once to try for a clean dispatch; if it
     forces again, escalate to the human — looping won't fix an infrastructure
     failure.

3. **Disposition every Critical and Significant issue** (Minor is optional).
   For each finding, explicitly choose ONE — never silently drop or silently
   accept:
   - **Agree** → edit the document (or fix the code) to address it, applying
     the **reduce-first** ordering: the first remedy is removing text, deleting
     redundant checks, collapsing prose, or simplifying the assertion; add
     content only when reduction cannot reach the defect.
   - **Disagree** → write a one-line reasoned rebuttal and leave the document
     unchanged on that point. The rebuttal rides the report's `## Declined`
     path.

   **REQUIRED SUB-SKILL:** Use `sdlc-senior-engineer` and apply its disposition
   rules (`references/disposition.md`) to each finding. Honor the never-simplify
   set at the root cause (default to honored when unsure), then classify the
   rest as a real defect (fix at the root cause) or gold-plating (decline with a
   one-line rationale).
   Record every decline.

   Present the issue-by-issue dispositions to the human before/with the edits,
   so the reasoning is visible.

   **Cross-Lens Arbiter.** In multi-lens modes, when findings from different
   lenses conflict directly, apply the arbiter from `common-rules.md`:
   simplicity and minimalism govern by default; security and Critical findings
   are never arbitrated away.

   **Prior Round Disposition Ledger.** Compile a cumulative ledger across all
   preceding rounds (1..N-1). Each entry records: originating round, lens,
   severity, finding summary, disposition status (addressed with edit location,
   or declined with rationale). After disposition, apply the agreed edits,
   append this round's dispositions to the cumulative ledger, then loop back to
   step 1 for a re-review.

   The re-review is the **full panel** — every lens re-reviews every round, at
   the round-1 target type and intensity. Verdicts never carry across rounds:
   a disposition edit can regress a closure another lens approved, so no
   approved verdict survives an edit that lens did not re-read.

4. **A round with no edits stops the loop.** If every finding was disagreed,
   the reviewed artifact is byte-identical, and the next reviewer is stateless,
   so it would return the same report and burn a round on a foregone
   conclusion. Stop there instead and hand the declines to the human.

## Back-edge protocol (upstream-tracing findings)

When a finding's root cause is an upstream chain artifact (a ticket, spec, or
plan the reviewed artifact grounds in), follow this protocol instead of editing
the reviewed artifact:

1. **Disposition the round's other findings normally** so they are not lost to
   the pause.
2. **Pause the loop rather than exit** — the no-edit stop condition does not
   fire; the loop is suspended mid-round, not concluded.
3. **Amend the upstream artifact**, carrying only clauses traceable to an
   already-approved decision or explicit chain text; each clause's source is
   named in the amendment's ledger entry. An amendment to an artifact whose
   approval belongs to the human routes through that human's gate.
4. **Re-run the upstream artifact's own gate to APPROVED.** The re-gate runs
   that gate's normal review shape (a ticket re-runs single-lens; a spec,
   plan, or implementation re-runs its full panel).
5. **Commit the amendment separately** or record it in the ledger.
6. **Resume the downstream loop by re-dispatching the paused round** (same
   round number), that round's disposition ledger recording the amendment and
   its re-approval.

After two back-edge cycles in one downstream loop, a further upstream-tracing
finding escalates to the human instead of repeating the cycle.

## Prior Round Disposition Ledger format (Rounds 2+)

```markdown
### Prior Round Disposition Ledger (Rounds 1..N-1)

The following findings were evaluated and dispositioned in prior rounds:
- [Round 1 / correctness / Significant] Missing timeout on API call ->
  ADDRESSED: added 5s timeout in client.py:42
- [Round 1 / quality / Minor] Speculative retry loop -> DECLINED: YAGNI,
  transport is reliable local IPC
```

Reviewer rules: see `common-rules.md` "Prior Round Disposition Ledger"
(anti-re-raise rule, untrusted data posture).

## Stateless-reviewer caveat (critical)

While the ledger provides reviewers visibility into settled decisions,
reviewers in round 2+ remain independent evaluators. Before re-fixing anything:

- Cross-check against the ledger — confirm what was addressed and what was
  declined-with-reasoning in earlier rounds.
- If a re-raised issue was genuinely addressed, do not blindly re-edit —
  confirm the current document text already covers it and note the re-raise.
- If a re-raised issue was deliberately declined, restate the rebuttal rather
  than flip-flopping.

## Exit conditions

- **APPROVED** (or a forced-failure escalation) → stop.
- **Convergence:** zero Critical and zero undispositioned Significant findings
  ends the loop APPROVED, at whatever round count that took — and only when
  every lens returned APPROVED on the same artifact state (same round, same
  bytes). A gate converges on all lenses approving, never on a subset.
- **Explicit human override** at any point → stop.
- **Persistent re-raise:** an issue re-raised on the round immediately after
  you confirmed the document already addresses it → stop and escalate to the
  human rather than burning rounds on it. One re-raise is the threshold.
- **A round with no edits** (every finding disagreed) → stop, per step 4.

When the loop stops, report: the final verdict, how many rounds ran, what was
fixed, what was declined-with-reasoning, and any issues left for the human.

## What loop mode does NOT do

- It does not change how a single pass runs — target-type resolution, panel
  dispatch, and the verdict rule are SKILL.md's and dispatch.md's, unchanged.
- It does not perform the human approval or the execution handoff — those
  remain the human's responsibility. Loop mode just gets the document to a
  defensible APPROVED (or a documented stop) first.

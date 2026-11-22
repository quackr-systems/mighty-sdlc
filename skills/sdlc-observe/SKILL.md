---
name: sdlc-observe
description: >
  Use when a change ships. Pulls the post-deploy signals the user names,
  correlates them against the intent and acceptance criteria, and reports
  findings. Triggers: "observe this release", "how is the deploy doing",
  "check the deployed change", "what do the signals look like after the
  deploy".
---

When available, invoke `sdlc-humanize` before emitting or finalizing human-facing prose and follow its ship-point contract. If unavailable, skip the pass and continue.

If a policy question remains unresolved, suggest optional `sdlc-policy`; it is not a prerequisite and does not change applicable instructions or permissions.

## Overview

The loop-closer. After a change ships, pull the post-deploy signals, see what the change is actually doing in the wild, and report whether it matches the intent and acceptance criteria it was built against. The human can use a confirmed problem to start a new intent via `/brainstorm`, feeding the next cycle.

This is a **human-present, manual** phase. The human invokes it; it is never auto-triggered, and it never auto-brainstorms. It reports findings; the human decides which (if any) are real problems and whether to open a new intent.

## The value: analysis, not retrieval

The skill's value is **correlating signals against intent and ACs** - turning raw telemetry into "the intent said X, the AC said Y, and the signals show Z." It does not own any data source. The user knows their monitoring stack; the skill interprets what the user points it to.

## Inputs

- **The deployed change** - the release, the merged PR, or a time window. This is how the skill finds the change's chain artifacts (the intent and the ACs it was built against, plus verification results if available).
- **The observation window** - which time range to look at (default: since the deploy, up to now).
- **The sources** - where to pull signals from. See Sources below.

## Sources

The skill never hard-codes a data source. The user provides them, in plain language, one of two ways:

**At invocation (the normal path).** The user names sources inline: "check the New Relic error rate, the app logs, and the support channel." One or two sentences, no schema. The agent figures out how to actually query each one using whatever it has access to (MCP tools, CLI, API access, etc.).

**Pre-configured (optional, for repeat use).** `~/.sdlc-config.json` may carry an `sdlc-observe.sources` list, each a plain-language description:

```json
{
  "sdlc-observe": {
    "sources": [
      "New Relic: error rate and p95 latency for <app>, since the deploy",
      "App logs matching the service name, since the deploy",
      "The support channel: user-reported issues since the deploy"
    ]
  }
}
```

A bare invocation uses the configured sources; the user can still override or add sources per-invocation. Config is plain-language descriptions the agent interprets, not a typed schema.

**Resolving a source.** For each named source, the agent determines how to query it. If it has no way to reach a source (no tool, no access, no such thing in this environment), that source is **unavailable** and the signal kinds it would have covered are SKIPPED - see Signal taxonomy. An unavailable source is reported, never guessed at.

## Signal taxonomy (fixed, small)

The skill knows what to _look for_, not where to look. Signals fall into four kinds; a source may cover one or several:

- **Error** - new errors, an error-rate change, unhandled exceptions, error counts.
- **Performance** - a latency or throughput shift versus the pre-deploy baseline.
- **Log anomaly** - new log patterns or error messages not seen before the deploy.
- **User** - user-reported issues, support signals, feedback.

**Baseline.** Where a source supports it, compare the post-deploy window against a pre-deploy baseline (the natural "what changed" signal: new errors, latency shift, new log patterns). A source that only gives current values can still be observed (absolute thresholds, user reports) - it is just less precise at detecting a _delta_.

## Pull and categorize

Pull whatever the user pointed to. For each source:

1. Query it for the observation window (and the pre-deploy baseline where available).
2. Categorize what comes back into the signal kinds.
3. Record the evidence: the source, the query, and a pointer to the output (do not paste large raw dumps into the report - distill to the signal).

A source that is unreachable, or whose output is empty, is reported as **unavailable** (not an error and not a signal). The kinds it would have covered are **SKIPPED** - observing is less critical than verifying, so a missing source does not halt anything; it just means that kind is unobserved and the report says so.

## Analyze: correlate against intent and ACs

This is the heart of the skill. For each observed signal, check it against the deployed change's intent and acceptance criteria. If `sdlc-verify` ran, use its recorded results without assuming every AC passed:

- Does the signal **confirm** an AC (the intended behavior is observable)?
- Does the signal **contradict** an AC or the intent (something that was supposed to hold is not holding)?
- Is the signal a **regression** the change is plausibly responsible for (new since the deploy, in an area the change touched)?
- Is the signal **unrelated** (background noise, pre-existing, outside the change's blast radius)?

A signal that is just "there" is not a finding. A finding is a signal with a relationship to the change's intent or ACs.

## Findings

Report each finding as: **what the intent/AC said, what the signal shows, the evidence, and a confidence** (confirmed / likely / speculative - based on whether it is post-deploy-only, in the change's area, and reproducible from the signal).

Group findings by severity of implication for the user:

- **Confirmed problem** - a signal that contradicts an AC/intent, post-deploy, in the change's area, with evidence. The human can use it to start a new intent.
- **Watch** - a signal that is a delta but not clearly a regression (speculative or background-ambiguous). Flag for the human, do not treat as a problem.
- **Healthy signal** - a signal that confirms an AC or shows no change.

## Report

When available, consult `sdlc-artifacts` for the shared contract. The report format below remains usable without the tool.

Write `sdlc/observation/YYYY-MM-DD-<slug>.md`:

Start with a `# <title>` heading, followed by these `##` headings in order:

- `Preamble`: the deployed change (release / merged PR / head SHA), the observation window, the sources pulled (and which were unavailable), and the intent + ACs being correlated against.
- `Signals`: per kind - what was observed, with evidence pointers. Note any SKIPPED kinds (and why - source unavailable).
- `Findings`: each finding with its intent/AC correlation, evidence, and confidence; grouped Confirmed / Watch / Healthy.
- `Verdict`: `HEALTHY` (no findings) or `N findings - M confirmed, K watch`. The verdict is a report, not a gate; nothing halts on it.

After the final edit, validate the report with `sdlc-artifacts` when available. Report mismatches or an unavailable validator without changing the observation verdict; do not claim a check ran when it did not.

If the main session records a receipt for the structural validation, carry the run ID from the deployed change's chain and use actor `sdlc-artifacts`. This records the report's shape only; it is not a claim that the deployment is healthy or a human approval. This skill never commits the report itself.

## Loop-closer

When the human chooses a new intent for a **confirmed problem**, the loop closes as follows:

- The human decides a finding is a real problem (the skill reports; it does not decide).
- The human runs `/brainstorm` (the skill can say so, but the human invokes it).
- The new intent is written to `sdlc/intent/YYYY-MM-DD-<slug>.md`, and the next cycle begins.

There is no auto-trigger. Observe never opens an intent on its own; it surfaces the finding and lets the human choose the next step.

For further investigation, the human may use `sdlc-debug` with a finding and its evidence. This is optional and does not start another phase or replace the human's choice of next step.

## What observe does NOT do

- It does not own or assume any data source - the user points it to them.
- It does not halt a ship gate or change the deployed state - it reports.
- It does not auto-brainstorm or open an intent - the human decides and invokes `/brainstorm`.
- It does not guess at an unreachable source or an empty result - it reports it as unavailable and skips the affected kinds.
- It does not treat a bare signal as a finding - a finding requires a relationship to the change's intent or an AC.

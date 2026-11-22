---
description: "Assess and ship a change: merge the PR and check the pipeline"
argument-hint: "[PR or branch]"
---

Invoke the `sdlc-deploy` skill and follow it. The change to deploy, if any: $ARGUMENTS

Phase: Deploy. Uses verification when available, reports its freshness and any gaps, and recommends relevant checks. The human decides whether to merge; the skill confirms whether the pipeline picked it up and reports the deployed state.

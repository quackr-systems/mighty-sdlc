---
description: "Ship a verified change: merge the PR and run the pipeline"
argument-hint: "[PR or branch]"
---

Invoke the `sdlc-deploy` skill and follow it. The change to deploy, if any: $ARGUMENTS

Phase: Deploy. Requires a passing verdict from `/verify`. Merges the PR, confirms the pipeline picked it up, and reports the deployed state.

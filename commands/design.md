---
description: Turn an accepted intent into a PRD for main-session approval and commit
argument-hint: "[intent ref]"
---

Invoke the `sdlc-design` skill and follow it. The intent to design, if any: $ARGUMENTS

Phase: Design. Reads the accepted intent, applies the org's skills as constraints, and writes `sdlc/prd/YYYY-MM-DD-<slug>.md`. The main session gathers human approval, stages the approved bytes, and commits them. It may add a decision receipt from `sdlc-artifacts`. That committed approval is the trigger for `/refine`.

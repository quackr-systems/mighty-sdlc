---
description: Turn an accepted intent into a committed PRD
argument-hint: "[intent ref]"
---
Invoke the `sdlc-design` skill and follow it. The intent to design, if any: $ARGUMENTS

Phase: Design. Reads the accepted intent, applies the org's skills as
constraints, and ends when `sdlc/prd/YYYY-MM-DD-<slug>.md` is committed and
approved. Approval is the trigger for `/refine`.

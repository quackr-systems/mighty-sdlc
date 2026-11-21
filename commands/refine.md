---
description: Break an approved PRD into grounded, actionable tickets that together fulfill it
argument-hint: "[PRD ref]"
---
Invoke the `sdlc-refine` skill and follow it. The PRD to refine, if any: $ARGUMENTS

Phase: Refine. Reads the approved PRD and decomposes it into one or more ticket files, each passing the ticket floor (requirements + acceptance criteria + UAT suite). Every requirement in the PRD is claimed by at least one ticket. The main session gathers human approval, stages the exact approved ticket set, and commits it with a human decision trailer for each ticket from `sdlc-artifacts`. That committed approval is the trigger for `/build`, which works one ticket at a time.

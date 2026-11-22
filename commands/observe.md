---
description: "Watch a deployed change: pull signals, find problems, feed back into the cycle"
argument-hint: "[release or time window]"
---

Invoke the `sdlc-observe` skill and follow it. The release or window to observe, if any: $ARGUMENTS

Phase: Observe. Pulls the post-deploy signals (logs, errors, metrics, user feedback), analyzes them against the intent and acceptance criteria, and reports findings. The human may investigate a finding or start a new intent (`sdlc/intent/YYYY-MM-DD-<slug>.md`) via `/brainstorm`, closing the loop.

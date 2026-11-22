---
description: "Build from a ticket, plan, or direct request"
argument-hint: "[request or source]"
---

The work to build, if any: $ARGUMENTS

Prior artifacts are strongly recommended, not required. Respect the human's requested scope: use a supplied plan or direct task without generating missing artifacts, or offer the full sequence below when the human selects it. Record source and review state honestly; do not infer artifact approval, commit permission, or permission to bypass applicable rules.

1. `sdlc-spec` - write the implementation spec from the available source. Review and human approval are strongly recommended.
2. `sdlc-plan` - write a plan from the spec or other source. Review and human approval are strongly recommended.
3. `sdlc-implement` - execute the selected plan or direct task in a `sdlc-worktree` worktree, with task review and TDD when selected.

The main session owns any authorized staging and commits. Report missing reviews, decisions, or evidence; the human chooses subsequent verification and handoff.

---
description: Scaffold the sdlc/ artifact tree in the current repository
argument-hint: "[--dry-run | --check] [target path]"
---

Phase: Init. Invoke the `sdlc-init` skill. It runs `scripts/init.sh` from the skill directory against the current repository, reports the created paths, and stops on a path that is a file where a directory belongs. `$ARGUMENTS` may hold `--dry-run`, `--check`, or a target path.

# ai-native-sdlc

Agent skills for an AI-native SDLC. Each skill is a directory under [`skills/`](./skills/) containing a `SKILL.md` with YAML frontmatter and markdown instructions.

## Install

Two ways, depending on what you want.

**`install.sh`** - the self-contained path. Copies the phase commands and skills into the harness(es) you use. It detects which of Claude Code, OpenCode, and Pi are present and installs into each (use `--target` to narrow, `--dry-run` to preview):

```bash
./install.sh                            # into every harness found
./install.sh --target pi --dry-run      # preview for one harness
```

**`npx skills`** - discovery + updates via the `skills` CLI (`skills.sh`):

```bash
npx skills add <owner>/ai-native-sdlc   # install from this repo
npx skills list                         # list installed skills
npx skills update <skill-name>          # update one skill
npx skills remove <skill-name>          # remove one skill
```

The skills CLI manages skills only; the slash commands (`/brainstorm`, `/design`, ...) come from `install.sh`.

## Layout

```
skills/<skill-name>/SKILL.md   # one directory per skill, nothing else required
commands/<phase>.md            # one slash command per SDLC phase (brainstorm, design, refine, build, verify, deploy, observe)
install.sh                     # installs the commands + skills into your harness(es)
sdlc/                          # per-target-repo artifact home, one subfolder per phase (intent/, prd/, ticket/, spec/, plan/, verify/, observation/, state/)
skills.sh.json                 # optional: grouping metadata for skills.sh
package.json                   # metadata; declare `skills` here for npm-packaged skill packs
skills-lock.json               # created by the CLI when skills are installed from this repo
```

The commands form the pipeline; they are the orchestrators that explicitly sequence phases. Each phase skill is independently invokeable and ends at its own output. A skill never invokes the next phase automatically. The main session owns all git operations: it gathers any human approval, stages the exact approved artifact bytes, and commits them. Decision trailers from `sdlc-artifacts` may be included as receipts; they are not access control. Delegated phase skills, reviewers, and workers may read or write files, but never stage or commit. A committed, approved artifact triggers the next phase:

- **`/brainstorm`** → `sdlc/intent/` - the idea, grounded and written down
- **`/design`** → `sdlc/prd/` - the product layer: what and why
- **`/refine`** → `sdlc/ticket/` - the PRD broken into grounded tickets (the fan-out point)
- **`/build`** → `sdlc/spec/` + `sdlc/plan/` + diff - one ticket at a time
- **`/verify`** → `sdlc/verify/` - the verdict: ready to merge or not
- **`/deploy`** → merged PR - shipped to the base branch
- **`/observe`** → `sdlc/observation/` - findings; a confirmed problem becomes a new intent via `/brainstorm`, closing the loop

For repo-local discovery, `.claude/skills`, `.opencode/skills`, and `.pi/skills` are symlinks to the canonical `skills/` directory. Keep changes in `skills/`; do not duplicate them into the harness directories.

`sdlc-artifacts` contains the shared artifact contract and optional validation tools. Copy it alongside any phase skills that use it. To check a document, run `sh "<sdlc-artifacts skill directory>/validate.sh" <type> <path>`. Run the tools' tests with `sh tests/test-artifacts.sh` from this repository. Validation needs a POSIX shell and `awk`; decision receipts also need Git.

Discovery is automatic: any `skills/<name>/SKILL.md` (or up to two category levels deep) is a skill. `metadata.internal: true` in the frontmatter hides a skill from normal discovery.

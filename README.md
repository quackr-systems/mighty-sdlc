# mighty-sdlc

Agent skills for Mighty SDLC. Each skill is a directory under [`skills/`](./skills/) containing a `SKILL.md` with YAML frontmatter and markdown instructions.

## Install

Two ways, depending on what you want.

**Make** provides separate install and update targets. Both copy the current checkout's commands and skills into the detected harnesses; update does not pull from Git. The installer refuses symlinks at command and skill destination roots or entries it would copy; it follows symlinked harness directories. Pass installer options through `INSTALL_ARGS`:

```bash
make install
make update
make install INSTALL_ARGS="--target pi --dry-run"
```

Run `make test` to test `ash`, `bash`, `dash`, and `zsh` in one Alpine container. This requires Docker and network access to install the test packages; it does not install anything into the host. GitHub Actions runs the same tests on pull requests and pushes to `main` when the test, installer, Makefile, copied command or skill files, or test workflow changes. The scripts can also be run directly without Make or Docker: `./install.sh` and `sh tests/test-artifacts.sh`.

Run `make lint` to check command and skill frontmatter, YAML, JSON, shell syntax, and the Makefile without formatting files. It requires Docker and network access to install the check's packages. GitHub Actions runs the syntax check when its inputs change.

Run `npm ci` with Node.js 24, then `make format` to format Markdown, JSON, YAML, and shell scripts. Markdown prose uses one line per paragraph or list item; code fences are not reformatted. Shell scripts use POSIX syntax.

**`npx skills`** - discovery + updates via the `skills` CLI (`skills.sh`):

```bash
npx skills add <owner>/mighty-sdlc   # install from this repo
npx skills list                         # list installed skills
npx skills update <skill-name>          # update one skill
npx skills remove <skill-name>          # remove one skill
```

The skills CLI manages skills only; the slash commands (`/brainstorm`, `/design`, ...) come from `install.sh`.

**Scaffold a target repo** - `sh <sdlc-init skill directory>/scripts/init.sh` creates `sdlc/<phase>/` with a `.gitkeep` in each directory; in a session use `/init`. It never overwrites existing files and stops on a path that is a file instead of a directory. `--dry-run` reports without writing; `--check` writes nothing and exits non-zero when the tree is incomplete.

## Layout

```
skills/<skill-name>/SKILL.md   # one directory per skill, nothing else required
skills/sdlc-init/scripts/init.sh  # creates the sdlc/ tree in a target repo
commands/<name>.md             # slash commands for SDLC phases and supporting skills
install.sh                     # installs the commands + skills into your harness(es)
sdlc/                          # per-target-repo artifact home (intent/, prd/, rfc/, adr/, ticket/, spec/, plan/, verify/, observation/, state/)
skills.sh.json                 # optional: grouping metadata for skills.sh
package.json                   # metadata; declare `skills` here for npm-packaged skill packs
skills-lock.json               # created by the CLI when skills are installed from this repo
```

The commands can sequence phases, and each phase skill is independently invokeable and ends at its own output. A skill never invokes the next phase automatically. The main session owns all git operations: it gathers any human approval, stages the exact approved artifact bytes, and commits them. Decision trailers from `sdlc-artifacts` may be included as receipts; they are not access control. Delegated phase skills, reviewers, and workers may read or write files, but never stage or commit. Typical outputs when the human chooses to use the phases:

- **`/brainstorm`** → `sdlc/intent/` - the idea, grounded and written down
- **`/design`** → `sdlc/prd/` - the product layer: what and why
- **`/refine`** → `sdlc/ticket/` - product requirements broken into grounded tickets (a PRD is strongly recommended)
- **`/build`** → `sdlc/spec/` + `sdlc/plan/` + diff - one ticket at a time
- **`/verify`** → `sdlc/verify/` - a readiness recommendation, verified head, and evidence gaps
- **`/deploy`** → merged PR - reports verification freshness and ships with human authorization; `/verify` is recommended, not required
- **`/observe`** → `sdlc/observation/` - findings; the human may start a new intent via `/brainstorm`, closing the loop

Use `/humanize` to invoke `sdlc-humanize` directly on text or a file.

Use the optional `sdlc-rfc` and `sdlc-adr` skills to write RFCs and architecture decision records. They create `sdlc/rfc/` and `sdlc/adr/` on demand; neither starts a pipeline phase.

Use the optional `sdlc-debug` skill to investigate an observation or an ad hoc problem and carry its evidence and uncertainty to any next step the human chooses. It does not start a workflow or fix on its own.

Use the optional `sdlc-policy` skill to identify task-relevant policy guidance, sources, and unresolved questions. Existing skills suggest it when policy questions remain unresolved; using it is not a prerequisite for a phase.

Use `sdlc-review` to review an open pull request by URL, number, or current branch. An explicit review loop can post one terminal conversation comment; human approval and merging remain separate. The model configuration is confirmed once per session and reused until changed.

In Pi, use a file path or paste the text in a follow-up after `/humanize`; Pi normalizes inline command arguments and can alter quotes and whitespace.

For repo-local discovery, `.claude/skills`, `.opencode/skills`, and `.pi/skills` are symlinks to the canonical `skills/` directory. Keep changes in `skills/`; do not duplicate them into the harness directories.

`sdlc-artifacts` contains the shared artifact contract and optional validation tools. Copy it alongside any phase skills that use it. To check a document, run `sh "<sdlc-artifacts skill directory>/scripts/validate.sh" <type> <path>`. Validation needs a POSIX shell and `awk`; decision receipts also need Git.

Discovery is automatic: any `skills/<name>/SKILL.md` (or up to two category levels deep) is a skill. `metadata.internal: true` in the frontmatter hides a skill from normal discovery.

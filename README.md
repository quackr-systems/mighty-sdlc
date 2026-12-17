<p align="center">
    <img src=".github/assets/mighty-sdlc-logo.png" style="margin: 0 auto; width: 25%;"/>
</p>

# mighty-sdlc

Agent skills for Mighty SDLC. Each skill is a directory named `sdlc-*` under [`skills/`](./skills/) containing a `SKILL.md` with YAML frontmatter and markdown instructions. `install.sh` copies only top-level `sdlc-*` directories, so a skill with another name or a nested location is not installed by it.

## Prerequisites

### Using the Skills

- A supported harness (Claude Code, OpenCode, or Pi) for `install.sh`.
- `npx skills` for the CLI path. It installs skills without the commands and needs Node.js and npm.
- Git for decision receipts.
- A POSIX shell and `awk` for artifact validation.
- `gh` or a GitHub integration with read access for PR review. Deploy needs forge access to merge and read checks. `sdlc-review` needs subagent dispatch and a fully-qualified model selection for each reviewer lens.

### Developing This Repository

- Docker with network access for `make test` and `make lint`.
- Node.js 24 for `npm ci`, `make format`, and `make format-check`. `.nvmrc` pins 24.

## Install

Two ways, depending on what you want.

**Make** provides separate install and update targets. Both copy the current checkout's commands and skills into the detected harnesses; update does not pull from Git. The installer removes explicitly retired commands such as `build.md` from existing installations. It refuses symlinks at command and skill destination roots or entries it would copy; it follows symlinked harness directories. Pass installer options through `INSTALL_ARGS`:

```bash
make install
make update
make install INSTALL_ARGS="--target pi --dry-run"
```

Run `make test` to test `ash`, `bash`, `dash`, and `zsh` in one Alpine container. This requires Docker and network access to install the test packages; it does not install anything into the host. GitHub Actions runs the same tests on pull requests and pushes to `main` when the test, installer, Makefile, copied command or skill files, or test workflow changes. The scripts can also be run directly without Make or Docker: `./install.sh` and `sh tests/test-artifacts.sh`.

Run `make lint` to check command and skill frontmatter, YAML, JSON, shell syntax, and the Makefile without formatting files. It requires Docker and network access to install the check's packages. GitHub Actions runs the syntax check when its inputs change.

Run `npm ci` with Node.js 24, then `make format` to format Markdown, JSON, YAML, and shell scripts. Run `make format-check` to report drift without writing; GitHub Actions runs the check when formatting inputs change. Markdown prose uses one line per paragraph or list item; code fences are not reformatted. Shell scripts use POSIX syntax.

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
skills-lock.json               # created locally by the CLI; ignored by Git
```

## Repository Config

Optional `sdlc/config.json` in the target repository being developed stores repeatable skill inputs for that repository. `sdlc-review` reads model selections from `sdlc-review.<category>.<lens>` and asks for any missing selection before dispatching. `sdlc-observe` reads optional source descriptions from `sdlc-observe.sources`.

```json
{
  "sdlc-review": {
    "ticket": {
      "grounding": "<fully-qualified model id>"
    },
    "document": {
      "coverage": "<fully-qualified model id>",
      "precision": "<fully-qualified model id>",
      "operability": "<fully-qualified model id>"
    },
    "code": {
      "correctness": "<fully-qualified model id>",
      "quality": "<fully-qualified model id>",
      "observability": "<fully-qualified model id>"
    }
  },
  "sdlc-observe": {
    "sources": [
      "New Relic: error rate and p95 latency for <app>, since the deploy"
    ]
  }
}
```

Each command is a thin wrapper around one skill (phase or supporting), and each skill is independently invokeable and ends at its own output. A skill never invokes the next phase automatically. The main session owns all git operations: it gathers any human approval, stages the exact approved artifact bytes, and commits them. Decision trailers from `sdlc-artifacts` may be included as receipts; they are not access control. Phase skills may read or write files but never stage or commit; review subagents read only and report findings. Typical outputs when the human chooses to use the phases:

- **`/brainstorm`** → `sdlc/intent/` - the idea, grounded and written down
- **`/design`** → `sdlc/prd/` - the product layer: what and why
- **`/refine`** → `sdlc/ticket/` - product requirements broken into grounded tickets (a PRD is strongly recommended)
- **`/spec`** → `sdlc/spec/` - the implementation spec for a ticket or other source
- **`/plan`** → `sdlc/plan/` - the implementation plan for a spec or other source
- **`/implement`** → diff in a worktree - execute a plan or direct task
- **`/verify`** → `sdlc/verify/` - a readiness recommendation, verified head, and evidence gaps
- **`/deploy`** → merged PR - reports verification freshness and ships with human authorization; `/verify` is recommended, not required
- **`/observe`** → `sdlc/observation/` - findings; the human may start a new intent via `/brainstorm`, closing the loop

## Workflow

<details>
<summary>Phase flow and supporting-skill map</summary>

The phase skills chain through artifacts, and each command invokes one phase skill. Supporting skills attach around the phases.

```mermaid
flowchart TD
    IN(["Idea or request"]) --> B["/brainstorm<br/>sdlc/intent"]
    B["/brainstorm<br/>sdlc/intent"] -->|human approves intent| D["/design<br/>sdlc/prd"]
    D -->|human confirms direction| R["/refine<br/>sdlc/ticket"]
    R -->|human selects scope| S["/spec<br/>sdlc/spec"]
    S -->|human reviews spec| P["/plan<br/>sdlc/plan"]
    P -->|human approves plan, authorizes execution| I["/implement<br/>diff in a worktree"]
    I --> V["/verify<br/>sdlc/verify"]
    V -->|human chooses dispositions, authorizes merge| DP["/deploy<br/>merged PR"]
    DP -->|human invokes /observe| O["/observe<br/>sdlc/observation"]
    O -.->|human accepts findings, starts a new intent| B
```

Arrow labels mark human decisions. Review and approval are strongly recommended at each stage; execution and merge authorization are required.

Supporting skills attach around that flow.

```mermaid
flowchart LR
    subgraph Side["Optional and standalone"]
        POL["sdlc-policy<br/>open policy questions"]
        RFC["sdlc-rfc<br/>standalone"]
        ADR["sdlc-adr<br/>standalone"]
        DBG["sdlc-debug<br/>failure or observation"]
    end
    subgraph Checks["Checks and prose"]
        ART["sdlc-artifacts<br/>after each artifact"]
        REV["sdlc-review<br/>artifact, diff, or PR"]
        HUM["sdlc-humanize<br/>every human-facing output"]
    end
    subgraph Work["During /implement"]
        WT["sdlc-worktree<br/>before task work"]
        TDD["sdlc-tdd<br/>each testable change"]
        SE["sdlc-senior-engineer<br/>every implementation pass"]
    end
    subgraph Setup["Setup"]
        INIT["sdlc-init<br/>before any phase"]
    end
```

</details>

Use `/humanize` to invoke `sdlc-humanize` directly on text or a file.

Use the optional `sdlc-rfc` and `sdlc-adr` skills to write RFCs and architecture decision records. They create `sdlc/rfc/` and `sdlc/adr/` on demand; neither starts a pipeline phase.

Use the optional `sdlc-debug` skill to investigate an observation or an ad hoc problem and carry its evidence and uncertainty to any next step the human chooses. It does not start a workflow or fix on its own.

Use the optional `sdlc-policy` skill to identify task-relevant policy guidance, sources, and unresolved questions. Existing skills suggest it when policy questions remain unresolved; using it is not a prerequisite for a phase.

Use `sdlc-review` to review an open pull request by URL, number, or current branch. It also reviews a spec, plan, ticket, implementation, or standalone diff. An explicit review loop can post one terminal conversation comment; human approval and merging remain separate. The skill selects the lens set for the target category (ticket, document, or code), reads model selections from `sdlc/config.json` when present, and asks the human for any missing selection before dispatching. `sdlc-observe` reads optional source descriptions from `sdlc/config.json` in the repository when present.

For repo-local discovery, `.claude/skills`, `.opencode/skills`, and `.pi/skills` are symlinks to the canonical `skills/` directory. Keep changes in `skills/`; do not duplicate them into the harness directories.

`sdlc-artifacts` contains the shared artifact contract and optional validation tools. Copy it alongside any phase skills that use it. To check a document, run `sh "<sdlc-artifacts skill directory>/scripts/validate.sh" <type> <path>`. Validation needs a POSIX shell and `awk`; decision receipts also need Git.

Discovery is automatic: any `skills/<name>/SKILL.md` (or up to two category levels deep) is a skill. `metadata.internal: true` in the frontmatter hides a skill from normal discovery.

## Skills

| Skill | Purpose |
| --- | --- |
| `sdlc-brainstorm` | Turns an idea into an intent at `sdlc/intent/` for human review. |
| `sdlc-design` | Writes one PRD at `sdlc/prd/` covering what to build and why. |
| `sdlc-refine` | Breaks scoped requirements into tickets at `sdlc/ticket/`. |
| `sdlc-spec` | Writes an implementation spec at `sdlc/spec/`. |
| `sdlc-plan` | Writes a task-by-task plan at `sdlc/plan/`. |
| `sdlc-implement` | Executes a plan task by task in the main session, with task reviews and an on-disk ledger. |
| `sdlc-verify` | Assesses a built change and recommends READY TO MERGE or NOT READY. |
| `sdlc-deploy` | Merges on human authorization and reports the deployed state. |
| `sdlc-observe` | Correlates post-deploy signals against available expectations. |
| `sdlc-adr` | Records one architecture decision at `sdlc/adr/`. |
| `sdlc-artifacts` | Holds the artifact contract plus structure and receipt checks. |
| `sdlc-debug` | Investigates a symptom and hands off evidence and uncertainty. |
| `sdlc-humanize` | Rewrites drafted prose without changing its meaning. |
| `sdlc-init` | Scaffolds the `sdlc/` directories in a target repo. |
| `sdlc-policy` | Finds policy guidance that applies to a task. |
| `sdlc-review` | Runs an adversarial lens panel over a spec, plan, ticket, implementation, diff, or PR. |
| `sdlc-rfc` | Writes one RFC at `sdlc/rfc/` with alternatives and open questions. |
| `sdlc-senior-engineer` | Pushes for the smallest complete change, with review and audit modes. |
| `sdlc-tdd` | Enforces red-green-refactor for testable code. |
| `sdlc-worktree` | Creates an isolated worktree and checks the test baseline. |

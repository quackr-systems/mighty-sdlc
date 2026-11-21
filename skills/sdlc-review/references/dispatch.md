# Panel dispatch and model configuration

Shared by every target type. The per-target differences are the lens set
(selected by SKILL.md's intensity mapping) and the profile preamble (the
consumer/artifact binding, stated per target below). Everything else - config
read, probe, panel configuration, dispatch, synthesis, verdict - is
target-independent.

**A review is a human-present gate.** The human configures the model panel
before any lens dispatches; there is no unattended or autonomous path. A
`sdlc-review` run does not proceed until the human answers the panel prompt
(Step 3).

## Step 1 - Read config

Read `~/.sdlc-config.json` if it exists. Extract the `sdlc-review` key.

- **`command`**: if a non-null string, use it as the external command template.
  The value always contains a `${MODEL_ID}` substitution token and, if the
  command format requires it, ends with the flag that says "the following text
  is the prompt". If `null` or absent, use subagents (the default path).
- **`models`**: a map of lens-name → model-ID, written by Step 3 when the human
  chooses to persist the panel. When present, it pre-fills Step 3's suggested
  panel so a repeat review confirms in one line instead of re-picking. A lens
  absent from the map gets the agent's suggested default.

The config is the human's saved panel, not an automatic default. It only
pre-fills Step 3; the human still answers every run.

## Step 2 - Probe available models

Enumerate the models you can dispatch as subagents right now. Use whatever
mechanism your harness provides:

- **Pi**: `pi --list-models` or the subagent tool's model parameter.
- **OpenCode**: `opencode models <provider>`.
- **Claude Code**: the available subagent tiers.

The result is the **available inventory**: a list of model IDs, each with its
capabilities (reasoning effort, thinking support). Record the inventory source
in the report preamble so a capped or partial inventory is visible.

If no models are dispatchable, STOP and report the empty inventory. Do not
attempt the review without at least one dispatchable model.

## Step 3 - Configure the panel (human)

The human chooses the model for each lens. The agent selects the lenses
(mechanical, from the intensity mapping) and *suggests* models; the human
confirms, overrides, and optionally persists. This is the cost gate: the human
sees which model runs each lens before anything dispatches, and a premium model
only runs if the human names it. No silent default, no autonomous run.

1. **Select lenses** from the intensity mapping. For a Medium panel with a
   merged lens (e.g. `quality+test-coverage`), the merged lens is one reviewer
   that checks both dimensions.
2. **Build the suggested panel.** For each lens, the suggested model is:
   - config `models.<lens>`, if that key is set (the human's saved choice);
   - otherwise the agent's suggested default - a single reasonable workhorse
     model across the panel by default (not the most expensive available). The
     human opts a specific lens up to a stronger model; the agent never
     defaults a lens to the premium option on its own.
3. **Present and wait.** Show the human the panel, one line per lens - lens
   name, suggested model, and the full list of alternatives available - and ask
   for the answer. Plain prose, no form. Example:

   ```
   Spec review - Medium (3 lenses). Suggested panel:
     coverage            maps to <workhorse>
     consistency         maps to <workhorse>
     underspecification  maps to <workhorse>
   Alt models available: <id>, <id>, <id>
   Use as-is, name changes, or save as your default config?
   ```

   **Wait for the answer. Do not dispatch until the human replies.** Answers:
   - *use as-is* → run the suggested panel, don't persist.
   - *name changes* (e.g. "opus for coverage") → apply, run, then offer to save.
   - *save* → run, then write the chosen lens→model map to
     `~/.sdlc-config.json` under `sdlc-review.models` (create the file/key if
     absent). Persisting is optional; confirm the write.
4. **Record the assignment.** The report preamble carries the model-per-lens
   table exactly as the human set it.

## Step 4 - Assemble the lens prompt

For each lens, assemble the prompt by concatenating, in order:

1. **Common rules** (`references/common-rules.md`) - verbatim.
2. **Profile preamble** (per target, below) - binds the consumer and artifact.
3. **Lens block** (from SKILL.md's lens catalog) - the lens name, its
   description, and its checklist. Prepend: "Your lane is `<lens-name>`. Report
   only findings in your lane; note cross-lane relevance so the synthesis step
   can arbitrate."
4. **Read instruction** - "Read the file(s) in full before reviewing. The file
   path(s) are: <paths>. Review against what the file actually says."
5. **Prior Round Disposition Ledger** (rounds 2+ only) - from `loop.md`.

The assembled prompt is self-contained. The reviewer does not read the skill or
any other file.

## Profile preambles (per target)

**spec:**
Consumer = `sdlc-plan`, which will decompose the spec into implementation
tasks. Artifact = the task list it produces. The spec is the source of truth
for what to build; a gap in the spec becomes a gap in every downstream
artifact.

**plan:**
Consumer = `sdlc-implement`, which will execute the plan task by task with a
fresh implementer per task. Artifact = the implementation diff. The plan is the
execution contract; an ambiguous task description becomes a wrong implementation.
When a spec is supplied alongside the plan, the spec is approved context: do
not re-review it, but verify the plan's tasks cover every FR/SC in the spec.

**ticket:**
Consumer = `sdlc-spec`, which will write an implementation spec from the
ticket. Artifact = the spec. The ticket is the grounding document: its PR/AC
ids are the contract the spec must cite. A broken id link in the ticket becomes
a traceability gap in the spec.

**implementation:**
Consumer = the merge gate (human or automated) that accepts the landing diff
into the target branch. Artifact = the merged change itself, including its
tests. This reviews an implementation diff against its criteria home (spec or
plan): build a traceability matrix at review time mapping each FR/SC in the
criteria home against the landing diff's code and tests. Do not flag missing
business justification or spec authoring issues - those were reviewed upstream.
The job is narrower: does the merged change actually deliver what the
already-approved plan promised, safely and testably?

**diff:**
Consumer = the merge gate. Artifact = the diff as it will exist on the target
branch. Same as implementation but with no criteria home: there is no FR/SC to
trace to, so the traceability matrix is skipped. Review the diff on its own
merits: does it do what it appears to set out to do, is it tested, is it
secure, is it observable?

## Step 5 - Dispatch

Dispatch every lens as a **background subagent**. All lenses in the panel run
in parallel. Each subagent receives the assembled prompt (Step 4) and the model the human
chose (Step 3).

For the **subagent path** (config `command` is null/absent): use the harness's
native subagent mechanism. Each lens is one subagent call with the assigned
model and the assembled prompt.

For the **external command path** (config `command` is a non-null string):
substitute `${MODEL_ID}` with the lens's assigned model ID and append the
assembled prompt as the command's argument. Run the command in a temporary
directory containing only the target file(s) (copy them, don't reference the
original paths). The command's stdout is the lens's report.

Wait for all lenses to complete before synthesis. A lens that fails (timeout,
model error, empty output) is recorded as a **failed lens** in the report
preamble with the error. A panel with one or more failed lenses still produces
a report, but the verdict is **forced to NEEDS REVISION** with a banner:
"⚠ Verdict forced by failed lens dispatch - <n> of <total> lenses did not
return." The human decides whether to re-run.

## Step 6 - Synthesize

Collect all lens reports. Apply the following, in order:

1. **Merge findings.** Findings from different lenses that describe the same
   underlying problem are merged into one, with all contributing lenses noted.
2. **Cross-Lens Arbiter.** Where two lenses contradict each other (one demands
   an addition, the other demands removal), apply the arbiter protocol from
   `common-rules.md`: simplicity and minimalism govern by default; security
   and Critical findings are never arbitrated away.
3. **Restraint and fix-side bar.** Apply `sdlc-senior-engineer`'s disposition
   rules to every surviving finding. Honor the never-simplify set, classify the
   rest as a real defect or gold-plating, then classify its safe remediation:
   - prefer deletion, simplification, tightening, or clarification before any
     added behavior; only when reduction cannot fix a traced failure does an
     in-scope behavior correction stay a normal finding;
   - an untraced or covered non-Critical finding is declined with a reason;
   - apply the canonical escalation boundary from
     `sdlc-senior-engineer/references/disposition.md`; keep the finding in its
     severity section with `[Escalate]` and roll it into `## Escalations` with
     the change and human ruling needed;
   - an unclear or untraced Critical finding is also escalated, never declined.
4. **Assign severity.** Re-check each finding's severity against the
   calibration in `common-rules.md`. A finding that spans lenses is rated by
   its highest-severity contributor.
5. **Format the report** per the output format in `common-rules.md`. A one-pass
   run emits escalations and stops; it does not wait or edit. Loop mode consumes
   the escalations, pauses for a ruling, records it, and resumes only after the
   human responds.

## Report preamble

Every report begins with:

```
## Review
- Target: <type>
- Files: <paths>
- Intensity: <low|medium|high>
- Lenses: <lens names>
- Models:
  | Lens | Model | Reason |
  |------|-------|--------|
  | ... | ... | as the human set it this run |
- Failed lenses: <none | list with errors>
- Application context: <tier>
```

Then the severity sections and verdict, per `common-rules.md`.

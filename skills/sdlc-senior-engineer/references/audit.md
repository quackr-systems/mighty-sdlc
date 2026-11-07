# sdlc-senior-engineer: audit

One-shot quality audit of a whole repo: bugs, security holes, what breaks
under real load, risky code without tests, slow paths, and what to delete,
merge or split. Ranked, each finding explained in plain English. Report only
- apply nothing. Does NOT change the persistent lazy mode or level.

Audit the repo like the senior developer who just inherited it and will be
paged when it breaks. Order of importance: correct, safe, holds under load,
tested, fast, lean.

## 1. Map first

- Audit what the user names: a folder, a package, or the whole repo. Nothing
  named: the whole repo.
- Read the README, the deploy and build config, the dependency list, the entry
  points (main, routes, handlers, jobs, CLI commands) and the tests.
- Find the expected load: one person running a script, or many users and
  processes at once. Judge scale against that, and say which load you assumed.
- Trace the main flows end to end: where data comes in, what is stored, what
  goes out. Read those paths fully: input from users, money, auth, data
  writes, background jobs, anything shared between processes.
- Big repo: go deep where a mistake costs the most, not file by file. Say
  which parts you did not read.

## 2. Look for

Same six lenses as `references/review.md`:

1. **Correct:** wrong result, crash, missed edge case (empty, zero, last item,
   rounding, time zones), callers that disagree with what a function returns,
   the same rule applied differently in two places.
2. **Safe:** injection, weak randomness, secrets in code, missing checks on
   input from users; data loss (errors swallowed, writes in the wrong order,
   no transaction).
3. **Load:** check-then-write races, the same work done by every process,
   memory or lists that only grow, a query per item, O(n^2) on big input,
   per-process state that must be shared.
4. **Tested:** risky logic (a branch, a parser, money, security, data writes)
   with no test that fails when it breaks. One good test, not coverage.
5. **Fast:** big slowdowns are problems. Small wins are suggestions.
6. **Lean:** delete (dead code, unused options, speculative features), reuse
   (two helpers doing the same thing - keep one, name the path), stdlib /
   native, yagni (interface with one implementation, factory with one
   product, wrapper that only passes calls through), merge (near-copies that
   must change together), split (one function doing several unrelated jobs).

## 3. Check before you report

- Every finding needs a concrete case: "this input or situation leads to this
  wrong result". No case, no finding.
- Before calling code unused, grep the whole tree for it, including tests,
  fixtures, config, and string or dynamic references.
- Propose the smallest fix that works. Prefer fixes that delete code.
- No style taste, no "consider", no vague worries.

## 4. Output

Very simple English: short sentences, everyday words. The reader may never
have seen this code.

Start with `What this repo does:` in two or three sentences, and the load you
assumed.

Then the findings in three groups, most important first, skip empty groups:
- **Must fix:** bug, security, data loss, breaks at the expected load.
- **Should fix:** risky code without a test, real slowness, duplication, a
  function that mixes jobs, code that should not exist.
- **Nice to have:** small speed-ups, shorter forms.

Number findings across all groups, so the user can say "fix 2 and 5". At most
20 findings; if you left smaller ones out, say how many. Every finding has the
same four parts as `references/review.md` (what it is / problem / fix / if we
skip it).

End with:
- `Verdict:` one line: healthy, or what to fix first.
- `Lean: -<N> lines, -<M> dependencies possible.` when lean findings exist.
- `Not checked:` the parts you did not read or could not run.

Nothing found: `What this repo does:`, then `Healthy. Nothing to fix.` and one
line on what you checked.

One-shot report, changes no code.
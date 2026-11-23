#!/bin/sh
set -eu

root=$(CDPATH='' cd -P "$(dirname "$0")/.." && pwd -P)
validator=$root/skills/sdlc-artifacts/scripts/validate.sh
approval=$root/skills/sdlc-artifacts/scripts/approval.sh
shell=${SDLC_TEST_SHELL:-sh}
tmp=$(mktemp -d "${TMPDIR:-/tmp}/sdlc-artifacts.XXXXXX")
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
count=0

expect() {
  wanted=$1
  shift
  actual=0
  "$@" > "$tmp/output" 2>&1 || actual=$?
  if [ "$actual" -ne "$wanted" ]; then
    printf 'FAIL: expected exit %s, got %s: %s\n' "$wanted" "$actual" "$*" >&2
    cat "$tmp/output" >&2
    exit 1
  fi
  count=$((count + 1))
}

home=$tmp/home\ with\ spaces
mkdir -p "$home"
for script in validate.sh approval.sh validate.awk approval.awk; do
  expect 0 test -f "$root/skills/sdlc-artifacts/scripts/$script"
  expect 1 test -e "$root/skills/sdlc-artifacts/$script"
done
expect 0 test -f "$root/skills/sdlc-artifacts/references/contract.psv"
expect 1 test -e "$root/skills/sdlc-artifacts/contract.psv"
expect 1 env HOME="$home" "$shell" "$root/install.sh"
expect 2 env HOME="$home" "$shell" "$root/install.sh" --target
expect 2 env HOME="$home" "$shell" "$root/install.sh" --target unknown
expect 0 env HOME="$home" "$shell" "$root/install.sh" --target pi --dry-run
if [ -e "$home/.pi" ]; then
  printf '%s\n' 'FAIL: dry-run created installation files' >&2
  exit 1
fi
expect 0 env HOME="$home" "$shell" "$root/install.sh" --target pi
test -f "$home/.pi/agent/prompts/brainstorm.md"
expect 0 test -f "$home/.pi/agent/prompts/humanize.md"
expect 0 grep -F 'sdlc-humanize' "$home/.pi/agent/prompts/humanize.md"
expect 0 grep -F "\$ARGUMENTS" "$home/.pi/agent/prompts/humanize.md"
test -f "$home/.pi/agent/skills/sdlc-artifacts/scripts/validate.sh"
expect 0 env HOME="$home" "$shell" "$root/install.sh" --target claude --target opencode
for skills in "$home/.pi/agent/skills" "$home/.claude/skills" "$home/.config/opencode/skills"; do
  for writer in rfc adr; do
    expect 0 test -f "$skills/sdlc-$writer/SKILL.md"
  done
  expect 0 test -f "$skills/sdlc-debug/SKILL.md"
  expect 0 test -f "$skills/sdlc-policy/SKILL.md"
done
test -f "$home/.claude/commands/brainstorm.md"
test -f "$home/.config/opencode/commands/brainstorm.md"
expect 0 test -f "$home/.claude/commands/humanize.md"
expect 0 test -f "$home/.config/opencode/commands/humanize.md"
test -f "$home/.claude/skills/sdlc-artifacts/scripts/approval.sh"
test -f "$home/.config/opencode/skills/sdlc-artifacts/scripts/approval.sh"
for command in "$root"/commands/*.md; do
  name=${command##*/}
  for dest in "$home/.pi/agent/prompts" "$home/.claude/commands" "$home/.config/opencode/commands"; do
    expect 0 grep -F "\$ARGUMENTS" "$dest/$name"
  done
done
expect 0 env HOME="$home" "$shell" "$root/install.sh" --dry-run
grep -F '==> claude' "$tmp/output" > /dev/null
grep -F '==> opencode' "$tmp/output" > /dev/null
grep -F '==> pi' "$tmp/output" > /dev/null
if command -v make > /dev/null 2>&1; then
  expect 0 env HOME="$home" make -s -C "$root" install 'INSTALL_ARGS=--target pi'
  printf '%s\n' 'old installed content' > "$home/.pi/agent/skills/sdlc-artifacts/SKILL.md"
  expect 0 env HOME="$home" make -s -C "$root" update 'INSTALL_ARGS=--target pi'
  cmp "$root/skills/sdlc-artifacts/SKILL.md" "$home/.pi/agent/skills/sdlc-artifacts/SKILL.md"
else
  printf '%s\n' 'SKIP: make unavailable; Make target checks not run'
fi

mkdir -p "$tmp/sdlc/intent" "$tmp/sdlc/ticket" "$tmp/sdlc/plan"
intent=$tmp/sdlc/intent/2026-01-02-example.md
cat > "$intent" << 'EOF'
---
author: User
date: 2026-01-02
status: draft
---
# Idea
## Problem
Problem.
## Proposed outcome
Outcome.
## User stories
Story.
## Edge cases
None.
## Affected users and systems
Users.
## Constraints
None.
## Open questions
None.
## Assumptions ledger
None.
## Alternatives considered and rejected
None.
EOF
expect 0 "$shell" "$validator" intent "$intent"
for skills in "$home/.pi/agent/skills" "$home/.claude/skills" "$home/.config/opencode/skills"; do
  expect 0 "$shell" "$skills/sdlc-artifacts/scripts/validate.sh" intent "$intent"
done
sed 's/## Proposed outcome/## Proposed Outcome/' "$intent" > "$tmp/sdlc/intent/2026-01-02-title-case.md"
expect 1 "$shell" "$validator" intent "$tmp/sdlc/intent/2026-01-02-title-case.md"
sed 's/## Problem/## Incorrect/' "$intent" > "$tmp/bad.md"
expect 1 "$shell" "$validator" intent "$tmp/bad.md" --allow-folder-override --allow-filename-override
grep -F 'Problem' "$tmp/output" > /dev/null
expect 2 "$shell" "$validator" unknown "$intent"
expect 1 "$shell" "$validator" intent "$tmp/bad.md" --allow-folder-override
cp "$intent" "$tmp/custom.md"
expect 1 "$shell" "$validator" intent "$tmp/custom.md" --allow-folder-override
expect 1 "$shell" "$validator" intent "$tmp/custom.md" --allow-filename-override
expect 0 "$shell" "$validator" intent "$tmp/custom.md" --allow-folder-override --allow-filename-override
sed 's/status: draft/status: approved/' "$intent" > "$tmp/sdlc/intent/2026-01-02-bad.md"
expect 1 "$shell" "$validator" intent "$tmp/sdlc/intent/2026-01-02-bad.md"
grep -F 'status' "$tmp/output" > /dev/null
awk '$0 == "## Problem" { print "## Proposed outcome"; next } $0 == "## Proposed outcome" { print "## Problem"; next } { print }' "$intent" > "$tmp/sdlc/intent/2026-01-02-bad.md"
expect 1 "$shell" "$validator" intent "$tmp/sdlc/intent/2026-01-02-bad.md"
grep -F 'out of order' "$tmp/output" > /dev/null

ticket=$tmp/sdlc/ticket/2026-01-02-example.md
cat > "$ticket" << 'EOF'
# Ticket
## 1. Prerequisite artifacts
PRD
## 2. Problem / context
Problem
## 3. Product requirements
- **PR-001:** Work
## 4. Acceptance criteria - Given/When/Then
- **AC-001:** Given PR-001, when done, then result.
## 5. UAT cases
- **UAT-001** (traces AC-001; kinds: response): verify.
## 6. Out of scope
None.
EOF
expect 0 "$shell" "$validator" ticket "$ticket"
sed 's/## 3. Product requirements/## 3. Product Requirements/' "$ticket" > "$tmp/sdlc/ticket/2026-01-02-title-case.md"
expect 1 "$shell" "$validator" ticket "$tmp/sdlc/ticket/2026-01-02-title-case.md"
sed 's/PR-001, when/PR-999, when/' "$ticket" > "$tmp/sdlc/ticket/2026-01-02-bad.md"
expect 1 "$shell" "$validator" ticket "$tmp/sdlc/ticket/2026-01-02-bad.md"
grep -F 'PR-999' "$tmp/output" > /dev/null
sed 's/Given PR-001/Given SPR-001/' "$ticket" > "$tmp/sdlc/ticket/2026-01-02-bad.md"
expect 1 "$shell" "$validator" ticket "$tmp/sdlc/ticket/2026-01-02-bad.md"
grep -F 'missing PR reference' "$tmp/output" > /dev/null
sed 's/kinds: response/kinds: bogus/' "$ticket" > "$tmp/sdlc/ticket/2026-01-02-bad.md"
expect 1 "$shell" "$validator" ticket "$tmp/sdlc/ticket/2026-01-02-bad.md"
sed 's/kinds: response/kinds: RESPONSE/' "$ticket" > "$tmp/sdlc/ticket/2026-01-02-bad.md"
expect 1 "$shell" "$validator" ticket "$tmp/sdlc/ticket/2026-01-02-bad.md"
sed 's/traces AC-001/traces AC-999/' "$ticket" > "$tmp/sdlc/ticket/2026-01-02-bad.md"
expect 1 "$shell" "$validator" ticket "$tmp/sdlc/ticket/2026-01-02-bad.md"
grep -F 'AC-999' "$tmp/output" > /dev/null
sed 's/traces AC-001/no trace/' "$ticket" > "$tmp/sdlc/ticket/2026-01-02-bad.md"
expect 1 "$shell" "$validator" ticket "$tmp/sdlc/ticket/2026-01-02-bad.md"
grep -F 'missing AC reference' "$tmp/output" > /dev/null

cat "$ticket" > "$tmp/sdlc/ticket/2026-01-02-bad.md"
printf '%s\n' '- **PR-001:** Duplicate' >> "$tmp/sdlc/ticket/2026-01-02-bad.md"
expect 1 "$shell" "$validator" ticket "$tmp/sdlc/ticket/2026-01-02-bad.md"
grep -F 'duplicate ID: PR-001' "$tmp/output" > /dev/null
awk '$0 == "- **PR-001:** Work" { print "PR-001 is only a reference."; next } { print }' "$ticket" > "$tmp/sdlc/ticket/2026-01-02-bad.md"
expect 1 "$shell" "$validator" ticket "$tmp/sdlc/ticket/2026-01-02-bad.md"
grep -F 'missing defined ID: PR' "$tmp/output" > /dev/null

# Definitions may be plain, bold, or inline code, with the colon inside or outside formatting.
for definition in 'PR-001: Work' '**PR-001:** Work' '**PR-001**: Work' '`PR-001:` Work' '`PR-001`: Work'; do
  awk -v definition="$definition" '$0 == "- **PR-001:** Work" { print "- " definition; next } { print }' "$ticket" > "$tmp/sdlc/ticket/2026-01-02-forms.md"
  expect 0 "$shell" "$validator" ticket "$tmp/sdlc/ticket/2026-01-02-forms.md"
  sed '/^## 4\. Acceptance/i\
- `PR-001`: Duplicate' "$tmp/sdlc/ticket/2026-01-02-forms.md" > "$tmp/sdlc/ticket/2026-01-02-bad.md"
  expect 1 "$shell" "$validator" ticket "$tmp/sdlc/ticket/2026-01-02-bad.md"
  grep -F 'duplicate ID: PR-001' "$tmp/output" > /dev/null
done
for id in PR AC UAT; do
  awk -v id="$id" '$0 ~ "^- \\*\\*" id "-001" { saved = $0; next } $0 == "## 6. Out of scope" { print; print saved; next } { print }' "$ticket" > "$tmp/sdlc/ticket/2026-01-02-bad.md"
  expect 1 "$shell" "$validator" ticket "$tmp/sdlc/ticket/2026-01-02-bad.md"
  grep -F "missing defined ID: $id" "$tmp/output" > /dev/null
done
sed 's/\*\*AC-001:\*\*/`AC-001`:/; s/\*\*UAT-001\*\*/`UAT-001`/' "$ticket" > "$tmp/sdlc/ticket/2026-01-02-forms.md"
expect 0 "$shell" "$validator" ticket "$tmp/sdlc/ticket/2026-01-02-forms.md"
awk '$0 == "## 6. Out of scope" { print; print "- `PR-001` remains unchanged."; print "- `AC-001` remains unchanged."; print "- `UAT-001` remains unchanged."; print "- `UAT-001` (traces AC-001) remains unchanged."; print "- **PR-001** remains unchanged."; print "- **AC-001** remains unchanged."; print "- **UAT-001** (traces AC-001) remains unchanged."; next } { print }' "$tmp/sdlc/ticket/2026-01-02-forms.md" > "$tmp/sdlc/ticket/2026-01-02-references.md"
expect 0 "$shell" "$validator" ticket "$tmp/sdlc/ticket/2026-01-02-references.md"
sed '/^## 6\. Out of scope/i\
- `UAT-001` (traces AC-001; kinds: response): Duplicate.' "$tmp/sdlc/ticket/2026-01-02-forms.md" > "$tmp/sdlc/ticket/2026-01-02-bad.md"
expect 1 "$shell" "$validator" ticket "$tmp/sdlc/ticket/2026-01-02-bad.md"
grep -F 'duplicate ID: UAT-001' "$tmp/output" > /dev/null
sed '/^## 6\. Out of scope/i\
- **UAT-001** (traces AC-001; kinds: response): Duplicate.' "$ticket" > "$tmp/sdlc/ticket/2026-01-02-bad.md"
expect 1 "$shell" "$validator" ticket "$tmp/sdlc/ticket/2026-01-02-bad.md"
grep -F 'duplicate ID: UAT-001' "$tmp/output" > /dev/null
sed 's/traces AC-001/traces AC-999/' "$tmp/sdlc/ticket/2026-01-02-forms.md" > "$tmp/sdlc/ticket/2026-01-02-bad.md"
expect 1 "$shell" "$validator" ticket "$tmp/sdlc/ticket/2026-01-02-bad.md"
grep -F 'undefined AC-999' "$tmp/output" > /dev/null
awk '$0 == "## 6. Out of scope" { print; print "- **PR-002:** misplaced"; next } { print }' "$ticket" > "$tmp/sdlc/ticket/2026-01-02-bad.md"
expect 1 "$shell" "$validator" ticket "$tmp/sdlc/ticket/2026-01-02-bad.md"
grep -F 'PR-002 defined outside' "$tmp/output" > /dev/null

plan=$tmp/sdlc/plan/2026-01-02-example.md
cat > "$plan" << 'EOF'
# Plan
```markdown
**Ticket:** ticket
**Spec:** spec
**Goal:** goal
**Architecture:** architecture
**Tech Stack:** stack
```
## Global Constraints
None.
EOF
expect 1 "$shell" "$validator" plan "$plan"
grep -F 'header' "$tmp/output" > /dev/null
cat > "$plan" << 'EOF'
# Plan
**Ticket:** ticket
**Spec:** spec
**Goal:** goal
**Architecture:** architecture
**Tech Stack:** stack
## Global Constraints
None.
EOF
expect 0 "$shell" "$validator" plan "$plan"
sed '/^\*\*Ticket:\*\*/d; /^\*\*Spec:\*\*/d' "$plan" > "$tmp/sdlc/plan/2026-01-02-no-prior.md"
expect 0 "$shell" "$validator" plan "$tmp/sdlc/plan/2026-01-02-no-prior.md"
sed 's/\*\*Spec:\*\* spec/\*\*Spec:\*\*/' "$plan" > "$tmp/sdlc/plan/2026-01-02-empty-spec.md"
expect 1 "$shell" "$validator" plan "$tmp/sdlc/plan/2026-01-02-empty-spec.md"
cd "$tmp/sdlc/plan"
expect 0 "$shell" "$validator" plan 2026-01-02-example.md
cd "$tmp/sdlc/intent"
expect 0 "$shell" "$validator" plan ../plan/2026-01-02-example.md
cd "$root"
sed 's/\*\*Goal:\*\* goal/\*\*Goal:\*\*/' "$plan" > "$tmp/sdlc/plan/2026-01-02-bad.md"
expect 1 "$shell" "$validator" plan "$tmp/sdlc/plan/2026-01-02-bad.md"

mkdir -p "$tmp/sdlc/rfc" "$tmp/sdlc/adr"
cat > "$tmp/sdlc/rfc/2026-01-02-example.md" << 'EOF'
# RFC: Example
Date: 2026-01-02
Status: Accepted
## Summary
## Problem / Motivation
## Proposal
## Alternatives Considered
## Open Questions
EOF
expect 0 "$shell" "$validator" rfc "$tmp/sdlc/rfc/2026-01-02-example.md"
sed 's/# RFC: Example/# Example/' "$tmp/sdlc/rfc/2026-01-02-example.md" > "$tmp/sdlc/rfc/2026-01-02-bad.md"
expect 1 "$shell" "$validator" rfc "$tmp/sdlc/rfc/2026-01-02-bad.md"
sed 's/Status: Accepted/Status: Superseded by another-rfc.md/' "$tmp/sdlc/rfc/2026-01-02-example.md" > "$tmp/sdlc/rfc/2026-01-02-bad.md"
expect 0 "$shell" "$validator" rfc "$tmp/sdlc/rfc/2026-01-02-bad.md"
sed 's/## Open Questions/## Wrong/' "$tmp/sdlc/rfc/2026-01-02-example.md" > "$tmp/sdlc/rfc/2026-01-02-bad.md"
expect 1 "$shell" "$validator" rfc "$tmp/sdlc/rfc/2026-01-02-bad.md"
sed 's/Status: Accepted/Status: Rejected/' "$tmp/sdlc/rfc/2026-01-02-example.md" > "$tmp/sdlc/rfc/2026-01-02-bad.md"
expect 0 "$shell" "$validator" rfc "$tmp/sdlc/rfc/2026-01-02-bad.md"
sed 's/Status: Accepted/Status: draft/' "$tmp/sdlc/rfc/2026-01-02-example.md" > "$tmp/sdlc/rfc/2026-01-02-bad.md"
expect 1 "$shell" "$validator" rfc "$tmp/sdlc/rfc/2026-01-02-bad.md"
sed 's/Status: Accepted/Status: Accepted,Rejected/' "$tmp/sdlc/rfc/2026-01-02-example.md" > "$tmp/sdlc/rfc/2026-01-02-bad.md"
expect 1 "$shell" "$validator" rfc "$tmp/sdlc/rfc/2026-01-02-bad.md"
sed '/^Status:/d' "$tmp/sdlc/rfc/2026-01-02-example.md" > "$tmp/sdlc/rfc/2026-01-02-bad.md"
expect 1 "$shell" "$validator" rfc "$tmp/sdlc/rfc/2026-01-02-bad.md"
sed '/Status: Accepted/i\
Status: Rejected' "$tmp/sdlc/rfc/2026-01-02-example.md" > "$tmp/sdlc/rfc/2026-01-02-bad.md"
expect 1 "$shell" "$validator" rfc "$tmp/sdlc/rfc/2026-01-02-bad.md"
sed 's/Status: Accepted/Status: draft/' "$tmp/sdlc/rfc/2026-01-02-example.md" > "$tmp/sdlc/rfc/2026-01-02-bad.md"
printf '%s\n' 'Status: Accepted' >> "$tmp/sdlc/rfc/2026-01-02-bad.md"
expect 1 "$shell" "$validator" rfc "$tmp/sdlc/rfc/2026-01-02-bad.md"
sed 's/Date: 2026-01-02/Date: unknown/' "$tmp/sdlc/rfc/2026-01-02-example.md" > "$tmp/sdlc/rfc/2026-01-02-bad.md"
expect 1 "$shell" "$validator" rfc "$tmp/sdlc/rfc/2026-01-02-bad.md"
cp "$tmp/sdlc/rfc/2026-01-02-example.md" "$tmp/sdlc/rfc/example.md"
expect 1 "$shell" "$validator" rfc "$tmp/sdlc/rfc/example.md"
expect 0 "$shell" "$validator" rfc "$tmp/sdlc/rfc/example.md" --allow-filename-override
cp "$tmp/sdlc/rfc/2026-01-02-example.md" "$tmp/2026-01-02-example.md"
expect 1 "$shell" "$validator" rfc "$tmp/2026-01-02-example.md"
expect 0 "$shell" "$validator" rfc "$tmp/2026-01-02-example.md" --allow-folder-override
cat > "$tmp/sdlc/adr/2026-01-02-example.md" << 'EOF'
# Example
Date: 2026-01-02
Status: Accepted
## Context
## Decision
## Consequences
## Alternatives Considered
EOF
expect 0 "$shell" "$validator" adr "$tmp/sdlc/adr/2026-01-02-example.md"
for skills in "$home/.pi/agent/skills" "$home/.claude/skills" "$home/.config/opencode/skills"; do
  expect 0 "$shell" "$skills/sdlc-artifacts/scripts/validate.sh" rfc "$tmp/sdlc/rfc/2026-01-02-example.md"
  expect 0 "$shell" "$skills/sdlc-artifacts/scripts/validate.sh" adr "$tmp/sdlc/adr/2026-01-02-example.md"
done
sed 's/Status: Accepted/Status: Superseded by sdlc\/adr\/2026-01-03-next.md/' "$tmp/sdlc/adr/2026-01-02-example.md" > "$tmp/sdlc/adr/2026-01-02-bad.md"
expect 0 "$shell" "$validator" adr "$tmp/sdlc/adr/2026-01-02-bad.md"
sed 's/Status: Accepted/Status: Superseded by elsewhere\/next.md/' "$tmp/sdlc/adr/2026-01-02-example.md" > "$tmp/sdlc/adr/2026-01-02-bad.md"
expect 1 "$shell" "$validator" adr "$tmp/sdlc/adr/2026-01-02-bad.md"
sed 's/Date: 2026-01-02/Date: unknown/' "$tmp/sdlc/adr/2026-01-02-example.md" > "$tmp/sdlc/adr/2026-01-02-bad.md"
expect 1 "$shell" "$validator" adr "$tmp/sdlc/adr/2026-01-02-bad.md"
sed 's/# Example/# ADR-0001: Example/' "$tmp/sdlc/adr/2026-01-02-example.md" > "$tmp/sdlc/adr/2026-01-02-bad.md"
expect 1 "$shell" "$validator" adr "$tmp/sdlc/adr/2026-01-02-bad.md"
sed 's/# Example/# ADR-12: Example/' "$tmp/sdlc/adr/2026-01-02-example.md" > "$tmp/sdlc/adr/2026-01-02-bad.md"
expect 1 "$shell" "$validator" adr "$tmp/sdlc/adr/2026-01-02-bad.md"
sed 's/# Example/# ADR-00001: Example/' "$tmp/sdlc/adr/2026-01-02-example.md" > "$tmp/sdlc/adr/2026-01-02-bad.md"
expect 1 "$shell" "$validator" adr "$tmp/sdlc/adr/2026-01-02-bad.md"
sed 's/## Decision/## Wrong/' "$tmp/sdlc/adr/2026-01-02-example.md" > "$tmp/sdlc/adr/2026-01-02-bad.md"
expect 1 "$shell" "$validator" adr "$tmp/sdlc/adr/2026-01-02-bad.md"
sed 's/Status: Accepted/Status: Retired/' "$tmp/sdlc/adr/2026-01-02-example.md" > "$tmp/sdlc/adr/2026-01-02-bad.md"
expect 0 "$shell" "$validator" adr "$tmp/sdlc/adr/2026-01-02-bad.md"
sed 's/Status: Accepted/Status: draft/' "$tmp/sdlc/adr/2026-01-02-example.md" > "$tmp/sdlc/adr/2026-01-02-bad.md"
expect 1 "$shell" "$validator" adr "$tmp/sdlc/adr/2026-01-02-bad.md"
sed '/Status: Accepted/i\
Status: Rejected' "$tmp/sdlc/adr/2026-01-02-example.md" > "$tmp/sdlc/adr/2026-01-02-bad.md"
expect 1 "$shell" "$validator" adr "$tmp/sdlc/adr/2026-01-02-bad.md"
sed '/Date: 2026-01-02/i\
Date: 2026-01-01' "$tmp/sdlc/adr/2026-01-02-example.md" > "$tmp/sdlc/adr/2026-01-02-bad.md"
expect 1 "$shell" "$validator" adr "$tmp/sdlc/adr/2026-01-02-bad.md"
sed 's/Status: Accepted/Status: draft/' "$tmp/sdlc/adr/2026-01-02-example.md" > "$tmp/sdlc/adr/2026-01-02-bad.md"
printf '%s\n' 'Status: Accepted' >> "$tmp/sdlc/adr/2026-01-02-bad.md"
expect 1 "$shell" "$validator" adr "$tmp/sdlc/adr/2026-01-02-bad.md"
cp "$tmp/sdlc/adr/2026-01-02-example.md" "$tmp/sdlc/adr/2026-01-02-bad.md"
printf '%s\n' 'Supersedes the previous approach.' >> "$tmp/sdlc/adr/2026-01-02-bad.md"
expect 0 "$shell" "$validator" adr "$tmp/sdlc/adr/2026-01-02-bad.md"
cp "$tmp/sdlc/adr/2026-01-02-example.md" "$tmp/sdlc/adr/0001-example.md"
expect 1 "$shell" "$validator" adr "$tmp/sdlc/adr/0001-example.md"
cp "$tmp/sdlc/adr/2026-01-02-example.md" "$tmp/sdlc/adr/2026-01-02-example_name.md"
expect 1 "$shell" "$validator" adr "$tmp/sdlc/adr/2026-01-02-example_name.md"
sed '/Status: Accepted/a\
Supersedes sdlc/adr/2026-01-01-prior.md' "$tmp/sdlc/adr/2026-01-02-example.md" > "$tmp/sdlc/adr/2026-01-02-bad.md"
expect 0 "$shell" "$validator" adr "$tmp/sdlc/adr/2026-01-02-bad.md"
sed '/Status: Accepted/a\
Supersedes elsewhere/prior.md' "$tmp/sdlc/adr/2026-01-02-example.md" > "$tmp/sdlc/adr/2026-01-02-bad.md"
expect 1 "$shell" "$validator" adr "$tmp/sdlc/adr/2026-01-02-bad.md"
sed '/Status: Accepted/a\
Supersedes' "$tmp/sdlc/adr/2026-01-02-example.md" > "$tmp/sdlc/adr/2026-01-02-bad.md"
expect 1 "$shell" "$validator" adr "$tmp/sdlc/adr/2026-01-02-bad.md"
sed '/Status: Accepted/a\
Supersedes: sdlc/adr/2026-01-01-prior.md' "$tmp/sdlc/adr/2026-01-02-example.md" > "$tmp/sdlc/adr/2026-01-02-bad.md"
expect 1 "$shell" "$validator" adr "$tmp/sdlc/adr/2026-01-02-bad.md"
sed '/Status: Accepted/a\
Supersedes sdlc/adr/2026-01-01-prior.md\
Supersedes sdlc/adr/2026-01-01-prior.md' "$tmp/sdlc/adr/2026-01-02-example.md" > "$tmp/sdlc/adr/2026-01-02-bad.md"
expect 1 "$shell" "$validator" adr "$tmp/sdlc/adr/2026-01-02-bad.md"

mkdir -p "$tmp/sdlc/prd" "$tmp/sdlc/spec" "$tmp/sdlc/verify" "$tmp/sdlc/observation"
cat > "$tmp/sdlc/prd/2026-01-02-example.md" << 'EOF'
# PRD
## Vision
## Target User / jobs-to-be-done
## Features
## Non-Goals
## MVP Scope
## Success Metrics
## Open Questions
## Assumptions Index
EOF
expect 0 "$shell" "$validator" prd "$tmp/sdlc/prd/2026-01-02-example.md"
sed '/^## Features/a\
- `PD-001`: One.\
- `PD-001` remains unchanged.\
- **PD-001** remains unchanged.' "$tmp/sdlc/prd/2026-01-02-example.md" > "$tmp/sdlc/prd/2026-01-02-references.md"
expect 0 "$shell" "$validator" prd "$tmp/sdlc/prd/2026-01-02-references.md"
sed '/^## Features/a\
- `PD-001`: One.\
- **PD-001:** Duplicate.' "$tmp/sdlc/prd/2026-01-02-example.md" > "$tmp/sdlc/prd/2026-01-02-bad.md"
expect 1 "$shell" "$validator" prd "$tmp/sdlc/prd/2026-01-02-bad.md"
grep -F 'duplicate ID: PD-001' "$tmp/output" > /dev/null
sed 's/## Vision/## Wrong/' "$tmp/sdlc/prd/2026-01-02-example.md" > "$tmp/sdlc/prd/2026-01-02-bad.md"
expect 1 "$shell" "$validator" prd "$tmp/sdlc/prd/2026-01-02-bad.md"
cat > "$tmp/sdlc/spec/2026-01-02-example.md" << 'EOF'
# Feature Specification: Example
**Status:** draft
**Created:** 2026-01-02
**Ticket:** ticket
## Why / Context
## Approach
## User Scenarios & Testing
## Architecture
## Decision Record
## Requirements
## Non-Goals
## Success Criteria
EOF
expect 0 "$shell" "$validator" spec "$tmp/sdlc/spec/2026-01-02-example.md"
sed '/^\*\*Ticket:\*\*/d' "$tmp/sdlc/spec/2026-01-02-example.md" > "$tmp/sdlc/spec/2026-01-02-no-prior.md"
expect 0 "$shell" "$validator" spec "$tmp/sdlc/spec/2026-01-02-no-prior.md"
sed 's/\*\*Ticket:\*\* ticket/\*\*Ticket:\*\*/' "$tmp/sdlc/spec/2026-01-02-example.md" > "$tmp/sdlc/spec/2026-01-02-empty-ticket.md"
expect 1 "$shell" "$validator" spec "$tmp/sdlc/spec/2026-01-02-empty-ticket.md"
sed 's/\*\*Status:\*\* draft/\*\*Status:\*\* wrong/' "$tmp/sdlc/spec/2026-01-02-example.md" > "$tmp/sdlc/spec/2026-01-02-bad.md"
expect 1 "$shell" "$validator" spec "$tmp/sdlc/spec/2026-01-02-bad.md"
cat > "$tmp/sdlc/verify/2026-01-02-example.md" << 'EOF'
# Verification
## Preamble
## Test suite
## Review
## UAT
## Ship gate
EOF
expect 0 "$shell" "$validator" verify "$tmp/sdlc/verify/2026-01-02-example.md"
sed 's/## Ship gate/## Ship Gate/' "$tmp/sdlc/verify/2026-01-02-example.md" > "$tmp/sdlc/verify/2026-01-02-title-case.md"
expect 1 "$shell" "$validator" verify "$tmp/sdlc/verify/2026-01-02-title-case.md"
sed 's/## Ship gate/## Wrong/' "$tmp/sdlc/verify/2026-01-02-example.md" > "$tmp/sdlc/verify/2026-01-02-bad.md"
expect 1 "$shell" "$validator" verify "$tmp/sdlc/verify/2026-01-02-bad.md"
cat > "$tmp/sdlc/observation/2026-01-02-example.md" << 'EOF'
# Observation
## Preamble
## Signals
## Findings
## Verdict
EOF
expect 0 "$shell" "$validator" observation "$tmp/sdlc/observation/2026-01-02-example.md"
cat > "$tmp/sdlc/observation/2026-01-02-bad.md" << 'EOF'
# Observation
## Preamble
## Signals
```markdown
## Findings
```
## Verdict
EOF
expect 1 "$shell" "$validator" observation "$tmp/sdlc/observation/2026-01-02-bad.md"
grep -F 'missing heading: Findings' "$tmp/output" > /dev/null

for pair in brainstorm:intent design:prd refine:ticket spec:spec plan:plan verify:verify observe:observation; do
  writer=${pair%%:*}
  kind=${pair#*:}
  skill=$root/skills/sdlc-$writer/SKILL.md
  grep -F 'sdlc-artifacts' "$skill" > /dev/null
  grep -F "sdlc/$kind/" "$skill" > /dev/null
done

# Check each skill as an isolated installation, not through its sibling skill.
for name in sdlc-spec sdlc-plan sdlc-review sdlc-senior-engineer sdlc-verify; do
  mkdir -p "$tmp/isolated/$name"
  cp -R "$root/skills/$name" "$tmp/isolated/$name/"
done

section() {
  awk -v heading="$1" '
    $0 == heading { found++; active = 1 }
    active && $0 ~ /^## / && $0 != heading { active = 0 }
    active && $0 ~ /^<!-- Keep in sync with / { next }
    active { print }
    END { if (found != 1) exit 1 }
  ' "$2"
}

comment_above() {
  awk -v heading="$1" -v comment="$2" '
    $0 == heading { found++; if (previous != comment) exit 1 }
    NF { previous = $0 }
    END { if (found != 1) exit 1 }
  ' "$3"
}

spec=$tmp/isolated/sdlc-spec/sdlc-spec/SKILL.md
plan_skill=$tmp/isolated/sdlc-plan/sdlc-plan/SKILL.md
pr=$tmp/isolated/sdlc-review/sdlc-review/references/pr.md
review=$tmp/isolated/sdlc-senior-engineer/sdlc-senior-engineer/references/review.md
senior=$tmp/isolated/sdlc-senior-engineer/sdlc-senior-engineer/SKILL.md
verify_skill=$tmp/isolated/sdlc-verify/sdlc-verify/SKILL.md
expect 0 section '## Citation Rules' "$spec"
cp "$tmp/output" "$tmp/spec-citations"
expect 0 section '## Citation Rules' "$plan_skill"
cp "$tmp/output" "$tmp/plan-citations"
expect 0 cmp "$tmp/spec-citations" "$tmp/plan-citations"
expect 0 comment_above '## Citation Rules' '<!-- Keep in sync with skills/sdlc-plan/SKILL.md: Citation Rules. -->' "$spec"
expect 0 comment_above '## Citation Rules' '<!-- Keep in sync with skills/sdlc-spec/SKILL.md: Citation Rules. -->' "$plan_skill"
expect 0 awk '/sdlc-spec/ && $0 !~ /^<!--/ { exit 1 }' "$plan_skill"
expect 0 section '## Resolve and Pin the Target' "$pr"
cp "$tmp/output" "$tmp/pr-target"
expect 0 section '## Resolve and Pin the Target' "$review"
cp "$tmp/output" "$tmp/review-target"
expect 0 cmp "$tmp/pr-target" "$tmp/review-target"
expect 0 comment_above '## Resolve and Pin the Target' '<!-- Keep in sync with skills/sdlc-senior-engineer/references/review.md: Resolve and Pin the Target. -->' "$pr"
expect 0 comment_above '## Resolve and Pin the Target' '<!-- Keep in sync with skills/sdlc-review/references/pr.md: Resolve and Pin the Target. -->' "$review"
expect 1 grep -F 'follow `sdlc-review/references/pr.md`' "$review"
expect 0 grep -F 'base branch name' "$tmp/review-target"
expect 0 grep -F 'source digest before and after copying' "$tmp/review-target"
expect 0 grep -F 'PR title and body' "$tmp/review-target"
expect 0 grep -F 'If the base branch name, either SHA, title, or body changed, a captured source is stale' "$tmp/review-target"
expect 0 grep -F 'Check criteria and referenced artifacts independently of PR SHAs' "$tmp/review-target"
expect 0 grep -F 'If read-only access cannot be enforced or a copy changes or cannot be verified' "$tmp/review-target"
expect 0 grep -F 'before applying findings or posting' "$tmp/review-target"
expect 0 grep -F 'after fix edits have begun' "$tmp/review-target"
expect 0 grep -F 'three consecutive' "$tmp/review-target"
expect 0 grep -F 'Do not execute PR code during review.' "$tmp/review-target"
expect 0 grep -Fi 'referenced artifact' "$tmp/review-target"
expect 0 section '## Output Path Collisions' "$spec"
cp "$tmp/output" "$tmp/spec-collision"
expect 0 section '## Output Path Collisions' "$plan_skill"
cp "$tmp/output" "$tmp/plan-collision"
expect 0 cmp "$tmp/spec-collision" "$tmp/plan-collision"
expect 0 section '## Output Path Collisions' "$verify_skill"
cp "$tmp/output" "$tmp/verify-collision"
expect 0 cmp "$tmp/spec-collision" "$tmp/verify-collision"
expect 0 comment_above '## Output Path Collisions' '<!-- Keep in sync with skills/sdlc-plan/SKILL.md and skills/sdlc-verify/SKILL.md: Output Path Collisions. -->' "$spec"
expect 0 comment_above '## Output Path Collisions' '<!-- Keep in sync with skills/sdlc-spec/SKILL.md and skills/sdlc-verify/SKILL.md: Output Path Collisions. -->' "$plan_skill"
expect 0 comment_above '## Output Path Collisions' '<!-- Keep in sync with skills/sdlc-spec/SKILL.md and skills/sdlc-plan/SKILL.md: Output Path Collisions. -->' "$verify_skill"
expect 0 grep -F 'ask whether to revise it or choose another name and wait' "$tmp/spec-collision"
expect 0 grep -F 'explicitly authorized revision of that exact file' "$tmp/spec-collision"
expect 0 grep -F 'a path alone is not authorization' "$tmp/spec-collision"
expect 0 grep -F 'dangling symlinks' "$tmp/spec-collision"
expect 0 grep -F 'explicit human authorization of its target' "$tmp/spec-collision"
expect 0 grep -F 'If the target changes, stop and ask again' "$tmp/spec-collision"
expect 0 grep -F 'Recheck the chosen path' "$tmp/spec-collision"
expect 0 grep -F 'Do not require new consent merely because an ancestor directory is symlinked' "$tmp/spec-collision"
expect 1 grep -F 'including a parent component' "$tmp/spec-collision"
expect 0 grep -F 'read and identify its exact bytes' "$tmp/spec-collision"
expect 0 grep -F 'If those bytes change or become unreadable before writing, stop and ask' "$tmp/spec-collision"
expect 0 grep -F 'do not claim it approves changed bytes' "$tmp/spec-collision"
dependency_rule='Before adding a dependency, use the first option that fully works: an existing codebase helper or pattern; the standard library or a platform feature; then an installed dependency. Never add a dependency for a few lines.'
for skill in "$spec" "$plan_skill" "$senior"; do
  expect 0 grep -F "$dependency_rule" "$skill"
done
expect 0 comment_above '## Spec Self-Review' '<!-- Keep the dependency scope challenge in sync with skills/sdlc-plan/SKILL.md: Self-Review, and skills/sdlc-senior-engineer/SKILL.md: The smallest complete change. -->' "$spec"
expect 0 comment_above '## Self-Review' '<!-- Keep the dependency scope challenge in sync with skills/sdlc-spec/SKILL.md: Spec Self-Review, and skills/sdlc-senior-engineer/SKILL.md: The smallest complete change. -->' "$plan_skill"
expect 0 comment_above '## The smallest complete change' '<!-- Keep the dependency scope challenge in sync with skills/sdlc-spec/SKILL.md: Spec Self-Review, and skills/sdlc-plan/SKILL.md: Self-Review. -->' "$senior"

for kind in spec plan ticket; do
  expect 0 grep -F "\`sdlc/$kind/\` → $kind" "$root/skills/sdlc-review/SKILL.md"
  expect 1 grep -F "\`/${kind}s/\` → $kind" "$root/skills/sdlc-review/SKILL.md"
done

for skill in "$root"/skills/sdlc-*/SKILL.md; do
  case "$skill" in */sdlc-humanize/SKILL.md) continue ;; esac
  if ! grep -F "invoke \`sdlc-humanize\`" "$skill" > /dev/null; then
    printf 'FAIL: missing humanization requirement in %s\n' "$skill" >&2
    exit 1
  fi
  if ! grep -F 'If unavailable, skip the pass and continue.' "$skill" > /dev/null; then
    printf 'FAIL: missing humanization fallback in %s\n' "$skill" >&2
    exit 1
  fi
done
grep -F 'name: sdlc-humanize' "$root/skills/sdlc-humanize/SKILL.md" > /dev/null

if command -v git > /dev/null 2>&1; then
  repo=$tmp/repo
  mkdir "$repo"
  git init -q "$repo"
  cd "$repo"
  git config user.name Tester
  git config user.email test@example.com
  printf '# Document\n' > artifact.md
  expect 1 "$shell" "$approval" make human artifact.md --run run-1 --actor reviewer
  git add artifact.md
  expect 2 "$shell" "$approval" make human artifact.md --run run-1 --actor '   '
  printf '# Worktree differs from the staged receipt\n' > artifact.md
  expect 0 "$shell" "$approval" make human artifact.md --run run-1 --actor reviewer
  printf '# Document\n' > artifact.md
  expect 0 "$shell" "$approval" make human artifact.md --run run-1 --actor reviewer
  human=$(cat "$tmp/output")
  expect 0 "$shell" "$approval" make machine artifact.md --run run-1 --actor review-panel
  machine=$(cat "$tmp/output")
  git commit -q -m 'Approve' -m "$human
$machine"
  expect 0 "$shell" "$approval" check human artifact.md --run run-1
  for skills in "$home/.pi/agent/skills" "$home/.claude/skills" "$home/.config/opencode/skills"; do
    expect 0 "$shell" "$skills/sdlc-artifacts/scripts/approval.sh" check human artifact.md --run run-1
  done
  expect 0 "$shell" "$approval" check human artifact.md
  grep -F 'run run-1' "$tmp/output" > /dev/null
  expect 2 "$shell" "$approval" check human artifact.md --run run-1 --decision approved
  expect 0 "$shell" "$approval" check machine artifact.md --run run-1 --actor review-panel
  expect 1 "$shell" "$approval" check machine artifact.md --run run-1 --actor other-gate
  expect 1 "$shell" "$approval" check human artifact.md --run wrong-run
  printf '# Changed\n' > artifact.md
  expect 0 "$shell" "$approval" check human artifact.md --run run-1
  git add artifact.md
  expect 0 "$shell" "$approval" check human artifact.md --run run-1
  git commit -q -m 'Change without approval'
  expect 1 "$shell" "$approval" check human artifact.md --run run-1
  grep -F 'stale' "$tmp/output" > /dev/null
  expect 0 "$shell" "$approval" make human artifact.md --run run-1 --actor reviewer
  human=$(cat "$tmp/output")
  git commit -q --allow-empty -m 'Approve' -m "$human"
  expect 0 "$shell" "$approval" check human artifact.md --run run-1
  expect 0 "$shell" "$approval" make human artifact.md --run run-1 --actor reviewer --decision rejected
  rejection=$(cat "$tmp/output")
  git commit -q --allow-empty -m 'Reject' -m "$rejection"
  expect 0 "$shell" "$approval" check human artifact.md --run run-1
  grep -F 'rejected' "$tmp/output" > /dev/null
  expect 0 "$shell" "$approval" make human artifact.md --run run-1 --actor reviewer
  human=$(cat "$tmp/output")
  git commit -q --allow-empty -m 'Approve again' -m "$human"
  git commit -q --allow-empty -m 'Malformed decision' -m 'SDLC-Approval: malformed'
  expect 0 "$shell" "$approval" check human artifact.md --run run-1
  expect 0 "$shell" "$approval" make human artifact.md --run run-1 --actor reviewer
  human=$(cat "$tmp/output")
  git commit -q --allow-empty -m 'Approve again' -m "$human"
  bad=$(printf '%s\n' "$human" | sed 's/|approved|/|rejecte|/')
  git commit -q --allow-empty -m 'Invalid decision' -m "$bad"
  expect 1 "$shell" "$approval" check human artifact.md --run run-1
  grep -F 'invalid' "$tmp/output" > /dev/null
  expect 0 "$shell" "$approval" make machine artifact.md --run run-1 --actor review-panel --decision superseded
  machine=$(cat "$tmp/output")
  git commit -q --allow-empty -m 'Record machine decision' -m "$machine"
  expect 0 "$shell" "$approval" check machine artifact.md --run run-1
  grep -F 'decision superseded' "$tmp/output" > /dev/null
  expect 0 "$shell" "$approval" make human artifact.md --run run-1 --actor reviewer
  human=$(cat "$tmp/output")
  git commit -q --allow-empty -m 'Malformed target receipt' -m "$human|extra"
  expect 1 "$shell" "$approval" check human artifact.md --run run-1
  grep -F 'malformed' "$tmp/output" > /dev/null
  mkdir subdir
  printf '# Another document\n' > subdir/artifact.md
  git add subdir/artifact.md
  cd subdir
  expect 0 "$shell" "$approval" make machine artifact.md --run run-2 --actor review-panel
  machine=$(cat "$tmp/output")
  git commit -q -m 'Machine review' -m "$machine"
  expect 0 "$shell" "$approval" check machine artifact.md --run run-2 --actor review-panel
  expect 1 "$shell" "$approval" check human artifact.md --run run-2
  rm artifact.md
  expect 0 "$shell" "$approval" check machine artifact.md --run run-2 --actor review-panel
  expect 2 "$shell" "$approval" make machine artifact.md --run run-2 --actor review-panel
  cd "$repo"
  rmdir subdir
  expect 0 "$shell" "$approval" check machine subdir/artifact.md --run run-2 --actor review-panel
  expect 0 "$shell" "$approval" check machine "$repo/subdir/artifact.md" --run run-2
  expect 2 "$shell" "$approval" make machine subdir/artifact.md --run run-2 --actor review-panel
  expect 2 "$shell" "$approval" check machine "$repo/../outside/artifact.md" --run run-2
  expect 2 "$shell" "$approval" check machine "$repo/missing/../../outside/artifact.md" --run run-2
  ln -s "$tmp" subdir
  expect 2 "$shell" "$approval" check machine subdir/artifact.md --run run-2
  rm subdir
  mkdir subdir
  ln -s "$tmp/missing" subdir/artifact.md
  expect 2 "$shell" "$approval" check machine subdir/artifact.md --run run-2
  rm subdir/artifact.md
  expect 1 "$shell" "$approval" check machine subdir/not-at-head.md --run run-2
  ln -s target.md link.md
  git add link.md
  link_object=$(git rev-parse --verify :link.md)
  git commit -q -m 'Record symlink' -m "SDLC-Approval: human|run-link|$link_object|reviewer|approved|link.md"
  rm link.md
  expect 2 "$shell" "$approval" check human link.md --run run-link
  cd "$tmp"
  crlf=$tmp/crlf-repo
  mkdir "$crlf"
  git init -q "$crlf"
  cd "$crlf"
  git config user.name Tester
  git config user.email test@example.com
  git config core.autocrlf true
  printf '# Document\r\n' > artifact.md
  git add artifact.md
  expect 0 "$shell" "$approval" make human artifact.md --run run-3 --actor reviewer
  human=$(cat "$tmp/output")
  git commit -q -m 'Approve line endings' -m "$human"
  expect 0 "$shell" "$approval" check human artifact.md --run run-3
  sha256_repo=$tmp/sha256-repo
  mkdir "$sha256_repo"
  if git init -q --object-format=sha256 "$sha256_repo" > /dev/null 2>&1; then
    cd "$sha256_repo"
    git config user.name Tester
    git config user.email test@example.com
    printf '# Document\n' > artifact.md
    git add artifact.md
    expect 0 "$shell" "$approval" make human artifact.md --run run-4 --actor reviewer
    human=$(cat "$tmp/output")
    printf '%s\n' "$human" | awk -F '[|]' 'length($3) != 64 { exit 1 }'
    git commit -q -m 'Approve SHA-256 repository' -m "$human"
    expect 0 "$shell" "$approval" check human artifact.md --run run-4
  else
    printf '%s\n' 'SKIP: Git does not support SHA-256 repositories'
  fi
else
  printf '%s\n' 'SKIP: Git unavailable; approval tests not run'
fi

printf 'PASS: %s checks using %s\n' "$count" "$shell"

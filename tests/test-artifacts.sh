#!/bin/sh
set -eu

root=$(CDPATH='' cd -P "$(dirname "$0")/.." && pwd -P)
validator=$root/skills/sdlc-artifacts/scripts/validate.sh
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

for script in validate.sh validate.awk; do
  expect 0 test -f "$root/skills/sdlc-artifacts/scripts/$script"
  expect 1 test -e "$root/skills/sdlc-artifacts/$script"
done
expect 0 test -f "$root/skills/sdlc-artifacts/references/contract.psv"
expect 1 test -e "$root/skills/sdlc-artifacts/contract.psv"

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

for pair in brainstorm:intent design:prd rfc:rfc adr:adr refine:ticket spec:spec plan:plan verify:verify observe:observation; do
  writer=${pair%%:*}
  kind=${pair#*:}
  skill=$root/skills/sdlc-$writer/SKILL.md
  grep -F 'sdlc-artifacts' "$skill" > /dev/null
  grep -F "sdlc/$kind/" "$skill" > /dev/null
done

shared=$root/skills/sdlc-artifacts/references/shared-rules.md
expect 0 test -f "$shared"
for heading in '## Citation Rules' '## Artifact Naming' '## Output Path Collisions' '## Dependency Rule' '## Resolve and Pin the Target'; do
  expect 0 grep -F "$heading" "$shared"
done
for rule in 'Point at existing code; do not reproduce it.' 'working tree (uncommitted)' 'Slug derivation.' 'If the slug is empty, ask the human for a different title' 'Never add a numbered prefix or a random or collision suffix' 'local state, not an artifact, and is never tracked' 'Date semantics.' 'first-creation date' 'never rename an artifact or change its date to the revision date' 'Collision handling.' 'complete slug matches the new slug exactly' 'Never write a second file for the same slug' 'Treat existing files, existing or dangling symlinks, and other nonregular destinations as occupied' 'Never write to another nonregular destination' 'Make the copies read-only to every reviewer' 'if read-only access or verification cannot be enforced' 'missing or unreadable' 'unstable during capture' 'for a one-shot review, withhold a ship verdict' 'Before adding a dependency, use the first option that fully works' 'Resolve the requested open pull request' 'Do not execute PR code during review'; do
  expect 0 grep -F "$rule" "$shared"
done
for skill in sdlc-spec sdlc-plan sdlc-verify sdlc-refine sdlc-observe sdlc-brainstorm sdlc-design sdlc-rfc sdlc-adr; do
  expect 0 grep -F 'references/shared-rules.md' "$root/skills/$skill/SKILL.md"
done
expect 0 grep -F 'references/shared-rules.md' "$root/skills/sdlc-review/SKILL.md"
expect 0 grep -F 'references/shared-rules.md' "$root/skills/sdlc-review/references/pr.md"
expect 0 grep -F 'references/shared-rules.md' "$root/skills/sdlc-senior-engineer/references/review.md"
expect 0 grep -F 'references/shared-rules.md' "$root/skills/sdlc-senior-engineer/SKILL.md"
expect 1 grep -F 'collision-suffixed' "$root/skills/sdlc-brainstorm/SKILL.md"
expect 1 grep -F 'never overwrite or add a suffix' "$root/skills/sdlc-brainstorm/SKILL.md"
expect 1 grep -F 'Derive the slug by lowercasing' "$root/skills/sdlc-adr/SKILL.md"
expect 1 grep -F 'dated the day the ADR is written' "$root/skills/sdlc-adr/SKILL.md"
expect 1 grep -F 'Never use a numbered ADR sequence prefix' "$root/skills/sdlc-adr/SKILL.md"
expect 1 grep -F 'Follow the shared Artifact Naming and Output Path Collisions rules for slug derivation' "$root/skills/sdlc-adr/SKILL.md"
expect 1 grep -F 'On a different date, the same slug can name' "$root/skills/sdlc-adr/SKILL.md"
expect 1 grep -F 'Derive the slug by lowercasing' "$root/skills/sdlc-rfc/SKILL.md"
expect 1 grep -F 'Treat a leading `RFC:`' "$root/skills/sdlc-rfc/SKILL.md"
expect 1 grep -F 'create a second file for a colliding slug' "$root/skills/sdlc-rfc/SKILL.md"
expect 1 grep -F 'On a different date, the same slug can name' "$root/skills/sdlc-rfc/SKILL.md"
expect 1 grep -F 'Slug normalization is stable' "$root/skills/sdlc-design/SKILL.md"
expect 1 grep -F 'The filename date is the date of FIRST creation' "$root/skills/sdlc-design/SKILL.md"
expect 1 grep -F 'may put the ledger in git' "$root/skills/sdlc-implement/SKILL.md"
expect 1 grep -F 'never stage it without explicit authorization' "$root/skills/sdlc-implement/SKILL.md"
expect 0 grep -F 'never stage, commit, or push it' "$root/skills/sdlc-implement/SKILL.md"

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

printf 'PASS: %s checks using %s\n' "$count" "$shell"

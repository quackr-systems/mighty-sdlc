import json
import re
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
VALIDATOR = ROOT / "skills/sdlc-artifacts/validate.py"
CONTRACT = ROOT / "skills/sdlc-artifacts/contract.json"
APPROVAL = ROOT / "skills/sdlc-artifacts/approval.py"


class ArtifactContractTests(unittest.TestCase):
    def run_validator(self, kind, path, *flags):
        return subprocess.run(
            [sys.executable, str(VALIDATOR), kind, str(path), *flags],
            text=True,
            capture_output=True,
        )

    def test_contract_covers_every_artifact_writer(self):
        contract = json.loads(CONTRACT.read_text())
        self.assertEqual(set(contract), {"intent", "prd", "ticket", "spec", "plan", "verify", "observation"})

    def test_valid_intent_and_missing_section(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "sdlc/intent/2026-01-02-example.md"
            path.parent.mkdir(parents=True)
            path.write_text("---\nauthor: User\ndate: 2026-01-02\nstatus: draft\n---\n# Idea\n\n## Problem\nA problem.\n\n## Proposed outcome\nA result.\n\n## User stories\nA user.\n\n## Edge cases\nNone.\n\n## Affected users and systems\nUsers.\n\n## Constraints\nNone.\n\n## Open questions\nNone.\n\n## Assumptions ledger\nNone.\n\n## Alternatives considered and rejected\nNone.\n")
            self.assertEqual(self.run_validator("intent", path).returncode, 0)
            path.write_text(path.read_text().replace("## Problem", "## Wrong"))
            result = self.run_validator("intent", path)
            self.assertEqual(result.returncode, 1, result.stderr)
            self.assertIn("Problem", result.stdout)

    def test_bad_path_fails_and_explicit_override_is_allowed(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "custom-name.md"
            path.write_text("# Plan\n\n**Ticket:** ticket\n\n**Spec:** spec\n\n**Goal:** goal\n\n**Architecture:** architecture\n\n**Tech Stack:** stack\n\n## Global Constraints\nNone.\n")
            self.assertEqual(self.run_validator("plan", path).returncode, 1)
            self.assertEqual(self.run_validator("plan", path, "--allow-folder-override").returncode, 1)
            self.assertEqual(self.run_validator("plan", path, "--allow-filename-override").returncode, 1)
            self.assertEqual(self.run_validator("plan", path, "--allow-folder-override", "--allow-filename-override").returncode, 0)

    def test_duplicate_defined_ids_are_rejected_but_references_are_not(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "sdlc/ticket/2026-01-02-example.md"
            path.parent.mkdir(parents=True)
            path.write_text("# Ticket\n\n## 1. Prerequisite artifacts\nPRD\n\n## 2. Problem / context\nProblem\n\n## 3. Product requirements\n- **PR-001:** Work\n\n## 4. Acceptance criteria - Given/When/Then\n- **AC-001:** Given work for PR-001, when done, then result.\n\n## 5. UAT cases\n- **UAT-001** (traces AC-001; kinds: response): verify.\n\n## 6. Out of scope\nNone.\n")
            self.assertEqual(self.run_validator("ticket", path).returncode, 0)
            path.write_text(path.read_text().replace("- **PR-001:** Work", "- **PR-001:** Work\n- **PR-001:** Other"))
            result = self.run_validator("ticket", path)
            self.assertEqual(result.returncode, 1)
            self.assertIn("PR-001", result.stdout)

    def test_usage_error_is_distinct_from_invalid_document(self):
        self.assertEqual(self.run_validator("unknown", ROOT / "missing.md").returncode, 2)

    def test_every_writer_calls_the_shared_validator(self):
        contract = json.loads(CONTRACT.read_text())
        writers = {"brainstorm": "intent", "design": "prd", "refine": "ticket", "spec": "spec", "plan": "plan", "verify": "verify", "observe": "observation"}
        for writer, kind in writers.items():
            with self.subTest(writer=writer):
                text = (ROOT / f"skills/sdlc-{writer}/SKILL.md").read_text()
                self.assertIn("sdlc-artifacts", text)
                self.assertIn("validate", text.lower())
                self.assertIn(contract[kind]["folder"] + "/", text)
                for heading in contract[kind]["headings"]:
                    self.assertIn(heading, text, f"{writer} does not describe {heading}")

    def test_command_skill_references_exist(self):
        for path in (ROOT / "commands").glob("*.md"):
            for name in re.findall(r"`(sdlc-[a-z-]+)`", path.read_text()):
                with self.subTest(command=path.name, skill=name):
                    self.assertTrue((ROOT / "skills" / name / "SKILL.md").is_file())

    def test_prd_spec_and_verify_contracts_accept_and_reject_documents(self):
        fixtures = {
            "prd": ("# PRD\n", ["Vision", "Target User / jobs-to-be-done", "Features", "Non-Goals", "MVP Scope", "Success Metrics", "Open Questions", "Assumptions Index"]),
            "spec": ("# Feature Specification: Example\n\n**Status:** draft\n**Created:** 2026-01-02\n**Ticket:** sdlc/ticket/example.md\n", ["Why / Context", "Approach", "User Scenarios & Testing", "Architecture", "Decision Record", "Requirements", "Non-Goals", "Success Criteria"]),
            "verify": ("# Verification\n", ["Preamble", "Test suite", "Review", "UAT", "Ship gate"]),
        }
        with tempfile.TemporaryDirectory() as tmp:
            for kind, (header, headings) in fixtures.items():
                with self.subTest(kind=kind):
                    path = Path(tmp) / "sdlc" / kind / "2026-01-02-example.md"
                    path.parent.mkdir(parents=True, exist_ok=True)
                    document = header + "".join(f"\n## {heading}\nContent.\n" for heading in headings)
                    path.write_text(document)
                    result = self.run_validator(kind, path)
                    self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
                    path.write_text(document.replace("## " + headings[0], "## Incorrect", 1))
                    result = self.run_validator(kind, path)
                    self.assertEqual(result.returncode, 1, result.stdout + result.stderr)
                    self.assertIn(headings[0], result.stdout)

    def test_writer_templates_include_required_headers(self):
        contract = json.loads(CONTRACT.read_text())
        for kind in ("spec", "plan"):
            text = (ROOT / f"skills/sdlc-{kind}/SKILL.md").read_text()
            for header in contract[kind]["headers"]:
                with self.subTest(kind=kind, header=header):
                    self.assertIn(f"**{header}:**", text)

    def test_fenced_examples_cannot_satisfy_required_headings(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "sdlc/observation/2026-01-02-example.md"
            path.parent.mkdir(parents=True)
            path.write_text("# Report\n\n## Preamble\nContext\n\n## Signals\nNone.\n\n```markdown\n## Findings\nNone.\n```\n\n## Verdict\nHealthy.\n")
            result = self.run_validator("observation", path)
            self.assertEqual(result.returncode, 1)
            self.assertIn("Findings", result.stdout)

    def test_fenced_examples_cannot_satisfy_required_headers(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "sdlc/plan/2026-01-02-example.md"
            path.parent.mkdir(parents=True)
            path.write_text("# Plan\n\n```markdown\n**Ticket:** ticket\n**Spec:** spec\n**Goal:** goal\n**Architecture:** architecture\n**Tech Stack:** stack\n```\n\n## Global Constraints\nNone.\n")
            result = self.run_validator("plan", path)
            self.assertEqual(result.returncode, 1, result.stdout)
            self.assertIn("header", result.stdout)

    def test_invalid_intent_status_is_rejected(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "sdlc/intent/2026-01-02-example.md"
            path.parent.mkdir(parents=True)
            path.write_text("---\nauthor: User\ndate: 2026-01-02\nstatus: approved\n---\n# Idea\n")
            result = self.run_validator("intent", path)
            self.assertEqual(result.returncode, 1)
            self.assertIn("status", result.stdout)

    def test_ticket_floor_requires_each_id_kind(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "sdlc/ticket/2026-01-02-example.md"
            path.parent.mkdir(parents=True)
            path.write_text("# Ticket\n\n## 1. Prerequisite artifacts\nPRD\n\n## 2. Problem / context\nProblem\n\n## 3. Product requirements\n- **PR-001:** Work\n\n## 4. Acceptance criteria - Given/When/Then\nNone.\n\n## 5. UAT cases\nNone.\n\n## 6. Out of scope\nNone.\n")
            result = self.run_validator("ticket", path)
            self.assertEqual(result.returncode, 1, result.stdout)
            self.assertIn("AC", result.stdout)
            self.assertIn("UAT", result.stdout)

    def test_ticket_rejects_dangling_links_and_missing_observation_kind(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "sdlc/ticket/2026-01-02-example.md"
            path.parent.mkdir(parents=True)
            path.write_text("# Ticket\n\n## 1. Prerequisite artifacts\nPRD\n\n## 2. Problem / context\nProblem\n\n## 3. Product requirements\n- **PR-001:** Work\n\n## 4. Acceptance criteria - Given/When/Then\n- **AC-001:** Given PR-999, when done, then result.\n\n## 5. UAT cases\n- **UAT-001** (traces AC-999): verify.\n\n## 6. Out of scope\nNone.\n")
            result = self.run_validator("ticket", path)
            self.assertEqual(result.returncode, 1, result.stdout)
            self.assertIn("PR-999", result.stdout)
            self.assertIn("AC-999", result.stdout)
            self.assertIn("kinds", result.stdout)

    def test_commit_trailers_pin_human_and_machine_approval(self):
        with tempfile.TemporaryDirectory() as tmp:
            repo = Path(tmp)
            subprocess.run(["git", "init", "-q", str(repo)], check=True)
            path = repo / "artifact.md"
            path.write_text("# Approved\n")
            def approval(*args):
                return subprocess.run([sys.executable, str(APPROVAL), *args], cwd=repo, text=True, capture_output=True)
            subprocess.run(["git", "add", "artifact.md"], cwd=repo, check=True)
            human = approval("make", "human", "artifact.md", "--run", "2026-01-02-example", "--actor", "reviewer")
            machine = approval("make", "machine", "artifact.md", "--run", "2026-01-02-example", "--actor", "review-panel")
            self.assertEqual(human.returncode, 0, human.stderr)
            self.assertEqual(machine.returncode, 0, machine.stderr)
            subprocess.run(["git", "-c", "user.name=Test", "-c", "user.email=test@example.com", "commit", "-q", "-m", "Approve artifact", "-m", human.stdout.strip() + "\n" + machine.stdout.strip()], cwd=repo, check=True)
            self.assertEqual(approval("check", "human", "artifact.md", "--run", "2026-01-02-example").returncode, 0)
            self.assertEqual(approval("check", "machine", "artifact.md", "--run", "2026-01-02-example", "--actor", "review-panel").returncode, 0)
            self.assertEqual(approval("check", "machine", "artifact.md", "--run", "2026-01-02-example", "--actor", "different-gate").returncode, 1)
            discovered = approval("check", "human", "artifact.md")
            self.assertEqual(discovered.returncode, 0, discovered.stderr)
            self.assertIn("2026-01-02-example", discovered.stdout)
            self.assertNotEqual(approval("check", "human", "artifact.md", "--run", "wrong-run").returncode, 0)
            path.write_text("# Changed\n")
            self.assertNotEqual(approval("check", "human", "artifact.md", "--run", "2026-01-02-example").returncode, 0)
            subprocess.run(["git", "add", "artifact.md"], cwd=repo, check=True)
            self.assertNotEqual(approval("check", "human", "artifact.md", "--run", "2026-01-02-example").returncode, 0)

    def test_machine_approval_does_not_satisfy_human_gate(self):
        with tempfile.TemporaryDirectory() as tmp:
            repo = Path(tmp)
            subprocess.run(["git", "init", "-q", str(repo)], check=True)
            (repo / "artifact.md").write_text("# Document\n")
            subprocess.run(["git", "add", "artifact.md"], cwd=repo, check=True)
            result = subprocess.run([sys.executable, str(APPROVAL), "make", "machine", "artifact.md", "--run", "run-1", "--actor", "review-panel"], cwd=repo, text=True, capture_output=True)
            self.assertEqual(result.returncode, 0, result.stderr)
            subprocess.run(["git", "-c", "user.name=Test", "-c", "user.email=test@example.com", "commit", "-q", "-m", "Review artifact", "-m", result.stdout.strip()], cwd=repo, check=True)
            check = subprocess.run([sys.executable, str(APPROVAL), "check", "human", "artifact.md", "--run", "run-1"], cwd=repo, text=True, capture_output=True)
            self.assertEqual(check.returncode, 1)

    def test_approval_check_works_from_a_subdirectory(self):
        with tempfile.TemporaryDirectory() as tmp:
            repo = Path(tmp)
            subprocess.run(["git", "init", "-q", str(repo)], check=True)
            nested = repo / "nested"
            nested.mkdir()
            (nested / "artifact.md").write_text("# Document\n")
            subprocess.run(["git", "add", "nested/artifact.md"], cwd=repo, check=True)
            make = subprocess.run([sys.executable, str(APPROVAL), "make", "human", "artifact.md", "--run", "run-1", "--actor", "reviewer"], cwd=nested, text=True, capture_output=True)
            self.assertEqual(make.returncode, 0, make.stderr)
            subprocess.run(["git", "-c", "user.name=Test", "-c", "user.email=test@example.com", "commit", "-q", "-m", "Approve artifact", "-m", make.stdout.strip()], cwd=repo, check=True)
            check = subprocess.run([sys.executable, str(APPROVAL), "check", "human", "artifact.md", "--run", "run-1"], cwd=nested, text=True, capture_output=True)
            self.assertEqual(check.returncode, 0, check.stdout + check.stderr)

    def test_existing_committed_artifact_can_be_approved_without_editing_it(self):
        with tempfile.TemporaryDirectory() as tmp:
            repo = Path(tmp)
            subprocess.run(["git", "init", "-q", str(repo)], check=True)
            (repo / "artifact.md").write_text("# Document\n")
            subprocess.run(["git", "add", "artifact.md"], cwd=repo, check=True)
            git_commit = ["git", "-c", "user.name=Test", "-c", "user.email=test@example.com", "commit", "-q"]
            subprocess.run([*git_commit, "-m", "Add document"], cwd=repo, check=True)
            make = subprocess.run([sys.executable, str(APPROVAL), "make", "human", "artifact.md", "--run", "run-1", "--actor", "reviewer"], cwd=repo, text=True, capture_output=True)
            self.assertEqual(make.returncode, 0, make.stderr)
            subprocess.run([*git_commit, "--allow-empty", "-m", "Approve document", "-m", make.stdout.strip()], cwd=repo, check=True)
            check = subprocess.run([sys.executable, str(APPROVAL), "check", "human", "artifact.md", "--run", "run-1"], cwd=repo, text=True, capture_output=True)
            self.assertEqual(check.returncode, 0, check.stdout + check.stderr)

    def test_newer_human_rejection_invalidates_approval(self):
        with tempfile.TemporaryDirectory() as tmp:
            repo = Path(tmp)
            subprocess.run(["git", "init", "-q", str(repo)], check=True)
            (repo / "artifact.md").write_text("# Document\n")
            def approval(*args):
                return subprocess.run([sys.executable, str(APPROVAL), *args], cwd=repo, text=True, capture_output=True)
            git_commit = ["git", "-c", "user.name=Test", "-c", "user.email=test@example.com", "commit", "-q"]
            subprocess.run(["git", "add", "artifact.md"], cwd=repo, check=True)
            approved = approval("make", "human", "artifact.md", "--run", "run-1", "--actor", "reviewer")
            self.assertEqual(approved.returncode, 0, approved.stderr)
            subprocess.run([*git_commit, "-m", "Approve", "-m", approved.stdout.strip()], cwd=repo, check=True)
            rejected = approval("make", "human", "artifact.md", "--run", "run-1", "--actor", "reviewer", "--decision", "rejected")
            self.assertEqual(rejected.returncode, 0, rejected.stderr)
            subprocess.run([*git_commit, "--allow-empty", "-m", "Reject", "-m", rejected.stdout.strip()], cwd=repo, check=True)
            self.assertEqual(approval("check", "human", "artifact.md", "--run", "run-1").returncode, 1)

    def test_committed_edit_without_reapproval_is_stale(self):
        with tempfile.TemporaryDirectory() as tmp:
            repo = Path(tmp)
            subprocess.run(["git", "init", "-q", str(repo)], check=True)
            path = repo / "artifact.md"
            path.write_text("# Approved\n")
            subprocess.run(["git", "add", "artifact.md"], cwd=repo, check=True)
            make = subprocess.run([sys.executable, str(APPROVAL), "make", "human", "artifact.md", "--run", "run-1", "--actor", "reviewer"], cwd=repo, text=True, capture_output=True)
            self.assertEqual(make.returncode, 0, make.stderr)
            commit = ["git", "-c", "user.name=Test", "-c", "user.email=test@example.com", "commit", "-q"]
            subprocess.run([*commit, "-m", "Approve", "-m", make.stdout.strip()], cwd=repo, check=True)
            path.write_text("# Changed\n")
            subprocess.run(["git", "add", "artifact.md"], cwd=repo, check=True)
            subprocess.run([*commit, "-m", "Change document"], cwd=repo, check=True)
            check = subprocess.run([sys.executable, str(APPROVAL), "check", "human", "artifact.md", "--run", "run-1"], cwd=repo, text=True, capture_output=True)
            self.assertEqual(check.returncode, 1, check.stdout + check.stderr)
            self.assertIn("stale", check.stdout.lower())

    def test_malformed_newer_trailer_cannot_restore_an_old_approval(self):
        with tempfile.TemporaryDirectory() as tmp:
            repo = Path(tmp)
            subprocess.run(["git", "init", "-q", str(repo)], check=True)
            (repo / "artifact.md").write_text("# Document\n")
            git_commit = ["git", "-c", "user.name=Test", "-c", "user.email=test@example.com", "commit", "-q"]
            subprocess.run(["git", "add", "artifact.md"], cwd=repo, check=True)
            make = subprocess.run([sys.executable, str(APPROVAL), "make", "human", "artifact.md", "--run", "run-1", "--actor", "reviewer"], cwd=repo, text=True, capture_output=True)
            self.assertEqual(make.returncode, 0, make.stderr)
            subprocess.run([*git_commit, "-m", "Approve", "-m", make.stdout.strip()], cwd=repo, check=True)
            subprocess.run([*git_commit, "--allow-empty", "-m", "Reject", "-m", 'SDLC-Approval: {"type":"human","decision":"rejected"'], cwd=repo, check=True)
            check = subprocess.run([sys.executable, str(APPROVAL), "check", "human", "artifact.md", "--run", "run-1"], cwd=repo, text=True, capture_output=True)
            self.assertEqual(check.returncode, 1, check.stdout + check.stderr)
            self.assertIn("malformed", check.stdout.lower())

    def test_invalid_newer_decision_cannot_restore_an_old_approval(self):
        with tempfile.TemporaryDirectory() as tmp:
            repo = Path(tmp)
            subprocess.run(["git", "init", "-q", str(repo)], check=True)
            (repo / "artifact.md").write_text("# Document\n")
            subprocess.run(["git", "add", "artifact.md"], cwd=repo, check=True)
            git_commit = ["git", "-c", "user.name=Test", "-c", "user.email=test@example.com", "commit", "-q"]
            make = subprocess.run([sys.executable, str(APPROVAL), "make", "human", "artifact.md", "--run", "run-1", "--actor", "reviewer"], cwd=repo, text=True, capture_output=True)
            self.assertEqual(make.returncode, 0, make.stderr)
            subprocess.run([*git_commit, "-m", "Approve", "-m", make.stdout.strip()], cwd=repo, check=True)
            invalid = make.stdout.strip().replace('"decision":"approved"', '"decision":"rejecte"')
            subprocess.run([*git_commit, "--allow-empty", "-m", "Reject", "-m", invalid], cwd=repo, check=True)
            check = subprocess.run([sys.executable, str(APPROVAL), "check", "human", "artifact.md", "--run", "run-1"], cwd=repo, text=True, capture_output=True)
            self.assertEqual(check.returncode, 1, check.stdout + check.stderr)
            self.assertIn("invalid", check.stdout.lower())

    def test_clean_git_line_endings_do_not_invalidate_approval(self):
        with tempfile.TemporaryDirectory() as tmp:
            repo = Path(tmp)
            subprocess.run(["git", "init", "-q", str(repo)], check=True)
            subprocess.run(["git", "config", "core.autocrlf", "true"], cwd=repo, check=True)
            (repo / "artifact.md").write_bytes(b"# Document\r\n")
            subprocess.run(["git", "add", "artifact.md"], cwd=repo, check=True)
            make = subprocess.run([sys.executable, str(APPROVAL), "make", "human", "artifact.md", "--run", "run-1", "--actor", "reviewer"], cwd=repo, text=True, capture_output=True)
            self.assertEqual(make.returncode, 0, make.stderr)
            subprocess.run(["git", "-c", "user.name=Test", "-c", "user.email=test@example.com", "commit", "-q", "-m", "Approve", "-m", make.stdout.strip()], cwd=repo, check=True)
            check = subprocess.run([sys.executable, str(APPROVAL), "check", "human", "artifact.md", "--run", "run-1"], cwd=repo, text=True, capture_output=True)
            self.assertEqual(check.returncode, 0, check.stdout + check.stderr)

    def test_references_do_not_count_as_definitions(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "sdlc/ticket/2026-01-02-example.md"
            path.parent.mkdir(parents=True)
            path.write_text("# Ticket\n\n## 1. Prerequisite artifacts\nPRD\n\n## 2. Problem / context\nProblem\n\n## 3. Product requirements\nPR-001 is referenced elsewhere.\n\n## 4. Acceptance criteria - Given/When/Then\n- **AC-001:** Given PR-001, when done, then result.\n\n## 5. UAT cases\n- **UAT-001** (traces AC-001; kinds: response): verify.\n\n## 6. Out of scope\nNone.\n")
            result = self.run_validator("ticket", path)
            self.assertEqual(result.returncode, 1, result.stdout)
            self.assertIn("missing defined ID: PR", result.stdout)


if __name__ == "__main__":
    unittest.main()

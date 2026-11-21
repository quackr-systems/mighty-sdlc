#!/usr/bin/env python3
import argparse
import hashlib
import json
import re
import subprocess
import sys
from pathlib import Path


def git(*args, input=None, cwd=None):
    result = subprocess.run(["git", *args], input=input, cwd=cwd, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    if result.returncode:
        raise ValueError(result.stderr.decode("utf-8", "replace").strip() or "git command failed")
    return result.stdout


def main():
    parser = argparse.ArgumentParser(description="Create or check an artifact approval commit trailer.")
    parser.add_argument("action", choices=("make", "check"))
    parser.add_argument("kind", choices=("human", "machine"))
    parser.add_argument("path", type=Path)
    parser.add_argument("--run", help="stable run ID (required for make; optional for check)")
    parser.add_argument("--actor", help="human approver or machine gate name (required for make and machine check)")
    parser.add_argument("--decision", choices=("approved", "rejected", "superseded"), default="approved")
    args = parser.parse_args()
    if args.action == "make" and not args.run:
        parser.error("--run is required for make")
    if args.run is not None and not re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9._-]*", args.run):
        parser.error("--run must contain only letters, numbers, '.', '_' or '-'")
    if args.action == "make" and (not args.actor or not args.actor.strip()):
        parser.error("--actor is required for make")
    if args.action == "check" and args.kind == "machine" and (not args.actor or not args.actor.strip()):
        parser.error("--actor is required for machine check")
    if args.kind == "machine" and args.decision == "superseded":
        parser.error("only a human may supersede an artifact")
    try:
        root = Path(git("rev-parse", "--show-toplevel").decode().strip()).resolve()
        path = args.path.resolve(strict=True)
        relative = path.relative_to(root).as_posix()
        if args.action == "make":
            diff = subprocess.run(["git", "diff", "--quiet", "--", relative], cwd=root, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE)
            if diff.returncode == 1:
                print("FAIL: stage the exact approved artifact before creating its trailer")
                return 1
            if diff.returncode:
                raise ValueError(diff.stderr.decode("utf-8", "replace").strip())
            try:
                staged = git("show", f":{relative}", cwd=root)
            except ValueError:
                print("FAIL: stage the exact approved artifact before creating its trailer")
                return 1
            digest = hashlib.sha256(staged).hexdigest()
            record = {"type": args.kind, "run": args.run, "artifact": relative, "sha256": digest, "actor": args.actor.strip(), "decision": args.decision}
            print("SDLC-Approval: " + json.dumps(record, ensure_ascii=True, separators=(",", ":")))
            return 0

        # Both index and worktree must match HEAD, even when they differ from each other.
        for diff_args in (("diff", "--quiet"), ("diff", "--cached", "--quiet")):
            result = subprocess.run(["git", *diff_args, "--", relative], cwd=root, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE)
            if result.returncode == 1:
                print("FAIL: artifact has uncommitted changes")
                return 1
            if result.returncode:
                raise ValueError(result.stderr.decode("utf-8", "replace").strip())
        try:
            committed = git("show", f"HEAD:{relative}", cwd=root)
        except ValueError:
            print(f"FAIL: artifact is not committed at HEAD: {relative}")
            return 1
        digest = hashlib.sha256(committed).hexdigest()
        messages = git("log", "--format=%B%x00", "HEAD", cwd=root).split(b"\0")
        for message in messages:
            if b"sdlc-approval:" not in message.lower():
                continue
            trailers = git("interpret-trailers", "--parse", input=message, cwd=root).decode("utf-8").splitlines()
            for trailer in reversed(trailers):
                key, separator, value = trailer.partition(":")
                if not separator or key.lower() != "sdlc-approval":
                    continue
                try:
                    record = json.loads(value.strip())
                except json.JSONDecodeError:
                    print("FAIL: malformed SDLC-Approval trailer")
                    return 1
                if not isinstance(record, dict):
                    print("FAIL: malformed SDLC-Approval trailer")
                    return 1
                if record.get("artifact") != relative:
                    continue
                run = record.get("run")
                if not isinstance(run, str) or not re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9._-]*", run) or record.get("type") not in ("human", "machine") or record.get("decision") not in ("approved", "rejected", "superseded") or not isinstance(record.get("actor"), str) or not record["actor"].strip() or not isinstance(record.get("sha256"), str) or not re.fullmatch(r"[0-9a-f]{64}", record["sha256"]):
                    print(f"FAIL: invalid SDLC-Approval trailer for {relative}")
                    return 1
                if record["type"] != args.kind or (args.run is not None and run != args.run) or (args.actor is not None and record["actor"] != args.actor.strip()):
                    continue
                if record["sha256"] != digest:
                    print(f"FAIL: latest {args.kind} decision for {relative} is stale")
                    return 1
                if record["decision"] == "approved":
                    print(f"PASS: {args.kind} approval for {relative} in run {run}")
                    return 0
                print(f"FAIL: latest {args.kind} decision for {relative} is {record['decision']}")
                return 1
        print(f"FAIL: no matching {args.kind} approval trailer for {relative}")
        return 1
    except (OSError, ValueError) as error:
        print(f"approval error: {error}", file=sys.stderr)
        return 2


if __name__ == "__main__":
    sys.exit(main())

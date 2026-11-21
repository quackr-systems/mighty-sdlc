#!/usr/bin/env python3
import argparse
import json
import re
import sys
from collections import Counter
from pathlib import Path


def visible_lines(text):
    fence = None
    for line in text.splitlines():
        marker = re.match(r"^\s*(`{3,}|~{3,})", line)
        if marker:
            run = marker.group(1)
            if fence is None:
                fence = (run[0], len(run))
            elif run[0] == fence[0] and len(run) >= fence[1]:
                fence = None
            continue
        if fence is None:
            yield line


def validate(kind, path, contract, allow_folder_override=False, allow_filename_override=False):
    rule = contract[kind]
    text = path.read_text(encoding="utf-8")
    lines = list(visible_lines(text))
    errors = []

    if not allow_folder_override and not path.parent.as_posix().endswith("/" + rule["folder"]) and path.parent.as_posix() != rule["folder"]:
        errors.append(f"folder must be {rule['folder']}")
    if not allow_filename_override and not re.fullmatch(rule["filename"], path.name):
        errors.append("filename must use YYYY-MM-DD-<slug>.md")

    if not any(re.match(r"^#\s+\S", line) for line in lines):
        errors.append("missing title (# heading)")

    headings = [line[3:].strip() for line in lines if line.startswith("## ")]
    previous = -1
    for heading in rule.get("headings", []):
        if heading not in headings:
            errors.append(f"missing heading: {heading}")
        else:
            index = headings.index(heading)
            if index <= previous:
                errors.append(f"heading out of order: {heading}")
            previous = index

    visible_text = "\n".join(lines)
    for name, pattern in rule.get("headers", {}).items():
        match = re.search(rf"(?m)^\*\*{re.escape(name)}:\*\*[ \t]*(.*?)[ \t]*$", visible_text)
        if not match or not re.fullmatch(pattern, match.group(1)):
            errors.append(f"missing or invalid header: {name}")

    if "frontmatter" in rule:
        match = re.match(r"\A---\s*\n(.*?)\n---\s*(?:\n|\Z)", text, re.S)
        for name, pattern in rule["frontmatter"].items():
            value = re.search(rf"(?m)^{re.escape(name)}:\s*(.*?)\s*$", match.group(1)) if match else None
            if not value or not re.fullmatch(pattern, value.group(1)):
                errors.append(f"missing or invalid frontmatter: {name}")

    prefixes = rule.get("ids", [])
    if prefixes:
        definition = re.compile(r"^\s*(?:[-*+]\s+|\d+\.\s+)?(?:\*\*)?(" + "|".join(prefixes) + r")-(\d{3})(?::|\*\*)")
        found = Counter(f"{match.group(1)}-{match.group(2)}" for line in lines if (match := definition.match(line)))
        errors.extend(f"duplicate ID: {item}" for item, count in found.items() if count > 1)
        for prefix in rule.get("required_ids", []):
            if not any(item.startswith(prefix + "-") for item in found):
                errors.append(f"missing defined ID: {prefix}")

        if kind == "ticket":
            records = []
            for line in lines:
                match = definition.match(line)
                if match:
                    records.append([f"{match.group(1)}-{match.group(2)}", line])
                elif records and not line.startswith("## "):
                    records[-1][1] += " " + line.strip()
                elif line.startswith("## "):
                    records.append(["", ""])
            for item, body in records:
                if item.startswith("AC-"):
                    references = re.findall(r"\bPR-\d{3}\b", body)
                    if not references:
                        errors.append(f"{item} missing PR reference")
                    errors.extend(f"{item} references undefined {ref}" for ref in references if ref not in found)
                elif item.startswith("UAT-"):
                    references = re.findall(r"\bAC-\d{3}\b", body)
                    if not references:
                        errors.append(f"{item} missing AC reference")
                    errors.extend(f"{item} references undefined {ref}" for ref in references if ref not in found)
                    kinds = re.search(r"\bkinds:\s*([^)]*)", body, re.IGNORECASE)
                    if not kinds or not set(k.strip() for k in kinds.group(1).split(",")) <= {"response", "state", "log", "artifact"} or not kinds.group(1).strip():
                        errors.append(f"{item} missing or invalid observation kinds")

    return errors


def main():
    parser = argparse.ArgumentParser(description="Validate an SDLC artifact against the shared contract.")
    parser.add_argument("type")
    parser.add_argument("path", type=Path)
    parser.add_argument("--allow-folder-override", action="store_true", help="allow an explicitly user-selected folder")
    parser.add_argument("--allow-filename-override", action="store_true", help="allow an explicitly user-selected filename")
    args = parser.parse_args()
    try:
        contract = json.loads(Path(__file__).with_name("contract.json").read_text(encoding="utf-8"))
        if args.type not in contract:
            raise ValueError(f"unknown artifact type: {args.type}")
        errors = validate(args.type, args.path, contract, args.allow_folder_override, args.allow_filename_override)
    except (OSError, ValueError, KeyError) as error:
        print(f"validator error: {error}", file=sys.stderr)
        return 2
    if errors:
        for error in errors:
            print(f"FAIL: {error}")
        return 1
    print(f"PASS: {args.type} {args.path}")
    return 0


if __name__ == "__main__":
    sys.exit(main())

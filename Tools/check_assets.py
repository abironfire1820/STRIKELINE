#!/usr/bin/env python3
"""Fail the build when a shipped asset has no licence row in Docs/ASSETS.md (PRD §5, §6)."""

from __future__ import annotations

import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ASSETS_MD = os.path.join(ROOT, "Docs", "ASSETS.md")
WATCHED_DIRS = ["Audio", "Characters", "Weapons", "World"]
IGNORED_NAMES = {".gitkeep", ".gdignore", ".DS_Store", "Thumbs.db"}
IGNORED_EXT = {".import", ".md", ".tmp"}
ALLOWED_LICENCES = {"CC0", "CC-BY-4.0", "OFL-1.1", "OWN", "MIXAMO", "PLACEHOLDER", "USER-OWNED"}

# Table rows look like: | `Audio/sfx/fire_ar.ogg` | url | author | CC0 | path | 2026-12-07 | notes |
ROW_RE = re.compile(r"^\|\s*`([^`]+)`\s*\|(.*)\|\s*$")


def read_rows() -> dict[str, list[str]]:
    if not os.path.isfile(ASSETS_MD):
        print("ASSET CHECK FAIL: Docs/ASSETS.md is missing")
        sys.exit(1)
    rows: dict[str, list[str]] = {}
    with open(ASSETS_MD, encoding="utf-8") as handle:
        for line in handle:
            match = ROW_RE.match(line.strip())
            if not match:
                continue
            path = match.group(1).strip()
            cells = [cell.strip() for cell in match.group(2).split("|")]
            rows[path] = cells
    return rows


def main() -> int:
    rows = read_rows()
    problems: list[str] = []

    # 1. every licence value must be known
    for path, cells in rows.items():
        licence = cells[2] if len(cells) > 2 else ""
        licence = licence.strip("[]").split("]")[-1].strip()
        if licence and licence not in ALLOWED_LICENCES and licence.lower() != "licence target":
            problems.append(f"{path}: unknown licence '{licence}'")
        # 2. rows that name a real file must point at a real file
        if path.startswith(("Audio/", "Characters/", "Weapons/", "World/")):
            full = os.path.join(ROOT, path)
            if not os.path.exists(full):
                # planned slots use prose, not a backticked path; a backticked path must exist
                problems.append(f"{path}: listed in ASSETS.md but the file does not exist")

    # 3. every shipped file must have a row
    described = set(rows.keys())
    for folder in WATCHED_DIRS:
        base = os.path.join(ROOT, folder)
        for current, _dirs, files in os.walk(base):
            for name in files:
                if name in IGNORED_NAMES or os.path.splitext(name)[1] in IGNORED_EXT:
                    continue
                rel = os.path.relpath(os.path.join(current, name), ROOT).replace(os.sep, "/")
                if rel not in described:
                    problems.append(f"{rel}: file has no row in Docs/ASSETS.md")

    if problems:
        print("ASSET CHECK FAIL")
        for problem in problems:
            print(" -", problem)
        return 1

    print(f"ASSET CHECK PASS ({len(rows)} rows, {len(WATCHED_DIRS)} folders scanned)")
    return 0


if __name__ == "__main__":
    sys.exit(main())

#!/usr/bin/env python3
"""Builds index.json from each script's leading `--- key: value` header, and
from each JSON rotation's own fields.

The header is the source of truth for Lua scripts; index.json is generated and
never edited by hand. Keys are case-insensitive, `keyword` is an alias for
`keywords`, comma-separated keywords are split, and unknown keys are ignored:

    --- name: Escherion
    --- keywords: boss, escherion, staff

A JSON rotation carries `name`, `class` and `autoload` instead of a header.

Run from anywhere: python3 tools/gen-index.py
"""

import hashlib
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
KINDS = ("bots", "skills")
HEADER = re.compile(r"^---\s*([A-Za-z]+)\s*:\s*(.*)$")


def stem_name(path):
    return path.stem.replace("-", " ").replace("_", " ")


def fields(path):
    found = {}
    with path.open(encoding="utf-8") as file:
        for line in file:
            match = HEADER.match(line.rstrip("\n"))
            if match:
                key = match.group(1).lower()
                found.setdefault(key, match.group(2).strip())
                continue
            if line.strip() and not line.lstrip().startswith("--"):
                break
    keywords = found.get("keywords") or found.get("keyword") or ""
    autoload = found.get("autoload") or ""
    classes = found.get("class") or found.get("classes") or ""
    return {
        "name": found.get("name") or stem_name(path),
        "keywords": [word.strip() for word in keywords.split(",") if word.strip()],
        "class": [word.strip() for word in classes.split(",") if word.strip()],
        "autoload": [word.strip() for word in autoload.split(",") if word.strip()],
    }


def rotation_fields(path):
    data = json.loads(path.read_text(encoding="utf-8"))
    classes = data.get("class") or []
    return {
        "name": data.get("name") or stem_name(path),
        "keywords": [],
        "class": classes,
        "autoload": classes if data.get("autoload") else [],
    }


def main():
    rows = []
    for kind in KINDS:
        paths = sorted(
            list((ROOT / kind).rglob("*.lua")) + list((ROOT / kind).rglob("*.json"))
        )
        for path in paths:
            relative = path.relative_to(ROOT).as_posix()
            meta = rotation_fields(path) if path.suffix == ".json" else fields(path)
            rows.append(
                {
                    "path": relative,
                    "kind": kind,
                    "name": meta["name"],
                    "keywords": meta["keywords"],
                    "class": meta["class"],
                    "autoload": meta["autoload"],
                    "sha256": hashlib.sha256(path.read_bytes()).hexdigest(),
                }
            )
    rows.sort(key=lambda row: row["path"])
    (ROOT / "index.json").write_text(json.dumps(rows, indent=2) + "\n", encoding="utf-8")
    print(f"index.json: {len(rows)} scripts")


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""Build the registry's index.json from packs/<id>-<version>.json.

Each pack file is named after its own id and version. The newest version of
each id is listed; older files stay served so caches never point at a hash
that is gone. The pack rules themselves are checked by
`nohands-cli registry sign --packs`, not here.

Usage: build_index.py --base-url https://host/path --serial N --out DIR
Writes DIR/index.json and copies the listed pack files to DIR/packs/.
"""
import argparse
import hashlib
import json
import pathlib
import re
import shutil
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
PACKS = ROOT / "packs"
DESCRIPTIONS = ROOT / "descriptions.json"
NAME = re.compile(r"^([a-z0-9][a-z0-9-]{1,39})-(\d{1,6}(?:\.\d{1,6}){0,3})\.json$")


def version_key(v):
    return tuple(int(p) for p in v.split("."))


def fail(msg):
    print(f"error: {msg}", file=sys.stderr)
    sys.exit(1)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--base-url", required=True)
    ap.add_argument("--serial", required=True, type=int)
    ap.add_argument("--out", required=True)
    a = ap.parse_args()

    descriptions = json.loads(DESCRIPTIONS.read_text()) if DESCRIPTIONS.exists() else {}
    newest = {}
    for path in sorted(PACKS.glob("*.json")):
        m = NAME.match(path.name)
        if not m:
            fail(f"{path.name}: name it <id>-<version>.json")
        pack = json.loads(path.read_text())
        if (pack.get("id"), pack.get("version")) != (m.group(1), m.group(2)):
            fail(f"{path.name}: its id and version must match the file name")
        if m.group(1) not in newest or version_key(m.group(2)) > version_key(newest[m.group(1)][1]["version"]):
            newest[m.group(1)] = (path, pack)

    out = pathlib.Path(a.out)
    (out / "packs").mkdir(parents=True, exist_ok=True)
    for path in PACKS.glob("*.json"):
        shutil.copyfile(path, out / "packs" / path.name)

    entries = []
    for pid in sorted(newest):
        path, pack = newest[pid]
        entries.append({
            "id": pid,
            "name": pack["name"],
            "author": pack["author"],
            "version": pack["version"],
            "description": descriptions.get(pid, ""),
            "bundleIDs": pack["bundleIDs"],
            "url": f"{a.base_url.rstrip('/')}/packs/{path.name}",
            "sha256": hashlib.sha256(path.read_bytes()).hexdigest(),
        })
    index = {"format": 1, "serial": a.serial, "packs": entries}
    (out / "index.json").write_text(json.dumps(index, indent=2) + "\n")
    print(f"listed {len(entries)} packs, serial {a.serial}")


if __name__ == "__main__":
    main()

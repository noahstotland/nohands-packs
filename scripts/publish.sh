#!/bin/bash
# Check every pack, then build and sign the registry on this Mac.
#
#   scripts/publish.sh --check   check only, with a throwaway key (for a pull request)
#   scripts/publish.sh           check, sign with the real key, commit and push to main
#
# GitHub Pages serves main as it is, so pushing is publishing.
# The checks and signing use nohands-cli: NOHANDS_CLI if set; else one built from the NoHands checkout at NOHANDS
# (default ~/nohands); else the one on your PATH or inside /Applications/NoHands.app (the download ships it).
# REGISTRY_KEY (default ~/.config/nohands-packs/registry.key) is the private signing key. Never commit it.
set -euo pipefail

BASE_URL="https://noahstotland.github.io/nohands-packs"
NOHANDS="${NOHANDS:-$HOME/nohands}"
REGISTRY_KEY="${REGISTRY_KEY:-$HOME/.config/nohands-packs/registry.key}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

if [[ -n "${NOHANDS_CLI:-}" ]]; then
  CLI="$NOHANDS_CLI"
elif [[ -f "$NOHANDS/Package.swift" ]]; then
  CLI="$NOHANDS/.build/debug/nohands-cli"
  swift build --product nohands-cli --package-path "$NOHANDS" >/dev/null
elif command -v nohands-cli >/dev/null; then
  CLI="$(command -v nohands-cli)"
elif [[ -x /Applications/NoHands.app/Contents/MacOS/nohands-cli ]]; then
  CLI=/Applications/NoHands.app/Contents/MacOS/nohands-cli
else
  echo "no nohands-cli: install NoHands (it ships one), or set NOHANDS to a NoHands checkout" >&2
  exit 1
fi
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

if [[ "${1:-}" == "--check" ]]; then
  python3 -I scripts/build_index.py --base-url "$BASE_URL" --serial "$(date +%s)" --out "$TMP/index.json"
  "$CLI" registry keygen "$TMP/check.key" >/dev/null
  "$CLI" registry sign "$TMP/index.json" --key "$TMP/check.key" --packs packs >/dev/null
  echo "Every pack passes the NoHands pack rules."
  exit 0
fi

[[ -f "$REGISTRY_KEY" ]] || { echo "no signing key at $REGISTRY_KEY" >&2; exit 1; }
[[ -z "$(git status --porcelain -- packs descriptions.json)" ]] || { echo "commit your pack changes first" >&2; exit 1; }
git pull --ff-only -q

python3 -I scripts/build_index.py --base-url "$BASE_URL" --serial "$(date +%s)" --out index.json
"$CLI" registry sign index.json --key "$REGISTRY_KEY" --packs packs > "$TMP/registry.json"
mv "$TMP/registry.json" registry.json

git add index.json registry.json
git commit -q -m "chore: publish registry" -m "Serial $(python3 -I -c 'import json;print(json.load(open("index.json"))["serial"])')."
git push -q
echo "Published $BASE_URL/registry.json (GitHub Pages takes a minute or two)."

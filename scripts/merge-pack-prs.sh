#!/bin/bash
# Merge the pack pull requests the maintainer's own NoHands opened, then publish.
#
#   scripts/merge-pack-prs.sh
#
# Runs on the maintainer's Mac (scripts/install-auto-merge.sh runs it every 10 minutes). A pull request is merged only if
#   - its author is the repo owner (NoHands opens them with `gh` under the user's login when `submitPacks` is on),
#   - it is not a draft,
#   - it only adds files named packs/<id>-<version>.json, and
#   - main plus those files passes scripts/publish.sh --check (the checks the app enforces).
# Anyone else's pull request waits for a review. After a merge it runs scripts/publish.sh, which signs and pushes the list.
# The merge is pinned to the head that was checked, so a push after the check makes the merge fail instead of slipping in.
set -euo pipefail

REPO="noahstotland/nohands-packs"
OWNER="${REPO%%/*}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
gh() { env -u GITHUB_TOKEN -u GH_TOKEN command gh "$@"; }
log() { echo "$(date '+%Y-%m-%d %H:%M:%S') $*"; }

# One run at a time.
LOCK="${TMPDIR:-/tmp}/nohands-packs-merge.lock"
mkdir "$LOCK" 2>/dev/null || { log "another run is going; skipping"; exit 0; }
WORK="$(mktemp -d)"
cleanup() {
  git -C "$ROOT" worktree remove --force "$WORK/main" 2>/dev/null || true
  git -C "$ROOT" for-each-ref --format='%(refname)' refs/automerge/ | xargs -n1 git -C "$ROOT" update-ref -d 2>/dev/null || true
  rm -rf "$WORK" "$LOCK"
}
trap cleanup EXIT

[[ "$(git -C "$ROOT" rev-parse --abbrev-ref HEAD)" == "main" ]] || { log "the checkout at $ROOT is not on main; skipping"; exit 1; }

PRS="$(gh pr list --repo "$REPO" --state open --author "$OWNER" --limit 50 \
  --json number,headRefOid,isDraft,author --jq ".[] | select(.isDraft | not) | select(.author.login == \"$OWNER\") | \"\(.number) \(.headRefOid)\"")"
[[ -n "$PRS" ]] || exit 0

merged=0
while read -r number sha; do
  files="$(gh api "repos/$REPO/pulls/$number/files" --paginate --jq '.[] | "\(.status) \(.filename)"')"
  bad="$(grep -Ev '^added packs/[a-z0-9][a-z0-9-]{1,39}-[0-9]{1,6}(\.[0-9]{1,6}){0,3}\.json$' <<<"$files" || true)"
  if [[ -z "$files" || -n "$bad" ]]; then
    log "#$number: changes more than new pack files; leaving it for review"
    continue
  fi

  git -C "$ROOT" fetch -q origin main "+refs/pull/$number/head:refs/automerge/pr-$number"
  if [[ "$(git -C "$ROOT" rev-parse "refs/automerge/pr-$number")" != "$sha" ]]; then
    log "#$number: head moved while checking; trying next run"
    continue
  fi
  # Main's scripts and packs, plus only this pull request's new pack files.
  git -C "$ROOT" worktree remove --force "$WORK/main" 2>/dev/null || true
  git -C "$ROOT" worktree add -q --detach "$WORK/main" origin/main
  while read -r _ path; do
    git -C "$WORK/main" checkout -q "refs/automerge/pr-$number" -- "$path"
  done <<<"$files"
  if ! out="$("$WORK/main/scripts/publish.sh" --check 2>&1)"; then
    log "#$number: fails the pack check; leaving it open"
    echo "$out" | tail -5
    continue
  fi

  if gh pr merge "$number" --repo "$REPO" --squash --delete-branch --match-head-commit "$sha" >/dev/null; then
    log "#$number: merged"
    merged=$((merged + 1))
  else
    log "#$number: merge failed"
  fi
done <<<"$PRS"

if (( merged > 0 )); then
  git -C "$ROOT" pull -q --ff-only
  "$ROOT/scripts/publish.sh"
  log "published after $merged merge(s)"
fi

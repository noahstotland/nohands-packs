# NoHands pack registry

Voice command packs for [NoHands](https://github.com/noahstotland/nohands), one JSON file per pack version. The signed list is served at:

```
https://noahstotland.github.io/nohands-packs/registry.json
```

## Use it

Add the registry and its public key to `~/.config/nohands/config.json`:

```json
{
  "packRegistryURL": "https://noahstotland.github.io/nohands-packs/registry.json",
  "packRegistryKey": "EdywcLy2ZqxzYuX/5gy7EysaQJT3sWZ9PGp/gIXR4Fo="
}
```

Then use **Packs > Browse…** in the menu bar, or `nohands-cli pack search`. Format, rules and install checks: [App packs](https://github.com/noahstotland/nohands/blob/main/docs/app-packs.md).

## Add or update a pack

1. Write the pack (`nohands-cli pack new` drafts one from an app's menus).
2. Save it as `packs/<id>-<version>.json`. The id and version in the file must match the name. To update a pack, add a new file with a higher version and keep the old one.
3. Optionally add a one-line description under its id in `descriptions.json`.
4. Run `scripts/publish.sh --check`. It builds `nohands-cli` from a NoHands checkout (`~/nohands`, or set `NOHANDS`) and checks every pack against the rules the app enforces.
5. Open a pull request.

Packs that the maintainer's own NoHands makes and submits (`"submitPacks": true`) are merged without review: `scripts/merge-pack-prs.sh` runs every 10 minutes on the maintainer's Mac (installed with `scripts/install-auto-merge.sh`, removed with `--remove`; log in `~/Library/Logs/nohands-packs-merge.log`). It merges an open pull request only if the repo owner opened it, it only adds `packs/<id>-<version>.json` files, and main plus those files passes `scripts/publish.sh --check`; then it publishes. Everyone else's pull requests wait for review.

The maintainer publishes after a merge by running `scripts/publish.sh` on their Mac. It checks every pack again, builds `index.json`, signs it into `registry.json` with the private key, commits and pushes. GitHub Pages serves `main` as it is, so the push is the publish. Every publish raises the list's serial, so NoHands refuses older copies.

## How it works

- `scripts/build_index.py` lists the newest version of each pack with its SHA-256, writing `index.json`.
- `nohands-cli registry sign --packs` checks the list and every pack file, then signs it into `registry.json`.
- The private signing key lives only on the maintainer's Mac (`~/.config/nohands-packs/registry.key`) and is never committed. If it leaks, make a new key with `nohands-cli registry keygen` and ship the new public key in NoHands (`PackRegistry.defaultKeys`).

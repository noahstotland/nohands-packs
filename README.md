# NoHands pack registry

Voice command packs for [NoHands](https://github.com/noahstotland/nohands), one JSON file per pack version. The signed list is served at:

```
https://noahstotland.github.io/nohands-packs/registry.json
```

## Use it

NoHands uses this registry by default: it installs a pack by itself when you switch to an app it covers, and **Packs > Browse…** (or `nohands-cli pack search`) lists them all. Format, rules and install checks: [App packs](https://github.com/noahstotland/nohands/blob/main/docs/app-packs.md).

An older NoHands needs it named in `~/.config/nohands/config.json`:

```json
{
  "packRegistryURL": "https://noahstotland.github.io/nohands-packs/registry.json",
  "packRegistryKey": "EdywcLy2ZqxzYuX/5gy7EysaQJT3sWZ9PGp/gIXR4Fo="
}
```

## Add or update a pack

See [CONTRIBUTING.md](CONTRIBUTING.md): turn on **Packs > Share Packs I Make** and NoHands sends the packs it makes, or write one with `nohands-cli pack new`, check it with `scripts/publish.sh --check` and open a pull request.

Packs that the maintainer's own NoHands makes and submits (`"submitPacks": true`) are merged without review: `scripts/merge-pack-prs.sh` runs every 10 minutes on the maintainer's Mac (installed with `scripts/install-auto-merge.sh`, removed with `--remove`; log in `~/Library/Logs/nohands-packs-merge.log`). It merges an open pull request only if the repo owner opened it, it only adds `packs/<id>-<version>.json` files, and main plus those files passes `scripts/publish.sh --check`; then it publishes. Everyone else's pull requests wait for review.

The maintainer publishes after a merge by running `scripts/publish.sh` on their Mac. It checks every pack again, builds `index.json`, signs it into `registry.json` with the private key, commits and pushes. GitHub Pages serves `main` as it is, so the push is the publish. Every publish raises the list's serial, so NoHands refuses older copies.

## How it works

- `scripts/build_index.py` lists the newest version of each pack with its SHA-256, writing `index.json`.
- `nohands-cli registry sign --packs` checks the list and every pack file, then signs it into `registry.json`.
- The private signing key lives only on the maintainer's Mac (`~/.config/nohands-packs/registry.key`) and is never committed. If it leaks, make a new key with `nohands-cli registry keygen` and ship the new public key in NoHands (`PackRegistry.defaultKeys`).

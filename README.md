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
4. Open a pull request. The **Check and publish** workflow builds `nohands-cli` from NoHands `main` and checks every pack against the rules the app enforces.

Merging to `main` signs the list and publishes it to GitHub Pages. Every merge raises the list's serial, so NoHands refuses older copies.

## How it works

- `scripts/build_index.py` lists the newest version of each pack with its SHA-256, writing `index.json`.
- `nohands-cli registry sign --packs` checks the list and every pack file, then signs it into `registry.json`.
- The private signing key is the `REGISTRY_KEY` Actions secret. It is never committed. If it leaks, make a new key with `nohands-cli registry keygen`, replace the secret, and ship the new public key in NoHands (`PackRegistry.defaultKeys`).

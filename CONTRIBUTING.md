# Contributing packs

A pack adds voice commands for one app to [NoHands](https://github.com/noahstotland/nohands). It is data, never code: each phrase presses a key chord, picks a menu item, opens an app or opens an `https` page, and nothing else. Once a pack is in this registry, every NoHands that meets the app gets it.

There are two ways to add one.

## Let NoHands share the packs it makes

When you switch to an app that has no pack here, NoHands makes one from the app's menus, worded by your local model. It can send that pack here for you:

1. Install the GitHub CLI and log in: `brew install gh`, then `gh auth login`.
2. In the NoHands menu bar, turn on **Packs > Share Packs I Make**.

From then on, each pack NoHands makes opens a pull request from your fork of this repo. Pull requests are public: they show your GitHub login and the app's name. NoHands skips a pack this repo already has or an open pull request already adds. Turn the item off to stop.

## Write or improve a pack by hand

You need NoHands installed. Its download includes the command-line tool at `/Applications/NoHands.app/Contents/MacOS/nohands-cli`; put it on your PATH once:

```bash
sudo ln -s /Applications/NoHands.app/Contents/MacOS/nohands-cli /usr/local/bin/nohands-cli
```

1. **Draft it from the app's menus.** Give your terminal Accessibility permission (System Settings > Privacy & Security > Accessibility), open the app, and run:

   ```bash
   nohands-cli pack new --app Notion
   ```

   It writes `<id>.json` with one phrase per menu item and lists what it left out and why. Or start from a pack here, or from a built-in one: `nohands-cli pack builtin terminal`.
2. **Edit it.** Keep phrases short and the way people say them ("new page", not "create new page in workspace"). Remove items nobody would say. The format and every rule: [App packs](https://github.com/noahstotland/nohands/blob/main/docs/app-packs.md#write-a-pack).
3. **Try it.** `nohands-cli pack add <file>` installs it after showing what it does; `nohands-cli parse "new page" --app <bundle id>` shows what a phrase would do without speaking.
4. **Name it** `packs/<id>-<version>.json`, for example `packs/notion-extras-1.0.0.json`. The `id` and `version` inside must match the name.
5. **Describe it** (optional): one line under its id in `descriptions.json`.
6. **Check it** from a clone of this repo:

   ```bash
   scripts/publish.sh --check
   ```

   It checks every pack against the rules NoHands enforces, with the `nohands-cli` you installed. No Swift needed. (With a NoHands source checkout at `~/nohands`, or `NOHANDS=<path>`, it builds the tool from there instead.)
7. **Open a pull request** with the new file. Without git, the GitHub web page works too: on your fork, Add file > Upload files into `packs/`.

### Updating a pack

Add a new file with a higher version (`notion-extras-1.1.0.json`) and keep the old one. Never change a file that is already published: NoHands checks each file against the hash in the signed list, and caches may still hold the old list.

### One pack per app

If a pack here already covers the app, improve it with a new version rather than adding a second pack. When NoHands installs a pack by itself, it takes the first one listed for the app.

## The rules in short

A pack is rejected whole if it breaks any rule. The main ones:

- Up to 64 KiB, 200 commands, 500 phrases, 8 actions per command; phrases up to 8 words.
- No reserved phrases: "stop" and its variants, and the phrases that change mode or let go of the mouse ("go to sleep", "dictation mode", "cancel").
- No typing text, no clicks, no running commands.
- No chords that switch apps or reach the system (command-tab, command-space, Force Quit), and no closing, quitting or emptying the Trash unless the phrase says so.
- Phrases with words like send, delete, pay or publish always wait for a spoken yes.
- Links are `https` with a public host only.

The full list is in [Limits and rejections](https://github.com/noahstotland/nohands/blob/main/docs/app-packs.md#limits-and-rejections). `scripts/publish.sh --check` applies all of them.

## What happens after you open a pull request

The maintainer reviews it: do the phrases make sense, and does each one do what it says? Then they merge it and run `scripts/publish.sh`, which checks every pack again, signs the list with the registry's key and publishes it. Packs that the maintainer's own NoHands sends are merged without review; everyone else's wait for one.

Once published, NoHands installs the pack by itself for anyone who switches to that app and has no pack for it, and it shows in **Packs > Browse…**.

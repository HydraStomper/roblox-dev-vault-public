# Contributing

Thanks for helping. Any Roblox developer can contribute: you don't need to know Obsidian or Git well.

## What helps most

- **A missing standard.** Something every kids' game needs that `02 Areas/` doesn't cover yet.
- **A fix.** A note that is wrong, out of date with Roblox's current API, or unclear.
- **A worked example.** A Luau module, a checklist or a before-and-after that shows a rule in practice.
- **A new style.** A model or UI style written up with `05 Templates/Style.md` or `05 Templates/UI Style.md`.

Issues labelled **good first issue** are small and fully described. Comment on one to claim it.

## How notes are written

- Plain, short sentences. Readers include beginners and AI agents.
- Start a new note from the matching template in `05 Templates/`, keep its frontmatter (`type`, `tags`, `status`), and put it in the right folder (see "Where new things go" in `00 Home.md`).
- Link related notes with `[[wikilinks]]`, and add your note to its Area hub so people can find it.
- Never add " copy" to a file name; it breaks wikilinks.
- Luau: strict mode (`--!strict`), typed, plain ModuleScripts, no frameworks. Code should run as written in Studio.
- Kids audience: no gambling-style mechanics, no pay-to-win, no dark patterns. See `02 Areas/Game Design/Kids Audience Rules.md`.

## Sending a change

1. Fork the repository and make a branch.
2. Make your change. Run `python3 _tools/make_note_index.py` if you added or renamed a note.
3. Open a pull request and fill in the template. Small pull requests get reviewed fastest.

## What can't be accepted

- Content you don't have the right to share: paid packs, ripped models, screenshots of other people's games or art without permission.
- Secrets of any kind: API keys, cookies, place or universe credentials.
- Personal details about anyone.

## Licence of contributions

By contributing, you agree that your notes and images are shared under CC BY 4.0 and your code under MIT, as described in `LICENSE.md`.

## Conduct

Be kind and assume good intent. Harassment or discrimination gets you removed from the project. Report problems by opening an issue or contacting the maintainer on GitHub.

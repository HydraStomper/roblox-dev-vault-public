# Roblox Dev Vault

An Obsidian vault for building Roblox games for kids, written so that both people and AI coding agents can use it. It holds the standards, workflows, checklists, Luau modules and build notes from five real games: Shear the Sheep (shipped), Make a Burger, Alexandria Driving Game, Fire Game and Medieval Last Stand.

Open the folder in [Obsidian](https://obsidian.md), or read the Markdown files anywhere. Start at **`00 Home.md`**, which tells you which note to read for each kind of task.

## What's inside

| Folder | What it holds |
|---|---|
| `00 Home.md` | The router: task → the notes to read first |
| `02 Areas/` | Standards that apply to every game: game design, scripting, data and saving, networking and security, UI, models and building, VFX and lighting, audio, performance, monetization, publishing |
| `03 Resources/` | Checklists, glossary, Luau snippets, style guides, official docs and links |
| `01 Projects/` | Full build history of five games: design docs, handoffs, plans and reviews. Useful as worked examples |
| `05 Templates/` | Game design document, project, area note and style templates |
| `06 Attachments/` | Luau scripts, tools, review screenshots, Figma exports and CC0 Kenney model packs |
| `KAMELVAUL/` | Adam Does Roblox's Kamel Does Roblox Vault, under its own CC BY-NC 4.0 terms, plus local folders for LihFolk's packs, which you get from LihFolk ([notice](KAMELVAUL/THIRD_PARTY_NOTICE.md)) |
| `_tools/` | `vsearch.py`, one search over every note (Python 3 only) |
| `_meta/NOTE_INDEX.md` | Every note with a one-line summary |

## House rules the notes follow

- Kids of all ages: everything simple, clear and straight to the point.
- Plain ModuleScripts and strict typed Luau, no frameworks.
- ShadowMap lighting, a low-end phone at 30+ FPS, fair monetization that never sells power.

Notes written in this vault call the person who owns a game "the owner". When you use the vault for your own game, that's you.

## Setting up the game scripts

The game scripts in `06 Attachments/scripts/` and `06 Attachments/shear-the-sheep/` ship with placeholders where a game needs your own account details:

- **Admin ids:** `Config.Admins` (Shear the Sheep, Medieval Last Stand) and `ADMINS` in Alexandria's `AdminService` are set to `0`. Replace `0` with your Roblox user id.
- **Place ids:** Alexandria's `PlaceConfig.PLACES.Lobby` is `0`, which means "this place". Set it to your root place id if the modes live in separate places.
- **Asset ids:** models, images and sounds point to assets uploaded for the original games. Upload your own and swap the ids if any don't load for you.
- **Alexandria's sky race:** `Shared.RainbowRoad` isn't included (see the comment in `RaceService`).

Notes and handoffs write `<owner user id>`, `<place id>` and similar where an id was taken out.

## Using it with an AI agent

`AGENTS.md` and `CLAUDE.md` tell an agent where to start. Search everything with:

```
python3 _tools/vsearch.py "save player data safely"
```

## Contributing

New notes, fixes and examples are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md), and look for issues labelled **good first issue**.

## Licence

Notes and images: CC BY 4.0. Code: MIT. See [LICENSE.md](LICENSE.md). The packs in `KAMELVAUL/` belong to their authors and are not covered by these licences; see [its notice](KAMELVAUL/THIRD_PARTY_NOTICE.md).

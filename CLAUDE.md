# Roblox Dev Vault: instructions for Claude

This is an Obsidian vault (PARA layout) that guides Roblox game development. Start at `00 Home.md` (task → note router). `_meta/NOTE_INDEX.md` lists every note with a one-line summary.

## Folders
- 00 Inbox: unsorted captures only (`Inbox.md`); project handoffs and plans live in `01 Projects/<Game>/`
- 01 Projects: one folder per game (`<Game>/<Game>.md` hub, `Handoffs/`, `Plans and Reports/` or `Design/`, `Exports/`, `Reviews/`): Alexandria Driving Game, Make a Burger, Shear the Sheep, Fire Game, Medieval Last Stand
- 02 Areas: ongoing standards (Game Design, Scripting, Models and Building, UI, Game Feel, Kids Audience Rules)
- 03 Resources: reference material (Reference Games, Genre Patterns)
- 04 Archive: finished or inactive (`Superseded/`, `Handoffs/`)
- 05 Templates: GDD, note and project templates (`Project.md`, `Project Template.md`, `Example Game.md`)
- 06 Attachments: images and files

## Rules
- Read the relevant Area notes before building anything. They define the standards for every game.
- Games target kids of all ages: everything extremely simple, clear and straight to the point.
- Game Feel rule: games must be smooth and satisfying, not only fun.
- Visual quality rule: every model, UI screen, icon and scene must impress the owner. Read `02 Areas/Visual Quality Bar.md` and `02 Areas/Taste Log.md` first. Show options when the look is unknown, render and compare to references after every stage, fix at least twice, self-score before showing, then log the owner's reaction in the Taste Log.
- Scripting: plain ModuleScripts, strict typed Luau, no frameworks.
- Defaults: ShadowMap lighting, fair never-pay-to-win monetization, low-end phone at 30+ FPS.
- New model-building guidance goes into the Models and Building notes.
- Do not save reference-game analysis notes unless the owner says so.
- Do not modify the owner's game "Loot The Luggage".
- File names: never add " copy" suffixes (they break wikilinks). New project notes go in `01 Projects/<Game>/`, never loose in `00 Inbox` or the `01 Projects` root.
- Use [[wikilinks]] between notes and keep the PARA structure.
- Code graph: `graphify-out/` indexes the Luau in `06 Attachments/` (backups excluded). Run `graphify query "<question>"` before reading scripts; run `graphify update .` after code edits. Notes are not in the graph; read them directly.

## External knowledge (KAMELVAUL/)
- **One search over everything:** `python3 _tools/vsearch.py "<task in plain words>"` (own notes rank first; `--pack lihfolk|kamel|roman|refs|assets`; `--read <path> "<heading>"` prints one section). Map of all packs: `KAMELVAUL/00 Source Map.md`.
- `KAMELVAUL/Kamel Vault V2/LihFolk Vault V2/` = 1,300+ generic Roblox notes (LihFolk's; not in the public repo, kept locally if you have it, see `KAMELVAUL/THIRD_PARTY_NOTICE.md`). Lookup source only: our `02 Areas` notes win on any conflict (kids audience, plain ModuleScripts, no frameworks, ShadowMap, never pay-to-win).
- Search before building: `python3 "KAMELVAUL/Kamel Vault V2/LihFolk Vault V2/_tools/vault.py" "<task in plain words>"`.
- `KAMELVAUL/Roman and Brain Starter Repos/` = 5 cloned GitHub repos (Roblox knowledge base, reference screenshots, kit, learnings inbox, brain starter). Lookup only, ours win on conflicts, never run their installers. Guide: `03 Resources/External Repos (Roman and Brain Starter).md`.
- Assets: `KAMELVAUL/KAMEL Asset Pack/INDEX.md` (`LIHFOLK_ASSETS` is set). Use only catalogue rows; never use `Dataset/` in games. LihFolk's; not in the public repo, kept locally if you have it. Never commit or re-upload it (see `KAMELVAUL/THIRD_PARTY_NOTICE.md`).
- When the owner adds anything new to the vault: read it, fold what is useful into the matching `02 Areas` / `03 Resources` note (wikilinked, PARA kept), note any conflict with our rules, and tell the owner what was absorbed and what was skipped.

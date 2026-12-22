---
type: moc
tags: [home, index, start-here]
status: active
---

# 00 Home: start here

Obsidian vault (PARA) for building Roblox games for kids. **Read order for any task:** this page → the matching Area hub below → `vsearch` for outside knowledge. Rules live in `CLAUDE.md`; they win over everything else in this vault.

## Standing rules (full text in `CLAUDE.md`)
- Kids of all ages: everything extremely simple, clear, straight to the point. Plain ModuleScripts, strict typed Luau, no frameworks. ShadowMap lighting, fair never-pay-to-win monetization, low-end phone at 30+ FPS.
- Games must feel smooth and satisfying ([[Game Feel]]). Every model, UI and scene must impress the owner: read [[Visual Quality Bar]] and [[Taste Log]] first.
- Never modify "Loot The Luggage". No reference-game analysis notes unless the owner asks.
- **Authority order:** the owner's words > `02 Areas` notes > `03 Resources` > outside packs in `KAMELVAUL/` (lookup only; if they conflict with ours, ours win).

## Task → read this first
| If the task is about… | Read | Then (outside lookup) |
|---|---|---|
| Designing a game, loop, progression, kids rules | [[Game Design]], [[Kids Audience Rules]], [[Core Loop and Progression]], [[Game Creation Process]] | `vsearch "<idea>" --pack kamel` (09 Game Design), roman `roblox-kb` |
| Writing Luau, modules, events, NPCs, tools | [[Scripting]], [[Script Architecture]], [[Module Pattern]], [[Scripting Pitfalls]], [[Script Module Library]] | `vsearch "<task>" --pack lihfolk` (TL;DR first) |
| Saving player data | [[Data and Saving]], [[Data Service Module]] | LihFolk `Skill - Roblox DataStore Safety` |
| Remotes, anti-exploit | [[Networking and Security]] | LihFolk `22 Anti-Exploit and Security`, `Skill - Roblox Secure Remotes` |
| UI (screens, icons, scaling, Figma) | [[UI]], [[UI Style Guide]], [[UI Layout Rules]], [[UI Scaling and Anchor Rules]], [[UI Creation Workflow]] | `vsearch --pack refs` for reference frames |
| 3D models, Blender, import | [[Models and Building]], [[Asset Creation Workflow]], [[Model QA Checklist]], [[Budgets and Scale]], [[Blender to Roblox Export]] | `stylized-low-poly` skill; asset rows via `vsearch --pack assets` |
| Picking a look | [[Style Index]], [[UI Style Index]], [[Style Selection Round]] | |
| Lighting, particles | [[VFX and Lighting]], [[Lighting Presets]], [[VFX Library]] | LihFolk `07 Lighting VFX and Audio` |
| Sound | [[Audio]], [[Sound Library]] | |
| Performance, phone testing | [[Performance]], [[Alexandria Phone Pass]], [[Budgets and Scale]] | LihFolk `12 Performance Testing and Debugging` |
| Money, passes, purchases | [[Monetization]], [[Purchase Handling]] | roman `age-ratings-moderation-and-tos` before any tactic |
| Publishing, store page, analytics | [[Publishing and Analytics]], [[Launch Checklist]], [[Analytics Plan]], [[Store Art Guide]] | |
| Studio/Blender/Figma tooling | [[Tools and Workflow]], [[Official Docs and Links]] | |
| A bug with a symptom | [[Scripting Pitfalls]] | `KAMELVAUL/Kamel Vault V2/LihFolk Vault V2/SYMPTOMS.md` |

## Projects (`01 Projects/<Game>/`)
Each game has a folder: hub note (same name as the folder) + `Handoffs/` (newest state last) + `Plans and Reports/` or `Design/`.
| Game | Hub | Status | Newest handoff |
|---|---|---|---|
| Alexandria Driving Game | [[Alexandria Driving Game]] | draft, in active build | [[Alexandria Handoff Road Widening]] (after [[Alexandria Handoff Phase 11]]) |
| Make a Burger | [[Make a Burger]] | active | see its `Handoffs/` |
| Shear the Sheep | [[Shear the Sheep]] | active (shipped, updates) | [[Shear the Sheep Handoff 2026-11-10]] |
| Fire Game | [[Fire Game]] | active | none yet |
| Medieval Last Stand | [[Medieval Last Stand]] | active (24-player last-player-standing PvP) | [[Medieval Last Stand Handoff]] |
Starting a session on a game: read `CLAUDE.md` → the hub → the newest handoff → the Areas it names.

## Outside knowledge (`KAMELVAUL/`, lookup only)
Map of every pack, entry points and trust rules: `KAMELVAUL/00 Source Map.md`. One search over everything (own notes first):
```
python3 _tools/vsearch.py "<task in plain words>"            # top 8, tagged OWN / LIHFOLK / KAMEL / ROMAN / REFS
python3 _tools/vsearch.py "<words>" --pack assets            # shippable asset rows (models, materials, skies, animations, VFX)
python3 _tools/vsearch.py --read "<path>" "<heading words>"   # print one section
```
Code graph: `graphify query "<question>"` before reading scripts in `06 Attachments/scripts/`.

## Where new things go
| New item | Goes to |
|---|---|
| Unsorted capture | `00 Inbox/Inbox.md` (then file it within a week) |
| Game plan, handoff, audit, report | `01 Projects/<Game>/…` |
| Standard that applies to every game | matching `02 Areas/<Area>/` note |
| Reference, style, checklist, glossary | `03 Resources/` |
| Finished or replaced | `04 Archive/` |
| Note template | `05 Templates/` |
| Images, source files, scripts, packs | `06 Attachments/<topic>/` |
Always link with `[[wikilinks]]`, keep frontmatter (`type`, `tags`, `status`), and never use " copy" in a file name. After adding notes run `python3 _tools/make_note_index.py` ([[NOTE_INDEX]] lists every note with a summary).

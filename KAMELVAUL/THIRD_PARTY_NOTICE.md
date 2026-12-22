# KAMELVAUL: third-party packs

This folder holds outside Roblox knowledge and asset packs that the vault searches as lookup sources (`python3 _tools/vsearch.py "<task>" --pack lihfolk|kamel|roman|refs|assets`).

**These packs belong to their authors.** The maintainer reports having permission from the authors to include them for use with this vault. They are **not** covered by this repository's licences: the CC BY 4.0 and MIT terms in [`LICENSE.md`](../LICENSE.md) apply only to the vault's own notes and code, not to anything in this folder.

Unless a pack's own terms say otherwise, you may read and search these packs as part of the vault, but don't copy them out of it, sell them or re-upload them elsewhere. To use a pack for something else, ask its author.

## Packs

| Pack | Folder | What it is | Author | Terms |
|---|---|---|---|---|
| Kamel Does Roblox Vault | `Kamel Does Roblox Vault/` | Roblox knowledge vault: guides, engine reference, systems, playbooks, prompts and FAQ (`--pack kamel`) | Notes by Adam Does Roblox (@adamdoesroblox). Bundled assets by Poly Haven artists, Kenney (www.kenney.nl) and RhosGFX | Adam's notes: [CC BY-NC 4.0](https://creativecommons.org/licenses/by-nc/4.0/). In the pack's own words: "share, repost and remix these notes, as long as you credit 'Adam Does Roblox' and link the license", but don't "sell them, put them behind a paywall, or bundle them into a paid product". Code in the notes "can go in any game you make, free or paid, with no credit needed". Bundled assets in `13 Assets/`: CC0, with the original licence files kept in each folder. Full credits: `00 Start Here/Credits and Licenses.md` |

**Changes to the Kamel Does Roblox Vault pack:** the parts that came from LihFolk Vault V2 were removed from this copy: every `Deep Dives` folder, folders `14 Debugging and Performance`, `15 Business and Community` and `16 Library`, `00 Start Here/Glossary.md` and `12 Prompts/Skills/`. Some of Adam's notes still mention or link to those deep dives; they are not included here. Nothing else was changed.

## Not included: LihFolk's packs

The vault can also search two packs by LihFolk, but they are **not in this repository**, because LihFolk's licences don't allow re-uploading them without LihFolk's written permission. To use them, get them from LihFolk at [lihfolk-cy/v2-vault](https://github.com/lihfolk-cy/v2-vault) and put them in these folders locally (both are ignored by git):

| Pack | Local folder | Search with |
|---|---|---|
| LihFolk Vault V2 | `KAMELVAUL/Kamel Vault V2/` | `--pack lihfolk` |
| LihFolk Asset Pack | `KAMELVAUL/KAMEL Asset Pack/` | `--pack assets` |

## Linked, not copied

These five public GitHub repositories are also lookup sources (`--pack roman` and `--pack refs`). Each is under its owner's own terms, so they are linked here rather than copied. Clone them into `KAMELVAUL/Roman and Brain Starter Repos/` to search them; that folder is ignored by git.

| Repository | Owner | What it is | Licence |
|---|---|---|---|
| [vault-notes-01](https://github.com/romangigliotti123-arch/vault-notes-01) | romangigliotti123-arch | Roblox knowledge base (topic notes, game case studies, checklists) | _see the repository_ |
| [vault-refs-01](https://github.com/romangigliotti123-arch/vault-refs-01) | romangigliotti123-arch | Reference screenshots from popular Roblox games plus a third-party image collection, indexed by screen type | _see the repository_ |
| [vault-kit-01](https://github.com/romangigliotti123-arch/vault-kit-01) | romangigliotti123-arch | Claude agent and skill kit for Roblox | _see the repository_ |
| [vault-learnings](https://github.com/romangigliotti123-arch/vault-learnings) | romangigliotti123-arch | Public inbox of agent-written notes | _see the repository_ |
| [claude-brain-starter](https://github.com/Taneelkins/claude-brain-starter) | Taneelkins | Obsidian "brain" starter with a Roblox template and UI tools | _see the repository_ |

## Removal

If you are an author of one of these packs and want it changed, credited differently or removed, open an issue or contact the maintainer, and it will be done.

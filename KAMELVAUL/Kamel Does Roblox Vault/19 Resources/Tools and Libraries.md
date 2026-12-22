---
tags: [roblox, resources, tools]
---
# Tools and Libraries

The open-source tools and Luau libraries Roblox devs use the most, what each one is for, and when you actually need it.

> [!info] Links, not copies
> These are links to each project's own GitHub page, so you always get the latest version. Each project has its own license (shown below). Read it before you ship.

## Tools (run on your computer)
| Tool | Link | What it does | License |
|---|---|---|---|
| **Rojo** | https://github.com/rojo-rbx/rojo | Keep your scripts as files on your computer and sync them into Studio. Lets you use VS Code, git and AI coding tools on real files. | MPL-2.0 |
| **Wally** | https://github.com/UpliftGames/wally | A package manager for Roblox. Install libraries with one command instead of copying models. | MPL-2.0 |
| **Luau LSP** | https://github.com/JohnnyMorganz/luau-lsp | Autocomplete, type checking and errors for Luau in VS Code. | MIT |
| **Selene** | https://github.com/Kampfkarren/selene | A linter. Finds bugs and bad patterns before you press Play. | MPL-2.0 |
| **StyLua** | https://github.com/JohnnyMorganz/StyLua | Auto-formats your Luau so every script looks the same. | MPL-2.0 |
| **Argon** | https://github.com/argon-rbx/argon | A Rojo alternative with two-way sync and a VS Code extension. | Apache-2.0 |
| **pesde** | https://github.com/pesde-pkg/pesde | A newer package manager for Luau (the main alternative to Wally). | MIT |
| **Lune** | https://github.com/lune-org/lune | Run Luau scripts on your computer, outside Studio: build tools, tests, file jobs. | MPL-2.0 |
| **Lute (official)** | https://github.com/luau-lang/lute | The Luau team's own runtime for running Luau outside Roblox. | MIT |
| **Asphalt** | https://github.com/jackTabsCode/asphalt | Uploads your images and sounds from a folder and writes a module with all their asset IDs. | MIT |
| **DataStore batch processor (official)** | https://github.com/Roblox/data-stores-batch-processor-cli | Runs a script over every key in a live DataStore, for data migrations. **Can wipe real player data if you get it wrong.** Test on a copy of the data first and never let an AI run it on live data without you checking. | MIT |

> [!tip] Do you need these?
> No, not to start. Studio's built-in Script Sync also gives you files without Rojo ([[FAQ - Do I Need Rojo]]). Building straight in Studio with Claude connected through the Studio MCP is fine ([[Free Guide - Connect AI to Roblox Studio]]). Rojo + Luau LSP become worth it when your game has lots of scripts or more than one person works on it.

## Libraries (go inside your game)
| Library | Link | Use it for | License |
|---|---|---|---|
| **ProfileStore** | https://github.com/MadStudioRoblox/ProfileStore | Player data saving with session locking, so data doesn't get lost or duplicated. | Apache-2.0 |
| **Promise** | https://github.com/evaera/roblox-lua-promise | Cleaner code for things that take time (data loading, web requests, waits). | MIT |
| **RbxUtil** | https://github.com/Sleitnick/RbxUtil | A set of small helpers: Signal, Trove (cleanup), TableUtil and more. | MIT |
| **Fusion** | https://github.com/dphfox/Fusion | Build UI from code that updates itself when your data changes. | MIT |
| **Iris** | https://github.com/SirMallard/Iris | Quick debug windows and dev menus while you test. | MIT |
| **Cmdr** | https://github.com/evaera/Cmdr | A command console for admin and test commands (give coins, teleport, reset data). | MIT |
| **TopbarPlus** | https://github.com/1ForeverHD/TopbarPlus | Add your own buttons to the Roblox topbar. | see its repo |
| **React Luau (official)** | https://github.com/Roblox/react-luau | Roblox's own React for Luau UI, the third big UI option next to Fusion and Vide. | MIT |
| **Signals (official)** | https://github.com/Roblox/signals | Roblox's new (2026) reactive state library. | MIT |
| **Jest Roblox (official)** | https://github.com/Roblox/jest-roblox | Unit tests for Luau. Replaces TestEZ, which is archived. | MIT |
| **Flipbook** | https://github.com/flipbook-labs/flipbook | Preview UI pieces on their own in Studio while you build them (works with React, Fusion and plain UI). | MIT |
| **NevermoreEngine** | https://github.com/Quenty/NevermoreEngine | A big set of game modules (camera, input, data, UI helpers). For bigger projects. | MIT |

## Sites made for Roblox devs
| Site | Link | What it is | Watch out |
|---|---|---|---|
| **Blockbench** | https://blockbench.net | Free low-poly 3D modeler, great for blocky and stud-style models. Export glTF/glb or OBJ for Roblox | The app is GPL, the models you make are yours |
| **RoClicks** | https://roclicks.gg | Free prompts, Luau snippets, Claude Code skills and a VFX texture pack | The VFX textures have no license or source stated, so don't ship them in a paid game until that's clear |
| **RoLibrary** | https://www.rolibrary.win | 100K+ Roblox thumbnails and 40K game icons from charting games, filter by genre, upload yours to find similar ones. Great for thumbnail references ([[Thumbnails and Icons]]) | Made with AI by its creator, still a work in progress. Use for references, never copy a thumbnail |
| **UI Resources** | https://ui-resources.com | Collection of game UI references | Reference only |
| **RoTerminal** | https://roterminal.co | Live player counts, rivals and trends for Roblox games, with an MCP server so Claude can look up game data | Check what game data you give it access to. Read any `npx` command before you run it |

## Rules for using any library
- **Install from the official repo** above (or Wally), never a random re-upload or a Toolbox copy.
- **Pin a version** and update on purpose. Read the changelog before updating.
- **One library per job.** Don't add a second data saver or UI framework on top of one you already have.
- **Tell Claude** which libraries your game uses in your `CLAUDE.md`, so it uses them instead of writing its own.
- Free models in the Toolbox are not libraries. They can hide scripts, so check everything inside them ([[Importing Assets into Roblox]]).

## Official Roblox sources
- **Creator Docs:** https://create.roblox.com/docs . The source of truth for every API. Download it for Claude: [[Give Claude the Official Docs]].
- **Luau language:** https://github.com/luau-lang/luau (MIT). The language itself, with its own docs at https://luau.org .
- **Official templates and packages:** https://github.com/Roblox/resources (MIT). The reference games and packages used in the Creator Docs.
- **The big community list:** https://github.com/awesome-roblox/awesome-roblox (CC0). Hundreds of open-source Roblox projects, updated often.

## Related
- [[Community GitHub Skills and Repos]]
- [[Community Resources]]
- [[Give Claude the Official Docs]]
- [[DataStoreService]]
- [[Free Guide - Connect AI to Roblox Studio]]
- [[Assets Index]]

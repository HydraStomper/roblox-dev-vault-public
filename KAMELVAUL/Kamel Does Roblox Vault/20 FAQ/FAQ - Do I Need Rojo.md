---
tags: [roblox, faq, tools, rojo]
---
# FAQ - Do I Need Rojo

What Rojo is, when it helps, and when you can skip it.

## Short answer
**No, not to start.** If Claude is connected to Roblox Studio (see [[Free Guide - Connect AI to Roblox Studio]]), it can create and edit scripts directly in your place. Rojo is worth it later, when your project gets big or you work in a team.

## What Rojo does
Rojo (https://rojo.space, open source, MPL-2.0) keeps your scripts as normal files in a folder on your computer and syncs them into Studio live. So you edit in VS Code (or let Claude edit the files) and Studio updates.

## Script Sync: the built-in option
Roblox Studio now has **Script Sync** (full release June 2026). It saves your scripts as files in a folder on your computer and keeps them in sync with Studio, without installing Rojo. That gives Claude Code real files to read and edit, which is cheaper than reading every script through the MCP. Docs (with Roblox's own comparison to Rojo): https://create.roblox.com/docs/scripting/sync

A setup many devs use: Script Sync (or Rojo) for code, plus the Studio MCP for the Explorer tree, building and playtests.

## When Rojo helps
| You want... | Rojo helps? |
|---|---|
| Version history with Git (undo any change, back up to GitHub) | Yes |
| Several people coding the same game | Yes |
| Claude editing many scripts at once as plain files | Yes |
| Packages from Wally or Pesde | Yes |
| Your first small game | Not needed |
| Building maps, UI and models | No, Rojo is for code. Build those in Studio |

## Safe setup tips
- Install tools with a toolchain manager like Rokit (https://github.com/rojo-rbx/rokit) instead of random commands.
- **Read any command an AI gives you before you run it**, especially anything with `rm`, `del`, `Remove-Item` or "clean". Back up your project folder first. AI tools have deleted people's folders by running the wrong command.
- Keep your place file saved in Studio too, so you have a second copy.

## Related
- [[Tools and Libraries]]
- [[Open Source Modules and Libraries]]
- [[Connect Claude to Roblox Studio]]
- [[FAQ Start Here]]

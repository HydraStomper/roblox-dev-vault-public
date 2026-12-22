---
tags: [roblox, resources, docs, ai-workflow]
---
# Give Claude the Official Docs

How to download Roblox's own Creator Docs onto your computer so Claude reads the real, current docs instead of guessing from memory.

## Why
- AI models learned Roblox from old internet posts. They still suggest deprecated stuff like `wait()`, `PhysicsService` collision groups or `GetProductInfo` without `Async`.
- Roblox publishes its Creator Docs as an open-source repo: https://github.com/Roblox/creator-docs (license CC BY 4.0).
- With a local copy, Claude can search the exact page for any API before writing code.

## Download it (one time)
You need **git** (https://git-scm.com). Then open a terminal in a folder you keep your Roblox stuff in, and run:

```bash
git clone --depth 1 https://github.com/Roblox/creator-docs.git
```

`--depth 1` skips the history, so it downloads much less.

## Update it (every few weeks)
```bash
cd creator-docs
git pull
```

## What's inside
| Folder | What |
|---|---|
| `content/en-us/reference/engine` | The API reference: every class, property, method, event and enum |
| `content/en-us/luau` | Luau language guide |
| `content/en-us/` (the rest) | Guides by topic: `ui`, `physics`, `animation`, `audio`, `players`, `production`, `cloud-services` and more |

## Tell Claude to use it
Add this to your game's `CLAUDE.md`:

```
Official Roblox docs are downloaded at <path>/creator-docs.
Before using any Roblox API, search content/en-us/reference/engine for it
and follow the current docs. If an API is marked deprecated, use the replacement.
Only open the pages you need.
```

Or ask in the moment: "check the creator-docs folder for `TeleportService` before you write this".

## Tips
- Don't attach the whole folder to a chat. Claude Code can search it, so let it find the one page it needs.
- If this vault and the docs disagree, **the docs win**.
- Using the docs in your own notes or posts? Credit "Roblox Creator Docs" and link the CC BY 4.0 license.

## Related
- [[Tools and Libraries]]
- [[How to Use This Vault]]
- [[Free Guide - Connect AI to Roblox Studio]]
- [[DataStoreService]]

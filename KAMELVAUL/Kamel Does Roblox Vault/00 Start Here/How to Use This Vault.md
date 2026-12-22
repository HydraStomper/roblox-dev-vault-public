---
tags: [roblox, start-here, how-to]
---
# How to Use This Vault

How to set this vault up and get Claude to use it while you build your Roblox game.

## 1. Open it in Obsidian
1. Download Obsidian (free) from https://obsidian.md
2. Unzip the vault somewhere easy, like `Documents`.
3. In Obsidian: **Open folder as vault** and pick the `Adam Does Roblox Vault` folder.
4. Open [[Vault Map]] to see what's where.

Obsidian may ask if you trust the vault. This vault has no plugins, so there is nothing to turn on.

## 2. Read it yourself (the quick way)
- New to Roblox scripting? Read [[Luau Cheat Sheet]], [[Client vs Server]] and [[Where Scripts Go]] first.
- Making a game? Go in this order: [[Core Loop]] -> [[Build in Phases]] -> [[Player Data Saving]] -> the systems you need -> [[Pre-Publish Checklist]].
- Each main note is short. Open its `Deep Dives` folder when you want the full detail.

## 3. Let Claude read it (the powerful way)
The vault is plain `.md` files, so Claude can read it directly.

**Claude Code (recommended):**
1. Keep the vault folder somewhere fixed on your computer.
2. In your game's project folder, add a `CLAUDE.md` file. Start from [[CLAUDE.md Starter]].
3. Add a line telling Claude where the vault is and when to use it, for example:

```
Roblox reference notes are in <path to Adam Does Roblox Vault>.
Before building a system, read the matching note in "04 Systems" and its Deep Dives.
Before using a Roblox service, read its card in "03 Engine Reference".
Only read the notes you need for the current task.
```

4. When you ask for something, name the note: "Build the daily rewards system. Follow [[Daily Rewards]] from the vault."

**Claude in the browser or desktop app:** attach the notes you need to the chat (drag the `.md` files in). Two or three notes is enough. Don't attach the whole vault.

Stuck? The step-by-step for beginners (and the mistakes people make, like uploading the zip into a chat) is in [[FAQ - How Do I Set Up the Vault with Claude]].

## 4. Don't burn your usage
- Point Claude at **one or two notes**, not whole folders. The main notes are short on purpose.
- Many deep dives start with a **TL;DR** box. Tell Claude "read the TL;DR first, only read more if you need it."
- More tips: [[Saving Usage and Tokens]].

## 5. Copy-paste prompts
Every step of making a game has a ready prompt in `12 Prompts`, like [[Prompt - Plan a Game]] and [[Prompt - Fix a Bug]]. The `12 Prompts/Skills` folder has longer checklists Claude can follow for big jobs, like a security review. Start at [[Skills Start Here]].

## 6. Use the free assets
Textures, skies, models and icons are in `13 Assets`. See [[Assets Index]] for what's there and [[Importing Assets into Roblox]] for how to get them into Studio.

## Rules of thumb
- Roblox changes its APIs. If a note and the Creator Docs disagree, **the Creator Docs win**.
- Always test in Studio. Notes help Claude get it right first try, they don't replace testing ([[The Test Loop]]).
- Make it your own. Ideas are free, copying someone's game 1:1 is not ([[Porting a Game Idea the Right Way]]).

## Related
- [[README]]
- [[Vault Map]]
- [[CLAUDE.md Starter]]
- [[Saving Usage and Tokens]]
- [[Assets Index]]

---
tags: [roblox, faq, setup, ai-workflow]
---
# FAQ - How Do I Set Up the Vault with Claude

Step by step for complete beginners: what to download, where to put it, and how to get Claude to actually use it.

## The short answer
1. Unzip the vault into a folder that won't move (for example `Documents/Adam Does Roblox Vault`).
2. Use **Claude Code** (in the Claude desktop app's Code tab, or in a terminal) and give it that folder.
3. Tell Claude to read `00 Start Here/How to Use This Vault.md` first, then only the notes it needs.

That's it. You don't upload the vault anywhere.

## Mistakes people make
| Mistake | Why it doesn't work | Do this instead |
|---|---|---|
| Uploading the `.zip` into a chat | Chat can't usefully read a 400 MB zip full of models and textures | Unzip it and point Claude Code at the folder |
| Attaching all the PDFs and every note | Fills Claude's memory and burns your usage before you start | Give it 1-3 notes for the task you're on |
| Leaving it in Downloads and then deleting Downloads | Claude loses the path | Put it somewhere permanent |
| Opening a random note in the middle | You miss how the vault is laid out | Start at [[Vault Map]] |

## Option A: Claude Code (best)
1. Install the Claude desktop app and open the **Code** tab (or install Claude Code in a terminal).
2. Open your game's project folder.
3. Add a `CLAUDE.md` file to your project. Start from [[CLAUDE.md Starter]].
4. Add these lines to it, with your own path:

```
Roblox reference notes are in C:/Users/<you>/Documents/Adam Does Roblox Vault
Before building a system, read the matching note in "04 Systems".
Before using a Roblox service, read its card in "03 Engine Reference".
Only read the notes you need for the current task.
```

5. Connect Claude to Studio so it can build inside your place: [[Free Guide - Connect AI to Roblox Studio]].
6. Ask for one thing at a time and name the note: "Build daily rewards. Follow the Daily Rewards note in the vault."

## Option B: Claude chat (claude.ai or the app's Chat tab)
- Chat can't open folders on your computer, so drag in only the notes you need for this task (two or three `.md` files).
- If you use **Projects**, add a small set of notes you use every time (for example [[Luau Cheat Sheet]], [[Client vs Server]], [[Where Scripts Go]]). Don't add the whole vault.
- Chat can't build in Studio by itself. You copy the code into Studio yourself. For building straight into Studio, use Option A.

## Option C: other AI tools
The notes are plain Markdown, so any tool that can read files works (Cursor, Codex, Gemini CLI and others). Point it at the folder and give it the same instructions as above.

## Do I need Obsidian?
No. Obsidian is only for **you** to read the notes nicely (links, search, graph). Claude reads the `.md` files directly. Get it free at https://obsidian.md if you want to browse.

## Make the vault yours
Keep a small vault (or folder) for your own game too. Have Claude research what you want, save the findings there, and write down every style or mechanic you approve. Next session it already knows your game: [[Community Tips for Building with AI]].

## Check it worked
Ask Claude: "Which note in the vault explains saving player data, and what are its three biggest rules?" If it names the right note and answers from it, you're set up.

## Related
- [[How to Use This Vault]]
- [[CLAUDE.md Starter]]
- [[Saving Usage and Tokens]]
- [[Free Guide - Connect AI to Roblox Studio]]
- [[FAQ Start Here]]

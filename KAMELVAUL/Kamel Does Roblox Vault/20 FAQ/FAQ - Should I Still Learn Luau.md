---
tags: [roblox, faq, luau, learning]
---
# FAQ - Should I Still Learn Luau

If AI writes the code, do you still need to learn scripting? Yes, a little, and here's exactly how much.

## Why AI-built games break at "80% done"
The first 80% (parts, simple scripts, UI) comes fast. The last 20% breaks because of things you can only fix if you can read code:
- data that doesn't save, or saves twice ([[Player Data Saving]]),
- the client doing things only the server should do ([[Client vs Server]], [[Never Trust the Client]]),
- purchases that don't grant ([[Safe Purchases]]),
- bugs that only happen with 2+ players.

You don't need to write all of it. You need to **read it well enough to spot when it's wrong** and tell Claude what to fix.

## The minimum to learn
| Learn | Note | Why |
|---|---|---|
| Where scripts go and what runs where | [[Where Scripts Go]], [[Client vs Server]] | Most AI bugs are a script in the wrong place |
| Reading an error in the Output | [[Common Luau Errors]] | So you can paste the right line back |
| Variables, tables, loops, functions | [[Luau Cheat Sheet]], [[Tables and Loops]] | To read what Claude wrote |
| Events and RemoteEvents | [[Events and Connections]], [[RemoteEvents and RemoteFunctions]] | How client and server talk |
| ModuleScripts | [[ModuleScripts]] | How bigger games are organised |

A week of 30-minute sessions on those notes is enough to start reading AI code with confidence.

## Learn while you build
- Ask Claude to **explain** each script it writes in 3 lines before you move on.
- Change one number yourself (a price, a speed) and test it.
- When something breaks, try to guess why before asking Claude.

## Related
- [[Luau Cheat Sheet]]
- [[Client vs Server]]
- [[The Fix-It Loop]]
- [[FAQ Start Here]]

---
tags: [roblox, faq, mcp, troubleshooting]
---
# FAQ - The Studio MCP Stopped Working

A checklist for when Claude can't reach Roblox Studio, or the connection works but nothing happens.

## Try these in order
1. **Studio is open with a place loaded.** The MCP only works while a place is open.
2. **The server is on.** In Studio, check the MCP / Assistant settings: the Studio MCP server must be enabled, and your AI client should show up as connected.
3. **Restart your AI client** (Claude Code, Claude desktop, Cursor). Roblox says to do this once after every Studio update.
4. **Update both sides.** Many "it suddenly broke" problems were fixed by updating Studio or the AI client. Check the Roblox DevForum bug reports for your exact error first.
5. **Ask Claude to list Studios.** "List my open Roblox Studio windows." If it sees none, the connection is the problem, not your prompt. If you have several Studios open, tell it which one.
6. **Save the place to Roblox once** if HTTP or Open Cloud tools fail. Some tools only work on a place saved to Roblox, not a local file.
7. **Windows path with spaces:** if a setup script fails, try a folder path with no spaces.
8. **Reinstall the official plugin** in Claude Code (`/plugin`, search Roblox Studio) and run its setup again ([[Free Guide - Connect AI to Roblox Studio]]).

## "It's connected but won't make scripts"
- Studio's `execute_luau` tool has limits (for example it can't always require modules or make network calls). That's a Studio rule, not Claude refusing. Ask Claude to create the script as an instance instead and put the code in its Source.
- Check Studio's Output for red errors after each change.

## "It burns through my usage"
- Reading the Output every frame floods Claude with text. Remove spammy `print()` calls in loops, and ask for errors only.
- Screenshots are cheaper than videos. Use video only when motion matters.
- Script Sync or Rojo lets Claude read scripts as files instead of through many MCP calls ([[FAQ - Do I Need Rojo]]).
- More: [[Saving Usage and Tokens]].

## Where to look for fixes
- Roblox DevForum, Bug Reports and Announcements: search "Studio MCP".
- Official docs: https://create.roblox.com/docs/studio/mcp
- [[What's New in Roblox AI Tools]] for what changed recently.

## Related
- [[Connect Claude to Roblox Studio]]
- [[What's New in Roblox AI Tools]]
- [[FAQ - How Do I Let Claude See What It Built]]
- [[FAQ Start Here]]

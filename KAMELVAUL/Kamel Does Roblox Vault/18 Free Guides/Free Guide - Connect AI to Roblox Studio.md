---
tags: [roblox, free-guide, ai-workflow]
---
# Free Guide - Connect AI to Roblox Studio

Hook Claude Code or Codex straight into Studio so the AI can build and test your game.

By Adam | @adamdoesroblox

## What this does

Roblox Studio has an MCP server built in. MCP lets an AI coding tool like Claude Code or Codex plug straight into Studio. Once it's connected, the AI can see your game, read and edit scripts, run code, and even press Play to test it. No more copy-pasting code back and forth.

## What you need

- The latest version of Roblox Studio. Update it first, older versions don't have this.
- An AI coding tool: Claude Code (needs a paid Claude plan) or Codex CLI (comes with ChatGPT plans). Other tools like Cursor, Gemini CLI and VS Code work too.
- A test place you don't mind the AI editing while you learn.

> [!tip] Tip
> Regular ChatGPT or Claude chat can't see your game. You need the coding tool (Claude Code or Codex) for this to work.

## Fastest way: Roblox's official plugin (Claude Code or Codex)

Roblox now has an official plugin that sets everything up for you. If you use Claude Code or Codex, start here. If it doesn't work for you, use Steps 1 to 3 below instead.

**Claude Code:** type `/plugin`, search **Roblox Studio**, and install it.

**Claude desktop app:** go to **Customize**, then **Plugins**, find **Roblox Studio**, and install it.

**Codex:** run this, then open `/plugins` and install **Roblox Studio**:

```bash
codex plugin marketplace add Roblox/roblox-studio-agent-plugin
```

Then ask your AI:

```text
Get me set up with Roblox Studio.
```

It checks what's missing, opens Studio if needed, and tells you exactly where the one switch is that you need to turn on. To check it worked, ask "list my open Roblox Studio windows". It should name the place you have open.

Official page: https://github.com/Roblox/roblox-studio-agent-plugin

## Step 1: Turn on the MCP server in Studio

1. Open your place in Roblox Studio.
2. Open the Assistant panel.
3. Click the **...** menu, then **Manage MCP Servers**.
4. Turn on **Enable Studio as MCP server**.

Once it's on, Studio shows you a quick connect option and setup steps for different AI tools.

## Step 2: Connect your AI (easy way)

Use Quick connect if your tool is listed. It supports Claude Code, Codex CLI, Claude Desktop, Cursor, Gemini CLI, Antigravity and VS Code.

1. Go to **Assistant Settings**, then **MCP Servers**.
2. Open the **Quick connect** dropdown.
3. Turn on the tool you use.

> [!tip] Tip
> Don't see your tool in the list? Install it first, then restart Roblox Studio.

## Step 2 (backup): Connect with a command

If quick connect doesn't work, add the server yourself. Open a terminal and paste the command for your setup.

### Claude Code

**Windows**

```bash
claude mcp add Roblox_Studio -- cmd.exe /c %LOCALAPPDATA%\Roblox\mcp.bat
```

**Mac**

```bash
claude mcp add Roblox_Studio -- /Applications/RobloxStudio.app/Contents/MacOS/StudioMCP
```

### Codex

**Windows**

```bash
codex mcp add Roblox_Studio -- cmd.exe /c %LOCALAPPDATA%\Roblox\mcp.bat
```

**Mac**

```bash
codex mcp add Roblox_Studio -- /Applications/RobloxStudio.app/Contents/MacOS/StudioMCP
```

Restart your AI tool after adding it.

## Step 3: Check it worked

1. In Studio, open **Assistant**, then **...**, then **Manage MCP Servers**.
2. Look for the green indicator. It shows how many tools are connected.
3. Send your AI this test prompt:

**Copy this prompt**

```text
Use the Roblox Studio MCP to list what's in my game.
Tell me what's in Workspace and ServerScriptService,
then create a part called "TestPart" in Workspace.
```

If a TestPart shows up in Studio, you're connected. Now go grab [[Free Guide - AI Roblox Game Prompts]] and start with Phase 0.

## What the AI can do once connected

- Read, create and edit scripts
- Explore your game's Explorer tree and properties
- Run Luau code in Studio
- Start and stop Play to test your game and read the Output window
- Take screenshots of the viewport and move your character
- Search and insert assets from the Creator Store
- Record a short video of a playtest, and save your place with a version note (added Nov 2026)
- Create game passes and dev products, change settings and read analytics through Open Cloud, only with the permissions you give it per game (added Nov 2026)
- Generate meshes, textures, scenes, avatars and animations (some are betas)

Roblox adds tools often. The full list with dates is in the free vault: [[What's New in Roblox AI Tools]].

## Troubleshooting

- Restart both Roblox Studio and your AI tool. This fixes most problems.
- Make sure Studio is updated and the MCP server toggle is still on.
- If you used a JSON config, check for a missing comma or bracket. One typo breaks the whole file.
- Close extra Studio windows if the AI is editing the wrong place.
- Still stuck? Full checklist: [[FAQ - The Studio MCP Stopped Working]].

> [!warning] Watch out
> The AI can change anything in the place you have open. Only connect AI tools you trust, and save a copy of your game before big changes.

## Want more power?

Some devs use community-made MCP servers with extra debugging tools. They can be great, but they run code on your computer, so check that they're popular and recently updated before you install one. The official plugin or the built-in server is the safest place to start. Watch out for new GitHub repos named like "Best Roblox MCP Server 2026" with no license and an .exe to download: those are malware.

A list of trusted free tools, skills and plugins is in the free Adam Does Roblox Vault: [[Community GitHub Skills and Repos]].

Stuck? Ask in the help channel of the Adam Does Roblox Discord. Follow @adamdoesroblox for more free resources.

*Not affiliated with or endorsed by Roblox Corporation, Anthropic, or OpenAI.*

## Related

- [[Free Guide - AI Roblox Game Prompts]]
- [[Connect Claude to Roblox Studio]]
- [[Built-In Studio MCP vs Community MCP Servers - Migration Guide]]
- [[MCP Workflows for Scripting and Debugging]]

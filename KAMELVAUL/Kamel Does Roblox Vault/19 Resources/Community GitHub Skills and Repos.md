---
tags: [roblox, resources, ai-workflow, skills]
---
# Community GitHub Skills and Repos

Open-source Claude skills, MCP servers and starter projects for Roblox, from GitHub and the dev Discords. All of them have an open license (checked 2026-11-18, new entries checked 2026-12-03).

> [!info] Links, not copies
> Install from each project's own GitHub page so you get the latest version and the real license file.

## Start here: Roblox's official plugin for Claude
| Repo | Link | What it does | License |
|---|---|---|---|
| **Roblox Studio (official)** | https://github.com/Roblox/roblox-studio-agent-plugin | Roblox's own plugin for AI assistants. In Claude Code run `/plugin`, search **Roblox Studio** and install it (Claude desktop: Customize > Plugins). Then ask "get me set up with Roblox Studio" and it walks you through the rest. | MIT |

This is now the easiest way to connect Claude to Studio ([[Connect Claude to Roblox Studio]]). The older official `studio-rust-mcp-server` repo is archived, so use the plugin instead.

## Claude skills for Roblox
| Repo | Link | What it does | License |
|---|---|---|---|
| **roblox-dev-skill** | https://github.com/MSayib/roblox-dev-skill | One skill that makes your agent a Roblox expert: Luau, architecture, common mistakes. | MIT |
| **roblox-skills (34 skills)** | https://github.com/AshExplained/roblox-skills | Skills for ideas, Luau architecture, gameplay systems and more. | MIT |
| **roblox-suite** | https://github.com/nonlooped/roblox-suite | A skill set focused on modern, non-deprecated Luau. | MIT |
| **ro-engineer** | https://github.com/excaldev/ro-engineer | Specialised skills for Roblox engineering tasks. | MIT |
| **roblox-agent-skills** | https://github.com/afrxo/roblox-agent-skills | Small set of Agent Skills for Roblox dev. | MIT |
| **animate-roblox-characters** | https://github.com/dillydog580/animate-roblox-characters | R6/R15 animations made with Blender through Claude. | MIT |
| **roblox-brain** | https://github.com/tabooharmony/roblox-brain | A skill library of Roblox Studio knowledge for coding agents. Fills the gaps Claude has about the engine. v3 (Nov 30, 2026) is a full rewrite, follow its upgrade steps if you had v2. | MIT |
| **roblox-skills** | https://github.com/el4cteo/roblox-skills | An open list of Roblox skills for AI agents, many skills in one repo. | MIT |
| **vfxskill** | https://github.com/adnvli/vfxskill | A skill for polished VFX: particles, beams, trails and tweened effects. | MIT |
| **Stud UI Clean** | https://github.com/TemporaryLooker22/Stud-UI-Clean-Roblox | A skill + tested Luau kit for chunky stud-style simulator UI. Built for Claude Code (other agents may skip the skill). Preview screenshots are in the repo's `assets/screenshots` folder. | MIT |
| **figma-to-roblox-ui** | https://github.com/xtrair/figma-to-roblox-ui | A Claude skill that turns Figma frames into Roblox UI using Scale and anchor points, so it works on phones. | MIT |
| **RoClicks skills** | https://github.com/zriptic/roclicks-skills | 6 Claude Code skills (game pipeline, UI maker, VFX, trailer and more) from the RoClicks site. New and small, so read each SKILL.md before installing. | MIT |

## Studio connection
| Repo | Link | What it does | License |
|---|---|---|---|
| **robloxstudio-mcp** | https://github.com/Chrrxs/robloxstudio-mcp | A community MCP server for Studio: playtest control, screenshots, input, multiplayer testing and runtime debugging. | MIT |

| **rbx-studio-mcp** | https://github.com/EL4CTEO/rbx-studio-mcp | Community Studio MCP with undo-safe batched script edits, real input in playtests, screenshots, and syncing scripts to disk. | MIT |
| **roblox-studio-mcp-doctor** | https://github.com/edemarest/roblox-studio-mcp-doctor | Finds and fixes common "Studio MCP won't connect" problems ([[FAQ - The Studio MCP Stopped Working]]). | MIT |

Start with the official plugin above. Try the community server if you need extra playtest control or screenshots. Docs for the built-in Studio MCP: https://create.roblox.com/docs/studio/mcp

## Bigger toolkits
| Repo | Link | What it does | License |
|---|---|---|---|
| **awesome-gamedev-agent-skills** | https://github.com/gamedev-skills/awesome-gamedev-agent-skills | 79 game-dev skills (design, art, audio, testing) for many engines, Roblox included. | Apache-2.0 |
| **blender-skills** | https://github.com/EL4CTEO/blender-skills | Blender workflows as skills, for making models and rigs with Claude ([[Connect Claude to Blender]]). | MIT |
| **Roqer** | https://github.com/S4US/Roqer | An open-source AI agent that builds, scripts and playtests in Studio. | AGPL-3.0 |

More Luau modules (data, networking, combat, UI) are in [[Open Source Modules and Libraries]].

## Starter projects and modules
| Repo | Link | What it does | License |
|---|---|---|---|
| **roblox-game-boilerplate** | https://github.com/frrazer/roblox-game-boilerplate | A clean project layout made for AI agents: Rojo, Wally, typed networking, ProfileStore data, strict Luau. Good if you want a real file-based setup. | Unlicense (public domain) |
| **ViewportStencil** | https://github.com/sebasvcx/ViewportStencil | Show models "inside" surfaces with ViewportFrames: ground cracks, holes, portals, without cutting parts. | MIT |
| **Rokit** | https://github.com/rojo-rbx/rokit | Installs and pins versions of Rojo, Wally, StyLua and the rest. | MIT |

## Make Claude check before it codes
| Repo | Link | What it does | License |
|---|---|---|---|
| **roblox-devforum-mcp** | https://github.com/EL4CTEO/roblox-devforum-mcp | Read-only MCP: Claude searches DevForum bug reports, the Creator Docs and the API list before writing Luau, so it stops using old APIs. | MIT |
| **Brickwise (roblox-logics-mcp)** | https://github.com/EL4CTEO/roblox-logics-mcp | A lookup MCP for how Roblox systems really work now, with sources. | MIT |
| **luaudit** | https://github.com/TabooHarmony/luaudit | Luau checks plus hooks that run as soon as Claude writes a file, so mistakes get caught right away. | MPL-2.0 |
| **roblox-agents.md** | https://github.com/nheidloff/roblox-agents.md | A ready-made AGENTS.md for Roblox projects (Rojo, MCP for docs and tests). Use it next to [[CLAUDE.md Starter]]. | MIT |

## Let the AI test and see its work
| Repo | Link | What it does | License |
|---|---|---|---|
| **rocale-cli (official)** | https://github.com/Roblox/rocale-cli | Roblox's CLI that runs your place's Luau in the cloud through Open Cloud, so tests run without opening Studio. | MIT |
| **Rehearse** | https://github.com/alexander-michaelides/rehearse | Multiplayer end-to-end tests (up to 8 players) that Claude can run through the Studio MCP. Ships an AGENTS.md. | MIT |
| **roblox-engine-emulator** | https://github.com/Anime-Vanguards/roblox-engine-emulator | Runs your game's own Luau offline in an emulated engine, much faster than real time. Lets an agent playtest hours of content in minutes ([[Community Tips for Building with AI]]). Your code may need changes to run in it. | GPL-2.0 |
| **roblox-ui-renderer** | https://github.com/Anime-Vanguards/roblox-ui-renderer | Renders Roblox UI outside Studio the way Studio shows it, with a storybook and live preview, so Claude can check UI without opening Studio. | GPL-2.0 |
| **roblox-object-renderer** | https://github.com/Anime-Vanguards/roblox-object-renderer | Renders models and places outside Studio the way Studio draws them. | GPL-2.0 |
| **roblox-headless-renderer** | https://github.com/TabooHarmony/roblox-headless-renderer | Renders places, models, UI and VFX from the command line, so an agent can look at its work. | Apache-2.0 |
| **open-game-eval (official)** | https://github.com/Roblox/open-game-eval | Roblox's own benchmark for AI agents doing Studio tasks. Good for seeing what models still get wrong. | MIT |

More on this: [[FAQ - How Do I Let Claude See What It Built]].

## 3D models: Blender and Blockbench
| Repo | Link | What it does | License |
|---|---|---|---|
| **Roblox Blender plugin (official)** | https://github.com/Roblox/roblox-blender-plugin | Upload meshes from Blender straight to Roblox. | MIT |
| **Roblox-BlenderBridge** | https://github.com/TylerAtStarboard/Roblox-BlenderBridge | Live-syncs meshes, textures and rigs from Blender into Studio, then bulk uploads. | MIT |
| **roblox-mcp-workflow** | https://github.com/dazacode/roblox-mcp-workflow | A Claude Code workflow on top of the Studio MCP: headless Blender asset pipeline, triangle budgets, previews. | MIT |
| **blockbench-mcp** | https://github.com/sosadly/blockbench-mcp | Lets Claude build, texture and animate blocky low-poly models in Blockbench (https://blockbench.net, free). Made for Minecraft, but works for Roblox: export glTF/glb or OBJ, not FBX. Its `execute_script` tool runs code inside Blockbench, so turn it off unless you need it. | MIT |

| **sand3d to Roblox (gist)** | https://gist.github.com/WarforgeTech/da2502c043b1cbc82dadf7f1b2ecdda7 | Instructions for bringing 3D props into Studio through Blender. Can use a lot of tokens. | none stated (read it, don't re-share) |

The three Anime Vanguards tools above are GPL-2.0: free to use, but don't copy their code into anything you sell.

Popular but copyleft (fine to use, don't copy their code into anything you sell): Blender MCP https://github.com/ahujasid/blender-mcp (GPL-3.0) and the Blockbench MCP plugin https://github.com/jasonjgardner/blockbench-mcp-plugin (GPL-3.0). See [[FAQ - Can Claude Make 3D Models for Roblox]].

## Sound, voice and images
| Repo | Link | What it does | License |
|---|---|---|---|
| **earshot** | https://github.com/Leonxlnx/earshot | Gives your coding agent sound effects: describe a sound in plain words and it makes it, so your game isn't full of generic AI beeps. | MIT |
| **VoiceStudio** | https://github.com/debpalash/voicestudio | Open-source, fully local voice tool (voice design, cloning, dubbing). An ElevenLabs alternative for NPC voice lines. | AGPL-3.0 |
| **codex-image-in-cc** | https://github.com/KingGyuSuh/codex-image-in-cc | Claude Code plugin that lets you generate images through the Codex CLI's image tool. Needs Codex. | Apache-2.0 |

Only clone voices you have the right to use, and remember every uploaded sound goes through Roblox moderation.

## Open Cloud from the terminal
| Repo | Link | What it does | License |
|---|---|---|---|
| **rbxoc** | https://github.com/Gareji-AI/rbxoc | Unofficial Open Cloud CLI made for agents (JSON output). New project, so check it before giving it an API key. | MIT |

| **Flaming Fox Creative tools** | https://flamingfoxcreative.com/tools | Free web tools (image editor, converter, compressor) plus Roblox tools, including creating game passes and dev products in bulk. | site terms |

The Studio MCP can now do most Open Cloud jobs itself ([[What's New in Roblox AI Tools]]). Any tool that asks for an Open Cloud API key can change your games: give it a key with only the permissions it needs, for one experience, and delete the key when you're done.

## Keep skills safe
| Repo | Link | What it does | License |
|---|---|---|---|
| **SkillSpector** | https://github.com/nvidia/skillspector | Scans third-party AI skills for malicious patterns, prompt injection and risky commands before you install them. | Apache-2.0 |

> [!warning] Skills run with your permissions
> A skill can tell Claude to run commands on your computer. Only install skills from a repo you can read, read the `SKILL.md` first, and scan anything from a zip someone posted in Discord.

> [!danger] Fake "MCP" and "skill" repos
> GitHub search is full of new repos with names like "Best Roblox Studio MCP Server 2026" or "Roblox Profile Tracker 2026": no license, a few weeks old, stars that appeared overnight, and a download button for an .exe or zip. Those are malware. Stick to the repos listed here, or ones that have a real license, a long commit history and code you can read.

## How to add one to your project
1. Open the repo and read the README + license.
2. Tell Claude: "install the skill from <repo link> into this project" (or clone it into your `.claude/skills` folder).
3. Add one line to your `CLAUDE.md` saying the skill exists and when to use it ([[CLAUDE.md Starter]]).
4. Test it on a copy of your place first.

## Related
- [[Community Resources]]
- [[Tools and Libraries]]
- [[Connect Claude to Roblox Studio]]
- [[CLAUDE.md Starter]]

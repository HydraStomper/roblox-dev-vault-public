---
tags: [roblox, resources, ai-workflow, mcp, news]
---
# What's New in Roblox AI Tools

Every official Roblox AI and Studio MCP update in 2026 that changes how you build with Claude, newest first, with the link to the announcement. Checked 2026-12-03.

> [!info] How to use this note
> Roblox ships AI features fast and many start as **betas** (turn them on in Studio under File > Beta Features). If something here doesn't match your Studio, update Studio and read the linked post. The post always wins over this note.

## The big picture
- **Studio is now an MCP server.** Claude Code, Codex, Cursor and others can connect to Studio and build, test and screenshot inside your place ([[Connect Claude to Roblox Studio]], [[Free Guide - Connect AI to Roblox Studio]]).
- **The agent can now reach Open Cloud** (game passes, dev products, settings, analytics, badges) with permissions you set per game.
- **Generation tools** (meshes, textures, scenes, avatars, animations) work from Assistant and from your MCP client.
- **Skills** exist on both sides: Roblox Assistant has its own skill format, and Claude Code has skills ([[Community GitHub Skills and Repos]]).

## Studio MCP updates
| Date | What changed | Link |
|---|---|---|
| 2026-12-03 | More Open Cloud access (older APIs like badges work), new permissions show up live, analytics access back, new auto-loaded `rbx-ugc-validation` skill that explains and fixes UGC upload errors. Roblox says publishing through MCP is next. | https://devforum.roblox.com/t/5014640 |
| 2026-11-20 | `screen_capture` can record **video** of a playtest (screenshots are still the default, they're cheaper). `save_place` saves with a version note without publishing. `submit_feedback` lets the agent report tool problems. | https://devforum.roblox.com/t/4998177 |
| 2026-11-04 | New `open_cloud_invoke` tool: the agent can create dev products and game passes, change settings and read analytics, inside the access level you pick per game (Safe, Balanced, Full or Custom). Your login details are never shown to the AI. New skills for Open Cloud and importing models. | https://devforum.roblox.com/t/4975849 , docs: https://create.roblox.com/docs/studio/mcp-open-cloud |
| 2026-08-19 | Every tool call names which Studio window it targets, so several Studios and agents can work at once. Assistant Settings > MCP Servers shows connected clients. Restart your AI client once after Studio updates. | https://devforum.roblox.com/t/4820583 |
| 2026-05-28 | Testing APIs for agents: StudioTestService, VirtualInput, device simulator service. | https://devforum.roblox.com/t/4657854 |
| 2026-04-24 | Quick Connect for MCP clients and a data-model search subagent. | https://devforum.roblox.com/t/4596579 |
| 2026-04-09 | Playtest Agent (beta): a subagent that playtests for you and runs on Roblox's model, not your tokens. | https://devforum.roblox.com/t/4566767 |
| 2026-02-21 | Bring your own Claude, OpenAI or Gemini key to Roblox Assistant. | https://devforum.roblox.com/t/4415631 |

## Generation tools (mostly betas)
| Date | Tool | What it does | Link |
|---|---|---|---|
| 2026-11-05 | Prompt to Animation | R15 animations from text (up to about 10 seconds), and converts R6 clips to R15. `/generate_animation` in Assistant or the MCP `generate_animation` tool. Hard moves (sports, swimming) still struggle. | https://devforum.roblox.com/t/4977709 |
| 2026-10-30 | Scene Generation | An editable scene (models, textures, terrain) from a prompt and/or an image. `/generate_scene` or right-click > Generate > Scene. | https://devforum.roblox.com/t/4966611 |
| 2026-10-29 | Prompt-to-Avatar | Game characters (R15) from text, via Avatar Setup, Assistant or MCP. | https://devforum.roblox.com/t/4964945 |
| 2026-10-22 | Text-to-Speech assets | Bake voice lines in Studio with `AssetService:CreateAssetAsync`. | https://devforum.roblox.com/t/4950480 |
| 2026-10-16 | Texture Quality mode | Fast mode: quick 1K colour texture. Quality mode: 4K PBR. Try ideas on Fast, finish on Quality. | https://devforum.roblox.com/t/4938282 |
| 2026-09-23 | Texture tools + Segment Any Mesh | Restyle meshes with generated textures, split imported meshes into parts. | https://devforum.roblox.com/t/4890084 |

## Other useful changes
| Date | Change | Why it matters for AI | Link |
|---|---|---|---|
| 2026-11-18 | Copy and paste instances as JSON | Paste AI-made JSON straight into Studio to create or batch-edit instances, attributes and tags | https://devforum.roblox.com/t/4996012 |
| 2026-09-01 | Auto-generated publish notes | Version notes written for you on publish | https://devforum.roblox.com/t/4844461 |
| 2026-07-09 | Creator-authored Assistant skills | Write your own skills for Roblox Assistant (`/rbx-create-skill`) | https://devforum.roblox.com/t/4728447 , docs: https://create.roblox.com/docs/assistant/skills |
| 2026-06-17 | Script Sync (full release) | Your scripts as real files on disk without Rojo, so Claude Code can edit them as files ([[FAQ - Do I Need Rojo]]) | https://devforum.roblox.com/t/4688454 , docs: https://create.roblox.com/docs/scripting/sync |

## Coming next (announced, not shipped)
From the RDC 2026 and fall roadmap posts: publishing through MCP, NPC behaviour from prompts, branch and merge, play on the web. Track them at https://create.roblox.com/updates/roadmap .

## Also worth knowing
- **Roblox Build** is a separate prompt-to-game tool on mobile, inside the Roblox app. It's simpler than Studio + Claude and gives you less control: https://create.roblox.com/docs/ai/build
- **AI training opt-out:** Creator Hub has data-sharing settings for whether your work can be used to train Roblox AI ([[FAQ - Can Using AI Get My Game Banned]]).
- Official overview of every AI feature: https://create.roblox.com/docs/ai/accelerated-workflows

## Related
- [[Connect Claude to Roblox Studio]]
- [[Free Guide - Connect AI to Roblox Studio]]
- [[Community GitHub Skills and Repos]]
- [[FAQ - The Studio MCP Stopped Working]]
- [[Community Resources]]

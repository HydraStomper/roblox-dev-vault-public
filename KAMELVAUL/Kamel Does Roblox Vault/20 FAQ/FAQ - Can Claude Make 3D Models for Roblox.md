---
tags: [roblox, faq, modeling, blender]
---
# FAQ - Can Claude Make 3D Models for Roblox

Yes, with the right tools. Here are the ways, from easiest to most control.

## Options
| Way | Good for | Setup |
|---|---|---|
| Parts in Studio (Studio connection) | Blocky props, buildings, obby pieces | [[Free Guide - Connect AI to Roblox Studio]] |
| Roblox's built-in AI generation in Studio | Quick props from a text prompt | Inside Studio, check the Creator Docs for what's available now |
| Blender + Claude (MCP or Python scripts) | Real meshes: rounded shapes, characters, detailed props | [[Connect Claude to Blender]] |
| Blockbench + Claude | Low-poly, blocky, voxel-style models | Blockbench MCP, see [[Community GitHub Skills and Repos]] |
| Free model packs | Props you don't need to make | `13 Assets`, [[Free Asset and Audio Sites]] |

## Getting better models out of Claude
- Give a reference image and the size in studs.
- Tell it to use **every tool**, not just cubes: bevels, cylinders, booleans, curves. If you don't, it often builds everything from boxes.
- Ask for low-poly with clean edges. Roblox games run on phones.
- Model in pieces (body, then details), screenshot each step and compare to the reference.
- Use a Blender skill so Claude knows Blender's tools properly (see [[Community GitHub Skills and Repos]]).

## Getting it into Roblox
Export as `.fbx` or `.obj`, then import with Studio's 3D Importer. Watch the scale and the triangle count. Full steps: [[Importing Models]] and [[Importing Assets into Roblox]].

## Rules
- Only use models you made or that have a license that allows games (CC0 is safest).
- Don't rip models from other Roblox games.

## Related
- [[Connect Claude to Blender]]
- [[Importing Models]]
- [[FAQ - Why Do My AI Maps Look Bad]]
- [[FAQ Start Here]]

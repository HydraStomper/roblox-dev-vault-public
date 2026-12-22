---
type: resource
tags: [resource, workflow]
status: active
---

# Tools and Workflow

## How the owner and the AI work
- **Roblox Studio** (connected through the Studio tools): the AI reads the game, runs Luau, tests, and builds. It never edits an existing game the owner did not ask it to touch.
- **Blender** (connected): modeling and rendering ([[Blender Builder Library]], [[Blender to Roblox Export]]).
- **Figma** (connected): all UI is designed here and approved before import ([[UI Creation Workflow]]).
- **Obsidian** (this vault): the standards and notes the AI follows. Start from [[00 Home]].
- **Files on the PC:** the vault itself and the icon folder `Desktop/Vectors` ([[UI Icons]]).
- **Code style:** plain ModuleScripts, strict typed Luau ([[Scripting]]). No Rojo/Wally/frameworks unless the owner asks.

## Workflow for a new game
The full process is [[Game Creation Process]]. In short:
1. Owner prompt -> Game Brief ([[Project Template]]).
2. Systems + economy ([[Economy and Balancing]]).
3. Grey-box prototype of the owner's loop.
4. Style Selection Round + Figma UI approval.
5. Vertical slice, then content ([[Scripting]], [[Data and Saving]], [[Networking and Security]]).
6. Polish: [[Game Feel]], [[Audio]], [[VFX and Lighting]], [[Performance]].
7. [[Game Quality Checklist]] and [[Launch Checklist]]; publish; measure ([[Analytics Plan]]).

## Testing rules
Test everything that can be tested (modules run against fakes in Studio, Play tests for behavior). State plainly what was not tested. Never claim a result that was not seen.

---
tags: [roblox, faq, maps, building]
---
# FAQ - Why Do My AI Maps Look Bad

The usual reasons AI-built maps look cheap or wrong, and the fixes that work.

## The big five
| Problem | Fix |
|---|---|
| Claude writes a place file or a giant script instead of building in Studio | Connect it to Studio ([[Free Guide - Connect AI to Roblox Studio]]) so it places parts in your real place |
| It can't see what it built, so it guesses | Have it take a screenshot after every piece and compare to your reference ([[FAQ - How Do I Let Claude See What It Built]]) |
| One giant prompt for the whole map | Build in pieces: layout and blockout first, then each area, then props, then lighting |
| No style rules | Give it a short style sheet: material list, colour palette, stud textures or smooth, part sizes |
| Everything is plain blocks | Ask for wedges, cylinders, unions and meshes, and import real models for props ([[Importing Models]]) |

## A workflow that works
1. **References:** 3-5 screenshots of the look you want, from games you like. Use them for style only, never copy a map 1:1 ([[Porting a Game Idea the Right Way]]).
2. **Write the brief:** what the player does here, the path they walk, where the spawn, shop and main activity are ([[Map Layout Rules]]).
3. **Blockout:** grey parts only, right sizes, playtest it. Fix scale now (doors, paths, jump gaps), not later.
4. **One area at a time:** "Build only the spawn area. Use these materials. Screenshot when done."
5. **Compare and fix:** "Here's the reference and your screenshot. List 5 differences, then fix them." Making Claude list the differences first stops it from saying "looks good" when it doesn't.
6. **Props and detail:** models from the asset packs in `13 Assets` or [[Free Asset and Audio Sites]].
7. **Lighting last:** it changes the whole look ([[Lighting Presets]]).
8. **Performance check** on a phone before you call it done ([[Performance and Streaming]]).

## Style tips
- Bright, saturated colours read well on small phone screens. Keep 3-4 main colours, not 12.
- Stud textures or smooth plastic: pick one and tell Claude to use it everywhere.
- Big, clear paths. Players should never wonder where to go.
- Leave space. AI loves filling every gap with random blockers.

## Model choice
Harder visual tasks like maps go better with a stronger model and higher effort. If you're on a small plan, do the blockout yourself in Studio and let Claude do the detail pass.

## Related
- [[Building Maps with AI]]
- [[Prompt - Build a Map]]
- [[Map Layout Rules]]
- [[FAQ - Can Claude Make 3D Models for Roblox]]
- [[FAQ Start Here]]

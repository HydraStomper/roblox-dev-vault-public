---
tags: [roblox, resources, learning, open-source]
---
# Learn from Open Source Games

Real games whose creators made the place or code public on purpose. Open them in Studio, see how a finished game is put together, and ask Claude to explain the parts you don't get.

> [!warning] Learn from them, don't re-upload them
> "Uncopylocked" means you can open and study it. It does **not** mean you can publish it as your game. Use them to learn how systems are built, then build your own ([[Porting a Game Idea the Right Way]]). Some have licenses (shown below) that say exactly what you may reuse.

## Places and projects
| Game / project | Link | What to study | License |
|---|---|---|---|
| **Mass Uncopylocked** (35 games and projects) | https://devforum.roblox.com/t/2880269 | Lots of complete small games in one post | see post |
| **asimo3089's uncopylocked games** | https://devforum.roblox.com/t/4908296 | How an experienced dev structures games | see post |
| **Miner's Haven** | https://devforum.roblox.com/t/350767 | A full factory / tycoon game | see post |
| **Ruddev's Battle Royale** | https://devforum.roblox.com/t/340548 | Weapons, rounds and a shrinking zone | see post |
| **Lots of free and open-sourced games** | https://devforum.roblox.com/t/525670 | A collection thread | see post |
| **Slither** | https://github.com/littensy/slither | A modern codebase (roblox-ts) for a casual game | MIT |
| **Price Point** | https://github.com/Fizzyhex/price-point | A small guessing game, clean structure | GPL-3.0 (if you reuse code, your game's code must be shared too) |
| **Mass open-sourcing (farewell post)** | https://devforum.roblox.com/t/4524124 | A dev's whole library of systems | see post |

## How to study one with Claude
1. Open the place in Studio with Claude connected ([[Connect Claude to Roblox Studio]]).
2. Ask: "Map this game for me. List every script, what it does, and how the scripts talk to each other."
3. Pick one system (shop, rounds, data). Ask: "Explain how this works step by step, and what would break if I removed X."
4. Write down what you learned in your own notes, then build your version in your own place.
5. Never copy their models, UI art, names or sounds into your game.

## Free models are not the same thing
Toolbox free models are uploaded by anyone and can hide scripts that break or backdoor your game. Check every script inside before you keep one ([[Importing Assets into Roblox]]).

## Related
- [[Open Source Modules and Libraries]]
- [[Porting a Game Idea the Right Way]]
- [[Community Resources]]
- [[Core Loop]]

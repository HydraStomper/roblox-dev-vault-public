---
type: inbox
tags: [alexandria, handoff]
---

# Alexandria (Sea Road Rush) - handoff prompt, 2026-11-13, after Phase 10

Paste this to the next AI.

---

You are continuing **Sea Road Rush**, an Alexandria (Egypt) driving game for kids on Roblox. Its four modes are Free Roam taxi, Sea Road Dash bike run, Checkpoint and Racing, plus a lobby.

**Setup**
1. The vault is the Obsidian folder `C:\Users\PC\Documents\Roblox Dev Vault`. It is its own git repo: https://github.com/HydraStomper/roblox-dev-vault (branch `main`).
   - Run `git fetch` and `git log HEAD..origin/main` first; a friend and the owner's Mac push here too.
   - Commit only the files you changed, by explicit path. Never use `git add -A`, never commit the unrelated deletions in the working tree, never touch the old repo in `C:\Users\PC`.
   - Push after each finished step when the owner allows it.
2. Read `CLAUDE.md`, then `01 Projects/Alexandria Driving Game/Alexandria Driving Game.md`, then **`01 Projects/Alexandria Driving Game/Handoffs/Alexandria Handoff Phase 10.md`** (newest), then Phase 9 if you need the taxi side.
3. The Studio place is "Untitled Experience", placeId <place id>, universe <universe id>. Last saved version 152. It is **not published**: the owner publishes; never publish or change the audience.

**State**
- Every mode is built and loads cleanly. Free Roam and Sea Road Dash are polished; Checkpoint and Racing are grey box.
- All modes are in ONE place. A public server is the Lobby; each mode runs in a reserved server with the mode in the teleport data (`PlaceConfig.pick`). In Studio, set the Workspace attribute `Mode` for a test and clear it before saving.
- Code: plain strict Luau ModuleScripts, server authoritative. Services and Controllers are loaded by `Main` per mode (`PlaceConfig.MODULES`). The shared temporary UI look is in `Shared.UIKit`.
- Every script is mirrored in `06 Attachments/scripts/alexandria/`. After any change, hash-check Studio against the vault: the hash is `(h*31 + byte) % 2147483647` over the LF-normalised source.

**Rules**
- Kids of all ages: one short line per screen, big buttons, nobody hurt, nothing taken from the player, English only, no real brands.
- Every action needs a sound, a visual and a motion. Phone first, 30 FPS on a low-end phone.
- Show the owner pictures and get a yes before adding new visuals. The autonomy run that allowed otherwise is over.
- No art from Make a Burger, Shear the Sheep or Fire Game. Never touch Loot The Luggage.
- Be honest about what was and was not tested.

**Next:** the "Next" list at the end of the Phase 10 handoff. The first items wait on the owner: they play it, publish, then test teleports, saving and phone FPS live.

---
type: project
tags: [project, roblox, simulator, kids]
status: active
---

# Fire Game

The owner's firefighter game. Working copy: Studio place **BackupFireGame** (place id 120456006463883). The game's name is still to be confirmed.

## UI
- Style: [[Grey Bar Stud Button UI]], from the owner's "reference style" frame.
- Figma master: file "Game ui" (`Xeafd0TVl2LmeVATbmZXSg`), page **Brainrot UI**. Background on every frame is the owner's plain `BKG`.
- Builder, preview, export and Studio pack: `06 Attachments/brainrot-ui/figma/`. Image ids: `06 Attachments/ui-icons/fire_game_ids.json`.
- Studio check pictures from the import: `06 Attachments/brainrot-ui/studio-check/`.

## Imported 2026-11-06
Owner approved in chat. All are switched off, in `StarterGui/Fire Game UI`: BrainrotInventoryHUD, BrainrotInventory, SpinHUD, Spin, RobuxShop, GamepassIcons, DailyRewards, PlaytimeRewards, Rebirth, Revive. `BigTextWatcher` in the same folder keeps big labels sized to the screen. Specs are stored in `ServerStorage.DevTools.FigmaSpecs.FireGameUI`, so a rebuild needs no upload.

The live UI is untouched: `FullGameGUI` still runs the game through `GuiController`, `RebirthController` and `ShopController`.

## Wiring still to do
No button in the imported UI does anything yet.
- **Can use existing code:** Rebirth (`RebirthController`), Revive (`GuiController` offer, `GameConfig.ReviveSeconds` = 10, `Products.Revive`), Robux Shop (`ShopController`, `PassService`). `TimerLabel` on Revive is the 10 second countdown, not a survivor count.
- **Needs new game systems:** brainrot inventory, spin, daily rewards and playtime rewards. A code search found none of them in the live game; only the archived fishing game mentions brainrots.
- Script hooks: `CashBar/Fill`, `BrainrotGrid`, `SlotList`, `PassList`, `CashList`, `RewardGrid`, `Wheel` (AnchorPoint 0.5, 0.5, turn it to spin), `CountBadge`, `TimerBox`.

## Stand-ins to replace
Brainrot art and names, wheel prizes, pass names, and all prices and rewards in the imported UI. Spins are free only: the vault bans paid random items ([[Monetization]]).

## Tested
In a Play test at 1920x1080: all 32 images loaded and 0 UI errors. All 10 screens looked right in Studio captures, read by eye against the Figma frames. At a simulated 844x390 phone screen every label fits; the smallest text is the inventory rarity word at 10.6 px, under the 12 px guide. The inventory grid and shop lists grew and scrolled when items were added. Not tested: real phones, touch, or any button behaviour.

Related: [[Figma to Studio Import]], [[UI Style Index]]

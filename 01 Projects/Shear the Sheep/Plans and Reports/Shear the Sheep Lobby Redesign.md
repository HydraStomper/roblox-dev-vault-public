---
type: note
tags: [shear-the-sheep, plan]
---

# Shear the Sheep: lobby redesign brief (owner, 2026-11-09)

Related: [[Shear the Sheep]], [[Shear the Sheep Next Work Queue]]. Reference pictures (layout only, not style): `06 Attachments/ui-references/shear-the-sheep-lobby-2026-11-09/`.

## Owner's rules for this job
- Images are for **layout only**, not style. Keep the game's own style.
- Ask all questions first (done 2026-11-09), then work without stopping. Check for clipping and wrong placements when done.
- Send the owner every new UI and every map change for review. Classes UI must be made in Figma first and approved before it is built.
- Do not over-engineer. Simple and clear for children.
- Figma: draft mode, never ask ([[02 Areas/UI/UI]]).

## Lobby layout (answers)
- Mapping: Limited Event chest = **Daily Reward**; Pets barn = **Cosmetic Shop** (our Barn); Pet Accessories stall = **Index**; Upgrades stall = **Gem Perks**; Classes stall = **Classes**; Join the Group gift = **Free Gems**; 3 leaderboards = Sheep, Wins, Fastest; small board beside them = **Badges**; 4 party pads in a row.
- Feedback mailbox and update countdown: **left out**.
- VIP Corner: somewhere it is never hidden behind anything.
- Stalls: build in the **current map style**, vault model rules waived for this part. No shopkeepers (kept simple).
- Floor pads: **every** pad uses the reference pad types (blue ring with a light wall, white rectangle outline with smoke, white and yellow glow, green square for party pads). **Billboard GUIs over stations are removed.**

## Classes UI
- Layout like reference 08: class list with chances on the left, spin panel at the bottom, slot and selected class on the right, Back button.
- Lucky Spin dev products (5x luck): x1, x5, x10, prices my call. **2X Luck** becomes a game pass in the Shop, price my call.
- Auto roll is **free** (spins with gems until stop or out of gems). Ads and Fast Roll removed.
- Slots: keep the one free storage slot (no Robux slot).

## Cosmetics
- No more Robux cosmetic products. A **Cosmetic Shop** like reference 10: restocks every **30 minutes**; stock is **per server** (one buy takes one from everyone), commons have more stock, rarer items less; lobby holds up to 16 players. Paid in gems, prices my call.
- Each cosmetic gets a rarity by how cool it looks. Make more cosmetics if needed, and make them look better.
- An **Inventory** UI (reference 09 layout) to equip owned cosmetics, by category.

## HUD
- The lobby HUD is "extremely bad": redo it using past games' layouts and sizes (gem counter top middle with a green +, equal button columns, settings clear of Roblox's top bar, PLAY bottom middle). The run HUD may follow the same layout (my call, past games).

## Built so far (2026-11-09, lobby place, not published)
- **UI**: 4 new frames in the Figma draft (Lobby HUD, Classes, Inventory, Cosmetic Shop), sent for the owner's OK. Not built in Studio until approved.
- **Map layout**, built in Studio Edit; the old stations are saved in `ServerStorage.LobbyBackup_2026-11-09`:
  - North: Daily basket on a yellow glow (by the farmhouse), Free Gems gift on a white glow, Barn = Cosmetic Shop with a COSMETICS sign and a blue ring, Index stall on a blue ring (by the windmill).
  - West: Gem Perks and Classes stalls with white outline pads and soft smoke. The Classes stall holds the spin wheel and three class hats.
  - East: the 4 party pads in a row along the fence, as green squares; their signs read PLAY 0/4.
  - South: the 3 leaderboards (unchanged) and a smaller Badges board. VIP Corner stays in the open south-west corner.
  - Stalls reuse the old painted market stall model (no new uploads). The gift is built from plain parts.
  - One oak and two flower patches moved off the east side. The old mailbox, book stand, wheel stand and Gem Perks board were removed.
- **Code**: no floating labels in the lobby (LobbyServer); prompts sit on each station's Prompt point; new Gem Perks stall prompt (LobbyUI); the Classes wheel turns on its own axle and is found at spin time, because the lobby streams parts in (ClassesUI).
- **Tested in Play**: Gem Perks, Classes, Index and Daily prompts open their windows; the gift gives the Free Gems reward; the wheel turns in place during a spin; no lobby labels; pad signs show PLAY 0/4. Checked from 6 camera views: nothing clips.
- **Not tested**: a real phone, a party starting from the moved pads, the step-off spot on EXIT. The Barn has no prompt yet: it opens the Cosmetic Shop once that UI is approved and built.

## Round 2 (owner's notes on the first layout, 2026-11-09), built and tested in the lobby place
- **Wider lobby**: the north row (buildings, Daily, gift, Barn, Index) and the south row (boards, VIP Corner) moved 10 studs out each; fences and invisible walls moved with them. Party pads spread along the east fence.
- **Pads open things** when you step on them and close when you step off. No prompt pop-ups anywhere in the lobby. Pad zones are `PadZone` parts (tag `PadZone`, attribute `Opens`).
- **VIP Corner**: solid all round (taller invisible rail walls, so no jumping in); VIPs walk in through the front door; a gold pad at the door opens the Shop for everyone else.
- **Guide arrow** to the play pads only for a brand-new player (before their first run, `introStarted`).
- **HUD**: Gem Perks and Index buttons removed (stalls only); Shop moved left. Robux (stud) icons removed from my new screens; prices read "R$49".
- **Classes and Cosmetic Shop** open with a black swish into their own stage in the sky (`workspace.Showroom`): Classes shows your farmer on a podium in front of a barn; the shop shows the item turning over a market stall's counter. Back/Close swish back.
- **Classes**: tap a class to read it; SPIN 100 gems; Lucky Spins (x1/x5/x10 products) are used first, free, 5x luck; 2X Luck pass doubles Rare+ odds; AUTO is free and stops by itself on Epic or better; KEEP SAFE / USE IT for the safe slot.
- **Cosmetic Shop**: 32 items in 5 categories with rarities; 6 items every 30 minutes, same in all servers; stock per server (Common 8, Uncommon 5, Rare 3, Epic 2, Legendary 1); gems 50/100/200/400/800; bought items are worn at once. Shop's "More" tab now has the 2X Luck pass instead of the old cosmetic packs.
- **Inventory**: tabs Shears, Wool Pops, Trails, Hats, Tractor; tap an owned item to wear it.
- **Tested in Play**: everything above in the lobby, including a real buy (gems taken, stock down for the server, item owned and worn). In Game place: shared scripts updated, starts with no errors, looks load.
- **Not tested**: a real phone; real Robux purchases (Studio grants them); a bought look inside a run; two players buying the same item; the 30-minute restock happening live; the swish on a slow device.

## Dev products and passes after this
- Dev products: Coin Boost, Shear Boost, Lucky Spin x1, x5, x10. Game passes: the 6 listed on 2026-11-09 plus 2X Luck. The 5 cosmetic products are dropped.


## Class slots and spin show (owner, 2026-11-09)
- Slot 1 free; slot 2 needs the **Extra Class Slot** pass (R$99, my price). The server refuses slot 2 without it (tested: no gems spent, nothing changed).
- The old KEEP SAFE copied your class into the safe slot, so one class sat in both: removed. Each slot holds its own class; a spin changes only the slot in use and can never land on the class in your other slot (tested over 30 spins). USE switches slots. Old saves: a stored class moves into slot 2, a duplicate is cleared.
- Spin show: a card above the podium flicks through the classes in rarity colours while the farmer spins; it slows, lands with a flash, turning rays, a coloured light beam and sparkles on the podium (plus a camera shake for Epic and Legendary), then flies into its slot and the farmer puts the new hat on.
- Not tested: the Epic/Legendary shake on screen (rolls are random), real Robux for the pass, a phone.
- Shop's More tab now has the Extra Class Slot pass next to 2X Luck.
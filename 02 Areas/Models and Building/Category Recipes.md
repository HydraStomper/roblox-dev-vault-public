---
type: note
tags: [models, categories, recipes]
status: active
---

# Category Recipes

How to approach each kind of model beyond small props. These are guidelines built from the vault's measured styles and Roblox's official limits, not measurements of finished builds, unless stated. Apply the style first ([[Style Index]], and pick per [[Style Selection Round]]), then the category rules here. Props and food are covered by [[Smasher Build Recipes]] and [[Food and Prop References]].

Every category still follows [[Modeling Rules and Techniques]], [[Functional Model Rules]], [[Budgets and Scale]] and [[Texturing and Color Workflow]].

## Buildings and interiors
- **Shape:** build a **modular kit** (wall, corner, door, window, floor, roof pieces on one grid) and assemble it, instead of one big mesh. Keep each mesh under 20,000 triangles ([[Budgets and Scale]]).
- **Parts:** shell (floor, walls, roof), openings (door and window frames as separate parts), trim, then dressing (props).
- **Style notes:** the vault's tavern and kitchen styles are interior dioramas. Keep their palette logic (one strong accent plus neutrals) and rebuild props lighter than the packs ([[Low Poly Kitchen]], [[Low Poly Medieval Tavern]], [[Stylized Fantasy Tavern]]).
- **Functional:** floors and walls collide, decor does not; doors pivot at the hinge; leave enough room for the avatar to walk and jump; add simple invisible collision for complex shells.
- **Lighting:** place light fixtures as separate parts with their light objects, and check the interior at the game's lighting.
- **Facades (Make a Burger roadside buildings, 2026-10-26):** build each wall face from one helper that knows the face's side and size, then add windows, a door, awnings, a storey band, a roof cornice and downpipes on it. Watch the facade bugs in [[Model QA Checklist]]: scallop radius, pipes standing off the band, the handle off the glass, and flush band/roof contacts declared.
- **Buildings as the map's edge:** stand them along the edges, fronts facing in. Give each a simple invisible collider box for its body, and keep an invisible wall along the edge too ([[Level and Scene Assembly]]).

## Terrain and environment pieces
- **Shape:** large simple silhouettes first (hills, cliffs, islands, hex tiles), then a few readable details. Repeat a small set of pieces with rotation and scale.
- **Parts:** ground tiles, edges and corners that join without gaps, plus scatter pieces (rocks, tufts).
- **Budget:** pieces are repeated, so keep each low and share the same mesh. Use instance streaming for big maps.
- **Style notes:** [[Low Poly Hex Island]] shows grid-based tiles and shared palettes.
- **Functional:** walkable surfaces need collision that matches what the player sees; keep decorative scatter non-collidable.

## Vehicles
- **Shape:** one strong silhouette, simple body, chunky wheels. Show direction clearly (front vs back).
- **Parts:** body, wheels (separate, with their hub as the pivot), glass, lights, driver seat.
- **Functional:** body and seat are welded; wheels rotate through joints or constraints; collision uses a simple box or hull; center of mass low. Test with a driver.
- **Budget:** body 1,500 to 5,000 triangles, wheels reused (working target, not measured).

## Foliage and plants
- **Shape:** clustered blobs or cards for leaves, simple trunks. Avoid detail that disappears at distance.
- **Parts:** trunk and foliage as separate meshes if they need different colors or sway.
- **Budget:** many copies on screen, so keep every piece very low and reuse one mesh with varied scale and rotation.
- **Functional:** no collision on leaves, light collision on trunks, `CastShadow` off on small leaf parts.
- **Canopies and hedges as masses:** start from one rounded box (a superellipsoid), add a few lobes and low noise, then re-centre it, or it drifts off-centre from above ([[Model QA Checklist]]). In game, an invisible collider sits inside the trunk only.

## Characters and accessories
- **Rule:** Roblox has its own avatar and accessory specifications (rig, cages, triangle budgets, naming). They are **not yet in the vault**; read the official pages first ([[Style Reference Links]] has the Roblox links, add the avatar page when this category is needed).
- **Known limits from the general mesh spec:** 20,000 triangles per mesh, watertight, no zero-thickness meshes, max 4 bone influences per vertex, root joint at the origin.
- **Style:** keep the same proportions and shape language as the chosen style across all characters.

## Icons and UI art
- **Shape:** one clear subject, readable at small size, centered on a neutral background, consistent angle and light across the set.
- **Production:** render icons from the 3D models with a fixed camera and lighting setup (the glossy styles suit this). Export square images with a transparent background.
- **Functional:** keep the same size set for every icon (see [[02 Areas/UI/UI]] for the UI standards).

## Checklist for adding a new category
1. Write what the pieces are and how they connect.
2. Pick the style ([[Style Selection Round]]).
3. Set the budget ([[Budgets and Scale]]).
4. Build, run [[Model QA Checklist]], apply [[Functional Model Rules]].
5. Add what you learned to this note.

Related: [[Models and Building]], [[Level and Scene Assembly]]

---
type: note
tags: [models, roblox, functional, collision, interaction]
status: active
---

# Functional Model Rules

A model that looks right but does not work in a game is not finished. Apply these after the look is done ([[Asset Creation Workflow]]) and before export. Properties are Roblox Studio's.

## 1. Structure (every model)
- One `Model` per asset, one clearly named part per piece (`Disc`, `Handle`, `BunTop`). Scripts find parts by name, so keep names stable and free of set prefixes.
- Set the pivot: `PrimaryPart` or the model pivot at the logical origin (base center for props, hinge for doors, grip for tools).
- The mesh origin is the Blender origin ([[Blender to Roblox Export]]). Put the Blender origin where the pivot should be before exporting.
- Parts that belong to one object are anchored together or welded together. Never leave a loose part.
- Data goes in **Attributes** (price, rarity, display name). Behavior is attached by **CollectionService tags**. Do not put a script inside every copy of a model.
- Store an `AssembledPosition` attribute on each part when the model is shown exploded, so it can be put back.

## 2. Property defaults by model type
| Type | Anchored | CanCollide | CanTouch | CanQuery | CollisionFidelity | Notes |
|---|---|---|---|---|---|---|
| Static decor (props, scenery) | yes | only if the player should bump it | no | no | Box (small), Hull (convex) | `CastShadow` off on tiny parts |
| Walkable or solid structure (floors, walls) | yes | yes | no | yes | Default or Box | use simple invisible collision parts for complex meshes |
| Interactable prop | yes | as needed | no | **yes** on the interact part | Box | add the interaction point (section 3) |
| Pickup or loot | no while carried is script-controlled | no | yes if touch pickup | yes | Box | keep the hitbox bigger than the visuals |
| Tool | no (in hand) | no on the Handle | no | no | Box | see section 4 |
| Moving part (door, lid, lever) | anchored and tweened, or unanchored with a joint | yes | no | no | Hull | pivot at the hinge |
| Effects or markers | yes | no | no | no | Box | `Transparency` 1, not partial |

`CollisionFidelity`: **Box** is the cheapest bounding box, **Hull** a convex hull, **Default** supports concavity, **PreciseConvexDecomposition** is the most accurate and the most expensive (use rarely). Prefer the cheapest that feels right.

## 3. Interaction points
- Put a `ProximityPrompt` or `ClickDetector` on a dedicated small part (or an Attachment) at the spot players should use, not on the whole mesh.
- Make the hit area slightly larger than the visible part; mobile players tap imprecisely.
- Text for the prompt (action, object name) comes from attributes, so one script handles every copy.
- Add a highlight on hover or focus so the target is obvious.
- Server checks distance and ownership again. The client only shows the prompt.

## 4. Tools (hand-held models)
- Structure: `Tool` > `Handle` (the visible part, named exactly `Handle`) plus extra parts welded to it.
- The Handle's mesh origin should sit at the point the hand grips. Adjust `Tool.GripPos`, `GripForward`, `GripRight`, `GripUp` until it sits right in the hand, then record the values on the model.
- Keep the tool small enough that it does not fill the screen in first person.
- All parts except the Handle: `CanCollide` off, `Massless` on, welded with `WeldConstraint`.
- Check equip, swing, unequip and drop.
- `Tool.Grip` is the inverse of the hand-to-handle offset. For a model built point up, a positive X angle tips it forward (Shear the Sheep, 2026-11-05: 62 degrees for shears, 70 for clippers).
- Worn items (`Accessory`): only the Handle stays on. Extra parts fall away, welded or not, so the mesh must be the Handle. Put the attachment (`BodyBackAttachment`, `HatAttachment`, `BodyFrontAttachment`) on it at the point that meets the body.
- Set `Attachment.WorldPosition` only after parenting the attachment.

## 5. Joints and moving parts
- Rigid assemblies: `WeldConstraint` between parts.
- Animated joints (characters, levers with animation): `Motor6D` with the pivot at the joint.
- Simple opening/closing: keep parts anchored and move them with `TweenService` on `CFrame` or `PivotTo`.
- Set the pivot (`PivotOffset`) at the hinge before animating.

## 6. Reuse
- Many copies of one model should share the same `MeshId` so memory is shared ([[Budgets and Scale]]).
- Turn finished models into packages when they appear in several places, to avoid duplicate assets with different IDs.

## 7. Test before calling it done
1. Insert two copies, move them, check they behave the same.
2. Walk into it: collision feels right, no snagging on tiny parts.
3. Use it: prompt appears at the right spot, the action works, a second player cannot misuse it.
4. Equip (tools) and drop or carry (pickups).
5. Check it from the lowest camera angle and from a phone view.

Related: [[Models and Building]], [[Modeling Rules and Techniques]], [[Model QA Checklist]], [[Scripting]]

## Walk-in buildings
Learned on the Shear the Sheep Barn, 2026-11-06.
- A model looks down its pivot, and imported models have a turned pivot. Set the door by the pivot's look direction: yaw 0 looks at -Z, 180 at +Z, 90 at -X, -90 at +X. Do not assume the model's own axes.
- Give walls and roof `PreciseConvexDecomposition` with `MeshPart:ApplyMesh`, and let the mesh collide. Roblox's camera only stops at solid, visible parts, so invisible collider walls let it slide outside and lose the player.
- `ApplyMesh` clears `TextureID`. Save it first and put it back.
- ShadowMap leaves rooms dark. Two weak shadowless PointLights are enough: Brightness 0.7, Range 30. Brightness 2 washes everything out.
- Sink a plinth into the ground so the floor sits just above the highest ground under it, then add an invisible ramp if the ground falls away at the door.
- When clearing nature for a building, test each part's box, not its centre: a tree's crown reaches far past its trunk. Skip wide flat pieces like a stream mesh, or it goes too.
- A ProximityPrompt only shows while its point is on screen. Keep prompts low, not on a label high above the object. Use line of sight for items on walls, or they can be used from outside.
Part of [[Models and Building]]. See [[Blender to Roblox Export]].

## A second building from an approved one
Learned on the Shear the Sheep Gear Shed, 2026-11-06.
- A new building of the same family can reuse an approved building's meshes instead of a new model round: clone the parts, change the sign, and `Model:ScaleTo` it when the contents need room (the Gear Shed is the Barn at 1.35 so a lift and two full-size tractors fit its 26-stud door).
- Measure before placing contents: cast rays down for the floor height and sideways for the door's width. The Barn's floor sits 4.6 above its pivot; its door spans x -13 to 13.
- A building that moves (one shed that follows the newest field) keeps one spot per place as attributes on itself (`At1`..`At8`). Pick spots in the same layout everywhere (Barn, Press, Shed in a row) and look at each on screen: painted roads, rivers and tree crowns are invisible to overlap checks.
- Anything that stores a world direction (a camera's "front" for a buy view) must be turned again whenever the building turns.
- To show a lift standing in a shop, shorten its post: move the deck and rail down to the foot, not the pivot, or `PivotTo` undoes it.

## Vehicles
Learned on the Shear the Sheep tractor, 2026-11-06.
- Measure where the wheel bottoms are against the model's pivot (FarmTractor: 1.845 below). An invisible body box whose bottom sits above that sinks the wheels into the ground.
- Ride on round invisible feet (balls, friction 0) under each wheel with the body box raised about 1.2 above them: balls slide over seams and bumps where a box catches.
- Lean the body with the ground: sample the ground under the front, back and both sides, build the up direction from them, and ease it so bumps do not shake the camera.
- A load shown in a trailer (the wool heap) must be welded to the trailer with its own turn, sized to the bed's inside (measure it), and grow upward from the floor, not from its middle.

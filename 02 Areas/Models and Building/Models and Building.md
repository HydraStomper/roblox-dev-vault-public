---
type: area
tags: [area, models]
status: draft
---

# Models and Building

## Standards
- **Style choice belongs to the owner.** When making a game, every model is laid out in all the vault styles and the owner picks one per model ([[Style Selection Round]]).
- **Meshes over unions** for final assets. Unions are fine for prototyping but heavy and unreliable.
- **Set a pivot** on every model (`PrimaryPart` or model pivot) so placement and rotation work properly.
- **Name everything** clearly (`Door_Left`, not `Part`). Group into folders/models by function.
- **Anchor** static parts. Only unanchor what must simulate.
- **Collision.** Turn off `CanCollide`, `CanTouch` and `CanQuery` on decorative parts. Use simple `CollisionFidelity` (Box/Hull) for complex meshes.
- **Triangle and part budget.** Keep detail where players look. Use fewer parts and merge when possible. Test on a low-end mobile device.
- **Reuse.** Build once, clone many. Use MeshParts sharing the same MeshId so memory is shared.
- **StreamingEnabled** for large worlds. Put critical things in models with `ModelStreamingMode = Persistent`.
- **Scale consistency.** Pick a unit (1 stud ~ 0.28 m), stick to it, and use a reference character.
- **Tags and attributes.** Use `CollectionService` tags and Attributes to attach behavior, not scripts inside every model.
- **Materials and textures.** Prefer `MaterialVariant`/SurfaceAppearance, limit unique textures, keep sizes reasonable.

## Notes in this area
**Skill**
- `stylized-low-poly` (in `.claude/skills/`): builds models and maps in Blender in the [[Stylized Low Poly]] style, with QA, baking and export. It has tested builders for 20 fantasy models and two maps

**Rules and process (general)**
- [[Modeling Rules and Techniques]]: style rules, shape techniques, part and contact rules, gloss, budgets
- [[Asset Creation Workflow]]: the order of work
- [[Model QA Checklist]]: checks to repeat until the model is correct
- [[Blender to Roblox Export]]: getting a model into Studio
- [[Blender Builder Library]]: tested builder, QA and export code
- [[Functional Model Rules]]: structure, collision, interaction points, tools, joints
- [[Budgets and Scale]]: official limits, measured sizes, working targets, scale
- [[Texturing and Color Workflow]]: color methods, UVs, baking, Studio color
- [[Hand-Painted Toy Look]]: baked hand-painted textures on Kenney's palette and chunky shapes, wool and tuft recipes (Shear the Sheep)
- [[Category Recipes]]: buildings, terrain, vehicles, foliage, characters, icons
- [[Studio-Native Building]]: building from Parts without Blender
- [[Level and Scene Assembly]]: placing models into levels and showcases
- [[Pack Analysis Checklist]]: what to measure and write for a new asset pack
- [[Style Selection Round]]: lay out every model in all styles, owner picks
- [[Style Reference Links]]: more references per style
- [[Reference Models from the Toolbox]]: study similar free models safely to see how detail is built (owner's tip)
- [[Modeling Pipeline]]
- [[Level Building Checklist]]

**Examples (specific models, not rules)**
- [[Model Examples]]

Back to [[00 Home]]

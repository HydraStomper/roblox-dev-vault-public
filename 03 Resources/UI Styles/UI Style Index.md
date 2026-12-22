---
type: moc
tags: [ui, style, index]
---

# UI Style Index

Reference UI styles, one note each, so the AI can read a style by name and recreate it exactly on every new screen ([[UI Creation Workflow]]).

## How it works
- The owner provides a reference design style in Figma.
- The AI decodes it and writes a note from the template (`05 Templates/UI Style`): preview screenshots, the Figma link, and the decoded tokens (colors, fonts, corner radius, strokes, gradients, shadows, spacing, button states, icon set), plus how each component looks.
- New screens are built from that note and the Figma file, never from memory.

## Styles
This is a general library of reference styles, not tied to one game. For each new game the owner states which style to use (or sends new references or a Figma frame) with more details.

| Style | Source | Notes |
|---|---|---|
| [[Chunky Gradient Simulator UI]] | 12 owner screenshots (kit sheet plus screens) | Thick outlines, gradients, one accent color per screen, dark slate panels. Draft, exact tokens come from Figma |
| [[Dark Glass UI]] | 1 owner screenshot | Minimal dark translucent panel, crimson action bar. Draft, only one component set |
| [[Grey Bar Stud Button UI]] | Owner's Figma reference frame | Grey title bar, see-through dark window, gradient stud buttons, square corners. Exact tokens. Used by [[Shear the Sheep]] and [[Fire Game]] |

## Prompt line for a new game
> Use UI style: **<name>** from the vault. Same fonts, colors, strokes, corner radius, spacing and button states on every screen.

Reference images live in `06 Attachments/ui-references/`. Animation defaults: [[UI Animation Standards]].

Related: [[02 Areas/UI/UI]], [[UI Style Guide]], [[Style Index]] (the model styles)

Back to [[00 Home]]

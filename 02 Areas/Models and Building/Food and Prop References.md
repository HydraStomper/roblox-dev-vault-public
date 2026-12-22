---
type: note
tags: [models, references, food, props]
status: active
---

# Food and Prop References

Images the owner supplied. Use them for **shape and style**, not color. Built results are listed under each.

## Glossy burger (style reference)
![[glossy-soft-3d-reference.png]]
- Puffy toy-like forms, thick tomato discs, ruffled lettuce, cheese draped like clay, chunky seeds.
- Built: [[Glossy Soft 3D]], `glossy-soft-burger.png`.

## Raw meatballs
![[ref-raw-meatballs.png]]
- Short rounded pucks with flat tops and bottoms, rough grainy surface with pale fat flecks. Not smooth spheres.
- Owner notes: simple low-poly look, little glow. Raw meat was for a different use than the burger.
- Built: ![[glossy-soft-meatball.png]] (1,280 tris, matte deep red, small irregular pale flecks).
- Also: tomato slices must look like slices (skin ring, wall, 6 chambers, seeds, core), not circles. ![[glossy-soft-tomato-slice.png]]

## McDonald's-style hamburger
![[ref-mcdonalds-hamburger.png]]
- Smooth domed golden bun, thin dark patty with a rough rim, ketchup and mustard as flowing sauce blobs and ribbons, one pickle slice, small chopped onion bits, flat bottom bun.
- Owner notes: meat must feel like real meat in the style, sauces must look like sauce.
- Built: ![[glossy-soft-hamburger.png]]. Parts are separate in Studio (bottom bun, onions, patty, sauces, pickle, top bun) with `AssembledPosition` attributes.

## Burger smasher
![[ref-burger-smasher.png]]
- Flat steel disc, two tapered plates, one handle across the top.
- Built in all nine styles: [[Smasher Build Recipes]].

## Known problem example
![[issue-overlap-example.png]]
- Glossy smasher that was too glossy and had overlapping parts. Fixes: reduced gloss, notched plates, centered handle. See [[Model QA Checklist]].

Related: [[Asset Creation Workflow]], [[Style Index]]

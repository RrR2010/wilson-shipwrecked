---
name: model-hard-surface
description: Use when modelling rigid, man-made or faceted objects (containers, tools, carved or cut stone).
---

# Model hard surface

Read `docs/art/MODELING_CONVENTIONS.md` first; it wins over this file.

## Steps

1. Write what Wilson does with the object (hold, open, fill, break) before any geometry.
2. Block out at real size in meters and check the dimensions against the brief.
3. Primary shapes, then secondary, then small details.
4. Apply scale before any bevel or boolean.
5. Add anchors and sockets, then run the `review-asset` skill.

## Rules

- Bevel width 0.5-2% of the part size, consistent across the asset, only on edges sharper than about 30 degrees.
- Flat faces stay visually flat under smooth shading (use weighted normals when shading smooth).
- Cylinder sides: 6-8 small, 12-16 medium, 24-32 large.
- Vertices with 5 or more edges only on flat areas.
- No plain box or cylinder: vary plank width, lean, chips and ties so it looks handmade.
- Faces meant to fit (lid and body, two halves) stay identical; irregularity never changes them, dimensions, anchors or sockets.

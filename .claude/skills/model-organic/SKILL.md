---
name: model-organic
description: Use when modelling plants, natural stones or unrigged creatures.
---

# Model organic

Read `docs/art/MODELING_CONVENTIONS.md` first; it wins over this file.

## Steps

1. Collect the reference and describe the silhouette in one sentence.
2. Block out the big masses only, render the silhouette and compare it with the reference.
3. Add medium forms, then only the small ones visible from the game camera.
4. Weld vertices and list the parts that are real open sheets (leaves); pass them to `check_mesh.py --sheet`.
5. Run the `review-asset` skill.

## Rules

- Uneven facet sizes, thickness and angles; no perfect sphere or tube.
- Variants change shape, not only scale or colour.
- Deterministic seed: the same script gives the same file.
- Rounded style only when the brief asks for it: subdivide once, crease the sharp edges, recheck triangles.

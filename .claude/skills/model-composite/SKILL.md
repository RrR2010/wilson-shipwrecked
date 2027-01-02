---
name: model-composite
description: Use when an object has removable or moving parts, or is assembled piece by piece (containers with lids, constructions, kits).
---

# Model composite

Read `docs/art/MODELING_CONVENTIONS.md` first; it wins over this file.

## Steps

1. List the parts, what moves, and the build order.
2. Fix the grid and the pivot convention for the whole kit before the first part.
3. Model each part as its own node with the pivot on the hinge or contact point.
4. Assemble from the parts only, never from a merged copy.
5. Test every state (open, closed, removed, each build step), then run the `review-asset` skill.

## Rules

- Removing a part leaves no hole.
- Mating faces are identical: compare numbers between the two parts, never a part with itself.
- Moving parts sweep their full range without crossing anything. Give each hinge its extras (`motion`, `axis`, `min_deg`, `max_deg`, on the `SOCKET_*` node) so `check_mesh.py` can sweep it; without them nothing is checked.
- Give a swinging part clearance over the whole arc, not only at rest and at the two ends: put the hinge above the rim or widen the arc.
- Nothing floats: every part touches what holds it.

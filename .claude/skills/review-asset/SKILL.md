---
name: review-asset
description: Quality gate for 3D assets. Use before delivering, committing or reporting any new or changed model (.blend or .glb).
---

# Review asset

No asset is delivered without passing this gate. It does not replace `docs/art/AGENT_ART_PRODUCTION.md`; when they differ, the project contracts in `docs/art/` win.

## Steps

1. Export the GLB and check the exported file, not only the `.blend`. Batch drafts are exported by their generator into `assets/_inbox/<batch>/glb/` (ignored by Godot). `tools/blender/export_asset.py` writes into `assets/models/`, so use it only for assets being promoted to the game.
2. Measure it:
   ```text
   blender --background --python tools/blender/check_mesh.py -- <file.glb> --class <small|common|vegetation|character>
   ```
   Add `--require ANCHOR_GRIP,SOCKET_CONTENT,...` with every anchor the brief demands, `--sheet "<object>"` for real open sheets (leaves, cloth, paper), `--no-ground` for things that do not rest on the floor.
3. Render the canonical views of the source: `tools/blender/review_asset.py` (see `tools/blender/README.md`).
4. Open the images and answer in writing:
   - What is it when shown 150 px tall?
   - Is the whole asset inside every view? A cropped view does not count as looked at.
   - Does the silhouette match the reference?
   - Any hole, dark patch, floating or crossing part?
   - What is the single worst problem?
5. Fix the worst problem and repeat from step 1. At most 4 visual rounds.

## Must pass

- `check_mesh.py` exits 0: no zero-area faces, loose geometry, inside-out shells or undeclared open edges; one root with identity transform; hinged `SOCKET_*` parts cross nothing new over their whole range; resting on z = 0; no Godot import suffix or `.001` name; at most 4 materials (9 for characters, or what the brief says via `--max-materials`); 1-4 normalized weights per skinned vertex.
- Every warning is read and either fixed or explained. Triangle ranges are guardrails, not targets or ceilings.

## Report

For each check: the number and how it was verified. Anything not verified is written as not verified. Never mark a Godot import as passed without running it.

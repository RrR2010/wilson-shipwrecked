# Thought preview

Draws thought records as balloons, to be looked at. Nothing in the game uses it.

```text
<godot> --path . --script tools/thought_preview/thought_preview.gd
<godot> --headless --path . --script tools/thought_preview/thought_preview.gd -- --missing=res://<pack.json>
```

The first writes one PNG per story to `docs/design-reviews/thought-preview/` (`-- --out=<folder>` for another place) and needs a renderer. The second lists the ids of a pack that have no drawing.

`stories.json` holds the things and thoughts of the stories. `look_alike_memory_test` and `thought_test` check that the simulation really comes to those thoughts.

Drawings and the map from domain ids to them are in `assets/icons/thought/`. A thing is shown by its model when `object_models` names one, and otherwise by a plain shape worked out from its parts.

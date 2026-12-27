# Content pack: icons

Status: OPEN. Art only: nothing in `src/` or `content/` reads these yet.

| Sheet | What it shows |
|---|---|
| [objetos.png](objetos.png) | the 99 new objects, at 96 px and at 32 px |
| [tracos.png](tracos.png) | the *similar* sign and the trait signs |
| [obras.png](obras.png) | the 30 works, the goal's picture of the `dream` balloon |
| [balao.png](balao.png) | a mock-up of thoughts of the contemplation design (not the game renderer) |
| [atos.png](atos.png) | the act icons `kick`, `balance`, `spread` and `drape`, next to what those acts showed before; wired in `icon_map.json` |

## Where the files are

| Files | Folder | How code finds them |
|---|---|---|
| objects | `assets/icons/objects/<object id>.svg` | by id, no map |
| works | `assets/icons/works/<work id>.svg` | by id, no map |
| signs | `assets/icons/thought/` | new sections of `icon_map.json`, keyed as `ThingLikeness.signature` |
| acts | `assets/icons/thought/` (drawn in `tools/icon_forge/acts.py`) | `intent` section of `icon_map.json`, by act id |

New sections of the map: `sign`, `trait`, `look`, `band` (`axis:band`), `form`, `material`,
`size`, `form_family`, `material_family`. Existing keys are unchanged; `colours` gained the
colour names the catalogue uses.

## Visual grammar

So that a trait is never read as a thing: a **material** is a round swatch with its texture,
a **form** is a bare silhouette in one clay tone, a **state** is the change itself (drops,
spots, the coconut for ripeness), a **work** always stands on the same patch of sand.

## Wiring still to do (for whoever owns `src/`)

- `ThoughtRow` draws a trait as a colour spot or a plain ring: look up `map[family][value]` first.
- Things are pictured by their model or a plain shape; to use the drawn icon instead, load it by id.
- The `similar` sign needs a row entry for the `connect` thought, which does not exist yet.
- Godot writes the `.svg.import` files on the first import; they are not committed here.

## Rebuild

```text
python3 tools/icon_forge/build.py                                    # SVGs and map
python3 tools/icon_forge/build.py --sheets docs/design-reviews/content-pack/icons
```
The sheets need `cairosvg` and `pillow`.

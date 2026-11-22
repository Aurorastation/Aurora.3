# Lighting producers and Plane Cube

The canonical TGMC producer systems feed the existing Plane Cube compositor:

| System | Producer | Visual destination |
| --- | --- | --- |
| `STATIC_LIGHT` (default) | `datum/static_light_source`, corners, `datum/static_lighting_object` underlay | Affected turf's offset `LIGHTING_PLANE` |
| `HYBRID_LIGHT` | `datum/dynamic_light_source`, holder, mask and shadows | Source turf's offset `LIGHTING_PLANE` |
| `MOVABLE_LIGHT` | Plane Cube-aware `overlay_lighting` component | Holder's offset `O_LIGHTING_VISUAL_PLANE` |
| `DIRECTIONAL_LIGHT` | Same component, with a directional cone | Holder's offset `O_LIGHTING_VISUAL_PLANE` |

Use `set_light(range, power, color, mask_type)` to update a producer. Null range or
power preserves its value; omitted color preserves its value. A zero range or
power deletes static/hybrid sources and hides overlay lights. Static and hybrid
emission is controlled by range/power, as in TGMC. `light_on` defaults to false
and controls movable/directional lights; use `set_light_on()` to toggle those.
Individual range, power and color setters refresh all producer systems.

`HYBRID_LIGHT` is opt-in, never inferred from mobility. `light_mask_type` (or
`mask_type` in `set_light`) selects normal, flicker, conical, rotating or rotating
conical masks. Current gameplay classifications remain static, movable or
directional; industrial floodlights and vehicles are directional, radial
floodlights are movable. There is no beam enum or TG source-sheet angle API.

Each setter sends a blockable `COMSIG_ATOM_SET_LIGHT_*` before mutation and a
`COMSIG_ATOM_UPDATE_LIGHT_*` after mutation. Components consume only the post
phase. The light-eaten element blocks the pre phase and zeroes range/power,
preventing every producer type from relighting. `COMSIG_ATOM_SET_LIGHT` is the
blockable pre phase for the aggregate setter.

Static underlays rebind to their affected turf on turf replacement and refresh.
Hybrid holders and masks replane on movement; shadow targets are unique per mask
so separate lights never share a shadow filter input, including across offsets.
Direction callbacks belong to the actual containing atom and rebind when that
container changes. Every enclosing movable tracks contained sources, and their
movement refresh occurs before spatial-grid checks. Nullspace and destruction
remove mask/turf reverse links and queued work.

`SSlighting` drains static source, corner, object and hybrid mask queues in that
order. Template setup uses the same static-area policy as world setup. Area base
lighting, starlight appearances, emissive masks and render plates retain their
Plane Cube offsets. Use the Plane Atom/Turf Probe to inspect canonical sources,
underlays, hybrid masks, shadow targets and queue state.

Implementation authority: Aurora master `5890ab0cc1` (TGMC-derived producer core),
adapted at the lifecycle and Plane Cube boundaries. Visual client verification
must cover shadows from two masks on one offset and two simultaneously visible
offsets; server-side lumcounts alone cannot validate GPU filter composition.

`python tools/lighting/run_smoke.py` prepares an isolated smoke-test project and
does not launch BYOND. In an environment with BYOND's data directory already
configured, `--execute` compiles and runs its lifecycle, containment, direction,
offset, queue, turf replacement, light-eater and debugger checks without starting
the game services. It removes generated test files afterward. This suite does
not measure client GPU performance or replace the two-offset visual checks.

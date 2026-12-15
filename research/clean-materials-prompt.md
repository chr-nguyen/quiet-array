# Clean, well-used station surfaces

Built-in imagegen edit, 2026-10-15. Input: `assets/source/station-atlas.png`. Active output: `assets/source/station-atlas-clean.png`. The original source remains available. Both use the same runtime 128×128 surface slicing.

The user requested a worn but clean station. Heavy staining, black damp bands, grime, and broad rust patches were removed while preserving the layout and design of the surfaces. The forecourt's loose litter was also removed in scene code. Lighting and low-resolution rendering remain in place.

## Exact edit prompt

Use case: precise-object-edit.
Edit target: the attached 4x4 game texture atlas.
Primary request: This small gas station is worn but CLEAN, well maintained, still in daily use. Revise this material atlas accordingly while preserving its retro late-1990s 3D-game diffuse texture feel, muted cream/oxblood/olive palette, exact 4-column / 4-row tile boundaries, tile positions, material identities, and the same graphic designs and words on the bottom row. Keep the source composition and cell boundaries precisely aligned so it can replace the existing atlas without changing UVs.
Remove ALL heavy grime, black mold, accumulated dirt, greasy stains, dark damp bands, widespread rust, and distressed paper damage. Reduce the overwhelming grunge by at least 95 percent. The building, counter, ceiling and floor should look cleaned every day. Clean grout, solid paint coverage, wipe-clean counters and regular maintained metal. Convey age through subtle sun fading, faint fine scratches, slight edge rubbing and isolated tiny paint nicks only. Broad calm material color with purposeful low-resolution detail, not noisy grain or flat vector art.
Cell specifics:
Row1 asphalt: swept aged asphalt with fine aggregate and only occasional hairline cracks; cinderblock: clean warm beige painted masonry and neatly defined mortar, NO dark stains; checkerboard: clean slightly dulled ivory/olive ceramic tiles with clean grout and a few tiny edge chips, NO dirt; red painted metal: almost entirely intact faded oxblood paint with only very fine scratches and a few small edge nicks, NO rust patches.
Row2 ivory enamel: clean cream paint, very faint wear, NO brown or black patches; steel: maintained grey metal with rivets, faint scratches, NO rust; timber: clean weathered brown wood, no grime; forest ground: natural dry pine needles and soil, retain outdoors character.
Row3 roof: maintained dull green corrugated roofing with gentle age fading, NO rust; concrete: clean swept paving slabs, NO black smears or debris; vent: clean gray metal grille with black slots; doormat: brushed clean black rubber ribbing.
Row4: clean intact paper posters and crisp clean product labels with the exact original designs and wording 'HOT COFFEE', '25c', 'KEEP TO THE ROAD', 'CRISPS', 'TOMATO'. Slight sun fading is enough, NO fake dirt or peeling print.
Keep flat, straight-on material textures, no 3D scene, no new elements, no external labels or gutters, no changed text, no lighting baked as large dark blotches.

# Moodboard art pass — 2026-10-18

The supplied moodboard contains five single-frame JPEGs. The primary visual cues are a violet dusk horizon, dark woodland silhouettes, small warm lights, textured utilitarian buildings, and detailed, quiet interiors. This pass implements that direction in the playable world.

## Reference interpretation

- **Silent Hill (PS1):** restrained texture resolution, atmosphere, and light/shadow contrast. The [earlier research](1990s-art-direction.md) records historical sources. This is an aesthetic interpretation, not an exact PS1 renderer.
- **Parasite Eve:** use the user's reference as a direction for grounded, furnished spaces with deliberate lighting. The game keeps its first-person camera and fully navigable 3D rooms.
- **Mizzurna Falls:** use the user's reference as a direction for a subdued rural setting, everyday buildings, and sparse roads.
- **Easy Delivery Co.:** the [official Steam screenshots](https://store.steampowered.com/app/3293010/Easy_Delivery_Co/) informed the compact ivory cab-over silhouette, black trim, rectangular front lamps, small wheels, and ribbed open bed. Original geometry and fictional “LAST LIGHT / SERVICE 09” markings preserve this project's identity. The [developer interview](https://www.gamedevjourney.co.uk/home/developer-diaries/unity-diaries/easy-delivery-co) describes its initial kei-truck model and box-physics experiments; our vehicle and physics implementation remain independent.

Reference images were viewed for composition and shape only. No reference-game textures, meshes, audio, or screenshots are shipped as game content.

## Implemented choices

A procedural dusk sky, violet distance fog, cool ambient fill, warm local lamps, and muted fluorescents replace the uniformly dark background. Godot's regular depth/height fog works with the project's Compatibility renderer; this pass does not rely on volumetric fog. See [Godot renderer support](https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html).

Sixteen original diffuse surfaces cover asphalt, plaster, tile, enamel, steel, bark, earth, roof panels, concrete, siding, wood, foliage, cloth, vehicle paint, and rubber. Tiles are reduced to 128×128 with mipmaps and nearest sampling. Moving objects retain local texture coordinates. Existing printed packaging, curved labels, signs, and posters remain in use.

Four foliage variants replace the conical forest canopy with irregular crossed cards, batched into four MultiMeshes. Roads, the station, the house approach, and the river retain clearances. The foliage is scenery, without individual tree collision or wind animation.

The truck retains its driving dimensions, door hinges, steering linkage, headlights, shoulder look, and live rear-view mirror. Its new body has chamfered cab corners, inset grille, black bumper, cream paint, pressed door and bed details, amber indicators, red brake/tail lenses, reversing lenses, yellow registration plates, and a dashboard dial. Brake and reverse lenses respond to driving; they are emissive surfaces rather than additional world lights. The indicators are decorative. The passenger seat and cargo bed retain their previous scenery-only status.

The 640×360 viewport retains RGB555-style ordered dithering, with muted color, restrained highlight spill, and a lighter vignette. The effect is a stylistic postprocess, not hardware emulation. A movable, switchable desk lamp adds localized warm light in the backroom and uses the existing investigation-light rules.

## Original bitmap assets and provenance

Generated with the **built-in imagegen tool**; no API/CLI fallback. Both outputs were copied unchanged into the project. Cropping, texture downsampling, and mipmaps happen in Godot at runtime.

- [Material atlas](../assets/source/moodboard-materials-v1.png): 1254×1254 RGB source, 4×4 tile layout.
- [Foliage atlas](../assets/source/woodland-foliage-v1.png): 1774×887 RGBA source, transparent cutouts. Crop boundaries follow the generated tree silhouettes rather than assuming exact equal columns.

### Material atlas prompt

```text
Use case: stylized-concept. Asset type: production game diffuse texture atlas, flat orthographic surface scans, original artwork for a late-1990s PlayStation rural roadside horror game. Create a square image subdivided EXACTLY into a 4 by 4 grid of SIXTEEN equal square texture tiles, edge-to-edge with NO gutters, NO borders, NO labels, NO perspective, NO objects. Muted natural earthy colors, handmade photographic PS1 texture aesthetic, broad material variation, restrained wear, clear readable low-frequency detail, no glittery high-frequency noise. Each square is a seamless repeating surface. Row 1 left to right: 1 dark slate asphalt with very fine sparse aggregate and faint repaired hairline cracks (not pebbles), 2 aged warm beige painted plaster with subtle mottling (no bricks), 3 old cream and muted charcoal checkerboard shop linoleum with 4 by 4 checks, 4 faded oxblood red painted enamel with subtle scratches. Row 2: 5 bone-cream painted enamel, 6 dull graphite gray galvanized steel, 7 desaturated brown rough tree bark, 8 olive brown woodland soil with sparse leaf litter. Row 3: 9 weathered gray corrugated roofing with subtle brown oxidation, 10 warm gray worn concrete, 11 pale ivory horizontal narrow timber siding, 12 warm worn honey-brown wood grain with fine longitudinal grain. Row 4: 13 dense dark olive conifer needles and twigs repeating foliage texture, 14 faded desaturated petrol-blue woven seat upholstery, 15 aged chalky ivory vehicle paint with small soft gray scuffs and a few tiny rust specks (predominantly ivory), 16 charcoal black rubber with subtle worn grain. Neutral diffuse lighting, no baked directional shadows or specular highlights, no lettering or logos. Intended to be downsampled to 128x128 per tile and lit dynamically in a game. The grid must be perfectly regular.
```

### Foliage atlas prompt

```text
Use case: stylized-concept. Asset type: transparent game foliage sprite atlas for an original PS1 survival-horror roadside woodland. Exactly FOUR full-height isolated trees in FOUR equal-width vertical columns, all same baseline and all completely inside their own column with transparent space around edges. Left to right: a tall narrow irregular spruce; a broader mature eastern hemlock; a sparse ragged pine with visible trunk; a low dense woodland shrub. View straight-on from level with trunk, complete from roots to treetop. Detailed photographic cutout textures simplified for 1998 game graphics, naturally broken branch silhouettes, muted olive green needles, dark brown gray trunks. Dark foliage but with enough tonal detail to read in dusk lighting. No snow, no ground, no sky, no cast shadow, no white halo, no black rectangle, no text, no frames, no scenery. Genuine transparent alpha background between all branches. Wide landscape image, each tree tall compared to its width. Neutral diffuse lighting so assets can be dynamically lit in the engine.
```

## Reviewing the result

Run `./run.sh -- --fresh-world` for the default arrangement without modifying the player's saved world. Check the forecourt, shop, backroom, hillside, and driver's seat. Toggle the flashlight and headlights to see material and shadow response; move the desk lamp and switch it with L.

The screenshot commands in the main README generate local previews. Run graphics captures sequentially so simultaneous Godot processes do not contend over the shader cache. The full gameplay regression suite is `./tools/check.sh`; the mirror's image orientation and live-update checks additionally require running `tests/driving_view.gd` with a graphical renderer.

Validation on 2026-10-18: all nine suites in `./tools/check.sh` passed with zero failures (smoke, object interaction, physical world/persistence, hills, truck, landmarks, roadside, world fixes, and driving view). The truck suite also checks the analog needle and reverse/brake lens state during actual driving. The additional OpenGL driving-view run passed reflected left/right orientation, live moving-object updates, full rearward head look, and safe exit. Full-world and truck preview captures were rendered and visually inspected on Intel UHD 620 using Compatibility rendering. These captures are visual checks, not a frame-time benchmark.

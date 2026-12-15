# Last Light / Quiet Array

A playable PSX-style Godot prototype: a rural gas station at violet dusk, inspired by the low-poly atmosphere of Voices of the Void and PS1-era games. Explore the forecourt and hillside home, rearrange furniture and shelf stock, and investigate with a flashlight or portable work light. Warm interiors, textured surfaces, layered fog, and irregular woodland silhouettes follow the supplied moodboard.

Original geometry, signs, synthesized audio, and generated material and foliage atlases. No extracted reference-game assets are required. The [moodboard art pass](research/moodboard-art-pass.md) documents the current look, truck rebuild, references, asset provenance, and generation prompts; the [1990s art-direction research](research/1990s-art-direction.md) records the earlier foundation.

The selected design direction is **dynamic light for investigation and realistic object handling for persistent customization**, including movable beds, chairs, sofas, boxes, and shelf contents. The [lighting and physical-world research](research/light-and-physical-world.md) compares reference games, reviews the current implementation, and proposes the next milestones. This is the development direction; the playable features and current limitations are documented below.

## Run on Ubuntu

From this folder:

```bash
./run.sh
```

The official Godot **4.7.2 stable Linux x86_64** binary is already installed locally in `.tools/` on this machine. No system-wide engine installation is needed. The game uses OpenGL Compatibility rendering and was rendered on this Ubuntu machine's Intel UHD Graphics 620.

On a fresh checkout, install the project-local engine once (requires `curl`, `unzip`, and internet access), then play:

```bash
./tools/setup-godot.sh
./run.sh --editor --import --quit
./run.sh
```

Alternatively, import `project.godot` in Godot 4.7.2 and press F5. Open the editor with `./run.sh --editor`. Linux needs a graphical desktop and working OpenGL drivers; `--headless` is for checks, not playing.

## Controls

| Input | Action |
| --- | --- |
| Z | Sit in the chair or bench you are looking at; press again to stand |
| E at ladder / W, S | Mount the studio roof ladder / climb up or down to step off |
| WASD | Walk; shallow terrain lips and curbs are stepped over automatically |
| Space on foot | Jump |
| Mouse | Look |
| Shift | Move faster |
| F | Toggle flashlight / truck headlights |
| B | Focus / widen the flashlight beam |
| L | Switch the held or targeted work light on/off |
| X | Inspect the illuminated maintenance tag |
| F5 | Save the arrangement |
| V | Enter truck near the driver door / exit when stopped |
| W / S in truck | Accelerate / brake, then reverse |
| A / D in truck | Steer |
| Space in truck | Brake |
| Mouse / R in truck | Look up to 180° either way, including behind while reversing / return to the normal forward view |
| E | Open/close the aimed door; pick up, move, or place an object |
| G | Release the held object |
| R | Turn the held object 45 degrees |
| Right mouse + mouse movement | Rotate and tilt the held object freely |
| T | Align the held object upright |
| C | Switch heavy furniture between dragging and assisted lifting |
| Mouse wheel | Move the held object closer / farther away |
| Escape | Release mouse / show menu; press again to resume |
| Left click | Capture mouse / resume |
| F11 | Toggle fullscreen |
| Q while menu is open | Quit |

Doors open automatically from either side, remain open while you are nearby, and close shortly after you leave. The menu releases the mouse and stops player movement; ambient simulation continues.

The Escape menu includes independent **Music** and **Effects** sliders. Dragging a slider to zero mutes that bus. Levels are remembered between runs in Godot's local user-data folder.

## Laurel Hollow

Leave the forecourt, turn right along Route 09, and follow the **Laurel Hollow** sign along the winding uphill street. The expanded 360 × 300 metre landscape has low-poly Appalachian hills, mixed woodland, a through road, a separate gravel driveway to house 12, and an onward route to the creek bridge. The house sits about 24 metres back from the street.

The home is two widened 6 × 8 m prefab modules: an open single-car garage with an east-wall storage rack below, and an upstairs studio reached by the original west-side staircase. The enlarged front window sits above the bed. The kitchen and separate toilet/basin/shower room share the rear service wall, with modeled traps, supply runs, a water heater, drain stack and roof vent. Bedroom furniture, books, collectibles and garage storage boxes can be moved; kitchen and bathroom fixtures remain attached. See the [remodeled floor plan](docs/home-layout.svg). An ivory two-seat cab-over truck, rebuilt around the [Easy Delivery Co. and moodboard references](research/moodboard-art-pass.md), is parked on the forecourt. Walk to its right-hand driver door and press **V** to get in. Driving uses the driver’s seat camera, a simple automatic forward/reverse control, working headlights, a live interior rear-view mirror, an analog speedometer, digital speed readout, responsive brake/reversing lenses, and a synthesized engine loop. Maximum speed is about 40 km/h; reverse is slower. The truck fits the hillside road and garage. Stop before exiting; blocked exits keep you in the cab, and opening the menu brakes the truck. Put down carried items before entering. The passenger seat and cargo bed are currently scenery. Park and exit before saving; vehicle position and headlight state are restored with the arrangement.

Route 09 continues west to the closed Laurel Ridge tunnel. Beyond the house driveway, the street winds around the hill and descends to the timber covered bridge over Laurel Creek. There is no bridge barricade: the truck gradually slows and stops before the deck with “I don't want to go into town”. Reverse or turn away to keep exploring. Walking also respects this town boundary. The tunnel retains its physical closure. See the [area plan and roadside landmarks](docs/area-plan.md) and [map schematic](docs/area-plan.svg).

Roadside stops now include a gravel ridge overlook, creek access with a walking path and bench, a gated forestry spur, and a small pump shed behind the house. Mailbox 12, drainage, utility lines, reflectors, and modestly denser fog complete the rural route.

## Pick up and place

Aim at any packet or tin on the open shelves within arm's reach and press **E**. Carry it around, including through the automatic doors. Aim at a counter, shelf, floor, or the top of another product: a translucent green preview appears when the object fits. Press **E** again to set it down in its previewed orientation. **T** aligns it upright when desired. **G** releases it wherever it is so gravity takes over.

Held products still collide with the world. Grabs cannot pass through windows or walls, and placement checks both the destination and the object's path. If an object is blocked, move it around the obstacle or drop it. Looking or walking too far away from a trapped held object releases it automatically. Walking into loose products nudges them.

The backroom sofa, office chair, coffee table, magazine, and CD case are physical objects. Both shop shelving units can be moved with their stock still simulated independently. The hillside home's bed, table, and stool also move. Furniture uses compound collision so table-leg gaps and open storage remain usable.

Heavy pieces start in **drag** mode and retain gravity and player collision. **C** switches to assisted lifting: look higher to raise the grabbed point. Movement and turning are slower for heavy pieces. Use **right mouse + mouse movement** to tilt, **R** to turn, and **T** to align upright. Make room before pulling a sofa past the coffee table. The three loose supplies in the backroom crate are contained by physical walls and a floor, not invisibly attached.

Computer equipment, fixed appliances, architecture, and roadside fixtures remain scenery in this milestone. Soft furniture uses rigid collision; fabric deformation, articulated drawers, and secured truck cargo are not implemented.

## Light investigation and saved arrangements

Enter the staff backroom. Its weak ceiling bulb leaves close inspection to your flashlight or the yellow work lamp on the coffee table. Find the brass tag under the sofa: move obstructions, illuminate it, aim at it, and press **X**. The inspection checks both light-source occlusion and your view. The flashlight, placed work lamp, and other qualifying local lights use the same discovery rules. Ambient light alone does not trigger discovery.

Use **E** to carry the work lamp, rotate it to aim, and **L** to switch it. It continues lighting from its actual position after placement. **F** toggles the carried flashlight, and **B** changes its focus. These lights cast dynamic shadows from movable props. Power is unlimited for this first playable; the handheld flashlight remains camera-mounted.

**F5** or the menu's **Save Arrangement** button saves furniture, shelf stock, crate contents, lamp state, player position, parked truck, and investigation progress. The game also saves every 30 seconds when hands are free and you are out of the truck, and saves on normal exit. Put down held objects and park/exit before saving or quitting. On startup the arrangement is restored automatically. Out-of-world objects recover to their most recent settled position.

Saves use Godot's local user-data folder (`user://arrangement-v1.json`), with an atomic replacement and previous-file backup (`.bak`). Invalid saves are preserved and disable saving for that session rather than partially restoring the world. `./run.sh -- --fresh-world` opens a temporary default arrangement without loading or writing the normal save. Headless tests and screenshot captures also leave the normal save untouched.

## What is here

- A 640×360 render enlarged with nearest-neighbor scaling, RGB555-inspired 4×4 dithering, restrained light spill, and a procedural violet dusk sky.
- Tileable wood grain, woven fabric, painted metal, rubber and foliage detail fill out the original material set; mipmaps reduce distant texture shimmer. Can and bottle labels wrap around their curved surfaces.
- Sixteen new 128×128 diffuse surfaces for weathered paint, asphalt, plaster, checkerboard tile, steel, wood, soil, and upholstery, alongside the existing posters and printed products.
- Warm downward canopy lights, muted fluorescents, counter and movable desk lamps, two fuel pumps, a price sign, payphone, batched woodland cutouts, road, and violet distance fog.
- A walkable shop with checkout, coffee station, stocked shelves, and hollow refrigerators with sliding glass doors and 36 physical bottles: cola, citrus soda, spring water, and orange soda.
- An accessible early-2000s staff backroom through the propped-open rear staff door: beige CRT computer, tower, keyboard, wired mouse, mini fridge, microwave, blue fabric sofa, patterned rug, CD radio, music poster, cork rota, and 2002 calendar.
- Solid walls, windows, fixtures, and sliding door panels.
- Ninety-six physical shelf products, with different masses for tins and packets, collision, stacking, carrying, rotation, surface placement previews, and impact sounds.
- **After Hours**, an original 64-second stereo ambient score with slow pads, a sparse bell-like motif, and repeating delay tails.
- Wind and insects that become quieter and muffled indoors, a spatial refrigerator compressor, distant sign creaks, fluorescent hum, and a door motor.
- Separate asphalt/tile footsteps and a little interior room reverb.
- Flashlight, fullscreen toggle, and a small menu.

This milestone is an explorable physics scene. Pumps, register, backroom computer, and appliances are scenery; signal jobs, a general inventory system, and broader story events belong to later milestones. The earlier signal-station design in `docs/` is retained as exploratory background.

## Checks and previews

The upstairs studio has a **pink-neon gamer/coder bedroom**: a sideways bed along the front window, two CRT setups, an extended computer/model-building desk, pocket console, manga and computer-book collections, model figures, anime/cyberpunk posters, stereo, violet bedding and moody pink/cyan lighting. Furniture and book sets move with the existing controls; reading lamps switch with **L**. Screens are animated scenery. See the [remodel research, artwork and save behavior](research/home-neon-remodel.md). Older saves initialize the house furniture in the new layout and retain arrangements elsewhere; subsequent saves preserve new house arrangements. `./run.sh -- --fresh-world` previews the default layout without saving.

```bash
./tools/check.sh
./run.sh --audio-driver Dummy -- --capture
./run.sh --audio-driver Dummy -- --capture-truck
./run.sh --audio-driver Dummy -- --capture-landmarks
./run.sh --audio-driver Dummy -- --capture-physics
./run.sh --audio-driver Dummy --script res://tools/capture_home.gd -- --capture-home
```

The integration checks cover movement, doors, audio, and actual object-handling outcomes: shelf removal, counter/floor placement, carrying through doors, stacking, rotation, occupied placement, reach/occlusion, wall collision, dropping, and nudging. Capture mode briefly opens a window, saves `artifacts/exterior.png`, `artifacts/interior.png`, `artifacts/counter.png`, `artifacts/carrying.png`, `artifacts/backroom.png`, `artifacts/kitchenette.png`, and `artifacts/drinks.png`, plus `hollow-road.png`, `container-home.png`, `home-studio.png`, `home-bathroom.png`, and `home-garage.png`, then exits. The truck capture saves `kei-truck.png`, `kei-driver.png`, and `kei-passenger.png`. Preview files are local and ignored by Git.

Validated on 2026-10-17 on the Ubuntu Intel UHD 620 system: movement/audio, shelf interaction, furniture/light/persistence, hills, truck, landmarks, and roadside suites completed with zero failures. The physics capture produces `physical-backroom.png`, `physical-investigation.png`, and `physical-menu.png` in `artifacts/`. The new tests include real scene reconstruction during save/load, light occlusion, heavy dragging/lifting, free rotation, and crate containment. These short runs are not a sustained performance benchmark.

## Project layout

- `scenes/main.tscn`: scene entry point.
- `scripts/station.gd`: deterministic procedural environment, lighting, sound, and HUD.
- `scripts/kei_truck.gd`: procedural two-seat kei truck, driver camera, arcade driving and safe entry/exit.
- `tests/truck.gd`: driving, stopping, collision, door clearance and station-to-garage traversal.
- `scripts/road_landmarks.gd`: extended road, closed tunnel, river and covered bridge.
- `scripts/town_boundary.gd`: shared bridge limits for the character’s refusal to travel into town.
- `tests/landmarks.gd`: closed entrances, front window collision and riverbed checks.
- `scripts/hills.gd`: hillside terrain, connected road surfaces, woodland and furnished prefab home.
- `scripts/home_decor.gd`: bedroom furniture, collections, original prints, textiles, neon lighting and garage storage.
- `scripts/home_services.gd`: rear kitchen/bathroom fixtures, drains, vents and hot/cold services.
- `shaders/home_crt.gdshader`: animated low-resolution terminal/game displays.
- `tests/home_decor.gd`: prop settling, lamp controls, studio circulation and shelf pickup.
- `tools/capture_home.gd`: ten studio, service-room, garage and exterior views in `artifacts/`.
- `tests/hills.gd`: full route, garage, stair ascent/descent and upstairs bathroom traversal.
- `scripts/player.gd`: first-person capsule controller.
- `scripts/pickup_item.gd`: physical props, weight-aware carrying, dragging, light state, recovery, and contact sounds.
- `scripts/physical_props.gd`: compound furniture conversion, open crate, and portable work lamp.
- `scripts/world_state.gd`: versioned arrangement saves and restoration.
- `scripts/investigation.gd`: light/view occlusion and maintenance-tag inspection.
- `tests/physical_world.gd`: furniture, container, light, and restart-persistence integration checks.
- `scripts/carry_controller.gd`: ray selection, hold controls, collision checks, and placement preview.
- `scripts/sliding_door.gd`: two moving collision bodies and proximity detection.
- `scripts/surface_library.gd`: source-atlas slicing, tileable surface detail, and mipmapped materials.
- `scripts/interactive_door.gd`: obstruction-aware hinged, sliding, and retracting doors.
- `scripts/wrapped_label.gd`: tapered cylindrical labels with circumferential UVs.
- `scripts/soundscape.gd`: music, spatial effects, room transition, and saved mix controls.
- `shaders/retro.gdshader`: color banding, dithering, and vignette.
- `assets/`: generated texture atlas, base textures, and original sounds, included in the project.
- `assets/audio/after_hours.wav`: the standalone original soundtrack.
- `tools/generate-assets.py`: legacy base textures and basic effects (Python + Pillow).
- `tools/compose-audio.py`: reproducible original score and environment sounds (Python + NumPy 2.2.6; development only).
- `tests/smoke.gd`: physics integration checks.
- `tests/interaction.gd`: physical pickup, carry, placement, stacking, and obstacle scenarios.
- `reference/local/`: ignored space for private reference material.

Reference archive supplied by the user: `~/Downloads/a09n.7z`. Initial directory inspection identified a Windows Unreal packaged build. The archive remains in Downloads and is not needed to run this game.

The active diffuse and foliage sources are `assets/source/moodboard-materials-v1.png` and `assets/source/woodland-foliage-v1.png`, made with the built-in imagegen tool; see the [moodboard asset prompts and provenance](research/moodboard-art-pass.md). The earlier clean atlas remains in use for packaging and printed details, and the original sources are preserved. Source paths and exact generation/edit prompts are recorded in [texture provenance](research/texture-atlas-prompt.md), [clean-material revision](research/clean-materials-prompt.md), and [backroom/drink textures](research/backroom-drinks-prompt.md). The score uses original synthesized oscillators and note sequences; no third-party samples or recordings were used. The kei-truck engine is an original seamless two-second loop synthesized from a 54 Hz fundamental, harmonics and amplitude modulation.

Doors use **E** while aimed at their panel. The shop entrance remains automatic. Cooler doors slide on separate tracks: slide a panel aside before taking a physical bottle. Room, appliance, garage and truck doors stop at obstructions; clear the object and they resume. Door positions are included in arrangement saves, and older saves remain compatible.

The cab mirror shows the actual world through the rear window, with reflected left/right orientation. It updates while visible from the driving seat and pauses when you look away or exit. Looking over your shoulder raises and shifts the viewpoint slightly to clear the headrest; **R** resets both the head turn and lean.

The studio landing extends behind the entry door to a climbable roof ladder. The rooftop lounge has a timber deck, three movable cushioned chairs, a handmade table, railing, and Christmas lights on wooden poles. Chairs, the backroom sofa, and roadside benches support sitting; Z or Space stands up when there is a clear supported exit. Put down carried items before climbing or sitting, and stand or step off before saving.

Bedroom layout revision 3 removes the nightstand, side table/stool, and arcade cabinet, moves the tall collection bookcase beside the entry, and extends the east-wall computer desk with a cutting mat, model kit, sprue, nippers, sanding stick, paints, and task lamp. Earlier saves adopt the bedroom arrangement while revision-2 garage and rooftop arrangements remain intact.

The home interior uses charcoal/plum walls and ceilings, dark wood studio flooring, and slate kitchen/bathroom finishes. The kitchen carries the pink-neon palette through under-cabinet lighting, a cookbook/model display shelf, a poster, and movable tea, kettle, mug, and ramen props.

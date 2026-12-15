# Home remodel: rear wet wall and pink-neon studio

2026-10-23. Supersedes the room layout in [the initial bedroom pass](home-otaku-bedroom.md).

## Layout

Both storeys grow from 4.4 × 8 m to 6 × 8 m, extending 1.6 m east. The west stairs, landing, side entrance and original 3.12 m garage opening retain their positions. The extra front garage wall encloses the storage side of the garage. The upper window grows to 3.4 m, centered on the widened facade. Indoor sound detection includes the added space.

The kitchen occupies the rear-left corner; the bathroom occupies the rear-right corner. The bathroom includes a toilet, small hand basin and shower, all against the rear service wall. Its door opens into the bathroom. The bed's headboard sits beneath the front window, the coding desk remains on the west side, and the TV collection moves to the east. A new arcade cabinet fills the former TV corner. A low stereo/media shelf and tea table form a second gaming/music corner near the window. See [the floor plan](../docs/home-layout.svg).

The garage's east wall has a steel rack with nine labeled movable storage boxes, a spare CRT and a hardware carton. The parking bay, rear workbench and service access remain usable.

## Plumbing representation

The model follows the distinction between drain/waste pipes and vent pipes described in [Oatey's DWV reference](https://www.oatey.com/sites/default/files/2023-02/LCS911M_Oatey2023ProdCat_020123_LR.pdf): traps separate fixture interiors from sewer gases, while venting supports trap function. This informs the game's visible service arrangement, not a construction specification.

`scripts/home_services.gd` models kitchen and hand-basin P-traps, a trapped shower branch, a toilet soil branch, and dry-vent takeoffs. The rear garage ceiling carries sloped waste branches toward a common stack at the rear-east corner. The stack continues through a roof flashing to an open vent above the roof, and down past a cleanout to an underground rear outlet. A wall-mounted water heater and isolation valve feed separate hot/cold supply runs with short branches to the fixtures. All services stay in the rear band rather than crossing the living area. Pipes are scenery, with no fluid or plumbing simulation.

## Atmosphere and collections

The user's pink/cyberpunk direction builds on `anime-room3.jpeg` and `Demon Slayer Game Room.jpeg`: dark plum shelving, violet textiles, magenta/cyan printed art, pin lights at the window, a pink ceiling cove, pink shelf edges, a NIGHT MODE wall sign and blue desk contrast. Light sources are local and restrained so the materials keep their color. The existing CRTs, older illustrated game covers and beige computer remain part of the collected room.

New objects include an arcade cabinet with joystick/buttons, a pocket handheld, additional books/manga, two more figures, a cassette stereo and speakers, and a second media shelf. Cabinet, hardware, figures, stored boxes and book sets use the existing physical-prop controls. Fixed posters, cove strips and wall shelves remain attached scenery. The console and arcade displays are animated decoration, not playable games.

## Saves

Saves now record `home_layout: 2`. When loading an older arrangement, only `home_*` props start in the remodeled positions; saved furniture and light states elsewhere, the truck and progress continue to restore. An upstairs player starts at the clear side-entry position. The next save records the current layout, so later house rearrangements restore normally. This prevents the former bed or shelf position from overlapping the new kitchen. Tests and captures use isolated saves or disable persistence; they never edit the player's save file.

## Artwork

[`assets/source/home-neon-print-atlas.png`](../assets/source/home-neon-print-atlas.png) is an original six-print atlas generated using the **built-in imagegen tool**. The output is copied unchanged into the project. Godot slices it into six 128 × 192 mipmapped textures; the earlier atlas remains available alongside it. No moodboard photographs are used as textures.

Exact generation prompt:

```text
Use case: stylized-concept. Asset type: original game texture atlas of SIX fictional 1990s cyberpunk anime and gaming posters, for a cozy pink-neon otaku bedroom. ONE square image divided exactly into 3 columns and 2 rows of equal portrait cells, no gutters, no margins, no frames. Perfectly flat orthographic printed art, edge to edge. Top left: adult anime hacker woman with short pink hair, headphones, black jacket and a handheld computer against rainy neon signs, title NIGHT LINK. Top middle: angular white mecha with magenta armor amid violet towers, title GHOST CIRCUIT. Top right: empty rainy futuristic Japanese alley with pink lanterns, tiny cyan shop windows, cables, vending machines and purple night sky, title AFTER HOURS. Bottom left: 1990s arcade racing cover with a purple sports car speeding through a magenta neon city, title MIDNIGHT RUN. Bottom middle: vintage hacker magazine with beige CRT terminal, pink code, circuit diagrams and floppy disks on dark purple paper, title SOFT SIGNAL / 1998. Bottom right: retro electronic music flyer with cassette tape, pink orbital rings and small moon above a violet city skyline, title DREAM FREQUENCY. Detailed cel anime and airbrush 1990s print illustration, strong readable silhouettes, limited pink/magenta/lilac/cyan/ink palette, some ivory highlights, subtle print grain. Only listed titles, no real franchises or logos. This is a flat diffuse print texture sheet, NOT a scene, no 3D room, no perspective or cast shadows, no lighting baked across the grid.
```

## Review commands

```bash
./run.sh -- --fresh-world
./run.sh --headless --fixed-fps 60 --script res://tests/home_decor.gd
./run.sh --audio-driver Dummy --script res://tools/capture_home.gd -- --capture-home
./tools/check.sh
```

The dedicated integration test checks resting props, walking routes to the front bed, rear kitchen/bathroom and garage storage, shelf pickup, lamp operation, fitted-light movement, widened indoor bounds, fixture-to-stack/roof-vent connectivity, legacy save migration and subsequent rearrangement restoration. The capture script produces ten views of the studio, window, collection, desk, bed, kitchen, bathroom, garage storage, pipework and exterior under `artifacts/`.

Validation completed on 2026-10-23: all ten regression suites passed across the full run and targeted reruns. The full run caught hinge-side contact at the new bathroom door; after correcting leaf clearance, the world-fixes and home-decor suites passed again, followed by driving-view. Legacy migration and subsequent new-layout save/load both pass. Ten OpenGL Compatibility views were rendered and inspected, including the revised neon colors and bedside clearance. `git diff --check` passed. These checks do not constitute a sustained performance benchmark.

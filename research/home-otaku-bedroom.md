# Home studio: a collected 1998 bedroom

This records the initial art pass. The [pink-neon remodel](home-neon-remodel.md) supersedes its floor plan, palette and legacy-save behavior; the original artwork remains in use.

Implemented 2026-10-23. The upstairs home is a comforting place to come back to after the station shift: a coding desk, ready-to-play console corner, manga and model collection, and a tucked-away bed. Its existing footprint, stairs, kitchen, bathroom and front window remain intact.

## References and interpretation

The supplied local moodboard was inspected before implementation:

- `anime-room.jpeg`: dense collections, a tube television embedded in shelves, manga runs, boxed games and figures sharing the same shelves. This is the main collection reference.
- `anime-room2.jpeg`: two CRT stations, warm wood, overlapping posters, a patterned rug and small local lights. Its intimate scale informed the studio; the existing low bed remains instead of introducing a loft.
- `anime-room3.jpeg` and `Demon Slayer Game Room.jpeg`: soft bedding, curtains, figure displays and layered light. Here those ideas use amber lamps and restrained CRT spill within the requested 1990s setting.
- `2.jpeg`: low-poly desk, readable hardware silhouettes, printed wall art, and casual clutter.
- The exterior and PS1 images reinforce the existing textured, low-resolution world. The room keeps that rendering style.

Web research, accessed 2026-10-23:

- [Lauren Orsini's apartment tour, Otaku Journalist](https://www.otakujournalist.com/a-glimpse-at-my-geeky-apartment/): a small home combines a bedroom office, bookcases, manga, models and accessible console storage. Applied here as mixed book-and-figure shelves and distinct work/play areas in one room.
- [Engawa Hakarei's retro room tour](https://note.com/engawahakarei/n/n014cff5a0c03): a compact personal retreat combines substantial game storage with hardware kept ready for play. Applied here as vertical storage and a television shelf with console and controller. The author's setup spans several eras; the implementation chooses a late-1990s visual vocabulary.
- [Otaku Fantasy's room survey](https://www.otakufantasy.com/2022/01/anime-room-how-to-create-otaku-corner.html): additional examples of display arrangements and retro computer/console collections. Used as a visual cross-check, not a hardware specification.

These are composition references. Moodboard photos and third-party room photos are not used as in-game textures.

## Implementation

`scripts/home_decor.gd` builds walnut collection shelves, a beige CRT computer with keyboard/tower/floppy, a separate tube television and disc console, a gamepad, numbered books and manga, big-box games, original mecha and pilot figures, wall prints, curtains, a woven rug, a quilt and striped throw, tea, and a computer magazine. Two portable reading lamps use the existing pickup and light-toggle controls. Bed, shelves, furniture, hardware, figures, book sets and tabletop items use the existing physical-prop/save system. Books move in collected sets; individual volumes within a set are visual pieces. Wall shelves, posters, curtains, rug and fairy lights are fixed decoration.

The CRTs have curved glass geometry and an original procedural shader: a blinking terminal cursor on one, a simple animated game scene on the other. These displays are decorative; there is no playable console or coding interface. The small screen lights follow the movable CRT bodies. The room's overhead fill is reduced, with warm bedside and shelf lighting supplying local contrast. No extra audio loop is added.

The entry and bathroom route stay clear. Furniture can still be rearranged into these routes by the player. Existing saves retain saved furniture positions; use `./run.sh -- --fresh-world` to see the intended default layout without overwriting a saved arrangement.

## Original artwork and provenance

The six-print atlas is saved at [`assets/source/home-otaku-print-atlas.png`](../assets/source/home-otaku-print-atlas.png). It was generated with the built-in imagegen tool, copied unchanged into the project, and sliced into six 128×192 mipmapped game textures at runtime. Its original fictional covers are used for posters, boxed games and the computer magazine. The rug and CRT images are code-generated materials.

Exact generation prompt:

```text
Use case: stylized-concept. Asset type: original diffuse texture atlas for posters and game boxes in a low-poly 1990s gamer / coder / otaku bedroom. Create ONE square atlas divided into EXACTLY 3 columns by 2 rows, SIX equal rectangular cells, no gaps, no outer margins. Every cell is an independent flat printed illustration facing directly forward, perfectly orthographic, edge to edge. Top row left: 1990s cel anime space pilot portrait, adult woman with short teal hair in orange flight jacket, cream and dark petrol blue background, title STAR SIGNAL. Top middle: dramatic white-and-red angular giant robot under a red eclipse on navy sky, title ORBITAL 09. Top right: cozy painted Japanese night train station and green countryside under blue dusk with tiny warm windows, title LAST TRAIN. Bottom left: fantasy role-playing game box art with moon, castle, forest and small cloaked adventurer, title MOON QUEST. Bottom middle: vintage computer magazine cover with beige CRT computer and exploded circuit board diagram, cream paper, orange and teal ink, title BYTE / 1998. Bottom right: 1990s space shooter game cover with small blue spacecraft, stars and fiery orange planet, title STAR RUNNER. Style: authentic detailed hand painted 1990s print illustrations and cel anime, bold silhouettes readable at 128 pixels, restrained halftone print grain, rich warm nostalgic colors, no modern objects. Only the listed short titles, no other readable lettering. No real franchise logos. NO room scene, NO furniture arrangement, NO perspective, NO frames, NO shadows between tiles, NO photographic mockup. This is a flat game-ready art sheet.
```

## Review

```bash
./run.sh -- --fresh-world
./run.sh --headless --fixed-fps 60 --script res://tests/home_decor.gd
./run.sh --audio-driver Dummy --script res://tools/capture_home.gd -- --capture-home
./tools/check.sh
```

The dedicated integration test runs ten seconds of simulated settling, checks unique save identities, toggles both portable lamps, walks the collection/desk/kitchen/bathroom and bedside routes, picks up a shelf figure through the normal interaction ray, and moves the cabinet to verify that its fitted lighting follows. The capture script writes five local previews in `artifacts/home-otaku-*.png` (studio, collection, desk, bed and window). Capture mode does not read or overwrite the user's saved world.

Validation on 2026-10-23: all ten suites in `./tools/check.sh` passed with zero failures. The bedroom suite also passed again after the final shelf-light attachment change. Five OpenGL Compatibility captures were visually inspected on Intel UHD 620; the final rug view was checked after correcting its UV coverage. These are functional and visual checks, not a sustained performance benchmark. `git diff --check` passed.

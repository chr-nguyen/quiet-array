# Light and a physical world

Research date: 2026-10-17. Applies to Last Light / Quiet Array.

Implementation update: the first furniture/light/persistence milestone is now playable; see the [current README](../README.md#light-investigation-and-saved-arrangements). The code audit below records the pre-implementation state. Cargo, articulated furniture, physical flashlight set-down, and broader profiling remain later work.

The user's selected pillars are **dynamic, believable light used to investigate** and **physical objects used to rearrange and customize the world**, including beds, chairs, sofas, boxes, and shelf contents. These take priority over the earlier exploratory signal-work design.

The strongest direction is a place the player learns by illuminating it and changes by physically handling its contents. A useful design loop is: **notice → illuminate → reposition → inspect → arrange → return to the arrangement later**. Every substantial new feature should serve one or both pillars.

## Evidence and limits

This is public-source research plus inspection of the current project code. Developer articles, release notes, official store descriptions, and versioned Godot documentation are the main sources. Community documentation is identified where used. Recommendations and proposed tests below are our design synthesis, not claims about a reference game's internals. No reference game was played or benchmarked during this research; exact handling feel, beam appearance, and performance still need controlled observation.

Voices of the Void changes between builds. Its 0.8.2c notes below establish historical changes; the 0.9.0 notes provide a newer cross-check. Neither establishes that a bug remains in the currently available build. Avoid treating community battery timings or control bindings as fixed design targets.

## What to learn from comparable games

| Reference | Documented evidence | Application to Last Light | Boundary of the comparison |
| --- | --- | --- | --- |
| My Summer Car | The developer emphasizes detailed assembly, vehicle operation, wear, damage, and first-person interaction. [Official site](https://www.amistech.com/msc/) | Give familiar tools and objects understandable physical consequences. Make positioning the truck and its lights useful during ordinary work. | Its vehicle-maintenance depth is a separate commitment; it does not establish that every furnishing is movable. |
| Voices of the Void | An isolated workplace combines routine signal tasks with unusual discoveries. The developer identifies volumetric lighting and shadows as performance considerations. [Official page](https://mrdrnose.itch.io/votv) | Make the base familiar enough that illumination and rearrangement reveal changes. Protect time for inhabiting and customizing it. | Its complete survival, signal, and event systems are not prerequisites for our pillars. |
| Amnesia: The Dark Descent / Penumbra | Frictional describes simulated grabbing, deliberate rotation, precise placement, and refinements to door and drawer control. [Physics development article](https://frictionalgames.com/2010-09-lets-not-forget-about-physics/) | The best handling reference: responsiveness and assistance can coexist with collision and physical motion. | An awkward controller is not evidence of greater realism. |
| Amnesia: The Bunker | A noisy dynamo flashlight, reactive threat, physical interactions, and multiple solutions connect tools with consequences. [Official store description](https://store.steampowered.com/app/1944430/Amnesia_The_Bunker/) | Let light have situational tradeoffs: what it reveals, where it points, and whether hands are free. | Constant pursuit and resource pressure could overwhelm relaxed furnishing; use deliberately. |
| The Long Drive | The developer emphasizes exploration and freedom, including adjustable/removable mirrors, while acknowledging physics-related inconvenience. [Official store description](https://store.steampowered.com/app/1017180/The_Long_Drive/) | Vehicle, cargo, and roadside objects should feel like parts of one physical world. | A huge procedural map would dilute the current focus on a few manipulable locations. |
| INFRA | The player investigates as a structural analyst using a camera, environmental navigation, and mechanical/electrical puzzles. [Official store description](https://store.steampowered.com/app/251110/INFRA/) | Build interesting ordinary evidence: leaks, disturbed storage, damaged fixtures, markings, and routes revealed through inspection. | This is an investigation reference, not evidence for unrestricted furniture simulation. |
| Pacific Drive | Excursions feed into restoration and upgrades at a garage home base. [Official store description](https://store.steampowered.com/app/1458140/Pacific_Drive/) | Give returning home a payoff: better equipment, new lighting possibilities, and a more useful arrangement. | Car customization does not imply free physical customization of all garage furniture. |
| Garry's Mod | Its sandbox lets players spawn objects and combine them into contraptions. [Official store description](https://store.steampowered.com/app/4000/Garrys_Mod/) | Treat player-created arrangements as a legitimate activity, supported by clear manipulation tools. | Unlimited construction powers would change the grounded handling fantasy. |
| Teardown | Players reshape environments to solve problems; its developer identifies robust, fast restoration of world state as central to experimentation. [Official description](https://store.steampowered.com/app/1167630/Teardown/), [developer's quicksave article](https://blog.voxagon.se/2020/11/18/teardown-quicksave.html) | Preserve the result of experimentation and build challenges that accept physical solutions. | Destructible voxel architecture is additional scope; movable furniture does not require it. |

### My Summer Car: useful physical ownership

The community-maintained headlight documentation describes installable lamps and replaceable bulbs. This is useful behavioral corroboration, not an account of its renderer. [Community headlight reference](https://my-summer-car.fandom.com/wiki/Headlight)

Our interpretation: light becomes more meaningful when it belongs to something the player operates. Parking, aiming, carrying, setting down, and switching a light should form a coherent set of actions. A truck can illuminate a shed entrance, and a portable lamp can be positioned on a crate inside. Repairable bulbs and batteries could later add preparation, but first make illumination itself rewarding. A long maintenance checklist would delay proof of the core interaction.

### Voices of the Void: a place worth arranging

The 0.8.2c developer notes add precision placement and describe fixes involving container children, cabinet doors, spotlight heads, bin lids, and save/load collision. The 0.9.0 notes include handling objects inside open containers and further physical interactions. This is concrete evidence that containers, attachments, placement, and persistence deserve explicit engineering attention. [0.8.2c notes](https://mrdrnose.itch.io/votv/devlog/942173/voices-of-the-void-pre-alpha-082c), [0.9.0 notes](https://mrdrnose.itch.io/votv/devlog/1474386/voices-of-the-void-alpha-090)

Community documentation describes furniture, lamps, shelves, and open containers, and separately describes a focusable battery-powered flashlight. Those pages may lag particular builds. [Item reference](https://voicesofthevoid.wiki.gg/wiki/Items), [flashlight reference](https://voicesofthevoid.wiki.gg/wiki/Flashlight)

Our interpretation: useful rearrangement builds attachment. Give players reasons to create a reading corner, clear a working surface, store field equipment by the exit, or light a dark route. A strange change will be more legible after players have established what normally belongs there. Events should rarely disturb carefully arranged possessions, and any disturbance must be intentional and recoverable.

### Frictional: convincing physics needs usable controls

Frictional's physics article explains adjustments to grabbing, rotation, doors, drawers, and valves. Its later design article describes players discovering that they could hide inside a closet and crack the door to look out, without a special hiding prompt. [Physics article](https://frictionalgames.com/2010-09-lets-not-forget-about-physics/), [The Illusion of an Analog World](https://frictionalgames.com/2017-07-the-illusion-of-an-analog-world/)

Our interpretation: make a few physical rules consistently useful. A slightly open door should pass a narrow view and beam; a box should block both when moved into the gap. Smooth rotation, reachable grab points, and controllable release help players express intent. Keep the feeling of weight without requiring them to wrestle numerical instability.

## Pillar 1: light as an investigative tool

### The lighting contract

These are proposed requirements:

1. **Light originates at the emitter.** A flashlight sits slightly off the eye line; headlights remain on the vehicle. A lamp left on a shelf keeps its position and aim.
2. **Opaque objects interrupt direct illumination.** Moving doors, beds, chairs, boxes, and shelves must change relevant shadows immediately. Test openings between chair legs and shelf boards.
3. **Distance and angle matter.** Close objects are easier to inspect; grazing illumination makes relief and edges legible. Avoid arbitrary rectangular illumination cutoffs.
4. **Material differences matter.** Cloth, cardboard, painted metal, and glass should respond differently enough to help interpretation. Low polygon counts and small textures are compatible with this goal.
5. **The rendered evidence and game logic agree.** A clue cannot count as illuminated through an opaque wall. A second lamp or the truck should work when it supplies the same useful illumination.
6. **Light remains useful after placement.** Setting down a flashlight or aiming a work lamp is a core interaction, not an inventory-only effect.

Distinguish direct shadows, reflected light, and a visible beam in mist. They are separate effects with different costs. Correct occlusion is essential; full real-time global illumination is not needed for the first playable. A bright translucent cone alone cannot establish that a surface is illuminated.

### A small tool set with distinct purposes

| Tool | Proposed role | Meaningful limitation |
| --- | --- | --- |
| Handheld flashlight | Close inspection, searching beneath furniture, following distant detail | Narrow view; set it down or mount it for heavy handling |
| Truck headlights | Illuminate an approach or work area; reveal silhouettes from a different viewpoint | Truck must be parked and oriented appropriately; geometry blocks the beams |
| Portable work light | Persistent, aimable task illumination while moving objects | Requires a stable supporting surface or stand |
| Room lights | Comfortable organization and a dependable baseline | Fixed emitter positions leave recesses and occluded spaces |

Start with one flashlight beam whose center and edge falloff feel convincing. Add adjustable focus only if tests show a useful distinction between searching nearby and seeing farther away. In a later two-component beam, both hotspot and spill must respect occlusion; an unshadowed spill can leak through walls.

Keep energy supply unlimited during the first handling/lighting experiments. Then test gentle battery or power logistics as a separate variable. Recharging should support preparation, not repeatedly interrupt decorating. Preserve an understandable recovery option when power is exhausted. UV, infrared, and complex light-switch networks are later candidates, each requiring its own evidence and gameplay rules.

### Investigations that combine light and motion

All examples below are original proposals for this map:

- **Under the sofa:** a metallic glint is visible from a low angle. Shift or lift one end, place the work light, and retrieve the object. The glint belongs to an actual object rather than a floating marker.
- **Behind stock:** a displaced carton conceals a damaged wall fitting. Moving stock exposes it; lighting the recess makes the damage readable.
- **Inside the pump shed:** park the truck facing the entrance. Moving a crate out of the beam reveals the rear wall. The same result is possible with a portable lamp.
- **An uncertain silhouette:** a shape beyond the garage initially looks unusual. Move the light or obstruction to determine whether it is an ordinary shadow. Avoid depending on a single predetermined viewing pixel.
- **An inspection corner:** bring a found object home, clear a table, rotate it, and light its underside. The resulting workspace remains useful for later objects.

The player must have a reason to investigate: unusual sound, a displaced object, a work request, or an interrupted light pattern. Required evidence should remain readable at the actual 640×360 presentation. Provide a brief inspection/read view for fine text; do not require deciphering tiny dithered lettering.

### Technical direction for the current renderer

The project uses Godot GL Compatibility. The versioned 4.7 documentation lists dynamic lights/shadows, but no built-in light projector textures or volumetric fog for this renderer. It lists an increaseable limit of eight OmniLights and eight SpotLights per mesh, and a multi-pass path for shadowed lighting. [Renderer comparison](https://docs.godotengine.org/en/4.7/tutorials/rendering/renderers.html)

Recommendation: retain Compatibility for the first experiment on the documented Intel UHD 620 machine. Budget shadowed lights explicitly and reserve priority for the flashlight, truck, and the work light currently affecting an investigation. Treat a modest number of overlapping lights as an initial experiment, not a measured supported maximum. Low internal resolution does not eliminate shadow rendering cost.

Use the available spotlight angle, attenuation, and shadow settings before changing renderer. Shadow bias needs scene-specific tuning: excessive bias separates a shadow from its object, while insufficient bias causes self-shadowing artifacts. [Lights and shadows](https://docs.godotengine.org/en/4.7/tutorials/3d/lights_and_shadows.html)

Do not bake the shadows of movable furnishings into the room. Static illumination can be considered for fixed architecture, provided moving props and switching lights do not leave misleading residual shadows or illumination. Keep any ambient approximation restrained enough that closed recesses still read as dark.

A later renderer comparison should use the same room, cameras, light positions, and moving props. Mobile could supply projector textures; Forward+ could additionally supply volumetric fog. These are hypotheses to benchmark, not a recommendation to migrate immediately. If realistic asymmetric headlight patterns become mandatory, that comparison becomes an earlier decision gate.

For light-sensitive gameplay, use a shared emitter description containing position, direction, range, cone/falloff, enabled state, and output. Evaluate several relevant points on an evidence object, including occlusion from the emitter. Check player visibility separately when awarding a discovery. This is a gameplay approximation, not a measurement of rendered luminance; calibrate it against screenshots and playtests. Maintain a separate optical-blocking policy for glass so visual transparency and physical collision do not accidentally contradict clue detection.

## Pillar 2: an environment the player can rearrange

### Object coverage and handling

Default rule: freestanding furnishings and ordinary loose contents are physical. Built-in, bolted, or plumbed fixtures can remain attached, with visually understandable mounting. The goal includes movable beds and sofas; weight changes how they move, not whether customization is possible.

| Class | Examples | Proposed behavior |
| --- | --- | --- |
| Small loose items | Tins, packets, books, tools, bottles | Carry, inspect, rotate freely, place carefully, drop |
| Medium objects | Chairs, boxes, lamps, small tables | Lift and carry with visible inertia, clearance, and appropriate handling speed |
| Large furniture | Sofas, beds, shelving | Drag, pivot, tilt, lift an end, and move using strong but bounded assistance; optional dolly later |
| Articulated furniture | Cabinets and drawers | Move the whole furnishing; manipulate the attached moving parts separately |
| Attached fixtures | Plumbed sink, wall panel, fixed pump | Operate where appropriate; detach only where explicitly supported |

Full airborne lifting of a sofa by one person conflicts with strict real-world strength. Recommended compromise: preserve size, collision, inertia, and stability while using forgiving lifting assistance. Make heavy pieces practically rearrangeable by one player. Expose assistance as a handling option if needed; avoid forcing an eventual helper NPC or cooperative mode to satisfy the basic furniture promise.

The experience needs two complementary actions: free physical manipulation for experimentation, and deliberate supported placement for organization. Precision placement should retain arbitrary orientation, with optional angle snapping and upright alignment. It must validate the path, rotational clearance, final fit, and support. A box-shaped preview cannot accurately describe every chair or sofa.

### Weight, contact, and control

Suggested implementation approach:

- Keep held objects simulated. Pull toward a target using a damped, force-limited controller, with separate angular control and sensible breakaway behavior.
- Use an actual grab point when tilting and dragging. Pulling one end should create torque; automatically centering every grab removes that possibility.
- Keep gravity for heavy dragging and partial lifts. Use controlled support assistance for airborne carrying. Heavier objects should require more force and respond differently.
- Limit force and angular speed to avoid wedging an object against a wall until it launches. Release or stop pulling when separation exceeds a reasonable reach.
- Handle player contact deliberately. Prevent self-launching, but do not permit walking through a held sofa because all player collisions were disabled.
- Use friction, low bounce, center of mass, and inertia appropriate to each object. Avoid one universal friction/damping value for cloth sofas, cans, and wheeled chairs.
- Match impact and scraping sounds to material and motion. A heavy object should feel heavy through contact and audio as well as camera-relative lag.

Godot supports rigid-body force integration, forces, torque, continuous collision detection, and sleeping. Its documentation cautions against frequent direct transform changes during normal simulated movement. [RigidBody3D](https://docs.godotengine.org/en/4.7/classes/class_rigidbody3d.html)

Use one rigid body with a modest set of primitive or convex collision shapes for a piece of furniture. Keep chair-leg gaps, shelf cavities, and open box interiors where they matter. Dynamic concave triangle-mesh collision is not the normal solution; Godot recommends simpler shapes for dynamic bodies. [Collision-shape guidance](https://docs.godotengine.org/en/4.7/tutorials/physics/collision_shapes_3d.html)

Represent the sofa frame as one body initially, not a loose collection of unrelated arm and cushion bodies. A mattress can be another rigid object if useful; soft-body mattresses, fabric simulation, and breakable furniture are later scope. Moving a bed is achievable without simulating its springs.

### Containers and cargo

Start with one open crate holding several loose items. Carry slowly, stop, turn, tilt, and drop it. Contents should be contained by meaningful geometry and contact. If transport stabilization is necessary, make its conditions explicit and preserve release when tilted or opened. Do not silently attach everything touching a shelf to its parent.

Truck cargo is a separate integration milestone. The truck currently uses character-body driving and a coarse collider, so adding loose objects to the visible cargo bed is not enough. Provide a physically accessible bed volume, test acceleration and braking, and introduce explicit tie-downs for secured loads. Unsecured cargo and tied-down cargo need distinguishable behavior and saved state.

### Persistence is part of customization

A player-created room must survive quitting. This should be built before broad prop expansion. Teardown's developer describes reliable, quick world restoration as necessary to support experimentation. Our simpler rigid-object world still needs the same trust. [Quicksave development article](https://blog.voxagon.se/2020/11/18/teardown-quicksave.html)

Proposed save schema: stable object ID, type, transform, relevant velocities/sleep state, light state, container or attachment relations, and articulation state. Add versioning and migration. Restore relations only after all referenced objects exist, then initialize physics without overlapping defaults or duplicate stock. Record removed objects so deterministic scene generation does not respawn them.

If an object falls out of the map, recover it to its latest valid safe location, with a visible recovery notice when appropriate. The current original-spawn fallback would undo deliberate rearrangement. Do not silently reset an entire room to recover one item. Saving while carrying needs an explicit policy, such as a validated nearby release position; never serialize a camera-relative held pose into a wall.

## Audit of the current project

This table reports code inspection, not a new runtime validation. Paths are relative to the repository.

| Area | Current evidence | Consequence for implementation |
| --- | --- | --- |
| Flashlight | `scripts/player.gd` creates one shadowed spotlight offset from the camera, range 18, angle 30 | Existing foundation; physical set-down behavior and adjustable aim/focus require extension |
| Headlights | `scripts/kei_truck.gd` creates two shadowed spotlights, range 38, angle 32 | Already spatially separate; validate occlusion, road coverage, and useful parked illumination |
| Shelf stock | `scripts/pickup_item.gd` creates tins/packets with different masses, collisions, CCD, and impact audio; README records 96 products | Reuse interaction concepts but broaden the object model |
| Held motion | Held items have gravity disabled and receive capped velocity updates in `_integrate_forces`; the controller does not scale its hold response by mass | It is collision-aware, but heavy furniture would inherit weightless carrying without redesign |
| Selection/placement | `scripts/carry_controller.gd` handles only `PickupItem`, one shape, upright placement, and 45-degree yaw steps | Generalize capabilities, compound collision checks, and arbitrary rotation; translational sweep does not establish rotational clearance |
| Player collisions | Held objects temporarily exclude the player; release restores contact after a timer | Evaluate a dedicated handling proxy or clearance method for furniture |
| Furniture | Sofa/chair pieces in `scripts/station.gd` and bed/table/stool pieces in `scripts/hills.gd` are generated as fixed scenery | Rebuild as coherent movable assemblies rather than toggling physics independently on every visual part |
| Room lighting | `scripts/station.gd` combines ambient illumination, fog, moon, and local lights | Audit light leakage and overlap with movable furnishings; no performance guarantee follows from visual simplicity |
| Presentation | `project.godot` uses 640×360 GL Compatibility; `shaders/retro.gdshader` adds dithering and vignette | Judge evidence readability after the final image treatment |
| Persistence | README explicitly says object arrangements and vehicle position reset; pickup bodies recover below-map objects to original transforms | Add persistent object identity and safe recovery before promising lasting customization |
| Physics backend | `project.godot` has no explicit 3D backend selection | Record the actual runtime backend rather than inferring it from an old feature tag |

Godot's versioned documentation describes built-in Jolt and notes differences in supported joint properties. If comparing backends, use the same furniture, mass ratios, timestep, and interaction scenarios. A backend change alone will not fix collider design, carrying logic, or invalid placement. [Jolt guidance](https://docs.godotengine.org/en/4.7/tutorials/physics/using_jolt_physics.html)

## The next playable experiment

Use the existing shop/backroom and home rather than expanding the map. Include a chair, table, sofa, bed, small shelving unit, open crate, approximately a dozen representative loose objects, one physical flashlight, one portable lamp, and the parked truck's lights. The bed/home and sofa/backroom can be separate test locations; they need not all fit in one room.

An original 10–15 minute scenario: investigate a failed light or strange sound, establish temporary illumination, move an obstruction, find and inspect an object, then organize a useful working area. Quit and return to find that arrangement intact. Include quiet time with no threat or battery pressure so furnishing can be evaluated on its own merits.

| Stage | Deliverable | Exit condition |
| --- | --- | --- |
| 1. Shared interaction foundation | General physical prop definition, chair and crate, free rotation, supported placement, persistent IDs | Player can move and place these through real openings without clipping or unstable release |
| 2. Light and object experiment | Placeable flashlight/work light, moving blockers, headlight test position, one inspectable object | Moving either a light or obstruction changes both the visible result and discovery behavior coherently |
| 3. Heavy furnishings and saves | Sofa, bed, shelf, deliberate drag/tilt/lift behavior, save/load and recovery | A customized room survives reload; heavy pieces remain usable without behaving like packets |
| 4. Density and transport | Representative dense shop, open containers, cargo-bed experiment, profiling | Acceptable stability and frame pacing under a recorded workload |
| 5. Investigation content | Several tasks with alternate light/physical solutions | Testers discover useful actions without memorizing a single scripted sequence |

Keep persistence represented from stage 1; stage 3 is its complete end-to-end validation. Signals, economy, elaborate power networks, destruction, and survival meters should wait until these stages demonstrate enjoyable interaction.

## Acceptance tests and performance evidence

These are proposed checks, not completed tests or promised performance figures.

| Test | What should happen |
| --- | --- |
| Move a box between emitter and wall | Direct illumination and the box's shadow move consistently; no clue activates through the blocker |
| Move a chair across the beam | Visible gaps transmit light; a tabletop blocks it; shadow behavior follows orientation |
| Put the flashlight down, then move furniture | Light continues from the placed emitter and the player can use both hands conceptually |
| Rotate a long object in a doorway | Collision stops invalid motion throughout rotation, including between sampled orientations |
| Drag and tilt the sofa/bed | Contact, inertia, and control are understandable; no uncontrolled launch or floor penetration |
| Stack tins; load and tilt a crate | Items settle, respond to contact, and leave the container when its geometry permits |
| Repeatedly use and reload a customized room | No duplicates, unexplained drift, reset stock, missing contents, or changed light state |
| Observe without interaction for ten minutes | Resting arrangements remain stable; meaningful external contact wakes the relevant bodies |
| Inspect at final render settings | Evidence remains readable with darkness, dithering, and vignette; UI does not reveal hidden evidence through walls |
| Compare equivalent light sources | Discovery accepts the portable light, room light, or truck when each supplies sufficient relevant illumination |

Proposed performance target: evaluate sustained 30 FPS on the documented UHD 620 machine first, with 60 FPS as a separate measured target. Record hardware, build, backend, physics tick rate, resolution, active bodies, contact load, and overlapping shadowed lights. Capture frame-time percentiles and CPU physics/GPU rendering costs where profiling permits, not just average FPS.

Use a workload matrix: current 96 shelf items plus furniture; a denser 250-object arrangement; and a deliberately overloaded 500-object stress scene. Test most objects asleep, a small manipulated group, and a mass wake-up. These counts are experimental workloads, not established capacity or reasons to cap the eventual world. Keep the fixed physics tick stable while render rate varies. Investigate simulation backlog before raising simulation frequency.

Let settled objects sleep and use locality to reduce ongoing work. Distant object suspension must preserve positions and relationships and must not delete evidence or cargo. Reduce decorative light effects before compromising the core shadow relationship of a nearby investigation. Quality settings must preserve puzzle solutions.

## Focused hands-on research still to do

For each reference session, record version, settings, platform, control scheme, and whether a finding was directly observed. Capture a short repeatable sequence rather than judging an edited trailer.

1. **My Summer Car:** compare handheld illumination with parked headlights; handle and transport a small and large prop. Record origin, reach, collisions, and control steps.
2. **Voices of the Void:** place a light, arrange furniture, manipulate a loaded container, use precision placement, save, and reload. Inspect occlusion and object stability in the exact build available.
3. **Amnesia:** carry, rotate, and gently place a chair; pull a drawer; operate a door from awkward angles. Count failed interactions and note assistance.
4. **The Bunker:** observe how flashlight operation, sound, and pressure affect willingness to inspect. Separate useful consequences from pressure inappropriate for furnishing.
5. **The Long Drive / Pacific Drive:** examine cargo preparation and returning-home routines, distinguishing simulated objects from inventory or attachment abstractions.

Useful measurements include time to place five objects, accidental drops, blocked grabs, visible collision failures, ease of fitting a chair through a door, and whether players voluntarily improve their room. Ask testers what they expect each furnishing to do before showing controls. Successful play means they can form and execute a physical plan, and want to keep the result.

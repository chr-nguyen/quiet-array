# Laurel Hollow area plan

The area should feel like a working rural road that happens to contain the player's destinations. The terrain, creek and property access give it a reason to exist. Keep the sparse, clean-but-inexpensive character of the station and container home.

## Implemented layout

- Route 09 runs from the western tunnel past the gas station, then bends into Laurel Hollow. The former straight eastern stub has been removed.
- The through road follows the hillside past the house, rather than ending in its yard. Its centerline is about 24 metres west of the house.
- A roughly 30-metre gravel driveway branches off the street and reaches a modest turning apron and the garage. The house remains on its existing level bench; its side stairs and front upstairs window are retained.
- Beyond the driveway, the road climbs slightly around the shoulder of the hill, then descends to the covered bridge over Laurel Creek. Town lies beyond the far bank, outside the current playable route.
- The bridge has no closure gate or invisible collision wall. Approaching its deck gradually slows the truck to a standstill and displays **“I don't want to go into town”**. The player can reverse or turn away. Walking also respects the current town boundary. The western tunnel still has its existing closure gate.

See [the area schematic](area-plan.svg). Solid shapes show the road layout; numbered circles locate the four roadside landmarks now in the game. The schematic simplifies the curves and is not a survey.

```mermaid
flowchart LR
    Tunnel[Closed ridge tunnel] --- Station[Gas station / Route 09]
    Station --- Bend[Hillside road]
    Bend --- Junction[House driveway junction]
    Junction --- Ridge[Road continues around hill]
    Ridge --- Bridge[Covered bridge over Laurel Creek]
    Bridge -. Character declines travel .-> Town[Town / future area]
    Junction -- Short gravel driveway --> House[Container home / garage]
```

## Make the landscape explain the road

1. **Follow the hillside.** Keep the road on a gently graded shelf, with a cut bank on the uphill side and an embankment on the downhill side. Use a few retaining walls at genuine pinch points, rather than putting walls along every edge.
2. **Show where water goes.** A shallow ditch belongs on the uphill side. Put a culvert under the house driveway, and let its outlet drain toward the creek. Damp stones, ferns and slightly darker soil belong in that drainage line, not randomly across the map.
3. **Separate public road and private yard.** Use a mailbox and house number at the driveway mouth, gravel feathering into the asphalt, a small mown area near the house, and an irregular woodland edge behind it. Avoid a perfectly rectangular clearing or oversized parking lot.
4. **Make the bridge a natural pinch point.** Keep the approach readable around the last bend, with a small turning opportunity before the refusal zone. Use normal bridge/creek identification and approach reflectors. Do not label the town route “closed”: the character is choosing not to go.
5. **Preserve quiet stretches.** Put recognisable destinations at separated points along the road. Between them, vary trees, rock faces, drainage and sightlines instead of adding another building every few seconds.

## Roadside additions now implemented

- A shallow stone-lined ditch follows the uphill side near the house. Concrete culvert mouths sit either side of the driveway, with a mailbox and reflective house number 12 beside the entrance.
- Utility poles follow the west side of the road from the station. Sagging spans connect to a service mast and meter on the house; a utility cabinet and neatly stacked firewood sit clear of the garage and side stairs.
- Sparse shoulder reflectors, bend chevrons, asphalt repairs and the existing bridge approach rails give the road a maintained rural character.
- **Marker 1 — Laurel Ridge turnout:** a broad gravel pull-off beyond the house, with a bench and a short timber rail along its exposed edge. Its access is graded into the hillside and clear of trees.
- **Marker 2 — Creek access:** a gravel stopping area before the bridge, with a pack-it-out notice and a narrow walking path descending to a riverside bench. The truck can stop here without entering the town refusal zone.
- **Marker 3 — Forestry spur:** an earlier dirt branch leads to a modest yellow forestry gate. The gate blocks only the spur; the public road stays open.
- **Marker 4 — Pump shed:** a compact utility shed behind the house gives the property a practical water-service landmark without another occupied building.
- Fog density has increased from 0.009 to 0.012. Near-road markers and the truck headlights remain the main driving cues, while the woodland and far hills fade into heavier haze.

The additions use simple procedural geometry to match the existing art direction. Roadside access is graded before terrain and vegetation are generated, so trees do not grow through the pull-offs or path. Driving checks cover entry and reversing at each vehicle spur; walking checks cover the creek path in both directions. Existing checks still cover the house approach, side stairs, bridge refusal and tunnel closure.

## Future landscape work

Keep quiet stretches between these destinations. Future passes can add more varied woodland clusters and locally exposed rock, then introduce story landmarks only when gameplay calls for them. A cemetery or farm ruin is not part of this build.

Placements and dimensions are game-layout choices, not engineering specifications. The map compresses travel distances to keep the prototype convenient to explore.

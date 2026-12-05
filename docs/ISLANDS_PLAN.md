# Islands Plan

Whisker Isles is one open sea. Home Meadow sits in the middle and eight islands
ring it, each 240 to 330 m away: 20 to 35 seconds on a dolphin. Every island
uses the same recipe, so a new one is mostly a row in `tools/make_islands.py`
plus a landmark script.

![The sea](images/islands_map.png)

| | | |
|---|---|---|
| ![Beach Bay](images/isle_beach_bay.png) Beach Bay | ![Mushroom Forest](images/isle_mushroom_forest.png) Mushroom Forest | ![Candy Clouds](images/isle_candy_clouds.png) Candy Clouds |
| ![Snowy Peaks](images/isle_snowy_peaks.png) Snowy Peaks | ![Wizard's Tower](images/isle_wizards_tower.png) Wizard's Tower | ![Fairy Ballet Isle](images/isle_fairy_ballet.png) Fairy Ballet Isle |
| ![Jungle Forest](images/isle_jungle_forest.png) Jungle Forest | ![Sky Castle](images/isle_sky_castle.png) Sky Castle | ![Outfits](images/outfit_pirate.png) Outfits |

## The recipe (every island)

| Piece | What it is | Code |
|---|---|---|
| Ground | `IslandTerrain` + an `IslandProfile` (size, hills, colours, flat spots, a dirt path from the beach) | `world/island/` |
| Landmark | A tall shape the climb spirals round: sandcastle, toadstool, cake, mountain, tower... | `world/landmarks/*.gd` |
| Main climb | A `ClimbPath` in the island's **look** with a treasure chest at the top and 2 balloon side branches | `world/climb/` |
| Mini climbs | Two `Pillar` landmarks (palm, sea stack, lollipop, ice column...) with a Golden Yarn Ball on top | `pillar.gd` |
| Decor | `MeadowDecor` with the island's `kind`: palms, mushrooms, lollipops, pines, crystals, cloud trees | `meadow_decor.gd` |
| Arrival | A lighthouse to steer by, a landing beach facing the hub, and a cannon | `lighthouse.gd`, `cannon.gd` |
| Friend | A local kitten in a matching outfit who meows back | `npc_kitten.gd` |
| Fun | Two or three signature activities (slides, trampolines, swings, portals, a stage, a zip line) | `world/activities/` |

**5 Golden Yarn Balls per island:** the chest, 2 side branches and 2 mini climbs.
**Every treasure chest also holds an outfit item.**

## Getting around

- **Dolphin.** Once the hub chest is open, walking into deep water makes a dolphin
  pop up under her:
  - Stick to steer.
  - Tap jump to leap, hold it to zoom.
  - Swim into the shallows to hop off onto any beach.
  - The action button hops her onto a dock.
- **Lighthouses.** Every island has one, so a kid at sea can always see where to swim.
- **Cannons.** Every beach (and the hub) has one, the quick way back to islands she has found.
  - Hop in, push the stick left or right to swing round to an island (the camera looks at it), jump to fire.
  - The **Sky Castle** only appears once she has **20 Golden Yarn Balls**.
- **Streaming.** `IslandStreamer` swaps each far-away silhouette for the real island scene when she comes within 200 m, and back again beyond 290 m.

## The islands

| # | Island | Landmark and look | Signature fun | Friend (outfit) | Chest reward |
|---|---|---|---|---|---|
| 1 | **Beach Bay** | Giant tiered sandcastle. Sandstone ledges, striped beach-umbrella bouncers, surfboard rides, beach-ball balloons | Water slide, beach trampoline, beach ball | Pebble (sunglasses, sun hat) | Sea Turtle ride |
| 2 | **Mushroom Forest** | Enormous spotted toadstool; the deck is its frilly ring under the cap. Glowing shelf fungi, purple bounce caps, lily-leaf rides | Giant bouncy mushroom caps, vine swings | Mint (flower crown) | Wall climb |
| 3 | **Candy Clouds** | Layer-cake tower with frosting drips, sprinkles and candles. Cookie ledges, candy-cane beams, gumdrop bouncers, cloud rides | Rainbow spiral slide, jelly trampoline, candy roundabout | Choco (party hat) | Pounce dash |
| 4 | **Snowy Peaks** | Rocky snow-capped mountain with a lookout ring by the summit. Ice ledges, snowy logs, ice-floe rides | Sledge run, cocoa campfire | Powder (beanie, scarf) | Leaf glide |
| 5 | **Wizard's Tower** | Five-floor stone tower: **the obby** (below) | Magic portals, pick-one-of-three chests | Merlin (wizard hat, glasses) | Wizard outfit |
| 6 | **Fairy Ballet Isle** | Giant music box in pink, lilac and gold with heart windows; Prima the ballerina kitten twirls on top. Rose-petal pads, tutu-flower bouncers | Dance stage (pirouette + music-box tune), carousel, swings | Prima (tiara, tutu) | Fairy flutter |
| 7 | **Jungle Forest** | Stepped jungle temple swallowed by vines, with a giant tree growing from the top shrine. Big leaves, vine-wrapped logs, jungle-flower bouncers, bamboo balconies | Zip line from the temple to the beach, vine swings, flower trampoline | Mango (bandana, lei) | Vine swing |
| 8 | **Sky Castle** (finale) | White-and-gold keep on a floating rock 70 m up. Cloud pads, golden beams, cloud bouncers. The hardest climb (up to 84% comfort). On top: **Kittycorn's garden** under a rainbow | Cloud trampoline, rainbow slide, Kittycorn's magic heart | Aurum (crown, cape), Kittycorn | Golden crown |

Falling off the Sky Castle sparkles her back onto the island, not into the sea.

## Wizard's Tower: the obby

The tower is **climbed on the inside**. It's a wide, hollow stone tower (30 m across, 35 m to the top balcony). She walks in through the front door. The climb works its way up round the inner wall, but it isn't just a spiral:

- it weaves in and out, with platforms floating free toward the middle;
- on most floors it hops straight across the tower, past the wizard, or crosses on a glass bridge;
- it climbs ladders to high ledges;
- it can turn back the other way after a crossing.

- **Merlin the Wizard** (`TowerWizard`) floats in the open middle on a glowing rune disc, a little ahead of her and facing her.
  - The tower starts empty. When she walks in, he waves his staff and the first floor's platforms pop into being, one after another.
  - When she reaches a floor's lantern balcony, he conjures the next floor.
  - Tap the rune circle on the ground floor (the spell-book button) and he rolls a **brand-new tower**.
  - He also rolls a new one by himself once she has opened the chests and come back down.
- **A fresh tower every visit, too.** It also re-rolls each time the island loads (`ClimbPath.regenerate_on_load`). There's no timer: it never changes under her mid-climb.
- **Five floors**, each with its own look on the inner wall:
  1. Library (bookshelves, spell-book pads)
  2. Potion Lab (shelves of glowing bottles, cork pads)
  3. Crystal Cave (crystal clusters, crystal pads)
  4. Star Room (night-blue wall with stars and a moon, star pads)
  5. Clock Room (brass gears and a clock face, gear pads)
- **Each floor draws its own random mix** of platform types: plain pads plus four others. Inside the tower, every floor always has laser gates (sometimes two in a row) plus spikes or a laser sweeper. Most floors also get a glass bridge and/or ladders.

  | Type | What it does |
  |---|---|
  | Pad | Steady ledge |
  | Branch | Beam out from the wall |
  | Bouncer | Launches her high |
  | Leaf | A flying carpet that carries her across a gap |
  | Spinner | Turns slowly, carrying her round |
  | Crumble | Shakes, falls, comes back |
  | Blink | Vanishes for a moment |
  | Lift | Rises and sinks |
  | Pendulum | Swings |
  | Orbit | Circles a point |
  | **Block** | Small floating block (books, crates, crystal, star or brass): hop block to block |
  | **Spikes** | Spikes pop up on a beat. They wiggle and click first, so she knows to move |
  | **Laser sweeper** | A wide disc with a laser arm sweeping round: hop over the beam, or stand on the hub in the middle. Higher up, some have two arms, opposite each other |
  | **Treadmill** | A magic carpet belt that carries her back to a soft bumper: keep running to cross |
  | **Laser gate** | A laser fence across a jump. It switches off, flickers, switches on: jump through while it's off. Or a **swinging** one: a single orange beam sweeps side to side across the jump, so go while it's over at one side |
  | **Glass bridge** | A long see-through walkway across the tower, wall to wall, rising gently. Glowing red hurdle bars stand across it: hop over them. On some bridges the bars are orange and slide to and fro together |
  | **Ladder** | A lattice truss up to a ledge 3 to 4 m higher. Walk into the foot and she climbs by herself; jump lets go |

- **Obstacles are gentle.** Touching spikes or a laser makes a fizzy zap and sparkles her back to the platform she jumped from (a hurdle sends her back to the start of its bridge). She never loses more than a hop or one bridge. Obstacles always come after steady footing (so she can wait and watch), and steady footing follows them.
- **A lantern balcony starts every floor**, so a fall only ever drops one floor.
- **Every layout is fair.** Jumps are measured against the kitten's real reach. Moving platforms get shorter gaps and extra headroom. The test bot climbs random towers with real physics (100 seeds in a row), waiting for gates, timing spikes, hopping sweeper arms and hurdles, and climbing ladders.
- **How many towers?** Each floor picks one of 671 mixes of platform types, with or without a bridge and ladders (2,684 in all). Five floors give over 10^17 combinations. On top of that the spacing, heights and drift from the wall are random. In practice there are 100,000 different towers (one per seed).
- **At the top: pick one of three chests** on the balcony under a starry ceiling.
  - The one she walks into bursts open with an outfit item.
  - The other two pop open to show what she missed.
  - The first pick also gives the tower's Golden Yarn.
  - A magic portal further round the balcony takes her back down to the front door. Climb again for another pick, on a new tower.
- Coins on the tower don't save, so they're there to collect again on every new layout.

## Outfits (334 items)

| Slot | Items |
|---|---|
| Hats (70) | Beanie, cap, party hat, beret, bow, flower crown, top hat, chef hat, cowboy hat, sun hat, pirate hat, wizard hat, witch hat, crown, tiara, bunny ears, antlers, halo, propeller cap, viking helmet, headphones, Santa hat |
| Face (22) | Round, star and heart glasses, sunglasses, monocle, **pirate eye patch**, goggles, hero mask |
| Neck (24) | Scarf, bow tie, bell collar, bandana, pearl necklace, fancy ruff, flower lei |
| Back (25) | Fairy, angel, bat and butterfly wings, cape, backpack, tutu, toy jetpack, turtle shell |
| Coats (7) | Galaxy, Rainbow, Golden, Glow, Candy, Snowflake, Magic Sparkle |

- Each shape comes in 1 to 5 colourways.
- Items are Common, Rare, Epic or Legendary; rarer ones turn up less often.
- They're built from shapes in `OutfitBuilder` and attached to the kitten's head, neck and chest bones, so they follow every animation and fit every breed.

**Ways to win them:**

- every treasure chest
- the Wizard's Tower three-chest pick
- the **capsule machine** in the park (25 fish coins for a surprise capsule)

**Wearing them:** the **wardrobe** in the cottage opens a big-icon screen with five tabs, and the camera turns to look at her while she tries things on.

## Status and next steps

**Built** (playable greybox, tested by bots):

- all eight islands, their climbs and mini climbs
- dolphin travel and cannons
- the tower obby
- outfits, the capsule machine and the wardrobe

**Next:**

1. **Abilities from the chests.** Leaf glide (jump, then tap jump again in the air and hold; a long drop opens it by itself), pounce dash, flutter (a double jump), wall climb on vines, vine swing. The flags are already set when each chest opens.
2. **Ride skins.** Sea Turtle, Orca, Seahorse and the gemstone dolphins, picked at the dock.
3. **Secrets per island.** Hidden kittens to rescue with badge pop-ups, plus one secret costume per island.
4. **Sea fun.** Coin trails and bubble rings between islands, sandbanks.
5. **Art pass per island**, and a Tab S9 performance check with two islands loaded.
6. **Cat School & Teacher NPC mini-games.** Add a Cat School with a Teacher Cat NPC hosting warped-arena school mini-games like Stop/Go (Red Light, Green Light) — see `GAME_DESIGN_PLAN.md` (Part 3).

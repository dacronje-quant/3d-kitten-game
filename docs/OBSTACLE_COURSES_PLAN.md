# Whisker Isles — Fall Guys-Style Island Obstacle Courses Plan ("Paw Prix")

> **Status: Design Finalized** — All gameplay, entry, movement, survival, AI, and reward decisions are locked in and mapped directly to the existing Godot 4 codebase.

---

## 1. Locked-In Design Summary

| Decision | Final Spec |
|---|---|
| **Format Mix** | **6 Finish-Line Obstacle Runs** (Home Meadow, Beach Bay, Mushroom Forest, Candy Clouds, Jungle Forest, Sky Castle) + **3 Pure Survival / Points Rounds**: **Wizard's Tower** (5-Layer *Hex-A-Gone* Survival), **Snowy Peaks** (*Ski Fall* Ring-Scoring Points), and **Fairy Ballet Isle** (*Music-Box Jump Showdown* Survival). |
| **Round Structure** | Single-event run at each island's gate, **plus** an optional **3-Round Whisker Cup** playlist at Home Meadow (2 obstacle/points rounds -> Sky Castle Crown Finale). |
| **Island Entry** | A themed **Start Arch Landmark** near each island's arrival path with AI rivals warming up -> step onto the checkered mat -> tap **Action** (`Icon.TROPHY`) -> 1-tap **Storybook Race Card** -> themed launch warp to the floating Sky Arena. |
| **Hub Quick-Play** | Visiting an island (`visited_<island_id>`) unlocks its individual event on **Home Meadow's Paw Prix Board** for instant replay and Whisker Cup play, while still rewarding island discovery first. |
| **Movement & Controls** | **Pure base movement only** (run + jump) during events. Island unlock powers (`Pounce Dash`, `Fairy Flutter`, `Leaf Glide` in [`world/player/kitten_player.gd`](../world/player/kitten_player.gd)) are temporarily paused so controls stay simple and fair for young players. |
| **Survival Falls** | **Instant placement finish**: falling off Layer 5 (Hex-A-Gone) or off the stage (Jump Showdown), outlasting all 7 AI cats, or reaching the timer immediately locks in your survival rank (`1st–8th`) and goes straight to the joyful 3-step Podium (zero waiting, no Game Over). |
| **Difficulty & Knockback** | **Playful & Balanced**: soft foam *boing!* knockbacks with quick recovery; 7 AI cats split into **2 contenders + 3 mid-pack + 2 goofy cats** with gentle rubber-banding (`Game.is_easy_mode()` softens hazards & AI speeds further). |
| **Rewards** | Coins + XP on every finish; Gold/Silver/Bronze Medal + Island Race Badge + curated themed [`OutfitCatalog`](../world/outfits/outfit_catalog.gd) item on first Top-3 finish; **Gold Crown lights up on the island's Start Arch** on 1st place. Existing 5 Golden Yarn Balls per island stay untouched. |

---

## 2. Entry Flow & Island Placement Plan

### Unified Entry Architecture (Zero Reading Needed)
Every island uses one unmistakable visual language dressed in its own biome theme:
- **Tall Themed Start Arch** with fluttering checkered pennants, a floating trophy beacon visible from the beach, and a **Gold Crown topper** that lights up once you win 1st place there.
- **Glowing Checkered Launch Mat** (`Interactable` with a new `Icon.TROPHY` in [`world/activities/interactable.gd`](../world/activities/interactable.gd)).
- **2–3 AI Rival Kittens** visibly hopping, stretching, and waving beside the arch.
- **1-Tap Storybook Race Card** (same storybook-glass pattern as [`world/school/teacher_npc.gd`](../world/school/teacher_npc.gd)): shows course illustration, format pill (*Obstacle Run* / *Survival* / *Points*), best medal & record, reward preview, and a big **"GO!"** button.
- **Floating Sky Arena (`RaceArena`)**: Spawns on demand directly above the island (`y = 220m`, or `y = 260m` over Sky Castle's `lift = 70m`), pinning the island in [`IslandStreamer.pinned`](../world/islands/island_streamer.gd) so the island and ocean stay visible far below with zero streaming churn, mirroring [`SchoolArena`](../world/school/school_arena.gd).

```mermaid
flowchart LR
    A["Explore Island"] --> B["Spot Themed Start Arch\n+ AI Rivals Warming Up"]
    B --> C["Step on Checkered Mat\n& Tap Trophy Action"]
    C --> D["1-Tap Storybook Card\n(Medal, Reward, GO!)"]
    D --> E["Themed Launch Warp\nto Sky Arena Above Island"]
    E --> F["Event vs 7 AI Cats\n(Run / Survival / Points)"]
    F --> G["3-Step Podium Celebration\n(Coins, Medal, Badge, Outfit)"]
    G --> H{"Play Again or Return?"}
    H -->|"Play Again"| F
    H -->|"Next Round (Cup Mode)"| E
    H -->|"Back to Island"| A
```

### Per-Island Entry Placement (Conflict-Free With [`tools/make_islands.py`](../tools/make_islands.py))
Every outer island places `Landing` at `d_ang`, `Cannon` at `d_ang + 9°`, `Lighthouse` at `d_ang + 48°`, `MiniA/B` at `+115° / -120°`, and activities at `±30°–75°`. Placing each Start Arch on a flattened mini-plaza at **`d_ang - 16°` to `-22°` (`0.62R–0.70R`)** puts it right in the forward sightline on arrival while staying completely clear of existing props.

| Island | Entry Structure & Theme | Placement | Launch Transition |
|---|---|---|---|
| **Home Meadow** | **Paw Prix Pavilion** — Wood-and-clover arch + Grand Prix Board (Single Events + 3-Round Whisker Cup) | Grassy plaza between Play Park & Dock (~`(6, 3, 18)`) | Swirling clover & golden leaf updraft |
| **Beach Bay** | **Boardwalk Lifeguard Arch** — Striped beach poles, surfboards & checkered pennants | Beach left of arrival path (`d_ang - 20°`, `0.68R`) | Giant iridescent **Bubble Lift** |
| **Mushroom Forest** | **Glowing Toadstool Gate** — Twin spotted toadstools arching over a spring cap | Mossy clearing off arrival trail (`d_ang - 18°`, `0.66R`) | **Mega Bounce-Cap** spring in purple spores |
| **Candy Clouds** | **Candy-Cane Start Arch** — Peppermint pillars, icing banner & sprinkle cannon | Frosting terrace left of landing (`d_ang - 16°`, `0.68R`) | **Frosting Pop-Cannon** with confetti sprinkles |
| **Snowy Peaks** | **Alpine Ski-Gate Arch** — Timber ski banners, snow flags & cocoa lanterns | Snow shelf left of arrival path (`d_ang - 18°`, `0.70R`) | **Sparkling Snow-Swirl** ski-lift updraft |
| **Wizard's Tower** | **Runic Star-Archway** — Floating carved rune ring outside the Tower front door | Courtyard left of tower entrance (`d_ang - 22°`, `0.62R`) | **Swirling Arcane Portal** |
| **Fairy Ballet Isle** | **Gilded Ribbon Stage-Arch** — Pink-and-gold music-box arch & twirling pad | Rose-petal lawn left of landing (`d_ang - 16°`, `0.68R`) | **Starlight Pirouette** musical swirl |
| **Jungle Forest** | **Vine-Wrapped Temple Gate** — Carved mossy stone arch & giant spring leaf | Jungle clearing left of landing (`d_ang - 20°`, `0.66R`) | **Giant Leaf Sling** catapult |
| **Sky Castle** | **Royal Golden Cloud-Gate** — White marble & gold pillars with rainbow beam | Cloud plaza left of arrival deck (`d_ang - 20°`, `0.62R`) | **Rainbow Star-Beam** up to `y = 260m` |

---

## 3. All 9 Island Events (Detailed Breakdown)

### A. The 6 Finish-Line Obstacle Runs (35–60s each, 4 Zones + Checkpoint Arches)

#### 1. Home Meadow — **"Acorn Dash"** *(Starter Classic Run)*
- **Inspiration**: *Hit Parade* + *Door Dash* | **Star Rivals**: Mochi & Biscuit
- **Zones**:
  1. **Picnic Door Dash**: 3 rows of picket-fence cat doors — push through breakaway paper-ribbon doors while solid ones give a soft rubbery *boing!*.
  2. **Daisy Turntables**: 3 linked spinning wooden meadow discs studded with plush yarn-ball bumpers.
  3. **Acorn Roll Lawn**: Wide uphill grass slope with oversized acorns rolling downhill between clover speed-boost lanes.
  4. **Play-Park Sprint**: Twin park trampolines bouncing up to the oak-leaf checkered finish ribbon!
- **Top-3 First-Win Reward**: `sneakers_cherry` (**Cherry Paw Sneakers**) + *"Meadow Sprinter"* badge.

#### 2. Beach Bay — **"Tidepool Tumble"** *(Splashy Water-Park Run)*
- **Inspiration**: *Lily Leapers* + *Dizzy Heights* | **Star Rival**: **Pebble**
- **Zones**:
  1. **Umbrella Bounce Reef**: Wide lanes of striped beach-umbrella trampolines over turquoise splash pads (center bullseye = bigger forward bounce!).
  2. **Surf-Belt Sweepers**: Alternating water conveyor belts with slow-spinning foam pool-noodle sweeper bars to hop over.
  3. **Sandcastle Beach-Ball Ramp**: Wide sandy ramp where oversized beach balls bounce downhill past sandstone cover pillars.
  4. **Tidal Slip-n-Slide**: High-speed downhill water chute with glowing sea-star speed rings launching straight into the shell-and-ribbon finish!
- **Top-3 First-Win Reward**: `shark_fin_ocean` (**Ocean Shark Fin**) + *"Wave Runner"* badge.

#### 3. Mushroom Forest — **"Toadstool Bounce-Off"** *(Bouncy & Tip-Toe Run)*
- **Inspiration**: *Lily Leapers* + *Tip Toe* | **Star Rival**: **Mint**
- **Zones**:
  1. **Spore-Cap Canyon**: Staggered rows of giant spotted bounce caps chaining high arcs across glowing moss valleys.
  2. **Glow-Tip-Toe Bog**: A *Tip Toe* grid of glowing moss-cap tiles — real tiles light bright cyan when stepped on, fake caps wiggle and poof into purple sparkles as the 8-cat pack crowds forward together!
  3. **Lantern Vine Bridge**: Wide bark walkway with swinging soft mushroom-lantern pendulums and rhythmic spore-geyser lifts.
  4. **Mega-Cap Climb**: Final 3-tier bounce-cap ascent to the glowing fairy-ring finish arch!
- **Top-3 First-Win Reward**: `mushroom_hat_lavender` (**Lavender Toadstool Hat**) + *"Spore Hopper"* badge.

#### 4. Candy Clouds — **"Sugar Rush Speedway"** *(Pinball & Gate-Crash Run)*
- **Inspiration**: *Gate Crash* + *Fruit Chute* | **Star Rival**: **Choco**
- **Zones**:
  1. **Wafer Gate Crash**: Giant chocolate-wafer walls sliding smoothly up and down across a pink frosting highway.
  2. **Gumdrop Pinball Plinko**: Sloped jelly runway studded with bouncy gumdrop bumpers that *boing!* cats sideways with squeaks + twin cotton-candy side lanes.
  3. **Frosted Donut Wheels**: Counter-rotating frosted donuts with peppermint candy-cane jump hurdles.
  4. **Sprinkle Boost Chute**: Forward rainbow conveyor sprint dodging bouncing marshmallow puffs into the birthday-cake finish arch!
- **Top-3 First-Win Reward**: `roller_skates_rainbow` (**Rainbow Roller Skates**) + *"Sugar Zoomer"* badge.

#### 5. Jungle Forest — **"Temple Vine Scramble"** *(Split-Path Ruins & Boulder Run)*
- **Inspiration**: *Treetop Tumble* + *Knight Fever* | **Star Rival**: **Mango**
- **Zones**:
  1. **Bamboo Log Rollers**: Rotating horizontal bamboo logs over shallow turquoise splash pools — balance across or hop log-to-log.
  2. **Split Canopy vs. Ruins**:
     - *High Canopy Route*: Giant jungle-flower trampolines -> treetop leaf bridges (faster risk/reward).
     - *Lower Temple Route*: Wide mossy stone corridor with swinging padded tiki-log pendulums (wider & steadier).
  3. **Rolling Boulder Stairs**: Stepped temple staircase with mossy stone spheres rolling down marked grooves + side safe alcoves.
  4. **Vine Zip-Finish**: Short auto-zipline vine (reusing [`world/activities/slide.gd`](../world/activities/slide.gd) zipline logic) or bamboo-drum sprint into the Golden Idol Finish Arch!
- **Top-3 First-Win Reward**: `butterfly_wings_sunny` (**Sunny Butterfly Wings**) + *"Jungle Champion"* badge.

#### 6. Sky Castle (Finale) — **"Crown of the Clouds"** *(All-Star Fall Mountain Finale)*
- **Inspiration**: *Fall Mountain* + *Party Promenade* (unlocks with Sky Castle at 20 Golden Yarn) | **Star Rival**: **Aurum** + island all-stars
- **Zones**:
  1. **Rainbow Gate & Windway**: Parallel rainbow speed-conveyors with golden Gate-Crash walls and gentle cloud-fan crosswinds.
  2. **Celestial Pinball Ascent**: Upward cloud trampolines, golden star-bumpers, and spinning sun-dial turntables.
  3. **Star-Staircase Ascent**: Grand white-marble staircase with rolling golden star-spheres and shimmering cloud-hex stepping bridges!
  4. **Grab the Crown Finale**: Final royal cloud bounce pad launching you up to touch the bobbing, floating **Golden Crown** above the ribbon for grand fireworks!
- **Top-3 First-Win Reward**: `rainbow_cloud_rainbow` (**Rainbow Cloud**) + *"Grand Whisker Champion"* badge.

---

### B. The 3 Pure Survival & Points Rounds

#### 7. Snowy Peaks — **"Avalanche Ski Fall"** *(Points Race — First to 15 Points)*
- **Inspiration**: Fall Guys *Ski Fall* | **Star Rival**: **Powder**
- **How It Plays**:
  - A giant, glossy, looping alpine downhill ice course split into **3 downhill tiers** separated by snow-bumper gates, rolling mini-snowballs, and frosty boost strips.
  - Giant rotating **Scoring Rings** hover across each tier and at the massive bottom **Ski Jump Bullseye**:
    - **Bronze Ring** = `1 pt` (wide, easy)
    - **Silver Ring** = `2 pts` (spinning mid-lane)
    - **Gold Center Ring** = `5 pts` (center of the giant spinning bullseye at the jump!)
  - Passing the bottom jump lands in a cozy snow-swirl teleporter that zips you right back to the top of the slope for your next run!
  - **Win Condition**: First cat to **15 points** (or highest score when the `60s` clock ends) takes 1st place; HUD shows live score, target bar (`9 / 15`), and live rank (`1st / 8`).
- **Top-3 First-Win Reward**: `goggles_sky` (**Sky Goggles**) + *"Ski Ring Star"* badge.

#### 8. Wizard's Tower — **"Arcane Hex-A-Gone"** *(5-Layer Survival)*
- **Inspiration**: Fall Guys *Hex-A-Gone* | **Star Rival**: **Merlin**
- **How It Plays**:
  - **5 stacked floating hexagonal rune decks** (`4.8m` vertical spacing), each themed after one of the 5 Wizard's Tower floors:
    1. **Layer 1 (Top) — Library Gold**: Warm gilded spell-book hex tiles
    2. **Layer 2 — Potion Lab Emerald**: Bubbling emerald-green hex tiles
    3. **Layer 3 — Crystal Cave Cyan**: Glowing crystalline aqua hex tiles
    4. **Layer 4 — Star Room Indigo**: Twinkling midnight-indigo hex tiles
    5. **Layer 5 (Bottom) — Clockwork Brass**: Glowing brass-gear hex tiles above a swirling starry magic mist
  - Stepping on any hex tile makes it flash bright white, chime musically, wiggle for `0.65s` (`0.85s` in Easy Mode), and vanish!
  - Both the player and all 7 AI cats trigger tiles, carving real paths and gaps across all 5 layers!
  - **Win Condition (Instant Placement)**: Falling below Layer 5 immediately locks in your survival placement (based on how many AI cats already fell out) and goes straight to the Podium. Outlast all 7 AI cats—or stay aloft until the `60s` survival timer finishes—to claim **1st Place Gold**!
- **Top-3 First-Win Reward**: `cape_midnight` (**Midnight Cape**) + *"Hex Master"* badge.

#### 9. Fairy Ballet Isle — **"Music-Box Jump Showdown"** *(Rhythm Survival)*
- **Inspiration**: Fall Guys *Jump Club* / *Jump Showdown* | **Star Rival**: **Prima**
- **How It Plays**:
  - A wide circular **Pink, Lilac & Gold Music-Box Stage** built from **8 petal-shaped pie wedges** suspended over twinkling fairy clouds.
  - A central golden ballet spindle spins **two glowing ribbon sweeper bars**:
    - **Lower Pink Ribbon Bar** (must jump over — sweeps faster over time, with joyful music-box tempo rises!)
    - **Upper Gold Overhead Bar** (slow counter-rotating — forces players to pick safe timing gaps so both bars don't overlap when jumping!)
  - Every `10s`, one pie wedge shimmers and gently folds down (leaving at least **3 safe wedges** standing so it never gets unfair!), keeping the pack hopping together.
  - **Win Condition (Instant Placement)**: Getting boinged off the stage immediately locks in your rank and celebrates on the Podium; surviving `50s` or outlasting all 7 AI cats wins **1st Place Gold**!
- **Top-3 First-Win Reward**: `fairy_slippers_golden` (**Golden Fairy Slippers**) + *"Ribbon Hopper"* badge.

---

### C. Bonus Mode at Home Meadow: **3-Round Whisker Cup**
- Launched directly from **Home Meadow's Paw Prix Pavilion** once at least 2 outer islands are visited.
- Plays **3 back-to-back rounds** with cumulative Cup Points (`1st = 8 pts`, `2nd = 7 pts`, ..., `8th = 1 pt`):
  1. **Round 1**: Random visited Finish-Line Obstacle Run
  2. **Round 2**: Random visited Survival or Points round (or second obstacle run if none visited yet)
  3. **Round 3 (Finale)**: **Crown of the Clouds** (or **Acorn Dash** if Sky Castle isn't unlocked yet)
- **Cup Champion Reward** (1st overall on first Cup win): `jetpack_silver` (**Silver Toy Jetpack**) + *"Whisker Cup Champion"* badge!

---

## 4. Technical Architecture & Codebase Integration

### Reuse First, Small New Modules
- **Existing Building Blocks**:
  - [`world/climb/climb_platform.gd`](../world/climb/climb_platform.gd): Reuses `SPINNER`, `CRUMBLE`, `BLINK`, `LIFT`, `PENDULUM`, `SWEEPER`, `CONVEYOR`, `BRIDGE`, `MUSHROOM`, and all 13 `Look` colorways.
  - [`world/school/school_arena.gd`](../world/school/school_arena.gd) & [`world/school/teacher_npc.gd`](../world/school/teacher_npc.gd): Blueprint for floating arena spawning, HUD layer, touch-control rect blocking, gamepad focus, and return warp.
  - [`world/move_metrics.gd`](../world/move_metrics.gd): Guarantees every jump gap and bounce arc stays within base kitten reach.
  - [`world/game_state.gd`](../world/game_state.gd): Saves best medals & times inside `Game.flags` (`race_medal_<id>`, `race_best_<id>`, `whisker_cup_won`) with zero save-schema migration.

### Proposed New Folder: `world/races/`
| Script | Responsibility |
|---|---|
| `race_arena.gd` | Floating sky arena base: countdown (`3-2-1-GO!`), base-movement lock flag, checkpoint respawns, finish/survival/points state machine, 3-step Podium sequence, Cup progression, and clean island return. |
| `race_gate.gd` | Themed island Start Arch (`Interactable` with `Icon.TROPHY`), Gold Crown topper, warm-up AI cats, and 1-tap Storybook Race Card (plus Home Meadow Cup/Island selector tab). |
| `race_hud.gd` | Kid-friendly HUD: live rank pill (`1st / 8`), progress bar / score / layer indicator (`Layer 4 / 5`), big countdown numbers, Podium card, and touch/gamepad prompts. |
| `race_kitten_ai.gd` | Mobile-safe kinematic AI cat (`fur_quality = 1`), 3 skill tiers (2 contenders, 3 mid-pack, 2 goofy), lane spline following, Hex-A-Gone tile-seeking AI, Ski Fall ring steering, Jump Showdown bar-hopping, and boing-tumble reactions. |
| `race_obstacles.gd` | 7 lightweight shared Fall Guys primitives: `RaceDoor` (breakaway gates), `RaceBumper` (pinball/pendulum boing), `RaceRoller` (rolling beach balls/acorns/snowballs/boulders/stars), `RaceTilter` (see-saw/log roller), `RaceTileGrid` (Tip-Toe & 5-layer Hex-A-Gone), `RaceZone` (wind fan / slippery ice / score ring), `RaceGateWall` (Gate Crash walls). |
| `race_courses.gd` | Data-driven builders for all 9 island events using `MeshKit` + `ClimbPlatform` + `race_obstacles.gd`. |

### Minimal Hooks Into Existing Files
- [`world/player/kitten_player.gd`](../world/player/kitten_player.gd): Add a `race_base_moves_only: bool` guard (pauses flutter/dash/glide while `true`) + a gentle `apply_knockback(impulse: Vector3)` helper for foam bumpers and rolling hazards.
- [`world/activities/interactable.gd`](../world/activities/interactable.gd): Add `Icon.TROPHY` for Start Arch prompts.
- [`world/islands/island.gd`](../world/islands/island.gd) / [`tools/make_islands.py`](../tools/make_islands.py): Spawn each island's themed `RaceGate` at its conflict-free plaza spot.
- [`world/ui/world_map_ui.gd`](../world/ui/world_map_ui.gd): Show each island's earned Race Medal (🥇/🥈/🥉) on the Archipelago Map inspection card.
- [`world/home_meadow.gd`](../world/home_meadow.gd): Add `--race=<island_id>` shortcut and `--racetest` automated verification suite (mirroring `--schooltest`).

---

## As built (what differs from the plan above)

- **Every course is played by a bot.** `--racebot=all` runs all nine with the real player
  physics, once perfectly and once like a small child (`--racebot-kid`). It also checks that
  every start spot and checkpoint has ground under it. Run it after touching a course.
- **Checkpoints** are arches on their own slab. Passing the line counts at any height, so a
  bounce can't skip one.
- **Rivals** (`race_kitten_ai.gd`) feel for the ground ahead: they jump gaps, use bounce pads
  and speed boosts, drift on spinners, wait at gates, use honest door/Tip-Toe clues, dodge
  world-space obstacles, fall and come back at checkpoints. Their pace leans on hers, so there
  is always someone to race, with soft pack jostling.
- **Hex-A-Gone** has a 497-tile graduated stack (`[6, 6, 5, 5, 4]` rings across 5 decks:
  `127 + 127 + 91 + 91 + 61`), `0.50s` vanish (`0.72s` in Easy Mode) with a 3-stage drop
  animation (white flash → coral-amber shake → shrink/drop), and an `80s` timer with a
  highest-layer tie-breaker.
- **Ski Fall** mounts the bottom bullseye on a rotating `BullseyeWheel` with swaying Silver
  rings, a 3-ring descent combo (`+1` bonus), and a leading rival cat pip on the points bar.
  Whoever reaches 15 first wins, by time.
- **Jump Showdown**: the dual ribbon bars hit exactly where they're drawn, rest during the
  countdown, show a gold floor shadow under the upper bar, drop only contiguous petals so the
  stage never splits, and chime up with tempo increases.
- **Whisker Cup** keeps one persistent 7-cat rival roster across all 3 rounds.
- **Obstacle courses**: Home Meadow has funnel doors `(5,3)/(4,2)/(3,2)` and yarn-ball bumpers
  mounted on the spinning turntables; Beach Bay adds wading reef slowdown, blocking sandstone
  turrets, and sea-star speed rings; Mushroom Forest gives Tip-Toe periodic fake-tile shiver
  tells and honest AI probing; Candy Clouds has full-width pinball gumdrop pegs and rotating
  peppermint hurdles; Jungle Forest features temple seesaws and an auto-grab zipline; Sky
  Castle features alternating wind gusts, cloud seesaws, and a raised jump-to-grab crown.
- Courses float over a sea of cloud (`world/fx/cloud_sea.gd`, also under the Cat School).
- Menus use a live toy slice of each course (`race_diorama.gd`), built from the same pieces.

---

## 5. Recommended Build Order

1. **Phase 1 — Core Engine + 3-Format Vertical Slice**: Build `race_arena.gd`, `race_gate.gd`, `race_hud.gd`, `race_kitten_ai.gd`, `race_obstacles.gd`, plus **Home Meadow** (*Acorn Dash* — Obstacle Run), **Wizard's Tower** (5-Layer *Arcane Hex-A-Gone* — Survival), and **Snowy Peaks** (*Avalanche Ski Fall* — Points).
2. **Phase 2 — Remaining 6 Island Events**: Add Beach Bay, Mushroom Forest, Candy Clouds, Fairy Ballet (*Jump Showdown*), Jungle Forest, and Sky Castle (*Crown of the Clouds*).
3. **Phase 3 — Whisker Cup, Map Medals & Automated Tests**: Wire up the Home Meadow 3-Round Whisker Cup, World Map medal badges, `--racetest`, and Galaxy Tab S9 60 FPS check.

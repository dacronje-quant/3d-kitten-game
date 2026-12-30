# World Building

Whisker Isles is built the same way as the kittens: **you design the layout,
code builds the pieces**. Islands, landmarks, platforms and props are made at
runtime from a few numbers, with no imported meshes or textures. Climbs are
generated from a seed, then *baked* into the scene so they are fixed,
playtestable and hand-tweakable.

![Home Meadow](images/home_meadow.png)

## Run it

Open the project in Godot 4.7+ and press **Play**. The main scene is now
`res://world/home_meadow.tscn`. The kitten gallery and Kitten Maker are still
at `res://demo/kitten_showcase.tscn` (open it and press F6).

| Control | Touch (Tab S9) | Keyboard | Gamepad |
|---|---|---|---|
| Move | floating thumbstick, left half of the screen (right half when Left-Handed Touch is on) | WASD / arrows (Shift = walk) | left stick (L3 = walk) |
| Camera | drag on the right half, pinch to zoom, double-tap to recenter | Q / E, mouse wheel, R | right stick (tilt too), triggers zoom, R3 recenter |
| Jump | big paw button (hold for a higher jump) | Space | A |
| Fly (with wings on) | hold the same button, now with wings on it; let go to float down | hold Space | hold A |
| Meow | cat-face button | M | Y |
| Do the thing (swing, sleep, slide...) | the action button that appears with the activity's icon | F / Enter | X |
| Stop / cancel, Pounce Dash | | Esc | B (RB also dashes) |
| Emotes, wardrobe, map | top-right buttons | G, Tab / B, I | LB (hold), D-pad down, Start / D-pad up |
| Day / sunset / night, help | top-right sun / moon | T, H | D-pad left, D-pad right |
| Settings (Easy Mode, 120 FPS, volumes, vibration, camera speed, left-handed, go home) | gear, top left of the dock | O | Select / Back |
| Mute | speaker, top right | | |

The thumbstick, jump, meow and action buttons fade away while a gamepad is in
use and come back on the first tap. The top-right dock (settings, emotes, wardrobe, map,
day / night, mute) stays put, with a little pad-button badge on each one. The
HUD shows button prompts in gamepad mode (each activity can name its own, so
Merlin's spell circle says "Merlin's New Tower"), and the pad rumbles gently on
flutters, dashes, leaps, bounces, cannon shots, chests and rescues. In the Cat
School class picker the D-pad / stick moves between the cards and A starts one.

**Feel, sound and settings (Sprint B).**

- **Settings** (`world/ui/settings_ui.gd`, saved with the game, `Game.get_setting`):
  - **Easy Mode:** a longer jump buffer and coyote time, a stronger ledge
    assist, an automatic Leaf Glide on long falls, and blink, spike, sweeper
    and laser hazards running a quarter slower.
  - **Smooth 120 FPS:** off by default, so the game stays locked at 60 for
    long battery sessions (as the design plan says); turn it on when plugged in.
  - Music and sound volume, gentle vibration (Buzz), camera speed (turtle, cat,
    lightning) and **left-handed** (Flip), which swaps the thumbstick with the
    jump and meow buttons.
  - **Home** warps her back to the hub from anywhere.
  - Easy, music, sounds and Home are the four big tiles she sees; the rest is for
    the grown-up, in the drawer behind the little gear.
- **Her face:** her eyes turn happy (^ ^) on chests, goals, pets, emotes and
  celebrations, surprised on big trampoline tricks and cannon shots, and
  sleepy while she loafs.
- **Poses:** jumps tuck on the way up and spread on the way down, the dash is
  a streamlined lunge, and the glide a starfish float. She leans with slopes.
- **Hit-stop:** a few hundredths of a second of slow motion on chests,
  cannons, goals and big trampoline tricks. It's skipped when the bots play.
- **Ground feedback:** soft footsteps and dust puffs that change with the
  ground (grass, wood, sand, snow, stone, water), a cushioned landing thump,
  and a skid puff when she turns sharply at speed. Grass bends away from her
  paws.
- **Hazard warnings:** a dashed ghost ring shows where a blink platform will
  come back, and amber, then red, rings flash before spikes pop and under
  sweepers.
- **Sound** (`world/audio/ambience.gd`):
  - Generated loops (shore surf, wind up high, night crickets, an arcane hum
    in towers) fade in and out with where she is. They are built on a worker
    thread at start-up.
  - Sound effects play on their own **Sfx** bus, with reverb in towers and
    temples.
  - Music goes muffled underwater, indoors and behind menus.
- **World look:**
  - Soft cloud shadows drift over sunlit ground, fading out at night.
  - The shoreline sand is wet and glossy, hollows in the terrain are shaded,
    and the undersides of props are darker.
  - The camera leads a little in the direction she's running.

On desktop, clicking and dragging with the mouse works like a finger.

## Home Meadow

### Cosy things to do

Walk up to anything fun and a bobbing paw bubble appears above it. The action
button turns into that activity's icon: swing, slide, moon, fish bowl, mirror
and so on. Tap it to start.

| Where | What | How it plays |
|---|---|---|
| **Paw Park** | Swing set (3 swings) | Swings by itself. Push the stick or tap to go higher, jump at the top to fly off. |
| | Spiral slide | Walk up the steps into the chute: whee! Faster on the steep bits, and she flies off the end. |
| | Trampoline | Hold jump as she lands to go higher each bounce, up to 7.5 m with somersaults. |
| | Roundabout | Stand on it and it carries her round; tap to push it faster. |
| | Beach ball and goal | Run into the ball to kick it (gentle aim assist). A goal pops confetti and gives a fish coin. |
| | Capsule machine | 25 fish coins for a surprise outfit capsule. |
| | Music tiles | Eight rainbow stepping stones that each play a marimba note. |
| **Campfire** | Log seats round a crackling fire | Sit and watch the sparks (best at night). |
| **Cottage** | Opening door, wallpaper, rug, bookshelf, crackling fireplace | The camera tucks in close indoors. |
| | **Her bed** | Tap the moon to curl up under a blanket. After a nap, day turns to a starry night (or night to morning). |
| | Window seat, cat-tree top, food bowl | Sit, loaf, eat (with hearts and a purr). |
| | Magic mirror | Tap to try the next coat (breed). |
| | Wardrobe | Wear outfit items she has won (below). |
| **Cat School** | Red schoolhouse with bell tower, desks, chalkboard & **Miss Whiskers** | Talk to Miss Whiskers (Book icon) to warp up to the **Sky Schoolyard** for **Stop / Go** (Red Light, Green Light), **Copy Teacher** (Simon Says), and **Color Dash** (Chalkboard Tile Match). The first time each class starts, a How-to-Play card shows three picture steps (tap, any key or button, or wait 6 s). In Copy Teacher she stands on a little stage in front of the class; her move lights up its button, and on your turn a bouncing paw points at it if you need a hint. |

**Little surprises.** Nothing here can be missed, lost or failed:

- **Fish Frenzy** (`FishFrenzy`): fish caught soon after one another count up in a badge
  under the counters. At eight in a row a frenzy starts: for a few seconds every fish
  counts double, fish near her swim to her by themselves and her paws leave a rainbow.
- **Balloon presents** (`BalloonDrift`, `BalloonGift`): now and then a balloon with a present
  drifts by a small hop above the ground, never more than three. She hops into it, it
  goes pop, and out come fish. A golden one has an outfit item in it. If nobody comes it floats away.
- **Kitten Wishes** (`KittenWishes`): a friend kitten near her wishes for a meow, a cuddle, a
  wave or a dance, shown in the same picture bubble as the hidden critters have
  (`CritterHints`: anything in the group "wishes" with a `hint` and a `hint_point()`). Grant it
  and the kitten is overjoyed; every third wish sets all the kittens around dancing.
- **Fish fly into the counter** (`HudFx.fly(from, how_many)`): the counter goes up when they land.

They stay away in races, in class and during the `--…test` runs (`HomeMeadow._set_up_fun`).

**Day and night (`DayNight`).**

- One sky shader draws the sun by day, a crescent moon and stars at night, and a sunset in between.
  It must never read `TIME`: that switches Godot's sky to real-time mode and re-bakes the
  lighting every frame, which is expensive on the tablet (the 3D `SkyClouds` drift instead).
- At night, lamp posts, cottage windows and lighthouses glow and fireflies come out.
- The sun button in the dock (or T) cycles Day, Golden Sunset and Starry Night. A nap
  in bed still goes straight between day and night.
- The time of day is saved (`time_phase`, plus the old `night` flag).

**The lawn (`GrassCarpet`).** Every island's grass is one `MultiMesh` of tufts, one draw call:

- The vertex shader wraps the same patch of tufts round the camera wherever she goes, so
  there is grass everywhere and never more than about 5,000 tufts. Nothing is moved by script.
- Height and colour come from the terrain's own corner arrays (`IslandTerrain.corner_heights()`,
  `corner_colors()`), so a tuft stands on the ground and has its colour. The alpha of the ground
  colour says how grassy it is: none grows on paths, sand, snow or stone.
- A few rays a frame feel out what stands on the ground (houses, rocks, floors) and keep it free.
- It parts for her paws, sways in the wind and ripples outward where she lands
  (`GrassCarpet.thump()`).
- `MeshKit.leaf_ball()` makes the leafy treetops and bushes.

**Look and feel.** Everything is low-poly and vertex-coloured, so the art
direction stays in the colours; shaders add the texture:

- `stylized_world.gdshaderinc` (used by every `MeshKit` prop and island terrain)
  reads a surface's colour and slope and paints matching detail from one small
  baked texture: sunny patches and blade speckle on grass, grain and ripples on
  sand, pebbles and cracks on stone, soft drifts and glitter on snow, and a gentle
  bump everywhere. Fine detail fades out with distance so nothing shimmers.
- The sea has two scrolling ripple layers, so the sun glitter and sky reflection move.
- Particles use `FxMat` soft sprites (round dots, four-point twinkles), never squares.
- Menus spring open and close with `UiTheme.dismiss` (fade and shrink, input off at once).
- **Menus say it with pictures.** She's five: a button is an icon and at most one short
  word (GO!, AGAIN, HOME), a counter is a 3D thing and a number, and what's still locked
  shows a padlock and what opens it (an island's landmark, a star and a level, a heart).
  `world/ui/kid_ui.gd` has those pieces; use them instead of writing a sentence.
- **Nothing is flat.** `UiTheme.draw_puffy` / `puff_control` draw jelly lettering in the
  game's own font, Whisker Round; `UiPuff` turns any flat icon drawing into a puffy lit one
  (`KidUi.draw_icon` does it for you); `UiStage.make("trophy")` puts a live 3D model in a
  menu and `UiStage.shot("fish")` gives a photo of one (props, outfits, sea friends, cat
  portraits, and a toy slice of every race course and Cat School class).
- **Whisker Round** is drawn as strokes in `world/fx/whisker_glyphs.gd`. `tools/make_font.gd`
  bakes them into `world/ui/fonts/`, and `Text3D` blows the same strokes up into the
  balloon letters on arches, signs and over Miss Whiskers' head.
- `UiTheme.draw_story_rect` and friends keep what they have worked out, so a HUD can
  redraw every frame; still, let a page that stands still draw once.
- Fish schools swim entirely on the GPU (`fish_swim.gdshader`); only the kitten's
  position is sent each frame so they can dart away from her.
- The grade is filmic with no bloom wash: glow comes only from genuinely bright
  things (lamps, fireflies, magic, sun glitter).

The textures are baked by `tools/make_textures.gd`; re-run it after changing them.

**Light and depth (the 12 layers).** The Mobile renderer has no ambient occlusion, screen
reflections or volumetric fog, so these are done by hand, each in a draw call or two:

- `DayNight` sends the sun (or moon) to every shader as `light_dir` and `light_tint`, so what
  follows changes with the time of day by itself. The default is no light at all.
- Leaves and grass glow a little when one looks through them towards the sun, and undersides
  get less sky light (`stylized_world.gdshaderinc`, `grass_carpet.gdshader`).
- Window glass is glossy with two slanting glints. The shader knows it by its painted blue
  (`Color(0.62, 0.84, 0.95)`): use that for new windows, and not for other upright things.
- `GroundShade.patches` lays soft contact shade under trees, bushes and rocks, and
  `GroundShade.shafts` lets beams of sun through the treetops. `MeadowDecor` builds both.
- Far islands are mirrored in the sea (`DistantIsland._mirror`, `sea_reflection.gdshader`).
- `SpeedTrail` is a ribbon of air behind her when she's faster than her everyday run.
- `Vignette` and `DayNight._grade` are the last touch. Keep them weak: a stronger one turned
  the day sky grey.

**Friends.** Four island kittens give Home Meadow a lived-in feel:

- Mochi on a swing
- Biscuit wandering the park
- Juniper on the dock
- Pip asleep by the fire

They wear outfits and turn to look when she comes close. They meow back when she meows, with hearts if she is right next to them.

![Paw Park](images/park.png)
![Cottage](images/cottage_inside.png)
![Night](images/night.png)

### The island

- **Cottage** (wardrobe and mirror come in a later milestone), **dock**, dirt
  paths, round trees, flowers and rocks.
- **The giant oak**, the hub's landmark. Its climb spirals up to a treehouse
  deck under the canopy, where the **treasure chest** waits.
  - Opening the chest gives a Golden Yarn Ball and swings the camera out to sea
    toward Beach Bay. A dolphin fin circles the end of the dock from the start:
    the sea is open from the very first minute.
- **5 Golden Yarn Balls**, matching the design plan's 5 per island:
  1. In the treasure chest.
  2. On one balloon side branch off the oak climb.
  3. On a second balloon side branch.
  4. On the cottage roof: climb the rain barrel, then the crates, then the ridge.
  5. On a rock out at sea, reached over stepping stones.
- **All six other islands on the horizon**, each with its own landmark and a
  lighthouse, so a kid can see where to go from the top of the oak:

  | Island | Landmark silhouette |
  |---|---|
  | Beach Bay | giant sandcastle and palm trees |
  | Mushroom Forest | giant toadstool |
  | Candy Clouds | cloud puffs, a lollipop and a cupcake |
  | Snowy Peaks | snowy mountain, pines and a cocoa cabin |
  | Wizard's Tower | hollow stone tower, climbed on the inside, with a purple roof |
  | Sky Castle | floating castle |

![Oak climb](images/oak_climb.png)

## The player kitten

`KittenPlayer` (a `CharacterBody3D`) wraps a `Kitten` drawn at 2.5x real size,
so she stands about 1 m tall and the physics works in sensible units.

- **One ruler for feel and levels.** Every number lives in `MoveMetrics`
  (`world/kitten_moves.tres`):
  - jump height 2.4 m, 0.4 s to the apex, heavier falls
  - run speed 6.5 m/s
  - coyote time 0.18 s and jump buffer 0.15 s, from the design plan
  - short hops when the button is released early

  `ClimbPath` reads the same resource, so if you re-tune the jump, the next
  regenerate re-spaces the levels to match.
- **Kid-friendly assists.**
  - Gentle ledge assist pops her onto a ledge she only just missed.
  - A soft drop shadow always sits under her, with a little arrow in front of
    her nose showing which way she faces.
  - Bounce mushrooms launch her 4.6 m.
  - Moving leaves carry her.
- **No game over, and nothing forced.**
  - Lanterns never pull her back on their own: she can jump off a climb any
    time to go and do something else. After a big drop below a lit lantern
    the action button shows a lantern for 10 s; tap it to sparkle back up.
    Walking a few metres away, or starting another activity, cancels it and
    gives the button back to Pounce Dash.
  - Walking into deep water anywhere brings a sea friend to ride (below).
- **Follow camera.**
  - Drifts behind her after a short pause, but only while she runs away from
    it, so running sideways or toward the camera never sends her in circles.
  - Double-tap the right side of the screen (R on a keyboard) to swing it
    straight back behind her.
  - Ignores the small hops of a jump.
  - Near a landmark it swings to look from the outside in, so the trunk never
    hides her.
  - It never snaps. It looks a third of a second ahead and glides in before a
    wall gets in the way, takes no notice of a post that only slips past, and
    drifts back out when there is room again. Squeezed right up to her, it looks
    over her head.
  - Whatever comes too close to the camera makes room for it (see
    [Nothing flickers](#nothing-flickers)).
- **Controls.**

  | | Tablet | Keyboard / mouse |
  |---|---|---|
  | Walk | left thumbstick | W A S D or arrows |
  | Jump | paw button | Space |
  | Turn the camera | drag the right side | hold the right mouse button, or Q / E |
  | Camera behind her | double-tap the right side | R |
  | Zoom | pinch | mouse wheel |
  | Do it (swing, ride, open, dash, lantern) | action button | F or Enter |
  | Meow | cat-face button | M |
  | Wardrobe, any time | hanger button (top right) | Tab or B |
  | Help card | | H (shown at start on computers) |

- **Flying on wings (`FairyFlight`).** Any pair of wings from the wardrobe flies;
  there is nothing to unlock and one thing to know: **hold the big button to go up,
  let go to float down**. The stick steers as it does on the ground.
  - Coming down is quick from high up (up to 24 m/s above the islands' tops, about
    8 s from the very top) and soft for the last few metres. Steering slows the way
    down, most of all near the islands' height, so she can still cross between them.
  - The jump button turns purple with a pair of wings and an arrow on it, and a hand
    shows how to hold it until she has flown for 4 seconds in all (`flags.flown`).
  - A quick tap is still her ordinary jump, so the climbs play the same. Taps in the
    air each give a flap, so tapping works as well as holding.
  - She lands by herself and can't come to harm. Over the sea there's no hovering: she
    floats down into the water and a sea friend comes up under her. A breeze turns
    her round at the edge of the world, and the wings open by themselves if she falls.
  - Treetops, roofs and domes are solid only for a cat with wings (`Layers.HIGH`): a
    landmark lists them in `_toppings()`. Anything new that she could fly into and
    vanish in needs one.
  - Races and classes are run on paws.
  - The first pair floats over a glowing pad outside her house (`WingGift`). In the
    wardrobe a pair of wings is two meshes and a harness, so that `WingPair` can beat them.
- **Cat Creator at startup.** On a first launch the game opens directly into the
  **Cat Creator** (`world/outfits/cat_creator_ui.gd`) right on Home Meadow: pick
  any of the 17 breeds, tweak coat patterns, fur & eye colors, body/ear/fluff
  sliders, and a free starter accessory, then tap **Let's Play!** to save her
  custom kitten and start playing. Returning launches show a quick **Welcome**
  screen (**Let's Play!** or **Edit My Cat**), and she can also reopen the Cat
  Creator anytime via **Edit Cat** in the Wardrobe.
- **Wardrobe anywhere.** The hanger button opens the wardrobe where she
  stands (not in the air or on a ride). Out of doors the camera swings round
  to her face; jump, the X or the hanger again closes it. The cottage
  wardrobe still works too.
- **Real item pictures.** Every wardrobe card (and the "NEW OUTFIT!" pop-up)
  shows the actual 3D item, photographed by `OutfitIcons` in a small
  off-screen studio: sixteen to a sheet, a few milliseconds of mesh building
  per frame, kept for the session. Soft garments are shot in their worn shape,
  and the special coats on a copy of her own kitten (re-shot if she changes
  breed). Headless runs, which render nothing, fall back to the old 2D shapes.
- **Backpacks lie flat** along her back like a pack on a cat, not upright like
  a person's: pocket facing the sky, lid and handle at the head end, side
  pockets down her flanks and straps round her chest.

![Climbing](images/climb_gameplay.png)

## Climb generation (`ClimbPath`)

Put a `ClimbPath` under any `Landmark`, choose a seed and press **Regenerate**
in the inspector (or run the bake tool below). The generator:

1. **Spirals up the landmark.**
   - Ground stumps teach the jump.
   - The climb ends at the `climb_top` deck, where a railing gap faces the
     final jump.
2. **Picks platform styles by height:**
   - fungus pads and branches from the start
   - bounce mushrooms from 20% of the height
   - moving leaves from 30%
   - a lantern checkpoint every 6 hops
   - balloon seats near the top, out beyond the deck's edge
3. **Measures every jump against MoveMetrics.**
   - A jump uses `comfort` of the kitten's real reach: 50% at the bottom,
     rising to 74% at the top.
   - Rises after a mushroom bounce use the bounce height.
4. **Checks clearances.**
   - Each landing gets headroom: no platform sits above it within a full jump
     arc (more above mushrooms).
   - The straight jump between platforms must clear the trunk.
5. **Adds rewards.**
   - Fish-coin arcs trace the route.
   - Coin columns rise over mushrooms, and coins line each leaf ride.
   - Two optional balloon side branches each hold a Golden Yarn Ball.
6. **Retries quietly.** If a layout dead-ends, it tries derived seeds. Every
   seed gives a finished climb, and the same seed always gives the same climb.

The output is ordinary `ClimbPlatform`, `FishCoin`, `Checkpoint`, `GoldenYarn`
and `TreasureChest` nodes saved in the `.tscn`. Each platform stores only a
handful of exported values (style, radius, attach, travel...) and builds its
own mesh and collision, so the scene stays small. You can drag or resize any
piece in the editor afterwards. Regenerating replaces only the generated nodes.

Home Meadow uses seed 21: 16 hops to the deck, and the hardest jump uses 69% of
the kitten's limit.

![Treasure chest](images/treasure_chest.png)

## The other islands

All eight islands are built; see **[ISLANDS_PLAN.md](ISLANDS_PLAN.md)** for the
full design. Each island is its own scene in `world/islands/`, streamed in by
`IslandStreamer` as she gets close.

- **Getting there:** walk into deep water anywhere, any time, and a sea friend pops up to ride: a dolphin, a sea turtle or a big whale, taking turns. Or fire a cannon at an island she has already visited.
- **The Wizard's Tower is an obby, climbed on the inside:** five themed floors climb the inner wall, each a random mix of platform types. Alongside spinners, crumbling slabs, blinking pads, lifts, pendulums and orbiting planets there are floating blocks, pop-up spikes, laser sweepers, laser gates and treadmills, plus glass bridges with hurdles that cross the tower wall to wall, and ladders up to high ledges. Merlin the Wizard floats in the open middle and conjures each floor as she reaches it. The tower re-rolls on every visit (and whenever she taps his rune circle), and ends with a pick-one-of-three treasure chest and a portal home. See `ISLANDS_PLAN.md`.
- **Rapunzel lives on the Wizard's Tower** (`Rapunzel`, a child of the landmark). Her
  braid hangs 35 m from her balcony to a coil on the ground beside the front door. Tap the
  plait button there and she pulls the cat up and over the railing (`HairRide`), gives her
  the golden fairy wings the first time, and the slide button goes back down the braid.
  Jump lets go at any time. Petting her lights up all of her hair.
  - `HairMesh` weaves the braid: three round strands along a smooth line, with how deep
    each point lies in the plait, which strand it is and how far along it is in the vertex
    data. `golden_hair.gdshader` makes the silky streaks, the sheen that follows the camera,
    the light that runs down it and the glow at night from those.
  - The whole braid sways in the vertex shader. `Rapunzel.sway()` is the same sum in
    GDScript, for the cat that hangs on it: change both or neither.
  - Her breed is in `kittens/npc/`, not `kittens/breeds/`, so the cat maker doesn't offer it.
  - Nothing stands in front of her: `Island` levels the ground under the coil, keeps trees
    out of the view (`MeadowDecor.open_view`) and the race gate is further round.
- **Kittycorn lives on top of the Sky Castle** (`KittycornGarden`, a child of the landmark, on
  the open roof where the climb ends). Standing on the rainbow heart the button shows her horn:
  `KittycornMagic` lifts the cat up in ribbons of rainbow light, wraps it in a cloud, and out
  comes a kittycorn. On the heart again the button shows a cat, and it turns back.
  - `KittenPlayer.become_kittycorn()` puts the look and clothes she had in `Game.before_magic`
    (saved), `turn_back()` brings them back. Any other change of cat forgets it.
  - The first time she gets the Rainbow Collar, and from then on Kittycorn is in the cat maker
    and the mirror (`MagicMirror.choices()`, flag `kittycorn`).
  - The new cat is built while she walks up to the heart (`Kitten.warm`), so nothing stops
    in the middle of the magic.
  - `Landmark.roof_radius` and `roof_yaw` keep the camera in front of the garden while she is
    on the lawn.

  ![Kittycorn's garden](images/kittycorn.png)
- **Outfits:** 334 items to win across seven wardrobe tabs (hats, face, things to carry in her mouth, neck, back, paws, special coats). They come from chests, the tower pick and the capsule machine, and she wears them from the hanger button anywhere (or the cottage wardrobe). Each island's main chest gives its signature item first (`Island.SIGNATURE`), then random ones. Rewards are saved the moment they're earned.
- **Abilities:** three island chests teach a move, shown as a picture badge on the HUD:
  - Fairy Ballet Isle: **Fairy Flutter**, one extra hop in the air.
  - Candy Clouds: **Pounce Dash**, Action with nothing nearby, once per jump.
  - Snowy Peaks: **Leaf Glide**, hold jump while falling.
- **Roaming kittens:** `KittenCrowd` fills the hub (7) and every island (5) with randomly made kittens. They have random coats, names and outfits, and wander, nap, zoom, play chase, answer her meow, and follow her after a pet. Far-away kittens are hidden and frozen; mid-distance ones drop their fur shells.
- **Music** follows where she is: each island's track, `ocean` between islands, and Home Meadow's track back home. Fairy Ballet and Jungle Forest borrow Candy Clouds' and Mushroom Forest's tracks until their own are generated. Their specs are in `tools/music_tracks.json`; to make them, run `tools/generate_music.py --only=fairy_ballet,jungle_forest`.
- **Themes:** each island's lighthouse and cannon are dressed to match it.

## Adding the next island

Each island keeps the same recipe, with its own landmark:

The quick way: add a row to `tools/make_islands.py`, run it, then bake. By hand:

1. **Ground.** An `IslandTerrain` with a new `IslandProfile`: radius, plateau
   height, hills, coast noise, colours, flat zones and dirt paths.
2. **Landmark.** A new `Landmark` subclass (for example `Sandcastle`,
   `GiantMushroom` or `WizardTower`). It only has to implement
   `climb_radius(h)` (how far the solid core reaches out at height `h`) and set
   `climb_top` / `deck_radius`. `GiantOak` is the example. A hollow landmark
   climbed on the inside sets `interior` and implements `wall_radius(h)`
   instead (`WizardTower`): the climb hugs the inner wall, the top deck becomes
   a balcony ring with its railing on the inside, and the camera follows from
   behind her along the wall.
3. **Climb.** A `ClimbPath` child of the landmark, with a seed. Later islands
   can raise `comfort_end` for a harder climb (the Sky Castle finale) or add
   island-themed platform styles. New styles go at the end of
   `ClimbPlatform.Style`, because baked scenes store the number.
4. **Props and extras.** `MeadowDecor`-style scattering plus hand-placed
   `ClimbPlatform` pieces (`ROCK`, `CRATE`, `BARREL`, ...) for side puzzles
   like the roof and the sea rock.
5. **Swap the horizon stand-in.** Replace the island's `DistantIsland`
   silhouette in the hub with the real island scene, loaded by distance.
6. **Music.** Drop a looping `.ogg` track at `world/audio/music/<island_id>.ogg`
   (and optionally `<island_id>_night.ogg`) and call
   `Music.play_island("<island_id>", day_night.is_night())`. To generate new
   island tracks with Lyria 3.5, append an entry to `tools/music_tracks.json`
   and run `uv run --with "google-genai>=2.30.1" --with python-dotenv --with numpy --with soundfile --with miniaudio python tools/generate_music.py --only=<island_id>`.

```
world/
  activities/  interactable.gd (base) + swing, slide, trampoline, roundabout, ball/goal,
               music tiles, seat, bed, mirror, dance stage, magic portal
  audio/       sfx.gd (autoload "Sfx": every sound synthesised at startup)
  day_night.gd, sky.gdshader           sunny day / starry night
  islands/     island.gd, island_streamer.gd and one .tscn per island
  npc/         npc_kitten.gd (friends who wander, swing, dance and meow back),
               kitten_wishes.gd (what they wish for)
  outfits/     outfit_catalog.gd (334 items), outfit_builder.gd (fitting) + outfit_shapes_head.gd / outfit_shapes_body.gd (the garments) + outfit_mesh.gd,
               outfit_material.gdshader + outfit_translucent.gdshader, chest_trio.gd,
               capsule_machine.gd, reward_pop.gd, wardrobe_ui.gd, wardrobe_spot.gd,
               outfit_icons.gd (the wardrobe's real item pictures)
  rides/       dolphin.gd, cannon.gd
  move_metrics.gd, kitten_moves.tres   the shared movement ruler
  game_state.gd                        autoload "Game": coins, yarn, flags, crash-safe save
  home_meadow.gd/.tscn                 the hub scene (+ test and screenshot options)
  island/   island_profile.gd, island_terrain.gd, distant_island.gd
  landmarks/  landmark.gd, built_landmark.gd (bases), giant_oak.gd, sandcastle.gd,
              giant_toadstool.gd, cake_tower.gd, ice_peak.gd, wizard_tower.gd,
              music_box_tower.gd, jungle_temple.gd, sky_keep.gd, pillar.gd (mini climbs),
              tower_wizard.gd + spell_circle.gd (Merlin conjures the tower floors)
  climb/    climb_path.gd (generator), climb_platform.gd (all platform styles),
            laser_gate.gd (the tower's laser fences), ladder_climb.gd (ladders)
  pickups/  fish_coin.gd, fish_frenzy.gd, balloon_drift.gd + balloon_gift.gd, golden_yarn.gd,
            checkpoint.gd, treasure_chest.gd
  player/   kitten_player.gd, follow_camera.gd, touch_controls.gd, hud.gd, hud_fx.gd (fish flying
            to the counter, the frenzy badge), climb_bot.gd
  props/    mesh_kit.gd (low-poly builder), cottage.gd, dock.gd, meadow_decor.gd,
            grass_carpet.gd + .gdshader (the lawn),
            stylized_world.gdshaderinc (+ one- and two-sided shaders), foliage_sway.gdshader,
            detail_noise.png, biome_atmosphere.gd (island weather and butterflies)
  ocean/    ocean.gd, ocean.gdshader, water_normal.png, sea_life.gd, fish_swim.gdshader
  fx/       cam_fade.gd (things fade out of the camera's way), fx_mat.gd, soft_dot.png, sparkle.png (soft particle sprites)
  ui/       ui_theme.gd (Storybook Glass look, dismiss animation, story_box / style_button /
            draw_story_rect / draw_puffy / draw_pad_badge helpers), kid_ui.gd (icon-first buttons,
            counters and padlocks), ui_puff.gd and ui_stage.gd (3D icons and models in menus, story_box.gd (the chunky
            menu skin: lip, sheen, felt stitching, press-in, gamepad focus ring), world_map_ui.gd
tools/bake_world.tscn                  regenerate + save climbs, print the hop report
tools/make_islands.py                  writes every island scene from one spec table
tools/check_scripts.tscn               compiles every script, reports broken ones, and flags game
                                       scripts that use a class from tools/ (left out of the APK)
tools/make_textures.gd                 bakes the detail, ripple and particle textures
tools/bake_pictures.sh                 photographs the menus' pictures into world/ui/pictures.res
world/background.gd                    big jobs on a worker thread
world/debug/perf_probe.gd              `--perf`: frame time and draw calls (run on the tablet)
world/debug/cam_watch.gd, overlap_scan.gd, flicker_probe.gd   look for flicker (see Testing)
world/debug/ground_scan.gd             looks for things half in the ground (see Testing)
```

## Testing

Climbs are proven with the real controller and physics. `ClimbBot` plays them
the way a kid would: it runs to the edge, jumps, steers in the air and waits
for moving leaves.

```powershell
# Bake the climb into the scene and print every hop against the kitten's limits
godot --headless --path . res://tools/bake_world.tscn

# Compare seeds (styles, yarn count, hardest hop)
godot --headless --path . res://tools/bake_world.tscn -- --sweep

# The bot climbs the oak to the chest (exit code 0 = success)
godot --headless --path . --fixed-fps 60 -- --fresh --bot --quit

# The bot fetches the other four Golden Yarn Balls (roof, sea rock, both oak side branches)
godot --headless --path . --fixed-fps 60 -- --fresh --extrastest

# Jump off a high platform (no forced respawn; the lantern button takes her
# back up) and walk off the dock (a sea friend must pick her up)
godot --headless --path . --fixed-fps 60 -- --fresh --falltest

# Gamepad: bindings, touch/pad switching (the dock stays), camera tilt and zoom, B cancel
# and dash, emote wheel, map, Cat School picker (D-pad + A), Copy Teacher and the HUD prompts
godot --headless --path . --fixed-fps 60 -- --fresh --controllertest

# Build all 334 outfit items and dress 8 extreme breeds in every shape
godot --headless --path . --script res://tools/test_outfits.gd

# Open and close the wardrobe out in the meadow
godot --headless --path . --fixed-fps 60 -- --fresh --wardrobetest

# Contact sheet of every wardrobe picture (windowed; --slot=3 for one tab, bigger)
godot --path . res://tools/icon_sheet.tscn -- --fresh --shot=sheet.png

# Items as worn: one kitten per item, front and back (windowed; --close for hats, faces and
# mouth items, --back for capes and wings, --breed=persian, --anim=walk). --shapes= works on
# icon_sheet too.
godot --path . res://tools/wear_sheet.tscn -- --fresh --shapes=pumpkin_cape,hoodie --shot=worn.png

# Screenshot the wardrobe owning every item, on a chosen tab (0 hats, 1 face, 2 mouth, 3 neck, 4 back, 5 paws, 6 coats)
godot --path . -- --fresh --allitems --wardrobe --wardrobe-slot=3 --shot=w.png --frames=200

# Start-of-game Cat Creator (breed, sliders, colors, starter accessory, save round-trip)
godot --headless --path . --fixed-fps 60 -- --fresh --creatortest

# Wave 1 Roblox extras (XP/levels, Emote Wheel & Trumpet, AI copy, Rescue + Badge Wall, Morph Pads, 6 Rides, Size Treats)
godot --headless --path . --fixed-fps 60 -- --fresh --wave1test

# Cat School on Home Meadow (building, Miss Whiskers picker, How-to-Play card, Sky Schoolyard Stop/Go,
# Copy Teacher - including standing on the mats without sinking - Color Dash & return)
godot --headless --path . --fixed-fps 60 -- --fresh --schooltest

# Every menu used with real finger taps where things are drawn (catches a button whose picture moved
# but whose touch area didn't, and taps that count twice)
godot --headless --path . --fixed-fps 60 -- --fresh --menutaptest

# Paw Prix: the menus, rewards, cup and hooks
godot --headless --path . --fixed-fps 60 -- --fresh --racetest

# Paw Prix: a bot plays the courses with the real physics and every checkpoint is checked for ground.
# --racebot-kid plays clumsily, --racebot=beach_bay just one course, --racebot-runs=4 repeats it
godot --headless --path . --fixed-fps 60 -- --fresh --racebot=all
godot --headless --path . --fixed-fps 60 -- --fresh --racebot=all --racebot-kid

# The same with --watch: lists whatever fills the picture (BLOCK) or jerks the camera (JERK), and in a
# window also every long frame (STALL; --disable-vsync --stall-ms=8 shows the small ones a tablet feels)
godot --headless --path . --fixed-fps 60 -- --fresh --skip-creator --racebot=all --watch
godot --path . --disable-vsync -- --fresh --skip-creator --racebot=all --watch --stall-ms=12

# She runs about like a child in the hub and on every island; fails if the camera ever jerks
# (--strolltest=beach_bay for one place, --stroll-seed=9 for another walk, --stroll-time=20)
godot --headless --path . --fixed-fps 60 -- --fresh --skip-creator --strolltest

# Sail up to every island: nothing may freeze while it comes in (windowed)
godot --path . --disable-vsync -- --fresh --skip-creator --arrivetest

# Look for surfaces lying on top of each other, which shimmer (--overlapscan=races for the courses)
godot --headless --path . -- --fresh --skip-creator --overlapscan

# Look for things half in the ground or stuck in each other (--groundscan=candy_clouds, =races or
# =school for a part)
godot --headless --path . --fixed-fps 60 -- --fresh --skip-creator --groundscan

# Photograph hundreds of spots with the camera creeping 2 mm a frame, to compare for shimmer
# (hub, races, school or islands; windowed)
godot --path . -- --fresh --skip-creator --flickerprobe=FOLDER,races

# Make the menus' picture book again (after changing how an icon, a prop or an outfit looks), and
# list the icons that aren't in it after any windowed test
GODOT=/path/to/godot bash tools/bake_pictures.sh
# (only the kittens: ONLY=cat:,class: in front of it; the other pictures stay as they are)
godot --path . -- --fresh --menutaptest --picturemiss

# Screenshots of races and their menus: --race=ID, --racecard=ID, --racegate [--racegate-tab=1],
# --racepodium=ID [--place-after=5], --racecup=3; and of the school: --teacher,
# --school=stop_go [--schoolplay | --schoolwin]
godot --path . -- --fresh --racecard=beach_bay --skip-creator --shot=card.png --frames=300

# All the 3D menu models at once (--school for the classes), and the font
godot --path . res://tools/stage_sheet.tscn -- --shot=sheet.png
godot --path . res://tools/font_sheet.tscn -- --shot=font.png

# Bake the Whisker Round fonts (after changing world/fx/whisker_glyphs.gd)
godot --headless --path . --script res://tools/make_font.gd

# Sea life, island weather, ocean/world shaders, dolphin wake, idle touch controls,
# the archipelago map, ride picker and the day/night button
godot --headless --path . --fixed-fps 60 -- --fresh --polish234test

# Bake the shader textures (after changing tools/make_textures.gd)
godot --headless --path . --script res://tools/make_textures.gd

# Frame stats on a device or desktop (windowed, uncapped)
godot --path . --disable-vsync -- --fresh --skip-creator --noui --perf

# Screenshot a sea friend: --ride=dolphin|turtle|whale

# Every playground activity, the cottage, the capsule machine and the wardrobe
godot --headless --path . --fixed-fps 60 -- --fresh --activitytest

# An island's climbs (main, or a mini with --climb=MiniA / MiniB)
godot --headless --path . --fixed-fps 60 -- --fresh --island=beach_bay --bot --quit

# The Wizard's Tower with a chosen random layout
godot --headless --path . --fixed-fps 60 -- --fresh --island=wizards_tower --tower-seed=7 --bot --quit

# The tower's obstacles zap her back (and are safe when they should be), the
# wizard conjures floors and re-rolls the tower, and the portal goes home
godot --headless --path . --fixed-fps 60 -- --fresh --island=wizards_tower --tower-seed=11111 --towertest

# Ride a sea friend from the hub dock to an island (fresh save, no unlock);
# fire the cannons there and back
godot --headless --path . --fixed-fps 60 -- --fresh --travel=beach_bay
godot --headless --path . --fixed-fps 60 -- --fresh --cannontest

# Flying on wings: up, down, over the sea, to Sky Castle, down on every landmark, inside the tower
godot --headless --path . --fixed-fps 60 -- --fresh --skip-creator --flytest

# Up Rapunzel's hair, her golden wings, the railing, petting her, off and on the balcony, and down.
# --flyfilm=DIR and --hairfilm=DIR take a series of pictures of both instead (windowed)
godot --headless --path . --fixed-fps 60 -- --fresh --skip-creator --hairtest

# Into a kittycorn and back, with all her clothes, stopped halfway, saved, the railing.
# --kittycornfilm=DIR takes a series of pictures instead (windowed)
godot --headless --path . --fixed-fps 60 -- --fresh --skip-creator --kittycorntest

# Fairy Flutter, Pounce Dash and Leaf Glide
godot --headless --path . --fixed-fps 60 -- --fresh --abilitytest

# Feel and performance: physics interpolation, sleeping platforms, reused kitten poses,
# soft particle sprites, coin magnet + streak, Day/Sunset/Night cycle, camera shake and FOV, cannon preload
godot --headless --path . --fixed-fps 60 -- --fresh --sprintatest

# Feel, sound and settings: grass bend, world shader night input, baked shading, pawsteps and dust,
# hazard rings, settings (Easy Mode, left-handed), audio buses and ambience, hit-stop, faces, camera lead
godot --headless --path . --fixed-fps 60 -- --fresh --sprintbtest

# Fish Frenzy, balloon presents, kitten wishes, fish flying to the counter, the lawn
# (--fun=balloon,gold,wish:pet,combo,frenzy puts them in front of the camera for a --shot)
godot --headless --path . --fixed-fps 60 -- --fresh --skip-creator --funtest

# Screenshot the settings card (--settings=more with the grown-ups' drawer open)
godot --path . -- --fresh --settings --shot=settings.png --frames=150

# Bake one island's climbs
godot --headless --path . res://tools/bake_world.tscn -- res://world/islands/beach_bay.tscn
```

Current results:

- The oak climb finishes in 25 s with 0 falls.
- All 4 extra yarns, the three fall tests, the wardrobe test and all 15 activity checks pass.
- Every island's main climb and all 16 mini climbs are beaten by the bot.
- The dolphin reaches Beach Bay in about 20 s, and the cannons fly there and back.
- All three abilities pass. The bot beats 100 random Wizard's Tower layouts in a row (bridges, ladders and all), and all 12 `--towertest` checks pass.
- Every island has all 5 Golden Yarn Balls: the chest, two side yarns and two mini climbs.

Screenshots, as used on this page:

```powershell
godot --path . -- --fresh --cam=overview --noui --shot=shot.png
godot --path . -- --fresh --at=5 --shot=shot.png
godot --path . -- --fresh --bot --cam=chest --noui --shot=shot.png --shot-delay=1.5
```

`--cam` takes `overview`, `tree`, `island`, `islands` or `chest`, or
`x,y,z,tx,ty,tz` to look from anywhere at anywhere (world coordinates). `--at=N`
starts her on route platform N; `--at=top` starts her on the deck.

## Nothing is half in the ground

Round things (rocks, bushes, snow) may sit in the ground. Anything flat or built, such as
a mat, a pad, a step or a wheel, has to be seen whole. The ground is hilly, so a level
thing put at the height of the ground under its middle sinks in on one side and hangs in
the air on the other.

- **Give it level ground.** `IslandTerrain.make_level(x, z, radius)` flattens a spot and
  blends it into the hill. Call it before the terrain is built: the hub does it in
  `_enter_tree()`, an island in `Island._plan_ground()`, which also picks the places for
  the race gate and the lost kitten. The room a thing needs is its `GROUND_RADIUS`.
- **Or lay it along the slope,** as the music tiles and starfish do.
- `terrain.height_at()` is the height of the ground you see. Plants keep off level spots.
- **She stands on a mat, not in it:** `MeshKit.low_step()` is the collision for it.
- **Nothing stands inside something else.** An island lists what is on it
  (`_list_taken()`) before it places anything, and the wandering kittens don't sit down
  in bushes (`MeadowDecor.thick`).
- **In a race,** a ramp starts where the mat before it ends (`RaceCourses._slope()`),
  and a pad on a ramp has the ramp's tilt.

`--groundscan` goes through the hub, every island, race and class and lists whatever
breaks this. Run it after moving or adding anything.

## Nothing flickers

What made the game flicker or stutter, and the rule that keeps each from coming back:

- **Nothing fills the camera.** Flags, gates, posts and balls used to flash across
  the whole picture as the camera flew through them.
  - `CamFade` (`world/fx/cam_fade.gd`) fades a thing as the camera comes close and
    keeps its shadow. Races and classes call `watch(root)`, the hub and each island
    `watch_world(root)`. Things get their own `MeshInstance3D` so they can fade one
    by one. `set_meta("ground", true)` keeps one solid.
  - Things merged into one big mesh make room by themselves. Set `MeshKit.shy`
    while adding treetops, bushes and poles; use `pivot()` for trunks and chutes and
    `make_room()` for steps and doors made by hand.
- **No two surfaces in one place.** Painted lines, rugs and signs sit at least 2 cm
  proud of what is under them, more if they are seen from far away. `--overlapscan`
  finds the ones that don't.
- **Nothing strobes.** Lasers, blinking platforms and boost strips swell and fade;
  firelight breathes. No sparkle depends on the exact angle of view.
- **Nothing heavy happens in one frame.**
  - Building a mesh, a kitten or an island goes through `Background.run()`
    (`world/background.gd`) or is spread over frames.
  - An island arrives behind its silhouette: `Island.prepare()` builds it on a worker
    thread, `come_in()` adds it a few pieces a frame. `streamer.hold = true` keeps
    islands out altogether (a race, a class).
  - `await Kitten.warm(breed)` before adding a kitten that hasn't been seen yet.
  - The first time a shader, a word or a button is drawn takes longer than a frame.
    `CamFade` warms its see-through shaders and `RaceHud.rehearse()` draws the prize
    card on a page nobody sees while the countdown runs.
- **No icon pops in late.** The puffy icons, dioramas and outfit pictures are real 3D
  shots. They ship ready-made in `world/ui/pictures.res` (`UiPictures`); one that isn't
  in the book is made on the spot, with a hitch.

## Performance notes (Tab S9)

- Each prop group is one merged vertex-coloured mesh, all sharing one material.
- The terrain is about 22k vertices.
- The far islands are low-resolution and have no collision.
- The player kitten uses 8 fur shells on mobile (`fur_quality = 1`). From about 10 m away a hair is finer than a pixel, so `Kitten._trim_coat()` draws only the one shell that shows (same picture, 40 to 60% fewer triangles in the hub and in races). More of what kittens save by themselves is in [KITTEN_MODELS.md](KITTEN_MODELS.md#performance).
- The lawn is one draw call; see `GrassCarpet` above. The quickest way to try the game without it is `GrassCarpet.visible = false`.
- `FollowCamera` looks ahead for walls with five probes a frame, with one while nothing moves.
- To see where script time goes: `godot --headless -d --profiling --path . -- --fresh --skip-creator` lists the costliest functions every second.
- On mobile: 2x MSAA, and small omni lights fade out by about 30 m. The Mobile renderer drops lights past 8 per mesh, and the terrain and sea are big meshes.
- The ocean is a camera-following grid with a flat skirt out to 4 km, so it has no visible edge.
- Not yet profiled on the device. Coins could move to a MultiMesh if draw calls
  turn out to matter.

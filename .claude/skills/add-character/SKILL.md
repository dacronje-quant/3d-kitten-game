---
name: add-character
description: How to add a new character to Whisker Isles (this Godot game) and what goes wrong when you do. Use it whenever someone wants a new cat, kitten, NPC, friend, breed, or fairy-tale or magic character in the game, sends a picture of a cat and wants it "in the game", wants someone to live on an island, in a tower or on a castle, wants the player's cat to turn into something, or wants to change how Kittycorn, Rapunzel, Merlin or another character looks or behaves, even if they never say "character" or "NPC".
---

# Add a character

Every cat is built by code from a small file of sliders and colours; there are no imported
models. So most of the work is looking at pictures of her and correcting them, and most of
the trouble comes from the places that have to be told about her. This page is the order
that worked for Rapunzel and Kittycorn, with the mistakes made on the way. ("She" is the new
character, whoever that is.)

Read next to it: `docs/KITTEN_MODELS.md` (how cats are built) and, in
`docs/WORLD_BUILDING.md`, "Testing", "Nothing is half in the ground" and "Nothing flickers".

The player is about five and plays on a Galaxy Tab S9. That settles most choices: big, soft,
puffy 3D shapes, a picture on the button instead of a sentence, nothing that can go wrong
for good, and nothing that makes the game stop for a moment.

Work on a branch from the latest `main`. The folder the owner plays from may hold changes that
were never committed, so use a worktree and leave that folder alone.

## 1. Choose the smallest kind that does it

| Wanted | Make | Look at |
|---|---|---|
| Another friend to meet | An `NpcKitten` node in a scene: breed, name, clothes, pose. No code. | Pebble in `world/islands/beach_bay.tscn` |
| Another cat to play as | A `.tres` in `kittens/breeds/` | `siamese.tres` |
| Someone special, with a look of her own | A `.tres` in `kittens/npc/` and an `NpcKitten` | `rapunzel.tres` |
| A special friend with a home and something to do | The above, plus a home and an `Interactable` (steps 3 and 4) | `world/landmarks/kittycorn_garden.gd`, `kittycorn_magic.gd` |
| A lost kitten to rescue | An entry in `RescueKitten.CATALOG` (one per island) | `world/npc/rescue_kitten.gd` |

**`breeds/` or `npc/`?** Whatever is in `kittens/breeds/` appears by itself in the mirror and
the cat maker, and as random kittens roaming every island. Somebody there is only one of
belongs in `kittens/npc/`.

**Body parts no cat has yet (a horn, a mane, very long hair): will the player ever look like
that?**
- *Yes:* they have to be part of the cat's one mesh, like `KittycornParts`, switched on by a
  property of `KittenBreed`. Then they work in races, menus, pictures and every animation.
- *No:* her home can hang them on a bone (`Rapunzel._put_on_hair()`), which is much less work.

Deciding this late means building the parts twice.

## 2. Get her look right first

1. If there is a picture, write down what makes her *her* (Kittycorn: chubby, lilac, rainbow
   horn, heart on the forehead, big round eyes, hooves, curly pastel mane) and check every
   sheet against that list. Keep the picture itself out of the repo.
2. Copy the closest `.tres`, change the sliders, and photograph her:

   ```bash
   godot --path . --resolution 400x300 -s res://tools/cat_studio.gd -- --breed=NAME --shot=cat.png
   ```

   Open the sheet, list everything that is off, fix it, and take it again. Expect several
   rounds. `--cells=all` shows every pose; `--fur=1` shows her as the tablet does.
3. Check her in clothes with `--looks=ID,ID+ID` (or `tools/wear_sheet.tscn --breed=NAME`).
   Hats, shoes, collars and wings all have to fit if the player can look like her.

Watch out for:

- **Colours change in the game.** The studio light is kind. Outside, half of her is in the
  blue shade of the sky: soft lilac turned dark violet, and golden wings looked white. Judge
  colours in the game, by day, at sunset and at night. Kittycorn's fur, lids, nose, eyes and
  hooves each got some light of their own, turned down at night by the global shader
  parameter `daylight`. Treat all the parts alike, or the closed eyelids stay blue.
- **The coat shader belongs to every cat.** In `kitten_coat()` the `out` values have to be set
  for all of them. Losing one line, `emission = vec3(0.0);`, made every ordinary cat glow
  yellow. After any shader change photograph a ginger, a white and a black cat too.
- **Hair looks thin from the front and stringy from the side.** Use wide, overlapping, wavy
  locks whose tips come together in full curls. Keep their colours strong, because shine and
  glow wash pastels out to white.
- **Long fur swallows things.** Collars, pendants and frilly dresses sank into it. Choose her
  clothes by looking at them, not by their names.
- **Things that stick up get speared.** Closed hats went through the horn, so
  `OutfitBuilder.OVER_HORN` tucks it away. A name tag, the bubble over her head and the menu
  portrait need more room as well (see `horn_tip` in `npc_kitten.gd` and `ui_stage.gd`).
- **Tails and hair go through the floor** when she sits, loafs, sleeps or flies.
- **Numbers are saved, not names.** Scenes, `.tres` files, saves and baked pictures store
  enum values as numbers. Add to the *end* of `Pattern`, `SkinType`, `Anim` and
  `Interactable.Icon`, never in the middle.
- **Her cost.** `tools/test_kitten_build.gd` prints it. An ordinary cat is 7,400 vertices and
  20 ms; Kittycorn is 22,600 and 60 ms. That is fine for one of her, not for a crowd.

## 3. Give her a place

A friend without a home is one node. On an island, put it directly under the island's root
(and her `.tres` as an `[ext_resource]` at the top; the script is already there):

```
[node name="Pebble" type="Node3D" parent="."]
transform = Transform3D(-0.787, 0, -0.618, 0, 1, 0, 0.618, 0, -0.787, 9.119, 1.6, -12.416)
script = ExtResource("10_npc_ki")
breed = ExtResource("11_calico")
display_name = "Pebble"
pose = 4
outfit = PackedStringArray("sunglasses_coal", "sun_hat_bubblegum")
metadata/snap = true
```

`pose` is 3 to sit (if left out), 4 to loaf, 5 to sleep. `metadata/snap` stands her on the
ground, but only as a child of an island's root. In the hub, give her the right height yourself.

A home is a `Node3D` under the landmark with her `NpcKitten` ("Cat") in the scene and
everything else built in code. Copy the bones of `KittycornGarden`:

- `var prebuilt := false`, a `build()`, and `if not prebuilt: build()` in `_ready()`. Add the
  class to the list in `Island.prepare()`. Otherwise it is built in one frame and the island
  freezes the game as it arrives.
- `build()` then runs on a worker thread, outside the tree. It can't use `get_tree()`,
  `global_transform` or anything that is already in the game.
- Place and size "Cat" in `_enter_tree()`, before her `_ready()` uses it.
- Make her bigger than the player's cat. Rapunzel is 1.3, Kittycorn 1.4.

Watch out for:

- **What stands in front of her.** The race gate, then a tree, stood in front of Rapunzel's
  hair. `Island._plan_ground()` is where to level the ground, claim the place (`_taken`) and
  keep trees out of the view (`open_view`); roaming kittens keep off what is in
  `KittenCrowd.avoid`. Look from where the player arrives, at cat height.
- **The camera.** On a roof it swung outside, so columns hid her. `Landmark.roof_radius` and
  `roof_yaw` keep it in front. Put columns and lamps on `Layers.PLATFORM`, which the camera
  passes through, and roofs on `Layers.HIGH`.
- **Turned parents.** What she lives on is usually turned. Convert into her parent's space
  before setting an angle, as `NpcKitten._face()` does; a world angle made Kittycorn turn her
  back on the player.
- **The ground is hilly and nothing may be half in it.** Level it, and keep two surfaces at
  least 2 cm apart or they shimmer.
- **The world's material paints.** Pale, level surfaces got snow on them. Use
  `world/landmarks/soft_paint.gdshader` for clean toy colours (alpha below 1 makes a lamp),
  `MeshKit.jitter = 0` for smooth ones, and `MeshKit.ball()` for squashed balls, because
  `sphere()` looks faceted when squashed.
- **Night.** It is dark up there. Give her one or two lamps in the group `night_lights`, with
  `distance_fade_enabled`. The tablet draws at most 8 lights on one mesh.
- **From far away.** If her home changes the outline of the island, change `DistantIsland` too.
- **See-through things and the sea.** The sea is drawn over see-through things in front of it.
  Raise the thing (`UiTheme.tag3d()` does it for name tags). Don't lower the sea: then
  jellyfish shine through it.

## 4. Give her something to do

A child wants to *do* something with her: be lifted up, be turned into something, get a
present. That is an `Interactable`: `begin()`, `drive()` every physics frame, `finish()`.

- She should notice the player: turn, wave, meow, look happy. `KittycornGarden._greet()` does
  it once, then waits, so that it doesn't nag.
- **A new button picture** goes to the end of `Interactable.Icon`, is drawn in
  `TouchControls.draw_icon()`, and gets a word or two for the gamepad in
  `Hud._prompt_label_for()`. "Invalid polygon data" in the log means Godot could not fill a
  shape, because it crosses itself or is drawn too small.
- **A present** goes through `RewardPop.spawn()`, once (`Game.owned`). If she gives something
  that changes how the cat moves, ignore `p.ai_active`, or the test bots pick it up and fly off.

Watch out for:

- **It can stop at any moment:** a menu, an island that unloads, a jump. `finish()` has to put
  everything right from every point in between: effects hidden, the camera given back
  (`vista(yaw, 0.0)`), and the cat wholly one thing or the other.
- **Once means a flag.** "No cloud there, so make one" made a second cloud after the first had
  burst. Keep a `_wrapped` and reset it in `begin()`.
- **Two buttons in one place.** The closest zone wins (`best_interactable()`), and petting her
  is one too. Keep the middles apart, and let each zone end before the other's middle.
- **Nothing heavy in the middle.** Call `Kitten.warm(breed)` while the player is still walking
  up, for whatever she will turn into.
- **Show both faces.** Use `FollowCamera.vista()` to see the two from the side. Rapunzel's
  braid hid the cat that was sliding down it.
- **No white flash and no flicker.** Let light swell and fade.

### If the player's cat changes

Getting her own cat back matters more to a child than the magic does. Keep the look and the
clothes from before (`Game.before_magic`), give them back exactly, and leave on what she put
on in between. Anything new in `Game` has to be in both the saving and the loading, and an
old save won't have it. Think of the cat maker, the mirror and the morph pads as well: they
change her too.

## 5. Tell the rest of the game

Search for `kittycorn` (any case) in `world/`, `kittens/` and `tools/`, and go through the
hits. These are the ones that get forgotten:

- [ ] Load her through `KittenBreed.path_of(NAME)`, never from a path with `breeds/` in it. It
      looks in both folders, and makes `--breed=NAME` work.
- [ ] `MagicMirror.choices()`, if she can be chosen once she has been met. Put her first: a
      small child won't scroll.
- [ ] `UiPictures.bake_all()` for her portrait, and a line in `tools/bake_pictures.sh` that
      plays her scene, for new buttons. Then make the book again:
      `GODOT=... bash tools/bake_pictures.sh NEWFOLDER`. It takes some minutes and opens
      windows. `--picturemiss` after any windowed run lists what is missing.
- [ ] New clothes go in `OutfitCatalog` and `outfit_shapes_*.gd`. The number of items stands
      in the README and in several places in `docs/`, so search for the old number.
- [ ] `GroundScan.ROOM`, if the thing needs free room round it.

## 6. A test of her own, and a film

Write `world/debug/NAME_test.gd` like `kittycorn_test.gd`. It plays with the real controller
(`ai_move`, `ai_action`, `ai_jump`) and prints PASS or FAIL for walking up, the thing itself,
the present, saving and loading, stopping halfway, petting, and running at every edge. It has
a `film()` that saves a picture every 15 ticks.

The flag has to go in three places in `world/home_meadow.gd`: the list at the top,
`_apply_args()`, and `_should_skip_startup_creator()`. Without the last one the cat maker
opens on top of the test.

```bash
godot --headless --import --path .        # after adding a class_name or a shader; makes the .uid files, which are committed
godot --headless --path . --fixed-fps 60 -- --fresh --skip-creator --NAMEtest
godot --path . --resolution 1280x800 -- --fresh --skip-creator --NAMEfilm=NEWFOLDER
godot --headless --path . -s res://tools/film_sheet.gd -- --dir=NEWFOLDER --shot=film.png --every=4
```

**Look at the film.** The first Kittycorn test passed nearly everything while the film showed
eight things wrong: a second cloud, her back to the player, a column in the way, a name on
her horn, fur of the wrong colour. Tests don't see ugly.

Look at her by day, with `--sunset` and with `--night`; close up, from where the player
arrives, from the ground and from the sea; with `--fur=1` in the studio; and in the cat maker,
the wardrobe and the winners' podium if she can be played:

```bash
godot --path . --resolution 1600x1000 -- --fresh --skip-creator --noui --island=sky_castle --at=top --night --frames=200 --cam=X,Y,Z,TX,TY,TZ --shot=out.png
```

`--cam` is from where to where, in world coordinates. Where an island lies is in
`world/home_meadow.tscn` under `Horizon`, so add that to her place in the island's scene.

## 7. Run what she could have broken

Flags (`--groundscan`) go after `godot --headless --path . --fixed-fps 60 -- --fresh --skip-creator`,
tools (`tools/...`) after `godot --headless --path .`, with `-s` before a `.gd`. "Windowed" means
without `--headless`.

| You touched | Run |
|---|---|
| Anything | her own test, `res://tools/check_scripts.tscn`, `--groundscan`, `--overlapscan`, `--strolltest` |
| An island or a landmark | `--arrivetest` (windowed), `--island=ID --bot --quit`, `--flytest` |
| The cat's mesh, coat or poses | `-s res://tools/test_kitten_build.gd`, `-s res://tools/test_outfits.gd`, `--racetest`, `--creatortest`, `--wardrobetest` |
| `NpcKitten`, the player or the camera | `--wave1test`, `--schooltest`, `--activitytest`, `--hairtest`, `--kittycorntest`, `--racebot=all` |
| Buttons or menus | `--menutaptest`, `--controllertest` |

- Don't leave out `--fixed-fps 60`. Without it `--strolltest` takes many minutes and can report
  camera jerks that aren't there.
- Don't measure frames (`--arrivetest`, `--perf`) while other copies of the game are running.
- A test that fails once: run it again a few times, and on `main`, before calling it a fluke.
- Messages about leaked RIDs and resources "still in use at exit" are harmless. `SCRIPT ERROR`
  never is.
- On Windows use Godot's `_console.exe`, or nothing is printed. `--position 6000,40` before
  the `--` keeps its windows out of sight.

## 8. Finish

1. Docs: the character in `README.md` (one line), `docs/WORLD_BUILDING.md` (how she works and
   her test), `docs/KITTEN_MODELS.md` (if she has a breed or parts of her own) and
   `docs/ISLANDS_PLAN.md` (who lives where), with a picture in `docs/images/`.
2. Open a pull request. Merge it only when the owner says so.
3. The APK for the tablet: run `build-android.yml` on the branch. It replaces `latest-dev`.
4. Tell the owner in plain words where she lives, **how to get there** (the Sky Castle only
   opens at 20 golden yarn balls), what the button does and what is kept. Send pictures, and
   say what has not been tried on the tablet.

When something new goes wrong with the next character, add it here.

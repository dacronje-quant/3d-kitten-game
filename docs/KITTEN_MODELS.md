# Kitten Models

Every kitten in Whisker Isles is built procedurally at runtime from one shared rig.
There are no imported meshes or textures. A breed is a small `.tres` file of sliders
and colours, so adding a breed, a rescued kitten or a random AI friend is pure data.

![Kitten gallery](images/kitten_gallery.png)

## Run it

Open the project in Godot 4.7+, open `res://demo/kitten_showcase.tscn` and press **F6**
(Play Scene). The project's main scene is now the Home Meadow hub ([World Building](WORLD_BUILDING.md)).

- Drag to orbit, scroll or pinch to zoom.
- Tap a kitten to open the **Kitten Maker**. Every slider edits that kitten live.
- **Save .tres** writes the kitten to `user://kitten_maker/`. Copy the file into
  `res://kittens/breeds/` to make it a permanent breed.
- **Random** creates a new natural-looking kitten. **Fur** switches the shell quality.

![Kitten Maker](images/kitten_maker.png)

## What's included

| Breed | Look | Shows off |
|---|---|---|
| Snowy | White, odd eyes (blue and gold) | heterochromia |
| Midnight | Black, amber eyes | solid coat, dark pads |
| Tuxedo | Black with bib, socks and blaze | `white_amount` with clean edges |
| Russian Blue | Plush blue-grey, emerald eyes | dense short fur, slim body |
| Patches | White with random dark patches | `white_patchiness` |
| Ginger Tabby | Marmalade mackerel tabby | stripes, forehead M, tail rings |
| Siamese | Cream with seal points | colourpoint, almond eyes, big ears |
| Calico | Ginger and black patches on white | tortie plus white spotting |
| Persian | Cream cloud, flat face | `face_flat`, long droopy fur, ruff |
| Maine Coon | Big brown tabby | ear tufts, mane, plume tail, `size` |
| Scottish Fold | Silver tabby | `ear_fold`, owl-round face |
| Super Fluffy | Round peach cotton-cloud | maximum fluff, `belly_lighten` |
| Birman | Lilac point, sapphire eyes, white gloves | `white_gloves` with rear-leg laces |
| Bengal | Rosettes on gold | spotted pattern |
| Sphynx | Hairless, huge ears | `fur_length = 0` |
| Munchkin | Short legs, blue-cream tortie | `leg_length` |
| Galaxy Kitty | Starlight skin | special skins |

Two story cats live in `kittens/npc/` and use the same rig.

| Story cat | Look | Special details |
|---|---|---|
| Kittycorn | Lilac, with a rainbow horn and heart, hooves, a long pastel mane and tail | `kittycorn` |
| Rapunzel | Cream coat, green eyes and golden curls | Hair and flower crown attached by `world/landmarks/rapunzel.gd` |

`kittycorn = true` on any breed adds the horn, hooves, lashes, mane and tail
(`KittycornParts`, two more surfaces of the same skinned mesh), round pupils, and the heart,
cheeks and brows in the coat shader. Part of her colour is her own light, so that lilac stays
lilac in the blue shade; the global shader parameter `daylight` (see `DayNight`) turns that
down at night. Hats in `OutfitBuilder.OVER_HORN` tuck the horn away.

The special skins are Galaxy, Rainbow, Golden, Glow, Candy, Snowflake and Sparkle.
Any skin works on any breed (`skin` in the Special Skin group).

## Architecture

```
kittens/
  kitten_breed.gd       KittenBreed (Resource): all the knobs. Data only.
  kitten_builder.gd     KittenBuilder: breed -> 28-bone rig + skinned ArrayMesh with simpler
                        versions of it for far away
  kittycorn_parts.gd    KittycornParts: horn, hooves, lashes, mane and tail of a Kittycorn
  kitten.gd             Kitten (Node3D): builds itself, shell fur, procedural animation
  shaders/
    kitten_coat.gdshaderinc   coat patterns, white spotting, skins, mouth, toe beans
    kitten_fur_base.gdshader  skin / fur-root pass
    kitten_fur_shell.gdshader one fur shell (chained N times via next_pass)
    kitten_eye.gdshader       iris, slit pupil, catch-lights, eyelids and blink
    kitten_nose.gdshader, kitten_whisker.gdshader
    kittycorn_horn.gdshader, kittycorn_mane.gdshader
  breeds/*.tres         17 ready-made breeds
  npc/*.tres            Kittycorn and Rapunzel
demo/kitten_showcase.*  gallery + Kitten Maker
tools/test_kitten_build.gd  headless smoke test for every breed
```

### How it looks this good without art

- **One sculpted body.** The torso, neck, legs and tail are lofted tubes with smooth
  profiles. The head is a sphere shaped by one function, `KittenBuilder.head_surface()`,
  which adds bumps for the cheeks, muzzle, whisker pads, chin, brow and eye sockets.
  Ears are concave cones with an inner-ear mask, an optional fold and lynx tufts.
  Paws have toe grooves and pink beans underneath.
- **Shell fur.** The skinned mesh is drawn again for 8, 14 or 22 shells via `next_pass`.
  Skinning runs once, so the shells are cheap. Strands live in rest-pose space, so the
  fur moves with the body. A per-vertex fur-length map keeps faces short and lets
  cheeks, ruffs and tails get fluffy. Distant strands fade into a soft coat instead
  of sparkling.
- **Shader coats.** Patterns are evaluated in rest-pose space from per-vertex masks
  baked by the builder: underside, colour-point, stripe coordinate, dorsal line, AO and
  tail tip. So stripes wrap the legs, rings go round the tail, and tuxedo bibs land in
  the right place on every body shape. `coat_seed` gives each kitten unique markings.
- **Eyes and expressions.** Each curved cornea fits the cheek and brow. The shader
  moves the iris when the kitten glances, keeping the eyelids and lashes in place.
  Kittycorn's lashes follow `KittenBuilder.eye_point()`. The builder also calculates
  the clearance for glasses from the shape of both eyes.
- **Black cats keep their shape.** `coat_light()` gives dark fur a cool gloss, and a cat
  that is black all over gets light lips (`Kitten._mouth_color()`), so her smile shows.
- **Soft things follow through.** Tail and ears hang on little springs
  (`Kitten._follow_through()`): they lag behind when she sets off, swing past when she
  stops or lands, and settle.

## Using kittens in game code

```gdscript
var kitten := Kitten.new()
kitten.breed = load("res://kittens/breeds/calico.tres")
kitten.fur_quality = 1            # 0 off, 1 mobile (Tab S9), 2 default, 3 hero shots
add_child(kitten)

kitten.anim = Kitten.Anim.WALK    # IDLE, WALK, RUN, SIT, LOAF, SLEEP, JUMP
kitten.gait_speed = velocity.length() / 0.35
kitten.look_target = $Camera3D    # or kitten.look_at_point(pos)
kitten.meow()
kitten.slow_blink()
```

- The kitten faces **+Z** (`Vector3.MODEL_FRONT`). Its paws sit at the node origin, and
  `breed.size` scales the internal model, not the node.
- Pose changes blend over 0.28 s. Breathing, blinking, glances, ear twitches and tail
  sway play on top of every state (`alive = false` turns them off).
- Sitting is solved per breed, so a Munchkin and a Maine Coon both land with their rump on
  the ground and their front paws planted.
- **AI and rescued kittens:** `breed.varied(rng)` returns a subtly different copy
  (size, chubbiness, colours, unique markings). `KittenBreed.random()` returns a
  completely new kitten.
- **Save files:** `breed.to_dict()` and `KittenBreed.from_dict()` round-trip through
  the saved games (`user://save_1.json` .. `save_3.json`).

### Attaching outfits

All breeds share the same skeleton, so a hat made for one fits them all:

```gdscript
var hat_mount := BoneAttachment3D.new()
hat_mount.bone_name = "head"     # also: neck, chest, tail_5, front_paw_l, ...
kitten.skeleton.add_child(hat_mount)
hat_mount.add_child(preload("res://outfits/wizard_hat.tscn").instantiate())
```

Bones: `root, hips, spine, chest, neck, head, ear_l/r, eye_l/r,
front_upper/lower/paw_l/r, rear_upper/lower/paw_l/r, tail_0..tail_5`.
Positions depend on proportions, so read `kitten.info["head_radius"]` to size hats.

## Extending

- **New breed:** duplicate any `.tres` in `kittens/breeds/` and tweak it in the
  inspector. A `Kitten` in an editor scene rebuilds live as you drag the values (`@tool`).
  You can also design one in the Kitten Maker and save it.
- **New slider:** add an `@export_range` to `KittenBreed` and read it in `KittenBuilder`.
  If it only affects the shaders, add it to `MATERIAL_PROPS` and pass it in
  `Kitten.refresh_materials()`. The Kitten Maker picks it up automatically.
- **New coat pattern:** add it to `KittenBreed.Pattern` and add a branch in
  `kitten_coat()` in `kitten_coat.gdshaderinc`.
- **New skin:** add it to `KittenBreed.SkinType` and add a branch at the end of `kitten_coat()`.
- **New animation:** add an `Anim` value and a `_pose_*()` function in `kitten.gd`
  that writes bone rotations, offsets and scales. Blending and the life layer come free.

## Performance

The standard mesh has 7,446 vertices and 14,720 triangles. Kittycorn has 22,641
vertices and 41,798 triangles including her mane and horn. These counts exclude
outfits and additional fur passes. For the Galaxy Tab S9, use `fur_quality = 1`
(8 shells) for the player and AI kittens. Use `2` in wardrobe close-ups and `0`
for distant kittens.

What keeps a meadow full of kittens cheap (all by itself, nothing to set):

- **Simpler meshes** further off; Godot picks one by the size on screen.
- **Less fur** further off: all shells, then half, then just the one that shows
  (`_trim_coat()`).
- **Fewer poses**: a kitten that is small in the picture gets a new pose 40, 24 or 13 times a
  second, one outside it about 5 times (`_look_from_camera()`). Only the bones that moved are
  sent on.

Run the smoke test to check the meshes, glasses clearance and all 16 poses on
each breed and both story cats.

```powershell
godot --headless --path . --script res://tools/test_kitten_build.gd
```

Capture a close-up in the showcase.

```powershell
godot --path . res://demo/kitten_showcase.tscn -- --shot=shot.png --focus=siamese --anim=sit --yaw=20 --noui --solo
```

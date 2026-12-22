@tool
class_name KittenBreed
extends Resource
## Every knob that defines a kitten: body shape, head, fur, coat and special skin.
##
## A breed is just data. Save one as a .tres in res://kittens/breeds/ and it shows
## up in the showcase. The Kitten Maker sliders edit these same properties, and
## rescued or AI kittens are variations of them (see [method varied]).
## Properties listed in [constant MATERIAL_PROPS] only touch shaders, so changing
## them is instant. Everything else rebuilds the mesh, which takes a few milliseconds.

enum Pattern { SOLID, TABBY, SPOTTED, TORTIE, COLORPOINT }
enum SkinType { NATURAL, GALAXY, RAINBOW, GOLDEN, GLOW, CANDY, SNOWFLAKE, SPARKLE }

const MATERIAL_PROPS: PackedStringArray = [
	"fur_length", "fur_density", "fur_softness",
	"pattern", "base_color", "secondary_color", "white_color", "white_amount",
	"white_patchiness", "white_gloves", "pattern_scale", "pattern_contrast", "belly_lighten", "coat_seed",
	"eye_color_left", "eye_color_right", "pupil_size", "eye_almond", "nose_color",
	"paw_pad_color", "inner_ear_color", "whisker_color", "skin", "skin_color", "skin_intensity",
]

@export var display_name := "Kitten"
@export_multiline var description := ""
## Lower numbers come first in menus and the showcase line-up.
@export var sort_order := 100

@export_group("Body")
@export_range(0.5, 1.8, 0.01) var size := 1.0
@export_range(0.75, 1.35, 0.01) var body_length := 1.0
@export_range(0.0, 1.0, 0.01) var chubby := 0.35
@export_range(0.5, 1.35, 0.01) var leg_length := 1.0
@export_range(0.7, 1.4, 0.01) var leg_thickness := 1.0
@export_range(0.0, 1.5, 0.01) var tail_length := 1.0
@export_range(0.6, 1.6, 0.01) var tail_thickness := 1.0

@export_group("Head")
@export_range(0.8, 1.35, 0.01) var head_size := 1.0
@export_range(0.85, 1.25, 0.01) var head_width := 1.0
@export_range(0.0, 1.0, 0.01) var cheeks := 0.5
@export_range(0.0, 1.0, 0.01) var muzzle := 0.5
@export_range(0.0, 1.0, 0.01) var face_flat := 0.0
@export_range(0.7, 1.5, 0.01) var eye_size := 1.0
@export_range(0.0, 1.0, 0.01) var eye_almond := 0.15
@export_range(0.5, 1.6, 0.01) var ear_size := 1.0
@export_range(0.7, 1.4, 0.01) var ear_width := 1.0
@export_range(0.0, 1.0, 0.01) var ear_pointiness := 0.5
@export_range(0.0, 1.0, 0.01) var ear_spread := 0.4
@export_range(0.0, 1.0, 0.01) var ear_fold := 0.0
@export_range(0.0, 1.0, 0.01) var ear_tufts := 0.0
@export_range(0.0, 1.5, 0.01) var whisker_length := 1.0
@export_range(0.6, 1.5, 0.01) var nose_size := 1.0

@export_group("Fur")
## 0 means hairless (Sphynx); 1 means a full Persian coat.
@export_range(0.0, 1.0, 0.01) var fur_length := 0.35
@export_range(0.4, 1.6, 0.01) var fur_density := 1.0
## How much long fur droops with gravity.
@export_range(0.0, 1.0, 0.01) var fur_softness := 0.35
## Neck mane and cheek floof.
@export_range(0.0, 1.0, 0.01) var ruff := 0.2
@export_range(0.0, 1.0, 0.01) var tail_fluff := 0.25

@export_group("Coat")
@export var pattern: Pattern = Pattern.SOLID
@export var base_color := Color(0.93, 0.6, 0.3)
## Stripes, spots, tortie blotches or colourpoint colour.
@export var secondary_color := Color(0.55, 0.28, 0.1)
@export var white_color := Color(0.98, 0.97, 0.95)
## White spotting: 0 = none, ~0.15 socks, ~0.45 tuxedo, ~0.7 van.
@export_range(0.0, 1.0, 0.01) var white_amount := 0.0
## 0 = clean tuxedo edges, 1 = random patches.
@export_range(0.0, 1.0, 0.01) var white_patchiness := 0.0
## White paws only (Birman gloves, Snowshoe and mitted Ragdoll). Height of the white
## on the legs. Rear legs get Birman-style "laces" up the back.
@export_range(0.0, 1.0, 0.01) var white_gloves := 0.0
@export_range(0.5, 2.0, 0.01) var pattern_scale := 1.0
@export_range(0.0, 1.0, 0.01) var pattern_contrast := 0.85
@export_range(0.0, 1.0, 0.01) var belly_lighten := 0.3
## Different seeds give every kitten of a breed its own unique markings.
@export var coat_seed := 0

@export_group("Details")
@export var eye_color_left := Color(0.35, 0.75, 0.95)
@export var eye_color_right := Color(0.35, 0.75, 0.95)
@export_range(0.0, 1.0, 0.01) var pupil_size := 0.45
@export var nose_color := Color(0.93, 0.56, 0.6)
@export var paw_pad_color := Color(0.93, 0.58, 0.63)
@export var inner_ear_color := Color(0.96, 0.66, 0.68)
@export var whisker_color := Color(0.97, 0.97, 0.95)

@export_group("Magic")
## A unicorn kitten: horn, mane, hooves, a rainbow heart (see KittycornParts).
@export var kittycorn := false

@export_group("Special Skin")
@export var skin: SkinType = SkinType.NATURAL
## Glow colour for the Glow skin and accent colour for the others.
@export var skin_color := Color(0.55, 1.0, 0.75)
@export_range(0.0, 2.0, 0.01) var skin_intensity := 1.0


## The file of a breed by its short name: one of the kittens she can choose, or one only
## a friend has (Kittycorn).
static func path_of(slug: String) -> String:
	var path := "res://kittens/breeds/%s.tres" % slug
	return path if ResourceLoader.exists(path) else "res://kittens/npc/%s.tres" % slug


## Maximum shell displacement before the local length mask is applied.
## Garments use the same measurement as the fur shader.
func fur_metres() -> float:
	if fur_length <= 0.01:
		return 0.0
	return (0.002 + 0.019 * fur_length) * clampf(1.0 / maxf(size, 0.01), 0.75, 1.0)


func is_material_prop(prop: StringName) -> bool:
	return MATERIAL_PROPS.has(String(prop))


## Storage property names only (no groups or categories).
func editable_props() -> PackedStringArray:
	var out := PackedStringArray()
	for p in get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and p.usage & PROPERTY_USAGE_STORAGE:
			out.append(p.name)
	return out


func geometry_hash() -> int:
	return _hash_props(false)


func material_hash() -> int:
	return _hash_props(true)


func _hash_props(material: bool) -> int:
	var values := []
	for prop in editable_props():
		if MATERIAL_PROPS.has(prop) == material:
			values.append(get(prop))
	return hash(values)


## Plain dictionary form for save files (user://save_1.json .. save_3.json).
func to_dict() -> Dictionary:
	var d := {}
	for prop in editable_props():
		var value: Variant = get(prop)
		d[prop] = value.to_html() if value is Color else value
	return d


static func from_dict(d: Dictionary) -> KittenBreed:
	var k := KittenBreed.new()
	for prop in k.editable_props():
		if not d.has(prop):
			continue
		var cur: Variant = k.get(prop)
		if cur is Color:
			k.set(prop, Color.html(str(d[prop])))
		elif cur is int:
			k.set(prop, int(d[prop]))
		else:
			k.set(prop, d[prop])
	return k


## A copy of this breed with small natural differences, such as for AI kittens
## or rescued kittens. [param amount] is between 0 and 1.
func varied(rng: RandomNumberGenerator, amount := 0.35) -> KittenBreed:
	var k: KittenBreed = duplicate()
	k.coat_seed = rng.randi_range(0, 9999)
	k.size = clampf(size * rng.randf_range(1.0 - 0.12 * amount, 1.0 + 0.12 * amount), 0.5, 1.8)
	k.chubby = clampf(chubby + rng.randf_range(-0.25, 0.25) * amount, 0.0, 1.0)
	k.head_size = clampf(head_size + rng.randf_range(-0.08, 0.08) * amount, 0.8, 1.35)
	k.eye_size = clampf(eye_size + rng.randf_range(-0.12, 0.12) * amount, 0.7, 1.5)
	k.cheeks = clampf(cheeks + rng.randf_range(-0.3, 0.3) * amount, 0.0, 1.0)
	k.tail_length = clampf(tail_length + rng.randf_range(-0.15, 0.15) * amount, 0.0, 1.5)
	k.white_amount = clampf(white_amount + rng.randf_range(-0.12, 0.12) * amount, 0.0, 1.0) if white_amount > 0.02 else 0.0
	k.base_color = _jitter_color(base_color, rng, 0.05 * amount)
	k.secondary_color = _jitter_color(secondary_color, rng, 0.05 * amount)
	return k


static func _jitter_color(c: Color, rng: RandomNumberGenerator, amount: float) -> Color:
	return Color(
		clampf(c.r + rng.randf_range(-amount, amount), 0.0, 1.0),
		clampf(c.g + rng.randf_range(-amount, amount), 0.0, 1.0),
		clampf(c.b + rng.randf_range(-amount, amount), 0.0, 1.0))


## A completely random but natural-looking kitten.
static func random(rng: RandomNumberGenerator = null) -> KittenBreed:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var coats := [
		[Color(0.95, 0.6, 0.27), Color(0.7, 0.32, 0.1)],    # ginger
		[Color(0.08, 0.07, 0.08), Color(0.2, 0.17, 0.16)],  # black
		[Color(0.5, 0.53, 0.6), Color(0.3, 0.32, 0.38)],    # blue
		[Color(0.62, 0.47, 0.32), Color(0.22, 0.14, 0.08)], # brown
		[Color(0.74, 0.74, 0.76), Color(0.2, 0.2, 0.22)],   # silver
		[Color(0.98, 0.92, 0.8), Color(0.85, 0.64, 0.42)],  # cream
		[Color(0.45, 0.3, 0.22), Color(0.2, 0.12, 0.08)],   # chocolate
		[Color(0.97, 0.96, 0.94), Color(0.8, 0.78, 0.78)],  # white
	]
	var eyes := [Color(0.35, 0.72, 1.0), Color(0.45, 0.82, 0.35), Color(0.98, 0.7, 0.18),
		Color(0.92, 0.5, 0.15), Color(0.75, 0.85, 0.3)]
	var k := KittenBreed.new()
	var coat: Array = coats[rng.randi() % coats.size()]
	k.display_name = "Mystery Kitty"
	k.base_color = coat[0]
	k.secondary_color = coat[1]
	k.pattern = rng.randi_range(0, 4) as Pattern
	if k.pattern == Pattern.TORTIE:
		k.base_color = Color(0.95, 0.6, 0.27)
		k.secondary_color = Color(0.1, 0.08, 0.08)
	elif k.pattern == Pattern.COLORPOINT:
		k.base_color = Color(0.96, 0.91, 0.82)
	k.white_amount = [0.0, 0.0, 0.15, 0.42, 0.62][rng.randi() % 5]
	k.white_patchiness = rng.randf_range(0.0, 0.8)
	k.coat_seed = rng.randi_range(0, 9999)
	var eye: Color = eyes[rng.randi() % eyes.size()]
	k.eye_color_left = eye
	k.eye_color_right = eye if rng.randf() > 0.08 else eyes[rng.randi() % eyes.size()]
	k.size = rng.randf_range(0.85, 1.2)
	k.chubby = rng.randf_range(0.1, 0.8)
	k.leg_length = rng.randf_range(0.85, 1.15)
	k.head_size = rng.randf_range(0.95, 1.15)
	k.cheeks = rng.randf()
	k.muzzle = rng.randf_range(0.25, 0.75)
	k.eye_size = rng.randf_range(0.95, 1.3)
	k.ear_size = rng.randf_range(0.8, 1.25)
	k.ear_fold = 1.0 if rng.randf() < 0.1 else 0.0
	k.fur_length = rng.randf_range(0.15, 0.9)
	k.ruff = rng.randf() * k.fur_length
	k.tail_fluff = rng.randf() * k.fur_length
	return k

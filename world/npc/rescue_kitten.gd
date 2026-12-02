@tool
class_name RescueKitten
extends Interactable
## A hidden kitten tucked away on an island (inspired by Roblox Kitten Game's
## secret rescues). Tapping frees them with sparkles, pops a Roblox-style Badge
## banner, awards XP & coins, and invites them to live at Home Meadow.

## The level ground it needs.
const GROUND_RADIUS := 1.2

const CATALOG := {
	"home_meadow": {"id": "home_pebble", "name": "Pebble", "badge": "curiosity", "title": "Curiosity", "breed": "patches", "trap": "box", "angle": -145.0, "frac": 0.45},
	"beach_bay": {"id": "beach_coral", "name": "Coral", "badge": "sandcastle_saver", "title": "Sandcastle Saver", "breed": "calico", "trap": "bubble", "angle": 155.0, "frac": 0.62},
	"mushroom_forest": {"id": "mushroom_sprout", "name": "Sprout", "badge": "untangled", "title": "Untangled", "breed": "russian_blue", "trap": "vines", "angle": -155.0, "frac": 0.58},
	"candy_clouds": {"id": "candy_sprinkles", "name": "Sprinkles", "badge": "sweet_tooth", "title": "Sweet Tooth", "breed": "super_fluffy", "trap": "frosting", "angle": 165.0, "frac": 0.58},
	"snowy_peaks": {"id": "snow_frosty", "name": "Frosty", "badge": "snow_buddy", "title": "Snow Buddy", "breed": "snowy", "trap": "snow", "angle": 150.0, "frac": 0.62},
	"wizards_tower": {"id": "wizard_luna", "name": "Luna", "badge": "spellbound", "title": "Spellbound", "breed": "siamese", "trap": "bubble", "angle": -150.0, "frac": 0.58},
	"fairy_ballet": {"id": "fairy_twinkle", "name": "Twinkle", "badge": "starlight_step", "title": "Starlight Step", "breed": "birman", "trap": "vines", "angle": 155.0, "frac": 0.58},
	"jungle_forest": {"id": "jungle_kiwi", "name": "Kiwi", "badge": "jungle_explorer", "title": "Jungle Explorer", "breed": "bengal", "trap": "vines", "angle": 160.0, "frac": 0.60},
	"sky_castle": {"id": "sky_starlight", "name": "Starlight", "badge": "ascension", "title": "Ascension", "breed": "galaxy_kitty", "trap": "bubble", "angle": 160.0, "frac": 0.55},
}

const BADGE_ORDER: PackedStringArray = [
	"curiosity", "sandcastle_saver", "untangled", "sweet_tooth", "snow_buddy",
	"spellbound", "starlight_step", "jungle_explorer", "ascension",
]

@export var rescue_id := "home_pebble"
@export var kitten_name := "Pebble"
@export var badge_id := "curiosity"
@export var badge_title := "Curiosity"
@export var breed_slug := "patches"
@export var trap_kind := "box"

var _kitten: Kitten
var _trap: Node3D
var _tag: Label3D
var _hearts: CPUParticles3D
var _rescued := false
var _t := 0.0


func _init() -> void:
	icon = Icon.HEART
	active_icon = Icon.HEART
	zone_radius = 1.9
	prompt_height = 2.1


static func make_for_island(island_id: String) -> RescueKitten:
	if not CATALOG.has(island_id):
		return null
	var info: Dictionary = CATALOG[island_id]
	if Game.rescued.has(info.id):
		return null
	var r := RescueKitten.new()
	r.name = "Rescue_" + str(info.name)
	r.rescue_id = str(info.id)
	r.kitten_name = str(info.name)
	r.badge_id = str(info.badge)
	r.badge_title = str(info.title)
	r.breed_slug = str(info.breed)
	r.trap_kind = str(info.trap)
	return r


func _ready() -> void:
	# Moved or animated in _process, so not physics-interpolated (that would lag a tick).
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	super()
	if not Engine.is_editor_hint() and Game.rescued.has(rescue_id):
		queue_free()
		return
	_build_visuals()


func _build_visuals() -> void:
	_kitten = Kitten.new()
	var br := load("res://kittens/breeds/%s.tres" % breed_slug) as KittenBreed
	_kitten.breed = br if br else KittenBreed.random()
	_kitten.fur_quality = 1 if OS.has_feature("mobile") else 2
	_kitten.scale = Vector3.ONE * MoveMetrics.KITTEN_SCALE * 0.92
	_kitten.anim = Kitten.Anim.SIT
	add_child(_kitten, false, Node.INTERNAL_MODE_BACK)

	_trap = Node3D.new()
	add_child(_trap, false, Node.INTERNAL_MODE_BACK)
	var mk := MeshKit.new()
	match trap_kind:
		"vines":
			var vine := Color(0.28, 0.68, 0.34)
			var leaf := Color(0.45, 0.85, 0.42)
			for k in 8:
				var a := TAU * k / 8.0
				mk.cylinder(Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.45), Vector3(cos(a) * 0.72, 0.05, sin(a) * 0.72)), 0.08, 0.06, 1.15, 6, vine)
				mk.sphere(Transform3D(Basis.IDENTITY, Vector3(cos(a + 0.3) * 0.78, 0.65 + (k % 2) * 0.25, sin(a + 0.3) * 0.78)), 0.16, leaf, 3, 6)
			mk.make_instance(_trap, "Vines")
		"frosting":
			var pink := Color(1.0, 0.68, 0.84)
			var cream := Color(1.0, 0.95, 0.88)
			for k in 7:
				var a := TAU * k / 7.0
				mk.sphere(Transform3D(Basis.IDENTITY, Vector3(cos(a) * 0.78, 0.32, sin(a) * 0.78)), 0.38, pink if k % 2 == 0 else cream, 4, 8)
			mk.make_instance(_trap, "Frosting")
		"snow":
			var snow := Color(0.92, 0.96, 1.0)
			for k in 8:
				var a := TAU * k / 8.0
				mk.sphere(Transform3D(Basis.IDENTITY, Vector3(cos(a) * 0.75, 0.28, sin(a) * 0.75)), 0.4, snow, 4, 8)
			mk.make_instance(_trap, "Snow")
		"bubble":
			var mi := MeshInstance3D.new()
			var sp := SphereMesh.new()
			sp.radius = 0.95
			sp.height = 1.9
			mi.mesh = sp
			var mat := StandardMaterial3D.new()
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.albedo_color = Color(0.55, 0.85, 1.0, 0.36)
			mat.emission_enabled = true
			mat.emission = Color(0.55, 0.82, 1.0)
			mat.emission_energy_multiplier = 0.6
			mat.roughness = 0.1
			mi.material_override = mat
			mi.position.y = 0.78
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_trap.add_child(mi)
		_:
			# Cozy cardboard box!
			var card := Color(0.76, 0.58, 0.38)
			mk.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.32, 0.62)), Vector3(1.24, 0.64, 0.08), card)
			mk.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.32, -0.62)), Vector3(1.24, 0.64, 0.08), card)
			mk.box(Transform3D(Basis.IDENTITY, Vector3(0.62, 0.32, 0)), Vector3(0.08, 0.64, 1.24), card.darkened(0.06))
			mk.box(Transform3D(Basis.IDENTITY, Vector3(-0.62, 0.32, 0)), Vector3(0.08, 0.64, 1.24), card.darkened(0.06))
			mk.make_instance(_trap, "Box")

	_tag = Label3D.new()
	_tag.text = "Rescue " + kitten_name + "!"
	_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_tag.modulate = Color(1.0, 0.95, 0.72)
	_tag.outline_modulate = Color(0.35, 0.2, 0.42)
	_tag.position = Vector3(0, 1.65, 0)
	UiTheme.tag3d(_tag, 0.28, 46.0)
	add_child(_tag, false, Node.INTERNAL_MODE_BACK)

	if not Engine.is_editor_hint():
		_hearts = Seat.make_hearts()
		add_child(_hearts, false, Node.INTERNAL_MODE_BACK)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_t += delta
	if not _rescued and _kitten:
		_kitten.position.y = absf(sin(_t * 3.0)) * 0.08


func can_use(_p: KittenPlayer) -> bool:
	return not _rescued and rider == null


func begin(p: KittenPlayer) -> void:
	_rescued = true
	monitoring = false
	Game.rescue_kitten(rescue_id, badge_id, badge_title, kitten_name)
	Sfx.play("badge", global_position)
	Game.rumble(0.4, 0.6, 0.22)
	if _trap:
		var tw := create_tween()
		tw.tween_property(_trap, "scale", Vector3.ONE * 0.01, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.tween_callback(_trap.queue_free)
	if _kitten:
		_kitten.anim = Kitten.Anim.DANCE
		_kitten.meow()
	if _hearts:
		_hearts.global_position = global_position + Vector3.UP * 1.2
		_hearts.one_shot = true
		_hearts.restart()
		_hearts.emitting = true
	if _tag:
		_tag.text = kitten_name + " is free!"
	p.celebrate()
	p.end_activity()
	var bye := create_tween()
	bye.tween_interval(1.6)
	bye.tween_property(self, "scale", Vector3.ONE * 0.01, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	bye.tween_callback(queue_free)

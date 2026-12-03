@tool
class_name MagicMirror
extends Interactable
## The cottage's magic mirror: tap it to try the next coat (breed). Sparkles,
## a chime, and the choice is saved. (The full Kitten Maker wardrobe comes in a
## later milestone; this is the quick morph.)

@export var frame_color := Color(1.0, 0.82, 0.4)
@export var glass_color := Color(0.7, 0.86, 1.0)

static var _breeds: Array[String] = []
var _sparkle: CPUParticles3D


func _init() -> void:
	icon = Icon.MIRROR
	active_icon = Icon.MIRROR
	zone_radius = 1.4
	prompt_height = 2.6


func _ready() -> void:
	super()
	var mk := MeshKit.new()
	# Oval standing mirror facing local +Z.
	var b := Basis(Vector3.RIGHT, PI * 0.5)
	mk.cylinder(Transform3D(b.scaled(Vector3(0.7, 1.0, 1.0)), Vector3(0, 1.35, 0)), 0.62, 0.62, 0.1, 20, frame_color)
	mk.cylinder(Transform3D(b.scaled(Vector3(0.7, 1.0, 1.0)), Vector3(0, 1.35, 0.07)), 0.52, 0.52, 0.04, 20, glass_color)
	mk.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.35, -0.05)), Vector3(0.12, 0.7, 0.12), frame_color.darkened(0.15))
	mk.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.04, -0.05)), Vector3(0.8, 0.08, 0.5), frame_color.darkened(0.2))
	# A shine stripe on the glass.
	mk.box(Transform3D(Basis(Vector3.BACK, 0.6), Vector3(-0.12, 1.55, 0.1)), Vector3(0.08, 0.5, 0.01), Color(1, 1, 1))
	var mi := MeshInstance3D.new()
	mi.mesh = mk.commit()
	add_child(mi, false, Node.INTERNAL_MODE_BACK)
	if Engine.is_editor_hint():
		return
	_sparkle = CPUParticles3D.new()
	_sparkle.emitting = false
	_sparkle.one_shot = true
	_sparkle.amount = 40
	_sparkle.lifetime = 1.0
	_sparkle.explosiveness = 0.85
	_sparkle.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_sparkle.emission_sphere_radius = 0.6
	_sparkle.gravity = Vector3(0, 1.2, 0)
	_sparkle.initial_velocity_min = 0.5
	_sparkle.initial_velocity_max = 1.5
	var qm := QuadMesh.new()
	qm.size = Vector2(0.12, 0.12)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.albedo_color = Color(1.0, 0.92, 0.6)
	FxMat.sprite(qm, sm, "sparkle")
	_sparkle.mesh = qm
	_sparkle.local_coords = false
	add_child(_sparkle, false, Node.INTERNAL_MODE_BACK)


static func breed_paths() -> Array[String]:
	if _breeds.is_empty():
		var dir := "res://kittens/breeds/"
		var files: PackedStringArray = ResourceLoader.list_directory(dir)
		var list: Array = []
		for f in files:
			if f.ends_with(".tres") or f.ends_with(".res"):
				var b := load(dir + f) as KittenBreed
				if b:
					list.append([b.sort_order, b.display_name, dir + f])
		list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
		for e in list:
			_breeds.append(e[2])
	return _breeds


## The ones she can choose: a kittycorn once she has been one, and all the others.
static func choices() -> Array[String]:
	var list := breed_paths().duplicate()
	if Game.has_flag("kittycorn"):
		list.push_front("res://kittens/npc/kittycorn.tres")
	return list


func begin(p: KittenPlayer) -> void:
	var list := choices()
	if not list.is_empty():
		var i := list.find(Game.player_breed)
		var next := list[(i + 1) % list.size()]
		p.set_breed(next)
	_sparkle.global_position = p.global_position + Vector3.UP * 0.6
	_sparkle.restart()
	Sfx.play("sparkle", global_position)
	p.celebrate()
	p.end_activity()

class_name CritterToken
extends Node3D
## One step of a legendary's quest (CritterSpots.QUESTS): a glowing shell, fox-fire,
## paw print, egg crack, feather, golden flower or cloud. Touching it lights it for good
## (saved at once) with a rising note; when all of them are lit the legendary comes out.

const K := preload("res://world/critters/critter_kit.gd")
const TOUCH := 1.7

var critter_id := ""
var index := 0
var look := "shell"
var when := ""
## The climb platform it sits on, if any: hidden till that floor is conjured.
var perch_on: ClimbPlatform
var _lit := false
var _t := 0.0
var _mesh: Node3D
var _sparkle: CPUParticles3D
var _player: KittenPlayer
var _dn: DayNight


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_to_group("critter_tokens")
	_t = float(index) * 0.7
	_lit = int(Game.critter_steps.get(critter_id, 0)) & (1 << index) != 0
	_mesh = _build()
	add_child(_mesh)
	_sparkle = CPUParticles3D.new()
	_sparkle.amount = 10
	_sparkle.lifetime = 1.2
	_sparkle.emitting = false
	_sparkle.one_shot = true
	_sparkle.explosiveness = 0.9
	_sparkle.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_sparkle.emission_sphere_radius = 0.3
	_sparkle.direction = Vector3.UP
	_sparkle.spread = 60.0
	_sparkle.gravity = Vector3(0, 0.4, 0)
	_sparkle.initial_velocity_min = 1.0
	_sparkle.initial_velocity_max = 2.0
	var sm := SphereMesh.new()
	sm.radius = 0.05
	sm.height = 0.1
	sm.radial_segments = 6
	sm.rings = 3
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.92, 0.5)
	sm.material = mat
	_sparkle.mesh = sm
	_sparkle.position = Vector3.UP * 0.5
	add_child(_sparkle)
	_hook_up.call_deferred()


func _hook_up() -> void:
	if is_inside_tree():
		_player = get_tree().get_first_node_in_group("player") as KittenPlayer
		_dn = get_tree().get_first_node_in_group("day_night") as DayNight


func lit() -> bool:
	return _lit


func _time_ok() -> bool:
	if when == "" or _dn == null:
		return true
	return _dn.phase == {"day": DayNight.Phase.DAY, "sunset": DayNight.Phase.SUNSET, "night": DayNight.Phase.NIGHT}.get(when, _dn.phase)


func _process(delta: float) -> void:
	_t += delta
	if perch_on != null and not (is_instance_valid(perch_on) and perch_on.is_visible_in_tree()):
		_mesh.visible = false
		return
	var on := _lit or _time_ok()
	_mesh.visible = on
	if not on:
		return
	var bob := 0.0 if look == "paw" else sin(_t * 2.2) * 0.08
	_mesh.position.y = 0.35 + bob if look != "paw" else 0.03
	_mesh.rotation.y = _t * (0.5 if _lit else 1.4) if look != "paw" else _mesh.rotation.y
	var k := 0.6 if _lit else 1.0 + 0.12 * sin(_t * 5.0)
	_mesh.scale = Vector3.ONE * k
	if _lit or _player == null:
		return
	if global_position.distance_to(_player.global_position) < TOUCH:
		touch()


## She found it: it lights up for good.
func touch() -> void:
	if _lit:
		return
	_lit = true
	Game.touch_critter_token(critter_id, index)
	_sparkle.restart()
	var pr := CritterSpots.quest_progress(critter_id)
	Sfx.note(clampi(2 + pr.x * 2, 0, 9), global_position)
	if pr.x >= pr.y:
		Sfx.play("chime", global_position)
		Game.toast.emit("badge", "%s!" % str(CritterSpots.quest(critter_id).get("name", "")))


func _build() -> Node3D:
	var mk := MeshKit.new()
	match look:
		"shell":
			var cols := [Color(1.0, 0.62, 0.74), Color(0.5, 0.78, 1.0), Color(1.0, 0.82, 0.3)]
			var c: Color = cols[index % 3]
			K.spiral_shell(mk, Vector3.ZERO, 0.22, K.glow(c, 0.7), K.glow(c.lightened(0.4), 0.8))
		"foxfire":
			K.ball(mk, Vector3.ZERO, 0.2, K.glow(Color(0.45, 0.75, 1.0), 1.0), 4, 8)
			K.cone(mk, Vector3(0, 0.12, 0), Vector3(0, 0.45, 0), 0.16, K.glow(Color(0.6, 0.85, 1.0), 1.0))
		"paw":
			var c := K.glow(Color(0.45, 0.72, 1.0), 0.9)
			mk.sphere(Transform3D(Basis.from_scale(Vector3(1.0, 0.15, 0.85)), Vector3(0, 0, 0.05)), 0.22, c, 3, 10)
			for k in 4:
				var a := -0.9 + 0.6 * k
				mk.sphere(Transform3D(Basis.from_scale(Vector3(1.0, 0.15, 1.0)), Vector3(sin(a) * 0.27, 0, -cos(a) * 0.27 + 0.02)), 0.08, c, 3, 8)
			_mesh_rot_y = float(index) * 0.3
		"egg":
			mk.sphere(Transform3D(Basis.from_scale(Vector3(0.8, 1.0, 0.8)), Vector3.ZERO), 0.22, K.glow(Color(0.6, 0.9, 0.7), 0.6), 6, 10)
			K.star(mk, Vector3(0, 0.05, 0.17), Vector3.BACK, 0.08, K.glow(Color(1.0, 0.9, 0.5), 1.0))
		"feather":
			var c := K.glow(Color(1.0, 0.55, 0.22), 0.9)
			mk.sphere(Transform3D(Basis(Vector3.BACK, 0.4) * Basis.from_scale(Vector3(0.35, 1.0, 0.12)), Vector3.ZERO), 0.3, c, 4, 10)
			mk.cylinder(Transform3D(Basis(Vector3.BACK, 0.4), Vector3(0.1, -0.3, 0)), 0.015, 0.01, 0.25, 4, K.glow(Color(1.0, 0.9, 0.6), 0.5))
		"flower":
			var gold := K.glow(Color(1.0, 0.8, 0.25), 0.8)
			for k in 6:
				var a := TAU * k / 6.0
				mk.sphere(Transform3D(Basis.from_scale(Vector3(1.0, 0.35, 0.6)) , Vector3(cos(a) * 0.16, 0, sin(a) * 0.16)), 0.12, gold, 3, 8)
			K.ball(mk, Vector3(0, 0.03, 0), 0.08, K.glow(Color(1.0, 0.5, 0.2), 0.9), 3, 8)
		_:
			for k in 3:
				K.ball(mk, Vector3((k - 1) * 0.18, 0.04 * (k % 2), 0), 0.16, K.glow(Color(1.0, 0.98, 1.0), 0.7), 4, 8)
	var holder := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = mk.commit()
	mi.material_override = K.material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 50.0
	holder.add_child(mi)
	holder.rotation.y = _mesh_rot_y
	return holder


var _mesh_rot_y := 0.0

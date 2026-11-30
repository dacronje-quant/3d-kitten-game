class_name Dolphin
extends Interactable
## Her dolphin friend. Once the hub's treasure chest is open, walking into
## deep water makes a dolphin pop up underneath her (no button needed):
##
##   stick        swim that way (relative to the camera)
##   tap jump     leap out of the water
##   hold jump    zoom (boost)
##   action       hop off onto a nearby dock or beach
##
## Swimming into shallow water near a beach hops her off onto the sand, so
## every island can be reached. Lighthouses show the way.

const CRUISE := 9.0
const BOOST := 15.0
const TURN := 2.6
const GRAVITY := 22.0
const SEA_Y := -0.32

var heading := 0.0
var speed := 0.0
var _vy := 0.0
var _y := SEA_Y
var _air := false
var _t := 0.0
var _model: Node3D
var _tail: Node3D
var _spray: CPUParticles3D
var _shore_t := 0.0
var _bump := 0.0


func _init() -> void:
	icon = Icon.PAW
	active_icon = Icon.PAW
	zone_radius = 0.1


## Makes a dolphin under `p` and starts the ride. Returns false if it can't.
static func summon(p: KittenPlayer) -> bool:
	if not Game.has_flag("dock_open") or p.activity != null:
		return false
	# Only where she'd otherwise be swept back to shore (she just wades in the
	# shallows). The player respawns below -0.9, so anything deeper than
	# -0.8 must summon or there's a dead zone off gentle beaches. The ray
	# starts at her feet so a jetty above her doesn't count as "shallow".
	var from := Vector3(p.global_position.x, minf(p.global_position.y, 0.0) + 0.1, p.global_position.z)
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 14.0, Layers.WORLD)
	var hit := p.get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty() and (hit.position as Vector3).y > -0.8:
		return false
	var d := Dolphin.new()
	d.name = "Dolphin"
	p.get_tree().current_scene.add_child(d)
	d.global_position = Vector3(p.global_position.x, SEA_Y, p.global_position.z)
	d.heading = atan2(p.facing().x, p.facing().z)
	if not p.start_activity(d, true):
		d.queue_free()
		return false
	return true


func _ready() -> void:
	super()
	_build_model()
	monitoring = false


func begin(p: KittenPlayer) -> void:
	speed = 3.0
	_y = SEA_Y - 0.6
	_vy = 3.0
	_air = true
	Sfx.play("splash", global_position)
	if p.camera:
		p.camera.ride_distance = 3.0
	p.clear_checkpoint()


func finish(p: KittenPlayer) -> void:
	if p.camera:
		p.camera.ride_distance = 0.0
	# Swim away and vanish.
	var tw := create_tween()
	tw.tween_property(self, "global_position", global_position + _fwd() * 6.0 + Vector3.DOWN * 2.0, 1.2)
	tw.tween_callback(queue_free)


func _fwd() -> Vector3:
	return Vector3(sin(heading), 0.0, cos(heading))


func drive(p: KittenPlayer, delta: float) -> void:
	_t += delta
	var wish := p.stick()
	var want := 0.0
	if wish.length() > 0.15:
		heading = lerp_angle(heading, atan2(wish.x, wish.z), 1.0 - exp(-TURN * delta * clampf(wish.length() * 1.5, 0.3, 1.0)))
		want = CRUISE * clampf(wish.length(), 0.3, 1.0)
	if p.jump_is_held() and not _air:
		want = BOOST
	elif p.jump_is_held() and _air:
		want = maxf(want, speed)
	speed = move_toward(speed, want, (8.0 if want > speed else 5.0) * delta)
	if p.jump_is_held() and speed > CRUISE:
		_spray.emitting = true
	else:
		_spray.emitting = false

	# Leaping and bobbing.
	if _air:
		_vy -= GRAVITY * delta
		_y += _vy * delta
		if _y <= SEA_Y and _vy < 0.0:
			_y = SEA_Y
			_air = false
			Sfx.play("splash", global_position, randf_range(0.9, 1.1), -4.0)
	var bob := sin(_t * 3.0) * 0.06 if not _air else 0.0

	# Shallow water ahead? Hop off onto the land.
	var next := global_position + _fwd() * speed * delta
	var depth := _seabed(next + _fwd() * 1.2)
	if _air and depth > -0.2:
		# Leaping at an island: land on it if it's low enough, else bonk.
		if depth < _y + 0.8:
			_hop_off(p, _fwd(), 5.0)
			return
		speed = 0.0
		next = global_position
	if _air:
		_shore_t = 0.0
		global_position = Vector3(next.x, _y + bob, next.z)
	elif depth > -1.15:
		speed = minf(speed, 0.5)
		if wish.length() > 0.3:
			_shore_t += delta
			if _shore_t > 0.25:
				_hop_off(p, _fwd())
				return
	else:
		_shore_t = 0.0
		global_position = Vector3(next.x, _y + bob, next.z)
	global_position.y = _y + bob

	# Pose: the dolphin pitches with its leap, she sits on its back.
	var pitch := clampf(-_vy * 0.06, -0.6, 0.6) if _air else sin(_t * 3.0) * 0.04
	_model.rotation = Vector3(pitch, heading, sin(_t * 1.7) * 0.05)
	_tail.rotation.x = sin(_t * (6.0 + speed * 0.5)) * 0.35
	var saddle := global_position + Basis.from_euler(_model.rotation) * Vector3(0, 0.62, -0.1)
	p.global_position = saddle
	p.set_facing(heading)
	p.kitten.anim = Kitten.Anim.SIT
	p.kitten.rotation.x = pitch


## Seabed height under a point (very low when there is no island there).
func _seabed(p: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, 4.0, p.z), Vector3(p.x, -14.0, p.z), Layers.WORLD)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return (hit.position as Vector3).y if not hit.is_empty() else -100.0


func on_jump(_p: KittenPlayer) -> void:
	if _air:
		return
	_air = true
	_vy = 8.5
	Sfx.play("swoosh", global_position, 1.1)


func on_action(p: KittenPlayer) -> void:
	# Hop onto a dock or beach close by.
	for dk in get_tree().get_nodes_in_group("docks"):
		var dock := dk as Node3D
		if dock.has_method("end_point"):
			var e: Vector3 = dock.end_point()
			if Vector2(e.x - global_position.x, e.z - global_position.z).length() < 4.0:
				var dir := e - global_position
				dir.y = 0.0
				_hop_off(p, dir.normalized(), 9.5)
				return
	for k in 8:
		var a := TAU * k / 8.0
		var dir := Vector3(cos(a), 0, sin(a))
		if _seabed(global_position + dir * 3.5) > -0.2:
			_hop_off(p, dir)
			return


func _hop_off(p: KittenPlayer, dir: Vector3, up := 8.0) -> void:
	p.set_facing(atan2(dir.x, dir.z))
	p.end_activity(dir * 6.0 + Vector3.UP * up)
	Sfx.play("splash", global_position, 1.2, -6.0)


func _build_model() -> void:
	_model = Node3D.new()
	add_child(_model, false, Node.INTERNAL_MODE_BACK)
	var blue := Color(0.45, 0.62, 0.9)
	var belly := Color(0.88, 0.93, 1.0)
	var mk := MeshKit.new()
	mk.jitter = 0.02
	mk.sphere(Transform3D(Basis.IDENTITY.scaled(Vector3(0.62, 0.55, 1.6)), Vector3(0, 0, 0.1)), 1.0, blue, 8, 14, 0.0, 0.0, 1.0, belly)
	mk.sphere(Transform3D(Basis.IDENTITY.scaled(Vector3(0.32, 0.28, 0.6)), Vector3(0, -0.12, 1.75)), 1.0, blue.lightened(0.1), 5, 10, 0.0, 0.0, 1.0, belly)
	mk.cylinder(Transform3D(Basis(Vector3.RIGHT, -0.6), Vector3(0, 0.45, -0.2)), 0.3, 0.02, 0.7, 6, blue.darkened(0.1))
	for sx: float in [-1.0, 1.0]:
		mk.cylinder(Transform3D(Basis(Vector3.BACK, sx * 1.9) * Basis(Vector3.RIGHT, 0.5), Vector3(sx * 0.5, -0.25, 0.45)), 0.2, 0.02, 0.65, 5, blue.darkened(0.05))
		mk.sphere(Transform3D(Basis.IDENTITY, Vector3(sx * 0.3, 0.12, 1.32)), 0.08, Color(0.1, 0.1, 0.15), 4, 6)
		mk.sphere(Transform3D(Basis.IDENTITY, Vector3(sx * 0.32, 0.15, 1.36)), 0.025, Color(1, 1, 1), 3, 4)
	var mi := MeshInstance3D.new()
	mi.mesh = mk.commit()
	_model.add_child(mi)
	_tail = Node3D.new()
	_tail.position = Vector3(0, 0.05, -1.3)
	_model.add_child(_tail)
	var tk := MeshKit.new()
	tk.sphere(Transform3D(Basis.IDENTITY.scaled(Vector3(0.22, 0.2, 0.7)), Vector3(0, 0, -0.45)), 1.0, blue, 5, 8)
	for sx: float in [-1.0, 1.0]:
		tk.tri(Vector3(0, 0, -0.95), Vector3(sx * 0.75, 0.05, -1.35), Vector3(sx * 0.15, 0, -1.25), blue.darkened(0.1), Vector3.UP)
		tk.tri(Vector3(0, 0, -0.95), Vector3(sx * 0.15, 0, -1.25), Vector3(sx * 0.75, 0.05, -1.35), blue.darkened(0.2), Vector3.DOWN)
	var ti := MeshInstance3D.new()
	ti.mesh = tk.commit()
	_tail.add_child(ti)
	_spray = CPUParticles3D.new()
	_spray.emitting = false
	_spray.amount = 30
	_spray.lifetime = 0.7
	_spray.direction = Vector3(0, 1, -1)
	_spray.spread = 25.0
	_spray.initial_velocity_min = 3.0
	_spray.initial_velocity_max = 5.0
	_spray.gravity = Vector3(0, -9, 0)
	var qm := QuadMesh.new()
	qm.size = Vector2(0.15, 0.15)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.albedo_color = Color(0.9, 0.97, 1.0)
	qm.material = sm
	_spray.mesh = qm
	_spray.position = Vector3(0, 0.1, -1.6)
	_model.add_child(_spray)

class_name Dolphin
extends Interactable
## Her sea friends. Walking into deep water anywhere, any time, makes one pop
## up underneath her (no button, nothing to unlock first): a dolphin, a sea
## turtle or a big friendly whale, taking turns.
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
var _wake: MeshInstance3D
var _wake_mat: ShaderMaterial
var _shore_t := 0.0
## "dolphin", "turtle", "whale", "orca", "seahorse", "narwhal" or "duck".
var kind := "dolphin"
var skin := "classic"
var _saddle := Vector3(0, 0.62, -0.1)
var _paddles: Array[Node3D] = []
var _spout: CPUParticles3D
var _spout_t := 3.0
var _leaps := 0

const KINDS := ["dolphin", "turtle", "whale"]
const ALL_KINDS := ["dolphin", "turtle", "orca", "seahorse", "narwhal", "duck"]
const SKIN_PALETTES := {
	"classic": [],
	"candy": [Color(1.0, 0.56, 0.78), Color(0.75, 0.96, 0.88)],
	"rainbow": [Color(0.98, 0.52, 0.68), Color(0.55, 0.82, 1.0)],
	"galaxy": [Color(0.20, 0.16, 0.48), Color(0.98, 0.88, 0.45)],
	"golden": [Color(0.98, 0.78, 0.24), Color(1.0, 0.96, 0.72)],
	"sapphire": [Color(0.16, 0.46, 0.95), Color(0.72, 0.90, 1.0)],
	"emerald": [Color(0.16, 0.76, 0.48), Color(0.76, 0.98, 0.86)],
	"ruby": [Color(0.90, 0.20, 0.36), Color(1.0, 0.78, 0.84)],
	"amethyst": [Color(0.62, 0.32, 0.92), Color(0.90, 0.80, 1.0)],
	"starlight": [Color(0.32, 0.38, 0.82), Color(1.0, 0.96, 0.76)],
}
static var _next_kind := 0
static var _forced_kind := ""


func _init() -> void:
	icon = Icon.PAW
	active_icon = Icon.PAW
	zone_radius = 0.1


## Makes a dolphin under `p` and starts the ride. Returns false if it can't.
static func summon(p: KittenPlayer) -> bool:
	if p.activity != null:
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
	if _forced_kind != "":
		d.kind = _forced_kind
		_forced_kind = ""
	else:
		d.kind = Game.selected_ride if Game.selected_ride != "" else KINDS[_next_kind % KINDS.size()]
	d.skin = Game.selected_ride_skin
	_next_kind += 1
	d.name = "SeaFriend"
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
		p.camera.ride_distance = 4.5 if kind in ["whale", "orca"] else 3.0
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
			_leaps = 0
			Sfx.play("splash", global_position, randf_range(0.9, 1.1), -4.0)
			if _spray:
				_spray.restart()
				_spray.emitting = true
	var bob := sin(_t * 3.0) * 0.06 if not _air else 0.0
	if _wake:
		_wake.visible = not _air and speed > 0.6
		if _wake.visible and _wake_mat:
			_wake.rotation.y = heading
			_wake.position = -_fwd() * 2.1 + Vector3(0.0, 0.36 - bob, 0.0)
			_wake_mat.set_shader_parameter("intensity", clampf(speed / BOOST, 0.15, 1.0))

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
	var beat := _t * (6.0 + speed * 0.5)
	if kind == "turtle":
		# Front flippers row, back ones paddle.
		for f in _paddles:
			var sx: float = f.get_meta("side")
			var front: bool = f.get_meta("front")
			var w := sin(beat * 0.6)
			f.rotation = Vector3(0.0, sx * w * (0.5 if front else 0.25), sx * w * 0.45 if front else 0.0)
		_tail.rotation.y = sin(beat * 0.3) * 0.15
	else:
		var slow := kind in ["whale", "orca"]
		_tail.rotation.x = sin(beat * (0.6 if slow else 1.0)) * (0.25 if slow else 0.35)
	if _spout:
		_spout_t -= delta
		if _spout_t <= 0.0 and not _air:
			_spout_t = randf_range(4.0, 7.0)
			_spout.restart()
			Sfx.play("splash", global_position, 1.4, -10.0)
	var saddle := global_position + Basis.from_euler(_model.rotation) * _saddle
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
	var max_leaps := 2 if kind == "seahorse" else 1
	if _air and _leaps >= max_leaps:
		return
	_air = true
	_leaps += 1
	_vy = 8.5 if _leaps == 1 else 7.6
	if kind == "duck":
		Sfx.play("quack", global_position, randf_range(0.95, 1.12))
	else:
		Sfx.play("swoosh", global_position, 1.1 + (_leaps - 1) * 0.25)
	Game.rumble(0.25, 0.35, 0.12)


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


func _skin_colors(base_a: Color, base_b: Color) -> Array[Color]:
	var pal: Array = SKIN_PALETTES.get(skin, [])
	if pal.size() >= 2:
		return [pal[0] as Color, pal[1] as Color]
	return [base_a, base_b]


func _build_model() -> void:
	_model = Node3D.new()
	add_child(_model, false, Node.INTERNAL_MODE_BACK)
	match kind:
		"turtle":
			_build_turtle()
		"whale":
			_build_whale()
		"orca":
			_build_orca()
		"seahorse":
			_build_seahorse()
		"narwhal":
			_build_narwhal()
		"duck":
			_build_duck()
		_:
			_build_dolphin()
	_build_spray()
	_build_wake()
	if kind == "narwhal" or skin in ["rainbow", "galaxy", "golden", "sapphire", "emerald", "ruby", "amethyst", "starlight"]:
		_build_sparkle_trail()


func _build_dolphin() -> void:
	var cols := _skin_colors(Color(0.45, 0.62, 0.9), Color(0.88, 0.93, 1.0))
	var blue: Color = cols[0]
	var belly: Color = cols[1]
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


func _build_turtle() -> void:
	# Turtles float high: the shell sits well above the waves.
	_model.position.y = 0.28
	_saddle = Vector3(0, 0.9, -0.1)
	var cols := _skin_colors(Color(0.36, 0.58, 0.36), Color(0.93, 0.88, 0.62))
	var shell: Color = cols[0]
	var plate: Color = Color(0.55, 0.75, 0.42) if skin == "classic" else cols[0].lightened(0.22)
	var limb_col: Color = Color(0.62, 0.82, 0.55) if skin == "classic" else cols[0].lightened(0.3)
	var belly: Color = cols[1]
	var mk := MeshKit.new()
	mk.jitter = 0.01
	mk.sphere(Transform3D(Basis.IDENTITY.scaled(Vector3(0.95, 0.5, 1.15)), Vector3(0, 0.05, 0)), 1.0, shell, 7, 14, 0.0, 0.0, 1.0, belly)
	# Shell plates.
	mk.sphere(Transform3D(Basis.IDENTITY.scaled(Vector3(0.32, 0.08, 0.36)), Vector3(0, 0.53, 0.05)), 1.0, plate, 3, 8)
	for k in 6:
		var a := TAU * k / 6.0 + 0.5
		var c := Vector3(sin(a) * 0.55, 0.0, cos(a) * 0.65)
		var up := 0.43 - c.length() * 0.18
		mk.sphere(Transform3D(Basis(Vector3.UP, a).scaled(Vector3(0.24, 0.07, 0.24)), Vector3(c.x, up, c.z)), 1.0, plate, 3, 7)
	# Rim.
	mk.cylinder(Transform3D(Basis.IDENTITY.scaled(Vector3(0.98, 1.0, 1.18)), Vector3(0, -0.05, 0)), 1.0, 0.98, 0.12, 18, shell.darkened(0.15))
	# Head with rosy cheeks.
	mk.sphere(Transform3D(Basis.IDENTITY.scaled(Vector3(0.3, 0.27, 0.36)), Vector3(0, 0.12, 1.35)), 1.0, limb_col, 6, 10)
	mk.cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.05, 1.0)), 0.18, 0.16, 0.35, 8, limb_col)
	for sx: float in [-1.0, 1.0]:
		mk.sphere(Transform3D(Basis.IDENTITY, Vector3(sx * 0.17, 0.22, 1.55)), 0.065, Color(0.1, 0.1, 0.15), 4, 6)
		mk.sphere(Transform3D(Basis.IDENTITY, Vector3(sx * 0.185, 0.245, 1.58)), 0.02, Color(1, 1, 1), 3, 4)
		mk.sphere(Transform3D(Basis.IDENTITY, Vector3(sx * 0.2, 0.08, 1.52)), 0.05, Color(1.0, 0.65, 0.65), 3, 5)
	var mi := MeshInstance3D.new()
	mi.mesh = mk.commit()
	_model.add_child(mi)
	# Flippers.
	for front: bool in [true, false]:
		for sx: float in [-1.0, 1.0]:
			var f := Node3D.new()
			f.position = Vector3(sx * 0.75, -0.02, 0.55 if front else -0.7)
			f.set_meta("side", sx)
			f.set_meta("front", front)
			var fk := MeshKit.new()
			var ln := 0.75 if front else 0.4
			fk.sphere(Transform3D(Basis(Vector3.UP, sx * (0.5 if front else -0.6)).scaled(Vector3(ln, 0.06, 0.2)), Vector3(sx * ln * 0.75, 0, 0)), 1.0, limb_col, 3, 8)
			var fi := MeshInstance3D.new()
			fi.mesh = fk.commit()
			f.add_child(fi)
			_model.add_child(f)
			_paddles.append(f)
	_tail = Node3D.new()
	_tail.position = Vector3(0, -0.02, -1.15)
	_model.add_child(_tail)
	var tk := MeshKit.new()
	tk.cylinder(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO), 0.1, 0.0, 0.3, 6, limb_col)
	var ti := MeshInstance3D.new()
	ti.mesh = tk.commit()
	_tail.add_child(ti)


func _build_whale() -> void:
	_saddle = Vector3(0, 1.0, 0.35)
	var cols := _skin_colors(Color(0.36, 0.48, 0.78), Color(0.88, 0.9, 0.97))
	var blue: Color = cols[0]
	var belly: Color = cols[1]
	var mk := MeshKit.new()
	mk.jitter = 0.02
	mk.sphere(Transform3D(Basis.IDENTITY.scaled(Vector3(1.1, 0.95, 2.4)), Vector3(0, 0.0, 0.2)), 1.0, blue, 9, 16, 0.0, 0.0, 1.0, belly)
	# Belly grooves.
	for k in 4:
		var x := -0.36 + k * 0.24
		mk.box(Transform3D(Basis.IDENTITY, Vector3(x, -0.86, 1.2)), Vector3(0.05, 0.03, 1.4), belly.darkened(0.1))
	# Little dorsal fin and side fins.
	mk.cylinder(Transform3D(Basis(Vector3.RIGHT, -0.7), Vector3(0, 0.78, -1.2)), 0.25, 0.02, 0.45, 6, blue.darkened(0.1))
	for sx: float in [-1.0, 1.0]:
		mk.sphere(Transform3D(Basis(Vector3.BACK, sx * 0.5).scaled(Vector3(0.75, 0.08, 0.32)), Vector3(sx * 1.2, -0.45, 0.9)), 1.0, blue.darkened(0.05), 3, 8)
		# Eyes low on the sides, with a happy smile line.
		mk.sphere(Transform3D(Basis.IDENTITY, Vector3(sx * 0.78, -0.12, 1.85)), 0.1, Color(0.1, 0.1, 0.15), 4, 6)
		mk.sphere(Transform3D(Basis.IDENTITY, Vector3(sx * 0.82, -0.08, 1.9)), 0.03, Color(1, 1, 1), 3, 4)
		mk.box(Transform3D(Basis(Vector3.UP, sx * 0.45), Vector3(sx * 0.55, -0.3, 2.3)), Vector3(0.6, 0.03, 0.03), Color(0.22, 0.28, 0.5))
	var mi := MeshInstance3D.new()
	mi.mesh = mk.commit()
	_model.add_child(mi)
	_tail = Node3D.new()
	_tail.position = Vector3(0, 0.05, -2.0)
	_model.add_child(_tail)
	var tk := MeshKit.new()
	tk.sphere(Transform3D(Basis.IDENTITY.scaled(Vector3(0.35, 0.3, 0.9)), Vector3(0, 0, -0.6)), 1.0, blue, 5, 8)
	for sx: float in [-1.0, 1.0]:
		tk.tri(Vector3(0, 0, -1.25), Vector3(sx * 1.2, 0.08, -1.85), Vector3(sx * 0.25, 0, -1.7), blue.darkened(0.1), Vector3.UP)
		tk.tri(Vector3(0, 0, -1.25), Vector3(sx * 0.25, 0, -1.7), Vector3(sx * 1.2, 0.08, -1.85), blue.darkened(0.2), Vector3.DOWN)
	var ti := MeshInstance3D.new()
	ti.mesh = tk.commit()
	_tail.add_child(ti)
	# The spout puffs now and then.
	_spout = CPUParticles3D.new()
	_spout.emitting = false
	_spout.one_shot = true
	_spout.explosiveness = 0.6
	_spout.amount = 40
	_spout.lifetime = 1.1
	_spout.direction = Vector3.UP
	_spout.spread = 12.0
	_spout.initial_velocity_min = 5.0
	_spout.initial_velocity_max = 7.0
	_spout.gravity = Vector3(0, -9, 0)
	var qm := QuadMesh.new()
	qm.size = Vector2(0.22, 0.22)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.albedo_color = Color(0.9, 0.97, 1.0)
	FxMat.sprite(qm, sm, "dot")
	_spout.mesh = qm
	_spout.position = Vector3(0, 0.95, 1.25)
	_model.add_child(_spout)


func _build_spray() -> void:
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
	FxMat.sprite(qm, sm, "dot")
	_spray.mesh = qm
	_spray.position = Vector3(0, 0.1, -2.6 if kind in ["whale", "orca"] else -1.6)
	_model.add_child(_spray)


func _build_wake() -> void:
	_wake = MeshInstance3D.new()
	_wake.name = "WaterWake"
	var pm := PlaneMesh.new()
	pm.size = Vector2(3.8, 5.4)
	_wake.mesh = pm
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform float intensity = 0.6;
void fragment() {
	// UV.y = 0 at bow (+Z), 1 at stern (-Z); UV.x centered at 0.5.
	float y = UV.y;
	float x = abs(UV.x - 0.5) * 2.0;
	float spread = 0.14 + y * 0.72;
	float v_arm = 1.0 - smoothstep(0.03, 0.16, abs(x - spread));
	float ripples = 0.55 + 0.45 * sin((y * 22.0 - TIME * (6.0 + intensity * 6.0)) + x * 4.0);
	float center_foam = (1.0 - smoothstep(0.0, 0.24 + y * 0.18, x)) * (1.0 - y) * 0.65;
	float fade = smoothstep(0.02, 0.14, y) * (1.0 - smoothstep(0.65, 1.0, y));
	float a = clamp((v_arm * ripples * 0.85 + center_foam) * fade * intensity, 0.0, 0.85);
	ALBEDO = vec3(0.95, 0.99, 1.0);
	ALPHA = a;
}
"""
	_wake_mat = ShaderMaterial.new()
	_wake_mat.shader = sh
	_wake.material_override = _wake_mat
	_wake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wake.visible = false
	add_child(_wake, false, Node.INTERNAL_MODE_BACK)


func _build_orca() -> void:
	_saddle = Vector3(0, 0.92, 0.25)
	var cols := _skin_colors(Color(0.11, 0.12, 0.16), Color(0.96, 0.97, 0.99))
	var dark: Color = cols[0]
	var white: Color = cols[1]
	var mk := MeshKit.new()
	mk.jitter = 0.015
	mk.sphere(Transform3D(Basis.IDENTITY.scaled(Vector3(0.95, 0.85, 2.2)), Vector3(0, 0.0, 0.2)), 1.0, dark, 9, 16, 0.0, 0.0, 1.0, white)
	mk.cylinder(Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3(0, 0.72, -0.35)), 0.32, 0.04, 1.05, 7, dark)
	for sx: float in [-1.0, 1.0]:
		mk.sphere(Transform3D(Basis(Vector3.BACK, sx * 0.6).scaled(Vector3(0.7, 0.1, 0.36)), Vector3(sx * 1.05, -0.35, 0.8)), 1.0, dark, 4, 8)
		mk.sphere(Transform3D(Basis.IDENTITY.scaled(Vector3(0.12, 0.14, 0.35)), Vector3(sx * 0.66, 0.16, 1.45)), 1.0, white, 4, 8)
		mk.sphere(Transform3D(Basis.IDENTITY, Vector3(sx * 0.72, 0.05, 1.78)), 0.08, Color(0.06, 0.06, 0.1), 4, 6)
		mk.sphere(Transform3D(Basis.IDENTITY, Vector3(sx * 0.75, 0.08, 1.82)), 0.025, Color.WHITE, 3, 4)
	var mi := MeshInstance3D.new()
	mi.mesh = mk.commit()
	_model.add_child(mi)
	_tail = Node3D.new()
	_tail.position = Vector3(0, 0.05, -1.85)
	_model.add_child(_tail)
	var tk := MeshKit.new()
	tk.sphere(Transform3D(Basis.IDENTITY.scaled(Vector3(0.3, 0.28, 0.85)), Vector3(0, 0, -0.55)), 1.0, dark, 5, 8)
	for sx: float in [-1.0, 1.0]:
		tk.tri(Vector3(0, 0, -1.15), Vector3(sx * 1.15, 0.08, -1.75), Vector3(sx * 0.22, 0, -1.6), dark, Vector3.UP)
		tk.tri(Vector3(0, 0, -1.15), Vector3(sx * 0.22, 0, -1.6), Vector3(sx * 1.15, 0.08, -1.75), white, Vector3.DOWN)
	var ti := MeshInstance3D.new()
	ti.mesh = tk.commit()
	_tail.add_child(ti)
	_spout = CPUParticles3D.new()
	_spout.emitting = false
	_spout.one_shot = true
	_spout.explosiveness = 0.6
	_spout.amount = 36
	_spout.lifetime = 1.0
	_spout.direction = Vector3.UP
	_spout.spread = 14.0
	_spout.initial_velocity_min = 4.5
	_spout.initial_velocity_max = 6.5
	_spout.gravity = Vector3(0, -9, 0)
	var qm := QuadMesh.new()
	qm.size = Vector2(0.2, 0.2)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.albedo_color = Color(0.92, 0.98, 1.0)
	FxMat.sprite(qm, sm, "dot")
	_spout.mesh = qm
	_spout.position = Vector3(0, 0.88, 1.1)
	_model.add_child(_spout)


func _build_seahorse() -> void:
	_saddle = Vector3(0, 0.72, -0.1)
	var cols := _skin_colors(Color(1.0, 0.56, 0.42), Color(1.0, 0.88, 0.48))
	var coral: Color = cols[0]
	var belly: Color = cols[1]
	var mk := MeshKit.new()
	mk.jitter = 0.015
	mk.sphere(Transform3D(Basis.IDENTITY.scaled(Vector3(0.55, 0.62, 1.25)), Vector3(0, 0.05, 0.0)), 1.0, coral, 8, 14, 0.0, 0.0, 1.0, belly)
	mk.cylinder(Transform3D(Basis(Vector3.RIGHT, 0.45), Vector3(0, 0.45, 0.9)), 0.28, 0.24, 0.75, 10, coral)
	mk.sphere(Transform3D(Basis.IDENTITY.scaled(Vector3(0.32, 0.34, 0.4)), Vector3(0, 0.85, 1.22)), 1.0, coral, 6, 10)
	mk.cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.82, 1.55)), 0.08, 0.11, 0.45, 8, coral.lightened(0.08))
	for k in 5:
		mk.sphere(Transform3D(Basis.IDENTITY, Vector3(0, 0.55 - k * 0.14, 0.65 - k * 0.26)), 0.14, belly, 3, 6)
	for sx: float in [-1.0, 1.0]:
		mk.sphere(Transform3D(Basis.IDENTITY, Vector3(sx * 0.26, 0.92, 1.32)), 0.075, Color(0.1, 0.1, 0.14), 4, 6)
		mk.sphere(Transform3D(Basis.IDENTITY, Vector3(sx * 0.28, 0.95, 1.36)), 0.025, Color.WHITE, 3, 4)
	var mi := MeshInstance3D.new()
	mi.mesh = mk.commit()
	_model.add_child(mi)
	_tail = Node3D.new()
	_tail.position = Vector3(0, -0.05, -1.05)
	_model.add_child(_tail)
	var tk := MeshKit.new()
	for k in 5:
		var a := k * 0.62
		tk.sphere(Transform3D(Basis.IDENTITY, Vector3(0, -sin(a) * 0.32, -0.25 - k * 0.16)), 0.22 - k * 0.03, coral, 4, 8)
	var ti := MeshInstance3D.new()
	ti.mesh = tk.commit()
	_tail.add_child(ti)


func _build_narwhal() -> void:
	_saddle = Vector3(0, 0.68, -0.08)
	var cols := _skin_colors(Color(0.72, 0.86, 0.98), Color(0.96, 0.98, 1.0))
	var body: Color = cols[0]
	var belly: Color = cols[1]
	var mk := MeshKit.new()
	mk.jitter = 0.015
	mk.sphere(Transform3D(Basis.IDENTITY.scaled(Vector3(0.68, 0.60, 1.65)), Vector3(0, 0, 0.1)), 1.0, body, 8, 14, 0.0, 0.0, 1.0, belly)
	# Golden spiral horn!
	mk.cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5 - 0.12), Vector3(0, 0.12, 1.75)), 0.11, 0.015, 1.45, 8, Color(1.0, 0.88, 0.42))
	for sx: float in [-1.0, 1.0]:
		mk.cylinder(Transform3D(Basis(Vector3.BACK, sx * 1.9) * Basis(Vector3.RIGHT, 0.5), Vector3(sx * 0.55, -0.22, 0.45)), 0.2, 0.02, 0.65, 5, body.darkened(0.08))
		mk.sphere(Transform3D(Basis.IDENTITY, Vector3(sx * 0.36, 0.14, 1.38)), 0.08, Color(0.1, 0.1, 0.16), 4, 6)
		mk.sphere(Transform3D(Basis.IDENTITY, Vector3(sx * 0.38, 0.17, 1.42)), 0.025, Color.WHITE, 3, 4)
	var mi := MeshInstance3D.new()
	mi.mesh = mk.commit()
	_model.add_child(mi)
	_tail = Node3D.new()
	_tail.position = Vector3(0, 0.05, -1.35)
	_model.add_child(_tail)
	var tk := MeshKit.new()
	tk.sphere(Transform3D(Basis.IDENTITY.scaled(Vector3(0.24, 0.22, 0.72)), Vector3(0, 0, -0.45)), 1.0, body, 5, 8)
	for sx: float in [-1.0, 1.0]:
		tk.tri(Vector3(0, 0, -0.95), Vector3(sx * 0.82, 0.05, -1.38), Vector3(sx * 0.16, 0, -1.26), body.darkened(0.08), Vector3.UP)
		tk.tri(Vector3(0, 0, -0.95), Vector3(sx * 0.16, 0, -1.26), Vector3(sx * 0.82, 0.05, -1.38), belly, Vector3.DOWN)
	var ti := MeshInstance3D.new()
	ti.mesh = tk.commit()
	_tail.add_child(ti)


func _build_duck() -> void:
	_model.position.y = 0.24
	_saddle = Vector3(0, 0.84, -0.12)
	var cols := _skin_colors(Color(1.0, 0.86, 0.18), Color(1.0, 0.52, 0.14))
	var yellow: Color = cols[0]
	var bill: Color = cols[1]
	var mk := MeshKit.new()
	mk.jitter = 0.01
	# Plump rubber duck body.
	mk.sphere(Transform3D(Basis.IDENTITY.scaled(Vector3(0.95, 0.68, 1.25)), Vector3(0, 0.05, 0)), 1.0, yellow, 8, 16)
	# Rounded wings on each side.
	for sx: float in [-1.0, 1.0]:
		mk.sphere(Transform3D(Basis.IDENTITY.scaled(Vector3(0.22, 0.34, 0.65)), Vector3(sx * 0.9, 0.12, -0.05)), 1.0, yellow.darkened(0.05), 5, 10)
	# Big cheerful duck head + orange bill + cute tuft.
	mk.sphere(Transform3D(Basis.IDENTITY.scaled(Vector3(0.54, 0.54, 0.56)), Vector3(0, 0.82, 0.92)), 1.0, yellow, 8, 14)
	mk.sphere(Transform3D(Basis.IDENTITY.scaled(Vector3(0.32, 0.14, 0.38)), Vector3(0, 0.72, 1.48)), 1.0, bill, 5, 10)
	mk.sphere(Transform3D(Basis.IDENTITY.scaled(Vector3(0.12, 0.18, 0.2)), Vector3(0, 1.34, 0.85)), 1.0, yellow.lightened(0.08), 4, 6)
	for sx: float in [-1.0, 1.0]:
		mk.sphere(Transform3D(Basis.IDENTITY, Vector3(sx * 0.28, 0.95, 1.32)), 0.09, Color(0.08, 0.08, 0.12), 4, 8)
		mk.sphere(Transform3D(Basis.IDENTITY, Vector3(sx * 0.30, 0.99, 1.38)), 0.03, Color.WHITE, 3, 4)
	var mi := MeshInstance3D.new()
	mi.mesh = mk.commit()
	_model.add_child(mi)
	# Little upturned duck tail.
	_tail = Node3D.new()
	_tail.position = Vector3(0, 0.3, -1.05)
	_model.add_child(_tail)
	var tk := MeshKit.new()
	tk.cylinder(Transform3D(Basis(Vector3.RIGHT, -0.85), Vector3(0, 0, -0.1)), 0.28, 0.04, 0.55, 8, yellow)
	var ti := MeshInstance3D.new()
	ti.mesh = tk.commit()
	_tail.add_child(ti)


func _build_sparkle_trail() -> void:
	var sp := CPUParticles3D.new()
	sp.emitting = true
	sp.amount = 24
	sp.lifetime = 0.85
	sp.direction = Vector3(0, 0.4, -1)
	sp.spread = 35.0
	sp.initial_velocity_min = 0.8
	sp.initial_velocity_max = 2.0
	sp.gravity = Vector3(0, 0.4, 0)
	var qm := QuadMesh.new()
	qm.size = Vector2(0.18, 0.18)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var cols := _skin_colors(Color(1.0, 0.95, 0.65), Color(0.75, 0.95, 1.0))
	sm.albedo_color = cols[1]
	FxMat.sprite(qm, sm, "sparkle")
	sp.mesh = qm
	sp.position = Vector3(0, 0.35, -1.4)
	_model.add_child(sp)

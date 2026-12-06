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
		p.camera.fov_boost = 0.0
	# Swim away and vanish.
	var tw := create_tween()
	tw.tween_property(self, "global_position", global_position + _fwd() * 6.0 + Vector3.DOWN * 2.0, 1.2)
	tw.tween_callback(queue_free)


func _fwd() -> Vector3:
	return Vector3(sin(heading), 0.0, cos(heading))


func drive(p: KittenPlayer, delta: float) -> void:
	_swim(p, delta, p.stick(), p.jump_is_held())


## While the menu, the map or the Critter Book is open on her ride: the sea friend
## keeps bobbing where it is (gliding to a stop, finishing a leap) with her on its back.
func idle(p: KittenPlayer, delta: float) -> void:
	_swim(p, delta, Vector3.ZERO, false)


func _swim(p: KittenPlayer, delta: float, wish: Vector3, boost: bool) -> void:
	_t += delta
	var want := 0.0
	if wish.length() > 0.15:
		heading = lerp_angle(heading, atan2(wish.x, wish.z), 1.0 - exp(-TURN * delta * clampf(wish.length() * 1.5, 0.3, 1.0)))
		want = CRUISE * clampf(wish.length(), 0.3, 1.0)
	if boost and not _air:
		want = BOOST
	elif boost and _air:
		want = maxf(want, speed)
	speed = move_toward(speed, want, (8.0 if want > speed else 5.0) * delta)
	if p.camera:
		p.camera.fov_boost = clampf((speed - CRUISE) / (BOOST - CRUISE), 0.0, 1.0) * 8.5
	if boost and speed > CRUISE:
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
			if p.camera:
				p.camera.add_trauma(0.22)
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
	_gloss_all()
	_build_spray()
	_build_wake()
	if kind == "narwhal" or skin in ["rainbow", "galaxy", "golden", "sapphire", "emerald", "ruby", "amethyst", "starlight"]:
		_build_sparkle_trail()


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


## Smooth, glossy "wet toy" look for every sea friend (the world's textured
## surface shader suits ground and stone, not a shiny dolphin).
static var _ride_mat: StandardMaterial3D


static func ride_material() -> StandardMaterial3D:
	if _ride_mat == null:
		_ride_mat = StandardMaterial3D.new()
		_ride_mat.vertex_color_use_as_albedo = true
		_ride_mat.vertex_color_is_srgb = true
		_ride_mat.roughness = 0.3
		_ride_mat.metallic_specular = 0.65
		_ride_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
		_ride_mat.rim_enabled = true
		_ride_mat.rim = 0.35
		_ride_mat.rim_tint = 0.6
	return _ride_mat


func _gloss_all() -> void:
	for mi in _model.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = ride_material()


## A big friendly eye: white, coloured iris, pupil and two sparkles.
## `side` is -1 / +1; `look` tilts the gaze forward (0) or out to the side (1).
func _eye(mk: MeshKit, at: Vector3, side: float, r: float, iris := Color(0.22, 0.42, 0.75), look := 0.55) -> void:
	var out := Vector3(side * look, 0.12, 1.0 - look * 0.5).normalized()
	mk.sphere(Transform3D(Basis.IDENTITY, at), r, Color(1, 1, 1), 6, 10)
	mk.sphere(Transform3D(Basis.IDENTITY, at + out * r * 0.5), r * 0.66, iris, 6, 10)
	mk.sphere(Transform3D(Basis.IDENTITY, at + out * r * 0.78), r * 0.4, Color(0.05, 0.05, 0.09), 5, 8)
	mk.sphere(Transform3D(Basis.IDENTITY, at + out * r * 0.95 + Vector3(-side * r * 0.12, r * 0.32, 0)), r * 0.17, Color.WHITE, 3, 5)
	mk.sphere(Transform3D(Basis.IDENTITY, at + out * r * 0.98 + Vector3(side * r * 0.18, -r * 0.18, 0)), r * 0.08, Color.WHITE, 3, 4)


## Rosy cheek.
func _blush(mk: MeshKit, at: Vector3, r: float) -> void:
	mk.sphere(Transform3D(Basis.IDENTITY.scaled(Vector3(1.0, 0.55, 0.7)), at), r, Color(1.0, 0.62, 0.70), 3, 7)


## A smile: a little arc of beads from `left` to `right`, sagging by `dip`.
func _smile(mk: MeshKit, left: Vector3, right: Vector3, dip: float, w: float, col := Color(0.18, 0.16, 0.28)) -> void:
	for i in 9:
		var t := float(i) / 8.0
		var p := left.lerp(right, t) + Vector3.DOWN * dip * sin(t * PI)
		mk.sphere(Transform3D(Basis.IDENTITY, p), w, col, 3, 5)


## A soft cushion saddle where the kitten sits (model-local position).
func _saddle_pad(mk: MeshKit, at: Vector3, r: float, tilt := 0.0) -> void:
	var cushion := Color(1.0, 0.56, 0.66)
	if skin in ["galaxy", "starlight", "sapphire", "amethyst"]:
		cushion = Color(1.0, 0.86, 0.42)
	var b := Basis(Vector3.RIGHT, tilt)
	mk.cylinder(Transform3D(b, at + b * Vector3(0, -0.04, 0)), r * 1.06, r * 1.06, 0.05, 16, Color(1.0, 0.95, 0.86))
	mk.dome(Transform3D(b, at), r, 0.12, cushion, 4, 16, cushion.darkened(0.1))
	mk.sphere(Transform3D(b, at + b * Vector3(0, 0.11, 0)), 0.05, Color(1.0, 0.85, 0.35), 3, 6)


## Flipper / fin as a rotated flat ellipsoid.
func _flat(mk: MeshKit, at: Vector3, scl: Vector3, rot: Basis, col: Color, bottom := Color(0, 0, 0, 0)) -> void:
	mk.sphere(Transform3D(rot * Basis.from_scale(scl), at), 1.0, col, 5, 10, 0.0, 0.0, 1.0, bottom)


## Tail stock with two rounded fluke lobes, built into `_tail`.
func _fluke_tail(at: Vector3, len: float, r0: float, lobe: Vector3, col: Color, under: Color) -> void:
	_tail = Node3D.new()
	_tail.position = at
	_model.add_child(_tail)
	var tk := MeshKit.new()
	tk.jitter = 0.0
	tk.cylinder(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO), r0, r0 * 0.32, len, 10, col)
	tk.sphere(Transform3D(Basis.IDENTITY, Vector3(0, 0, -len)), r0 * 0.34, col, 4, 8)
	for sx: float in [-1.0, 1.0]:
		_flat(tk, Vector3(sx * lobe.x * 0.72, 0.0, -len - lobe.z * 0.35), lobe, Basis(Vector3.UP, sx * 0.55), col, under)
	var ti := MeshInstance3D.new()
	ti.mesh = tk.commit()
	_tail.add_child(ti)


func _make_spout(at: Vector3, amount: int) -> void:
	_spout = CPUParticles3D.new()
	_spout.emitting = false
	_spout.one_shot = true
	_spout.explosiveness = 0.6
	_spout.amount = amount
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
	_spout.position = at
	_model.add_child(_spout)


func _add_mesh(mk: MeshKit) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mk.commit()
	_model.add_child(mi)


func _build_dolphin() -> void:
	_saddle = Vector3(0, 0.74, 0.02)
	var cols := _skin_colors(Color(0.42, 0.62, 0.92), Color(0.93, 0.96, 1.0))
	var blue: Color = cols[0]
	var belly: Color = cols[1]
	var mk := MeshKit.new()
	mk.jitter = 0.0
	# Sleek body, a round "melon" forehead and a short smiley beak.
	mk.sphere(Transform3D(Basis.from_scale(Vector3(0.6, 0.5, 1.25)), Vector3(0, 0.22, 0.0)), 1.0, blue, 10, 18, 0.0, 0.0, 1.0, belly)
	mk.sphere(Transform3D(Basis.from_scale(Vector3(0.5, 0.47, 0.55)), Vector3(0, 0.36, 1.02)), 1.0, blue, 10, 16, 0.0, 0.0, 1.0, belly)
	mk.sphere(Transform3D(Basis.from_scale(Vector3(0.21, 0.15, 0.36)), Vector3(0, 0.22, 1.52)), 1.0, blue.lightened(0.12), 6, 12, 0.0, 0.0, 1.0, belly)
	# Curved dorsal fin behind her, and two flippers.
	mk.cylinder(Transform3D(Basis(Vector3.RIGHT, -0.75), Vector3(0, 0.62, -0.55)), 0.26, 0.03, 0.62, 8, blue.darkened(0.12))
	for sx: float in [-1.0, 1.0]:
		_flat(mk, Vector3(sx * 0.58, 0.02, 0.5), Vector3(0.36, 0.05, 0.17), Basis(Vector3.BACK, -sx * 0.5) * Basis(Vector3.UP, sx * 0.5), blue.darkened(0.06), belly)
		_eye(mk, Vector3(sx * 0.32, 0.46, 1.3), sx, 0.105)
		_blush(mk, Vector3(sx * 0.33, 0.33, 1.42), 0.07)
	_smile(mk, Vector3(-0.17, 0.25, 1.56), Vector3(0.17, 0.25, 1.56), 0.04, 0.022)
	_saddle_pad(mk, Vector3(0, 0.7, 0.02), 0.3)
	_add_mesh(mk)
	_fluke_tail(Vector3(0, 0.2, -0.85), 1.1, 0.3, Vector3(0.42, 0.05, 0.2), blue, belly)


func _build_turtle() -> void:
	# Turtles float high: the shell sits well above the waves.
	_model.position.y = 0.28
	_saddle = Vector3(0, 0.94, -0.1)
	var cols := _skin_colors(Color(0.36, 0.58, 0.36), Color(0.93, 0.88, 0.62))
	var shell: Color = cols[0]
	var plate: Color = Color(0.55, 0.75, 0.42) if skin == "classic" else cols[0].lightened(0.22)
	var limb_col: Color = Color(0.62, 0.82, 0.55) if skin == "classic" else cols[0].lightened(0.3)
	var belly: Color = cols[1]
	var mk := MeshKit.new()
	mk.jitter = 0.0
	mk.sphere(Transform3D(Basis.from_scale(Vector3(0.95, 0.52, 1.15)), Vector3(0, 0.05, 0)), 1.0, shell, 9, 18, 0.0, 0.0, 1.0, belly)
	# Raised shell plates with lighter edges.
	mk.sphere(Transform3D(Basis.from_scale(Vector3(0.32, 0.09, 0.36)), Vector3(0, 0.55, 0.05)), 1.0, plate, 4, 10)
	for k in 6:
		var a := TAU * k / 6.0 + 0.5
		var c := Vector3(sin(a) * 0.56, 0.0, cos(a) * 0.66)
		var up := 0.44 - c.length() * 0.18
		mk.sphere(Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3(0.25, 0.08, 0.25)), Vector3(c.x, up, c.z)), 1.0, plate, 4, 8)
	mk.cylinder(Transform3D(Basis.from_scale(Vector3(0.98, 1.0, 1.18)), Vector3(0, -0.05, 0)), 1.0, 0.98, 0.12, 22, shell.darkened(0.15))
	# Big friendly head on a short neck.
	mk.cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.08, 0.98)), 0.2, 0.18, 0.38, 10, limb_col)
	mk.sphere(Transform3D(Basis.from_scale(Vector3(0.36, 0.33, 0.4)), Vector3(0, 0.2, 1.36)), 1.0, limb_col, 8, 12)
	for sx: float in [-1.0, 1.0]:
		_eye(mk, Vector3(sx * 0.17, 0.33, 1.6), sx, 0.09, Color(0.32, 0.22, 0.12), 0.35)
		_blush(mk, Vector3(sx * 0.22, 0.14, 1.58), 0.06)
	_smile(mk, Vector3(-0.12, 0.12, 1.74), Vector3(0.12, 0.12, 1.74), 0.035, 0.018)
	_saddle_pad(mk, Vector3(0, 0.6, -0.1), 0.32)
	_add_mesh(mk)
	# Flippers.
	for front: bool in [true, false]:
		for sx: float in [-1.0, 1.0]:
			var f := Node3D.new()
			f.position = Vector3(sx * 0.75, -0.02, 0.55 if front else -0.7)
			f.set_meta("side", sx)
			f.set_meta("front", front)
			var fk := MeshKit.new()
			fk.jitter = 0.0
			var ln := 0.75 if front else 0.4
			fk.sphere(Transform3D(Basis(Vector3.UP, sx * (0.5 if front else -0.6)) * Basis.from_scale(Vector3(ln, 0.07, 0.22)), Vector3(sx * ln * 0.75, 0, 0)), 1.0, limb_col, 4, 10)
			var fi := MeshInstance3D.new()
			fi.mesh = fk.commit()
			f.add_child(fi)
			_model.add_child(f)
			_paddles.append(f)
	_tail = Node3D.new()
	_tail.position = Vector3(0, -0.02, -1.15)
	_model.add_child(_tail)
	var tk := MeshKit.new()
	tk.cylinder(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO), 0.1, 0.0, 0.3, 8, limb_col)
	var ti := MeshInstance3D.new()
	ti.mesh = tk.commit()
	_tail.add_child(ti)


func _build_whale() -> void:
	_saddle = Vector3(0, 1.16, 0.55)
	var cols := _skin_colors(Color(0.36, 0.5, 0.82), Color(0.9, 0.92, 0.98))
	var blue: Color = cols[0]
	var belly: Color = cols[1]
	var mk := MeshKit.new()
	mk.jitter = 0.0
	# A big round friendly whale: long body, huge rounded forehead.
	mk.sphere(Transform3D(Basis.from_scale(Vector3(1.05, 0.86, 1.95)), Vector3(0, 0.25, 0.05)), 1.0, blue, 12, 20, 0.0, 0.0, 1.0, belly)
	mk.sphere(Transform3D(Basis.from_scale(Vector3(1.0, 0.86, 1.0)), Vector3(0, 0.33, 1.3)), 1.0, blue, 12, 20, 0.0, 0.0, 1.0, belly)
	# Little dorsal bump, long side flippers.
	mk.cylinder(Transform3D(Basis(Vector3.RIGHT, -0.9), Vector3(0, 0.95, -1.25)), 0.26, 0.04, 0.42, 8, blue.darkened(0.1))
	for sx: float in [-1.0, 1.0]:
		_flat(mk, Vector3(sx * 1.15, -0.05, 0.85), Vector3(0.72, 0.07, 0.3), Basis(Vector3.BACK, -sx * 0.45) * Basis(Vector3.UP, sx * 0.35), blue.darkened(0.05), belly)
		_eye(mk, Vector3(sx * 0.84, 0.5, 1.55), sx, 0.15, Color(0.2, 0.34, 0.62), 0.75)
		_blush(mk, Vector3(sx * 0.8, 0.34, 1.82), 0.11)
	_smile(mk, Vector3(-0.62, 0.36, 2.05), Vector3(0.62, 0.36, 2.05), 0.1, 0.03, Color(0.16, 0.2, 0.38))
	_saddle_pad(mk, Vector3(0, 1.12, 0.55), 0.36, -0.12)
	_add_mesh(mk)
	_fluke_tail(Vector3(0, 0.25, -1.3), 1.45, 0.44, Vector3(0.7, 0.07, 0.3), blue, belly)
	_make_spout(Vector3(0, 1.18, 1.1), 40)


func _build_orca() -> void:
	_saddle = Vector3(0, 1.06, 0.45)
	var cols := _skin_colors(Color(0.12, 0.13, 0.18), Color(0.97, 0.98, 1.0))
	var dark: Color = cols[0]
	var white: Color = cols[1]
	var mk := MeshKit.new()
	mk.jitter = 0.0
	mk.sphere(Transform3D(Basis.from_scale(Vector3(0.9, 0.78, 1.8)), Vector3(0, 0.24, 0.05)), 1.0, dark, 12, 20, 0.0, 0.0, 1.0, white)
	mk.sphere(Transform3D(Basis.from_scale(Vector3(0.84, 0.74, 0.85)), Vector3(0, 0.32, 1.22)), 1.0, dark, 12, 18, 0.0, 0.0, 1.0, white)
	# White chin and the famous eye patches.
	mk.sphere(Transform3D(Basis.from_scale(Vector3(0.62, 0.26, 0.6)), Vector3(0, 0.06, 1.45)), 1.0, white, 6, 14)
	for sx: float in [-1.0, 1.0]:
		_flat(mk, Vector3(sx * 0.62, 0.66, 1.18), Vector3(0.12, 0.17, 0.36), Basis(Vector3.UP, sx * 0.35) * Basis(Vector3.FORWARD, -sx * 0.5), white)
		_eye(mk, Vector3(sx * 0.68, 0.46, 1.5), sx, 0.11, Color(0.34, 0.24, 0.16), 0.7)
		_blush(mk, Vector3(sx * 0.66, 0.3, 1.72), 0.08)
		_flat(mk, Vector3(sx * 1.0, -0.05, 0.75), Vector3(0.62, 0.08, 0.32), Basis(Vector3.BACK, -sx * 0.5) * Basis(Vector3.UP, sx * 0.3), dark, white)
	_smile(mk, Vector3(-0.42, 0.3, 1.94), Vector3(0.42, 0.3, 1.94), 0.08, 0.026, Color(0.85, 0.88, 0.95))
	# Grey saddle patch, then the tall dorsal fin well behind her back.
	_flat(mk, Vector3(0, 0.86, -0.25), Vector3(0.5, 0.12, 0.42), Basis.IDENTITY, dark.lightened(0.35))
	mk.cylinder(Transform3D(Basis(Vector3.RIGHT, -0.4), Vector3(0, 0.84, -0.75)), 0.3, 0.04, 0.95, 9, dark)
	_saddle_pad(mk, Vector3(0, 1.02, 0.45), 0.34, -0.1)
	_add_mesh(mk)
	_fluke_tail(Vector3(0, 0.24, -1.2), 1.35, 0.4, Vector3(0.66, 0.07, 0.28), dark, white)
	_make_spout(Vector3(0, 1.1, 1.0), 36)


func _build_seahorse() -> void:
	_saddle = Vector3(0, 0.98, -0.05)
	var cols := _skin_colors(Color(1.0, 0.58, 0.44), Color(1.0, 0.9, 0.55))
	var coral: Color = cols[0]
	var belly: Color = cols[1]
	var mk := MeshKit.new()
	mk.jitter = 0.0
	# Round tummy, a tall curved neck and a proper seahorse head.
	mk.sphere(Transform3D(Basis.from_scale(Vector3(0.55, 0.62, 0.95)), Vector3(0, 0.36, 0.0)), 1.0, coral, 10, 16, 0.0, 0.0, 1.0, belly)
	mk.cylinder(Transform3D(Basis(Vector3.RIGHT, 0.55), Vector3(0, 0.7, 0.55)), 0.3, 0.24, 0.72, 12, coral)
	mk.sphere(Transform3D(Basis.from_scale(Vector3(0.34, 0.36, 0.42)), Vector3(0, 1.32, 0.92)), 1.0, coral, 8, 14)
	# Trumpet snout.
	mk.cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5 - 0.15), Vector3(0, 1.24, 1.18)), 0.12, 0.1, 0.42, 10, coral.lightened(0.06))
	mk.cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5 - 0.15), Vector3(0, 1.3, 1.58)), 0.1, 0.14, 0.08, 10, coral.lightened(0.1))
	# Crown spikes.
	for k in 3:
		var z := 0.82 + k * 0.12
		mk.cylinder(Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3(0, 1.62 - k * 0.04, z)), 0.06, 0.0, 0.2, 6, belly)
	# Striped belly rings down the front.
	for k in 6:
		var t := float(k) / 5.0
		var p := Vector3(0, 0.95 - t * 0.7, 0.78 - t * 0.55)
		_flat(mk, p, Vector3(0.24, 0.05, 0.12), Basis(Vector3.RIGHT, -0.6 + t * 0.4), belly)
	# Fan fin on the back.
	_flat(mk, Vector3(0, 0.82, -0.52), Vector3(0.04, 0.32, 0.36), Basis(Vector3.RIGHT, 0.3), belly.lerp(coral, 0.3))
	for sx: float in [-1.0, 1.0]:
		_eye(mk, Vector3(sx * 0.26, 1.42, 1.0), sx, 0.11, Color(0.2, 0.5, 0.45), 0.6)
		_blush(mk, Vector3(sx * 0.27, 1.25, 1.08), 0.07)
		_flat(mk, Vector3(sx * 0.36, 1.32, 0.7), Vector3(0.03, 0.12, 0.16), Basis(Vector3.UP, sx * 0.4), belly)
	_smile(mk, Vector3(-0.1, 1.17, 1.38), Vector3(0.1, 1.17, 1.38), 0.025, 0.016)
	_saddle_pad(mk, Vector3(0, 0.94, -0.05), 0.28, -0.05)
	_add_mesh(mk)
	# A curly tail under the water.
	_tail = Node3D.new()
	_tail.position = Vector3(0, 0.1, -0.8)
	_model.add_child(_tail)
	var tk := MeshKit.new()
	tk.jitter = 0.0
	for k in 9:
		var a := k * 0.55
		var p := Vector3(0, -sin(a) * 0.32, -0.12 - (1.0 - cos(a)) * 0.2 + k * -0.04)
		tk.sphere(Transform3D(Basis.IDENTITY, p), 0.22 - k * 0.018, coral if k % 2 == 0 else coral.lerp(belly, 0.35), 5, 9)
	var ti := MeshInstance3D.new()
	ti.mesh = tk.commit()
	_tail.add_child(ti)


func _build_narwhal() -> void:
	_saddle = Vector3(0, 0.82, 0.0)
	var cols := _skin_colors(Color(0.62, 0.76, 0.92), Color(0.96, 0.98, 1.0))
	var body: Color = cols[0]
	var belly: Color = cols[1]
	var mk := MeshKit.new()
	mk.jitter = 0.0
	mk.sphere(Transform3D(Basis.from_scale(Vector3(0.66, 0.56, 1.3)), Vector3(0, 0.22, 0.0)), 1.0, body, 10, 18, 0.0, 0.0, 1.0, belly)
	mk.sphere(Transform3D(Basis.from_scale(Vector3(0.56, 0.5, 0.56)), Vector3(0, 0.34, 1.02)), 1.0, body, 10, 16, 0.0, 0.0, 1.0, belly)
	# Freckles on its back.
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	for k in 10:
		var a := rng.randf_range(-0.9, 0.9)
		var z := rng.randf_range(-0.9, 0.8)
		mk.sphere(Transform3D(Basis.from_scale(Vector3(1.0, 0.4, 1.0)), Vector3(sin(a) * 0.5, 0.22 + cos(a) * 0.5, z)), rng.randf_range(0.05, 0.08), body.darkened(0.22), 3, 6)
	# Golden spiral horn.
	var horn_b := Basis(Vector3.RIGHT, PI * 0.5 - 0.18)
	var base := Vector3(0, 0.5, 1.48)
	mk.cylinder(Transform3D(horn_b, base), 0.11, 0.012, 1.35, 10, Color(1.0, 0.9, 0.5))
	for k in 14:
		var t := float(k) / 13.0
		var along := horn_b * Vector3(0, t * 1.3, 0)
		var a := t * TAU * 3.0
		var rr := lerpf(0.11, 0.02, t)
		mk.sphere(Transform3D(Basis.IDENTITY, base + along + horn_b * Vector3(cos(a) * rr, 0, sin(a) * rr)), lerpf(0.035, 0.012, t), Color(1.0, 0.98, 0.82), 3, 5)
	for sx: float in [-1.0, 1.0]:
		_flat(mk, Vector3(sx * 0.62, 0.02, 0.5), Vector3(0.36, 0.05, 0.17), Basis(Vector3.BACK, -sx * 0.5) * Basis(Vector3.UP, sx * 0.5), body.darkened(0.08), belly)
		_eye(mk, Vector3(sx * 0.36, 0.44, 1.3), sx, 0.105, Color(0.3, 0.45, 0.7))
		_blush(mk, Vector3(sx * 0.38, 0.3, 1.42), 0.075)
	_smile(mk, Vector3(-0.2, 0.24, 1.55), Vector3(0.2, 0.24, 1.55), 0.05, 0.022)
	_saddle_pad(mk, Vector3(0, 0.78, 0.0), 0.3)
	_add_mesh(mk)
	_fluke_tail(Vector3(0, 0.2, -0.9), 1.1, 0.32, Vector3(0.44, 0.05, 0.2), body, belly)


func _build_duck() -> void:
	_model.position.y = 0.24
	_saddle = Vector3(0, 0.86, -0.12)
	var cols := _skin_colors(Color(1.0, 0.86, 0.18), Color(1.0, 0.52, 0.14))
	var yellow: Color = cols[0]
	var bill: Color = cols[1]
	var mk := MeshKit.new()
	mk.jitter = 0.0
	# Plump rubber duck body.
	mk.sphere(Transform3D(Basis.from_scale(Vector3(0.95, 0.68, 1.25)), Vector3(0, 0.05, 0)), 1.0, yellow, 10, 18)
	for sx: float in [-1.0, 1.0]:
		mk.sphere(Transform3D(Basis(Vector3.UP, sx * 0.15) * Basis.from_scale(Vector3(0.22, 0.34, 0.65)), Vector3(sx * 0.9, 0.12, -0.05)), 1.0, yellow.darkened(0.05), 6, 12)
	# Big cheerful head, orange bill and a little tuft.
	mk.sphere(Transform3D(Basis.from_scale(Vector3(0.56, 0.54, 0.56)), Vector3(0, 0.84, 0.92)), 1.0, yellow, 10, 16)
	mk.sphere(Transform3D(Basis.from_scale(Vector3(0.34, 0.13, 0.36)), Vector3(0, 0.72, 1.48)), 1.0, bill, 6, 12)
	mk.sphere(Transform3D(Basis.from_scale(Vector3(0.3, 0.08, 0.3)), Vector3(0, 0.62, 1.44)), 1.0, bill.darkened(0.08), 5, 10)
	mk.sphere(Transform3D(Basis.from_scale(Vector3(0.12, 0.2, 0.2)), Vector3(0, 1.38, 0.85)), 1.0, yellow.lightened(0.08), 5, 8)
	for sx: float in [-1.0, 1.0]:
		_eye(mk, Vector3(sx * 0.27, 0.98, 1.3), sx, 0.1, Color(0.18, 0.14, 0.12), 0.45)
		_blush(mk, Vector3(sx * 0.36, 0.78, 1.32), 0.08)
	_saddle_pad(mk, Vector3(0, 0.62, -0.12), 0.3)
	_add_mesh(mk)
	_tail = Node3D.new()
	_tail.position = Vector3(0, 0.3, -1.05)
	_model.add_child(_tail)
	var tk := MeshKit.new()
	tk.cylinder(Transform3D(Basis(Vector3.RIGHT, -0.85), Vector3(0, 0, -0.1)), 0.28, 0.04, 0.55, 10, yellow)
	var ti := MeshInstance3D.new()
	ti.mesh = tk.commit()
	_tail.add_child(ti)

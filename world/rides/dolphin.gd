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
var _beat := 0.0
var _model: SeaFriendModel
var _spray: CPUParticles3D
var _wake: MeshInstance3D
var _wake_mat: ShaderMaterial
var _shore_t := 0.0
## "dolphin", "turtle", "whale", "orca", "seahorse", "narwhal" or "duck".
var kind := "dolphin"
var skin := "classic"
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
	_beat += delta * (6.0 + speed * 0.5)
	_model.stroke(_beat)
	if _spout:
		_spout_t -= delta
		if _spout_t <= 0.0 and not _air:
			_spout_t = randf_range(4.0, 7.0)
			_spout.restart()
			Sfx.play("splash", global_position, 1.4, -10.0)
	var saddle := _model.to_global(_model.seat)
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
	_model = SeaFriendModel.new(kind, skin, SKIN_PALETTES.get(skin, []))
	# At cruise height their short snouts and smiles should clear the water.
	# The wake stays at sea level and the seat moves with the model.
	if kind in ["dolphin", "narwhal", "whale", "orca"]:
		_model.position.y = 0.25
	add_child(_model, false, Node.INTERNAL_MODE_BACK)
	if kind in ["whale", "orca"]:
		_make_spout(_model.spout, 40 if kind == "whale" else 36)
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

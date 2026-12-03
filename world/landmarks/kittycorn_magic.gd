class_name KittycornMagic
extends Interactable
## Kittycorn's magic (see KittycornGarden). On the rainbow heart the cat floats up into a whirl
## of rainbow ribbons out of her horn, is wrapped in a little cloud, and comes out as a
## kittycorn. The first time she gives her a rainbow collar, and from then on the cat maker
## and the mirror have a kittycorn too. Once more, and the cat looks as it did before.

const GIFT := "rainbow_collar_rainbow"
## When what happens, in seconds.
const BEAM := 0.55
const WRAP := 1.75
const CHANGE := 2.55
const OPEN := 2.75
const DOWN := 3.55
const END := 4.3
const HIGH := 1.15

var home: KittycornGarden

var _t := 0.0
var _into := true
var _changed := false
var _wrapped := false
var _open := false
var _note := 0
var _from := Vector3.ZERO
var _spin := 0.0
var _ribbons: MeshInstance3D
var _beam: MeshInstance3D
var _ribbon_mat: ShaderMaterial
var _beam_mat: ShaderMaterial
var _puffs: Array[MeshInstance3D] = []
var _stars: CPUParticles3D
var _light: OmniLight3D


func _ready() -> void:
	icon = Icon.HORN
	active_icon = Icon.HORN
	position = KittycornGarden.spot(KittycornGarden.HEART)
	zone_radius = 0.95
	zone_height = 2.2
	prompt_height = 2.3
	super()
	_ribbon_mat = _magic_mat(0)
	_beam_mat = _magic_mat(1)
	var strips := _strips()
	_ribbons = _show(strips, _ribbon_mat)
	_beam = _show(strips, _beam_mat)
	_stars = make_burst(90, 0.2)
	add_child(_stars)
	_light = OmniLight3D.new()
	_light.omni_range = 6.0
	_light.light_color = Color(1.0, 0.82, 1.0)
	_light.visible = false
	add_child(_light)


func _magic_mat(kind: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://world/landmarks/magic_ribbon.gdshader")
	m.set_shader_parameter("kind", kind)
	return m


func _show(mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 4.0
	mi.visible = false
	add_child(mi)
	return mi


## Seven ribbons, one for each colour. The shader lays them out: UV = along it and across it,
## UV2.x = which one.
static func _strips() -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()
	var bits := 44
	for k in 7:
		for i in bits + 1:
			for s in 2:
				v.append(Vector3(0.0, 1.0, 0.0))
				uv.append(Vector2(float(i) / bits, s * 2.0 - 1.0))
				uv2.append(Vector2(k / 7.0, 0.0))
				col.append(KittycornParts.rainbow(k / 6.0).lerp(Color.WHITE, 0.12))
	for k in 7:
		for i in bits:
			var a := (k * (bits + 1) + i) * 2
			idx.append_array([a, a + 1, a + 2, a + 1, a + 3, a + 2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


## Stars in all colours.
static func make_burst(amount: int, size: float) -> CPUParticles3D:
	var sp := CPUParticles3D.new()
	sp.emitting = false
	sp.one_shot = true
	sp.amount = amount
	sp.lifetime = 1.7
	sp.explosiveness = 0.94
	sp.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sp.emission_sphere_radius = 0.5
	sp.spread = 180.0
	sp.gravity = Vector3(0, -0.8, 0)
	sp.initial_velocity_min = 1.2
	sp.initial_velocity_max = 4.2
	sp.damping_min = 1.4
	sp.damping_max = 2.6
	sp.scale_amount_min = 0.5
	sp.scale_amount_max = 1.5
	var shrink := Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(0.6, 0.8))
	shrink.add_point(Vector2(1.0, 0.0))
	sp.scale_amount_curve = shrink
	var hues := Gradient.new()
	hues.offsets = PackedFloat32Array([0.0, 0.2, 0.4, 0.6, 0.8, 1.0])
	hues.colors = PackedColorArray([Color(1.0, 0.62, 0.74), Color(1.0, 0.88, 0.5), Color(0.6, 1.0, 0.72), Color(0.6, 0.86, 1.0), Color(0.84, 0.7, 1.0), Color(1.0, 0.98, 0.92)])
	sp.color_initial_ramp = hues
	var qm := QuadMesh.new()
	qm.size = Vector2.ONE * size
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.vertex_color_use_as_albedo = true
	FxMat.sprite(qm, sm, "sparkle")
	sp.mesh = qm
	return sp


# ---------------------------------------------------------------------------
# Before it
# ---------------------------------------------------------------------------

## A cat is coming: build what she will turn into now, so that nothing stops then.
func get_ready(p: KittenPlayer) -> void:
	var one := p.is_kittycorn()
	icon = Icon.CAT if one else Icon.HORN
	active_icon = icon
	if rider == null:
		Kitten.warm(Game.look_before_magic() if one else KittenPlayer.kittycorn_breed())


func can_use(p: KittenPlayer) -> bool:
	return super(p) and home != null and home.cat != null and p.is_on_floor()


# ---------------------------------------------------------------------------
# The magic
# ---------------------------------------------------------------------------

func begin(p: KittenPlayer) -> void:
	_t = 0.0
	_into = not p.is_kittycorn()
	_changed = false
	_wrapped = false
	_open = false
	_note = 0
	_spin = 0.0
	_from = p.global_position
	Kitten.warm(KittenPlayer.kittycorn_breed() if _into else Game.look_before_magic())
	home.wave_hello(0.1)
	home.cat.pose = Kitten.Anim.SIT
	home.cat.kitten.set_face(Kitten.Face.HAPPY, 4.5)
	home.cat.kitten.meow()
	Sfx.play("meow", home.cat.global_position + Vector3.UP, 1.45, -4.0)
	if p.camera:
		# Both of them side by side, under the rainbow.
		p.camera.vista(_front(), END + 0.5, -2.3, home.to_global(Vector3(0.1, 1.7, 0.0)))


func _front() -> float:
	var f := home.global_basis.z
	return atan2(f.x, f.z) - 0.12


## Where a point of the garden is for us.
func _mid() -> Vector3:
	return Vector3.UP * (0.72 + _lift())


func _lift() -> float:
	if _t < DOWN:
		return HIGH * smoothstep(BEAM, WRAP + 0.3, _t) + 0.05 * sin(_t * 5.0) * smoothstep(WRAP, WRAP + 0.4, _t)
	return HIGH * (1.0 - smoothstep(DOWN, END - 0.15, _t))


func drive(p: KittenPlayer, delta: float) -> void:
	_t += delta
	var cat := home.cat
	var spot := global_position + Vector3.UP * 0.1
	home.glow(1.0 if _t < OPEN else 0.5)
	cat._face(p.global_position, delta * 1.6)
	# She hops onto the heart, rises, whirls round and comes down again.
	var k := smoothstep(0.0, 0.4, _t)
	p.global_position = _from.lerp(spot, k) + Vector3.UP * (0.35 * sin(minf(_t / 0.4, 1.0) * PI) + _lift())
	p.velocity = Vector3.ZERO
	var to := cat.global_position - spot
	var yaw := atan2(to.x, to.z)
	var fast := smoothstep(BEAM, CHANGE, _t) * (1.0 - smoothstep(OPEN, DOWN, _t))
	_spin += delta * 13.0 * fast
	if _t >= OPEN:
		# (The last of it brings her face round to the front.)
		_spin = lerp_angle(_spin, _front() + 0.35 - yaw, 1.0 - exp(-delta * 5.0 * smoothstep(OPEN, DOWN, _t)))
	p.set_facing(yaw + _spin)
	p.kitten.rotation = Vector3(0.0, yaw + _spin, 0.0)
	p.kitten.anim = Kitten.Anim.IDLE if _t < BEAM + 0.2 or _t > DOWN + 0.45 else Kitten.Anim.JUMP
	_draw_magic(cat)
	# An arpeggio that climbs with her.
	var due := int((_t - BEAM) / 0.155)
	if _t > BEAM and _t < CHANGE and due >= _note:
		Sfx.note(mini(_note, 12), p.global_position)
		_note += 1
	if _t >= WRAP and not _wrapped:
		_wrap()
	if _t >= CHANGE and not _changed:
		_changed = true
		if _into:
			p.become_kittycorn()
		else:
			p.turn_back()
	if _t >= OPEN and not _open:
		_pop(p)
	if _t >= END:
		p.end_activity()
		p.celebrate()


func _draw_magic(cat: NpcKitten) -> void:
	var out := smoothstep(OPEN, OPEN + 0.5, _t)
	_beam.visible = _t > BEAM - 0.1 and out < 1.0
	_ribbons.visible = _t > BEAM + 0.25 and out < 1.0
	_light.visible = _t > BEAM and _t < END
	_light.light_energy = 2.2 * smoothstep(BEAM, WRAP, _t) * (1.0 - smoothstep(OPEN, END, _t))
	_light.position = _mid()
	_beam_mat.set_shader_parameter("from", to_local(cat.kitten.horn_tip()))
	_beam_mat.set_shader_parameter("to", _mid())
	_beam_mat.set_shader_parameter("grow", smoothstep(BEAM - 0.1, BEAM + 0.45, _t))
	_beam_mat.set_shader_parameter("fade", 1.0 - smoothstep(CHANGE - 0.3, OPEN, _t))
	_ribbons.position = _mid()
	_ribbon_mat.set_shader_parameter("grow", smoothstep(BEAM + 0.25, WRAP, _t))
	_ribbon_mat.set_shader_parameter("wide", lerpf(0.95, 1.2, smoothstep(WRAP, CHANGE, _t)) + 1.4 * out)
	_ribbon_mat.set_shader_parameter("fade", 1.0 - out)


## A little cloud closes round her.
func _wrap() -> void:
	_wrapped = true
	var paint := ShaderMaterial.new()
	paint.shader = load("res://world/landmarks/soft_paint.gdshader")
	var tints: Array[Color] = [Color(1.0, 0.93, 0.98), Color(1.0, 0.84, 0.92), Color(0.91, 0.86, 1.0), Color(0.84, 0.94, 1.0), Color(0.88, 1.0, 0.95)]
	for k in 15:
		var mk := MeshKit.new()
		mk.jitter = 0.0
		mk.ball(Transform3D.IDENTITY, Color(tints[k % tints.size()], 0.75), 9, 14)
		var mi := MeshInstance3D.new()
		mi.mesh = mk.commit()
		mi.mesh.surface_set_material(0, paint)
		# (Evenly all round.)
		var y := 1.0 - 2.0 * (k + 0.5) / 15.0
		var a := k * 2.39996
		var d := Vector3(cos(a) * sqrt(1.0 - y * y), y * 0.92, sin(a) * sqrt(1.0 - y * y))
		mi.set_meta("out", d)
		mi.position = _mid() + d * 1.9
		mi.scale = Vector3.ONE * 0.01
		add_child(mi)
		_puffs.append(mi)
		var tw := mi.create_tween().set_parallel()
		tw.tween_property(mi, "position", Vector3.UP * (0.72 + HIGH) + d * 0.62, CHANGE - WRAP - 0.1 + 0.012 * k).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.tween_property(mi, "scale", Vector3.ONE * (0.62 + 0.10 * (k % 3)), CHANGE - WRAP - 0.1 + 0.012 * k).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play("swoosh", to_global(_mid()), 1.2, -5.0)


## The cloud bursts into stars, and there she is.
func _pop(p: KittenPlayer) -> void:
	_open = true
	for mi in _puffs:
		var d: Vector3 = mi.get_meta("out")
		var tw := mi.create_tween().set_parallel()
		tw.tween_property(mi, "position", mi.position + d * 1.5 + Vector3.UP * 0.25, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(mi, "scale", Vector3.ONE * 0.01, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.chain().tween_callback(mi.queue_free)
	_puffs.clear()
	_stars.position = _mid()
	_stars.restart()
	Sfx.play("badge", p.global_position, 1.12, -3.0)
	Sfx.play("sparkle", p.global_position)
	p.kitten.horn_glow = 1.0
	p.kitten.set_face(Kitten.Face.HAPPY, 4.0)
	Game.rumble(0.3, 0.4, 0.15)


func finish(p: KittenPlayer) -> void:
	# (Stopped in the middle of it: whatever had begun is done.)
	if not _changed and _t >= WRAP:
		_changed = true
		if _into:
			p.become_kittycorn()
		else:
			p.turn_back()
	for mi in _puffs:
		mi.queue_free()
	_puffs.clear()
	_beam.visible = false
	_ribbons.visible = false
	_light.visible = false
	p.kitten.horn_glow = 0.0
	if p.camera and _t < END:
		p.camera.vista(_front(), 0.0)
	get_ready(p)
	if _changed and _into:
		home.wave_hello(2.2)
		if not Game.owned.has(GIFT):
			RewardPop.spawn(home, home.to_global(Vector3(0.0, 1.5, 0.7)), GIFT, p)


## Nothing stops it: it is over in a moment.
func on_jump(_p: KittenPlayer) -> void:
	pass


func on_action(_p: KittenPlayer) -> void:
	pass

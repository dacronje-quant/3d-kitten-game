class_name DayNight
extends Node
## Sunny day or starry night for the whole sea. Napping in her bed switches
## between them (with a sunset on the way). One DirectionalLight3D is the sun by
## day and the moon by night; the sky shader draws whichever disc it is.
##
## At night, every node in the group "night_lights" (lamps, windows) turns on
## and "day_only" nodes hide; "night_only" nodes (fireflies) show.

enum Phase { DAY, SUNSET, NIGHT }

const SKY_SHADER := preload("res://world/sky.gdshader")

signal night_changed(is_night: bool)
signal phase_changed(new_phase: Phase)

const DAY := {
	"top": Color(0.30, 0.56, 0.96), "horizon": Color(0.76, 0.87, 0.99), "ground": Color(0.2, 0.42, 0.62),
	"disc": Color(1.0, 0.95, 0.8), "light": Color(1.0, 0.95, 0.86), "energy": 1.2, "ambient": 0.58,
	"fog": Color(0.74, 0.85, 0.98), "rot": Vector3(-50.0, -35.0, 0.0), "glow": 0.25,
}
const DUSK := {
	"top": Color(0.32, 0.36, 0.7), "horizon": Color(1.0, 0.66, 0.5), "ground": Color(0.22, 0.25, 0.45),
	"disc": Color(1.0, 0.62, 0.38), "light": Color(1.0, 0.68, 0.48), "energy": 0.78, "ambient": 0.62,
	"fog": Color(0.95, 0.72, 0.62), "rot": Vector3(-11.0, -35.0, 0.0), "glow": 0.58,
}
const NIGHT := {
	"top": Color(0.03, 0.05, 0.16), "horizon": Color(0.16, 0.2, 0.4), "ground": Color(0.04, 0.07, 0.16),
	"disc": Color(0.92, 0.94, 1.0), "light": Color(0.62, 0.72, 1.0), "energy": 0.38, "ambient": 1.1,
	"fog": Color(0.12, 0.16, 0.32), "rot": Vector3(-42.0, 150.0, 0.0), "glow": 0.12,
}

var env: Environment
var sun: DirectionalLight3D
var sky_mat: ShaderMaterial
## 0 = day, 0.5 = golden sunset, 1 = night.
var amount := 0.0
var phase: Phase = Phase.DAY
var _tween: Tween


func _ready() -> void:
	add_to_group("day_night")
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = SKY_SHADER
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.0
	env.tonemap_white = 4.0
	env.fog_enabled = true
	# Distance fog only: islands fade softly into the horizon, nearby stays crisp.
	env.fog_density = 0.0013
	env.fog_sky_affect = 0.0
	env.fog_aerial_perspective = 0.45
	# The haze takes the sun's colour where one looks towards it (strength: see apply).
	env.fog_sun_scatter = 0.06
	env.glow_enabled = true
	env.glow_intensity = 0.32
	# No bloom wash (it veiled the whole picture in milk); glow only from
	# genuinely bright things: lamps, fireflies, magic, sun glitter.
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.19
	env.adjustment_contrast = 1.07
	env.adjustment_color_correction = _grade()
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.shadow_blur = 2.0
	sun.shadow_normal_bias = 1.5
	sun.shadow_bias = 0.055
	sun.directional_shadow_max_distance = 56.0
	sun.directional_shadow_fade_start = 0.80
	sun.directional_shadow_split_1 = 0.28
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	add_child(sun)
	var saved_phase := int(Game.flags.get("time_phase", Phase.NIGHT if Game.has_flag("night") else Phase.DAY))
	phase = clampi(saved_phase, Phase.DAY, Phase.NIGHT) as Phase
	amount = phase_amount(phase)
	apply(amount)
	refresh.call_deferred()


## The grade: a breath of blue in the shadows, a little cream in the lights. The middle
## tones, where the kittens' coats are, stay as they were painted.
static func _grade() -> GradientTexture1D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.22, 0.5, 0.8, 1.0])
	g.colors = PackedColorArray([Color(0.0, 0.0, 0.006), Color(0.212, 0.215, 0.228), Color(0.5, 0.5, 0.5), Color(0.822, 0.814, 0.806), Color(1.0, 1.0, 1.0)])
	var tex := GradientTexture1D.new()
	tex.gradient = g
	return tex


static func phase_amount(p: Phase) -> float:
	match p:
		Phase.SUNSET:
			return 0.5
		Phase.NIGHT:
			return 1.0
		_:
			return 0.0


## Re-applies the current time of day (call after new lights are added).
func refresh() -> void:
	apply(amount)


func is_night() -> bool:
	return amount > 0.65


## Direct Day <-> Night switch (used by Bed naps).
func toggle() -> void:
	set_night(not is_night())


## Cycles Day -> Golden Sunset -> Starry Night -> Day (HUD button / T key).
func cycle(seconds := 2.4) -> void:
	var next := ((int(phase) + 1) % 3) as Phase
	set_phase(next, seconds)


func set_phase(p: Phase, seconds := 2.8) -> void:
	var was_night := phase == Phase.NIGHT
	phase = p
	var now_night := p == Phase.NIGHT
	Game.set_flag("time_phase", int(p))
	Game.set_flag("night", now_night)
	phase_changed.emit(p)
	if now_night != was_night:
		night_changed.emit(now_night)
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(apply, amount, phase_amount(p), seconds).set_trans(Tween.TRANS_SINE)


func set_night(on: bool, seconds := 3.5) -> void:
	var target := Phase.NIGHT if on else Phase.DAY
	var was_night := phase == Phase.NIGHT
	set_phase(target, seconds)
	if on == was_night:
		night_changed.emit(on)


func apply(t: float) -> void:
	amount = t
	var a: Dictionary
	var b: Dictionary
	var k: float
	if t < 0.5:
		a = DAY
		b = DUSK
		k = t * 2.0
	else:
		a = DUSK
		b = NIGHT
		k = (t - 0.5) * 2.0
	var swap := 0.68
	sky_mat.set_shader_parameter("top_color", (a.top as Color).lerp(b.top, k))
	sky_mat.set_shader_parameter("horizon_color", (a.horizon as Color).lerp(b.horizon, k))
	sky_mat.set_shader_parameter("ground_color", (a.ground as Color).lerp(b.ground, k))
	sky_mat.set_shader_parameter("disc_color", (a.disc as Color).lerp(b.disc, k))
	sky_mat.set_shader_parameter("glow", lerpf(a.glow, b.glow, k))
	sky_mat.set_shader_parameter("stars", smoothstep(swap, 1.0, t))
	sky_mat.set_shader_parameter("moon", 1.0 if t > swap else 0.0)
	sky_mat.set_shader_parameter("disc_size", 0.045 if t <= swap else 0.06)
	sun.light_color = (a.light as Color).lerp(b.light, k)
	# Sunset (t = 0.5) stays warmly lit; the sun-to-moon shadow swap happens at t = 0.68.
	var dip := clampf(1.0 - absf(t - swap) / 0.10, 0.0, 1.0)
	sun.light_energy = lerpf(a.energy, b.energy, k) * (1.0 - 0.85 * dip)
	if t <= 0.5:
		sun.rotation_degrees = (DAY.rot as Vector3).lerp(DUSK.rot, t * 2.0)
	elif t <= swap:
		sun.rotation_degrees = (DUSK.rot as Vector3).lerp(Vector3(-3.0, -35.0, 0.0), (t - 0.5) / (swap - 0.5))
	else:
		var moon_low := Vector3(-6.0, 150.0, 0.0)
		sun.rotation_degrees = moon_low.lerp(NIGHT.rot, (t - swap) / (1.0 - swap))
	env.ambient_light_energy = lerpf(a.ambient, b.ambient, k)
	env.fog_light_color = (a.fog as Color).lerp(b.fog, k)
	env.glow_intensity = lerpf(0.32, 0.58, t)
	env.fog_sun_scatter = lerpf(lerpf(0.06, 0.30, smoothstep(0.0, 0.5, t)), 0.04, smoothstep(0.5, 1.0, t))
	var lit := sun.light_color.srgb_to_linear() * sun.light_energy
	RenderingServer.global_shader_parameter_set("light_dir", Basis.from_euler(sun.rotation).z)
	RenderingServer.global_shader_parameter_set("light_tint", Vector3(lit.r, lit.g, lit.b))
	_sync_ocean(t, a, b, k)
	# The world shaders fade their drifting cloud shadows out at night.
	MeshKit.set_night(t)
	# (How much a kittycorn's fur glows, see kitten_coat.gdshaderinc.)
	RenderingServer.global_shader_parameter_set("daylight", lerpf(1.0, 0.16, smoothstep(0.1, 0.85, t)))
	for n in get_tree().get_nodes_in_group("night_shader"):
		if n.has_method("set_night_amount"):
			n.set_night_amount(t)
	var on := t > swap
	for n in get_tree().get_nodes_in_group("night_lights"):
		_set_light(n, t)
	for n in get_tree().get_nodes_in_group("night_only"):
		(n as Node3D).visible = on
	for n in get_tree().get_nodes_in_group("day_only"):
		(n as Node3D).visible = not on


func _sync_ocean(t: float, a: Dictionary, b: Dictionary, k: float) -> void:
	var deep_day := Color(0.08, 0.36, 0.68)
	var deep_dusk := Color(0.14, 0.22, 0.48)
	var deep_night := Color(0.03, 0.08, 0.24)
	var mid_day := Color(0.14, 0.62, 0.84)
	var mid_dusk := Color(0.28, 0.42, 0.68)
	var mid_night := Color(0.06, 0.16, 0.38)
	var shal_day := Color(0.28, 0.90, 0.86)
	var shal_dusk := Color(0.45, 0.68, 0.78)
	var shal_night := Color(0.12, 0.36, 0.54)
	var deep := deep_day.lerp(deep_dusk, k) if t < 0.5 else deep_dusk.lerp(deep_night, k)
	var mid := mid_day.lerp(mid_dusk, k) if t < 0.5 else mid_dusk.lerp(mid_night, k)
	var shal := shal_day.lerp(shal_dusk, k) if t < 0.5 else shal_dusk.lerp(shal_night, k)
	var sky_ref := (a.horizon as Color).lerp(b.horizon, k)
	var glint := (a.disc as Color).lerp(b.disc, k)
	DistantIsland.set_sky_light(sky_ref * lerpf(1.0, 0.55, smoothstep(0.5, 1.0, t)))
	# Direction toward the sun/moon in world space (opposite DirectionalLight3D forward -Z).
	var sdir := sun.global_basis.z.normalized()
	for oc in get_tree().get_nodes_in_group("ocean"):
		var mi := oc as MeshInstance3D
		if mi and mi.material_override is ShaderMaterial:
			var sm := mi.material_override as ShaderMaterial
			sm.set_shader_parameter("deep_color", deep)
			sm.set_shader_parameter("mid_color", mid)
			sm.set_shader_parameter("shallow_color", shal)
			sm.set_shader_parameter("sky_reflect_color", sky_ref)
			sm.set_shader_parameter("sun_dir", sdir)
			sm.set_shader_parameter("sun_glint_color", glint)
			sm.set_shader_parameter("night_amount", t)


func _set_light(n: Node, t: float) -> void:
	var w := smoothstep(0.42, 0.85, t)
	if n is Light3D:
		var l := n as Light3D
		if not l.has_meta("full_energy"):
			l.set_meta("full_energy", l.light_energy)
		l.light_energy = float(l.get_meta("full_energy")) * w
		l.visible = w > 0.01
	elif n is Node3D:
		(n as Node3D).visible = w > 0.3

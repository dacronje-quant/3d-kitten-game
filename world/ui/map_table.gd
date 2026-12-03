class_name MapTable
extends Control
## The archipelago as a toy sea on a table: each island's own distant model at a
## size you can read, on glinting water, with drifting clouds and the player's
## own kitten standing where she is. WorldMapUI draws the names, medals and
## yarn counts on top, using `to_screen()` to find every island.

## Islands are drawn this much bigger than life, so they fill the sea.
const PLUMP := 2.25
const PITCH := 0.90
## The tray is wide and the archipelago is round: spread it out sideways.
const SPREAD := 1.42

const WATER := """
shader_type spatial;
render_mode specular_schlick_ggx;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 isles[10];
uniform int count = 0;
uniform vec3 pick = vec3(0.0, 0.0, -1.0);
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = w.xz;
	float n1 = texture(noise_tex, p * 0.0016 + TIME * vec2(0.006, 0.003)).r;
	float n2 = texture(noise_tex, p * 0.0043 - TIME * vec2(0.005, 0.009)).r;
	float n = n1 * 0.6 + n2 * 0.4;
	// Rolling swell: long crests that catch the light.
	float sw = sin(p.x * 0.030 + p.y * 0.055 + n1 * 9.0 + TIME * 0.9) * 0.5 + 0.5;
	vec3 deep = vec3(0.012, 0.115, 0.42);
	vec3 mid = vec3(0.03, 0.30, 0.74);
	vec3 shal = vec3(0.06, 0.62, 0.70);
	vec3 col = mix(deep, mid, smoothstep(0.30, 0.75, n) * 0.75 + sw * 0.25);
	float foam = 0.0;
	float shore = 0.0;
	for (int i = 0; i < count; i++) {
		float d = length((p - isles[i].xy) * vec2(1.0, 1.06)) - isles[i].z;
		d += (texture(noise_tex, p * 0.006 + float(i) * 0.37).r - 0.5) * 16.0;
		shore = max(shore, 1.0 - smoothstep(-4.0, 34.0, d));
		float ring = fract(d * 0.040 - TIME * 0.16);
		foam = max(foam, smoothstep(0.80, 0.90, ring) * smoothstep(1.0, 0.93, ring) * (1.0 - smoothstep(6.0, 44.0, d)) * step(0.0, d) * 0.8);
	}
	col = mix(col, shal, shore * 0.9);
	col = mix(col, vec3(0.86, 0.97, 1.0), foam * 0.7);
	if (pick.z > 0.0) {
		float d = abs(length((p - pick.xy) * vec2(1.0, 1.06)) - pick.z - 16.0 - sin(TIME * 4.0) * 2.5);
		float ring = 1.0 - smoothstep(3.0, 6.0, d);
		col = mix(col, vec3(1.0, 0.62, 0.06), ring);
	}
	float crest = smoothstep(0.80, 0.98, sw * (0.6 + n2 * 0.8));
	float tw = smoothstep(0.80, 0.92, texture(noise_tex, p * 0.021 + TIME * vec2(0.02, -0.013)).b * (0.6 + n2 * 0.7));
	ALBEDO = col;
	EMISSION = vec3(0.65, 0.85, 1.0) * crest * 0.10 + vec3(1.0, 0.97, 0.88) * tw * 0.55;
	ROUGHNESS = 0.35;
	SPECULAR = 0.35;
}
"""

var isles: Array[Dictionary] = []      # [{id, pos: Vector2, radius}]
var selected := ""
var _vp: SubViewport
var _cam: Camera3D
var _water: ShaderMaterial
var _nodes: Dictionary = {}            # id -> Node3D
var _lift: Dictionary = {}
var _clouds: Node3D
var _cat: Node3D
var _kitten: Kitten
var _t := 0.0
var _mid := Vector2.ZERO
var _span := Vector2(400, 400)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lo := Vector2(-60, -60)
	var hi := Vector2(60, 60)
	for i in isles:
		var p := _spread(i.pos)
		var r: float = float(i.radius) * PLUMP
		lo = lo.min(p - Vector2(r, r * 1.35))
		hi = hi.max(p + Vector2(r, r * 1.55))
	_mid = (lo + hi) * 0.5
	_span = hi - lo
	_vp = UiStage.new_studio()
	_vp.msaa_3d = Viewport.MSAA_2X
	_vp.transparent_bg = false
	_vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE if UiStage.enabled() else SubViewport.UPDATE_DISABLED
	add_child(_vp)
	_cam = Camera3D.new()
	_cam.fov = 30.0
	_cam.near = 20.0
	_cam.far = 4000.0
	_vp.add_child(_cam)
	if UiStage.enabled():
		_build()
		var pic := TextureRect.new()
		pic.texture = _vp.get_texture()
		pic.set_anchors_preset(Control.PRESET_FULL_RECT)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# Round off the corners of the sea.
		var sm := ShaderMaterial.new()
		var sh := Shader.new()
		sh.code = """
shader_type canvas_item;
uniform vec2 px = vec2(800.0, 500.0);
uniform float radius = 34.0;
void fragment() {
	vec2 q = abs(UV * px - px * 0.5) - px * 0.5 + radius;
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
	vec3 c = texture(TEXTURE, UV).rgb;
	// The rim of the tray throws a little shade on the water.
	c *= mix(0.72, 1.0, smoothstep(0.0, 26.0, -d));
	COLOR = vec4(c, COLOR.a * smoothstep(0.75, -0.75, d));
}
"""
		sm.shader = sh
		pic.material = sm
		add_child(pic)
		pic.resized.connect(func() -> void: sm.set_shader_parameter("px", pic.size))
		sm.set_shader_parameter("px", size)
	resized.connect(_fit)
	_fit()


## (Home Meadow's real ground is bigger than the others' distant models.)
func _plump(id: String) -> float:
	return PLUMP * (0.80 if id == "home_meadow" else 1.0)


func _spread(xz: Vector2) -> Vector2:
	return Vector2(xz.x * SPREAD, xz.y)


func _fit() -> void:
	if size.x < 8.0 or size.y < 8.0:
		return
	var sc := clampf(get_viewport().get_screen_transform().get_scale().x, 1.0, 1.6) if is_inside_tree() else 1.0
	_vp.size = Vector2i((size * sc).clampf(16.0, 1800.0))
	# Far enough back for the whole archipelago, looking down at an angle.
	var half := tan(deg_to_rad(_cam.fov * 0.5))
	var aspect := size.x / size.y
	var d := maxf(_span.x * 0.5 / (half * aspect), _span.y * 0.5 * sin(PITCH) / half) + _span.y * 0.34 * cos(PITCH)
	var aim := Vector3(_mid.x, 0.0, _mid.y + _span.y * 0.045)
	_cam.position = aim + Vector3(0.0, sin(PITCH), cos(PITCH)) * d
	_cam.basis = Basis.looking_at(aim - _cam.position, Vector3.UP)


## Where a spot on the sea (world x, z) appears, in this control's coordinates.
func to_screen(xz: Vector2, height := 0.0) -> Vector2:
	xz = _spread(xz)
	var v := _cam.transform.affine_inverse() * Vector3(xz.x, height, xz.y)
	var half := tan(deg_to_rad(_cam.fov * 0.5))
	var z := maxf(-v.z, 1.0)
	var n := Vector2(v.x / (half * size.x / maxf(size.y, 1.0)), -v.y / half) / z
	return (n * 0.5 + Vector2(0.5, 0.5)) * size


func _build() -> void:
	var sea := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(3400, 3400)
	sea.mesh = pm
	var sh := Shader.new()
	sh.code = WATER
	_water = ShaderMaterial.new()
	_water.shader = sh
	_water.set_shader_parameter("noise_tex", MeshKit.DETAIL_TEX)
	sea.material_override = _water
	sea.position = Vector3(_mid.x, 0, _mid.y)
	_vp.add_child(sea)
	var rings := PackedVector3Array()
	var streamer := get_tree().get_first_node_in_group("island_streamer") as IslandStreamer
	for i in isles:
		var n := Node3D.new()
		var at := _spread(i.pos)
		n.position = Vector3(at.x, 0, at.y)
		n.scale = Vector3.ONE * _plump(str(i.id))
		_vp.add_child(n)
		_nodes[i.id] = n
		_lift[i.id] = 0.0
		var r := float(i.radius)
		var d := streamer.find(str(i.id)) if streamer else null
		if d:
			_copy_meshes(d, n)
		else:
			_home(n)
		if str(i.id) != "sky_castle":
			rings.append(Vector3(at.x, at.y, r * PLUMP * (1.10 if d == null else 0.96)))
	while rings.size() < 10:
		rings.append(Vector3.ZERO)
	_water.set_shader_parameter("isles", rings)
	_water.set_shader_parameter("count", mini(isles.size() - 1, 10))

	_clouds = Node3D.new()
	_vp.add_child(_clouds)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for c in 9:
		var mk := MeshKit.new()
		mk.jitter = 0.0
		for k in 4:
			mk.sphere(Transform3D(Basis.IDENTITY, Vector3((float(k) - 1.5) * 16.0, rng.randf_range(-3, 4), rng.randf_range(-5, 5))), rng.randf_range(13.0, 21.0), Color.WHITE, 8, 14, 0.0, 0.0, 0.6, Color(0.82, 0.90, 1.0))
		var mi := mk.make_instance(_clouds, "Cloud%d" % c, false)
		var m := RaceDiorama._cloud_mat()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(1, 1, 1, 0.62)
		mi.material_override = m
		mi.position = Vector3(_mid.x + rng.randf_range(-0.7, 0.7) * _span.x, rng.randf_range(130.0, 160.0), _mid.y + rng.randf_range(-0.62, 0.62) * _span.y)

	# Her own kitten, toy-sized, standing where she is.
	var p := get_tree().get_first_node_in_group("player") as KittenPlayer
	_cat = Node3D.new()
	_vp.add_child(_cat)
	_kitten = Kitten.new()
	_kitten.breed = p.kitten.get_breed() if p and p.kitten else Game.load_player_breed()
	_kitten.fur_quality = 1
	_kitten.scale = Vector3.ONE * 150.0
	_cat.add_child(_kitten)
	OutfitBuilder.dress(_kitten, Game.equipped)
	var mk := MeshKit.new()
	mk.jitter = 0.0
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -4, 0)), 30.0, 27.0, 5.0, 32, Color(0.98, 0.42, 0.56), true, 1, Color(1.0, 0.62, 0.72))
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, 1.0, 0)), 22.0, 22.0, 0.8, 32, Color.WHITE)
	var base := mk.make_instance(_cat, "Stand", false)
	base.material_override = RaceCourses.toy_material()


## The island's silhouette shares its meshes: nothing is built again.
func _copy_meshes(from: DistantIsland, to: Node3D) -> void:
	for c in from.get_children(true):
		var src := c as MeshInstance3D
		if c is IslandTerrain:
			src = (c as IslandTerrain)._mesh_instance
		if src == null or src.mesh == null or not c.has_meta("_built"):
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = src.mesh
		mi.material_override = src.material_override
		mi.transform = src.transform
		# (The Sky Castle really floats 70 m up; on the map a little is plenty.)
		mi.position.y = minf(mi.position.y, 26.0)
		to.add_child(mi)


## Home Meadow has no distant model: its real ground, and a toy oak and cottage.
func _home(n: Node3D) -> void:
	var land := get_tree().current_scene.get_node_or_null("Terrain") as IslandTerrain
	if land and land._mesh_instance:
		var g := MeshInstance3D.new()
		g.mesh = land._mesh_instance.mesh
		g.material_override = land._mesh_instance.material_override
		n.add_child(g)
	var mk := MeshKit.new()
	var bark := Color(0.56, 0.38, 0.24)
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(6, 2, -10)), 4.2, 2.6, 24.0, 12, bark)
	for k in 7:
		var a := TAU * float(k) / 7.0
		mk.sphere(Transform3D(Basis.IDENTITY, Vector3(6 + cos(a) * 8.0, 27.0 + float(k % 2) * 3.0, -10 + sin(a) * 8.0)), 7.5, Color(0.38, 0.74, 0.34), 7, 11, 0.06, k, 0.82)
	mk.sphere(Transform3D(Basis.IDENTITY, Vector3(6, 33, -10)), 8.5, Color(0.48, 0.82, 0.40), 7, 11, 0.06, 2.0, 0.8)
	mk.box(Transform3D(Basis.IDENTITY, Vector3(-19, 5, 12)), Vector3(12, 8, 9), Color(1.0, 0.97, 0.90))
	mk.prism(Transform3D(Basis.IDENTITY, Vector3(-19, 9, 12)), Vector3(15, 8, 11), Color(0.92, 0.36, 0.40), Color(1.0, 0.97, 0.90))
	mk.make_instance(n, "Home", false)


func _process(delta: float) -> void:
	_t += delta
	if _cat == null or not is_visible_in_tree():
		return
	for i in isles:
		var id := str(i.id)
		var n: Node3D = _nodes[id]
		var want := 1.0 if id == selected else 0.0
		_lift[id] = lerpf(_lift[id], want, 1.0 - exp(-delta * 9.0))
		var k: float = _lift[id]
		n.scale = Vector3.ONE * _plump(id) * (1.0 + k * 0.16)
		n.position.y = k * (7.0 + sin(_t * 3.0) * 2.0) + (sin(_t * 1.2) * 4.0 if id == "sky_castle" else 0.0)
		n.rotation.y = k * sin(_t * 1.1) * 0.16
		if id == selected:
			var sp := _spread(i.pos)
			_water.set_shader_parameter("pick", Vector3(sp.x, sp.y, float(i.radius) * PLUMP * (1.20 if id == "home_meadow" else 1.08)))
	for c in _clouds.get_children():
		var cl := c as Node3D
		cl.position.x += delta * 9.0
		if cl.position.x > _mid.x + _span.x * 0.85:
			cl.position.x = _mid.x - _span.x * 0.85
	var p := get_tree().get_first_node_in_group("player") as KittenPlayer
	if p:
		# Off to the side of an island's middle, so she doesn't stand in its tower.
		var at := _spread(Vector2(p.global_position.x, p.global_position.z))
		var f := p.facing()
		_cat.position = Vector3(at.x + 22.0, 12.0 + absf(sin(_t * 3.4)) * 8.0, at.y + 34.0)
		_kitten.rotation.y = lerp_angle(_kitten.rotation.y, atan2(f.x, f.z) * 0.35, 0.1)
		_kitten.anim = Kitten.Anim.WAVE

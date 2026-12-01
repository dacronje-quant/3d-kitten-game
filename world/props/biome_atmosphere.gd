class_name BiomeAtmosphere
extends Node3D
## Lightweight biome weather & ambient life per island.
## - Home Meadow: GPU-instanced fluttering pastel butterflies (day_only) + warm pollen motes.
## - Other islands: tailored weather particles (snow, fairy petals, glowing spores,
##   candy sprinkles, arcane motes, jungle leaves, sky stardust, sea sparkles) that
##   gently track the player while on the island and pause when far away.

@export var island_id := "home_meadow"
@export var active_radius := 55.0

var _particles: CPUParticles3D
var _y_off := 0.0
var _butterflies: MultiMeshInstance3D
var _bf_data: Array[Dictionary] = []
var _t := 0.0
var _player: Node3D

static var _bf_mesh: ArrayMesh
static var _bf_mat: ShaderMaterial


func _ready() -> void:
	# Moved or animated in _process, so not physics-interpolated (that would lag a tick).
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if Engine.is_editor_hint():
		return
	_build_particles()
	if island_id == "home_meadow":
		_build_butterflies()


func _build_particles() -> void:
	var cfg := _config_for(island_id)
	_y_off = float(cfg.y_off)
	var p := CPUParticles3D.new()
	p.name = "WeatherParticles"
	p.amount = int(cfg.amount)
	p.lifetime = float(cfg.lifetime)
	p.preprocess = float(cfg.lifetime) * 0.5
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = cfg.box as Vector3
	p.direction = cfg.dir as Vector3
	p.spread = float(cfg.spread)
	p.gravity = cfg.gravity as Vector3
	p.initial_velocity_min = float(cfg.vmin)
	p.initial_velocity_max = float(cfg.vmax)
	p.scale_amount_min = 0.65
	p.scale_amount_max = 1.35

	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.0))
	curve.add_point(Vector2(0.18, 1.0))
	curve.add_point(Vector2(0.82, 1.0))
	curve.add_point(Vector2(1.0, 0.0))
	p.scale_amount_curve = curve

	var qm := QuadMesh.new()
	qm.size = cfg.quad as Vector2
	var mat := StandardMaterial3D.new()
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.disable_receive_shadows = true
	var col: Color = cfg.color
	mat.albedo_color = col
	if bool(cfg.get("emissive", false)):
		mat.emission_enabled = true
		mat.emission = Color(col.r, col.g, col.b)
		mat.emission_energy_multiplier = float(cfg.get("em_energy", 1.8))
	else:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	FxMat.sprite(qm, mat, "dot")
	p.mesh = qm
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_y_off = float(cfg.y_off)
	p.position = Vector3(0.0, _y_off, 0.0)
	add_child(p)
	_particles = p


func _config_for(id: String) -> Dictionary:
	match id:
		"snowy_peaks":
			return {
				"amount": 64, "lifetime": 5.5, "box": Vector3(18, 8, 18), "y_off": 9.5,
				"dir": Vector3(0.15, -1.0, 0.1), "spread": 22.0, "gravity": Vector3(0.25, -0.35, 0.1),
				"vmin": 1.1, "vmax": 2.0, "quad": Vector2(0.14, 0.14),
				"color": Color(0.96, 0.99, 1.0, 0.92), "emissive": false,
			}
		"fairy_ballet":
			return {
				"amount": 48, "lifetime": 5.0, "box": Vector3(16, 6, 16), "y_off": 6.5,
				"dir": Vector3(0.2, -0.6, 0.1), "spread": 45.0, "gravity": Vector3(0.15, -0.2, 0.05),
				"vmin": 0.4, "vmax": 1.0, "quad": Vector2(0.14, 0.09),
				"color": Color(1.0, 0.72, 0.88, 0.88), "emissive": true, "em_energy": 1.1,
			}
		"mushroom_forest":
			return {
				"amount": 44, "lifetime": 6.0, "box": Vector3(18, 5, 18), "y_off": 4.2,
				"dir": Vector3(0.0, 1.0, 0.0), "spread": 160.0, "gravity": Vector3(0.0, 0.08, 0.0),
				"vmin": 0.15, "vmax": 0.45, "quad": Vector2(0.12, 0.12),
				"color": Color(0.55, 0.98, 0.92, 0.9), "emissive": true, "em_energy": 2.2,
			}
		"candy_clouds":
			return {
				"amount": 40, "lifetime": 5.2, "box": Vector3(16, 5, 16), "y_off": 5.5,
				"dir": Vector3(0.2, 0.3, 0.1), "spread": 120.0, "gravity": Vector3(0.0, 0.05, 0.0),
				"vmin": 0.2, "vmax": 0.65, "quad": Vector2(0.13, 0.13),
				"color": Color(1.0, 0.82, 0.95, 0.82), "emissive": true, "em_energy": 0.9,
			}
		"wizards_tower":
			return {
				"amount": 42, "lifetime": 4.8, "box": Vector3(15, 7, 15), "y_off": 5.0,
				"dir": Vector3(0.0, 1.0, 0.0), "spread": 50.0, "gravity": Vector3(0.0, 0.25, 0.0),
				"vmin": 0.35, "vmax": 0.85, "quad": Vector2(0.12, 0.12),
				"color": Color(0.76, 0.62, 1.0, 0.9), "emissive": true, "em_energy": 2.4,
			}
		"jungle_forest":
			return {
				"amount": 42, "lifetime": 5.6, "box": Vector3(18, 7, 18), "y_off": 7.0,
				"dir": Vector3(0.2, -0.7, 0.1), "spread": 48.0, "gravity": Vector3(0.12, -0.18, 0.08),
				"vmin": 0.35, "vmax": 0.85, "quad": Vector2(0.16, 0.09),
				"color": Color(0.56, 0.86, 0.42, 0.85), "emissive": false,
			}
		"sky_castle":
			return {
				"amount": 46, "lifetime": 4.5, "box": Vector3(16, 6, 16), "y_off": 4.5,
				"dir": Vector3(0.0, 1.0, 0.0), "spread": 80.0, "gravity": Vector3(0.0, 0.22, 0.0),
				"vmin": 0.3, "vmax": 0.8, "quad": Vector2(0.13, 0.13),
				"color": Color(1.0, 0.92, 0.56, 0.92), "emissive": true, "em_energy": 2.3,
			}
		"beach_bay":
			return {
				"amount": 32, "lifetime": 4.2, "box": Vector3(18, 4.5, 18), "y_off": 3.5,
				"dir": Vector3(0.3, 0.2, 0.1), "spread": 110.0, "gravity": Vector3(0.0, 0.04, 0.0),
				"vmin": 0.2, "vmax": 0.6, "quad": Vector2(0.1, 0.1),
				"color": Color(1.0, 0.96, 0.78, 0.72), "emissive": true, "em_energy": 1.0,
			}
		_:
			# Home Meadow sunlit pollen motes.
			return {
				"amount": 26, "lifetime": 5.5, "box": Vector3(18, 4.0, 18), "y_off": 3.2,
				"dir": Vector3(0.2, 0.3, 0.1), "spread": 140.0, "gravity": Vector3(0.0, 0.03, 0.0),
				"vmin": 0.12, "vmax": 0.38, "quad": Vector2(0.09, 0.09),
				"color": Color(1.0, 0.96, 0.72, 0.68), "emissive": true, "em_energy": 0.9,
			}


func _build_butterflies() -> void:
	if _bf_mesh == null:
		_build_butterfly_assets()
	var count := 14
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.instance_count = count
	mm.mesh = _bf_mesh

	var rng := RandomNumberGenerator.new()
	rng.seed = 909
	var palette := [
		Color(1.0, 0.84, 0.32),
		Color(1.0, 0.62, 0.78),
		Color(0.55, 0.85, 1.0),
		Color(0.82, 0.66, 1.0),
		Color(1.0, 0.96, 0.78),
	]
	_bf_data.clear()
	for i in count:
		var ang := rng.randf() * TAU
		var rad := rng.randf_range(5.0, 26.0)
		var center := Vector3(cos(ang) * rad, rng.randf_range(3.8, 6.2), sin(ang) * rad)
		var d := {
			"center": center,
			"rx": rng.randf_range(2.0, 4.8),
			"rz": rng.randf_range(2.0, 4.8),
			"speed": rng.randf_range(0.55, 1.15) * (1.0 if i % 2 == 0 else -1.0),
			"phase": rng.randf() * TAU,
			"bob": rng.randf_range(0.3, 0.7),
		}
		_bf_data.append(d)
		mm.set_instance_color(i, palette[i % palette.size()])
		mm.set_instance_custom_data(i, Color(d.phase, rng.randf_range(9.0, 14.0), 0.0, 0.0))

	_butterflies = MultiMeshInstance3D.new()
	_butterflies.name = "Butterflies"
	_butterflies.multimesh = mm
	_butterflies.material_override = _bf_mat
	_butterflies.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_butterflies.visibility_range_end = 75.0
	_butterflies.add_to_group("day_only")
	add_child(_butterflies)


static func _build_butterfly_assets() -> void:
	var verts := PackedVector3Array([
		# Left forewing & hindwing (x < 0)
		Vector3(0.0, 0.0, 0.03), Vector3(-0.14, 0.02, 0.11), Vector3(-0.11, 0.0, -0.02),
		Vector3(0.0, 0.0, -0.01), Vector3(-0.10, 0.0, -0.02), Vector3(-0.07, -0.01, -0.10),
		# Right forewing & hindwing (x > 0)
		Vector3(0.0, 0.0, 0.03), Vector3(0.11, 0.0, -0.02), Vector3(0.14, 0.02, 0.11),
		Vector3(0.0, 0.0, -0.01), Vector3(0.07, -0.01, -0.10), Vector3(0.10, 0.0, -0.02),
	])
	var norms := PackedVector3Array()
	norms.resize(verts.size())
	norms.fill(Vector3.UP)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	_bf_mesh = ArrayMesh.new()
	_bf_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)

	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

vec3 srgb_to_linear(vec3 c) {
	return mix(c / 12.92, pow(max((c + 0.055) / 1.055, vec3(0.0)), vec3(2.4)), step(vec3(0.04045), c));
}

void vertex() {
	float flap = sin(TIME * INSTANCE_CUSTOM.y + INSTANCE_CUSTOM.x) * 0.95;
	float s = sign(VERTEX.x);
	float d = abs(VERTEX.x);
	float c = cos(flap);
	float sn = sin(flap);
	VERTEX.x = s * d * c;
	VERTEX.y += d * sn;
}

void fragment() {
	ALBEDO = srgb_to_linear(COLOR.rgb);
}
"""
	_bf_mat = ShaderMaterial.new()
	_bf_mat.shader = sh


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_t += delta
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node3D
	if _player == null:
		return
	var p := _player.global_position
	var rel := p - global_position
	var hdist := Vector2(rel.x, rel.z).length()
	var active := hdist < active_radius + 25.0
	if _particles:
		_particles.emitting = active
		if active:
			var clamped := Vector2(rel.x, rel.z).limit_length(active_radius * 0.85)
			_particles.position = _particles.position.lerp(Vector3(clamped.x, rel.y + _y_off, clamped.y), 1.0 - exp(-delta * 2.5))
	if _butterflies and _butterflies.visible and hdist < 70.0:
		var mm := _butterflies.multimesh
		for i in _bf_data.size():
			var d: Dictionary = _bf_data[i]
			var a: float = _t * float(d.speed) + float(d.phase)
			var c: Vector3 = d.center
			var rx: float = d.rx
			var rz: float = d.rz
			var pos := Vector3(c.x + cos(a) * rx, c.y + sin(a * 2.1) * float(d.bob), c.z + sin(a) * rz)
			var vel := Vector3(-sin(a) * rx * float(d.speed), 0.0, cos(a) * rz * float(d.speed))
			var yaw := atan2(vel.x, vel.z)
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, yaw), pos))

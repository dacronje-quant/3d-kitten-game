class_name SeaLife
extends Node3D
## Living ocean ecosystem for Whisker Isles, engineered for Samsung Galaxy Tab S9:
## - Shallow coral reefs, clams, anemones & starfish (1 merged mesh per island)
## - Swaying underwater kelp (1 MultiMeshInstance3D per island, GPU vertex sway)
## - Tropical fish schools (1 MultiMeshInstance3D per island, scatters near player)
## - Wild leaping dolphin pods, gliding manta rays, night-glowing bioluminescent
##   jellyfish, distant spouting whales, circling seagulls, and scenic sandbanks.

const FISH_SHADER := preload("res://world/ocean/fish_swim.gdshader")

static var _fish_mesh: ArrayMesh
static var _fish_mat: ShaderMaterial
static var _kelp_mesh: ArrayMesh
static var _manta_mesh: ArrayMesh
static var _manta_mat: ShaderMaterial
static var _jelly_mesh: ArrayMesh
static var _jelly_mat: ShaderMaterial
static var _gull_mesh: ArrayMesh
static var _gull_mat: ShaderMaterial
static var _wild_dolphin_mesh: ArrayMesh
static var _wild_whale_mesh: ArrayMesh

var _t := 0.0
var _player: Node3D
var _hub_fish: MultiMeshInstance3D
var _hub_fish_data: Array[Dictionary] = []
var _mantas: MultiMeshInstance3D
var _manta_data: Array[Dictionary] = []
var _jellies: MultiMeshInstance3D
var _jelly_data: Array[Dictionary] = []
var _gulls: MultiMeshInstance3D
var _gull_data: Array[Dictionary] = []
var _dolphins: Array[Dictionary] = []
var _whales: Array[Dictionary] = []


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	add_to_group("night_shader")
	_ensure_shared_assets()
	var terrain := get_parent().get_node_or_null("Terrain") as IslandTerrain
	if terrain:
		_build_hub_reef_and_kelp(terrain)
		_build_hub_fish_schools(terrain)
	_build_wild_dolphins()
	_build_manta_rays()
	_build_jellyfish()
	_build_distant_whales()
	_build_seagulls()
	_build_sandbanks()


func set_night_amount(amount: float) -> void:
	if _jelly_mat:
		_jelly_mat.set_shader_parameter("night_amount", amount)


# ---------------------------------------------------------------------------
# Public helper for streamed islands (called from Island._ready)
# ---------------------------------------------------------------------------

static func build_island_reef(island: Island, terrain: IslandTerrain) -> Node3D:
	if island == null or terrain == null or island.floating:
		return null
	_ensure_shared_assets()
	var root := Node3D.new()
	root.name = "IslandSeaLife"
	island.add_child(root)
	var land := island.landing()
	var avoid_pts: Array[Vector2] = []
	if land:
		avoid_pts.append(Vector2(land.position.x, land.position.z))
	var seed_val := int(island.island_id.hash()) & 0x7fffffff
	_populate_reef_and_kelp(root, terrain, island.radius, avoid_pts, seed_val, 34, 72)
	var school_node := _IslandFishSchools.new()
	school_node.name = "FishSchools"
	school_node.setup(terrain, island.radius, avoid_pts, seed_val + 77, 36, 3)
	root.add_child(school_node)
	return root


# ---------------------------------------------------------------------------
# Hub reefs, kelp & tropical fish schools
# ---------------------------------------------------------------------------

func _build_hub_reef_and_kelp(terrain: IslandTerrain) -> void:
	var avoid: Array[Vector2] = [Vector2(2.0, 36.0), Vector2(-15.0, 37.0)]
	_populate_reef_and_kelp(self, terrain, 42.0, avoid, 2026, 62, 140)


func _build_hub_fish_schools(terrain: IslandTerrain) -> void:
	var res := _create_fish_schools(self, terrain, 42.0, [Vector2(2.0, 36.0)], 3033, 72, 6)
	_hub_fish = res[0]
	_hub_fish_data = res[1]


static func _populate_reef_and_kelp(parent: Node3D, terrain: IslandTerrain, radius: float,
		avoid: Array[Vector2], seed_val: int, coral_count: int, kelp_count: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var prof := terrain.profile
	var mk := MeshKit.new()
	mk.jitter = 0.05
	var coral_cols := [
		Color(1.0, 0.48, 0.62), Color(1.0, 0.66, 0.34), Color(0.68, 0.52, 1.0),
		Color(0.32, 0.88, 0.78), Color(1.0, 0.86, 0.36),
	]
	var placed := 0
	for attempt in coral_count * 5:
		if placed >= coral_count:
			break
		var ang := rng.randf() * TAU
		var dist := rng.randf_range(radius * 0.90, radius * 1.24)
		var x := cos(ang) * dist * prof.stretch.x
		var z := sin(ang) * dist * prof.stretch.y
		var skip := false
		for av in avoid:
			if Vector2(x, z).distance_to(av) < 8.5:
				skip = true
				break
		if skip:
			continue
		var y := terrain.height_at(x, z)
		if y > -0.45 or y < -4.2:
			continue
		placed += 1
		var p := Vector3(x, y, z)
		var kind := rng.randi() % 4
		var col: Color = coral_cols[rng.randi() % coral_cols.size()]
		match kind:
			0:
				# Branching coral cluster.
				for b in rng.randi_range(3, 5):
					var dir := Vector3(rng.randf_range(-0.45, 0.45), 1.0, rng.randf_range(-0.45, 0.45)).normalized()
					var h := rng.randf_range(0.55, 1.25)
					mk.cylinder(Transform3D(BuiltLandmark.basis_y(dir), p), 0.14, 0.06, h, 5, col, true, 1, col.lightened(0.22))
					mk.sphere(Transform3D(Basis.IDENTITY, p + dir * h), 0.1, col.lightened(0.28), 3, 5)
			1:
				# Bright 5-arm starfish on the sandbar.
				var sc := Color(1.0, 0.45, 0.35) if rng.randf() < 0.5 else Color(1.0, 0.62, 0.78)
				for k in 5:
					var a := TAU * k / 5.0 + rng.randf() * 0.2
					mk.sphere(Transform3D(Basis(Vector3.UP, -a).scaled(Vector3(1.0, 0.24, 0.32)), p + Vector3(cos(a) * 0.26, 0.06, sin(a) * 0.26)), 0.26, sc, 3, 5)
			2:
				# Giant pastel clam with glowing pearl.
				var shell_c := Color(0.82, 0.74, 0.96) if rng.randf() < 0.5 else Color(0.98, 0.82, 0.86)
				mk.dome(Transform3D(Basis(Vector3.UP, rng.randf() * TAU), p + Vector3.UP * 0.02), 0.52, 0.22, shell_c, 3, 8)
				mk.sphere(Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.24), 0.14, Color(1.0, 0.99, 0.92), 4, 7)
			_:
				# Sea anemone dome + tentacles.
				mk.sphere(Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.12), rng.randf_range(0.32, 0.52), col, 4, 7, 0.15, float(placed), 0.55)
				for k in 4:
					var a := TAU * k / 4.0
					mk.cylinder(Transform3D(Basis.IDENTITY, p + Vector3(cos(a) * 0.2, 0.2, sin(a) * 0.2)), 0.05, 0.02, 0.38, 4, col.lightened(0.25), false)
	var reef_mi := mk.make_instance(parent, "CoralReef", false)
	reef_mi.visibility_range_end = 115.0
	reef_mi.visibility_range_end_margin = 15.0

	# Swaying underwater kelp (1 MultiMeshInstance3D, GPU wind sway).
	var kelp_pts: Array[Transform3D] = []
	var kelp_cols: Array[Color] = []
	for attempt in kelp_count * 4:
		if kelp_pts.size() >= kelp_count:
			break
		var ang := rng.randf() * TAU
		var dist := rng.randf_range(radius * 0.94, radius * 1.28)
		var x := cos(ang) * dist * prof.stretch.x
		var z := sin(ang) * dist * prof.stretch.y
		var y := terrain.height_at(x, z)
		if y > -0.85 or y < -4.5:
			continue
		var h_scale := clampf((-y - 0.35) * rng.randf_range(0.45, 0.72), 0.45, 1.9)
		var xf := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(1.0, h_scale, 1.0)), Vector3(x, y, z))
		kelp_pts.append(xf)
		kelp_cols.append(Color(0.18, 0.58, 0.42).lerp(Color(0.32, 0.74, 0.52), rng.randf()))
	if not kelp_pts.is_empty():
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.instance_count = kelp_pts.size()
		mm.mesh = _kelp_mesh
		for i in kelp_pts.size():
			mm.set_instance_transform(i, kelp_pts[i])
		var kmi := MultiMeshInstance3D.new()
		kmi.name = "KelpForest"
		kmi.multimesh = mm
		kmi.material_override = MeshKit.foliage_material()
		kmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		kmi.visibility_range_end = 95.0
		parent.add_child(kmi)


static func _create_fish_schools(parent: Node3D, terrain: IslandTerrain, radius: float,
		avoid: Array[Vector2], seed_val: int, count: int, school_count: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var prof := terrain.profile
	var centers: Array[Vector3] = []
	for s in school_count:
		for attempt in 30:
			var ang := TAU * (float(s) + rng.randf_range(-0.2, 0.2)) / float(school_count)
			var dist := rng.randf_range(radius * 0.98, radius * 1.24)
			var x := cos(ang) * dist * prof.stretch.x
			var z := sin(ang) * dist * prof.stretch.y
			var bad := false
			for av in avoid:
				if Vector2(x, z).distance_to(av) < 7.0:
					bad = true
					break
			if bad:
				continue
			var gy := terrain.height_at(x, z)
			if gy < -1.1 and gy > -4.6:
				centers.append(Vector3(x, clampf(gy * 0.55, -1.7, -0.55), z))
				break
	if centers.is_empty():
		centers.append(Vector3(radius * 1.1, -0.9, 0.0))

	var palette := [
		Color(1.0, 0.52, 0.20),  # Clownfish orange
		Color(0.24, 0.68, 1.0),  # Blue tang
		Color(1.0, 0.88, 0.26),  # Buttercup yellow
		Color(1.0, 0.48, 0.72),  # Coral pink
		Color(0.32, 0.92, 0.78), # Mint chromis
	]
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.instance_count = count
	mm.mesh = _fish_mesh
	var data: Array[Dictionary] = []
	for i in count:
		var sc_idx := i % centers.size()
		var c: Vector3 = centers[sc_idx]
		var r := rng.randf_range(1.4, 4.4)
		var a := rng.randf() * TAU
		var d := {
			"center": c,
			"r": r,
			"angle": a,
			"speed": rng.randf_range(0.45, 0.88) * (1.0 if sc_idx % 2 == 0 else -1.0),
			"y_off": rng.randf_range(-0.35, 0.3),
			"scale": rng.randf_range(0.75, 1.35),
			"flee": Vector3.ZERO,
		}
		data.append(d)
		var col: Color = palette[(sc_idx + (i % 2)) % palette.size()]
		mm.set_instance_color(i, col)
		mm.set_instance_custom_data(i, Color(rng.randf() * TAU, rng.randf_range(8.0, 12.0), 0.0, 0.0))
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "FishSchools"
	mmi.multimesh = mm
	mmi.material_override = _fish_mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = 78.0
	parent.add_child(mmi)
	return [mmi, data]


static func _step_fish(mmi: MultiMeshInstance3D, data: Array[Dictionary], player_local: Vector3, delta: float, t: float) -> void:
	if mmi == null:
		return
	var mm := mmi.multimesh
	for i in data.size():
		var d: Dictionary = data[i]
		var flee: Vector3 = d.flee
		var boost := 1.0 + flee.length() * 1.4
		d.angle = float(d.angle) + float(d.speed) * boost * delta
		var a: float = d.angle
		var r: float = d.r
		var c: Vector3 = d.center
		var base_pos := Vector3(c.x + cos(a) * r, c.y + float(d.y_off) + sin(t * 2.2 + a) * 0.1, c.z + sin(a) * r)
		var pos := base_pos + flee
		var to_fish := pos - player_local
		var h_dist := Vector2(to_fish.x, to_fish.z).length()
		if h_dist < 6.0 and h_dist > 0.01:
			var push := Vector3(to_fish.x, 0.0, to_fish.z).normalized() * (6.0 - h_dist) * 0.55
			flee = flee.lerp(push, 1.0 - exp(-delta * 6.0))
		else:
			flee = flee.lerp(Vector3.ZERO, 1.0 - exp(-delta * 2.0))
		d.flee = flee
		pos = base_pos + flee
		var tang := Vector3(-sin(a) * float(d.speed), 0.0, cos(a) * float(d.speed)) + flee * 0.45
		var yaw := atan2(tang.x, tang.z)
		var sc: float = d.scale
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * sc), pos))


# ---------------------------------------------------------------------------
# Open-ocean wildlife: wild dolphins, mantas, jellyfish, whales, seagulls
# ---------------------------------------------------------------------------

func _build_wild_dolphins() -> void:
	var pod_centers := [
		Vector3(62.0, 0.0, 118.0),
		Vector3(128.0, 0.0, 28.0),
		Vector3(-96.0, 0.0, 92.0),
	]
	for p_idx in pod_centers.size():
		var c: Vector3 = pod_centers[p_idx]
		for k in 2:
			var mi := MeshInstance3D.new()
			mi.name = "WildDolphin_%d_%d" % [p_idx, k]
			mi.mesh = _wild_dolphin_mesh
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = 185.0
			add_child(mi)
			_dolphins.append({
				"node": mi,
				"center": c,
				"rx": 22.0 + p_idx * 4.0 + k * 2.5,
				"rz": 16.0 + k * 3.0,
				"speed": 0.34 + p_idx * 0.04,
				"phase": p_idx * 2.1 + k * 0.35,
				"leap_period": 6.5 + k * 1.4,
				"last_splash": -10.0,
			})


func _build_manta_rays() -> void:
	var count := 4
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.instance_count = count
	mm.mesh = _manta_mesh
	var loops := [
		[Vector3(-68.0, -0.7, 25.0), 18.0, 14.0, 0.26, 0.0],
		[Vector3(78.0, -0.75, -38.0), 22.0, 16.0, -0.22, 1.8],
		[Vector3(24.0, -0.7, -86.0), 20.0, 15.0, 0.24, 3.3],
		[Vector3(-42.0, -0.68, 96.0), 19.0, 13.0, -0.25, 4.7],
	]
	for i in count:
		var l: Array = loops[i]
		_manta_data.append({"center": l[0], "rx": l[1], "rz": l[2], "speed": l[3], "phase": l[4]})
		mm.set_instance_color(i, Color(0.18, 0.32, 0.56) if i % 2 == 0 else Color(0.24, 0.42, 0.64))
		mm.set_instance_custom_data(i, Color(float(i) * 1.4, 2.8, 0.0, 0.0))
	_mantas = MultiMeshInstance3D.new()
	_mantas.name = "MantaRays"
	_mantas.multimesh = mm
	_mantas.material_override = _manta_mat
	_mantas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mantas.visibility_range_end = 150.0
	add_child(_mantas)


func _build_jellyfish() -> void:
	var count := 18
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.instance_count = count
	mm.mesh = _jelly_mesh
	var rng := RandomNumberGenerator.new()
	rng.seed = 4141
	var cols := [
		Color(1.0, 0.58, 0.88),
		Color(0.54, 0.86, 1.0),
		Color(0.76, 0.58, 1.0),
		Color(0.52, 1.0, 0.88),
	]
	for i in count:
		var ang := TAU * float(i) / float(count) + rng.randf_range(-0.15, 0.15)
		var dist := rng.randf_range(50.0, 92.0)
		var base := Vector3(cos(ang) * dist, rng.randf_range(-0.55, -0.18), sin(ang) * dist)
		_jelly_data.append({
			"base": base,
			"phase": rng.randf() * TAU,
			"bob": rng.randf_range(0.16, 0.32),
			"scale": rng.randf_range(0.75, 1.25),
		})
		mm.set_instance_color(i, cols[i % cols.size()])
		mm.set_instance_custom_data(i, Color(rng.randf() * TAU, 0.0, 0.0, 0.0))
	_jellies = MultiMeshInstance3D.new()
	_jellies.name = "Jellyfish"
	_jellies.multimesh = mm
	_jellies.material_override = _jelly_mat
	_jellies.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_jellies.visibility_range_end = 120.0
	add_child(_jellies)


func _build_distant_whales() -> void:
	var rings := [
		{"radius": 148.0, "speed": 0.065, "phase": 0.4},
		{"radius": 172.0, "speed": -0.052, "phase": 3.5},
	]
	for i in rings.size():
		var root := Node3D.new()
		root.name = "AmbientWhale_%d" % i
		var mi := MeshInstance3D.new()
		mi.mesh = _wild_whale_mesh
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 260.0
		root.add_child(mi)
		var spout := CPUParticles3D.new()
		spout.emitting = false
		spout.one_shot = true
		spout.explosiveness = 0.65
		spout.amount = 24
		spout.lifetime = 1.2
		spout.direction = Vector3.UP
		spout.spread = 14.0
		spout.initial_velocity_min = 5.5
		spout.initial_velocity_max = 7.5
		spout.gravity = Vector3(0, -8.5, 0)
		var qm := QuadMesh.new()
		qm.size = Vector2(0.32, 0.32)
		var sm := StandardMaterial3D.new()
		sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		sm.albedo_color = Color(0.92, 0.98, 1.0)
		qm.material = sm
		spout.mesh = qm
		spout.position = Vector3(0, 1.35, 1.6)
		root.add_child(spout)
		add_child(root)
		var cfg: Dictionary = rings[i]
		_whales.append({
			"node": root,
			"spout": spout,
			"radius": float(cfg.radius),
			"speed": float(cfg.speed),
			"phase": float(cfg.phase),
			"spout_t": 4.0 + i * 5.0,
		})


func _build_seagulls() -> void:
	var count := 12
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.instance_count = count
	mm.mesh = _gull_mesh
	var rng := RandomNumberGenerator.new()
	rng.seed = 5151
	for i in count:
		var ang := rng.randf() * TAU
		var c := Vector3(cos(ang) * rng.randf_range(16.0, 62.0), rng.randf_range(12.0, 23.0), sin(ang) * rng.randf_range(16.0, 62.0))
		_gull_data.append({
			"center": c,
			"r": rng.randf_range(12.0, 26.0),
			"speed": rng.randf_range(0.32, 0.54) * (1.0 if i % 2 == 0 else -1.0),
			"phase": rng.randf() * TAU,
		})
		mm.set_instance_color(i, Color(0.98, 0.99, 1.0))
		mm.set_instance_custom_data(i, Color(rng.randf() * TAU, rng.randf_range(4.2, 5.8), 0.0, 0.0))
	_gulls = MultiMeshInstance3D.new()
	_gulls.name = "Seagulls"
	_gulls.multimesh = mm
	_gulls.material_override = _gull_mat
	_gulls.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_gulls.visibility_range_end = 190.0
	add_child(_gulls)


func _build_sandbanks() -> void:
	# Three scenic shoals safely away from direct hub-to-island lanes (especially Beach Bay).
	var spots := [
		Vector3(-105.0, 0.0, 85.0),
		Vector3(120.0, 0.0, -65.0),
		Vector3(-110.0, 0.0, -110.0),
	]
	var umbrella_cols := [Color(1.0, 0.45, 0.56), Color(0.35, 0.8, 0.96), Color(1.0, 0.82, 0.32)]
	for i in spots.size():
		var bank := Node3D.new()
		bank.name = "Sandbank_%d" % i
		bank.position = spots[i]
		var mk := MeshKit.new()
		mk.jitter = 0.03
		mk.dome(Transform3D(Basis.IDENTITY, Vector3(0, -0.55, 0)), 4.6, 0.88, Color(0.98, 0.89, 0.66), 4, 14, Color(0.86, 0.78, 0.56))
		# Cute beach umbrella + starfish.
		mk.cylinder(Transform3D(Basis(Vector3.FORWARD, 0.14), Vector3(0.7, 0.2, -0.3)), 0.06, 0.06, 2.2, 6, Color(0.95, 0.93, 0.88))
		mk.dome(Transform3D(Basis(Vector3.FORWARD, 0.14), Vector3(0.4, 2.3, -0.3)), 1.5, 0.45, umbrella_cols[i], 3, 12, Color.WHITE)
		for k in 5:
			var a := TAU * k / 5.0
			mk.sphere(Transform3D(Basis(Vector3.UP, -a).scaled(Vector3(1.0, 0.25, 0.32)), Vector3(-1.2 + cos(a) * 0.28, 0.26, 0.8 + sin(a) * 0.28)), 0.24, Color(1.0, 0.48, 0.36), 3, 5)
		var mi := mk.make_instance(bank, "Shoal", false)
		mi.visibility_range_end = 190.0
		# Non-persistent bonus coins over each sandbank.
		for k in 5:
			var a := TAU * k / 5.0
			var coin := FishCoin.new()
			coin.persistent = false
			coin.position = Vector3(cos(a) * 3.2, 1.15, sin(a) * 3.2)
			bank.add_child(coin)
		add_child(bank)


# ---------------------------------------------------------------------------
# Runtime animation (distance-culled, zero allocations)
# ---------------------------------------------------------------------------

func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_t += delta
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node3D
	var pp := _player.global_position if _player else Vector3.ZERO

	# Hub shallow fish schools (only tick when within 75m of hub).
	if _hub_fish and Vector2(pp.x, pp.z).length() < 80.0:
		_step_fish(_hub_fish, _hub_fish_data, pp, delta, _t)

	# Wild leaping dolphins.
	for d in _dolphins:
		var node: MeshInstance3D = d.node
		var c: Vector3 = d.center
		var dist := Vector2(pp.x - c.x, pp.z - c.z).length()
		if dist > 195.0:
			continue
		var a := _t * float(d.speed) + float(d.phase)
		var rx: float = d.rx
		var rz: float = d.rz
		var x := c.x + cos(a) * rx
		var z := c.z + sin(a) * rz
		var vx := -sin(a) * rx * float(d.speed)
		var vz := cos(a) * rz * float(d.speed)
		var yaw := atan2(vx, vz)
		var cyc := fmod(_t + float(d.phase) * 1.8, float(d.leap_period))
		var y := -0.35 + sin(_t * 2.5 + float(d.phase)) * 0.08
		var pitch := 0.0
		if cyc < 1.35:
			var u := cyc / 1.35
			y = -0.35 + sin(u * PI) * 2.35
			pitch = -cos(u * PI) * 0.55
			if u > 0.85 and _t - float(d.last_splash) > 2.5 and dist < 50.0:
				d.last_splash = _t
				Sfx.play("splash", Vector3(x, 0.0, z), randf_range(1.0, 1.2), -11.0)
		node.position = Vector3(x, y, z)
		node.rotation = Vector3(pitch, yaw, sin(_t * 2.0) * 0.06)

	# Gliding manta rays.
	if _mantas:
		var mm := _mantas.multimesh
		for i in _manta_data.size():
			var d: Dictionary = _manta_data[i]
			var c: Vector3 = d.center
			var a := _t * float(d.speed) + float(d.phase)
			var rx: float = d.rx
			var rz: float = d.rz
			var pos := Vector3(c.x + cos(a) * rx, c.y + sin(a * 2.0) * 0.14, c.z + sin(a) * rz)
			var vel := Vector3(-sin(a) * rx * float(d.speed), 0.0, cos(a) * rz * float(d.speed))
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, atan2(vel.x, vel.z)), pos))

	# Bioluminescent jellyfish.
	if _jellies and Vector2(pp.x, pp.z).length() < 140.0:
		var mm := _jellies.multimesh
		for i in _jelly_data.size():
			var d: Dictionary = _jelly_data[i]
			var b: Vector3 = d.base
			var ph: float = d.phase
			var pos := Vector3(b.x + sin(_t * 0.35 + ph) * 0.65, b.y + sin(_t * 1.4 + ph) * float(d.bob), b.z + cos(_t * 0.3 + ph) * 0.65)
			var sc: float = d.scale
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, _t * 0.25 + ph).scaled(Vector3.ONE * sc), pos))

	# Distant spouting whales.
	for w in _whales:
		var node: Node3D = w.node
		var rad: float = w.radius
		var a := _t * float(w.speed) + float(w.phase)
		var x := cos(a) * rad
		var z := sin(a) * rad
		var vx := -sin(a) * rad * float(w.speed)
		var vz := cos(a) * rad * float(w.speed)
		node.position = Vector3(x, -0.55 + sin(_t * 0.8 + float(w.phase)) * 0.22, z)
		node.rotation.y = atan2(vx, vz)
		w.spout_t = float(w.spout_t) - delta
		if float(w.spout_t) <= 0.0:
			w.spout_t = randf_range(8.5, 13.0)
			if Vector2(pp.x - x, pp.z - z).length() < 220.0:
				(w.spout as CPUParticles3D).restart()

	# Circling seagulls.
	if _gulls:
		var mm := _gulls.multimesh
		for i in _gull_data.size():
			var d: Dictionary = _gull_data[i]
			var c: Vector3 = d.center
			var r: float = d.r
			var a := _t * float(d.speed) + float(d.phase)
			var pos := Vector3(c.x + cos(a) * r, c.y + sin(a * 1.5) * 1.4, c.z + sin(a) * r)
			var vel := Vector3(-sin(a) * r * float(d.speed), 0.0, cos(a) * r * float(d.speed))
			var bank := 0.22 if float(d.speed) > 0.0 else -0.22
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, atan2(vel.x, vel.z)) * Basis(Vector3.FORWARD, bank), pos))


# ---------------------------------------------------------------------------
# Shared procedural meshes & lightweight shaders (built once)
# ---------------------------------------------------------------------------

static func _ensure_shared_assets() -> void:
	if _fish_mesh != null:
		return
	# Tropical fish mesh (white vertex colors so instance_color tints cleanly).
	var fm := MeshKit.new()
	fm.jitter = 0.0
	fm.sphere(Transform3D(Basis.IDENTITY.scaled(Vector3(0.08, 0.16, 0.28)), Vector3.ZERO), 1.0, Color.WHITE, 4, 8)
	fm.tri(Vector3(0, 0, -0.24), Vector3(0, 0.15, -0.46), Vector3(0, -0.15, -0.46), Color(0.95, 0.95, 0.95), Vector3.RIGHT)
	fm.tri(Vector3(0, 0, -0.24), Vector3(0, -0.15, -0.46), Vector3(0, 0.15, -0.46), Color(0.95, 0.95, 0.95), Vector3.LEFT)
	fm.tri(Vector3(0, 0.14, 0.06), Vector3(0, 0.25, -0.10), Vector3(0, 0.10, -0.16), Color(1.0, 0.96, 0.9), Vector3.RIGHT)
	_fish_mesh = fm.commit()
	_fish_mat = ShaderMaterial.new()
	_fish_mat.shader = FISH_SHADER

	# Swaying kelp frond (COLOR.a = 0 at root, 1 at tip for foliage_sway.gdshader).
	var km := MeshKit.new()
	km.jitter = 0.03
	var k_base := Color(0.16, 0.52, 0.36, 0.0)
	var k_tip := Color(0.32, 0.78, 0.52, 1.0)
	for b in 3:
		var ang := TAU * b / 3.0
		var tilt := Basis(Vector3.UP, ang) * Basis(Vector3.RIGHT, 0.14)
		km.cylinder(Transform3D(tilt, Vector3(cos(ang) * 0.08, 0.0, sin(ang) * 0.08)), 0.075, 0.015, 1.55, 4, k_base, false, 3, k_tip, 0.12, 0.15)
	_kelp_mesh = km.commit()

	# Gliding manta ray mesh + wing-wave shader.
	var mmk := MeshKit.new()
	mmk.jitter = 0.0
	mmk.sphere(Transform3D(Basis.IDENTITY.scaled(Vector3(1.45, 0.14, 1.05)), Vector3.ZERO), 1.0, Color.WHITE, 4, 10)
	mmk.cylinder(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0, -0.95)), 0.08, 0.01, 1.4, 5, Color(0.85, 0.9, 1.0))
	_manta_mesh = mmk.commit()
	var msh := Shader.new()
	msh.code = """
shader_type spatial;
render_mode diffuse_lambert_wrap, cull_disabled;
vec3 srgb_to_linear(vec3 c) {
	return mix(c / 12.92, pow(max((c + 0.055) / 1.055, vec3(0.0)), vec3(2.4)), step(vec3(0.04045), c));
}
void vertex() {
	float w = clamp(abs(VERTEX.x) / 1.45, 0.0, 1.0);
	VERTEX.y += sin(TIME * INSTANCE_CUSTOM.y + INSTANCE_CUSTOM.x - abs(VERTEX.x) * 1.4) * 0.24 * w * w;
}
void fragment() {
	ALBEDO = srgb_to_linear(COLOR.rgb);
	ROUGHNESS = 0.4;
}
"""
	_manta_mat = ShaderMaterial.new()
	_manta_mat.shader = msh

	# Bioluminescent jellyfish mesh + pulsing glow shader.
	var jmk := MeshKit.new()
	jmk.jitter = 0.0
	jmk.dome(Transform3D(Basis.IDENTITY, Vector3.ZERO), 0.36, 0.30, Color.WHITE, 4, 10, Color(0.95, 0.95, 1.0))
	for k in 5:
		var a := TAU * k / 5.0
		jmk.cylinder(Transform3D(Basis.IDENTITY, Vector3(cos(a) * 0.14, -0.58, sin(a) * 0.14)), 0.018, 0.025, 0.58, 4, Color(0.95, 0.95, 1.0), false)
	_jelly_mesh = jmk.commit()
	var jsh := Shader.new()
	jsh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled;
uniform float night_amount = 0.0;
varying float v_phase;
vec3 srgb_to_linear(vec3 c) {
	return mix(c / 12.92, pow(max((c + 0.055) / 1.055, vec3(0.0)), vec3(2.4)), step(vec3(0.04045), c));
}
void vertex() {
	v_phase = INSTANCE_CUSTOM.x;
	float pulse = sin(TIME * 2.6 + v_phase);
	float flare = 1.0 + pulse * 0.12;
	VERTEX.xz *= flare;
	VERTEX.y *= 1.0 - pulse * 0.08;
}
void fragment() {
	vec3 col = srgb_to_linear(COLOR.rgb);
	float pulse = 0.72 + 0.28 * sin(TIME * 2.6 + v_phase);
	ALBEDO = col;
	EMISSION = col * mix(0.45, 2.2, night_amount) * pulse;
	ALPHA = mix(0.62, 0.85, night_amount);
	ROUGHNESS = 0.2;
}
"""
	_jelly_mat = ShaderMaterial.new()
	_jelly_mat.shader = jsh

	# Seagull mesh + smooth wing flap shader.
	var gmk := MeshKit.new()
	gmk.jitter = 0.0
	gmk.sphere(Transform3D(Basis.IDENTITY.scaled(Vector3(0.14, 0.12, 0.36)), Vector3.ZERO), 1.0, Color.WHITE, 3, 6)
	gmk.tri(Vector3(0, 0.02, 0.12), Vector3(-0.95, 0.04, -0.05), Vector3(0, 0.0, -0.14), Color(0.95, 0.97, 1.0), Vector3.UP)
	gmk.tri(Vector3(0, 0.02, 0.12), Vector3(0, 0.0, -0.14), Vector3(0.95, 0.04, -0.05), Color(0.95, 0.97, 1.0), Vector3.UP)
	_gull_mesh = gmk.commit()
	var gsh := Shader.new()
	gsh.code = """
shader_type spatial;
render_mode diffuse_lambert_wrap, cull_disabled;
vec3 srgb_to_linear(vec3 c) {
	return mix(c / 12.92, pow(max((c + 0.055) / 1.055, vec3(0.0)), vec3(2.4)), step(vec3(0.04045), c));
}
void vertex() {
	float w = clamp(abs(VERTEX.x) / 0.95, 0.0, 1.0);
	VERTEX.y += sin(TIME * INSTANCE_CUSTOM.y + INSTANCE_CUSTOM.x) * 0.34 * w;
}
void fragment() {
	ALBEDO = srgb_to_linear(COLOR.rgb);
	ROUGHNESS = 0.8;
}
"""
	_gull_mat = ShaderMaterial.new()
	_gull_mat.shader = gsh

	# Compact wild dolphin mesh.
	var dmk := MeshKit.new()
	dmk.jitter = 0.015
	var dblue := Color(0.42, 0.64, 0.92)
	var dbelly := Color(0.90, 0.95, 1.0)
	dmk.sphere(Transform3D(Basis.IDENTITY.scaled(Vector3(0.46, 0.42, 1.25)), Vector3.ZERO), 1.0, dblue, 5, 10, 0.0, 0.0, 1.0, dbelly)
	dmk.sphere(Transform3D(Basis.IDENTITY.scaled(Vector3(0.22, 0.18, 0.48)), Vector3(0, -0.08, 1.32)), 1.0, dblue.lightened(0.1), 4, 8, 0.0, 0.0, 1.0, dbelly)
	dmk.cylinder(Transform3D(Basis(Vector3.RIGHT, -0.6), Vector3(0, 0.34, -0.1)), 0.22, 0.02, 0.55, 5, dblue.darkened(0.1))
	for sx: float in [-1.0, 1.0]:
		dmk.tri(Vector3(0, 0, -1.15), Vector3(sx * 0.58, 0.04, -1.55), Vector3(sx * 0.12, 0, -1.42), dblue.darkened(0.1), Vector3.UP)
	_wild_dolphin_mesh = dmk.commit()

	# Compact distant whale mesh.
	var wmk := MeshKit.new()
	wmk.jitter = 0.02
	var wblue := Color(0.32, 0.46, 0.74)
	wmk.sphere(Transform3D(Basis.IDENTITY.scaled(Vector3(1.55, 1.25, 3.4)), Vector3.ZERO), 1.0, wblue, 6, 12, 0.0, 0.0, 1.0, Color(0.86, 0.90, 0.96))
	wmk.cylinder(Transform3D(Basis(Vector3.RIGHT, -0.65), Vector3(0, 1.0, -1.6)), 0.35, 0.04, 0.65, 6, wblue.darkened(0.1))
	for sx: float in [-1.0, 1.0]:
		wmk.tri(Vector3(0, 0, -3.1), Vector3(sx * 1.7, 0.1, -4.1), Vector3(sx * 0.35, 0, -3.85), wblue.darkened(0.1), Vector3.UP)
	_wild_whale_mesh = wmk.commit()


# ---------------------------------------------------------------------------
# Lightweight per-island fish school ticker (freed when island unloads)
# ---------------------------------------------------------------------------

class _IslandFishSchools extends Node3D:
	var _mmi: MultiMeshInstance3D
	var _data: Array[Dictionary] = []
	var _t := 0.0
	var _player: Node3D

	func setup(terrain: IslandTerrain, radius: float, avoid: Array[Vector2], seed_val: int, count: int, schools: int) -> void:
		var res := SeaLife._create_fish_schools(self, terrain, radius, avoid, seed_val, count, schools)
		_mmi = res[0]
		_data = res[1]

	func _process(delta: float) -> void:
		_t += delta
		if _player == null or not is_instance_valid(_player):
			_player = get_tree().get_first_node_in_group("player") as Node3D
		if _player == null or _mmi == null:
			return
		var pl := to_local(_player.global_position)
		if Vector2(pl.x, pl.z).length() > 75.0:
			return
		SeaLife._step_fish(_mmi, _data, pl, delta, _t)

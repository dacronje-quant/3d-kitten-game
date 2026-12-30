@tool
class_name DistantIsland
extends Node3D
## A far-away island seen across the sea: low-detail ground, its landmark's
## silhouette and a lighthouse. Each island gets its own landmark so it can be
## recognised from the hub (and later each becomes a full island with its own
## Landmark + ClimbPath, like the giant oak).

enum Biome { BEACH_BAY, MUSHROOM_FOREST, CANDY_CLOUDS, SNOWY_PEAKS, WIZARDS_TOWER, SKY_CASTLE, FAIRY_BALLET, JUNGLE_FOREST }

@export var biome: Biome = Biome.BEACH_BAY:
	set(v):
		biome = v
		_queue()
@export var radius := 36.0:
	set(v):
		radius = v
		_queue()
@export var seed := 1:
	set(v):
		seed = v
		_queue()
## The full island scene that replaces this silhouette up close (IslandStreamer).
@export_file("*.tscn") var island_scene := ""

var _pending := false

static var _mirror_mat: ShaderMaterial


func _ready() -> void:
	add_to_group("distant_islands")
	build()


func island_id() -> String:
	return island_scene.get_file().get_basename()


## Hides the far-away version while the real island is loaded.
func show_silhouette(on: bool) -> void:
	for c in get_children(true):
		if c.has_meta("_built") and c is Node3D:
			(c as Node3D).visible = on


func _queue() -> void:
	if not is_inside_tree() or _pending:
		return
	_pending = true
	(func() -> void:
		_pending = false
		build()).call_deferred()


func build() -> void:
	for c in get_children(true):
		if c.has_meta("_built"):
			remove_child(c)
			c.queue_free()
	var prof := IslandProfile.new()
	prof.radius = radius
	prof.seed = seed
	prof.stretch = Vector2(1.0, 0.9)
	var mk := MeshKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var lift := 0.0
	match biome:
		Biome.BEACH_BAY:
			prof.plateau_height = 1.8
			prof.grass_color = Color(0.55, 0.76, 0.36)
			prof.sand_color = Color(0.98, 0.88, 0.64)
			_sandcastle(mk, rng)
		Biome.MUSHROOM_FOREST:
			prof.plateau_height = 3.5
			prof.grass_color = Color(0.36, 0.56, 0.36)
			prof.grass_color_2 = Color(0.45, 0.5, 0.62)
			_giant_mushroom(mk, rng)
		Biome.CANDY_CLOUDS:
			prof.plateau_height = 2.5
			prof.grass_color = Color(1.0, 0.72, 0.84)
			prof.grass_color_2 = Color(0.86, 0.78, 1.0)
			prof.sand_color = Color(1.0, 0.92, 0.8)
			_candy(mk, rng)
		Biome.SNOWY_PEAKS:
			prof.plateau_height = 4.0
			prof.grass_color = Color(0.94, 0.97, 1.0)
			prof.grass_color_2 = Color(0.84, 0.9, 0.98)
			prof.rock_color = Color(0.6, 0.64, 0.72)
			_snow_peak(mk, rng)
		Biome.WIZARDS_TOWER:
			prof.plateau_height = 3.0
			prof.grass_color = Color(0.4, 0.6, 0.42)
			prof.grass_color_2 = Color(0.5, 0.55, 0.7)
			_wizard_tower(mk, rng)
		Biome.SKY_CASTLE:
			_sky_castle(mk, rng)
			lift = 70.0
		Biome.FAIRY_BALLET:
			prof.plateau_height = 2.4
			prof.grass_color = Color(0.98, 0.78, 0.9)
			prof.grass_color_2 = Color(0.82, 0.8, 1.0)
			prof.sand_color = Color(1.0, 0.94, 0.9)
			_music_box(mk, rng)
		Biome.JUNGLE_FOREST:
			prof.plateau_height = 3.0
			prof.grass_color = Color(0.28, 0.55, 0.28)
			prof.grass_color_2 = Color(0.38, 0.62, 0.3)
			_jungle(mk, rng)
	if biome != Biome.SKY_CASTLE:
		var ground := IslandTerrain.new()
		ground.with_collision = false
		ground.resolution = 48
		ground.profile = prof
		ground.set_meta("_built", true)
		add_child(ground)
		_lighthouse(mk, Vector3(radius * 0.8, 0.4, radius * 0.25))
	var mi := mk.make_instance(self, "Landmark", false)
	mi.position.y = lift
	mi.set_meta("_built", true)
	if not Engine.is_editor_hint():
		_mirror()
	if biome != Biome.SKY_CASTLE:
		var beacon := OmniLight3D.new()
		beacon.position = Vector3(radius * 0.8, 13.5, radius * 0.25)
		beacon.light_color = Color(1.0, 0.85, 0.5)
		beacon.light_energy = 3.0
		beacon.omni_range = 18.0
		beacon.distance_fade_enabled = true
		beacon.distance_fade_begin = 110.0
		beacon.distance_fade_length = 30.0
		beacon.add_to_group("night_lights")
		beacon.set_meta("_built", true)
		add_child(beacon)


## The island upside down in the sea (sea_reflection.gdshader), from the same meshes.
func _mirror() -> void:
	if _mirror_mat == null:
		_mirror_mat = ShaderMaterial.new()
		_mirror_mat.shader = preload("res://world/fx/sea_reflection.gdshader")
		_mirror_mat.set_shader_parameter("ripple_tex", Ocean.RIPPLES)
		# On top of the sea, which is see-through itself.
		_mirror_mat.render_priority = 1
	var flip := Node3D.new()
	flip.name = "Mirror"
	flip.scale.y = -1.0
	flip.set_meta("_built", true)
	_flip_meshes(self, flip)
	add_child(flip)


func _flip_meshes(n: Node, into: Node3D) -> void:
	for c in n.get_children(true):
		if c is MeshInstance3D and c.mesh:
			var m := MeshInstance3D.new()
			m.mesh = c.mesh
			m.transform = global_transform.affine_inverse() * c.global_transform
			m.material_override = _mirror_mat
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			into.add_child(m)
		_flip_meshes(c, into)


## The light of the sky on the reflections (DayNight).
static func set_sky_light(c: Color) -> void:
	if _mirror_mat:
		_mirror_mat.set_shader_parameter("sky_light", c)


func _lighthouse(mk: MeshKit, p: Vector3) -> void:
	for k in 4:
		var c := Color(1, 1, 1) if k % 2 == 0 else Color(0.92, 0.32, 0.32)
		mk.cylinder(Transform3D(Basis.IDENTITY, p + Vector3.UP * k * 3.0), 1.6 - k * 0.2, 1.4 - k * 0.2, 3.0, 12, c, false)
	mk.cylinder(Transform3D(Basis.IDENTITY, p + Vector3.UP * 12.0), 1.0, 1.0, 1.4, 10, Color(1.0, 0.95, 0.6))
	mk.cylinder(Transform3D(Basis.IDENTITY, p + Vector3.UP * 13.4), 1.3, 0.0, 1.4, 10, Color(0.92, 0.32, 0.32))


func _sandcastle(mk: MeshKit, rng: RandomNumberGenerator) -> void:
	var sand := Color(0.96, 0.82, 0.55)
	var y := 1.8
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, y, 0)), 12.0, 10.0, 6.0, 20, sand, true, 1, sand.lightened(0.05))
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, y + 6.0, 0)), 7.5, 6.5, 7.0, 16, sand, true)
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, y + 13.0, 0)), 4.0, 3.5, 7.0, 14, sand, true)
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, y + 20.0, 0)), 3.6, 0.0, 5.0, 14, Color(1.0, 0.6, 0.55))
	for k in 6:
		var a := TAU * k / 6.0
		var p := Vector3(cos(a) * 11.5, y, sin(a) * 11.5)
		mk.cylinder(Transform3D(Basis.IDENTITY, p), 2.2, 2.0, 9.0, 10, sand.darkened(0.04), true)
		mk.cylinder(Transform3D(Basis.IDENTITY, p + Vector3.UP * 9.0), 2.4, 0.0, 3.0, 10, Color(1.0, 0.6, 0.55))
	for k in 5:
		var a := TAU * (k + 0.3) / 5.0
		var p := Vector3(cos(a) * 24.0, 1.5, sin(a) * 20.0)
		mk.cylinder(Transform3D(Basis(Vector3(0, 0, 1), 0.15), p), 0.5, 0.35, 9.0, 6, Color(0.7, 0.55, 0.36))
		for f in 6:
			var fa := TAU * f / 6.0
			mk.sphere(Transform3D(Basis.IDENTITY, p + Vector3(cos(fa) * 2.0 - 1.3, 9.0, sin(fa) * 2.0)), 1.4, Color(0.4, 0.72, 0.32), 3, 6, 0.0, 0.0, 0.3)


func _giant_mushroom(mk: MeshKit, rng: RandomNumberGenerator) -> void:
	var stem := Color(0.98, 0.94, 0.86)
	var cap := Color(0.9, 0.3, 0.42)
	var y := 3.5
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, y, 0)), 4.5, 3.2, 26.0, 14, stem, true, 4, stem.darkened(0.08), 0.05)
	mk.sphere(Transform3D(Basis.IDENTITY, Vector3(0, y + 27.0, 0)), 14.0, cap, 8, 18, 0.03, 2.0, 0.42, cap.darkened(0.3))
	for k in 9:
		var a := TAU * k / 9.0 + 0.3
		var d := 6.0 + 4.0 * (k % 2)
		mk.sphere(Transform3D(Basis.IDENTITY, Vector3(cos(a) * d, y + 27.0 + 5.4 * sqrt(maxf(0.0, 1.0 - d * d / 200.0)), sin(a) * d)), 1.6, Color(1, 1, 1), 3, 6, 0.0, 0.0, 0.5)
	for k in 8:
		var a := rng.randf() * TAU
		var p := Vector3(cos(a), 0, sin(a)) * rng.randf_range(12.0, 26.0) + Vector3.UP * y
		var h := rng.randf_range(4.0, 9.0)
		mk.cylinder(Transform3D(Basis.IDENTITY, p), 0.9, 0.7, h, 8, stem)
		mk.sphere(Transform3D(Basis.IDENTITY, p + Vector3.UP * h), h * 0.5, [Color(0.6, 0.45, 0.9), Color(1.0, 0.65, 0.3), cap][k % 3], 5, 10, 0.0, 0.0, 0.45)


func _candy(mk: MeshKit, rng: RandomNumberGenerator) -> void:
	var y := 2.5
	for k in 9:
		var a := TAU * k / 9.0
		var p := Vector3(cos(a) * 9.0, y + 18.0 + rng.randf_range(-2.0, 3.0), sin(a) * 9.0)
		mk.sphere(Transform3D(Basis.IDENTITY, p), rng.randf_range(5.0, 7.0), Color(1.0, 0.86, 0.95), 6, 10, 0.08, k, 0.7, Color(0.92, 0.75, 1.0))
	mk.sphere(Transform3D(Basis.IDENTITY, Vector3(0, y + 22.0, 0)), 8.0, Color(1, 0.92, 0.98), 6, 10, 0.08, 9.0, 0.7)
	# A giant lollipop and a cupcake.
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(16, y, 6)), 0.5, 0.5, 14.0, 6, Color(1, 1, 1))
	mk.cylinder(Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5), Vector3(16, y + 18.0, 5.0)), 4.5, 4.5, 2.0, 16, Color(1.0, 0.4, 0.6), true, 1, Color(1.0, 0.95, 0.5))
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(-15, y, -8)), 4.0, 5.0, 4.0, 14, Color(0.6, 0.85, 1.0))
	mk.sphere(Transform3D(Basis.IDENTITY, Vector3(-15, y + 5.0, -8)), 5.0, Color(1.0, 0.75, 0.85), 6, 12, 0.05, 3.0, 0.7)
	mk.sphere(Transform3D(Basis.IDENTITY, Vector3(-15, y + 9.0, -8)), 1.3, Color(0.95, 0.2, 0.3), 4, 8)


func _snow_peak(mk: MeshKit, rng: RandomNumberGenerator) -> void:
	var y := 4.0
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, y - 1.0, 0)), 20.0, 0.0, 36.0, 12, Color(0.62, 0.66, 0.74), true, 6, Color(1, 1, 1), 0.12)
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(12, y - 1.0, -8)), 11.0, 0.0, 20.0, 10, Color(0.66, 0.7, 0.78), true, 4, Color(1, 1, 1), 0.12)
	for k in 14:
		var a := rng.randf() * TAU
		var p := Vector3(cos(a), 0, sin(a)) * rng.randf_range(20.0, 30.0) + Vector3.UP * y
		for t in 3:
			mk.cylinder(Transform3D(Basis.IDENTITY, p + Vector3.UP * (1.2 + t * 1.6)), 2.2 - t * 0.55, 0.0, 2.6, 7, Color(0.25, 0.5, 0.4).lerp(Color(0.95, 0.97, 1.0), t * 0.25))
	# The cocoa cabin.
	mk.box(Transform3D(Basis.IDENTITY, Vector3(-18, y + 1.5, 10)), Vector3(6, 3, 5), Color(0.62, 0.4, 0.28))
	mk.prism(Transform3D(Basis.IDENTITY, Vector3(-18, y + 3.0, 10)), Vector3(7, 2.5, 6), Color(1, 1, 1))


func _wizard_tower(mk: MeshKit, rng: RandomNumberGenerator) -> void:
	var stone := Color(0.66, 0.64, 0.74)
	var y := 3.0
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, y, 0)), 6.5, 5.5, 34.0, 14, stone, true, 4, stone.lightened(0.08), 0.03)
	for k in 4:
		mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, y + 7.0 + k * 8.0, 0)), 6.6 - k * 0.25, 6.5 - k * 0.25, 0.8, 14, stone.darkened(0.15))
		for w in 5:
			var a := TAU * w / 5.0 + k
			var r := 6.3 - k * 0.25
			mk.box(Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a) * r, y + 3.5 + k * 8.0, sin(a) * r)), Vector3(0.4, 1.6, 1.0), Color(1.0, 0.85, 0.45))
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, y + 34.0, 0)), 7.5, 0.0, 14.0, 14, Color(0.42, 0.3, 0.75), true, 2, Color(0.55, 0.42, 0.9))
	mk.sphere(Transform3D(Basis.IDENTITY, Vector3(0, y + 49.0, 0)), 1.2, Color(1.0, 0.9, 0.35), 4, 8)


func _sky_castle(mk: MeshKit, rng: RandomNumberGenerator) -> void:
	# A floating rock with a castle on top (raised high by the caller).
	var rock := Color(0.6, 0.58, 0.62)
	mk.cylinder(Transform3D(Basis(Vector3(1, 0, 0), PI), Vector3(0, 0, 0)), 18.0, 2.0, 22.0, 12, rock, true, 4, rock.darkened(0.25), 0.15)
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -0.5, 0)), 18.0, 18.0, 0.8, 16, Color(0.5, 0.76, 0.4))
	var wall := Color(0.97, 0.95, 1.0)
	var roof := Color(0.98, 0.78, 0.3)
	mk.box(Transform3D(Basis.IDENTITY, Vector3(0, 5.0, 0)), Vector3(16, 10, 12), wall)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			var p := Vector3(sx * 8.5, 0, sz * 6.5)
			mk.cylinder(Transform3D(Basis.IDENTITY, p), 2.4, 2.2, 15.0, 12, wall)
			mk.cylinder(Transform3D(Basis.IDENTITY, p + Vector3.UP * 15.0), 3.0, 0.0, 6.0, 12, roof)
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, 10, 0)), 3.5, 3.2, 12.0, 12, wall)
	# Kittycorn's garden on top of it, with her rainbow (see KittycornGarden).
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, 22, 0)), 5.2, 5.6, 1.0, 14, wall)
	mk.sphere(Transform3D(Basis.IDENTITY, Vector3(0, 22.7, 0)), 4.6, Color(0.55, 0.86, 0.5), 4, 12, 0.0, 0, 0.2)
	var across := Vector3(-0.982, 0.0, 0.188)
	for s: float in [-1.0, 1.0]:
		var p := Vector3(0, 22.8, 0) + across * s * 2.4
		mk.cylinder(Transform3D(Basis.IDENTITY, p), 0.8, 0.75, 4.6 + s * 0.5, 10, wall)
		mk.cylinder(Transform3D(Basis.IDENTITY, p + Vector3.UP * (4.6 + s * 0.5)), 1.1, 0.0, 3.4, 10, Color(0.80, 0.66, 1.0) if s > 0.0 else Color(1.0, 0.68, 0.84))
	for k in 5:
		var line := PackedVector3Array()
		for i in 25:
			var a := PI * i / 24.0
			line.append(Vector3(0, 23.5, 0) + (across * cos(a) + Vector3.UP * sin(a)) * (9.6 + k * 0.62))
		mk.tube(line, 0.4, KittycornParts.rainbow(1.0 - k / 4.0).lerp(Color.WHITE, 0.25), 6)
	for s: float in [-1.0, 1.0]:
		mk.sphere(Transform3D(Basis.IDENTITY, Vector3(0, 23.2, 0) + across * s * 10.8), 2.6, Color(1, 1, 1), 5, 9, 0.1, 3, 0.6)
	for k in 5:
		var a := TAU * k / 5.0
		mk.sphere(Transform3D(Basis.IDENTITY, Vector3(cos(a) * 22.0, -4.0 + k, sin(a) * 18.0)), 6.0, Color(1, 1, 1), 5, 9, 0.1, k, 0.55)


func _music_box(mk: MeshKit, rng: RandomNumberGenerator) -> void:
	var y := 2.4
	var cols := [Color(1.0, 0.76, 0.86), Color(0.84, 0.74, 1.0), Color(1.0, 0.97, 0.95), Color(1.0, 0.76, 0.86)]
	var radii := [9.0, 7.0, 5.2, 3.6]
	for k in 4:
		mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, y + k * 9.0, 0)), radii[k], radii[k], 9.0, 18, cols[k], true, 1, Color(1.0, 0.82, 0.4))
	mk.sphere(Transform3D(Basis.IDENTITY, Vector3(0, y + 38.0, 0)), 2.0, Color(1.0, 0.82, 0.4), 4, 8)
	for k in 8:
		var a := TAU * k / 8.0
		mk.sphere(Transform3D(Basis.IDENTITY, Vector3(cos(a) * 20.0, y + 2.0, sin(a) * 18.0)), rng.randf_range(2.5, 3.5), [Color(1.0, 0.7, 0.85), Color(0.85, 0.75, 1.0)][k % 2], 5, 9, 0.05, k, 0.5)


func _jungle(mk: MeshKit, rng: RandomNumberGenerator) -> void:
	var y := 3.0
	var stone := Color(0.6, 0.58, 0.48)
	for k in 5:
		var r := 11.0 - k * 1.9
		mk.cylinder(Transform3D(Basis(Vector3.UP, PI / 8.0), Vector3(0, y + k * 6.5, 0)), r, r * 0.96, 6.5, 8, stone.lerp(Color(0.38, 0.6, 0.3), 0.2 * (k % 2)), true, 1, Color(0.38, 0.62, 0.3))
	for k in 6:
		mk.sphere(Transform3D(Basis.IDENTITY, Vector3(cos(k * 1.05) * 4.0, y + 40.0 + rng.randf() * 3.0, sin(k * 1.05) * 4.0)), 6.0, Color(0.3, 0.6, 0.3), 5, 9, 0.12, k, 0.7)
	for k in 16:
		var a := rng.randf() * TAU
		var p := Vector3(cos(a), 0, sin(a)) * rng.randf_range(16.0, 30.0) + Vector3.UP * y
		mk.cylinder(Transform3D(Basis.IDENTITY, p), 0.6, 0.4, 9.0, 6, Color(0.5, 0.38, 0.26))
		mk.sphere(Transform3D(Basis.IDENTITY, p + Vector3.UP * 9.5), 4.0, Color(0.25, 0.52, 0.28), 4, 8, 0.15, k, 0.6)

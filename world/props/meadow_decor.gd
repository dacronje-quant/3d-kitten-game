@tool
class_name MeadowDecor
extends Node3D
## Scatters trees, bushes, rocks, flowers and grass tufts over an island.
## Everything merges into one mesh (one draw call); trees get trunk collision.
## `kind` swaps the trees and bushes for each island: palms and shells, giant
## mushrooms, lollipops and gumdrops, snowy pines, crystals, cloud puffs...
## Flowers and grass go in a second mesh that hides far away (cheap at sea).

enum Kind { MEADOW, BEACH, MUSHROOM, CANDY, SNOW, WIZARD, SKY, FAIRY, JUNGLE }

@export var terrain: IslandTerrain
@export var kind: Kind = Kind.MEADOW
@export var seed := 11
@export var trees := 22
@export var bushes := 34
@export var rocks := 14
@export var flowers := 520
@export var tufts := 900
## Keep-out circles (x, z, radius) for buildings, the landmark, paths, the dock.
@export var keep_out: Array[Vector3] = []
@export var flower_colors: Array[Color] = [Color(1.0, 0.55, 0.7), Color(1.0, 0.88, 0.35), Color(1, 1, 1), Color(0.72, 0.58, 1.0), Color(0.5, 0.75, 1.0)]

const LEAF: Array[Color] = [Color(0.36, 0.64, 0.3), Color(0.44, 0.72, 0.32), Color(0.3, 0.58, 0.32)]
## Islands with treetops for the sun to slant through.
const SHAFT_KINDS: Array[Kind] = [Kind.MEADOW, Kind.JUNGLE, Kind.MUSHROOM, Kind.WIZARD]


## Set when a worker thread already built it (see Island.prepare).
var prebuilt := false
## No trees here (they would stand in front of something you should see): x, z, radius.
var open_view: Array[Vector3] = []
## Where trees, bushes and rocks fill the first metre above the ground: x, z, radius.
var thick: Array[Vector3] = []


func _ready() -> void:
	if not prebuilt:
		if terrain and not terrain.is_node_ready():
			await terrain.ready
		build()
	if terrain and not Engine.is_editor_hint():
		var lawn := GrassCarpet.make(terrain, kind)
		if lawn:
			# (Its tufts are placed in the ground's space.)
			terrain.add_child(lawn)


func build() -> void:
	for c in get_children(true):
		if c.has_meta("_built"):
			remove_child(c)
			c.queue_free()
	if terrain == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var mk := MeshKit.new()
	mk.shy = true
	var small := MeshKit.new()
	var body := StaticBody3D.new()
	body.collision_layer = Layers.WORLD
	body.set_meta("_built", true)
	var prof := terrain.profile
	var placed: Array[Vector3] = []
	thick.clear()

	for i in trees:
		var p := _spot(rng, 2.5, placed, 4.0, false, 1.6)
		if p == Vector3.INF or open_view.any(func(v: Vector3) -> bool: return Vector2(p.x - v.x, p.z - v.y).length() < v.z):
			continue
		placed.append(p)
		var from := mk.verts.size()
		var h := rng.randf_range(2.4, 3.6)
		if kind != Kind.MEADOW:
			h = _themed_tree(mk, rng, p)
		else:
			mk.cylinder(Transform3D(Basis.IDENTITY, p + Vector3.DOWN * 0.3), 0.34, 0.22, h + 0.3, 7, Color(0.5, 0.36, 0.26))
			var leaf: Color = LEAF[rng.randi() % LEAF.size()]
			for k in rng.randi_range(2, 3):
				var o := Vector3(rng.randf_range(-0.6, 0.6), h + rng.randf_range(0.2, 1.2), rng.randf_range(-0.6, 0.6))
				mk.leaf_ball(Transform3D(Basis.IDENTITY, p + o), rng.randf_range(1.3, 1.9), leaf, 54, 0.36, 0.12, rng.randf() * 50.0, 0.85)
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 0.38
		cyl.height = h
		cs.shape = cyl
		cs.position = p + Vector3.UP * h * 0.5
		body.add_child(cs)
		_note_thick(mk, from, p, 0.5)

	for i in bushes:
		var p := _spot(rng, 1.2, placed, 1.5, false, 1.0)
		if p == Vector3.INF:
			continue
		var from := mk.verts.size()
		if kind != Kind.MEADOW:
			_themed_bush(mk, rng, p)
			_note_thick(mk, from, p)
			continue
		var leaf: Color = LEAF[rng.randi() % LEAF.size()].lightened(0.05)
		mk.leaf_ball(Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.3), rng.randf_range(0.6, 0.95), leaf, 40, 0.40, 0.15, rng.randf() * 50.0, 0.75)
		if rng.randf() < 0.5:
			var fc: Color = flower_colors[rng.randi() % flower_colors.size()]
			for k in 4:
				var a := rng.randf() * TAU
				mk.sphere(Transform3D(Basis.IDENTITY, p + Vector3(cos(a) * 0.55, 0.65 + rng.randf() * 0.2, sin(a) * 0.55)), 0.09, fc, 3, 5)
		_note_thick(mk, from, p)

	mk.shy = false
	for i in rocks:
		var p := _spot(rng, 1.5, placed, 2.0, true, 1.4)
		if p == Vector3.INF:
			continue
		var r := rng.randf_range(0.5, 1.3)
		thick.append(Vector3(p.x, p.z, r * 1.2))
		mk.sphere(Transform3D(Basis.IDENTITY, p), r, prof.rock_color.lightened(rng.randf() * 0.15), 4, 7, 0.2, rng.randf() * 50.0, 0.6)
		if r > 0.9:
			var cs := CollisionShape3D.new()
			var sp := SphereShape3D.new()
			sp.radius = r * 0.75
			cs.shape = sp
			cs.position = p
			body.add_child(cs)

	# Flowers grow in little clusters.
	var cluster := Vector3.INF
	var fcol := Color.WHITE
	for i in flowers:
		if i % 9 == 0:
			cluster = _spot(rng, 0.5, [], 0.0)
			fcol = flower_colors[rng.randi() % flower_colors.size()]
		if cluster == Vector3.INF:
			continue
		var q := cluster + Vector3(rng.randf_range(-1.4, 1.4), 0.0, rng.randf_range(-1.4, 1.4))
		var off := terrain.clear_of_level(q.x, q.z, 0.2)
		q = Vector3(off.x, terrain.height_at(off.x, off.y), off.y)
		var stem := rng.randf_range(0.18, 0.32)
		var stem_base := Color(0.35, 0.6, 0.28, 0.0)
		var stem_top := Color(0.38, 0.65, 0.3, 0.85)
		small.cylinder(Transform3D(Basis.IDENTITY, q), 0.025, 0.02, stem, 3, stem_base, false, 1, stem_top)
		var head_col := Color(fcol.r, fcol.g, fcol.b, 1.0)
		small.sphere(Transform3D(Basis.IDENTITY, q + Vector3.UP * stem), 0.075, head_col, 2, 5, 0.0, 0.0, 0.6, Color(1.0, 0.9, 0.4, 0.9))

	small.jitter = 0.1
	for i in tufts:
		var p := _spot(rng, 0.3, [], 0.0, false, 0.3)
		if p == Vector3.INF:
			continue
		var g := prof.grass_color.lerp(prof.grass_color_2, rng.randf()).darkened(0.08)
		var g_base := Color(g.r, g.g, g.b, 0.0)
		var g_tip := g.lightened(0.25)
		g_tip.a = 1.0
		for k in 3:
			var o := Vector3(rng.randf_range(-0.12, 0.12), 0, rng.randf_range(-0.12, 0.12))
			var tilt := Basis(Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized(), rng.randf_range(0.05, 0.3))
			small.cylinder(Transform3D(tilt, p + o), 0.06, 0.0, rng.randf_range(0.25, 0.45), 3, g_base, false, 1, g_tip)

	var mi := mk.make_instance(self, "Decor")
	mi.set_meta("_built", true)
	var si := small.make_instance(self, "Grass", false)
	if si.mesh and si.mesh.get_surface_count() > 0:
		si.mesh.surface_set_material(0, MeshKit.foliage_material())
	si.set_meta("_built", true)
	si.visibility_range_end = 95.0
	si.visibility_range_end_margin = 10.0
	si.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	for extra: Node3D in [GroundShade.patches(terrain, thick), GroundShade.shafts(_tree_tops(body), rng) if kind in SHAFT_KINDS else null]:
		if extra:
			extra.set_meta("_built", true)
			add_child(extra)
	add_child(body)


## Where the trees stand and how high they are (their trunks' collision knows).
func _tree_tops(body: StaticBody3D) -> Array[Vector4]:
	var out: Array[Vector4] = []
	for c: CollisionShape3D in body.get_children():
		if c.shape is CylinderShape3D:
			var h := (c.shape as CylinderShape3D).height
			out.append(Vector4(c.position.x, c.position.y - h * 0.5, c.position.z, h))
	return out


func _note_thick(mk: MeshKit, from: int, p: Vector3, r := 0.0) -> void:
	for i in range(from, mk.verts.size()):
		var v := mk.verts[i]
		if v.y > p.y + 0.1 and v.y < p.y + 1.0:
			r = maxf(r, Vector2(v.x - p.x, v.z - p.z).length())
	if r > 0.0:
		thick.append(Vector3(p.x, p.z, r))


## A random grassy spot away from keep-out zones and other big props, and `room` metres
## off whatever stands on ground that was levelled for it.
func _spot(rng: RandomNumberGenerator, clearance: float, placed: Array, spacing: float, allow_sand := false, room := 0.0) -> Vector3:
	var prof := terrain.profile
	for attempt in 30:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * prof.radius * 0.9
		var x := cos(a) * r * prof.stretch.x
		var z := sin(a) * r * prof.stretch.y
		var h := terrain.wild_height_at(x, z)
		if h < (0.4 if allow_sand else 1.1):
			continue
		var ok := true
		for k in keep_out:
			if Vector2(x - k.x, z - k.y).length() < k.z + clearance:
				ok = false
				break
		if ok:
			for p in placed:
				if Vector2(x - p.x, z - p.z).length() < spacing:
					ok = false
					break
		if ok:
			var q := terrain.clear_of_level(x, z, room)
			return Vector3(q.x, terrain.height_at(q.x, q.y), q.y)
	return Vector3.INF


# ---------------------------------------------------------------------------
# Island themes
# ---------------------------------------------------------------------------

## Draws one themed "tree" at `p`; returns the trunk height for its collision.
func _themed_tree(mk: MeshKit, rng: RandomNumberGenerator, p: Vector3) -> float:
	match kind:
		Kind.BEACH, Kind.JUNGLE:
			# A curvy palm (jungle palms are taller and darker).
			var h := rng.randf_range(3.5, 5.0) * (1.25 if kind == Kind.JUNGLE else 1.0)
			var lean := Basis(Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized(), rng.randf_range(0.05, 0.2))
			mk.cylinder(Transform3D(lean, p + Vector3.DOWN * 0.3), 0.3, 0.2, h + 0.3, 7, Color(0.62, 0.48, 0.32), true, 4, Color(0.7, 0.55, 0.38))
			var top := p + lean * Vector3(0, h, 0)
			var green := Color(0.35, 0.66, 0.3) if kind == Kind.BEACH else Color(0.25, 0.55, 0.28)
			for k in 7:
				var a := TAU * k / 7.0 + rng.randf() * 0.3
				var dir := Vector3(cos(a), -0.3, sin(a)).normalized()
				mk.sphere(Transform3D(Basis.looking_at(dir, Vector3.UP).scaled(Vector3(0.45, 0.1, 1.7)), top + dir * 1.3), 1.0, green.lerp(green.lightened(0.2), rng.randf()), 3, 8)
			for k in 3:
				mk.sphere(Transform3D(Basis.IDENTITY, top + Vector3(cos(k * 2.1) * 0.3, -0.3, sin(k * 2.1) * 0.3)), 0.22, Color(0.5, 0.35, 0.22), 3, 6)
			if kind == Kind.JUNGLE:
				for k in 2:
					var a := rng.randf() * TAU
					mk.sphere(Transform3D(Basis.IDENTITY, p + Vector3(cos(a) * 1.4, 1.0, sin(a) * 1.4)), rng.randf_range(0.9, 1.4), Color(0.3, 0.6, 0.32), 5, 8, 0.15, rng.randf() * 9.0, 0.8)
			return h
		Kind.MUSHROOM, Kind.FAIRY:
			var h := rng.randf_range(2.5, 4.2)
			var stem := Color(0.95, 0.93, 0.86)
			mk.cylinder(Transform3D(Basis.IDENTITY, p + Vector3.DOWN * 0.3), 0.45, 0.32, h + 0.3, 8, stem)
			var caps: Array[Color] = [Color(0.92, 0.3, 0.35), Color(0.6, 0.45, 0.95), Color(1.0, 0.6, 0.3), Color(0.45, 0.7, 1.0)]
			if kind == Kind.FAIRY:
				caps = [Color(1.0, 0.7, 0.85), Color(0.85, 0.75, 1.0), Color(1.0, 0.85, 0.9), Color(0.75, 0.9, 1.0)]
			var cap: Color = caps[rng.randi() % caps.size()]
			var r := rng.randf_range(1.5, 2.3)
			mk.dome(Transform3D(Basis.IDENTITY, p + Vector3.UP * (h - 0.1)), r, r * 0.55, cap, 5, 14, cap.darkened(0.25))
			for k in 6:
				var a := rng.randf() * TAU
				var d := r * rng.randf_range(0.2, 0.75)
				mk.sphere(Transform3D(Basis.IDENTITY, p + Vector3(cos(a) * d, h + 0.2 + r * 0.42 * sqrt(1.0 - d * d / (r * r)), sin(a) * d)), r * 0.12, Color(1, 1, 0.95), 3, 6, 0.0, 0.0, 0.4)
			return h
		Kind.CANDY:
			var h := rng.randf_range(2.6, 3.8)
			if rng.randf() < 0.5:
				# Lollipop.
				mk.cylinder(Transform3D(Basis.IDENTITY, p + Vector3.DOWN * 0.3), 0.12, 0.12, h + 0.3, 6, Color(1, 1, 1))
				var col: Color = [Color(1.0, 0.5, 0.65), Color(0.55, 0.85, 1.0), Color(1.0, 0.85, 0.35), Color(0.65, 0.95, 0.6)][rng.randi() % 4]
				var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, PI * 0.5)
				mk.cylinder(Transform3D(b, p + Vector3.UP * (h + 0.9) + b * Vector3(0, -0.2, 0)), 1.1, 1.1, 0.4, 16, col, true, 1, col.lightened(0.2))
			else:
				# Cotton-candy tree.
				mk.cylinder(Transform3D(Basis.IDENTITY, p + Vector3.DOWN * 0.3), 0.16, 0.12, h + 0.3, 6, Color(0.95, 0.85, 0.7))
				var col := Color(1.0, 0.75, 0.88) if rng.randf() < 0.5 else Color(0.75, 0.88, 1.0)
				for k in 3:
					mk.sphere(Transform3D(Basis.IDENTITY, p + Vector3(rng.randf_range(-0.5, 0.5), h + 0.4 + k * 0.5, rng.randf_range(-0.5, 0.5))), rng.randf_range(1.0, 1.4), col, 5, 9, 0.1, rng.randf() * 9.0)
			return h
		Kind.SNOW:
			var h := rng.randf_range(1.0, 1.5)
			mk.cylinder(Transform3D(Basis.IDENTITY, p + Vector3.DOWN * 0.3), 0.25, 0.2, h + 0.3, 6, Color(0.45, 0.33, 0.26))
			var s := rng.randf_range(0.9, 1.25)
			for k in 3:
				var c := Color(0.22, 0.48, 0.36).lerp(Color(0.3, 0.56, 0.4), k * 0.3)
				mk.cylinder(Transform3D(Basis.IDENTITY, p + Vector3.UP * (h - 0.2 + k * 1.1 * s)), (1.6 - k * 0.42) * s, 0.06, 1.8 * s, 8, c, true, 1, Color(0.96, 0.98, 1.0))
			return h + 3.0
		Kind.WIZARD:
			var h := rng.randf_range(2.2, 3.4)
			var lean := Basis(Vector3(1, 0, 0), rng.randf_range(-0.15, 0.15))
			mk.cylinder(Transform3D(lean, p + Vector3.DOWN * 0.3), 0.32, 0.18, h + 0.3, 7, Color(0.35, 0.28, 0.3), true, 3, Color(0.4, 0.3, 0.35), 0.15, 0.6)
			var leaf: Color = [Color(0.55, 0.42, 0.85), Color(0.35, 0.65, 0.7), Color(0.45, 0.35, 0.7)][rng.randi() % 3]
			for k in 2:
				mk.leaf_ball(Transform3D(Basis.IDENTITY, p + Vector3(rng.randf_range(-0.5, 0.5) + 0.4, h + 0.5 + k * 0.7, rng.randf_range(-0.5, 0.5))), rng.randf_range(1.1, 1.6), leaf, 54, 0.36, 0.12, rng.randf() * 9.0, 0.85)
			return h
		Kind.SKY:
			var h := rng.randf_range(2.0, 3.0)
			mk.cylinder(Transform3D(Basis.IDENTITY, p + Vector3.DOWN * 0.3), 0.25, 0.18, h + 0.3, 7, Color(1.0, 0.85, 0.45))
			for k in 3:
				mk.sphere(Transform3D(Basis.IDENTITY, p + Vector3(rng.randf_range(-0.6, 0.6), h + 0.4 + rng.randf() * 0.6, rng.randf_range(-0.6, 0.6))), rng.randf_range(0.9, 1.3), Color(1, 1, 1), 5, 9, 0.08, rng.randf() * 9.0, 0.8, Color(0.85, 0.9, 1.0))
			return h
	return 2.0


func _themed_bush(mk: MeshKit, rng: RandomNumberGenerator, p: Vector3) -> void:
	match kind:
		Kind.BEACH:
			if rng.randf() < 0.5:
				# Seashell or starfish on the sand.
				var c: Color = [Color(1.0, 0.75, 0.75), Color(1, 1, 1), Color(1.0, 0.6, 0.4)][rng.randi() % 3]
				for k in 5:
					var a := TAU * k / 5.0
					mk.sphere(Transform3D(Basis(Vector3.UP, -a).scaled(Vector3(1.0, 0.25, 0.35)), p + Vector3(cos(a) * 0.22, 0.05, sin(a) * 0.22)), 0.25, c, 3, 6)
			else:
				for k in 5:
					var tilt := Basis(Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized(), rng.randf_range(0.1, 0.5))
					mk.cylinder(Transform3D(tilt, p), 0.06, 0.0, rng.randf_range(0.6, 1.0), 3, Color(0.7, 0.78, 0.4), false)
		Kind.MUSHROOM, Kind.FAIRY:
			for k in rng.randi_range(2, 4):
				var o := Vector3(rng.randf_range(-0.6, 0.6), 0, rng.randf_range(-0.6, 0.6))
				var s := rng.randf_range(0.25, 0.55)
				mk.cylinder(Transform3D(Basis.IDENTITY, p + o), s * 0.25, s * 0.2, s * 1.1, 6, Color(0.95, 0.93, 0.88))
				var cap: Color = [Color(0.9, 0.3, 0.35), Color(0.6, 0.45, 0.95), Color(1.0, 0.7, 0.85), Color(0.55, 0.9, 0.85)][rng.randi() % 4]
				mk.sphere(Transform3D(Basis.IDENTITY, p + o + Vector3.UP * s * 1.1), s * 0.7, cap, 4, 8, 0.0, 0.0, 0.5)
		Kind.CANDY:
			var c: Color = [Color(1.0, 0.45, 0.5), Color(0.5, 0.8, 1.0), Color(1.0, 0.85, 0.3), Color(0.6, 0.9, 0.5), Color(0.8, 0.55, 1.0)][rng.randi() % 5]
			mk.sphere(Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.05), rng.randf_range(0.4, 0.7), c, 5, 10, 0.0, 0.0, 0.75, c.darkened(0.15))
		Kind.SNOW:
			if rng.randf() < 0.15:
				# A snowman!
				mk.sphere(Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.45), 0.55, Color(1, 1, 1), 6, 10)
				mk.sphere(Transform3D(Basis.IDENTITY, p + Vector3.UP * 1.25), 0.38, Color(1, 1, 1), 6, 10)
				mk.cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), p + Vector3(0, 1.25, 0.32)), 0.06, 0.0, 0.3, 5, Color(1.0, 0.55, 0.2))
				mk.cylinder(Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.95), 0.36, 0.36, 0.1, 10, Color(0.9, 0.3, 0.3))
			else:
				mk.sphere(Transform3D(Basis.IDENTITY, p), rng.randf_range(0.5, 0.9), Color(0.96, 0.98, 1.0), 4, 8, 0.15, rng.randf() * 9.0, 0.6)
		Kind.WIZARD:
			var c: Color = [Color(0.65, 0.5, 1.0), Color(0.45, 0.85, 1.0), Color(1.0, 0.6, 0.85)][rng.randi() % 3]
			for k in 3:
				var dir := Vector3(rng.randf_range(-0.5, 0.5), 1.0, rng.randf_range(-0.5, 0.5))
				mk.cylinder(Transform3D(BuiltLandmark.basis_y(dir), p), 0.2, 0.0, rng.randf_range(0.6, 1.2), 5, c, true, 1, c.lightened(0.3))
		Kind.SKY:
			mk.sphere(Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.2), rng.randf_range(0.5, 0.8), Color(1, 1, 1), 5, 9, 0.1, rng.randf() * 9.0, 0.7, Color(0.85, 0.9, 1.0))
		Kind.JUNGLE:
			for k in 4:
				var a := TAU * k / 4.0 + rng.randf()
				mk.sphere(Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, -0.5).scaled(Vector3(0.45, 0.08, 1.2)), p + Vector3(cos(a) * 0.5, 0.5, sin(a) * 0.5)), 0.7, Color(0.28, 0.58, 0.3).lerp(Color(0.4, 0.7, 0.35), rng.randf()), 3, 8)
			if rng.randf() < 0.4:
				mk.sphere(Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.7), 0.16, [Color(1.0, 0.4, 0.5), Color(1.0, 0.7, 0.2)][rng.randi() % 2], 3, 6)

@tool
class_name BuiltLandmark
extends Landmark
## Shared plumbing for the procedural island landmarks: subclasses fill
## `solid` (drawn and collidable), `deco` (drawn only) and `glow` (drawn with
## a soft glowing material, no collision) in `_shape()`, and give their solid
## radius in `_core(h)`. `climb_radius(h)` takes the widest core within a
## kitten-sized window around `h`, so ledges and tiers never clip a jump.

@export var seed := 3:
	set(v):
		seed = v
		_queue_build()
@export var glow_color := Color(0.6, 1.0, 0.9)

var _built := false
var _pending := false
## Set when a worker thread already built it (see Island.prepare).
var prebuilt := false


func _ready() -> void:
	if not prebuilt:
		build()


func _queue_build() -> void:
	if not _built or _pending:
		return
	_pending = true
	(func() -> void:
		_pending = false
		build()).call_deferred()


## Solid radius at local height `h` (override).
func _core(_h: float) -> float:
	return 1.5


func climb_radius(h: float) -> float:
	var r := 0.0
	for k in 7:
		r = maxf(r, _core(h - 0.4 + k * 0.3))
	return r + 0.25


func deck_inner_radius() -> float:
	return maxf(maxf(_core(climb_top - 0.4), _core(climb_top - 0.2)), _core(climb_top - 0.02)) + 0.25


## Override: build the landmark into the three kits.
func _shape(_solid: MeshKit, _deco: MeshKit, _glow: MeshKit, _rng: RandomNumberGenerator) -> void:
	pass


func build() -> void:
	_built = true
	for c in get_children(true):
		if c.has_meta("_lm_built"):
			remove_child(c)
			c.queue_free()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var solid := MeshKit.new()
	var deco := MeshKit.new()
	deco.shy = true
	var glow := MeshKit.new()
	glow.jitter = 0.0
	_shape(solid, deco, glow, rng)
	var mesh := solid.commit()
	if mesh.get_surface_count() > 0:
		var mi := MeshInstance3D.new()
		mi.name = "Solid"
		mi.mesh = mesh
		mi.set_meta("_lm_built", true)
		add_child(mi, false, Node.INTERNAL_MODE_BACK)
		var body := StaticBody3D.new()
		body.name = "Body"
		body.collision_layer = Layers.WORLD
		body.collision_mask = 0
		body.set_meta("_lm_built", true)
		var cs := CollisionShape3D.new()
		cs.shape = mesh.create_trimesh_shape()
		body.add_child(cs)
		add_child(body, false, Node.INTERNAL_MODE_BACK)
	var top := _top_body()
	top.set_meta("_lm_built", true)
	add_child(top, false, Node.INTERNAL_MODE_BACK)
	var dm := deco.commit()
	if dm.get_surface_count() > 0:
		var di := MeshInstance3D.new()
		di.name = "Deco"
		di.mesh = dm
		di.set_meta("_lm_built", true)
		add_child(di, false, Node.INTERNAL_MODE_BACK)
	var gm := glow.commit()
	if gm.get_surface_count() > 0:
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.emission_enabled = true
		mat.emission = glow_color
		mat.emission_energy_multiplier = 0.9
		mat.roughness = 0.5
		gm.surface_set_material(0, mat)
		var gi := MeshInstance3D.new()
		gi.name = "Glow"
		gi.mesh = gm
		gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gi.set_meta("_lm_built", true)
		add_child(gi, false, Node.INTERNAL_MODE_BACK)


# ---------------------------------------------------------------------------
# Shape helpers
# ---------------------------------------------------------------------------

static func basis_y(dir: Vector3) -> Basis:
	var y := dir.normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	return Basis(x, y, x.cross(y)).orthonormalized()


## Battlement blocks round the rim of a drum.
static func crenels(mk: MeshKit, y: float, r: float, count: int, size: Vector3, col: Color) -> void:
	for k in count:
		var a := TAU * k / count
		var b := Basis(Vector3.UP, -a + PI * 0.5)
		mk.box(Transform3D(b, Vector3(cos(a) * r, y + size.y * 0.5, sin(a) * r)), size, col)


## Dark arched windows round a drum.
static func windows(mk: MeshKit, y: float, r: float, count: int, col: Color, w := 0.5, h := 0.8, a0 := 0.0) -> void:
	for k in count:
		var a := a0 + TAU * k / count
		var b := Basis(Vector3.UP, -a + PI * 0.5)
		var p := Vector3(cos(a) * (r + 0.02), y, sin(a) * (r + 0.02))
		mk.box(Transform3D(b, p), Vector3(w, h, 0.08), col)
		mk.cylinder(Transform3D(b * Basis(Vector3.RIGHT, PI * 0.5), p + Vector3.UP * h * 0.5 - b.z * 0.034), w * 0.5, w * 0.5, 0.068, 8, col, true)


## A pennant flag on a pole.
static func flag(mk: MeshKit, base: Vector3, height: float, col: Color) -> void:
	mk.cylinder(Transform3D(Basis.IDENTITY, base), 0.07, 0.06, height, 6, Color(0.9, 0.9, 0.92))
	var top := base + Vector3.UP * height
	mk.tri(top, top + Vector3(1.4, -0.35, 0), top + Vector3(0, -0.75, 0), col, Vector3.BACK)
	mk.tri(top, top + Vector3(0, -0.75, 0), top + Vector3(1.4, -0.35, 0), col.darkened(0.2), Vector3.FORWARD)
	mk.sphere(Transform3D(Basis.IDENTITY, top + Vector3.UP * 0.1), 0.12, Color(1.0, 0.85, 0.35), 3, 6)

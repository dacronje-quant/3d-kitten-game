class_name SpeedTrail
extends MeshInstance3D
## A soft ribbon of air behind the kitten while she's really fast: a dash, a boost, a race,
## flying. At her everyday run there is none. It only looks at the player; it never
## changes how she moves.

## Her speed where it starts to show, and where it's all there (m/s).
const FROM := 7.4
const FULL := 11.0
const POINTS := 14
const STEP := 0.22        # metres between two points
const LIFE := 0.26        # seconds until a point is gone
const WIDE := 0.30

var player: KittenPlayer
var _pts: Array[Vector3] = []
var _age := PackedFloat32Array()
var _mesh := ImmediateMesh.new()
var _k := 0.0


func _ready() -> void:
	# Drawn in world space from her smoothed position, once per frame.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	top_level = true
	mesh = _mesh
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 8.0
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	material_override = m
	visible = false


func _process(delta: float) -> void:
	if not is_instance_valid(player):
		return
	var v := player.velocity
	var fast := smoothstep(FROM, FULL, Vector2(v.x, v.z).length()) if player.activity == null and player.is_visible_in_tree() else 0.0
	_k = move_toward(_k, fast, delta * 12.0)
	for i in range(_age.size() - 1, -1, -1):
		_age[i] += delta
		if _age[i] > LIFE:
			_age.remove_at(i)
			_pts.remove_at(i)
	if _k > 0.01:
		var at := player.get_global_transform_interpolated() * Vector3(0.0, 0.42, 0.0)
		if not _pts.is_empty() and _pts[0].distance_to(at) > 3.0:
			# (She was put somewhere else.)
			_pts.clear()
			_age.clear()
		if _pts.is_empty() or _pts[0].distance_to(at) > STEP:
			_pts.push_front(at)
			_age.insert(0, 0.0)
			if _pts.size() > POINTS:
				_pts.resize(POINTS)
				_age.resize(POINTS)
	_draw_ribbon()


func _draw_ribbon() -> void:
	var cam := get_viewport().get_camera_3d()
	var shown := _pts.size() >= 3 and cam != null
	if visible != shown:
		visible = shown
	if _mesh.get_surface_count() > 0:
		_mesh.clear_surfaces()
	if not shown:
		return
	var eye := cam.global_position
	var n := _pts.size()
	# Two strips side by side, so it is soft at both edges and light in the middle.
	for s: float in [-1.0, 1.0]:
		_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in n:
			var along := _pts[maxi(i - 1, 0)] - _pts[mini(i + 1, n - 1)]
			var side := along.cross(eye - _pts[i])
			side = side.normalized() if side.length() > 0.001 else Vector3.RIGHT
			var fade := 1.0 - _age[i] / LIFE
			# Starts just behind her, not on her.
			var a := 0.55 * _k * fade * smoothstep(0.0, 1.5, float(i))
			_mesh.surface_set_color(Color(1.0, 0.98, 0.92, a))
			_mesh.surface_add_vertex(_pts[i])
			_mesh.surface_set_color(Color(1.0, 0.98, 0.92, 0.0))
			_mesh.surface_add_vertex(_pts[i] + side * s * WIDE * (0.35 + 0.65 * fade))
		_mesh.surface_end()

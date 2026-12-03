class_name CamWatch
extends Node
## Rides along while a bot plays and notes what would look wrong to whoever is
## watching (`--watch` with --racebot):
##   - BLOCK   something solid right in front of the camera (a flag, a ball, a wall
##             it flies through), as a share of the picture
##   - JERK    the camera itself jumping
##   - STALL   one long frame (only when run in real time, in a window)
## Lives under world/ because the game references it and the Android export leaves
## tools/ out.

## (`--stall-ms=8` with `--disable-vsync` shows the small ones a tablet would feel.)
static var STALL_MS := 24.0

## Anything closer to the camera than this, and not her, is in the way.
const NEAR := 2.0
const COLS := 9
const ROWS := 6

var arena: Node3D
## Out in the world instead of in a race: `arena` is whatever part of it she is in.
var roaming := false
var player: KittenPlayer
var events: Array[String] = []
var worst_block := 0.0
var _meshes: Array = []     # [MeshInstance3D, TriangleMesh, AABB]
var _scan_t := 0.0
var _t := 0.0
var _open: Dictionary = {}  # mesh name -> [first z, max share, frames]
var _last_cam := Vector3.INF
var _last_vel := Vector3.ZERO
var _last_her := Vector3.ZERO
var _last_usec := 0
static var _tri: Dictionary = {}


func _ready() -> void:
	process_priority = 900
	if STALL_MS < 16.0:
		Engine.max_fps = 0


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var ms := float(now - _last_usec) / 1000.0 if _last_usec > 0 else 0.0
	_last_usec = now
	var cam := get_viewport().get_camera_3d()
	if cam == null or not is_instance_valid(arena):
		_last_cam = Vector3.INF
		return
	var z := player.global_position.z - arena.global_position.z
	if DisplayServer.get_name() != "headless" and ms > STALL_MS:
		events.append("STALL  z=%6.1f  %.0f ms  (%.1f s in, %s)" % [z, ms, 0.0 if roaming else float(arena.get("_race_time")), arena.get("phase")])
	if not roaming and arena.get("phase") != "racing":
		_last_cam = Vector3.INF
		return
	_check_camera(cam, _delta, z)
	# (Looking for things in the way takes time itself: not while hunting long frames.)
	if STALL_MS < 16.0:
		return
	_scan_t -= _delta
	_t += _delta
	if _scan_t <= 0.0:
		_scan_t = 1.0
		_scan()
	_check_blocked(cam, z)


func _check_camera(cam: Camera3D, delta: float, z: float) -> void:
	var at := cam.global_position
	if _last_cam != Vector3.INF and delta > 0.0:
		var vel := (at - _last_cam) / delta
		# A smooth camera changes speed a little each frame; a jump of the arm is a spike.
		# (Being carried somewhere else is not a jerk: she jumps as far as it does.)
		# (Nor is keeping up when she gets pushed up onto a ledge.)
		var pushed := maxf(player.global_position.distance_to(_last_her) / delta - player.velocity.length() - 3.0, 0.0)
		if _last_vel != Vector3.INF and (vel - _last_vel).length() > 18.0 + pushed and player.global_position.distance_to(_last_her) < 3.0:
			events.append("JERK   z=%6.1f  speed changed by %.0f m/s  she is at %s, %.2f s in%s" % [z, (vel - _last_vel).length(), str(player.global_position.snappedf(0.1)), _t, _arm_state()])
		# (After a jump like that the next step back to normal doesn't count either.)
		_last_vel = vel if player.global_position.distance_to(_last_her) < 3.0 else Vector3.INF
	_last_cam = at
	_last_her = player.global_position


func _arm_state() -> String:
	var f := player.camera
	return "" if f == null else " (arm %.2f at %.1f m/s, reach %.2f, dt %.3f)" % [f._len, f._len_speed, f._reach, get_process_delta_time()]


func _scan() -> void:
	_meshes.clear()
	for n in arena.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or player.is_ancestor_of(mi) or mi.skin != null 				or mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			continue
		var mat := mi.material_override
		if mat is BaseMaterial3D and (mat as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			continue
		if mi.mesh.get_rid() not in _tri:
			var tm := mi.mesh.generate_triangle_mesh() if mi.mesh is ArrayMesh else null
			_tri[mi.mesh.get_rid()] = [tm, tm.get_faces(), _shy_faces(mi.mesh as ArrayMesh)] if tm else []
		var t: Array = _tri[mi.mesh.get_rid()]
		if not t.is_empty():
			_meshes.append([mi, t[0], mi.mesh.get_aabb(), t[1], t[2]])


## Which of its faces make room for the camera by themselves (see MeshKit.shy).
func _shy_faces(mesh: ArrayMesh) -> PackedByteArray:
	var out := PackedByteArray()
	if mesh.get_surface_count() != 1 or mesh.surface_get_material(0) != MeshKit.shy_material():
		return out
	var arr := mesh.surface_get_arrays(0)
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var piv: PackedFloat32Array = arr[Mesh.ARRAY_CUSTOM0]
	for f in idx.size() / 3:
		out.append(1 if piv[idx[f * 3] * 4 + 3] != 0.0 else 0)
	return out


func _check_blocked(cam: Camera3D, z: float) -> void:
	var size := get_viewport().get_visible_rect().size
	var near: Array = []
	for m in _meshes:
		var mi: Variant = m[0]
		if not is_instance_valid(mi) or not (mi as MeshInstance3D).is_visible_in_tree():
			continue
		# Already faded out of the way (see CamFade)?
		var mat := (mi as MeshInstance3D).material_override
		if mat is ShaderMaterial and (mat as ShaderMaterial).get_shader_parameter("cam_fade") != null and float((mat as ShaderMaterial).get_shader_parameter("cam_fade")) < 0.35 				or mat is BaseMaterial3D and (mat as BaseMaterial3D).albedo_color.a < 0.35:
			continue
		var inv: Transform3D = (mi as MeshInstance3D).global_transform.affine_inverse()
		var sc := maxf(inv.basis.get_scale().x, 0.0001)
		if (m[2] as AABB).grow(NEAR * sc).has_point(inv * cam.global_position):
			near.append([mi, m[1], inv, m[3], m[4]])
	var hits: Dictionary = {}
	var spot: Dictionary = {}
	# (Only what is between the camera and her: close up, the wall behind her is just a view.)
	var reach := minf(NEAR, cam.global_position.distance_to(player.global_position + Vector3.UP) - 0.6)
	if not near.is_empty():
		for cx in COLS:
			for cy in ROWS:
				var p := Vector2((cx + 0.5) / COLS, (cy + 0.5) / ROWS) * size
				var from := cam.global_position
				var dir := cam.project_ray_normal(p)
				var best := reach
				var who := ""
				var on := Vector3.ZERO
				for c in near:
					var inv: Transform3D = c[2]
					var r: Dictionary = (c[1] as TriangleMesh).intersect_ray(inv * from, (inv.basis * dir).normalized())
					if r.is_empty():
						continue
					# The back of a face isn't drawn: from inside a wall she sees right through it.
					var fv: PackedVector3Array = c[3]
					var f := int(r.face_index) * 3
					if not (c[4] as PackedByteArray).is_empty() and (c[4] as PackedByteArray)[r.face_index] == 1:
						continue
					if (fv[f + 2] - fv[f]).cross(fv[f + 1] - fv[f]).dot(inv.basis * dir) > 0.0:
						continue
					var d := from.distance_to((c[0] as MeshInstance3D).global_transform * (r.position as Vector3))
					if d < best:
						best = d
						who = _name_of(c[0])
						on = r.position
				if who != "":
					hits[who] = int(hits.get(who, 0)) + 1
					spot[who] = on
	for who in hits:
		var share := float(hits[who]) / float(COLS * ROWS)
		if not _open.has(who):
			_open[who] = [z, 0.0, 0, spot[who]]
		_open[who][1] = maxf(_open[who][1], share)
		_open[who][2] += 1
	for who in _open.keys():
		if not hits.has(who):
			_close(who)


func _close(who: String) -> void:
	var o: Array = _open[who]
	_open.erase(who)
	worst_block = maxf(worst_block, o[1])
	if o[1] >= 0.06:
		events.append("BLOCK  z=%6.1f  %3d%% of the picture for %2d frames: %s at %s" % [o[0], roundi(o[1] * 100.0), o[2], who, str((o[3] as Vector3).snappedf(0.1))])


func report() -> Array[String]:
	for who in _open.keys():
		_close(who)
	return events


func _name_of(n: Node) -> String:
	var s := str(n.name)
	var p := n.get_parent()
	for _k in 2:
		if p and p != arena:
			s = str(p.name) + "/" + s
			p = p.get_parent()
	return s

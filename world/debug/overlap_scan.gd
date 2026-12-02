class_name OverlapScan
extends RefCounted
## Finds surfaces that lie in exactly the same place and face the same way but look
## different: the graphics chip can't decide which one is in front, so they shimmer.
## (`--overlapscan` goes through the hub, every island, race and school class.)
## Fix one by lifting or shrinking either surface a centimetre.
## Lives under world/ because the game references it and the Android export leaves
## tools/ out.

## Closer together than this and they fight (the tablet's depth buffer is coarse).
const TOO_CLOSE := 0.0035
## Specks smaller than this don't matter.
const MIN_AREA := 0.03
const CELL := 1.5

var found: Dictionary = {}   # "A | B" -> [area, example position, count]
var triangles := 0
var _mid := Vector3.ZERO
var _tri: Dictionary = {}


func scan(root: Node3D) -> void:
	var grid: Dictionary = {}
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or mi.mesh.get_surface_count() == 0 or mi.skin != null or not mi.is_visible_in_tree() or CamFade._see_through(CamFade._material(mi)) \
				or mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			continue
		for s in mi.mesh.get_surface_count():
			_add(mi, s, grid)
	_compare(grid)


func _add(mi: MeshInstance3D, surface: int, grid: Dictionary) -> void:
	var arr := mi.mesh.surface_get_arrays(surface)
	if arr.is_empty() or arr[Mesh.ARRAY_VERTEX] == null:
		return
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR] if arr[Mesh.ARRAY_COLOR] != null else PackedColorArray()
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	if idx.is_empty():
		for i in verts.size():
			idx.append(i)
	var xf := mi.global_transform
	var mat := CamFade._material(mi)
	var tint := (mat as BaseMaterial3D).albedo_color if mat is BaseMaterial3D else Color.WHITE
	for t in range(0, idx.size() - 2, 3):
		var a := xf * verts[idx[t]]
		var b := xf * verts[idx[t + 1]]
		var c := xf * verts[idx[t + 2]]
		var cr := (c - a).cross(b - a)
		var area := cr.length() * 0.5
		if area < MIN_AREA:
			continue
		triangles += 1
		var nrm := cr / (area * 2.0)
		# Undersides rest on something (or face the sea): nobody sees them.
		if nrm.y < -0.6:
			continue
		var col := tint
		if not cols.is_empty():
			col = (cols[idx[t]] + cols[idx[t + 1]] + cols[idx[t + 2]]) / 3.0 * tint
		var tri := [a, b, c, nrm, nrm.dot(a), col, mi, area, t]
		var lo := a.min(b).min(c) / CELL
		var hi := a.max(b).max(c) / CELL
		# (Huge triangles, like a sea, would fill the grid: sample them coarsely.)
		if (hi - lo).length() > 60.0:
			continue
		for x in range(floori(lo.x), floori(hi.x) + 1):
			for y in range(floori(lo.y), floori(hi.y) + 1):
				for z in range(floori(lo.z), floori(hi.z) + 1):
					var key := Vector3i(x, y, z)
					if not grid.has(key):
						grid[key] = []
					(grid[key] as Array).append(tri)


func _compare(grid: Dictionary) -> void:
	var done: Dictionary = {}
	for key in grid:
		var list: Array = grid[key]
		for i in list.size():
			var p: Array = list[i]
			for j in range(i + 1, list.size()):
				var q: Array = list[j]
				if absf(p[4] - q[4]) > 0.05 or (p[3] as Vector3).dot(q[3]) < 0.9995:
					continue
				var cp: Color = p[5]
				var cq: Color = q[5]
				if p[6] == q[6] and Vector3(cp.r - cq.r, cp.g - cq.g, cp.b - cq.b).length() < 0.05:
					continue
				if Vector3(cp.r - cq.r, cp.g - cq.g, cp.b - cq.b).length() < 0.03 and CamFade._material(p[6]) == CamFade._material(q[6]):
					continue
				var gap := absf((p[3] as Vector3).dot((q[0] as Vector3) - (p[0] as Vector3)))
				if gap > TOO_CLOSE:
					continue
				var id := "%d:%d|%d:%d" % [(p[6] as Object).get_instance_id(), p[8], (q[6] as Object).get_instance_id(), q[8]]
				if done.has(id):
					continue
				done[id] = true
				var area := _overlap(p, q)
				if area < MIN_AREA * 0.5 or _buried(p, q):
					continue
				var name := ("top   " if (p[3] as Vector3).y > 0.7 else "side  ") + _name(p[6]) + " | " + _name(q[6])
				if not found.has(name):
					found[name] = [0.0, (p[0] + p[1] + p[2]) / 3.0, 0, cp, cq, p[3]]
				found[name][0] += area
				found[name][2] += 1


## Inside something solid (the back of a panel against a wall)? Then going straight
## out from it, the first thing met is the inside of a face.
func _buried(p: Array, q: Array) -> bool:
	var n: Vector3 = p[3]
	var from := _mid + n * 0.004
	for mi: MeshInstance3D in [p[6], q[6]]:
		if not _tri.has(mi.mesh):
			var tm := mi.mesh.generate_triangle_mesh()
			_tri[mi.mesh] = [tm, tm.get_faces()]
		var inv := mi.global_transform.affine_inverse()
		var r: Dictionary = (_tri[mi.mesh][0] as TriangleMesh).intersect_ray(inv * from, (inv.basis * n).normalized())
		if not r.is_empty():
			# (The normal it gives always faces the ray: work out the real one.)
			var fv: PackedVector3Array = _tri[mi.mesh][1]
			var f := int(r.face_index) * 3
			var out := (mi.global_transform.basis * (fv[f + 2] - fv[f]).cross(fv[f + 1] - fv[f])).normalized()
			if out.dot(n) > 0.05 or (mi.global_transform * (r.position as Vector3)).distance_to(from) < 0.03:
				return true
	return false


## Area the two triangles share, seen along their common normal (and where, in _mid).
func _overlap(p: Array, q: Array) -> float:
	var n: Vector3 = p[3]
	var u := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := n.cross(u)
	var a := PackedVector2Array()
	var b := PackedVector2Array()
	for k in 3:
		a.append(Vector2(u.dot(p[k]), v.dot(p[k])))
		b.append(Vector2(u.dot(q[k]), v.dot(q[k])))
	var sum := 0.0
	var at := Vector2.ZERO
	for poly in Geometry2D.intersect_polygons(a, b):
		at = Vector2.ZERO
		for k in poly.size():
			at += poly[k] / poly.size()
		var s := 0.0
		for k in poly.size():
			s += poly[k].cross(poly[(k + 1) % poly.size()])
		sum += absf(s) * 0.5
	_mid = u * at.x + v * at.y + n * float(p[4])
	return sum


func report(where: String) -> int:
	var keys := found.keys().filter(func(x: String) -> bool: return found[x][0] >= 0.10)
	keys.sort_custom(func(x: String, y: String) -> bool: return found[x][0] > found[y][0])
	for k in keys:
		var f: Array = found[k]
		print("  OVERLAP %6.2f m2 in %3d places  %s  near %s facing %s  %s / %s" % [f[0], f[2], k, str((f[1] as Vector3).snappedf(0.01)), str((f[5] as Vector3).snappedf(0.1)), (f[3] as Color).to_html(false), (f[4] as Color).to_html(false)])
	print("OVERLAPS %-16s %d kinds  (%d surfaces looked at)" % [where, keys.size(), triangles])
	return keys.size()


func _name(n: Node) -> String:
	var s := str(n.name)
	var p := n.get_parent()
	for _k in 2:
		if p:
			s = str(p.name) + "/" + s
			p = p.get_parent()
	return s

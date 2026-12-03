class_name GroundScan
extends RefCounted
## Finds things that are partly under the ground, where they can't be seen properly
## (`--groundscan` goes through the hub and every island, then the races and the school,
## where things lie on floors and only SUNK by more than a rim's height counts):
##   - SUNK   a flat top (a mat, a pad, a step) that the ground covers a part of
##   - LOST   something that is under the ground altogether
##   - GAP    something that touches the ground at one end and hangs in the air at the other
##   - LOW    something that stands deeper in the ground than it was made to
##   - FLOAT  something that hangs over the ground and doesn't touch it
##   - POKE   grass, a bush or a tree growing up through a floor
##   - HID    something to play with, a kitten or a coin that is partly inside something else
## Round things (rocks, snow, bushes) may sit in the ground: that is how they look right.
## To fix one, give it level ground to stand on: see IslandTerrain.make_level.
## Lives under world/ because the game references it and the Android export leaves
## tools/ out.

## A flat top has to be this far above the ground to be seen (and not to shimmer).
const CLEAR := 0.015
const STEP := 0.25
const CELL := 1.0
## The free room round a thing, as columns: [x, z, radius, from, to] in its own space.
const ROOM := {
	"RaceGate": [[-2.9, 0.0, 0.8, 0.2, 3.2], [-1.3, 0.0, 1.2, 0.2, 2.6], [0.0, 0.0, 1.4, 0.2, 2.6], [1.3, 0.0, 1.2, 0.2, 2.6], [2.9, 0.0, 0.8, 0.2, 3.2]],
	"RescueKitten": [[0.0, 0.0, 1.1, 0.2, 1.7]],
	"MorphPad": [[0.0, 0.0, 1.05, 0.2, 2.0]],
	"WingGift": [[0.0, 0.0, 1.05, 0.2, 2.4]],
	"Cannon": [[0.0, 0.0, 1.1, 0.25, 2.2]],
	"Lighthouse": [[0.0, 0.0, 1.7, 0.3, 6.0]],
	"MagicPortal": [[0.0, 0.0, 1.0, 0.3, 2.0]],
	"NpcKitten": [[0.0, 0.0, 0.18, 0.15, 0.5]],
	"FishCoin": [[0.0, 0.0, 0.2, -0.15, 0.2]],
	"GoldenYarn": [[0.0, 0.0, 0.25, -0.2, 0.25]],
}

var terrain: IslandTerrain
var found: Array = []       # [kind, how bad, text]
var looked_at := 0
var _root: Node3D
var _solid: Array = []   # [mesh, box, the way into it, its triangles]
var _spots: Array[Node3D] = []   # what needs the room of ROOM round it
var _others: Array[MeshInstance3D] = []
var _lowest: Dictionary = {}   # thing -> how far its lowest bit is above the ground
var _floors: Dictionary = {}   # cell -> [[a, b, c, name]]


func scan(root: Node3D, ground: IslandTerrain, skip: Callable = Callable()) -> void:
	terrain = ground
	_root = root
	var todo: Array[Node] = [root]
	var plants: Array[MeshInstance3D] = []
	while not todo.is_empty():
		var n: Node = todo.pop_back()
		if n is Kitten and (n as Kitten).is_visible_in_tree():
			_check_paws(n as Kitten)
		# (The yarn in a chest is in there on purpose, and a kitten may go through a bush.)
		# (And Rapunzel sits in her own hair.)
		var fine := n.get_parent() is TreasureChest or n.get_parent() is Rapunzel or (n is NpcKitten and (n as NpcKitten).crowd and ((n as NpcKitten).act != NpcKitten.Act.REST or (n as NpcKitten)._act_t < 1.6))
		if not fine and n.get_script() != null and ROOM.has((n.get_script() as Script).get_global_name()):
			_spots.append(n as Node3D)
		if n == terrain or n is Kitten or n is KittenPlayer or (skip.is_valid() and skip.call(n)):
			continue
		if n is Node3D and not (n as Node3D).visible:
			continue
		todo.append_array(n.get_children(true))
		var mi := n as MeshInstance3D
		if mi == null or mi.mesh == null or mi.mesh.get_surface_count() == 0 or mi.mesh is TextMesh or mi.skin != null or CamFade._see_through(CamFade._material(mi)) \
				or mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			continue
		if mi.name != "Grass":
			_others.append(mi)
		if mi.get_parent() is MeadowDecor:
			plants.append(mi)
		else:
			_look_at(mi)
	for p in plants:
		_look_for_plants(p)
	_look_for_room()
	for t: Node3D in _lowest:
		# (Its own floor is where it was put, so that is where the ground should be.
		# What belongs to the sea, like the dock, is put at the height of the water.)
		var up := t.global_position.y - _ground(t.global_position)
		var what := "%s at %s" % [_name(t), str(t.global_position.snappedf(0.1))]
		if up < -0.08 and up > -3.0 and t.position.y != 0.0:
			found.append(["LOW", -up, "%.2f m too deep: %s" % [-up, what]])
		elif _lowest[t] > 0.1 and _lowest[t] < 1.0:
			found.append(["FLOAT", _lowest[t], "%.2f m over the ground: %s" % [_lowest[t], what]])


## Is anything standing where one of the _spots needs room?
func _look_for_room() -> void:
	var solid: Dictionary = {}
	for s in _spots:
		looked_at += 1
		var why := {}
		for c: Array in ROOM[(s.get_script() as Script).get_global_name()]:
			var at := s.global_transform * Vector3(c[0], 0.0, c[1])
			var r: float = c[2] * s.global_basis.get_scale().x
			var column := AABB(at + Vector3(-r, c[3], -r), Vector3(r * 2.0, float(c[4]) - float(c[3]), r * 2.0))
			for mi in _others:
				if s.is_ancestor_of(mi) or why.has(mi) or not (mi.global_transform * mi.mesh.get_aabb()).intersects(column):
					continue
				if not solid.has(mi):
					var tm := mi.mesh.generate_triangle_mesh()
					solid[mi] = [mi, AABB(), mi.global_transform.affine_inverse(), tm, tm.get_faces() if tm else PackedVector3Array()]
				var q: Array = solid[mi]
				if q[3] != null and (_inside(q, column.get_center()) or _reaches(mi.global_transform, q[4], column, at, r)):
					why[mi] = true
		for mi: MeshInstance3D in why:
			found.append(["HID", _size_of(s), "%s at %s is partly in %s" % [_name(s), str(s.global_position.snappedf(0.1)), _name(mi)]])


## Wholly inside something solid? (In a room there is a floor under it to see.)
func _inside(s: Array, p: Vector3) -> bool:
	if _under(s, p) <= 0.0:
		return false
	var inv: Transform3D = s[2]
	var r: Dictionary = (s[3] as TriangleMesh).intersect_ray(inv * p, (inv.basis * Vector3.DOWN).normalized())
	if r.is_empty():
		return true
	var f := (s[3] as TriangleMesh).get_faces()
	var k := int(r.face_index) * 3
	return ((s[0] as MeshInstance3D).global_basis * (f[k + 2] - f[k]).cross(f[k + 1] - f[k])).y < 0.0


func _size_of(s: Node3D) -> float:
	return float(ROOM[(s.get_script() as Script).get_global_name()][0][2])


func _reaches(xf: Transform3D, faces: PackedVector3Array, column: AABB, at: Vector3, r: float) -> bool:
	for t in range(0, faces.size(), 3):
		var a := xf * faces[t]
		var b := xf * faces[t + 1]
		var c := xf * faces[t + 2]
		if not AABB(a, Vector3.ZERO).expand(b).expand(c).grow(0.001).intersects(column):
			continue
		var n := clampi(ceili(maxf(a.distance_to(b), maxf(b.distance_to(c), a.distance_to(c))) / 0.12), 1, 60)
		for i in n + 1:
			for j in n - i + 1:
				var p := a + (b - a) * (float(i) / n) + (c - a) * (float(j) / n)
				if p.y > column.position.y and p.y < column.end.y and Vector2(p.x - at.x, p.z - at.z).length() < r:
					return true
	return false


## A kitten stands on the ground, not in it.
func _check_paws(k: Kitten) -> void:
	looked_at += 1
	var up := k.global_position.y - _ground(k.global_position)
	if up < -0.05 and up > -3.0:
		found.append(["LOW", -up, "%.2f m too deep: the kitten %s at %s" % [-up, _name(k), str(k.global_position.snappedf(0.1))]])


## The same for a place without a terrain, where things lie on floors.
func scan_floors(root: Node3D) -> void:
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or mi.mesh.get_surface_count() == 0 or mi.mesh is TextMesh or mi.skin != null or not mi.is_visible_in_tree() or CamFade._see_through(CamFade._material(mi)) \
				or mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			continue
		_solid.append([mi, mi.global_transform * mi.mesh.get_aabb(), mi.global_transform.affine_inverse(), mi.mesh.generate_triangle_mesh()])
	for s: Array in _solid:
		if s[3] != null:
			_check_lying(s)


## Something on a floor: is a part of its top inside that floor?
func _check_lying(me: Array) -> void:
	var mi: MeshInstance3D = me[0]
	var box: AABB = me[1]
	var size := maxf(box.size.x, box.size.z)
	# (What stands up, like a post or a hoop, may have its foot in the floor.)
	if size > 12.5 or size < 0.3 or box.size.y > 1.2:
		return
	looked_at += 1
	var near: Array = []
	for s: Array in _solid:
		if s != me and s[3] != null and (s[0] as Node).has_meta("ground") and (s[1] as AABB).size.length() > size and (s[1] as AABB).intersects(box.grow(0.02)):
			near.append(s)
	if near.is_empty():
		return
	var seen := 0.0
	var hidden := 0.0
	var worst := 0.0
	var where := Vector3.ZERO
	var by := ""
	var faces := (me[3] as TriangleMesh).get_faces()
	for t in range(0, faces.size(), 3):
		var a := mi.global_transform * faces[t]
		var ab := mi.global_transform * faces[t + 1] - a
		var ac := mi.global_transform * faces[t + 2] - a
		var cr := ac.cross(ab)
		var area := cr.length() * 0.5
		if area < 0.0004 or cr.y / (area * 2.0) < 0.5:
			continue
		var n := clampi(ceili(sqrt(area * 2.0) / STEP), 1, 12)
		for i in n:
			for j in n - i:
				var p := a + ab * ((i + 0.33) / n) + ac * ((j + 0.33) / n)
				# (Only what would be seen from above if it weren't for the others.)
				if _under(me, p) > 0.0:
					continue
				var deep := 0.0
				for s in near:
					var d := _under(s, p)
					if d > deep and d < 0.6:
						deep = d
						by = _name(s[0])
				if deep > 0.003:
					hidden += area / (n * (n + 1) * 0.5)
					if deep > worst:
						worst = deep
						where = p
				else:
					seen += area / (n * (n + 1) * 0.5)
	if seen > 0.01 and hidden / (seen + hidden) > 0.04 and worst > 0.08:
		found.append(["SUNK", hidden, "%2d%% of it (%.2f m2), up to %.2f m deep: %s at %s, %s big, in %s" % [roundi(100.0 * hidden / (seen + hidden)), hidden, worst, _name(mi), str(where.snappedf(0.1)), str(box.size.snappedf(0.1)), by]])


## How deep inside a thing a point is, straight up to its surface (0 = not in it).
func _under(s: Array, p: Vector3) -> float:
	var inv: Transform3D = s[2]
	var r: Dictionary = (s[3] as TriangleMesh).intersect_ray(inv * (p + Vector3.UP * 0.002), (inv.basis * Vector3.UP).normalized())
	if r.is_empty():
		return 0.0
	var f := (s[3] as TriangleMesh).get_faces()
	var k := int(r.face_index) * 3
	var xf := (s[0] as MeshInstance3D).global_transform
	# (Coming to the inside of a face: we are in it. To the outside: it hangs over us.)
	if (xf.basis * (f[k + 2] - f[k]).cross(f[k + 1] - f[k])).y <= 0.0:
		return 0.0
	return (xf * (r.position as Vector3)).y - p.y


## The whole thing a mesh is a part of.
func _thing(mi: Node3D) -> Node3D:
	var t := mi
	var n: Node = mi
	while n != _root:
		if n is Node3D and n.get_script() != null:
			t = n
		n = n.get_parent()
	return t


## Height of the ground under a place in the world.
func _ground(p: Vector3) -> float:
	var l := terrain.global_transform.affine_inverse() * p
	return (terrain.global_transform * Vector3(l.x, terrain.height_at(l.x, l.z), l.z)).y


func _look_at(mi: MeshInstance3D) -> void:
	var box := mi.global_transform * mi.mesh.get_aabb()
	var low := INF
	for k in 4:
		low = minf(low, box.position.y - _ground(box.position + Vector3(box.size.x * (k & 1), 0, box.size.z * (k >> 1))))
	if low > 1.5 + box.size.length() * 0.3:
		return
	var lowest := INF
	for part: PackedVector3Array in _parts(mi):
		lowest = minf(lowest, _check(mi, part))
	var t := _thing(mi)
	_lowest[t] = minf(_lowest.get(t, INF), lowest)


## The separate shapes a mesh is made of, each as a list of corners (three per triangle).
func _parts(mi: MeshInstance3D) -> Array:
	var out: Array = []
	for s in mi.mesh.get_surface_count():
		var arr := mi.mesh.surface_get_arrays(s)
		if arr.is_empty() or arr[Mesh.ARRAY_VERTEX] == null:
			continue
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(verts.size()))
		var same: Dictionary = {}
		var up := PackedInt32Array()
		up.resize(verts.size())
		for i in verts.size():
			up[i] = same.get_or_add(Vector3i((verts[i] * 2000.0).round()), i)
		for t in range(0, idx.size() - 2, 3):
			var a := _top(up, idx[t])
			for k: int in [1, 2]:
				up[_top(up, idx[t + k])] = a
		var groups: Dictionary = {}
		for t in range(0, idx.size() - 2, 3):
			var g := _top(up, idx[t])
			if not groups.has(g):
				groups[g] = []
			for k in 3:
				(groups[g] as Array).append(mi.global_transform * verts[idx[t + k]])
		for g: Array in groups.values():
			out.append(PackedVector3Array(g))
	return out


func _top(up: PackedInt32Array, i: int) -> int:
	while up[i] != i:
		i = up[i]
	return i


## Looks for what is wrong with one shape; gives how far its lowest bit is above the ground.
func _check(mi: MeshInstance3D, part: PackedVector3Array) -> float:
	looked_at += 1
	var box := AABB(part[0], Vector3.ZERO)
	var low := INF
	var high := -INF
	for v in part:
		box = box.expand(v)
		var g := v.y - _ground(v)
		low = minf(low, g)
		high = maxf(high, g)
	if low > 0.3:
		return low
	# (The roots of a tree or a tower end in the ground; so does a floating island's rock.)
	var rooted := mi.get_parent() is BuiltLandmark or mi.get_parent() is FloatingBase or mi.get_parent() is GiantOak
	var what := "%s at %s, %s big" % [_name(mi), str(box.get_center().snappedf(0.1)), str(box.size.snappedf(0.01))]
	if high < 0.0:
		if box.size.y > 0.01 and not rooted:
			found.append(["LOST", box.size.length(), what])
		return low
	if rooted:
		return low
	# The flat tops: how much of each is under the ground?
	var seen := 0.0
	var hidden := 0.0
	var worst := 0.0
	for t in range(0, part.size(), 3):
		var a := part[t]
		var b := part[t + 1]
		var c := part[t + 2]
		var cr := (c - a).cross(b - a)
		var area := cr.length() * 0.5
		if area < 0.0004 or cr.y / (area * 2.0) < 0.97:
			continue
		_add_floor(a, b, c, mi)
		var n := clampi(ceili(sqrt(area * 2.0) / STEP), 2, 24)
		for i in n:
			for j in n - i:
				var p := a + (b - a) * ((i + 0.33) / n) + (c - a) * ((j + 0.33) / n)
				var g := p.y - _ground(p)
				var bit := area / (n * (n + 1) * 0.5)
				if g < CLEAR:
					hidden += bit
					worst = maxf(worst, CLEAR - g)
				else:
					seen += bit
	if hidden > 0.004 and seen > 0.004:
		found.append(["SUNK", hidden, "%2d%% of it (%.2f m2), up to %.2f m deep: %s" % [roundi(100.0 * hidden / (seen + hidden)), hidden, worst, what]])
	# Its underside: in the air at one end?
	# (Under water nobody sees that.)
	var lo := INF
	var hi := -INF
	for v in part:
		if v.y < box.position.y + 0.03:
			var g := v.y - _ground(v)
			lo = minf(lo, g)
			hi = maxf(hi, g)
	if lo < 0.02 and hi > 0.08 and box.position.y > -0.4:
		found.append(["GAP", hi, "%.2f m in the air at one end, %.2f m deep at the other: %s" % [hi, -lo, what]])
	return low


func _add_floor(a: Vector3, b: Vector3, c: Vector3, mi: MeshInstance3D) -> void:
	var lo := a.min(b).min(c) / CELL
	var hi := a.max(b).max(c) / CELL
	for x in range(floori(lo.x), floori(hi.x) + 1):
		for z in range(floori(lo.z), floori(hi.z) + 1):
			var key := Vector2i(x, z)
			if not _floors.has(key):
				_floors[key] = []
			(_floors[key] as Array).append([a, b, c, mi])


func _look_for_plants(mi: MeshInstance3D) -> void:
	var hit: Dictionary = {}
	for part: PackedVector3Array in _parts(mi):
		var f := _floor_it_goes_through(part)
		if f.is_empty():
			continue
		var key := _name(f[0])
		if not hit.has(key):
			hit[key] = [0, f[1]]
		hit[key][0] += 1
	for key: String in hit:
		found.append(["POKE", float(hit[key][0]), "%d %s through %s, one at %s" % [hit[key][0], "plants" if mi.name == "Grass" else "bushes or trees", key, str((hit[key][1] as Vector3).snappedf(0.1))]])


## [the floor's mesh, where], or nothing.
func _floor_it_goes_through(part: PackedVector3Array) -> Array:
	for v in part:
		var list: Array = _floors.get(Vector2i(floori(v.x / CELL), floori(v.z / CELL)), [])
		if list.is_empty():
			continue
		var g := _ground(v)
		if v.y > g + 0.8:
			continue
		for f: Array in list:
			var uv := Geometry3D.get_triangle_barycentric_coords(Vector3(v.x, 0, v.z), _flat(f[0]), _flat(f[1]), _flat(f[2]))
			if uv.x < 0.0 or uv.y < 0.0 or uv.z < 0.0:
				continue
			var y: float = uv.x * (f[0] as Vector3).y + uv.y * (f[1] as Vector3).y + uv.z * (f[2] as Vector3).y
			if y > g and v.y > y + 0.01:
				return [f[3], v]
	return []


func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z)


func report(where: String) -> int:
	found.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0] if x[0] != y[0] else x[1] > y[1])
	for f in found:
		print("  %s  %s" % [f[0], f[2]])
	print("GROUND %-16s %d things  (%d looked at)" % [where, found.size(), looked_at])
	return found.size()


func _name(n: Node) -> String:
	var s := str(n.name)
	var p := n.get_parent()
	for _k in 3:
		if p:
			s = str(p.name) + "/" + s
			p = p.get_parent()
	return s

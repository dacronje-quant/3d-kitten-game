class_name CritterPlaces
extends RefCounted
## Helpers for putting critters where CritterSpots says (Island does the islands, the
## hub does Home Meadow and the sea).

## Platforms that stand still and are safe to sit on (no lasers, spikes or moving leaves).
const STILL := [ClimbPlatform.Style.PAD, ClimbPlatform.Style.STUMP, ClimbPlatform.Style.BRANCH,
	ClimbPlatform.Style.MUSHROOM, ClimbPlatform.Style.CHECKPOINT, ClimbPlatform.Style.DECK,
	ClimbPlatform.Style.ROCK, ClimbPlatform.Style.CRATE, ClimbPlatform.Style.BARREL]


## The still platforms of these climbs, lowest first.
static func platforms(climbs: Array) -> Array[ClimbPlatform]:
	var out: Array[ClimbPlatform] = []
	for climb: Node in climbs:
		for s in climb.get_children():
			var pl := s as ClimbPlatform
			if pl and pl.is_inside_tree() and STILL.has(pl.style):
				out.append(pl)
	out.sort_custom(func(a: ClimbPlatform, b: ClimbPlatform) -> bool: return a.global_position.y < b.global_position.y)
	return out


## A perch `frac` of the way up (the nearest one nobody sits on yet), in world space:
## near the outer edge, looking out. Null if there are none.
static func perch(plats: Array[ClimbPlatform], frac: float, used: Array, k := 0) -> Variant:
	if plats.is_empty():
		return null
	var i := clampi(roundi(frac * float(plats.size() - 1)), 0, plats.size() - 1)
	var pick := plats[i]
	for step in plats.size():
		var found := false
		for j: int in [i + step, i - step]:
			if j >= 0 and j < plats.size() and not used.has(plats[j]):
				pick = plats[j]
				found = true
				break
		if found:
			break
	used.append(pick)
	var g := pick.global_transform
	var out := -(g.basis * pick.to_axis)
	out.y = 0.0
	out = out.normalized() if out.length() > 0.01 else Vector3.BACK
	var at := g.origin + out * pick.radius * 0.55
	if pick.style == ClimbPlatform.Style.DECK:
		# A ring round a trunk: somewhere along it.
		var a := 0.7 + float(k) * 1.9
		out = Vector3(cos(a), 0.0, sin(a))
		at = g.origin + out * (pick.inner_radius + pick.radius) * 0.5
	return Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)), at)


## The first solid thing straight down from `at` (else `at` itself).
static func snap_down(world: World3D, at: Vector3, depth := 14.0) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(at, at + Vector3.DOWN * depth, Layers.WORLD | Layers.PLATFORM | Layers.HIGH)
	var hit := world.direct_space_state.intersect_ray(q)
	return hit.position if not hit.is_empty() else at


## A new critter, ready to add (its spot's swim, sink and perch set).
static func make(id: String, xf: Transform3D, model: Node3D, perched: bool) -> Critter:
	var s := CritterSpots.spot(id)
	var c := Critter.new()
	c.name = "Critter_" + id
	c.critter_id = id
	c.model = model
	c.transform = xf
	c.perched = perched
	c.swim_radius = float(s.get("swim", 0.0))
	c.sink = float(CritterSpots.SINK.get(id, 0.0))
	return c


## The quest tokens of a legendary, one per spot (positions are filled in by the caller).
static func make_token(id: String, k: int) -> CritterToken:
	var q := CritterSpots.quest(id)
	var t := CritterToken.new()
	t.name = "Token_%s_%d" % [id, k]
	t.critter_id = id
	t.index = k
	t.look = str(q.get("look", "shell"))
	t.when = str(q.get("when", ""))
	return t


## Something a critter sits on that the island doesn't have: [node, how high it lifts it].
static func prop(kind: String) -> Array:
	var mk := MeshKit.new()
	var lift := 0.0
	match kind:
		"flower":
			mk.cylinder(Transform3D(Basis.IDENTITY, Vector3.ZERO), 0.035, 0.03, 0.5, 6, Color(0.36, 0.7, 0.32))
			for k in 2:
				var a := 0.6 + PI * k
				mk.sphere(Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3(1.0, 0.2, 0.45)), Vector3(cos(a) * 0.12, 0.18 + 0.08 * k, -sin(a) * 0.12)), 0.14, Color(0.42, 0.76, 0.36), 3, 8)
			for k in 6:
				var a := TAU * k / 6.0
				mk.sphere(Transform3D(Basis(Vector3.UP, -a) * Basis.from_scale(Vector3(1.0, 0.25, 0.6)), Vector3(cos(a) * 0.17, 0.52, sin(a) * 0.17)), 0.15, Color(1.0, 0.86, 0.36) if k % 2 else Color(1.0, 0.78, 0.3), 3, 8)
			mk.sphere(Transform3D(Basis.from_scale(Vector3(1.0, 0.45, 1.0)), Vector3(0, 0.54, 0)), 0.11, Color(0.86, 0.5, 0.22), 3, 8)
			lift = 0.58
		"rock":
			mk.sphere(Transform3D(Basis.from_scale(Vector3(1.0, 0.7, 0.9)), Vector3(0, -0.6, 0)), 1.5, Color(0.56, 0.54, 0.56), 5, 10, 0.18, 3.0)
			mk.sphere(Transform3D(Basis.from_scale(Vector3(1.0, 0.25, 1.0)), Vector3(0.1, 0.42, 0)), 0.8, Color(0.96, 0.96, 0.92), 3, 8, 0.2, 5.0)
			lift = 0.5
		"mound":
			mk.dome(Transform3D(Basis.IDENTITY, Vector3.ZERO), 0.75, 0.28, Color(0.96, 0.86, 0.62), 4, 12)
			for k in 4:
				var a := TAU * k / 4.0 + 0.3
				mk.sphere(Transform3D(Basis.from_scale(Vector3(1.0, 0.5, 1.0)), Vector3(cos(a) * 0.5, 0.12, sin(a) * 0.5)), 0.07, Color(1.0, 0.98, 0.92), 3, 6)
			lift = 0.22
	var mi := MeshInstance3D.new()
	mi.name = "Prop"
	mi.mesh = mk.commit()
	mi.material_override = CritterKit.material()
	mi.visibility_range_end = 70.0
	return [mi, lift]

@tool
class_name Island
extends Node3D
## The root of one island scene (Beach Bay, Mushroom Forest...). The hub
## streams it in when she swims or flies close and frees it again far away.
##
## It marks the island as visited (so cannons can fly back to it), tells the
## HUD which island's yarn to count, unlocks the island's reward when its
## chest opens, and for floating islands (Sky Castle) catches falls.

@export var island_id := "beach_bay"
@export var title := "Beach Bay"
## Save flag set when the island's treasure chest opens (an ability or a ride).
@export var reward_flag := ""
## Rough size, for "she's on this island".
@export var radius := 40.0
## Floating island: falling this far below its ground respawns her.
@export var floating := false
## Local height of the ground (floating islands sit high up).
@export var ground_y := 0.0
@export var void_depth := 14.0

## The streamer is bringing it in bit by bit (see `prepare` and `come_in`).
var staged := false
var _on := false
var _owns_void := false
var _reef: Node3D
var _planned := false
var _gate_at := Transform3D.IDENTITY
var _rescue_at := Vector3.ZERO
var _foot := Vector3.INF          # where Rapunzel's hair lies, if she lives here
var _taken: Array[Vector3] = []   # what stands on the ground: x, z and the room it takes
var _critter_models: Dictionary = {}   # id -> model, built on the worker thread
var _on_climbs: Array = []             # [critter or token, its spot]: moved when a climb re-rolls
var _perches_used: Array = []
## The most of one frame that arriving may take.
const FRAME_USEC := 3000

## Each island's chest gives its signature item the first time (then random
## ones), so climbing a themed landmark pays off with that island's flex.
const SIGNATURE := {
	"beach_bay": "sun_hat_sunny", "mushroom_forest": "flower_crown_mint", "candy_clouds": "coat_candy",
	"snowy_peaks": "coat_snowflake", "wizards_tower": "wizard_hat_lavender", "fairy_ballet": "fairy_wings_bubblegum",
	"jungle_forest": "flower_crown_sunny", "sky_castle": "crown_golden",
}
## The ability each island's chest teaches (shown as a toast when won).
const ABILITY_NAMES := {"ability_flutter": "Fairy Flutter", "ability_dash": "Pounce Dash", "ability_glide": "Leaf Glide"}
## How to use it, under its name on the toast.
const ABILITY_HOW := {"ability_flutter": "jump again in the air", "ability_dash": "tap the paw button", "ability_glide": "jump, then tap again"}


func _enter_tree() -> void:
	_plan_ground()


func _ready() -> void:
	if not Engine.is_editor_hint() and not staged:
		_set_up()


# ---------------------------------------------------------------------------
# Where things stand
# ---------------------------------------------------------------------------

## Picks the places for the race gate and the lost kitten, and levels the ground under them
## and under whatever else stands on it. The ground itself is built after this.
func _plan_ground() -> void:
	var terrain := get_node_or_null("Terrain") as IslandTerrain
	if _planned or terrain == null:
		return
	_planned = true
	terrain.set_up_noise()
	_list_taken()
	for r in find_children("*", "Rapunzel", true, false):
		# (Her hair lies on the ground at the foot of her tower.)
		var nook := ((r as Node3D).get_parent() as Node3D).transform * (r as Node3D).transform
		_foot = nook * Rapunzel.COIL
		for d in find_children("*", "MeadowDecor", true, false):
			var front := nook * (Rapunzel.COIL + Vector3(0.0, 0.0, 6.5))
			(d as MeadowDecor).open_view.append(Vector3(front.x, front.z, 7.5))
		_make_level(terrain, _foot, Rapunzel.GROUND_RADIUS)
		_taken.append(Vector3(_foot.x, _foot.z, Rapunzel.GROUND_RADIUS))
	for c in get_children():
		if c is Lighthouse:
			_make_level(terrain, (c as Node3D).position, Lighthouse.GROUND_RADIUS)
		elif c is Cannon:
			_make_level(terrain, (c as Node3D).position, Cannon.GROUND_RADIUS)
		elif c is Slide and (c as Slide).tower:
			_make_level(terrain, (c as Slide).transform * (c as Slide).steps_foot(), Slide.GROUND_RADIUS)
	if RaceDefs.has_course(island_id):
		_gate_at = _find_gate_spot(terrain)
		_make_level(terrain, _gate_at.origin, RaceGate.GROUND_RADIUS)
		_taken.append(Vector3(_gate_at.origin.x, _gate_at.origin.z, RaceGate.GROUND_RADIUS + 1.0))
	if RescueKitten.CATALOG.has(island_id):
		_rescue_at = _find_rescue_spot(terrain)
		_make_level(terrain, _rescue_at, RescueKitten.GROUND_RADIUS)


## (Nothing has built itself yet, so this goes by what kind of thing it is.)
func _list_taken() -> void:
	for c in get_children():
		var n := c as Node3D
		if n == null or n is IslandTerrain or n is MeadowDecor or n is FloatingBase or n is KittenCrowd or n == landing():
			continue
		if n is Slide:
			for p: Vector3 in (n as Slide).whole_path():
				var q := n.transform * p
				if q.y < ground_y + 6.0:
					_taken.append(Vector3(q.x, q.z, 1.2))
			if (n as Slide).tower:
				_taken.append(Vector3(n.position.x, n.position.z, 2.0))
			continue
		var climb := n.get_node_or_null("ClimbPath")
		if climb:
			# A tower: its first steps stand on the ground round it.
			if n.position.x != 0.0 or n.position.z != 0.0:
				_taken.append(Vector3(n.position.x, n.position.z, 3.0))
			for s in climb.get_children():
				if s is ClimbPlatform and (s as Node3D).position.y < 3.0:
					var q := n.transform * (climb as Node3D).transform * (s as Node3D).position
					_taken.append(Vector3(q.x, q.z, 1.3))
			continue
		var r := 1.2
		if n is SwingSet or n is Roundabout or n is DanceStage:
			r = 3.2
		elif n is Trampoline or n is Campfire:
			r = 2.5
		elif n is Lighthouse or n is Cannon:
			r = 2.2
		elif n is MagicPortal:
			r = 1.8
		_taken.append(Vector3(n.position.x, n.position.z, r))


## How far something that needs `room` metres round it would stand in something else.
func _crowded(at: Vector2, room: float) -> float:
	var most := 0.0
	for t in _taken:
		most = maxf(most, t.z + room - at.distance_to(Vector2(t.x, t.y)))
	return most


func _make_level(terrain: IslandTerrain, at: Vector3, ground_radius: float) -> void:
	terrain.make_level(at.x - terrain.position.x, at.z - terrain.position.z, ground_radius)


# ---------------------------------------------------------------------------
# Arriving without freezing the game
# ---------------------------------------------------------------------------

## Builds everything big (ground, landmark, trees, reef, kittens) on a worker thread.
## Call it on an island that isn't in the tree yet, and wait for it.
func prepare() -> void:
	# (What they all share has to be there before the thread starts.)
	MeshKit.shy_material()
	MeshKit.foliage_material()
	SeaLife.ensure_shared_assets()
	staged = true
	_plan_ground()
	var terrain := get_node_or_null("Terrain") as IslandTerrain
	var parts: Array[Node] = []
	if terrain:
		parts.append(terrain)
	var breeds: Array[KittenBreed] = []
	for n in find_children("*", "Node3D", true, false):
		if n is BuiltLandmark or n is MeadowDecor or n is Rapunzel or n is KittycornGarden:
			parts.append(n)
		elif n is NpcKitten:
			breeds.append((n as NpcKitten).breed)
	if RescueKitten.CATALOG.has(island_id):
		breeds.append(load("res://kittens/breeds/%s.tres" % str(RescueKitten.CATALOG[island_id].breed)) as KittenBreed)
	if RaceDefs.has_course(island_id):
		breeds.append_array(RaceGate.warmup_breeds(island_id))
	var cats := {}
	var reef: Array = [null]
	CritterKit.material()
	var critter_ids := CritterSpots.ids_on(island_id)
	var critters := {}
	var work := func() -> void:
		for n in parts:
			n.call("build")
			n.set("prebuilt", true)
		for id in critter_ids:
			critters[id] = CritterModels.build(id)
		if terrain and not floating:
			reef[0] = SeaLife.build_island_reef(self, terrain)
		for b in breeds:
			if b and not cats.has(b.geometry_hash()):
				cats[b.geometry_hash()] = KittenBuilder.new(b).build()
	await Background.run(work, "island " + island_id)
	_reef = reef[0]
	_critter_models = critters
	for h: int in cats:
		Kitten.keep_build(h, cats[h])


## Joins the tree under `parent`, out of sight and a few pieces a frame, for as long as
## the streamer still wants it (she may have turned round). True once it is all there.
func come_in(parent: Node, streamer: IslandStreamer) -> bool:
	# Every piece comes in on its own, and so does every step of a climb.
	var pieces: Array = []
	for c in get_children():
		pieces.append([self, c])
		for p in c.find_children("*", "ClimbPath", true, false):
			if (p as ClimbPath).regenerate_on_load:
				# It's about to make itself a new climb: don't build the old one first.
				(p as ClimbPath).clear()
				continue
			for s in p.get_children():
				pieces.append([p, s])
	for e in pieces:
		(e[1] as Node).owner = null
		(e[0] as Node).remove_child(e[1])
	visible = false
	parent.add_child(self)
	var until := 0
	for k in pieces.size():
		if Time.get_ticks_usec() > until:
			if not await streamer.next_turn(self):
				for j in range(k, pieces.size()):
					(pieces[j][1] as Node).free()
				return false
			until = Time.get_ticks_usec() + FRAME_USEC
		# (Its owner, which saved coins and chests are known by, has to be back in time for
		# its _ready, but can't be set before it has a parent.)
		var n := pieces[k][1] as Node
		n.tree_entered.connect(func() -> void: n.owner = self, CONNECT_ONE_SHOT)
		(pieces[k][0] as Node).add_child(n)
	if not await streamer.next_turn(self):
		return false
	await _set_up()
	return await streamer.next_turn(self)


## Where she lands if the island stands at `at`, worked out without it being there.
func landing_at(at: Transform3D) -> Transform3D:
	var l := landing()
	if l == null:
		return at * transform
	var t := l.transform
	var terrain := get_node_or_null("Terrain") as IslandTerrain
	if terrain:
		_plan_ground()
		t.origin.y = _ground(terrain, t.origin) + 0.1
	return at * transform * t


## (When it comes in bit by bit, this takes a few frames.)
func _set_up() -> void:
	var land := landing()
	var terrain := get_node_or_null("Terrain") as IslandTerrain
	if terrain:
		if land:
			land.position.y = _ground(terrain, land.position) + 0.1
		# Props marked "snap" stand on the ground wherever the terrain put it.
		for c in get_children():
			if c is Node3D and c.get_meta("snap", false):
				(c as Node3D).position.y = _ground(terrain, (c as Node3D).position)
	for climb in find_children("*", "ClimbPath", true, false):
		_bind_climb(climb as ClimbPath)
		# Re-rolling climbs (Wizard's Tower) build a fresh chest after this.
		(climb as ClimbPath).generated.connect(_bind_climb.bind(climb))
	# The other kittens don't sit down in the lost one's hiding place or in the race gate.
	for c in get_children():
		if c is KittenCrowd:
			(c as KittenCrowd).avoid.append(Vector3(_rescue_at.x, _rescue_at.z, 2.0))
			(c as KittenCrowd).avoid.append(Vector3(_gate_at.origin.x, _gate_at.origin.z, 4.0))
			if _foot != Vector3.INF:
				(c as KittenCrowd).avoid.append(Vector3(_foot.x, _foot.z, Rapunzel.GROUND_RADIUS + 0.5))
	if staged:
		await get_tree().process_frame
	_spawn_rescue_kitten(terrain)
	if staged:
		await get_tree().process_frame
	_spawn_critters(terrain)
	if staged:
		await get_tree().process_frame
	var gate := _spawn_race_gate(terrain)
	if gate and staged:
		await gate.built
	var atmo := BiomeAtmosphere.new()
	atmo.name = "BiomeAtmosphere"
	atmo.island_id = island_id
	atmo.active_radius = radius * 1.25
	atmo.position.y = ground_y
	add_child(atmo)
	if not floating and terrain and _reef == null:
		SeaLife.build_island_reef(self, terrain)
	if staged:
		await get_tree().process_frame
	var fade := CamFade.new()
	fade.name = "CamFade"
	add_child(fade)
	fade.watch_world(self)
	for climb in find_children("*", "ClimbPath", true, false):
		if (climb as ClimbPath).regenerate_on_load:
			(climb as ClimbPath).generated.connect(fade.watch_world.call_deferred.bind(self))


func _spawn_rescue_kitten(terrain: IslandTerrain) -> void:
	if terrain == null or not RescueKitten.CATALOG.has(island_id):
		return
	var r := RescueKitten.make_for_island(island_id)
	if r == null:
		return
	r.position = Vector3(_rescue_at.x, _ground(terrain, _rescue_at), _rescue_at.z)
	add_child(r)


func _spawn_race_gate(terrain: IslandTerrain) -> RaceGate:
	if terrain == null or not RaceDefs.has_course(island_id):
		return null
	var gate := RaceGate.new()
	gate.name = "RaceGate"
	gate.course_id = island_id
	gate.gradual = staged
	gate.transform = _gate_at
	gate.position.y = _ground(terrain, _gate_at.origin)
	add_child(gate)
	return gate


# ---------------------------------------------------------------------------
# Hidden critters (see CritterSpots and Critter)
# ---------------------------------------------------------------------------

func _spawn_critters(terrain: IslandTerrain) -> void:
	var ids := CritterSpots.ids_on(island_id)
	if terrain == null or ids.is_empty():
		return
	var root := Node3D.new()
	root.name = "Critters"
	add_child(root)
	_perches_used.clear()
	_on_climbs.clear()
	for id in ids:
		var spec := str(CritterSpots.spot(id).get("at", ""))
		var size := float(CritterCatalog.by_id(id).get("size", 0.5))
		var at := _critter_spot(spec, terrain, size)
		var c := CritterPlaces.make(id, at[0], _critter_models.get(id), at[1])
		c.perch_on = at[2] if at.size() > 2 else null
		root.add_child(c)
		if spec.begins_with("climb") or spec.begins_with("pillar"):
			_on_climbs.append([c, spec])
		var tokens: Array = CritterSpots.quest(id).get("tokens", [])
		for k in tokens.size():
			var t := CritterPlaces.make_token(id, k)
			var tat := _critter_spot(str(tokens[k]), terrain, 0.6, k)
			t.transform = tat[0]
			t.perch_on = tat[2] if tat.size() > 2 else null
			root.add_child(t)
			if str(tokens[k]).begins_with("climb") or str(tokens[k]).begins_with("pillar"):
				_on_climbs.append([t, str(tokens[k])])
	_critter_models.clear()
	# A climb that's new every visit (Wizard's Tower) takes its perchers along.
	for climb in find_children("*", "ClimbPath", true, false):
		if (climb as ClimbPath).regenerate_on_load:
			(climb as ClimbPath).generated.connect(_move_climbers.bind(terrain))


func _move_climbers(terrain: IslandTerrain) -> void:
	_perches_used.clear()
	var k := 0
	for e: Array in _on_climbs:
		var n := e[0] as Node3D
		if not is_instance_valid(n):
			continue
		var at := _critter_spot(str(e[1]), terrain, 0.6, k)
		var plat: ClimbPlatform = at[2] if at.size() > 2 else null
		if n is Critter:
			(n as Critter).move_to(at[0])
			(n as Critter).perch_on = plat
		else:
			n.transform = at[0]
			(n as CritterToken).perch_on = plat
		k += 1


## Where a critter (or quest token) goes on this island, as [transform, up on a climb,
## (the platform it's on)].
func _critter_spot(spec: String, terrain: IslandTerrain, size: float, k := 0) -> Array:
	var p := spec.split(":")
	var room := 0.6 + size * 0.4
	var land := landing()
	var land_xz := Vector2(land.position.x, land.position.z) if land else Vector2.ZERO
	var at := Vector3.ZERO
	var look := Vector3.ZERO   # what it faces (island-local), or zero: out from the middle
	match p[0]:
		"climb", "pillar":
			var climbs: Array = []
			for climb in find_children("*", "ClimbPath", true, false):
				var main := climb == main_climb()
				if main == (p[0] == "climb"):
					climbs.append(climb)
			var perch: Variant = CritterPlaces.perch(CritterPlaces.platforms(climbs), float(p[1]), _perches_used, k)
			if perch != null:
				var g := perch as Transform3D
				# (perch() notes the platform it chose last in _perches_used.)
				return [Transform3D(global_transform.basis.inverse() * g.basis, to_local(g.origin)), true, _perches_used[-1]]
			# No climb (yet): somewhere on the ground instead.
			return _critter_spot("ground:%d:0.5" % (absi(hash(spec)) % 360), terrain, size, k)
		"near":
			var n := _first_of(p[1])
			if n == null:
				return _critter_spot("ground:%d:0.45" % (absi(hash(spec)) % 360), terrain, size, k)
			var foot := 3.4 if p[1] in ["SwingSet", "Roundabout", "DanceStage"] else 2.6
			var np := Vector2(n.position.x, n.position.z)
			var base := atan2(-np.y, -np.x)
			var tries: Array[Vector2] = []
			for dd: float in [0.0, 1.2, 2.4]:
				for da: float in [0.0, 35.0, -35.0, 70.0, -70.0, 105.0, -105.0, 140.0, -140.0, 180.0]:
					tries.append(np + Vector2.from_angle(base + deg_to_rad(da + float(k) * 25.0)) * (foot + 1.2 + room + dd))
			at = _flattest(terrain, tries, room, 4.0, 0.5, tries[0])
			look = n.position
		"shore", "water":
			var dir := Vector2.from_angle(deg_to_rad(float(p[1])))
			var last := dir * radius * 0.3
			var r := radius * 0.3
			while r < radius * 1.6:
				var q := dir * r
				if _ground(terrain, Vector3(q.x, 0.0, q.y)) < ground_y + 0.25:
					break
				last = q
				r += 0.75
			if p[0] == "shore":
				var q := last - dir * (0.8 + room)
				at = Vector3(q.x, 0.0, q.y)
				look = Vector3(q.x + dir.x * 5.0, 0.0, q.y + dir.y * 5.0)
			else:
				var q := last + dir * (3.0 + room)
				at = to_local(to_global(Vector3(q.x, 0.0, q.y)) * Vector3(1, 0, 1) + Vector3.UP * Dolphin.SEA_Y)
				look = Vector3(last.x, 0.0, last.y)
				_taken.append(Vector3(at.x, at.z, room))
				return [_facing(at, look), false]
		"landing":
			var side := land.basis.x if land else Vector3.RIGHT
			var fwd := land.basis.z if land else Vector3.BACK
			var tries: Array[Vector2] = []
			for s: float in [3.2, -3.2, 4.5, -4.5, 6.0]:
				var q := (land.position if land else Vector3.ZERO) + side * s + fwd * 2.0
				tries.append(Vector2(q.x, q.z))
			at = _flattest(terrain, tries, room, 0.0, 0.5, tries[0])
			look = land.position if land else Vector3.ZERO
		"sky":
			var top := ground_y + 24.0
			var plats := CritterPlaces.platforms([main_climb()] if main_climb() else [])
			if not plats.is_empty():
				top = to_local(plats[-1].global_position).y + 4.0
			return [Transform3D(Basis.IDENTITY, Vector3(0.0, top, 0.0)), false]
		_:
			# "ground:A:F"
			var base := deg_to_rad(float(p[1]) if p.size() > 1 else 0.0)
			var frac := float(p[2]) if p.size() > 2 else 0.5
			var tries: Array[Vector2] = []
			for df: float in [0.0, -0.06, 0.06, -0.12, 0.12]:
				for da: float in [0.0, 8.0, -8.0, 16.0, -16.0, 26.0, -26.0, 38.0, -38.0]:
					tries.append(Vector2.from_angle(base + deg_to_rad(da)) * clampf(radius * (frac + df), 6.0, radius * 0.8))
			at = _flattest(terrain, tries, room, 5.0, 0.5, Vector2.from_angle(base) * radius * frac)
			look = Vector3(land_xz.x, 0.0, land_xz.y)
	at.y = _ground(terrain, at)
	_taken.append(Vector3(at.x, at.z, room))
	return [_facing(at, look), false]


## Standing at `at`, looking towards `look` (island-local).
func _facing(at: Vector3, look: Vector3) -> Transform3D:
	var d := look - at
	d.y = 0.0
	if d.length() < 0.1:
		d = Vector3(at.x, 0.0, at.z)
	return Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)), at)


## The first thing on the island (straight under it) of this script class.
func _first_of(cls: String) -> Node3D:
	for c in get_children():
		var s := c.get_script() as Script
		if s and s.get_global_name() == cls:
			return c as Node3D
	return null


func _find_rescue_spot(terrain: IslandTerrain) -> Vector3:
	var info: Dictionary = RescueKitten.CATALOG[island_id]
	var base := deg_to_rad(float(info.angle))
	var frac := float(info.frac)
	var tries: Array[Vector2] = []
	for df: float in [0.0, -0.08, 0.06, -0.14]:
		for da: float in [0.0, 9.0, -9.0, 18.0, -18.0, 27.0, -27.0, 36.0, -36.0, 54.0, -54.0]:
			tries.append(Vector2.from_angle(base + deg_to_rad(da)) * clampf(radius * (frac + df), 11.5, radius * 0.78))
	return _flattest(terrain, tries, RescueKitten.GROUND_RADIUS, 8.0, 0.45, Vector2.from_angle(base) * maxf(11.5, radius * frac))


func _find_gate_spot(terrain: IslandTerrain) -> Transform3D:
	var c := RaceDefs.get_course(island_id)
	var land := landing()
	var base := deg_to_rad(float(c.get("gate_ang", -18.0)))
	if land:
		base += atan2(land.position.z, land.position.x)
	var frac := float(c.get("gate_frac", 0.66))
	var tries: Array[Vector2] = []
	for df: float in [0.0, -0.05, 0.05, -0.10]:
		for da: float in [0.0, -4.0, 4.0, -8.0, 8.0, -14.0, 14.0]:
			tries.append(Vector2.from_angle(base + deg_to_rad(da)) * clampf(radius * (frac + df), 11.5, radius * 0.78))
	var at := _flattest(terrain, tries, 3.3, 7.0, 0.42, Vector2.from_angle(base) * maxf(12.0, radius * frac))
	# It looks out to where she lands.
	var turn := atan2(land.position.x - at.x, land.position.z - at.z) if land else 0.0
	return Transform3D(Basis(Vector3.UP, turn), at)


## The first of `tries` that is flat enough and has `room` metres round it, or else the
## best of them; `off_landing` metres from where she lands.
func _flattest(terrain: IslandTerrain, tries: Array[Vector2], room: float, off_landing: float, flat_enough: float, otherwise: Vector2) -> Vector3:
	var land := landing()
	var best := otherwise
	var least := INF
	for q in tries:
		if land and q.distance_to(Vector2(land.position.x, land.position.z)) < off_landing:
			continue
		if _ground(terrain, Vector3(q.x, 0.0, q.y)) < ground_y + 0.35:
			continue
		var slope := 0.0
		for d: Vector2 in [Vector2.RIGHT, Vector2.DOWN]:
			slope = maxf(slope, absf(_ground(terrain, Vector3(q.x + d.x, 0.0, q.y + d.y)) - _ground(terrain, Vector3(q.x - d.x, 0.0, q.y - d.y))) * 0.5)
		var crowded := _crowded(q, room)
		if slope + crowded * 10.0 < least:
			least = slope + crowded * 10.0
			best = q
		if slope <= flat_enough and crowded <= 0.0:
			break
	return Vector3(best.x, 0.0, best.y)


func _bind_climb(climb: ClimbPath) -> void:
	var sig: String = SIGNATURE.get(island_id, "") if climb == main_climb() else ""
	var chest := climb.chest()
	if chest:
		chest.signature = sig
		if not chest.opened.is_connected(_on_chest_opened):
			chest.opened.connect(_on_chest_opened)
	var trio := climb.trio()
	if trio:
		trio.signature = sig
		if not trio.opened.is_connected(_on_chest_opened):
			trio.opened.connect(_on_chest_opened)


func _ground(terrain: IslandTerrain, p: Vector3) -> float:
	return terrain.position.y + terrain.height_at(p.x - terrain.position.x, p.z - terrain.position.z)


## Where dolphins and cannons drop her off (faces inland).
func landing() -> Node3D:
	return get_node_or_null("Landing") as Node3D


func landing_transform() -> Transform3D:
	var l := landing()
	return l.global_transform if l else global_transform


func main_climb() -> ClimbPath:
	for climb in find_children("*", "ClimbPath", true, false):
		if (climb as ClimbPath).reward != 1:
			return climb
	return null


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or RaceArena.active != null:
		return
	var p := get_tree().get_first_node_in_group("player") as KittenPlayer
	if p == null:
		return
	var d := Vector2(p.global_position.x - global_position.x, p.global_position.z - global_position.z).length()
	var gy := global_position.y + ground_y
	var on := d < radius * 1.25 and p.global_position.y > gy - 30.0
	if on and not _on:
		Game.current_island = island_id
		if not Game.has_flag("visited_" + island_id):
			Game.set_flag("visited_" + island_id)
	elif not on and _on and Game.current_island == island_id:
		Game.current_island = "sea"
	_on = on
	if floating:
		# Keep catching falls a little way past the rim too (jumping off the
		# edge), but never during a ride (cannon arcs pass below it).
		var near := d < radius * 2.0 and p.global_position.y > gy - void_depth - 20.0
		if (on or near) and p.activity == null:
			p.void_level = gy - void_depth
			_owns_void = true
		elif _owns_void:
			p.void_level = -INF
			_owns_void = false


func _notification(what: int) -> void:
	# A cancelled arrival may never enter the tree, so _exit_tree can miss it.
	if what == NOTIFICATION_PREDELETE and not _critter_models.is_empty():
		CritterModels.free_unplaced(_critter_models)


func _exit_tree() -> void:
	if _owns_void and not Engine.is_editor_hint() and is_inside_tree():
		var p := get_tree().get_first_node_in_group("player") as KittenPlayer
		if p:
			p.void_level = -INF
		_owns_void = false


func _on_chest_opened() -> void:
	var p := get_tree().get_first_node_in_group("player") as KittenPlayer
	if p:
		p.clear_checkpoint()
	if reward_flag != "":
		var fresh := not Game.has_flag(reward_flag)
		Game.set_flag(reward_flag)
		if fresh and ABILITY_NAMES.has(reward_flag):
			Game.toast.emit(reward_flag, "%s: %s" % [ABILITY_NAMES[reward_flag], ABILITY_HOW[reward_flag]])

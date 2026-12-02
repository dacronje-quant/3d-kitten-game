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


func _ready() -> void:
	if not Engine.is_editor_hint() and not staged:
		_set_up()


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
	var terrain := get_node_or_null("Terrain") as IslandTerrain
	var parts: Array[Node] = []
	if terrain:
		parts.append(terrain)
	var breeds: Array[KittenBreed] = []
	for n in find_children("*", "Node3D", true, false):
		if n is BuiltLandmark or n is MeadowDecor:
			parts.append(n)
		elif n is NpcKitten:
			breeds.append((n as NpcKitten).breed)
	if RescueKitten.CATALOG.has(island_id):
		breeds.append(load("res://kittens/breeds/%s.tres" % str(RescueKitten.CATALOG[island_id].breed)) as KittenBreed)
	if RaceDefs.has_course(island_id):
		breeds.append_array(RaceGate.warmup_breeds(island_id))
	var cats := {}
	var reef: Array = [null]
	var work := func() -> void:
		for n in parts:
			n.call("build")
			n.set("prebuilt", true)
		if terrain and not floating:
			reef[0] = SeaLife.build_island_reef(self, terrain)
		for b in breeds:
			if b and not cats.has(b.geometry_hash()):
				cats[b.geometry_hash()] = KittenBuilder.new(b).build()
	var task := WorkerThreadPool.add_task(work, false, "island " + island_id)
	var tree := Engine.get_main_loop() as SceneTree
	while not WorkerThreadPool.is_task_completed(task):
		await tree.process_frame
	WorkerThreadPool.wait_for_task_completion(task)
	_reef = reef[0]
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
		terrain.set_up_noise()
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
	if staged:
		await get_tree().process_frame
	_spawn_rescue_kitten(terrain)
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
	var info: Dictionary = RescueKitten.CATALOG[island_id]
	var base_ang := float(info.angle)
	var base_frac := float(info.frac)
	var land := landing()
	var best_pos := Vector3.ZERO
	var best_slope := INF
	var found := false
	for df: float in [0.0, -0.08, 0.06, -0.14]:
		for da: float in [0.0, 18.0, -18.0, 36.0, -36.0, 54.0, -54.0]:
			var dist := clampf(radius * (base_frac + df), 11.5, radius * 0.78)
			var ang := deg_to_rad(base_ang + da)
			var px := cos(ang) * dist
			var pz := sin(ang) * dist
			if land and Vector2(px - land.position.x, pz - land.position.z).length() < 8.0:
				continue
			var py := _ground(terrain, Vector3(px, 0.0, pz))
			if py < ground_y + 0.35:
				continue
			var sx := absf(_ground(terrain, Vector3(px + 1.0, 0.0, pz)) - _ground(terrain, Vector3(px - 1.0, 0.0, pz))) * 0.5
			var sz := absf(_ground(terrain, Vector3(px, 0.0, pz + 1.0)) - _ground(terrain, Vector3(px, 0.0, pz - 1.0))) * 0.5
			var slope := maxf(sx, sz)
			if slope < best_slope:
				best_slope = slope
				best_pos = Vector3(px, py, pz)
				found = true
			if slope <= 0.45:
				r.position = Vector3(px, py, pz)
				add_child(r)
				return
	if found:
		r.position = best_pos
	else:
		var ang0 := deg_to_rad(base_ang)
		var d0 := maxf(11.5, radius * base_frac)
		r.position = Vector3(cos(ang0) * d0, maxf(_ground(terrain, Vector3(cos(ang0) * d0, 0.0, sin(ang0) * d0)), ground_y + 0.35), sin(ang0) * d0)
	add_child(r)


func _spawn_race_gate(terrain: IslandTerrain) -> RaceGate:
	if terrain == null or not RaceDefs.has_course(island_id):
		return null
	var c := RaceDefs.get_course(island_id)
	var land := landing()
	var d_ang := 0.0
	if land:
		d_ang = rad_to_deg(atan2(land.position.z, land.position.x))
	var base_ang := d_ang + float(c.get("gate_ang", -18.0))
	var base_frac := float(c.get("gate_frac", 0.66))
	var gate := RaceGate.new()
	gate.name = "RaceGate"
	gate.course_id = island_id
	gate.gradual = staged
	var best_pos := Vector3.ZERO
	var best_slope := INF
	var found := false
	for df: float in [0.0, -0.05, 0.05, -0.10]:
		for da: float in [0.0, -4.0, 4.0, -8.0, 8.0]:
			var dist := clampf(radius * (base_frac + df), 11.5, radius * 0.78)
			var ang := deg_to_rad(base_ang + da)
			var px := cos(ang) * dist
			var pz := sin(ang) * dist
			if land and Vector2(px - land.position.x, pz - land.position.z).length() < 7.0:
				continue
			var py := _ground(terrain, Vector3(px, 0.0, pz))
			if py < ground_y + 0.35:
				continue
			var sx := absf(_ground(terrain, Vector3(px + 1.0, 0.0, pz)) - _ground(terrain, Vector3(px - 1.0, 0.0, pz))) * 0.5
			var sz := absf(_ground(terrain, Vector3(px, 0.0, pz + 1.0)) - _ground(terrain, Vector3(px, 0.0, pz - 1.0))) * 0.5
			var slope := maxf(sx, sz)
			if slope < best_slope:
				best_slope = slope
				best_pos = Vector3(px, py, pz)
				found = true
			if slope <= 0.42:
				gate.position = Vector3(px, py, pz)
				if land:
					gate.rotation.y = atan2(land.position.x - px, land.position.z - pz)
				add_child(gate)
				return gate
	if found:
		gate.position = best_pos
	else:
		var ang0 := deg_to_rad(base_ang)
		var d0 := maxf(12.0, radius * base_frac)
		var px0 := cos(ang0) * d0
		var pz0 := sin(ang0) * d0
		gate.position = Vector3(px0, maxf(_ground(terrain, Vector3(px0, 0.0, pz0)), ground_y + 0.35), pz0)
	if land:
		gate.rotation.y = atan2(land.position.x - gate.position.x, land.position.z - gate.position.z)
	add_child(gate)
	return gate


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
			Game.toast.emit(reward_flag, ABILITY_NAMES[reward_flag])

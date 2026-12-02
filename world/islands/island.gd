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

var _on := false
var _owns_void := false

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
	if Engine.is_editor_hint():
		return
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
	_spawn_rescue_kitten(terrain)
	_spawn_race_gate(terrain)
	var atmo := BiomeAtmosphere.new()
	atmo.name = "BiomeAtmosphere"
	atmo.island_id = island_id
	atmo.active_radius = radius * 1.25
	atmo.position.y = ground_y
	add_child(atmo)
	if not floating and terrain:
		SeaLife.build_island_reef(self, terrain)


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


func _spawn_race_gate(terrain: IslandTerrain) -> void:
	if terrain == null or not RaceDefs.has_course(island_id):
		return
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
				return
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

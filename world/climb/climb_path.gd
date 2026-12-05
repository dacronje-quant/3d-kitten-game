@tool
class_name ClimbPath
extends Node3D
## Generates a climb that spirals up a Landmark to a treasure deck.
##
## Put a ClimbPath as a child of a Landmark, pick a seed and press Regenerate.
## The platforms, coin trails, checkpoints, side-branch Golden Yarn and the
## chest are written into the scene as ordinary nodes, so the result is fixed
## (playtestable) and can be hand-tweaked afterwards.
##
## Every jump is measured against MoveMetrics, the same numbers the player
## controller uses: gaps sit at `comfort` (a fraction of the kitten's real
## reach), rising from `comfort_start` at the bottom to `comfort_end` at the top.
## Each landing also gets enough headroom that no platform above blocks the jump.

const P := ClimbPlatform.Style
const GEN_META := "climb_generated"

## Emitted after a (re)build, so things bound to the old chest can re-bind.
signal generated

var _need_all_yarn := true

@export_tool_button("Regenerate", "Reload") var regenerate_button := regenerate
@export_tool_button("Clear", "Remove") var clear_button := clear

@export var seed := 1
@export var metrics: MoveMetrics
## Where the climb starts round the landmark (degrees, local).
@export_range(-180, 180) var start_angle := 90.0
## 1 = anticlockwise seen from above, -1 = clockwise.
@export_enum("Clockwise:-1", "Anticlockwise:1") var direction := 1
@export_range(0.3, 0.95) var comfort_start := 0.5
@export_range(0.3, 0.95) var comfort_end := 0.74
@export var checkpoint_every := 6
@export var side_yarn := 2
## Coins along every Nth jump (0 = none).
@export var coin_every := 1
@export var chest_flag := "chest"
## Island dressing for every platform (see ClimbPlatform.Look).
@export var look: ClimbPlatform.Look = ClimbPlatform.Look.OAK
## What waits at the top: a treasure chest, a Golden Yarn Ball (mini climbs), or
## three chests to pick one outfit item from (the Wizard's Tower).
@export_enum("Chest", "Golden Yarn", "Pick One of Three") var reward := 0

@export_group("Tower floors")
## Split the climb into this many floors. Each floor has its own look and its
## own random mix of platform types, with a lantern balcony where it starts.
@export var floors := 0
## ClimbPlatform.Look for each floor, bottom to top.
@export var floor_looks: PackedInt32Array = PackedInt32Array()
## Re-roll the whole climb with a new random seed every time the island loads.
@export var regenerate_on_load := false
## Scales every landing pad (books, bottles, crystals, blocks...) for an easier
## climb. Gaps stay the same edge to edge, so the jumps do not get longer.
## Bridges, ladders, sweeper arms and checkpoints keep their size.
@export_range(0.8, 1.6, 0.05) var pad_scale := 1.0
## How many platform types each floor mixes in besides plain pads. One of
## them is always an obstacle (spikes, a laser sweeper or a laser gate).
@export var floor_mix := 3

## Every platform type a tower floor can draw its mix from.
const FLOOR_POOL := [P.PAD, P.BRANCH, P.MUSHROOM, P.LEAF, P.SPINNER, P.CRUMBLE, P.BLINK, P.LIFT, P.PENDULUM, P.ORBIT,
	P.BLOCK, P.SPIKES, P.SWEEPER, P.CONVEYOR, P.LASER]
const MOVING := [P.LEAF, P.LIFT, P.PENDULUM, P.ORBIT]
## Obstacles that zap her back a platform: she needs firm footing to time them.
const HAZARDS := [P.SPIKES, P.SWEEPER, P.LASER]
## Platforms she can stand and wait on.
const STEADY := [P.PAD, P.BRANCH, P.BLOCK, P.CHECKPOINT, P.STUMP, P.HANGING, P.LASER, P.BRIDGE]
## How fast a conveyor carries her back (m/s; she runs at 6.5).
const BELT_SPEED := 1.8

## Filled by generate(): one entry per hop, for tests and the climb bot.
var report: Array[Dictionary] = []
## Print why candidate platforms are rejected.
var verbose := false

var _rng := RandomNumberGenerator.new()
var _plats: Array[Dictionary] = []
## Platform types picked for each floor (filled when generating).
var floor_styles: Array = []
var _cur_look := 0
var _side_count := 0
var _landmark: Landmark
var _owner: Node
var _count := 0
## Spell group being filled: a floor's worth of platforms (from just after one
## lantern balcony up to the next) that a TowerWizard conjures in one go.
var _group := 0
var _gates := 0
var _inside := false
## Whether a bridge / ladder may go next (set each hop by the generator).
var _bridge_ok := false
var _ladder_ok := false
## Inside a tower: how far in from the wall the path has wandered (m). It weaves
## in and out hop by hop, so the climb isn't one even ledge round the wall.
var _lane := 0.0
## Inside a tower: hopping straight across it, wall to wall past the wizard, toward
## `_cross_to` (a point by the far wall), instead of round and round.
var _crossing := false
var _cross_to := Vector3.ZERO
## Laser gates in a row so far (a corridor of two is allowed, not three).
var _laser_run := 0

## Furthest the path weaves in from the wall, as a share of the wall's radius.
const LANE_MAX := 0.34


func _m() -> MoveMetrics:
	if metrics == null:
		metrics = MoveMetrics.new()
	return metrics


func landmark() -> Landmark:
	return get_parent() as Landmark


func _ready() -> void:
	if Engine.is_editor_hint() or not regenerate_on_load:
		return
	var forced := -1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--tower-seed="):
			forced = int(a.substr(13))
	seed = forced if forced >= 0 else randi() % 100000
	var isl := owner as Island
	if isl and isl.staged:
		# (Arriving bit by bit: the climb gets a frame of its own.)
		await get_tree().process_frame
		generate(owner)
	else:
		generate.call_deferred(owner)


## The three chests at the top (pick-one climbs), or null.
func trio() -> ChestTrio:
	for c in get_children():
		if c is ChestTrio:
			return c
	return null


func clear() -> void:
	for c in get_children():
		if c.has_meta(GEN_META):
			remove_child(c)
			c.queue_free()
	report.clear()


func regenerate() -> void:
	var root := get_tree().edited_scene_root if Engine.is_editor_hint() else owner
	generate(root)


## The main-path platforms in climbing order (works on baked scenes too).
func route() -> Array[ClimbPlatform]:
	var out: Array[ClimbPlatform] = []
	for c in get_children():
		if c is ClimbPlatform and c.has_meta("route_index"):
			out.append(c)
	out.sort_custom(func(a: Node, b: Node) -> bool: return int(a.get_meta("route_index")) < int(b.get_meta("route_index")))
	return out


func chest() -> TreasureChest:
	for c in get_children():
		if c is TreasureChest:
			return c
	return null


## The Golden Yarn Ball at the top of a mini climb (null for chest climbs).
func top_yarn() -> GoldenYarn:
	return get_node_or_null("GoldenYarn_Top") as GoldenYarn


# ---------------------------------------------------------------------------
# Generation
# ---------------------------------------------------------------------------

## Builds the climb. If a layout dead-ends before the deck it quietly retries
## with derived seeds, so every seed gives a finished climb (still deterministic).
func generate(scene_owner: Node = null) -> bool:
	for attempt in 8:
		# Early attempts insist on every side Golden Yarn Ball being placed
		# (so each island really has its 5); the last ones accept fewer.
		_need_all_yarn = attempt < 6
		if _generate_once(scene_owner, seed + attempt * 7919):
			generated.emit()
			return true
	push_warning("ClimbPath: no finished layout for seed %d" % seed)
	return false


func _generate_once(scene_owner: Node, rng_seed: int) -> bool:
	clear()
	_landmark = landmark()
	if _landmark == null:
		push_error("ClimbPath must be a child of a Landmark")
		return false
	_owner = scene_owner
	_rng.seed = rng_seed
	_plats.clear()
	_count = 0
	_group = 0
	_gates = 0
	_inside = _landmark.interior
	_lane = 0.0
	_crossing = false
	_laser_run = 0
	var m := _m()
	var top := _landmark.climb_top
	var deck_r := _landmark.deck_radius

	_cur_look = look
	_side_count = 0
	floor_styles.clear()
	# Floors that hop straight across the tower, wall to wall, on a chain of platforms.
	var cross_floor := {}
	for f in floors:
		var pool: Array = FLOOR_POOL.duplicate()
		var mix: Array = [P.PAD]
		pool.erase(P.PAD)
		if _inside:
			# Every tower floor has laser gates to dodge, and one more obstacle
			# (spikes or a laser sweeper) to time.
			pool.erase(P.LASER)
			mix.append(P.LASER)
			var hz: int = [P.SPIKES, P.SWEEPER][_rng.randi() % 2]
			pool.erase(hz)
			mix.append(hz)
		while mix.size() < floor_mix + 1 and not pool.is_empty():
			var pick: int = pool[_rng.randi() % pool.size()]
			pool.erase(pick)
			mix.append(pick)
		if _inside:
			# Not just round and round: most floors cross the tower wall to
			# wall (on a glass bridge, or hop by hop past the wizard), and
			# climb a ladder to a high ledge.
			if _rng.randf() < 0.6:
				mix.append(P.BRIDGE)
			mix.append(P.LADDER)
			cross_floor[f] = f > 0 and _rng.randf() < 0.8
		floor_styles.append(mix)
	var crossed := {}
	var last_floor := 0
	# The deck goes in first so every platform below keeps clear of it.
	_plats.append({"style": P.DECK, "c": Vector3(0, top, 0), "r": deck_r, "head": m.jump_height + 1.4})

	var ang := deg_to_rad(start_angle)
	var dir := float(direction)
	# Two tree stumps on the ground teach the jump.
	var r0 := _landmark.climb_radius(0.0) + 2.4
	var r1 := _landmark.climb_radius(1.6) + 1.7
	if _inside:
		r0 = _landmark.wall_radius(0.0) - 2.2
		r1 = _landmark.wall_radius(1.6) - 1.5
	var prev := _place(P.STUMP, _polar(ang, r0, 0.75), 1.15, {"length": 0.75 + 0.6})
	var y: float = prev.c.y
	ang += dir * (0.42 if not _inside else 0.34)
	var second := _place(P.STUMP, _polar(ang, r1, 1.6), 1.05, {"length": 2.2})
	_record_hop(prev, second, m.jump_height, comfort_start)
	_arc_coins(prev, second, m.jump_height)
	prev = second
	y = prev.c.y

	var since_cp := 0
	var yarn_left := side_yarn
	var next_yarn_t := 0.33
	var last_style: int = P.STUMP
	var hop := 0
	var bridged := {}
	var ladders := {}
	var approach_r := deck_r + 1.6
	if _inside:
		approach_r = _landmark.deck_inner_radius() - 1.5
	while true:
		var t := clampf(y / top, 0.0, 1.0)
		var comfort := lerpf(comfort_start, comfort_end, t)
		var peak := m.bounce_height if last_style == P.MUSHROOM else m.jump_height
		var max_rise := peak * comfort
		if last_style == P.MUSHROOM:
			comfort = minf(comfort, 0.62)
		var remaining: float = top - y
		# Final hop onto the deck.
		var at_deck := _dist_xz(prev.get("c_end", prev.c)) >= deck_r + 0.3
		if _inside:
			at_deck = _dist_xz(prev.get("c_end", prev.c)) + prev.r <= _landmark.deck_inner_radius() - 0.3
		if remaining <= m.jump_height * comfort_end and at_deck:
			if yarn_left > 0 and _need_all_yarn:
				if verbose:
					print("ClimbPath: only placed %d of %d side yarn, retrying" % [side_yarn - yarn_left, side_yarn])
				return false
			_finish(prev, ang, remaining)
			return true
		var floor_i := _floor_of(y)
		if floors > 0:
			_cur_look = floor_looks[floor_i] if floor_i < floor_looks.size() else look
		var approach := remaining < m.jump_height + 1.6 + m.jump_height * comfort
		if _inside and not _crossing and not approach and bool(cross_floor.get(floor_i, false)) and not crossed.has(floor_i) \
				and since_cp >= 1 and remaining > 12.0 and last_style in STEADY and last_style != P.BRIDGE and _rng.randf() < 0.45:
			# Straight across the tower from here to the far wall, hop by hop past
			# the wizard, instead of round and round.
			_crossing = true
			crossed[floor_i] = true
			var a_far := ang + dir * _rng.randf_range(1.9, 2.3)
			_cross_to = _polar(a_far, _landmark.wall_radius(y) - 1.6, 0.0)
		if approach:
			_crossing = false
		if last_style == P.BRIDGE:
			# Off the end of a bridge, on along the wall (further in would be back
			# beside the bridge, behind her).
			_lane = 0.0
		elif _inside and not _crossing and _rng.randf() < 0.5:
			# Weave in and out a little: closer to the wizard, then back to the wall.
			_lane = clampf(_lane + _rng.randf_range(-2.4, 2.4), 0.0, _landmark.wall_radius(y) * LANE_MAX)
		_bridge_ok = _inside and not _crossing and not bridged.has(floor_i) and remaining > 12.0 and since_cp >= 1
		_ladder_ok = _inside and not _crossing and int(ladders.get(floor_i, 0)) < 2 and remaining > 7.5 and since_cp >= 1
		var style := _pick_style(t, last_style, since_cp)
		if floors > 0 and floor_i > last_floor:
			# A lantern balcony starts each new floor (a fall only drops one floor).
			style = P.CHECKPOINT
			last_floor = floor_i
		if approach:
			style = P.HANGING if style != P.CHECKPOINT else P.CHECKPOINT
			if _inside and style == P.HANGING and last_style in STEADY and _rng.randf() < 0.5:
				# The last few hops float out over the middle: sometimes blocks.
				style = P.BLOCK
		var placed := _try_candidates(prev, ang, dir, style, comfort, max_rise, peak, approach, approach_r)
		if placed.is_empty() and _crossing:
			# No way straight on from here: back to going round, from where she is.
			_crossing = false
			placed = _try_candidates(prev, ang, dir, style, comfort, max_rise, peak, approach, approach_r)
		if placed.is_empty():
			# Fallback: float a swing seat further out where nothing is in the way.
			for attempt in 24:
				# Negative approach_r means "this far outside the previous platform".
				var cand := _candidate(prev, ang, dir, P.HANGING, comfort, max_rise, peak, true, -(0.4 + attempt * 0.3), attempt)
				if not cand.is_empty() and _clear(cand, prev):
					placed = cand
					break
		if placed.is_empty():
			if verbose:
				print("ClimbPath: dead end at hop %d, retrying" % hop)
			return false
		style = placed.style
		var node := _place(style, placed.c, placed.r, placed)
		_record_hop(prev, node, peak, comfort)
		var prev_node := prev.get("node") as ClimbPlatform
		if prev_node and prev_node.style == P.CONVEYOR:
			# The belt runs back, away from this jump, so standing still is safe.
			var away: Vector3 = prev.c - node.c
			prev_node.push = Vector3(away.x, 0.0, away.z).normalized() * BELT_SPEED
		if style in HAZARDS:
			(node.node as ClimbPlatform).respawn_at = prev.get("c_end", prev.c)
		if style == P.LASER:
			_add_gate(prev, node)
		_laser_run = _laser_run + 1 if style == P.LASER else 0
		if _crossing:
			var here: Vector3 = node.get("c_end", node.c)
			if _dist_xz2(here, _cross_to) < 3.2 or _dist_xz(here) + float(node.r) > _landmark.wall_radius(here.y) - 0.8:
				# Across: carry on round from the far wall, either way.
				_crossing = false
				_lane = clampf(_landmark.wall_radius(here.y) - _dist_xz(here) - float(node.r) - 0.3, 0.0, _landmark.wall_radius(here.y) * LANE_MAX)
				if _rng.randf() < 0.5:
					dir = -dir
		if style == P.BRIDGE:
			bridged[floor_i] = true
			(node.node as ClimbPlatform).respawn_at = node.c
			_bridge_coins(node)
			# From the far side the climb may carry on either way round.
			if _rng.randf() < 0.4:
				dir = -dir
		if style == P.LADDER:
			ladders[floor_i] = int(ladders.get(floor_i, 0)) + 1
			_add_ladder(placed, node)
		if style in [P.LEAF, P.LIFT]:
			_leaf_coins(node)
		elif style == P.LADDER:
			pass
		elif coin_every > 0 and hop % coin_every == 0 and last_style != P.MUSHROOM:
			_arc_coins(prev, node, peak)
		if style == P.MUSHROOM:
			_column_coins(node)
		if style == P.CHECKPOINT:
			_add_checkpoint(node)
			since_cp = 0
		else:
			since_cp += 1
		if yarn_left > 0 and t >= next_yarn_t and style in [P.PAD, P.BRANCH, P.CHECKPOINT, P.SPINNER]:
			if _side_branch(node, dir):
				yarn_left -= 1
				next_yarn_t += 0.33
		if style == P.CHECKPOINT and floors > 0:
			# Everything after this lantern belongs to the next floor's spell.
			_group += 1
		prev = node
		ang = placed.ang
		y = prev.get("c_end", prev.c).y
		last_style = style
		hop += 1
		if hop > 120:
			return false
	return false


func _floor_of(y: float) -> int:
	if floors <= 0:
		return 0
	return clampi(int(y / (_landmark.climb_top / floors)), 0, floors - 1)


## Up to 16 tries at a landing of `style` that keeps clear of everything; {} if none fits.
func _try_candidates(prev: Dictionary, ang: float, dir: float, style: int, comfort: float,
		max_rise: float, peak: float, approach: bool, approach_r: float) -> Dictionary:
	for attempt in 16:
		var cand := _candidate(prev, ang, dir, style, comfort, max_rise, peak, approach, approach_r, attempt)
		if not cand.is_empty() and _clear(cand, prev):
			return cand
	return {}


func _pick_style(t: float, last: int, since_cp: int) -> int:
	if floors > 0:
		var mix: Array = floor_styles[_floor_of(t * _landmark.climb_top)]
		var choices: Array = []
		for st in mix:
			# Something steady after anything that moves or bounces.
			if (last in MOVING or last == P.MUSHROOM or last == P.SPINNER) and (st in MOVING or st == P.MUSHROOM or st == P.BLINK or st == P.SPINNER):
				continue
			# (Two laser gates in a row make a corridor; three is too many.)
			if st == last and st != P.PAD and st != P.BLOCK and not (st == P.LASER and _laser_run < 2):
				continue
			# Hopping across the tower: nothing that rides round the wall or grows out of it.
			if _crossing and st in [P.LEAF, P.BRANCH, P.BRIDGE, P.LADDER]:
				continue
			if (st == P.BRIDGE and not _bridge_ok) or (st == P.LADDER and not _ladder_ok):
				continue
			if (st == P.BRIDGE or st == P.LADDER) and not (last in STEADY):
				continue
			# No waiting on a crumbling slab: whatever follows must be steady.
			if last == P.CRUMBLE and (st in MOVING or st == P.BLINK or st == P.SPINNER or st == P.CRUMBLE):
				continue
			# Obstacles are timed from firm footing, and followed by firm footing.
			if st in HAZARDS and not (last in STEADY):
				continue
			if (last == P.SPIKES or last == P.SWEEPER) and not (st in STEADY):
				continue
			if st == P.CONVEYOR and (last in MOVING or last == P.MUSHROOM):
				continue
			# Off a treadmill she can't stand and wait: the next one holds still.
			if last == P.CONVEYOR and not (st in STEADY or st == P.MUSHROOM) or (last == P.CONVEYOR and st in HAZARDS):
				continue
			choices.append(st)
			if st in HAZARDS or st == P.BLOCK:
				# Lean on the new obstacles: they're what the tower is for.
				choices.append(st)
			if st == P.LASER and _inside:
				choices.append(st)
			if st == P.BRIDGE:
				# Cross early in the floor, while there's height to spare.
				choices.append_array([st, st, st])
			if st == P.LADDER:
				choices.append(st)
		if choices.is_empty():
			return P.PAD
		return choices[_rng.randi() % choices.size()]
	if since_cp >= checkpoint_every:
		return P.CHECKPOINT
	if last == P.MUSHROOM or last == P.LEAF:
		return P.PAD
	var w := {P.PAD: 1.0, P.BRANCH: 0.0, P.MUSHROOM: 0.0, P.LEAF: 0.0}
	if t > 0.08:
		w[P.BRANCH] = 0.8
	if t > 0.2:
		w[P.MUSHROOM] = 0.45
	if t > 0.3:
		w[P.LEAF] = 0.4
	var total := 0.0
	for k in w:
		total += w[k]
	var r := _rng.randf() * total
	for k in w:
		r -= w[k]
		if r <= 0.0:
			return k
	return P.PAD


func _style_radius(style: int, t: float) -> float:
	var r := _base_radius(style, t)
	if style in [P.BRIDGE, P.LADDER, P.SWEEPER, P.CHECKPOINT]:
		return r
	return r * pad_scale


func _base_radius(style: int, t: float) -> float:
	match style:
		P.PAD:
			return lerpf(1.3, 1.0, t) * _rng.randf_range(0.95, 1.1)
		P.BRANCH:
			return 0.75
		P.MUSHROOM:
			return 1.15
		P.LEAF:
			return 1.05
		P.HANGING:
			return 1.0
		P.CHECKPOINT:
			return 1.9
		P.SPINNER:
			return 1.2
		P.CRUMBLE, P.BLINK:
			return 1.05
		P.LIFT:
			return 1.05
		P.PENDULUM, P.ORBIT:
			return 1.0
		P.BLOCK:
			return 0.62
		P.SPIKES:
			return 1.15
		P.SWEEPER:
			return 1.75
		P.CONVEYOR:
			return 1.1
		P.LASER:
			return 1.1
		P.BRIDGE:
			return 0.8
		P.LADDER:
			return 1.0
	return 1.0


## Distance from the axis to the landing centre for a platform hugging the trunk.
func _hug_radius(style: int, h: float, r: float) -> float:
	if _inside:
		return _wall_hug(style, h, r)
	var core := _landmark.climb_radius(h)
	match style:
		P.PAD:
			return core + r * 0.6
		P.BRANCH:
			return core + 1.9
		P.MUSHROOM:
			return core + r + 0.5
		P.CHECKPOINT:
			return core + r * 0.75
		P.LEAF:
			return core + r + 1.0
		P.CRUMBLE, P.BLINK:
			return core + r + 0.5
		P.SPINNER, P.LIFT:
			return core + r + 0.8
		P.PENDULUM, P.ORBIT:
			return core + r + 1.6
	return core + r + 1.2


## Inside a hollow tower: how far in from the wall a platform floats. Some
## drift further in (a random step), and the path weaves in and out (`_lane`),
## so it isn't one even ledge. Branches and balconies stay on the wall.
func _wall_hug(style: int, h: float, r: float) -> float:
	var wall := _landmark.wall_radius(h)
	if style != P.BRANCH and style != P.CHECKPOINT and style != P.LEAF:
		wall -= _lane
	var drift := _rng.randf_range(0.0, 0.9)
	match style:
		P.PAD, P.LASER:
			return wall - r - 0.1 - drift
		P.BRANCH:
			return wall - 1.5 - drift * 0.5
		P.CHECKPOINT:
			return wall - r - 0.05
		P.MUSHROOM:
			return wall - r - 0.4 - drift
		P.LEAF:
			return wall - r - 0.9
		P.CRUMBLE, P.BLINK, P.BLOCK:
			return wall - r - 0.3 - drift
		P.SPINNER, P.LIFT, P.SPIKES, P.CONVEYOR:
			return wall - r - 0.4 - drift
		P.SWEEPER:
			return wall - r - 0.3
		P.PENDULUM, P.ORBIT:
			return wall - r - 1.1
	return wall - r - 0.8 - drift


func _candidate(prev: Dictionary, ang: float, dir: float, style: int, comfort: float,
		max_rise: float, peak: float, approach: bool, approach_r: float, attempt: int) -> Dictionary:
	if style == P.BRIDGE:
		return _bridge_candidate(prev, ang, dir, comfort, max_rise, peak)
	if style == P.LADDER:
		return _ladder_candidate(prev, ang, dir)
	var m := _m()
	var t := clampf(prev.get("c_end", prev.c).y / _landmark.climb_top, 0.0, 1.0)
	var r := _style_radius(style, t)
	var rise := max_rise * _rng.randf_range(0.4, 1.0)
	if style == P.CHECKPOINT:
		rise *= 0.5
	if attempt > 8:
		rise = max_rise * _rng.randf_range(0.8, 1.0)
	var across := _crossing and _inside and not approach
	if across:
		# Flatter hops across the middle, so the floor above stays clear overhead.
		rise *= 0.6
	var reach := m.reach(rise, peak) * comfort
	var gap := lerpf(0.7, maxf(0.7, reach), _rng.randf_range(0.3, 0.85))
	if style == P.LEAF:
		gap = _rng.randf_range(0.6, 1.0)
		rise = _rng.randf_range(0.0, 0.4)
	elif style in [P.PENDULUM, P.ORBIT]:
		# It swings up to 0.9 m nearer or further: keep the jump short.
		gap = minf(gap, maxf(0.5, reach - 1.0))
	elif style == P.LIFT:
		rise = minf(rise, max_rise * 0.5)
		gap = minf(gap, reach * 0.85)
	elif style == P.BLINK:
		gap = minf(gap, reach * 0.85)
	elif style == P.SPIKES or style == P.BLOCK:
		gap = minf(gap, reach * 0.85)
	elif style == P.SWEEPER:
		rise = minf(rise, max_rise * 0.8)
		gap = minf(gap, m.reach(rise, peak) * comfort * 0.85)
	elif style == P.LASER:
		# Room in the gap for the laser fence.
		gap = clampf(gap, minf(1.1, reach * 0.9), reach * 0.9)
	var start: Vector3 = prev.get("c_end", prev.c)
	var y: float = start.y + rise
	var rp := _dist_xz(start)
	var d: float = gap + prev.r + r
	var rn: float
	var a: float
	var c: Vector3
	if across:
		c = _cross_point(start, d, y, r)
		a = atan2(c.z, c.x)
		rn = _dist_xz(c)
	else:
		rn = approach_r + r if approach else _hug_radius(style, y, r)
		if _inside:
			rn = approach_r - r if approach else _hug_radius(style, y, r)
			if approach_r < 0.0:
				# Fallback: step in toward the middle.
				rn = rp + approach_r
			rn = clampf(rn, _landmark.open_radius() + r + 0.2, _landmark.wall_radius(y) - r - 0.05)
		elif not approach:
			# Far enough out that the straight jump clears the trunk.
			var core := _landmark.climb_radius((start.y + y) * 0.5) + 0.55
			rn = maxf(rn, sqrt(core * core + d * d * 0.25) * 1.04)
		if approach_r < 0.0 and not _inside:
			rn = rp - approach_r
		var cosd := (rp * rp + rn * rn - d * d) / (2.0 * rp * rn)
		if cosd < -1.0 or cosd > 1.0:
			# Radii too different for that gap: step straight out or in.
			cosd = clampf(cosd, -1.0, 1.0)
		var da := acos(cosd)
		if da < 0.12:
			da = 0.12
		a = ang + dir * da
		c = _polar(a, rn, y)
	# Clamping above can stretch the jump: re-measure and reject if it got too long.
	var real_gap: float = _dist_xz2(c, prev.get("c_end", prev.c)) - prev.r - r
	if style != P.LEAF and real_gap > maxf(reach, 0.9) * 1.05:
		if verbose: print("  reject gap %.2f > %.2f (style %d rp %.2f rn %.2f)" % [real_gap, reach, style, rp, rn])
		return {}
	if style == P.LEAF and real_gap > 1.3:
		# (A leaf's hop is always a short one: it carries her the rest.)
		return {}
	if across and real_gap < 0.6:
		# (Pulled back in off the far wall, right up against the last one.)
		return {}
	var out := {"style": style, "c": c, "r": r, "ang": a, "gap": gap, "rise": rise, "head": _head(style)}
	if style == P.LEAF:
		# The leaf rides along the spiral to the far side of a wide gap.
		var ride := _rng.randf_range(4.0, 5.5)
		var a2 := a + dir * ride / rn
		var y2 := y + _rng.randf_range(0.3, 0.9)
		var far := _polar(a2, rn, y2)
		out.travel = far - c
		out.period = 5.0
		out.ang = a2
		out.far = far
	elif style == P.LIFT:
		var lift := _rng.randf_range(1.5, 2.1)
		out.travel = Vector3(0, lift, 0)
		out.period = 4.0
		out.far = c + out.travel
	elif style == P.PENDULUM:
		var tangent := Vector3(-sin(a), 0.0, cos(a))
		out.travel = tangent * 0.9
		out.period = 3.2
		out.rc = r + 0.9
	elif style == P.ORBIT:
		out.travel = Vector3(0.9, 0, 0)
		out.period = 4.0
		out.rc = r + 0.9
	return out


## Hopping across the tower: the next landing `d` m on from `start` toward the
## far wall (`_cross_to`), veering a little to one side or the other, and kept
## out of the wizard's open middle and inside the wall.
func _cross_point(start: Vector3, d: float, y: float, r: float) -> Vector3:
	var to := Vector2(_cross_to.x - start.x, _cross_to.z - start.z)
	var step := to.normalized().rotated(_rng.randf_range(-0.4, 0.4)) * d
	var p := Vector2(start.x, start.z) + step
	var pr := p.length()
	var lo := _landmark.open_radius() + r + 0.2
	var hi := _landmark.wall_radius(y) - r - 0.05
	if pr < lo or pr > hi:
		p *= clampf(pr, lo, hi) / maxf(pr, 0.01)
	return Vector3(p.x, y, p.y)


## A glass bridge: its near end is a short hop off the wall, its far end is
## across the tower (wall to wall, passing near the middle), a little higher.
func _bridge_candidate(prev: Dictionary, ang: float, dir: float, comfort: float, max_rise: float, peak: float) -> Dictionary:
	var m := _m()
	var start: Vector3 = prev.get("c_end", prev.c)
	var r := 0.8
	var rise := max_rise * _rng.randf_range(0.25, 0.6)
	var reach := m.reach(rise, peak) * comfort
	var gap := clampf(reach * _rng.randf_range(0.35, 0.6), 0.7, reach * 0.8)
	var y := start.y + rise
	var rp := _dist_xz(start)
	var rn := _landmark.wall_radius(y) - r - 0.3
	var d := gap + float(prev.r) + r
	var cosd := clampf((rp * rp + rn * rn - d * d) / (2.0 * rp * rn), -1.0, 1.0)
	var a0 := ang + dir * maxf(acos(cosd), 0.12)
	var c := _polar(a0, rn, y)
	if _dist_xz2(c, start) - float(prev.r) - r > maxf(reach, 0.9) * 1.05:
		return {}
	var a1 := a0 + dir * _rng.randf_range(2.0, 2.6)
	var y1 := y + _rng.randf_range(1.2, 2.6)
	var far := _polar(a1, _landmark.wall_radius(y1) - r - 0.3, y1)
	var span := far - c
	var length := span.length()
	var samples: Array = []
	var k := 1.6
	while k < length - 0.4:
		samples.append(c + span * (k / length))
		k += 1.6
	# Hurdles 6.5 m apart: a kitten's hop clears one and lands before the next.
	var hs := PackedFloat32Array()
	var at := 5.0
	while at < length - 3.0 and hs.size() < 3:
		hs.append(at / length)
		at += 6.5
	# On some bridges the hurdles slide to and fro along it, all together (so
	# the gaps between them stay a hop wide): watch them, then go.
	var slide := 0.9 if _rng.randf() < 0.5 else 0.0
	return {"style": P.BRIDGE, "c": c, "r": r, "ang": a1, "gap": gap, "rise": rise, "head": _head(P.BRIDGE),
		"far": far, "span": span, "samples": samples, "hurdles": hs, "hurdle_slide": slide}


## A ledge high above the last platform with a ladder down to it: she climbs
## instead of jumping. The ladder stands in the small gap between them.
func _ladder_candidate(prev: Dictionary, ang: float, dir: float) -> Dictionary:
	var start: Vector3 = prev.get("c_end", prev.c)
	var r := 1.0
	var rise := _rng.randf_range(3.0, 4.2)
	var y := start.y + rise
	var rp := _dist_xz(start)
	var rn := _landmark.wall_radius(y) - r - 0.1 - _rng.randf_range(0.0, 0.5)
	var d := 0.4 + float(prev.r) + r
	var cosd := clampf((rp * rp + rn * rn - d * d) / (2.0 * rp * rn), -1.0, 1.0)
	var a := ang + dir * maxf(acos(cosd), 0.12)
	var c := _polar(a, rn, y)
	var flat := Vector3(c.x - start.x, 0.0, c.z - start.z)
	var gap := flat.length() - float(prev.r) - r
	if gap < 0.15 or gap > 0.9:
		return {}
	var along := flat.normalized()
	var foot := start + along * (float(prev.r) + gap * 0.5)
	foot.y = start.y
	return {"style": P.LADDER, "c": c, "r": r, "ang": a, "gap": gap, "rise": rise, "head": _head(P.LADDER),
		"foot": foot, "along": along}


func _head(style: int) -> float:
	var m := _m()
	if style == P.MUSHROOM:
		return m.bounce_height + 1.4
	return m.jump_height + 1.3


## True if `cand` keeps clear of the trunk and of every platform above or below it.
func _clear(cand: Dictionary, prev: Dictionary) -> bool:
	var discs: Array[Dictionary] = [cand]
	for s in cand.get("samples", []):
		discs.append({"c": s, "r": 1.0, "head": cand.head})
	if cand.has("far"):
		discs.append({"c": (cand.c + cand.far) * 0.5, "r": cand.r, "head": cand.head})
		discs.append({"c": cand.far, "r": cand.r, "head": cand.head})
	if cand.has("rc"):
		discs[0] = cand
	# The jump itself must not cut through the trunk.
	var mid: Vector3 = (prev.get("c_end", prev.c) + cand.c) * 0.5
	if _inside:
		# Inside: keep out of the wizard's open middle, and inside the wall.
		if _dist_xz(mid) < _landmark.open_radius() - 0.4:
			return false
	elif _dist_xz(mid) < _landmark.climb_radius(mid.y) + 0.45 and cand.style != P.LEAF:
		if verbose: print("  reject trunk mid=%s r=%.2f core=%.2f" % [mid, _dist_xz(mid), _landmark.climb_radius(mid.y)])
		return false
	for di in discs.size():
		var d: Dictionary = discs[di]
		if _inside:
			var dr := _dist_xz(d.c)
			var rr := float(d.get("rc", d.r))
			var over_middle: bool = cand.style == P.BRIDGE and di > 0
			if dr + rr > _landmark.wall_radius(d.c.y) + 0.05 or (dr - rr < _landmark.open_radius() and not over_middle):
				if verbose: print("  reject wall/middle r=%.2f" % dr)
				return false
		for q in _plats:
			if di == 0 and q.get("id", -1) == prev.get("id", -2):
				continue
			var hd := Vector2(d.c.x - q.c.x, d.c.z - q.c.z).length()
			var overlap: bool = hd < float(d.get("rc", d.r)) + float(q.get("rc", q.r)) + 0.5
			if q.style == P.DECK:
				overlap = _dist_xz(d.c) - d.r < q.r + 0.5
				if _inside:
					overlap = _dist_xz(d.c) + float(d.get("rc", d.r)) > _landmark.deck_inner_radius() - 0.5
			if not overlap:
				continue
			var dy: float = d.c.y - q.c.y
			if dy >= 0.0 and dy < q.head:
				if verbose: print("  reject above q=%s dy=%.2f" % [q.get("id", "deck"), dy])
				return false
			if dy < 0.0 and -dy < d.head:
				if verbose: print("  reject below q=%s dy=%.2f" % [q.get("id", "deck"), dy])
				return false
	return true


func _place(style: int, c: Vector3, r: float, extra: Dictionary = {}) -> Dictionary:
	var node := ClimbPlatform.new()
	node.name = "%s_%02d" % [ClimbPlatform.Style.keys()[style].capitalize().replace(" ", ""), _count]
	node.style = style
	node.radius = r
	node.position = c
	if style in [P.PAD, P.BRANCH, P.MUSHROOM, P.CHECKPOINT, P.LASER]:
		node.attach = _dist_xz(c) - _landmark.climb_radius(c.y) + 0.15
	node.color_seed = seed * 100 + _count
	node.look = _cur_look
	var to_axis := Vector3(-c.x, 0.0, -c.z).normalized()
	if _inside:
		# Inside a tower the "trunk" a platform grows from is the wall behind it.
		to_axis = -to_axis
		# Grown out of the wall when it's close by; further in, it floats free
		# (by magic) rather than on a long walkway to the wall.
		var from_wall := _landmark.wall_radius(c.y) - _dist_xz(c) - r
		var grown: bool = style in [P.PAD, P.BRANCH, P.MUSHROOM, P.CHECKPOINT, P.LASER] and (style == P.BRANCH or from_wall < 1.0)
		node.attach = (_landmark.wall_radius(c.y) + 0.3) - _dist_xz(c) + 0.15 if grown else 0.0
	node.to_axis = to_axis
	if extra.has("length"):
		node.length = extra.length
	if style == P.BRANCH:
		node.length = 2.6
	if extra.has("travel"):
		node.travel = extra.travel
		node.period = extra.period
	if style == P.BRIDGE:
		node.span = extra.span
		node.hurdles = extra.hurdles
		node.hurdle_slide = float(extra.get("hurdle_slide", 0.0))
	if style == P.SWEEPER and _inside and _floor_of(c.y) >= 2 and _rng.randf() < 0.7:
		# Higher up, two laser arms turn on the hub: twice as often to dodge.
		node.arms = 2
	if style == P.LADDER:
		node.ladder_foot = extra.foot - c
	if style == P.MUSHROOM:
		node.bounce_height = _m().bounce_height
	node.set_meta("route_index", _count)
	_add(node)
	var entry := {"style": style, "c": c, "r": r, "head": _head(style), "id": _count, "node": node}
	if extra.has("rc"):
		entry.rc = extra.rc
	if extra.has("far"):
		entry.far = extra.far
		entry.c_end = extra.far
		_plats.append({"style": style, "c": (c + extra.far) * 0.5, "r": r, "head": entry.head, "id": _count})
		_plats.append({"style": style, "c": extra.far, "r": r, "head": entry.head, "id": _count})
	for s in extra.get("samples", []):
		_plats.append({"style": style, "c": s, "r": 1.0, "head": entry.head, "id": _count})
	_plats.append(entry)
	_count += 1
	return entry


func _add(node: Node) -> void:
	node.set_meta(GEN_META, true)
	if floors > 0:
		node.set_meta("spell_group", _group)
	add_child(node)
	if _owner:
		node.owner = _owner


## A laser fence across the jump from `prev` onto `to` (a LASER platform).
func _add_gate(prev: Dictionary, to: Dictionary) -> void:
	var a: Vector3 = prev.get("c_end", prev.c)
	var b: Vector3 = to.c
	var flat := Vector3(b.x - a.x, 0.0, b.z - a.z)
	var along := flat.normalized()
	var ea := a + along * float(prev.r)
	var eb := b - along * float(to.r)
	var mid := (ea + eb) * 0.5
	var low := minf(a.y, b.y)
	mid.y = low
	var gate := LaserGate.new()
	gate.name = "Gate_%02d" % to.id
	gate.basis = Basis.looking_at(along, Vector3.UP)
	gate.position = mid
	gate.bottom = -1.2
	gate.top = maxf(a.y, b.y) - low + 2.7
	gate.width = 2.6
	if _gates > 0 and _rng.randf() < 0.45:
		# A beam that sweeps side to side across the jump: go while it's over at one side.
		gate.mode = LaserGate.Mode.SWING
		gate.width = 3.6
	gate.color_seed = seed + _gates * 3
	gate.respawn_at = a
	_gates += 1
	_add(gate)
	var plat := to.node as ClimbPlatform
	plat.gate_path = NodePath("../" + gate.name)


## The lowest spell group still hidden is revealed when she reaches its entry.
## Returns how many spell groups this climb has.
func spell_groups() -> int:
	var n := 0
	for c in get_children():
		if c.has_meta("spell_group"):
			n = maxi(n, int(c.get_meta("spell_group")) + 1)
	return n


## Every generated node in spell group `g`, in the order they were built
## (which is climbing order).
func group_nodes(g: int) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for c in get_children():
		if c is Node3D and int(c.get_meta("spell_group", -1)) == g:
			out.append(c)
	return out


## Local position she has to reach to open spell group `g`: the lantern
## balcony that ends the floor below (group 0 opens at the first stump).
func group_entry(g: int) -> Vector3:
	var r := route()
	if g <= 0 or r.is_empty():
		return r[0].position if not r.is_empty() else Vector3.ZERO
	var best := Vector3.INF
	for plat in r:
		if plat.style == P.CHECKPOINT and int(plat.get_meta("spell_group", -1)) == g - 1:
			best = plat.position
	return best


func _finish(prev: Dictionary, ang: float, remaining: float) -> void:
	var top := _landmark.climb_top
	var from: Vector3 = prev.get("c_end", prev.c)
	var deck := ClimbPlatform.new()
	deck.name = "Deck"
	deck.style = P.DECK
	deck.radius = _landmark.deck_radius
	deck.inner_radius = _landmark.deck_inner_radius()
	if _inside:
		deck.radius = _landmark.deck_radius + 0.15
		deck.rail_inside = true
	var arrive := atan2(from.z, from.x)
	deck.gaps = PackedFloat32Array([arrive])
	deck.position = Vector3(0, top, 0)
	deck.look = _cur_look
	deck.set_meta("route_index", _count)
	_add(deck)
	var land := _polar(arrive, (_landmark.deck_radius + deck.inner_radius) * 0.5, top)
	var last_gap: float = _dist_xz(from) - prev.r - _landmark.deck_radius
	if _inside:
		last_gap = deck.inner_radius - _dist_xz(from) - prev.r
	report.append({"from": prev.id, "to": _count, "rise": remaining, "gap": last_gap,
		"limit_rise": _m().jump_height, "limit_gap": _m().reach(remaining)})
	_arc_coins(prev, {"c": land, "r": 0.5}, _m().jump_height)
	_count += 1
	var ca := arrive + float(direction) * 1.15
	var cr := (_landmark.deck_radius + deck.inner_radius) * 0.5 + 0.3
	if reward == 2:
		var trio_node := ChestTrio.new()
		trio_node.name = "ChestTrio"
		trio_node.flag = chest_flag
		cr = (_landmark.deck_radius + deck.inner_radius) * 0.5
		trio_node.position = _polar(ca, cr, top)
		# Face out from the tower and curve the row round the balcony.
		trio_node.rotation.y = atan2(cos(ca), sin(ca))
		trio_node.arc_radius = cr
		if _inside:
			# Inside: face the middle, where she arrives from (a fanned row
			# whose ends sit back toward the wall, following the balcony).
			ca = arrive + float(direction) * 0.85
			trio_node.position = _polar(ca, cr - 0.3, top)
			trio_node.rotation.y = atan2(-cos(ca), -sin(ca))
			trio_node.arc_radius = 0.0
			_add(trio_node)
			# A magic portal further round takes her back down to the door.
			var portal := MagicPortal.new()
			portal.name = "TopPortal"
			var pa := arrive + float(direction) * 2.1
			portal.position = _polar(pa, cr, top)
			portal.rotation.y = atan2(-cos(pa), -sin(pa))
			_add(portal)
			return
		_add(trio_node)
		return
	if reward == 1:
		var yarn := GoldenYarn.new()
		yarn.name = "GoldenYarn_Top"
		yarn.position = _polar(ca, cr - 0.3, top) + Vector3.UP * 1.0
		_add(yarn)
		return
	var chest := TreasureChest.new()
	chest.name = "TreasureChest"
	chest.flag = chest_flag
	chest.position = _polar(ca, cr, top)
	# Face the deck entrance so the kitten sees the clasp as she arrives.
	var to_entry := land - chest.position
	chest.rotation.y = atan2(to_entry.x, to_entry.z)
	_add(chest)


func _record_hop(from: Dictionary, to: Dictionary, peak: float, comfort: float) -> void:
	var start: Vector3 = from.get("c_end", from.c)
	var hd := _dist_xz2(start, to.c)
	var gap: float = hd - from.r - to.r
	var rise: float = to.c.y - start.y
	var limit_rise := peak
	var limit_gap := _m().reach(rise, peak)
	if to.style == P.LADDER:
		# Not a jump: she climbs the ladder.
		limit_rise = rise
		limit_gap = 1.0
	report.append({"from": from.id, "to": to.id, "style": to.style, "rise": rise, "gap": gap,
		"limit_rise": limit_rise, "limit_gap": limit_gap, "comfort": comfort})


# ---------------------------------------------------------------------------
# Rewards
# ---------------------------------------------------------------------------

func _coin(p: Vector3) -> void:
	var coin := FishCoin.new()
	coin.name = "Coin_%03d" % _coin_count()
	coin.persistent = not regenerate_on_load
	coin.position = p
	_add(coin)


func _coin_count() -> int:
	var n := 0
	for c in get_children():
		if c is FishCoin:
			n += 1
	return n


func _arc_coins(from: Dictionary, to: Dictionary, peak: float) -> void:
	var a: Vector3 = from.get("c_end", from.c)
	var b: Vector3 = to.c
	var lift := clampf(maxf(b.y - a.y, 0.0) + 0.8, 0.9, peak * 0.8)
	# (On a short hop they would be stuck in each other.)
	var apart := clampf(0.75 / maxf(_dist_xz2(a, b), 0.1), 0.25, 0.6)
	for s: float in [0.55 - apart, 0.55, 0.55 + apart]:
		var p := a.lerp(b, s)
		var k := clampf(s, 0.0, 1.0)
		p.y = lerpf(a.y, b.y, k) + 4.0 * k * (1.0 - k) * lift + 0.6
		_coin(p)


func _leaf_coins(leaf: Dictionary) -> void:
	for s in [0.25, 0.5, 0.75]:
		_coin(leaf.c.lerp(leaf.far, s) + Vector3.UP * 0.9)


func _column_coins(mush: Dictionary) -> void:
	for k in 3:
		_coin(mush.c + Vector3.UP * (1.6 + k * 1.1))


## Coins along a bridge, at hop height over the hurdles.
func _bridge_coins(bridge: Dictionary) -> void:
	var span: Vector3 = bridge.far - bridge.c
	var length := span.length()
	var k := 1.5
	while k < length - 1.0:
		_coin(bridge.c + span * (k / length) + Vector3.UP * 0.9)
		k += 2.2


## The climb at the foot of a ladder, and coins up it.
func _add_ladder(placed: Dictionary, ledge: Dictionary) -> void:
	var climb := LadderClimb.new()
	climb.name = "Ladder_%02d" % ledge.id
	climb.position = placed.foot
	climb.height = float(placed.rise)
	climb.face = placed.along
	_add(climb)
	(ledge.node as ClimbPlatform).ladder_path = NodePath("../" + climb.name)
	var up := 1.0
	while up < float(placed.rise) - 0.3:
		_coin(placed.foot - placed.along * 0.36 + Vector3.UP * (up + 0.5))
		up += 1.1


func _add_checkpoint(plat: Dictionary) -> void:
	var cp := Checkpoint.new()
	cp.name = "Checkpoint_%02d" % plat.id
	cp.position = plat.c
	var out := Vector3(plat.c.x, 0.0, plat.c.z).normalized()
	cp.post_offset = out * (plat.r - 0.35)
	_add(cp)


## An optional detour: two swing seats out into the open air with a Golden Yarn Ball.
func _side_branch(from: Dictionary, dir: float) -> bool:
	var m := _m()
	var out := Vector3(from.c.x, 0.0, from.c.z).normalized()
	if _inside:
		# Inside, "out into the open air" means in over the middle.
		out = -out
	var side := out.rotated(Vector3.UP, -dir * 0.6)
	var comfort := minf(comfort_end + 0.08, 0.85)
	var pts: Array[Dictionary] = []
	var cur := from
	for k in 2:
		var rise := m.jump_height * comfort * 0.45
		var gap := m.reach(rise) * comfort * 0.8
		var r := 0.95
		var c: Vector3 = cur.c + side * (gap + cur.r + r) + Vector3.UP * rise
		var cand := {"style": P.HANGING, "c": c, "r": r, "head": _head(P.HANGING), "rise": rise, "gap": gap}
		if not _clear(cand, cur):
			return false
		pts.append(cand)
		cur = cand
	for k in pts.size():
		var cand: Dictionary = pts[k]
		var node := ClimbPlatform.new()
		node.name = "Side_%02d_%d" % [from.id, k]
		node.style = P.HANGING
		node.radius = cand.r
		node.position = cand.c
		node.to_axis = -out
		node.look = _cur_look
		node.color_seed = seed * 1000 + from.id * 10 + k
		node.set_meta("side_of", from.id)
		_add(node)
		cand.id = -100 - from.id * 10 - k
		_plats.append(cand)
	var yarn := GoldenYarn.new()
	_side_count += 1
	# Re-rolled climbs name their side yarn by order, so it's only found once.
	yarn.name = ("GoldenYarn_Side%d" % _side_count) if regenerate_on_load else ("GoldenYarn_%02d" % from.id)
	yarn.position = pts[-1].c + Vector3.UP * 1.0
	_add(yarn)
	return true


# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

func _polar(a: float, r: float, y: float) -> Vector3:
	return Vector3(cos(a) * r, y, sin(a) * r)


func _dist_xz(p: Vector3) -> float:
	return Vector2(p.x, p.z).length()


func _dist_xz2(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Plain-text table of every hop and how close it is to the kitten's limits.
func describe() -> String:
	var s := "hop  style        rise   max    gap   max\n"
	for h in report:
		s += "%3d  %-11s %5.2f %5.2f  %5.2f %5.2f\n" % [h.to, ClimbPlatform.Style.keys()[h.get("style", P.DECK)],
			h.rise, h.limit_rise, h.gap, h.limit_gap]
	return s

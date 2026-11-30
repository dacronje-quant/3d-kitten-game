class_name ClimbBot
extends Node
## Plays a route with the real player controller and physics, the way a kid
## would: run to the edge, jump, steer toward the next platform, wait for moving
## leaves. `-- --bot` uses it to prove a generated climb can actually be beaten;
## `-- --extrastest` runs it over hand-placed routes (the roof, the sea rocks).

signal finished(success: bool)

var player: KittenPlayer
var time_limit := 300.0
var label := "climb"

## Waypoints in order: ClimbPlatforms or plain Node3D markers (meta "radius").
var route: Array[Node3D] = []
## Returns true once the route's goal is reached (chest opened, yarn taken, ...).
var goal: Callable
var index := 0
var elapsed := 0.0
var done := false

var _best_index := 0
var _log_timer := 0.0
var _t0 := 0


var _axis_node: Landmark
var _stuck_t := 0.0
var _stuck_p := Vector3.ZERO


## Climb a ClimbPath up to its chest.
func start(p: KittenPlayer, climb: ClimbPath) -> void:
	_axis_node = climb.landmark()
	var pts: Array[Node3D] = []
	for plat in climb.route():
		pts.append(plat)
	var chest := climb.chest()
	if chest:
		chest.set_meta("radius", 1.2)
		pts.append(chest)
		start_route(p, pts, func() -> bool: return chest.is_open())
		return
	var trio := climb.trio()
	if trio:
		var m0 := Node3D.new()
		climb.add_child(m0)
		m0.global_position = trio.global_position
		m0.set_meta("radius", 1.1)
		pts.append(m0)
		start_route(p, pts, func() -> bool: return trio.is_open())
		return
	var yarn := climb.top_yarn()
	if yarn:
		var m := Node3D.new()
		climb.add_child(m)
		m.global_position = yarn.global_position + Vector3.DOWN * 1.0
		m.set_meta("radius", 0.7)
		pts.append(m)
	start_route(p, pts, func() -> bool: return yarn == null or not is_instance_valid(yarn) or yarn.get("_taken"))


func start_route(p: KittenPlayer, pts: Array[Node3D], goal_reached: Callable) -> void:
	player = p
	route = pts
	goal = goal_reached
	player.ai_active = true
	index = 0
	elapsed = 0.0
	done = false
	_best_index = 0
	_t0 = Time.get_ticks_msec()


func _physics_process(delta: float) -> void:
	if done or player == null:
		return
	elapsed += delta
	if goal.call():
		_finish(true)
		return
	if elapsed > time_limit:
		_finish(false)
		return

	var p := player.global_position
	_log_timer -= delta
	if _log_timer <= 0.0:
		_log_timer = 5.0
		var tn := route[index] if index < route.size() else null
		var tp := tn as ClimbPlatform
		var under := player.floor_collider() as ClimbPlatform
		print("bot %s t=%.0fs target %d/%d %s pos=(%.1f, %.1f, %.1f) on=%s tgt=%s falls=%d" % [label, elapsed,
			index, route.size(), ClimbPlatform.Style.keys()[tp.style] if tp else "-", p.x, p.y, p.z,
			ClimbPlatform.Style.keys()[under.style] if under else "-", tn.global_position.snappedf(0.1) if tn else Vector3.ZERO, player.falls])
	var on_floor := player.is_on_floor()
	var floor_col: Object = player.floor_collider() if on_floor else null
	if on_floor:
		var k := _arrived_index(p, floor_col)
		if k >= 0 and k + 1 != index:
			index = k + 1
			_best_index = maxi(_best_index, index)
		elif k < 0 and not (floor_col is ClimbPlatform) and route.size() > 0 and p.y < _landing_point(route[0]).y - 0.2:
			# Back on the ground after a fall: take the lantern back up if it's
			# offered (like a kid tapping the lantern button), else start again
			# from the first waypoint.
			index = 0
			if player.can_return_to_lantern():
				player.ai_action = true
	if index >= route.size():
		player.ai_move = Vector3.ZERO
		player.ai_jump = false
		return
	var tgt := route[index]
	var plat := tgt as ClimbPlatform
	var dest := _landing_point(tgt)
	var to := dest - p
	var flat := Vector3(to.x, 0.0, to.z)
	var dist := flat.length()
	var dir := flat.normalized() if dist > 0.01 else Vector3.ZERO

	if not on_floor:
		# Steer toward the landing point, easing off once above it.
		player.ai_move = dir * clampf(dist / 1.2, 0.0, 1.0)
		player.ai_jump = player.velocity.y > 0.0
		return

	player.ai_jump = false
	if not (floor_col is ClimbPlatform):
		dir = _around_landmark(p, dest, dir)
	var standing: ClimbPlatform = floor_col as ClimbPlatform
	var edge_gap := dist - _radius_of(tgt) * 0.5
	var rise := dest.y - p.y
	var limit := player.metrics.reach(clampf(rise, -10.0, player.metrics.jump_height * 0.98)) * 0.85
	if plat and plat.style == ClimbPlatform.Style.BLINK and not plat.will_be_solid(0.9):
		# Wait for the blinking platform to come back.
		player.ai_move = Vector3.ZERO
		return
	if plat and plat.travel != Vector3.ZERO:
		# Moving leaf: wait until it will be close when we land.
		var future := _leaf_future(plat, 0.6)
		var f := future - p
		var fdist := Vector2(f.x, f.z).length() - plat.radius * 0.5
		var frise := future.y - p.y
		var wait_limit := minf(limit, 2.2) if plat.style == ClimbPlatform.Style.LEAF else limit
		if fdist > wait_limit or frise > player.metrics.jump_height * 0.8:
			# Wait for it at the edge nearest its resting spot (where the jump was measured).
			var rest := (plat.get_parent() as Node3D).global_transform * plat.position_at(0.0) - p
			var d0 := Vector3(rest.x, 0.0, rest.z).normalized()
			player.ai_move = d0 * 0.45 if standing and not _at_edge(p, d0) else Vector3.ZERO
			return
		dir = Vector3(f.x, 0.0, f.z).normalized()
	elif standing and standing.travel != Vector3.ZERO and (edge_gap - standing.radius > limit or rise > player.metrics.jump_height * 0.85):
		# Riding a leaf or lift: stay put until the next platform is in reach
		# (a lift has to carry her up before the hop is low enough).
		player.ai_move = Vector3.ZERO
		return
	player.ai_move = dir
	# Wedged against something on the ground? Hop.
	if standing == null and p.distance_to(_stuck_p) < 0.05:
		_stuck_t += get_physics_process_delta_time()
		if _stuck_t > 1.5:
			_stuck_t = 0.0
			player.ai_jump = true
			player.ai_move = dir.rotated(Vector3.UP, randf_range(-1.2, 1.2))
			return
	else:
		_stuck_t = 0.0
	_stuck_p = p
	var at_edge := _at_edge(p, dir)
	var close := edge_gap < 0.9 and standing == null and rise > 0.3
	if ((at_edge or close) and rise > -0.5) or (at_edge and edge_gap < limit):
		player.ai_jump = true


func _arrived_index(p: Vector3, floor_col: Object) -> int:
	if floor_col is ClimbPlatform:
		var k := route.find(floor_col)
		if k >= 0:
			return k
	for k in route.size():
		var n := route[k]
		if n is ClimbPlatform:
			continue
		var q := _landing_point(n)
		if Vector2(p.x - q.x, p.z - q.z).length() < _radius_of(n) and absf(p.y - q.y) < 1.0:
			return k
	return -1


func _radius_of(n: Node3D) -> float:
	var plat := n as ClimbPlatform
	if plat == null:
		return float(n.get_meta("radius", 0.9))
	if plat.style == ClimbPlatform.Style.DECK:
		return 1.0
	return plat.radius


func _landing_point(n: Node3D) -> Vector3:
	var plat := n as ClimbPlatform
	if plat and plat.style == ClimbPlatform.Style.DECK:
		var arrive: float = plat.gaps[0] if plat.gaps.size() > 0 else 0.0
		var r := (plat.radius + plat.inner_radius) * 0.5
		return plat.global_transform * Vector3(cos(arrive) * r, 0.0, sin(arrive) * r)
	return n.global_position


func _leaf_future(plat: ClimbPlatform, dt: float) -> Vector3:
	var parent := plat.get_parent() as Node3D
	return parent.global_transform * plat.position_at(plat.ride_time() + dt)


## True if there's no floor a little way ahead (she's at the edge).
func _at_edge(p: Vector3, dir: Vector3) -> bool:
	if dir == Vector3.ZERO:
		return false
	var ahead := p + dir * (player.metrics.capsule_radius + 0.15) + Vector3.UP * 0.3
	var q := PhysicsRayQueryParameters3D.create(ahead, ahead + Vector3.DOWN * 0.9, Layers.WORLD | Layers.PLATFORM, [player.get_rid()])
	return player.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _finish(success: bool) -> void:
	done = true
	player.ai_move = Vector3.ZERO
	player.ai_jump = false
	print("BOT %s %s in %.1fs  reached waypoint %d/%d  falls=%d  coins=%d  yarn=%d" % [
		label, "SUCCESS" if success else "FAILED", elapsed, _best_index, route.size(), player.falls, Game.coins, Game.yarn])
	finished.emit(success)


## On the ground, walk round the landmark instead of into it.
func _around_landmark(p: Vector3, dest: Vector3, dir: Vector3) -> Vector3:
	if _axis_node == null or dir == Vector3.ZERO:
		return dir
	var c := _axis_node.global_position
	var h := p.y - c.y
	var core := _axis_node.climb_radius(maxf(h, 0.0)) + 0.8
	var a := Vector2(p.x - c.x, p.z - c.z)
	var b := Vector2(dest.x - c.x, dest.z - c.z)
	var ab := b - a
	var t := clampf(-a.dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
	if (a + ab * t).length() > core or t <= 0.0 or t >= 1.0:
		return dir
	# Go the short way round: along the tangent on the side the target is.
	var out := Vector3(a.x, 0.0, a.y).normalized()
	var tangent := Vector3.UP.cross(out)
	if tangent.dot(dest - p) < 0.0:
		tangent = -tangent
	return (tangent + out * 0.35).normalized()

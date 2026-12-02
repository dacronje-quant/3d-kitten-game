class_name RaceObstacles
extends RefCounted
## 7 lightweight Fall Guys-inspired obstacle primitives shared across all 9
## Whisker Isles Paw Prix courses:
##   1. RaceDoorRow       (breakaway paper-ribbon doors vs solid boing doors)
##   2. RaceBumper        (pinball posts, swinging pendulums, single/dual sweepers)
##   3. RaceRollerSpawner (rolling acorns, beach balls, snowballs, boulders, stars)
##   4. RaceTilter        (rotating bamboo log rollers & balanced see-saws)
##   5. RaceTileGrid      (Tip-Toe bog, 5-layer Arcane Hex-A-Gone, 8-petal Music-Box stage)
##   6. RaceZone          (speed boost, wind fan, slippery ice, score rings, teleporter, bounce pad, checkpoint, finish/crown)
##   7. RaceGateWall      (Gate Crash vertically sliding walls)


# ---------------------------------------------------------------------------
# 1. RaceDoorRow — Breakaway Doors (Home Meadow Door Dash)
# ---------------------------------------------------------------------------
class RaceDoorRow extends Node3D:
	var door_count := 4
	var total_width := 10.4
	var door_height := 2.7
	var real_count := 2
	var frame_color := Color(0.96, 0.94, 0.88)
	var door_color := Color(0.96, 0.56, 0.62)
	var trim_color := Color(1.0, 0.84, 0.34)
	var doors: Array[Dictionary] = []

	func _ready() -> void:
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		var real_indices: Array[int] = []
		var pool: Array[int] = []
		for i in door_count:
			pool.append(i)
		for _k in mini(real_count, door_count):
			var pick := rng.randi() % pool.size()
			real_indices.append(pool[pick])
			pool.remove_at(pick)

		var step := total_width / float(door_count)
		var door_w := step - 0.34
		var mk_frame := MeshKit.new()
		# Frame pillars & overhead crossbar.
		for i in door_count + 1:
			var px := -total_width * 0.5 + float(i) * step
			mk_frame.box(Transform3D(Basis.IDENTITY, Vector3(px, door_height * 0.5, 0)), Vector3(0.32, door_height + 0.2, 0.42), frame_color)
		mk_frame.box(Transform3D(Basis.IDENTITY, Vector3(0, door_height + 0.18, 0)), Vector3(total_width + 0.5, 0.36, 0.48), frame_color, trim_color)
		mk_frame.make_instance(self, "DoorFrame")

		var frame_body := StaticBody3D.new()
		frame_body.collision_layer = Layers.WORLD
		frame_body.collision_mask = 0
		for i in door_count + 1:
			var px := -total_width * 0.5 + float(i) * step
			var cs := CollisionShape3D.new()
			var b := BoxShape3D.new()
			b.size = Vector3(0.32, door_height + 0.2, 0.42)
			cs.shape = b
			cs.position = Vector3(px, door_height * 0.5, 0)
			frame_body.add_child(cs)
		add_child(frame_body)

		for i in door_count:
			var cx := -total_width * 0.5 + (float(i) + 0.5) * step
			var is_real := real_indices.has(i)
			var panel := Node3D.new()
			panel.position = Vector3(cx, 0, 0)
			add_child(panel)
			var mk := MeshKit.new()
			var col := door_color if (i % 2 == 0) else door_color.lerp(trim_color, 0.35)
			mk.box(Transform3D(Basis.IDENTITY, Vector3(0, door_height * 0.5, 0)), Vector3(door_w, door_height - 0.08, 0.20), col)
			mk.box(Transform3D(Basis.IDENTITY, Vector3(0, door_height * 0.5, 0)), Vector3(door_w * 0.65, 0.24, 0.24), Color.WHITE)
			mk.make_instance(panel, "DoorLeaf")

			var solid_body: StaticBody3D = null
			if not is_real:
				solid_body = StaticBody3D.new()
				solid_body.collision_layer = Layers.WORLD
				solid_body.collision_mask = 0
				var cs := CollisionShape3D.new()
				var b := BoxShape3D.new()
				b.size = Vector3(door_w, door_height, 0.28)
				cs.shape = b
				cs.position = Vector3(0, door_height * 0.5, 0)
				solid_body.add_child(cs)
				panel.add_child(solid_body)

			var area := Area3D.new()
			area.collision_layer = 0
			area.collision_mask = Layers.PLAYER
			area.monitorable = false
			var acs := CollisionShape3D.new()
			var ab := BoxShape3D.new()
			ab.size = Vector3(door_w * 0.92, door_height, 0.95)
			acs.shape = ab
			acs.position = Vector3(0, door_height * 0.5, 0)
			area.add_child(acs)
			panel.add_child(area)

			var info := {
				"panel": panel,
				"x": cx,
				"is_real": is_real,
				"broken": false,
				"wobble": 0.0,
				"width": door_w,
			}
			doors.append(info)
			var idx := i
			area.body_entered.connect(func(body: Node) -> void:
				if body is KittenPlayer:
					_on_hit(idx, body as KittenPlayer))

	func _on_hit(idx: int, p: KittenPlayer) -> void:
		var d: Dictionary = doors[idx]
		if bool(d.broken):
			return
		var panel: Node3D = d.panel
		if bool(d.is_real):
			break_door(idx)
		else:
			d.wobble = 1.0
			var away := Vector3(0, 0, 1) if p.global_position.z >= panel.global_position.z else Vector3(0, 0, -1)
			p.apply_knockback(away * 5.2 + Vector3.UP * 2.8, false)

	func break_door(idx: int) -> void:
		if idx < 0 or idx >= doors.size():
			return
		var d: Dictionary = doors[idx]
		if bool(d.broken) or not bool(d.is_real):
			return
		d.broken = true
		var panel: Node3D = d.panel
		Sfx.play("pop", panel.global_position, randf_range(0.95, 1.18))
		var tw := panel.create_tween().set_parallel(true)
		tw.tween_property(panel, "rotation:x", -1.45, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(panel, "scale", Vector3(1.0, 0.12, 1.0), 0.24)
		tw.chain().tween_callback(func() -> void:
			if is_instance_valid(panel):
				panel.visible = false)

	func get_open_door_x() -> float:
		for d in doors:
			if bool(d.is_real):
				return float(d.x)
		return 0.0

	func _process(delta: float) -> void:
		for d in doors:
			var w := float(d.wobble)
			if w > 0.0:
				w = maxf(0.0, w - delta * 3.5)
				d.wobble = w
				var panel: Node3D = d.panel
				if is_instance_valid(panel):
					panel.rotation.x = sin(w * 24.0) * 0.18 * w


# ---------------------------------------------------------------------------
# 2. RaceBumper — Post Bumpers, Swinging Pendulums, Single & Dual Sweepers
# ---------------------------------------------------------------------------
class RaceBumper extends Node3D:
	enum Mode { POST, PENDULUM, SWEEPER }

	var mode: Mode = Mode.POST
	var radius := 0.85
	var height := 1.4
	var arm_length := 4.4
	var swing_amp := 1.05
	var swing_speed := 2.1
	var spin_speed := 1.5
	var upper_spin_speed := -0.78
	var has_upper_bar := false
	var bar_height := 0.42
	var upper_bar_height := 1.62
	var speed_mult := 1.0
	var primary_color := Color(1.0, 0.44, 0.62)
	var secondary_color := Color(1.0, 0.84, 0.30)
	var phase := 0.0

	var _visual: Node3D
	var _lower_arm: Node3D
	var _upper_arm: Node3D
	var _pendulum_piv: Node3D
	var _t := 0.0
	var _squash := 0.0
	var _lower_ang := 0.0
	var _upper_ang := 0.0

	func _ready() -> void:
		_t = phase
		match mode:
			Mode.POST:
				_build_post()
			Mode.PENDULUM:
				_build_pendulum()
			Mode.SWEEPER:
				_build_sweeper()

	func _build_post() -> void:
		_visual = Node3D.new()
		add_child(_visual)
		var mk := MeshKit.new()
		mk.cylinder(Transform3D(Basis.IDENTITY, Vector3.ZERO), radius * 0.92, radius, height * 0.72, 16, primary_color)
		mk.dome(Transform3D(Basis.IDENTITY, Vector3(0, height * 0.72, 0)), radius, radius * 0.55, primary_color.lightened(0.14), 6, 16, secondary_color)
		mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, height * 0.36, 0)), radius * 1.04, radius * 1.04, 0.18, 16, secondary_color)
		mk.make_instance(_visual, "PostMesh")

		var body := StaticBody3D.new()
		body.collision_layer = Layers.WORLD
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = radius * 0.88
		cyl.height = height
		cs.shape = cyl
		cs.position = Vector3(0, height * 0.5, 0)
		body.add_child(cs)
		add_child(body)

		var area := Area3D.new()
		area.collision_layer = 0
		area.collision_mask = Layers.PLAYER
		area.monitorable = false
		var acs := CollisionShape3D.new()
		var ac := CylinderShape3D.new()
		ac.radius = radius + 0.36
		ac.height = height + 0.4
		acs.shape = ac
		acs.position = Vector3(0, height * 0.5, 0)
		area.add_child(acs)
		add_child(area)
		area.body_entered.connect(func(b: Node) -> void:
			if b is KittenPlayer:
				var p := b as KittenPlayer
				var out := p.global_position - global_position
				out.y = 0.0
				out = out.normalized() if out.length() > 0.05 else Vector3.BACK
				_squash = 1.0
				p.apply_knockback(out * 7.8 + Vector3.UP * 3.8, false))

	func _build_pendulum() -> void:
		var arch_h := arm_length + 1.15
		var mk := MeshKit.new()
		for sx: float in [-1.0, 1.0]:
			mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(sx * 4.8, 0, 0)), 0.28, 0.24, arch_h, 8, secondary_color.darkened(0.2))
		mk.box(Transform3D(Basis.IDENTITY, Vector3(0, arch_h, 0)), Vector3(10.0, 0.4, 0.5), secondary_color)
		mk.make_instance(self, "PendulumArch")

		_pendulum_piv = Node3D.new()
		_pendulum_piv.position = Vector3(0, arch_h - 0.1, 0)
		add_child(_pendulum_piv)
		var pmk := MeshKit.new()
		pmk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -arm_length, 0)), 0.11, 0.11, arm_length, 8, Color(0.86, 0.78, 0.62))
		pmk.sphere(Transform3D(Basis.IDENTITY, Vector3(0, -arm_length, 0)), radius, primary_color, 8, 14, 0.04, 0.0, 1.0, secondary_color)
		pmk.make_instance(_pendulum_piv, "PendulumBob")

	func _build_sweeper() -> void:
		var hub_h := upper_bar_height + 0.65 if has_upper_bar else bar_height + 0.65
		var mk := MeshKit.new()
		mk.cylinder(Transform3D(Basis.IDENTITY, Vector3.ZERO), 0.78, 0.64, hub_h, 16, secondary_color)
		mk.dome(Transform3D(Basis.IDENTITY, Vector3(0, hub_h, 0)), 0.68, 0.42, secondary_color.lightened(0.2), 6, 14)
		mk.make_instance(self, "SweeperHub")

		var hbody := StaticBody3D.new()
		hbody.collision_layer = Layers.WORLD
		hbody.collision_mask = 0
		var hcs := CollisionShape3D.new()
		var hcyl := CylinderShape3D.new()
		hcyl.radius = 0.72
		hcyl.height = hub_h
		hcs.shape = hcyl
		hcs.position = Vector3(0, hub_h * 0.5, 0)
		hbody.add_child(hcs)
		add_child(hbody)

		_lower_arm = Node3D.new()
		_lower_arm.position = Vector3(0, bar_height, 0)
		add_child(_lower_arm)
		var lmk := MeshKit.new()
		lmk.cylinder(Transform3D(Basis(Vector3.FORWARD, -PI * 0.5), Vector3(0.4, 0, 0)), 0.22, 0.22, arm_length, 10, primary_color)
		lmk.sphere(Transform3D(Basis.IDENTITY, Vector3(arm_length + 0.4, 0, 0)), 0.28, Color.WHITE, 6, 10)
		lmk.make_instance(_lower_arm, "LowerBar")

		if has_upper_bar:
			_upper_arm = Node3D.new()
			_upper_arm.position = Vector3(0, upper_bar_height, 0)
			add_child(_upper_arm)
			var umk := MeshKit.new()
			umk.cylinder(Transform3D(Basis(Vector3.FORWARD, -PI * 0.5), Vector3(0.4, 0, 0)), 0.20, 0.20, arm_length * 0.96, 10, secondary_color)
			umk.sphere(Transform3D(Basis.IDENTITY, Vector3(arm_length * 0.96 + 0.4, 0, 0)), 0.26, Color.WHITE, 6, 10)
			umk.make_instance(_upper_arm, "UpperBar")

	func lower_angle() -> float:
		return _lower_ang

	func upper_angle() -> float:
		return _upper_ang

	func check_bar_hit(world_pos: Vector3, jump_clear_y := 0.78) -> Dictionary:
		var local := to_local(world_pos)
		var rho := Vector2(local.x, local.z).length()
		if rho < 0.75 or rho > arm_length + 0.65:
			return {"hit": false}
		var phi := atan2(local.z, local.x)
		var half := 0.44 / maxf(rho, 0.6)
		# Lower bar check (safe once paws are above bar_height + 0.36).
		if local.y > bar_height - 0.55 and local.y < bar_height + jump_clear_y * 0.52:
			if absf(wrapf(_lower_ang - phi, -PI, PI)) < half:
				var tang := Vector3(-sin(_lower_ang), 0.0, cos(_lower_ang)) * signf(spin_speed)
				return {"hit": true, "impulse": (tang * 6.8 + Vector3(local.x, 0, local.z).normalized() * 3.0 + Vector3.UP * 4.2)}
		# Upper overhead bar check (hits if you jump right into it!).
		if has_upper_bar and local.y > upper_bar_height - 0.85 and local.y < upper_bar_height + 0.45:
			if absf(wrapf(_upper_ang - phi, -PI, PI)) < half:
				var tang2 := Vector3(-sin(_upper_ang), 0.0, cos(_upper_ang)) * signf(upper_spin_speed)
				return {"hit": true, "impulse": (tang2 * 6.4 + Vector3(local.x, 0, local.z).normalized() * 2.5 + Vector3.UP * 2.2)}
		return {"hit": false}

	func _physics_process(delta: float) -> void:
		var easy := 0.76 if Game.is_easy_mode() else 1.0
		_t += delta * easy * speed_mult
		if _squash > 0.0 and _visual:
			_squash = maxf(0.0, _squash - delta * 4.0)
			var s := sin(_squash * PI * 2.0) * _squash * 0.24
			_visual.scale = Vector3(1.0 + s, 1.0 - s * 0.7, 1.0 + s)
		if mode == Mode.PENDULUM and _pendulum_piv:
			var ang := sin(_t * swing_speed) * swing_amp
			_pendulum_piv.rotation.z = ang
			var bob_world := _pendulum_piv.to_global(Vector3(0, -arm_length, 0))
			var p := get_tree().get_first_node_in_group("player") as KittenPlayer
			if p and p.activity == null and p.global_position.distance_to(bob_world) < radius + 0.52:
				var dir := (p.global_position - bob_world)
				dir.y = 0.0
				dir = dir.normalized() if dir.length() > 0.05 else Vector3.RIGHT
				p.apply_knockback(dir * 7.2 + Vector3.UP * 3.6, true)
		elif mode == Mode.SWEEPER:
			_lower_ang = wrapf(_lower_ang + spin_speed * easy * speed_mult * delta, -PI, PI)
			if _lower_arm:
				_lower_arm.rotation.y = -_lower_ang
			if has_upper_bar:
				_upper_ang = wrapf(_upper_ang + upper_spin_speed * easy * speed_mult * delta, -PI, PI)
				if _upper_arm:
					_upper_arm.rotation.y = -_upper_ang
			var p := get_tree().get_first_node_in_group("player") as KittenPlayer
			if p and p.activity == null:
				var res := check_bar_hit(p.global_position)
				if bool(res.hit):
					p.apply_knockback(global_basis * (res.impulse as Vector3), true)


# ---------------------------------------------------------------------------
# 3. RaceRollerSpawner — Rolling Acorns, Beach Balls, Snowballs, Boulders, Stars
# ---------------------------------------------------------------------------
class RaceRollerSpawner extends Node3D:
	var kind := "acorn"
	var count := 3
	var lanes: Array[float] = [-3.0, 0.0, 3.0]
	var start_local := Vector3(0, 3.6, -12.0)
	var end_local := Vector3(0, 0.6, 12.0)
	var speed := 8.5
	var ball_radius := 0.85
	var color_a := Color(0.76, 0.48, 0.24)
	var color_b := Color(0.44, 0.26, 0.12)
	var _rollers: Array[Dictionary] = []

	func _ready() -> void:
		for i in count:
			var n := Node3D.new()
			add_child(n)
			var mk := MeshKit.new()
			match kind:
				"beach_ball":
					mk.sphere(Transform3D.IDENTITY, ball_radius, Color.WHITE, 8, 12, 0.0, 0.0, 1.0, Color(0.24, 0.76, 0.98))
					mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -0.18, 0)), ball_radius * 1.02, ball_radius * 1.02, 0.36, 12, Color(0.98, 0.44, 0.52), false)
				"gold_star":
					mk.sphere(Transform3D.IDENTITY, ball_radius, Color(1.0, 0.82, 0.26), 6, 10, 0.14, float(i), 1.0, Color(0.96, 0.58, 0.14))
				"boulder":
					mk.sphere(Transform3D.IDENTITY, ball_radius, Color(0.56, 0.55, 0.48), 6, 10, 0.12, float(i) * 3.1, 1.0, Color(0.36, 0.56, 0.32))
				"snowball":
					mk.sphere(Transform3D.IDENTITY, ball_radius, Color(0.96, 0.99, 1.0), 8, 12, 0.06, float(i), 1.0, Color(0.76, 0.88, 0.98))
				"marshmallow":
					mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -ball_radius * 0.75, 0)), ball_radius * 0.85, ball_radius * 0.85, ball_radius * 1.5, 12, Color(1.0, 0.95, 0.98), true, 1, Color(1.0, 0.76, 0.88))
				_:
					mk.sphere(Transform3D.IDENTITY, ball_radius, color_a, 8, 12, 0.04, 0.0, 1.12, color_b)
					mk.dome(Transform3D(Basis.IDENTITY, Vector3(0, ball_radius * 0.42, 0)), ball_radius * 0.98, ball_radius * 0.55, color_b, 5, 12)
			mk.make_instance(n, "Roller_%d" % i)
			_rollers.append({
				"node": n,
				"u": float(i) / maxf(float(count), 1.0),
				"lane_idx": i % maxi(lanes.size(), 1),
			})

	func _physics_process(delta: float) -> void:
		var easy := 0.75 if Game.is_easy_mode() else 1.0
		var dist := maxf(start_local.distance_to(end_local), 1.0)
		var du := (speed * easy / dist) * delta
		var p := get_tree().get_first_node_in_group("player") as KittenPlayer
		for r in _rollers:
			var u := float(r.u) + du
			if u >= 1.0:
				u -= 1.0
				r.lane_idx = (int(r.lane_idx) + 1) % maxi(lanes.size(), 1)
			r.u = u
			var lx: float = lanes[int(r.lane_idx)] if not lanes.is_empty() else 0.0
			var pos := start_local.lerp(end_local, u) + Vector3(lx, ball_radius, 0.0)
			if kind == "beach_ball" or kind == "marshmallow":
				pos.y += absf(sin(u * PI * 4.0)) * 1.35
			var n: Node3D = r.node
			n.position = pos
			n.rotation.x += delta * speed * 1.6
			if p and p.activity == null and p.global_position.distance_to(n.global_position) < ball_radius + 0.48:
				var side := 1.0 if p.global_position.x >= n.global_position.x else -1.0
				p.apply_knockback(Vector3(side * 5.2, 3.6, 3.2), true)


# ---------------------------------------------------------------------------
# 4. RaceTilter — Rotating Bamboo Log Rollers & Balanced See-Saws
# ---------------------------------------------------------------------------
class RaceTilter extends AnimatableBody3D:
	enum Mode { LOG_ROLLER, SEESAW }

	var mode: Mode = Mode.LOG_ROLLER
	var length := 6.8
	var radius := 1.15
	var width := 3.6
	var spin_speed := 1.35
	var color := Color(0.46, 0.74, 0.34)
	var _angle := 0.0

	func _ready() -> void:
		sync_to_physics = true
		collision_layer = Layers.PLATFORM
		collision_mask = 0
		var mk := MeshKit.new()
		if mode == Mode.LOG_ROLLER:
			mk.cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, -length * 0.5)), radius, radius, length, 16, color, true, 3, color.lightened(0.14))
			for k in 4:
				var z := lerpf(-length * 0.4, length * 0.4, float(k) / 3.0)
				mk.cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, z - 0.12)), radius * 1.03, radius * 1.03, 0.24, 16, color.darkened(0.22), false)
			mk.make_instance(self, "LogMesh")
			var cs := CollisionShape3D.new()
			var cyl := CylinderShape3D.new()
			cyl.radius = radius
			cyl.height = length
			cs.shape = cyl
			cs.rotation.x = PI * 0.5
			add_child(cs)
		else:
			mk.box(Transform3D.IDENTITY, Vector3(width, 0.42, length), color, color.lightened(0.18))
			mk.make_instance(self, "SeesawMesh")
			var cs := CollisionShape3D.new()
			var b := BoxShape3D.new()
			b.size = Vector3(width, 0.42, length)
			cs.shape = b
			add_child(cs)

	func on_stood(p: Node) -> void:
		if not (p is Node3D):
			return
		var easy := 0.65 if Game.is_easy_mode() else 1.0
		var dt := get_physics_process_delta_time()
		if mode == Mode.LOG_ROLLER:
			(p as Node3D).global_position += global_basis.x * (spin_speed * radius * 0.95 * easy * dt)
		else:
			var local := to_local((p as Node3D).global_position)
			var tgt := clampf(-local.x / maxf(width * 0.5, 0.5) * 0.28, -0.28, 0.28)
			_angle = lerpf(_angle, tgt, clampf(dt * 4.0, 0.0, 1.0))

	func _physics_process(delta: float) -> void:
		var easy := 0.72 if Game.is_easy_mode() else 1.0
		if mode == Mode.LOG_ROLLER:
			rotation.z += spin_speed * easy * delta
		else:
			_angle = lerpf(_angle, 0.0, delta * 1.5)
			rotation.z = _angle


# ---------------------------------------------------------------------------
# 5. RaceTileGrid — Tip-Toe Bog, 5-Layer Arcane Hex-A-Gone & 8-Petal Music-Box
# ---------------------------------------------------------------------------
class RaceTileGrid extends Node3D:
	enum Mode { TIP_TOE, HEX_A_GONE, PETAL_STAGE }

	const HEX_LAYER_COLORS: Array[Color] = [
		Color(0.96, 0.78, 0.26),  # Layer 1 (Top): Library Gold
		Color(0.24, 0.84, 0.54),  # Layer 2: Potion Lab Emerald
		Color(0.26, 0.84, 0.98),  # Layer 3: Crystal Cave Cyan
		Color(0.46, 0.38, 0.94),  # Layer 4: Star Room Indigo
		Color(0.88, 0.58, 0.26),  # Layer 5 (Bottom): Clockwork Brass
	]

	var mode: Mode = Mode.HEX_A_GONE
	var cols := 5
	var rows := 6
	var tile_size := 2.2
	var hex_radius := 1.18
	var hex_rings := 3
	var layer_count := 5
	var layer_spacing := 4.8
	var petal_radius := 9.5

	# Shared tile table: {pos, layer, body, mesh, mat, state (0=solid,1=triggered,2=gone), timer, is_real, col}
	var tiles: Array[Dictionary] = []
	var _petal_timer := 10.0
	var _rng := RandomNumberGenerator.new()
	var _tip_path_centers: Array[Vector3] = []

	func _ready() -> void:
		_rng.randomize()
		match mode:
			Mode.TIP_TOE:
				_build_tip_toe()
			Mode.HEX_A_GONE:
				_build_hex_a_gone()
			Mode.PETAL_STAGE:
				_build_petal_stage()

	func _build_tip_toe() -> void:
		# Guaranteed connected path from row 0 to row rows-1.
		var real_map: Dictionary = {}
		var cx := _rng.randi() % cols
		for r in rows:
			real_map[Vector2i(cx, r)] = true
			if r < rows - 1:
				var shift := _rng.randi_range(-1, 1)
				var nxt := clampi(cx + shift, 0, cols - 1)
				if nxt != cx:
					real_map[Vector2i(nxt, r)] = true
				cx = nxt
				real_map[Vector2i(cx, r + 1)] = true
		var base_col := Color(0.56, 0.36, 0.84)
		for r in rows:
			var row_real_x := 0.0
			var row_real_n := 0
			for c_i in cols:
				var is_real := real_map.has(Vector2i(c_i, r))
				var lx := (float(c_i) - float(cols - 1) * 0.5) * (tile_size + 0.22)
				var lz := -float(r) * (tile_size + 0.22)
				if is_real:
					row_real_x += lx
					row_real_n += 1
				var tile := _make_box_tile(Vector3(lx, 0.0, lz), Vector3(tile_size, 0.34, tile_size), base_col)
				tile["is_real"] = is_real
				tile["layer"] = 0
				tiles.append(tile)
			if row_real_n > 0:
				_tip_path_centers.append(Vector3(row_real_x / float(row_real_n), 0.2, -float(r) * (tile_size + 0.22)))

	func _build_hex_a_gone() -> void:
		var dx := hex_radius * 1.76
		var dz := hex_radius * 1.52
		var hex_mesh := _make_hex_mesh(hex_radius * 0.94, 0.30)
		var hex_shape := CylinderShape3D.new()
		hex_shape.radius = hex_radius * 0.92
		hex_shape.height = 0.32
		for layer in layer_count:
			var ly := -float(layer) * layer_spacing
			var base_col: Color = HEX_LAYER_COLORS[layer % HEX_LAYER_COLORS.size()]
			for q in range(-hex_rings, hex_rings + 1):
				var r1 := maxi(-hex_rings, -q - hex_rings)
				var r2 := mini(hex_rings, -q + hex_rings)
				for rr in range(r1, r2 + 1):
					var lx := dx * (float(q) + float(rr) * 0.5)
					var lz := dz * float(rr)
					var pos := Vector3(lx, ly, lz)
					var mi := MeshInstance3D.new()
					mi.mesh = hex_mesh
					var mat := StandardMaterial3D.new()
					mat.albedo_color = base_col
					mat.roughness = 0.36
					mat.emission_enabled = true
					mat.emission = base_col
					mat.emission_energy_multiplier = 0.22
					mi.material_override = mat
					mi.position = pos
					mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					add_child(mi)

					var body := StaticBody3D.new()
					body.collision_layer = Layers.PLATFORM
					body.collision_mask = 0
					body.position = pos
					var cs := CollisionShape3D.new()
					cs.shape = hex_shape
					cs.position = Vector3(0, -0.15, 0)
					body.add_child(cs)
					add_child(body)

					tiles.append({
						"pos": pos,
						"layer": layer,
						"body": body,
						"cs": cs,
						"mesh": mi,
						"mat": mat,
						"state": 0,
						"timer": 0.0,
						"is_real": false,
						"col": base_col,
					})

	func _build_petal_stage() -> void:
		_petal_timer = 12.0 if Game.is_easy_mode() else 10.0
		var wedge_count := 8
		var inner_r := 1.4
		var outer_r := petal_radius
		for i in wedge_count:
			var a0 := TAU * float(i) / float(wedge_count)
			var a1 := TAU * float(i + 1) / float(wedge_count)
			var amid := (a0 + a1) * 0.5
			var col := Color(1.0, 0.64, 0.82) if i % 2 == 0 else Color(0.84, 0.72, 1.0)
			var piv := Node3D.new()
			piv.position = Vector3(cos(amid) * inner_r, 0.0, sin(amid) * inner_r)
			piv.rotation.y = -amid
			add_child(piv)

			var mk := MeshKit.new()
			var half_a := (a1 - a0) * 0.49
			var seg_len := outer_r - inner_r
			var w_in := 2.0 * inner_r * sin(half_a)
			var w_out := 2.0 * outer_r * sin(half_a)
			var p0 := Vector3(0.0, 0.0, -w_in * 0.5)
			var p1 := Vector3(0.0, 0.0, w_in * 0.5)
			var p2 := Vector3(seg_len, 0.0, w_out * 0.5)
			var p3 := Vector3(seg_len, 0.0, -w_out * 0.5)
			var d := Vector3(0, -0.45, 0)
			mk.quad(p0, p1, p2, p3, col, Vector3.UP)
			mk.quad(p3 + d, p2 + d, p1 + d, p0 + d, col.darkened(0.25), Vector3.DOWN)
			mk.quad(p1, p1 + d, p2 + d, p2, col.darkened(0.12), Vector3.BACK)
			mk.quad(p3, p3 + d, p0 + d, p0, col.darkened(0.12), Vector3.FORWARD)
			mk.quad(p2, p2 + d, p3 + d, p3, Color(1.0, 0.86, 0.42), Vector3.RIGHT)
			var mi := MeshInstance3D.new()
			mi.mesh = mk.commit()
			var mat := StandardMaterial3D.new()
			mat.vertex_color_use_as_albedo = true
			mat.roughness = 0.42
			mi.material_override = mat
			piv.add_child(mi)

			var body := StaticBody3D.new()
			body.collision_layer = Layers.PLATFORM
			body.collision_mask = 0
			var cs := CollisionShape3D.new()
			var b := BoxShape3D.new()
			b.size = Vector3(seg_len, 0.45, (w_in + w_out) * 0.46)
			cs.shape = b
			cs.position = Vector3(seg_len * 0.5, -0.225, 0.0)
			body.add_child(cs)
			piv.add_child(body)

			var mid_r := (inner_r + outer_r) * 0.55
			tiles.append({
				"pos": Vector3(cos(amid) * mid_r, 0.0, sin(amid) * mid_r),
				"angle": amid,
				"layer": 0,
				"piv": piv,
				"body": body,
				"cs": cs,
				"mesh": mi,
				"mat": mat,
				"state": 0,
				"timer": 0.0,
				"col": col,
			})

	func _make_box_tile(pos: Vector3, sz: Vector3, col: Color) -> Dictionary:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = sz
		mi.mesh = bm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = col
		mat.roughness = 0.38
		mat.emission_enabled = true
		mat.emission = col
		mat.emission_energy_multiplier = 0.25
		mi.material_override = mat
		mi.position = pos + Vector3(0, -sz.y * 0.5, 0)
		add_child(mi)

		var body := StaticBody3D.new()
		body.collision_layer = Layers.PLATFORM
		body.collision_mask = 0
		body.position = pos
		var cs := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = sz
		cs.shape = b
		cs.position = Vector3(0, -sz.y * 0.5, 0)
		body.add_child(cs)
		add_child(body)
		return {
			"pos": pos, "body": body, "cs": cs, "mesh": mi, "mat": mat,
			"state": 0, "timer": 0.0, "col": col,
		}

	func _make_hex_mesh(r: float, h: float) -> ArrayMesh:
		var mk := MeshKit.new()
		mk.jitter = 0.0
		mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -h, 0)), r, r, h, 6, Color.WHITE)
		return mk.commit()

	## Called by player & AI cats when stepping on/near tiles.
	func touch_at(world_pos: Vector3, play_sfx := true) -> void:
		var local := to_local(world_pos)
		if mode == Mode.HEX_A_GONE:
			var r2 := (hex_radius * 1.05) * (hex_radius * 1.05)
			for t in tiles:
				if int(t.state) != 0:
					continue
				var tp: Vector3 = t.pos
				if absf(local.y - tp.y) > 0.72:
					continue
				var dx := local.x - tp.x
				var dz := local.z - tp.z
				if dx * dx + dz * dz <= r2:
					t.state = 1
					t.timer = 0.85 if Game.is_easy_mode() else 0.65
					var mat: StandardMaterial3D = t.mat
					mat.albedo_color = Color.WHITE
					mat.emission = Color.WHITE
					mat.emission_energy_multiplier = 1.6
					if play_sfx:
						Sfx.note(int(t.layer) * 2 % Sfx.SCALE.size(), to_global(tp))
		elif mode == Mode.TIP_TOE:
			var half := tile_size * 0.56
			for t in tiles:
				if int(t.state) != 0:
					continue
				var tp: Vector3 = t.pos
				if absf(local.y - tp.y) > 0.75:
					continue
				if absf(local.x - tp.x) <= half and absf(local.z - tp.z) <= half:
					var mat: StandardMaterial3D = t.mat
					if bool(t.is_real):
						t.state = 3  # lit real tile!
						mat.albedo_color = Color(0.26, 0.96, 0.90)
						mat.emission = Color(0.26, 0.96, 0.90)
						mat.emission_energy_multiplier = 1.35
						if play_sfx:
							Sfx.note(5, to_global(tp))
					else:
						t.state = 1
						t.timer = 0.28
						mat.albedo_color = Color(1.0, 0.45, 0.72)
						mat.emission = Color(1.0, 0.45, 0.72)
						mat.emission_energy_multiplier = 1.2
						if play_sfx:
							Sfx.play("pop", to_global(tp), 0.85)

	func layer_for_world_y(world_y: float) -> int:
		var ly := world_y - global_position.y
		var idx := int(roundf(-ly / layer_spacing))
		return clampi(idx, 0, layer_count - 1)

	func find_nearest_solid_hex(world_pos: Vector3, pref_layer := -1) -> Dictionary:
		var local := to_local(world_pos)
		var ly := pref_layer if pref_layer >= 0 else layer_for_world_y(world_pos.y)
		var best: Dictionary = {}
		var best_d2 := INF
		for t in tiles:
			if int(t.layer) != ly or int(t.state) != 0:
				continue
			var tp: Vector3 = t.pos
			var d2 := Vector2(tp.x - local.x, tp.z - local.z).length_squared()
			if d2 < best_d2:
				best_d2 = d2
				best = t
		return best

	func standing_petal_count() -> int:
		var n := 0
		for t in tiles:
			if int(t.state) == 0 or int(t.state) == 1:
				n += 1
		return n

	func get_safe_petal_world(world_pos: Vector3) -> Vector3:
		var local := to_local(world_pos)
		var best_p := Vector3(0, 0, petal_radius * 0.55)
		var best_d := INF
		for t in tiles:
			if int(t.state) != 0:
				continue
			var tp: Vector3 = t.pos
			var d := Vector2(tp.x - local.x, tp.z - local.z).length()
			if d < best_d:
				best_d = d
				best_p = tp
		return to_global(best_p)

	func get_tip_toe_waypoints() -> Array[Vector3]:
		var out: Array[Vector3] = []
		for p in _tip_path_centers:
			out.append(to_global(p))
		return out

	func _physics_process(delta: float) -> void:
		if RaceArena.is_countdown_locked():
			return
		var p := get_tree().get_first_node_in_group("player") as KittenPlayer
		if p and p.activity == null and (mode == Mode.HEX_A_GONE or mode == Mode.TIP_TOE):
			if p.is_on_floor():
				touch_at(p.global_position, true)

		if mode == Mode.HEX_A_GONE or mode == Mode.TIP_TOE:
			for t in tiles:
				if int(t.state) == 1:
					var rem := float(t.timer) - delta
					t.timer = rem
					var mi: MeshInstance3D = t.mesh
					var tp: Vector3 = t.pos
					if rem > 0.0:
						mi.position = tp + Vector3(sin(rem * 55.0) * 0.06, -0.15 if mode == Mode.TIP_TOE else 0.0, cos(rem * 48.0) * 0.06)
					else:
						t.state = 2
						(t.cs as CollisionShape3D).disabled = true
						mi.visible = false
						Sfx.play("pop", to_global(tp), 0.65, -8.0)
		elif mode == Mode.PETAL_STAGE:
			_petal_timer -= delta
			if _petal_timer <= 0.0:
				_petal_timer = 12.0 if Game.is_easy_mode() else 10.0
				var cands: Array[Dictionary] = []
				for t in tiles:
					if int(t.state) == 0:
						cands.append(t)
				if cands.size() > 3:
					var pick: Dictionary = cands[_rng.randi() % cands.size()]
					pick.state = 1
					pick.timer = 2.2
					var mat: StandardMaterial3D = pick.mat
					mat.emission_enabled = true
					mat.emission = Color(1.0, 0.56, 0.34)
					mat.emission_energy_multiplier = 0.85
					Sfx.play("click", to_global(pick.pos as Vector3), 1.4, -4.0)
			for t in tiles:
				var piv: Node3D = t.piv
				if int(t.state) == 1:
					var rem := float(t.timer) - delta
					t.timer = rem
					piv.rotation.z = sin(rem * 36.0) * 0.06
					if rem <= 0.0:
						t.state = 2
						(t.cs as CollisionShape3D).disabled = true
						Sfx.play("swoosh", to_global(t.pos as Vector3), 0.9, -6.0)
				elif int(t.state) == 2:
					piv.rotation.z = move_toward(piv.rotation.z, -1.35, delta * 2.4)


# ---------------------------------------------------------------------------
# 6. RaceZone — Speed Boost, Wind Fan, Ice, Score Rings, Teleporter, Bounce, Checkpoint, Finish/Crown
# ---------------------------------------------------------------------------
class RaceZone extends Node3D:
	enum Kind { SPEED_BOOST, WIND_FAN, SLIPPERY_ICE, SCORE_RING, TELEPORTER, BOUNCE_PAD, CHECKPOINT_ARCH, FINISH_RIBBON, FLOATING_CROWN }

	signal scored(racer: Node, points: int, tier_name: String)
	signal checkpoint_reached(racer: Node, cp_xf: Transform3D)
	signal finish_crossed(racer: Node)

	var kind: Kind = Kind.SPEED_BOOST
	var zone_size := Vector3(4.0, 2.0, 4.0)
	var boost_dir := Vector3(0, 0, -1)
	var boost_power := 4.5
	var points := 1
	var ring_radius := 2.4
	var ring_tier := "Bronze"
	var ring_color := Color(0.84, 0.52, 0.28)
	var dest_local := Vector3.ZERO
	var bounce_height := 5.4
	var forward_boost := 4.2
	var pad_radius := 2.0
	var color_a := Color(0.28, 0.86, 0.56)
	var color_b := Color(1.0, 0.84, 0.30)

	var _spin_node: Node3D
	var _cooldowns: Dictionary = {}
	var _t := 0.0

	func _ready() -> void:
		match kind:
			Kind.SPEED_BOOST:
				_build_speed_boost()
			Kind.WIND_FAN:
				_build_wind_fan()
			Kind.SLIPPERY_ICE:
				_build_ice()
			Kind.SCORE_RING:
				_build_score_ring()
			Kind.TELEPORTER:
				_build_teleporter()
			Kind.BOUNCE_PAD:
				_build_bounce_pad()
			Kind.CHECKPOINT_ARCH:
				_build_checkpoint()
			Kind.FINISH_RIBBON:
				_build_finish_ribbon()
			Kind.FLOATING_CROWN:
				_build_floating_crown()

	func _build_speed_boost() -> void:
		var mk := MeshKit.new()
		mk.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.04, 0)), Vector3(zone_size.x, 0.08, zone_size.z), color_a)
		for k in 3:
			var z := lerpf(zone_size.z * 0.32, -zone_size.z * 0.32, float(k) / 2.0)
			mk.prism(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.09, z)), Vector3(zone_size.x * 0.55, 0.75, 0.06), color_b)
		mk.make_instance(self, "BoostStrip")

	func _build_wind_fan() -> void:
		var mk := MeshKit.new()
		var side := -1.0 if boost_dir.x > 0.0 else 1.0
		var housing_x := side * (zone_size.x * 0.5 + 0.9)
		mk.cylinder(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(housing_x, 1.5, 0)), 1.4, 1.4, 0.6, 12, Color(0.92, 0.96, 1.0))
		mk.make_instance(self, "WindFanHousing")
		var parts := CPUParticles3D.new()
		parts.amount = 24
		parts.lifetime = 1.4
		parts.direction = boost_dir.normalized()
		parts.spread = 14.0
		parts.initial_velocity_min = 6.0
		parts.initial_velocity_max = 9.0
		parts.gravity = Vector3.ZERO
		parts.position = Vector3(housing_x, 1.3, 0)
		var qm := QuadMesh.new()
		qm.size = Vector2(0.28, 0.14)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.albedo_color = Color(0.92, 0.98, 1.0, 0.75)
		FxMat.sprite(qm, mat, "dot")
		parts.mesh = qm
		add_child(parts)

	func _build_ice() -> void:
		var mk := MeshKit.new()
		mk.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.03, 0)), Vector3(zone_size.x, 0.06, zone_size.z), Color(0.76, 0.94, 1.0))
		mk.make_instance(self, "IceStrip")

	func _build_score_ring() -> void:
		_spin_node = Node3D.new()
		add_child(_spin_node)
		var tm := TorusMesh.new()
		tm.inner_radius = maxf(ring_radius - 0.34, 0.4)
		tm.outer_radius = ring_radius
		tm.rings = 24
		tm.ring_segments = 10
		var mi := MeshInstance3D.new()
		mi.mesh = tm
		mi.rotation.x = PI * 0.5
		var mat := StandardMaterial3D.new()
		mat.albedo_color = ring_color
		mat.emission_enabled = true
		mat.emission = ring_color
		mat.emission_energy_multiplier = 1.15
		mat.roughness = 0.25
		mi.material_override = mat
		_spin_node.add_child(mi)

		var lbl := Label3D.new()
		lbl.text = "+%d" % points
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.font_size = 56
		lbl.outline_size = 14
		lbl.modulate = Color.WHITE
		lbl.outline_modulate = ring_color.darkened(0.45)
		lbl.pixel_size = 0.0085
		lbl.position = Vector3(0, ring_radius + 0.65, 0)
		add_child(lbl)

	func _build_teleporter() -> void:
		var mk := MeshKit.new()
		mk.cylinder(Transform3D.IDENTITY, 5.5, 5.2, 0.22, 20, Color(0.36, 0.84, 1.0))
		mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, 0.14, 0)), 4.2, 4.0, 0.12, 20, Color(0.88, 0.98, 1.0))
		mk.make_instance(self, "SnowTeleporter")

	func _build_bounce_pad() -> void:
		var pad := _BouncePadBody.new()
		pad.pad_radius = pad_radius
		pad.bounce_height = bounce_height
		pad.forward_boost = forward_boost
		pad.color_a = color_a
		pad.color_b = color_b
		add_child(pad)

	func _build_checkpoint() -> void:
		var mk := MeshKit.new()
		var hw := zone_size.x * 0.5
		for sx: float in [-1.0, 1.0]:
			mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(sx * hw, 0, 0)), 0.24, 0.20, 4.2, 8, Color.WHITE)
			mk.sphere(Transform3D(Basis.IDENTITY, Vector3(sx * hw, 4.35, 0)), 0.34, color_b, 6, 10)
		for i in 7:
			var u := (float(i) + 0.5) / 7.0
			var x := lerpf(-hw + 0.4, hw - 0.4, u)
			mk.prism(Transform3D(Basis(Vector3.BACK, PI), Vector3(x, 3.85 - sin(u * PI) * 0.45, 0)), Vector3(0.72, 0.55, 0.08), color_a if i % 2 == 0 else color_b)
		mk.make_instance(self, "CheckpointArch")

	func _build_finish_ribbon() -> void:
		var mk := MeshKit.new()
		var hw := zone_size.x * 0.5
		for sx: float in [-1.0, 1.0]:
			mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(sx * hw, 0, 0)), 0.34, 0.28, 5.4, 10, Color(1.0, 0.84, 0.30))
			mk.sphere(Transform3D(Basis.IDENTITY, Vector3(sx * hw, 5.6, 0)), 0.45, Color(1.0, 0.90, 0.40), 6, 10)
		mk.box(Transform3D(Basis.IDENTITY, Vector3(0, 5.1, 0)), Vector3(zone_size.x + 0.8, 0.65, 0.36), color_a, Color.WHITE)
		# Checkered floor strip.
		var cells := 8
		var cw := zone_size.x / float(cells)
		for i in cells:
			for j in 2:
				var col := Color(0.16, 0.14, 0.24) if (i + j) % 2 == 0 else Color.WHITE
				mk.box(Transform3D(Basis.IDENTITY, Vector3(-hw + (float(i) + 0.5) * cw, 0.03, -0.45 + float(j) * 0.9)), Vector3(cw, 0.06, 0.9), col)
		mk.make_instance(self, "FinishArch")

	func _build_floating_crown() -> void:
		_spin_node = Node3D.new()
		_spin_node.position = Vector3(0, 1.8, 0)
		add_child(_spin_node)
		var mk := MeshKit.new()
		mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -0.35, 0)), 1.05, 1.18, 0.65, 12, Color(1.0, 0.80, 0.20))
		for k in 6:
			var a := TAU * float(k) / 6.0
			mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(cos(a) * 1.0, 0.25, sin(a) * 1.0)), 0.26, 0.04, 0.72, 6, Color(1.0, 0.88, 0.34))
			mk.sphere(Transform3D(Basis.IDENTITY, Vector3(cos(a) * 1.0, 1.02, sin(a) * 1.0)), 0.16, Color(1.0, 0.44, 0.58) if k % 2 == 0 else Color(0.32, 0.84, 1.0), 5, 8)
		mk.make_instance(_spin_node, "RoyalCrown")

	func _physics_process(delta: float) -> void:
		_t += delta
		for k in _cooldowns.keys():
			var rem := float(_cooldowns[k]) - delta
			if rem <= 0.0:
				_cooldowns.erase(k)
			else:
				_cooldowns[k] = rem
		if _spin_node:
			if kind == Kind.FLOATING_CROWN:
				_spin_node.rotation.y += delta * 1.6
				_spin_node.position.y = 1.9 + sin(_t * 3.0) * 0.32
			elif kind == Kind.SCORE_RING:
				_spin_node.rotation.z += delta * 0.85

		var p := get_tree().get_first_node_in_group("player") as KittenPlayer
		if p == null or p.activity != null:
			return
		var local := to_local(p.global_position)
		match kind:
			Kind.SPEED_BOOST:
				if absf(local.x) <= zone_size.x * 0.5 and absf(local.z) <= zone_size.z * 0.5 and local.y >= -0.3 and local.y <= 1.8:
					p.global_position += (global_basis * boost_dir.normalized()) * boost_power * delta
					if not _cooldowns.has("p"):
						_cooldowns["p"] = 1.1
						Sfx.play("swoosh", p.global_position, 1.4, -4.0)
			Kind.WIND_FAN:
				var easy := 0.65 if Game.is_easy_mode() else 1.0
				if absf(local.x) <= zone_size.x * 0.5 and absf(local.z) <= zone_size.z * 0.5 and local.y >= -0.4 and local.y <= 3.2:
					p.global_position += (global_basis * boost_dir.normalized()) * boost_power * easy * delta
			Kind.SLIPPERY_ICE:
				if absf(local.x) <= zone_size.x * 0.5 and absf(local.z) <= zone_size.z * 0.5 and local.y >= -0.4 and local.y <= 1.4:
					p.global_position += (global_basis * boost_dir.normalized()) * boost_power * delta
			Kind.SCORE_RING:
				if not _cooldowns.has("p"):
					if Vector2(local.x, local.y).length() <= ring_radius + 0.45 and absf(local.z) <= 1.2:
						_cooldowns["p"] = 1.4
						Sfx.play("ring_score", global_position, 1.0 + float(points) * 0.08)
						scored.emit(p, points, ring_tier)
			Kind.TELEPORTER:
				if not _cooldowns.has("p") and Vector2(local.x, local.z).length() <= 5.6 and absf(local.y) <= 2.4:
					_cooldowns["p"] = 1.2
					var parent_n := get_parent() as Node3D
					var world_dest := parent_n.to_global(dest_local) if parent_n else dest_local
					p.place_at(world_dest, PI)
					Sfx.play("sparkle", world_dest, 1.25)
			Kind.CHECKPOINT_ARCH:
				if not _cooldowns.has("p") and absf(local.x) <= zone_size.x * 0.55 and absf(local.z) <= 1.5 and local.y >= -0.5 and local.y <= 4.5:
					_cooldowns["p"] = 999.0
					Sfx.play("ring_score", global_position, 1.15, -3.0)
					checkpoint_reached.emit(p, Transform3D(Basis.IDENTITY, global_position + Vector3.UP * 0.25))
			Kind.FINISH_RIBBON:
				if not _cooldowns.has("p") and absf(local.x) <= zone_size.x * 0.6 and local.z <= 0.8 and local.z >= -4.5 and local.y >= -1.5 and local.y <= 6.5:
					_cooldowns["p"] = 999.0
					finish_crossed.emit(p)
			Kind.FLOATING_CROWN:
				if not _cooldowns.has("p") and local.distance_to(Vector3(0, 1.9, 0)) <= 2.5:
					_cooldowns["p"] = 999.0
					finish_crossed.emit(p)

	## AI ring scoring helper.
	func try_ai_score(ai_node: Node3D) -> int:
		var key := str(ai_node.get_instance_id())
		if _cooldowns.has(key):
			return 0
		var local := to_local(ai_node.global_position)
		if Vector2(local.x, local.y).length() <= ring_radius + 0.85 and absf(local.z) <= 1.5:
			_cooldowns[key] = 1.5
			return points
		return 0


class _BouncePadBody extends StaticBody3D:
	var pad_radius := 2.0
	var bounce_height := 5.4
	var forward_boost := 4.2
	var color_a := Color(0.98, 0.44, 0.52)
	var color_b := Color.WHITE
	var _visual: Node3D
	var _squash := 0.0

	func _ready() -> void:
		collision_layer = Layers.PLATFORM
		collision_mask = 0
		_visual = Node3D.new()
		add_child(_visual)
		var mk := MeshKit.new()
		mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -0.35, 0)), pad_radius * 0.85, pad_radius, 0.35, 18, color_a)
		mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, 0.0, 0)), pad_radius * 0.55, pad_radius * 0.55, 0.05, 16, color_b)
		mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, 0.04, 0)), pad_radius * 0.25, pad_radius * 0.25, 0.04, 14, Color(1.0, 0.84, 0.28))
		mk.make_instance(_visual, "BouncePadMesh")

		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = pad_radius
		cyl.height = 0.42
		cs.shape = cyl
		cs.position = Vector3(0, -0.18, 0)
		add_child(cs)
		set_physics_process(false)

	func is_bouncy() -> bool:
		return true

	func bounce() -> float:
		return bounce_height

	func bounce_for(p: KittenPlayer) -> float:
		_squash = 1.0
		set_physics_process(true)
		var d := Vector2(p.global_position.x - global_position.x, p.global_position.z - global_position.z).length()
		var bullseye := d < pad_radius * 0.45
		var h := bounce_height * (1.16 if bullseye else 1.0)
		if forward_boost > 0.1:
			var fwd := -global_basis.z
			p.velocity.x = fwd.x * forward_boost * (1.15 if bullseye else 1.0)
			p.velocity.z = fwd.z * forward_boost * (1.15 if bullseye else 1.0)
		Sfx.play("boing", global_position, 1.22 if bullseye else 1.0)
		Game.rumble(0.24, 0.32, 0.09)
		return h

	func _physics_process(delta: float) -> void:
		_squash = maxf(0.0, _squash - delta * 3.8)
		if _visual:
			var s := sin(_squash * PI * 2.0) * _squash * 0.22
			_visual.scale = Vector3(1.0 + s, 1.0 - s * 0.8, 1.0 + s)
		if _squash <= 0.0:
			set_physics_process(false)


# ---------------------------------------------------------------------------
# 7. RaceGateWall — Gate Crash Sliding Wafer / Golden Walls
# ---------------------------------------------------------------------------
class RaceGateWall extends Node3D:
	var count := 3
	var total_width := 10.6
	var wall_height := 2.8
	var period := 3.8
	var wall_color := Color(0.54, 0.32, 0.22)
	var trim_color := Color(1.0, 0.78, 0.88)
	var _walls: Array[Dictionary] = []
	var _t := 0.0

	func _ready() -> void:
		var step := total_width / float(count)
		var w := step - 0.36
		var smk := MeshKit.new()
		for i in count:
			var cx := -total_width * 0.5 + (float(i) + 0.5) * step
			smk.box(Transform3D(Basis.IDENTITY, Vector3(cx, 0.02, 0)), Vector3(w, 0.04, 0.55), Color(0.24, 0.14, 0.32))
			var body := AnimatableBody3D.new()
			body.sync_to_physics = true
			body.collision_layer = Layers.WORLD
			body.collision_mask = 0
			body.position = Vector3(cx, 0, 0)
			var mk := MeshKit.new()
			mk.box(Transform3D(Basis.IDENTITY, Vector3(0, wall_height * 0.5, 0)), Vector3(w, wall_height, 0.42), wall_color, trim_color)
			mk.make_instance(body, "GateWall_%d" % i)
			var cs := CollisionShape3D.new()
			var b := BoxShape3D.new()
			b.size = Vector3(w, wall_height, 0.44)
			cs.shape = b
			cs.position = Vector3(0, wall_height * 0.5, 0)
			body.add_child(cs)
			add_child(body)
			_walls.append({"body": body, "phase": float(i) * (TAU / float(count))})
		smk.make_instance(self, "GateShadows")

	func _physics_process(delta: float) -> void:
		var easy := 0.75 if Game.is_easy_mode() else 1.0
		_t += delta * easy
		for w_d in _walls:
			var s := 0.5 + 0.5 * sin(_t * TAU / period + float(w_d.phase))
			var body: AnimatableBody3D = w_d.body
			# Smoothly sinks into the floor so cats can run right over!
			body.position.y = lerpf(-wall_height - 0.1, 0.0, smoothstep(0.15, 0.85, s))

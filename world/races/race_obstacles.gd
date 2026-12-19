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
	var _t := 0.0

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
			mk_frame.cylinder(Transform3D(Basis.IDENTITY, Vector3(px, 0, 0)), 0.22, 0.22, door_height + 0.2, 14, frame_color)
			mk_frame.sphere(Transform3D(Basis.IDENTITY, Vector3(px, door_height + 0.52, 0)), 0.26, trim_color, 8, 12)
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
			mk.box(Transform3D(Basis.IDENTITY, Vector3(0, door_height * 0.5, 0)), Vector3(door_w - 0.36, door_height - 0.46, 0.26), col.lightened(0.16))
			if is_real:
				mk.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.14, 0)), Vector3(door_w - 0.12, 0.10, 0.27), col.lightened(0.32))
			# A big white paw on every door: which ones open is a guess.
			var face := Basis(Vector3.RIGHT, PI * 0.5)
			mk.cylinder(Transform3D(face, Vector3(0, door_height * 0.42, 0.12)), 0.40, 0.38, 0.07, 18, Color.WHITE)
			for k in 4:
				var a := lerpf(-1.0, 1.0, float(k) / 3.0)
				mk.cylinder(Transform3D(face, Vector3(sin(a) * 0.66, door_height * 0.42 + cos(a) * 0.58 + 0.08, 0.12)), 0.19, 0.17, 0.07, 12, Color.WHITE)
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
				"known": false,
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
		d["known"] = true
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
		d["known"] = true
		d.broken = true
		var panel: Node3D = d.panel
		Sfx.play("pop", panel.global_position, randf_range(0.95, 1.18))
		_burst(panel.position + Vector3(0, door_height * 0.5, -0.2), [door_color, trim_color, Color.WHITE])
		var tw := panel.create_tween().set_parallel(true)
		tw.tween_property(panel, "rotation:x", -1.45, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(panel, "scale", Vector3(1.0, 0.12, 1.0), 0.24)
		tw.chain().tween_callback(func() -> void:
			if is_instance_valid(panel):
				panel.visible = false)

	## Index of the door panel at this x (-1 = she's at a post).
	func door_at(x: float) -> int:
		for i in doors.size():
			if absf(x - float(doors[i].x)) <= float(doors[i].width) * 0.5 + 0.1:
				return i
		return -1

	## The nearest door a rival heads for: one that opens if she's `smart`,
	## otherwise just the closest (which may well be a solid one).
	func pick_door_x(x: float, smart: bool) -> float:
		var best := 0.0
		var best_d := INF
		for d in doors:
			if smart and not bool(d.is_real):
				continue
			var dist := absf(float(d.x) - x) - (1.5 if bool(d.broken) else 0.0)
			if dist < best_d:
				best_d = dist
				best = float(d.x)
		return best

	func pick_door_x_honest(x: float, spot_tell: bool) -> float:
		var best := 0.0
		var best_score := INF
		for d in doors:
			var is_real := bool(d.is_real)
			var is_broken := bool(d.broken)
			var is_known := bool(d.get("known", false))
			if not is_real and is_known:
				continue
			var score := absf(float(d.x) - x)
			if is_broken:
				score -= 6.0
			elif spot_tell and is_real:
				score -= 2.5
			elif spot_tell and not is_real:
				score += 6.0
			if score < best_score:
				best_score = score
				best = float(d.x)
		if best_score == INF:
			return pick_door_x(x, false)
		return best

	## Paper scraps when a door bursts.
	func _burst(at: Vector3, cols: Array) -> void:
		var p := CPUParticles3D.new()
		p.one_shot = true
		p.amount = 18
		p.lifetime = 0.9
		p.explosiveness = 0.95
		p.direction = Vector3(0, 0.6, -1)
		p.spread = 55.0
		p.initial_velocity_min = 2.5
		p.initial_velocity_max = 5.5
		p.angular_velocity_min = -360.0
		p.angular_velocity_max = 360.0
		p.gravity = Vector3(0, -9.0, 0)
		p.scale_amount_min = 0.6
		p.scale_amount_max = 1.2
		var qm := QuadMesh.new()
		qm.size = Vector2(0.20, 0.13)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		mat.vertex_color_use_as_albedo = true
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		qm.material = mat
		p.mesh = qm
		var g := Gradient.new()
		g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
		g.offsets = PackedFloat32Array([0.0, 0.34, 0.67])
		g.colors = PackedColorArray([cols[0], cols[1], cols[2]])
		p.color_initial_ramp = g
		p.position = at
		add_child(p)
		p.emitting = true
		p.finished.connect(p.queue_free)

	func _process(delta: float) -> void:
		_t += delta
		for i in doors.size():
			var d: Dictionary = doors[i]
			var panel: Node3D = d.panel
			var w := float(d.wobble)
			if w > 0.0:
				w = maxf(0.0, w - delta * 3.5)
				d.wobble = w
				if is_instance_valid(panel):
					panel.rotation.x = sin(w * 24.0) * 0.18 * w
			elif bool(d.is_real) and not bool(d.broken) and is_instance_valid(panel):
				panel.rotation.x = sin(_t * 3.2 + float(i) * 1.1) * 0.035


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
	var pinball_boost := false
	var dual_arms := false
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
	var _pinball_note := 0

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
		mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, height * 0.16, 0)), radius * 1.05, radius * 1.05, 0.18, 20, secondary_color)
		# A cheeky face, looking at whoever is coming.
		for sx: float in [-1.0, 1.0]:
			var e := Vector3(sx * radius * 0.34, height * 0.66, radius * 0.90)
			mk.sphere(Transform3D(Basis.IDENTITY, e), radius * 0.20, Color.WHITE, 8, 12)
			mk.sphere(Transform3D(Basis.IDENTITY, e + Vector3(0, 0, radius * 0.12)), radius * 0.12, Color(0.16, 0.12, 0.24), 6, 10)
			mk.sphere(Transform3D(Basis.IDENTITY, Vector3(sx * radius * 0.62, height * 0.46, radius * 0.74)), radius * 0.13, Color(1.0, 0.62, 0.68), 6, 10)
		for k in 5:
			var a := lerpf(-0.9, 0.9, float(k) / 4.0)
			mk.sphere(Transform3D(Basis.IDENTITY, Vector3(sin(a) * radius * 0.24, height * 0.50 - cos(a) * radius * 0.16, radius * 0.97)), radius * 0.05, Color(0.16, 0.12, 0.24), 4, 6)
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

	## A squishy wobble when someone bumps it.
	func poke() -> void:
		_squash = 1.0

	## Where the swinging ball is now.
	func bob_world() -> Vector3:
		return _pendulum_piv.to_global(Vector3(0, -arm_length, 0)) if _pendulum_piv else global_position

	## Will the ball be near this x when a cat gets there, about `lead` seconds on?
	func bob_near(world_x: float, lead: float) -> bool:
		for k in 3:
			var ang := sin((_t + lead * (0.5 + 0.5 * float(k))) * swing_speed) * swing_amp
			if absf(global_position.x + sin(ang) * arm_length - world_x) < radius + 0.75:
				return true
		return false

	## Seconds until the low sweeper bar reaches this spot (big if it never will).
	func time_to_bar(world_pos: Vector3) -> float:
		var l := to_local(world_pos)
		var rho := Vector2(l.x, l.z).length()
		if rho > arm_length + 0.9 or rho < 0.7:
			return 99.0
		var rate := absf(spin_speed) * speed_mult * (0.76 if Game.is_easy_mode() else 1.0)
		var phi := atan2(l.z, l.x)
		var gap := wrapf((phi - _lower_ang) * signf(spin_speed), 0.0, TAU)
		if dual_arms:
			var gap2 := wrapf((phi - wrapf(_lower_ang + PI, -PI, PI)) * signf(spin_speed), 0.0, TAU)
			gap = minf(gap, gap2)
		return maxf(0.0, gap - 0.5 / maxf(rho, 1.0)) / maxf(rate, 0.05)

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
		_striped_bar(lmk, arm_length, 0.22, primary_color)
		lmk.sphere(Transform3D(Basis.IDENTITY, Vector3(arm_length + 0.4, 0, 0)), 0.28, Color.WHITE, 6, 10)
		if dual_arms:
			_striped_bar(lmk, arm_length, 0.22, primary_color, -1.0)
			lmk.sphere(Transform3D(Basis.IDENTITY, Vector3(-arm_length - 0.4, 0, 0)), 0.28, Color.WHITE, 6, 10)
		lmk.make_instance(_lower_arm, "LowerBar")

		if has_upper_bar:
			_upper_arm = Node3D.new()
			_upper_arm.position = Vector3(0, upper_bar_height, 0)
			add_child(_upper_arm)
			var ulen := arm_length * 0.96
			var umk := MeshKit.new()
			_striped_bar(umk, ulen, 0.20, secondary_color)
			umk.sphere(Transform3D(Basis.IDENTITY, Vector3(ulen + 0.4, 0, 0)), 0.26, Color.WHITE, 6, 10)
			umk.make_instance(_upper_arm, "UpperBar")
			var shadow_mi := MeshInstance3D.new()
			var sbm := BoxMesh.new()
			sbm.size = Vector3(ulen, 0.025, 0.42)
			shadow_mi.mesh = sbm
			var smat := StandardMaterial3D.new()
			smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			smat.albedo_color = Color(1.0, 0.84, 0.28, 0.48)
			smat.emission_enabled = true
			smat.emission = Color(1.0, 0.84, 0.28)
			smat.emission_energy_multiplier = 1.2
			shadow_mi.material_override = smat
			shadow_mi.position = Vector3(0.4 + ulen * 0.5, 0.045 - upper_bar_height, 0.0)
			shadow_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_upper_arm.add_child(shadow_mi)

	static func _striped_bar(mk: MeshKit, length: float, r: float, col: Color, dir_sign := 1.0) -> void:
		var n := maxi(4, int(length / 0.8))
		var seg := length / n
		for i in n:
			var x := (0.4 + seg * float(i)) * dir_sign
			if dir_sign < 0.0:
				x -= seg
			mk.cylinder(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(x, 0, 0)), r, r, seg, 14, col if i % 2 == 0 else Color.WHITE, false)

	func lower_angle() -> float:
		return _lower_ang

	## Where the bars wait during the countdown (radians).
	func set_angles(low: float, high: float) -> void:
		_lower_ang = wrapf(low, -PI, PI)
		_upper_ang = wrapf(high, -PI, PI)
		if _lower_arm:
			_lower_arm.rotation.y = -_lower_ang
		if _upper_arm:
			_upper_arm.rotation.y = -_upper_ang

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
			var angles: Array[float] = [_lower_ang]
			if dual_arms:
				angles.append(wrapf(_lower_ang + PI, -PI, PI))
			for ang in angles:
				if absf(wrapf(ang - phi, -PI, PI)) < half:
					var tang := Vector3(-sin(ang), 0.0, cos(ang)) * signf(spin_speed)
					return {"hit": true, "impulse": (tang * 6.8 + Vector3(local.x, 0, local.z).normalized() * 3.0 + Vector3.UP * 4.2)}
		# Upper overhead bar check (hits if you jump right into it!).
		if has_upper_bar and local.y > upper_bar_height - 0.85 and local.y < upper_bar_height + 0.45:
			if absf(wrapf(_upper_ang - phi, -PI, PI)) < half:
				var tang2 := Vector3(-sin(_upper_ang), 0.0, cos(_upper_ang)) * signf(upper_spin_speed)
				return {"hit": true, "impulse": (tang2 * 6.4 + Vector3(local.x, 0, local.z).normalized() * 2.5 + Vector3.UP * 2.2)}
		return {"hit": false}

	func _physics_process(delta: float) -> void:
		var easy := 0.76 if Game.is_easy_mode() else 1.0
		# Nobody can move during 3-2-1, so nothing may hit anyone either.
		var locked := RaceArena.is_countdown_locked()
		if locked and has_upper_bar:
			return
		_t += delta * easy * speed_mult
		if mode == Mode.POST and not locked:
			var pp := get_tree().get_first_node_in_group("player") as KittenPlayer
			if pp and pp.activity == null:
				var out := pp.global_position - global_position
				if out.y > -0.8 and out.y < height:
					out.y = 0.0
					if out.length() < radius + 0.38 and pp._knockback_invuln <= 0.0:
						_squash = 1.0
						out = out.normalized() if out.length() > 0.05 else Vector3.BACK
						if pinball_boost:
							var side := 1.0 if out.x >= 0.0 else -1.0
							pp.apply_knockback(Vector3(side * 5.6, 3.5, -5.2), false)
							Sfx.note(_pinball_note % Sfx.SCALE.size(), global_position, false, -4.0)
							_pinball_note += 1
						else:
							pp.apply_knockback(out * 7.8 + Vector3.UP * 3.8, false)
		if _squash > 0.0 and _visual:
			_squash = maxf(0.0, _squash - delta * 4.0)
			var s := sin(_squash * PI * 2.0) * _squash * 0.24
			_visual.scale = Vector3(1.0 + s, 1.0 - s * 0.7, 1.0 + s)
		if mode == Mode.PENDULUM and _pendulum_piv:
			var ang := sin(_t * swing_speed) * swing_amp
			_pendulum_piv.rotation.z = ang
			var bob := bob_world()
			var p := get_tree().get_first_node_in_group("player") as KittenPlayer
			# Measure from her middle: she is nearly a metre tall.
			if p and not locked and p.activity == null and (p.global_position + Vector3.UP * 0.45).distance_to(bob) < radius + 0.46:
				var dir := p.global_position - bob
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
			if p and not locked and p.activity == null:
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
	var cover_positions: Array[Vector3] = []
	var cover_radius := 0.72
	var _rollers: Array[Dictionary] = []

	func _ready() -> void:
		var is_bouncer := (kind == "beach_ball" or kind == "marshmallow")
		var sh_mesh: CylinderMesh
		var sh_mat: StandardMaterial3D
		if is_bouncer:
			sh_mesh = CylinderMesh.new()
			sh_mesh.top_radius = ball_radius * 0.92
			sh_mesh.bottom_radius = ball_radius * 0.92
			sh_mesh.height = 0.02
			sh_mesh.radial_segments = 14
			sh_mat = StandardMaterial3D.new()
			sh_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			sh_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			sh_mat.albedo_color = Color(0.10, 0.08, 0.16, 0.36)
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
			var sh_mi: MeshInstance3D = null
			if is_bouncer:
				sh_mi = MeshInstance3D.new()
				sh_mi.mesh = sh_mesh
				sh_mi.material_override = sh_mat
				sh_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(sh_mi)
			_rollers.append({
				"node": n,
				"shadow": sh_mi,
				"u": float(i) / maxf(float(count), 1.0),
				"lane_idx": i % maxi(lanes.size(), 1),
				"trips": 0,
			})

	## Where ball `i` is (course space) and how many times it has rolled down.
	func ball_position(i: int) -> Vector3:
		return position + (_rollers[i].node as Node3D).position

	func trips(i: int) -> int:
		return int(_rollers[i].trips)

	func _physics_process(delta: float) -> void:
		var easy := 0.75 if Game.is_easy_mode() else 1.0
		var dist := maxf(start_local.distance_to(end_local), 1.0)
		var du := (speed * easy / dist) * delta
		# Knocked the way the ball is rolling, and off to the side.
		var roll_dir := global_basis * (end_local - start_local).normalized()
		var locked := RaceArena.is_countdown_locked()
		var p := get_tree().get_first_node_in_group("player") as KittenPlayer
		for r in _rollers:
			var u := float(r.u) + du
			var wrapped := u >= 1.0
			if wrapped:
				u -= 1.0
				r.trips = int(r.trips) + 1
				r.lane_idx = (int(r.lane_idx) + 1) % maxi(lanes.size(), 1)
			r.u = u
			var lx: float = lanes[int(r.lane_idx)] if not lanes.is_empty() else 0.0
			var base_pos := start_local.lerp(end_local, u) + Vector3(lx, 0.0, 0.0)
			var bounce_h := 0.0
			if kind == "beach_ball" or kind == "marshmallow":
				bounce_h = absf(sin(u * PI * 4.0)) * 1.35
			var pos := base_pos + Vector3(0.0, ball_radius + bounce_h, 0.0)
			var n: Node3D = r.node
			var sh_mi: MeshInstance3D = r.shadow
			# Swells out of the top and shrinks away at the bottom, never blinks.
			var k := smoothstep(0.0, 0.05, u) * smoothstep(1.0, 0.96, u)
			if k > 0.3 and not cover_positions.is_empty():
				var course_pos := position + pos
				var hit_cover := false
				for cp in cover_positions:
					if Vector2(course_pos.x - cp.x, course_pos.z - cp.z).length() < ball_radius + cover_radius:
						hit_cover = true
						break
				if hit_cover:
					r.u = 0.0
					r.trips = int(r.trips) + 1
					r.lane_idx = (int(r.lane_idx) + 1) % maxi(lanes.size(), 1)
					var lx2: float = lanes[int(r.lane_idx)] if not lanes.is_empty() else 0.0
					n.position = start_local + Vector3(lx2, ball_radius, 0.0)
					n.scale = Vector3.ONE * 0.01
					n.reset_physics_interpolation()
					if sh_mi:
						sh_mi.position = start_local + Vector3(lx2, 0.04, 0.0)
						sh_mi.scale = Vector3.ONE * 0.01
						sh_mi.reset_physics_interpolation()
					continue
			n.position = pos
			n.rotation.x += delta * speed * easy / maxf(ball_radius, 0.2) * (1.0 if roll_dir.z >= 0.0 else -1.0)
			n.scale = Vector3.ONE * maxf(k, 0.01)
			if sh_mi:
				sh_mi.position = base_pos + Vector3(0.0, 0.04, 0.0)
				var s_k := maxf(k, 0.01) * lerpf(1.0, 0.45, clampf(bounce_h / 1.35, 0.0, 1.0))
				sh_mi.scale = Vector3(s_k, 1.0, s_k)
			if wrapped:
				n.reset_physics_interpolation()
				if sh_mi:
					sh_mi.reset_physics_interpolation()
			if p and not locked and k > 0.6 and p.activity == null \
					and (p.global_position + Vector3.UP * 0.45).distance_to(n.global_position) < ball_radius + 0.36:
				var side := 1.0 if p.global_position.x >= n.global_position.x else -1.0
				p.apply_knockback(Vector3(side * 5.2, 3.6, roll_dir.z * 3.4), true)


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
			mk.make_instance(self, "LogMesh").set_meta("ground", true)
			var cs := CollisionShape3D.new()
			var cyl := CylinderShape3D.new()
			cyl.radius = radius
			cyl.height = length
			cs.shape = cyl
			cs.rotation.x = PI * 0.5
			add_child(cs)
		else:
			mk.box(Transform3D.IDENTITY, Vector3(width, 0.42, length), color, color.lightened(0.18))
			mk.make_instance(self, "SeesawMesh").set_meta("ground", true)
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
			# The top of the log slides sideways as it turns (always the same way
			# in the world, however far round the log itself has rolled).
			var side := (get_parent() as Node3D).global_basis.x if get_parent() is Node3D else Vector3.RIGHT
			(p as Node3D).global_position += side * (-spin_speed * radius * 0.55 * easy * dt)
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

	const HEX_DIRS: Array[Vector2i] = [
		Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1),
		Vector2i(0, -1), Vector2i(1, -1), Vector2i(-1, 1),
	]

	var mode: Mode = Mode.HEX_A_GONE
	var cols := 5
	var rows := 6
	var tile_size := 2.2
	var hex_radius := 1.18
	var hex_rings := 4
	var layer_rings: Array[int] = []
	var layer_count := 5
	var layer_spacing := 4.8
	var petal_radius := 9.5

	# Shared tile table: {pos, layer, body, mesh, mat, state (0=solid,1=triggered,2=gone), timer, is_real, col}
	var tiles: Array[Dictionary] = []
	var _hex_by_layer: Array[Array] = []
	var _hex_lookup: Dictionary = {}
	var _step_note := 0
	var _pop_cd := 0.0
	var _shiver_cd := 1.4
	var _petal_timer := 7.0
	var _rng := RandomNumberGenerator.new()
	var _tip_path_centers: Array[Vector3] = []
	## One material per layer and state, shared by all its tiles (so the hundreds
	## of hexes draw in a handful of batches).
	var _mats: Dictionary = {}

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
				tile["row"] = r
				tile["shiver"] = 0.0
				tiles.append(tile)
			if row_real_n > 0:
				# Two real tiles side by side: aim between them (both hold).
				_tip_path_centers.append(Vector3(row_real_x / float(row_real_n), 0.2, -float(r) * (tile_size + 0.22)))

	func _build_hex_a_gone() -> void:
		_hex_by_layer.clear()
		_hex_lookup.clear()
		var dx := hex_radius * 1.76
		var dz := hex_radius * 1.52
		var hex_mesh := _make_hex_mesh(hex_radius * 0.965, 0.34)
		var hex_shape := CylinderShape3D.new()
		hex_shape.radius = hex_radius * 0.92
		hex_shape.height = 0.32
		for layer in layer_count:
			var ly := -float(layer) * layer_spacing
			var base_col: Color = HEX_LAYER_COLORS[layer % HEX_LAYER_COLORS.size()]
			var rings: int = layer_rings[layer] if layer < layer_rings.size() else hex_rings
			var layer_arr: Array = []
			for q in range(-rings, rings + 1):
				var r1 := maxi(-rings, -q - rings)
				var r2 := mini(rings, -q + rings)
				for rr in range(r1, r2 + 1):
					var lx := dx * (float(q) + float(rr) * 0.5)
					var lz := dz * float(rr)
					var pos := Vector3(lx, ly, lz)
					var mi := MeshInstance3D.new()
					mi.mesh = hex_mesh
					mi.material_override = _tile_mat("hex%d" % layer, base_col, 0.20)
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

					var td := {
						"pos": pos,
						"layer": layer,
						"q": q,
						"r": rr,
						"neighbors": [],
						"body": body,
						"cs": cs,
						"mesh": mi,
						"state": 0,
						"timer": 0.0,
						"max_timer": 0.5,
						"is_real": false,
						"col": base_col,
					}
					tiles.append(td)
					layer_arr.append(td)
					_hex_lookup[Vector3i(layer, q, rr)] = td
			_hex_by_layer.append(layer_arr)
		# Direct 6-neighbor adjacency lists per layer.
		for t in tiles:
			var layer := int(t.layer)
			var q := int(t.q)
			var rr := int(t.r)
			var nb: Array = t.neighbors
			for d in HEX_DIRS:
				var key := Vector3i(layer, q + d.x, rr + d.y)
				if _hex_lookup.has(key):
					nb.append(_hex_lookup[key])

	func _build_petal_stage() -> void:
		_petal_timer = 9.0 if Game.is_easy_mode() else 7.0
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
			# A lighter heart of the petal, a ribbon across it, a gold hem with
			# pearls, and a little rose.
			mk.jitter = 0.0
			var up := Vector3(0, 0.012, 0)
			var lit := col.lerp(Color.WHITE, 0.45)
			mk.quad(p0.lerp(p2, 0.16) + up, p1.lerp(p3, 0.16) + up, p2.lerp(p0, 0.13) + up, p3.lerp(p1, 0.13) + up, lit, Vector3.UP)
			var rib := Color(0.98, 0.46, 0.70) if i % 2 == 0 else Color(0.66, 0.52, 0.98)
			for rk in 2:
				var u0 := 0.40 + 0.30 * float(rk)
				var u1 := u0 + 0.045
				mk.quad(p0.lerp(p3, u0) + up * 2.0, p1.lerp(p2, u0) + up * 2.0, p1.lerp(p2, u1) + up * 2.0, p0.lerp(p3, u1) + up * 2.0, rib, Vector3.UP)
			var hem := p2 - p3
			for hk in 9:
				var hp := p3 + hem * ((float(hk) + 0.5) / 9.0)
				mk.sphere(Transform3D(Basis.IDENTITY, hp + Vector3(0, -0.10, 0)), 0.30, Color(1.0, 0.84, 0.36) if hk % 2 == 0 else Color(1.0, 0.98, 0.94), 7, 10)
			var rose := p0.lerp(p2, 0.56).lerp(p1.lerp(p3, 0.56), 0.5)
			for k in 6:
				var ra := TAU * float(k) / 6.0
				mk.cylinder(Transform3D(Basis.IDENTITY, rose + Vector3(cos(ra) * 0.42, 0.02, sin(ra) * 0.42)), 0.34, 0.32, 0.02, 12, rib.lightened(0.25))
			mk.cylinder(Transform3D(Basis.IDENTITY, rose + Vector3(0, 0.035, 0)), 0.30, 0.27, 0.03, 12, Color(1.0, 0.84, 0.36))
			var mi := MeshInstance3D.new()
			mi.mesh = mk.commit()
			var mat := StandardMaterial3D.new()
			mat.vertex_color_use_as_albedo = true
			mat.vertex_color_is_srgb = true
			mat.roughness = 0.38
			mat.rim_enabled = true
			mat.rim = 0.2
			mi.material_override = mat
			piv.add_child(mi)

			var body := StaticBody3D.new()
			body.collision_layer = Layers.PLATFORM
			body.collision_mask = 0
			# The very wedge you see (a plain box left holes between the petals).
			var cs := CollisionShape3D.new()
			var hull := ConvexPolygonShape3D.new()
			hull.points = PackedVector3Array([p0, p1, p2, p3, p0 + d, p1 + d, p2 + d, p3 + d])
			cs.shape = hull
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
		mi.mesh = _cap_mesh(sz)
		mi.material_override = _tile_mat("tip", col, 0.25)
		mi.position = pos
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
			"pos": pos, "body": body, "cs": cs, "mesh": mi,
			"state": 0, "timer": 0.0, "col": col,
		}

	## A chunky tile with a bevelled edge and a paw print pressed into the top.
	var _cap: ArrayMesh

	func _cap_mesh(sz: Vector3) -> ArrayMesh:
		if _cap == null:
			var mk := MeshKit.new()
			mk.jitter = 0.0
			var lit := Color(1.0, 1.0, 1.0)
			mk.box(Transform3D(Basis.IDENTITY, Vector3(0, -sz.y * 0.5 - 0.04, 0)), Vector3(sz.x, sz.y - 0.08, sz.z), Color(0.70, 0.70, 0.74), Color(0.80, 0.80, 0.84))
			mk.box(Transform3D(Basis.IDENTITY, Vector3(0, -0.06, 0)), Vector3(sz.x - 0.18, 0.12, sz.z - 0.18), Color(0.86, 0.86, 0.90), lit)
			_paw_print(mk, sz.x * 0.30, Color(0.78, 0.78, 0.86))
			_cap = mk.commit()
		return _cap

	static func _paw_print(mk: MeshKit, s: float, col: Color) -> void:
		mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, 0.0, s * 0.35)), s * 0.52, s * 0.48, 0.012, 12, col)
		for k in 4:
			var a := lerpf(-1.05, 1.05, float(k) / 3.0)
			mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(sin(a) * s * 0.92, 0.0, -cos(a) * s * 0.72 + s * 0.25)), s * 0.24, s * 0.21, 0.012, 9, col)

	func _tile_mat(key: String, col: Color, glow: float) -> StandardMaterial3D:
		if not _mats.has(key):
			var mat := StandardMaterial3D.new()
			mat.vertex_color_use_as_albedo = true
			mat.vertex_color_is_srgb = true
			mat.albedo_color = col
			mat.roughness = 0.34
			mat.emission_enabled = true
			mat.emission = col
			mat.emission_energy_multiplier = glow
			_mats[key] = mat
		return _mats[key]

	func _make_hex_mesh(r: float, h: float) -> ArrayMesh:
		var mk := MeshKit.new()
		mk.jitter = 0.0
		# Turned so the flat sides face their neighbours: the tiles then fit
		# together like honeycomb instead of leaving triangular holes.
		var turn := Basis(Vector3.UP, PI / 6.0)
		mk.cylinder(Transform3D(turn, Vector3(0, -h, 0)), r * 0.97, r, h - 0.08, 6, Color(0.66, 0.66, 0.72))
		mk.cylinder(Transform3D(turn, Vector3(0, -0.08, 0)), r, r * 0.90, 0.08, 6, Color(0.90, 0.90, 0.94), true, 1, Color.WHITE)
		_paw_print(mk, r * 0.42, Color(0.80, 0.80, 0.88))
		return mk.commit()

	## Called by player & AI cats when stepping on/near tiles.
	func touch_at(world_pos: Vector3, play_sfx := true) -> void:
		var local := to_local(world_pos)
		if mode == Mode.HEX_A_GONE:
			# Only the one tile under her paws, not its neighbours too.
			var hit: Dictionary = {}
			var hit_d := hex_radius * hex_radius * 1.1
			var layer := layer_for_world_y(world_pos.y)
			for t in tiles_in_layer(layer):
				var tp: Vector3 = t.pos
				if int(t.state) == 2 or absf(local.y - tp.y) > 0.72:
					continue
				var d2 := Vector2(local.x - tp.x, local.z - tp.z).length_squared()
				if d2 < hit_d:
					hit_d = d2
					hit = t
			if not hit.is_empty() and int(hit.state) == 0:
				var dur := 0.72 if Game.is_easy_mode() else 0.50
				hit.state = 1
				hit["max_timer"] = dur
				hit.timer = dur
				(hit.mesh as MeshInstance3D).material_override = _tile_mat("flash", Color.WHITE, 1.5)
				if play_sfx:
					Sfx.note(_step_note % Sfx.SCALE.size(), to_global(hit.pos as Vector3), false, -5.0)
					_step_note += 1
		elif mode == Mode.TIP_TOE:
			var half := tile_size * 0.56
			for t in tiles:
				if int(t.state) != 0:
					continue
				var tp: Vector3 = t.pos
				if absf(local.y - tp.y) > 0.75:
					continue
				if absf(local.x - tp.x) <= half and absf(local.z - tp.z) <= half:
					var mi: MeshInstance3D = t.mesh
					if bool(t.is_real):
						t.state = 3  # lit real tile!
						mi.position = tp
						t["shiver"] = 0.0
						mi.material_override = _tile_mat("lit", Color(0.26, 0.96, 0.90), 1.0)
						if play_sfx:
							Sfx.note(5, to_global(tp))
					else:
						t.state = 1
						t.timer = 0.24 if Game.is_easy_mode() else 0.15
						t["shiver"] = 0.0
						mi.material_override = _tile_mat("fake", Color(1.0, 0.45, 0.72), 1.0)
						if play_sfx:
							Sfx.play("pop", to_global(tp), 0.85)

	func tiles_in_layer(layer: int) -> Array:
		if _hex_by_layer.is_empty():
			return []
		return _hex_by_layer[clampi(layer, 0, _hex_by_layer.size() - 1)]

	func layer_for_world_y(world_y: float) -> int:
		var ly := world_y - global_position.y
		var idx := int(roundf(-ly / layer_spacing))
		return clampi(idx, 0, layer_count - 1)

	## How many of a hex's neighbours are still there (0..6).
	func solid_neighbours(t: Dictionary) -> int:
		var n := 0
		for o in (t.get("neighbors", []) as Array):
			if int((o as Dictionary).state) == 0:
				n += 1
		return n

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

	## A spot on a petal that isn't folding away, near `from` (course space).
	## `slow` cats only notice once the petal has really started to drop.
	func safe_petal_local(from: Vector3, bias: float, slow: bool) -> Vector3:
		var here := atan2(from.z - position.z, from.x - position.x)
		var r := clampf(Vector2(from.x - position.x, from.z - position.z).length(), petal_radius * 0.50, petal_radius * 0.72)
		var best := from
		var best_d := INF
		for t in tiles:
			var ok := int(t.state) == 0 or (slow and int(t.state) == 1 and float(t.timer) > 0.7)
			if not ok:
				continue
			var d := absf(wrapf(float(t.angle) - here, -PI, PI))
			if d < best_d:
				best_d = d
				var a := float(t.angle) + clampf(bias, -0.22, 0.22)
				best = position + Vector3(cos(a) * r, 0.0, sin(a) * r)
		return best

	var _splashes := 0

	## She fell through a pretend tile. After a couple of those the real ones
	## shimmer, so nobody is stuck guessing.
	func splashed() -> void:
		_splashes += 1
		if _splashes != 2:
			return
		for t in tiles:
			if int(t.state) == 0 and bool(t.is_real):
				(t.mesh as MeshInstance3D).material_override = _tile_mat("hint", Color(0.46, 0.72, 0.98), 0.75)

	## Tip-Toe: the tile row at this course z, and the x of a real tile in it
	## (NAN when z is off the grid).
	func row_at(z: float) -> int:
		return int(roundf((position.z - z) / (tile_size + 0.22)))

	func path_x_at(z: float) -> float:
		var r := row_at(z)
		if r < 0 or r >= _tip_path_centers.size():
			return NAN
		return position.x + _tip_path_centers[r].x

	func revealed_x_at(z: float) -> float:
		var r := row_at(z)
		if r < 0 or r >= rows:
			return NAN
		var sum_x := 0.0
		var cnt := 0
		for t in tiles:
			if int(t.get("row", -1)) == r and int(t.state) == 3:
				sum_x += (t.pos as Vector3).x
				cnt += 1
		if cnt == 0:
			return NAN
		return position.x + sum_x / float(cnt)

	func _physics_process(delta: float) -> void:
		if RaceArena.is_countdown_locked():
			return
		var p := get_tree().get_first_node_in_group("player") as KittenPlayer
		if p and p.activity == null and (mode == Mode.HEX_A_GONE or mode == Mode.TIP_TOE):
			if p.is_on_floor():
				touch_at(p.global_position, true)

		if mode == Mode.HEX_A_GONE:
			_pop_cd = maxf(0.0, _pop_cd - delta)
			for t in tiles:
				if int(t.state) == 1:
					var rem := float(t.timer) - delta
					t.timer = rem
					var mi: MeshInstance3D = t.mesh
					var tp: Vector3 = t.pos
					if rem > 0.0:
						var frac := clampf(rem / maxf(float(t.get("max_timer", 0.5)), 0.01), 0.0, 1.0)
						if frac > 0.65:
							mi.material_override = _tile_mat("flash", Color.WHITE, 1.5)
							mi.position = tp + Vector3(sin(rem * 50.0) * 0.04, -0.04, cos(rem * 44.0) * 0.04)
							mi.scale = Vector3.ONE
						elif frac > 0.28:
							var u := (0.65 - frac) / (0.65 - 0.28)
							mi.material_override = _tile_mat("warn", Color(1.0, 0.42, 0.28), 1.3)
							mi.position = tp + Vector3(sin(rem * 68.0) * 0.065, lerpf(-0.04, -0.15, u), cos(rem * 62.0) * 0.065)
							mi.scale = Vector3.ONE
						else:
							var u := 1.0 - frac / 0.28
							mi.scale = Vector3.ONE * lerpf(1.0, 0.32, u)
							mi.position = tp + Vector3(0.0, lerpf(-0.15, -0.50, u), 0.0)
					else:
						t.state = 2
						(t.cs as CollisionShape3D).disabled = true
						mi.visible = false
						var wpos := to_global(tp)
						if _pop_cd <= 0.0 and p != null and p.global_position.distance_to(wpos) <= 14.0:
							Sfx.play("pop", wpos, 0.65, -8.0)
							_pop_cd = 0.09
		elif mode == Mode.TIP_TOE:
			_shiver_cd -= delta
			if _shiver_cd <= 0.0:
				_shiver_cd = _rng.randf_range(1.4, 1.8)
				var fakes: Array[Dictionary] = []
				for t in tiles:
					if int(t.state) == 0 and not bool(t.is_real):
						fakes.append(t)
				var picks := mini(fakes.size(), _rng.randi_range(1, 2))
				for _k in picks:
					var idx := _rng.randi() % fakes.size()
					fakes[idx]["shiver"] = 0.42
					fakes.remove_at(idx)
			for t in tiles:
				var st := int(t.state)
				var mi: MeshInstance3D = t.mesh
				var tp: Vector3 = t.pos
				if st == 0:
					var sh := float(t.get("shiver", 0.0))
					if sh > 0.0:
						sh = maxf(0.0, sh - delta)
						t["shiver"] = sh
						if sh > 0.0:
							mi.position = tp + Vector3(sin(sh * 55.0) * 0.05, 0.0, cos(sh * 48.0) * 0.05)
						else:
							mi.position = tp
				elif st == 1:
					var rem := float(t.timer) - delta
					t.timer = rem
					if rem > 0.0:
						mi.position = tp + Vector3(sin(rem * 55.0) * 0.06, -0.06, cos(rem * 48.0) * 0.06)
					else:
						t.state = 2
						(t.cs as CollisionShape3D).disabled = true
						mi.visible = false
						Sfx.play("pop", to_global(tp), 0.65, -8.0)
		elif mode == Mode.PETAL_STAGE:
			_petal_timer -= delta
			if _petal_timer <= 0.0:
				_petal_timer = 10.0 if Game.is_easy_mode() else 8.0
				var cands: Array[int] = []
				for i in tiles.size():
					if int(tiles[i].state) == 0:
						cands.append(i)
				if cands.size() > 3:
					var n := tiles.size()
					var contig: Array[int] = []
					for drop_i in cands:
						var transitions := 0
						for i in n:
							var a := (i != drop_i and int(tiles[i].state) == 0)
							var next_i := (i + 1) % n
							var b := (next_i != drop_i and int(tiles[next_i].state) == 0)
							if a != b:
								transitions += 1
						if transitions <= 2:
							contig.append(drop_i)
					var pool := contig if not contig.is_empty() else cands
					var pick: Dictionary = tiles[pool[_rng.randi() % pool.size()]]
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
	enum Kind { SPEED_BOOST, WIND_FAN, SLIPPERY_ICE, SCORE_RING, TELEPORTER, BOUNCE_PAD, CHECKPOINT_ARCH, FINISH_RIBBON, FLOATING_CROWN, BOG, WADING_WATER }

	signal scored(racer: Node, points: int, tier_name: String)
	signal checkpoint_reached(racer: Node, cp_xf: Transform3D)
	signal finish_crossed(racer: Node)
	## She splashed into the goo under the Tip-Toe tiles.
	signal bogged(racer: Node)
	signal teleported(racer: Node)

	var kind: Kind = Kind.SPEED_BOOST
	var zone_size := Vector3(4.0, 2.0, 4.0)
	var boost_dir := Vector3(0, 0, -1)
	var boost_power := 4.5
	var slow_mult := 0.56
	var gust_period := 0.0
	var gust_phase := 0.0
	var points := 1
	var ring_radius := 2.4
	var ring_tier := "Bronze"
	var ring_color := Color(0.84, 0.52, 0.28)
	var sway_amp := 0.0
	var sway_speed := 1.4
	var sway_phase := 0.0
	var speed_kick := 0.0
	var dest_local := Vector3.ZERO
	var bounce_height := 5.4
	var forward_boost := 4.2
	var pad_radius := 2.0
	var color_a := Color(0.28, 0.86, 0.56)
	var color_b := Color(1.0, 0.84, 0.30)

	const SLAB_DEPTH := 3.0
	var _spin_node: Node3D
	var _wind_parts: CPUParticles3D
	var _base_x := 0.0
	var _cooldowns: Dictionary = {}
	var _t := 0.0
	var _mark: MeshInstance3D
	var _mark_mat: StandardMaterial3D
	var reached := false
	var _ring_pop := 0.0

	func _ready() -> void:
		_base_x = position.x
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
			Kind.BOG:
				_build_bog()
			Kind.WADING_WATER:
				_build_wading_water()

	func _build_bog() -> void:
		var mk := MeshKit.new()
		mk.box(Transform3D(Basis.IDENTITY, Vector3(0, -0.4, 0)), Vector3(zone_size.x, 0.8, zone_size.z), color_a.darkened(0.25), color_a)
		var rng := RandomNumberGenerator.new()
		rng.seed = 77
		for k in 16:
			var r := rng.randf_range(0.25, 0.7)
			var at := Vector3(rng.randf_range(-0.46, 0.46) * zone_size.x, 0.0, rng.randf_range(-0.46, 0.46) * zone_size.z)
			mk.dome(Transform3D(Basis.IDENTITY, at), r, r * 0.45, color_b, 4, 10, color_a.lightened(0.15))
		mk.make_instance(self, "Bog")

	const BOOST_SHADER := """
shader_type spatial;
render_mode specular_schlick_ggx;
// Bright chevrons gliding along a strip (-Z is the way it whooshes her). Calm on
// purpose: fast bright bands across half the screen are just flicker.
uniform vec3 col_a : source_color = vec3(0.2, 0.8, 0.5);
uniform vec3 col_b : source_color = vec3(1.0, 0.85, 0.3);
uniform float rows = 4.0;
uniform float speed = 1.6;
uniform float solid = 1.0;
void fragment() {
	float v = UV.y * rows + TIME * speed - abs(UV.x - 0.5) * 1.5;
	float s = fract(v);
	float w = max(fwidth(v) * 1.5, 0.10);
	float chev = smoothstep(0.0, w, s) * (1.0 - smoothstep(0.42, 0.42 + w, s));
	// Too far away to tell them apart: one even colour.
	chev = mix(chev, 0.36, smoothstep(0.20, 0.60, fwidth(v)));
	float edge = smoothstep(0.0, 0.07, UV.x) * smoothstep(1.0, 0.93, UV.x);
	float ends = smoothstep(0.0, 0.10, UV.y) * smoothstep(1.0, 0.90, UV.y);
	vec3 base = mix(vec3(1.0), col_a, edge);
	ALBEDO = mix(base, col_b, chev * edge * 0.78);
	EMISSION = mix(col_a * 0.18, col_b * 0.50, chev) * edge * ends;
	ROUGHNESS = 0.3;
	ALPHA = mix(chev * 0.55, 1.0, solid) * ends;
}
"""
	static var _boost_sh: Shader

	func _strip(size: Vector2, a: Color, b: Color, rows: float, speed: float, is_solid: bool) -> void:
		if _boost_sh == null:
			_boost_sh = Shader.new()
			_boost_sh.code = BOOST_SHADER
		var pm := PlaneMesh.new()
		pm.size = size
		var sm := ShaderMaterial.new()
		sm.shader = _boost_sh
		sm.set_shader_parameter("col_a", a)
		sm.set_shader_parameter("col_b", b)
		sm.set_shader_parameter("rows", rows)
		sm.set_shader_parameter("speed", speed)
		sm.set_shader_parameter("solid", 1.0 if is_solid else 0.0)
		var mi := MeshInstance3D.new()
		mi.mesh = pm
		mi.material_override = sm
		mi.position.y = 0.035
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)

	func _build_speed_boost() -> void:
		_strip(Vector2(zone_size.x, zone_size.z), color_a, color_b, maxf(2.0, roundf(zone_size.z / 1.6)), 0.55 + boost_power * 0.06, true)
		var mk := MeshKit.new()
		mk.jitter = 0.0
		for sx: float in [-1.0, 1.0]:
			var lay := Basis(Vector3.RIGHT, PI * 0.5)
			mk.cylinder(Transform3D(lay, Vector3(sx * zone_size.x * 0.5, 0.05, -zone_size.z * 0.5)), 0.11, 0.11, zone_size.z, 8, Color.WHITE)
		mk.make_instance(self, "BoostRails")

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
		_wind_parts = parts

	func _build_ice() -> void:
		_strip(Vector2(zone_size.x, zone_size.z), Color(0.80, 0.95, 1.0), Color(1, 1, 1), 7.0, 0.55, false)

	func _build_wading_water() -> void:
		_strip(Vector2(zone_size.x, zone_size.z), Color(0.18, 0.72, 0.92), Color(0.68, 0.94, 1.0), maxf(2.0, roundf(zone_size.z / 1.8)), 0.42, false)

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

		if points > 0:
			var lbl := Text3D.make("+%d" % points, 0.85 if points < 5 else 1.15, Color.WHITE, ring_color.darkened(0.5), 0.2, 0.0, 0.35)
			lbl.position = Vector3(0, ring_radius + 0.75, 0)
			add_child(lbl)

	func _build_teleporter() -> void:
		var mk := MeshKit.new()
		mk.jitter = 0.0
		mk.cylinder(Transform3D.IDENTITY, 5.6, 5.3, 0.16, 40, Color(0.28, 0.72, 1.0), true, 1, Color(0.40, 0.82, 1.0))
		for k in 24:
			var a := TAU * float(k) / 24.0
			mk.sphere(Transform3D(Basis.IDENTITY, Vector3(cos(a) * 5.5, 0.12, sin(a) * 5.5)), 0.28, Color.WHITE if k % 2 == 0 else Color(0.58, 0.88, 1.0), 6, 10)
		mk.make_instance(self, "SnowTeleporter").set_meta("ground", true)
		# A swirl of snow turning in the middle.
		_spin_node = Node3D.new()
		_spin_node.position.y = 0.18
		add_child(_spin_node)
		var sk := MeshKit.new()
		sk.jitter = 0.0
		for arm in 4:
			for k in 16:
				var u := float(k) / 15.0
				var a := TAU * float(arm) / 4.0 + u * 2.6
				sk.sphere(Transform3D(Basis.IDENTITY, Vector3(cos(a), 0, sin(a)) * lerpf(0.4, 4.8, u)), lerpf(0.16, 0.42, u), Color.WHITE, 5, 8, 0.0, 0.0, 0.45)
		sk.make_instance(_spin_node, "Swirl", false)
		var parts := CPUParticles3D.new()
		parts.amount = 26
		parts.lifetime = 1.8
		parts.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		parts.emission_ring_axis = Vector3.UP
		parts.emission_ring_radius = 5.0
		parts.emission_ring_inner_radius = 1.0
		parts.emission_ring_height = 0.2
		parts.direction = Vector3.UP
		parts.spread = 8.0
		parts.initial_velocity_min = 1.6
		parts.initial_velocity_max = 3.4
		parts.gravity = Vector3.ZERO
		var qm := QuadMesh.new()
		qm.size = Vector2(0.20, 0.20)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		FxMat.sprite(qm, mat, "sparkle")
		parts.mesh = qm
		add_child(parts)

	func _build_bounce_pad() -> void:
		var pad := _BouncePadBody.new()
		pad.pad_radius = pad_radius
		pad.bounce_height = bounce_height
		pad.forward_boost = forward_boost
		pad.color_a = color_a
		pad.color_b = color_b
		add_child(pad)

	## Every checkpoint brings its own slab of solid ground, so popping back to it
	## can never drop her through a gap in the course.
	func _build_checkpoint() -> void:
		var mk := MeshKit.new()
		var floor_mk := MeshKit.new()
		var hw := zone_size.x * 0.5
		var slab := Vector3(zone_size.x - 0.7, 0.5, SLAB_DEPTH)
		floor_mk.box(Transform3D(Basis.IDENTITY, Vector3(0, -0.22, 0)), slab, color_a.darkened(0.12), Color(1.0, 0.98, 0.93))
		var body := StaticBody3D.new()
		body.collision_layer = Layers.WORLD
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = slab
		cs.shape = b
		cs.position = Vector3(0, -0.22, 0)
		body.add_child(cs)
		add_child(body)
		for e: float in [-1.0, 1.0]:
			var cells := 14
			for i in cells:
				if i % 2 == 0:
					floor_mk.box(Transform3D(Basis.IDENTITY, Vector3(lerpf(-slab.x * 0.5, slab.x * 0.5, (float(i) + 0.5) / cells), 0.035, e * (SLAB_DEPTH * 0.5 - 0.2))),
						Vector3(slab.x / cells, 0.02, 0.4), color_a)
		# The big paw print lights up gold once she's been here.
		_mark = MeshInstance3D.new()
		var pmk := MeshKit.new()
		pmk.jitter = 0.0
		RaceTileGrid._paw_print(pmk, 0.62, Color.WHITE)
		_mark.mesh = pmk.commit()
		_mark_mat = StandardMaterial3D.new()
		_mark_mat.albedo_color = color_a
		_mark_mat.emission_enabled = true
		_mark_mat.emission = color_a
		_mark_mat.emission_energy_multiplier = 0.25
		_mark.material_override = _mark_mat
		_mark.position = Vector3(0, 0.035, 0)
		_mark.set_meta("ground", true)
		add_child(_mark)
		for sx: float in [-1.0, 1.0]:
			for k in 6:
				mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(sx * hw, float(k) * 0.72 - 0.3, 0)), 0.27, 0.27, 0.72, 12, Color.WHITE if k % 2 == 0 else color_a, false)
			mk.sphere(Transform3D(Basis.IDENTITY, Vector3(sx * hw, 4.25, 0)), 0.46, color_b, 8, 14)
		# A garland of fat flags on a drooping rope.
		for i in 11:
			var u := (float(i) + 0.5) / 11.0
			var x := lerpf(-hw + 0.4, hw - 0.4, u)
			var y := 4.05 - sin(u * PI) * 0.55
			mk.prism(Transform3D(Basis(Vector3.BACK, PI), Vector3(x, y, 0)), Vector3(0.80, 0.70, 0.12), color_a if i % 2 == 0 else color_b)
			mk.sphere(Transform3D(Basis.IDENTITY, Vector3(x, y, 0)), 0.10, Color.WHITE, 5, 8)
		mk.make_instance(self, "CheckpointArch")
		floor_mk.make_instance(self, "CheckpointSlab").set_meta("ground", true)

	func _finish_floor(z0: float) -> void:
		var mk := MeshKit.new()
		mk.jitter = 0.0
		var cells := 12
		var cw := zone_size.x / float(cells)
		for i in cells:
			for j in 3:
				var col := Color(0.17, 0.14, 0.26) if (i + j) % 2 == 0 else Color.WHITE
				mk.box(Transform3D(Basis.IDENTITY, Vector3(-zone_size.x * 0.5 + (float(i) + 0.5) * cw, 0.015, z0 - float(j) * cw)), Vector3(cw, 0.03, cw), col)
		mk.make_instance(self, "FinishFloor").set_meta("ground", true)

	func _build_finish_ribbon() -> void:
		var mk := MeshKit.new()
		mk.jitter = 0.0
		var hw := zone_size.x * 0.5
		var gold := Color(1.0, 0.82, 0.28)
		for sx: float in [-1.0, 1.0]:
			for k in 8:
				mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(sx * hw, float(k) * 0.72, 0)), 0.42, 0.42, 0.72, 16, gold if k % 2 == 0 else Color.WHITE, k == 0)
			mk.sphere(Transform3D(Basis.IDENTITY, Vector3(sx * hw, 5.95, 0)), 0.66, color_a, 10, 16)
			# A bunch of balloons tied to each side.
			var bcols := [Color(0.98, 0.42, 0.54), Color(0.30, 0.74, 1.0), Color(1.0, 0.80, 0.28), Color(0.34, 0.82, 0.56)]
			for k in 4:
				var a := TAU * float(k) / 4.0 + 0.6
				var at := Vector3(sx * (hw + 0.5) + cos(a) * 0.62, 7.4 + float(k % 2) * 0.75, sin(a) * 0.55)
				mk.sphere(Transform3D(Basis.IDENTITY, at), 0.56, bcols[k], 10, 14, 0.0, 0.0, 1.18)
				mk.cylinder(Transform3D(BuiltLandmark.basis_y(Vector3(sx * hw, 5.9, 0) - at), at), 0.02, 0.02, at.distance_to(Vector3(sx * hw, 5.9, 0)), 4, Color.WHITE, false)
		var lay := Basis(Vector3.BACK, -PI * 0.5)
		for i in 12:
			mk.cylinder(Transform3D(lay, Vector3(-hw + zone_size.x * float(i) / 12.0, 5.75, 0)), 0.46, 0.46, zone_size.x / 12.0, 16, color_a if i % 2 == 0 else Color.WHITE, false)
		mk.make_instance(self, "FinishArch")
		_finish_floor(0.9)
		var sign3 := Text3D.make("FINISH", 1.15, Color(1.0, 0.90, 0.36), Color(0.36, 0.16, 0.42), 0.28, zone_size.x - 2.0, 0.35)
		sign3.position = Vector3(0, 7.2, 0.1)
		add_child(sign3)

	func _build_floating_crown() -> void:
		_spin_node = Node3D.new()
		_spin_node.position = Vector3(0, 2.55, 0)
		add_child(_spin_node)
		var cr := Text3D.crown()
		cr.scale = Vector3.ONE * 1.35
		_spin_node.add_child(cr)
		# Columns and a checkered floor, so this reads as the finish too.
		var mk := MeshKit.new()
		mk.jitter = 0.0
		var hw := zone_size.x * 0.5
		for sx: float in [-1.0, 1.0]:
			for k in 7:
				mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(sx * hw, float(k) * 0.72, 0)), 0.40, 0.40, 0.72, 16, Color.WHITE if k % 2 == 0 else color_a, k == 0)
			mk.sphere(Transform3D(Basis.IDENTITY, Vector3(sx * hw, 5.2, 0)), 0.64, color_a, 10, 16)
		for k in 18:
			var a := TAU * float(k) / 18.0
			mk.sphere(Transform3D(Basis.IDENTITY, Vector3(cos(a) * 2.6, 0.06, sin(a) * 2.6)), 0.20, color_a if k % 2 == 0 else Color.WHITE, 6, 10)
		mk.make_instance(self, "CrownStage")
		_finish_floor(4.6)
		var sign3 := Text3D.make("GRAB THE CROWN!", 0.85, Color(1.0, 0.90, 0.36), Color(0.36, 0.16, 0.42), 0.24, zone_size.x - 1.6, 0.35)
		sign3.position = Vector3(0, 5.6, 0)
		add_child(sign3)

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
				_spin_node.position.y = 2.55 + sin(_t * 3.0) * 0.22
			elif kind == Kind.SCORE_RING:
				_ring_pop = maxf(0.0, _ring_pop - delta * 2.2)
				_spin_node.rotation.z += delta * (0.85 + _ring_pop * 9.0)
				_spin_node.scale = Vector3.ONE * (1.0 + sin(_ring_pop * PI) * 0.28)
			elif kind == Kind.TELEPORTER:
				_spin_node.rotation.y += delta * 2.2
		if kind == Kind.SCORE_RING and sway_amp > 0.0:
			position.x = _base_x + sin(_t * sway_speed + sway_phase) * sway_amp
		var wind_on := true
		if kind == Kind.WIND_FAN:
			if gust_period > 0.0:
				wind_on = sin(_t * TAU / gust_period + gust_phase) > -0.15
			if _wind_parts:
				_wind_parts.emitting = wind_on

		var p := get_tree().get_first_node_in_group("player") as KittenPlayer
		if p == null or p.activity != null:
			return
		var local := to_local(p.global_position)
		match kind:
			Kind.SPEED_BOOST:
				if absf(local.x) <= zone_size.x * 0.5 and absf(local.z) <= zone_size.z * 0.5 and local.y >= -0.3 and local.y <= 1.8:
					p.apply_zone_boost((global_basis * boost_dir.normalized()), boost_power, 0.40)
					if not _cooldowns.has("p"):
						_cooldowns["p"] = 1.1
						Sfx.play("swoosh", p.global_position, 1.4, -4.0)
			Kind.WIND_FAN:
				var easy := 0.65 if Game.is_easy_mode() else 1.0
				if wind_on and absf(local.x) <= zone_size.x * 0.5 and absf(local.z) <= zone_size.z * 0.5 and local.y >= -0.4 and local.y <= 3.2:
					p.apply_zone_wind((global_basis * boost_dir.normalized()), boost_power * easy)
			Kind.SLIPPERY_ICE:
				if absf(local.x) <= zone_size.x * 0.5 and absf(local.z) <= zone_size.z * 0.5 and local.y >= -0.4 and local.y <= 1.4:
					p.apply_zone_ice((global_basis * boost_dir.normalized()), boost_power)
			Kind.WADING_WATER:
				if absf(local.x) <= zone_size.x * 0.5 and absf(local.z) <= zone_size.z * 0.5 and local.y >= -0.4 and local.y <= 1.4:
					p.apply_zone_slow(slow_mult)
					if not _cooldowns.has("p") and Vector2(p.velocity.x, p.velocity.z).length() > 0.8:
						_cooldowns["p"] = 0.36
						Sfx.play("step_water", p.global_position, randf_range(0.92, 1.12), -6.0)
			Kind.SCORE_RING:
				if not _cooldowns.has("p"):
					if Vector2(local.x, local.y).length() <= ring_radius + 0.45 and absf(local.z) <= 1.2:
						_cooldowns["p"] = 4.0
						_ring_pop = 1.0
						Sfx.play("ring_score", global_position, 1.0 + float(points) * 0.08)
						if speed_kick > 0.0:
							p.apply_zone_boost(-global_basis.z, speed_kick, 0.55)
						if points > 0:
							scored.emit(p, points, ring_tier)
			Kind.TELEPORTER:
				if not _cooldowns.has("p") and Vector2(local.x, local.z).length() <= 5.6 and absf(local.y) <= 2.4:
					_cooldowns["p"] = 1.2
					var parent_n := get_parent() as Node3D
					var world_dest := parent_n.to_global(dest_local) if parent_n else dest_local
					p.place_at(world_dest, PI)
					Sfx.play("sparkle", world_dest, 1.25)
					teleported.emit(p)
			Kind.CHECKPOINT_ARCH:
				# Passing it counts however high she sails over on a bounce.
				if not reached and absf(local.x) <= zone_size.x * 0.75 and local.z <= 1.4 and local.y >= -1.2:
					reach()
					Sfx.play("ring_score", global_position, 1.15, -3.0)
					checkpoint_reached.emit(p, Transform3D(Basis.IDENTITY, global_position + Vector3.UP * 0.25))
			Kind.BOG:
				if not _cooldowns.has("p") and absf(local.x) <= zone_size.x * 0.5 and absf(local.z) <= zone_size.z * 0.5 and local.y <= 0.55 and local.y >= -3.0:
					_cooldowns["p"] = 0.5
					Sfx.play("splash", p.global_position, 1.15, -4.0)
					bogged.emit(p)
			Kind.FINISH_RIBBON:
				if not _cooldowns.has("p") and absf(local.x) <= zone_size.x * 0.6 and local.z <= 0.8 and local.z >= -6.0 and local.y >= -1.5 and local.y <= 9.0:
					_cooldowns["p"] = 999.0
					finish_crossed.emit(p)
			Kind.FLOATING_CROWN:
				if not _cooldowns.has("p") and local.y >= 0.75 and local.distance_to(Vector3(0, _spin_node.position.y, 0)) <= 2.15:
					_cooldowns["p"] = 999.0
					finish_crossed.emit(p)

	## Checkpoint: light up the paw print and give it a happy hop.
	func reach() -> void:
		reached = true
		if _mark == null:
			return
		_mark_mat.albedo_color = Color(1.0, 0.80, 0.24)
		_mark_mat.emission = Color(1.0, 0.80, 0.24)
		_mark_mat.emission_energy_multiplier = 1.3
		var tw := _mark.create_tween()
		tw.tween_property(_mark, "scale", Vector3(1.5, 4.0, 1.5), 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(_mark, "scale", Vector3.ONE * 1.15, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

	## A rival going through a ring. She only scores one she was `trying` for
	## (her flight is approximate, so the height isn't held against her).
	func try_ai_score(ai_node: Node3D, trying: bool) -> int:
		var key := str(ai_node.get_instance_id())
		if not trying or _cooldowns.has(key):
			return 0
		var local := to_local(ai_node.global_position)
		if absf(local.x) <= ring_radius and absf(local.y) <= ring_radius + 2.6 and absf(local.z) <= 1.0:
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
		mk.jitter = 0.0
		# A fat tube round a springy dome, with a bullseye for the big bounce.
		mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -0.42, 0)), pad_radius * 0.82, pad_radius * 0.96, 0.36, 32, color_a.darkened(0.2))
		var tube := 0.20
		var seg := 32
		for i in seg:
			var a := TAU * float(i) / seg
			var b := TAU * float(i + 1) / seg
			var p0 := Vector3(cos(a), 0, sin(a)) * (pad_radius - tube)
			var p1 := Vector3(cos(b), 0, sin(b)) * (pad_radius - tube)
			mk.cylinder(Transform3D(BuiltLandmark.basis_y(p1 - p0), p0 + Vector3(0, 0.0, 0)), tube, tube, p0.distance_to(p1) * 1.04, 8, color_a if (i / 4) % 2 == 0 else Color.WHITE, false)
		mk.dome(Transform3D(Basis.IDENTITY, Vector3(0, -0.06, 0)), pad_radius - tube, 0.16, color_a.lightened(0.18), 4, 32, color_a)
		mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, 0.04, 0)), pad_radius * 0.50, pad_radius * 0.48, 0.07, 28, color_b)
		mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, 0.10, 0)), pad_radius * 0.28, pad_radius * 0.26, 0.04, 22, Color(1.0, 0.80, 0.24))
		mk.make_instance(_visual, "BouncePadMesh").set_meta("ground", true)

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

	## A rival landed on it: how high she goes.
	func bounce_rival() -> float:
		_squash = 1.0
		set_physics_process(true)
		return bounce_height * 0.95

	func bounce_for(p: KittenPlayer) -> float:
		_squash = 1.0
		set_physics_process(true)
		var d := Vector2(p.global_position.x - global_position.x, p.global_position.z - global_position.z).length()
		var bullseye := d < pad_radius * 0.45
		var h := bounce_height * (1.16 if bullseye else 1.0)
		if forward_boost > 0.1:
			var fwd := -global_basis.z
			var side := global_basis.x
			var cur_side := p.velocity.dot(side) * 0.75
			var cur_fwd := maxf(p.velocity.dot(fwd), forward_boost * (1.18 if bullseye else 1.0))
			p.velocity.x = fwd.x * cur_fwd + side.x * cur_side
			p.velocity.z = fwd.z * cur_fwd + side.z * cur_side
			p._momentum = maxf(p._momentum, 0.55)
		Sfx.play("boing", global_position, 1.22 if bullseye else 1.0)
		if bullseye:
			Sfx.play("ring_score", global_position, 1.35, -4.0)
			_spawn_bullseye_burst()
		Game.rumble(0.24, 0.32, 0.09)
		return h

	func _spawn_bullseye_burst() -> void:
		var parts := CPUParticles3D.new()
		parts.one_shot = true
		parts.amount = 16
		parts.lifetime = 0.55
		parts.explosiveness = 0.92
		parts.direction = Vector3.UP
		parts.spread = 58.0
		parts.initial_velocity_min = 3.2
		parts.initial_velocity_max = 6.2
		parts.gravity = Vector3(0.0, -7.5, 0.0)
		parts.position = Vector3(0.0, 0.25, 0.0)
		var qm := QuadMesh.new()
		qm.size = Vector2(0.26, 0.26)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.albedo_color = Color(1.0, 0.88, 0.32)
		FxMat.sprite(qm, mat, "sparkle")
		parts.mesh = qm
		add_child(parts)
		parts.emitting = true
		parts.finished.connect(parts.queue_free)

	func _physics_process(delta: float) -> void:
		_squash = maxf(0.0, _squash - delta * 3.8)
		if _visual:
			var s := sin(_squash * PI * 2.0) * _squash * 0.22
			_visual.scale = Vector3(1.0 + s * 0.6, 1.0 - s * 2.6, 1.0 + s * 0.6)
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
			# Chunky wafer squares, and icing dripping over the top edge.
			for gx in 3:
				for gy in 3:
					mk.box(Transform3D(Basis.IDENTITY, Vector3((float(gx) - 1.0) * w / 3.2, wall_height * (0.20 + 0.27 * float(gy)), 0.0)), Vector3(w / 3.9, wall_height * 0.20, 0.54), wall_color.lightened(0.14))
			for k in 6:
				var dx := lerpf(-w * 0.42, w * 0.42, float(k) / 5.0)
				mk.sphere(Transform3D(Basis.IDENTITY, Vector3(dx, wall_height - 0.04, 0)), w / 9.0, trim_color, 7, 12, 0.0, 0.0, 0.8 + 0.5 * float(k % 2))
			mk.make_instance(body, "GateWall_%d" % i)
			var cs := CollisionShape3D.new()
			var b := BoxShape3D.new()
			b.size = Vector3(w, wall_height, 0.44)
			cs.shape = b
			cs.position = Vector3(0, wall_height * 0.5, 0)
			body.add_child(cs)
			add_child(body)
			var strip_mi := MeshInstance3D.new()
			var sbm := BoxMesh.new()
			sbm.size = Vector3(w * 0.94, 0.055, 0.76)
			strip_mi.mesh = sbm
			var smat := StandardMaterial3D.new()
			smat.albedo_color = Color(0.22, 0.96, 0.64)
			smat.emission_enabled = true
			smat.emission = Color(0.22, 0.96, 0.64)
			smat.emission_energy_multiplier = 1.25
			strip_mi.material_override = smat
			strip_mi.position = Vector3(cx, 0.04, 0.0)
			strip_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(strip_mi)
			_walls.append({"body": body, "phase": float(i) * (TAU / float(count)), "strip_mat": smat})
		smk.make_instance(self, "GateShadows")

	## Is the wall in front of this x down far enough to run over?
	func lane_open(x: float) -> bool:
		var step := total_width / float(count)
		var i := clampi(int(floorf((x - position.x + total_width * 0.5) / step)), 0, count - 1)
		return (_walls[i].body as Node3D).position.y < -wall_height * 0.82

	func _physics_process(delta: float) -> void:
		var easy := 0.75 if Game.is_easy_mode() else 1.0
		_t += delta * easy
		for w_d in _walls:
			var s := 0.5 + 0.5 * sin(_t * TAU / period + float(w_d.phase))
			var body: AnimatableBody3D = w_d.body
			# Smoothly sinks into the floor so cats can run right over!
			body.position.y = lerpf(-wall_height - 0.1, 0.0, smoothstep(0.15, 0.85, s))
			var smat: StandardMaterial3D = w_d.strip_mat
			if body.position.y < -wall_height * 0.80:
				var mint := Color(0.22, 0.96, 0.64)
				smat.albedo_color = mint
				smat.emission = mint
				smat.emission_energy_multiplier = 1.25
			else:
				var pulse := 0.55 + 0.45 * sin(_t * 9.0 + float(w_d.phase))
				var warn := Color(1.0, 0.46, 0.28)
				smat.albedo_color = warn
				smat.emission = warn
				smat.emission_energy_multiplier = 0.65 + 0.85 * pulse


# ---------------------------------------------------------------------------
# 8. BullseyeWheel — Spinning mount for Ski Fall bottom rings
# ---------------------------------------------------------------------------
class BullseyeWheel extends Node3D:
	var spin_speed := 0.55

	func _physics_process(delta: float) -> void:
		if RaceArena.is_countdown_locked():
			return
		var easy := 0.70 if Game.is_easy_mode() else 1.0
		rotation.z += spin_speed * easy * delta

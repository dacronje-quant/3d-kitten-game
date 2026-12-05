@tool
class_name ClimbPlatform
extends AnimatableBody3D
## One platform of a climb. It builds its own mesh and collision from a few
## exported values, so a baked ClimbPath stays tiny in the .tscn and every
## platform can still be moved or resized by hand in the inspector.
##
## The node's origin is the centre of the walkable top surface.

## (New styles go at the end: baked scenes store the number.)
enum Style { PAD, STUMP, BRANCH, MUSHROOM, LEAF, HANGING, CHECKPOINT, DECK, ROCK, CRATE, BARREL,
	SPINNER, CRUMBLE, BLINK, LIFT, PENDULUM, ORBIT, BLOCK, SPIKES, SWEEPER, CONVEYOR, LASER, BRIDGE, LADDER }
## Which island it is dressed for (same shapes, island colours and props).
enum Look { OAK, BEACH, MUSHROOM, CANDY, SNOW, WIZARD, SKY, FAIRY, JUNGLE, POTION, CRYSTAL, STARRY, CLOCKWORK }

@export var style: Style = Style.PAD:
	set(v):
		style = v
		_queue_build()
@export var look: Look = Look.OAK:
	set(v):
		look = v
		_queue_build()
## Landing radius (the half-width for branches).
@export var radius := 1.1:
	set(v):
		radius = v
		_queue_build()
@export var thickness := 0.45:
	set(v):
		thickness = v
		_queue_build()
## BRANCH: length from the trunk. STUMP: height down to the ground.
@export var length := 2.6:
	set(v):
		length = v
		_queue_build()
## DECK: the trunk radius in the middle of the ring.
@export var inner_radius := 1.5:
	set(v):
		inner_radius = v
		_queue_build()
## DECK: angles (radians, local) where the railing has an opening.
@export var gaps: PackedFloat32Array = PackedFloat32Array():
	set(v):
		gaps = v
		_queue_build()
## Direction (local, horizontal) from this platform back to the landmark axis.
@export var to_axis := Vector3(-1, 0, 0):
	set(v):
		to_axis = v
		_queue_build()
## Distance from the centre back to the trunk surface (brackets and stems reach it).
@export var attach := 0.0:
	set(v):
		attach = v
		_queue_build()
## LEAF: offset of the far end of the ride, and the round-trip time.
@export var travel := Vector3.ZERO:
	set(v):
		travel = v
		if is_inside_tree():
			_sync_physics()
@export var period := 5.0
@export var bounce_height := 4.6
@export var color_seed := 0:
	set(v):
		color_seed = v
		_queue_build()
## DECK: railing on the inner edge (a balcony round the inside of a hollow tower).
@export var rail_inside := false:
	set(v):
		rail_inside = v
		_queue_build()
## CONVEYOR: which way the belt carries her (local, m/s). The belt lies along it.
@export var push := Vector3.ZERO:
	set(v):
		push = v
		_queue_build()
## SPIKES / SWEEPER / LASER: where a zap sends her (parent-local; zero = her last safe spot).
@export var respawn_at := Vector3.ZERO
## LASER: the laser gate across the jump onto this platform.
@export var gate_path: NodePath
## BRIDGE: from this end (the origin) to the far end, in local space.
@export var span := Vector3.ZERO:
	set(v):
		span = v
		_queue_build()
## BRIDGE: where the hurdle bars sit, as fractions of the way across.
@export var hurdles: PackedFloat32Array = PackedFloat32Array():
	set(v):
		hurdles = v
		_queue_build()
## BRIDGE: how far the hurdle bars slide to and fro along the walkway (m; 0 = they
## stand still). Sliding, they're laser bars to time a hop over.
@export var hurdle_slide := 0.0:
	set(v):
		hurdle_slide = v
		_queue_build()
## SWEEPER: how many laser arms turn on the hub (1, or 2 opposite each other).
@export var arms := 1:
	set(v):
		arms = v
		_queue_build()
## LADDER: the foot of the ladder (local), and the climb that runs it.
@export var ladder_foot := Vector3.ZERO:
	set(v):
		ladder_foot = v
		_queue_build()
@export var ladder_path: NodePath

## SPIKES: one cycle (down, a warning wiggle, then up).
const SPIKE_PERIOD := 4.2
const SPIKE_WARN := 2.4
const SPIKE_UP := 3.0
## SWEEPER: seconds per turn of the laser arm, and the hub's size.
const SWEEP_TIME := 3.4
const HUB_R := 0.55
const HUB_H := 0.5
## Beam height above the sweeper's top: she's safe once her paws are above it.
const BEAM_Y := 0.32
## BRIDGE: seconds for sliding hurdle bars to go there and back.
const HURDLE_PERIOD := 3.2

var _origin := Vector3.ZERO
var _time := 0.0
var _crumble := -1.0
var _solid := true
var _shapes: Array[CollisionShape3D] = []
var _squash := 0.0
var _visual: Node3D
var _pending := false
## Moving parts drawn apart from the body: spikes, the sweeper arm, belt arrows.
var _part: Node3D
var _ghost: MeshInstance3D
var _warn_ring: MeshInstance3D
var _spike_state := 0
var _player: KittenPlayer


func _ready() -> void:
	_origin = position
	sync_to_physics = true
	collision_layer = Layers.PLATFORM
	collision_mask = 0
	_build()
	_sync_physics()


func _needs_physics() -> bool:
	if Engine.is_editor_hint():
		return false
	if travel != Vector3.ZERO or _crumble >= 0.0 or _squash > 0.0:
		return true
	match style:
		Style.SPINNER, Style.BLINK, Style.SPIKES, Style.SWEEPER:
			return true
		Style.BRIDGE:
			return not hurdles.is_empty()
		Style.CONVEYOR:
			return _part != null and push != Vector3.ZERO
	return false


func _sync_physics() -> void:
	set_physics_process(_needs_physics())


func _queue_build() -> void:
	if not is_inside_tree() or _pending:
		return
	_pending = true
	(func() -> void:
		_pending = false
		_build()).call_deferred()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var haz_scale := 0.75 if (Game.is_easy_mode() and style in [Style.BLINK, Style.SPIKES, Style.SWEEPER, Style.BRIDGE]) else 1.0
	_time += delta * haz_scale
	if travel != Vector3.ZERO:
		position = position_at(_time)
	match style:
		Style.SPINNER:
			rotation.y += (1.0 if color_seed % 2 == 0 else -1.0) * 0.9 * delta
		Style.BLINK:
			var on := will_be_solid(0.0)
			if on != _solid:
				_set_solid(on)
			var ph := _blink_phase(_time)
			if _visual:
				# It shrinks away in plain sight before it's gone (it used to strobe).
				_visual.visible = ph < 3.8
				var left := 1.0 - smoothstep(3.2, 3.8, ph)
				var k := (0.35 + 0.65 * left) * smoothstep(-0.02, 0.16, ph)
				_visual.scale = Vector3(k, 1.0, k)
			if _ghost:
				_ghost.visible = ph >= 3.2
				if _ghost.visible:
					var gm := _ghost.material_override as StandardMaterial3D
					if gm:
						var a := 0.22 if ph < 3.8 else (0.26 + 0.46 * smoothstep(3.9, 4.55, ph))
						gm.albedo_color = Color(0.55, 0.92, 1.0, a)
		Style.CRUMBLE:
			if _crumble >= 0.0:
				_crumble += delta
				if _visual:
					if _crumble < 1.2:
						_visual.position = Vector3(sin(_crumble * 70.0) * 0.05, 0, cos(_crumble * 55.0) * 0.05)
					elif _crumble < 4.0:
						if _solid:
							_set_solid(false)
							Sfx.play("pop", global_position, 0.5)
						_visual.position = Vector3(0, -(_crumble - 1.2) * (_crumble - 1.2) * 6.0, 0)
						_visual.visible = _crumble < 2.4
					else:
						_crumble = -1.0
						_set_solid(true)
						_visual.position = Vector3.ZERO
						_visual.visible = true
						_visual.scale = Vector3.ONE * 0.2
						create_tween().tween_property(_visual, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK)
						_sync_physics()
		Style.SPIKES:
			_update_spikes()
		Style.SWEEPER:
			if _part:
				_part.rotation.y = -arm_angle(0.0)
			var p := _find_player()
			if p and p.activity == null:
				var local := to_local(p.global_position)
				if local.y > -0.6 and local.y < BEAM_Y + 0.1 and sweep_hits(local, 0.0):
					zap(p)
		Style.BRIDGE:
			if _part and hurdle_slide > 0.0:
				_part.position = span.normalized() * hurdle_shift(0.0)
			var bp := _find_player()
			if bp and bp.activity == null and not hurdles.is_empty() and hurdle_hit(bp.global_position):
				zap(bp)
		Style.CONVEYOR:
			if _part and push != Vector3.ZERO:
				var dir := Vector3(push.x, 0.0, push.z).normalized()
				_part.position = dir * fmod(_time * push.length(), 0.7)
	if _squash > 0.0 and _visual:
		_squash = maxf(0.0, _squash - delta * 3.0)
		var s := sin(_squash * PI * 2.0) * _squash * 0.25
		_visual.scale = Vector3(1.0 + s, 1.0 - s, 1.0 + s)
		if _squash <= 0.0:
			_sync_physics()


## Local-parent position of a moving platform at time `t` (starts at its origin).
func position_at(t: float) -> Vector3:
	if travel == Vector3.ZERO:
		return _origin
	match style:
		Style.PENDULUM:
			return _origin + travel * sin(TAU * t / period)
		Style.ORBIT:
			var r := travel.length()
			var a := TAU * t / period
			return _origin + Vector3(cos(a) * r, 0.0, sin(a) * r)
	return _origin + travel * (0.5 - 0.5 * cos(TAU * t / period))


## BLINK: true if the platform will be there in `dt` seconds (and a bit after).
func will_be_solid(dt: float) -> bool:
	if style != Style.BLINK:
		return _solid
	var ph := _blink_phase(_time + dt)
	return ph < 3.8


func _blink_phase(t: float) -> float:
	return fmod(t + float(color_seed % 7) * 0.6, 4.6)


## The player calls this every frame she stands on it (crumbling platforms,
## spikes, conveyor belts).
func on_stood(p: Node) -> void:
	if style == Style.CRUMBLE and _crumble < 0.0:
		_crumble = 0.0
		set_physics_process(true)
		Sfx.play("click", global_position, 0.6)
	elif style == Style.SPIKES and spikes_up(0.0):
		zap(p as KittenPlayer)
	elif style == Style.CONVEYOR and push != Vector3.ZERO and p is Node3D:
		var n := p as Node3D
		n.global_position += global_basis * Vector3(push.x, 0.0, push.z) * get_physics_process_delta_time()


# ---------------------------------------------------------------------------
# Hazards (the Wizard's Tower)
# ---------------------------------------------------------------------------

## The wizard's spell: grow in from nothing with a springy pop.
func pop_in(seconds := 0.35) -> void:
	if _visual == null:
		return
	_visual.scale = Vector3.ONE * 0.05
	var tw := create_tween()
	tw.tween_property(_visual, "scale", Vector3.ONE, seconds).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## False while it's hidden waiting for the wizard (or still popping in).
func is_conjured() -> bool:
	return process_mode != Node.PROCESS_MODE_DISABLED and not has_meta("conjuring")


## True for platforms that can zap her while she stands on them.
func is_hazard() -> bool:
	return style == Style.SPIKES or style == Style.SWEEPER


## SPIKES: will the spikes be up `dt` seconds from now?
func spikes_up(dt: float) -> bool:
	return style == Style.SPIKES and _spike_phase(_time + dt) >= SPIKE_UP


func _spike_phase(t: float) -> float:
	return fmod(t + float(color_seed % 5) * 0.83, SPIKE_PERIOD)


## SWEEPER: the laser arm's angle `dt` seconds from now (local, radians).
func arm_angle(dt: float) -> float:
	var spin := 1.0 if color_seed % 2 == 0 else -1.0
	return wrapf(spin * TAU * (_time + dt) / SWEEP_TIME + float(color_seed % 7), -PI, PI)


## SWEEPER: would the arm hit a kitten standing at `local` (platform space)?
func sweep_hits(local: Vector3, dt: float) -> bool:
	var rho := Vector2(local.x, local.z).length()
	if rho < HUB_R - 0.05 or rho > radius + 0.35:
		return false
	var phi := atan2(local.z, local.x)
	var half := 0.42 / maxf(rho, 0.4)
	var off := absf(wrapf(arm_angle(dt) - phi, -PI, PI))
	if arms >= 2:
		# The second arm points the other way.
		off = minf(off, absf(wrapf(arm_angle(dt) + PI - phi, -PI, PI)))
	return off < half


## Would a kitten standing at `world_pos` be zapped at any moment between
## `dt0` and `dt0 + span` seconds from now? (The climb bot plans with this.)
func danger(world_pos: Vector3, dt0: float, span: float) -> bool:
	var t := dt0
	var local := to_local(world_pos)
	local.y = 0.0
	while t <= dt0 + span:
		if style == Style.SPIKES and spikes_up(t):
			return true
		if style == Style.SWEEPER and sweep_hits(local, t):
			return true
		t += 0.05
	return false


## BRIDGE: the far end of the walkway (world).
func far_end() -> Vector3:
	return to_global(span)


## BRIDGE: how far along the walkway (0 at this end, 1 at the far end) and how
## high above its deck a point is.
func _along(world_pos: Vector3) -> Vector3:
	var local := to_local(world_pos)
	var length := span.length()
	if length < 0.01:
		return Vector3.ZERO
	var axis := span / length
	var t := local.dot(axis) / length
	var side := (local - axis * local.dot(axis))
	var above := local.y - span.y * clampf(t, 0.0, 1.0)
	return Vector3(t, above, Vector2(side.x, side.z).length())


## BRIDGE: is a kitten at `world_pos` touching a hurdle bar?
func hurdle_hit(world_pos: Vector3) -> bool:
	var a := _along(world_pos)
	if a.y > 0.42 or a.y < -0.5 or a.z > radius + 0.25:
		return false
	var length := span.length()
	var shift := hurdle_shift(0.0)
	for h in hurdles:
		if absf(a.x * length - (h * length + shift)) < 0.37:
			return true
	return false


## BRIDGE: is there a hurdle within `dist` metres ahead of her (toward the far end)?
func hurdle_ahead(world_pos: Vector3, dist: float) -> bool:
	var a := _along(world_pos)
	var length := span.length()
	var shift := hurdle_shift(0.0)
	for h in hurdles:
		var d := h * length + shift - a.x * length
		if d > 0.25 and d < dist:
			return true
	return false


## BRIDGE: how far the sliding hurdle bars are from where they rest, `dt` seconds
## from now (metres along the walkway; 0 for bars that stand still).
func hurdle_shift(dt := 0.0) -> float:
	if hurdle_slide <= 0.0:
		return 0.0
	return hurdle_slide * sin(TAU * (_time + dt) / HURDLE_PERIOD + float(color_seed % 5))


## LADDER: the climb at the foot of the ladder (or null).
func ladder() -> Node3D:
	if ladder_path.is_empty():
		return null
	return get_node_or_null(ladder_path) as Node3D


## LASER: the gate across the jump onto this platform (or null).
func gate() -> Node3D:
	if gate_path.is_empty():
		return null
	return get_node_or_null(gate_path) as Node3D


## Sparkle her back to safety (the platform before the hazard).
func zap(p: KittenPlayer) -> void:
	if p == null:
		return
	var where := Vector3.INF
	if respawn_at != Vector3.ZERO:
		where = (get_parent() as Node3D).global_transform * respawn_at
	LaserGate.zap_player(p, where, global_position)


func _find_player() -> KittenPlayer:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as KittenPlayer
	return _player


func _update_spikes() -> void:
	if _part == null:
		return
	var ph := _spike_phase(_time)
	var state := 0 if ph < SPIKE_WARN else (1 if ph < SPIKE_UP else 2)
	if state != _spike_state:
		_spike_state = state
		var near := _find_player() != null and _player.global_position.distance_to(global_position) < 9.0
		if near and state == 1:
			Sfx.play("click", global_position, 0.8, -4.0)
		elif near and state == 2:
			Sfx.play("pop", global_position, 0.6, -2.0)
	match state:
		0:
			_part.position = Vector3(0, -0.52, 0)
			if _warn_ring:
				_warn_ring.visible = false
		1:
			# Warning: the tips peek out and rattle.
			_part.position = Vector3(sin(_time * 60.0) * 0.02, -0.36, 0)
			if _warn_ring:
				_warn_ring.visible = true
				var wm := _warn_ring.material_override as StandardMaterial3D
				if wm:
					wm.albedo_color = Color(1.0, 0.72, 0.18, 0.45 + 0.35 * absf(sin(_time * 16.0)))
		2:
			_part.position = Vector3(0, lerpf(-0.36, 0.0, clampf((ph - SPIKE_UP) / 0.08, 0.0, 1.0)), 0)
			if _warn_ring:
				_warn_ring.visible = true
				var wm := _warn_ring.material_override as StandardMaterial3D
				if wm:
					wm.albedo_color = Color(1.0, 0.25, 0.36, 0.86)


func _set_solid(on: bool) -> void:
	_solid = on
	for cs in _shapes:
		if is_instance_valid(cs):
			cs.set_deferred("disabled", not on)


func ride_time() -> float:
	return _time


func is_bouncy() -> bool:
	return style == Style.MUSHROOM


## Called by the player when she lands on a bouncy platform.
func bounce() -> float:
	_squash = 1.0
	set_physics_process(true)
	return bounce_height


# ---------------------------------------------------------------------------
# Building
# ---------------------------------------------------------------------------

func _build() -> void:
	for c in get_children(true):
		if c.has_meta("_plat_built"):
			remove_child(c)
			c.queue_free()
	var mk := MeshKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = color_seed
	var shapes: Array = []
	_part = null
	_ghost = null
	_warn_ring = null
	match style:
		Style.PAD:
			_pad(mk, rng, shapes)
		Style.STUMP:
			_stump(mk, rng, shapes)
		Style.BRANCH:
			_branch(mk, rng, shapes)
		Style.MUSHROOM:
			_mushroom(mk, rng, shapes)
		Style.LEAF:
			_leaf(mk, rng, shapes)
		Style.HANGING:
			_hanging(mk, rng, shapes)
		Style.CHECKPOINT:
			_checkpoint(mk, rng, shapes)
		Style.DECK:
			_deck(mk, rng, shapes)
		Style.ROCK:
			_rock(mk, rng, shapes)
		Style.CRATE:
			_crate(mk, rng, shapes)
		Style.BARREL:
			_barrel(mk, rng, shapes)
		Style.SPINNER:
			_spinner(mk, rng, shapes)
		Style.CRUMBLE:
			_crumble_slab(mk, rng, shapes)
		Style.BLINK:
			_blink_pad(mk, rng, shapes)
		Style.LIFT:
			_lift(mk, rng, shapes)
		Style.PENDULUM:
			_pendulum(mk, rng, shapes)
		Style.ORBIT:
			_orbit(mk, rng, shapes)
		Style.BLOCK:
			_block(mk, rng, shapes)
		Style.SPIKES:
			_spike_pad(mk, rng, shapes)
		Style.SWEEPER:
			_sweeper(mk, rng, shapes)
		Style.CONVEYOR:
			_conveyor(mk, rng, shapes)
		Style.LASER:
			_pad(mk, rng, shapes)
			_laser_marks(mk)
		Style.BRIDGE:
			_bridge(mk, rng, shapes)
		Style.LADDER:
			_pad(mk, rng, shapes)
			_ladder(mk)
	_visual = Node3D.new()
	_visual.name = "Visual"
	_visual.set_meta("_plat_built", true)
	add_child(_visual, false, Node.INTERNAL_MODE_BACK)
	var mi := MeshInstance3D.new()
	mi.mesh = mk.commit()
	_visual.add_child(mi)
	if _part:
		# Moving parts ride inside the visual so a conjure pop-in scales them too.
		_visual.add_child(_part)
	if style == Style.BLINK:
		_ghost = _make_ring(radius - 0.16, radius + 0.04, 24, 0.02, Color(0.55, 0.92, 1.0, 0.32), true)
		_ghost.set_meta("_plat_built", true)
		_ghost.visible = false
		add_child(_ghost, false, Node.INTERNAL_MODE_BACK)
	elif style == Style.SPIKES:
		_warn_ring = _make_ring(radius - 0.16, radius + 0.04, 24, 0.02, Color(1.0, 0.72, 0.18, 0.6), false)
		_warn_ring.visible = false
		_visual.add_child(_warn_ring)
	elif style == Style.SWEEPER:
		_warn_ring = _make_ring(radius - 0.12, radius + 0.03, 28, 0.015, Color(1.0, 0.42, 0.54, 0.38), false)
		_visual.add_child(_warn_ring)
	_shapes.clear()
	for s in shapes:
		var cs := CollisionShape3D.new()
		cs.shape = s[0]
		cs.transform = s[1]
		cs.set_meta("_plat_built", true)
		add_child(cs, false, Node.INTERNAL_MODE_BACK)
		_shapes.append(cs)
	_sync_physics()


func _cyl_shape(r: float, h: float, y_center: float) -> Array:
	var c := CylinderShape3D.new()
	c.radius = r
	c.height = h
	return [c, Transform3D(Basis.IDENTITY, Vector3(0, y_center, 0))]


func _box_shape(size: Vector3, xf: Transform3D) -> Array:
	var b := BoxShape3D.new()
	b.size = size
	return [b, xf]


func _make_ring(r_in: float, r_out: float, segs: int, y: float, col: Color, dashed := false) -> MeshInstance3D:
	var mk := MeshKit.new()
	mk.jitter = 0.0
	for k in segs:
		if dashed and k % 2 == 1:
			continue
		var a0 := TAU * float(k) / float(segs)
		var a1 := TAU * float(k + 1) / float(segs)
		var p0 := Vector3(cos(a0) * r_in, y, sin(a0) * r_in)
		var p1 := Vector3(cos(a0) * r_out, y, sin(a0) * r_out)
		var p2 := Vector3(cos(a1) * r_out, y, sin(a1) * r_out)
		var p3 := Vector3(cos(a1) * r_in, y, sin(a1) * r_in)
		mk.quad(p0, p1, p2, p3, Color.WHITE, Vector3.UP)
	var mi := MeshInstance3D.new()
	mi.mesh = mk.commit()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = col
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _axis_basis() -> Basis:
	## Basis whose -Z points at the axis (the side attached to the trunk).
	var back := Vector3(to_axis.x, 0.0, to_axis.z).normalized()
	if back == Vector3.ZERO:
		back = Vector3.FORWARD
	return Basis.looking_at(back, Vector3.UP)


func _pad(mk: MeshKit, rng: RandomNumberGenerator, shapes: Array) -> void:
	# A bracket fungus shelf growing from the bark: two cream tiers with a warm rim.
	var top_col := _c("top").lerp(_c("top").darkened(0.06), rng.randf())
	var rim := _c("rim")
	if look == Look.SKY:
		_cloud(mk, rng, radius, top_col, 0.0)
		shapes.append(_cyl_shape(radius, thickness, -thickness * 0.5))
		return
	if look == Look.WIZARD:
		_book(mk, rng, shapes)
		return
	if look == Look.FAIRY:
		_petals(mk, rng, radius, _c("top"), _c("rim"))
		shapes.append(_cyl_shape(radius, thickness, -thickness * 0.5))
		return
	if look in [Look.POTION, Look.CRYSTAL, Look.STARRY, Look.CLOCKWORK]:
		_tower_shape(mk, rng, radius, _c("top"), _c("rim"))
		shapes.append(_cyl_shape(radius, thickness, -thickness * 0.5))
		return
	var xf := Transform3D(Basis.IDENTITY.scaled(Vector3(1.0, 1.0, 1.0)), Vector3(0, -thickness, 0))
	mk.cylinder(xf, radius * 0.92, radius, thickness, 16, rim, true, 1, top_col, 0.04)
	var b := _axis_basis()
	var lower := Transform3D(b, b * Vector3(0, -thickness * 1.6, -radius * 0.35))
	mk.cylinder(lower, radius * 0.55, radius * 0.7, thickness * 0.6, 14, rim.darkened(0.1), true, 1, top_col.darkened(0.08))
	var reach := maxf(attach, radius) + 0.4
	# The shelf's root growing out of the bark.
	var root_xf := Transform3D(b, b * Vector3(0, -thickness * 0.9, -reach * 0.5))
	mk.box(root_xf, Vector3(radius * 1.2, thickness * 1.1, reach), rim.darkened(0.12), top_col.darkened(0.05))
	if look == Look.CANDY:
		for k in 6:
			var a := TAU * k / 6.0 + rng.randf()
			var d := radius * rng.randf_range(0.2, 0.7)
			mk.sphere(Transform3D(Basis.IDENTITY, Vector3(cos(a) * d, 0.01, sin(a) * d)), 0.08, [Color(0.4, 0.25, 0.18), Color(1, 0.9, 0.3), Color(0.5, 0.8, 1)][k % 3], 3, 6, 0.0, 0.0, 0.5)
	elif look == Look.BEACH:
		mk.sphere(Transform3D(Basis.IDENTITY.scaled(Vector3(1.0, 0.5, 0.8)), Vector3(radius * 0.45, 0.02, radius * 0.3)), 0.16, Color(1.0, 0.75, 0.7), 4, 8)
	elif look == Look.SNOW:
		mk.sphere(Transform3D(Basis.IDENTITY.scaled(Vector3(1.0, 0.25, 1.0)), Vector3(0, -0.02, 0)), radius * 0.85, Color(1, 1, 1), 4, 12, 0.08, rng.randf())
	elif look == Look.JUNGLE:
		for k in 3:
			var a := TAU * k / 3.0 + rng.randf()
			mk.sphere(Transform3D(Basis(Vector3.UP, a).scaled(Vector3(0.45, 0.06, 1.0)), Vector3(cos(a) * radius * 0.35, 0.0, sin(a) * radius * 0.35)), radius * 0.7, Color(0.3, 0.62, 0.3), 3, 8)
	shapes.append(_cyl_shape(radius, thickness, -thickness * 0.5))
	if attach > radius:
		shapes.append(_box_shape(Vector3(radius * 1.2, thickness, attach - radius * 0.5), Transform3D(b, b * Vector3(0, -thickness * 0.5, -(attach + radius * 0.5) * 0.5))))


func _stump(mk: MeshKit, rng: RandomNumberGenerator, shapes: Array) -> void:
	var bark := Color(0.5, 0.36, 0.26)
	var wood := Color(0.92, 0.78, 0.55)
	match look:
		Look.BEACH:
			bark = Color(0.95, 0.4, 0.4)
			wood = Color(1.0, 0.9, 0.65)
		Look.CANDY:
			bark = Color(0.6, 0.85, 1.0)
			wood = Color(1.0, 0.75, 0.88)
		Look.SNOW:
			wood = Color(0.97, 0.98, 1.0)
		Look.WIZARD:
			bark = Color(0.6, 0.58, 0.64)
			wood = Color(0.72, 0.7, 0.76)
		Look.SKY:
			bark = Color(1.0, 0.95, 0.85)
			wood = Color(1.0, 0.85, 0.4)
		Look.MUSHROOM:
			bark = Color(0.92, 0.9, 0.85)
			wood = Color(0.55, 0.45, 0.95)
		Look.FAIRY:
			bark = Color(0.85, 0.7, 1.0)
			wood = Color(1.0, 0.8, 0.9)
		Look.JUNGLE:
			bark = Color(0.4, 0.33, 0.24)
			wood = Color(0.45, 0.72, 0.35)
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -length, 0)), radius * 1.08, radius, length, 14,
		bark, true, 2, bark, 0.05)
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -0.02, 0)), radius * 0.97, radius * 0.97, 0.04, 14, wood, true, 1, wood)
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, 0.012, 0)), radius * 0.45, radius * 0.45, 0.022, 12, wood.darkened(0.12), true, 1, wood.darkened(0.12))
	shapes.append(_cyl_shape(radius, length, -length * 0.5))


func _branch(mk: MeshKit, rng: RandomNumberGenerator, shapes: Array) -> void:
	# A thick branch grows out of the trunk with a flat, mossy top to stand on.
	var b := _axis_basis()
	var bark := _c("bark")
	var moss := _c("moss")
	var back := b * Vector3(0, 0, -1)
	var inner := maxf(attach, 1.0) + 0.3
	var outer := length * 0.5
	var plank_len := inner + outer
	var mid := back * (inner - outer) * 0.5
	var root := back * (inner + 0.5) + Vector3(0, -radius * 0.55, 0)
	var tip := -back * outer + Vector3(0, -radius * 0.4, 0)
	_beam(mk, root, tip, radius * 0.55, bark, 0.8)
	var top := Transform3D(b, mid + Vector3(0, -0.12, 0))
	mk.box(top, Vector3(radius * 1.7, 0.24, plank_len), bark.lightened(0.1), moss)
	match look:
		Look.CANDY:
			# Red stripes round a candy-cane beam.
			for k in int(plank_len / 0.45):
				var z := -outer + 0.25 + k * 0.45
				mk.box(Transform3D(b * Basis(Vector3.RIGHT, 0.5), b * Vector3(0, -0.12, z)), Vector3(radius * 1.74, 0.27, 0.14), Color(0.92, 0.25, 0.3))
		Look.WIZARD:
			# Broom bristles at the tip.
			mk.cylinder(Transform3D(Basis(b.x, -b.z, b.y).orthonormalized(), -back * (outer - 0.2) + Vector3(0, -0.25, 0)), 0.2, 0.45, 0.8, 10, Color(0.95, 0.78, 0.35))
		Look.SNOW, Look.OAK, Look.MUSHROOM:
			mk.sphere(Transform3D(Basis.IDENTITY, -back * (outer + 0.1) + Vector3(0, 0.15, 0)), 0.55, moss, 5, 8, 0.15, rng.randf(), 0.7)
		Look.BEACH:
			for k in 3:
				mk.cylinder(Transform3D(Basis(b.x, b.z, -b.y).orthonormalized(), b * Vector3(0, -0.12, -outer + 0.4 + k * 0.9)), 0.13, 0.13, 0.04, 8, Color(0.85, 0.75, 0.55), false)
		Look.SKY:
			mk.sphere(Transform3D(Basis.IDENTITY, -back * (outer + 0.1) + Vector3(0, 0.1, 0)), 0.35, Color(1.0, 0.85, 0.35), 4, 8)
	shapes.append(_box_shape(Vector3(radius * 1.7, 0.4, plank_len), Transform3D(b, mid + Vector3(0, -0.2, 0))))


func _mushroom(mk: MeshKit, rng: RandomNumberGenerator, shapes: Array) -> void:
	# Bouncy red toadstool on a stem that grows out of the trunk.
	var cap := _c("cap")
	var spot := _c("spot")
	var stem := _c("stem")
	var b := _axis_basis()
	var back := b * Vector3(0, 0, -1)
	_beam(mk, back * (maxf(attach, radius) + 0.6) + Vector3(0, -1.6, 0), Vector3(0, -0.25, 0), 0.36, stem)
	if look == Look.BEACH:
		_umbrella(mk, radius * 1.05, cap, spot)
		shapes.append(_cyl_shape(radius * 0.95, 0.4, -0.2))
		return
	if look == Look.SKY:
		_cloud(mk, rng, radius, cap, 0.05)
		shapes.append(_cyl_shape(radius * 0.95, 0.4, -0.2))
		return
	if look == Look.FAIRY:
		# A puffy tutu flower.
		for k in 3:
			mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -0.38 + k * 0.1, 0)), radius * (1.1 - k * 0.15), radius * (0.95 - k * 0.15), 0.12, 18, cap.lightened(k * 0.1), true, 1, cap.lightened(k * 0.12), 0.08)
		mk.sphere(Transform3D(Basis.IDENTITY, Vector3(0, -0.05, 0)), radius * 0.35, Color(1.0, 0.9, 0.5), 4, 10, 0.0, 0.0, 0.4)
		shapes.append(_cyl_shape(radius * 0.95, 0.4, -0.2))
		return
	var cap_xf := Transform3D(Basis.IDENTITY, Vector3(0, -0.3, 0))
	mk.cylinder(cap_xf, radius, radius * 0.95, 0.12, 18, stem.darkened(0.1), true, 1, cap)
	mk.sphere(Transform3D(Basis.IDENTITY, Vector3(0, -0.2, 0)), radius, cap, 6, 18, 0.0, 0.0, 0.32, cap.darkened(0.15))
	for k in 7:
		var a := TAU * k / 7.0 + rng.randf() * 0.4
		var d := radius * (0.35 + 0.4 * float(k % 2))
		var p := Vector3(cos(a) * d, -0.2 + radius * 0.32 * sqrt(maxf(0.0, 1.0 - d * d / (radius * radius))) + 0.02, sin(a) * d)
		mk.sphere(Transform3D(Basis.IDENTITY, p), radius * 0.12, spot, 3, 6, 0.0, 0.0, 0.35)
	shapes.append(_cyl_shape(radius * 0.95, 0.4, -0.2))


func _leaf(mk: MeshKit, rng: RandomNumberGenerator, shapes: Array) -> void:
	# A big floating leaf that ferries her across a wide gap.
	var green := _c("leaf")
	var vein := _c("vein")
	var b := _axis_basis()
	if look == Look.SKY or look == Look.CANDY:
		_cloud(mk, rng, radius, green, 0.0)
		shapes.append(_cyl_shape(radius, 0.3, -0.15))
		return
	if look == Look.WIZARD:
		# A flying carpet with tassels.
		var tr := travel.normalized() if travel != Vector3.ZERO else Vector3.FORWARD
		var cb := Basis.looking_at(Vector3(tr.x, 0, tr.z).normalized() if Vector2(tr.x, tr.z).length() > 0.1 else Vector3.FORWARD, Vector3.UP)
		mk.box(Transform3D(cb, Vector3(0, -0.06, 0)), Vector3(radius * 1.6, 0.1, radius * 2.3), green, green.lightened(0.1))
		mk.box(Transform3D(cb, Vector3(0, -0.005, 0)), Vector3(radius * 1.2, 0.01, radius * 1.9), vein)
		for sz: float in [-1.0, 1.0]:
			for k in 4:
				mk.sphere(Transform3D(Basis.IDENTITY, cb * Vector3(-radius * 0.6 + k * radius * 0.4, -0.08, sz * radius * 1.2)), 0.07, vein, 3, 6)
		shapes.append(_box_shape(Vector3(radius * 1.6, 0.3, radius * 2.3), Transform3D(cb, Vector3(0, -0.15, 0))))
		return
	var leaf_xf := Transform3D(b.scaled(Vector3(1.0, 1.0, 1.0)), Vector3(0, -0.12, 0))
	mk.sphere(leaf_xf * Transform3D(Basis.IDENTITY.scaled(Vector3(radius, 1.0, radius * 1.35)), Vector3.ZERO), 1.0, green, 5, 16, 0.0, 0.0, 0.1, vein)
	mk.box(Transform3D(b, Vector3(0, -0.02, 0)), Vector3(0.08, 0.05, radius * 2.4), vein)
	if look != Look.BEACH and look != Look.SNOW:
		mk.cylinder(Transform3D(Basis(b.x, b.z, -b.y), b * Vector3(0, -0.1, radius * 1.3)), 0.07, 0.04, 0.6, 6, vein)
	shapes.append(_cyl_shape(radius, 0.3, -0.15))


const BALLOONS: Array[Color] = [Color(1.0, 0.55, 0.62), Color(1.0, 0.82, 0.35), Color(0.55, 0.78, 1.0), Color(0.72, 0.6, 1.0), Color(0.6, 0.9, 0.6)]


func _hanging(mk: MeshKit, rng: RandomNumberGenerator, shapes: Array) -> void:
	# A round wooden seat held up by a bunch of balloons.
	var wood := _c("seat")
	var string := Color(0.95, 0.95, 0.95)
	if look == Look.SKY or look == Look.CANDY:
		_cloud(mk, rng, radius, Color(1, 1, 1) if look == Look.SKY else Color(1.0, 0.8, 0.92), 0.0)
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -thickness, 0)), radius, radius, thickness, 14, wood.darkened(0.15), true, 1, wood)
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -0.02, 0)), radius * 0.6, radius * 0.6, 0.03, 12, wood.lightened(0.08), true, 1, wood.lightened(0.08))
	var top := Vector3(0, 2.4, 0)
	for k in 3:
		var a := TAU * k / 3.0 + 0.4
		var p := Vector3(cos(a) * radius * 0.85, 0.0, sin(a) * radius * 0.85)
		var dir := top - p
		var y := dir.normalized()
		var x := y.cross(Vector3.FORWARD).normalized()
		mk.cylinder(Transform3D(Basis(x, y, x.cross(y)).orthonormalized(), p), 0.03, 0.03, dir.length(), 4, string, false)
	var first := rng.randi() % BALLOONS.size()
	for k in 4:
		var a := TAU * k / 4.0 + rng.randf() * 0.5
		var off := Vector3(cos(a) * 0.45, 0.55 + 0.25 * (k % 2), sin(a) * 0.45) if k < 3 else Vector3(0, 0.95, 0)
		var c: Color = BALLOONS[(first + k) % BALLOONS.size()]
		match look:
			Look.MUSHROOM:
				c = [Color(0.5, 1.0, 0.9), Color(0.75, 0.6, 1.0), Color(0.6, 0.85, 1.0)][k % 3]
			Look.SNOW:
				c = [Color(0.95, 0.4, 0.4), Color(1, 1, 1), Color(0.55, 0.8, 1.0)][k % 3]
			Look.WIZARD:
				c = [Color(0.65, 0.45, 1.0), Color(0.35, 0.85, 1.0), Color(1.0, 0.85, 0.35)][k % 3]
			Look.SKY:
				c = [Color(1.0, 0.85, 0.35), Color(1, 1, 1), Color(1.0, 0.92, 0.65)][k % 3]
			Look.FAIRY:
				c = [Color(1.0, 0.75, 0.88), Color(0.85, 0.75, 1.0), Color(1.0, 0.95, 0.75)][k % 3]
			Look.JUNGLE:
				c = [Color(1.0, 0.55, 0.3), Color(0.95, 0.85, 0.3), Color(0.4, 0.8, 0.5)][k % 3]
		mk.cylinder(Transform3D(Basis.IDENTITY, top), 0.015, 0.015, off.length(), 3, string, false)
		mk.sphere(Transform3D(Basis.IDENTITY, top + off + Vector3.UP * 0.5), 0.5, c, 6, 10, 0.0, 0.0, 1.18, c.darkened(0.2))
	shapes.append(_cyl_shape(radius, thickness, -thickness * 0.5))


func _checkpoint(mk: MeshKit, rng: RandomNumberGenerator, shapes: Array) -> void:
	# A wide wooden landing with plank stripes and a bracket into the trunk.
	var b := _axis_basis()
	var wood := _c("wood")
	var dark := _c("dark")
	var planks := 6
	for k in planks:
		var x := -radius + (2.0 * radius) * (k + 0.5) / planks
		var half := sqrt(maxf(0.05, radius * radius - x * x))
		var c := wood if k % 2 == 0 else wood.darkened(0.07)
		mk.box(Transform3D(b, b * Vector3(x, -0.15, 0)), Vector3(2.0 * radius / planks - 0.04, 0.3, half * 2.0), dark, c)
	var back := b * Vector3(0, 0, -1)
	var wall := maxf(attach, radius) + 0.3
	_beam(mk, back * wall + Vector3(0, -1.9, 0), -back * radius * 0.6 + Vector3(0, -0.3, 0), 0.16, dark)
	_beam(mk, back * wall + b.x * 0.8 + Vector3(0, -1.6, 0), b.x * radius * 0.6 + Vector3(0, -0.3, 0), 0.13, dark)
	_beam(mk, back * wall - b.x * 0.8 + Vector3(0, -1.6, 0), -b.x * radius * 0.6 + Vector3(0, -0.3, 0), 0.13, dark)
	if attach > radius:
		# A little walkway back to the bark.
		mk.box(Transform3D(b, back * (attach + radius) * 0.5 + Vector3(0, -0.162, 0)), Vector3(1.2, 0.3, attach - radius + 0.4), dark, wood)
	shapes.append(_cyl_shape(radius, 0.3, -0.15))


func _deck(mk: MeshKit, rng: RandomNumberGenerator, shapes: Array) -> void:
	# The treehouse deck: a plank ring round the trunk with a cosy railing.
	var wood := _c("wood").lightened(0.04)
	var dark := _c("dark")
	var segs := 20
	var r0 := inner_radius - 0.3
	var r1 := radius
	if rail_inside:
		_balcony(mk, shapes, wood, dark)
		return
	for k in segs:
		var a0 := TAU * k / segs
		var a1 := TAU * (k + 1) / segs
		var c := wood if k % 2 == 0 else wood.darkened(0.06)
		var p := [Vector3(cos(a0) * r0, 0, sin(a0) * r0), Vector3(cos(a0) * r1, 0, sin(a0) * r1),
			Vector3(cos(a1) * r1, 0, sin(a1) * r1), Vector3(cos(a1) * r0, 0, sin(a1) * r0)]
		mk.quad(p[0], p[1], p[2], p[3], c, Vector3.UP)
		var d := Vector3(0, -0.35, 0)
		mk.quad(p[1] + d, p[2] + d, p[2], p[1], dark, Vector3(cos(a0), 0, sin(a0)))
		mk.quad(p[0] + d, p[1] + d, p[2] + d, p[3] + d, dark, Vector3.DOWN)
		var mid := (a0 + a1) * 0.5
		var seg_len := 2.0 * r1 * sin(PI / segs) + 0.05
		var floor_xf := Transform3D(Basis(Vector3.UP, -mid + PI * 0.5), Vector3(cos(mid), 0, sin(mid)) * (r0 + r1) * 0.5 + Vector3(0, -0.2, 0))
		shapes.append(_box_shape(Vector3(seg_len, 0.4, r1 - r0), floor_xf))
		if _in_gap(mid):
			continue
		var post := Vector3(cos(a0), 0, sin(a0)) * (r1 - 0.15)
		mk.cylinder(Transform3D(Basis.IDENTITY, post), 0.09, 0.09, 1.0, 6, dark)
		var rail_xf := Transform3D(Basis(Vector3.UP, -mid + PI * 0.5), Vector3(cos(mid), 0, sin(mid)) * (r1 - 0.15) * cos(PI / segs) + Vector3(0, 0.95, 0))
		mk.box(rail_xf, Vector3(seg_len, 0.12, 0.16), wood.darkened(0.1))
		shapes.append(_box_shape(Vector3(seg_len, 1.2, 0.2), Transform3D(rail_xf.basis, rail_xf.origin + Vector3(0, -0.35, 0))))
	# Support beams down into the trunk.
	for k in 6:
		var a := TAU * k / 6.0 + 0.26
		var out := Vector3(cos(a), 0, sin(a))
		var from := out * (r1 - 0.5) + Vector3(0, -0.35, 0)
		var to := out * (inner_radius - 0.2) + Vector3(0, -2.6, 0)
		_beam(mk, from, to, 0.17, dark)


## DECK inside a hollow tower: a plank ring from `inner_radius` out to the wall
## (`radius`), with the railing round the inner edge and brackets into the wall.
func _balcony(mk: MeshKit, shapes: Array, wood: Color, dark: Color) -> void:
	var segs := 36
	var r0 := inner_radius
	var r1 := radius
	for k in segs:
		var a0 := TAU * k / segs
		var a1 := TAU * (k + 1) / segs
		var c := wood if k % 2 == 0 else wood.darkened(0.06)
		var p := [Vector3(cos(a0) * r0, 0, sin(a0) * r0), Vector3(cos(a0) * r1, 0, sin(a0) * r1),
			Vector3(cos(a1) * r1, 0, sin(a1) * r1), Vector3(cos(a1) * r0, 0, sin(a1) * r0)]
		mk.quad(p[0], p[1], p[2], p[3], c, Vector3.UP)
		var d := Vector3(0, -0.35, 0)
		mk.quad(p[0] + d, p[3] + d, p[3], p[0], dark, -Vector3(cos(a0), 0, sin(a0)))
		mk.quad(p[0] + d, p[1] + d, p[2] + d, p[3] + d, dark, Vector3.DOWN)
		var mid := (a0 + a1) * 0.5
		var out := Vector3(cos(mid), 0, sin(mid))
		var seg_len := 2.0 * r1 * sin(PI / segs) + 0.05
		var floor_xf := Transform3D(Basis(Vector3.UP, -mid + PI * 0.5), out * (r0 + r1) * 0.5 + Vector3(0, -0.2, 0))
		shapes.append(_box_shape(Vector3(seg_len, 0.4, r1 - r0), floor_xf))
		if k % 3 == 0:
			_beam(mk, out * (r0 + 0.4) + Vector3(0, -0.35, 0), out * (r1 + 0.1) + Vector3(0, -2.4, 0), 0.15, dark)
		if _in_gap(mid):
			continue
		var post := Vector3(cos(a0), 0, sin(a0)) * (r0 + 0.15)
		mk.cylinder(Transform3D(Basis.IDENTITY, post), 0.09, 0.09, 1.0, 6, dark)
		var in_len := 2.0 * (r0 + 0.15) * sin(PI / segs) + 0.05
		var rail_xf := Transform3D(Basis(Vector3.UP, -mid + PI * 0.5), out * (r0 + 0.15) * cos(PI / segs) + Vector3(0, 0.95, 0))
		mk.box(rail_xf, Vector3(in_len, 0.12, 0.16), wood.darkened(0.1))
		shapes.append(_box_shape(Vector3(in_len, 1.2, 0.2), Transform3D(rail_xf.basis, rail_xf.origin + Vector3(0, -0.35, 0))))


func _rock(mk: MeshKit, rng: RandomNumberGenerator, shapes: Array) -> void:
	# A stepping stone with a flat mossy top. `length` reaches down into the seabed.
	var stone := Color(0.64, 0.62, 0.6).lerp(Color(0.7, 0.66, 0.58), rng.randf())
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -length, 0)), radius * 1.25, radius, length, 11, stone.darkened(0.2), true, 3, stone, 0.12)
	mk.sphere(Transform3D(Basis.IDENTITY, Vector3(0, -0.05, 0)), radius * 0.98, stone, 4, 11, 0.06, rng.randf() * 9.0, 0.18, stone)
	mk.sphere(Transform3D(Basis.IDENTITY, Vector3(radius * 0.25, 0.05, -radius * 0.2)), radius * 0.45, Color(0.45, 0.66, 0.32), 3, 8, 0.15, rng.randf(), 0.25)
	shapes.append(_cyl_shape(radius, length, -length * 0.5))


func _crate(mk: MeshKit, rng: RandomNumberGenerator, shapes: Array) -> void:
	# A wooden crate: `radius` is the half-width, `length` the height (origin = top).
	var wood := Color(0.82, 0.62, 0.4)
	var dark := Color(0.6, 0.42, 0.28)
	var w := radius * 2.0
	mk.box(Transform3D(Basis.IDENTITY, Vector3(0, -length * 0.5, 0)), Vector3(w, length, w), wood)
	for e in [Vector3(1, 0, 1), Vector3(-1, 0, 1), Vector3(1, 0, -1), Vector3(-1, 0, -1)]:
		mk.box(Transform3D(Basis.IDENTITY, Vector3(e.x * radius, -length * 0.5, e.z * radius)), Vector3(0.14, length + 0.02, 0.14), dark)
	for y in [-0.06, -length + 0.07]:
		mk.box(Transform3D(Basis.IDENTITY, Vector3(0, y, 0)), Vector3(w + 0.04, 0.14, w + 0.04), dark, wood.lightened(0.06))
	shapes.append(_box_shape(Vector3(w, length, w), Transform3D(Basis.IDENTITY, Vector3(0, -length * 0.5, 0))))


func _barrel(mk: MeshKit, rng: RandomNumberGenerator, shapes: Array) -> void:
	# A rain barrel: `length` is the height (origin = top).
	var wood := Color(0.62, 0.44, 0.3)
	var hoop := Color(0.45, 0.45, 0.5)
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -length, 0)), radius * 0.9, radius * 0.9, length, 14, wood, true, 1, Color(0.4, 0.62, 0.8))
	for t in [0.15, 0.85]:
		mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -length * t - 0.05, 0)), radius * 0.93, radius * 0.93, 0.1, 14, hoop, false)
	shapes.append(_cyl_shape(radius * 0.9, length, -length * 0.5))


## A tapered log from `from` to `to`.
func _beam(mk: MeshKit, from: Vector3, to: Vector3, r: float, col: Color, taper := 1.0) -> void:
	var dir := to - from
	var y := dir.normalized()
	var x := y.cross(Vector3.UP if absf(y.y) < 0.95 else Vector3.RIGHT).normalized()
	mk.cylinder(Transform3D(Basis(x, y, x.cross(y)).orthonormalized(), from), r, r * taper, dir.length(), 8, col, true, 2, col.darkened(0.08))


func _in_gap(angle: float) -> bool:
	for g in gaps:
		if absf(wrapf(angle - g, -PI, PI)) < 0.42:
			return true
	return false


# ---------------------------------------------------------------------------
# Island looks: the same platform shapes, dressed for each island
# ---------------------------------------------------------------------------

const PALETTES := {
	Look.OAK: {"top": Color(0.98, 0.84, 0.63), "rim": Color(0.86, 0.56, 0.36), "bark": Color(0.47, 0.33, 0.24),
		"moss": Color(0.45, 0.66, 0.3), "cap": Color(0.93, 0.27, 0.3), "spot": Color(1.0, 0.97, 0.92),
		"stem": Color(0.98, 0.93, 0.84), "leaf": Color(0.47, 0.76, 0.3), "vein": Color(0.36, 0.6, 0.22),
		"wood": Color(0.86, 0.66, 0.44), "dark": Color(0.66, 0.46, 0.3), "seat": Color(0.86, 0.66, 0.46)},
	Look.BEACH: {"top": Color(0.98, 0.88, 0.66), "rim": Color(0.9, 0.74, 0.5), "bark": Color(0.78, 0.66, 0.52),
		"moss": Color(0.92, 0.84, 0.7), "cap": Color(0.95, 0.35, 0.38), "spot": Color(1, 1, 1),
		"stem": Color(0.95, 0.95, 0.95), "leaf": Color(0.35, 0.75, 0.95), "vein": Color(1.0, 0.85, 0.3),
		"wood": Color(0.94, 0.82, 0.6), "dark": Color(0.72, 0.58, 0.42), "seat": Color(0.4, 0.75, 0.95)},
	Look.MUSHROOM: {"top": Color(0.95, 0.75, 0.55), "rim": Color(0.75, 0.45, 0.35), "bark": Color(0.4, 0.3, 0.28),
		"moss": Color(0.4, 0.7, 0.45), "cap": Color(0.55, 0.45, 0.95), "spot": Color(0.7, 1.0, 0.95),
		"stem": Color(0.92, 0.9, 0.85), "leaf": Color(0.35, 0.7, 0.45), "vein": Color(0.3, 0.55, 0.35),
		"wood": Color(0.7, 0.55, 0.45), "dark": Color(0.5, 0.38, 0.32), "seat": Color(0.6, 0.85, 0.75)},
	Look.CANDY: {"top": Color(1.0, 0.72, 0.85), "rim": Color(0.82, 0.55, 0.32), "bark": Color(0.98, 0.98, 0.98),
		"moss": Color(1.0, 0.6, 0.75), "cap": Color(0.55, 0.85, 0.6), "spot": Color(1.0, 1.0, 0.9),
		"stem": Color(1.0, 0.85, 0.9), "leaf": Color(1.0, 0.85, 0.95), "vein": Color(0.95, 0.7, 0.9),
		"wood": Color(0.55, 0.34, 0.24), "dark": Color(0.42, 0.25, 0.18), "seat": Color(1.0, 0.75, 0.9)},
	Look.SNOW: {"top": Color(0.9, 0.97, 1.0), "rim": Color(0.62, 0.8, 0.95), "bark": Color(0.45, 0.33, 0.26),
		"moss": Color(0.97, 0.98, 1.0), "cap": Color(0.75, 0.9, 1.0), "spot": Color(1, 1, 1),
		"stem": Color(0.85, 0.92, 1.0), "leaf": Color(0.82, 0.93, 1.0), "vein": Color(0.65, 0.82, 0.95),
		"wood": Color(0.72, 0.52, 0.38), "dark": Color(0.52, 0.36, 0.26), "seat": Color(0.95, 0.4, 0.4)},
	Look.WIZARD: {"top": Color(0.98, 0.95, 0.85), "rim": Color(0.45, 0.32, 0.7), "bark": Color(0.55, 0.4, 0.3),
		"moss": Color(0.98, 0.95, 0.85), "cap": Color(0.62, 0.42, 0.95), "spot": Color(1.0, 0.85, 0.3),
		"stem": Color(0.7, 0.6, 0.9), "leaf": Color(0.85, 0.3, 0.4), "vein": Color(1.0, 0.8, 0.3),
		"wood": Color(0.62, 0.6, 0.66), "dark": Color(0.45, 0.43, 0.5), "seat": Color(0.62, 0.42, 0.95)},
	Look.FAIRY: {"top": Color(1.0, 0.78, 0.86), "rim": Color(0.92, 0.55, 0.72), "bark": Color(0.98, 0.85, 0.92),
		"moss": Color(1.0, 0.92, 0.96), "cap": Color(1.0, 0.65, 0.8), "spot": Color(1.0, 1.0, 1.0),
		"stem": Color(0.6, 0.85, 0.55), "leaf": Color(1.0, 0.75, 0.88), "vein": Color(1.0, 0.95, 0.98),
		"wood": Color(0.98, 0.95, 0.98), "dark": Color(0.95, 0.78, 0.45), "seat": Color(0.85, 0.7, 1.0)},
	Look.JUNGLE: {"top": Color(0.42, 0.72, 0.32), "rim": Color(0.3, 0.55, 0.25), "bark": Color(0.45, 0.35, 0.25),
		"moss": Color(0.38, 0.68, 0.3), "cap": Color(0.9, 0.3, 0.25), "spot": Color(1.0, 0.85, 0.35),
		"stem": Color(0.4, 0.62, 0.3), "leaf": Color(0.35, 0.72, 0.4), "vein": Color(0.25, 0.55, 0.3),
		"wood": Color(0.85, 0.75, 0.45), "dark": Color(0.6, 0.5, 0.3), "seat": Color(0.85, 0.75, 0.45)},
	Look.POTION: {"top": Color(0.55, 0.95, 0.6), "rim": Color(0.45, 0.3, 0.6), "bark": Color(0.6, 0.45, 0.3),
		"moss": Color(0.6, 1.0, 0.7), "cap": Color(0.75, 0.4, 0.95), "spot": Color(0.6, 1.0, 0.7),
		"stem": Color(0.85, 0.8, 0.95), "leaf": Color(0.5, 0.85, 1.0), "vein": Color(0.9, 0.95, 1.0),
		"wood": Color(0.55, 0.5, 0.6), "dark": Color(0.4, 0.35, 0.45), "seat": Color(0.55, 0.95, 0.6)},
	Look.CRYSTAL: {"top": Color(0.7, 0.9, 1.0), "rim": Color(0.5, 0.55, 0.9), "bark": Color(0.55, 0.5, 0.7),
		"moss": Color(0.8, 0.95, 1.0), "cap": Color(0.85, 0.6, 1.0), "spot": Color(1, 1, 1),
		"stem": Color(0.6, 0.6, 0.8), "leaf": Color(0.65, 0.85, 1.0), "vein": Color(1, 1, 1),
		"wood": Color(0.62, 0.62, 0.75), "dark": Color(0.45, 0.45, 0.6), "seat": Color(0.75, 0.6, 1.0)},
	Look.STARRY: {"top": Color(1.0, 0.85, 0.35), "rim": Color(0.2, 0.25, 0.5), "bark": Color(0.25, 0.28, 0.5),
		"moss": Color(1.0, 0.9, 0.5), "cap": Color(0.35, 0.4, 0.85), "spot": Color(1.0, 0.9, 0.5),
		"stem": Color(0.3, 0.32, 0.55), "leaf": Color(0.3, 0.35, 0.7), "vein": Color(1.0, 0.9, 0.5),
		"wood": Color(0.3, 0.32, 0.58), "dark": Color(1.0, 0.82, 0.35), "seat": Color(1.0, 0.85, 0.35)},
	Look.CLOCKWORK: {"top": Color(0.85, 0.68, 0.35), "rim": Color(0.6, 0.45, 0.25), "bark": Color(0.55, 0.42, 0.28),
		"moss": Color(0.9, 0.75, 0.4), "cap": Color(0.75, 0.55, 0.3), "spot": Color(0.95, 0.9, 0.8),
		"stem": Color(0.6, 0.6, 0.62), "leaf": Color(0.7, 0.55, 0.32), "vein": Color(0.95, 0.85, 0.55),
		"wood": Color(0.7, 0.55, 0.35), "dark": Color(0.5, 0.38, 0.24), "seat": Color(0.85, 0.68, 0.35)},
	Look.SKY: {"top": Color(1, 1, 1), "rim": Color(0.88, 0.92, 1.0), "bark": Color(1.0, 0.82, 0.35),
		"moss": Color(1.0, 0.92, 0.6), "cap": Color(0.98, 0.98, 1.0), "spot": Color(1.0, 0.85, 0.35),
		"stem": Color(0.95, 0.95, 1.0), "leaf": Color(1, 1, 1), "vein": Color(0.85, 0.9, 1.0),
		"wood": Color(0.96, 0.94, 0.9), "dark": Color(0.85, 0.75, 0.55), "seat": Color(1.0, 0.85, 0.35)},
}


func _c(key: String) -> Color:
	return PALETTES[look][key]


## Layered rose petals (Fairy Ballet Isle pads).
func _petals(mk: MeshKit, rng: RandomNumberGenerator, r: float, col: Color, rim: Color) -> void:
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -0.32, 0)), r * 0.7, r * 0.9, 0.3, 14, rim, true, 1, col)
	for layer in 2:
		var n := 6 - layer
		for k in n:
			var a := TAU * k / n + layer * 0.5 + rng.randf() * 0.2
			var d := r * (0.55 - layer * 0.25)
			var b := Basis(Vector3.UP, -a).scaled(Vector3(1.0, 0.18, 0.7))
			mk.sphere(Transform3D(b, Vector3(cos(a) * d, -0.06 + layer * 0.04, sin(a) * d)), r * (0.55 - layer * 0.12), col.lerp(rim, 0.25 * layer), 4, 9, 0.04, rng.randf())
	mk.sphere(Transform3D(Basis.IDENTITY, Vector3(0, 0.0, 0)), r * 0.2, Color(1.0, 0.9, 0.55), 3, 8, 0.0, 0.0, 0.5)


## A fluffy cloud puff (Sky Castle pads, Candy Clouds leaves).
func _cloud(mk: MeshKit, rng: RandomNumberGenerator, r: float, col: Color, y := -0.2) -> void:
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, y - 0.2, 0)), r * 0.95, r, 0.22, 16, col.darkened(0.05), true, 1, col)
	for k in 7:
		var a := TAU * k / 7.0 + rng.randf() * 0.4
		var d := r * rng.randf_range(0.45, 0.8)
		mk.sphere(Transform3D(Basis.IDENTITY, Vector3(cos(a) * d, y - 0.25, sin(a) * d)), r * rng.randf_range(0.38, 0.5), col, 5, 9, 0.08, rng.randf() * 20.0, 0.75, col.darkened(0.12))


## Striped beach umbrella canopy (Beach Bay's bounce pads).
func _umbrella(mk: MeshKit, r: float, a_col: Color, b_col: Color) -> void:
	var segs := 10
	var apex := Vector3(0, 0.25, 0)
	for k in segs:
		var a0 := TAU * k / segs
		var a1 := TAU * (k + 1) / segs
		var p0 := Vector3(cos(a0) * r, -0.25, sin(a0) * r)
		var p1 := Vector3(cos(a1) * r, -0.25, sin(a1) * r)
		var col := a_col if k % 2 == 0 else b_col
		mk.tri(apex, p0, p1, col, Vector3.UP)
		mk.tri(apex, p1, p0, col.darkened(0.25), Vector3.DOWN)
	mk.sphere(Transform3D(Basis.IDENTITY, apex + Vector3.UP * 0.05), 0.09, Color(1.0, 0.85, 0.3), 3, 6)


## Wizard's Tower pads: a big floating spell book, open flat.
func _book(mk: MeshKit, rng: RandomNumberGenerator, shapes: Array) -> void:
	var b := _axis_basis()
	var cover: Color = [Color(0.62, 0.3, 0.75), Color(0.3, 0.45, 0.85), Color(0.85, 0.35, 0.4), Color(0.3, 0.65, 0.5)][rng.randi() % 4]
	var w := radius * 1.9
	var dpt := radius * 1.45
	mk.box(Transform3D(b, Vector3(0, -0.3, 0)), Vector3(w + 0.12, 0.12, dpt + 0.1), cover, cover.lightened(0.1))
	for sx: float in [-1.0, 1.0]:
		mk.box(Transform3D(b * Basis(Vector3.BACK, sx * 0.06), b * Vector3(sx * w * 0.25, -0.13, 0)), Vector3(w * 0.49, 0.22, dpt), Color(0.98, 0.95, 0.85), Color(1.0, 0.98, 0.92))
	mk.box(Transform3D(b, b * Vector3(0, -0.02, dpt * 0.35)), Vector3(0.08, 0.02, dpt * 0.5), Color(0.9, 0.3, 0.35))
	for k in 3:
		mk.box(Transform3D(b, b * Vector3(-w * 0.25, 0.0, -dpt * 0.3 + k * 0.25)), Vector3(w * 0.3, 0.012, 0.04), Color(0.55, 0.5, 0.6))
	var cs := _box_shape(Vector3(w, 0.4, dpt), Transform3D(b, Vector3(0, -0.2, 0)))
	shapes.append(cs)


# ---------------------------------------------------------------------------
# Wizard's Tower platforms
# ---------------------------------------------------------------------------

## The floor's signature pad shape: a potion cork, a crystal, a star or a gear.
func _tower_shape(mk: MeshKit, rng: RandomNumberGenerator, r: float, top: Color, rim: Color) -> void:
	match look:
		Look.POTION:
			mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -thickness - 0.6, 0)), r * 0.7, r * 0.95, 0.6, 16, top.darkened(0.2), false)
			mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -thickness, 0)), r * 0.95, r, thickness, 16, Color(0.75, 0.55, 0.38), true, 1, Color(0.85, 0.65, 0.45))
			for k in 4:
				var a := rng.randf() * TAU
				mk.sphere(Transform3D(Basis.IDENTITY, Vector3(cos(a) * r * 0.5, -thickness - 0.35, sin(a) * r * 0.5)), 0.08, Color(1, 1, 1), 3, 6)
		Look.CRYSTAL:
			mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -thickness, 0)), r * 0.9, r, thickness, 6, rim, true, 1, top)
			mk.cylinder(Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0, -thickness, 0)), r * 0.9, 0.0, 1.2, 6, rim.lightened(0.1))
		Look.STARRY:
			var c := Vector3(0, 0, 0)
			var b := Vector3(0, -thickness, 0)
			for k in 10:
				var a0 := TAU * k / 10.0
				var a1 := TAU * (k + 1) / 10.0
				var r0 := r * (1.15 if k % 2 == 0 else 0.6)
				var r1 := r * (1.15 if (k + 1) % 2 == 0 else 0.6)
				var p0 := Vector3(cos(a0) * r0, 0, sin(a0) * r0)
				var p1 := Vector3(cos(a1) * r1, 0, sin(a1) * r1)
				mk.tri(c, p0, p1, top, Vector3.UP)
				mk.tri(b, p1 + b, p0 + b, rim, Vector3.DOWN)
				mk.quad(p0 + b, p1 + b, p1, p0, top.darkened(0.25), Vector3(cos((a0 + a1) * 0.5), 0, sin((a0 + a1) * 0.5)))
		Look.CLOCKWORK:
			mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -thickness, 0)), r * 0.85, r * 0.85, thickness, 16, rim, true, 1, top)
			for k in 12:
				var a := TAU * k / 12.0
				mk.box(Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a) * r * 0.9, -thickness * 0.5, sin(a) * r * 0.9)), Vector3(r * 0.25, thickness, r * 0.22), rim, top)
			mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, 0, 0)), r * 0.22, r * 0.22, 0.04, 10, Color(0.5, 0.5, 0.55), false)


## A spinning disc with arrows: she rides round on it.
func _spinner(mk: MeshKit, rng: RandomNumberGenerator, shapes: Array) -> void:
	var top := _c("top")
	var rim := _c("rim")
	if look in [Look.POTION, Look.CRYSTAL, Look.STARRY, Look.CLOCKWORK]:
		_tower_shape(mk, rng, radius, top, rim)
	else:
		mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -thickness, 0)), radius, radius, thickness, 20, rim, true, 1, top)
	for k in 3:
		var a := TAU * k / 3.0
		var p := Vector3(cos(a) * radius * 0.55, 0.01, sin(a) * radius * 0.55)
		var t := Vector3(-sin(a), 0, cos(a)) * 0.3
		mk.tri(p + t, p - t + Vector3(cos(a), 0, sin(a)) * 0.2, p - t - Vector3(cos(a), 0, sin(a)) * 0.2, _c("spot"), Vector3.UP)
	mk.sphere(Transform3D(Basis.IDENTITY, Vector3(0, -thickness - 0.25, 0)), 0.3, _c("dark"), 4, 8)
	shapes.append(_cyl_shape(radius, thickness, -thickness * 0.5))


## A cracked slab: it shakes when she lands, then tumbles away (and comes back).
func _crumble_slab(mk: MeshKit, rng: RandomNumberGenerator, shapes: Array) -> void:
	var top := _c("top").lerp(Color(0.7, 0.65, 0.6), 0.5)
	var dark := top.darkened(0.35)
	var n := 6
	for k in n:
		var a0 := TAU * k / n + rng.randf() * 0.1
		var a1 := TAU * (k + 1) / n
		var p0 := Vector3(cos(a0) * radius, 0, sin(a0) * radius)
		var p1 := Vector3(cos(a1) * radius, 0, sin(a1) * radius)
		var c := Vector3(0, 0, 0)
		var d := Vector3(0, -thickness, 0)
		var shade := top.lerp(top.darkened(0.12), float(k % 2))
		mk.tri(c, p0 * 0.97, p1 * 0.97, shade, Vector3.UP)
		mk.quad(p0 + d, p1 + d, p1, p0, dark, Vector3(cos(a0), 0, sin(a0)))
		mk.tri(d, p1 + d, p0 + d, dark, Vector3.DOWN)
	for k in 3:
		var a := rng.randf() * TAU
		mk.box(Transform3D(Basis(Vector3.UP, a), Vector3(cos(a) * radius * 0.4, 0.005, sin(a) * radius * 0.4)), Vector3(radius * 0.8, 0.01, 0.05), dark)
	shapes.append(_cyl_shape(radius, thickness, -thickness * 0.5))


## A glowing glass pad that blinks away for a moment, then comes back.
func _blink_pad(mk: MeshKit, rng: RandomNumberGenerator, shapes: Array) -> void:
	var c := _c("cap").lightened(0.2)
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -thickness, 0)), radius, radius, thickness, 8, c.darkened(0.2), true, 1, c)
	for k in 8:
		var a := TAU * (k + 0.5) / 8.0
		mk.sphere(Transform3D(Basis.IDENTITY, Vector3(cos(a) * radius, 0.0, sin(a) * radius)), 0.09, Color(1, 1, 1), 3, 6)
	shapes.append(_cyl_shape(radius, thickness, -thickness * 0.5))


## A floating lift pad that rises and sinks (its `travel` is straight up).
func _lift(mk: MeshKit, rng: RandomNumberGenerator, shapes: Array) -> void:
	var top := _c("seat")
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -thickness, 0)), radius, radius * 0.9, thickness, 16, _c("dark"), true, 1, top)
	for k in 3:
		mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -thickness - 0.25 - k * 0.3, 0)), radius * (0.8 - k * 0.2), radius * (0.8 - k * 0.2), 0.05, 14, _c("spot"), false)
	shapes.append(_cyl_shape(radius, thickness, -thickness * 0.5))


## A swinging platform on a long chain (sways along `travel`).
func _pendulum(mk: MeshKit, rng: RandomNumberGenerator, shapes: Array) -> void:
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -thickness, 0)), radius, radius, thickness, 14, _c("dark"), true, 1, _c("top"))
	for k in 3:
		var a := TAU * k / 3.0
		var p := Vector3(cos(a) * radius * 0.8, 0, sin(a) * radius * 0.8)
		mk.cylinder(Transform3D(BuiltLandmark.basis_y(Vector3(0, 3.0, 0) - p), p), 0.03, 0.03, (Vector3(0, 3.0, 0) - p).length(), 4, Color(0.7, 0.7, 0.75), false)
	mk.sphere(Transform3D(Basis.IDENTITY, Vector3(0, 3.05, 0)), 0.18, _c("spot"), 4, 8)
	shapes.append(_cyl_shape(radius, thickness, -thickness * 0.5))


## A little planet circling round a point (it orbits with radius |travel|).
func _orbit(mk: MeshKit, rng: RandomNumberGenerator, shapes: Array) -> void:
	var c := _c("cap")
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -thickness, 0)), radius, radius, thickness, 18, c.darkened(0.2), true, 1, c)
	mk.dome(Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0, -thickness, 0)), radius * 0.95, radius * 0.7, c, 4, 14)
	mk.cylinder(Transform3D(Basis(Vector3.BACK, 0.3), Vector3(0, -thickness - 0.3, 0)), radius * 1.35, radius * 1.35, 0.04, 20, _c("spot"), false)
	shapes.append(_cyl_shape(radius, thickness, -thickness * 0.5))


# ---------------------------------------------------------------------------
# Wizard's Tower obstacles
# ---------------------------------------------------------------------------

static var _glow_mats := {}


## A softly glowing material for beams and runes (shared per colour).
static func glow_material(col: Color, energy := 1.6) -> StandardMaterial3D:
	var key := "%s_%.2f" % [col.to_html(), energy]
	if not _glow_mats.has(key):
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = energy
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_glow_mats[key] = m
	return _glow_mats[key]


func _part_node(mk: MeshKit, glow_col := Color(0, 0, 0, 0)) -> Node3D:
	var n := Node3D.new()
	n.name = "Part"
	var mi := MeshInstance3D.new()
	mi.mesh = mk.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if glow_col.a > 0.0:
		mi.material_override = glow_material(glow_col)
	n.add_child(mi)
	return n


## A small floating block to hop between (`radius` is the half-width).
func _block(mk: MeshKit, rng: RandomNumberGenerator, shapes: Array) -> void:
	var w := radius * 2.0
	var h := 0.9
	var top := _c("top")
	var rim := _c("rim")
	match look:
		Look.WIZARD:
			# A stack of three fat books.
			var covers: Array[Color] = [Color(0.62, 0.3, 0.75), Color(0.3, 0.45, 0.85), Color(0.85, 0.35, 0.4), Color(0.3, 0.65, 0.5)]
			for k in 3:
				var c: Color = covers[(rng.randi() + k) % covers.size()]
				var y := -h + k * h / 3.0
				var tw := Basis(Vector3.UP, rng.randf_range(-0.12, 0.12))
				mk.box(Transform3D(tw, Vector3(0, y + h / 6.0, 0)), Vector3(w, h / 3.0 - 0.02, w * 0.9), c, c.lightened(0.12))
				mk.box(Transform3D(tw, Vector3(0.02, y + h / 6.0, 0)), Vector3(w - 0.08, h / 3.0 - 0.08, w * 0.9 + 0.02), Color(0.98, 0.95, 0.85))
		Look.CRYSTAL:
			mk.box(Transform3D(Basis.IDENTITY, Vector3(0, -h * 0.5, 0)), Vector3(w, h, w), rim, top)
			for k in 4:
				var a := TAU * k / 4.0 + 0.4
				mk.cylinder(Transform3D(Basis(Vector3(cos(a), 0, sin(a)).cross(Vector3.UP), 0.6), Vector3(cos(a) * radius * 0.5, -h, sin(a) * radius * 0.5)), 0.12, 0.0, 0.5, 5, top.lightened(0.2))
		Look.STARRY:
			mk.box(Transform3D(Basis.IDENTITY, Vector3(0, -h * 0.5, 0)), Vector3(w, h, w), rim, top)
			for k in 4:
				var a := TAU * k / 4.0
				var o := Vector3(cos(a), 0, sin(a)) * (radius + 0.01)
				mk.box(Transform3D(Basis(Vector3.UP, -a + PI * 0.5) * Basis(Vector3.BACK, PI * 0.25), o + Vector3(0, -h * 0.5, 0)), Vector3(0.3, 0.3, 0.03), Color(1.0, 0.85, 0.35))
		Look.CLOCKWORK:
			mk.box(Transform3D(Basis.IDENTITY, Vector3(0, -h * 0.5, 0)), Vector3(w, h, w), rim, top)
			for cx: float in [-1.0, 1.0]:
				for cz: float in [-1.0, 1.0]:
					mk.sphere(Transform3D(Basis.IDENTITY, Vector3(cx * radius * 0.75, 0.0, cz * radius * 0.75)), 0.06, Color(0.5, 0.5, 0.55), 3, 6)
		_:
			# A wooden crate stamped with a potion.
			mk.box(Transform3D(Basis.IDENTITY, Vector3(0, -h * 0.5, 0)), Vector3(w, h, w), Color(0.72, 0.52, 0.34), Color(0.82, 0.62, 0.4))
			mk.box(Transform3D(Basis.IDENTITY, Vector3(0, -0.02, 0)), Vector3(w + 0.04, 0.08, w + 0.04), Color(0.55, 0.38, 0.25))
			mk.sphere(Transform3D(Basis.IDENTITY, Vector3(0, 0.02, 0)), 0.16, top, 3, 8, 0.0, 0.0, 0.5)
	shapes.append(_box_shape(Vector3(w, h, w), Transform3D(Basis.IDENTITY, Vector3(0, -h * 0.5, 0))))


## A pad with spikes that pop up on a beat. They wiggle first (a warning).
func _spike_pad(mk: MeshKit, rng: RandomNumberGenerator, shapes: Array) -> void:
	var top := _c("top").lerp(Color(0.75, 0.72, 0.78), 0.4)
	var rim := Color(0.35, 0.33, 0.4)
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -thickness, 0)), radius * 0.95, radius, thickness, 18, rim, true, 1, top)
	# Warning stripes round the rim.
	for k in 12:
		var a := TAU * k / 12.0
		var c := Color(1.0, 0.75, 0.2) if k % 2 == 0 else Color(0.25, 0.22, 0.3)
		mk.box(Transform3D(Basis(Vector3.UP, -a + PI * 0.5), Vector3(cos(a), 0, sin(a)) * (radius - 0.08)), Vector3(radius * 0.5, 0.02, 0.14), c)
	var spikes := MeshKit.new()
	var steel := Color(0.82, 0.84, 0.9)
	var pts: Array[Vector3] = [Vector3.ZERO]
	for ring in 2:
		var n := 6 + ring * 6
		var d := radius * (0.35 + ring * 0.33)
		for k in n:
			var a := TAU * (k + ring * 0.5) / n
			pts.append(Vector3(cos(a) * d, 0, sin(a) * d))
	for p in pts:
		mk.cylinder(Transform3D(Basis.IDENTITY, p + Vector3(0, -0.005, 0)), 0.1, 0.1, 0.01, 6, Color(0.15, 0.12, 0.2), false, 1, Color(0.15, 0.12, 0.2))
		spikes.cylinder(Transform3D(Basis.IDENTITY, p), 0.09, 0.0, 0.5, 6, steel, true, 1, Color(0.95, 0.5, 0.6))
	_part = _part_node(spikes)
	_part.position.y = -0.52
	shapes.append(_cyl_shape(radius, thickness, -thickness * 0.5))


## A wide disc with a laser arm sweeping round it: hop over the beam.
func _sweeper(mk: MeshKit, rng: RandomNumberGenerator, shapes: Array) -> void:
	var top := _c("top")
	var rim := _c("rim")
	if look in [Look.POTION, Look.CRYSTAL, Look.STARRY, Look.CLOCKWORK]:
		_tower_shape(mk, rng, radius, top, rim)
	else:
		mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -thickness, 0)), radius, radius, thickness, 24, rim, true, 1, top)
	# The hub the arm turns on (she can stand on it, above the beam).
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, 0, 0)), HUB_R, HUB_R * 0.85, HUB_H, 12, Color(0.35, 0.33, 0.4), true, 1, Color(1.0, 0.55, 0.6))
	var arm := MeshKit.new()
	arm.jitter = 0.0
	var beam := Color(1.0, 0.35, 0.45)
	for k in clampi(arms, 1, 2):
		var s := 1.0 if k == 0 else -1.0
		arm.box(Transform3D(Basis.IDENTITY, Vector3(s * (HUB_R + radius) * 0.5, BEAM_Y, 0)), Vector3(radius - HUB_R, 0.09, 0.09), beam)
		arm.sphere(Transform3D(Basis.IDENTITY, Vector3(s * radius, BEAM_Y, 0)), 0.14, Color(1.0, 0.75, 0.8), 3, 8)
	_part = _part_node(arm, beam)
	shapes.append(_cyl_shape(radius, thickness, -thickness * 0.5))
	shapes.append(_cyl_shape(HUB_R, HUB_H, HUB_H * 0.5))


## A magic carpet treadmill: it carries her back toward the soft bumper, so
## standing still is safe but she has to run to get across.
func _conveyor(mk: MeshKit, rng: RandomNumberGenerator, shapes: Array) -> void:
	var dir := Vector3(push.x, 0.0, push.z).normalized() if Vector2(push.x, push.z).length() > 0.01 else Vector3.FORWARD
	var b := Basis.looking_at(dir, Vector3.UP)
	var half_len := 1.4
	var half_w := 0.65
	var carpet := _c("leaf")
	var trim := _c("vein")
	mk.box(Transform3D(b, Vector3(0, -0.18, 0)), Vector3(half_w * 2.0, 0.36, half_len * 2.0), _c("dark"), carpet)
	for s: float in [-1.0, 1.0]:
		mk.box(Transform3D(b, b * Vector3(s * (half_w + 0.04), -0.12, 0)), Vector3(0.1, 0.3, half_len * 2.0), trim)
	# Rollers at both ends.
	for e: float in [-1.0, 1.0]:
		mk.cylinder(Transform3D(b * Basis(Vector3.BACK, PI * 0.5), b * Vector3(half_w + 0.08, -0.2, e * half_len)), 0.2, 0.2, half_w * 2.0 + 0.16, 10, Color(0.55, 0.5, 0.6))
	# The soft bumper at the end the belt runs toward (-Z in `b` is `dir`).
	var bump := b * Vector3(0, 0.12, -half_len + 0.1)
	mk.box(Transform3D(b, bump), Vector3(half_w * 2.0, 0.3, 0.2), Color(1.0, 0.6, 0.7), Color(1.0, 0.75, 0.82))
	shapes.append(_box_shape(Vector3(half_w * 2.0, 0.36, half_len * 2.0), Transform3D(b, Vector3(0, -0.18, 0))))
	shapes.append(_box_shape(Vector3(half_w * 2.0, 0.3, 0.2), Transform3D(b, bump)))
	# Glowing arrows that scroll along with the belt.
	var arrows := MeshKit.new()
	arrows.jitter = 0.0
	var k := -half_len + 0.75
	while k < half_len - 0.3:
		var c := b * Vector3(0, 0.012, k)
		var f := dir * 0.22
		var side := dir.cross(Vector3.UP) * 0.32
		arrows.tri(c + f, c - f * 0.4 + side, c - f * 0.4 - side, Color(1.0, 0.9, 0.5), Vector3.UP)
		k += 0.7
	_part = _part_node(arrows, Color(1.0, 0.9, 0.5))


## LASER: glowing marks on the landing pad that match its gate.
func _laser_marks(mk: MeshKit) -> void:
	for k in 4:
		var a := TAU * k / 4.0 + 0.4
		mk.sphere(Transform3D(Basis.IDENTITY, Vector3(cos(a) * radius * 0.7, 0.03, sin(a) * radius * 0.7)), 0.09, Color(1.0, 0.4, 0.5), 3, 6)


## A long glass walkway across the tower, wall to wall, rising gently. Red
## hurdle bars stand across it: hop over them (touching one zaps her back to
## the start of the bridge).
func _bridge(mk: MeshKit, rng: RandomNumberGenerator, shapes: Array) -> void:
	var length := span.length()
	if length < 0.5:
		return
	var b := Basis.looking_at(span, Vector3.UP)
	var w := radius * 2.0
	var glass := Color(0.72, 0.93, 1.0)
	var trim := _c("rim")
	var mid := span * 0.5
	# The deck runs a little past both ends: each end is a landing spot.
	var deck := length + 1.8
	mk.box(Transform3D(b, mid - b.y * 0.12), Vector3(w, 0.24, deck), glass.darkened(0.15), glass)
	for s: float in [-1.0, 1.0]:
		mk.box(Transform3D(b, mid + b.x * s * (radius - 0.04) + b.y * 0.03), Vector3(0.08, 0.06, deck), trim)
	# Floating crystals hold it up (it's magic).
	var n := int(length / 4.0)
	for k in n:
		var p := span * (float(k) + 0.5) / n - b.y * 0.45
		mk.cylinder(Transform3D(Basis(Vector3.RIGHT, PI), p), 0.22, 0.0, 0.6, 6, _c("spot"))
		mk.cylinder(Transform3D(Basis.IDENTITY, p), 0.22, 0.12, 0.2, 6, _c("spot").lightened(0.2))
	shapes.append(_box_shape(Vector3(w, 0.3, deck), Transform3D(b, mid - b.y * 0.15)))
	# Hurdles: posts at the sides and a glowing bar across.
	if hurdles.is_empty():
		return
	var bars := MeshKit.new()
	bars.jitter = 0.0
	# Sliding bars are orange lasers on little sleds; still ones are red.
	var red := Color(1.0, 0.3, 0.4) if hurdle_slide <= 0.0 else Color(1.0, 0.5, 0.22)
	var posts := MeshKit.new() if hurdle_slide > 0.0 else mk
	for h in hurdles:
		var p := span * h
		bars.box(Transform3D(b, p + b.y * 0.32), Vector3(w, 0.1, 0.12), red)
		for s: float in [-1.0, 1.0]:
			posts.box(Transform3D(b, p + b.x * s * (radius - 0.06) + b.y * 0.19), Vector3(0.08, 0.38, 0.08), Color(0.35, 0.33, 0.4))
			if hurdle_slide > 0.0:
				posts.sphere(Transform3D(Basis.IDENTITY, p + b.x * s * (radius - 0.06) + b.y * 0.42), 0.09, Color(1.0, 0.8, 0.55), 3, 6)
	_part = _part_node(bars, red)
	if hurdle_slide > 0.0:
		var pm := MeshInstance3D.new()
		pm.mesh = posts.commit()
		_part.add_child(pm)


## LADDER: a lattice truss from the ledge's edge down to `ladder_foot`.
func _ladder(mk: MeshKit) -> void:
	var foot := ladder_foot
	var height := -foot.y
	if height < 0.5:
		return
	var face := Vector3(-foot.x, 0.0, -foot.z).normalized()
	if face == Vector3.ZERO:
		face = Vector3.FORWARD
	var side := face.cross(Vector3.UP).normalized()
	var col := _c("rim").lerp(_c("spot"), 0.35)
	var top := Vector3(foot.x, 0.0, foot.z)
	# Four posts of a square truss, its front face toward the climber.
	var corners: Array[Vector3] = []
	for s: float in [-0.32, 0.32]:
		for d: float in [-0.18, 0.18]:
			corners.append(top + side * s + face * d)
	for c in corners:
		mk.cylinder(Transform3D(Basis.IDENTITY, c + Vector3.DOWN * height), 0.05, 0.05, height + 0.05, 5, col, false)
	# Rungs every 0.35 m on both faces, and cross braces on the sides.
	var y := 0.3
	while y < height:
		for d: float in [-0.18, 0.18]:
			mk.box(Transform3D(Basis.looking_at(side, Vector3.UP), top + face * d + Vector3.DOWN * y), Vector3(0.05, 0.05, 0.64), col.lightened(0.1))
		y += 0.35
	var seg := 0.0
	while seg + 0.7 <= height:
		for s: float in [-0.32, 0.32]:
			var a := top + side * s - face * 0.18 + Vector3.DOWN * seg
			var c := top + side * s + face * 0.18 + Vector3.DOWN * (seg + 0.7)
			_beam(mk, a, c, 0.03, col.darkened(0.15))
		seg += 0.7

@tool
class_name LaserGate
extends Node3D
## A laser fence across one jump in the Wizard's Tower. Two kinds:
##
##   FENCE  a stack of beams that switches off for a couple of seconds, flickers
##          as a warning, then switches back on. Jump through while it's off.
##   SWING  one tall beam that sweeps from side to side across the jump, like a
##          wiper. Jump through while it's over at one side.
##
## Touching a beam that's on sparkles her back to the platform she jumped from
## (no harm done, just try again).
##
## The node sits at the middle of the jump. Its local X runs across the jump
## and local -Z along it; the fence spans `bottom`..`top` (local Y).

enum Mode { FENCE, SWING }

## FENCE: one cycle: off, a harmless flicker, then on.
const PERIOD := 4.4
const OFF_UNTIL := 2.2
const WARN_UNTIL := 2.7
## SWING: seconds for the beam to sweep there and back, and how far from the
## middle of the jump it has to be for the way through to count as open.
const SWING_PERIOD := 4.4
const SWING_CLEAR := 0.7

@export var mode := Mode.FENCE:
	set(v):
		mode = v
		_queue_build()
@export var width := 2.6:
	set(v):
		width = v
		_queue_build()
@export var bottom := -1.0:
	set(v):
		bottom = v
		_queue_build()
@export var top := 3.0:
	set(v):
		top = v
		_queue_build()
@export var color_seed := 0
## Where a zap sends her (parent-local).
@export var respawn_at := Vector3.ZERO

var _time := 0.0
var _beams: Node3D
var _area: Area3D
var _state := -1
var _pending := false


func _ready() -> void:
	_build()


func _queue_build() -> void:
	if not is_inside_tree() or _pending:
		return
	_pending = true
	(func() -> void:
		_pending = false
		_build()).call_deferred()


func phase(dt := 0.0) -> float:
	return fmod(_time + dt + float(color_seed % 9) * 0.49, PERIOD if mode == Mode.FENCE else SWING_PERIOD)


## SWING: how far across the jump the beam is `dt` seconds from now (local X).
func beam_x(dt := 0.0) -> float:
	if mode != Mode.SWING:
		return 0.0
	return sin(TAU * phase(dt) / SWING_PERIOD) * (width * 0.5 - 0.2)


## True if the way through is blocked `dt` seconds from now.
func is_on(dt := 0.0) -> bool:
	if mode == Mode.SWING:
		return absf(beam_x(dt)) < SWING_CLEAR
	return phase(dt) >= WARN_UNTIL


## True if it stays off from `dt0` seconds from now for `span` seconds.
func off_for(dt0: float, span: float) -> bool:
	var t := dt0
	while t <= dt0 + span:
		if is_on(t):
			return false
		t += 0.05
	return true


## Where a beam is right now, at the height of the jump (world): touching it zaps.
func beam_point() -> Vector3:
	return to_global(Vector3(beam_x(0.0), 1.2, 0.0))


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += delta * (0.75 if Game.is_easy_mode() else 1.0)
	var state := 2
	if mode == Mode.SWING:
		if _beams:
			_beams.position.x = beam_x(0.0)
		if _area:
			_area.position.x = beam_x(0.0)
	else:
		var ph := phase()
		state = 0 if ph < OFF_UNTIL else (1 if ph < WARN_UNTIL else 2)
		if _beams:
			# Charging up, the beams grow out of the middle; nothing in the game strobes.
			_beams.visible = state > 0
			_beams.scale.x = 1.0 if state == 2 else lerpf(0.04, 0.80, smoothstep(OFF_UNTIL, WARN_UNTIL, ph))
		if state != _state:
			_state = state
			var p := get_tree().get_first_node_in_group("player") as Node3D
			if state == 2 and p and p.global_position.distance_to(global_position) < 10.0:
				Sfx.play("zap", global_position, 1.6, -10.0)
	if state == 2 and _area:
		for b in _area.get_overlapping_bodies():
			if b is KittenPlayer:
				zap_player(b, (get_parent() as Node3D).global_transform * respawn_at if respawn_at != Vector3.ZERO else Vector3.INF, global_position)


## Shared by every tower hazard: a fizzy zap, then she pops back at `where`
## (or her last safe spot). A short grace period stops double zaps.
static func zap_player(p: KittenPlayer, where: Vector3, from: Vector3) -> void:
	if p == null or p.activity:
		return
	var f := Engine.get_physics_frames()
	if f - int(p.get_meta("zap_frame", -1000)) < 45:
		return
	p.set_meta("zap_frame", f)
	Sfx.play("zap", from)
	var dest := p.last_safe.origin if where == Vector3.INF else where + Vector3.UP * 0.3
	p.respawn(Transform3D(Basis.IDENTITY, dest))


func _build() -> void:
	for c in get_children(true):
		if c.has_meta("_gate_built"):
			remove_child(c)
			c.queue_free()
	var beam := Color(1.0, 0.3, 0.45) if mode == Mode.FENCE else Color(1.0, 0.45, 0.25)
	# Two floating crystal emitters, one at each end.
	var posts := MeshKit.new()
	for s: float in [-1.0, 1.0]:
		var x := s * width * 0.5
		posts.cylinder(Transform3D(Basis.IDENTITY, Vector3(x, bottom, 0)), 0.07, 0.07, top - bottom, 6, Color(0.4, 0.36, 0.5), false)
		posts.cylinder(Transform3D(Basis.IDENTITY, Vector3(x, top, 0)), 0.18, 0.0, 0.45, 6, Color(0.8, 0.6, 1.0))
		posts.cylinder(Transform3D(Basis(Vector3.RIGHT, PI), Vector3(x, bottom, 0)), 0.18, 0.0, 0.45, 6, Color(0.8, 0.6, 1.0))
	if mode == Mode.SWING:
		# Rails along the top and bottom that the beam slides on.
		for y: float in [bottom, top]:
			posts.box(Transform3D(Basis.IDENTITY, Vector3(0, y, 0)), Vector3(width, 0.07, 0.07), Color(0.55, 0.45, 0.7))
	var pm := MeshInstance3D.new()
	pm.mesh = posts.commit()
	pm.set_meta("_gate_built", true)
	add_child(pm, false, Node.INTERNAL_MODE_BACK)
	var mk := MeshKit.new()
	mk.jitter = 0.0
	if mode == Mode.SWING:
		# One tall beam between two glowing sliders.
		mk.box(Transform3D(Basis.IDENTITY, Vector3(0, (top + bottom) * 0.5, 0)), Vector3(0.09, top - bottom, 0.09), beam)
		for y: float in [bottom, top]:
			mk.sphere(Transform3D(Basis.IDENTITY, Vector3(0, y, 0)), 0.17, Color(1.0, 0.8, 0.55), 3, 8)
	else:
		# The beams: close enough together that a kitten can't slip between them.
		var n := maxi(2, int(ceil((top - bottom) / 0.6)) + 1)
		for k in n:
			var y := lerpf(bottom + 0.1, top - 0.1, float(k) / (n - 1))
			mk.box(Transform3D(Basis.IDENTITY, Vector3(0, y, 0)), Vector3(width, 0.07, 0.07), beam)
	_beams = Node3D.new()
	_beams.set_meta("_gate_built", true)
	var bm := MeshInstance3D.new()
	bm.mesh = mk.commit()
	bm.material_override = ClimbPlatform.glow_material(beam, 2.2)
	bm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beams.add_child(bm)
	add_child(_beams, false, Node.INTERNAL_MODE_BACK)
	if Engine.is_editor_hint():
		return
	_area = Area3D.new()
	_area.set_meta("_gate_built", true)
	_area.collision_layer = 0
	_area.collision_mask = Layers.PLAYER
	_area.monitorable = false
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(width if mode == Mode.FENCE else 0.4, top - bottom, 0.25)
	cs.shape = box
	cs.position = Vector3(0, (top + bottom) * 0.5, 0)
	_area.add_child(cs)
	add_child(_area, false, Node.INTERNAL_MODE_BACK)

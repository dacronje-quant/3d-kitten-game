class_name TowerWizard
extends Node3D
## The wizard who lives inside the Wizard's Tower (Merlin, a kitten in a
## lavender hat). He floats on a glowing rune disc in the open middle of the
## tower, a little ahead of the kitten, and conjures the climb as she goes:
##
## - The tower starts empty. When she walks in, he waves his staff and the
##   first floor's platforms pop into being, one after another.
## - Each time she reaches a floor's lantern balcony, he conjures the next floor.
## - The rune circle on the ground floor is his spell book: tap it and he
##   rolls a brand-new tower (new platform mix, new layout). He also rolls a
##   new one by himself once she's opened the chests at the top and come back
##   down (the portal by the chests brings her to the door).
##
## Lives as a child of the WizardTower landmark, next to its ClimbPath.

@export var climb: ClimbPath
## The wizard kitten (an NpcKitten child) that rides the disc.
@export var wizard: NpcKitten

var _landmark: Landmark
var _player: KittenPlayer
## Highest spell group conjured so far (-1 = none yet).
var _revealed := -1
var _casting := 0.0
var _queue: Array[Dictionary] = []
var _rest := Vector3(0, 1.3, 0)
var _disc: Node3D
var _staff: Node3D
var _orb: MeshInstance3D
var _beam: MeshInstance3D
var _light: OmniLight3D
var _trail: CPUParticles3D
var _exit: MagicPortal
var _circle: SpellCircle
var _t := 0.0
var _rolls := 0
var _lead := 1.0


func _ready() -> void:
	_landmark = get_parent() as Landmark
	position = _rest
	_build_disc()
	_build_staff()
	_build_beam()
	if wizard:
		wizard.position = Vector3(0, 0.12, 0)
	_exit = MagicPortal.new()
	_exit.name = "DoorPortal"
	_exit.color = Color(0.55, 0.85, 1.0)
	_landmark.add_child.call_deferred(_exit)
	var wt := _landmark as WizardTower
	if wt:
		# Beside the path outside the front door, facing away from the tower.
		var a := WizardTower.DOOR_ANGLE + 0.32
		_exit.position = Vector3(cos(a), 0, sin(a)) * (WizardTower.OUTER + 2.2)
		_exit.rotation.y = atan2(cos(a), sin(a))
	_circle = SpellCircle.new()
	_circle.name = "SpellCircle"
	_circle.wizard = self
	_circle.position = Vector3(0, 0.1, 0)
	_landmark.add_child.call_deferred(_circle)
	if climb:
		_lead = float(climb.direction)
		climb.generated.connect(_on_generated)


func _find_player() -> KittenPlayer:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as KittenPlayer
	return _player


## A fresh layout: hide every floor (the first too, unless she's already in).
func _on_generated() -> void:
	_queue.clear()
	_revealed = -1
	var p := _find_player()
	var inside := p != null and _landmark.is_inside(p.global_position)
	# Already inside when the tower first builds (a test starting on the first
	# stump): leave the first floor up. After a re-roll, conjure it with a show.
	var keep_first := inside and _rolls == 0
	for g in climb.spell_groups():
		if g == 0 and keep_first:
			continue
		for n in climb.group_nodes(g):
			_hide(n)
	if keep_first:
		_revealed = 0
	var top := climb.get_node_or_null("TopPortal") as MagicPortal
	if top:
		top.partner = _exit


func _hide(n: Node3D) -> void:
	n.visible = false
	n.process_mode = Node.PROCESS_MODE_DISABLED
	n.set_meta("conjuring", true)


func _show(n: Node3D, pop: bool) -> void:
	n.process_mode = Node.PROCESS_MODE_INHERIT
	n.visible = true
	n.remove_meta("conjuring")
	if pop and n is ClimbPlatform:
		(n as ClimbPlatform).pop_in()


## Brand-new tower: a new seed, then only the first floor appears.
func reroll() -> void:
	if climb == null:
		return
	_rolls += 1
	climb.seed = randi() % 100000
	_cast(climb.to_global(Vector3(0, 0.5, 0)))
	Sfx.play("chime", global_position, 0.8)
	climb.generate(climb.owner)
	print("TowerWizard: new tower, seed %d" % climb.seed)


func _physics_process(delta: float) -> void:
	_t += delta
	_casting = maxf(0.0, _casting - delta)
	var p := _find_player()
	if p == null or climb == null:
		return
	var inside := _landmark.is_inside(p.global_position)
	var h := _landmark.local_height(p.global_position)
	var groups := climb.spell_groups()
	# Which floors should be there by now?
	var want := _revealed
	if inside and want < 0:
		want = 0
	while want + 1 < groups:
		var entry := climb.group_entry(want + 1)
		if entry == Vector3.INF or h < entry.y - 0.6 or want < 0:
			break
		want += 1
	while _revealed < want:
		_revealed += 1
		# Teleported far above it (tests, the lantern button): no show.
		var entry := climb.group_entry(_revealed)
		var instant := h > entry.y + 3.0
		_conjure(_revealed, instant)
	_run_queue(delta)
	_float(p, inside, h, delta)
	# Back down after opening the chests: a brand-new tower for next time.
	var trio := climb.trio()
	if trio and trio.is_open() and h < 0.6 and p.is_on_floor() and not (p.floor_collider() is ClimbPlatform):
		reroll()


## Queue a floor's platforms to pop in one after another.
func _conjure(g: int, instant: bool) -> void:
	var nodes := climb.group_nodes(g)
	if instant:
		for n in nodes:
			_show(n, false)
		return
	var delay := 0.45
	var first := true
	for n in nodes:
		if n is ClimbPlatform:
			if first:
				_queue.append({"t": 0.15, "cast": n})
				first = false
			delay += 0.13
		_queue.append({"t": delay, "node": n})
	Sfx.play("sparkle", global_position, 0.9)


func _run_queue(delta: float) -> void:
	for item in _queue:
		item.t -= delta
	while not _queue.is_empty() and _queue[0].t <= 0.0:
		var item: Dictionary = _queue.pop_front()
		# Check before casting: a re-rolled tower frees queued pieces, and
		# casting a freed object is an error.
		if item.has("cast"):
			if is_instance_valid(item.cast):
				_cast((item.cast as Node3D).global_position)
			continue
		if not is_instance_valid(item.node):
			continue
		var n := item.node as Node3D
		_show(n, true)
		if n is ClimbPlatform:
			_burst(n.global_position + Vector3.UP * 0.3)
			Sfx.play("pop", n.global_position, randf_range(1.1, 1.5), -6.0)


## Glide along with her: a little ahead of her round the open middle, a bit
## higher than her, facing her. On the ground floor he waits over the circle.
func _float(p: KittenPlayer, inside: bool, h: float, delta: float) -> void:
	var goal := _rest
	var top := _landmark.climb_top
	if inside and h > 0.8:
		# In the open middle, a little ahead of her round the spiral: the
		# camera follows her along the wall, so he's in view off to one side.
		var off := p.global_position - _landmark.global_position
		var her_r := Vector2(off.x, off.z).length()
		var wall := _landmark.wall_radius(h)
		# Which way round she's heading (the path can turn back after a bridge).
		var around := Vector3(-off.z, 0.0, off.x).normalized()
		var v := Vector3(p.velocity.x, 0.0, p.velocity.z)
		if absf(v.dot(around)) > 2.0:
			_lead = signf(v.dot(around))
		var ang := atan2(off.z, off.x) + _lead * 0.45
		if h > top - 7.5 or her_r < wall * 0.65:
			# Out over the middle (a bridge, a hop across, the last hops), or
			# weaving in toward it: rise out of her way.
			goal = Vector3(0.0, clampf(h + 4.5, 1.3, top + 3.0), 0.0)
		else:
			var r := wall * 0.42
			goal = Vector3(cos(ang) * r, clampf(h + 2.6, 1.3, top + 2.5), sin(ang) * r)
	var k := 1.0 - exp(-delta * 1.6)
	position = position.lerp(goal, k)
	var bob := sin(_t * 1.7) * 0.12
	if _disc:
		_disc.position.y = bob
		_disc.rotation.y += delta * 0.8
	if wizard:
		wizard.position.y = 0.12 + bob
	# Face her.
	var to := p.global_position - global_position
	if Vector2(to.x, to.z).length() > 0.3:
		rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), 1.0 - exp(-delta * 4.0))
	# Staff: raised while casting.
	if _staff:
		var raise := clampf(_casting / 0.6, 0.0, 1.0)
		_staff.rotation.x = lerpf(-0.15, -1.1, raise)
		_staff.position.y = 0.12 + bob
	if _light:
		_light.light_energy = 1.4 + 2.2 * clampf(_casting / 0.6, 0.0, 1.0)
	if _beam:
		_beam.visible = _casting > 0.25


## Point the staff at `target` with a beam of light.
func _cast(target: Vector3) -> void:
	_casting = 0.9
	if _beam == null or _orb == null:
		return
	var from := _orb.global_position
	var d := target - from
	if d.length() < 0.1:
		return
	_beam.global_transform = Transform3D(BuiltLandmark.basis_y(d), from + d * 0.5)
	(_beam.mesh as CylinderMesh).height = d.length()
	_burst(target)


func _burst(at: Vector3) -> void:
	var s := CPUParticles3D.new()
	s.one_shot = true
	s.amount = 18
	s.lifetime = 0.8
	s.explosiveness = 0.9
	s.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	s.emission_sphere_radius = 0.6
	s.spread = 180.0
	s.initial_velocity_min = 1.0
	s.initial_velocity_max = 2.4
	s.gravity = Vector3(0, 0.8, 0)
	var qm := QuadMesh.new()
	qm.size = Vector2(0.1, 0.1)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.albedo_color = Color(0.85, 0.75, 1.0)
	FxMat.sprite(qm, sm, "sparkle")
	s.mesh = qm
	s.top_level = true
	add_child(s)
	s.global_position = at
	s.emitting = true
	get_tree().create_timer(1.2).timeout.connect(s.queue_free)


# ---------------------------------------------------------------------------
# Building
# ---------------------------------------------------------------------------

func _build_disc() -> void:
	_disc = Node3D.new()
	add_child(_disc)
	var mk := MeshKit.new()
	mk.jitter = 0.0
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -0.08, 0)), 1.0, 1.05, 0.1, 24, Color(0.4, 0.3, 0.7), true, 1, Color(0.55, 0.45, 0.9))
	mk.make_instance(_disc, "Disc", false)
	var rune := MeshKit.new()
	rune.jitter = 0.0
	for k in 24:
		var a0 := TAU * k / 24.0
		var a1 := TAU * (k + 1) / 24.0
		var y := Vector3.UP * 0.03
		rune.quad(Vector3(cos(a0), 0, sin(a0)) * 0.82 + y, Vector3(cos(a1), 0, sin(a1)) * 0.82 + y,
			Vector3(cos(a1), 0, sin(a1)) * 0.94 + y, Vector3(cos(a0), 0, sin(a0)) * 0.94 + y, Color(0.8, 0.7, 1.0), Vector3.UP)
	for k in 6:
		var a := TAU * k / 6.0
		rune.sphere(Transform3D(Basis.IDENTITY, Vector3(cos(a) * 1.05, -0.03, sin(a) * 1.05)), 0.07, Color(1.0, 0.85, 0.45), 2, 6)
	var ri := rune.make_instance(_disc, "Runes", false)
	ri.material_override = ClimbPlatform.glow_material(Color(0.8, 0.7, 1.0), 1.8)
	_trail = CPUParticles3D.new()
	_trail.amount = 10
	_trail.lifetime = 1.2
	_trail.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_trail.emission_ring_radius = 0.9
	_trail.emission_ring_inner_radius = 0.7
	_trail.emission_ring_height = 0.05
	_trail.emission_ring_axis = Vector3.UP
	_trail.direction = Vector3.DOWN
	_trail.spread = 20.0
	_trail.initial_velocity_min = 0.3
	_trail.initial_velocity_max = 0.6
	_trail.gravity = Vector3(0, -0.4, 0)
	var qm := QuadMesh.new()
	qm.size = Vector2(0.06, 0.06)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.albedo_color = Color(0.8, 0.7, 1.0)
	FxMat.sprite(qm, sm, "dot")
	_trail.mesh = qm
	_disc.add_child(_trail)


func _build_staff() -> void:
	_staff = Node3D.new()
	_staff.position = Vector3(0.42, 0.12, 0.1)
	add_child(_staff)
	var mk := MeshKit.new()
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3.ZERO), 0.04, 0.035, 1.45, 6, Color(0.5, 0.34, 0.22))
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, 1.38, 0)), 0.07, 0.07, 0.1, 6, Color(1.0, 0.82, 0.35))
	mk.make_instance(_staff, "Staff", false)
	var om := MeshKit.new()
	om.jitter = 0.0
	om.sphere(Transform3D(Basis.IDENTITY, Vector3.ZERO), 0.13, Color(0.85, 0.75, 1.0), 4, 8)
	_orb = MeshInstance3D.new()
	_orb.mesh = om.commit()
	_orb.material_override = ClimbPlatform.glow_material(Color(0.85, 0.75, 1.0), 2.4)
	_orb.position = Vector3(0, 1.58, 0)
	_orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_staff.add_child(_orb)
	_light = OmniLight3D.new()
	_light.light_color = Color(0.85, 0.72, 1.0)
	_light.light_energy = 1.4
	_light.omni_range = 11.0
	_light.shadow_enabled = false
	_orb.add_child(_light)


func _build_beam() -> void:
	_beam = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.05
	cm.bottom_radius = 0.05
	cm.height = 1.0
	cm.radial_segments = 6
	cm.rings = 1
	_beam.mesh = cm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.9, 0.8, 1.0)
	_beam.material_override = mat
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam.top_level = true
	_beam.visible = false
	add_child(_beam)

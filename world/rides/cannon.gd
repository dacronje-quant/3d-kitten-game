@tool
class_name Cannon
extends Interactable
## A friendly cannon on every beach, the quick way back to islands she has
## already found. Hop in, push the stick left or right (or tap the cannon
## button) to swing round to another island (the camera looks at it), then
## jump to fire! She curls into a ball, flies a big arc and lands on its
## beach. The Sky Castle shows up once she has SKY_GATE Golden Yarn Balls.

const SKY_GATE := 20
## The level ground it needs.
const GROUND_RADIUS := 1.4
const ISLANDS := ["home_meadow", "beach_bay", "mushroom_forest", "candy_clouds", "snowy_peaks",
	"wizards_tower", "fairy_ballet", "jungle_forest", "sky_castle"]
const TITLES := {"home_meadow": "Home Meadow", "beach_bay": "Beach Bay", "mushroom_forest": "Mushroom Forest",
	"candy_clouds": "Candy Clouds", "snowy_peaks": "Snowy Peaks", "wizards_tower": "Wizard's Tower",
	"fairy_ballet": "Fairy Ballet Isle", "jungle_forest": "Jungle Forest", "sky_castle": "Sky Castle"}

@export var color := Color(0.95, 0.42, 0.45)
## Only these destinations (empty = every island she has visited).
@export var only: PackedStringArray = PackedStringArray()

var _barrel: Node3D
var _aim_tw: Tween
var _label: Label3D
var _choices: Array[String] = []
var _choice := 0
var _aim_cd := 0.0
var _flying := false
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _apex := 0.0
var _dur := 1.0
var _ft := 0.0


func _init() -> void:
	icon = Icon.CANNON
	active_icon = Icon.CANNON
	zone_radius = 1.8
	prompt_height = 2.6


## The cannon is painted to match its island.
const ISLAND_COLORS := {
	"beach_bay": Color(0.95, 0.42, 0.45), "mushroom_forest": Color(0.62, 0.45, 0.88), "candy_clouds": Color(1.0, 0.55, 0.75),
	"snowy_peaks": Color(0.45, 0.68, 0.95), "wizards_tower": Color(0.42, 0.3, 0.72), "fairy_ballet": Color(0.98, 0.7, 0.8),
	"jungle_forest": Color(0.4, 0.62, 0.3), "sky_castle": Color(1.0, 0.8, 0.35),
}


func _ready() -> void:
	super()
	if not Engine.is_editor_hint():
		color = ISLAND_COLORS.get(here(), color)
	var mk := MeshKit.new()
	var wood := Color(0.62, 0.44, 0.3)
	mk.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.45, 0)), Vector3(1.3, 0.5, 1.8), wood, wood.lightened(0.1))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-0.6, 0.6]:
			mk.cylinder(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(sx * 0.75, 0.42, sz)), 0.42, 0.42, 0.14, 12, Color(0.4, 0.3, 0.22), true, 1, Color(1.0, 0.82, 0.35))
	var mi := MeshInstance3D.new()
	mi.mesh = mk.commit()
	add_child(mi, false, Node.INTERNAL_MODE_BACK)
	_barrel = Node3D.new()
	_barrel.position = Vector3(0, 1.05, 0)
	add_child(_barrel, false, Node.INTERNAL_MODE_BACK)
	var bk := MeshKit.new()
	var b := Basis(Vector3.RIGHT, PI * 0.5)
	bk.cylinder(Transform3D(b, Vector3(0, 0, -0.9)), 0.55, 0.42, 2.2, 14, color, true, 1, color)
	for k in 3:
		bk.cylinder(Transform3D(b, Vector3(0, 0, -0.6 + k * 0.7)), 0.57 - k * 0.04, 0.57 - k * 0.04, 0.16, 14, Color(1.0, 0.85, 0.35), false)
	bk.cylinder(Transform3D(b, Vector3(0, 0, 1.25)), 0.34, 0.34, 0.06, 12, Color(0.15, 0.12, 0.12))
	bk.sphere(Transform3D(Basis.IDENTITY, Vector3(0, 0, -1.0)), 0.4, color.darkened(0.1), 4, 8)
	var bi := MeshInstance3D.new()
	bi.mesh = bk.commit()
	_barrel.add_child(bi)
	_barrel.rotation.x = -0.55
	var body := StaticBody3D.new()
	body.collision_layer = Layers.PLATFORM
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.4, 0.8, 1.9)
	cs.shape = bs
	cs.position.y = 0.4
	body.add_child(cs)
	add_child(body, false, Node.INTERNAL_MODE_BACK)
	if Engine.is_editor_hint():
		return
	_label = Label3D.new()
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.position = Vector3(0, 3.2, 0)
	_label.visible = false
	UiTheme.tag3d(_label, 0.36, 60.0)
	add_child(_label, false, Node.INTERNAL_MODE_BACK)


func here() -> String:
	var n: Node = self
	while n:
		if n is Island:
			return (n as Island).island_id
		n = n.get_parent()
	return "home_meadow"


func destinations() -> Array[String]:
	var out: Array[String] = []
	var me := here()
	for id: String in ISLANDS:
		if id == me:
			continue
		if not only.is_empty() and not only.has(id):
			continue
		if id == "sky_castle":
			if Game.yarn >= SKY_GATE or Game.has_flag("visited_sky_castle"):
				out.append(id)
		elif id == "home_meadow" or Game.has_flag("visited_" + id):
			out.append(id)
	return out


func can_use(p: KittenPlayer) -> bool:
	return rider == null and not destinations().is_empty()


func begin(p: KittenPlayer) -> void:
	_choices = destinations()
	_choice = 0
	_flying = false
	_label.visible = true
	Sfx.play("click", global_position)
	_aim(p)


func finish(p: KittenPlayer) -> void:
	_pin("")
	_label.visible = false
	_flying = false
	_barrel.rotation = Vector3(-0.55, 0.0, 0.0)
	if p.camera:
		p.camera.ride_distance = 0.0
		p.camera.fov_boost = 0.0


func _target(id: String) -> Transform3D:
	if id == "home_meadow":
		var hub := get_tree().get_first_node_in_group("hub_landing") as Node3D
		return hub.global_transform if hub else Transform3D.IDENTITY
	var streamer := get_tree().get_first_node_in_group("island_streamer") as IslandStreamer
	if streamer and streamer.find(id):
		# It builds itself while she flies: loading it here would freeze the shot.
		streamer.preload_island(id)
		return streamer.landing_of(id)
	return global_transform


## Keeps the island she's flying to loaded until she lands ("" releases).
func _pin(id: String) -> void:
	var streamer := get_tree().get_first_node_in_group("island_streamer") as IslandStreamer
	if streamer:
		streamer.pinned = id


## Where an island is (for aiming) without loading it.
func _target_pos(id: String) -> Vector3:
	if id == "home_meadow":
		var hub := get_tree().get_first_node_in_group("hub_landing") as Node3D
		return hub.global_position if hub else Vector3.ZERO
	var streamer := get_tree().get_first_node_in_group("island_streamer") as IslandStreamer
	var d := streamer.find(id) if streamer else null
	return d.global_position if d else global_position


func _aim(p: KittenPlayer) -> void:
	var id := _choices[_choice]
	_label.text = TITLES.get(id, id)
	if id != "home_meadow":
		var streamer := get_tree().get_first_node_in_group("island_streamer") as IslandStreamer
		if streamer:
			streamer.preload_island(id)
	var to := _target_pos(id) - global_position
	# Turn the short way round (local yaw, no wrap across +-PI).
	var local_yaw := atan2(to.x, to.z) - global_rotation.y
	var goal := _barrel.rotation.y + wrapf(local_yaw - _barrel.rotation.y, -PI, PI)
	if _aim_tw and _aim_tw.is_valid():
		_aim_tw.kill()
	_aim_tw = create_tween()
	_aim_tw.tween_property(_barrel, "rotation:y", goal, 0.35).set_trans(Tween.TRANS_BACK)
	if p.camera:
		p.camera.vista(atan2(-to.x, -to.z), 1.4)


func drive(p: KittenPlayer, delta: float) -> void:
	if _flying:
		_fly(p, delta)
		return
	_aim_cd = maxf(0.0, _aim_cd - delta)
	var s := p.stick()
	var right := Vector3(cos(p.camera.yaw), 0.0, -sin(p.camera.yaw)) if p.camera else Vector3.RIGHT
	var side := s.dot(right)
	# Only a clear left/right push picks the next island (not forward/back).
	if absf(side) > 0.6 and absf(side) > s.length() * 0.7 and _aim_cd <= 0.0 and _choices.size() > 1:
		_choice = (_choice + (1 if side > 0.0 else -1) + _choices.size()) % _choices.size()
		_aim_cd = 0.45
		Sfx.play("click", global_position, 1.2)
		_aim(p)
	if p.camera:
		var to := _target_pos(_choices[_choice]) - global_position
		p.camera.vista(atan2(-to.x, -to.z), 0.3)
	p.global_position = _barrel.global_transform * Vector3(0, 0.25, 1.0)
	p.set_facing(_barrel.global_rotation.y)
	p.kitten.anim = Kitten.Anim.SIT


## Tap the cannon button: hop back out (stick left/right picks the island,
## jump fires).
func on_action(p: KittenPlayer) -> void:
	if _flying:
		return
	p.end_activity(p.facing() * -2.5 + Vector3.UP * 5.0)


## Jump: FIRE!
func on_jump(p: KittenPlayer) -> void:
	if _flying:
		return
	var id := _choices[_choice]
	var land := _target(id)
	_pin(id)
	_from = p.global_position
	_to = land.origin + Vector3.UP * 0.3
	var dist := Vector2(_to.x - _from.x, _to.z - _from.z).length()
	_dur = clampf(dist / 40.0, 2.5, 7.5)
	_apex = 12.0 + dist * 0.15
	_ft = 0.0
	_flying = true
	_label.visible = false
	Sfx.play("swoosh", global_position, 0.8)
	Sfx.play("pop", global_position, 0.6)
	Game.rumble(0.45, 0.85, 0.26)
	Game.hit_stop(0.045, 0.14)
	if p.kitten:
		p.kitten.set_face(Kitten.Face.SURPRISED, 1.8)
	if p.camera:
		p.camera.ride_distance = 4.0
		p.camera.fov_boost = 10.0
		p.camera.add_trauma(0.52)
	p.clear_checkpoint()


func _fly(p: KittenPlayer, delta: float) -> void:
	_ft += delta
	var u := clampf(_ft / _dur, 0.0, 1.0)
	var pos := _from.lerp(_to, u) + Vector3.UP * (4.0 * _apex * u * (1.0 - u))
	var hz := _to - _from
	p.global_position = pos
	p.set_facing(atan2(hz.x, hz.z))
	p.kitten.anim = Kitten.Anim.LOAF
	p.kitten.rotation.x = -_ft * 9.0
	if u >= 1.0:
		var streamer := get_tree().get_first_node_in_group("island_streamer") as IslandStreamer
		if streamer and _choices[_choice] != "home_meadow":
			# (It's there by now; but never drop her on nothing.)
			streamer.ensure_loaded(_choices[_choice])
		var dir := Vector3(hz.x, 0, hz.z).normalized()
		p.kitten.rotation.x = 0.0
		p.end_activity(dir * 2.0 + Vector3.UP * 3.0)
		p.last_safe = Transform3D(Basis.IDENTITY, _to)
		Sfx.play("pop", p.global_position, 0.8)
		Game.rumble(0.25, 0.45, 0.14)
		if p.camera:
			p.camera.fov_boost = 0.0
			p.camera.add_trauma(0.28)

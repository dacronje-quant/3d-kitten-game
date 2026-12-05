class_name TitleSpot
extends Interactable
## Hosts the title menu when the game starts: the live Home Meadow behind it, her
## kitten (the cat of the game played last) in the middle, the HUD and the touch
## controls hidden. It can't be walked away from: a game has to be picked.
##
## The world is built from whichever game was loaded at startup. Picking that one
## (or a new game when none was loaded) just closes the menu; picking another one
## loads it and builds the scene again, behind a cover.

## How the camera frames her: how far back, how far she's shifted up the screen (above
## the cards), its tilt, and how far she's turned from facing it.
const DISTANCE := 4.4
const V_OFFSET := -1.2
const PITCH := -0.16
const FACE := 0.35

var ui: TitleMenu

var _layer: CanvasLayer
var _hud: Control
var _prev_hud_vis := true
var _prev_ctrl_vis := true
var _prev_fur := 1
## The saved game the world was built from (0: none, a new game's world).
var _world_slot := 0
## That game was deleted on the menu, so the world shows a cat that's gone.
var _world_gone := false
var _yaw0 := 0.0
var _t := 0.0


func _init() -> void:
	icon = Icon.CAT
	active_icon = Icon.CAT
	zone_radius = 0.1
	is_menu = true


func _ready() -> void:
	super()
	monitoring = false


func begin(p: KittenPlayer) -> void:
	_world_slot = Game.slot
	if p.kitten:
		_prev_fur = p.kitten.fur_quality
		p.kitten.fur_quality = 2
	if p.controls:
		_prev_ctrl_vis = p.controls.visible
		p.controls.visible = false
		p.controls.set_process_input(false)
		var parent := p.controls.get_parent()
		if parent:
			_hud = parent.get_node_or_null("Hud") as Control
	if _hud:
		_prev_hud_vis = _hud.visible
		_hud.visible = false
	if p.camera and p.kitten:
		# Her cat stands in the gap between the title and the cards, turned towards
		# open ground so the camera has room to stand back.
		p.camera.showcase = true
		p.camera.showcase_distance = DISTANCE
		p.camera.showcase_h_offset = 0.0
		p.camera.showcase_v_offset = V_OFFSET
		_yaw0 = _open_yaw(p)
		p.place_at(p.global_position, _yaw0 - FACE)
		p.camera.yaw = _yaw0
		p.camera.pitch = PITCH
		p.camera.snap_to_target()
		p.kitten.look_target = p.camera.camera

	_layer = CanvasLayer.new()
	_layer.layer = 6
	get_tree().current_scene.add_child(_layer)
	ui = TitleMenu.new()
	ui.name = "TitleMenu"
	_layer.add_child(ui)
	ui.picked.connect(_on_picked)
	ui.deleted.connect(func(n: int) -> void:
		if n == _world_slot:
			_world_gone = true)


func drive(p: KittenPlayer, delta: float) -> void:
	_t += delta
	if p.kitten:
		p.kitten.anim = Kitten.Anim.IDLE
		if p.camera:
			p.kitten.look_target = p.camera.camera
	if p.camera:
		# A slow sway, so the meadow behind the menu is alive.
		p.camera.yaw = _yaw0 + sin(_t * 0.18) * 0.12


## The way the camera looks at her from (she's turned to face it): outdoors, with room
## to stand back. It starts from behind her: a game starts with her at her cottage door,
## facing it, so behind her is outdoors then.
func _open_yaw(p: KittenPlayer) -> float:
	var base := p.kitten.rotation.y + PI + FACE
	var best := base
	var best_room := -1.0
	for k in 24:
		# 0, +15°, -15°, +30°, -30°...
		var a := base + float(ceili(k / 2.0)) * (1.0 if k % 2 == 1 else -1.0) * TAU / 24.0
		var out := Basis.from_euler(Vector3(PITCH, a, 0.0)).z
		var room := p.camera.room_towards(out, DISTANCE + 0.8)
		# (Not through a doorway into a house: there's sky above the camera.)
		var sky := _open_sky(p.camera.global_position + out * minf(room, DISTANCE))
		if room >= DISTANCE + 0.6 and sky:
			return a
		if sky and room > best_room:
			best_room = room
			best = a
	return best


func _open_sky(at: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(at, at + Vector3.UP * 40.0, Layers.WORLD | Layers.HIGH)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## Whether playing game `n` needs the world built again (it isn't the one the
## world was built from).
func needs_rebuild(n: int) -> bool:
	if _world_gone:
		return true
	if n == _world_slot:
		return false
	# The world of no game at all is a new game's world.
	return not (_world_slot == 0 and not Game.has_slot(n))


func _on_picked(n: int) -> void:
	if rider == null:
		return
	var rebuild := needs_rebuild(n)
	Game.use_slot(n)
	if rebuild:
		Game.skip_title = true
		ui.cover_then(func() -> void:
			get_tree().reload_current_scene())
		return
	var p := rider
	p.end_activity()
	if not Game.has_flag("created_cat"):
		# A new game starts by making her cat.
		p.open_cat_creator.call_deferred(true)


func finish(p: KittenPlayer) -> void:
	if p.kitten:
		p.kitten.fur_quality = _prev_fur
		p.kitten.look_target = null
	if p.camera:
		p.camera.showcase = false
		p.camera.showcase_distance = 3.8
		p.camera.showcase_h_offset = -0.75
		p.camera.showcase_v_offset = 0.0
		p.camera.recenter()
	if p.controls:
		p.controls.visible = _prev_ctrl_vis
		p.controls.set_process_input(true)
	if _hud:
		_hud.visible = _prev_hud_vis
	if _layer:
		UiTheme.dismiss(_layer, ui, 0.22)
		_layer = null
		ui = null
	queue_free()


func _exit_tree() -> void:
	if _layer and is_instance_valid(_layer):
		_layer.queue_free()
		_layer = null


func on_jump(_p: KittenPlayer) -> void:
	pass


func on_cancel(_p: KittenPlayer) -> void:
	pass


func on_action(_p: KittenPlayer) -> void:
	pass

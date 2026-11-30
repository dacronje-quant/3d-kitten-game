class_name CatCreatorSpot
extends Interactable
## Hosts the full-screen Cat Creator (either on game startup or when opened
## from the Wardrobe). Pauses gameplay controls/HUD while keeping the live 3D
## Home Meadow and her kitten framed right on screen.

var startup := true
var ui: CatCreatorUI
## The glowing ring and sparkles under her kitten while the creator is open.
var _stage: CreatorStage

var _layer: CanvasLayer
var _hud: Control
var _prev_fur := 1
var _prev_hud_vis := true
var _prev_ctrl_vis := true


func _init() -> void:
	icon = Icon.MIRROR
	active_icon = Icon.MIRROR
	zone_radius = 0.1


func _ready() -> void:
	super()
	monitoring = false


func begin(p: KittenPlayer) -> void:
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

	var welcome := startup and Game.has_flag("created_cat")
	if p.camera:
		p.camera.showcase = true
		p.camera.showcase_distance = 3.0
		p.camera.showcase_h_offset = 0.0 if welcome else -0.82
		if startup and p.kitten:
			# Frame her face cleanly right on startup.
			p.camera.yaw = p.kitten.rotation.y + 0.35
			p.camera.pitch = -0.16
			p.camera.snap_to_target()
		if p.kitten:
			p.kitten.look_target = p.camera.camera

	_layer = CanvasLayer.new()
	_layer.layer = 6
	get_tree().current_scene.add_child(_layer)
	ui = CatCreatorUI.new()
	ui.player = p
	ui.startup = startup
	ui.welcome_mode = welcome
	_layer.add_child(ui)
	_stage = CreatorStage.new()
	_stage.name = "CreatorStage"
	get_tree().current_scene.add_child(_stage)
	_stage.global_position = p.global_position
	ui.on_big_change = _stage.poof
	ui.play_pressed.connect(func() -> void:
		if rider:
			rider.end_activity())
	ui.cancelled.connect(func() -> void:
		if rider:
			rider.end_activity())


func drive(p: KittenPlayer, _delta: float) -> void:
	if ui and p.kitten:
		p.kitten.anim = ui.preview_anim
		if p.camera:
			p.kitten.look_target = p.camera.camera
			p.camera.showcase_h_offset = 0.0 if ui.welcome_mode else -0.82


func finish(p: KittenPlayer) -> void:
	if p.kitten:
		p.kitten.fur_quality = _prev_fur
		p.kitten.look_target = null
	if p.camera:
		p.camera.showcase = false
		p.camera.showcase_distance = 3.8
		p.camera.showcase_h_offset = -0.75
		p.camera.recenter()
	if p.controls:
		p.controls.visible = _prev_ctrl_vis
		p.controls.set_process_input(true)
	if _hud:
		_hud.visible = _prev_hud_vis
	if _stage and is_instance_valid(_stage):
		_stage.vanish()
		_stage = null
	if _layer:
		UiTheme.dismiss(_layer, ui, 0.22)
		_layer = null
		ui = null
	queue_free()


func _exit_tree() -> void:
	if _layer and is_instance_valid(_layer):
		_layer.queue_free()
		_layer = null
	if _stage and is_instance_valid(_stage):
		_stage.queue_free()
		_stage = null


func on_jump(_p: KittenPlayer) -> void:
	pass


func on_cancel(p: KittenPlayer) -> void:
	if not startup:
		Sfx.play("click")
		p.end_activity()


func on_action(_p: KittenPlayer) -> void:
	pass

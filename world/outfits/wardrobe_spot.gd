@tool
class_name WardrobeSpot
extends Interactable
## Stand by the cottage wardrobe and tap the hanger to open the wardrobe
## screen. The camera turns to look at her while she tries things on.

var _ui: WardrobeUI
var _layer: CanvasLayer


func _init() -> void:
	icon = Icon.HANGER
	active_icon = Icon.HANGER
	zone_radius = 1.2
	prompt_height = 2.6


func begin(p: KittenPlayer) -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 5
	get_tree().current_scene.add_child(_layer)
	_ui = WardrobeUI.new()
	_layer.add_child(_ui)
	_ui.closed.connect(func() -> void:
		if rider:
			rider.end_activity())
	if p.controls:
		p.controls.block_rect = _ui.panel_rect()
	Sfx.play("click", global_position)


func drive(p: KittenPlayer, _delta: float) -> void:
	p.kitten.anim = Kitten.Anim.SIT
	# (The indoor camera keeps its framing: swinging round to her front would
	# push the camera through the cottage wall.)
	if p.controls and _ui:
		p.controls.block_rect = _ui.panel_rect()


func finish(p: KittenPlayer) -> void:
	if p.controls:
		p.controls.block_rect = Rect2()
	if _layer:
		_layer.queue_free()
		_layer = null
		_ui = null


func _exit_tree() -> void:
	if _layer and is_instance_valid(_layer):
		_layer.queue_free()
		_layer = null


func on_jump(p: KittenPlayer) -> void:
	p.end_activity()


func on_action(p: KittenPlayer) -> void:
	p.end_activity()

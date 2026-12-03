extends Control
## All the 3D menu props at once, live and as icons, to check them after a change:
##   godot --path . res://tools/stage_sheet.tscn -- --shot=sheet.png
##   (with --school: the Cat School classes and their how-to-play steps instead)

const PROPS := ["fish", "yarn", "star", "trophy", "crown", "medal1", "medal2", "medal3", "outfit:shark_fin_ocean", "outfit:jetpack_silver"]
const CLASSES := ["stop_go", "copy_teacher", "color_dash"]
var _seen := -1
var _school := false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_school = "--school" in OS.get_cmdline_user_args()
	if _school:
		for k in 3:
			var st := UiStage.make("class:" + CLASSES[k])
			st.position = Vector2(10 + k * 526, 10)
			st.size = Vector2(516, 400)
			add_child(st)
	var i := 0
	for c in ([] if _school else RaceDefs.COURSES + [{"id": "whisker_cup"}]):
		var st := UiStage.make("course:" + str(c.id))
		st.position = Vector2(10 + (i % 5) * 316, 10 + (i / 5) * 300)
		st.size = Vector2(306, 290)
		add_child(st)
		i += 1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			await get_tree().create_timer(9.0 if _school else 2.5).timeout
			get_viewport().get_texture().get_image().save_png(a.substr(7))
			get_tree().quit()


func _process(_d: float) -> void:
	if UiStage.version != _seen:
		_seen = UiStage.version
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.50, 0.72, 0.96))
	if _school:
		for k in 9:
			var pic := UiStage.shot("class:%s:%d" % [CLASSES[k / 3], k % 3])
			if pic:
				draw_texture_rect(pic, Rect2(10 + k * 174, 440, 170, 170), false)
		return
	for i in PROPS.size():
		var t := UiStage.shot(PROPS[i])
		if t:
			draw_texture_rect(t, Rect2(10 + i * 158, 640, 150, 150), false)
			draw_texture_rect(t, Rect2(10 + i * 158, 810, 48, 48), false)
	var k := 0
	for c in RaceDefs.COURSES:
		var t := UiStage.shot("course:" + str(c.id))
		if t:
			draw_texture_rect(t, Rect2(10 + k * 110, 880, 100, 100), false)
		k += 1

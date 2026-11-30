class_name EmoteWheel
extends Control
## Radial icon-only emote wheel (no reading required). Opens from the top-right
## smiley-star button or G key; tapping a petal plays the emote and closes.

signal emote_chosen(id: String)
signal closed

const WHEEL_R := 215.0
const PETAL_R := 52.0
const CLOSE_R := 46.0

## [id, title, color]
const EMOTES := [
	["sit", "Sit", Color(0.55, 0.78, 1.0)],
	["loaf", "Loaf", Color(1.0, 0.74, 0.52)],
	["stretch", "Stretch", Color(0.52, 0.86, 0.65)],
	["wave", "Wave", Color(1.0, 0.65, 0.78)],
	["roll", "Roll Over", Color(0.76, 0.64, 1.0)],
	["purr", "Purr", Color(1.0, 0.52, 0.66)],
	["follow", "Follow Me!", Color(0.45, 0.85, 0.88)],
	["dance", "Happy Dance", Color(1.0, 0.80, 0.32)],
	["trumpet", "Trumpet", Color(0.98, 0.68, 0.28)],
	["magic", "Magic Spell", Color(0.68, 0.48, 0.98)],
]

var _hover := -1


func _ready() -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_fit()
	get_viewport().size_changed.connect(_fit)


func _fit() -> void:
	position = Vector2.ZERO
	size = get_viewport().get_visible_rect().size
	queue_redraw()


static func is_unlocked(id: String) -> bool:
	match id:
		"dance":
			return Game.level >= 3 or Game.has_flag("emote_dance") or Game.has_flag("visited_fairy_ballet")
		"trumpet":
			return Game.level >= 5 or Game.has_flag("emote_trumpet")
		"magic":
			return Game.level >= 7 or Game.has_flag("outfit_wizard") or Game.has_flag("outfit_crown")
		_:
			return true


static func unlock_hint(id: String) -> String:
	match id:
		"dance":
			return "Lv 3"
		"trumpet":
			return "Lv 5"
		"magic":
			return "Lv 7"
		_:
			return ""


func _center() -> Vector2:
	return size * 0.5


func _petal_center(i: int) -> Vector2:
	var a := TAU * i / float(EMOTES.size()) - PI * 0.5
	return _center() + Vector2(cos(a), sin(a)) * WHEEL_R


func _gui_input(event: InputEvent) -> void:
	if (event is InputEventMouseButton or event is InputEventMouseMotion) and event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventMouseMotion:
		var idx := _hit_petal(event.position)
		if idx != _hover:
			_hover = idx
			queue_redraw()
		return
	var pos := Vector2.INF
	if event is InputEventScreenTouch and event.pressed:
		pos = event.position
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		pos = event.position
	if pos == Vector2.INF:
		return
	accept_event()
	if pos.distance_to(_center()) <= CLOSE_R * 1.15:
		Sfx.play("click")
		closed.emit()
		return
	var hit := _hit_petal(pos)
	if hit >= 0:
		var id: String = EMOTES[hit][0]
		if is_unlocked(id):
			emote_chosen.emit(id)
		else:
			Sfx.play("click", null, 0.7)
		return
	# Tapped outside the wheel: close.
	closed.emit()


func _hit_petal(p: Vector2) -> int:
	for i in EMOTES.size():
		if p.distance_to(_petal_center(i)) <= PETAL_R * 1.12:
			return i
	return -1


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.14, 0.1, 0.22, 0.32))
	var c := _center()
	draw_arc(c, WHEEL_R, 0, TAU, 64, Color(1, 1, 1, 0.28), 4.0, true)

	# Center close X.
	draw_circle(c, CLOSE_R, Color(1.0, 0.55, 0.6, 0.92))
	draw_arc(c, CLOSE_R, 0, TAU, 36, Color.WHITE, 4.0, true)
	draw_line(c + Vector2(-16, -16), c + Vector2(16, 16), Color.WHITE, 6.0, true)
	draw_line(c + Vector2(16, -16), c + Vector2(-16, 16), Color.WHITE, 6.0, true)

	var font := get_theme_default_font()
	for i in EMOTES.size():
		var id: String = EMOTES[i][0]
		var col: Color = EMOTES[i][2]
		var ok := is_unlocked(id)
		var pc := _petal_center(i)
		var r := PETAL_R * (1.1 if i == _hover and ok else 1.0)
		var bg := col if ok else Color(0.45, 0.42, 0.52, 0.72)
		draw_circle(pc, r, Color(bg.r, bg.g, bg.b, 0.92))
		draw_arc(pc, r, 0, TAU, 36, Color.WHITE if ok else Color(1, 1, 1, 0.45), 3.5, true)
		_draw_emote_icon(id, pc, 0.85 if ok else 0.75, Color.WHITE if ok else Color(1, 1, 1, 0.5))
		if not ok:
			draw_string(font, pc + Vector2(-34, 34), unlock_hint(id), HORIZONTAL_ALIGNMENT_CENTER, 68, 16, Color(1, 0.95, 0.7))

	if _hover >= 0:
		var lbl: String = EMOTES[_hover][1]
		if not is_unlocked(EMOTES[_hover][0]):
			lbl += " (" + unlock_hint(EMOTES[_hover][0]) + ")"
		draw_string(font, c + Vector2(-140, CLOSE_R + 36), lbl, HORIZONTAL_ALIGNMENT_CENTER, 280, 26, Color.WHITE)


func _draw_emote_icon(id: String, c: Vector2, s: float, col: Color) -> void:
	match id:
		"sit":
			draw_circle(c + Vector2(0, 10) * s, 18 * s, col)
			draw_circle(c + Vector2(0, -14) * s, 13 * s, col)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-12, -18) * s, c + Vector2(-10, -32) * s, c + Vector2(-2, -24) * s]), col)
			draw_colored_polygon(PackedVector2Array([c + Vector2(12, -18) * s, c + Vector2(10, -32) * s, c + Vector2(2, -24) * s]), col)
		"loaf":
			draw_rect(Rect2(c + Vector2(-24, -4) * s, Vector2(48, 24) * s), col)
			draw_circle(c + Vector2(-22, 8) * s, 12 * s, col)
			draw_circle(c + Vector2(22, 8) * s, 12 * s, col)
			draw_circle(c + Vector2(16, -8) * s, 12 * s, col)
		"stretch":
			draw_line(c + Vector2(-24, 14) * s, c + Vector2(-6, 10) * s, col, 8 * s, true)
			draw_line(c + Vector2(-6, 10) * s, c + Vector2(16, -12) * s, col, 10 * s, true)
			draw_line(c + Vector2(16, -12) * s, c + Vector2(20, 14) * s, col, 8 * s, true)
			draw_circle(c + Vector2(-14, 0) * s, 10 * s, col)
		"wave":
			draw_circle(c + Vector2(0, 8) * s, 16 * s, col)
			for k in 4:
				var a := lerpf(-2.4, -0.7, k / 3.0)
				draw_circle(c + Vector2(cos(a), sin(a)) * 24 * s + Vector2(0, 4) * s, 7 * s, col)
			draw_arc(c + Vector2(20, -18) * s, 10 * s, -1.2, 0.6, 8, col, 4 * s, true)
		"roll":
			draw_arc(c, 20 * s, 0.3, TAU - 0.5, 24, col, 6 * s, true)
			draw_colored_polygon(PackedVector2Array([c + Vector2(14, -14) * s, c + Vector2(28, -2) * s, c + Vector2(12, 4) * s]), col)
		"purr":
			draw_circle(c + Vector2(-10, -4) * s, 13 * s, col)
			draw_circle(c + Vector2(10, -4) * s, 13 * s, col)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-22, 1) * s, c + Vector2(22, 1) * s, c + Vector2(0, 24) * s]), col)
		"follow":
			for k in 3:
				var ox := (-18.0 + k * 18.0) * s
				var oy := (6.0 - k * 6.0) * s
				draw_circle(c + Vector2(ox, oy), (9.0 + k * 1.5) * s, col)
		"dance":
			draw_circle(c + Vector2(-12, 16) * s, 9 * s, col)
			draw_circle(c + Vector2(12, 10) * s, 9 * s, col)
			draw_line(c + Vector2(-4, 16) * s, c + Vector2(-4, -18) * s, col, 5 * s, true)
			draw_line(c + Vector2(20, 10) * s, c + Vector2(20, -24) * s, col, 5 * s, true)
			draw_line(c + Vector2(-4, -18) * s, c + Vector2(20, -24) * s, col, 7 * s, true)
		"trumpet":
			draw_rect(Rect2(c + Vector2(-26, -5) * s, Vector2(30, 10) * s), col)
			draw_colored_polygon(PackedVector2Array([c + Vector2(2, -5) * s, c + Vector2(26, -18) * s, c + Vector2(26, 18) * s, c + Vector2(2, 5) * s]), col)
		"magic":
			draw_line(c + Vector2(-22, 22) * s, c + Vector2(8, -8) * s, col, 7 * s, true)
			var pts := PackedVector2Array()
			for i in 10:
				var a := TAU * i / 10.0 - PI * 0.5
				pts.append(c + Vector2(12, -12) * s + Vector2(cos(a), sin(a)) * (16 * s if i % 2 == 0 else 7 * s))
			draw_colored_polygon(pts, col)

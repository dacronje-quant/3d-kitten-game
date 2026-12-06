class_name EmoteWheel
extends Control
## Radial Storybook Glass Emote Wheel with staggered spring-bloom open
## animation, glossy petals, and a crisp frosted center label pill.

signal emote_chosen(id: String)
signal closed

const WHEEL_R := 220.0
const PETAL_R := 54.0
const CLOSE_R := 46.0

const EMOTES := [
	["sit", "Sit", Color(0.42, 0.72, 1.0)],
	["loaf", "Loaf", Color(1.0, 0.68, 0.44)],
	["stretch", "Stretch", Color(0.38, 0.84, 0.58)],
	["wave", "Wave", Color(1.0, 0.56, 0.72)],
	["roll", "Roll Over", Color(0.72, 0.56, 1.0)],
	["purr", "Purr", Color(1.0, 0.44, 0.62)],
	["follow", "Follow Me!", Color(0.30, 0.82, 0.88)],
	["dance", "Happy Dance", Color(1.0, 0.78, 0.24)],
	["trumpet", "Trumpet", Color(0.98, 0.62, 0.24)],
	["magic", "Magic Spell", Color(0.64, 0.44, 0.98)],
]

## The emote a critter nearby is waiting for (CritterHints): its petal glows.
static var wanted := ""

var opened_via_hold := false
var _hover := -1
var _open_t := 0.0
var _held_t := 0.0
var _hover_scales: PackedFloat32Array = PackedFloat32Array()
var _bg: ColorRect


func _ready() -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_hover_scales.resize(EMOTES.size())
	_hover_scales.fill(1.0)
	_bg = UiTheme.backdrop(Color(0.78, 0.58, 1.0))
	_bg.show_behind_parent = true
	_bg.modulate.a = 0.0
	add_child(_bg)
	_fit()
	get_viewport().size_changed.connect(_fit)
	Game.input_mode_changed.connect(_on_input_mode_changed)


func _exit_tree() -> void:
	if is_inside_tree() and get_viewport() and get_viewport().size_changed.is_connected(_fit):
		get_viewport().size_changed.disconnect(_fit)
	if is_instance_valid(Game) and Game.input_mode_changed.is_connected(_on_input_mode_changed):
		Game.input_mode_changed.disconnect(_on_input_mode_changed)


func _on_input_mode_changed(_is_gamepad: bool) -> void:
	queue_redraw()


func _fit() -> void:
	position = Vector2.ZERO
	size = get_viewport().get_visible_rect().size
	queue_redraw()


## Its petal's colour.
static func color_of(id: String) -> Color:
	for e: Array in EMOTES:
		if e[0] == id:
			return e[2]
	return Color(0.64, 0.46, 1.0)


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


func _petal_center(i: int, radius := WHEEL_R) -> Vector2:
	var a := TAU * i / float(EMOTES.size()) - PI * 0.5
	return _center() + Vector2(cos(a), sin(a)) * radius


func _process(delta: float) -> void:
	var dirty := false
	_held_t += delta
	if _open_t < 1.0:
		_open_t = minf(1.0, _open_t + delta / 0.28)
		dirty = true
	var stick_l := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var stick_r := Vector2.ZERO
	if InputMap.has_action("cam_up") and InputMap.has_action("cam_down"):
		stick_r = Input.get_vector("cam_left", "cam_right", "cam_up", "cam_down")
	var sv := stick_l if stick_l.length_squared() >= stick_r.length_squared() else stick_r
	if sv.length() > 0.35:
		var ang := fposmod(atan2(sv.y, sv.x) + PI * 0.5, TAU)
		var idx := int(round(ang / (TAU / float(EMOTES.size())))) % EMOTES.size()
		if idx != _hover:
			_hover = idx
			Sfx.play("click", null, 1.35, -10.0)
			dirty = true
	if opened_via_hold and not Input.is_action_pressed("emote"):
		if _held_t >= 0.22:
			if _hover >= 0 and is_unlocked(EMOTES[_hover][0]):
				emote_chosen.emit(EMOTES[_hover][0])
			else:
				Sfx.play("click")
				closed.emit()
			return
		opened_via_hold = false
	var k := 1.0 - exp(-delta * 16.0)
	for i in EMOTES.size():
		var tgt := 1.14 if (i == _hover and is_unlocked(EMOTES[i][0])) else 1.0
		if absf(_hover_scales[i] - tgt) > 0.004:
			_hover_scales[i] = lerpf(_hover_scales[i], tgt, k)
			dirty = true
	if dirty or wanted != "":
		queue_redraw()


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_A:
				if _hover >= 0:
					var id: String = EMOTES[_hover][0]
					if is_unlocked(id):
						emote_chosen.emit(id)
					else:
						Sfx.play("click", null, 0.7)
				get_viewport().set_input_as_handled()
			JOY_BUTTON_B:
				Sfx.play("click")
				closed.emit()
				get_viewport().set_input_as_handled()
			JOY_BUTTON_LEFT_SHOULDER:
				if _held_t > 0.12:
					Sfx.play("click")
					closed.emit()
					get_viewport().set_input_as_handled()
			JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_DOWN:
				_hover = 0 if _hover < 0 else (_hover + 1) % EMOTES.size()
				Sfx.play("click", null, 1.35, -10.0)
				queue_redraw()
				get_viewport().set_input_as_handled()
			JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_UP:
				_hover = EMOTES.size() - 1 if _hover < 0 else (_hover - 1 + EMOTES.size()) % EMOTES.size()
				Sfx.play("click", null, 1.35, -10.0)
				queue_redraw()
				get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ESCAPE or (event.physical_keycode == KEY_G and _held_t > 0.12):
			Sfx.play("click")
			closed.emit()
			get_viewport().set_input_as_handled()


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
	closed.emit()


func _hit_petal(p: Vector2) -> int:
	for i in EMOTES.size():
		if p.distance_to(_petal_center(i)) <= PETAL_R * 1.14:
			return i
	return -1


func _draw() -> void:
	var fade := clampf(_open_t * 1.6, 0.0, 1.0)
	if _bg:
		_bg.modulate.a = fade
	var c := _center()

	# Soft frosted outer halo ring.
	var ring_k := UiTheme.ease_out_back(clampf(_open_t * 1.25, 0.0, 1.0))
	# A fat glossy ring the emotes are threaded on, like beads.
	for k in 3:
		var w: float = [30.0, 22.0, 6.0][k]
		var col: Color = [Color(0.30, 0.18, 0.58, 0.85), Color(0.62, 0.50, 0.98, 0.95), Color(1, 1, 1, 0.55)][k]
		draw_arc(c + Vector2(0, [7.0, 0.0, -6.0][k]), WHEEL_R * ring_k, 0, TAU, 96, Color(col, col.a * fade), w, true)

	# Center glossy close X.
	var close_r := CLOSE_R * ring_k
	UiTheme.draw_close(self, c, close_r)

	for i in EMOTES.size():
		var id: String = EMOTES[i][0]
		var col: Color = EMOTES[i][2]
		var ok := is_unlocked(id)
		var delay := float(i) * 0.025
		var local_t := clampf((_open_t - delay) / (1.0 - delay * 0.5), 0.0, 1.0)
		var pop := UiTheme.ease_out_back(local_t)
		if pop < 0.15:
			continue
		var pc := _petal_center(i, WHEEL_R * lerpf(0.35, 1.0, pop))
		var sc := _hover_scales[i] * maxf(0.01, pop)
		var r := PETAL_R * sc
		var bg := Color(col.r, col.g, col.b, 0.94) if ok else Color(0.42, 0.40, 0.50, 0.78)
		var rim := Color.WHITE if ok else Color(1, 1, 1, 0.48)
		var glow := 0.55 if (i == _hover and ok) else 0.0
		if id == wanted and ok:
			glow = maxf(glow, 0.6 + 0.35 * sin(Time.get_ticks_msec() * 0.006))
		UiTheme.draw_gloss_circle(self, pc, r, bg, rim, false, glow)
		var isz := (0.85 if ok else 0.72) * sc
		if not UiPuff.draw(self, "emote_" + id, pc + Vector2(0, -2.0 * sc), 74.0 * isz, 62.0, func(ci: CanvasItem, at: Vector2, s: float) -> void: draw_emote_icon(ci, id, at, s, Color.WHITE), 1.0 if ok else 0.6):
			draw_emote_icon(self, id, pc, isz, Color.WHITE if ok else Color(1, 1, 1, 0.55))
		if not ok:
			KidUi.draw_lock_hint(self, pc + Vector2(0, 36), 12.0, "star", unlock_hint(id).trim_prefix("Lv "))

	# Pointer indicator toward hovered petal in gamepad mode.
	if Game.gamepad_mode and _hover >= 0 and ring_k > 0.4:
		var dir := (_petal_center(_hover) - c).normalized()
		var tip := c + dir * (CLOSE_R * ring_k + 28.0)
		var base := c + dir * (CLOSE_R * ring_k + 8.0)
		var side := Vector2(-dir.y, dir.x) * 10.0
		draw_colored_polygon(PackedVector2Array([tip, base + side, base - side]), Color(1.0, 0.94, 0.62, 0.95 * fade))

	# Just the name of the one she's pointing at.
	var lbl: String = EMOTES[_hover][1] if _hover >= 0 else ""
	UiTheme.draw_puffy(self, c + Vector2(-400, -WHEEL_R - PETAL_R - 34.0), lbl, HORIZONTAL_ALIGNMENT_CENTER, 800, 38, Color(1.0, 0.94, 0.70, fade), Color(0.36, 0.18, 0.56), {"sticker": true})


static func draw_emote_icon(ci: CanvasItem, id: String, c: Vector2, s: float, col: Color) -> void:
	match id:
		"sit":
			ci.draw_circle(c + Vector2(0, 10) * s, 18 * s, col)
			ci.draw_circle(c + Vector2(0, -14) * s, 13 * s, col)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-12, -18) * s, c + Vector2(-10, -32) * s, c + Vector2(-2, -24) * s]), col)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(12, -18) * s, c + Vector2(10, -32) * s, c + Vector2(2, -24) * s]), col)
		"loaf":
			ci.draw_rect(Rect2(c + Vector2(-24, -4) * s, Vector2(48, 24) * s), col)
			ci.draw_circle(c + Vector2(-22, 8) * s, 12 * s, col)
			ci.draw_circle(c + Vector2(22, 8) * s, 12 * s, col)
			ci.draw_circle(c + Vector2(16, -8) * s, 12 * s, col)
		"stretch":
			ci.draw_line(c + Vector2(-24, 14) * s, c + Vector2(-6, 10) * s, col, 8 * s, true)
			ci.draw_line(c + Vector2(-6, 10) * s, c + Vector2(16, -12) * s, col, 10 * s, true)
			ci.draw_line(c + Vector2(16, -12) * s, c + Vector2(20, 14) * s, col, 8 * s, true)
			ci.draw_circle(c + Vector2(-14, 0) * s, 10 * s, col)
		"wave":
			ci.draw_circle(c + Vector2(0, 8) * s, 16 * s, col)
			for k in 4:
				var a := lerpf(-2.4, -0.7, k / 3.0)
				ci.draw_circle(c + Vector2(cos(a), sin(a)) * 24 * s + Vector2(0, 4) * s, 7 * s, col)
			ci.draw_arc(c + Vector2(20, -18) * s, 10 * s, -1.2, 0.6, 8, col, 4 * s, true)
		"roll":
			ci.draw_arc(c, 20 * s, 0.3, TAU - 0.5, 24, col, 6 * s, true)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(14, -14) * s, c + Vector2(28, -2) * s, c + Vector2(12, 4) * s]), col)
		"purr":
			ci.draw_circle(c + Vector2(-10, -4) * s, 13 * s, col)
			ci.draw_circle(c + Vector2(10, -4) * s, 13 * s, col)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-22, 1) * s, c + Vector2(22, 1) * s, c + Vector2(0, 24) * s]), col)
		"follow":
			for k in 3:
				var ox := (-18.0 + k * 18.0) * s
				var oy := (6.0 - k * 6.0) * s
				ci.draw_circle(c + Vector2(ox, oy), (9.0 + k * 1.5) * s, col)
		"dance":
			ci.draw_circle(c + Vector2(-12, 16) * s, 9 * s, col)
			ci.draw_circle(c + Vector2(12, 10) * s, 9 * s, col)
			ci.draw_line(c + Vector2(-4, 16) * s, c + Vector2(-4, -18) * s, col, 5 * s, true)
			ci.draw_line(c + Vector2(20, 10) * s, c + Vector2(20, -24) * s, col, 5 * s, true)
			ci.draw_line(c + Vector2(-4, -18) * s, c + Vector2(20, -24) * s, col, 7 * s, true)
		"trumpet":
			ci.draw_rect(Rect2(c + Vector2(-26, -5) * s, Vector2(30, 10) * s), col)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(2, -5) * s, c + Vector2(26, -18) * s, c + Vector2(26, 18) * s, c + Vector2(2, 5) * s]), col)
		"magic":
			ci.draw_line(c + Vector2(-22, 22) * s, c + Vector2(8, -8) * s, col, 7 * s, true)
			var pts := PackedVector2Array()
			for i in 10:
				var a := TAU * i / 10.0 - PI * 0.5
				pts.append(c + Vector2(12, -12) * s + Vector2(cos(a), sin(a)) * (16 * s if i % 2 == 0 else 7 * s))
			ci.draw_colored_polygon(pts, col)

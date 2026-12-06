class_name TouchControls
extends Control
## Tab S9 landscape touch layout (glossy Storybook Glass buttons, zero idle redraws):
##   left side    floating thumbstick that appears wherever the thumb lands
##   right side   drag to orbit camera, pinch to zoom, double-tap to recenter
##   bottom right big coral paw = Jump, sky cat face = Meow, gold pulsing Action
##                (with wings on the big one shows wings: hold it to fly up)
##   top right    quick-action dock: Settings, Emotes, Wardrobe, Map, Day/Night, Mute
##
## With a gamepad the stick and jump/meow/action buttons fade away, but the
## dock stays (on its own layer, with little pad-button badges) so day/night,
## wardrobe and friends are always one glance away.

enum Role { NONE, STICK, CAMERA, JUMP, MEOW, ACTION, MUTE, DAY_NIGHT, MAP, WARDROBE, EMOTE, SETTINGS, BOOK }

const STICK_RADIUS := 110.0
const JUMP_RADIUS := 92.0
const MEOW_RADIUS := 54.0
const ACTION_RADIUS := 72.0
const TOP_RADIUS := 36.0
const TOP_GAP := 18.0
const DOUBLE_TAP := 0.35
const I := Interactable.Icon

var move := Vector2.ZERO
var jump_held := false
var action_icon := -1:
	set(v):
		if v != action_icon:
			action_icon = v
			queue_redraw()
## She has wings on and may fly; she is flying; show her how it's done.
var wings := false:
	set(v):
		if v != wings:
			wings = v
			_wing_pop = 0.0
			queue_redraw()
var flying := false:
	set(v):
		if v != flying:
			flying = v
			queue_redraw()
var fly_hint := false
## The button a critter's picture bubble means (CritterHints): "meow", "emote" or "sky"
## (day and night) glows and bobs, so she can see which one to press. "" for none.
var nudge := "":
	set(v):
		if v != nudge:
			nudge = v
			queue_redraw()
			if _dock_layer:
				_dock_layer.queue_redraw()
var block_rect := Rect2()
var extra_block_rects: Array[Rect2] = []
var hide_dock := false:
	set(v):
		if v != hide_dock:
			hide_dock = v
			if _dock_layer:
				_dock_layer.visible = not v

var _touches: Dictionary = {}
var _look := Vector2.ZERO
var _zoom := 1.0
var _pinch_last := 0.0
var _meow := false
var _action := false
var _action_flash := 0.0
var _stick_center := Vector2.ZERO
var _use_mouse := true
var _wardrobe := false
var _emote := false
var _map := false
var _day_night := false
var _settings := false
var _book := false
var _recenter := false
var _rmb := false
var _last_cam_tap := -10.0

# Smooth press-squash springs (1.0 = resting, ~0.88 = pressed).
var _jump_s := 1.0
var _meow_s := 1.0
var _action_s := 1.0
var _redraws_this_frame := false
## The wings pop onto the button; how long she has left it alone; the showing hand.
var _wing_pop := 1.0
var _wing_idle := 0.0
var _hint_a := 0.0
var _hint_t := 0.0
# Action button pop: 0 = hidden, 1 = fully shown (springs in, shrinks away).
var _action_pop := 0.0
var _shown_icon := -1
# Top dock tap squash per button: MUTE, DAY_NIGHT, MAP, WARDROBE, EMOTE, SETTINGS, BOOK.
var _dock_press := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
const DOCK_ROLES := [Role.MUTE, Role.DAY_NIGHT, Role.MAP, Role.WARDROBE, Role.EMOTE, Role.SETTINGS, Role.BOOK]
# Touch controls fade out while a gamepad is in use (the dock stays).
var _pad_alpha := 1.0
# Canvas the draw helpers paint on: this control, or the dock layer.
var _ci: CanvasItem
# The top-right dock, drawn on a child so it ignores the gamepad fade.
var _dock_layer: Control
var _dock_state := -1
## Pad buttons shown under the dock icons in gamepad mode (index = DOCK_ROLES).
const DOCK_PAD_GLYPHS := ["", "left", "up", "down", "LB", "SEL", ""]
var _safe := Vector4.ZERO


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_use_mouse = true
	_ci = self
	_safe = UiTheme.safe_margins(get_viewport())
	get_viewport().size_changed.connect(_on_viewport_resized)
	_pad_alpha = 0.0 if Game.gamepad_mode else 1.0
	self_modulate.a = _pad_alpha
	_dock_layer = Control.new()
	_dock_layer.name = "Dock"
	_dock_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dock_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dock_layer, false, Node.INTERNAL_MODE_FRONT)
	_dock_layer.draw.connect(_draw_dock_layer)
	Game.input_mode_changed.connect(_on_input_mode_changed)
	Game.settings_changed.connect(_on_settings_changed)
	queue_redraw()


func _exit_tree() -> void:
	if is_inside_tree() and get_viewport() and get_viewport().size_changed.is_connected(_on_viewport_resized):
		get_viewport().size_changed.disconnect(_on_viewport_resized)
	if is_instance_valid(Game):
		if Game.input_mode_changed.is_connected(_on_input_mode_changed):
			Game.input_mode_changed.disconnect(_on_input_mode_changed)
		if Game.settings_changed.is_connected(_on_settings_changed):
			Game.settings_changed.disconnect(_on_settings_changed)


func _on_viewport_resized() -> void:
	_safe = UiTheme.safe_margins(get_viewport())
	queue_redraw()
	if _dock_layer:
		_dock_layer.queue_redraw()


func _on_input_mode_changed(is_gamepad: bool) -> void:
	if not is_gamepad:
		queue_redraw()
	if _dock_layer:
		_dock_layer.queue_redraw()


func _on_settings_changed() -> void:
	queue_redraw()


func _left_handed() -> bool:
	return bool(Game.get_setting("left_handed", false))


func jump_center() -> Vector2:
	if _left_handed():
		return Vector2(70.0 + JUMP_RADIUS + _safe.x, size.y - 70.0 - JUMP_RADIUS - _safe.w)
	return size - Vector2(70.0 + JUMP_RADIUS + _safe.z, 70.0 + JUMP_RADIUS + _safe.w)


func meow_center() -> Vector2:
	var dx := JUMP_RADIUS + MEOW_RADIUS + 30.0
	return jump_center() + Vector2(dx if _left_handed() else -dx, -JUMP_RADIUS * 0.35)


func action_center() -> Vector2:
	return jump_center() + Vector2(26.0 if _left_handed() else -26.0, -JUMP_RADIUS - ACTION_RADIUS - 34.0)


func mute_center() -> Vector2:
	return Vector2(size.x - 56.0 - _safe.z, 56.0 + _safe.y)


func day_night_center() -> Vector2:
	return mute_center() + Vector2(-(TOP_RADIUS * 2.0 + TOP_GAP), 0.0)


func map_center() -> Vector2:
	return day_night_center() + Vector2(-(TOP_RADIUS * 2.0 + TOP_GAP), 0.0)


## The Critter Book's button only joins the dock once she has found a critter.
func has_book() -> bool:
	return not Game.critters.is_empty()


func book_center() -> Vector2:
	return map_center() + Vector2(-(TOP_RADIUS * 2.0 + TOP_GAP), 0.0)


func wardrobe_center() -> Vector2:
	return (book_center() if has_book() else map_center()) + Vector2(-(TOP_RADIUS * 2.0 + TOP_GAP), 0.0)


## The book button jumps when a new critter lands in it.
func bump_book() -> void:
	_dock_press[6] = 1.0
	if _dock_layer:
		_dock_layer.queue_redraw()


func emote_center() -> Vector2:
	return wardrobe_center() + Vector2(-(TOP_RADIUS * 2.0 + TOP_GAP), 0.0)


func settings_center() -> Vector2:
	return emote_center() + Vector2(-(TOP_RADIUS * 2.0 + TOP_GAP), 0.0)


func consume_look() -> Vector2:
	var l := _look
	_look = Vector2.ZERO
	return l


func consume_zoom() -> float:
	var z := _zoom
	_zoom = 1.0
	return z


func consume_wardrobe() -> bool:
	var w := _wardrobe
	_wardrobe = false
	return w


func consume_emote() -> bool:
	var e := _emote
	_emote = false
	return e


func consume_map() -> bool:
	var m := _map
	_map = false
	return m


func consume_day_night() -> bool:
	var d := _day_night
	_day_night = false
	return d


func consume_settings() -> bool:
	var s := _settings
	_settings = false
	return s


func consume_book() -> bool:
	var b := _book
	_book = false
	return b


func consume_recenter() -> bool:
	var r := _recenter
	_recenter = false
	return r


func consume_action() -> bool:
	var a := _action
	_action = false
	return a


func consume_meow() -> bool:
	var m := _meow
	_meow = false
	return m


func _needs_redraw() -> bool:
	if _pad_alpha <= 0.001:
		return false
	if action_icon >= 0 or _action_flash > 0.005 or _action_pop > 0.001:
		return true
	if _wing_pop < 1.0 or _hint_a > 0.0 or (wings and (flying or jump_held)) or nudge == "meow":
		return true
	var j_tgt := 0.89 if jump_held else 1.0
	var m_tgt := 0.88 if _count_role(Role.MEOW) > 0 else 1.0
	var a_tgt := 0.88 if _count_role(Role.ACTION) > 0 else 1.0
	return absf(_jump_s - j_tgt) > 0.004 or absf(_meow_s - m_tgt) > 0.004 or absf(_action_s - a_tgt) > 0.004


func _is_blocked(p: Vector2) -> bool:
	if block_rect.has_area() and block_rect.has_point(p):
		return true
	for r in extra_block_rects:
		if r.has_area() and r.has_point(p):
			return true
	return false


func _role_at(p: Vector2) -> Role:
	if _is_blocked(p):
		return Role.NONE
	if action_icon >= 0 and p.distance_to(action_center()) < ACTION_RADIUS * 1.2:
		return Role.ACTION
	if not hide_dock:
		if p.distance_to(mute_center()) < TOP_RADIUS * 1.35:
			return Role.MUTE
		if p.distance_to(day_night_center()) < TOP_RADIUS * 1.3:
			return Role.DAY_NIGHT
		if p.distance_to(map_center()) < TOP_RADIUS * 1.3:
			return Role.MAP
		if has_book() and p.distance_to(book_center()) < TOP_RADIUS * 1.3:
			return Role.BOOK
		if p.distance_to(wardrobe_center()) < TOP_RADIUS * 1.3:
			return Role.WARDROBE
		if p.distance_to(emote_center()) < TOP_RADIUS * 1.3:
			return Role.EMOTE
		if p.distance_to(settings_center()) < TOP_RADIUS * 1.3:
			return Role.SETTINGS
	if p.distance_to(jump_center()) < JUMP_RADIUS * 1.25:
		return Role.JUMP
	if p.distance_to(meow_center()) < MEOW_RADIUS * 1.3:
		return Role.MEOW
	if _left_handed():
		if p.x > size.x * 0.55:
			return Role.STICK
	elif p.x < size.x * 0.45:
		return Role.STICK
	return Role.CAMERA


func _input(event: InputEvent) -> void:
	if (event is InputEventMouseButton or event is InputEventMouseMotion) and event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventScreenTouch:
		_touch(event.index, event.position, event.pressed)
	elif event is InputEventScreenDrag:
		_drag(event.index, event.position, event.relative)
	elif _use_mouse and event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_touch(100, event.position, event.pressed)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_rmb = event.pressed
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			if not _is_blocked(event.position):
				_zoom *= 0.9
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			if not _is_blocked(event.position):
				_zoom *= 1.1
	elif _use_mouse and event is InputEventMouseMotion and _rmb:
		if not _is_blocked(event.position):
			_look += event.relative
	elif _use_mouse and event is InputEventMouseMotion and _touches.has(100):
		_drag(100, event.position, event.relative)


func _touch(index: int, pos: Vector2, pressed: bool) -> void:
	if pressed:
		var role := _role_at(pos)
		_touches[index] = {"role": role, "start": pos, "pos": pos}
		var dock_i := DOCK_ROLES.find(role)
		if dock_i >= 0:
			_dock_press[dock_i] = 1.0
			_dock_layer.queue_redraw()
		match role:
			Role.STICK:
				_stick_center = pos
			Role.JUMP:
				jump_held = true
			Role.MEOW:
				_meow = true
			Role.ACTION:
				_action = true
				_action_flash = 1.0
			Role.MUTE:
				Sfx.toggle_mute()
			Role.DAY_NIGHT:
				_day_night = true
			Role.MAP:
				_map = true
			Role.WARDROBE:
				_wardrobe = true
			Role.EMOTE:
				_emote = true
			Role.SETTINGS:
				_settings = true
			Role.BOOK:
				_book = true
	else:
		if _touches.has(index):
			var role: Role = _touches[index].role
			var t: Dictionary = _touches[index]
			if role == Role.CAMERA and (t.pos as Vector2).distance_to(t.start) < 24.0:
				var now := Time.get_ticks_msec() * 0.001
				if now - _last_cam_tap < DOUBLE_TAP:
					_recenter = true
					_last_cam_tap = -10.0
				else:
					_last_cam_tap = now
			if role == Role.STICK and _count_role(Role.STICK) <= 1:
				move = Vector2.ZERO
			elif role == Role.JUMP:
				jump_held = _count_role(Role.JUMP) > 1
		_touches.erase(index)
		_pinch_last = 0.0
	queue_redraw()


func _drag(index: int, pos: Vector2, rel: Vector2) -> void:
	if not _touches.has(index):
		return
	var t: Dictionary = _touches[index]
	t.pos = pos
	match t.role:
		Role.STICK:
			var d := pos - _stick_center
			if d.length() > STICK_RADIUS:
				_stick_center += d - d.normalized() * STICK_RADIUS
				d = pos - _stick_center
			move = d / STICK_RADIUS
			if move.length() < 0.12:
				move = Vector2.ZERO
			queue_redraw()
		Role.CAMERA:
			var cams := _positions(Role.CAMERA)
			if cams.size() >= 2:
				var dist := cams[0].distance_to(cams[1])
				if _pinch_last > 0.0:
					_zoom *= _pinch_last / maxf(dist, 1.0)
				_pinch_last = dist
			else:
				_look += rel


func _count_role(role: Role) -> int:
	var n := 0
	for t in _touches.values():
		if t.role == role:
			n += 1
	return n


func _positions(role: Role) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for t in _touches.values():
		if t.role == role:
			out.append(t.pos)
	return out


# ---------------------------------------------------------------------------
# Drawing (event-driven: 0 redraws per frame when idle!)
# ---------------------------------------------------------------------------

func _process(delta: float) -> void:
	_redraws_this_frame = false
	var alpha_tgt := 0.0 if Game.gamepad_mode else 1.0
	if absf(_pad_alpha - alpha_tgt) > 0.005:
		_pad_alpha = move_toward(_pad_alpha, alpha_tgt, delta * 5.0)
		if absf(_pad_alpha - alpha_tgt) <= 0.005:
			_pad_alpha = alpha_tgt
		self_modulate.a = _pad_alpha
	var j_tgt := 0.89 if jump_held else 1.0
	var m_tgt := 0.88 if _count_role(Role.MEOW) > 0 else 1.0
	var a_tgt := 0.88 if _count_role(Role.ACTION) > 0 else 1.0
	var k := 1.0 - exp(-delta * 18.0)
	var dirty := _needs_redraw()
	_action_flash = maxf(0.0, _action_flash - delta * 4.0)
	_jump_s = lerpf(_jump_s, j_tgt, k)
	_meow_s = lerpf(_meow_s, m_tgt, k)
	_action_s = lerpf(_action_s, a_tgt, k)
	_wing_pop = minf(1.0, _wing_pop + delta / 0.35)
	_wing_idle = 0.0 if jump_held or not wings else _wing_idle + delta
	_hint_t += delta
	var show_me := fly_hint and wings and _wing_idle > (2.2 if flying else 0.8) and _touch_free()
	if show_me and _hint_a <= 0.0:
		_hint_t = 0.0
	_hint_a = move_toward(_hint_a, 1.0 if show_me else 0.0, delta * 4.0)
	if action_icon >= 0:
		_shown_icon = action_icon
		_action_pop = minf(1.0, _action_pop + delta / 0.26)
	else:
		_action_pop = maxf(0.0, _action_pop - delta / 0.14)
	var dock_anim := nudge == "emote" or nudge == "sky"
	for i in _dock_press.size():
		dock_anim = dock_anim or _dock_press[i] > 0.0
		_dock_press[i] = maxf(0.0, _dock_press[i] - delta * 5.0)
	# The dock only redraws while a button springs back or its state changes.
	var st := int(Game.flags.get("time_phase", 2 if Game.has_flag("night") else 0)) | (int(Game.has_flag("muted")) << 2) | (int(Game.gamepad_mode) << 3) | (Game.critters.size() << 4)
	if dock_anim or st != _dock_state:
		_dock_state = st
		_dock_layer.queue_redraw()
	if dirty:
		_redraws_this_frame = true
		queue_redraw()


func _draw() -> void:
	_ci = self
	var white := Color(1, 1, 1, 0.90)
	# Floating left thumbstick.
	if _count_role(Role.STICK) > 0:
		_draw_stick_well(_stick_center, STICK_RADIUS, 1.0)
		var knob := _stick_center + move * STICK_RADIUS
		UiTheme.draw_gloss_circle(_ci, knob, 48.0, Color(0.72, 0.60, 1.0, 0.94), white, false)
		_paw_icon(knob + Vector2(0, 1), 56.0, 0.9)
	else:
		var hint := Vector2(size.x - 188.0 - _safe.z, size.y - 188.0 - _safe.w) if _left_handed() else Vector2(188.0 + _safe.x, size.y - 188.0 - _safe.w)
		_draw_stick_well(hint, STICK_RADIUS * 0.70, 0.55)
		UiTheme.draw_gloss_circle(_ci, hint, 32.0, Color(0.80, 0.72, 1.0, 0.50), Color(1, 1, 1, 0.55))

	# Bottom-right Jump (blush coral), Meow (sky blue), and Action (sunny gold).
	var jc := jump_center()
	var jr := JUMP_RADIUS * _jump_s
	if wings:
		_draw_fly_button(jc, jr)
	else:
		UiTheme.draw_gloss_circle(_ci, jc, jr, Color(0.98, 0.46, 0.58, 0.96 if jump_held else 0.90), white, jump_held)
		_paw_icon(jc + Vector2(0, 3), 118.0 * _jump_s)

	var mc := meow_center()
	var mk := _meow_s * (1.0 + 0.08 * _nudged("meow"))
	var mr := MEOW_RADIUS * mk
	_nudge_ripple("meow", mc, mr)
	UiTheme.draw_gloss_circle(_ci, mc, mr, Color(0.34, 0.68, 0.99, 0.90), white, _meow_s < 0.95, _nudge_glow("meow"))
	_icon3d("cat", mc + Vector2(0, -1), 68.0 * mk, 52.0, func(at: Vector2, s: float) -> void: _draw_cat_face(at + Vector2(0, 2) * s, s), func() -> void: _draw_cat_face(mc, mk))

	if _action_pop > 0.001 and _shown_icon >= 0:
		var ac := action_center()
		var t := Time.get_ticks_msec() * 0.001
		var pulse := 1.0 + 0.04 * sin(t * 5.0) - 0.07 * _action_flash
		# Springs in with a little overshoot, shrinks away quickly.
		var pop := UiTheme.ease_out_back(_action_pop) if action_icon >= 0 else _action_pop * _action_pop
		var ar := ACTION_RADIUS * _action_s * pulse * pop
		if ar > 2.0:
			UiTheme.draw_gloss_circle(_ci, ac, ar, Color(1.0, 0.76, 0.24, 0.88), white, _action_s < 0.95, (0.65 + 0.3 * sin(t * 5.0)) * _action_pop)
			var ic := _shown_icon
			if ic == I.TROPHY and UiStage.shot("trophy"):
				var side := 104.0 * ar / 72.0
				_ci.draw_texture_rect(UiStage.shot("trophy"), Rect2(ac - Vector2(side, side) * 0.5 + Vector2(0, side * 0.04), Vector2(side, side)), false, Color(0.10, 0.05, 0.22, 0.30))
				_ci.draw_texture_rect(UiStage.shot("trophy"), Rect2(ac - Vector2(side, side) * 0.5, Vector2(side, side)), false)
			else:
				_icon3d("act%d" % ic, ac, 92.0 * ar / 72.0, 84.0, func(at: Vector2, s: float) -> void: draw_icon(ic, at, s), func() -> void:
					if ar > 14.0:  # (while it springs in: too small to see, and too small for Godot to fill)
						draw_icon(ic, ac, ar / 72.0))



## Nothing on top of the buttons (a menu, a card).
func _touch_free() -> bool:
	return not _is_blocked(jump_center())


## The big button with wings on: a pair of wings and an arrow up. Held, rings of light go
## up from it. Until she has the hang of it, a hand shows her: press, and keep pressing.
func _draw_fly_button(jc: Vector2, jr: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	var white := Color(1, 1, 1, 0.92)
	var pop := UiTheme.ease_out_back(_wing_pop)
	var press := 0.0
	if _hint_a > 0.0:
		# Down for a good while, up for a moment.
		var k := fmod(_hint_t, 2.6) / 2.6
		press = smoothstep(0.10, 0.18, k) * (1.0 - smoothstep(0.78, 0.86, k)) * _hint_a
	var down := jump_held or press > 0.5
	var r := jr * lerpf(0.8, 1.0, pop) * (1.0 - 0.08 * press)
	if jump_held or press > 0.0:
		var a := 1.0 if jump_held else press
		for n in 3:
			var k := fmod(t * 0.9 + n / 3.0, 1.0)
			_ci.draw_arc(jc, r * (1.02 + k * 0.42), 0.0, TAU, 48, Color(1.0, 0.94, 1.0, 0.65 * (1.0 - k) * a), 7.0 * (1.0 - k) + 1.5, true)
	var fill := Color(0.62, 0.52, 1.0, 0.94)
	if flying:
		fill = fill.lerp(Color(1.0, 0.56, 0.86, 0.96), 0.55 + 0.45 * sin(t * 2.4))
	UiTheme.draw_gloss_circle(_ci, jc, r, fill, white, down)
	# The wings beat while she is up in the air.
	var side := 132.0 * r / JUMP_RADIUS
	var beat := (1.0 + 0.06 * sin(t * (15.0 if jump_held else 6.0))) if flying else 1.0
	_icon3d("fly_wings", jc + Vector2(0, 2), side * beat, 106.0, func(at: Vector2, s: float) -> void: _draw_wings(at, s), func() -> void: _draw_wings(jc, side / 106.0))
	var rise := 5.0 * sin(t * 6.0) if (flying or _hint_a > 0.0) else 0.0
	_icon3d("fly_up", jc + Vector2(0, -2 - rise), 74.0 * r / JUMP_RADIUS, 60.0, func(at: Vector2, s: float) -> void: _draw_up(at, s), func() -> void: _draw_up(jc, r / JUMP_RADIUS))
	if _hint_a > 0.0:
		var hand := jc + Vector2(30, 46).lerp(Vector2(12, 22), press)
		_icon3d("fly_hand", hand + Vector2(44, 50), 150.0 * lerpf(1.06, 0.96, press), 120.0, func(at: Vector2, s: float) -> void: _draw_hand(at, s), func() -> void: _draw_hand(hand + Vector2(44, 50), 1.2), _hint_a)


## A pair of fairy wings, seen from behind.
func _draw_wings(c: Vector2, s: float) -> void:
	for sx: float in [-1.0, 1.0]:
		var top := Color(1.0, 0.97, 1.0)
		var low := Color(1.0, 0.86, 0.97)
		_ci.draw_colored_polygon(_petal(c + Vector2(sx * 5, 16) * s, Vector2(sx * 0.78, 0.62), 34.0 * s, 13.0 * s), low)
		_ci.draw_colored_polygon(_petal(c + Vector2(sx * 5, 8) * s, Vector2(sx * 0.86, -0.50), 52.0 * s, 18.0 * s), top)


## A leaf-shaped blob from `from` towards `dir`.
func _petal(from: Vector2, dir: Vector2, length: float, half: float) -> PackedVector2Array:
	var d := dir.normalized()
	var n := Vector2(-d.y, d.x)
	var pts := PackedVector2Array()
	for k in 25:
		var u := float(k) / 24.0
		var a := u * TAU
		var along := 0.5 - 0.5 * cos(a)
		pts.append(from + d * along * length + n * sin(a) * half * lerpf(0.75, 1.2, along))
	return pts


## A fat arrow up.
func _draw_up(c: Vector2, s: float) -> void:
	var pink := Color(1.0, 0.42, 0.66)
	_ci.draw_polyline(PackedVector2Array([c + Vector2(-17, 1) * s, c + Vector2(0, -17) * s, c + Vector2(17, 1) * s]), pink, 11.0 * s, true)
	for p: Vector2 in [Vector2(-17, 1), Vector2(0, -17), Vector2(17, 1), Vector2(0, 18)]:
		_ci.draw_circle(c + p * s, 5.5 * s, pink)
	_ci.draw_line(c + Vector2(0, -14) * s, c + Vector2(0, 18) * s, pink, 11.0 * s, true)


## A hand with its finger out; the finger tip is at (-44, -50).
func _draw_hand(c: Vector2, s: float) -> void:
	var w := Color(1.0, 1.0, 1.0)
	var tip := c + Vector2(-34, -40) * s
	_ci.draw_line(tip, c + Vector2(2, 6) * s, w, 21.0 * s, true)
	_ci.draw_circle(tip, 10.5 * s, w)
	_ci.draw_circle(c + Vector2(14, 18) * s, 27.0 * s, w)
	for k in 3:
		_ci.draw_circle(c + Vector2(13.0 + k * 11.0, -12.0 + k * 11.0) * s, 11.0 * s, w)
	_ci.draw_line(c + Vector2(-14, 24) * s, c + Vector2(6, 22) * s, w, 16.0 * s, true)
	_ci.draw_circle(c + Vector2(-14, 24) * s, 8.0 * s, w)


## One of the flat icons below, puffed up (see UiPuff). `art` draws it at a
## position and scale; `flat` is the fallback until its picture is ready.
func _icon3d(key: String, c: Vector2, side: float, design: float, art: Callable, flat: Callable, alpha := 1.0) -> void:
	var wrapped := func(ci: CanvasItem, at: Vector2, s: float) -> void:
		var keep := _ci
		_ci = ci
		art.call(at, s)
		_ci = keep
	if not UiPuff.draw(_ci, key, c, side, design, wrapped, alpha):
		flat.call()


## The same for icons drawn without a scale of their own (`k` times their dock size).
func _dock_icon(key: String, c: Vector2, art: Callable, k := 1.0) -> void:
	var at_scale := func(at: Vector2, s: float) -> void:
		_ci.draw_set_transform(at, 0.0, Vector2.ONE * s)
		art.call(Vector2.ZERO)
		_ci.draw_set_transform(Vector2.ZERO)
	_icon3d("dock_" + key, c, 46.0 * k, 44.0, at_scale, func() -> void: at_scale.call(c, k))


## 0..1, bobbing, while `key` is the button to press (see nudge); else 0.
func _nudged(key: String) -> float:
	if nudge != key:
		return 0.0
	return 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006)


func _nudge_glow(key: String) -> float:
	return 0.0 if nudge != key else 0.45 + 0.5 * _nudged(key)


## Rings spreading out from the button to press (see nudge).
func _nudge_ripple(key: String, c: Vector2, r: float) -> void:
	if nudge != key:
		return
	var t := Time.get_ticks_msec() * 0.001
	for n in 2:
		var k := fmod(t * 0.8 + n * 0.5, 1.0)
		_ci.draw_arc(c, r * (1.05 + k * 0.6), 0.0, TAU, 40, Color(1.0, 0.94, 0.6, 0.8 * (1.0 - k)), 6.0 * (1.0 - k) + 1.5, true)


## One of the buttons as a picture on another canvas, `r` its radius there: the
## critters' picture bubbles show which button to press (CritterHints).
## `what`: "meow", "jump", "emote", "sky0".."sky2" (day, sunset, night) or
## "act<N>" (the gold action button with Interactable icon N).
func draw_button_picture(ci: CanvasItem, what: String, c: Vector2, r: float) -> void:
	var keep := _ci
	_ci = ci
	var white := Color(1, 1, 1, 0.92)
	if what == "meow":
		var k := r / MEOW_RADIUS
		UiTheme.draw_gloss_circle(_ci, c, r, Color(0.34, 0.68, 0.99, 0.96), white)
		_icon3d("cat", c + Vector2(0, -1) * k, 68.0 * k, 52.0, func(at: Vector2, s: float) -> void: _draw_cat_face(at + Vector2(0, 2) * s, s), func() -> void: _draw_cat_face(c, k))
	elif what == "jump":
		UiTheme.draw_gloss_circle(_ci, c, r, Color(0.98, 0.46, 0.58, 0.96), white)
		_paw_icon(c + Vector2(0, 3) * r / JUMP_RADIUS, 118.0 * r / JUMP_RADIUS)
	elif what == "emote":
		UiTheme.draw_gloss_circle(_ci, c, r, Color(0.64, 0.46, 1.0), Color.WHITE)
		_dock_icon("emote", c, func(p: Vector2) -> void: _draw_emote_face(p), r / TOP_RADIUS)
	elif what.begins_with("sky"):
		var phase := what.substr(3).to_int()
		var fill: Color = [Color(1.0, 0.76, 0.28, 0.96), Color(0.98, 0.50, 0.36, 0.96), Color(0.32, 0.34, 0.72, 0.96)][clampi(phase, 0, 2)]
		UiTheme.draw_gloss_circle(_ci, c, r, fill, Color.WHITE)
		_dock_icon("sky%d" % phase, c, func(p: Vector2) -> void: _draw_day_night(p, phase), r / TOP_RADIUS)
	elif what.begins_with("act"):
		var ic := what.substr(3).to_int()
		UiTheme.draw_gloss_circle(_ci, c, r, Color(1.0, 0.76, 0.24, 0.96), white)
		_icon3d("act%d" % ic, c, 92.0 * r / ACTION_RADIUS, 84.0, func(at: Vector2, s: float) -> void: draw_icon(ic, at, s), func() -> void: draw_icon(ic, c, r / ACTION_RADIUS))
	_ci = keep


## The little hand that shows where to tap, on another canvas: its fingertip comes down
## on `tip` as `press` goes from 0 to 1.
func draw_tap_hand(ci: CanvasItem, tip: Vector2, side: float, press: float, alpha := 1.0) -> void:
	var keep := _ci
	_ci = ci
	var s := side / 120.0
	var at := tip + Vector2(34, 40) * s + Vector2(14, 16) * s * (1.0 - press)
	_icon3d("fly_hand", at, side * lerpf(1.04, 0.97, press), 120.0, func(p: Vector2, k: float) -> void: _draw_hand(p, k), func() -> void: _draw_hand(at, s), alpha)
	_ci = keep


func _paw_icon(c: Vector2, side: float, alpha := 1.0) -> void:
	_icon3d("paw", c, side, 106.0, func(at: Vector2, s: float) -> void: _draw_paw(at + Vector2(0, -2) * s, s), func() -> void: _draw_paw(c, side / 106.0), alpha)


## The dished ring the thumb knob slides in.
func _draw_stick_well(c: Vector2, r: float, a: float) -> void:
	_ci.draw_circle(c, r, Color(0.16, 0.10, 0.32, 0.30 * a), true, -1.0, true)
	_ci.draw_arc(c, r - 5.0, PI * 1.05, PI * 1.95, 32, Color(0.06, 0.02, 0.18, 0.30 * a), 9.0, true)
	_ci.draw_arc(c, r - 5.0, PI * 0.05, PI * 0.95, 32, Color(1, 1, 1, 0.20 * a), 7.0, true)
	_ci.draw_arc(c, r, 0, TAU, 56, Color(1, 1, 1, 0.80 * a), 4.0, true)
	for k in 4:
		var d := Vector2.RIGHT.rotated(PI * 0.5 * k)
		var tip := c + d * (r - 14.0)
		var side := Vector2(-d.y, d.x) * 8.0
		_ci.draw_colored_polygon(PackedVector2Array([tip, tip - d * 10.0 + side, tip - d * 10.0 - side]), Color(1, 1, 1, 0.55 * a))


func _draw_dock_layer() -> void:
	_ci = _dock_layer
	_draw_dock()
	_ci = self


## Top-right Quick-Action Dock (glass backing pill + 6 glossy icons).
func _draw_dock() -> void:
	var dock_l := settings_center().x - TOP_RADIUS - 14.0
	var dock_r := mute_center().x + TOP_RADIUS + 14.0
	var dock_rect := Rect2(Vector2(dock_l, 12.0 + _safe.y), Vector2(dock_r - dock_l, TOP_RADIUS * 2.0 + 16.0))
	UiTheme.draw_story_rect(_ci, dock_rect, Color(0.24, 0.16, 0.46, 0.80), Color(0.86, 0.80, 1.0), 44, 7.0, {"border_w": 4, "shadow": 12, "sheen": 0.20, "lip": Color(0.34, 0.24, 0.62, 0.95)})

	var sc := settings_center()
	UiTheme.draw_gloss_circle(_ci, sc, _dock_r(5), Color(0.26, 0.74, 0.72), Color.WHITE, _dock_press[5] > 0.5)
	_dock_icon("gear", sc, func(p: Vector2) -> void: _draw_gear(p))

	var muted := Game.has_flag("muted")
	var uc := mute_center()
	UiTheme.draw_gloss_circle(_ci, uc, _dock_r(0), Color(0.48, 0.50, 0.70), Color.WHITE, _dock_press[0] > 0.5)
	_dock_icon("mute%d" % int(muted), uc, func(p: Vector2) -> void: _draw_speaker(p, muted))

	var time_phase := int(Game.flags.get("time_phase", 2 if Game.has_flag("night") else 0))
	var dc := day_night_center()
	var dn_fill := Color(1.0, 0.76, 0.28, 0.88)
	if time_phase == 1:
		dn_fill = Color(0.98, 0.50, 0.36, 0.90)
	elif time_phase == 2:
		dn_fill = Color(0.32, 0.34, 0.72, 0.88)
	_nudge_ripple("sky", dc, _dock_r(1))
	UiTheme.draw_gloss_circle(_ci, dc, _dock_r(1) * (1.0 + 0.1 * _nudged("sky")), dn_fill, Color.WHITE, _dock_press[1] > 0.5, _nudge_glow("sky"))
	_dock_icon("sky%d" % time_phase, dc, func(p: Vector2) -> void: _draw_day_night(p, time_phase), 1.0 + 0.1 * _nudged("sky"))

	var mapc := map_center()
	UiTheme.draw_gloss_circle(_ci, mapc, _dock_r(2), Color(0.20, 0.70, 0.98), Color.WHITE, _dock_press[2] > 0.5)
	_dock_icon("compass", mapc, func(p: Vector2) -> void: _draw_compass(p))

	if has_book():
		var bc := book_center()
		UiTheme.draw_gloss_circle(_ci, bc, _dock_r(6), Color(0.96, 0.58, 0.30), Color.WHITE, _dock_press[6] > 0.5)
		_dock_icon("book", bc, func(p: Vector2) -> void: _draw_book(p))
		# How many she has found, on a little round badge.
		var n := str(Game.critters.size())
		var bb := bc + Vector2(TOP_RADIUS * 0.66, -TOP_RADIUS * 0.62)
		var br := 15.0 if n.length() < 3 else 17.0
		UiTheme.draw_gloss_circle(_ci, bb, br, UiTheme.CORAL, Color.WHITE, false, 0.0, 2.0)
		var fs := 17 if n.length() < 3 else 14
		_ci.draw_string(UiTheme.font_bold(), bb + Vector2(-br, fs * 0.36), n, HORIZONTAL_ALIGNMENT_CENTER, br * 2.0, fs, Color.WHITE)

	var wc := wardrobe_center()
	UiTheme.draw_gloss_circle(_ci, wc, _dock_r(3), Color(1.0, 0.50, 0.70), Color.WHITE, _dock_press[3] > 0.5)
	_icon3d("act%d" % I.HANGER, wc + Vector2(0, 1), 50.0, 84.0, func(at: Vector2, s: float) -> void: draw_icon(I.HANGER, at, s), func() -> void: draw_icon(I.HANGER, wc + Vector2(0, 3), 0.56))

	var ec := emote_center()
	_nudge_ripple("emote", ec, _dock_r(4))
	UiTheme.draw_gloss_circle(_ci, ec, _dock_r(4) * (1.0 + 0.1 * _nudged("emote")), Color(0.64, 0.46, 1.0), Color.WHITE, _dock_press[4] > 0.5, _nudge_glow("emote"))
	_dock_icon("emote", ec, func(p: Vector2) -> void: _draw_emote_face(p), 1.0 + 0.1 * _nudged("emote"))
	if Game.gamepad_mode:
		var centers := [mute_center(), day_night_center(), map_center(), wardrobe_center(), emote_center(), settings_center(), book_center()]
		for i in DOCK_PAD_GLYPHS.size():
			if DOCK_PAD_GLYPHS[i] != "":
				UiTheme.draw_pad_badge(_ci, (centers[i] as Vector2) + Vector2(TOP_RADIUS * 0.64, TOP_RADIUS * 0.62), DOCK_PAD_GLYPHS[i], 15.0)


## Dock button radius: dips on tap and springs back.
## Where the row of buttons in the top right corner begins (full width if it's off).
func dock_left() -> float:
	if hide_dock:
		return size.x
	return settings_center().x - TOP_RADIUS - 16.0


func _dock_r(i: int) -> float:
	var f := _dock_press[i]
	return TOP_RADIUS * (1.0 - 0.14 * sin(f * PI) * f)


func _draw_paw(c: Vector2, s: float) -> void:
	var w := Color(1, 1, 1, 0.96)
	_ci.draw_circle(c + Vector2(0, 14) * s, 26.0 * s, w)
	for i in 4:
		var a := lerpf(-2.45, -0.69, float(i) / 3.0)
		var r := 40.0 if i == 0 or i == 3 else 44.0
		_ci.draw_circle(c + Vector2(cos(a), sin(a)) * r * s + Vector2(0, 10) * s, 12.0 * s, w)


## Emotes: a happy face with a twinkle.
func _draw_emote_face(c: Vector2) -> void:
	_ci.draw_circle(c + Vector2(-2, 2), 16.0, Color(1.0, 0.86, 0.36))
	var ink := Color(0.40, 0.20, 0.36)
	for sx: float in [-1.0, 1.0]:
		_ci.draw_arc(c + Vector2(-2 + sx * 6.0, 0), 3.2, PI, TAU, 8, ink, 2.6, true)
	_ci.draw_arc(c + Vector2(-2, 4), 6.5, 0.25, PI - 0.25, 12, ink, 2.8, true)
	_star(c + Vector2(13, -12), 8.0, Color(1, 1, 1, 1))


func _draw_cat_face(c: Vector2, s := 1.0) -> void:
	var w := Color(1, 1, 1, 0.96)
	_ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-24, -7) * s, c + Vector2(-19, -30) * s, c + Vector2(-6, -16) * s]), w)
	_ci.draw_colored_polygon(PackedVector2Array([c + Vector2(24, -7) * s, c + Vector2(19, -30) * s, c + Vector2(6, -16) * s]), w)
	_ci.draw_circle(c + Vector2(0, 2) * s, 23.0 * s, w)
	var ink := Color(0.26, 0.34, 0.58)
	_ci.draw_circle(c + Vector2(-8, -2) * s, 3.2 * s, ink)
	_ci.draw_circle(c + Vector2(8, -2) * s, 3.2 * s, ink)
	_ci.draw_arc(c + Vector2(-4.5, 7) * s, 4.5 * s, 0.2, PI - 0.2, 8, ink, 2.0 * s, true)
	_ci.draw_arc(c + Vector2(4.5, 7) * s, 4.5 * s, 0.2, PI - 0.2, 8, ink, 2.0 * s, true)


func _draw_speaker(c: Vector2, muted: bool) -> void:
	var w := Color(1, 1, 1, 0.94)
	_ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-15, -6), c + Vector2(-6, -6), c + Vector2(3, -14),
		c + Vector2(3, 14), c + Vector2(-6, 6), c + Vector2(-15, 6)]), w)
	if muted:
		_ci.draw_line(c + Vector2(7, -7), c + Vector2(18, 7), Color(1, 0.52, 0.56), 3.6, true)
		_ci.draw_line(c + Vector2(7, 7), c + Vector2(18, -7), Color(1, 0.52, 0.56), 3.6, true)
	else:
		_ci.draw_arc(c + Vector2(4, 0), 8.0, -0.9, 0.9, 8, w, 2.8, true)
		_ci.draw_arc(c + Vector2(4, 0), 14.5, -0.9, 0.9, 10, w, 2.8, true)


func _draw_day_night(c: Vector2, phase: int) -> void:
	var w := Color(1, 1, 1, 0.96)
	if phase == 2:
		_ci.draw_circle(c + Vector2(-2, 1), 13.0, w)
		_ci.draw_circle(c + Vector2(5, -4), 11.0, Color(0.32, 0.34, 0.72))
		_star(c + Vector2(11, -11), 5.0, Color(1.0, 0.95, 0.65))
	elif phase == 1:
		# Golden Sunset: half-sun resting on a horizon line with 5 upper rays.
		var hy := c.y + 6.0
		var pts := PackedVector2Array()
		for k in 13:
			var a := PI + PI * float(k) / 12.0
			pts.append(Vector2(c.x + cos(a) * 11.0, hy + sin(a) * 11.0))
		_ci.draw_colored_polygon(pts, w)
		_ci.draw_line(Vector2(c.x - 17.0, hy + 1.0), Vector2(c.x + 17.0, hy + 1.0), w, 3.0, true)
		for k in 5:
			var a := lerpf(PI * 1.12, PI * 1.88, float(k) / 4.0)
			_ci.draw_line(Vector2(c.x, hy) + Vector2(cos(a), sin(a)) * 14.0, Vector2(c.x, hy) + Vector2(cos(a), sin(a)) * 19.0, w, 2.8, true)
	else:
		_ci.draw_circle(c, 10.5, w)
		for k in 8:
			var a := TAU * k / 8.0
			_ci.draw_line(c + Vector2(cos(a), sin(a)) * 14.5, c + Vector2(cos(a), sin(a)) * 20.0, w, 3.0, true)


func _draw_compass(c: Vector2) -> void:
	var w := Color(1, 1, 1, 0.95)
	_ci.draw_arc(c, 17.0, 0.0, TAU, 24, w, 2.6, true)
	_ci.draw_colored_polygon(PackedVector2Array([c + Vector2(8, -11), c + Vector2(4, 4), c + Vector2(-4, -4)]), Color(1.0, 0.48, 0.54))
	_ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-8, 11), c + Vector2(-4, -4), c + Vector2(4, 4)]), w)
	_ci.draw_circle(c, 3.0, Color(0.24, 0.74, 0.94))


## An open book with a paw print on its right page.
func _draw_book(c: Vector2) -> void:
	var w := Color(1, 1, 1, 0.96)
	var ink := Color(0.86, 0.44, 0.20)
	_ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-1, -9), c + Vector2(-18, -13), c + Vector2(-18, 11), c + Vector2(-1, 14)]), w)
	_ci.draw_colored_polygon(PackedVector2Array([c + Vector2(1, -9), c + Vector2(18, -13), c + Vector2(18, 11), c + Vector2(1, 14)]), w)
	for k in 3:
		var y := -6.0 + 5.5 * float(k)
		_ci.draw_line(c + Vector2(-15, y - 2.0), c + Vector2(-5, y), Color(ink, 0.5), 1.8, true)
	_ci.draw_circle(c + Vector2(9.5, 3.5), 3.8, ink)
	for k in 3:
		_ci.draw_circle(c + Vector2(5.5 + 4.0 * float(k), -3.5 + (1.2 if k != 1 else 0.0)), 1.8, ink)


func _draw_gear(c: Vector2) -> void:
	var w := Color(1, 1, 1, 0.96)
	for k in 8:
		var a := TAU * float(k) / 8.0
		var d := Vector2(cos(a), sin(a))
		_ci.draw_line(c + d * 11.0, c + d * 17.0, w, 5.2, true)
	_ci.draw_circle(c, 12.5, w)
	_ci.draw_circle(c, 5.5, Color(0.32, 0.72, 0.74))


func draw_icon(icon: int, c: Vector2, s: float) -> void:
	var w := Color(1, 1, 1, 0.97)
	var gold := Color(1.0, 0.76, 0.24)
	match icon:
		I.SWING:
			_ci.draw_line(_p(c, s, -34, -30), _p(c, s, 34, -30), w, 7.0 * s, true)
			_ci.draw_line(_p(c, s, -16, -30), _p(c, s, -10, 18), w, 4.0 * s, true)
			_ci.draw_line(_p(c, s, 16, -30), _p(c, s, 10, 18), w, 4.0 * s, true)
			_ci.draw_rect(Rect2(_p(c, s, -20, 16), Vector2(40, 9) * s), w)
			_ci.draw_circle(_p(c, s, 0, 4), 9.0 * s, w)
		I.SLIDE:
			_ci.draw_line(_p(c, s, -30, 32), _p(c, s, -30, -30), w, 5.0 * s, true)
			_ci.draw_line(_p(c, s, -14, 32), _p(c, s, -14, -30), w, 5.0 * s, true)
			for k in 4:
				_ci.draw_line(_p(c, s, -30, -18 + k * 14), _p(c, s, -14, -18 + k * 14), w, 4.0 * s, true)
			var pts := PackedVector2Array()
			for k in 12:
				var u := k / 11.0
				pts.append(_p(c, s, -14 + u * 48, -30 + 58 * (u * u * (3.0 - 2.0 * u))))
			_ci.draw_polyline(pts, w, 8.0 * s, true)
		I.SLEEP:
			_ci.draw_circle(_p(c, s, -6, 4), 26.0 * s, w)
			_ci.draw_circle(_p(c, s, 6, -6), 23.0 * s, gold)
			_z(_p(c, s, 18, -26), 9.0 * s, w)
			_z(_p(c, s, 30, -6), 6.0 * s, w)
		I.SIT:
			_cat_sit(c, s, w)
		I.EAT:
			_ci.draw_colored_polygon(_ellipse(_p(c, s, 0, 14), 34.0 * s, 16.0 * s, 0.0, PI), w)
			_ci.draw_rect(Rect2(_p(c, s, -34, 12), Vector2(68, 5) * s), w)
			_fish(_p(c, s, 0, -14), s * 0.8, w)
		I.MIRROR:
			_ci.draw_colored_polygon(_ellipse(c, 24.0 * s, 32.0 * s), w)
			_ci.draw_colored_polygon(_ellipse(c, 17.0 * s, 25.0 * s), Color(0.65, 0.85, 1.0))
			_star(_p(c, s, 22, -24), 11.0 * s, w)
		I.SPIN:
			_ci.draw_arc(c, 26.0 * s, 0.3, TAU - 0.6, 24, w, 8.0 * s, true)
			var tip := c + Vector2(cos(0.3), sin(0.3)) * 26.0 * s
			_ci.draw_colored_polygon(PackedVector2Array([tip + Vector2(-14, -4) * s, tip + Vector2(10, -6) * s, tip + Vector2(0, 14) * s]), w)
		I.CANNON:
			_ci.draw_set_transform(c + Vector2(4, -4) * s, -0.6)
			_ci.draw_rect(Rect2(Vector2(-30, -11) * s, Vector2(56, 22) * s), w)
			_ci.draw_circle(Vector2(26, 0) * s, 13.0 * s, w)
			_ci.draw_set_transform(Vector2.ZERO, 0.0)
			_ci.draw_circle(_p(c, s, -8, 20), 15.0 * s, w)
			_ci.draw_circle(_p(c, s, -8, 20), 6.0 * s, gold)
		I.MUSIC:
			_ci.draw_circle(_p(c, s, -12, 20), 12.0 * s, w)
			_ci.draw_line(_p(c, s, -1, 20), _p(c, s, -1, -28), w, 6.0 * s, true)
			_ci.draw_line(_p(c, s, -1, -28), _p(c, s, 20, -16), w, 8.0 * s, true)
		I.WAKE:
			_ci.draw_circle(c, 18.0 * s, w)
			for k in 8:
				var a := TAU * k / 8.0
				_ci.draw_line(c + Vector2(cos(a), sin(a)) * 26.0 * s, c + Vector2(cos(a), sin(a)) * 36.0 * s, w, 5.0 * s, true)
		I.BALL:
			_ci.draw_circle(c, 28.0 * s, w)
			_ci.draw_arc(c + Vector2(-34, 0) * s, 34.0 * s, -0.75, 0.75, 12, Color(1.0, 0.45, 0.5), 6.0 * s, true)
			_ci.draw_arc(c + Vector2(34, 0) * s, 34.0 * s, PI - 0.75, PI + 0.75, 12, Color(0.4, 0.6, 1.0), 6.0 * s, true)
		I.PUSH:
			for k in 2:
				var y := 6.0 - k * 22.0
				_ci.draw_polyline(PackedVector2Array([_p(c, s, -22, y + 12), _p(c, s, 0, y - 8), _p(c, s, 22, y + 12)]), w, 9.0 * s, true)
		I.GIFT:
			_ci.draw_rect(Rect2(_p(c, s, -26, -6), Vector2(52, 36) * s), w)
			_ci.draw_rect(Rect2(_p(c, s, -30, -18), Vector2(60, 14) * s), w)
			_ci.draw_rect(Rect2(_p(c, s, -5, -18), Vector2(10, 48) * s), gold)
			for sx: float in [-1.0, 1.0]:
				_ci.draw_circle(_p(c, s, sx * 11, -26), 10.0 * s, w)
		I.HANGER:
			_ci.draw_arc(_p(c, s, 0, -22), 8.0 * s, PI, TAU + 1.2, 10, w, 5.0 * s, true)
			_ci.draw_polyline(PackedVector2Array([_p(c, s, 0, -14), _p(c, s, -34, 16), _p(c, s, 34, 16), _p(c, s, 0, -14)]), w, 6.0 * s, true)
		I.HEART:
			_ci.draw_circle(_p(c, s, -13, -6), 16.0 * s, w)
			_ci.draw_circle(_p(c, s, 13, -6), 16.0 * s, w)
			_ci.draw_colored_polygon(PackedVector2Array([_p(c, s, -28, 0), _p(c, s, 28, 0), _p(c, s, 0, 28)]), w)
		I.LEVER:
			_ci.draw_rect(Rect2(_p(c, s, -26, 14), Vector2(52, 14) * s), w)
			_ci.draw_line(_p(c, s, 0, 18), _p(c, s, 18, -22), w, 7.0 * s, true)
			_ci.draw_circle(_p(c, s, 18, -24), 10.0 * s, gold)
		I.BOOK:
			_ci.draw_colored_polygon(PackedVector2Array([_p(c, s, -32, -18), _p(c, s, -2, -12), _p(c, s, -2, 24), _p(c, s, -32, 18)]), w)
			_ci.draw_colored_polygon(PackedVector2Array([_p(c, s, 32, -18), _p(c, s, 2, -12), _p(c, s, 2, 24), _p(c, s, 32, 18)]), w)
		I.LANTERN:
			_ci.draw_circle(_p(c, s, -8, 8), 22.0 * s, Color(1.0, 0.9, 0.55, 0.55))
			_ci.draw_rect(Rect2(_p(c, s, -22, -8), Vector2(28, 32) * s), w)
			_ci.draw_rect(Rect2(_p(c, s, -16, -2), Vector2(16, 20) * s), gold)
			_ci.draw_rect(Rect2(_p(c, s, -25, -14), Vector2(34, 7) * s), w)
			_ci.draw_arc(_p(c, s, -8, -16), 8.0 * s, PI, TAU, 8, w, 4.0 * s, true)
			_ci.draw_colored_polygon(PackedVector2Array([_p(c, s, 26, -32), _p(c, s, 42, -10), _p(c, s, 10, -10)]), w)
			_ci.draw_line(_p(c, s, 26, -12), _p(c, s, 26, 24), w, 8.0 * s, true)
		I.DASH:
			for k in 3:
				_ci.draw_line(_p(c, s, -40, -14 + k * 14), _p(c, s, -14, -14 + k * 14), w, 5.0 * s, true)
			_draw_paw(c + Vector2(14, 4) * s, 0.6 * s)
		I.BRAID:
			# Rapunzel's plait with a bow, and up.
			for k in 5:
				var side := -1.0 if k % 2 == 0 else 1.0
				_ci.draw_set_transform(_p(c, s, -15 + side * 7.0, 14.0 - k * 12.0), side * 0.62)
				_ci.draw_colored_polygon(_ellipse(Vector2.ZERO, 15.0 * s, 8.4 * s), w if k % 2 == 0 else Color(0.93, 0.88, 1.0))
			for side: float in [-1.0, 1.0]:
				_ci.draw_set_transform(_p(c, s, -15 + side * 8.0, 29.0), side * 0.35)
				_ci.draw_colored_polygon(_ellipse(Vector2.ZERO, 8.5 * s, 6.0 * s), Color(1.0, 0.42, 0.66))
			_ci.draw_set_transform(Vector2.ZERO, 0.0)
			_draw_up(c + Vector2(19, -2) * s, 1.0 * s)
		I.HORN:
			# Kittycorn's horn in all its colours, with stars round it.
			var rows := 6
			for k in rows:
				var y0 := 31.0 - k * 11.0
				var h0 := 17.5 * (1.0 - float(k) / rows) + 1.0
				var h1 := 17.5 * (1.0 - float(k + 1) / rows) + 1.0
				_ci.draw_colored_polygon(PackedVector2Array([_p(c, s, -h0 - 3.0, y0), _p(c, s, h0 + 3.0, y0 - 8.0), _p(c, s, h1 + 4.0, y0 - 17.0), _p(c, s, -h1 - 2.0, y0 - 10.0)]),
					KittycornParts.rainbow(k / (rows - 1.0)).lerp(w, 0.12))
			_star(_p(c, s, 27, -14), 12.0 * s, w)
			_star(_p(c, s, -27, -4), 9.0 * s, w)
			_star(_p(c, s, 29, 17), 7.0 * s, w)
		I.CAT:
			# A cat as it was: ears, eyes and whiskers.
			for side: float in [-1.0, 1.0]:
				_ci.draw_colored_polygon(PackedVector2Array([_p(c, s, side * 30, 0), _p(c, s, side * 27, -33), _p(c, s, side * 4, -17)]), w)
			_ci.draw_colored_polygon(_ellipse(_p(c, s, 0, 6), 31.0 * s, 26.0 * s), w)
			var ink := Color(0.42, 0.28, 0.56)
			for side: float in [-1.0, 1.0]:
				_ci.draw_colored_polygon(_ellipse(_p(c, s, side * 13, 1), 5.0 * s, 7.0 * s), ink)
				_ci.draw_line(_p(c, s, side * 19, 13), _p(c, s, side * 38, 9), ink, 2.6 * s, true)
				_ci.draw_line(_p(c, s, side * 19, 18), _p(c, s, side * 37, 21), ink, 2.6 * s, true)
				_ci.draw_arc(_p(c, s, side * 4.5, 15), 4.5 * s, 0.1, PI - 0.1, 8, ink, 2.8 * s, true)
			_ci.draw_colored_polygon(PackedVector2Array([_p(c, s, -5, 9), _p(c, s, 5, 9), _p(c, s, 0, 14)]), Color(1.0, 0.45, 0.62))
		I.TROPHY:
			RaceUiArt.draw_trophy(_ci, c + Vector2(0, 2.0) * s, 1.18 * s, w)
		_:
			_draw_paw(c + Vector2(0, 4) * s, 0.75 * s)


func _p(c: Vector2, s: float, x: float, y: float) -> Vector2:
	return c + Vector2(x, y) * s


func _ellipse(c: Vector2, rx: float, ry: float, a0 := 0.0, a1 := TAU) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in 25:
		var a := lerpf(a0, a1, k / 24.0)
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


func _z(c: Vector2, r: float, col: Color) -> void:
	_ci.draw_polyline(PackedVector2Array([c + Vector2(-r, -r), c + Vector2(r, -r), c + Vector2(-r, r), c + Vector2(r, r)]), col, maxf(2.0, r * 0.4), true)


func _star(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for k in 8:
		var a := TAU * k / 8.0 - PI * 0.5
		pts.append(c + Vector2(cos(a), sin(a)) * (r if k % 2 == 0 else r * 0.4))
	_ci.draw_colored_polygon(pts, col)


func _fish(c: Vector2, s: float, col: Color) -> void:
	_ci.draw_colored_polygon(_ellipse(c, 22.0 * s, 12.0 * s), col)
	_ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-16, 0) * s, c + Vector2(-32, -12) * s, c + Vector2(-32, 12) * s]), col)


func _cat_sit(c: Vector2, s: float, col: Color) -> void:
	_ci.draw_colored_polygon(_ellipse(c + Vector2(0, 14) * s, 22.0 * s, 20.0 * s), col)
	_ci.draw_circle(c + Vector2(0, -14) * s, 15.0 * s, col)
	_ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-14, -18) * s, c + Vector2(-12, -36) * s, c + Vector2(-2, -26) * s]), col)
	_ci.draw_colored_polygon(PackedVector2Array([c + Vector2(14, -18) * s, c + Vector2(12, -36) * s, c + Vector2(2, -26) * s]), col)
	_ci.draw_arc(c + Vector2(26, 22) * s, 12.0 * s, PI, PI * 1.9, 8, col, 6.0 * s, true)
